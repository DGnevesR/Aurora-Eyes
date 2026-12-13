# Base copiada (só leitura) de Mage-Legends/blender/vfx.py em 2026-12-13: as magias já pedem estes nomes.
"""
Malhas de efeitos (magias e auras). Cada efeito é uma peça única "Main" em tamanho unitário
(raio ou comprimento ≈ 1). O jogo muda Size, cor, material e transparência em tempo real.

Orientação (Roblox): anéis e círculos deitados no plano XZ (virados para cima);
projéteis (lança, raio, cometa) apontam para -Z; espadas apontam para baixo (-Y).
"""
import math
import random
from mathutils import Vector
import aurakit as K
from aurakit import rgb

PI = math.pi
NEON = rgb(150, 220, 255)


def single(name, off, obj, color=NEON, mat="Neon", max_tris=3000):
    a = K.Asset("VFX", name, off)
    a.add("Main", obj, color=color, mat=mat, max_tris=max_tris)
    return a


def shockwave(off):
    # anel com perfil em lâmina: grosso por dentro, fino na borda externa
    prof = [(0.72, 0.0), (0.8, 0.07), (0.9, 0.06), (1.0, 0.0), (0.9, -0.015), (0.78, -0.02), (0.72, 0.0)]
    return single("Shockwave", off, K.lathe("sw", prof, 64, cap=False))


def ring(off):
    return single("Ring", off, K.torus("ring", (0, 0, 0), 1.0, 0.04, sides=64, tube=8))


def slash(off):
    pts, w = [], []
    n = 15
    for i in range(n):
        t = i / (n - 1)
        ang = math.radians(-75 + 150 * t)
        pts.append((math.sin(ang), 0, -math.cos(ang)))
        w.append(0.005 + 0.16 * math.sin(PI * t) ** 1.3)
    return single("Slash", off, K.sweep("slash", pts, w, sides=8, flat=0.12, roll=90))


def twister(off):
    strands = []
    for s in range(3):
        pts, rr = [], []
        n = 40
        for i in range(n):
            t = i / (n - 1)
            ang = t * 4 * PI + s * 2 * PI / 3
            r = 0.15 + 0.85 * t ** 1.3
            pts.append((math.cos(ang) * r, t, math.sin(ang) * r))
            rr.append(0.015 + 0.06 * math.sin(PI * t))
        strands.append(K.sweep(f"s{s}", pts, rr, sides=6, flat=0.4))
    return single("Twister", off, K.join("tw", strands), max_tris=4000)


def spike(off):
    o = K.shard("spike", (0, 0, 0), 1.0, 0.2, sides=6, top=0.45, jag=0.02, seed=3)
    return single("Spike", off, o)


def root_spike(off):
    pts = K.curve_pts((0, 0, 0), (0.12, 1.0, 0.05), (0.15, 0, -0.1), 8)
    o = K.sweep("root", pts, K.taper(0.18, 0.005, 8, 0.8), sides=8, twist=90)
    thorns = [K.horn(f"t{i}", pts[i], (math.cos(i * 2.1), 0.6, math.sin(i * 2.1)), 0.18, 0.035) for i in (2, 3, 5)]
    o = K.join("rs", [o] + thorns)
    K.displace(o, 0.02, 0.1, seed=4)
    return single("RootSpike", off, o, color=rgb(110, 80, 50), mat="Wood")


def ice_spear(off):
    head = K.shard("head", (0, 0, 0), 1.0, 0.12, sides=6, top=0.7, rot=(-90, 0, 0))
    shards = [K.shard(f"s{i}", (math.cos(i * 2.1) * 0.08, math.sin(i * 2.1) * 0.08, 0.15 + i * 0.12), 0.35, 0.05, sides=5,
                      rot=(-90 + math.cos(i * 2.1) * 30, 0, math.sin(i * 2.1) * 30)) for i in range(3)]
    return single("IceSpear", off, K.join("spear", [head] + shards))


def meteor(off):
    o = K.sphere("met", (0, 0, 0), 1.0, 32, 20)
    K.displace(o, 0.35, 0.5, kind="VORONOI", seed=5)
    K.displace(o, 0.08, 0.15, seed=6)
    K.smooth(o, False)
    return single("Meteor", off, o, color=rgb(70, 50, 45), mat="Slate", max_tris=2500)


