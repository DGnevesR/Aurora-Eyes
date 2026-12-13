"""
Armas do Olhos de Aurora feitas no Blender (2026-12-13). Referência: vídeos 1, 4, 5 e 7 em
docs/REFERENCIA_JOGABILIDADE.md (só a técnica e o estilo; nomes e desenhos são nossos).

Contrato (Roblox, studs): a MÃO segura na origem; a arma aponta para +Y (lâmina/ponta para cima);
o fio da lâmina fica em +X e a parte chata da lâmina olha para ±Z. Cada peça tem cor e material
próprios. Meta: Tip (origem das magias, se houver), Trail (cores do rastro do golpe) e Glow
(cor das partículas presas à arma). O jogo monta o modelo com Shared/MeshLibrary (categoria Items).
"""
import math
import random
from mathutils import Vector
import aurakit as K
from aurakit import rgb

PI = math.pi

STEEL = rgb(200, 206, 218)
DARK_STEEL = rgb(70, 74, 86)
GOLD = rgb(222, 178, 92)
LEATHER = rgb(92, 58, 36)
WOOD = rgb(110, 72, 42)
CLOTH_DARK = rgb(28, 26, 34)


def item(name, off, meta=None):
    a = K.Asset("Items", name, off)
    a.meta = dict(meta or {})
    return a


# ---------------------------------------------------------------------------------------------
# Peças comuns
# ---------------------------------------------------------------------------------------------
def straight_blade(name, y0, y1, width, thick=0.16, tip=0.18, curve=0.0, profile=None, n=14):
    """Lâmina com aresta central (seção em losango). width: largura máxima; tip: fração final que
    afina até a ponta. curve: desvio em X na ponta (lâmina curva). profile(t)->fator de largura."""
    pts, w = [], []
    for i in range(n):
        t = i / (n - 1)
        y = y0 + (y1 - y0) * t
        x = curve * t * t
        f = profile(t) if profile else 1.0
        if t > 1 - tip:
            k = (1 - t) / tip
            f *= math.sqrt(max(k, 0.0))
        pts.append((x, y, 0))
        w.append(max(width * f / 2, 0.004))
    return K.sweep(name, pts, w, sides=4, flat=thick)


def wrap(name, y0, y1, r, turns=6, strands=2):
    """Faixas cruzadas em hélice em volta do cabo (couro/fio trançado)."""
    parts = []
    for s in range(strands):
        sign = 1 if s % 2 == 0 else -1
        for k in range(2):
            pts = []
            n = 48
            for i in range(n):
                t = i / (n - 1)
                a = sign * t * turns * 2 * PI + k * PI
                pts.append((math.cos(a) * r, y0 + (y1 - y0) * t, math.sin(a) * r))
            parts.append(K.sweep(f"{name}{s}{k}", pts, [r * 0.28] * n, sides=4, flat=0.45))
    return K.join(name, parts)


def grip_core(name, y0, y1, r):
    return K.lathe(name, [(r * 0.9, y0), (r, y0 + 0.05), (r, y1 - 0.05), (r * 0.9, y1)], 12)


def ring(name, y, r, tube=0.03):
    return K.torus(name, (0, y, 0), r, tube, sides=20, tube=6)


def gem(name, center, r, rot=(0, 0, 0)):
    return K.shard(name, tuple(Vector(center) - Vector((0, r * 0.9, 0))), r * 2, r * 0.75, sides=8, rot=rot, top=0.5)


def heart(name, center, s, plane="XY", thick=0.04):
    pts = []
    for i in range(28):
        t = i / 28 * 2 * PI
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        x, y = x / 17 * s, y / 17 * s
        c = Vector(center)
        pts.append((c.x + x, c.y + y, c.z) if plane == "XY" else (c.x, c.y + y, c.z + x))
    return K.membrane(name, pts, thick, soft=False)


def spiral(name, center, r0, r1, turns, plane_axis="Z", rr=0.02, n=40, sign=1):
    """Voluta (espiral plana) no plano XY (lado chato da lâmina)."""
    c = Vector(center)
    pts = []
    for i in range(n):
        t = i / (n - 1)
        a = sign * t * turns * 2 * PI
        r = r0 + (r1 - r0) * t
        pts.append((c.x + math.cos(a) * r, c.y + math.sin(a) * r, c.z))
    return K.sweep(name, pts, K.taper(rr * 0.4, rr, n), sides=6)


