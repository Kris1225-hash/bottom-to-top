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

RUSSET = 0xAD5F3A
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


def clump(B, c, r, h, k, rnd, rings=2, key=leaf_key, drop=0.45, lean=(0.0, 0.0), root=None, topkey=None):
    """Closed faceted foliage mass: apex, one or two irregular rings, a low point underneath.
    2k triangles with one ring, 4k with two. topkey recolours only the crown fan round the apex
    (flowering shrubs); those triangles share an edge with the ordinary facets below them."""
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
            B.tri(top, up[i], up[j], c, topkey or key)
            B.tri(up[i], up[j], low[j], c, key)
            B.tri(up[i], low[j], low[i], c, key)
        else:
            B.tri(top, low[i], low[j], c, topkey or key)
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
        masses = [(main, 0.60, 0.90, 5, 2), (right, 0.42, 0.62, 4, 2), (left, 0.40, 0.58, 4, 2),
                  ((0.12, 0.10, 0.36), 0.40, 0.42, 4, 1), ((-0.10, 0.10, -0.36), 0.40, 0.42, 4, 1),     # low skirts thicken the base
                  ((0.62, 0.12, -0.22), 0.26, 0.34, 4, 1), ((-0.30, 0.34, 0.22), 0.28, 0.40, 4, 1)]     # lumps that break the outline
    else:
        masses = [((0.02, 0.36, 0.0), 0.72, 0.95, 4, 1), ((0.42, 0.27, 0.08), 0.44, 0.65, 4, 1), ((-0.40, 0.18, -0.05), 0.42, 0.5, 4, 1)]
    # plain green masses: lit green above, deep green below (no flowering caps)
    for c, r, h, k, rings in masses:
        clump(B, c, r, h, k, rnd, rings, lean=(0.12, 0.03), root=-0.20)
    # pointed twig clusters break up the outline; a few carry a rounded bunch of flowers threaded on the twig
    if lod == 1:
        thorn(B, masses[0], (0.5, 0.6, 0.4), 0.07, 0.08, 3)
        thorn(B, masses[0], (-0.6, 0.6, -0.2), 0.07, 0, 3)
        B.send(a)
        return
    twigs = [(0, (0.3, 0.8, 0.3), 1), (0, (-0.4, 0.75, -0.2), 0), (0, (0.1, 0.6, 0.75), 1), (0, (0.75, 0.5, -0.2), 0),
             (0, (-0.7, 0.5, 0.3), 1), (0, (0.5, 0.7, 0.5), 0), (0, (-0.2, 0.8, 0.5), 0), (0, (0.2, 0.65, -0.7), 1), (0, (-0.6, 0.6, -0.5), 0),
             (1, (0.6, 0.7, 0.2), 1), (1, (0.8, 0.4, -0.3), 0), (1, (0.3, 0.75, -0.5), 0), (1, (0.5, 0.5, 0.7), 0), (1, (0.1, 0.85, 0.2), 0),
             (2, (-0.6, 0.7, 0.2), 1), (2, (-0.8, 0.4, -0.2), 0), (2, (-0.3, 0.8, -0.4), 0), (2, (-0.4, 0.55, 0.7), 0), (2, (-0.1, 0.85, 0.1), 1),
             (5, (0.6, 0.7, -0.4), 0), (5, (0.2, 0.8, 0.3), 0), (6, (-0.3, 0.8, 0.5), 1), (6, (0.2, 0.75, 0.4), 0)]
    for m, d, bunch in twigs:
        thorn(B, masses[m], d, 0.05, 0.05 if bunch else 0, 4)
    B.send(a)


def thorn(B, mass, d, rad, bunch, n):
    """A pointed green twig cone growing out of a gorse mass along d. With bunch > 0 a rounded flower bunch of that
    radius is threaded on it: one apex on the twig's axis inside the cone, the other exactly on the twig's tip, so
    every flower facet touches the twig."""
    c, r, h = mass[0], mass[1], mass[2]
    d = unit(d)
    P = lambda f: (c[0] + d[0]*r*f, c[1] + d[1]*h*0.55*f, c[2] + d[2]*r*f)
    base, tip = P(0.35), P(1.10)
    axis = unit(sub(tip, base))
    length = sqrt(sum((tip[i] - base[i]) ** 2 for i in range(3)))
    cup(B, tip, (-axis[0], -axis[1], -axis[2]), length, rad, leaf_key)
    if bunch:
        near = tuple(tip[i] - axis[i] * bunch * 2.4 for i in range(3))
        mid = tuple(tip[i] - axis[i] * bunch * 1.1 for i in range(3))
        u = unit(cross(axis, (0.0, 1.0, 0.0)) if abs(axis[1]) < 0.95 else (1.0, 0.0, 0.0))
        v = cross(axis, u)
        ring = [tuple(mid[i] + bunch * (u[i]*cos(tau*k/n) + v[i]*sin(tau*k/n)) for i in range(3)) for k in range(n)]
        for k in range(n):
            B.tri(near, ring[k], ring[(k + 1) % n], mid, ('accent', 'leaf'))
            B.tri(tip, ring[k], ring[(k + 1) % n], mid, ('accent', 'leaf'))


