"""ui_icons — ícones 128×128 da interface:
  E_<Elemento>  medalhão redondo (ferro + bronze) com o símbolo do elemento brilhando;
  S_<MagiaId>   quadro da magia: fundo escuro na cor dela + desenho brilhante conforme o Visual/Effect
                (cores lidas de SpellConfig/SupportConfig, então mudar a cor lá e renderizar de novo basta);
  M_<Tipo>      marcadores do minimapa (fundo transparente).
Depois o build_ui junta tudo num atlas 1024 (Icones.png, 8×8 casas) — ver ATLAS em build_ui.
"""
import math
import os
import random
import re

import ui_kit as U
from ui_kit import rgb

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG = os.path.join(ROOT, "src", "ReplicatedStorage", "Configs")
S = 1.28  # lado do ícone em unidades (128 px)
WHITE = rgb(255, 255, 255)


# ---------------------------------------------------------------------------------------------
# Leitura das configs (Luau) — só os campos usados aqui
# ---------------------------------------------------------------------------------------------
def _rgb_of(line, key):
    m = re.search(key + r"\s*=\s*(?:rgb|Color3\.fromRGB)\((\d+),\s*(\d+),\s*(\d+)\)", line)
    return tuple(int(v) for v in m.groups()) if m else None


def _str_of(line, key):
    m = re.search(key + r'\s*=\s*"([^"]+)"', line)
    return m.group(1) if m else None


def read_spells():
    out = []
    for fname, kind in (("SpellConfig.luau", "Visual"), ("SupportConfig.luau", "Effect")):
        for line in open(os.path.join(CFG, fname), encoding="utf8"):
            sid = _str_of(line, r"\bId")
            what = _str_of(line, kind)
            if sid and what:
                c1 = _rgb_of(line, r"\bColor") or (255, 255, 255)
                c2 = _rgb_of(line, r"\bColor2") or tuple(min(255, int(v * 0.5 + 128)) for v in c1)
                out.append(dict(Id=sid, Kind=what, Element=_str_of(line, "Element"), C1=c1, C2=c2))
    # Disparo do Cajado (bloco de várias linhas)
    txt = open(os.path.join(CFG, "SpellConfig.luau"), encoding="utf8").read()
    if "DisparoDoCajado" in txt and not any(s["Id"] == "DisparoDoCajado" for s in out):
        out.append(dict(Id="DisparoDoCajado", Kind="WandBolt", Element="Arcano", C1=(180, 120, 255), C2=(240, 220, 255)))
    return out


def read_elements():
    out = {}
    for line in open(os.path.join(CFG, "ElementConfig.luau"), encoding="utf8"):
        m = re.match(r"\s*(\w+)\s*=\s*\{\s*DisplayName", line)
        if m:
            out[m.group(1)] = _rgb_of(line, "Color")
    return out


# ---------------------------------------------------------------------------------------------
# Primitivas brilhantes (2D, emissão)
# ---------------------------------------------------------------------------------------------
def lighten(c, t):
    return tuple(int(v + (255 - v) * t) for v in c)


def darken(c, t):
    return tuple(int(v * (1 - t)) for v in c)


def em(c, s=1.6):
    return U.emit("E", rgb(*c), s)


def poly(pts, c, z, s=1.6):
    return U.prism("P", pts, 0.004, z, em(c, s))


def disc(x, y, r, c, z, s=1.6, n=40):
    return poly(U.circle_pts(x, y, r, n), c, z, s)


def ring2(x, y, r, w, c, z, s=1.6):
    return U.prism("R", U.circle_pts(x, y, r + w / 2, 64), 0.004, z, em(c, s),
                   holes=[list(reversed(U.circle_pts(x, y, r - w / 2, 64)))])


def line(pts, w, c, z, s=1.6):
    return U.sweep2d("L", pts, w, 0.004, em(c, s), z, 0.0)


def glow(x, y, r, c, s=1.2, z=0.001, p=2.2):
    return U.glow("G", x, y, r, rgb(*c), s, z, p)


def rot(pts, a, cx=0.0, cy=0.0):
    ca, sa = math.cos(a), math.sin(a)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]


def star(x, y, ro, ri, n=4, a0=math.pi / 2):
    pts = []
    for i in range(n * 2):
        a = a0 + math.pi * i / n
        r = ro if i % 2 == 0 else ri
        pts.append((x + math.cos(a) * r, y + math.sin(a) * r))
    return pts


def flame_pts(x, y, s, sway=0.0, n=28):
    """Chama: base redonda, ponta para cima com balanço."""
    pts = []
    for i in range(n):
        t = i / n
        a = 2 * math.pi * t
        # raio do "pingo" invertido
        yy = math.cos(a)
        xx = math.sin(a)
        h = 1.0 if yy > 0 else 0.0
        px = xx * s * 0.42 * (1 - 0.55 * h * max(yy, 0.0) ** 1.4)
        py = -yy * s * 0.4 if yy < 0 else yy * s * 1.05
        px += sway * s * max(yy, 0) ** 2
        pts.append((x + px, y + py))
    return pts