# ---------------------------------------------------------------------------------------------
# As 6 armas atuais, refeitas
# ---------------------------------------------------------------------------------------------
def espada_curta(off):
    a = item("EspadaCurta", off, {"Trail": [[235, 240, 255], [150, 190, 255]], "Glow": [170, 210, 255]})
    a.add("Lamina", straight_blade("bl", 0.55, 3.9, 0.3, profile=lambda t: 1 + 0.12 * math.sin(PI * min(t * 1.4, 1))),
          color=STEEL, mat="Metal")
    a.add("Sulco", K.join("fl", [straight_blade(f"f{s}", 0.62, 2.7, 0.07, thick=0.8, tip=0.2) for s in (1,)]),
          color=DARK_STEEL, mat="Metal")
    guard = [K.sweep("gc", K.curve_pts((-0.72, 0.5, 0), (0.72, 0.5, 0), (0, -0.12, 0), 9),
                     [0.04, 0.06, 0.07, 0.08, 0.09, 0.08, 0.07, 0.06, 0.04], sides=8),
             K.box("gb", (0, 0.5, 0), (0.34, 0.16, 0.2), bevel=0.03)]
    for sx in (-1, 1):
        guard.append(K.horn(f"q{sx}", (sx * 0.7, 0.5, 0), (sx * 0.4, 1, 0), 0.22, 0.045, curl=(-sx * 0.6, 0, 0)))
    a.add("Guarda", K.join("guard", guard), color=GOLD, mat="Metal")
    a.add("Gema", gem("gm", (0, 0.5, -0.11), 0.07, rot=(90, 0, 0)), color=rgb(90, 170, 255), mat="Neon")
    a.add("Cabo", grip_core("gr", -0.45, 0.42, 0.1), color=rgb(60, 38, 24), mat="Wood")
    a.add("Couro", wrap("wr", -0.4, 0.38, 0.105, turns=4), color=LEATHER, mat="Fabric")
    a.add("Pomo", K.join("pm", [K.lathe("p0", [(0.0, -0.72), (0.1, -0.7), (0.15, -0.6), (0.12, -0.5), (0.07, -0.46)], 14),
                                ring("p1", -0.47, 0.09, 0.02)]), color=GOLD, mat="Metal")
    return a


def espadao(off):
    a = item("Espadao", off, {"Trail": [[255, 255, 255], [120, 230, 255]], "Glow": [120, 230, 255]})
    a.add("Lamina", straight_blade("bl", 0.95, 5.6, 0.56, thick=0.13, tip=0.14,
                                   profile=lambda t: 0.8 + 0.2 * min(t * 5, 1)), color=STEEL, mat="Metal")
    a.add("Runa", straight_blade("rn", 1.15, 4.6, 0.06, thick=1.6, tip=0.1), color=rgb(120, 230, 255), mat="Neon")
    rnd = random.Random(3)
    marks = []
    for i in range(7):
        y = 1.4 + i * 0.45
        sx = 0.12 if i % 2 == 0 else -0.12
        marks.append(K.sweep(f"m{i}", [(sx, y, 0), (sx * 1.6, y + 0.12, 0)], [0.015, 0.015], sides=4, flat=3.0))
    a.add("Marcas", K.join("mk", marks), color=rgb(120, 230, 255), mat="Neon")
    guard = [K.box("gc", (0, 0.85, 0), (0.62, 0.22, 0.26), bevel=0.05)]
    for sx in (-1, 1):
        guard.append(K.blade(f"w{sx}", K.curve_pts((sx * 0.25, 0.85, 0), (sx * 1.15, 1.25, 0), (sx * 0.05, -0.25, 0), 8),
                             [0.12, 0.16, 0.15, 0.13, 0.1, 0.07, 0.04, 0.005], thickness=0.6))
        guard.append(K.horn(f"l{sx}", (sx * 0.28, 1.0, 0), (sx * 0.3, 1, 0), 0.32, 0.05))
    a.add("Guarda", K.join("guard", guard), color=DARK_STEEL, mat="Metal")
    a.add("Filete", K.join("fi", [K.sweep(f"e{sx}", K.curve_pts((sx * 0.3, 0.97, 0.1), (sx * 1.1, 1.3, 0.05), (0, -0.2, 0), 8),
                                          [0.02] * 8, sides=5) for sx in (-1, 1)]), color=GOLD, mat="Metal")
    a.add("Gema", gem("gm", (0, 0.85, -0.15), 0.1, rot=(90, 0, 0)), color=rgb(120, 230, 255), mat="Neon")
    a.add("Cabo", grip_core("gr", -0.95, 0.72, 0.12), color=CLOTH_DARK, mat="Fabric")
    a.add("Faixa", wrap("wr", -0.9, 0.68, 0.125, turns=6), color=rgb(140, 30, 40), mat="Fabric")
    a.add("Pomo", K.join("pm", [ring("r0", -0.97, 0.12, 0.035),
                                K.lathe("p0", [(0.0, -1.35), (0.12, -1.28), (0.17, -1.15), (0.1, -1.0)], 16)]),
          color=GOLD, mat="Metal")
    a.add("GemaPomo", gem("gp", (0, -1.4, 0), 0.08), color=rgb(120, 230, 255), mat="Neon")
    return a


