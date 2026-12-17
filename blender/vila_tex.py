"""vila_tex — texturas pintadas (numpy) das construções da vila, 1024², repetindo sem emenda.

Cada textura tem volume "pintado": um mapa de altura (pedras abauladas, telhas sobrepostas, veio da
madeira) é iluminado por uma luz de cima/esquerda, como nas artes de referência. Mais detalhes por cima:
argamassa funda, musgo nas frestas, líquen, lascas, rachaduras finas, nós da madeira, pregos.

Uso no Blender: import vila_tex; vila_tex.make_all(pasta) → grava <Nome>.png e devolve {nome: caminho}.
Cada textura vira um material (= um MeshPart no Roblox).
"""
import math
import os

import numpy as np

N = 1024
ROOF_ROWS = 12  # fileiras de telha por repetição (as fileiras de malha usam a mesma conta)


# ---- ruído e utilitários -------------------------------------------------------------------------
def _value_noise(n, fx, fy, rng):
    g = rng.random((fy, fx))

    def axis(f):
        c = np.arange(n) * f / n
        i0 = np.floor(c).astype(int)
        t = c - i0
        t = t * t * (3 - 2 * t)
        return i0 % f, (i0 + 1) % f, t

    x0, x1, tx = axis(fx)
    y0, y1, ty = axis(fy)
    a = g[np.ix_(y0, x0)] * (1 - tx)[None, :] + g[np.ix_(y0, x1)] * tx[None, :]
    b = g[np.ix_(y1, x0)] * (1 - tx)[None, :] + g[np.ix_(y1, x1)] * tx[None, :]
    return a * (1 - ty)[:, None] + b * ty[:, None]


def fbm(f, octaves, seed, n=N, stretch=1.0):
    """Ruído fractal 0–1. stretch > 1 estica na horizontal (menos células em x)."""
    rng = np.random.default_rng(seed)
    out = np.zeros((n, n))
    amp, tot = 1.0, 0.0
    for _ in range(octaves):
        fx = max(1, int(round(f / stretch)))
        out += _value_noise(n, fx, f, rng) * amp
        tot += amp
        amp *= 0.5
        f *= 2
    return out / tot


