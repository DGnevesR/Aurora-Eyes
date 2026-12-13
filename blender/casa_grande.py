"""casa_grande — casarão do print "casa grande".

Térreo de pedra com galeria de três arcos na frente (porta no arco do meio, lampiões, escadaria), dois
andares de enxaimel com sacada corrida no primeiro, duas empenas na fachada com janelas salientes, torre
redonda no canto da frente com telhado cônico e cata-vento, ala baixa de cada lado (telheiros de lenha),
chaminé de pedra com hera nos fundos e outra no telhado, águas-furtadas e empena nos fundos, poço,
bancos, barris, ervas e chão arredondado com borda de pedras. Origem = centro do chão; frente = −Y.
"""
import math

import vila_parts as P
from vila_parts import Wall

VIEW_SCALE = 84
VIEW_Z = 15

STONE, F1, EAVE, RIDGE = 8.0, 14.0, 19.5, 28.5
FLOOR = 1.2
MX0, MX1 = -15.0, 13.0
UX0, UX1, UY = -15.5, 13.0, 8.5  # andares de cima (balanço de 0,5 na frente/fundos)
GABLES = (-7.0, 4.5)  # empenas da fachada (x do centro)
TOWER = (13.0, -8.5, 4.5)


def front_wall(y, x0=UX0):
    return Wall((x0, y), (1, 0, 0), (0, -1, 0))


