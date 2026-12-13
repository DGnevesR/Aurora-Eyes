"""horta — Hortas e Pomar: canteiros de terra com fileiras de couve/ervas/flores, cerca de madeira com
porteira virada para o norte (+Y, para a praça), espantalho, celeiro vermelho com feno, carroça e
macieiras. Área ≈ 70 × 50 studs."""
import math

from vila_adornos import cart, fence, fruit_tree, hay_bale, scarecrow
from vila_parts import Ry, barrel, crate

VIEW_SCALE = 110
VIEW_Z = 2
X0, X1, Y0, Y1 = -34.0, 34.0, -24.0, 24.0


def bed(k, cx, cy, w, d, crop):
    k.box((cx, cy, -3.0), (w, d, 3.5), "Terra")
    for sx in (-1, 1):  # tábuas da borda
        k.box((cx + sx * (w / 2 - 0.2), cy, -0.2), (0.4, d, 0.9), "Tabuas")
    for sy in (-1, 1):
        k.box((cx, cy + sy * (d / 2 - 0.2), -0.2), (w, 0.4, 0.9), "Tabuas")
    rows = int((w - 1.5) // 2.6)
    for i in range(rows):
        x = cx - w / 2 + 1.6 + i * 2.6
        k.box((x, cy, 0.5), (1.4, d - 1.4, 0.35), "Terra")  # leira
        y = cy - d / 2 + 1.6
        while y < cy + d / 2 - 1.2:
            if crop == "Couve":
                k.blob((x, y, 0.75), 0.9, 0.9, 0.9, "Couve", n=7)
            elif crop == "Ervas":
                k.blob((x, y, 0.75), 0.5, 0.5, 1.6, "Ervas", n=5)
            else:
                k.blob((x, y, 0.75), 0.7, 0.7, 1.1, crop, n=6)
            y += 2.0


def barn(k, cx, cy):
    """Celeiro de tábuas vermelhas: telhado de duas águas, portão grande virado para −X, janela de feno."""
    W, D, H = 14.0, 18.0, 9.0  # W ao longo de x
    k.box((cx, cy, -2.0), (W + 1.0, D + 1.0, 2.3), "Pedra")
    k.box((cx, cy, 0.3), (W, D, H), "Celeiro")
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box((cx + sx * W / 2, cy + sy * D / 2, 0.3), (0.8, 0.8, H), "Madeira")
    # empena (triângulo) nas duas pontas de y
    rise = 5.5
    for sy in (-1, 1):
        y = cy + sy * (D / 2 - 0.2)
        pts = [(cx - W / 2, y, 0.3 + H), (cx + W / 2, y, 0.3 + H), (cx, y, 0.3 + H + rise)]
        k.extrude(pts, (0, -sy * 0.4, 0), "Celeiro")
        k.box((cx, y + sy * 0.1, H - 2.6), (3.0, 0.4, 3.2), "Tabuas")  # portinhola do feno
        k.box((cx, y + sy * 0.3, H + 1.2), (0.3, 0.6, 3.6), "Madeira", rot=None)
    a = math.atan2(rise, W / 2)
    L = math.hypot(W / 2, rise) + 1.4
    for sx in (-1, 1):
        k.box((cx + sx * (W / 4 + 0.35), cy, 0.3 + H + rise / 2 - 0.35), (L, D + 2.4, 0.5), "Telhado",
              rot=Ry(sx * a), base=False)
    k.box((cx, cy, 0.3 + H + rise - 0.1), (1.0, D + 2.6, 0.6), "Madeira")
    # portão grande (lado −X) com X de travessas
    gx = cx - W / 2 - 0.15
    k.box((gx, cy, 0.3), (0.4, 7.0, 7.0), "Tabuas")
    k.beam((gx - 0.25, cy - 3.3, 0.6), (gx - 0.25, cy + 3.3, 7.0), 0.3, 0.5, "Madeira")
    k.beam((gx - 0.25, cy + 3.3, 0.6), (gx - 0.25, cy - 3.3, 7.0), 0.3, 0.5, "Madeira")
    for i, (dx, dy) in enumerate(((-3.0, -4.0), (-3.2, -1.2), (-3.0, 4.5))):
        hay_bale(k, gx + dx, cy + dy, yaw=0.3 * i)
    k.blob((gx - 2.8, cy + 1.6, 0), 2.0, 2.0, 1.6, "Feno", n=8)


def build(k):
    # canteiros 2 × 3
    crops = ["Couve", "Ervas", "Flores", "Couve", "Flores", "Ervas"]
    i = 0
    for cy in (-11.0, 8.0):
        for cx in (-24.0, -9.0, 6.0):
            bed(k, cx, cy, 12.0, 14.0, crops[i])
            i += 1
    scarecrow(k, -1.5, -1.0, yaw=0.4)
    barn(k, 24.0, -5.0)
    # cerca em volta, com porteira (abertura) no lado norte
    fence(k, X0, Y0, X1, Y0)
    fence(k, X0, Y0, X0, Y1)
    fence(k, X1, Y0, X1, Y1)
    fence(k, X0, Y1, -6.0, Y1)
    fence(k, 2.0, Y1, X1, Y1)
    for sx in (-6.0, 2.0):  # mourões da porteira
        k.box((sx, Y1, 0), (0.8, 0.8, 4.6), "Madeira")
    # pomar ao sul (fora da cerca) e carroça na porteira
    for j, (x, y) in enumerate(((-28, -32), (-15, -35), (-2, -31), (11, -34), (24, -32))):
        fruit_tree(k, x, y, s=0.95 + 0.1 * (j % 2))
    cart(k, 9.0, 28.5, yaw=0.2, load="Feno")
    barrel(k, -10.0, 27.0, s=0.9)
    crate(k, -12.5, 27.5, s=1.6, yaw=0.3)
