"""aurora_tex — texturas da aurora boreal do céu (cortinas de raios), feitas em numpy dentro do Blender.

As imagens são BRANCAS com alfa (a cor vem do Beam no jogo, que muda com o tempo) e saem GIRADAS 90°
(o Beam usa a altura da imagem ao longo do comprimento):
  AuroraCortina.png — faixa de baixo: borda fina e brilhante embaixo + raios verticais subindo e sumindo
  AuroraVeu.png     — véu de cima: raios largos e suaves (no jogo fica roxo/lilás, por cima da cortina)
Repetem na horizontal (sem emenda), porque o Beam usa TextureMode Wrap e rola a textura.

Também monta assets/meshes/Aurora_Ceu.fbx (um quadrado por textura; o Import 3D do Studio sobe as
imagens) e a prévia assets/previews/Aurora_texturas.png (as duas pintadas nas cores do jogo).

  blender.exe --background --factory-startup --python blender/aurora_tex.py
"""
import os

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT, "assets", "aurora")
OUT_FBX = os.path.join(ROOT, "assets", "meshes", "Aurora_Ceu.fbx")
OUT_PREVIEW = os.path.join(ROOT, "assets", "previews", "Aurora_texturas.png")
W, H = 1024, 512
FLIP_WIDTH = False  # True se no jogo a borda brilhante aparecer em cima em vez de embaixo
rng = np.random.default_rng(1307)

u = np.arange(W) / W  # 0..1, repete
y = np.arange(H) / H  # 0 = topo da imagem


def periodic(freqs, amp_falloff=1.0):
    """Ruído 1D que repete em u (soma de senos de frequência inteira)."""
    out = np.zeros(W)
    for k in freqs:
        out += np.sin(2 * np.pi * (k * u + rng.random())) / (k ** amp_falloff)
    out -= out.min()
    return out / max(out.max(), 1e-6)


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def stripes(n_rays, width_px, jitter=0.6):
    """Raios: picos estreitos em posições quase regulares (repetem em u)."""
    out = np.zeros(W)
    xs = np.arange(W)
    for i in range(n_rays):
        c = (i + rng.uniform(-jitter, jitter) * 0.5) / n_rays * W
        wpx = width_px * rng.uniform(0.5, 1.6)
        amp = rng.uniform(0.35, 1.0)
        d = np.minimum(np.abs(xs - c), W - np.abs(xs - c))  # distância com volta
        out += amp * np.exp(-(d / wpx) ** 2)
    return np.clip(out / out.max(), 0, 1)


def cortina():
    edge_y = 0.86  # onde fica a borda brilhante (perto de baixo)
    # ondulação da borda (a cortina não é reta)
    edge = edge_y + 0.025 * (periodic([2, 3, 5]) - 0.5)
    rays = 0.35 * stripes(110, 2.5) + 0.4 * stripes(40, 8.0) + 0.25 * stripes(14, 22.0)
    body = 0.6 + 0.4 * periodic([1, 2, 3, 4], 0.8)  # partes mais fortes e mais fracas
    height = 0.50 + 0.32 * periodic([1, 3, 4])  # até onde cada raio sobe (fração da altura)
    Y = y[:, None]
    above = edge[None, :] - Y  # >0 acima da borda
    t = np.clip(above / height[None, :], 0, 1)
    fade_up = (1 - smooth(t)) ** 1.3
    glow = np.exp(-np.clip(above, 0, None) / 0.10)  # brilho cheio logo acima da borda
    ray_alpha = (fade_up * (0.45 + 0.55 * rays[None, :]) + 0.35 * glow) * body[None, :]
    rim = np.exp(-((Y - edge[None, :]) / 0.010) ** 2) * (0.45 + 0.35 * periodic([3, 6, 9])[None, :])
    below = np.where(above < 0, np.exp(above / 0.02), 1.0)  # some rápido embaixo da borda
    a = np.clip((ray_alpha + rim) * below, 0, 1)
    a *= smooth(Y / 0.06)  # topo zerado
    # brilho: a borda e os raios fortes ficam quase brancos; o resto um pouco mais escuro (cor do Beam manda)
    lum = np.clip(0.72 + 0.28 * rays[None, :] + 0.3 * rim, 0, 1)
    return lum, a