# heather · 1.28 across, 0.52 high: low woody tufts with sprigs of bell heather rising out of them, roots sunk 0.2
MAUVE, LAVENDER = (0x844880, 'leaf'), (0xD595B7, 'leaf')
BELLS = (MAUVE, LAVENDER, MAUVE, ('accent', 'leaf'))


def mound_key(n):
    """Heather foliage: lit green only on the flattest tops, deep green low down and in shade."""
    if n[1] > 0.8:
        return ('trim', 'leaf')
    return ('door', 'leaf') if n[1] < 0.25 or n[0] + n[2] < -0.6 else ('wall', 'leaf')


def bell(B, F, T, rad, key):
    """Rounded bell threaded on the twig F-T: one apex on the twig line, the other exactly on its tip T,
    so all six facets touch the twig."""
    axis = unit(sub(T, F))
    near, mid = mix(F, T, 0.32), mix(F, T, 0.70)
    u = unit(cross(axis, (0.0, 1.0, 0.0)) if abs(axis[1]) < 0.95 else (1.0, 0.0, 0.0))
    v = cross(axis, u)
    ring = [tuple(mid[i] + rad * (u[i]*cos(tau*k/3) + v[i]*sin(tau*k/3)) for i in range(3)) for k in range(3)]
    for k in range(3):
        B.tri(near, ring[k], ring[(k + 1) % 3], mid, key)
        B.tri(T, ring[k], ring[(k + 1) % 3], mid, key)


# short forked sprigs: x, z, height of the fork
FORKS = [(-0.31, 0.12, 0.36), (-0.20, 0.02, 0.40), (0.30, -0.08, 0.37), (0.20, -0.18, 0.33), (0.05, 0.30, 0.35),
         (-0.04, -0.28, 0.30), (0.44, 0.20, 0.29)]
# leafy shoots rising out of the mounds: x, z, height
SHOOTS = [(-0.38, 0.20, 0.33), (-0.15, 0.16, 0.36), (0.36, -0.02, 0.34), (0.14, -0.22, 0.32), (0.12, 0.38, 0.31),
          (-0.10, 0.26, 0.33), (-0.08, -0.36, 0.28), (0.50, 0.26, 0.27)]


