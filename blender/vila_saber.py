"""vila_saber — peças da biblioteca (e de outras construções de estudo/magia): torre redonda com galeria e
cúpula de cobre, esfera armilar, estátua de leitor, livro aberto de pedra, estandartes, postes de
lampião e chão calçado poligonal. Mesmo jeito de vila_parts (Kit k, Wall w)."""
import math

from mathutils import Matrix, Vector

import vila_gotico as G
from vila_parts import Wall, Rx, Ry, Rz, Z


def ring(k, c, a, b, r, t, mat, m=16):
    """Anel no plano (a, b) em volta de c, feito de m vigas de seção t."""
    c, a, b = Vector(c), Vector(a), Vector(b)
    pts = [c + (a * math.cos(2 * math.pi * i / m) + b * math.sin(2 * math.pi * i / m)) * r for i in range(m)]
    nrm = a.cross(b)
    for i in range(m):
        k.beam(pts[i], pts[(i + 1) % m], t, t, mat, up=nrm)


def armillary(k, x, y, z, r=1.5):
    """Esfera armilar de bronze num pé, com eixo inclinado."""
    k.cyl((x, y, z), 0.5, 0.5, 8, "Bronze", r2=0.3)
    k.cyl((x, y, z + 0.5), 0.14, 0.6, 6, "Bronze")
    c = Vector((x, y, z + 1.1 + r))
    tilt = Ry(0.4)
    ring(k, c, tilt @ Vector((1, 0, 0)), tilt @ Vector((0, 1, 0)), r * 0.98, 0.14, "Bronze")
    ring(k, c, Vector((1, 0, 0)), Vector((0, 0, 1)), r, 0.16, "Bronze")
    ring(k, c, Vector((0, 1, 0)), Vector((0, 0, 1)), r, 0.16, "Bronze")
    ax = tilt @ Vector((0, 0, 1))
    k.beam(c - ax * (r + 0.5), c + ax * (r + 0.5), 0.1, 0.1, "Ferro")
    k.cyl(c - Z * 0.35, 0.35, 0.7, 8, "Bronze")


def dome(k, cx, cy, z, r, n=16, bands=6):
    """Cúpula de cobre (meia esfera em faixas) com nervuras de bronze e lanterninha."""
    for i in range(bands):
        p0, p1 = math.pi / 2 * i / bands, math.pi / 2 * (i + 1) / bands
        r0, r1 = r * math.cos(p0), max(0.25, r * math.cos(p1))
        z0, z1 = z + r * math.sin(p0) * 1.1, z + r * math.sin(p1) * 1.1
        k.cyl((cx, cy, z0), r0, z1 - z0, n, "Cobre", r2=r1)
    for j in range(8):  # nervuras
        a = 2 * math.pi * j / 8
        prev = None
        for i in range(bands + 1):
            p = math.pi / 2 * i / bands
            q = Vector((cx + math.cos(a) * (r * math.cos(p) + 0.08), cy + math.sin(a) * (r * math.cos(p) + 0.08),
                        z + r * math.sin(p) * 1.1))
            if prev is not None:
                k.beam(prev, q, 0.22, 0.22, "Bronze")
            prev = q
    k.cyl((cx, cy, z - 0.3), r + 0.35, 0.5, n, "Cantaria")
    return z + r * 1.1


