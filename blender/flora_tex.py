"""flora_tex — texturas PINTADAS (numpy) da flora nova, no estilo "after" das referências (anime/stylized):
folhas em cartões recortados (cachos de folhas serrilhadas, pontas claras, miolo escuro e azulado,
contorno fino), casca com traços verticais e rachaduras, grama em lâminas e musgo pendurado.

Saída em assets/flora/tex/:
  FolhasA.png (1024², 2×2 casas de 512): Carvalho, Outono, Cerejeira, Pinheiro
  FolhasB.png (1024², 2×2 casas de 512): Salgueiro, Arbusto, Grama, Musgo
  CascaCarvalho / CascaBetula / CascaMorta / CascaCipreste .png (512×1024, repetem nos dois sentidos)
  e a folha de conferência assets/previews/Flora_texturas.png

  blender.exe --background --factory-startup --python blender/flora_tex.py
"""
import math
import os

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "flora", "tex")
PREVIEW = os.path.join(ROOT, "assets", "previews", "Flora_texturas.png")
CELL = 512
rng = np.random.default_rng(2026)

# casas de cada atlas (coluna, linha a partir de cima) — o flora2.py usa os mesmos nomes
ATLAS = {
    "FolhasA": ["Carvalho", "Outono", "Cerejeira", "Pinheiro"],
    "FolhasB": ["Salgueiro", "Arbusto", "Grama", "Musgo"],
}


def C(r, g, b):
    return np.array([r, g, b], dtype=np.float32) / 255.0


# ---------------------------------------------------------------------------------------------
# desenho
# ---------------------------------------------------------------------------------------------
def over(dst, x0, y0, rgb, a):
    """compõe (rgb, a) por cima de dst[y0:, x0:] (recorta na borda)"""
    h, w = a.shape
    H, W = dst.shape[:2]
    xa, ya = max(x0, 0), max(y0, 0)
    xb, yb = min(x0 + w, W), min(y0 + h, H)
    if xa >= xb or ya >= yb:
        return
    sa = a[ya - y0:yb - y0, xa - x0:xb - x0, None]
    sc = rgb[ya - y0:yb - y0, xa - x0:xb - x0]
    d = dst[ya:yb, xa:xb]
    out_a = sa + d[..., 3:4] * (1 - sa)
    d[..., :3] = (sc * sa + d[..., :3] * d[..., 3:4] * (1 - sa)) / np.maximum(out_a, 1e-6)
    d[..., 3:4] = out_a


def leaf(dst, cx, cy, ang, L, Wd, base, tip, serr=0.18, teeth=7, rib=True, edge=0.7, fold=0.82, round_tip=0.0):
    """uma folha: nasce em (cx, cy) e aponta para ang (rad, 0 = direita, imagem com y para baixo)"""
    R = int(L + Wd + 3)
    ys, xs = np.mgrid[-R:R + 1, -R:R + 1].astype(np.float32)
    ca, sa = math.cos(ang), math.sin(ang)
    lx = xs * ca + ys * sa
    ly = -xs * sa + ys * ca
    t = lx / L
    tt = np.clip(t, 0, 1)
    w = Wd * np.clip(np.sin(np.pi * np.clip(tt * (1 - round_tip * 0.3) + round_tip * 0.15, 0, 1)), 0, 1) ** 0.7 * (1 - 0.2 * tt)
    if serr > 0:
        saw = np.abs(((tt * teeth) % 1.0) - 0.5) * 2  # 1 nas pontas dos dentes
        w = w * (1 + serr * (saw - 0.5))
    inside = (w - np.abs(ly))
    a = np.clip(inside / 1.1, 0, 1) * ((t >= 0) & (t <= 1))
    g = np.clip(tt, 0, 1)[..., None] ** 0.85
    col = base[None, None, :] * (1 - g) + tip[None, None, :] * g
    col = col * np.where(ly[..., None] > 0, fold, 1.0)  # metade "dobrada" mais escura
    if rib:
        col = col * np.where((np.abs(ly) < 0.9)[..., None] & (t < 0.85)[..., None], 0.72, 1.0)
    col = col * np.where((inside < 1.6)[..., None], edge, 1.0)  # contorno fino
    over(dst, int(cx) - R, int(cy) - R, np.clip(col, 0, 1), a.astype(np.float32))


