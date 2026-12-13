# Copiado (só leitura) de Mage-Legends/blender/mlkit.py em 2026-12-13 — kit de modelagem procedural.
"""
mlkit — kit de modelagem procedural do Mage Legends para o Blender (bpy).

Tudo é escrito em COORDENADAS DO ROBLOX (X direita, Y cima, -Z frente) e convertido
para o Blender (Z cima). Na exportação FBX (Y up, -Z forward) volta a ficar igual ao Roblox.

Cada criatura/efeito é um Asset: um conjunto de peças (objetos de malha) com nome
"<Asset>__<Peça>", mais 3 cubinhos de referência (RootRef, UpRef, FwdRef) que o jogo usa
para descobrir posição, rotação e escala depois da importação no Roblox Studio.
"""
import bpy
import bmesh
import math
import os
from mathutils import Vector, Matrix, Euler

# ---------------------------------------------------------------------------
# Conversão Roblox <-> Blender
# ---------------------------------------------------------------------------
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # rb -> bl
CI = C.inverted()


def V(x, y=None, z=None):
    """Vetor Roblox -> Blender."""
    if y is None:
        x, y, z = x
    return Vector((x, -z, y))


def R(rx=0.0, ry=0.0, rz=0.0):
    """Rotação Roblox (graus, ordem CFrame.Angles = X depois Y depois Z) -> matriz Blender 3x3."""
    m = (Matrix.Rotation(math.radians(rx), 3, "X") @ Matrix.Rotation(math.radians(ry), 3, "Y")
         @ Matrix.Rotation(math.radians(rz), 3, "Z"))
    return C @ m @ CI


def lerp(a, b, t):
    return a + (b - a) * t


def rgb(r, g, b):
    return (r, g, b)


