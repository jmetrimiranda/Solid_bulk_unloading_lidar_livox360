# Problemas comuns

## Elétrica

??? failure "Corrente em 0.000 A, sem zumbido"
    Circuito aberto — nada está fluindo. Sem pressa, não é perigoso.

    Procure nesta ordem: jacaré mordendo isolamento em vez de cobre; garra frouxa;
    rosca do M12 sem apertar até o fim; fio partido dentro do isolamento.

    **Diagnóstico rápido:** meça a tensão nas garras dos jacarés. 12 V ali → o problema
    está adiante (jacaré → sensor). 0 V ali → o problema está atrás (bornes da fonte).

??? danger "C.C aceso, 2,5 A travado, tensão despencando"
    Curto ou polaridade invertida. **Desligue em segundos.**

    Depois: refaça o teste de continuidade e o de polaridade. Se ambos passarem e o C.C
    voltar, pare — a suspeita passa a ser dano interno.

??? danger "Cheiro de queimado ou peça quente"
    Desligue e **não religue**. Cheiro indica algo já danificado; religar só piora.

    Normal: corpo de alumínio morno. Anormal: quente ao ponto de incomodar, ou fios e
    jacarés esquentando.

## Rede

??? failure "`ping` não responde"
    ```bash
    ip addr show SUA_IFACE      # o PC tem mesmo 192.168.1.5?
    ```

    Se não aparecer o IP, o perfil não subiu — o ping sai pela rota padrão e se perde.
    Sintoma típico: `Time to live exceeded` vindo de um IP que não é o do sensor.

    Confira também: cabo direto no PC, sem roteador; sensor energizado; os dois últimos
    dígitos do número de série corretos.

??? failure "`Destination Host Unreachable`"
    A rede está configurada mas ninguém responde nesse endereço. Provavelmente o IP do
    sensor não é o que você calculou — releia a etiqueta.

## Driver

??? failure "Driver sobe mas o RViz fica vazio"
    - Fixed Frame precisa ser `livox_frame`
    - Confirme que editou a config **montada pelo compose** e reiniciou o launch
    - `ros2 topic hz /livox/lidar` — se não houver taxa, o problema é anterior ao RViz

??? failure "Erro de conexão ou handshake"
    - `host_ip` precisa ser **exatamente** o IP da interface do PC
    - Firewall bloqueando UDP 56100–56501
    - Livox Viewer 2 aberto ao mesmo tempo, disputando o sensor
    - Duas instâncias do driver rodando: só uma por vez

## RViz2