def flame(x, y, s, c1, c2, z, sway=0.0):
    poly(flame_pts(x, y, s, sway), c1, z, 2.0)
    poly(flame_pts(x, y - s * 0.08, s * 0.62, sway * 0.8), c2, z + 0.01, 2.2)
    poly(flame_pts(x, y - s * 0.14, s * 0.3, sway * 0.5), lighten(c2, 0.7), z + 0.02, 2.4)


def shard_pts(x, y, length, width, a):
    pts = [(0, length * 0.75), (width / 2, 0.05 * length), (0, -length * 0.25), (-width / 2, 0.05 * length)]
    return rot(pts, a, x, y)


def bolt_pts(x0, y0, x1, y1, n=7, jit=0.12, seed=1):
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        j = 0 if i in (0, n - 1) else (rnd.random() - 0.5) * 2 * jit
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy)
        nx, ny = -dy / ln, dx / ln
        pts.append((x0 + dx * t + nx * j, y0 + dy * t + ny * j))
    return pts


def bolt(x0, y0, x1, y1, c, z, w=0.07, seed=1, n=7, jit=0.12):
    pts = bolt_pts(x0, y0, x1, y1, n, jit, seed)
    line(pts, lambda t: w * (1 - 0.6 * t) + 0.01, c, z, 2.2)
    line(pts, lambda t: w * 0.4 * (1 - 0.6 * t) + 0.005, (255, 255, 255), z + 0.01, 2.6)


def arc_pts(x, y, r, a0, a1, n=30):
    return [(x + math.cos(a0 + (a1 - a0) * i / (n - 1)) * r, y + math.sin(a0 + (a1 - a0) * i / (n - 1)) * r) for i in range(n)]


def crescent(x, y, r, a0, a1, w, c, z):
    line(arc_pts(x, y, r, a0, a1), lambda t: w * math.sin(math.pi * t) ** 0.8 + 0.006, c, z, 2.0)


def orb(x, y, r, c1, c2, z):
    glow(x, y, r * 3.2, c1, 1.4, z)
    disc(x, y, r, c1, z + 0.01, 2.0)
    disc(x - r * 0.15, y + r * 0.15, r * 0.65, c2, z + 0.02, 2.4)
    disc(x - r * 0.25, y + r * 0.25, r * 0.28, (255, 255, 255), z + 0.03, 2.8)


def comet(x, y, r, c1, c2, z, ang=math.radians(225), length=0.9):
    dx, dy = math.cos(ang), math.sin(ang)
    for k, w in ((0, 1.0), (1, 0.6)):
        pts = [(x + dx * length * t, y + dy * length * t) for t in [i / 9 for i in range(10)]]
        line(pts, lambda t: r * 2 * (1 - t) * w + 0.004, c1 if k == 0 else c2, z + k * 0.01, 1.8)
    orb(x, y, r, c1, c2, z + 0.02)


def background(c1):
    """Fundo do quadro da magia: escuro, na cor da magia, mais claro no centro."""
    U.plane("Fundo", 0, 0, S, S, U.emit("FundoM", rgb(*darken(c1, 0.86)), 1.0), -0.2)
    glow(0, 0, S * 0.85, darken(c1, 0.35), 0.55, -0.19, 1.6)
    U.frame("Sombra", 0, 0, S, S, 0.08, 0.01, U.emit("SombraM", rgb(8, 6, 10), 1.0, 0.55), -0.1, bev=0.0)


# ---------------------------------------------------------------------------------------------
# Receitas por Visual / Effect
# ---------------------------------------------------------------------------------------------
def r_fireball(c1, c2):
    """Bola de fogo grande no meio com línguas de chama girando e rastro para trás."""
    glow(0.05, 0.05, 0.75, c1, 1.6)
    for k in range(3):
        sp = U.spiral(0.05, 0.05, 0.22, 0.5, 0.55, a0=1.0 + k * 2.1)
        line(sp, lambda t: 0.09 * (1 - t) + 0.01, c1 if k != 1 else c2, 0.01 * k, 2.2)
    for i in range(4):
        a = math.radians(205 + i * 14)
        flame(0.05 + math.cos(a) * 0.42, 0.05 + math.sin(a) * 0.42, 0.16, c1, c2, 0.04, 0.6)
    orb(0.05, 0.05, 0.27, c1, c2, 0.08)


def r_breath(c1, c2):
    for i in range(7):
        a = math.radians(-35 + i * 11)
        d = 0.15 + (i % 3) * 0.12
        flame(-0.35 + math.cos(a) * (0.35 + d), -0.25 + math.sin(a) * (0.35 + d), 0.16 + 0.03 * (i % 2), c1, c2, 0.01 * i, 0.5)
    glow(-0.4, -0.3, 0.45, c1, 1.6)


