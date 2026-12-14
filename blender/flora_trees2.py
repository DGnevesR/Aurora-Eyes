"""flora_trees2 — as árvores do print do usuário que faltavam, no mesmo estilo "after" de flora2
(cartões de folha pintados + tubos com casca): Salgueiro, Bonsai, Ancestral, Morta, Cipreste.
(Carvalho, Pinheiro, Cerejeira e Bétula/"Outono" ficam em flora2.)

Cada função (x, y, rnd, s) devolve [(flora2.Mesh, material), ...]. Material = nome da textura em assets/flora/tex.
"""
import math

from mathutils import Vector

import flora2 as F

UP = Vector((0, 0, 1))


def hang_moss(m, tips, rnd, n=1, size=(3.0, 5.0)):
    """barba-de-velho pendurada nas pontas dos galhos (cartões Musgo, verticais e cruzados)"""
    for p in tips:
        for _ in range(n):
            q = p + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), -0.3))
            s = rnd.uniform(*size)
            a = rnd.uniform(0, math.pi)
            for w in (Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))):
                F.card(m, q - UP * s, UP, w, s, "Musgo", q + UP * 4, aspect=0.6)


def gnarled_trunk(bark, x, y, rnd, H, R, bend, n=8, twist=0.0):
    """tronco torto em S; devolve os pontos"""
    pts = []
    for i in range(n):
        t = i / (n - 1)
        off = Vector((math.sin(t * math.pi * 1.2 + twist) * bend, math.cos(t * math.pi * 0.9 + twist) * bend * 0.5, 0)) * t
        pts.append(Vector((x, y, -0.5 + H * t)) + off)
    F.tube(bark, pts, [R * (1.25 if i == 0 else 1 - 0.65 * i / (n - 1)) for i in range(n)], sides=9)
    return pts


def at(pts, t):
    f = t * (len(pts) - 1)
    i = min(int(f), len(pts) - 2)
    return pts[i].lerp(pts[i + 1], f - i)


# ---------------------------------------------------------------------------------------------
def salgueiro(x, y, rnd, s=1.0):
    """chorão: tronco grosso torto, galhos em arco e cortinas de folhas caindo"""
    bark, leaves = F.Mesh(), F.Mesh()
    pts = gnarled_trunk(bark, x, y, rnd, 15 * s, 2.4 * s, 1.5 * s)
    F.trunk_roots(bark, x, y, 2.4 * s, rnd, n=6, length=5 * s)
    tips = []
    for k in range(8):
        a = k * 2 * math.pi / 8 + rnd.uniform(-0.25, 0.25)
        p = at(pts, rnd.uniform(0.7, 0.95))
        d = Vector((math.cos(a), math.sin(a), 0))
        L = rnd.uniform(9, 12) * s
        path = [p, p + d * L * 0.35 + UP * 4 * s, p + d * L * 0.75 + UP * 4.5 * s, p + d * L + UP * 2.5 * s]
        F.tube(bark, path, [1.0 * s, 0.7 * s, 0.45 * s, 0.25 * s], sides=5)
        tips += path[1:]
    crown_c = Vector((x, y, 17 * s))
    # cúpula de cortinas: anéis de cartões pendurados, o de fora mais baixo e comprido (como o print)
    for ring, (rad, ztop, n, ln) in enumerate(((1.2, 24.5, 4, 6), (3.8, 24.0, 8, 8.5), (6.6, 22.5, 11, 10.5),
                                               (9.0, 20.0, 14, 11.5), (11.0, 16.5, 16, 11))):
        for j in range(n):
            a = 2 * math.pi * j / n + rnd.uniform(-0.15, 0.15) + ring * 0.4
            d = Vector((math.cos(a), math.sin(a), 0))
            top = Vector((x, y, 0)) + d * rad * s * rnd.uniform(0.9, 1.1) + UP * ztop * s * rnd.uniform(0.95, 1.03)
            size = ln * s * rnd.uniform(0.85, 1.15)
            for w in (d.cross(UP), (d.cross(UP) + d * 0.6).normalized()):  # tangente e meio inclinado (volume)
                F.card(leaves, top - UP * size, UP, w, size, "Salgueiro", crown_c, aspect=0.8)
    # telhadinho por cima (cartões quase deitados) para fechar o topo
    return [(bark, "CascaCarvalho"), (leaves, "FolhasB")]


def bonsai(x, y, rnd, s=1.0):
    """pinheiro bonsai: tronco em S inclinado pelo vento e almofadas achatadas de agulhas"""
    bark, leaves = F.Mesh(), F.Mesh()
    pts = gnarled_trunk(bark, x, y, rnd, 15 * s, 1.8 * s, 5 * s, twist=0.6)
    F.trunk_roots(bark, x, y, 1.8 * s, rnd, n=5, length=4 * s)
    pads = [(at(pts, 1.0) + UP * 1.0 * s, 6.5 * s)]
    for k, (t, a, L) in enumerate(((0.45, 3.4, 8), (0.6, 0.4, 9), (0.78, 2.4, 7), (0.88, -0.6, 6))):
        p = at(pts, t)
        d = Vector((math.cos(a), math.sin(a), 0.12))
        e = p + d * L * s
        F.tube(bark, [p, p.lerp(e, 0.5) + UP * 0.8 * s, e], [0.8 * s, 0.55 * s, 0.35 * s], sides=5)
        pads.append((e + UP * 0.6 * s, rnd.uniform(4.5, 6) * s))
    for c, r in pads:
        for j in range(12):  # almofada: cartões de agulhas abertos em leque, quase deitados
            a = 2 * math.pi * j / 12 + rnd.uniform(-0.2, 0.2)
            d = Vector((math.cos(a), math.sin(a), 0))
            for tilt in (0.08, 0.4):
                up_dir = (d + UP * tilt).normalized()
                F.card(leaves, c - d * 0.5 * s, up_dir, d.cross(UP).normalized(), r * rnd.uniform(0.85, 1.1), "Pinheiro",
                       c - UP * 3, aspect=1.2)
    return [(bark, "CascaCipreste"), (leaves, "FolhasA")]


