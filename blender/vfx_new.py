"""
Malhas de efeito NOVAS do Olhos de Aurora (2026-12-13), tiradas dos vídeos de referência
(docs/REFERENCIA_JOGABILIDADE.md — "Design das magias e armas"). Mesmo contrato do vfx_base:
uma peça "Main" em tamanho unitário; o jogo muda Size, cor, material e transparência.

Orientação (Roblox): decalques e anéis deitados no plano XZ (virados para cima); projéteis apontam
para -Z; coisas que nascem do chão têm a base na origem e crescem para +Y (altura 1).
"""
import math
import random
from mathutils import Vector
import aurakit as K
from aurakit import rgb

PI = math.pi
ICE = rgb(170, 225, 255)
WHITE = rgb(240, 248, 255)


def single(name, off, obj, color=WHITE, mat="Neon", max_tris=3000):
    a = K.Asset("VFX", name, off)
    a.add("Main", obj, color=color, mat=mat, max_tris=max_tris)
    return a


# ---------------------------------------------------------------------------------------------
# Cortes
# ---------------------------------------------------------------------------------------------
def _arc(name, radius, deg0, deg1, width, n=36, y=0.0, power=1.3, flat=0.08):
    pts, w = [], []
    for i in range(n):
        t = i / (n - 1)
        ang = math.radians(deg0 + (deg1 - deg0) * t)
        pts.append((math.sin(ang) * radius, y, -math.cos(ang) * radius))
        # grosso perto do fim (a "cabeça" do corte) e fino no começo (a cauda)
        w.append(0.003 + width * (math.sin(PI * t) ** power) * (0.35 + 0.65 * t))
    return K.sweep(name, pts, w, sides=8, flat=flat, roll=90)


def crescent(off):
    """Crescente de corte (vídeos 3 e 5): lua fina e afiada, plano XZ, abre para -Z, raio 1."""
    return single("Crescent", off, _arc("cr", 1.0, -100, 100, 0.2), max_tris=2000)


def crescent_double(off):
    """Dois crescentes encaixados (corte pesado): um largo e um fino por dentro, levemente acima."""
    parts = [_arc("a", 1.0, -105, 95, 0.19), _arc("b", 0.82, -80, 110, 0.09, y=0.04),
             _arc("c", 1.12, -60, 70, 0.035, y=-0.03)]
    return single("CrescentDouble", off, K.join("crd", parts), max_tris=3500)


# ---------------------------------------------------------------------------------------------
# Gelo / cristal (vídeo 3)
# ---------------------------------------------------------------------------------------------
def crystal(off):
    """Cristal facetado com base na origem, altura 1 (+Y), levemente torto."""
    o = K.shard("cy", (0, 0, 0), 1.0, 0.17, sides=6, top=0.74, jag=0.012, seed=8)
    return single("Crystal", off, o, color=ICE, mat="Glass", max_tris=600)


def crystal_fan(off):
    """Leque de cristais (vídeo 3, 8,6–16 s): 7 cristais em semicírculo à frente (-Z), inclinados
    para fora e para a frente; o do meio é o maior. Base na origem, alcance ~1 em -Z."""
    rnd = random.Random(41)
    parts = []
    for i in range(7):
        t = (i - 3) / 3  # -1..1
        ang = t * math.radians(70)
        d = Vector((math.sin(ang), 0, -math.cos(ang)))
        h = 1.0 - abs(t) * 0.45 + rnd.uniform(-0.06, 0.06)
        base = d * (0.25 + 0.15 * abs(t))
        tilt = 38 + abs(t) * 15
        # inclina "para fora": gira em volta do eixo perpendicular a d no chão
        rx_ = -math.cos(ang) * tilt
        rz_ = -math.sin(ang) * tilt
        parts.append(K.shard(f"f{i}", tuple(base), h, 0.11 + 0.04 * (1 - abs(t)), sides=6,
                             rot=(rx_, 0, rz_), top=0.78, jag=0.01, seed=10 + i))
        if i % 2 == 0:
            parts.append(K.shard(f"g{i}", tuple(base * 1.2 + Vector((0.06, 0, 0))), h * 0.45, 0.06, sides=5,
                                 rot=(rx_ * 1.3, 0, rz_ * 1.3 + 12), top=0.75, jag=0.008, seed=30 + i))
    return single("CrystalFan", off, K.join("cf", parts), color=ICE, mat="Glass", max_tris=4000)


