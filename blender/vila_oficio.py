"""vila_oficio — peças de ofício da vila (ferreiro e afins): forja, bigorna, cocho, rebolo, fole, placa
pendurada, roda de carroça, caixa de carvão, barras de ferro, ferramentas e janela gradeada.
Mesmo jeito de vila_parts: Kit k, Wall w (s ao longo, z altura, out para fora)."""
import math

from mathutils import Matrix, Vector

from vila_parts import Wall, Rx, Ry, Rz, Z, window


def _R(yaw):
    return Rz(yaw)


def _at(x, y, yaw, dx, dy):
    o = Rz(yaw) @ Vector((dx, dy, 0))
    return x + o.x, y + o.y


def forge(k, x, y, w=5.2, d=4.4, h=6.2, top=19.0):
    """Forja de pedra virada para −Y: lareira com arco, brasa, coifa e chaminé até `top`."""
    y0 = y - d / 2  # face da frente
    k.box((x, y, 0), (w, d, 1.6), "Pedra")
    for sx in (-1, 1):
        k.box((x + sx * (w / 2 - 0.65), y, 1.6), (1.3, d, h - 1.6), "Pedra")
    k.box((x, y + d / 2 - 0.6, 1.6), (w - 2.6, 1.2, h - 1.6), "Pedra")
    fw = Wall((x - w / 2, y0 + d), (1, 0, 0), (0, -1, 0))  # extrudada para fora até a face da frente
    r = (w - 2.6) / 2
    zs = 3.0
    n = 7
    for j in range(n):
        a0, a1 = math.pi * j / n, math.pi * (j + 1) / n
        p0 = (w / 2 + r * math.cos(a0), zs + r * math.sin(a0))
        p1 = (w / 2 + r * math.cos(a1), zs + r * math.sin(a1))
        quad = [fw.p(p0[0], p0[1]), fw.p(p1[0], p1[1]), fw.p(p1[0], h), fw.p(p0[0], h)]
        k.extrude(quad, fw.n * d, "Pedra")
        am = (a0 + a1) / 2
        pm = fw.p(w / 2 + (r + 0.35) * math.cos(am), zs + (r + 0.35) * math.sin(am), d + 0.1)
        k.box(pm, (math.pi * r / n * 1.02, 0.3, 0.7), "Pedra", rot=fw.R @ Ry(-(am + math.pi / 2)), base=False)
    k.box((x, y + 0.2, 1.6), (w - 2.8, d - 1.6, 0.4), "Brasa")
    k.box((x, y0 - 0.15, 1.45), (w + 0.3, 0.5, 0.35), "Pedra")  # parapeito
    k.box((x, y0 + 0.3, 0.3), (1.6, 0.4, 0.9), "Carvao")  # boca do cinzeiro
    k.marker("Fogo", (x, y + 0.2, 2.1))
    # coifa e chaminé
    k.box((x, y + 0.2, h), (w - 0.4, d - 0.4, 1.1), "Pedra")
    k.box((x, y + 0.4, h + 1.1), (w - 1.6, d - 1.4, 1.0), "Pedra")
    k.box((x, y + 0.6, h + 2.1), (2.4, 2.4, top - h - 2.1), "Pedra")
    k.box((x, y + 0.6, top), (3.0, 3.0, 0.5), "Pedra")
    k.box((x, y + 0.6, top + 0.5), (1.4, 1.4, 0.8), "Pedra")
    k.marker("Fumaca", (x, y + 0.6, top + 1.6))


def anvil(k, x, y, yaw=0.0):
    R = Rz(yaw)
    k.cyl((x, y, 0), 0.95, 2.0, 9, "Madeira", cap_mat="Lenha")
    k.box((x, y, 2.0), (1.3, 0.9, 0.35), "Ferro", rot=R)
    k.box((x, y, 2.35), (0.7, 0.55, 0.55), "Ferro", rot=R)
    k.box((x, y, 2.9), (2.0, 0.85, 0.5), "Ferro", rot=R)
    hx, hy = _at(x, y, yaw, 1.0, 0)
    k.cyl((hx, hy, 3.15), 0.32, 1.1, 8, "Ferro", r2=0.04, rot=R @ Ry(math.pi / 2))
    tx, ty = _at(x, y, yaw, -0.4, 0.15)
    k.box((tx, ty, 3.4), (0.45, 0.35, 0.3), "Ferro", rot=R)  # martelo
    ax, ay = _at(x, y, yaw, -0.4, 0.75)
    k.beam((tx, ty, 3.55), (ax, ay, 3.55), 0.14, 0.14, "Madeira")


