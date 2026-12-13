"""biblioteca — biblioteca do print.

Pavilhão central de pedra projetado para a frente (empena alta com armação de madeira, grande vitral
ogival, livro aberto de pedra sobre o portal ogival, estandartes azul e vermelho, estátuas de leitores
ladeando a escadaria, contrafortes). Atrás, o salão comprido (térreo de pedra, andar de enxaimel, telhado de
ardósia com águas-furtadas). Ala da esquerda com empena para a frente e janela saliente; torre redonda de
reboco à direita com galeria de madeira, tambor de janelas, cúpula de cobre e esfera armilar. Ala baixa à
direita com alpendre. Abside de vitrais nos fundos. Postes de lampião, mastro com estandarte, bancos,
vasos e plataforma calçada com meio-fio. Origem = centro do chão; frente = −Y.
"""
import math

import vila_gotico as G
import vila_parts as P
import vila_saber as V
from vila_parts import Wall

SCALE = 1.35  # maior que a casa grande (planta ~75×52, cumeeira ~32, esfera armilar ~52)
VIEW_SCALE = 112
VIEW_Z = 22

STONE = 7.0
HX0, HX1, HY0, HY1 = -20.0, 16.0, -4.0, 10.0  # salão (cumeeira em X)
H_EAVE, H_RIDGE = 13.0, 23.5
PX, PY0 = 6.0, -14.0  # pavilhão: meia largura, frente
P_EAVE, P_RIDGE = 13.5, 23.5
LX0, LX1, LY0 = -20.0, -10.0, -11.0  # ala esquerda (cumeeira em Y)
L_EAVE, L_RIDGE = 13.0, 20.5
TOWER = (11.0, -7.5, 3.6)


def hall(k):
    cx, cy, L, half = (HX0 + HX1) / 2, (HY0 + HY1) / 2, HX1 - HX0, (HY1 - HY0) / 2
    k.box((cx, cy, 0), (L, HY1 - HY0, STONE), "Pedra")
    k.box((cx, cy, 0), (L + 0.5, HY1 - HY0 + 0.5, 1.0), "Pedra")
    k.box((cx, cy, STONE), (L + 0.4, HY1 - HY0 + 0.6, H_EAVE - STONE), "Reboco")
    k.box((cx, cy, STONE - 0.5), (L + 0.8, HY1 - HY0 + 1.0, 0.6), "Madeira")
    P.attic(k, (cx, cy), 0.0, L + 0.4, half + 0.3, H_EAVE, H_RIDGE)
    cuts = [(-1, 0.0 - cx, P_RIDGE, PX + 0.6), (-1, (LX0 + LX1) / 2 - cx, L_RIDGE, (LX1 - LX0) / 2 + 0.6)]
    P.roof(k, (cx, cy), 0.0, L + 0.4, half + 0.3, H_EAVE, H_RIDGE, moss=6, cuts=cuts)
    # frente (y = HY0): trechos visíveis entre ala, pavilhão e torre
    f = Wall((HX0 - 0.2, HY0 - 0.3), (1, 0, 0), (0, -1, 0))
    ops = [(12.0, 2.0, STONE + 1.4, STONE + 4.2), (31.0, 2.0, STONE + 1.4, STONE + 4.2)]
    P.timber_wall(k, f, L + 0.4, STONE, H_EAVE, ops)
    for (s, ww, a, b) in ops:
        P.window(k, f, s, a, ww, b - a, shutters=False, flowers=True)
    G.lancet(k, Wall((HX0, HY0), (1, 0, 0), (0, -1, 0)), 12.0, 2.0, 1.3, 1.8, glass="Janela", frame=0.3)
    # fundos (s = 0 em x = HX1)
    b = Wall((HX1 + 0.2, HY1 + 0.3), (-1, 0, 0), (0, 1, 0))
    ws = [4.0, 10.0, 27.0, 32.0]
    P.timber_wall(k, b, L + 0.4, STONE, H_EAVE, [(s, 2.2, STONE + 1.4, STONE + 4.2) for s in ws])
    for s in ws:
        P.window(k, b, s, STONE + 1.4, 2.2, 2.8, shutters=s in (4.0, 32.0))
    bs = Wall((HX1, HY1), (-1, 0, 0), (0, 1, 0))
    for s in (4.0, 10.0, 26.0, 32.0):
        G.lancet(k, bs, s, 2.0, 1.3, 2.0, glass="Janela", frame=0.3)
    for s in (7.0, 29.0):
        G.buttress(k, bs, s, 6.0, 1.1, 1.4)
    for x in (-14.0, 9.5):
        P.dormer(k, x, HY1 - 0.6, 1, H_EAVE + 1.0, H_EAVE + 4.8, H_EAVE + 7.0, dw=3.6, depth=5.0)
    # pontas: empena da esquerda (com janela saliente) e da direita
    west = Wall((HX0 - 0.2, HY1 + 0.3), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, west, HY1 - HY0 + 0.6, STONE, H_EAVE, [(7.3, 3.0, STONE + 1.0, STONE + 4.6)])
    P.bay_window(k, west, 7.3, STONE + 1.0, 3.6, 3.6)
    P.gable_timber(k, west, half + 0.3, H_EAVE, H_RIDGE)
    P.window(k, west, half + 0.3, H_EAVE + 2.0, 1.6, 2.0, shutters=False)
    G.lancet(k, Wall((HX0, HY1), (0, -1, 0), (-1, 0, 0)), 4.0, 2.0, 1.3, 1.8, glass="Janela", frame=0.3)
    east = Wall((HX1 + 0.2, HY0 - 0.3), (0, 1, 0), (1, 0, 0))
    P.gable_timber(k, east, half + 0.3, H_EAVE, H_RIDGE)
    P.window(k, east, half + 0.3, H_EAVE + 2.0, 1.6, 2.0, shutters=False)
    for (x, y) in ((HX0 - 0.2, HY1 + 0.3), (HX1 + 0.2, HY1 + 0.3)):
        k.box((x, y, STONE), (0.9, 0.9, H_EAVE - STONE), "Madeira")
    P.roof_stack(k, -4.0, 6.5, H_RIDGE - 3.0, H_RIDGE + 3.5, 2.0, 2.0)


