# Docker + ROS 2 + RViz2

Tudo roda dentro de um container: ROS 2 Humble, Livox SDK2 e `livox_ros_driver2` já compilados. Nada é instalado no host além do Docker.

## 1. IP estático no PC

O sensor conversa por UDP com um host de IP fixo. O padrão do driver é **192.168.1.5**.

```bash
nmcli device status          # descubra o nome da interface ethernet
sudo nmcli con add type ethernet ifname SUA_IFACE con-name livox \
     ipv4.method manual ipv4.addresses 192.168.1.5/24
sudo nmcli con up livox
ip addr show SUA_IFACE | grep inet
```

!!! tip "Convivendo com o Go2"
    Se a mesma interface já tem um perfil do robô (`go2`, na faixa 192.168.123.x),
    crie o perfil `livox` do mesmo jeito. Só um fica ativo por vez:
    `sudo nmcli con up livox` ou `sudo nmcli con up go2`.

Confirme a rede:

```bash
ping -c 4 192.168.1.195      # troque pelo IP do seu sensor
```

## 2. Estrutura do projeto

```text
Solid_bulk_unloading_lidar_livox360/
├── Dockerfile                     # Humble desktop + SDK2 + driver
├── docker-compose.yml             # network host, X11, config montada
├── .devcontainer/devcontainer.json
├── config/MID360s_config.json     # IP do sensor e do host
└── docs/                          # este site
```

## 3. Configuração do sensor

Em `config/MID360s_config.json`, dois campos precisam bater com a realidade:

```json
"host_ip" : "192.168.1.5",     // (1)!
...
"ip" : "192.168.1.195",        // (2)!
```

1. IP da interface do PC — exatamente o que você configurou no passo 1
2. IP do sensor — dos dois últimos dígitos do número de série

O arquivo é montado por cima do que está dentro da imagem, então você edita no host sem rebuildar.

## 4. Build e subida

```bash
docker compose build       # 5–15 min na primeira vez
xhost +local:root          # autoriza o container a usar sua tela
docker compose up -d
docker compose ps
```

!!! info "Por que `network_mode: host`"
    O sensor envia UDP direto para o IP do host, nas portas 56100–56501.
    Com a rede isolada padrão do Docker, o driver simplesmente não recebe nada.

## 5. Rodar

```bash
docker exec -it livox bash
ros2 launch livox_ros_driver2 rviz_MID360s_launch.py
```

Sobe o driver **e** o RViz2 já configurado (Fixed Frame `livox_frame`, nuvem em `/livox/lidar`).

Só o driver, sem interface gráfica (Raspberry Pi, Jetson):

```bash
ros2 launch livox_ros_driver2 msg_MID360s_launch.py
```

## 6. Conferir os dados

Em outro terminal (`docker exec -it livox bash`):

```bash
ros2 topic list                  # /livox/lidar e /livox/imu
ros2 topic hz /livox/lidar       # ~10 Hz
ros2 topic hz /livox/imu         # ~200 Hz
ros2 topic echo /livox/imu --once
```

Com o sensor parado e nivelado, a IMU deve mostrar `linear_acceleration.z ≈ 0,99` (a gravidade) e velocidades angulares perto de zero. É o teste mais direto de que a IMU está viva.

## 7. VS Code dentro do container

Abra a pasta no VS Code com a extensão **Dev Containers** → ++f1++ → *Dev Containers: Reopen in Container*. O terminal integrado já é o shell do container, com C++, Python e a extensão ROS configuradas.

## 8. Desligar

```bash
# Ctrl+C no terminal do launch
docker compose down
```

E só então desligue a fonte no POWER e desconecte o M12. **Nunca puxe o conector com o sensor energizado.**

---

## RViz2 no host, com a GPU NVIDIA

