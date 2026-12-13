"""flora — pedras e árvores no estilo das referências do usuário (folha de 12 pedras e folha de 9 árvores),
em low-poly facetado com musgo, raízes e cristais. Tudo desenhado com o construtor PB de build_props
(box, cyl, blob, limb) e os materiais de materials.py.

  ROCKS[nome](pb, x, y, z, rnd, s)   s = escala (1 ≈ pedra de 10 studs)
  TREES[nome](pb, x, y, z, rnd, s)   s = escala (1 ≈ árvore de 40 studs)

z é a altura do chão no ponto. Prévia: blender/flora_preview.py.
"""
import math

from mathutils import Matrix, Vector

import materials as M

Rz = lambda a: Matrix.Rotation(a, 3, "Z")
Rx = lambda a: Matrix.Rotation(a, 3, "X")
Ry = lambda a: Matrix.Rotation(a, 3, "Y")


def limb(pb, a, b, r1, r2, n, mat):
    """cilindro de a até b sem tampas e com no máximo 5 lados (economia de triângulos)"""
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < 0.01:
        return
    R = d.to_track_quat("Z", "Y").to_matrix()
    pb.cyl(a, r1, r2, d.length, min(n, 5), mat, rot=R, caps=False)


def _seed(x, y):
    return int(abs(x) * 13 + abs(y) * 7) % 100000


# ---------------------------------------------------------------------------------------------
# peças comuns
# ---------------------------------------------------------------------------------------------
def boulder(pb, c, r, mat, squash=0.75, jitter=0.28, seed=0):
    """pedra facetada (poucos anéis, bem irregular)"""
    pb.blob(c, r, mat, squash=squash, jitter=jitter, seed=seed, rings=3, segs=7)


def moss_cap(pb, c, r, squash, seed):
    """mancha de musgo no alto de uma pedra"""
    pb.blob((c[0], c[1], c[2] + r * squash * 0.62), r * 0.82, M.MOSS, squash=squash * 0.32, jitter=0.22, seed=seed + 1, rings=2, segs=6)


def pebbles(pb, x, y, z, rnd, n, rmax, spread):
    for k in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(spread * 0.6, spread)
        r = rnd.uniform(rmax * 0.4, rmax)
        boulder(pb, (x + math.cos(a) * d, y + math.sin(a) * d, z + r * 0.2), r, M.ROCK_DARK if k % 2 else M.ROCK, 0.6, 0.3, rnd.randint(0, 9999))


