"""Hard Shoulder FM · group 77 · penny bank. A Cornish savings bank that has been a penny arcade since 1978.

Game axes, metres: +Y up, +Z out of the front. Seen from the lane +X is on the LEFT and lettering runs from +X to -X.
One asset 'pennybank', levels 0 1 2, one part 'body', pivot zero on the ground floor in the middle. Walls at x +-3.5 and
z +-3.0 go down to y -1.10. Ridge y 7.95 along X.

HARDPOINTS
  WIN          back of the alcove x +-1.250, y 2.645 to 3.285, centre (0, 2.965, 3.010), faces +Z. Its frame stands to z 3.310.
  PENNY BANK   flat stone panel x +-1.750, y 3.550 to 3.950, centre of its face (0, 3.750, 3.060), faces +Z.
  shutter      steel channels x +-1.013 to 1.030, z 3.000 to 3.055, y -0.012 to 2.500. It comes out of the slot at y 2.500,
               z 3.010 to 3.120, under the sign.
  switch       room on the timber beside the door: x +-1.045 to 1.225, y 0.900 to 1.480, face z 3.060. No gilding there.
  lit windows  lodger's glass faces: front (0, 4.980, 3.026), 0.96 x 0.48. Back (-1.55, 4.865, -3.026), 0.90 x 0.47.
  chimney pots tops (-3.135, 9.10, -0.30) (-3.135, 9.02, 0.02) (-3.135, 9.18, 0.32) for smoke.
CLEAR, right through the walls
  front door   x +-1.010, y -0.012 to 2.480        shop windows  |x| 1.340 to 3.020, y 0.800 to 2.360
  side door    x +3.5, z -0.070 to 1.450, y -0.012 to 2.290        back door  z -3.0, x 1.490 to 3.010, y -0.012 to 2.290
  room         |x| < 3.260, |z| < 2.760 from my subfloor at y -0.050 to my joists at y 3.115
"""
from math import cos, sin, sqrt, pi, tau

GRANITE, GRANITE2, GRANITE3 = (0x928C80, 'stone'), (0x837E74, 'stone'), (0xA39B8B, 'stone')   # ashlar, three beds of it
MORTAR, DAMP, DRESSED, WORN = (0xD9CDB0, 'stone'), (0x4C4E48, 'stone'), (0xB9AE98, 'stone'), (0xCFC4AC, 'stone')
SLATE, SLATE2, SLATE3, LEAD, LEAD2 = (0x39434D, 'roof'), (0x2F3841, 'roof'), (0x46525B, 'roof'), (0x7C868B, 'metal'), (0x4A545A, 'roof')
CLAY, BUFF, MOSS = (0xA85A3C, 'matte'), (0xC9A878, 'matte'), (0x657344, 'matte')
LEADED, NETTED, WORNGILT = (0x33464B, 'paint'), (0xB9BCB2, 'window'), (0xDDB86A, 'metal')
SEA, SEA2, MULB, MULB2 = (0x17494D, 'paint'), (0x23636A, 'paint'), (0x5E2640, 'paint'), (0x7B3553, 'paint')
CREAM, GILT, IRON, STEEL = (0xE8DBBC, 'paint'), (0xBE9141, 'metal'), (0x2A3236, 'metal'), (0x87908F, 'metal')
ORANGE, YELLOW, PLASTER, DARK = (0xE2662C, 'paint'), (0xF2B53A, 'paint'), (0xC9BFA8, 'matte'), (0x151B20, 'matte')
GLASS, WARM, NET, BOARD = (0x2C4148, 'window'), (0xD9A95C, 'window'), (0xD8D3C4, 'matte'), (0x5A4736, 'matte')

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)
X, Z, INX, INZ, BASE, TOP = 3.5, 3.0, 3.26, 2.76, -1.10, 5.50
PITCH, RIDGE = 0.8067, 7.95


# ----------------------------------------------------------------------------
# tools. Everything returns [(polygon, finish)]; send() hands a list to Blender
# ----------------------------------------------------------------------------
def add(p, q, k=1.0):
    return (p[0] + k*q[0], p[1] + k*q[1], p[2] + k*q[2])


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    d = sqrt(dot(p, p)) or 1.0
    return (p[0]/d, p[1]/d, p[2]/d)


def middle(pts):
    return tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))