def main_block(k):
    # térreo: corpo de pedra atrás da galeria + blocos das pontas + rodapé
    k.box(((MX0 + MX1) / 2, 2.0, 0), (MX1 - MX0, 12.0, STONE), "Pedra")
    k.box((-13.75, -6.0, 0), (2.5, 4.0, STONE), "Pedra")
    k.box((10.75, -6.0, 0), (4.5, 4.0, STONE), "Pedra")
    k.box(((MX0 + MX1) / 2, 2.0, 0), (MX1 - MX0 + 0.5, 12.5, 1.0), "Pedra")
    # galeria: piso, forro, arcada
    k.box((-2.0, -5.4, 0), (21.0, 2.8, FLOOR), "Calcamento")
    k.box((-2.0, -5.4, STONE - 0.6), (21.0, 2.8, 0.6), "Madeira")
    arc_w = Wall((-12.5, -6.8), (1, 0, 0), (0, -1, 0))
    P.arcade(k, arc_w, 0.0, 3, 5.0, 1.5, 4.0, STONE)
    back = Wall((MX0, -4.0), (1, 0, 0), (0, -1, 0))  # parede do fundo da galeria
    P.door(k, back, 13.0, FLOOR, dw=3.4, dh=4.8)
    P.notice(k, back, 6.5, 3.2)
    P.window(k, back, 19.5, 2.8, 2.2, 2.4, shutters=False)
    face = front_wall(-8.0, MX0)
    for s in (9.75, 16.25):
        P.lamp(k, face, s, 4.6)
    P.steps(k, face, 13.0, 6.0, n=3, rise=0.4)
    # andares de cima
    for z0, z1 in ((STONE, F1), (F1, EAVE)):
        k.box(((UX0 + UX1) / 2, 0, z0), (UX1 - UX0, 2 * UY, z1 - z0), "Reboco")
    P.attic(k, ((UX0 + UX1) / 2, 0), 0.0, UX1 - UX0, UY, EAVE, RIDGE)
    L = UX1 - UX0
    # faixa do balanço + pontas dos barrotes (frente e fundos)
    for w in (front_wall(-UY), Wall((UX1, UY), (-1, 0, 0), (0, 1, 0))):
        w.box(k, L / 2, STONE - 0.75, (L + 0.4, 0.9, 0.75), "Madeira", out=0.0)
        w.box(k, L / 2, F1 - 0.35, (L + 0.2, 0.7, 0.7), "Madeira", out=0.25)
    # frente, 1º andar: porta da sacada + janelas; sacada corrida com telhadinho em postes
    f1 = front_wall(-UY)
    zb = STONE + 1.4
    ops = [(5.5, 2.4, zb, zb + 2.8), (9.5, 2.4, zb, zb + 2.8), (13.5, 2.6, STONE + 0.4, STONE + 4.6),
           (17.5, 2.4, zb, zb + 2.8), (21.5, 2.4, zb, zb + 2.8)]
    P.timber_wall(k, f1, L, STONE, F1, ops)
    for (s, ww, a, b) in ops:
        if s == 13.5:
            P.door(k, f1, s, STONE + 0.4, dw=2.6, dh=4.2)
        else:
            P.window(k, f1, s, a, ww, b - a, shutters=s in (5.5, 21.5))
    P.balcony(k, f1, 13.5, STONE, 22.0, 2.4)
    for i in range(6):
        f1.box(k, 2.5 + i * 22.0 / 5, STONE + 0.45, (0.45, 0.45, F1 - STONE - 0.2), "Madeira", out=2.2)
    P.lean_roof(k, f1, 2.2, 24.8, F1 + 0.9, F1 - 0.4, 2.9, mat="Telhado")
    # frente, 2º andar: janelas salientes nas empenas + janelas com floreira
    f2 = front_wall(-UY)
    bays = [g - UX0 for g in GABLES]
    ops2 = [(s, 4.0, F1 + 1.0, F1 + 4.6) for s in bays] + [(2.6, 2.4, F1 + 1.4, F1 + 4.2), (14.3, 2.4, F1 + 1.4, F1 + 4.2)]
    P.timber_wall(k, f2, L, F1, EAVE, ops2)
    for s in bays:
        P.bay_window(k, f2, s, F1 + 1.0)
    for s in (2.6, 14.3):
        P.window(k, f2, s, F1 + 1.4, 2.4, 2.8, flowers=True)
    # fundos (s = 0 em x = 13)
    bk = Wall((UX1, UY), (-1, 0, 0), (0, 1, 0))
    for z0, z1 in ((STONE, F1), (F1, EAVE)):
        ws = [4.0, 10.0, 18.0, 24.0] if z0 == STONE else [4.0, 14.0, 24.0]
        P.timber_wall(k, bk, L, z0, z1, [(s, 2.4, z0 + 1.4, z0 + 4.2) for s in ws])
        for s in ws:
            P.window(k, bk, s, z0 + 1.4, 2.4, 2.8, flowers=(z0 == F1 and s != 14.0))
    # empenas laterais do corpo principal
    west = Wall((UX0, UY), (0, -1, 0), (-1, 0, 0))
    for z0, z1 in ((STONE, F1), (F1, EAVE)):
        P.timber_wall(k, west, 2 * UY, z0, z1, [(UY, 2.2, z0 + 1.6, z0 + 4.2)])
        P.window(k, west, UY, z0 + 1.6, 2.2, 2.6)
    P.gable_timber(k, west, UY, EAVE, RIDGE)
    P.window(k, west, UY, EAVE + 2.2, 1.8, 2.2, shutters=False)
    east = Wall((UX1, -UY), (0, 1, 0), (1, 0, 0))
    P.timber_wall(k, east, 2 * UY, F1, EAVE, [(11.0, 2.2, F1 + 1.6, F1 + 4.2)])
    P.window(k, east, 11.0, F1 + 1.6, 2.2, 2.6)
    P.gable_timber(k, east, UY, EAVE, RIDGE)
    for (x, y) in ((UX0, -UY), (UX0, UY), (UX1, UY)):
        k.box((x, y, STONE), (1.0, 1.0, EAVE - STONE), "Madeira")