def tufts(pb, x, y, z, rnd, n, spread, h=2.5):
    """tufos de capim em volta da base"""
    for _ in range(max(1, n // 2)):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(spread * 0.5, spread)
        px, py = x + math.cos(a) * d, y + math.sin(a) * d
        for k in range(2):
            b = a + k * 2.1
            tip = (px + math.cos(b) * h * 0.4, py + math.sin(b) * h * 0.4, z + h * rnd.uniform(0.8, 1.2))
            limb(pb, (px, py, z - 0.3), tip, 0.35, 0.05, 3, M.REED)


def slab(pb, c, w, d, h, mat, ang=0.0, tilt=(0.0, 0.0)):
    R = Rz(ang) @ Rx(tilt[0]) @ Ry(tilt[1])
    pb.box(c, w, d, h, mat, rot=R)


def root(pb, x, y, z, a, length, r, rnd, mat=M.BRANCH, drop=0.0):
    """raiz serpenteando do tronco para fora (3 segmentos afinando)"""
    p = Vector((x, y, z))
    for k in range(3):
        a += rnd.uniform(-0.35, 0.35)
        q = p + Vector((math.cos(a) * length / 3, math.sin(a) * length / 3, -length * 0.08 - drop / 3))
        limb(pb, p, q, r, r * 0.62, 5, mat)
        p, r = q, r * 0.62
    return p


# ---------------------------------------------------------------------------------------------
# PEDRAS (folha 1)
# ---------------------------------------------------------------------------------------------
def rock_mossy(pb, x, y, z, rnd, s):
    """1 — rochedo redondo com musgo e cogumelo"""
    r = 6 * s
    boulder(pb, (x, y, z + r * 0.5), r, M.ROCK, 0.78, 0.22, _seed(x, y))
    moss_cap(pb, (x, y, z + r * 0.5), r, 0.78, _seed(x, y))
    pebbles(pb, x, y, z, rnd, 3, 1.4 * s, r * 1.1)
    a = rnd.uniform(0, 6.28)
    mx, my = x + math.cos(a) * r * 1.05, y + math.sin(a) * r * 1.05
    pb.cyl((mx, my, z), 0.35 * s, 0.3 * s, 1.6 * s, 5, M.WALL, caps=False)
    pb.cyl((mx, my, z + 1.5 * s), 1.1 * s, 0.1, 0.7 * s, 6, M.WOOD)
    tufts(pb, x, y, z, rnd, 5, r * 1.15, 2.2 * s)


def rock_ledge(pb, x, y, z, rnd, s):
    """2 — afloramento em degraus (blocos inclinados empilhados)"""
    ang = rnd.uniform(0, 6.28)
    R = Rz(ang)
    for k in range(5):
        off = R @ Vector((k * 2.2 * s - 4 * s, rnd.uniform(-1, 1) * s, 0))
        h = (6.5 - abs(k - 2.4) * 1.6) * s
        slab(pb, (x + off.x, y + off.y, z - 0.5), 3.4 * s, 6 * s, h, M.ROCK if k % 2 else M.ROCK_DARK, ang + rnd.uniform(-0.15, 0.15), (rnd.uniform(-0.12, 0.12), 0.25))
    moss_cap(pb, (x, y, z + 2 * s), 4 * s, 0.6, _seed(x, y))
    pebbles(pb, x, y, z, rnd, 4, 1.2 * s, 7 * s)
    tufts(pb, x, y, z, rnd, 4, 7 * s, 2 * s)


def rock_rune(pb, x, y, z, rnd, s):
    """3 — pedra rúnica em pé sobre lajes, com sulcos entalhados"""
    ang = rnd.uniform(0, 6.28)
    R = Rz(ang)
    pb.cyl((x, y, z - 0.5), 3.4 * s, 2.4 * s, 13 * s, 4, M.STONE_OLD, rot=R @ Rz(math.pi / 4))
    pb.cyl((x, y, z + 12.5 * s), 2.4 * s, 0.9 * s, 2.2 * s, 4, M.STONE_OLD, rot=R @ Rz(math.pi / 4))
    face = R @ Vector((0, -1, 0))
    for k in range(5):  # sulcos das runas (frente)
        zz = z + (3 + k * 2) * s
        w = (2.6 - k * 0.2) * s
        c = Vector((x, y, zz)) + face * (2.6 - k * 0.16) * s
        pb.box(c, w * (0.5 + 0.5 * (k % 2)), 0.35 * s, 0.45 * s, M.ROCK_DARK, rot=R @ Ry(0.5 * ((k % 3) - 1)))
    for k in range(4):  # lajes da base
        a = ang + k * math.pi / 2 + 0.3
        slab(pb, (x + math.cos(a) * 4.4 * s, y + math.sin(a) * 4.4 * s, z - 0.4), 4 * s, 3 * s, 0.9 * s, M.STONE, a)
    moss_cap(pb, (x, y, z + 1.5 * s), 3 * s, 0.5, _seed(x, y))
    tufts(pb, x, y, z, rnd, 5, 6 * s, 2 * s)


def crystal(pb, c, length, r, a_tilt, a_dir, mat):
    d = Vector((math.cos(a_dir) * math.sin(a_tilt), math.sin(a_dir) * math.sin(a_tilt), math.cos(a_tilt)))
    base = Vector(c)
    mid = base + d * length * 0.78
    limb(pb, base, mid, r, r * 0.92, 6, mat)
    limb(pb, mid, base + d * length, r * 0.92, 0.05, 6, mat)


def rock_crystal(pb, x, y, z, rnd, s):
    """4 — rochas escuras com cristais azuis e âmbar brilhando"""
    for k in range(5):
        a = k * 1.3 + rnd.uniform(-0.3, 0.3)
        d = 0 if k == 0 else 3.4 * s
        r = (5.2 if k == 0 else 3.2) * s
        boulder(pb, (x + math.cos(a) * d, y + math.sin(a) * d, z + r * 0.45), r, M.ROCK_DARK, 0.85, 0.3, _seed(x, y) + k)
    for k in range(6):
        a = rnd.uniform(0, 6.28)
        mat = M.CRYSTAL if k % 3 else M.CRYSTAL_AMBER
        crystal(pb, (x + math.cos(a) * 3 * s, y + math.sin(a) * 3 * s, z + 4 * s), rnd.uniform(4, 7) * s, rnd.uniform(0.7, 1.1) * s,
                rnd.uniform(0.2, 0.7), a, mat)
    pebbles(pb, x, y, z, rnd, 4, 1.2 * s, 7 * s)


def rock_slabs(pb, x, y, z, rnd, s):
    """5 — lajes chatas empilhadas com musgo"""
    zz = z - 0.4
    for k in range(5):
        w, d = (9 - k * 1.1) * s, (7 - k * 0.9) * s
        h = 1.3 * s
        slab(pb, (x + rnd.uniform(-0.8, 0.8) * s, y + rnd.uniform(-0.8, 0.8) * s, zz), w, d, h, M.ROCK if k % 2 else M.STONE_OLD,
             rnd.uniform(0, 6.28), (rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05)))
        if k % 2 == 0:
            slab(pb, (x, y, zz + h), w * 0.6, d * 0.5, 0.35 * s, M.MOSS, rnd.uniform(0, 6.28))
        zz += h
    tufts(pb, x, y, z, rnd, 6, 6 * s, 2.2 * s)


def rock_spire(pb, x, y, z, rnd, s):
    """6 — agulha de pedra alta com pedras quebradas em volta"""
    pb.cyl((x, y, z - 1), 4 * s, 0.8 * s, 20 * s, 5, M.ROCK, rot=Rz(rnd.uniform(0, 6.28)) @ Rx(rnd.uniform(-0.05, 0.05)))
    pb.cyl((x + 0.8 * s, y, z + 4 * s), 3 * s, 0.6 * s, 11 * s, 5, M.ROCK_DARK, rot=Rz(rnd.uniform(0, 6.28)))
    for k in range(6):
        a = k * 1.05 + rnd.uniform(-0.2, 0.2)
        r = rnd.uniform(1.4, 2.4) * s
        pb.cyl((x + math.cos(a) * 4 * s, y + math.sin(a) * 4 * s, z - 0.5), r, r * 0.4, r * 2.2, 5, M.ROCK if k % 2 else M.ROCK_DARK,
               rot=Rz(a) @ Rx(0.25))
    moss_cap(pb, (x, y, z + 1 * s), 3.5 * s, 0.4, _seed(x, y))
    tufts(pb, x, y, z, rnd, 5, 5.5 * s, 2 * s)


def rock_arch(pb, x, y, z, rnd, s):
    """7 — arco natural de pedra com musgo em cima"""
    ang = rnd.uniform(0, 6.28)
    R = Rz(ang)
    span, rad = 7 * s, 7 * s
    n = 9
    for k in range(n + 1):
        t = math.pi * k / n
        p = R @ Vector((math.cos(t) * span, 0, math.sin(t) * rad))
        boulder(pb, (x + p.x, y + p.y, z + p.z + 1.6 * s), (2.6 + 0.6 * (k in (0, n))) * s, M.ROCK if k % 2 else M.ROCK_DARK, 0.9, 0.22, _seed(x, y) + k)
    for k in range(4):
        t = math.pi * (k + 2) / (n + 3)
        p = R @ Vector((math.cos(t) * span, 0, math.sin(t) * rad + 2.6 * s))
        pb.blob((x + p.x, y + p.y, z + p.z + 1.6 * s), 2 * s, M.MOSS, squash=0.4, jitter=0.2, seed=k, rings=2, segs=6)
    pebbles(pb, x, y, z, rnd, 4, 1.4 * s, 9 * s)
    tufts(pb, x, y, z, rnd, 5, 9 * s, 2 * s)


def rock_paving(pb, x, y, z, rnd, s):
    """8 — lajes de calçamento no chão"""
    for k in range(9):
        px, py = x + (k % 3 - 1) * 3.6 * s + rnd.uniform(-0.5, 0.5) * s, y + (k // 3 - 1) * 3.6 * s + rnd.uniform(-0.5, 0.5) * s
        n = rnd.choice((5, 6))
        pb.cyl((px, py, z - 0.5), 1.8 * s, 1.6 * s, 0.9 * s, n, M.STONE if k % 2 else M.STONE_OLD, rot=Rz(rnd.uniform(0, 6.28)))
    tufts(pb, x, y, z, rnd, 7, 6 * s, 1.6 * s)


def rock_overhang(pb, x, y, z, rnd, s):
    """9 — laje grande em balanço sobre pedras, musgo escorrendo"""
    ang = rnd.uniform(0, 6.28)
    R = Rz(ang)
    for k, (dx, r) in enumerate(((-4, 3.4), (3.6, 2.8), (0, 2.2))):
        p = R @ Vector((dx * s, (1.5 if k == 2 else -0.5) * s, 0))
        boulder(pb, (x + p.x, y + p.y, z + r * s * 0.7), r * s, M.ROCK_DARK, 1.0, 0.25, _seed(x, y) + k)
    top = z + 5.2 * s
    slab(pb, (x, y, top), 15 * s, 8 * s, 2.2 * s, M.ROCK, ang, (0.06, -0.04))
    slab(pb, (x, y, top + 2.2 * s), 12 * s, 6 * s, 0.5 * s, M.MOSS, ang)
    for k in range(7):  # musgo pendurado na beirada
        p = R @ Vector((rnd.uniform(-6.5, 6.5) * s, -4 * s, 0))
        q = (x + p.x, y + p.y, top + 0.5 * s)
        limb(pb, q, (q[0], q[1], q[2] - rnd.uniform(1.5, 3.5) * s), 0.4 * s, 0.1 * s, 4, M.MOSS)
    tufts(pb, x, y, z, rnd, 5, 8 * s, 2 * s)


def rock_river(pb, x, y, z, rnd, s):
    """10 — seixos redondos do rio com musgo"""
    for k in range(5):
        a = k * 1.4 + rnd.uniform(-0.3, 0.3)
        d = 0 if k == 0 else rnd.uniform(3.2, 4.6) * s
        r = (3.8 if k == 0 else rnd.uniform(2, 3)) * s
        c = (x + math.cos(a) * d, y + math.sin(a) * d, z + r * 0.35)
        pb.blob(c, r, M.ROCK_DARK if k % 2 else M.ROCK, squash=0.62, jitter=0.08, seed=_seed(x, y) + k, rings=3, segs=7)
        moss_cap(pb, c, r, 0.62, k)
    tufts(pb, x, y, z, rnd, 4, 6 * s, 2.4 * s)


def rock_pillar(pb, x, y, z, rnd, s):
    """11 — pilar em ruínas (tambores empilhados) e blocos caídos"""
    pb.box((x, y, z - 0.5), 6 * s, 6 * s, 1.6 * s, M.STONE_OLD, rot=Rz(rnd.uniform(0, 1)))
    zz = z + 1.1 * s
    for k in range(4):
        h = 3.2 * s
        pb.cyl((x + rnd.uniform(-0.2, 0.2) * s, y, zz), 1.9 * s, 1.8 * s, h, 8, M.STONE if k % 2 else M.STONE_OLD, rot=Rz(k * 0.3) @ Rx(rnd.uniform(-0.04, 0.04)))
        zz += h
    pb.box((x, y, zz), 2.4 * s, 2.2 * s, 2.6 * s, M.STONE_OLD, rot=Rz(0.4) @ Ry(0.2))  # topo quebrado
    for k in range(4):
        a = rnd.uniform(0, 6.28)
        pb.box((x + math.cos(a) * 4.5 * s, y + math.sin(a) * 4.5 * s, z - 0.3), 2.4 * s, 2 * s, 1.8 * s, M.STONE_OLD, rot=Rz(a) @ Ry(rnd.uniform(-0.3, 0.3)))
    moss_cap(pb, (x, y, z), 3 * s, 0.4, _seed(x, y))
    tufts(pb, x, y, z, rnd, 6, 6 * s, 2 * s)


def rock_roots(pb, x, y, z, rnd, s):
    """12 — pedras abraçadas por raízes, com musgo e folhagem"""
    for k in range(4):
        a = k * 1.6
        d = 0 if k == 0 else 3.4 * s
        r = (5 if k == 0 else 3) * s
        c = (x + math.cos(a) * d, y + math.sin(a) * d, z + r * 0.55)
        boulder(pb, c, r, M.ROCK, 0.85, 0.2, _seed(x, y) + k)
        moss_cap(pb, c, r, 0.85, k)
    for k in range(5):  # raízes por cima das pedras, descendo até o chão
        a = rnd.uniform(0, 6.28)
        p = Vector((x, y, z + 7.5 * s))
        for j in range(4):
            a += rnd.uniform(-0.3, 0.3)
            q = p + Vector((math.cos(a) * 2.6 * s, math.sin(a) * 2.6 * s, -1.9 * s))
            limb(pb, p, q, 0.7 * s * (1 - j * 0.18), 0.7 * s * (1 - (j + 1) * 0.18), 5, M.BRANCH)
            p = q
    tufts(pb, x, y, z, rnd, 6, 6 * s, 2.4 * s)


ROCKS = {
    "Rochedo": rock_mossy, "Degraus": rock_ledge, "Runica": rock_rune, "Cristais": rock_crystal,
    "Lajes": rock_slabs, "Agulha": rock_spire, "Arco": rock_arch, "Calcamento": rock_paving,
    "Balanco": rock_overhang, "Seixos": rock_river, "Pilar": rock_pillar, "Raizes": rock_roots,
}


# ---------------------------------------------------------------------------------------------
# ÁRVORES (folha 2)
# ---------------------------------------------------------------------------------------------
def trunk(pb, x, y, z, h, r, rnd, mat=M.BARK, lean=0.12, segs=4, n=6, upper=M.BRANCH):
    """tronco em segmentos levemente tortos; devolve os pontos. Só o 1º segmento (mat) tem colisão."""
    pts = [Vector((x, y, z - 1))]
    a = rnd.uniform(0, 6.28)
    for k in range(segs):
        p = pts[-1]
        off = rnd.uniform(0, lean) * h / segs
        pts.append(p + Vector((math.cos(a) * off, math.sin(a) * off, h / segs)))
        a += rnd.uniform(-1, 1)
    for k in range(segs):
        t0, t1 = k / segs, (k + 1) / segs
        limb(pb, pts[k], pts[k + 1], r * (1 - 0.45 * t0), r * (1 - 0.45 * t1), n, mat if k == 0 else upper)
    return pts


def flare_roots(pb, x, y, z, r, rnd, n=5, length=2.6, mat=M.BRANCH):
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-0.3, 0.3)
        limb(pb, (x, y, z + r * 1.2), (x + math.cos(a) * r * length, y + math.sin(a) * r * length, z - 0.6), r * 0.55, r * 0.12, 5, mat)


def branch(pb, p, a, up, length, r, mat=M.BRANCH):
    q = p + Vector((math.cos(a) * length, math.sin(a) * length, up))
    limb(pb, p, q, r, r * 0.45, 5, mat)
    return q


def canopy(pb, c, r, mats, rnd, n=5, squash=0.8, spread=0.75):
    """copa de vários blobs (bolhas maiores no meio, mais escuras embaixo)"""
    cx, cy, cz = c
    pb.blob((cx, cy, cz), r, mats[0], squash=squash, jitter=0.18, seed=rnd.randint(0, 9999), rings=3, segs=7)
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-0.3, 0.3)
        d = r * spread * rnd.uniform(0.75, 1.05)
        rr = r * rnd.uniform(0.48, 0.66)
        dz = rnd.uniform(-0.25, 0.45) * r
        pb.blob((cx + math.cos(a) * d, cy + math.sin(a) * d, cz + dz), rr, mats[k % len(mats)], squash=squash, jitter=0.2,
                seed=rnd.randint(0, 9999), rings=2, segs=6)