def heather(a, lod):
    B = Builder()
    rnd = rng(77)
    wind = (0.06, 0.02)
    if lod == 1:
        # one broad mound, two small ones and three soft tufts of bloom rooted inside them
        clump(B, (0.0, 0.07, 0.02), 0.56, 0.36, 5, rnd, 2, key=mound_key, root=-0.20, lean=wind)
        clump(B, (-0.40, 0.06, 0.16), 0.24, 0.28, 3, rnd, 1, key=mound_key, root=-0.20, lean=wind)
        clump(B, (0.38, 0.05, -0.18), 0.26, 0.26, 3, rnd, 1, key=mound_key, root=-0.20, lean=wind)
        spike(B, -0.12, 0.10, 0.14, 0.40, 0.08, MAUVE, (0.05, 0.02))
        spike(B, 0.18, -0.08, 0.14, 0.37, 0.07, LAVENDER, (0.05, 0.01))
        spike(B, -0.38, 0.16, 0.08, 0.30, 0.06, MAUVE, (0.04, 0.02))
        B.send(a)
        return
    # a low intergrown mass: three broad mounds and two small ones, all leaning a little with the wind
    for c, r, h, k, rings in (((-0.27, 0.07, 0.10), 0.38, 0.34, 5, 2), ((0.27, 0.06, -0.12), 0.38, 0.32, 5, 2),
                              ((0.02, 0.06, 0.30), 0.34, 0.30, 5, 2), ((-0.02, 0.05, -0.30), 0.30, 0.26, 4, 1),
                              ((0.46, 0.05, 0.22), 0.22, 0.24, 4, 1)):
        clump(B, c, r, h, k, rnd, rings, key=mound_key, root=-0.20, lean=wind)
    # leafy shoots: three small leaf blades each, rooted inside a mound
    for i, (x, z, h) in enumerate(SHOOTS):
        for j in range(3):
            t = tau * (j / 3 + i * 0.17)
            b1 = (x + 0.03*cos(t), 0.14, z + 0.03*sin(t))
            b2 = (x + 0.03*cos(t + 2.0), 0.14, z + 0.03*sin(t + 2.0))
            tip = (x + 0.07*cos(t + 1.0) + 0.03, h - 0.03*j, z + 0.07*sin(t + 1.0) + 0.01)
            B.tri(b1, b2, tip, (x, 0.0, z), ('trim', 'leaf') if (i + j) % 2 else ('wall', 'leaf'))
    # short forked sprigs: a thin woody stem to the fork, three twigs opening to the sides and upward,
    # a rounded bell threaded on each twig, two leaves on the stem
    for i, (x, z, yf) in enumerate(FORKS):
        foot, F = (x, 0.10, z), (x + 0.03, yf, z + 0.01)
        limb(B, [foot + (0.013,), F + (0.008,)], 3)
        t0 = tau * i * 0.37
        tips = [(F[0] + 0.085*cos(t0), F[1] - 0.012, F[2] + 0.085*sin(t0)),
                (F[0] + 0.080*cos(t0 + 2.4), F[1] + 0.015, F[2] + 0.080*sin(t0 + 2.4)),
                (F[0] + 0.03 + 0.02*cos(t0 + 4.3), F[1] + 0.085, F[2] + 0.01 + 0.02*sin(t0 + 4.3))]
        for j, T in enumerate(tips):
            w = (F[0], F[1] - 0.014, F[2]) if j < 2 else (F[0] - 0.014, F[1], F[2])
            B.tri(F, T, w, (F[0], F[1] - 1.0, F[2] + 0.3), ('door', 'leaf'))                       # the twig, a thin blade with F-T as an edge
            bell(B, F, T, 0.030 - 0.003 * j, BELLS[(i + j) % 4])
        for s, f in ((-1, 0.62), (1, 0.82)):
            p = mix(foot, F, f)
            B.tri(p, (p[0] + s*0.06*cos(t0 + 1.0), p[1] + 0.03, p[2] + s*0.06*sin(t0 + 1.0)), (p[0], p[1] + 0.05, p[2]),
                  (p[0] - s*cos(t0 + 1.0), p[1] - 1.0, p[2] - s*sin(t0 + 1.0)), ('trim', 'leaf'))
    B.send(a)


# ----------------------------------------------------------------------------
# outcrop · three interlocked granite slabs · about 2.44 wide, 1.3 tall, base sunk 0.45
# ----------------------------------------------------------------------------
def mix(p, q, t):
    return tuple(p[i] + (q[i] - p[i]) * t for i in range(3))


# The tor is a cracked knuckle of granite: a heavy weathered mass on the left with a cap stone that overhangs it,
# a smaller broken mass on the right, leaning wedges between and behind them, and rubble at the feet.
# Same footprint (x -1.20..1.22, z -0.95..0.95), 1.30 high, roots at -0.45.
def boulder(B, c, rx, rz, h, k, rnd, lean=(0.0, 0.0), tilt=(0.0, 0.0), foot=0.80, crown=0.70, mid=True):
    """Irregular weathered block standing on c = (x, base y, z): a foot ring, a bulging waist ring, a smaller tilted
    shoulder ring (the squashed bevel) and a top point. No edge is vertical and no two corners match.
    5k triangles, or 3k without the waist."""
    cx, y0, cz = c
    ph = rnd() * tau
    ang = [ph + tau * (i + 0.5 * (rnd() - 0.5)) / k for i in range(k)]
    low = [(cx + rx*foot*(0.85 + 0.3*rnd())*cos(t), y0, cz + rz*foot*(0.85 + 0.3*rnd())*sin(t)) for t in ang]
    waist = [(cx + lean[0]*0.5 + rx*(0.9 + 0.2*rnd())*cos(t + 0.2), y0 + h*(0.45 + 0.15*(rnd() - 0.5)),
              cz + lean[1]*0.5 + rz*(0.9 + 0.2*rnd())*sin(t + 0.2)) for t in ang]
    up = []
    for t in ang:
        e = crown * (0.85 + 0.3*rnd())
        ux, uz = lean[0] + rx*e*cos(t + 0.35), lean[1] + rz*e*sin(t + 0.35)
        up.append((cx + ux, y0 + h*(0.86 + 0.10*rnd()) + tilt[0]*ux + tilt[1]*uz, cz + uz))
    top = (cx + lean[0], y0 + h, cz + lean[1])
    ref = (cx + lean[0]*0.5, y0 + h*0.45, cz + lean[1]*0.5)
    for i in range(k):
        j = (i + 1) % k
        if mid:
            B.quad(low[i], low[j], waist[j], waist[i], ref, rock_key)
            B.quad(waist[i], waist[j], up[j], up[i], ref, rock_key)
        else:
            B.quad(low[i], low[j], up[j], up[i], ref, rock_key)
        B.tri(top, up[i], up[j], ref, rock_key)


