"""ruina_media — casa média meio destruída (vilas em ruína). Chalé de um piso mais alto, 20 × 13,
com o telhado bem aberto no meio.
  blender --background --factory-startup --python blender/vila_build.py -- ruina_media
"""
import ruina_chale

VIEW_SCALE = 48
VIEW_Z = 9

C = {
    "W": 20.0, "D": 13.0, "PL": 1.6, "EAVE": 10.6, "RIDGE": 19.5,
    "chao": (15.0, 12.0),
    "porta": 5.0,
    "janelasFrente": [10.4, 16.2],
    "janelasFundos": [5.0, 14.5],
    "buracos": [(-1, -2.0, 5.5, 0.32, 0.92), (1, -1.0, 6.5, 0.4, 0.98), (1, -8.0, -5.2, 0.5, 0.8)],
    "musgo": 8,
    "tabuas": 10, "pedras": 12, "telhas": 9,
}


def build(k):
    ruina_chale.build(k, C)
