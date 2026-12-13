"""pbuild — construtor de malhas low-poly (PB) usado por build_props.py e flora.py."""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

import materials as M


class PB:
    """Construtor de malha com primitivas simples (low-poly)."""

    def __init__(self):
        self.bm = bmesh.new()

    def _v(self, p):
        return self.bm.verts.new(p)

    def _f(self, vs, mat):
        try:
            f = self.bm.faces.new(vs)
            f.material_index = mat
        except ValueError:
            pass

    def box(self, c, sx, sy, sz, mat, rot=None, base=True):
        R = rot if rot is not None else Matrix.Identity(3)
        z0 = 0.0 if base else -sz / 2.0
        loc = [(-sx / 2, -sy / 2, z0), (sx / 2, -sy / 2, z0), (sx / 2, sy / 2, z0), (-sx / 2, sy / 2, z0)]
        loc += [(x, y, z0 + sz) for (x, y, _) in loc]
        vs = [self._v(Vector(c) + R @ Vector(p)) for p in loc]
        for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            self._f([vs[i] for i in q], mat)

    def gable(self, c, w, d, h, mat, rot=None, overhang=4.0):
        R = rot if rot is not None else Matrix.Identity(3)
        w += overhang
        d += overhang
        loc = [(-w / 2, -d / 2, 0), (w / 2, -d / 2, 0), (w / 2, d / 2, 0), (-w / 2, d / 2, 0), (-w / 2, 0, h), (w / 2, 0, h)]
        vs = [self._v(Vector(c) + R @ Vector(p)) for p in loc]
        for q in ((0, 1, 5, 4), (2, 3, 4, 5), (3, 0, 4), (1, 2, 5), (0, 3, 2, 1)):
            self._f([vs[i] for i in q], mat)

    def cyl(self, c, r1, r2, h, n, mat, rot=None, caps=True):
        R = rot if rot is not None else Matrix.Identity(3)
        bot, top = [], []
        for k in range(n):
            a = 2 * math.pi * k / n
            bot.append(self._v(Vector(c) + R @ Vector((math.cos(a) * r1, math.sin(a) * r1, 0))))
        if r2 > 0.01:
            for k in range(n):
                a = 2 * math.pi * k / n
                top.append(self._v(Vector(c) + R @ Vector((math.cos(a) * r2, math.sin(a) * r2, h))))
            for k in range(n):
                self._f([bot[k], bot[(k + 1) % n], top[(k + 1) % n], top[k]], mat)
            if caps:
                self._f(top[::-1], mat)
        else:
            apex = self._v(Vector(c) + R @ Vector((0, 0, h)))
            for k in range(n):
                self._f([bot[k], bot[(k + 1) % n], apex], mat)
        if caps:
            self._f(bot, mat)

    def blob(self, c, r, mat, squash=1.0, jitter=0.18, seed=0, rings=4, segs=8):
        rnd = random.Random(seed)
        pts = []
        top = self._v(Vector(c) + Vector((0, 0, r * squash)))
        bot = self._v(Vector(c) + Vector((0, 0, -r * squash)))
        rows = []
        for i in range(1, rings + 1):
            phi = math.pi * i / (rings + 1)
            row = []
            for k in range(segs):
                th = 2 * math.pi * k / segs + (i % 2) * math.pi / segs
                rr = r * (1 + rnd.uniform(-jitter, jitter))
                row.append(
                    self._v(Vector(c) + Vector((math.sin(phi) * math.cos(th) * rr, math.sin(phi) * math.sin(th) * rr, math.cos(phi) * r * squash)))
                )
            rows.append(row)
        for k in range(segs):
            self._f([top, rows[0][(k + 1) % segs], rows[0][k]], mat)
            self._f([bot, rows[-1][k], rows[-1][(k + 1) % segs]], mat)
        for i in range(len(rows) - 1):
            for k in range(segs):
                self._f([rows[i][k], rows[i][(k + 1) % segs], rows[i + 1][(k + 1) % segs], rows[i + 1][k]], mat)

    def limb(self, a, b, r1, r2, n, mat):
        """cilindro de a até b (raios r1→r2)"""
        a, b = Vector(a), Vector(b)
        d = b - a
        L = d.length
        if L < 0.01:
            return
        R = d.to_track_quat("Z", "Y").to_matrix()
        self.cyl(a, r1, r2, L, n, mat, rot=R)

    def finish(self, name, coll):
        bm = self.bm
        if not bm.faces:
            bm.free()
            return None
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        tris = sum(len(f.verts) - 2 for f in bm.faces)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        for mat in M.ALL:
            mesh.materials.append(mat)
        obj = bpy.data.objects.new(name, mesh)
        coll.objects.link(obj)
        if tris > 20000:
            print("AVISO:", name, "tem", tris, "triângulos (>20000)")
        return obj
