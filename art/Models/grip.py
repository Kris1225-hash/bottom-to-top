"""Bottom to Top · group 26 · the courier's right hand on the wheel: grip (LOD 0, part 'body', pivot (0, 0, 0)).

Axes: +X right door, +Y up, +Z ahead. The origin is the centre of the wheel rim at three o'clock; the rim is a tube
of radius 0.018 running along Y here and curving away towards -X. Mirror across X for the left hand.

The hand is described round the rim's axis: a point at bearing phi and radius rho from the rim's centre line is
(rho cos phi, y, rho sin phi). The palm lies on the driver's side (phi about -90 degrees), the knuckles stand out
to the right and back (phi about -48), the fingers pass over the outside of the rim (phi 0), round its far side
(phi 90) and turn back towards -X, ending at phi 135 to 158. Index finger uppermost. The thumb lies up the inner
side of the rim. Nothing but the fingers' inner faces comes within 1.5 mm of the rim.

Sleeve joint: the cuff is centred on (0.031, -0.043, -0.073), radius 0.034, and runs along the forearm direction
(0.39, -0.34, -0.86); its closed end, where the sleeve meets it, is CUFF_END.
"""
from math import cos, sin, tau, sqrt, radians

NAVY, NAVY_L, PALM, PADC, SEAM, CLAY, CANVAS, STEEL = 0x1B2A44, 0x24365A, 0x141E30, 0x0E1420, 0xB9BEC4, 0xC08A6A, 0x9C9278, 0x91A29F
WRIST = (0.031, -0.043, -0.073)
HEEL = (0.016, -0.030, -0.040)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


FOREARM = unit(sub(WRIST, HEEL))
CUFF_END = add(WRIST, FOREARM, 0.020)


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def skin(a, rings, tone, first=None, last=None, capkey=None):
    """Closed skin over a run of rings that advance from one to the next. Winding is decided once from the first
    band and held throughout. tone(band, i) -> (colour, material). Ends are closed with a fan to first / last
    (default: the end ring's centre)."""
    n = len(rings[0])
    cen = lambda ring: tuple(sum(p[i] for p in ring) / len(ring) for i in range(3))
    mid = cen(rings[0] + rings[1])
    q = (rings[0][0], rings[0][1], rings[1][1])
    flip = dot(cross(sub(q[1], q[0]), sub(q[2], q[0])), sub(cen(list(q)), mid)) < 0

    def tri(p, q, r, key):
        a.face([p, r, q] if flip else [p, q, r], *key)

    for l in range(len(rings) - 1):
        r0, r1 = rings[l], rings[l + 1]
        for i in range(n):
            j = (i + 1) % n
            tri(r0[i], r0[j], r1[j], tone(l, i))
            tri(r0[i], r1[j], r1[i], tone(l, i))
    a0, a1 = first or cen(rings[0]), last or cen(rings[-1])
    for i in range(n):
        j = (i + 1) % n
        tri(rings[0][j], rings[0][i], a0, capkey or tone(0, i))
        tri(rings[-1][i], rings[-1][j], a1, capkey or tone(len(rings) - 2, i))


def polar(phi, rho, y):
    t = radians(phi)
    return (rho * cos(t), y, rho * sin(t))


def path_rings(stations, n, ref):
    """Round rings along a path of (centre, radius): each ring is square to the path at that point."""
    rings = []
    for k, (c, r) in enumerate(stations):
        t = unit(sub(stations[min(k + 1, len(stations) - 1)][0], stations[max(k - 1, 0)][0]))
        u = unit(cross(t, ref))
        v = cross(t, u)
        rings.append([tuple(c[i] + r*(u[i]*cos(tau*j/n) + v[i]*sin(tau*j/n)) for i in range(3)) for j in range(n)])
    return rings


# ----------------------------------------------------------------------------
# fingers: one curled volume each, modelled through the knuckle and both bends
# ----------------------------------------------------------------------------
#        bearing, centre radius, radial half thickness, width factor
BEND = [(-75, 0.0340, 0.0100, 1.00), (-48, 0.0375, 0.0115, 1.05), (-25, 0.0345, 0.0098, 1.00), (0, 0.0285, 0.0090, 0.98),
        (28, 0.0290, 0.0095, 1.02), (58, 0.0280, 0.0088, 0.96), (88, 0.0282, 0.0090, 0.95), (115, 0.0272, 0.0080, 0.90),
        (138, 0.0268, 0.0070, 0.82)]
