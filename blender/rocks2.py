"""rocks2 — as 12 pedras do print do usuário (formas de flora.ROCKS) com textura PINTADA À MÃO única por pedra:
pedra cinza-quente (topo claro e quente, base fria e escura, manchas de pincel, frestas escurecidas por AO,
quinas claras), musgo verde em cima, cristais azul/âmbar, raízes com casca e capim em cartões (FolhasB).

Cada pedra = 2 objetos: "<Nome>__Pedra" (textura assada assets/flora/tex/Pedra_<Nome>.png) e
"<Nome>__FolhasB_Grama" (cartões de capim).

  blender.exe --background --factory-startup --python blender/rocks2.py            → prévia assets/previews/Pedras2.png
  blender.exe --background --factory-startup --python blender/rocks2.py -- --fbx   → assets/flora/Pedras2.fbx
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)

import bmesh  # noqa: E402
import bpy  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
import materials as M  # noqa: E402

M.make_all()
import flora2  # noqa: E402
import rocks_shapes  # noqa: E402
from pbuild import PB  # noqa: E402

TEX = flora2.TEX


def lin(c):
    return tuple((v / 255) ** 2.2 for v in c) + (1,)


# ---------------------------------------------------------------------------------------------
# pinturas procedurais (assadas depois para uma imagem por pedra)
# ---------------------------------------------------------------------------------------------
class Nodes:
    def __init__(self, mat):
        self.nt = mat.node_tree
        for n in list(self.nt.nodes):
            self.nt.nodes.remove(n)
        self.geo = self.new("ShaderNodeNewGeometry")
        self.tc = self.new("ShaderNodeTexCoord")
        self.z = self.new("ShaderNodeSeparateXYZ")
        self.link(self.geo.outputs["Normal"], self.z.inputs[0])

    def new(self, t):
        return self.nt.nodes.new(t)

    def link(self, a, b):
        self.nt.links.new(a, b)

    def ramp(self, sock, stops):
        r = self.new("ShaderNodeValToRGB")
        els = r.color_ramp.elements
        for i, (pos, col) in enumerate(stops):
            e = els[i] if i < 2 else els.new(pos)
            e.position = pos
            e.color = lin(col) if len(col) == 3 else col
        self.link(sock, r.inputs[0])
        return r.outputs[0]

    def mix(self, a, b, fac, mode="MIX"):
        m = self.new("ShaderNodeMix")
        m.data_type = "RGBA"
        m.blend_type = mode
        if isinstance(fac, float):
            m.inputs[0].default_value = fac
        else:
            self.link(fac, m.inputs[0])
        self.link(a, m.inputs[6])
        self.link(b, m.inputs[7])
        return m.outputs[2]

    def noise(self, scale, detail=2.0, dist=0.0, w=None):
        n = self.new("ShaderNodeTexNoise")
        if w is not None:
            n.noise_dimensions = "4D"
            n.inputs["W"].default_value = w
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Distortion"].default_value = dist
        self.link(self.tc.outputs["Object"], n.inputs["Vector"])
        return n.outputs["Fac"]

    def math(self, op, a, b):
        m = self.new("ShaderNodeMath")
        m.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            else:
                self.link(v, m.inputs[i])
        return m.outputs[0]

    def out(self, col):
        e = self.new("ShaderNodeEmission")
        o = self.new("ShaderNodeOutputMaterial")
        self.link(col, e.inputs["Color"])
        self.link(e.outputs[0], o.inputs["Surface"])


def stone_paint(name, seed, pal, moss=0.6):
    """pal = (sombra fria, meio, luz quente, realce)"""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    N = Nodes(mat)
    # luz pintada: topo claro, base escura, quebrada por manchas largas de pincel
    blot = N.noise(0.32, 1.0, 1.5, w=seed)
    fine = N.noise(1.6, 3.0, 0.6, w=seed + 3)
    # pinceladas em blocos: células de Voronoi, cada uma com um tom
    vor = N.new("ShaderNodeTexVoronoi")
    vor.voronoi_dimensions = "4D"
    vor.inputs["W"].default_value = seed
    vor.inputs["Scale"].default_value = 0.55
    vor.inputs["Randomness"].default_value = 1.0
    N.link(N.tc.outputs["Object"], vor.inputs["Vector"])
    cell = N.new("ShaderNodeRGBToBW")
    N.link(vor.outputs["Color"], cell.inputs[0])
    light = N.math("MULTIPLY", N.z.outputs["Z"], 0.12)
    light = N.math("ADD", light, N.math("MULTIPLY", blot, 0.45))
    light = N.math("ADD", light, N.math("MULTIPLY", cell.outputs[0], 0.28))
    light = N.math("ADD", light, N.math("MULTIPLY", fine, 0.10))
    light = N.math("SUBTRACT", light, 0.02)
    banded = N.math("SNAP", light, 0.11)  # tons chapados, como tinta
    light = N.math("ADD", N.math("MULTIPLY", banded, 0.65), N.math("MULTIPLY", light, 0.35))
    col = N.ramp(light, [(0.08, pal[0]), (0.32, pal[1]), (0.6, pal[2]), (0.86, pal[3])])
    # rachaduras pintadas (linhas escuras finas que dividem os planos, só em parte da pedra)
    cv = N.new("ShaderNodeTexVoronoi")
    cv.feature = "DISTANCE_TO_EDGE"
    cv.voronoi_dimensions = "4D"
    cv.inputs["W"].default_value = seed + 21
    cv.inputs["Scale"].default_value = 0.17
    N.link(N.tc.outputs["Object"], cv.inputs["Vector"])
    crack = N.ramp(cv.outputs["Distance"], [(0.0, (255, 255, 255)), (0.025, (0, 0, 0))])
    cmask = N.ramp(N.noise(0.4, 1.0, 0.0, w=seed + 23), [(0.5, (0, 0, 0)), (0.56, (255, 255, 255))])
    col = N.mix(col, N.ramp(light, [(0, (38, 34, 36)), (1, (60, 54, 50))]), N.math("MULTIPLY", crack, cmask))
    # pinceladas finas alongadas
    st = N.new("ShaderNodeTexNoise")
    st.inputs["Scale"].default_value = 2.2
    st.inputs["Detail"].default_value = 4
    mp = N.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1.0, 1.0, 0.25)
    N.link(N.tc.outputs["Object"], mp.inputs["Vector"])
    N.link(mp.outputs[0], st.inputs["Vector"])
    strokes = N.ramp(st.outputs["Fac"], [(0.3, (196, 196, 196)), (0.7, (255, 255, 255))])
    col = N.mix(col, strokes, 0.5, "MULTIPLY")
    # manchas de cor (verde-oliva, ocre e lilás, como tinta)
    tint = N.ramp(N.noise(0.5, 1.0, 0.0, w=seed + 7), [(0.3, (112, 128, 96)), (0.5, (124, 116, 140)), (0.7, (158, 128, 96))])
    col = N.mix(col, tint, 0.24)
    # veios/estratos escuros finos
    wv = N.new("ShaderNodeTexWave")
    wv.bands_direction = "Z"
    wv.inputs["Scale"].default_value = 0.28
    wv.inputs["Distortion"].default_value = 5
    wv.inputs["Detail"].default_value = 2
    N.link(N.tc.outputs["Object"], wv.inputs["Vector"])
    lines = N.ramp(wv.outputs["Fac"], [(0.0, (70, 64, 78)), (0.06, (255, 255, 255))])
    col = N.mix(col, lines, 0.4, "MULTIPLY")
    # frestas escuras (AO) e quinas claras (pointiness)
    ao = N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 3.0
    ao.samples = 16
    aor = N.ramp(ao.outputs["AO"], [(0.3, (84, 80, 96)), (0.9, (255, 255, 255))])
    col = N.mix(col, aor, 1.0, "MULTIPLY")
    edge = N.ramp(N.geo.outputs["Pointiness"], [(0.57, (0, 0, 0)), (0.64, (255, 255, 255))])
    col = N.mix(col, N.ramp(N.z.outputs["Z"], [(0.0, pal[2]), (1.0, (240, 232, 210))]), N.math("MULTIPLY", edge, 0.6))
    # musgo no topo (borda irregular)
    if moss > 0:
        # manchas: só onde o ruído passa do limite E a face olha para cima
        nz = N.math("ADD", N.math("MULTIPLY", N.z.outputs["Z"], 0.5), N.noise(0.45, 2.0, 1.2, w=seed + 11))
        t = 1.12 - 0.3 * moss
        rim = N.ramp(nz, [(t - 0.04, (0, 0, 0)), (t - 0.015, (255, 255, 255))])  # sombra oliva escura na borda
        mmask = N.ramp(nz, [(t, (0, 0, 0)), (t + 0.04, (255, 255, 255))])
        col = N.mix(col, N.ramp(nz, [(0, (58, 62, 40)), (1, (58, 62, 40))]), N.math("MULTIPLY", rim, 0.55))
        mlight = N.math("ADD", N.math("MULTIPLY", N.noise(1.2, 3.0, 0.5, w=seed + 5), 0.7), N.math("MULTIPLY", nz, 0.3))
        mcol = N.ramp(N.math("SNAP", mlight, 0.09), [(0.3, (64, 78, 40)), (0.5, (98, 114, 52)), (0.68, (132, 146, 66)), (0.82, (166, 172, 92))])
        col = N.mix(col, mcol, mmask)
    N.out(col)
    return mat


def moss_paint(name, seed):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    N = Nodes(mat)
    f = N.math("ADD", N.math("MULTIPLY", N.z.outputs["Z"], 0.35), N.math("MULTIPLY", N.noise(1.4, 3.0, 0.8, w=seed), 0.75))
    col = N.ramp(f, [(0.15, (40, 78, 36)), (0.45, (88, 138, 50)), (0.7, (140, 186, 72)), (0.9, (196, 222, 112))])
    ao = N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 1.5
    col = N.mix(col, N.ramp(ao.outputs["AO"], [(0.3, (60, 70, 60)), (0.9, (255, 255, 255))]), 1.0, "MULTIPLY")
    N.out(col)
    return mat


def gradient_paint(name, seed, stops, stripes=0.0):
    """cristal / casca / cogumelo: rampa pelo Z do objeto + ruído"""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    N = Nodes(mat)
    f = N.math("ADD", N.math("MULTIPLY", N.z.outputs["Z"], 0.4), N.math("MULTIPLY", N.noise(0.9, 2.0, 0.4, w=seed), 0.6))
    if stripes:
        wv = N.new("ShaderNodeTexWave")
        wv.wave_type = "BANDS"
        wv.bands_direction = "Z"
        wv.inputs["Scale"].default_value = stripes
        wv.inputs["Distortion"].default_value = 6
        N.link(N.tc.outputs["Object"], wv.inputs["Vector"])
        f = N.math("ADD", f, N.math("MULTIPLY", wv.outputs["Fac"], 0.25))
    N.out(N.ramp(f, stops))
    return mat


def paints(seed, moss_amt):
    # tons tirados do print: cinza-pardo quente, sombra cinza-azulada, luz bege
    warm = ((100, 96, 90), (154, 145, 128), (194, 184, 162), (224, 214, 190))
    dark = ((62, 62, 72), (102, 98, 104), (140, 134, 132), (176, 168, 158))
    old = ((104, 100, 94), (158, 150, 134), (198, 188, 166), (228, 218, 196))
    rune = gradient_paint("Runa%d" % seed, seed, [(0.0, (34, 30, 30)), (1.0, (56, 50, 46))])
    crystal = gradient_paint("Cristal%d" % seed, seed, [(0.1, (40, 90, 200)), (0.5, (90, 170, 245)), (0.85, (200, 240, 255))])
    amber = gradient_paint("Ambar%d" % seed, seed, [(0.1, (190, 80, 20)), (0.5, (250, 160, 40)), (0.85, (255, 230, 140))])
    bark = gradient_paint("Raiz%d" % seed, seed, [(0.1, (54, 34, 24)), (0.45, (104, 68, 44)), (0.8, (156, 112, 72))], stripes=1.2)
    cap = gradient_paint("Chapeu%d" % seed, seed, [(0.2, (150, 50, 36)), (0.6, (210, 86, 52)), (0.9, (240, 150, 100))])
    stem = gradient_paint("Pe%d" % seed, seed, [(0.2, (196, 182, 156)), (0.8, (240, 230, 210))])
    moss = moss_paint("Musgo%d" % seed, seed)
    by_index = {
        M.ROCK: stone_paint("Rocha%d" % seed, seed, warm, moss=moss_amt),
        M.ROCK_DARK: stone_paint("RochaEsc%d" % seed, seed + 1, dark, moss=moss_amt),
        M.STONE_OLD: stone_paint("PedraVelha%d" % seed, seed + 3, old, moss=moss_amt),
        M.CLIFF: rune,
        M.MOSS: moss, M.GRASS: moss,
        M.CRYSTAL: crystal, M.CRYSTAL_AMBER: amber,
        M.BRANCH: bark, M.BARK: bark,
        M.WOOD: cap, M.WALL: stem,
    }
    return by_index


# ---------------------------------------------------------------------------------------------
def build_rock(name, x, y, coll, seed):
    rnd = random.Random(seed)
    shape, moss_amt = rocks_shapes.SHAPES[name]
    pb = PB()
    bm = pb.bm
    extras = shape(bm, rnd)
    # chanfro pequeno nas quinas da pedra (dá a quina clara pintada)
    stone = {M.ROCK, M.ROCK_DARK, M.STONE_OLD}
    edges = [e for e in bm.edges if len(e.link_faces) == 2 and all(f.material_index in stone for f in e.link_faces)
             and e.calc_face_angle(0) > math.radians(20)]
    res = bmesh.ops.bevel(bm, geom=edges, offset=0.14, segments=1, affect="EDGES", clamp_overlap=True)
    # as faces novas do chanfro nascem com o material 0 (Grama → virava musgo): herdam a pedra vizinha
    todo = [f for f in res["faces"] if f.is_valid]
    for _ in range(4):
        left = []
        for f in todo:
            nb = [g.material_index for e in f.edges for g in e.link_faces if g is not f and g not in todo]
            if nb:
                f.material_index = max(set(nb), key=nb.count)
            else:
                left.append(f)
        todo = left
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.translate(bm, verts=bm.verts[:], vec=(x, y, 0))
    obj = pb.finish(name + "__Pedra", coll)
    for p in obj.data.polygons:
        p.use_smooth = False
    # pinturas por material → assa numa imagem só
    paint = paints(seed, moss_amt)
    used = sorted({p.material_index for p in obj.data.polygons})
    for i in range(len(obj.data.materials)):
        obj.data.materials[i] = paint.get(i, paint[M.ROCK])
    bake(obj, "Pedra_" + name, used)
    out = [obj]
    for mesh, matname in extras:  # raízes (casca) e musgo pendurado (cartões)
        o = mesh.finish(name + "__" + matname, flora2.tex_material(matname, matname.startswith("Folhas")), coll,
                        matname.startswith("Folhas"))
        if o:
            o.location = (x, y, 0)
            out.append(o)
    return out


def bake(obj, img_name, used, res=1024):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    bpy.context.view_layer.objects.active = obj
    for o in bpy.context.view_layer.objects:
        o.select_set(o == obj)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.012)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=0.012, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    img = bpy.data.images.new(img_name, res, res, alpha=False)
    for i in used:
        nt = obj.data.materials[i].node_tree
        tx = nt.nodes.new("ShaderNodeTexImage")
        tx.image = img
        nt.nodes.active = tx
    bpy.ops.object.bake(type="EMIT", margin=3, margin_type="EXTEND")
    img.filepath_raw = os.path.join(TEX, img_name + ".png")
    img.file_format = "PNG"
    img.save()
    final = bpy.data.materials.new(img_name)
    final.use_nodes = True
    nt = final.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t2 = nt.nodes.new("ShaderNodeTexImage")
    t2.image = img
    nt.links.new(t2.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.95
    obj.data.materials.clear()
    obj.data.materials.append(final)


# ---------------------------------------------------------------------------------------------
if __name__ == "__main__":
    FBX = "--fbx" in sys.argv
    col = bpy.context.scene.collection
    names = list(rocks_shapes.SHAPES)
    GAP = 30
    pos = {}
    for i, nm in enumerate(names):
        # sempre afastadas: a oclusão ambiente da pintura enxerga as outras pedras da cena
        x = (i % 4 - 1.5) * GAP
        y = -(i // 4 - 1) * GAP
        pos[nm] = (x, y)
        build_rock(nm, x, y, col, 100 + i)
    if FBX:
        from mathutils import Matrix  # no FBX cada pedra volta para a origem (depois de assada)
        for o in list(bpy.context.view_layer.objects):
            x, y = pos[o.name.split("__")[0]]
            o.location = (o.location.x - x, o.location.y - y, o.location.z)
        out = os.path.join(ROOT, "assets", "flora", "Pedras2.fbx")
        for o in bpy.context.view_layer.objects:
            o.select_set(True)
        bpy.ops.export_scene.fbx(filepath=out, use_selection=True, path_mode="COPY", embed_textures=True,
                                 mesh_smooth_type="FACE", axis_forward="-Z", axis_up="Y")
        print("ROCKS2: fbx", out, flush=True)
    else:
        import flora2_scene
        flora2_scene.render(os.path.join(ROOT, "assets", "previews", "Pedras2.png"), cam=((0, -132, 98), 55, 45))
        print("ROCKS2: preview ok", flush=True)
