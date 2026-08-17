# Livox Mid-360S — Guia de Campo / Field Guide

Documentação de um sensor Livox Mid-360S: do primeiro teste elétrico na bancada até rodar em ROS 2 Humble dentro de Docker, visualizar no RViz2 e montar no Unitree Go2 EDU com suporte impresso em 3D.

<div class="grid cards" markdown>

-   :flag_br: **Português**

    ---

    Guia completo, do multímetro ao SLAM.

    [:octicons-arrow-right-24: Começar](pt/index.md)

-   :uk: **English**

    ---

    Full guide, from multimeter to SLAM.

    [:octicons-arrow-right-24: Start here](en/index.md)

</div>

## O que tem aqui / What's inside

| | |
|---|---|
| :material-flash: | Alimentação segura: faixa 9–27 V, testes com multímetro, limite de corrente |
| :material-docker: | Imagem Docker com ROS 2 Humble + Livox SDK2 + `livox_ros_driver2` |
| :material-eye: | Visualização no RViz2 e ajustes para densidade de nuvem |
| :material-printer-3d: | Suporte e gaiola de proteção paramétricos (`.scad` + `.stl`) |
| :material-robot: | Integração com o Unitree Go2 EDU (alimentação, rede, ROS distribuído) |

!!! warning "Aviso"
    Este material documenta uma montagem real de bancada. Confira as medidas e tensões
    contra o manual oficial do seu sensor antes de energizar qualquer coisa.
