"""muro_pedra — trecho de muro baixo de pedra seca com 12 studs ao longo de X (centrado na origem)."""
from vila_adornos import stone_wall

VIEW_SCALE = 20


def build(k):
    stone_wall(k, -6, 0, 6, 0)