def machado(off):
    a = item("Machado", off, {"Trail": [[255, 240, 220], [255, 150, 80]], "Glow": [255, 170, 90]})
    a.add("Haste", K.sweep("h", [(0, -1.0, 0), (0.02, 0.6, 0), (0, 2.75, 0)], [0.1, 0.095, 0.09], sides=10),
          color=WOOD, mat="Wood")
    a.add("Couro", wrap("wr", -0.55, 0.45, 0.105, turns=4), color=LEATHER, mat="Fabric")
    bands = [ring(f"b{i}", y, 0.105, 0.03) for i, y in enumerate((-0.6, 0.5, 2.05, 2.7))]
    bands.append(K.lathe("cap", [(0.0, -1.18), (0.11, -1.12), (0.12, -0.98)], 10))
    bands.append(K.horn("top", (0, 2.75, 0), (0, 1, 0), 0.35, 0.07))
    a.add("Bracadeira", K.join("bd", bands), color=DARK_STEEL, mat="Metal")
    head = [(0.08, 2.15, 0), (0.45, 2.1, 0), (0.75, 1.75, 0), (0.95, 1.85, 0), (1.05, 2.25, 0), (1.0, 2.7, 0),
            (0.85, 2.95, 0), (0.45, 2.7, 0), (0.08, 2.65, 0)]
    a.add("Cabeca", K.membrane("hd", head, 0.12, soft=False), color=rgb(96, 100, 112), mat="Metal")
    # placa central escura em relevo + rebites (o machado era um bloco chapado)
    cx, cy = 0.55, 2.4
    inner = [(cx + (x - cx) * 0.62, cy + (y - cy) * 0.62, 0) for x, y, _ in head]
    a.add("Placa", K.membrane("pl", inner, 0.17, soft=False), color=DARK_STEEL, mat="Metal")
    a.add("Rebites", K.join("rb", [gem(f"rv{i}{sz}", (0.16, y, sz * 0.09), 0.035) for i, y in enumerate((2.22, 2.4, 2.58)) for sz in (-1, 1)]),
          color=GOLD, mat="Metal")
    edge = K.sweep("ed", K.curve_pts((0.78, 1.72, 0), (0.86, 2.98, 0), (0.25, 0, 0), 12),
                   [0.02, 0.05, 0.06, 0.065, 0.07, 0.07, 0.07, 0.065, 0.06, 0.05, 0.04, 0.02], sides=4, flat=0.5)
    a.add("Fio", edge, color=STEEL, mat="Metal")
    a.add("Esporao", K.horn("sp", (-0.08, 2.42, 0), (-1, 0.15, 0), 0.55, 0.11, curl=(0, -0.3, 0)), color=DARK_STEEL, mat="Metal")
    a.add("Runa", K.join("rn", [K.sweep("r0", [(0.4, 2.25, 0.09), (0.6, 2.4, 0.09), (0.42, 2.58, 0.09)], [0.02] * 3, sides=4),
                                K.sweep("r1", [(0.4, 2.25, -0.09), (0.6, 2.4, -0.09), (0.42, 2.58, -0.09)], [0.02] * 3, sides=4)]),
          color=rgb(255, 150, 60), mat="Neon")
    return a


