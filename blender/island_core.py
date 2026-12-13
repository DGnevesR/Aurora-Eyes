"""
island_core — geometria do mapa da Ilha Celeste (Olhos de Aurora), seguindo a imagem de referência.

Coordenadas de entrada: pixels da imagem de referência (1344x756). Saída: studs (1 unidade = 1 stud),
X = leste, Y = norte, Z = cima. Tudo aqui é dado + funções puras (numpy); quem cria os objetos
do Blender é build_island.py.
"""
import math
import numpy as np

S = 4.0  # studs por pixel da imagem
CELL = 12.0  # tamanho da célula da malha do terreno (studs)
SEA_Z = -4.0  # nível da água dos rios


def W(px, py):
    """pixel da imagem → (x, y) em studs"""
    return ((px - 480.0) * S, -(py - 390.0) * S)


def WP(points):
    return [W(*p) for p in points]


# ---------------------------------------------------------------------------
# Contorno da ilha (pixels) — suavizado com Chaikin
# ---------------------------------------------------------------------------
OUTLINE_PX = [
    (70, 350), (110, 270), (170, 215), (240, 170), (290, 120), (340, 115), (410, 170), (470, 215),
    (540, 225), (580, 185), (620, 160), (690, 185), (740, 235), (760, 290), (850, 310), (905, 385),
    (870, 450), (790, 510), (720, 540), (660, 570), (620, 640), (560, 690), (490, 705), (430, 690),
    (380, 640), (300, 590), (235, 540), (150, 470), (75, 400),
]


def chaikin(pts, n=3):
    for _ in range(n):
        out = []
        for i in range(len(pts)):
            a = pts[i]
            b = pts[(i + 1) % len(pts)]
            out.append((0.75 * a[0] + 0.25 * b[0], 0.75 * a[1] + 0.25 * b[1]))
            out.append((0.25 * a[0] + 0.75 * b[0], 0.25 * a[1] + 0.75 * b[1]))
        pts = out
    return pts


OUTLINE = WP(chaikin(OUTLINE_PX, 3))

# ---------------------------------------------------------------------------
# Regiões (centro em px, raio em px) — as 7 da imagem
# ---------------------------------------------------------------------------
REGIONS = {
    "TorreBiblioteca": dict(c=(175, 385), r=105),   # esquerda: torre + biblioteca + vila
    "PostoGuilda": dict(c=(300, 215), r=110),       # acima: montanhas + posto da guilda
    "Centro": dict(c=(485, 330), r=85),             # meio: terreno plano (reservado)
    "Yggdrasil": dict(c=(645, 235), r=85),          # cima/direita: a grande árvore
    "VilasRuina": dict(c=(645, 420), r=110),        # direita: duas vilas + construção destruída
    "MontanhaCachoeira": dict(c=(815, 330), r=72),  # extrema direita: montanhas + cachoeira
    "RuinasAncestrais": dict(c=(385, 500), r=100),  # embaixo: ruínas ancestrais
}

# Estradas (pixels). As pontes nascem onde elas cruzam os rios (build_props.build_bridges).
# Os rios ficam em rivers.py.
ROADS_PX = [
    [(205, 380), (255, 325), (310, 262)],                       # vila da torre → posto da guilda
    [(205, 390), (250, 430), (290, 440), (345, 475), (385, 500)],   # vila da torre → ruínas
    [(310, 262), (360, 270), (418, 272), (470, 320), (485, 330)],   # guilda → centro
    [(485, 330), (520, 290), (548, 278), (600, 250), (645, 240)],   # centro → Yggdrasil
    [(485, 330), (528, 385), (590, 392), (640, 420), (680, 450), (735, 445)],  # centro → vilas → ruína
    [(485, 330), (470, 380), (462, 436), (420, 470), (385, 500)],   # centro → ruínas
    [(385, 500), (460, 500), (540, 482), (600, 470), (640, 440)],   # ruínas → vilas
    [(645, 240), (668, 352), (640, 420)],                       # Yggdrasil → vilas
    [(735, 445), (770, 384), (800, 350)],                       # ruína → montanha
]

# Pontos de construção (px, tipo, rotação em graus)
SITES = {
    "torre": (140, 300),
    "biblioteca": (150, 352),
    "vila_esq": [(200, 385), (225, 400), (185, 420), (232, 372), (205, 428), (165, 395)],
    "guilda": (312, 258),
    "vila_a": [(598, 385), (585, 405), (612, 408), (575, 380), (620, 380), (600, 425)],
    "vila_b": [(668, 452), (690, 470), (648, 462), (680, 432), (655, 485), (700, 445)],
    "ruina_pedra": (738, 440),
    "ruinas_ancestrais": (385, 500),
    "yggdrasil": (645, 232),
    "farol": (485, 330),  # só marcador do centro (nada construído lá)
    "inicio": (225, 345),  # praça de nascimento + pátio de treino (sem árvores)
}


