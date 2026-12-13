"""build_ui — renderiza as imagens da interface em assets/ui/*.png (Blender em segundo plano).

  blender.exe --background --factory-startup --python blender/build_ui.py -- [frames] [icons] [--only A,B]

Depois: blender/pack_ui.py monta um FBX com um quadrado texturizado por imagem; o Import 3D do Studio
sobe as imagens e o comando em docs/ (UI) lê os ids para ReplicatedStorage/Configs/UiAssets.luau.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "assets", "ui")

import bpy  # noqa: E402
import ui_kit as U  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
only = None
if "--only" in argv:
    only = set(argv[argv.index("--only") + 1].split(","))
cats = [a for a in argv if a in ("frames", "icons", "map")] or ["frames", "icons"]

bpy.ops.wm.read_factory_settings(use_empty=True)
U.setup()


def run(builders, samples=40):
    for name, fn in builders.items():
        if only and name not in only:
            continue
        U.clear()
        U.setup(samples)
        U.lights()
        w, h = fn()
        U.render(os.path.join(OUT, name + ".png"), w, h)


if "frames" in cats:
    import ui_frames
    run(ui_frames.BUILDERS)
if "icons" in cats:
    try:
        import ui_icons
        run(ui_icons.BUILDERS, 48)
    except ImportError:
        pass
print("UI pronta em", OUT, flush=True)
