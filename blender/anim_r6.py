"""anim_r6 — animações R6 do Olhos de Aurora, feitas no Blender.

O que faz (roda no Blender pelo addon MCP, cena separada "AnimR6"; não mexe na ilha):
  1. monta um rig R6 (armature com 6 ossos nos pivôs das juntas do Roblox);
  2. cria uma Action por clipe a partir das poses-chave abaixo, com a suavização de cada trecho
     (EXPO = golpe que estala, BACK = passa do ponto e volta, SINE = suave);
  3. amostra as curvas a 30 qps e grava src/.../Controllers/Anim/R6Clips.luau (o CharacterAnimator toca);
  4. renderiza uma folha de prévia (blender/preview_anim.png) com poses de vários clipes.

Estilo (estudado no vídeo de referência de animação R6): corrida de anime com o tronco bem inclinado e
braços balançando forte; golpes com antecipação clara, impacto em 1–2 quadros (EXPO), pose segurada um
instante e volta lenta; o rastro 2D branco ("smear") é VFX no jogo, marcado em Fx de cada clipe.

Poses no espaço do Roblox (X direita, Y cima, -Z frente), radianos, relativas à parte-mãe:
  Braços/pernas (RS, LS, RH, LH): X+ = leva para a frente/cima; Z+ = para a direita
      (braço/perna direitos abrem para fora com Z+; os esquerdos abrem com Z-).
  Root (tronco sobre o HumanoidRootPart): X- = inclina para a frente; Y+ = gira para a esquerda;
      "pos" = deslocamento (studs) — y negativo agacha.
  Neck: X- = olha para baixo; Y+ = vira para a esquerda.
A rotação é CFrame.Angles(x, y, z) no espaço da parte-mãe; o jogo converte para Motor6D.Transform.
"""
import math
import os

import bpy
from bpy_extras import anim_utils
from mathutils import Matrix, Quaternion, Vector

ROOT = r"C:\Users\Administrator\Documents\Aurora-Eyes\Aurora-Eyes"
OUT_LUAU = os.path.join(ROOT, "src", "StarterPlayer", "StarterPlayerScripts", "Controllers", "Anim", "R6Clips.luau")
OUT_PNG = os.path.join(ROOT, "blender", "preview_anim.png")
FPS = 30
JOINTS = ["Root", "Neck", "RS", "LS", "RH", "LH"]

# Roblox → Blender: bx = X, by = -Z, bz = Y
A = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
AT = A.transposed()


def v(x=0.0, y=0.0, z=0.0):
    return (x, y, z)


def rb_rot(e):
    """Euler do Roblox (CFrame.Angles x,y,z = Rx*Ry*Rz) → matriz 3x3 no espaço do Roblox."""
    x, y, z = e
    return Matrix.Rotation(x, 3, "X") @ Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(z, 3, "Z")


def to_blender_quat(e):
    return (A @ rb_rot(e) @ AT).to_quaternion()


def to_roblox_quat(qb):
    m = AT @ qb.to_matrix() @ A
    return m.to_quaternion()


def P(**kw):
    """Pose: P(Root=v(...), pos=v(...), RS=v(...), ...). Juntas que faltam = neutras."""
    return kw


def mirror(pose):
    """Espelha uma pose (direita ↔ esquerda)."""
    out = {}
    for k, e in pose.items():
        if k == "pos":
            out[k] = (-e[0], e[1], e[2])
            continue
        x, y, z = e
        name = {"RS": "LS", "LS": "RS", "RH": "LH", "LH": "RH"}.get(k, k)
        out[name] = (x, -y, -z)
    return out


# ---------------------------------------------------------------------------
# Poses-base
# ---------------------------------------------------------------------------
GUARD = P(Root=v(-0.1, -0.2, 0), pos=v(0, -0.12, 0), RS=v(1.15, 0, -0.45), LS=v(1.25, 0, 0.4),
          RH=v(-0.2, 0, 0.08), LH=v(0.3, 0, -0.08), Neck=v(0.08, 0.15, 0))
READY = P(Root=v(-0.08, 0, 0), RS=v(0.4, 0, 0.2), LS=v(0.3, 0, -0.2), RH=v(-0.1, 0, 0.05), LH=v(0.15, 0, -0.05))
CAST_HOLD = P(Root=v(-0.12, -0.3, 0), pos=v(0, -0.12, 0), RS=v(1.6, 0, -0.1), LS=v(1.35, 0, 0.45),
              RH=v(-0.25, 0, 0.08), LH=v(0.35, 0, -0.08), Neck=v(0.05, 0.3, 0))
HEAVY_UP = P(Root=v(0.3, -0.55, 0), pos=v(0, -0.1, 0), RS=v(3.0, 0, 0.5), LS=v(2.9, 0, -0.4),
             RH=v(-0.2, 0, 0.05), LH=v(0.35, 0, -0.05), Neck=v(0.1, 0.4, 0))
