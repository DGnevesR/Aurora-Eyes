"""vila_tex_ponte — textura do piso da ponte de pedra: paralelepípedos retangulares em fiadas desencontradas,
abaulados, juntas de terra com um pouco de musgo. Registrada em vila_tex.TEXTURES (no fim de vila_tex).
Fiadas ao longo de u (a ponte põe u no sentido do comprimento)."""
import numpy as np

from vila_tex import N, _blocks, dots, fbm, lit, rgb, smooth


def paralelepipedo():
    n = N
    bid, dx, ypos, hrow, k = _blocks(n, n // 14, n // 12, n // 6, 3101, vary=0.12)
    dy = np.minimum(ypos, hrow - 1 - ypos)
    edge = np.minimum(dx, dy)
    rng = np.random.default_rng(3102)
    pal = np.array([rgb(140, 136, 128), rgb(124, 122, 118), rgb(152, 146, 134), rgb(114, 112, 110),
                    rgb(134, 126, 114), rgb(146, 142, 138)])
    col = pal[rng.integers(0, len(pal), k)][bid] * rng.uniform(0.9, 1.08, k)[bid][..., None]
    dome = smooth(1.5, 14, edge)
    h = dome + (fbm(30, 3, 3103) - 0.5) * 0.25 * dome
    col *= (0.4 + 0.6 * np.clip(lit(h, 7.0), 0, 1.15))[..., None]
    col *= (0.85 + 0.25 * fbm(60, 3, 3104))[..., None]
    junta = edge < 3.2
    jcol = rgb(92, 76, 56) * (0.75 + 0.4 * fbm(90, 2, 3105))[..., None]
    col[junta] = jcol[junta]
    m = np.clip((fbm(6, 4, 3106) - 0.56) / 0.12, 0, 1) * (1 - smooth(2, 9, edge))
    col = col * (1 - m[..., None]) + (rgb(86, 116, 46) * (0.7 + 0.5 * fbm(180, 2, 3107))[..., None]) * m[..., None]
    lich = dots(3108, 90, 2, 5) * (edge > 5)
    col = col * (1 - 0.4 * lich[..., None]) + rgb(170, 166, 128) * (0.4 * lich[..., None])
    return col


EXTRA = {"Paralelepipedo": paralelepipedo}
