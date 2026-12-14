"""yggdrasil_tex — texturas da Yggdrasil nova (mesmo pincel de flora_tex.py, paleta da referência do usuário):
  FolhasYgg.png (1024², 2×2): YggVerde (verde-azulado), YggOuro (dourado), YggMisto (verde → ouro), YggMusgo
  CascaYgg.png (512×1024): casca marrom quente com sulcos
  blender.exe --background --factory-startup --python blender/yggdrasil_tex.py
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "flora_tex.py"), encoding="utf8").read()
# só as funções de pintura (o resto do flora_tex refaz as texturas da flora)
src = src.split("bpy.ops.wm.read_factory_settings(use_empty=True)")[0]
g = {"__name__": "flora_tex_lib", "__file__": os.path.join(HERE, "flora_tex.py")}
exec(compile(src, "flora_tex.py", "exec"), g)
np, C, CELL, broadleaf, bark, save, rng, line, disc, mix = (g[k] for k in ("np", "C", "CELL", "broadleaf", "bark", "save", "rng", "line", "disc", "mix"))
import bpy  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)


def moss_gold():
    """musgo pendurado verde-amarelado (como na referência)"""
    d = np.zeros((CELL, CELL, 4), dtype=np.float32)
    pal = (C(70, 92, 40), C(116, 140, 54), C(170, 186, 80), C(220, 226, 140))
    for s in range(26):
        x = CELL * rng.uniform(0.08, 0.92)
        L = CELL * rng.uniform(0.35, 0.95)
        depth = rng.uniform(0, 1)
        y, px = 0, x
        while y < L:
            ny = y + rng.uniform(10, 18)
            nx = px + rng.uniform(-5, 5)
            t = y / L
            c0 = mix(mix(pal[0], pal[1], depth), mix(pal[2], pal[3], depth), t * 0.6)
            line(d, (px, y), (nx, ny), 3.6 * (1 - t * 0.6), 3.0 * (1 - t * 0.6), c0, c0 * 1.05)
            if rng.uniform() < 0.55:
                disc(d, nx + rng.uniform(-4, 4), ny, rng.uniform(3, 7) * (1 - t * 0.5), mix(c0, pal[3], 0.4))
            px, y = nx, ny
    return d


cards = [
    broadleaf((C(10, 44, 52), C(24, 90, 84), C(52, 134, 100), C(116, 188, 132)), n=190, L=(46, 70), Wd=(20, 28), serr=0.2, teeth=6),
    broadleaf((C(110, 96, 22), C(186, 150, 34), C(232, 196, 58), C(255, 236, 130)), n=190, L=(46, 70), Wd=(20, 28), serr=0.2, teeth=6),
    broadleaf((C(24, 76, 60), C(84, 132, 56), C(200, 178, 56), C(246, 226, 118)), n=190, L=(46, 70), Wd=(20, 28), serr=0.2, teeth=6),
    moss_gold(),
]
big = np.zeros((CELL * 2, CELL * 2, 4), dtype=np.float32)
for i, c in enumerate(cards):
    col, row = i % 2, i // 2
    big[row * CELL:(row + 1) * CELL, col * CELL:(col + 1) * CELL] = c
rgb, a = big[..., :3], big[..., 3:4]
rgb[:] = np.where(a > 0.02, rgb, np.array([0.16, 0.34, 0.26], np.float32))
save("FolhasYgg", big)
b = bark(C(44, 26, 20), C(112, 68, 42), C(172, 118, 74), cracks=8, crack_w=0.12, stripes=40)
save("CascaYgg", np.concatenate([b, np.ones(b.shape[:2] + (1,), np.float32)], axis=2))
print("YGG_TEX: ok", flush=True)
