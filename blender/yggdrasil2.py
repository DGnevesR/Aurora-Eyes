"""yggdrasil2 — a Yggdrasil nova, pela referência do usuário (carvalho mágico de copa larga):
tronco grosso feito de fios torcidos que se abrem em 5 galhos-mestres, raízes enormes escorrendo
pelo chão, copa em camadas de cartões (verde-azulado embaixo, dourado em cima), musgo pendurado
e a MAGIA: veias de luz ciano subindo pelo tronco e pelas raízes, orbes de luz na copa, pedras
rúnicas em volta e marcadores de efeito (vaga-lumes e luzes) para o Studio.

Mesmo tamanho da antiga (topo da copa na mesma altura, copa ~820 studs) e no mesmo lugar
(core.SITES["yggdrasil"]). Cada objeto vira "<objeto>__<Material>" no FBX (como export_island):
  Ygg_Tronco / Ygg_Galhos / Ygg_Raizes __CascaYgg     casca pintada (yggdrasil_tex.py)
  Ygg_Copa1..n / Ygg_Musgo __FolhasYgg               cartões com alfa
  Ygg_Chao __FolhasB                                 grama em volta
  Ygg_Veias / Ygg_Runas __Veia, Ygg_Orbes __Orbe     viram Neon ciano no Studio
  Ygg_Pedras __PedraRuna                             pedras rúnicas e pedrinhas
  YggFX_Vagalume_n / YggFX_Luz_n __FX                marcadores (Controllers/YggdrasilFX)
  (colisão: cilindros em WorldGen/YggdrasilColliders.luau, gerado aqui)

  blender.exe --background --factory-startup --python blender/yggdrasil2.py -- [--fbx] [--preview]
Saídas: assets/flora/Yggdrasil.fbx, assets/previews/Yggdrasil_*.png; imprime a caixa (Roblox) para
WorldConfig.Yggdrasil.Piece.
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
import flora2 as F  # noqa: E402
import island_core as core  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FBX = "--fbx" in ARGS
PREVIEW = "--preview" in ARGS

F.CARD.update({"YggVerde": ("FolhasYgg", 0, 0), "YggOuro": ("FolhasYgg", 1, 0), "YggMisto": ("FolhasYgg", 0, 1),
               "YggMusgo": ("FolhasYgg", 1, 1)})
UP = Vector((0, 0, 1))
ISL = core.Island()
X0, Y0 = core.W(*core.SITES["yggdrasil"])
Z0 = ISL.height(X0, Y0)
BASE = Vector((X0, Y0, Z0))
OLD_TOP = 858.5  # topo da copa antiga (z do Blender) — a nova termina na mesma altura
HT = OLD_TOP - Z0
CROWN_W = 820.0  # largura da copa antiga (~816 × 752)
rnd = random.Random(8)
COL = bpy.context.scene.collection


def zg(x, y):
    return ISL.height(x, y)


def solid(name, rgb, emit=0.0):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = 0.8
    if emit:
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = (*rgb, 1)
                break
        bsdf.inputs["Emission Strength"].default_value = emit
    return mat


# ---------------------------------------------------------------------------------------------
# malhas
# ---------------------------------------------------------------------------------------------
trunk_m, limbs_m, roots_m = F.Mesh(), F.Mesh(), F.Mesh()
veins_m, orbs_m, runes_m = F.Mesh(), F.Mesh(), F.Mesh()
leaves = [F.Mesh(), F.Mesh(), F.Mesh()]
moss_m, ground_m, stones_m = F.Mesh(), F.Mesh(), F.Mesh()
SEGS = []  # (a, b, raio) para as caixas de colisão
MARKS = []  # (nome, posição)


def btube(m, pts, radii, sides, rep, collide_min=9.0):
    F.tube(m, pts, radii, sides=sides, rep_studs=rep)
    for i in range(len(pts) - 1):
        r = max(radii[i], radii[i + 1])
        if r >= collide_min:
            SEGS.append([pts[i].copy(), pts[i + 1].copy(), r])


def sphere(m, c, r, segs=8, rings=6):
    rows = []
    for i in range(rings + 1):
        th = math.pi * i / rings
        row = []
        for k in range(segs + 1):
            ph = 2 * math.pi * k / segs
            row.append(c + Vector((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th))) * r)
        rows.append(row)
    for i in range(rings):
        for k in range(segs):
            m.face([rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]], [(0, 0)] * 4)


def box(m, c, size, rot_z=0.0, taper=1.0, lean=Vector((0, 0, 0))):
    """caixa (base em c, altura size.z), topo afinado (taper) e inclinado (lean)"""
    sx, sy, sz = size.x / 2, size.y / 2, size.z
    ca, sa = math.cos(rot_z), math.sin(rot_z)

    def P(x, y, z):
        k = 1 - (1 - taper) * (z / sz)
        x, y = x * k, y * k
        return c + Vector((x * ca - y * sa, x * sa + y * ca, z)) + lean * (z / sz)
    v = [P(-sx, -sy, 0), P(sx, -sy, 0), P(sx, sy, 0), P(-sx, sy, 0), P(-sx, -sy, sz), P(sx, -sy, sz), P(sx, sy, sz), P(-sx, sy, sz)]
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        m.face([v[i] for i in f], [(0, 0), (1, 0), (1, 1), (0, 1)])
    return v


# ---------------------------------------------------------------------------------------------
# tronco torcido (fios) → 5 galhos-mestres
# ---------------------------------------------------------------------------------------------
R0 = 66.0
HF = 0.38 * HT
NS = 7
TW = 1.6
NL = 5
LIMB_A = [2 * math.pi * k / NL + rnd.uniform(-0.25, 0.25) for k in range(NL)]


def trunk_r(t):
    return R0 * (1.18 - 0.38 * t) + R0 * 0.7 * (1 - t) ** 6


def center(t):
    return BASE + Vector((math.sin(t * 2.0) * 10, math.cos(t * 1.4) * 6, -10 + t * HF))


NT = 12
fork = center(1.0)
for i in range(NS):
    phi = 2 * math.pi * i / NS
    pts, rad = [], []
    for j in range(NT):
        t = j / (NT - 1)
        a = phi + TW * t
        pts.append(center(t) + Vector((math.cos(a), math.sin(a), 0)) * trunk_r(t) * 0.6)
        rad.append(trunk_r(t) * 0.44)
    # o fio segue para o galho-mestre dele
    la = LIMB_A[i % NL]
    d = Vector((math.cos(la), math.sin(la), 0))
    pts += [fork + d * R0 * 0.75 + UP * 45, fork + d * R0 * 1.5 + UP * 95]
    rad += [rad[-1] * 0.85, rad[-1] * 0.6]
    btube(trunk_m, pts, rad, 10, 40)
core_pts = [center(j / (NT - 1)) for j in range(NT)]
btube(trunk_m, core_pts, [trunk_r(j / (NT - 1)) * 0.72 for j in range(NT)], 12, 45)

tips, along, limb_paths = [], [], []
for k in range(NL):
    a = LIMB_A[k]
    L = 0.46 * HT * rnd.uniform(0.9, 1.08)
    h = Vector((math.cos(a), math.sin(a), 0))
    p0 = fork + UP * 30 + h * R0 * 0.6
    pts = []
    for j in range(7):
        t = j / 6
        p = p0 + h * L * 0.8 * t + UP * (L * 0.62 * (t * 1.25 - 0.4 * t * t))
        if 0 < j < 6:
            p += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.4, 0.4))) * L * 0.04
        pts.append(p)
    rad = [R0 * (0.62 - 0.5 * j / 6) for j in range(7)]
    btube(limbs_m, pts, rad, 10, 32)
    limb_paths.append((pts, rad))
    tips.append(pts[-1])
    # galhos secundários e terciários
    for s in range(4):
        t = 0.32 + 0.16 * s + rnd.uniform(-0.04, 0.04)
        i = min(int(t * 6), 5)
        q = pts[i].lerp(pts[i + 1], t * 6 - i)
        r0 = (rad[i] * (1 - (t * 6 - i)) + rad[i + 1] * (t * 6 - i)) * 0.5
        a2 = a + (1 if s % 2 else -1) * rnd.uniform(0.55, 1.15)
        d2 = Vector((math.cos(a2), math.sin(a2), rnd.uniform(0.35, 0.8))).normalized()
        L2 = L * rnd.uniform(0.38, 0.52)
        e = q + d2 * L2
        path = F.curve_path(q, e, 5, rnd, L2 * 0.07)
        btube(limbs_m, path, [r0, r0 * 0.75, r0 * 0.5, r0 * 0.3, r0 * 0.14], 7, 22)
        tips.append(e)
        along.append(path[2])
        for u in range(2):
            q2 = path[2 + u]
            a3 = a2 + rnd.choice((-1, 1)) * rnd.uniform(0.5, 1.0)
            d3 = Vector((math.cos(a3), math.sin(a3), rnd.uniform(0.2, 0.7))).normalized()
            e3 = q2 + d3 * L2 * rnd.uniform(0.4, 0.6)
            btube(limbs_m, [q2, q2.lerp(e3, 0.5) + UP * 6, e3], [r0 * 0.3, r0 * 0.18, r0 * 0.07], 5, 16)
            tips.append(e3)
# guia central (enche o topo da copa)
lead = F.curve_path(fork + UP * 20, fork + UP * (HT * 0.36), 5, rnd, 18)
btube(limbs_m, lead, [R0 * 0.5, R0 * 0.38, R0 * 0.26, R0 * 0.16, R0 * 0.08], 9, 30)
tips.append(lead[-1])
along.append(lead[2])

# ---------------------------------------------------------------------------------------------
# copa: tufos de cartões; dourado em cima / verde-azulado embaixo
# ---------------------------------------------------------------------------------------------
clumps = [(p, 1.0) for p in tips] + [(p, 0.8) for p in along]
zlo = min(p.z for p, _ in clumps)
zhi = max(p.z for p, _ in clumps)
crown_c = Vector((X0, Y0, (zlo + zhi) / 2))
CR, CS = 0.115 * HT, 0.085 * HT
for n, (c, w) in enumerate(clumps):
    m = leaves[n % len(leaves)]
    r = CR * w * rnd.uniform(0.85, 1.15)
    for _ in range(int(20 * w)):
        while True:
            d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
            if d.length <= 1:
                break
        p = c + Vector((d.x * r, d.y * r, d.z * r * 0.55))
        out = p - c
        out = out.normalized() if out.length > 1e-3 else UP.copy()
        hgt = (p.z - zlo) / max(zhi - zlo, 1)
        score = hgt * 0.6 + out.z * 0.45 + rnd.uniform(-0.25, 0.25)
        kind = "YggOuro" if score > 0.6 else "YggMisto" if score > 0.33 else "YggVerde"
        up_dir = (out * 0.8 + UP * 0.55).normalized()
        wv = up_dir.cross(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.3))))
        if wv.length < 1e-3:
            wv = up_dir.cross(Vector((1, 0, 0)))
        wv.normalize()
        s = CS * w * rnd.uniform(0.8, 1.2)
        F.card(m, p - up_dir * s * 0.35, up_dir, wv, s, kind, crown_c, flip=rnd.random() < 0.5)

# musgo pendurado nos galhos
for pts, rad in limb_paths:
    for j in (2, 3, 4, 5):
        for _ in range(3):
            q = pts[j] + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * rad[j] * 0.6 - UP * rad[j] * 0.8
            s = rnd.uniform(0.08, 0.14) * HT
            a = rnd.uniform(0, math.pi)
            for wv in (Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))):
                F.card(moss_m, q - UP * s, UP, wv, s, "YggMusgo", q + UP * 8, aspect=0.55)

for c, w in clumps[::2]:  # cortinas de musgo saindo de baixo da copa
    for _ in range(2):
        q = c + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * CR * 0.8 - UP * CR * 0.3
        s = rnd.uniform(0.07, 0.12) * HT
        a = rnd.uniform(0, math.pi)
        for wv in (Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))):
            F.card(moss_m, q - UP * s, UP, wv, s, "YggMusgo", q + UP * 8, aspect=0.55)

# ---------------------------------------------------------------------------------------------
# escala: topo e largura iguais aos da antiga
# ---------------------------------------------------------------------------------------------
TREE = [trunk_m, limbs_m, moss_m] + leaves


def bounds(meshes):
    mn, mx = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for m in meshes:
        for v in m.bm.verts:
            mn = Vector(map(min, mn, v.co))
            mx = Vector(map(max, mx, v.co))
    return mn, mx


mn, mx = bounds(TREE)
kz = (OLD_TOP - Z0) / (mx.z - Z0)
kxy = CROWN_W / max(mx.x - mn.x, mx.y - mn.y)
print("YGG: antes da escala altura %.0f largura %.0f → kz %.3f kxy %.3f" % (mx.z - Z0, max(mx.x - mn.x, mx.y - mn.y), kz, kxy), flush=True)


def scale_pt(p):
    return Vector((BASE.x + (p.x - BASE.x) * kxy, BASE.y + (p.y - BASE.y) * kxy, BASE.z + (p.z - BASE.z) * kz))


for m in TREE:
    for v in m.bm.verts:
        v.co = scale_pt(v.co)
for sgm in SEGS:
    sgm[0], sgm[1] = scale_pt(sgm[0]), scale_pt(sgm[1])
    sgm[2] *= (kxy + kz) / 2
fork = scale_pt(fork)
R0S = R0 * kxy  # raio do tronco já na escala (R0 fica o original: trunk_r usa ele)


def trunk_r_s(t):
    return trunk_r(t) * kxy


def center_s(t):
    return scale_pt(center(t))


# ---------------------------------------------------------------------------------------------
# raízes pelo chão
# ---------------------------------------------------------------------------------------------
root_paths = []
NR = 10
for k in range(NR):
    a = 2 * math.pi * k / NR + rnd.uniform(-0.15, 0.15)
    d = Vector((math.cos(a), math.sin(a), 0))
    side = d.cross(UP)
    L = rnd.uniform(220, 300)
    pts, rad = [], []
    for j, (dist, hz, rr) in enumerate(((R0S * 0.55, 90, 0.62), (R0S + 25, 34, 0.5), (R0S + L * 0.35, 0, 0.36),
                                        (R0S + L * 0.65, 0, 0.22), (R0S + L, 0, 0.08))):
        p = BASE + d * dist + side * (math.sin(j * 1.3 + k) * 18 if j > 1 else 0)
        r = R0S * rr
        z = (BASE.z + hz) if j < 2 else zg(p.x, p.y) + r * 0.25
        pts.append(Vector((p.x, p.y, z)))
        rad.append(r)
    btube(roots_m, pts, rad, 9, 30)
    root_paths.append((pts, rad))
    for j in (2, 3):  # raízes laterais
        a2 = a + rnd.choice((-1, 1)) * rnd.uniform(0.5, 1.0)
        d2 = Vector((math.cos(a2), math.sin(a2), 0))
        q = pts[j]
        e = q + d2 * rnd.uniform(70, 120)
        m_ = q.lerp(e, 0.5)
        sub = [q, Vector((m_.x, m_.y, zg(m_.x, m_.y) + 3)), Vector((e.x, e.y, zg(e.x, e.y) - 1))]
        btube(roots_m, sub, [rad[j] * 0.5, rad[j] * 0.3, rad[j] * 0.08], 6, 18)

# ---------------------------------------------------------------------------------------------
# magia: veias de luz no tronco e nas raízes, orbes na copa, pedras rúnicas
# ---------------------------------------------------------------------------------------------
VR = 3.2
for i in range(0, NS, 2):
    phi = 2 * math.pi * i / NS
    pts = []
    for j in range(16):
        t = j / 15 * 0.96
        a = phi + TW * t
        rr = trunk_r_s(t) * (0.6 + 0.44) + VR * 0.3
        da = math.sin(t * 9 + i) * 0.12  # serpenteia em volta do fio
        pts.append(center_s(t) + Vector((math.cos(a + da * 0.3), math.sin(a + da * 0.3), 0)) * rr)
    F.tube(veins_m, pts, [VR * (1.2 if j < 12 else 0.8) for j in range(16)], sides=5, rep_studs=20)
    for _ in range(3):  # capilares
        j0 = rnd.randint(3, 12)
        t0 = j0 / 15 * 0.96
        a0 = phi + TW * t0
        sgn = rnd.choice((-1, 1))
        cap = []
        for u in range(5):
            t = t0 + u * 0.03
            a = a0 + sgn * u * 0.09
            rr = trunk_r_s(t) * 1.04 + VR * 0.3
            cap.append(center_s(t) + Vector((math.cos(a), math.sin(a), 0)) * rr)
        F.tube(veins_m, cap, [VR * 0.8, VR * 0.7, VR * 0.55, VR * 0.4, VR * 0.2], sides=4, rep_studs=20)
for k in range(0, NR, 3):  # veias nas raízes
    pts, rad = root_paths[k]
    vp = [p + UP * r * 0.93 for p, r in zip(pts[1:], rad[1:])]
    F.tube(veins_m, vp, [VR, VR * 0.9, VR * 0.7, VR * 0.3], sides=5, rep_studs=20)

for _ in range(16):  # orbes de luz na copa
    c, _w = rnd.choice(clumps)
    p = scale_pt(c) + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.6, 0.2))) * CR * 0.7
    sphere(orbs_m, p, rnd.uniform(3.5, 6.5))
    MARKS.append(("YggFX_Orbe", p))
sphere(orbs_m, fork + UP * 40 + Vector((25, -20, 0)), 9)  # o brilho grande no meio da copa

# pedras rúnicas em volta (no lugar das antigas) com runa acesa
for k in range(7):
    a = 2 * math.pi * k / 7 + 0.3
    px, py = X0 + math.cos(a) * 300, Y0 + math.sin(a) * 300
    h = rnd.uniform(30, 50)
    c = Vector((px, py, zg(px, py) - 3))
    box(stones_m, c, Vector((14, 9, h)), rot_z=a, taper=0.82, lean=Vector((rnd.uniform(-2, 2), rnd.uniform(-2, 2), 0)))
    out = Vector((math.cos(a), math.sin(a), 0))
    rc = c + out * 4.7 + UP * h * 0.45
    side = Vector((-math.sin(a), math.cos(a), 0))
    for p0, p1 in ((rc - UP * 9, rc + UP * 9), (rc + UP * 4 - side * 3.5, rc + UP * 9 + side * 0.5),
                   (rc - UP * 2 + side * 3.5, rc + UP * 3 - side * 0.5)):
        F.tube(runes_m, [p0, p1], [0.9, 0.9], sides=4, rep_studs=10)
    SEGS.append([c + UP * h * 0.5 - UP * h * 0.5, c + UP * h, 7.0])
    MARKS.append(("YggFX_Runa", rc + out * 4))

# chão: grama e pedrinhas em volta do pé
for _ in range(70):
    a = rnd.uniform(0, 2 * math.pi)
    dd = rnd.uniform(R0S * 1.3, R0S + 240)
    x, y = X0 + math.cos(a) * dd, Y0 + math.sin(a) * dd
    F.grass_ring(ground_m, x, y, zg(x, y) + 0.3, rnd, 3, 9, rnd.uniform(9, 15))

# marcadores de efeito: vaga-lumes (pé e copa) e luzes (veias e copa)
for k in range(8):
    a = 2 * math.pi * k / 8
    dd = R0S + rnd.uniform(60, 200)
    x, y = X0 + math.cos(a) * dd, Y0 + math.sin(a) * dd
    MARKS.append(("YggFX_Vagalume", Vector((x, y, zg(x, y) + 20))))
for _ in range(8):
    c, _w = rnd.choice(clumps)
    MARKS.append(("YggFX_Vagalume", scale_pt(c) - UP * CR * 0.6))
for t in (0.12, 0.55):
    MARKS.append(("YggFX_Luz", center_s(t) + Vector((R0S * 1.4, 0, 0))))
    MARKS.append(("YggFX_Luz", center_s(t) - Vector((R0S * 1.4, 0, 0))))
MARKS.append(("YggFX_Luz", fork + UP * 120))

# ---------------------------------------------------------------------------------------------
# objetos
# ---------------------------------------------------------------------------------------------
bark = F.tex_material("CascaYgg")
leaf = F.tex_material("FolhasYgg", True)
grass = F.tex_material("FolhasB", True)
veia = solid("Veia", (0.25, 0.95, 1.0), emit=2.5)
orbe = solid("Orbe", (0.55, 1.0, 1.0), emit=3)
pedra = solid("PedraRuna", (0.42, 0.45, 0.5))
fxm = solid("FX", (1, 0, 1))

objs = []
for name, m, mat, custom in (("Ygg_Tronco", trunk_m, bark, False), ("Ygg_Galhos", limbs_m, bark, False),
                             ("Ygg_Raizes", roots_m, bark, False), ("Ygg_Musgo", moss_m, leaf, True),
                             ("Ygg_Chao", ground_m, grass, True), ("Ygg_Veias", veins_m, veia, False),
                             ("Ygg_Runas", runes_m, veia, False), ("Ygg_Orbes", orbs_m, orbe, False),
                             ("Ygg_Pedras", stones_m, pedra, False)):
    objs.append(m.finish(name + "__" + mat.name, mat, COL, custom))
for i, m in enumerate(leaves):
    objs.append(m.finish("Ygg_Copa%d__FolhasYgg" % (i + 1), leaf, COL, True))
counts = {}
for name, p in MARKS:
    counts[name] = counts.get(name, 0) + 1
    m = F.Mesh()
    box(m, p - UP * 1, Vector((2, 2, 2)))
    objs.append(m.finish("%s_%d__FX" % (name, counts[name]), fxm, COL))
# colisão: cilindros (eixo X do Roblox ao longo do galho) no formato de IslandColliders.luau
def rb(v):
    return (v[0], v[2], -v[1])


def fmt(x):
    return ("%.2f" % x).rstrip("0").rstrip(".")


rows = []
for a, b, r in SEGS:
    d = b - a
    L = d.length
    if L < 1e-3:
        continue
    ax = d.normalized()
    s1 = ax.cross(UP) if abs(ax.dot(UP)) < 0.95 else ax.cross(Vector((1, 0, 0)))
    s1.normalize()
    c = (a + b) / 2
    w = r * 1.7
    vals = ["C"] + [fmt(x) for x in rb(c)] + [fmt(x) for x in rb(ax)] + [fmt(x) for x in rb(s1)] + [fmt(L + r * 0.6), fmt(w), fmt(w), "t"]
    rows.append('\t"' + ",".join(vals) + '",')
with open(os.path.join(ROOT, "src", "ServerScriptService", "WorldGen", "YggdrasilColliders.luau"), "w", encoding="utf8", newline="\n") as f:
    f.write("--!strict\n-- GERADO por blender/yggdrasil2.py — não editar à mão.\n"
            "-- Colisão invisível da Yggdrasil nova (tronco, galhos grossos, raízes, pedras rúnicas), mesmo formato\n"
            "-- de IslandColliders.luau: forma, posição XYZ, eixo X, eixo Y, tamanho XYZ (Roblox), tipo.\n"
            "return {\n" + "\n".join(rows) + "\n}\n")
print("YGG: colisores", len(rows), flush=True)
objs = [o for o in objs if o]

tris = 0
mn, mx = Vector((1e9,) * 3), Vector((-1e9,) * 3)
for o in objs:
    o.data.calc_loop_triangles()
    if not o.name.startswith("YggColisor"):
        tris += len(o.data.loop_triangles)
    for v in o.data.vertices:
        mn = Vector(map(min, mn, v.co))
        mx = Vector(map(max, mx, v.co))
big = max(((o.name, len(o.data.loop_triangles)) for o in objs), key=lambda t: t[1])
c, s = (mn + mx) / 2, mx - mn
print("YGG: objetos %d (colisores %d), triângulos %d, maior %s %d" % (len(objs), len(SEGS), tris, big[0], big[1]), flush=True)
print("YGG: topo %.1f (antiga %.1f), largura %.0f × %.0f, chão %.1f" % (mx.z, OLD_TOP, s.x, s.y, Z0), flush=True)
print("TRONCO: %.1f, %.1f, %.1f" % rb(BASE), flush=True)
print("PIECE: Center = Vector3.new(%.1f, %.1f, %.1f), Size = Vector3.new(%.1f, %.1f, %.1f)" % (c.x, c.z, -c.y, s.x, s.z, s.y), flush=True)

if FBX:
    out = os.path.join(ROOT, "assets", "flora", "Yggdrasil.fbx")
    for o in bpy.context.view_layer.objects:
        o.select_set(o in objs)
    bpy.ops.export_scene.fbx(filepath=out, use_selection=False, object_types={"MESH"}, path_mode="COPY", embed_textures=True,
                             mesh_smooth_type="FACE", apply_unit_scale=True, axis_forward="-Z", axis_up="Y",
                             bake_space_transform=False)
    print("YGG: fbx", out, flush=True)

if PREVIEW:
    import flora2_scene
    for o in objs:
        if o.name.startswith(("YggColisor", "YggFX")):
            o.hide_render = True
    # chão de terra embaixo (só na prévia)
    gm = F.Mesh()
    n = 24
    for i in range(n):
        for j in range(n):
            pts = []
            for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)):
                x = X0 - 600 + (i + di) * 50
                y = Y0 - 600 + (j + dj) * 50
                pts.append(Vector((x, y, zg(x, y) - 1)))
            gm.face(pts, [(0, 0)] * 4)
    gm.finish("Chao_previa", solid("ChaoPrevia", (0.28, 0.42, 0.2)), COL)
    tag = os.path.join(ROOT, "assets", "previews", "Yggdrasil_%s.png")
    flora2_scene.render(tag % "longe", cam=((X0, Y0 - 1900, Z0 + 420), 82, 40), res=(1400, 1000))
    cam = bpy.context.scene.camera
    cam.location = (X0 + 40, Y0 - 520, Z0 + 120)
    cam.rotation_euler = (math.radians(84), 0, 0)
    cam.data.lens = 26
    bpy.context.scene.render.filepath = tag % "tronco"
    bpy.ops.render.render(write_still=True)
    print("YGG: preview ok", flush=True)