def r_phoenix(c1, c2):
    """Ave de fogo: duas asas em crescente abertas para cima, corpo de chama e cauda."""
    glow(0, 0, 0.75, c1, 1.5)
    for sx in (-1, 1):
        for k in range(3):
            pts = [(sx * (0.08 + t * 0.55), -0.05 + t * (0.5 - k * 0.12) - 0.25 * t * t * (1 + k * 0.4)) for t in [i / 11 for i in range(12)]]
            line(pts, lambda t: 0.1 * math.sin(math.pi * (0.15 + 0.85 * t)) + 0.01, c1 if k % 2 == 0 else c2, 0.01 * k, 2.2)
    flame(0, -0.12, 0.3, c1, c2, 0.05)
    for sx in (-1, 0, 1):
        line([(0, -0.2), (sx * 0.18, -0.6)], lambda t: 0.06 * (1 - t) + 0.005, c2, 0.04, 2.0)


def r_rain(c1, c2):
    rnd = random.Random(3)
    for i in range(7):
        x = -0.45 + i * 0.15 + rnd.uniform(-0.04, 0.04)
        y = rnd.uniform(-0.35, 0.35)
        comet(x, y, 0.06, c1, c2, 0.01 * i, math.radians(110), 0.35)


def r_icespear(c1, c2):
    a = math.radians(-45)
    poly(shard_pts(-0.05, 0.05, 1.2, 0.2, a), c1, 0.0, 1.8)
    poly(shard_pts(-0.05, 0.05, 1.05, 0.08, a), c2, 0.01, 2.2)
    for i, (x, y, l, w, aa) in enumerate(((-0.35, -0.3, 0.35, 0.1, -10), (0.3, -0.35, 0.3, 0.08, -70), (-0.4, 0.25, 0.25, 0.07, 30))):
        poly(shard_pts(x, y, l, w, math.radians(aa)), lighten(c1, 0.3), 0.02 + i * 0.01, 1.8)
    glow(0.2, 0.2, 0.5, c1, 1.0)


def r_spikes(c1, c2):
    for i, (x, h, a) in enumerate(((-0.38, 0.55, 18), (-0.16, 0.8, 8), (0.06, 1.0, -2), (0.27, 0.75, -10), (0.45, 0.5, -20))):
        poly(shard_pts(x, -0.5, h, 0.2, math.radians(a)), c1 if i % 2 else c2, 0.01 * i, 1.6)
        poly(shard_pts(x, -0.5, h * 0.85, 0.07, math.radians(a)), lighten(c1, 0.5), 0.05 + 0.01 * i, 2.0)
    glow(0, -0.4, 0.6, c1, 1.0)


def r_poison(c1, c2):
    orb(0, 0.05, 0.28, c1, c2, 0.0)
    rnd = random.Random(5)
    for i in range(9):
        a = rnd.uniform(0, math.pi * 2)
        r = rnd.uniform(0.35, 0.52)
        disc(math.cos(a) * r, math.sin(a) * r, rnd.uniform(0.03, 0.07), c2, 0.05, 1.8)
    for x in (-0.12, 0.08):
        poly(flame_pts(x, -0.33, -0.18), c1, 0.04, 1.6)


def r_wave(c1, c2):
    for i in range(3):
        crescent(-0.35 + i * 0.12, 0.0, 0.55 - i * 0.08, math.radians(-60), math.radians(60), 0.13 - i * 0.02,
                 c1 if i != 1 else c2, 0.01 * i)
    glow(0.15, 0, 0.5, c1, 1.0)


def r_vortex(c1, c2):
    for k in range(3):
        sp = U.spiral(0, 0, 0.05, 0.55, 1.4, a0=k * 2.1)
        line(sp, lambda t: 0.015 + 0.1 * t * (1 - t) * 3, c1 if k != 1 else c2, 0.01 * k, 2.0)
    glow(0, 0, 0.45, c1, 1.4)
    disc(0, 0, 0.08, (255, 255, 255), 0.05, 2.4)


def r_barrage(c1, c2):
    for i, (x, y) in enumerate(((0.25, 0.3), (0.0, 0.0), (-0.28, -0.28))):
        comet(x, y, 0.09, c1, c2, 0.02 * i, math.radians(200), 0.4)


def r_apocalypse(c1, c2):
    glow(0, 0, 0.7, c2, 1.8)
    for i in range(12):
        a = 2 * math.pi * i / 12
        line([(0, 0), (math.cos(a) * 0.6, math.sin(a) * 0.6)], lambda t: 0.08 * (1 - t) + 0.005, c2 if i % 2 else c1, 0.01, 2.2)
    poly(star(0, 0, 0.45, 0.1, 4), (255, 255, 255), 0.03, 2.6)
    for a in (0.6, 2.3, 4.2):
        orb(math.cos(a) * 0.42, math.sin(a) * 0.42, 0.07, c2, c1, 0.05)


