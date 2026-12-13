"""vila_adornos — peças soltas da vila (sobre vila_kit.Kit): barraca de mercado, fonte, poste de tocha,
carroça, cerca de madeira, muro baixo de pedra, árvore frutífera, fardo de feno e espantalho.
Coordenadas em studs, Z para cima; yaw gira em volta de (x, y)."""
import math

from mathutils import Vector

from vila_parts import Rx, Ry, Rz, barrel, crate


def at(x, y, yaw, dx, dy):
    o = Rz(yaw) @ Vector((dx, dy, 0))
    return x + o.x, y + o.y


def stall(k, x, y, yaw, lona, goods="Fruta"):
    """Barraca de mercado: balcão virado para −Y local, 4 postes, toldo inclinado listrado com franja."""
    R = Rz(yaw)
    W, D = 8.0, 5.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = at(x, y, yaw, sx * (W / 2 - 0.3), sy * (D / 2 - 0.3))
            k.box((px, py, 0), (0.45, 0.45, 8.6 if sy > 0 else 7.4), "Madeira", rot=R)
    cx, cy = at(x, y, yaw, 0, -D / 2 + 1.0)
    k.box((cx, cy, 0), (W - 0.8, 1.8, 3.0), "Tabuas", rot=R)  # balcão
    k.box((cx, cy, 3.0), (W - 0.4, 2.2, 0.25), "Madeira", rot=R)
    bx, by = at(x, y, yaw, 0, D / 2 - 0.6)
    k.box((bx, by, 0), (W - 0.8, 0.3, 3.6), "Tabuas", rot=R)  # fundo baixo
    # toldo: de 8.9 (atrás) a 7.5 (frente), passando da frente
    a = math.atan2(1.4, D + 1.4)
    tx, ty = at(x, y, yaw, 0, -0.6)
    k.box((tx, ty, 8.25), (W + 1.0, D + 2.6, 0.18), lona, rot=R @ Rx(a), base=False)
    for i in range(8):  # franja recortada na frente
        fx, fy = at(x, y, yaw, -W / 2 - 0.25 + (i + 0.5) * (W + 0.5) / 8, -D / 2 - 1.9)
        k.box((fx, fy, 6.75), ((W + 0.5) / 8 - 0.12, 0.12, 0.7), lona, rot=R)
    # mercadoria no balcão
    for i in range(3):
        gx, gy = at(x, y, yaw, -2.4 + i * 2.4, -D / 2 + 1.0)
        k.cyl((gx, gy, 3.25), 0.9, 0.5, 8, "Tabuas", r2=1.05)  # cesto
        if goods == "Fruta":
            for j in range(5):
                ox, oy = at(gx, gy, yaw + j, 0.45 * math.cos(j * 1.3), 0.45 * math.sin(j * 1.3))
                k.blob((ox, oy, 3.7), 0.38, 0.38, 0.55, "Fruta", n=6)
        else:
            k.blob((gx, gy, 3.7), 0.9, 0.9, 0.7, goods, n=7)
    ox, oy = at(x, y, yaw, W / 2 + 0.9, -0.5)
    crate(k, ox, oy, s=1.6, yaw=yaw + 0.3)
    ox, oy = at(x, y, yaw, -W / 2 - 1.0, 0.6)
    barrel(k, ox, oy, s=0.8)


def fountain(k, x, y):
    """Fonte octogonal de cantaria: bacia larga com borda, pedestal, taça e pináculo; filetes de água."""
    n = 8
    r = 7.0
    k.cyl((x, y, 0), r + 0.8, 0.6, n, "Cantaria")  # degrau
    k.cyl((x, y, 0.6), r, 1.0, n, "Cantaria")
    for i in range(n):  # borda da bacia (parapeito)
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p0 = Vector((x + r * math.cos(a0), y + r * math.sin(a0), 1.6))
        p1 = Vector((x + r * math.cos(a1), y + r * math.sin(a1), 1.6))
        m = (p0 + p1) / 2
        inward = Vector((x, y, 1.6)) - m
        m += inward.normalized() * 0.55
        k.box(m, ((p1 - p0).length + 0.35, 1.1, 1.4), "Cantaria", rot=Rz(math.atan2(p1.y - p0.y, p1.x - p0.x)))
    k.cyl((x, y, 1.62), r - 1.0, 0.9, n * 2, "Agua")
    k.cyl((x, y, 1.6), 1.4, 4.4, 8, "Cantaria", r2=1.0)  # pedestal
    k.cyl((x, y, 6.0), 0.9, 1.3, 12, "Cantaria", r2=3.2)  # taça
    k.cyl((x, y, 7.3), 3.2, 0.35, 12, "Cantaria")
    k.cyl((x, y, 7.4), 2.75, 0.3, 12, "Agua")
    k.cyl((x, y, 7.3), 0.6, 2.6, 8, "Cantaria", r2=0.35)
    k.blob((x, y, 9.8), 0.7, 0.7, 1.0, "Bronze", n=6)
    for i in range(4):  # filetes caindo da taça
        a = math.pi / 4 + i * math.pi / 2
        p = (x + 3.15 * math.cos(a), y + 3.15 * math.sin(a))
        k.cyl((p[0], p[1], 2.4), 0.16, 5.0, 6, "Agua", r2=0.12)
    for i in range(4):  # bicas de bronze no pedestal
        a = i * math.pi / 2
        k.box((x + 1.5 * math.cos(a), y + 1.5 * math.sin(a), 4.3), (0.9, 0.4, 0.4), "Bronze", rot=Rz(a))