def rgb(r, g, b):
    return np.array([r, g, b], dtype=float) / 255.0


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def lit(h, strength=4.0, light=(-0.45, 0.55, 0.7)):
    """Sombreamento lambertiano de um mapa de altura (1 = plano). Linha 0 = embaixo da imagem."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    L = np.array(light) / np.linalg.norm(light)
    inv = 1.0 / np.sqrt(gx * gx + gy * gy + 1)
    d = (-gx * L[0] - gy * L[1] + L[2]) * inv
    return np.clip(d, 0, 1.2) / L[2]


def wrapd(a, b, n=N):
    return (a - b + n / 2) % n - n / 2


def voronoi(cols, rows, seed, sx=1.0, jitter=0.85, n=N):
    """Células de Voronoi que repetem. Devolve id, f1, borda (f2 - f1) em px."""
    rng = np.random.default_rng(seed)
    pts = []
    for j in range(rows):
        for i in range(cols):
            pts.append(((i + 0.5 + rng.uniform(-jitter, jitter) / 2) * n / cols,
                        (j + 0.5 + rng.uniform(-jitter, jitter) / 2) * n / rows))
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    f1 = np.full((n, n), 1e9, np.float32)
    f2 = np.full((n, n), 1e9, np.float32)
    cid = np.zeros((n, n), np.int32)
    for k, (px, py) in enumerate(pts):
        dx = wrapd(xx, px, n) * sx
        dy = wrapd(yy, py, n)
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < f1
        f2 = np.where(closer, f1, np.minimum(f2, d))
        cid = np.where(closer, k, cid)
        f1 = np.where(closer, d, f1)
    return cid, f1, f2 - f1, len(pts)


def per_cell(cid, count, seed, palette, jitter=0.08):
    rng = np.random.default_rng(seed)
    pick = rng.integers(0, len(palette), count)
    mul = 1 + rng.uniform(-jitter, jitter, count)
    cols = np.array([palette[i] for i in pick]) * mul[:, None]
    return cols[cid]


def dots(seed, count, rmin, rmax, n=N):
    """Máscara de pontinhos redondos (líquen, pedrinhas, buracos)."""
    rng = np.random.default_rng(seed)
    m = np.zeros((n, n))
    for _ in range(count):
        cx, cy, r = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(rmin, rmax)
        x0, x1 = int(cx - r - 1), int(cx + r + 2)
        y0, y1 = int(cy - r - 1), int(cy + r + 2)
        ys, xs = np.mgrid[y0:y1, x0:x1]
        d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2)
        v = np.clip(1 - d / r, 0, 1)
        m[ys % n, xs % n] = np.maximum(m[ys % n, xs % n], v)
    return m


def cracks(seed, count, lmin, lmax, horizontal=False, n=N):
    """Rachaduras finas (passeio aleatório). Devolve máscara 0–1."""
    rng = np.random.default_rng(seed)
    m = np.zeros((n, n))
    for _ in range(count):
        x, y = rng.uniform(0, n), rng.uniform(0, n)
        a = rng.uniform(-0.3, 0.3) if horizontal else rng.uniform(0, 2 * math.pi)
        for _ in range(int(rng.uniform(lmin, lmax))):
            a += rng.normal(0, 0.25)
            if horizontal:
                a = max(-0.5, min(0.5, a))
            x += math.cos(a)
            y += math.sin(a) * (0.35 if horizontal else 1)
            m[int(y) % n, int(x) % n] = 1
            if rng.random() < 0.02 and not horizontal:  # galhinho
                a += rng.choice([-1, 1]) * 0.9
    return m


def _blocks(n, row_h, wmin, wmax, seed, stagger=True, vary=0.0):
    """Blocos em fileiras. Devolve id, dx (dist. às laterais), y dentro da fileira (px, 0 = embaixo),
    altura da fileira de cada pixel, quantidade."""
    rng = np.random.default_rng(seed)
    rows = n // row_h
    hs = np.array([row_h * (1 + rng.uniform(-vary, vary)) for _ in range(rows)])
    hs = np.round(hs * n / hs.sum()).astype(int)
    hs[-1] += n - hs.sum()
    bid = np.zeros((n, n), dtype=int)
    dxm = np.zeros((n, n))
    ypos = np.zeros((n, n))
    hrow = np.zeros((n, n))
    x = np.arange(n)
    k = 0
    y0 = 0
    for r in range(rows):
        h = hs[r]
        widths = []
        while sum(widths) < n:
            widths.append(rng.integers(wmin, wmax))
        widths = np.array(widths, dtype=float) * n / sum(widths)
        bounds = np.concatenate([[0], np.cumsum(widths)])
        off = rng.integers(0, n) if stagger else 0
        xs = (x - off) % n
        idx = np.searchsorted(bounds, xs, side="right") - 1
        dx = np.minimum(xs - bounds[idx], bounds[idx + 1] - xs)
        bid[y0:y0 + h, :] = idx[None, :] + k
        dxm[y0:y0 + h, :] = dx[None, :]
        ypos[y0:y0 + h, :] = np.arange(h)[:, None]
        hrow[y0:y0 + h, :] = h
        k += len(widths)
        y0 += h
    return bid, dxm, ypos, hrow, k


# ---- texturas ------------------------------------------------------------------------------------
def pedra():
    """Alvenaria de pedras irregulares e abauladas, argamassa funda, musgo e líquen nas frestas."""
    cid, f1, edge, k = voronoi(8, 11, 201, sx=0.72)
    pal = [rgb(138, 136, 130), rgb(122, 120, 116), rgb(150, 144, 134), rgb(110, 110, 112), rgb(128, 122, 112),
           rgb(144, 140, 136), rgb(116, 112, 104), rgb(132, 130, 124)]
    col = per_cell(cid, k, 202, pal, 0.1)
    dome = smooth(2, 34, edge)
    h = dome * 1.0 + (fbm(24, 4, 203) - 0.5) * 0.35 * dome + (fbm(160, 2, 204) - 0.5) * 0.08
    shade = lit(h, 9.0)
    col *= (0.82 + 0.3 * fbm(48, 3, 205))[..., None]
    col *= (0.35 + 0.65 * np.clip(shade, 0, 1.15))[..., None]
    col *= (0.7 + 0.3 * smooth(3, 16, edge))[..., None]  # canto escuro junto da argamassa
    mortar = edge < 4.5
    mcol = rgb(86, 82, 74) * (0.75 + 0.4 * fbm(96, 2, 206))[..., None]
    col[mortar] = mcol[mortar]
    # musgo saindo das juntas e da base das pedras
    m = fbm(5, 4, 207)
    moss = np.clip((m - 0.55) / 0.1, 0, 1) * (1 - smooth(4, 26, edge)) * 0.95
    mh = fbm(200, 2, 208)
    mossc = rgb(88, 116, 44) * (0.65 + 0.55 * mh)[..., None]
    col = col * (1 - moss[..., None]) + mossc * moss[..., None]
    lich = dots(209, 160, 2, 6) * (edge > 6)
    col = col * (1 - 0.6 * lich[..., None]) + rgb(176, 172, 124) * (0.6 * lich[..., None])
    return col


def telhado():
    """Telhas de ardósia sobrepostas: borda de baixo lascada e arredondada, sombra da fileira de cima,
    manchas de chuva, líquen e musgo crescendo das frestas."""
    rh = N // ROOF_ROWS
    bid, dx, ypos, hrow, k = _blocks(N, rh, 56, 118, 301)
    pal = [rgb(82, 84, 88), rgb(70, 72, 76), rgb(92, 90, 88), rgb(100, 94, 86), rgb(96, 84, 76), rgb(64, 66, 70),
           rgb(86, 82, 78), rgb(76, 78, 82), rgb(104, 92, 80)]
    col = per_cell(bid, k, 302, pal, 0.07)
    rp = ypos / (hrow - 1)  # 0 = beira de baixo, 1 = em cima (embaixo da telha de cima)
    # recorte da beira de baixo: cantos redondos + lascas
    r = 11.0
    chip = fbm(64, 3, 303) * 7
    corner = (dx < r) & (ypos < r) & (np.hypot(r - dx, r - ypos) > r)
    rng = np.random.default_rng(310)
    drop = rng.uniform(0, 9, k)[bid]  # cada telha com a beira numa altura
    tilt = rng.uniform(-0.05, 0.05, k)[bid] * dx
    gap = corner | (ypos < chip - 3.5 + drop + tilt) | (dx < 2.2)
    ypos = np.maximum(ypos - drop, 0)
    # altura: a telha engrossa para baixo e tem chanfro nas laterais
    h = (1 - rp) * 0.7 + smooth(0, 6, dx) * 0.4 + (fbm(90, 3, 304) - 0.5) * 0.12
    shade = lit(h, 5.0)
    col *= (0.86 + 0.24 * fbm(70, 3, 305))[..., None]
    streak = fbm(10, 4, 306, stretch=0.25)  # escorridos verticais
    col *= (0.86 + 0.2 * streak)[..., None]
    col *= (0.5 + 0.6 * np.clip(shade, 0, 1.2))[..., None]
    shadow = smooth(0.62, 1.0, rp) * 0.55  # sombra projetada pela fileira de cima
    col *= (1 - shadow)[..., None]
    lip = smooth(5, 0, ypos) * (~gap) * 0.22  # beira clara
    col += lip[..., None]
    col[gap] = rgb(28, 26, 28)
    # líquen e musgo
    lich = dots(307, 260, 2, 7) * (~gap)
    col = col * (1 - 0.55 * lich[..., None]) + rgb(178, 176, 118) * (0.55 * lich[..., None])
    m = fbm(6, 4, 308)
    near_gap = 1 - smooth(2, 26, np.minimum(dx, ypos))
    moss = np.clip((m - 0.6) / 0.09, 0, 1) * np.clip(near_gap * 1.3 + 0.05, 0, 1) * (0.6 + 0.4 * fbm(40, 3, 311))
    mh = fbm(180, 3, 309)
    mshade = lit(mh, 12.0)
    mossc = rgb(92, 126, 44) * (0.55 + 0.45 * mshade)[..., None] * (0.8 + 0.4 * mh)[..., None]
    col = col * (1 - moss[..., None]) + mossc * moss[..., None]
    return col


def reboco():
    """Reboco de cal creme: manchas, grão, passadas de colher, buraquinhos e rachaduras finas."""
    base = rgb(212, 190, 148)
    col = base * (0.88 + 0.14 * fbm(4, 4, 401))[..., None]
    col *= (0.95 + 0.08 * fbm(40, 3, 402, stretch=3.0))[..., None]  # passadas de colher
    grain = fbm(300, 2, 403)
    col *= (0.96 + 0.07 * grain)[..., None]
    stain = np.clip((fbm(3, 4, 404) - 0.55) / 0.25, 0, 1) * 0.16
    col *= (1 - stain)[..., None]
    drip = np.clip((fbm(14, 3, 405, stretch=0.15) - 0.62) / 0.15, 0, 1) * 0.1
    col *= (1 - drip)[..., None]
    pits = dots(406, 220, 1, 3)
    col *= (1 - 0.25 * pits)[..., None]
    cr = cracks(407, 14, 60, 220)
    crs = np.maximum(cr, 0.5 * np.roll(cr, 1, 1))
    col *= (1 - 0.42 * crs)[..., None]
    col += (0.06 * np.roll(cr, -1, 0))[..., None]
    h = fbm(60, 3, 408) * 0.6 + grain * 0.15
    col *= (0.88 + 0.14 * lit(h, 3.0))[..., None]
    return col


def _wood(base, seed, rings, plank_h=None, nails=False):
    """Madeira com veio ao longo de u: anéis deformados, nós, rachaduras. plank_h = tábuas."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    warp = fbm(3, 4, seed, stretch=6.0) * 3.0
    rng = np.random.default_rng(seed + 1)
    knots = np.zeros((N, N), np.float32)
    for _ in range(9):
        kx, ky = rng.uniform(0, N), rng.uniform(0, N)
        ddx, ddy = wrapd(x, kx), wrapd(y, ky)
        g = np.exp(-(ddx * ddx / 900 + ddy * ddy / 120))
        knots += g
        warp += g * rng.uniform(0.8, 1.6) * np.sign(ddy + 0.01)
    yy = y / N
    tone_shift = np.zeros((N, N))
    seam = np.zeros((N, N), bool)
    if plank_h:
        # tábuas de largura variada, cada uma com tom e veio deslocado; emendas de topo
        edges = [0]
        while edges[-1] < N:
            edges.append(edges[-1] + int(rng.uniform(0.7, 1.3) * plank_h))
        edges = np.array(edges, float) * N / edges[-1]
        idx = np.searchsorted(edges, y[:, 0], side="right") - 1
        within = y[:, 0] - edges[idx]
        ph = edges[idx + 1] - edges[idx]
        tones = rng.uniform(-0.12, 0.12, len(edges))
        offs = rng.uniform(0, 10, len(edges))
        tone_shift = tones[idx][:, None] * np.ones((1, N))
        warp += offs[idx][:, None]
        seam = (np.minimum(within, ph - within) < 2.5)[:, None] * np.ones((1, N), bool)
        bev = smooth(0, 6, np.minimum(within, ph - within))[:, None] * np.ones((1, N))
        # emendas de topo
        for i in range(len(edges) - 1):
            jx = rng.uniform(0, N)
            band = (y[:, 0] >= edges[i]) & (y[:, 0] < edges[i + 1])
            seam[band, :] |= (np.abs(wrapd(np.arange(N), jx)) < 1.5)[None, :]
        if nails:
            nail = np.zeros((N, N))
            for i in range(len(edges) - 1):
                cy = (edges[i] + edges[i + 1]) / 2
                for nx in rng.uniform(0, N, 3):
                    ddx, ddy = wrapd(x, nx), y - cy
                    nail = np.maximum(nail, np.clip(1 - np.sqrt(ddx * ddx + ddy * ddy) / 3.2, 0, 1))
    else:
        bev = np.ones((N, N))
    stripes = 0.5 + 0.5 * np.sin((yy * rings + warp) * 2 * math.pi)
    fine = fbm(220, 2, seed + 2, stretch=8.0)
    h = stripes * 0.35 + fine * 0.3 + bev * 0.6
    col = base * (1 - 0.22 * stripes ** 2 - 0.1 * fine)[..., None]
    col *= (1 + tone_shift)[..., None]
    col *= (0.85 + 0.25 * fbm(6, 3, seed + 3, stretch=4.0))[..., None]
    col *= (1 - 0.35 * np.clip(knots, 0, 1))[..., None]
    cr = cracks(seed + 4, 18, 80, 260, horizontal=True)
    col *= (1 - 0.5 * cr)[..., None]
    col *= (0.78 + 0.3 * lit(h, 3.0))[..., None]
    col[seam] *= 0.35
    if plank_h and nails:
        col = col * (1 - nail[..., None]) + rgb(58, 56, 54) * nail[..., None]
        col += (0.25 * np.clip(nail - 0.6, 0, 1))[..., None]
    return col


