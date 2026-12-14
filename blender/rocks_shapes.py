"""rocks_shapes — formas das 12 pedras do print do usuário (assets de referência: folha de 12 pedras pintadas).
Tudo feito de BLOCOS FACETADOS (casco convexo de pontos sorteados numa caixa/elipsoide), como as pedras
rachadas em planos do print. Cada forma recebe (bm, rnd) e devolve extras: lista de (flora2.Mesh, material).

Materiais (índices de materials.py, só como rótulo para a pintura em rocks2.py):
  ROCK pedra cinza-parda · ROCK_DARK pedra escura (cristais) · STONE_OLD pedra trabalhada (runa, pilar)
  CLIFF sulco das runas · CRYSTAL/CRYSTAL_AMBER cristais · WOOD chapéu do cogumelo · WALL pé do cogumelo
"""
import math

import bmesh
from mathutils import Matrix, Vector

import flora2
import materials as M

UP = Vector((0, 0, 1))


def _faces_of(verts):
    return {f for v in verts for f in v.link_faces}


def chunk(bm, c, size, rnd, mat, n=18, block=0.6, rot=None, tilt=(0.0, 0.0), taper=0.0):
    """bloco de pedra: casco convexo; block < 1 empurra os pontos para os cantos (mais quadrado),
    block = 1 é arredondado; taper afina para cima; c = centro da BASE"""
    sx, sy, sz = size
    rot = rnd.uniform(0, math.pi) if rot is None else rot
    R = Matrix.Rotation(rot, 3, "Z") @ Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Y")
    pts = []
    for _ in range(n):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)))
        d = Vector([math.copysign(abs(a) ** block, a) for a in d])
        b = max(0.0, min(1.0, (block - 0.5) * 2))  # 0 = cubo, 1 = esfera
        m = max(abs(d.x), abs(d.y), abs(d.z), 1e-6) * (1 - b) + max(d.length, 1e-6) * b
        d = d / m * rnd.uniform(0.9, 1.0)
        z = d.z * 0.5  # -0.5..0.5
        k = 1 - taper * (z + 0.5)
        pts.append(Vector((d.x * sx * 0.5 * k, d.y * sy * 0.5 * k, (z + 0.5) * sz)))
    for p in ((0, 0, 0), (0, 0, sz)):  # garante base e topo
        pts.append(Vector(p) + Vector((rnd.uniform(-0.2, 0.2) * sx, rnd.uniform(-0.2, 0.2) * sy, 0)))
    vs = [bm.verts.new(Vector(c) + R @ p) for p in pts]
    res = bmesh.ops.convex_hull(bm, input=vs)
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert) and g.is_valid})
    bmesh.ops.delete(bm, geom=junk, context="VERTS")
    for f in [g for g in res["geom"] if isinstance(g, bmesh.types.BMFace) and g.is_valid]:
        f.material_index = mat


def prism(bm, base, direction, r, length, mat, segs=6, tip=0.45):
    """cristal: prisma hexagonal com ponta"""
    d = Vector(direction).normalized()
    R = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    body = length * (1 - tip)
    m1 = Matrix.Translation(Vector(base) + d * body * 0.5) @ R
    v1 = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r * 0.95, depth=body, matrix=m1)["verts"]
    m2 = Matrix.Translation(Vector(base) + d * (body + length * tip * 0.5)) @ R
    v2 = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r * 0.95, radius2=0.0, depth=length * tip, matrix=m2)["verts"]
    for f in _faces_of(v1) | _faces_of(v2):
        f.material_index = mat


def cyl(bm, c, r1, r2, h, mat, segs=8):
    m = Matrix.Translation(Vector(c) + Vector((0, 0, h * 0.5)))
    vs = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r1, radius2=r2, depth=h, matrix=m)["verts"]
    for f in _faces_of(vs):
        f.material_index = mat