def tree_oak(pb, x, y, z, rnd, s):
    """1 — carvalho frondoso: tronco grosso torto, galhos abertos e copa de bolhas"""
    h, r = 16 * s, 3.2 * s
    pts = trunk(pb, x, y, z, h, r, rnd, lean=0.3)
    flare_roots(pb, x, y, z, r, rnd)
    top = pts[-1]
    for k in range(4):
        a = k * 1.57 + rnd.uniform(-0.3, 0.3)
        q = branch(pb, pts[-2], a, 7 * s, 8 * s, r * 0.55)
        pb.blob((q.x, q.y, q.z + 2 * s), 7.5 * s, M.LEAF if k % 2 else M.LEAF_LIGHT, squash=0.75,
                jitter=0.2, seed=rnd.randint(0, 9999), rings=3, segs=7)
    canopy(pb, (top.x, top.y, top.z + 6 * s), 10 * s, (M.LEAF, M.LEAF_LIGHT, M.LEAF_DARK), rnd)
    for k in range(4):  # musgo pendurado
        a = rnd.uniform(0, 6.28)
        p = (top.x + math.cos(a) * 9 * s, top.y + math.sin(a) * 9 * s, top.z + 1 * s)
        limb(pb, p, (p[0], p[1], p[2] - 4 * s), 0.5 * s, 0.1 * s, 4, M.MOSS)


