"""
export_collision — gera a colisão exata da Ilha Celeste para o Roblox (as malhas importadas ficam só
visuais). Roda em segundo plano, sem abrir a interface:
    blender --background blender/IlhaCeleste.blend --python blender/export_collision.py

Saídas (src/ServerScriptService/WorldGen/, aplicadas por IslandCollision.build() no Studio):
  IslandHeights.luau    altura do topo do terreno em cada vértice da grade de 12 studs + material
  IslandColliders.luau  uma forma simples (caixa, cunha ou cilindro) por objeto: tronco, pedra,
                        parede, telhado, pilar, tábua de ponte, poste...

Coordenadas: Blender (x, y, z) → Roblox (x, z, -y). 1 unidade = 1 stud.
"""
import math
import os
from collections import Counter

import bmesh
import bpy
import numpy as np
from mathutils import Vector

ROOT = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes"
OUT = os.path.join(ROOT, "src", "ServerScriptService", "WorldGen")
CELL = 12.0

# Materiais que nunca colidem (folhas, juncos, água, janelas acesas)
SKIP_MATS = {"Folha", "FolhaDourada", "Folhagem", "Junco", "Agua", "Cachoeira", "Espuma", "Luz",
             "Musgo", "FolhaEscura", "FlorRosa", "FolhaSalgueiro", "FolhaOuro", "Cristal", "CristalAmbar", "Galho"}
ROCK_MATS = {"Rocha", "RochaEscura"}
# Objetos (prefixo) que viram colisão por peça. O resto (água, juncos, raízes, copa, subsolo) fica sem.
PROP_PREFIXES = ("Arvores", "Pedras", "PedrasDoRio", "Lanternas", "PostoGuilda", "Torre_Biblioteca",
                 "VilaLeste", "Ponte_", "ConstrucaoDestruida", "RuinasAncestrais", "Yggdrasil_Tronco")
MIN_SIZE = 2.0  # peças menores que isso (no maior eixo) não ganham colisão
# Material do topo → letra (IslandCollision.luau converte em material de Terrain)
TOP_CODES = {"Grama": "g", "GramaClara": "l", "GramaSeca": "d", "Rocha": "r", "RochaEscura": "b",
             "Penhasco": "c", "Terra": "t", "Areia": "s", "Pedra": "p", "PedraVelha": "o"}


def rb(v):
    """vetor do Blender → Roblox"""
    return (v[0], v[2], -v[1])


def fmt(x):
    s = f"{x:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