def r_lightning(c1, c2):
    glow(0, 0, 0.6, c1, 1.4)
    bolt(-0.15, 0.6, 0.12, -0.6, c1, 0.0, 0.12, 4, 6, 0.18)
    bolt(0.0, 0.1, 0.4, -0.2, c2, 0.03, 0.05, 9, 4, 0.08)
    bolt(-0.05, 0.25, -0.45, -0.05, c2, 0.04, 0.04, 11, 4, 0.08)


def r_chain(c1, c2):
    nodes = [(-0.42, 0.3), (0.05, -0.05), (0.42, 0.32), (0.2, -0.45)]
    for i in range(len(nodes) - 1):
        bolt(*nodes[i], *nodes[i + 1], c1, 0.0 + 0.01 * i, 0.05, i + 3, 5, 0.07)
    for x, y in nodes:
        orb(x, y, 0.08, c1, c2, 0.05)


def r_pillar(c1, c2):
    glow(0, 0, 0.7, c1, 1.1)
    U.prism("Ch", U.rect_pts(0, 0.05, 0.42, 1.5), 0.004, 0.0, em(c1, 1.8))
    U.prism("Ch2", U.rect_pts(0, 0.05, 0.16, 1.5), 0.004, 0.01, em((255, 255, 255), 2.6))
    for y in (-0.3, 0.05, 0.4):
        line(arc_pts(0, y, 0.32, math.radians(200), math.radians(340)), 0.03, c2, 0.02, 2.2)
    line(arc_pts(0, -0.5, 0.5, 0, math.pi * 2, 48), 0.035, c2, 0.03, 2.0)


def r_meteor(c1, c2):
    a = math.radians(225)
    glow(0.1, 0.1, 0.75, c1, 1.5)
    for k in range(5):
        fx, fy = 0.1 + math.cos(a) * (0.3 + k * 0.12), 0.1 + math.sin(a) * (0.3 + k * 0.12)
        o = flame_pts(fx, fy, 0.42 - k * 0.06)
        poly(rot([(x - fx, y - fy) for x, y in o], math.radians(45), fx, fy), c2 if k % 2 else c1, 0.01 * k, 2.2)
    U.prism("Rocha", [(0.1 + math.cos(t) * 0.3 * (1 + 0.15 * math.sin(3 * t)), 0.1 + math.sin(t) * 0.3 * (1 + 0.15 * math.cos(5 * t)))
                      for t in [2 * math.pi * i / 18 for i in range(18)]], 0.06, 0.08,
             U.metal("RochaM", rgb(60, 44, 40), rgb(110, 80, 64), 0.8, 0.9, 4, 0.0), 0.03)
    for t in (0.6, 2.2, 4.0):
        line([(0.1 + math.cos(t) * 0.12, 0.1 + math.sin(t) * 0.12), (0.1 + math.cos(t + 0.5) * 0.26, 0.1 + math.sin(t + 0.5) * 0.26)],
             0.025, c2, 0.16, 2.4)


def r_starfall(c1, c2):
    for i, (x, y, r) in enumerate(((0.3, 0.35, 0.16), (-0.1, 0.0, 0.22), (-0.38, -0.36, 0.13), (0.35, -0.25, 0.1))):
        line([(x, y), (x + 0.35, y + 0.35)], lambda t: r * 0.6 * (1 - t) + 0.005, c2, 0.01 * i, 1.6)
        poly(star(x, y, r, r * 0.28, 4), c1, 0.02 + 0.01 * i, 2.2)
        poly(star(x, y, r * 0.5, r * 0.14, 4), (255, 255, 255), 0.06 + 0.01 * i, 2.6)
        glow(x, y, r * 2.2, c1, 1.0)


def r_nova(c1, c2):
    glow(0, 0, 0.7, c1, 1.6)
    for r in (0.32, 0.47):
        ring2(0, 0, r, 0.035, c2, 0.01, 2.0)
    poly(star(0, 0, 0.6, 0.09, 4), c1, 0.02, 2.2)
    poly(star(0, 0, 0.3, 0.06, 4, math.pi / 4), (255, 255, 255), 0.03, 2.6)


def r_voidorb(c1, c2):
    glow(0, 0, 0.75, c1, 1.6)
    ring2(0, 0, 0.36, 0.06, c2, 0.01, 2.2)
    ring2(0, 0, 0.5, 0.02, c1, 0.01, 1.8)
    disc(0, 0, 0.3, (6, 2, 12), 0.02, 1.0)
    for a in (0.3, 2.1, 3.9):
        line(arc_pts(0, 0, 0.58, a, a + 1.1), lambda t: 0.04 * math.sin(math.pi * t) + 0.004, c2, 0.03, 2.0)


