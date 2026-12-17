"""ruinas_spawn — santuário de pedra em ruínas onde os jogadores nascem (referência "Ancient Stone Ruins
Spawnpoint"): plataforma redonda em três degraus com piso de paralelepípedos em anéis, escadarias com
muretas, anel de pilares gravados (inteiros, quebrados e um toco), pilares caídos com musgo, estelas
inclinadas, altar central de dois degraus com o selo de runas dourado, quatro braseiros de pedra com fogo
e lampiões de poste nos pés das escadas.
  blender --background --factory-startup --python blender/vila_build.py -- ruinas_spawn
Origem = centro, z = 0 no chão. Escadas viradas para as estradas (ângulos no Blender: x = leste,
y = norte do mapa). Também grava tools/studio/ruinas_spawn_colisao.lua (blocos de colisão invisíveis,
em coordenadas do Roblox relativas ao centro) — o Studio usa isso em vez da colisão da malha.
"""
import math
import os

from mathutils import Matrix, Vector

VIEW_SCALE = 150
VIEW_Z = 8

FUNDO = -8.0
PISO = 3.6  # topo do piso da plataforma
TIERS = [(66.0, 1.2), (62.5, 2.4)]  # anéis de degrau (raio externo, topo); o piso vai até R_PISO
R_PISO = 59.0
ALTAR = [(20.0, 4.8), (17.0, 6.0)]
R_SELO = 16.6
ESCADAS = [0.0, 41.0, 145.0]  # graus: leste, nordeste, noroeste (onde chegam as estradas)
ESC_W = 16.0
R_PILAR = 44.0
# (ângulo, tipo): T = inteiro, B = quebrado, S = toco
PILARES = [(15, "T"), (75, "B"), (105, "T"), (165, "T"), (195, "S"), (225, "T"), (255, "B"), (285, "T"),
           (315, "T"), (345, "B")]
ESTELAS = [(60, 33, 9.0, 0.12), (210, 32, 7.5, -0.16), (240, 33, 8.5, 0.08), (330, 32, 6.5, -0.2)]
BRASEIROS = [45, 135, 225, 315]
R_BRAS = 23.5

COL = []  # colisão: ("box", centro, tamanho, yaw) | ("cyl", centro_base, raio, altura)


def Rz(a):
    return Matrix.Rotation(a, 3, "Z")


def ang_dist(a, b):
    d = (a - b + 180) % 360 - 180
    return abs(d)


def perto_escada(a_deg, margem):
    return any(ang_dist(a_deg, e) < margem for e in ESCADAS)


def col_box(c, size, yaw=0.0):
    COL.append(("box", Vector(c), tuple(size), yaw))


def setor(k, r0, r1, a0, a1, z0, z1, mat):
    """Prisma de anel entre os raios r0..r1 e os ângulos a0..a1 (rad), de z0 a z1."""
    pts = [(math.cos(a0) * r0, math.sin(a0) * r0, z0), (math.cos(a1) * r0, math.sin(a1) * r0, z0),
           (math.cos(a1) * r1, math.sin(a1) * r1, z0), (math.cos(a0) * r1, math.sin(a0) * r1, z0)]
    k.extrude(pts, (0, 0, z1 - z0), mat)


