"""carroca — carroça de duas rodas com caixas e barril (vila_adornos.cart)."""
from vila_adornos import cart

VIEW_SCALE = 24


def build(k):
    cart(k, 0, 0, load="Caixas")