def tree_spruce(pb, x, y, z, rnd, s):
    """2 — abeto alto em camadas pontudas"""
    h = 40 * s
    pb.cyl((x, y, z - 1), 1.8 * s, 1.0 * s, h * 0.3, 6, M.BARK, caps=False)
    layers = 6
    for k in range(layers):
        t = k / layers
        r = (10.5 - 8 * t) * s
        zz = z + h * (0.14 + 0.13 * k)
        pb.cyl((x, y, zz), r, 0.01, h * 0.24, 8, M.LEAF_DARK if k % 2 == 0 else M.LEAF, rot=Rz(k * 0.4))
    pb.cyl((x, y, z + h * 0.9), 1.8 * s, 0.01, h * 0.16, 6, M.LEAF_DARK)
    pebbles(pb, x, y, z, rnd, 2, 1.1 * s, 6 * s)


def tree_cherry(pb, x, y, z, rnd, s):
    """3 — cerejeira: tronco escuro retorcido e copa rosa em nuvens"""
    h, r = 12 * s, 2.4 * s
    pts = trunk(pb, x, y, z, h, r, rnd, lean=0.5)
    flare_roots(pb, x, y, z, r, rnd, 4)
    for k in range(5):
        a = k * 1.26 + rnd.uniform(-0.2, 0.2)
        q = branch(pb, pts[-2 + (k % 2)], a, 5 * s, 9 * s, r * 0.5)
        pb.blob((q.x, q.y, q.z + 2.5 * s), 6 * s, M.BLOSSOM, squash=0.7, jitter=0.22, seed=rnd.randint(0, 9999), rings=2, segs=7)
    canopy(pb, (pts[-1].x, pts[-1].y, pts[-1].z + 5 * s), 7 * s, (M.BLOSSOM,), rnd, n=5, squash=0.7)