def plataforma(k):
    n = 96
    k.cyl((0, 0, FUNDO), R_PISO, PISO - 0.05 - FUNDO, n, "Cantaria")
    COL.append(("cyl", Vector((0, 0, FUNDO)), R_PISO, PISO - FUNDO))
    r_in = R_PISO
    for (r_out, top) in reversed(TIERS):
        for i in range(n):
            a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            am = math.degrees((a0 + a1) / 2)
            if perto_escada(am, math.degrees(math.atan2(ESC_W / 2 + 2.6, r_out)) + 1.5):
                continue
            setor(k, r_in - 0.3, r_out, a0, a1, FUNDO, top, "Cantaria")
        COL.append(("ring", Vector((0, 0, FUNDO)), r_out, top - FUNDO))
        r_in = r_out
    # piso em anéis de paralelepípedos (u ao longo do círculo)
    T = 10.0
    rings = [17.0, 20.0, 23.0, 26.5, 30.0, 34.0, 38.0, 42.0, 46.0, 50.0, 54.0, R_PISO]
    for r0, r1 in zip(rings[:-1], rings[1:]):
        m = max(24, int(2 * math.pi * r1 / 4.5))
        for i in range(m):
            a0, a1 = 2 * math.pi * i / m, 2 * math.pi * (i + 1) / m
            rm = (r0 + r1) / 2
            p = [Vector((math.cos(a0) * r0, math.sin(a0) * r0, PISO)), Vector((math.cos(a1) * r0, math.sin(a1) * r0, PISO)),
                 Vector((math.cos(a1) * r1, math.sin(a1) * r1, PISO)), Vector((math.cos(a0) * r1, math.sin(a0) * r1, PISO))]
            uv = [(a0 * rm / T, r0 / T), (a1 * rm / T, r0 / T), (a1 * rm / T, r1 / T), (a0 * rm / T, r1 / T)]
            k.face("Paralelepipedo", p, uv)
    # faixa de cantaria na borda do piso
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        if perto_escada(math.degrees((a0 + a1) / 2), math.degrees(math.atan2(ESC_W / 2, R_PISO)) + 1):
            continue
        setor(k, R_PISO - 2.2, R_PISO, a0, a1, PISO - 0.3, PISO + 0.12, "Cantaria")


def escadas(k):
    for a_deg in ESCADAS:
        a = math.radians(a_deg)
        u = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-math.sin(a), math.cos(a), 0))
        R = Rz(a)
        degraus = [(R_PISO - 1.0, R_PISO + 3.0, 2.7), (R_PISO + 3.0, R_PISO + 6.0, 1.8), (R_PISO + 6.0, R_PISO + 9.0, 0.9),
                   (R_PISO + 9.0, R_PISO + 12.0, 0.15)]
        for (r0, r1, top) in degraus:
            c = u * ((r0 + r1) / 2) + Vector((0, 0, FUNDO))
            k.box(c, (r1 - r0 + 0.05, ESC_W, top - FUNDO), "Cantaria", rot=R)
            col_box(u * ((r0 + r1) / 2) + Vector((0, 0, (top + FUNDO) / 2)), (r1 - r0, ESC_W, top - FUNDO), a)
        # muretas laterais (rampa de pedra) com pilarete na ponta
        for s in (-1, 1):
            base = t * s * (ESC_W / 2 + 1.3)
            ra, rb = R_PISO - 4.0, R_PISO + 12.0
            pts = [base + u * ra + Vector((0, 0, FUNDO)), base + u * rb + Vector((0, 0, FUNDO)),
                   base + u * rb + Vector((0, 0, 1.6)), base + u * (ra + 2.0) + Vector((0, 0, PISO + 1.6)),
                   base + u * ra + Vector((0, 0, PISO + 1.6))]
            k.extrude([p - t * 1.3 for p in pts], t * 2.6, "Cantaria")
            pc = base + u * (rb - 1.0)
            k.box(pc + Vector((0, 0, 0)), (3.2, 3.2, 3.4), "Cantaria", rot=R)
            k.box(pc + Vector((0, 0, 3.4)), (3.8, 3.8, 0.5), "Pedra", rot=R)
            col_box(base + u * ((ra + rb) / 2) + Vector((0, 0, 1.6)), (rb - ra, 2.6, 6.4), a)
            # lampião no pé da escada
            lp = base + u * (rb + 3.5) + t * s * 1.5
            lampiao(k, lp)


