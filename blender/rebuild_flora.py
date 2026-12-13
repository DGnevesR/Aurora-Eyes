"""rebuild_flora — refaz só a coleção Vegetacao da Ilha Celeste com os modelos de flora.py e salva o .blend.
Depois rode export_collision.py e export_island.py no .blend salvo (os 3 passos em sequência):

  blender.exe --background blender/IlhaCeleste.blend --python blender/rebuild_flora.py
  blender.exe --background blender/IlhaCeleste.blend --python blender/export_collision.py
  blender.exe --background blender/IlhaCeleste.blend --python blender/export_island.py

Imprime a caixa nova de Ilha_Vegetacao em coordenadas do Roblox (WorldConfig.Island.Pieces).
"""
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_props.py"), encoding="utf8").read()
g = {"__name__": "build_props", "PROPS_ONLY_FLORA": True}
exec(compile(src, os.path.join(HERE, "build_props.py"), "exec"), g)

mn = Vector((1e9, 1e9, 1e9))
mx = Vector((-1e9, -1e9, -1e9))
tris = 0
for o in bpy.data.collections["Vegetacao"].objects:
    if o.type != "MESH":
        continue
    o.data.calc_loop_triangles()
    tris += len(o.data.loop_triangles)
    for v in o.data.vertices:
        w = o.matrix_world @ v.co
        mn = Vector(map(min, mn, w))
        mx = Vector(map(max, mx, w))
c, s = (mn + mx) / 2, mx - mn
print("VEGETACAO: objetos %d, triângulos %d" % (len(bpy.data.collections["Vegetacao"].objects), tris))
print("PIECE: Ilha_Vegetacao = { Center = Vector3.new(%.1f, %.1f, %.1f), Size = Vector3.new(%.1f, %.1f, %.1f) }"
      % (c.x, c.z, -c.y, s.x, s.z, s.y), flush=True)
bpy.ops.wm.save_mainfile()
