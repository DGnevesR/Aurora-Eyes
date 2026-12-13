"""igreja — igreja de cantaria do print.

Nave alta (cumeeira em Y) com fachada para a frente: portal ogival com arquivoltas e escadaria, lampiões,
rosácea, cruz em relevo e cruz de ferro no topo, contrafortes com pináculos. Naves laterais baixas com
telhado de uma água, vitrais ogivais entre contrafortes e janelinhas no clerestório. Torre do sino no canto
da frente à esquerda (relógios, campanário aberto com sino, agulha octogonal). Abside poligonal nos fundos,
sacristia com chaminé à direita. Cruzeiro, quadro de avisos, banco, vasos, adro calçado e hera.
Origem = centro do chão; frente = −Y.
"""
import math

import vila_gotico as G
import vila_parts as P
from vila_parts import Wall

VIEW_SCALE = 86
VIEW_Z = 18

S = "Cantaria"
NX, NY0, NY1 = 6.0, -14.0, 12.0  # nave: meia largura e começo/fim em y
N_EAVE, N_RIDGE = 16.0, 24.5
AX, AY0, AY1, A_EAVE = 10.0, -10.0, 10.0, 9.5  # naves laterais


def nave(k):
    cy, L = (NY0 + NY1) / 2, NY1 - NY0
    k.box((0, cy, 0), (2 * NX, L, N_EAVE), S)
    k.box((0, cy, 0), (2 * NX + 0.6, L + 0.6, 1.0), S)
    k.box((0, cy, N_EAVE - 0.6), (2 * NX + 0.5, L + 0.3, 0.6), S)  # cornija
    P.attic(k, (0, cy), math.pi / 2, L, NX, N_EAVE, N_RIDGE, mat=S)
    P.roof(k, (0, cy), math.pi / 2, L, NX, N_EAVE, N_RIDGE, ov_x=0.6, ov_y=0.9, moss=3, barge=False)
    for y in (NY0 - 0.3, NY1 + 0.3):  # empenas com remate de pedra
        for sx in (-1, 1):
            k.beam((sx * (NX + 0.5), y, N_EAVE - 0.3), (0, y, N_RIDGE + 0.5), 0.8, 1.0, S)
    G.cross(k, 0, NY0 - 0.3, N_RIDGE + 0.6, 3.0)
    G.cross(k, 0, NY1 + 0.3, N_RIDGE + 0.6, 2.4, mat=S, t=0.35)
    # clerestório (acima dos telhados das naves laterais)
    for w in (Wall((-NX, AY1), (0, -1, 0), (-1, 0, 0)), Wall((NX, AY0), (0, 1, 0), (1, 0, 0))):
        for s in (2.5, 7.5, 12.5, 17.5):
            G.lancet(k, w, s, 13.4, 1.1, 0.9, frame=0.3, depth=0.3)


def facade(k):
    w = Wall((-NX, NY0), (1, 0, 0), (0, -1, 0))
    G.gothic_door(k, w, NX, 1.2, 3.6, 3.6, orders=2)
    P.steps(k, w, NX, 7.4, n=3, rise=0.4)
    G.rose(k, w, NX, 11.8, 2.4)
    G.cross(k, 0, NY0 - 0.18, 17.2, 2.2, mat=S, t=0.3)
    for s in (2.2, 2 * NX - 2.2):
        P.lamp(k, w, s, 4.4)
    for s in (0.65, 2 * NX - 0.65):
        G.buttress(k, w, s, 14.0, 1.3, 1.8)
    for sx in (-1, 1):
        G.pinnacle(k, sx * (NX - 0.6), NY0 - 0.7, N_EAVE - 0.2, 1.0, 3.0)
    G.ivy(k, w, 0.0, 2.0, 7.0, 30)
    # fundo da nave, acima da abside
    b = Wall((NX, NY1), (-1, 0, 0), (0, 1, 0))
    G.lancet(k, b, NX, 18.6, 1.2, 1.4, frame=0.3, depth=0.3)


