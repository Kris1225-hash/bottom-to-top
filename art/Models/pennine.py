"""Bottom to Top · group 67 · Steel End: pennine, the Pennine Rail driving car. LOD 0, 1 and 2.

Metres. Origin midway between the rails at railhead height, +Y up, +Z towards the cab.

Parts (levels 0 and 1; level 2 is 'body' only with the doors closed)
  body  (0, 0, 0)
  eight door leaves, pivot (+-1.363, 0.925, opening centre +-0.32):
    LFf (-1.363, 0.925, 4.34)   LFb (-1.363, 0.925, 3.70)   LBf (-1.363, 0.925, -3.70)   LBb (-1.363, 0.925, -4.34)
    RFf (+1.363, 0.925, 4.34)   RFb (+1.363, 0.925, 3.70)   RBf (+1.363, 0.925, -3.70)   RBb (+1.363, 0.925, -4.34)
  Each leaf is 0.64 wide, 0.05 thick (outer face flush with the body at x +-1.363) and runs from the floor at
  y 0.925 to y 2.895. With the leaves away each opening is z centre +-0.64, 1.97 high, completely clear.

Body: sides flat at x +-1.363 from z -8.71 to +8.40, y 0.80 to 3.05; three roof planes a side to the crown at
y 3.684. Cab front: a shallow bay, centre face at z 8.69 for |x| <= 0.80, raked facets back to (1.30, 8.47) and a
70 mm corner bevel to the side at z 8.40; lamps and seals stand out to z 8.71. Inner end flat at z -8.71 with a
gangway collar to z -8.94. Coupler at the cab end to z 8.95. Bogies centred z +-5.84, axles +-1.11 from each
centre, wheel treads centred x +-0.748, radius 0.404 (flanges 0.435, so they hang 31 mm below the railhead).

Blank faces for lettering (all ink, flat)
  front destination   centre (0, 2.910, 8.69), 1.44 x 0.265, facing +Z
  side destinations   centre (+-1.363, 2.900, 0), 1.44 long (z -0.72..+0.72) x 0.265 high, facing +-X
  These are tiles in the plane of the body, not raised panels.
Lamp centres (faces at z 8.71, facing +Z)
  headlamps 'lamp'  (+-0.66, 1.14), radius 0.085        tail lamps 'tail'  (+-0.52, 1.14), radius 0.055
  marker lamps 'lamp' (+-0.66, 1.50), radius 0.040, faces at z 8.708

Doorways: behind each pair is a vestibule across the car: floor at y 0.925 with yellow nosings, the threshold face
below each door in yellow (the step), rubber jambs, a warm lit ceiling panel at y 2.94, two yellow poles and a
partition at each end with an inner door and a lit window. The rest of the glazing is dark opaque glass, set 30 mm
in at the near level.

Livery: brick red 0xB84432 to y 1.62, saffron stripe to 1.68, charcoal window band to 2.75, pearl shoulder to
3.05 and on the first roof plane, storm roof above. Yellow cab front below the screen and yellow thresholds.

Second pass: the roof is 'matte' with seven broad crown ribs and two HVAC units (each a pair of shrouds flanking
the crown, all capped at y 3.684); the nose has lamp bezel rings, handholds, hung step plates, a coupling gaiter,
looped hoses, wiper arms and a three-peak ridge emblem at (0, 1.03..1.28, 8.694/8.698); bogies have W irons; each
leaf has red rubbers and the +Z leaf of each pair a yellow request pad in a black rim, all tiled flush.

Nothing was run here. Rough estimates: about 3,900 near, 2,100 middle, 240 far (ceilings 8,800 / 2,900 / 560).
"""
from math import cos, sin, tau

