"""vila_parts — peças reutilizáveis das construções da vila (sobre vila_kit.Kit).

Parede = Wall(o, u, n): o = ponto no chão na face de fora, u = direção ao longo da parede (com o lado de
fora à DIREITA de quem anda em u), n = normal para fora. Posição na parede: s (ao longo), z (altura),
out (para fora da face).
"""
import math

from mathutils import Matrix, Vector

import vila_tex

Z = Vector((0, 0, 1))
BEAM = 0.7
PROUD = 0.18


def Rx(a):
    return Matrix.Rotation(a, 3, "X")


def Ry(a):
    return Matrix.Rotation(a, 3, "Y")


def Rz(a):
    return Matrix.Rotation(a, 3, "Z")


class Wall:
    def __init__(self, o, u, n):
        self.o = Vector((o[0], o[1], 0))
        self.u = Vector(u).normalized()
        self.n = Vector(n).normalized()
        self.R = Matrix((self.u, -self.n, Z)).transposed()

    def p(self, s, z, out=0.0):
        return self.o + self.u * s + self.n * out + Z * z

    def box(self, k, s, z, size, mat, out=None, rot=None):
        """Caixa com base em z, centro em s; size = (ao longo, espessura, altura)."""
        out = size[1] / 2 if out is None else out
        R = self.R @ rot if rot is not None else self.R
        k.box(self.p(s, z, out), size, mat, rot=R)

    def shifted(self, d, ext=0.0):
        """Parede paralela d studs para fora, começando ext antes."""
        return Wall(self.o + self.n * d - self.u * ext, self.u, self.n)