# ---------------------------------------------------------------------------
# Terreno: altura de cada vértice da grade
# ---------------------------------------------------------------------------
def export_heights():
    coll = bpy.data.collections["Terreno"]
    pts = {}
    mats = {}
    xs, ys = [], []
    for obj in coll.objects:
        if obj.type != "MESH":
            continue
        mw = obj.matrix_world
        me = obj.data
        for poly in me.polygons:
            n = (mw.to_3x3() @ poly.normal)
            if n.z <= 0.05:
                continue
            vs = [mw @ me.vertices[k].co for k in poly.vertices]
            for v in vs:
                xs.append(v.x)
                ys.append(v.y)
            name = me.materials[poly.material_index].name if poly.material_index < len(me.materials) else ""
            c = sum(vs, Vector()) / len(vs)
            mats[(c.x, c.y)] = TOP_CODES.get(name.split(".")[0], "g")
            for v in vs:
                key = (round(v.x, 3), round(v.y, 3))
                pts[key] = max(pts.get(key, -1e9), v.z)
    x0 = min(xs)
    y0 = min(ys)
    nx = int(round((max(xs) - x0) / CELL)) + 1
    ny = int(round((max(ys) - y0) / CELL)) + 1
    H = np.full((ny, nx), np.nan)
    off = 0
    for (x, y), z in pts.items():
        i = (x - x0) / CELL
        j = (y - y0) / CELL
        if abs(i - round(i)) > 0.01 or abs(j - round(j)) > 0.01:
            off += 1
            continue
        H[int(round(j)), int(round(i))] = z
    M = [["." for _ in range(nx - 1)] for _ in range(ny - 1)]
    for (cx, cy), code in mats.items():
        i = int(math.floor((cx - x0) / CELL))
        j = int(math.floor((cy - y0) / CELL))
        if 0 <= i < nx - 1 and 0 <= j < ny - 1:
            M[j][i] = code
    rows = []
    for j in range(ny):
        vals = ["" if np.isnan(H[j, i]) else str(int(round(H[j, i] * 20))) for i in range(nx)]
        rows.append('\t"' + ",".join(vals) + '",')
    mrows = ['\t"' + "".join(r) + '",' for r in M]
    lines = [
        "--!strict",
        "-- GERADO por blender/export_collision.py — não editar à mão.",
        "-- Altura do topo do terreno da Ilha Celeste nos vértices da grade (Blender), em 1/20 de stud.",
        "-- Linha j = Blender y0 + j*Cell (Roblox Z = -y); coluna i = x0 + i*Cell (Roblox X). Vazio = fora.",
        "-- Mats: uma letra por célula (j, i) com o material do topo (ver IslandCollision).",
        "return {",
        f"\tX0 = {fmt(x0)},",
        f"\tY0 = {fmt(y0)},",
        f"\tCell = {fmt(CELL)},",
        f"\tNX = {nx},",
        f"\tNY = {ny},",
        "\tRows = {",
        *rows,
        "\t},",
        "\tMats = {",
        *mrows,
        "\t},",
        "}",
        "",
    ]
    with open(os.path.join(OUT, "IslandHeights.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    zs = H[~np.isnan(H)]
    print(f"ALTURAS grade {nx}x{ny}, pontos {len(zs)}, fora da grade {off}, z {zs.min():.1f}..{zs.max():.1f}")
    print(f"TERRENO caixa Roblox: X {x0:.1f}..{x0 + (nx - 1) * CELL:.1f}  Z {-(y0 + (ny - 1) * CELL):.1f}..{-y0:.1f}")


# ---------------------------------------------------------------------------
# Objetos: uma forma simples por peça (componente conectado)
# ---------------------------------------------------------------------------
def components(bm):
    seen = set()
    out = []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack = [v]
        seen.add(v.index)
        group = []
        while stack:
            a = stack.pop()
            group.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        faces = {f for a in group for f in a.link_faces}
        out.append((group, list(faces)))
    return out


def orthonormal(x, y):
    x = x.normalized()
    y = (y - x * x.dot(y)).normalized()
    return x, y


def box_from_axes(pts, ax, ay, az):
    P = np.array([[p.x, p.y, p.z] for p in pts])
    A = np.array([ax, ay, az])
    loc = P @ A.T
    lo, hi = loc.min(0), loc.max(0)
    c = ((lo + hi) / 2) @ A
    return Vector(c), Vector(hi - lo)


def pca_axes(pts):
    P = np.array([[p.x, p.y, p.z] for p in pts])
    C = np.cov((P - P.mean(0)).T)
    w, V = np.linalg.eigh(C)
    ax = Vector(V[:, 2])
    ay = Vector(V[:, 1])
    ax, ay = orthonormal(ax, ay)
    return ax, ay, ax.cross(ay)


def yaw_axes(pts):
    best = None
    for k in range(0, 90, 2):
        a = math.radians(k)
        ax = Vector((math.cos(a), math.sin(a), 0))
        ay = Vector((-math.sin(a), math.cos(a), 0))
        _, s = box_from_axes(pts, ax, ay, Vector((0, 0, 1)))
        area = s.x * s.y
        if best is None or area < best[0]:
            best = (area, ax, ay)
    return best[1], best[2], Vector((0, 0, 1))


def emit(shape, c, ax, ay, size, kind="s"):
    """ax, ay: eixos X e Y da peça (Blender). size: tamanho nesses eixos (X, Y, Z)."""
    p, x, y = rb(c), rb(ax), rb(ay)
    vals = [p[0], p[1], p[2], x[0], x[1], x[2], y[0], y[1], y[2], size[0], size[1], size[2]]
    return shape + "," + ",".join(fmt(v) for v in vals) + "," + kind


def collider_for(verts, faces, mat):
    pts = [v.co for v in verts]
    n = len(pts)
    quads = [f for f in faces if len(f.verts) == 4]
    ngons = [f for f in faces if len(f.verts) >= 5]
    tris = [f for f in faces if len(f.verts) == 3]
    out = []
    # caixa (box): 8 vértices, 6 quadriláteros → eixos exatos pelas arestas
    if n == 8 and len(quads) == 6:
        v0 = verts[0]
        es = [e.other_vert(v0).co - v0.co for e in v0.link_edges]
        if len(es) == 3:
            es.sort(key=lambda e: -abs(e.z))
            az = es[0].normalized()
            ax, ay = orthonormal(es[1], es[2])
            az = ax.cross(ay)
            c, s = box_from_axes(pts, ax, ay, az)
            # Roblox: X = ax, Y = az (o mais vertical), Z = ax × az
            out.append(emit("B", c, ax, az, (s.x, s.z, s.y)))
            return out
    # telhado de duas águas (gable): 6 vértices, 2 triângulos → 2 cunhas
    if n == 6 and len(tris) == 2 and len(quads) == 3:
        top = sorted(verts, key=lambda v: -v.co.z)[:2]
        base = [v for v in verts if v not in top]
        r0, r1 = top[0].co, top[1].co
        ridge = (r1 - r0)
        L = ridge.length
        ax = ridge.normalized()
        bc = sum((v.co for v in base), Vector()) / 4
        up = Vector((0, 0, 1))
        h = ((r0 + r1) / 2 - bc).z
        side = [v.co - bc for v in base]
        across = (up.cross(ax)).normalized()
        d = max(abs(s.dot(across)) for s in side) * 2
        for sgn in (1, -1):
            o = across * sgn  # para fora (lado da descida)
            # cunha do Roblox: frente (-Z) = descida; X = up × (-o) para X × Y = Z
            wx = up.cross(-o).normalized()
            c = bc + o * (d / 4) + up * (h / 2)
            out.append(emit("W", c, wx, up, (L, h, d / 2)))
        return out
    # cilindro com tampas (torre, poço, galhos da Yggdrasil)
    if len(ngons) >= 1 and mat not in ROCK_MATS:
        caps = sorted(ngons, key=lambda f: -len(f.verts))[:2]
        cents = [sum((v.co for v in f.verts), Vector()) / len(f.verts) for f in caps]
        radii = [sum((v.co - cc).length for v in f.verts) / len(f.verts) for f, cc in zip(caps, cents)]
        if len(caps) == 2:
            a, b = cents
            r = (radii[0] + radii[1]) / 2
        else:
            a = cents[0]
            far = max(pts, key=lambda p: (p - a).length)
            b = far
            r = radii[0] * 0.5
        axis = b - a
        L = axis.length
        if L > 0.5:
            ax = axis.normalized()
            helper = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))
            ay = (helper - ax * ax.dot(helper)).normalized()
            out.append(emit("C", (a + b) / 2, ax, ay, (L, 2 * r, 2 * r)))
            return out
    # pedra: caixa só com giro em Y, um pouco menor (pedra é arredondada)
    if mat in ROCK_MATS:
        ax, ay, az = yaw_axes(pts)
        c, s = box_from_axes(pts, ax, ay, az)
        lo = min(p.z for p in pts)
        hgt = s.z * 0.85
        c = Vector((c.x, c.y, lo + hgt / 2))
        out.append(emit("B", c, ax, az, (s.x * 0.8, hgt, s.y * 0.8)))
        return out
    # resto (troncos sem tampa, peças tortas): caixa orientada (PCA)
    ax, ay, az = pca_axes(pts)
    c, s = box_from_axes(pts, ax, ay, az)
    out.append(emit("B", c, ax, ay, (s.x, s.y, s.z)))
    return out