def main_roof(k):
    mx = (UX0 + UX1) / 2
    cuts = [(-1, gx - mx, 26.0, 4.0) for gx in GABLES] + [(1, -1.0 - mx, 26.5, 4.5)]
    P.roof(k, (mx, 0), 0.0, UX1 - UX0, UY, EAVE, RIDGE, moss=7, cuts=cuts)
    for gx in GABLES:  # empenas da fachada
        P.attic(k, (gx, -4.75), math.pi / 2, 7.5, 4.0, EAVE, 26.0)
        gw = Wall((gx - 4.0, -UY), (1, 0, 0), (0, -1, 0))
        P.gable_timber(k, gw, 4.0, EAVE, 26.0)
        P.window(k, gw, 4.0, EAVE + 1.4, 1.6, 1.8, shutters=False)
        P.roof(k, (gx, -4.75), math.pi / 2, 7.5, 4.0, EAVE, 26.0, ov_x=1.0, ov_y=1.0, moss=2)
    # empena dos fundos
    P.attic(k, (-1.0, 4.75), math.pi / 2, 7.5, 4.5, EAVE, 26.5)
    bw = Wall((3.5, UY), (-1, 0, 0), (0, 1, 0))
    P.gable_timber(k, bw, 4.5, EAVE, 26.5)
    P.window(k, bw, 4.5, EAVE + 1.4, 1.8, 2.0, shutters=False)
    P.roof(k, (-1.0, 4.75), math.pi / 2, 7.5, 4.5, EAVE, 26.5, ov_x=1.0, ov_y=1.0, moss=2)
    for x in (-10.0, 8.0):  # águas-furtadas dos fundos
        P.dormer(k, x, 7.0, 1, 20.6, 25.0, 27.0)
    P.roof_stack(k, 1.5, 2.0, 25.0, 31.0, 2.2, 2.4)


def wings(k):
    # ala esquerda (cumeeira em X)
    k.box((-20.0, 0, 0), (10.0, 12.0, 7.0), "Pedra")
    k.box((-20.25, 0, 7.0), (10.5, 13.0, 5.5), "Reboco")
    P.attic(k, (-20.25, 0), 0.0, 10.5, 6.5, 12.5, 19.0)
    P.roof(k, (-20.25, 0), 0.0, 10.5, 6.5, 12.5, 19.0, moss=3)
    lf = Wall((-25.5, -6.5), (1, 0, 0), (0, -1, 0))
    P.timber_wall(k, lf, 10.0, 7.0, 12.5, [(3.0, 2.2, 8.4, 11.0), (7.4, 2.2, 8.4, 11.0)])
    for s in (3.0, 7.4):
        P.window(k, lf, s, 8.4, 2.2, 2.6, flowers=(s == 3.0))
    lb = Wall((-15.0, 6.5), (-1, 0, 0), (0, 1, 0))
    P.timber_wall(k, lb, 10.5, 7.0, 12.5, [(5.0, 2.2, 8.4, 11.0)])
    P.window(k, lb, 5.0, 8.4, 2.2, 2.6)
    lw = Wall((-25.5, 6.5), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, lw, 13.0, 7.0, 12.5, [(6.5, 2.2, 8.4, 11.0)])
    P.window(k, lw, 6.5, 8.4, 2.2, 2.6)
    P.gable_timber(k, lw, 6.5, 12.5, 19.0)
    P.window(k, Wall((-25.0, -6.0), (1, 0, 0), (0, -1, 0)), 5.0, 2.8, 2.2, 2.4)
    P.woodshed(k, Wall((-25.0, 6.0), (0, -1, 0), (-1, 0, 0)), 1.2, 10.8, 3.6, 6.2)
    # ala direita (cumeeira em Y)
    k.box((18.0, 2.5, 0), (10.0, 11.0, 7.0), "Pedra")
    k.box((18.25, 2.5, 7.0), (10.5, 12.0, 5.5), "Reboco")
    P.attic(k, (18.25, 2.5), math.pi / 2, 12.0, 5.25, 12.5, 18.5)
    P.roof(k, (18.25, 2.5), math.pi / 2, 12.0, 5.25, 12.5, 18.5, moss=3)
    rf = Wall((13.0, -3.5), (1, 0, 0), (0, -1, 0))
    P.timber_wall(k, rf, 10.5, 7.0, 12.5, [(7.6, 2.2, 8.4, 11.0)])
    P.window(k, rf, 7.6, 8.4, 2.2, 2.6)
    P.gable_timber(k, rf, 5.25, 12.5, 18.5)
    re = Wall((23.5, -3.5), (0, 1, 0), (1, 0, 0))
    P.timber_wall(k, re, 12.0, 7.0, 12.5, [(3.0, 2.2, 8.4, 11.0), (9.0, 2.2, 8.4, 11.0)])
    for s in (3.0, 9.0):
        P.window(k, re, s, 8.4, 2.2, 2.6)
    rb = Wall((23.5, 8.5), (-1, 0, 0), (0, 1, 0))
    P.timber_wall(k, rb, 10.5, 7.0, 12.5, [(5.25, 2.2, 8.4, 11.0)])
    P.window(k, rb, 5.25, 8.4, 2.2, 2.6, flowers=True)
    P.gable_timber(k, rb, 5.25, 12.5, 18.5)
    P.woodshed(k, Wall((23.0, -3.0), (0, 1, 0), (1, 0, 0)), 1.5, 10.0, 3.6, 6.2)
    P.window(k, Wall((23.0, 8.0), (-1, 0, 0), (0, 1, 0)), 5.0, 2.8, 2.2, 2.4)