# ---- enxaimel -------------------------------------------------------------------------------------
def timber_wall(k, w, length, z0, z1, openings=(), spacing=4.0, braces=True, sill=True):
    """Postes, frechal, baldrame, vergas/peitoris nas aberturas e mãos-francesas nos painéis cheios.
    openings: lista de (s_centro, largura, z_base, z_topo)."""
    cut = []
    for (s, ow, zb, zt) in openings:
        cut += [s - ow / 2 - BEAM / 2 - 0.05, s + ow / 2 + BEAM / 2 + 0.05]
    posts = sorted(set([BEAM / 2, length - BEAM / 2] + cut))
    filled = []
    for a in posts:
        if filled and a - filled[-1] < BEAM * 1.3:
            continue
        filled.append(a)
    posts = []
    for i, a in enumerate(filled):
        if i:
            b0 = filled[i - 1]
            gap = a - b0
            inside_open = any(b0 >= s - ow / 2 - 1.2 and a <= s + ow / 2 + 1.2 for (s, ow, _, _) in openings)
            if gap > spacing * 1.25 and not inside_open:
                m = int(gap // spacing)
                for j in range(1, m + 1):
                    posts.append(b0 + gap * j / (m + 1))
        posts.append(a)
    out = PROUD + BEAM * 0.3
    for s in posts:
        w.box(k, s, z0, (BEAM, BEAM * 0.6, z1 - z0), "Madeira", out=out)
    rail = out - 0.05  # travessas um pouco atrás dos postes (faces no mesmo plano brigam)
    if sill:
        w.box(k, length / 2, z0, (length, BEAM * 0.6, BEAM), "Madeira", out=rail)
    w.box(k, length / 2, z1 - BEAM, (length, BEAM * 0.6, BEAM), "Madeira", out=rail)
    flip = 1
    for a, b in zip(posts[:-1], posts[1:]):
        op = [o for o in openings if a < o[0] < b]
        if op:
            for (s, ow, zb, zt) in op:
                w.box(k, (a + b) / 2, zb - BEAM, (b - a, BEAM * 0.6, BEAM), "Madeira", out=rail)
                if zt < z1 - BEAM * 1.5:
                    w.box(k, (a + b) / 2, zt, (b - a, BEAM * 0.6, BEAM), "Madeira", out=rail)
        elif braces and b - a > 1.8:
            za, zb_ = z0 + BEAM, z1 - BEAM
            pa = w.p(a + BEAM / 2, za if flip > 0 else zb_, out - 0.1)
            pb = w.p(b - BEAM / 2, zb_ if flip > 0 else za, out - 0.1)
            k.beam(pa, pb, BEAM * 0.6, BEAM * 0.8, "Madeira", up=w.n)
            flip = -flip


def gable_timber(k, w, half, z_e, z_r):
    """Armação no triângulo da empena (w começa num canto; o meio fica em s = half)."""
    out = PROUD + BEAM * 0.3
    w.box(k, half, z_e, (BEAM, BEAM * 0.6, z_r - z_e - 0.6), "Madeira", out=out)
    zc = z_e + (z_r - z_e) * 0.45
    wc = half * 0.55
    w.box(k, half, zc, (2 * wc, BEAM * 0.6, BEAM), "Madeira", out=out)
    for sg in (-1, 1):
        k.beam(w.p(half + sg * 0.35, zc - 0.1, out), w.p(half + sg * (half - 1.0), z_e + 0.3, out), BEAM * 0.6, BEAM * 0.8,
               "Madeira", up=w.n)
        k.beam(w.p(half + sg * 0.35, zc + BEAM + 0.1, out), w.p(half + sg * wc * 0.75, zc + (z_r - zc) * 0.55, out),
               BEAM * 0.6, BEAM * 0.7, "Madeira", up=w.n)


# ---- volumes --------------------------------------------------------------------------------------
def attic(k, c, yaw, length, half, z_e, z_r, mat="Reboco", inner=None):
    """Prisma triangular (sótão/empenas) com a cumeeira ao longo de x local. inner: material das faces
    inclinadas (por baixo do telhado) — escuro nas casas em ruína, para os buracos do telhado mostrarem
    o vão do sótão."""
    T = Rz(yaw)
    C = Vector((c[0], c[1], 0))
    tri = [C + T @ Vector((-length / 2, -half, z_e)), C + T @ Vector((-length / 2, half, z_e)),
           C + T @ Vector((-length / 2, 0, z_r))]
    if inner:
        k.extrude(tri, T @ Vector((length, 0, 0)), inner, cap_mat=mat)
    else:
        k.extrude(tri, T @ Vector((length, 0, 0)), mat)


def roof(k, c, yaw, length, half, z_e, z_r, ov_x=1.2, ov_y=1.2, moss=4, barge=True, ridge=True, step=1.15,
         sides=(-1, 1), cuts=(), holes=()):
    """Telhado de duas águas: fileiras de telhas sobrepostas (cada fileira = uma da textura), forro,
    tábuas de beira e cumeeira. Cumeeira ao longo de x local; yaw gira tudo.
    holes: buracos de ruína (lado, x0, x1, f0, f1) — x ao longo da cumeeira, f = fração da água (0 = beiral,
    1 = cumeeira); no buraco faltam telhas e forro e ficam os caibros (alguns quebrados) e ripas soltas."""
    T = Rz(yaw)
    C = Vector((c[0], c[1], 0))
    rise = z_r - z_e
    a = math.atan2(rise, half)
    L = length + 2 * ov_x
    eave_y = half + ov_y
    eave_z = z_e - ov_y * math.tan(a)
    slope = math.hypot(eave_y, z_r - eave_z)
    rows = max(3, round(slope / step))
    st = slope / rows
    nr = vila_tex.ROOF_ROWS
    for side in sides:
        up = Vector((0, -side * math.cos(a), math.sin(a)))
        nrm = Vector((0, side * math.sin(a), math.cos(a)))
        base = Vector((0, side * eave_y, eave_z))
        xa = Vector((-1, 0, 0)) if side > 0 else Vector((1, 0, 0))
        R = Matrix((xa, up, nrm)).transposed()
        meus = [h for h in holes if h[0] == side]
        # forro: retângulo inteiro menos os buracos
        rects = [(-L / 2, L / 2, 0.0, 1.0)]
        for (_, hx0, hx1, hf0, hf1) in meus:
            novo = []
            for (x0, x1, f0, f1) in rects:
                if x1 <= hx0 or x0 >= hx1 or f1 <= hf0 or f0 >= hf1:
                    novo.append((x0, x1, f0, f1))
                    continue
                if f0 < hf0:
                    novo.append((x0, x1, f0, hf0))
                if f1 > hf1:
                    novo.append((x0, x1, hf1, f1))
                if x0 < hx0:
                    novo.append((x0, hx0, max(f0, hf0), min(f1, hf1)))
                if x1 > hx1:
                    novo.append((hx1, x1, max(f0, hf0), min(f1, hf1)))
            rects = novo
        for (x0, x1, f0, f1) in rects:
            if x1 - x0 < 0.05 or f1 - f0 < 0.005:
                continue
            k.box(C + T @ (base + up * (slope * (f0 + f1) / 2) + nrm * 0.1 + Vector(((x0 + x1) / 2, 0, 0))),
                  (x1 - x0, slope * (f1 - f0), 0.3), "Madeira", rot=T @ R, base=False)
        # caibros e ripas à mostra nos buracos
        for (_, hx0, hx1, hf0, hf1) in meus:
            x = hx0 + 0.7
            while x < hx1 - 0.3:
                pa = base + up * (slope * max(0.0, hf0 - 0.06)) + nrm * 0.15 + Vector((x, 0, 0))
                fb = min(1.0, hf1 + 0.06)
                if k.rnd.random() < 0.35:  # quebrado: acaba no meio e cai para dentro
                    fm = hf0 + (hf1 - hf0) * k.rnd.uniform(0.35, 0.7)
                    pb = base + up * (slope * fm) - nrm * k.rnd.uniform(0.6, 1.6) + Vector((x + k.rnd.uniform(-0.6, 0.6), 0, 0))
                else:
                    pb = base + up * (slope * fb) + nrm * 0.15 + Vector((x, 0, 0))
                k.beam(C + T @ pa, C + T @ pb, 0.5, 0.6, "Madeira", up=T @ nrm)
                x += k.rnd.uniform(1.6, 2.2)
            f = hf0 + 0.08
            while f < hf1 - 0.05:
                if k.rnd.random() < 0.55:
                    a0 = hx0 - 0.3 + k.rnd.uniform(0, 0.8)
                    a1 = hx1 + 0.3 - k.rnd.uniform(0, (hx1 - hx0) * 0.6)
                    pa = base + up * (slope * f) + nrm * 0.5 + Vector((a0, 0, 0))
                    pb = base + up * (slope * (f + k.rnd.uniform(-0.04, 0.04))) + nrm * 0.5 + Vector((a1, 0, 0))
                    k.beam(C + T @ pa, C + T @ pb, 0.3, 0.2, "Tabuas", up=T @ nrm)
                f += k.rnd.uniform(0.1, 0.16)
        tilt = Matrix.Rotation(-math.radians(4.0), 3, "X")
        for i in range(rows):
            cc = base + up * (st * (i + 0.62)) + nrm * (0.45 + 0.02 * i)
            wv = st * 1.32

            # trechos da fileira: tira o pedaço que fica embaixo de uma empena que cruza (cuts)
            zrow = eave_z + (z_r - eave_z) * (i + 0.62) / rows
            segs = [(-L / 2, L / 2)]
            for (cs, cx, czr, chalf) in cuts:
                if cs != side:
                    continue
                wv_ = (czr - zrow) * chalf / (czr - z_e) - 0.35
                if wv_ <= 0:
                    continue
                kept = []
                for (a0, a1) in segs:
                    if a1 <= cx - wv_ or a0 >= cx + wv_:
                        kept.append((a0, a1))
                        continue
                    if a0 < cx - wv_:
                        kept.append((a0, cx - wv_))
                    if a1 > cx + wv_:
                        kept.append((cx + wv_, a1))
                segs = kept
            frow = (i + 0.62) / rows
            for (_, hx0, hx1, hf0, hf1) in meus:
                if not (hf0 <= frow <= hf1):
                    continue
                j0, j1 = k.rnd.uniform(-0.9, 0.9), k.rnd.uniform(-0.9, 0.9)  # borda irregular
                c0, c1 = hx0 + j0, hx1 + j1
                kept = []
                for (a0, a1) in segs:
                    if a1 <= c0 or a0 >= c1:
                        kept.append((a0, a1))
                        continue
                    if a0 < c0:
                        kept.append((a0, c0))
                    if a1 > c1:
                        kept.append((c1, a1))
                segs = kept
            for (a0, a1) in segs:
                if a1 - a0 < 0.3:
                    continue
                lx = (a0 + a1) / 2 * (-1 if side > 0 else 1)  # no lado + o eixo x da telha aponta para −X

                def uvfn(p, axis, ii=i, wv=wv, m=lx):
                    return ((p.x + m) / 9.0 + 0.37 * ii, (ii + (p.y / wv + 0.5)) / nr)

                pos = cc + Vector(((a0 + a1) / 2, 0, 0))
                k.box(C + T @ pos, (a1 - a0 + 0.1 * ((i % 2) - 0.5), wv, 0.32), "Telhado", rot=T @ R @ tilt, base=False,
                      uv=uvfn)
        for _ in range(moss):
            s = k.rnd.uniform(0.12, 0.85)
            x = k.rnd.uniform(-L / 2 + 1.2, L / 2 - 1.2)
            p = base + up * (slope * s) + nrm * 0.75 + Vector((x, 0, 0))
            k.blob(C + T @ p, k.rnd.uniform(0.9, 1.8), k.rnd.uniform(0.7, 1.3), 0.32, "Musgo", n=6)
        if barge:
            for x in (-L / 2 - 0.15, L / 2 + 0.15):
                k.beam(C + T @ Vector((x, side * (eave_y + 0.2), eave_z - 0.25)), C + T @ Vector((x, 0, z_r + 0.55)), 0.35,
                       1.0, "Madeira", up=T @ nrm)
    if ridge:
        k.box(C + T @ Vector((0, 0, z_r + 0.35)), (L + 0.4, 0.9, 0.7), "Madeira", rot=T, base=False)


def lean_roof(k, w, s0, s1, z_hi, z_lo, depth, mat="Tabuas"):
    """Telhadinho de uma água encostado na parede w, de s0 a s1, caindo para fora."""
    a = math.atan2(z_hi - z_lo, depth)
    length = math.hypot(depth, z_hi - z_lo) + 0.6
    c = w.p((s0 + s1) / 2, (z_hi + z_lo) / 2 + 0.2, depth / 2)
    k.box(c, (s1 - s0 + 0.6, length, 0.3), mat, rot=w.R @ Rx(a), base=False)
    k.box(w.p((s0 + s1) / 2, z_hi - 0.6, 0.35), (s1 - s0 + 0.4, 0.7, 0.7), "Madeira", rot=w.R)  # apoio


# ---- aberturas ------------------------------------------------------------------------------------
def window(k, w, s, zb, ww=2.8, hh=2.8, shutters=True, flowers=False, out0=0.0, broken=False):
    if broken:  # vidro quebrado: vão escuro e uma veneziana caída de lado
        w.box(k, s, zb, (ww, 0.2, hh), "Carvao", out=out0 + 0.1)
        for (a, b) in (((-0.5, 0.2), (-0.1, 0.9)), ((0.25, 0.0), (0.5, 0.55))):
            k.beam(w.p(s + a[0] * ww, zb + a[1] * hh, out0 + 0.2), w.p(s + b[0] * ww, zb + b[1] * hh, out0 + 0.2), 0.12, 0.06,
                   "Janela", up=w.n)
        w.box(k, s, zb + hh, (ww + 0.6, 0.45, 0.4), "Madeira", out=out0 + 0.22)
        w.box(k, s, zb - 0.35, (ww + 0.9, 0.7, 0.35), "Madeira", out=out0 + 0.35)
        for x in (s - ww / 2 - 0.15, s + ww / 2 + 0.15):
            w.box(k, x, zb, (0.3, 0.45, hh), "Madeira", out=out0 + 0.22)
        if shutters:
            w.box(k, s - ww / 2 - 0.85, zb - 0.1, (1.45, 0.22, hh + 0.2), "Tabuas", out=out0 + 0.5, rot=Rz(-0.12))
            w.box(k, s + ww / 2 + 0.6, zb - 0.9, (1.45, 0.22, hh + 0.2), "Tabuas", out=out0 + 0.9,
                  rot=Rz(0.5) @ Matrix.Rotation(0.35, 3, "Y"))
        if flowers:
            w.box(k, s, zb - 1.15, (ww + 0.6, 1.0, 0.8), "Tabuas", out=out0 + 0.75)
            k.blob(w.p(s, zb - 0.4, out0 + 0.75), ww / 2 + 0.1, 0.55, 0.5, "Musgo", n=7)
        return
    w.box(k, s, zb, (ww, 0.2, hh), "Janela", out=out0 + 0.1)
    w.box(k, s, zb + hh, (ww + 0.6, 0.45, 0.4), "Madeira", out=out0 + 0.22)
    w.box(k, s, zb - 0.35, (ww + 0.9, 0.7, 0.35), "Madeira", out=out0 + 0.35)
    for x in (s - ww / 2 - 0.15, s + ww / 2 + 0.15):
        w.box(k, x, zb, (0.3, 0.45, hh), "Madeira", out=out0 + 0.22)
    if shutters:
        for sx in (-1, 1):
            px = s + sx * (ww / 2 + 0.85)
            w.box(k, px, zb - 0.1, (1.45, 0.22, hh + 0.2), "Tabuas", out=out0 + 0.5, rot=Rz(sx * 0.12))
            for zz in (zb + 0.45, zb + hh - 0.65):
                w.box(k, px, zz, (1.1, 0.15, 0.22), "Madeira", out=out0 + 0.66, rot=Rz(sx * 0.12))
    if flowers:
        w.box(k, s, zb - 1.15, (ww + 0.6, 1.0, 0.8), "Tabuas", out=out0 + 0.75)
        k.blob(w.p(s, zb - 0.4, out0 + 0.75), ww / 2 + 0.1, 0.55, 0.7, "Flores", n=8)


def door(k, w, s, z0, dw=4.0, dh=7.0, out0=0.0):
    w.box(k, s, z0, (dw, 0.4, dh), "Tabuas", out=out0 + 0.2)
    for x in (s - dw / 2 - 0.25, s + dw / 2 + 0.25):
        w.box(k, x, z0, (0.5, 0.6, dh + 0.2), "Madeira", out=out0 + 0.3)
    w.box(k, s, z0 + dh, (dw + 1.0, 0.6, 0.5), "Madeira", out=out0 + 0.3)
    for z in (z0 + 1.4, z0 + dh - 1.6):
        w.box(k, s - dw * 0.2, z, (dw * 0.65, 0.12, 0.35), "Ferro", out=out0 + 0.46)
    k.cyl(w.p(s + dw * 0.3, z0 + dh * 0.48, out0 + 0.5), 0.32, 0.12, 8, "Ferro", rot=w.R @ Rx(math.pi / 2))


def lamp(k, w, s, z, name="Luz"):
    w.box(k, s, z + 1.4, (0.25, 1.4, 0.25), "Ferro", out=0.7)
    w.box(k, s, z - 0.1, (0.9, 0.9, 0.15), "Ferro", out=1.0)
    w.box(k, s, z + 0.05, (0.7, 0.7, 1.0), "Luz", out=1.0)
    w.box(k, s, z + 1.05, (1.0, 1.0, 0.2), "Ferro", out=1.0)
    w.box(k, s, z + 1.25, (0.5, 0.5, 0.35), "Ferro", out=1.0)
    k.marker(name, w.p(s, z + 0.5, 1.0))


def steps(k, w, s, width, n=2, rise=0.55, tread=1.4, z_top=None):
    for i in range(n):
        h = rise * (n - i)
        w.box(k, s, 0, (width, tread, h), "Pedra", out=tread * (i + 0.5))


def balcony(k, w, s, z, width, depth):
    """Sacada de tábuas com mãos-francesas, corrimão e balaústres."""
    w.box(k, s, z, (width, depth, 0.45), "Tabuas", out=depth / 2)
    for sx in (-1, 1):
        a = w.p(s + sx * (width / 2 - 0.5), z - 2.4, 0.2)
        b = w.p(s + sx * (width / 2 - 0.5), z - 0.1, depth - 0.4)
        k.beam(a, b, 0.45, 0.45, "Madeira", up=w.u)
    for sx in (-1, 1):
        w.box(k, s + sx * (width / 2 - 0.2), z + 0.45, (0.4, 0.4, 3.0), "Madeira", out=depth - 0.2)
    w.box(k, s, z + 3.2, (width, 0.45, 0.3), "Madeira", out=depth - 0.2)
    w.box(k, s, z + 0.5, (width, 0.35, 0.3), "Madeira", out=depth - 0.2)
    nb = int(width / 0.75)
    for i in range(nb):
        x = s - width / 2 + (i + 0.5) * width / nb
        w.box(k, x, z + 0.8, (0.22, 0.22, 2.4), "Tabuas", out=depth - 0.2)
    for sx in (-1, 1):  # laterais
        q = Wall(w.p(s + sx * (width / 2 - 0.2), 0, 0), w.n, -w.u * sx)
        q.box(k, depth / 2, z + 3.2, (depth, 0.3, 0.3), "Madeira", out=0)


# ---- elementos ------------------------------------------------------------------------------------
def chimney(k, x, y, top, nx, ny, base=(4.4, 4.8), shaft=(3.6, 4.0), z_step=9.5, ivy=70):
    """Chaminé de pedra (base larga, corpo, coroa) com hera nas faces de fora (nx, ny)."""
    k.box((x, y, 0), (base[0], base[1], z_step), "Pedra")
    k.box((x, y, z_step - 0.2), (base[0] + 0.4, base[1] + 0.4, 0.4), "Pedra")
    k.box((x, y, z_step), (shaft[0], shaft[1], top - z_step), "Pedra")
    k.box((x, y, top), (shaft[0] + 0.6, shaft[1] + 0.6, 0.6), "Pedra")
    k.box((x, y, top + 0.6), (shaft[0] * 0.6, shaft[1] * 0.6, 0.9), "Pedra")
    k.marker("Fumaca", (x, y, top + 1.8))
    r = k.rnd
    hx, hy = base[0] / 2, base[1] / 2
    for _ in range(ivy):
        h = r.random() ** 0.75 * min(top, 17)
        sh = 0.0 if h < z_step else 0.4
        if r.random() < 0.55 and nx:
            p = (x + nx * (hx + 0.06 - sh), y + r.uniform(-hy, hy) * (1 - h / 24), h)
            rot = Rz(math.pi / 2) @ Rx(r.uniform(-0.6, 0.6))
        else:
            p = (x + r.uniform(-hx, hx) * (1 - h / 24), y + ny * (hy + 0.06 - sh), h)
            rot = Rx(r.uniform(-0.6, 0.6))
        k.box(p, (r.uniform(0.6, 1.0), 0.12, r.uniform(0.6, 1.0)), "Musgo", rot=rot @ Ry(r.uniform(0, 1.5)), base=False)
    for o in (-1.0, 0.9):
        if nx:
            k.beam((x + nx * (hx + 0.1), y + o, 0.2), (x + nx * (hx + 0.1), y + o + 0.5, 12), 0.18, 0.18, "Madeira", up=(nx, 0, 0))
        else:
            k.beam((x + o, y + ny * (hy + 0.1), 0.2), (x + o + 0.5, y + ny * (hy + 0.1), 12), 0.18, 0.18, "Madeira", up=(0, ny, 0))


def woodshed(k, w, s0, s1, depth, z_hi, z_lo=None, logs=True):
    """Telheiro de lenha encostado na parede: postes, telhado de tábuas e pilha de toras."""
    z_lo = z_lo if z_lo is not None else z_hi - 2.0
    for s in (s0 + 0.3, s1 - 0.3):
        w.box(k, s, 0, (0.6, 0.6, z_lo), "Madeira", out=depth - 0.3)
        k.beam(w.p(s, z_lo - 1.5, depth - 0.3), w.p(s, z_lo - 0.1, depth - 1.8), 0.4, 0.4, "Madeira", up=w.u)
    w.box(k, (s0 + s1) / 2, z_lo, (s1 - s0, 0.6, 0.6), "Madeira", out=depth - 0.3)
    lean_roof(k, w, s0 - 0.3, s1 + 0.3, z_hi, z_lo + 0.4, depth + 0.6)
    rows = [(0.55, 0), (1.55, 0.28), (2.55, 0), (3.55, 0.28), (4.5, 0)] if logs else []
    width = s1 - s0 - 1.2
    for z, off in rows:
        if z > z_lo - 1.0:
            break
        n = int(width / 1.12)
        for i in range(n):
            s = s0 + 0.6 + (i + 0.5) * width / n + off
            rr = k.rnd.uniform(0.46, 0.56)
            ln = depth - 0.6 + k.rnd.uniform(-0.3, 0.2)
            c = w.p(s, z, 0.25)
            k.cyl(c, rr, ln, 7, "Madeira", cap_mat="Lenha", rot=Matrix((w.u, Z, w.n)).transposed())


def barrel(k, x, y, s=1.0):
    k.cyl((x, y, 0), 1.05 * s, 2.8 * s, 12, "Tabuas")
    k.cyl((x, y, 1.0 * s), 1.25 * s, 0.8 * s, 12, "Tabuas", r2=1.05 * s)
    k.cyl((x, y, 0.25 * s), 1.1 * s, 0.8 * s, 12, "Tabuas", r2=1.25 * s)
    for z in (0.35, 1.4, 2.45):
        k.cyl((x, y, z * s), (1.28 if z == 1.4 else 1.18) * s, 0.22, 12, "Ferro")


def bench(k, x, y, yaw=0.0, length=4.2):
    R = Rz(yaw)
    k.box((x, y, 1.4), (length, 1.3, 0.35), "Tabuas", rot=R)
    for sx in (-1, 1):
        o = R @ Vector((sx * (length / 2 - 0.6), 0, 0))
        k.box((x + o.x, y + o.y, 0), (0.45, 1.0, 1.4), "Madeira", rot=R)


def crate(k, x, y, s=1.8, yaw=0.0, z=0.0):
    R = Rz(yaw)
    k.box((x, y, z), (s, s, s), "Tabuas", rot=R)
    for sx in (-1, 1):  # ripas nas quinas
        for sy in (-1, 1):
            o = R @ Vector((sx * (s / 2 - 0.1), sy * (s / 2 - 0.1), 0))
            k.box((x + o.x, y + o.y, z), (0.3, 0.3, s + 0.04), "Madeira", rot=R)


def pot(k, x, y, s=1.0):
    k.cyl((x, y, 0), 0.6 * s, 0.9 * s, 8, "Tabuas", r2=0.75 * s)
    k.blob((x, y, 0.85 * s), 0.85 * s, 0.85 * s, 1.0 * s, "Flores", n=7)


def herbs(k, w, s0, s1, z, n=4):
    """Ramos de ervas pendurados num varal de madeira encostado na parede."""
    w.box(k, (s0 + s1) / 2, z, (s1 - s0, 0.25, 0.25), "Madeira", out=0.5)
    for i in range(n):
        s = s0 + (i + 0.5) * (s1 - s0) / n
        c = w.p(s, z - 1.4, 0.55)
        k.cyl(c, 0.25, 1.4, 6, "Ervas", r2=0.45)
        k.blob(w.p(s, z - 1.8, 0.55), 0.5, 0.45, 0.6, "Ervas", n=6)


def tufts(k, pts):
    for (x, y) in pts:
        k.blob((x, y, 0), k.rnd.uniform(0.8, 1.4), k.rnd.uniform(0.8, 1.4), k.rnd.uniform(0.5, 0.9), "Musgo", n=6)


def ground(k, x0, x1, y0, y1, path=None):
    """Chão de terra com saia funda (encaixa em terreno irregular) e borda de pedras grandes."""
    r = k.rnd
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    W, D = x1 - x0, y1 - y0
    k.box((cx, cy, -6.0), (W, D, 6.0), "Terra")
    for side in range(4):
        horiz = side % 2 == 0
        length = W if horiz else D
        sgn = -1 if side < 2 else 1
        t = -length / 2 + 0.4
        while t < length / 2 - 1.2:
            s = min(r.uniform(2.6, 4.2), length / 2 - t)
            if s < 1.0:
                break
            depth = r.uniform(2.2, 3.0)
            h = r.uniform(0.15, 0.6)
            if horiz:
                c = (cx + t + s / 2, cy + sgn * (D / 2 - depth / 2), -6.0)
                size = (s - 0.25, depth, h + 5.8)
            else:
                c = (cx + sgn * (W / 2 - depth / 2), cy + t + s / 2, -6.0)
                size = (depth, s - 0.25, h + 5.8)
            k.box(c, size, "Pedra", rot=Rz(r.uniform(-0.05, 0.05)))
            t += s
    if path:
        (px, py, pw, pd) = path
        k.box((px, py, -0.05), (pw, pd, 0.25), "Calcamento")


# ---- peças da casa grande em diante -------------------------------------------------------------
def dormer(k, x, y0, sgn, z0, z_e, z_r, dw=4.2, depth=5.8):
    """Água-furtada: face da frente em y0, virada para sgn (−1 = −Y, +1 = +Y)."""
    yc = y0 - sgn * depth / 2
    k.box((x, yc, z0), (dw, depth, z_e - z0), "Reboco")
    attic(k, (x, yc), math.pi / 2, depth, dw / 2, z_e, z_r)
    w = Wall((x - dw / 2, y0), (1, 0, 0), (0, -1, 0)) if sgn < 0 else Wall((x + dw / 2, y0), (-1, 0, 0), (0, 1, 0))
    for s in (0.3, dw - 0.3):
        w.box(k, s, z0 + 0.4, (0.6, 0.5, z_e - z0 - 0.4), "Madeira", out=0.3)
    w.box(k, dw / 2, z_e - 0.5, (dw, 0.5, 0.5), "Madeira", out=0.3)
    window(k, w, dw / 2, z0 + 1.6, 1.9, z_e - z0 - 2.5, shutters=False)
    roof(k, (x, yc), math.pi / 2, depth, dw / 2, z_e, z_r, ov_x=0.7, ov_y=0.6, moss=1, step=0.95)


def roof_stack(k, x, y, z0, top, sx=2.6, sy=2.8):
    """Chaminé que sai do telhado."""
    k.box((x, y, z0), (sx, sy, top - z0), "Pedra")
    k.box((x, y, top), (sx + 0.5, sy + 0.5, 0.5), "Pedra")
    k.box((x, y, top + 0.5), (sx * 0.55, sy * 0.55, 0.8), "Pedra")
    k.marker("Fumaca", (x, y, top + 1.6))


def tower(k, cx, cy, r, z_stone, z_top, cone_h, n=16, windows=(), door_a=None, ivy=60):
    """Torre redonda: base de pedra, corpo de reboco com cintas de madeira, telhado cônico com cata-vento."""
    k.cyl((cx, cy, 0), r + 0.35, z_stone, n, "Pedra")
    k.cyl((cx, cy, z_stone), r, z_top - z_stone, n, "Reboco")
    for z in (z_stone - 0.1, (z_stone + z_top) / 2, z_top - 0.7):
        k.cyl((cx, cy, z), r + 0.22, 0.7, n, "Madeira")
    for i in range(8):
        a = 2 * math.pi * i / 8 + math.pi / 8
        nn = Vector((math.cos(a), math.sin(a), 0))
        k.box((cx + nn.x * (r + 0.08), cy + nn.y * (r + 0.08), z_stone), (0.6, 0.4, z_top - z_stone), "Madeira",
              rot=Rz(a + math.pi / 2))
    k.cyl((cx, cy, z_top), r + 1.3, 0.5, n, "Madeira")
    k.cyl((cx, cy, z_top + 0.4), r + 1.2, cone_h, n, "Telhado", r2=0.15)
    tip = z_top + 0.4 + cone_h
    k.cyl((cx, cy, tip - 0.3), 0.12, 3.6, 6, "Ferro")
    k.cyl((cx, cy, tip + 0.2), 0.35, 0.5, 6, "Ferro")
    k.beam((cx - 1.4, cy, tip + 2.6), (cx + 1.4, cy, tip + 2.6), 0.14, 0.14, "Ferro")
    k.box((cx + 1.25, cy, tip + 2.6), (0.5, 0.08, 0.5), "Ferro", rot=Ry(math.pi / 4), base=False)
    k.box((cx - 1.2, cy, tip + 2.6), (0.7, 0.06, 0.6), "Ferro", base=False)
    k.beam((cx, cy - 0.9, tip + 1.9), (cx, cy + 0.9, tip + 1.9), 0.1, 0.1, "Ferro")

    def facing(a):
        nn = Vector((math.cos(a), math.sin(a), 0))
        uu = Vector((-math.sin(a), math.cos(a), 0))
        return nn, uu

    for (a, zb, hh) in windows:
        nn, uu = facing(a)
        w = Wall((cx + nn.x * (r - 0.15), cy + nn.y * (r - 0.15)), uu, nn)
        window(k, w, 0, zb, 1.5, hh, shutters=False)
        w.box(k, 0, zb + hh + 0.3, (0.9, 0.5, 0.5), "Madeira", out=0.25)
    if door_a is not None:
        nn, uu = facing(door_a)
        w = Wall((cx + nn.x * (r + 0.2), cy + nn.y * (r + 0.2)), uu, nn)
        door(k, w, 0, 0.0, dw=2.6, dh=5.0)
    rr = k.rnd
    for _ in range(ivy):  # hera subindo pela base
        a = rr.uniform(-1.6, -0.4)
        h = rr.random() ** 0.8 * (z_stone + 5)
        nn = Vector((math.cos(a), math.sin(a), 0))
        rad = (r + 0.42) if h < z_stone else (r + 0.08)
        k.box((cx + nn.x * rad, cy + nn.y * rad, h), (rr.uniform(0.6, 1.0), 0.12, rr.uniform(0.6, 1.0)), "Musgo",
              rot=Rz(a + math.pi / 2) @ Ry(rr.uniform(0, 1.5)), base=False)


def arcade(k, w, s0, arches, aw, pier, z_spring, z_top, depth=1.2, n=7):
    """Arcada de pedra na parede w (face em out=0): pilares + arcos com aduelas salientes."""
    s = s0
    for i in range(arches + 1):
        w.box(k, s + pier / 2, 0, (pier, depth, z_top), "Pedra", out=depth / 2)
        if i < arches:
            c = s + pier + aw / 2
            r = aw / 2
            for j in range(n):
                a0, a1 = math.pi * j / n, math.pi * (j + 1) / n
                p0 = (c + r * math.cos(a0), z_spring + r * math.sin(a0))
                p1 = (c + r * math.cos(a1), z_spring + r * math.sin(a1))
                quad = [w.p(p0[0], p0[1]), w.p(p1[0], p1[1]), w.p(p1[0], z_top), w.p(p0[0], z_top)]
                k.extrude(quad, w.n * depth, "Pedra")
                am = (a0 + a1) / 2  # aduela
                pm = w.p(c + (r + 0.38) * math.cos(am), z_spring + (r + 0.38) * math.sin(am), depth + 0.1)
                k.box(pm, (math.pi * r / n * 1.02, 0.3, 0.8), "Pedra", rot=w.R @ Ry(-(am + math.pi / 2)), base=False)
            s += pier + aw
    # cornija por cima
    w.box(k, (s0 + s + pier) / 2, z_top - 0.1, (s + pier - s0 + 0.4, depth + 0.5, 0.5), "Pedra", out=depth / 2 + 0.1)


def bay_window(k, w, s, z0, ww=4.0, hh=3.6, proj=1.4):
    """Janela saliente (bow window) com telhadinho e mão-francesa."""
    w.box(k, s, z0, (ww, proj, hh), "Reboco", out=proj / 2)
    ws = Wall(w.p(s - ww / 2, 0, proj), w.u, w.n)
    window(k, ws, ww / 2, z0 + 0.5, ww - 0.9, hh - 1.1, shutters=False)
    for x in (s - ww / 2 + 0.2, s + ww / 2 - 0.2):
        w.box(k, x, z0, (0.4, proj + 0.1, hh), "Madeira", out=proj / 2 + 0.05)
    w.box(k, s, z0 - 0.4, (ww + 0.4, proj + 0.3, 0.45), "Madeira", out=proj / 2)
    k.box(w.p(s, z0 + hh + 0.35, proj / 2 + 0.2), (ww + 0.8, proj * 1.25 + 0.4, 0.3), "Telhado",
          rot=w.R @ Rx(-0.45), base=False)
    for x in (s - ww / 3, s + ww / 3):
        k.beam(w.p(x, z0 - 1.8, 0.2), w.p(x, z0 - 0.4, proj - 0.3), 0.35, 0.35, "Madeira", up=w.u)


def well(k, x, y):
    """Poço de pedra com dois postes, telhadinho e balde."""
    k.cyl((x, y, 0), 1.9, 1.7, 10, "Pedra")
    k.cyl((x, y, 1.6), 2.05, 0.3, 10, "Pedra")
    k.cyl((x, y, 1.55), 1.35, 0.1, 10, "Ferro")
    for sx in (-1, 1):
        k.box((x + sx * 1.7, y, 0), (0.45, 0.45, 4.6), "Madeira")
    k.beam((x - 2.1, y, 3.9), (x + 2.1, y, 3.9), 0.3, 0.3, "Madeira")
    for sy in (-1, 1):
        k.box((x, y + sy * 0.9, 4.95), (4.6, 2.1, 0.2), "Tabuas", rot=Rx(sy * 0.6), base=False)
    k.beam((x, y, 3.85), (x, y, 2.4), 0.06, 0.06, "Ferro")
    k.cyl((x, y, 1.9), 0.45, 0.6, 8, "Tabuas", r2=0.5)


def notice(k, w, s, z):
    """Quadro de avisos de tábuas com papéis."""
    w.box(k, s, z, (2.6, 0.25, 1.8), "Tabuas", out=0.15)
    w.box(k, s, z + 1.8, (3.0, 0.4, 0.3), "Madeira", out=0.2)
    for (dx, dz) in ((-0.6, 0.5), (0.5, 0.8), (0.1, 0.2)):
        w.box(k, s + dx, z + dz, (0.7, 0.05, 0.8), "Reboco", out=0.3)


def ground_round(k, cx, cy, rx, ry, p=4.0, n=56, path=None):
    """Chão arredondado (superelipse) com saia funda e borda de pedras seguindo a curva."""
    def pt(t, sx=rx, sy=ry):
        c, s = math.cos(t), math.sin(t)
        return Vector((cx + sx * math.copysign(abs(c) ** (2 / p), c), cy + sy * math.copysign(abs(s) ** (2 / p), s), -6.0))

    poly = [pt(2 * math.pi * i / n) for i in range(n)]
    k.extrude(poly, (0, 0, 6.0), "Terra")
    r = k.rnd
    m = 400
    dense = [pt(2 * math.pi * i / m) for i in range(m)]
    cum = [0.0]
    for i in range(1, m + 1):
        cum.append(cum[-1] + (dense[i % m] - dense[i - 1]).length)
    total = cum[-1]
    t = 0.0
    j = 0
    while t < total - 1.0:
        s = min(r.uniform(2.6, 4.0), total - t)
        mid = t + s / 2
        while cum[j + 1] < mid:
            j += 1
        a, b = dense[j], dense[(j + 1) % m]
        tang = (b - a).normalized()
        nrm = Vector((tang.y, -tang.x, 0))  # para fora
        depth = r.uniform(2.2, 3.0)
        h = r.uniform(0.15, 0.6)
        c = a + (b - a) * ((mid - cum[j]) / max(1e-6, cum[j + 1] - cum[j])) - nrm * (depth / 2)
        k.box(c, (s - 0.25, depth, h + 5.8), "Pedra", rot=Rz(math.atan2(tang.y, tang.x) + r.uniform(-0.05, 0.05)))
        t += s
    if path:
        (px, py, pw, pd) = path
        k.box((px, py, -0.05), (pw, pd, 0.25), "Calcamento")