def line(dst, p0, p1, r0, r1, c0, c1):
    """traço grosso afinando (galhinho, agulha, lâmina de grama)"""
    x0, y0 = p0
    x1, y1 = p1
    R = int(max(r0, r1) + 2)
    xa, xb = int(min(x0, x1)) - R, int(max(x0, x1)) + R + 1
    ya, yb = int(min(y0, y1)) - R, int(max(y0, y1)) + R + 1
    ys, xs = np.mgrid[ya:yb, xa:xb].astype(np.float32)
    dx, dy = x1 - x0, y1 - y0
    L2 = max(dx * dx + dy * dy, 1e-6)
    t = np.clip(((xs - x0) * dx + (ys - y0) * dy) / L2, 0, 1)
    px, py = x0 + t * dx, y0 + t * dy
    d = np.sqrt((xs - px) ** 2 + (ys - py) ** 2)
    r = r0 + (r1 - r0) * t
    a = np.clip((r - d) / 0.9 + 0.5, 0, 1)
    col = c0[None, None, :] * (1 - t[..., None]) + c1[None, None, :] * t[..., None]
    over(dst, xa, ya, col, a.astype(np.float32))


def disc(dst, cx, cy, r, col, soft=1.0):
    R = int(r + 2)
    ys, xs = np.mgrid[-R:R + 1, -R:R + 1].astype(np.float32)
    d = np.sqrt(xs ** 2 + ys ** 2)
    a = np.clip((r - d) / soft, 0, 1)
    c = np.broadcast_to(col, (2 * R + 1, 2 * R + 1, 3)).copy()
    over(dst, int(cx) - R, int(cy) - R, c, a.astype(np.float32))


def mix(a, b, t):
    return a * (1 - t) + b * t


def cell():
    return np.zeros((CELL, CELL, 4), dtype=np.float32)


# ---------------------------------------------------------------------------------------------
# cartões de folhagem (512²; o "pé" do cartão fica embaixo no meio)
# ---------------------------------------------------------------------------------------------
def broadleaf(pal, n=160, L=(50, 74), Wd=(17, 25), serr=0.22, teeth=7, twig=C(84, 54, 36), cloud=(0.5, 0.46, 0.38, 0.35)):
    """cacho de folhas largas: as de trás (desenhadas primeiro) escuras/azuladas, as da frente claras"""
    d = cell()
    bx, by = CELL * 0.5, CELL * 0.96
    cxr, cyr, rx, ry = cloud[0] * CELL, cloud[1] * CELL, cloud[2] * CELL, cloud[3] * CELL
    # galhinhos do pé até o meio do cacho
    for k in range(6):
        tx = cxr + rng.uniform(-rx, rx) * 0.7
        ty = cyr + rng.uniform(-ry, ry) * 0.5
        line(d, (bx, by), (tx, ty), 6, 2, twig * 0.8, twig)
    pts = []
    for i in range(n):
        while True:
            u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
            if u * u + v * v <= 1:
                break
        pts.append((cxr + u * rx, cyr + v * ry, u, v))
    # ordem: de trás para frente (centro e baixo primeiro, borda de cima por último)
    pts.sort(key=lambda p: (-(p[3]) * 0.6 + (p[2] ** 2 + p[3] ** 2) ** 0.5))
    for i, (x, y, u, v) in enumerate(pts):
        depth = i / max(n - 1, 1)  # 0 = fundo, 1 = frente
        out = math.atan2(y - (cyr + ry * 0.6), x - cxr)
        ang = out + rng.uniform(-0.6, 0.6)
        light = np.clip(depth * 0.75 + (-v) * 0.25 + rng.uniform(-0.1, 0.1), 0, 1)
        base = mix(pal[0], pal[1], light)
        tip = mix(pal[2], pal[3], light)
        leaf(d, x, y, ang, rng.uniform(*L), rng.uniform(*Wd), base, tip, serr=serr, teeth=teeth)
    return d


