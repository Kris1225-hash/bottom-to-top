"""Bottom to Top · group 43 · The working quay: pots, fishboxes, lifering, drying. One part 'body' each, two levels.

Pivot at ground centre, the most interesting side towards +Z, everything standing on y 0.

pots       2.06 x 1.17 x 1.10 allowed; uses x -0.82..1.01, y 0..0.78, z -0.50..0.55: two creels on the paving at slight
           angles, a third stacked across them, two corded marker buoys to the right, a coil of rope in front
fishboxes  1.76 x 1.26 x 1.04 allowed; uses x -0.88..0.88, y 0..1.08, z -0.50..0.50: pallet with two closed boxes and an
           open tray of ice and fish on the left, an offset stack of four empty pale blue boxes on the right
lifering   0.95 x 1.87 x 0.34 allowed; uses x -0.47..0.47, y 0..1.87, z -0.14..0.20: ring centre (0, 1.25, 0.10),
           outer radius 0.34, a real opening of radius 0.20; zinc hood above; post at the back, no backboard: the
           ring hangs on two pegs from a cross arm, with clear air through the hole either side of the post
drying     2.26 x 1.94 x 0.94 allowed; uses x -1.10..1.10, y 0..1.87, z -0.46..0.46: top rail at y 1.80; net over the
           right-hand three quarters, hanging lower in front than behind; rope coil over the bare left end.
           The net is an open diamond mesh of 20 mm ribbons (35 mm at LOD 1), about 0.12 x 0.2 m between knots
"""
from math import cos, sin, tau, pi, sqrt

ROPE, NET, NET2, RUST, ZINC, WHITE, ORANGE = (0xD8BA80, 'matte'), (0x1D5347, 'matte'), (0x286355, 'matte'), (0x98432B, 'metal'), (0x7C8989, 'metal'), (0xDFDCCF, 'paint'), (0xEC582B, 'paint')
TIMBER, TIMBER_D, YELLOW, OCHRE, BLUE = (0x8C7B66, 'matte'), (0x6E604F, 'matte'), (0xE7B52E, 'paint'), (0xC78133, 'matte'), (0xABC1C2, 'paint')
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


def both(a, pts, col, mat='matte'):
    """Thin sheet drawn on both faces."""
    a.face(list(pts), col, mat)
    a.face(list(pts[::-1]), col, mat)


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


def arc(a, c, u, v, R, r, segs, sides, tone, t0=0.0, t1=tau):
    """Round-section ring or part ring in the plane of u and v, centred on c; tone(s) gives the key of segment s."""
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
            out(a, [p[k], p[j], q[j], q[k]], mid, *tone(s))


def lump(a, c, rad, col, col2, rot=0.0, fine=True, mat='matte'):
    """Rounded mass with radii rad: 16 facets, or 8 at distance; col2 colours the crown."""
    rx, ry, rz = rad
    bot, top = add(c, Y, -ry), add(c, Y, ry)
    if fine:
        lo = [(c[0] + 0.86*rx*cos(rot + tau*k/4), c[1] - 0.45*ry, c[2] + 0.86*rz*sin(rot + tau*k/4)) for k in range(4)]
        hi = [(c[0] + 0.86*rx*cos(rot + tau*k/4), c[1] + 0.42*ry, c[2] + 0.86*rz*sin(rot + tau*k/4)) for k in range(4)]
        for k in range(4):
            j = (k + 1) % 4
            out(a, [bot, lo[k], lo[j]], c, col, mat)
            out(a, [lo[k], lo[j], hi[j], hi[k]], c, col, mat)
            out(a, [hi[k], hi[j], top], c, col2, mat)
    else:
        eq = [(c[0] + rx*cos(rot + tau*k/4), c[1], c[2] + rz*sin(rot + tau*k/4)) for k in range(4)]
        for k in range(4):
            j = (k + 1) % 4
            out(a, [bot, eq[k], eq[j]], c, col, mat)
            out(a, [eq[k], eq[j], top], c, col2, mat)


