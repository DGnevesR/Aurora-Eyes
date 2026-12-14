"""flora2_preview — as 9 árvores na ordem do print do usuário (3×3) → assets/previews/Flora2.png.
Com --fbx exporta assets/flora/Arvores2.fbx (todas as árvores + arbusto + grama, cada uma na origem).

  blender.exe --background --factory-startup --python blender/flora2_preview.py [-- --fbx]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)

import bpy  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
import flora2  # noqa: E402
import flora2_scene  # noqa: E402

ORDER = ["Carvalho", "Pinheiro", "Cerejeira", "Salgueiro", "Outono", "Bonsai", "Ancestral", "Morta", "Cipreste"]
FBX = "--fbx" in sys.argv
col = bpy.context.scene.collection
GAP = 44
names = ORDER + (["Arbusto", "Grama"] if FBX else [])
for i, name in enumerate(names):
    x = 0 if FBX else (i % 5 - 2) * GAP + (i // 5) * GAP * 0.5
    y = 0 if FBX else (i // 5) * GAP * 1.4
    flora2.build(name, x, y, col, seed=11 + i)

if FBX:
    out = os.path.join(ROOT, "assets", "flora", "Arvores2.fbx")
    for o in bpy.context.view_layer.objects:
        o.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(filepath=out, use_selection=False, object_types={"MESH"}, path_mode="COPY", embed_textures=True,
                             mesh_smooth_type="FACE", axis_forward="-Z", axis_up="Y")
    print("FLORA2: fbx", out, flush=True)
else:
    flora2_scene.render(os.path.join(ROOT, "assets", "previews", "Flora2.png"), cam=((0, -400, 150), 75, 50), res=(1800, 1100),
                        ortho=240)
    print("FLORA2: preview ok", flush=True)
