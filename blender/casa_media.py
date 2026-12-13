"""casa_media — sobrado do print "casa média".

Térreo de pedra, andar de cima em enxaimel um pouco saliente (balanço), telhado principal com a cumeeira
em X e uma água-furtada na frente, ala à direita com a cumeeira em Y (empenas para a frente e para trás),
sacada na empena de trás, chaminé alta de pedra com hera na empena esquerda, telheiro de lenha na frente
da ala, ervas penduradas, banco, vasos, barris e caixotes. Origem = centro do chão; frente = −Y.
"""
import math

import vila_parts as P
from vila_parts import Wall, Rz

VIEW_SCALE = 62
VIEW_Z = 12

STONE = 8.0  # topo do térreo de pedra
FLOOR = 1.1  # piso interno (topo dos degraus)
# corpo principal
MX0, MX1, MY = -14.0, 6.0, 7.0
M_EAVE, M_RIDGE = 15.0, 23.0
# ala
WX0, WX1, WY = 6.0, 18.0, 9.0
W_EAVE, W_RIDGE = 14.0, 20.5
J = 0.5  # balanço do andar de cima


def volumes(k):
    # térreo de pedra + rodapé
    k.box(((MX0 + MX1) / 2, 0, 0), (MX1 - MX0, 2 * MY, STONE), "Pedra")
    k.box(((WX0 + WX1) / 2, 0, 0), (WX1 - WX0, 2 * WY, STONE), "Pedra")
    k.box(((MX0 + MX1) / 2, 0, 0), (MX1 - MX0 + 0.5, 2 * MY + 0.5, 1.0), "Pedra")
    k.box(((WX0 + WX1) / 2, 0, 0), (WX1 - WX0 + 0.5, 2 * WY + 0.5, 1.0), "Pedra")
    # andar de cima (reboco) e sótãos
    ux0, ux1, uy = MX0 - J, MX1 - J, MY + J
    k.box(((ux0 + ux1) / 2, 0, STONE), (ux1 - ux0, 2 * uy, M_EAVE - STONE), "Reboco")
    P.attic(k, ((ux0 + ux1) / 2, 0), 0.0, ux1 - ux0, uy, M_EAVE, M_RIDGE)
    wx0, wx1, wy = WX0 - J, WX1 + J, WY + J
    k.box(((wx0 + wx1) / 2, 0, STONE), (wx1 - wx0, 2 * wy, W_EAVE - STONE), "Reboco")
    P.attic(k, ((wx0 + wx1) / 2, 0), math.pi / 2, 2 * wy, (wx1 - wx0) / 2, W_EAVE, W_RIDGE)
    # vigas do balanço: faixa e pontas dos barrotes
    for (o, u, n, length) in (((ux0, -uy), (1, 0, 0), (0, -1, 0), ux1 - ux0), ((ux1, uy), (-1, 0, 0), (0, 1, 0), ux1 - ux0),
                              ((ux0, uy), (0, -1, 0), (-1, 0, 0), 2 * uy), ((wx0, -wy), (1, 0, 0), (0, -1, 0), wx1 - wx0),
                              ((wx1, wy), (-1, 0, 0), (0, 1, 0), wx1 - wx0), ((wx1, -wy), (0, 1, 0), (1, 0, 0), 2 * wy)):
        w = Wall(o, u, n)
        w.box(k, length / 2, STONE - 0.75, (length + 0.4, 0.9, 0.75), "Madeira", out=0.0)
        nb = int(length / 1.6)
        for i in range(nb):
            w.box(k, (i + 0.5) * length / nb, STONE - 1.25, (0.5, J + 0.6, 0.5), "Madeira", out=-J / 2 + 0.05)
    return (ux0, ux1, uy), (wx0, wx1, wy)