# ---------------------------------------------------------------------------
# Matemática de apoio
# ---------------------------------------------------------------------------
def smooth(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def make_noise(seed, size=256):
    r = np.random.default_rng(seed).random((size, size))

    def n(x, y):
        xi = np.floor(x).astype(int)
        yi = np.floor(y).astype(int)
        xf = x - xi
        yf = y - yi
        u = xf * xf * (3 - 2 * xf)
        v = yf * yf * (3 - 2 * yf)
        a = r[xi % size, yi % size]
        b = r[(xi + 1) % size, yi % size]
        c = r[xi % size, (yi + 1) % size]
        d = r[(xi + 1) % size, (yi + 1) % size]
        return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v

    return n


_N1 = make_noise(11)
_N2 = make_noise(23)
_N3 = make_noise(37)


def fbm(x, y, freq, octaves=4, noise=_N1):
    total = 0.0
    amp = 1.0
    norm = 0.0
    f = freq
    for _ in range(octaves):
        total = total + amp * noise(x * f + 17.3, y * f + 5.1)
        norm += amp
        amp *= 0.5
        f *= 2.0
    return total / norm


def ridged(x, y, freq, octaves=4):
    total = 0.0
    amp = 1.0
    norm = 0.0
    f = freq
    for _ in range(octaves):
        n = 1.0 - np.abs(2.0 * _N2(x * f + 3.7, y * f + 9.2) - 1.0)
        total = total + amp * n * n
        norm += amp
        amp *= 0.5
        f *= 2.0
    return total / norm


def dist_to_polyline(X, Y, pts):
    """distância (studs) de cada ponto (X,Y) até a polilinha pts [(x,y)...]"""
    best = np.full(X.shape, 1e9)
    for i in range(len(pts) - 1):
        ax, ay = pts[i]
        bx, by = pts[i + 1]
        dx, dy = bx - ax, by - ay
        L2 = dx * dx + dy * dy
        t = np.clip(((X - ax) * dx + (Y - ay) * dy) / L2, 0.0, 1.0) if L2 > 0 else 0.0
        px = ax + t * dx
        py = ay + t * dy
        best = np.minimum(best, np.hypot(X - px, Y - py))
    return best


def densify(pts, step=20.0):
    """amostra a polilinha em passos de ~step studs e suaviza (Catmull-Rom simples via Chaikin aberto)"""
    out = [pts[0]]
    for _ in range(2):
        new = [pts[0]]
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            new.append((0.75 * a[0] + 0.25 * b[0], 0.75 * a[1] + 0.25 * b[1]))
            new.append((0.25 * a[0] + 0.75 * b[0], 0.25 * a[1] + 0.75 * b[1]))
        new.append(pts[-1])
        pts = new
    res = [pts[0]]
    for i in range(1, len(pts)):
        a, b = res[-1], pts[i]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = int(d // step)
        for k in range(1, n + 1):
            t = k * step / d
            res.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        if n == 0 or d - n * step > step * 0.3:
            res.append(b)
    return res


def point_in_poly(X, Y, poly):
    inside = np.zeros(X.shape, dtype=bool)
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        cond = ((yi > Y) != (yj > Y)) & (X < (xj - xi) * (Y - yi) / (yj - yi + 1e-12) + xi)
        inside ^= cond
        j = i
    return inside


# ---------------------------------------------------------------------------
# Campos do terreno
# ---------------------------------------------------------------------------
class Island:
    def __init__(self):
        xs = [p[0] for p in OUTLINE]
        ys = [p[1] for p in OUTLINE]
        self.x0 = math.floor((min(xs) - 60) / CELL) * CELL
        self.y0 = math.floor((min(ys) - 60) / CELL) * CELL
        self.nx = int((max(xs) + 60 - self.x0) / CELL) + 1
        self.ny = int((max(ys) + 60 - self.y0) / CELL) + 1
        gx = self.x0 + np.arange(self.nx) * CELL
        gy = self.y0 + np.arange(self.ny) * CELL
        self.X, self.Y = np.meshgrid(gx, gy)  # shape (ny, nx)
        self.rivers = {}  # preenchido em _build (rivers.py)
        self.roads = [densify(WP(r)) for r in ROADS_PX]
        self._build()

    # --- distância assinada à borda (positivo = dentro) -------------------
    def _signed_dist(self):
        X, Y = self.X, self.Y
        d = dist_to_polyline(X, Y, OUTLINE + [OUTLINE[0]])
        inside = point_in_poly(X, Y, OUTLINE)
        sd = np.where(inside, d, -d)
        # borda irregular
        sd = sd + 38.0 * (fbm(X, Y, 1 / 160.0, 3, _N3) - 0.5)
        return sd

    def _region_w(self, name, scale=1.0):
        c = REGIONS[name]["c"]
        r = REGIONS[name]["r"] * S * scale
        cx, cy = W(*c)
        return smooth(1.0 - np.hypot(self.X - cx, self.Y - cy) / r)

    def _build(self):
        X, Y = self.X, self.Y
        self.sd = self._signed_dist()
        self.inside = self.sd > 0

        wG = self._region_w("PostoGuilda")
        wC = self._region_w("Centro")
        wY = self._region_w("Yggdrasil")
        wV = self._region_w("VilasRuina")
        wM = self._region_w("MontanhaCachoeira")
        wL = self._region_w("TorreBiblioteca")
        wR = self._region_w("RuinasAncestrais")

        base = 7.0 * fbm(X, Y, 1 / 380.0, 3, _N1)
        H = base.copy()
        # montanhas do posto da guilda
        core = smooth(wG * 1.7)
        H += core * (80.0 + 380.0 * ridged(X, Y, 1 / 210.0, 5))
        # montanhas da cachoeira (mais altas e abruptas)
        coreM = smooth(wM * 1.5)
        H += coreM * (140.0 + 430.0 * ridged(X + 400, Y - 150, 1 / 200.0, 5))
        # colina da Yggdrasil
        H += 34.0 * smooth(wY * 1.3) + 6.0 * fbm(X, Y, 1 / 120.0, 3) * wY
        # esquerda: colinas suaves + colina da torre
        H += 16.0 * wL * fbm(X, Y, 1 / 200.0, 3, _N2)
        tx, ty = W(*SITES["torre"])
        H += 34.0 * smooth(1.0 - np.hypot(X - tx, Y - ty) / 160.0)
        # vilas e ruínas: ondulado leve
        H += 11.0 * wV * fbm(X, Y, 1 / 170.0, 3, _N3)
        H += 14.0 * wR * fbm(X, Y, 1 / 150.0, 3, _N2)
        # centro: terreno plano
        H = H * (1.0 - smooth(wC * 2.2))
        H = H * 1.0

        # sítios de construção: aplana em um "pad"
        pads = []
        for key in ("biblioteca", "guilda", "ruina_pedra", "ruinas_ancestrais", "yggdrasil"):
            pads.append((SITES[key], 80.0 if key != "yggdrasil" else 150.0))
        pads.append((SITES["torre"], 55.0))
        pads.append((SITES["inicio"], 110.0))
        for key in ("vila_esq", "vila_a", "vila_b"):
            pts = SITES[key]
            cx = sum(p[0] for p in pts) / len(pts)
            cy = sum(p[1] for p in pts) / len(pts)
            pads.append(((cx, cy), 120.0))
        self.pads = []
        for (px, py), rad in pads:
            wx, wy = W(px, py)
            h0 = float(np.interp(wx, X[0], np.array([np.interp(wy, Y[:, 0], H[:, i]) for i in range(self.nx)])))
            k = smooth(1.35 - np.hypot(X - wx, Y - wy) / rad)
            H = H * (1 - k) + h0 * k
            self.pads.append((wx, wy, h0, rad))

        # rios: rede em árvore com meandros, largura variável e nível em degraus (rivers.py)
        import importlib, rivers as _rv
        importlib.reload(_rv)
        self.network = _rv.build_network(W, _N3)
        self.rivers = {r.name: [tuple(p) for p in r.P] for r in self.network}
        H, self.river_d, self.sand = _rv.carve(H, X, Y, self.network)

        # estradas: distância (para o material de caminho)
        self.road_d = np.full(X.shape, 1e9)
        for pts in self.roads:
            self.road_d = np.minimum(self.road_d, dist_to_polyline(X, Y, pts))

        self.H = H

    # --- consultas --------------------------------------------------------
    def height(self, x, y):
        fx = (x - self.x0) / CELL
        fy = (y - self.y0) / CELL
        i = int(np.clip(math.floor(fx), 0, self.nx - 2))
        j = int(np.clip(math.floor(fy), 0, self.ny - 2))
        u = fx - i
        v = fy - j
        h = self.H
        return float(
            (h[j, i] * (1 - u) + h[j, i + 1] * u) * (1 - v) + (h[j + 1, i] * (1 - u) + h[j + 1, i + 1] * u) * v
        )

    def sample(self, field, x, y):
        fx = (x - self.x0) / CELL
        fy = (y - self.y0) / CELL
        i = int(np.clip(round(fx), 0, self.nx - 1))
        j = int(np.clip(round(fy), 0, self.ny - 1))
        return float(field[j, i])

    def slope(self, x, y):
        e = CELL
        hx = (self.height(x + e, y) - self.height(x - e, y)) / (2 * e)
        hy = (self.height(x, y + e) - self.height(x, y - e)) / (2 * e)
        return math.hypot(hx, hy)

    def region_at(self, x, y):
        best, bd = None, 1e9
        for name, r in REGIONS.items():
            cx, cy = W(*r["c"])
            d = math.hypot(x - cx, y - cy) / (r["r"] * S)
            if d < bd:
                best, bd = name, d
        return best, bd
