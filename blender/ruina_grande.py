"""ruina_grande — casa grande meio destruída (vilas em ruína): o sobrado da vila (casa_media.py: térreo de
pedra, andar de cima em enxaimel, água-furtada, ala com sacada, telheiro de lenha) com o telhado aberto,
janelas quebradas, porta solta, chaminé quebrada, reboco rachado e entulho.
  blender --background --factory-startup --python blender/vila_build.py -- ruina_grande
"""
import casa_media as M
import vila_parts as P
import vila_ruina as R
from vila_parts import Wall

VIEW_SCALE = M.VIEW_SCALE
VIEW_Z = M.VIEW_Z

# buracos de cada telhado, na ordem em que casa_media chama P.roof (principal, ala, água-furtada)
BURACOS = [
    [(-1, 1.5, 7.0, 0.3, 0.9), (1, -7.5, -2.0, 0.45, 0.97)],
    [(1, -3.5, 3.0, 0.35, 0.92), (-1, 2.0, 6.0, 0.55, 0.95)],
    [],
]


def build(k):
    orig = {n: getattr(P, n) for n in ("roof", "window", "attic", "chimney", "door")}
    conta = {"roof": 0, "window": 0}

    def roof(*a, **kw):
        i = conta["roof"]
        conta["roof"] += 1
        kw.setdefault("holes", BURACOS[i] if i < len(BURACOS) else [])
        return orig["roof"](*a, **kw)

    def window(*a, **kw):
        conta["window"] += 1
        kw.setdefault("broken", conta["window"] % 3 != 1)  # 2 de cada 3 quebradas
        return orig["window"](*a, **kw)

    def attic(*a, **kw):
        kw.setdefault("inner", "Carvao")
        return orig["attic"](*a, **kw)

    def chimney(k_, x, y, top, nx, ny, **kw):
        return R.chamine_quebrada(k_, x, y, top - 3.0, nx, ny, **kw)

    def door(k_, w, s, z0, dw=4.0, dh=7.0, out0=0.0):
        return R.porta_solta(k_, w, s, z0, dw=dw, dh=dh)

    P.roof, P.window, P.attic, P.chimney, P.door = roof, window, attic, chimney, door
    try:
        M.build(k)
    finally:
        for n, f in orig.items():
            setattr(P, n, f)
    # reboco rachado e pedra à mostra
    front = Wall((M.MX0, -M.MY), (1, 0, 0), (0, -1, 0))
    back = Wall((M.MX1, M.MY), (-1, 0, 0), (0, 1, 0))
    R.rombo(k, front, 1.8, 3.2, larg=2.0, alt=2.0)
    R.rombo(k, back, 4.2, 3.6, larg=2.4, alt=2.2)
    up_front = Wall((M.MX0 - M.J, -M.MY - M.J), (1, 0, 0), (0, -1, 0))
    for (s, z) in ((6.6, 12.4), (12.5, 13.0), (18.0, 10.4)):
        R.rachadura(k, up_front, s, z, 2.4)
    R.entulho(k, -20.5, 22.5, -15.5, 13.0, tabuas=12, pedras=14, telhas=10,
              livre=[(M.MX0 - 1, M.WX1 + 1, -M.WY - 1, M.WY + 1), (M.MX0 + 5, M.MX0 + 13, -M.MY - 7, -M.MY)])
    R.viga_caida(k, (M.WX1 + 4.0, -4.0, 0.0), (M.WX1 + 1.2, -2.5, M.W_EAVE - 2.0))
