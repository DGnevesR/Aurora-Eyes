"""vila_guilda — peças da guilda: porta e janelas em arco redondo, brasão com asas, cabeças de dragão
de madeira nas cumeeiras, quadro de missões, chafariz de parede, torre do sino com campanário de madeira e
flâmula, corrimão. Mesmo jeito de vila_parts (Kit k, Wall w)."""
import math

from mathutils import Matrix, Vector

import vila_gotico as G
import vila_saber as V
from vila_parts import Wall, Rx, Ry, Rz, Z


def round_arch(width, h, n=8):
    """Contorno de arco pleno em (s, z): base no meio = (0, 0), anti-horário."""
    r = width / 2
    return [(-r, 0.0), (r, 0.0)] + [(r * math.cos(math.pi * i / n), h + r * math.sin(math.pi * i / n)) for i in range(n + 1)]


def _grow(pts, width, h, f, top_extra=None):
    """Contorno do arco pleno aumentado f para fora (mesmo número de pontos)."""
    r = width / 2
    out = [(-(r + f), 0.0), (r + f, 0.0)]
    n = len(pts) - 3
    for i in range(n + 1):
        t = math.pi * i / n
        out.append(((r + f) * math.cos(t), h + (r + (top_extra or f)) * math.sin(t)))
    return out


def arched_door(k, w, s, z0, width=4.0, h=4.6, frame=0.7):
    """Porta de tábuas em arco pleno com aduelas de cantaria, ferragens e argola."""
    pts = round_arch(width, h)
    top = h + width / 2
    k.face("Tabuas", [w.p(s + a, z0 + b, 0.1) for (a, b) in pts], None)
    G._ring(k, w, s, z0, pts, _grow(pts, width, h, frame), 0.55, mat="Cantaria")
    G._ring(k, w, s, z0, _grow(pts, width, h, frame), _grow(pts, width, h, frame + 0.35), 0.3, mat="Pedra")
    w.box(k, s, z0, (0.14, 0.16, top - 0.1), "Madeira", out=0.16)
    for z in (z0 + 1.0, z0 + h - 0.4):
        for sx in (-1, 1):
            w.box(k, s + sx * width * 0.24, z, (width * 0.4, 0.12, 0.28), "Ferro", out=0.2)
    for sx in (-1, 1):
        k.cyl(w.p(s + sx * 0.45, z0 + h * 0.5, 0.25), 0.32, 0.1, 8, "Ferro", rot=w.R @ Rx(math.pi / 2))
    w.box(k, s, z0 - 0.3, (width + 2 * frame + 0.4, 1.2, 0.3), "Cantaria", out=0.6)


def arch_window(k, w, s, zb, ww=1.6, hh=1.8, frame=0.35, depth=0.35, flowers=False):
    """Janela em arco pleno com vidro de chumbo e moldura de cantaria."""
    pts = round_arch(ww, hh)
    top = hh + ww / 2
    k.face("Janela", [w.p(s + a, zb + b, 0.04) for (a, b) in pts], [((a + ww / 2) / ww, b / top) for (a, b) in pts])
    G._ring(k, w, s, zb, pts, _grow(pts, ww, hh, frame), depth, mat="Cantaria")
    w.box(k, s, zb - 0.3, (ww + 2 * frame + 0.3, depth + 0.3, 0.3), "Cantaria", out=(depth + 0.3) / 2)
    if flowers:
        w.box(k, s, zb - 1.1, (ww + 0.8, 0.9, 0.7), "Tabuas", out=0.6)
        k.blob(w.p(s, zb - 0.45, 0.6), ww / 2 + 0.3, 0.5, 0.6, "Flores", n=8)