def tree_willow(pb, x, y, z, rnd, s):
    """4 — salgueiro: cúpula verde-clara com cortinas de galhos caindo"""
    h, r = 14 * s, 2.8 * s
    pts = trunk(pb, x, y, z, h, r, rnd, lean=0.35)
    flare_roots(pb, x, y, z, r, rnd)
    top = pts[-1]
    canopy(pb, (top.x, top.y, top.z + 4 * s), 9.5 * s, (M.WILLOW,), rnd, n=6, squash=0.6, spread=0.7)
    for k in range(16):  # cortinas
        a = 2 * math.pi * k / 16 + rnd.uniform(-0.1, 0.1)
        d = rnd.uniform(9, 12.5) * s
        p = (top.x + math.cos(a) * d, top.y + math.sin(a) * d, top.z + 4 * s)
        L = rnd.uniform(9, 14) * s
        limb(pb, p, (p[0] + math.cos(a) * 1.2 * s, p[1] + math.sin(a) * 1.2 * s, p[2] - L), 1.6 * s, 0.35 * s, 4, M.WILLOW)


def tree_birch(pb, x, y, z, rnd, s):
    """5 — bétula: tronco fino branco com marcas escuras e copa dourada"""
    h, r = 22 * s, 1.3 * s
    pts = trunk(pb, x, y, z, h, r, rnd, mat=M.BIRCH, lean=0.1, segs=3, upper=M.BIRCH)
    for k in range(7):  # marcas da casca
        t = rnd.uniform(0.05, 0.85)
        p = pts[0].lerp(pts[-1], t)
        a = rnd.uniform(0, 6.28)
        pb.box((p.x + math.cos(a) * r * 0.85, p.y + math.sin(a) * r * 0.85, p.z), 0.9 * s, 0.4 * s, 0.35 * s, M.BARK, rot=Rz(a + 1.57))
    top = pts[-1]
    canopy(pb, (top.x, top.y, top.z + 2 * s), 7 * s, (M.LEAF_YELLOW, M.LEAF_GOLD), rnd, n=6, squash=0.95, spread=0.7)
    pb.blob((top.x, top.y, top.z - 4 * s), 6 * s, M.LEAF_GOLD, squash=0.8, jitter=0.2, seed=rnd.randint(0, 9999), rings=2, segs=6)
    for _ in range(5):  # folhas caídas
        a = rnd.uniform(0, 6.28)
        d = rnd.uniform(2, 6) * s
        pb.cyl((x + math.cos(a) * d, y + math.sin(a) * d, z - 0.2), 1.3 * s, 1.3 * s, 0.2, 5, M.LEAF_YELLOW)


