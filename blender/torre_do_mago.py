"""torre_do_mago — torre do mago do print.

Fuste de cantaria com dez faces em três seções (pilastras na base, cornijas e taludes), pórtico de entrada
ogival com runas nos pilares, escada em espiral por fora com parapeito subindo até a varanda em mísulas,
vitrais e janelas ogivais, runas azuis brilhantes em colunas pelas faces (VillageFX: Neon pulsando + luz),
hera, galeria aberta de arcos ogivais, agulha de ardósia com saia, nervuras de bronze, agulhas menores,
lucarnas e pináculo. Chão redondo calçado com meio-fio e pedras soltas. Origem = centro do chão;
frente = −Y.
"""
import math

import vila_gotico as G
import vila_mago as M
from vila_parts import Rz

VIEW_SCALE = 104
VIEW_Z = 34

SECTIONS = [(0.0, 13.0, 7.4), (13.0, 27.0, 6.6), (27.0, 40.0, 5.9)]
Z_TOP = 40.0
THETA0 = -0.25  # começo da escada (lado leste), sobe anti-horário
TURNS = 1.7


def ground(k):
    k.cyl((0, 0, -6.0), 13.0, 6.0, 28, "Pedra", cap_mat="Calcamento")
    for i in range(30):
        a = 2 * math.pi * (i + 0.5) / 30
        k.box((math.cos(a) * 12.75, math.sin(a) * 12.75, -0.2), (2.75, 0.9, 0.5), "Cantaria", rot=Rz(a + math.pi / 2))
    r = k.rnd
    for (a, d) in ((-1.2, 10.0), (-2.2, 9.6), (0.6, 10.5), (2.4, 9.8), (-0.4, 11.0), (1.7, 10.8)):
        for _ in range(2):
            x, y = math.cos(a) * d + r.uniform(-0.8, 0.8), math.sin(a) * d + r.uniform(-0.8, 0.8)
            s = r.uniform(0.6, 1.3)
            k.box((x, y, 0), (s * 1.3, s, s * 0.7), "Cantaria", rot=Rz(r.uniform(0, 3)))


def windows(k, T, z_of):
    """Vitrais e janelas onde a escada não passa (em cada face, nos vãos entre as voltas)."""
    placed = 0
    for i in range(T.n):
        a = T.facet_angle(i)
        passes = z_of(a)
        cands = [6.5, 11.0, 17.5, 22.5, 30.5, 35.0]
        used = 0
        for zc in cands:
            if i == 0 and zc < 12:
                continue  # pórtico
            if any(abs(zc + 1.6 - zs) < 4.2 for zs in passes):
                continue
            if used == 2:
                break
            w = T.facet(i, zc)
            glass = "Vitral" if (i + int(zc)) % 2 == 0 else "Janela"
            G.lancet(k, w, 0.0, zc, 1.3, 2.2 if glass == "Vitral" else 1.8, glass=glass, frame=0.32, depth=0.35)
            used += 1
            placed += 1
            if (i + used) % 3 == 0:
                M.rune_column(k, w, -2.0 if zc < 27 else -1.6, zc - 0.6, 2, 0.75, seed=i + used,
                              light=(placed % 4 == 1))
    return placed


def runes(k, T, z_of):
    for (i, z) in ((1, 3.0), (9, 3.4), (2, 15.5), (7, 20.0), (5, 31.0), (3, 8.0)):
        a = T.facet_angle(i)
        if any(abs(z + 1.5 - zs) < 3.0 for zs in z_of(a)):
            z += 4.0
        M.rune_column(k, T.facet(i, z), 1.6, z, 3, 0.8, seed=i * 2, light=(i in (1, 7)))


def build(k):
    ground(k)
    T = M.Tower(SECTIONS, 10)
    T.build(k)
    M.porch(k, T)
    z_of = M.spiral_stair(k, T, THETA0, TURNS, Z_TOP)
    windows(k, T, z_of)
    runes(k, T, z_of)
    for (i, h) in ((8, 10.0), (2, 7.0)):  # hera subindo do chão
        G.ivy(k, T.facet(i, 1.0), -1.8, 1.8, h, 30)
    for (i, z0) in ((4, 13.0), (6, 27.0)):
        w = T.facet(i, z0 + 1)
        r = k.rnd
        for _ in range(22):
            s = r.uniform(-1.8, 1.8)
            z = z0 + r.random() ** 0.8 * 8.0
            k.box(w.p(s, z, 0.07), (r.uniform(0.6, 1.0), 0.12, r.uniform(0.6, 1.0)), "Musgo", rot=w.R, base=False)
    gap = THETA0 + TURNS * 2 * math.pi
    rb = M.balcony(k, T, Z_TOP, 2.8, gap=gap)
    M.gallery(k, Z_TOP, Z_TOP + 7.0, 4.4, rb - 1.9)
    M.spire(k, Z_TOP + 8.3, rb - 1.9, 21.0)
