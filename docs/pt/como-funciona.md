# Como o sensor enxerga

## O disparo do laser

O Mid-360S não tem um único laser apontando fixo. Um conjunto de emissores dispara pulsos infravermelhos de **905 nm** contra um espelho em movimento, e o espelho joga cada pulso para uma direção diferente. O que volta é medido por tempo de voo: a distância sai do atraso entre disparo e eco.

São **200 000 pontos por segundo**. Cada ponto carrega distância, direção e intensidade (refletividade da superfície).

## O campo de visão

![Campo de visão vertical](../assets/img/fov_vertical.svg){ width="100%" }

Vale corrigir uma confusão comum: **a abertura vertical é de 59°, mas não vai de 0° a 59°**. Ela vai de **−7° a +52°** em relação ao horizonte do sensor. Os 59° são a soma, não o intervalo.

| Eixo | Cobertura |
|---|---|
| Horizontal (azimute) | **360°** completos |
| Vertical (elevação) | **59°**, distribuídos de **−7° a +52°** |

Essa assimetria é a informação de projeto mais importante do sensor:

- **52° para cima** — muito céu, muito teto
- **7° para baixo** — quase nada de chão perto
- **83° cegos** logo abaixo dele, num cone

Deitado sobre a mesa, metade do FOV vai para o teto e você não enxerga os próprios pés. Inclinando o sensor **30–45° para a frente**, o leque desce para onde estão os obstáculos e a superfície que interessa.

!!! note "Alcance mínimo"
    Objetos a menos de **10 cm** da cúpula não aparecem — estão dentro da zona morta do
    tempo de voo.

## Varredura não repetitiva

![Acúmulo da varredura](../assets/img/varredura_acumulo.svg){ width="100%" }

Um lidar rotativo tradicional tem "linhas": ele repete exatamente os mesmos anéis a cada volta, e o que ficou entre dois anéis nunca é visto. O Livox faz o contrário — **cada frame pinta um traço diferente**, e os traços vão preenchendo os vazios uns dos outros.

Duas consequências práticas:

**Com o sensor parado, tempo vira densidade.** Um frame isolado (0,1 s) parece esparso e decepcionante. Vinte frames acumulados (2 s) formam uma superfície contínua. É exatamente isso que o **Decay Time** do RViz2 faz — e por isso subir de 0,2 para 1–10 muda tanto a percepção da cena.

**Com o sensor em movimento, quem monta a cena é o SLAM.** Acumular frames de um sensor que se move, sem estimar a pose, só produz borrão.

## Sistema de referência

![Referenciais](../assets/img/referenciais.svg){ width="100%" }

O driver publica tudo em **`livox_frame`**, com origem no centro óptico do sensor e a convenção padrão do ROS: **X para a frente, Y para a esquerda, Z para cima**.

### Sim, dá para trocar — de três jeitos diferentes

São coisas distintas, e escolher errado é fonte comum de dor de cabeça.

=== "1. extrinsic_parameter"

    Em `config/MID360s_config.json`. O driver aplica a rotação e a translação **antes** de publicar: os pontos saem com coordenadas já modificadas.

    ```json
    "extrinsic_parameter" : {
      "roll":  0.0,
      "pitch": 35.0,
      "yaw":   0.0,
      "x": 0, "y": 0, "z": 0
    }
    ```

    Use para compensar a inclinação do suporte, para que a nuvem saia nivelada com o mundo.

=== "2. frame_id"

    No arquivo de launch. Isso **só troca o rótulo** da mensagem — nenhum ponto se move.

    ```python
    {"frame_id": "lidar_link"}
    ```

    Serve para casar o nome com uma URDF que já existe no seu robô.

=== "3. TF (o jeito ROS)"

    A nuvem continua em `livox_frame`, e você declara ao ROS onde esse frame está em relação ao robô. O ROS faz a conversão sob demanda, para qualquer consumidor.

    ```bash
    # x y z yaw pitch roll  frame_pai  frame_filho   (metros e radianos)
    ros2 run tf2_ros static_transform_publisher \
        0.12 0 0.28 0 0.61 0 base_link livox_frame
    ```

    Ou, melhor, um `<joint>` fixo na URDF do robô.

!!! tip "Qual usar"
    Para um robô de verdade, **TF**. Ele mantém uma única fonte de verdade sobre a
    geometria, e todo pacote de SLAM, navegação e visualização já sabe consultá-la.
    O `extrinsic_parameter` é atalho útil em bancada; o `frame_id` é só nomenclatura.

## Mapear tudo ao redor

O sensor já cobre 360° na horizontal — o que falta para "mapear a região inteira" não é campo de visão, é **pose**. Sem saber onde o sensor está a cada instante, não há como somar dois frames tirados de lugares diferentes.

Três estratégias, da mais simples à mais completa:

### A. Sensor parado, acumulando

Serve para uma sala pequena, quando o sensor vê tudo do lugar onde está.

- Suba o **Decay Time** para 5–10 s no RViz2
- Deixe parado por alguns segundos
- Limitação: o que estiver atrás de um móvel continua invisível, e o cone cego inferior nunca se resolve

### B. Sensor girando sobre um eixo

Um servo ou uma base giratória lenta faz o cone cego varrer o ambiente. Ganha cobertura sem precisar de SLAM, desde que você saiba o ângulo — publique-o como um TF rotativo e o ROS acumula corretamente.

### C. Andar com SLAM — a resposta de verdade

É assim que se mapeia um corredor, um galpão ou um porão de navio. O **FAST-LIO2** funde a IMU com a nuvem, estima a pose a cada frame e empilha tudo num mapa único. Veja [FAST-LIO2 e SLAM](slam.md).

Um roteiro que funciona bem:

1. Grave um bag primeiro: `ros2 bag record /livox/lidar /livox/imu -o volta_01`
2. Ande devagar, sem giros bruscos, passando por portas e quinas
3. Feche o laço: volte ao ponto de partida pelo mesmo caminho
4. Rode o SLAM sobre o bag, ajustando parâmetros sem depender do hardware

!!! warning "Ambientes que enganam o SLAM"
    Corredor reto e liso, galpão vazio, túnel: pouca variação geométrica no eixo do
    movimento faz a estimativa escorregar longitudinalmente. Portas, vigas, quinas e
    equipamentos são o que ancoram. Se o mapa "estica", é isso.
