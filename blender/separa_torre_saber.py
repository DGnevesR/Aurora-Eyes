"""
separa_torre_saber — tira a Torre do Saber da malha fundida "Torre_Biblioteca_VilaEsquerda"
(casas antigas + biblioteca antiga + torre) para a vila antiga poder sair sem levar a torre.
NÃO salva o .blend.
    blender --background blender/IlhaCeleste.blend --python blender/separa_torre_saber.py

Saídas:
  assets/IlhaCeleste/TorreDoSaber.fbx         só a torre, uma peça por material ("TorreDoSaber__<Mat>")
  assets/IlhaCeleste/TorreDoSaber_info.json   centro (Roblox) de cada material na malha inteira e na torre,
                                               e as caixas (Roblox) das peças antigas que saem
Coordenadas: Blender (x, y, z) → Roblox (x, z, -y).
"""
import json
import os
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes"
sys.path.insert(0, os.path.join(ROOT, "blender"))
import island_core as core  # noqa: E402

OUT = os.path.join(ROOT, "assets", "IlhaCeleste")
SRC = "Torre_Biblioteca_VilaEsquerda"
R_TOWER = 50.0
UV_STUDS = 16.0


def rb(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


obj = bpy.data.objects[SRC]
mw = obj.matrix_world
tx, ty = core.W(*core.SITES["torre"])
mats = [s.material.name if s.material else "Sem" for s in obj.material_slots]

bm = bmesh.new()
bm.from_mesh(obj.data)
bm.transform(mw)
bm.faces.ensure_lookup_table()


def bbox(faces):
    vs = {v for f in faces for v in f.verts}
    lo = Vector((min(v.co.x for v in vs), min(v.co.y for v in vs), min(v.co.z for v in vs)))
    hi = Vector((max(v.co.x for v in vs), max(v.co.y for v in vs), max(v.co.z for v in vs)))
    return lo, hi


def mat_centers(faces):
    out = {}
    for i, m in enumerate(mats):
        fs = [f for f in faces if f.material_index == i]
        if fs:
            lo, hi = bbox(fs)
            out[m] = rb((lo + hi) / 2)
    return out


full = mat_centers(bm.faces)

# ilhas (faces ligadas)
seen = set()
islands = []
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
    islands.append(isl)

tower, removed = [], []
for isl in islands:
    lo, hi = bbox(isl)
    c = (lo + hi) / 2
    if ((c.x - tx) ** 2 + (c.y - ty) ** 2) ** 0.5 < R_TOWER:
        tower.extend(isl)
    else:
        a, b = rb(lo), rb(hi)
        removed.append([[min(a[0], b[0]), min(a[1], b[1]), min(a[2], b[2])],
                        [max(a[0], b[0]), max(a[1], b[1]), max(a[2], b[2])]])

info = {"full": full, "tower": mat_centers(tower), "removed": removed,
        "tower_center": rb(Vector((tx, ty, 0)))}
print("ilhas", len(islands), "torre faces", len(tower), "saem", len(removed))

# malha só da torre
keep = {f.index for f in tower}
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context="FACES")
uv = bm.loops.layers.uv.verify()
for f in bm.faces:
    n = f.normal
    ax = max(range(3), key=lambda k: abs(n[k]))
    a, b = [(1, 2), (0, 2), (0, 1)][ax]
    for lp in f.loops:
        lp[uv].uv = (lp.vert.co[a] / UV_STUDS, lp.vert.co[b] / UV_STUDS)

for o in list(bpy.data.objects):
    o.select_set(False)
new = []
for i, m in enumerate(mats):
    sub = bm.copy()
    bmesh.ops.delete(sub, geom=[f for f in sub.faces if f.material_index != i], context="FACES")
    if not sub.faces:
        sub.free()
        continue
    me = bpy.data.meshes.new(f"TorreDoSaber__{m}")
    sub.to_mesh(me)
    sub.free()
    me.materials.append(obj.material_slots[i].material)
    for p in me.polygons:
        p.material_index = 0
    o = bpy.data.objects.new(f"TorreDoSaber__{m}", me)
    bpy.context.scene.collection.objects.link(o)
    new.append(o)
bm.free()

for o in new:
    o.select_set(True)
bpy.context.view_layer.objects.active = new[0]
path = os.path.join(OUT, "TorreDoSaber.fbx")
bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                         apply_scale_options="FBX_SCALE_NONE", axis_forward="-Z", axis_up="Y",
                         mesh_smooth_type="FACE", bake_space_transform=False, path_mode="AUTO")
with open(os.path.join(OUT, "TorreDoSaber_info.json"), "w", encoding="utf-8") as fh:
    json.dump(info, fh)
print("TORRE fbx", path, [o.name for o in new])