def tree_bonsai(pb, x, y, z, rnd, s):
    """6 — pinheiro torto de penhasco com almofadas de folhas"""
    p = Vector((x, y, z - 1))
    r = 2.4 * s
    a = rnd.uniform(0, 6.28)
    pads = []
    for k in range(4):
        a += rnd.uniform(1.2, 2.2) * (1 if k % 2 else -1)
        q = p + Vector((math.cos(a) * 4 * s, math.sin(a) * 4 * s, 5.5 * s))
        limb(pb, p, q, r, r * 0.75, 6, M.BARK if k == 0 else M.BRANCH)
        p, r = q, r * 0.75
        pads.append((p, a))
    flare_roots(pb, x, y, z, 2.4 * s, rnd, 4)
    for k, (q, a) in enumerate(pads[1:]):
        for side in (-1, 1):
            b = a + side * 1.6
            e = branch(pb, q, b, 1.5 * s, 6 * s, r * 0.8)
            pb.blob((e.x, e.y, e.z + 1 * s), 4.5 * s, M.LEAF_DARK if (k + side) % 2 else M.LEAF, squash=0.38, jitter=0.2,
                    seed=rnd.randint(0, 9999), rings=2, segs=8)
    pb.blob((p.x, p.y, p.z + 1.5 * s), 5 * s, M.LEAF_DARK, squash=0.4, jitter=0.2, seed=rnd.randint(0, 9999), rings=2, segs=8)
    boulder(pb, (x + 3 * s, y, z + 1 * s), 2.4 * s, M.ROCK, 0.7, 0.3, _seed(x, y))