def r_rift(c1, c2):
    glow(0, 0, 0.7, c1, 1.4)
    pts = bolt_pts(-0.12, 0.62, 0.1, -0.62, 8, 0.16, 7)
    line(pts, lambda t: 0.16 * math.sin(math.pi * t) + 0.01, c1, 0.0, 2.0)
    line(pts, lambda t: 0.07 * math.sin(math.pi * t) + 0.005, (8, 2, 14), 0.02, 1.0)


def r_blackhole(c1, c2):
    glow(0, 0, 0.8, c2, 1.4)
    for k in range(3):
        sp = U.spiral(0, 0, 0.2, 0.62, 0.8, a0=k * 2.1)
        line(sp, lambda t: 0.05 * (1 - t) + 0.008, c2, 0.01 * k, 2.2)
    ring2(0, 0, 0.27, 0.05, lighten(c2, 0.4), 0.04, 2.4)
    disc(0, 0, 0.24, (2, 0, 4), 0.05, 1.0)


def r_judgement(c1, c2):
    glow(0, -0.1, 0.7, c1, 1.6)
    U.prism("Ch", [(-0.22, 0.65), (0.22, 0.65), (0.1, -0.45), (-0.1, -0.45)], 0.004, 0.0, em(c1, 1.8))
    U.prism("Ch2", [(-0.08, 0.65), (0.08, 0.65), (0.03, -0.45), (-0.03, -0.45)], 0.004, 0.01, em((255, 255, 255), 2.6))
    poly(star(0, -0.45, 0.4, 0.06, 4), c2, 0.02, 2.4)
    line(arc_pts(0, -0.5, 0.45, 0, math.pi * 2, 48), 0.03, c2, 0.03, 2.0)


def r_crown(c1, c2):
    glow(0, 0, 0.6, c1, 1.4)
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3
        bolt(math.cos(a) * 0.12, math.sin(a) * 0.12, math.cos(a) * 0.6, math.sin(a) * 0.6, c1, 0.01 * i, 0.05, i + 2, 4, 0.06)
    ring2(0, 0, 0.24, 0.04, c2, 0.08, 2.2)
    disc(0, 0, 0.12, (255, 255, 255), 0.09, 2.6)


def r_spearrain(c1, c2):
    for i, (x, y) in enumerate(((-0.35, 0.3), (0.0, 0.42), (0.32, 0.18), (-0.15, -0.05), (0.22, -0.2))):
        a = math.radians(-70)
        line([(x, y), (x + math.cos(a + math.pi) * 0.45, y + math.sin(a + math.pi) * 0.45)], lambda t: 0.025 * t + 0.004, c2, 0.01 * i, 1.6)
        poly(shard_pts(x, y, 0.42, 0.08, a + math.pi / 2 + math.pi), c1, 0.05 + 0.01 * i, 2.2)
    glow(0, -0.4, 0.5, c1, 1.2)
    line(arc_pts(0, -0.52, 0.4, 0, math.pi * 2, 40), 0.03, c1, 0.1, 2.0)


def r_beam(c1, c2):
    glow(-0.5, 0, 0.4, c1, 1.6)
    U.prism("F", [(-0.6, -0.15), (0.64, -0.2), (0.64, 0.2), (-0.6, 0.15)], 0.004, 0.0, em(c1, 1.8))
    U.prism("F2", [(-0.6, -0.05), (0.64, -0.07), (0.64, 0.07), (-0.6, 0.05)], 0.004, 0.01, em((255, 255, 255), 2.6))
    for x in (-0.2, 0.2):
        ring2(x, 0, 0.22, 0.03, c2, 0.02, 2.0)
    disc(-0.55, 0, 0.12, (255, 255, 255), 0.03, 2.6)


def r_flamedash(c1, c2):
    for i in range(4):
        y = -0.3 + i * 0.2
        line([(-0.6, y), (0.1 - i * 0.05, y)], lambda t: 0.05 * t + 0.004, c2, 0.01 * i, 1.8)
    flame(0.25, -0.1, 0.35, c1, c2, 0.05, -0.6)
    glow(0.2, 0, 0.5, c1, 1.2)


def r_wand(c1, c2):
    comet(0.2, 0.2, 0.15, c1, c2, 0.0, math.radians(225), 0.8)
    poly(star(0.2, 0.2, 0.32, 0.05, 4), (255, 255, 255), 0.06, 2.6)


def r_heal(c1, c2):
    glow(0, 0, 0.65, c1, 1.5)
    poly([(-0.12, 0.42), (0.12, 0.42), (0.12, 0.12), (0.42, 0.12), (0.42, -0.12), (0.12, -0.12), (0.12, -0.42),
          (-0.12, -0.42), (-0.12, -0.12), (-0.42, -0.12), (-0.42, 0.12), (-0.12, 0.12)], c1, 0.01, 2.0)
    poly([(-0.05, 0.35), (0.05, 0.35), (0.05, 0.05), (0.35, 0.05), (0.35, -0.05), (0.05, -0.05), (0.05, -0.35),
          (-0.05, -0.35), (-0.05, -0.05), (-0.35, -0.05), (-0.35, 0.05), (-0.05, 0.05)], (255, 255, 255), 0.02, 2.6)
    for x, y in ((-0.42, 0.4), (0.45, -0.38), (0.4, 0.42)):
        poly(star(x, y, 0.09, 0.02, 4), c2, 0.03, 2.2)


