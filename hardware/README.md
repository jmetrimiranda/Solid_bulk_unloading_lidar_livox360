# Suporte + gaiola — Mid-360S no Unitree Go2 EDU

Arquivo único e paramétrico (`suporte_livox_go2.scad`) que gera três peças. Abra no OpenSCAD, mude `PECA` no topo, F6 para renderizar, F7 para exportar STL. Os STLs já vêm prontos com os valores padrão — mas **os padrões são estimativas**: valide com o gabarito antes de imprimir o resto.

## Ordem de trabalho

1. **Imprima `gabarito.stl`** (placa de 2 mm, ~5 min, pouquíssimo filamento). Encoste na base do sensor: os quatro furos M3 têm que coincidir sem forçar, e o círculo gravado tem que contornar o corpo.
2. Se não bater, meça com paquímetro e corrija `furo_dx`, `furo_dy`, `corpo_d` no topo do `.scad`. Reimprima o gabarito. Repita até fechar.
3. Só então imprima `base.stl` e `gaiola.stl`.

## Medidas que você precisa conferir

| Variável | O que é | Padrão |
|---|---|---|
| `furo_dx`, `furo_dy` | distância centro a centro dos 4 furos M3 da base do sensor | 44 mm |
| `corpo_d` | diâmetro do corpo | 66 mm |
| `altura_sensor` | base até o topo da cúpula | 62 mm |
| `loc_x`, `loc_y`, `loc_d` | posição e diâmetro do furo de localização | 0 / 26 / 4,2 mm |
| `doca_dx`, `doca_dy` | furos da doca de expansão do Go2 | 60 mm |

Os furos da doca saem como **rasgos alongados** justamente para perdoar erro de medida: mesmo errando alguns milímetros, os parafusos ainda entram.

## Restrições que o projeto respeita

- **Térmica.** O manual pede ≥10 mm de ar em volta e recomenda base metálica plana de ≥3 mm com ≥10 000 mm² expostos. Plástico é isolante: coloque uma **chapa de alumínio de 3 mm (100×100 mm)** entre o sensor e a base impressa. A base já tem rasgos de ventilação.
- **Sem carga sobre o sensor.** A gaiola descarrega tudo na base, não no corpo do sensor — nada apoia sobre ele.
- **Óptica.** Os postes atravessam o campo de visão e cada um apaga um setor da nuvem. Com 3 postes de 7 mm a 45 mm do centro, some ~8° cada, ~7% dos 360°. Use `poste_giro` para alinhar um poste com uma direção que já é cega (para trás, sobre o corpo do robô) e `poste_d` para afinar (mínimo prático: 5 mm em PETG).
- **Cabo.** Furo central de 16 mm para a saída do M12 e dois furos de 4 mm para abraçadeira (alívio de tração).

## Impressão

- **Material: PETG ou ASA, não PLA.** O sensor esquenta e o robô pega sol; PLA amolece por volta de 60 °C e a peça deforma.
- Paredes: 4 perímetros. Preenchimento: 40% na base, 60% na gaiola (os postes são finos).
- Sem suportes em nenhuma das três peças. Base e gabarito deitados; gaiola em pé, como modelada.
- A espiga dos postes sai 0,25 mm menor que o encaixe — deve entrar com pressão leve. Se ficar folgada, uma gota de cianoacrilato resolve; se ficar apertada demais, aumente `encaixe_d`.

## Parafusos

- 4× **M3×8** para prender o sensor (rosca de 5 mm de profundidade no sensor — não passe de 8 mm de comprimento útil, ou o parafuso bate no fundo).
- 4× **M4** para a doca do Go2 (comprimento depende da doca).
