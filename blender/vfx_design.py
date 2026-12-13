"""
Malhas de efeito da reforma das magias (2026-12-13, noite) — tiradas dos vídeos de referência
(docs/REFERENCIA_JOGABILIDADE.md). Mesmo contrato do vfx_new: uma peça "Main" em tamanho unitário,
coordenadas do Roblox (Y cima, -Z frente). O jogo muda Size, cor, material e transparência.

  TunnelRings  anéis concêntricos em túnel atrás do projétil (vídeo 3, 1,9 s) — cauda em +Z
  Helix        duas fitas em hélice em volta do eixo Z (rastro de projétil) — cauda em +Z
  CutBurst     rajada de cortes finos em todas as direções (vídeo 4, 7,6 s), raio ~1
  Snowflake    floco de neve de 6 braços, deitado no plano XZ, raio 1 (vídeo 3)
  ShardSpray   lascas finas saindo na horizontal rente ao chão (vídeo 3, 0,5 s), raio 1
  FlameCrown   coroa de línguas de fogo tombadas para fora, raio 1, altura ~1
  ThornRing    anel de espinhos curvos de raiz tombados para fora, raio 1
  SkyStreaks   chuva de riscos verticais finos num disco de raio 1, altura 1 (vídeo 4)
"""
import math
import random
from mathutils import Vector
import aurakit as K
from aurakit import rgb

PI = math.pi
WHITE = rgb(240, 248, 255)


def single(name, off, obj, color=WHITE, mat="Neon", max_tris=3000):
    a = K.Asset("VFX", name, off)
    a.add("Main", obj, color=color, mat=mat, max_tris=max_tris)
    return a


def tunnel_rings(off):
    parts = []
    for i in range(6):
        t = i / 5
        r = 0.25 + 0.75 * t ** 0.8
        tilt = (i % 2 * 2 - 1) * 6
        parts.append(K.torus(f"r{i}", (0, 0, t), r, 0.012 + 0.012 * (1 - t), rot=(90 + tilt, 0, i * 17),
                             sides=40, tube=5, flat=0.5))
    return single("TunnelRings", off, K.join("tr", parts), max_tris=3000)


def helix(off):
    parts = []
    for s in range(2):
        pts, rr = [], []
        n = 48
        for i in range(n):
            t = i / (n - 1)
            a = s * PI + t * 4 * PI
            rad = 0.35 * (0.4 + 0.6 * t)
            pts.append((math.cos(a) * rad, math.sin(a) * rad, t))
            rr.append(0.004 + 0.05 * (1 - t) ** 1.2 * min(1.0, t * 12))
        parts.append(K.sweep(f"h{s}", pts, rr, sides=5, flat=0.22))
    return single("Helix", off, K.join("hx", parts), max_tris=3000)


def _arc3(name, center, normal, radius, deg, width, n=18):
    normal = Vector(normal).normalized()
    u = normal.cross(Vector((0, 1, 0)) if abs(normal.y) < 0.9 else Vector((1, 0, 0))).normalized()
    v = normal.cross(u)
    pts, w = [], []
    a0 = -math.radians(deg) / 2
    for i in range(n):
        t = i / (n - 1)
        a = a0 + math.radians(deg) * t
        p = Vector(center) + (u * math.cos(a) + v * math.sin(a)) * radius
        pts.append(tuple(p))
        w.append(0.002 + width * math.sin(PI * t) ** 1.4 * (0.3 + 0.7 * t))
    return K.sweep(name, pts, w, sides=4, flat=0.12)


def cut_burst(off):
    rnd = random.Random(404)
    parts = []
    for i in range(18):
        nrm = (rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))
        c = Vector((rnd.uniform(-0.35, 0.35), rnd.uniform(-0.35, 0.35), rnd.uniform(-0.35, 0.35)))
        parts.append(_arc3(f"c{i}", c, nrm, rnd.uniform(0.35, 0.7), rnd.uniform(90, 150), rnd.uniform(0.025, 0.05)))
    return single("CutBurst", off, K.join("cb", parts), max_tris=4000)