def lampiao(k, p):
    p = Vector(p)
    k.box(p, (1.6, 1.6, 1.0), "Pedra")
    k.box(p + Vector((0, 0, 1.0)), (0.45, 0.45, 5.0), "Ferro")
    z = 6.0
    k.box(p + Vector((0, 0, z)), (1.3, 1.3, 0.25), "Ferro")
    k.box(p + Vector((0, 0, z + 0.25)), (0.95, 0.95, 1.4), "Luz")
    for ox in (-0.55, 0.55):
        for oy in (-0.55, 0.55):
            k.box(p + Vector((ox, oy, z + 0.25)), (0.12, 0.12, 1.4), "Ferro")
    k.box(p + Vector((0, 0, z + 1.65)), (1.5, 1.5, 0.25), "Ferro")
    k.cyl(p + Vector((0, 0, z + 1.9)), 0.8, 0.6, 4, "Ferro", r2=0.1, rot=Rz(math.pi / 4))
    k.marker("Luz", p + Vector((0, 0, z + 0.9)))


def hera(k, c, R, half, h, face_out):
    """Folhas de hera grudadas numa face (face_out = normal local x+)."""
    r = k.rnd
    for _ in range(int(h * 3)):
        z = r.random() ** 1.4 * h
        s = r.uniform(-half, half) * (1 - z / (h * 1.4))
        p = c + R @ Vector((face_out * (half + 0.08), s, z))
        k.box(p, (0.12, r.uniform(0.6, 1.0), r.uniform(0.6, 1.0)), "Musgo", rot=R @ Matrix.Rotation(r.uniform(-0.6, 0.6), 3, "X"),
              base=False)


def pilar(k, a_deg, tipo):
    r = k.rnd
    a = math.radians(a_deg)
    R = Rz(a)
    c = Vector((math.cos(a) * R_PILAR, math.sin(a) * R_PILAR, PISO))
    k.box(c, (7.4, 7.4, 1.3), "Cantaria", rot=R)
    k.box(c + Vector((0, 0, 1.3)), (6.4, 6.4, 0.8), "Cantaria", rot=R)
    z0 = 2.1
    H = {"T": 26.0 + r.uniform(-1.5, 3.0), "B": r.uniform(13.0, 18.0), "S": 3.6}[tipo]
    k.box(c + Vector((0, 0, z0)), (5.0, 5.0, H), "Cantaria", rot=R)
    col_box(c + Vector((0, 0, (z0 + H) / 2)), (5.6, 5.6, z0 + H), a)
    if tipo != "S":
        hp = min(H - 3.0, 15.0)
        for s in (-1, 1):  # painel gravado nas faces de dentro e de fora
            k.box(c + R @ Vector((s * 2.55, 0, z0 + 1.8)), (0.15, 3.4, hp), "Entalhe", rot=R)
    if tipo == "T":
        k.box(c + Vector((0, 0, z0 + H)), (5.8, 5.8, 0.9), "Cantaria", rot=R)
        tilt = Matrix.Rotation(r.uniform(-0.12, 0.12), 3, "X") if r.random() < 0.4 else Matrix.Identity(3)
        k.box(c + Vector((0, 0, z0 + H + 0.9)), (7.0, 7.0, 1.6), "Cantaria", rot=R @ tilt)
    else:
        # topo quebrado: lascas inclinadas
        for _ in range(3):
            o = Vector((r.uniform(-1.2, 1.2), r.uniform(-1.2, 1.2), 0))
            k.box(c + R @ o + Vector((0, 0, z0 + H - 0.4)), (r.uniform(1.6, 2.6), r.uniform(1.6, 2.6), r.uniform(0.8, 2.0)),
                  "Cantaria", rot=R @ Matrix.Rotation(r.uniform(-0.35, 0.35), 3, "X") @ Matrix.Rotation(r.uniform(-0.35, 0.35), 3, "Y"))
        # entulho no pé
        for _ in range(5):
            q = c + R @ Vector((r.uniform(-6, 6), r.uniform(-6, 6), 0))
            if q.length > R_PISO - 3:
                continue
            k.box(Vector((q.x, q.y, PISO)), (r.uniform(0.8, 1.8), r.uniform(0.8, 1.6), r.uniform(0.5, 1.1)), "Cantaria",
                  rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "X"))
    # musgo no pedestal e hera subindo no fuste
    for _ in range(3):
        k.blob(c + R @ Vector((r.uniform(-3, 3), r.uniform(-3, 3), 1.3)), r.uniform(0.8, 1.4), r.uniform(0.7, 1.2), 0.5,
               "Musgo", n=6)
    if r.random() < 0.6:
        hera(k, c + Vector((0, 0, z0)), R @ Rz(math.pi / 2 * r.randint(0, 3)), 2.5, min(H, 14.0), 1)


