"""Bottom to Top · group 24 · coastal geology: seastack, seaarch, skerry.

Game axes: +X right, +Y up, +Z front. Origin at sea level (y=0) at the centre
of the footprint; bases are buried. Body part only, two levels each.

Every rock is a closed solid: a stack of irregular rings skinned with fixed
outward winding and capped top and bottom. Neighbouring solids overlap deeply,
so nothing floats. No ring matches the one below it: radii, centres and
heights wander, narrow steps make ledges for the low sun, and 'bites' cut
notches, undercuts and the waist at the water.

Colour is chosen per facet: 'door' dark tide line, 'slate' shadowed sides,
'stone' body, 'wall' light faces and ledges, 'trim' a few pale veins, 'accent'
warm lichen and seams, 'paint' sparse turf on high tops ('matte'; rock is 'stone').
"""
from math import cos, sin, tau, sqrt, pi


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def rng(seed):
    state = [seed * 7919 + 17]

    def f():
        state[0] = (state[0] * 1103515245 + 12345) & 0x7fffffff
        return state[0] / 0x7fffffff
    return f


SUN = unit((0.6, 0.0, 0.4))


class Rock:
    """Collects facets by colour channel. tide is the height of the dark tide line, turf the height above which
    level tops may carry grass, lichen the height above which sunlit faces may carry warm lichen."""
    def __init__(self, tide=0.9, turf=1e9, lichen=1e9):
        self.groups, self.count = {}, 0
        self.tide, self.turf, self.lichen = tide, turf, lichen

    def key(self, n, y, area):
        self.count += 1
        h = (self.count * 2654435761) % 97
        warm = area < 2.2                                                                     # warm colour only on small facets, never a whole flank
        if y < self.tide + 0.25 * ((h % 7) / 6.0 - 0.5):
            return 'door'
        if y < self.tide + 1.4 and warm and h % 13 == 0:
            return 'accent'                                                                   # rare warm touches just above the tide mark
        if n[1] > 0.55:
            return 'paint' if (y > self.turf and h % 2 == 0) else 'wall'
        lit = dot(n, SUN)
        if lit < -0.25 or n[1] < -0.35:
            return 'slate'
        if y > self.lichen and warm and h % 7 == 0:
            return 'accent'
        if h % 11 == 0:
            return 'trim'
        return 'wall' if lit > 0.62 else 'stone'

    def tri(self, p, q, r):
        c = cross(sub(q, p), sub(r, p))
        k = self.key(unit(c), (p[1] + q[1] + r[1]) / 3, 0.5 * sqrt(dot(c, c)))
        self.groups.setdefault(k, []).append((p, q, r))

    def send(self, a):
        for col, tris in self.groups.items():
            verts = [v for t in tris for v in t]
            a.mesh(verts, [(3*i, 3*i + 1, 3*i + 2) for i in range(len(tris))], col, 'matte' if col == 'paint' else 'stone')


def skin(R, rings, first=None, last=None):
    """Closed skin over a run of rings (equal point counts, each ring advancing from the one before).
    The winding is decided once from the first band and applied throughout; both ends are capped with a fan to
    first / last (default: the end ring's centroid)."""
    n = len(rings[0])
    cen = lambda ring: tuple(sum(p[i] for p in ring) / len(ring) for i in range(3))
    r0, r1 = rings[0], rings[1]
    mid = cen(r0 + r1)
    q = (r0[0], r0[1], r1[1])
    nrm = cross(sub(q[1], q[0]), sub(q[2], q[0]))
    flip = dot(nrm, sub(cen(list(q)), mid)) < 0

    def tri(p, q, r):
        if flip:
            q, r = r, q
        R.tri(p, q, r)

    for l in range(len(rings) - 1):
        r0, r1 = rings[l], rings[l + 1]
        for i in range(n):
            j = (i + 1) % n
            tri(r0[i], r0[j], r1[j])
            tri(r0[i], r1[j], r1[i])
    a0, a1 = first or cen(rings[0]), last or cen(rings[-1])
    for i in range(n):
        j = (i + 1) % n
        tri(rings[0][j], rings[0][i], a0)
        tri(rings[-1][i], rings[-1][j], a1)


