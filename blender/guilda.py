"""guilda — sede da guilda do print (mesmo porte da biblioteca).

Térreo de pedra com portal em arco pleno, lampiões, escadaria e quadro de missões sob telhadinho;
dois andares de enxaimel em balanço; empena grande na frente com brasão de águia e asas entalhadas;
cabeças de dragão nas pontas das cumeeiras; águas-furtadas. Torre redonda de pedra no canto da frente
com campanário de madeira, sino, telhado octogonal e flâmula. Nos fundos, empena com sacadas floridas,
chafariz de parede, porta com telhadinho e escada com corrimão. Anexo baixo à direita. Mastro com o
estandarte GUILDA, postes de lampião, bancos, barris e plataforma calçada. Origem = centro do chão;
frente = −Y.
"""
import math

import vila_gotico as G
import vila_guilda as GU
import vila_parts as P
import vila_saber as V
from vila_parts import Wall

SCALE = 1.4  # mesmo porte da biblioteca (~70×48 de planta)
VIEW_SCALE = 112
VIEW_Z = 22

X0, X1, Y0, Y1 = -12.0, 16.0, -8.0, 8.0
J = 0.5  # balanço dos andares de cima
STONE, F1, EAVE, RIDGE = 7.5, 13.0, 18.5, 27.0
GX, GH = 4.0, 6.5  # empena da frente (x do meio, meia largura)
BX, BH = -1.0, 5.5  # empena dos fundos
TOWER = (-13.0, -7.0, 4.5)


def front(x0=X0 - 0.2, y=Y0 - J):
    return Wall((x0, y), (1, 0, 0), (0, -1, 0))


def back(x1=X1 + 0.2, y=Y1 + J):
    return Wall((x1, y), (-1, 0, 0), (0, 1, 0))