def caido(k, p, ang, length=16.0, rr=2.2):
    """Pilar caído (octogonal), deitado no chão, com musgo por cima."""
    p = Vector(p)
    R = Rz(ang) @ Matrix.Rotation(math.pi / 2, 3, "Y")
    k.cyl(p + Vector((0, 0, rr * 0.92)), rr, length, 8, "Cantaria", rot=R)
    d = Rz(ang) @ Vector((1, 0, 0))
    mid = p + d * (length / 2) + Vector((0, 0, rr * 1.8))
    for i in range(4):
        q = mid + d * ((i - 1.5) * length * 0.22)
        k.blob(q, k.rnd.uniform(1.3, 2.2), 1.6, 0.55, "Musgo", n=7)
    c = p + d * (length / 2) + Vector((0, 0, rr))
    col_box(c, (length, rr * 1.8, rr * 1.8), ang)


def estela(k, a_deg, rad, h, lean):
    a = math.radians(a_deg)
    R = Rz(a) @ Matrix.Rotation(lean, 3, "Y")
    c = Vector((math.cos(a) * rad, math.sin(a) * rad, PISO - 0.4))
    k.box(c, (1.8, 4.0, h), "Cantaria", rot=R)
    k.box(c + R @ Vector((0, 0, h)), (2.0, 4.2, 0.6), "Cantaria", rot=R)
    k.box(c + R @ Vector((-0.95, 0, 1.4)), (0.12, 2.6, h - 2.6), "Entalhe", rot=R)
    k.blob(c + Vector((0, 0, 0.4)), 2.4, 2.0, 0.6, "Musgo", n=7)
    col_box(c + Vector((0, 0, h / 2)), (2.2, 4.4, h), a)


def braseiro(k, a_deg):
    a = math.radians(a_deg)
    R = Rz(a)
    c = Vector((math.cos(a) * R_BRAS, math.sin(a) * R_BRAS, PISO))
    k.box(c, (3.6, 3.6, 0.6), "Cantaria", rot=R)
    k.box(c + Vector((0, 0, 0.6)), (2.8, 2.8, 2.8), "Cantaria", rot=R)
    k.box(c + Vector((0, 0, 1.6)), (2.95, 2.95, 0.5), "Pedra", rot=R)
    k.box(c + Vector((0, 0, 3.4)), (3.5, 3.5, 0.5), "Cantaria", rot=R)
    k.cyl(c + Vector((0, 0, 3.9)), 1.4, 1.2, 12, "Ferro", r2=2.1)
    k.cyl(c + Vector((0, 0, 5.05)), 2.15, 0.15, 12, "Ferro")
    k.blob(c + Vector((0, 0, 4.7)), 1.6, 1.6, 0.7, "Brasa", n=8)
    k.marker("Fogo", c + Vector((0, 0, 5.4)))
    col_box(c + Vector((0, 0, 2.6)), (3.6, 3.6, 5.2), a)


