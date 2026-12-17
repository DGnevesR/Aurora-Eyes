"""ponte_pedra — ponte medieval de pedra, comprida e baixa, de três arcos (referência "Elongated Medieval Stone
Bridge"): arcos de volta-perfeita com aduelas e fecho, dois pilares no rio com quebra-mares de capitel em
pirâmide, cornija sob o tabuleiro, guarda-corpo de mureta de pedra com pilaretes, corrimão e balaústres de
madeira, piso de paralelepípedos, rampas de acesso nas duas cabeceiras, quatro lampiões de poste de madeira
com braço de ferro nas pontas, hera e musgo nas paredes.
  blender --background --factory-startup --python blender/vila_build.py -- ponte_pedra
Origem = meio da ponte no nível do chão das cabeceiras (z = 0). Comprimento ao longo de X.
Studio: tools/studio/pontes_pedra.lua (usa o mesmo perfil do tabuleiro — mantenha os números iguais).
"""
import math

from mathutils import Matrix, Vector

VIEW_SCALE = 150
VIEW_Z = 6

L2 = 116.0  # meio comprimento (ponta a ponta)
HW = 10.4  # meia largura das paredes
CURB_Y = 9.6  # eixo da mureta
CURB_W, CURB_H = 1.6, 1.4
RAIL_H = 4.4  # corrimão acima do piso
ABUT = 54.0  # face dos encontros (fim dos arcos)
ARCOS = [(-39.0, 15.0), (0.0, 16.0), (39.0, 15.0)]  # (centro, raio) — nascem em z = 0
PILARES = [-20.0, 20.0]
PIER_HW = 4.0
FUNDO = -10.0
POSTS = [-112.0, -92.0, -73.0, -54.0, -39.0, -20.0, 0.0, 20.0, 39.0, 54.0, 73.0, 92.0, 112.0]
TOPO = 19.0  # piso nos encontros (o meio sobe mais 1)


def deck(x):
    """altura do piso (topo dos paralelepípedos)."""
    a = abs(x)
    if a <= ABUT:
        return TOPO + 1.0 * (1 - (a / ABUT) ** 2)
    t = max(0.0, (L2 - a) / (L2 - ABUT))
    return 0.6 + (TOPO - 0.6) * (0.6 * t + 0.4 * (3 * t * t - 2 * t ** 3))


def intradorso(x):
    for (cx, r) in ARCOS:
        if abs(x - cx) < r:
            return math.sqrt(r * r - (x - cx) ** 2)
    return None


def amostras():
    xs = set()
    x = -L2
    while x <= L2 + 1e-6:
        xs.add(round(x, 3))
        x += 4.0
    for (cx, r) in ARCOS:
        n = 24
        for i in range(n + 1):
            a = math.pi * i / n
            xs.add(round(cx - r * math.cos(a), 3))
    for p in PILARES:
        xs.add(p - PIER_HW)
        xs.add(p + PIER_HW)
    x = -ABUT
    while x <= ABUT:
        xs.add(round(x, 3))
        x += 2.0
    return sorted(xs)


def corpo(k, xs):
    """Massa da ponte em fatias: de baixo (intradorso do arco ou fundação) até logo abaixo do piso."""
    for xa, xb in zip(xs[:-1], xs[1:]):
        xm = (xa + xb) / 2
        ia, ib = intradorso(xa + 1e-4), intradorso(xb - 1e-4)
        inside = intradorso(xm) is not None
        za = ia if (inside and ia is not None) else FUNDO
        zb = ib if (inside and ib is not None) else FUNDO
        if inside:
            za = max(0.0, za)
            zb = max(0.0, zb)
        ta, tb = deck(xa) - 0.45, deck(xb) - 0.45
        pts = [(xa, -HW, za), (xb, -HW, zb), (xb, -HW, tb), (xa, -HW, ta)]
        k.extrude(pts, (0, 2 * HW, 0), "Cantaria")


