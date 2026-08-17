# Hardware e alimentação

## O que vem na caixa

O sensor sai com o **cabo divisor 1-para-3** (aqui chamado de **rabicho**):

| Ponta | Vai para |
|---|---|
| **M12 fêmea** (rosca prateada) | o sensor |
| **RJ45 blindado** | porta Ethernet do PC ou do robô |
| **Dois fios, vermelho e preto** | a fonte de 12 V |

!!! note "Rabicho"
    A Livox é explícita: o cabo divisor é para **teste e depuração**. Para uso
    embarcado permanente, o recomendado é um cabo customizado com conector M12 IP67.

## Alimentação — as regras

A etiqueta na lateral do sensor diz **DC 9V–27V**. Isso é a especificação, não um alerta.

=== "Faça"

    - Ajuste **12 V** (é a tensão recomendada pela Livox)
    - Limite de corrente em **2–3 A** — folga sobre os ~0,55 A típicos
    - Ajuste a tensão **antes** de conectar qualquer fio
    - Confira a polaridade com multímetro antes de energizar

=== "Não faça"

    - **5 V não liga o sensor** — está abaixo do mínimo de 9 V
    - **Não use 27 V** "porque cabe" — é o teto absoluto, sem margem
    - **Não ligue direto na bateria do Go2** (28,8 V nominal, 33,6 V carregada)
    - Não energize sem saber qual fio é o positivo

## Ajustar o limite de corrente

O display de uma fonte de bancada mostra a corrente **medida**, não a configurada. Por isso o valor "volta para zero" quando não há carga — é o comportamento correto.

Para conferir e ajustar o limite:

1. Encoste as pontas + e − uma na outra (curto proposital: é para isso que existe o modo C.C)
2. O display passa a mostrar o limite e acende **C.C**
3. Gire o botão CURRENT até **2,5 A**
4. Separe as pontas — volta para 12 V / 0.000 A / **C.V**

## Descobrir o IP do sensor

Todo Mid-360S sai de fábrica com IP estático **192.168.1.1XX**, onde **XX são os dois últimos dígitos do número de série** — impresso na etiqueta ao lado do QR code, no corpo do sensor.

```
Nº de série ARMCP8H0052495  →  IP 192.168.1.195
```

## Cuidados físicos

- **Não toque na cúpula azul.** É a janela óptica; digital espalha o feixe e suja a nuvem.
- Limpeza: ar comprimido, álcool isopropílico ou pano de lente.
- O sensor **não pode receber carga externa** — nada apoiado em cima dele.
- Deixe **no mínimo 10 mm de ar** em volta para não sufocar a dissipação.
- O manual recomenda base **metálica plana de ≥3 mm** com ≥10 000 mm² expostos ao ar.
