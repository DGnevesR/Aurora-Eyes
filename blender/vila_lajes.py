"""vila_lajes — lajes de pedra soltas para os caminhos da vila (referência: pedras chatas e irregulares com terra e
grama entre elas). 16 lajes (7–11 lados, borda chanfrada, leve abaulado) + 4 pedrinhas, UM atlas pintado (numpy):
cinza/bege/azulado, manchas, rachaduras, musgo na borda, contorno escuro. Sem grama aqui: a terra e a grama ficam no terreno.
Rodar no Blender:  exec(open(r".../blender/vila_lajes.py", encoding="utf-8").read()); build()
Saída: assets/Vila/Lajes.fbx (+ Lajes.fbm), assets/Vila/tex/Lajes.png, assets/previews/Lajes.png
"""
import bpy, bmesh, math, os, random
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if "__file__" in globals() else r"C:\Users\Davi\Documents\Aurora-Eyes"
FBX = os.path.join(ROOT, "assets", "Vila", "Lajes2.fbx")
TEX = os.path.join(ROOT, "assets", "Vila", "tex", "Lajes2.png")
PREV = os.path.join(ROOT, "assets", "previews", "Lajes2.png")

COLS, ROWS, CELL = 4, 5, 256
W, H = COLS * CELL, ROWS * CELL
PPM = 130.0  # pixels do atlas por metro


def _ring(kind, rng):
    if kind == "laje":
        a, b, n = rng.uniform(0.55, 0.85), rng.uniform(0.38, 0.6), rng.randint(8, 11)
    else:
        a = rng.uniform(0.13, 0.2)
        b, n = a * rng.uniform(0.7, 1.0), rng.randint(6, 8)
    rot = rng.uniform(-0.35, 0.35)
    pts = []
    for i in range(n):
        ang = 2 * math.pi * (i + rng.uniform(-0.22, 0.22)) / n
        r = 1 + rng.uniform(-0.16, 0.1)
        x, y = a * r * math.cos(ang), b * r * math.sin(ang)
        pts.append((x * math.cos(rot) - y * math.sin(rot), x * math.sin(rot) + y * math.cos(rot)))
    return pts


