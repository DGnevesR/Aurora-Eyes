"""posto_montanha — posto de vigia no topo dos Montes da Guilda (referência do usuário: casa rústica com
torre de vigia treliçada no topo esquerdo da montanha). Feito com o mesmo kit e texturas das casas da vila.

Terraço de pedra cravado na rocha (saia funda) com piso de calçamento e mureta; casa com térreo de pedra
e andar de cima em enxaimel, telhado íngreme (tingido de vermelho no Studio), chaminé de pedra com hera na
empena oeste, porta com degraus e lampião; torre de vigia de madeira com X em todas as faces, escada,
plataforma com guarda-corpo e telhado em pirâmide, apoiada no mesmo terraço (ligada à casa por ele).

Origem = centro do terraço, z = 0 no piso. Frente (porta) para -Y.
  blender --background --factory-startup --python blender/vila_build.py -- posto_montanha
"""
import math

import vila_parts as P
from vila_parts import Rz, Wall

VIEW_SCALE = 70
VIEW_Z = 14

# terraço
TX0, TX1, TY0, TY1 = -21.0, 21.0, -14.0, 12.0
# casa
STONE = 7.0
FLOOR = 0.9
MX0, MX1, MY = -18.0, 2.0, 6.5
EAVE, RIDGE = 13.5, 21.5
J = 0.45  # balanço do andar de cima
# torre
TCX, TCY = 12.0, 1.0
T_H = 24.0  # piso da plataforma
T_B0, T_B1 = 4.2, 3.0  # meia largura embaixo / em cima


def terrace(k):
    r = k.rnd
    cx, cy = (TX0 + TX1) / 2, (TY0 + TY1) / 2
    W, D = TX1 - TX0, TY1 - TY0
    k.box((cx, cy, -14.0), (W, D, 14.0), "Pedra")  # saia funda: entra na rocha do pico
    k.box((cx, cy, -0.05), (W - 1.0, D - 1.0, 0.3), "Calcamento")
    # pedras grandes na borda (irregulares) e mureta baixa, com abertura na frente da porta
    for side in range(4):
        horiz = side % 2 == 0
        length = W if horiz else D
        sgn = -1 if side < 2 else 1
        t = -length / 2 + 0.3
        while t < length / 2 - 1.0:
            s = min(r.uniform(2.4, 3.8), length / 2 - t)
            if s < 1.0:
                break
            px = cx + t + s / 2 if horiz else cx + sgn * (W / 2 - 0.9)
            py = cy + sgn * (D / 2 - 0.9) if horiz else cy + t + s / 2
            porta = horiz and sgn < 0 and abs(px - (MX0 + 9.0)) < 3.5
            h = 0.25 if porta else r.uniform(1.0, 1.6)
            size = (s - 0.2, 1.8, h) if horiz else (1.8, s - 0.2, h)
            k.box((px, py, 0.0), size, "Pedra", rot=Rz(r.uniform(-0.05, 0.05)))
            t += s
    # musgo nas juntas da saia
    for _ in range(10):
        x = r.uniform(TX0 + 1, TX1 - 1)
        y = TY0 - 0.05 if r.random() < 0.5 else TY1 + 0.05
        k.box((x, y, r.uniform(-9, -2)), (r.uniform(1.5, 3.5), 0.3, r.uniform(0.6, 1.4)), "Musgo")


