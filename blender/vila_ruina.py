"""vila_ruina — peças de "casa meio destruída" para as vilas em ruína (sobre vila_kit + vila_parts).

Os buracos do telhado ficam em vila_parts.roof(holes=...) e o vão escuro do sótão em
vila_parts.attic(inner="Carvao"). Aqui: rachaduras e rombos nas paredes (reboco caído mostrando a pedra),
porta solta/entreaberta, chaminé com a coroa quebrada e entulho (tábuas, telhas e pedras no chão).
"""
import math

from mathutils import Matrix, Vector

import vila_parts as P
from vila_parts import Rz

_CHAMINE = P.chimney  # original (ruina_grande troca P.chimney por chamine_quebrada)


def rachadura(k, w, s, z, tam=2.6, out=0.04):
    """Rachadura em zigue-zague no reboco (linhas escuras finas)."""
    r = k.rnd
    a = Vector((s, z))
    ang = r.uniform(-2.2, -0.9)
    for _ in range(r.randint(3, 5)):
        L = tam / 4 * r.uniform(0.7, 1.3)
        ang += r.uniform(-0.7, 0.7)
        b = a + Vector((math.cos(ang), math.sin(ang))) * L
        k.beam(w.p(a.x, a.y, out), w.p(b.x, b.y, out), 0.14, 0.05, "Carvao", up=w.n)
        if r.random() < 0.35:  # galhinho
            c = a + Vector((math.cos(ang + 0.9), math.sin(ang + 0.9))) * L * 0.5
            k.beam(w.p(a.x, a.y, out), w.p(c.x, c.y, out), 0.1, 0.04, "Carvao", up=w.n)
        a = b


def rombo(k, w, s, z, larg=2.6, alt=2.2, chao=True):
    """Reboco caído: vão escuro irregular com pedras à mostra na borda e entulho embaixo."""
    r = k.rnd
    for _ in range(3):
        ds, dz = r.uniform(-0.4, 0.4), r.uniform(-0.3, 0.3)
        w.box(k, s + ds, z + dz, (larg * r.uniform(0.6, 0.9), 0.12, alt * r.uniform(0.6, 0.9)), "Carvao", out=0.06,
              rot=Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "Y"))
    for i in range(10):
        a = i / 10 * math.tau + r.uniform(-0.2, 0.2)
        ps = s + math.cos(a) * larg * 0.55
        pz = z + alt / 2 + math.sin(a) * alt * 0.55
        w.box(k, ps, pz - 0.35, (r.uniform(0.7, 1.2), 0.25, r.uniform(0.5, 0.8)), "Pedra", out=0.14,
              rot=Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "Y"))
    if chao:
        for _ in range(4):
            p = w.p(s + r.uniform(-larg / 2, larg / 2), 0, r.uniform(0.6, 1.8))
            k.box(p, (r.uniform(0.5, 1.0), r.uniform(0.5, 0.9), r.uniform(0.35, 0.6)), "Pedra",
                  rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "X"))


def porta_solta(k, w, s, z0, dw=3.6, dh=5.6, ang=0.85):
    """Vão escuro da porta com batente, e a folha pendurada numa dobradiça, aberta para fora."""
    w.box(k, s, z0, (dw, 0.3, dh), "Carvao", out=0.12)
    for x in (s - dw / 2 - 0.25, s + dw / 2 + 0.25):
        w.box(k, x, z0, (0.5, 0.6, dh + 0.2), "Madeira", out=0.3)
    w.box(k, s, z0 + dh, (dw + 1.0, 0.6, 0.5), "Madeira", out=0.3)
    hinge = w.p(s - dw / 2, z0 + 0.15, 0.4)
    d = (w.u * math.cos(ang) + w.n * math.sin(ang)).normalized()
    k.box(hinge + d * (dw * 0.45), (dw * 0.9, 0.35, dh * 0.92), "Tabuas",
          rot=w.R @ Rz(-ang) @ Matrix.Rotation(0.06, 3, "Y"))
    # tábua pregada em X caída na frente
    k.beam(w.p(s - dw * 0.2, z0 + 0.1, 1.6), w.p(s + dw * 0.6, z0 + 1.2, 2.6), 0.35, 0.9, "Tabuas")


def chamine_quebrada(k, x, y, top, nx, ny, **kw):
    """Chaminé de pedra com a coroa quebrada e pedras caídas no pé."""
    _CHAMINE(k, x, y, top, nx, ny, **kw)
    r = k.rnd
    shaft = kw.get("shaft", (3.6, 4.0))
    for _ in range(4):
        k.box((x + r.uniform(-shaft[0] / 2, shaft[0] / 2) * 0.8, y + r.uniform(-shaft[1] / 2, shaft[1] / 2) * 0.8, top + 1.4),
              (r.uniform(0.8, 1.4), r.uniform(0.8, 1.4), r.uniform(0.4, 1.1)), "Pedra", rot=Rz(r.uniform(0, 1.5)))
    for _ in range(5):
        k.box((x + nx * r.uniform(2.6, 4.5) + r.uniform(-1, 1), y + ny * r.uniform(2.6, 4.5) + r.uniform(-1, 1), 0),
              (r.uniform(0.7, 1.3), r.uniform(0.6, 1.1), r.uniform(0.4, 0.8)), "Pedra",
              rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "X"))