??? danger "Viewport preta no container, mesmo com `Global Status: Ok`"
    **Não tente resolver — o RViz2 não renderiza dentro deste container.**

    Sintoma exato: o RViz sobe, reporta `OpenGl version: 4.6`, o painel Displays
    mostra `Global Status: Ok`, os dados chegam, e a viewport 3D fica completamente
    preta. Nem Grid, nem TF, nem nuvem.

    Não é OpenGL quebrado: o `glxgears` roda a 33.000 FPS no mesmo container. É
    específico do OGRE, o motor do RViz, e a causa provável é a falta de uma
    `libglvnd` compatível na base `osrf/ros:humble-desktop`.

    **Solução:** rode o RViz no host — `./scripts/02_rviz.sh`. Ver
    [Docker + ROS 2 + RViz2](software.md#rviz2-no-host-com-a-gpu-nvidia).

??? failure "RViz a 1–4 FPS"
    Está renderizando por software (llvmpipe). Confirme na linha do terminal:
    `OpenGl version: 4.5` é software, `4.6` é a NVIDIA.

    No container, é o que acontece com `LIBGL_ALWAYS_SOFTWARE=1` — a única forma de
    ver alguma coisa lá dentro, e inutilizável para caminhar mapeando. No host, se
    cair para 4.5, confira `__GLX_VENDOR_LIBRARY_NAME=nvidia` e o driver da placa.

??? failure "RViz abre mas só mostra o Grid"
    O SLAM não está publicando, ou está em outro middleware. Confira, nesta ordem:

    ```bash
    docker exec livox tail -20 /tmp/slam.log
    docker exec livox bash -lc 'ps -eo pid,cmd | grep "[f]astlio_mapping"'
    ```

    Se o SLAM estiver de pé, o problema é quase certamente o RMW — ver a seção
    seguinte.

??? tip "Aviso laranja `No tf data` com o driver puro"
    Esperado quando se roda **só o driver**, sem FAST-LIO2. Não há árvore TF, mas a
    nuvem chega com `frame_id: livox_frame`, que é o próprio Fixed Frame. Com o
    FAST-LIO2 rodando, o Fixed Frame passa a ser `camera_init`.

## SLAM e DDS

??? danger "`ros2 topic list` lista tudo, mas nenhum dado chega"
    O sintoma completo: a lista de tópicos aparece inteira, `ros2 topic info
    /cloud_registered` mostra `Publisher count: 1`, e mesmo assim `ros2 topic hz`
    não imprime nada e o RViz fica preso em `Frame [camera_init] does not exist`.

    **Causa:** middleware DDS diferente entre host e container. Com o
    `rmw_fastrtps_cpp` padrão, a **descoberta** funciona (ela usa multicast UDP), mas
    a **entrega de dados** não: o Fast-DDS prefere o transporte de memória
    compartilhada, que depende de locks em `/tmp` — e `/tmp` **não** é compartilhado
    com o container, nem com `network_mode: host` e `ipc: host`.

    Não é incompatibilidade de versão: os dois lados têm o mesmo Fast-DDS 2.6.11.

    **Solução:** CycloneDDS nos dois lados, sempre.

    ```bash
    export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
    ```

    Os scripts de `scripts/` já fazem isso. Se você subiu algo à mão, exporte antes.

??? failure "`ros2 topic hz /cloud_registered` dá ~20 Hz em vez de 10"
    Há **duas instâncias do SLAM** rodando — dois drivers disputando o mesmo sensor,
    publicando tudo em dobro.

    Costuma acontecer depois de um `pkill -f` que matou o launcher e deixou os nós
    órfãos. E há uma armadilha aí: `pkill -f fastlio_mapping` casa também com a linha
    de comando do **próprio shell** que roda o `pkill`, então ele se mata antes de
    terminar a lista. Use o padrão entre colchetes:

    ```bash
    docker exec livox bash -lc 'ps -eo pid,cmd | grep "[f]astlio_mapping"'
    ```

    **Solução:** `./scripts/04_stop.sh` e depois `./scripts/01_start.sh`. O `01` se
    recusa a subir se já houver instância.

??? warning "`docker compose up -d` matou a sessão de SLAM que estava rodando"
    O compose **recria** o container se o `docker-compose.yml` mudou desde que ele
    subiu — e recriar mata o SLAM junto com o mapa acumulado, que só existe em
    memória até alguém chamar o `/map_save`.

    O `01_start.sh` verifica sessão em andamento **antes** de qualquer `compose up`
    justamente por isso. Se for subir à mão, cheque antes.

## Salvar o mapa

??? danger "Dei ++ctrl+c++ e não achei o `.pcd`"
    O ++ctrl+c++ **não salva**. Apesar de `pcd_save_en: true` no YAML, o bloco que
    acumula o `pcl_wait_save` está comentado no código-fonte do FAST-LIO (branch
    ROS2).

    O único caminho é o serviço `/map_save`, chamado com o launch **ainda rodando**.
    Mapa não salvo antes do ++ctrl+c++ está perdido — não há como recuperar.

    Use `./scripts/03_save_map.sh`.

??? failure "CloudCompare: `unhandled file extension 'pcd'`"
    A versão do apt não lê `.pcd`. Converta para `.ply`:

    ```bash
    micromamba run -n ros_humble pcl_pcd2ply -format 1 -use_camera 0 \
        mapas/mapa.pcd mapas/mapa.ply
    ```

    O `03_save_map.sh` já faz isso automaticamente.

??? tip "Dois avisos de `camera - scalex` / `camera - scaley` na importação"
    São Scalar fields que o `pcl_pcd2ply` grava por padrão. Inofensivos. Para não
    aparecerem, converta com `-use_camera 0`; em arquivos já convertidos, apague os
    dois campos na janela de importação do CloudCompare.

??? failure "`pcl_pcd2ply: command not found` dentro do container"
    O `pcl-tools` **não faz parte da imagem**. Se um dia funcionou, foi porque alguém
    instalou com `docker exec ... apt install` — e isso se perde no próximo
    `compose down`.

    Converta no host: o ambiente `ros_humble` traz o binário junto do PCL 1.15.

## Container

??? warning "Editei um arquivo em `config/` e o container não vê a mudança"
    O `sed -i` **não** edita no lugar: cria um arquivo novo e troca o nome. O bind
    mount continua apontando para o **inode antigo**, então o container segue lendo o
    conteúdo velho.

    **Solução:**

    ```bash
    docker compose down && docker compose up -d
    ```

    E confirme que a mudança chegou:

    ```bash
    docker exec livox grep <campo> <caminho-dentro-do-container>
    ```

??? warning "Instalei um pacote no container e sumiu"
    Esperado. O container é efêmero: `docker exec ... apt install` vive até o próximo
    `compose down` ou recreate. Para valer permanentemente, o pacote precisa entrar no
    `Dockerfile` e a imagem ser reconstruída.