def veu():
    rays = 0.4 * stripes(60, 5.0) + 0.6 * stripes(18, 18.0)
    body = 0.55 + 0.45 * periodic([1, 2, 3], 0.7)
    top = 0.08 + 0.22 * periodic([1, 2, 5])  # até onde o véu sobe
    Y = y[:, None]
    up = smooth((Y - top[None, :]) / 0.40)  # nasce em cima, cresce para baixo
    down = 1 - smooth((Y - 0.78) / 0.22)  # e some embaixo (encaixa na cortina)
    a = np.clip(up * down * (0.45 + 0.55 * rays[None, :]) * body[None, :] * 0.9, 0, 1)
    lum = np.clip(0.8 + 0.2 * rays[None, :], 0, 1) * np.ones_like(Y)
    return lum, a


def save_png(name, lum, alpha):
    rgba = np.zeros((H, W, 4), dtype=np.float32)
    rgba[..., 0] = rgba[..., 1] = rgba[..., 2] = lum
    rgba[..., 3] = alpha
    # O Beam do Roblox põe a ALTURA da imagem ao longo do comprimento e a LARGURA na largura do Beam:
    # o arquivo sai girado (linhas = ao longo da fita, colunas = de cima para baixo da cortina).
    rot = np.ascontiguousarray(np.transpose(rgba, (1, 0, 2))[:, ::-1] if FLIP_WIDTH else np.transpose(rgba, (1, 0, 2)))
    img = bpy.data.images.new(name, H, W, alpha=True)
    img.pixels[:] = rot[::-1].ravel()  # Blender começa embaixo
    img.filepath_raw = os.path.join(TEX_DIR, name + ".png")
    img.file_format = "PNG"
    img.save()
    return img, rgba


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(os.path.dirname(OUT_PREVIEW), exist_ok=True)
images = {}
lc, ac = cortina()
images["AuroraCortina"], rc = save_png("AuroraCortina", lc, ac)
lv, av = veu()
images["AuroraVeu"], rv = save_png("AuroraVeu", lv, av)

# ---- prévia: véu roxo por cima da cortina verde/azul-piscina, céu noturno, duas voltas da textura ----
sky = np.zeros((H * 2, W * 2, 3), dtype=np.float32)
sky[:] = np.linspace([0.02, 0.03, 0.08], [0.05, 0.08, 0.16], H * 2)[:, None, :]


def paint(dst, layer, color, y0):
    tile = np.concatenate([layer, layer], axis=1)
    col = tile[..., :3] * np.array(color, dtype=np.float32)
    a = tile[..., 3:4]
    dst[y0:y0 + H] = dst[y0:y0 + H] * (1 - a) + np.clip(dst[y0:y0 + H] + col * a * 1.4, 0, 1) * a


paint(sky, rv, (0.66, 0.42, 1.0), int(H * 0.20))
paint(sky, rc, (0.25, 0.95, 0.70), int(H * 0.62))
prev = bpy.data.images.new("Aurora_texturas", W * 2, H * 2, alpha=False)
rgba = np.concatenate([sky, np.ones((H * 2, W * 2, 1), dtype=np.float32)], axis=2)
prev.pixels[:] = rgba[::-1].ravel()
prev.filepath_raw = OUT_PREVIEW
prev.file_format = "PNG"
prev.save()

# ---- FBX: um quadrado por textura (o Import 3D sobe as imagens) --------------------------------
for i, name in enumerate(["AuroraCortina", "AuroraVeu"]):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = images[name]
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bpy.ops.mesh.primitive_plane_add(size=1, location=(i * 1.5, 0, 0))
    ob = bpy.context.active_object
    ob.name = name
    ob.data.name = name
    ob.data.materials.append(mat)
bpy.ops.export_scene.fbx(filepath=OUT_FBX, use_selection=False, path_mode="COPY", embed_textures=True,
                         object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL")
print("AURORA: texturas em %s, FBX %s, prévia %s" % (TEX_DIR, OUT_FBX, OUT_PREVIEW), flush=True)
