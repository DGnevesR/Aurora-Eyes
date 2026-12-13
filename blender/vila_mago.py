"""vila_mago — peças da torre do mago: fuste facetado em seções, escada em espiral por fora com parapeito,
runas brilhantes ("Runa" → Neon pulsando no Roblox), varanda com balaustrada, galeria de arcos
ogivais, agulha de ardósia com nervuras de bronze, agulhas menores e lucarnas, pórtico de entrada.
Mesmo jeito de vila_parts (Kit k, Wall w)."""
import math

from mathutils import Matrix, Vector

import vila_gotico as G
from vila_parts import Wall, Rx, Rz, Z

S = "Cantaria"

GLYPHS = [
    [((0, 0), (0, 1)), ((0, 0.7), (0.5, 1)), ((0, 0.4), (0.5, 0.7))],
    [((0.25, 0), (0.25, 1)), ((0, 0.75), (0.5, 0.5)), ((0, 0.25), (0.5, 0.5))],
    [((0, 0), (0.5, 1)), ((0.5, 0), (0, 1)), ((0.1, 0.5), (0.4, 0.5))],
    [((0.25, 0), (0.25, 1)), ((0, 1), (0.25, 0.7)), ((0.5, 1), (0.25, 0.7))],
    [((0, 0), (0, 1)), ((0, 1), (0.5, 0.65)), ((0.5, 0.65), (0, 0.35))],
    [((0, 0.5), (0.25, 1)), ((0.25, 1), (0.5, 0.5)), ((0.5, 0.5), (0.25, 0)), ((0.25, 0), (0, 0.5))],
    [((0.25, 0), (0.25, 1)), ((0, 0.6), (0.5, 0.9)), ((0, 0.2), (0.5, 0.5))],
]


class Tower:
    """Fuste poligonal em seções [(z0, z1, r)], n faces; a face 0 fica virada para −Y."""

    def __init__(self, sections, n=10):
        self.sections = sections
        self.n = n
        self.off = -math.pi / 2 - math.pi / n

    def r_at(self, z):
        for (z0, z1, r) in self.sections:
            if z < z1:
                return r
        return self.sections[-1][2]

    def facet_angle(self, i):
        return self.off + (2 * i + 1) * math.pi / self.n

    def facet(self, i, z):
        """Parede da face i na altura z (origem no meio da face)."""
        a = self.facet_angle(i)
        ap = self.r_at(z) * math.cos(math.pi / self.n)
        nn = Vector((math.cos(a), math.sin(a), 0))
        uu = Vector((-math.sin(a), math.cos(a), 0))
        return Wall((nn.x * ap, nn.y * ap), uu, nn)

    def build(self, k):
        R = Rz(self.off)
        for j, (z0, z1, r) in enumerate(self.sections):
            zb = z0 - 0.3 if j else z0  # começa dentro da cornija de baixo (tampas no mesmo plano dão faixa preta)
            k.cyl((0, 0, zb), r, z1 - zb, self.n, S, rot=R)
            k.cyl((0, 0, z1 - 0.55), r + 0.35, 0.7, self.n, S, rot=R)  # cornija (passa 0,15 do topo)
        z0, z1, r = self.sections[0]
        k.cyl((0, 0, 0), r + 0.6, 1.4, self.n, S, rot=R)
        for i in range(self.n):  # pilastras nas quinas da base
            a = self.off + 2 * math.pi * i / self.n
            k.box((math.cos(a) * r, math.sin(a) * r, 0), (1.2, 1.2, z1 - 0.6), S, rot=Rz(a))
            k.box((math.cos(a) * (r + 0.1), math.sin(a) * (r + 0.1), z1 - 1.6), (1.4, 1.4, 1.0), S, rot=Rz(a))


def rune(k, w, s, z, size=0.9, idx=0):
    for (a, b) in GLYPHS[idx % len(GLYPHS)]:
        pa = w.p(s + (a[0] - 0.25) * size, z + a[1] * size, 0.08)
        pb = w.p(s + (b[0] - 0.25) * size, z + b[1] * size, 0.08)
        k.beam(pa, pb, 0.17, 0.1, "Runa", up=w.n)


def rune_column(k, w, s, z, count=3, size=0.9, seed=0, light=False):
    for i in range(count):
        rune(k, w, s, z + i * size * 1.45, size, seed + i * 3)
    if light:
        k.marker("Runa", w.p(s, z + count * size * 0.7, 1.4))