PUNCH_UP = P(Root=v(0.05, -0.95, 0), pos=v(0, -0.3, 0), RS=v(-0.5, 0, 0.5), LS=v(1.4, 0, 0.2),
             RH=v(-0.45, 0, 0.08), LH=v(0.5, 0, -0.08), Neck=v(0.1, 0.85, 0))

WALK_R = P(Root=v(-0.08, -0.07, 0), pos=v(0, -0.12, 0), RH=v(0.55, 0, 0.02), LH=v(-0.5, 0, -0.02),
           RS=v(-0.45, 0, 0.06), LS=v(0.45, 0, -0.06), Neck=v(0.04, 0.07, 0))
WALK_PASS_R = P(Root=v(-0.06, 0, 0), pos=v(0, 0.06, 0), RH=v(-0.08, 0, 0.02), LH=v(0.18, 0, -0.02),
                RS=v(0.02, 0, 0.06), LS=v(-0.02, 0, -0.06))
RUN_R = P(Root=v(-0.42, -0.16, 0), pos=v(0, -0.3, 0), Neck=v(0.3, 0.12, 0), RH=v(1.0, 0, 0.04),
          LH=v(-0.9, 0, -0.04), RS=v(-1.05, 0, 0.25), LS=v(1.1, 0, -0.2))
RUN_PASS_R = P(Root=v(-0.4, 0, 0), pos=v(0, 0.12, 0), Neck=v(0.28, 0, 0), RH=v(-0.3, 0, 0.04),
               LH=v(0.5, 0, -0.04), RS=v(0.05, 0, 0.2), LS=v(0.05, 0, -0.2))

