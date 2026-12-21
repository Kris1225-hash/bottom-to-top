"""Bottom to Top · group 40 · Market back bars: rackwax, racktime, rackbread, rackrose. One part 'body' each, two levels.

Origin on the floor at the centre of the footprint; stock faces +Z out from the wall. Every fixture stays inside
x +-1.92, z -0.23..+0.22 (nothing hangs over the front) and under y 2.65. Backs are plain.
calm zone  x +-0.42, y 1.12..1.87 shows only the plain back board on all four
racktime   NOTICE: plain timber backing for your board, face z 0.195, x -1.70..-0.48, y 1.30..2.10 (your 1.10 x 0.67 board
           at (-1.09, 1.70, 0.21) sits on it); nothing else is in front of that rectangle
brightest  rackwax: lit star top right and light strip top left; racktime: warm longcase dial at x 1.25;
           rackbread: cream scale dial at x -1.25; rackrose: accent bunches on the outer stands
"""
from math import cos, sin, tau, pi, sqrt

HARD, HARD_D, HONEY, PINE = (0x8A5A3A, 'matte'), (0x714433, 'matte'), (0xC39051, 'matte'), (0xD7B476, 'matte')
OXBLOOD, TEALP, NAVY, ACC = 0x873929, 0x145355, 0x213954, ('accent', 'paint')
BRASS, INK, ZINC, CREAM = (0xC9A24A, 'metal'), (0x1D232B, 'matte'), (0x8E9A94, 'metal'), (0xF4EFE2, 'matte')
MAGENTA, ELECTRIC, SAFFRON, KRAFT = 0xC8327A, 0x2F6FD6, 0xECA830, 0xB98F5E
SPINES = (MAGENTA, 0xF4EFE2, ELECTRIC, SAFFRON, 0x1D232B, 0xD8422A, 0x398D8A, 0xF4EFE2, NAVY, ELECTRIC, SAFFRON, MAGENTA)
BLOOMS = ('accent', 0xF9E8BE, 0x7064AE, 0xECA830, 'accent', 0xCD3F6F)
ZB, ZF = -0.19, 0.20                                                                           # face of the back board, front of the shelves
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
    """Record sleeve artwork tiled in one plane on the square o + u*ex + v*ey. Original geometric designs:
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


def record(a, o, ex, ey, near):
    """Bold black disc with a saffron label, tiled in one plane on the square o + u*ex + v*ey."""
    n = 12 if near else 6
    P = lambda r, k: add(add(o, ex, 0.5 + r*cos(tau*k/n)), ey, 0.5 + r*sin(tau*k/n))
    back = add(add(add(o, ex, 0.5), ey, 0.5), cross(ex, ey), -1.0)
    for k in range(n):
        out(a, [P(0.0, 0), P(0.17, k), P(0.17, k + 1)], back, SAFFRON, 'paint')
        out(a, [P(0.17, k), P(0.17, k + 1), P(0.5, k + 1), P(0.5, k)], back, 0x14181C, 'paint')


def dial(a, c, r, near, face=(0xF4EFE2, 'matte'), n=10):
    """Clock face at c looking +Z: disc, flat brass bezel standing proud, two fixed hands."""
    P = lambda rr, k, dz: (c[0] + rr*cos(tau*k/n), c[1] + rr*sin(tau*k/n), c[2] + dz)
    cap(a, [P(r, k, 0.0) for k in range(n)], add(c, Z, -1.0), face)
    if not near:
        return
    for k in range(n):
        out(a, [P(r*0.92, k, 0.014), P(r*0.92, k + 1, 0.014), P(r*1.14, k + 1, 0.014), P(r*1.14, k, 0.014)], add(c, Z, -1.0), *BRASS)
    for t, ln, w in ((1.9, 0.50, 0.11), (0.45, 0.76, 0.08)):
        d = (cos(t), sin(t), 0.0)
        bar(a, add(c, d, -r*0.10), add(c, d, r*ln), cross(Z, d), Z, r*w, 0.014, INK)


def back(a, h, key):
    box(a, -1.92, 1.92, 0.0, h, -0.23, ZB, key, skip='z')


def shelf(a, x0, x1, y, near, wood=HARD, depth=ZF):
    """Timber shelf with the trader's accent on its front edge."""
    box(a, x0, x1, y, y + 0.03, ZB, depth, wood, skip='z')
    if near:
        box(a, x0, x1, y - 0.012, y + 0.036, depth, depth + 0.014, ACC, skip='z')