def timbers(k, main, wing):
    ux0, ux1, uy = main
    wx0, wx1, wy = wing
    zb, hh = STONE + 1.6, 3.0
    # principal, frente: 3 janelas com floreira
    front = Wall((ux0, -uy), (1, 0, 0), (0, -1, 0))
    fl = ux1 - ux0
    wins = [3.6, 9.2, 15.2]
    P.timber_wall(k, front, fl, STONE, M_EAVE, [(s, 2.6, zb, zb + hh) for s in wins])
    for s in wins:
        P.window(k, front, s, zb, 2.6, hh, flowers=True)
    # principal, fundos: 2 janelas
    back = Wall((ux1, uy), (-1, 0, 0), (0, 1, 0))
    bw = [5.0, 13.5]
    P.timber_wall(k, back, fl, STONE, M_EAVE, [(s, 2.6, zb, zb + hh) for s in bw])
    for s in bw:
        P.window(k, back, s, zb, 2.6, hh)
    # principal, empena oeste (atrás da chaminé) e leste (acima da ala)
    west = Wall((ux0, uy), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, west, 2 * uy, STONE, M_EAVE, [(4.0, 2.2, zb, zb + 2.6)])
    P.window(k, west, 4.0, zb, 2.2, 2.6)
    P.gable_timber(k, west, uy, M_EAVE, M_RIDGE)
    P.window(k, west, uy + 3.2, M_EAVE + 1.6, 1.8, 2.0, shutters=False)
    east = Wall((ux1, -uy), (0, 1, 0), (1, 0, 0))
    P.gable_timber(k, east, uy, M_EAVE, M_RIDGE)
    # ala, frente: janela com floreira + armação da empena
    wf = Wall((wx0, -wy), (1, 0, 0), (0, -1, 0))
    wl = wx1 - wx0
    P.timber_wall(k, wf, wl, STONE, W_EAVE, [(wl / 2, 2.6, zb, zb + 2.8)])
    P.window(k, wf, wl / 2, zb, 2.6, 2.8, flowers=True)
    P.gable_timber(k, wf, wl / 2, W_EAVE, W_RIDGE)
    # ala, fundos: porta da sacada + empena
    wb = Wall((wx1, wy), (-1, 0, 0), (0, 1, 0))
    P.timber_wall(k, wb, wl, STONE, W_EAVE, [(wl / 2, 2.8, STONE + 0.5, STONE + 5.0)], braces=True)
    P.door(k, wb, wl / 2, STONE + 0.5, dw=2.8, dh=4.5)
    P.balcony(k, wb, wl / 2, STONE + 0.1, 6.4, 2.4)
    P.gable_timber(k, wb, wl / 2, W_EAVE, W_RIDGE)
    # ala, lado leste: 2 janelas
    we = Wall((wx1, -wy), (0, 1, 0), (1, 0, 0))
    ew = [5.0, 14.0]
    P.timber_wall(k, we, 2 * wy, STONE, W_EAVE, [(s, 2.6, zb, zb + 2.8) for s in ew])
    for s in ew:
        P.window(k, we, s, zb, 2.6, 2.8)
    # cantos (pilares grossos)
    for (x, y) in ((ux0, -uy), (ux0, uy), (wx1, -wy), (wx1, wy), (wx0, -wy), (wx0, wy)):
        k.box((x, y, STONE), (1.0, 1.0, (M_EAVE if x == ux0 else W_EAVE) - STONE), "Madeira")


