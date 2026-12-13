"""vila_gotico — peças de pedra lavrada da igreja: janelas e portas em ogiva, rosácea, contrafortes,
pináculos, cruzes, torre do sino (relógio, campanário, sino, agulha), abside poligonal e cruzeiro.
Mesmo jeito de vila_parts: Kit k, Wall w (s ao longo, z altura, out para fora)."""
import math

from mathutils import Matrix, Vector

from vila_parts import Wall, Rx, Rz, Z

STONE = "Cantaria"


def ogive(width, h, n=5):
    """Contorno de ogiva (arco quebrado equilátero) em (s, z), base no meio = (0, 0), anti-horário."""
    w = width
    pts = [(-w / 2, 0.0), (w / 2, 0.0)]
    for i in range(n + 1):
        t = math.pi / 3 * i / n
        pts.append((-w / 2 + w * math.cos(t), h + w * math.sin(t)))
    for i in range(1, n + 1):
        t = 2 * math.pi / 3 + math.pi / 3 * i / n
        pts.append((w / 2 + w * math.cos(t), h + w * math.sin(t)))
    return pts


def _ring(k, w, s, zb, inner, outer, depth, mat=STONE, out0=0.0):
    """Moldura entre dois contornos com o mesmo número de pontos, saliente `depth`."""
    m = len(inner)
    for i in range(m):
        j = (i + 1) % m
        quad = [w.p(s + inner[i][0], zb + inner[i][1], out0), w.p(s + outer[i][0], zb + outer[i][1], out0),
                w.p(s + outer[j][0], zb + outer[j][1], out0), w.p(s + inner[j][0], zb + inner[j][1], out0)]
        k.extrude(quad, w.n * depth, mat)


def lancet(k, w, s, zb, width=2.0, h=3.4, glass="Vitral", frame=0.4, depth=0.45, mullion=False):
    """Janela ogival com vitral recuado e moldura de pedra (com peitoril)."""
    pts = ogive(width, h)
    top = h + width * math.sin(math.pi / 3)
    k.face(glass, [w.p(s + a, zb + b, 0.04) for (a, b) in pts], [((a + width / 2) / width, b / top) for (a, b) in pts])
    outer = [(a * (width + 2 * frame) / width, b * 1.0 - (frame if b < 0.01 else 0) + (frame * 0.75 if b > h else 0))
             for (a, b) in pts]
    _ring(k, w, s, zb, pts, outer, depth)
    w.box(k, s, zb - frame - 0.25, (width + 2 * frame + 0.4, depth + 0.3, 0.35), STONE, out=(depth + 0.3) / 2)
    if mullion:
        w.box(k, s, zb, (0.22, 0.3, h + width * 0.5), STONE, out=0.15)


def gothic_door(k, w, s, z0, width=4.0, h=4.4, orders=2):
    """Portal ogival: porta de tábuas com ferragens e arquivoltas em degraus."""
    pts = ogive(width, h)
    k.face("Tabuas", [w.p(s + a, z0 + b, 0.08) for (a, b) in pts])
    prev = pts
    for o in range(orders):
        f = 0.55
        scale = (width + 2 * f * (o + 1)) / width
        outer = [(a * scale, b + (f * 0.9 * (o + 1) if b > h else 0)) for (a, b) in pts]
        _ring(k, w, s, z0, prev, outer, 0.5 + 0.45 * o)
        prev = outer
    for z in (z0 + 1.0, z0 + h - 0.6):
        for sx in (-1, 1):
            w.box(k, s + sx * width * 0.25, z, (width * 0.42, 0.12, 0.3), "Ferro", out=0.18)
    k.cyl(w.p(s + width * 0.15, z0 + h * 0.5, 0.22), 0.3, 0.1, 8, "Ferro", rot=w.R @ Rx(math.pi / 2))
    k.cyl(w.p(s - width * 0.15, z0 + h * 0.5, 0.22), 0.3, 0.1, 8, "Ferro", rot=w.R @ Rx(math.pi / 2))
    w.box(k, s, z0, (0.12, 0.14, h + width * 0.8), "Madeira", out=0.12)


