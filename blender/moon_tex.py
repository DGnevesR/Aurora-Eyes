"""moon_tex — as luas do céu, pintadas em numpy dentro do Blender (referência: as pranchas de lua do usuário).

  Lua_Padrao.png    — lua cinza: mares escuros, crateras, raios de Tycho, veios dourados saindo da cratera
                      de baixo, brilhinhos, borda azulada com halo e pedrinhas flutuando em volta
  Lua_Cheia.png     — a padrão mais clara e com halo maior (no jogo também fica maior)
  Lua_Minguante.png — a padrão cortada em crescente, com a parede de pedra quebrada na borda do corte
  Lua_Sangue.png    — a padrão em vermelho-ferrugem com veios vermelhos e halo vermelho

Saídas: assets/moon/*.png, assets/meshes/Luas.fbx (um quadrado por textura; o Import 3D do Studio sobe as
imagens) e a prévia assets/previews/Luas.png (as quatro num céu noturno).

  blender.exe --background --factory-startup --python blender/moon_tex.py
"""
import math
import os

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT, "assets", "moon")
OUT_FBX = os.path.join(ROOT, "assets", "meshes", "Luas.fbx")
OUT_PREVIEW = os.path.join(ROOT, "assets", "previews", "Luas.png")
N = 1024
R = N * 0.36  # raio da lua (sobra espaço para o halo e as pedrinhas)
C = N / 2
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)
DX = (X - C) / R  # coordenadas no disco: x para a direita, y para CIMA
DY = (C - Y) / R
RR = np.sqrt(DX * DX + DY * DY)
NZ = np.sqrt(np.clip(1 - RR * RR, 0, 1))


def rgb(*c):
    return np.array(c, dtype=np.float32) / 255.0


# ---------------------------------------------------------------- ruído e desfoque
def vnoise(res, seed):
    """Ruído de valor suave (grade res×res interpolada com smoothstep)."""
    r = np.random.default_rng(seed)
    g = r.random((res + 2, res + 2)).astype(np.float32)
    t = np.linspace(0, res, N, endpoint=False, dtype=np.float32)
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    a = g[i][:, i] * (1 - f)[None, :] + g[i][:, i + 1] * f[None, :]
    b = g[i + 1][:, i] * (1 - f)[None, :] + g[i + 1][:, i + 1] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def fbm(base, octaves, seed, gain=0.5):
    out = np.zeros((N, N), np.float32)
    amp, tot = 1.0, 0.0
    for k in range(octaves):
        out += vnoise(base * 2 ** k, seed + k * 101) * amp
        tot += amp
        amp *= gain
    return out / tot


def blur(img, sigma):
    """Desfoque gaussiano por FFT (img 2D)."""
    fy = np.fft.fftfreq(N)[:, None]
    fx = np.fft.fftfreq(N)[None, :]
    k = np.exp(-2 * (math.pi * sigma) ** 2 * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(img) * k)).astype(np.float32)


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


# ---------------------------------------------------------------- traços (linhas com espessura)
def stamp_line(mask, pts, width, value=1.0):
    """Desenha uma polilinha (coordenadas do disco) carimbando discos ao longo dela."""
    for (x0, y0, w0), (x1, y1, w1) in zip(pts[:-1], pts[1:]):
        px0, py0 = C + x0 * R, C - y0 * R
        px1, py1 = C + x1 * R, C - y1 * R
        steps = max(2, int(math.hypot(px1 - px0, py1 - py0)))
        for s in range(steps + 1):
            t = s / steps
            px, py = px0 + (px1 - px0) * t, py0 + (py1 - py0) * t
            rad = max(0.6, width * (w0 + (w1 - w0) * t))
            xa, xb = int(px - rad - 1), int(px + rad + 2)
            ya, yb = int(py - rad - 1), int(py + rad + 2)
            if xb <= 0 or yb <= 0 or xa >= N or ya >= N:
                continue
            xa, ya = max(xa, 0), max(ya, 0)
            xb, yb = min(xb, N), min(yb, N)
            d = np.sqrt((X[ya:yb, xa:xb] - px) ** 2 + (Y[ya:yb, xa:xb] - py) ** 2)
            v = np.clip(rad - d + 0.5, 0, 1) * value
            np.maximum(mask[ya:yb, xa:xb], v, out=mask[ya:yb, xa:xb])


