# FAST-LIO2 e SLAM

O driver sozinho entrega frames soltos no referencial do sensor. O **FAST-LIO2** funde a IMU com a nuvem, estima a pose a cada frame e empilha tudo num mapa único — é o que transforma "uma foto 3D do lugar onde o sensor está" em "um mapa do ambiente inteiro".

!!! success "Já vem incluído"
    A imagem Docker deste repositório compila o FAST-LIO2 (branch `ROS2`) junto com o
    driver. Não é preciso instalar nada por fora.

## O detalhe que quebra tudo se passar batido

O FAST-LIO2 com `lidar_type: 1` assina **`livox_ros_driver2/msg/CustomMsg`**, não `PointCloud2`. Isso significa que o driver precisa rodar com **`xfer_format: 1`**.

O launch `rviz_MID360s_launch.py`, que você usou até agora, publica em `xfer_format: 0` (PointCloud2) — ótimo para olhar no RViz, inútil para o FAST-LIO2. Por isso existe um launch próprio:

```bash
ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py
```

Ele sobe o driver (já em CustomMsg) e o FAST-LIO2. O argumento `rviz:=false` é o
modo normal de uso: o RViz2 vai no host, não aqui dentro — ver
[Docker + ROS 2 + RViz2](software.md#rviz2-no-host-com-a-gpu-nvidia).

## Rodando ao vivo

O caminho curto é o [runbook de campo](runbook.md), que embrulha tudo em quatro
scripts. O que eles fazem por baixo:

```bash
sudo nmcli con up livox          # no host
docker compose up -d

# SLAM no container, SEM RViz -- o RMW e obrigatorio, ver aviso abaixo
docker exec -d livox bash -lc \
  "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp && \
   source /root/ws_livox/install/setup.bash && \
   ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py rviz:=false"

# visualizacao no HOST, nao no container
./scripts/02_rviz.sh
```

!!! danger "CycloneDDS é obrigatório nos dois lados"
    Com o `rmw_fastrtps_cpp` padrão, a **descoberta** funciona — `ros2 topic list`
    lista tudo e `ros2 topic info` mostra `Publisher count: 1` — mas **nenhum dado
    trafega**, e o RViz fica preso em `Frame [camera_init] does not exist`.

    Não é incompatibilidade de versão: host e container têm o mesmo Fast-DDS 2.6.11.
    É o transporte de memória compartilhada, que usa locks em `/tmp` — e `/tmp` não é
    compartilhado com o container, nem com `network_mode: host` e `ipc: host`.

O que muda na tela: agora existe um frame **`camera_init`** (o mundo) além do
`livox_frame`. A nuvem para de girar quando você move o sensor — quem se move é o
sensor, e o mapa fica parado. É esse o teste de que o SLAM está convergindo.

Argumentos úteis:

| Argumento | Para quê |
|---|---|
| `rviz:=false` | **o modo normal** — o RViz2 roda no host, não no container |
| `driver:=false use_sim_time:=true` | rodar sobre um bag gravado, sem hardware |

## Fluxo recomendado: gravar primeiro, processar depois

Depurar montagem e SLAM ao mesmo tempo é somar duas incógnitas. Grave o bag com o driver puro (em CustomMsg) e processe quantas vezes quiser:

```bash
# terminal 1 — só o driver, em CustomMsg
ros2 launch livox_ros_driver2 msg_MID360s_launch.py

# terminal 2 — grava
cd /root/mapas
ros2 bag record /livox/lidar /livox/imu -o quarto_01
```

Depois, sem o sensor conectado:

```bash
# terminal 1
ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py driver:=false use_sim_time:=true

# terminal 2
ros2 bag play /root/mapas/quarto_01 --clock
```

Agora dá para ajustar `filter_size_surf`, `point_filter_num` e companhia e ver o efeito no mesmo percurso.

## Como andar para o mapa sair bom

1. **Comece parado** por 2–3 segundos: o filtro precisa inicializar o viés da IMU com o sensor imóvel.
2. **Ande devagar**, em ritmo de caminhada lenta.
3. **Evite giros bruscos** — rotação rápida é o que mais degrada a estimativa.
4. **Passe por portas, quinas e móveis**: é a variação geométrica que ancora a pose.
5. **Feche o laço**: volte ao ponto de partida pelo mesmo caminho. O desalinhamento ao voltar é a sua medida de deriva.

!!! warning "Ambientes que enganam o SLAM"
    Corredor reto e liso, galpão vazio, túnel: pouca variação geométrica ao longo do
    movimento faz a estimativa escorregar longitudinalmente e o mapa "esticar". O
    FAST-LIO2 puro **não tem fechamento de laço** — para mapas grandes, considere
    FAST-LIO-SAM ou Point-LIO.

## Salvar o mapa

!!! danger "O ++ctrl+c++ NÃO salva o mapa"
    Apesar de `pcd_save_en: true` no YAML, o bloco que acumula o `pcl_wait_save` está
    **comentado no código-fonte** do FAST-LIO (branch ROS2). Encerrar o launch
    descarta o mapa: ele só existe na memória do nó.

O único caminho que grava de verdade é o serviço ROS **`/map_save`**, chamado com o
launch **ainda rodando**:

```bash
docker exec livox bash -lc \
  "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp && \
   source /root/ws_livox/install/setup.bash && \
   ros2 service call /map_save std_srvs/srv/Trigger"
```

Resposta esperada:

```
response:
std_srvs.srv.Trigger_Response(success=True, message='Map saved.')
```

Ele escreve em `map_file_path` — `/root/mapas/mapa.pcd` no container, `./mapas/mapa.pcd`
no host. Cada chamada **sobrescreve** o arquivo anterior.

Na prática, use o script, que ainda converte e arquiva cada captura numa pasta
com carimbo de data:

```bash
./scripts/03_save_map.sh
```

### Converter para .ply

!!! failure "O CloudCompare do apt não abre `.pcd`"
    Ele responde `unhandled file extension 'pcd'`. Converta antes.

A conversão roda **no host**, não no container: o `pcl-tools` não faz parte da imagem
Docker, e o que for instalado com `docker exec apt install` se perde no próximo
`compose down`. O ambiente `ros_humble` do micromamba já traz o `pcl_pcd2ply` junto do
PCL 1.15:

```bash
micromamba run -n ros_humble pcl_pcd2ply -format 1 -use_camera 0 \
    mapas/mapa.pcd mapas/mapa.ply
```

!!! tip "A flag `-use_camera 0` evita um incômodo"
    Sem ela o `.ply` carrega os campos `camera - scalex` e `camera - scaley`, que
    aparecem como Scalar fields inúteis na importação do CloudCompare e geram dois
    avisos. Em arquivos antigos, apague os dois campos na janela de importação.

## Tópicos publicados

| Tópico | Conteúdo |
|---|---|
| `/Odometry` | pose estimada do sensor (`nav_msgs/Odometry`) |
| `/path` | trajetória acumulada |
| `/cloud_registered` | nuvem do frame atual, já no referencial do mundo |
| `/cloud_registered_body` | a mesma nuvem no referencial do corpo |
| `/Laser_map` | mapa global acumulado |

## Ajustes que valem conhecer

Em `config/mid360s_fastlio.yaml` (montado do host, editável sem rebuild):

| Parâmetro | Efeito |
|---|---|
| `point_filter_num` | 3 → 1 usa todos os pontos: mapa mais denso, muito mais CPU |
| `filter_size_surf` | 0.5 → 0.2 deixa o mapa fino em ambiente interno |
| `dense_publish_en` | `true` publica a nuvem global densa — mapa bonito, pesado |
| `blind` | ignora pontos próximos; suba se o suporte aparecer na nuvem |
| `extrinsic_T` / `extrinsic_R` | extrínseca IMU→lidar; com `extrinsic_est_en: true` é estimada online |