def adagas(off):
    a = item("Adagas", off, {"Trail": [[220, 255, 230], [80, 255, 170]], "Glow": [90, 255, 170]})
    a.add("Lamina", straight_blade("bl", 0.35, 1.95, 0.22, thick=0.2, tip=0.35, curve=0.22,
                                   profile=lambda t: 1 - 0.15 * t), color=STEEL, mat="Metal")
    a.add("Fio", straight_blade("fl", 0.45, 1.7, 0.05, thick=1.3, tip=0.2, curve=0.17), color=rgb(80, 255, 170), mat="Neon")
    a.add("Guarda", K.sweep("gd", [(-0.28, 0.42, 0), (-0.12, 0.3, 0), (0.12, 0.34, 0), (0.3, 0.22, 0)],
                            [0.03, 0.05, 0.05, 0.02], sides=8), color=GOLD, mat="Metal")
    a.add("Cabo", grip_core("gr", -0.38, 0.3, 0.085), color=CLOTH_DARK, mat="Fabric")
    a.add("Couro", wrap("wr", -0.34, 0.27, 0.09, turns=3), color=rgb(40, 110, 80), mat="Fabric")
    a.add("Pomo", gem("pm", (0, -0.5, 0), 0.08), color=rgb(80, 255, 170), mat="Neon")
    return a


def arco(off):
    a = item("Arco", off, {"Trail": [[240, 255, 220], [170, 255, 120]], "Glow": [170, 255, 120]})
    limbs = []
    for sy in (-1, 1):
        pts = []
        n = 12
        for i in range(n):
            t = i / (n - 1)
            y = sy * (0.35 + 1.8 * t)
            z = 0.55 * t * t - 0.25 * max(0.0, t - 0.82) ** 2 * 40 * (t - 0.82)
            pts.append((0, y, z))
        limbs.append(K.sweep(f"l{sy}", pts, K.taper(0.1, 0.04, n, 0.8), sides=8, flat=0.45, roll=90))
    a.add("Bracos", K.join("lb", limbs), color=WOOD, mat="Wood")
    deco = []
    for sy in (-1, 1):
        deco.append(K.sweep(f"d{sy}", K.curve_pts((0, sy * 0.45, 0.06), (0, sy * 1.5, 0.35), (0, 0, 0.05), 8),
                            [0.025] * 8, sides=5))
        deco.append(K.horn(f"t{sy}", (0, sy * 2.1, 0.5), (0, sy * 0.5, -1), 0.3, 0.045))
    a.add("Ouro", K.join("dc", deco), color=GOLD, mat="Metal")
    a.add("Empunhadura", K.join("gp", [grip_core("g", -0.38, 0.38, 0.11), wrap("w", -0.35, 0.35, 0.115, turns=3)]),
          color=LEATHER, mat="Fabric")
    a.add("Cristal", gem("cr", (0, 0, -0.12), 0.08, rot=(90, 0, 0)), color=rgb(170, 255, 120), mat="Neon")
    a.add("Corda", K.sweep("st", [(0, -2.12, 0.47), (0, 0, 0.47), (0, 2.12, 0.47)], [0.012] * 3, sides=5),
          color=rgb(240, 235, 220), mat="Fabric")
    return a