# ----------------------------------------------------------------------------
# pots
# ----------------------------------------------------------------------------
def creel(a, o, yaw, L, near):
    """D-section creel standing on o with its length along the yawed axis: net skin, hoops, rods, one visible entrance."""
    ux, uz = cos(yaw), sin(yaw)
    P = lambda u, v, y: (o[0] + u*ux - v*uz, o[1] + y, o[2] + u*uz + v*ux)
    prof = [(-0.25, 0.0), (-0.25, 0.12), (-0.18, 0.30), (0.0, 0.38), (0.18, 0.30), (0.25, 0.12), (0.25, 0.0)] if near else \
           [(-0.25, 0.0), (-0.25, 0.12), (0.0, 0.38), (0.25, 0.12), (0.25, 0.0)]
    us = [-L/2, 0.0, L/2] if near else [-L/2, L/2]
    inside = P(0.0, 0.0, 0.15)
    for i in range(len(us) - 1):
        for k in range(len(prof) - 1):
            out(a, [P(us[i], *prof[k]), P(us[i], *prof[k + 1]), P(us[i + 1], *prof[k + 1]), P(us[i + 1], *prof[k])], inside, *(NET if (i + k) % 2 else NET2))
    for u in (-L/2, L/2):
        cap(a, [P(u, *q) for q in prof], inside, (0x16443A, 'matte'))
    n = 8 if near else 6                                                                       # the entrance: a dark eye in a rope ring
    eye = [P(L/2 + 0.012, 0.085*cos(tau*k/n), 0.19 + 0.085*sin(tau*k/n)) for k in range(n)]
    cap(a, eye, inside, (0x0E1A18, 'matte'))
    if not near:
        return
    out(a, [P(-L/2, -0.25, 0.0), P(L/2, -0.25, 0.0), P(L/2, 0.25, 0.0), P(-L/2, 0.25, 0.0)], P(0.0, 0.0, 1.0), 0x16443A, 'matte')   # base
    d = unit(sub(P(1.0, 0.0, 0.0), P(0.0, 0.0, 0.0)))
    v = unit(sub(P(0.0, 1.0, 0.0), P(0.0, 0.0, 0.0)))
    arc(a, P(L/2 + 0.012, 0.0, 0.19), v, Y, 0.085, 0.016, 6, 3, lambda s: ROPE)
    for u in us:                                                                               # three hoops
        for k in range(len(prof) - 1):
            a.tube(P(u, *prof[k]), P(u, *prof[k + 1]), 0.016, 0x98432B, 'metal', sides=3, cap=False)
    for k in (0, 2, 3, 4, 6):                                                                  # corner and top rods
        a.tube(P(-L/2, *prof[k]), P(L/2, *prof[k]), 0.014, 0x7C8989, 'metal', sides=3, cap=False)


def buoy(a, c, r, col, col2, near):
    lump(a, c, (r, r*1.15, r), col, col2, rot=0.4, fine=near, mat='paint')
    if near:
        a.tube(add(c, Y, r*1.1), add(c, Y, r*1.1 + 0.06), 0.03, 0x1D232B, 'matte', sides=5)       # eye on top for the cord


def pots(a, lod):
    near = lod == 0
    creel(a, (-0.44, 0.0, -0.02), 0.21, 0.66, near)
    creel(a, (0.30, 0.0, 0.03), -0.17, 0.66, near)
    creel(a, (-0.07, 0.36, 0.0), 1.50, 0.70, near)                                              # stacked across the other two
    buoy(a, (0.84, 0.17, 0.24), 0.15, 0xEC582B, 0xF08A4A, near)
    buoy(a, (0.86, 0.15, -0.22), 0.13, 0xE7B52E, 0xF2D06A, near)
    # cords from the buoys back to the pots, and a coil of rope in front
    a.tube((0.84, 0.36, 0.24), (0.58, 0.20, 0.16), 0.014, 0xD8BA80, 'matte', sides=3, cap=False)
    a.tube((0.86, 0.32, -0.22), (0.60, 0.20, -0.14), 0.014, 0xD8BA80, 'matte', sides=3, cap=False)
    arc(a, (0.02, 0.03, 0.42), X, Z, 0.10, 0.03, 10 if near else 5, 4 if near else 3, lambda s: ROPE)
    if near:
        arc(a, (0.03, 0.085, 0.42), X, Z, 0.085, 0.028, 10, 4, lambda s: ROPE)
        a.tube((0.12, 0.03, 0.44), (0.40, 0.02, 0.50), 0.014, 0xD8BA80, 'matte', sides=3, cap=False)