def round_tower(k, cx, cy, r, z_stone, z_bal, z_drum, windows=(), n=16, base="Pedra", body="Reboco"):
    """Torre redonda: base de pedra, corpo de reboco, galeria de madeira em mãos-francesas, tambor com
    janelas em arco, cúpula de cobre e esfera armilar no topo."""
    k.cyl((cx, cy, 0), r + 0.4, z_stone, n, base)
    k.cyl((cx, cy, z_stone - 0.3), r + 0.6, 0.6, n, "Cantaria")
    k.cyl((cx, cy, z_stone), r, z_drum - z_stone, n, body)

    def wall_at(a, rad):
        nn = Vector((math.cos(a), math.sin(a), 0))
        uu = Vector((-math.sin(a), math.cos(a), 0))
        return Wall((cx + nn.x * rad, cy + nn.y * rad), uu, nn)

    for (a, zb, hh) in windows:
        G.lancet(k, wall_at(a, r - 0.1), 0, zb, 1.2, hh, glass="Janela", frame=0.3, depth=0.35)
    # galeria
    rb = r + 1.7
    k.cyl((cx, cy, z_bal - 0.5), rb, 0.5, n, "Tabuas")
    for i in range(n // 2):
        a = 2 * math.pi * (i + 0.5) / (n // 2)
        nn = Vector((math.cos(a), math.sin(a), 0))
        k.beam((cx + nn.x * (r - 0.1), cy + nn.y * (r - 0.1), z_bal - 2.6),
               (cx + nn.x * (rb - 0.4), cy + nn.y * (rb - 0.4), z_bal - 0.5), 0.4, 0.4, "Madeira")
    m = 24
    for i in range(m):
        a = 2 * math.pi * i / m
        k.box((cx + math.cos(a) * (rb - 0.2), cy + math.sin(a) * (rb - 0.2), z_bal), (0.22, 0.22, 1.5), "Madeira",
              rot=Rz(a))
    ring(k, (cx, cy, z_bal + 1.55), (1, 0, 0), (0, 1, 0), rb - 0.2, 0.3, "Madeira", m=n)
    ring(k, (cx, cy, z_bal + 0.3), (1, 0, 0), (0, 1, 0), rb - 0.2, 0.2, "Madeira", m=n)
    # tambor: janelas em arco + pilastras
    for i in range(8):
        a = 2 * math.pi * i / 8
        G.lancet(k, wall_at(a, r - 0.05), 0, z_bal + 0.6, 1.3, z_drum - z_bal - 3.0, glass="Janela", frame=0.25,
                 depth=0.3)
        a2 = a + math.pi / 8
        k.box((cx + math.cos(a2) * r, cy + math.sin(a2) * r, z_bal), (0.6, 0.6, z_drum - z_bal), "Cantaria",
              rot=Rz(a2))
    k.cyl((cx, cy, z_drum - 0.6), r + 0.5, 0.6, n, "Cantaria")
    top = dome(k, cx, cy, z_drum + 0.2, r + 0.1, n)
    armillary(k, cx, cy, top - 0.1, 1.5)


def statue(k, x, y, yaw=0.0):
    """Estátua de pedra de um leitor de manto, sobre pedestal, com livro nas mãos."""
    R = Rz(yaw)
    k.box((x, y, 0), (2.6, 2.6, 0.5), "Cantaria", rot=R)
    k.box((x, y, 0.5), (2.0, 2.0, 2.0), "Cantaria", rot=R)
    k.box((x, y, 2.5), (2.4, 2.4, 0.35), "Cantaria", rot=R)
    k.cyl((x, y, 2.85), 0.9, 2.6, 8, "Pedra", r2=0.55, rot=R)
    k.cyl((x, y, 5.45), 0.65, 0.5, 8, "Pedra", r2=0.45, rot=R)
    k.cyl((x, y, 5.9), 0.42, 0.85, 8, "Pedra", r2=0.3, rot=R)
    k.cyl((x, y, 5.85), 0.5, 1.1, 8, "Pedra", r2=0.12, rot=R)  # capuz
    f = R @ Vector((0, -1, 0))
    k.box(Vector((x, y, 4.3)) + f * 0.8, (1.1, 0.25, 0.8), "Tabuas", rot=R @ Rx(0.5), base=False)
    for sx in (-1, 1):
        s = R @ Vector((sx * 0.55, 0, 0))
        k.beam(Vector((x, y, 5.2)) + s, Vector((x, y, 4.35)) + f * 0.7 + s * 0.8, 0.35, 0.35, "Pedra")


def open_book(k, w, s, z, width=3.2):
    """Livro aberto de pedra sobre mísula, inclinado para fora da parede."""
    w.box(k, s, z - 0.6, (width * 0.6, 0.9, 0.6), "Cantaria", out=0.45)
    w.box(k, s, z, (width + 0.5, 1.3, 0.35), "Cantaria", out=0.65)
    for sx in (-1, 1):
        c = w.p(s + sx * width / 4, z + 0.75, 0.7)
        k.box(c, (width / 2, 0.22, 1.5), "Reboco", rot=w.R @ Rx(-0.55) @ Ry(sx * 0.18), base=False)
        k.box(c - w.n * 0.12, (width / 2 + 0.15, 0.12, 1.6), "Madeira", rot=w.R @ Rx(-0.55) @ Ry(sx * 0.18),
              base=False)


def _banner_face(k, pts, half, both=False, mat="Estandarte"):
    u0 = 0.0 if half == 0 else 0.5
    uv = [(u0, 0.2), (u0 + 0.5, 0.2), (u0 + 0.5, 1.0), (u0, 1.0), (u0 + 0.25, 0.0)]
    order = [pts[0], pts[1], pts[2], pts[3]]
    k.face(mat, [pts[4], pts[1], pts[2], pts[3], pts[0]], [uv[4], uv[1], uv[2], uv[3], uv[0]])
    if both:
        k.face(mat, [pts[0], pts[3], pts[2], pts[1], pts[4]], [uv[0], uv[3], uv[2], uv[1], uv[4]])
    return order


def wall_banner(k, w, s, z_top, length=5.0, width=1.7, half=0, mat="Estandarte"):
    """Estandarte pendurado na parede numa vara de ferro; ponta em V embaixo."""
    o = 0.18
    zb = z_top - length
    pts = [w.p(s - width / 2, zb + 0.9, o), w.p(s + width / 2, zb + 0.9, o), w.p(s + width / 2, z_top, o),
           w.p(s - width / 2, z_top, o), w.p(s, zb, o)]
    _banner_face(k, pts, half, mat=mat)
    w.box(k, s, z_top - 0.05, (width + 0.6, 0.18, 0.18), "Ferro", out=0.25)
    for sx in (-1, 1):
        w.box(k, s + sx * (width / 2 + 0.3), z_top - 0.2, (0.3, 0.3, 0.3), "Bronze", out=0.25)


def banner_pole(k, x, y, yaw=0.0, h=8.0, half=0, mat="Estandarte"):
    """Mastro com estandarte (duas faces), base de pedra e ponta dourada."""
    R = Rz(yaw)
    k.box((x, y, 0), (1.3, 1.3, 0.6), "Cantaria", rot=R)
    k.cyl((x, y, 0.6), 0.16, h, 6, "Ferro")
    k.cyl((x, y, h + 0.6), 0.3, 0.6, 6, "Bronze", r2=0.0)
    u = R @ Vector((1, 0, 0))
    top = Vector((x, y, h - 0.2))
    k.beam(top - u * 1.1, top + u * 1.1, 0.14, 0.14, "Ferro")
    w = Wall(top - u * 0.0 - Z * (h - 0.2), u, R @ Vector((0, -1, 0)))
    zt = h - 0.3
    for (o, flip) in ((0.18, False), (0.26, True)):  # frente e verso separados (sem briga de faces)
        pts = [w.p(-0.9, zt - 4.6, -o), w.p(0.9, zt - 4.6, -o), w.p(0.9, zt, -o), w.p(-0.9, zt, -o), w.p(0, zt - 5.5, -o)]
        if flip:
            pts = [pts[1], pts[0], pts[3], pts[2], pts[4]]
        _banner_face(k, pts, half, mat=mat)


def lamp_post(k, x, y, h=6.5, name="Luz"):
    """Poste de ferro com lanterna de vidro iluminada."""
    k.cyl((x, y, 0), 0.5, 0.5, 8, "Ferro", r2=0.35)
    k.cyl((x, y, 0.5), 0.15, h - 0.5, 6, "Ferro")
    k.cyl((x, y, h - 0.3), 0.35, 0.3, 6, "Ferro")
    k.box((x, y, h), (0.75, 0.75, 1.0), "Luz")
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box((x + sx * 0.38, y + sy * 0.38, h), (0.1, 0.1, 1.0), "Ferro")
    k.cyl((x, y, h + 1.0), 0.6, 0.5, 4, "Ferro", r2=0.05, rot=Rz(math.pi / 4))
    k.marker(name, (x, y, h + 0.5))


def paved_ground(k, poly, curb=0.9):
    """Plataforma calçada: polígono (sentido qualquer) com laterais de pedra e meio-fio nas bordas."""
    pts = [Vector((p[0], p[1], -6.0)) for p in poly]
    k.extrude(pts, (0, 0, 6.0), "Pedra", cap_mat="Calcamento")
    area = sum(pts[i].x * pts[(i + 1) % len(pts)].y - pts[(i + 1) % len(pts)].x * pts[i].y for i in range(len(pts)))
    sgn = 1 if area > 0 else -1
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        d = (b - a)
        L = d.length
        t = d.normalized()
        nrm = Vector((t.y, -t.x, 0)) * sgn  # para fora
        c = (a + b) / 2 - nrm * (curb / 2)
        k.box((c.x, c.y, -0.2), (L + curb * 0.0, curb, 0.45), "Cantaria", rot=Rz(math.atan2(t.y, t.x)))