def cajado(off):
    a = item("Cajado", off, {"Tip": [0, 3.95, 0], "Trail": [[230, 255, 250], [110, 230, 200]], "Glow": [110, 230, 200]})
    rnd = random.Random(5)
    pts = []
    for i in range(16):
        t = i / 15
        pts.append((math.sin(t * 9) * 0.03, -1.15 + 4.45 * t, math.cos(t * 7) * 0.03))
    shaft = K.sweep("sh", pts, K.taper(0.09, 0.115, 16), sides=10, twist=540)
    K.displace(shaft, 0.025, 0.12, seed=2)
    a.add("Haste", shaft, color=WOOD, mat="Wood")
    a.add("Bracadeira", K.join("bd", [ring(f"b{i}", y, 0.12, 0.03) for i, y in enumerate((-1.05, -0.45, 0.45, 2.6, 3.2))]),
          color=GOLD, mat="Metal")
    claws = []
    for i in range(4):
        ang = i / 4 * 2 * PI + PI / 4
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        p0 = Vector((0, 3.28, 0)) + d * 0.08
        p1 = Vector((0, 4.3, 0)) + d * 0.05
        claws.append(K.sweep(f"c{i}", K.curve_pts(tuple(p0), tuple(p1), tuple(d * 0.42 + Vector((0, 0.05, 0))), 9),
                             K.taper(0.06, 0.01, 9, 0.8), sides=6))
    a.add("Garras", K.join("cl", claws), color=rgb(80, 56, 34), mat="Wood")
    a.add("Cristal", gem("cr", (0, 3.95, 0), 0.22), color=rgb(110, 230, 200), mat="Neon")
    a.add("Halo", K.torus("hl", (0, 3.95, 0), 0.42, 0.018, rot=(70, 0, 15), sides=40, tube=5), color=rgb(180, 255, 235), mat="Neon")
    return a


# ---------------------------------------------------------------------------------------------
# Armas novas (vídeos 4, 5 e 7)
# ---------------------------------------------------------------------------------------------
def katana_do_ocaso(off):
    """Katana (vídeos 1 e 5): lâmina longa levemente curva, fio claro, tsuba redonda, cabo trançado."""
    a = item("KatanaDoOcaso", off, {"Trail": [[255, 210, 240], [210, 90, 255]], "Glow": [230, 120, 255]})
    curve = 0.32
    a.add("Lamina", straight_blade("bl", 0.62, 4.75, 0.2, thick=0.2, tip=0.07, curve=curve), color=rgb(48, 46, 58), mat="Metal")
    # hamon: faixa clara do lado do fio (+X), seguindo a mesma curva
    pts, w = [], []
    n = 14
    for i in range(n):
        t = i / (n - 1)
        pts.append((0.06 + curve * t * t, 0.66 + (4.68 - 0.66) * t, 0))
        w.append(max(0.035 * (1 - max(0.0, t - 0.93) / 0.07), 0.004))
    a.add("Hamon", K.sweep("hm", pts, w, sides=4, flat=1.0), color=rgb(235, 225, 255), mat="Metal")
    a.add("Habaki", K.box("hb", (0.0, 0.62, 0), (0.26, 0.14, 0.12), bevel=0.02), color=GOLD, mat="Metal")
    tsuba = [K.lathe("ts", [(0.0, 0.5), (0.34, 0.5), (0.36, 0.52), (0.36, 0.56), (0.34, 0.58), (0.0, 0.58)], 32),
             K.torus("tr", (0, 0.54, 0), 0.3, 0.02, sides=32, tube=5)]
    a.add("Tsuba", K.join("tb", tsuba), color=rgb(30, 28, 36), mat="Metal")
    a.add("Detalhe", K.join("dt", [K.torus("t2", (0, 0.54, 0), 0.22, 0.012, sides=24, tube=4), ring("fc", 0.44, 0.1, 0.022),
                                   ring("kc", -0.78, 0.1, 0.03)]), color=GOLD, mat="Metal")
    a.add("Cabo", grip_core("gr", -0.8, 0.45, 0.095), color=rgb(235, 230, 225), mat="SmoothPlastic")
    a.add("Ito", wrap("it", -0.75, 0.4, 0.1, turns=5), color=rgb(30, 24, 40), mat="Fabric")
    a.add("Kashira", K.lathe("ks", [(0.0, -0.95), (0.08, -0.93), (0.105, -0.85), (0.1, -0.79)], 14), color=rgb(30, 28, 36), mat="Metal")
    return a


