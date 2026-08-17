# FAST-LIO2 e SLAM

!!! warning "O que este projeto ainda **não** faz"
    A imagem Docker deste repositório traz apenas o **Livox SDK2** e o
    **`livox_ros_driver2`** — ou seja, o driver que publica `/livox/lidar` e `/livox/imu`.
    **FAST-LIO2 não está incluído.** Sem ele, cada frame é publicado no referencial do
    sensor e nada é acumulado em um mapa.

## Por que a sala "nada" quando você move o sensor

Sem SLAM, o único referencial existente é `livox_frame`, preso ao próprio sensor. Movendo-o, tudo o que está em volta parece girar enquanto ele fica parado no centro. Não é bug — é a ausência de uma estimativa de pose.

Resolver isso é exatamente o trabalho de um algoritmo LIO (*Lidar-Inertial Odometry*): fundir a IMU com a nuvem para descobrir onde o sensor está, e só então empilhar os frames num mapa único.

## O que instalar

| Pacote | Para quê |
|---|---|
| **FAST-LIO2** | o padrão de fato para Livox; leve, roda em Jetson |
| **Point-LIO** | melhor com movimento agressivo e rotações rápidas |
| **FAST-LIO-SAM** | FAST-LIO2 + fechamento de laço (mapas grandes) |

Todos consomem exatamente os dois tópicos que você já tem: `/livox/lidar` e `/livox/imu`.

## Esboço da integração

No `Dockerfile`, depois do driver:

```dockerfile
# Dependência do FAST-LIO2
RUN apt-get update && apt-get install -y --no-install-recommends \
    libeigen3-dev ros-humble-pcl-ros && rm -rf /var/lib/apt/lists/*

WORKDIR /root/ws_livox/src
RUN git clone --recursive https://github.com/hku-mars/FAST_LIO.git
WORKDIR /root/ws_livox
RUN bash -c "source /opt/ros/humble/setup.bash && \
             source install/setup.bash && \
             colcon build --symlink-install --packages-select fast_lio"
```

!!! note "Confirme a compatibilidade antes"
    O FAST-LIO2 nasceu no ROS 1 e ganhou porte para ROS 2 depois; o nome do pacote,
    o branch correto e o formato esperado do tópico (`xfer_format`) variam entre forks.
    Consulte o repositório atual antes de fixar o `Dockerfile` — alguns forks exigem
    `xfer_format: 1` (formato customizado Livox) em vez de PointCloud2.

## Configuração típica

O arquivo de config do FAST-LIO2 precisa saber:

| Campo | Valor para o Mid-360S |
|---|---|
| `lid_topic` | `/livox/lidar` |
| `imu_topic` | `/livox/imu` |
| `lidar_type` | Livox (AVIA/MID-360, conforme o fork) |
| `scan_line` | 4 |
| `blind` | 0.5 (ignora pontos muito próximos) |
| `extrinsic_T` / `extrinsic_R` | transformação IMU → lidar, do manual do sensor |

## Fluxo de trabalho recomendado

1. **Grave um bag primeiro.** Rodar SLAM ao vivo enquanto se depura montagem é somar duas incógnitas.

    ```bash
    ros2 bag record /livox/lidar /livox/imu -o corredor_01
    ```

2. Rode o FAST-LIO2 sobre o bag, ajustando parâmetros sem precisar do hardware
3. Só depois leve para o robô, ao vivo

!!! tip "Ambientes que quebram o SLAM"
    Corredores retos e lisos, galpões vazios e túneis dão pouca ancoragem geométrica
    no eixo do movimento — a estimativa escorrega. Portas, quinas, vigas e equipamentos
    são o que salva. Ande devagar e evite giros bruscos.
