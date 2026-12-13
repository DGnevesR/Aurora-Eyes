"""flora_preview — renderiza as pedras (4×3) e as árvores (3×3) de flora.py em folhas parecidas com as
referências (fundo claro, vista 3/4) → assets/previews/Flora_Pedras.png e Flora_Arvores.png.

  blender.exe --background --factory-startup --python blender/flora_preview.py
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)

import bpy  # noqa: E402

bpy.ops.wm.read_factory_settings(use_empty=True)
import materials as M  # noqa: E402

M.make_all()
import flora  # noqa: E402
from pbuild import PB  # noqa: E402


def scene(kind, items, cols, gap, scale, out, res):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    col = bpy.context.scene.collection
    rows = math.ceil(len(items) / cols)
    for i, (name, fn) in enumerate(items):
        cx = (i % cols - (cols - 1) / 2) * gap
        cy = -((i // cols) - (rows - 1) / 2) * gap
        pb = PB()
        fn(pb, cx, cy, 0.0, random.Random(7 + i), scale)
        # chão (mancha de grama e terra embaixo de cada peça, como nas referências)
        pb.cyl((cx, cy, -0.6), gap * 0.3, gap * 0.3, 0.5, 14, M.GRASS)
        pb.cyl((cx, cy, -0.55), gap * 0.22, gap * 0.22, 0.5, 12, M.PATH)
        pb.finish(name, col)
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = gap * cols * 1.02
    cam = bpy.data.objects.new("Cam", cam_d)
    col.objects.link(cam)
    ang = math.radians(32)
    d = 2000
    cam.location = (0, -d * math.cos(ang), d * math.sin(ang) + (gap * 0.25 if kind == "arvores" else gap * 0.05))
    cam.rotation_euler = (math.pi / 2 - ang, 0, 0)
    cam_d.clip_end = 5000
    bpy.context.scene.camera = cam
    sun_d = bpy.data.lights.new("Sol", "SUN")
    sun_d.energy = 3.2
    sun_d.angle = 0.2
    sun = bpy.data.objects.new("Sol", sun_d)
    sun.rotation_euler = (math.radians(50), math.radians(-20), math.radians(-35))
    col.objects.link(sun)
    world = bpy.data.worlds.new("Ceu")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.82, 0.84, 0.86, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    sc = bpy.context.scene
    sc.world = world
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = False
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("FLORA:", out, flush=True)


prev = os.path.join(ROOT, "assets", "previews")
scene("pedras", list(flora.ROCKS.items()), 4, 34.0, 1.0, os.path.join(prev, "Flora_Pedras.png"), (1400, 1000))
scene("arvores", list(flora.TREES.items()), 3, 62.0, 1.0, os.path.join(prev, "Flora_Arvores.png"), (1300, 1200))
