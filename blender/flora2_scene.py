"""flora2_scene — chão, céu, sol e câmera para as prévias da flora nova (EEVEE, alfa recortado nos cartões)."""
import math

import bpy


def render(path, cam=((0, -150, 62), 72, 42), res=(1600, 1000), ortho=0.0):
    """cam = (posição, inclinação em graus, lente); ortho > 0 usa câmera ortográfica com essa largura"""
    col = bpy.context.scene.collection
    bpy.ops.mesh.primitive_plane_add(size=800)
    g = bpy.context.active_object
    gm = bpy.data.materials.new("Chao")
    gm.use_nodes = True
    next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.5, 0.52, 0.54, 1)
    g.data.materials.append(gm)
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = cam[2]
    if ortho:
        cam_d.type = "ORTHO"
        cam_d.ortho_scale = ortho
    cam_d.clip_end = 3000
    c = bpy.data.objects.new("Cam", cam_d)
    col.objects.link(c)
    c.location = cam[0]
    c.rotation_euler = (math.radians(cam[1]), 0, 0)
    bpy.context.scene.camera = c
    sun_d = bpy.data.lights.new("Sol", "SUN")
    sun_d.energy = 2.8
    sun_d.angle = 0.05
    sun = bpy.data.objects.new("Sol", sun_d)
    sun.rotation_euler = (math.radians(45), math.radians(-15), math.radians(-30))
    col.objects.link(sun)
    world = bpy.data.worlds.new("Ceu")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.35, 0.6, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.7
    sc = bpy.context.scene
    sc.world = world
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    for m in bpy.data.materials:
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "DITHERED"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
