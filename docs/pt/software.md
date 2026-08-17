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
