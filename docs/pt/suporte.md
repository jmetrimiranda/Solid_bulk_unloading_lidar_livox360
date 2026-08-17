# Suporte impresso 3D

Três peças, um arquivo paramétrico. Testado para impressão em **Bambu Lab A1** (bico 0,4 mm).

![Conjunto montado](../assets/img/montado.png){ width="520" }

## Arquivos

| Arquivo | O que é |
|---|---|
| [`gabarito.stl`](../assets/stl/gabarito.stl) | placa de teste de 2 mm — **imprima esta primeiro** |
| [`base.stl`](../assets/stl/base.stl) | placa: sensor em cima, dorso do Go2 embaixo |
| [`gaiola.stl`](../assets/stl/gaiola.stl) | anel para-choque sobre três postes |
| [`suporte_livox_go2.scad`](../assets/stl/suporte_livox_go2.scad) | fonte paramétrica (OpenSCAD) |

## Por que começar pelo gabarito

Os STLs saem com medidas **estimadas**. O gabarito é uma placa de 2 mm que imprime em ~5 minutos e gasta quase nada de filamento: encoste na base do sensor e veja se os quatro furos M3 coincidem sem forçar.

Não bateu? Meça com paquímetro, corrija no `.scad` e reimprima só o gabarito. Repita até fechar — aí sim imprima base e gaiola.

```scad
furo_dx = 44;   // furos M3 do sensor: centro a centro em X
furo_dy = 44;   // idem em Y
corpo_d = 66;   // diâmetro do corpo
altura_sensor = 62;
```

Para gerar STL depois de editar: abra no OpenSCAD, mude `PECA` no topo, ++f6++ para renderizar, ++f7++ para exportar.

## Como a base casa com o Go2

![Vista superior da base](../assets/img/base_topo.png){ width="480" }

O desenho oficial do dorso do Go2 mostra as fileiras de furos em espaçamentos de **58,00 e 74,00 mm** na transversal. A base usa **rasgos longitudinais** nessas quatro linhas (y = ±29 e y = ±37 mm): a posição transversal fica travada pelo desenho e a longitudinal fica livre, então erro de medida ao longo do corpo do robô não impede a montagem.

## Restrições respeitadas pelo projeto

**Térmica.** O manual pede ≥10 mm de ar em volta e recomenda base metálica plana de ≥3 mm com ≥10 000 mm² expostos. Plástico é isolante: coloque uma **chapa de alumínio de 3 mm (~100×100 mm)** entre o sensor e a peça impressa. A base já tem rasgos de ventilação.

**Sem carga sobre o sensor.** A gaiola descarrega tudo na base; nada apoia sobre o corpo do sensor.

**Óptica.** Os postes atravessam o campo de visão. Três postes de 7 mm a 45 mm do centro apagam ~8° cada — cerca de **7% dos 360°**. Não existe proteção da cúpula sem esse custo. O que dá para fazer:

- `poste_giro` — alinhe um poste com uma direção que já é cega (para trás, sobre o corpo do robô)
- `poste_d` — afine até 5 mm (mínimo prático em PETG)
- `poste_n = 0` na prática: imprima só a base, sem gaiola

**Cabo.** Furo de 17 mm para a saída do M12 e dois furos de 4,2 mm para abraçadeira (alívio de tração).

## Impressão na Bambu Lab A1

| Ajuste | Valor |
|---|---|
| Material | **PETG** (ou ASA). Não PLA. |
| Bico / camada | 0,4 mm / 0,2 mm |
| Paredes | 4 perímetros |
| Preenchimento | 40% na base, 60% na gaiola |
| Suportes | nenhum |
| Brim | recomendado na gaiola (postes finos e altos, mesa móvel) |
| Orientação | base e gabarito deitados; gaiola em pé, como modelada |

!!! danger "Por que não PLA"
    O sensor esquenta e o robô pega sol. PLA amolece por volta de 60 °C e a peça
    deforma sob carga — justamente onde ela precisa segurar 265 g de sensor.

Tempo estimado na A1: gabarito ~6 min, base ~1 h 40, gaiola ~1 h 10.

## Parafusos

| Onde | Especificação |
|---|---|
| Sensor → base | 4× **M3×8** (a rosca no sensor tem 5 mm; não passe de 8 mm úteis) |
| Base → dorso do Go2 | 4× **M4** (comprimento conforme a doca) |
| Postes → base | encaixe por pressão; folga de 0,25 mm. Cianoacrilato se ficar frouxo. |
