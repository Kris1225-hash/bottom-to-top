"""Bottom to Top · group 11 · street props: pillar, bench, bin, shelter, barrow.

Game axes: +X right, +Y up, +Z front. Pivot at the pavement centre, y=0; feet run
to y=-0.12. One static 'body' each, two LODs. The renderer draws both sides of
every polygon, so glass, cloth and scallops are single skins and nothing is
layered closer than 12 mm.
"""
from math import cos, sin, tau

IRON, INK, STEEL, CREAM, IVORY = 0x15191E, 0x13222E, 0xAEBBC0, 0xF4EFE2, 0xEFE4C4
SCARLET, SCARLET_D, SCARLET_L = 0xD8281C, 0xC42418, 0xEA4A36
BRASS, GOLD, GLASS, WARM = 0xC9A24A, 0xD9B24C, 0x9CC3CF, 0xFFE2A0
HONEY, HONEY2, CASTGREEN = 0xC9964F, 0xBA8845, 0x18261F
ZINC, UNDER, SLATE, CHALK = 0x4D5F66, 0xDAD6C8, 0x1F2A2A, 0xF2F0E6
CRATE, CRATE2, BOARDS, RUBBER = 0xC8A56A, 0xB8935A, 0x8A6A48, 0x1A1C1F
RED, AMBER, GREEN, BLUE = 0xD8422A, 0xF4A12C, 0x3FA66B, 0x2F6FB5


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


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


def place(axis, t, u, v):
    return (t, u, v) if axis == 'x' else (u, t, v) if axis == 'y' else (u, v, t)


def prism(a, axis, t0, t1, sec, col, mat='matte', skip=(), ends='01', tones=None):
    """Convex section extruded along an axis. sec is (y, z) for 'x', (x, z) for 'y', (x, y) for 'z'.
    Side i joins sec[i] to sec[i+1]; tones can recolour single sides as {i: (colour, material)}."""
    n = len(sec)
    c = place(axis, (t0 + t1) / 2, sum(p[0] for p in sec) / n, sum(p[1] for p in sec) / n)
    for i in range(n):
        if i in skip:
            continue
        j = (i + 1) % n
        k = (tones or {}).get(i, (col, mat))
        out(a, [place(axis, t0, *sec[i]), place(axis, t1, *sec[i]), place(axis, t1, *sec[j]), place(axis, t0, *sec[j])], c, *k)
    for e, t in (('0', t0), ('1', t1)):
        if e in ends:
            pts = [place(axis, t, *p) for p in sec]
            if n <= 4:
                out(a, pts, c, col, mat)
            else:
                for k in range(1, n - 1):
                    out(a, [pts[0], pts[k], pts[k + 1]], c, col, mat)


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def circ(r, n):
    return [(r*cos(tau*(k + 0.5)/n), r*sin(tau*(k + 0.5)/n)) for k in range(n)]