def crystal_crown(off):
    """Coroa de cristais no chão (vídeo 3, 18 s): 12 cristais em anel de raio 1, tombados para fora."""
    rnd = random.Random(52)
    parts = []
    for i in range(12):
        ang = i / 12 * 2 * PI + rnd.uniform(-0.1, 0.1)
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        tilt = rnd.uniform(30, 55)
        h = rnd.uniform(0.32, 0.6)
        parts.append(K.shard(f"k{i}", tuple(d * 0.92), h, rnd.uniform(0.06, 0.1), sides=6,
                             rot=(math.sin(ang) * tilt, 0, -math.cos(ang) * tilt), top=0.78, jag=0.01, seed=60 + i))
    return single("CrystalCrown", off, K.join("cc", parts), color=ICE, mat="Glass", max_tris=4000)


# ---------------------------------------------------------------------------------------------
# Estrelas e decalques
# ---------------------------------------------------------------------------------------------
def _star_pts(points, r_out, r_in, plane="XY", phase=PI / 2, concave=0.0):
    pts = []
    n = points * 2
    for i in range(n):
        ang = phase + i * PI / points
        r = r_out if i % 2 == 0 else r_in
        x, y = math.cos(ang) * r, math.sin(ang) * r
        pts.append((x, y, 0) if plane == "XY" else (x, 0, y))
        if concave > 0 and i % 2 == 0:
            pass
    return pts


def _concave_star(points, r_out, r_in, plane, steps=5):
    """Estrela com lados curvos para dentro (estrela de brilho de anime)."""
    pts = []
    for i in range(points):
        a0 = PI / 2 + i * 2 * PI / points
        a1 = a0 + 2 * PI / points
        tip0 = Vector((math.cos(a0) * r_out, math.sin(a0) * r_out, 0))
        tip1 = Vector((math.cos(a1) * r_out, math.sin(a1) * r_out, 0))
        am = (a0 + a1) / 2
        mid = Vector((math.cos(am) * r_in, math.sin(am) * r_in, 0))
        for s in range(steps):
            t = s / steps
            p = tip0 * (1 - t) ** 2 + mid * 2 * t * (1 - t) + tip1 * t * t
            pts.append((p.x, p.y, 0) if plane == "XY" else (p.x, 0, p.y))
    return pts


def star4(off):
    """Estrela de brilho de 4 pontas (vídeo 5): plano XY (virada para -Z), raio 1, lados curvos."""
    o = K.membrane("s4", _concave_star(4, 1.0, 0.08, "XY", steps=8), 0.02, soft=False)
    return single("Star4", off, o, max_tris=800)


def starburst(off):
    """Decalque de estrela de 8 pontas alternadas (vídeo 3, 0,6 s): plano XZ, raio 1."""
    pts = []
    for i in range(16):
        ang = i * PI / 8
        r = (1.0 if i % 4 == 0 else 0.62) if i % 2 == 0 else 0.2
        pts.append((math.cos(ang) * r, 0, math.sin(ang) * r))
    o = K.membrane("sb", pts, 0.015, soft=False)
    return single("Starburst", off, o, color=ICE, max_tris=600)


def cracks(off):
    """Rachaduras retas saindo do centro (vídeos 6 e 8): plano XZ, raio 1, com ramos."""
    rnd = random.Random(73)
    parts = []
    for i in range(11):
        ang = i / 11 * 2 * PI + rnd.uniform(-0.2, 0.2)
        ln = rnd.uniform(0.6, 1.0)
        pts = [(0, 0, 0)]
        p = Vector((0, 0, 0))
        n = 5
        for k in range(1, n + 1):
            a = ang + rnd.uniform(-0.25, 0.25)
            p = p + Vector((math.cos(a), 0, math.sin(a))) * (ln / n)
            pts.append(tuple(p))
        parts.append(K.sweep(f"c{i}", pts, K.taper(0.035, 0.004, len(pts), 0.7), sides=4, flat=0.15))
        if rnd.random() < 0.6:
            b0 = Vector(pts[2])
            a = ang + rnd.choice((-1, 1)) * rnd.uniform(0.5, 0.9)
            b1 = b0 + Vector((math.cos(a), 0, math.sin(a))) * ln * 0.35
            parts.append(K.sweep(f"b{i}", [tuple(b0), tuple((b0 + b1) / 2), tuple(b1)], [0.018, 0.01, 0.003], sides=4, flat=0.15))
    return single("Cracks", off, K.join("ck", parts), color=rgb(200, 120, 255), max_tris=3000)