def crag(R, levels, k, seed, amp=0.08, bites=(), apex=None, tilt=(0.0, 0.0)):
    """Upright rock. levels: (y, rx, rz, cx, cz) from the buried base upward. k corners, the same broken set of
    bearings at every level so that fractures run up the rock. bites: (y0, y1, bearing in turns, half width in
    turns, depth) pull the corners inside that window towards the axis. apex lifts the top cap to a point;
    tilt slopes each level's ring (dy per metre along x and z)."""
    rnd = rng(seed)
    ph = rnd()
    ang = [ph + (i + 0.6 * (rnd() - 0.5)) / k for i in range(k)]
    rings = []
    for l, (y, rx, rz, cx, cz) in enumerate(levels):
        gap = min(abs(y - levels[m][0]) for m in (l - 1, l + 1) if 0 <= m < len(levels))
        ring = []
        for t in ang:
            f = 1.0 + amp * 2 * (rnd() - 0.5)
            for y0, y1, b, w, d in bites:
                if y0 <= y <= y1:
                    da = abs((t - b + 0.5) % 1.0 - 0.5)
                    if da < w:
                        f *= 1.0 - d * (1.0 - da / w)
            x, z = rx * f * cos(tau * t), rz * f * sin(tau * t)
            yy = y + (0.0 if l == 0 else 0.3 * gap * (rnd() - 0.5)) + tilt[0] * x + tilt[1] * z
            ring.append((cx + x, yy, cz + z))
        rings.append(ring)
    top = None
    if apex is not None:
        top = (levels[-1][3] + apex[0], apex[1], levels[-1][4] + apex[2])
    skin(R, rings, last=top)


def span(R, stations, k, seed, amp=0.07):
    """Crooked beam of rock along X (the arch's lintel): stations (x, cy, ry, rz, cz), ends buried in the piers."""
    rnd = rng(seed)
    ph = rnd()
    ang = [ph + (i + 0.5 * (rnd() - 0.5)) / k for i in range(k)]
    rings = []
    for x, cy, ry, rz, cz in stations:
        ring = []
        for t in ang:
            f = 1.0 + amp * 2 * (rnd() - 0.5)
            ring.append((x + 0.5 * (rnd() - 0.5), cy + ry * f * sin(tau * t), cz + rz * f * cos(tau * t)))
        rings.append(ring)
    skin(R, rings)


def pick(levels, idx):
    return [levels[i] for i in idx]


# ----------------------------------------------------------------------------
# seastack · x -5.9..7.4, z -4.7..4.7, base -4.5, crown 22.0
# Leaning main stack with a waist at the water, a notched crown of two horns, a lesser buttress on +X.
# ----------------------------------------------------------------------------
STACK = [(-4.5, 5.6, 4.4, 0.0, 0.0), (-1.0, 5.2, 4.2, 0.0, 0.0), (0.6, 4.0, 3.3, 0.2, 0.0), (1.6, 3.6, 3.0, 0.2, 0.1),
         (3.2, 4.3, 3.5, 0.1, 0.0), (5.5, 4.6, 3.8, -0.2, 0.0), (5.9, 4.0, 3.3, -0.2, 0.0), (9.0, 4.2, 3.4, -0.5, 0.2),
         (9.4, 3.5, 2.9, -0.5, 0.2), (12.5, 3.6, 3.0, -0.9, 0.3), (15.0, 3.0, 2.6, -1.2, 0.3), (15.3, 2.5, 2.2, -1.2, 0.3),
         (18.0, 2.6, 2.2, -1.6, 0.4), (20.0, 1.9, 1.7, -2.2, 0.4), (21.5, 1.0, 1.0, -2.5, 0.4)]
HORN = [(14.0, 2.2, 1.9, 0.9, 0.2), (15.6, 2.0, 1.8, 1.0, 0.2), (17.5, 1.7, 1.5, 1.4, 0.1), (19.0, 1.1, 1.0, 1.7, 0.0)]
SPUR = [(-4.5, 2.6, 2.2, 4.8, -1.0), (0.5, 2.2, 1.9, 4.7, -1.0), (3.5, 2.0, 1.7, 4.4, -0.8), (6.5, 1.6, 1.4, 3.9, -0.6),
        (9.0, 1.0, 0.9, 3.5, -0.4)]
FOOT_A = [(-4.5, 2.4, 2.0, -4.0, 2.6), (0.3, 2.0, 1.7, -4.0, 2.6), (1.4, 1.2, 1.0, -3.8, 2.5)]
FOOT_B = [(-4.5, 2.2, 1.9, 1.6, -3.2), (0.4, 1.8, 1.5, 1.6, -3.2), (1.7, 1.0, 0.9, 1.5, -3.0)]
STACK_BITES = [(0.0, 2.0, 0.10, 0.20, 0.12), (5.0, 9.6, 0.62, 0.12, 0.22), (12.0, 16.0, 0.30, 0.10, 0.25)]