def ancestral(x, y, rnd, s=1.0):
    """carvalho ancestral: tronco enorme com raízes grossas, copa larga e musgo pendurado"""
    bark, leaves, moss = F.Mesh(), F.Mesh(), F.Mesh()
    crown_c, tips = F.branch_tree(bark, leaves, x, y, rnd, H=22 * s, R=4.2 * s, kind="Carvalho", n_br=10, br_len=15 * s,
                                  clump_r=7 * s, clump_n=13, card_s=9 * s, flat=0.5, rise=0.3, lean=0.05, crown_from=0.5)
    F.trunk_roots(bark, x, y, 4.2 * s, rnd, n=8, length=7 * s)
    hang_moss(moss, [t - UP * 3 * s for t in tips[::2]], rnd, n=1, size=(3.5, 6))
    return [(bark, "CascaCarvalho"), (leaves, "FolhasA"), (moss, "FolhasB")]


def morta(x, y, rnd, s=1.0):
    """árvore morta retorcida: galhos nus que se dividem, um pouco de musgo pendurado"""
    bark, moss = F.Mesh(), F.Mesh()
    pts = gnarled_trunk(bark, x, y, rnd, 14 * s, 2.6 * s, 1.6 * s, twist=1.4)
    F.trunk_roots(bark, x, y, 2.6 * s, rnd, n=6, length=5 * s)
    tips = []

    def grow(p, d, L, r, depth):
        e = p + d * L + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.3))) * L * 0.15
        mid = p.lerp(e, 0.5) + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * L * 0.12
        F.tube(bark, [p, mid, e], [r, r * 0.75, r * 0.5], sides=5 if r > 0.4 else 4)
        if depth == 0:
            tips.append(e)
            return
        for _ in range(2 if depth < 2 else rnd.choice((2, 3))):
            a = math.atan2(d.y, d.x) + rnd.uniform(-0.9, 0.9)
            nd = Vector((math.cos(a), math.sin(a), d.z + rnd.uniform(0.1, 0.5))).normalized()
            grow(e, nd, L * rnd.uniform(0.55, 0.75), r * 0.5, depth - 1)

    top = pts[-1]
    for k in range(4):
        a = k * math.pi / 2 + rnd.uniform(-0.3, 0.3)
        grow(at(pts, rnd.uniform(0.75, 1.0)), Vector((math.cos(a), math.sin(a), 0.7)).normalized(), 7 * s, 1.1 * s, 3)
    grow(top, UP, 5 * s, 1.0 * s, 2)
    hang_moss(moss, tips[::4], rnd, n=1, size=(2.5, 4))
    return [(bark, "CascaMorta"), (moss, "FolhasB")]


def cipreste(x, y, rnd, s=1.0):
    """cipreste do pântano: base larga em contrafortes, tronco alto, andares de folhagem e barba-de-velho"""
    bark, leaves, moss = F.Mesh(), F.Mesh(), F.Mesh()
    base = Vector((x, y, 0))
    H = 24 * s
    F.tube(bark, F.curve_path(base - UP * 0.5, base + UP * H, 7, rnd, 0.4 * s), [3.4 * s, 2.2 * s, 1.6 * s, 1.4 * s, 1.2 * s, 1.0 * s, 0.8 * s], sides=9)
    for k in range(7):  # contrafortes
        a = 2 * math.pi * k / 7 + rnd.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0))
        F.tube(bark, [base + UP * 5 * s + d * 0.8 * s, base + UP * 1.5 * s + d * 3.2 * s, base - UP * 0.4 + d * 5 * s],
               [1.3 * s, 0.9 * s, 0.4 * s], sides=5)
    tips = []
    for k in range(7):
        h = H * (0.45 + 0.55 * k / 6)
        a = k * 2.3 + rnd.uniform(-0.3, 0.3)
        p = base + UP * h
        L = (8 - k * 0.6) * s
        e = p + Vector((math.cos(a), math.sin(a), 0.25)).normalized() * L
        F.tube(bark, [p, p.lerp(e, 0.5) + UP * 0.6 * s, e], [0.7 * s, 0.5 * s, 0.3 * s], sides=5)
        tips.append(e)
        for j in range(14):  # andar achatado de folhagem
            b = 2 * math.pi * j / 14 + rnd.uniform(-0.2, 0.2)
            d = Vector((math.cos(b), math.sin(b), 0))
            for tilt in (0.1, 0.4):
                F.card(leaves, e + UP * 0.6 * s - d * 0.5 * s, (d + UP * tilt).normalized(), d.cross(UP).normalized(),
                       rnd.uniform(6, 8) * s, "Pinheiro", e - UP * 3, aspect=1.2)
    hang_moss(moss, [t - UP * 0.5 * s for t in tips], rnd, n=2, size=(3, 5.5))
    return [(bark, "CascaCipreste"), (leaves, "FolhasA"), (moss, "FolhasB")]


TREES = {"Salgueiro": salgueiro, "Bonsai": bonsai, "Ancestral": ancestral, "Morta": morta, "Cipreste": cipreste}