def madeira():
    """Vigas escuras (enxaimel, postes, beirais)."""
    return _wood(rgb(108, 70, 42), 501, 26.0)


def tabuas():
    """Tábuas com pregos (portas, bancos, telheiros, caixotes, sacada)."""
    return _wood(rgb(146, 104, 64), 601, 44.0, plank_h=118, nails=True)


def calcamento():
    """Lajes grandes do chão com grama e terra nas juntas."""
    cid, f1, edge, k = voronoi(4, 4, 701, sx=0.9)
    pal = [rgb(152, 150, 142), rgb(136, 136, 132), rgb(162, 156, 144), rgb(126, 128, 126), rgb(146, 140, 130)]
    col = per_cell(cid, k, 702, pal, 0.07)
    slab = smooth(3, 20, edge)
    h = slab + (fbm(30, 4, 703) - 0.5) * 0.25
    col *= (0.84 + 0.3 * fbm(60, 3, 704))[..., None]
    col *= (0.45 + 0.6 * np.clip(lit(h, 6.0), 0, 1.15))[..., None]
    joint = edge < 7
    grass = rgb(86, 112, 46) * (0.7 + 0.5 * fbm(120, 2, 705))[..., None]
    dirt = rgb(104, 82, 58) * (0.8 + 0.3 * fbm(90, 2, 706))[..., None]
    jm = fbm(8, 3, 707) > 0.5
    fill = np.where(jm[..., None], grass, dirt)
    col[joint] = fill[joint]
    cr = cracks(708, 10, 40, 140) * (edge > 8)
    col *= (1 - 0.4 * cr)[..., None]
    return col