# ----------------------------------------------------------------------------
# fishboxes
# ----------------------------------------------------------------------------
def fishbox(a, x0, x1, y0, h, z0, z1, key, top, near, lip=0.02):
    """Insulated box with a raised lip; top opens it: rim, inner walls and floor."""
    box(a, x0, x1, y0, y0 + h - 0.05, z0, z1, key, skip='yY')
    box(a, x0 - lip, x1 + lip, y0 + h - 0.05, y0 + h, z0 - lip, z1 + lip, key, skip='Y' if near else 'yY')
    y1 = y0 + h
    if top:
        w = 0.035
        outer = [(x0 - lip, y1, z0 - lip), (x1 + lip, y1, z0 - lip), (x1 + lip, y1, z1 + lip), (x0 - lip, y1, z1 + lip)]
        inner = [(x0 + w, y1, z0 + w), (x1 - w, y1, z0 + w), (x1 - w, y1, z1 - w), (x0 + w, y1, z1 - w)]
        if not near:
            out(a, outer, (0.0, -9.0, 0.0), *key)
            return
        low = [(p[0], y1 - 0.09, p[2]) for p in inner]
        c = ((x0 + x1)/2, y1 + 1.0, (z0 + z1)/2)
        for k in range(4):
            j = (k + 1) % 4
            out(a, [outer[k], outer[j], inner[j], inner[k]], (0.0, -9.0, 0.0), *key)
            m = cen([inner[k], inner[j], low[j], low[k]])
            out(a, [inner[k], inner[j], low[j], low[k]], (2*m[0] - c[0], m[1], 2*m[2] - c[2]), 0xC9C6BA, 'matte')   # inner walls look into the box
        out(a, low, (0.0, -9.0, 0.0), 0xBDBAAE, 'matte')
    elif near:
        out(a, [(x0 - lip, y1, z0 - lip), (x1 + lip, y1, z0 - lip), (x1 + lip, y1, z1 + lip), (x0 - lip, y1, z1 + lip)], (0.0, -9.0, 0.0), *key)


