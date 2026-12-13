"""ferreiro — oficina do ferreiro do print.

Térreo único de enxaimel com telhado de duas águas (cumeeira em X). A metade esquerda é a oficina aberta na
frente (postes, vigas, forja de pedra com fogo e chaminé no canto do fundo, fole, ferramentas na parede); a
direita é um cômodo fechado com porta, lampião e placa pendurada. Na frente: bigorna no toco, cocho de água,
rebolo, caixa de carvão e barras de ferro. Telheiro na lateral direita (barris, caixotes), janelas gradeadas e
roda de carroça nos fundos. Origem = centro do chão; frente = −Y.
"""
import vila_oficio as O
import vila_parts as P
from vila_parts import Wall

VIEW_SCALE = 46
VIEW_Z = 8

X0, X1, Y = -10.0, 10.0, 6.5
SPLIT = 0.5  # parede entre a oficina (x < SPLIT) e o cômodo
EAVE, RIDGE = 8.8, 15.0
FORGE = (-7.2, 1.2)  # forja no lado esquerdo aberto, virada para a frente
LWALL = 3.4  # a parede esquerda só existe atrás da forja (y > LWALL)


def shell(k):
    # piso de lajes (oficina e frente) e rodapé de pedra
    k.box(((X0 + X1) / 2, 0, -0.05), (X1 - X0, 2 * Y, 0.35), "Calcamento")
    k.box(((X0 + SPLIT) / 2, -Y - 2.8, -0.05), (SPLIT - X0, 5.6, 0.3), "Calcamento")
    k.box(((X0 + X1) / 2, Y - 0.3, 0), (X1 - X0 + 0.4, 1.0, 1.0), "Pedra")
    k.box((X0 + 0.3, (LWALL + Y) / 2, 0), (1.0, Y - LWALL + 0.4, 1.0), "Pedra")
    k.box(((SPLIT + X1) / 2, 0, 0), (X1 - SPLIT + 0.4, 2 * Y + 0.4, 1.0), "Pedra")
    # paredes de reboco: fundo, empena esquerda, cômodo
    k.box(((X0 + X1) / 2, Y - 0.25, 0), (X1 - X0, 0.5, EAVE), "Reboco")
    k.box((X0 + 0.25, (LWALL + Y) / 2, 0), (0.5, Y - LWALL, EAVE), "Reboco")
    k.box((X0 + 0.25, 0, EAVE - 0.9), (0.9, 2 * Y, 0.9), "Madeira")  # viga da lateral aberta
    k.box((X0 + 0.25, -1.6, 0), (0.8, 0.8, EAVE), "Madeira")
    k.box(((SPLIT + X1) / 2, 0, 0), (X1 - SPLIT, 2 * Y, EAVE), "Reboco")
    P.attic(k, ((X0 + X1) / 2, 0), 0.0, X1 - X0, Y, EAVE, RIDGE)
    # oficina aberta: postes da frente, viga, mãos-francesas, barrotes do forro
    fw = Wall((X0, -Y), (1, 0, 0), (0, -1, 0))
    posts = [0.35, 5.3, SPLIT - X0 - 0.35]
    for s in posts:
        fw.box(k, s, 0, (0.8, 0.8, EAVE), "Madeira", out=0.4)
    fw.box(k, (SPLIT - X0) / 2, EAVE - 0.9, (SPLIT - X0, 0.9, 0.9), "Madeira", out=0.45)
    for s in posts:
        for d in (-1, 1):
            if 0 < s + d * 1.6 < SPLIT - X0:
                k.beam(fw.p(s + d * 0.3, EAVE - 2.4, 0.45), fw.p(s + d * 1.6, EAVE - 0.9, 0.45), 0.4, 0.45, "Madeira",
                       up=fw.n)
    for i in range(5):
        x = X0 + 1.2 + i * 2.2
        k.box((x, 0, EAVE - 0.6), (0.5, 2 * Y, 0.6), "Madeira")


