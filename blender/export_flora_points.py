"""
export_flora_points — onde nascem as árvores, arbustos, gramas e pedras da ilha. Usa as MESMAS regras de
build_props.vegetation (regiões, densidade, rios, estradas, inclinação) mas, em vez de montar malhas,
só anota (modelo, x, y, z, escala, giro). A vila nova (assets/Vila/layout_vila.json) fica livre.
    blender --background --factory-startup --python blender/export_flora_points.py
Saída: src/ServerScriptService/WorldGen/FloraPoints.luau (usado por FloraPlace.luau no Studio).
Coordenadas: Roblox (X, Y, Z) = Blender (x, z, -y).
"""
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import bpy  # noqa: E402,F401
import flora  # noqa: E402

TREES, ROCKS = [], []
# modelo antigo (flora.py) → modelo novo (flora2.py / flora_trees2.py)
MAP = {"Carvalho": "Carvalho", "Abeto": "Pinheiro", "Cerejeira": "Cerejeira", "Salgueiro": "Salgueiro",
       "Betula": "Outono", "PinheiroTorto": "Pinheiro", "CarvalhoAnciao": "Ancestral", "Morta": "Morta",
       "Cipreste": "Cipreste"}
OLD_ROCKS = {"Rochedo", "Degraus", "Runica", "Cristais", "Lajes", "Agulha", "Arco", "Calcamento", "Balanco",
             "Seixos", "Pilar", "Raizes"}
ROCK_MAP = {"Degraus": "Penhasco"}  # as 12 pedras novas: Agulha Arco Balanco Calcamento Cristais Lajes Penhasco Pilar Raizes Rochedo Runica Seixos


def mk_tree(kind):
    def f(pb, x, y, z, rnd, s):
        TREES.append((MAP[kind], x, y, z, s, rnd.uniform(0, 6.2832)))
    return f


def mk_rock(kind):
    def f(pb, x, y, z, rnd, s):
        ROCKS.append((ROCK_MAP.get(kind, kind), x, y, z, s, rnd.uniform(0, 6.2832)))
    return f


for k in list(flora.TREES):
    flora.TREES[k] = mk_tree(k)
for k in list(flora.ROCKS):
    flora.ROCKS[k] = mk_rock(k)

src = open(os.path.join(HERE, "build_props.py"), encoding="utf8").read()
g = {"__name__": "build_props", "PROPS_ONLY_FLORA": True}
exec(compile(src, os.path.join(HERE, "build_props.py"), "exec"), g)
ISL = g["ISL"]
zg = g["zg"]

# ---- vila nova: zonas e caminhos do layout do Studio (espaço Roblox) ----
with open(os.path.join(ROOT, "assets", "Vila", "layout_vila.json"), encoding="utf8") as fh:
    LAYOUT = json.load(fh)
ZONES = [(zz["x"], zz["z"], zz["yaw"], *zz["box"]) for zz in LAYOUT["zones"]]
PATHS = [(pp["w"] / 2, pp["pts"]) for pp in LAYOUT["paths"]]


def in_village(X, Z, margin):
    for (px, pz, a, x0, x1, z0, z1) in ZONES:
        dx, dz = X - px, Z - pz
        c, s = math.cos(a), math.sin(a)
        lx = dx * c - dz * s
        lz = dx * s + dz * c
        if x0 - margin < lx < x1 + margin and z0 - margin < lz < z1 + margin:
            return True
    for (r, pts) in PATHS:
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az
            L2 = dx * dx + dz * dz
            t = 0.0 if L2 < 1e-6 else max(0.0, min(1.0, ((X - ax) * dx + (Z - az) * dz) / L2))
            if math.hypot(X - (ax + dx * t), Z - (az + dz * t)) < r + margin:
                return True
    return False


def keep(row, margin):
    _, x, y, z, s, a = row
    return not in_village(x, -y, margin)  # Roblox Z = -y_blender


trees = [r for r in TREES if keep(r, 14.0)]
rocks = [r for r in ROCKS if keep(r, 8.0)]

# ---- sub-bosque: arbustos e tufos de grama ao redor das árvores ----
rnd = random.Random(2024)
plants = []


def ok_ground(x, y):
    if ISL.sample(ISL.sd, x, y) < 70 or ISL.sample(ISL.river_d, x, y) < 30 or ISL.sample(ISL.road_d, x, y) < 26:
        return False
    if ISL.slope(x, y) > 0.8 or zg(x, y) > 300 or zg(x, y) < 0:
        return False
    if any(math.hypot(x - px, y - py) < rad for (px, py, h0, rad) in ISL.pads):
        return False
    return not in_village(x, -y, 10.0)


for (kind, x, y, z, s, a) in trees:
    for _ in range(2 if rnd.random() < 0.55 else 0):
        r, t = rnd.uniform(5, 12), rnd.uniform(0, 6.2832)
        px, py = x + math.cos(t) * r, y + math.sin(t) * r
        if ok_ground(px, py):
            plants.append(("Arbusto", px, py, zg(px, py), rnd.uniform(0.8, 1.3), rnd.uniform(0, 6.2832)))
    for _ in range(rnd.randint(1, 3)):
        r, t = rnd.uniform(3, 14), rnd.uniform(0, 6.2832)
        px, py = x + math.cos(t) * r, y + math.sin(t) * r
        if ok_ground(px, py):
            plants.append(("Grama", px, py, zg(px, py), rnd.uniform(0.9, 1.5), rnd.uniform(0, 6.2832)))


def row(r):
    kind, x, y, z, s, a = r
    return '\t"%s,%.2f,%.2f,%.2f,%.2f,%.3f",' % (kind, x, z, -y, s, a)


out = ["--!strict",
       "-- GERADO por blender/export_flora_points.py — não editar à mão.",
       "-- Cada linha: modelo, X, Y, Z (Roblox), escala, giro (rad). Lido por WorldGen/FloraPlace.luau.",
       "return {", "\tTrees = {", *[row(r) for r in trees], "\t},", "\tRocks = {", *[row(r) for r in rocks], "\t},",
       "\tPlants = {", *[row(r) for r in plants], "\t},", "}", ""]
dst = os.path.join(ROOT, "src", "ServerScriptService", "WorldGen", "FloraPoints.luau")
with open(dst, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(out))
print("FLORA: árvores %d (de %d), pedras %d (de %d), plantas %d" % (len(trees), len(TREES), len(rocks), len(ROCKS), len(plants)), flush=True)
