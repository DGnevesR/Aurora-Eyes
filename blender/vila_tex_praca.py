"""vila_tex_praca — texturas da praça, das hortas e dos adornos da vila: lonas listradas das barracas,
folhagem das árvores do pomar, frutas, tábuas vermelhas do celeiro e feno.
Registradas em vila_tex.TEXTURES (no fim de vila_tex). Linha 0 da matriz = base da imagem (v = 0)."""
import numpy as np

from vila_tex import N, _wood, dots, fbm, lit, rgb


def _lona(c1, c2, seed, n=512):
    """Lona listrada (listras ao longo de v), com trama, dobras e sujeira."""
    y, x = np.mgrid[0:n, 0:n] / n
    band = (np.floor(x * 6) % 2) == 0
    col = np.where(band[..., None], c1, c2)
    weave = 0.5 + 0.5 * np.sin(x * n * 1.6) * np.sin(y * n * 1.6)
    col = col * (0.9 + 0.1 * weave)[..., None]
    fold = fbm(3, 3, seed, n=n, stretch=4.0)
    col *= (0.8 + 0.3 * fold)[..., None]
    dirt = np.clip((fbm(10, 4, seed + 1, n=n) - 0.62) / 0.2, 0, 1) * 0.35
    col = col * (1 - dirt[..., None]) + rgb(96, 82, 60) * dirt[..., None]
    edge = np.abs(np.mod(x * 6, 1.0) - 0.5) > 0.47  # costura entre as listras
    col[edge] *= 0.75
    return col


CREME = rgb(232, 218, 186)


def lona_vermelha():
    return _lona(rgb(176, 46, 40), CREME, 2601)


def lona_azul():
    return _lona(rgb(52, 92, 160), CREME, 2611)


def lona_verde():
    return _lona(rgb(64, 128, 70), CREME, 2621)


def lona_amarela():
    return _lona(rgb(222, 168, 52), rgb(150, 62, 40), 2631)


def folhas():
    """Copa das árvores do pomar: folhas sobrepostas, verde vivo com luz de cima."""
    h = fbm(26, 5, 2701)
    leaf = dots(2702, 900, 6, 14)
    h = h * 0.6 + leaf * 0.6
    col = rgb(70, 126, 50) * (0.45 + 0.65 * lit(h, 9.0))[..., None]
    col += rgb(40, 30, 0) * np.clip((fbm(6, 3, 2703) - 0.55) * 2, 0, 1)[..., None]
    return col


def fruta(n=256):
    """Maçãs vermelhas com brilho (frutas nas árvores e nos cestos)."""
    y, x = np.mgrid[0:n, 0:n] / n
    col = rgb(186, 36, 34) * (0.7 + 0.4 * fbm(8, 3, 2801, n=n))[..., None]
    g = np.clip(1 - np.sqrt((x - 0.35) ** 2 + (y - 0.65) ** 2) * 4, 0, 1)
    col += rgb(255, 230, 200) * (g ** 3)[..., None] * 0.5
    yel = np.clip((fbm(4, 3, 2802, n=n) - 0.6) * 3, 0, 1)
    return col * (1 - 0.5 * yel[..., None]) + rgb(220, 170, 60) * (0.5 * yel[..., None])


def celeiro():
    """Tábuas de pé pintadas de vermelho celeiro, tinta gasta mostrando a madeira."""
    wood = _wood(rgb(150, 108, 70), 2901, 40.0, plank_h=96, nails=True)
    paint = rgb(150, 44, 36) * (0.8 + 0.3 * fbm(20, 3, 2902))[..., None]
    worn = np.clip((fbm(12, 4, 2903) - 0.6) / 0.15, 0, 1)
    shade = wood.mean(axis=2, keepdims=True) / max(1e-3, float(wood.mean()))
    return paint * shade * (1 - worn[..., None]) + wood * worn[..., None]


def feno():
    """Feno: fios dourados na horizontal."""
    s = fbm(220, 2, 3001, stretch=10.0)
    col = rgb(206, 170, 86) * (0.55 + 0.6 * s)[..., None]
    col *= (0.8 + 0.3 * fbm(14, 3, 3002))[..., None]
    return col


def couve(n=512):
    """Folhas de horta (couves/alfaces): verde-claro com nervuras."""
    h = fbm(18, 5, 3101, n=n)
    col = rgb(110, 160, 70) * (0.5 + 0.6 * lit(h, 10.0))[..., None]
    vein = np.abs(np.sin((fbm(5, 3, 3102, n=n) * 20))) > 0.97
    col[vein] = col[vein] * 0.6 + rgb(220, 236, 180) * 0.4
    return col


EXTRA = {"LonaVermelha": lona_vermelha, "LonaAzul": lona_azul, "LonaVerde": lona_verde,
         "LonaAmarela": lona_amarela, "Folhas": folhas, "Fruta": fruta, "Celeiro": celeiro, "Feno": feno,
         "Couve": couve}
