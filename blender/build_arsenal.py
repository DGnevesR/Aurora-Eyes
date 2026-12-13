"""
Gera as malhas de efeito (VFX) e as armas (Items) do Olhos de Aurora, sem abrir a interface:

  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup ^
      --python blender/build_arsenal.py -- [vfx] [items] [--preview] [--only Nome,Nome]

Saídas:
  assets/meshes/Aurora_VFX.fbx, assets/meshes/Aurora_Items.fbx     (Import 3D no Studio)
  assets/previews/*.png                                              (com --preview)
  src/ReplicatedStorage/Shared/MeshRigData.luau                      (peças, cores e materiais)
"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)

import aurakit as K  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
preview = "--preview" in argv
only = set(argv[argv.index("--only") + 1].split(",")) if "--only" in argv else None
cats = [c for c in ("vfx", "items") if c in argv] or ["vfx", "items"]


def run(category, builders, spacing):
    out = []
    for i, (name, fn) in enumerate(builders):
        if only and name not in only:
            continue
        t0 = time.time()
        asset = fn((i * spacing, 0, 0))
        asset.finalize()
        print(f"[{category}] {name}: {len(asset.parts) - 3} peças, {asset.tri_count()} tri ({time.time() - t0:.1f}s)", flush=True)
        out.append(asset)
    return out


def sheet(path, assets, res=(1600, 800), angle=0, elev=8):
    objs = [o for a in assets for o in a.objects()]
    K.render_preview(path, objs, angle=angle, elev=elev, res=res, fit=1.0)
    print("Prévia:", path, flush=True)


K.reset_scene()
result = {}
if "vfx" in cats:
    import vfx_base
    import vfx_new
    import vfx_design
    result["VFX"] = run("VFX", list(vfx_base.BUILDERS) + list(vfx_new.BUILDERS) + list(vfx_design.BUILDERS), 6)
if "items" in cats:
    import weapons
    result["Items"] = run("Items", weapons.BUILDERS, 3)

prev_dir = os.path.join(ROOT, "assets", "previews")
if preview:
    if "Items" in result:
        items = result["Items"]
        sheet(os.path.join(prev_dir, "Armas_1.png"), items[:6])
        sheet(os.path.join(prev_dir, "Armas_2.png"), items[6:])
    if "VFX" in result:
        import vfx_new
        new_names = {n for n, _ in vfx_new.BUILDERS}
        new = [a for a in result["VFX"] if a.name in new_names]
        sheet(os.path.join(prev_dir, "VFX_novos_1.png"), new[:9], angle=20, elev=30)
        sheet(os.path.join(prev_dir, "VFX_novos_2.png"), new[9:], angle=20, elev=30)
        import vfx_design
        dn = {n for n, _ in vfx_design.BUILDERS}
        sheet(os.path.join(prev_dir, "VFX_design.png"), [a for a in result["VFX"] if a.name in dn], angle=20, elev=30)

if not only:
    for cat, assets in result.items():
        objs = [o for a in assets for o in a.objects()]
        path = os.path.join(ROOT, "assets", "meshes", f"Aurora_{cat}.fbx")
        K.export_fbx(path, objs)
        print(f"Exportado: {path} ({len(objs)} malhas)", flush=True)
    if len(result) == 2:
        K.write_rig_data(os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "MeshRigData.luau"), result)
        print("MeshRigData.luau atualizado", flush=True)
