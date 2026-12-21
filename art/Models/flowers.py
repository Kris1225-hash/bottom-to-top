"""Bottom to Top · group 29 · St Mary's flower growers: paperwhites (crate of narcissi), glasshouse.

Axes: +X right, +Y up, +Z forward (the glasshouse's road side). One part 'body' at the origin each.

paperwhites  crate x +-0.345, z +-0.213, y 0..0.198; hand slots through both end boards at (+-0.345, 0.142, 0);
             flowers to y 0.46 at most, inside x +-0.350 and z +-0.225; strap lanes left clear at x +-0.252
glasshouse   footprint x +-7.5, z +-5.0; plinth to y -0.2; glass ridge y 5.10 (ridge capping 5.20, vent hinges 5.16)
             glass house x -4.2..7.4, potting shed x -7.45..-4.2 set back to z 3.6 under a corrugated hood
             door centred on +Z at x +-0.55; blank boarded sign patch SIGN on the shed front
"""
from math import cos, sin, tau, sqrt

PINE, SPRUCE, TEAL, IVORY, SAFFRON, LEAF, LEAF2, TISSUE, TISSUE2 = 0xAE7848, 0xD7B476, 0x28685F, 0xF6E9C1, 0xFFB52A, 0x38735E, 0x728952, 0x1F4A3A, 0x2A5E49
NAIL, SCUFF, PAPER, SHADOW = 0x6E6A62, 0xE3CFA6, 0xEFE4C8, 0x1A1410
GLASS = (0x8FC2B0, 0x7FB5A4, 0x9CCBB9, 0x76AC9C, 0xC9DDD0)
TINT, BOARD, BOARD2, FELT, RUSTY, GRAN_L = 0x3F7F78, 0x8A7458, 0x776650, 0x3A4046, 0x8E9A94, 0xB9B5AA
SIGN = (-6.75, 1.72, 3.60)                                                                     # blank boards, 1.00 wide x 0.45 high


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


def rng(seed):
    state = [seed * 7919 + 17]

    def f():
        state[0] = (state[0] * 1103515245 + 12345) & 0x7fffffff
        return state[0] / 0x7fffffff
    return f


def out(a, pts, c, col, mat='matte', flip=False):
    """Face wound so it looks away from the point c (towards it with flip)."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if (dot(n, sub(m, c)) < 0) != flip:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def box(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents; skip any of the faces x (x0), X (x1), y, Y, z, Z."""
    c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    f = {'x': [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], 'X': [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
         'y': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], 'Y': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         'z': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], 'Z': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
    for k, pts in f.items():
        if k not in skip:
            out(a, pts, c, *key)