def aisles(k):
    for sx in (-1, 1):
        x0, x1 = (NX, AX) if sx > 0 else (-AX, -NX)
        k.box(((x0 + x1) / 2, (AY0 + AY1) / 2, 0), (x1 - x0, AY1 - AY0, A_EAVE), S)
        k.box(((x0 + x1) / 2, (AY0 + AY1) / 2, 0), (x1 - x0 + 0.6, AY1 - AY0 + 0.6, 1.0), S)
        k.box(((x0 + x1) / 2, (AY0 + AY1) / 2, A_EAVE - 0.5), (x1 - x0 + 0.4, AY1 - AY0 + 0.4, 0.5), S)
        nave_side = Wall((-NX, AY1), (0, -1, 0), (-1, 0, 0)) if sx < 0 else Wall((NX, AY0), (0, 1, 0), (1, 0, 0))
        P.lean_roof(k, nave_side, -0.4, AY1 - AY0 + 0.4, 13.0, A_EAVE, AX - NX + 0.9, mat="Telhado")
        outer = Wall((-AX, AY1), (0, -1, 0), (-1, 0, 0)) if sx < 0 else Wall((AX, AY0), (0, 1, 0), (1, 0, 0))
        for s in (2.5, 7.5, 12.5, 17.5):
            G.lancet(k, outer, s, 2.4, 1.8, 3.0)
        for s in (0.7, 5.0, 10.0, 15.0, 19.3):
            G.buttress(k, outer, s, 8.6, 1.2, 1.6)
        G.ivy(k, outer, 0.0, 20.0, 6.0, 50)
        back = Wall((x1, AY1), (-1, 0, 0), (0, 1, 0))
        G.lancet(k, back, (x1 - x0) / 2, 2.6, 1.3, 2.4)
    rf = Wall((NX, AY0), (1, 0, 0), (0, -1, 0))  # frente da nave lateral direita
    G.lancet(k, rf, (AX - NX) / 2, 2.6, 1.4, 2.6)


def tower(k):
    G.bell_tower(k, -12.0, -16.0, 6.0, 24.0, 31.0, 10.5, clocks=((0, -1), (-1, 0)),
                 slits=(((0, -1), 6.0), ((0, -1), 12.5), ((-1, 0), 9.0)))
    G.ivy(k, Wall((-12.0, -10.0), (0, -1, 0), (-1, 0, 0)), 0.5, 5.5, 9.0, 40)
    G.ivy(k, Wall((-12.0, -16.0), (1, 0, 0), (0, -1, 0)), 0.2, 1.6, 6.0, 15)


def back(k):
    G.apse(k, 0.0, NY1, 5.6, 13.0, 19.5, segs=4)
    # sacristia com chaminé
    x0, x1, y0, y1, ze, zr = AX, 16.0, 1.0, 9.0, 7.5, 11.5
    k.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, ze), S)
    k.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0 + 0.5, y1 - y0 + 0.5, 0.9), S)
    P.attic(k, ((x0 + x1) / 2, (y0 + y1) / 2), 0.0, x1 - x0, (y1 - y0) / 2, ze, zr, mat=S)
    P.roof(k, ((x0 + x1) / 2, (y0 + y1) / 2), 0.0, x1 - x0, (y1 - y0) / 2, ze, zr, ov_x=0.5, ov_y=0.7, moss=2,
           barge=False)
    for sy in (-1, 1):
        k.beam((x1 + 0.2, (y0 + y1) / 2 + sy * ((y1 - y0) / 2 + 0.4), ze - 0.2), (x1 + 0.2, (y0 + y1) / 2, zr + 0.4),
               0.6, 0.8, S)
    G.gothic_door(k, Wall((x0, y0), (1, 0, 0), (0, -1, 0)), 3.0, 0.0, 2.0, 2.6, orders=1)
    G.lancet(k, Wall((x1, y0), (0, 1, 0), (1, 0, 0)), (y1 - y0) / 2, 2.4, 1.2, 1.8)
    P.roof_stack(k, 14.6, 6.6, 9.0, 13.6, 1.8, 1.8)
    P.pot(k, 13.0, -0.6, 0.9)


def props(k):
    k.box((-1.0, -19.0, -0.05), (22.0, 10.0, 0.3), "Calcamento")
    G.calvary(k, -15.5, -21.0, 0.2)
    G.notice_post(k, -16.0, -13.0, math.pi / 2 + 0.2)
    P.bench(k, 8.0, -17.0, 0.0, 4.0)
    P.bench(k, -7.6, -19.6, 0.0, 4.0)
    for x in (-4.6, 4.6):
        P.pot(k, x, NY0 - 1.6, 0.9)
    P.pot(k, AX + 1.2, -6.0, 0.8)
    P.pot(k, -AX - 1.2, 4.0, 0.8)
    P.tufts(k, [(-19, -6), (-17, 10), (17, -10), (18, 12), (-6, 18), (7, 18.5), (12, -21), (-19, -19)])


def build(k):
    P.ground_round(k, -1.0, -3.0, 21.5, 24.5, p=4.0)
    nave(k)
    facade(k)
    aisles(k)
    tower(k)
    back(k)
    props(k)
