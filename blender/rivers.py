"""
rivers — rede de rios da Ilha Celeste, no formato de árvore (afluentes só se juntam, nunca se dividem).

Cada rio nasce numa fonte (lago/nascente) com um nível de água alto e desce em degraus até a foz
(cachoeira na borda da ilha ou o encontro com o rio principal). O traçado recebe meandros (curvas
que alternam de lado) e a largura varia: mais estreito nas corredeiras, mais largo nas curvas e poços.
"""
import math
import numpy as np

# Nível da água na foz que cai da borda
MOUTH_Z = -6.0

# Ordem importa: rios principais antes dos afluentes (o afluente lê o nível do principal no encontro)
# pts em pixels da imagem; w = largura base (studs); src = nível da água na fonte;
# lake = raio do lago/poço da nascente (studs); join = rio em que deságua; steps = degraus (corredeiras)
NETWORK = [
    dict(name="RioDaGuilda", w=44, src=118.0, lake=46, falls=True, steps=[0.12, 0.22, 0.55],
         pts=[(352, 232), (372, 278), (405, 322), (402, 382), (350, 428), (278, 452), (224, 490), (176, 532)]),
    dict(name="RioDaTorre", w=30, src=36.0, lake=30, join="RioDaGuilda", steps=[0.45],
         pts=[(206, 258), (238, 300), (268, 352), (300, 405), (338, 430)]),
    dict(name="RioDaArvore", w=46, src=40.0, lake=58, falls=True, steps=[0.3, 0.7],
         pts=[(592, 268), (552, 300), (540, 350), (527, 405), (530, 458), (566, 505), (612, 552), (650, 620)]),
    dict(name="RiachoDoCentro", w=26, src=14.0, lake=36, join="RioDaArvore", steps=[],
         pts=[(432, 408), (468, 432), (505, 448), (531, 460)]),
    dict(name="RioDoLeste", w=34, src=30.0, lake=0, join="RioDaArvore", steps=[0.25],
         pts=[(706, 192), (726, 254), (713, 306), (676, 346), (616, 362), (542, 362)]),
    dict(name="RioDaMontanha", w=38, src=205.0, lake=40, falls=True, steps=[0.08, 0.16, 0.26, 0.6],
         pts=[(800, 318), (782, 352), (772, 400), (770, 445), (782, 490), (806, 542)]),
    dict(name="QuedaDoLeste", w=30, src=150.0, lake=0, falls=True, steps=[0.3],
         pts=[(842, 318), (868, 340), (906, 372)]),
]