def pavilion(k):
    y1 = (HY0 + HY1) / 2
    k.box((0, (PY0 + HY0) / 2, 0), (2 * PX, HY0 - PY0, P_EAVE), "Pedra")
    k.box((0, (PY0 + HY0) / 2, 0), (2 * PX + 0.6, HY0 - PY0 + 0.6, 1.0), "Pedra")
    k.box((0, (PY0 + HY0) / 2, P_EAVE - 0.5), (2 * PX + 0.5, HY0 - PY0 + 0.3, 0.5), "Cantaria")
    L = y1 - PY0 + 0.5
    P.attic(k, (0, PY0 + (L - 0.5) / 2), math.pi / 2, L - 0.5, PX, P_EAVE, P_RIDGE - 0.3, mat="Pedra")
    P.roof(k, (0, PY0 - 0.5 + L / 2), math.pi / 2, L, PX + 0.3, P_EAVE, P_RIDGE, ov_x=0.4, ov_y=0.9, moss=3,
           barge=True)
    f = Wall((-PX, PY0), (1, 0, 0), (0, -1, 0))
    gf = Wall((-PX - 0.3, PY0 - 0.5), (1, 0, 0), (0, -1, 0))
    for sg in (-1, 1):  # mãos-francesas decorativas sob o beiral da empena
        k.beam(gf.p(PX + 0.3 + sg * (PX - 0.6), P_EAVE - 1.4, 0.4), gf.p(PX + 0.3 + sg * (PX - 1.8), P_EAVE + 0.9, 0.4), 0.45, 0.45, "Madeira", up=gf.n)
    k.cyl((0, PY0 - 0.9, P_RIDGE + 0.2), 0.3, 1.6, 6, "Ferro", r2=0.02)
    # portal, livro, vitral, estandartes
    G.gothic_door(k, f, PX, 2.0, 3.6, 3.4, orders=2)
    P.steps(k, Wall((-PX, PY0 - 0.0), (1, 0, 0), (0, -1, 0)), PX, 8.0, n=5, rise=0.4, tread=1.2)
    V.open_book(k, f, PX, 10.6, 3.2)
    G.lancet(k, f, PX, 12.0, 3.4, 3.6, frame=0.5, depth=0.55, mullion=True)
    V.wall_banner(k, f, 1.5, 12.0, 5.2, 1.6, half=1)
    V.wall_banner(k, f, 2 * PX - 1.5, 12.0, 5.2, 1.6, half=0)
    for s in (0.6, 2 * PX - 0.6):
        G.buttress(k, f, s, P_EAVE - 0.5, 1.2, 1.6)
    for sx in (-1, 1):
        G.pinnacle(k, sx * (PX - 0.6), PY0 - 0.6, P_EAVE, 0.9, 2.4)
    # laterais do pavilhão: vitrais
    sides = (Wall((-PX, HY0), (0, -1, 0), (-1, 0, 0)), Wall((PX, PY0), (0, 1, 0), (1, 0, 0)))
    for w in sides:
        G.lancet(k, w, 5.0, 6.0, 1.8, 3.4, depth=0.4)
        G.lancet(k, w, 5.0, 1.6, 1.2, 1.4, glass="Janela", frame=0.3)
    G.ivy(k, f, 0.0, 2.2, 7.0, 25)
    G.ivy(k, f, 2 * PX - 2.2, 2 * PX, 5.0, 18)


