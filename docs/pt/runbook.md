# Runbook de campo

Procedimento operacional para levantar um mapa 3D com o Mid-360S, do cabo à nuvem
aberta no CloudCompare. Escrito para ser seguido sob pressão, sem reler o resto do
guia.

Todos os comandos saem de `scripts/`, na ordem numérica:

| Script | O que faz |
|---|---|
| `01_start.sh` | rede, container e SLAM |
| `02_rviz.sh` | RViz2 no host, com a GPU nativa |
| `03_save_map.sh` | salva o mapa, converte e arquiva a captura |
| `04_stop.sh` | encerra o SLAM e derruba o container |

!!! danger "As duas regras que mais custam caro"
    **O mapa não é salvo no ++ctrl+c++.** Só o serviço `/map_save` grava, e ele
    precisa ser chamado com o SLAM ainda rodando. Ver [Salvar o mapa](#4-salvar-e-converter-o-mapa).

    **O RViz2 não roda dentro do container.** Com a GPU exposta a viewport fica
    preta; por software cai para 1–4 FPS. A visualização vai no host.

## Como o sistema está montado

| Componente | Onde roda | Publica |
|---|---|---|
| `livox_ros_driver2` | container `livox` | `/livox/lidar` (CustomMsg), `/livox/imu` |
| FAST-LIO2 | container `livox` | `/cloud_registered`, `/Odometry`, `/path`, `/Laser_map`, TF `camera_init`→`body` |
| RViz2 | **host**, micromamba `ros_humble` | — |

O SLAM roda no container; só a visualização sai para o host, onde a GPU NVIDIA
funciona. Os dois conversam por DDS, porque o container usa `network_mode: host`.

Endereços fixos: sensor em `192.168.1.195`, host em `192.168.1.5`, interface
`enx0c3796dc8be5`, perfil NetworkManager `livox`.

---

## 1. Checklist de campo

Antes de sair:

- [ ] Sensor Livox Mid-360S
- [ ] Fonte de bancada 12 V (ou bateria 12 V com regulador)
- [ ] Cabo M12 do sensor
- [ ] Cabo RJ45
- [ ] Notebook com a imagem Docker construída e o ambiente `ros_humble` instalado
- [ ] Carregador do notebook
- [ ] Multímetro
- [ ] Chapa metálica de apoio — serve de base e ajuda a dissipar calor
- [ ] Fita ou abraçadeira para fixar o sensor
- [ ] Trena, para conferir a escala do mapa depois

Antes de energizar:

- [ ] Nada de espuma, tecido ou plástico encostado no corpo do sensor
- [ ] Pelo menos 10 mm de folga livre em volta
- [ ] Polaridade do M12 conferida no multímetro

---

## 2. Ligar

A ordem importa: conector primeiro, energia depois.

1. Fixe o sensor na chapa metálica, com o corpo de alumínio exposto ao ar.
2. Conecte o **M12** no sensor.
3. Conecte o **RJ45** no sensor e no notebook.
4. Ajuste a fonte **antes de ligar a saída**: 12 V, limite de corrente 2,5 A.
5. Confira a polaridade no multímetro.
6. Só agora ligue a saída.

### Sinais da fonte

| Leitura | Significado | Ação |
|---|---|---|
| 0,45–0,60 A, **C.V** aceso | Normal em operação | Seguir |
| Pico curto acima de 0,60 A na partida | Normal (inrush) | Seguir |
| **C.C** aceso, travado em 2,5 A, tensão caindo | Curto ou polaridade invertida | **Desligar na hora** e conferir o M12 |
| 0,00 A com a saída ligada | Circuito aberto — cabo solto ou rompido | Desligar e conferir conectores |

Com `C.C` aceso a fonte está em modo corrente constante: abandonou os 12 V para não
passar de 2,5 A. Aqui isso nunca é normal.

!!! warning "O sensor precisa de ar"
    O corpo de alumínio **é** o dissipador. Ele esquenta, e isso é esperado. Nunca o
    apoie sobre espuma, pano ou superfície isolante com ele ligado, e mantenha 10 mm
    de folga em volta. Quente ao ponto de não dar para encostar a mão: desligue e
    melhore a ventilação antes de continuar.

---

## 3. Capturar

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./01_start.sh
```

O script confere o perfil de rede, pinga o sensor, sobe o container e dispara o
SLAM. Termina com `SLAM no ar.` Se o ping falhar, ele diz exatamente o que fazer —
inclusive o comando com `sudo` que você precisa rodar à mão.

No log, `No point, skip this scan!` nas primeiras linhas é normal: são os frames que
chegam antes da IMU inicializar. `IMU Initial Done` e `Initialize the map kdtree`
indicam que engatou.

Em outro terminal:

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./02_rviz.sh
```

Espere ver no terminal:

```
[INFO] [rviz2]: OpenGl version: 4.6 (GLSL 4.6)
```

!!! success "4.6 é a GPU NVIDIA"
    Se aparecer **4.5**, está renderizando por software e vai arrastar a 1–4 FPS.
    Na janela, o esperado é `Global Status: Ok`, nuvem colorida por altura e ~31 FPS
    no canto inferior direito.

Para conferir a taxa de publicação a qualquer momento:

```bash
micromamba activate ros_humble
export ROS_DOMAIN_ID=0 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
ros2 topic hz /cloud_registered
```

O esperado é `average rate: 10.0`. Se der ~20, há duas instâncias do SLAM rodando —
pare tudo com `./04_stop.sh` e recomece.

---

## 4. Salvar e converter o mapa

!!! danger "Rode com o SLAM ainda no ar"
    O mapa só existe na memória do nó. Depois do ++ctrl+c++ não há o que salvar.

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./03_save_map.sh
```

O script chama o serviço `/map_save`, confere que o arquivo foi mesmo reescrito
agora, converte para `.ply` e arquiva os dois em:

```
capturas/<data-hora>/
├── mapa.pcd
├── mapa.ply
└── info.txt
```

Cada execução cria uma pasta nova — nada é sobrescrito. Pode chamar quantas vezes
quiser na mesma sessão; cada chamada salva o mapa acumulado até ali.

Para abrir:

```bash
CloudCompare capturas/<data-hora>/mapa.ply
```

Use sempre o `.ply`: o CloudCompare do apt não lê `.pcd`.

---

## 5. Desligar

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./04_stop.sh
```

Se nenhuma captura tiver sido arquivada desde que o SLAM subiu, o script avisa e
pede confirmação — porque encerrar descarta o mapa.

Depois, na ordem física inversa da montagem:

1. Desligue a **saída da fonte**
2. Desconecte o **M12**
3. Desconecte o **RJ45**

Nunca desconecte nada com a fonte ligada. Deixe o sensor esfriar ao ar antes de
guardar.

---

## 6. Como andar para o mapa sair bom

O FAST-LIO2 puro **não tem fechamento de laço**: não corrige deriva retroativamente.
O que entrou torto, fica torto.

- **Comece parado, 2–3 segundos.** A IMU precisa estimar o viés antes de você se
  mover. Sair andando na hora estraga a inicialização.
- **Ande devagar**, em ritmo de caminhada lenta.
- **Evite giros bruscos.** Rotação rápida é o que mais gera deriva.
- **Mantenha o sensor estável**, na mesma altura, sem balançar.
- **Passe por portas e quinas devagar.** Geometria bem definida é o que ancora a
  estimativa; corredor liso e sala vazia são o pior caso.
- **Feche o laço**: volte pelo mesmo caminho até o ponto de partida. Mesmo sem
  correção automática, o quanto o fim não bate com o começo é a sua medida de deriva.
- **Prefira várias capturas curtas a uma longa.** Chame o `03_save_map.sh` em pontos
  intermediários; se o final derivar, os parciais continuam bons.

Vidro, água e metal polido degradam a estimativa, assim como áreas abertas sem nada
por perto. Podendo escolher, comece por um espaço fechado com paredes e quinas.

---

## 7. Diagnóstico rápido

Ver [Problemas comuns](problemas.md) para a tabela completa de sintoma → causa →
ação, incluindo os erros de DDS, GPU e salvamento de mapa que custaram caro para
descobrir.