def pine():
    d = cell()
    pal = (C(16, 58, 54), C(30, 96, 72), C(66, 140, 88), C(130, 196, 120))
    bx, by = CELL * 0.5, CELL * 0.97
    # ramo principal curvado e raminhos laterais com agulhas
    stem = [(bx, by)]
    for k in range(1, 9):
        stem.append((bx + math.sin(k * 0.5) * 12, by - k * CELL * 0.105))
    for k in range(len(stem) - 1):
        line(d, stem[k], stem[k + 1], 7 - k * 0.6, 6 - k * 0.6, C(70, 46, 32), C(92, 62, 40))
    for layer in range(2):
        for k in range(1, len(stem)):
            sx, sy = stem[k]
            span = (1 - k / len(stem)) * 0.85 + 0.25
            for side in (-1, 1):
                ex = sx + side * CELL * 0.42 * span
                ey = sy - CELL * 0.06
                line(d, (sx, sy), (ex, ey), 3, 1.5, C(70, 46, 32), C(92, 62, 40))
                m = int(26 * span) + 6
                for j in range(m):
                    t = j / m
                    px, py = sx + (ex - sx) * t, sy + (ey - sy) * t
                    shade = np.clip(layer * 0.55 + t * 0.35 + rng.uniform(-0.1, 0.1), 0, 1)
                    c0 = mix(pal[0], pal[1], shade)
                    c1 = mix(pal[2], pal[3], shade)
                    for s2 in (-1, 1):
                        a = math.atan2(ey - sy, ex - sx) + s2 * rng.uniform(0.5, 0.9) - side * 0.15
                        ln = rng.uniform(26, 40) * (1 - t * 0.35)
                        line(d, (px, py), (px + math.cos(a) * ln, py + math.sin(a) * ln), 2.4, 1.0, c0, c1)
            # topo
        for j in range(30):
            a = -math.pi / 2 + rng.uniform(-0.9, 0.9)
            ln = rng.uniform(25, 45)
            sx, sy = stem[-1]
            shade = 0.5 + layer * 0.4
            line(d, (sx, sy), (sx + math.cos(a) * ln, sy + math.sin(a) * ln), 2.4, 1.0, mix(pal[0], pal[1], shade), mix(pal[2], pal[3], shade))
    return d


def blossom():
    """cerejeira: flores de 5 pétalas em cachos + algumas folhinhas"""
    d = broadleaf((C(40, 96, 58), C(70, 140, 60), C(90, 160, 70), C(150, 210, 110)), n=26, L=(34, 48), Wd=(11, 15))
    pal = (C(196, 92, 140), C(236, 140, 182), C(252, 196, 222), C(255, 236, 244))
    cxr, cyr, rx, ry = CELL * 0.5, CELL * 0.44, CELL * 0.42, CELL * 0.38
    pts = []
    for _ in range(150):
        while True:
            u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
            if u * u + v * v <= 1:
                break
        pts.append((cxr + u * rx, cyr + v * ry, u, v))
    pts.sort(key=lambda p: -p[3])
    for i, (x, y, u, v) in enumerate(pts):
        depth = i / len(pts)
        light = np.clip(depth * 0.8 + rng.uniform(-0.1, 0.1), 0, 1)
        r = rng.uniform(9, 14)
        rot = rng.uniform(0, 2 * math.pi)
        for p in range(5):
            a = rot + p * 2 * math.pi / 5
            leaf(d, x, y, a, r * 1.25, r * 0.55, mix(pal[0], pal[1], light), mix(pal[2], pal[3], light),
                 serr=0, rib=False, edge=0.85, fold=0.93, round_tip=1.0)
        disc(d, x, y, r * 0.22, C(255, 220, 120))
    return d