def _mesh(name, ring, k, rng, kind):
    """Laje com relevo: lábio chanfrado + 4 anéis na face (abaulado e ruído) - segue sendo só visual (sem colisão)."""
    n = len(ring)
    t = rng.uniform(0.07, 0.10) if kind == "laje" else rng.uniform(0.05, 0.07)
    cx = sum(p[0] for p in ring) / n
    cy = sum(p[1] for p in ring) / n
    amp = 0.022 if kind == "laje" else 0.010
    bm = bmesh.new()
    bot = [bm.verts.new((x, y, 0.0)) for x, y in ring]
    side = [bm.verts.new((x, y, t * 0.78)) for x, y in ring]
    levels = [(0.93, 0.0), (0.78, 0.6), (0.55, 1.0), (0.30, 1.0)]
    rings = [side]
    for sc, dome in levels:
        r = []
        for x, y in ring:
            z = t + dome * (amp * 0.9) + rng.uniform(-amp, amp) * (0.4 if sc > 0.9 else 1.0)
            if sc == 0.93:
                z = t * 0.97 + rng.uniform(-amp, amp) * 0.4
            r.append(bm.verts.new((cx + (x - cx) * sc, cy + (y - cy) * sc, z)))
        rings.append(r)
    for a, b in zip([bot] + rings[:-1], rings):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[-1])
    bm.faces.new(list(reversed(bot)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    col, row = k % COLS, k // COLS
    pcx, pcy = col * CELL + CELL / 2, row * CELL + CELL / 2
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            x, y = lp.vert.co.x, lp.vert.co.y
            lp[uv].uv = ((pcx + x * PPM) / W, 1.0 - (pcy - y * PPM) / H)
    for f in bm.faces:
        f.smooth = False
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob

def _noise(rng_np, shape, scale):
    gh, gw = max(2, int(shape[0] / scale)), max(2, int(shape[1] / scale))
    g = rng_np.random((gh + 2, gw + 2))
    ys = np.linspace(0, gh, shape[0])
    xs = np.linspace(0, gw, shape[1])
    y0, x0 = np.floor(ys).astype(int), np.floor(xs).astype(int)
    fy, fx = (ys - y0)[:, None], (xs - x0)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = g[y0][:, x0]
    b = g[y0][:, x0 + 1]
    c = g[y0 + 1][:, x0]
    d = g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def _seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    l2 = dx * dx + dy * dy + 1e-9
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / l2, 0, 1)
    return np.hypot(px - (ax + t * dx), py - (ay + t * dy))


def _paint(img, ring, k, rng, rn, kind):
    col, row = k % COLS, k // COLS
    x0, y0 = col * CELL, row * CELL
    ys, xs = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
    cx = cy = CELL / 2
    poly = [(cx + x * PPM, cy - y * PPM) for x, y in ring]
    n = len(poly)
    inside = np.zeros((CELL, CELL), bool)
    dist = np.full((CELL, CELL), 1e9, np.float32)
    for i in range(n):
        ax, ay = poly[i]
        bx, by = poly[(i + 1) % n]
        dist = np.minimum(dist, _seg_dist(xs, ys, ax, ay, bx, by))
        cond = ((ay > ys) != (by > ys)) & (xs < (bx - ax) * (ys - ay) / (by - ay + 1e-9) + ax)
        inside ^= cond
    gray = np.array([rng.choice([(112, 114, 116), (100, 104, 110), (122, 119, 112)])], np.float32)[0]
    warm = np.array([(140, 128, 108), (128, 118, 100), (146, 134, 112)][rng.randrange(3)], np.float32)
    mix = _noise(rn, (CELL, CELL), 120)
    mix = (np.clip((mix - 0.3) * 2.0, 0, 1) * 0.65)[..., None]
    base = gray * (1 - mix) + warm * mix
    fine = (_noise(rn, (CELL, CELL), 3) - 0.5) * 0.20 + (_noise(rn, (CELL, CELL), 12) - 0.5) * 0.22 + (_noise(rn, (CELL, CELL), 40) - 0.5) * 0.30
    fine = fine - (_noise(rn, (CELL, CELL), 4) < 0.14) * 0.22  # pequenos furos/porosidade
    light = ((cy - ys) * 0.5 - (xs - cx) * 0.35) / CELL * 0.35  # claro em cima à esquerda
    val = (1 + fine + light)[..., None]
    c = base * val
    # rachaduras
    if kind == "laje" and rng.random() < 0.7:
        for _ in range(rng.randint(1, 2)):
            ang0 = rng.uniform(0, 6.28)
            px, py = cx + math.cos(ang0) * CELL * 0.33, cy + math.sin(ang0) * CELL * 0.22
            ang = ang0 + math.pi + rng.uniform(-0.6, 0.6)
            for _s in range(rng.randint(14, 26)):
                ang += rng.uniform(-0.55, 0.55)
                step = rng.uniform(3, 6)
                nx, ny = px + math.cos(ang) * step, py + math.sin(ang) * step
                d = _seg_dist(xs, ys, px, py, nx, ny)
                c = np.where((d < 1.9)[..., None], c * 0.62, c)
                px, py = nx, ny
    # musgo (na borda e em manchas)
    mo = _noise(rn, (CELL, CELL), 14)
    moss = np.clip((mo - 0.62) * 5, 0, 1) * (np.exp(-dist / 16.0) * 0.8 + 0.03)
    c = c * (1 - 0.55 * moss[..., None]) + np.array([96, 120, 52], np.float32) * (0.55 * moss[..., None])
    # borda: contorno escuro + lateral/chanfro mais escuro
    lip = 9.0 if kind == "laje" else 5.0
    c = np.where((dist < lip)[..., None], c * 0.74, c)
    c = np.where((dist < 3.2)[..., None], c * 0.45, c)
    c = np.where(inside[..., None], c, np.array([58, 54, 48], np.float32))
    c = np.clip(c, 0, 255)
    img[y0:y0 + CELL, x0:x0 + CELL, :3] = c
    img[y0:y0 + CELL, x0:x0 + CELL, 3] = 255


def build():
    rng = random.Random(11)
    rn = np.random.default_rng(11)
    for ob in list(bpy.data.objects):
        if ob.name.startswith(("Laje", "Pedrinha")):
            bpy.data.objects.remove(ob, do_unlink=True)
    img = np.zeros((H, W, 4), np.float32)
    img[..., 3] = 255
    kinds = ["laje"] * 16 + ["pedrinha"] * 4
    obs = []
    for k, kind in enumerate(kinds):
        ring = _ring(kind, rng)
        nome = ("Laje%02d" % (k + 1)) if kind == "laje" else ("Pedrinha%02d" % (k - 15))
        ob = _mesh(nome, ring, k, rng, kind)
        _paint(img, ring, k, rng, rn, kind)
        obs.append(ob)
    os.makedirs(os.path.dirname(TEX), exist_ok=True)
    im = bpy.data.images.get("Lajes2") or bpy.data.images.new("Lajes2", W, H)
    im.scale(W, H)
    flat = (img[::-1] / 255.0).astype(np.float32).ravel()
    im.pixels.foreach_set(flat)
    im.filepath_raw = TEX
    im.file_format = "PNG"
    im.save()
    mat = bpy.data.materials.get("Lajes2") or bpy.data.materials.new("Lajes2")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = im
    tex.interpolation = "Linear"
    bsdf.inputs["Roughness"].default_value = 0.95
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    for i, ob in enumerate(obs):
        ob.data.materials.clear()
        ob.data.materials.append(mat)
        ob.location = ((i % 5) * 2.0, (i // 5) * 1.6, 0)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    locs = [ob.location.copy() for ob in obs]
    for ob in obs:
        ob.location = (0, 0, 0)  # cada laje na origem: o MeshPart fica no centro
    bpy.ops.export_scene.fbx(filepath=FBX, use_selection=True, object_types={"MESH"},
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL",
                             path_mode="COPY", embed_textures=False, mesh_smooth_type="FACE",
                             axis_forward="-Z", axis_up="Y")
    for ob, l in zip(obs, locs):
        ob.location = l
    return len(obs)
