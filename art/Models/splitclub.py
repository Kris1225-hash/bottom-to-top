"""Bottom to Top · group 20 · Split Club race kit: timingarch, pennant.

Game axes: +X right, +Y up, +Z front. The player arrives from -Z looking along
+Z, so the faces that matter look to -Z. Origin on the road centre under the
arch / at the pennant's base. Both sides of every polygon are drawn: the header
face is tiled in one plane, fabric is a single skin, and decals stand 15 mm
proud of the surface behind them. Illuminated colour is ('accent', 'lit').
"""
from math import cos, sin, tau

TEAL, TEAL_D, IVORY, MINT, ORANGE, DARK, RUBBER, STEEL = 0x0F4C5C, 0x0B3A47, 0xF3EBD8, 0x8FD9B6, 0xF07A2B, 0x0C1E25, 0x15171A, 0x9AA5A8
LIT = ('accent', 'lit')
TITLE = (0.0, 5.63, -0.43)                                                                     # blank patch 4.50 wide x 0.72 high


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


def sq8(cx, hx, hz, c):
    return [(cx + hx, -hz + c), (cx + hx, hz - c), (cx + hx - c, hz), (cx - hx + c, hz), (cx - hx, hz - c), (cx - hx, -hz + c),
            (cx - hx + c, -hz), (cx + hx - c, -hz)]


def sq4(cx, hx, hz):
    return [(cx + hx, -hz), (cx + hx, hz), (cx - hx, hz), (cx - hx, -hz)]


def toward(a, pts2, z, col, mat='paint'):
    """Flat polygon of (x, y) points in the plane z, facing the arriving player (-Z)."""
    out(a, [(x, y, z) for x, y in pts2], (0.0, 0.0, z + 5.0), col, mat)