def terra():
    """Terra batida com pedrinhas e tufos de grama."""
    col = rgb(116, 88, 60) * (0.78 + 0.32 * fbm(10, 4, 801))[..., None]
    col *= (0.92 + 0.12 * fbm(160, 2, 802))[..., None]
    peb = dots(803, 700, 2, 6)
    h = peb + fbm(40, 3, 804) * 0.3
    col = col * (1 - 0.6 * np.clip(peb * 2, 0, 1)[..., None]) + rgb(150, 140, 126) * (0.6 * np.clip(peb * 2, 0, 1))[..., None]
    col *= (0.75 + 0.3 * lit(h, 5.0))[..., None]
    # tufos de grama: riscos verdes subindo
    g = fbm(6, 4, 805)
    tuft = np.clip((g - 0.52) / 0.08, 0, 1)
    blades = fbm(200, 2, 806, stretch=0.12)
    gm = tuft * np.clip((blades - 0.45) / 0.15, 0, 1)
    gcol = rgb(98, 132, 52) * (0.6 + 0.6 * blades)[..., None]
    return col * (1 - gm[..., None]) + gcol * gm[..., None]


def musgo():
    """Musgo/hera fofo com volume."""
    h = fbm(40, 5, 901)
    shade = lit(h, 14.0)
    col = rgb(84, 118, 42) * (0.5 + 0.55 * shade)[..., None]
    col += rgb(40, 36, 0) * np.clip((h - 0.6) * 3, 0, 1)[..., None]
    return col