def altar(k):
    for (r, top) in ALTAR:
        z0 = PISO if r == ALTAR[0][0] else ALTAR[0][1]
        k.cyl((0, 0, z0), r, top - z0, 64, "Cantaria")
        COL.append(("cyl", Vector((0, 0, z0)), r, top - z0))
    # selo de runas (a imagem inteira cobre o disco)
    m = 64
    pts, uvs = [], []
    for i in range(m):
        a = 2 * math.pi * i / m
        x, y = math.cos(a) * R_SELO, math.sin(a) * R_SELO
        pts.append(Vector((x, y, ALTAR[-1][1] + 0.03)))
        uvs.append((0.5 + x / (2 * R_SELO), 0.5 + y / (2 * R_SELO)))
    k.face("Selo", pts, uvs)
    k.marker("Spawn", (0, 0, ALTAR[-1][1] + 0.5))


def entorno(k):
    """Pedras soltas e tufos em volta da plataforma."""
    r = k.rnd
    for _ in range(26):
        a = r.uniform(0, 2 * math.pi)
        if perto_escada(math.degrees(a), 16):
            continue
        d = r.uniform(67, 80)
        s = r.uniform(1.0, 3.2)
        k.box((math.cos(a) * d, math.sin(a) * d, -0.6), (s * r.uniform(0.8, 1.4), s, s * r.uniform(0.6, 0.9)), "Cantaria",
              rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "X"))
    for _ in range(36):
        a = r.uniform(0, 2 * math.pi)
        d = r.uniform(24, R_PISO - 3)
        k.blob((math.cos(a) * d, math.sin(a) * d, PISO), r.uniform(0.6, 1.3), r.uniform(0.6, 1.2), 0.35, "Musgo", n=6)
    for _ in range(30):
        a = r.uniform(0, 2 * math.pi)
        if perto_escada(math.degrees(a), 12):
            continue
        d = r.uniform(R_PISO + 0.5, 66.5)
        z = 2.4 if d < 62.5 else 1.2
        k.blob((math.cos(a) * d, math.sin(a) * d, z), r.uniform(0.7, 1.3), r.uniform(0.7, 1.2), 0.5, "Musgo", n=6)


def grava_colisao():
    """Lua com a colisão em coordenadas do Roblox (x, z, -y) relativas ao centro."""
    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, "..", "tools", "studio", "ruinas_spawn_colisao.lua")
    lin = ["-- gerado por blender/ruinas_spawn.py — não editar à mão.",
           "-- {tipo, x, y, z, a, b, c, yaw}: box = centro e tamanho (x, y, z do Roblox); cyl/ring = centro da base,",
           "-- raio e altura (ring = anel de degrau: o Studio faz um cilindro maciço do mesmo tamanho).",
           "return {"]
    for it in COL:
        if it[0] == "box":
            _, c, s, yaw = it
            lin.append("\t{ \"box\", %.3f, %.3f, %.3f, %.3f, %.3f, %.3f, %.5f }," % (c.x, c.z, -c.y, s[0], s[2], s[1], yaw))
        else:
            kind, c, rad, h = it
            lin.append("\t{ \"%s\", %.3f, %.3f, %.3f, %.3f, %.3f, 0, 0 }," % (kind, c.x, c.z, -c.y, rad, h))
    lin.append("}")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lin) + "\n")
    print("colisao:", len(COL), "->", path)


def build(k):
    COL.clear()
    plataforma(k)
    escadas(k)
    altar(k)
    for (a, t) in PILARES:
        pilar(k, a, t)
    caido(k, (math.cos(math.radians(186)) * 36, math.sin(math.radians(186)) * 36, PISO), math.radians(100), 14.0)
    caido(k, (math.cos(math.radians(272)) * 34, math.sin(math.radians(272)) * 34, PISO), math.radians(-10), 12.0)
    caido(k, (math.cos(math.radians(95)) * 73, math.sin(math.radians(95)) * 73, 0.0), math.radians(10), 14.0, 2.0)
    for e in ESTELAS:
        estela(k, *e)
    for a in BRASEIROS:
        braseiro(k, a)
    entorno(k)
    grava_colisao()