def veins(rng, origin, n_main, length, spread_up=True):
    """Veios ramificados saindo de uma cratera: lista de polilinhas [(x, y, w)]."""
    lines = []

    def grow(x, y, ang, ln, w, depth):
        pts = [(x, y, w)]
        steps = max(3, int(ln / 0.025))
        for s in range(steps):
            ang += rng.normal(0, 0.32)
            x += math.cos(ang) * 0.025
            y += math.sin(ang) * 0.025
            ww = w * (1 - (s + 1) / steps * 0.85)
            pts.append((x, y, ww))
            if math.hypot(x, y) > 0.97:
                break
            if depth < 3 and rng.random() < 0.13:
                grow(x, y, ang + rng.choice([-1, 1]) * rng.uniform(0.4, 0.9), ln * rng.uniform(0.3, 0.55), ww * 0.8, depth + 1)
        lines.append(pts)

    for i in range(n_main):
        base = math.pi / 2 if spread_up else rng.uniform(0, 2 * math.pi)
        ang = base + rng.uniform(-1.25, 1.25)
        grow(origin[0], origin[1], ang, length * rng.uniform(0.5, 1.0), 1.0, 0)
    return lines


# ---------------------------------------------------------------- a lua padrão
MARIA = [  # (x, y, raio x, raio y, força) — como a lua cheia de verdade (e a prancha)
    (-0.30, 0.38, 0.30, 0.24, 1.0),  # Imbrium
    (0.20, 0.40, 0.17, 0.16, 1.0),  # Serenitatis
    (0.36, 0.10, 0.21, 0.17, 0.95),  # Tranquillitatis
    (0.72, 0.30, 0.12, 0.10, 1.0),  # Crisium
    (0.60, -0.16, 0.14, 0.17, 0.8),  # Fecunditatis
    (0.38, -0.33, 0.09, 0.08, 0.8),  # Nectaris
    (-0.62, 0.05, 0.26, 0.42, 0.9),  # Procellarum
    (-0.17, -0.33, 0.18, 0.13, 0.8),  # Nubium
    (-0.50, -0.42, 0.10, 0.09, 0.85),  # Humorum
    (0.00, 0.74, 0.42, 0.07, 0.7),  # Frigoris
    (0.02, 0.14, 0.10, 0.08, 0.7),  # Vaporum
    (-0.25, -0.05, 0.12, 0.10, 0.55),  # Insularum
]


def maria_mask(seed):
    warp_x = (fbm(5, 4, seed) - 0.5) * 0.3
    warp_y = (fbm(5, 4, seed + 7) - 0.5) * 0.3
    qx, qy = DX + warp_x, DY + warp_y
    m = np.zeros((N, N), np.float32)
    for (x, y, rx, ry, k) in MARIA:
        d = ((qx - x) / rx) ** 2 + ((qy - y) / ry) ** 2
        m = np.maximum(m, k * np.exp(-d * 0.95))
    n = fbm(10, 4, seed + 3)
    n2 = fbm(36, 3, seed + 5)
    m = sstep(0.22, 0.58, m + (n - 0.5) * 0.55 + (n2 - 0.5) * 0.22)
    return m


def craters(rng, count, rmin, rmax):
    """Lista (x, y, r) dentro do disco; tamanhos com mais crateras pequenas."""
    out = []
    while len(out) < count:
        x, y = rng.uniform(-1, 1, 2)
        if x * x + y * y > 0.9:
            continue
        r = rmin * (rmax / rmin) ** (rng.random() ** 2.4)
        out.append((x, y, r))
    return out


def paint_craters(shade, list_, strength=1.0):
    """Crateras: fundo um pouco escuro, borda clara do lado da luz (em cima à esquerda) e sombra do outro."""
    for (x, y, r) in list_:
        px, py, pr = C + x * R, C - y * R, r * R
        xa, xb = int(px - pr * 1.6), int(px + pr * 1.6) + 1
        ya, yb = int(py - pr * 1.6), int(py + pr * 1.6) + 1
        xa, ya, xb, yb = max(xa, 0), max(ya, 0), min(xb, N), min(yb, N)
        lx = (X[ya:yb, xa:xb] - px) / pr
        ly = (Y[ya:yb, xa:xb] - py) / pr
        d = np.sqrt(lx * lx + ly * ly)
        side = (-lx - ly) * 0.7071  # > 0 do lado de cima-esquerda
        inner = sstep(1.0, 0.75, d)
        rim = np.exp(-((d - 1.0) / 0.16) ** 2)
        v = -0.10 * inner + inner * side * 0.12 + rim * (-side) * 0.16 + rim * 0.05
        shade[ya:yb, xa:xb] += v * strength