def seastack(a, lod):
    R = Rock(tide=0.9, turf=14.0, lichen=11.0)
    if lod == 0:
        crag(R, STACK, 10, 5, 0.07, STACK_BITES, apex=(-0.1, 22.0, 0.0))
        crag(R, HORN, 6, 9, 0.08, apex=(0.2, 19.8, 0.0))
        crag(R, SPUR, 7, 13, 0.08, [(2.0, 7.0, 0.55, 0.15, 0.25)], apex=(-0.1, 10.2, 0.0))
        crag(R, FOOT_A, 5, 17, 0.10, tilt=(0.06, -0.04))
        crag(R, FOOT_B, 5, 19, 0.10, tilt=(-0.05, 0.05))
    else:
        crag(R, pick(STACK, (0, 2, 4, 6, 9, 12, 14)), 6, 5, 0.05, STACK_BITES, apex=(-0.1, 22.0, 0.0))
        crag(R, pick(HORN, (0, 3)), 4, 9, 0.05, apex=(0.2, 19.8, 0.0))
        crag(R, pick(SPUR, (0, 1, 3, 4)), 4, 13, 0.05, apex=(-0.1, 10.2, 0.0))
        crag(R, pick(FOOT_A, (0, 2)), 4, 17, 0.06)
    R.send(a)


# ----------------------------------------------------------------------------
# seaarch · x -15.4..15.0, z -6.5..6.5, base -4.0, top 16.0 · the window runs through along Z
# Clear opening: x -3.9..3.9 (7.8 m) from y=0 up to at least 6.6 m under the lintel; the feet stand about 8.5 m apart.
# ----------------------------------------------------------------------------
# One outcrop with a hole worn through it, not posts and a beam: two massifs that flare at the foot on both the sea
# and the window side, and a deep crown of rock as thick as the massifs that rides high over the left, sags to the
# right and is cut underneath into facets. A wedge hangs from the crown inside the window (its point stays above
# 6.6 m), a fin leans off the left crown and a tooth stands on the right shoulder.
LEFT = [(-4.0, 6.0, 6.2, -9.0, 0.0), (-0.5, 5.3, 6.0, -9.2, 0.0), (0.9, 5.0, 5.4, -9.5, 0.1), (2.4, 4.6, 5.3, -9.7, 0.1),
        (5.0, 4.9, 5.6, -9.9, -0.2), (5.5, 4.4, 5.2, -10.0, -0.2), (8.5, 5.0, 5.4, -10.0, 0.0), (11.5, 5.2, 5.2, -10.2, 0.2),
        (12.0, 4.6, 4.7, -10.3, 0.2), (14.2, 4.0, 4.0, -10.4, 0.4), (15.3, 2.4, 2.6, -10.0, 0.5)]
RIGHT = [(-4.0, 5.2, 5.4, 8.6, 0.0), (-0.5, 4.6, 5.0, 8.4, 0.0), (0.9, 3.9, 4.4, 8.3, 0.2), (2.5, 3.6, 4.2, 8.4, 0.1),
         (5.0, 4.0, 4.4, 8.3, 0.0), (5.5, 3.5, 4.0, 8.3, 0.0), (8.0, 3.9, 4.0, 8.0, -0.2), (10.2, 3.2, 3.2, 8.2, -0.2),
         (11.6, 1.8, 2.0, 8.6, -0.2)]
LINTEL = [(-12.0, 12.0, 3.5, 5.0, 0.0), (-8.0, 12.2, 3.6, 5.0, 0.1), (-4.5, 12.4, 3.0, 4.8, 0.2), (-2.0, 12.6, 2.5, 4.4, 0.3),
          (0.5, 11.0, 2.5, 4.2, 0.1), (2.5, 9.6, 2.5, 4.2, -0.1), (4.2, 8.6, 2.5, 4.4, -0.2), (6.5, 8.2, 3.0, 4.6, -0.3),
          (10.0, 7.6, 2.8, 4.2, -0.2)]