def house(k):
    # térreo de pedra + rodapé
    k.box(((MX0 + MX1) / 2, 0, 0), (MX1 - MX0, 2 * MY, STONE), "Pedra")
    k.box(((MX0 + MX1) / 2, 0, 0), (MX1 - MX0 + 0.5, 2 * MY + 0.5, 1.0), "Pedra")
    # andar de cima em enxaimel (um pouco saliente) e sótão
    ux0, ux1, uy = MX0 - J, MX1 + J, MY + J
    k.box(((ux0 + ux1) / 2, 0, STONE), (ux1 - ux0, 2 * uy, EAVE - STONE), "Reboco")
    P.attic(k, ((ux0 + ux1) / 2, 0), 0.0, ux1 - ux0, uy, EAVE, RIDGE)
    for (o, u, n, length) in (((ux0, -uy), (1, 0, 0), (0, -1, 0), ux1 - ux0), ((ux1, uy), (-1, 0, 0), (0, 1, 0), ux1 - ux0)):
        w = Wall(o, u, n)
        w.box(k, length / 2, STONE - 0.75, (length + 0.4, 0.9, 0.75), "Madeira", out=0.0)
        nb = int(length / 1.6)
        for i in range(nb):
            w.box(k, (i + 0.5) * length / nb, STONE - 1.25, (0.5, J + 0.6, 0.5), "Madeira", out=-J / 2 + 0.05)
    zb, hh = STONE + 1.5, 2.9
    fl = ux1 - ux0
    front = Wall((ux0, -uy), (1, 0, 0), (0, -1, 0))
    wins = [4.0, 10.4, 16.6]
    P.timber_wall(k, front, fl, STONE, EAVE, [(s, 2.6, zb, zb + hh) for s in wins])
    for s in wins:
        P.window(k, front, s, zb, 2.6, hh, flowers=(s != 10.4))
    back = Wall((ux1, uy), (-1, 0, 0), (0, 1, 0))
    bw = [6.0, 14.5]
    P.timber_wall(k, back, fl, STONE, EAVE, [(s, 2.6, zb, zb + hh) for s in bw])
    for s in bw:
        P.window(k, back, s, zb, 2.6, hh)
    west = Wall((ux0, uy), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, west, 2 * uy, STONE, EAVE, [])
    P.gable_timber(k, west, uy, EAVE, RIDGE)
    east = Wall((ux1, -uy), (0, 1, 0), (1, 0, 0))
    P.timber_wall(k, east, 2 * uy, STONE, EAVE, [(uy, 2.4, zb, zb + 2.6)])
    P.window(k, east, uy, zb, 2.4, 2.6)
    P.gable_timber(k, east, uy, EAVE, RIDGE)
    P.window(k, east, uy, EAVE + 1.8, 1.8, 2.0, shutters=False)
    for (x, y) in ((ux0, -uy), (ux0, uy), (ux1, -uy), (ux1, uy)):
        k.box((x, y, STONE), (1.0, 1.0, EAVE - STONE), "Madeira")
    P.roof(k, ((ux0 + ux1) / 2, 0), 0.0, ux1 - ux0, uy, EAVE, RIDGE, moss=5)
    # térreo: porta, degraus, lampião e janelas
    gf = Wall((MX0, -MY), (1, 0, 0), (0, -1, 0))
    ds = 9.0
    P.door(k, gf, ds, FLOOR, dw=3.6, dh=5.4)
    P.steps(k, gf, ds, 5.0, n=2, rise=FLOOR / 2)
    P.lamp(k, gf, ds - 3.0, 4.4)
    for s in (3.4, 15.6):
        P.window(k, gf, s, 2.8, 2.2, 2.3)
    # chaminé de pedra com hera na empena oeste
    P.chimney(k, MX0 - 2.3, -0.8, RIDGE + 4.5, -1, -1, base=(4.4, 5.0), shaft=(3.2, 3.6), z_step=9.5, ivy=90)
    # coisas no terraço
    P.barrel(k, MX0 + 2.0, -MY - 2.2)
    P.barrel(k, MX0 + 4.0, -MY - 1.6, 0.85)
    P.bench(k, MX0 + 15.8, -MY - 2.4, length=4.0)
    P.crate(k, MX1 + 2.4, MY - 1.2, 1.7, 0.25)
    P.crate(k, MX1 + 2.4, MY - 1.2, 1.3, 0.9, z=1.7)
    gb = Wall((MX1, MY), (-1, 0, 0), (0, 1, 0))
    P.woodshed(k, gb, 2.0, 10.0, 3.2, 5.6)


def tower(k):
    def canto(sx, sy, t):
        w = T_B0 + (T_B1 - T_B0) * t
        return (TCX + sx * w, TCY + sy * w, T_H * t)

    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    # sapatas de pedra e pernas
    for (sx, sy) in cantos:
        x, y, _ = canto(sx, sy, 0)
        k.box((x, y, 0), (1.9, 1.9, 1.2), "Pedra")
        k.beam(canto(sx, sy, 0), canto(sx, sy, 1.0), 0.9, 0.9, "Madeira")
    niveis = [0.03, 0.36, 0.69, 1.0]
    for a in range(len(niveis) - 1):
        t0, t1 = niveis[a], niveis[a + 1]
        for i in range(4):
            c, d = cantos[i], cantos[(i + 1) % 4]
            k.beam(canto(*c, t0), canto(*d, t1), 0.42, 0.42, "Madeira")
            k.beam(canto(*d, t0), canto(*c, t1), 0.42, 0.42, "Madeira")
            k.beam(canto(*c, t1), canto(*d, t1), 0.55, 0.6, "Madeira")
    # escada de mão na face oeste (do lado da casa)
    x0 = TCX - T_B0 - 0.4
    for s in (-0.8, 0.8):
        k.beam((x0, TCY + s, 0), (TCX - T_B1 - 0.4, TCY + s, T_H + 1.0), 0.25, 0.25, "Madeira")
    for i in range(1, 22):
        z = i * (T_H / 22.0)
        t = z / T_H
        x = x0 + (T_B0 - T_B1) * t
        k.box((x, TCY, z), (0.25, 1.8, 0.2), "Madeira")
    # plataforma, guarda-corpo, postes e telhado em pirâmide
    s = T_B1 + 1.2
    k.box((TCX, TCY, T_H), (2 * s, 2 * s, 0.6), "Tabuas")
    for i in range(4):
        sx, sy = cantos[i]
        tx, ty = cantos[(i + 1) % 4]
        a = (TCX + sx * (s - 0.3), TCY + sy * (s - 0.3), T_H + 0.6)
        b = (TCX + tx * (s - 0.3), TCY + ty * (s - 0.3), T_H + 0.6)
        k.beam(a, (a[0], a[1], T_H + 6.2), 0.45, 0.45, "Madeira")
        for z in (1.4, 2.6):
            k.beam((a[0], a[1], a[2] + z), (b[0], b[1], b[2] + z), 0.3, 0.3, "Madeira")
    k.box((TCX, TCY, T_H + 6.2), (2 * s + 1.4, 2 * s + 1.4, 0.4), "Madeira")
    k.cyl((TCX, TCY, T_H + 6.6), (s + 0.9) * math.sqrt(2), 5.2, 4, "Telhado", rot=Rz(math.pi / 4), r2=0.05)
    k.beam((TCX, TCY, T_H + 11.6), (TCX, TCY, T_H + 13.6), 0.25, 0.25, "Ferro")


def build(k):
    terrace(k)
    house(k)
    tower(k)