def box(bm, c, size, mat, R):
    m = Matrix.Translation(Vector(c)) @ R.to_4x4() @ Matrix.Diagonal(Vector(size)).to_4x4()
    vs = bmesh.ops.create_cube(bm, size=1.0, matrix=m)["verts"]
    for f in _faces_of(vs):
        f.material_index = mat


def pebbles(bm, rnd, n, spread, rmin=0.8, rmax=1.6, mat=M.ROCK):
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(spread * 0.8, spread * 1.1)
        s = rnd.uniform(rmin, rmax)
        chunk(bm, (math.cos(a) * d, math.sin(a) * d, -0.2), (s * 1.3, s, s * 0.8), rnd, mat, n=10, block=0.7)


# ---------------------------------------------------------------------------------------------
def rochedo(bm, rnd):
    """1 — rochedo grande arredondado e rachado em planos, cogumelo ao pé"""
    chunk(bm, (0, 0, -0.6), (12, 11, 10), rnd, M.ROCK, n=46, block=0.85)
    chunk(bm, (2.4, -1.6, -0.4), (8, 7, 8.4), rnd, M.ROCK, n=22, block=0.65)
    chunk(bm, (-3, 1.5, -0.4), (6.5, 6, 6.5), rnd, M.ROCK, n=18, block=0.6)
    pebbles(bm, rnd, 3, 6.8)
    x, y = 6.0, -2.4
    cyl(bm, (x, y, -0.2), 0.32, 0.26, 1.5, M.WALL)
    cyl(bm, (x, y, 1.2), 1.05, 0.15, 0.75, M.WOOD, segs=10)
    cyl(bm, (x + 1.0, y + 0.6, -0.2), 0.2, 0.17, 0.9, M.WALL)
    cyl(bm, (x + 1.0, y + 0.6, 0.65), 0.6, 0.1, 0.45, M.WOOD, segs=10)
    return []


def penhasco(bm, rnd):
    """2 — pedaço de penhasco em lascas inclinadas (fileira de trás alta, da frente baixa)"""
    for k in range(5):
        x = -6 + k * 3.0
        h = 6 + 3.2 * math.sin(k / 4 * math.pi) + rnd.uniform(-0.6, 0.6)
        chunk(bm, (x, 1.4, -0.6), (3.6, 4.6, h), rnd, M.ROCK, n=14, block=0.3, rot=rnd.uniform(-0.15, 0.15),
              tilt=(0.22, rnd.uniform(-0.18, 0.18)))
    for k in range(4):
        x = -4.6 + k * 3.1
        chunk(bm, (x, -2.4, -0.6), (3.4, 3.6, rnd.uniform(3, 4.6)), rnd, M.ROCK, n=14, block=0.3, rot=rnd.uniform(-0.3, 0.3),
              tilt=(0.3, rnd.uniform(-0.2, 0.2)))
    pebbles(bm, rnd, 4, 7.5, 0.6, 1.2)
    return []


def runica(bm, rnd):
    """3 — pedra rúnica alta sobre calçamento, runas entalhadas na frente"""
    chunk(bm, (0, 0, -0.4), (5.4, 2.4, 12.5), rnd, M.STONE_OLD, n=30, block=0.55, rot=0.0, taper=0.3)
    I = Matrix.Identity(3)
    for col, x in enumerate((-1.05, 1.05)):
        z = 3.2
        for k in range(5):
            h = rnd.uniform(0.7, 1.3)
            ang = rnd.choice((0.0, 0.0, 0.5, -0.5))
            box(bm, (x + rnd.uniform(-0.2, 0.2), -1.08, z + h * 0.5), (0.22, 0.5, h), M.CLIFF, Matrix.Rotation(ang, 3, "Y"))
            if rnd.random() < 0.6:
                box(bm, (x, -1.08, z + h), (0.8, 0.5, 0.2), M.CLIFF, I)
            z += h + 0.55
    for k in range(6):
        a = k * math.pi / 3 + rnd.uniform(-0.2, 0.2)
        d = rnd.uniform(3.8, 4.6)
        chunk(bm, (math.cos(a) * d, math.sin(a) * d, -0.45), (3.4, 2.8, 0.7), rnd, M.STONE_OLD, n=12, block=0.6, rot=a)
    return []


