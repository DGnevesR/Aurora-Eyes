"""
limpa_vegetacao_vila — apaga árvores/pedras (ilhas de malha) da coleção Vegetacao que caem dentro das
construções da vila nova (+ folga) e na praça, salva o .blend (cópia antes em IlhaCeleste_antes_vila.blend)
e exporta só os objetos que mudaram.
    blender --background blender/IlhaCeleste.blend --python blender/limpa_vegetacao_vila.py

Saídas: assets/IlhaCeleste/Vegetacao_Vila.fbx  ("<objeto>__<Material>", como export_island)
        assets/IlhaCeleste/Vegetacao_Vila.json  {nome: centro Roblox} + lista de objetos mudados
Coordenadas: Roblox (X, Y, Z) = Blender (x, z, -y).
"""
import json
import math
import os
import shutil

import bmesh
import bpy

ROOT = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes"
OUT = os.path.join(ROOT, "assets", "IlhaCeleste")
UV_STUDS = 16.0
M = 12.0  # folga (copas)

# Zonas e caminhos vêm do layout do Studio (tools/studio/vila_layout.lua → assets/Vila/layout_vila.json):
# zones = {n, x, z, yaw, box=[x0,x1,z0,z1]} no espaço do pivô do Roblox; paths = {w, pts=[[x,z],...]}.
with open(os.path.join(ROOT, "assets", "Vila", "layout_vila.json"), encoding="utf8") as fh:
    LAYOUT = json.load(fh)
ZONES = [(zz["x"], zz["z"], zz["yaw"], *zz["box"]) for zz in LAYOUT["zones"]]
PATHS = [(pp["w"] / 2 + 7.0, pp["pts"]) for pp in LAYOUT["paths"]]  # meia largura + folga (copas)


def _near_path(X, Z):
    for (r, pts) in PATHS:
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az
            L2 = dx * dx + dz * dz
            t = 0.0 if L2 < 1e-6 else max(0.0, min(1.0, ((X - ax) * dx + (Z - az) * dz) / L2))
            if math.hypot(X - (ax + dx * t), Z - (az + dz * t)) < r:
                return True
    return False


def hit(X, Z):
    for (px, pz, a, x0, x1, z0, z1) in ZONES:
        dx, dz = X - px, Z - pz
        c, s = math.cos(a), math.sin(a)
        lx = dx * c - dz * s
        lz = dx * s + dz * c
        if x0 - M < lx < x1 + M and z0 - M < lz < z1 + M:
            return True
    return _near_path(X, Z)


# caixa total das zonas (para pular objetos longe)
XMIN, XMAX, ZMIN, ZMAX = -1480, -1000, -460, 170

backup = os.path.join(ROOT, "blender", "IlhaCeleste_antes_vila.blend")
if not os.path.exists(backup):
    shutil.copy2(bpy.data.filepath, backup)

coll = bpy.data.collections["Vegetacao"]
changed = []
removed = 0
for obj in list(coll.objects):
    if obj.type != "MESH":
        continue
    mw = obj.matrix_world
    cs = [mw @ v.co for v in obj.data.vertices]
    if not cs:
        continue
    bx0, bx1 = min(p.x for p in cs), max(p.x for p in cs)
    bz0, bz1 = min(-p.y for p in cs), max(-p.y for p in cs)
    if bx1 < XMIN or bx0 > XMAX or bz1 < ZMIN or bz0 > ZMAX:
        continue
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    seen = set()
    kill = []
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, isl = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        vs = [mw @ v.co for v in {v for g in isl for v in g.verts}]
        X = (min(p.x for p in vs) + max(p.x for p in vs)) / 2
        Z = -(min(p.y for p in vs) + max(p.y for p in vs)) / 2
        if hit(X, Z):
            kill.extend(isl)
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        bm.to_mesh(obj.data)
        changed.append(obj.name)
        removed += len(kill)
    bm.free()

print("VEG objetos mudados", changed, "faces", removed)
bpy.ops.wm.save_mainfile()

# exporta só os mudados, uma peça por material
mats_before = {}
new = []
for name in changed:
    obj = bpy.data.objects[name]
    mats = [s.material.name if s.material else "Sem" for s in obj.material_slots]
    mats_before[name] = mats
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.transform(obj.matrix_world)
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda k: abs(n[k]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for lp in f.loops:
            lp[uv].uv = (lp.vert.co[a] / UV_STUDS, lp.vert.co[b] / UV_STUDS)
    for i, m in enumerate(mats):
        sub = bm.copy()
        bmesh.ops.delete(sub, geom=[f for f in sub.faces if f.material_index != i], context="FACES")
        if not sub.faces:
            sub.free()
            continue
        me = bpy.data.meshes.new(f"{name}__{m}")
        sub.to_mesh(me)
        sub.free()
        me.materials.append(obj.material_slots[i].material)
        for p in me.polygons:
            p.material_index = 0
        o = bpy.data.objects.new(f"{name}__{m}", me)
        bpy.context.scene.collection.objects.link(o)
        new.append(o)
    bm.free()

centers = {}
for o in new:
    xs = [v.co.x for v in o.data.vertices]
    ys = [v.co.y for v in o.data.vertices]
    zs = [v.co.z for v in o.data.vertices]
    centers[o.name] = [round((min(xs) + max(xs)) / 2, 3), round((min(zs) + max(zs)) / 2, 3),
                       round(-(min(ys) + max(ys)) / 2, 3)]

for o in bpy.data.objects:
    o.select_set(False)
for o in new:
    o.select_set(True)
if new:
    bpy.context.view_layer.objects.active = new[0]
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "Vegetacao_Vila.fbx"), use_selection=True,
                             object_types={"MESH"}, apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE",
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", bake_space_transform=False,
                             path_mode="AUTO")
with open(os.path.join(OUT, "Vegetacao_Vila.json"), "w", encoding="utf-8") as fh:
    json.dump({"centers": centers, "mats": mats_before}, fh)
print("VEG fbx pecas", len(new))