def roofs(k, main, wing):
    ux0, ux1, uy = main
    wx0, wx1, wy = wing
    P.roof(k, ((ux0 + ux1) / 2, 0), 0.0, ux1 - ux0, uy, M_EAVE, M_RIDGE, moss=6)
    P.roof(k, ((wx0 + wx1) / 2, 0), math.pi / 2, 2 * wy, (wx1 - wx0) / 2, W_EAVE, W_RIDGE, moss=4)
    # água-furtada na frente do telhado principal
    dx, dw = -6.0, 4.2
    y0, y1 = -uy + 0.9, -0.6
    k.box((dx, (y0 + y1) / 2, 15.6), (dw, y1 - y0, 4.9), "Reboco")
    P.attic(k, (dx, (y0 + y1) / 2), math.pi / 2, y1 - y0, dw / 2, 20.5, 22.7)
    dwall = Wall((dx - dw / 2, y0), (1, 0, 0), (0, -1, 0))
    for s in (0.3, dw - 0.3):
        dwall.box(k, s, 16.0, (0.6, 0.5, 4.5), "Madeira", out=0.3)
    dwall.box(k, dw / 2, 20.0, (dw, 0.5, 0.5), "Madeira", out=0.3)
    P.window(k, dwall, dw / 2, 17.4, 1.9, 2.2, shutters=False)
    P.roof(k, (dx, (y0 + y1) / 2), math.pi / 2, y1 - y0, dw / 2, 20.5, 22.7, ov_x=0.7, ov_y=0.6, moss=1, step=0.95,
           ridge=True)


def front(k, main, wing):
    ux0, ux1, uy = main
    gf = Wall((MX0, -MY), (1, 0, 0), (0, -1, 0))  # térreo, frente
    ds = 9.0  # porta em x = −5
    P.door(k, gf, ds, FLOOR, dw=3.6, dh=5.8)
    P.steps(k, gf, ds, 5.0, n=2, rise=FLOOR / 2)
    P.lamp(k, gf, ds - 3.0, 4.6)
    for s in (3.2, 15.6):
        P.window(k, gf, s, 3.0, 2.2, 2.4)
    P.bench(k, MX0 + 15.6, -MY - 2.2, length=4.0)
    P.pot(k, MX0 + ds - 3.2, -MY - 1.2)
    P.pot(k, MX0 + ds + 3.1, -MY - 1.0, 0.85)
    P.pot(k, MX0 + 11.8, -MY - 1.1, 0.7)
    # telheiro de lenha na frente da ala
    wf = Wall((WX0, -WY), (1, 0, 0), (0, -1, 0))
    P.woodshed(k, wf, 1.2, WX1 - WX0 - 1.2, 3.6, 6.6)


def west_side(k, main):
    ux0, ux1, uy = main
    P.chimney(k, MX0 - 2.4, -1.0, 28.0, -1, -1, base=(4.6, 5.2), shaft=(3.4, 3.8), z_step=10.0, ivy=110)
    P.barrel(k, MX0 - 2.0, -MY - 2.0)
    P.barrel(k, MX0 - 4.4, -MY - 0.8, 0.85)
    P.crate(k, MX0 - 3.2, MY - 1.0, 1.8, 0.2)


def back_side(k, main):
    gb = Wall((MX1, MY), (-1, 0, 0), (0, 1, 0))  # térreo, fundos (s=0 em x=6)
    P.herbs(k, gb, 11.5, 17.5, 6.6, n=4)
    P.window(k, gb, 7.0, 3.0, 2.2, 2.4)
    P.crate(k, MX1 - 3.0, MY + 1.6, 1.7, 0.3)
    P.crate(k, MX1 - 3.0, MY + 1.6, 1.3, 0.9, z=1.7)
    P.barrel(k, MX1 - 6.0, MY + 1.6, 0.9)
    # janela do térreo da ala (leste) e telheiro nos fundos da ala
    ge = Wall((WX1, -WY), (0, 1, 0), (1, 0, 0))
    P.window(k, ge, 9.0, 3.0, 2.2, 2.4)
    P.crate(k, WX1 + 1.8, -WY + 3.0, 1.6, -0.3)


def build(k):
    P.ground(k, -22.0, 24.0, -17.0, 14.5, path=(MX0 + 9.0, -MY - 6.6, 5.0, 5.2))
    main, wing = volumes(k)
    timbers(k, main, wing)
    roofs(k, main, wing)
    front(k, main, wing)
    west_side(k, main)
    back_side(k, main)
    P.tufts(k, [(-20, -15), (-8, -14.5), (21, -14), (22, 9), (-19, 12), (3, 12.6), (14, -15.4), (-16, 6)])