# ---------------------------------------------------------------------------
# Clipes: keys = [(tempo, pose, suavização do trecho que SAI desta chave)]
#   suavização: "smooth" (bezier), "snap" (EXPO ease-out: estala), "back" (passa do ponto),
#               "in" (cúbica ease-in: acelera para o golpe), "sine" (suave), "lin"
# Loop = repete; Hold = fica na última pose até parar; Hit = instante do impacto (o jogo encaixa
# o tempo de preparação/recuperação da arma nele); Fx = rastros 2D (VFX/Smear) disparados no jogo.
# ---------------------------------------------------------------------------
CLIPS = {
    # ---------------- locomoção ----------------
    "Idle": dict(loop=True, keys=[
        (0.0, P(Root=v(-0.04, 0, 0), RS=v(0.08, 0, 0.07), LS=v(0.08, 0, -0.07), RH=v(0.04, 0, 0.03), LH=v(-0.04, 0, -0.03), Neck=v(0.02, 0, 0)), "smooth"),
        (1.2, P(Root=v(-0.07, 0, 0), pos=v(0, -0.06, 0), RS=v(0.12, 0, 0.11), LS=v(0.12, 0, -0.11), RH=v(0.04, 0, 0.03), LH=v(-0.04, 0, -0.03), Neck=v(-0.03, 0, 0)), "smooth"),
        (2.4, None, "smooth"),
    ]),
    "Walk": dict(loop=True, keys=[
        (0.0, WALK_R, "smooth"), (0.25, WALK_PASS_R, "smooth"),
        (0.5, mirror(WALK_R), "smooth"), (0.75, mirror(WALK_PASS_R), "smooth"), (1.0, None, "smooth"),
    ]),
    "Run": dict(loop=True, keys=[
        (0.0, RUN_R, "smooth"), (0.15, RUN_PASS_R, "smooth"),
        (0.3, mirror(RUN_R), "smooth"), (0.45, mirror(RUN_PASS_R), "smooth"), (0.6, None, "smooth"),
    ]),
    "Jump": dict(hold=True, keys=[
        (0.0, P(Root=v(-0.2, 0, 0), pos=v(0, -0.25, 0), RS=v(-0.4, 0, 0.15), LS=v(-0.4, 0, -0.15), RH=v(0.2, 0, 0), LH=v(-0.2, 0, 0)), "back"),
        (0.25, P(Root=v(-0.05, 0, 0), RS=v(0.5, 0, 0.55), LS=v(0.3, 0, -0.5), RH=v(0.55, 0, 0.05), LH=v(-0.35, 0, -0.05), Neck=v(0.1, 0, 0)), "smooth"),
    ]),
    "Fall": dict(loop=True, keys=[
        (0.0, P(Root=v(0.05, 0, 0), RS=v(0.5, 0, 0.95), LS=v(0.4, 0, -0.9), RH=v(0.25, 0, 0.08), LH=v(-0.15, 0, -0.08), Neck=v(0.15, 0, 0)), "smooth"),
        (0.6, P(Root=v(0.05, 0, 0), RS=v(0.6, 0, 1.1), LS=v(0.5, 0, -1.05), RH=v(0.15, 0, 0.12), LH=v(-0.25, 0, -0.1), Neck=v(0.15, 0, 0)), "smooth"),
        (1.2, None, "smooth"),
    ]),
    "Fly": dict(loop=True, keys=[
        (0.0, P(Root=v(-0.15, 0, 0), RS=v(-0.35, 0, 0.25), LS=v(-0.35, 0, -0.25), RH=v(-0.12, 0, 0.06), LH=v(-0.3, 0, -0.06), Neck=v(0.1, 0, 0)), "smooth"),
        (0.8, P(Root=v(-0.15, 0, 0), RS=v(-0.45, 0, 0.3), LS=v(-0.45, 0, -0.3), RH=v(-0.25, 0, 0.06), LH=v(-0.15, 0, -0.06), Neck=v(0.1, 0, 0)), "smooth"),
        (1.6, None, "smooth"),
    ]),
    "Land": dict(keys=[
        (0.0, P(Root=v(-0.3, 0, 0), pos=v(0, -0.35, 0), RS=v(0.4, 0, 0.45), LS=v(0.4, 0, -0.45), RH=v(0.35, 0, 0.1), LH=v(0.35, 0, -0.1), Neck=v(0.2, 0, 0)), "sine"),
        (0.3, P(), "smooth"),
    ]),

    # ---------------- arma (mão direita) ----------------
    "Swing1": dict(hit=0.22, fx=[(0.19, "slashR2L")], keys=[
        (0.0, READY, "in"),
        (0.16, P(Root=v(-0.05, -0.75, 0), pos=v(0, -0.15, 0), RS=v(1.0, 0, 1.35), LS=v(0.7, 0, -0.35), RH=v(-0.25, 0, 0.1), LH=v(0.4, 0, -0.1), Neck=v(0, 0.5, 0)), "snap"),
        (0.22, P(Root=v(-0.2, 0.75, 0), pos=v(0, -0.2, 0), RS=v(1.45, 0, -0.55), LS=v(0.4, 0, -0.6), RH=v(-0.4, 0, 0.1), LH=v(0.55, 0, -0.1), Neck=v(0, -0.5, 0)), "smooth"),
        (0.34, P(Root=v(-0.18, 0.85, 0), pos=v(0, -0.2, 0), RS=v(1.2, 0, -0.8), LS=v(0.4, 0, -0.6), RH=v(-0.4, 0, 0.1), LH=v(0.55, 0, -0.1), Neck=v(0, -0.55, 0)), "sine"),
        (0.62, READY, "smooth"),
    ]),
    "Swing2": dict(hit=0.22, fx=[(0.19, "slashL2R")], keys=[
        (0.0, READY, "in"),
        (0.16, P(Root=v(-0.05, 0.7, 0), pos=v(0, -0.12, 0), RS=v(1.25, 0, -0.8), LS=v(0.3, 0, -0.2), RH=v(0.35, 0, 0.05), LH=v(-0.25, 0, -0.05), Neck=v(0, -0.45, 0)), "snap"),
        (0.22, P(Root=v(-0.18, -0.8, 0), pos=v(0, -0.18, 0), RS=v(1.35, 0, 1.25), LS=v(0.2, 0, -0.5), RH=v(0.35, 0, 0.05), LH=v(-0.25, 0, -0.05), Neck=v(0, 0.5, 0)), "smooth"),
        (0.34, P(Root=v(-0.15, -0.9, 0), pos=v(0, -0.18, 0), RS=v(1.0, 0, 1.45), LS=v(0.2, 0, -0.5), RH=v(0.35, 0, 0.05), LH=v(-0.25, 0, -0.05), Neck=v(0, 0.55, 0)), "sine"),
        (0.62, READY, "smooth"),
    ]),
    "Swing3": dict(hit=0.3, fx=[(0.27, "slashDown"), (0.3, "burst")], keys=[
        (0.0, READY, "in"),
        (0.22, P(Root=v(0.25, -0.2, 0), pos=v(0, 0.05, 0), RS=v(2.9, 0, 0.15), LS=v(1.8, 0, -0.2), RH=v(0.1, 0, 0.05), LH=v(-0.1, 0, -0.05), Neck=v(0.15, 0, 0)), "snap"),
        (0.3, P(Root=v(-0.5, 0.1, 0), pos=v(0, -0.45, 0), RS=v(0.75, 0, 0.05), LS=v(0.4, 0, -0.3), RH=v(0.8, 0, 0.05), LH=v(-0.55, 0, -0.05), Neck=v(0.3, 0, 0)), "smooth"),
        (0.42, P(Root=v(-0.55, 0.1, 0), pos=v(0, -0.5, 0), RS=v(0.45, 0, 0.05), LS=v(0.4, 0, -0.3), RH=v(0.8, 0, 0.05), LH=v(-0.55, 0, -0.05), Neck=v(0.35, 0, 0)), "sine"),
        (0.75, READY, "smooth"),
    ]),
    "Heavy": dict(hit=0.4, fx=[(0.37, "slashDown"), (0.4, "burst")], keys=[
        (0.0, READY, "in"),
        (0.3, HEAVY_UP, "snap"),
        (0.4, P(Root=v(-0.6, 0.35, 0), pos=v(0, -0.6, 0), RS=v(0.55, 0, -0.1), LS=v(0.55, 0, 0.1), RH=v(0.95, 0, 0.1), LH=v(-0.7, 0, -0.1), Neck=v(0.45, -0.3, 0)), "smooth"),
        (0.55, P(Root=v(-0.62, 0.4, 0), pos=v(0, -0.62, 0), RS=v(0.45, 0, -0.1), LS=v(0.45, 0, 0.1), RH=v(0.95, 0, 0.1), LH=v(-0.7, 0, -0.1), Neck=v(0.45, -0.35, 0)), "sine"),
        (0.9, READY, "smooth"),
    ]),
    # Saque de katana (iai), estudado no vídeo 5 de VFX: agacha com a mão na cintura esquerda (bainha),
    # segura a tensão, corta na horizontal num estalo, segura a pose com a lâmina estendida e volta
    # devagar levando a mão até a cintura (embainhar). Usado pelas armas com HeavyStyle = "Iai".
    "HeavyIai": dict(hit=0.38, fx=[(0.35, "slashL2R"), (0.38, "burst")], keys=[
        (0.0, READY, "in"),
        (0.18, P(Root=v(-0.28, 0.6, 0), pos=v(0, -0.45, 0), RS=v(0.45, 0, -0.95), LS=v(0.55, 0, 0.55),
                 RH=v(0.6, 0, 0.12), LH=v(-0.45, 0, -0.1), Neck=v(0.12, -0.5, 0)), "sine"),
        (0.32, P(Root=v(-0.32, 0.68, 0), pos=v(0, -0.52, 0), RS=v(0.4, 0, -1.05), LS=v(0.5, 0, 0.6),
                 RH=v(0.7, 0, 0.12), LH=v(-0.5, 0, -0.1), Neck=v(0.14, -0.55, 0)), "in"),
        (0.38, P(Root=v(-0.38, -0.95, 0), pos=v(0, -0.55, 0), RS=v(1.5, 0, 1.65), LS=v(0.25, 0, -0.65),
                 RH=v(1.0, 0, 0.12), LH=v(-0.85, 0, -0.1), Neck=v(0.05, 0.65, 0)), "snap"),
        (0.62, P(Root=v(-0.4, -1.0, 0), pos=v(0, -0.58, 0), RS=v(1.35, 0, 1.8), LS=v(0.25, 0, -0.7),
                 RH=v(1.0, 0, 0.12), LH=v(-0.85, 0, -0.1), Neck=v(0.05, 0.7, 0)), "sine"),
        (0.95, P(Root=v(-0.12, 0.25, 0), pos=v(0, -0.15, 0), RS=v(0.55, 0, -0.75), LS=v(0.5, 0, 0.45),
                 RH=v(0.2, 0, 0.06), LH=v(-0.1, 0, -0.05), Neck=v(0.05, -0.2, 0)), "smooth"),
        (1.15, READY, "smooth"),
    ]),
    "Charge": dict(hold=True, keys=[(0.0, READY, "back"), (0.28, HEAVY_UP, "smooth")]),

    # ---------------- mãos nuas (punhos) ----------------
    "Jab": dict(hit=0.1, fx=[(0.09, "streakL")], keys=[
        (0.0, GUARD, "in"),
        (0.07, dict(GUARD, LS=v(1.0, 0, 0.5), Root=v(-0.08, -0.3, 0)), "snap"),
        (0.1, dict(GUARD, LS=v(1.6, 0, 0.12), Root=v(-0.18, -0.42, 0), pos=v(0, -0.15, 0), Neck=v(0.12, 0.38, 0)), "smooth"),
        (0.2, dict(GUARD, LS=v(1.55, 0, 0.15), Root=v(-0.16, -0.4, 0), pos=v(0, -0.15, 0), Neck=v(0.12, 0.36, 0)), "sine"),
        (0.4, GUARD, "smooth"),
    ]),
    "Cross": dict(hit=0.12, fx=[(0.11, "streakR")], keys=[
        (0.0, GUARD, "in"),
        (0.08, dict(GUARD, Root=v(-0.08, -0.4, 0), RS=v(0.9, 0, -0.2)), "snap"),
        (0.12, dict(GUARD, Root=v(-0.22, 0.5, 0), pos=v(0, -0.18, 0), RS=v(1.62, 0, -0.12), LS=v(1.0, 0, 0.55), RH=v(-0.35, 0, 0.08), LH=v(0.4, 0, -0.08), Neck=v(0.15, -0.45, 0)), "smooth"),
        (0.24, dict(GUARD, Root=v(-0.2, 0.48, 0), pos=v(0, -0.18, 0), RS=v(1.55, 0, -0.15), LS=v(1.0, 0, 0.55), RH=v(-0.35, 0, 0.08), LH=v(0.4, 0, -0.08), Neck=v(0.15, -0.42, 0)), "sine"),
        (0.45, GUARD, "smooth"),
    ]),
    "Uppercut": dict(hit=0.18, fx=[(0.17, "streakUp")], keys=[
        (0.0, GUARD, "in"),
        (0.12, dict(GUARD, Root=v(-0.3, -0.35, 0), pos=v(0, -0.45, 0), RS=v(0.2, 0, 0.1), RH=v(0.25, 0, 0.08), LH=v(0.1, 0, -0.08)), "snap"),
        (0.18, dict(GUARD, Root=v(0.15, 0.35, 0), pos=v(0, 0.1, 0), RS=v(2.6, 0, -0.2), LS=v(0.9, 0, 0.3), RH=v(-0.3, 0, 0.08), LH=v(0.2, 0, -0.08), Neck=v(0.05, -0.3, 0)), "smooth"),
        (0.3, dict(GUARD, Root=v(0.18, 0.38, 0), pos=v(0, 0.1, 0), RS=v(2.75, 0, -0.2), LS=v(0.9, 0, 0.3), RH=v(-0.3, 0, 0.08), LH=v(0.2, 0, -0.08), Neck=v(0.05, -0.3, 0)), "sine"),
        (0.55, GUARD, "smooth"),
    ]),
    "HeavyPunch": dict(hit=0.38, fx=[(0.37, "streakR"), (0.38, "burst")], keys=[
        (0.0, GUARD, "in"),
        (0.3, PUNCH_UP, "snap"),
        (0.38, P(Root=v(-0.4, 0.75, 0), pos=v(0, -0.4, 0), RS=v(1.6, 0, -0.05), LS=v(0.2, 0, -0.4), RH=v(-0.6, 0, 0.1), LH=v(0.75, 0, -0.1), Neck=v(0.35, -0.7, 0)), "smooth"),
        (0.55, P(Root=v(-0.38, 0.78, 0), pos=v(0, -0.4, 0), RS=v(1.55, 0, -0.08), LS=v(0.2, 0, -0.4), RH=v(-0.6, 0, 0.1), LH=v(0.75, 0, -0.1), Neck=v(0.35, -0.72, 0)), "sine"),
        (0.85, GUARD, "smooth"),
    ]),
    "ChargePunch": dict(hold=True, keys=[(0.0, GUARD, "back"), (0.28, PUNCH_UP, "smooth")]),

    # ---------------- defesa, reação, magia ----------------
    "Block": dict(hold=True, keys=[
        (0.0, P(), "back"),
        (0.12, P(Root=v(-0.12, 0, 0), pos=v(0, -0.25, 0), RS=v(1.45, 0, -0.75), LS=v(1.4, 0, 0.75), RH=v(-0.3, 0, 0.1), LH=v(0.35, 0, -0.1), Neck=v(-0.08, 0, 0)), "smooth"),
    ]),
    "BowAim": dict(hold=True, keys=[
        (0.0, P(), "back"),
        (0.15, P(Root=v(-0.05, -0.35, 0), LS=v(1.57, 0, -0.35), RS=v(1.5, 0, -0.95), RH=v(-0.2, 0, 0.08), LH=v(0.3, 0, -0.08), Neck=v(0, 0.35, 0)), "smooth"),
    ]),
    "Dodge": dict(fx=[(0.03, "dash")], keys=[
        (0.0, P(), "snap"),
        (0.06, P(Root=v(-0.65, 0, 0), pos=v(0, -0.6, 0), RS=v(-0.9, 0, 0.3), LS=v(-0.9, 0, -0.3), RH=v(0.95, 0, 0.05), LH=v(-0.85, 0, -0.05), Neck=v(0.5, 0, 0)), "smooth"),
        (0.22, P(Root=v(-0.55, 0, 0), pos=v(0, -0.5, 0), RS=v(-0.8, 0, 0.3), LS=v(-0.8, 0, -0.3), RH=v(0.8, 0, 0.05), LH=v(-0.7, 0, -0.05), Neck=v(0.45, 0, 0)), "sine"),
        (0.36, P(), "smooth"),
    ]),
    "Hurt": dict(keys=[
        (0.0, P(), "snap"),
        (0.05, P(Root=v(0.35, 0.15, 0.08), pos=v(0, -0.1, 0), Neck=v(0.45, 0, 0.1), RS=v(0.6, 0, 0.6), LS=v(0.5, 0, -0.55), RH=v(0.25, 0, 0), LH=v(-0.1, 0, 0)), "sine"),
        (0.35, P(), "smooth"),
    ]),
    "Parry": dict(fx=[(0.05, "slashUp")], keys=[
        (0.0, P(), "snap"),
        (0.06, P(Root=v(-0.05, 0.4, 0), RS=v(2.1, 0, -0.95), LS=v(0.5, 0, -0.3), Neck=v(0, -0.3, 0)), "smooth"),
        (0.2, P(Root=v(-0.05, 0.42, 0), RS=v(2.15, 0, -0.95), LS=v(0.5, 0, -0.3), Neck=v(0, -0.3, 0)), "sine"),
        (0.4, P(), "smooth"),
    ]),
    "GuardBreak": dict(keys=[
        (0.0, P(), "snap"),
        (0.08, P(Root=v(0.5, 0, 0), pos=v(0, -0.1, 0), RS=v(2.5, 0, 0.7), LS=v(2.5, 0, -0.7), Neck=v(0.5, 0, 0), RH=v(0.3, 0, 0), LH=v(-0.2, 0, 0)), "smooth"),
        (0.45, P(Root=v(0.35, 0, 0), RS=v(1.8, 0, 0.8), LS=v(1.8, 0, -0.8), Neck=v(0.3, 0, 0), RH=v(0.2, 0, 0), LH=v(-0.1, 0, 0)), "sine"),
        (0.75, P(), "smooth"),
    ]),
    "CastStart": dict(hold=True, keys=[(0.0, P(), "back"), (0.18, CAST_HOLD, "smooth")]),
    "CastRelease": dict(hit=0.09, fx=[(0.08, "streakR")], keys=[
        (0.0, CAST_HOLD, "in"),
        (0.05, dict(CAST_HOLD, RS=v(1.25, 0, 0.05), Root=v(-0.05, -0.45, 0)), "snap"),
        (0.09, P(Root=v(-0.28, 0.3, 0), pos=v(0, -0.2, 0), RS=v(1.62, 0, -0.05), LS=v(1.55, 0, 0.25), RH=v(-0.4, 0, 0.08), LH=v(0.5, 0, -0.08), Neck=v(0.2, -0.3, 0)), "smooth"),
        (0.22, P(Root=v(-0.26, 0.32, 0), pos=v(0, -0.2, 0), RS=v(1.58, 0, -0.05), LS=v(1.5, 0, 0.25), RH=v(-0.4, 0, 0.08), LH=v(0.5, 0, -0.08), Neck=v(0.2, -0.32, 0)), "sine"),
        (0.45, P(), "smooth"),
    ]),
    "Support": dict(keys=[
        (0.0, P(), "back"),
        (0.15, P(Root=v(0.15, 0, 0), pos=v(0, 0.05, 0), RS=v(2.75, 0, 0.4), LS=v(2.75, 0, -0.4), Neck=v(0.3, 0, 0)), "smooth"),
        (0.4, P(Root=v(0.17, 0, 0), pos=v(0, 0.05, 0), RS=v(2.8, 0, 0.45), LS=v(2.8, 0, -0.45), Neck=v(0.32, 0, 0)), "sine"),
        (0.65, P(), "smooth"),
    ]),
}