def tree_ancient(pb, x, y, z, rnd, s):
    """7 — carvalho ancião: tronco enorme com raízes grossas, copa larga e cipós"""
    h, r = 18 * s, 5 * s
    pts = trunk(pb, x, y, z, h, r, rnd, lean=0.2, n=8)
    for k in range(7):
        root(pb, x, y, z + 2 * s, 2 * math.pi * k / 7, 14 * s, r * 0.55, rnd)
    top = pts[-1]
    for k in range(5):
        a = k * 1.26 + rnd.uniform(-0.2, 0.2)
        q = branch(pb, pts[-2], a, 6 * s, 13 * s, r * 0.5)
        pb.blob((q.x, q.y, q.z + 3 * s), 8 * s, M.LEAF if k % 2 else M.LEAF_DARK, squash=0.65, jitter=0.2, seed=rnd.randint(0, 9999), rings=2, segs=7)
    canopy(pb, (top.x, top.y, top.z + 7 * s), 12 * s, (M.LEAF, M.LEAF_LIGHT, M.LEAF_DARK), rnd, n=6, squash=0.65)
    for k in range(6):  # cipós
        a = rnd.uniform(0, 6.28)
        p = (top.x + math.cos(a) * 12 * s, top.y + math.sin(a) * 12 * s, top.z + 3 * s)
        limb(pb, p, (p[0], p[1], p[2] - rnd.uniform(6, 11) * s), 0.45 * s, 0.2 * s, 4, M.MOSS)
    for k in range(2):  # cogumelos-prateleira no tronco
        p = pts[1].lerp(pts[2], 0.5 * k)
        a = rnd.uniform(0, 6.28)
        pb.cyl((p.x + math.cos(a) * r * 0.8, p.y + math.sin(a) * r * 0.8, p.z), 1.6 * s, 1.3 * s, 0.5 * s, 6, M.WALL)


