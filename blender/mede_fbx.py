"""mede_fbx — importa FBX numa cena vazia e imprime a caixa total em coordenadas Roblox (x, z, -y).
    blender --background --factory-startup --python blender/mede_fbx.py -- arquivo1.fbx arquivo2.fbx"""
import sys
import bpy

for path in sys.argv[sys.argv.index("--") + 1:]:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.import_scene.fbx(filepath=path)
    lo = [1e9] * 3
    hi = [-1e9] * 3
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            r = (w.x, w.z, -w.y)
            for i in range(3):
                lo[i] = min(lo[i], r[i])
                hi[i] = max(hi[i], r[i])
    c = [round((lo[i] + hi[i]) / 2, 3) for i in range(3)]
    s = [round(hi[i] - lo[i], 3) for i in range(3)]
    print("MEDE", path.split("\\")[-1], "centro", c, "tamanho", s)
