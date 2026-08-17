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

??? failure "RViz não abre ou tela preta"
    - Rodou `xhost +local:root` nesta sessão?
    - Descomente `LIBGL_ALWAYS_SOFTWARE=1` no `docker-compose.yml`
    - Com NVIDIA: instale o `nvidia-container-toolkit` e descomente `gpus: all`

??? tip "Mensagens `libGL error: failed to load driver: nouveau`"
    Comuns em máquina com GPU híbrida e inofensivas se o RViz abrir mesmo assim —
    ele caiu para renderização por software.

??? tip "Aviso laranja `No tf data`"
    Esperado. Não há árvore TF publicada, mas a nuvem chega com `frame_id: livox_frame`,
    que é o próprio Fixed Frame. Por isso o PointCloud2 mostra `Status: Ok`.

??? failure "FPS despencou"
    Renderização, não o sensor — a nuvem continua a 10 Hz. Reduza **Size (m)**,
    baixe o **Decay Time** ou troque **Style** para `Points`.