def entulho(k, x0, x1, y0, y1, tabuas=8, pedras=10, telhas=6, livre=()):
    """Tábuas, telhas e pedras caídas no chão do terreno (fora dos retângulos 'livre')."""
    r = k.rnd

    def ponto():
        for _ in range(30):
            x, y = r.uniform(x0, x1), r.uniform(y0, y1)
            if not any(a0 <= x <= a1 and b0 <= y <= b1 for (a0, a1, b0, b1) in livre):
                return x, y
        return x, y

    for _ in range(tabuas):
        x, y = ponto()
        L = r.uniform(2.5, 5.5)
        k.box((x, y, 0.05), (L, r.uniform(0.6, 1.0), 0.28), "Tabuas" if r.random() < 0.6 else "Madeira",
              rot=Rz(r.uniform(0, math.pi)) @ Matrix.Rotation(r.uniform(-0.12, 0.12), 3, "Y"))
    for _ in range(telhas):
        x, y = ponto()
        k.box((x, y, 0.05), (r.uniform(0.9, 1.4), r.uniform(0.6, 0.9), 0.22), "Carvao" if r.random() < 0.2 else "Pedra",
              rot=Rz(r.uniform(0, math.pi)) @ Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "X"))
    for _ in range(pedras):
        x, y = ponto()
        s = r.uniform(0.5, 1.2)
        k.box((x, y, 0), (s * r.uniform(0.8, 1.4), s, s * r.uniform(0.5, 0.8)), "Pedra",
              rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.3, 0.3), 3, "X"))


def viga_caida(k, a, b, w=0.7):
    """Viga quebrada encostada (de a no chão até b apoiada na parede/telhado)."""
    k.beam(a, b, w, w * 0.9, "Madeira")


# ---- destruição pesada (biblioteca quebrada e afins) ----------------------------------------------
def brecha(k, w, s0, s1, z0, z1, borda="Pedra", vigas=2, monte=True, out=0.1, bloco=1.0):
    """Parede desabada: vão escuro com contorno em degraus (cada fiada some numa largura diferente), blocos
    de alvenaria quebrados salientes na borda, vigas e um pedaço de assoalho atravessados lá dentro e um
    monte de entulho escorrendo para fora pelo pé."""
    r = k.rnd
    niveis = max(2, int(round((z1 - z0) / bloco)))
    hz = (z1 - z0) / niveis
    cs, meia = (s0 + s1) / 2, (s1 - s0) / 2
    Ls, Rs = [], []
    for i in range(niveis):
        t = i / (niveis - 1)
        larg = meia * (0.72 + 0.28 * math.sin(t * math.pi * 0.85)) * r.uniform(0.82, 1.05)
        if i >= niveis - 2:
            larg *= r.uniform(0.35, 0.65)
        off = r.uniform(-0.12, 0.12) * meia
        Ls.append(cs + off - larg)
        Rs.append(cs + off + larg)
    for i in range(niveis):
        z = z0 + i * hz
        w.box(k, (Ls[i] + Rs[i]) / 2, z, (Rs[i] - Ls[i], 0.14, hz + 0.03), "Carvao", out=out)
        for ed, sg in ((Ls[i], -1), (Rs[i], 1)):
            if r.random() < 0.85:
                bl = r.uniform(0.9, 1.6) * bloco
                w.box(k, ed + sg * bl * 0.1, z + r.uniform(-0.08, 0.08), (bl, 0.45, hz * r.uniform(0.8, 1.0)), borda,
                      out=out + 0.12, rot=Matrix.Rotation(r.uniform(-0.15, 0.15), 3, "Y"))
    # vigas e assoalho quebrados atravessando o vão
    for j in range(vigas):
        za = z0 + (z1 - z0) * r.uniform(0.55, 0.9)
        zb = z0 + (z1 - z0) * r.uniform(0.0, 0.3)
        ia, ib = min(niveis - 1, int((za - z0) / hz)), int((zb - z0) / hz)
        a = w.p(Ls[ia] + 0.3 if j % 2 == 0 else Rs[ia] - 0.3, za, out + 0.3)
        b = w.p(Rs[ib] + 0.6 if j % 2 == 0 else Ls[ib] - 0.6, zb, out + r.uniform(1.0, 2.5))
        k.beam(a, b, 0.55, 0.5, "Madeira")
    zm = z0 + (z1 - z0) * 0.45
    w.box(k, cs + r.uniform(-0.3, 0.3) * meia, zm, (meia * 1.2, 1.6, 0.3), "Tabuas", out=out + 0.6,
          rot=Matrix.Rotation(r.uniform(-0.25, 0.25), 3, "Y") @ Matrix.Rotation(r.uniform(0.1, 0.35), 3, "X"))
    if monte:
        for _ in range(int(10 + meia * 6)):
            s = r.uniform(Ls[0], Rs[0])
            d = r.uniform(0.3, 1.0) ** 1.5 * (2.0 + meia)
            hgt = max(0.0, (1.0 - d / (2.2 + meia)) * min(3.0, (z1 - z0) * 0.3))
            q = w.p(s, hgt * r.uniform(0.2, 0.9), out + d)
            sz = r.uniform(0.6, 1.5) * bloco
            m = r.random()
            k.box(q, (sz * r.uniform(0.9, 1.6), sz, sz * 0.6), borda if m < 0.55 else ("Reboco" if m < 0.8 else "Tabuas"),
                  rot=Rz(r.uniform(0, 3)) @ Matrix.Rotation(r.uniform(-0.5, 0.5), 3, "X"))


