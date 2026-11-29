# FOINT WAREHOUSE slice: the modelling box. Geometry is written in the game's space (metres, y up, right-handed; +z is the way the level runs) into buckets, one per zone, material and kind:
#   "lm"  big flat faces, lit by a lightmap (every quad is one rectangle in the atlas)
#   "vx"  everything else, lit per vertex
#   "glow" lamp glass and signs (unlit)          "decal" painted marks laid just over a surface (alpha, lit per vertex)
# Quads are counter-clockwise seen from the side they face. Every vertex carries its normal, its texture coordinate (metres / the texture's tile), an edge mark (1 on a chamfer: the painted
# highlight of a chunky edge) and a grime mark. tools/fwh/art.py models the level with this; tools/fwh/bake.py lights it in Blender and writes what the game loads.
import math
import numpy as np

TILE = {"wall_lower": 4.0, "wall_upper": 4.0, "wall_violet": 6.0, "floor_plate": 4.0, "floor_concrete": 8.0, "trim": 4.0, "hull_yellow": 4.0, "hull_teal": 4.0, "hull_cream": 4.0, "hull_red": 4.0,
        "hull_orange": 4.0, "hull_slate": 4.0, "cast": 2.0, "steel": 2.0, "roof": 4.0, "grate": 1.0, "rubber": 2.0, "pod_cream": 2.0, "pod_teal": 2.0, "pod_red": 2.0, "wall_green": 4.0, "wall_blue": 4.0, "wall_dock": 4.0,
        "cont_red": 3.0, "cont_teal": 3.0, "cont_cream": 3.0, "cont_orange": 3.0,
        "ceiling": 4.0, "facade": 4.0, "skylight": 4.0, "belt": 2.0}


def V(x, y, z):
    return np.array([x, y, z], np.float64)


def norm(a):
    l = np.linalg.norm(a)
    return a / l if l > 1e-12 else a


UP = V(0, 1, 0)


class Buf:
    __slots__ = ("p", "n", "uv", "uv2", "edge", "grime", "quads", "rects", "col")

    def __init__(self):
        self.p, self.n, self.uv, self.uv2, self.edge, self.grime, self.quads, self.rects, self.col = [], [], [], [], [], [], [], [], []