def fishboxes(a, lod):
    near = lod == 0
    # low pallet on the left
    if near:
        for z in (-0.44, 0.0, 0.44):
            box(a, -0.86, 0.02, 0.0, 0.08, z - 0.05, z + 0.05, TIMBER_D, skip='y')
        for i in range(5):
            x = -0.86 + 0.195*i
            box(a, x, x + 0.10, 0.08, 0.11, -0.50, 0.50, TIMBER, skip='y')
    else:
        box(a, -0.86, 0.02, 0.0, 0.11, -0.50, 0.50, TIMBER, skip='y')
    # two closed boxes and an open tray of ice with the catch on top
    fishbox(a, -0.82, -0.02, 0.11, 0.30, -0.30, 0.30, WHITE, False, near)
    fishbox(a, -0.80, 0.00, 0.41, 0.30, -0.28, 0.32, WHITE, False, near)
    fishbox(a, -0.83, -0.03, 0.71, 0.24, -0.31, 0.29, WHITE, True, near)
    if near:
        for x in (-0.845, -0.005):                                                             # dark hand holds in the ends
            for y in (0.27, 0.57):
                box(a, x - 0.012, x + 0.012, y, y + 0.05, -0.10, 0.10, (0x1D232B, 'matte'))
        ice = (0xE6F0F0, 'matte')
        cy = 0.90
        rim = [(-0.79 + 0.72*(k % 4)/3 if k < 4 else -0.07 - 0.72*(k % 4)/3, cy, -0.27 if k < 4 else 0.25) for k in range(8)]
        for k in range(8):                                                                     # a mound of ice
            out(a, [rim[k], rim[(k + 1) % 8], (-0.43, cy + 0.07, -0.01)], (-0.43, 0.0, 0.0), 0xE6F0F0 if k % 2 else 0xD4E4E6, 'matte')
        for i, (x, z, r) in enumerate(((-0.62, 0.10, 0.6), (-0.42, -0.12, -0.3), (-0.24, 0.12, 0.2), (-0.52, -0.02, 1.1), (-0.30, -0.08, -0.9))):
            d, s = (cos(r), 0.0, sin(r)), (-sin(r), 0.0, cos(r))                                # the catch: five fish on the ice
            c = (x, cy + 0.085, z)
            nose, tail, top, bot = add(c, d, 0.15), add(c, d, -0.13), add(c, Y, 0.03), add(c, Y, -0.02)
            for sd in (1, -1):
                side = add(c, s, 0.04*sd)
                out(a, [nose, top, side], c, 0x5E737D, 'metal')
                out(a, [top, tail, side], c, 0x5E737D, 'metal')
                out(a, [nose, side, bot], c, 0xB7C8CD, 'metal')
                out(a, [side, tail, bot], c, 0xB7C8CD, 'metal')
            both(a, (tail, add(add(tail, d, -0.06), Y, 0.035), add(add(tail, d, -0.06), Y, -0.03)), 0x5E737D, 'metal')
    else:
        out(a, [(-0.79, 0.93, -0.27), (-0.07, 0.93, -0.27), (-0.07, 0.93, 0.25), (-0.79, 0.93, 0.25)], (0.0, -9.0, 0.0), 0xE6F0F0, 'matte')
    # the empty stack: four pale blue boxes, offset to the right and a little askew
    for i in range(4 if near else 1):
        dx = 0.015*((i*2) % 3 - 1)
        h = 0.27 if near else 1.08
        fishbox(a, 0.26 + dx, 0.84 + dx, 0.27*i, h, -0.34 + 0.02*(i % 2), 0.06 + 0.02*(i % 2), BLUE, i == 3 or not near, near)
    if near:
        box(a, 0.30, 0.82, 0.0, 0.06, 0.16, 0.48, (0xE7B52E, 'paint'), skip='y')                  # a mustard lid lying beside the stack
        box(a, 0.28, 0.84, 0.06, 0.085, 0.14, 0.50, (0xE7B52E, 'paint'), skip='y')
        a.tube((0.10, 0.11, 0.38), (0.10, 0.30, 0.44), 0.03, 0x7C8989, 'metal', sides=5)          # ice scoop leaning on the pallet
        box(a, 0.05, 0.15, 0.30, 0.42, 0.40, 0.48, ZINC, skip='y')