def left_wing(k):
    cx, cy0 = (LX0 + LX1) / 2, LY0
    half = (LX1 - LX0) / 2
    k.box((cx, (LY0 + HY0) / 2, 0), (LX1 - LX0, HY0 - LY0, STONE), "Pedra")
    k.box((cx, (LY0 + HY0) / 2, 0), (LX1 - LX0 + 0.5, HY0 - LY0 + 0.5, 1.0), "Pedra")
    k.box((cx, (LY0 - 0.5 + HY0) / 2, STONE), (LX1 - LX0 + 0.4, HY0 - LY0 + 0.5, L_EAVE - STONE), "Reboco")
    k.box((cx, (LY0 - 0.5 + HY0) / 2, STONE - 0.5), (LX1 - LX0 + 0.8, HY0 - LY0 + 1.0, 0.6), "Madeira")
    y1 = (HY0 + HY1) / 2
    L = y1 - (LY0 - 0.5)
    P.attic(k, (cx, LY0 - 0.5 + L / 2), math.pi / 2, L, half + 0.2, L_EAVE, L_RIDGE)
    P.roof(k, (cx, LY0 - 0.5 + L / 2), math.pi / 2, L, half + 0.2, L_EAVE, L_RIDGE, ov_x=0.8, ov_y=0.9, moss=3)
    f = Wall((LX0 - 0.2, LY0 - 0.5), (1, 0, 0), (0, -1, 0))
    ops = [(5.2, 3.0, STONE + 1.0, STONE + 4.6)]
    P.timber_wall(k, f, LX1 - LX0 + 0.4, STONE, L_EAVE, ops)
    P.bay_window(k, f, 5.2, STONE + 1.0, 3.6, 3.6)
    P.gable_timber(k, f, half + 0.2, L_EAVE, L_RIDGE)
    P.window(k, f, half + 0.2, L_EAVE + 1.8, 1.6, 2.0, shutters=False)
    fs = Wall((LX0, LY0), (1, 0, 0), (0, -1, 0))
    for s in (2.5, 7.5):
        G.lancet(k, fs, s, 1.8, 1.4, 2.0, glass="Janela", frame=0.3)
    side = Wall((LX0 - 0.2, HY0), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, side, HY0 - LY0 + 0.5, STONE, L_EAVE, [(3.5, 2.0, STONE + 1.4, STONE + 4.2)])
    P.window(k, side, 3.5, STONE + 1.4, 2.0, 2.8, flowers=True)
    P.dormer(k, -14.5, HY0 + 0.6, -1, H_EAVE + 1.2, H_EAVE + 4.6, H_EAVE + 6.6, dw=3.2, depth=4.5)
    G.ivy(k, fs, 0.0, 10.0, 5.0, 40)


def tower(k):
    cx, cy, r = TOWER
    V.round_tower(k, cx, cy, r, 6.0, 20.5, 25.0,
                  windows=((-math.pi / 2, 3.0, 1.8), (-math.pi / 2, 9.5, 2.2), (-math.pi / 2 + 0.9, 14.5, 2.0),
                           (0.3, 8.0, 2.0)))
    G.ivy(k, Wall((cx - r - 0.4, cy - 0.5), (0, -1, 0), (-1, 0, 0)), -2.0, 2.0, 9.0, 25)