def cristais(bm, rnd):
    """4 — monte de pedra escura com cachos de cristais azuis e âmbar"""
    for k, (x, y, s, h) in enumerate(((0, 0.5, 7, 8), (-3.6, -1, 5, 5), (3.4, -1.4, 5, 5.5), (0.6, -3.4, 4, 3.4), (-2, 3, 4.5, 5))):
        chunk(bm, (x, y, -0.5), (s, s * 0.9, h), rnd, M.ROCK_DARK, n=16, block=0.4)
    pebbles(bm, rnd, 3, 6, mat=M.ROCK_DARK)
    for (bx, by, bz, mat, n, L) in ((-3.8, -1.6, 4.0, M.CRYSTAL, 4, 4.2), (2.8, 1.2, 7.0, M.CRYSTAL, 3, 3.2),
                                    (2.6, -2.4, 4.2, M.CRYSTAL_AMBER, 4, 3.8), (-0.6, -3.6, 2.4, M.CRYSTAL_AMBER, 2, 1.8)):
        out = Vector((bx, by, 0)).normalized()
        for j in range(n):
            d = (out * rnd.uniform(0.3, 0.8) + UP + Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 0))).normalized()
            prism(bm, (bx, by, bz - 0.6), d, rnd.uniform(0.32, 0.5) * L / 3.5, L * rnd.uniform(0.6, 1.0), mat)
    return []


def lajes(bm, rnd):
    """5 — lajes chatas empilhadas, bordas irregulares"""
    z = -0.4
    for k in range(6):
        w = 10 - k * 1.0 + rnd.uniform(-0.6, 0.6)
        chunk(bm, (rnd.uniform(-0.9, 0.9), rnd.uniform(-0.7, 0.7), z), (w, w * 0.72, 1.35), rnd, M.ROCK, n=22, block=0.75,
              tilt=(rnd.uniform(-0.04, 0.04), rnd.uniform(-0.04, 0.04)))
        z += 1.15
    pebbles(bm, rnd, 3, 6, 0.5, 1.0)
    return []


def agulha(bm, rnd):
    """6 — agulha alta de pedra com blocos quebrados na base"""
    chunk(bm, (0, 0, -0.6), (5, 4.4, 18), rnd, M.ROCK, n=34, block=0.5, taper=0.82)
    chunk(bm, (1.6, -0.8, -0.5), (3.4, 3, 8), rnd, M.ROCK, n=16, block=0.45, taper=0.6, tilt=(0, 0.12))
    for k in range(6):
        a = k * 1.05 + rnd.uniform(-0.25, 0.25)
        s = rnd.uniform(1.8, 3.2)
        chunk(bm, (math.cos(a) * 3.6, math.sin(a) * 3.4, -0.5), (s, s * 0.9, s * rnd.uniform(0.8, 1.6)), rnd, M.ROCK, n=12, block=0.4,
              tilt=(rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2)))
    return []


def arco(bm, rnd):
    """7 — arco natural feito de blocos, topo com musgo"""
    for side in (-1, 1):
        z = -0.5
        for k in range(3):
            h = rnd.uniform(2.4, 3.0)
            chunk(bm, (side * (5.2 - k * 0.3) + rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), z), (3.8 - k * 0.3, 3.6, h), rnd, M.ROCK,
                  n=14, block=0.4, rot=rnd.uniform(-0.2, 0.2))
            z += h * 0.85
    for k, x in enumerate((-4.4, 0.0, 4.4)):
        chunk(bm, (x, 0, 6.6 + (0.6 if k == 1 else 0)), (5.2, 4.0, 2.8), rnd, M.ROCK, n=16, block=0.45, rot=rnd.uniform(-0.15, 0.15),
              tilt=(0, -0.18 * (k - 1)))
    pebbles(bm, rnd, 4, 6.5, 0.7, 1.4)
    return []


