"""cerca — trecho de cerca de madeira com 12 studs ao longo de X (centrado na origem)."""
from vila_adornos import fence

VIEW_SCALE = 20


def build(k):
    fence(k, -6, 0, 6, 0)