def rays(seed, cx, cy, n, length, width):
    """Raios claros saindo de uma cratera (como Tycho)."""
    rng = np.random.default_rng(seed)
    ang = np.arctan2(DY - cy, DX - cx)
    dist = np.sqrt((DX - cx) ** 2 + (DY - cy) ** 2)
    streak = np.zeros((N, N), np.float32)
    for _ in range(n):
        a0 = rng.uniform(-math.pi, math.pi)
        da = np.angle(np.exp(1j * (ang - a0)))
        w = width * rng.uniform(0.5, 1.4)
        ln = length * rng.uniform(0.4, 1.1)
        streak = np.maximum(streak, np.exp(-(da / w) ** 2) * np.exp(-dist / ln) * rng.uniform(0.5, 1.0))
    streak *= sstep(0.0, 0.06, dist)
    return streak


def sparkles(rng, count, inside=True, spread=1.0):
    """Brilhinhos em cruz (4 pontas), mais alguns pontos soltos."""
    m = np.zeros((N, N), np.float32)
    for _ in range(count):
        while True:
            x, y = rng.uniform(-spread, spread, 2)
            rr = math.hypot(x, y)
            if (inside and rr < 0.95) or (not inside and 1.03 < rr < spread):
                break
        px, py = C + x * R, C - y * R
        s = rng.uniform(4, 11) if rng.random() < 0.35 else rng.uniform(1.5, 3.5)
        xa, xb = max(int(px - s * 3), 0), min(int(px + s * 3) + 1, N)
        ya, yb = max(int(py - s * 3), 0), min(int(py + s * 3) + 1, N)
        lx, ly = X[ya:yb, xa:xb] - px, Y[ya:yb, xa:xb] - py
        cross = np.exp(-(np.abs(lx) * np.abs(ly)) / (s * 0.25)) * np.exp(-np.sqrt(lx * lx + ly * ly) / s)
        dot = np.exp(-(lx * lx + ly * ly) / (s * 0.35) ** 2)
        np.maximum(m[ya:yb, xa:xb], np.clip(cross * 0.9 + dot, 0, 1), out=m[ya:yb, xa:xb])
    return m