WEDGE = [(6.7, 0.25, 0.40, 1.1, 0.3), (8.0, 1.00, 1.60, 1.2, 0.2), (9.8, 1.30, 2.00, 1.3, 0.2)]
FIN = [(12.5, 1.6, 1.4, -13.0, -1.0), (14.4, 1.1, 1.0, -13.4, -1.1)]
TOOTH = [(8.6, 1.5, 1.7, 4.8, 1.2), (10.8, 0.9, 1.0, 4.5, 1.3)]
BUTT = [(-4.0, 2.6, 2.4, -12.8, 2.8), (0.6, 2.2, 2.0, -12.7, 2.6), (3.5, 2.0, 1.8, -12.5, 2.4), (6.5, 1.5, 1.4, -12.2, 2.1),
        (8.6, 0.8, 0.8, -12.0, 1.9)]
STUMP = [(-4.0, 2.4, 2.2, 12.6, -1.5), (0.5, 2.0, 1.8, 12.6, -1.4), (2.5, 1.7, 1.5, 12.4, -1.2), (4.2, 1.0, 0.9, 12.2, -1.0)]
FALLEN = [[(-4.0, 1.5, 1.2, -6.6, 5.2), (0.2, 1.3, 1.0, -6.6, 5.2), (1.5, 0.8, 0.7, -6.5, 5.1)],
          [(-4.0, 1.6, 1.2, 5.6, -5.1), (0.3, 1.3, 1.0, 5.6, -5.1), (1.8, 0.8, 0.6, 5.5, -5.0)],
          [(-4.0, 1.4, 1.1, -8.4, -5.4), (0.2, 1.2, 0.9, -8.4, -5.4), (1.2, 0.7, 0.6, -8.3, -5.3)]]
LEFT_BITES = [(8.0, 12.5, 0.50, 0.14, 0.20), (0.0, 2.4, 0.25, 0.18, 0.10)]
RIGHT_BITES = [(4.5, 8.5, 0.80, 0.14, 0.24)]


def seaarch(a, lod):
    R = Rock(tide=0.9, turf=12.5, lichen=8.5)
    # the strata dip one way in the left massif and the other way in the right, so the ledges lean and fold
    dl, dr = (0.05, 0.02), (-0.07, 0.03)
    if lod == 0:
        crag(R, LEFT, 10, 31, 0.05, LEFT_BITES, apex=(0.3, 16.0, 0.0), tilt=dl)
        crag(R, RIGHT, 8, 37, 0.05, RIGHT_BITES, apex=(0.3, 12.4, 0.0), tilt=dr)
        span(R, LINTEL, 8, 41, 0.06)
        crag(R, WEDGE, 5, 59, 0.08)
        crag(R, FIN, 5, 61, 0.08, apex=(-0.3, 15.6, -0.1))
        crag(R, TOOTH, 5, 67, 0.08, apex=(-0.2, 12.2, 0.1))
        crag(R, BUTT, 6, 43, 0.08, apex=(0.0, 9.4, 0.0))
        crag(R, STUMP, 6, 47, 0.08, apex=(0.0, 4.9, 0.0))
        for i, f in enumerate(FALLEN):
            crag(R, f, 5, 53 + i, 0.10, tilt=(0.05, 0.04) if i % 2 else (-0.06, 0.03))
    else:
        crag(R, pick(LEFT, (0, 2, 4, 7, 10)), 6, 31, 0.04, LEFT_BITES, apex=(0.3, 16.0, 0.0), tilt=dl)
        crag(R, pick(RIGHT, (0, 2, 4, 6, 8)), 5, 37, 0.04, RIGHT_BITES, apex=(0.3, 12.4, 0.0), tilt=dr)
        span(R, pick(LINTEL, (0, 2, 4, 6, 8)), 5, 41, 0.04)
        crag(R, pick(WEDGE, (0, 2)), 3, 59, 0.05)
        crag(R, pick(BUTT, (0, 1, 3, 4)), 4, 43, 0.05, apex=(0.0, 9.4, 0.0))
        crag(R, pick(STUMP, (0, 1, 3)), 4, 47, 0.05, apex=(0.0, 4.9, 0.0))
        for i in (0, 1):
            crag(R, pick(FALLEN[i], (0, 2)), 4, 53 + i, 0.06)
    R.send(a)