def right_wing(k):
    x0, x1, y0, y1, ze, zr = HX1, 23.0, -4.0, 7.0, 10.5, 15.5
    k.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, 5.5), "Pedra")
    k.box(((x0 + x1) / 2 + 0.2, (y0 + y1) / 2, 5.5), (x1 - x0 + 0.4, y1 - y0 + 0.4, ze - 5.5), "Reboco")
    P.attic(k, ((x0 + x1) / 2 + 0.2, (y0 + y1) / 2), 0.0, x1 - x0 + 0.4, (y1 - y0) / 2 + 0.2, ze, zr)
    P.roof(k, ((x0 + x1) / 2 + 0.2, (y0 + y1) / 2), 0.0, x1 - x0 + 0.4, (y1 - y0) / 2 + 0.2, ze, zr, moss=2)
    e = Wall((x1 + 0.4, y0 - 0.2), (0, 1, 0), (1, 0, 0))
    P.timber_wall(k, e, y1 - y0 + 0.4, 5.5, ze, [(5.7, 2.2, 6.6, 9.4)])
    P.window(k, e, 5.7, 6.6, 2.2, 2.8)
    P.gable_timber(k, e, (y1 - y0) / 2 + 0.2, ze, zr)
    fr = Wall((x0, y0 - 0.2), (1, 0, 0), (0, -1, 0))
    P.timber_wall(k, fr, x1 - x0 + 0.4, 5.5, ze, [(4.0, 2.0, 6.6, 9.4)])
    P.window(k, fr, 4.0, 6.6, 2.0, 2.8, flowers=True)
    P.door(k, Wall((x1, y0), (0, 1, 0), (1, 0, 0)), 5.5, 0.0, dw=2.6, dh=4.4)
    # alpendre em postes
    for y in (y0 + 0.5, y1 - 0.5):
        k.box((x1 + 3.6, y, 0), (0.5, 0.5, 4.6), "Madeira")
    k.box((x1 + 3.6, (y0 + y1) / 2, 4.4), (0.5, y1 - y0, 0.5), "Madeira")
    P.lean_roof(k, Wall((x1, y0), (0, 1, 0), (1, 0, 0)), -0.4, y1 - y0 + 0.4, 5.6, 4.7, 4.2, mat="Telhado")
    P.bench(k, x1 + 2.0, (y0 + y1) / 2 + 3.0, math.pi / 2, 3.6)
    P.barrel(k, x1 + 1.2, y0 + 1.2)


def back(k):
    G.apse(k, 0.0, HY1, 5.0, 10.0, 16.5, segs=4)
    P.pot(k, 7.0, HY1 + 1.4, 0.8)
    P.pot(k, -7.0, HY1 + 1.4, 0.8)


def props(k):
    sy = PY0 - 6.5
    for sx in (-1, 1):
        V.statue(k, sx * 5.4, sy + 2.2, 0.0)
    V.lamp_post(k, -10.0, -16.5)
    V.lamp_post(k, 15.5, -14.0)
    V.lamp_post(k, -23.0, 4.0)
    V.lamp_post(k, 27.5, 9.0)
    V.banner_pole(k, -8.2, -17.5, 0.0, 8.0, half=0)
    P.bench(k, -15.0, -14.5, 0.0, 4.0)
    P.bench(k, 6.0, HY1 + 2.6, 0.0, 4.0)
    for x in (-3.0, 3.0):
        P.pot(k, x * 3.0, PY0 - 1.2, 0.9)
    P.pot(k, 17.0, -11.0, 0.9)
    P.pot(k, -21.5, -9.0, 0.8)


def build(k):
    V.paved_ground(k, [(-25.5, -15.0), (-12.0, -15.0), (-12.0, -20.5), (12.0, -20.5), (12.0, -16.5), (29.5, -16.5),
                       (29.5, 13.0), (9.0, 13.0), (9.0, 17.5), (-9.0, 17.5), (-9.0, 13.0), (-25.5, 13.0)])
    hall(k)
    pavilion(k)
    left_wing(k)
    tower(k)
    right_wing(k)
    back(k)
    props(k)
