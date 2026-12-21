"""Bottom to Top · group 22 · River Street yard: forklift, stillage, skip, weighhouse, pallet.

Game axes: +X right, +Y up, +Z front. Ground origin at the footprint centre,
one static 'body' each, two LODs. Both face windings are seen: open shells are
single skins, flat graphics are tiled or stand 12-15 mm proud. Plant paint is
the 'accent' channel throughout.
"""
from math import cos, sin, tau, hypot

BLACK, TYRE, STEEL, STEEL_D, WORN, CREAM = 0x14171A, 0x101214, 0x9AA5A8, 0x5A646A, 0x3B4248, 0xF0E6CC
RED, RED_D, GREEN, GREEN_D, SLATE, TIMBER, TIMBER_D = 0xA8452F, 0x963D2A, 0x1F5F5A, 0x184A46, 0x3A4046, 0xB98A52, 0x94683A
COIL, COIL_L, COIL_D, STRAP, PALE, ORANGE, WARM = 0x7F8C92, 0xA9B5BA, 0x58636A, 0x2D4E86, 0xF4F4EE, 0xFF7A1E, 0xFFD08A
A, AD = ('accent', 'paint'), (0xC49A1A, 'paint')
WEIGH_PANEL = (1.30, 2.85, 2.21)                                                               # cream name panel, 2.20 wide x 0.34 high


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def out(a, pts, c, col, mat='paint'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def qf(a, x0, x1, y0, y1, z, c, m='paint'):
    a.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, m)


def qb(a, x0, x1, y0, y1, z, c, m='paint'):
    a.face([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], c, m)


def qr(a, x, y0, y1, z0, z1, c, m='paint'):
    a.face([(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)], c, m)


def ql(a, x, y0, y1, z0, z1, c, m='paint'):
    a.face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, m)


def qt(a, x0, x1, y, z0, z1, c, m='paint'):
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], c, m)


def qu(a, x0, x1, y, z0, z1, c, m='paint'):
    a.face([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], c, m)


def block(a, x0, x1, y0, y1, z0, z1, c, m='paint', skip=''):
    """Box by extents; skip any of f b l r t u (front, back, left, right, top, under)."""
    x0, x1 = min(x0, x1), max(x0, x1)
    z0, z1 = min(z0, z1), max(z0, z1)
    if 'f' not in skip: qf(a, x0, x1, y0, y1, z1, c, m)
    if 'b' not in skip: qb(a, x0, x1, y0, y1, z0, c, m)
    if 'l' not in skip: ql(a, x0, y0, y1, z0, z1, c, m)
    if 'r' not in skip: qr(a, x1, y0, y1, z0, z1, c, m)
    if 't' not in skip: qt(a, x0, x1, y1, z0, z1, c, m)
    if 'u' not in skip: qu(a, x0, x1, y0, z0, z1, c, m)