def calcamento(bm, rnd):
    """8 — calçamento de lajes arredondadas com frestas"""
    for i in range(-2, 2):
        for j in range(-1, 2):
            x = i * 3.4 + (j % 2) * 1.7 + 1.0 + rnd.uniform(-0.3, 0.3)
            y = j * 3.0 + rnd.uniform(-0.3, 0.3)
            chunk(bm, (x, y, -0.35), (rnd.uniform(2.6, 3.3), rnd.uniform(2.2, 2.8), 0.7), rnd, M.STONE_OLD, n=16, block=0.85)
    return []


def balanco(bm, rnd):
    """9 — laje grande em balanço sobre pedras (abrigo), musgo pendurado na beirada"""
    chunk(bm, (0, 0.4, 5.2), (15, 9, 3.0), rnd, M.ROCK, n=34, block=0.45, rot=0.05, tilt=(0.05, -0.04))
    chunk(bm, (-4.8, 1.6, -0.5), (5, 5.4, 6.2), rnd, M.ROCK, n=18, block=0.5)
    chunk(bm, (4.6, 2.2, -0.5), (4.6, 4.6, 6.0), rnd, M.ROCK, n=18, block=0.5)
    chunk(bm, (0.2, 3.4, -0.5), (4, 3, 5.8), rnd, M.ROCK, n=14, block=0.5)
    pebbles(bm, rnd, 3, 7.5, 0.7, 1.3)
    moss = flora2.Mesh()
    for k in range(7):
        x = -6 + k * 2 + rnd.uniform(-0.4, 0.4)
        s = rnd.uniform(2.2, 3.6)
        base = Vector((x, -3.95, 5.7 - s))
        flora2.card(moss, base, UP, Vector((1, 0, 0)), s, "Musgo", base + Vector((0, 3, 0)), aspect=0.7)
    return [(moss, "FolhasB")]


def seixos(bm, rnd):
    """10 — seixos redondos de rio"""
    for k, (x, y, s, h) in enumerate(((0, 0.4, 7, 4.6), (-4.6, -1.2, 5, 3.4), (4.4, -0.6, 5.4, 3.4), (-1.2, -4, 4.4, 2.8),
                                      (2.6, -3.8, 3.4, 2.2), (-3.6, 3, 3.4, 2.4))):
        chunk(bm, (x, y, -0.6), (s, s * 0.82, h), rnd, M.ROCK_DARK, n=44, block=1.0)
    return []


def pilar(bm, rnd):
    """11 — pilar em ruínas: base em degraus, coluna de blocos e topo quebrado"""
    chunk(bm, (0, 0, -0.5), (7.4, 7.4, 1.4), rnd, M.STONE_OLD, n=14, block=0.25, rot=0.05)
    chunk(bm, (0, 0, 0.8), (5.6, 5.6, 1.3), rnd, M.STONE_OLD, n=14, block=0.25, rot=0.1)
    z = 2.0
    for k in range(3):
        h = rnd.uniform(2.8, 3.3)
        chunk(bm, (rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), z), (3.4, 3.4, h), rnd, M.STONE_OLD, n=14, block=0.25,
              rot=rnd.uniform(-0.1, 0.1))
        z += h - 0.1
    chunk(bm, (-0.6, 0.2, z), (2.2, 3.0, 2.6), rnd, M.STONE_OLD, n=12, block=0.3, rot=0.1, tilt=(0, 0.08))
    chunk(bm, (0.9, -0.2, z), (1.4, 2.6, 1.4), rnd, M.STONE_OLD, n=10, block=0.3, rot=0.1)
    for k in range(4):
        a = rnd.uniform(0, 2 * math.pi)
        chunk(bm, (math.cos(a) * 5.2, math.sin(a) * 5.2, -0.5), (2.6, 2.0, 1.8), rnd, M.STONE_OLD, n=12, block=0.3,
              tilt=(rnd.uniform(-0.25, 0.25), rnd.uniform(-0.25, 0.25)))
    return []


