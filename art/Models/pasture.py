"""Bottom to Top · group 12 · upland pasture: ewe, grazer, fivebar, stile, bale.

Game axes: +X right, +Y up, +Z front. Origin on the ground at the footprint
centre. One static 'body' each, two LODs. The renderer draws both sides of
every polygon; ears are single skins and nothing is layered closer than 12 mm.
"""
from math import cos, sin, tau, sqrt

CREAM, CREAM2, OAT, CHAR, NOSE, EYE = 0xEFE6D2, 0xE4D8BE, 0xCDB992, 0x2B2D31, 0x1B1A1C, 0xC98A2E
OAT_WARM = 0xC2A274
OAK, OAK2, PLANK, GALV = 0x8A7B66, 0x7C6E5B, 0xA08460, 0xAEBBC0
STRAW, STRAW2, PALE, SHADE, TWINE = 0xD9B45A, 0xCFA84E, 0xE8D08A, 0xA9843A, 0x4F86A8
SIGNGREEN, YELLOW = 0x1F4A33, 0xF2C230


# ----------------------------------------------------------------------------
# helpers (as streets.py)
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def out(a, pts, c, col, mat='matte', flip=False):
    """Face wound so it looks away from the point c (towards it when flip is set)."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if (dot(n, sub(m, c)) < 0) != flip:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def qf(a, x0, x1, y0, y1, z, c, m='matte'):          # faces +Z
    a.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, m)


def qb(a, x0, x1, y0, y1, z, c, m='matte'):          # faces -Z
    a.face([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], c, m)


def qr(a, x, y0, y1, z0, z1, c, m='matte'):          # faces +X
    a.face([(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)], c, m)


def ql(a, x, y0, y1, z0, z1, c, m='matte'):          # faces -X
    a.face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, m)


def qt(a, x0, x1, y, z0, z1, c, m='matte'):          # faces up
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], c, m)


def qu(a, x0, x1, y, z0, z1, c, m='matte'):          # faces down
    a.face([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], c, m)


def block(a, x0, x1, y0, y1, z0, z1, c, m='matte', skip=''):
    """Box by extents; skip any of f b l r t u (front, back, left, right, top, under)."""
    x0, x1 = min(x0, x1), max(x0, x1)
    z0, z1 = min(z0, z1), max(z0, z1)
    if 'f' not in skip: qf(a, x0, x1, y0, y1, z1, c, m)
    if 'b' not in skip: qb(a, x0, x1, y0, y1, z0, c, m)
    if 'l' not in skip: ql(a, x0, y0, y1, z0, z1, c, m)
    if 'r' not in skip: qr(a, x1, y0, y1, z0, z1, c, m)
    if 't' not in skip: qt(a, x0, x1, y1, z0, z1, c, m)
    if 'u' not in skip: qu(a, x0, x1, y0, z0, z1, c, m)


def loft(a, st, n, tone, cap0=None, cap1=None, jit=None, phase=0.0):
    """Skin over stations (centre, direction in the YZ plane, rx, ry). tone(band, k) -> (colour, material).
    cap0 / cap1 are (apex point, (colour, material)) fans closing the first and last ring.
    phase=0.5 turns the ring half a facet, so an edge and not a flat facet lies on each flank."""
    rings = []
    for l, (c, d, rx, ry) in enumerate(st):
        ring = []
        for k in range(n):
            t = tau * (k + 0.5 + phase) / n
            j = jit(l, k) if jit else 1.0
            w = ry * j * sin(t)
            ring.append((c[0] + rx*j*cos(t), c[1] + w*d[2], c[2] - w*d[1]))
        rings.append(ring)
    # Fixed winding (no geometric test), so two poses built by the same calls always match face for face.
    for l in range(len(st) - 1):
        r0, r1 = rings[l], rings[l + 1]
        for k in range(n):
            j = (k + 1) % n
            a.face([r0[k], r0[j], r1[j]], *tone(l, k))
            a.face([r0[k], r1[j], r1[k]], *tone(l, k))
    if cap0:
        for k in range(n):
            a.face([rings[0][(k + 1) % n], rings[0][k], cap0[0]], *cap0[1])
    if cap1:
        for k in range(n):
            a.face([rings[-1][k], rings[-1][(k + 1) % n], cap1[0]], *cap1[1])


def leg(a, x, st, tones):
    """Square-section leg from the hoof up: st is (y, z, half thickness), tones one (colour, material) per band."""
    loft(a, [((x, y, z), (0.0, 1.0, 0.0), r*1.414, r*1.414) for y, z, r in st], 4, lambda l, k: tones[l])


# ----------------------------------------------------------------------------
# ewe / grazer · 0.57 wide x 1.21 long, fleece 0.76 at the shoulder, facing +Z
# ewe holds her head up (top of head 0.97); grazer has its nose at y 0.04.
# ----------------------------------------------------------------------------
FWD = (0.0, 0.0, 1.0)


def sheep(a, lod, graze):
    F, K = (CREAM, 'matte'), (CHAR, 'matte')
    if graze:
        P0, P1, B, dh, L, ear = (0, 0.56, 0.36), (0, 0.43, 0.45), (0, 0.30, 0.50), unit((0, -0.89, 0.456)), 0.29, 0.05
    else:
        P0, P1, B, dh, L, ear = (0, 0.63, 0.33), (0, 0.79, 0.43), (0, 0.88, 0.46), unit((0, -0.301, 0.954)), 0.20, 0.10
    dn = unit(sub(B, P0))
    vh = (0.0, dh[2], -dh[1])

    def H(x, t, w):
        return (x, B[1] + t*dh[1] + w*vh[1], B[2] + t*dh[2] + w*vh[2])

    def fleece(n, p=0.5):
        """Cream on the back and sides, oat on the lower sides, a warmer oat under the belly."""
        def tone(l, k):
            s = sin(tau * (k + 1 + p) / n)
            if s < -0.6:
                return (OAT_WARM, 'matte')
            if s < -0.1:
                return (OAT, 'matte')
            return (CREAM if (l + k) % 2 else CREAM2, 'matte')
        return tone

    # paint mark: a small dab standing out of the wool on the right flank (same points in both poses)
    dab = [(0.235, 0.645, 0.0), (0.235, 0.60, 0.045), (0.235, 0.555, 0.0), (0.235, 0.60, -0.045)]
    dtip, dref = (0.305, 0.60, 0.0), (0.0, 0.60, 0.0)

    if lod == 1:
        loft(a, [((0, 0.57, -0.50), FWD, 0.16, 0.14), ((0, 0.565, -0.30), FWD, 0.28, 0.20), ((0, 0.565, 0.22), FWD, 0.275, 0.195),
                 ((0, 0.60, 0.42), FWD, 0.17, 0.15)], 6, fleece(6), cap0=((0, 0.57, -0.56), F), phase=0.5)
        loft(a, [(P0, dn, 0.20, 0.20), (B, dh, 0.115, 0.125), (H(0, L, 0), dh, 0.06, 0.06)], 4,
             lambda l, k: F if l == 0 else K, cap1=(H(0, L, 0), (NOSE, 'matte')))
        for x in (-0.15, 0.15):
            for z in (-0.33, 0.27):
                block(a, x - 0.04, x + 0.04, -0.05, 0.47, z - 0.04, z + 0.04, CHAR, skip='tu')
        out(a, [dab[0], dab[1], dtip], dref, 'accent', 'paint')                               # the dab as a two-facet fold
        out(a, [dab[1], dab[2], dtip], dref, 'accent', 'paint')
        return
    # fleece: eight-sided faceted barrel, an edge and not a facet along each flank; rounder eight-sided rump and
    # shoulder masses stand out of it and close both ends; lower facets warm towards the belly
    loft(a, [((0, 0.57, -0.50), FWD, 0.15, 0.13), ((0, 0.565, -0.40), FWD, 0.25, 0.185), ((0, 0.56, -0.15), FWD, 0.268, 0.20),
             ((0, 0.56, 0.12), FWD, 0.262, 0.195), ((0, 0.575, 0.32), FWD, 0.24, 0.185), ((0, 0.60, 0.42), FWD, 0.16, 0.14)],
         8, fleece(8), jit=lambda l, k: 1 + 0.045 * sin(1.7*l + 2.9*k), phase=0.5)
    loft(a, [((0, 0.56, -0.52), FWD, 0.16, 0.14), ((0, 0.565, -0.34), FWD, 0.285, 0.205), ((0, 0.56, -0.10), FWD, 0.225, 0.175)],
         8, fleece(8), cap0=((0, 0.57, -0.57), F), phase=0.5)
    loft(a, [((0, 0.565, 0.06), FWD, 0.225, 0.175), ((0, 0.57, 0.27), FWD, 0.285, 0.20), ((0, 0.60, 0.45), FWD, 0.17, 0.16)],
         8, fleece(8), cap1=((0, 0.61, 0.49), F), phase=0.5)
    for k in range(4):
        out(a, [dab[k], dab[(k + 1) % 4], dtip], dref, 'accent', 'paint')
    # woolly neck from inside the shoulders to the back of the head
    loft(a, [(P0, dn, 0.15, 0.15), (P1, dn, 0.115, 0.12), (B, dn, 0.09, 0.10)], 6, lambda l, k: (CREAM if k % 2 else CREAM2, 'matte'))
    # charcoal head tapering to the nose
    loft(a, [(H(0, -0.03, 0), dh, 0.085, 0.095), (H(0, 0.09, 0), dh, 0.075, 0.085), (H(0, L, 0), dh, 0.045, 0.045)], 6,
         lambda l, k: K, cap1=(H(0, L, 0), (NOSE, 'matte')))
    for s in (-1, 1):
        # amber eye: a little facet standing out of the cheek
        c = H(0, 0.06, 0.03)
        base = [H(s*0.062, 0.04, 0.03), H(s*0.062, 0.06, 0.05), H(s*0.062, 0.08, 0.03), H(s*0.062, 0.06, 0.01)]
        tip = H(s*0.086, 0.06, 0.03)
        for k in range(4):
            out(a, [base[k], base[(k + 1) % 4], tip], c, EYE, 'window')
        # angled ear with depth: a three-sided leaf rooted inside the head
        ra, rb, rc, et = H(s*0.045, -0.015, 0.05), H(s*0.045, 0.04, 0.045), H(s*0.06, 0.005, 0.005), H(s*0.17, -0.03, ear)
        ec = H(s*0.05, 0.01, 0.033)
        out(a, [ra, rb, et], ec, CHAR)
        out(a, [rb, rc, et], ec, NOSE)
        out(a, [rc, ra, et], ec, NOSE)
    # legs from the hoof up: splayed hoof, narrow dark cannon, oat cuff, fleece tapering down from the body.
    # Rear legs carry a hock set back behind the hoof. Feet 5 cm under the ground.
    LT = [(NOSE, 'matte'), (NOSE, 'matte'), K, (OAT, 'matte'), F]
    for x in (-0.15, 0.15):
        leg(a, x, [(-0.05, -0.322, 0.046), (0.035, -0.332, 0.040), (0.055, -0.336, 0.030), (0.29, -0.372, 0.040),
                   (0.345, -0.345, 0.068), (0.52, -0.31, 0.098)], LT)
        leg(a, x, [(-0.05, 0.280, 0.046), (0.035, 0.272, 0.040), (0.055, 0.270, 0.030), (0.27, 0.268, 0.034),
                   (0.315, 0.270, 0.066), (0.50, 0.270, 0.095)], LT)
    # tail
    c, tip = (0, 0.55, -0.50), (0, 0.40, -0.555)
    p = [(-0.05, 0.60, -0.46), (0.05, 0.60, -0.46), (0, 0.60, -0.54)]
    for k in range(3):
        out(a, [p[k], p[(k + 1) % 3], tip], c, CREAM2)


def ewe(a, lod):
    sheep(a, lod, False)


def cropping(a, lod):
    sheep(a, lod, True)


# ----------------------------------------------------------------------------
# fivebar · closed field gate · 4.2 wide, posts centred x=+-1.98 (0.24 square), 1.43 high
# ----------------------------------------------------------------------------
def fivebar(a, lod):
    T = ('trim', 'paint')
    rails = (0.20, 0.43, 0.67, 0.92, 1.20)
    for s in (-1, 1):
        block(a, s*1.86, s*2.10, -0.24, 1.37, -0.12, 0.12, OAK, skip='u' if lod == 1 else 'tu')
        if lod == 0:                                                                          # weathered four-way top
            c, tip = (s*1.98, 1.2, 0), (s*1.98, 1.43, 0)
            p = [(s*1.86, 1.37, -0.12), (s*2.10, 1.37, -0.12), (s*2.10, 1.37, 0.12), (s*1.86, 1.37, 0.12)]
            for k in range(4):
                out(a, [p[k], p[(k + 1) % 4], tip], c, OAK2)
    block(a, -1.82, -1.72, 0.12, 1.36, -0.03, 0.03, *T, skip='u' if lod == 0 else 'tu')        # hanging stile
    block(a, 1.72, 1.82, 0.12, 1.28, -0.03, 0.03, *T, skip='u' if lod == 0 else 'tu')          # shutting stile
    for y in rails:
        block(a, -1.72, 1.72, y - 0.045, y + 0.045, -0.015, 0.015, *T, skip='lr' if lod == 0 else 'lrtu')
    if lod == 1:
        out(a, [(-1.70, 0.18, -0.04), (1.70, 1.14, -0.04), (1.70, 1.22, -0.04), (-1.70, 0.26, -0.04)], (0, 0.7, 1), *T)
        for y in (0.20, 1.20):
            qf(a, -1.86, -1.45, y - 0.03, y + 0.03, 0.045, GALV, 'metal')
        return
    # diagonal brace and middle upright on the back of the rails
    a.beam((-1.70, 0.22, -0.04), (1.70, 1.18, -0.04), 0.024, 'trim', 'paint', depth=0.08)
    block(a, -0.04, 0.04, 0.155, 1.245, -0.052, -0.028, *T)
    # galvanised strap hinges on hooks let into the post, spring latch, drop bolt in two keepers
    for y in (0.20, 1.20):
        block(a, -1.86, -1.45, y - 0.03, y + 0.03, 0.03, 0.045, GALV, 'metal', skip='b')
        block(a, -1.90, -1.84, y - 0.045, y + 0.045, 0.02, 0.06, GALV, 'metal', skip='l')
    block(a, 1.70, 1.90, 0.92, 0.96, 0.03, 0.046, GALV, 'metal', skip='b')
    a.tube((1.77, -0.05, 0.048), (1.77, 0.56, 0.048), 0.013, GALV, 'metal', sides=5)
    for y in (0.16, 0.42):
        block(a, 1.745, 1.795, y, y + 0.04, 0.03, 0.066, GALV, 'metal', skip='b')
    a.beam((1.77, 0.555, 0.048), (1.70, 0.555, 0.048), 0.02, GALV, 'metal')


# ----------------------------------------------------------------------------
# stile · 1.5 wide x 1.15 deep · steps at 0.34 and 0.65 · handpost 1.70 on the right
# ----------------------------------------------------------------------------
def stile(a, lod):
    sk = 'u' if lod == 0 else 'tu'
    block(a, -0.75, -0.63, -0.22, 1.05, -0.06, 0.06, OAK, skip=sk)
    block(a, 0.63, 0.75, -0.22, 1.70, -0.06, 0.06, OAK, skip='u')
    for y0, y1 in ((0.46, 0.54), (0.80, 0.88), (0.97, 1.05)):
        block(a, -0.63, 0.63, y0, y1, -0.02, 0.02, OAK2, skip='lr' if lod == 0 else 'lrtu')
    # two step planks through the fence, each on a pair of stub posts
    block(a, -0.44, -0.18, 0.30, 0.34, -0.575, 0.575, PLANK, skip='' if lod == 0 else 'u')
    block(a, 0.04, 0.30, 0.61, 0.65, -0.50, 0.50, PLANK, skip='' if lod == 0 else 'u')
    for z in (-0.36, 0.36):
        block(a, -0.355, -0.265, -0.22, 0.30, z - 0.045, z + 0.045, OAK, skip='tu')
    for z in (-0.33, 0.33):
        block(a, 0.125, 0.215, -0.22, 0.61, z - 0.045, z + 0.045, OAK, skip='tu')
    # waymark on the handpost: green disc with a raised yellow arrow
    if lod == 1:
        a.face([(0.69, 1.42, 0.072), (0.77, 1.50, 0.072), (0.69, 1.58, 0.072), (0.61, 1.50, 0.072)], YELLOW, 'paint')
        return
    a.tube((0.69, 1.50, 0.06), (0.69, 1.50, 0.075), 0.085, SIGNGREEN, 'paint', sides=8)
    block(a, 0.675, 0.705, 1.45, 1.505, 0.075, 0.087, YELLOW, 'paint', skip='bt')
    c, z0, z1 = (0.69, 1.52, 0.0), 0.075, 0.087
    tri = [(0.645, 1.505), (0.735, 1.505), (0.69, 1.56)]
    for k in range(3):
        (xa, ya), (xb, yb) = tri[k], tri[(k + 1) % 3]
        out(a, [(xa, ya, z0), (xb, yb, z0), (xb, yb, z1), (xa, ya, z1)], (0.69, 1.523, 0.08), YELLOW, 'paint')
    out(a, [(x, y, z1) for x, y in tri], c, YELLOW, 'paint')


# ----------------------------------------------------------------------------
# bale · round straw bale on its side, axis along X · 1.44 diameter x 1.28 long
# ----------------------------------------------------------------------------
def bale(a, lod):
    cy, n = 0.72, (10 if lod == 0 else 7)

    def pt(x, r, k):
        t = tau * k / n
        return (x, cy + r*cos(t), r*sin(t))

    def band(x0, r0, x1, r1, tone, ref):
        for k in range(n):
            j = (k + 1) % n
            out(a, [pt(x0, r0(k), k), pt(x0, r0(j), j), pt(x1, r1(j), j)], ref, tone(k))
            out(a, [pt(x0, r0(k), k), pt(x1, r1(j), j), pt(x1, r1(k), k)], ref, tone(k))

    def flat(r):
        return lambda k: r

    core = (0.0, cy, 0.0)
    straw = lambda k: STRAW if k % 2 else STRAW2
    if lod == 1:
        band(-0.64, flat(0.72), 0.64, flat(0.72), straw, core)
        for s in (-1, 1):                                                                     # pale ring round a shadowed heart
            band(s*0.64, flat(0.72), s*0.62, flat(0.40), lambda k: PALE, core)
            for k in range(1, n - 1):
                out(a, [pt(s*0.62, 0.40, 0), pt(s*0.62, 0.40, k), pt(s*0.62, 0.40, k + 1)], core, SHADE)
        return
    rim = {s: (lambda k, s=s: 0.72 * (1 + 0.022 * sin(2.3*k + s))) for s in (-1, 1)}
    # rolled side with two twine hoops
    band(-0.60, rim[-1], -0.36, flat(0.72), straw, core)
    band(-0.36, flat(0.72), -0.30, flat(0.72), lambda k: TWINE, core)
    band(-0.30, flat(0.72), 0.30, flat(0.72), lambda k: STRAW2 if k % 2 else STRAW, core)
    band(0.30, flat(0.72), 0.36, flat(0.72), lambda k: TWINE, core)
    band(0.36, flat(0.72), 0.60, rim[1], straw, core)
    # rolled ends: every ring one continuous tone. Dark turned rim, pale outer coil, shadowed groove, bright heart.
    for s in (-1, 1):
        band(s*0.60, rim[s], s*0.64, flat(0.655), lambda k: SHADE, core)
        band(s*0.64, flat(0.655), s*0.63, flat(0.46), lambda k: PALE, core)
        band(s*0.63, flat(0.46), s*0.645, flat(0.25), lambda k: 0xB8923E, core)
        for k in range(n):
            out(a, [pt(s*0.645, 0.25, k), pt(s*0.645, 0.25, (k + 1) % n), (s*0.625, cy, 0)], core, PALE)
    # the loose end of the roll: a lifted lip along the upper front, and a broken strand off the left hoop
    for x0, x1 in ((-0.58, 0.58),):
        s0, s1 = pt(x0, 0.72, 2), pt(x1, 0.72, 2)
        l0, l1 = pt(x0, 0.752, 1.45), pt(x1, 0.752, 1.45)
        b0, b1 = pt(x0, 0.68, 1.45), pt(x1, 0.68, 1.45)
        out(a, [s0, s1, l1, l0], core, PALE)
        out(a, [l0, l1, b1, b0], core, SHADE)
    a.beam(pt(-0.33, 0.70, 3.0), pt(-0.27, 0.80, 3.7), 0.014, TWINE, 'matte')


MODELS = [('ewe', ewe), ('cropping', cropping), ('fivebar', fivebar), ('stile', stile), ('bale', bale)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