# ----------------------------------------------------------------------------
# bluff · a section of sea cliff · x -11.5..11.5, flat back at z = -5 (set into the headland), front to z = 7,
# base -4, 24 high at the -X end falling to about 12.5 at the +X end
# The face is not a stack of rings: it is a broken sheet of facets hung on eleven uneven columns, each with its own
# height, so every bed dips and steps from one column to the next. Lower third: a sloping apron. Above: steep faces
# set back in turns, with two beds that jut out as overhangs. Buttresses, flag ledges and fallen slabs stand on it.
# ----------------------------------------------------------------------------
BX = [-11.5, -9.3, -7.6, -5.0, -3.1, -0.6, 1.4, 4.0, 6.3, 8.8, 11.5]
BH = [24.0, 23.0, 20.5, 21.5, 17.5, 18.5, 15.0, 16.0, 13.0, 13.8, 12.5]
BSET = [0.0, 0.9, -0.4, 1.4, 0.2, 1.1, -0.3, 0.8, 1.5, 0.3, 0.0]                              # how far each column stands back
BROWS = [(0.0, 7.0), (0.17, 6.0), (0.25, 3.2), (0.27, 2.6), (0.45, 1.8), (0.48, 2.7), (0.68, 1.2), (0.71, 2.0), (0.90, 0.2),
         (1.0, -0.8)]                                                                         # height fraction, depth z of the face
BUTTS = [([(-4.0, 2.6, 2.4, -8.6, 3.6), (2.0, 2.2, 2.0, -8.7, 3.2), (7.0, 2.0, 1.8, -8.9, 2.6), (12.0, 1.6, 1.5, -9.1, 2.0),
           (16.0, 1.0, 1.0, -9.3, 1.4)], 17.5, (0.06, 0.03)),
         ([(-4.0, 2.4, 2.2, 0.6, 4.2), (1.5, 2.0, 1.8, 0.6, 3.8), (5.5, 1.7, 1.5, 0.4, 3.2), (9.0, 1.1, 1.0, 0.2, 2.6)], 10.4, (-0.07, 0.04)),
         ([(-4.0, 2.2, 2.0, 7.4, 4.0), (1.2, 1.8, 1.6, 7.4, 3.6), (4.5, 1.3, 1.2, 7.2, 3.0), (6.6, 0.7, 0.7, 7.1, 2.6)], 7.6, (0.08, -0.03))]
FLAGS = [([(10.0, 2.6, 1.8, -4.5, 1.6), (10.5, 2.8, 2.0, -4.5, 1.8)], (0.05, -0.04)),
         ([(15.5, 2.2, 1.6, -9.5, 0.8), (15.95, 2.4, 1.8, -9.5, 1.0)], (-0.06, 0.03)),
         ([(6.0, 2.4, 1.7, 4.6, 2.2), (6.45, 2.6, 1.9, 4.6, 2.4)], (0.07, 0.02))]
SLIDES = [([(1.0, 1.6, 0.5, -2.5, 5.6), (1.6, 1.5, 0.45, -2.5, 5.6)], (0.9, 0.0)),
          ([(0.8, 1.5, 0.5, 3.4, 5.8), (1.35, 1.4, 0.45, 3.4, 5.8)], (-0.7, 0.15)),
          ([(0.6, 1.3, 0.45, 9.4, 5.2), (1.1, 1.2, 0.4, 9.4, 5.2)], (0.6, -0.2))]