def willow():
    """salgueiro: fios pendurados com folhinhas compridas"""
    d = cell()
    pal = (C(70, 110, 40), C(110, 150, 50), C(160, 196, 80), C(208, 232, 128))
    for s in range(13):
        x = CELL * (0.08 + 0.84 * s / 12) + rng.uniform(-10, 10)
        y = CELL * 0.03
        length = CELL * rng.uniform(0.75, 0.95)
        depth = rng.uniform(0, 1)
        line(d, (x, y), (x + rng.uniform(-14, 14), y + length), 2.5, 1.2, C(96, 80, 40), C(120, 110, 50))
        k = 0
        while k * 16 < length:
            t = k * 16 / length
            px = x + math.sin(t * 3 + s) * 6
            py = y + k * 16
            for side in (-1, 1):
                a = math.pi / 2 + side * rng.uniform(0.35, 0.7)
                light = np.clip(depth * 0.6 + t * 0.4, 0, 1)
                leaf(d, px, py, a, rng.uniform(26, 36), rng.uniform(5, 7), mix(pal[0], pal[1], light), mix(pal[2], pal[3], light),
                     serr=0, teeth=1, rib=True, edge=0.78)
            k += 1
    return d


def bush():
    """arbusto: folhas de samambaia serrilhadas, verde vivo (vídeo 1)"""
    d = cell()
    pal = (C(16, 86, 44), C(30, 140, 40), C(80, 200, 50), C(170, 240, 90))
    bx, by = CELL * 0.5, CELL * 0.98
    fronds = []
    for k in range(17):
        a = -math.pi / 2 + rng.uniform(-1.25, 1.25)
        L = CELL * rng.uniform(0.42, 0.58)
        fronds.append((a, L, rng.uniform(0, 1)))
    fronds.sort(key=lambda f: f[2])
    for a, L, depth in fronds:
        ex, ey = bx + math.cos(a) * L, by + math.sin(a) * L
        line(d, (bx, by), (ex, ey), 3.5, 1.2, mix(pal[0], pal[1], depth), mix(pal[1], pal[2], depth))
        n = 13
        for j in range(1, n):
            t = j / n
            px, py = bx + (ex - bx) * t, by + (ey - by) * t
            sz = (1 - t) ** 0.6 * 44 + 10
            light = np.clip(depth * 0.65 + t * 0.35, 0, 1)
            for side in (-1, 1):
                leaf(d, px, py, a + side * 1.05, sz, sz * 0.32, mix(pal[0], pal[1], light), mix(pal[2], pal[3], light),
                     serr=0.35, teeth=6, edge=0.72)
        leaf(d, ex, ey, a, 30, 10, mix(pal[1], pal[2], depth), pal[3], serr=0.35, teeth=6)
    return d


def grass():
    """tufo de grama: lâminas finas, base escura e ponta clara e amarelada"""
    d = cell()
    pal = (C(26, 84, 40), C(46, 130, 44), C(130, 210, 70), C(210, 240, 120))
    blades = []
    for k in range(70):
        x = CELL * 0.5 + rng.normal(0, CELL * 0.17)
        h = CELL * rng.uniform(0.45, 0.92)
        lean = rng.uniform(-0.45, 0.45) + (x - CELL * 0.5) / CELL * 0.9
        blades.append((x, h, lean, rng.uniform(0, 1)))
    blades.sort(key=lambda b: b[3])
    for x, h, lean, depth in blades:
        y0 = CELL * 0.99
        pts = [(x, y0)]
        for s in range(1, 5):
            t = s / 4
            pts.append((x + lean * h * t * t * 0.8, y0 - h * t))
        w = rng.uniform(5, 9)
        for s in range(4):
            t0, t1 = s / 4, (s + 1) / 4
            c0 = mix(mix(pal[0], pal[1], depth), mix(pal[2], pal[3], depth), t0)
            c1 = mix(mix(pal[0], pal[1], depth), mix(pal[2], pal[3], depth), t1)
            line(d, pts[s], pts[s + 1], w * (1 - t0 * 0.85), w * (1 - t1 * 0.85), c0, c1)
    return d


