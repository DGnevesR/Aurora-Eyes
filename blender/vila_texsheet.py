"""vila_texsheet — gera as texturas da vila e monta uma folha de conferência (assets/previews/Vila_texturas.png).
blender --background --factory-startup --python blender/vila_texsheet.py [-- Nome1,Nome2]"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402

import vila_tex  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
only = argv[0].split(",") if argv else None
folder = os.path.join(ROOT, "assets", "Vila", "tex")
t0 = time.time()
paths = vila_tex.make_all(folder, only)
print("TEX geradas em %.1fs" % (time.time() - t0), flush=True)
CELL, COLS = 384, 5
names = list(paths)
rows = (len(names) + COLS - 1) // COLS
sheet = np.ones((rows * CELL, COLS * CELL, 4), np.float32)
for i, n in enumerate(names):
    img = bpy.data.images.load(paths[n])
    w, h = img.size
    a = np.array(img.pixels[:], np.float32).reshape(h, w, 4)
    bpy.data.images.remove(img)
    # 2×2 repetições para ver a emenda, reduzidas para a célula
    a2 = np.concatenate([np.concatenate([a, a], 1), np.concatenate([a, a], 1)], 0) if n not in ("Janela", "Lenha", "Luz") else a
    ys = (np.arange(CELL) * a2.shape[0] / CELL).astype(int)
    xs = (np.arange(CELL) * a2.shape[1] / CELL).astype(int)
    r, c = rows - 1 - i // COLS, i % COLS
    sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = a2[np.ix_(ys, xs)]
out = bpy.data.images.new("sheet", COLS * CELL, rows * CELL, alpha=True)
out.pixels.foreach_set(sheet.ravel())
out.filepath_raw = os.path.join(ROOT, "assets", "previews", "Vila_texturas.png")
out.file_format = "PNG"
out.save()
print("TEX folha:", " ".join(names), flush=True)