def r_dash(c1, c2):
    for i in range(3):
        x = -0.4 + i * 0.3
        line([(x - 0.15, 0.32), (x + 0.15, 0), (x - 0.15, -0.32)], 0.09 - i * 0.015, c1 if i != 1 else c2, 0.01 * i, 2.0)
    glow(0.2, 0, 0.5, c1, 1.0)


def r_push(c1, c2):
    disc(-0.4, 0, 0.1, (255, 255, 255), 0.05, 2.4)
    for i in range(3):
        crescent(-0.4, 0, 0.3 + i * 0.22, math.radians(-50), math.radians(50), 0.09 - i * 0.015, c1 if i != 1 else c2, 0.01 * i)
    glow(-0.2, 0, 0.6, c1, 1.0)


def _shield_pts(w, h, y=0.0):
    return [(-w / 2, y + h / 2), (w / 2, y + h / 2), (w / 2, y), (0, y - h / 2), (-w / 2, y)]


def r_shield(c1, c2):
    glow(0, 0, 0.7, c1, 1.4)
    poly(_shield_pts(0.95, 1.1), darken(c1, 0.2), 0.0, 1.6)
    poly(_shield_pts(0.78, 0.92, 0.02), darken(c1, 0.65), 0.01, 1.2)
    poly(star(0, 0.08, 0.3, 0.06, 4), c2, 0.02, 2.4)
    ring2(0, 0.08, 0.2, 0.03, c1, 0.03, 2.0)


def r_blink(c1, c2):
    glow(0.25, 0, 0.6, c1, 1.4)
    for i, x in enumerate((-0.35, -0.05, 0.25)):
        disc(x, 0, 0.16 + i * 0.05, darken(c1, 0.6 - i * 0.25), 0.01 * i, 1.2 + i * 0.4)
    ring2(0.25, 0, 0.3, 0.04, c2, 0.05, 2.2)
    disc(0.25, 0, 0.14, (6, 2, 12), 0.06, 1.0)


def r_haste(c1, c2):
    for k in range(4):
        pts = [(-0.1 + math.cos(math.radians(100 + k * 18)) * r * 0.9, 0.0 + math.sin(math.radians(100 + k * 18)) * r * 0.6)
               for r in [0.1 + i * 0.06 for i in range(9)]]
        line(pts, lambda t: 0.08 * (1 - t) + 0.01, c1 if k % 2 == 0 else c2, 0.01 * k, 2.0)
    for i in range(3):
        y = -0.25 - i * 0.12
        line([(-0.55, y), (0.4, y)], lambda t: 0.04 * t + 0.004, c2, 0.05, 1.8)
    glow(0, 0, 0.55, c1, 1.0)


def r_blessing(c1, c2):
    glow(0, 0, 0.75, c1, 1.6)
    for i in range(16):
        a = 2 * math.pi * i / 16
        r0, r1 = 0.22, 0.62 if i % 2 == 0 else 0.45
        line([(math.cos(a) * r0, math.sin(a) * r0), (math.cos(a) * r1, math.sin(a) * r1)], lambda t: 0.05 * (1 - t) + 0.005, c1, 0.01, 2.0)
    disc(0, 0, 0.2, c2, 0.02, 2.4)
    disc(0, 0, 0.1, (255, 255, 255), 0.03, 2.8)


RECIPES = {
    "Fireball": r_fireball, "Breath": r_breath, "Phoenix": r_phoenix, "Rain": r_rain, "IceSpear": r_icespear,
    "Spikes": r_spikes, "Poison": r_poison, "Wave": r_wave, "Vortex": r_vortex, "Barrage": r_barrage,
    "Apocalypse": r_apocalypse, "Lightning": r_lightning, "ChainLightning": r_chain, "Pillar": r_pillar,
    "Meteor": r_meteor, "Starfall": r_starfall, "Nova": r_nova, "VoidOrb": r_voidorb, "Rift": r_rift,
    "BlackHole": r_blackhole, "Judgement": r_judgement, "ThunderCrown": r_crown, "SpearRain": r_spearrain,
    "ArcBeam": r_beam, "FlameDash": r_flamedash, "WandBolt": r_wand,
    "Heal": r_heal, "Dash": r_dash, "Push": r_push, "Shield": r_shield, "Blink": r_blink, "Haste": r_haste,
    "Blessing": r_blessing,
}