def lua_de_filigrana(off):
    """Cimitarra de filigrana (vídeo 7, arma 1): curva, rosa-clara, volutas e corações."""
    a = item("LuaDeFiligrana", off, {"Trail": [[255, 230, 245], [255, 120, 200]], "Glow": [255, 150, 210]})
    curve = -0.55
    a.add("Lamina", straight_blade("bl", 0.5, 3.9, 0.34, thick=0.14, tip=0.22, curve=curve,
                                   profile=lambda t: 0.75 + 0.45 * math.sin(PI * t * 0.85)), color=rgb(255, 214, 232), mat="SmoothPlastic")
    vol = []
    for i, (y, r, sgn) in enumerate(((1.1, 0.16, 1), (1.75, 0.14, -1), (2.4, 0.12, 1), (3.0, 0.1, -1))):
        t = (y - 0.5) / 3.4
        x = curve * t * t - 0.2
        vol.append(spiral(f"v{i}", (x, y, 0.04), 0.02, r, 1.3, rr=0.022, sign=sgn))
        vol.append(spiral(f"w{i}", (x, y, -0.04), 0.02, r, 1.3, rr=0.022, sign=sgn))
    a.add("Volutas", K.join("vl", vol), color=rgb(170, 70, 120), mat="Metal")
    hearts = []
    for i, y in enumerate((1.45, 2.1, 2.75)):
        t = (y - 0.5) / 3.4
        hearts.append(heart(f"h{i}", (curve * t * t + 0.02, y, 0), 0.09, thick=0.16))
    a.add("Coracoes", K.join("hr", hearts), color=rgb(255, 90, 180), mat="Neon")
    guard = [K.torus("gr", (0, 0.42, 0), 0.16, 0.035, rot=(90, 0, 0), sides=20, tube=6)]
    for sx in (-1, 1):
        guard.append(K.blade(f"f{sx}", K.curve_pts((sx * 0.1, 0.4, 0), (sx * 0.45, 0.62, 0), (0, -0.12, 0), 7),
                             [0.03, 0.07, 0.08, 0.07, 0.05, 0.03, 0.003], thickness=0.3))
    a.add("Guarda", K.join("gd", guard), color=rgb(255, 245, 250), mat="SmoothPlastic")
    a.add("Cabo", K.join("cb", [grip_core("g", -0.42, 0.32, 0.085)] + [ring(f"r{i}", y, 0.09, 0.02) for i, y in enumerate((-0.3, 0.0, 0.25))]),
          color=rgb(150, 60, 110), mat="SmoothPlastic")
    wings = [K.blade(f"w{sx}{k}", K.curve_pts((0, -0.5, 0), (sx * (0.32 - k * 0.08), -0.62 - k * 0.1, 0), (0, 0.06, 0), 6),
                     [0.02, 0.05, 0.055, 0.045, 0.025, 0.003], thickness=0.3) for sx in (-1, 1) for k in range(2)]
    a.add("Asas", K.join("ws", wings), color=rgb(255, 250, 255), mat="SmoothPlastic")
    a.add("Gema", heart("gm", (0, -0.5, 0), 0.08, thick=0.08), color=rgb(255, 90, 180), mat="Neon")
    return a