def tower(k):
    cx, cy, r = TOWER
    wins = [(-math.pi / 2, 11.0, 2.2), (-math.pi / 2, 16.6, 2.2), (-math.pi / 4, 13.8, 2.2), (0.0, 16.6, 2.2),
            (-math.pi * 0.85, 13.8, 2.2), (math.pi / 4, 11.0, 2.2), (-math.pi / 2, 5.0, 2.0)]
    P.tower(k, cx, cy, r, 9.0, 22.5, 9.5, n=16, windows=wins, door_a=-0.35, ivy=70)


def back_side(k):
    gb = Wall((MX1, 8.0), (-1, 0, 0), (0, 1, 0))  # térreo dos fundos (s = 0 em x = 13)
    P.chimney(k, -12.5, 10.6, 31.0, 0, 1, base=(4.6, 5.0), shaft=(3.4, 3.6), z_step=9.5, ivy=90)
    P.woodshed(k, gb, 6.0, 14.0, 3.4, 6.6)
    P.herbs(k, gb, 17.0, 22.5, 6.4, n=4)
    P.window(k, gb, 2.6, 2.8, 2.2, 2.4)
    P.window(k, gb, 19.7, 2.4, 2.0, 2.0, shutters=False)
    P.barrel(k, -6.0, 10.4, 0.9)
    P.barrel(k, -8.2, 10.2, 0.8)
    P.crate(k, 9.5, 10.2, 1.7, 0.3)


def front_props(k):
    P.well(k, -22.0, -12.0)
    P.bench(k, -15.5, -10.6, length=4.0)
    P.bench(k, 4.6, -10.6, length=4.0)
    P.barrel(k, -18.8, -9.0)
    P.barrel(k, -17.2, -10.4, 0.8)
    P.crate(k, -24.0, -8.6, 1.6, 0.4)
    P.pot(k, -6.0, -9.0, 0.8)
    P.pot(k, 2.0, -9.0, 0.8)
    P.tufts(k, [(-28, -10), (-10, -15), (8, -15.5), (24, -9), (26, 7), (-27, 9), (0, 13.5), (17, 13)])


def build(k):
    P.ground_round(k, -1.0, -1.5, 31.0, 17.5, path=(-2.0, -14.4, 6.0, 4.2))
    main_block(k)
    main_roof(k)
    wings(k)
    tower(k)
    back_side(k)
    front_props(k)