def rose(k, w, s, zc, r=2.6, frame=0.55, n=24):
    """Rosácea redonda com moldura de pedra saliente."""
    ring = [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    k.face("Rosacea", [w.p(s + a, zc + b, 0.04) for (a, b) in ring],
           [(0.5 + 0.5 * a / r, 0.5 + 0.5 * b / r) for (a, b) in ring])
    outer = [(a * (r + frame) / r, b * (r + frame) / r) for (a, b) in ring]
    _ring(k, w, s, zc, ring, outer, 0.55)
    outer2 = [(a * (r + frame + 0.4) / r, b * (r + frame + 0.4) / r) for (a, b) in ring]
    _ring(k, w, s, zc, outer, outer2, 0.3)


def buttress(k, w, s, z_top, width=1.3, depth=1.8):
    """Contraforte de dois degraus com topos inclinados."""
    z1 = z_top * 0.55
    w.box(k, s, 0, (width, depth, z1), STONE, out=depth / 2)
    w.box(k, s, z1, (width * 0.9, depth * 0.6, z_top - z1), STONE, out=depth * 0.3)
    for (zz, d) in ((z1, depth), (z_top, depth * 0.6)):
        k.box(w.p(s, zz - 0.05, d / 2), (width + 0.1, d * 1.12, 0.45), STONE, rot=w.R @ Rx(0.55), base=False)
    w.box(k, s, 0, (width + 0.3, depth + 0.3, 0.8), STONE, out=(depth + 0.3) / 2)


def pinnacle(k, x, y, z, s=0.9, h=2.6):
    k.box((x, y, z), (s, s, 0.9), STONE)
    k.cyl((x, y, z + 0.9), s * 0.62, h, 4, "Telhado", r2=0.04, rot=Rz(math.pi / 4))


def cross(k, x, y, z, h=2.6, mat="Ferro", yaw=0.0, t=0.22):
    R = Rz(yaw)
    k.box((x, y, z), (t, t, h), mat, rot=R)
    k.box((x, y, z + h * 0.62), (h * 0.62, t, t), mat, rot=R)
    for sx in (-1, 1):  # pontas trevadas
        o = R @ Vector((sx * h * 0.31, 0, 0))
        k.box((x + o.x, y + o.y, z + h * 0.62 - 0.08), (t * 1.6, t * 1.2, t * 1.6), mat, rot=R)
    k.box((x, y, z + h - 0.1), (t * 1.6, t * 1.2, t * 1.6), mat, rot=R)


def clock(k, w, s, z, r=1.3):
    n = 20
    ring = [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    k.face("Relogio", [w.p(s + a, z + b, 0.12) for (a, b) in ring], [(0.5 + 0.5 * a / r, 0.5 + 0.5 * b / r) for (a, b) in ring])
    outer = [(a * (r + 0.35) / r, b * (r + 0.35) / r) for (a, b) in ring]
    _ring(k, w, s, z, ring, outer, 0.3)


def bell(k, x, y, z_top, s=1.0):
    """Sino de bronze pendurado numa viga (z_top = topo do sino)."""
    k.cyl((x, y, z_top - 1.7 * s), 0.95 * s, 0.25 * s, 12, "Bronze", r2=0.9 * s)
    k.cyl((x, y, z_top - 1.45 * s), 0.9 * s, 1.05 * s, 12, "Bronze", r2=0.55 * s)
    k.cyl((x, y, z_top - 0.4 * s), 0.55 * s, 0.4 * s, 12, "Bronze", r2=0.2 * s)
    k.cyl((x, y, z_top - 1.9 * s), 0.18 * s, 0.6 * s, 6, "Ferro")


def bell_tower(k, x0, y0, size, z_shaft, z_belfry, spire_h, front_n=(0, -1), clocks=((0, -1), (-1, 0)), slits=()):
    """Torre quadrada: fuste de cantaria com cornijas, relógios, campanário com quatro ogivas abertas e
    sino, pináculos nos cantos e agulha octogonal com cruz. (x0, y0) = canto de menor x/y."""
    cx, cy = x0 + size / 2, y0 + size / 2
    k.box((cx, cy, 0), (size + 0.6, size + 0.6, 1.2), STONE)
    k.box((cx, cy, 0), (size, size, z_shaft), STONE)
    for z in (z_shaft * 0.5, z_shaft - 0.5):
        k.box((cx, cy, z), (size + 0.4, size + 0.4, 0.5), STONE)
    faces = {
        (0, -1): Wall((x0, y0), (1, 0, 0), (0, -1, 0)),
        (1, 0): Wall((x0 + size, y0), (0, 1, 0), (1, 0, 0)),
        (0, 1): Wall((x0 + size, y0 + size), (-1, 0, 0), (0, 1, 0)),
        (-1, 0): Wall((x0, y0 + size), (0, -1, 0), (-1, 0, 0)),
    }
    for key in clocks:
        clock(k, faces[key], size / 2, z_shaft - 3.0)
    for (key, z) in slits:
        lancet(k, faces[key], size / 2, z, 0.9, 1.4, glass="Janela", frame=0.3, depth=0.3)
    # campanário: pilares nos cantos + ogivas, sobre um piso
    zb, zt = z_shaft, z_belfry
    pier = 1.3
    ow = size - 2 * pier
    h_open = (zt - zb) - ow * math.sin(math.pi / 3) - 1.0
    for key, w in faces.items():
        if key[1] != 0:  # um pilar por canto (frente e fundo cobrem os 4); pilares repetidos sobrepõem faces
            for s in (pier / 2, size - pier / 2):
                w.box(k, s, zb, (pier, pier, zt - zb), STONE, out=-pier / 2)
        arc = ogive(ow, h_open)
        top = arc[2:]
        for i in range(len(top) - 1):
            (a0, b0), (a1, b1) = top[i], top[i + 1]
            quad = [w.p(size / 2 + a0, zb + 0.6 + b0), w.p(size / 2 + a1, zb + 0.6 + b1), w.p(size / 2 + a1, zt),
                    w.p(size / 2 + a0, zt)]
            k.extrude(quad, -w.n * 0.9, STONE)
        sl = size if key[1] != 0 else size - 1.8  # sem sobrepor as soleiras nos cantos
        w.box(k, size / 2, zb, (sl, 0.9, 0.6), STONE, out=-0.45)
        w.box(k, size / 2, zb + 0.6, (ow, 0.25, 1.3), STONE, out=-0.2)  # parapeito
    k.box((cx, cy, zb), (size - 0.6, size - 0.6, 0.5), "Tabuas")
    k.box((cx, cy, zt - 1.2), (size - 1.0, 0.5, 0.5), "Madeira")
    bell(k, cx, cy, zt - 1.2, 1.1)
    k.box((cx, cy, zt), (size + 0.8, size + 0.8, 0.7), STONE)
    for sx in (0, 1):
        for sy in (0, 1):
            pinnacle(k, x0 + sx * size, y0 + sy * size, zt + 0.7, 1.0, 2.8)
    k.cyl((cx, cy, zt + 0.7), size * 0.55, spire_h, 8, "Telhado", r2=0.08, rot=Rz(math.pi / 8))
    # lucarnas da agulha (pequenas empenas nas 4 faces)
    for key, w in faces.items():
        c = Vector((cx, cy, 0)) + Vector((key[0], key[1], 0)) * (size * 0.42)
        R = Matrix((w.u, -w.n, Z)).transposed()
        k.box(c + Z * (zt + 0.7), (1.4, 1.2, 1.6), STONE, rot=R)
        k.box(c + Z * (zt + 2.6) + w.n * 0.1, (1.7, 1.5, 0.25), "Telhado", rot=R @ Rx(0.7), base=False)
    cross(k, cx, cy, zt + 0.7 + spire_h - 0.3, 2.8)


def apse(k, cx, cy, r, z_wall, z_apex, segs=4, windows=True):
    """Abside de meio polígono atrás de (cx, cy) (lado +Y), com vitrais, contrafortes e telhado cônico."""
    pts = [Vector((cx + r * math.cos(math.pi * i / segs), cy + r * math.sin(math.pi * i / segs), 0)) for i in range(segs + 1)]
    for i in range(segs):
        a, b = pts[i], pts[i + 1]
        u = (b - a).normalized()
        n = u.cross(Z).normalized()
        w = Wall(a, u, n)
        L = (b - a).length
        k.extrude([a, b, b + Z * z_wall, a + Z * z_wall], -n * 0.9, STONE)
        k.extrude([a, b, b + Z * 0.9, a + Z * 0.9], n * 0.35, STONE)
        if windows:
            lancet(k, w, L / 2, 3.0, 1.7, 4.4, depth=0.4)
        if 0 < i:
            buttress(k, Wall(a - u * 0.65, u, n), 0.65, z_wall - 1.5, 1.3, 1.6)
    # cornija + telhado cônico (triângulos)
    ov = 0.9
    eave = [Vector((cx + (r + ov) * math.cos(math.pi * i / segs), cy + (r + ov) * math.sin(math.pi * i / segs), z_wall - 0.3))
            for i in range(segs + 1)]
    apex = Vector((cx, cy, z_apex))
    for i in range(segs):
        k.face("Telhado", [eave[i], eave[i + 1], apex])
        k.face("Telhado", [eave[i + 1], eave[i], apex + Vector((0, 0, -0.35))])
    for i in range(segs):
        a = Vector((pts[i].x, pts[i].y, z_wall - 0.5))
        b = Vector((pts[i + 1].x, pts[i + 1].y, z_wall - 0.5))
        k.extrude([a, b, b + Z * 0.5, a + Z * 0.5], (b - a).normalized().cross(Z) * 0.6, STONE)


def calvary(k, x, y, yaw=0.0):
    """Cruzeiro de pedra com anel (cruz celta) sobre degraus."""
    R = Rz(yaw)
    k.box((x, y, 0), (3.0, 3.0, 0.6), STONE, rot=R)
    k.box((x, y, 0.6), (2.0, 2.0, 0.6), STONE, rot=R)
    k.box((x, y, 1.2), (0.9, 0.7, 4.2), STONE, rot=R)
    k.box((x, y, 4.0), (2.8, 0.6, 0.7), STONE, rot=R)
    k.box((x, y, 5.4), (0.7, 0.6, 1.0), STONE, rot=R)
    c = Vector((x, y, 4.35))
    u = R @ Vector((1, 0, 0))
    m = 10
    ring = [c + (u * math.cos(2 * math.pi * i / m) + Z * math.sin(2 * math.pi * i / m)) * 1.05 for i in range(m)]
    for i in range(m):
        k.beam(ring[i], ring[(i + 1) % m], 0.25, 0.45, STONE, up=R @ Vector((0, 1, 0)))


def notice_post(k, x, y, yaw=0.0):
    """Quadro de avisos em dois postes com telhadinho."""
    R = Rz(yaw)
    for sx in (-1, 1):
        o = R @ Vector((sx * 1.3, 0, 0))
        k.box((x + o.x, y + o.y, 0), (0.35, 0.35, 3.8), "Madeira", rot=R)
    k.box((x, y, 1.4), (2.6, 0.2, 1.8), "Tabuas", rot=R)
    for (dx, dz) in ((-0.6, 1.9), (0.4, 2.2), (0.0, 1.6)):
        o = R @ Vector((dx, -0.15, 0))
        k.box((x + o.x, y + o.y, dz), (0.6, 0.05, 0.75), "Reboco", rot=R)
    for sy in (-1, 1):
        o = R @ Vector((0, sy * 0.4, 0))
        k.box((x + o.x, y + o.y, 4.0), (3.4, 1.0, 0.2), "Telhado", rot=R @ Rx(sy * 0.55), base=False)


def ivy(k, w, s0, s1, h, n=40):
    """Hera subindo na parede entre s0 e s1 até a altura h."""
    r = k.rnd
    for _ in range(n):
        s = r.uniform(s0, s1)
        z = r.random() ** 0.7 * h
        k.box(w.p(s, z, 0.07), (r.uniform(0.6, 1.0), 0.12, r.uniform(0.6, 1.0)), "Musgo",
              rot=w.R @ Matrix.Rotation(r.uniform(0, 1.5), 3, "Y"), base=False)
