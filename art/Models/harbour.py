"""Bottom to Top · group 32 · Harbour fittings: pontoon, perch. One part 'body' each, three levels.

pontoon  origin at the centre of the walking surface (y 0); +X towards the boat, Z along the pier; water at y -0.93
         deck x +-1.70, z +-6.80; overall x -1.74 (mustard rub strip) .. +1.97 (rubber fenders); tanks down to y -1.50
         hanging tyres on both ends reach z +-6.98; nothing stands above y 0 except four cleats (0.105 high) at
         CLEATS, all beyond z +-4.4
perch    origin on the centreline at the waterline; plinth radius 1.55 from y -2.0 to 1.2; top of the daymark y 7.99
         LENS centre (0, 6.25, 0), radius 0.22, height 0.40; ladder on +Z
"""
from math import cos, sin, tau, sqrt

TIMBER = (0x908A7B, 0x9A9485, 0x857F71)
STEEL, STEEL_D, SALT, MUSTARD, CREAM = ('paint', 'paint'), ('paintDark', 'paint'), (0x6E8794, 'matte'), ('accent', 'matte'), ('trim', 'paint')
RUBBER, ZINC, WHITE, STONE, WEED = (0x1D232B, 'rubber'), (0x7F9092, 'metal'), (0xF4EFE2, 'paint'), ('stone', 'stone'), (0x5C6657, 'stone')
CLEATS = ((1.38, 5.3), (1.38, -5.3), (-1.38, 5.3), (-1.38, -4.75))
LENS = (0.0, 6.25, 0.0)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts) / len(pts) for i in range(3))