# ----------------------------------------------------------------------------
# lifering
# ----------------------------------------------------------------------------
def lifering(a, lod):
    near = lod == 0
    box(a, -0.06, 0.06, 0.0, 1.80, -0.14, -0.02, TIMBER, skip='y')                              # weathered post
    # no backboard: a cross arm on the post carries two pegs, and the ring hangs on them in free space in front of the post
    a.beam((-0.17, 1.40, -0.05), (0.17, 1.40, -0.05), 0.05, 0x6E604F, 'matte', depth=0.05)
    # the ring itself: a true torus with four off-white webbing bands
    segs = 24 if near else 12
    band = (lambda s: WHITE if s % 6 == 0 else ORANGE) if near else (lambda s: WHITE if s % 3 == 0 else ORANGE)
    arc(a, (0.0, 1.25, 0.10), X, Y, 0.27, 0.07, segs, 8 if near else 3, band, tau/48 if near else tau/24, tau + (tau/48 if near else tau/24))
    # sloping zinc hood
    hood = [(-0.47, 1.87, -0.14), (0.47, 1.87, -0.14), (0.47, 1.74, 0.20), (-0.47, 1.74, 0.20)]
    hb = [add(p, Y, -0.03) for p in hood]
    hc = cen(hood + hb)
    out(a, hood, hc, *ZINC)
    out(a, hb, hc, 0x5F6B6B, 'metal')
    if not near:
        return
    for k in range(4):
        out(a, [hood[k], hood[(k + 1) % 4], hb[(k + 1) % 4], hb[k]], hc, *ZINC)
    for s in (-1, 1):                                                                          # hood cheeks, and struts from the post up to the hood
        out(a, [(s*0.44, 1.84, -0.13), (s*0.44, 1.72, 0.18), (s*0.44, 1.60, -0.13)], (0.0, 1.7, 0.0), *ZINC)
        out(a, [(s*0.44, 1.84, -0.13), (s*0.44, 1.60, -0.13), (s*0.44, 1.72, 0.18)], (s*2.0, 1.7, 0.0), 0x5F6B6B, 'metal')
        a.beam((s*0.05, 1.58, -0.08), (s*0.34, 1.80, -0.06), 0.04, 0x7C8989, 'metal', depth=0.03)
        a.tube((s*0.135, 1.40, -0.05), (s*0.135, 1.42, 0.17), 0.016, 0x7C8989, 'metal', sides=4)   # pegs inside the top of the ring
    # thin grab line looped round the ring, tied in at the four bands
    for k in range(4):
        t = tau*k/4 + tau/24                                                                   # the middle of each webbing band
        arc(a, (0.0, 1.25, 0.10), X, Y, 0.385, 0.013, 4, 3, lambda s: ROPE, t + 0.13, t + tau/4 - 0.13)
        d = (cos(t), sin(t), 0.0)
        a.tube(add((0.0, 1.25, 0.10), d, 0.33), add((0.0, 1.25, 0.10), d, 0.39), 0.014, 0xD8BA80, 'matte', sides=3)
    box(a, -0.09, 0.09, 0.0, 0.05, -0.14, 0.01, ZINC, skip='y')                                  # shoe at the foot of the post