def turn(a, prof, n, cols, top=None):
    """Turned form about the Y axis: prof is (y, radius) from the bottom up, cols one (colour, material) per band."""
    levels = [(y, circ(r, n)) for y, r in prof]
    verts, groups = [], {}
    for y, plan in levels:
        verts += [(x, y, z) for x, z in plan]
    for l in range(len(levels) - 1):
        if cols[l]:
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(cols[l], []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    if top:
        c, l = len(verts), len(levels) - 1
        verts.append((0.0, levels[l][0], 0.0))
        for i in range(n):
            groups.setdefault(top, []).append((c, l*n + (i + 1) % n, l*n + i))
    send(a, verts, groups)


def holed(a, s, z, hw, y0, y1, ox, oy0, oy1, depth, col, dark):
    """Flat panel facing s*Z with a rectangular mouth: border, four reveals and a dark back, all joined."""
    zf, zb = s*z, s*(z - depth)
    o, m = (0.0, (y0 + y1) / 2, 0.0), (0.0, (oy0 + oy1) / 2, zf)
    for x0, x1, ya, yb in ((-hw, -ox, y0, y1), (ox, hw, y0, y1), (-ox, ox, y0, oy0), (-ox, ox, oy1, y1)):
        out(a, [(x0, ya, zf), (x1, ya, zf), (x1, yb, zf), (x0, yb, zf)], o, *col)
    for x in (-ox, ox):
        out(a, [(x, oy0, zf), (x, oy0, zb), (x, oy1, zb), (x, oy1, zf)], m, *dark, flip=True)
    for y in (oy0, oy1):
        out(a, [(-ox, y, zf), (ox, y, zf), (ox, y, zb), (-ox, y, zb)], m, *dark, flip=True)
    out(a, [(-ox, oy0, zb), (ox, oy0, zb), (ox, oy1, zb), (-ox, oy1, zb)], o, *dark)


# ----------------------------------------------------------------------------
# pillar · scarlet letter box · 0.54 diameter x 1.45 · slot looks to +Z
# ----------------------------------------------------------------------------
def pillar(a, lod):
    K, R = (IRON, 'paint'), (SCARLET, 'paint')
    if lod == 1:
        turn(a, [(-0.12, 0.27), (0.16, 0.27), (0.18, 0.245), (1.19, 0.245), (1.21, 0.27), (1.27, 0.27), (1.45, 0.012)],
             8, [K, K, R, R, R, R])
        qf(a, -0.085, 0.085, 1.04, 1.085, 0.240, IRON)
        qf(a, -0.06, 0.06, 0.78, 0.90, 0.240, IVORY, 'paint')
        return
    # foot, drum, crown lip and peaked rain hood (16 sides, one flat squarely to the front)
    turn(a, [(-0.12, 0.27), (0.14, 0.27), (0.17, 0.245), (1.17, 0.245), (1.19, 0.27), (1.26, 0.27), (1.36, 0.19), (1.45, 0.015)],
         16, [K, K, R, R, R, (SCARLET_D, 'paint'), R], top=R)
    # aperture surround standing out of the drum, with the posting slot let into it and a little drip lip
    block(a, -0.135, 0.135, 0.99, 1.13, 0.19, 0.268, *R, skip='fb')
    holed(a, 1, 0.268, 0.135, 0.99, 1.13, 0.105, 1.04, 1.085, 0.022, R, (0x0A0D10, 'matte'))
    out(a, [(-0.135, 1.13, 0.268), (0.135, 1.13, 0.268), (0.135, 1.112, 0.298), (-0.135, 1.112, 0.298)], (0, 1.0, 0.2), *R)
    block(a, -0.105, 0.105, 1.000, 1.028, 0.268, 0.280, IRON, 'paint', skip='b')               # keeper flap
    # door, ivory collection plate, embossed envelope, brass key with its fob
    block(a, -0.12, 0.12, 0.36, 0.93, 0.19, 0.254, SCARLET_D, 'paint', skip='b')
    block(a, -0.075, 0.075, 0.78, 0.90, 0.254, 0.266, IVORY, 'paint', skip='b')
    ex, y0, y1, ym, z = 0.07, 0.50, 0.60, 0.545, 0.266
    block(a, -ex, ex, y0, y1, 0.254, z, SCARLET, 'paint', skip='fb')
    a.face([(-ex, y1, z), (0, ym, z), (ex, y1, z)], SCARLET_L, 'paint')
    a.face([(-ex, y0, z), (ex, y0, z), (0, ym, z)], SCARLET, 'paint')
    a.face([(-ex, y0, z), (0, ym, z), (-ex, y1, z)], 0xCE2E20, 'paint')
    a.face([(ex, y0, z), (ex, y1, z), (0, ym, z)], 0xCE2E20, 'paint')
    a.tube((0.095, 0.68, 0.254), (0.095, 0.68, 0.276), 0.011, BRASS, 'metal', sides=5)
    a.box((0.095, 0.648, 0.272), (0.018, 0.05, 0.006), BRASS, 'metal')


# ----------------------------------------------------------------------------
# bench · 1.91 x 0.67 · seat 0.47, raked back to 0.92 · honey slats on cast ends
# ----------------------------------------------------------------------------
def rake(s, t):
    """Point on the raked back in (y, z): s up the rake from 0.50, t out of its face (negative is behind)."""
    return (0.50 + 0.973*s + 0.232*t, -0.13 - 0.232*s + 0.973*t)


def bench(a, lod):
    C = (CASTGREEN, 'paint')
    fleg = [(-0.12, 0.20), (-0.12, 0.335), (0.43, 0.30), (0.43, 0.235)]
    if lod == 1:
        block(a, -0.90, 0.90, 0.43, 0.47, -0.139, 0.30, HONEY, skip='u')
        prism(a, 'x', -0.90, 0.90, [rake(0.03, 0), rake(0.432, 0), rake(0.432, -0.035), rake(0.03, -0.035)], HONEY2)
        for sx in (-1, 1):
            x0, x1 = sorted((sx*0.90, sx*0.955))
            prism(a, 'x', x0, x1, fleg, *C, skip=(0,))
            prism(a, 'x', x0, x1, [(-0.12, -0.335), (-0.12, -0.235), rake(0.432, -0.035), rake(0.432, -0.11)], *C, skip=(0,))
            block(a, x0, x1, 0.655, 0.685, -0.27, 0.33, *C, skip='u')
        p = [rake(0.33, 0.014), rake(0.40, 0.014)]
        a.face([(-0.09, p[0][0], p[0][1]), (0.09, p[0][0], p[0][1]), (0.09, p[1][0], p[1][1]), (-0.09, p[1][0], p[1][1])], BRASS, 'metal')
        return
    # four seat slats and three raked back slats, gaps between
    for i, z1 in enumerate((0.30, 0.187, 0.074, -0.039)):
        block(a, -0.90, 0.90, 0.43, 0.47, z1 - 0.10, z1, HONEY if i % 2 == 0 else HONEY2, skip='u')
    for i, (s0, s1) in enumerate(((0.03, 0.15), (0.165, 0.285), (0.30, 0.432))):
        prism(a, 'x', -0.90, 0.90, [rake(s0, 0), rake(s1, 0), rake(s1, -0.035), rake(s0, -0.035)], HONEY2 if i % 2 == 0 else HONEY)
    prism(a, 'x', -0.09, 0.09, [rake(0.33, 0), rake(0.40, 0), rake(0.40, 0.012), rake(0.33, 0.012)], BRASS, 'metal', skip=(0,))
    # cast ends: flared legs, back stay behind the slats, seat rail, arm on a post with a curled front
    for sx in (-1, 1):
        x0, x1 = sorted((sx*0.90, sx*0.955))
        i0, i1 = sorted((sx*0.905, sx*0.95))
        prism(a, 'x', x0, x1, fleg, *C, skip=(0,))
        prism(a, 'x', x0, x1, [(-0.12, -0.335), (-0.12, -0.235), (0.45, -0.11), (0.45, -0.19)], *C, skip=(0,))
        prism(a, 'x', i0, i1, [rake(-0.07, -0.035), rake(0.432, -0.035), rake(0.432, -0.11), rake(-0.07, -0.11)], *C)
        block(a, i0, i1, 0.38, 0.43, -0.19, 0.30, *C)
        block(a, x0, x1, 0.655, 0.685, -0.27, 0.295, *C)
        prism(a, 'x', i0, i1, [(0.43, 0.235), (0.43, 0.30), (0.66, 0.315), (0.66, 0.265)], *C, skip=(0,))
        a.tube((x0, 0.665, 0.295), (x1, 0.665, 0.295), 0.04, CASTGREEN, 'paint', sides=6)
    # middle support and a stretcher under the seat
    prism(a, 'x', -0.03, 0.03, [(-0.12, 0.17), (-0.12, 0.25), (0.43, 0.23), (0.43, 0.19)], *C, skip=(0,))
    prism(a, 'x', -0.03, 0.03, [(-0.12, -0.30), (-0.12, -0.22), (0.43, -0.10), (0.43, -0.16)], *C, skip=(0,))
    block(a, -0.03, 0.03, 0.39, 0.43, -0.16, 0.25, *C, skip='t')
    block(a, -0.90, 0.90, 0.20, 0.235, 0.215, 0.245, *C, skip='lr')


# ----------------------------------------------------------------------------
# bin · tapering octagonal litter bin · 0.56 across the flats x 1.06 · mouths to +Z and -Z
# ----------------------------------------------------------------------------
def bin_(a, lod):
    D, G, K = ('door', 'paint'), (GOLD, 'paint'), (IRON, 'paint')
    if lod == 1:
        turn(a, [(-0.12, 0.225), (0.72, 0.295), (0.755, 0.295), (0.92, 0.288), (1.06, 0.004)], 8, [D, G, D, D])
        qf(a, -0.075, 0.075, 0.795, 0.885, 0.284, 0x0A0D10)
        qb(a, -0.075, 0.075, 0.795, 0.885, -0.284, 0x0A0D10)
        return
    turn(a, [(-0.12, 0.225), (0.05, 0.225), (0.06, 0.235), (0.72, 0.295), (0.725, 0.303), (0.755, 0.303), (0.76, 0.285)],
         8, [K, D, D, G, G, G])
    # mouth band: six plain flats, the front and back ones cut for the mouths
    r, y0, y1 = 0.285, 0.76, 0.92
    ring = circ(r, 8)
    for k in range(8):
        if k in (1, 5):
            continue
        (xa, za), (xb, zb) = ring[k], ring[(k + 1) % 8]
        out(a, [(xa, y0, za), (xb, y0, zb), (xb, y1, zb), (xa, y1, za)], (0, 0.84, 0), *D)
    for s in (1, -1):
        holed(a, s, r*cos(tau/16), r*sin(tau/16), y0, y1, 0.075, 0.795, 0.885, 0.05, D, (0x0A0D10, 'matte'))
    turn(a, [(0.92, 0.285), (0.925, 0.303), (0.955, 0.303), (1.02, 0.17), (1.06, 0.02)], 8, [G, G, D, D], top=D)


# ----------------------------------------------------------------------------
# shelter · cantilever bus shelter · 3.65 x 1.46 x 2.68 · open to +Z
# Header panel for lettering: front face at z=0.70, centred on (0, 2.39); printable 3.30 wide x 0.18 high.
# ----------------------------------------------------------------------------
SHELTER_HEADER = (0.0, 2.39, 0.70)


def shelter(a, lod):
    A, W = ('accent', 'paint'), (GLASS, 'window')
    X = 1.825
    # folded roof: rear leaf rises to the fold, front leaf falls to the kerb; cream edges all round
    T, U, E = (ZINC, 'roof'), (UNDER, 'matte'), ('trim', 'paint')
    prism(a, 'x', -X, X, [(2.44, -0.73), (2.68, -0.15), (2.61, -0.15), (2.37, -0.73)], *E, skip=(1,), tones={0: T, 2: U})
    prism(a, 'x', -X, X, [(2.68, -0.15), (2.57, 0.73), (2.50, 0.73), (2.61, -0.15)], *E, skip=(3,), tones={0: T, 2: U})
    # three back posts with arms reaching forward under the roof
    for cx in (-1.75, 0.0, 1.75):
        block(a, cx - 0.045, cx + 0.045, -0.12, 2.42, -0.70, -0.61, *A, skip='tu')
        prism(a, 'x', cx - 0.035, cx + 0.035, [(2.10, -0.63), (2.38, -0.63), (2.545, 0.55), (2.505, 0.55)], *A,
              skip=(0,) if lod == 0 else (0, 2))
        if lod == 0:
            block(a, cx - 0.10, cx + 0.10, 0, 0.025, -0.73, -0.56, IRON, skip='u')
    # header panel hung from the front edge
    block(a, -1.70, 1.70, 2.28, 2.53, 0.66, 0.70, INK, 'paint', skip='t')
    # back bays: two rails low down, clear opening, strip of windows under the roof
    for x0, x1 in ((-1.705, -0.045), (0.045, 1.705)):
        if lod == 1:
            for y in (0.305, 0.955):
                qf(a, x0, x1, y - 0.025, y + 0.025, -0.655, STEEL, 'metal')
            qf(a, x0, x1, 1.81, 2.29, -0.655, *W)
            for y in (1.76, 2.29):
                qf(a, x0, x1, y, y + 0.05, -0.64, *A)
            continue
        for y in (0.28, 0.93):
            block(a, x0, x1, y, y + 0.05, -0.675, -0.635, STEEL, 'metal', skip='lr')
        for y in (1.76, 2.29):
            block(a, x0, x1, y, y + 0.05, -0.68, -0.63, *A, skip='lr')
        qf(a, x0, x1, 1.81, 2.29, -0.655, *W)
        for i in (1, 2, 3):
            mx = x0 + (x1 - x0) * i / 4
            block(a, mx - 0.015, mx + 0.015, 1.81, 2.29, -0.672, -0.638, *A, skip='tu')
    # glazed side panels with a front upright into the roof
    for s in (-1, 1):
        (qr if s > 0 else ql)(a, s*1.79, 0.30, 2.30, -0.61, 0.10, *W)
        block(a, s*1.765, s*1.815, -0.12, 2.60, 0.10, 0.15, *A, skip='tu')
        if lod == 0:
            for y in (0.25, 2.30):
                block(a, s*1.77, s*1.81, y, y + 0.05, -0.61, 0.10, *A, skip='fb')
    # timetable case inside the left panel: its face is tiled with route stripes
    rows = ((1.05, 1.13, 'accent'), (1.13, 1.25, CREAM), (1.25, 1.29, GREEN), (1.29, 1.37, CREAM), (1.37, 1.41, AMBER),
            (1.41, 1.49, CREAM), (1.49, 1.53, BLUE), (1.53, 1.61, CREAM), (1.61, 1.69, RED), (1.69, 1.75, 'accent'))
    block(a, -1.79, -1.735, 1.05, 1.75, -0.45, -0.15, *A, skip='lr')
    if lod == 1:
        qr(a, -1.735, 1.05, 1.75, -0.45, -0.15, CREAM, 'paint')
    else:
        for y0, y1, c in rows:
            qr(a, -1.735, y0, y1, -0.45, -0.15, c, 'paint')
    # half bench on the left bay
    if lod == 1:
        block(a, -1.60, -0.15, 0.43, 0.47, -0.605, -0.325, HONEY, skip='u')
        return
    block(a, -1.60, -0.15, 0.43, 0.47, -0.605, -0.475, HONEY, skip='u')
    block(a, -1.60, -0.15, 0.43, 0.47, -0.460, -0.325, HONEY2, skip='u')
    for cx in (-1.50, -0.25):
        block(a, cx - 0.03, cx + 0.03, -0.12, 0.43, -0.56, -0.38, *A, skip='tu')
    # lamp strip tucked into the fold
    block(a, -0.60, 0.60, 2.585, 2.62, -0.19, -0.11, WARM, 'lamp', skip='t')


# ----------------------------------------------------------------------------
# barrow · greengrocer's stall · 2.2 x 1.36 · display tilted to +Z under a striped awning
# ----------------------------------------------------------------------------
def tilt(x, s, h):
    """Display rack frame: s up the slope from its front edge, h off its surface."""
    return (x, 0.84 + 0.299*s + 0.954*h, 0.48 - 0.954*s + 0.299*h)


def cloth_y(z):
    return 2.30 - (z + 0.66) * 0.26 / 1.275


def dome(a, x, s, h0, r, h, col, n=6, tiers=1):
    c = tilt(x, s, h0 - r)
    ring = [tilt(x + r*cos(tau*k/n), s + r*sin(tau*k/n), h0) for k in range(n)]
    if tiers == 2:
        mid = [tilt(x + 0.72*r*cos(tau*(k + 0.5)/n), s + 0.72*r*sin(tau*(k + 0.5)/n), h0 + 0.6*h) for k in range(n)]
        for k in range(n):
            j = (k + 1) % n
            out(a, [ring[k], ring[j], mid[k]], c, col)
            out(a, [mid[k], ring[j], mid[j]], c, col)
        ring = mid
    top = tilt(x, s, h0 + h)
    for k in range(n):
        out(a, [ring[k], ring[(k + 1) % n], top], c, col)


def crate(a, cx, s0, s1, col):
    x0, x1, hh, t = cx - 0.31, cx + 0.31, 0.13, 0.02
    c = tilt(cx, (s0 + s1) / 2, 0.05)
    o = [(x0, s0), (x1, s0), (x1, s1), (x0, s1)]
    i = [(x0 + t, s0 + t), (x1 - t, s0 + t), (x1 - t, s1 - t), (x0 + t, s1 - t)]
    for k in range(4):
        j = (k + 1) % 4
        out(a, [tilt(*o[k], 0), tilt(*o[j], 0), tilt(*o[j], hh), tilt(*o[k], hh)], c, col)
        out(a, [tilt(*o[k], hh), tilt(*o[j], hh), tilt(*i[j], hh), tilt(*i[k], hh)], c, col)
    out(a, [tilt(*p, 0.09) for p in i], c, 0x5E4A34)


PRODUCE = (  # crate centre x, row, kind, two tones
    (-0.64, 0, 'fruit', (0xF28C1E, 0xF7A531), 0.055),      # oranges
    (0.00, 0, 'fruit', (0xD4302A, 0xE2543A), 0.050),       # red apples
    (0.64, 0, 'fruit', (0xC9C93E, 0xD8D25A), 0.105),       # pears
    (-0.64, 1, 'cabbage', (0x8FC25A, 0xA9D46E), 0.12),     # cabbages
    (0.00, 1, 'fruit', (0x9ACB3C, 0xB5D94E), 0.050),       # green apples
    (0.64, 1, 'cabbage', (0x7A3F7A, 0x8E4E8E), 0.12),      # red cabbages
)
ROWS = ((0.02, 0.41), (0.45, 0.84))


def board(a, x, lod):
    if lod == 1:
        qf(a, x - 0.12, x + 0.12, 1.30, 1.47, -0.39, SLATE)
        return
    block(a, x - 0.012, x + 0.012, 0.80, 1.32, -0.43, -0.41, BOARDS, skip='tu')
    block(a, x - 0.12, x + 0.12, 1.30, 1.47, -0.41, -0.39, SLATE, skip='f')
    for y0, y1, marks in ((1.30, 1.335, None), (1.335, 1.36, (-0.08, 0.02)), (1.36, 1.395, None), (1.395, 1.435, (-0.07, 0.07)),
                          (1.435, 1.47, None)):
        if marks is None:
            qf(a, x - 0.12, x + 0.12, y0, y1, -0.39, SLATE)
        else:
            qf(a, x - 0.12, x + marks[0], y0, y1, -0.39, SLATE)
            qf(a, x + marks[0], x + marks[1], y0, y1, -0.39, CHALK, 'paint')
            qf(a, x + marks[1], x + 0.12, y0, y1, -0.39, SLATE)


def barrow(a, lod):
    # bed, legs at the handle end, two wheels on an axle at the other
    block(a, -0.98, 0.98, 0.72, 0.80, -0.45, 0.50, BOARDS, skip='' if lod == 0 else 'u')
    for z in (-0.40, 0.40):
        block(a, -0.88, -0.82, -0.12, 0.72, z - 0.03, z + 0.03, BOARDS, skip='tu' if lod == 0 else 'tub')
    ws = 10 if lod == 0 else 6
    for s in (-1, 1):
        a.tube((0.70, 0.22, s*0.52), (0.70, 0.22, s*0.60), 0.22, RUBBER, 'rubber', sides=ws)
        if lod == 0:
            a.tube((0.70, 0.22, s*0.60), (0.70, 0.22, s*0.615), 0.08, 0xB7C8CD, 'metal', sides=6)
            block(a, 0.67, 0.73, 0.22, 0.72, s*0.40, s*0.44, IRON, skip='tu')
            a.beam((-0.98, 0.76, s*0.35), (-1.10, 0.76, s*0.35), 0.04, BOARDS, 'matte')
    if lod == 0:
        a.beam((0.70, 0.22, -0.52), (0.70, 0.22, 0.52), 0.04, IRON, 'metal')
    # tilted rack and six shallow crates of produce
    prism(a, 'x', -0.96, 0.96, [(0.84, 0.48), (1.10, -0.35), (0.80, -0.35), (0.80, 0.48)], BOARDS, skip=(2,))
    for cx, row, kind, tones, hh in PRODUCE:
        s0, s1 = ROWS[row]
        sm = (s0 + s1) / 2
        if lod == 1:
            out(a, [tilt(cx - 0.31, s0, 0.015), tilt(cx + 0.31, s0, 0.015), tilt(cx + 0.31, s1, 0.015), tilt(cx - 0.31, s1, 0.015)],
                tilt(cx, sm, -1), tones[0])
            if kind == 'cabbage':
                for dx in (-0.15, 0.15):
                    dome(a, cx + dx, sm, 0.015, 0.12, hh, tones[1], n=4)
            continue
        crate(a, cx, s0, s1, CRATE if (row + int(cx > -0.1) + int(cx > 0.1)) % 2 == 0 else CRATE2)
        if kind == 'cabbage':
            for i, dx in enumerate((-0.195, 0.0, 0.195)):
                dome(a, cx + dx, sm + (0.02 if i == 1 else -0.01), 0.09, 0.098, hh, tones[i % 2], tiers=2)
        else:
            for i, dx in enumerate((-0.21, -0.07, 0.07, 0.21)):
                for j, ds in enumerate((-0.085, 0.085)):
                    dome(a, cx + dx, sm + ds, 0.09, 0.062 if hh < 0.1 else 0.05, hh, tones[(i + j) % 2])
    for x in (-0.50, 0.55):
        board(a, x, lod)
    # awning: two slim posts, side rails with braces, striped cloth and a scalloped valance
    zr, zf = -0.66, 0.615
    for s in (-1, 1):
        block(a, s*1.00, s*1.045, -0.12, cloth_y(-0.50) - 0.01, -0.52, -0.48, 'accent', 'paint', skip='tu')
        if lod == 0:
            x0, x1 = sorted((s*1.00, s*1.04))
            prism(a, 'x', x0, x1, [(cloth_y(zr) - 0.015, zr), (cloth_y(0.60) - 0.015, 0.60), (cloth_y(0.60) - 0.055, 0.60),
                                   (cloth_y(zr) - 0.055, zr)], 'accent', 'paint')
            a.beam((s*1.02, 1.70, -0.50), (s*1.02, cloth_y(0.05) - 0.035, 0.05), 0.03, 'accent', 'paint')
    if lod == 0:
        block(a, -1.0, 1.0, cloth_y(0.58) - 0.055, cloth_y(0.58) - 0.015, 0.56, 0.60, 'accent', 'paint', skip='lr')
        block(a, -1.0, 1.0, cloth_y(-0.50) - 0.055, cloth_y(-0.50) - 0.015, -0.52, -0.48, 'accent', 'paint', skip='lr')
    n = 8 if lod == 0 else 4
    w = 2.2 / n
    yr, yf = cloth_y(zr), cloth_y(zf)
    for i in range(n):
        x0, x1 = -1.1 + w*i, -1.1 + w*(i + 1)
        c = ('accent', 'paint') if i % 2 == 0 else (CREAM, 'paint')
        a.face([(x0, yr, zr), (x0, yf, zf), (x1, yf, zf), (x1, yr, zr)], *c)
        qf(a, x0, x1, yf - 0.11, yf, zf, *c)
        if lod == 0:
            a.face([(x0, yf - 0.11, zf), ((x0 + x1) / 2, yf - 0.17, zf), (x1, yf - 0.11, zf)], *c)


MODELS = [('pillar', pillar), ('bench', bench), ('bin', bin_), ('shelter', shelter), ('barrow', barrow)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