def lamp_post(k, x, y, yaw=0.0, h=11.0):
    """Poste de madeira com base de pedra, braço de ferro e lampião (vidro "Luz" + marcador de luz)."""
    k.cyl((x, y, 0), 1.0, 1.2, 8, "Pedra", r2=0.85)
    k.box((x, y, 1.0), (0.7, 0.7, h - 1.0), "Madeira", rot=Rz(yaw))
    k.box((x, y, h), (1.0, 1.0, 0.4), "Ferro", rot=Rz(yaw))
    ax, ay = at(x, y, yaw, 2.2, 0)
    k.beam((x, y, h - 0.6), (ax, ay, h - 0.6), 0.22, 0.22, "Ferro")
    bx, by = at(x, y, yaw, 1.1, 0)
    k.beam((x, y, h - 2.0), (bx, by, h - 0.6), 0.16, 0.16, "Ferro")
    k.beam((ax, ay, h - 0.6), (ax, ay, h - 1.3), 0.08, 0.08, "Ferro")
    k.box((ax, ay, h - 3.3), (0.9, 0.9, 0.15), "Ferro", rot=Rz(yaw))
    k.box((ax, ay, h - 3.15), (0.7, 0.7, 1.1), "Luz", rot=Rz(yaw))
    k.box((ax, ay, h - 2.05), (1.0, 1.0, 0.2), "Ferro", rot=Rz(yaw))
    k.cyl((ax, ay, h - 1.85), 0.55, 0.5, 4, "Ferro", r2=0.1, rot=Rz(yaw + math.pi / 4))
    k.marker("Luz", (ax, ay, h - 2.6))


def cart(k, x, y, yaw=0.0, load="Feno"):
    """Carroça de duas rodas com varais apoiados no chão e carga."""
    R = Rz(yaw)
    k.box((x, y, 2.2), (6.0, 3.6, 0.3), "Tabuas", rot=R)
    for sy in (-1, 1):
        px, py = at(x, y, yaw, 0, sy * 1.7)
        k.box((px, py, 2.5), (6.0, 0.25, 1.2), "Tabuas", rot=R)
    for sx in (-1, 1):
        px, py = at(x, y, yaw, sx * 2.9, 0)
        k.box((px, py, 2.5), (0.25, 3.4, 1.2), "Tabuas", rot=R)
    for sy in (-1, 1):  # rodas
        px, py = at(x, y, yaw, -0.4, sy * 2.15)
        k.cyl(Vector((px, py, 2.0)) - R @ Vector((0, 0.18 * sy, 0)), 2.0, 0.36, 12, "Madeira",
              rot=R @ Rx(sy * math.pi / 2))
        k.cyl(Vector((px, py, 2.0)) - R @ Vector((0, 0.3 * sy, 0)), 0.45, 0.6, 8, "Ferro", rot=R @ Rx(sy * math.pi / 2))
    for sy in (-1, 1):  # varais
        a = at(x, y, yaw, 2.9, sy * 1.2)
        b = at(x, y, yaw, 8.5, sy * 1.0)
        k.beam((a[0], a[1], 2.3), (b[0], b[1], 0.3), 0.3, 0.3, "Madeira")
    if load == "Feno":
        k.blob((x, y, 2.6), 2.8, 1.6, 2.2, "Feno", n=8)
    else:
        crate(k, *at(x, y, yaw, -1.4, 0), s=1.7, yaw=yaw, z=2.5)
        barrel(k, *at(x, y, yaw, 1.3, 0.3), s=0.7)