# ---------------------------------------------------------------------------------------------
# Esferas (vídeo 6) e escudo (vídeo 3)
# ---------------------------------------------------------------------------------------------
def lattice(off):
    """Esfera de treliça (wireframe), raio 1."""
    import bmesh
    import bpy
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    o = K._obj_from_bm("lat", bm)
    m = o.modifiers.new("wf", "WIREFRAME")
    m.thickness = 0.025
    m.use_even_offset = True
    K.apply_mods(o)
    return single("Lattice", off, K.smooth(o, False), max_tris=6000)


def meridians(off):
    """Escudo: 6 meridianos e 3 paralelos finos de uma esfera de raio 1."""
    parts = []
    for i in range(6):
        parts.append(K.torus(f"m{i}", (0, 0, 0), 1.0, 0.012, rot=(90, i * 30, 0), sides=64, tube=5))
    for j, (y, r) in enumerate(((0.0, 1.0), (0.5, math.sqrt(1 - 0.25)), (-0.5, math.sqrt(1 - 0.25)))):
        parts.append(K.torus(f"p{j}", (0, y, 0), r, 0.012, sides=64, tube=5))
    return single("Meridians", off, K.join("mer", parts), max_tris=6000)


def orbit(off):
    """Órbita de giroscópio: elipse muito fina (raio 1 em X, 0,82 em Z), plano XZ."""
    o = K.torus("orb", (0, 0, 0), 1.0, 0.01, sides=72, tube=5)
    for v in o.data.vertices:
        v.co.y *= 0.82  # Blender Y = Roblox -Z
    return single("Orbit", off, o, max_tris=1200)


def ink_streaks(off):
    """Riscos de tinta preta em volta da esfera (vídeo 6): 9 lascas finas tangentes, raio ~1,2."""
    rnd = random.Random(91)
    parts = []
    for i in range(9):
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized()
        t = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))).normalized()
        c = d * rnd.uniform(1.0, 1.35)
        ln = rnd.uniform(0.4, 0.8)
        a, b = c - t * ln / 2, c + t * ln / 2
        parts.append(K.sweep(f"i{i}", [tuple(a), tuple((a + b) / 2 + d * 0.06), tuple(b)], [0.003, 0.03, 0.002], sides=4, flat=0.3))
    return single("InkStreaks", off, K.join("ink", parts), color=rgb(10, 5, 20), mat="SmoothPlastic", max_tris=1500)


# ---------------------------------------------------------------------------------------------
# Lanças, pilares, gota
# ---------------------------------------------------------------------------------------------
def light_spear(off):
    """Lança de luz (vídeo 1): ponta em -Z (comprimento 1), haste fina, 2 aletas na traseira."""
    head = K.shard("h", (0, 0, -0.55), 0.45, 0.07, sides=4, rot=(-90, 0, 0), top=0.55)
    shaft = K.sweep("s", [(0, 0, -0.56), (0, 0, 0.0)], [0.025, 0.018], sides=6)
    fins = [K.blade(f"f{sx}", K.curve_pts((0, 0, -0.1), (sx * 0.12, 0, 0.08), (sx * 0.02, 0, 0), 5),
                    [0.01, 0.03, 0.03, 0.02, 0.002], thickness=0.2) for sx in (-1, 1)]
    ring = K.torus("r", (0, 0, -0.48), 0.06, 0.01, rot=(90, 0, 0), sides=16, tube=4)
    return single("LightSpear", off, K.join("ls", [head, shaft, ring] + fins), color=rgb(255, 235, 160), max_tris=1500)