def moss_hang():
    """musgo pendurado (barba-de-velho): fios irregulares com tufos"""
    d = cell()
    pal = (C(70, 96, 52), C(110, 140, 70), C(160, 186, 110), C(206, 222, 160))
    for s in range(22):
        x = CELL * rng.uniform(0.1, 0.9)
        L = CELL * rng.uniform(0.4, 0.95)
        depth = rng.uniform(0, 1)
        y = 0
        px = x
        while y < L:
            ny = y + rng.uniform(10, 18)
            nx = px + rng.uniform(-5, 5)
            t = y / L
            c0 = mix(mix(pal[0], pal[1], depth), mix(pal[2], pal[3], depth), t * 0.6)
            line(d, (px, y), (nx, ny), 3.2 * (1 - t * 0.6), 2.8 * (1 - t * 0.6), c0, c0 * 1.05)
            if rng.uniform() < 0.5:
                disc(d, nx + rng.uniform(-4, 4), ny, rng.uniform(3, 6) * (1 - t * 0.5), mix(c0, pal[3], 0.4))
            px, y = nx, ny
    return d


# ---------------------------------------------------------------------------------------------
# cascas (512 × 1024, repetem): x = volta do tronco, y = ao longo
# ---------------------------------------------------------------------------------------------
BW, BH = 512, 1024
xs = np.arange(BW, dtype=np.float32)[None, :] / BW
ys_ = np.arange(BH, dtype=np.float32)[:, None] / BH


def pnoise(kx_max, ky_max, n, amp=1.0):
    out = np.zeros((BH, BW), dtype=np.float32)
    for _ in range(n):
        kx = rng.integers(1, kx_max + 1)
        ky = rng.integers(0, ky_max + 1)
        out += np.sin(2 * np.pi * (kx * xs + ky * ys_) + rng.uniform(0, 2 * np.pi)) / (kx ** 0.6)
    out -= out.min()
    return out / max(out.max(), 1e-6) * amp


def bark(dark, mid, light, cracks=9, crack_w=0.10, stripes=34):
    wob = pnoise(3, 3, 6) * 0.12
    fib = pnoise(stripes, 2, 30)  # traços verticais
    plates = np.abs(np.sin(np.pi * (xs * cracks + wob * cracks + pnoise(2, 5, 4) * 0.8)))
    crack = np.clip(1 - plates / crack_w, 0, 1) ** 1.2  # 1 dentro da rachadura
    tone = np.clip(0.25 + fib * 0.75, 0, 1)
    rgb = mix(mid[None, None, :], light[None, None, :], (tone ** 1.8)[..., None])
    rgb = mix(rgb, dark[None, None, :], (np.clip(1 - tone, 0, 1) ** 3)[..., None] * 0.6)
    rgb = mix(rgb, dark[None, None, :] * 0.8, crack[..., None])
    edge = np.clip(1 - plates / (crack_w * 2.6), 0, 1) - crack  # beirada clara da placa
    rgb = mix(rgb, light[None, None, :], np.clip(edge, 0, 1)[..., None] * 0.35)
    return rgb


def birch():
    base = C(232, 228, 218)
    rgb = np.broadcast_to(base, (BH, BW, 3)).copy()
    streak = pnoise(28, 2, 20)
    rgb = mix(rgb, C(196, 192, 184)[None, None, :], (streak ** 3)[..., None] * 0.6)
    img = np.concatenate([rgb, np.ones((BH, BW, 1), np.float32)], axis=2)
    for _ in range(70):  # lenticelas: traços horizontais escuros que dão a volta
        x, y = rng.uniform(0, BW), rng.uniform(0, BH)
        w, h = rng.uniform(30, 120), rng.uniform(3, 9)
        for dx in (-BW, 0, BW):
            for dy in (-BH, 0, BH):
                line(img, (x + dx, y + dy), (x + dx + w, y + dy + rng.uniform(-3, 3)), h, h * 0.5, C(40, 36, 34), C(70, 64, 60))
    return img[..., :3]


