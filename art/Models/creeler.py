"""Bottom to Top · group 42 · The creel boat: creeler. One part 'body', three levels.

Axes: +X starboard, +Y up, +Z towards the bow. Origin at the waterline amidships.

hull     stem z +6.00, transom z -5.60; half beam 2.25 amidships (2.34 at the flared gunwale); keel y -1.30 (skeg -1.45);
         sheer y 2.45 at the stem, 1.40 at its lowest (z -1.5), 1.50 at the transom; fenders out to x +-2.58
MOORING  bollards on the gunwale (tops): forward (+-1.64, 2.24, 4.90), aft (+-2.11, 1.54, -5.00)
LIGHTS   masthead white (0, 7.35, 1.70) on the front of the mast; all-round white (0, 7.62, 1.60), the highest light;
         port red (-1.14, 3.52, 2.90); starboard green (+1.14, 3.52, 2.90); stern white (0, 2.27, -5.52)
"""
from math import cos, sin, tau, pi, sqrt

PAINT, CREAM, KEEL, BOOT, GUN = ('paint', 'paint'), (0xEDE6CF, 'paint'), (0x1A2226, 'matte'), (0x1F2A2B, 'paint'), (0x2A3036, 'matte')
IVORY, GLASS, BUFF, BLAZE, DECK, STEEL = (0xE8DFC4, 'paint'), (0x15302B, 'window'), (0xD2B07C, 'paint'), (0xE8632C, 'paint'), (0x6E6A5E, 'matte'), (0x344754, 'metal')
RUBBER, ROPE = (0x14181C, 'rubber'), (0xC9B48A, 'matte')
#          z      b     k     s     flare
HULL = [(6.00, 0.06, 0.15, 2.45, 0.30),
        (5.60, 0.75, 0.75, 2.35, 0.26),
        (4.90, 1.45, 1.05, 2.15, 0.16),
        (3.60, 2.05, 1.25, 1.85, 0.08),
        (1.50, 2.25, 1.30, 1.55, 0.04),
        (-1.50, 2.25, 1.30, 1.40, 0.04),
        (-4.00, 2.15, 1.15, 1.42, 0.04),
        (-5.60, 1.95, 0.85, 1.50, 0.04)]
MOOR_F, MOOR_A = (1.64, 2.24, 4.90), (2.11, 1.54, -5.00)                                       # tops of the bollards, starboard side
X, Y, Z = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cen(pts):
    return tuple(sum(p[i] for p in pts) / len(pts) for i in range(3))