def bluff(a, lod):
    R = Rock(tide=0.9, turf=15.0, lichen=9.0)
    rnd = rng(83)
    cols = list(range(11)) if lod == 0 else [0, 2, 3, 5, 7, 8, 10]
    rows = BROWS if lod == 0 else [BROWS[i] for i in (0, 2, 4, 5, 8, 9)]
    nx, ny = len(cols), len(rows)
    back, base = -5.0, -4.0
    # the face: one point per column and bed, pushed about so that no edge is vertical and no bed is level
    grid = []
    for ci, c in enumerate(cols):
        edge = ci in (0, nx - 1)
        col = []
        for ri, (t, z) in enumerate(rows):
            y = base + (BH[c] + 4.0) * t
            if 0 < ri < ny - 1:
                y += 0.5 * (rnd() - 0.5)
            zz = z - (BSET[c] * min(1.0, t * 4.0)) + (0.0 if ri == 0 else 0.7 * (rnd() - 0.5))
            x = BX[c] + (0.0 if edge else 0.5 * (rnd() - 0.5))
            col.append((x, y, min(zz, 7.0)))
        grid.append(col)
    for ci in range(nx - 1):
        g0, g1 = grid[ci], grid[ci + 1]
        for ri in range(ny - 1):
            R.tri(g0[ri], g1[ri], g1[ri + 1])
            R.tri(g0[ri], g1[ri + 1], g0[ri + 1])
        # top back to the headland, the flat back, the buried underside
        t0, t1 = g0[-1], g1[-1]
        k0, k1 = (t0[0], t0[1], back), (t1[0], t1[1], back)
        b0, b1 = (g0[0][0], base, back), (g1[0][0], base, back)
        R.tri(t0, t1, k1)
        R.tri(t0, k1, k0)
        R.tri(b1, b0, k0)
        R.tri(b1, k0, k1)
        R.tri(g1[0], g0[0], b0)
        R.tri(g1[0], b0, b1)
    for col, left in ((grid[0], True), (grid[-1], False)):                                    # the two cut ends
        for ri in range(ny - 1):
            f0, f1 = col[ri], col[ri + 1]
            k0, k1 = (f0[0], f0[1], back), (f1[0], f1[1], back)
            if left:
                R.tri(k0, f0, f1)
                R.tri(k0, f1, k1)
            else:
                R.tri(f0, k0, k1)
                R.tri(f0, k1, f1)
    # buttresses leaning on the face, heavy flag ledges jutting from it, slabs that have slid onto the apron
    if lod == 0:
        for i, (lv, top, dip) in enumerate(BUTTS):
            crag(R, lv, 6, 89 + i, 0.08, apex=(0.0, top, 0.0), tilt=dip)
        for i, (lv, dip) in enumerate(FLAGS):
            crag(R, lv, 5, 97 + i, 0.10, tilt=dip)
        for i, (lv, dip) in enumerate(SLIDES):
            crag(R, lv, 4, 103 + i, 0.10, tilt=dip)
    else:
        for i, (lv, top, dip) in enumerate(BUTTS[:2]):
            crag(R, pick(lv, (0, 2, len(lv) - 1)), 4, 89 + i, 0.05, apex=(0.0, top, 0.0), tilt=dip)
        crag(R, FLAGS[0][0], 4, 97, 0.06, tilt=FLAGS[0][1])
        for i, (lv, dip) in enumerate(SLIDES[:1]):
            crag(R, lv, 4, 103 + i, 0.06, tilt=dip)
    R.send(a)


# ----------------------------------------------------------------------------
# skerry · x -5.6..5.3, z -3.4..3.3, base -2.8, highest point 2.3 · three interlocked low slabs
# ----------------------------------------------------------------------------
SLAB_A = [(-2.8, 3.4, 2.6, -2.2, 0.3), (-0.6, 3.3, 2.5, -2.2, 0.3), (0.5, 2.9, 2.2, -2.1, 0.3), (1.5, 2.8, 2.1, -2.0, 0.2),
          (2.0, 2.0, 1.5, -1.8, 0.2)]
SLAB_B = [(-2.8, 2.8, 2.4, 2.4, 0.6), (-0.6, 2.7, 2.3, 2.4, 0.6), (0.5, 2.3, 2.0, 2.4, 0.6), (1.1, 2.2, 1.9, 2.5, 0.6),
          (1.5, 1.5, 1.3, 2.6, 0.6)]
SLAB_C = [(-2.8, 2.0, 1.3, 0.3, -2.0), (-0.5, 1.9, 1.2, 0.3, -2.0), (0.5, 1.6, 1.0, 0.3, -2.0), (0.9, 1.0, 0.6, 0.4, -1.9)]


def skerry(a, lod):
    R = Rock(tide=0.55)
    if lod == 0:
        crag(R, SLAB_A, 8, 61, 0.07, [(0.2, 2.2, 0.05, 0.12, 0.22)], tilt=(0.07, -0.03))
        crag(R, SLAB_B, 7, 67, 0.07, [(0.2, 1.6, 0.55, 0.12, 0.20)], tilt=(-0.06, 0.04))
        crag(R, SLAB_C, 6, 71, 0.08, tilt=(0.03, 0.08))
    else:
        crag(R, pick(SLAB_A, (0, 2, 4)), 5, 61, 0.05, tilt=(0.07, -0.03))
        crag(R, pick(SLAB_B, (0, 4)), 4, 67, 0.05, tilt=(-0.06, 0.04))
        crag(R, pick(SLAB_C, (0, 3)), 3, 71, 0.05, tilt=(0.03, 0.08))
    R.send(a)


MODELS = [('seastack', seastack), ('seaarch', seaarch), ('skerry', skerry), ('bluff', bluff)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
