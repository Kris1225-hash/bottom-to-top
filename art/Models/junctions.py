"""Bottom to Top · group 13 · junctions: turnboard, yieldpost, refuge, belisha, waypost.

Game axes: +X right, +Y up, +Z front. Origin on the ground at the footprint
centre, stems sunk to y=-0.28. One static 'body' each, two LODs. Both sides of
every polygon are drawn, so sign faces are tiled in one plane (white beside
black, never over it) and anything raised stands at least 12 mm proud on its
own side walls. All arrows and chevrons point to local +X.
"""
from math import cos, sin, tau

BLACK, WHITE, BLUE, RED, IVORY = 0x0C0E10, 0xF4F4EE, 0x1E5FB4, 0xD8281C, 0xEFE4C4
ZINC, ZINC_D, YELLOW, PALE, AMBER = 0x9AA5A8, 0x7F8A8E, 0xF4C21C, 0xFFF3B0, 0xFFA61C
OFFWHITE, PALEREF = 0xE9E7DC, 0xF2F2E8
K, W, B = (BLACK, 'sign'), (WHITE, 'mark'), (BLUE, 'sign')
Z = (ZINC, 'metal')


# ----------------------------------------------------------------------------
# helpers (as streets.py)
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


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def lathe(a, levels, cols, top=None, top_y=None, bottom=None, bottom_y=None):
    """Stack of plan outlines (y, [(x, z)...]) from the bottom up, each with its +X side heading to +Z first.
    top / bottom close the ends with a fan to the plan centre (lifted to top_y / dropped to bottom_y if given)."""
    n = len(levels[0][1])
    verts, groups = [], {}
    for y, plan in levels:
        verts += [(x, y, z) for x, z in plan]
    for l in range(len(levels) - 1):
        if cols[l]:
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(cols[l], []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    for key, l, up, yy in ((top, len(levels) - 1, True, top_y), (bottom, 0, False, bottom_y)):
        if key:
            y, plan = levels[l]
            c = len(verts)
            verts.append((sum(p[0] for p in plan) / n, y if yy is None else yy, sum(p[1] for p in plan) / n))
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(key, []).append((c, l*n + j, l*n + i) if up else (c, l*n + i, l*n + j))
    send(a, verts, groups)


def sq8(hx, hz, c):
    return [(hx, -hz + c), (hx, hz - c), (hx - c, hz), (-hx + c, hz), (-hx, hz - c), (-hx, -hz + c), (-hx + c, -hz), (hx - c, -hz)]


def sq4(hx, hz):
    return [(hx, -hz), (hx, hz), (-hx, hz), (-hx, -hz)]


def circ(r, n):
    return [(r*cos(tau*(k + 0.5)/n), r*sin(tau*(k + 0.5)/n)) for k in range(n)]


def turn(a, prof, n, cols, **caps):
    lathe(a, [(y, circ(r, n)) for y, r in prof], cols, **caps)


def frame(a, o, i, z, c, m):
    """Flat picture-frame facing +Z between rectangle o and rectangle i, each (x0, x1, y0, y1)."""
    qf(a, o[0], i[0], o[2], o[3], z, c, m)
    qf(a, i[1], o[1], o[2], o[3], z, c, m)
    qf(a, i[0], i[1], o[2], i[2], z, c, m)
    qf(a, i[0], i[1], i[3], o[3], z, c, m)


def disc(a, cx, cy, r, ri, z0, z1, n, face, ring, side, back):
    """Upright disc facing +Z: face inside ri, a flat ring out to r in the same plane, edge wall and back."""
    o = [(cx + r*cos(tau*k/n), cy + r*sin(tau*k/n)) for k in range(n)]
    i = [(cx + ri*cos(tau*k/n), cy + ri*sin(tau*k/n)) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        a.face([(cx, cy, z1), (i[k][0], i[k][1], z1), (i[j][0], i[j][1], z1)], *face)
        if ring:
            a.face([(i[k][0], i[k][1], z1), (o[k][0], o[k][1], z1), (o[j][0], o[j][1], z1), (i[j][0], i[j][1], z1)], *ring)
        if side:
            a.face([(o[k][0], o[k][1], z0), (o[j][0], o[j][1], z0), (o[j][0], o[j][1], z1), (o[k][0], o[k][1], z1)], *side)
        if back:
            a.face([(cx, cy, z0), (o[j][0], o[j][1], z0), (o[k][0], o[k][1], z0)], *back)


def arrow(a, tail, tip, hw, head, hhw, z0, z1, col, flat=False):
    """Raised arrow on a +Z face from tail to tip (x, y): shaft half-width hw, head length head and half-width hhw.
    It stands from z0 to z1 on its own side walls; flat=True draws only the front."""
    dx, dy = tip[0] - tail[0], tip[1] - tail[1]
    l = (dx*dx + dy*dy) ** 0.5
    ux, uy = dx / l, dy / l
    nx, ny = -uy, ux
    bx, by = tip[0] - ux*head, tip[1] - uy*head
    shaft = [(tail[0] - nx*hw, tail[1] - ny*hw), (bx - nx*hw, by - ny*hw), (bx + nx*hw, by + ny*hw), (tail[0] + nx*hw, tail[1] + ny*hw)]
    tri = [(bx - nx*hhw, by - ny*hhw), tip, (bx + nx*hhw, by + ny*hhw)]
    for poly, mid, sides in ((shaft, ((tail[0] + bx) / 2, (tail[1] + by) / 2), (0, 2, 3)), (tri, ((bx + tip[0]) / 2, (by + tip[1]) / 2), (0, 1, 2))):
        c = (mid[0], mid[1], (z0 + z1) / 2 - 1.0)
        out(a, [(x, y, z1) for x, y in poly], c, *col)
        if not flat:
            c = (mid[0], mid[1], (z0 + z1) / 2)
            for k in sides:
                p, q = poly[k], poly[(k + 1) % len(poly)]
                out(a, [(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)], c, *col)


# ----------------------------------------------------------------------------
# turnboard · black chevron board 3.9 x 1.05 centred y=1.29, face z=0.06, four white chevrons to +X;
# blue disc 1.03 diameter centred (0, 2.48), face z=0.05, raised white arrow (face z=0.064) to +X
# ----------------------------------------------------------------------------
def turnboard(a, lod):
    yc, yt, yb, xl, xr, kh, z = 1.29, 1.725, 0.855, -1.83, 1.83, 0.261, 0.06
    cs = [-1.569, -1.089, -0.596, -0.116, 0.377, 0.857, 1.350, 1.830]
    # board face: seven raked stripes (white, black, white ...) meeting on the centre line, black end pieces
    for i in range(7):
        c = W if i % 2 == 0 else K
        a.face([(cs[i], yc, z), (cs[i + 1], yc, z), (cs[i + 1] - kh, yt, z), (cs[i] - kh, yt, z)], *c)
        a.face([(cs[i] - kh, yb, z), (cs[i + 1] - kh, yb, z), (cs[i + 1], yc, z), (cs[i], yc, z)], *c)
    a.face([(xl, yc, z), (cs[0], yc, z), (xl, yt, z)], *K)
    a.face([(xl, yb, z), (cs[0], yc, z), (xl, yc, z)], *K)
    a.face([(xr, yc, z), (xr, yt, z), (xr - kh, yt, z)], *K)
    a.face([(xr, yc, z), (xr - kh, yb, z), (xr, yb, z)], *K)
    inner = (xl, xr, yb, yt)
    if lod == 1:
        frame(a, (-1.95, 1.95, 0.765, 1.815), inner, z, *K)
        qb(a, -1.95, 1.95, 0.765, 1.815, 0.02, ZINC_D)
        for cx in (-1.2, 1.2):
            block(a, cx - 0.045, cx + 0.045, -0.28, 1.85, -0.07, 0.02, *Z, skip='tu')
        block(a, -0.05, 0.05, -0.28, 3.02, -0.08, 0.02, *Z, skip='tu')
        disc(a, 0, 2.48, 0.515, 0.47, 0.02, 0.05, 8, B, W, None, None)
        arrow(a, (-0.30, 2.48), (0.33, 2.48), 0.065, 0.27, 0.20, 0.05, 0.064, W, flat=True)
        return
    mid = (-1.90, 1.90, 0.815, 1.765)
    frame(a, (-1.95, 1.95, 0.765, 1.815), mid, z, *W)                                         # folded reflective edge
    frame(a, mid, inner, z, *K)
    block(a, -1.95, 1.95, 0.765, 1.815, 0.02, z, WHITE, 'mark', skip='fb')
    qb(a, -1.95, 1.95, 0.765, 1.815, 0.02, ZINC_D)
    for sx in (-1, 1):                                                                        # bolt heads on the black margin
        for y in (0.835, 1.745):
            block(a, sx*1.865 - 0.016, sx*1.865 + 0.016, y - 0.016, y + 0.016, z, z + 0.012, *Z, skip='b')
    # two zinc posts with clamp brackets, taller centre pole carrying the disc
    for cx in (-1.2, 1.2):
        block(a, cx - 0.045, cx + 0.045, -0.28, 1.85, -0.07, 0.02, *Z, skip='u')
        for y in (0.98, 1.60):
            block(a, cx - 0.10, cx + 0.10, y - 0.03, y + 0.03, -0.085, 0.02, ZINC_D, 'metal', skip='f')
    block(a, -0.05, 0.05, -0.28, 3.02, -0.08, 0.02, *Z, skip='u')
    block(a, -0.12, 0.12, 2.45, 2.51, -0.095, 0.02, ZINC_D, 'metal', skip='f')
    disc(a, 0, 2.48, 0.515, 0.47, 0.02, 0.05, 14, B, W, W, (ZINC_D, 'matte'))
    arrow(a, (-0.30, 2.48), (0.33, 2.48), 0.065, 0.27, 0.20, 0.05, 0.064, W)


# ----------------------------------------------------------------------------
# yieldpost · inverted triangle, top edge y=2.87 (1.36 wide), point y=1.69, face z=0.05
# Ivory infill: (-0.49, 2.76), (0.49, 2.76), (0, 1.91).
# ----------------------------------------------------------------------------
def yieldpost(a, lod):
    z0, z1 = 0.03, 0.05
    O = [(-0.68, 2.87), (0.68, 2.87), (0.0, 1.69)]
    I = [(-0.49, 2.76), (0.49, 2.76), (0.0, 1.91)]
    R = (RED, 'sign')
    for k in range(3):
        j = (k + 1) % 3
        a.face([(O[j][0], O[j][1], z1), (O[k][0], O[k][1], z1), (I[k][0], I[k][1], z1), (I[j][0], I[j][1], z1)], *R)
        out(a, [(O[k][0], O[k][1], z0), (O[j][0], O[j][1], z0), (O[j][0], O[j][1], z1), (O[k][0], O[k][1], z1)], (0, 2.48, 0.04), *R)
    a.face([(I[2][0], I[2][1], z1), (I[1][0], I[1][1], z1), (I[0][0], I[0][1], z1)], IVORY, 'mark')
    a.face([(O[0][0], O[0][1], z0), (O[1][0], O[1][1], z0), (O[2][0], O[2][1], z0)], ZINC_D, 'matte')
    block(a, -0.045, 0.045, -0.28, 2.80, -0.06, z0, *Z, skip='u' if lod == 0 else 'tu')
    if lod == 1:
        return
    for y in (2.05, 2.70):
        block(a, -0.10, 0.10, y - 0.03, y + 0.03, -0.075, z0, ZINC_D, 'metal', skip='f')
    for x, y in ((-0.585, 2.815), (0.585, 2.815), (0.0, 1.80)):                               # bolts on the red border
        block(a, x - 0.016, x + 0.016, y - 0.016, y + 0.016, z1, z1 + 0.012, *Z, skip='b')


# ----------------------------------------------------------------------------
# refuge · keep-left bollard 0.48 x 1.10 x 0.31 · blue disc centred (0, 0.50), face z=0.16,
# raised white arrow (face z=0.174) pointing down and to +X
# ----------------------------------------------------------------------------
def refuge(a, lod):
    D, Y, P = (BLACK, 'paint'), (YELLOW, 'paint'), (PALE, 'lit')
    if lod == 1:
        lathe(a, [(-0.28, sq4(0.24, 0.155)), (0.16, sq4(0.24, 0.155)), (0.80, sq4(0.228, 0.145)), (1.00, sq4(0.228, 0.145)),
                  (1.10, sq4(0.13, 0.07))], [D, Y, P, Y], top=Y)
        p = [(0.15*cos(tau*k/6), 0.50 + 0.15*sin(tau*k/6), 0.159) for k in range(6)]
        for k in range(1, 5):
            a.face([p[0], p[k], p[k + 1]], *B)
        arrow(a, (-0.075, 0.595), (0.08, 0.44), 0.022, 0.085, 0.06, 0.159, 0.173, W, flat=True)
        return
    lathe(a, [(-0.28, sq8(0.24, 0.155, 0.05)), (0.16, sq8(0.24, 0.155, 0.05)), (0.17, sq8(0.228, 0.145, 0.05)),
              (0.80, sq8(0.228, 0.145, 0.05)), (1.00, sq8(0.228, 0.145, 0.05)), (1.07, sq8(0.19, 0.11, 0.05)),
              (1.10, sq8(0.11, 0.06, 0.03))], [D, D, Y, P, Y, Y], top=Y)
    a.tube((0, 0.50, 0.14), (0, 0.50, 0.16), 0.15, BLUE, 'sign', sides=12)
    arrow(a, (-0.075, 0.595), (0.08, 0.44), 0.022, 0.085, 0.06, 0.16, 0.174, W)


# ----------------------------------------------------------------------------
# belisha · striped pole, black plinth, amber globe centred y=2.94 radius 0.21 (the only 'lamp' faces),
# finial, ivory uplight on the -X side of the pole at y=2.55
# ----------------------------------------------------------------------------
def belisha(a, lod):
    KP, WP, G = (BLACK, 'paint'), (WHITE, 'paint'), (AMBER, 'lamp')
    stripes = 5 if lod == 0 else 4
    h = (2.78 - 0.45) / stripes
    turn(a, [(-0.28, 0.095), (0.45, 0.095)], 6 if lod == 0 else 4, [KP], top=KP if lod == 0 else None)
    turn(a, [(0.45 + h*i, 0.042) for i in range(stripes + 1)], 5 if lod == 0 else 3, [WP if i % 2 == 0 else KP for i in range(stripes)])
    if lod == 1:
        turn(a, [(2.79, 0.15), (2.94, 0.21), (3.09, 0.15)], 4, [G, G], top=G, top_y=3.15, bottom=G, bottom_y=2.73)
        return
    turn(a, [(2.758, 0.105), (2.868, 0.197), (3.012, 0.197), (3.122, 0.105)], 6, [G, G, G], top=G, top_y=3.15, bottom=G, bottom_y=2.73)
    turn(a, [(3.13, 0.035), (3.24, 0.004)], 4, [KP])
    block(a, -0.13, -0.03, 2.52, 2.58, -0.04, 0.04, IVORY, 'lit')


# ----------------------------------------------------------------------------
# waypost · reflector post 0.15 x 0.14, top y=1.01 · red reflector front (z=0.082), pale one behind (z=-0.082)
# ----------------------------------------------------------------------------
def waypost(a, lod):
    O, KP = (OFFWHITE, 'paint'), (BLACK, 'paint')
    full = sq4(0.075, 0.07)
    if lod == 1:
        lathe(a, [(-0.28, full), (1.01, full)], [O], top=O)
        qf(a, -0.075, 0.075, 0.70, 0.86, 0.082, *KP)
        qb(a, -0.075, 0.075, 0.70, 0.86, -0.082, *KP)
        qf(a, -0.04, 0.04, 0.73, 0.83, 0.095, RED, 'mark')
        qb(a, -0.04, 0.04, 0.73, 0.83, -0.095, PALEREF, 'mark')
        return
    lathe(a, [(-0.28, full), (0.70, full), (0.86, full), (0.975, full), (1.01, sq4(0.05, 0.045))], [O, KP, O, O], top=O)
    block(a, -0.04, 0.04, 0.73, 0.83, 0.07, 0.082, RED, 'mark', skip='bu')
    block(a, -0.04, 0.04, 0.73, 0.83, -0.082, -0.07, PALEREF, 'mark', skip='fu')


MODELS = [('turnboard', turnboard), ('yieldpost', yieldpost), ('refuge', refuge), ('belisha', belisha), ('waypost', waypost)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
