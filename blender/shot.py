"""shot — tira uma captura (Workbench) da cena. Defina antes: SHOT_OUT, SHOT_CAM, SHOT_TARGET, SHOT_LENS, SHOT_RES."""
import bpy, math
from mathutils import Vector

scene = bpy.context.scene
cam = bpy.data.objects.get("ShotCam")
if cam is None:
    cam = bpy.data.objects.new("ShotCam", bpy.data.cameras.new("ShotCam"))
    scene.collection.objects.link(cam)
cam.data.lens = SHOT_LENS
cam.data.clip_start = 1
cam.data.clip_end = 20000
cam.location = Vector(SHOT_CAM)
direction = Vector(SHOT_TARGET) - cam.location
cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
scene.camera = cam

sun = bpy.data.objects.get("ShotSun")
if sun is None:
    sun = bpy.data.objects.new("ShotSun", bpy.data.lights.new("ShotSun", "SUN"))
    scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(-35))

scene.render.engine = "BLENDER_WORKBENCH"
shading = scene.display.shading
shading.light = "STUDIO"
shading.color_type = "MATERIAL"
shading.show_shadows = True
shading.show_cavity = False
scene.render.resolution_x, scene.render.resolution_y = SHOT_RES
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = SHOT_OUT
scene.world = scene.world or bpy.data.worlds.new("World")
scene.world.color = (0.55, 0.72, 0.9)
bpy.ops.render.render(write_still=True)
print("captura:", SHOT_OUT)
