"""flora2 — flora nova no estilo "after" das referências (vídeos da NorrowStudios + folhas de 9 árvores e
12 pedras do usuário): copas de CARTÕES de folha pintados (flora_tex.py), troncos/galhos/raízes como tubos
com casca pintada, pedras chanfradas com textura ÚNICA assada (topo claro, laterais azuladas, rachaduras,
brilho nas quinas, musgo/grama no topo).

Cada modelo vira objetos separados por material (nome "<Modelo>__<Material>"), prontos para o FBX:
  <Modelo>__Casca*  tubos (textura de casca repetindo)
  <Modelo>__Folhas* cartões (atlas FolhasA/FolhasB com alfa; normais apontando para fora da copa)
  <Modelo>__Pedra   pedra com textura própria assada (assets/flora/tex/Pedra_<Modelo>.png)

  build(nome, x, y) → lista de objetos     (nomes em MODELS)
Prévia: blender/flora2_preview.py.
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(ROOT, "assets", "flora", "tex")
UP = Vector((0, 0, 1))

# casa de cada cartão no atlas: (atlas, coluna, linha a partir de cima) — igual a flora_tex.ATLAS
CARD = {
    "Carvalho": ("FolhasA", 0, 0), "Outono": ("FolhasA", 1, 0), "Cerejeira": ("FolhasA", 0, 1), "Pinheiro": ("FolhasA", 1, 1),
    "Salgueiro": ("FolhasB", 0, 0), "Arbusto": ("FolhasB", 1, 0), "Grama": ("FolhasB", 0, 1), "Musgo": ("FolhasB", 1, 1),
}


# ---------------------------------------------------------------------------------------------
# materiais
# ---------------------------------------------------------------------------------------------
def image(name):
    img = bpy.data.images.get(name + ".png")
    if img is None:
        img = bpy.data.images.load(os.path.join(TEX, name + ".png"))
    return img


def tex_material(name, alpha=False):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = nt.nodes.new("ShaderNodeTexImage")
    tx.image = image(name)
    nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.9
    if alpha:
        nt.links.new(tx.outputs["Alpha"], bsdf.inputs["Alpha"])
    return mat


# ---------------------------------------------------------------------------------------------
# malha com UV
# ---------------------------------------------------------------------------------------------
class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.vnorm = []  # (vert, normal) para normais personalizadas

    def face(self, pts, uvs, normals=None):
        vs = [self.bm.verts.new(p) for p in pts]
        try:
            f = self.bm.faces.new(vs)
        except ValueError:
            return None
        for loop, uv in zip(f.loops, uvs):
            loop[self.uv].uv = uv
        if normals:
            for v, n in zip(vs, normals):
                self.vnorm.append((v, n))
        return f

    def finish(self, name, mat, coll, custom_normals=False):
        bm = self.bm
        if not bm.faces:
            bm.free()
            return None
        mesh = bpy.data.meshes.new(name)
        normals = None
        if custom_normals:
            bm.verts.index_update()
            normals = [Vector((0, 0, 1))] * len(bm.verts)
            for v, n in self.vnorm:
                normals[v.index] = n
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(mat)
        if custom_normals and normals:
            mesh.normals_split_custom_set_from_vertices([tuple(n.normalized()) for n in normals])
        else:
            for p in mesh.polygons:
                p.use_smooth = True
        obj = bpy.data.objects.new(name, mesh)
        coll.objects.link(obj)
        return obj


def tube(m, pts, radii, sides=7, rep_studs=7.0):
    """tubo pelos pontos (raio por ponto), UV: u em volta, v ao longo (casca 512×1024 → 1 v = 2 u)"""
    n = len(pts)
    frames = []
    prev_side = None
    for i in range(n):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        t = (b - a).normalized()
        side = t.cross(UP) if abs(t.dot(UP)) < 0.95 else t.cross(Vector((1, 0, 0)))
        if prev_side is not None and side.dot(prev_side) < 0:
            side = -side
        side.normalize()
        prev_side = side
        frames.append((t, side, t.cross(side).normalized()))
    circ = 2 * math.pi * max(radii)
    urep = max(1, round(circ / rep_studs))
    rings = []
    acc = 0.0
    for i in range(n):
        if i:
            acc += (pts[i] - pts[i - 1]).length
        t, s1, s2 = frames[i]
        ring = []
        for k in range(sides + 1):
            ang = 2 * math.pi * k / sides
            off = (s1 * math.cos(ang) + s2 * math.sin(ang)) * radii[i]
            ring.append((pts[i] + off, (k / sides * urep, acc / (rep_studs * 2)), off.normalized()))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            a, b, c, d = rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]
            m.face([a[0], b[0], c[0], d[0]], [a[1], b[1], c[1], d[1]])


def card(m, base, up_dir, width_dir, size, kind, center, aspect=1.0, flip=False):
    """cartão de folhagem: 'pé' em base, cresce para up_dir; normais saindo de center (copa macia)"""
    _, col, row = CARD[kind]
    u0, u1 = col * 0.5, col * 0.5 + 0.5
    v0, v1 = 1 - (row + 1) * 0.5, 1 - row * 0.5
    if flip:
        u0, u1 = u1, u0
    hw = width_dir * (size * aspect * 0.5)
    top = up_dir * size
    pts = [base - hw, base + hw, base + hw + top, base - hw + top]
    uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    nrm = [((p - center).normalized() + UP * 0.35).normalized() for p in pts]
    m.face(pts, uvs, nrm)
    # verso (o Roblox desenha um lado só)
    m.face(pts[::-1], uvs[::-1], nrm[::-1])


def clump(m, c, r, kind, rnd, n, size, flat=1.0, droop=0.0, center=None):
    """tufo de cartões em volta de c (raio r); flat < 1 achata (camadas horizontais como no vídeo)"""
    center = center if center is not None else c
    for _ in range(n):
        while True:
            d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
            if d.length <= 1:
                break
        p = c + Vector((d.x * r, d.y * r, d.z * r * flat))
        out = (p - c)
        out = out.normalized() if out.length > 1e-3 else UP.copy()
        up_dir = (out * 0.8 + UP * (0.55 - droop)).normalized()
        w = up_dir.cross(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.3))))
        if w.length < 1e-3:
            w = up_dir.cross(Vector((1, 0, 0)))
        w.normalize()
        s = size * rnd.uniform(0.8, 1.2)
        card(m, p - up_dir * s * 0.35, up_dir, w, s, kind, center, flip=rnd.random() < 0.5)


def curve_path(a, b, n, rnd, wob):
    pts = []
    for i in range(n):
        t = i / (n - 1)
        p = a.lerp(b, t)
        if 0 < i < n - 1:
            p += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.3))) * wob
        pts.append(p)
    return pts


def grass_ring(m, x, y, z, rnd, n, rad, size):
    for _ in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(rad * 0.55, rad)
        p = Vector((x + math.cos(a) * d, y + math.sin(a) * d, z - 0.2))
        for k in range(2):
            ang = a + k * math.pi / 2 + rnd.uniform(-0.3, 0.3)
            w = Vector((math.cos(ang), math.sin(ang), 0))
            s = size * rnd.uniform(0.7, 1.2)
            card(m, p, (UP + w.cross(UP) * 0.15).normalized(), w, s, "Grama", p - UP * 3, aspect=1.0)


# ---------------------------------------------------------------------------------------------
# árvores
# ---------------------------------------------------------------------------------------------
def trunk_roots(bark, x, y, r, rnd, n=6, length=6.0):
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        L = length * rnd.uniform(0.7, 1.3)
        p0 = Vector((x, y, 1.6)) + d * r * 0.4
        p1 = Vector((x, y, 0.6)) + d * (r + L * 0.35)
        p2 = Vector((x, y, -0.1)) + d * (r + L * 0.75) + d.cross(UP) * rnd.uniform(-1, 1)
        p3 = Vector((x, y, -0.5)) + d * (r + L)
        tube(bark, [p0, p1, p2, p3], [r * 0.55, r * 0.38, r * 0.22, r * 0.06], sides=5)


def branch_tree(bark, leaves, x, y, rnd, H, R, kind, n_br, br_len, clump_r, clump_n, card_s, flat=1.0,
                lean=0.15, crown_from=0.45, rise=0.55, sub=2, droop=0.0, top_clump=True):
    base = Vector((x, y, 0))
    top = base + Vector((rnd.uniform(-1, 1) * H * lean, rnd.uniform(-1, 1) * H * lean, H))
    trunk = curve_path(base - UP * 0.5, top, 7, rnd, H * 0.05)
    tube(bark, trunk, [R * (1 - 0.8 * i / 6) + R * 0.25 * (i == 0) for i in range(7)], sides=8)
    trunk_roots(bark, x, y, R, rnd, n=5, length=R * 2.0)
    crown_c = base.lerp(top, 0.82)
    tips = []
    for b in range(n_br):
        t = crown_from + (1 - crown_from) * (b + rnd.uniform(0, 0.8)) / n_br
        i = min(int(t * 6), 5)
        f = t * 6 - i
        p = trunk[i].lerp(trunk[i + 1], f)
        a = b * 2.4 + rnd.uniform(-0.4, 0.4)
        d = Vector((math.cos(a), math.sin(a), rise + rnd.uniform(-0.15, 0.2))).normalized()
        L = br_len * rnd.uniform(0.75, 1.15) * (1.15 - t * 0.4)
        e = p + d * L
        path = curve_path(p, e, 4, rnd, L * 0.08)
        r0 = R * (0.55 - 0.25 * t)
        tube(bark, path, [r0, r0 * 0.7, r0 * 0.45, r0 * 0.25], sides=5)
        tips.append(e)
        for s in range(sub):  # galhinhos
            q = path[1 + s % 2]
            a2 = a + rnd.choice((-1, 1)) * rnd.uniform(0.6, 1.1)
            d2 = Vector((math.cos(a2), math.sin(a2), rise + 0.2)).normalized()
            e2 = q + d2 * L * 0.5
            tube(bark, [q, q.lerp(e2, 0.5) + UP * 0.3, e2], [r0 * 0.4, r0 * 0.25, r0 * 0.12], sides=4)
            tips.append(e2)
    if top_clump:
        tips.append(top + UP * 1.0)
    if kind:
        for e in tips:
            clump(leaves, e, clump_r * rnd.uniform(0.85, 1.15), kind, rnd, clump_n, card_s, flat=flat, droop=droop, center=crown_c)
    return crown_c, tips


def tree_oak(name, x, y, rnd, s=1.0):
    """carvalho de copa larga em camadas (o 'after' verde do vídeo)"""
    bark, leaves = Mesh(), Mesh()
    branch_tree(bark, leaves, x, y, rnd, H=22 * s, R=2.2 * s, kind="Carvalho", n_br=7, br_len=13 * s, clump_r=6.5 * s,
                clump_n=12, card_s=8.5 * s, flat=0.45, rise=0.35)
    return bark, "CascaCarvalho", leaves, "FolhasA"


def tree_autumn(name, x, y, rnd, s=1.0):
    """bordo de outono cheio (o 'after' laranja do vídeo)"""
    bark, leaves = Mesh(), Mesh()
    branch_tree(bark, leaves, x, y, rnd, H=24 * s, R=1.5 * s, kind="Outono", n_br=9, br_len=8 * s, clump_r=6 * s,
                clump_n=13, card_s=8 * s, flat=0.85, rise=0.7, crown_from=0.3, lean=0.05)
    return bark, "CascaBetula", leaves, "FolhasA"


def tree_cherry(name, x, y, rnd, s=1.0):
    bark, leaves = Mesh(), Mesh()
    branch_tree(bark, leaves, x, y, rnd, H=17 * s, R=2.0 * s, kind="Cerejeira", n_br=6, br_len=11 * s, clump_r=6 * s,
                clump_n=13, card_s=8 * s, flat=0.7, rise=0.45, lean=0.18)
    return bark, "CascaCipreste", leaves, "FolhasA"


def tree_pine(name, x, y, rnd, s=1.0):
    """pinheiro: tronco reto, andares de cartões de agulhas caindo um pouco"""
    bark, leaves = Mesh(), Mesh()
    H, R = 32 * s, 1.5 * s
    base = Vector((x, y, 0))
    top = base + UP * H
    tube(bark, curve_path(base - UP * 0.5, top, 6, rnd, 0.3), [R * (1 - 0.85 * i / 5) for i in range(6)], sides=7)
    trunk_roots(bark, x, y, R, rnd, n=4, length=R * 2.5)
    tiers = 9
    for t in range(tiers):
        h = H * (0.22 + 0.78 * t / tiers)
        rad = (1 - t / tiers) * 9 * s + 2 * s
        c = base + UP * h
        k = max(7, int(14 * (1 - t / tiers)) + 6)
        for j in range(k):
            a = 2 * math.pi * j / k + rnd.uniform(-0.2, 0.2) + t
            for tilt in (-0.35, 0.05):  # duas camadas por andar: uma caída, outra quase reta
                d = Vector((math.cos(a), math.sin(a), tilt)).normalized()
                w = (d.cross(UP).normalized() * 0.85 + UP * 0.15 * (tilt > 0)).normalized()
                card(leaves, c + d * rad * 0.05 + UP * (tilt > 0) * 1.2, (d * 0.9 + UP * 0.2).normalized(), w,
                     rad * 1.05 + 2 * s, "Pinheiro", base + UP * (h + 3), aspect=1.25)
    card(leaves, top - UP * 3 * s, UP, Vector((1, 0, 0)), 7 * s, "Pinheiro", top - UP * 6)
    card(leaves, top - UP * 3 * s, UP, Vector((0, 1, 0)), 7 * s, "Pinheiro", top - UP * 6)
    return bark, "CascaCipreste", leaves, "FolhasA"


def bush(name, x, y, rnd, s=1.0):
    """arbusto de samambaia (vídeo 1): cartões em leque saindo do chão"""
    leaves = Mesh()
    c = Vector((x, y, 0))
    for k in range(16):
        a = 2 * math.pi * k / 16 + rnd.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0))
        up_dir = (d * rnd.uniform(0.4, 0.9) + UP).normalized()
        card(leaves, c + d * rnd.uniform(0, 1.8) * s - UP * 0.3, up_dir, d.cross(UP).normalized(), 9 * s * rnd.uniform(0.85, 1.15),
             "Arbusto", c - UP * 2)
    for k in range(6):  # miolo alto
        a = rnd.uniform(0, 2 * math.pi)
        w = Vector((math.cos(a), math.sin(a), 0))
        card(leaves, c + UP * 1.5, (UP + w * 0.2).normalized(), w.cross(UP).normalized(), 8 * s, "Arbusto", c - UP * 2)
    return None, None, leaves, "FolhasB"


def grass_tuft(name, x, y, rnd, s=1.0):
    leaves = Mesh()
    grass_ring(leaves, x, y, 0.2, rnd, 7, 1.6 * s, 3.2 * s)
    return None, None, leaves, "FolhasB"



TREES = {"Carvalho": tree_oak, "Outono": tree_autumn, "Cerejeira": tree_cherry, "Pinheiro": tree_pine}
PLANTS = {"Arbusto": bush, "Grama": grass_tuft}
MODELS = list(TREES) + list(PLANTS)

def build(name, x, y, coll, seed=7, s=1.0):
    """monta o modelo; cada parte vira um objeto "<Modelo>__<Material>" """
    import flora_trees2  # árvores do print (salgueiro, bonsai, ancestral, morta, cipreste)

    rnd = random.Random(seed)
    if name in flora_trees2.TREES:
        parts = flora_trees2.TREES[name](x, y, rnd, s)
    else:
        fn = TREES.get(name) or PLANTS[name]
        bark, bark_mat, leaves, leaf_mat = fn(name, x, y, rnd, s)
        parts = [(bark, bark_mat), (leaves, leaf_mat)] if bark else [(leaves, leaf_mat)]
    if name not in PLANTS:
        g = Mesh()
        grass_ring(g, x, y, 0.2, rnd, 6, 5 * s, 2.6 * s)
        parts.append((g, "FolhasB"))
    objs, seen = [], {}
    for mesh, mat in parts:
        k = seen[mat] = seen.get(mat, 0) + 1
        cards = mat.startswith("Folhas")
        objs.append(mesh.finish("%s__%s%s" % (name, mat, "" if k == 1 else "_%d" % k), tex_material(mat, cards), coll, cards))
    return [o for o in objs if o]
