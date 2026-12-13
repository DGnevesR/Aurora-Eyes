"""vila_tex_torre — textura das runas da torre do mago (azul brilhante; no Roblox vira Neon pulsando).
Registrada em vila_tex.TEXTURES (no fim de vila_tex)."""
import numpy as np

from vila_tex import fbm, rgb


def runa(n=128):
    y, x = np.mgrid[0:n, 0:n] / n
    core = np.clip(1 - np.abs(x - 0.5) * 2.2, 0, 1)
    return rgb(70, 160, 255) * (0.7 + 0.3 * fbm(8, 2, 2501, n=n))[..., None] + rgb(200, 240, 255) * (core ** 3)[..., None] * 0.6


EXTRA = {"Runa": runa}
