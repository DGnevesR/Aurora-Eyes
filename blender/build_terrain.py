"""
build_terrain — cria no Blender o terreno da ilha (topo + parede + parte de baixo), os rios
(água) e as cachoeiras, a partir de island_core. Rode com:
    exec(open(r"<pasta>/blender/build_terrain.py").read())
"""
import sys, os, math, importlib
import bpy, bmesh
import numpy as np
from mathutils import Vector

HERE = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes\blender"
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import island_core as core
importlib.reload(core)
import materials as M
importlib.reload(M)

TILE = 36  # células por lado de cada pedaço (≈2600 triângulos: bem abaixo do limite do Roblox)


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for coll in list(bpy.data.collections):
        bpy.data.collections.remove(coll)
    for mesh in list(bpy.data.meshes):
        bpy.data.meshes.remove(mesh)


def new_coll(name):
    c = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c


def add_object(bm, name, coll):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for mat in M.ALL:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    coll.objects.link(obj)
    return obj


def quad(bm, vs, mat, up=None):
    f = bm.faces.new(vs)
    f.material_index = mat
    if up is not None:
        # garante que a normal aponte para o lado `up`
        f.normal_update()
        if f.normal.dot(Vector(up)) < 0:
            f.normal_flip()
    return f


def build_corrected():
    """Versão correta: topo e subsolo+parede em bmeshes separados, cada um com seus vértices."""
    isl = core.Island()
    nx, ny = isl.nx, isl.ny
    H, inside, sd, X, Y = isl.H, isl.inside, isl.sd, isl.X, isl.Y
    use = inside[:-1, :-1] & inside[:-1, 1:] & inside[1:, :-1] & inside[1:, 1:]
    sdmax = float(sd.max())
    f = np.clip(sd / (sdmax * 0.92), 0, 1)
    nz = core.fbm(X, Y, 1 / 90.0, 4, core._N2)
    depth = 40.0 + 1250.0 * (f ** 0.85) + 300.0 * (nz - 0.5) * core.smooth(f * 3.0)
    Bz = np.minimum(H - 30.0, -depth)
    Bz = np.where(f < 0.02, H - 34.0 - 20.0 * nz, Bz)
    gx = np.gradient(H, core.CELL, axis=1)
    gy = np.gradient(H, core.CELL, axis=0)
    slope = np.hypot(gx, gy)

    def top_mat(i, j):
        h = (H[j, i] + H[j, i + 1] + H[j + 1, i] + H[j + 1, i + 1]) * 0.25
        s = (slope[j, i] + slope[j, i + 1] + slope[j + 1, i] + slope[j + 1, i + 1]) * 0.25
        rd = isl.river_d[j, i]
        road = isl.road_d[j, i]
        near = isl.river_d[j, i] < 90
        if (s > 0.85 and not near) or s > 1.4 or h > 330:
            return M.ROCK
        if (s > 0.55 and not near) or h > 220:
            return M.ROCK_DARK if (i + j) % 3 == 0 else M.ROCK
        if rd < 2 or isl.sand[j, i]:
            return M.SAND
        if road < 9:
            return M.PATH
        if rd < 26:
            return M.GRASS_LIGHT
        if h > 130:
            return M.GRASS_DRY
        return M.GRASS if ((i * 7 + j * 13) % 5) else M.GRASS_LIGHT

    coll_top = new_coll("Terreno")
    coll_under = new_coll("Subsolo")
    ntiles = 0
    tris = 0
    for tj in range(0, ny - 1, TILE):
        for ti in range(0, nx - 1, TILE):
            cells = [
                (i, j)
                for j in range(tj, min(tj + TILE, ny - 1))
                for i in range(ti, min(ti + TILE, nx - 1))
                if use[j, i]
            ]
            if not cells:
                continue
            top, under = bmesh.new(), bmesh.new()
            vt, vb, vw = {}, {}, {}

            def VT(i, j):
                if (i, j) not in vt:
                    vt[(i, j)] = top.verts.new((X[j, i], Y[j, i], H[j, i]))
                return vt[(i, j)]

            def VB(i, j):
                if (i, j) not in vb:
                    vb[(i, j)] = under.verts.new((X[j, i], Y[j, i], Bz[j, i]))
                return vb[(i, j)]

            def VW(i, j):  # topo da parede (no bmesh de baixo)
                if (i, j) not in vw:
                    vw[(i, j)] = under.verts.new((X[j, i], Y[j, i], H[j, i]))
                return vw[(i, j)]

            for (i, j) in cells:
                a, b, c, d = (i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)
                quad(top, [VT(*a), VT(*b), VT(*c), VT(*d)], top_mat(i, j), up=(0, 0, 1))
                quad(under, [VB(*a), VB(*b), VB(*c), VB(*d)], M.ROCK_DARK if (i + j) % 4 else M.ROCK, up=(0, 0, -1))
                for (di, dj, e0, e1, out) in (
                    (-1, 0, d, a, (-1, 0, 0)),
                    (1, 0, b, c, (1, 0, 0)),
                    (0, -1, a, b, (0, -1, 0)),
                    (0, 1, c, d, (0, 1, 0)),
                ):
                    ni, nj = i + di, j + dj
                    if 0 <= ni < nx - 1 and 0 <= nj < ny - 1 and use[nj, ni]:
                        continue
                    quad(under, [VW(*e0), VW(*e1), VB(*e1), VB(*e0)], M.CLIFF, up=out)
            tris += len(top.faces) * 2 + len(under.faces) * 2
            add_object(top, f"Terreno_{ti // TILE}_{tj // TILE}", coll_top)
            add_object(under, f"Subsolo_{ti // TILE}_{tj // TILE}", coll_under)
            ntiles += 1
    print("pedaços:", ntiles, "triângulos:", tris)
    return isl


