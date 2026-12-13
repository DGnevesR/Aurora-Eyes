"""vila_tex_igreja — texturas da igreja (e de outras construções de pedra lavrada): cantaria, vitral,
rosácea, mostrador do relógio e bronze dos sinos. Registradas em vila_tex.TEXTURES (no fim de vila_tex)."""
import math

import numpy as np

from vila_tex import N, _blocks, cracks, dots, fbm, lit, per_cell, rgb, smooth, voronoi


def cantaria():
    """Pedra lavrada em fiadas regulares: blocos retangulares com quinas chanfradas, juntas finas,
    manchas de chuva escorrendo, líquen e lascas."""
    bid, dx, ypos, hrow, k = _blocks(N, N // 8, 150, 300, 1601, vary=0.12)
    pal = [rgb(156, 146, 128), rgb(142, 134, 120), rgb(166, 156, 138), rgb(132, 126, 116), rgb(150, 138, 118),
           rgb(146, 142, 132), rgb(138, 128, 110)]
    col = per_cell(bid, k, 1602, pal, 0.06)
    edge = np.minimum(dx, np.minimum(ypos, hrow - 1 - ypos))
    bevel = smooth(1.5, 12, edge)
    h = bevel * 0.8 + (fbm(40, 4, 1603) - 0.5) * 0.25 * bevel
    col *= (0.86 + 0.2 * fbm(80, 3, 1604))[..., None]
    col *= (0.42 + 0.62 * np.clip(lit(h, 8.0), 0, 1.15))[..., None]
    streak = np.clip((fbm(12, 4, 1605, stretch=0.12) - 0.5) / 0.3, 0, 1) * 0.22  # escorridos de chuva
    col *= (1 - streak)[..., None]
    joint = edge < 2.5
    col[joint] = (rgb(110, 104, 94) * (0.8 + 0.3 * fbm(120, 2, 1606))[..., None])[joint]
    chips = dots(1607, 120, 3, 9) * (edge < 14)
    col *= (1 - 0.35 * chips)[..., None]
    lich = dots(1608, 180, 2, 6) * (edge > 6)
    col = col * (1 - 0.5 * lich[..., None]) + rgb(170, 168, 120) * (0.5 * lich[..., None])
    m = fbm(5, 4, 1609)
    moss = np.clip((m - 0.62) / 0.1, 0, 1) * (1 - smooth(2, 18, edge)) * 0.9
    col = col * (1 - moss[..., None]) + (rgb(92, 116, 50) * (0.7 + 0.5 * fbm(150, 2, 1610))[..., None]) * moss[..., None]
    cr = cracks(1611, 8, 30, 120) * (edge > 4)
    col *= (1 - 0.35 * cr)[..., None]
    return col


_GLASS = [rgb(180, 36, 40), rgb(40, 70, 170), rgb(230, 170, 40), rgb(50, 130, 70), rgb(120, 50, 140),
          rgb(60, 140, 190), rgb(220, 110, 40)]


def vitral(n=512):
    """Vitral de janela ogival (UV 0–1): vidros coloridos em células, chumbo escuro, faixa da borda e uma
    cruz/figura central clara."""
    cid, f1, edge, k = voronoi(5, 9, 1701, sx=1.0, n=n)
    col = per_cell(cid, k, 1702, _GLASS, 0.12)
    y, x = np.mgrid[0:n, 0:n] / n
    glow = 0.75 + 0.45 * np.clip(1.2 - np.abs(x - 0.5) * 2, 0, 1) * (0.6 + 0.4 * y)
    col *= glow[..., None]
    col *= (0.85 + 0.3 * fbm(30, 3, 1703, n=n))[..., None]
    border = (x < 0.07) | (x > 0.93) | (y < 0.05)
    col[border] = rgb(200, 150, 50)
    cross = ((np.abs(x - 0.5) < 0.05) & (y > 0.3) & (y < 0.8)) | ((np.abs(y - 0.62) < 0.04) & (np.abs(x - 0.5) < 0.2))
    col[cross] = rgb(240, 226, 170)
    lead = (edge < 2.2) | (np.abs(x - 0.07) < 0.012) | (np.abs(x - 0.93) < 0.012) | (np.abs(y - 0.05) < 0.01)
    lead |= (np.abs(np.abs(x - 0.5) - 0.05) < 0.008) & (y > 0.3) & (y < 0.8)
    col[lead] = rgb(34, 30, 30)
    return col


def rosacea(n=512):
    """Rosácea (UV radial 0–1): pétalas coloridas em 12 setores, anéis de pedra e chumbo."""
    y, x = np.mgrid[0:n, 0:n] / n
    dx, dy = x - 0.5, y - 0.5
    r = np.sqrt(dx * dx + dy * dy) * 2
    a = (np.arctan2(dy, dx) + math.pi) / (2 * math.pi)
    sect = np.floor(a * 12).astype(int)
    pal = np.array(_GLASS)
    col = pal[(sect + (r > 0.55)) % len(_GLASS)]
    petal = np.abs(((a * 12) % 1) - 0.5) * 2  # 0 no meio da pétala
    shape = r < (0.35 + 0.5 * (1 - petal ** 2))
    col = np.where(shape[..., None], col * 1.1, pal[(sect + 3) % len(_GLASS)] * 0.8)
    col *= (0.8 + 0.3 * fbm(24, 3, 1801, n=n))[..., None]
    center = r < 0.18
    col[center] = rgb(230, 180, 60)
    stone = rgb(150, 140, 122)
    for (r0, w) in ((0.18, 0.035), (0.55, 0.03), (0.92, 0.08)):
        col[np.abs(r - r0) < w] = stone
    spokes = (np.abs(((a * 12) % 1) - 0.0) < 0.02) | (np.abs(((a * 12) % 1) - 1.0) < 0.02)
    col[spokes & (r > 0.18) & (r < 0.92)] = stone * 0.9
    lead = (np.abs(petal - 0.6) < 0.03) & (r > 0.2) & (r < 0.85)
    col[lead] = rgb(34, 30, 30)
    col[r > 1.0] = stone * 0.8
    return col


def relogio(n=256):
    """Mostrador do relógio (UV radial 0–1): fundo creme, marcas das horas, ponteiros e aro escuro."""
    y, x = np.mgrid[0:n, 0:n] / n
    dx, dy = x - 0.5, y - 0.5
    r = np.sqrt(dx * dx + dy * dy) * 2
    a = np.arctan2(dy, dx)
    col = np.ones((n, n, 3)) * rgb(226, 214, 180)
    col *= (0.9 + 0.12 * fbm(16, 3, 1901, n=n))[..., None]
    for i in range(12):
        t = 2 * math.pi * i / 12
        ang = np.abs(np.angle(np.exp(1j * (a - t))))
        tick = (ang < (0.05 if i % 3 else 0.09)) & (r > 0.66) & (r < 0.84)
        col[tick] = rgb(40, 34, 30)
    def hand(t, length, width):
        px, py = math.cos(t), math.sin(t)
        along = dx * 2 * px + dy * 2 * py
        perp = np.abs(-dx * 2 * py + dy * 2 * px)
        return (along > -0.06) & (along < length) & (perp < width)
    col[hand(math.radians(60), 0.45, 0.045)] = rgb(30, 26, 24)
    col[hand(math.radians(160), 0.7, 0.03)] = rgb(30, 26, 24)
    col[r < 0.07] = rgb(150, 110, 40)
    col[(r > 0.88) & (r < 1.0)] = rgb(54, 46, 40)
    col[r >= 1.0] = rgb(130, 122, 108)
    return col


def bronze():
    """Bronze velho dos sinos: dourado escuro com pátina verde nas partes baixas."""
    col = rgb(150, 112, 52) * (0.75 + 0.4 * fbm(20, 4, 2001))[..., None]
    pat = np.clip((fbm(6, 4, 2002) - 0.55) / 0.15, 0, 1) * 0.7
    return col * (1 - pat[..., None]) + rgb(80, 130, 110) * pat[..., None]


EXTRA = {"Cantaria": cantaria, "Vitral": vitral, "Rosacea": rosacea, "Relogio": relogio, "Bronze": bronze}