RED, PEARL, CHAR, SAFF, STORM, YEL, INK, GLASS = 0xB84432, 0xEFE9D9, 0x1B2E3B, 0xFFC442, 0x446069, 0xF2C230, 0x0B0F14, 0x16242C
FADE, UNDER, IRON, STEEL, RUBBER, IVORY, WARM, WOOD, PLANK = 0xE2DCCB, 0x20262A, 0x2A2E31, 0x59646A, 0x15181A, 0xE6DCC4, 0xFFD98A, 0x9C6B45, 0x4A3A2C
RD, PL, CH, SF, GL, YL = (RED, 'paint'), (PEARL, 'paint'), (CHAR, 'paint'), (SAFF, 'paint'), (GLASS, 'window'), (YEL, 'paint')
X, YB, YF, YT = 1.363, 0.80, 0.925, 3.05
ZR, ZS = -8.71, 8.40
CORE = (0.0, 2.0, 0.0)
DOORS = (4.02, -4.02)
ROOF = ((1.363, 3.05), (1.25, 3.30), (0.97, 3.53), (0.50, 3.655), (0.0, 3.684))
SPANS = ((ZR, -4.66, ((-8.30, -7.15), (-7.03, -5.88), (-5.76, -4.86))),
         (-3.38, 3.38, ((-3.08, -1.63), (-1.51, -0.06), (0.06, 1.51), (1.63, 3.08))),
         (4.66, ZS, ((4.90, 6.05), (6.17, 7.10), (7.50, 8.22))))


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key, toward=False):
    """Triangle or quad wound to look away from the point c, or towards it."""
    pts = [p for i, p in enumerate(pts) if p not in pts[:i]]
    if len(pts) < 3:
        return
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if (dot(n, sub(cen(pts), c)) < 0) != toward:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def ext(a, pts, key):
    out(a, pts, CORE, key)


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents; skip any of f b l r t u (front +Z, back, left -X, right, top, under)."""
    x0, x1 = min(x0, x1), max(x0, x1)
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    faces = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
             'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
             't': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for f in 'fblrtu':
        if f not in skip:
            out(a, faces[f], c, key)


def vq(a, s, z0, z1, y0, y1, key, x=X):
    """A flat piece of a side."""
    ext(a, [(s*x, y0, z0), (s*x, y0, z1), (s*x, y1, z1), (s*x, y1, z0)], key)


def fq(a, x0, x1, y0, y1, z, key):
    """A flat piece facing along Z."""
    ext(a, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], key)


def mirrored(half):
    return list(half) + [(-x, y, z) for x, y, z in reversed(half[:-1])]


def bands(a, A, B, key):
    for i in range(len(A) - 1):
        k = key(i) if callable(key) else key
        if k:
            ext(a, [A[i], A[i + 1], B[i + 1], B[i]], k)


def roofkey(i):
    return (FADE, 'paint') if i in (0, 7) else (STORM, 'matte')


def shroud(a, s, z0, z1):
    """One HVAC shroud on a roof shoulder, flanking the crown; its top stays at the crown height."""
    sec = [(0.22, 3.66), (0.22, 3.684), (0.80, 3.65), (0.95, 3.60), (0.95, 3.52)]
    c, key = (s*0.6, 3.6, (z0 + z1)/2), (0x587078, 'matte')
    for i in range(4):
        (xa, ya), (xb, yb) = sec[i], sec[i + 1]
        out(a, [(s*xa, ya, z0), (s*xa, ya, z1), (s*xb, yb, z1), (s*xb, yb, z0)], c, key)
    for z in (z0, z1):
        pts = [(s*x, y, z) for x, y in sec]
        for i in range(1, 4):
            out(a, [pts[0], pts[i], pts[i + 1]], c, key)
    for k in range(3):                                                                            # dark intake slots along the chamfer
        zm = z0 + (z1 - z0)*(k + 0.5)/3
        a.beam((s*0.88, 3.632, zm - 0.28), (s*0.88, 3.632, zm + 0.28), 0.08, INK, 'matte', depth=0.012)


# ----------------------------------------------------------------------------
# sides
# ----------------------------------------------------------------------------
def band(a, s, z0, z1, wins, lod):
    """The window band of one stretch of side: charcoal pillars and dark glass."""
    cur = z0
    for w0, w1 in wins:
        vq(a, s, cur, w0, 1.80, 2.65, CH)
        if lod == 0:
            xg = X - 0.03
            vq(a, s, w0, w1, 1.80, 2.65, GL, xg)
            m = (s*(X - 0.015), 2.225, (w0 + w1)/2)
            for z in (w0, w1):
                out(a, [(s*X, 1.80, z), (s*X, 2.65, z), (s*xg, 2.65, z), (s*xg, 1.80, z)], m, CH, True)
            for y in (1.80, 2.65):
                out(a, [(s*X, y, w0), (s*X, y, w1), (s*xg, y, w1), (s*xg, y, w0)], m, CH, True)
        else:
            vq(a, s, w0, w1, 1.80, 2.65, GL)
        cur = w1
    vq(a, s, cur, z1, 1.80, 2.65, CH)


def side(a, s, lod):
    for z0, z1, wins in SPANS:
        vq(a, s, z0, z1, YB, 1.62, RD)
        vq(a, s, z0, z1, 1.62, 1.68, SF)
        vq(a, s, z0, z1, 1.68, 1.80, CH)
        band(a, s, z0, z1, wins, lod)
        vq(a, s, z0, z1, 2.65, 2.75, CH)
        if z0 < 0 < z1:                                                                           # pearl shoulder with the destination tile
            vq(a, s, z0, z1, 2.75, 2.7675, PL)
            vq(a, s, z0, z1, 3.0325, YT, PL)
            vq(a, s, z0, -0.72, 2.7675, 3.0325, PL)
            vq(a, s, -0.72, 0.72, 2.7675, 3.0325, (INK, 'matte'))
            vq(a, s, 0.72, z1, 2.7675, 3.0325, PL)
        else:
            vq(a, s, z0, z1, 2.75, YT, PL)
    for c in DOORS:                                                                               # round each doorway
        z0, z1 = c - 0.64, c + 0.64
        vq(a, s, z0, z1, YB, YF, YL)                                                              # the yellow step face
        vq(a, s, z0, z1, 2.895, YT, PL)
        m = (s*1.338, 1.9, c)
        for z in (z0, z1):
            out(a, [(s*X, YF, z), (s*X, 2.895, z), (s*1.313, 2.895, z), (s*1.313, YF, z)], m, (RUBBER, 'rubber'), True)
        out(a, [(s*X, 2.895, z0), (s*X, 2.895, z1), (s*1.313, 2.895, z1), (s*1.313, 2.895, z0)], m, (RUBBER, 'rubber'), True)


def vestibule(a, c, lod):
    z0, z1 = c - 0.64, c + 0.64
    up = (0.0, -5.0, c)
    out(a, [(-1.25, YF, z0), (1.25, YF, z0), (1.25, YF, z1), (-1.25, YF, z1)], up, (0x4A5258, 'matte'))            # floor
    for s in (-1, 1):
        out(a, [(s*1.25, YF, z0), (s*X, YF, z0), (s*X, YF, z1), (s*1.25, YF, z1)], up, YL)                          # nosing
    out(a, [(-1.313, 2.95, z0), (1.313, 2.95, z0), (1.313, 2.95, z1), (-1.313, 2.95, z1)], (0.0, 9.0, c), (IVORY, 'matte'))
    out(a, [(-0.50, 2.94, c - 0.35), (0.50, 2.94, c - 0.35), (0.50, 2.94, c + 0.35), (-0.50, 2.94, c + 0.35)], (0.0, 9.0, c), (WARM, 'glow'))
    mid = (0.0, 1.9, c)
    for z, d in ((z0, 1), (z1, -1)):                                                              # partitions with an inner door
        out(a, [(-1.313, YF, z), (1.313, YF, z), (1.313, 2.95, z), (-1.313, 2.95, z)], mid, (IVORY, 'matte'), True)
        out(a, [(-0.40, YF, z + d*0.012), (0.40, YF, z + d*0.012), (0.40, 2.85, z + d*0.012), (-0.40, 2.85, z + d*0.012)], mid, (WOOD, 'matte'), True)
        out(a, [(-0.26, 1.75, z + d*0.024), (0.26, 1.75, z + d*0.024), (0.26, 2.60, z + d*0.024), (-0.26, 2.60, z + d*0.024)], mid, (WARM, 'lit'), True)
    if lod == 0:
        for s in (-1, 1):
            a.tube((s*0.55, YF, c), (s*0.55, 2.95, c), 0.018, YEL, 'paint', sides=6, cap=False)


def leaf(a, s, z0, z1, pad):
    """One door leaf: outer face flush at x = s*1.363, 50 mm thick, y 0.925 to 2.895. Everything on the outer face
    is tiled in its plane: red rubbers down both edges and, on the +Z leaf of each pair, a yellow request pad in a
    black rim beside the meeting edge."""
    xo, xi, f, e = s*X, s*1.313, 0.07, 0.018
    away, into = (0.0, 2.0, (z0 + z1)/2), (s*5.0, 2.0, (z0 + z1)/2)
    q = lambda x, y0, y1, a0, a1: [(x, y0, a0), (x, y0, a1), (x, y1, a1), (x, y1, a0)]
    RUB = (0x8E2E22, 'rubber')
    for a0, a1 in ((z0, z0 + e), (z1 - e, z1)):
        out(a, q(xo, YF, 2.895, a0, a1), away, RUB)
    z0o, z1o = z0, z1
    z0, z1 = z0 + e, z1 - e

    def holed(y0, y1, a0, a1, h, key):
        hy0, hy1, ha0, ha1 = h
        for r in (q(xo, y0, hy0, a0, a1), q(xo, hy1, y1, a0, a1), q(xo, hy0, hy1, a0, ha0), q(xo, hy0, hy1, ha1, a1)):
            out(a, r, away, key)
    if pad:
        rim, btn = (1.28, 1.40, z0 + 0.04, z0 + 0.16), (1.30, 1.38, z0 + 0.06, z0 + 0.14)
        holed(YF, 1.62, z0, z1, rim, RD)
        holed(rim[0], rim[1], rim[2], rim[3], btn, (INK, 'matte'))
        out(a, q(xo, btn[0], btn[1], btn[2], btn[3]), away, YL)
    else:
        out(a, q(xo, YF, 1.62, z0, z1), away, RD)
    for y0, y1, key in ((1.62, 1.68, SF), (1.68, 1.80, CH), (2.65, 2.75, CH), (2.75, 2.895, PL)):
        out(a, q(xo, y0, y1, z0, z1), away, key)
    for a0, a1, key in ((z0, z0 + f, CH), (z0 + f, z1 - f, GL), (z1 - f, z1, CH)):
        out(a, q(xo, 1.80, 2.65, a0, a1), away, key)
    z0, z1 = z0o, z1o
    lining = (IVORY, 'matte')
    out(a, q(xi, YF, 1.80, z0, z1), into, lining)
    out(a, q(xi, 2.65, 2.895, z0, z1), into, lining)
    for a0, a1, key in ((z0, z0 + f, lining), (z0 + f, z1 - f, GL), (z1 - f, z1, lining)):
        out(a, q(xi, 1.80, 2.65, a0, a1), into, key)
    x0, x1 = sorted((xo, xi))
    block(a, x0, x1, YF, 2.895, z0, z1, RUB, skip='lr')                                           # red rubber edges all round


# ----------------------------------------------------------------------------
# roof and ends
# ----------------------------------------------------------------------------
PLAN = ((1.363, 8.40), (1.30, 8.47), (0.80, 8.69), (0.40, 8.69), (0.0, 8.69))


def ring(y):
    return mirrored([(x, y, z) for x, z in PLAN])


def roof_and_ends(a, lod):
    RA = mirrored([(x, y, ZR) for x, y in ROOF])
    RB = mirrored([(x, y, ZS) for x, y in ROOF])
    bands(a, RA, RB, roofkey)
    if lod == 0:                                                                                  # a few broad crown ribs, capped at the crown height
        for z in (-7.4, -5.6, -3.9, 0.0, 3.9, 5.6, 7.2):
            A = mirrored([(x, min(y + 0.012, 3.684), z - 0.06) for x, y in ROOF])
            B = mirrored([(x, min(y + 0.012, 3.684), z + 0.06) for x, y in ROOF])
            bands(a, A[1:-1], B[1:-1], (0x3A535B, 'matte'))
        for zc in (-2.2, 2.2):                                                                    # twin HVAC units, each a pair of shrouds
            for s in (-1, 1):
                shroud(a, s, zc - 1.1, zc + 1.1)
    else:
        for s in (-1, 1):
            for z in (-2.2, 2.2):
                a.box((s*0.62, 3.60, z), (0.60, 0.14, 2.2), 0x587078, 'matte')
    # inner end: flat, with the gangway collar
    fq(a, -X, X, YB, 1.62, ZR, RD)
    fq(a, -X, X, 1.62, 1.68, ZR, SF)
    fq(a, -X, X, 1.68, YT, ZR, CH)
    for i in range(1, 8):
        ext(a, [RA[0], RA[i], RA[i + 1]], CH)
    block(a, -0.52, 0.52, YF, 2.90, -8.94, ZR, (RUBBER, 'rubber'), skip='f')
    if lod == 0:
        for z in (-8.79, -8.87):
            block(a, -0.535, 0.535, YF - 0.01, 2.915, z - 0.012, z + 0.012, (0x24282B, 'rubber'))                    # bellows folds
    # cab front
    TOP = mirrored([(1.363, 3.05, 8.40), (1.30, 3.08, 8.47), (0.80, 3.10, 8.69), (0.40, 3.10, 8.69), (0.0, 3.10, 8.69)])
    bands(a, ring(YB), ring(1.82), YL)
    bands(a, ring(1.82), ring(2.72), lambda i: CH if i in (0, 7) else GL)
    bands(a, ring(2.72), TOP, lambda i: CH if i in (0, 1, 6, 7) else None)
    fq(a, -0.80, 0.80, 2.72, 2.7775, 8.69, CH)                                                    # round the destination tile
    fq(a, -0.80, 0.80, 3.0425, 3.10, 8.69, CH)
    fq(a, -0.80, -0.72, 2.7775, 3.0425, 8.69, CH)
    fq(a, 0.72, 0.80, 2.7775, 3.0425, 8.69, CH)
    fq(a, -0.72, 0.72, 2.7775, 3.0425, 8.69, (INK, 'matte'))
    bands(a, RB, TOP, roofkey)                                                                    # the raked cab roof
    out(a, [(-X, YB, ZR), (X, YB, ZR), (X, YB, ZS), (-X, YB, ZS)], (0.0, 9.0, 0.0), (UNDER, 'matte'))               # underside


def cab_detail(a, lod):
    n = 12 if lod == 0 else 6
    for s in (-1, 1):
        block(a, s*0.44, s*0.77, 1.02, 1.26, 8.69, 8.70, (CHAR, 'paint'), skip='b')              # lamp cluster
        a.tube((s*0.66, 1.14, 8.66), (s*0.66, 1.14, 8.71), 0.085, 0xFFF6DC, 'lamp', sides=n, cap=True)
        a.tube((s*0.52, 1.14, 8.66), (s*0.52, 1.14, 8.71), 0.055, 0xB3261E, 'tail', sides=n, cap=True)
        a.tube((s*0.66, 1.50, 8.66), (s*0.66, 1.50, 8.708), 0.040, 0xFFF6DC, 'lamp', sides=8 if lod == 0 else 6, cap=True)
        a.box((s*0.80, 2.27, 8.685), (0.06, 0.90, 0.04), RUBBER, 'rubber')                        # screen pillars at the facet joints
    a.box((0.0, 2.27, 8.695), (0.05, 0.90, 0.02), RUBBER, 'rubber')
    block(a, -0.22, 0.22, 1.38, 1.62, 8.69, 8.70, (INK, 'matte'), skip='b')                       # old horn grille
    block(a, -1.25, 1.25, 0.50, YB, 8.30, 8.66, (UNDER, 'matte'), skip='b')                      # buffer beam
    a.box((0.0, 0.70, 8.80), (0.22, 0.20, 0.30), IRON, 'metal')                                   # coupler
    fin = [(3.58, 8.44), (3.22, 8.62), (3.684, 8.46)]                                             # fin on the cab roof
    for x in (-0.015, 0.015):
        out(a, [(x, y, z) for y, z in fin], (0.0, 3.5, 8.5), (CHAR, 'paint'))
    for i in range(3):
        (ya, za), (yb, zb) = fin[i], fin[(i + 1) % 3]
        out(a, [(-0.015, ya, za), (0.015, ya, za), (0.015, yb, zb), (-0.015, yb, zb)], (0.0, 3.5, 8.5), (CHAR, 'paint'))
    if lod == 1:
        return
    for k in range(4):
        y = 1.41 + 0.055*k
        block(a, -0.20, 0.20, y, y + 0.025, 8.70, 8.708, (STEEL, 'metal'), skip='b')
    for y in (1.80, 2.71):                                                                        # windscreen seals
        block(a, -0.80, 0.80, y, y + 0.03, 8.69, 8.70, (RUBBER, 'rubber'), skip='b')
    for x0 in (0.14, -0.66):                                                                      # wipers: pivot, arm and blade close to the glass
        a.tube((x0, 1.845, 8.69), (x0, 1.845, 8.706), 0.016, STEEL, 'metal', sides=6, cap=True)
        a.beam((x0, 1.845, 8.701), (x0 + 0.30, 2.20, 8.701), 0.012, STEEL, 'metal', depth=0.008)
        a.beam((x0 + 0.22, 1.93, 8.697), (x0 + 0.38, 2.47, 8.697), 0.022, INK, 'rubber', depth=0.010)
    for s in (-1, 1):
        # headlamp bezel: steel rings round both lamps and a brow over the cluster
        a.tube((s*0.66, 1.14, 8.69), (s*0.66, 1.14, 8.706), 0.103, STEEL, 'metal', sides=12, cap=False)
        a.tube((s*0.52, 1.14, 8.69), (s*0.52, 1.14, 8.706), 0.068, STEEL, 'metal', sides=12, cap=False)
        a.box((s*0.605, 1.275, 8.70), (0.36, 0.02, 0.02), STEEL, 'metal')
        # a fine handhold each side of the horn grille
        a.tube((s*0.36, 1.32, 8.698), (s*0.36, 1.72, 8.698), 0.012, STEEL, 'metal', sides=6, cap=True)
        for y in (1.34, 1.70):
            a.box((s*0.36, y, 8.694), (0.02, 0.02, 0.012), STEEL, 'metal')
        # step plate hung under the buffer beam
        a.box((s*1.05, 0.40, 8.50), (0.26, 0.02, 0.14), STEEL, 'metal')
        for dx in (-0.11, 0.11):
            a.box((s*1.05 + dx, 0.455, 8.50), (0.02, 0.11, 0.02), IRON, 'metal')
        # a looped service hose
        loop = [(s*0.32, 0.60, 8.66), (s*0.33, 0.44, 8.72), (s*0.40, 0.38, 8.74), (s*0.47, 0.44, 8.72), (s*0.48, 0.60, 8.66)]
        for p, q in zip(loop, loop[1:]):
            a.beam(p, q, 0.03, RUBBER, 'rubber', depth=0.03)
        for x in (0.32, 0.48):
            a.box((s*x, 0.62, 8.665), (0.05, 0.05, 0.03), 0xB8322A if x < 0.4 else SAFF, 'paint')   # hose cocks
    for k in range(3):                                                                            # coupling gaiter
        a.box((0.0, 0.70, 8.685 + 0.035*k), (0.30 - 0.02*k, 0.28 - 0.02*k, 0.02), RUBBER, 'rubber')
    # the ridge emblem on the yellow: three peaks over a bar
    def tri(pts, z, key):
        out(a, [(x, y, z) for x, y in pts], (0.0, 1.1, 0.0), key)
    tri([(-0.20, 1.06), (-0.07, 1.06), (-0.135, 1.20)], 8.694, (CHAR, 'paint'))
    tri([(0.07, 1.06), (0.20, 1.06), (0.135, 1.18)], 8.694, (CHAR, 'paint'))
    tri([(-0.10, 1.06), (0.10, 1.06), (0.0, 1.28)], 8.698, (RED, 'paint'))
    fq(a, -0.22, 0.22, 1.03, 1.06, 8.694, (CHAR, 'paint'))
    for s in (-1, 1):                                                                             # horn cowls
        a.tube((s*0.45, 3.45, 8.42), (s*0.45, 3.40, 8.60), 0.05, STEEL, 'metal', sides=8, cap=True)


# ----------------------------------------------------------------------------
# underframe and bogies
# ----------------------------------------------------------------------------
def running_gear(a, lod):
    near = lod == 0
    block(a, -1.22, 1.22, 0.56, YB, -8.60, 8.30, (UNDER, 'matte'), skip='t')
    for s in (-1, 1):
        block(a, s*1.22, s*1.30, 0.70, YB, -8.60, 8.30, (PLANK, 'matte'), skip='t')               # plank solebar
        for z0, z1 in ((-2.6, -1.0), (0.6, 2.4)):                                                 # battery boxes
            block(a, s*0.70, s*1.24, 0.26, 0.56, z0, z1, (0x2C3338, 'matte'), skip='t')
            if near:
                a.box((s*1.245, 0.50, (z0 + z1)/2), (0.012, 0.04, z1 - z0 - 0.1), STEEL, 'metal')
                for z in (z0 + 0.3, z1 - 0.3):
                    a.box((s*1.247, 0.38, z), (0.016, 0.06, 0.05), STEEL, 'metal')
    n = 16 if near else 8
    for bc in (-5.84, 5.84):
        block(a, -0.84, 0.84, 0.40, 0.58, bc - 0.20, bc + 0.20, (IRON, 'metal'))                  # transom
        for s in (-1, 1):
            block(a, s*0.84, s*0.98, 0.36, 0.58, bc - 1.60, bc + 1.60, (IRON, 'metal'))           # frame side
            a.box((s*0.91, 0.67, bc), (0.20, 0.20, 0.40), 0x3A4248, 'metal')                      # bolster up to the underframe
        for az in (bc - 1.11, bc + 1.11):
            a.tube((-0.70, 0.404, az), (0.70, 0.404, az), 0.07, IRON, 'metal', sides=6, cap=False)
            for s in (-1, 1):
                a.tube((s*0.683, 0.404, az), (s*0.813, 0.404, az), 0.404, 0x30363A, 'metal', sides=n, cap=True)
                if near:
                    a.tube((s*0.655, 0.404, az), (s*0.683, 0.404, az), 0.435, 0x30363A, 'metal', sides=n, cap=True)   # flange
                    a.box((s*0.91, 0.404, az), (0.16, 0.20, 0.24), 0x3A4248, 'metal')             # axle box
                    a.tube((s*0.91, 0.56, az), (s*0.91, 0.74, az), 0.055, STEEL, 'metal', sides=6, cap=False)        # spring
                    for d in (-1, 1):                                                             # W iron: two raked straps and a tie bar
                        a.beam((s*0.984, 0.52, az + d*0.24), (s*0.984, 0.29, az + d*0.09), 0.012, STEEL, 'metal', depth=0.035)
                    a.box((s*0.984, 0.285, az), (0.012, 0.03, 0.22), STEEL, 'metal')


def far(a):
    a.asset('pennine', 2)
    for s in (-1, 1):
        for y0, y1, key in ((YB, 1.62, RD), (1.62, 1.68, SF), (1.68, 1.80, CH), (2.65, 2.75, CH), (2.75, YT, PL)):
            vq(a, s, ZR, ZS, y0, y1, key)
        cuts = (ZR, -8.30, -4.86, -3.08, 3.08, 4.90, 8.22, ZS)                                     # glass and charcoal tiled in one plane
        for i in range(7):
            vq(a, s, cuts[i], cuts[i + 1], 1.80, 2.65, GL if i % 2 else CH)
        ext(a, [(s*X, YB, ZS), (s*0.80, YB, 8.69), (s*0.80, 1.82, 8.69), (s*X, 1.82, ZS)], YL)
        ext(a, [(s*X, 1.82, ZS), (s*0.80, 1.82, 8.69), (s*0.80, 2.72, 8.69), (s*X, 2.72, ZS)], GL)
        ext(a, [(s*X, 2.72, ZS), (s*0.80, 2.72, 8.69), (s*0.80, 3.10, 8.69), (s*X, YT, ZS)], CH)
    RA = mirrored([(x, y, ZR) for x, y in ROOF[::2]])
    RB = mirrored([(x, y, ZS) for x, y in ROOF[::2]])
    bands(a, RA, RB, (STORM, 'matte'))
    TOP = [(X, YT, ZS), (0.80, 3.10, 8.69), (0.0, 3.10, 8.69), (-0.80, 3.10, 8.69), (-X, YT, ZS)]
    bands(a, RB, TOP, (STORM, 'matte'))
    fq(a, -0.80, 0.80, YB, 1.82, 8.69, YL)
    fq(a, -0.80, 0.80, 1.82, 2.72, 8.69, GL)
    fq(a, -0.80, 0.80, 2.72, 3.10, 8.69, (INK, 'matte'))
    fq(a, -X, X, YB, YT, ZR, CH)
    for i in range(1, 4):
        ext(a, [RA[0], RA[i], RA[i + 1]], CH)
    block(a, -0.52, 0.52, YF, 2.90, -8.94, ZR, (RUBBER, 'rubber'), skip='f')
    for bc in (-5.84, 5.84):
        block(a, -0.98, 0.98, 0.30, YB, bc - 1.6, bc + 1.6, (IRON, 'metal'), skip='t')
        for az in (bc - 1.11, bc + 1.11):
            for s in (-1, 1):
                a.box((s*0.748, 0.404, az), (0.13, 0.808, 0.70), 0x30363A, 'metal')


def create(a):
    for lod in (0, 1):
        a.asset('pennine', lod)
        for s in (-1, 1):
            side(a, s, lod)
        roof_and_ends(a, lod)
        cab_detail(a, lod)
        running_gear(a, lod)
        for c in DOORS:
            vestibule(a, c, lod)
        for s, sl in ((-1, 'L'), (1, 'R')):
            for c, cl in ((4.02, 'F'), (-4.02, 'B')):
                for d, dl in ((1, 'f'), (-1, 'b')):
                    a.part(sl + cl + dl, (s*X, YF, c + d*0.32))
                    leaf(a, s, min(c, c + d*0.64), max(c, c + d*0.64), d == 1)
    far(a)