def spiral_stair(k, T, theta0, turns, z_top, width=2.6, steps=64):
    """Escada em espiral por fora da torre, subindo no sentido anti-horário até z_top.
    Devolve a função z(θ) da escada (θ absoluto, em radianos)."""
    span = turns * 2 * math.pi
    rise = z_top / steps
    dth = span / steps
    for i in range(1, steps + 1):
        th = theta0 + dth * (i - 0.5)
        z = rise * i
        ap = T.r_at(z - 0.5) * math.cos(math.pi / T.n) - 0.2
        rc = ap + width / 2
        arc = dth * rc * 1.12
        c = Vector((math.cos(th) * rc, math.sin(th) * rc, 0))
        R = Rz(th + math.pi / 2)
        h = min(z, 1.3)
        k.box((c.x, c.y, z - h), (arc, width, h), S, rot=R)
        ro = ap + width - 0.18
        k.box((math.cos(th) * ro, math.sin(th) * ro, z), (arc, 0.36, 1.05), S, rot=R)  # parapeito
        if i % 4 == 0 and z > 3:
            a = Vector((math.cos(th) * (ap - 0.1), math.sin(th) * (ap - 0.1), z - 3.2))
            b = Vector((math.cos(th) * (ap + width * 0.7), math.sin(th) * (ap + width * 0.7), z - 1.2))
            k.beam(a, b, 0.7, 0.6, S)

    def z_of(theta):
        out = []
        t = (theta - theta0) % (2 * math.pi)
        while t <= span:
            out.append(z_top * t / span)
            t += 2 * math.pi
        return out

    return z_of


def balcony(k, T, z, depth=2.8, gap=None, n=24):
    """Varanda em mísulas em volta do topo, com balaustrada (gap = ângulo da chegada da escada)."""
    r = T.r_at(z - 1) + depth
    k.cyl((0, 0, z - 0.8), r, 0.8, n, S)
    k.cyl((0, 0, z - 0.05), r - 0.1, 0.1, n, "Calcamento")
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        nn = Vector((math.cos(a), math.sin(a), 0))
        k.beam(nn * (T.r_at(z - 1) - 0.2) + Z * (z - 3.4), nn * (r - 0.6) + Z * (z - 0.8), 0.7, 0.7, S)
    m = 40
    pts = [Vector((math.cos(2 * math.pi * i / m) * (r - 0.3), math.sin(2 * math.pi * i / m) * (r - 0.3), z))
           for i in range(m)]

    def open_(a):
        if gap is None:
            return False
        d = math.atan2(math.sin(a - gap), math.cos(a - gap))
        return abs(d) < 0.3

    for i in range(m):
        a = 2 * math.pi * i / m
        if open_(a):
            continue
        j = (i + 1) % m
        if not open_(2 * math.pi * j / m):
            k.beam(pts[i] + Z * 1.5, pts[j] + Z * 1.5, 0.5, 0.35, S)
            k.beam(pts[i] + Z * 0.2, pts[j] + Z * 0.2, 0.4, 0.3, S)
        k.cyl((pts[i].x, pts[i].y, z), 0.17, 1.4, 6, S, r2=0.12)
    return r


def gallery(k, z0, z1, r_core, r_col, cols=8):
    """Galeria aberta: núcleo, colunas com capitéis e arcos ogivais, entablamento por cima."""
    k.cyl((0, 0, z0), r_core, z1 - z0, 10, "Pedra")
    zs = z0 + (z1 - z0) * 0.55
    pts = []
    for i in range(cols):
        a = 2 * math.pi * (i + 0.5) / cols
        p = Vector((math.cos(a) * r_col, math.sin(a) * r_col, 0))
        pts.append(p)
        k.cyl((p.x, p.y, z0), 0.55, 0.5, 8, S)
        k.cyl((p.x, p.y, z0 + 0.5), 0.36, zs - z0 - 0.5, 8, S)
        k.box((p.x, p.y, zs), (1.0, 1.0, 0.45), S, rot=Rz(a))
    for i in range(cols):
        a, b = pts[i], pts[(i + 1) % cols]
        span = (b - a).length
        mid = (a + b) / 2 + Z * (zs + 0.45 + span * 0.55)
        k.beam(a + Z * (zs + 0.45), mid, 0.5, 0.55, S)
        k.beam(b + Z * (zs + 0.45), mid, 0.5, 0.55, S)
        k.beam(mid, (a + b) / 2 + Z * z1, 0.4, 0.4, S)
    k.cyl((0, 0, z1), r_col + 0.9, 1.0, 16, S)
    k.cyl((0, 0, z1 + 1.0), r_col + 1.2, 0.35, 16, "Bronze")