# ---------------------------------------------------------------------------------------------
def save(name, rgba):
    h, w = rgba.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels[:] = np.ascontiguousarray(rgba[::-1]).ravel()
    img.filepath_raw = os.path.join(OUT, name + ".png")
    img.file_format = "PNG"
    img.save()


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)

CARDS = {
    "Carvalho": lambda: broadleaf((C(22, 70, 62), C(46, 124, 54), C(96, 176, 62), C(178, 230, 104))),
    "Outono": lambda: broadleaf((C(170, 60, 16), C(226, 120, 20), C(250, 176, 40), C(255, 226, 110)), n=180, L=(44, 64), Wd=(17, 24), serr=0.3, teeth=5),
    "Cerejeira": blossom,
    "Pinheiro": pine,
    "Salgueiro": willow,
    "Arbusto": bush,
    "Grama": grass,
    "Musgo": moss_hang,
}
cards = {}
for atlas, names in ATLAS.items():
    big = np.zeros((CELL * 2, CELL * 2, 4), dtype=np.float32)
    for i, nm in enumerate(names):
        c = CARDS[nm]()
        cards[nm] = c
        col, row = i % 2, i // 2
        big[row * CELL:(row + 1) * CELL, col * CELL:(col + 1) * CELL] = c
    # sangria da cor por baixo do alfa (evita contorno preto/branco no mipmap)
    rgb = big[..., :3]
    a = big[..., 3:4]
    rgb[:] = np.where(a > 0.02, rgb, np.array([0.2, 0.35, 0.18], np.float32))
    save(atlas, big)

barks = {
    "CascaCarvalho": bark(C(46, 30, 24), C(104, 70, 46), C(160, 116, 74)),
    "CascaMorta": bark(C(60, 54, 50), C(120, 108, 96), C(176, 166, 150), cracks=7, crack_w=0.12),
    "CascaCipreste": bark(C(70, 38, 30), C(132, 80, 56), C(186, 130, 90), cracks=14, crack_w=0.08, stripes=50),
    "CascaBetula": birch(),
}
for nm, rgb in barks.items():
    save(nm, np.concatenate([rgb, np.ones((BH, BW, 1), np.float32)], axis=2))

# ---- folha de conferência: 8 cartões em cima de cinza claro + 4 cascas -------------------------
sheet = np.full((CELL * 2 + BH // 2 + 40, CELL * 4, 3), 0.86, dtype=np.float32)
for i, nm in enumerate(ATLAS["FolhasA"] + ATLAS["FolhasB"]):
    c = cards[nm]
    x0, y0 = (i % 4) * CELL, (i // 4) * CELL
    sheet[y0:y0 + CELL, x0:x0 + CELL] = mix(sheet[y0:y0 + CELL, x0:x0 + CELL], c[..., :3], c[..., 3:4])
for i, nm in enumerate(barks):
    rgb = barks[nm][::2, ::2]
    sheet[CELL * 2 + 40:, i * CELL:i * CELL + BW // 2] = rgb[: sheet.shape[0] - CELL * 2 - 40]
pv = bpy.data.images.new("Flora_texturas", sheet.shape[1], sheet.shape[0], alpha=False)
pv.pixels[:] = np.concatenate([sheet, np.ones(sheet.shape[:2] + (1,), np.float32)], axis=2)[::-1].ravel()
pv.filepath_raw = PREVIEW
pv.file_format = "PNG"
pv.save()
print("FLORA_TEX: ok →", OUT, flush=True)
