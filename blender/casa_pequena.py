"""casa_pequena — chalé de enxaimel (print "casa pequena"): base de pedra, paredes de reboco creme com
vigas escuras e mãos-francesas, telhado íngreme de telhas de ardósia com musgo, chaminé de pedra com hera
na empena esquerda, porta de tábuas com dobradiças, lampião, degraus de pedra, janela com venezianas e
floreira, banco, barril, telheiro de lenha na empena direita, chão de terra com borda de pedras.

Origem = centro do chão, z = 0 no topo da terra. Frente (porta) para -Y. Medidas em studs.
"""
import math

from mathutils import Matrix, Vector

W, D = 20.0, 13.0  # corpo da casa (x, y)
PLINTH = 1.6  # rodapé de pedra
EAVE = 11.0  # altura do beiral (topo da parede)
RIDGE = 20.0  # cumeeira
OV_X, OV_Y = 1.3, 1.3  # beirais
BEAM = 0.7  # largura das vigas
PROUD = 0.18  # quanto as vigas saem do reboco


def Rx(a):
    return Matrix.Rotation(a, 3, "X")


def Ry(a):
    return Matrix.Rotation(a, 3, "Y")


def Rz(a):
    return Matrix.Rotation(a, 3, "Z")


# ---------------------------------------------------------------------------------------------------
def ground(k):
    r = k.rnd
    k.box((0, 0, -6.0), (32, 24, 6.0), "Terra")  # saia funda: encaixa em terreno irregular
    # borda de pedras grandes, alturas e tamanhos variados (como no print)
    for side in range(4):
        horiz = side % 2 == 0
        length = 32 if horiz else 24
        sgn = -1 if side < 2 else 1
        t = -length / 2 + 0.4
        while t < length / 2 - 1.2:
            s = r.uniform(2.6, 4.2)
            s = min(s, length / 2 - t)
            if s < 1.0:
                break
            depth = r.uniform(2.2, 3.0)
            h = r.uniform(0.15, 0.6)
            if horiz:
                c = (t + s / 2, sgn * (12 - depth / 2), -6.0)
                size = (s - 0.25, depth, h + 5.8)
            else:
                c = (sgn * (16 - depth / 2), t + s / 2, -6.0)
                size = (depth, s - 0.25, h + 5.8)
            k.box(c, size, "Pedra", rot=Rz(r.uniform(-0.05, 0.05)))
            t += s
    # laje na frente da escada
    k.box((-4.8, -10.6, -0.05), (5.0, 2.6, 0.25), "Calcamento")
    # tufos de grama nos cantos e na base das paredes
    for (x, y) in ((-14, -10), (13.5, -10.5), (-14.5, 9.5), (12, 10.5), (-9.5, -8.2), (6.5, -8.4), (10.6, -7.6),
                   (-12.8, 4.5), (8, 8.4), (-6, 8.3)):
        k.blob((x, y, 0), r.uniform(0.8, 1.4), r.uniform(0.8, 1.4), r.uniform(0.5, 0.9), "Musgo", n=6)


def walls(k):
    # rodapé de pedra e paredes de reboco
    k.box((0, 0, 0), (W + 0.6, D + 0.6, PLINTH), "Pedra")
    k.box((0, 0, PLINTH), (W, D, EAVE - PLINTH), "Reboco")
    # sótão: prisma triangular de reboco (as empenas)
    half = D / 2
    tri = [Vector((-W / 2, -half, EAVE)), Vector((-W / 2, half, EAVE)), Vector((-W / 2, 0, RIDGE))]
    k.extrude(tri, (W, 0, 0), "Reboco")


def _post(k, x, y, z0, z1, face):
    """Viga vertical encostada na parede (face: 'S','N','W','E')."""
    off = {"S": (0, -PROUD), "N": (0, PROUD), "W": (-PROUD, 0), "E": (PROUD, 0)}[face]
    sz = (BEAM, BEAM * 0.6, z1 - z0) if face in "SN" else (BEAM * 0.6, BEAM, z1 - z0)
    k.box((x + off[0], y + off[1], z0), sz, "Madeira")