def shade(c, f):
    """f<0 escurece, f>0 clareia."""
    if f < 0:
        return tuple(int(v * (1 + f)) for v in c)
    return tuple(int(v + (255 - v) * f) for v in c)


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _obj_from_bm(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return _link(bpy.data.objects.new(name, me))


def apply_mods(obj):
    """Aplica todos os modificadores (via depsgraph, sem bpy.ops)."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=False, depsgraph=dg)
    old = obj.data
    obj.modifiers.clear()
    obj.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)
    return obj


def smooth(obj, on=True):
    for p in obj.data.polygons:
        p.use_smooth = on
    return obj


def subsurf(obj, levels=1):
    m = obj.modifiers.new("ss", "SUBSURF")
    m.levels = levels
    m.render_levels = levels
    return apply_mods(obj)


def decimate(obj, max_tris):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    if tris > max_tris:
        m = obj.modifiers.new("dec", "DECIMATE")
        m.ratio = max_tris / tris
        apply_mods(obj)
    return obj


_tex_cache = {}


def displace(obj, strength=0.05, size=0.4, kind="CLOUDS", seed=0):
    key = (kind, size, seed)
    tex = _tex_cache.get(key)
    if tex is None:
        tex = bpy.data.textures.new(f"tex_{kind}_{size}_{seed}", kind)
        if kind in ("CLOUDS", "VORONOI", "MUSGRAVE"):
            tex.noise_scale = size
        if kind == "CLOUDS":
            tex.noise_depth = 2
        _tex_cache[key] = tex
    m = obj.modifiers.new("disp", "DISPLACE")
    m.texture = tex
    m.strength = strength
    m.mid_level = 0.5
    m.texture_coords = "GLOBAL"
    return apply_mods(obj)


def join(name, objs):
    objs = [o for o in objs if o is not None]
    bm = bmesh.new()
    for o in objs:
        tmp = o.data.copy()
        tmp.transform(o.matrix_world)
        bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    for o in objs:
        me = o.data
        bpy.data.objects.remove(o)
        if me.users == 0:
            bpy.data.meshes.remove(me)
    out = _obj_from_bm(name, bm)
    return out


def transform(obj, mat):
    obj.data.transform(mat)
    obj.data.update()
    return obj


def mirror_x(obj, name=None):
    """Cópia espelhada em X (Roblox X = Blender X)."""
    me = obj.data.copy()
    me.transform(Matrix.Scale(-1, 4, Vector((1, 0, 0))))
    me.flip_normals()
    o = _link(bpy.data.objects.new(name or obj.name + "_m", me))
    return o


# ---------------------------------------------------------------------------
# Primitivas
# ---------------------------------------------------------------------------
def ellipsoid(name, center, radii, rot=(0, 0, 0), seg=20, rings=12):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    rb = Matrix.Diagonal((radii[0], radii[2], radii[1], 1.0))  # rb (x,y,z) -> bl (x,z,y) escala
    m = Matrix.Translation(V(center)) @ R(*rot).to_4x4() @ rb
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return smooth(_obj_from_bm(name, bm))


def sphere(name, center, r, seg=16, rings=10):
    return ellipsoid(name, center, (r, r, r), seg=seg, rings=rings)


def box(name, center, size, rot=(0, 0, 0), bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.5)
    s = Matrix.Diagonal((size[0], size[2], size[1], 1.0))
    m = Matrix.Translation(V(center)) @ R(*rot).to_4x4() @ s
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    o = _obj_from_bm(name, bm)
    return smooth(o, bevel > 0)


def _frames(pts):
    """Referenciais com transporte paralelo ao longo de uma curva (pts em Blender)."""
    n = len(pts)
    tans = []
    for i in range(n):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        t = (b - a)
        tans.append(t.normalized() if t.length > 1e-6 else Vector((0, 1, 0)))
    up = Vector((0, 0, 1))
    if abs(tans[0].dot(up)) > 0.9:
        up = Vector((0, 1, 0))
    nrm = tans[0].cross(up).normalized()
    out = []
    for i in range(n):
        if i > 0:
            prev, cur = tans[i - 1], tans[i]
            axis = prev.cross(cur)
            if axis.length > 1e-6:
                ang = prev.angle(cur)
                nrm = (Matrix.Rotation(ang, 3, axis.normalized()) @ nrm).normalized()
        bnm = tans[i].cross(nrm).normalized()
        out.append((tans[i], nrm, bnm))
    return out


def sweep(name, pts, radii, sides=10, flat=1.0, twist=0.0, cap_start=True, cap_end=True, roll=0.0):
    """Tubo afunilado ao longo de pontos (Roblox). radii: lista (ou número). flat<1 achata
    (penas, folhas, lâminas). roll: gira a seção (graus). Pontas com raio ~0 viram bico."""
    P = [V(p) for p in pts]
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * len(P)
    fr = _frames(P)
    bm = bmesh.new()
    rings = []
    for i, (p, (t, n, b)) in enumerate(zip(P, fr)):
        r = max(radii[i], 0.0005)
        ring = []
        rr = math.radians(roll + twist * i / max(len(P) - 1, 1))
        for k in range(sides):
            a = 2 * math.pi * k / sides + rr
            off = n * (math.cos(a) * r) + b * (math.sin(a) * r * flat)
            ring.append(bm.verts.new(p + off))
        rings.append(ring)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(sides):
            bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))
    if cap_start:
        c = bm.verts.new(P[0] - fr[0][0] * radii[0] * 0.3)
        for k in range(sides):
            bm.faces.new((rings[0][(k + 1) % sides], rings[0][k], c))
    if cap_end:
        c = bm.verts.new(P[-1] + fr[-1][0] * radii[-1] * 0.3)
        for k in range(sides):
            bm.faces.new((rings[-1][k], rings[-1][(k + 1) % sides], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return smooth(_obj_from_bm(name, bm))


def curve_pts(a, b, bend=(0, 0, 0), n=6):
    """Pontos numa curva quadrática de a até b, puxada por `bend` no meio."""
    a, b, bend = Vector(a), Vector(b), Vector(bend)
    mid = (a + b) / 2 + bend
    out = []
    for i in range(n):
        t = i / (n - 1)
        p = a * (1 - t) ** 2 + mid * 2 * t * (1 - t) + b * t * t
        out.append(tuple(p))
    return out


def taper(r0, r1, n, power=1.0):
    return [lerp(r0, r1, (i / (n - 1)) ** power) for i in range(n)]


def horn(name, base, direction, length, r, curl=(0, 0, 0), n=7, sides=8):
    d = Vector(direction).normalized()
    a = Vector(base)
    b = a + d * length
    pts = curve_pts(a, b, Vector(curl) * length, n)
    return sweep(name, pts, taper(r, 0.002, n, 0.8), sides=sides)


def lathe(name, profile, sides=24, center=(0, 0, 0), rot=(0, 0, 0), cap=True):
    """Revolve um perfil [(raio, altura), ...] em volta do eixo Y (Roblox)."""
    bm = bmesh.new()
    rings = []
    for (rad, h) in profile:
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            ring.append(bm.verts.new(V(math.cos(a) * rad, h, math.sin(a) * rad)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]))
    if cap:
        if profile[0][0] > 1e-4:
            bm.faces.new(list(reversed(rings[0])))
        if profile[-1][0] > 1e-4:
            bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = Matrix.Translation(V(center)) @ R(*rot).to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return smooth(_obj_from_bm(name, bm))


def torus(name, center, R_, r, rot=(0, 0, 0), sides=32, tube=8, flat=1.0):
    """Anel deitado no plano XZ (Roblox), girado por rot."""
    prof = []
    for k in range(tube + 1):
        a = 2 * math.pi * k / tube
        prof.append((R_ + math.cos(a) * r, math.sin(a) * r * flat))
    return lathe(name, prof, sides, center, rot, cap=False)


def shard(name, center, height, radius, sides=6, rot=(0, 0, 0), top=0.55, jag=0.0, seed=1):
    """Cristal: prisma com ponta (bipirâmide alongada)."""
    import random
    rnd = random.Random(seed)
    prof = [(0.0, -height * 0.18), (radius * 0.85, 0.0), (radius, height * (top - 0.15)), (radius * 0.6, height * top),
            (0.0, height)]
    o = lathe(name, prof, sides, center, rot, cap=False)
    if jag > 0:
        for v in o.data.vertices:
            v.co += Vector((rnd.uniform(-jag, jag), rnd.uniform(-jag, jag), rnd.uniform(-jag, jag)))
    return smooth(o, False)


def blade(name, pts, widths, thickness=0.04, sides=6):
    """Lâmina/pena/folha achatada."""
    return sweep(name, pts, widths, sides=sides, flat=thickness)


def membrane(name, pts, thickness=0.05, soft=True):
    """Membrana (asa de morcego, barbatana): polígono plano (pontos Roblox, em ordem) com espessura."""
    bm = bmesh.new()
    vs = [bm.verts.new(V(p)) for p in pts]
    f = bm.faces.new(vs)
    bmesh.ops.triangulate(bm, faces=[f])
    o = _obj_from_bm(name, bm)
    m = o.modifiers.new("sol", "SOLIDIFY")
    m.thickness = thickness
    m.offset = 0
    apply_mods(o)
    if not soft:
        return smooth(o, False)
    sub = o.modifiers.new("ss", "SUBSURF")
    sub.levels = 1
    apply_mods(o)
    return smooth(o)


def blob(name, balls, res=0.06, threshold=0.6, max_tris=6000):
    """Forma orgânica de metaballs (elipsoides que se fundem suavemente).
    balls: [(centro, raios(x,y,z), rot(graus) opcional, negativo opcional), ...] em Roblox.
    Os raios são aproximadamente o tamanho final visível."""
    mb = bpy.data.metaballs.new(name + "_mb")
    mb.resolution = res
    mb.render_resolution = res
    mb.threshold = threshold
    for b in balls:
        c, rad = b[0], b[1]
        rot = b[2] if len(b) > 2 and b[2] is not None else (0, 0, 0)
        neg = b[3] if len(b) > 3 else False
        el = mb.elements.new(type="ELLIPSOID")
        el.co = V(c)
        # elemento com radius 1, stiffness 2, threshold 0.6: superfície ≈ 0.572 * size (calibrado)
        k = 1.748
        el.radius = 1.0
        el.size_x = rad[0] * k
        el.size_y = rad[2] * k
        el.size_z = rad[1] * k
        el.stiffness = 2.0
        el.use_negative = neg
        el.rotation = R(*rot).to_quaternion()
    o = _link(bpy.data.objects.new(name + "_meta", mb))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
    bpy.data.objects.remove(o)
    bpy.data.metaballs.remove(mb)
    out = _link(bpy.data.objects.new(name, me))
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bm.to_mesh(me)
    bm.free()
    decimate(out, max_tris)
    return smooth(out)


def remesh_union(name, objs, voxel=0.05, smooth_iters=6, max_tris=6000):
    """Funde várias peças numa malha única e lisa (remesh por voxels)."""
    o = join(name, objs)
    m = o.modifiers.new("rm", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    apply_mods(o)
    if smooth_iters:
        s = o.modifiers.new("sm", "SMOOTH")
        s.iterations = smooth_iters
        s.factor = 0.5
        apply_mods(o)
    decimate(o, max_tris)
    return smooth(o)


def scatter_on(name, surface_fn, count, maker, seed=1):
    """Gera `count` peças pequenas sobre uma superfície. surface_fn(rnd) -> (pos, normal)."""
    import random
    rnd = random.Random(seed)
    parts = []
    for i in range(count):
        pos, nrm = surface_fn(rnd)
        parts.append(maker(f"{name}_{i}", pos, nrm, rnd))
    return join(name, parts)


def ellipsoid_surface(center, radii, ymin=-1.0, ymax=1.0, zmin=-1.0, zmax=1.0):
    cx, cy, cz = center

    def fn(rnd):
        while True:
            d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
            if 0.05 < d.length <= 1:
                d.normalize()
                if ymin <= d.y <= ymax and zmin <= d.z <= zmax:
                    break
        pos = Vector((cx + d.x * radii[0], cy + d.y * radii[1], cz + d.z * radii[2]))
        nrm = Vector((d.x / radii[0], d.y / radii[1], d.z / radii[2])).normalized()
        return pos, nrm
    return fn


def spike_maker(length, radius, back=0.6, sides=5):
    def mk(name, pos, nrm, rnd):
        L = length * rnd.uniform(0.7, 1.15)
        d = (nrm + Vector((0, 0.15, 1.0)) * back).normalized()
        p0 = pos - nrm * radius * 0.6
        p1 = p0 + d * L
        return sweep(name, [tuple(p0), tuple((p0 + p1) / 2 + nrm * L * 0.08), tuple(p1)],
                     [radius, radius * 0.55, 0.002], sides=sides)
    return mk


def fur_maker(length, radius, back=1.2):
    """Tufos de pelo: cones achatados deitados para trás."""
    def mk(name, pos, nrm, rnd):
        L = length * rnd.uniform(0.6, 1.2)
        d = (nrm * 0.6 + Vector((0, -0.1, 1.0)) * back).normalized()
        p0 = pos - nrm * radius * 0.5
        p1 = p0 + d * L
        return sweep(name, [tuple(p0), tuple((p0 + p1) / 2 + nrm * L * 0.12), tuple(p1)],
                     [radius, radius * 0.6, 0.002], sides=5, flat=0.45)
    return mk


def scale_maker(size):
    """Escamas: plaquinhas achatadas sobrepostas."""
    def mk(name, pos, nrm, rnd):
        s = size * rnd.uniform(0.75, 1.2)
        d = (Vector((0, 0, 1)) - nrm * Vector((0, 0, 1)).dot(nrm))
        if d.length < 1e-3:
            d = Vector((1, 0, 0))
        d.normalize()
        p0 = pos - d * s * 0.4
        p1 = pos + d * s * 0.6 + nrm * s * 0.12
        return sweep(name, [tuple(p0), tuple((p0 + p1) / 2 + nrm * s * 0.1), tuple(p1)],
                     [s * 0.35, s * 0.45, 0.002], sides=6, flat=0.25)
    return mk


# ---------------------------------------------------------------------------
# Materiais (só para pré-visualização no Blender; no jogo a cor vem do MeshRigData)
# ---------------------------------------------------------------------------
_mat_cache = {}


def material(color, mat="SmoothPlastic", alpha=1.0):
    key = (tuple(color), mat, alpha)
    m = _mat_cache.get(key)
    if m is None:
        m = bpy.data.materials.new(f"M_{color[0]}_{color[1]}_{color[2]}_{mat}")
        rgba = (color[0] / 255, color[1] / 255, color[2] / 255, alpha)
        m.diffuse_color = rgba
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            lin = tuple((c / 255) ** 2.2 for c in color) + (1.0,)
            bsdf.inputs["Base Color"].default_value = lin
            if mat == "Neon":
                bsdf.inputs["Emission Color"].default_value = lin
                bsdf.inputs["Emission Strength"].default_value = 2.0
            if mat in ("Foil", "Metal"):
                bsdf.inputs["Metallic"].default_value = 0.8
                bsdf.inputs["Roughness"].default_value = 0.3
        _mat_cache[key] = m
    return m


# Cores de pré-visualização para pets (slots 1, 2, 3)
PREVIEW_SLOTS = {1: (200, 150, 90), 2: (240, 220, 190), 3: (120, 255, 160)}


# ---------------------------------------------------------------------------
# Asset
# ---------------------------------------------------------------------------
class Asset:
    """Uma criatura ou efeito. Peças: add(nome, objeto, ...)."""

    def __init__(self, category, name, offset=(0, 0, 0), preview_slots=None):
        self.category = category
        self.name = name
        self.offset = Vector(offset)
        self.parts = []
        self.meta = {}
        self.preview_slots = preview_slots or PREVIEW_SLOTS
        self._names = set()
        self.tri_cap = 100000  # limite de triângulos por peça (pets usam menos)

    def add(self, part, obj, color=None, slot=None, tint=0.0, mat="SmoothPlastic", parent=None, joint=None,
            pivot=None, phase=0.0, alpha=0.0, fx=None, max_tris=None):
        """
        color: (r,g,b) fixa  |  slot: 1/2/3 (cores do pet) com tint (-1..1 escurece/clareia)
        parent: nome da peça à qual esta fica presa (None = raiz)
        joint: nome da animação (LegFL, Head, WingL, Tail...) — cria junta com pivô `pivot`
        """
        base = part
        n = 2
        while part in self._names:
            part = f"{base}{n}"
            n += 1
        self._names.add(part)
        decimate(obj, max_tris if max_tris else min(2500, self.tri_cap))
        obj.name = f"{self.name}__{part}"
        obj.data.name = obj.name
        prev = color if color else shade(self.preview_slots.get(slot or 1, (200, 200, 200)), tint)
        obj.data.materials.clear()
        obj.data.materials.append(material(prev, mat, 1 - alpha))
        obj["ml_part"] = part
        self.parts.append({
            "Name": part, "Obj": obj, "Color": color, "Slot": slot, "Tint": tint, "Material": mat,
            "Parent": parent, "Joint": joint, "Pivot": tuple(pivot) if pivot else None, "Phase": phase,
            "Alpha": alpha, "Fx": fx,
        })
        return part

    def finalize(self):
        """Desloca tudo para o offset e cria as referências."""
        off = V(self.offset)
        for p in self.parts:
            transform(p["Obj"], Matrix.Translation(off))
        for ref, pos in (("RootRef", (0, 0, 0)), ("UpRef", (0, 2, 0)), ("FwdRef", (0, 0, -2))):
            o = box(f"{self.name}__{ref}", Vector(pos) + self.offset, (0.1, 0.1, 0.1))
            o.data.materials.append(material((255, 0, 255)))
            self.parts.append({"Name": ref, "Obj": o, "Ref": True})

    def objects(self):
        return [p["Obj"] for p in self.parts]

    def tri_count(self):
        return sum(sum(len(f.vertices) - 2 for f in p["Obj"].data.polygons) for p in self.parts)


# ---------------------------------------------------------------------------
# Exportação
# ---------------------------------------------------------------------------
def select_only(objs):
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    if objs:
        bpy.context.view_layer.objects.active = objs[0]


def export_fbx(path, objs):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    select_only(objs)
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, object_types={"MESH"}, axis_forward="-Z", axis_up="Y",
        apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE", bake_space_transform=True,
        mesh_smooth_type="FACE", use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False,
        path_mode="STRIP", global_scale=1.0,
    )


def render_preview(path, objs, angle=35, elev=18, res=(560, 420), bg=(0.09, 0.1, 0.14), fit=0.78):
    """Renderiza uma pré-visualização (Workbench) só com os objetos dados."""
    scene = bpy.context.scene
    hidden = []
    for o in scene.objects:
        if o not in objs and o.type == "MESH":
            if not o.hide_render:
                o.hide_render = True
                hidden.append(o)
    for o in objs:
        if "Ref" in o.name[-7:]:
            o.hide_render = True
    # enquadramento
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.hide_render:
            continue
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            mn = Vector(map(min, mn, w))
            mx = Vector(map(max, mx, w))
    center = (mn + mx) / 2
    radius = (mx - mn).length / 2
    cam_data = bpy.data.cameras.new("PrevCam")
    cam_data.lens = 50
    cam = bpy.data.objects.new("PrevCam", cam_data)
    scene.collection.objects.link(cam)
    # câmera à frente-esquerda (Roblox frente = -Z = Blender +Y)
    a = math.radians(angle)
    e = math.radians(elev)
    dist = radius / math.tan(math.radians(18)) * fit
    direction = Vector((-math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = center + direction * dist
    look = (center - cam.location).normalized()
    cam.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    # Cycles na CPU (o Workbench/EEVEE precisa de OpenGL 4.3, que esta máquina não tem)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    world = bpy.data.worlds.new("PrevWorld") if not scene.world else scene.world
    scene.world = world
    world.use_nodes = True
    bgn = world.node_tree.nodes.get("Background")
    if bgn:
        bgn.inputs["Color"].default_value = (bg[0], bg[1], bg[2], 1)
        bgn.inputs["Strength"].default_value = 1.0
    lights = []
    for nm, rot, energy in (("Key", (50, 0, 140), 4.0), ("Fill", (60, 0, -40), 1.5), ("Rim", (-30, 0, 20), 2.5)):
        ld = bpy.data.lights.new(nm, "SUN")
        ld.energy = energy
        lo = bpy.data.objects.new(nm, ld)
        lo.rotation_euler = Euler([math.radians(x) for x in rot])
        scene.collection.objects.link(lo)
        lights.append((lo, ld))
    scene.render.film_transparent = False
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = path
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    bpy.data.cameras.remove(cam_data)
    for lo, ld in lights:
        bpy.data.objects.remove(lo)
        bpy.data.lights.remove(ld)
    for o in hidden:
        o.hide_render = False
    for o in objs:
        o.hide_render = False


# ---------------------------------------------------------------------------
# Dados para o jogo (Luau)
# ---------------------------------------------------------------------------
def _lua_val(v, ind=""):
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(round(float(v), 4)) if isinstance(v, float) else str(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if isinstance(v, (list, tuple)):
        if all(isinstance(x, (int, float)) for x in v):
            return "{ " + ", ".join(_lua_val(x) for x in v) + " }"
        inner = ind + "\t"
        return "{\n" + "".join(f"{inner}{_lua_val(x, inner)},\n" for x in v) + ind + "}"
    if isinstance(v, dict):
        inner = ind + "\t"
        items = []
        for k, x in v.items():
            if x is None:
                continue
            key = k if k.isidentifier() else f'["{k}"]'
            items.append(f"{inner}{key} = {_lua_val(x, inner)},\n")
        return "{\n" + "".join(items) + ind + "}"
    raise TypeError(type(v))


def asset_data(asset):
    parts = []
    for p in asset.parts:
        if p.get("Ref"):
            continue
        d = {"Name": p["Name"], "Parent": p["Parent"], "Joint": p["Joint"],
             "Pivot": list(p["Pivot"]) if p["Pivot"] else None,
             "Material": p["Material"] if p["Material"] != "SmoothPlastic" else None}
        if p["Slot"]:
            d["Slot"] = p["Slot"]
            if p["Tint"]:
                d["Tint"] = p["Tint"]
        else:
            d["Color"] = list(p["Color"])
        if p["Phase"]:
            d["Phase"] = p["Phase"]
        if p["Alpha"]:
            d["Alpha"] = p["Alpha"]
        if p["Fx"]:
            d["Fx"] = p["Fx"]
        parts.append(d)
    out = dict(asset.meta)
    out["Parts"] = parts
    return out


def write_rig_data(path, categories):
    """categories: {"Bosses": [Asset...], "Pets": [...], "VFX": [...]}"""
    body = ("-- GERADO AUTOMATICAMENTE por blender/build_arsenal.py — não edite à mão.\n"
            "-- Descreve as peças dos modelos 3D feitos no Blender (assets/meshes/*.fbx):\n"
            "-- cor, material, junta de animação (Joint) e pivô de cada peça, em unidades do modelo.\n"
            "-- O MeshLibrary usa isto para montar os modelos importados no Roblox Studio.\n\n"
            "return ")
    data = {cat: {a.name: asset_data(a) for a in assets} for cat, assets in categories.items()}
    body += _lua_val(data) + "\n"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(body)