def chama_alva(off):
    """Espada de chama branca (vídeo 7, arma 2): lâmina reta fina rosa, ponta em chama branca."""
    a = item("ChamaAlva", off, {"Trail": [[255, 255, 255], [255, 130, 210]], "Glow": [255, 220, 245]})
    a.add("Lamina", straight_blade("bl", 0.5, 3.4, 0.18, thick=0.2, tip=0.05), color=rgb(240, 110, 190), mat="SmoothPlastic")
    a.add("Veio", straight_blade("vn", 0.6, 3.3, 0.04, thick=1.6, tip=0.05), color=rgb(255, 220, 245), mat="Neon")
    rnd = random.Random(17)
    flames = []
    for i in range(7):
        ang = (i - 3) * 0.22
        ln = 0.75 - abs(i - 3) * 0.12 + rnd.uniform(-0.05, 0.05)
        base = (math.sin(ang) * 0.05, 3.3, 0)
        d = (math.sin(ang) * 0.6, 1, rnd.uniform(-0.15, 0.15))
        flames.append(K.horn(f"f{i}", base, d, ln, 0.09 - abs(i - 3) * 0.01, curl=(-math.sin(ang) * 0.5 + 0.15, 0, 0)))
    a.add("Chama", K.join("fl", flames), color=rgb(255, 255, 255), mat="Neon")
    a.add("Guarda", K.join("gd", [K.torus("g0", (0, 0.45, 0), 0.2, 0.04, rot=(90, 0, 0), sides=24, tube=6),
                                  heart("gh", (0, 0.45, 0), 0.1, thick=0.1)]), color=rgb(255, 100, 190), mat="SmoothPlastic")
    a.add("Aneis", K.join("an", [ring(f"r{i}", -0.4 + i * 0.13, 0.095, 0.03) for i in range(7)]), color=rgb(255, 170, 220), mat="SmoothPlastic")
    a.add("Cabo", grip_core("g", -0.45, 0.38, 0.08), color=rgb(170, 50, 120), mat="SmoothPlastic")
    a.add("Pomo", gem("pm", (0, -0.58, 0), 0.08), color=rgb(255, 90, 190), mat="Neon")
    return a


def espinha_abissal(off):
    """Lâmina abissal (vídeo 7, arma 3): curva, azul-escura, espinhas nas costas, barbatanas na guarda."""
    a = item("EspinhaAbissal", off, {"Trail": [[200, 230, 255], [40, 90, 255]], "Glow": [60, 120, 255]})
    curve = 0.5
    a.add("Lamina", straight_blade("bl", 0.8, 5.3, 0.42, thick=0.16, tip=0.12, curve=curve,
                                   profile=lambda t: 0.85 + 0.25 * math.sin(PI * t)), color=rgb(36, 40, 80), mat="Metal")
    a.add("Nucleo", straight_blade("nc", 1.0, 4.9, 0.07, thick=1.4, tip=0.1, curve=curve), color=rgb(60, 130, 255), mat="Neon")
    spines = []
    for i in range(9):
        t = 0.08 + i * 0.095
        y = 0.8 + 4.5 * t
        x = curve * t * t - 0.21 * (0.85 + 0.25 * math.sin(PI * t))
        spines.append(K.horn(f"s{i}", (x + 0.02, y, 0), (-1, 0.55, 0), 0.34 - i * 0.022, 0.06, curl=(0, 0.35, 0), sides=6))
    a.add("Espinhas", K.join("sp", spines), color=rgb(24, 26, 52), mat="Metal")
    guard = [K.box("gc", (0, 0.72, 0), (0.5, 0.2, 0.24), bevel=0.05)]
    for sx in (-1, 1):
        guard.append(K.membrane(f"fn{sx}", [(sx * 0.2, 0.65, 0), (sx * 0.75, 0.95, 0), (sx * 0.62, 0.62, 0), (sx * 0.85, 0.45, 0),
                                             (sx * 0.4, 0.55, 0)], 0.06, soft=False))
    a.add("Guarda", K.join("gd", guard), color=rgb(28, 30, 60), mat="Metal")
    a.add("Gema", gem("gm", (0, 0.72, -0.13), 0.09, rot=(90, 0, 0)), color=rgb(80, 160, 255), mat="Neon")
    a.add("Cabo", grip_core("g", -0.9, 0.62, 0.11), color=rgb(30, 40, 110), mat="Fabric")
    a.add("Aneis", K.join("an", [ring("r0", -0.92, 0.12, 0.035), ring("r1", 0.6, 0.12, 0.035), ring("r2", -0.15, 0.115, 0.025)]),
          color=rgb(90, 110, 200), mat="Metal")
    a.add("Pomo", K.horn("pm", (0, -0.95, 0), (0.3, -1, 0), 0.35, 0.09, curl=(0.4, 0, 0)), color=rgb(28, 30, 60), mat="Metal")
    return a


