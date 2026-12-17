"""ruina_pequena — casa pequena meio destruída (vilas em ruína). Chalé de um piso, 14 × 10.
  blender --background --factory-startup --python blender/vila_build.py -- ruina_pequena
"""
import ruina_chale

VIEW_SCALE = 40
VIEW_Z = 7

C = {
    "W": 14.0, "D": 10.0, "PL": 1.4, "EAVE": 8.6, "RIDGE": 15.0,
    "chao": (11.5, 9.5),
    "porta": 4.4,
    "janelasFrente": [10.2],
    "janelasFundos": [4.0],
    "buracos": [(-1, -1.8, 3.6, 0.38, 0.88), (1, 0.6, 4.8, 0.45, 0.95)],
    "musgo": 6,
    "tabuas": 6, "pedras": 9, "telhas": 6,
}


def build(k):
    ruina_chale.build(k, C)