LOCOMOTION = {"Idle", "Walk", "Run", "Fall", "Fly", "Jump"}
EASE = {
    "smooth": ("BEZIER", "AUTO"),
    "snap": ("EXPO", "EASE_OUT"),
    "back": ("BACK", "EASE_OUT"),
    "in": ("CUBIC", "EASE_IN"),
    "sine": ("SINE", "EASE_IN_OUT"),
    "lin": ("LINEAR", "AUTO"),
}


# ---------------------------------------------------------------------------
# Cena e rig
# ---------------------------------------------------------------------------
def get_scene():
    sc = bpy.data.scenes.get("AnimR6") or bpy.data.scenes.new("AnimR6")
    for o in list(sc.collection.all_objects):
        bpy.data.objects.remove(o, do_unlink=True)
    sc.render.fps = FPS
    return sc


PIVOT = {  # pivôs no espaço do Blender (tronco no centro)
    "Root": Vector((0, 0, 0)),
    "Neck": Vector((0, 0, 1)),
    "RS": Vector((1, 0, 0.5)),
    "LS": Vector((-1, 0, 0.5)),
    "RH": Vector((1, 0, -1)),
    "LH": Vector((-1, 0, -1)),
}
PARTS = {  # osso: (tamanho, centro relativo ao pivô, cor)
    "Root": ((2, 1, 2), (0, 0, 0), (0.85, 0.85, 0.88, 1)),
    "Neck": ((1.2, 1.2, 1.2), (0, 0, 0.6), (0.95, 0.95, 0.95, 1)),
    "RS": ((1, 1, 2), (0.5, 0, -0.5), (0.95, 0.95, 0.95, 1)),
    "LS": ((1, 1, 2), (-0.5, 0, -0.5), (0.95, 0.95, 0.95, 1)),
    "RH": ((1, 1, 2), (-0.5, 0, -1), (0.7, 0.72, 0.78, 1)),
    "LH": ((1, 1, 2), (0.5, 0, -1), (0.7, 0.72, 0.78, 1)),
}
BONE_LEN = 0.3