# ---------------------------------------------------------------- pedrinhas em volta
def rock_layer(seed, base_col, light_col, dark_col):
    """Pedrinhas facetadas (polígono convexo, cada face com um tom) + pontinhos, fora do disco."""
    rng = np.random.default_rng(seed)
    col = np.zeros((N, N, 3), np.float32)
    a = np.zeros((N, N), np.float32)
    angles = [2.35, 0.75, -0.55, -2.55, 2.85, -1.0, 0.2, -2.0]  # posições como na prancha
    for i, th in enumerate(angles):
        big = i < 6
        dist = rng.uniform(1.09, 1.17) if big else rng.uniform(1.07, 1.25)
        cx, cy = math.cos(th + rng.uniform(-0.15, 0.15)) * dist, math.sin(th) * dist
        size = (rng.uniform(0.08, 0.115) if big else rng.uniform(0.03, 0.05)) * R
        px, py = C + cx * R, C - cy * R
        k = rng.integers(5, 7)
        va = np.sort(rng.uniform(0, 2 * math.pi, k))
        rot = rng.uniform(0, 2 * math.pi)
        vx = px + np.cos(va + rot) * size * rng.uniform(0.7, 1.15, k)
        vy = py + np.sin(va + rot) * size * rng.uniform(0.6, 1.0, k)
        xa, xb = max(int(px - size * 1.4), 0), min(int(px + size * 1.4) + 1, N)
        ya, yb = max(int(py - size * 1.4), 0), min(int(py + size * 1.4) + 1, N)
        lx, ly = X[ya:yb, xa:xb], Y[ya:yb, xa:xb]
        inside = np.ones(lx.shape, bool)
        tone = np.zeros(lx.shape, np.float32)
        edge = np.full(lx.shape, 99.0, np.float32)
        for j in range(k):
            x0, y0, x1, y1 = vx[j], vy[j], vx[(j + 1) % k], vy[(j + 1) % k]
            ex, ey = x1 - x0, y1 - y0
            ln = math.hypot(ex, ey)
            cr = (ex * (ly - y0) - ey * (lx - x0)) / ln  # distância com sinal até a aresta
            inside &= cr >= 0
            edge = np.minimum(edge, cr)
            # face = triângulo centro→aresta: tom pela normal da aresta contra a luz (de cima à esquerda)
            nx, ny = ey / ln, -ex / ln
            lit = (-nx * 0.7 - ny * 0.7)
            ang_p = np.arctan2(ly - py, lx - px)
            a0, a1 = math.atan2(y0 - py, x0 - px), math.atan2(y1 - py, x1 - px)
            inw = np.angle(np.exp(1j * (ang_p - a0))) % (2 * math.pi) <= (np.angle(np.exp(1j * (a1 - a0))) % (2 * math.pi))
            tone = np.where(inw, lit, tone)
        cover = np.clip(edge + 0.8, 0, 1) * inside
        c = lerp(lerp(dark_col, base_col, sstep(-1, 0, tone)), light_col, sstep(0.1, 0.9, tone))
        c = c * (0.75 + 0.25 * sstep(0, 2.5, edge))[..., None]  # contorno escuro
        col[ya:yb, xa:xb] = col[ya:yb, xa:xb] * (1 - cover[..., None]) + c * cover[..., None]
        a[ya:yb, xa:xb] = np.maximum(a[ya:yb, xa:xb], cover)
    for _ in range(26):  # pontinhos
        th = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(1.05, 1.32)
        px, py = C + math.cos(th) * dist * R, C - math.sin(th) * dist * R
        s = rng.uniform(1.6, 3.6)
        xa, xb = max(int(px - 6), 0), min(int(px + 7), N)
        ya, yb = max(int(py - 6), 0), min(int(py + 7), N)
        d = np.sqrt((X[ya:yb, xa:xb] - px) ** 2 + (Y[ya:yb, xa:xb] - py) ** 2)
        cover = np.clip(s - d, 0, 1) * rng.uniform(0.6, 1.0)
        col[ya:yb, xa:xb] = col[ya:yb, xa:xb] * (1 - cover[..., None]) + base_col * cover[..., None]
        a[ya:yb, xa:xb] = np.maximum(a[ya:yb, xa:xb], cover)
    return col, a


# ---------------------------------------------------------------- montagem
PAL = {
    "Padrao": dict(high=rgb(206, 200, 184), mid=rgb(156, 152, 138), mare=rgb(58, 64, 74), mare2=rgb(92, 96, 98),
                   ray=rgb(240, 236, 222), vein=rgb(255, 204, 110), vein_core=rgb(255, 246, 210),
                   rim=rgb(205, 232, 255), halo=rgb(190, 225, 255), spark=rgb(255, 255, 245),
                   rock=(rgb(128, 126, 120), rgb(196, 192, 182), rgb(70, 70, 72)), bright=1.0, halo_w=0.05),
    "Sangue": dict(high=rgb(150, 70, 54), mid=rgb(110, 46, 36), mare=rgb(36, 10, 10), mare2=rgb(64, 20, 18),
                   ray=rgb(224, 128, 100), vein=rgb(255, 64, 40), vein_core=rgb(255, 196, 150),
                   rim=rgb(255, 120, 100), halo=rgb(255, 60, 50), spark=rgb(255, 210, 190),
                   rock=(rgb(110, 58, 46), rgb(168, 96, 76), rgb(58, 26, 22)), bright=1.0, halo_w=0.06),
}


def over(P, A, rgb_src, a_src):
    """Composição "por cima" em alfa pré-multiplicado."""
    P = rgb_src * a_src[..., None] + P * (1 - a_src[..., None])
    A = a_src + A * (1 - a_src)
    return P, A


