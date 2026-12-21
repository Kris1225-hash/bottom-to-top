"""Bottom to Top · group 30 · Island air freight: postplane (8-seat fixed-gear high-wing twin).

Axes: +X starboard, +Y up, +Z forward. Root on the tarmac between the main wheels (main axle on z = 0).
Parts at every level: body (0,0,0), propL (-2.26, 2.18, 1.86), propR (2.26, 2.18, 1.86); the props turn about Z.

length   nose z +4.04, rudder tip z -7.36          span   wing tips x +-7.55         height  fin tip y 4.10
props    two opposed blades, radius 1.00, disc plane z 1.86 (lowest tip y 1.18, inner tip x +-1.26)
lights   wingtips (+-7.55, 2.16, 0.85); beacon (0, 2.06, -1.45) on a small base on the cabin roof
"""
from math import cos, sin, tau, sqrt, radians

W, B, A = ('paint', 'auto'), ('trim', 'paint'), ('accent', 'paint')
GLASS, SEAM, INK, TYRE = (0x1D2B33, 'window'), (0x344754, 'matte'), (0x1D232B, 'matte'), (0x1D232B, 'rubber')
BLADE, BRIGHT, ZINC = (0x1D232B, 'matte'), (0xFECB4E, 'matte'), (0xB7C8CD, 'metal')
HUB_Y, HUB_Z, HUB_X = 2.18, 1.86, 2.26
TIP_LIGHT, BEACON = (7.55, 2.16, 0.85), (0.0, 2.06, -1.45)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts) / len(pts) for i in range(3))


def mid(p, q):
    return ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, (p[2] + q[2]) / 2)


