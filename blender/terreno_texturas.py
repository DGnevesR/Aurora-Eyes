"""terreno_texturas — texturas sem emenda (tileable) do chão da Ilha Celeste, pintadas à mão no estilo "Aurora Encantada".
  GramaAurora.png  grama padrão do jogo (substitui o Grass/LeafyGrass do Roblox, que faz quadriculado/relevo feio)
  TerraAurora.png  estrada de terra batida (substitui o Ground)
As duas são quase neutras: a cor do tom vem de Part.Color (WorldConfig.Island.Materials), a textura só dá variação clara/escura.
Rodar no Blender:  exec(open(r".../blender/terreno_texturas.py", encoding="utf-8").read()); build()
Saída: assets/Terreno/*.png (1024x1024)
"""
import os
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if "__file__" in globals() else r"C:\Users\Davi\Documents\Aurora-Eyes"
OUT = os.path.join(ROOT, "assets", "Terreno")
N = 1024


def ruido(rng, escala, n=N):
    """ruído periódico (cola nas bordas) com blocos de ~escala px, valores 0..1"""
    w = rng.standard_normal((n, n))
    f = np.fft.fft2(w)
    fy = np.fft.fftfreq(n)[:, None]
    fx = np.fft.fftfreq(n)[None, :]
    sig = 1.0 / escala
    f *= np.exp(-(fx * fx + fy * fy) / (2 * sig * sig * 0.04))
    r = np.real(np.fft.ifft2(f))
    r -= r.min()
    r /= r.max() + 1e-9
    return r


def tracos(img_l, rng, qtd, comp, larg, ang0, dang, delta, cor=None):
    """riscos curtos (folhas de capim / pedrinhas) com wrap-around; mexe na luminância (e na cor, se dada)"""
    h = img_l.shape[0]
    for _ in range(qtd):
        x, y = rng.uniform(0, h, 2)
        a = np.deg2rad(ang0 + rng.uniform(-dang, dang))
        l = rng.uniform(comp * 0.6, comp)
        d = rng.choice([-1.0, 1.0]) * rng.uniform(0.4, 1.0) * delta
        n = int(l * 1.5) + 2
        for i in range(n):
            t = i / (n - 1)
            curva = 0.25 * l * t * t * rng.choice([-1, 1]) * 0.3
            px = (x + np.cos(a) * l * t - np.sin(a) * curva) % h
            py = (y + np.sin(a) * l * t + np.cos(a) * curva) % h
            wd = max(1, int(round(larg * (1 - 0.6 * t))))
            ix, iy = int(px), int(py)
            for dy in range(wd):
                for dx in range(wd):
                    img_l[(iy + dy) % h, (ix + dx) % h] += d * (1 - 0.5 * t)


def salvar(nome, rgb):
    import bpy
    os.makedirs(OUT, exist_ok=True)
    caminho = os.path.join(OUT, nome)
    im = bpy.data.images.get(nome) or bpy.data.images.new(nome, N, N)
    im.scale(N, N)
    a = np.ones((N, N, 4), np.float32)
    a[..., :3] = np.clip(rgb, 0, 1)[::-1]
    im.pixels.foreach_set(a.ravel())
    im.filepath_raw = caminho
    im.file_format = "PNG"
    im.save()
    return caminho


def grama(rng):
    base = np.array([0.80, 0.90, 0.72], np.float32)  # quase neutro, leve verde
    g = ruido(rng, 180)   # manchas grandes (macro)
    m = ruido(rng, 60)
    f = ruido(rng, 14)
    lum = 0.80 + (g - 0.5) * 0.26 + (m - 0.5) * 0.16 + (f - 0.5) * 0.07
    # tufos: pontos de luz/sombra
    tracos(lum, rng, 5200, 15, 2, -90, 38, 0.045)   # capim claro
    tracos(lum, rng, 5200, 13, 2, -90, 38, -0.05)   # capim escuro
    tracos(lum, rng, 900, 9, 1, -90, 60, 0.03)
    rgb = np.empty((N, N, 3), np.float32)
    # variação de matiz: manchas mais amareladas vs azuladas (viva, mas sem quadriculado)
    q = ruido(rng, 120)
    for c, (a, b) in enumerate([(0.96, 1.04), (1.0, 1.0), (1.06, 0.92)]):
        rgb[..., c] = base[c] * lum * (a + (b - a) * q)
    return rgb


def terra(rng):
    base = np.array([0.86, 0.78, 0.68], np.float32)  # quase neutro, leve quente
    g = ruido(rng, 150)
    m = ruido(rng, 40)
    f = ruido(rng, 9)
    lum = 0.78 + (g - 0.5) * 0.30 + (m - 0.5) * 0.18 + (f - 0.5) * 0.12
    tracos(lum, rng, 520, 6, 3, 0, 180, 0.09)    # pedrinhas claras
    tracos(lum, rng, 520, 6, 3, 0, 180, -0.08)   # pedrinhas escuras / buracos
    tracos(lum, rng, 120, 120, 2, 0, 12, -0.05)  # marca de roda (sulcos longos horizontais)
    tracos(lum, rng, 2400, 6, 1, 0, 180, 0.04)
    rgb = np.empty((N, N, 3), np.float32)
    for c in range(3):
        rgb[..., c] = base[c] * lum
    return rgb


def build():
    rng = np.random.default_rng(5)
    a = salvar("GramaAurora.png", grama(rng))
    b = salvar("TerraAurora.png", terra(rng))
    return a, b