def moon(kind, crescent=False, bright=1.0, halo_w=None):
    p = PAL[kind]
    halo_w = halo_w or p["halo_w"]
    rng = np.random.default_rng(42)

    # ---- superfície (sem forma: a máscara vem depois)
    mar = maria_mask(11)
    tone_n = fbm(6, 5, 21)
    col = lerp(p["mid"], p["high"], sstep(0.25, 0.75, tone_n))
    # terras altas manchadas (pinceladas claras e escuras)
    speck = fbm(48, 3, 23)
    col *= (0.86 + 0.26 * speck)[..., None]
    mare_col = lerp(p["mare"], p["mare2"], sstep(0.3, 0.75, fbm(12, 4, 31)))
    # manchinhas claras dentro dos mares (como a prancha)
    mare_col = lerp(mare_col, p["mid"], sstep(0.62, 0.8, fbm(28, 3, 33)) * 0.55)
    col = lerp(col, mare_col, mar)
    blot = fbm(16, 4, 41)
    col *= (0.88 + 0.24 * blot)[..., None]

    shade = np.zeros((N, N), np.float32)
    paint_craters(shade, craters(rng, 420, 0.006, 0.055))
    paint_craters(shade, [(-0.06, -0.72, 0.05), (-0.30, 0.12, 0.045), (-0.55, 0.20, 0.025), (0.55, 0.55, 0.03),
                          (0.30, -0.55, 0.04), (0.62, -0.42, 0.03)], 1.5)
    col *= (1 + shade)[..., None]

    # raios claros (Tycho embaixo, Copérnico e Kepler à esquerda)
    st = rays(5, -0.06, -0.72, 30, 0.6, 0.035) + rays(6, -0.30, 0.12, 16, 0.22, 0.07) * 0.7 + rays(7, -0.55, 0.2, 10, 0.14, 0.1) * 0.6
    st = np.clip(st, 0, 1) * (0.55 + 0.45 * fbm(24, 3, 51))
    col = lerp(col, p["ray"], st * 0.5)

    # luz de esfera suave + borda azulada brilhante
    lam = np.clip(-DX * 0.35 + DY * 0.35 + NZ * 0.87, 0, 1)
    col *= (0.74 + 0.30 * lam)[..., None]
    rim = sstep(0.88, 1.0, RR)
    col = lerp(col, p["rim"], rim * 0.6)

    # veios finos brilhando saindo da cratera de baixo
    vm = np.zeros((N, N), np.float32)
    for pts in veins(np.random.default_rng(9), (-0.06, -0.72), 6, 0.62):
        stamp_line(vm, pts, 1.5)
    for pts in veins(np.random.default_rng(10), (-0.06, -0.72), 4, 0.2, spread_up=False):
        stamp_line(vm, pts, 1.1)
    glow = np.clip(blur(vm, 4) * 1.8 + blur(vm, 12) * 0.9, 0, 1)
    col = lerp(col, p["vein"], glow * 0.6)
    col = lerp(col, p["vein_core"], vm * 0.85)
    # estrela de luz na cratera dos veios
    lx, ly = DX + 0.06, DY + 0.72
    cdist = np.sqrt(lx * lx + ly * ly)
    star = np.exp(-(cdist / 0.035) ** 2) + np.exp(-np.abs(lx * ly) / 0.0006) * np.exp(-cdist / 0.12) * 0.8
    col = lerp(col, p["vein_core"], np.clip(star, 0, 1))

    # brilhinhos
    sp = sparkles(np.random.default_rng(12), 60)
    col = lerp(col, p["spark"], sp)
    col = np.clip(col * bright, 0, 1)

    # ---- forma: disco (ou crescente) com borda lisa
    cover = np.clip((1 - RR) * R + 0.5, 0, 1)
    if crescent:
        # corte: círculo deslocado para a direita, com borda de pedra quebrada
        CX, CY, CR = 0.60, 0.10, 0.70
        ang = np.arctan2(DY - CY, DX - CX)
        jag = (fbm(20, 3, 61) - 0.5) * 0.07 + (vnoise(64, 62) - 0.5) * 0.02
        dcut = np.sqrt((DX - CX) ** 2 + (DY - CY) ** 2) - (CR + jag)
        cover *= np.clip(dcut * R + 0.5, 0, 1)
        # parede de pedra (a espessura da lua quebrada) logo dentro do corte, larga e em blocos
        ww = 0.10 + (fbm(8, 3, 71) - 0.5) * 0.06
        wall = sstep(ww, ww * 0.7, dcut) * (dcut >= -0.01)
        blocks = vnoise(40, 82)  # placas de pedra com tons diferentes
        wcol = lerp(p["mid"], p["high"], sstep(0.25, 0.75, blocks)) * 1.04
        wcol *= (0.85 + 0.22 * fbm(60, 2, 83))[..., None]
        # rachas finas atravessando a parede (só dentro dela)
        cracks = np.zeros((N, N), np.float32)
        crk = np.random.default_rng(14)
        for _ in range(26):
            a0 = crk.uniform(-math.pi, math.pi)
            x0, y0 = CX + math.cos(a0) * CR, CY + math.sin(a0) * CR
            if x0 * x0 + y0 * y0 > 0.95:
                continue
            ln = crk.uniform(0.03, 0.07)
            bend = crk.uniform(-0.3, 0.3)
            pts = [(CX + math.cos(a0 + bend * t * 0.1) * (CR + ln * t), CY + math.sin(a0 + bend * t * 0.1) * (CR + ln * t), 1 - t * 0.6)
                   for t in np.linspace(0, 1, 5)]
            stamp_line(cracks, pts, 1.0)
        wcol *= (1 - 0.3 * cracks * wall)[..., None]
        # luz na parede: a borda do corte é a parte de cima (clara), o fundo encostando na face é escuro
        wcol *= (0.7 + 0.45 * sstep(ww, 0.0, dcut))[..., None]
        col = lerp(col, wcol, wall)
        edge = np.clip(1 - np.abs(dcut - ww) * R / 1.6, 0, 1) * (dcut > 0)  # linha escura onde a parede encontra a face
        col = lerp(col, p["mare"], edge * 0.5)
        dist_out = np.clip(blur(cover, halo_w * R * 0.45) * 1.6, 0, 1)
        halo = dist_out * (1 - cover)
    else:
        halo = np.exp(-np.maximum(RR - 1, 0) / halo_w) * sstep(0.98, 1.0, RR)
    halo = np.clip(halo * 0.85, 0, 1)

    rock_col, rock_a = rock_layer(77, *p["rock"])
    sp_out = sparkles(np.random.default_rng(13), 18, inside=False, spread=1.35) * 0.8
    P = p["halo"] * halo[..., None]
    A = halo.copy()
    P, A = over(P, A, np.broadcast_to(p["spark"], (N, N, 3)), sp_out)
    P, A = over(P, A, rock_col, rock_a)
    P, A = over(P, A, col, cover)
    rgb_out = P / np.maximum(A[..., None], 1e-4)
    rgb_out = np.where(A[..., None] > 1e-4, rgb_out, p["halo"])
    return np.clip(rgb_out, 0, 1), np.clip(A, 0, 1)