def tree_dead(pb, x, y, z, rnd, s):
    """8 — árvore morta de galhos retorcidos"""
    h, r = 15 * s, 2.8 * s
    pts = trunk(pb, x, y, z, h, r, rnd, lean=0.3)
    flare_roots(pb, x, y, z, r, rnd)

    def grow(p, a, up, length, rr, depth):
        q = branch(pb, p, a, up, length, rr)
        if depth > 0:
            for side in (-1, 1):
                grow(q, a + side * rnd.uniform(0.4, 0.9), up * 0.7 + rnd.uniform(-1, 2) * s, length * 0.66, rr * 0.5, depth - 1)

    for k in range(4):
        a = k * 1.57 + rnd.uniform(-0.3, 0.3)
        grow(pts[-2 + (k % 2)], a, rnd.uniform(3, 7) * s, 7 * s, r * 0.5, 2)
    for k in range(3):
        a = rnd.uniform(0, 6.28)
        p = pts[-1] + Vector((math.cos(a) * 5 * s, math.sin(a) * 5 * s, 2 * s))
        limb(pb, p, p - Vector((0, 0, 4 * s)), 0.4 * s, 0.1 * s, 4, M.MOSS)


def tree_cypress(pb, x, y, z, rnd, s):
    """9 — cipreste do brejo: base em raízes-escora, copa em camadas chatas e barba de musgo"""
    h, r = 26 * s, 2.4 * s
    pts = trunk(pb, x, y, z + 3 * s, h, r, rnd, lean=0.08, segs=5)
    for k in range(6):  # raízes-escora
        a = 2 * math.pi * k / 6
        limb(pb, (x, y, z + 5 * s), (x + math.cos(a) * 5 * s, y + math.sin(a) * 5 * s, z - 0.8), r * 0.8, r * 0.35, 5, M.BRANCH)
    for k in range(4):  # joelhos do cipreste
        a = rnd.uniform(0, 6.28)
        pb.cyl((x + math.cos(a) * 7 * s, y + math.sin(a) * 7 * s, z - 0.5), 0.8 * s, 0.2 * s, 2.4 * s, 5, M.BRANCH)
    for k in range(3):
        p = pts[min(2 + k, len(pts) - 1)]
        for side in (0, 2.1, 4.2):
            a = side + k * 0.8 + rnd.uniform(-0.2, 0.2)
            e = branch(pb, p, a, 2 * s, (8 - k * 1.2) * s, r * 0.45)
            pb.blob((e.x, e.y, e.z + 0.8 * s), (5.5 - k * 0.7) * s, M.LEAF_DARK, squash=0.36, jitter=0.25, seed=rnd.randint(0, 9999), rings=2, segs=6)
            limb(pb, (e.x, e.y, e.z), (e.x, e.y, e.z - rnd.uniform(3, 5) * s), 0.6 * s, 0.1 * s, 4, M.MOSS)
    pb.blob((pts[-1].x, pts[-1].y, pts[-1].z + 1.5 * s), 4.5 * s, M.LEAF_DARK, squash=0.45, jitter=0.25, seed=rnd.randint(0, 9999), rings=2, segs=8)


TREES = {
    "Carvalho": tree_oak, "Abeto": tree_spruce, "Cerejeira": tree_cherry, "Salgueiro": tree_willow,
    "Betula": tree_birch, "PinheiroTorto": tree_bonsai, "CarvalhoAnciao": tree_ancient, "Morta": tree_dead,
    "Cipreste": tree_cypress,
}