def _rail(k, a, b, z, face, h=None):
    """Viga horizontal de a até b (ao longo de x para S/N, de y para W/E)."""
    h = h or BEAM
    if face in "SN":
        y = (-D / 2 - PROUD) if face == "S" else (D / 2 + PROUD)
        k.box(((a + b) / 2, y, z), (b - a, BEAM * 0.6, h), "Madeira")
    else:
        x = (-W / 2 - PROUD) if face == "W" else (W / 2 + PROUD)
        k.box((x, (a + b) / 2, z), (BEAM * 0.6, b - a, h), "Madeira")


def _brace(k, p, q, face):
    off = {"S": Vector((0, -PROUD, 0)), "N": Vector((0, PROUD, 0)), "W": Vector((-PROUD, 0, 0)), "E": Vector((PROUD, 0, 0))}[face]
    n = {"S": (0, -1, 0), "N": (0, 1, 0), "W": (-1, 0, 0), "E": (1, 0, 0)}[face]
    k.beam(Vector(p) + off, Vector(q) + off, BEAM * 0.6, BEAM * 0.85, "Madeira", up=n)


def timber(k):
    """Enxaimel: postes, travessas e mãos-francesas nas 4 paredes e nas empenas."""
    hy, hx = D / 2, W / 2
    zt = EAVE - BEAM  # frechal
    mid = 4.6
    # FRENTE (S): porta entre -7.0 e -2.6, janela entre 1.2 e 4.8
    for x in (-hx, -7.2, -2.4, 1.0, 5.0, hx):
        _post(k, x, -hy, PLINTH, EAVE, "S")
    _rail(k, -hx, hx, PLINTH, "S")
    _rail(k, -hx, hx, zt, "S")
    _rail(k, -2.4, hx, mid - BEAM / 2, "S")
    _rail(k, -7.2, -2.4, 8.6, "S")  # verga da porta
    _rail(k, 1.0, 5.0, 8.0, "S")  # verga da janela
    _brace(k, (5.3, -hy, PLINTH + 0.5), (hx - 0.3, -hy, mid - 0.4), "S")
    _brace(k, (5.3, -hy, zt - 0.3), (hx - 0.3, -hy, mid + 0.4), "S")
    _brace(k, (-2.1, -hy, mid + 0.4), (0.7, -hy, zt - 0.3), "S")
    _brace(k, (-hx + 0.3, -hy, mid), (-7.5, -hy, zt - 0.3), "S")
    # FUNDOS (N): janela no meio
    for x in (-hx, -5.0, -2.0, 2.0, 5.0, hx):
        _post(k, x, hy, PLINTH, EAVE, "N")
    _rail(k, -hx, hx, PLINTH, "N")
    _rail(k, -hx, hx, zt, "N")
    _rail(k, -hx, hx, mid - BEAM / 2, "N")
    _rail(k, -2.0, 2.0, 8.0, "N")
    for (a, b) in ((-hx, -5.0), (5.0, hx)):
        _brace(k, (a + 0.3, hy, PLINTH + 0.5), (b - 0.3, hy, mid - 0.4), "N")
        _brace(k, (b - 0.3, hy, mid + 0.4), (a + 0.3, hy, zt - 0.3), "N")
    # EMPENAS (W e E): postes, travessa, e a armação do triângulo
    for face, x in (("W", -hx), ("E", hx)):
        for y in (-hy, -2.2, 2.2, hy):
            _post(k, x, y, PLINTH, EAVE, face)
        _rail(k, -hy, hy, PLINTH, face)
        _rail(k, -hy, hy, zt, face)
        _rail(k, -hy, hy, mid - BEAM / 2, face)
        _brace(k, (x, -2.0, mid + 0.4), (x, -hy + 0.3, zt - 0.3), face)
        _brace(k, (x, 2.0, mid + 0.4), (x, hy - 0.3, zt - 0.3), face)
        # triângulo: pendural, linha alta e escoras
        off = -PROUD if face == "W" else PROUD
        k.box((x + off, 0, EAVE), (BEAM * 0.6, BEAM, RIDGE - EAVE - 0.6), "Madeira")
        zc = EAVE + (RIDGE - EAVE) * 0.45
        wc = hy * (1 - 0.45)
        _rail_y = lambda a, b, z: k.box((x + off, (a + b) / 2, z), (BEAM * 0.6, b - a, BEAM), "Madeira")
        _rail_y(-wc, wc, zc)
        _brace(k, (x, -0.3, zc - 0.2), (x, -hy + 1.0, EAVE + 0.3), face)
        _brace(k, (x, 0.3, zc - 0.2), (x, hy - 1.0, EAVE + 0.3), face)


