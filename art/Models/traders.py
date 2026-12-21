"""Bottom to Top · group 39 · Inside Coinage: recordfair, escapement, pasties, posies. One part 'body' each, two levels.

Every stall shares one frame. Origin on the floor under the centre of the counter, +Z towards the shoppers.

footprint  x +-1.92, z +-0.56; counter front z +0.53; worktop y 0.94; nothing behind z -0.56
SIGN       flat dark enamel panel, centre (0, 2.36, 0.37), 2.45 wide x 0.31 high, facing +Z, the same on all four;
           accent frame round it to x +-1.29, y 2.155..2.565; two uprights at x +-1.26, z 0.31 from the worktop
clear      |x| < 0.44 carries nothing above y 1.34 between the worktop and the sign
recordfair TURNTABLE top y 1.085 centred (1.12, 0): clear of everything within radius 0.26; pivot, rest and buttons at
           x >= 1.44, no arm (the engine's). Its sign uprights stand at the back, z -0.495, with braced arms to the frame
"""
from math import cos, sin, tau, pi, sqrt

HARD, HARD_D, HONEY, PINE = (0x8A5A3A, 'matte'), (0x714433, 'matte'), (0xC39051, 'matte'), (0xD7B476, 'matte')
OXBLOOD, TEALP, NAVY, ACC = 0x873929, 0x145355, 0x213954, ('accent', 'paint')
STEEL, BRASS, INK, ZINC, CREAM = (0x344754, 'metal'), (0xC9A24A, 'metal'), (0x1D232B, 'matte'), (0x8E9A94, 'metal'), (0xF4EFE2, 'matte')
MAGENTA, ELECTRIC, SAFFRON, KRAFT = 0xC8327A, 0x2F6FD6, 0xECA830, 0xB98F5E
SIGN = (0.0, 2.36, 0.37)
TURNTABLE = (1.12, 1.085, 0.0)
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


def both(a, pts, col):
    a.face(list(pts), col, 'leaf')
    a.face(list(pts[::-1]), col, 'leaf')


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