# ---------------------------------------------------------------------------------------------
# Medalhões dos elementos
# ---------------------------------------------------------------------------------------------
def _medal_base():
    U.prism("Disco", U.circle_pts(0, 0, 0.6, 64), 0.05, -0.1, U.metal("Fundo", rgb(18, 16, 20), rgb(40, 36, 40), 0.6, 0.3, 6, 0.6), 0.01)
    U.ring("Aro", 0, 0, 0.63, 0.53, 0.08, U.bronze(), -0.1, 96, 0.012)


def e_symbol(name, c):
    c2 = lighten(c, 0.55)
    glow(0, 0, 0.5, c, 1.2, -0.04)
    z = -0.03
    if name == "Fogo":
        flame(0, -0.3, 0.6, c, c2, z, 0.15)
    elif name == "Gelo":
        for i in range(6):
            a = math.pi / 2 + i * math.pi / 3
            line([(0, 0), (math.cos(a) * 0.4, math.sin(a) * 0.4)], 0.05, c2, z, 2.0)
            for d in (0.18, 0.28):
                for s in (-1, 1):
                    b = a + s * 0.7
                    p = (math.cos(a) * d, math.sin(a) * d)
                    line([p, (p[0] + math.cos(b) * 0.11, p[1] + math.sin(b) * 0.11)], 0.03, c, z + 0.01, 2.0)
    elif name == "Natureza":
        leaf = [(math.sin(t) * 0.22 * (1 - abs(math.cos(t)) * 0.1), -math.cos(t) * 0.4) for t in [math.pi * i / 20 for i in range(21)]]
        leaf += [(-x, y) for x, y in reversed(leaf[1:-1])]
        poly(rot(leaf, -0.5), c, z, 1.8)
        line(rot([(0, -0.42), (0, 0.36)], -0.5), 0.025, c2, z + 0.01, 2.0)
    elif name == "Vento":
        for k, (r, a0) in enumerate(((0.36, 0.2), (0.25, 2.3), (0.3, 4.2))):
            line(U.spiral(0, 0, r * 0.3, r, 0.7, a0=a0), lambda t: 0.06 * t + 0.01, c2 if k == 0 else c, z + 0.01 * k, 2.0)
    elif name == "Arcano":
        ring2(0, 0, 0.36, 0.03, c, z, 2.0)
        poly(star(0, 0, 0.34, 0.14, 4), c, z + 0.01, 2.0)
        poly(star(0, 0, 0.34, 0.14, 4, math.pi / 4), c2, z + 0.02, 2.2)
        disc(0, 0, 0.07, (255, 255, 255), z + 0.03, 2.6)
    elif name == "Raio":
        poly([(0.08, 0.42), (-0.2, 0.0), (-0.02, 0.0), (-0.12, -0.42), (0.2, 0.06), (0.02, 0.06)], c, z, 2.0)
        poly([(0.05, 0.3), (-0.12, 0.03), (0.0, 0.03), (-0.06, -0.26), (0.12, 0.08), (0.02, 0.08)], c2, z + 0.01, 2.4)
    elif name == "Estelar":
        poly(star(0, 0, 0.42, 0.09, 4), c, z, 2.2)
        poly(star(0, 0, 0.22, 0.05, 4), (255, 255, 255), z + 0.01, 2.6)
        for x, y in ((0.26, 0.26), (-0.27, -0.22)):
            poly(star(x, y, 0.09, 0.02, 4), c2, z + 0.02, 2.2)
    elif name == "Vazio":
        ring2(0, 0, 0.3, 0.07, c2, z, 2.2)
        disc(0, 0, 0.25, (4, 0, 8), z + 0.01, 1.0)
        for a in (0.4, 2.5, 4.6):
            line(arc_pts(0, 0, 0.38, a, a + 1.2), lambda t: 0.04 * math.sin(math.pi * t) + 0.004, c, z + 0.02, 2.0)
    elif name == "Sagrado":
        for i in range(12):
            a = 2 * math.pi * i / 12
            r1 = 0.42 if i % 2 == 0 else 0.32
            line([(math.cos(a) * 0.16, math.sin(a) * 0.16), (math.cos(a) * r1, math.sin(a) * r1)], lambda t: 0.05 * (1 - t) + 0.005, c, z, 2.0)
        disc(0, 0, 0.15, c2, z + 0.01, 2.4)


def make_element(name, c):
    def fn():
        _medal_base()
        e_symbol(name, c)
        return 128, 128
    return fn


def make_spell(sp):
    def fn():
        background(sp["C1"])
        RECIPES.get(sp["Kind"], r_fireball)(sp["C1"], sp["C2"])
        return 128, 128
    return fn


# ---------------------------------------------------------------------------------------------
# Marcadores do minimapa (fundo transparente, contorno escuro para ler sobre o mapa)
# ---------------------------------------------------------------------------------------------
def _outlined(pts, c, z=0.0, s=1.4, out=0.06):
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)

    def grow(p, k):
        dx, dy = p[0] - cx, p[1] - cy
        ln = math.hypot(dx, dy) or 1
        return (p[0] + dx / ln * k, p[1] + dy / ln * k)
    poly([grow(p, out) for p in pts], (20, 14, 10), z, 1.0)
    poly(pts, c, z + 0.01, s)