def roof(k):
    """Telhado de duas águas em fileiras de telhas sobrepostas, tábuas de beiral e musgo."""
    hy = D / 2
    rise = RIDGE - EAVE
    a = math.atan2(rise, hy)  # inclinação
    L = W + 2 * OV_X
    # da beira do beiral até a cumeeira, na rampa
    eave_y = hy + OV_Y
    eave_z = EAVE - OV_Y * math.tan(a)
    slope = math.hypot(eave_y, RIDGE - eave_z)
    rows = max(6, round(slope / 1.15))
    step = slope / rows
    for side in (-1, 1):
        # direção na rampa (de baixo para cima) e normal para fora
        up = Vector((0, -side * math.cos(a), math.sin(a)))
        nrm = Vector((0, side * math.sin(a), math.cos(a)))
        base = Vector((0, side * eave_y, eave_z))
        # forro de madeira embaixo
        under_c = base + up * (slope / 2) + nrm * 0.1
        xa = Vector((-1, 0, 0)) if side > 0 else Vector((1, 0, 0))  # mantém a base destra (normais para fora)
        R = Matrix((xa, up, nrm)).transposed()
        k.box(under_c, (L, slope, 0.3), "Madeira", rot=R, base=False)
        for i in range(rows):
            # cada fileira levemente mais inclinada que o telhado: a beira de baixo levanta
            Rr = R @ Matrix.Rotation(-math.radians(4.0), 3, "X")
            c = base + up * (step * (i + 0.62)) + nrm * (0.45 + 0.02 * i)
            w = step * 1.32
            ii = i

            def uvfn(p, axis, ii=ii, w=w):
                # topo da fileira = uma fileira da textura (12 por repetição); lados = mesma faixa
                return (p.x / 9.0 + 0.37 * ii, (ii + (p.y / w + 0.5)) / 12.0)

            k.box(c, (L + 0.1 * ((i % 2) - 0.5), w, 0.32), "Telhado", rot=Rr, base=False, uv=uvfn)
        # musgo nas telhas: tufos achatados
        for _ in range(5):
            s = k.rnd.uniform(0.15, 0.9)
            x = k.rnd.uniform(-L / 2 + 1.5, L / 2 - 1.5)
            p = base + up * (slope * s) + nrm * 0.75 + Vector((x, 0, 0))
            k.blob(p, k.rnd.uniform(1.2, 2.2), k.rnd.uniform(0.9, 1.6), 0.35, "Musgo", n=6)
        # tábuas de beira na empena (bargeboards), dos dois lados
        for x in (-L / 2 - 0.15, L / 2 + 0.15):
            k.beam(Vector((x, side * (eave_y + 0.2), eave_z - 0.25)), Vector((x, 0, RIDGE + 0.55)), 0.35, 1.0, "Madeira",
                   up=nrm)
    # cumeeira
    k.box((0, 0, RIDGE + 0.35), (L + 0.4, 0.9, 0.7), "Madeira", base=False)