def raizes(bm, rnd):
    """12 — pedras abraçadas por raízes (tubos contínuos que seguem a superfície e entram no chão)"""
    chunk(bm, (0, 0, -0.6), (8.6, 8, 7.6), rnd, M.ROCK, n=30, block=0.8)
    chunk(bm, (-4.6, -1.4, -0.5), (5, 5, 4.6), rnd, M.ROCK, n=20, block=0.75)
    chunk(bm, (4.4, -1.8, -0.5), (4.6, 4.4, 4.0), rnd, M.ROCK, n=20, block=0.75)
    roots = flora2.Mesh()
    c = Vector((0, 0, 2.6))
    from mathutils.bvhtree import BVHTree
    bm.faces.ensure_lookup_table()
    bvh = BVHTree.FromBMesh(bm)

    def on_rock(a, th, R, lift=0.45):
        """ponto na superfície da pedra na direção (a, th) a partir de c (raio-casting de fora para dentro)"""
        d = Vector((math.sin(th) * math.cos(a), math.sin(th) * math.sin(a), math.cos(th)))
        hit = bvh.ray_cast(c + d * 30, -d)
        if hit[0] is None:
            return c + d * R
        return hit[0] + hit[1] * lift

    # raiz-mãe grossa: sai do chão atrás e sobe até o topo de trás (como de uma árvore vizinha)
    back = math.pi / 2 + 0.4
    src = [Vector((math.cos(back) * 9.5, math.sin(back) * 9.5, -0.4)), Vector((math.cos(back) * 7.2, math.sin(back) * 7.2, 1.4)),
           on_rock(back, 1.05, 5.4), on_rock(back, 0.55, 5.2)]
    flora2.tube(roots, src, [1.0, 0.95, 0.85, 0.75], sides=7, rep_studs=6)
    # raízes que descem por cima das pedras para a frente e os lados
    ends = (-math.pi / 2 - 1.3, -math.pi / 2 - 0.5, -math.pi / 2 + 0.2, -math.pi / 2 + 0.9, 0.3)
    for k, a_end in enumerate(ends):
        a_start = back + rnd.uniform(-0.3, 0.3)
        da = (a_end - a_start + math.pi) % (2 * math.pi) - math.pi
        pts, rad = [], []
        n = 12
        wig = rnd.uniform(0, 6)
        r0 = rnd.uniform(0.5, 0.7)
        for i in range(n):
            t = i / (n - 1)
            th = 0.45 + t * 1.5  # passa pelo topo e desce pela lateral
            aa = a_start + da * t + math.sin(t * 6 + wig) * 0.12
            r = r0 * (1 - t * 0.55)
            pts.append(on_rock(aa, th, 5.0, lift=r * 0.6))
            rad.append(r)
        end = pts[-1]
        flat = Vector((end.x, end.y, 0)).normalized()
        pts.append(Vector((end.x, end.y, 0.1)) + flat * 1.0)
        pts.append(Vector((end.x, end.y, -0.35)) + flat * 2.4)
        rad += [r * 0.7, 0.1]
        flora2.tube(roots, pts, rad, sides=6, rep_studs=6)
    return [(roots, "CascaCarvalho")]


SHAPES = {
    "Rochedo": (rochedo, 0.4), "Penhasco": (penhasco, 0.2), "Runica": (runica, 0.15), "Cristais": (cristais, 0.0),
    "Lajes": (lajes, 0.2), "Agulha": (agulha, 0.2), "Arco": (arco, 0.3), "Calcamento": (calcamento, 0.15),
    "Balanco": (balanco, 0.35), "Seixos": (seixos, 0.3), "Pilar": (pilar, 0.15), "Raizes": (raizes, 0.25),
}