def box_mesh(name, size):
    me = bpy.data.meshes.get(name)
    if me:
        return me
    sx, sy, sz = (s / 2 for s in size)
    verts = [(x * sx, y * sy, z * sz) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    return me


def make_rig(sc, name):
    data = bpy.data.armatures.new(name + "_Data")
    arm = bpy.data.objects.new(name, data)
    sc.collection.objects.link(arm)
    # editar ossos exige modo de edição na cena ativa
    win = bpy.context.window
    old_scene = win.scene
    win.scene = sc
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = data.edit_bones
    for j in JOINTS:
        b = eb.new(j)
        b.head = PIVOT[j]
        b.tail = PIVOT[j] + Vector((0, BONE_LEN, 0))
        b.roll = 0
    for j in JOINTS[1:]:
        eb[j].parent = eb["Root"]
        eb[j].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    win.scene = old_scene
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    for j, (size, center, color) in PARTS.items():
        ob = bpy.data.objects.new(f"{name}_{j}", box_mesh("R6_" + j, size))
        ob.color = color
        sc.collection.objects.link(ob)
        ob.parent = arm
        ob.parent_type = "BONE"
        ob.parent_bone = j
        ob.location = Vector(center) - Vector((0, BONE_LEN, 0))  # filho de osso nasce na ponta
    return arm


def pose_values(pose, j):
    """(quaternion do Blender, posição do Blender) da junta j numa pose."""
    e = pose.get(j, (0, 0, 0))
    q = to_blender_quat(e)
    loc = Vector((0, 0, 0))
    if j == "Root" and "pos" in pose:
        x, y, z = pose["pos"]
        loc = Vector((x, -z, y))
    return q, loc


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------
def build_action(arm, name, clip):
    keys = list(clip["keys"])
    first = keys[0][1]
    keys = [(t, (first if pose is None else pose), ease) for t, pose, ease in keys]
    used = set()
    for _, pose, _ in keys:
        used.update(k for k in pose if k != "pos")
        if "pos" in pose:
            used.add("Root")
    joints = JOINTS if name in LOCOMOTION or not used else [j for j in JOINTS if j in used]

    act = bpy.data.actions.get("R6_" + name)
    if act:
        bpy.data.actions.remove(act)
    act = bpy.data.actions.new("R6_" + name)
    act.use_fake_user = True
    if not arm.animation_data:
        arm.animation_data_create()
    arm.animation_data.action = act

    prevq = {}
    for t, pose, _ in keys:
        frame = t * FPS
        for j in joints:
            pb = arm.pose.bones[j]
            q, loc = pose_values(pose, j)
            if j in prevq and prevq[j].dot(q) < 0:
                q.negate()  # mesmo hemisfério do quadro anterior (sem giro de 360°)
            prevq[j] = q.copy()
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=frame, group=j)
            if j == "Root":
                pb.location = loc
                pb.keyframe_insert("location", frame=frame, group=j)

    bag = anim_utils.action_get_channelbag_for_slot(act, arm.animation_data.action_slot)
    for fc in bag.fcurves:
        pts = sorted(fc.keyframe_points, key=lambda p: p.co.x)
        for i, kp in enumerate(pts):
            ease = keys[min(i, len(keys) - 1)][2]
            interp, easing = EASE[ease]
            kp.interpolation = interp
            kp.easing = easing
            kp.handle_left_type = "AUTO_CLAMPED"
            kp.handle_right_type = "AUTO_CLAMPED"
        if clip.get("loop"):
            fc.modifiers.new("CYCLES")
        fc.update()
    return act, bag, joints


