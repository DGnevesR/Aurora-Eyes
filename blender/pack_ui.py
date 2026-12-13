"""pack_ui — junta os ícones (E_*, S_*, M_*) no atlas assets/ui/Icones.png (1024², casas de 128) e monta
assets/meshes/Aurora_UI.fbx: um quadrado por imagem (nome do objeto = nome da imagem), textura embutida.
O Import 3D do Studio sobe cada textura como imagem; o comando em docs/UI_IMPORT.md lê os ids.
Também escreve src/ReplicatedStorage/Shared/UiAtlas.luau (nome do ícone → casa no atlas).

  blender.exe --background --factory-startup --python blender/pack_ui.py
"""
import os

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI = os.path.join(ROOT, "assets", "ui")
OUT_FBX = os.path.join(ROOT, "assets", "meshes", "Aurora_UI.fbx")
OUT_LUA = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "UiAtlas.luau")
CELL, GRID = 128, 8

bpy.ops.wm.read_factory_settings(use_empty=True)

# ---- atlas -------------------------------------------------------------------------------------
icons = sorted(f[:-4] for f in os.listdir(UI) if f.endswith(".png") and f[:2] in ("E_", "S_", "M_"))
assert len(icons) <= GRID * GRID, "atlas cheio: %d ícones" % len(icons)
atlas = np.zeros((GRID * CELL, GRID * CELL, 4), dtype=np.float32)
cells = {}
for i, name in enumerate(icons):
    img = bpy.data.images.load(os.path.join(UI, name + ".png"))
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    if (w, h) != (CELL, CELL):
        img.scale(CELL, CELL)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(CELL, CELL, 4)
    col, row = i % GRID, i // GRID
    # pixels do Blender começam embaixo; a linha 0 do atlas fica em cima
    y0 = (GRID - 1 - row) * CELL
    atlas[y0:y0 + CELL, col * CELL:(col + 1) * CELL] = px
    cells[name] = (col * CELL, row * CELL)
    bpy.data.images.remove(img)
out = bpy.data.images.new("Icones", GRID * CELL, GRID * CELL, alpha=True)
out.pixels[:] = atlas.ravel()
out.filepath_raw = os.path.join(UI, "Icones.png")
out.file_format = "PNG"
out.save()

with open(OUT_LUA, "w", encoding="utf8", newline="\n") as f:
    f.write("--!strict\n-- Gerado por blender/pack_ui.py — não editar à mão.\n")
    f.write("-- Casa de cada ícone no atlas Icones (1024², casas de %d px): Vector2 do canto de cima à esquerda.\n" % CELL)
    f.write("return {\n\tCell = %d,\n\tIcons = {\n" % CELL)
    for name in icons:
        x, y = cells[name]
        f.write('\t\t["%s"] = Vector2.new(%d, %d),\n' % (name, x, y))
    f.write("\t},\n}\n")

# ---- FBX: um quadrado por imagem ---------------------------------------------------------------
sheets = sorted(f[:-4] for f in os.listdir(UI) if f.endswith(".png") and f[:2] not in ("E_", "S_", "M_"))
# "-- Mapa,Faixa": só essas imagens, num FBX à parte (Aurora_UI_Mapa_Faixa.fbx) para subir de novo só o que mudou
import sys  # noqa: E402
_argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if _argv:
    sheets = [n for n in sheets if n in _argv[0].split(",")]
    OUT_FBX = OUT_FBX.replace(".fbx", "_" + "_".join(sheets) + ".fbx")
for i, name in enumerate(sheets):
    img = bpy.data.images.load(os.path.join(UI, name + ".png"))
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bpy.ops.mesh.primitive_plane_add(size=1, location=(i * 1.5, 0, 0))
    ob = bpy.context.active_object
    ob.name = name
    ob.data.name = name
    ob.data.materials.append(mat)
bpy.ops.export_scene.fbx(filepath=OUT_FBX, use_selection=False, path_mode="COPY", embed_textures=True,
                         object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL")
print("PACK: %d ícones no atlas, %d imagens no FBX: %s" % (len(icons), len(sheets), ", ".join(sheets)), flush=True)