def _smooth(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _resample(pts, step):
    """polilinha suavizada (Chaikin) e reamostrada a cada ~step"""
    for _ in range(3):
        new = [pts[0]]
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            new.append((0.75 * a[0] + 0.25 * b[0], 0.75 * a[1] + 0.25 * b[1]))
            new.append((0.25 * a[0] + 0.75 * b[0], 0.25 * a[1] + 0.75 * b[1]))
        new.append(pts[-1])
        pts = new
    P = np.array(pts, dtype=float)
    seg = np.hypot(*(P[1:] - P[:-1]).T)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    total = s[-1]
    n = max(2, int(total / step) + 1)
    t = np.linspace(0, total, n)
    x = np.interp(t, s, P[:, 0])
    y = np.interp(t, s, P[:, 1])
    return np.stack([x, y], axis=1), t


class River:
    def __init__(self, spec, W, by_name, noise, step=8.0):
        self.name = spec["name"]
        self.spec = spec
        self.falls = spec.get("falls", False)
        self.join = spec.get("join")
        self.lake = spec.get("lake", 0)
        base = [W(*p) for p in spec["pts"]]
        P, s = _resample(base, step)
        L = s[-1]
        # normais
        d = np.gradient(P, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
        nrm = np.stack([-d[:, 1], d[:, 0]], axis=1)
        w0 = spec["w"]
        # meandros: onda que alterna de lado, com amplitude variando ao longo do rio
        lam = 9.5 * w0
        phase = (hash(self.name) % 628) / 100.0
        amp = w0 * (0.55 + 0.6 * noise(s / (lam * 1.7) + phase, phase))
        taper = _smooth(s / (2.5 * w0)) * _smooth((L - s) / (2.5 * w0))
        off = amp * taper * np.sin(2 * math.pi * s / lam + phase)
        P = P + nrm * off[:, None]
        # reamostra de novo depois do deslocamento
        P, s = _resample([tuple(p) for p in P], step)
        d = np.gradient(P, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
        self.P, self.s, self.dir = P, s, d
        self.nrm = np.stack([-d[:, 1], d[:, 0]], axis=1)
        L = s[-1]
        t = s / L
        # nível da água: descida suave + degraus (corredeiras/quedas)
        if self.join and self.join in by_name:
            end = by_name[self.join].level_at(P[-1, 0], P[-1, 1])
        else:
            end = MOUTH_Z
        src = max(spec["src"], end + 2.0)
        steps = spec.get("steps", [])
        f = 0.3 * t
        for c in steps:
            f = f + (0.7 / max(len(steps), 1)) * _smooth((t - c) / 0.05 + 0.5)
        if not steps:
            f = t
        self.level = src - (src - end) * np.clip(f, 0, 1)
        slope = np.abs(np.gradient(self.level, s))
        self.slope = slope
        # largura: mais larga nas curvas e nos trechos planos, estreita nas corredeiras
        curv = np.abs(np.gradient(np.arctan2(d[:, 1], d[:, 0]), s))
        curv = np.minimum(curv * w0 * 2.0, 1.0)
        wv = w0 * (0.8 + 0.35 * noise(s / 90.0 + 3.1, phase + 1.0) + 0.25 * curv - 0.35 * np.clip(slope * 3, 0, 1))
        wv = wv * (1.0 - 0.45 * _smooth(1.0 - s / (1.5 * w0)))  # nasce mais estreito
        self.width = np.maximum(wv, w0 * 0.45)

    def level_at(self, x, y):
        i = int(np.argmin(np.hypot(self.P[:, 0] - x, self.P[:, 1] - y)))
        return float(self.level[i])

    def nearest(self, X, Y, chunk=4000):
        """para cada ponto: distância ao eixo, índice da amostra mais próxima"""
        flatX, flatY = X.ravel(), Y.ravel()
        dist = np.empty(flatX.shape)
        idx = np.empty(flatX.shape, dtype=int)
        px, py = self.P[:, 0], self.P[:, 1]
        for a in range(0, flatX.size, chunk):
            dx = flatX[a:a + chunk, None] - px[None, :]
            dy = flatY[a:a + chunk, None] - py[None, :]
            dd = dx * dx + dy * dy
            k = np.argmin(dd, axis=1)
            idx[a:a + chunk] = k
            dist[a:a + chunk] = np.sqrt(dd[np.arange(k.size), k])
        return dist.reshape(X.shape), idx.reshape(X.shape)


def build_network(W, noise):
    by_name = {}
    out = []
    for spec in NETWORK:
        r = River(spec, W, by_name, noise)
        by_name[r.name] = r
        out.append(r)
    return out


def carve(H, X, Y, rivers, bank=70.0):
    """Escava leito e margens. Devolve H novo, distância à água (negativa dentro) e máscara de areia."""
    water_d = np.full(H.shape, 1e9)
    sand = np.zeros(H.shape, dtype=bool)
    carved = np.zeros(H.shape, dtype=bool)
    # a água nunca fica acima do chão em volta e só desce ao longo do rio
    cell = X[0, 1] - X[0, 0]
    by_name = {r.name: r for r in rivers}

    def h_at(P):
        i = np.clip(np.round((P[:, 0] - X[0, 0]) / cell).astype(int), 0, X.shape[1] - 1)
        j = np.clip(np.round((P[:, 1] - Y[0, 0]) / cell).astype(int), 0, X.shape[0] - 1)
        return H[j, i]

    for r in rivers:
        lev = np.minimum(r.level, h_at(r.P) - 2.0)
        lev = np.minimum.accumulate(lev)
        if r.join and r.join in by_name:
            lev = np.maximum(lev, by_name[r.join].level_at(r.P[-1, 0], r.P[-1, 1]))
        r.level = lev
        r.slope = np.abs(np.gradient(lev, r.s))
    for r in rivers:
        dist, idx = r.nearest(X, Y)
        w = r.width[idx]
        lev = r.level[idx]
        # lago/poço na nascente
        if r.lake > 0:
            dl = np.hypot(X - r.P[0, 0], Y - r.P[0, 1])
            in_lake = dl - r.lake < dist - w / 2
            dist = np.where(in_lake, dl - r.lake + w / 2, dist)
            lev = np.where(in_lake, r.level[0], lev)
        half = w / 2.0
        depth = 5.0 + 0.1 * w
        inner = dist < half
        rr = np.clip(dist / np.maximum(half, 1), 0, 1)
        bed = (lev - depth) + depth * 0.85 * rr ** 2
        top = lev + 1.2
        bk = bank + 1.4 * w
        t = _smooth((dist - half) / bk) ** 1.6
        outer = top + (H - top) * t  # volta suave ao chão original (sem paredes)
        zone = dist < half + bk
        Hc = np.where(inner, bed, outer)
        H = np.where(zone & carved, np.minimum(Hc, H), np.where(zone, Hc, H))
        carved |= zone
        water_d = np.minimum(water_d, dist - half)
        sand |= (dist > half - 2) & (dist < half + 9)
    return H, water_d, sand