def bar(a, p0, p1, side, up, w, h, key, cheeks=True):
    """Glazing bar or rail from p0 to p1 lying on a surface: w wide along side, standing h along up. Top and both
    cheeks only, so it never shares a plane with the glass under it. cheeks=False keeps just the top (distance)."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = add(add(p0, sub(p1, p0), 0.5), u, -1.0)
    out(a, t, c, *key)
    if cheeks:
        out(a, [q[0], q[3], t[3], t[0]], add(c, s, 1.0), *key)
        out(a, [q[1], q[2], t[2], t[1]], add(c, s, -1.0), *key)


# ----------------------------------------------------------------------------
# paperwhites
# ----------------------------------------------------------------------------
def floret(a, c, n, r, cup, rnd):
    """One narcissus flower at c facing along n: six separate ivory petals round a small cup."""
    n = unit(n)
    u = unit(cross(n, (0.0, 0.0, 1.0)) if abs(n[2]) < 0.9 else cross(n, (1.0, 0.0, 0.0)))
    v = cross(n, u)
    ph = rnd() * tau
    for k in range(6):
        t = ph + tau*k/6
        d0 = add(add((0, 0, 0), u, cos(t - 0.42)), v, sin(t - 0.42))
        d1 = add(add((0, 0, 0), u, cos(t + 0.42)), v, sin(t + 0.42))
        dt = add(add((0, 0, 0), u, cos(t)), v, sin(t))
        tip = add(add(c, dt, r), n, 0.004)
        a.face([c, add(c, d0, r*0.45), tip], 'trim', 'matte')
        a.face([c, tip, add(c, d1, r*0.45)], 'trim', 'matte')
    top = add(c, n, 0.012)
    for k in range(3):                                                                         # the cup stands out of the centre
        t0, t1 = ph + tau*k/3, ph + tau*(k + 1)/3
        p0 = add(add(top, u, 0.008*cos(t0)), v, 0.008*sin(t0))
        p1 = add(add(top, u, 0.008*cos(t1)), v, 0.008*sin(t1))
        a.face([c, p0, p1], *cup)


def paperwhites(a, lod):
    near = lod == 0
    P, S, T = (PINE, 'matte'), (SPRUCE, 'matte'), ('paint', 'paint')
    X, Zh, Ht = 0.345, 0.213, 0.198
    rnd = rng(29)
    # end boards with a hand slot cut through at (+-0.345, 0.142, 0)
    for s in (-1, 1):
        xo, xi = s*X, s*(X - 0.016)
        if near:
            y0, y1, z0, z1 = 0.127, 0.157, -0.058, 0.058
            for za, zb, ya, yb in ((-Zh, z0, 0.0, Ht), (z1, Zh, 0.0, Ht), (z0, z1, 0.0, y0), (z0, z1, y1, Ht)):
                for x, ref in ((xo, xi), (xi, xo)):                                            # outer and inner faces round the slot
                    out(a, [(x, ya, za), (x, yb, za), (x, yb, zb), (x, ya, zb)], (ref, 0.1, 0.0), *P)
            for q in ([(xo, y0, z0), (xi, y0, z0), (xi, y0, z1), (xo, y0, z1)], [(xo, y1, z0), (xi, y1, z0), (xi, y1, z1), (xo, y1, z1)],
                      [(xo, y0, z0), (xi, y0, z0), (xi, y1, z0), (xo, y1, z0)], [(xo, y0, z1), (xi, y0, z1), (xi, y1, z1), (xo, y1, z1)]):
                out(a, q, ((xo + xi)/2, 0.142, 0.0), SHADOW, 'matte', flip=True)               # slot walls, looking into the slot
            box(a, min(xo, xi), max(xo, xi), 0.0, Ht, -Zh, Zh, P, skip='xX')                    # the board's four edges
        else:
            box(a, min(xo, xi), max(xo, xi), 0.0, Ht, -Zh, Zh, P)
            out(a, [(xo + s*0.001, 0.127, -0.058), (xo + s*0.001, 0.157, -0.058), (xo + s*0.001, 0.157, 0.058), (xo + s*0.001, 0.127, 0.058)],
                (0, 0.14, 0), SHADOW, 'matte')
    # long sides: three battens with gaps between, the top one painted; four slats under the floor
    for s in (-1, 1):
        z0, z1 = sorted((s*(Zh - 0.010), s*Zh))
        for i, (ya, yb) in enumerate(((0.0, 0.056), (0.071, 0.127), (0.142, Ht))):
            box(a, -X + 0.016, X - 0.016, ya, yb, z0, z1, T if i == 2 else (S if i == 1 else P), skip='xX' if near else 'xXyY')
        if near:
            zf = s*(Zh + 0.0015)
            out(a, [(-0.10, 0.078, zf), (0.08, 0.078, zf), (0.08, 0.120, zf), (-0.10, 0.120, zf)], (0, 0.1, 0), PAPER, 'matte')   # blank paper label
            for x in (-0.31, -0.19, 0.19, 0.31):                                               # nail heads at the posts
                for y in (0.028, 0.099, 0.170):
                    out(a, [(x - 0.004, y, zf), (x, y - 0.004, zf), (x + 0.004, y, zf), (x, y + 0.004, zf)], (0, y, 0), NAIL, 'metal')
            for x, y, w in ((0.21, 0.020, 0.07), (-0.27, 0.150, 0.05), (0.12, 0.165, 0.06)):   # pale scuffs
                out(a, [(x, y, zf), (x + w, y + 0.004, zf), (x + w*0.8, y + 0.014, zf), (x + 0.01, y + 0.010, zf)], (0, y, 0), SCUFF, 'matte')
    for i in range(4 if near else 1):
        za = -0.19 + 0.10*i if near else -Zh + 0.01
        zb = za + 0.08 if near else Zh - 0.01
        box(a, -X + 0.016, X - 0.016, 0.004, 0.018, za, zb, S, skip='xX')
    if near:
        for sx in (-1, 1):
            for sz in (-1, 1):                                                                 # corner posts inside
                x0, x1 = sorted((sx*(X - 0.016), sx*(X - 0.036)))
                z0, z1 = sorted((sz*(Zh - 0.010), sz*(Zh - 0.030)))
                box(a, x0, x1, 0.018, Ht - 0.004, z0, z1, P, skip='yY')
    # creased dark tissue cushioning the stems: a crumpled sheet lapping just over the rim
    nx, nz = (7, 5) if near else (3, 3)
    grid = [[(-0.335 + 0.67*i/(nx - 1), 0.178 + (0.030*rnd() if 0 < i < nx - 1 and 0 < k < nz - 1 else 0.022 + 0.01*rnd()),
              -0.205 + 0.41*k/(nz - 1)) for k in range(nz)] for i in range(nx)]
    for i in range(nx - 1):
        for k in range(nz - 1):
            p, q, r, t = grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1]
            out(a, [p, q, r], (0, -1, 0), TISSUE if (i + k) % 2 else TISSUE2, 'matte')
            out(a, [p, r, t], (0, -1, 0), TISSUE2 if (i + k) % 2 else TISSUE, 'matte')
    # the crop: irregular bunches of stems, each carrying a head of two to four flowers; a few golden cups; blades of leaf
    stems = 30 if near else 14
    made = 0
    while made < stems:
        x, z = -0.31 + 0.62*rnd(), -0.18 + 0.36*rnd()
        if abs(abs(x) - 0.252) < 0.022:
            continue                                                                           # keep the strap lanes clear
        made += 1
        hgt = 0.34 + 0.085*rnd()
        lx, lz = 0.05*(rnd() - 0.5) + 0.06*x, 0.05*(rnd() - 0.5) + 0.08*z                      # heads lean outward a little
        foot, head = (x, 0.185, z), (max(-0.315, min(0.315, x + lx)), hgt, max(-0.190, min(0.190, z + lz)))
        gold = made % 7 == 0
        cup = ('accent', 'matte') if gold else (IVORY, 'matte')
        if near:
            for k in range(3):                                                                 # three-sided stem
                t0, t1 = tau*k/3, tau*(k + 1)/3
                out(a, [(foot[0] + 0.005*cos(t0), foot[1], foot[2] + 0.005*sin(t0)), (foot[0] + 0.005*cos(t1), foot[1], foot[2] + 0.005*sin(t1)),
                        (head[0] + 0.004*cos(t1), head[1], head[2] + 0.004*sin(t1)), (head[0] + 0.004*cos(t0), head[1], head[2] + 0.004*sin(t0))],
                    add(foot, sub(head, foot), 0.5), LEAF2, 'matte')
            for k in range(2 + int(rnd()*2.99)):
                d = (lx*6 + 1.2*(rnd() - 0.5), 0.9, lz*6 + 1.2*(rnd() - 0.5))
                c = add(head, unit(d), 0.012 + 0.016*rnd())
                c = (max(-0.318, min(0.318, c[0])), min(c[1], 0.425), max(-0.194, min(0.194, c[2])))   # petals reach 0.031: blooms stay in x 0.349, z 0.225
                floret(a, c, d, 0.024 + 0.006*rnd(), cup, rnd)
            if made % 2 == 0:                                                                  # a folded blade of leaf beside the stem
                t = rnd() * tau
                b0, b1 = (x + 0.012*cos(t), 0.185, z + 0.012*sin(t)), (x - 0.012*cos(t), 0.185, z - 0.012*sin(t))
                mid = (max(-0.340, min(0.340, x + 0.03*sin(t) + lx*0.4)), 0.185 + (hgt - 0.185)*0.55, max(-0.218, min(0.218, z - 0.03*cos(t) + lz*0.4)))
                tip = (max(-0.345, min(0.345, x + 0.05*sin(t) + lx*1.3)), min(hgt + 0.02, 0.455), max(-0.222, min(0.222, z - 0.05*cos(t) + lz*1.3)))
                a.face([b0, b1, mid], 'door', 'matte')
                a.face([b0, mid, tip], LEAF, 'matte')
        else:
            r = 0.035
            hx, hz = head[0], head[2]                                                          # already held to 0.315 / 0.190, so 0.350 / 0.225 with r
            a.face([(hx - r, hgt, hz), (hx, hgt, hz + r), (hx + r, hgt, hz), (hx, hgt, hz - r)], 'accent' if gold else 'trim', 'matte')
            a.face([(x - 0.012, 0.185, z), (x + 0.012, 0.185, z), (hx, hgt, hz)], 'door', 'matte')


# ----------------------------------------------------------------------------
# glasshouse
# ----------------------------------------------------------------------------
GX0, GX1, ZF, EAVE, RIDGE, SILL = -4.2, 7.4, 4.9, 2.6, 5.1, 0.75
SLOPE = (RIDGE - EAVE) / ZF
BARS = [-4.2, -3.8, -3.15, -2.5, -1.85, -1.2, -0.55, 0.55, 1.2, 1.85, 2.5, 3.15, 3.8, 4.45, 5.1, 5.75, 6.4, 7.05, 7.4]
VENTS = ((1, 1.85, 3.15), (1, 5.1, 6.4), (-1, -2.5, -1.2))                                     # side of the ridge, x0, x1


def roof_y(z):
    return RIDGE - abs(z) * SLOPE


def glasshouse(a, lod):
    near, far = lod == 0, lod == 2
    R, W = ('trim', 'paint'), 'window'
    St, Dr = ('stone', 'stone'), ('door', 'paint')
    hash_ = lambda i, k: GLASS[(i*7 + k*3 + (i*i) % 5) % 5]
    # ---- the glass house: panes bay by bay on both long walls and both roof slopes ----
    # every bay at LOD 0; three broad panes a side at LOD 1 (the bars keep the rhythm); one at LOD 2
    xs = sorted(set(BARS) | {0.0}) if near else ([GX0, GX1] if far else [GX0, -0.55, 0.55, GX1])
    for s in (1, -1):
        zw = s * ZF
        ref = (0.0, 2.0, 0.0)
        for i, (x0, x1) in enumerate(zip(xs, xs[1:])):
            door = s > 0 and not far and x0 >= -0.56 and x1 <= 0.56
            rows = ((SILL, 1.70), (1.70, EAVE)) if near else ((SILL, EAVE),)
            if door:
                rows = ((2.15, EAVE),)                                                         # only the light over the door
            for k, (ya, yb) in enumerate(rows):
                out(a, [(x0, ya, zw), (x1, ya, zw), (x1, yb, zw), (x0, yb, zw)], ref, hash_(i, k + (0 if s > 0 else 2)), W)
            zm = s * ZF / 2
            for k, (za, zb) in enumerate(((zw, zm), (zm, 0.0)) if near else ((zw, 0.0),)):
                out(a, [(x0, roof_y(za), za), (x1, roof_y(za), za), (x1, roof_y(zb), zb), (x0, roof_y(zb), zb)], ref,
                    hash_(i + 3, k + (4 if s > 0 else 6)), W)
        if far:
            continue
        # painted glazing bars standing proud of the glass; every bar at LOD 0, every other one at LOD 1
        n_up = unit((0.0, ZF, s * (RIDGE - EAVE)))
        for j, x in enumerate(BARS):
            if not near and j % 2:
                continue
            if not (s > 0 and abs(x) < 0.56):
                bar(a, (x, SILL, zw), (x, EAVE, zw), (1, 0, 0), (0, 0, s), 0.06, 0.05, R, cheeks=near)
            bar(a, (x, EAVE, zw), (x, RIDGE, 0.0), (1, 0, 0), n_up, 0.06, 0.05, R, cheeks=near)
        if near:
            bar(a, (0.0, EAVE, zw), (0.0, RIDGE, 0.0), (1, 0, 0), n_up, 0.05, 0.05, R)          # the extra bar over the door bay
            if s < 0:
                bar(a, (0.0, SILL, zw), (0.0, EAVE, zw), (1, 0, 0), (0, 0, s), 0.06, 0.05, R)
            for xa, xb in (((GX0, -0.60), (0.60, GX1)) if s > 0 else ((GX0, GX1),)):           # transom rail, broken at the door
                bar(a, (xa, 1.70, zw), (xb, 1.70, zw), (0, 1, 0), (0, 0, s), 0.05, 0.045, R)
            bar(a, (GX0, roof_y(zw/2), zw/2), (GX1, roof_y(zw/2), zw/2), (0, -SLOPE*s, 1), n_up, 0.06, 0.045, R)   # purlin
        box(a, GX0, GX1, EAVE - 0.05, EAVE + 0.08, min(zw, zw + s*0.09), max(zw, zw + s*0.09), R, skip='z' if s > 0 else 'Z')   # gutter
    # gables: glass with upright bars on the right-hand end, and the exposed part of the left one above and beside the shed
    for xg, s in ((GX1, 1), (GX0, -1)):
        ref = (xg - s, 2.0, 0.0)
        out(a, [(xg, SILL, ZF), (xg, EAVE, ZF), (xg, EAVE, -ZF), (xg, SILL, -ZF)], ref, GLASS[1], W)
        out(a, [(xg, EAVE, ZF), (xg, RIDGE, 0.0), (xg, EAVE, -ZF)], ref, GLASS[2], W)
        if far:
            continue
        for j in range(13):
            z = -4.2 + 0.7*j
            if (not near and j % 2) or (s < 0 and -4.6 < z < 3.6 and near and j % 3):
                continue
            bar(a, (xg, SILL, z), (xg, roof_y(z), z), (0, 0, 1), (s, 0, 0), 0.06, 0.05, R, cheeks=near)
    # ridge capping, and three vents propped open off the ridge
    box(a, GX0, GX1, RIDGE - 0.04, RIDGE + 0.10, -0.09, 0.09, R)
    if not far:
        for s, x0, x1 in VENTS:
            hinge, low = (RIDGE + 0.06, s*0.10), (roof_y(1.05) + 0.30, s*1.05)
            out(a, [(x0, hinge[0], hinge[1]), (x1, hinge[0], hinge[1]), (x1, low[0], low[1]), (x0, low[0], low[1])], (0, 0, 0), GLASS[4], W)
            for x in (x0, x1):                                                                 # cheeks closing the vent down to the roof
                out(a, [(x, hinge[0], hinge[1]), (x, low[0], low[1]), (x, roof_y(1.05), s*1.05)], ((x0 + x1)/2, 4.9, s*0.6), *R)
            out(a, [(x0, low[0], low[1]), (x1, low[0], low[1]), (x1, roof_y(1.05), s*1.05), (x0, roof_y(1.05), s*1.05)], (0, 5.0, 0), TINT, 'matte')
    # solid blue-green backing 5 cm inside the glass
    if near:
        e = 0.05
        for s in (1, -1):
            out(a, [(GX0, SILL, s*(ZF - e)), (GX1, SILL, s*(ZF - e)), (GX1, EAVE - e, s*(ZF - e)), (GX0, EAVE - e, s*(ZF - e))], (0, 2, 0), TINT)
            out(a, [(GX0, EAVE - e, s*ZF), (GX1, EAVE - e, s*ZF), (GX1, RIDGE - e, 0.0), (GX0, RIDGE - e, 0.0)], (0, 2, 0), TINT)
    # dwarf granite wall with a paler capping course, broken for the door; plinth down to y -0.2
    walls = [(GX0, -0.55, ZF - 0.16, ZF + 0.06), (0.55, GX1 + 0.06, ZF - 0.16, ZF + 0.06), (GX0, GX1 + 0.06, -ZF - 0.06, -ZF + 0.16),
             (GX1 - 0.16, GX1 + 0.06, -ZF, ZF), (GX0 - 0.06, GX0 + 0.16, 3.6, ZF + 0.06)]
    for x0, x1, z0, z1 in walls:
        box(a, x0, x1, -0.2, SILL - 0.07, z0, z1, St, skip='y')
        if near:
            box(a, x0 - 0.02, x1 + 0.02, SILL - 0.07, SILL + 0.02, z0 - 0.02, z1 + 0.02, (GRAN_L, 'stone'), skip='y')
        else:
            out(a, [(x0, SILL - 0.07, z0), (x1, SILL - 0.07, z0), (x1, SILL - 0.07, z1), (x0, SILL - 0.07, z1)], (0, -1, 0), GRAN_L, 'stone')
    # enamel green door in a painted frame, with a small light and a granite step
    zd = ZF + 0.02
    if far:
        out(a, [(-0.5, 0.0, zd), (0.5, 0.0, zd), (0.5, 2.1, zd), (-0.5, 2.1, zd)], (0, 1, 0), *Dr)
    else:
        box(a, -0.50, 0.50, 0.02, 2.10, ZF - 0.02, zd, Dr, skip='z')
        for x in (-0.55, 0.55):
            bar(a, (x, 0.0, ZF), (x, 2.15, ZF), (1, 0, 0), (0, 0, 1), 0.10, 0.06, R)
        bar(a, (-0.60, 2.15, ZF), (0.60, 2.15, ZF), (0, 1, 0), (0, 0, 1), 0.10, 0.06, R)
        box(a, -0.70, 0.70, -0.2, 0.02, ZF - 0.05, 5.0, (GRAN_L, 'stone'), skip='y')
        if near:
            out(a, [(-0.28, 1.25, zd + 0.012), (0.28, 1.25, zd + 0.012), (0.28, 1.85, zd + 0.012), (-0.28, 1.85, zd + 0.012)], (0, 1.5, 0), GLASS[0], W)
            a.box((0.38, 1.05, zd + 0.02), (0.04, 0.12, 0.04), 0xB7C8CD, 'metal')
            for y in (0.35, 0.90):                                                             # raised panels on the lower door
                box(a, -0.36, 0.36, y, y + 0.02, zd, zd + 0.012, Dr, skip='z')
    # ---- the older potting shed on the left: boarded, lower, set back from the road under a corrugated hood ----
    SX0, SZ1, SZ0, SE, SR, SRZ = -7.45, 3.6, -4.6, 2.3, 3.5, -0.5
    Bd = (BOARD, 'matte')
    box(a, SX0, GX0, -0.2, SE, SZ0, SZ1, Bd, skip='yYX')
    ref = (-5.8, 1.0, SRZ)
    out(a, [(SX0, SE, SZ1), (SX0, SR, SRZ), (SX0, SE, SZ0)], ref, *Bd)                           # left gable
    for z, s in ((SZ1 + 0.12, 1), (SZ0 - 0.12, -1)):                                           # felt roof, tucked under the glass gable
        out(a, [(SX0 - 0.05, SE - 0.06, z), (GX0, SE - 0.06, z), (GX0, SR, SRZ), (SX0 - 0.05, SR, SRZ)], ref, FELT, 'roof')
    if far:
        out(a, [(SX0, 2.42, SZ1), (GX0, 2.42, SZ1), (GX0, 2.12, 4.95), (SX0, 2.12, 4.95)], (0, 0, 0), RUSTY, 'metal')
        return
    # corrugated hood over the road face of the shed, on two posts
    n = 16 if near else 4
    hx = [SX0 + (GX0 - 0.05 - SX0)*i/n for i in range(n + 1)]
    for i in range(n):
        ya, yb = (0.035 if i % 2 == 0 else 0.0), (0.0 if i % 2 == 0 else 0.035)
        out(a, [(hx[i], 2.42 + ya, SZ1), (hx[i + 1], 2.42 + yb, SZ1), (hx[i + 1], 2.12 + yb, 4.95), (hx[i], 2.12 + ya, 4.95)],
            (-5.8, 0.0, 4.3), RUSTY if i % 2 else 0x9FAAA4, 'metal')
    out(a, [(hx[0], 2.40, SZ1), (hx[-1], 2.40, SZ1), (hx[-1], 2.10, 4.95), (hx[0], 2.10, 4.95)], (-5.8, 4.0, 4.3), 0x6F7A76, 'metal')   # underside
    out(a, [(hx[0], 2.10, 4.95), (hx[-1], 2.10, 4.95), (hx[-1], 2.14, 4.95), (hx[0], 2.14, 4.95)], (-5.8, 2.1, 0), *R)                # front lip
    box(a, SX0, GX0 - 0.05, 2.20, 2.46, SZ1, SZ1 + 0.06, R, skip='z')                           # wall plate carrying the hood off the shed front
    for x in (SX0 + 0.10, GX0 - 0.25):
        box(a, x - 0.05, x + 0.05, -0.2, 2.12, 4.80, 4.90, R, skip='yY')
    # shed front: double doors, upright cover battens, and a patch of plain boards for the sign
    box(a, -6.05, -4.75, 0.0, 2.05, SZ1, SZ1 + 0.03, (BOARD2, 'matte'), skip='z')
    if near:
        out(a, [(-5.41, 0.0, SZ1 + 0.031), (-5.39, 0.0, SZ1 + 0.031), (-5.39, 2.05, SZ1 + 0.031), (-5.41, 2.05, SZ1 + 0.031)], ref, SHADOW, 'matte')
        for x in (-5.55, -5.25):
            a.box((x, 1.05, SZ1 + 0.045), (0.03, 0.14, 0.03), 0x2A3036, 'metal')
        for x in (-7.38, -6.16, -4.62, -4.32):                                                 # battens on the front, none across the sign patch
            box(a, x - 0.03, x + 0.03, 0.0, SE, SZ1, SZ1 + 0.025, (BOARD2, 'matte'), skip='zyY')
        for z in (-4.2, -3.4, -2.6, -1.8, -1.0, -0.2, 0.6, 1.4, 2.2, 3.0):                     # battens down the end wall
            box(a, SX0 - 0.025, SX0, 0.0, min(SE + (SR - SE)*(1 - abs(z - SRZ)/4.1), SR), z - 0.03, z + 0.03, (BOARD2, 'matte'), skip='XyY')
        for x in (-7.0, -6.3, -5.6, -4.9):                                                     # and along the back
            box(a, x - 0.03, x + 0.03, 0.0, SE, SZ0 - 0.025, SZ0, (BOARD2, 'matte'), skip='ZyY')
        # small window in the end wall, stove pipe through the roof
        box(a, SX0 - 0.03, SX0, 1.15, 1.95, 0.6, 1.4 - 0.06, (GLASS[3], W), skip='X')
        for z in (0.57, 1.37):
            box(a, SX0 - 0.05, SX0, 1.10, 2.00, z - 0.03, z + 0.03, R, skip='X')
        for y in (1.10, 1.97):
            box(a, SX0 - 0.05, SX0, y, y + 0.05, 0.57, 1.37, R, skip='X')
        a.tube((-6.6, 3.0, -2.2), (-6.6, 3.9, -2.2), 0.07, 0x2A3036, 'metal', sides=6)
    # potting bench under the hood with three trays of cut flowers
    box(a, -7.10, -4.95, 0.72, 0.78, 4.05, 4.72, (BOARD, 'matte'))
    for x in (-7.0, -5.05):
        box(a, x - 0.04, x + 0.04, 0.0, 0.72, 4.10, 4.67, (BOARD2, 'matte'), skip='yY')
    rnd = rng(41)
    for cx in (-6.70, -6.02, -5.34):
        box(a, cx - 0.30, cx + 0.30, 0.78, 0.90, 4.14, 4.63, (SPRUCE, 'matte'), skip='y')
        out(a, [(cx - 0.28, 0.895, 4.16), (cx + 0.28, 0.895, 4.16), (cx + 0.28, 0.895, 4.61), (cx - 0.28, 0.895, 4.61)], (cx, 0, 4.4), TISSUE, 'matte')
        for i in range(8 if near else 3):
            x, z = cx - 0.24 + 0.48*rnd(), 4.20 + 0.36*rnd()
            col = SAFFRON if i % 4 == 3 else IVORY
            top = (x + 0.02, 1.06 + 0.06*rnd(), z)
            for k in range(3):
                t0, t1 = tau*k/3, tau*(k + 1)/3
                out(a, [(x + 0.05*cos(t0), 0.96, z + 0.05*sin(t0)), (x + 0.05*cos(t1), 0.96, z + 0.05*sin(t1)), top], (x, 0.9, z), col, 'matte')
                if near:
                    out(a, [(x + 0.05*cos(t0), 0.96, z + 0.05*sin(t0)), (x + 0.05*cos(t1), 0.96, z + 0.05*sin(t1)), (x, 0.89, z)], (x, 1.2, z), LEAF, 'matte')


def create(a):
    for lod in (0, 1):
        a.asset('paperwhites', lod)
        a.part('body', (0.0, 0.0, 0.0))
        paperwhites(a, lod)
    for lod in (0, 1, 2):
        a.asset('glasshouse', lod)
        a.part('body', (0.0, 0.0, 0.0))
        glasshouse(a, lod)
