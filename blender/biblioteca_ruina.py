"""biblioteca_ruina — a biblioteca (biblioteca.py) destruída, para as vilas em ruína: mesma planta e escala,
telhados abertos com caibros à mostra, vitrais e janelas quebrados, cúpula de cobre da torre partida (com a
esfera armilar caída), rombo desabado entre a ala esquerda e o pavilhão com monte de entulho e vigas,
rachaduras e reboco caído, alpendre cedendo, um poste de lampião tombado e entulho pelo calçamento.
  blender --background --factory-startup --python blender/vila_build.py -- biblioteca_ruina
"""
import math

from mathutils import Matrix, Vector

import biblioteca as B
import vila_gotico as G
import vila_parts as P
import vila_ruina as R
import vila_saber as V
from vila_parts import Rz, Wall

SCALE = B.SCALE
VIEW_SCALE = B.VIEW_SCALE
VIEW_Z = B.VIEW_Z

# buracos de cada telhado, na ordem em que a biblioteca chama P.roof:
# salão, água-furtada, água-furtada, pavilhão, ala esquerda, água-furtada da ala, ala direita
BURACOS = [
    [(-1, -15.0, -6.5, 0.15, 0.96), (1, -4.0, 7.0, 0.25, 0.97), (-1, 9.0, 15.5, 0.35, 0.92)],
    [],
    [(1, -1.2, 1.4, 0.2, 0.9)],
    [(1, -4.5, 2.5, 0.3, 0.92)],
    [(-1, -5.5, 5.0, 0.1, 0.97), (1, -1.5, 4.5, 0.3, 0.95)],
    [],
    [(-1, -3.5, 3.0, 0.05, 0.96), (1, -2.0, 3.5, 0.15, 0.93)],
]


def cupula_quebrada(k, cx, cy, z, r, n=16, bands=6):
    """Cúpula de cobre partida: as duas faixas de baixo inteiras, as de cima só na metade de trás, com a
    borda serrilhada e nervuras quebradas apontando para cima."""
    rnd = k.rnd
    k.cyl((cx, cy, z - 0.3), r + 0.35, 0.5, n, "Cantaria")
    a0, a1 = math.radians(20), math.radians(165)  # trecho que sobrou (atrás, longe da frente −Y)

    def ponto(a, p, rr=r):
        return Vector((cx + math.cos(a) * rr * math.cos(p), cy + math.sin(a) * rr * math.cos(p), z + rr * math.sin(p) * 1.1))

    for i in range(bands):
        p0, p1 = math.pi / 2 * i / bands, math.pi / 2 * (i + 1) / bands
        if i < 1:
            r0, r1 = r * math.cos(p0), r * math.cos(p1)
            k.cyl((cx, cy, z + r * math.sin(p0) * 1.1), r0, (math.sin(p1) - math.sin(p0)) * r * 1.1, n, "Cobre", cap_mat="Carvao", r2=r1)
            continue
        m = 14
        for j in range(m):
            aa, ab = a0 + (a1 - a0) * j / m, a0 + (a1 - a0) * (j + 1) / m
            # borda serrilhada: quanto mais alto, menos sobra
            corte = 1.0 - (i - 1) / (bands - 1) * rnd.uniform(0.5, 1.1)
            mid = (j + 0.5) / m
            if abs(mid - 0.5) * 2 > corte + 0.15:
                continue
            pts = [ponto(aa, p0), ponto(ab, p0), ponto(ab, p1), ponto(aa, p1)]
            uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
            k.face("Cobre", pts, uv)
            k.face("Cobre", list(reversed([q - (q - Vector((cx, cy, q.z))).normalized() * 0.15 for q in pts])), uv)
    for j in range(8):  # nervuras: inteiras atrás, tocos quebrados na frente
        a = 2 * math.pi * j / 8
        atras = a0 <= a <= a1
        topo = bands if atras and rnd.random() < 0.6 else rnd.randint(1, 2)
        prev = None
        for i in range(topo + 1):
            p = math.pi / 2 * i / bands
            q = ponto(a, p, r + 0.08)
            if prev is not None:
                k.beam(prev, q, 0.22, 0.22, "Bronze")
            prev = q
    # cobre amassado caído na galeria
    for _ in range(4):
        a = rnd.uniform(-2.6, -0.5)
        c = Vector((cx + math.cos(a) * (r + 1.0), cy + math.sin(a) * (r + 1.0), z - 4.6))
        k.box(c, (rnd.uniform(1.0, 1.8), rnd.uniform(0.8, 1.4), 0.15), "Cobre",
              rot=Rz(rnd.uniform(0, 3)) @ Matrix.Rotation(rnd.uniform(-0.5, 0.5), 3, "X"))
    return z + r * 0.7