def star(off):
    pts = []
    for i in range(10):
        ang = PI / 2 + i * PI / 5
        r = 1.0 if i % 2 == 0 else 0.42
        pts.append((math.cos(ang) * r, math.sin(ang) * r, 0))
    o = K.membrane("star", pts, 0.18, soft=False)
    return single("Star", off, o)


def rune_circle(off):
    parts = [K.torus("r1", (0, 0, 0), 1.0, 0.025, sides=72, tube=4, flat=0.3),
             K.torus("r2", (0, 0, 0), 0.86, 0.018, sides=72, tube=4, flat=0.3),
             K.torus("r3", (0, 0, 0), 0.42, 0.018, sides=48, tube=4, flat=0.3)]
    # runas entre os anéis externos
    rnd = random.Random(7)
    for i in range(24):
        ang = i / 24 * 2 * PI
        c = Vector((math.cos(ang) * 0.93, 0, math.sin(ang) * 0.93))
        kind = rnd.randint(0, 2)
        t = Vector((-math.sin(ang), 0, math.cos(ang)))
        n = Vector((math.cos(ang), 0, math.sin(ang)))
        if kind == 0:
            segs = [(c - n * 0.04, c + n * 0.04)]
        elif kind == 1:
            segs = [(c - n * 0.04 - t * 0.02, c + n * 0.04 + t * 0.02), (c - t * 0.03, c + t * 0.03)]
        else:
            segs = [(c - n * 0.04, c + n * 0.04 - t * 0.03), (c + n * 0.04 - t * 0.03, c + t * 0.02)]
        for p, q in segs:
            parts.append(K.sweep(f"rn{i}{len(parts)}", [tuple(p), tuple(q)], [0.01, 0.01], sides=4, flat=0.4, cap_start=False, cap_end=False))
    # hexagrama (dois triângulos) inscrito
    for tri in range(2):
        vs = []
        for k in range(3):
            ang = PI / 2 + tri * PI + k * 2 * PI / 3
            vs.append(Vector((math.cos(ang) * 0.84, 0, math.sin(ang) * 0.84)))
        for k in range(3):
            parts.append(K.sweep(f"h{tri}{k}", [tuple(vs[k]), tuple(vs[(k + 1) % 3])], [0.016, 0.016], sides=4, flat=0.4))
    # raios internos
    for i in range(8):
        ang = i / 8 * 2 * PI
        parts.append(K.sweep(f"ray{i}", [(math.cos(ang) * 0.15, 0, math.sin(ang) * 0.15), (math.cos(ang) * 0.42, 0, math.sin(ang) * 0.42)],
                             [0.012, 0.006], sides=4, flat=0.4))
    return single("RuneCircle", off, K.join("rc", parts), max_tris=6000)


def lightning(off):
    rnd = random.Random(11)
    pts = [(0, 0, 0)]
    n = 9
    for i in range(1, n):
        t = i / (n - 1)
        pts.append((rnd.uniform(-0.09, 0.09) if i < n - 1 else 0, rnd.uniform(-0.09, 0.09) if i < n - 1 else 0, -t))
    main = K.sweep("bolt", pts, [0.03] * n, sides=5)
    K.smooth(main, False)
    br = []
    for b in (2, 5):
        p = Vector(pts[b])
        q = p + Vector((rnd.uniform(-0.25, 0.25), rnd.uniform(-0.2, 0.2), -0.25))
        br.append(K.sweep(f"b{b}", [tuple(p), tuple((p + q) / 2 + Vector((0.04, 0, 0))), tuple(q)], [0.018, 0.012, 0.004], sides=4))
    return single("Lightning", off, K.join("lt", [main] + br))


