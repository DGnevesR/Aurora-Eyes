"""vila_tex_guilda — texturas da guilda: brasão (escudo com águia) e estandarte/flâmula com o nome.
Registradas em vila_tex.TEXTURES (no fim de vila_tex). Linha 0 da matriz = base da imagem (v = 0)."""
import numpy as np

from vila_tex import fbm, rgb

RED, RED_D = rgb(150, 28, 30), rgb(96, 16, 18)
GOLD, GOLD_D = rgb(222, 176, 72), rgb(160, 116, 40)

_FONT = {
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
}


def text_mask(n, word, x0, y0, cell):
    """Máscara (n×n) com o texto em letras de bloco; (x0, y0) = canto de baixo à esquerda, em pixels."""
    m = np.zeros((n, n), bool)
    for li, ch in enumerate(word):
        rows = _FONT[ch]
        for r, line in enumerate(rows):
            for c, px in enumerate(line):
                if px == "#":
                    xa = int(x0 + (li * 6 + c) * cell)
                    ya = int(y0 + (6 - r) * cell)
                    m[ya:ya + int(cell) + 1, xa:xa + int(cell) + 1] = True
    return m


def eagle(x, y, cx, cy, s):
    """Águia heráldica estilizada (asas abertas para cima, corpo, cabeça, cauda), coordenadas 0–1."""
    dx, dy = (x - cx) / s, (y - cy) / s
    body = (dx / 0.22) ** 2 + (dy / 0.45) ** 2 < 1
    head = (dx ** 2 + (dy - 0.55) ** 2) < 0.16 ** 2
    beak = (dx > 0.1) & (dx < 0.3) & (np.abs(dy - 0.55) < 0.05)
    ax = np.abs(dx) - 0.12
    notch = 0.13 * (np.sin(ax * 34) > 0.2)  # penas recortadas na borda de cima
    feathers = (ax > 0) & (ax < 0.85) & (dy > -0.2 + 0.45 * ax) & (dy < 0.2 + 0.7 * ax - notch)
    tail = (dy < -0.35) & (dy > -0.8) & (np.abs(dx) < 0.1 + 0.3 * (-0.35 - dy))
    legs = (np.abs(np.abs(dx) - 0.2) < 0.05) & (dy < -0.3) & (dy > -0.6)
    return body | head | beak | feathers | tail | legs


def shield_mask(x, y, inset=0.0):
    """Escudo (mesma forma da peça do brasão): topo reto, lados retos até 45 %, ponta embaixo."""
    ax = np.abs(x - 0.5)
    side = ax < 0.5 - inset
    top = y < 1 - inset
    low = y > (0.45 * (ax / 0.5) ** 1.6) * (1 - 0) + inset * 1.2 - 0.0
    return side & top & (y > inset) & low


def brasao(n=512):
    y, x = np.mgrid[0:n, 0:n] / n
    col = RED * (0.85 + 0.25 * fbm(30, 3, 2301, n=n))[..., None]
    chief = y > 0.8
    col[chief] = rgb(36, 54, 110)
    for cx in (0.3, 0.5, 0.7):
        col[((x - cx) ** 2 + (y - 0.9) ** 2) < 0.035 ** 2] = GOLD
    em = eagle(x, y, 0.5, 0.42, 0.33)
    col[em] = GOLD * (0.85 + 0.3 * fbm(60, 2, 2302, n=n))[em][..., None]
    eye = ((x - 0.52) ** 2 + (y - 0.6) ** 2) < 0.012 ** 2
    col[eye] = RED_D
    ring = shield_mask(x, y, 0.0) & ~shield_mask(x, y, 0.05)
    col[ring] = GOLD_D
    col[~shield_mask(x, y, 0.0)] = GOLD_D
    return col


def guilda(n=512):
    """u 0–0,5: estandarte vermelho com águia dourada e GUILDA; u 0,5–1: flâmula vermelha com faixas."""
    y, x = np.mgrid[0:n, 0:n] / n
    left = x < 0.5
    lx = np.where(left, x, x - 0.5) * 2
    folds = 0.82 + 0.25 * np.sin(lx * np.pi * 4 + 0.4) ** 2
    col = RED * folds[..., None] * (0.88 + 0.2 * fbm(40, 3, 2401, n=n))[..., None]
    border = left & ((lx < 0.07) | (lx > 0.93) | (y > 0.95) | ((y > 0.14) & (y < 0.17)))
    col[border] = GOLD * 0.9
    fringe = left & (y < 0.14)
    col[fringe] = (GOLD * (0.65 + 0.35 * (np.sin(lx * 100) > 0))[..., None])[fringe]
    em = eagle(lx, y, 0.5, 0.64, 0.3) & left
    col[em] = GOLD
    cell = 0.8 * (n / 2) / 36
    txt = text_mask(n, "GUILDA", 0.1 * n / 2, 0.22 * n, cell) & left
    col[txt] = GOLD
    # flâmula
    stripe = (~left) & ((np.abs(y - 0.5) > 0.36) & (np.abs(y - 0.5) < 0.42))
    col[stripe] = GOLD
    star = (~left) & ((np.abs(lx - 0.25) + np.abs(y - 0.5)) < 0.1)
    col[star] = GOLD
    return col


EXTRA = {"Brasao": brasao, "Guilda": guilda}
