"""Bottom to Top · group 9 · heritage: stronghold, belfry, megalith, lintel, endpost, grazer.

Game axes: +X right, +Y up, +Z front. Ground at y=0, one static 'body' each.
Channels: 'stone' mid masonry, 'wall' paler stone, 'door' deep shadow, 'trim'
light dressings, 'slate' roofs, 'accent' region colour. The renderer draws both
sides of every polygon, so layered details sit at least 15 mm apart and no two
visible faces share a plane.
"""
from math import cos, sin, sqrt, pi, tau

INK, IRON, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x15191E, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
CREAM, AMBER, RED, BRASS, OAKWOOD, LICHEN = 0xF4EFE2, 0xF4A12C, 0xD8422A, 0xC9A24A, 0x4A3528, 0xA9A24E
SEAGREEN, TEAL, GLASS, CONCRETE = 0x2F7F78, 0x16495D, 0x234457, 0xC9C7BC
ST, WL, SHADE, DRESS, SL, AC = ('stone', 'stone'), ('wall', 'stone'), ('door', 'matte'), ('trim', 'stone'), ('slate', 'roof'), ('accent', 'paint')


# ----------------------------------------------------------------------------
# helpers: oriented quads and blocks
# ----------------------------------------------------------------------------
def qf(a, x0, x1, y0, y1, z, c, m='matte'):
    a.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, m)


def qb(a, x0, x1, y0, y1, z, c, m='matte'):
    a.face([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], c, m)


def qr(a, x, y0, y1, z0, z1, c, m='matte'):
    a.face([(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)], c, m)


def ql(a, x, y0, y1, z0, z1, c, m='matte'):
    a.face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, m)


def qt(a, x0, x1, y, z0, z1, c, m='matte'):
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], c, m)


def qu(a, x0, x1, y, z0, z1, c, m='matte'):
    a.face([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], c, m)


