# Integração com o Unitree Go2 EDU

O Mid-360 é provavelmente o lidar mais usado sobre quadrúpedes em pesquisa — a própria Unitree vende o Go2 EDU Plus com ele integrado de fábrica. Instalar na sua unidade tem três frentes.

## 1. Alimentação — o ponto crítico

| Fonte | Tensão | Serve? |
|---|---|---|
| Bateria do Go2 | 28,8 V nominal · **33,6 V carregada** | :material-close: acima do teto de 27 V |
| Dock de expansão (XT30) | tensão da bateria | :material-close: mesma coisa |
| Buck DC-DC 24–36 V → 12 V | 12 V | :material-check: **este** |

!!! danger "Não ligue o sensor direto no XT30"
    A saída de expansão entrega a tensão da bateria. Com a bateria cheia são ~33,6 V,
    contra o máximo de 27 V do sensor. O dano é imediato.

O conversor buck fica entre o XT30 e o rabicho. Especificação: entrada 24–36 V, saída 12 V regulada, **≥2 A**, de preferência com display ou trimpot travável. Custa R$ 20–40.

Antes de conectar o sensor, meça a saída do buck com o multímetro em V⎓: tem que ler **+12,0x V estável**, com o robô ligado e com a bateria em cargas diferentes.

## 2. Rede

O sensor precisa migrar da faixa de fábrica (192.168.1.x) para a rede interna do robô (**192.168.123.x**).

1. Conecte o sensor ao PC como no teste de bancada
2. Abra o **Livox Viewer 2** e mude o IP do sensor para, por exemplo, `192.168.123.120`
3. Ajuste `config/MID360s_config.json`:

```json
"host_ip" : "192.168.123.18",   // IP do computador de bordo (Orin)
"ip"      : "192.168.123.120"   // novo IP do sensor
```

O RJ45 do rabicho vai na porta Ethernet da doca de expansão.

## 3. ROS 2 distribuído

Com o robô e o seu PC na mesma rede, o DDS descobre os tópicos sozinho — não é preciso configurar mestre como no ROS 1.

**No Orin (doca de expansão):**

```bash
docker compose up -d
docker exec -it livox bash
ros2 launch livox_ros_driver2 msg_MID360s_launch.py   # sem RViz
```

**No seu notebook:**

```bash
export ROS_DOMAIN_ID=0        # o mesmo valor nas duas máquinas
ros2 topic list               # /livox/lidar deve aparecer
rviz2
```

!!! tip "Se os tópicos não aparecerem"
    Confira: mesmo `ROS_DOMAIN_ID`; mesma sub-rede; `ROS_LOCALHOST_ONLY=0`;
    firewall liberado. Em rede Wi-Fi congestionada, uma nuvem de 200 000 pts/s
    satura fácil — para depuração remota, prefira decimar ou gravar em bag.

A mesma imagem Docker builda no Orin (arm64), porque a base `osrf/ros:humble-desktop` é multi-arquitetura.

## 4. Montagem física

- Suporte e gaiola: veja [Suporte impresso 3D](suporte.md)
- Massa de 265 g é irrelevante para o payload do Go2
- Inclinar o sensor levemente para a frente compensa a assimetria do FOV (−7° para baixo)
- Prenda o cabo com abraçadeiras ao longo do corpo do robô: cabo solto em quadrúpede vira laço nas pernas
