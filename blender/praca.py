"""praca — Praça Central (mercado): calçamento redondo com meio-fio, fonte no centro, barracas de feira
viradas para a fonte, bancos, postes de tocha, barris, caixotes e uma carroça. Norte = +Y local
(na vila, virado para a igreja). As aberturas entre as barracas ficam nas saídas dos caminhos."""
import math

from mathutils import Vector

from vila_adornos import at, cart, fountain, lamp_post, stall
from vila_parts import Rz, barrel, bench, crate

R_PRACA = 34.0
VIEW_SCALE = 96
VIEW_Z = 2


def build(k):
    # chão: disco de calçamento com saia funda (encaixa no terreno) e anel de cantaria em volta da fonte
    n = 48
    poly = [Vector((R_PRACA * math.cos(2 * math.pi * i / n), R_PRACA * math.sin(2 * math.pi * i / n), -6.0)) for i in range(n)]
    k.extrude(poly, (0, 0, 6.25), "Calcamento")
    ring = [Vector((12.5 * math.cos(2 * math.pi * i / n), 12.5 * math.sin(2 * math.pi * i / n), 0.25)) for i in range(n)]
    k.extrude(ring, (0, 0, 0.08), "Cantaria")
    for i in range(n):  # meio-fio de pedras
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p0 = Vector((R_PRACA * math.cos(a0), R_PRACA * math.sin(a0), 0))
        p1 = Vector((R_PRACA * math.cos(a1), R_PRACA * math.sin(a1), 0))
        m = (p0 + p1) / 2 * 0.985
        k.box(m + Vector((0, 0, -1.0)), ((p1 - p0).length - 0.2, 1.4, 1.5 + k.rnd.uniform(0, 0.35)), "Pedra",
              rot=Rz(math.atan2(p1.y - p0.y, p1.x - p0.x)))
    fountain(k, 0, 0)
    # barracas (ângulos livres para os caminhos: N 90°, NE 45°, L 0°, S 270°, SE 315°, O 180°)
    lonas = ["LonaVermelha", "LonaAzul", "LonaVerde", "LonaAmarela", "LonaVermelha", "LonaAzul"]
    goods = ["Fruta", "Couve", "Ervas", "Fruta", "Flores", "Couve"]
    for i, deg in enumerate((22, 68, 135, 225, 248, 158)):
        a = math.radians(deg)
        x, y = 23.5 * math.cos(a), 23.5 * math.sin(a)
        stall(k, x, y, a - math.pi / 2, lonas[i], goods[i])
    # bancos em volta da fonte, virados para ela
    for deg in (0, 90, 180, 270):
        a = math.radians(deg + 45)
        bench(k, 15.0 * math.cos(a), 15.0 * math.sin(a), yaw=a + math.pi / 2, length=5.0)
    # postes de tocha na borda, perto das saídas
    for deg in (80, 100, 350, 10, 260, 280, 190, 170):
        a = math.radians(deg)
        lamp_post(k, 31.0 * math.cos(a), 31.0 * math.sin(a), yaw=a + math.pi)
    # barris e caixotes entre as barracas
    for deg in (100, 190, 300):
        a = math.radians(deg)
        x, y = 27.0 * math.cos(a), 27.0 * math.sin(a)
        barrel(k, x, y, s=0.9)
        ox, oy = at(x, y, a, 0, 2.4)
        crate(k, ox, oy, s=1.7, yaw=a)
        crate(k, ox, oy, s=1.3, yaw=a + 0.5, z=1.7)
    a = math.radians(205)
    cart(k, 28.0 * math.cos(a), 28.0 * math.sin(a), yaw=a + math.pi / 2, load="Caixas")
