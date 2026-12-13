"""build_map — mapa da Ilha Celeste visto de cima para o minimapa (assets/ui/Mapa.png, 1024×730).

  blender.exe --background blender/IlhaCeleste.blend --python blender/build_map.py

Câmera ortográfica sobre o terreno inteiro. Blender (x, y) → mundo do Roblox (X = x, Z = -y), então:
  u = (X - MIN_X) / SIZE_X   (esquerda → direita)
  v = (Z - MIN_Z) / SIZE_Z   (cima → baixo; o topo da imagem é o norte, Z mais negativo)
Os números saem no fim (MAPA: ...) e vão para ReplicatedStorage/Configs/UiConfig.luau (Map.Bounds).
Estilo de mapa ilustrado: sol baixo de noroeste (relevo), cores um pouco mais saturadas, contorno escuro.
"""
import os

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "Mapa.png")
W_PX = 1024

sc = bpy.context.scene
# limites do terreno
mn = Vector((1e9, 1e9, 1e9))
mx = Vector((-1e9, -1e9, -1e9))
for o in bpy.data.collections["Terreno"].objects:
    if o.type == "MESH":
        for v in o.bound_box:
            w = o.matrix_world @ Vector(v)
            mn = Vector(map(min, mn, w))
            mx = Vector(map(max, mx, w))
size = mx - mn
h_px = int(round(W_PX * size.y / size.x))

# só o que aparece de cima
for c in bpy.data.collections:
    if c.name == "Subsolo":
        c.hide_render = True
for o in sc.objects:
    if o.type in ("CAMERA", "LIGHT"):
        o.hide_render = True

# saturação + leve brilho nos materiais (mapa ilustrado)
for m in bpy.data.materials:
    if not m.use_nodes:
        continue
    for n in m.node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED":
            n.inputs["Roughness"].default_value = 0.9
            c = n.inputs["Base Color"]
            if not c.is_linked:
                r, g, b, a = c.default_value
                mean = (r + g + b) / 3
                c.default_value = tuple(min(1.0, (mean + (x - mean) * 1.35) * 1.08) for x in (r, g, b)) + (a,)

# terreno liso (sem listras de triângulos) e grama com manchas de pintura
for o in bpy.data.collections["Terreno"].objects:
    if o.type == "MESH":
        for poly in o.data.polygons:
            poly.use_smooth = True
# Grama e GramaClara se alternam por triângulo no terreno: no mapa viram uma cor só (senão sai listrado)
_g = bpy.data.materials["Grama"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
_gc = bpy.data.materials["GramaClara"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
_mix = tuple((a + b) / 2 for a, b in zip(_g, _gc))
_g[:] = _mix
_gc[:] = _mix
for name in ("Grama", "GramaClara", "GramaSeca", "Terra", "Areia"):
    m = bpy.data.materials.get(name)
    if not m:
        continue
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    base = tuple(bsdf.inputs["Base Color"].default_value)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 0.02
    nz.inputs["Detail"].default_value = 4
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = tuple(v * 0.78 for v in base[:3]) + (1,)
    ramp.color_ramp.elements[1].color = tuple(min(1, v * 1.18) for v in base[:3]) + (1,)
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    nt.links.new(nz.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])

cam_d = bpy.data.cameras.new("MapaCam")
cam_d.type = "ORTHO"
cam_d.ortho_scale = size.x
cam_d.clip_end = 5000
cam = bpy.data.objects.new("MapaCam", cam_d)
cam.location = ((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z + 1500)
sc.collection.objects.link(cam)
sc.camera = cam

sun_d = bpy.data.lights.new("MapaSol", "SUN")
sun_d.energy = 3.4
sun_d.angle = 0.05
sun = bpy.data.objects.new("MapaSol", sun_d)
sun.rotation_euler = (0.85, -0.55, 0.0)
sc.collection.objects.link(sun)
world = bpy.data.worlds.new("MapaCeu")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.55, 0.6, 0.7, 1)
bg.inputs["Strength"].default_value = 0.7
sc.world = world

sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 24
sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x = W_PX
sc.render.resolution_y = h_px
sc.render.resolution_percentage = 100
sc.render.use_freestyle = False
sc.render.line_thickness_mode = "ABSOLUTE"
sc.render.line_thickness = 0.8
vl = sc.view_layers[0]
vl.use_freestyle = False
fs = vl.freestyle_settings
for ls in fs.linesets:
    ls.select_by_visibility = True
    ls.select_silhouette = True
    ls.select_border = False
    ls.select_crease = False
    ls.linestyle.color = (0.12, 0.09, 0.06)
    ls.linestyle.alpha = 0.55
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("MAPA: MinX=%.1f MaxX=%.1f MinZ=%.1f MaxZ=%.1f px=%dx%d" % (mn.x, mx.x, -mx.y, -mn.y, W_PX, h_px), flush=True)