def outcrop(a, lod):
    B = Builder()
    rnd = rng(91)
    if lod == 1:
        boulder(B, (-0.34, -0.45, 0.02), 0.74, 0.72, 1.12, 4, rnd, lean=(-0.05, 0.04), tilt=(0.10, -0.06), crown=0.85, mid=False)
        boulder(B, (-0.44, 0.52, 0.06), 0.58, 0.50, 0.76, 4, rnd, lean=(-0.08, 0.06), tilt=(-0.08, 0.05), foot=0.9, crown=0.75, mid=False)
        boulder(B, (0.74, -0.45, -0.06), 0.40, 0.48, 1.02, 4, rnd, lean=(0.04, -0.05), tilt=(-0.18, 0.08), crown=0.75, mid=False)
        B.send(a)
        return
    # the heavy left mass, and the cap stone leaning out over its shoulder
    boulder(B, (-0.34, -0.45, 0.02), 0.74, 0.72, 1.12, 6, rnd, lean=(-0.05, 0.04), tilt=(0.10, -0.06))
    boulder(B, (-0.44, 0.52, 0.06), 0.58, 0.50, 0.76, 5, rnd, lean=(-0.10, 0.06), tilt=(-0.08, 0.05), foot=0.62, crown=0.62)
    # the smaller broken mass on the right, its top sloping away, and a low stone in front
    boulder(B, (0.74, -0.45, -0.06), 0.40, 0.48, 1.02, 5, rnd, lean=(0.04, -0.05), tilt=(-0.18, 0.08), crown=0.60)
    boulder(B, (0.10, -0.45, 0.62), 0.42, 0.27, 0.72, 4, rnd, lean=(0.03, 0.0), tilt=(0.05, 0.10))
    # a low blunt stone wedged in the cleft, well below the shoulders either side so the gap above it stays in shadow,
    # and a squat slab fallen against the back
    boulder(B, (0.36, -0.45, -0.02), 0.17, 0.30, 0.80, 4, rnd, lean=(0.03, 0.02), tilt=(0.20, 0.0), crown=0.75, mid=False)
    boulder(B, (0.12, -0.45, -0.74), 0.40, 0.17, 0.72, 4, rnd, lean=(-0.04, 0.03), tilt=(0.15, -0.10), crown=0.75, mid=False)
    # three broad weathered chips at the feet: splayed, flat-topped and each tilted its own way
    boulder(B, (-1.00, -0.10, 0.70), 0.17, 0.13, 0.26, 3, rnd, lean=(0.03, 0.01), tilt=(0.25, 0.10), foot=1.0, crown=0.65, mid=False)
    boulder(B, (0.94, -0.10, 0.62), 0.15, 0.12, 0.24, 3, rnd, lean=(-0.02, 0.03), tilt=(-0.20, 0.15), foot=1.0, crown=0.65, mid=False)
    boulder(B, (-0.74, -0.10, -0.76), 0.16, 0.13, 0.27, 3, rnd, lean=(-0.03, -0.02), tilt=(0.10, -0.25), foot=1.0, crown=0.65, mid=False)
    B.send(a)


MODELS = [('oak', oak, (0, 1, 2)), ('elm', elm, (0, 1, 2)), ('pine', pine, (0, 1, 2)), ('spruce', spruce, (0, 1, 2)),
          ('gorse', gorse, (0, 1)), ('heather', heather, (0, 1)), ('outcrop', outcrop, (0, 1))]


def create(a):
    for name, fn, lods in MODELS:
        for lod in lods:
            a.asset(name, lod)
            fn(a, lod)