def sample(bag, j, frame):
    def ev(path, idx):
        fc = bag.fcurves.find(f'pose.bones["{j}"].{path}', index=idx)
        return fc.evaluate(frame) if fc else None

    w, x, y, z = (ev("rotation_quaternion", i) for i in range(4))
    q = Quaternion((w if w is not None else 1, x or 0, y or 0, z or 0))
    q.normalize()
    loc = Vector((ev("location", 0) or 0, ev("location", 1) or 0, ev("location", 2) or 0))
    return q, loc


def fmt(x):
    s = f"{x:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def export(results):
    os.makedirs(os.path.dirname(OUT_LUAU), exist_ok=True)
    lines = [
        "--!strict",
        "-- R6Clips — GERADO por blender/anim_r6.py (não edite à mão: mude as poses lá e rode de novo).",
        "-- Cada clipe: Length (s), Fps, Loop/Hold, Hit (impacto), Fx (rastros 2D), Mask (juntas que mexe) e",
        "-- Frames[junta] = lista plana por quadro: qx,qy,qz,qw (+ px,py,pz só no Root), no espaço da parte-mãe.",
        "",
        "export type Clip = {",
        "\tLength: number,",
        "\tFps: number,",
        "\tLoop: boolean,",
        "\tHold: boolean,",
        "\tHit: number?,",
        "\tFx: { { T: number, Kind: string } },",
        "\tMask: { string },",
        "\tFrames: { [string]: { number } },",
        "}",
        "",
        "local Clips: { [string]: Clip } = {",
    ]
    for name, info in results.items():
        clip = info["clip"]
        fx = ", ".join(f'{{ T = {fmt(t)}, Kind = "{k}" }}' for t, k in clip.get("fx", []))
        lines.append(f"\t{name} = {{")
        lines.append(f"\t\tLength = {fmt(info['length'])}, Fps = {FPS}, Loop = {str(bool(clip.get('loop'))).lower()}, Hold = {str(bool(clip.get('hold'))).lower()},")
        if clip.get("hit") is not None:
            lines.append(f"\t\tHit = {fmt(clip['hit'])},")
        lines.append(f"\t\tFx = {{ {fx} }},")
        lines.append("\t\tMask = { " + ", ".join(f'"{j}"' for j in info["joints"]) + " },")
        lines.append("\t\tFrames = {")
        for j, vals in info["frames"].items():
            lines.append(f"\t\t\t{j} = {{ " + ", ".join(fmt(x) for x in vals) + " },")
        lines.append("\t\t},")
        lines.append("\t},")
    lines.append("}")
    lines.append("")
    lines.append("return Clips")
    with open(OUT_LUAU, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


# ---------------------------------------------------------------------------
# Prévia
# ---------------------------------------------------------------------------
PREVIEW = [
    ("Idle", 0.0), ("Walk", 0.0), ("Walk", 0.25), ("Run", 0.0), ("Run", 0.15), ("Jump", 0.25),
    ("HeavyIai", 0.3), ("HeavyIai", 0.5), ("Swing1", 0.16), ("Swing1", 0.22), ("Swing3", 0.22), ("Swing3", 0.3),
    ("Heavy", 0.3), ("Heavy", 0.4), ("HeavyIai", 0.95), ("Cross", 0.12), ("Uppercut", 0.18), ("HeavyPunch", 0.3),
    ("HeavyPunch", 0.38), ("Block", 0.12), ("BowAim", 0.15), ("Dodge", 0.06), ("CastStart", 0.18), ("CastRelease", 0.09),
]
COLS = 6


def preview(sc, results):
    for i, (name, t) in enumerate(PREVIEW):
        rig = make_rig(sc, f"Prev{i:02d}")
        col, row = i % COLS, i // COLS
        rig.location = Vector((-col * 7.0, 0, -row * 8.0))
        rig.rotation_euler = (0, 0, math.radians(40))
        info = results[name]
        frame = t * FPS
        for j in JOINTS:
            pb = rig.pose.bones[j]
            if j in info["joints"]:
                q, loc = sample(info["bag"], j, frame)
                pb.rotation_quaternion = q
                pb.location = loc
        txt = bpy.data.curves.new(f"Lbl{i}", "FONT")
        txt.body = f"{name} {t:.2f}s"
        txt.size = 0.7
        txt.align_x = "CENTER"
        lbl = bpy.data.objects.new(f"Lbl{i}", txt)
        lbl.location = Vector((-col * 7.0, 0, -row * 8.0 - 4.2))
        lbl.rotation_euler = (math.radians(90), 0, math.radians(180))
        lbl.color = (1, 0.85, 0.2, 1)
        sc.collection.objects.link(lbl)
    # chão de referência por linha
    for row in range((len(PREVIEW) + COLS - 1) // COLS):
        me = box_mesh("R6_Chao", (COLS * 7.0, 4, 0.1))
        g = bpy.data.objects.new(f"Chao{row}", me)
        g.location = Vector((-(COLS - 1) * 3.5, 0, -row * 8.0 - 3.05))
        g.color = (0.35, 0.38, 0.45, 1)
        sc.collection.objects.link(g)

    cam_data = bpy.data.cameras.new("AnimCam")
    cam_data.type = "ORTHO"
    rows = (len(PREVIEW) + COLS - 1) // COLS
    cam_data.ortho_scale = max(COLS * 7.0, rows * 8.0 * 16 / 9) + 2
    cam = bpy.data.objects.new("AnimCam", cam_data)
    cx, cz = -(COLS - 1) * 3.5, -(rows - 1) * 4.0
    cam.location = Vector((cx, 60, cz + 6))
    cam.rotation_euler = (math.radians(84), 0, math.radians(180))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "OBJECT"
    sc.display.shading.show_shadows = True
    sc.display.shading.show_cavity = True
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    sc.render.film_transparent = False
    sc.world = sc.world or bpy.data.worlds.new("AnimWorld")
    sc.render.filepath = OUT_PNG
    bpy.ops.render.render(write_still=True, scene=sc.name)


def main():
    sc = get_scene()
    arm = make_rig(sc, "R6Anim")
    results = {}
    for name, clip in CLIPS.items():
        act, bag, joints = build_action(arm, name, clip)
        length = max(t for t, _, _ in clip["keys"])
        n = int(round(length * FPS))
        frames = {}
        for j in joints:
            vals = []
            for f in range(n + 1):
                q, loc = sample(bag, j, f)
                qr = to_roblox_quat(q)
                vals += [qr.x, qr.y, qr.z, qr.w]
                if j == "Root":
                    vals += [loc.x, loc.z, -loc.y]  # Blender → Roblox
            frames[j] = vals
        results[name] = dict(clip=clip, joints=joints, frames=frames, length=length, bag=bag)
    export(results)
    for o in arm.children:
        o.hide_render = True
    arm.hide_render = True
    preview(sc, results)
    print("clipes:", len(results), "→", OUT_LUAU)
    print("prévia:", OUT_PNG)


main()