def save_png(name, rgb_img, alpha):
    rgba = np.concatenate([rgb_img, alpha[..., None]], axis=2).astype(np.float32)
    img = bpy.data.images.new(name, N, N, alpha=True)
    img.pixels[:] = np.ascontiguousarray(rgba[::-1]).ravel()  # Blender começa embaixo
    img.filepath_raw = os.path.join(TEX_DIR, name + ".png")
    img.file_format = "PNG"
    img.save()
    return img, rgba


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(os.path.dirname(OUT_FBX), exist_ok=True)
images, layers = {}, {}
for name, args in [
    ("Lua_Padrao", dict(kind="Padrao")),
    ("Lua_Cheia", dict(kind="Padrao", bright=1.14, halo_w=0.09)),
    ("Lua_Minguante", dict(kind="Padrao", crescent=True)),
    ("Lua_Sangue", dict(kind="Sangue")),
]:
    c, a = moon(**args)
    images[name], layers[name] = save_png(name, c, a)
    print("LUA:", name, flush=True)

# ---- prévia: as quatro num céu noturno ----
sky = np.zeros((N, N * 4, 3), np.float32)
sky[:] = np.linspace([0.03, 0.04, 0.10], [0.07, 0.10, 0.20], N)[:, None, :]
for i, name in enumerate(images):
    rgba = layers[name]
    a = rgba[..., 3:4]
    sl = sky[:, i * N:(i + 1) * N]
    sky[:, i * N:(i + 1) * N] = sl * (1 - a) + rgba[..., :3] * a
small = sky[::2, ::2]
prev = bpy.data.images.new("Luas", small.shape[1], small.shape[0], alpha=False)
prev.pixels[:] = np.concatenate([small, np.ones(small.shape[:2] + (1,), np.float32)], axis=2)[::-1].ravel()
prev.filepath_raw = OUT_PREVIEW
prev.file_format = "PNG"
prev.save()

# ---- FBX: um quadrado por textura (o Import 3D sobe as imagens) ----
for i, name in enumerate(images):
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
print("LUA: pronto", OUT_FBX, OUT_PREVIEW, flush=True)