def out(a, pts, c, col, mat='matte'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def cap(a, pts, inside, key):
    """Close a convex ring with a fan from its first point."""
    for i in range(1, len(pts) - 1):
        out(a, [pts[0], pts[i], pts[i + 1]], inside, *key)


def box(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents; skip any of the faces x (x0), X (x1), y, Y, z, Z."""
    c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    f = {'x': [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], 'X': [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
         'y': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], 'Y': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         'z': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], 'Z': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
    for k, pts in f.items():
        if k not in skip:
            out(a, pts, c, *key)


def turn(a, prof, n, tones, caps=(None, None), phase=0.0):
    """Body of revolution about the Y axis. prof is [(y, r)]; r = 0 closes to a point."""
    def ring(y, r):
        return [(r*cos(tau*(k + phase)/n), y, r*sin(tau*(k + phase)/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q = ring(y0, r0), ring(y1, r1)
        c = (0.0, (y0 + y1)/2, 0.0)
        if y0 == y1:                                                                           # flat annulus: face away from the rest of the body
            other = prof[i + 2][0] if i + 2 < len(prof) else prof[i - 1][0]
            c = (0.0, y0 + (1.0 if other > y0 else -1.0), 0.0)
        for k in range(n):
            j = (k + 1) % n
            if r0 == 0:
                out(a, [p[0], q[k], q[j]], c, *tones[i])
            elif r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    for idx, key in ((0, caps[0]), (-1, caps[1])):
        if key:
            y, r = prof[idx]
            cap(a, ring(y, r), (0.0, prof[1][0] if idx == 0 else prof[-2][0], 0.0), key)


def hoop(a, c, u, v, R, r, segs, sides, key):
    """Ring of round section in the plane of u and v (unit, perpendicular), centred on c."""
    w = cross(u, v)

    def station(t):
        d = tuple(u[i]*cos(t) + v[i]*sin(t) for i in range(3))
        m = tuple(c[i] + d[i]*R for i in range(3))
        return m, [tuple(m[i] + d[i]*r*cos(tau*k/sides) + w[i]*r*sin(tau*k/sides) for i in range(3)) for k in range(sides)]
    for s in range(segs):
        m0, p = station(tau*s/segs)
        m1, q = station(tau*(s + 1)/segs)
        mid = tuple((m0[i] + m1[i])/2 for i in range(3))
        for k in range(sides):
            j = (k + 1) % sides
            out(a, [p[k], p[j], q[j], q[k]], mid, *key)


# ----------------------------------------------------------------------------
# pontoon
# ----------------------------------------------------------------------------
TANK = [(1.45, -0.30), (1.45, -0.86), (1.45, -1.00), (1.45, -1.24), (1.19, -1.50), (-1.19, -1.50), (-1.45, -1.24),
        (-1.45, -1.00), (-1.45, -0.86), (-1.45, -0.30)]                                        # (x, y) section; salt line just above the water
TANK_TONES = [STEEL, SALT, STEEL_D, STEEL_D, STEEL_D, STEEL_D, STEEL_D, SALT, STEEL]


def cleat(a, x, z, near):
    if not near:
        a.box((x, 0.05, z), (0.05, 0.10, 0.36), 0x7F9092, 'metal')
        return
    a.box((x, 0.012, z), (0.09, 0.024, 0.26), 0x7F9092, 'metal')
    for dz in (-0.07, 0.07):
        a.box((x, 0.05, z + dz), (0.035, 0.06, 0.035), 0x7F9092, 'metal')
    a.tube((x, 0.085, z - 0.19), (x, 0.085, z + 0.19), 0.02, 0x7F9092, 'metal', sides=6)


def pontoon(a, lod):
    near, far = lod == 0, lod == 2
    if far:
        box(a, -1.70, 1.70, -0.32, 0.0, -6.8, 6.8, (TIMBER[0], 'matte'))
        for zc in (-4.4, 0.0, 4.4):
            box(a, -1.45, 1.45, -1.50, -0.32, zc - 1.8, zc + 1.8, STEEL, skip='Y')
        box(a, 1.70, 1.82, -0.30, -0.02, -6.7, 6.7, MUSTARD, skip='x')
        return
    # deck: planks laid across, tiled in one plane, mustard margins at both ends, chamfered long edges
    n = 68 if near else 3
    zs = [-6.8 + 13.6*i/n for i in range(n + 1)] if near else [-6.8, -6.6, 6.6, 6.8]
    for i in range(n):
        key = MUSTARD if i in (0, n - 1) else (TIMBER[(i*7 + i//3) % 3], 'matte')
        out(a, [(-1.66, 0.0, zs[i]), (1.66, 0.0, zs[i]), (1.66, 0.0, zs[i + 1]), (-1.66, 0.0, zs[i + 1])], (0.0, -1.0, 0.0), *key)
    edge = (TIMBER[2], 'matte')
    for s in (-1, 1):
        out(a, [(s*1.66, 0.0, -6.8), (s*1.70, -0.03, -6.8), (s*1.70, -0.03, 6.8), (s*1.66, 0.0, 6.8)], (0.0, -1.0, 0.0), *edge)
        out(a, [(s*1.70, -0.03, -6.8), (s*1.70, -0.08, -6.8), (s*1.70, -0.08, 6.8), (s*1.70, -0.03, 6.8)], (0.0, -0.05, 0.0), *edge)
        cap(a, [(-1.70, -0.08, s*6.8), (-1.70, -0.03, s*6.8), (-1.66, 0.0, s*6.8), (1.66, 0.0, s*6.8), (1.70, -0.03, s*6.8), (1.70, -0.08, s*6.8)],
            (0.0, -0.04, 0.0), edge)
    box(a, -1.66, 1.66, -0.32, -0.08, -6.76, 6.76, STEEL, skip='Y')                              # painted steel frame under the planks
    # buoyancy tanks: three chamfered navy boxes with a salt line
    prof = TANK if near else [TANK[k] for k in (0, 3, 4, 5, 6, 9)]
    for zc in (-4.4, 0.0, 4.4):
        r0 = [(x, y, zc - 1.8) for x, y in prof]
        r1 = [(x, y, zc + 1.8) for x, y in prof]
        c = (0.0, -0.9, zc)
        for k in range(len(prof) - 1):
            key = TANK_TONES[k] if near else (STEEL if k in (0, 4) else STEEL_D)
            out(a, [r0[k], r0[k + 1], r1[k + 1], r1[k]], c, *key)
        ends = (lambda r: [r[k] for k in (0, 3, 4, 5, 6, 9)]) if near else (lambda r: r)
        cap(a, ends(r0), c, STEEL)
        cap(a, ends(r1), c, STEEL)
    # +X berth face: thick bump strip with a mustard rubbing band, and upright rubber fenders
    box(a, 1.70, 1.82, -0.12, -0.02, -6.7, 6.7, MUSTARD, skip='xy')
    box(a, 1.70, 1.82, -0.30, -0.12, -6.7, 6.7, (0x7A7466, 'matte'), skip='xY')
    box(a, -1.74, -1.70, -0.26, -0.04, -6.7, 6.7, MUSTARD, skip='X')                             # slim rub strip on the pier side
    for i in range(8):
        z = -5.95 + 1.7*i
        a.tube((1.895, -0.75, z), (1.895, -0.03, z), 0.075, 0x1D232B, 'rubber', sides=8 if near else 5)
        if near:
            a.box((1.84, -0.20, z), (0.05, 0.05, 0.19), 0x7F9092, 'metal')                      # fender strap
    # tyres hung on both ends
    for sz in (-1, 1):
        for x in (-0.8, 0.8):
            hoop(a, (x, -0.46, sz*6.89), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.21, 0.09, 8 if near else 6, 5 if near else 3, RUBBER)
            if near:
                a.tube((x, -0.17, sz*6.89), (x, -0.05, sz*6.79), 0.012, 0x7F9092, 'metal', sides=3)
    for x, z in CLEATS:
        cleat(a, x, z, near)
    if not near:
        return
    # chalk-cream emergency ladder below the deck on the -Z end, between the tyres
    for x in (-0.18, 0.18):
        a.tube((x, -0.06, -6.83), (x, -1.45, -6.83), 0.022, 'trim', 'paint', sides=5)
    for y in (-0.35, -0.65, -0.95, -1.25):
        a.tube((-0.18, y, -6.83), (0.18, y, -6.83), 0.016, 'trim', 'paint', sides=4, cap=False)


# ----------------------------------------------------------------------------
# perch
# ----------------------------------------------------------------------------
def cone_r(y):
    return 0.55 - 0.28*(y - 1.28)/4.22


def perch(a, lod):
    near, far = lod == 0, lod == 2
    BAND = ('paint', 'paint')
    if far:
        turn(a, [(-2.0, 1.55), (1.2, 1.38)], 6, [STONE], caps=(None, STONE))
        turn(a, [(1.2, 0.55), (2.6, cone_r(2.6)), (4.0, cone_r(4.0)), (5.5, 0.27)], 4, [WHITE, BAND, WHITE], phase=0.5)
        box(a, -0.75, 0.75, 5.50, 5.60, -0.75, 0.75, ZINC, skip='y')
        box(a, -0.2, 0.2, 5.60, 6.45, -0.2, 0.2, (0xF4EFE2, 'lamp'), skip='y')
        turn(a, [(6.45, 0.30), (6.78, 0.0)], 4, [BAND], phase=0.5)
        turn(a, [(7.22, 0.0), (7.60, 0.36), (7.98, 0.0)], 4, [BAND, BAND])
        box(a, -0.2, 0.2, 1.2, 5.5, 0.97, 1.03, CREAM, skip='yY')
        return
    n = 12 if near else 8
    if near:
        turn(a, [(-2.0, 1.55), (-0.35, 1.51), (0.40, 1.47), (1.08, 1.40), (1.20, 1.30)], n, [STONE, WEED, STONE, (0xB9B5AA, 'stone')],
             caps=(None, (0xB9B5AA, 'stone')))
    else:
        turn(a, [(-2.0, 1.55), (1.08, 1.40), (1.20, 1.30)], n, [STONE, STONE], caps=(None, STONE))
    # tapered steel column in broad enamel bands on a base flange
    m = 10 if near else 6
    if near:
        turn(a, [(1.20, 0.74), (1.26, 0.74), (1.28, 0.70)], m, [CREAM, CREAM], caps=(None, CREAM))
    ys = [1.28, 2.2, 3.1, 4.0, 4.9, 5.5] if near else [1.20, 2.2, 3.1, 4.0, 4.9, 5.5]
    turn(a, [(y, cone_r(max(y, 1.28))) for y in ys], m, [WHITE, BAND, WHITE, BAND, WHITE])
    # platform on a flared collar, with a guard rail
    if near:
        turn(a, [(5.20, 0.32), (5.50, 0.85)], m, [CREAM])
    turn(a, [(5.50, 0.95), (5.58, 0.95)], m, [ZINC], caps=(ZINC, ZINC))
    posts = 8 if near else 4
    for k in range(posts):
        t = tau*(k + 0.5)/posts
        a.tube((0.90*cos(t), 5.58, 0.90*sin(t)), (0.90*cos(t), 6.50, 0.90*sin(t)), 0.022, 'trim', 'paint', sides=4 if near else 3, cap=False)
    X, Y, Z = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)
    hoop(a, (0.0, 6.50, 0.0), Z, X, 0.90, 0.025, 16 if near else 6, 4 if near else 3, CREAM)
    if near:
        hoop(a, (0.0, 6.05, 0.0), Z, X, 0.90, 0.02, 16, 4, CREAM)
    # lantern: pedestal, bevelled rim, fixed white lens, bevelled cover
    k8 = 8 if near else 6
    turn(a, [(5.58, 0.18), (5.98, 0.16)], k8, [WHITE])
    if near:
        turn(a, [(5.98, 0.16), (5.98, 0.22), (6.01, 0.27), (6.05, 0.27), (6.05, 0.22)], k8, [CREAM, CREAM, CREAM, CREAM])
    turn(a, [(6.05, 0.22), (6.45, 0.22)], k8, [(0xF4EFE2, 'lamp')])
    if near:
        turn(a, [(6.45, 0.22), (6.45, 0.28), (6.49, 0.31), (6.53, 0.29), (6.72, 0.09), (6.78, 0.0)], k8, [BAND, BAND, BAND, BAND, BAND])
    else:
        turn(a, [(6.45, 0.22), (6.45, 0.30), (6.78, 0.0)], k8, [BAND, BAND])
    # daymark: an open globe of two crossed rings on a short staff
    a.tube((0.0, 6.74, 0.0), (0.0, 7.28, 0.0), 0.03, 'trim', 'paint', sides=4 if near else 3, cap=False)
    for u in (X, Z):
        hoop(a, (0.0, 7.60, 0.0), u, Y, 0.34, 0.045, 12 if near else 6, 4 if near else 3, BAND)
    # ladder on +Z from the plinth to the rail
    for x in (-0.2, 0.2):
        a.tube((x, 1.2, 1.0), (x, 6.6, 1.0), 0.025, 'trim', 'paint', sides=4 if near else 3)
    rungs = [1.5 + 0.3*i for i in range(17)] if near else [1.8 + 0.9*i for i in range(5)]
    for y in rungs:
        a.tube((-0.2, y, 1.0), (0.2, y, 1.0), 0.016, 'trim', 'paint', sides=4 if near else 3, cap=False)
    # raking braces from the plinth to the column
    for k in range(4):
        t = tau*(k + 0.5)/4
        p0, p1 = (1.12*cos(t), 1.2, 1.12*sin(t)), (0.40*cos(t), 2.9, 0.40*sin(t))
        if near:
            a.beam(p0, p1, 0.07, 'trim', 'paint', depth=0.07)
        else:
            a.tube(p0, p1, 0.04, 'trim', 'paint', sides=3, cap=False)
    if near:
        for x in (-0.2, 0.2):                                                                  # ladder stays
            a.beam((x, 3.0, 1.0), (x*0.7, 3.0, 0.40), 0.03, 'trim', 'paint', depth=0.03)
            a.beam((x, 4.8, 1.0), (x*0.7, 4.8, 0.29), 0.03, 'trim', 'paint', depth=0.03)
        a.box((0.54, 1.78, 0.0), (0.12, 0.46, 0.40), 'accent', 'paint')                         # safety orange plate facing +X


def create(a):
    for lod in (0, 1, 2):
        a.asset('pontoon', lod)
        a.part('body', (0.0, 0.0, 0.0))
        pontoon(a, lod)
    for lod in (0, 1, 2):
        a.asset('perch', lod)
        a.part('body', (0.0, 0.0, 0.0))
        perch(a, lod)