#          centre y, half width, size, curl beyond the rim's outside, lift of the knuckle
FINGERS = [(0.0345, 0.0098, 1.00, 0.97, 0.0000), (0.0125, 0.0102, 1.04, 1.03, 0.0015), (-0.0090, 0.0097, 0.98, 0.98, 0.0008),
           (-0.0290, 0.0086, 0.86, 0.90, -0.0010)]


def finger(a, f, idx):
    yc, b, size, curl, lift = f
    n = 8
    rings, cents = [], []
    for k, (phi, rho, th, wf) in enumerate(BEND):
        ph = phi * curl if phi > 0 else phi
        th = th * size
        rr = max(rho + (lift if k == 1 else 0.0), 0.0195 + th)                                 # never inside the rim
        c = polar(ph, rr, yc)
        er = polar(ph, 1.0, 0.0)
        rings.append([(c[0] + er[0]*th*cos(tau*j/n), yc + b*wf*sin(tau*j/n), c[2] + er[2]*th*cos(tau*j/n)) for j in range(n)])
        cents.append((ph, rr, th))
    tip = polar(150 * curl, 0.0262, yc)

    def tone(l, i):
        if l == 0 or (l == 1 and i in (0, 7)):
            return (PADC, 'matte')                                                             # padded knuckle and its shoulder
        if i in (3, 4):
            return (PALM, 'rubber')                                                            # grip face against the rim
        return (NAVY if (l + idx) % 2 else NAVY_L, 'matte')

    skin(a, rings, tone, last=tip)
    # raised seam stitches on the back of the finger between knuckle and first bend, where the eye falls
    for ph in (-20, -12, -4):
        f = (ph + 25) / 25.0                                                                   # between the -25 and 0 degree stations
        rr = max(0.0345 + f*(0.0285 - 0.0345), 0.0195 + 0.009*size) + (0.0098 + f*(0.0090 - 0.0098))*size + 0.0008
        p = [polar(ph - 2.2, rr, yc - 0.0012), polar(ph + 2.2, rr, yc - 0.0012), polar(ph + 2.2, rr, yc + 0.0012), polar(ph - 2.2, rr, yc + 0.0012)]
        out(a, p, (0.0, yc, 0.0), SEAM)


# ----------------------------------------------------------------------------
# palm and back of the hand: sections in the XZ plane stacked up the hand
# ----------------------------------------------------------------------------
OUTER = [(-150, 0.0300), (-125, 0.0400), (-100, 0.0460), (-75, 0.0470), (-55, 0.0445), (-38, 0.0380)]
INNER = [(-38, 0.0240), (-60, 0.0215), (-90, 0.0205), (-120, 0.0210), (-150, 0.0220)]
LEVELS = [(-0.0440, 0.72), (-0.0300, 0.95), (-0.0040, 1.00), (0.0240, 1.00), (0.0420, 0.92), (0.0490, 0.72)]


def palm(a):
    rings = []
    for y, s in LEVELS:
        ring = [polar(phi, 0.0205 + (rho - 0.0205) * s, y) for phi, rho in OUTER]
        ring += [polar(phi, rho, y) for phi, rho in INNER]
        rings.append(ring)

    def tone(l, i):
        if i >= 5:
            return (PALM, 'rubber')                                                            # inside of the hand
        return (NAVY_L if i in (2, 3) and l in (1, 2, 3) else NAVY, 'matte')                    # lighter panel across the back

    skin(a, rings, tone)
    # three rows of stitches across the back of the hand, running towards the knuckles
    for y in (0.020, 0.008, -0.003):
        for ph in (-98, -88, -78, -68):
            rr = 0.0476
            p = [polar(ph - 2.0, rr, y - 0.001), polar(ph + 2.0, rr, y - 0.001), polar(ph + 2.0, rr, y + 0.001), polar(ph - 2.0, rr, y + 0.001)]
            out(a, p, (0.0, y, 0.0), CLAY)