def panel(pts, toward, key):
    """One face turned to look along toward. Repeated points are dropped and a warped quad is split along its proud diagonal."""
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-10 for r in p):
            p.append(q)
    if len(p) < 3 or key is None:
        return []
    n = (0, 0, 0)
    for q, r in zip(p, p[1:] + p[:1]):
        n = add(n, cross(sub(q, p[0]), sub(r, p[0])))
    if dot(n, toward) < 0:
        p.reverse()
    if len(p) == 4:
        m = cross(sub(p[1], p[0]), sub(p[2], p[0]))
        d = dot(m, sub(p[3], p[0])) / (sqrt(dot(m, m)) or 1.0)
        if abs(d) > 1e-4:
            return [([p[i] for i in t], key) for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [(p, key)]


def sheet(lines, toward, key):
    """Strips between open lines of points that all look roughly the same way. key is a finish or key(i, k)."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


def out_of(place):
    return sub(place(0, 0, 1), place(0, 0, 0))


def slab(outline, place, h0, h1, face, edge=None, base=False):
    """Closed plate with any flat outline of (u, v) points, standing from h0 to h1 off the surface place(u, v, h)."""
    outline = list(outline)
    out = panel([place(u, v, h1) for u, v in outline], out_of(place), face)
    if base:
        out += panel([place(u, v, h0) for u, v in outline], sub((0, 0, 0), out_of(place)), face)
    s = 1 if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(outline, outline[1:] + outline[:1])) > 0 else -1
    for p, q in zip(outline, outline[1:] + outline[:1]):
        away = sub(place(s*(q[1] - p[1]), -s*(q[0] - p[0]), 0), place(0, 0, 0))
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], away, edge or face)
    return out


def plate(place, u0, u1, v0, v1, h0, h1, face, edge=None, base=False):
    return slab([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], place, h0, h1, face, edge, base)


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def run(place, u0, u1, rows, key, ends=(True, True)):
    """Moulding along u. rows are (v, h) points of its section, from the wall, round the front, back to the wall."""
    pick = key if callable(key) else (lambda i: key)
    out = []
    for i, ((v0, h0), (v1, h1)) in enumerate(zip(rows, rows[1:])):
        way = sub(place(0, h1 - h0, v0 - v1), place(0, 0, 0))
        mid = ((v0 + v1)/2 - sum(r[0] for r in rows)/len(rows), (h0 + h1)/2 - sum(r[1] for r in rows)/len(rows))
        if (h1 - h0)*mid[0] + (v0 - v1)*mid[1] < 0:
            way = sub((0, 0, 0), way)
        out += panel([place(u0, v0, h0), place(u1, v0, h0), place(u1, v1, h1), place(u0, v1, h1)], way, pick(i))
    for u, s, on in ((u0, -1, ends[0]), (u1, 1, ends[1])):
        if on:
            out += panel([place(u, v, h) for v, h in rows], sub(place(s, 0, 0), place(0, 0, 0)), pick(0))
    return out


def ring(c, axis, r, n, turn=0.0):
    d = unit(axis)
    e = unit(cross(UP if abs(d[1]) < 0.9 else RIGHT, d))
    f = cross(d, e)
    return [add(add(c, e, r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)]


def turned(p, axis, rows, n, key, ends=(False, True), turn=0.0):
    """Lathe work from p along axis. rows are (distance, radius), up the outside, over the rim and down the inside."""
    d, out = unit(axis), []
    pick = key if callable(key) else (lambda i, k: key)
    loops = [ring(add(p, d, h), d, max(r, 1e-6), n, turn) for h, r in rows]
    spokes = ring((0, 0, 0), d, 1.0, n, turn)
    for i, ((h0, r0), (h1, r1)) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            j = (k + 1) % n
            away = add(spokes[k], spokes[j])
            way = add((away[0]*(h1 - h0), away[1]*(h1 - h0), away[2]*(h1 - h0)), d, r0 - r1)
            out += panel([loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]], way, pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub((0, 0, 0), d), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], d, pick(len(rows) - 2, 0))
    return out


def rod(p, q, r, n, key, ends=(False, False)):
    return turned(p, sub(q, p), ((0, r), (sqrt(dot(sub(q, p), sub(q, p))), r)), n, key, ends)


def mirrored(pieces):
    return [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


def send(a, pieces):
    groups = {}
    for pts, key in pieces:
        groups.setdefault(key, []).append(pts)
    for key, polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, *key)


# the four walls as drawing boards: u along the wall, v up, h out of it
def F(x, y, h):
    return (x, y, Z + h)


def B(x, y, h):
    return (x, y, -Z - h)


def R(z, y, h):
    return (X + h, y, z)


def L(z, y, h):
    return (-X - h, y, z)


# ----------------------------------------------------------------------------
# shell. These numbers are the contract
# ----------------------------------------------------------------------------
DOOR = (-1.010, 1.010, -0.012, 2.480)
SHOPS = ((-3.020, -1.340, 0.800, 2.360), (1.340, 3.020, 0.800, 2.360))
SIDE = (-0.070, 1.450, -0.012, 2.290)
BACK = (1.490, 3.010, -0.012, 2.290)


def wall(place, u0, u1, v0, v1, holes, key):
    """Flat face with rectangular holes, in upright strips cut on the jambs."""
    out, us = [], sorted({u0, u1, *(h for hole in holes for h in hole[:2])})
    for a, b in zip(us, us[1:]):
        cuts = sorted((h[2], h[3]) for h in holes if h[0] < (a + b)/2 < h[1])
        low = v0
        for c, d in cuts + [(v1, v1)]:
            if c - low > 1e-6:
                out += panel([place(a, low, 0), place(b, low, 0), place(b, c, 0), place(a, c, 0)], out_of(place), key)
            low = d
    return out


def reveal(place, hole, depth, key, sill=None):
    """The four inside faces of an opening, from the outer face back to the room."""
    u0, u1, v0, v1 = hole
    o = place(0, 0, 0)
    out = []
    for p, q, way, k in (((u0, v0), (u0, v1), (1, 0), key), ((u1, v0), (u1, v1), (-1, 0), key), ((u0, v1), (u1, v1), (0, -1), key), ((u0, v0), (u1, v0), (0, 1), sill or key)):
        out += panel([place(*p, 0), place(*q, 0), place(*q, -depth), place(*p, -depth)], sub(place(*way, 0), o), k)
    return out


def shell(lod):
    """Outer walls to the eaves, inner faces to the ceiling, reveals, subfloor and joists."""
    out = wall(F, -X, X, BASE, TOP, (DOOR, *SHOPS), GRANITE) + wall(B, -X, X, BASE, TOP, (BACK,), GRANITE2)
    out += wall(R, -Z, Z, BASE, TOP, (SIDE,), GRANITE2) + wall(L, -Z, Z, BASE, TOP, (), GRANITE2)
    for hole in (DOOR, *SHOPS):
        out += reveal(F, hole, Z - INZ, DRESSED)
    out += reveal(B, BACK, Z - INZ, PLASTER, DRESSED) + reveal(R, SIDE, X - INX, PLASTER, DRESSED)
    out += wall(lambda x, y, h: (x, y, INZ - h), -INX, INX, -0.05, 3.115, (DOOR, *SHOPS), PLASTER)
    out += wall(lambda x, y, h: (x, y, -INZ + h), -INX, INX, -0.05, 3.115, (BACK,), PLASTER)
    out += wall(lambda z, y, h: (INX - h, y, z), -INZ, INZ, -0.05, 3.115, (SIDE,), PLASTER)
    out += wall(lambda z, y, h: (-INX + h, y, z), -INZ, INZ, -0.05, 3.115, (), PLASTER)
    for y, way, key in ((-0.050, UP, BOARD), (3.115, DOWN, BOARD)):
        out += panel([(-INX, y, -INZ), (INX, y, -INZ), (INX, y, INZ), (-INX, y, INZ)], way, key)
    for place in (R, L):                                                                     # gables
        out += panel([place(-Z, TOP, 0), place(Z, TOP, 0), place(0, RIDGE - 0.10, 0)], out_of(place), GRANITE2)
    return out


# ----------------------------------------------------------------------------
# roof
# ----------------------------------------------------------------------------
def slope(s):
    """One side of the roof, s 1 to the front and -1 to the back: u along X, v down the slope from the ridge, h off the slates."""
    k = sqrt(1 + PITCH*PITCH)
    return lambda u, v, h: (u, RIDGE + (h - PITCH*v)/k, s*(v + PITCH*h)/k)


FRONT_SLOPE, BACK_SLOPE = 2.70*sqrt(1 + PITCH*PITCH), 3.24*sqrt(1 + PITCH*PITCH)


def slates(place, v0, v1, courses, tails, lod):
    """Courses lapping down the slope, the ones in tails cut to a point like a fish's tail."""
    out, tall = [], (v1 - v0)/courses
    for i in range(courses):
        a, b, key = v0 + tall*i, v0 + tall*(i + 1), SLATE if i % 2 else SLATE2
        if lod == 0 and i in tails:
            n = 17
            w = 6.60/n
            for k in range(-1 if i % 2 else 0, n):
                x0 = max(-3.30 + w*(k + 0.5*(i % 2)), -3.30)
                x1 = min(-3.30 + w*(k + 1 + 0.5*(i % 2)), 3.30)
                m = -3.30 + w*(k + 0.5 + 0.5*(i % 2))
                tip = [(min(max(m, x0), x1), b + 0.050)]
                pts = [place(u, v, h) for u, v, h in ((x0 + 0.004, a - 0.04, 0.010), (x1 - 0.004, a - 0.04, 0.010), (x1 - 0.004, b - 0.10, 0.034), (*tip[0], 0.040), (x0 + 0.004, b - 0.10, 0.034))]
                finish = (SLATE, SLATE2, SLATE3)[(3*i + 2*k) % 3]
                out += panel([pts[0], pts[1], pts[2], pts[4]], out_of(place), finish) + panel([pts[4], pts[2], pts[3]], out_of(place), finish)
                for p, q in ((pts[2], pts[3]), (pts[3], pts[4])):
                    down = sub(place(0, 1, 0), place(0, 0, 0))
                    out += panel([p, q, add(q, out_of(place), -0.022), add(p, out_of(place), -0.022)], down, SLATE2)
        else:
            out += sheet([[place(u, a, 0.002) for u in (-3.30, 3.30)], [place(u, b, 0.026) for u in (-3.30, 3.30)], [place(u, b, 0.0) for u in (-3.30, 3.30)]],
                         add(out_of(place), sub(place(0, 1, 0), place(0, 0, 0)), 0.3), key)
    return out


def roof(lod):
    out = []
    for s, long in ((1, FRONT_SLOPE), (-1, BACK_SLOPE)):
        out += plate(slope(s), -3.36, 3.36, 0, long, -0.10, 0, SLATE, SLATE2)
        if lod < 2:
            out += slates(slope(s), 0.10, long - (0.12 if s > 0 else 0.0), 13 if lod == 0 else 6, (3, 4, 5, 9, 10) if s > 0 else (4, 5, 6), lod)
    for x0, x1 in ((-3.62, -3.27), (3.27, 3.62)):                                            # raised gable copings
        for s, long in ((1, FRONT_SLOPE), (-1, BACK_SLOPE - 0.10)):
            out += plate(slope(s), x0, x1, -0.10, long, -0.24, 0.15, DRESSED, DRESSED, True)
        if lod < 2:                                                                          # kneelers at the back, saddle at the ridge
            out += block(x0 - 0.02, x1 + 0.02, 5.16, 5.52, -3.34, -2.98, WORN) + block(x0 - 0.01, x1 + 0.01, 7.92, 8.20, -0.17, 0.17, WORN)
    if lod < 2:
        n = 14 if lod == 0 else 1
        for i in range(n):                                                                   # clay ridge, one tile put back crooked
            a, b = -3.26 + 6.52*i/n, -3.26 + 6.52*(i + 1)/n
            up = 0.012 if i == 11 else 0.004*(i % 2)
            out += run(lambda u, v, h: (u, RIDGE + v + up, h), a + 0.004, b - 0.004, ((-0.10, -0.17), (0.045, -0.055), (0.075, 0.0), (0.045, 0.055), (-0.10, 0.17)), CLAY if lod == 0 and i in (4, 11) else LEAD2)
    # parapet, lead gutter behind it, coping
    out += block(-3.506, 3.506, TOP, 5.98, 2.74, 3.00, GRANITE, 'd') + chimney(lod)
    if lod == 2:
        return out + block(-3.60, 3.60, 5.98, 6.10, 2.66, 3.12, DRESSED)
    out += run(lambda u, v, h: (u, v, h), -3.62, 3.62, ((5.98, 2.76), (5.98, 2.64), (6.06, 2.64), (6.12, 2.88), (6.06, 3.14), (5.98, 3.14), (5.98, 2.98)), DRESSED)
    out += sheet([[(x, 5.94, 2.732) for x in (-3.28, 3.28)], [(x, 5.82, 2.728) for x in (-3.28, 3.28)], [(x, 6.03, 2.46) for x in (-3.28, 3.28)]], add(UP, REAR, 0.8), LEAD)
    return out + crest(lod)


def crest(lod):
    """Segmental pediment on the parapet: a mackerel and a key over a plain coin. Piers and balls at the ends."""
    n = 10 if lod == 0 else 5
    arc = [(-1.30 + 2.60*i/n, 6.16 + 0.66*sin(pi*i/n)**0.8) for i in range(n + 1)]
    out = slab([(-1.30, 6.04), (1.30, 6.04)] + arc[::-1], F, -0.22, 0.020, GRANITE3, DRESSED, True)
    for (xa, ya), (xb, yb) in zip(arc, arc[1:]):                                             # moulded hood following the curve
        lines = [[F(xa, ya + v, h), F(xb, yb + v, h)] for v, h in ((-0.075, 0.020), (-0.060, 0.085), (0.0, 0.130), (0.055, 0.130), (0.085, -0.10), (0.055, -0.27), (-0.02, -0.27))]
        for i, (p, q) in enumerate(zip(lines, lines[1:])):
            out += panel([p[0], p[1], q[1], q[0]], ((0, -0.4, 1), (0, -0.8, 1), FRONT, UP, UP, REAR)[i], DRESSED)
    for s in (-1, 1):
        x0, x1 = sorted((s*3.22, s*3.64))
        out += block(x0, x1, 5.98, 6.40, 2.62, 3.16, GRANITE3, 'd') + block(x0 - 0.04, x1 + 0.04, 6.40, 6.47, 2.58, 3.20, DRESSED)
        rows = ((0, 0.10), (0.05, 0.07), (0.09, 0.13), (0.20, 0.185), (0.31, 0.13), (0.37, 0)) if lod == 0 else ((0, 0.10), (0.18, 0.18), (0.36, 0))
        out += turned(((x0 + x1)/2, 6.47, 2.89), UP, rows, 8 if lod == 0 else 5, WORN, (False, False))
    out += turned(F(0, 6.42, 0.02), FRONT, ((0, 0.27), (0.05, 0.27), (0.05, 0.225), (0.025, 0.215)), 16 if lod == 0 else 8, lambda i, k: WORN if i < 2 else GRANITE2)
    if lod:
        return out
    def at(u, v, h):
        c, s = cos(0.42), sin(0.42)
        return F(u*c - v*s, 6.42 + u*s + v*c, 0.045 + h)
    # key under, fish over
    out += plate(lambda u, v, h: at(v, -u, h), -0.15, 0.16, -0.013, 0.013, 0, 0.018, GILT) + turned(at(0, 0.15, 0), FRONT, ((0, 0.052), (0.020, 0.052), (0.020, 0.026)), 8, GILT)
    out += plate(lambda u, v, h: at(v, -u, h), 0.09, 0.115, 0.013, 0.058, 0, 0.016, GILT) + plate(lambda u, v, h: at(v, -u, h), 0.13, 0.155, 0.013, 0.050, 0, 0.016, GILT)
    top, up = at(0.02, 0.012, 0.062), out_of(at)
    ring_ = [(0.185, 0.0), (0.09, 0.052), (-0.03, 0.050), (-0.12, 0.014), (-0.20, 0.070), (-0.165, 0.0), (-0.20, -0.055), (-0.12, -0.012), (-0.03, -0.040), (0.09, -0.042)]
    out += [piece for p, q in zip(ring_, ring_[1:] + ring_[:1]) for piece in panel([top, at(*p, 0.022), at(*q, 0.022)], up, GILT if p[1] >= 0 else WORN)]
    out += slab(ring_, at, 0, 0.022, None, GILT)
    for s in (-1, 1):                                                                        # flat scrolls either side
        for i, r in enumerate((0.115, 0.080)):
            out += turned(F(s*(0.46 + 0.20*i), 6.32 - 0.035*i, 0.02), FRONT, ((0, r), (0.035, r), (0.05, 0.45*r)), 8, DRESSED)
    return out


def chimney(lod):
    """Panelled stack over the closed gable, three odd pots."""
    x0, x1, z0, z1 = -3.53, -2.74, -0.50, 0.50
    out = block(x0, x1, 6.60, 8.45, z0, z1, GRANITE2, 'd') + block(x0 - 0.10, x1 + 0.10, 8.56, 8.68, z0 - 0.10, z1 + 0.10, DRESSED)
    out += block(x0 - 0.05, x1 + 0.05, 8.45, 8.56, z0 - 0.05, z1 + 0.05, WORN)
    n = (8, 6, 4)[lod]
    for z, tall, r, key in ((-0.30, 0.42, 0.115, CLAY), (0.02, 0.34, 0.120, BUFF), (0.32, 0.50, 0.100, CLAY)) if lod < 2 else ((0.0, 0.40, 0.16, CLAY),):
        rows = ((0, 1.10*r), (0.10*tall, 1.10*r), (0.14*tall, 0.92*r), (0.82*tall, 0.84*r), (0.84*tall, 1.06*r), (tall, 1.06*r), (tall, 0.78*r), (0.80*tall, 0.74*r)) if lod == 0 else ((0, r), (tall, 0.9*r))
        out += turned(((x0 + x1)/2, 8.68, z), UP, rows, n, lambda i, k: DARK if lod == 0 and i == 6 else key)
    if lod == 2:
        return out
    k = 0.06
    faces = ((lambda u, v, h: (x1 + h, v, u), z0, z1), (lambda u, v, h: (x0 - h, v, u), z0, z1), (lambda u, v, h: (u, v, z1 + h), x0, x1), (lambda u, v, h: (u, v, z0 - h), x0, x1))
    for place, a, b in faces:                                                                # quoin strips and a band leave a sunk panel in each face
        low = 7.62
        for u0, u1, v0, v1 in ((a, a + 0.15, low, 8.45), (b - 0.15, b, low, 8.45), (a + 0.15, b - 0.15, 8.28, 8.45), (a + 0.15, b - 0.15, low, low + 0.14)):
            out += plate(place, u0, u1, v0, v1, 0, 0.030, GRANITE3)
    out += block(x0 - k, x1 + k, 7.46, 7.60, z0 - k, z1 + k, DRESSED)                        # weathering course
    if lod == 0:                                                                             # lead soakers stepped down the slates
        for s in (1, -1):
            for i in range(3):
                v = 0.10 + 0.18*i
                out += plate(slope(s), -2.76, -2.52, v, v + 0.20, 0.0, 0.055 + 0.004*i, LEAD)
    return out


# ----------------------------------------------------------------------------
# masonry
# ----------------------------------------------------------------------------
STONES = (GRANITE, GRANITE3, GRANITE2, GRANITE, GRANITE3)


def ashlar(place, u0, u1, v0, v1, rows, long, seed=0):
    """Dressed granite standing 15 mm proud of cream mortar, broken bond."""
    out, tall = panel([place(u0, v0, 0.004), place(u1, v0, 0.004), place(u1, v1, 0.004), place(u0, v1, 0.004)], out_of(place), MORTAR), (v1 - v0)/rows
    for r in range(rows):
        n = max(1, round((u1 - u0)/long))
        cuts = [u0] + [u0 + (u1 - u0)*(i + (0.5 if (r + seed) % 2 else 0.0))/n for i in range(1 - (r + seed) % 2, n)] + [u1]
        for i, (a, b) in enumerate(zip(cuts, cuts[1:])):
            out += plate(place, a + 0.007, b - 0.007, v0 + tall*r + 0.007, v0 + tall*(r + 1) - 0.007, 0.004, 0.018 + 0.003*((3*r + 2*i + seed) % 3), STONES[(2*r + 3*i + seed) % 5])
    return out


def quoins(place, corner, way, v0, v1, rows, wide=(0.40, 0.25), seed=0):
    """Corner stones, long and short. They run past the corner so the two faces close on each other."""
    out, tall = [], (v1 - v0)/rows
    for r in range(rows):
        w = wide[(r + seed) % 2]
        a, b = sorted((corner + 0.020*way, corner - w*way))
        out += plate(place, a, b, v0 + tall*r + 0.006, v0 + tall*(r + 1) - 0.006, 0, 0.020, STONES[(3*r + seed) % 5])
    return out


def rubble(place, spots, lod):
    """Odd field stones left showing in the limewash."""
    out = []
    for i, (u, v, w) in enumerate(spots):
        n = 6 if i % 3 else 5
        pts = [(u + w*(0.92 + 0.16*((5*i + 3*k) % 4)/3)*cos(tau*(k + 0.3*(i % 2))/n), v + 0.58*w*(0.92 + 0.16*((7*i + 2*k) % 3)/2)*sin(tau*(k + 0.3*(i % 2))/n)) for k in range(n)]
        out += slab(pts, place, 0, 0.014 + 0.004*(i % 3), STONES[(2*i) % 5])
    return out


# ----------------------------------------------------------------------------
# front, both periods of it
# ----------------------------------------------------------------------------
def pilaster(x0, x1, lod):
    """Painted timber beside the front door, its gilt bead rubbed off where a hundred years of hands have passed."""
    if lod == 2:
        return plate(F, x0, x1, -0.012, 2.48, 0, 0.060, SEA)
    out = plate(F, x0, x1, 0.46, 2.30, 0, 0.045, SEA) + plate(F, x0 - 0.015, x1 + 0.015, -0.012, 0.46, 0, 0.075, SEA)
    out += plate(F, x0 - 0.012, x1 + 0.012, 2.30, 2.38, 0, 0.075, SEA2) + plate(F, x0 - 0.020, x1 + 0.020, 2.38, 2.48, 0, 0.100, SEA)
    if lod:
        return out
    w = (x1 - x0)/7
    for i in (1, 3, 5):                                                                      # reeds
        out += run(lambda u, v, h: F(v, u, h), 0.52, 2.24, ((x0 + w*i, 0.045), (x0 + w*(i + 0.5), 0.060), (x0 + w*(i + 1), 0.045)), SEA2)
    for y0, y1 in ((0.50, 0.86), (1.52, 2.27)):                                              # what is left of the gilding
        for x in (x0 + 0.006, x1 - 0.018):
            out += plate(F, x, x + 0.012, y0, y1, 0.045, 0.054, GILT)
    out += plate(F, x0 - 0.006, x1 + 0.006, 2.325, 2.350, 0.075, 0.086, GILT)
    return out


def shopfront(lod):
    """Timber window surround at +X. The opening itself stays empty."""
    x0, x1, y0, y1 = SHOPS[1]
    out = plate(F, x0 - 0.10, x0, 0.70, 2.36, 0, 0.075, SEA) + plate(F, x1, x1 + 0.10, 0.70, 2.36, 0, 0.075, SEA)
    out += plate(F, x0 - 0.10, x1 + 0.10, 2.36, 2.49, 0, 0.085, SEA)
    out += run(F, x0 - 0.13, x1 + 0.13, ((0.71, 0.0), (0.71, 0.10), (0.735, 0.118), (0.775, 0.118), (0.800, 0.0)), WORN)
    out += plate(F, x0 - 0.10, x1 + 0.10, 0.44, 0.71, 0, 0.040, SEA)
    if lod == 2:
        return out
    w = (x1 - x0 - 0.04)/3
    for i in range(3):                                                                       # stall riser panels
        a = x0 + 0.02 + w*i
        out += plate(F, a + 0.03, a + w - 0.03, 0.485, 0.665, 0.040, 0.054, MULB if lod else MULB2, MULB)
    if lod:
        return out
    for a, b in ((x0 - 0.084, x0 - 0.016), (x1 + 0.016, x1 + 0.084)):                        # sunk strips on the posts
        for v0, v1 in ((0.84, 1.52), (1.60, 2.28)):
            out += plate(F, a, b, v0, v1, 0.075, 0.084, SEA2)
    out += run(F, x0 - 0.12, x1 + 0.12, ((2.500, 0.0), (2.500, 0.13), (2.530, 0.17), (2.560, 0.17), (2.600, 0.0)), SEA2)
    for a in range(7):                                                                       # row of turned drops under the head
        out += turned(F(x0 + 0.06 + (x1 - x0 - 0.12)*a/6, 2.440, 0.085), FRONT, ((0, 0.028), (0.012, 0.023), (0.020, 0)), 6, GILT, (False, False))
    for a, b, c, d in ((x0 - 0.012, x0, 0.80, 2.36), (x1, x1 + 0.012, 0.80, 2.36), (x0 - 0.012, x1 + 0.012, 2.36, 2.372)):    # cream bead round the glass
        out += plate(F, a, b, c, d, 0.075, 0.092, CREAM)
    return out


def corner_box(w, h, r, n):
    """Rectangle +-w by +-h with rounded corners of n points each, going round anticlockwise."""
    out = []
    for sx, sy, t0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for k in range(n):
            t = (t0 + 90*k/(n - 1))*pi/180
            out.append((sx*(w - r) + r*cos(t), sy*(h - r) + r*sin(t)))
    return out


def arcade(lod):
    """1978. A fibreglass porthole of a sign bolted straight over the bank's front, the shutter box slung under it."""
    out = panel([(-1.250, 2.645, 3.010), (1.250, 2.645, 3.010), (1.250, 3.285, 3.010), (-1.250, 3.285, 3.010)], FRONT, DARK)
    n = 4 if lod == 0 else 2
    steps = ((1.250, 0.320, 0.0, 3.010), (1.250, 0.320, 0.0, 3.300), (1.285, 0.355, 0.035, 3.310), (1.285, 0.355, 0.035, 3.265),
             (1.335, 0.405, 0.085, 3.272), (1.335, 0.405, 0.085, 3.215), (1.385, 0.455, 0.135, 3.220), (1.385, 0.455, 0.135, 3.0))
    if lod == 2:
        steps = (steps[0], steps[1], (1.385, 0.455, 0.10, 3.270), (1.385, 0.455, 0.10, 3.0))
    keys = (CREAM, CREAM, YELLOW, YELLOW, ORANGE, ORANGE, MULB2) if lod < 2 else (ORANGE, ORANGE, MULB2)
    loops = [[(x, 2.965 + y, z) for x, y in corner_box(w, h, r, n)] for w, h, r, z in steps]
    m = len(loops[0])
    for i, (p, q, (w0, h0, r0, z0), (w1, h1, r1, z1)) in enumerate(zip(loops, loops[1:], steps, steps[1:])):
        for k in range(m):
            c = middle([p[k], p[(k + 1) % m]])
            away = unit((c[0]/1.3, (c[1] - 2.965)/0.36, 0))
            out += panel([p[k], p[(k + 1) % m], q[(k + 1) % m], q[k]], (away[0]*(z0 - z1), away[1]*(z0 - z1), w1 - w0 + 1e-4), keys[i])
    if lod == 2:
        return out
    # the shutter drops out of a slot under the sign and runs in steel channels beside the opening
    out += plate(F, -1.040, 1.040, 2.500, 2.514, 0.010, 0.120, IRON, IRON, True)
    for x in (-1.030, 1.013):
        out += plate(F, x, x + 0.017, -0.012, 2.500, 0, 0.055, STEEL)
    if lod:
        return out
    for x in (-0.72, 0.0, 0.72):                                                             # hinges of the flap over the roll
        out += turned(F(x - 0.05, 2.520, 0.214), RIGHT, ((0, 0.013), (0.10, 0.013)), 6, IRON, (True, True))
    return out


def coin(place, u, v, r, h, lod):
    """Blank penny in stone, worn rim and all."""
    n = 12 if lod == 0 else 8
    rows = ((0, r), (h, r), (h, 0.84*r), (0.55*h, 0.80*r)) if lod == 0 else ((0, r), (h, r))
    return turned(place(u, v, 0), out_of(place), rows, n, lambda i, k: WORN if i else DRESSED)


def bank(lod):
    """1871. What the arcade could not reach."""
    out = []
    rows = ((3.27, 0.0), (3.30, 0.09), (3.37, 0.12), (3.40, 0.25), (3.46, 0.30), (3.50, 0.30), (3.545, 0.0)) if lod < 2 else ((3.27, 0.0), (3.40, 0.25), (3.50, 0.30), (3.545, 0.0))
    for x0, x1 in ((-3.62, -1.40), (1.40, 3.62)):
        out += run(F, x0, x1, rows, DRESSED)
        if lod == 0:
            for i in range(9):                                                               # modillions
                x = min(x0, x1) + 0.14 + 0.2425*i
                out += plate(F, x - 0.045, x + 0.045, 3.300, 3.385, 0.08, 0.215, WORN)
    out += plate(F, -1.75, 1.75, 3.550, 3.950, 0, 0.060, WORN)                               # the name goes here
    out += run(F, -3.60, 3.60, ((3.955, 0.0), (3.975, 0.09), (4.015, 0.09), (4.045, 0.0)), DRESSED)
    out += run(F, -3.60, 3.60, ((5.46, 0.0), (5.49, 0.10), (5.56, 0.14), (5.60, 0.14), (5.64, 0.0)), DRESSED)
    for s in (-1, 1):
        if lod < 2:
            for x in (2.18, 2.66, 3.14):
                out += coin(F, s*x, 3.750, 0.150, 0.045, lod)
        out += plate(F, min(s*1.75, s*1.86), max(s*1.75, s*1.86), 3.545, 3.955, 0, 0.095, DRESSED)
    if lod:
        return out
    for x0, x1, s in ((-3.514, -2.80, 0), (-1.505, -0.645, 1), (0.645, 1.505, 0), (2.80, 3.514, 1)):
        out += ashlar(F, x0, x1, 4.045, 5.460, 5, 0.52, s)
    for s in (-1, 1):
        a, b = sorted((s*3.130, s*3.514))
        out += ashlar(F, a, b, 0.44, 3.27, 9, 0.60, s + 1)
    for x, y, w in ((-1.47, 3.24, 0.060), (1.46, 3.20, 0.050)):                              # where the cornice was sawn through
        out += slab([(x - w, y - 0.10), (x + w, y - 0.13), (x + 1.1*w, y + 0.05), (x, y + 0.09), (x - 0.9*w, y + 0.04)], F, 0, 0.022, MORTAR)
    return out


def plinth(lod):
    out = []
    rows = ((BASE, 0.0), (BASE, 0.085), (0.13, 0.085), (0.38, 0.085), (0.44, 0.0)) if lod < 2 else ((BASE, 0.0), (BASE, 0.085), (0.38, 0.085), (0.44, 0.0))
    tone = lambda i: DAMP if i < 2 and lod < 2 else GRANITE2
    for place, spans in ((F, ((-3.585, -1.265), (1.265, 3.585))), (B, ((-3.585, 1.39), (3.11, 3.585))), (R, ((-3.0, -0.17), (1.55, 3.0))), (L, ((-3.0, 3.0),))):
        for u0, u1 in spans:
            out += run(place, u0, u1, rows, tone)
    for place, hole in ((F, DOOR), (B, BACK), (R, SIDE)) if lod < 2 else ():                 # footings under the doorways
        out += plate(place, hole[0] - 0.26, hole[1] + 0.26, BASE, -0.012, 0, 0.060, DAMP)
    return out


def frontage(lod):
    half = pilaster(1.045, 1.225, lod) + shopfront(lod)
    return plinth(lod) + half + mirrored(half) + arcade(lod) + bank(lod)


# ----------------------------------------------------------------------------
# upstairs, the lodging
# ----------------------------------------------------------------------------
def pane(place, u0, u1, v0, v1, h, key):
    return panel([place(u0, v0, h), place(u1, v0, h), place(u1, v1, h), place(u0, v1, h)], out_of(place), key)


def sash(place, u, w, v0, v1, lod, glass=(GLASS, NETTED), wood=SEA, fancy=False):
    """Two over two sliding sash in a dressed surround, the upper light standing in front of the lower."""
    a, b, mid = u - w/2, u + w/2, (v0 + v1)/2 + 0.03
    if lod == 2:
        return plate(place, a - 0.12, b + 0.12, v0 - 0.10, v1 + 0.18, 0, 0.040, DRESSED) + pane(place, a, b, v0, v1, 0.048, glass[0])
    out = pane(place, a, b, v0, mid, 0.010, glass[1]) + pane(place, a, b, mid, v1, 0.026, glass[0])
    out += plate(place, a, b, mid - 0.025, mid + 0.025, 0.010, 0.048, wood)
    out += plate(place, a - 0.13, b + 0.13, v1, v1 + 0.19, 0, 0.070, DRESSED)
    out += run(place, a - 0.17, b + 0.17, ((v0 - 0.11, 0.0), (v0 - 0.11, 0.115), (v0 - 0.03, 0.115), (v0 + 0.005, 0.0)), WORN)
    for c, d in ((a - 0.13, a), (b, b + 0.13)):
        out += plate(place, c, d, v0, v1, 0, 0.060, DRESSED)
    if lod:
        return out
    m = 0.045
    for c, d, e, f, h in ((a, a + m, v0, v1, 0.044), (b - m, b, v0, v1, 0.044), (a, b, v1 - m, v1, 0.043), (a, b, v0, v0 + 0.065, 0.034),
                          (u - 0.011, u + 0.011, v0, mid, 0.026), (u - 0.011, u + 0.011, mid, v1, 0.040)):
        out += plate(place, c, d, e, f, 0.008, h, wood)
    for c in (a - 0.06, b - 0.02):                                                           # sill brackets
        out += plate(place, c, c + 0.08, v0 - 0.21, v0 - 0.11, 0, 0.075, DRESSED)
    out += run(place, a - 0.16, b + 0.16, ((v1 + 0.19, 0.0), (v1 + 0.20, 0.11), (v1 + 0.235, 0.11), (v1 + 0.26, 0.0)), WORN)
    k = 0.085 if fancy else 0.060
    out += slab([(u - k, v1 - 0.03), (u + k, v1 - 0.03), (u + 1.5*k, v1 + 0.215), (u - 1.5*k, v1 + 0.215)], place, 0, 0.125, WORN)
    if fancy:
        out += turned(place(u, v1 + 0.105, 0.125), out_of(place), ((0, 0.070), (0.016, 0.070), (0.016, 0.055), (0.008, 0.052)), 12, GILT)
    return out


def balconet():
    """Iron rail on a stone shelf outside the middle window. Good for one kipper and a deckchair."""
    out = plate(F, -0.72, 0.72, 4.060, 4.130, 0, 0.36, WORN, DRESSED, True)
    for x in (-0.56, 0.44):
        out += slab([(0.0, 3.99), (0.10, 3.99), (0.33, 4.06), (0.0, 4.06)], lambda u, v, h: (x + h, v, Z + u), 0, 0.12, DRESSED, DRESSED, True)
    corners = (F(-0.69, 0, 0.0), F(-0.69, 0, 0.33), F(0.69, 0, 0.33), F(0.69, 0, 0.0))
    for y, r in ((4.19, 0.011), (4.60, 0.011), (4.70, 0.018)):
        for p, q in zip(corners, corners[1:]):
            out += rod(add(p, UP, y), add(q, UP, y), r, 5, IRON)
    for i in range(11):
        x = -0.69 + 0.138*i
        out += rod(F(x, 4.13, 0.33), F(x, 4.70, 0.33), 0.0085 if i % 10 else 0.018, 4, IRON)
    for i in (0, 2, 4, 5, 7, 9):                                                             # rings between the top rails, some long gone
        out += turned(F(-0.621 + 0.138*i, 4.65, 0.322), FRONT, ((0, 0.040), (0.016, 0.040), (0.016, 0.026), (0, 0.026)), 6, IRON, (False, False))
    for x in (-0.69, 0.69):
        out += rod(F(x, 4.13, 0.17), F(x, 4.70, 0.17), 0.0085, 4, IRON) + turned(F(x, 4.71, 0.33), UP, ((0, 0.014), (0.03, 0.032), (0.075, 0)), 6, GILT, (False, False))
    return out


def oriel(lod):
    """Slate-hung bay that some lodger's landlord put out over the side door."""
    def plan(y, k=1.0, g=0.0):
        return [R(0.69 + (z - 0.69)*(k if abs(z - 0.69) > 0.8 else 0.5 + 0.5*k), y, h*k + (g if h else 0)) for z, h in ((-0.28, 0.0), (0.06, 0.38), (1.32, 0.38), (1.66, 0.0))]

    levels = ((plan(2.78, 0.42), DRESSED), (plan(3.16), SLATE2), (plan(3.98), SEA), (plan(4.05, 1.0, 0.035), SEA), (plan(4.10), GLASS),
              (plan(5.06), SEA), (plan(5.10, 1.0, 0.035), SEA), (plan(5.18, 1.0, 0.035), LEAD), (plan(5.44, 0.35), None))
    if lod == 2:
        levels = (levels[0], levels[1], levels[2], levels[4], (levels[5][0], LEAD), levels[8])
    out = []
    for i, ((p, key), (q, _)) in enumerate(zip(levels, levels[1:])):
        way = add(RIGHT, UP, 0.5 if q[1][0] < p[1][0] else -0.5)
        out += sheet([p, q], way, key)
    out += panel(levels[0][0], DOWN, DRESSED)
    if lod:
        return out
    body = plan(0.0)
    for p, q, n in zip(body, body[1:], (2, 6, 2)):
        d, wide = unit(sub(q, p)), sqrt(dot(sub(q, p), sub(q, p)))
        o = cross(d, UP) if cross(d, UP)[0] > 0 else cross(UP, d)
        face = lambda u, v, h: add(add(add(p, d, u), UP, v), o, h)
        for r in range(4):                                                                   # fish tails again
            w = wide/n
            for k in range(n):
                a, y = w*k + 0.004, 3.98 - 0.205*r
                b = a + w - 0.008
                pts = [face(a, y, 0.006), face(b, y, 0.006), face(b, y - 0.15, 0.026), face((a + b)/2, y - 0.245, 0.032), face(a, y - 0.15, 0.026)]
                key = (SLATE, SLATE3, SLATE2)[(2*k + 3*r + n) % 3]
                out += panel([pts[0], pts[1], pts[2], pts[4]], o, key) + panel([pts[4], pts[2], pts[3]], o, key)
                for s, t in ((pts[2], pts[3]), (pts[3], pts[4])):
                    out += panel([s, t, add(t, o, -0.02), add(s, o, -0.02)], DOWN, SLATE2)
        lights = 3 if n == 6 else 1
        for k in range(lights + 1):                                                          # glazing bars
            c = wide*k/lights
            out += plate(face, min(max(c - 0.022, 0), wide - 0.044), min(max(c + 0.022, 0.044), wide), 4.10, 5.06, 0, 0.022, SEA)
        out += plate(face, 0, wide, 4.72, 4.755, 0, 0.018, SEA) + pane(face, 0.02, wide - 0.02, 4.11, 4.44, 0.006, NETTED)
    return out


# ----------------------------------------------------------------------------
# sides and back
# ----------------------------------------------------------------------------
def downpipe(place, u, v1, lod):
    """Cast rainwater pipe with a decorated hopper. Nowhere more than 118 mm off the wall."""
    out = []
    for (w0, d0, y0), (w1, d1, y1) in (((0.055, 0.10, v1 - 0.02), (0.075, 0.12, v1 + 0.06)), ((0.075, 0.12, v1 + 0.06), (0.17, 0.20, v1 + 0.22)), ((0.17, 0.20, v1 + 0.22), (0.17, 0.20, v1 + 0.31))):
        p, q = ([place(u + a, y, h) for a, h in ((-w, 0.0), (-w, d), (w, d), (w, 0.0))] for w, d, y in ((w0, d0, y0), (w1, d1, y1)))
        for k, way in enumerate((place(-1, 0, 0), place(0, 0, 1), place(1, 0, 0))):
            out += panel([p[k], p[k + 1], q[k + 1], q[k]], sub(way, place(0, 0, 0)), LEADED)
    out += panel([place(u + a, v1 + 0.31, h) for a, h in ((-0.17, 0.0), (-0.17, 0.20), (0.17, 0.20), (0.17, 0.0))], UP, DARK)
    out += rod(place(u, 0.06, 0.066), place(u, v1, 0.066), 0.042, 6 if lod == 0 else 4, LEADED)
    if lod == 0:
        out += turned(place(u, v1 + 0.215, 0.20), out_of(place), ((0, 0.055), (0.018, 0.045), (0.026, 0)), 8, GILT, (False, False))
        for i in range(3):
            y = 0.62 + (v1 - 0.95)*i/2
            out += turned(place(u, y, 0.066), UP, ((0, 0.042), (0, 0.052), (0.07, 0.052), (0.07, 0.042)), 6, LEADED, (False, False)) + plate(place, u - 0.085, u + 0.085, y + 0.015, y + 0.055, 0, 0.030, LEADED)
    return out


def ventilator(place, u, v, r):
    """Round iron grille."""
    out = turned(place(u, v, 0), out_of(place), ((0, r), (0.045, r), (0.045, 0.82*r), (0.012, 0.80*r)), 10, lambda i, k: DARK if i == 2 else IRON)
    for i in (-1, 0, 1):
        w = r*(0.78 if i == 0 else 0.60)
        out += plate(place, u - w, u + w, v + 0.42*r*i - 0.05*r, v + 0.42*r*i + 0.05*r, 0.012, 0.036, IRON)
    return out


def surround(place, hole, lod):
    """Worn stone round a side opening, long and short work."""
    u0, u1, v0, v1 = hole
    out = plate(place, u0 - 0.20, u1 + 0.20, v1, v1 + 0.26, 0, 0.050, DRESSED)
    if lod == 2:
        return out
    if lod:
        return out + plate(place, u0 - 0.16, u0, v0, v1, 0, 0.040, DRESSED) + plate(place, u1, u1 + 0.16, v0, v1, 0, 0.040, DRESSED)
    tall = (v1 - v0)/7
    for r in range(7):
        w = 0.24 if r % 2 else 0.15
        for a, b in ((u0 - w, u0), (u1, u1 + w)):
            out += plate(place, a, b, v0 + tall*r + 0.004, v0 + tall*(r + 1) - 0.004, 0, 0.040 + 0.004*(r % 2), (DRESSED, WORN)[(r*r) % 3 == 1])
    return out


def sides(lod):
    out = surround(R, SIDE, lod) + surround(B, BACK, lod) + oriel(lod)
    out += sash(B, -1.55, 0.90, 4.10, 5.10, lod, (WARM, NETTED), MULB) + sash(L, -0.75, 0.80, 4.05, 5.05, lod, (GLASS, GLASS), MULB)
    if lod == 2:
        return out
    out += downpipe(L, 2.70, 5.02, lod) + downpipe(R, 2.70, 5.02, lod) + downpipe(B, -3.24, 4.86, lod)
    out += run(lambda u, v, h: (u, 5.215 + v, -3.33 + h), -3.26, 3.26, ((0.07, 0.085), (0.0, 0.06), (-0.03, 0.0), (0.0, -0.06), (0.07, -0.085), (0.05, -0.065), (0.05, 0.065), (0.07, 0.085)), LEADED)
    # pent hood over the back door, and a strongroom light on the closed side with its bars still in
    pent = lambda u, v, h: (u, 2.98 - 0.26*v + 0.93*h, -Z - 0.40*v - 0.30*h)
    out += plate(pent, 1.34, 3.16, 0, 1.0, 0, 0.045, SLATE, SLATE2, True)
    for x in (1.38, 3.04):
        out += slab([(0, 2.52), (0.045, 2.52), (0.36, 2.715), (0.36, 2.745), (0, 2.97)], lambda u, v, h: (x + h, v, -Z - u), 0, 0.075, MULB, MULB, True)
    out += plate(L, 0.10, 1.10, 1.24, 2.16, 0, 0.035, DRESSED) + pane(L, 0.22, 0.98, 1.36, 2.04, 0.041, DARK)
    for i in range(5 if lod == 0 else 3):
        z = 0.32 + (0.14 if lod == 0 else 0.28)*i
        out += rod(L(z, 1.33, 0.060), L(z, 2.07, 0.060), 0.014, 5 if lod == 0 else 3, IRON)
    out += plate(B, -2.35, -0.95, 1.12, 2.18, 0, 0.030, DRESSED)                            # bricked, boarded, forgotten
    for i in range(5):
        out += plate(B, -2.26, -1.04, 1.215 + 0.176*i, 1.375 + 0.176*i, 0.030, 0.052 + 0.006*(i % 2), BOARD if i % 2 else MULB)
    for place, corner in ((R, 3.0), (R, -3.0), (L, 3.0), (L, -3.0), (B, 3.5), (B, -3.5)) + (((F, 3.5), (F, -3.5)) if lod else ()):
        out += quoins(place, corner, 1 if corner > 0 else -1, 0.44, 3.24 if place is F else 5.46, (13, 7)[lod] if place is not F else 5, seed=1 if place in (B, F) else 0)
    if lod:
        return out
    out += plate(B, -2.02, -1.92, 1.17, 2.13, 0.030, 0.076, BOARD) + plate(B, -1.38, -1.28, 1.17, 2.13, 0.030, 0.076, BOARD)
    out += rubble(R, ((-2.2, 0.82, 0.24), (-1.45, 1.35, 0.20), (-2.05, 2.35, 0.22), (-1.05, 2.72, 0.19), (-1.75, 3.55, 0.23), (2.15, 1.55, 0.20), (-2.15, 4.75, 0.20), (0.30, 6.05, 0.22),
                      (-0.85, 6.35, 0.18), (1.20, 6.25, 0.17)), lod)
    out += rubble(L, ((-2.1, 0.90, 0.23), (-0.35, 1.45, 0.22), (1.75, 0.85, 0.20), (-1.85, 2.30, 0.22), (0.35, 2.80, 0.20), (1.55, 3.10, 0.23), (-2.0, 3.80, 0.19), (1.45, 4.55, 0.22),
                      (0.55, 5.75, 0.21)), lod)
    out += rubble(B, ((0.35, 1.25, 0.22), (0.95, 1.75, 0.18), (-0.35, 1.65, 0.20), (0.15, 2.85, 0.23), (-2.55, 2.85, 0.19), (-0.60, 3.45, 0.20), (1.05, 3.80, 0.22), (2.55, 3.65, 0.20),
                      (0.45, 4.75, 0.18)), lod)
    out += ventilator(L, 1.85, 2.62, 0.17) + ventilator(B, 1.75, 4.45, 0.19) + ventilator(R, -1.60, 0.66, 0.11)
    out += plate(B, -0.62, 0.02, 0.50, 0.98, 0, 0.040, IRON) + plate(B, -0.56, -0.04, 0.56, 0.92, 0.040, 0.054, LEADED)            # coal hatch
    for v in (0.64, 0.84):
        out += turned(B(-0.60, v, 0.050), (-1, 0, 0), ((0, 0.016), (0.09, 0.016)), 6, IRON, (True, True))
    # night safe, polished by a century of paper bags and not once since
    out += plate(F, -3.44, -3.20, 1.10, 1.46, 0.020, 0.048, GILT, IRON) + plate(F, -3.405, -3.235, 1.30, 1.415, 0.048, 0.066, WORNGILT) + plate(F, -3.38, -3.26, 1.322, 1.334, 0.066, 0.078, IRON)
    out += turned(F(-3.32, 1.20, 0.048), FRONT, ((0, 0.036), (0.012, 0.036), (0.022, 0.020), (0.034, 0.020)), 10, WORNGILT)
    for place, spots in ((F, ((3.30, 0.46, 0.13), (-3.36, 0.45, 0.10))), (R, ((-2.6, 0.47, 0.20), (2.3, 0.46, 0.17), (-0.9, 0.45, 0.14))), (L, ((-0.4, 0.47, 0.22), (-2.4, 0.46, 0.16), (1.9, 0.46, 0.18))),
                         (B, ((-2.6, 0.48, 0.24), (0.8, 0.46, 0.18)))):                      # green at the foot
        for u, v, w in spots:
            out += slab([(u - w, v - 0.03), (u + w, v - 0.03), (u + 0.75*w, v + 0.05), (u + 0.1*w, v + 0.13), (u - 0.6*w, v + 0.07)], place, 0.02, 0.050, MOSS)
    # zinc cowl on the back slope
    foot = slope(-1)(-1.10, 1.35, 0.0)
    out += turned(add(foot, UP, -0.10), UP, ((0, 0.10), (0.42, 0.10), (0.44, 0.16), (0.62, 0.17), (0.66, 0.20), (0.80, 0)), 8, LEAD, (False, False))
    return out


def upstairs(lod):
    out = []
    for x in (-2.15, 0.0, 2.15):
        out += sash(F, x, 0.96, 4.20, 5.22, lod, (WARM, NETTED) if x == 0 else (GLASS, NETTED) if x > 0 else (GLASS, GLASS), SEA, x == 0)
    return out + (balconet() if lod == 0 else plate(F, -0.72, 0.72, 4.06, 4.13, 0, 0.36, IRON, IRON, True) if lod == 1 else [])


def create(a):
    for lod in (0, 1, 2):
        a.asset('pennybank', lod)
        send(a, shell(lod) + roof(lod) + frontage(lod) + upstairs(lod) + sides(lod))