def chimney(k):
    """Chaminé de pedra encostada na empena esquerda, com hera subindo."""
    x0 = -W / 2 - 1.9
    y0 = -1.8
    k.box((x0, y0, 0), (4.4, 4.8, 9.5), "Pedra")  # base larga
    k.box((x0 + 0.2, y0, 9.5), (3.6, 4.0, RIDGE + 2.6 - 9.5), "Pedra")
    top = RIDGE + 2.6
    k.box((x0 + 0.2, y0, top), (4.2, 4.6, 0.6), "Pedra")
    k.box((x0 + 0.2, y0, top + 0.6), (2.2, 2.6, 0.9), "Pedra")
    k.marker("Fumaca", (x0 + 0.2, y0, top + 1.8))
    # degrau da chaminé (onde a base afina) com telhadinho de pedra
    k.box((x0 - 0.2, y0, 9.3), (4.8, 5.2, 0.4), "Pedra")
    # hera: folhas em cachos subindo pela face de fora e pela frente
    r = k.rnd
    for _ in range(70):
        h = r.random() ** 0.7 * 14
        face = r.random()
        if face < 0.6:  # face de fora (-x)
            p = (x0 - 2.25 + (0.0 if h < 9.5 else 0.4), y0 + r.uniform(-2.0, 2.0) * (1 - h / 20), h)
            rot = Rz(math.pi / 2) @ Rx(r.uniform(-0.6, 0.6))
        else:  # frente (-y)
            p = (x0 + r.uniform(-1.6, 1.6), y0 - 2.45 + (0.0 if h < 9.5 else 0.4), h)
            rot = Rx(r.uniform(-0.6, 0.6))
        k.box(p, (r.uniform(0.6, 1.0), 0.12, r.uniform(0.6, 1.0)), "Musgo", rot=rot @ Ry(r.uniform(0, 1.5)), base=False)
    # cipó (caule) da hera
    for yy in (y0 - 1.0, y0 + 0.9):
        k.beam((x0 - 2.3, yy, 0.2), (x0 - 2.3, yy + 0.5, 11), 0.18, 0.18, "Madeira", up=(1, 0, 0))


def front_door(k):
    hy = D / 2
    y = -hy - 0.2
    k.box((-4.8, y, PLINTH), (4.0, 0.4, 7.0), "Tabuas")
    # batentes
    for x in (-6.95, -2.65):
        k.box((x, y - 0.1, PLINTH), (0.5, 0.6, 7.2), "Madeira")
    # dobradiças e argola de ferro
    for z in (PLINTH + 1.4, PLINTH + 5.4):
        k.box((-5.6, y - 0.24, z), (2.6, 0.12, 0.35), "Ferro")
    k.cyl((-3.4, y - 0.3, PLINTH + 3.4), 0.32, 0.12, 8, "Ferro", rot=Rx(math.pi / 2))
    # degraus de pedra
    k.box((-4.8, -hy - 1.3, 0), (5.6, 2.0, 1.1), "Pedra")
    k.box((-4.8, -hy - 2.8, 0), (5.6, 1.6, 0.55), "Pedra")
    # lampião de parede
    lx, lz = -8.0, 8.4
    k.box((lx, y - 0.3, lz + 1.4), (0.25, 1.4, 0.25), "Ferro")  # braço
    k.box((lx, y - 1.0, lz - 0.1), (0.9, 0.9, 0.15), "Ferro")
    k.box((lx, y - 1.0, lz + 0.05), (0.7, 0.7, 1.0), "Luz")
    k.box((lx, y - 1.0, lz + 1.05), (1.0, 1.0, 0.2), "Ferro")
    k.box((lx, y - 1.0, lz + 1.25), (0.5, 0.5, 0.35), "Ferro")
    k.marker("Luz", (lx, y - 1.0, lz + 0.5))


