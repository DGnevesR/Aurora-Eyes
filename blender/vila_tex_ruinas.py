"""vila_tex_ruinas — texturas do santuário de nascimento (ruínas ancestrais):
  Selo    — o círculo de runas do altar: piso de pedra com estrela de oito pontas, anel de runas e sol
            no centro, linhas douradas brilhando (o Studio usa a mesma imagem como máscara de brilho);
  Entalhe — painel gravado dos pilares: moldura e uma corrente de losangos e runas talhadas na pedra
            (o painel é ~3,5× mais alto que largo: o desenho já vem esticado na vertical).
Registradas em vila_tex.TEXTURES. Linha 0 da matriz = base da imagem (v = 0). Imagem inteira = face (UNIT)."""
import math

import numpy as np

from vila_tex import N, fbm, lit, rgb, smooth

OURO = rgb(255, 214, 120)


def _seg_dist(X, Y, a, b):
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    L2 = dx * dx + dy * dy or 1e-9
    t = np.clip(((X - ax) * dx + (Y - ay) * dy) / L2, 0, 1)
    return np.hypot(X - (ax + t * dx), Y - (ay + t * dy))


def _pedra_lisa(n, seed):
    base = rgb(150, 146, 136) * (0.8 + 0.3 * fbm(18, 4, seed, n=n))[..., None]
    base *= (0.9 + 0.15 * fbm(90, 2, seed + 1, n=n))[..., None]
    return base


def selo(n=N):
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n - 0.5  # -0.5..0.5, centro no meio
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    col = _pedra_lisa(n, 4101)
    # lajes radiais do piso do altar (juntas escuras)
    junta = np.minimum(np.abs(np.mod(th / (2 * math.pi) * 16, 1.0) - 0.5) * 2, 1.0)
    jr = np.abs(np.mod(r * 9, 1.0) - 0.5)
    col *= (0.75 + 0.25 * smooth(0.02, 0.08, (1 - junta) * r * 3))[..., None]
    col *= (0.8 + 0.2 * smooth(0.0, 0.06, 0.5 - jr))[..., None]
    d = np.full((n, n), 9.0)  # distância à linha dourada mais perto

    def circ(rad):
        nonlocal d
        d = np.minimum(d, np.abs(r - rad))

    def seg(a, b):
        nonlocal d
        d = np.minimum(d, _seg_dist(x, y, a, b))

    for rad in (0.475, 0.455, 0.385, 0.30, 0.115, 0.075):
        circ(rad)
    # estrela de oito pontas: 4 longas até o anel de runas, 4 curtas
    for k in range(8):
        a = k * math.pi / 4
        R = 0.385 if k % 2 == 0 else 0.30
        tip = (math.cos(a) * R, math.sin(a) * R)
        for s in (-1, 1):
            b = a + s * math.pi / 8
            side = (math.cos(b) * 0.13, math.sin(b) * 0.13)
            seg(tip, side)
        seg((math.cos(a) * 0.115, math.sin(a) * 0.115), tip)
    # quadrados cruzados
    for off in (0.0, math.pi / 4):
        pts = [(math.cos(off + k * math.pi / 2) * 0.30, math.sin(off + k * math.pi / 2) * 0.30) for k in range(4)]
        for k in range(4):
            seg(pts[k], pts[(k + 1) % 4])
    # sol no centro
    for k in range(12):
        a = k * math.pi / 6
        seg((math.cos(a) * 0.02, math.sin(a) * 0.02), (math.cos(a) * 0.06, math.sin(a) * 0.06))
    # anel de runas
    rng = np.random.default_rng(4102)
    nr = 28
    for k in range(nr):
        a0 = 2 * math.pi * k / nr
        c = np.array([math.cos(a0), math.sin(a0)])
        t = np.array([-math.sin(a0), math.cos(a0)])
        rc = 0.42
        h = 0.022  # meia altura da runa (radial) e meia largura (tangencial)

        def P(u, v):
            p = c * (rc + v * h) + t * (u * h * 0.7)
            return (p[0], p[1])

        seg(P(0, -1), P(0, 1))  # haste
        for _ in range(rng.integers(1, 4)):
            kind = rng.integers(0, 4)
            v0 = rng.uniform(-0.8, 0.8)
            if kind == 0:
                seg(P(0, v0), P(1, v0 + 0.6))
            elif kind == 1:
                seg(P(0, v0), P(-1, v0 + 0.6))
            elif kind == 2:
                seg(P(-0.8, v0), P(0.8, v0))
            else:
                seg(P(0, v0), P(1, v0 - 0.5))
    w = 0.0028
    core = np.exp(-(d / w) ** 2)
    halo = np.exp(-(d / (w * 5)) ** 2) * 0.55
    # sulco talhado (escurece em volta antes do brilho)
    col *= (1 - 0.35 * np.exp(-(d / (w * 2.2)) ** 2))[..., None]
    glow = np.clip(core + halo, 0, 1)
    col = col * (1 - glow[..., None]) + OURO * glow[..., None]
    col += rgb(255, 236, 180) * (core ** 2)[..., None] * 0.35
    # brilho suave no miolo
    col += OURO * (np.exp(-(r / 0.12) ** 2) * 0.18)[..., None]
    # fora do disco: borda de pedra lavrada
    fora = r > 0.49
    col[fora] = (_pedra_lisa(n, 4103) * 0.8)[fora]
    return np.clip(col, 0, 1)


def entalhe(n=N):
    v, u = (np.mgrid[0:n, 0:n] + 0.5) / n  # u horizontal, v vertical (0 embaixo)
    col = _pedra_lisa(n, 4201) * 0.95
    # coordenadas "reais" do painel (largura 1, altura 3.5) para o desenho não sair achatado
    X = (u - 0.5) * 1.0
    Y = (v - 0.5) * 3.5
    d = np.full((n, n), 9.0)

    def seg(a, b):
        nonlocal d
        d = np.minimum(d, _seg_dist(X, Y, a, b))

    # moldura dupla
    for m in (0.42, 0.34):
        hx, hy = m, 1.75 - (0.5 - m)
        for a, b in (((-hx, -hy), (hx, -hy)), ((hx, -hy), (hx, hy)), ((hx, hy), (-hx, hy)), ((-hx, hy), (-hx, -hy))):
            seg(a, b)
    # corrente de losangos com um círculo dentro e runas entre eles
    for k in range(5):
        cy = -1.2 + k * 0.6
        pts = [(0, cy - 0.27), (0.24, cy), (0, cy + 0.27), (-0.24, cy)]
        for i in range(4):
            seg(pts[i], pts[(i + 1) % 4])
        d = np.minimum(d, np.abs(np.hypot(X, Y - cy) - 0.09))
    for k in range(4):
        cy = -0.9 + k * 0.6
        seg((-0.2, cy), (0.2, cy))
    w = 0.012
    sulco = np.exp(-(d / w) ** 2)
    borda = np.exp(-((d - w * 1.4) / (w * 0.6)) ** 2)
    col *= (1 - 0.55 * sulco)[..., None]
    col += rgb(60, 60, 50) * 0  # (sem cor extra)
    col = col * (1 + 0.18 * borda)[..., None]
    # musgo subindo pelo pé do painel
    m = np.clip((fbm(8, 4, 4202, n=n) - 0.5) / 0.15, 0, 1) * smooth(0.35, 0.0, v)
    col = col * (1 - m[..., None]) + (rgb(84, 116, 46) * (0.7 + 0.5 * fbm(150, 2, 4203, n=n))[..., None]) * m[..., None]
    return np.clip(col, 0, 1)


EXTRA = {"Selo": selo, "Entalhe": entalhe}
