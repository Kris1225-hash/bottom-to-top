"""Bottom to Top · group 15 · field sound kit: fieldkit (static 'body' + steerable 'capsule').

Game axes: +X right, +Y up, +Z front (towards the operator). The recorder face
looks to +Z at z=0.252; the microphone listens along -Z. 'capsule' pivots on
(0, 1.44, 0) about +Y and everything in it except the 5 cm of stem inside the
static collar sits above y=1.44, so it clears the post at any yaw. Both sides
of every polygon are drawn: dial faces are tiled in one plane and anything
raised stands on its own side walls.
"""
from math import cos, sin, tau

GRAPH, GRAPH_L, AMBER, CREAM, TEAL, IVORY = 0x2B3036, 0x3B424A, 0xF4A12C, 0xF4EFE2, 0x16495D, 0xEFE4C4
YELLOW, RUBBER, SCARLET, SILVER, DARK, PANEL = 0xF2C230, 0x15171A, 0xD8281C, 0xB7C8CD, 0x14181C, 0xDDD3BC
MUFF = (0x5C6770, 0x4B555E, 0x6E7982)
PIVOT = (0.0, 1.44, 0.0)
LABEL = (0.0, 0.64, 0.252)                                                                     # printable 0.40 wide x 0.065 high
FEET = ((0.0, -0.44), (0.48, 0.30), (-0.48, 0.30))


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def qf(a, x0, x1, y0, y1, z, c, m='matte'):
    a.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, m)


def qb(a, x0, x1, y0, y1, z, c, m='matte'):
    a.face([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], c, m)


def qr(a, x, y0, y1, z0, z1, c, m='matte'):
    a.face([(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)], c, m)


def ql(a, x, y0, y1, z0, z1, c, m='matte'):
    a.face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, m)


def qt(a, x0, x1, y, z0, z1, c, m='matte'):
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], c, m)


def qu(a, x0, x1, y, z0, z1, c, m='matte'):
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