# ----------------------------------------------------------------------------
# drying
# ----------------------------------------------------------------------------
def drying(a, lod):
    near = lod == 0
    # timber frame: two splayed trestle ends, a top rail and stretchers
    for x in (-1.0, 1.0):
        for s in (-1, 1):
            a.beam((x, 0.0, s*0.41), (x, 1.83, s*0.03), 0.07, 0x8C7B66, 'matte', depth=0.07)
        if near:
            a.beam((x, 0.62, -0.28), (x, 0.62, 0.28), 0.06, 0x6E604F, 'matte', depth=0.05)
    a.beam((-1.08, 1.80, 0.0), (1.08, 1.80, 0.0), 0.08, 0x6E604F, 'matte', depth=0.08)
    if near:
        a.beam((-1.0, 0.62, 0.0), (1.0, 0.62, 0.0), 0.05, 0x8C7B66, 'matte', depth=0.06)
        a.beam((-1.0, 0.66, 0.0), (-0.45, 1.76, 0.0), 0.05, 0x8C7B66, 'matte', depth=0.04)       # raking brace at the bare end
    # the net: over the rail from x -0.55 to 0.94, falling unevenly, lower in front than behind, with two folds
    n = 12 if near else 4
    xs = [-0.55 + 1.49*i/n for i in range(n + 1)]

    def front(x, r):
        w = 0.5 + 0.5*sin(4.3*x + 0.6)
        fold = 0.07*max(0.0, 1.0 - abs(x - 0.15)/0.16) + 0.06*max(0.0, 1.0 - abs(x + 0.33)/0.12)
        if r == 0:
            return (x, 1.85, 0.03)
        if r == 1:
            return (x, 1.30 + 0.08*w, 0.15 + 0.04*sin(7.0*x) + fold)
        if r == 2:
            return (x, 0.80 + 0.12*w, 0.25 + 0.05*sin(5.0*x + 1.0) + fold)
        return (x, 0.22 + 0.30*w + 0.10*sin(9.0*x), 0.29 + 0.04*sin(6.0*x + 2.0) + fold)       # z 0.40 at most

    def rear(x, r):
        w = 0.5 + 0.5*sin(3.1*x + 2.0)
        if r == 0:
            return (x, 1.85, -0.03)
        if r == 1:
            return (x, 1.42 + 0.10*w, -0.13 - 0.03*sin(6.0*x))
        return (x, 1.02 + 0.22*w, -0.20 - 0.04*sin(4.0*x + 1.0))
    def on(fn, keys, x, t):
        """Point on a drape at x, t of the way down it (0 at the rail, 1 at the foot), between its key rows."""
        k = min(int(t*keys), keys - 1)
        p, q, f = fn(x, k), fn(x, k + 1), t*keys - k
        return (p[0] + (q[0] - p[0])*f, p[1] + (q[1] - p[1])*f, p[2] + (q[2] - p[2])*f)

    def ribbon(p, q, w, col):
        """One strand of the net: a narrow flat ribbon from p to q, drawn on both faces."""
        s = unit(cross(sub(q, p), Z))
        both(a, [add(p, s, -w/2), add(p, s, w/2), add(q, s, w/2), add(q, s, -w/2)], col)

    # an open diamond mesh on the draped shape: the water shows through between the strands
    w = 0.02 if near else 0.035
    for fn, keys, rows in ((front, 3, 7 if near else 3), (rear, 2, 4 if near else 1)):
        for i in range(n):
            for j in range(rows):
                t0, t1 = j/rows, (j + 1)/rows
                ribbon(on(fn, keys, xs[i], t0), on(fn, keys, xs[i + 1], t1), w, 0x1D5347)
                ribbon(on(fn, keys, xs[i + 1], t0), on(fn, keys, xs[i], t1), w, 0x286355)
            if near or fn is front:                                                            # heavier foot rope along the hem
                ribbon(on(fn, keys, xs[i], 1.0), on(fn, keys, xs[i + 1], 1.0), 0.03 if near else 0.04, 0xD8BA80)
    if near:
        for i in range(n):                                                                     # the head of the net lies solid over the rail
            both(a, [front(xs[i], 0), front(xs[i + 1], 0), rear(xs[i + 1], 0), rear(xs[i], 0)], 0x245B4E)
    # ochre corks along the front foot of the net
    for i in range(0, n + 1, 2 if near else 2):
        if near or i < 5:
            p = front(xs[i], 3)
            lump(a, (p[0], p[1] + 0.01, p[2]), (0.045, 0.05, 0.045) if near else (0.06, 0.065, 0.06), 0xC78133, 0xD9A14A, rot=0.5*i, fine=False)
    # a coil of rope hung over the bare left end of the rail
    arc(a, (-0.82, 1.62, 0.02), X, Y, 0.17, 0.035, 10 if near else 5, 4 if near else 3, lambda s: ROPE)
    if near:
        arc(a, (-0.80, 1.60, 0.07), X, Y, 0.15, 0.03, 10, 4, lambda s: ROPE)
        a.tube((-0.78, 1.45, 0.05), (-0.70, 1.02, 0.08), 0.014, 0xD8BA80, 'matte', sides=3, cap=False)   # the tail hanging down
        lump(a, (0.55, 0.10, 0.36), (0.20, 0.10, 0.08), 0x1D5347, 0x286355, rot=0.3)             # the foot of the net bunched on the paving
        a.tube((0.20, 0.03, 0.40), (0.34, 0.03, 0.43), 0.012, 0xDFDCCF, 'matte', sides=4)        # mending needle


def create(a):
    for name, build in (('pots', pots), ('fishboxes', fishboxes), ('lifering', lifering), ('drying', drying)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
