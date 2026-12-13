"""ui_kit — peças de interface do Olhos de Aurora feitas no Blender (renderizadas em PNG com fundo
transparente e depois enviadas ao Roblox).

Tudo no plano XY do Blender, olhando de cima (+Z vem para a câmera). 1 unidade = 100 px.
Cada imagem: limpa a cena, monta as peças, `render(path, w_px, h_px)`.
Materiais procedurais: ferro escuro, bronze, ouro, madeira, couro, pergaminho (emissão = cor exata),
gema e brilho (halo) — sem texturas externas.
"""
import math
import os

import bmesh
import bpy
from mathutils import Vector

PX = 0.01  # 1 px em unidades
FONTS = r"C:\Windows\Fonts"
FONT_SERIF = os.path.join(FONTS, "georgiab.ttf")
FONT_RUNES = os.path.join(FONTS, "seguihis.ttf")


def rgb(r, g, b):
    """sRGB 0–255 → linear (o Blender trabalha em linear)."""
    def lin(c):
        c /= 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1.0)


# ---------------------------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------------------------
def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for b in list(coll):
            if b.users == 0:
                coll.remove(b)


def setup(samples=40):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    w = bpy.data.worlds.get("UIWorld") or bpy.data.worlds.new("UIWorld")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.32, 0.3, 0.28, 1)
    bg.inputs["Strength"].default_value = 0.55
    sc.world = w
    return sc


def lights(key=3.2, angle_deg=40, fill=0.6):
    """Luz principal de cima-esquerda (relevo lê bem) + luz fraca do outro lado."""
    def sun(name, rot, energy):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.angle = math.radians(8)
        o = bpy.data.objects.new(name, ld)
        o.rotation_euler = rot
        bpy.context.scene.collection.objects.link(o)
    a = math.radians(angle_deg)
    sun("Key", (a, -a * 0.75, 0), key)
    sun("Fill", (-a * 0.6, a * 0.6, 0), fill)