# ----------------------------------------------------------------------------
# thumb, wrist, strap and cuff
# ----------------------------------------------------------------------------
def thumb(a):
    st = [((0.006, -0.036, -0.040), 0.0125), ((-0.012, -0.024, -0.038), 0.0125), ((-0.025, -0.004, -0.028), 0.0120),
          ((-0.031, 0.018, -0.016), 0.0108), ((-0.031, 0.036, -0.008), 0.0095)]
    rings = path_rings(st, 8, (0.0, 0.0, -1.0))
    skin(a, rings, lambda l, i: (NAVY if (l + i) % 3 else NAVY_L, 'matte'), last=(-0.029, 0.0485, -0.004))
    # pad over the thumb's knuckle, facing the driver
    c = st[2][0]
    p = [(c[0] - 0.006, c[1] - 0.008, c[2] - 0.0135), (c[0] + 0.006, c[1] - 0.008, c[2] - 0.0135), (c[0] + 0.006, c[1] + 0.008, c[2] - 0.0135),
         (c[0] - 0.006, c[1] + 0.008, c[2] - 0.0135)]
    out(a, p, c, PADC)
    for i in range(4):
        q, r = p[i], p[(i + 1) % 4]
        out(a, [q, r, (r[0], r[1], c[2] - 0.006), (q[0], q[1], c[2] - 0.006)], c, PADC)


def wrist(a):
    d = FOREARM
    n = 10
    st = [(HEEL, 0.0240), (add(HEEL, d, 0.019), 0.0300), (add(WRIST, d, -0.012), 0.0340), (add(WRIST, d, -0.006), 0.0362),
          (WRIST, 0.0340), (add(WRIST, d, 0.007), 0.0362), (add(WRIST, d, 0.014), 0.0340), (CUFF_END, 0.0358)]
    rings = path_rings(st, n, (0.0, 1.0, 0.0))

    def tone(l, i):
        if l < 2:
            return (NAVY, 'matte')
        if l == 6:
            return ('coat', 'matte')                                                           # courier yellow piping on the last rib
        return (NAVY_L if l % 2 else PALM, 'matte')                                            # ribbed cuff

    skin(a, rings, tone, capkey=(PALM, 'matte'))
    # canvas strap round the wrist above the cuff, with a courier-yellow keeper and a steel buckle on the side the eye sees
    c0, c1 = add(HEEL, d, 0.008), add(HEEL, d, 0.019)
    band = path_rings([(c0, 0.0286), (c1, 0.0318)], n, (0.0, 1.0, 0.0))
    for i in range(n):
        j = (i + 1) % n
        out(a, [band[0][i], band[0][j], band[1][j], band[1][i]], add(c0, d, 0.005), CANVAS)
    # turned edges of the strap: inner rings on the same two centres and the same forearm direction as the band,
    # so they share its bearings and close each edge down into the wrist
    inner = path_rings([(c0, 0.024), (c1, 0.028)], n, (0.0, 1.0, 0.0))
    for ring, inn, c, back in ((band[0], inner[0], c0, 0.006), (band[1], inner[1], c1, -0.006)):
        for i in range(n):
            j = (i + 1) % n
            out(a, [ring[i], ring[j], inn[j], inn[i]], add(c, d, back), CANVAS)
    # keeper and buckle sit on the strap's upper outer facet (towards +X, +Y, -Z)
    up0 = (0.45, 0.80, -0.40)
    up = unit(add(up0, d, -dot(up0, d)))                                                       # square to the forearm
    side = unit(cross(up, d))
    m = add(add(HEEL, d, 0.0135), up, 0.0302)
    for off, half, col, mat in ((-0.010, 0.006, 'coat', 'matte'), (0.006, 0.0045, STEEL, 'metal')):
        cc = add(m, side, off)
        base = [add(add(add(cc, side, sx*half), d, sd*0.0048), up, -0.003) for sx, sd in ((-1, -1), (1, -1), (1, 1), (-1, 1))]   # rooted in the strap
        top = [add(p, up, 0.0055) for p in base]
        ref = add(cc, up, -0.01)
        out(a, top, ref, col, mat)
        for i in range(4):
            j = (i + 1) % 4
            out(a, [base[i], base[j], top[j], top[i]], ref, col, mat)


def create(a):
    a.asset('grip', 0)
    a.part('body', (0.0, 0.0, 0.0))
    palm(a)
    for idx, f in enumerate(FINGERS):
        finger(a, f, idx)
    thumb(a)
    wrist(a)