def snowflake(off):
    parts = []
    for i in range(6):
        a = i / 6 * 2 * PI
        d = Vector((math.cos(a), 0, math.sin(a)))
        parts.append(K.sweep(f"a{i}", [(0, 0, 0), tuple(d * 0.5), tuple(d * 1.0)], [0.05, 0.035, 0.004], sides=4, flat=0.25))
        for k, (pos, ln) in enumerate(((0.45, 0.28), (0.72, 0.18))):
            base = d * pos
            for sx in (-1, 1):
                b = a + sx * PI / 3
                tip = base + Vector((math.cos(b), 0, math.sin(b))) * ln
                parts.append(K.sweep(f"b{i}{k}{sx}", [tuple(base), tuple(tip)], [0.025, 0.003], sides=4, flat=0.25))
    hexa = K.torus("hx", (0, 0, 0), 0.2, 0.02, sides=6, tube=4, flat=0.3)
    return single("Snowflake", off, K.join("sf", parts + [hexa]), color=rgb(220, 240, 255), max_tris=3000)


def shard_spray(off):
    rnd = random.Random(77)
    parts = []
    for i in range(16):
        a = i / 16 * 2 * PI + rnd.uniform(-0.12, 0.12)
        d = Vector((math.cos(a), 0, math.sin(a)))
        r0 = rnd.uniform(0.15, 0.35)
        ln = rnd.uniform(0.45, 0.75)
        y = rnd.uniform(0.02, 0.18)
        a_ = d * r0 + Vector((0, y, 0))
        b_ = d * (r0 + ln) + Vector((0, y + rnd.uniform(0.0, 0.12), 0))
        parts.append(K.sweep(f"s{i}", [tuple(a_), tuple((a_ + b_) / 2), tuple(b_)], [0.006, 0.03, 0.002], sides=4, flat=0.5))
    return single("ShardSpray", off, K.join("ss", parts), color=rgb(200, 235, 255), max_tris=2500)


def flame_crown(off):
    rnd = random.Random(19)
    parts = []
    for i in range(10):
        a = i / 10 * 2 * PI + rnd.uniform(-0.1, 0.1)
        d = Vector((math.cos(a), 0, math.sin(a)))
        h = rnd.uniform(0.55, 1.0)
        base = d * 0.85
        tip = d * (1.05 + rnd.uniform(0, 0.2)) + Vector((0, h, 0))
        mid = d * 0.95 + Vector((0, h * 0.5, 0)) + Vector((-d.z, 0, d.x)) * rnd.uniform(-0.12, 0.12)
        pts = K.curve_pts(tuple(base), tuple(tip), tuple(mid - (base + tip) / 2), 8)
        parts.append(K.sweep(f"f{i}", pts, [0.11, 0.13, 0.12, 0.1, 0.075, 0.05, 0.025, 0.003], sides=6, flat=0.45))
    return single("FlameCrown", off, K.join("fc", parts), color=rgb(255, 150, 40), max_tris=3500)


def thorn_ring(off):
    rnd = random.Random(23)
    parts = []
    for i in range(10):
        a = i / 10 * 2 * PI + rnd.uniform(-0.12, 0.12)
        d = Vector((math.cos(a), 0, math.sin(a)))
        ln = rnd.uniform(0.5, 0.95)
        parts.append(K.horn(f"t{i}", tuple(d * 0.85), tuple(d * 0.45 + Vector((0, 1, 0))), ln, rnd.uniform(0.07, 0.1),
                            curl=tuple(d * 0.25), n=7, sides=6))
    return single("ThornRing", off, K.join("th", parts), color=rgb(110, 80, 50), mat="SmoothPlastic", max_tris=3500)


def sky_streaks(off):
    rnd = random.Random(88)
    parts = []
    for i in range(34):
        a = rnd.uniform(0, 2 * PI)
        r = math.sqrt(rnd.random())
        x, z = math.cos(a) * r, math.sin(a) * r
        y0 = rnd.uniform(0.0, 0.55)
        ln = rnd.uniform(0.25, 0.45)
        parts.append(K.sweep(f"l{i}", [(x, y0, z), (x, y0 + ln * 0.5, z), (x, y0 + ln, z)], [0.002, 0.008, 0.001], sides=4))
    return single("SkyStreaks", off, K.join("sk", parts), color=rgb(200, 170, 255), max_tris=2500)


BUILDERS = [
    ("TunnelRings", tunnel_rings), ("Helix", helix), ("CutBurst", cut_burst), ("Snowflake", snowflake),
    ("ShardSpray", shard_spray), ("FlameCrown", flame_crown), ("ThornRing", thorn_ring), ("SkyStreaks", sky_streaks),
]