def prism(a, x0, x1, sec, col, mat='paint', skip=(), ends=True):
    """Convex (y, z) section extruded along X from x0 to x1. Side i joins sec[i] to sec[i+1]."""
    n = len(sec)
    c = ((x0 + x1) / 2, sum(p[0] for p in sec) / n, sum(p[1] for p in sec) / n)
    for i in range(n):
        if i in skip:
            continue
        (ya, za), (yb, zb) = sec[i], sec[(i + 1) % n]
        out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], c, col, mat)
    if ends:
        for x in (x0, x1):
            pts = [(x, y, z) for y, z in sec]
            for k in range(1, n - 1):
                out(a, [pts[0], pts[k], pts[k + 1]], c, col, mat)


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def lathe(a, levels, cols):
    """Stack of plan outlines (y, [(x, z)...]) from the bottom up, each with its +X side heading to +Z first."""
    n = len(levels[0][1])
    verts, groups = [], {}
    for y, plan in levels:
        verts += [(x, y, z) for x, z in plan]
    for l in range(len(levels) - 1):
        for i in range(n):
            j = (i + 1) % n
            groups.setdefault(cols[l], []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    send(a, verts, groups)


def rect(hx, hz):
    return [(hx, -hz), (hx, hz), (-hx, hz), (-hx, -hz)]


def mk(A, B):
    """Wall frame (u along the wall, y up, d outward) from plan point A to B."""
    L = hypot(B[0] - A[0], B[1] - A[1])
    ux, uz = (B[0] - A[0]) / L, (B[1] - A[1]) / L
    cx, cz = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2

    def M(u, y, d=0.0):
        return (cx + u*ux - d*uz, y, cz + u*uz + d*ux)
    return M, L


def fq(a, M, u0, u1, y0, y1, d, key):
    a.face([M(u0, y0, d), M(u1, y0, d), M(u1, y1, d), M(u0, y1, d)], *key)


def fgrid(a, M, u0, u1, ys, ops, tone):
    """Wall cut round rectangular openings (u0, u1, y0, y1). ys: bottom, colour breaks, top. tone(y) -> key."""
    cuts = sorted(set(ys) | {v for o in ops for v in (o[2], o[3]) if ys[0] < v < ys[-1]})
    for ya, yb in zip(cuts, cuts[1:]):
        ym, cur = (ya + yb) / 2, u0
        for o in sorted(o for o in ops if o[2] < ym < o[3]):
            if o[0] > cur + 1e-6:
                fq(a, M, cur, o[0], ya, yb, 0, tone(ym))
            cur = o[1]
        if cur < u1 - 1e-6:
            fq(a, M, cur, u1, ya, yb, 0, tone(ym))


def returns(a, M, o, depth, key, sill=True):
    """The four returns of a rectangular opening o cut by fgrid, running in to depth (negative)."""
    P = [(o[0], o[2]), (o[1], o[2]), (o[1], o[3]), (o[0], o[3])]
    for i in range(0 if sill else 1, 4):
        j = (i + 1) % 4
        a.face([M(*P[i], 0), M(*P[j], 0), M(*P[j], depth), M(*P[i], depth)], *key)


# ----------------------------------------------------------------------------
# forklift · 1.42 wide (x +-0.71), z -1.75..1.97, 2.34 to the beacon · forks to +Z, all four tyres and both fork tips on y=0
# ----------------------------------------------------------------------------
def forklift(a, lod):
    near = lod == 0
    K, S = (BLACK, 'paint'), (STEEL_D, 'metal')
    n = 12 if near else 8                                                                      # a vertex lands straight down, so the tread touches y=0
    # tyres: big front pair under the mast, smaller steering pair under the counterweight
    for sx in (-1, 1):
        a.tube((sx*0.49, 0.33, 0.45), (sx*0.71, 0.33, 0.45), 0.33, TYRE, 'rubber', sides=n)
        a.tube((sx*0.42, 0.27, -1.05), (sx*0.62, 0.27, -1.05), 0.27, TYRE, 'rubber', sides=n)
        if near:
            a.tube((sx*0.71, 0.33, 0.45), (sx*0.725, 0.33, 0.45), 0.16, 0xC49A1A, 'paint', sides=6)
            a.tube((sx*0.62, 0.27, -1.05), (sx*0.635, 0.27, -1.05), 0.13, 0xC49A1A, 'paint', sides=6)
    # chassis, bonnet and the deep cast counterweight wrapping the back
    block(a, -0.47, 0.47, 0.22, 0.95, -0.75, 0.62, *A)
    cw = [(0.25, -0.75), (0.25, -1.55), (0.55, -1.75), (1.12, -1.72), (1.25, -1.50), (1.25, -0.75)]
    if near:
        prism(a, -0.60, 0.60, cw, *AD, skip=(5,))
        block(a, -0.50, 0.50, 0.95, 1.10, -0.75, 0.02, *A, skip='u')                         # bonnet under the seat
        block(a, -0.50, 0.50, 0.95, 1.22, 0.25, 0.60, *A, skip='u')                          # dash cowl
        for sx in (-1, 1):
            block(a, sx*0.47, sx*0.73, 0.68, 0.74, 0.05, 0.85, *A)                           # front mudguard
            for i in range(3):                                                               # hazard flashes on the counterweight's flank
                z = -1.62 + 0.26*i
                x = sx*0.613
                out(a, [(x, 0.62, z), (x, 0.62, z + 0.11), (x, 1.05, z + 0.26), (x, 1.05, z + 0.15)], (0, 0.8, -1.2), *K)
            block(a, sx*0.30, sx*0.44, 1.02, 1.12, 0.60, 0.66, WARM, 'lamp', skip='b')        # work lamps
        block(a, -0.20, 0.20, 0.80, 0.90, -1.762, -1.74, 0xC8281E, 'tail', skip='f')         # rear lamp bar
    else:
        block(a, -0.60, 0.60, 0.25, 1.25, -1.72, -0.75, *AD, skip='f')
        block(a, -0.50, 0.50, 0.95, 1.20, -0.75, 0.60, *A, skip='u')
    # seat and steering
    block(a, -0.25, 0.25, 1.10, 1.20, -0.55, -0.10, *K, skip='u')
    block(a, -0.25, 0.25, 1.20, 1.66, -0.64, -0.54, *K, skip='u')
    if near:
        a.beam((0.0, 1.15, 0.32), (0.0, 1.40, 0.13), 0.05, BLACK, 'paint')
        a.tube((0.0, 1.40, 0.13), (0.0, 1.425, 0.111), 0.17, BLACK, 'paint', sides=8)        # steering wheel
        a.beam((0.34, 1.20, 0.40), (0.34, 1.42, 0.46), 0.03, BLACK, 'paint')                 # lift lever
    # overhead guard: four posts, a barred roof, the orange beacon
    for sx in (-1, 1):
        a.beam((sx*0.50, 1.08, 0.52), (sx*0.50, 2.20, 0.36), 0.07, 'accent', 'paint')
        a.beam((sx*0.50, 1.08, -0.72), (sx*0.50, 2.20, -0.60), 0.07, 'accent', 'paint')
        if near:
            block(a, sx*0.465, sx*0.535, 2.18, 2.25, -0.64, 0.40, *A)
    if near:
        for z in (-0.62, -0.36, -0.12, 0.12, 0.36):
            block(a, -0.47, 0.47, 2.19, 2.24, z - 0.025, z + 0.025, *A, skip='lr')
        a.tube((0.0, 2.24, -0.50), (0.0, 2.34, -0.50), 0.06, ORANGE, 'lit', sides=6)
        block(a, -0.09, 0.09, 2.21, 2.25, -0.59, -0.41, *K, skip='u')
    else:
        block(a, -0.535, 0.535, 2.18, 2.25, -0.64, 0.40, *A)
        block(a, -0.06, 0.06, 2.25, 2.34, -0.56, -0.44, ORANGE, 'lit', skip='u')
    # double mast: outer and inner channels, ties, lift ram, chains
    for sx in (-1, 1):
        block(a, sx*0.27, sx*0.37, 0.08, 2.15, 0.70, 0.82, *S, skip='u' if near else 'tu')
        if near:
            block(a, sx*0.17, sx*0.25, 0.12, 2.04, 0.72, 0.80, STEEL, 'metal', skip='u')
            a.beam((sx*0.11, 0.50, 0.835), (sx*0.11, 1.95, 0.835), 0.025, BLACK, 'metal')    # lift chain
            a.beam((sx*0.42, 0.60, 0.52), (sx*0.42, 0.95, 0.72), 0.05, STEEL, 'metal')       # tilt ram
    for y in ((0.20, 1.10, 2.05) if near else (2.05,)):
        block(a, -0.37, 0.37, y, y + 0.08, 0.72, 0.80, *S, skip='lr')
    if near:
        a.tube((0.0, 0.20, 0.76), (0.0, 1.90, 0.76), 0.05, STEEL, 'metal', sides=6)
    # carriage with a load backrest, and two thick forks lying on the ground
    for y in (0.36, 0.76):
        block(a, -0.55, 0.55, y, y + 0.12, 0.82, 0.88, *K)
    if near:
        for x in (-0.50, -0.25, 0.0, 0.25, 0.50):
            block(a, x - 0.02, x + 0.02, 0.88, 1.32, 0.83, 0.87, *K, skip='u')
        block(a, -0.52, 0.52, 1.30, 1.35, 0.83, 0.87, *K)
    for sx in (-1, 1):
        x0, x1 = sorted((sx*0.22, sx*0.34))
        block(a, x0, x1, 0.0, 0.86, 0.88, 0.94, WORN, 'metal', skip='u')                     # shank
        prism(a, x0, x1, [(0.0, 0.88), (0.065, 0.88), (0.065, 1.50), (0.022, 1.97), (0.0, 1.97)], WORN, 'metal')   # blade, tip on the ground


# ----------------------------------------------------------------------------
# stillage · steel coil in a sleeper cradle · x +-1.42, z +-1.10, top y=1.96 · coil axis along X, open core
# ----------------------------------------------------------------------------
def stillage(a, lod):
    near = lod == 0
    cy, ro, ri, hw = 1.10, 0.86, 0.30, 0.62
    n = 12 if near else 8

    def pt(x, r, k):
        t = tau * k / n
        return (x, cy + r*cos(t), r*sin(t))

    def band(xa, ra, xb, rb, col, ref, mat='metal'):
        for k in range(n):
            j = (k + 1) % n
            out(a, [pt(xa, ra, k), pt(xa, ra, j), pt(xb, rb, j), pt(xb, rb, k)], ref, col, mat)

    axis, far = (0.0, cy, 0.0), None
    # outer wrap with two strap bands, the bore, and both ends as concentric laps of the roll
    xs = [-hw, -0.36, -0.28, 0.28, 0.36, hw] if near else [-hw, hw]
    for i, (xa, xb) in enumerate(zip(xs, xs[1:])):
        band(xa, ro, xb, ro, STRAP if i % 2 else COIL, axis, 'paint' if i % 2 else 'metal')
    band(-hw, ri, hw, ri, COIL_D, axis)                                                       # the open bore
    for s in (-1, 1):
        ref = (0.0, cy, 0.0)
        if near:
            band(s*hw, ri, s*hw, 0.58, COIL_L, ref)
            band(s*hw, 0.58, s*hw, ro, COIL, ref)
        else:
            band(s*hw, ri, s*hw, ro, COIL_L, ref)
    # cradle: three cross bearers, two long sleepers, chocks against the coil
    for x in ((-1.10, 0.0, 1.10) if near else (-1.10, 1.10)):
        block(a, x - 0.12, x + 0.12, 0.0, 0.14, -1.10, 1.10, TIMBER_D, 'matte', skip='u')
    for s in (-1, 1):
        block(a, -1.42, 1.42, 0.14, 0.28, s*0.60, s*0.84, TIMBER, 'matte', skip='u')
        prism(a, -0.56, 0.56, [(0.28, s*0.44), (0.28, s*0.98), (0.80, s*0.98)], TIMBER_D, 'matte', skip=(0,))
        if near:
            # tie-down straps from the coil's flank to the sleeper, continuing the two strap bands
            for xa in (-0.36, 0.28):
                out(a, [(xa, cy, s*0.872), (xa + 0.08, cy, s*0.872), (xa + 0.08, 0.28, s*1.02), (xa, 0.28, s*1.02)], axis, STRAP, 'paint')
            block(a, -0.20, -0.08, 0.28, 0.36, s*1.00, s*1.08, STEEL, 'metal', skip='u')     # ratchet


# ----------------------------------------------------------------------------
# skip · angular open skip · x +-1.94, z +-0.99, rim at y=1.47
# ----------------------------------------------------------------------------
def skip(a, lod):
    near = lod == 0
    levels = [(0.12, rect(1.15, 0.72)), (0.75, rect(1.60, 0.88)), (1.40, rect(1.90, 0.95))]
    lathe(a, levels, [A, A])
    qt(a, -1.15, 1.15, 0.12, -0.72, 0.72, *AD)
    # rolled rim
    lathe(a, [(1.40, rect(1.90, 0.95)), (1.40, rect(1.94, 0.99)), (1.47, rect(1.94, 0.99)), (1.47, rect(1.86, 0.91))] if near else
             [(1.40, rect(1.94, 0.99)), (1.47, rect(1.94, 0.99))], [AD, AD, AD] if near else [AD])
    for sx in (-1, 1):
        block(a, sx*0.95, sx*0.75, 0.0, 0.12, -0.74, 0.74, STEEL_D, 'metal', skip='tu')       # skids
    # pale reflective stripes at the four corners of the long sides
    for sz in (-1, 1):
        for sx in (-1, 1):
            for i in range(2 if near else 1):
                xa, xb = sx*(1.40 - 0.22*i), sx*(1.52 - 0.22*i)                               # raked parallel to the end wall, inside it
                out(a, [(xa, 0.80, sz*0.899), (xb, 0.80, sz*0.899), (xb + sx*0.10, 1.32, sz*0.955), (xa + sx*0.10, 1.32, sz*0.955)],
                    (0, 1.0, 0), PALE, 'mark')
        if near:
            for x in (-0.55, 0.55):                                                           # pressed ribs and lifting pins
                for (ya, za), (yb, zb) in (((0.16, 0.745), (0.75, 0.895)), ((0.75, 0.895), (1.38, 0.963))):   # follows the side's kink
                    out(a, [(x - 0.05, ya, sz*za), (x + 0.05, ya, sz*za), (x + 0.05, yb, sz*zb), (x - 0.05, yb, sz*zb)], (0, 0.8, 0), *AD)
            for x in (-1.25, 1.25):
                block(a, x - 0.06, x + 0.06, 1.05, 1.17, sz*0.90, sz*1.04, STEEL, 'metal', skip='b' if sz > 0 else 'f')
    # scrap: a dark fill with offcuts, a bent section and a coil of swarf standing clear of the rim
    qt(a, -1.72, 1.72, 1.02, -0.90, 0.90, WORN, 'matte')
    a.box((-0.80, 1.16, 0.20), (0.90, 0.30, 0.50), STEEL_D, 'metal')
    a.beam((0.10, 1.05, -0.50), (1.30, 1.38, 0.30), 0.12, 0x8E4A2C, 'metal')
    a.box((0.70, 1.12, 0.45), (0.55, 0.22, 0.40), COIL, 'metal')
    if near:
        a.beam((-1.40, 1.05, -0.40), (-0.30, 1.40, -0.65), 0.08, STEEL, 'metal')
        a.tube((-0.20, 1.02, 0.55), (-0.20, 1.34, 0.55), 0.22, 0x8E4A2C, 'metal', sides=6)
        a.box((1.25, 1.10, -0.35), (0.40, 0.26, 0.60), 0x6A7378, 'metal')


# ----------------------------------------------------------------------------
# weighhouse · dispatch hut · walls x +-2.94, z +-2.18, roof to x +-3.14, z +-2.38; eaves 3.10, ridge 4.38, footing -0.45
# Front (+Z): door at x -2.1..-1.1, three windows to its right, cream name panel on the fascia above them.
# ----------------------------------------------------------------------------
HX, HZ = 2.94, 2.18


def hut_tone(y):
    if y < 1.0:
        return (RED, 'matte')
    return (GREEN_D, 'paint') if y > 2.6 else (GREEN, 'paint')


def hut_wall(a, A_, B_, wins, lod, door=None, glazed=True):
    """glazed walls get an opaque reflective pane in each window; the front is left open so the desk shows."""
    M, L = mk(A_, B_)
    ops = [(u - w/2, u + w/2, 1.10, 2.50) for u, w in wins]
    fgrid(a, M, -L/2, L/2, [-0.45, 1.0, 2.6, 3.10], ops + ([door] if door else []), hut_tone)
    C = (CREAM, 'paint')
    for o in ops:
        returns(a, M, o, -0.07, C)
        if glazed:
            fq(a, M, o[0], o[1], 1.10, 2.50, -0.07, (0x6F97A8, 'window'))
        if lod == 0:
            um = (o[0] + o[1]) / 2                                                            # slim glazing bars
            fq(a, M, um - 0.025, um + 0.025, 1.10, 2.50, -0.035, C)
            fq(a, M, o[0], o[1], 2.02, 2.07, -0.036, C)
            # cream head trim standing 3 cm off the wall over the window: face, underside and both ends
            u0, u1, y0, y1, d = o[0] - 0.06, o[1] + 0.06, 2.50, 2.60, 0.03
            fq(a, M, u0, u1, y0, y1, d, C)
            a.face([M(u0, y0, 0), M(u1, y0, 0), M(u1, y0, d), M(u0, y0, d)], *C)
            a.face([M(u0, y0, 0), M(u0, y0, d), M(u0, y1, d), M(u0, y1, 0)], *C)
            a.face([M(u1, y0, d), M(u1, y0, 0), M(u1, y1, 0), M(u1, y1, d)], *C)
    return M, L


def weighhouse(a, lod):
    near = lod == 0
    # walls: brick to the sill, timber-framed green window band, darker green fascia
    door = (-2.10, -1.10, 0.08, 2.10)
    M, L = hut_wall(a, (-HX, HZ), (HX, HZ), [(-0.25, 1.0), (0.95, 1.0), (2.15, 1.0)], lod, door, glazed=False)
    returns(a, M, door, -0.08, (CREAM, 'paint'), sill=True)
    fq(a, M, -2.10, -1.10, 0.08, 1.10, -0.08, (GREEN_D, 'paint'))                              # door: panelled below, glazed above
    fq(a, M, -2.10, -1.10, 1.10, 2.10, -0.08, (0x5F8FA3, 'window'))
    a.face([M(1.30 - 1.10, 2.68, 0.03), M(1.30 + 1.10, 2.68, 0.03), M(1.30 + 1.10, 3.02, 0.03), M(1.30 - 1.10, 3.02, 0.03)], CREAM, 'paint')
    hut_wall(a, (HX, HZ), (HX, -HZ), [(-1.35, 1.1), (0.0, 1.1), (1.35, 1.1)], lod)
    hut_wall(a, (HX, -HZ), (-HX, -HZ), [(-2.1, 1.1), (2.1, 1.1)], lod)                         # solid wall between them for the pin board
    hut_wall(a, (-HX, -HZ), (-HX, HZ), [(-1.35, 1.1), (0.0, 1.1), (1.35, 1.1)], lod)
    # hipped slate roof with a flat soffit back to the wall head
    E, Rg, ref = (3.14, 2.38), 0.76, (0.0, 3.0, 0.0)
    SL = (SLATE, 'roof')
    out(a, [(-E[0], 3.10, E[1]), (E[0], 3.10, E[1]), (Rg, 4.38, 0), (-Rg, 4.38, 0)], ref, *SL)
    out(a, [(-E[0], 3.10, -E[1]), (E[0], 3.10, -E[1]), (Rg, 4.38, 0), (-Rg, 4.38, 0)], ref, *SL)
    for s in (-1, 1):
        out(a, [(s*E[0], 3.10, -E[1]), (s*E[0], 3.10, E[1]), (s*Rg, 4.38, 0)], ref, *SL)
        out(a, [(s*E[0], 3.10, -E[1]), (s*E[0], 3.10, E[1]), (s*HX, 3.10, HZ), (s*HX, 3.10, -HZ)], (0, 9, 0), CREAM, 'paint')
        out(a, [(-E[0], 3.10, s*E[1]), (E[0], 3.10, s*E[1]), (HX, 3.10, s*HZ), (-HX, 3.10, s*HZ)], (0, 9, 0), CREAM, 'paint')
    # floor, desk along the front windows, warm lamp over the door
    qt(a, -HX, HX, 0.06, -HZ, HZ, 0x6F6A60, 'matte')
    block(a, -0.60, 2.70, 0.74, 0.80, 1.30, 2.00, TIMBER, 'matte')
    block(a, -1.74, -1.46, 2.32, 2.46, HZ, HZ + 0.14, WARM, 'lamp', skip='b')                  # over the door
    # the working shift: a cream pin board on the back wall and a lit pendant over the desk, both seen through the front windows
    zb = -HZ + 0.03
    qf(a, -1.30, 1.30, 1.30, 2.45, zb, CREAM, 'paint')
    block(a, 0.82, 1.18, 2.02, 2.16, 1.47, 1.83, 0xFFE9B0, 'lit')
    if not near:
        return
    a.beam((1.0, 2.16, 1.65), (1.0, 3.08, 1.65), 0.02, BLACK, 'metal')                         # pendant flex
    lathe(a, [(2.14, [(1.0 + x, 1.65 + z) for x, z in rect(0.30, 0.30)]), (2.34, [(1.0 + x, 1.65 + z) for x, z in rect(0.07, 0.07)])],
          [(GREEN_D, 'paint')])                                                               # enamel shade over the lit bulb
    for sx in (-1, 1):                                                                        # board frame
        block(a, sx*1.30, sx*1.36, 1.24, 2.51, -HZ, -HZ + 0.05, TIMBER_D, 'matte', skip='b')
    for y in (1.24, 2.45):
        block(a, -1.30, 1.30, y, y + 0.06, -HZ, -HZ + 0.05, TIMBER_D, 'matte', skip='b')
    zc = zb + 0.013
    for i, (x, y, w, h, col) in enumerate(((-1.10, 1.95, 0.30, 0.38, 0x58B878), (-0.72, 1.90, 0.30, 0.42, 0x58B878),
                                           (-0.34, 1.98, 0.30, 0.34, 0x8FD9B6), (0.10, 1.92, 0.30, 0.40, 0x58B878),
                                           (0.52, 1.96, 0.30, 0.36, 0xFFB52E), (-1.05, 1.42, 0.44, 0.34, 0xF4F4EE),
                                           (-0.45, 1.40, 0.36, 0.38, 0x58B878), (0.20, 1.44, 0.62, 0.30, 0x2D4E86))):
        qf(a, x, x + w, y, y + h, zc, col, 'paint')                                           # job cards, a notice and a chart
        if i < 5:
            qf(a, x + w/2 - 0.04, x + w/2 + 0.04, y + h - 0.03, y + h + 0.03, zc + 0.013, STEEL, 'metal')   # bulldog clips
    # filing cabinet in the back corner: three drawers with pale label slots, an amber pilot lamp on top
    block(a, 1.95, 2.60, 0.06, 1.38, -2.10, -1.50, 0x66757A, 'paint', skip='u')
    for i in range(3):
        y = 0.14 + 0.42*i
        qf(a, 2.00, 2.55, y, y + 0.36, -1.487, 0x7C8C92, 'paint')
        qf(a, 2.18, 2.37, y + 0.22, y + 0.29, -1.474, CREAM, 'paint')
    block(a, 2.20, 2.34, 1.38, 1.46, -1.86, -1.72, 0xFFB52E, 'lit', skip='u')
    block(a, -0.40, 2.50, 3.10, 3.16, 2.30, 2.38, SLATE, 'roof', skip='u')                    # gutter board on the front eave
    block(a, -0.70, 0.70, 4.36, 4.44, -0.05, 0.05, 0x2A2F34, 'roof', skip='u')                # ridge
    for sx in (-1, 1):
        for sz in (-1, 1):                                                                    # corner posts of the timber frame
            block(a, sx*(HX - 0.10), sx*(HX + 0.03), 1.0, 3.10, sz*(HZ - 0.10), sz*(HZ + 0.03), GREEN_D, 'paint', skip='tu')
    block(a, -2.20, -1.00, -0.45, 0.08, HZ, HZ + 0.20, 0x8D8A82, 'stone', skip='bu')           # door step
    a.box((-1.22, 1.05, HZ - 0.06), (0.05, 0.12, 0.05), STEEL, 'metal')                        # door handle
    block(a, -1.65, -1.55, 2.46, 2.60, HZ, HZ + 0.08, BLACK, 'metal', skip='b')                # lamp bracket
    # inside: desk legs, ledger, weigh dial on a pillar, desk lamp, chair, shelf on the back wall
    for x in (-0.50, 2.60):
        block(a, x - 0.04, x + 0.04, 0.06, 0.74, 1.34, 1.96, TIMBER_D, 'matte', skip='tu')
    a.box((0.40, 0.84, 1.65), (0.42, 0.08, 0.30), 0x7A2E2A, 'paint')
    block(a, 1.50, 1.74, 0.80, 1.45, 1.52, 1.72, GREEN_D, 'paint', skip='u')
    for k in range(1, 7):                                                                     # the weigh dial faces the operator at -Z
        p0 = (1.62 + 0.16, 1.30, 1.505)
        pa = (1.62 + 0.16*cos(tau*k/8), 1.30 + 0.16*sin(tau*k/8), 1.505)
        pb = (1.62 + 0.16*cos(tau*(k + 1)/8), 1.30 + 0.16*sin(tau*(k + 1)/8), 1.505)
        a.face([p0, pb, pa], CREAM, 'paint')
    a.beam((2.30, 0.80, 1.70), (2.20, 1.15, 1.60), 0.03, BLACK, 'metal')
    a.box((2.17, 1.17, 1.57), (0.16, 0.08, 0.16), WARM, 'lamp')
    block(a, 0.75, 1.20, 0.06, 0.48, 0.55, 1.00, STEEL_D, 'metal', skip='u')                   # chair
    block(a, 0.75, 1.20, 0.48, 1.00, 0.50, 0.56, STEEL_D, 'metal', skip='u')
    block(a, -1.30, 1.30, 0.92, 0.97, -HZ + 0.02, -HZ + 0.32, TIMBER, 'matte')                 # shelf of box files under the board
    for i, c in enumerate((0x7A2E2A, GREEN, CREAM, 0x2D4E86)):
        block(a, -1.15 + 0.60*i, -0.80 + 0.60*i, 0.97, 1.22, -HZ + 0.04, -HZ + 0.30, c, 'paint', skip='u')


# ----------------------------------------------------------------------------
# pallet · packing cases on a pallet · x +-0.85, z +-0.65, 1.44 high, stepped
# ----------------------------------------------------------------------------
def pallet(a, lod):
    near = lod == 0
    cases = [((-0.80, -0.02, -0.60, 0.60), 0.15, 0.80, TIMBER), ((0.02, 0.80, -0.60, 0.26), 0.15, 0.72, 0xA87E48),
             ((-0.75, -0.10, -0.50, 0.30), 0.80, 1.42, 0xC79A5E)]
    if near:
        for x in (-0.79, 0.0, 0.79):
            block(a, x - 0.06, x + 0.06, 0.03, 0.12, -0.65, 0.65, TIMBER_D, 'matte', skip='tu')   # stringers
        block(a, -0.85, 0.85, 0.12, 0.15, -0.65, 0.65, TIMBER, 'matte')                        # deck
        for z in (-0.57, 0.57):
            block(a, -0.85, 0.85, 0.0, 0.03, z - 0.08, z + 0.08, TIMBER_D, 'matte', skip='t')   # bottom boards
    else:
        block(a, -0.85, 0.85, 0.0, 0.15, -0.65, 0.65, TIMBER_D, 'matte', skip='u')
    for (x0, x1, z0, z1), y0, y1, col in cases:
        block(a, x0, x1, y0, y1, z0, z1, col, 'matte', skip='u')
        e = 0.013
        for f in ((0.28, 0.72) if near else (0.5,)):                                           # steel bands over front, top and back
            xa = x0 + (x1 - x0)*f - 0.025
            qf(a, xa, xa + 0.05, y0, y1, z1 + e, STEEL_D, 'metal')
            qt(a, xa, xa + 0.05, y1 + e, z0, z1, STEEL_D, 'metal')
            qb(a, xa, xa + 0.05, y0, y1, z0 - e, STEEL_D, 'metal')
        if near:
            for xa in (x0, x1 - 0.07):                                                        # corner battens on the front
                block(a, xa, xa + 0.07, y0, y1, z1, z1 + 0.025, TIMBER_D, 'matte', skip='b')
            qf(a, x0 + 0.12, x0 + 0.30, y1 - 0.24, y1 - 0.10, z1 + e, CREAM, 'paint')          # blank docket


MODELS = [('forklift', forklift), ('stillage', stillage), ('skip', skip), ('weighhouse', weighhouse), ('pallet', pallet)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
