"""export_island — confere limites do Roblox, salva o .blend e exporta a ilha em FBX (1 unidade = 1 stud)."""
import os
import bpy
from mathutils import Vector

ROOT = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes"
OUT_DIR = os.path.join(ROOT, "assets", "IlhaCeleste")
os.makedirs(OUT_DIR, exist_ok=True)

problems = []
total = 0
count = 0
for obj in bpy.data.objects:
    if obj.type != "MESH" or obj.name.startswith("Shot"):
        continue
    me = obj.data
    me.calc_loop_triangles()
    tris = len(me.loop_triangles)
    total += tris
    count += 1
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    size = max(max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)) if xs else 0
    if tris > 20000 or size > 2048:
        problems.append((obj.name, tris, round(size)))
print("objetos:", count, "triângulos:", total)
print("acima do limite:", problems)

# remove câmera/luz de captura antes de salvar/exportar
for name in ("ShotCam", "ShotSun"):
    o = bpy.data.objects.get(name)
    if o:
        bpy.data.objects.remove(o, do_unlink=True)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "IlhaCeleste.blend"))

# O FBX não leva cor para o Roblox: cada objeto vira um por material, com o nome
# "<objeto>__<Material>", e o Studio aplica cor/material pelo sufixo
# (WorldConfig.Island.Materials). UVs por projeção de caixa (1 UV = 16 studs)
# para as texturas de material do Roblox não esticarem.
import bmesh

UV_STUDS = 16.0


def box_uvs(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda k: abs(n[k]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for lp in f.loops:
            co = lp.vert.co
            lp[uv].uv = (co[a] / UV_STUDS, co[b] / UV_STUDS)
    bm.to_mesh(me)
    bm.free()


split = 0
for obj in [o for o in bpy.data.objects if o.type == "MESH"]:
    base = obj.name
    box_uvs(obj.data)
    used = {p.material_index for p in obj.data.polygons}
    if len(used) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.separate(type="MATERIAL")
        bpy.ops.object.mode_set(mode="OBJECT")
        parts = list(bpy.context.selected_objects)
    else:
        parts = [obj]
    for p in parts:
        idx = p.data.polygons[0].material_index if p.data.polygons else 0
        mat = p.material_slots[idx].material if p.material_slots and idx < len(p.material_slots) else None
        p.name = f"{base}__{mat.name if mat else 'Sem'}"
        split += 1
print("peças por material:", split)

# Uma FBX por coleção (mais fácil de importar e trocar partes no Studio)
for coll in bpy.data.collections:
    objs = [o for o in coll.objects if o.type == "MESH"]
    if not objs:
        continue
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(OUT_DIR, f"Ilha_{coll.name}.fbx")
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        object_types={"MESH"},
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_NONE",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        bake_space_transform=False,
        path_mode="AUTO",
    )
    print("exportado:", path, len(objs), "objetos")