def crest(k, w, s, z, W=3.4, H=4.0):
    """Brasão: escudo pintado com moldura, asas de madeira entalhada e coroa (z = base da ponta)."""
    m = 12
    pts = []
    for i in range(m + 1):  # ponta → direita pela curva
        u = 0.5 + 0.5 * i / m
        pts.append((u, 0.45 * ((u - 0.5) / 0.5) ** 1.6))
    pts += [(1.0, 1.0), (0.0, 1.0)]
    for i in range(m, 0, -1):
        u = 0.5 - 0.5 * i / m
        pts.append((u, 0.45 * ((0.5 - u) / 0.5) ** 1.6))
    loc = [((u - 0.5) * W, v * H) for (u, v) in pts]
    k.face("Brasao", [w.p(s + a, z + b, 0.45) for (a, b) in loc], pts)
    cy = H * 0.55
    outer = [(a * 1.14, cy + (b - cy) * 1.1) for (a, b) in loc]
    G._ring(k, w, s, z, loc, outer, 0.6, mat="Madeira")
    w.box(k, s, z + H * 0.2, (W * 0.5, 0.3, H * 0.6), "Madeira", out=0.15)  # apoio atrás
    for sx in (-1, 1):  # asas: penas em leque
        for i in range(6):
            ang = math.radians(15 + i * 13)
            L = 2.6 - i * 0.25
            a = w.p(s + sx * W * 0.5, z + H * (0.75 - i * 0.07), 0.35)
            b = a + (w.u * sx * math.cos(ang) + Z * math.sin(ang)) * L
            k.beam(a, b, 0.5, 0.22, "Madeira", up=w.n)
    for i in range(3):  # coroa
        w.box(k, s - 0.6 + i * 0.6, z + H * 1.1 + 0.2, (0.3, 0.3, 0.6 + 0.3 * (i == 1)), "Bronze", out=0.5)
    w.box(k, s, z + H * 1.1 - 0.1, (2.0, 0.5, 0.35), "Bronze", out=0.5)


def dragon(k, p, d, s=1.0):
    """Cabeça de dragão de madeira na ponta da cumeeira (p = ponta, d = direção para fora)."""
    p, d = Vector(p), Vector((d[0], d[1], 0)).normalized()
    R = Rz(math.atan2(d.y, d.x))
    neck = p + d * 1.0 * s + Z * 1.1 * s
    k.beam(p, neck, 0.55 * s, 0.55 * s, "Madeira")
    head = neck + d * 0.5 * s + Z * 0.1 * s
    k.box(head, (1.5 * s, 0.7 * s, 0.6 * s), "Madeira", rot=R @ Ry(-0.15), base=False)
    k.box(head + d * 0.25 * s - Z * 0.45 * s, (1.1 * s, 0.55 * s, 0.25 * s), "Madeira", rot=R @ Ry(0.3), base=False)
    side = R @ Vector((0, 1, 0))
    for sg in (-1, 1):
        a = neck + side * sg * 0.25 * s + Z * 0.3 * s
        k.beam(a, a - d * 0.9 * s + Z * 0.7 * s + side * sg * 0.2 * s, 0.16 * s, 0.16 * s, "Madeira")
    for i in range(3):  # crista
        k.box(p + d * (0.3 + 0.3 * i) * s + Z * (0.7 + 0.35 * i) * s - d * 0.2 * s, (0.3 * s, 0.12 * s, 0.4 * s),
              "Madeira", rot=R)