def piso(k, xs):
    s = 0.0
    for xa, xb in zip(xs[:-1], xs[1:]):
        za, zb = deck(xa), deck(xb)
        ds = math.hypot(xb - xa, zb - za)
        y0, y1 = -CURB_Y, CURB_Y
        T = 10.0
        k.face("Paralelepipedo", [Vector((xa, y0, za)), Vector((xb, y0, zb)), Vector((xb, y1, zb)), Vector((xa, y1, za))],
               [(s / T, y0 / T), ((s + ds) / T, y0 / T), ((s + ds) / T, y1 / T), (s / T, y1 / T)])
        s += ds


def cornija(k, xs):
    """Faixa de pedra saliente sob o tabuleiro, acompanhando o perfil."""
    step = [x for x in xs if abs(x) <= L2 - 3]
    for side in (-1, 1):
        for xa, xb in zip(step[:-1], step[1:]):
            k.beam((xa, side * (HW + 0.35), deck(xa) - 1.15), (xb, side * (HW + 0.35), deck(xb) - 1.15), 0.9, 1.0,
                   "Cantaria")


def aduelas(k):
    """Anel de aduelas salientes em cada face de cada arco, com a pedra de fecho maior."""
    for (cx, r) in ARCOS:
        n = max(9, round(math.pi * r / 2.3)) | 1
        for side in (-1, 1):
            for i in range(n):
                a = math.pi * (i + 0.5) / n
                fecho = i == n // 2
                ln = 3.2 if fecho else (2.5 if i % 2 else 2.1)
                wd = (math.pi * r / n) * (1.25 if fecho else 0.92)
                c = Vector((cx - math.cos(a) * (r + ln / 2 - 0.1), side * (HW + 0.35), math.sin(a) * (r + ln / 2 - 0.1)))
                R = Matrix.Rotation(a - math.pi / 2, 3, "Y")
                k.box(c, (wd, 1.4 if fecho else 1.0, ln), "Cantaria", rot=R, base=False)


def pilares(k):
    """Pilares no rio: sapata e quebra-mares triangulares dos dois lados, com capitel em pirâmide."""
    for px in PILARES:
        k.box((px, 0, FUNDO), (PIER_HW * 2 + 2.0, 2 * HW + 1.6, -FUNDO - 1.8), "Pedra")
        top = deck(px) - 1.8
        for side in (-1, 1):
            y0 = side * HW
            tip = side * (HW + 5.2)
            tri = [(px - PIER_HW, y0, FUNDO), (px + PIER_HW, y0, FUNDO), (px, tip, FUNDO)]
            k.extrude(tri, (0, 0, top - FUNDO), "Cantaria")
            # cordão no alto do quebra-mar
            band = [(px - PIER_HW - 0.4, y0, top - 0.6), (px + PIER_HW + 0.4, y0, top - 0.6),
                    (px, tip + side * 0.5, top - 0.6)]
            k.extrude(band, (0, 0, 0.6), "Pedra")
            # pirâmide
            cen = Vector((px, (y0 + tip) / 2 + side * 0.3, top + 3.6))
            base = [Vector((px - PIER_HW - 0.4, y0, top)), Vector((px + PIER_HW + 0.4, y0, top)),
                    Vector((px, tip + side * 0.5, top))]
            for i in range(3):
                a, b = base[i], base[(i + 1) % 3]
                tri3 = [a, b, cen] if side > 0 else [b, a, cen]
                k.face("Cantaria", tri3)


