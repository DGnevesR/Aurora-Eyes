"""ui_frames — molduras e placas da interface (estilo das referências do usuário, 2026-12-13):
ferro escuro com aros de bronze, cantoneiras com gema, pergaminho queimado, faixa de título com
volutas, aro do minimapa com runas e escudos N/E/S/O.

Cada função monta a cena (1 unidade = 100 px, centro na origem) e devolve (largura_px, altura_px).
As que viram 9-slice no Roblox têm os enfeites só nos cantos (as bordas esticam sem deformar);
o recorte (SliceCenter) de cada uma está em SLICES.
"""
import math

import ui_kit as U
from ui_kit import rgb

# Recorte 9-slice (px): esquerda, cima, direita, baixo → Rect(x0, y0, x1, y1) no Roblox
SLICES = {
    "Moldura": (84, 84, 428, 428),
    "Pergaminho": (110, 110, 402, 402),
    "Cartao": (26, 26, 486, 102),
    "Aba": (18, 18, 238, 46),
    "AbaAtiva": (18, 18, 238, 46),
    "Tecla": (16, 16, 48, 48),
    "TeclaAtiva": (16, 16, 48, 48),
    "Barra": (22, 20, 436, 44),
    "Placa": (22, 22, 170, 42),
}


def _mats():
    return dict(iron=U.iron(), bronze=U.bronze(), gold=U.gold())


def _corner_plate(m, x, y, s, gem_color, z0=0.12):
    """Cantoneira: placa de bronze chanfrada + gema + 2 rebites."""
    U.prism("CantoP", U.rect_pts(x, y, s, s, s * 0.28), 0.06, z0, m["bronze"], 0.015)
    U.prism("CantoI", U.rect_pts(x, y, s * 0.62, s * 0.62, s * 0.18), 0.05, z0 + 0.06, m["iron"], 0.012)
    gm = U.gem("Gema", gem_color, 0.9)
    U.prism("CantoG", U.circle_pts(x, y, s * 0.14, 8, math.pi / 8), s * 0.1, z0 + 0.1, gm, s * 0.05)
    U.glow("CantoH", x, y, s * 0.3, gem_color, 0.6, z0 + 0.105)
    for dx, dy in ((-1, 1), (1, -1)):
        U.stud("CantoR", x + dx * s * 0.36, y + dy * s * 0.36, s * 0.07, m["gold"], z0 + 0.06)


def moldura():
    """Painel 512×512: borda de ferro com sulco central, aros de bronze, cantoneiras com gema."""
    m = _mats()
    W = 5.12
    U.frame("Ferro", 0, 0, W, W, 0.46, 0.1, m["iron"], chamfer=0.22, inner_chamfer=0.05, bev=0.025)
    U.frame("AroFora", 0, 0, W, W, 0.07, 0.13, m["bronze"], chamfer=0.22, bev=0.015)
    U.frame("AroDentro", 0, 0, W - 0.8, W - 0.8, 0.07, 0.13, m["bronze"], inner_chamfer=0.04, bev=0.015)
    U.frame("Sulco", 0, 0, W - 0.42, W - 0.42, 0.035, 0.115, m["gold"], bev=0.008)
    for sx in (-1, 1):
        for sy in (-1, 1):
            _corner_plate(m, sx * (W / 2 - 0.4), sy * (W / 2 - 0.4), 0.72, rgb(200, 60, 24))
    return 512, 512


def pergaminho():
    U.plane("Perg", 0, 0, 5.12, 5.12, U.parchment("PergM", 5.12, 5.12, edge=0.5, ragged=0.05))
    return 512, 512


def cartao():
    """Cartão de magia 512×128: pergaminho mais escuro com filete de madeira e rebites nos cantos."""
    W, H = 5.12, 1.28
    U.plane("Perg", 0, 0, W, H, U.parchment("CartM", W, H, edge=0.16, light=rgb(220, 198, 156),
                                             mid=rgb(196, 170, 124), burnt=rgb(120, 82, 46), ragged=0.0001))
    wd = U.wood("Filete", rgb(52, 32, 18), rgb(96, 62, 34), 3)
    U.frame("Filete", 0, 0, W - 0.04, H - 0.04, 0.07, 0.05, wd, bev=0.012)
    br = U.bronze()
    for sx in (-1, 1):
        for sy in (-1, 1):
            U.stud("Reb", sx * (W / 2 - 0.13), sy * (H / 2 - 0.13), 0.05, br, 0.03)
    return 512, 128