def trough(k, x, y, yaw=0.0, L=3.6, W=1.8, H=1.5):
    """Cocho de água de tábuas com cintas de ferro."""
    R = Rz(yaw)
    t = 0.25
    for (dx, dy, sx, sy) in ((0, -W / 2 + t / 2, L, t), (0, W / 2 - t / 2, L, t), (-L / 2 + t / 2, 0, t, W), (L / 2 - t / 2, 0, t, W)):
        px, py = _at(x, y, yaw, dx, dy)
        k.box((px, py, 0), (sx, sy, H), "Tabuas", rot=R)
    k.box((x, y, 0), (L - 0.1, W - 0.1, 0.3), "Tabuas", rot=R)
    k.box((x, y, H - 0.35), (L - 2 * t, W - 2 * t, 0.05), "Agua", rot=R)
    for dx in (-L / 2 + 0.5, L / 2 - 0.5):
        px, py = _at(x, y, yaw, dx, 0)
        k.box((px, py, 0.2), (0.18, W + 0.06, H - 0.2), "Ferro", rot=R)


def grindstone(k, x, y, yaw=0.0):
    """Rebolo de afiar: roda de pedra num cavalete de madeira, com manivela."""
    R = Rz(yaw)
    for sy in (-1, 1):
        for sx in (-1, 1):
            a = _at(x, y, yaw, sx * 1.4, sy * 0.6)
            b = _at(x, y, yaw, sx * 0.2, sy * 0.6)
            k.beam((a[0], a[1], 0), (b[0], b[1], 2.6), 0.3, 0.3, "Madeira")
        p0 = _at(x, y, yaw, -1.2, sy * 0.6)
        p1 = _at(x, y, yaw, 1.2, sy * 0.6)
        k.beam((p0[0], p0[1], 1.0), (p1[0], p1[1], 1.0), 0.25, 0.25, "Madeira")
    axis = R @ Vector((0, 1, 0))
    k.cyl(Vector((x, y, 2.7)) - axis * 0.25, 1.3, 0.5, 14, "Pedra", rot=R @ Rx(-math.pi / 2))
    a = _at(x, y, yaw, 0, -1.0)
    b = _at(x, y, yaw, 0, 1.2)
    k.beam((a[0], a[1], 2.7), (b[0], b[1], 2.7), 0.18, 0.18, "Ferro")
    c = _at(x, y, yaw, 0, 1.2)
    k.beam((c[0], c[1], 2.7), (c[0], c[1], 2.0), 0.14, 0.14, "Ferro")
    k.box((x, y, 0), (1.6, 1.0, 0.6), "Tabuas", rot=R)
    k.box((x, y, 0.55), (1.3, 0.7, 0.05), "Agua", rot=R)


def bellows(k, x, y, yaw=0.0):
    """Fole de couro (cunha) num cavalete, com bico de ferro para a forja."""
    R = Rz(yaw)
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = _at(x, y, yaw, sx * 0.9, sy * 0.6)
            k.box((px, py, 0), (0.3, 0.3, 1.6), "Madeira", rot=R)
    k.box((x, y, 1.6), (2.4, 1.6, 0.2), "Tabuas", rot=R)
    k.box((x, y, 1.75), (2.2, 1.45, 0.7), "Madeira", rot=R @ Ry(0.12))  # couro
    k.box((x, y, 2.45), (2.4, 1.6, 0.2), "Tabuas", rot=R @ Ry(0.25))
    nx, ny = _at(x, y, yaw, -1.6, 0)
    k.cyl((nx, ny, 2.0), 0.18, 1.0, 6, "Ferro", r2=0.1, rot=R @ Ry(-math.pi / 2))
    hx, hy = _at(x, y, yaw, 1.6, 0)
    k.beam((hx, hy, 2.6), (hx + 0.01, hy, 4.2), 0.15, 0.15, "Madeira")