def guarda_corpo(k, xs):
    step = [x for x in xs if -L2 + 2 <= x <= L2 - 2]
    for side in (-1, 1):
        y = side * CURB_Y
        # mureta
        for xa, xb in zip(step[:-1], step[1:]):
            k.beam((xa, y, deck(xa) + CURB_H / 2), (xb, y, deck(xb) + CURB_H / 2), CURB_W, CURB_H, "Cantaria")
        # pilaretes
        for px in POSTS:
            pon = abs(px) > L2 - 6
            sz = 3.2 if pon else 2.5
            h = 6.2 if pon else 5.4
            z = deck(px)
            k.box((px, y, z - 0.2), (sz, sz, h), "Cantaria")
            k.box((px, y, z + h - 0.2), (sz + 0.6, sz + 0.6, 0.5), "Pedra")
            k.box((px, y, z + h + 0.3), (sz * 0.55, sz * 0.55, 0.5), "Pedra")
        # corrimão de madeira e balaústres entre os pilaretes
        for pa, pb in zip(POSTS[:-1], POSTS[1:]):
            xa, xb = pa + 1.4, pb - 1.4
            n = max(2, int((xb - xa) / 2.0))
            prev = None
            for i in range(n + 1):
                x = xa + (xb - xa) * i / n
                p = Vector((x, y, deck(x) + RAIL_H))
                if prev is not None:
                    k.beam(prev, p, 0.7, 0.5, "Madeira")
                prev = p
                if 0 < i < n:
                    k.box((x, y, deck(x) + CURB_H), (0.35, 0.35, RAIL_H - CURB_H - 0.2), "Madeira")


def lampioes(k):
    for sx in (-1, 1):
        px = sx * 112.0
        for side in (-1, 1):
            y = side * CURB_Y
            z0 = deck(px) - 0.2 + 6.2 + 0.8
            k.box((px, y, z0), (0.8, 0.8, 9.0), "Madeira")
            top = z0 + 9.0
            # braço de ferro para dentro do tabuleiro, com mão-francesa
            k.beam((px, y, top - 0.8), (px, y - side * 2.6, top - 0.8), 0.3, 0.3, "Ferro")
            k.beam((px, y - side * 0.1, top - 2.3), (px, y - side * 1.6, top - 0.9), 0.2, 0.2, "Ferro")
            ly = y - side * 2.4
            k.box((px, ly, top - 1.6), (0.15, 0.15, 0.7), "Ferro")
            k.box((px, ly, top - 3.9), (1.1, 1.1, 0.25), "Ferro")
            k.box((px, ly, top - 3.65), (0.9, 0.9, 1.5), "Luz")
            k.box((px, ly, top - 2.15), (1.2, 1.2, 0.25), "Ferro")
            k.box((px, ly, top - 1.9), (0.55, 0.55, 0.4), "Ferro")
            for ox in (-0.5, 0.5):
                for oy in (-0.5, 0.5):
                    k.box((px + ox, ly + oy, top - 3.7), (0.12, 0.12, 1.6), "Ferro")
            k.marker("Luz", (px, ly, top - 2.9))


def hera(k):
    """Hera nas paredes e musgo em cima das pedras."""
    r = k.rnd
    focos = [(-57, -1), (52, 1), (-22, 1), (21, -1), (-64, 1), (62, -1), (0, -1)]
    for (fx, side) in focos:
        for _ in range(38):
            x = fx + r.uniform(-4.5, 4.5)
            zmax = deck(x) - 1.6
            z = zmax - r.random() ** 0.8 * min(11, zmax)
            ib = intradorso(x)
            if ib is not None and z < ib + 1.5:
                continue
            k.box((x, side * (HW + 0.75), z), (r.uniform(0.6, 1.1), 0.12, r.uniform(0.6, 1.1)), "Musgo",
                  rot=Matrix.Rotation(r.uniform(-0.6, 0.6), 3, "Y"), base=False)
    for _ in range(10):
        x = r.uniform(-L2 + 8, L2 - 8)
        side = r.choice((-1, 1))
        k.blob((x, side * CURB_Y, deck(x) + CURB_H), r.uniform(0.8, 1.4), 0.7, 0.35, "Musgo", n=6)
    for px in PILARES:  # musgo na linha d'água
        for side in (-1, 1):
            for _ in range(5):
                k.blob((px + r.uniform(-3, 3), side * (HW + r.uniform(0.5, 3.5)), r.uniform(-0.6, 0.4)), r.uniform(1.0, 1.8),
                       r.uniform(0.6, 1.0), 0.5, "Musgo", n=6)


def build(k):
    xs = amostras()
    corpo(k, xs)
    piso(k, xs)
    cornija(k, xs)
    aduelas(k)
    pilares(k)
    guarda_corpo(k, xs)
    lampioes(k)
    hera(k)