def block(a, x0, x1, y0, y1, z0, z1, c, m='matte', skip=''):
    """Box by extents; skip any of f b l r t u (front, back, left, right, top, under). 2 triangles a face."""
    if 'f' not in skip: qf(a, x0, x1, y0, y1, z1, c, m)
    if 'b' not in skip: qb(a, x0, x1, y0, y1, z0, c, m)
    if 'l' not in skip: ql(a, x0, y0, y1, z0, z1, c, m)
    if 'r' not in skip: qr(a, x1, y0, y1, z0, z1, c, m)
    if 't' not in skip: qt(a, x0, x1, y1, z0, z1, c, m)
    if 'u' not in skip: qu(a, x0, x1, y0, z0, z1, c, m)


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def lathe(a, levels, cols, top=None, bottom=None, omit=()):
    """Stack of plan outlines, (y, [(x, z)...]) bottom up, each with its +X side heading to +Z first.
    cols[i] colours band i (None leaves it open). omit is a set of (band, edge) pairs rebuilt elsewhere.
    A band costs 2 triangles an edge, a cap one an edge."""
    n = len(levels[0][1])
    verts, groups = [], {}
    for y, plan in levels:
        verts += [(x, y, z) for x, z in plan]
    for l in range(len(levels) - 1):
        if cols[l]:
            for i in range(n):
                if (l, i) in omit:
                    continue
                j = (i + 1) % n
                groups.setdefault(cols[l], []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    for key, l, up in ((top, len(levels) - 1, True), (bottom, 0, False)):
        if key:
            y, plan = levels[l]
            c = len(verts)
            verts.append((sum(p[0] for p in plan) / n, y, sum(p[1] for p in plan) / n))
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(key, []).append((c, l*n + j, l*n + i) if up else (c, l*n + i, l*n + j))
    send(a, verts, groups)


def sq8(cx, cz, hx, hz, c):
    return [(cx + hx, cz - hz + c), (cx + hx, cz + hz - c), (cx + hx - c, cz + hz), (cx - hx + c, cz + hz),
            (cx - hx, cz + hz - c), (cx - hx, cz - hz + c), (cx - hx + c, cz - hz), (cx + hx - c, cz - hz)]


def sq4(cx, cz, hx, hz):
    return [(cx + hx, cz - hz), (cx + hx, cz + hz), (cx - hx, cz + hz), (cx - hx, cz - hz)]


def circ(cx, cz, r, n):
    return [(cx + r*cos(tau*(k + 0.5)/n), cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


# ----------------------------------------------------------------------------
# helpers: wall frames. A frame maps (u along the wall, y up, d outward) onto any vertical wall plane.
# ----------------------------------------------------------------------------
def gf(cx, cz, ux, uz):
    """Frame with origin (cx, cz) and unit wall direction (ux, uz); outward is to the left of u seen from above."""
    return lambda u, y, d=0.0: (cx + u*ux - d*uz, y, cz + u*uz + d*ux)


def side(kind, off, cx=0.0, cz=0.0):
    """Frames for the four faces of a square plan centred (cx, cz): 'f' +Z, 'b' -Z, 'r' +X, 'l' -X."""
    if kind == 'f':
        return gf(cx, cz + off, 1, 0)
    if kind == 'b':
        return gf(cx, cz - off, -1, 0)
    if kind == 'r':
        return gf(cx + off, cz, 0, -1)
    return gf(cx - off, cz, 0, 1)


def facet(p, q):
    """Frame of the flat lathe facet between consecutive plan points p and q, and its half width."""
    dx, dz = p[0] - q[0], p[1] - q[1]
    w = sqrt(dx*dx + dz*dz)
    return gf((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, dx / w, dz / w), w / 2


def fq(a, M, u0, u1, y0, y1, d, c, m='matte'):
    a.face([M(u0, y0, d), M(u1, y0, d), M(u1, y1, d), M(u0, y1, d)], c, m)


def fp(a, M, pts, d, c, m='matte'):
    a.face([M(u, y, d) for u, y in pts], c, m)


def fbox(a, M, u0, u1, y0, y1, d0, d1, c, m='matte', skip=''):
    """Box standing on a wall frame from depth d0 to d1; skip any of f l r t u."""
    if 'f' not in skip: fq(a, M, u0, u1, y0, y1, d1, c, m)
    if 'l' not in skip: a.face([M(u0, y0, d0), M(u0, y0, d1), M(u0, y1, d1), M(u0, y1, d0)], c, m)
    if 'r' not in skip: a.face([M(u1, y0, d1), M(u1, y0, d0), M(u1, y1, d0), M(u1, y1, d1)], c, m)
    if 't' not in skip: a.face([M(u0, y1, d0), M(u0, y1, d1), M(u1, y1, d1), M(u1, y1, d0)], c, m)
    if 'u' not in skip: a.face([M(u0, y0, d0), M(u1, y0, d0), M(u1, y0, d1), M(u0, y0, d1)], c, m)


def fgrid(a, M, u0, u1, ys, ops, tone):
    """Wall cut round rectangular openings (u0, u1, y0, y1). ys: bottom, colour breaks, top. tone(y) -> key."""
    cuts = sorted(set(ys) | {v for o in ops for v in (o[2], o[3])})
    for ya, yb in zip(cuts, cuts[1:]):
        ym, cur = (ya + yb) / 2, u0
        for o in sorted(o for o in ops if o[2] < ym < o[3]):
            if o[0] > cur + 1e-6:
                fq(a, M, cur, o[0], ya, yb, 0, *tone(ym))
            cur = o[1]
        if cur < u1 - 1e-6:
            fq(a, M, cur, u1, ya, yb, 0, *tone(ym))


def recess(a, M, o, r, rev, back):
    """Four reveals and the back plane of a rectangular opening cut by fgrid: 10 triangles."""
    u0, u1, y0, y1 = o
    a.face([M(u0, y0, 0), M(u0, y0, -r), M(u0, y1, -r), M(u0, y1, 0)], *rev)
    a.face([M(u1, y0, -r), M(u1, y0, 0), M(u1, y1, 0), M(u1, y1, -r)], *rev)
    a.face([M(u0, y1, -r), M(u1, y1, -r), M(u1, y1, 0), M(u0, y1, 0)], *rev)
    a.face([M(u0, y0, 0), M(u1, y0, 0), M(u1, y0, -r), M(u0, y0, -r)], *rev)
    if back:
        fq(a, M, u0, u1, y0, y1, -r, *back)


def arch(a, M, uc, y0, w, hr, ha, lod, wall, r, rev, back):
    """Pointed opening: jambs hr high, then an arch rising ha to a point, r deep. The caller cuts the
    rectangle (uc-w/2, uc+w/2, y0, y0+hr+ha) with fgrid at the close level. 15 triangles close, 3 otherwise."""
    u0, u1, ys = uc - w/2, uc + w/2, y0 + hr
    yt = ys + ha
    if lod > 0:
        fq(a, M, u0, u1, y0, ys, 0.04, *back)
        fp(a, M, [(u0, ys), (u1, ys), (uc, yt)], 0.04, *back)
        return
    fp(a, M, [(u0, ys), (uc, yt), (u0, yt)], 0, *wall)
    fp(a, M, [(u1, ys), (u1, yt), (uc, yt)], 0, *wall)
    a.face([M(u0, y0, 0), M(u0, y0, -r), M(u0, ys, -r), M(u0, ys, 0)], *rev)
    a.face([M(u1, y0, -r), M(u1, y0, 0), M(u1, ys, 0), M(u1, ys, -r)], *rev)
    a.face([M(u0, ys, 0), M(u0, ys, -r), M(uc, yt, -r), M(uc, yt, 0)], *rev)
    a.face([M(u1, ys, -r), M(u1, ys, 0), M(uc, yt, 0), M(uc, yt, -r)], *rev)
    a.face([M(u0, y0, 0), M(u1, y0, 0), M(u1, y0, -r), M(u0, y0, -r)], *rev)
    fq(a, M, u0, u1, y0, ys, -r, *back)
    fp(a, M, [(u0, ys), (u1, ys), (uc, yt)], -r, *back)


def hood(a, M, uc, ys, yt, w, col=DRESS):
    """Hood mould over a pointed arch: two beams, 24 triangles."""
    for sg in (-1, 1):
        a.beam(M(uc + sg*(w/2 + 0.15), ys - 0.05, 0.06), M(uc, yt + 0.2, 0.06), 0.18, col[0], col[1], depth=0.12)


# ----------------------------------------------------------------------------
# helpers: faceted organic solids, every triangle turned away from the solid's centre
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(u, v):
    return (u[1]*v[2] - u[2]*v[1], u[2]*v[0] - u[0]*v[2], u[0]*v[1] - u[1]*v[0])


def unit(v):
    l = sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2]) or 1.0
    return (v[0]/l, v[1]/l, v[2]/l)


def mix(p, q, t):
    return tuple(p[i] + (q[i] - p[i]) * t for i in range(3))


def rng(seed):
    state = [seed * 7919 + 17]
    def f():
        state[0] = (state[0] * 1103515245 + 12345) & 0x7fffffff
        return state[0] / 0x7fffffff
    return f


def rock_key(n):
    if n[1] > 0.55:
        return ('trim', 'stone')
    if n[1] < 0.15 and n[0] + n[2] < -0.25:
        return ('door', 'stone')
    return ('stone', 'stone')


class Builder:
    def __init__(self):
        self.verts, self.groups, self.count = [], {}, 0

    def tri(self, p, q, r, centre, key):
        n = cross(sub(q, p), sub(r, p))
        mid = ((p[0] + q[0] + r[0]) / 3, (p[1] + q[1] + r[1]) / 3, (p[2] + q[2] + r[2]) / 3)
        out = sub(mid, centre)
        if n[0]*out[0] + n[1]*out[1] + n[2]*out[2] < 0:
            q, r = r, q
            n = (-n[0], -n[1], -n[2])
        if callable(key):
            key = key(unit(n))
        i = len(self.verts)
        self.verts += [p, q, r]
        self.groups.setdefault(key, []).append((i, i + 1, i + 2))
        self.count += 1

    def quad(self, p, q, r, s, centre, key):
        self.tri(p, q, r, centre, key)
        self.tri(p, r, s, centre, key)

    def skin(self, rings, key, cap0=True, cap1=True):
        """Skin consecutive rings of 3D points (same count); optional fan caps. 2 triangles an edge a band."""
        n = len(rings[0])
        mids = [tuple(sum(p[k] for p in r) / n for k in range(3)) for r in rings]
        for i in range(len(rings) - 1):
            c = mix(mids[i], mids[i + 1], 0.5)
            for j in range(n):
                k = (j + 1) % n
                self.quad(rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j], c, key)
        for on, i, j in ((cap0, 0, 1), (cap1, len(rings) - 1, len(rings) - 2)):
            if on:
                inside = mix(mids[i], mids[j], 0.5)
                for a_ in range(n):
                    self.tri(mids[i], rings[i][a_], rings[i][(a_ + 1) % n], inside, key)

    def send(self, a):
        send(a, self.verts, self.groups)


# ----------------------------------------------------------------------------
# megalith · standing stone 2.6 x 1.9 in plan, shoulders at y=4.9 to carry a lintel, base sunk 0.9
# lintel · 6 x 1.25 x 2.1 capstone with its pivot at its very centre
# ----------------------------------------------------------------------------
def stone_ring(y, hx, hz, n, rnd, cx=0.0, cz=0.0, tilt=(0.0, 0.0), rough=0.14):
    """Worn rounded-rectangle outline with n corners; tilt slopes the ring in x and z."""
    pts = []
    for i in range(n):
        t = tau * (i + 0.5) / n
        c, s = cos(t), sin(t)
        k = 1 - rough * rnd()
        x = cx + hx * k * (1 if c > 0 else -1) * abs(c) ** 0.55
        z = cz + hz * k * (1 if s > 0 else -1) * abs(s) ** 0.55
        pts.append((x, y + tilt[0] * (x - cx) + tilt[1] * (z - cz), z))
    return pts


def megalith(a, lod):
    B = Builder()
    rnd = rng(5)
    if lod == 0:
        n = 10
        rings = [stone_ring(-0.90, 1.34, 0.98, n, rnd, rough=0.05), stone_ring(0.35, 1.22, 0.90, n, rnd, 0.03, 0.0),
                 stone_ring(1.90, 1.30, 0.95, n, rnd, -0.04, 0.03), stone_ring(3.50, 1.24, 0.90, n, rnd, 0.02, -0.02),
                 stone_ring(4.55, 1.16, 0.84, n, rnd, 0.0, 0.0, (0.03, -0.02)), stone_ring(4.90, 0.98, 0.70, n, rnd, 0.0, 0.0, (0.02, 0.0), 0.06)]
    else:
        n = 5
        rings = [stone_ring(-0.90, 1.34, 0.98, n, rnd, rough=0.05), stone_ring(1.90, 1.30, 0.95, n, rnd, -0.04, 0.03),
                 stone_ring(4.55, 1.16, 0.84, n, rnd), stone_ring(4.90, 0.98, 0.70, n, rnd, rough=0.06)]
    B.skin(rings, rock_key, cap0=False)
    if lod == 0:
        # a broken corner near the top, a weathered vertical groove, lichen
        p = rings[4][2]
        c = (0.0, 4.0, 0.0)
        q0, q1, q2 = mix(p, rings[4][1], 0.45), mix(p, rings[4][3], 0.45), mix(p, rings[3][2], 0.40)
        out = unit((p[0], 0.0, p[2]))
        lift = lambda v, d: (v[0] + out[0]*d, v[1] + d*0.3, v[2] + out[2]*d)
        B.tri(lift(q0, 0.03), lift(q1, 0.03), lift(q2, 0.03), c, ('door', 'stone'))
        for i, (v0, v1) in ((7, (0.25, 0.75)), (0, (0.15, 0.6))):
            lo, hi = rings[1][i], rings[3][i]
            lo2, hi2 = rings[1][(i + 1) % n], rings[3][(i + 1) % n]
            o = unit((lo[0] + lo2[0], 0.0, lo[2] + lo2[2]))
            pt = lambda u, v: (mix(mix(lo, lo2, u), mix(hi, hi2, u), v)[0] + o[0]*0.06, mix(lo, hi, v)[1],
                               mix(mix(lo, lo2, u), mix(hi, hi2, u), v)[2] + o[2]*0.06)
            B.quad(pt(0.25, v0), pt(0.75, v0), pt(0.7, v1), pt(0.3, v1), c, (LICHEN, 'stone'))
    B.send(a)
    return B.count


def lintel(a, lod):
    B = Builder()
    rnd = rng(9)
    n = 8 if lod == 0 else 5
    xs = (-3.0, -2.75, -1.3, 0.4, 2.1, 2.8, 3.0) if lod == 0 else (-3.0, -0.2, 3.0)
    sag = {-3.0: -0.04, -2.75: -0.03, -1.3: 0.02, 0.4: 0.03, 2.1: 0.0, 2.8: -0.05, 3.0: -0.07, -0.2: 0.03}
    rings = []
    for x in xs:
        end = abs(x) > 2.9
        ring = stone_ring(0.0, 0.625 * (0.86 if end else 1.0), 1.05 * (0.88 if end else 1.0), n, rnd, rough=0.08)
        rings.append([(x + 0.05 * (rnd() - 0.5), py + sag[x], pz) for (py, _, pz) in ring])   # ring lies in the y-z plane
    B.skin(rings, rock_key)
    if lod == 0:
        c = (0.0, 0.0, 0.0)
        for i, (u0, u1) in ((2, (0.2, 0.8)), (3, (0.3, 0.7))):                               # lichen on the top facets
            top = max(range(n), key=lambda k: rings[i][k][1] + rings[i][(k + 1) % n][1])
            a0, a1 = rings[i][top], rings[i][(top + 1) % n]
            b0, b1 = rings[i + 1][top], rings[i + 1][(top + 1) % n]
            up = lambda v: (v[0], v[1] + 0.05, v[2])
            B.quad(up(mix(mix(a0, a1, 0.2), mix(b0, b1, 0.2), u0)), up(mix(mix(a0, a1, 0.8), mix(b0, b1, 0.8), u0)),
                   up(mix(mix(a0, a1, 0.8), mix(b0, b1, 0.8), u1)), up(mix(mix(a0, a1, 0.2), mix(b0, b1, 0.2), u1)), c, (LICHEN, 'stone'))
    B.send(a)
    return B.count


# ----------------------------------------------------------------------------
# grazer · chunky concrete longhorn, nose to +Z, head turned to its right · 1.05 wide, 1.63 tall, 3 long
# ----------------------------------------------------------------------------
def oring(c, d, hw, hh, n, sq=0.7):
    """Chunky n-gon of half width hw and half height hh in the plane square to direction d."""
    d = unit(d)
    r = unit(cross((0.0, 1.0, 0.0), d))
    u = cross(d, r)
    pts = []
    for i in range(n):
        t = tau * (i + 0.5) / n
        cs, sn = cos(t), sin(t)
        p, q = hw * (1 if cs > 0 else -1) * abs(cs) ** sq, hh * (1 if sn > 0 else -1) * abs(sn) ** sq
        pts.append((c[0] + r[0]*p + u[0]*q, c[1] + r[1]*p + u[1]*q, c[2] + r[2]*p + u[2]*q))
    return pts


def hring(c, r, n, turn=0.0):
    return [(c[0] + r*cos(tau*i/n + turn), c[1], c[2] + r*sin(tau*i/n + turn)) for i in range(n)]


def patch(B, p, n, su, sv, key, lift=0.02):
    """Small diamond lying on a surface whose outward direction is n."""
    n = unit(n)
    u = unit(cross(n, (0.0, 1.0, 0.0)) if abs(n[1]) < 0.95 else (1.0, 0.0, 0.0))
    v = cross(u, n)
    q = (p[0] + n[0]*lift, p[1] + n[1]*lift, p[2] + n[2]*lift)
    pts = [(q[0] + s*u[0]*su + t*v[0]*sv, q[1] + s*u[1]*su + t*v[1]*sv, q[2] + s*u[2]*su + t*v[2]*sv)
           for s, t in ((1, 0), (0, 1), (-1, 0), (0, -1))]
    B.quad(pts[0], pts[1], pts[2], pts[3], (p[0] - n[0], p[1] - n[1], p[2] - n[2]), key)


def grazer(a, lod):
    B = Builder()
    CON, SALT, HOOF, HORN = (CONCRETE, 'matte'), ('trim', 'paint'), (DARK, 'matte'), (CREAM, 'matte')
    hi = lod == 0
    n = 8 if hi else 5
    Z = (0.0, 0.0, 1.0)
    spine = [((0, 0.98, -1.30), Z, 0.30, 0.30), ((0, 0.95, -1.00), Z, 0.46, 0.38), ((0, 0.92, -0.30), Z, 0.50, 0.40),
             ((0, 0.97, 0.45), Z, 0.47, 0.42), ((0.0, 1.02, 0.85), Z, 0.30, 0.33), ((0.10, 1.12, 1.10), (0.3, 0.25, 1), 0.22, 0.27),
             ((0.22, 1.20, 1.27), (0.6, 0.0, 1), 0.21, 0.24), ((0.32, 1.12, 1.38), (0.6, -0.5, 1), 0.17, 0.19)]
    muzzle = ((0.37, 1.03, 1.44), (0.6, -0.6, 1), 0.125, 0.125)
    if not hi:
        spine = [spine[0], spine[2], spine[3], spine[4], spine[6], spine[7]]
    rings = [oring(c, d, hw, hh, n) for c, d, hw, hh in spine]
    B.skin(rings, CON, cap1=False)                                                             # body, neck and head
    B.skin([rings[-1], oring(*muzzle, n)], SALT, cap0=False)                                   # pale muzzle
    # legs: concrete shanks into dark hooves that run 0.2 below the ground
    m = 6 if hi else 3
    for x, z, lean in ((0.30, 0.55, 0.05), (-0.30, 0.62, -0.03), (0.30, -0.95, -0.04), (-0.30, -0.88, 0.06)):
        top, knee, fet = hring((x, 0.80, z), 0.14, m), hring((x * 0.97, 0.42, z + lean), 0.095, m, 0.3), hring((x * 0.95, 0.09, z + lean * 0.6), 0.078, m)
        h0, h1 = hring((x * 0.95, 0.03, z + lean * 0.6 + 0.01), 0.105, m), hring((x * 0.95, -0.20, z + lean * 0.6 + 0.02), 0.112, m)
        if hi:
            B.skin([top, knee, fet], CON, cap0=False, cap1=False)
            B.skin([fet, h0, h1], HOOF, cap0=False)
        else:
            B.skin([top, h1], CON, cap0=False)
    # long horns rising from the poll, curled tail with a tuft
    hm = 4 if hi else 3
    for base, mid, tip in (((0.375, 1.34, 1.19), (0.49, 1.49, 1.13), (0.46, 1.62, 1.19)),
                           ((0.07, 1.36, 1.36), (-0.06, 1.50, 1.42), (-0.02, 1.62, 1.46))):
        if hi:
            B.skin([oring(base, sub(mid, base), 0.05, 0.05, hm, 1.0), oring(mid, sub(tip, base), 0.035, 0.035, hm, 1.0),
                    oring(tip, sub(tip, mid), 0.012, 0.012, hm, 1.0)], HORN, cap0=False)
        else:
            B.skin([oring(base, sub(tip, base), 0.05, 0.05, hm, 1.0), oring(tip, sub(tip, base), 0.012, 0.012, hm, 1.0)], HORN, cap0=False, cap1=False)
    tail = [(0.0, 1.20, -1.33), (0.0, 0.95, -1.44), (0.09, 0.70, -1.43), (0.15, 0.62, -1.34)]
    if hi:
        B.skin([oring(tail[0], (0, -1, -0.4), 0.035, 0.035, 3, 1.0), oring(tail[1], (0.05, -1, 0.1), 0.03, 0.03, 3, 1.0),
                oring(tail[2], (0.3, -1, 0.3), 0.028, 0.028, 3, 1.0), oring(tail[3], (0.5, -0.5, 1), 0.05, 0.05, 3, 1.0)], CON, cap0=False)
    else:
        B.skin([oring(tail[0], (0, -1, -0.3), 0.035, 0.035, 3, 1.0), oring(tail[2], (0.05, -1, 0.1), 0.03, 0.03, 3, 1.0)], CON,
               cap0=False, cap1=False)
    # painted wave along each flank: sea colour over salt
    def flank(z):
        return 0.435 + 0.038 * (1 - abs(z + 0.3) / 0.75) + 0.025
    zs = [-0.95 + 0.25 * i for i in range(7)] if hi else [-0.95, -0.2, 0.55]
    for s in (-1, 1):
        for i, (z0, z1) in enumerate(zip(zs, zs[1:])):
            for y, key, th in ((1.00, AC, 0.07), (0.86, SALT, 0.05)):
                ya, yb = (y - 0.05, y + 0.05) if i % 2 == 0 else (y + 0.05, y - 0.05)
                B.quad((s*flank(z0), ya, z0), (s*flank(z1), yb, z1), (s*flank(z1), yb + th, z1), (s*flank(z0), ya + th, z0), (0, 0.95, 0), key)
    if hi:
        # ears, eyes, nostrils, an angular blanket on the back, a diamond on the brow, shoulder flashes
        for p, q, r in (((0.40, 1.27, 1.17), (0.51, 1.31, 1.09), (0.43, 1.20, 1.11)), ((0.05, 1.29, 1.36), (-0.07, 1.33, 1.37), (0.0, 1.22, 1.33))):
            B.tri(p, q, r, (0.22, 1.0, 1.27), CON)
            B.tri(p, q, (r[0], r[1] + 0.05, r[2] + 0.04), (0.22, 1.0, 1.27), CON)
        patch(B, (0.455, 1.16, 1.30), (0.86, 0.1, -0.5), 0.03, 0.03, (INK, 'matte'))
        patch(B, (0.185, 1.17, 1.46), (-0.86, 0.1, 0.5), 0.03, 0.03, (INK, 'matte'))
        patch(B, (0.413, 1.03, 1.414), (0.46, -0.46, 0.76), 0.02, 0.02, (INK, 'matte'))
        patch(B, (0.327, 1.03, 1.466), (0.46, -0.46, 0.76), 0.02, 0.02, (INK, 'matte'))
        B.quad((-0.16, 1.335, -0.75), (0.16, 1.335, -0.75), (0.22, 1.35, -0.05), (-0.10, 1.35, 0.05), (0, 0, -0.3), (SEAGREEN, 'paint'))
        B.quad((-0.10, 1.37, 0.07), (0.22, 1.37, -0.03), (0.12, 1.395, 0.38), (-0.14, 1.395, 0.34), (0, 0, 0.2), SALT)
        patch(B, (0.26, 1.33, 1.33), (0.3, 0.9, 0.3), 0.05, 0.06, AC)
        for s in (-1, 1):
            B.tri((s*0.41, 1.12, 0.60), (s*0.385, 0.88, 0.70), (s*0.35, 1.12, 0.82), (0, 1.0, 0.7), (TEAL, 'paint'))   # ahead of the waves
    B.send(a)
    return B.count


# ----------------------------------------------------------------------------
# endpost · nautical waypost for The Lizard and Dunnet Head · granite footing 1.1 square sunk 0.45
# Writing spaces (centre, width x height, facing):
#   nameplate        (0, 2.20, 0.16)            1.36 x 0.36   +Z
#   distance plate   (0, 1.73, 0.15)            0.70 x 0.16   +Z
#   finger A (40 deg from +X towards +Z)  centre (0.414, 2.72, 0.347) +/- 0.016 along its normal (-0.643, 0, 0.766), 0.72 x 0.12, both faces
#   finger B (205 deg)                    centre (-0.489, 2.98, -0.228) +/- 0.016 along its normal (0.423, 0, -0.906), 0.72 x 0.12, both faces
# ----------------------------------------------------------------------------
ENAMEL = (CREAM, 'paint')
FINGERS = ((2.72, 40.0), (2.98, 205.0))


def prismz(a, outline, z0, z1, col, mat='matte'):
    """Convex (x, y) outline, anticlockwise seen from +Z, extruded from z0 to z1. 4n-4 triangles."""
    n = len(outline)
    verts = [(x, y, z1) for x, y in outline] + [(x, y, z0) for x, y in outline]
    faces = [(0, i, i + 1) for i in range(1, n - 1)] + [(n, n + i + 1, n + i) for i in range(1, n - 1)]
    faces += [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    a.mesh(verts, faces, col, mat)


def plate_outline(hw, y0, y1, c):
    return [(-hw + c, y0), (hw - c, y0), (hw, y0 + c), (hw, y1 - c), (hw - c, y1), (-hw + c, y1), (-hw, y1 - c), (-hw, y0 + c)]


def finger(a, y0, deg, lod):
    """Pointed enamel direction finger. Local u runs along the heading, w is the plate's thickness."""
    t = deg * pi / 180
    dx, dz = cos(t), sin(t)
    nx, nz = -dz, dx
    def P(u, v, w):
        return (u*dx + w*nx, y0 + v, u*dz + w*nz)
    out = [(0.10, -0.09), (0.95, -0.09), (1.10, 0.0), (0.95, 0.09), (0.10, 0.09)]
    verts = [P(u, v, 0.015) for u, v in out] + [P(u, v, -0.015) for u, v in out]
    faces = [(0, 1, 2), (0, 2, 3), (0, 3, 4), (5, 7, 6), (5, 8, 7), (5, 9, 8)] + [(i, 5 + i, 5 + (i + 1) % 5, (i + 1) % 5) for i in range(5)]
    a.mesh(verts, faces, *ENAMEL)
    if lod == 0:
        for w in (0.031, -0.031):                                                             # sea-green tips on both faces
            a.face([P(0.95, -0.09, w), P(1.10, 0.0, w), P(0.95, 0.09, w)], SEAGREEN, 'paint')
            a.face([P(0.10, -0.09, w), P(0.15, -0.09, w), P(0.15, 0.09, w), P(0.10, 0.09, w)], SEAGREEN, 'paint')
        lathe(a, [(y0 - 0.11, circ(0, 0, 0.115, 8)), (y0 + 0.11, circ(0, 0, 0.115, 8))], [(IRON, 'metal')])


def endpost(a, lod):
    if lod == 1:
        lathe(a, [(-0.45, sq4(0, 0, 0.55, 0.55)), (0.22, sq4(0, 0, 0.55, 0.55)), (0.22, sq4(0, 0, 0.32, 0.32)), (0.55, sq4(0, 0, 0.32, 0.32))],
              [ST, DRESS, ST], top=DRESS)
        lathe(a, [(0.55, circ(0, 0, 0.10, 5)), (3.03, circ(0, 0, 0.08, 5))], [ENAMEL])
        prismz(a, [(-0.85, 1.92), (0.85, 1.92), (0.85, 2.48), (-0.85, 2.48)], 0.10, 0.16, SEAGREEN, 'paint')
        prismz(a, [(-0.42, 1.62), (0.42, 1.62), (0.42, 1.84), (-0.42, 1.84)], 0.10, 0.15, *ENAMEL)
        for y0, deg in FINGERS:
            finger(a, y0, deg, lod)
        a.beam((0, 3.03, 0), (0, 3.48, 0), 0.04, IRON, 'metal')
        a.face([(-0.30, 3.16, -0.14), (0.34, 3.16, 0.16), (0.34, 3.28, 0.16), (-0.30, 3.28, -0.14)], IRON, 'metal')
        return
    # stepped granite footing with cut corners, lighter weathered ledges
    lathe(a, [(-0.45, sq8(0, 0, 0.55, 0.55, 0.08)), (0.22, sq8(0, 0, 0.55, 0.55, 0.08)), (0.22, sq8(0, 0, 0.42, 0.42, 0.06)),
              (0.42, sq8(0, 0, 0.42, 0.42, 0.06)), (0.42, sq8(0, 0, 0.30, 0.30, 0.05)), (0.55, sq8(0, 0, 0.30, 0.30, 0.05))],
          [ST, DRESS, ST, DRESS, ST], top=DRESS)
    block(a, -0.16, 0.16, 0.06, 0.17, 0.55, 0.575, BRASS, 'metal', skip='b')                  # small brass plate on the footing
    # post: black foot, white shaft tapering to a brass collar
    C = lambda r: circ(0, 0, r, 8)
    lathe(a, [(0.55, C(0.11)), (0.80, C(0.11)), (0.80, C(0.095)), (2.95, C(0.075)), (2.95, C(0.10)), (3.03, C(0.10))],
          [(IRON, 'paint'), (IRON, 'paint'), ENAMEL, (BRASS, 'metal'), (BRASS, 'metal')], top=(BRASS, 'metal'))
    # rope coiled round the foot of the post
    lathe(a, [(0.55, C(0.24)), (0.60, C(0.28)), (0.655, C(0.24)), (0.71, C(0.27)), (0.765, C(0.22)), (0.775, C(0.13))],
          [(0xB98562, 'matte')] * 5)
    # big sea-green nameplate with a cream border and brass rivets, small distance plate under it
    prismz(a, plate_outline(0.85, 1.92, 2.48, 0.08), 0.10, 0.16, SEAGREEN, 'paint')
    o1, o2 = plate_outline(0.80, 1.97, 2.43, 0.07), plate_outline(0.765, 2.005, 2.395, 0.06)
    for i in range(8):
        j = (i + 1) % 8
        a.face([(o1[i][0], o1[i][1], 0.176), (o1[j][0], o1[j][1], 0.176), (o2[j][0], o2[j][1], 0.176), (o2[i][0], o2[i][1], 0.176)], *ENAMEL)
    for sx in (-1, 1):
        for y in (1.955, 2.445):
            a.box((sx * 0.70, y, 0.165), (0.03, 0.03, 0.03), BRASS, 'metal')
    prismz(a, plate_outline(0.42, 1.62, 1.84, 0.05), 0.10, 0.15, *ENAMEL)
    block(a, -0.05, 0.05, 1.66, 2.42, 0.06, 0.10, IRON, 'metal', skip='fb')                   # bracket behind both plates
    for y0, deg in FINGERS:
        finger(a, y0, deg, lod)
    # wind vane at 3.2 m: spindle, cardinal arms with diamond ends, arrow with a fin, compass star finial
    a.tube((0, 3.03, 0), (0, 3.50, 0), 0.02, IRON, 'metal', sides=6)
    a.beam((-0.26, 3.12, 0), (0.26, 3.12, 0), 0.018, IRON, 'metal')
    a.beam((0, 3.12, -0.26), (0, 3.12, 0.26), 0.018, IRON, 'metal')
    for x, z in ((0.30, 0), (-0.30, 0), (0, 0.30), (0, -0.30)):
        ux, uz = (0.0, 1.0) if z == 0 else (1.0, 0.0)
        a.face([(x - ux*0.04, 3.12, z - uz*0.04), (x, 3.07, z), (x + ux*0.04, 3.12, z + uz*0.04), (x, 3.17, z)],
               BRASS if (x, z) == (0, 0.30) else IRON, 'metal')
    vx, vz = cos(0.45), sin(0.45)
    a.beam((-0.34*vx, 3.24, -0.34*vz), (0.36*vx, 3.24, 0.36*vz), 0.02, IRON, 'metal')
    a.face([(0.36*vx, 3.19, 0.36*vz), (0.50*vx, 3.24, 0.50*vz), (0.36*vx, 3.29, 0.36*vz)], BRASS, 'metal')
    a.face([(-0.34*vx, 3.24, -0.34*vz), (-0.50*vx, 3.16, -0.50*vz), (-0.50*vx, 3.34, -0.50*vz), (-0.38*vx, 3.30, -0.38*vz)], SEAGREEN, 'paint')
    star = [((0.17 if k % 2 == 0 else 0.06) * cos(tau*k/16), (0.17 if k % 2 == 0 else 0.06) * sin(tau*k/16)) for k in range(16)]
    for k in range(16):
        x0, z0 = star[k]
        x1, z1 = star[(k + 1) % 16]
        a.face([(0, 3.44, 0), (x0, 3.44, z0), (x1, 3.44, z1)], BRASS, 'metal')
    a.tube((0, 3.46, 0), (0, 3.54, 0), 0.04, BRASS, 'metal', sides=6)
    # red and white lifebuoy hung on the front of the post
    B = Builder()
    R, cy, cz, tr = 0.25, 1.22, 0.15, 0.05
    secs = []
    for i in range(8):
        p = tau * i / 8
        c, s = cos(p), sin(p)
        secs.append([((R + tr)*c, cy + (R + tr)*s, cz), (R*c, cy + R*s, cz + tr), ((R - tr)*c, cy + (R - tr)*s, cz), (R*c, cy + R*s, cz - tr)])
    for i in range(8):
        j = (i + 1) % 8
        mid = (R * cos(tau*(i + 0.5)/8), cy + R * sin(tau*(i + 0.5)/8), cz)
        for k in range(4):
            l = (k + 1) % 4
            B.quad(secs[i][k], secs[i][l], secs[j][l], secs[j][k], mid, (RED, 'paint') if (i // 2) % 2 == 0 else (CREAM, 'paint'))
    B.send(a)
    block(a, -0.03, 0.03, 1.44, 1.50, 0.07, 0.17, IRON, 'metal', skip='b')                    # buoy hook


# ----------------------------------------------------------------------------
# belfry · Gothic college bell tower · 11 m square, 35 m tall, plinth sunk 2.5
# Stepped plinth, clasping corner buttresses that step in twice and end in pinnacles, a deep arched
# door (front) and lancets, clock faces front and back with rose windows on the sides, an open
# louvred bell stage, pierced parapet, narrower octagonal slate cap and finial.
# ----------------------------------------------------------------------------
PANES = (0x8E2A2E, 0x23508C, 0xD49A2A, 0x2F7F5A)
OAK = (OAKWOOD, 'matte')


def merlon(a, M, u0, u1, y0, y1, t, col=ST):
    """Solid upstand on a wall frame, t thick, all faces but the underside: 10 triangles."""
    fbox(a, M, u0, u1, y0, y1, -t, 0, col[0], col[1], skip='u')
    a.face([M(u1, y0, -t), M(u0, y0, -t), M(u0, y1, -t), M(u1, y1, -t)], *col)


def belfry(a, lod):
    stone = lambda y: ST
    S4 = lambda h: sq4(0, 0, h, h)
    cap_n = (8, 6, 6)[lod]
    CC = lambda r: circ(0, 0, r, cap_n)
    if lod == 2:
        lathe(a, [(-2.5, S4(5.4)), (10.0, S4(5.2)), (18.0, S4(5.0)), (26.5, S4(4.9))], [ST, ST, ST])
        lathe(a, [(26.5, CC(3.6)), (29.6, CC(2.3)), (33.4, CC(0.2))], [SL, SL])
        for sx in (-1, 1):
            for sz in (-1, 1):
                lathe(a, [(26.5, sq4(sx*4.5, sz*4.5, 0.6, 0.6)), (31.2, sq4(sx*4.5, sz*4.5, 0.05, 0.05))], [DRESS])
        for k in 'fb':
            M = side(k, 5.1)
            a.tube(M(0, 14.0, -0.3), M(0, 14.0, 0.1), 1.7, CREAM, 'paint', sides=6)
        for k in 'fblr':
            fq(a, side(k, 4.95), -2.4, 2.4, 19.2, 24.0, 0.05, *SHADE)
        return
    # plinth with two weathered ledges
    P8 = (lambda h, c: sq8(0, 0, h, h, c)) if lod == 0 else (lambda h, c: sq4(0, 0, h, h))
    lathe(a, [(-2.5, P8(5.5, 0.5)), (0.5, P8(5.5, 0.5)), (0.5, P8(5.2, 0.45)), (0.9, P8(5.2, 0.45)), (0.9, P8(4.55, 0.3))],
          [ST, DRESS, ST, DRESS])
    # corner buttresses stepping in at 10 m and 18 m, each carrying a pinnacle
    for sx in (-1, 1):
        for sz in (-1, 1):
            B4 = lambda h: sq4(sx*4.6, sz*4.6, h, h)
            if lod == 0:
                lathe(a, [(0.9, B4(0.80)), (10.0, B4(0.80)), (10.4, B4(0.68)), (17.8, B4(0.68)), (18.2, B4(0.56)), (26.0, B4(0.56))],
                      [ST, DRESS, ST, DRESS, ST])
                lathe(a, [(26.0, B4(0.56)), (26.25, B4(0.64)), (28.6, B4(0.64)), (28.75, B4(0.72)), (28.9, B4(0.50)), (31.4, B4(0.04))],
                      [DRESS, WL, DRESS, DRESS, WL], top=WL)
            else:
                lathe(a, [(0.9, B4(0.80)), (18.0, B4(0.66)), (26.0, B4(0.56))], [ST, ST])
                lathe(a, [(26.0, B4(0.62)), (28.8, B4(0.62)), (31.4, B4(0.04))], [WL, WL])
    # stage one: deep arched oak door on the front, lancets on the other three sides
    DOOR = (-1.3, 1.3, 0.9, 5.5)
    for k in 'fblr':
        M = side(k, 4.6)
        if k == 'f':
            fgrid(a, M, -3.8, 3.8, [0.9, 10.0], [DOOR] if lod == 0 else [], stone)
            arch(a, M, 0, 0.9, 2.6, 3.2, 1.4, lod, ST, 1.0, DRESS, OAK)
        else:
            W = (-0.7, 0.7, 3.0, 7.0)
            fgrid(a, M, -3.8, 3.8, [0.9, 10.0], [W] if lod == 0 else [], stone)
            arch(a, M, 0, 3.0, 1.4, 3.0, 1.0, lod, ST, 0.45, DRESS, (PANES['blr'.index(k)], 'window'))
            if lod == 0:
                fbox(a, M, -0.06, 0.06, 3.0, 6.0, -0.45, -0.30, *DRESS, skip='tu')
                fbox(a, M, -0.85, 0.85, 2.8, 3.0, 0, 0.16, *DRESS)
                hood(a, M, 0, 6.0, 7.0, 1.4)
    # stage two: clock faces front and back, rose windows left and right
    for k in 'fblr':
        M = side(k, 4.5)
        fq(a, M, -3.9, 3.9, 10.0, 18.0, 0, *ST)
        n = 12 if lod == 0 else 8
        if k in 'fb':
            a.tube(M(0, 14.0, -0.05), M(0, 14.0, 0.10), 1.75, DRESS[0], DRESS[1], sides=n)
            if lod == 0:
                a.tube(M(0, 14.0, 0.10), M(0, 14.0, 0.13), 1.50, CREAM, 'paint', sides=n)
                for t in range(4):
                    c, s = cos(tau*t/4), sin(tau*t/4)
                    fp(a, M, [(1.22*c - 0.07*s, 14 + 1.22*s + 0.07*c), (1.42*c - 0.07*s, 14 + 1.42*s + 0.07*c),
                              (1.42*c + 0.07*s, 14 + 1.42*s - 0.07*c), (1.22*c + 0.07*s, 14 + 1.22*s - 0.07*c)], 0.146, IRON)
                # working hands: one beam per part, pivot on the hub, both at twelve o'clock (straight up +Y)
                tag = 'F' if k == 'f' else 'B'
                a.part('hour' + tag, M(0, 14.0, 0.17))
                a.beam(M(0, 14.0, 0.17), M(0, 14.85, 0.17), 0.10, IRON, 'metal', depth=0.03)
                a.part('minute' + tag, M(0, 14.0, 0.205))
                a.beam(M(0, 14.0, 0.205), M(0, 15.20, 0.205), 0.07, IRON, 'metal', depth=0.03)
                a.part('body', (0, 0, 0))
                a.tube(M(0, 14.0, 0.225), M(0, 14.0, 0.255), 0.09, BRASS, 'metal', sides=8)   # brass boss, static
        else:
            a.tube(M(0, 14.0, -0.05), M(0, 14.0, 0.10), 1.65, DRESS[0], DRESS[1], sides=n)
            if lod == 0:
                a.tube(M(0, 14.0, 0.10), M(0, 14.0, 0.125), 1.35, PANES[1 if k == 'l' else 0], 'window', sides=n)
                for t in range(3):
                    c, s = cos(pi*t/3), sin(pi*t/3)
                    a.beam(M(-1.35*c, 14 - 1.35*s, 0.16), M(1.35*c, 14 + 1.35*s, 0.16), 0.12, DRESS[0], DRESS[1], depth=0.04)
    # stage three: open bell stage, two louvred pointed openings a side
    for k in 'fblr':
        M = side(k, 4.4)
        ops = [(-2.3, -0.7, 19.2, 24.2), (0.7, 2.3, 19.2, 24.2)]
        fgrid(a, M, -3.9, 3.9, [18.0, 26.0], ops if lod == 0 else [], stone)
        for uc in (-1.5, 1.5):
            arch(a, M, uc, 19.2, 1.6, 3.6, 1.4, lod, ST, 0.55, DRESS, SHADE)
            if lod == 0:
                for i in range(5):
                    y = 19.35 + 0.68 * i
                    a.face([M(uc - 0.8, y, -0.42), M(uc + 0.8, y, -0.42), M(uc + 0.8, y + 0.42, -0.12), M(uc - 0.8, y + 0.42, -0.12)], *OAK)
                hood(a, M, uc, 22.8, 24.2, 1.6)
    # string courses, cornice, deck, pierced parapet between the pinnacles
    for y, h in ((9.85, 4.72), (17.85, 4.62)):
        lathe(a, [(y, S4(h)), (y + 0.3, S4(h))], [DRESS])
    lathe(a, [(25.9, S4(4.5)), (26.2, S4(4.8)), (26.5, S4(4.8))], [DRESS, DRESS], top=SHADE)
    for k in 'fblr':
        M = side(k, 4.8)
        if lod == 0:
            for u in (-3.2, -1.6, 0.0, 1.6, 3.2):
                merlon(a, M, u - 0.18, u + 0.18, 26.5, 27.7, 0.3, DRESS)
            fbox(a, M, -3.95, 3.95, 27.7, 27.95, -0.3, 0, *DRESS, skip='lr')
            a.face([M(3.95, 27.7, -0.3), M(-3.95, 27.7, -0.3), M(-3.95, 27.95, -0.3), M(3.95, 27.95, -0.3)], *DRESS)
            edges = (-3.95, -3.38, -3.02, -1.78, -1.42, -0.18, 0.18, 1.42, 1.78, 3.02, 3.38, 3.95)
            for i in range(0, 12, 2):                                                         # pointed heads in the gaps
                ua, ub = edges[i], edges[i + 1]
                fp(a, M, [(ua, 27.7), (ua, 27.25), ((ua + ub) / 2, 27.7)], -0.15, *DRESS)
                fp(a, M, [(ub, 27.7), ((ua + ub) / 2, 27.7), (ub, 27.25)], -0.15, *DRESS)
        else:
            fbox(a, M, -3.95, 3.95, 26.5, 27.95, -0.3, 0, *DRESS, skip='lru')
    # narrower slate cap with a bell-cast, finial and cross
    lathe(a, [(26.5, CC(3.4)), (27.8, CC(3.4)), (27.8, CC(3.7)), (29.6, CC(2.3)), (33.2, CC(0.22))], [WL, SHADE, SL, SL], top=SL)
    a.beam((0, 33.1, 0), (0, 35.0, 0), 0.08, BRASS, 'metal')
    if lod == 1:
        return
    a.tube((0, 33.5, 0), (0, 33.8, 0), 0.22, BRASS, 'metal', sides=6)
    a.beam((-0.35, 34.5, 0), (0.35, 34.5, 0), 0.08, BRASS, 'metal')
    # door: strap hinges and meeting line, three steps; sparse lighter key stones on the lower stage
    M = side('f', 4.6)
    fq(a, M, -0.02, 0.02, 0.9, 4.1, -0.98, INK)
    for y in (1.6, 3.2):
        fq(a, M, -1.2, -0.25, y, y + 0.08, -0.98, IRON)
        fq(a, M, 0.25, 1.2, y, y + 0.08, -0.98, IRON)
    hood(a, M, 0, 4.1, 5.5, 2.6)
    fbox(a, M, -1.9, 1.9, -0.2, 0.6, 0.6, 0.9, *DRESS, skip='u')                              # two steps below the plinth ledge
    fbox(a, M, -2.15, 2.15, -0.2, 0.3, 0.9, 1.2, *DRESS, skip='u')
    for k in 'fblr':
        M = side(k, 4.6)
        for u, y, w in ((-2.9, 2.2, 0.8), (2.5, 6.4, 0.7), (-2.4, 8.3, 0.9)):
            fq(a, M, u, u + w, y, y + 0.42, 0.03, *WL)


# ----------------------------------------------------------------------------
# stronghold · north-country castle · 36 wide, 28 deep, 18 to the tallest battlement, plinth sunk 2.5
# Four round corner towers of different heights (one under a slate cone), curtain walls with wall
# walks, a twin-towered gatehouse with a deep arched gate and shut portcullis, and a keep on the back wall.
# ----------------------------------------------------------------------------
def round_tower(a, cx, cz, r, H, lod, out, loops, cone=False, n=None):
    """Round tower whose merlons top out at H. out is the direction away from the castle, for the arrow loops."""
    n = n or (12, 8, 6)[lod]
    C = lambda rr: circ(cx, cz, rr, n)
    yc, yp = H - 2.2, H - 0.9
    if lod == 2:
        lathe(a, [(-2.5, C(r + 0.3)), (yc, C(r)), (yp, C(r + 0.35))], [ST, ST], top=None if cone else SHADE)
    else:
        plan = C(r)
        picks = []
        if lod == 0:
            facing = [i for i in range(n) if (plan[i][0] + plan[(i + 1) % n][0] - 2*cx) * out[0]
                      + (plan[i][1] + plan[(i + 1) % n][1] - 2*cz) * out[1] > 0.5 * r]
            picks = facing[::2][:loops]
        levels = [(-2.5, C(r + 0.4)), (1.0, C(r)), (yc, C(r)), (yc + 0.6, C(r + 0.35)), (yp, C(r + 0.35))]
        cols = [ST, ST, DRESS, ST]
        if lod == 0 and not cone:
            levels.append((yp, C(r - 0.10)))
            cols.append(DRESS)
        lathe(a, levels, cols, top=None if cone else SHADE, omit={(1, i) for i in picks})
        for k, i in enumerate(picks):                                                         # inset arrow loops
            M, hw = facet(plan[i], plan[(i + 1) % n])
            o = (-0.13, 0.13, 3.2 + 2.3 * k, 5.1 + 2.3 * k)
            fgrid(a, M, -hw, hw, [1.0, yc], [o], lambda y: ST)
            recess(a, M, o, 0.45, DRESS, SHADE)
        if lod == 0:
            for i in range(n):                                                                # corbels, a few pale stones
                M, hw = facet(plan[i], plan[(i + 1) % n])
                fbox(a, M, -0.22, 0.22, yc - 0.45, yc + 0.05, 0, 0.30, *DRESS, skip='t')
                if i % 4 == 1 and i not in picks:
                    fq(a, M, -0.5, 0.3, 2.0 + 1.7 * (i % 3), 2.45 + 1.7 * (i % 3), 0.03, *WL)
        if not cone:
            top = C(r + 0.35)
            step = 2 if lod == 0 else 3
            for i in range(0, n, step):
                M, hw = facet(top[i], top[(i + 1) % n])
                merlon(a, M, -hw * 0.62, hw * 0.62, yp, H, 0.45)
    if cone:
        lathe(a, [(yp, C(r + 0.35)), (yp, C(r + 0.6)), (yp + 3.6, C(0.12))], [SHADE, SL], top=SL)


def curtain(a, M, u0, u1, lod, loops, merlons, wh=9.4, thick=2.2):
    """Curtain wall on a frame: outer face with inset loops, wall walk, inner face, parapet and merlons."""
    if lod == 0:
        ops = [(u - 0.13, u + 0.13, 4.2, 6.1) for u in loops]
        fgrid(a, M, u0, u1, [-2.5, wh + 0.9], ops, lambda y: ST)
        for o in ops:
            recess(a, M, o, 0.5, DRESS, SHADE)
    else:
        fq(a, M, u0, u1, -2.5, wh + 0.9, 0, *ST)
    a.face([M(u0, wh, -thick), M(u1, wh, -thick), M(u1, wh, -0.45), M(u0, wh, -0.45)], *WL)   # wall walk
    if lod == 2:
        return
    a.face([M(u1, 0, -thick), M(u0, 0, -thick), M(u0, wh, -thick), M(u1, wh, -thick)], *ST)
    if lod == 0:
        a.face([M(u1, wh, -0.45), M(u0, wh, -0.45), M(u0, wh + 0.9, -0.45), M(u1, wh + 0.9, -0.45)], *ST)
        a.face([M(u0, wh + 0.9, -0.45), M(u0, wh + 0.9, 0), M(u1, wh + 0.9, 0), M(u1, wh + 0.9, -0.45)], *DRESS)
    for u in (merlons if lod == 0 else merlons[::2]):
        merlon(a, M, u - 0.65, u + 0.65, wh + 0.9, wh + 1.7, 0.45)


def stronghold(a, lod):
    # corner towers: irregular heights, the back right one roofed
    round_tower(a, -14.2, 10.2, 3.8, 14.5, lod, (-0.7, 0.7), 3)
    round_tower(a, 14.2, 10.2, 3.8, 12.5, lod, (0.7, 0.7), 3)
    round_tower(a, -14.2, -10.2, 3.8, 18.0, lod, (-0.7, -0.7), 3)
    round_tower(a, 14.2, -10.2, 3.8, 13.5, lod, (0.7, -0.7), 3, cone=True)
    # curtain walls
    F, Bk, Rt, Lt = gf(0, 13.4, 1, 0), gf(0, -13.4, -1, 0), gf(17.4, 0, 0, -1), gf(-17.4, 0, 0, 1)
    curtain(a, F, -10.8, -7.2, lod, [-9.0], [-9.9, -8.1])
    curtain(a, F, 7.2, 10.8, lod, [9.0], [8.1, 9.9])
    curtain(a, Rt, -6.8, 6.8, lod, [-2.6, 2.6], [-5.6, -2.8, 0.0, 2.8, 5.6])
    curtain(a, Lt, -6.8, 6.8, lod, [-2.6, 2.6], [-5.6, -2.8, 0.0, 2.8, 5.6])
    curtain(a, Bk, -10.8, 10.8, lod, [-8.6, 8.6], [-9.6, -7.2, 7.2, 9.6])
    # keep on the back wall with a slate pyramid behind its battlements
    kx, kz, khx, khz = 0.0, -9.6, 5.5, 4.0                      # back face 0.2 proud of the curtain wall
    K8 = (lambda dx, dz, c=0.6: sq8(kx, kz, khx + dx, khz + dz, c)) if lod < 2 else (lambda dx, dz, c=0.6: sq4(kx, kz, khx + dx, khz + dz))
    front = {(0, 2)} if lod == 0 else set()
    if lod == 2:
        lathe(a, [(0.0, K8(0, 0)), (15.3, K8(0, 0))], [ST], top=SHADE)
    else:
        levels = [(0.0, K8(0, 0)), (14.0, K8(0, 0)), (14.5, K8(0.3, 0.3)), (15.3, K8(0.3, 0.3))]
        lathe(a, levels + ([(15.3, K8(-0.15, -0.15))] if lod == 0 else []), [ST, DRESS, ST] + ([DRESS] if lod == 0 else []),
              top=SHADE, omit=front)
    lathe(a, [(15.3, sq4(kx, kz, 4.2, 2.8)), (17.6, sq4(kx, kz, 0.5, 0.3))], [SL], top=SL)
    # gatehouse: block between two towers
    G = gf(0, 12.6, 1, 0)
    if lod == 2:
        block(a, -7.4, 7.4, -2.5, 12.0, 8.4, 13.9, *ST, skip='u')
        fq(a, G, -1.5, 1.5, 0, 4.6, 1.34, *SHADE)
        fq(a, G, -0.55, 0.55, 7.55, 8.65, 1.36, *AC)
        return
    for sx in (-1, 1):
        round_tower(a, sx * 4.6, 11.1, 2.9, 13.0, lod, (sx * 0.5, 0.87), 2, n=8 if lod == 0 else 6)
    GATE = (-1.5, 1.5, 0.0, 5.0)
    fgrid(a, G, -2.15, 2.15, [-2.5, 11.0], [GATE] if lod == 0 else [], lambda y: ST)
    arch(a, G, 0, 0.0, 3.0, 3.4, 1.6, lod, ST, 1.6, DRESS, OAK)
    a.face([G(-2.15, 11.0, -3.0), G(2.15, 11.0, -3.0), G(2.15, 11.0, 0), G(-2.15, 11.0, 0)], *SHADE)
    fbox(a, G, -1.7, 1.7, 7.4, 8.8, 0, 0.7, *ST)                                              # machicolation box
    fq(a, G, -0.55, 0.55, 7.55, 8.65, 0.72, *AC)                                              # banner
    for u in ((-1.1, 1.1) if lod == 0 else (0.0,)):
        merlon(a, G, u - 0.45, u + 0.45, 11.0, 11.8, 0.45)
    for k, hw, us in (('f', khx - 0.3, (-3.2, 0.0, 3.2)), ('b', khx - 0.3, (-3.2, 0.0, 3.2)), ('r', khz - 0.3, (-1.7, 1.7)), ('l', khz - 0.3, (-1.7, 1.7))):
        M = side(k, (khz if k in 'fb' else khx) + 0.3, kx, kz)
        for u in (us if lod == 0 else us[::2]):
            merlon(a, M, u - 0.6, u + 0.6, 15.3, 16.1, 0.45)
    if lod == 1:
        return

    # keep front: two pointed lights high above the wall walk
    plan = sq8(kx, kz, khx, khz, 0.6)
    M, hw = facet(plan[2], plan[3])
    fgrid(a, M, -hw, hw, [0.0, 14.0], [(-2.6, -1.6, 10.2, 12.6), (1.6, 2.6, 10.2, 12.6)], lambda y: ST)
    for uc in (-2.1, 2.1):
        arch(a, M, uc, 10.2, 1.0, 1.7, 0.7, 0, ST, 0.4, DRESS, (GLASS, 'window'))
    for u, y in ((-4.0, 6.0), (0.2, 8.4), (3.3, 5.2), (-0.8, 12.6)):
        fq(a, M, u, u + 0.8, y, y + 0.45, 0.03, *WL)
    # gate: shut portcullis in front of the oak, hood mould, corbels under the box, loop, banner device
    for u in (-1.2, -0.6, 0.0, 0.6, 1.2):
        fq(a, G, u - 0.05, u + 0.05, 0.0, 3.4 + 1.6 * (1 - abs(u) / 1.5) - 0.1, -0.50, IRON, 'metal')
    for y in (0.8, 1.6, 2.4, 3.2):
        fq(a, G, -1.5, 1.5, y - 0.05, y + 0.05, -0.53, IRON, 'metal')
    hood(a, G, 0, 3.4, 5.0, 3.0)
    for u in (-1.3, 0.0, 1.3):
        fbox(a, G, u - 0.2, u + 0.2, 6.9, 7.4, 0, 0.6, *DRESS, skip='t')
    fp(a, G, [(-0.55, 7.55), (0.55, 7.55), (0, 8.2)], 0.74, 'trim', 'paint')
    fp(a, G, [(0, 8.28), (0.14, 8.42), (0, 8.56), (-0.14, 8.42)], 0.74, *SHADE)
    fq(a, G, -0.1, 0.1, 9.3, 10.4, 0.03, *SHADE)
    # pale key stones on the walls, a pennant on the front left tower
    for M, us in ((Rt, (-5.0, 1.2, 4.4)), (Lt, (-4.6, -0.6, 3.8)), (Bk, (-5.5, -1.0, 4.2))):
        for i, u in enumerate(us):
            fq(a, M, u, u + 0.9, 2.2 + 2.4 * i, 2.65 + 2.4 * i, 0.03, *WL)
    a.beam((-14.2, 13.6, 10.2), (-14.2, 17.4, 10.2), 0.07, IRON, 'metal')
    a.face([(-14.2, 16.4, 10.2), (-12.9, 16.6, 10.5), (-12.9, 17.3, 10.5), (-14.2, 17.3, 10.2)], *AC)
    a.face([(-14.2, 16.75, 10.22), (-13.5, 16.95, 10.38), (-14.2, 17.0, 10.22)], 'trim', 'paint')


MODELS = [('megalith', megalith, (0, 1)), ('lintel', lintel, (0, 1)), ('grazer', grazer, (0, 1)), ('endpost', endpost, (0, 1)),
          ('belfry', belfry, (0, 1, 2)), ('stronghold', stronghold, (0, 1, 2))]


def create(a):
    for name, fn, lods in MODELS:
        for lod in lods:
            a.asset(name, lod)
            fn(a, lod)