def m_jogador():
    _outlined([(0, 0.5), (0.36, -0.42), (0, -0.22), (-0.36, -0.42)], (255, 214, 90), 0, 1.8, 0.09)
    poly([(0, 0.38), (0.12, -0.12), (0, -0.05)], (255, 250, 220), 0.03, 2.2)
    return 128, 128


def m_missao():
    glow(0, 0, 0.55, (255, 210, 60), 1.0, -0.05)
    U.text("Ex", "!", 0.95, 0, 0.02, U.emit("ExM", rgb(255, 214, 60), 1.8), 0.02, 0.02)
    return 128, 128


def m_altar():
    glow(0, 0.1, 0.55, (180, 120, 255), 1.2, -0.05)
    _outlined([(-0.14, -0.4), (0.14, -0.4), (0.09, 0.3), (0, 0.48), (-0.09, 0.3)], (200, 170, 255), 0, 1.8)
    _outlined([(-0.32, -0.48), (0.32, -0.48), (0.26, -0.36), (-0.26, -0.36)], (120, 110, 130), 0.05, 1.2, 0.04)
    return 128, 128


def m_santuario():
    _outlined([(-0.44, 0.12), (0, 0.44), (0.44, 0.12)], (236, 226, 200), 0, 1.4)
    for x in (-0.3, -0.1, 0.1, 0.3):
        _outlined(U.rect_pts(x, -0.16, 0.1, 0.5), (226, 216, 190), 0.02, 1.3, 0.03)
    _outlined(U.rect_pts(0, -0.45, 0.9, 0.1), (200, 190, 168), 0.04, 1.3, 0.03)
    return 128, 128


def m_treino():
    for s in (-1, 1):
        a = math.radians(45 * s)
        blade = rot([(-0.05, -0.35), (0.05, -0.35), (0.05, 0.42), (0, 0.52), (-0.05, 0.42)], a)
        _outlined(blade, (226, 232, 240), 0.01 * (s + 1), 1.6)
        guard = rot(U.rect_pts(0, -0.32, 0.3, 0.07), a)
        _outlined(guard, (214, 170, 80), 0.05, 1.5, 0.03)
    return 128, 128


def m_arma():
    a = math.radians(-35)
    _outlined(rot([(-0.06, -0.3), (0.06, -0.3), (0.06, 0.45), (0, 0.56), (-0.06, 0.45)], a), (226, 232, 240), 0, 1.6)
    _outlined(rot(U.rect_pts(0, -0.3, 0.36, 0.08), a), (214, 170, 80), 0.03, 1.5, 0.03)
    _outlined(rot(U.rect_pts(0, -0.45, 0.07, 0.22), a), (110, 70, 40), 0.03, 1.2, 0.03)
    return 128, 128


def m_fogueira():
    for s in (-1, 1):
        _outlined(rot(U.rect_pts(0, -0.36, 0.7, 0.12), math.radians(18 * s)), (120, 76, 44), 0, 1.2, 0.04)
    flame(0, -0.2, 0.45, (255, 120, 30), (255, 220, 100), 0.05, 0.1)
    glow(0, 0, 0.55, (255, 140, 40), 1.0, -0.05)
    return 128, 128


def m_bau():
    _outlined(U.rect_pts(0, -0.12, 0.8, 0.5), (140, 90, 50), 0, 1.2)
    _outlined([(-0.4, 0.13), (0.4, 0.13), (0.34, 0.34), (-0.34, 0.34)], (160, 104, 58), 0.02, 1.2, 0.04)
    poly(U.rect_pts(0, 0.05, 0.84, 0.06), (214, 170, 80), 0.05, 1.6)
    poly(U.rect_pts(0, -0.05, 0.12, 0.16), (236, 200, 110), 0.06, 1.8)
    return 128, 128


def m_regiao():
    _outlined(U.rect_pts(-0.3, 0, 0.06, 1.0), (110, 76, 46), 0, 1.2, 0.03)
    _outlined([(-0.27, 0.48), (0.42, 0.36), (0.3, 0.2), (0.42, 0.04), (-0.27, 0.06)], (200, 60, 50), 0.02, 1.6)
    return 128, 128


MARKERS = {"M_Jogador": m_jogador, "M_Missao": m_missao, "M_Altar": m_altar, "M_Santuario": m_santuario,
           "M_Treino": m_treino, "M_Arma": m_arma, "M_Fogueira": m_fogueira, "M_Bau": m_bau, "M_Regiao": m_regiao}

BUILDERS = {}
for _n, _c in read_elements().items():
    BUILDERS["E_" + _n] = make_element(_n, _c)
for _sp in read_spells():
    BUILDERS["S_" + _sp["Id"]] = make_spell(_sp)
BUILDERS.update(MARKERS)