def flame(off):
    prof = [(0.0, 0.0), (0.2, 0.02), (0.32, 0.08), (0.4, 0.17), (0.42, 0.27), (0.39, 0.4), (0.33, 0.52), (0.25, 0.65),
            (0.16, 0.78), (0.08, 0.9), (0.0, 1.0)]
    o = K.lathe("flame", prof, 24, cap=False)
    for v in o.data.vertices:
        h = v.co.z
        ang = h * 2.2
        x, y = v.co.x, v.co.y
        v.co.x = x * math.cos(ang) - y * math.sin(ang) + math.sin(h * 3.5) * 0.08 * h
        v.co.y = x * math.sin(ang) + y * math.cos(ang)
        # pétalas: ondula o raio para parecer línguas de fogo
        a = math.atan2(v.co.y, v.co.x)
        f = 1 + math.sin(a * 4 + h * 6) * 0.18 * h
        v.co.x *= f
        v.co.y *= f
    return single("Flame", off, K.subsurf(K.smooth(o), 1))


def wing(off):
    """Asa angelical (auras e Fênix): leque de penas, encaixe na origem, abre para +X."""
    parts = [K.ellipsoid("base", (0.15, 0.05, 0), (0.18, 0.1, 0.06))]
    for f in range(9):
        t = f / 8
        ang = math.radians(75 - t * 95)
        d = Vector((math.cos(ang), math.sin(ang), 0.12))
        ln = 0.55 + 0.45 * math.sin(PI * (0.25 + 0.6 * t))
        p0 = Vector((0.08, 0.02, 0.0)) + d * 0.05
        p1 = p0 + d * ln
        parts.append(K.blade(f"f{f}", K.curve_pts(tuple(p0), tuple(p1), (0, -0.04, 0.05), 6),
                             [0.02, 0.07, 0.085, 0.075, 0.05, 0.003], thickness=0.18))
    for f in range(6):
        t = f / 5
        ang = math.radians(55 - t * 70)
        d = Vector((math.cos(ang), math.sin(ang), 0.05))
        parts.append(K.blade(f"c{f}", K.curve_pts((0.1, 0.03, -0.02), tuple(Vector((0.1, 0.03, -0.02)) + d * 0.38), (0, -0.02, 0), 5),
                             [0.03, 0.07, 0.07, 0.05, 0.004], thickness=0.2))
    return single("Wing", off, K.join("wing", parts), color=rgb(255, 250, 230), max_tris=3000)


def halo(off):
    parts = [K.torus("h", (0, 0, 0), 1.0, 0.06, sides=64, tube=6)]
    for i in range(12):
        ang = i / 12 * 2 * PI
        parts.append(K.horn(f"s{i}", (math.cos(ang) * 1.0, 0.0, math.sin(ang) * 1.0), (math.cos(ang) * 0.2, 1, math.sin(ang) * 0.2),
                            0.32 if i % 2 == 0 else 0.18, 0.05))
    return single("Halo", off, K.join("halo", parts), color=rgb(255, 215, 90))


def gem(off):
    o = K.shard("gem", (0, -0.5, 0), 1.0, 0.45, sides=8, top=0.5)
    return single("Gem", off, o)


def leaf(off):
    o = K.blade("leaf", K.curve_pts((0, 0, 0), (0, 0, -1), (0, 0.12, 0), 8), [0.01, 0.16, 0.24, 0.26, 0.22, 0.15, 0.07, 0.003], thickness=0.1)
    return single("Leaf", off, o, color=rgb(90, 200, 80), mat="SmoothPlastic")


def feather(off):
    o = K.blade("feather", K.curve_pts((0, 0, 0), (0, 0, -1), (0, 0.06, 0), 8), [0.015, 0.1, 0.15, 0.16, 0.15, 0.12, 0.07, 0.003], thickness=0.12)
    return single("Feather", off, o, color=rgb(255, 160, 40))


def accretion(off):
    """Disco de acreção (Buraco Negro): braços espirais achatados, plano XZ."""
    parts = [K.torus("in", (0, 0, 0), 0.35, 0.05, sides=48, tube=6, flat=0.4)]
    for arm in range(4):
        pts, rr = [], []
        n = 24
        for i in range(n):
            t = i / (n - 1)
            ang = arm * PI / 2 + t * 2.2 * PI
            r = 0.35 + 0.65 * t
            pts.append((math.cos(ang) * r, 0, math.sin(ang) * r))
            rr.append(0.07 * (1 - t) + 0.01)
        parts.append(K.sweep(f"a{arm}", pts, rr, sides=6, flat=0.25))
    return single("Accretion", off, K.join("acc", parts), color=rgb(200, 120, 255), max_tris=4000)