def river_ribbons(isl):
    """Água: faixa que acompanha o nível do rio (desce em degraus). Trechos íngremes viram
    corredeira/queda (espuma). Lagos nas nascentes. Cachoeira na foz que sai da borda."""
    coll = new_coll("Agua")
    falls = []
    for r in isl.network:
        keep = [k for k in range(len(r.P)) if isl.sample(isl.sd, r.P[k, 0], r.P[k, 1]) > -10]
        if len(keep) < 2:
            continue
        bm = bmesh.new()
        rows = []
        for k in keep:
            x, y = r.P[k]
            nx_, ny_ = r.nrm[k]
            hw = r.width[k] * 0.5 + 5.0
            z = r.level[k]
            rows.append((bm.verts.new((x + nx_ * hw, y + ny_ * hw, z)), bm.verts.new((x - nx_ * hw, y - ny_ * hw, z))))
        for a in range(len(rows) - 1):
            k = keep[a]
            mat = M.FALLS if r.slope[k] > 0.35 else (M.FOAM if r.slope[k] > 0.12 else M.WATER)
            quad(bm, [rows[a][0], rows[a + 1][0], rows[a + 1][1], rows[a][1]], mat, up=(0, 0, 1))
        # lago da nascente
        if r.lake > 0:
            x0, y0 = r.P[0]
            ring = [bm.verts.new((x0 + math.cos(a) * (r.lake + 6), y0 + math.sin(a) * (r.lake + 6), r.level[0])) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)]
            f = bm.faces.new(ring)
            f.material_index = M.WATER
            f.normal_update()
            if f.normal.z < 0:
                f.normal_flip()
        add_object(bm, f"Rio_{r.name}", coll)
        if r.falls:
            k = keep[-1]
            falls.append((r.name, r.P[k, 0], r.P[k, 1], r.dir[k, 0], r.dir[k, 1], r.width[k], r.level[k]))
    for (name, x, y, dx, dy, w, z0) in falls:
        bm = bmesh.new()
        nx_, ny_ = -dy, dx
        hw = w * 0.5
        drop = 560.0
        steps = 8
        rows = []
        for s in range(steps + 1):
            t = s / steps
            out = 8.0 + 34.0 * (t ** 1.5)  # a água sai em arco
            z = z0 - drop * t
            cx, cy = x + dx * out, y + dy * out
            spread = 1.0 + 0.9 * t
            rows.append((bm.verts.new((cx + nx_ * hw * spread, cy + ny_ * hw * spread, z)), bm.verts.new((cx - nx_ * hw * spread, cy - ny_ * hw * spread, z))))
        for s in range(steps):
            quad(bm, [rows[s][0], rows[s + 1][0], rows[s + 1][1], rows[s][1]], M.FALLS, up=(dx, dy, 0))
        add_object(bm, f"Cachoeira_{name}", coll)
    return falls


if __name__ == "__main__" or True:
    clear_scene()
    M.make_all()
    ISL = build_corrected()
    FALLS = river_ribbons(ISL)
    print("ok terreno + água; cachoeiras:", [f[0] for f in FALLS])
