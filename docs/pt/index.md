# Visão geral

Este guia acompanha um Livox Mid-360S do estado "acabou de chegar na caixa" até uma nuvem de pontos girando no RViz2 e o sensor montado nas costas de um Unitree Go2 EDU.

## Escada de validação

Cada degrau confirma uma camada. Se algo falhar, você sabe exatamente onde procurar.

| # | Degrau | Como sei que passou |
|---|--------|---------------------|
| 1 | Elétrica | fonte marca ~0,55 A em 12 V, zumbido do espelho |
| 2 | Enlace | LEDs da porta Ethernet piscando |
| 3 | Rede | `ping` responde em menos de 2 ms |
| 4 | Driver | launch sobe sem erro, tópicos aparecem |
| 5 | Dados | `/livox/lidar` a 10 Hz, `/livox/imu` a 200 Hz |
| 6 | Visual | nuvem pintando a sala no RViz2 |

## O sensor em números

| Item | Valor |
|---|---|
| Campo de visão | 360° × 59° (−7° a +52°) |
| Taxa de pontos | 200 000 pts/s |
| Tensão | 9–27 V DC (recomendado: 12 V) |
| Consumo típico | ~6,5 W |
| Massa | ~265 g |
| Conector | M12 A-code, 12 pinos, macho |
| Fixação | 4 furos M3, 5 mm de profundidade |
| IP de fábrica | `192.168.1.1XX` (XX = 2 últimos dígitos do nº de série) |

## Já montou? Vá direto ao runbook

Se o hardware já está validado e você só quer capturar um mapa hoje, pule tudo e vá
para o **[Runbook de campo](runbook.md)**: checklist, sequência de ligar, os quatro
scripts de `scripts/` e a tabela de diagnóstico.

## Ordem de leitura

1. [Hardware e alimentação](hardware.md) — o que veio na caixa e como energizar sem queimar nada
2. [Teste de bancada](bancada.md) — multímetro, polaridade, primeira partida
3. [Docker + ROS 2 + RViz2](software.md) — imagem, rede, driver, visualização
4. [Cobertura e varredura](cobertura.md) — como extrair o máximo do sensor
5. [Suporte impresso 3D](suporte.md) — arquivos e impressão
6. [Integração com o Go2](go2.md) — alimentação, rede e ROS distribuído
7. [FAST-LIO2 e SLAM](slam.md) — o próximo passo
