# export_water.py — transforma as malhas de água dos rios (Rio_*__Agua) em faixas de água do Terrain.
# Lança um raio de cima para baixo a cada 4 studs (grade dos voxels do Terrain) sobre cada rio e junta
# as células vizinhas da mesma linha e mesma altura em faixas. Gera
# src/ServerScriptService/WorldGen/RiverWater.luau (lido por Generate.water()).
# Eixos: Roblox = (x, z, -y) do Blender (mesma conversão da exportação FBX da ilha).
import bpy, os
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(bpy.data.filepath) if bpy.data.filepath else r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes\blender", "..", "src", "ServerScriptService", "WorldGen", "RiverWater.luau")
OUT = os.path.normpath(r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes\src\ServerScriptService\WorldGen\RiverWater.luau")
CELL = 4.0
MERGE_DH = 0.75  # células da mesma linha com diferença de altura menor que isto viram uma faixa

scene = bpy.data.scenes["Scene"]
deps = bpy.context.evaluated_depsgraph_get()
runs = []
stats = []
for obj in scene.objects:
    if obj.type != "MESH" or not obj.name.startswith("Rio_") or not obj.name.endswith("__Agua"):
        continue
    me = obj.evaluated_get(deps).to_mesh()
    mw = obj.matrix_world
    verts = [mw @ v.co for v in me.vertices]
    polys = [tuple(p.vertices) for p in me.polygons]
    tree = BVHTree.FromPolygons(verts, polys)
    obj.evaluated_get(deps).to_mesh_clear()
    xs = [v.x for v in verts]; ys = [v.y for v in verts]; zs = [v.z for v in verts]
    top = max(zs) + 20
    # células em coordenadas Roblox: X = bx, Z = -by; centro das células em 4k+2
    i0 = int((min(xs) - 2) // CELL) - 1; i1 = int((max(xs) - 2) // CELL) + 2
    j0 = int((-max(ys) - 2) // CELL) - 1; j1 = int((-min(ys) - 2) // CELL) + 2
    count = 0
    for j in range(j0, j1 + 1):
        rz = j * CELL + 2
        cur = None  # [i_start, n, sum_h]
        for i in range(i0, i1 + 2):
            rx = i * CELL + 2
            h = None
            if i <= i1:
                loc, nrm, idx, dist = tree.ray_cast(Vector((rx, -rz, top)), Vector((0, 0, -1)), 2000)
                if loc is not None:
                    h = loc.z
            if h is not None and cur is not None and abs(h - cur[2] / cur[1]) <= MERGE_DH:
                cur[1] += 1; cur[2] += h
            else:
                if cur is not None:
                    n = cur[1]
                    runs.append((cur[0] * CELL + n * CELL / 2, rz, n * CELL, cur[2] / n))
                cur = [i, 1, h] if h is not None else None
            if h is not None:
                count += 1
    stats.append(f"{obj.name}: {count} células")

lines = [
    "--!strict",
    "-- GERADO por blender/export_water.py — não editar à mão.",
    "-- Faixas de água dos rios: {X centro, Z centro, comprimento em X, altura da superfície}, 4 studs de largura em Z.",
    "return {",
]
for (x, z, l, h) in runs:
    lines.append(f"\t{{{x:g}, {z:g}, {l:g}, {h:.1f}}},")
lines.append("}")
with open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print("\n".join(stats))
print("faixas:", len(runs), "->", OUT)