def ferro():
    col = rgb(54, 52, 52) * (0.78 + 0.35 * fbm(40, 3, 951))[..., None]
    rust = np.clip((fbm(8, 4, 952) - 0.6) / 0.15, 0, 1) * 0.7
    return col * (1 - rust[..., None]) + rgb(110, 62, 36) * rust[..., None]


def flores():
    """Folhagem com flores (floreiras e vasos)."""
    h = fbm(30, 4, 1001)
    col = rgb(62, 104, 40) * (0.45 + 0.6 * lit(h, 10.0))[..., None]
    rng = np.random.default_rng(1002)
    for c in (rgb(214, 60, 66), rgb(238, 140, 176), rgb(244, 214, 92), rgb(236, 236, 240)):
        m = dots(int(rng.integers(0, 1 << 30)), 36, 12, 20)
        core = np.clip(m * 2, 0, 1)
        col = col * (1 - core[..., None]) + c * (0.7 + 0.3 * m)[..., None] * core[..., None]
    return col


def ervas():
    """Ramos de ervas secas penduradas: fios verde-oliva e marrons na vertical."""
    s = fbm(200, 2, 1101, stretch=0.06)
    col = rgb(110, 118, 58) * (0.5 + 0.7 * s)[..., None]
    col = col * (1 - 0.4 * fbm(20, 3, 1102)[..., None]) + rgb(120, 90, 50) * (0.4 * fbm(20, 3, 1102)[..., None])
    return col