class Art:
    def __init__(self):
        self.bufs = {}
        self.zone = "roof"
        self.sub = 1.25            # vertex-lit faces are cut no longer than this
        self.grime0 = None         # ground height for the grime ramp (None: none)
        self.lights = []           # {kind, at, color, power, dir, size, layer}
        self.empty = False

    def buf(self, mat, kind):
        k = (self.zone, mat, kind)
        if k not in self.bufs:
            self.bufs[k] = Buf()
        return self.bufs[k]

    # ---------------------------------------------------------------- faces
    def uvw(self, mat, p, n, anchor=None):
        t = TILE.get(mat, 4.0)
        ax, ay, az = abs(n[0]), abs(n[1]), abs(n[2])
        if ay >= ax and ay >= az:
            return (p[0] / t, p[2] / t)
        base = anchor if anchor is not None else 0.0
        if ax >= az:
            return ((-p[2] if n[0] > 0 else p[2]) / t, (base - p[1]) / t)
        return ((p[0] if n[2] > 0 else -p[0]) / t, (base - p[1]) / t)

    def _add(self, mat, kind, pts, n, uvs, edge, col=None):
        if mat == "glow":
            kind = "glow"
        b = self.buf(mat, kind)
        i = len(b.p)
        for k, p in enumerate(pts):
            b.p.append((float(p[0]), float(p[1]), float(p[2])))
            nn = n[k] if isinstance(n, list) else n
            b.n.append((float(nn[0]), float(nn[1]), float(nn[2])))
            b.uv.append(uvs[k])
            b.edge.append(edge)
            b.col.append(col if col is not None else (1.0, 1.0, 1.0))
            b.grime.append(0.0)
        b.quads.append((i, i + 1, i + 2, i + 3) if len(pts) == 4 else (i, i + 1, i + 2, i + 2))
        return b

    def quad(self, mat, a, b, c, d, uvs=None, lm=False, edge=0.0, anchor=None, n=None, kind=None, sub=None, col=None):
        a, b, c, d = (np.asarray(v, np.float64) for v in (a, b, c, d))
        nn = norm(np.cross(b - a, d - a)) if n is None else n
        if uvs is None:
            uvs = [self.uvw(mat, p, nn, anchor) for p in (a, b, c, d)]
        if lm:
            bf = self._add(mat, "lm", (a, b, c, d), nn, uvs, edge, col)
            bf.rects.append((np.linalg.norm(b - a), np.linalg.norm(d - a)))
            return
        kind = kind or "vx"
        s = self.sub if sub is None else sub
        nu = max(1, int(math.ceil(max(np.linalg.norm(b - a), np.linalg.norm(c - d)) / s - 1e-6)))
        nv = max(1, int(math.ceil(max(np.linalg.norm(d - a), np.linalg.norm(c - b)) / s - 1e-6)))
        if nu * nv == 1:
            self._add(mat, kind, (a, b, c, d), nn if n is None or not isinstance(n, list) else n, uvs, edge, col)
            return
        U = [np.asarray(u, np.float64) for u in uvs]

        def at(Q, u, v):
            return (Q[0] * (1 - u) + Q[1] * u) * (1 - v) + (Q[3] * (1 - u) + Q[2] * u) * v
        P = (a, b, c, d)
        for i in range(nu):
            for j in range(nv):
                u0, u1, v0, v1 = i / nu, (i + 1) / nu, j / nv, (j + 1) / nv
                pts = [at(P, u0, v0), at(P, u1, v0), at(P, u1, v1), at(P, u0, v1)]
                us = [tuple(at(U, u0, v0)), tuple(at(U, u1, v0)), tuple(at(U, u1, v1)), tuple(at(U, u0, v1))]
                if isinstance(n, list):
                    N = [np.asarray(x) for x in n]
                    ns = [norm(at(N, u0, v0)), norm(at(N, u1, v0)), norm(at(N, u1, v1)), norm(at(N, u0, v1))]
                    self._add(mat, kind, pts, ns, us, edge, col)
                else:
                    self._add(mat, kind, pts, nn, us, edge, col)

    def tri(self, mat, a, b, c, uvs=None, edge=0.0, n=None, col=None):
        a, b, c = (np.asarray(v, np.float64) for v in (a, b, c))
        nn = norm(np.cross(b - a, c - a)) if n is None else n
        if uvs is None:
            uvs = [self.uvw(mat, p, nn) for p in (a, b, c)]
        self._add(mat, "vx", (a, b, c), nn, uvs, edge, col)

    # ---------------------------------------------------------------- boxes
    def cbox(self, mat, c, h, e=0.03, B=None, skip="", lm="", mats=None, anchor=None, uvscale=None, sub=None, uvoff=(0.0, 0.0), strip=None, col=None):
        """A chamfered box: centre c, half size h, chamfer e, B its axes as columns (3x3). skip: faces left out ("x" = -x, "X" = +x, ...). lm: faces that go to the lightmap.
        mats: {"Y": other material, ...}. strip: (v0, v1) maps every side face across its short way onto that band of the texture (trim sheets), metres."""
        c = np.asarray(c, np.float64)
        h = np.asarray(h, np.float64)
        B = np.eye(3) if B is None else B
        if np.linalg.det(B) < 0:          # mirrored axes: a box is the same either way round, so turn one back
            B = B.copy()
            B[:, 0] *= -1.0
        e = min(e, 0.45 * min(h))
        hi = h - e
        local = B is not None and not np.allclose(B, np.eye(3))
        mats = mats or {}
        t0 = TILE.get(mat, 4.0)

        def W(v):
            return c + B @ v

        def uv_of(m, v, ax, s):
            t = TILE.get(m, 4.0)
            o1, o2 = (ax + 1) % 3, (ax + 2) % 3
            if local:
                if ax == 1:
                    return ((v[0] + uvoff[0]) / t, (v[2] + uvoff[1]) / t)
                if ax == 0:
                    return ((-v[2] * s + uvoff[0]) / t, (-v[1] + uvoff[1]) / t)
                return ((v[0] * s + uvoff[0]) / t, (-v[1] + uvoff[1]) / t)
            p = W(v)
            nn = np.zeros(3)
            nn[ax] = s
            u = self.uvw(m, p, nn, anchor)
            return (u[0] + uvoff[0] / t, u[1] + uvoff[1] / t)
        names = "xyz"
        for ax in range(3):
            o1, o2 = (ax + 1) % 3, (ax + 2) % 3
            for s in (-1.0, 1.0):
                nm = names[ax] if s < 0 else names[ax].upper()
                if nm in skip:
                    continue
                m = mats.get(nm, mat)
                sg = [(-1, -1), (1, -1), (1, 1), (-1, 1)] if s > 0 else [(-1, -1), (-1, 1), (1, 1), (1, -1)]
                vs = []
                for (i, j) in sg:
                    v = np.zeros(3)
                    v[ax] = s * h[ax]
                    v[o1] = i * hi[o1]
                    v[o2] = j * hi[o2]
                    vs.append(v)
                if strip is not None and m == mat:
                    uvs = [self._strip_uv(v, ax, s, h, strip, t0) for v in vs]
                else:
                    uvs = [uv_of(m, v, ax, s) for v in vs]
                self.quad(m, *[W(v) for v in vs], uvs=uvs, lm=nm in lm, sub=sub, col=col)
        if e <= 0.002:
            return
        # chamfers along the edges
        for ax in range(3):
            o1, o2 = (ax + 1) % 3, (ax + 2) % 3
            for s1 in (-1.0, 1.0):
                for s2 in (-1.0, 1.0):
                    n1 = names[o1] if s1 < 0 else names[o1].upper()
                    n2 = names[o2] if s2 < 0 else names[o2].upper()
                    if n1 in skip or n2 in skip:
                        continue

                    def pt(a, k):
                        v = np.zeros(3)
                        v[ax] = a * hi[ax]
                        v[o1] = s1 * (h[o1] if k == 0 else hi[o1])
                        v[o2] = s2 * (hi[o2] if k == 0 else h[o2])
                        return v
                    q = [pt(-1, 0), pt(1, 0), pt(1, 1), pt(-1, 1)]
                    nn = np.zeros(3)
                    nn[o1], nn[o2] = s1, s2
                    if np.dot(np.cross(q[1] - q[0], q[3] - q[0]), nn) < 0:
                        q = [q[0], q[3], q[2], q[1]]
                    if strip is not None:
                        uvs = [self._strip_uv(v, o1 if h[o1] > h[o2] else o2, 1.0, h, strip, t0) for v in q]
                    else:
                        uvs = [uv_of(mat, v, o1, s1) for v in q]
                    self.quad(mat, *[W(v) for v in q], uvs=uvs, edge=1.0, sub=sub, col=col)
        # corners
        for sx in (-1.0, 1.0):
            for sy in (-1.0, 1.0):
                for sz in (-1.0, 1.0):
                    bad = False
                    for ax, sg in ((0, sx), (1, sy), (2, sz)):
                        if (names[ax] if sg < 0 else names[ax].upper()) in skip:
                            bad = True
                    if bad:
                        continue
                    a = V(sx * h[0], sy * hi[1], sz * hi[2])
                    b = V(sx * hi[0], sy * h[1], sz * hi[2])
                    d = V(sx * hi[0], sy * hi[1], sz * h[2])
                    if np.dot(np.cross(b - a, d - a), V(sx, sy, sz)) < 0:
                        b, d = d, b
                    self.tri(mat, W(a), W(b), W(d), edge=1.0, col=col)

    def _strip_uv(self, v, ax, s, h, strip, t):
        o = [k for k in range(3) if k != ax]
        # the longer of the face's two ways runs along the strip
        if h[o[0]] >= h[o[1]]:
            la, sa = o[0], o[1]
        else:
            la, sa = o[1], o[0]
        f = (v[sa] / max(h[sa], 1e-6) + 1.0) * 0.5
        if sa == 1:
            f = 1.0 - f
        return (v[la] / t, (strip[0] + (strip[1] - strip[0]) * f) / t)

    def box(self, mat, x0, x1, y0, y1, z0, z1, e=0.03, **k):
        self.cbox(mat, V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V((x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2), e, **k)

    @staticmethod
    def frame(z, up=UP):
        """Axes (columns) with local z along z, y near up."""
        z = norm(np.asarray(z, np.float64))
        u = up if abs(np.dot(z, up)) < 0.96 else (V(1, 0, 0) if abs(z[0]) < 0.9 else V(0, 0, 1))
        y = norm(u - z * np.dot(u, z))
        x = np.cross(y, z)
        return np.stack([x, y, z], 1)

    @staticmethod
    def right(F):
        """The same frame, right-handed: for shapes that are round about their z."""
        if np.linalg.det(F) < 0:
            F = F.copy()
            F[:, 0] *= -1.0
        return F

    @staticmethod
    def yaw(a):
        """Axes turned by a about y: local z points to (sin a, 0, cos a)."""
        s, c = math.sin(a), math.cos(a)
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], np.float64)

    def bar(self, mat, p, q, w, d=None, e=0.02, up=UP, **k):
        """A square bar from p to q, w across, d deep (along up)."""
        p, q = np.asarray(p, np.float64), np.asarray(q, np.float64)
        L = np.linalg.norm(q - p)
        self.cbox(mat, (p + q) / 2, V(w / 2, (d or w) / 2, L / 2), e, B=self.frame(q - p, up), **k)

    # ---------------------------------------------------------------- round things
    def cyl(self, mat, p, q, r0, r1=None, n=12, caps=(True, True), ch=0.0, sub=None, smooth=True, capmat=None, vscale=1.0, col=None, phase=0.0):
        """A round bar from p to q (r0 at p, r1 at q), chamfered ends of ch."""
        p, q = np.asarray(p, np.float64), np.asarray(q, np.float64)
        r1 = r0 if r1 is None else r1
        L = np.linalg.norm(q - p)
        F = self.frame(q - p)
        if ch > 0:
            prof = [(r0 - ch, 0.0), (r0, ch), (r1, L - ch), (r1 - ch, L)]
            edges = [1.0, 0.0, 1.0]
        else:
            prof = [(r0, 0.0), (r1, L)]
            edges = [0.0]
        self.lathe(mat, p, F, prof, n, edges, caps, sub, smooth, capmat, col, phase)

    def lathe(self, mat, o, F, prof, n=16, edges=None, caps=(False, False), sub=None, smooth=True, capmat=None, col=None, phase=0.0, arc=(0.0, 1.0), mats=None):
        """A turned shape: prof [(radius, along)] round F's z axis from o. edges: the edge mark of each segment. arc: the part of the circle (turns)."""
        t = TILE.get(mat, 4.0)
        sub = self.sub if sub is None else sub
        o = np.asarray(o, np.float64)
        F = self.right(F)
        x, y, z = F[:, 0], F[:, 1], F[:, 2]
        m = max(3, int(round(n * (arc[1] - arc[0]))))
        angs = [phase + math.tau * (arc[0] + (arc[1] - arc[0]) * i / m) for i in range(m + 1)]
        dirs = [x * math.cos(a) + y * math.sin(a) for a in angs]
        s_acc = 0.0
        rmax = max(r for r, _ in prof)
        for k in range(len(prof) - 1):
            (ra, ta), (rb, tb) = prof[k], prof[k + 1]
            seg = math.hypot(rb - ra, tb - ta)
            if seg < 1e-6:
                continue
            mm = mats[k] if mats else mat
            t = TILE.get(mm, 4.0)
            nr, nt = (tb - ta) / seg, -(rb - ra) / seg      # outward normal in (radial, along)
            cuts = max(1, int(math.ceil(seg / sub - 1e-6)))
            for c in range(cuts):
                f0, f1 = c / cuts, (c + 1) / cuts
                r0, t0 = ra + (rb - ra) * f0, ta + (tb - ta) * f0
                r1, t1 = ra + (rb - ra) * f1, ta + (tb - ta) * f1
                for i in range(m):
                    d0, d1 = dirs[i], dirs[i + 1]
                    a = o + d0 * r0 + z * t0
                    b = o + d1 * r0 + z * t0
                    cc = o + d1 * r1 + z * t1
                    d = o + d0 * r1 + z * t1
                    n0, n1 = d0 * nr + z * nt, d1 * nr + z * nt
                    ns = [n0, n1, n1, n0] if smooth else [norm((n0 + n1) / 2)] * 4
                    u0, u1 = rmax * angs[i] / t, rmax * angs[i + 1] / t
                    v0, v1 = (s_acc + seg * f0) / t, (s_acc + seg * f1) / t
                    if r0 < 1e-5:
                        self._add(mm, "vx", (a, cc, d), [ns[0], ns[1], ns[0]], [(u0, v0), (u1, v1), (u0, v1)], edges[k] if edges else 0.0, col)
                    elif r1 < 1e-5:
                        self._add(mm, "vx", (a, b, d), [ns[0], ns[1], ns[0]], [(u0, v0), (u1, v0), (u0, v1)], edges[k] if edges else 0.0, col)
                    else:
                        self._add(mm, "vx", (a, b, cc, d), ns, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], edges[k] if edges else 0.0, col)
            s_acc += seg
        cm = capmat or mat
        t = TILE.get(cm, 4.0)
        for w in (0, 1):
            if not caps[w]:
                continue
            r, tt = prof[0] if w == 0 else prof[-1]
            if r < 1e-4:
                continue
            ctr = o + z * tt
            nn = -z if w == 0 else z
            for i in range(m):
                d0, d1 = dirs[i], dirs[i + 1]
                A, Bv = ctr + d0 * r, ctr + d1 * r
                uvA = (math.cos(angs[i]) * r / t, math.sin(angs[i]) * r / t)
                uvB = (math.cos(angs[i + 1]) * r / t, math.sin(angs[i + 1]) * r / t)
                if w == 0:
                    self._add(cm, "vx", (ctr, Bv, A), nn, [(0, 0), uvB, uvA], 0.0, col)
                else:
                    self._add(cm, "vx", (ctr, A, Bv), nn, [(0, 0), uvA, uvB], 0.0, col)

    def ring(self, mat, o, F, R, r, n=24, m=8, sub=None, col=None):
        """A torus: big radius R, tube r."""
        prof = [(R + r * math.cos(math.tau * k / m), r * math.sin(math.tau * k / m)) for k in range(m + 1)]
        o = np.asarray(o, np.float64)
        F = self.right(F)
        x, y, z = F[:, 0], F[:, 1], F[:, 2]
        t = TILE.get(mat, 4.0)
        for k in range(m):
            for i in range(n):
                a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
                d0, d1 = x * math.cos(a0) + y * math.sin(a0), x * math.cos(a1) + y * math.sin(a1)
                pts, ns = [], []
                for (dv, kk) in ((d0, k), (d1, k), (d1, k + 1), (d0, k + 1)):
                    rr, tt = prof[kk]
                    pts.append(o + dv * rr + z * tt)
                    ph = math.tau * kk / m
                    ns.append(dv * math.cos(ph) + z * math.sin(ph))
                self._add(mat, "vx", pts, ns, [(R * a0 / t, r * math.tau * k / m / t), (R * a1 / t, r * math.tau * k / m / t), (R * a1 / t, r * math.tau * (k + 1) / m / t), (R * a0 / t, r * math.tau * (k + 1) / m / t)], 0.0, col)

    def pipe(self, mat, pts, r, n=10, collar="cast", joint=True, sub=None):
        """A run of pipe with a collar at each joint."""
        pts = [np.asarray(p, np.float64) for p in pts]
        for a, b in zip(pts[:-1], pts[1:]):
            self.cyl(mat, a, b, r, n=n, caps=(False, False), sub=sub)
        if joint:
            for i, p in enumerate(pts):
                d = norm(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
                self.cyl(collar, p - d * r * 0.8, p + d * r * 0.8, r * 1.3, n=n, ch=r * 0.2)

    def sphere(self, mat, c, r, n=12, m=8, col=None, squash=1.0):
        F = np.stack([V(1, 0, 0), V(0, 0, -1), V(0, 1, 0)], 1)
        prof = []
        for k in range(m + 1):
            a = -math.pi / 2 + math.pi * k / m
            prof.append((max(r * math.cos(a), 0.0), r * math.sin(a) * squash))
        self.lathe(mat, np.asarray(c, np.float64), F, prof, n, None, (False, False), smooth=True, col=col)

    # ---------------------------------------------------------------- flat shapes
    def prism(self, mat, pts, o, F, depth, e=0.0, caps=True, side=None, col=None, sub=None):
        """A convex outline (2D points, counter-clockwise in F's x,y) pushed `depth` along F's z from o: gussets, fins, brackets, pylons."""
        o = np.asarray(o, np.float64)
        x, y, z = F[:, 0], F[:, 1], F[:, 2]
        # whichever way the outline was listed and whichever hand the axes are: counter-clockwise seen from outside
        area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
        if (area < 0) != (np.linalg.det(F) < 0):
            pts = list(pts)[::-1]
        P = [o + x * a + y * b for a, b in pts]
        Q = [p + z * depth for p in P]
        n = len(P)
        for i in range(n):
            j = (i + 1) % n
            self.quad(side or mat, P[i], P[j], Q[j], Q[i], col=col, sub=sub)
        if caps:
            t = TILE.get(mat, 4.0)
            for i in range(1, n - 1):
                self._add(mat, "vx", (Q[0], Q[i], Q[i + 1]), z, [(pts[k][0] / t, -pts[k][1] / t) for k in (0, i, i + 1)], 0.0, col)
                self._add(mat, "vx", (P[0], P[i + 1], P[i]), -z, [(pts[k][0] / t, -pts[k][1] / t) for k in (0, i + 1, i)], 0.0, col)

    def sheet(self, mat, o, F, w, h, uv=(0, 0, 1, 1), kind="vx", lift=0.0, sub=None, col=None):
        """A flat picture w x h centred at o, facing F's z; uv = (u0, v0, u1, v1) with v down."""
        o = np.asarray(o, np.float64) + F[:, 2] * lift
        x, y = F[:, 0] * w / 2, F[:, 1] * h / 2
        u0, v0, u1, v1 = uv
        self.quad(mat, o - x - y, o + x - y, o + x + y, o - x + y, uvs=[(u0, v1), (u1, v1), (u1, v0), (u0, v0)], kind=kind, sub=sub if sub is not None else 2.0, col=col)

    def light(self, kind, at, color, power, dir=(0, -1, 0), size=0.6, size2=None, layer="base", spot=None):
        self.lights.append({"kind": kind, "at": tuple(float(v) for v in at), "color": tuple(color), "power": float(power), "dir": tuple(float(v) for v in dir), "size": size, "size2": size2, "layer": layer, "spot": spot, "zone": self.zone})