def _slot(w, h, active, border=0.045):
    m = _mats()
    lt = U.leather()
    U.prism("Fundo", U.rect_pts(0, 0, w - 0.02, h - 0.02, 0.05), 0.04, 0, lt, 0.01)
    U.frame("Aro", 0, 0, w, h, border, 0.07, m["bronze"], chamfer=0.05, inner_chamfer=0.03, bev=0.012)
    if active:
        U.frame("Brasa", 0, 0, w - 2 * border, h - 2 * border, 0.03, 0.06,
                U.emit("BrasaM", rgb(255, 140, 40), 4.0), bev=0.005)


def aba():
    _slot(2.56, 0.64, False)
    return 256, 64


def aba_ativa():
    _slot(2.56, 0.64, True)
    return 256, 64


def tecla():
    _slot(0.64, 0.64, False, 0.06)
    return 64, 64


def tecla_ativa():
    _slot(0.64, 0.64, True, 0.06)
    return 64, 64


def barra():
    """Moldura da barra de Vida/Mana 512×64: ferro com aro de bronze, ponta em seta à direita, miolo vazio."""
    m = _mats()
    H = 0.64

    def shape(x0, x1, h, tip):
        return [(x0, -h / 2), (x1 - tip, -h / 2), (x1, 0), (x1 - tip, h / 2), (x0, h / 2)]
    outer = shape(-2.56, 2.56, H, 0.34)
    inner = list(reversed(shape(-2.46, 2.36, H - 0.2, 0.24)))
    U.prism("Ferro", outer, 0.08, 0, m["iron"], 0.02, holes=[inner])
    rim_o = shape(-2.56, 2.56, H, 0.34)
    rim_i = list(reversed(shape(-2.52, 2.5, H - 0.08, 0.3)))
    U.prism("Bronze", rim_o, 0.1, 0, m["bronze"], 0.012, holes=[rim_i])
    U.stud("Ponta", 2.3, 0, 0.07, m["gold"], 0.08)
    return 512, 64


def placa():
    m = _mats()
    U.prism("Bronze", U.rect_pts(0, 0, 1.92, 0.64, 0.12), 0.06, 0, m["bronze"], 0.015)
    U.prism("Ferro", U.rect_pts(0, 0, 1.68, 0.44, 0.08), 0.05, 0.06, m["iron"], 0.012)
    return 192, 64


def retrato():
    """Aro do retrato 256×256 com rebites e a gema de coração (Vida)."""
    m = _mats()
    U.ring("Ferro", 0, 0, 1.27, 1.0, 0.1, m["iron"], bev=0.02)
    U.ring("BronzeF", 0, 0, 1.27, 1.19, 0.13, m["bronze"], bev=0.012)
    U.ring("BronzeD", 0, 0, 1.06, 0.98, 0.13, m["gold"], bev=0.01)
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        if i == 0:
            continue
        U.stud("Reb", math.cos(a) * 1.13, math.sin(a) * 1.13, 0.045, m["gold"], 0.1)
    # coração (Vida) no alto à direita
    import mathutils
    hx, hy = math.cos(math.radians(40)) * 1.12, math.sin(math.radians(40)) * 1.12
    pts = []
    for i in range(48):
        t = 2 * math.pi * i / 48
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((hx + x * 0.011, hy + y * 0.011))
    U.prism("CoracaoB", [(hx + (x - hx) * 1.25, hy + (y - hy) * 1.25) for x, y in pts], 0.05, 0.1, m["bronze"], 0.01)
    U.prism("Coracao", pts, 0.08, 0.14, U.gem("Rubi", rgb(230, 30, 50), 2.0), 0.03)
    U.glow("CoracaoH", hx, hy, 0.4, rgb(255, 60, 60), 1.0, 0.13)
    return 256, 256