def sword(off):
    blade = K.sweep("blade", [(0, 0, 0), (0, -0.6, 0), (0, -1.05, 0), (0, -1.25, 0)], [0.09, 0.085, 0.06, 0.003], sides=4, flat=0.2)
    guard = K.sweep("guard", K.curve_pts((-0.3, 0.02, 0), (0.3, 0.02, 0), (0, 0.08, 0), 7), [0.02, 0.04, 0.05, 0.05, 0.05, 0.04, 0.02], sides=6)
    grip = K.sweep("grip", [(0, 0.02, 0), (0, 0.25, 0)], [0.03, 0.03], sides=6)
    pommel = K.sphere("pommel", (0, 0.28, 0), 0.055, 10, 8)
    wings = [K.horn(f"w{sx}", (sx * 0.28, 0.04, 0), (sx, 0.9, 0), 0.25, 0.04, curl=(0, 0.3, 0)) for sx in (-1, 1)]
    return single("Sword", off, K.join("sword", [blade, guard, grip, pommel] + wings), color=rgb(255, 245, 210))


def rift(off):
    """Fenda dimensional: anel vertical recortado (plano XY, virado para -Z)."""
    o = K.torus("rift", (0, 0, 0), 1.0, 0.07, rot=(90, 0, 0), sides=64, tube=6)
    rnd = random.Random(13)
    for v in o.data.vertices:
        f = 1 + rnd.uniform(-0.03, 0.03)
        v.co.x *= f * 0.62
        v.co.z *= f
    spikes = []
    for i in range(14):
        ang = i / 14 * 2 * PI
        p = (math.cos(ang) * 0.62, math.sin(ang), 0)
        spikes.append(K.horn(f"s{i}", p, (math.cos(ang), math.sin(ang), 0), rnd.uniform(0.12, 0.3), 0.04))
    return single("Rift", off, K.join("rift", [o] + spikes))


def skull_crown(off):
    """Coroa (aura de rank alto / Lorde Rei Mago)."""
    band = K.lathe("band", [(0.5, 0.0), (0.52, 0.12), (0.5, 0.24)], 32, cap=False)
    pts = []
    for i in range(8):
        ang = i / 8 * 2 * PI
        pts.append(K.shard(f"p{i}", (math.cos(ang) * 0.5, 0.2, math.sin(ang) * 0.5), 0.35 if i % 2 == 0 else 0.22, 0.06, sides=4))
    gems = [K.sphere(f"g{i}", (math.cos(i / 4 * 2 * PI) * 0.52, 0.12, math.sin(i / 4 * 2 * PI) * 0.52), 0.045, 8, 6) for i in range(4)]
    return single("Crown", off, K.join("crown", [band] + pts + gems), color=rgb(255, 210, 80), mat="Foil")


# ---------------------------------------------------------------------------------------------
# 03/12: malhas novas pedidas pelo usuário (gelo bonito, raízes de verdade, furacão, vento, fênix)
# ---------------------------------------------------------------------------------------------
def ice_cluster(off):
    """Cacho de cristais de gelo: um cristal alto no meio e 6 menores inclinados para fora (base na origem)."""
    rnd = random.Random(21)
    parts = [K.shard("c0", (0, 0, 0), 1.0, 0.16, sides=6, top=0.8, jag=0.01, seed=1)]
    for i in range(6):
        ang = i / 6 * 2 * PI + rnd.uniform(-0.3, 0.3)
        h, r, tilt = rnd.uniform(0.35, 0.72), rnd.uniform(0.07, 0.12), rnd.uniform(20, 40)
        parts.append(K.shard(f"c{i + 1}", (math.cos(ang) * 0.11, 0, math.sin(ang) * 0.11), h, r, sides=6,
                             rot=(math.sin(ang) * tilt, 0, -math.cos(ang) * tilt), top=0.78, jag=0.008, seed=i + 2))
    return single("IceCluster", off, K.join("ice", parts), color=rgb(170, 225, 255), mat="Glass", max_tris=3000)