def spire(k, z, r, h, n=8):
    """Agulha de ardósia com saia, nervuras de bronze, quatro agulhas menores, lucarnas e pináculo."""
    R = Rz(math.pi / n)
    k.cyl((0, 0, z), r + 0.9, 2.6, n, "Telhado", r2=r - 0.6, rot=R)
    z2 = z + 2.4
    k.cyl((0, 0, z2), r - 0.55, h, n, "Telhado", r2=0.15, rot=R)
    tip = z2 + h
    for i in range(n):
        a = math.pi / n + 2 * math.pi * i / n
        e0 = Vector((math.cos(a) * (r + 1.0), math.sin(a) * (r + 1.0), z + 0.05))
        e1 = Vector((math.cos(a) * (r - 0.45), math.sin(a) * (r - 0.45), z2 + 0.05))
        e2 = Vector((math.cos(a) * 0.25, math.sin(a) * 0.25, tip - 0.05))
        k.beam(e0, e1, 0.3, 0.3, "Bronze")
        k.beam(e1, e2, 0.3, 0.3, "Bronze")
    k.cyl((0, 0, tip - 0.4), 0.55, 0.8, 8, "Bronze", r2=0.3)
    k.cyl((0, 0, tip + 0.3), 0.45, 0.6, 8, "Bronze", r2=0.45)
    k.cyl((0, 0, tip + 0.9), 0.4, 7.0, 8, "Bronze", r2=0.02)
    for i in range(4):  # agulhas menores nos cantos
        a = math.pi / 4 + i * math.pi / 2
        c = Vector((math.cos(a) * (r - 0.4), math.sin(a) * (r - 0.4), z + 0.2))
        k.box(c, (1.6, 1.6, 3.2), S, rot=Rz(a))
        k.cyl(c + Z * 3.2, 1.15, 6.5, 8, "Telhado", r2=0.06, rot=Rz(math.pi / 8))
        k.cyl(c + Z * 9.5, 0.18, 2.2, 6, "Bronze", r2=0.02)
    for i in range(4):  # lucarnas nas faces
        a = i * math.pi / 2
        nn = Vector((math.cos(a), math.sin(a), 0))
        uu = Vector((-math.sin(a), math.cos(a), 0))
        rad = (r - 0.55) * (1 - 2.6 / h) + 0.5
        w = Wall(nn * rad, uu, nn)
        zb = z2 + 1.6
        Rw = Matrix((uu, -nn, Z)).transposed()
        k.box(nn * (rad - 0.6) + Z * zb, (2.0, 2.4, 2.6), S, rot=Rw)
        G.lancet(k, w.shifted(0.6), 0, zb + 0.4, 0.9, 1.0, glass="Vitral", frame=0.22, depth=0.25)
        for sg in (-1, 1):
            k.box(nn * (rad - 0.5) + uu * sg * 0.6 + Z * (zb + 3.05), (1.6, 2.8, 0.22), "Telhado",
                  rot=Rw @ Matrix.Rotation(sg * 0.75, 3, "Y"), base=False)
        k.cyl(nn * (rad + 0.4) + Z * (zb + 3.5), 0.1, 1.0, 6, "Bronze", r2=0.02)
    return tip + 7.9


def porch(k, T, width=6.4, depth=2.6, h=7.0, z_r=10.4):
    """Pórtico de entrada na face 0 (−Y): pilares com runas, arco ogival, empena de pedra, porta e degraus."""
    w = T.facet(0, 1.0)
    G.gothic_door(k, w, 0.0, 0.6, 3.0, 3.0, orders=1)
    y0 = w.o.y
    yf = y0 - depth
    for sx in (-1, 1):
        k.box((sx * (width / 2 - 0.65), (y0 + yf) / 2 - 0.1, 0), (1.3, depth + 0.4, h), S)
        k.box((sx * (width / 2 - 0.65), yf - 0.05, 0), (1.6, 0.6, 1.2), S)
        pw = Wall((sx * (width / 2 - 0.65) - 0.65, yf - 0.1), (1, 0, 0), (0, -1, 0))
        rune_column(k, pw, 0.65, 1.8, 3, 0.75, seed=sx + 2, light=(sx > 0))
    fw = Wall((-width / 2, yf), (1, 0, 0), (0, -1, 0))
    arch = G.ogive(width - 2.6, 3.2)
    outer = [(a * (width - 1.0) / (width - 2.6), b + (0.7 if b > 3.2 else 0)) for (a, b) in arch]
    G._ring(k, fw, width / 2, 0.0, arch, outer, 0.5)
    k.box((0, (y0 + yf) / 2, h), (width, depth + 0.2, 0.6), S)
    import vila_parts as P
    P.attic(k, (0, (y0 + yf) / 2 - 0.1), math.pi / 2, depth + 0.2, width / 2, h + 0.6, z_r, mat=S)
    P.roof(k, (0, (y0 + yf) / 2 - 0.2), math.pi / 2, depth + 0.4, width / 2, h + 0.6, z_r, ov_x=0.5, ov_y=0.5, moss=1,
           barge=False)
    for sx in (-1, 1):
        k.beam((sx * (width / 2 + 0.3), yf - 0.35, h + 0.3), (0, yf - 0.35, z_r + 0.4), 0.6, 0.8, S)
    rune(k, Wall((-width / 2, yf - 0.1), (1, 0, 0), (0, -1, 0)), width / 2, h + 1.0, 1.0, 5)
    G.pinnacle(k, 0, yf - 0.35, z_r + 0.3, 0.5, 1.6)
    P.steps(k, Wall((-width / 2, yf), (1, 0, 0), (0, -1, 0)), width / 2, width - 1.0, n=2, rise=0.3, tread=1.2)
