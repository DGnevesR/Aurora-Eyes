"""ui_sheet — folha de contato das imagens da interface (assets/ui/*.png) sobre um fundo cinza-esverdeado,
para conferir transparência e acabamento. Saída: assets/previews/UI_folha.png
  blender.exe --background --factory-startup --python blender/ui_sheet.py -- [nomes separados por vírgula]
"""
import os
import sys

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "ui")
OUT = os.path.join(ROOT, "assets", "previews", "UI_folha.png")
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
names = argv[0].split(",") if argv else sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))

W, PAD = 1600, 16
bg = np.array([0.36, 0.42, 0.38, 1.0], dtype=np.float32)
imgs = []
for n in names:
    im = bpy.data.images.load(os.path.join(SRC, n + ".png"))
    w, h = im.size
    px = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    scale = 1
    if w > 760 or h > 560:
        scale = 2
        px = px[::2, ::2]
        w, h = w // 2, h // 2
    imgs.append((n, px, w, h))

# prateleiras
rows, x, y, rowh = [], PAD, PAD, 0
place = []
for n, px, w, h in imgs:
    if x + w + PAD > W:
        x, y, rowh = PAD, y + rowh + PAD, 0
    place.append((px, x, y, w, h))
    x += w + PAD
    rowh = max(rowh, h)
H = y + rowh + PAD
canvas = np.tile(bg, (H, W, 1))
# xadrez leve para ver a transparência
yy, xx = np.mgrid[0:H, 0:W]
chk = ((xx // 16 + yy // 16) % 2 == 0)
canvas[chk, :3] *= 0.9
for px, x, y, w, h in place:
    top = H - y - h  # imagens do Blender começam embaixo
    a = px[:, :, 3:4]
    region = canvas[top:top + h, x:x + w]
    region[:, :, :3] = px[:, :, :3] * a + region[:, :, :3] * (1 - a)
out = bpy.data.images.new("folha", W, H, alpha=True)
out.pixels[:] = canvas.ravel()
out.filepath_raw = OUT
out.file_format = "PNG"
out.save()
print("folha:", OUT, W, "x", H)
