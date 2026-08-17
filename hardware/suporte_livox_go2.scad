// =====================================================================
//  Suporte + gaiola de protecao — Livox Mid-360S sobre Unitree Go2 EDU
//  v2 — base casada com o "back load installation hole map" do Go2
//  Imprima PRIMEIRO a peca "gabarito" (~5 min) para validar as medidas.
// =====================================================================

// "gabarito" | "base" | "gaiola" | "montado"
PECA = "gabarito";

/* ---------------- SENSOR — CONFERIR COM PAQUIMETRO ------------------- */
furo_dx        = 44;    // furos M3 da base do sensor: centro a centro em X
furo_dy        = 44;    // idem em Y
furo_m3        = 3.4;   // furo passante M3 com folga
loc_d          = 4.2;   // furo de localizacao (locating hole)
loc_x          = 0;
loc_y          = 26;
usa_loc        = true;
corpo_d        = 66;    // diametro do corpo
altura_sensor  = 62;    // base -> topo da cupula

/* ---------------- DORSO DO GO2 --------------------------------------- */
// Do desenho oficial: as fileiras de furos ficam em y = +-29 e y = +-37
// (espacamentos 58,00 e 74,00 mm). A posicao longitudinal varia, entao a
// placa usa RASGOS ao longo de X — o parafuso acha o rasgo em qualquer ponto.
go2_linhas     = [29, 37];   // meias-distancias das fileiras
go2_furo_d     = 4.5;        // M4 com folga
rasgo_x        = 74;         // comprimento util de cada rasgo

/* ---------------- PROJETO -------------------------------------------- */
base_x         = 132;   // comprimento da placa (eixo do robo)
base_y         = 96;    // largura
base_esp       = 6;
chanfro        = 10;
poste_d        = 7;     // postes da gaiola (menor = menos oclusao optica)
poste_n        = 3;
poste_giro     = 60;    // gira o trio: aponte um poste para tras
folga_lateral  = 12;    // ar em volta do sensor (Livox pede >= 10 mm)
folga_topo     = 14;
anel_esp       = 6;
anel_larg      = 9;
encaixe_d      = 7.2;
encaixe_prof   = 5;

$fn = 72;
raio_postes = corpo_d/2 + folga_lateral;

// ---------------------------------------------------------------------
module furos_sensor(d, h) {
    for (sx = [-1, 1], sy = [-1, 1])
        translate([sx*furo_dx/2, sy*furo_dy/2, -1]) cylinder(d = d, h = h + 2);
    if (usa_loc) translate([loc_x, loc_y, -1]) cylinder(d = loc_d, h = h + 2);
}

module rasgos_go2(h) {
    for (l = go2_linhas, s = [-1, 1])
        translate([0, s*l, -1])
            hull() for (dx = [-rasgo_x/2, rasgo_x/2])
                translate([dx, 0, 0]) cylinder(d = go2_furo_d, h = h + 2);
}

module placa(lx, ly, esp) {
    hull() for (sx = [-1, 1], sy = [-1, 1])
        translate([sx*(lx/2 - chanfro), sy*(ly/2 - chanfro), 0])
            cylinder(r = chanfro, h = esp);
}

// --------- 1. GABARITO: placa de teste, valida os furos ---------------
module gabarito() {
    difference() {
        union() {
            placa(96, 96, 2);
            difference() {
                cylinder(d = corpo_d + 3, h = 2.8);
                translate([0, 0, -1]) cylinder(d = corpo_d, h = 5);
            }
        }
        furos_sensor(furo_m3, 3);
        for (s = [-1, 1]) translate([0, s*29, -1])
            hull() for (dx = [-20, 20])
                translate([dx, 0, 0]) cylinder(d = go2_furo_d, h = 5);
        translate([0, -40, 1.2])
            linear_extrude(1.2) text("GABARITO", size = 6, halign = "center");
    }
}

// --------- 2. BASE: sensor em cima, dorso do Go2 embaixo --------------
module base() {
    difference() {
        union() {
            placa(base_x, base_y, base_esp);
            for (i = [0 : poste_n - 1])
                rotate([0, 0, poste_giro + i*360/poste_n])
                    translate([raio_postes, 0, 0])
                        cylinder(d = encaixe_d + 5, h = base_esp);
        }
        furos_sensor(furo_m3, base_esp);
        for (sx = [-1, 1], sy = [-1, 1])
            translate([sx*furo_dx/2, sy*furo_dy/2, -0.1]) cylinder(d = 6.4, h = 3.2);
        rasgos_go2(base_esp);
        for (i = [0 : poste_n - 1])
            rotate([0, 0, poste_giro + i*360/poste_n])
                translate([raio_postes, 0, base_esp - encaixe_prof])
                    cylinder(d = encaixe_d, h = encaixe_prof + 1);
        translate([-base_x/2 + 20, 0, -1]) cylinder(d = 17, h = base_esp + 2);
        for (sy = [-1, 1])
            translate([-base_x/2 + 20, sy*14, -1]) cylinder(d = 4.2, h = base_esp + 2);
        for (a = [0 : 45 : 359])
            rotate([0, 0, a + 22]) translate([33, 0, -1])
                cylinder(d = 8, h = base_esp + 2);
        for (sx = [-1, 1])
            translate([sx*(base_x/2 - 16), 0, -1]) cylinder(d = 14, h = base_esp + 2);
    }
}

// --------- 3. GAIOLA: anel para-choque sobre postes finos -------------
module gaiola() {
    h_poste = altura_sensor + folga_topo;
    for (i = [0 : poste_n - 1])
        rotate([0, 0, poste_giro + i*360/poste_n])
            translate([raio_postes, 0, 0]) {
                cylinder(d = poste_d, h = h_poste);
                translate([0, 0, -encaixe_prof])
                    cylinder(d = encaixe_d - 0.25, h = encaixe_prof + 0.1);
            }
    translate([0, 0, h_poste]) difference() {
        cylinder(r = raio_postes + poste_d/2, h = anel_esp);
        translate([0, 0, -1])
            cylinder(r = raio_postes + poste_d/2 - anel_larg, h = anel_esp + 2);
    }
}

module montado() {
    color("DimGray") base();
    color("SteelBlue") translate([0, 0, base_esp]) {
        cylinder(d = corpo_d, h = altura_sensor - corpo_d/2);
        translate([0, 0, altura_sensor - corpo_d/2]) sphere(d = corpo_d);
    }
    color("Tomato") translate([0, 0, base_esp]) gaiola();
}

if      (PECA == "gabarito") gabarito();
else if (PECA == "base")     base();
else if (PECA == "gaiola")   gaiola();
else                         montado();
