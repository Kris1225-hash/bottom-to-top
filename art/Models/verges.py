"""Bottom to Top · group 8 · skyline and verges: oak, elm, pine, spruce, gorse, heather, outcrop.

Game axes: +Y up, ground at y=0, one static 'body' each. No alpha: every form
is a closed faceted solid, and every facet is coloured by which way it faces so
the crowns read as planes of light, mid tone and shade from any side.
  foliage ('leaf'):  'trim' sunlit tops, 'wall' mid greens, 'door' shaded undersides
  bark ('matte'):    'stone'
  flowers ('leaf'):  'accent'
  rock ('stone'):    'trim' lit tops, 'stone' faces, 'door' shadowed faces
"""
from math import cos, sin, sqrt, tau

RUSSET, LICHEN = 0xAD5F3A, 0xA9A24E
BARK = ('stone', 'matte')


# ----------------------------------------------------------------------------
# helpers: a triangle builder that faces every triangle away from its solid's centre
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(u, v):
    return (u[1]*v[2] - u[2]*v[1], u[2]*v[0] - u[0]*v[2], u[0]*v[1] - u[1]*v[0])


def unit(v):
    l = sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2]) or 1.0
    return (v[0]/l, v[1]/l, v[2]/l)


def rng(seed):
    state = [seed * 7919 + 17]
    def f():
        state[0] = (state[0] * 1103515245 + 12345) & 0x7fffffff
        return state[0] / 0x7fffffff
    return f


def leaf_key(n):
    if n[1] < -0.15:
        return ('door', 'leaf')
    if n[1] * 0.9 + (n[0] + n[2]) * 0.25 > 0.62:
        return ('trim', 'leaf')
    if n[1] < 0.3 and n[0] + n[2] < -0.7:
        return ('door', 'leaf')
    return ('wall', 'leaf')


def rock_key(n):
    if n[1] > 0.55:
        return ('trim', 'stone')
    if n[1] < 0.1 and n[0] + n[2] < -0.2:
        return ('door', 'stone')
    return ('stone', 'stone')