def root_gnarl(off):
    """Raiz retorcida saindo do chão: tronco torto com nós, raízes laterais e 'pés' espalhados no chão."""
    rnd = random.Random(31)
    pts = [(0, -0.1, 0)]
    x = z = 0.0
    for i in range(1, 10):
        t = i / 9
        x += rnd.uniform(-0.05, 0.05) + 0.025
        z += rnd.uniform(-0.05, 0.05)
        pts.append((x, t, z))
    parts = [K.sweep("rt", pts, K.taper(0.14, 0.008, 10, 0.9), sides=8, twist=160)]
    for k, i in enumerate((2, 4, 6, 7)):
        p = pts[i]
        ang = k * 2.3 + 0.5
        q = (p[0] + math.cos(ang) * 0.3, p[1] + 0.06 + 0.04 * k, p[2] + math.sin(ang) * 0.3)
        parts.append(K.sweep(f"sub{k}", K.curve_pts(p, q, (0, 0.07, 0), 6), K.taper(0.05 * (1 - i / 12) + 0.015, 0.003, 6), sides=6))
    for k in range(5):
        ang = k * 2 * PI / 5 + 0.4
        parts.append(K.sweep(f"bf{k}", K.curve_pts((0, 0.04, 0), (math.cos(ang) * 0.42, -0.12, math.sin(ang) * 0.42), (0, 0.06, 0), 6),
                             K.taper(0.08, 0.01, 6), sides=6))
    o = K.join("root", parts)
    K.displace(o, 0.014, 0.07, seed=5)
    return single("Root", off, o, color=rgb(110, 78, 48), mat="Wood", max_tris=3500)


def vine(off):
    """Broto/galho verde em espiral com folhas (cresce do chão junto com as raízes)."""
    pts = []
    for i in range(12):
        t = i / 11
        pts.append((math.sin(t * 5) * 0.12 * t, t, math.cos(t * 5) * 0.12 * t - 0.12 * t))
    parts = [K.sweep("st", pts, K.taper(0.045, 0.006, 12), sides=6)]
    for k, i in enumerate((3, 5, 7, 9, 10, 11)):
        p = Vector(pts[i])
        ang = k * 2.4
        q = p + Vector((math.cos(ang), 0.35, math.sin(ang))).normalized() * (0.3 - k * 0.02)
        parts.append(K.blade(f"lf{k}", K.curve_pts(tuple(p), tuple(q), (0, 0.05, 0), 6), [0.004, 0.06, 0.08, 0.07, 0.04, 0.002], thickness=0.15))
    return single("Vine", off, K.join("vine", parts), color=rgb(80, 170, 60), mat="SmoothPlastic", max_tris=3000)


def tornado(off):
    """Funil de furacão: 9 faixas em espiral, fino embaixo e largo em cima (base na origem, altura 1)."""
    strands = []
    for s in range(9):
        pts, rr = [], []
        n = 48
        for i in range(n):
            t = i / (n - 1)
            ang = t * 5 * PI + s * 2 * PI / 9
            r = 0.06 + 0.94 * t ** 1.6
            pts.append((math.cos(ang) * r, t, math.sin(ang) * r))
            rr.append((0.03 + 0.13 * t) * math.sin(PI * min(1.0, t * 1.1 + 0.05)) ** 0.5 + 0.006)
        strands.append(K.sweep(f"s{s}", pts, rr, sides=5, flat=0.55))
    return single("Tornado", off, K.join("tor", strands), max_tris=7000)


def wind_arc(off):
    """Arco de vento: fita curva afinando nas pontas (como um risco de vento), plano XZ, centro na origem."""
    pts, rr = [], []
    n = 30
    for i in range(n):
        t = i / (n - 1)
        ang = math.radians(-110 + 220 * t)
        pts.append((math.sin(ang), 0.1 * t - 0.05, -math.cos(ang)))
        rr.append(0.004 + 0.1 * math.sin(PI * t) ** 1.5)
    return single("WindArc", off, K.sweep("wa", pts, rr, sides=6, flat=0.12, roll=90), max_tris=2000)