def agua():
    """Água parada do cocho: escura, com reflexo do céu e ondinhas."""
    h = fbm(12, 4, 1301, stretch=2.0)
    col = rgb(46, 74, 82) * (0.75 + 0.4 * h)[..., None]
    rip = 0.5 + 0.5 * np.sin(fbm(6, 3, 1302) * 40)
    col += rgb(70, 90, 96) * (np.clip(rip - 0.8, 0, 1) * 2.5)[..., None]
    return col


def carvao():
    """Pedaços de carvão: pretos, com faces brilhantes."""
    cid, f1, edge, k = voronoi(14, 14, 1401, sx=1.0)
    col = per_cell(cid, k, 1402, [rgb(30, 30, 32), rgb(40, 38, 40), rgb(24, 24, 26), rgb(48, 46, 50)], 0.15)
    h = smooth(1, 14, edge) + (fbm(60, 3, 1403) - 0.5) * 0.3
    col *= (0.5 + 0.9 * np.clip(lit(h, 10.0), 0, 1.3))[..., None]
    col[edge < 1.5] = rgb(12, 12, 12)
    return col


def brasa():
    """Carvão em brasa: rachaduras incandescentes entre pedaços escuros."""
    cid, f1, edge, k = voronoi(10, 10, 1501, sx=1.0)
    glow = 1 - smooth(1, 9, edge)
    hot = fbm(8, 3, 1502)
    base = rgb(60, 20, 10) * (0.6 + 0.6 * hot)[..., None]
    col = base * (1 - glow[..., None]) + (rgb(255, 150, 50) * (0.8 + 0.3 * hot)[..., None]) * glow[..., None]
    return col