def armilar_caida(k, x, y, z, r=1.5):
    """Esfera armilar caída no chão, tombada de lado."""
    c = Vector((x, y, r * 0.9))
    tilt = Matrix.Rotation(1.1, 3, "X") @ Rz(0.5)
    V.ring(k, c, tilt @ Vector((1, 0, 0)), tilt @ Vector((0, 1, 0)), r, 0.16, "Bronze")
    V.ring(k, c, tilt @ Vector((1, 0, 0)), tilt @ Vector((0, 0, 1)), r * 0.98, 0.16, "Bronze")
    k.beam(c - tilt @ Vector((0, 0, r + 0.4)), c + tilt @ Vector((0, 0, r + 0.4)), 0.1, 0.1, "Ferro")
    k.cyl((x + 2.0, y - 0.6, 0), 0.5, 0.5, 8, "Bronze", r2=0.3)


def poste_caido(k, x, y, ang=0.6, h=6.5):
    """Poste de lampião tombado no chão, com a lanterna quebrada (apagada)."""
    d = Vector((math.cos(ang), math.sin(ang), 0))
    k.cyl((x, y, 0), 0.5, 0.5, 8, "Ferro", r2=0.35)
    k.beam(Vector((x, y, 0.4)), Vector((x, y, 0.4)) + d * h + Vector((0, 0, -0.1)), 0.3, 0.3, "Ferro")
    lp = Vector((x, y, 0.45)) + d * (h + 0.6)
    k.box(lp, (1.0, 0.75, 0.75), "Carvao", rot=Rz(ang), base=False)
    for s in (-1, 1):
        k.box(lp + Vector((-d.y, d.x, 0)) * 0.38 * s, (1.0, 0.1, 0.1), "Ferro", rot=Rz(ang), base=False)
    for _ in range(3):
        q = lp + Vector((k.rnd.uniform(-1, 1), k.rnd.uniform(-1, 1), -0.3))
        k.box(q, (0.35, 0.25, 0.05), "Luz", rot=Rz(k.rnd.uniform(0, 3)))