def pillar_strands(off):
    """Pilar de energia (vídeo 4): 14 filetes verticais levemente torcidos num cilindro de raio 1,
    base na origem, altura 1. Junto de um cilindro Neon no jogo vira a coluna listrada."""
    rnd = random.Random(101)
    parts = []
    for s in range(14):
        a0 = s / 14 * 2 * PI
        r = rnd.uniform(0.55, 1.0)
        pts, rr = [], []
        n = 14
        for i in range(n):
            t = i / (n - 1)
            a = a0 + t * 0.5
            pts.append((math.cos(a) * r, t, math.sin(a) * r))
            rr.append(0.01 + 0.03 * math.sin(PI * t) ** 0.5)
        parts.append(K.sweep(f"p{s}", pts, rr, sides=4, flat=0.5))
    return single("PillarStrands", off, K.join("ps", parts), color=rgb(255, 150, 255), max_tris=3500)


def teardrop(off):
    """Gota de fitas torcidas (vídeo 8): 7 fitas em hélice num bulbo em forma de gota,
    base na origem, altura 1, raio máximo ~0,45 perto de 1/3 da altura."""
    parts = []
    for s in range(7):
        pts, rr = [], []
        n = 40
        for i in range(n):
            t = i / (n - 1)
            prof = (math.sin(PI * t) ** 0.9) * (1 - t) ** 0.35 * 0.55
            a = s / 7 * 2 * PI + t * 2.6 * PI
            pts.append((math.cos(a) * prof, t, math.sin(a) * prof))
            rr.append(0.006 + 0.05 * math.sin(PI * t))
        parts.append(K.sweep(f"t{s}", pts, rr, sides=5, flat=0.18))
    return single("TearDrop", off, K.join("td", parts), color=rgb(150, 170, 255), max_tris=5000)


def petal_bloom(off):
    """Flor de fitas de luz (vídeo 8, 0,3–1 s): 8 pétalas finas e curvas saindo do centro,
    abrindo para cima e para fora (base na origem)."""
    parts = []
    for i in range(8):
        ang = i / 8 * 2 * PI
        d = Vector((math.cos(ang), 0, math.sin(ang)))
        tip = d * 0.9 + Vector((0, 0.75, 0))
        parts.append(K.blade(f"p{i}", K.curve_pts((0, 0, 0), tuple(tip), tuple(d * 0.25 + Vector((0, 0.1, 0))), 9),
                             [0.004, 0.03, 0.05, 0.06, 0.055, 0.045, 0.03, 0.015, 0.002], thickness=0.15))
    return single("PetalBloom", off, K.join("pb", parts), color=rgb(200, 220, 255), max_tris=3000)


def rock(off):
    """Pedra angulosa (detrito de cratera), ~1 de diâmetro, faces retas."""
    import bmesh
    rnd = random.Random(111)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.5)
    for v in bm.verts:
        v.co *= rnd.uniform(0.75, 1.15)
        v.co.z *= 0.7
    o = K._obj_from_bm("rk", bm)
    return single("Rock", off, K.smooth(o, False), color=rgb(90, 85, 95), mat="Slate", max_tris=200)


def speed_cone(off):
    """Cone de velocidade (investida): 12 riscos finos num cone aberto para +Z, ponta na origem."""
    rnd = random.Random(121)
    parts = []
    for i in range(12):
        ang = i / 12 * 2 * PI + rnd.uniform(-0.15, 0.15)
        r0, r1 = 0.08, rnd.uniform(0.6, 1.0)
        z0, z1 = rnd.uniform(0.05, 0.25), rnd.uniform(0.75, 1.0)
        a = (math.cos(ang) * r0, math.sin(ang) * r0, z0)
        b = (math.cos(ang) * r1, math.sin(ang) * r1, z1)
        parts.append(K.sweep(f"l{i}", [a, tuple((Vector(a) + Vector(b)) / 2), b], [0.002, 0.018, 0.002], sides=4, flat=0.3))
    return single("SpeedCone", off, K.join("sc", parts), max_tris=1200)


BUILDERS = [
    ("Crescent", crescent), ("CrescentDouble", crescent_double), ("Crystal", crystal), ("CrystalFan", crystal_fan),
    ("CrystalCrown", crystal_crown), ("Star4", star4), ("Starburst", starburst), ("Cracks", cracks),
    ("Lattice", lattice), ("Meridians", meridians), ("Orbit", orbit), ("InkStreaks", ink_streaks),
    ("LightSpear", light_spear), ("PillarStrands", pillar_strands), ("TearDrop", teardrop),
    ("PetalBloom", petal_bloom), ("Rock", rock), ("SpeedCone", speed_cone),
]