def slot():
    """Moldura do espaço da barra de magias 256×256 (miolo vazio: o ícone fica por baixo)."""
    m = _mats()
    W = 2.56
    U.frame("Bronze", 0, 0, W, W, 0.24, 0.1, m["bronze"], chamfer=0.26, inner_chamfer=0.06, bev=0.025)
    U.frame("Ouro", 0, 0, W - 0.36, W - 0.36, 0.06, 0.13, m["gold"], inner_chamfer=0.04, bev=0.012)
    U.frame("Ferro", 0, 0, W - 0.08, W - 0.08, 0.06, 0.12, m["iron"], chamfer=0.23, bev=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            U.stud("Reb", sx * 1.04, sy * 1.04, 0.07, m["gold"], 0.1)
    return 256, 256


def fechar():
    m = _mats()
    red = U.metal("Rubro", rgb(90, 18, 16), rgb(150, 36, 28), rough=0.4)
    U.prism("Fundo", U.rect_pts(0, 0, 0.6, 0.6, 0.08), 0.05, 0, red, 0.012)
    U.frame("Aro", 0, 0, 0.64, 0.64, 0.06, 0.08, m["bronze"], chamfer=0.1, inner_chamfer=0.05, bev=0.01)
    U.text("X", "X", 0.42, 0, -0.01, m["gold"], 0.04, 0.05)
    return 64, 64


def _volute(m, sx, cx, cy, scale):
    """Voluta de bronze (espiral) com duas penas — enfeite lateral da faixa."""
    sp = U.spiral(cx, cy, 0.04 * scale, 0.42 * scale, 1.6, a0=math.pi * (0 if sx > 0 else 1), sign=-sx)
    U.sweep2d("Voluta", list(reversed(sp)), lambda t: 0.04 + 0.1 * t, 0.07, m["bronze"], 0.02, 0.012)
    for k in range(3):
        ang = math.radians(15 + k * 22)
        pts = []
        for i in range(10):
            t = i / 9
            r = 0.3 + t * (1.15 - k * 0.18) * scale
            a = ang + t * 0.35
            pts.append((cx + sx * math.cos(a) * r, cy + math.sin(a) * r * 0.75 - 0.05 * scale))
        U.sweep2d("Pena", pts, lambda t: 0.16 * (1 - t) ** 0.8 + 0.01, 0.05, m["iron"], 0.0, 0.012)
        U.sweep2d("PenaB", pts, lambda t: 0.04 * (1 - t) + 0.005, 0.07, m["gold"], 0.0, 0.006)


def faixa():
    """Faixa de título 1024×192: placa com pontas, aro de bronze, volutas e penas dos lados."""
    m = _mats()

    def banner(w, h, tip):
        return [(-w / 2, 0), (-w / 2 + tip, -h / 2), (w / 2 - tip, -h / 2), (w / 2, 0), (w / 2 - tip, h / 2), (-w / 2 + tip, h / 2)]
    U.prism("Bronze", banner(7.0, 1.1, 0.45), 0.08, 0, m["bronze"], 0.02)
    U.prism("Ferro", banner(6.7, 0.86, 0.36), 0.06, 0.08, m["iron"], 0.015)
    U.prism("Filete", banner(6.5, 0.7, 0.3), 0.012, 0.14, m["gold"], 0.004,
            holes=[list(reversed(banner(6.42, 0.62, 0.28)))])
    for sx in (-1, 1):
        _volute(m, sx, sx * 3.75, 0.05, 1.0)
        U.stud("Gema", sx * 3.25, 0, 0.1, U.gem("GemaF", rgb(255, 140, 40), 3.0), 0.1)
        U.glow("GemaH", sx * 3.25, 0, 0.3, rgb(255, 140, 40), 1.0, 0.12)
    return 1024, 192


def bussola():
    """Aro do minimapa 1024×1024: ferro com runas, braçadeiras, rebites e escudos N/E/S/O.
    Miolo transparente até o raio 4,12 (412 px de 512 → 0,805 do raio)."""
    m = _mats()
    U.ring("Ferro", 0, 0, 4.92, 4.22, 0.12, m["iron"], n=192, bev=0.03)
    U.ring("AroF", 0, 0, 5.0, 4.88, 0.15, m["bronze"], n=192, bev=0.015)
    U.ring("AroD", 0, 0, 4.3, 4.12, 0.15, m["bronze"], n=192, bev=0.015)
    U.ring("Filete", 0, 0, 4.39, 4.35, 0.13, m["gold"], n=192, bev=0.006)
    rune_mat = U.emit("RunaM", rgb(214, 160, 80), 1.2)
    runes = "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ"
    k = 0
    for i in range(72):
        a = math.pi / 2 - 2 * math.pi * i / 72
        deg = (i * 5) % 90
        if deg < 12 or deg > 78:  # deixa espaço para os escudos
            continue
        o = U.text("Runa", runes[k % len(runes)], 0.3, math.cos(a) * 4.62, math.sin(a) * 4.62, rune_mat, 0.02, 0.12,
                   font=U.FONT_RUNES)
        o.rotation_euler = (0, 0, a - math.pi / 2)
        k += 1
    # braçadeiras nas diagonais
    for i in range(4):
        a = math.radians(45 + 90 * i)
        cx, cy = math.cos(a) * 4.58, math.sin(a) * 4.58
        o = U.prism("Bracadeira", U.rect_pts(0, 0, 0.55, 1.05, 0.08), 0.08, 0.12, m["iron"], 0.02)
        o.location = (cx, cy, 0)
        o.rotation_euler = (0, 0, a - math.pi / 2)
        b = U.prism("BracB", U.rect_pts(0, 0, 0.62, 1.12, 0.1), 0.06, 0.1, m["bronze"], 0.015)
        b.location = (cx, cy, 0)
        b.rotation_euler = (0, 0, a - math.pi / 2)
        for d in (-0.32, 0.32):
            U.stud("Reb", cx + math.cos(a) * d, cy + math.sin(a) * d, 0.08, m["gold"], 0.2)
    # escudos com as letras
    for letter, ang in (("N", 90), ("E", 0), ("S", 270), ("O", 180)):
        a = math.radians(ang)
        cx, cy = math.cos(a) * 4.62, math.sin(a) * 4.62

        def shield(w, h):
            return [(-w / 2, h / 2), (w / 2, h / 2), (w / 2, -h * 0.05), (0, -h / 2), (-w / 2, -h * 0.05)]
        U.prism("EscudoB", [(cx + x, cy + y) for x, y in shield(1.18, 1.42)], 0.1, 0.12, m["bronze"], 0.025)
        U.prism("EscudoF", [(cx + x, cy + y + 0.02) for x, y in shield(0.92, 1.12)], 0.06, 0.22, m["iron"], 0.015)
        U.text("Letra", letter, 0.62, cx, cy + 0.08, m["gold"], 0.06, 0.28)
        for dx in (-0.42, 0.42):
            U.stud("RebE", cx + dx, cy + 0.56, 0.06, m["gold"], 0.22)
    return 1024, 1024


BUILDERS = {
    "Moldura": moldura,
    "Pergaminho": pergaminho,
    "Cartao": cartao,
    "Aba": aba,
    "AbaAtiva": aba_ativa,
    "Tecla": tecla,
    "TeclaAtiva": tecla_ativa,
    "Barra": barra,
    "Placa": placa,
    "Retrato": retrato,
    "Slot": slot,
    "Fechar": fechar,
    "Faixa": faixa,
    "Bussola": bussola,
}


# =============================================================================================
# Versão fiel às referências (2026-12-13, pedido do usuário): filigrana nos cantos, faixa de runas,
# cabeças de dragão na faixa do título, livro aberto, faixa pequena do inventário.
# =============================================================================================
def _filigree_corner(m, sx, sy, cx, cy, s):
    """Cantoneira de bronze em L com volutas e gema, virada para o canto (sx, sy)."""
    L = s * 1.0
    w = s * 0.16
    # braços do L ao longo das bordas
    U.prism("FiliH", U.rect_pts(cx - sx * (L / 2 - w / 2), cy, L, w, w * 0.3), 0.05, 0.12, m["bronze"], 0.012)
    U.prism("FiliV", U.rect_pts(cx, cy - sy * (L / 2 - w / 2), w, L, w * 0.3), 0.05, 0.12, m["bronze"], 0.012)
    # volutas que entram no painel
    for k, (dx, dy) in enumerate(((-sx, 0), (0, -sy))):
        bx, by = cx + dx * L * 0.62, cy + dy * L * 0.62
        sp = U.spiral(bx - sy * dy * 0 + (-sx * 0.0), by, 0.02 * s, 0.2 * s, 1.3,
                      a0=math.atan2(sy, sx) + (0.8 if k == 0 else -0.8), sign=(1 if k == 0 else -1) * sx * sy)
        U.sweep2d("Voluta", list(reversed(sp)), lambda t: 0.02 * s + 0.05 * s * t, 0.05, m["gold"], 0.13, 0.008)
    # losango com gema no canto
    U.prism("FiliL", [(cx, cy + s * 0.3), (cx + s * 0.3, cy), (cx, cy - s * 0.3), (cx - s * 0.3, cy)], 0.07, 0.12, m["bronze"], 0.015)
    U.prism("FiliG", U.circle_pts(cx, cy, s * 0.13, 8, math.pi / 8), 0.05, 0.19, U.gem("Gema", rgb(150, 40, 20), 0.35), 0.02)
    for d in (0.55, 0.85):
        U.stud("Reb", cx - sx * L * d, cy, 0.04 * s * 2.2, m["gold"], 0.17)
        U.stud("Reb", cx, cy - sy * L * d, 0.04 * s * 2.2, m["gold"], 0.17)


def moldura_fiel():
    """Painel 512×512: ferro gasto grosso com sulco de ouro e cantoneiras de filigrana."""
    m = _mats()
    W = 5.12
    U.frame("Ferro", 0, 0, W, W, 0.44, 0.1, m["iron"], chamfer=0.12, inner_chamfer=0.03, bev=0.03)
    U.frame("AroFora", 0, 0, W, W, 0.06, 0.13, m["bronze"], chamfer=0.12, bev=0.015)
    U.frame("AroDentro", 0, 0, W - 0.78, W - 0.78, 0.06, 0.13, m["bronze"], inner_chamfer=0.03, bev=0.015)
    U.frame("Sulco", 0, 0, W - 0.42, W - 0.42, 0.03, 0.115, m["gold"], bev=0.008)
    for sx in (-1, 1):
        for sy in (-1, 1):
            _filigree_corner(m, sx, sy, sx * (W / 2 - 0.3), sy * (W / 2 - 0.3), 0.78)
    return 512, 512


def runas():
    """Faixa de runas 512×48 (repete lado a lado no topo do painel): ferro com runas entalhadas."""
    m = _mats()
    W, H = 5.12, 0.48
    U.prism("Fundo", U.rect_pts(0, 0, W + 0.02, H), 0.05, 0, m["iron"], 0.0)
    for y in (-H / 2 + 0.03, H / 2 - 0.03):
        U.prism("Fio", U.rect_pts(0, y, W + 0.02, 0.05), 0.06, 0.0, m["bronze"], 0.0)
    mat = U.emit("RunaM", rgb(196, 150, 86), 1.0)
    runes = "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃ"
    for i in range(12):
        x = -W / 2 + W / 24 + i * W / 12
        U.text("R", runes[i], 0.3, x, -0.01, mat, 0.02, 0.05, font=U.FONT_RUNES)
    return 512, 48


def _dragon_head(m, sx, cx, cy, s):
    """Cabeça de dragão de perfil, boca aberta, virada para fora (sx = ±1): crânio de ferro com placa de
    bronze, mandíbula, dentes, sobrancelha, dois chifres para trás, babados na bochecha e olho em brasa."""
    def tf(pts):
        out = [(cx + sx * x * s, cy + y * s) for x, y in pts]
        return out if sx > 0 else list(reversed(out))
    skull = [(-0.05, -0.1), (0.08, 0.18), (0.28, 0.3), (0.46, 0.33), (0.56, 0.24), (0.8, 0.18), (1.04, 0.13),
             (1.1, 0.05), (1.02, -0.01), (0.8, 0.01), (0.58, -0.03), (0.3, -0.08)]
    jaw = [(0.25, -0.1), (0.58, -0.06), (0.92, -0.14), (0.96, -0.2), (0.7, -0.25), (0.42, -0.27), (0.18, -0.22)]
    neck = [(-0.45, -0.3), (0.12, -0.24), (0.1, 0.22), (-0.45, 0.32)]
    U.prism("Pescoco", tf(neck), 0.07, 0.06, m["iron"], 0.02)
    for i in range(4):  # escamas do pescoço
        x0 = -0.38 + i * 0.13
        U.prism("Escama", tf([(x0, 0.27), (x0 + 0.1, 0.25), (x0 + 0.05, 0.12)]), 0.03, 0.13, m["bronze"], 0.006)
    U.prism("Cranio", tf(skull), 0.09, 0.1, m["iron"], 0.025)
    U.prism("CranioB", tf([(0.3 + (x - 0.3) * 0.7, 0.1 + (y - 0.1) * 0.55) for x, y in skull]), 0.03, 0.19, m["bronze"], 0.01)
    U.prism("Mandibula", tf(jaw), 0.08, 0.09, m["iron"], 0.02)
    U.prism("MandibulaB", tf([(0.3 + (x - 0.3) * 0.85, -0.17 + (y + 0.17) * 0.5) for x, y in jaw]), 0.03, 0.17, m["bronze"], 0.008)
    bone = U.emit("Osso", rgb(232, 222, 198), 1.0)
    for i in range(5):  # dentes de cima e de baixo
        x0 = 0.5 + i * 0.1
        U.prism("DenteC", tf([(x0, 0.0), (x0 + 0.05, -0.01), (x0 + 0.02, -0.09)]), 0.02, 0.2, bone, 0.0)
        if i < 4:
            U.prism("DenteB", tf([(x0 + 0.02, -0.1), (x0 + 0.07, -0.11), (x0 + 0.05, -0.03)]), 0.02, 0.2, bone, 0.0)
    U.prism("Sobrancelha", tf([(0.36, 0.3), (0.62, 0.26), (0.74, 0.2), (0.5, 0.2)]), 0.04, 0.19, m["gold"], 0.008)
    for k, (bx, by, ex, ey, r) in enumerate(((0.42, 0.3, -0.55, 0.5, 0.1), (0.2, 0.24, -0.6, 0.26, 0.07))):
        pts = [(cx + sx * (bx + (ex - bx) * t) * s, cy + (by + (ey - by) * t + 0.14 * math.sin(math.pi * t)) * s)
               for t in [i / 13 for i in range(14)]]
        U.sweep2d("Chifre", pts, lambda t: r * s * (1 - t) ** 0.9 + 0.012, 0.07, m["bronze"] if k == 0 else m["iron"], 0.14, 0.012)
        U.sweep2d("ChifreF", pts[:-2], lambda t: r * 0.3 * s * (1 - t) + 0.005, 0.08, m["gold"], 0.15, 0.004)
    for i in range(3):  # babados da bochecha
        a = math.radians(200 + i * 18)
        U.prism("Babado", tf([(0.14, -0.04 - i * 0.04), (0.14 + math.cos(a) * 0.42, -0.06 + math.sin(a) * 0.32), (0.22, -0.1 - i * 0.04)]),
                0.04, 0.12, m["bronze"], 0.008)
    U.prism("Narina", tf(U.circle_pts(0.98, 0.08, 0.025, 8)), 0.02, 0.2, U.emit("Escuro", rgb(20, 12, 8), 1.0), 0.0)
    ex, ey = cx + sx * 0.6 * s, cy + 0.17 * s
    U.prism("Olho", U.circle_pts(ex, ey, 0.05 * s, 10), 0.05, 0.22, U.gem("OlhoG", rgb(255, 120, 20), 2.4), 0.01)
    U.glow("OlhoH", ex, ey, 0.17 * s, rgb(255, 120, 20), 0.9, 0.215)


def faixa_fiel():
    """Faixa do título 1024×224: placa com pontas, filete de ouro, cabeças de dragão dos lados."""
    m = _mats()

    def banner(w, h, tip):
        return [(-w / 2, 0), (-w / 2 + tip, -h / 2), (w / 2 - tip, -h / 2), (w / 2, 0), (w / 2 - tip, h / 2), (-w / 2 + tip, h / 2)]
    U.prism("Bronze", banner(5.9, 1.2, 0.45), 0.08, 0, m["bronze"], 0.02)
    U.prism("Ferro", banner(5.62, 0.96, 0.36), 0.06, 0.08, m["iron"], 0.015)
    U.prism("Filete", banner(5.42, 0.78, 0.3), 0.012, 0.14, m["gold"], 0.004, holes=[list(reversed(banner(5.34, 0.7, 0.28)))])
    for sx in (-1, 1):
        _dragon_head(m, sx, sx * 2.85, -0.05, 2.05)
    return 1024, 288


def faixa_pequena():
    """Faixa do 'Inventário de Magia' 768×112: placa com pontas e volutas pequenas."""
    m = _mats()

    def banner(w, h, tip):
        return [(-w / 2, 0), (-w / 2 + tip, -h / 2), (w / 2 - tip, -h / 2), (w / 2, 0), (w / 2 - tip, h / 2), (-w / 2 + tip, h / 2)]
    U.prism("Bronze", banner(6.2, 0.9, 0.38), 0.08, 0, m["bronze"], 0.02)
    U.prism("Ferro", banner(5.94, 0.68, 0.3), 0.06, 0.08, m["iron"], 0.015)
    for sx in (-1, 1):
        sp = U.spiral(sx * 3.35, 0.0, 0.03, 0.3, 1.4, a0=math.pi * (0 if sx > 0 else 1), sign=-sx)
        U.sweep2d("Voluta", list(reversed(sp)), lambda t: 0.03 + 0.08 * t, 0.07, m["bronze"], 0.02, 0.012)
    return 768, 112


def livro():
    """Livro aberto brilhando 256×192 (fica em cima da faixa do título)."""
    m = _mats()
    U.glow("Luz", 0, 0.2, 1.1, rgb(255, 190, 90), 1.5, -0.1)
    cover = U.metal("Capa", rgb(80, 40, 22), rgb(130, 70, 36), 0.6, 0.3, 6, 0.2)
    for sx in (-1, 1):
        U.prism("Capa", [(0, -0.55), (sx * 1.08, -0.42), (sx * 1.1, 0.5), (0, 0.38)], 0.06, 0, cover, 0.02)
        pg = U.emit("Pag", rgb(248, 232, 196), 1.25)
        U.prism("Pag", [(0, -0.47), (sx * 0.98, -0.36), (sx * 1.0, 0.44), (0, 0.33)], 0.05, 0.06, pg, 0.0)
        for i in range(4):
            y = 0.18 - i * 0.15
            U.prism("Linha", U.rect_pts(sx * 0.5, y, 0.7, 0.025), 0.01, 0.115, U.emit("Tinta", rgb(160, 120, 80), 1.0), 0.0)
        U.prism("Canto", [(sx * 1.1, 0.5), (sx * 0.85, 0.48), (sx * 1.09, 0.25)], 0.03, 0.07, m["gold"], 0.005)
    U.prism("Lombo", U.rect_pts(0, -0.06, 0.06, 0.9), 0.04, 0.11, m["gold"], 0.01)
    for i in range(7):
        a = math.radians(40 + i * 16.6)
        U.sweep2d("Raio", [(math.cos(a) * 0.3, 0.3 + math.sin(a) * 0.3), (math.cos(a) * 0.9, 0.3 + math.sin(a) * 0.75)],
                  lambda t: 0.05 * (1 - t) + 0.004, 0.004, U.emit("RaioM", rgb(255, 220, 140), 2.0), 0.13, 0.0)
    return 256, 192


BUILDERS["Moldura"] = moldura_fiel
BUILDERS["Faixa"] = faixa_fiel
BUILDERS["FaixaPequena"] = faixa_pequena
BUILDERS["Runas"] = runas
BUILDERS["Livro"] = livro
