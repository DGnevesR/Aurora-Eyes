"""materials — materiais simples (só cor) usados na ilha. O índice de cada um é o mesmo em todos os objetos."""
import bpy

# (nome, cor RGB 0-255, rugosidade)
DEFS = [
    ("Grama", (92, 138, 62), 0.95),
    ("GramaClara", (122, 163, 78), 0.95),
    ("GramaSeca", (150, 148, 84), 0.95),
    ("Rocha", (122, 112, 104), 0.95),
    ("RochaEscura", (86, 80, 78), 0.95),
    ("Penhasco", (96, 84, 74), 1.0),
    ("Terra", (156, 128, 92), 1.0),
    ("Areia", (186, 168, 120), 1.0),
    ("Agua", (58, 150, 196), 0.15),
    ("Cachoeira", (200, 232, 245), 0.2),
    ("Pedra", (158, 156, 152), 0.9),
    ("PedraVelha", (118, 126, 112), 1.0),
    ("Madeira", (112, 76, 46), 0.9),
    ("Telhado", (150, 62, 46), 0.9),
    ("TelhadoAzul", (62, 82, 120), 0.9),
    ("Parede", (214, 196, 164), 0.95),
    ("Folha", (62, 116, 52), 0.95),
    ("FolhaDourada", (190, 160, 70), 0.95),
    ("Casca", (84, 60, 40), 1.0),
    ("Luz", (255, 214, 120), 0.3),
    ("Espuma", (226, 242, 248), 0.3),
    ("Junco", (112, 140, 62), 0.95),
    ("Folhagem", (84, 150, 70), 0.95),
    # flora nova (flora.py — pedras e árvores no estilo das referências)
    ("Musgo", (104, 138, 52), 1.0),
    ("FolhaEscura", (38, 86, 58), 0.95),
    ("FlorRosa", (236, 150, 186), 0.9),
    ("FolhaSalgueiro", (146, 176, 78), 0.95),
    ("CascaClara", (226, 222, 210), 0.9),
    ("FolhaOuro", (234, 184, 58), 0.95),
    ("Cristal", (110, 196, 255), 0.2),
    ("CristalAmbar", (255, 170, 56), 0.2),
    ("Galho", (84, 60, 40), 1.0),  # = Casca, mas sem colisão (galhos, raízes, cipós)
]

(GRASS, GRASS_LIGHT, GRASS_DRY, ROCK, ROCK_DARK, CLIFF, PATH, SAND, WATER, FALLS, STONE, STONE_OLD,
 WOOD, ROOF, ROOF_BLUE, WALL, LEAF, LEAF_GOLD, BARK, GLOW, FOAM, REED, LEAF_LIGHT,
 MOSS, LEAF_DARK, BLOSSOM, WILLOW, BIRCH, LEAF_YELLOW, CRYSTAL, CRYSTAL_AMBER, BRANCH) = range(len(DEFS))

ALL = []


def make_all():
    ALL.clear()
    for name, (r, g, b), rough in DEFS:
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        col = (r / 255.0, g / 255.0, b / 255.0, 1.0)
        if bsdf:
            bsdf.inputs["Base Color"].default_value = col
            bsdf.inputs["Roughness"].default_value = rough
            if name in ("Agua", "Cachoeira"):
                bsdf.inputs["Alpha"].default_value = 0.8 if name == "Agua" else 0.7
            if name in ("Luz", "Cristal", "CristalAmbar"):
                for key in ("Emission Color",):
                    if key in bsdf.inputs:
                        bsdf.inputs[key].default_value = col
                if "Emission Strength" in bsdf.inputs:
                    bsdf.inputs["Emission Strength"].default_value = 2.0
        mat.diffuse_color = col
        ALL.append(mat)
    return ALL


if not ALL:
    make_all()