def render(path, w_px, h_px, center=(0.0, 0.0)):
    sc = bpy.context.scene
    cam_d = bpy.data.cameras.new("UICam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = max(w_px, h_px) * PX
    cam = bpy.data.objects.new("UICam", cam_d)
    cam.location = (center[0], center[1], 20)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.resolution_x = w_px
    sc.render.resolution_y = h_px
    sc.render.resolution_percentage = 100
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("UI:", os.path.basename(path), w_px, "x", h_px, flush=True)


# ---------------------------------------------------------------------------------------------
# Materiais
# ---------------------------------------------------------------------------------------------
def _mat(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    return m, nt, out


def _noise(nt, scale, detail=6.0, rough=0.55, coord="Object"):
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = scale
    nz.inputs["Detail"].default_value = detail
    nz.inputs["Roughness"].default_value = rough
    nt.links.new(tc.outputs[coord], nz.inputs["Vector"])
    return nz


def _mix_rgb(nt, fac, a, b):
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    if isinstance(fac, float):
        mx.inputs[0].default_value = fac
    else:
        nt.links.new(fac, mx.inputs[0])
    for idx, c in ((6, a), (7, b)):
        if isinstance(c, tuple):
            mx.inputs[idx].default_value = c
        else:
            nt.links.new(c, mx.inputs[idx])
    return mx.outputs[2]


def _ramp(nt, fac, stops):
    cr = nt.nodes.new("ShaderNodeValToRGB")
    els = cr.color_ramp.elements
    while len(els) > 1:
        els.remove(els[-1])
    els[0].position, els[0].color = stops[0]
    for pos, col in stops[1:]:
        e = els.new(pos)
        e.color = col
    nt.links.new(fac, cr.inputs["Fac"])
    return cr.outputs["Color"]


def metal(name, dark, light, rough=0.42, bump=0.35, scale=9.0, metallic=1.0):
    """Metal gasto: a cor varia entre `dark` e `light` (manchas), com relevo fino de martelado."""
    m, nt, out = _mat(name)
    bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nz = _noise(nt, scale)
    col = _ramp(nt, nz.outputs["Fac"], [(0.3, dark), (0.72, light)])
    nt.links.new(col, bs.inputs["Base Color"])
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = rough
    nz2 = _noise(nt, scale * 5, detail=4)
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = bump
    bp.inputs["Distance"].default_value = 0.02
    nt.links.new(nz2.outputs["Fac"], bp.inputs["Height"])
    nt.links.new(bp.outputs["Normal"], bs.inputs["Normal"])
    nt.links.new(bs.outputs[0], out.inputs["Surface"])
    return m


def iron(name="Ferro"):
    return metal(name, rgb(44, 42, 42), rgb(96, 90, 84), rough=0.55, bump=0.5, metallic=0.7)


def bronze(name="Bronze"):
    return metal(name, rgb(92, 58, 26), rgb(176, 120, 58), rough=0.36, bump=0.3)


def gold(name="Ouro"):
    return metal(name, rgb(150, 104, 40), rgb(236, 190, 100), rough=0.28, bump=0.2)


def wood(name="Madeira", dark=rgb(40, 24, 14), light=rgb(82, 52, 30), scale=1.2):
    m, nt, out = _mat(name)
    bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    wv = nt.nodes.new("ShaderNodeTexWave")
    wv.wave_type = "BANDS"
    wv.bands_direction = "Y"
    wv.inputs["Scale"].default_value = scale
    wv.inputs["Distortion"].default_value = 6.0
    wv.inputs["Detail"].default_value = 4.0
    nt.links.new(tc.outputs["Object"], wv.inputs["Vector"])
    col = _ramp(nt, wv.outputs["Fac"], [(0.0, dark), (1.0, light)])
    nt.links.new(col, bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = 0.72
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = 0.25
    nt.links.new(wv.outputs["Fac"], bp.inputs["Height"])
    nt.links.new(bp.outputs["Normal"], bs.inputs["Normal"])
    nt.links.new(bs.outputs[0], out.inputs["Surface"])
    return m


def leather(name="Couro", dark=rgb(26, 18, 14), light=rgb(56, 38, 26)):
    m, nt, out = _mat(name)
    bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    vo = nt.nodes.new("ShaderNodeTexVoronoi")
    vo.inputs["Scale"].default_value = 60.0
    nt.links.new(tc.outputs["Object"], vo.inputs["Vector"])
    nz = _noise(nt, 3.0)
    col = _ramp(nt, nz.outputs["Fac"], [(0.35, dark), (0.7, light)])
    nt.links.new(col, bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = 0.8
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = 0.2
    nt.links.new(vo.outputs["Distance"], bp.inputs["Height"])
    nt.links.new(bp.outputs["Normal"], bs.inputs["Normal"])
    nt.links.new(bs.outputs[0], out.inputs["Surface"])
    return m


def emit(name, color, strength=1.0, alpha=1.0):
    m, nt, out = _mat(name)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color
    em.inputs["Strength"].default_value = strength
    if alpha < 1.0:
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        mx = nt.nodes.new("ShaderNodeMixShader")
        mx.inputs[0].default_value = alpha
        nt.links.new(tr.outputs[0], mx.inputs[1])
        nt.links.new(em.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], out.inputs["Surface"])
    else:
        nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


def gem(name, color, strength=2.5):
    """Gema: brilho próprio no centro + reflexo vítreo."""
    m, nt, out = _mat(name)
    bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bs.inputs["Base Color"].default_value = color
    bs.inputs["Roughness"].default_value = 0.08
    bs.inputs["Emission Color"].default_value = color
    bs.inputs["Emission Strength"].default_value = strength
    bs.inputs["Coat Weight"].default_value = 1.0
    nt.links.new(bs.outputs[0], out.inputs["Surface"])
    return m


def parchment(name, w, h, edge=0.35, light=rgb(232, 214, 176), mid=rgb(206, 182, 138), burnt=rgb(92, 58, 30),
              ragged=0.06):
    """Pergaminho chapado (emissão = cor exata), mais escuro e queimado nas bordas, beirada irregular.
    `w`, `h` = tamanho do plano em unidades; `edge` = largura da borda escura."""
    m, nt, out = _mat(name)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sep.inputs[0])

    def dist(axis, half):
        ab = nt.nodes.new("ShaderNodeMath")
        ab.operation = "ABSOLUTE"
        nt.links.new(sep.outputs[axis], ab.inputs[0])
        sub = nt.nodes.new("ShaderNodeMath")
        sub.operation = "SUBTRACT"
        sub.inputs[0].default_value = half
        nt.links.new(ab.outputs[0], sub.inputs[1])
        return sub.outputs[0]
    mn = nt.nodes.new("ShaderNodeMath")
    mn.operation = "MINIMUM"
    nt.links.new(dist("X", w / 2), mn.inputs[0])
    nt.links.new(dist("Y", h / 2), mn.inputs[1])
    nz = _noise(nt, 2.2, detail=8, rough=0.6)
    wob = nt.nodes.new("ShaderNodeMath")
    wob.operation = "MULTIPLY_ADD"
    nt.links.new(nz.outputs["Fac"], wob.inputs[0])
    wob.inputs[1].default_value = edge * 0.9
    nt.links.new(mn.outputs[0], wob.inputs[2])  # d + noise*amp
    # cor: centro claro com manchas → meio → queimado na beirada
    fine = _noise(nt, 14.0, detail=10, rough=0.65)
    base = _ramp(nt, fine.outputs["Fac"], [(0.32, mid), (0.68, light)])
    edge_f = nt.nodes.new("ShaderNodeMapRange")
    edge_f.inputs["From Min"].default_value = edge * 0.45
    edge_f.inputs["From Max"].default_value = edge * 1.3
    edge_f.inputs["To Min"].default_value = 1.0
    edge_f.inputs["To Max"].default_value = 0.0
    nt.links.new(wob.outputs[0], edge_f.inputs["Value"])
    col = _mix_rgb(nt, edge_f.outputs["Result"], base, burnt)
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(col, em.inputs["Color"])
    # beirada rasgada: alfa 0 fora
    al = nt.nodes.new("ShaderNodeMapRange")
    al.inputs["From Min"].default_value = edge * 0.38
    al.inputs["From Max"].default_value = edge * 0.38 + ragged
    nt.links.new(wob.outputs[0], al.inputs["Value"])
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(al.outputs["Result"], mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs["Surface"])
    return m


def halo(name, color, strength=2.0, power=2.2):
    """Brilho redondo suave (para por atrás de ícones e gemas): use num plano quadrado `glow()`."""
    m, nt, out = _mat(name)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    gr = nt.nodes.new("ShaderNodeTexGradient")
    gr.gradient_type = "SPHERICAL"
    nt.links.new(tc.outputs["Object"], gr.inputs["Vector"])
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = power
    nt.links.new(gr.outputs["Fac"], pw.inputs[0])
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color
    em.inputs["Strength"].default_value = strength
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(pw.outputs[0], mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs["Surface"])
    m.blend_method = "BLEND" if hasattr(m, "blend_method") else None
    return m


# ---------------------------------------------------------------------------------------------
# Geometria (plano XY, profundidade em +Z)
# ---------------------------------------------------------------------------------------------
def _obj(name, bm, mat=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        o.data.materials.append(mat)
    return o


def bevel(o, width=0.03, segments=3, angle=35):
    md = o.modifiers.new("Bevel", "BEVEL")
    md.width = width
    md.segments = segments
    md.limit_method = "ANGLE"
    md.angle_limit = math.radians(angle)
    md.harden_normals = False
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def prism(name, pts, depth, z0=0.0, mat=None, bev=0.0, holes=()):
    """Polígono (lista de (x, y)) extrudado de z0 até z0+depth. `holes` = polígonos internos (furos)."""
    bm = bmesh.new()
    if len(holes) == 1 and len(holes[0]) == len(pts):
        # anel: liga ponto a ponto a borda de fora com a de dentro (o furo fica vazio de verdade)
        inner = list(reversed(holes[0]))
        vo = [bm.verts.new((x, y, z0)) for x, y in pts]
        vi = [bm.verts.new((x, y, z0)) for x, y in inner]
        n = len(vo)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((vo[i], vo[j], vi[j], vi[i]))
    else:
        loops = [pts] + list(holes)
        edges = []
        for loop in loops:
            vs = [bm.verts.new((x, y, z0)) for x, y in loop]
            for i in range(len(vs)):
                edges.append(bm.edges.new((vs[i], vs[(i + 1) % len(vs)])))
        bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=True, edges=edges)
    faces = list(bm.faces)
    ext = bmesh.ops.extrude_face_region(bm, geom=faces)
    verts = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, 0, depth), verts=verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _obj(name, bm, mat)
    if bev > 0:
        bevel(o, bev)
    return o


def rect_pts(cx, cy, w, h, chamfer=0.0):
    x0, x1, y0, y1 = cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 2
    if chamfer <= 0:
        return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    c = chamfer
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def circle_pts(cx, cy, r, n=64, a0=0.0):
    return [(cx + math.cos(a0 + 2 * math.pi * i / n) * r, cy + math.sin(a0 + 2 * math.pi * i / n) * r) for i in range(n)]


def frame(name, cx, cy, w, h, border, depth, mat, z0=0.0, chamfer=0.0, inner_chamfer=0.0, bev=0.03):
    """Moldura retangular (anel) com furo no meio."""
    # mesmo número de pontos dentro e fora (chanfro mínimo onde não tem) para ligar ponto a ponto
    outer = rect_pts(cx, cy, w, h, max(chamfer, 1e-4))
    inner = list(reversed(rect_pts(cx, cy, w - 2 * border, h - 2 * border, max(inner_chamfer, 1e-4))))
    return prism(name, outer, depth, z0, mat, bev, holes=[inner])


def ring(name, cx, cy, r_out, r_in, depth, mat, z0=0.0, n=128, bev=0.03):
    return prism(name, circle_pts(cx, cy, r_out, n), depth, z0, mat, bev, holes=[list(reversed(circle_pts(cx, cy, r_in, n)))])


def stud(name, x, y, r, mat, z0=0.0, height=None):
    """Rebite: meia esfera achatada."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=1.0)
    for v in bm.verts:
        v.co.x = x + v.co.x * r
        v.co.y = y + v.co.y * r
        v.co.z = z0 + max(v.co.z, 0) * (height or r * 0.7)
    o = _obj(name, bm, mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def plane(name, cx, cy, w, h, mat, z=0.0):
    bm = bmesh.new()
    vs = [bm.verts.new((cx + sx * w / 2, cy + sy * h / 2, z)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    bm.faces.new(vs)
    o = _obj(name, bm, mat)
    # coordenadas de objeto centradas (materiais usam Object coords): origem no centro
    o.data.transform(__import__("mathutils").Matrix.Translation((-cx, -cy, -z)))
    o.location = (cx, cy, z)
    return o


def glow(name, cx, cy, r, color, strength=2.0, z=-0.05, power=2.2):
    o = plane(name, cx, cy, 2, 2, halo(name + "M", color, strength, power), z)
    o.scale = (r, r, 1)
    return o


def text(name, s, size, x, y, mat, depth=0.02, z0=0.0, font=FONT_SERIF, align="CENTER", bev=0.004, spacing=1.0):
    cu = bpy.data.curves.new(name, "FONT")
    cu.body = s
    cu.font = bpy.data.fonts.load(font, check_existing=True)
    cu.size = size
    cu.extrude = depth / 2
    cu.bevel_depth = bev
    cu.align_x = align
    cu.align_y = "CENTER"
    cu.space_character = spacing
    o = bpy.data.objects.new(name, cu)
    o.location = (x, y, z0 + depth / 2)
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(mat)
    return o


def sweep2d(name, pts, width, depth, mat, z0=0.0, bev=0.01):
    """Faixa de largura `width` seguindo a polilinha `pts` (filigranas, volutas)."""
    left, right = [], []
    n = len(pts)
    for i, (x, y) in enumerate(pts):
        a = Vector(pts[max(i - 1, 0)])
        b = Vector(pts[min(i + 1, n - 1)])
        d = (b - a).normalized()
        nrm = Vector((-d.y, d.x))
        w = width(i / (n - 1)) if callable(width) else width
        left.append(tuple(Vector((x, y)) + nrm * w / 2))
        right.append(tuple(Vector((x, y)) - nrm * w / 2))
    return prism(name, left + list(reversed(right)), depth, z0, mat, bev)


def spiral(cx, cy, r0, r1, turns, a0=0.0, n=60, sign=1):
    out = []
    for i in range(n):
        t = i / (n - 1)
        a = a0 + sign * t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        out.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return out