def hanging_sign(k, w, s, z, reach=2.6):
    """Placa octogonal pendurada num braço de ferro saindo da parede/poste, com bigorna nas duas faces."""
    k.beam(w.p(s, z, 0.1), w.p(s, z, reach), 0.2, 0.2, "Ferro")
    k.beam(w.p(s, z - 0.9, 0.1), w.p(s, z - 0.05, 1.2), 0.14, 0.14, "Ferro")
    c = w.p(s, z - 1.6, reach - 0.9)
    for dn in (-0.45, 0.45):
        k.beam(w.p(s, z, reach - 0.9 + dn), w.p(s, z - 0.65, reach - 0.9 + dn), 0.06, 0.06, "Ferro")
    Rs = Matrix((Z, w.n, w.u)).transposed()
    k.cyl(c - w.u * 0.1, 1.0, 0.2, 8, "Tabuas", rot=Rs)
    k.cyl(c - w.u * 0.14, 1.08, 0.28, 8, "Madeira", rot=Rs, r2=1.08)
    for side in (-1, 1):
        o = c + w.u * side * 0.16
        k.box(o + Z * 0.1, (0.06, 1.0, 0.3), "Ferro", rot=w.R, base=False)
        k.box(o - Z * 0.15, (0.06, 0.35, 0.3), "Ferro", rot=w.R, base=False)
        k.box(o - Z * 0.38, (0.06, 0.7, 0.2), "Ferro", rot=w.R, base=False)


def cart_wheel(k, w, s, r=1.6, tilt=0.18):
    """Roda de carroça encostada na parede."""
    u = w.u
    up = (Z * math.cos(tilt) + w.n * math.sin(tilt)).normalized()
    c = w.p(s, r * math.cos(tilt), 0.25 + r * math.sin(tilt))
    pts = [c + (u * math.cos(2 * math.pi * i / 14) + up * math.sin(2 * math.pi * i / 14)) * r for i in range(14)]
    for i in range(14):
        k.beam(pts[i], pts[(i + 1) % 14], 0.32, 0.3, "Madeira", up=u.cross(up))
    for i in range(0, 14, 2):
        k.beam(c, pts[i], 0.14, 0.14, "Madeira", up=u.cross(up))
    ax = u.cross(up).normalized()
    Rr = Matrix((u, ax.cross(u), ax)).transposed()
    k.cyl(c - ax * 0.25, 0.35, 0.5, 8, "Ferro", rot=Rr)


def coal_bin(k, x, y, yaw=0.0, s=2.0):
    R = Rz(yaw)
    k.box((x, y, 0), (s, s * 0.8, 1.3), "Tabuas", rot=R)
    for sx in (-1, 1):
        px, py = _at(x, y, yaw, sx * (s / 2 - 0.1), 0)
        k.box((px, py, 0), (0.25, s * 0.8 + 0.1, 1.35), "Madeira", rot=R)
    k.blob((x, y, 1.2), s / 2 - 0.1, s * 0.4 - 0.1, 0.6, "Carvao", n=8)


def ingots(k, x, y, yaw=0.0):
    """Pilha de barras de ferro em camadas cruzadas."""
    for layer, cnt in enumerate((3, 2, 1)):
        a = yaw + (math.pi / 2 if layer % 2 else 0)
        for i in range(cnt):
            px, py = _at(x, y, a, 0, (i - (cnt - 1) / 2) * 0.55)
            k.box((px, py, layer * 0.32), (1.3, 0.45, 0.32), "Ferro", rot=Rz(a))


def tool_rack(k, w, s0, s1, z):
    """Ripa com ferramentas penduradas: martelos, tenazes e ferraduras."""
    w.box(k, (s0 + s1) / 2, z, (s1 - s0, 0.3, 0.3), "Madeira", out=0.2)
    n = int((s1 - s0) / 0.8)
    for i in range(n):
        s = s0 + (i + 0.5) * (s1 - s0) / n
        kind = i % 3
        if kind == 0:  # martelo
            w.box(k, s, z - 1.6, (0.14, 0.14, 1.6), "Madeira", out=0.3)
            w.box(k, s, z - 1.9, (0.6, 0.3, 0.3), "Ferro", out=0.3)
        elif kind == 1:  # tenaz
            for d in (-0.08, 0.08):
                w.box(k, s + d, z - 1.9, (0.08, 0.1, 1.9), "Ferro", out=0.3, rot=Ry(d * 1.5))
        else:  # ferradura
            w.box(k, s, z - 0.9, (0.6, 0.1, 0.12), "Ferro", out=0.3)
            for d in (-0.25, 0.25):
                w.box(k, s + d, z - 0.9, (0.12, 0.1, 0.6), "Ferro", out=0.3)


def barred_window(k, w, s, zb, ww=2.4, hh=2.4):
    window(k, w, s, zb, ww, hh, shutters=False)
    for i in range(4):
        x = s - ww / 2 + (i + 1) * ww / 5
        w.box(k, x, zb, (0.14, 0.14, hh), "Ferro", out=0.35)