def build(k):
    orig_p = {n: getattr(P, n) for n in ("roof", "window", "attic", "door", "lean_roof", "timber_wall")}
    orig_g = {"lancet": G.lancet, "apse": G.apse}
    orig_v = {n: getattr(V, n) for n in ("dome", "armillary", "lamp_post", "paved_ground")}
    conta = {"roof": 0, "window": 0, "lancet": 0, "lamp": 0}
    torre = {}

    def roof(*a, **kw):
        i = conta["roof"]
        conta["roof"] += 1
        kw.setdefault("holes", BURACOS[i] if i < len(BURACOS) else [])
        res = orig_p["roof"](*a, **kw)
        if kw["holes"]:
            k_, c, yaw, length, half, z_e, z_r = a[:7]
            R.caibros_espetados(k_, c, yaw, half, z_e, z_r, kw["holes"], n=2 if i else 3)
        return res

    def timber_wall(k_, w, length, z0, z1, openings=(), **kw):
        res = orig_p["timber_wall"](k_, w, length, z0, z1, openings, **kw)
        rr = k_.rnd
        n = max(1, int(length // 4.0))
        for j in range(n):
            a_, b_ = length * j / n + 0.45, length * (j + 1) / n - 0.45
            if any(a_ - 1.0 < s + ow / 2 and b_ + 1.0 > s - ow / 2 for (s, ow, _, _) in openings) or rr.random() > 0.3:
                continue
            R.paineis_sem_reboco(k_, w, a_ - 0.45, b_ + 0.45, z0, z1, frac=1.0, spacing=length)
        return res

    def paved_ground(k_, poly, curb=0.9):
        return orig_v["paved_ground"](k_, R.poligono_quebrado(poly, (0, 6, 11), k_.rnd), curb)

    def apse(k_, cx, cy, r_, z_wall, z_apex, segs=4, windows=True):
        res = orig_g["apse"](k_, cx, cy, r_, z_wall, z_apex, segs, windows)
        pts = [Vector((cx + r_ * math.cos(math.pi * i / segs), cy + r_ * math.sin(math.pi * i / segs), 0)) for i in range(segs + 1)]
        for i in (1, 2):
            a_, b_ = pts[i], pts[i + 1]
            u = (b_ - a_).normalized()
            n = u.cross(Vector((0, 0, 1))).normalized()
            L = (b_ - a_).length
            R.brecha(k_, Wall(a_, u, n), 0.2, L - 0.3, 4.5 if i == 1 else 2.0, z_wall + 0.6, vigas=1, out=0.12)
        return res

    def window(*a, **kw):
        conta["window"] += 1
        kw.setdefault("broken", conta["window"] % 3 != 1)
        return orig_p["window"](*a, **kw)

    def attic(*a, **kw):
        kw.setdefault("inner", "Carvao")
        return orig_p["attic"](*a, **kw)

    def door(k_, w, s, z0, dw=4.0, dh=7.0, out0=0.0):
        return R.porta_solta(k_, w, s, z0, dw=dw, dh=dh)

    def lean_roof(k_, w, s0, s1, z_hi, z_lo, depth, mat="Tabuas"):
        # alpendre cedendo: a ponta de fora caiu
        return orig_p["lean_roof"](k_, w, s0, s1, z_hi, z_lo - 2.2, depth, mat=mat)

    def lancet(k_, w, s, zb, width=2.0, h=3.4, glass="Vitral", **kw):
        conta["lancet"] += 1
        if conta["lancet"] % 2 == 0 or (glass == "Janela" and conta["lancet"] % 3 == 0):
            glass = "Carvao"  # vidro estilhaçado: só o vão escuro
        return orig_g["lancet"](k_, w, s, zb, width, h, glass=glass, **kw)

    def dome(k_, cx, cy, z, r, n=16, bands=6):
        torre.update(cx=cx, cy=cy, z=z, r=r)
        return cupula_quebrada(k_, cx, cy, z, r, n, bands)

    def armillary(k_, x, y, z, r=1.5):
        return None  # caiu: vai para o chão depois

    def lamp_post(k_, x, y, h=6.5, name="Luz"):
        conta["lamp"] += 1
        if conta["lamp"] == 2:
            return poste_caido(k_, x, y, ang=-2.4, h=h)
        if conta["lamp"] == 4:
            return R.lampiao_inclinado(k_, x, y, ang=0.4, tilt=0.32, h=h, name=name)
        return orig_v["lamp_post"](k_, x, y, h=h, name=name)

    P.roof, P.window, P.attic, P.door, P.lean_roof, P.timber_wall = roof, window, attic, door, lean_roof, timber_wall
    G.lancet, G.apse = lancet, apse
    V.dome, V.armillary, V.lamp_post, V.paved_ground = dome, armillary, lamp_post, paved_ground
    try:
        B.build(k)
    finally:
        for n, f in orig_p.items():
            setattr(P, n, f)
        G.lancet, G.apse = orig_g["lancet"], orig_g["apse"]
        for n, f in orig_v.items():
            setattr(V, n, f)
    r = k.rnd

    # --- rombo desabado entre a ala esquerda e o pavilhão (frente) ---
    lw = Wall((B.LX0 - 0.2, B.LY0 - 0.5), (1, 0, 0), (0, -1, 0))  # frente da ala esquerda
    R.brecha(k, lw, 4.2, 10.0, 0.6, 12.5, vigas=3)
    R.rombo(k, lw, 1.8, 2.2, larg=2.0, alt=1.8)
    lado = Wall((B.LX1 + 0.2, B.LY0 - 0.5), (0, 1, 0), (1, 0, 0))  # lado da ala esquerda virado para o pavilhão
    R.brecha(k, lado, 0.6, 6.0, 0.6, 10.5, vigas=2, monte=False)
    hw = Wall((B.HX0 - 0.2, B.HY0 - 0.3), (1, 0, 0), (0, -1, 0))  # frente do salão
    R.rombo(k, hw, 12.0, 9.0, larg=3.0, alt=3.0, chao=False)
    for _ in range(48):  # monte de entulho no canto
        x, y = r.uniform(-11.5, -6.5), r.uniform(-15.5, -11.0)
        s = r.uniform(0.8, 2.0)
        h = max(0.0, 3.2 - math.hypot(x + 9.0, y + 12.5) * 0.7)
        k.box((x, y, h * r.uniform(0.2, 0.9)), (s * r.uniform(0.9, 1.5), s, s * 0.6),
              "Pedra" if r.random() < 0.75 else "Reboco",
              rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.5, 0.5), 3, "X"))
    for (a, b) in (((-12.0, -15.5, 0.2), (-9.5, -11.4, 9.5)), ((-7.0, -16.0, 0.2), (-9.0, -11.6, 7.8)),
                   ((-11.0, -13.5, 0.4), (-6.8, -12.0, 4.5)), ((-10.5, -17.0, 0.1), (-6.0, -15.5, 1.2))):
        R.viga_caida(k, Vector(a), Vector(b), w=0.6)
    # caibros quebrados pendurados para fora do telhado da ala esquerda
    for i in range(4):
        x = B.LX0 + 2.0 + i * 2.2
        k.beam(Vector((x, B.LY0 - 0.2, B.L_EAVE + 1.5)), Vector((x + r.uniform(-0.8, 0.8), B.LY0 - 2.8, B.L_EAVE - 2.5)),
               0.4, 0.4, "Madeira")

    # --- torre: rachaduras, reboco caído, armilar no chão ---
    cx, cy, rt = B.TOWER
    for (a, z) in ((-1.9, 9.0), (-1.2, 14.0), (-0.4, 7.5), (0.5, 12.0)):
        nn = Vector((math.cos(a), math.sin(a), 0))
        tw = Wall((cx + nn.x * (rt + 0.02), cy + nn.y * (rt + 0.02)), Vector((-math.sin(a), math.cos(a), 0)), nn)
        R.rachadura(k, tw, 0.0, z, 3.4)
    a = -1.0
    nn = Vector((math.cos(a), math.sin(a), 0))
    R.rombo(k, Wall((cx + nn.x * rt, cy + nn.y * rt), Vector((-math.sin(a), math.cos(a), 0)), nn), 0.0, 16.0,
            larg=2.4, alt=2.6, chao=False)
    armilar_caida(k, cx + 6.5, cy - 7.0, 0)

    # --- rachaduras no reboco do andar de cima ---
    for (s, z) in ((5.0, 9.5), (20.0, 11.0), (28.0, 9.0)):
        R.rachadura(k, hw, s, z, 2.6)
    back = Wall((B.HX1 + 0.2, B.HY1 + 0.3), (-1, 0, 0), (0, 1, 0))
    R.brecha(k, back, 19.0, 26.5, 0.6, 11.5, vigas=3)
    R.brecha(k, back, 2.0, 6.0, 7.6, 12.0, vigas=1, monte=False, borda="Madeira")
    lest = Wall((23.4, -4.2), (0, 1, 0), (1, 0, 0))  # empena da ala direita
    R.brecha(k, lest, 1.0, 4.4, 6.0, 10.2, vigas=1, monte=False, borda="Madeira")
    # topo da torre partido (tambor aberto na frente) e galeria com tábuas penduradas
    a = -1.25
    nn = Vector((math.cos(a), math.sin(a), 0))
    R.brecha(k, Wall((cx + nn.x * rt, cy + nn.y * rt), Vector((-math.sin(a), math.cos(a), 0)), nn), -1.9, 1.9, 20.6, 25.0,
             vigas=0, monte=False, borda="Cantaria", bloco=0.8)
    rb = rt + 1.7
    for j in range(5):
        aa = -1.9 + j * 0.28
        p0 = Vector((cx + math.cos(aa) * (rb - 0.3), cy + math.sin(aa) * (rb - 0.3), 20.0))
        p1 = p0 + Vector((math.cos(aa) * r.uniform(0.3, 1.2), math.sin(aa) * r.uniform(0.3, 1.2), -r.uniform(2.0, 4.5)))
        k.beam(p0, p1, 0.5 if j % 2 else 0.25, 0.18 if j % 2 else 0.25, "Tabuas" if j % 2 else "Madeira")
    for (s, z) in ((7.0, 10.0), (24.0, 9.0)):
        R.rachadura(k, back, s, z, 2.4)

    # --- entulho pelo calçamento (fora das paredes) ---
    livre = [(B.HX0 - 0.6, B.HX1 + 0.6, B.HY0 - 0.6, B.HY1 + 0.6), (-B.PX - 0.6, B.PX + 0.6, B.PY0 - 0.6, B.HY0),
             (B.LX0 - 0.6, B.LX1 + 0.6, B.LY0 - 1.0, B.HY0), (B.HX1, 23.6, -4.6, 7.6),
             (cx - rt - 2.0, cx + rt + 2.0, cy - rt - 2.0, cy + rt + 2.0), (-6.5, 6.5, -21.0, B.PY0)]
    R.entulho(k, -25.0, 29.0, -20.0, 17.0, tabuas=22, pedras=30, telhas=20, livre=livre)
    R.viga_caida(k, Vector((24.5, -6.5, 0.1)), Vector((21.5, -4.0, 8.5)))
    R.viga_caida(k, Vector((-23.5, 11.5, 0.1)), Vector((-20.4, 9.0, 10.5)))
    # lajes do calçamento soltas e levantadas
    for _ in range(10):
        x, y = r.uniform(-24, 28), r.uniform(-19.5, 16)
        if any(a0 <= x <= a1 and b0 <= y <= b1 for (a0, a1, b0, b1) in livre):
            continue
        k.box((x, y, 0.1), (r.uniform(1.8, 3.0), r.uniform(1.4, 2.4), 0.35), "Calcamento",
              rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(0.08, 0.25), 3, "X"))
    # mato crescendo nas frestas
    for _ in range(18):
        x, y = r.uniform(-25, 29), r.uniform(-20, 17)
        if any(a0 <= x <= a1 and b0 <= y <= b1 for (a0, a1, b0, b1) in livre):
            continue
        k.blob((x, y, 0.2), r.uniform(0.5, 1.1), r.uniform(0.5, 1.0), 0.45, "Musgo", n=6)
