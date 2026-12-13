"""
build_props — pontes de pedra, vilas, torre + biblioteca, posto da guilda, ruínas, Yggdrasil, árvores e pedras.
Roda DEPOIS de build_terrain.py (usa ISL, FALLS e M do mesmo processo ou recria com island_core).
    exec(open(r"<pasta>/blender/build_props.py").read())
"""
import sys, math, random, importlib
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

HERE = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes\blender"
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import island_core as core
import materials as M

try:
    ISL
except NameError:
    ISL = core.Island()

W = core.W
Rz = lambda a: Matrix.Rotation(a, 3, "Z")


def zg(x, y):
    return ISL.height(x, y)


from pbuild import PB  # noqa: E402  (construtor de malhas)


def coll(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


import flora  # noqa: E402  (pedras e árvores no estilo das referências)

# PROPS_ONLY_FLORA = True (rebuild_flora.py): refaz só a coleção Vegetacao
_CLEAR = ("Vegetacao",) if globals().get("PROPS_ONLY_FLORA") else ("Pontes", "Construcoes", "Yggdrasil", "Vegetacao", "Ruinas")
for n in _CLEAR:
    old = bpy.data.collections.get(n)
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o, do_unlink=True)
# ---------------------------------------------------------------------------
# Pontes: ficam onde a ESTRADA cruza o rio, alinhadas com a estrada.
#   rio largo  → ponte de pedra com 1–3 arcos, pilares com quebra-mar, muretas e lanternas
#   rio estreito / vilas → ponte de madeira com corrimão e estacas
# ---------------------------------------------------------------------------
def _box_between(pb, a, b, w, h, mat, z_off=0.0):
    """viga/bloco de a até b (pontos 3D), largura w, altura h"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 0.01:
        return
    ang = math.atan2(d.y, d.x)
    pitch = math.atan2(d.z, math.hypot(d.x, d.y))
    R = Rz(ang) @ Matrix.Rotation(-pitch, 3, "Y")
    mid = (a + b) / 2
    pb.box(mid + Vector((0, 0, z_off)), L, w, h, mat, rot=R, base=False)


def stone_arch_bridge(pb, c, ang, L, width, ztop, zground, zwater):
    R = Rz(ang)
    n_arch = 1 if L < 90 else (2 if L < 150 else 3)
    usable = L - 28
    a_half = usable / (2 * n_arch) - (3 if n_arch > 1 else 0)
    centers = [(-usable / 2 + usable * (i + 0.5) / n_arch) for i in range(n_arch)]
    rise_top = ztop - 7
    stations = 25
    S = [-L / 2 + L * k / (stations - 1) for k in range(stations)]
    top, bot = [], []
    for s in S:
        camber = 3.5 * (1 - (2 * s / L) ** 2)
        top.append(ztop + camber)
        zb = zground - 8
        for cx in centers:
            if abs(s - cx) < a_half:
                t = math.sqrt(max(0.0, 1 - ((s - cx) / a_half) ** 2))
                zb = max(zb, zwater - 4 + (rise_top - (zwater - 4)) * t)
        bot.append(zb)
    hw = width / 2
    C = Vector((c[0], c[1], 0))
    P = lambda s, y, z: pb._v(C + R @ Vector((s, y, z)))
    lt = [P(S[k], -hw, top[k]) for k in range(stations)]
    rt = [P(S[k], hw, top[k]) for k in range(stations)]
    lb = [P(S[k], -hw, bot[k]) for k in range(stations)]
    rb = [P(S[k], hw, bot[k]) for k in range(stations)]
    for k in range(stations - 1):
        pb._f([lt[k], lt[k + 1], rt[k + 1], rt[k]], M.PATH)
        pb._f([lb[k], rb[k], rb[k + 1], lb[k + 1]], M.STONE_OLD)
        pb._f([lt[k], lb[k], lb[k + 1], lt[k + 1]], M.STONE)
        pb._f([rt[k], rt[k + 1], rb[k + 1], rb[k]], M.STONE)
    pb._f([lt[0], rt[0], rb[0], lb[0]], M.STONE)
    pb._f([lt[-1], lb[-1], rb[-1], rt[-1]], M.STONE)
    # muretas acompanhando a curvatura
    for side in (-1, 1):
        for k in range(stations - 1):
            a = C + R @ Vector((S[k], side * (hw - 1.6), top[k] + 2.6))
            b = C + R @ Vector((S[k + 1], side * (hw - 1.6), top[k + 1] + 2.6))
            _box_between(pb, a, b, 3.2, 5.2, M.STONE_OLD)
    # pilares entre arcos, com quebra-mar pontudo dos dois lados
    for i in range(n_arch - 1):
        s = (centers[i] + centers[i + 1]) / 2
        for side in (-1, 1):
            tip = C + R @ Vector((s, side * (hw + 9), zwater - 6))
            base_l = C + R @ Vector((s - 5, side * hw, zwater - 6))
            base_r = C + R @ Vector((s + 5, side * hw, zwater - 6))
            for (p0, p1) in ((base_l, tip), (base_r, tip)):
                _box_between(pb, (p0.x, p0.y, p0.z + 9), (p1.x, p1.y, p1.z + 9), 3.0, 18, M.STONE_OLD)
    # cabeceiras: muros de ala abrindo para as margens + lanternas
    for sgn in (-1, 1):
        s_end = sgn * L / 2
        z_end = top[0] if sgn < 0 else top[-1]
        for side in (-1, 1):
            a = C + R @ Vector((s_end, side * (hw - 1.6), z_end + 2.6))
            b = C + R @ Vector((s_end + sgn * 14, side * (hw + 7), z_end + 0.5))
            _box_between(pb, a, b, 3.2, 5.0, M.STONE_OLD)
            post = C + R @ Vector((s_end - sgn * 2, side * (hw - 1.6), z_end))
            pb.box(post, 4.2, 4.2, 11, M.STONE, rot=R)
            pb.box(post + Vector((0, 0, 11)), 3.2, 3.2, 3.2, M.GLOW, rot=R)
            pb.box(post + Vector((0, 0, 14.2)), 4.6, 4.6, 1.4, M.STONE, rot=R)


def wood_bridge(pb, c, ang, L, width, ztop, zwater):
    R = Rz(ang)
    C = Vector((c[0], c[1], 0))
    n = max(4, int(L / 5))
    hw = width / 2
    pts = []
    for k in range(n + 1):
        s = -L / 2 + L * k / n
        z = ztop + 2.5 * (1 - (2 * s / L) ** 2)
        pts.append((s, z))
    # tábuas
    for k in range(n):
        s0, z0 = pts[k]
        s1, z1 = pts[k + 1]
        a = C + R @ Vector((s0, 0, z0))
        b = C + R @ Vector((s1, 0, z1))
        _box_between(pb, a, b, width, 1.4, M.WOOD)
    # vigas por baixo
    for side in (-1, 1):
        for k in range(n):
            s0, z0 = pts[k]
            s1, z1 = pts[k + 1]
            _box_between(pb, C + R @ Vector((s0, side * (hw - 1), z0 - 1.5)), C + R @ Vector((s1, side * (hw - 1), z1 - 1.5)), 1.6, 1.6, M.BARK)
    # corrimão com postes
    for side in (-1, 1):
        for k in range(0, n + 1, 2):
            s, z = pts[k]
            pb.box(C + R @ Vector((s, side * (hw - 0.6), z)), 1.2, 1.2, 6.5, M.WOOD, rot=R)
        for k in range(0, n - 1, 2):
            s0, z0 = pts[k]
            s1, z1 = pts[min(k + 2, n)]
            _box_between(pb, C + R @ Vector((s0, side * (hw - 0.6), z0 + 6)), C + R @ Vector((s1, side * (hw - 0.6), z1 + 6)), 0.9, 0.9, M.WOOD)
    # estacas na água
    for f in (-0.25, 0.25):
        s = L * f
        z = ztop + 2.5 * (1 - (2 * s / L) ** 2)
        for side in (-1, 1):
            p = C + R @ Vector((s, side * (hw - 1.5), zwater - 8))
            pb.box(p, 1.8, 1.8, z - (zwater - 8), M.BARK, rot=R)


def _river_at(x, y):
    """rio mais próximo: (rio, índice, distância ao eixo)"""
    best = (None, 0, 1e9)
    for r in ISL.network:
        d = np.hypot(r.P[:, 0] - x, r.P[:, 1] - y)
        k = int(np.argmin(d))
        if d[k] < best[2]:
            best = (r, k, float(d[k]))
    return best


def build_bridges():
    """Acha cada travessia estrada × rio e põe a ponte alinhada com a estrada."""
    coll_ = coll("Pontes")
    placed = []
    for ri, road in enumerate(ISL.roads):
        # reamostra a estrada a cada 4 studs
        P = []
        for i in range(len(road) - 1):
            a, b = road[i], road[i + 1]
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 4))
            for k in range(n):
                t = k / n
                P.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        P.append(road[-1])
        wet = []
        for (x, y) in P:
            r, k, d = _river_at(x, y)
            wet.append(r is not None and d < r.width[k] / 2 + 3)
        i = 0
        while i < len(P):
            if not wet[i]:
                i += 1
                continue
            j = i
            while j < len(P) and wet[j]:
                j += 1
            a = P[max(i - 4, 0)]
            b = P[min(j + 3, len(P) - 1)]
            i = j
            cx, cy = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            if any(math.hypot(cx - q[1], cy - q[2]) < 70 for q in placed):
                continue
            r, k, _ = _river_at(cx, cy)
            span = math.hypot(b[0] - a[0], b[1] - a[1]) + 26
            ang = math.atan2(b[1] - a[1], b[0] - a[0])
            ux, uy = math.cos(ang), math.sin(ang)
            e1 = zg(cx - ux * span / 2, cy - uy * span / 2)
            e2 = zg(cx + ux * span / 2, cy + uy * span / 2)
            zwater = float(r.level[k])
            reg, _d = ISL.region_at(cx, cy)
            pb = PB()
            name = f"Ponte_{len(placed) + 1:02d}"
            if r.width[k] >= 34 and reg not in ("VilasRuina",):
                ztop = max(e1, e2, zwater + 14) + 1.0
                stone_arch_bridge(pb, (cx, cy), ang, span, 24, ztop, min(e1, e2), zwater)
                name += "_Pedra"
            else:
                ztop = max(e1, e2, zwater + 7) + 0.5
                wood_bridge(pb, (cx, cy), ang, span, 13, ztop, zwater)
                name += "_Madeira"
            pb.finish(name, coll_)
            placed.append((name, cx, cy, ang, ztop))
    return placed


def road_dressing():
    """Lanternas a cada ~70 studs nas estradas (alternando os lados) e placas nas pontas."""
    rnd = random.Random(808)
    posts = GridChunks("Lanternas", coll("Caminhos"), 900.0)
    for road in ISL.roads:
        acc = 0.0
        side = 1
        for i in range(1, len(road)):
            a, b = road[i - 1], road[i]
            seg = math.hypot(b[0] - a[0], b[1] - a[1])
            acc += seg
            if acc < 70:
                continue
            acc = 0.0
            dx, dy = (b[0] - a[0]) / seg, (b[1] - a[1]) / seg
            x, y = b[0] - dy * 11 * side, b[1] + dx * 11 * side
            side = -side
            r, k, d = _river_at(x, y)
            if r is not None and d < r.width[k] / 2 + 12:
                continue
            z = zg(x, y)
            pb = posts.get(x, y)
            pb.box((x, y, z - 1), 1.6, 1.6, 14, M.WOOD)
            pb.box((x, y, z + 12), 1.0, 5.0, 1.0, M.WOOD)
            pb.box((x, y + 2.2, z + 8.6), 2.2, 2.2, 2.8, M.GLOW)
        # placa no começo da estrada
        (x0, y0), (x1, y1) = road[0], road[min(3, len(road) - 1)]
        ang = math.atan2(y1 - y0, x1 - x0)
        px, py = x0 + math.cos(ang) * 30 + math.sin(ang) * 10, y0 + math.sin(ang) * 30 - math.cos(ang) * 10
        z = zg(px, py)
        pb = posts.get(px, py)
        pb.box((px, py, z - 1), 1.4, 1.4, 11, M.WOOD)
        pb.box((px, py, z + 7), 9, 0.8, 2.6, M.WOOD, rot=Rz(ang + rnd.uniform(-0.2, 0.2)))
    posts.finish()


def river_dressing():
    """Pedras nas corredeiras e margens externas, juncos nas margens internas, vitórias-régias nos lagos."""
    rnd = random.Random(404)
    rocks = GridChunks("PedrasDoRio", coll("Vegetacao"), 900.0)
    reeds = GridChunks("Juncos", coll("Vegetacao"), 900.0)
    for r in ISL.network:
        ang = np.arctan2(r.dir[:, 1], r.dir[:, 0])
        turn = np.gradient(np.unwrap(ang))
        for k in range(0, len(r.P), 3):
            x, y = r.P[k]
            if ISL.sample(ISL.sd, x, y) < 30:
                continue
            nx_, ny_ = r.nrm[k]
            hw = r.width[k] / 2
            if r.slope[k] > 0.12 and rnd.random() < 0.7:  # corredeira: pedras dentro d'água
                off = rnd.uniform(-hw * 0.8, hw * 0.8)
                px, py = x + nx_ * off, y + ny_ * off
                s = rnd.uniform(3, 7)
                rocks.get(px, py).blob((px, py, r.level[k] + s * 0.1), s, M.ROCK_DARK, squash=0.55, jitter=0.3, seed=k, rings=3, segs=6)
            side = 1 if turn[k] > 0 else -1  # lado de dentro da curva
            if abs(turn[k]) > 0.01 and rnd.random() < 0.55:
                px, py = x + nx_ * side * (hw + 3), y + ny_ * side * (hw + 3)
                for _ in range(rnd.randint(3, 6)):
                    qx, qy = px + rnd.uniform(-5, 5), py + rnd.uniform(-5, 5)
                    h = rnd.uniform(5, 10)
                    reeds.get(qx, qy).cyl((qx, qy, r.level[k] - 1), 0.5, 0.05, h, 3, M.REED, caps=False)
            if abs(turn[k]) > 0.01 and rnd.random() < 0.35:  # margem externa: pedras grandes
                px, py = x - nx_ * side * (hw + 6), y - ny_ * side * (hw + 6)
                s = rnd.uniform(4, 9)
                c = (px, py, zg(px, py) + s * 0.25)
                flora.boulder(rocks.get(px, py), c, s, M.ROCK if rnd.random() < 0.6 else M.ROCK_DARK, 0.62, 0.2, k + 9)
                flora.moss_cap(rocks.get(px, py), c, s, 0.62, k)
        if r.lake > 0:
            x0, y0 = r.P[0]
            for i in range(int(r.lake / 4)):
                a = rnd.uniform(0, 2 * math.pi)
                d = rnd.uniform(0.2, 0.85) * r.lake
                px, py = x0 + math.cos(a) * d, y0 + math.sin(a) * d
                reeds.get(px, py).cyl((px, py, r.level[0] + 0.15), rnd.uniform(1.8, 3.2), rnd.uniform(1.8, 3.2), 0.3, 6, M.LEAF_LIGHT)
    rocks.finish()
    reeds.finish()



# ---------------------------------------------------------------------------
# Construções
# ---------------------------------------------------------------------------
def house(pb, x, y, rot, w, d, h, roof_mat, rnd):
    z = zg(x, y) - 1.5
    R = Rz(rot)
    pb.box((x, y, z), w, d, h, M.WALL, rot=R)
    pb.box((x, y, z - 4), w + 3, d + 3, 6, M.STONE_OLD, rot=R)  # alicerce
    pb.gable((x, y, z + h), w, d, h * 0.6, roof_mat, rot=R)
    # porta e janelas
    door = R @ Vector((0, -d / 2 - 0.4, 0))
    pb.box((x + door.x, y + door.y, z), 5, 1.2, 9, M.WOOD, rot=R)
    for sx in (-1, 1):
        win = R @ Vector((sx * w * 0.28, -d / 2 - 0.3, h * 0.5))
        pb.box((x + win.x, y + win.y, z + win.z), 4, 1, 4, M.GLOW, rot=R)
    ch = R @ Vector((w * 0.25, 0, 0))
    pb.box((x + ch.x, y + ch.y, z + h + h * 0.25), 4, 4, h * 0.6, M.STONE, rot=R)


def village(pb, sites, seed, roof_mat):
    rnd = random.Random(seed)
    cx = sum(p[0] for p in sites) / len(sites)
    cy = sum(p[1] for p in sites) / len(sites)
    wcx, wcy = W(cx, cy)
    for (px, py) in sites:
        x, y = W(px, py)
        face = math.atan2(wcy - y, wcx - x) + math.pi / 2  # porta para o centro
        w = rnd.uniform(26, 38)
        d = rnd.uniform(22, 30)
        h = rnd.uniform(18, 26)
        house(pb, x, y, face, w, d, h, rnd.choice([roof_mat, M.ROOF]), rnd)
    # poço no centro
    z = zg(wcx, wcy)
    pb.cyl((wcx, wcy, z - 1), 7, 7, 7, 10, M.STONE)
    for sx in (-1, 1):
        pb.box((wcx + sx * 6, wcy, z), 1.6, 1.6, 16, M.WOOD)
    pb.gable((wcx, wcy, z + 15), 16, 10, 6, M.ROOF)


def tower_and_library(pb):
    x, y = W(*core.SITES["torre"])
    z = zg(x, y) - 2
    pb.cyl((x, y, z), 34, 30, 30, 12, M.STONE)
    pb.cyl((x, y, z + 30), 26, 22, 130, 12, M.STONE)
    for k in range(4):
        pb.cyl((x, y, z + 55 + k * 30), 26 - k * 0.8, 26 - k * 0.8, 3, 12, M.STONE_OLD)
    pb.cyl((x, y, z + 160), 32, 32, 8, 12, M.WOOD)
    pb.cyl((x, y, z + 168), 22, 22, 36, 10, M.WALL)
    pb.cyl((x, y, z + 204), 34, 0, 66, 10, M.ROOF_BLUE)
    pb.cyl((x, y, z + 270), 1.5, 1.5, 22, 4, M.WOOD)
    pb.box((x + 6, y, z + 284), 14, 1, 8, M.ROOF_BLUE)
    for k in range(6):
        a = 2 * math.pi * k / 6
        pb.box((x + math.cos(a) * 22.4, y + math.sin(a) * 22.4, z + 100 + (k % 2) * 25), 4, 4, 6, M.GLOW, rot=Rz(a))
    # biblioteca
    bx, by = W(*core.SITES["biblioteca"])
    bz = zg(bx, by) - 2
    R = Rz(math.radians(-12))
    hall = Vector((bx, by, bz))
    pb.box(hall + Vector((0, 0, -4)), 120, 78, 8, M.STONE, rot=R)
    pb.box(hall, 110, 68, 42, M.WALL, rot=R)
    pb.gable(hall + Vector((0, 0, 42)), 110, 68, 30, M.ROOF_BLUE, rot=R)
    for sx in range(-4, 5):
        p = R @ Vector((sx * 12, -38, 0))
        pb.cyl((bx + p.x, by + p.y, bz), 3.4, 3.2, 42, 8, M.STONE)
    ro = R @ Vector((0, 52, 0))
    pb.cyl((bx + ro.x, by + ro.y, bz), 32, 32, 36, 14, M.WALL)
    pb.blob((bx + ro.x, by + ro.y, bz + 36), 33, M.ROOF_BLUE, squash=0.75, jitter=0.0, rings=4, segs=14)
    wing = R @ Vector((-78, 10, 0))
    pb.box((bx + wing.x, by + wing.y, bz), 44, 40, 30, M.WALL, rot=R)
    pb.gable((bx + wing.x, by + wing.y, bz + 30), 44, 40, 18, M.ROOF, rot=R)
    # escadaria
    st = R @ Vector((0, -46, 0))
    for k in range(4):
        so = R @ Vector((0, -46 - k * 4, 0))
        pb.box((bx + so.x, by + so.y, bz - 4 + (3 - k) * 2), 52 - k * 3, 5, 2 + k * 0.1, M.STONE, rot=R)


def guild_post(pb):
    x, y = W(*core.SITES["guilda"])
    z = zg(x, y) - 2
    R = Rz(math.radians(20))
    pb.box((x, y, z), 64, 42, 26, M.WOOD, rot=R)
    pb.gable((x, y, z + 26), 64, 42, 20, M.ROOF, rot=R)
    # torre de vigia de madeira
    tp = R @ Vector((58, -20, 0))
    tx, ty = x + tp.x, y + tp.y
    for sx in (-1, 1):
        for sy in (-1, 1):
            pb.limb((tx + sx * 9, ty + sy * 9, z - 2), (tx + sx * 6, ty + sy * 6, z + 74), 2.2, 1.8, 5, M.WOOD)
    pb.box((tx, ty, z + 72), 22, 22, 3, M.WOOD)
    pb.box((tx, ty, z + 75), 18, 18, 16, M.WOOD)
    pb.cyl((tx, ty, z + 91), 16, 0, 20, 4, M.ROOF, rot=Rz(math.radians(45)))
    # paliçada
    n = 28
    rr = 82
    gate = math.radians(200)
    for k in range(n):
        a = 2 * math.pi * k / n
        if abs((a - gate + math.pi) % (2 * math.pi) - math.pi) < 0.22:
            continue
        px, py = x + math.cos(a) * rr, y + math.sin(a) * rr * 0.8
        pz = zg(px, py)
        pb.limb((px, py, pz - 2), (px, py, pz + 16 + (k % 3) * 2), 2.0, 1.3, 5, M.WOOD)
    # bandeiras
    for k, a in enumerate((0.4, 2.4, 4.4)):
        fx, fy = x + math.cos(a) * 40, y + math.sin(a) * 30
        fz = zg(fx, fy)
        pb.limb((fx, fy, fz - 1), (fx, fy, fz + 38), 1.1, 0.8, 4, M.WOOD)
        pb.box((fx + 5, fy, fz + 24), 10, 0.8, 12, M.ROOF_BLUE)
    # barracas
    for (ox, oy) in ((-40, -45), (-62, 20), (10, 52)):
        hx, hy = x + ox, y + oy
        pb.box((hx, hy, zg(hx, hy) - 1), 20, 16, 12, M.WOOD, rot=R)
        pb.gable((hx, hy, zg(hx, hy) + 11), 20, 16, 9, M.ROOF_BLUE, rot=R)


def stone_ruin_building(pb):
    x, y = W(*core.SITES["ruina_pedra"])
    z = zg(x, y)
    rnd = random.Random(5)
    pb.box((x, y, z - 2), 130, 96, 5, M.STONE_OLD)
    # paredes quebradas: segmentos ao longo do retângulo
    hw, hd = 60, 42
    for (ax, ay, bx_, by_) in ((-hw, -hd, hw, -hd), (hw, -hd, hw, hd), (hw, hd, -hw, hd), (-hw, hd, -hw, -hd)):
        L = math.hypot(bx_ - ax, by_ - ay)
        ang = math.atan2(by_ - ay, bx_ - ax)
        segs = int(L // 14)
        for k in range(segs):
            if rnd.random() < 0.22:
                continue
            t = (k + 0.5) / segs
            px, py = x + ax + (bx_ - ax) * t, y + ay + (by_ - ay) * t
            h = rnd.choice([12, 18, 26, 34, 44]) if rnd.random() < 0.8 else 54
            pb.box((px, py, z), L / segs + 0.4, 7, h, M.STONE_OLD, rot=Rz(ang))
    # colunas e torre parcialmente caída
    for (cx_, cy_, h) in ((-hw, -hd, 70), (hw, -hd, 46), (hw, hd, 82), (-hw, hd, 30)):
        pb.cyl((x + cx_, y + cy_, z), 9, 8, h, 8, M.STONE_OLD)
    pb.box((x + hw - 4, y + hd - 12, z + 82), 20, 9, 8, M.STONE_OLD, rot=Rz(0.5))
    # arco quebrado na entrada
    pb.box((x - 12, y - hd - 1, z), 7, 8, 44, M.STONE)
    pb.box((x + 12, y - hd - 1, z), 7, 8, 30, M.STONE)
    pb.box((x - 6, y - hd - 1, z + 42), 18, 8, 6, M.STONE, rot=Rz(0.1))
    # entulho
    for k in range(34):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(10, 80)
        px, py = x + math.cos(a) * r * 1.1, y + math.sin(a) * r * 0.8
        s = rnd.uniform(3, 9)
        pb.box((px, py, zg(px, py) - 1), s, s * rnd.uniform(0.7, 1.4), s * rnd.uniform(0.5, 1.2), M.STONE_OLD, rot=Rz(rnd.uniform(0, 3)))


def ancient_ruins(pb):
    x, y = W(*core.SITES["ruinas_ancestrais"])
    z = zg(x, y)
    rnd = random.Random(9)
    # plataforma circular em degraus
    pb.cyl((x, y, z - 3), 120, 112, 6, 24, M.STONE_OLD)
    pb.cyl((x, y, z + 3), 96, 92, 4, 24, M.STONE)
    pb.cyl((x, y, z + 7), 34, 32, 5, 16, M.STONE_OLD)
    # círculo de pilares (alguns quebrados / inclinados)
    n = 12
    for k in range(n):
        a = 2 * math.pi * k / n
        px, py = x + math.cos(a) * 84, y + math.sin(a) * 84
        h = rnd.choice([34, 46, 58, 64, 20])
        if k % 5 == 3:
            pb.limb((px, py, z + 4), (px + 14, py + 8, z + 4 + h * 0.8), 5.5, 5.0, 8, M.STONE_OLD)
        else:
            pb.cyl((px, py, z + 4), 5.8, 5.2, h, 8, M.STONE_OLD)
            if h > 45:
                pb.box((px, py, z + 4 + h), 14, 14, 3.5, M.STONE_OLD, rot=Rz(a))
    # arco ancestral grande (como na imagem)
    ax, ay = x - 10, y - 70
    pb.box((ax - 22, ay, z), 12, 12, 78, M.STONE)
    pb.box((ax + 22, ay, z), 12, 12, 56, M.STONE_OLD)
    pb.box((ax - 12, ay, z + 76), 38, 12, 9, M.STONE, rot=Rz(0.0))
    pb.box((ax + 14, ay + 2, z + 56), 12, 10, 8, M.STONE_OLD, rot=Rz(0.4))
    # colunas caídas
    for k in range(5):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(40, 100)
        px, py = x + math.cos(a) * r, y + math.sin(a) * r
        ang = rnd.uniform(0, math.pi)
        pb.limb((px, py, z + 5), (px + math.cos(ang) * 44, py + math.sin(ang) * 44, z + 9), 5, 4.5, 8, M.STONE_OLD)
    # runa brilhante no centro
    pb.cyl((x, y, z + 12), 12, 10, 3, 6, M.GLOW)
    for k in range(26):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(20, 130)
        px, py = x + math.cos(a) * r, y + math.sin(a) * r
        s = rnd.uniform(3, 8)
        pb.box((px, py, zg(px, py) - 1), s, s, s * 0.8, M.STONE_OLD, rot=Rz(rnd.uniform(0, 3)))


# ---------------------------------------------------------------------------
# Yggdrasil
# ---------------------------------------------------------------------------
def yggdrasil():
    x, y = W(*core.SITES["yggdrasil"])
    z = zg(x, y) - 6
    rnd = random.Random(21)
    trunk = PB()
    # tronco: troncos cônicos empilhados com leve torção
    H = 640
    seg = 10
    prev = None
    for k in range(seg):
        t0, t1 = k / seg, (k + 1) / seg
        r0 = 34 + 24 * (1 - t0) + 40 * (1 - t0) ** 6
        r1 = 34 + 24 * (1 - t1) + 40 * (1 - t1) ** 6
        ox0 = math.sin(t0 * 2.2) * 14
        ox1 = math.sin(t1 * 2.2) * 14
        trunk.limb((x + ox0, y + math.cos(t0 * 1.7) * 8, z + H * t0), (x + ox1, y + math.cos(t1 * 1.7) * 8, z + H * t1), r0, r1, 12, M.BARK)
    # raízes grandes
    for k in range(9):
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.2, 0.2)
        L = rnd.uniform(150, 230)
        p0 = (x + math.cos(a) * 40, y + math.sin(a) * 40, z + 60)
        p1 = (x + math.cos(a) * (40 + L * 0.5), y + math.sin(a) * (40 + L * 0.5), z + 14)
        px, py = x + math.cos(a) * (40 + L), y + math.sin(a) * (40 + L)
        p2 = (px, py, zg(px, py) - 12)
        trunk.limb(p0, p1, 26, 15, 7, M.BARK)
        trunk.limb(p1, p2, 15, 5, 7, M.BARK)
    # galhos grossos até as copas
    canopy = PB()
    blobs = []
    for k in range(9):
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.2, 0.2)
        r = rnd.uniform(150, 270)
        tz = z + H * 0.55 + rnd.uniform(0, 70)
        end = (x + math.cos(a) * r, y + math.sin(a) * r, tz + rnd.uniform(90, 150))
        trunk.limb((x, y, z + H * 0.42 + rnd.uniform(0, 60)), end, 18, 7, 7, M.BARK)
        blobs.append(end)
    blobs.append((x, y, z + H + 40))
    for k, (bx, by, bz) in enumerate(blobs):
        rr = rnd.uniform(140, 200) if k < len(blobs) - 1 else 230
        canopy.blob((bx, by, bz), rr, M.LEAF, squash=0.62, jitter=0.16, seed=k, rings=4, segs=9)
        for j in range(3):
            canopy.blob((bx + rnd.uniform(-70, 70), by + rnd.uniform(-70, 70), bz + rnd.uniform(-20, 40)), rr * 0.55, M.LEAF_GOLD if j == 0 else M.LEAF, squash=0.7, jitter=0.2, seed=k * 7 + j, rings=3, segs=7)
    # pedras rúnicas em volta
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.3
        px, py = x + math.cos(a) * 300, y + math.sin(a) * 300
        h = rnd.uniform(26, 48)
        trunk.box((px, py, zg(px, py) - 3), 12, 8, h, M.STONE_OLD, rot=Rz(a))
        trunk.box((px, py, zg(px, py) + h * 0.55), 4, 1, 4, M.GLOW, rot=Rz(a))
    c = coll("Yggdrasil")
    trunk.finish("Yggdrasil_Tronco", c)
    canopy.finish("Yggdrasil_Copa", c)


# ---------------------------------------------------------------------------
# Vegetação
# ---------------------------------------------------------------------------
def pine(pb, x, y, rnd, scale=1.0):
    z = zg(x, y) - 1.0
    h = rnd.uniform(34, 56) * scale
    r = rnd.uniform(9, 13) * scale
    pb.cyl((x, y, z), 2.4 * scale, 1.8 * scale, h * 0.35, 5, M.BARK, caps=False)
    mat = M.LEAF if rnd.random() > 0.15 else M.LEAF_GOLD
    pb.cyl((x, y, z + h * 0.22), r, 0.01, h * 0.55, 6, mat)
    pb.cyl((x, y, z + h * 0.5), r * 0.75, 0.01, h * 0.45, 6, mat)
    pb.cyl((x, y, z + h * 0.72), r * 0.5, 0.01, h * 0.34, 6, mat)


def round_tree(pb, x, y, rnd, scale=1.0):
    z = zg(x, y) - 1.0
    h = rnd.uniform(22, 32) * scale
    pb.cyl((x, y, z), 3.0 * scale, 2.2 * scale, h, 5, M.BARK, caps=False)
    pb.blob((x, y, z + h + 7 * scale), rnd.uniform(13, 18) * scale, M.LEAF if rnd.random() > 0.2 else M.LEAF_GOLD, squash=0.8, jitter=0.15, seed=int(x * 3 + y), rings=3, segs=7)


def rock(pb, x, y, rnd, s):
    z = zg(x, y)
    pb.blob((x, y, z + s * 0.25), s, M.ROCK if rnd.random() > 0.3 else M.ROCK_DARK, squash=0.6, jitter=0.25, seed=int(x + y * 7), rings=3, segs=6)


class GridChunks:
    """Agrupa peças pequenas por área (o Roblox limita cada MeshPart a 2048 studs por eixo)."""

    def __init__(self, prefix, coll_, size=800.0):
        self.prefix, self.coll, self.size = prefix, coll_, size
        self.chunks = {}

    MAX_FACES = 7000  # ~14k triângulos; passou disso abre outro pedaço na mesma área

    def get(self, x, y):
        key = (int(math.floor(x / self.size)), int(math.floor(y / self.size)))
        lst = self.chunks.setdefault(key, [PB()])
        if len(lst[-1].bm.faces) > self.MAX_FACES:
            lst.append(PB())
        return lst[-1]

    def finish(self):
        for (i, j), lst in sorted(self.chunks.items()):
            for k, pb in enumerate(lst):
                pb.finish(f"{self.prefix}_{i + 5}_{j + 5}" + (f"_{k}" if k else ""), self.coll)


# misturas de modelos (flora.py) por região: (nome, peso)
TREE_MIX = {
    "PostoGuilda": (("Abeto", 6), ("PinheiroTorto", 2), ("Morta", 1), ("Betula", 2)),
    "TorreBiblioteca": (("Carvalho", 4), ("Betula", 3), ("Cerejeira", 2), ("Abeto", 2)),
    "Yggdrasil": (("CarvalhoAnciao", 3), ("Carvalho", 3), ("Cerejeira", 3), ("Salgueiro", 1)),
    "VilasRuina": (("Carvalho", 3), ("Cerejeira", 2), ("Betula", 3), ("Salgueiro", 1)),
    "MontanhaCachoeira": (("Abeto", 6), ("PinheiroTorto", 2), ("Betula", 2)),
    "RuinasAncestrais": (("Morta", 3), ("CarvalhoAnciao", 3), ("Cipreste", 2), ("Carvalho", 2)),
    "Centro": (("Carvalho", 1),),
}
TREE_SCALE = {
    "Carvalho": (1.0, 1.5), "Abeto": (0.9, 1.4), "Cerejeira": (1.0, 1.4), "Salgueiro": (1.0, 1.4), "Betula": (1.0, 1.5),
    "PinheiroTorto": (1.0, 1.4), "CarvalhoAnciao": (1.3, 1.8), "Morta": (1.0, 1.5), "Cipreste": (1.0, 1.4),
}
ROCK_MIX = {
    "rio": (("Seixos", 4), ("Rochedo", 4), ("Raizes", 2), ("Lajes", 2)),
    "montanha": (("Agulha", 2), ("Degraus", 3), ("Cristais", 2), ("Balanco", 2), ("Rochedo", 3)),
    "ruinas": (("Runica", 3), ("Pilar", 3), ("Arco", 1), ("Calcamento", 3), ("Lajes", 1)),
}


def _pick(rnd, mix):
    total = sum(w for _, w in mix)
    t = rnd.uniform(0, total)
    for name, w in mix:
        t -= w
        if t <= 0:
            return name
    return mix[-1][0]


def vegetation():
    rnd = random.Random(33)
    dens = {
        "PostoGuilda": 0.9,
        "TorreBiblioteca": 0.45,
        "Centro": 0.0,
        "Yggdrasil": 0.55,
        "VilasRuina": 0.35,
        "MontanhaCachoeira": 0.8,
        "RuinasAncestrais": 0.6,
    }
    cl = coll("Vegetacao")
    pads = ISL.pads
    trees = GridChunks("Arvores", cl, 350.0)
    placed = 0
    tries = 0
    x0, x1 = ISL.X.min(), ISL.X.max()
    y0, y1 = ISL.Y.min(), ISL.Y.max()
    while placed < 700 and tries < 60000:
        tries += 1
        x = rnd.uniform(x0, x1)
        y = rnd.uniform(y0, y1)
        if ISL.sample(ISL.sd, x, y) < 70:
            continue
        reg, d = ISL.region_at(x, y)
        if d > 1.15:
            continue
        p = dens[reg] * (1.0 - 0.5 * d)
        clump = core.fbm(np.array(x), np.array(y), 1 / 220.0, 3, core._N3)
        if rnd.random() > p * (0.15 + 1.4 * float(clump) ** 1.5):
            continue
        if ISL.sample(ISL.river_d, x, y) < 36 or ISL.sample(ISL.road_d, x, y) < 30:
            continue
        if any(math.hypot(x - px, y - py) < rad * 0.95 for (px, py, h0, rad) in pads):
            continue
        h = zg(x, y)
        if h > 300 or h < 0 or ISL.slope(x, y) > 0.9:
            continue
        if reg in ("Centro",):
            continue
        kind = _pick(rnd, TREE_MIX[reg])
        if ISL.sample(ISL.river_d, x, y) < 70 and rnd.random() < 0.5:
            kind = rnd.choice(("Salgueiro", "Cipreste"))
        lo, hi = TREE_SCALE[kind]
        flora.TREES[kind](trees.get(x, y), x, y, zg(x, y), rnd, rnd.uniform(lo, hi))
        placed += 1
    trees.finish()
    # pedras
    rocks = GridChunks("Pedras", cl, 900.0)
    n = 0
    tries = 0
    while n < 150 and tries < 20000:
        tries += 1
        x = rnd.uniform(x0, x1)
        y = rnd.uniform(y0, y1)
        if ISL.sample(ISL.sd, x, y) < 60:
            continue
        reg, d = ISL.region_at(x, y)
        near_river = 22 < ISL.sample(ISL.river_d, x, y) < 90
        mount = reg in ("PostoGuilda", "MontanhaCachoeira") and d < 0.9
        if not (near_river or mount) or ISL.sample(ISL.road_d, x, y) < 30:
            continue
        if any(math.hypot(x - px, y - py) < rad for (px, py, h0, rad) in pads):
            continue
        kind = _pick(rnd, ROCK_MIX["montanha" if mount else "rio"])
        flora.ROCKS[kind](rocks.get(x, y), x, y, zg(x, y), rnd, rnd.uniform(0.7, 1.4))
        n += 1
    # pedras das ruínas e das Pedras Rúnicas (perto das Ruínas Ancestrais e da Yggdrasil)
    for reg_id, count in (("RuinasAncestrais", 22), ("Yggdrasil", 10)):
        k = tries = 0
        while k < count and tries < 4000:
            tries += 1
            x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
            reg, d = ISL.region_at(x, y)
            if reg != reg_id or d > 0.8 or ISL.sample(ISL.sd, x, y) < 60:
                continue
            if ISL.sample(ISL.road_d, x, y) < 26 or ISL.sample(ISL.river_d, x, y) < 30:
                continue
            if any(math.hypot(x - px, y - py) < rad for (px, py, h0, rad) in pads):
                continue
            kind = _pick(rnd, ROCK_MIX["ruinas"])
            flora.ROCKS[kind](rocks.get(x, y), x, y, zg(x, y), rnd, rnd.uniform(0.8, 1.3))
            k += 1
    rocks.finish()
    print("árvores:", placed, "pedras:", n)


def hanging_roots():
    """Raízes penduradas na borda de baixo da ilha (como na imagem)."""
    rnd = random.Random(77)
    roots = GridChunks("RaizesPenduradas", coll("Yggdrasil"), 1000.0)
    pts = core.OUTLINE
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    for k in range(0, len(pts), 5):
        if rnd.random() < 0.35:
            continue
        x, y = pts[k]
        dx, dy = x - cx, y - cy
        L = math.hypot(dx, dy) or 1.0
        dx, dy = dx / L, dy / L
        x, y = x - dx * 30, y - dy * 30
        z = zg(x, y) - 40
        r = rnd.uniform(9, 15)
        p = Vector((x, y, z))
        pb = roots.get(x, y)
        for s in range(4):
            q = p + Vector((dx * rnd.uniform(4, 22) + rnd.uniform(-12, 12), dy * rnd.uniform(4, 22) + rnd.uniform(-12, 12), -rnd.uniform(60, 120)))
            pb.limb(p, q, r, r * 0.65, 6, M.BARK)
            p, r = q, r * 0.65
    roots.finish()


# ---------------------------------------------------------------------------
# Monta tudo
# ---------------------------------------------------------------------------
def build_all():
    cons = coll("Construcoes")
    ruinas = coll("Ruinas")
    bridges = build_bridges()
    pb = PB()
    village(pb, core.SITES["vila_esq"], 1, M.ROOF_BLUE)
    tower_and_library(pb)
    pb.finish("Torre_Biblioteca_VilaEsquerda", cons)
    pb = PB()
    guild_post(pb)
    pb.finish("PostoGuilda", cons)
    pb = PB()
    village(pb, core.SITES["vila_a"], 2, M.ROOF)
    pb.finish("VilaLeste_A", cons)
    pb = PB()
    village(pb, core.SITES["vila_b"], 3, M.ROOF_BLUE)
    pb.finish("VilaLeste_B", cons)
    pb = PB()
    stone_ruin_building(pb)
    pb.finish("ConstrucaoDestruida", ruinas)
    pb = PB()
    ancient_ruins(pb)
    pb.finish("RuinasAncestrais", ruinas)
    yggdrasil()
    vegetation()
    hanging_roots()
    river_dressing()
    road_dressing()
    print("pontes:", [b[0] for b in bridges])


if globals().get("PROPS_ONLY_FLORA"):
    vegetation()
    river_dressing()
    print("ok flora")
else:
    build_all()
    print("ok props")
