"""posto_montanha_rocha — o PostoMontanha sem o terraço: casa e torre de vigia assentadas direto na rocha do
pico dos Montes da Guilda. A casa ganha um alicerce de pedra fundo (entra na rocha) e cada perna da torre
uma sapata de pedra funda, para o pico irregular "abraçar" as construções sem um bloco quadrado em volta.

  blender --background --factory-startup --python blender/vila_build.py -- posto_montanha_rocha
"""
import posto_montanha as B
from posto_montanha import MX0, MX1, MY, STONE, TCX, TCY, T_B0

VIEW_SCALE = B.VIEW_SCALE
VIEW_Z = B.VIEW_Z
FUNDO = 12.0  # quanto o alicerce e as sapatas descem abaixo do piso (somem dentro da rocha)


def alicerce(k):
    # alicerce de pedra, um pouco mais largo que a casa, descendo para dentro da rocha
    k.box(((MX0 + MX1) / 2, 0, -FUNDO), (MX1 - MX0 + 1.6, 2 * MY + 1.6, FUNDO + 0.6), "Pedra")
    # patamar da porta (os degraus da casa descem até ele)
    k.box((MX0 + 9.0, -MY - 2.6, -FUNDO), (6.4, 3.6, FUNDO), "Pedra")
    for (sx, sy) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        x, y = TCX + sx * T_B0, TCY + sy * T_B0
        k.box((x, y, -FUNDO), (2.4, 2.4, FUNDO + 1.2), "Pedra")
    # a torre fica ligada à casa por uma passarela de tábuas no nível do piso
    k.box(((MX1 + TCX - T_B0) / 2 + 0.6, TCY, -0.5), (TCX - T_B0 - MX1 + 1.2, 3.2, 0.5), "Tabuas")


def build(k):
    alicerce(k)
    B.house(k)
    B.tower(k)
