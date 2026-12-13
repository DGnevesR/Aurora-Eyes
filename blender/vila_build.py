"""vila_build — gera as texturas da vila, renderiza 4 vistas de uma construção (como os prints de
referência) e exporta o FBX com as texturas embutidas.

blender --background --factory-startup --python blender/vila_build.py -- casa_pequena [--tex] [--sem-render]
  → assets/Vila/tex/*.png, assets/previews/Vila_<modulo>.png, assets/Vila/<Prefixo>.fbx
"""
import importlib
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402

import vila_kit  # noqa: E402
import vila_tex  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["casa_pequena"]
MOD = argv[0]
PREFIX = "".join(p.capitalize() for p in MOD.split("_"))  # casa_pequena → CasaPequena
TEX_DIR = os.path.join(ROOT, "assets", "Vila", "tex")
OUT_FBX = os.path.join(ROOT, "assets", "Vila", PREFIX + ".fbx")
OUT_PNG = os.path.join(ROOT, "assets", "previews", "Vila_" + MOD + ".png")

if "--tex" in argv or not all(os.path.exists(os.path.join(TEX_DIR, n + ".png")) for n in vila_tex.TEXTURES):
    vila_tex.make_all(TEX_DIR)
TEX = {n: os.path.join(TEX_DIR, n + ".png") for n in vila_tex.TEXTURES}
building = importlib.import_module(MOD)


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def make(yaw=0.0):
    k = vila_kit.Kit(PREFIX, TEX, yaw=yaw, seed=7, scale=getattr(building, "SCALE", 1.0))
    building.build(k)
    return k.finish(bpy.context.scene.collection)


def render_view(yaw, path, res):
    clear()
    objs = make(yaw)
    col = bpy.context.scene.collection
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = getattr(building, "VIEW_SCALE", 46)
    cam_d.clip_end = 2000
    cam = bpy.data.objects.new("Cam", cam_d)
    col.objects.link(cam)
    az, el, d = math.radians(-35), math.radians(30), 300
    cam.location = (d * math.sin(az) * math.cos(el), -d * math.cos(az) * math.cos(el), d * math.sin(el) + getattr(building, "VIEW_Z", 9))
    cam.rotation_euler = (math.pi / 2 - el, 0, az)
    bpy.context.scene.camera = cam
    # chão do preview (esconde a saia de terra, como o terreno no jogo)
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, -0.9))
    pm = bpy.data.materials.get("ChaoPreview") or bpy.data.materials.new("ChaoPreview")
    pm.use_nodes = True
    pm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.64, 0.67, 1)
    bpy.context.active_object.data.materials.append(pm)
    sun_d = bpy.data.lights.new("Sol", "SUN")
    sun_d.energy = 3.4
    sun_d.angle = 0.15
    sun = bpy.data.objects.new("Sol", sun_d)
    sun.rotation_euler = (math.radians(48), 0, math.radians(-60))
    col.objects.link(sun)
    world = bpy.data.worlds.get("Ceu") or bpy.data.worlds.new("Ceu")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.8, 0.82, 0.85, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
    sc = bpy.context.scene
    sc.world = world
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 32
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return objs


if "--sem-render" not in argv:
    os.makedirs(os.path.dirname(OUT_PNG), exist_ok=True)
    res = (760, 600)
    tiles = []
    for i, yaw in enumerate((0.0, math.pi, -math.pi / 2, math.pi / 2)):
        p = OUT_PNG.replace(".png", f"_{i}.png")
        render_view(yaw, p, res)
        img = bpy.data.images.load(p)
        a = np.array(img.pixels[:], dtype=np.float32).reshape(res[1], res[0], 4)
        tiles.append(a)
        bpy.data.images.remove(img)
        os.remove(p)
    top = np.concatenate([tiles[2], tiles[3]], axis=1)  # imagem do Blender começa embaixo
    bot = np.concatenate([tiles[0], tiles[1]], axis=1)
    full = np.concatenate([bot, top], axis=0)
    out = bpy.data.images.new("prev", full.shape[1], full.shape[0], alpha=True)
    out.pixels.foreach_set(full.ravel())
    out.filepath_raw = OUT_PNG
    out.file_format = "PNG"
    out.save()
    print("VILA preview:", OUT_PNG, flush=True)

clear()
objs = make(0.0)
os.makedirs(os.path.dirname(OUT_FBX), exist_ok=True)
bpy.ops.export_scene.fbx(filepath=OUT_FBX, use_selection=False, path_mode="COPY", embed_textures=True,
                         object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="FACE")
print("VILA fbx:", OUT_FBX, "objetos", len(objs), "tris", vila_kit.tri_count(objs),
      " | ".join(f"{o.name.split('__')[1]}:{vila_kit.tri_count([o])}" for o in objs), flush=True)
