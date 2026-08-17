# Teste de bancada

O objetivo desta página é uma coisa só: **nunca energizar o sensor sem saber qual fio é o positivo**.

![Diagrama do teste de bancada](../assets/img/diagrama_teste_bancada.svg){ width="100%" }

## Glossário

| Nome | O que é |
|---|---|
| **Fonte** | fonte de bancada, ajustada em 12 V com limite de 2,5 A |
| **Jacarés** | cabos com garra: vermelho no borne **+**, preto no **−** (verde/terra fica vazio) |
| **Rabicho** | o cabo divisor do sensor (M12 + RJ45 + dois fios) |

## Passo a passo

!!! danger "Regra de ouro"
    A fonte fica **desligada** em todos os passos, exceto onde estiver escrito o contrário.

### 1. Preparar as pontas

Os fios do rabicho precisam de **cobre à mostra** — jacaré mordendo isolamento não faz contato.
Descasque **~10 mm** e torça os fiozinhos. Se o cobre for prateado, é estanhado de fábrica: serve igual.

### 2. Teste de curto (fonte desligada, rabicho solto)

Multímetro em **2000 Ω** ou continuidade, uma ponta em cada fio do rabicho.

- **"1" / OL, sem bip** → certo, siga
- **~0 Ω ou bipando** → há cobre encostando entre vermelho e preto; ajeite antes de qualquer coisa

### 3. Prender os jacarés

Vermelho no fio vermelho, preto no fio preto, mordendo o **cobre**, com as garras afastadas uma da outra.

### 4. Teste de polaridade (fonte LIGADA, sensor ainda fora)

Multímetro em **V⎓, faixa 20**. Ponta vermelha no lado vermelho, preta no lado preto.

| Leitura | Significado |
|---|---|
| **+12,0x V** | cadeia inteira correta — pode avançar |
| **−12,0x V** | jacarés trocados: desligue, inverta, meça de novo |
| **0 V ou oscilando** | garra no plástico ou mau contato |

!!! danger "Nunca meça a fonte com o multímetro em posição A (amperes)"
    Amperímetro se liga em série com a carga. Direto nos bornes é curto-circuito —
    e o jack de 20 A da maioria dos multímetros baratos **não tem fusível**.

### 5. Conectar o sensor

Desligue a fonte. Encaixe o **M12** e aperte a rosca até não sobrar folga.
Plugue o **RJ45** na porta Ethernet do PC (empurre até o clique).

### 6. Ligar e observar

| Sinal | Significado | O que fazer |
|---|---|---|
| 12,09 V · **0,5–0,6 A** · C.V · zumbido | tudo certo | seguir para o `ping` |
| **C.C** aceso · 2,5 A travado · tensão caindo | curto ou polaridade invertida | **desligar imediatamente** |
| 12,09 V · **0.000 A** · silêncio | mau contato | sem pressa: medir 12 V nas garras |
| cheiro ou peça quente | algo já danificado | desligar e **não religar** |

!!! tip "Referência de normalidade"
    Com ~6,5 W, o corpo de alumínio fica **morno** depois de alguns minutos — o metal é
    o dissipador. Quente a ponto de incomodar o toque não é normal; fio esquentando também não.
