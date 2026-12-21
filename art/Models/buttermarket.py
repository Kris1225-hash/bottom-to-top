"""Bottom to Top · group 38 · Coinage Market: coinage (walk-in market hall), one part 'body', three levels.

Axes: +X right, +Y up, +Z front (the high street). Origin on the ground under the ridge, middle of the floor.

walls     outer faces x +-7.50, z +-7.90; 0.40 thick, inner faces x +-7.10, z +-7.50; footing to y -0.61; eaves y 5.5
          nothing stands proud of an outer face below y 2.73; inside, fittings below y 2.73 stand at most 0.15 off a wall
front     open entry, jambs x +-3.12, segmental arch springing y 3.25, crown y 4.00, true reveal 0.40 deep
sides     open archway each, z -1.62..+1.62, springing y 3.25, crown y 3.65, true reveals
back      solid wall with a round window in the gable; bracketed gallery inside, floor y 2.95..3.07, z -7.5..-6.5
roof      ridge y 8.5 along Z (slate top 8.66), overhang 0.32; glazed strips in both slopes; ridge monitor to y 9.56,
          finials to y 10.25
PLATE     blank pale tablet over the entrance: centre (0, 5.07, 7.96), 5.80 wide x 0.64 high, flat, facing +Z
CLOCK     dial centre (0, 6.75, 7.98), radius 0.62, facing +Z, twelve hour marks, no hands
"""
from math import cos, sin, tau, pi, sqrt

STONE, PLINTH, BAND, OCHRE, OCHRE_L = ('stone', 'stone'), (0x7C7A72, 'stone'), (0xB4AEA0, 'stone'), (0xC9A65A, 'stone'), (0xD8B878, 'stone')
TEAL, TIMBER, TIMBER_D, SLATE = (0x1F5A5E, 'paint'), (0x9A6B43, 'matte'), (0x714C33, 'matte'), (0x2E3840, 'roof')
RENDER, CEIL, TABLET, VENT = (0xE9E2CC, 'matte'), (0xEFE7D2, 'matte'), (0xEDE6CF, 'matte'), (0x6F9A86, 'paint')
GLASS, GLOW, IRON = (0x398D8A, 'window'), (0xA9D2C4, 'lit'), (0x1D232B, 'metal')
PLATE, CLOCK, CLOCK_R = (0.0, 5.07, 7.96), (0.0, 6.75, 7.98), 0.62
XO, ZO, XI, ZI, EAVE, RIDGE, PITCH = 7.5, 7.9, 7.1, 7.5, 5.5, 8.5, 0.4
TOP_IN = RIDGE - PITCH*XI                                                                      # roof underside at the inner wall face
YS = [-0.61, 0.55] + [0.55 + 0.45*k for k in range(1, 12)]                                     # courses up to the eaves
TRUSS = (-4.6, -2.1, 2.1, 4.6)
BAYS = ((-7.5, -4.6), (-4.6, -2.1), (-2.1, 2.1), (2.1, 4.6), (4.6, 7.5))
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


def frame(a, pts, up, w, h, key):
    """Raised surround to a four-sided panel; alternate strips run through so the corners butt, never overlap."""
    for k in range(4):
        p, q = pts[k], pts[(k + 1) % 4]
        e = unit(sub(q, p))
        ext = w/2 if k % 2 == 0 else -w/2
        bar(a, add(p, e, -ext), add(q, e, ext), cross(up, e), up, w, h, key)