# ----------------------------------------------------------------------------
# timingarch · pillars centred x = +-4.87 (0.72 x 0.80 body), clear x +-4.46 up to y 4.95 (header underside 5.05),
# header x +-5.27, y 5.05..6.20, z +-0.43; lit bar to y 6.36. Title patch x +-2.25, y 5.27..5.99 on z = -0.43.
# ----------------------------------------------------------------------------
def header_face(a, stripes):
    """The -Z header face, tiled in one plane: dark title patch, teal margins, raked stripes out to both ends."""
    z, y0, y1 = -0.43, 5.13, 6.12
    toward(a, [(-2.25, 5.27), (2.25, 5.27), (2.25, 5.99), (-2.25, 5.99)], z, DARK)
    toward(a, [(-2.25, y0), (2.25, y0), (2.25, 5.27), (-2.25, 5.27)], z, TEAL)
    toward(a, [(-2.25, 5.99), (2.25, 5.99), (2.25, y1), (-2.25, y1)], z, TEAL)
    rake = 0.495
    w = (5.27 - 2.25 - rake) / stripes
    tones = (ORANGE, IVORY, MINT, TEAL, IVORY, ORANGE)
    for s in (-1, 1):
        toward(a, [(s*2.25, y0), (s*(2.25 + rake), y1), (s*2.25, y1)], z, TEAL)
        for i in range(stripes):
            c0, c1 = 2.25 + w*i, 2.25 + w*(i + 1)
            col = tones[(i * (6 // stripes)) % 6]
            toward(a, [(s*c0, y0), (s*c1, y0), (s*(c1 + rake), y1), (s*(c0 + rake), y1)], z, col)
        toward(a, [(s*(5.27 - rake), y0), (s*5.27, y0), (s*5.27, y1)], z, TEAL)


def timingarch(a, lod):
    near = lod == 0
    T, K = (TEAL, 'paint'), (RUBBER, 'rubber')
    for s in (-1, 1):
        cx = s * 4.87
        if near:
            lathe(a, [(-0.24, sq8(cx, 0.40, 0.46, 0.06)), (0.14, sq8(cx, 0.40, 0.46, 0.06)), (0.18, sq8(cx, 0.36, 0.40, 0.08)),
                      (5.08, sq8(cx, 0.36, 0.40, 0.08))], [K, K, T])
        else:
            lathe(a, [(-0.24, sq4(cx, 0.40, 0.46)), (0.14, sq4(cx, 0.36, 0.40)), (5.08, sq4(cx, 0.36, 0.40))], [K, T])
        zd = -0.415                                                                           # decals on the pillar's -Z face (z = -0.40)
        # little checker near the top, raked stripes below, a lit strip between
        for i in range(4):
            for j in range(2):
                if (i + j) % 2 == 0 and (near or j == 0):
                    x0 = cx - 0.28 + 0.14*i
                    toward(a, [(x0, 4.30 + 0.16*j), (x0 + 0.14, 4.30 + 0.16*j), (x0 + 0.14, 4.46 + 0.16*j), (x0, 4.46 + 0.16*j)], zd, IVORY)
        for i, col in enumerate((ORANGE, IVORY, MINT)):
            y = 0.70 + 0.55*i
            toward(a, [(cx - s*0.28, y), (cx + s*0.28, y + 0.28), (cx + s*0.28, y + 0.46), (cx - s*0.28, y + 0.18)], zd, col)
        if near:
            block(a, cx - 0.05, cx + 0.05, 2.60, 4.10, -0.445, -0.40, *LIT, skip='f')
            # outrigger stay to a rubber pad, ballast block at the foot
            a.beam((cx + s*0.30, 2.30, 0.0), (cx + s*1.30, 0.05, 0.0), 0.09, STEEL, 'metal')
            block(a, cx + s*1.05, cx + s*1.55, -0.24, 0.07, -0.22, 0.22, *K, skip='u')
            block(a, cx + s*0.41, cx + s*0.80, -0.24, 0.30, -0.30, 0.30, TEAL_D, 'paint', skip='u')
            block(a, s*4.50, s*4.72, 6.20, 6.36, -0.11, 0.11, *LIT, skip='u')                 # beacon on the header's shoulder
        else:
            toward(a, [(cx - 0.05, 2.60), (cx + 0.05, 2.60), (cx + 0.05, 4.10), (cx - 0.05, 4.10)], zd, *LIT)
    # header: bevelled box beam, its -Z face tiled separately
    sec = [(5.05, -0.35), (5.13, -0.43), (6.12, -0.43), (6.20, -0.35), (6.20, 0.35), (6.12, 0.43), (5.13, 0.43), (5.05, 0.35)] if near else \
          [(5.05, -0.43), (6.20, -0.43), (6.20, 0.43), (5.05, 0.43)]
    n = len(sec)
    ref = (0.0, 5.62, 0.0)
    front = 1 if near else 0
    for i in range(n):
        if i == front:
            continue
        (ya, za), (yb, zb) = sec[i], sec[(i + 1) % n]
        out(a, [(-5.27, ya, za), (5.27, ya, za), (5.27, yb, zb), (-5.27, yb, zb)], ref, *T)
    for x in (-5.27, 5.27):
        pts = [(x, y, z) for y, z in sec]
        for k in range(1, n - 1):
            out(a, [pts[0], pts[k], pts[k + 1]], ref, TEAL_D, 'paint')
    if near:
        header_face(a, 6)
    else:
        # the far header face is a plain box side, so its tiles span the whole height
        header_face(a, 3)
        toward(a, [(-5.27, 5.05), (5.27, 5.05), (5.27, 5.13), (-5.27, 5.13)], -0.43, TEAL)
        toward(a, [(-5.27, 6.12), (5.27, 6.12), (5.27, 6.20), (-5.27, 6.20)], -0.43, TEAL)
    # lit bar along the top on short posts
    block(a, -3.0, 3.0, 6.25, 6.36, -0.07, 0.07, *LIT, skip='' if near else 'u')
    if near:
        for x in (-3.0, -1.5, 0.0, 1.5, 3.0):
            block(a, x - 0.04, x + 0.04, 6.20, 6.26, -0.05, 0.05, STEEL, 'metal', skip='tu')
        # two raked ivory flashes on the back face
        for s in (-1, 1):
            out(a, [(s*2.6, 5.30, 0.445), (s*3.4, 5.30, 0.445), (s*3.9, 5.95, 0.445), (s*3.1, 5.95, 0.445)], ref, IVORY)


# ----------------------------------------------------------------------------
# pennant · feather banner 3.65 tall, swelling 0.82 to +X, fabric facing -Z; base radius 0.33 sunk to -0.21
# ----------------------------------------------------------------------------
POLE = [(0.0, 0.06, 0.020), (0.0, 2.20, 0.016), (0.03, 2.90, 0.013), (0.12, 3.35, 0.011), (0.30, 3.63, 0.008)]


def pole_x(y):
    for (xa, ya, _), (xb, yb, _) in zip(POLE, POLE[1:]):
        if ya <= y <= yb:
            return xa + (xb - xa) * (y - ya) / (yb - ya)
    return POLE[-1][0]


def pennant(a, lod):
    near = lod == 0
    # weighted base and collar
    a.tube((0, -0.21, 0), (0, 0.06, 0), 0.33, RUBBER, 'rubber', sides=8 if near else 6)
    if near:
        a.tube((0, 0.06, 0), (0, 0.30, 0), 0.06, TEAL_D, 'paint', sides=6)
    # pole: straight to 2.2 m, then bowing over to the right into the nose
    path = POLE if near else [POLE[0], POLE[1], POLE[4]]
    n = 3
    rings = [[(x + r*cos(tau*k/n + 0.5), y, r*sin(tau*k/n + 0.5)) for k in range(n)] for x, y, r in path]
    for l in range(len(path) - 1):
        ref = ((path[l][0] + path[l + 1][0]) / 2, (path[l][1] + path[l + 1][1]) / 2, 0.0)
        for k in range(n):
            j = (k + 1) % n
            out(a, [rings[l][k], rings[l][j], rings[l + 1][j], rings[l + 1][k]], ref, STEEL, 'metal')
    # fabric: rows from the hem to the nose, its leading edge on the pole line, soft folds growing towards the free edge
    if near:
        rows = [(0.55, 0.40), (0.95, 0.52), (1.50, 0.68), (2.10, 0.78), (2.60, 0.82), (3.00, 0.80), (3.30, 0.70), (3.50, 0.55)]
        cols = 3
    else:
        rows = [(0.55, 0.40), (1.50, 0.68), (2.60, 0.82), (3.30, 0.70), (3.50, 0.55)]
        cols = 2
    grid = []
    for i, (y, xr) in enumerate(rows):
        xl = pole_x(y)
        grid.append([(xl + (xr - xl) * c / cols, y - 0.05 * (c / cols) ** 2, 0.06 * (c / cols) * sin(1.3*i + 2.1*c)) for c in range(cols + 1)])
    for i in range(len(rows) - 1):
        for c in range(cols):
            band = (i * (2 if not near else 1) + c) % 4
            if i == 0:
                key = (IVORY, 'paint') if c % 2 == 0 else (TEAL, 'paint')                    # checker hem
            else:
                key = LIT if band in (0, 1) else (IVORY, 'paint') if band == 2 else (TEAL, 'paint')
            a.face([grid[i][c], grid[i][c + 1], grid[i + 1][c + 1]], *key)
            a.face([grid[i][c], grid[i + 1][c + 1], grid[i + 1][c]], *key)
    tip = (POLE[-1][0], POLE[-1][1], 0.0)
    for c in range(cols):                                                                     # rounded nose closing on the pole tip
        a.face([grid[-1][c], grid[-1][c + 1], tip], *LIT)
    if near:
        # hem weight tab and the tie that holds the foot of the fabric to the pole
        a.beam((0.0, 0.50, 0.0), grid[0][1], 0.02, TEAL_D, 'paint')
        a.box((0.0, 0.52, 0.0), (0.06, 0.06, 0.06), TEAL_D, 'paint')


MODELS = [('timingarch', timingarch), ('pennant', pennant)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