def phoenix_body(off):
    """Corpo da fênix (frente = -Z): tronco, pescoço, cabeça, bico, crista de penas e cauda longa em leque."""
    parts = [K.ellipsoid("b", (0, 0, 0.1), (0.28, 0.25, 0.6)),
             K.sweep("n", K.curve_pts((0, 0.05, -0.35), (0, 0.32, -0.75), (0, 0.08, 0), 6), K.taper(0.17, 0.12, 6), sides=10),
             K.ellipsoid("h", (0, 0.38, -0.86), (0.15, 0.15, 0.2)),
             K.horn("bk", (0, 0.34, -1.02), (0, -0.3, -1), 0.22, 0.06)]
    for i in range(4):
        parts.append(K.horn(f"cr{i}", (0, 0.48, -0.84 + i * 0.06), (0, 1, 0.6 + i * 0.35), 0.38 - i * 0.05, 0.03, curl=(0, 0, 0.2)))
    for k in range(-3, 4):
        ang = math.radians(k * 9)
        p0 = Vector((0, 0.0, 0.6))
        p1 = p0 + Vector((math.sin(ang) * 1.0, -0.1 + abs(k) * 0.04, math.cos(ang) * 1.7 - abs(k) * 0.15))
        parts.append(K.blade(f"t{k}", K.curve_pts(tuple(p0), tuple(p1), (0, 0.25, 0), 8),
                             [0.03, 0.06, 0.07, 0.07, 0.08, 0.1, 0.07, 0.004], thickness=0.15))
    return single("PhoenixBody", off, K.join("ph", parts), color=rgb(255, 140, 30), max_tris=6000)


def fire_wing(off):
    """Asa da fênix DEITADA (plano XZ): encaixe na origem, abre para +X, penas varridas para trás (+Z)."""
    parts = [K.ellipsoid("arm", (0.35, 0.03, 0.02), (0.42, 0.06, 0.13))]
    for f in range(12):
        t = f / 11
        root = Vector((0.08 + 0.7 * t, 0.02, 0.05))
        ang = math.radians(80 - t * 75)  # perto do corpo: para trás; na ponta: para fora
        d = Vector((math.cos(ang), 0.03, math.sin(ang)))
        ln = 0.55 + 0.55 * math.sin(PI * (0.15 + 0.7 * t))
        parts.append(K.blade(f"p{f}", K.curve_pts(tuple(root), tuple(root + d * ln), (0, 0.05, 0.06), 7),
                             [0.03, 0.08, 0.1, 0.09, 0.07, 0.04, 0.002], thickness=0.12))
    for f in range(8):
        t = f / 7
        root = Vector((0.06 + 0.6 * t, 0.06, 0.0))
        ang = math.radians(70 - t * 55)
        d = Vector((math.cos(ang), 0.02, math.sin(ang)))
        parts.append(K.blade(f"c{f}", K.curve_pts(tuple(root), tuple(root + d * 0.35), (0, 0.03, 0.03), 5),
                             [0.03, 0.07, 0.07, 0.045, 0.003], thickness=0.15))
    return single("FireWing", off, K.join("fw", parts), color=rgb(255, 150, 40), max_tris=5000)


BUILDERS = [
    ("Shockwave", shockwave), ("Ring", ring), ("Slash", slash), ("Twister", twister), ("Spike", spike),
    ("RootSpike", root_spike), ("IceSpear", ice_spear), ("Meteor", meteor), ("Star", star), ("RuneCircle", rune_circle),
    ("Lightning", lightning), ("Flame", flame), ("Wing", wing), ("Halo", halo), ("Gem", gem), ("Leaf", leaf),
    ("Feather", feather), ("Accretion", accretion), ("Sword", sword), ("Rift", rift), ("Crown", skull_crown),
    ("IceCluster", ice_cluster), ("Root", root_gnarl), ("Vine", vine), ("Tornado", tornado), ("WindArc", wind_arc),
    ("PhoenixBody", phoenix_body), ("FireWing", fire_wing),
]
