"""vila_kit — monta as construções da vila com UV em escala de studs, um material (= uma textura de
vila_tex) por balde. Cada balde vira um objeto "<Prefixo>__<Material>" (um MeshPart no Roblox).

Coordenadas em studs, Z para cima. As UVs são calculadas nas coordenadas LOCAIS da construção, então
cópias giradas/posicionadas (Kit(origin, yaw)) ficam com a textura igual.
"""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

# studs por repetição da textura
TILE = {
    "Telhado": 9.0, "Pedra": 9.0, "Calcamento": 14.0, "Reboco": 8.0, "Madeira": 6.0, "Tabuas": 5.0,
    "Terra": 12.0, "Musgo": 4.0, "Ferro": 3.0, "Flores": 2.5, "Ervas": 2.0, "Agua": 4.0,
    "Carvao": 2.0, "Brasa": 2.0, "Cantaria": 11.0, "Bronze": 3.0, "Cobre": 8.0, "Runa": 2.0,
    "LonaVermelha": 7.0, "LonaAzul": 7.0, "LonaVerde": 7.0, "LonaAmarela": 7.0, "Folhas": 5.0, "Fruta": 1.0,
    "Celeiro": 6.0, "Feno": 3.0, "Couve": 2.5, "Paralelepipedo": 10.0,
}
GRAIN = {"Madeira", "Tabuas"}  # veio ao longo do lado mais comprido da peça
KEEP_UV = {"Telhado", "Lenha"}  # UVs presas à geometria (fileiras de telha, topo de tora): escalam junto
UNIT = {"Janela", "Luz", "Vitral", "Rosacea", "Relogio", "Estandarte", "Brasao", "Guilda", "Selo", "Entalhe"}  # a face inteira = a imagem inteira (0–1)
ROUGH = {"Ferro": 0.5, "Janela": 0.25, "Luz": 0.3, "Vitral": 0.2, "Bronze": 0.45, "Cobre": 0.5}

_materials = {}


def material(name, tex_paths):
    if name in _materials:
        return _materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = ROUGH.get(name, 0.9)
    path = tex_paths.get(name)
    if path:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(path, check_existing=True)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if name in ("Luz", "Brasa", "Runa"):
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 3.0
    else:
        bsdf.inputs["Base Color"].default_value = (0.5, 0.5, 0.5, 1)
    _materials[name] = mat
    return mat


def _newell(pts):
    n = Vector((0, 0, 0))
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        n.x += (a.y - b.y) * (a.z + b.z)
        n.y += (a.z - b.z) * (a.x + b.x)
        n.z += (a.x - b.x) * (a.y + b.y)
    return n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))


def planar_uv(pts, tile):
    """Projeção no plano da face: u na horizontal, v subindo (paredes e telhado: v sobe a rampa)."""
    n = _newell(pts)
    if abs(n.z) > 0.95:
        t, b = Vector((1, 0, 0)), Vector((0, 1, 0))
    else:
        t = Vector((0, 0, 1)).cross(n).normalized()
        b = n.cross(t).normalized()
    return [(p.dot(t) / tile, p.dot(b) / tile) for p in pts]


