"""ruina_chale — chalé de enxaimel de um piso, meio destruído (casas pequena e média das vilas em ruína).

Base de pedra, paredes de reboco creme com vigas escuras, telhado de ardósia com buracos e caibros à
mostra, chaminé de pedra com hera e coroa quebrada na empena oeste, porta solta, janelas quebradas,
telheiro de lenha caindo na empena leste, rachaduras e rombos no reboco, entulho no chão.
Origem = centro do chão, z = 0 no topo da terra. Frente (porta) para -Y. Medidas em studs.
O build(k, c) recebe as medidas em c (ver ruina_pequena.py e ruina_media.py).
"""
import math

import vila_parts as P
import vila_ruina as R
from vila_parts import Wall


def build(k, c):
    W, D = c["W"], c["D"]
    PL, EAVE, RIDGE = c["PL"], c["EAVE"], c["RIDGE"]
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    gx, gy = c["chao"]
    P.ground(k, -gx, gx, -gy, gy * 0.85, path=(x0 + c["porta"], y0 - 3.2, 4.8, 4.4))
    # volumes
    k.box((0, 0, 0), (W + 0.4, D + 0.4, PL), "Pedra")
    k.box((0, 0, PL), (W, D, EAVE - PL), "Reboco")
    P.attic(k, (0, 0), 0.0, W, D / 2, EAVE, RIDGE, inner="Carvao")
    # enxaimel
    zb, hh = PL + 1.6, 2.8
    front = Wall((x0, y0), (1, 0, 0), (0, -1, 0))
    back = Wall((x1, y1), (-1, 0, 0), (0, 1, 0))
    west = Wall((x0, y1), (0, -1, 0), (-1, 0, 0))
    east = Wall((x1, y0), (0, 1, 0), (1, 0, 0))
    dw, dh = 3.4, min(5.4, EAVE - PL - 1.2)
    fw = c["janelasFrente"]
    P.timber_wall(k, front, W, PL, EAVE, [(c["porta"], dw, PL, PL + dh)] + [(s, 2.6, zb, zb + hh) for s in fw])
    R.porta_solta(k, front, c["porta"], PL - 0.2, dw=dw, dh=dh)
    for i, s in enumerate(fw):
        P.window(k, front, s, zb, 2.6, hh, flowers=(i == 0), broken=(i % 2 == 0))
    bw = c["janelasFundos"]
    P.timber_wall(k, back, W, PL, EAVE, [(s, 2.6, zb, zb + hh) for s in bw])
    for i, s in enumerate(bw):
        P.window(k, back, s, zb, 2.6, hh, broken=(i % 2 == 1))
    P.timber_wall(k, west, D, PL, EAVE, [])
    P.gable_timber(k, west, D / 2, EAVE, RIDGE)
    P.timber_wall(k, east, D, PL, EAVE, [(D / 2, 2.2, zb, zb + 2.4)])
    P.window(k, east, D / 2, zb, 2.2, 2.4, broken=True)
    P.gable_timber(k, east, D / 2, EAVE, RIDGE)
    P.window(k, front if False else east, D / 2, EAVE + 1.4, 1.6, 1.8, shutters=False, broken=True)
    for (x, y) in ((x0, y0), (x0, y1), (x1, y0), (x1, y1)):
        k.box((x, y, PL), (0.9, 0.9, EAVE - PL), "Madeira")
    # telhado com buracos
    P.roof(k, (0, 0), 0.0, W, D / 2, EAVE, RIDGE, moss=c["musgo"], holes=c["buracos"])
    # reboco rachado e caído
    for (wall, s, z, tam) in ((front, c["porta"] + 3.2, EAVE - 2.6, 2.4), (back, W * 0.35, PL + 2.2, 3.0),
                              (east, D * 0.3, EAVE - 2.4, 2.2), (back, W * 0.8, EAVE - 2.0, 2.0)):
        R.rachadura(k, wall, s, z, tam)
    R.rombo(k, back, W * 0.55, PL + 1.2, larg=2.8, alt=2.4)
    if W > 16:
        R.rombo(k, front, W - 2.4, PL + 2.4, larg=2.0, alt=2.0)
    # entrada
    P.steps(k, front, c["porta"], 4.6, n=2, rise=PL / 2)
    P.lamp(k, front, c["porta"] - 2.9, PL + 3.6)
    # chaminé na empena oeste
    R.chamine_quebrada(k, x0 - 2.2, -0.6, RIDGE + 2.5, -1, -1, base=(4.2, 4.8), shaft=(3.2, 3.6), z_step=EAVE - 1.0,
                       ivy=90)
    # telheiro de lenha na empena leste, meio caído
    P.woodshed(k, east, 1.0, D - 1.0, 3.4, EAVE - 2.6)
    R.viga_caida(k, (x1 + 4.6, y0 + 1.2, 0.0), (x1 + 3.2, y0 + 2.0, EAVE - 3.6))
    # coisas do quintal
    P.barrel(k, x1 - 1.2, y0 - 2.0, 0.9)
    P.bench(k, x0 + c["porta"] + 4.6, y0 - 2.4, length=3.6)
    if W > 16:
        P.crate(k, x0 + 2.0, y1 + 2.0, 1.6, 0.4)
        P.barrel(k, x1 + 1.8, y1 + 1.6, 0.8)
    R.entulho(k, -gx + 1.5, gx - 1.5, -gy + 1.5, gy * 0.85 - 1.5, tabuas=c["tabuas"], pedras=c["pedras"],
              telhas=c["telhas"], livre=[(x0 - 0.5, x1 + 0.5, y0 - 0.5, y1 + 0.5), (x0 + c["porta"] - 2.5, x0 + c["porta"] + 2.5, y0 - 6, y0)])
    P.tufts(k, [(-gx + 1.5, -gy + 1.5), (gx - 1.8, -gy + 1.6), (gx - 1.6, gy * 0.85 - 1.5), (-gx + 1.8, gy * 0.85 - 1.6),
                (x0 - 1.2, y1 + 1.0), (x1 + 1.0, y0 - 1.2)])