def export_colliders():
    lines = []
    stats = Counter()
    for obj in bpy.data.objects:
        if obj.type != "MESH" or not obj.name.startswith(PROP_PREFIXES):
            continue
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.transform(obj.matrix_world)
        bm.verts.ensure_lookup_table()
        bm.verts.index_update()
        mats = obj.data.materials
        for verts, faces in components(bm):
            if not faces:
                continue
            cnt = Counter(f.material_index for f in faces)
            mi = cnt.most_common(1)[0][0]
            mat = mats[mi].name.split(".")[0] if mi < len(mats) and mats[mi] else ""
            if mat in SKIP_MATS:
                stats["sem colisão (" + mat + ")"] += 1
                continue
            P = [v.co for v in verts]
            ext = max(max(p[k] for p in P) - min(p[k] for p in P) for k in range(3))
            if ext < MIN_SIZE:
                stats["pequena"] += 1
                continue
            kind = "t" if obj.name.startswith("Arvores") else "r" if obj.name.startswith("Pedras") else "s"
            for line in collider_for(verts, faces, mat):
                line = line[:-1] + kind
                lines.append('\t"' + line + '",')
                stats[line[0]] += 1
        bm.free()
    out = [
        "--!strict",
        "-- GERADO por blender/export_collision.py — não editar à mão.",
        "-- Colisão invisível da Ilha Celeste, uma forma por peça. Cada linha:",
        "-- forma (B caixa, W cunha, C cilindro), posição XYZ, eixo X, eixo Y, tamanho XYZ (Roblox),",
        "-- tipo (t tronco, r pedra, s construção/ponte/poste).",
        "return {",
        *lines,
        "}",
        "",
    ]
    with open(os.path.join(OUT, "IslandColliders.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))
    print("COLISORES", len(lines), dict(stats))


export_heights()
export_colliders()