def dial(a, cx, cy, r, ri, z0, z1, n, face, ring, side=True):
    """Round fitting facing +Z: face inside ri and a flat ring out to r in one plane, on a side wall from z0."""
    o = [(cx + r*cos(tau*k/n), cy + r*sin(tau*k/n)) for k in range(n)]
    i = [(cx + ri*cos(tau*k/n), cy + ri*sin(tau*k/n)) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        a.face([(cx, cy, z1), (i[k][0], i[k][1], z1), (i[j][0], i[j][1], z1)], *face)
        a.face([(i[k][0], i[k][1], z1), (o[k][0], o[k][1], z1), (o[j][0], o[j][1], z1), (i[j][0], i[j][1], z1)], *ring)
        if side:
            a.face([(o[k][0], o[k][1], z0), (o[j][0], o[j][1], z0), (o[j][0], o[j][1], z1), (o[k][0], o[k][1], z1)], *ring)


# ----------------------------------------------------------------------------
# body · tripod, post, collar, field case and cable
# ----------------------------------------------------------------------------
def body(a, lod):
    near = lod == 0
    Y, G = (YELLOW, 'paint'), (GRAPH, 'paint')
    # three yellow legs from the hub to rubber feet at y=-0.04, light braces back to the post
    for x, z in FEET:
        if near:
            a.tube((x*0.08, 0.55, z*0.08), (x, 0.02, z), 0.018, YELLOW, 'paint', sides=6)
            a.tube((x, -0.04, z), (x, 0.035, z), 0.032, RUBBER, 'rubber', sides=6)
            a.beam((0, 0.40, 0), (x*0.5, 0.29, z*0.5), 0.012, GRAPH, 'metal')
        else:
            a.tube((x*0.08, 0.55, z*0.08), (x, -0.04, z), 0.020, YELLOW, 'paint', sides=3)
    if near:
        a.tube((0, 0.50, 0), (0, 0.57, 0), 0.06, GRAPH, 'metal', sides=8)                     # hub
        a.tube((0, 0.38, 0), (0, 0.97, 0), 0.026, YELLOW, 'paint', sides=6)                   # lower post
        a.tube((0, 0.95, 0), (0, 1.37, 0), 0.018, SILVER, 'metal', sides=6)                   # upper post
        a.tube((0, 1.36, 0), (0, 1.44, 0), 0.040, GRAPH, 'metal', sides=8)                    # collar holding the capsule stem
        block(a, -0.05, 0.05, 0.70, 0.90, -0.035, 0.04, GRAPH, 'metal', skip='f')             # case bracket round the post
    else:
        a.tube((0, 0.38, 0), (0, 1.36, 0), 0.024, YELLOW, 'paint', sides=4)
        a.tube((0, 1.36, 0), (0, 1.44, 0), 0.040, GRAPH, 'metal', sides=4)

    # field case: graphite shell z 0.04..0.24, cream control panel and teal lettering strip 12 mm proud
    zc, zp = 0.24, 0.252
    block(a, -0.25, 0.25, 0.58, 1.02, 0.04, zc, *G, skip='' if near else 'u')
    if near:
        block(a, -0.225, 0.225, 0.695, 1.005, zc, zp, PANEL, 'paint', skip='b')
        block(a, -0.21, 0.21, 0.605, 0.675, zc, zp, TEAL, 'paint', skip='b')
    else:
        qf(a, -0.225, 0.225, 0.695, 1.005, zp, PANEL, 'paint')
        qf(a, -0.21, 0.21, 0.605, 0.675, zp, TEAL, 'paint')
    # carry handle
    if near:
        for x in (-0.14, 0.14):
            block(a, x - 0.015, x + 0.015, 1.02, 1.068, 0.12, 0.16, SILVER, 'metal', skip='tu')
        block(a, -0.165, 0.165, 1.065, 1.092, 0.113, 0.167, AMBER, 'paint')
    else:
        block(a, -0.165, 0.165, 1.02, 1.09, 0.12, 0.16, AMBER, 'paint', skip='u')

    # two meters with cream faces (middle row) and two reel hubs (top row)
    n = 10 if near else 6
    for sx in (-1, 1):
        mx = sx * 0.12
        if near:
            dial(a, mx, 0.845, 0.052, 0.043, zp, 0.266, n, (CREAM, 'paint'), G)
            a.face([(mx - 0.004, 0.815, 0.2665), (mx + 0.004, 0.815, 0.2665), (mx + sx*0.018, 0.878, 0.276)], SCARLET, 'paint')
            for t in (-0.6, 0.0, 0.6):                                                       # scale ticks tiled as tiny raised wedges
                tx, ty = mx + 0.036*sin(t), 0.815 + 0.062*cos(t)
                a.face([(tx - 0.003, ty, 0.2665), (tx + 0.003, ty, 0.2665), (tx, ty - 0.012, 0.272)], DARK, 'paint')
            dial(a, mx, 0.952, 0.048, 0.020, zp, 0.270, n, (AMBER, 'paint'), (DARK, 'paint'))
            for k in range(3):                                                                # three cream lugs on each reel
                t = tau*k/3 + 0.5
                c = (mx + 0.033*cos(t), 0.952 + 0.033*sin(t))
                block(a, c[0] - 0.006, c[0] + 0.006, c[1] - 0.006, c[1] + 0.006, 0.270, 0.282, CREAM, 'paint', skip='b')
        else:
            dial(a, mx, 0.845, 0.052, 0.043, zp, 0.264, n, (CREAM, 'paint'), G, side=False)
            qf(a, mx - 0.042, mx + 0.042, 0.910, 0.994, 0.264, DARK, 'paint')                  # reel as a dark square with an amber heart
            qf(a, mx - 0.018, mx + 0.018, 0.934, 0.970, 0.276, AMBER, 'paint')
    # bottom row: three dark knobs with ivory index lines, two scarlet switches
    for i, x in enumerate((-0.18, -0.105, -0.03)):
        if near:
            a.tube((x, 0.745, zp), (x, 0.745, 0.282), 0.027, DARK, 'paint', sides=8)
            dx = (-0.012, 0.0, 0.012)[i]                                                      # each knob set a little differently
            block(a, x + dx - 0.004, x + dx + 0.004, 0.747, 0.770, 0.282, 0.294, IVORY, 'paint', skip='b')
        else:
            qf(a, x - 0.024, x + 0.024, 0.721, 0.769, 0.266, DARK, 'paint')
    for i, x in enumerate((0.09, 0.165)):
        if near:
            block(a, x - 0.02, x + 0.02, 0.728, 0.762, zp, 0.262, GRAPH_L, 'metal', skip='b')
            a.beam((x, 0.745, 0.258), (x, 0.745 + (0.022 if i == 0 else -0.022), 0.292), 0.014, SCARLET, 'paint')
        else:
            qf(a, x - 0.014, x + 0.014, 0.725, 0.765, 0.266, SCARLET, 'paint')
    if not near:
        # cable as two flat runs up the post
        a.beam((0.16, 1.02, 0.08), (0.03, 1.18, 0.02), 0.014, DARK, 'rubber')
        a.beam((0.03, 1.18, 0.02), (0.03, 1.35, 0.0), 0.014, DARK, 'rubber')
        return
    # steel corner caps, side latches
    for sx in (-1, 1):
        for y0, y1 in ((0.572, 0.615), (0.985, 1.028)):
            block(a, sx*0.215, sx*0.258, y0, y1, 0.205, 0.248, SILVER, 'metal', skip='b')
        block(a, sx*0.25, sx*0.262, 0.80, 0.87, 0.10, 0.16, SILVER, 'metal', skip='l' if sx > 0 else 'r')
    # curled cable: amber plug on the case top, a loose turn round the upper post, clipped under the collar
    a.box((0.16, 1.03, 0.08), (0.03, 0.03, 0.03), AMBER, 'paint')
    run = [(0.16, 1.035, 0.08), (0.12, 1.10, -0.02), (0.05, 1.14, -0.05), (-0.04, 1.18, -0.03), (-0.05, 1.24, 0.03), (0.02, 1.29, 0.05),
           (0.03, 1.345, 0.012)]
    for p, q in zip(run, run[1:]):
        a.beam(p, q, 0.012, DARK, 'rubber')
    a.box((-0.035, 1.24, 0.022), (0.04, 0.02, 0.04), GRAPH, 'metal')                          # clip on the post
    a.box((0.022, 1.35, 0.008), (0.03, 0.02, 0.03), GRAPH, 'metal')                           # clip under the collar


# ----------------------------------------------------------------------------
# capsule · stem, dark yoke, silver shock mount, long wind muff listening along -Z
# ----------------------------------------------------------------------------
def capsule(a, lod):
    near = lod == 0
    my = 1.69                                                                                  # microphone axis height
    a.tube((0, 1.39, 0), (0, 1.52, 0), 0.016, DARK, 'metal', sides=6 if near else 4)          # stem, 5 cm inside the collar
    # yoke: cross bar and two arms
    block(a, -0.097, 0.097, 1.51, 1.535, -0.012, 0.012, DARK, 'metal', skip='' if near else 'u')
    for sx in (-1, 1):
        block(a, sx*0.083, sx*0.097, 1.535, 1.715, -0.012, 0.012, DARK, 'metal', skip='u' if near else 'tu')
    # shock mount: silver hoop on trunnions, four cream elastics in to the microphone body
    n = 8 if near else 6
    hoop = [(0.064*cos(tau*k/n), my + 0.064*sin(tau*k/n)) for k in range(n)]
    for k in range(n):
        (xa, ya), (xb, yb) = hoop[k], hoop[(k + 1) % n]
        a.face([(xa, ya, -0.02), (xb, yb, -0.02), (xb, yb, 0.02), (xa, ya, 0.02)], SILVER, 'metal')
    for sx in (-1, 1):
        block(a, sx*0.060, sx*0.085, my - 0.008, my + 0.008, -0.008, 0.008, SILVER, 'metal', skip='lr')
    if near:
        for k in range(4):
            t = tau*(k + 0.5)/4
            c, s = cos(t), sin(t)
            a.face([(0.020*c, my + 0.020*s, -0.004), (0.064*c, my + 0.064*s, -0.004), (0.064*c, my + 0.064*s, 0.004),
                    (0.020*c, my + 0.020*s, 0.004)], CREAM, 'rubber')
    # microphone body, scarlet tally cap on the operator's end
    m = 8 if near else 6
    a.tube((0, my, 0.10), (0, my, -0.10), 0.022, GRAPH, 'metal', sides=m)
    if near:
        a.tube((0, my, 0.10), (0, my, 0.112), 0.014, SCARLET, 'paint', sides=6)
    # wind muff: long faceted cylinder in three slate tones, tapered to the listening end at z=-0.44
    st = [(-0.06, 0.030), (-0.10, 0.058), (-0.36, 0.058), (-0.42, 0.044)] if near else [(-0.06, 0.030), (-0.10, 0.058), (-0.42, 0.048)]
    rings = [[(r*cos(tau*(k + 0.5)/m), my + r*sin(tau*(k + 0.5)/m), z) for k in range(m)] for z, r in st]
    for l in range(len(st) - 1):
        ref = (0, my, (st[l][0] + st[l + 1][0]) / 2)
        for k in range(m):
            j = (k + 1) % m
            out(a, [rings[l][k], rings[l][j], rings[l + 1][j], rings[l + 1][k]], ref, MUFF[(k + l) % 3])
    for k in range(m):
        out(a, [rings[-1][k], rings[-1][(k + 1) % m], (0, my, -0.44)], (0, my, -0.3), MUFF[2] if k % 2 else TEAL)
        if near:
            out(a, [rings[0][k], rings[0][(k + 1) % m], (0, my, -0.05)], (0, my, -0.2), MUFF[1])
    # pan handle back towards the operator with an amber grip
    a.beam((0, 1.535, 0.0), (0, 1.50, 0.16), 0.016, DARK, 'metal')
    if near:
        a.beam((0, 1.502, 0.15), (0, 1.485, 0.23), 0.026, AMBER, 'rubber')


def fieldkit(a, lod):
    body(a, lod)
    a.part('capsule', PIVOT)
    capsule(a, lod)
    a.part('body', (0, 0, 0))


def create(a):
    for lod in (0, 1):
        a.asset('fieldkit', lod)
        fieldkit(a, lod)
