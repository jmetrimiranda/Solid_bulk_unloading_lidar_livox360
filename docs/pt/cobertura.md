# Cobertura e varredura

## O que não dá para mudar

O campo de visão é hardware: **360° na horizontal × 59° na vertical (−7° a +52°)**. Nenhum parâmetro aumenta isso.

Repare na assimetria: o sensor enxerga **52° para cima** e só **7° para baixo**. Deitado numa mesa, ele desperdiça metade do FOV no teto e cria um cone cego logo abaixo. Essa assimetria é a variável de projeto mais importante da montagem.

## Varredura não repetitiva

Diferente de um lidar rotativo tradicional, cada frame do Livox pinta um traço **diferente**. A cobertura cresce com o tempo de integração: um único frame parece esparso, dez frames acumulados formam uma superfície densa.

Consequência prática: **com o sensor parado, tempo vira densidade**. Com o sensor em movimento, quem monta a cena é o SLAM.

## Ajustes no RViz2

| Parâmetro | Padrão | Sugerido | Efeito |
|---|---|---|---|
| **Decay Time** | 0.2 | 1–10 | acumula frames; o que mais muda a percepção |
| **Size (m)** | 0.01 | 0.02–0.03 | pontos maiores, cena legível |
| **Color Transformer** | Intensity | AxisColor | colore por altura: separa chão, parede e objeto |
| **Style** | Flat Squares | Points | mais rápido quando o FPS cai |

!!! warning "Decay Time alto só serve com o sensor parado"
    Sem SLAM, tudo é publicado no referencial do sensor. Movendo-o, a sala inteira
    "nada" em volta e o acúmulo vira borrão.

## Parâmetros do driver

No arquivo de launch (`launch_ROS2/*.py`):

| Parâmetro | Padrão | Para que mexer |
|---|---|---|
| `publish_freq` | 10.0 | Baixando para 2.0, cada mensagem carrega ~5× mais pontos. Frames muito mais ricos, menos responsivos. Bom para inspeção estática, ruim para SLAM. |
| `xfer_format` | 0 | 0 = PointCloud2 (padrão, compatível com tudo). 1 = formato customizado da Livox, exigido por alguns pacotes de SLAM. |
| `multi_topic` | 0 | 1 publica um tópico por sensor, se houver mais de um. |

Em `config/MID360s_config.json`:

| Campo | Efeito |
|---|---|
| `pattern_mode` | 0 = varredura não repetitiva (padrão, melhor cobertura acumulada) |
| `pcl_data_type` | 1 = cartesiano 32 bits (padrão) |
| `extrinsic_parameter` | roll/pitch/yaw e x/y/z aplicados pelo driver — útil para compensar a inclinação da montagem em software |

## Escanear corredores

Para varrer um corredor, galpão ou porão de navio, três decisões importam mais que qualquer parâmetro:

**1. Inclinação da montagem.** Com o sensor plano, os 52° superiores vão para o teto. Inclinando **30–45° para a frente**, o leque desce e o chão à frente entra no campo — que é onde estão os obstáculos e a superfície que você quer medir. No `extrinsic_parameter`, informe o `pitch` real da montagem para o driver já devolver a nuvem no referencial certo.

**2. Altura.** Quanto mais alto, mais longe o cone cego inferior fica dos seus pés. Em cima do robô já resolve boa parte.

**3. Movimento + SLAM.** Corredor é um caso clássico de mapeamento: a cobertura vem de andar, não de esperar parado. Sem SLAM você só tem frames soltos; com FAST-LIO2 eles viram um mapa único. Veja [FAST-LIO2 e SLAM](slam.md).

!!! tip "Corredores são hostis para SLAM"
    Um corredor reto e liso tem pouca variação geométrica no eixo do movimento — o
    algoritmo "escorrega" longitudinalmente. Portas, quinas, extintores e vigas são
    o que ancoram a estimativa. Ande devagar e evite giros bruscos.

## O que degrada a nuvem

| Situação | Sintoma |
|---|---|
| Espelhos e vidros | pontos fantasma atrás da superfície |
| Superfícies pretas foscas | região esparsa ou vazia |
| Poeira e névoa | pontos falsos perto do sensor |
| Objeto a menos de 10 cm | fora do alcance mínimo, não aparece |
| Cúpula suja | nuvem ruidosa em todas as direções |