class Builder:
    def __init__(self):
        self.verts, self.groups = [], {}

    def tri(self, p, q, r, centre, key):
        """key is (colour, material) or a function of the outward normal."""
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

    def quad(self, p, q, r, s, centre, key):
        self.tri(p, q, r, centre, key)
        self.tri(p, r, s, centre, key)

    def send(self, a):
        for (col, mat), faces in self.groups.items():
            used = sorted({i for f in faces for i in f})
            m = {i: n for n, i in enumerate(used)}
            a.mesh([self.verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def limb(B, path, n, key=BARK, twist=0.4):
    """Tapering trunk or branch through (x, y, z, radius) points, n sides, no caps."""
    rings = []
    for i, (x, y, z, r) in enumerate(path):
        rings.append([(x + r*cos(tau*j/n + i*twist), y, z + r*sin(tau*j/n + i*twist)) for j in range(n)])
    for i in range(len(path) - 1):
        c = tuple((path[i][k] + path[i + 1][k]) / 2 for k in range(3))
        for j in range(n):
            k = (j + 1) % n
            B.quad(rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j], c, key)


def clump(B, c, r, h, k, rnd, rings=2, key=leaf_key, drop=0.45, lean=(0.0, 0.0), root=None):
    """Closed faceted foliage mass: apex, one or two irregular rings, a low point underneath.
    2k triangles with one ring, 4k with two."""
    cx, cy, cz = c
    ph = rnd() * tau
    ang = [ph + tau * (i + 0.5 * (rnd() - 0.5)) / k for i in range(k)]
    low = [(cx + r*(0.78 + 0.24*rnd())*cos(t), cy - h*0.08 + h*0.14*(rnd() - 0.5), cz + r*(0.78 + 0.24*rnd())*sin(t)) for t in ang]
    top = (cx + lean[0] + r*0.2*(rnd() - 0.5), cy + h*0.55, cz + lean[1] + r*0.2*(rnd() - 0.5))
    bot = (cx, cy - h*drop if root is None else root, cz)       # root sinks a shrub's underside below ground
    if rings == 2:
        up = [(cx + lean[0]*0.6 + r*(0.50 + 0.2*rnd())*cos(t + 0.3), cy + h*(0.24 + 0.1*rnd()), cz + lean[1]*0.6 + r*(0.50 + 0.2*rnd())*sin(t + 0.3))
              for t in ang]
    for i in range(k):
        j = (i + 1) % k
        if rings == 2:
            B.tri(top, up[i], up[j], c, key)
            B.tri(up[i], up[j], low[j], c, key)
            B.tri(up[i], low[j], low[i], c, key)
        else:
            B.tri(top, low[i], low[j], c, key)
        B.tri(bot, low[i], low[j], c, key)


# ----------------------------------------------------------------------------
# trees: 10 m templates, trunk about 0.53 across at the ground and running to y=-0.75,
# centre line on the origin up to 1.8 m, all foliage and branch tips above 2.3 m.
# Each spec lists, per detail level: trunk sides, trunk path, branches, clumps (centre, radius, height, k, rings).
# ----------------------------------------------------------------------------
# Every foliage mass has wood running into it or its centre inside a neighbouring mass, at every level.
# oak: heavy crooked bole, five limbs, low rounded spreading crown of uneven overlapping lobes
OAK = [
    dict(n=6, trunk=[(0, -0.75, 0, 0.33), (0, 0, 0, 0.29), (0, 1.8, 0, 0.27), (0.2, 2.8, -0.1, 0.25)],
         branches=[[(0.2, 2.8, -0.1, 0.17), (1.5, 4.2, 0.4, 0.12), (2.3, 5.3, 0.6, 0.07)],
                   [(0.2, 2.8, -0.1, 0.18), (-1.4, 4.0, -0.5, 0.13), (-2.2, 5.4, -0.7, 0.07)],
                   [(0.2, 2.8, -0.1, 0.16), (0.1, 4.4, -1.3, 0.12), (0.3, 5.9, -1.9, 0.06)],
                   [(0.2, 2.8, -0.1, 0.16), (0.2, 4.7, 1.0, 0.12), (0.6, 6.0, 1.7, 0.06)],
                   [(0.2, 2.8, -0.1, 0.18), (0.0, 5.2, 0.1, 0.13), (-0.1, 7.4, 0.2, 0.07)]],
         clumps=[((2.2, 5.6, 0.6), 1.35, 2.0, 4, 2), ((-2.1, 5.7, -0.7), 1.40, 2.1, 4, 2), ((0.3, 6.2, -1.9), 1.45, 2.0, 4, 2),
                 ((0.6, 6.3, 1.7), 1.40, 2.0, 4, 2), ((0.0, 8.2, 0.2), 1.90, 3.1, 5, 2), ((1.2, 7.2, -0.7), 1.35, 1.8, 4, 2),
                 ((-1.1, 7.3, 0.8), 1.35, 1.8, 4, 2), ((-0.9, 6.2, -1.8), 1.20, 1.7, 4, 2), ((1.6, 6.1, 1.6), 1.15, 1.6, 4, 2),
                 ((2.72, 5.3, -0.2), 0.70, 1.0, 4, 1), ((-2.72, 5.4, 0.1), 0.70, 1.0, 4, 1)]),
    dict(n=4, trunk=[(0, -0.75, 0, 0.33), (0, 1.8, 0, 0.27), (0.2, 2.8, -0.1, 0.25)],
         branches=[[(0.2, 2.8, -0.1, 0.17), (2.0, 5.4, 0.6, 0.08)], [(0.2, 2.8, -0.1, 0.18), (-1.9, 5.5, -0.6, 0.08)],
                   [(0.2, 2.8, -0.1, 0.18), (0.0, 7.2, 0.1, 0.08)]],
         clumps=[((1.9, 5.8, 0.7), 1.80, 2.4, 4, 1), ((-1.9, 5.9, -0.5), 1.80, 2.4, 4, 1), ((0.2, 6.3, -1.1), 2.00, 2.2, 4, 1),
                 ((0.3, 6.4, 1.2), 1.90, 2.2, 4, 1), ((0.0, 8.1, 0.2), 1.90, 3.2, 4, 1)]),
    dict(n=3, trunk=[(0, -0.75, 0, 0.33), (0, 1.8, 0, 0.27), (0.15, 5.6, 0, 0.14)],
         branches=[], clumps=[((0.1, 6.1, 0.0), 3.30, 3.4, 5, 1), ((0.0, 8.1, 0.2), 2.00, 3.4, 4, 1)]),
]

# elm: slimmer bole forking at 3.6 m into a full upright fan of tall lobes
ELM = [
    dict(n=5, trunk=[(0, -0.75, 0, 0.29), (0, 0, 0, 0.265), (0, 1.8, 0, 0.21), (0.2, 3.6, 0.05, 0.18)],
         branches=[[(0.2, 3.6, 0.05, 0.12), (-0.9, 5.4, -0.2, 0.10), (-1.5, 6.9, -0.4, 0.05)],
                   [(0.2, 3.6, 0.05, 0.13), (0.5, 5.6, 0.3, 0.11), (0.45, 8.3, 0.5, 0.06)],
                   [(0.2, 3.6, 0.05, 0.12), (1.2, 5.2, 0.1, 0.10), (1.9, 6.8, 0.3, 0.05)],
                   [(0.2, 3.6, 0.05, 0.11), (0.1, 5.4, -0.8, 0.09), (0.0, 7.2, -1.3, 0.05)]],
         clumps=[((-1.5, 7.3, -0.4), 1.15, 2.2, 4, 2), ((1.85, 7.2, 0.3), 1.05, 2.1, 4, 2), ((0.0, 7.6, -1.3), 1.15, 2.2, 4, 2),
                 ((0.5, 8.7, 0.5), 1.45, 2.35, 5, 2), ((-0.5, 8.2, 0.3), 1.20, 2.0, 4, 2), ((1.2, 8.1, -0.4), 1.10, 1.9, 4, 2),
                 ((0.4, 6.8, 0.6), 1.00, 1.6, 4, 2), ((-1.1, 6.3, 0.2), 0.95, 1.5, 4, 2), ((0.6, 6.5, -0.9), 0.95, 1.5, 4, 2),
                 ((-2.2, 6.9, -0.5), 0.70, 1.1, 4, 1), ((2.2, 6.8, 0.2), 0.65, 1.0, 4, 1)]),
    dict(n=4, trunk=[(0, -0.75, 0, 0.29), (0, 1.8, 0, 0.21), (0.2, 3.6, 0.05, 0.18), (0.45, 7.9, 0.4, 0.07)],
         branches=[[(0.2, 3.6, 0.05, 0.12), (-1.4, 6.8, -0.4, 0.06)], [(0.2, 3.6, 0.05, 0.12), (1.8, 6.7, 0.3, 0.06)]],
         clumps=[((-1.5, 7.2, -0.4), 1.40, 2.4, 4, 1), ((1.7, 7.1, 0.3), 1.25, 2.3, 4, 1), ((0.2, 7.4, -0.6), 1.80, 2.3, 4, 1),
                 ((0.5, 8.6, 0.4), 1.50, 2.6, 4, 1), ((0.2, 6.7, 0.9), 1.20, 1.8, 4, 1)]),
    dict(n=3, trunk=[(0, -0.75, 0, 0.29), (0, 1.8, 0, 0.21), (0.4, 6.6, 0.2, 0.12)],
         branches=[], clumps=[((0.1, 7.0, 0.0), 2.75, 2.6, 5, 1), ((0.6, 8.7, 0.4), 1.70, 2.35, 4, 1)]),
]

# pine: a little crook in a copper upper trunk, three tiers of boughs spread on both axes, narrowing to the top.
# Each bough has its own branch running to its centre; the far levels stack overlapping masses for a clear taper.
PINE = [
    dict(n=5, trunk=[(0, -0.75, 0, 0.30), (0, 0, 0, 0.265), (0, 1.8, 0, 0.22), (0.15, 3.6, 0, 0.19)],
         upper=[(0.15, 3.6, 0, 0.19), (0.45, 5.6, 0.1, 0.15), (0.3, 7.4, 0.0, 0.11), (0.5, 9.2, 0.1, 0.05)],
         branches=[[(0.36, 4.8, 0.07, 0.07), (1.10, 5.0, 0.3, 0.03)], [(0.36, 4.7, 0.07, 0.07), (-1.05, 4.9, -0.85, 0.03)],
                   [(0.36, 4.9, 0.07, 0.06), (-0.3, 5.1, 1.1, 0.03)], [(0.38, 6.3, 0.05, 0.06), (1.15, 6.5, -0.65, 0.03)],
                   [(0.38, 6.2, 0.05, 0.06), (-0.75, 6.4, 0.5, 0.03)], [(0.35, 7.75, 0.03, 0.05), (0.9, 7.9, 0.4, 0.02)],
                   [(0.35, 7.8, 0.03, 0.05), (-0.35, 8.0, -0.4, 0.02)], [(0.2, 4.0, 0, 0.06), (-0.8, 4.4, 0.3, 0.02)]],
         clumps=[((1.15, 5.0, 0.3), 1.00, 0.9, 4, 2), ((-1.1, 4.9, -0.9), 0.95, 0.85, 4, 2), ((-0.3, 5.1, 1.2), 0.90, 0.8, 4, 2),
                 ((1.2, 6.5, -0.7), 0.95, 0.9, 4, 2), ((-0.8, 6.4, 0.5), 0.95, 0.85, 4, 2), ((0.95, 7.9, 0.4), 0.75, 0.85, 4, 2),
                 ((-0.35, 8.0, -0.45), 0.75, 0.8, 4, 2), ((0.5, 9.2, 0.1), 0.85, 1.4, 5, 2)]),
    dict(n=3, trunk=[(0, -0.75, 0, 0.30), (0, 1.8, 0, 0.22), (0.15, 3.6, 0, 0.19)],
         upper=[(0.15, 3.6, 0, 0.19), (0.4, 6.5, 0.05, 0.13), (0.5, 9.2, 0.1, 0.05)],
         branches=[],
         clumps=[((0.3, 5.0, 0.15), 1.85, 1.0, 5, 1), ((0.4, 6.5, -0.05), 1.50, 1.0, 5, 1), ((0.4, 7.9, 0.05), 1.10, 1.0, 4, 1),
                 ((0.5, 9.2, 0.1), 0.80, 1.4, 4, 1), ((-0.7, 5.1, -0.6), 0.90, 0.9, 4, 1), ((1.0, 6.6, -0.4), 0.80, 0.9, 4, 1)]),
    dict(n=3, drop=0.45, trunk=[(0, -0.75, 0, 0.30), (0.3, 5.6, 0.05, 0.14)],
         branches=[], clumps=[((0.4, 5.8, 0.1), 1.90, 2.2, 4, 1), ((0.45, 7.5, 0.0), 1.30, 2.0, 4, 1), ((0.5, 9.0, 0.1), 0.70, 1.8, 4, 1)]),
]


def spruce_key(n):
    """Darker reading for the plantation spruce: shade wins unless a facet looks well up into the light."""
    if n[1] < 0.05 or (n[0] + n[2] < 0 and n[1] < 0.6):
        return ('door', 'leaf')
    if n[1] * 0.9 + (n[0] + n[2]) * 0.25 > 0.78:
        return ('trim', 'leaf')
    return ('wall', 'leaf')


# spruce: short visible trunk, five overlapping skirts stepping off-centre into a lopsided cone, drooping bough ends
SPRUCE = [
    dict(n=4, drop=0.12, trunk=[(0, -0.75, 0, 0.26), (0, 0, 0, 0.24), (0.05, 3.4, 0, 0.16)], branches=[],
         clumps=[((0.15, 3.2, 0.0), 2.50, 3.6, 7, 1), ((-0.1, 4.7, 0.15), 2.05, 3.3, 6, 1), ((0.2, 6.1, -0.1), 1.60, 3.0, 6, 1),
                 ((0.05, 7.4, 0.1), 1.15, 2.8, 5, 1), ((0.15, 8.5, 0.0), 0.75, 2.7, 5, 1),
                 ((1.7, 3.3, 0.7), 0.70, 0.9, 4, 1), ((-1.4, 3.3, -0.7), 0.75, 0.9, 4, 1), ((1.0, 4.8, -0.9), 0.60, 0.8, 4, 1),
                 ((-1.2, 4.8, 0.9), 0.60, 0.8, 4, 1), ((1.0, 6.2, 0.7), 0.50, 0.7, 4, 1), ((-0.9, 6.3, -0.6), 0.50, 0.7, 4, 1)]),
    dict(n=3, drop=0.12, trunk=[(0, -0.75, 0, 0.26), (0.05, 3.4, 0, 0.16)], branches=[],
         clumps=[((0.15, 3.2, 0.0), 2.50, 3.9, 5, 1), ((0.0, 5.0, 0.1), 1.90, 4.0, 5, 1), ((0.15, 6.8, 0.0), 1.30, 3.6, 5, 1),
                 ((0.15, 8.4, 0.0), 0.80, 2.9, 5, 1), ((1.7, 3.3, 0.7), 0.70, 0.9, 4, 1)]),
    dict(n=3, drop=0.12, trunk=[(0, -0.75, 0, 0.26), (0.05, 3.6, 0, 0.16)], branches=[],
         clumps=[((0.1, 3.6, 0.0), 2.40, 5.6, 4, 1), ((0.1, 6.3, 0.0), 1.50, 6.7, 4, 1)]),
]


def tree(a, lod, spec, seed, upper_key=BARK, drop=0.45, key=leaf_key):
    S = spec[lod]
    B = Builder()
    rnd = rng(seed)                                          # same seed at every level keeps the crowns alike
    limb(B, S['trunk'], S['n'])
    if 'upper' in S:
        limb(B, S['upper'], S['n'], upper_key)
    for br in S['branches']:
        limb(B, br, 3)
    for c, r, h, k, rings in S['clumps']:
        clump(B, c, r, h, k, rnd, rings, key=key, drop=S.get('drop', drop))
    B.send(a)


def spruce(a, lod):
    tree(a, lod, SPRUCE, 59, key=spruce_key)


def oak(a, lod):
    tree(a, lod, OAK, 11)


def elm(a, lod):
    tree(a, lod, ELM, 23)


def pine(a, lod):
    tree(a, lod, PINE, 37, (RUSSET, 'matte'), drop=0.30)


# ----------------------------------------------------------------------------
# shrubs
# ----------------------------------------------------------------------------
def flower(B, p, n, size, key=('accent', 'leaf')):
    """A small diamond of blossom lying against a surface whose outward direction is n."""
    n = unit(n)
    u = unit(cross(n, (0.0, 1.0, 0.0)) if abs(n[1]) < 0.95 else (1.0, 0.0, 0.0))
    v = cross(u, n)
    q = (p[0] + n[0]*0.03, p[1] + n[1]*0.03, p[2] + n[2]*0.03)
    pts = [(q[0] + s*u[0]*size + t*v[0]*size, q[1] + s*u[1]*size + t*v[1]*size, q[2] + s*u[2]*size + t*v[2]*size)
           for s, t in ((1, 0), (0, 1), (-1, 0), (0, -1))]
    inside = (p[0] - n[0], p[1] - n[1], p[2] - n[2])
    B.quad(pts[0], pts[1], pts[2], pts[3], inside, key)


def cup(B, p, axis, length, rad, key, n=3, gap=False):
    """Small open flower: n triangles flaring from the apex p (which sits on a stem's centre line)
    out along axis to a rim of radius rad. Nothing floats: every triangle starts at p.
    gap leaves one side of the rim open, for a cheaper two-petal bell."""
    axis = unit(axis)
    u = unit(cross(axis, (0.0, 1.0, 0.0)) if abs(axis[1]) < 0.95 else (1.0, 0.0, 0.0))
    v = cross(axis, u)
    c = (p[0] + axis[0]*length, p[1] + axis[1]*length, p[2] + axis[2]*length)
    rim = [(c[0] + rad*(u[0]*cos(tau*i/n) + v[0]*sin(tau*i/n)), c[1] + rad*(u[1]*cos(tau*i/n) + v[1]*sin(tau*i/n)),
            c[2] + rad*(u[2]*cos(tau*i/n) + v[2]*sin(tau*i/n))) for i in range(n)]
    for i in range(n - 1 if gap else n):
        B.tri(p, rim[i], rim[(i + 1) % n], c, key)


def spike(B, x, z, y0, y1, r, key, lean=(0.0, 0.0)):
    base = [(x + r*cos(tau*i/3 + x*7), y0, z + r*sin(tau*i/3 + x*7)) for i in range(3)]
    tip = (x + lean[0], y1, z + lean[1])
    for i in range(3):
        B.tri(base[i], base[(i + 1) % 3], tip, (x, y0, z), key)


# gorse · 1.75 wide, 0.88 tall, wind-shaped, roots sunk 0.2
def gorse(a, lod):
    B = Builder()
    rnd = rng(51)
    main, right, left = (0.05, 0.36, 0.0), (0.45, 0.27, 0.08), (-0.46, 0.25, -0.06)
    # a crooked brown trunk from the root, forking into the three masses; no wood shows outside the green
    limb(B, [(0.0, -0.20, 0.0, 0.055), (0.04, 0.10, 0.02, 0.045)] + ([(0.05, 0.30, 0.0, 0.03)] if lod == 0 else []), 3)
    if lod == 0:
        limb(B, [(0.04, 0.10, 0.02, 0.035), (0.42, 0.26, 0.08, 0.02)], 3)
        limb(B, [(0.04, 0.10, 0.02, 0.035), (-0.43, 0.24, -0.06, 0.02)], 3)
        masses = [(main, 0.62, 0.95, 5, 2), (right, 0.42, 0.65, 4, 2), (left, 0.40, 0.60, 4, 2),
                  ((0.12, 0.10, 0.36), 0.40, 0.42, 4, 1), ((-0.10, 0.10, -0.36), 0.40, 0.42, 4, 1)]     # low skirts thicken the base
    else:
        masses = [((0.02, 0.36, 0.0), 0.72, 0.95, 4, 1), ((0.42, 0.27, 0.08), 0.44, 0.65, 4, 1), ((-0.40, 0.18, -0.05), 0.42, 0.5, 4, 1)]
    for c, r, h, k, rings in masses:
        clump(B, c, r, h, k, rnd, rings, lean=(0.12, 0.03), root=-0.20)
    # flowers gathered in sprays of three near the tips, each tip finished with a short green spine
    sprays = [(main, 0.62, 0.95, (0.35, 0.85, 0.3)), (main, 0.62, 0.95, (-0.45, 0.8, -0.3)), (main, 0.62, 0.95, (0.1, 0.7, 0.75)),
              (right, 0.42, 0.65, (0.55, 0.75, 0.2)), (left, 0.40, 0.60, (-0.55, 0.75, 0.2))]
    sprays += [(main, 0.62, 0.95, (0.75, 0.55, -0.25))]
    green = ('wall', 'leaf')
    for c, r, h, d in (sprays if lod == 0 else sprays[:1]):
        # each spray is a green shoot rooted deep inside its mass; the flowers open off the shoot's own centre line
        d = unit(d)
        base = (c[0] + d[0]*r*0.30, c[1] + d[1]*h*0.22, c[2] + d[2]*r*0.30)
        tip = (c[0] + d[0]*r*0.82, c[1] + d[1]*h*0.56, c[2] + d[2]*r*0.82)
        axis = unit(sub(tip, base))
        if lod == 0:
            limb(B, [base + (0.035,), tip + (0.008,)], 3, green)
            for f, size in ((0.70, 0.050), (0.84, 0.045), (0.97, 0.038)):
                cup(B, mix(base, tip, f), axis, size * 0.7, size, ('accent', 'leaf'))
        else:
            cup(B, tip, (-axis[0], -axis[1], -axis[2]), 0.30, 0.05, green)                   # the shoot, as one green cone
            cup(B, mix(base, tip, 0.85), axis, 0.07, 0.10, ('accent', 'leaf'))
    B.send(a)


# heather · 1.28 across, 0.52 high: low woody tufts with sprigs of bell heather rising out of them, roots sunk 0.2
def heath_key(n):
    return ('door', 'leaf') if n[1] < 0.2 or n[0] + n[2] < -0.6 else ('wall', 'leaf')


SPRIGS = [(-0.34, 0.14, 0.44, -0.05, 0.03), (-0.14, -0.18, 0.52, 0.03, -0.04), (0.08, 0.22, 0.47, 0.04, 0.05),
          (0.30, -0.05, 0.40, 0.06, -0.02), (0.42, 0.20, 0.36, 0.05, 0.04), (-0.05, 0.40, 0.34, -0.03, 0.05)]


def heather(a, lod):
    B = Builder()
    rnd = rng(77)
    bell, leaf = ('accent', 'leaf'), ('wall', 'leaf')
    if lod == 1:
        # one soft tuft and three short sprigs in the same colour mix
        clump(B, (0.0, 0.08, 0.0), 0.60, 0.30, 4, rnd, 1, key=heath_key, root=-0.20)
        for x, z, h, lx, lz in SPRIGS[:3]:
            top = (x + lx, h, z + lz)
            limb(B, [(x, 0.06, z, 0.02), (top[0], top[1], top[2], 0.008)], 3)
            cup(B, mix((x, 0.06, z), top, 0.9), (lx * 8, -0.7, lz * 8), 0.07, 0.06, bell, 3, gap=True)   # a two-petal bell on the centre line
        B.send(a)
        return
    for c, r in (((-0.27, 0.08, 0.10), 0.36), ((0.27, 0.07, -0.12), 0.36), ((0.02, 0.07, 0.30), 0.32)):
        clump(B, c, r, 0.30, 4, rnd, 1, key=heath_key, root=-0.20)
    for i, (x, z, h, lx, lz) in enumerate(SPRIGS):
        foot, knee, top = (x, 0.06, z), (x + lx*0.4, h*0.55, z + lz*0.4), (x + lx, h, z + lz)
        limb(B, [foot + (0.014,), knee + (0.011,), top + (0.006,)], 3)                         # fine stepped stem
        for j, f in enumerate((0.34, 0.64, 0.92)):                                             # bells: apex on the stem axis, flaring out and down
            p = mix(knee, top, f)                                                              # the interpolated centre-line point itself
            t = tau * (i * 0.37 + j * 0.31)
            cup(B, p, (cos(t), -0.75, sin(t)), 0.045 - 0.004 * j, 0.026 - 0.003 * j, bell)
        pairs = [mix(foot, knee, 0.45), mix(foot, knee, 0.82), mix(knee, top, 0.14)]            # paired leaves climbing the stem
        for j, p in enumerate(pairs):
            t = tau * (i * 0.21 + j * 0.27)
            for s in (-1, 1):
                B.tri(p, (p[0] + s*0.065*cos(t), p[1] + 0.035, p[2] + s*0.065*sin(t)), (p[0], p[1] + 0.055, p[2]),
                      (p[0] - s*cos(t), p[1] - 1.0, p[2] - s*sin(t)), leaf)
    B.send(a)


# ----------------------------------------------------------------------------
# outcrop · three interlocked granite slabs · about 2.44 wide, 1.3 tall, base sunk 0.45
# ----------------------------------------------------------------------------
def mix(p, q, t):
    return tuple(p[i] + (q[i] - p[i]) * t for i in range(3))


def slab(B, base, plane, taper, chip=False, y0=-0.45):
    """Jointed block: base outline (x, z) x4, flat tilted top y = a + bx*x + bz*z, sides tapering in.
    chip cuts the first top corner away sharply."""
    cx, cz = sum(p[0] for p in base) / 4, sum(p[1] for p in base) / 4
    a0, bx, bz = plane
    b = [(x, y0, z) for x, z in base]
    t = []
    for x, z in base:
        tx, tz = cx + (x - cx) * (1 - taper), cz + (z - cz) * (1 - taper)
        t.append((tx, a0 + bx*tx + bz*tz, tz))
    c = (cx, y0 * 0.5, cz)
    key = rock_key
    if not chip:
        B.quad(t[0], t[1], t[2], t[3], c, key)
        sides = range(4)
    else:
        e1, e3, low = mix(t[0], t[1], 0.32), mix(t[0], t[3], 0.32), mix(t[0], b[0], 0.34)
        B.tri(e1, t[1], t[2], c, key)
        B.tri(e1, t[2], t[3], c, key)
        B.tri(e1, t[3], e3, c, key)
        B.tri(e1, e3, low, c, ('door', 'stone'))                                              # the fresh chipped face
        B.quad(b[0], b[1], t[1], e1, c, key)
        B.tri(b[0], e1, low, c, key)
        B.tri(b[3], b[0], low, c, key)
        B.tri(b[3], low, e3, c, key)
        B.tri(b[3], e3, t[3], c, key)
        sides = (1, 2)
    for i in sides:
        j = (i + 1) % 4
        B.quad(b[i], b[j], t[j], t[i], c, key)
    return t, c


def tent(B, base, p, q, y0=-0.45):
    """Middle-distance slab: two slopes meeting on the ridge p-q, closed at both ends."""
    b = [(x, y0, z) for x, z in base]
    c = (sum(v[0] for v in b) / 4, y0, sum(v[2] for v in b) / 4)
    B.quad(b[0], b[1], q, p, c, rock_key)
    B.quad(b[2], b[3], p, q, c, rock_key)
    B.tri(b[3], b[0], p, c, rock_key)
    B.tri(b[1], b[2], q, c, rock_key)


SLAB_A = [(-1.20, -0.50), (0.25, -0.65), (0.40, 0.45), (-1.05, 0.60)]
SLAB_B = [(0.10, -0.45), (1.22, -0.30), (1.15, 0.55), (0.20, 0.70)]
SLAB_C = [(-0.70, 0.35), (0.55, 0.40), (0.45, 0.95), (-0.60, 0.90)]
SLAB_D = [(0.45, -0.95), (1.10, -0.80), (1.00, -0.40), (0.45, -0.50)]


def outcrop(a, lod):
    B = Builder()
    if lod == 1:
        tent(B, SLAB_A, (-0.90, 0.95, 0.02), (0.22, 1.30, -0.10))
        tent(B, SLAB_B, (0.30, 0.74, 0.12), (1.00, 0.50, 0.12))
        tent(B, SLAB_C, (-0.50, 0.36, 0.62), (0.40, 0.46, 0.66))
        spike(B, -0.98, 0.78, -0.45, 0.26, 0.20, rock_key)
        B.send(a)
        return
    tA, cA = slab(B, SLAB_A, (1.12, 0.22, -0.18), 0.12, chip=True)
    tB, cB = slab(B, SLAB_B, (0.78, -0.26, 0.05), 0.10)
    tC, cC = slab(B, SLAB_C, (0.36, 0.08, 0.02), 0.15)
    slab(B, SLAB_D, (0.52, -0.20, 0.10), 0.14)
    spike(B, -0.98, 0.78, -0.45, 0.26, 0.20, rock_key)                                       # a split-off shard
    # seam across the big slab, a joint on the right-hand one, two lichen patches
    def lift(p, dy=0.015):
        return (p[0], p[1] + dy, p[2])
    up = (0.0, 9.0, 0.0)
    B.quad(lift(mix(tA[0], tA[1], 0.60)), lift(mix(tA[0], tA[1], 0.645)), lift(mix(tA[3], tA[2], 0.645)), lift(mix(tA[3], tA[2], 0.60)),
           (0, -9, 0), ('door', 'stone'))
    B.quad(lift(mix(tB[0], tB[3], 0.45)), lift(mix(tB[0], tB[3], 0.50)), lift(mix(tB[1], tB[2], 0.50)), lift(mix(tB[1], tB[2], 0.45)),
           (0, -9, 0), ('door', 'stone'))
    for t, (u0, u1, v0, v1) in ((tA, (0.12, 0.34, 0.50, 0.82)), (tC, (0.30, 0.62, 0.20, 0.70))):
        def at(u, v):
            return lift(mix(mix(t[0], t[1], u), mix(t[3], t[2], u), v), 0.03)
        B.quad(at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1), (0, -9, 0), (LICHEN, 'stone'))
    B.send(a)


MODELS = [('oak', oak, (0, 1, 2)), ('elm', elm, (0, 1, 2)), ('pine', pine, (0, 1, 2)), ('spruce', spruce, (0, 1, 2)),
          ('gorse', gorse, (0, 1)), ('heather', heather, (0, 1)), ('outcrop', outcrop, (0, 1))]


def create(a):
    for name, fn, lods in MODELS:
        for lod in lods:
            a.asset(name, lod)
            fn(a, lod)