def turn(a, cx, cz, prof, n, tones):
    """Body of revolution about a vertical axis; r = 0 closes to a point."""
    def ring(y, r):
        return [(cx + r*cos(tau*k/n), y, cz + r*sin(tau*k/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q, c = ring(y0, r0), ring(y1, r1), (cx, (y0 + y1)/2, cz)
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])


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


# ----------------------------------------------------------------------------
# walls and portals
# ----------------------------------------------------------------------------
def arch_pts(hw, spring, rise, n):
    """Segmental arch as (u, y) points from -hw to +hw, with its centre height and radius."""
    R = (hw*hw + rise*rise) / (2*rise)
    cy = spring + rise - R
    us = [-hw + 2*hw*i/n for i in range(n + 1)]
    return [(u, cy + sqrt(max(R*R - u*u, 0.0))) for u in us], cy, R


def sheet(a, P, spans, ys, tone, ref, pts=None, top=None, topkey=None):
    """Wall face tiled on breakpoints; pts is the arch whose top is filled up to the line y = top."""
    for us in spans:
        for i in range(len(us) - 1):
            for j in range(len(ys) - 1):
                out(a, [P(us[i], ys[j]), P(us[i + 1], ys[j]), P(us[i + 1], ys[j + 1]), P(us[i], ys[j + 1])], ref,
                    *tone(us[i], us[i + 1], ys[j], ys[j + 1], j))
    if pts:
        for i in range(len(pts) - 1):
            out(a, [P(*pts[i]), P(*pts[i + 1]), P(pts[i + 1][0], top), P(pts[i][0], top)], ref, *topkey)


def granite(edge, hw, spring):
    """Outer wall colours: dark plinth, ochre quoins at the corners and up the jambs, pale granite bands."""
    def tone(u0, u1, y0, y1, j):
        if y1 <= 0.56:
            return PLINTH
        quoin = min(abs(u0), abs(u1)) >= edge - 0.51
        jamb = hw is not None and max(abs(u0), abs(u1)) <= hw + 0.51 and y1 <= spring + 0.01
        if (quoin or jamb) and u1 - u0 < 0.6:
            return OCHRE if j % 2 else OCHRE_L
        if abs(y0 - 2.80) < 0.01 or y1 > EAVE - 0.01 and y1 - y0 < 0.5:
            return BAND
        return STONE
    return tone


def plaster(u0, u1, y0, y1, j):
    return TIMBER if y1 <= 1.26 else RENDER


def portal(a, Po, Pi, hw, pts, cy, R, near, dress):
    """Jambs and soffit through the wall, the footing under the threshold, and the dressed arch ring outside."""
    spring = pts[0][1]
    for s in (-1, 1):
        out(a, [Po(s*hw, 0.0), Pi(s*hw, 0.0), Pi(s*hw, spring), Po(s*hw, spring)], Po(s*(hw + 5.0), spring/2), *OCHRE_L)
    for i in range(len(pts) - 1):
        out(a, [Po(*pts[i]), Po(*pts[i + 1]), Pi(*pts[i + 1]), Pi(*pts[i])], Po(0.0, 60.0), *(OCHRE_L if i % 2 else OCHRE))
    out(a, [Po(-hw, -0.61), Po(hw, -0.61), Po(hw, 0.0), Po(-hw, 0.0)], Pi(0.0, -0.3), *PLINTH)
    if not dress:
        return
    t, k = (0.38 if hw > 2 else 0.30), (0.07 if near else 0.04)
    outer = [(u*(R + t)/R, cy + (y - cy)*(R + t)/R) for u, y in pts]
    for i in range(len(pts) - 1):
        key = OCHRE if i % 2 else OCHRE_L
        out(a, [Po(*pts[i], k), Po(*pts[i + 1], k), Po(*outer[i + 1], k), Po(*outer[i], k)], Pi(0.0, 3.0), *key)
        if near:
            out(a, [Po(*outer[i], k), Po(*outer[i + 1], k), Po(*outer[i + 1]), Po(*outer[i])], Po(0.0, cy, k/2), *key)
            out(a, [Po(*pts[i], k), Po(*pts[i + 1], k), Po(*pts[i + 1]), Po(*pts[i])], Po(0.0, 60.0, k/2), *key)
    if near:
        for e in (0, -1):
            out(a, [Po(*pts[e], k), Po(*outer[e], k), Po(*outer[e]), Po(*pts[e])], Po(0.0, 60.0, k/2), *OCHRE)


def walls(a, lod):
    near, far = lod == 0, lod == 2
    n_arch = 10 if near else (6 if lod == 1 else 4)
    ys_out = YS if near else ([-0.61, 0.55, EAVE] if lod == 1 else [-0.61, EAVE])
    ys_in = [0.0, 1.25, TOP_IN] if not far else [0.0, TOP_IN]
    mid = (0.0, 3.0, 0.0)
    # front gable: full-height open entry
    Fo = lambda u, y, k=0.0: (u, y, ZO + k)
    Fi = lambda u, y, k=0.0: (u, y, ZI - k)
    pts, cy, R = arch_pts(3.12, 3.25, 0.75, n_arch)
    spans = [[-XO, -7.0, -3.62, -3.12], [3.12, 3.62, 7.0, XO]] if near else [[-XO, -3.12], [3.12, XO]]
    sheet(a, Fo, spans, ys_out, granite(XO, 3.12, 3.25), mid, pts, EAVE, STONE)
    out(a, [Fo(-XO, EAVE), Fo(XO, EAVE), Fo(0.0, RIDGE)], mid, *STONE)
    sheet(a, Fi, [[-XI, -3.12], [3.12, XI]], ys_in, plaster, (0.0, 3.0, 60.0), pts, TOP_IN, RENDER)
    out(a, [Fi(-XI, TOP_IN), Fi(XI, TOP_IN), Fi(0.0, RIDGE)], (0.0, 3.0, 60.0), *RENDER)
    portal(a, Fo, Fi, 3.12, pts, cy, R, near, not far)
    # side walls: a smaller open archway each
    for s in (-1, 1):
        So = lambda u, y, k=0.0, s=s: (s*(XO + k), y, u)
        Si = lambda u, y, k=0.0, s=s: (s*(XI - k), y, u)
        pts, cy, R = arch_pts(1.62, 3.25, 0.40, n_arch)
        spans = [[-ZO, -7.4, -2.12, -1.62], [1.62, 2.12, 7.4, ZO]] if near else [[-ZO, -1.62], [1.62, ZO]]
        sheet(a, So, spans, ys_out, granite(ZO, 1.62, 3.25), mid, pts, EAVE, STONE)
        sheet(a, Si, [[-ZI, -1.62], [1.62, ZI]], ys_in, plaster, (s*60.0, 3.0, 0.0), pts, TOP_IN, RENDER)
        portal(a, So, Si, 1.62, pts, cy, R, near, not far)
    # solid back wall
    Bo = lambda u, y, k=0.0: (u, y, -ZO - k)
    Bi = lambda u, y, k=0.0: (u, y, -ZI + k)
    sheet(a, Bo, [[-XO, -7.0, 7.0, XO]] if near else [[-XO, XO]], ys_out, granite(XO, None, 0.0), mid)
    out(a, [Bo(-XO, EAVE), Bo(XO, EAVE), Bo(0.0, RIDGE)], mid, *STONE)
    sheet(a, Bi, [[-XI, XI]], ys_in, plaster, (0.0, 3.0, -60.0))
    out(a, [Bi(-XI, TOP_IN), Bi(XI, TOP_IN), Bi(0.0, RIDGE)], (0.0, 3.0, -60.0), *RENDER)
    return Fo, Fi, Bo, Bi


def disc(a, P, cy, r, n, k, key, ref):
    cap(a, [P(r*cos(tau*i/n), cy + r*sin(tau*i/n), k) for i in range(n)], ref, key)


def ring(a, P, cy, r0, r1, n, k, key, ref):
    """Flat annulus standing k proud of the wall, with its outer edge returned to the wall."""
    for i in range(n):
        t0, t1 = tau*i/n, tau*(i + 1)/n
        q = [P(r0*cos(t0), cy + r0*sin(t0), k), P(r0*cos(t1), cy + r0*sin(t1), k), P(r1*cos(t1), cy + r1*sin(t1), k), P(r1*cos(t0), cy + r1*sin(t0), k)]
        out(a, q, ref, *key)
        out(a, [q[3], q[2], P(r1*cos(t1), cy + r1*sin(t1), 0.0), P(r1*cos(t0), cy + r1*sin(t0), 0.0)], P(0.0, cy, k/2), *key)


def dressings(a, lod, Fo, Fi, Bo, Bi):
    near, far = lod == 0, lod == 2
    # pale tablet for the enamel name, and the little clock in the gable
    if far:
        out(a, [Fo(-2.9, 4.75, 0.06), Fo(2.9, 4.75, 0.06), Fo(2.9, 5.39, 0.06), Fo(-2.9, 5.39, 0.06)], (0.0, 5.0, 0.0), *TABLET)
        disc(a, Fo, 6.75, 0.70, 8, 0.08, TABLET, (0.0, 6.75, 0.0))
        return
    box(a, -2.9, 2.9, 4.75, 5.39, ZO, ZO + 0.06, TABLET, skip='z')
    box(a, -XO, XO, EAVE, EAVE + 0.14, ZO, ZO + 0.10, BAND, skip='z')                             # string course under the gable
    box(a, -XO, XO, EAVE, EAVE + 0.14, -ZO - 0.10, -ZO, BAND, skip='Z')
    nd = 16 if near else 10
    disc(a, Fo, 6.75, CLOCK_R, nd, 0.08, (0xF4EFE2, 'matte'), (0.0, 6.75, 0.0))
    ring(a, Fo, 6.75, CLOCK_R, 0.74, nd, 0.12, TEAL, (0.0, 6.75, 0.0))
    disc(a, Bo, 6.75, 0.60, nd, 0.03, GLASS, (0.0, 6.75, 0.0))                                   # round window in the back gable
    disc(a, Bi, 6.75, 0.60, nd, 0.03, GLOW, (0.0, 6.75, -60.0))
    if not near:
        return
    ring(a, Bo, 6.75, 0.60, 0.78, 16, 0.08, OCHRE, (0.0, 6.75, 0.0))
    ring(a, Bi, 6.75, 0.60, 0.70, 16, 0.05, TEAL, (0.0, 6.75, -60.0))
    for i in range(12):                                                                        # hour marks, heavier at the quarters
        t = tau*i/12
        d = (cos(t), sin(t), 0.0)
        r0 = 0.44 if i % 3 == 0 else 0.50
        bar(a, add(CLOCK, d, r0), add(CLOCK, d, 0.58), cross(Z, d), Z, 0.05 if i % 3 == 0 else 0.03, 0.012, (0x1D232B, 'matte'))
    a.tube(CLOCK, add(CLOCK, Z, 0.03), 0.045, 0xC9A24A, 'metal', sides=8)                        # centre boss for your hands
    frame(a, [Fo(-2.94, 4.71), Fo(2.94, 4.71), Fo(2.94, 5.43), Fo(-2.94, 5.43)], Z, 0.08, 0.09, OCHRE)   # surround, outside the 5.8 x 0.64
    a.box((0.0, 4.20, ZO + 0.06), (0.50, 0.50, 0.12), 0xD8B878, 'stone')                         # keystone
    turn(a, 0.0, ZO + 0.16, [(8.66, 0.14), (8.80, 0.20), (8.95, 0.12), (9.30, 0.0)], 6, [OCHRE, OCHRE, OCHRE])   # gable finial


def windows(a, lod):
    """Upper lights in the side walls, above head height: dressed outside, teal framed and glowing inside."""
    near = lod == 0
    for s in (-1, 1):
        O = lambda u, y, k=0.0, s=s: (s*(XO + k), y, u)
        I = lambda u, y, k=0.0, s=s: (s*(XI - k), y, u)
        for zc in (-6.0, -3.35, 3.35, 6.0):
            z0, z1 = zc - 0.7, zc + 0.7
            out(a, [O(z0, 3.75, 0.03), O(z1, 3.75, 0.03), O(z1, 4.85, 0.03), O(z0, 4.85, 0.03)], (0.0, 4.3, zc), *GLASS)
            out(a, [I(z0, 3.75, 0.03), I(z1, 3.75, 0.03), I(z1, 4.85, 0.03), I(z0, 4.85, 0.03)], (s*60.0, 4.3, zc), *GLOW)
            if near:
                frame(a, [O(z0 - 0.07, 3.68), O(z1 + 0.07, 3.68), O(z1 + 0.07, 4.92), O(z0 - 0.07, 4.92)], (s, 0.0, 0.0), 0.14, 0.08, OCHRE)
                bar(a, O(zc, 3.75), O(zc, 4.85), Z, (s, 0.0, 0.0), 0.06, 0.06, TEAL)
                bar(a, O(z0 - 0.2, 3.58), O(z1 + 0.2, 3.58), Y, (s, 0.0, 0.0), 0.08, 0.12, BAND)
                frame(a, [I(z0 - 0.04, 3.71), I(z1 + 0.04, 3.71), I(z1 + 0.04, 4.89), I(z0 - 0.04, 4.89)], (-s, 0.0, 0.0), 0.08, 0.05, TEAL)
                bar(a, I(zc, 3.75), I(zc, 4.85), Z, (-s, 0.0, 0.0), 0.05, 0.05, TEAL)


# ----------------------------------------------------------------------------
# roof
# ----------------------------------------------------------------------------
def roof(a, lod):
    near, far = lod == 0, lod == 2
    XE, ZE, T = XO + 0.32, ZO + 0.32, 0.16
    if near:
        zs = [-ZE]
        for z0, z1 in BAYS:
            zs += [z0 + 0.4, z1 - 0.4]
        zs.append(ZE)
    else:
        zs = [-ZE, -ZI + 0.4, ZI - 0.4, ZE]                                                    # one long glazed strip at distance
    xs = [XE, 5.2, 3.2, 0.0] if not far else [XE, 0.0]
    for s in (-1, 1):
        R = lambda x, z, k=0.0, s=s: (s*x, RIDGE - PITCH*x + k, z)
        c = R(4.0, 0.0, T/2)
        for i in range(len(zs) - 1):
            for j in range(len(xs) - 1):
                glass = (not far) and j == 1 and i % 2 == 1
                q = lambda k: [R(xs[j], zs[i], k), R(xs[j + 1], zs[i], k), R(xs[j + 1], zs[i + 1], k), R(xs[j], zs[i + 1], k)]
                out(a, q(T), c, *(GLASS if glass else SLATE))
                out(a, q(0.0), c, *(GLOW if glass else CEIL))                                   # bright underside, seen from the floor
        out(a, [R(XE, -ZE), R(XE, ZE), R(XE, ZE, T), R(XE, -ZE, T)], c, *TEAL)
        for z in (-ZE, ZE):
            out(a, [R(XE, z), R(0.0, z), R(0.0, z, T), R(XE, z, T)], c, *TEAL)                   # bargeboards
    # ridge monitor: louvred weathered green sides under its own little slate roof
    mz, mw = 6.5, 1.0
    yb, yt, ya = RIDGE - PITCH*mw + 0.10, 9.05, 9.50
    mc = (0.0, 8.9, 0.0)
    for s in (-1, 1):
        out(a, [(s*mw, yb, -mz), (s*mw, yb, mz), (s*mw, yt, mz), (s*mw, yt, -mz)], mc, *VENT)
        for h in (-1, 1):
            out(a, [(h*mw, yb, s*mz), (0.0, RIDGE + 0.10, s*mz), (0.0, ya - 0.1, s*mz), (h*mw, yt, s*mz)], mc, *VENT)
        t = [(s*1.28, yt - 0.02, -mz - 0.2), (s*1.28, yt - 0.02, mz + 0.2), (0.0, ya, mz + 0.2), (0.0, ya, -mz - 0.2)]
        b = [(p[0], p[1] - 0.06, p[2]) for p in t]
        out(a, [(p[0], p[1] + 0.0, p[2]) for p in t], add(mc, Y, 0.3), *SLATE)
        if not far:
            out(a, b, add(mc, Y, 0.9), *TEAL)
            out(a, [t[0], t[1], b[1], b[0]], mc, *TEAL)
            for e in (0, 1):
                q = [t[1], t[2], b[2], b[1]] if e else [t[3], t[0], b[0], b[3]]
                out(a, q, mc, *TEAL)
    if far:
        return
    for z in (-mz, mz):                                                                        # finials on the monitor ridge
        if near:
            turn(a, 0.0, z, [(9.48, 0.07), (9.62, 0.12), (9.74, 0.05), (10.25, 0.0)], 6, [TEAL, TEAL, TEAL])
        else:
            turn(a, 0.0, z, [(9.48, 0.10), (10.25, 0.0)], 4, [TEAL])
    if near:
        for s in (-1, 1):
            for y in (8.45, 8.65, 8.85):                                                       # louvre blades
                bar(a, (s*mw, y, -mz + 0.1), (s*mw, y, mz - 0.1), Y, (s, 0.0, 0.0), 0.10, 0.045, (0x5E8573, 'paint'))


# ----------------------------------------------------------------------------
# ironwork, timbers and fittings inside
# ----------------------------------------------------------------------------
def structure(a, lod):
    near = lod == 0
    for z in TRUSS:
        for s in (-1, 1):
            n = (-s*PITCH, -1.0, 0.0)                                                          # down and inward off the roof underside
            bar(a, (s*XI, TOP_IN, z), (s*0.12, RIDGE - PITCH*0.12, z), Z, n, 0.10, 0.18, TEAL)   # principal rafter
            x0, x1 = sorted((s*XI, s*(XI - 0.14)))
            box(a, x0, x1, 0.0, 4.10, z - 0.11, z + 0.11, TEAL, skip=('X' if s > 0 else 'x') + 'yY')   # engaged column, 0.14 off the wall
            if not near:
                continue
            xa, xb = sorted((s*XI, s*(XI - 0.15)))
            box(a, xa, xb, 0.0, 0.25, z - 0.14, z + 0.14, TEAL, skip=('X' if s > 0 else 'x') + 'y')        # base
            xa, xb = sorted((s*XI, s*(XI - 0.22)))
            box(a, xa, xb, 3.95, 4.15, z - 0.17, z + 0.17, TEAL, skip='X' if s > 0 else 'x')               # capital, above head height
            arc(a, (s*4.72, 4.10, z), (s, 0.0, 0.0), Y, 2.30, 0.04, 8, 4, TEAL, 0.0, 1.40)                  # curved spandrel
            arc(a, (s*6.38, 5.42, z), (s, 0.0, 0.0), Y, 0.30, 0.025, 8, 3, TEAL)                            # ring in the spandrel
            a.box((s*5.12, 6.33, z), (0.34, 0.26, 0.05), 0x1F5A5E, 'paint')                                 # riveted gusset
            for dx, dy in ((-0.10, -0.07), (0.10, -0.07), (-0.10, 0.07), (0.10, 0.07)):
                a.box((s*5.12 + dx, 6.33 + dy, z), (0.035, 0.035, 0.075), 0xC9A24A, 'metal')                # rivet heads through the plate
        if near:
            a.tube((-5.0, 6.36, z), (5.0, 6.36, z), 0.02, 0x1F5A5E, 'paint', sides=4, cap=False)             # tie rod
            a.tube((0.0, 6.36, z), (0.0, 8.30, z), 0.02, 0x1F5A5E, 'paint', sides=4, cap=False)              # king rod
    if not near:
        return
    # timber purlins framing the glazed strips, and a ridge board
    for s in (-1, 1):
        n, d = (-s*PITCH, -1.0, 0.0), (-s, PITCH, 0.0)
        for x in (5.2, 3.2):
            bar(a, (s*x, RIDGE - PITCH*x, -ZI), (s*x, RIDGE - PITCH*x, ZI), d, n, 0.10, 0.13, TIMBER)
    box(a, -0.05, 0.05, 8.26, 8.50, -ZI, ZI, TIMBER_D, skip='Y')
    # hanging lamps off the central axis, above head height
    for x in (-3.2, 3.2):
        for z in (-3.35, 3.35):
            a.tube((x, 7.08, z), (x, 3.78, z), 0.012, 0x1D232B, 'metal', sides=4, cap=False)
            a.tube((x, 3.80, z), (x, 3.62, z), 0.06, 0x1F5A5E, 'paint', sides=8, top=0.24)
            a.tube((x, 3.63, z), (x, 3.55, z), 0.07, 0xF4C46A, 'lit', sides=6, top=0.04)
    # dado rails round the timber lining
    rails = (((-XI, 1.25, ZI), (-3.12, 1.25, ZI), (0.0, 0.0, -1.0)), ((3.12, 1.25, ZI), (XI, 1.25, ZI), (0.0, 0.0, -1.0)),
             ((-XI, 1.25, -ZI), (XI, 1.25, -ZI), (0.0, 0.0, 1.0)))
    for p0, p1, up in rails:
        bar(a, p0, p1, Y, up, 0.08, 0.05, TIMBER_D)
    for s in (-1, 1):
        for z0, z1 in ((-ZI, -1.62), (1.62, ZI)):
            bar(a, (s*XI, 1.25, z0), (s*XI, 1.25, z1), Y, (-s, 0.0, 0.0), 0.08, 0.05, TIMBER_D)


def gallery(a, lod):
    """Bracketed timber gallery across the back wall, wholly above head height."""
    near = lod == 0
    box(a, -XI, XI, 2.95, 3.07, -ZI, -6.5, TIMBER, skip='zxX')
    box(a, -7.05, 7.05, 4.05, 4.12, -6.58, -6.50, TEAL, skip='xX')                               # top rail
    if not near:
        return
    box(a, -7.05, 7.05, 3.20, 3.25, -6.56, -6.52, TEAL, skip='xX')
    for i in range(8):
        x = -7.0 + 2.0*i
        box(a, x - 0.045, x + 0.045, 3.07, 4.05, -6.585, -6.495, TEAL, skip='yY')               # newels
        a.beam((x, 2.76, -7.46), (x, 2.95, -6.72), 0.05, 0x1F5A5E, 'paint', depth=0.05)          # raking bracket under the floor
    for i in range(41):
        x = -7.0 + 0.35*i
        if i % 40 and abs((x + 7.0) % 2.0) > 0.05 and abs((x + 7.0) % 2.0 - 2.0) > 0.05:
            a.tube((x, 3.25, -6.54), (x, 4.05, -6.54), 0.014, 0x1F5A5E, 'paint', sides=4, cap=False)   # balusters
    for x in (-5.0, -3.0, -1.0, 1.0, 3.0, 5.0):                                                 # timber lockers along the back of the gallery
        box(a, x - 0.8, x + 0.8, 3.07, 4.30, -ZI, -7.20, TIMBER_D if int(x) % 4 == 1 else TIMBER, skip='zy')
        a.box((x + 0.55, 3.70, -7.19), (0.05, 0.14, 0.03), 0xC9A24A, 'metal')


def coinage(a, lod):
    a.part('body', (0.0, 0.0, 0.0))
    Fo, Fi, Bo, Bi = walls(a, lod)
    dressings(a, lod, Fo, Fi, Bo, Bi)
    roof(a, lod)
    if lod == 2:
        return
    windows(a, lod)
    structure(a, lod)
    gallery(a, lod)


def create(a):
    for lod in (0, 1, 2):
        a.asset('coinage', lod)
        coinage(a, lod)
