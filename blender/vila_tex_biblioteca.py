"""vila_tex_biblioteca — texturas da biblioteca: cobre com pátina (cúpula) e estandartes bordados.
Registradas em vila_tex.TEXTURES (no fim de vila_tex)."""
import numpy as np

from vila_tex import N, dots, fbm, lit, rgb, smooth


def cobre():
    """Chapas de cobre de cúpula: faixas verticais com costuras salientes, pátina verde-azulada
    escorrida, manchas de cobre aparecendo e rebites."""
    y, x = np.mgrid[0:N, 0:N]
    pw = N // 8
    sx = x % pw
    seam = np.minimum(sx, pw - sx)
    rows = (y % (N // 4))
    hseam = np.minimum(rows, N // 4 - rows)
    h = smooth(0, 10, seam) * 0.7 + smooth(0, 6, hseam) * 0.3 + (fbm(60, 3, 2101) - 0.5) * 0.15
    pat = rgb(96, 150, 128) * (0.8 + 0.35 * fbm(30, 4, 2102))[..., None]
    pat = pat * (1 - 0.25 * np.clip((fbm(10, 4, 2103, stretch=0.15) - 0.45) / 0.3, 0, 1))[..., None]
    copper = rgb(150, 92, 52) * (0.75 + 0.4 * fbm(50, 3, 2104))[..., None]
    expo = np.clip((fbm(8, 5, 2105) - 0.6) / 0.12, 0, 1) * 0.85
    expo = np.maximum(expo, (seam < 4) * 0.6)  # cobre aparece nas costuras gastas
    col = pat * (1 - expo[..., None]) + copper * expo[..., None]
    col *= (0.55 + 0.55 * np.clip(lit(h, 6.0), 0, 1.15))[..., None]
    riv = dots(2106, 220, 2, 3) * (seam < 7)
    col = col * (1 - 0.4 * riv[..., None]) + rgb(70, 110, 96) * (0.4 * riv[..., None])
    streak = np.clip((fbm(14, 4, 2107, stretch=0.1) - 0.55) / 0.25, 0, 1) * 0.3
    return col * (1 - streak)[..., None] + rgb(150, 200, 180) * streak[..., None] * 0.6


def _emblem_book(x, y, cx, cy, s):
    dx, dy = (x - cx) / s, (y - cy) / s
    pages = (np.abs(dx) < 1.0) & (dy > -0.55) & (dy < 0.45 - 0.25 * np.abs(dx))
    spine = np.abs(dx) < 0.06
    return pages & ~spine


def _emblem_shield(x, y, cx, cy, s):
    dx, dy = (x - cx) / s, (y - cy) / s
    body = (np.abs(dx) < 0.85) & (dy < 0.7) & (dy > -0.9 + 0.9 * dx ** 2)
    return body


def estandarte(n=512):
    """Duas metades (u 0–0,5 azul com livro; 0,5–1 vermelho com escudo e pena), borda dourada,
    franja e dobras sombreadas. v = 0 embaixo."""
    y, x = np.mgrid[0:n, 0:n] / n
    # linha 0 da matriz = base da imagem (v = 0) no Blender
    left = x < 0.5
    lx = np.where(left, x, x - 0.5) * 2  # 0–1 dentro da metade
    base = np.where(left[..., None], rgb(38, 58, 120), rgb(140, 30, 34))
    folds = 0.82 + 0.25 * np.sin(lx * np.pi * 5 + 0.6) ** 2
    col = base * folds[..., None] * (0.88 + 0.2 * fbm(40, 3, 2201, n=n))[..., None]
    gold = rgb(214, 170, 70)
    border = (lx < 0.08) | (lx > 0.92) | (y > 0.95) | ((y < 0.16) & (y > 0.12))
    col[border] = gold * 0.9
    col[(y < 0.12)] = (gold * (0.7 + 0.3 * (np.sin(lx * 90) > 0))[..., None])[(y < 0.12)]  # franja
    em_l = _emblem_book(lx, y, 0.5, 0.6, 0.28) & left
    col[em_l] = rgb(236, 220, 170)
    em_r = _emblem_shield(lx, y, 0.5, 0.58, 0.28) & ~left
    col[em_r] = gold
    quill = (np.abs((lx - 0.5) - (y - 0.58) * 0.6) < 0.025) & (np.abs(y - 0.58) < 0.22) & ~left
    col[quill] = rgb(240, 232, 210)
    star = (np.abs(lx - 0.5) + np.abs(y - 0.33) < 0.06)
    col[star] = gold
    return col


EXTRA = {"Cobre": cobre, "Estandarte": estandarte}