def quest_board(k, w, s, z, width=5.0, height=3.4):
    """Quadro de missões na parede: tábuas, moldura, cartazes, telhadinho e lanterna."""
    w.box(k, s, z, (width, 0.3, height), "Tabuas", out=0.2)
    for zz in (z - 0.2, z + height):
        w.box(k, s, zz, (width + 0.5, 0.45, 0.3), "Madeira", out=0.3)
    for sx in (-1, 1):
        w.box(k, s + sx * (width / 2 + 0.1), z - 0.2, (0.35, 0.45, height + 0.5), "Madeira", out=0.3)
    r = k.rnd
    for i in range(9):
        cx = s - width / 2 + 0.6 + (i % 5) * (width - 1.2) / 4 + r.uniform(-0.2, 0.2)
        cz = z + 0.35 + (i // 5) * 1.5 + r.uniform(-0.1, 0.3)
        w.box(k, cx, cz, (0.8, 0.06, 1.0), "Reboco", out=0.4, rot=Ry(r.uniform(-0.15, 0.15)))
        w.box(k, cx, cz + 0.85, (0.12, 0.08, 0.12), "Ferro", out=0.45)
    k.box(w.p(s, z + height + 0.75, 0.8), (width + 1.2, 1.9, 0.25), "Telhado", rot=w.R @ Rx(-0.55), base=False)


def wall_fountain(k, w, s):
    """Chafariz de parede: placa de cantaria, carranca de bronze, bica, fio d'água e bacia de pedra."""
    w.box(k, s, 0, (3.0, 0.6, 4.2), "Cantaria", out=0.3)
    w.box(k, s, 4.2, (3.4, 0.8, 0.4), "Cantaria", out=0.4)
    c = w.p(s, 0, 0.6)
    k.cyl(c, 1.8, 1.3, 12, "Pedra")
    k.cyl(c + Z * 1.3, 1.95, 0.25, 12, "Cantaria")
    k.cyl(c + Z * 1.1, 1.5, 0.2, 12, "Agua")
    w.box(k, s, 2.8, (0.8, 0.5, 0.8), "Bronze", out=0.85)
    k.beam(w.p(s, 3.0, 1.0), w.p(s, 3.0, 1.6), 0.18, 0.18, "Bronze")
    w.box(k, s, 1.3, (0.16, 0.16, 1.65), "Agua", out=1.65)


def pennant(k, top, u, L=4.5, H=1.4, n=None):
    """Flâmula de rabo de andorinha presa no mastro em top, estendida na direção u (duas faces)."""
    top, u = Vector(top), Vector(u).normalized()
    nrm = u.cross(Z).normalized()

    def P(x, y, o):  # x ao longo, y vertical (0 = meio)
        wave = 0.25 * math.sin(x / L * math.pi * 1.5)
        return top + u * x + Z * (y - H / 2 - 0.1) + nrm * (o + wave)

    def uv(x, y):
        return (0.5 + 0.5 * x / L, (y + H / 2) / H)

    pieces = [[(0, -H / 2), (L * 0.75, -H * 0.4), (L * 0.75, H * 0.4), (0, H / 2)],
              [(L * 0.75, 0), (L * 0.75, -H * 0.4), (L, -H * 0.42)], [(L * 0.75, H * 0.4), (L * 0.75, 0), (L, H * 0.42)]]
    segs = 3
    for poly in pieces:
        if len(poly) == 4:  # divide o retângulo em faixas para a ondulação
            for i in range(segs):
                x0, x1 = L * 0.75 * i / segs, L * 0.75 * (i + 1) / segs
                ya0, ya1 = -H / 2 + 0.1 * H * i / segs, -H / 2 + 0.1 * H * (i + 1) / segs
                q = [(x0, ya0), (x1, ya1), (x1, -ya1), (x0, -ya0)]
                for (o, flip) in ((0.03, False), (-0.03, True)):
                    pts = [P(a, b, o) for (a, b) in q]
                    uvs = [uv(a, b) for (a, b) in q]
                    if flip:
                        pts, uvs = pts[::-1], uvs[::-1]
                    k.face("Guilda", pts, uvs)
        else:
            for (o, flip) in ((0.03, False), (-0.03, True)):
                pts = [P(a, b, o) for (a, b) in poly]
                uvs = [uv(a, b) for (a, b) in poly]
                if flip:
                    pts, uvs = pts[::-1], uvs[::-1]
                k.face("Guilda", pts, uvs)


def bell_tower(k, cx, cy, r, z_stone, z_top, cone_h, windows=(), door_a=None, n=16):
    """Torre redonda de pedra com cornija em mísulas, campanário aberto de madeira com sino, telhado
    octogonal de ardósia e mastro com flâmula."""
    k.cyl((cx, cy, 0), r + 0.4, 1.2, n, "Pedra")
    k.cyl((cx, cy, 0), r, z_stone, n, "Pedra")
    for z in (z_stone * 0.4,):
        k.cyl((cx, cy, z), r + 0.2, 0.45, n, "Cantaria")

    def wall_at(a, rad):
        nn = Vector((math.cos(a), math.sin(a), 0))
        uu = Vector((-math.sin(a), math.cos(a), 0))
        return Wall((cx + nn.x * rad, cy + nn.y * rad), uu, nn)

    for (a, zb, hh) in windows:
        arch_window(k, wall_at(a, r - 0.1), 0, zb, 1.3, hh, frame=0.3, depth=0.3)
    if door_a is not None:
        arched_door(k, wall_at(door_a, r - 0.15), 0, 0.0, 2.8, 3.6, 0.5)
    # cornija em mísulas
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        k.box((cx + math.cos(a) * (r + 0.25), cy + math.sin(a) * (r + 0.25), z_stone - 1.4), (0.6, 0.7, 1.1), "Cantaria",
              rot=Rz(a))
    k.cyl((cx, cy, z_stone - 0.3), r + 0.8, 0.7, n, "Cantaria")
    # campanário de madeira
    zb = z_stone + 0.4
    k.cyl((cx, cy, zb - 0.1), r + 0.6, 0.35, n, "Tabuas")
    m = 8
    rp = r + 0.2
    posts = []
    for i in range(m):
        a = 2 * math.pi * i / m + math.pi / 8
        posts.append(Vector((cx + math.cos(a) * rp, cy + math.sin(a) * rp, 0)))
        k.box((posts[-1].x, posts[-1].y, zb), (0.55, 0.55, z_top - zb), "Madeira", rot=Rz(a))
    for i in range(m):  # arcos entre os postes (mãos-francesas) + parapeito
        a, b = posts[i], posts[(i + 1) % m]
        mid = (a + b) / 2
        k.beam(a + Z * (z_top - 1.7), mid + Z * (z_top - 0.45), 0.3, 0.4, "Madeira")
        k.beam(b + Z * (z_top - 1.7), mid + Z * (z_top - 0.45), 0.3, 0.4, "Madeira")
        k.beam(a + Z * (zb + 1.1), b + Z * (zb + 1.1), 0.28, 0.28, "Madeira")
        for t in (0.25, 0.5, 0.75):
            q = a + (b - a) * t
            k.box((q.x, q.y, zb + 0.2), (0.16, 0.16, 0.9), "Madeira")
    V.ring(k, (cx, cy, z_top - 0.2), (1, 0, 0), (0, 1, 0), rp, 0.45, "Madeira", m=m)
    k.box((cx, cy, z_top - 1.3), (2 * rp - 0.4, 0.5, 0.5), "Madeira")
    G.bell(k, cx, cy, z_top - 1.3, 1.0)
    # telhado
    k.cyl((cx, cy, z_top), r + 1.0, 0.4, m, "Madeira", rot=Rz(math.pi / 8))
    k.cyl((cx, cy, z_top + 0.3), r + 0.9, cone_h, m, "Telhado", r2=0.12, rot=Rz(math.pi / 8))
    tip = z_top + 0.3 + cone_h
    k.cyl((cx, cy, tip - 0.4), 0.3, 0.7, 6, "Bronze", r2=0.12)
    k.cyl((cx, cy, tip), 0.12, 6.5, 6, "Ferro")
    k.cyl((cx, cy, tip + 6.4), 0.28, 0.4, 6, "Bronze", r2=0.0)
    pennant(k, (cx, cy, tip + 6.2), (1, -0.25, 0), 4.6, 1.5)


def railing(k, a, b, h=1.6):
    """Corrimão de madeira de a até b (pontos no chão/degrau), com balaústres."""
    a, b = Vector(a), Vector(b)
    k.beam(a + Z * h, b + Z * h, 0.3, 0.3, "Madeira")
    steps = max(2, int((b - a).length / 1.0))
    for i in range(steps + 1):
        q = a + (b - a) * (i / steps)
        k.box((q.x, q.y, q.z), (0.22, 0.22, h), "Madeira")