!!! failure "O RViz2 dentro do container não renderiza — e não adianta insistir"
    Esta foi a descoberta mais cara do projeto. Com a GPU NVIDIA exposta ao container
    (`nvidia-container-toolkit` instalado, `capabilities: [gpu, graphics]`), o RViz2
    sobe, reporta `OpenGl version: 4.6` e mostra `Global Status: Ok` — mas a viewport
    3D fica **completamente preta**. Nem Grid, nem TF, nem nuvem.

    Com `LIBGL_ALWAYS_SOFTWARE=1` ele desenha, via llvmpipe (`OpenGl version: 4.5`),
    mas a **1–4 FPS** — inutilizável para caminhar mapeando.

    Não é problema de OpenGL em geral: o `glxgears` roda a 33.000 FPS no mesmo
    container. É específico do OGRE, o motor de renderização do RViz. A causa provável
    é a falta de uma `libglvnd` compatível na base `osrf/ros:humble-desktop`.

A solução adotada é simples: **o SLAM continua no container, só o RViz2 sai para o
host**, onde o driver NVIDIA funciona sem intermediários. Resultado medido: ~31 FPS,
com a nuvem a 10 Hz.

### 1. ROS 2 Humble no host, via RoboStack

O Ubuntu 26.04 (resolute) não tem pacotes apt do Humble. O caminho é conda:

```bash
# micromamba, se ainda nao tiver
cd ~ && curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest \
  | tar -xvj bin/micromamba
mv bin/micromamba ~/.local/bin/ && micromamba shell init -s bash -r ~/micromamba

# ambiente com o ROS 2 Humble completo (~2 GB)
micromamba create -n ros_humble -c conda-forge -c robostack-staging ros-humble-desktop -y
```

De quebra, esse ambiente traz o `pcl_pcd2ply`, usado para converter os mapas.

### 2. Conferir que a GPU é mesmo a NVIDIA

```bash
glxinfo | grep -i "opengl renderer"
# OpenGL renderer string: NVIDIA GeForce RTX 5070 Laptop GPU/PCIe/SSE2
```

### 3. Abrir

```bash
./scripts/02_rviz.sh
```

O script confere as pré-condições e delega ao `ros2/rviz_host.sh`, que exporta o RMW,
o domínio e as variáveis de GPU, e abre o RViz já com a config
`ros2/host_fastlio.rviz` (Fixed Frame `camera_init`, nuvem colorida por altura,
Decay Time 30 s).

No terminal, a linha que importa:

```
[INFO] [rviz2]: OpenGl version: 4.6 (GLSL 4.6)
```

!!! success "4.6 é a placa; 4.5 é software"
    Se aparecer 4.5, algo derrubou a aceleração e você vai sentir nos FPS. Para
    confirmar de forma independente que o processo está na NVIDIA:

    ```bash
    grep -o "libGLX_nvidia[^ ]*" /proc/$(pgrep rviz2)/maps | sort -u
    ```

!!! danger "CycloneDDS nos dois lados, sempre"
    Host e container precisam do **mesmo** middleware, ou a nuvem nunca chega:

    ```bash
    export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
    ```

    O detalhe cruel é que a descoberta funciona mesmo com middlewares diferentes —
    `ros2 topic list` lista tudo e `ros2 topic info` mostra `Publisher count: 1` —
    mas nenhum byte de dado trafega. Ver [FAST-LIO2 e SLAM](slam.md#rodando-ao-vivo).

### E se eu quiser mesmo tentar a GPU no container?

O `docker-compose.yml` tem o bloco de reserva de GPU comentado, junto com as variáveis
que o driver NVIDIA exige para **gráficos** (não só computação):

```yaml
environment:
  - NVIDIA_VISIBLE_DEVICES=all
  - NVIDIA_DRIVER_CAPABILITIES=all      # 'all' inclui graphics
deploy:
  resources:
    reservations:
      devices:
        - driver: nvidia
          count: all
          capabilities: [gpu, graphics, compute, utility]
```

`NVIDIA_DRIVER_CAPABILITIES` precisa incluir `graphics` — o padrão é só
`compute,utility`, e sem isso o container ganha CUDA mas continua sem OpenGL. Ainda
assim, **no caso deste projeto isso não resolveu a viewport preta**. O bloco fica
documentado porque em outras bases de imagem o caminho funciona.

!!! note "O FAST-LIO2 não precisa de GPU"
    Ele roda em CPU — foi feito para Jetson e drone. A GPU só acelera a *renderização*
    do RViz.