class Kit:
    def __init__(self, prefix, tex_paths, origin=(0, 0, 0), yaw=0.0, seed=1, scale=1.0):
        self.prefix = prefix
        self.scale = scale  # escala da construção: aplicada antes das UVs (texturas mantêm o tamanho)
        self.tex = tex_paths
        self.M = Matrix.Translation(Vector(origin)) @ Matrix.Rotation(yaw, 4, "Z")
        self.buckets = {}
        self.rnd = random.Random(seed)
        self.markers = []  # (nome, posição local)

    def _bucket(self, mat):
        if mat not in self.buckets:
            bm = bmesh.new()
            self.buckets[mat] = (bm, bm.loops.layers.uv.new("UVMap"))
        return self.buckets[mat]

    def face(self, mat, pts, uvs=None):
        """pts em coordenadas locais (Vector). uvs opcional; senão planar/unit."""
        bm, uvl = self._bucket(mat)
        sc = self.scale
        if sc != 1.0:
            pts = [Vector(p) * sc for p in pts]
            if uvs is not None and mat not in UNIT and mat not in KEEP_UV:
                uvs = [(u * sc, v * sc) for (u, v) in uvs]
        if uvs is None:
            if mat in UNIT:
                uvs = [(0, 0), (1, 0), (1, 1), (0, 1)][: len(pts)]
            else:
                uvs = planar_uv(pts, TILE.get(mat, 6.0))
        vs = [bm.verts.new(self.M @ p) for p in pts]
        try:
            f = bm.faces.new(vs)
        except ValueError:
            return
        for loop, uv in zip(f.loops, uvs):
            loop[uvl].uv = uv

    # ---- primitivas ------------------------------------------------------------------------------
    def box(self, c, size, mat, rot=None, base=True, uv=None):
        """Caixa. c = centro da base (base=True) ou centro. rot = Matrix 3×3 local. uv(lp, eixo)→(u, v)."""
        R = rot if rot is not None else Matrix.Identity(3)
        sx, sy, sz = size
        z0 = 0.0 if base else -sz / 2
        L = [Vector((-sx / 2, -sy / 2, z0)), Vector((sx / 2, -sy / 2, z0)), Vector((sx / 2, sy / 2, z0)),
             Vector((-sx / 2, sy / 2, z0))]
        L += [Vector((p.x, p.y, z0 + sz)) for p in L[:4]]
        quads = (((0, 3, 2, 1), 2), ((4, 5, 6, 7), 2), ((0, 1, 5, 4), 1), ((1, 2, 6, 5), 0), ((2, 3, 7, 6), 1),
                 ((3, 0, 4, 7), 0))
        C = Vector(c)
        off = Vector((self.rnd.random() * 3, self.rnd.random() * 3))
        for q, axis in quads:
            lp = [L[i] for i in q]
            wp = [C + R @ p for p in lp]
            dims = (sx, sy, sz)
            a, b = [k for k in range(3) if k != axis]  # b é z quando a face é de pé
            if uv is not None:
                uvs = [uv(p, axis) for p in lp]
            elif mat in UNIT:
                def lo(k):
                    return z0 if k == 2 else -dims[k] / 2
                uvs = [((p[a] - lo(a)) / dims[a], (p[b] - lo(b)) / dims[b]) for p in lp]
            elif mat in GRAIN:
                if dims[b] > dims[a]:
                    a, b = b, a
                t = TILE.get(mat, 6.0)
                uvs = [(p[a] / t + off.x, p[b] / t + off.y) for p in lp]
            else:
                uvs = None
            self.face(mat, wp, uvs)

    def beam(self, a, b, w, h, mat, up=None):
        """Viga de seção w×h entre os pontos a e b (centros das pontas)."""
        a, b = Vector(a), Vector(b)
        d = b - a
        L = d.length
        x = d.normalized()
        up = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(x.z) < 0.95 else Vector((0, 1, 0)))
        y = up.cross(x).normalized()
        z = x.cross(y).normalized()
        R = Matrix((x, y, z)).transposed()
        self.box((a + b) / 2, (L, w, h), mat, rot=R, base=False)

    def extrude(self, pts, vec, mat, cap_mat=None):
        """Prisma: polígono pts (local) varrido por vec. Tampas com cap_mat (ou mat)."""
        pts = [Vector(p) for p in pts]
        vec = Vector(vec)
        if _newell(pts).dot(vec) > 0:
            pts = pts[::-1]
        top = [p + vec for p in pts]
        self.face(cap_mat or mat, pts)
        self.face(cap_mat or mat, top[::-1])
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            self.face(mat, [pts[i], pts[j], top[j], top[i]])

    def cyl(self, c, r, h, n, mat, cap_mat=None, rot=None, r2=None):
        """Cilindro (ou tronco de cone com r2) ao longo do eixo z local."""
        R = rot if rot is not None else Matrix.Identity(3)
        C = Vector(c)
        r2 = r if r2 is None else r2
        t = TILE.get(mat, 6.0)
        bot = [Vector((math.cos(2 * math.pi * i / n) * r, math.sin(2 * math.pi * i / n) * r, 0)) for i in range(n)]
        top = [Vector((math.cos(2 * math.pi * i / n) * r2, math.sin(2 * math.pi * i / n) * r2, h)) for i in range(n)]
        circ = 2 * math.pi * r
        for i in range(n):
            j = (i + 1) % n
            u0, u1 = i / n * circ / t, (i + 1) / n * circ / t
            if mat in GRAIN:
                uvs = [(0, u0), (0, u1), (h / t, u1), (h / t, u0)]
            else:
                uvs = [(u0, 0), (u1, 0), (u1, h / t), (u0, h / t)]
            self.face(mat, [C + R @ bot[i], C + R @ bot[j], C + R @ top[j], C + R @ top[i]], uvs)
        cm = cap_mat or mat
        for ring, flip in ((bot, True), (top, False)):
            pts = [C + R @ p for p in ring]
            if cm in ("Lenha",):
                uvs = [(0.5 + 0.5 * math.cos(2 * math.pi * i / n), 0.5 + 0.5 * math.sin(2 * math.pi * i / n)) for i in range(n)]
            else:
                uvs = None
            if flip:
                pts = pts[::-1]
                uvs = uvs[::-1] if uvs else None
            self.face(cm, pts, uvs)

    def blob(self, c, rx, ry, rz, mat, n=7, seed=None):
        """Tufo/moita achatado: anel de base, anel do meio e topo (low-poly, irregular)."""
        rnd = random.Random(seed) if seed is not None else self.rnd
        C = Vector(c)
        ring0 = []
        ring1 = []
        for i in range(n):
            a = 2 * math.pi * i / n + rnd.uniform(-0.2, 0.2)
            k = rnd.uniform(0.8, 1.15)
            ring0.append(C + Vector((math.cos(a) * rx * k, math.sin(a) * ry * k, 0)))
            ring1.append(C + Vector((math.cos(a) * rx * k * 0.7, math.sin(a) * ry * k * 0.7, rz * rnd.uniform(0.6, 0.85))))
        tip = C + Vector((rnd.uniform(-0.2, 0.2) * rx, rnd.uniform(-0.2, 0.2) * ry, rz))
        for i in range(n):
            j = (i + 1) % n
            self.face(mat, [ring0[i], ring0[j], ring1[j], ring1[i]])
            self.face(mat, [ring1[i], ring1[j], tip])

    def marker(self, name, p):
        self.markers.append((name, Vector(p)))

    # ---- saída -----------------------------------------------------------------------------------
    def finish(self, collection):
        objs = []
        for mat, (bm, _) in self.buckets.items():
            me = bpy.data.meshes.new(f"{self.prefix}__{mat}")
            bm.to_mesh(me)
            bm.free()
            me.materials.append(material(mat, self.tex))
            ob = bpy.data.objects.new(f"{self.prefix}__{mat}", me)
            collection.objects.link(ob)
            objs.append(ob)
        seen = {}
        for name, p in self.markers:
            seen[name] = seen.get(name, 0) + 1
            if seen[name] > 1:  # nomes únicos: Fumaca, Fumaca2, Fumaca3...
                name = f"{name}{seen[name]}"
            me = bpy.data.meshes.new(f"{self.prefix}__FX_{name}")
            bm = bmesh.new()
            bmesh.ops.create_cube(bm, size=0.6, matrix=self.M @ Matrix.Translation(p * self.scale))
            bm.to_mesh(me)
            bm.free()
            me.materials.append(material("FX", {}))
            ob = bpy.data.objects.new(f"{self.prefix}__FX_{name}", me)
            ob.hide_render = True
            collection.objects.link(ob)
            objs.append(ob)
        self.buckets = {}
        return objs


def tri_count(objs):
    t = 0
    for ob in objs:
        for p in ob.data.polygons:
            t += len(p.vertices) - 2
    return t