def body(k):
    cx, cy = (X0 + X1) / 2, (Y0 + Y1) / 2
    L = X1 - X0
    k.box((cx, cy, 0), (L, Y1 - Y0, STONE), "Pedra")
    k.box((cx, cy, 0), (L + 0.5, Y1 - Y0 + 0.5, 1.0), "Pedra")
    k.box((cx, cy, STONE), (L + 0.4, Y1 - Y0 + 2 * J, EAVE - STONE), "Reboco")
    for (z, d) in ((STONE - 0.75, 0.0), (F1 - 0.35, 0.25)):  # faixas dos balanços / barrotes
        for w in (front(), back()):
            w.box(k, (L + 0.4) / 2, z, (L + 0.6, 0.8, 0.75), "Madeira", out=d)
    # ---- térreo da frente
    g = Wall((X0, Y0), (1, 0, 0), (0, -1, 0))
    ds = GX - X0
    GU.arched_door(k, g, ds, 1.2, 4.0, 4.4)
    P.steps(k, g, ds, 8.0, n=3, rise=0.4, tread=1.3)
    for sx in (-1, 1):
        P.lamp(k, g, ds + sx * 3.6, 4.2)
    for s in (2.5, 7.5):
        GU.arch_window(k, g, s, 2.2, 1.6, 2.0, flowers=(s == 7.5))
    GU.quest_board(k, g, 24.5, 1.8, 5.0, 3.0)
    for y in (Y0 - 4.2,):
        for x in (X1 - 6.8, X1 - 0.3):
            k.box((x, y, 0), (0.55, 0.55, 6.2), "Madeira")
        k.box(((X1 - 7.0 + X1) / 2, y, 5.9), (7.2, 0.5, 0.5), "Madeira")
    P.lean_roof(k, Wall((X1 - 7.4, Y0), (1, 0, 0), (0, -1, 0)), 0.0, 7.8, STONE - 0.4, 6.1, 4.6, mat="Telhado")
    P.bench(k, X1 - 3.5, Y0 - 2.6, 0.0, 3.6)
    # ---- 1º andar da frente
    f1 = front()
    w1 = [3.0, 8.0, 12.2, 20.2, 24.5]
    P.timber_wall(k, f1, X1 - X0 + 0.4, STONE, F1, [(s, 2.2, STONE + 1.4, STONE + 4.2) for s in w1])
    for s in w1:
        P.window(k, f1, s, STONE + 1.4, 2.2, 2.8, shutters=s in (3.0, 24.5), flowers=s in (8.0, 20.2))
    V.wall_banner(k, f1, GX - X0 + 0.2 - 4.4, F1 - 0.6, 4.4, 1.4, half=0, mat="Guilda")
    V.wall_banner(k, f1, GX - X0 + 0.2 + 4.4, F1 - 0.6, 4.4, 1.4, half=0, mat="Guilda")
    # ---- 2º andar: trechos fora da empena
    f2 = front()
    P.timber_wall(k, f2, X1 - X0 + 0.4, F1, EAVE, [(3.0, 2.0, F1 + 1.4, F1 + 4.0), (25.0, 2.0, F1 + 1.4, F1 + 4.0)])
    for s in (3.0, 25.0):
        P.window(k, f2, s, F1 + 1.4, 2.0, 2.6, shutters=False)
    # ---- fundos
    gb = Wall((X1, Y1), (-1, 0, 0), (0, 1, 0))
    for s in (4.0, 9.0, 21.0):
        GU.arch_window(k, gb, s, 2.4, 1.5, 1.8)
    GU.wall_fountain(k, gb, 14.5)
    GU.arched_door(k, gb, 25.5, 0.0, 2.6, 3.4, 0.5)
    P.lean_roof(k, gb, 23.6, 27.4, 6.3, 5.3, 2.4, mat="Telhado")
    b1 = back()
    wb = [3.0, 7.5, 13.0, 19.0, 24.5]
    P.timber_wall(k, b1, X1 - X0 + 0.4, STONE, F1, [(s, 2.2, STONE + 0.2, STONE + 4.2) for s in wb])
    for s in wb:
        if s in (13.0, 19.0):
            P.door(k, b1, s, STONE + 0.2, dw=2.2, dh=4.0)
        else:
            P.window(k, b1, s, STONE + 1.4, 2.2, 2.8, flowers=True)
    P.balcony(k, b1, 16.0, STONE + 0.2, 10.0, 2.2)
    P.timber_wall(k, b1, X1 - X0 + 0.4, F1, EAVE, [(4.0, 2.0, F1 + 1.4, F1 + 4.0), (24.0, 2.0, F1 + 1.4, F1 + 4.0)])
    for s in (4.0, 24.0):
        P.window(k, b1, s, F1 + 1.4, 2.0, 2.6, flowers=True)
    # escada dos fundos com corrimão (lado esquerdo)
    for i in range(5):
        k.box((X0 + 3.0 + i * 1.1, Y1 + 2.6, 0), (1.1, 2.4, 0.4 * (i + 1)), "Pedra")
    GU.railing(k, (X0 + 2.5, Y1 + 3.7, 0.4), (X0 + 7.8, Y1 + 3.7, 2.0), 1.6)
    # ---- ponta da direita (empena) e esquerda
    e = Wall((X1 + 0.2, Y0 - J), (0, 1, 0), (1, 0, 0))
    half = (Y1 - Y0) / 2 + J
    for z0, z1 in ((STONE, F1), (F1, EAVE)):
        P.timber_wall(k, e, 2 * half, z0, z1, [(half, 2.2, z0 + 1.4, z0 + 4.2)])
        P.window(k, e, half, z0 + 1.4, 2.2, 2.8, flowers=(z0 == STONE))
    P.gable_timber(k, e, half, EAVE, RIDGE)
    P.window(k, e, half, EAVE + 2.0, 1.6, 2.0, shutters=False)
    wst = Wall((X0 - 0.2, Y1 + J), (0, -1, 0), (-1, 0, 0))
    P.gable_timber(k, wst, half, EAVE, RIDGE)
    P.window(k, wst, half - 3.5, EAVE + 1.6, 1.4, 1.8, shutters=False)
    P.timber_wall(k, wst, 2 * half, F1, EAVE, [(4.0, 2.0, F1 + 1.4, F1 + 4.0)])
    P.window(k, wst, 4.0, F1 + 1.4, 2.0, 2.6, shutters=False)
    P.timber_wall(k, wst, 2 * half, STONE, F1, [(4.0, 2.2, STONE + 1.4, STONE + 4.2)])
    P.window(k, wst, 4.0, STONE + 1.4, 2.2, 2.8, flowers=True)
    GU.arch_window(k, Wall((X0, Y1), (0, -1, 0), (-1, 0, 0)), 4.0, 2.4, 1.5, 1.8)
    for (x, y) in ((X0 - 0.2, Y1 + J), (X1 + 0.2, Y1 + J), (X1 + 0.2, Y0 - J)):
        k.box((x, y, STONE), (0.9, 0.9, EAVE - STONE), "Madeira")