def turn(a, cx, cz, prof, n, tones, bottom=None):
    """Body of revolution about a vertical axis; r = 0 closes to a point; a flat band (equal y) looks upward."""
    def ring(y, r):
        return [(cx + r*cos(tau*k/n), y, cz + r*sin(tau*k/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q = ring(y0, r0), ring(y1, r1)
        c = (cx, y0 - 1.0, cz) if y0 == y1 else (cx, (y0 + y1)/2, cz)
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    if bottom:
        cap(a, ring(*prof[0]), (cx, prof[1][0], cz), bottom)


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


def basis(n):
    u = cross(n, Y)
    u = unit(u if dot(u, u) > 0.01 else cross(n, Z))
    return u, cross(n, u)


def head(a, p, n, r, h, col, fine=True):
    """Flower head on the direction n: four dished petals round a yellow eye (8 triangles), or a pyramid (4)."""
    u, v = basis(n)
    back = add(p, n, -0.05)
    if not fine:
        base = [add(add(p, u, r*cos(tau*k/4)), v, r*sin(tau*k/4)) for k in range(4)]
        for k in range(4):
            out(a, [base[k], base[(k + 1) % 4], add(p, n, h)], back, col, 'leaf')
        return
    rim = [add(add(add(p, u, r*cos(tau*k/4)), v, r*sin(tau*k/4)), n, 0.35*h) for k in range(4)]
    eye = [add(add(add(p, u, 0.4*r*cos(tau*(k + 0.5)/4)), v, 0.4*r*sin(tau*(k + 0.5)/4)), n, 0.12*h) for k in range(4)]
    for k in range(4):
        out(a, [p, rim[k], rim[(k + 1) % 4]], back, col, 'leaf')
        out(a, [eye[k], eye[(k + 1) % 4], add(p, n, h)], back, SAFFRON, 'leaf')


def cover(a, o, ex, ey, design, c0, c1, c2):
    """Record sleeve artwork tiled in one plane on the unit square o + u*ex + v*ey. Original geometric designs:
    0 disc on a field, 1 hourglass, 2 four bands, 3 square in a square, 4 peak."""
    P = lambda u, v: add(add(o, ex, u), ey, v)
    back = add(P(0.5, 0.5), cross(ex, ey), -1.0)
    f = lambda pts, col: out(a, [P(*q) for q in pts], back, col, 'paint')
    if design == 0:
        ring = [(0.5 + 0.33*cos(tau*k/8), 0.5 + 0.33*sin(tau*k/8)) for k in range(8)]
        edge = [(1.0, 0.5), (1.0, 1.0), (0.5, 1.0), (0.0, 1.0), (0.0, 0.5), (0.0, 0.0), (0.5, 0.0), (1.0, 0.0)]
        for k in range(8):
            j = (k + 1) % 8
            f([(0.5, 0.5), ring[k], ring[j]], c1 if k % 2 else c2)
            f([ring[k], ring[j], edge[j], edge[k]], c0)
    elif design == 1:
        cs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
        for k in range(4):
            f([(0.5, 0.5), cs[k], cs[(k + 1) % 4]], c1 if k % 2 else c0)
    elif design == 2:
        for k, col in enumerate((c0, c1, c2, c1)):
            f([(0.0, 0.25*k), (1.0, 0.25*k), (1.0, 0.25*k + 0.25), (0.0, 0.25*k + 0.25)], col)
    elif design == 3:
        i, o4 = [(0.28, 0.28), (0.72, 0.28), (0.72, 0.72), (0.28, 0.72)], [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
        for k in range(4):
            j = (k + 1) % 4
            f([o4[k], o4[j], i[j], i[k]], c0 if k % 2 else c2)
        f([i[0], i[1], i[2]], c1)
        f([i[0], i[2], i[3]], c0)
    else:
        f([(0.0, 0.0), (1.0, 0.0), (0.5, 0.85)], c1)
        f([(0.0, 0.0), (0.5, 0.85), (0.5, 1.0), (0.0, 1.0)], c0)
        f([(1.0, 0.0), (1.0, 1.0), (0.5, 1.0), (0.5, 0.85)], c2)


# ----------------------------------------------------------------------------
# the shared stall: heavy counter on folding supports, enamel sign on two uprights
# ----------------------------------------------------------------------------
def stall(a, near, sign, style, post_z=0.31):
    """post_z: where the two sign uprights stand. 0.31 puts them straight behind the sign; a negative value stands
    them at the back of the worktop and carries the sign forward on braced arms."""
    # worktop: hardwood with weathered honey edges
    mid = (0.0, 0.915, 0.0)
    out(a, [(-1.92, 0.94, -0.56), (1.92, 0.94, -0.56), (1.92, 0.94, 0.56), (-1.92, 0.94, 0.56)], mid, *HARD)
    for q in ([(-1.92, 0.89, 0.56), (1.92, 0.89, 0.56), (1.92, 0.94, 0.56), (-1.92, 0.94, 0.56)],
              [(-1.92, 0.89, -0.56), (1.92, 0.89, -0.56), (1.92, 0.94, -0.56), (-1.92, 0.94, -0.56)],
              [(-1.92, 0.89, -0.56), (-1.92, 0.89, 0.56), (-1.92, 0.94, 0.56), (-1.92, 0.94, -0.56)],
              [(1.92, 0.89, -0.56), (1.92, 0.89, 0.56), (1.92, 0.94, 0.56), (1.92, 0.94, -0.56)],
              [(-1.92, 0.89, -0.56), (1.92, 0.89, -0.56), (1.92, 0.89, 0.56), (-1.92, 0.89, 0.56)]):
        out(a, q, mid, *HONEY)
    # boarded front at z 0.53 with an enamel trim rail
    n = 9 if near else 1
    for i in range(n):
        x0, x1 = -1.86 + 3.72*i/n, -1.86 + 3.72*(i + 1)/n
        out(a, [(x0, 0.10, 0.53), (x1, 0.10, 0.53), (x1, 0.89, 0.53), (x0, 0.89, 0.53)], (0.0, 0.5, 0.0), *(HARD_D if i % 2 else HARD))
    if near:
        bar(a, (-1.86, 0.80, 0.53), (1.86, 0.80, 0.53), Y, Z, 0.07, 0.02, ACC)
    # folding supports, different on every stall
    for s in (-1, 1):
        x = s*1.66
        if style == 0:                                                                         # crossed trestle legs
            a.beam((x, 0.0, 0.44), (x, 0.89, -0.44), 0.07, 0x714433, 'matte', depth=0.05)
            a.beam((x + s*0.06, 0.0, -0.44), (x + s*0.06, 0.89, 0.44), 0.07, 0x714433, 'matte', depth=0.05)
        elif style == 1:                                                                       # square legs with a raking brace
            for z in (-0.46, 0.44):
                box(a, x - 0.04, x + 0.04, 0.0, 0.89, z - 0.04, z + 0.04, HARD_D, skip='yY')
            if near:
                a.beam((x, 0.12, -0.44), (x, 0.80, 0.42), 0.05, 0xC39051, 'matte', depth=0.04)
        elif style == 2:                                                                       # hinged end boards
            box(a, x - 0.025, x + 0.025, 0.0, 0.89, -0.50, 0.50, HARD_D, skip='yY')
            if near:
                for y in (0.25, 0.70):
                    a.box((x + s*0.03, y, 0.47), (0.02, 0.10, 0.06), 0xC9A24A, 'metal')
        else:                                                                                  # A-frames with a shelf rail
            a.beam((x, 0.0, 0.46), (x, 0.89, 0.10), 0.07, 0x714433, 'matte', depth=0.05)
            a.beam((x, 0.0, -0.46), (x, 0.89, -0.10), 0.07, 0x714433, 'matte', depth=0.05)
            if near:
                a.beam((x, 0.38, -0.31), (x, 0.38, 0.31), 0.05, 0xC39051, 'matte', depth=0.04)
    if near:
        a.beam((-1.66, 0.30, 0.0), (1.66, 0.30, 0.0), 0.06, 0x714433, 'matte', depth=0.04)       # long stretcher
    # the sign: flat enamel panel in an accent frame on two metal uprights
    box(a, -1.225, 1.225, 2.205, 2.515, 0.33, 0.37, (sign, 'paint'))
    for s in (-1, 1):
        a.tube((s*1.26, 0.94, post_z), (s*1.26, 2.56, post_z), 0.022, 0x344754, 'metal', sides=6 if near else 3)
        if post_z < 0.3:                                                                       # arms from the rear posts to the back of the frame
            for y in (2.24, 2.50):
                a.beam((s*1.26, y, post_z), (s*1.26, y, 0.33), 0.03, 0x344754, 'metal', depth=0.03)
            if near:
                a.beam((s*1.26, 1.92, post_z), (s*1.26, 2.24, 0.20), 0.025, 0x344754, 'metal', depth=0.025)   # raking brace
    if not near:
        return
    box(a, -1.29, 1.29, 2.515, 2.565, 0.325, 0.385, ACC)
    box(a, -1.29, 1.29, 2.155, 2.205, 0.325, 0.385, ACC)
    for s in (-1, 1):
        x0, x1 = sorted((s*1.225, s*1.29))
        box(a, x0, x1, 2.205, 2.515, 0.325, 0.385, ACC, skip='yY')
        a.box((s*1.26, 0.95, post_z), (0.10, 0.02, 0.10), 0x344754, 'metal')                     # foot plate
        if style % 2:                                                                          # a little stay back to the worktop
            a.beam((s*1.26, 1.30, 0.30), (s*1.26, 0.95, 0.05), 0.02, 0x344754, 'metal', depth=0.02)


# ----------------------------------------------------------------------------
# recordfair
# ----------------------------------------------------------------------------
SPINES = (MAGENTA, 0xF4EFE2, ELECTRIC, SAFFRON, 0x1D232B, 0xD8422A, 0x398D8A, 0xF4EFE2, MAGENTA, ELECTRIC, SAFFRON, 0x1D232B)


def crate(a, x0, x1, z0, z1, near, shift):
    """Open wooden crate of records standing spine-up."""
    box(a, x0, x1, 0.94, 1.12, z0, z1, PINE, skip='yY')
    if near:
        bar(a, (x0, 1.03, z1), (x1, 1.03, z1), Y, Z, 0.05, 0.012, HONEY)                         # slat and a taped corner
        box(a, x1 - 0.08, x1 + 0.004, 0.99, 1.07, z1 - 0.06, z1 + 0.014, (KRAFT, 'matte'), skip='xz')
    n = 10 if near else 2
    for i in range(n):
        za, zb = z0 + 0.02 + (z1 - z0 - 0.04)*i/n, z0 + 0.02 + (z1 - z0 - 0.04)*(i + 1)/n
        h = 1.19 + (0.012*((i*5 + shift) % 4) if near else 0.01)
        col = SPINES[(i + shift) % len(SPINES)]
        box(a, x0 + 0.02, x1 - 0.02, 1.10, h, za, zb, (col, 'paint'), skip='y')                  # every sleeve closed, since the tops step


def speaker(a, x0, x1, z0, z1, near):
    """Small black stage speaker with accent stripes and round cones, facing +Z."""
    box(a, x0, x1, 0.94, 1.30, z0, z1, INK, skip='yZ')
    xm, w = (x0 + x1)/2, x1 - x0
    for ya, yb, key in ((0.94, 1.19, INK), (1.19, 1.215, ACC), (1.215, 1.235, INK), (1.235, 1.26, ACC), (1.26, 1.30, INK)):
        out(a, [(x0, ya, z1), (x1, ya, z1), (x1, yb, z1), (x0, yb, z1)], (xm, 1.1, z0), *key)
    a.tube((xm, 1.065, z1), (xm, 1.065, z1 + 0.012), w*0.36, 0x4A525A, 'matte', sides=10 if near else 6)
    if near:
        a.tube((xm, 1.065, z1 + 0.012), (xm, 1.065, z1 + 0.022), w*0.13, 0xB7C8CD, 'metal', sides=8)
        a.tube((xm + w*0.25, 1.165, z1), (xm + w*0.25, 1.165, z1 + 0.01), w*0.09, 0x4A525A, 'matte', sides=8)


def recordfair(a, lod):
    near = lod == 0
    stall(a, near, OXBLOOD, 0, post_z=-0.495)                                                   # posts behind the goods, clear of the deck
    # crates of spines along the front, a flat stack in the middle, one more crate at the back left
    for i, (x0, x1) in enumerate(((-1.60, -0.98), (-0.90, -0.28), (0.12, 0.72))):
        crate(a, x0, x1, 0.06, 0.48, near, 3*i)
    crate(a, -1.86, -1.34, -0.53, -0.17, near, 7)
    n = 10 if near else 2
    for i in range(n):                                                                         # sleeves lying flat, spines to the shoppers
        ya, yb = 0.94 + 0.12*i/n, 0.94 + 0.12*(i + 1)/n
        dx = 0.012*((i*3) % 3 - 1) if near else 0.0
        box(a, -0.22 + dx, 0.09 + dx, ya, yb, -0.10, 0.21, (SPINES[(i + 5) % len(SPINES)], 'paint'), skip='y' if i else '')
    # four featured sleeves stood on the worktop at the very front, leaning back against the crates and the cash tin
    arts = ((0, NAVY, SAFFRON, MAGENTA), (3, 0xF4EFE2, ELECTRIC, MAGENTA), (2, SAFFRON, 0x1D232B, 0xF4EFE2), (4, ELECTRIC, 0xF4EFE2, SAFFRON))
    for i, (design, c0, c1, c2) in enumerate(arts):
        x0 = (-1.445, -0.745, -0.225, 0.265)[i]
        o, ex, ey = (x0, 0.94, 0.552), (0.31, 0.0, 0.0), (0.0, 0.304, -0.046)
        if near:
            cover(a, o, ex, ey, design, c0, c1, c2)
            b = [add(p, (0.0, -0.004, -0.012)) for p in (o, add(o, ex), add(add(o, ex), ey), add(o, ey))]
            out(a, b, add(o, (0.15, 0.15, 0.3)), 0xE4D7B6, 'matte')                              # card back of the sleeve
        else:
            out(a, [o, add(o, ex), add(add(o, ex), ey), add(o, ey)], add(o, (0.15, 0.15, -1.0)), c1, 'paint')
    # two striped stage speakers
    speaker(a, -1.90, -1.67, 0.12, 0.33, near)
    speaker(a, 1.66, 1.89, -0.52, -0.31, near)
    # turntable: wooden plinth with a clear top for the platter; arm, rest and buttons to the right of it
    box(a, 0.84, 1.60, 0.99, 1.085, -0.27, 0.27, HARD_D, skip='y')
    if not near:
        return
    for sx in (0.88, 1.56):
        for sz in (-0.23, 0.23):
            a.box((sx, 0.965, sz), (0.05, 0.05, 0.05), 0x1D232B, 'rubber')
    bar(a, (0.84, 1.035, 0.27), (1.60, 1.035, 0.27), Y, Z, 0.03, 0.006, HONEY)
    a.tube((1.50, 1.085, -0.17), (1.50, 1.135, -0.17), 0.022, 0xB7C8CD, 'metal', sides=8)       # arm pivot (the arm itself is the engine's)
    a.tube((1.47, 1.085, 0.06), (1.47, 1.108, 0.06), 0.01, 0x344754, 'metal', sides=5)          # arm rest
    for x, col in ((1.44, 0xD8422A), (1.50, 0xF4EFE2), (1.56, 0xF4EFE2)):
        a.box((x, 1.09, 0.22), (0.035, 0.012, 0.025), col, 'matte')                              # small buttons
    a.tube((1.55, 1.085, -0.05), (1.55, 1.10, -0.05), 0.022, 0x1D232B, 'matte', sides=8)        # speed knob
    # a cash tin in front of the flat stack
    box(a, -0.24, 0.10, 0.94, 1.00, 0.28, 0.46, ACC, skip='y')
    a.box((-0.07, 1.005, 0.37), (0.10, 0.012, 0.02), 0xC9A24A, 'metal')


# ----------------------------------------------------------------------------
# escapement
# ----------------------------------------------------------------------------
def dial(a, c, r, n, marks, hands, near):
    """Clock face at c facing +Z: cream disc, brass bezel, hour marks and fixed hands (part of the stock, not the hall clock)."""
    cap(a, [(c[0] + r*cos(tau*k/n), c[1] + r*sin(tau*k/n), c[2]) for k in range(n)], add(c, Z, -1.0), CREAM)
    if not near:
        return
    arc(a, c, X, Y, r, r*0.10, n, 4, BRASS)
    for i in range(marks):
        t = tau*i/marks
        d = (cos(t), sin(t), 0.0)
        bar(a, add(c, d, r*0.70), add(c, d, r*0.88), cross(Z, d), Z, r*0.07, 0.008, INK)
    if hands:
        for t, ln, w in ((1.9, 0.52, 0.09), (0.45, 0.78, 0.06)):
            d = (cos(t), sin(t), 0.0)
            bar(a, add(c, d, -r*0.10), add(c, d, r*ln), cross(Z, d), Z, r*w, 0.013, INK)
        a.tube(add(c, Z, 0.013), add(c, Z, 0.022), r*0.07, 0xC9A24A, 'metal', sides=6)


def escapement(a, lod):
    near = lod == 0
    stall(a, near, TEALP, 1)
    FELT = (0x1F4A3A, 'matte')
    # the arched mantle clock on a low plinth, left of the clear middle
    cx, zb, zf, hw = -1.0, -0.22, -0.06, 0.17
    box(a, cx - 0.23, cx + 0.23, 0.94, 0.985, zb - 0.03, zf + 0.03, HARD_D, skip='y')
    n = 8 if near else 4
    prof = [(cx - hw, 0.985), (cx + hw, 0.985), (cx + hw, 1.24)] + \
           [(cx + hw*cos(pi*k/n), 1.24 + hw*sin(pi*k/n)) for k in range(1, n)] + [(cx - hw, 1.24)]
    f, b = [(x, y, zf) for x, y in prof], [(x, y, zb) for x, y in prof]
    inside = (cx, 1.2, (zb + zf)/2)
    cap(a, f, inside, (0x5A3A28, 'paint'))
    cap(a, b, inside, (0x5A3A28, 'paint'))
    for k in range(1, len(prof)):
        out(a, [f[k], f[(k + 1) % len(prof)], b[(k + 1) % len(prof)], b[k]], inside, 0x4A2E20, 'paint')
    dial(a, (cx, 1.25, zf + 0.012), 0.125, 12 if near else 8, 12, True, near)
    if near:
        for s in (-1, 1):
            a.box((cx + s*0.19, 0.997, zf - 0.08), (0.05, 0.024, 0.20), 0xC9A24A, 'metal')         # brass feet
        bar(a, (cx - 0.11, 1.04, zf), (cx + 0.11, 1.04, zf), Y, Z, 0.05, 0.012, BRASS)           # maker's plate, blank
    # three brass carriage clocks on a stepped stand, all under y 1.34
    box(a, -0.55, 0.20, 0.94, 0.99, -0.40, -0.14, FELT, skip='y')
    for i, x in enumerate((-0.42, -0.17, 0.08)):
        y0, w, h = 0.99, 0.085 + 0.01*(i % 2), 0.15 + 0.03*((i + 1) % 2)
        box(a, x - w/2, x + w/2, y0, y0 + h, -0.31, -0.24, BRASS, skip='y')
        out(a, [(x - w/2 + 0.012, y0 + 0.02, -0.228), (x + w/2 - 0.012, y0 + 0.02, -0.228), (x + w/2 - 0.012, y0 + h - 0.02, -0.228),
                (x - w/2 + 0.012, y0 + h - 0.02, -0.228)], (x, y0, -1.0), *CREAM)
        if near:
            dial(a, (x, y0 + h*0.58, -0.222), w*0.30, 8, 4, True, True)
            arc(a, (x, y0 + h, -0.275), X, Y, w*0.33, 0.006, 5, 3, BRASS, 0.0, pi)                # carrying handle
    # open case of pocket watches on felt, lid propped behind
    box(a, 0.34, 1.00, 0.94, 0.975, 0.06, 0.44, HARD_D, skip='y')
    out(a, [(0.36, 0.977, 0.08), (0.98, 0.977, 0.08), (0.98, 0.977, 0.42), (0.36, 0.977, 0.42)], (0.67, 0.0, 0.25), *FELT)
    lid = [(0.34, 0.975, 0.06), (1.00, 0.975, 0.06), (1.00, 1.27, -0.04), (0.34, 1.27, -0.04)]
    out(a, lid, (0.67, 1.0, 1.0), *HARD_D)
    out(a, [add(p, (0.0, 0.006, 0.02)) for p in lid], (0.67, 1.0, -1.0), *FELT)
    k = 0
    for row, z in enumerate((0.16, 0.33)):
        for col in range(4 if near else 2):
            x = 0.45 + (0.15 if near else 0.36)*col + 0.03*row
            metal = (0xC9A24A, 0xB7C8CD)[k % 2]
            a.tube((x, 0.977, z), (x, 0.99, z), 0.034, metal, 'metal', sides=8 if near else 5)
            if near:
                a.tube((x, 0.99, z), (x, 0.993, z), 0.026, 0xF4EFE2, 'matte', sides=8)
                a.tube((x, 0.983, z - 0.034), (x, 0.983, z - 0.05), 0.007, metal, 'metal', sides=4)    # crown
            k += 1
    # the repair plinth: a movement in pieces under a lens on an arm
    box(a, 1.22, 1.56, 0.94, 0.99, -0.24, 0.04, FELT, skip='y')
    a.tube((1.39, 0.99, -0.10), (1.39, 0.998, -0.10), 0.075, 0xC9A24A, 'metal', sides=10 if near else 6)
    if near:
        for px, pz in ((1.345, -0.135), (1.435, -0.135), (1.39, -0.05)):
            a.tube((px, 0.998, pz), (px, 1.035, pz), 0.006, 0xC9A24A, 'metal', sides=4, cap=False)       # pillars
        a.tube((1.39, 1.035, -0.10), (1.39, 1.041, -0.10), 0.07, 0xC9A24A, 'metal', sides=10)            # top plate
        for gx, gz, gr in ((1.37, -0.115, 0.03), (1.415, -0.085, 0.022), (1.30, -0.02, 0.026), (1.48, -0.01, 0.018)):
            a.tube((gx, 1.041 if gx > 1.33 and gx < 1.45 else 0.99, gz), (gx, (1.041 if gx > 1.33 and gx < 1.45 else 0.99) + 0.005, gz), gr,
                   0xD9B45A, 'metal', sides=8)                                                           # wheels, two still on the felt
        a.tube((1.68, 0.94, -0.30), (1.68, 0.96, -0.30), 0.05, 0x344754, 'metal', sides=8)               # lens stand
        a.tube((1.68, 0.96, -0.30), (1.66, 1.20, -0.28), 0.009, 0x344754, 'metal', sides=4, cap=False)
        a.tube((1.66, 1.20, -0.28), (1.47, 1.215, -0.15), 0.009, 0x344754, 'metal', sides=4, cap=False)
        arc(a, (1.42, 1.215, -0.115), X, Z, 0.06, 0.008, 8, 3, BRASS)
        cap(a, [(1.42 + 0.058*cos(tau*i/8), 1.215, -0.115 + 0.058*sin(tau*i/8)) for i in range(8)], (1.42, 0.0, -0.115), (0xBFD8D8, 'matte'))
        # tools in groups on a leather roll
        box(a, 1.14, 1.78, 0.94, 0.953, 0.18, 0.46, (0x714C33, 'matte'), skip='y')
        for i, col in enumerate((0xD8422A, 0x2F6FD6, SAFFRON, 0xD8422A)):
            x = 1.20 + 0.045*i
            a.tube((x, 0.962, 0.22), (x, 0.962, 0.31), 0.009, col, 'paint', sides=5)             # screwdriver handles
            a.tube((x, 0.962, 0.31), (x, 0.962, 0.41), 0.003, 0xB7C8CD, 'metal', sides=3)
        for x in (1.46, 1.50):
            bar(a, (x, 0.953, 0.22), (x + 0.01, 0.953, 0.40), X, Y, 0.012, 0.006, (0xB7C8CD, 'metal'))   # tweezers
        a.tube((1.62, 0.953, 0.27), (1.62, 0.995, 0.27), 0.022, 0x1D232B, 'matte', sides=8, top=0.016)   # loupe
        a.tube((1.71, 0.953, 0.37), (1.71, 1.01, 0.37), 0.016, 0xD9A441, 'paint', sides=6)               # oil
    # a brass stand of watch chains at the far left
    a.tube((-1.62, 0.94, 0.22), (-1.62, 1.44, 0.22), 0.012, 0xC9A24A, 'metal', sides=5 if near else 3)
    a.tube((-1.82, 1.43, 0.22), (-1.42, 1.43, 0.22), 0.01, 0xC9A24A, 'metal', sides=5 if near else 3)
    if near:
        a.tube((-1.62, 0.94, 0.22), (-1.62, 0.955, 0.22), 0.07, 0xC9A24A, 'metal', sides=8)
        for i, x in enumerate((-1.78, -1.62, -1.46)):
            drop = 0.16 + 0.05*(i % 2)
            arc(a, (x, 1.43 - drop/2, 0.22), X, Y, drop/2, 0.004, 6, 3, BRASS, pi/2, 1.5*pi)     # chain
            a.tube((x, 1.43 - drop - 0.03, 0.205), (x, 1.43 - drop - 0.03, 0.22), 0.03, (0xB7C8CD, 0xC9A24A)[i % 2], 'metal', sides=8)
        box(a, -1.38, -1.22, 0.94, 1.02, 0.10, 0.26, (NAVY, 'paint'), skip='y')                  # ring boxes
        box(a, -1.34, -1.20, 1.02, 1.07, 0.12, 0.24, (OXBLOOD, 'paint'), skip='y')


# ----------------------------------------------------------------------------
# pasties
# ----------------------------------------------------------------------------
def pasty(a, c, rot, s, near):
    """Thick D-shaped pasty: golden dome over a half-round plan, crimped along the curved edge."""
    co, si = cos(rot), sin(rot)
    P = lambda u, v, y: (c[0] + (u*co - v*si)*s, c[1] + y*s, c[2] + (u*si + v*co)*s)
    n = 6 if near else 3
    rim = [P(0.10*cos(pi*k/n), 0.062*sin(pi*k/n) - 0.02, 0.0) for k in range(n + 1)]
    top = P(0.0, 0.0, 0.05)
    inside = P(0.0, 0.0, 0.0)
    for k in range(n):
        out(a, [rim[k], rim[k + 1], top], inside, 0xD9A441 if k % 2 else 0xE2B052, 'matte')
    out(a, [rim[n], rim[0], top], inside, 0xD9A441, 'matte')
    if near:
        for k in range(n):                                                                     # the crimp: a row of small folds
            m = P(0.112*cos(pi*(k + 0.5)/n), 0.072*sin(pi*(k + 0.5)/n) - 0.02, 0.022)
            out(a, [rim[k], rim[k + 1], m], add(inside, Y, 0.2), 0xB9782C, 'matte')
            out(a, [rim[k], m, rim[k + 1]], add(inside, Y, -0.2), 0xB9782C, 'matte')


def pasties(a, lod):
    near = lod == 0
    stall(a, near, NAVY, 2)
    # grey enamel tray of pasties
    box(a, -0.78, 0.06, 0.94, 0.965, -0.06, 0.46, (0x9AA3A3, 'paint'), skip='y')
    out(a, [(-0.76, 0.967, -0.04), (0.04, 0.967, -0.04), (0.04, 0.967, 0.44), (-0.76, 0.967, 0.44)], (0.0, 0.0, 0.2), 0x858E8E, 'paint')
    for i in range(8):
        col, row = i % 4, i // 4
        pasty(a, (-0.68 + 0.19*col + 0.03*row, 0.967, 0.07 + 0.22*row), 0.25*((i*3) % 4 - 1.5), 1.0 + 0.06*((i*5) % 3 - 1), near)
    # three floured loaves on a board riser
    box(a, 0.42, 1.38, 0.94, 1.03, -0.46, -0.08, HONEY, skip='y')
    for i, (x, z, rx) in enumerate(((0.62, -0.27, 0.15), (0.92, -0.25, 0.13), (1.20, -0.28, 0.14))):
        lump(a, (x, 1.03 + 0.085, z), (rx, 0.09, 0.105), 0xB9782C, 0xF1E6CF, rot=0.4 + 0.3*i, fine=near)
        if near:
            for dx in (-0.05, 0.03):                                                           # slashes through the flour
                bar(a, (x + dx - 0.02, 1.03 + 0.158, z - 0.04), (x + dx + 0.03, 1.03 + 0.158, z + 0.04), X, Y, 0.016, 0.012, (0x9A5E22, 'matte'))
    # walnut rolls in a shallow basket, and a standing paper bag
    turn(a, 0.86, 0.26, [(0.94, 0.13), (1.00, 0.17)], 8 if near else 6, [(0xB58A52, 'matte')])
    rolls = [(0.86, 0.26)] + [(0.86 + 0.095*cos(tau*k/5), 0.26 + 0.095*sin(tau*k/5)) for k in range(5)] if near else [(0.80, 0.24), (0.92, 0.29)]
    for i, (x, z) in enumerate(rolls):
        lump(a, (x, 1.00 + (0.035 if i == 0 else 0.0), z), (0.05, 0.04, 0.05) if near else (0.085, 0.05, 0.085), 0x7A4E2C, 0x8E5F36, rot=0.5*i, fine=near)
    bag = [(1.50, 0.94, 0.14), (1.74, 0.94, 0.14), (1.74, 0.94, 0.32), (1.50, 0.94, 0.32)]
    topb = [(1.52, 1.26, 0.20), (1.72, 1.26, 0.20), (1.72, 1.26, 0.26), (1.52, 1.26, 0.26)]
    bc = (1.62, 1.1, 0.23)
    for k in range(4):
        j = (k + 1) % 4
        out(a, [bag[k], bag[j], topb[j], topb[k]], bc, KRAFT if k % 2 == 0 else 0xA67C4E, 'matte')
    out(a, topb, bc, 0x8E6A40, 'matte')
    if near:
        for i in range(4):                                                                     # pinked top edge of the bag
            x = 1.52 + 0.05*i
            both(a, ((x, 1.26, 0.23), (x + 0.05, 1.26, 0.23), (x + 0.025, 1.295, 0.23)), KRAFT)
    # something warm: a copper urn with a tap and an amber pilot light
    us = 10 if near else 6
    turn(a, -1.45, -0.16, [(0.94, 0.13), (0.97, 0.15), (1.30, 0.15), (1.34, 0.12), (1.37, 0.12), (1.40, 0.04), (1.45, 0.03), (1.47, 0.0)] if near else
         [(0.94, 0.15), (1.32, 0.15), (1.42, 0.0)], us,
         [(0x344754, 'metal'), (0xB3683A, 'metal'), (0xB3683A, 'metal'), BRASS, (0xB3683A, 'metal'), BRASS, BRASS] if near else
         [(0xB3683A, 'metal'), (0xB3683A, 'metal')])
    a.tube((-1.45, 1.05, -0.02), (-1.45, 1.03, 0.07), 0.014, 0xC9A24A, 'metal', sides=5 if near else 3)   # tap
    a.box((-1.45, 1.15, -0.008), (0.05, 0.035, 0.012), 0xF4A12C, 'lit')
    if near:
        for s in (-1, 1):
            arc(a, (-1.45 + s*0.15, 1.20, -0.16), (s, 0.0, 0.0), Y, 0.04, 0.008, 5, 3, INK, -pi/2, pi/2)   # handles
        # stack of flat bags, a pair of tongs and a honey-edged board with the end of a cut loaf
        for i in range(3):
            box(a, -1.60 + 0.01*i, -1.32 + 0.01*i, 0.94 + 0.014*i, 0.954 + 0.014*i, 0.20, 0.42, (KRAFT if i % 2 == 0 else 0xC9A26F, 'matte'), skip='y')
        for s in (-1, 1):
            bar(a, (-0.30, 0.967, -0.02 + 0.012*s), (0.02, 0.985, -0.03 + 0.03*s), Z, Y, 0.012, 0.006, (0xB7C8CD, 'metal'))
        box(a, 0.16, 0.40, 0.94, 0.955, 0.12, 0.44, HONEY, skip='y')
        lump(a, (0.28, 0.955 + 0.06, 0.26), (0.08, 0.065, 0.10), 0xB9782C, 0xF1E6CF, rot=0.2)
        out(a, [(0.20, 0.957, 0.355), (0.36, 0.957, 0.355), (0.36, 1.06, 0.355), (0.20, 1.06, 0.355)], (0.28, 1.0, 0.0), 0xF1E0B8, 'matte')   # the cut face


# ----------------------------------------------------------------------------
# posies
# ----------------------------------------------------------------------------
BLOOMS = ('accent', 0xF9E8BE, 0x7064AE, 0xECA830, 'accent', 0xCD3F6F)


def pail(a, cx, cz, h, r, seed, near):
    """Worn zinc pail of cut flowers and greenery."""
    n = 8 if near else 6
    if near:
        turn(a, cx, cz, [(0.94, r*0.78), (0.94 + h, r), (0.94 + h + 0.012, r*1.06), (0.94 + h + 0.012, r*0.9)], n,
             [ZINC, (0xA9B4AE, 'metal'), (0xA9B4AE, 'metal')])
        arc(a, (cx, 0.94 + h*0.92, cz + r*0.97), X, Y, r*0.55, 0.006, 6, 3, STEEL, pi, tau)      # bail handle hanging down the front
    else:
        turn(a, cx, cz, [(0.94, r*0.78), (0.94 + h, r)], n, [ZINC])
    top = 0.94 + h
    lump(a, (cx, top + 0.10, cz), (r*1.15, 0.14, r*1.15), 0x264F36, 0x80924E, rot=seed, fine=near, mat='leaf')
    k = 9 if near else 4
    for i in range(k):
        t = tau*i/k + seed
        lean = 0.10 + 0.05*((i + seed) % 3)
        hgt = 0.34 + 0.06*((i*2 + seed) % 4)
        b = (cx + 0.03*cos(t), top - 0.02, cz + 0.03*sin(t))
        e = (cx + lean*cos(t), top + hgt, cz + lean*sin(t))
        s = (-sin(t)*0.012, 0.0, cos(t)*0.012)
        both(a, (add(b, s), add(b, s, -1.0), e), 0x3F6B45)                                      # stem
        col = BLOOMS[(i + seed) % len(BLOOMS)]
        head(a, e, unit((0.5*cos(t), 1.0, 0.5*sin(t))), 0.055 if near else 0.08, 0.05 if near else 0.09, col, fine=near)
        if near and i % 3 == 0:
            m = add(b, sub(e, b), 0.55)
            both(a, (m, add(m, (0.09*cos(t + 1.2), 0.05, 0.09*sin(t + 1.2))), add(m, (0.05*cos(t + 1.2), 0.11, 0.05*sin(t + 1.2)))), 0x80924E)


def posy(a, c, ang, seed, near):
    """Small bouquet lying on its side in a cone of paper, tied with accent ribbon."""
    d = (cos(ang), 0.0, sin(ang))
    s = (-d[2], 0.0, d[0])
    P = lambda u, v, y: (c[0] + d[0]*u + s[0]*v, c[1] + y, c[2] + d[2]*u + s[2]*v)
    tip, mouth = P(-0.20, 0.0, 0.02), [P(0.10, 0.085*cos(tau*k/5), 0.055 + 0.05*sin(tau*k/5)) for k in range(5)]
    inside = P(0.0, 0.0, 0.05)
    for k in range(5):
        out(a, [tip, mouth[k], mouth[(k + 1) % 5]], inside, KRAFT if k % 2 else 0xF1E6CF, 'matte')
    lump(a, P(0.12, 0.0, 0.06), (0.07, 0.055, 0.07), 0x264F36, 0x80924E, rot=seed, fine=near, mat='leaf')
    for i in range(5 if near else 2):
        t = tau*i/5 + seed
        p = P(0.17 + 0.02*(i % 2), 0.055*cos(t), 0.06 + 0.04*sin(t))
        head(a, p, unit(add(d, (0.0, 0.5*sin(t) + 0.3, 0.0))), 0.04 if near else 0.06, 0.04 if near else 0.07, BLOOMS[(i + seed) % len(BLOOMS)], fine=near)
    if near:
        a.tube(P(-0.07, 0.0, 0.03), P(-0.04, 0.0, 0.035), 0.034, 'accent', 'paint', sides=6)


def posies(a, lod):
    near = lod == 0
    stall(a, near, OXBLOOD, 3)
    for i, (x, z, h, r) in enumerate(((-1.52, -0.12, 0.30, 0.15), (-0.98, -0.24, 0.36, 0.14), (1.00, -0.22, 0.26, 0.16), (1.52, -0.06, 0.34, 0.14))):
        pail(a, x, z, h, r, i + 1, near)
    # brown paper on the counter with two wrapped bouquets
    box(a, -0.50, 0.58, 0.94, 0.952, 0.02, 0.47, (0xA67C4E, 'matte'), skip='y')
    posy(a, (-0.18, 0.952, 0.20), 0.35, 2, near)
    posy(a, (0.28, 0.952, 0.30), 2.7, 5, near)
    if not near:
        return
    # ribbon, twine, snips and a roll of paper
    for i, col in enumerate(('accent', 0xF9E8BE, 0x7064AE)):
        a.tube((0.74 + 0.11*i, 0.94, 0.38), (0.74 + 0.11*i, 0.99, 0.38), 0.042, col, 'paint', sides=8)
        a.tube((0.74 + 0.11*i, 0.99, 0.38), (0.74 + 0.11*i, 0.995, 0.38), 0.016, 0xE4D7B6, 'matte', sides=6)
    lump(a, (0.70, 0.985, 0.18), (0.045, 0.045, 0.045), 0xC9A26F, 0xD7B476, rot=0.3)
    for s in (-1, 1):
        bar(a, (-0.62, 0.94, 0.30), (-0.74, 0.94, 0.30 + 0.05*s), Z, Y, 0.014, 0.008, (0xB7C8CD, 'metal'))
        arc(a, (-0.585, 0.946, 0.30 + 0.022*s), X, Z, 0.02, 0.005, 6, 3, ACC)
    a.tube((-1.34, 0.975, 0.34), (-0.86, 0.975, 0.40), 0.035, 0xA67C4E, 'matte', sides=8)
    # a small zinc watering can beside the left-hand pails
    turn(a, -1.46, 0.30, [(0.94, 0.085), (1.10, 0.085), (1.10, 0.06)], 8, [ZINC, (0xA9B4AE, 'metal')])
    a.tube((-1.39, 1.00, 0.33), (-1.24, 1.11, 0.40), 0.014, 0x8E9A94, 'metal', sides=5)
    arc(a, (-1.53, 1.06, 0.27), unit((-0.92, 0.0, -0.39)), Y, 0.06, 0.007, 6, 3, ZINC, -pi/2, pi/2)


def create(a):
    for name, build in (('recordfair', recordfair), ('escapement', escapement), ('pasties', pasties), ('posies', posies)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