def fence(k, x0, y0, x1, y1, h=3.2, step=4.0):
    """Cerca de madeira de x0,y0 até x1,y1: mourões a cada `step` e duas travessas."""
    a, b = Vector((x0, y0, 0)), Vector((x1, y1, 0))
    d = b - a
    n = max(1, round(d.length / step))
    yaw = math.atan2(d.y, d.x)
    for i in range(n + 1):
        p = a + d * (i / n)
        k.box((p.x, p.y, 0), (0.5, 0.5, h + 0.3), "Madeira", rot=Rz(yaw + 0.05 * math.sin(i * 7)))
    for z in (h * 0.4, h * 0.85):
        k.beam((a.x, a.y, z), (b.x, b.y, z), 0.22, 0.4, "Tabuas")


def stone_wall(k, x0, y0, x1, y1, h=2.2, w=1.6):
    """Muro baixo de pedra seca com pedras de cobertura."""
    a, b = Vector((x0, y0, 0)), Vector((x1, y1, 0))
    d = b - a
    yaw = math.atan2(d.y, d.x)
    k.box((a + b) / 2 + Vector((0, 0, -1.5)), (d.length, w, h + 1.5), "Pedra", rot=Rz(yaw))
    t = 0.0
    while t < d.length - 0.5:
        s = min(k.rnd.uniform(1.6, 2.6), d.length - t)
        p = a + d.normalized() * (t + s / 2)
        k.box((p.x, p.y, h), (s - 0.15, w + 0.3, k.rnd.uniform(0.35, 0.6)), "Pedra", rot=Rz(yaw + k.rnd.uniform(-0.06, 0.06)))
        t += s


def fruit_tree(k, x, y, s=1.0):
    """Macieira baixa: tronco torto, galhos, copa de tufos e maçãs."""
    r = k.rnd
    top = Vector((x + r.uniform(-0.6, 0.6), y + r.uniform(-0.6, 0.6), 6.5 * s))
    k.beam((x, y, -0.5), top, 1.0 * s, 1.0 * s, "Madeira")
    for i in range(3):
        a = i * 2.1 + r.uniform(-0.3, 0.3)
        e = top + Vector((math.cos(a) * 3.0 * s, math.sin(a) * 3.0 * s, 1.8 * s))
        k.beam(top - Vector((0, 0, 1.0 * s)), e, 0.5 * s, 0.5 * s, "Madeira")
    k.blob(top + Vector((0, 0, -0.8 * s)), 5.0 * s, 5.0 * s, 5.2 * s, "Folhas", n=9)
    for i in range(4):
        a = i * 1.57 + r.uniform(0, 1)
        k.blob(top + Vector((math.cos(a) * 3.2 * s, math.sin(a) * 3.2 * s, 0.6 * s)), 3.0 * s, 3.0 * s, 3.2 * s, "Folhas", n=7)
    for i in range(9):
        a = r.uniform(0, 2 * math.pi)
        rr = r.uniform(3.0, 5.2) * s
        k.blob((top.x + math.cos(a) * rr, top.y + math.sin(a) * rr, top.z + r.uniform(0.2, 2.4) * s), 0.35, 0.35, 0.5, "Fruta", n=5)


def hay_bale(k, x, y, yaw=0.0):
    k.cyl(Vector((x, y, 1.3)) - Rz(yaw) @ Vector((0, 1.0, 0)), 1.3, 2.0, 12, "Feno", rot=Rz(yaw) @ Rx(-math.pi / 2))


def scarecrow(k, x, y, yaw=0.0):
    R = Rz(yaw)
    k.box((x, y, 0), (0.4, 0.4, 7.5), "Madeira", rot=R)
    a, b = at(x, y, yaw, -2.4, 0), at(x, y, yaw, 2.4, 0)
    k.beam((a[0], a[1], 5.4), (b[0], b[1], 5.4), 0.3, 0.3, "Madeira")
    k.box((x, y, 3.6), (2.2, 1.0, 2.4), "LonaAzul", rot=R)  # camisa
    for sx in (-1, 1):
        p = at(x, y, yaw, sx * 2.0, 0)
        k.blob((p[0], p[1], 4.9), 0.5, 0.4, 1.0, "Feno", n=5)
    k.blob((x, y, 6.1), 0.9, 0.9, 1.4, "Feno", n=7)  # cabeça
    k.cyl((x, y, 7.2), 1.7, 0.2, 10, "Feno")  # aba do chapéu
    k.cyl((x, y, 7.4), 0.9, 1.1, 10, "Feno", r2=0.6)