def roofs(k):
    cx, L = (X0 + X1) / 2, X1 - X0 + 0.4
    half = (Y1 - Y0) / 2 + J
    P.attic(k, (cx, 0), 0.0, L, half, EAVE, RIDGE)
    cuts = [(-1, GX - cx, RIDGE, GH + 0.6), (1, BX - cx, RIDGE - 1.0, BH + 0.6)]
    P.roof(k, (cx, 0), 0.0, L, half, EAVE, RIDGE, moss=6, cuts=cuts)
    for sx, x in ((-1, X0 - 1.2), (1, X1 + 1.2)):
        GU.dragon(k, (x + sx * 0.2, 0, RIDGE + 0.3), (sx, 0))
    # empena da frente (balanço extra de J)
    yf = Y0 - 2 * J
    Lg = -yf
    P.attic(k, (GX, yf + Lg / 2), math.pi / 2, Lg, GH, EAVE, RIDGE)
    P.roof(k, (GX, yf + Lg / 2), math.pi / 2, Lg, GH, EAVE, RIDGE, ov_x=0.9, ov_y=0.8, moss=2)
    gf = Wall((GX - GH, yf), (1, 0, 0), (0, -1, 0))
    P.timber_wall(k, gf, 2 * GH, F1, EAVE, [(2.6, 2.2, F1 + 1.4, F1 + 4.2), (2 * GH - 2.6, 2.2, F1 + 1.4, F1 + 4.2)])
    for s in (2.6, 2 * GH - 2.6):
        P.window(k, gf, s, F1 + 1.4, 2.2, 2.8, shutters=False, flowers=True)
    k.box((GX, yf + 0.25, F1), (2 * GH, 0.5, EAVE - F1), "Reboco")
    gf.box(k, GH, F1 - 0.4, (2 * GH + 0.4, 0.7, 0.6), "Madeira", out=0.2)
    GU.crest(k, gf, GH, EAVE + 0.2, 3.2, 3.8)
    GU.dragon(k, (GX, yf - 1.1, RIDGE + 0.3), (0, -1))
    # empena dos fundos
    yb = Y1 + J
    P.attic(k, (BX, yb / 2), math.pi / 2, yb, BH, EAVE, RIDGE - 1.0)
    P.roof(k, (BX, yb / 2), math.pi / 2, yb, BH, EAVE, RIDGE - 1.0, ov_x=0.9, ov_y=0.8, moss=2)
    gbw = Wall((BX + BH, yb), (-1, 0, 0), (0, 1, 0))
    P.gable_timber(k, gbw, BH, EAVE, RIDGE - 1.0)
    P.window(k, gbw, BH, EAVE + 1.6, 1.8, 2.2, shutters=False)
    GU.dragon(k, (BX, yb + 1.0, RIDGE - 0.7), (0, 1))
    # águas-furtadas
    for x in (-6.5, 12.5):
        P.dormer(k, x, Y0 + 1.6, -1, EAVE + 1.0, EAVE + 4.4, EAVE + 6.4, dw=3.4, depth=4.6)
    P.dormer(k, 10.0, Y1 - 1.6, 1, EAVE + 1.0, EAVE + 4.4, EAVE + 6.4, dw=3.4, depth=4.6)
    P.roof_stack(k, 9.0, 3.0, RIDGE - 4.0, RIDGE + 2.5, 2.0, 2.0)


def annex(k):
    x0, x1, y0, y1 = X1, X1 + 4.5, -3.0, 5.0
    k.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, 6.0), "Pedra")
    w = Wall((X1 + 0.2, y0), (0, 1, 0), (1, 0, 0))
    P.lean_roof(k, w, -0.5, y1 - y0 + 0.5, 8.6, 5.8, x1 - x0 + 0.6, mat="Telhado")
    ew = Wall((x1, y0), (0, 1, 0), (1, 0, 0))
    P.door(k, ew, 4.0, 0.0, dw=2.4, dh=4.2)
    GU.arch_window(k, Wall((x0, y0), (1, 0, 0), (0, -1, 0)), (x1 - x0) / 2, 2.4, 1.3, 1.6)
    P.barrel(k, x1 + 1.2, y0 + 0.6)
    P.barrel(k, x1 + 1.0, y1 - 0.6)
    P.crate(k, x1 + 1.4, y1 + 1.6, 1.6, 0.3)


def tower(k):
    cx, cy, r = TOWER
    GU.bell_tower(k, cx, cy, r, 20.0, 25.5, 8.5,
                  windows=((-math.pi / 2, 6.0, 1.8), (-math.pi / 2 - 0.5, 11.5, 2.0), (math.pi, 9.0, 1.8),
                           (-math.pi / 2 + 0.2, 15.0, 1.6)),
                  door_a=-math.pi / 2 - 0.9)
    G.ivy(k, Wall((cx - r - 0.1, cy + 2.0), (0, -1, 0), (-1, 0, 0)), 0.0, 4.0, 7.0, 25)


def props(k):
    V.banner_pole(k, -19.5, -14.0, 0.0, 8.5, half=0, mat="Guilda")
    V.lamp_post(k, -8.5, -14.5)
    V.lamp_post(k, 20.5, -12.5)
    V.lamp_post(k, -21.5, 9.0)
    P.bench(k, -3.5, -13.0, 0.0, 3.6)
    P.bench(k, -19.0, 2.0, math.pi / 2, 3.6)
    for (x, y) in ((-1.5, -11.0), (9.5, -11.0), (22.0, -6.0), (-6.0, 12.0)):
        P.pot(k, x, y, 0.9)
    P.barrel(k, 6.0, 10.6)
    P.crate(k, 3.6, 11.0, 1.6, 0.4)


def build(k):
    V.paved_ground(k, [(-24.0, -12.0), (-10.0, -12.0), (-10.0, -17.5), (14.0, -17.5), (14.0, -15.0), (25.5, -15.0),
                       (25.5, 14.0), (-24.0, 14.0)])
    body(k)
    roofs(k)
    annex(k)
    tower(k)
    props(k)
