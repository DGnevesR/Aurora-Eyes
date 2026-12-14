"""
export_colisao_sem_vegetacao — igual a export_collision.py, mas SEM a coleção Vegetacao (árvores e pedras
antigas fundidas) e SEM a Yggdrasil antiga (Yggdrasil_Tronco/Copa: a nova, blender/yggdrasil2.py, leva a
própria colisão em WorldGen/YggdrasilColliders.luau). Usado quando a vegetação passa a ser feita por modelos colocados no Studio
(WorldGen/FloraPlace.luau), que levam a própria colisão.
    blender --background blender/IlhaCeleste.blend --python blender/export_colisao_sem_vegetacao.py
(não salva o .blend: a coleção só some da memória).
"""
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
col = bpy.data.collections.get("Vegetacao")
n = 0
if col:
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
        n += 1
print("VEGETACAO removida da memória:", n, flush=True)
for nm in ("Yggdrasil_Tronco", "Yggdrasil_Copa"):
    o = bpy.data.objects.get(nm)
    if o:
        bpy.data.objects.remove(o, do_unlink=True)
        print("removido da memória:", nm, flush=True)
exec(compile(open(os.path.join(HERE, "export_collision.py"), encoding="utf8").read(), "export_collision.py", "exec"))