def window(k, cx, face, zb=4.9, w=3.2, h=3.0, flowers=True):
    hy = D / 2
    sgn = -1 if face == "S" else 1
    y = sgn * (hy + 0.12)
    k.box((cx, y, zb), (w, 0.2, h), "Janela")
    # caixilho e peitoril
    yy = sgn * (hy + 0.25)
    k.box((cx, yy, zb + h), (w + 0.6, 0.45, 0.4), "Madeira")
    k.box((cx, sgn * (hy + 0.35), zb - 0.35), (w + 0.9, 0.7, 0.35), "Madeira")
    for x in (cx - w / 2 - 0.15, cx + w / 2 + 0.15):
        k.box((x, yy, zb), (0.3, 0.45, h), "Madeira")
    # venezianas abertas
    for sx in (-1, 1):
        px = cx + sx * (w / 2 + 0.95)
        k.box((px, sgn * (hy + 0.5), zb - 0.1), (1.6, 0.22, h + 0.2), "Tabuas", rot=Rz(sx * sgn * 0.12))
        k.box((px, sgn * (hy + 0.65), zb + 0.5), (1.2, 0.15, 0.25), "Madeira", rot=Rz(sx * sgn * 0.12))
        k.box((px, sgn * (hy + 0.65), zb + h - 0.7), (1.2, 0.15, 0.25), "Madeira", rot=Rz(sx * sgn * 0.12))
    if flowers:
        k.box((cx, sgn * (hy + 0.75), zb - 1.15), (w + 0.6, 1.0, 0.8), "Tabuas")
        k.blob((cx, sgn * (hy + 0.75), zb - 0.4), w / 2 + 0.1, 0.55, 0.7, "Flores", n=8)


def props(k):
    hy = D / 2
    r = k.rnd
    # banco
    bx, by = 0.6, -hy - 2.6
    k.box((bx, by, 1.4), (4.2, 1.3, 0.35), "Tabuas")
    for x in (bx - 1.5, bx + 1.5):
        k.box((x, by, 0), (0.45, 1.0, 1.4), "Madeira")
    # barril
    cx, cy = 8.6, -hy - 1.8
    k.cyl((cx, cy, 0), 1.05, 2.8, 12, "Tabuas", r2=1.05)
    k.cyl((cx, cy, 1.0), 1.25, 0.8, 12, "Tabuas", r2=1.05)
    k.cyl((cx, cy, 0.25), 1.1, 0.8, 12, "Tabuas", r2=1.25)
    for z in (0.35, 1.4, 2.45):
        k.cyl((cx, cy, z), 1.28 if z == 1.4 else 1.18, 0.22, 12, "Ferro")
    # pedrinhas e um balde
    k.cyl((-10.6, -hy - 1.8, 0), 0.6, 0.9, 8, "Tabuas", r2=0.7)


def woodshed(k):
    """Telheiro de lenha na empena direita: dois postes, telhadinho de tábuas e pilha de toras."""
    hx = W / 2
    x1 = hx + 5.2
    for y in (-4.4, 4.4):
        k.box((x1 - 0.3, y, 0), (0.6, 0.6, 7.2), "Madeira")
        k.beam((x1 - 0.3, y, 5.6), (x1 - 2.2, y, 7.1), 0.4, 0.4, "Madeira", up=(0, 1, 0))  # escora
    k.box((x1 - 0.3, 0, 7.2), (0.6, 9.6, 0.6), "Madeira")
    # telhado de tábuas caindo para fora
    a = math.atan2(2.4, 5.8)
    k.box((hx + 2.9, 0, 8.6), (6.6, 10.6, 0.35), "Tabuas", rot=Ry(a), base=False)
    k.box((hx + 0.4, 0, 9.7), (0.8, 10.4, 0.6), "Madeira")  # apoio na parede
    # pilha de toras (pontas para fora)
    rot = Ry(math.pi / 2)
    for row, (n, z) in enumerate(((7, 0.55), (6, 1.55), (6, 2.55), (5, 3.55), (3, 4.5))):
        for i in range(n):
            y = (i - (n - 1) / 2) * 1.12 + (0.28 if row % 2 else 0)
            rr = k.rnd.uniform(0.46, 0.56)
            k.cyl((hx + 0.6, y, z), rr, 4.0 + k.rnd.uniform(-0.3, 0.3), 7, "Madeira", cap_mat="Lenha",
                  rot=rot)


def build(k):
    ground(k)
    walls(k)
    timber(k)
    roof(k)
    chimney(k)
    front_door(k)
    window(k, 3.0, "S")
    window(k, 0.0, "N", flowers=False)
    props(k)
    woodshed(k)