def post(a, x, y0, y1, key=HARD_D):
    box(a, x - 0.02, x + 0.02, y0, y1, ZB, ZF, key, skip='zyY')


# ----------------------------------------------------------------------------
# rackwax
# ----------------------------------------------------------------------------
def spine_row(a, y, x0, x1, near, shift):
    """Records standing spine-out in broad blocks of colour, with the odd gap and lean."""
    widths = (0.26, 0.34, 0.18, 0.30, 0.22, 0.38, 0.20, 0.28) if near else (0.9, 1.1, 0.8, 1.0)
    x, i = x0, 0
    while x < x1 - 0.05:
        w = min(widths[(i + shift) % len(widths)], x1 - x)
        h = 0.31 + 0.012*((i*3 + shift) % 3)
        if near and (i + shift) % 5 == 4:
            w = min(w, 0.10)                                                                   # a gap in the run
        else:
            box(a, x, x + w - 0.012, y, y + h, ZB + 0.02, 0.15 - 0.02*((i + shift) % 2), (SPINES[(i*5 + shift) % len(SPINES)], 'paint'), skip='yz')
        x += w
        i += 1


def rackwax(a, lod):
    near = lod == 0
    back(a, 2.60, (0x1D2B38, 'paint'))
    for x in ((-1.90, -0.46, 0.46, 1.90) if near else (-1.90, 1.90)):
        post(a, x, 0.0, 2.60)
    for y in (0.08, 0.56, 1.06):
        shelf(a, -1.88, 1.88, y, near)
    shelf(a, -1.88, 1.88, 2.18, near)
    spine_row(a, 0.11, -1.86, 1.86, near, 0)
    spine_row(a, 0.59, -1.86, 1.86, near, 3)
    # display ledges either side of the calm middle: sleeves facing out at uneven heights, and two bold discs
    for s in (-1, 1):
        x0, x1 = sorted((s*0.50, s*1.86))
        for y in (1.16, 1.68):
            shelf(a, x0, x1, y, near, HONEY, 0.14)
    arts = ((-1.82, 1.19, 0, NAVY, SAFFRON, MAGENTA), (-1.44, 1.21, 3, 0xF4EFE2, ELECTRIC, MAGENTA), (-1.03, 1.19, 4, MAGENTA, 0xF4EFE2, SAFFRON),
            (-1.78, 1.71, 2, SAFFRON, 0x1D232B, 0xF4EFE2), (-1.36, 1.73, 1, ELECTRIC, 0xF4EFE2, 0), (-0.96, 1.71, 3, SAFFRON, MAGENTA, NAVY),
            (0.96, 1.19, 2, ELECTRIC, 0xF4EFE2, MAGENTA), (1.42, 1.21, 0, 0xF4EFE2, MAGENTA, ELECTRIC),
            (0.58, 1.71, 4, NAVY, SAFFRON, 0xF4EFE2), (1.46, 1.73, 1, MAGENTA, SAFFRON, 0))
    for x, y, design, c0, c1, c2 in arts:
        o, ex, ey = (x, y, 0.10), (0.31, 0.0, 0.0), (0.0, 0.30, -0.075)
        if near:
            cover(a, o, ex, ey, design, c0, c1, c2)
        else:
            out(a, [o, add(o, ex), add(add(o, ex), ey), add(o, ey)], add(o, (0.15, 0.15, -1.0)), c1, 'paint')
    for x, y in ((0.55, 1.19), (1.02, 1.71)):
        record(a, (x, y, 0.11), (0.34, 0.0, 0.0), (0.0, 0.33, -0.08), near)
    # top shelf: boxes of singles, a light strip top left and a lit star top right, both off the axis
    for i, x in enumerate((-0.40, -0.10, 0.22, 0.52)):
        box(a, x, x + 0.24, 2.21, 2.36 + 0.03*(i % 2), ZB + 0.02, 0.12, (SPINES[(i*4 + 2) % len(SPINES)], 'paint'), skip='yz')
    box(a, -1.86, -0.52, 2.48, 2.54, ZB, ZB + 0.05, (SAFFRON, 'lit'), skip='z')
    sc, n = (1.28, 2.40, 0.02), 10
    star = [(sc[0] + (0.18 if k % 2 == 0 else 0.075)*sin(tau*k/n), sc[1] + (0.18 if k % 2 == 0 else 0.075)*cos(tau*k/n), sc[2] + 0.03) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        out(a, [add(sc, Z, 0.06), star[k], star[j]], sc, SAFFRON, 'lit')
        if near:
            out(a, [star[k], star[j], add(star[j], Z, -0.05), add(star[k], Z, -0.05)], sc, 0xC98A1E, 'matte')
    a.tube((sc[0], 2.21, sc[2]), (sc[0], 2.30, sc[2]), 0.015, 0x344754, 'metal', sides=4, cap=False)


# ----------------------------------------------------------------------------
# racktime
# ----------------------------------------------------------------------------
def racktime(a, lod):
    near = lod == 0
    WAL, WAL_D = (0x5A3A28, 'paint'), (0x4A2E20, 'paint')
    back(a, 2.55, (0x6B4A36, 'matte'))
    # the tall pendulum clock, off the axis on the right
    cx = 1.25
    box(a, cx - 0.25, cx + 0.25, 0.0, 0.42, ZB, 0.21, WAL_D, skip='zy')
    box(a, cx - 0.19, cx + 0.19, 0.42, 1.62, ZB, 0.17, WAL, skip='zyY')
    box(a, cx - 0.24, cx + 0.24, 1.62, 2.16, ZB, 0.19, WAL_D, skip='zy')
    n = 8 if near else 4
    prof = [(cx - 0.24, 2.16), (cx + 0.24, 2.16)] + [(cx + 0.24*cos(pi*k/n), 2.16 + 0.22*sin(pi*k/n)) for k in range(1, n)]
    f, b = [(x, y, 0.19) for x, y in prof], [(x, y, ZB) for x, y in prof]
    cap(a, f, (cx, 2.2, 0.0), WAL)
    for k in range(1, len(prof)):
        out(a, [f[k], f[(k + 1) % len(prof)], b[(k + 1) % len(prof)], b[k]], (cx, 2.2, 0.0), *WAL_D)
    dial(a, (cx, 1.89, 0.202), 0.17, near, (0xF6E2B0, 'lit'), 12)                                # the warm face; bezel and hands reach z 0.216
    out(a, [(cx - 0.12, 0.55, 0.183), (cx + 0.12, 0.55, 0.183), (cx + 0.12, 1.50, 0.183), (cx - 0.12, 1.50, 0.183)], (cx, 1.0, 0.0), 0x1A1410, 'matte')
    a.tube((cx + 0.03, 0.78, 0.183), (cx + 0.03, 0.78, 0.20), 0.07, 0xC9A24A, 'metal', sides=10 if near else 6)       # pendulum bob
    if near:
        bar(a, (cx, 1.50, 0.183), (cx + 0.03, 0.80, 0.183), X, Z, 0.016, 0.014, BRASS)
        for xa in (cx - 0.135, cx + 0.135):
            bar(a, (xa, 0.52, 0.17), (xa, 1.53, 0.17), X, Z, 0.03, 0.026, ACC)                   # accent beads down the trunk door
        for s in (-1, 1):
            a.tube((cx + s*0.20, 2.16, 0.12), (cx + s*0.20, 2.30, 0.12), 0.022, 0xC9A24A, 'metal', sides=6, top=0.008)
        turn(a, cx, 0.05, [(2.38, 0.03), (2.44, 0.05), (2.50, 0.0)], 6, [BRASS, BRASS])
    # cabinet of drawers, a shelf of little cases and a shelf of clocks, all under the calm zone in the middle
    box(a, -1.90, 0.98, 0.0, 0.36, ZB, ZF, HARD, skip='zy')
    post(a, -1.90, 0.36, 2.55)
    post(a, 0.98, 0.36, 1.10 if near else 0.80)
    shelf(a, -1.88, 0.96, 0.72, near)
    if near:
        for i in range(6):
            x0 = -1.84 + 0.47*i
            box(a, x0, x0 + 0.42, 0.05, 0.31, ZF, ZF + 0.014, HONEY, skip='z')
            a.box((x0 + 0.21, 0.18, ZF + 0.014), (0.06, 0.03, 0.012), 0xC9A24A, 'metal')         # knob, to z 0.22
        bar(a, (-1.90, 0.36, ZF), (0.98, 0.36, ZF), Y, Z, 0.04, 0.014, ACC)
    cases = ((-1.78, 0.30, 0.12, NAVY), (-1.42, 0.22, 0.09, OXBLOOD), (-1.14, 0.26, 0.16, TEALP), (-0.80, 0.34, 0.10, NAVY), (-0.38, 0.20, 0.14, OXBLOOD),
             (-0.10, 0.28, 0.08, TEALP), (0.26, 0.22, 0.17, NAVY), (0.56, 0.32, 0.11, OXBLOOD))
    for i, (x, w, h, col) in enumerate(cases if near else cases[::2]):
        box(a, x, x + w, 0.36, 0.36 + h, -0.10, 0.14 - 0.03*(i % 2), (col, 'paint'), skip='y')
        if near:
            a.box((x + w/2, 0.36 + h*0.6, 0.145 - 0.03*(i % 2)), (0.04, 0.025, 0.012), 0xC9A24A, 'metal')
    # the row of clocks: arched mantel, carriage, alarm, tambour, carriage, bracket; none above y 1.10
    y0, zf = 0.75, 0.10
    box(a, -1.78, -1.52, y0, y0 + 0.20, -0.08, zf, WAL, skip='y')
    arch = [(-1.78, y0 + 0.20), (-1.52, y0 + 0.20)] + [(-1.65 + 0.13*cos(pi*k/4), y0 + 0.20 + 0.12*sin(pi*k/4)) for k in range(1, 4)]
    fa, ba = [(x, y, zf) for x, y in arch], [(x, y, -0.08) for x, y in arch]
    cap(a, fa, (-1.65, 0.9, 0.0), WAL)
    for k in range(1, 5):
        out(a, [fa[k], fa[(k + 1) % 5], ba[(k + 1) % 5], ba[k]], (-1.65, 0.9, 0.0), *WAL_D)
    dial(a, (-1.65, y0 + 0.19, zf + 0.012), 0.085, near)
    for x, h in ((-1.20, 0.20), (0.22, 0.24)):                                                  # brass carriage clocks
        box(a, x - 0.06, x + 0.06, y0, y0 + h, -0.03, 0.07, BRASS, skip='y')
        dial(a, (x, y0 + h*0.58, 0.082), 0.04, near, n=8)
    a.tube((-0.72, y0 + 0.13, 0.0), (-0.72, y0 + 0.13, 0.08), 0.105, 0x398D8A, 'paint', sides=10 if near else 6)      # round alarm clock
    dial(a, (-0.72, y0 + 0.13, 0.092), 0.085, near)
    if near:
        for s in (-1, 1):
            a.tube((-0.72 + s*0.07, y0, 0.04), (-0.72 + s*0.05, y0 + 0.05, 0.04), 0.012, 0xC9A24A, 'metal', sides=4)
            lump(a, (-0.72 + s*0.075, y0 + 0.235, 0.04), (0.04, 0.03, 0.04), 0xC9A24A, 0xD9B45A, mat='metal')
    box(a, -0.42, -0.08, y0, y0 + 0.05, -0.06, 0.09, WAL_D, skip='y')                             # tambour clock, in the middle and low
    lump(a, (-0.25, y0 + 0.12, 0.0), (0.17, 0.11, 0.085), 0x5A3A28, 0x6B4632, rot=0.785, fine=near, mat='paint')
    dial(a, (-0.25, y0 + 0.14, 0.092), 0.07, near)
    box(a, 0.58, 0.80, y0, y0 + 0.30, -0.06, 0.09, WAL, skip='y')                                 # square bracket clock
    dial(a, (0.69, y0 + 0.17, 0.102), 0.08, near)
    if near:
        box(a, 0.56, 0.82, y0 + 0.30, y0 + 0.325, -0.08, 0.11, ACC)
    # plain timber backing for the notice board, a short shelf above it and an octagonal wall clock to its right
    box(a, -1.70, -0.48, 1.30, 2.10, ZB, 0.195, HARD, skip='z')
    shelf(a, -1.88, -0.44, 2.16, near)
    for i, (x, w, h, col) in enumerate(((-1.80, 0.26, 0.12, OXBLOOD), (-1.44, 0.20, 0.18, NAVY), (-1.10, 0.30, 0.10, TEALP), (-0.74, 0.22, 0.15, OXBLOOD))):
        if near or i % 2 == 0:
            box(a, x, x + w, 2.19, 2.19 + h, -0.10, 0.13, (col, 'paint'), skip='y')
    oc = (0.34, 2.20, ZB)
    octa = [(oc[0] + 0.21*cos(tau*(k + 0.5)/8), oc[1] + 0.21*sin(tau*(k + 0.5)/8)) for k in range(8)]
    cap(a, [(x, y, ZB + 0.05) for x, y in octa], oc, WAL)
    for k in range(8):
        j = (k + 1) % 8
        out(a, [(octa[k][0], octa[k][1], ZB + 0.05), (octa[j][0], octa[j][1], ZB + 0.05), (octa[j][0], octa[j][1], ZB), (octa[k][0], octa[k][1], ZB)],
            (oc[0], oc[1], ZB + 0.02), *WAL_D)
    dial(a, (oc[0], oc[1], ZB + 0.062), 0.15, near)


# ----------------------------------------------------------------------------
# rackbread
# ----------------------------------------------------------------------------
def loaf(a, x, y, z, rx, rz, near, i=0, tall=0.065):
    crust = (0xB9782C, 0xA9682A, 0xC4863A)[i % 3]
    lump(a, (x, y + tall, z), (rx, tall, rz), crust, (0xE9D9B5, 0xD9A441, 0xE2B052)[i % 3], rot=0.785 if rx == rz else 0.3 + 0.25*(i % 3), fine=near)


def bag(a, x, y, w, h, z0, z1, col):
    """Standing paper bag, pinched at the top."""
    lo = [(x, y, z0), (x + w, y, z0), (x + w, y, z1), (x, y, z1)]
    zm = (z0 + z1)/2
    hi = [(x + 0.01, y + h, zm - 0.02), (x + w - 0.01, y + h, zm - 0.02), (x + w - 0.01, y + h, zm + 0.02), (x + 0.01, y + h, zm + 0.02)]
    c = (x + w/2, y + h/2, zm)
    for k in range(4):
        j = (k + 1) % 4
        out(a, [lo[k], lo[j], hi[j], hi[k]], c, col if k % 2 == 0 else 0xA67C4E, 'matte')
    out(a, hi, c, 0x8E6A40, 'matte')


def rackbread(a, lod):
    near = lod == 0
    back(a, 2.58, (0xE9E2CC, 'matte'))
    for x in ((-1.90, -0.46, 0.46, 1.90) if near else (-1.90, 1.90)):
        post(a, x, 0.0, 2.58)
    for y in (0.40, 0.76, 1.09, 2.16):
        shelf(a, -1.88, 1.88, y, near, PINE)
    if near:                                                                                   # bay shelves: two on the left, one on the right
        shelf(a, -1.88, -0.48, 1.45, near, PINE)
        shelf(a, -1.88, -0.48, 1.80, near, PINE)
        shelf(a, 0.48, 1.88, 1.45, near, PINE)
    step = 1 if near else 3
    # floor: stacked baskets on the left, flour sacks on the right, crates between
    for i in range(3 if near else 1):
        turn(a, -1.45, 0.0, [(0.02 + 0.11*i, 0.13 + 0.01*i), (0.13 + 0.11*i if near else 0.35, 0.19)], 8 if near else 5,
             [(0xB58A52 if i % 2 else 0xA67C4E, 'matte')])
    box(a, -0.40, 0.40, 0.0, 0.26, -0.15, 0.17, HONEY, skip='y')
    if near:
        box(a, -1.10, -0.52, 0.0, 0.30, -0.15, 0.17, PINE, skip='y')
        bar(a, (-1.10, 0.15, 0.17), (-0.52, 0.15, 0.17), Y, Z, 0.07, 0.012, HONEY)
        bar(a, (-0.40, 0.13, 0.17), (0.40, 0.13, 0.17), Y, Z, 0.07, 0.012, PINE)
    for i, x in enumerate((0.78, 1.36) if near else (1.36,)):                                   # sacks of flour, one tied with the accent
        turn(a, x, 0.0, [(0.0, 0.17), (0.10, 0.20), (0.26, 0.17), (0.31, 0.07), (0.345, 0.10), (0.36, 0.0)] if near else [(0.0, 0.19), (0.27, 0.17), (0.36, 0.0)],
             8 if near else 5,
             [(0xE9DFC4, 'matte'), (0xF1E8D0, 'matte'), (0xE9DFC4, 'matte'), ACC if i else (0xC9B48A, 'matte'), (0xE9DFC4, 'matte')] if near
             else [(0xE9DFC4, 'matte'), (0xF1E8D0, 'matte')])
    # y 0.43: enamel trays of rolls on the left, long loaves on the right
    for i, x in enumerate((-1.84, -1.16)):
        box(a, x, x + 0.62, 0.43, 0.455, -0.16, 0.18, (0x9AA3A3, 'paint'), skip='y')
        for k in range(0, 8, 1 if near else 8):
            lump(a, (x + 0.09 + 0.148*(k % 4), 0.455 + 0.045, -0.07 + 0.15*(k // 4)), (0.062, 0.045, 0.062), 0x8E5F36 if i else 0xC4863A,
                 0x7A4E2C if i else 0xE2B052, rot=0.4*k, fine=near)
    for i in range(0, 6, step):
        loaf(a, -0.28 + 0.37*i, 0.43, 0.0 + 0.03*(i % 2), 0.16, 0.10, near, i)                  # last one ends at x 1.73
    # y 0.79: a full run of loaves, kept low so the middle stays calm
    wide = 1 if near else 4
    for i in range(0, 10, wide):
        loaf(a, -1.68 + 0.375*i, 0.79, 0.02 - 0.04*(i % 2), 0.17 if i % 3 else 0.12, 0.10 if i % 3 else 0.12, near, i + 1, tall=0.06 if i % 3 else 0.09)
    # y 1.12: the teal and cream scale on the left with paper bags; stacked loaves on the right
    box(a, -1.42, -1.08, 1.12, 1.19, -0.12, 0.16, (TEALP, 'paint'), skip='y')
    a.tube((-1.25, 1.32, -0.10), (-1.25, 1.32, -0.02), 0.10, 0x145355, 'paint', sides=10 if near else 6)   # dial housing, top y 1.42 under the shelf
    dial(a, (-1.25, 1.32, -0.008), 0.08, near, (0xF9F1DC, 'lit'))
    if near:
        box(a, -1.30, -1.20, 1.19, 1.24, -0.11, -0.03, (TEALP, 'paint'), skip='y')
        turn(a, -1.25, 0.07, [(1.19, 0.02), (1.205, 0.085), (1.215, 0.09)], 8, [BRASS, BRASS])    # weighing pan in front of the dial
        lump(a, (-1.25, 1.235, 0.07), (0.045, 0.03, 0.045), 0xC4863A, 0xE2B052)
    for i, (x, h) in enumerate(((-1.84, 0.26), (-1.66, 0.22), (-0.98, 0.25), (-0.78, 0.20))):
        if near or i == 0:
            bag(a, x, 1.12, 0.16, h, -0.10, 0.12, KRAFT if i % 2 == 0 else 0xC9A26F)
    for i in range(0, 4, wide):
        loaf(a, 0.70 + 0.34*i, 1.12, 0.0, 0.15, 0.10, near, i)
        if i < 3 and near:
            loaf(a, 0.87 + 0.34*i, 1.25, -0.02, 0.15, 0.10, near, i + 2)
    # y 1.48: round loaves on the left, baguettes standing in a basket on the right
    for i in range(0, 4, wide):
        loaf(a, -1.70 + 0.35*i, 1.48, 0.0, 0.13, 0.13, near, i + 2, tall=0.09)
    turn(a, 1.42, 0.0, [(1.48, 0.13), (1.70, 0.16)], 8 if near else 5, [(0xB58A52, 'matte')])
    for i in range(0, 5, step):
        t = tau*i/5
        a.tube((1.42 + 0.06*cos(t), 1.50, 0.06*sin(t)), (1.42 + 0.13*cos(t), 2.02 + 0.03*(i % 2), 0.10*sin(t)), 0.032, (0xC4863A, 0xB9782C)[i % 2], 'matte',
               sides=5 if near else 3)
    for i in range(0, 2, step):
        loaf(a, 0.70 + 0.33*i, 1.48, 0.0, 0.14, 0.10, near, i + 1)
    # y 1.83: baskets of rolls on the left; y 2.19: bags and jars along the top
    for i, x in enumerate((-1.62, -1.12, -0.72)):
        if near or i == 0:
            turn(a, x, 0.0, [(1.83, 0.12), (1.91, 0.16)], 8 if near else 5, [(0xB58A52, 'matte')])
            lump(a, (x, 1.93, 0.0), (0.13, 0.07, 0.13), (0x8E5F36, 0xC4863A)[i % 2], (0x7A4E2C, 0xE2B052)[i % 2], rot=0.5*i, fine=near)
    for i, (x, h) in enumerate(((-1.80, 0.24), (-1.56, 0.30), (-0.30, 0.22), (0.02, 0.28), (0.90, 0.24), (1.20, 0.30), (1.56, 0.22))):
        if near or i % 6 == 0:
            if i % 3 == 2:
                a.tube((x + 0.09, 2.19, 0.0), (x + 0.09, 2.19 + h*0.8, 0.0), 0.085, (0xF1E8D0, 0xD9A441)[i % 2], 'paint', sides=8 if near else 5)
            else:
                bag(a, x, 2.19, 0.20, h, -0.10, 0.12, KRAFT if i % 2 == 0 else 0xE9DFC4)


# ----------------------------------------------------------------------------
# rackrose
# ----------------------------------------------------------------------------
def bunch(a, cx, cz, y, r, h, seed, near, pot=ZINC):
    """Pot or bucket of flowers: a mass of green with heads standing clear of it."""
    if near:
        turn(a, cx, cz, [(y, r*0.75), (y + h, r)], 8, [pot])
    lump(a, (cx, y + h + (0.05 if near else -0.02), cz), (r*1.1, 0.09 if near else 0.13, min(r*1.1, 0.20 - abs(cz))), 0x264F36, 0x80924E, rot=seed,
         fine=near, mat='leaf')
    k = 6 if near else 2
    for i in range(k):                                                                         # heads reach y + h + 0.26 at most
        t = tau*i/k + seed
        e = (cx + r*0.9*cos(t), y + h + 0.12 + 0.03*((i + seed) % 3), max(min(cz + r*0.7*sin(t), 0.15), -0.15))
        head(a, e, unit((0.4*cos(t), 1.0, 0.3)), 0.05 if near else 0.08, 0.05 if near else 0.085, BLOOMS[(i + seed) % len(BLOOMS)],
             fine=near and i % 3 == 0)


def cone(a, x, y, z, seed, near):
    """Neat paper cone of flowers standing point-down in a rack."""
    mouth = [(x + 0.07*cos(tau*k/5), y + 0.26, z + 0.07*sin(tau*k/5)) for k in range(5)]
    for k in range(5):
        out(a, [(x, y, z), mouth[k], mouth[(k + 1) % 5]], (x, y + 0.2, z), KRAFT if k % 2 else 0xF1E6CF, 'matte')
    lump(a, (x, y + 0.29, z), (0.075, 0.06, 0.075), 0x264F36, 0x80924E, rot=seed, fine=near, mat='leaf')
    for i in range(3 if near else 1):
        t = tau*i/3 + seed
        head(a, (x + 0.04*cos(t), y + 0.34, z + 0.04*sin(t)), unit((0.3*cos(t), 1.0, 0.4)), 0.04 if near else 0.07, 0.04 if near else 0.08,
             BLOOMS[(i + seed) % len(BLOOMS)], fine=False)


def rackrose(a, lod):
    near = lod == 0
    back(a, 2.58, (0x3F5A52, 'paint'))
    post(a, -1.90, 0.0, 2.58, ACC)
    post(a, 1.90, 0.0, 2.58, ACC)
    shelf(a, -1.88, 1.88, 2.14, near)
    # two plant stands: three shelves on the left, four narrower ones on the right
    for i, y in enumerate((0.30, 0.72, 1.14)):
        shelf(a, -1.86, -0.96, y, near, PINE, 0.18)
        for k, x in enumerate((-1.68, -1.14) if i < 2 else (-1.66, -1.30)):
            if near or k == 0:
                bunch(a, x + 0.03*(i % 2), 0.0, y + 0.03, 0.13 if i < 2 else 0.11, 0.12, i*2 + k + 1, near, ZINC if (i + k) % 2 else (0xB3683A, 'matte'))
    for i, y in enumerate((0.26, 0.64, 1.02, 1.42)):
        shelf(a, 1.02, 1.86, y, near, PINE, 0.18)
        if i == 3:
            for k in range(0, 4, 1 if near else 2):                                            # the rack of paper cones on the top step
                cone(a, 1.14 + 0.20*k, y + 0.03, 0.0, k + 2, near)
        else:
            for k, x in enumerate((1.22, 1.64)):
                if near or k == 1:
                    bunch(a, x - 0.02*(i % 2), 0.0, y + 0.03, 0.12, 0.09, i*2 + k + 4, near, (0xB3683A, 'matte') if (i + k) % 2 else ZINC)
    if near:
        for x in (-1.84, -0.98, 1.04, 1.84):
            box(a, x - 0.012, x + 0.012, 0.0, 1.17 if x < 0 else 1.45, 0.13, 0.155, ZINC, skip='yY')     # slim stand legs
    # three big buckets on the floor in the middle, all under y 1.10
    for i, x in enumerate((-0.58, -0.14, 0.30)):
        bunch(a, x, 0.02, 0.0, 0.16, 0.36 + 0.04*(i % 2), i + 3, near)
    # a small A-board tucked between the buckets and the right-hand stand: blank dark panel in an accent frame
    fb = [(0.56, 0.0, 0.19), (0.94, 0.0, 0.19), (0.94, 0.78, 0.03), (0.56, 0.78, 0.03)]
    out(a, fb, (0.75, 0.4, -1.0), 0x1D2B38, 'paint')
    out(a, [(0.56, 0.0, -0.13), (0.94, 0.0, -0.13), (0.94, 0.78, 0.01), (0.56, 0.78, 0.01)], (0.75, 0.4, 1.0), *HARD_D)
    if near:
        n = unit((0.0, 0.16, 0.78))
        for p0, p1, side in ((fb[0], fb[1], n), (fb[3], fb[2], n), (fb[0], fb[3], X), (fb[1], fb[2], X)):
            bar(a, p0, p1, cross(n, sub(p1, p0)), n, 0.045, 0.014, ACC)
        a.box((0.75, 0.79, 0.02), (0.40, 0.03, 0.05), 0x714433, 'matte')
    # one hanging braid, left of the calm middle: bulbs and dried heads plaited down a cord
    a.tube((-0.70, 2.14, 0.02), (-0.70, 1.30, 0.02), 0.012, 0xC9B48A, 'matte', sides=4 if near else 3, cap=False)
    for i in range(0, 9, 1 if near else 3):
        s = 1 if i % 2 else -1
        lump(a, (-0.70 + s*0.045, 2.02 - 0.085*i, 0.03 + 0.02*(i % 3)), (0.06, 0.055, 0.06), (0xE9DFC4, 0xD8B8A0, 0xC9A26F)[i % 3], (0xF4EFE2, 0xCD3F6F, 0xECA830)[i % 3],
             rot=0.6*i, fine=near)
    if near:
        for i in range(3):
            both(a, ((-0.70, 1.30, 0.02), (-0.76 + 0.06*i, 1.16, 0.0 + 0.03*i), (-0.72 + 0.06*i, 1.18, 0.05)), 0xC9B48A)
    # along the top: dried bunches hanging head-down over the left stand, pots on the shelf, ivy trailing at the right end
    for i, x in enumerate((-1.72, -1.42, -1.12) if near else ()):
        tip = (x, 2.14, 0.04)
        ring = [(x + 0.08*cos(tau*k/5), 1.90 - 0.03*(i % 2), 0.04 + 0.08*sin(tau*k/5)) for k in range(5)]
        for k in range(5):
            out(a, [tip, ring[k], ring[(k + 1) % 5]], (x, 2.0, 0.04), 0x80924E if k % 2 else 0x3F6B45, 'leaf')
        head(a, (x, 1.895 - 0.03*(i % 2), 0.04), (0.0, -1.0, 0.25), 0.08, 0.06, BLOOMS[(i*2 + 1) % len(BLOOMS)], fine=near)
    for i, x in enumerate((-0.30, 0.55, 1.45) if near else (-0.30, 1.45)):
        bunch(a, x, 0.0, 2.17, 0.12, 0.12, i + 7, near, (0xB3683A, 'matte'))
    if near:
        for i in range(6):
            x = 1.28 + 0.11*i
            both(a, ((x - 0.04, 2.13, 0.19), (x + 0.04, 2.13, 0.19), (x + 0.01, 2.13 - 0.10 - 0.04*(i % 3), 0.20)), (0x264F36, 0x3F6B45)[i % 2])


def create(a):
    for name, build in (('rackwax', rackwax), ('racktime', racktime), ('rackbread', rackbread), ('rackrose', rackrose)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