def lotus_carmim(off):
    """Espadão lótus (vídeo 7, arma 4): lâmina larga translúcida com veio de luz, guarda de pétalas."""
    a = item("LotusCarmim", off, {"Trail": [[255, 235, 245], [255, 70, 170]], "Glow": [255, 110, 190]})
    a.add("Lamina", straight_blade("bl", 0.95, 5.7, 0.62, thick=0.12, tip=0.16), color=rgb(255, 140, 200), mat="Glass")
    a.add("Veio", straight_blade("vn", 1.0, 5.4, 0.08, thick=1.5, tip=0.12), color=rgb(255, 220, 240), mat="Neon")
    hearts = [heart(f"h{i}", (0, 1.5 + i * 0.75, 0), 0.07, thick=0.1) for i in range(5)]
    a.add("Coracoes", K.join("hr", hearts), color=rgb(255, 70, 170), mat="Neon")
    petals = []
    for i in range(9):
        ang = math.radians(-80 + i * 20)
        d = Vector((math.sin(ang), math.cos(ang) * 0.55 + 0.15, 0))
        p1 = Vector((0, 0.82, 0)) + d * (0.75 - abs(i - 4) * 0.05)
        petals.append(K.blade(f"p{i}", K.curve_pts((0, 0.82, 0), tuple(p1), (0, 0.12, 0.06), 7),
                              [0.02, 0.09, 0.12, 0.12, 0.09, 0.05, 0.004], thickness=0.25))
    a.add("Petalas", K.join("pt", petals), color=rgb(255, 170, 215), mat="SmoothPlastic")
    a.add("Gema", heart("gm", (0, 0.86, -0.06), 0.16, thick=0.12), color=rgb(255, 40, 160), mat="Neon")
    beads = [K.sphere(f"b{i}", (0, -0.85 + i * 0.16, 0), 0.1, 10, 8) for i in range(11)]
    a.add("Contas", K.join("bd", beads), color=rgb(255, 110, 190), mat="SmoothPlastic")
    a.add("Pomo", K.join("pm", [ring("r0", -0.98, 0.1, 0.03), heart("ph", (0, -1.12, 0), 0.1, thick=0.1)]),
          color=rgb(255, 60, 160), mat="Neon")
    return a


def agulha_noturna(off):
    """Espada longa e fina (vídeo 4): lâmina preta reta com fio violeta, guarda pequena."""
    a = item("AgulhaNoturna", off, {"Trail": [[245, 220, 255], [150, 60, 255]], "Glow": [170, 90, 255]})
    a.add("Lamina", straight_blade("bl", 0.5, 4.6, 0.15, thick=0.22, tip=0.1), color=rgb(22, 20, 30), mat="Metal")
    for_edge = []
    for sx in (-1, 1):
        pts = [(sx * 0.07, 0.55 + 3.6 * i / 11, 0) for i in range(12)]
        for_edge.append(K.sweep(f"e{sx}", pts, [0.012] * 12, sides=4))
    a.add("Fio", K.join("fe", for_edge), color=rgb(170, 90, 255), mat="Neon")
    a.add("Guarda", K.join("gd", [K.sweep("g", [(-0.34, 0.47, 0), (0, 0.45, 0), (0.34, 0.47, 0)], [0.035, 0.05, 0.035], sides=6),
                                  K.horn("h0", (-0.34, 0.47, 0), (-0.3, -1, 0), 0.18, 0.035),
                                  K.horn("h1", (0.34, 0.47, 0), (0.3, -1, 0), 0.18, 0.035)]), color=rgb(40, 36, 52), mat="Metal")
    a.add("Cabo", K.join("cb", [grip_core("g", -0.5, 0.42, 0.08), wrap("w", -0.46, 0.4, 0.085, turns=5)]), color=CLOTH_DARK, mat="Fabric")
    a.add("Pomo", gem("pm", (0, -0.62, 0), 0.07), color=rgb(170, 90, 255), mat="Neon")
    return a


BUILDERS = [
    ("EspadaCurta", espada_curta), ("Espadao", espadao), ("Machado", machado), ("Adagas", adagas), ("Arco", arco),
    ("Cajado", cajado), ("KatanaDoOcaso", katana_do_ocaso), ("LuaDeFiligrana", lua_de_filigrana),
    ("ChamaAlva", chama_alva), ("EspinhaAbissal", espinha_abissal), ("LotusCarmim", lotus_carmim),
    ("AgulhaNoturna", agulha_noturna),
]