def janela(n=512):
    """Janela de vidro com caixilhos de chumbo em grade, reflexo e moldura (UV 0–1 na face)."""
    y, x = np.mgrid[0:n, 0:n] / n
    glass = rgb(36, 50, 70) + (rgb(110, 136, 160) - rgb(36, 50, 70)) * (np.clip(1.25 - (x + y * 0.8), 0, 1) ** 2)[..., None]
    glass = glass * (0.9 + 0.2 * np.random.default_rng(1201).random((n, n)))[..., None] ** 0.1
    col = glass.copy()
    lead = (np.abs(((x - 0.1) * 6) % 1 - 0.5) > 0.47) | (np.abs(((y - 0.1) * 5) % 1 - 0.5) > 0.47)
    col[lead] = rgb(46, 46, 50)
    wood = (x < 0.08) | (x > 0.92) | (y < 0.08) | (y > 0.92) | (np.abs(x - 0.5) < 0.035) | (np.abs(y - 0.55) < 0.03)
    col[wood] = rgb(92, 60, 36) * 1.0
    edge = ((x < 0.08) | (x > 0.92) | (y < 0.08) | (y > 0.92))
    col[edge & (y > 0.9)] *= 1.15
    return col


def lenha(n=512):
    """Topo das toras: anéis, rachaduras radiais e casca (UV radial 0–1)."""
    y, x = np.mgrid[0:n, 0:n] / n
    dx, dy = x - 0.5, y - 0.5
    r = np.sqrt(dx * dx + dy * dy) * 2
    a = np.arctan2(dy, dx)
    rings = 0.5 + 0.5 * np.sin(r * 44 + np.sin(a * 3) * 0.6)
    col = rgb(206, 158, 100) * (0.8 + 0.2 * rings)[..., None]
    col *= (1 - 0.25 * r)[..., None]
    crack = (np.abs(np.sin(a * 2.5 + 0.7)) < 0.04) & (r > 0.15) & (r < 0.8)
    col[crack] *= 0.5
    col[r > 0.84] = rgb(78, 52, 32)
    return col


def vidro_luz(n=128):
    y, x = np.mgrid[0:n, 0:n] / n
    g = np.clip(1 - np.sqrt((x - 0.5) ** 2 + (y - 0.5) ** 2) * 1.6, 0, 1)
    return rgb(255, 196, 96) * (0.7 + 0.3 * g)[..., None] + rgb(255, 240, 200) * (g ** 3)[..., None] * 0.3


TEXTURES = {
    "Telhado": telhado, "Pedra": pedra, "Calcamento": calcamento, "Reboco": reboco, "Madeira": madeira,
    "Tabuas": tabuas, "Terra": terra, "Musgo": musgo, "Ferro": ferro, "Flores": flores, "Ervas": ervas,
    "Janela": janela, "Lenha": lenha, "Luz": vidro_luz, "Agua": agua, "Carvao": carvao, "Brasa": brasa,
}


def save_png(col, path):
    import bpy

    h, w, _ = col.shape
    img = bpy.data.images.new(os.path.basename(path)[:-4], w, h, alpha=False)
    px = np.ones((h, w, 4), dtype=np.float32)
    px[..., :3] = np.clip(col, 0, 1)  # imagem de 8 bits: valores gravados como estão (sRGB)
    img.colorspace_settings.name = "sRGB"
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def make_all(folder, only=None):
    os.makedirs(folder, exist_ok=True)
    out = {}
    for name, fn in TEXTURES.items():
        path = os.path.join(folder, name + ".png")
        if only is None or name in only:
            save_png(fn(), path)
        out[name] = path
    return out


# texturas da igreja e de pedra lavrada (arquivo à parte para este não crescer demais)
from vila_tex_igreja import EXTRA as _EXTRA  # noqa: E402

TEXTURES.update(_EXTRA)

from vila_tex_biblioteca import EXTRA as _EXTRA_B  # noqa: E402

TEXTURES.update(_EXTRA_B)

from vila_tex_guilda import EXTRA as _EXTRA_G  # noqa: E402

TEXTURES.update(_EXTRA_G)

from vila_tex_torre import EXTRA as _EXTRA_T  # noqa: E402

TEXTURES.update(_EXTRA_T)

from vila_tex_praca import EXTRA as _EXTRA_P  # noqa: E402

TEXTURES.update(_EXTRA_P)

from vila_tex_ponte import EXTRA as _EXTRA_PO  # noqa: E402

TEXTURES.update(_EXTRA_PO)

from vila_tex_ruinas import EXTRA as _EXTRA_RU  # noqa: E402

TEXTURES.update(_EXTRA_RU)