def caibros_espetados(k, c, yaw, half, z_e, z_r, holes, n=2):
    """Caibros quebrados espetados para cima nos buracos de um telhado (mesmo referencial de vila_parts.roof)."""
    r = k.rnd
    T = Rz(yaw)
    C = Vector((c[0], c[1], 0))
    for (side, hx0, hx1, hf0, hf1) in holes:
        for _ in range(n):
            x = r.uniform(hx0 + 0.4, hx1 - 0.4)
            xl = -x if side > 0 else x

            def ponto(f, lift=0.0):
                return C + T @ Vector((xl, side * half * (1 - f), z_e + (z_r - z_e) * f)) + Vector((0, 0, lift))

            a = ponto(hf0 + (hf1 - hf0) * 0.25, 0.2)
            b = ponto(min(1.0, hf1 + 0.05), r.uniform(1.2, 3.0)) + T @ Vector((r.uniform(-1.2, 1.2), 0, 0))
            k.beam(a, b, 0.42, 0.42, "Madeira")


def paineis_sem_reboco(k, w, s0, s1, z0, z1, frac=0.35, spacing=4.0):
    """Painéis de enxaimel com o reboco caído (vão escuro entre os postes, ripas à mostra)."""
    r = k.rnd
    n = max(1, int((s1 - s0) // spacing))
    for i in range(n):
        if r.random() > frac:
            continue
        a, b = s0 + (s1 - s0) * i / n + 0.45, s0 + (s1 - s0) * (i + 1) / n - 0.45
        za, zb = z0 + 0.5, z1 - 0.5
        if r.random() < 0.5:
            zb = za + (zb - za) * r.uniform(0.45, 0.8)
        w.box(k, (a + b) / 2, za, (b - a, 0.1, zb - za), "Carvao", out=0.06)
        for j in range(int((zb - za) / 0.7)):
            w.box(k, (a + b) / 2, za + 0.3 + j * 0.7, (b - a, 0.1, 0.18), "Tabuas", out=0.1)


def lampiao_inclinado(k, x, y, ang=0.0, tilt=0.35, h=6.5, name="Luz"):
    """Poste de lampião torto (aceso), inclinado tilt rad na direção ang."""
    d = Vector((math.cos(ang) * math.sin(tilt), math.sin(ang) * math.sin(tilt), math.cos(tilt)))
    base = Vector((x, y, 0))
    k.cyl(base, 0.5, 0.5, 8, "Ferro", r2=0.35)
    topo = base + Vector((0, 0, 0.4)) + d * (h - 0.4)
    k.beam(base + Vector((0, 0, 0.4)), topo, 0.3, 0.3, "Ferro")
    Rt = Rz(ang) @ Matrix.Rotation(tilt, 3, "Y") @ Rz(-ang)
    k.box(topo, (0.75, 0.75, 1.0), "Luz", rot=Rt)
    k.cyl(topo + d * 1.0, 0.6, 0.5, 4, "Ferro", r2=0.05, rot=Rt @ Rz(math.pi / 4))
    k.marker(name, topo + d * 0.5)
    for _ in range(4):  # calçamento levantado no pé
        k.box((x + r_(k, -1.4, 1.4), y + r_(k, -1.4, 1.4), 0.05), (1.2, 0.9, 0.3), "Pedra",
              rot=Rz(r_(k, 0, 3)) @ Matrix.Rotation(r_(k, 0.1, 0.4), 3, "X"))


def r_(k, a, b):
    return k.rnd.uniform(a, b)


def poligono_quebrado(poly, cantos, rnd, d=3.2):
    """Troca alguns cantos convexos de um polígono por um entalhe serrilhado (calçada quebrada na quina)."""
    out = []
    n = len(poly)
    for i, p in enumerate(poly):
        if i not in cantos:
            out.append(p)
            continue
        P0, A, Bn = Vector(p), Vector(poly[i - 1]), Vector(poly[(i + 1) % n])
        ua, ub = (A - P0).normalized(), (Bn - P0).normalized()
        da, db = d * rnd.uniform(0.8, 1.4), d * rnd.uniform(0.8, 1.4)
        out += [tuple(P0 + ua * da), tuple(P0 + ua * da * 0.55 + ub * db * 0.35), tuple(P0 + ua * da * 0.3 + ub * db * 0.7),
                tuple(P0 + ub * db)]
    return out