def timbers(k):
    # cômodo, frente: porta + janela gradeada
    rf = Wall((SPLIT, -Y), (1, 0, 0), (0, -1, 0))
    L = X1 - SPLIT
    P.timber_wall(k, rf, L, 0.0, EAVE, [(4.2, 3.0, 0.0, 6.2), (7.9, 2.0, 3.2, 5.6)], sill=False)
    P.door(k, rf, 4.2, 0.3, dw=3.0, dh=5.8)
    O.barred_window(k, rf, 7.9, 3.2, 2.0, 2.4)
    P.lamp(k, rf, 1.9, 4.6)
    P.steps(k, rf, 4.2, 3.6, n=1, rise=0.35)
    # parede entre oficina e cômodo (vista da oficina) com ferramentas
    sp = Wall((SPLIT, Y), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, sp, 2 * Y, 0.0, EAVE, [], sill=False)
    O.tool_rack(k, sp, 6.5, 11.5, 5.6)
    # fundo por dentro da oficina: ferramentas
    bi = Wall((X0 + 0.5, Y - 0.5), (1, 0, 0), (0, -1, 0))
    O.tool_rack(k, bi, 6.2, 9.4, 5.8)
    # fundos (s = 0 em x = 10): duas janelas gradeadas no cômodo, uma na oficina
    bk = Wall((X1, Y), (-1, 0, 0), (0, 1, 0))
    ops = [(3.0, 2.4, 3.0, 5.4), (6.6, 2.4, 3.0, 5.4), (13.5, 2.4, 3.0, 5.4)]
    P.timber_wall(k, bk, X1 - X0, 1.0, EAVE, ops)
    for (s, ww, zb, zt) in ops:
        O.barred_window(k, bk, s, zb, ww, zt - zb)
    # empenas
    lw = Wall((X0, Y), (0, -1, 0), (-1, 0, 0))
    P.timber_wall(k, lw, Y - LWALL, 1.0, EAVE, [], braces=False)
    P.gable_timber(k, lw, Y, EAVE, RIDGE)
    rw = Wall((X1, -Y), (0, 1, 0), (1, 0, 0))
    P.timber_wall(k, rw, 2 * Y, 1.0, EAVE, [(Y + 2.5, 2.2, 3.2, 5.6)])
    O.barred_window(k, rw, Y + 2.5, 3.2, 2.2, 2.4)
    P.gable_timber(k, rw, Y, EAVE, RIDGE)
    for (x, y) in ((X0, Y), (X1, -Y), (X1, Y)):
        k.box((x, y, 0), (0.9, 0.9, EAVE), "Madeira")


def workshop(k):
    O.forge(k, FORGE[0], FORGE[1], top=18.5)
    O.bellows(k, -3.0, 2.6, 0.0)
    O.anvil(k, -3.4, -2.8, 0.3)
    O.coal_bin(k, -1.4, 4.2, 0.0, 1.8)
    P.barrel(k, -4.6, 5.2, 0.8)
    fw = Wall((X0, -Y - 0.4), (1, 0, 0), (0, -1, 0))
    O.hanging_sign(k, fw, 5.3, 7.0)


def outside(k):
    O.trough(k, -6.8, -9.6, 0.05)
    O.anvil(k, -2.6, -8.6, -0.25)
    O.grindstone(k, 3.0, -10.2, 0.2)
    O.coal_bin(k, X0 - 1.6, -4.6, 0.1, 2.0)
    O.ingots(k, -9.6, -11.4, 0.3)
    P.barrel(k, 9.0, -8.4, 0.9)
    # telheiro na empena direita, com barris e caixotes
    rw = Wall((X1, -Y), (0, 1, 0), (1, 0, 0))
    P.woodshed(k, rw, 0.4, 2 * Y - 0.4, 3.6, 6.8, logs=False)
    P.barrel(k, X1 + 1.6, -3.0)
    P.barrel(k, X1 + 1.5, -0.6, 0.85)
    P.crate(k, X1 + 1.8, 2.6, 1.9, 0.1)
    P.crate(k, X1 + 1.8, 2.6, 1.4, 0.5, z=1.9)
    P.crate(k, X1 + 1.7, 4.9, 1.6, -0.2)
    # fundos: roda de carroça, carvão, barras de ferro
    bk = Wall((X1, Y), (-1, 0, 0), (0, 1, 0))
    O.cart_wheel(k, bk, 16.6)
    O.coal_bin(k, X0 - 1.4, Y + 0.4, 0.2, 2.0)
    O.ingots(k, 1.0, Y + 2.2, 0.1)
    P.tufts(k, [(-14, -9), (-13, 7), (14, -9), (14.5, 8), (0, 9.2), (6, -12.4)])


def build(k):
    P.ground_round(k, 0.5, -2.0, 16.5, 12.5, p=5.0)
    shell(k)
    timbers(k)
    P.roof(k, ((X0 + X1) / 2, 0), 0.0, X1 - X0, Y, EAVE, RIDGE, ov_x=1.3, ov_y=1.0, moss=5)
    workshop(k)
    outside(k)