def out(a, pts, c, col, mat='matte'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def cap(a, pts, inside, key):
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


def bar(a, p0, p1, side, up, w, h, key):
    """Raised strip from p0 to p1 lying on a surface: w wide along side, standing h along up. No underside."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]], [q[0], q[1], t[1], t[0]], [q[3], q[2], t[2], t[3]]):
        out(a, f, c, *key)


def arc(a, c, u, v, R, r, segs, sides, key, t0=0.0, t1=tau):
    """Round-section ring or part ring in the plane of u and v (unit, perpendicular), centred on c."""
    w = cross(u, v)

    def station(t):
        d = tuple(u[i]*cos(t) + v[i]*sin(t) for i in range(3))
        m = tuple(c[i] + d[i]*R for i in range(3))
        return m, [tuple(m[i] + d[i]*r*cos(tau*k/sides) + w[i]*r*sin(tau*k/sides) for i in range(3)) for k in range(sides)]
    for s in range(segs):
        m0, p = station(t0 + (t1 - t0)*s/segs)
        m1, q = station(t0 + (t1 - t0)*(s + 1)/segs)
        mid = tuple((m0[i] + m1[i])/2 for i in range(3))
        for k in range(sides):
            j = (k + 1) % sides
            out(a, [p[k], p[j], q[j], q[k]], mid, *key)


def lump(a, c, r, col, col2, rot=0.0, fine=True, mat='paint'):
    """Float or ball: 16 facets, or 8 at distance."""
    bot, top = add(c, Y, -r), add(c, Y, r)
    if fine:
        lo = [(c[0] + 0.86*r*cos(rot + tau*k/4), c[1] - 0.45*r, c[2] + 0.86*r*sin(rot + tau*k/4)) for k in range(4)]
        hi = [(c[0] + 0.86*r*cos(rot + tau*k/4), c[1] + 0.42*r, c[2] + 0.86*r*sin(rot + tau*k/4)) for k in range(4)]
        for k in range(4):
            j = (k + 1) % 4
            out(a, [bot, lo[k], lo[j]], c, col, mat)
            out(a, [lo[k], lo[j], hi[j], hi[k]], c, col, mat)
            out(a, [hi[k], hi[j], top], c, col2, mat)
    else:
        eq = [(c[0] + r*cos(rot + tau*k/4), c[1], c[2] + r*sin(rot + tau*k/4)) for k in range(4)]
        for k in range(4):
            j = (k + 1) % 4
            out(a, [bot, eq[k], eq[j]], c, col, mat)
            out(a, [eq[k], eq[j], top], c, col2, mat)


def at(z):
    """Half beam, keel depth, sheer height and flare at z, between the stations."""
    for i in range(len(HULL) - 1):
        z0, z1 = HULL[i][0], HULL[i + 1][0]
        if z <= z0 and z >= z1:
            f = (z0 - z)/(z0 - z1)
            return tuple(HULL[i][k] + (HULL[i + 1][k] - HULL[i][k])*f for k in (1, 2, 3, 4))
    return HULL[-1][1:] if z < HULL[-1][0] else HULL[0][1:]


def deck_y(z):
    return at(z)[2] - 0.55


def rail_x(z):
    b, k, s, fl = at(z)
    return b*(1 + fl) - 0.09


# ----------------------------------------------------------------------------
# hull, deck and bulwarks
# ----------------------------------------------------------------------------
def section(st, far):
    """Half section from the keel up to the flared sheer, starboard side."""
    z, b, k, s, fl = st
    if far:
        return [(0.0, -k, z), (b*0.90, -0.20, z), (b*(1 + fl*0.6), s - 0.32, z), (b*(1 + fl), s, z)]
    return [(0.0, -k, z), (b*0.50, -k*0.80, z), (b*0.88, -k*0.30, z), (b*0.98, 0.22, z), (b*(1 + fl*0.6), s - 0.32, z), (b*(1 + fl), s, z)]


def hull(a, lod):
    near, far = lod == 0, lod == 2
    sts = HULL if near else ([HULL[i] for i in (0, 1, 3, 5, 7)] if far else [HULL[i] for i in (0, 1, 2, 3, 5, 7)])
    tones = [KEEL, PAINT, CREAM] if far else [KEEL, KEEL, BOOT, PAINT, CREAM]
    rings = []
    for st in sts:
        h = section(st, far)
        rings.append([(-p[0], p[1], p[2]) for p in reversed(h[1:])] + h)
    m = len(tones)
    for i in range(len(rings) - 1):
        ref = (0.0, 0.3, (sts[i][0] + sts[i + 1][0])/2)
        for j in range(2*m):
            hb = m - 1 - j if j < m else j - m
            out(a, [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]], ref, *tones[hb])
    cap(a, rings[-1], (0.0, 0.3, 0.0), PAINT)                                                    # transom
    cap(a, rings[0], (0.0, 0.3, 0.0), PAINT)                                                     # stem
    # deck, inner bulwarks and the heavy charcoal gunwale
    for i in range(len(sts) - 1):
        q = []
        for st in (sts[i], sts[i + 1]):
            z, b, k, s, fl = st
            q.append((z, b*0.93, s - 0.55, b*(1 + fl) - 0.09, b*(1 + fl), s))
        (z0, d0, y0, i0, o0, s0), (z1, d1, y1, i1, o1, s1) = q
        out(a, [(-d0, y0, z0), (d0, y0, z0), (d1, y1, z1), (-d1, y1, z1)], (0.0, -5.0, 0.0), *DECK)
        if far:
            continue
        for sg in (-1, 1):
            out(a, [(sg*i0, s0, z0), (sg*i1, s1, z1), (sg*d1, y1, z1), (sg*d0, y0, z0)], (sg*9.0, 1.0, (z0 + z1)/2), *IVORY)
            out(a, [(sg*o0, s0 + 0.03, z0), (sg*o1, s1 + 0.03, z1), (sg*i1, s1 + 0.03, z1), (sg*i0, s0 + 0.03, z0)], (0.0, -5.0, 0.0), *GUN)
            if near:
                out(a, [(sg*o0, s0, z0), (sg*o1, s1, z1), (sg*o1, s1 + 0.03, z1), (sg*o0, s0 + 0.03, z0)], (0.0, 1.0, (z0 + z1)/2), *GUN)
                out(a, [(sg*i0, s0, z0), (sg*i1, s1, z1), (sg*i1, s1 + 0.03, z1), (sg*i0, s0 + 0.03, z0)], (sg*9.0, 1.0, (z0 + z1)/2), *GUN)
    if far:
        return
    z, b, k, s, fl = HULL[-1]
    out(a, [(-b*0.93, s - 0.55, z), (b*0.93, s - 0.55, z), (b*(1 + fl) - 0.09, s, z), (-(b*(1 + fl) - 0.09), s, z)], (0.0, 1.0, -9.0), *IVORY)   # inside of the transom
    box(a, -0.09, 0.09, -1.45, -1.10, -4.6, 2.0, KEEL)                                           # skeg


# ----------------------------------------------------------------------------
# wheelhouse, masts and lights
# ----------------------------------------------------------------------------
def wheelhouse(a, lod):
    near, far = lod == 0, lod == 2
    x1, z0, z1, y0, y1 = 1.05, 1.10, 3.50, 0.90, 3.35
    box(a, -x1, x1, y0, y1, z0, z1, IVORY, skip='y')
    # black-green windows: a band across the front, two each side, one aft beside the door
    out(a, [(-0.92, 2.42, z1 + 0.02), (0.92, 2.42, z1 + 0.02), (0.92, 3.02, z1 + 0.02), (-0.92, 3.02, z1 + 0.02)], (0.0, 2.7, 0.0), *GLASS)
    if far:
        a.tube((0.0, y1, 1.60), (0.0, 7.55, 1.60), 0.05, 0xE8DFC4, 'paint', sides=3, cap=False)
        a.tube((0.0, 3.6, 1.30), (0.0, 4.7, -3.60), 0.05, 0xD2B07C, 'paint', sides=3, cap=False)
        box(a, -0.45, 0.45, 3.80, 3.94, 2.55, 2.75, IVORY)
        return
    for s in (-1, 1):
        for za, zb in ((1.35, 2.25), (2.45, 3.30)):
            out(a, [(s*(x1 + 0.02), 2.42, za), (s*(x1 + 0.02), 2.42, zb), (s*(x1 + 0.02), 3.02, zb), (s*(x1 + 0.02), 3.02, za)], (0.0, 2.7, 2.3), *GLASS)
    out(a, [(-0.85, 2.42, z0 - 0.02), (-0.15, 2.42, z0 - 0.02), (-0.15, 3.02, z0 - 0.02), (-0.85, 3.02, z0 - 0.02)], (0.0, 2.7, 2.3), *GLASS)
    box(a, 0.15, 0.85, 1.05, 3.00, z0 - 0.04, z0, BLAZE, skip='Z')                                # blaze orange door aft
    box(a, -1.22, 1.22, y1, y1 + 0.08, z0 - 0.18, z1 + 0.30, IVORY)                               # roof with a brow over the front windows
    # slim mast with a crosstree, working arm raking aft over the deck with its topping lift, little radar
    ms = 6 if near else 3
    a.tube((0.0, y1 + 0.08, 1.60), (0.0, 7.55, 1.60), 0.055, 0xE8DFC4, 'paint', sides=ms, top=0.03)
    a.tube((0.0, 3.55, 1.30), (0.0, 4.70, -3.60), 0.06, 0xD2B07C, 'paint', sides=ms, top=0.04)
    a.tube((0.0, 7.0, 1.58), (0.0, 4.72, -3.58), 0.012, 0x344754, 'metal', sides=3, cap=False)     # topping lift
    box(a, -0.10, 0.10, 3.43, 3.80, 2.55, 2.75, IVORY, skip='y')                                   # radar pedestal
    box(a, -0.50, 0.50, 3.80, 3.92, 2.58, 2.72, (0xF4EFE2, 'paint'))                               # scanner
    # navigation lights
    lamps = (((0.0, 7.35, 1.70), 0xF4EFE2), ((0.0, 7.62, 1.60), 0xF4EFE2), ((-1.14, 3.52, 2.90), 0xD8422A), ((1.14, 3.52, 2.90), 0x2E9A5A),
             ((0.0, 2.27, -5.52), 0xF4EFE2))
    for c, col in lamps:
        a.box(c, (0.10, 0.12, 0.10), col, 'lamp')
    a.tube((0.0, at(-5.5)[2], -5.52), (0.0, 2.21, -5.52), 0.02, 0xD2B07C, 'paint', sides=4 if near else 3, cap=False)   # stern light post
    if not near:
        return
    for x in (-0.31, 0.31):                                                                       # mullions and frames
        bar(a, (x, 2.42, z1 + 0.02), (x, 3.02, z1 + 0.02), X, Z, 0.07, 0.03, IVORY)
    bar(a, (-0.95, 2.38, z1), (0.95, 2.38, z1), Y, Z, 0.07, 0.06, BUFF)
    for s in (-1, 1):
        bar(a, (s*x1, 2.38, 1.30), (s*x1, 2.38, 3.35), Y, (s, 0.0, 0.0), 0.07, 0.05, BUFF)
        box(a, s*1.14 - 0.09, s*1.14 + 0.09, 3.43, 3.46, 2.78, 3.02, STEEL)                        # light boards
        a.tube((s*0.95, y1 + 0.08, 1.2), (s*0.95, y1 + 0.38, 1.2), 0.018, 0xD2B07C, 'paint', sides=4, cap=False)   # roof handrail
        a.tube((s*0.95, y1 + 0.08, 3.3), (s*0.95, y1 + 0.38, 3.3), 0.018, 0xD2B07C, 'paint', sides=4, cap=False)
        a.tube((s*0.95, y1 + 0.38, 1.2), (s*0.95, y1 + 0.38, 3.3), 0.018, 0xD2B07C, 'paint', sides=4)
        arc(a, (s*(x1 + 0.07), 1.85, 1.75), Z, Y, 0.21, 0.055, 8, 4, BLAZE)                        # life ring on each side
    a.tube((-0.25, 7.0, 1.60), (0.25, 7.0, 1.60), 0.02, 0xE8DFC4, 'paint', sides=4)               # crosstree
    a.tube((0.0, 7.55, 1.60), (0.0, 7.75, 1.60), 0.008, 0x344754, 'metal', sides=3, cap=False)     # whip aerial above the top light
    a.tube((0.0, 4.66, -3.50), (0.0, 4.05, -3.50), 0.01, 0x344754, 'metal', sides=3, cap=False)    # hook fall from the arm
    a.box((0.0, 3.98, -3.50), (0.08, 0.14, 0.08), 0xE8632C, 'paint')
    a.tube((-0.70, y1 + 0.08, 1.45), (-0.70, y1 + 0.75, 1.45), 0.07, 0x2A3036, 'matte', sides=6)   # exhaust stack
    a.tube((0.55, y1 + 0.20, 2.2), (0.55, y1 + 0.20, 2.75), 0.16, 0xF4EFE2, 'paint', sides=8)      # liferaft canister
    box(a, 0.35, 0.75, y1 + 0.08, y1 + 0.12, 2.25, 2.70, STEEL)


# ----------------------------------------------------------------------------
# deck gear
# ----------------------------------------------------------------------------
def gear(a, lod):
    near, far = lod == 0, lod == 2
    if far:
        return
    # black fenders along both sides, held inside x 2.58
    for z in (3.0, 1.2, -0.6, -2.4, -4.2):
        b, k, s, fl = at(z)
        x = min(b*(1 + fl*0.6) + 0.17, 2.42)
        for sg in (-1, 1):
            a.tube((sg*x, 1.02, z), (sg*x, 0.32, z), 0.16, 0x14181C, 'rubber', sides=8 if near else 4)
            if near:
                a.tube((sg*(b*(1 + fl) - 0.04), s + 0.03, z), (sg*x, 1.02, z), 0.012, 0xC9B48A, 'matte', sides=3, cap=False)
    # winch on the working deck, floats in the port quarter, a few creels to starboard: the middle of the deck is left clear
    d = deck_y(-1.4)
    a.tube((0.55, d + 0.42, -1.4), (1.25, d + 0.42, -1.4), 0.20, 0x344754, 'metal', sides=10 if near else 6)
    box(a, 0.45, 1.35, d, d + 0.20, -1.70, -1.10, STEEL, skip='y')
    if near:
        for x in (0.52, 1.28):
            a.tube((x - 0.02, d + 0.42, -1.4), (x + 0.02, d + 0.42, -1.4), 0.30, 0xE8632C, 'paint', sides=10)
            box(a, x - 0.04, x + 0.04, d + 0.20, d + 0.44, -1.52, -1.28, STEEL, skip='y')
        a.tube((0.62, d + 0.42, -1.4), (1.18, d + 0.42, -1.4), 0.24, 0xC9B48A, 'matte', sides=10, cap=False)   # rope on the drum
        box(a, 1.38, 1.62, d, d + 0.38, -1.62, -1.18, (0x2A3036, 'matte'), skip='y')              # motor
    floats = ((-1.55, 0.20, -4.75, 0.20), (-1.20, 0.19, -5.00, 0.19), (-1.62, 0.17, -4.35, 0.17), (-1.15, 0.18, -4.55, 0.18), (-1.40, 0.52, -4.78, 0.19),
              (-1.30, 0.50, -4.45, 0.17), (-0.85, 0.17, -4.90, 0.17))
    dq = deck_y(-4.7)
    for i, (x, y, z, r) in enumerate(floats if near else floats[:4]):
        lump(a, (x, dq + y, z), r, 0xE8632C if i % 3 else 0xD2B07C, 0xF08A4A if i % 3 else 0xE4D7B6, rot=0.6*i, fine=near)
    pots = ((1.25, 0.0, -4.75), (1.25, 0.0, -4.05), (1.25, 0.42, -4.40), (0.55, 0.0, -4.85))
    for i, (x, y, z) in enumerate(pots if near else pots[:2]):
        box(a, x - 0.30, x + 0.30, dq + y, dq + y + 0.40, z - 0.33, z + 0.33, (0x3A4A40, 'matte'), skip='y')
        if near:
            box(a, x - 0.31, x + 0.31, dq + y + 0.17, dq + y + 0.23, z - 0.34, z + 0.34, (0xE8632C, 'paint'), skip='yY')   # blaze rope round the creel
    # safety rails: a pulpit round the high bow and a rail round the stern quarters
    rs = 4 if near else 3
    for zs, top in (((5.55, 4.95, 4.3, 3.65), 0.55), ((-3.2, -4.3, -5.45), 0.50)):
        prev = {}
        for i, z in enumerate(zs):
            if not near and i % 2 and i < len(zs) - 1:
                continue
            for sg in (-1, 1):
                p = (sg*rail_x(z), at(z)[2] + 0.03, z)
                q = add(p, Y, top)
                a.tube(p, q, 0.018, 0xD2B07C, 'paint', sides=rs, cap=False)
                if sg in prev:
                    a.tube(prev[sg], q, 0.018, 0xD2B07C, 'paint', sides=rs, cap=False)
                prev[sg] = q
        z = zs[0] if top > 0.52 else zs[-1]                                                      # across the bow, and across the transom
        a.tube((-rail_x(z), at(z)[2] + 0.03 + top, z), (rail_x(z), at(z)[2] + 0.03 + top, z), 0.018, 0xD2B07C, 'paint', sides=rs, cap=False)
    # mooring bollards on the gunwale at the four fairleads
    if not near:
        return
    for mx, my, mz in (MOOR_F, MOOR_A):
        for sg in (-1, 1):
            a.box((sg*mx, my - 0.10, mz), (0.12, 0.20, 0.22), 0x2A3036, 'metal')
    # hatch, fish boxes, a coil of rope and the anchor on the foredeck
    dm = deck_y(0.0)
    box(a, -0.55, 0.55, dm, dm + 0.14, -0.45, 0.55, BUFF, skip='y')
    box(a, -0.50, 0.50, dm + 0.14, dm + 0.17, -0.40, 0.50, STEEL)
    for i, (x, z) in enumerate(((-1.35, -2.4), (-1.35, -1.75), (-1.33, -2.08))):
        y = dm + (0.22 if i == 2 else 0.0)
        box(a, x - 0.38, x + 0.38, y, y + 0.22, z - 0.28, z + 0.28, ((0x2F6FD6, 0xE8632C, 0x2F6FD6)[i], 'paint'), skip='y')
    arc(a, (-0.35, deck_y(-3.4) + 0.05, -3.4), X, Z, 0.28, 0.05, 10, 4, ROPE)
    arc(a, (-0.35, deck_y(-3.4) + 0.13, -3.4), X, Z, 0.22, 0.045, 10, 4, ROPE)
    df = deck_y(4.6)
    a.tube((0.0, df + 0.06, 4.15), (0.0, df + 0.06, 5.05), 0.035, 0x2A3036, 'metal', sides=5)
    a.tube((-0.32, df + 0.06, 5.0), (0.32, df + 0.06, 5.0), 0.035, 0x2A3036, 'metal', sides=5)
    for s in (-1, 1):
        a.tube((s*0.32, df + 0.06, 5.0), (s*0.20, df + 0.06, 4.72), 0.03, 0x2A3036, 'metal', sides=4)
    box(a, -0.22, 0.22, df, df + 0.30, 3.75, 4.05, STEEL, skip='y')                                # windlass


def creeler(a, lod):
    a.part('body', (0.0, 0.0, 0.0))
    hull(a, lod)
    wheelhouse(a, lod)
    gear(a, lod)


def create(a):
    for lod in (0, 1, 2):
        a.asset('creeler', lod)
        creeler(a, lod)