def out(a, pts, c, col, mat='matte'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def skin(a, rings, tone):
    """Quads between consecutive closed rings; tone(i, j) gives the key for span i, band j."""
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        c = mid(cen(r0), cen(r1))
        for j in range(len(r0)):
            k = (j + 1) % len(r0)
            out(a, [r0[j], r0[k], r1[k], r1[j]], c, *tone(i, j))


def cap(a, pts, inside, key):
    """Close a convex ring with a fan from its first point."""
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


def lathe(a, cx, cy, prof, n, tones, phase=0.0, caps=(None, None)):
    """Body of revolution about a Z-running axis through (cx, cy). prof is [(z, r)]; r = 0 closes to a point."""
    def ring(z, r):
        return [(cx + r*cos(tau*(k + phase)/n), cy + r*sin(tau*(k + phase)/n), z) for k in range(n)]
    for i in range(len(prof) - 1):
        (z0, r0), (z1, r1) = prof[i], prof[i + 1]
        p, q, c = ring(z0, r0), ring(z1, r1), (cx, cy, (z0 + z1) / 2)
        for k in range(n):
            j = (k + 1) % n
            if r0 == 0:
                out(a, [p[0], q[k], q[j]], c, *tones[i])
            elif r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    for idx, key in ((0, caps[0]), (-1, caps[1])):
        if key:
            z, r = prof[idx]
            cap(a, ring(z, r), (cx, cy, prof[1][0] if idx == 0 else prof[-2][0]), key)


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def bar(a, p0, p1, side, up, w, h, key):
    """Raised strip from p0 to p1 lying on a surface: w wide along side, standing h along up. No underside."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = mid(cen(q), cen(t))
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]], [q[0], q[1], t[1], t[0]], [q[3], q[2], t[2], t[3]]):
        out(a, f, c, *key)


def frame(a, pts, up, w, h, key):
    """Raised gasket or reveal round a four-sided panel; alternate strips run through so corners butt, never overlap."""
    for k in range(len(pts)):
        p, q = pts[k], pts[(k + 1) % len(pts)]
        e = unit(sub(q, p))
        ext = w/2 if k % 2 == 0 else -w/2
        bar(a, add(p, e, -ext), add(q, e, ext), cross(up, e), up, w, h, key)


def octring(cx, z, hw, yb, yt, c):
    return [(cx + hw, yb + c, z), (cx + hw, yt - c, z), (cx + hw - c, yt, z), (cx - hw + c, yt, z),
            (cx - hw, yt - c, z), (cx - hw, yb + c, z), (cx - hw + c, yb, z), (cx + hw - c, yb, z)]


# ----------------------------------------------------------------------------
# fuselage: slab sides, chamfered shoulders and bilges, stripes tiled into the side
# ----------------------------------------------------------------------------
#        z      w     y0    y1    cb    ct
HULL = [(4.04, 0.16, 0.95, 1.17, 0.05, 0.05),      # nose tip
        (3.85, 0.30, 0.86, 1.30, 0.08, 0.08),
        (3.30, 0.48, 0.70, 1.36, 0.12, 0.12),
        (2.45, 0.58, 0.63, 1.42, 0.14, 0.12),      # foot of the windscreen
        (1.50, 0.60, 0.62, 2.10, 0.14, 0.14),      # raised cockpit roof
        (1.20, 0.60, 0.62, 2.06, 0.14, 0.14),
        (-0.90, 0.60, 0.62, 2.02, 0.14, 0.14),
        (-2.60, 0.56, 0.70, 1.98, 0.14, 0.14),     # end of the cabin
        (-4.90, 0.32, 1.15, 1.92, 0.10, 0.10),
        (-6.90, 0.10, 1.52, 1.84, 0.04, 0.04)]     # tailcone end
SIDE = [W, B, A, W, W, W, W, W, A, B, W, B, B, B]  # cheat line, pinstripe, blue belly


def section(st, far):
    z, w, y0, y1, cb, ct = st
    ya, ye = y0 + cb, y1 - ct
    if far:
        return [(w, ya, z), (w, ye, z), (w - ct, y1, z), (-(w - ct), y1, z), (-w, ye, z), (-w, ya, z)]
    lv = [ya + (ye - ya)*f for f in (0.0, 0.30, 0.42, 0.455, 1.0)]
    return ([(w, y, z) for y in lv] + [(w - ct, y1, z), (-(w - ct), y1, z)] + [(-w, y, z) for y in reversed(lv)]
            + [(-(w - cb), y0, z), (w - cb, y0, z)])


def fuselage(a, lod):
    far = lod == 2
    sts = [HULL[i] for i in (0, 3, 4, 7, 9)] if far else HULL
    gi = 1 if far else 3                                                                       # the windscreen span
    rings = [section(s, far) for s in sts]

    def tone(i, j):
        if far:
            return GLASS if (i == gi and j in (1, 2, 3)) else (B if j == 5 else W)
        if i == gi and j in ((3, 5, 7) if lod == 0 else (3, 4, 5, 6, 7)):
            return GLASS                                                                       # screen wraps round onto both sides; painted corner posts up close
        return B if i == 0 else SIDE[j]                                                        # blue nose cone
    skin(a, rings, tone)
    corners = (lambda r: r) if far else (lambda r: [r[k] for k in (0, 4, 5, 6, 7, 11, 12, 13)])
    cap(a, corners(rings[0]), cen(rings[1]), B)
    cap(a, corners(rings[-1]), cen(rings[-2]), W)
    if far:
        return
    # individual cabin windows and the cockpit side window, standing 15-30 mm proud
    wins = [(0.72, 1.38, 1.36, 1.80, 0.615), (0.10, 0.56, 1.36, 1.74, 0.615), (-0.56, -0.10, 1.36, 1.74, 0.615),
            (-1.22, -0.76, 1.36, 1.74, 0.615), (-1.88, -1.42, 1.36, 1.74, 0.606)]
    for s in (1, -1):
        for z0, z1, y0, y1, xo in wins:
            if lod == 0:
                x0, x1 = sorted((s*(xo - 0.05), s*xo))
                box(a, x0, x1, y0, y1, z0, z1, GLASS, skip='x' if s > 0 else 'X')
            else:
                out(a, [(s*xo, y0, z0), (s*xo, y1, z0), (s*xo, y1, z1), (s*xo, y0, z1)], (0.0, 1.5, 0.0), *GLASS)
    if lod:
        return
    # small cargo hatch on the port side of the nose: raised panel, two hinges and a handle
    wx = lambda z: 0.58 - (z - 2.45)*0.10/0.85
    hp = [(2.55, 1.035), (3.25, 1.035), (3.25, 1.22), (2.55, 1.26)]
    o = [(-(wx(z) + 0.015), y, z) for z, y in hp]
    i = [(-(wx(z) - 0.010), y, z) for z, y in hp]
    ref = (0.0, 1.14, 2.9)
    out(a, o, ref, 'paintLight', 'auto')
    for k in range(4):
        out(a, [o[k], o[(k + 1) % 4], i[(k + 1) % 4], i[k]], ref, *SEAM)
    for z in (2.72, 3.08):
        a.box((-(wx(z) + 0.022), 1.245 if z < 2.9 else 1.225, z), (0.03, 0.03, 0.09), 0xB7C8CD, 'metal')
    a.box((-(wx(2.9) + 0.024), 1.07, 2.9), (0.02, 0.025, 0.10), 0x1D232B, 'metal')
    frame(a, [(-wx(z), y, z) for z, y in hp], (-1.0, 0.0, 0.0), 0.03, 0.022, SEAM)               # hatch reveal
    # windscreen: rubber gasket round the front pane and both quarter panes, and a central mullion
    r3, r4 = rings[3], rings[4]
    RUB = (0x1D232B, 'rubber')
    n = unit((0.0, 0.95, 0.68))
    frame(a, [r3[5], r3[6], r4[6], r4[5]], n, 0.05, 0.02, RUB)
    d = unit(sub(r4[5], r3[5]))
    bar(a, add((0.0, r3[5][1], r3[5][2]), d, 0.025), add((0.0, r4[5][1], r4[5][2]), d, -0.025), (1.0, 0.0, 0.0), n, 0.05, 0.02, RUB)
    frame(a, [r3[3], r3[4], r4[4], r4[3]], (1.0, 0.0, 0.0), 0.045, 0.02, RUB)
    frame(a, [r3[8], r3[7], r4[7], r4[8]], (-1.0, 0.0, 0.0), 0.045, 0.02, RUB)
    # doors: crew door each side round the cockpit window, main cabin door on the port side round the last window
    wc = lambda z: 0.60 if z >= -0.9 else 0.60 - (-0.9 - z)*0.04/1.7
    doors = [(1, 0.64, 1.42, 1.86, 0.74), (-1, 0.64, 1.42, 1.86, 0.74), (-1, -2.02, -1.30, 1.84, 0.80)]
    for s, z0, z1, y1, reach in doors:
        y0 = 0.80
        P = lambda z, y, k=0.0: (s*(wc(z) + k), y, z)
        frame(a, [P(z0, y0), P(z1, y0), P(z1, y1), P(z0, y1)], (s, 0.0, 0.0), 0.035, 0.018, SEAM)   # reveal
        bar(a, P(z0 + 0.04, 0.85), P(z1 - 0.04, 0.85), (0.0, 1.0, 0.0), (s, 0.0, 0.0), 0.05, 0.016, ZINC)   # sill plate
        for y in (1.00, 1.66):                                                                 # hinges on the forward edge
            a.box(P(z1, y, 0.02), (0.035, 0.09, 0.06), 0xB7C8CD, 'metal')
        a.box(P(z0 + 0.10, 1.22, 0.022), (0.03, 0.035, 0.12), 0x1D232B, 'metal')               # latch
        x0, x1 = sorted((s*0.50, s*reach))
        box(a, x0, x1, 0.700, 0.735, z0 + 0.12, z1 - 0.12, (0x344754, 'metal'))                 # footplate
        for z in (z0 + 0.16, z1 - 0.16):
            a.beam((s*0.52, 0.64, z), (s*(reach - 0.03), 0.705, z), 0.03, 0x344754, 'metal', depth=0.03)
    # cockpit side windows: a sliding light across the lower part
    for s in (1, -1):
        bar(a, (s*0.615, 1.50, 0.72), (s*0.615, 1.50, 1.38), (0.0, 1.0, 0.0), (s, 0.0, 0.0), 0.03, 0.015, RUB)
        bar(a, (s*0.615, 1.36, 1.05), (s*0.615, 1.485, 1.05), (0.0, 0.0, 1.0), (s, 0.0, 0.0), 0.03, 0.015, RUB)
    # envelope pictogram on the starboard nose: cream cover, blue flap, orange lower fold, tiled in one raised plate
    ez0, ez1, ey0, ey1 = 2.62, 3.12, 1.04, 1.22
    E = lambda z, y, k: ((wx(z) + k), y, z)
    c4 = [E(ez0, ey0, 0.016), E(ez1, ey0, 0.016), E(ez1, ey1, 0.016), E(ez0, ey1, 0.016)]
    b4 = [E(ez0, ey0, -0.01), E(ez1, ey0, -0.01), E(ez1, ey1, -0.01), E(ez0, ey1, -0.01)]
    em, eref = E((ez0 + ez1)/2, ey0 + 0.45*(ey1 - ey0), 0.016), (0.0, 1.13, 2.87)
    out(a, [c4[3], c4[2], em], eref, 'trim', 'paint')
    out(a, [c4[0], c4[1], em], eref, 'accent', 'paint')
    out(a, [c4[0], em, c4[3]], eref, 0xF4EFE2, 'matte')
    out(a, [c4[1], c4[2], em], eref, 0xE4D7B6, 'matte')
    for k in range(4):
        out(a, [c4[k], c4[(k + 1) % 4], b4[(k + 1) % 4], b4[k]], eref, 'trim', 'paint')
    # roof fittings: beacon base and a blade aerial
    a.box((0.0, 2.02, -1.45), (0.10, 0.05, 0.10), 0x344754, 'metal')
    box(a, -0.012, 0.012, 1.98, 2.20, -2.10, -1.96, W, skip='y')


# ----------------------------------------------------------------------------
# flying surfaces
# ----------------------------------------------------------------------------
FINE = [(0.0, -0.05), (0.04, 0.30), (0.14, 0.48), (0.38, 0.50), (0.69, 0.31), (0.72, 0.285), (1.0, -0.02),
        (0.72, -0.22), (0.69, -0.235), (0.30, -0.42), (0.08, -0.36)]                            # rounded nose, tapered trailing edge
MID = [(0.0, -0.05), (0.08, 0.42), (0.38, 0.50), (1.0, -0.02), (0.30, -0.42), (0.06, -0.34)]
FAR4 = [(0.0, 0.0), (0.35, 0.5), (1.0, 0.0), (0.3, -0.42)]
FAR3 = [(0.0, 0.0), (0.4, 0.5), (1.0, -0.05)]


def wing_at(x):
    f = abs(x) / 7.55
    zl, c, t = 1.25 - 0.25*f, 2.05 - 0.50*f, 0.30 - 0.10*f
    if f > 0.995:
        zl, c, t = zl - 0.12, c*0.78, t*0.5                                                    # rounded tip
    return zl, c, t, 2.12 + 0.04*f


def stab_at(x):
    f = abs(x) / 2.6
    zl, c, t = -5.55 - 0.25*f, 1.25 - 0.35*f, 0.14 - 0.05*f
    if f > 0.995:
        zl, c, t = zl - 0.06, c*0.8, t*0.5
    return zl, c, t, 1.74


def surface(a, half, kinds, at, prof, tipkey):
    """Wing or tailplane, tip to tip in one skin. kinds name each span of the half: root, flap, gap or tip."""
    xs = [-x for x in reversed(half[1:])] + half
    ks = list(reversed(kinds)) + kinds
    rings = []
    for x in xs:
        zl, c, t, yc = at(x)
        rings.append([(x, yc + t*v, zl - c*u) for u, v in prof])
    fine = prof is FINE

    def tone(i, j):
        k = ks[i]
        if k == 'tip':
            return tipkey
        if fine and ((k == 'gap' and j in (4, 5, 6, 7)) or (k == 'flap' and j in (4, 7))):
            return SEAM                                                                        # hinge line and the cuts between flap and aileron
        return W
    skin(a, rings, tone)
    cap(a, rings[0], cen(rings[1]), tipkey)
    cap(a, rings[-1], cen(rings[-2]), tipkey)


def fin(a, lod):
    """Tall swept fin with a sunburst tiled into both faces, and a separate blue rudder."""
    h = lambda y: 0.06 - 0.03*(y - 1.8)/2.3
    P = lambda q, s, k=1.0: (s*h(q[1])*k, q[1], q[0])
    along = lambda p, q, f: (p[0] + (q[0] - p[0])*f, p[1] + (q[1] - p[1])*f)
    FA, FB, FC, FD = (-4.95, 1.85), (-6.50, 4.10), (-6.95, 4.10), (-6.85, 1.80)                # (z, y): root front, tip front, tip hinge, root hinge
    LA, LB = (0.0, 1.85, -4.85), (0.0, 4.10, -6.42)                                            # leading edge ridge
    TT, TR = (0.0, 4.10, -7.36), (0.0, 1.58, -7.28)                                            # rudder trailing edge
    inside, rin = (0.0, 2.9, -6.2), (0.0, 2.9, -7.12)
    if lod == 2:
        for s in (1, -1):
            out(a, [LA, LB, P(FC, s), P(FD, s)], inside, *W)
            out(a, [P(FC, s), P(FD, s), TR, TT], rin, *B)
        out(a, [LB, P(FC, 1), P(FC, -1)], inside, *W)
        out(a, [P(FC, 1), TT, P(FC, -1)], rin, *B)
        out(a, [P(FD, 1), P(FD, -1), TR], rin, *B)
        return
    per = ([along(FA, FB, f) for f in (0.0, 0.2, 0.32, 0.52, 0.64, 0.84, 0.96)] + [FB, along(FB, FC, 0.5), FC]
           + [along(FC, FD, f) for f in (0.3, 0.45, 0.75, 0.9)] + [FD])
    cols = [W, A, W, A, W, A, W, W, A, W, A, W, A, W]
    sun = along(FA, FD, 0.45)                                                                  # where the pinstripe arrives under the fin
    for s in (1, -1):
        for k, col in enumerate(cols):
            out(a, [P(sun, s), P(per[k], s), P(per[k + 1], s)], inside, *col)
        out(a, [P(FA, s), P(FB, s), LB, LA], inside, *W)
    out(a, [LB, P(FB, 1), P(FB, -1)], inside, *W)
    out(a, [P(FB, 1), P(FC, 1), P(FC, -1), P(FB, -1)], inside, *W)
    out(a, [P(FC, 1), P(FC, -1), P(FD, -1), P(FD, 1)], inside, *SEAM)                           # hinge post
    RT, RR = (-6.98, 4.10), (-6.93, 1.58)
    for s in (1, -1):
        out(a, [P(RT, s, 0.85), P(RR, s, 0.85), TR, TT], rin, *B)
    out(a, [P(RT, 1, 0.85), P(RT, -1, 0.85), P(RR, -1, 0.85), P(RR, 1, 0.85)], rin, *B)
    out(a, [P(RT, 1, 0.85), P(RT, -1, 0.85), TT], rin, *B)
    out(a, [P(RR, 1, 0.85), P(RR, -1, 0.85), TR], rin, *B)


# ----------------------------------------------------------------------------
# engines, undercarriage, propellers
# ----------------------------------------------------------------------------
def nacelle(a, cx, lod):
    if lod == 2:
        lathe(a, cx, HUB_Y, [(1.72, 0.30), (-1.0, 0.10)], 4, [W], phase=0.5, caps=(INK, W))
        return
    lathe(a, cx, HUB_Y, [(1.72, 0.24), (1.62, 0.33), (0.90, 0.34), (-0.20, 0.27), (-1.0, 0.07)], 10 if lod == 0 else 8,
          [B, W, W, W], caps=(INK, W))
    if lod == 0:
        s = 1 if cx > 0 else -1
        a.tube((cx + s*0.24, 1.98, 0.60), (cx + s*0.43, 1.79, 0.05), 0.055, 0x344754, 'metal', sides=8)  # exhaust, outboard and down
        box(a, cx - 0.11, cx + 0.11, 1.76, 1.90, 1.20, 1.70, W, skip='YZ')                      # chin air intake, 5 cm behind the spinner plate
        out(a, [(cx - 0.11, 1.76, 1.70), (cx + 0.11, 1.76, 1.70), (cx + 0.11, 1.90, 1.70), (cx - 0.11, 1.90, 1.70)], (cx, 1.83, 1.4), *INK)
        a.tube((cx + s*1.05, 2.25, 0.50), (cx + s*1.05, 2.287, 0.50), 0.09, 'accent', 'paint', sides=8)  # fuel filler cap on the wing


SPAT = [(0.46, 0.03, 0.32, 0.42, 0.010), (0.28, 0.10, 0.20, 0.58, 0.04), (-0.05, 0.115, 0.20, 0.64, 0.04),
        (-0.42, 0.08, 0.24, 0.54, 0.03), (-0.74, 0.02, 0.36, 0.42, 0.008)]                     # dz, half width, bottom, top, chamfer


def wheel(a, cx, z0, k, lod):
    """Tyre on the ground under a teardrop spat; k scales the unit (1 main, 0.7 nose)."""
    if lod == 2:
        box(a, cx - 0.10*k, cx + 0.10*k, 0.0, 0.62*k, z0 - 0.55*k, z0 + 0.35*k, B, skip='y')
        return
    if lod == 0:                                                                               # tread band, two shoulders and hub plates
        r = 0.30*k
        a.tube((cx - 0.04*k, r, z0), (cx + 0.04*k, r, z0), r, 0x1D232B, 'rubber', sides=12, cap=False)
        for s in (1, -1):
            a.tube((cx + s*0.04*k, r, z0), (cx + s*0.075*k, r, z0), r, 0x1D232B, 'rubber', sides=12, top=0.24*k)
            a.tube((cx + s*0.075*k, r, z0), (cx + s*0.088*k, r, z0), 0.12*k, 0xB7C8CD, 'metal', sides=8)
    else:
        a.tube((cx - 0.07*k, 0.30*k, z0), (cx + 0.07*k, 0.30*k, z0), 0.30*k, 0x1D232B, 'rubber', sides=8)
    sts = SPAT if lod == 0 else [SPAT[0], SPAT[2], SPAT[4]]
    rings = [octring(cx, z0 + dz*k, hw*k, yb*k, yt*k, c*k) for dz, hw, yb, yt, c in sts]
    skin(a, rings, lambda i, j: B)
    cap(a, rings[0], cen(rings[1]), B)
    cap(a, rings[-1], cen(rings[-2]), B)


def gear(a, lod):
    for cx in (-HUB_X, HUB_X):
        wheel(a, cx, 0.0, 1.0, lod)
        if lod == 2:                                                                           # faired leg from the nacelle to the spat
            rings = [[(cx, y, z0 + 0.15), (cx + 0.05, y, z0 - 0.10), (cx - 0.05, y, z0 - 0.10)] for y, z0 in ((1.95, 0.05), (0.55, 0.0))]
        elif lod == 1:
            rings = [[(cx, 1.95, 0.22), (cx + 0.05, 1.95, 0.05), (cx, 1.95, -0.12), (cx - 0.05, 1.95, 0.05)],
                     [(cx, 0.55, 0.12), (cx + 0.04, 0.55, 0.0), (cx, 0.55, -0.12), (cx - 0.04, 0.55, 0.0)]]
        else:                                                                                  # same fairing cut short above a bright oleo
            rings = [[(cx, 1.95, 0.22), (cx + 0.05, 1.95, 0.05), (cx, 1.95, -0.12), (cx - 0.05, 1.95, 0.05)],
                     [(cx, 1.05, 0.156), (cx + 0.044, 1.05, 0.018), (cx, 1.05, -0.12), (cx - 0.044, 1.05, 0.018)]]
        skin(a, rings, lambda i, j: W)
        if lod == 0:
            s = 1 if cx > 0 else -1
            cap(a, rings[1], cen(rings[0]), W)
            a.tube((cx, 1.10, 0.02), (cx, 0.60, 0.0), 0.045, 0xB7C8CD, 'metal', sides=8, cap=False)       # oleo
            a.tube((cx, 1.07, 0.02), (cx, 0.96, 0.016), 0.07, 0x344754, 'metal', sides=8)                 # gland collar
            a.beam((cx, 0.99, -0.06), (cx, 0.83, -0.21), 0.035, 0x344754, 'metal', depth=0.03)            # torque links
            a.beam((cx, 0.83, -0.21), (cx, 0.67, -0.06), 0.035, 0x344754, 'metal', depth=0.03)
            a.beam((cx - s*0.04, 1.18, 0.02), (s*0.57, 0.80, 0.02), 0.06, 'paint', 'auto', depth=0.035)   # raked side brace to the hull
            a.beam((cx, 1.22, -0.08), (cx, 2.10, -0.66), 0.05, 'paint', 'auto', depth=0.035)              # raked drag brace to the wing
    wheel(a, 0.0, 2.98, 0.7, lod)
    if lod == 2:
        box(a, -0.04, 0.04, 0.40, 0.72, 2.90, 3.00, W, skip='yY')
    else:
        a.tube((0.0, 0.74, 2.92), (0.0, 0.40, 2.98), 0.035, 0xB7C8CD, 'metal', sides=6, cap=False)
        if lod == 0:
            a.tube((0.0, 0.62, 2.941), (0.0, 0.54, 2.955), 0.055, 0x344754, 'metal', sides=8)             # collar and torque links
            a.beam((0.0, 0.60, 2.90), (0.0, 0.52, 2.80), 0.03, 0x344754, 'metal', depth=0.03)
            a.beam((0.0, 0.52, 2.80), (0.0, 0.44, 2.90), 0.03, 0x344754, 'metal', depth=0.03)


BLADES = [(0.10, 0.09, 0.07, 52), (0.34, 0.17, 0.05, 40), (0.70, 0.16, 0.036, 26), (0.86, 0.14, 0.03, 21), (1.0, 0.08, 0.024, 18)]


def prop(a, hx, lod):
    """Tapered spinner and two opposed pitched blades, standing vertical at rest. Everything here spins."""
    if lod == 0:
        lathe(a, hx, HUB_Y, [(1.75, 0.15), (1.90, 0.14), (2.04, 0.07), (2.12, 0.0)], 8, [B, A, A], caps=(B, None))
    elif lod == 1:
        lathe(a, hx, HUB_Y, [(1.75, 0.15), (1.95, 0.11), (2.12, 0.0)], 6, [B, A], caps=(B, None))
    else:
        lathe(a, hx, HUB_Y, [(1.75, 0.15), (2.12, 0.0)], 4, [B], phase=0.5)
    for s in (1, -1):
        if lod == 2:
            rings = [[(hx + s*px, HUB_Y + s*r, HUB_Z + pz) for px, pz in ((c/2, -0.02), (-c/2, -0.02), (0.0, 0.03))]
                     for r, c in ((0.12, 0.16), (1.0, 0.10))]
            skin(a, rings, lambda i, j: SEAM)
            cap(a, rings[-1], cen(rings[0]), SEAM)
            continue
        sts = BLADES if lod == 0 else [BLADES[0], BLADES[3], BLADES[4]]
        rings = []
        for r, c, t, deg in sts:
            th = radians(deg)
            ax, az, bx, bz = c/2*cos(th), c/2*sin(th), -t/2*sin(th), t/2*cos(th)
            rings.append([(hx + s*px, HUB_Y + s*r, HUB_Z + pz) for px, pz in ((ax, az), (bx, bz), (-ax, -az), (-bx, -bz))])
        last = len(rings) - 2
        skin(a, rings, lambda i, j: BRIGHT if i == last else BLADE)                             # bright tips
        cap(a, rings[-1], cen(rings[-2]), BRIGHT)


def postplane(a, lod):
    a.part('body', (0.0, 0.0, 0.0))
    fuselage(a, lod)
    if lod == 0:
        surface(a, [0.0, 0.62, 0.67, 4.60, 4.65, 7.05, 7.10, 7.45, 7.55], ['root', 'gap', 'flap', 'gap', 'flap', 'gap', 'tip', 'tip'],
                wing_at, FINE, A)
        surface(a, [0.0, 0.25, 2.45, 2.6], ['root', 'flap', 'tip'], stab_at, FINE, B)
    else:
        surface(a, [0.0, 7.05, 7.55], ['root', 'tip'], wing_at, MID if lod == 1 else FAR4, A)
        surface(a, [0.0, 2.6], ['root'], stab_at, MID if lod == 1 else FAR3, W)
    fin(a, lod)
    for cx in (-HUB_X, HUB_X):
        nacelle(a, cx, lod)
    gear(a, lod)
    a.part('propL', (-HUB_X, HUB_Y, HUB_Z))
    prop(a, -HUB_X, lod)
    a.part('propR', (HUB_X, HUB_Y, HUB_Z))
    prop(a, HUB_X, lod)
    a.part('body', (0.0, 0.0, 0.0))


def create(a):
    for lod in (0, 1, 2):
        a.asset('postplane', lod)
        postplane(a, lod)
