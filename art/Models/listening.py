"""Bottom to Top · group 34 · Coastal listening post: listening_post, listener. One part 'body' each, two levels.

listening_post  bench x +-1.6, z +-0.54, top y 0.89, feet on y 0; everything faces +Z
                SCREEN: flat quad in XY at z 0.28, centre (0, 1.407), 0.96 x 0.54, matte dark green; its rim stands
                outside that rectangle (z 0.25..0.315) and nothing else lies in front of it; cabinet top y 1.80
listener        origin at the waterline; float radius 0.87; keel to y -2.0; flag mast to y 2.56
                LAMP: 'accent' glow at (0, 1.76, 0), radius 0.065, on the crown of the hoop
"""
from math import cos, sin, tau, pi, sqrt

TEAL, IVORY, MUSTARD, JOIN = (0x36655C, 'paint'), (0xE8DFC4, 'matte'), (0xEBAC32, 'matte'), (0x1C3546, 'matte')
PINE, PINE_D, INK, GLASS = (0xB09876, 'matte'), (0x8E7556, 'matte'), (0x23282B, 'matte'), (0x2E5148, 'matte')
SCREEN = (0.0, 1.407, 0.28)
LAMP = (0.0, 1.76, 0.0)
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


def rbox(a, cx, cz, w, d, y0, y1, ang, key):
    """Box turned by ang about Y, standing on y0 (no underside)."""
    co, si = cos(ang), sin(ang)
    pl = [(cx + x*co + z*si, cz - x*si + z*co) for x, z in ((-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2))]
    lo, hi = [(x, y0, z) for x, z in pl], [(x, y1, z) for x, z in pl]
    c = (cx, (y0 + y1)/2, cz)
    out(a, hi, c, *key)
    for k in range(4):
        j = (k + 1) % 4
        out(a, [lo[k], lo[j], hi[j], hi[k]], c, *key)


def slab(a, x0, x1, y0, y1, z0, z1, c, key, topkey=None):
    """Case with chamfered upright corners and a chamfered top edge, standing on y0 (no underside)."""
    def plan(d, cc, y):
        return [(x1 - d, y, z0 + d + cc), (x1 - d, y, z1 - d - cc), (x1 - d - cc, y, z1 - d), (x0 + d + cc, y, z1 - d),
                (x0 + d, y, z1 - d - cc), (x0 + d, y, z0 + d + cc), (x0 + d + cc, y, z0 + d), (x1 - d - cc, y, z0 + d)]
    r = [plan(0.0, c, y0), plan(0.0, c, y1 - c), plan(c, c*0.6, y1)]
    m = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    for i in (0, 1):
        for k in range(8):
            j = (k + 1) % 8
            out(a, [r[i][k], r[i][j], r[i + 1][j], r[i + 1][k]], m, *key)
    cap(a, r[2], m, topkey or key)


def bar(a, p0, p1, side, up, w, h, key):
    """Raised strip from p0 to p1 lying on a surface: w wide along side, standing h along up. No underside."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]], [q[0], q[1], t[1], t[0]], [q[3], q[2], t[2], t[3]]):
        out(a, f, c, *key)


def frame(a, pts, up, w, h, key):
    """Raised rim round a four-sided panel; alternate strips run through so the corners butt, never overlap."""
    for k in range(4):
        p, q = pts[k], pts[(k + 1) % 4]
        e = unit(sub(q, p))
        ext = w/2 if k % 2 == 0 else -w/2
        bar(a, add(p, e, -ext), add(q, e, ext), cross(up, e), up, w, h, key)


def turn(a, cx, cz, prof, n, tones, caps=(None, None), phase=0.0):
    """Body of revolution about a vertical axis through (cx, cz). prof is [(y, r)]; r = 0 closes to a point."""
    def ring(y, r):
        return [(cx + r*cos(tau*(k + phase)/n), y, cz + r*sin(tau*(k + phase)/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q, c = ring(y0, r0), ring(y1, r1), (cx, (y0 + y1)/2, cz)
        if y0 == y1:                                                                           # flat annulus or disc: face away from the body
            other = prof[i + 2][0] if i + 2 < len(prof) else prof[i - 1][0]
            c = (cx, y0 + (1.0 if other > y0 else -1.0), cz)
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
            y, r = prof[idx]
            cap(a, ring(y, r), (cx, prof[1][0] if idx == 0 else prof[-2][0], cz), key)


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


def knob(a, p, n, r, h, sides, pointer=None):
    """Chunky control knob standing on p along n: dark skirt, ivory barrel, mustard pointer towards the given direction."""
    a.tube(p, add(p, n, 0.012), r*1.22, 0x1C3546, 'matte', sides=sides)
    a.tube(add(p, n, 0.012), add(p, n, h), r, 0xE8DFC4, 'matte', sides=sides, top=r*0.88)
    if pointer:
        t = add(p, n, h)
        bar(a, add(t, pointer, r*0.15), add(t, pointer, r*0.85), cross(n, pointer), n, 0.016, 0.012, MUSTARD)


# ----------------------------------------------------------------------------
# listening_post
# ----------------------------------------------------------------------------
def listening_post(a, lod):
    near = lod == 0
    # weathered pine bench
    if near:
        zs = [-0.54, -0.27, 0.0, 0.27, 0.54]
        for i in range(4):
            out(a, [(-1.6, 0.89, zs[i]), (1.6, 0.89, zs[i]), (1.6, 0.89, zs[i + 1]), (-1.6, 0.89, zs[i + 1])], (0.0, 0.0, 0.0),
                (0xB09876, 0xA89070, 0xB8A07C, 0xAC9472)[i], 'matte')
        box(a, -1.6, 1.6, 0.83, 0.89, -0.54, 0.54, PINE_D, skip='Y')
    else:
        box(a, -1.6, 1.6, 0.83, 0.89, -0.54, 0.54, PINE)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx*1.44, sx*1.54))
            z0, z1 = sorted((sz*0.40, sz*0.50))
            box(a, x0, x1, 0.0, 0.83, z0, z1, PINE_D, skip='yY')
    box(a, -1.44, 1.44, 0.22, 0.25, -0.40, 0.40, PINE)                                           # lower shelf
    if near:
        for sz in (-1, 1):
            z0, z1 = sorted((sz*0.43, sz*0.47))
            box(a, -1.44, 1.44, 0.71, 0.83, z0, z1, PINE, skip='xXY')                            # aprons
        for sx in (-1, 1):
            x0, x1 = sorted((sx*1.47, sx*1.51))
            box(a, x0, x1, 0.71, 0.83, -0.40, 0.40, PINE, skip='zZY')
        slab(a, -0.95, -0.35, 0.25, 0.52, -0.30, 0.30, 0.02, PINE_D)                            # stores crate, spare battery and a cable coil
        box(a, -0.68, -0.62, 0.25, 0.525, -0.305, 0.305, MUSTARD, skip='y')
        slab(a, 0.95, 1.30, 0.25, 0.47, -0.22, 0.16, 0.02, TEAL, JOIN)
        arc(a, (0.35, 0.285, 0.0), X, Z, 0.17, 0.035, 10, 5, INK)
    # monitor cabinet with a recessed screen behind a raised rim
    if near:
        slab(a, -0.62, 0.62, 0.89, 1.80, -0.40, 0.25, 0.03, TEAL)
        for i in range(6):                                                                     # cooling slots on the top
            x = -0.40 + 0.16*i
            bar(a, (x, 1.80, -0.32), (x, 1.80, -0.06), X, Y, 0.035, 0.014, JOIN)
    else:
        box(a, -0.62, 0.62, 0.89, 1.80, -0.40, 0.25, TEAL, skip='y')
    out(a, [(-0.48, 1.137, 0.28), (0.48, 1.137, 0.28), (0.48, 1.677, 0.28), (-0.48, 1.677, 0.28)], (0.0, 1.4, 0.0), 0x16302B, 'matte')
    frame(a, [(-0.515, 1.102, 0.25), (0.515, 1.102, 0.25), (0.515, 1.712, 0.25), (-0.515, 1.712, 0.25)], Z, 0.07, 0.065, JOIN)
    # angled ivory control facia below the screen
    A_, B_, C_, D_ = (0.25, 0.89), (0.52, 0.89), (0.52, 0.945), (0.25, 1.115)                    # (z, y)
    P = lambda q, x: (x, q[1], q[0])
    mid = (0.0, 0.95, 0.38)
    out(a, [P(D_, -0.60), P(D_, 0.60), P(C_, 0.60), P(C_, -0.60)], mid, *IVORY)
    out(a, [P(C_, -0.60), P(C_, 0.60), P(B_, 0.60), P(B_, -0.60)], mid, *JOIN)
    for x in (-0.60, 0.60):
        out(a, [P(A_, x), P(B_, x), P(C_, x), P(D_, x)], mid, *TEAL)
    n = unit((0.0, 0.27, 0.17))                                                                # facia normal
    up = unit((0.0, 0.17, -0.27))                                                              # up the slope
    S = lambda x, t, k=0.0: add((x, 1.115 - 0.17*t, 0.25 + 0.27*t), n, k)
    ks = 10 if near else 6
    knob(a, S(-0.42, 0.50), n, 0.062, 0.055, ks, up if near else None)
    knob(a, S(-0.24, 0.55), n, 0.040, 0.050, ks, unit(add(up, X, 0.6)) if near else None)
    knob(a, S(-0.10, 0.55), n, 0.040, 0.050, ks, unit(add(up, X, -0.8)) if near else None)
    if near:
        frame(a, [S(0.085, 0.72), S(0.355, 0.72), S(0.355, 0.20), S(0.085, 0.20)], n, 0.03, 0.022, JOIN)   # level meter: glass under a rim
        out(a, [S(0.10, 0.665, 0.008), S(0.34, 0.665, 0.008), S(0.34, 0.255, 0.008), S(0.10, 0.255, 0.008)], mid, *GLASS)
        bar(a, S(0.22, 0.63, 0.008), S(0.29, 0.30, 0.008), X, n, 0.012, 0.008, MUSTARD)                    # needle
        for x in (0.43, 0.50):
            bar(a, S(x, 0.33), S(x, 0.62), X, n, 0.04, 0.028, MUSTARD)                         # rocker switches
            bar(a, S(x, 0.70), S(x, 0.80), X, n, 0.03, 0.012, JOIN)
    # enamel receiver on the left: ivory case, dark panel, tuning dial under glass, speaker bars, whip aerial
    if near:
        slab(a, -1.34, -0.72, 0.89, 1.42, -0.36, 0.20, 0.03, IVORY)
    else:
        box(a, -1.34, -0.72, 0.89, 1.42, -0.36, 0.20, IVORY, skip='y')
    box(a, -1.29, -0.77, 0.94, 1.37, 0.20, 0.215, JOIN, skip='z')
    dial = lambda r, k: [(-1.08 + r*cos(tau*i/10), 1.20 + r*sin(tau*i/10), 0.215 + k) for i in range(10)]
    cap(a, dial(0.105, 0.012), (-1.08, 1.20, 0.0), GLASS)
    if near:
        i0, o0, o1 = dial(0.10, 0.035), dial(0.13, 0.035), dial(0.13, 0.0)
        for k in range(10):
            j = (k + 1) % 10
            out(a, [i0[k], i0[j], o0[j], o0[k]], (-1.08, 1.20, 0.0), *MUSTARD)
            out(a, [o0[k], o0[j], o1[j], o1[k]], (-1.08, 1.20, 0.23), *MUSTARD)
        bar(a, (-1.08, 1.20, 0.227), (-1.02, 1.265, 0.227), cross(Z, (0.06, 0.065, 0.0)), Z, 0.012, 0.008, IVORY)
        knob(a, (-1.20, 1.01, 0.215), Z, 0.036, 0.045, 8, unit((0.5, 0.86, 0.0)))
        knob(a, (-0.96, 1.01, 0.215), Z, 0.036, 0.045, 8, unit((-0.7, 0.7, 0.0)))
        for y in (1.13, 1.18, 1.23, 1.28):
            bar(a, (-0.92, y, 0.215), (-0.80, y, 0.215), Y, Z, 0.025, 0.014, IVORY)
        a.tube((-1.26, 1.40, -0.22), (-1.40, 2.06, -0.34), 0.008, 0xB7C8CD, 'metal', sides=4)
        slab(a, -1.57, -1.39, 0.89, 1.08, -0.22, 0.08, 0.015, JOIN)                             # junction box and its lead
        a.tube((-1.42, 1.00, -0.07), (-1.32, 1.00, -0.07), 0.016, 0xEBAC32, 'matte', sides=6)
    # square-cupped headphones on a mustard hook, right-hand side of the cabinet
    a.tube((0.60, 1.615, 0.0), (0.76, 1.615, 0.0), 0.012, 0xEBAC32, 'matte', sides=6 if near else 3)
    arc(a, (0.70, 1.535, 0.0), Z, Y, 0.095, 0.014, 6 if near else 3, 5 if near else 3, INK, 0.0, pi)
    for sz in (-1, 1):
        z0, z1 = sorted((sz*0.050, sz*0.140))
        box(a, 0.665, 0.735, 1.40, 1.535, z0, z1, INK)
        if near:
            zp0, zp1 = sorted((sz*0.038, sz*0.050))
            box(a, 0.675, 0.725, 1.415, 1.52, zp0, zp1, (0x4A525A, 'matte'), skip='Z' if sz > 0 else 'z')   # ear pads
    # shore station clutter on the right of the bench: log book, mug, clipboard, Morse key, rolled chart
    rbox(a, 1.08, 0.14, 0.32, 0.22, 0.89, 0.922, 0.2, IVORY)
    rbox(a, 1.08, 0.14, 0.34, 0.24, 0.922, 0.934, 0.2, JOIN)
    ms = 10 if near else 6
    turn(a, 1.42, -0.18, [(0.89, 0.036), (0.905, 0.043), (0.935, 0.043), (0.955, 0.043), (0.985, 0.043), (0.985, 0.036), (0.985, 0.0)],
         ms, [IVORY, IVORY, TEAL, IVORY, IVORY, (0x3B2A20, 'matte')])                            # a full mug: ivory rim, tea to the brim
    if not near:
        return
    arc(a, (1.42 + 0.043, 0.94, -0.18), X, Y, 0.028, 0.008, 5, 4, IVORY, -pi/2, pi/2)           # mug handle
    a.tube((1.00, 0.942, 0.20), (1.17, 0.942, 0.11), 0.008, 0xEBAC32, 'matte', sides=5)          # pencil on the log
    rbox(a, 0.92, -0.24, 0.26, 0.34, 0.89, 0.902, -0.15, PINE_D)                                 # clipboard with a sheet
    rbox(a, 0.92, -0.25, 0.22, 0.29, 0.902, 0.914, -0.15, (0xF4EFE2, 'matte'))
    rbox(a, 0.90, -0.085, 0.12, 0.035, 0.914, 0.932, -0.15, MUSTARD)
    rbox(a, 1.32, 0.33, 0.16, 0.08, 0.89, 0.915, 0.1, JOIN)                                      # Morse key
    bar(a, (1.25, 0.94, 0.337), (1.40, 0.955, 0.322), Z, Y, 0.018, 0.012, MUSTARD)
    a.tube((1.32, 0.915, 0.33), (1.32, 0.945, 0.33), 0.012, 0xEBAC32, 'matte', sides=5)
    a.tube((1.39, 0.965, 0.323), (1.39, 0.985, 0.323), 0.024, 0x23282B, 'matte', sides=8)
    a.tube((0.74, 0.92, -0.44), (1.22, 0.92, -0.46), 0.03, 0xE8DFC4, 'matte', sides=8)           # rolled chart


# ----------------------------------------------------------------------------
# listener
# ----------------------------------------------------------------------------
def listener(a, lod):
    near = lod == 0
    YEL, TRIM, RAIL, GLOW = ('paint', 'paint'), ('trim', 'paint'), (0x1D232B, 'rubber'), ('accent', 'glow')
    # squat discus float with a dark rub rail and a deep instrument keel
    if near:
        turn(a, 0.0, 0.0, [(-0.30, 0.34), (-0.22, 0.68), (-0.06, 0.83), (0.08, 0.87), (0.20, 0.87), (0.22, 0.83), (0.34, 0.70), (0.42, 0.48), (0.42, 0.26)],
             12, [YEL, YEL, TRIM, RAIL, RAIL, YEL, YEL, JOIN])
        turn(a, 0.0, 0.0, [(-0.30, 0.14), (-1.62, 0.14), (-1.70, 0.22), (-1.92, 0.22), (-2.0, 0.10)], 10, [JOIN, JOIN, MUSTARD, JOIN], caps=(None, JOIN))
        turn(a, 0.0, 0.0, [(0.42, 0.26), (0.58, 0.26), (0.66, 0.26), (0.88, 0.26), (0.95, 0.20), (0.95, 0.0)], 10, [TEAL, MUSTARD, TEAL, TEAL, TEAL])
    else:
        turn(a, 0.0, 0.0, [(-0.30, 0.34), (-0.06, 0.83), (0.08, 0.87), (0.20, 0.87), (0.34, 0.70), (0.42, 0.48), (0.42, 0.26)], 8,
             [YEL, TRIM, RAIL, YEL, YEL, JOIN])
        turn(a, 0.0, 0.0, [(-0.30, 0.14), (-1.66, 0.14), (-1.74, 0.22), (-2.0, 0.22)], 6, [JOIN, JOIN, MUSTARD], caps=(None, JOIN))
        turn(a, 0.0, 0.0, [(0.42, 0.26), (0.95, 0.24), (0.95, 0.0)], 6, [TEAL, TEAL])
    # protective hoop: two crossed arches on legs
    for u in (X, Z):
        arc(a, (0.0, 1.08, 0.0), u, Y, 0.62, 0.022, 8 if near else 4, 5 if near else 3, TRIM, 0.0, pi)
        for s in (-1, 1):
            a.tube((s*0.62*u[0], 1.08, s*0.62*u[2]), (s*0.62*u[0], 0.36, s*0.62*u[2]), 0.022, 'trim', 'paint', sides=5 if near else 3, cap=False)
    # status light on the crown
    if near:
        turn(a, 0.0, 0.0, [(1.69, 0.05), (1.74, 0.065), (1.80, 0.055), (1.83, 0.0)], 8, [GLOW, GLOW, GLOW])
    else:
        turn(a, 0.0, 0.0, [(1.69, 0.06), (1.83, 0.0)], 4, [GLOW])
    # whip aerial with a coloured pennant, set off the axis so it misses the hoop
    a.tube((-0.12, 0.93, -0.10), (-0.12, 2.56, -0.10), 0.012, 0xB7C8CD, 'metal', sides=4 if near else 3)
    f = [(-0.12, 2.52), (-0.12, 2.34), (0.18, 2.43)]
    fa, fb = [(x, y, -0.094) for x, y in f], [(x, y, -0.106) for x, y in f]
    fc = cen(fa + fb)
    out(a, fa, fc, 'accent', 'matte')
    out(a, fb, fc, 'accent', 'matte')
    if near:
        for k in range(3):
            j = (k + 1) % 3
            out(a, [fa[k], fa[j], fb[j], fb[k]], fc, 'accent', 'matte')
    # solar panel leaning on the receiver, facing +Z
    n = unit((0.0, 0.30, 0.24))
    lo, hi = (0.80, 0.40), (1.04, 0.10)                                                        # (y, z) of the lower and upper edges
    xs = [-0.23, -0.077, 0.077, 0.23] if near else [-0.23, 0.23]
    top = lambda x, q: (x, q[0], q[1])
    for i in range(len(xs) - 1):
        out(a, [top(xs[i], lo), top(xs[i + 1], lo), top(xs[i + 1], hi), top(xs[i], hi)], (0.0, 0.5, 0.0),
            (0x1C3546, 0x24445A, 0x1C3546)[i], 'metal')
    c4 = [top(-0.23, lo), top(0.23, lo), top(0.23, hi), top(-0.23, hi)]
    b4 = [add(p, n, -0.025) for p in c4]
    pc = cen(c4 + b4)
    out(a, b4, pc, *IVORY)
    for k in range(4):
        j = (k + 1) % 4
        out(a, [c4[k], c4[j], b4[j], b4[k]], pc, *IVORY)
    if near:
        for s in (-1, 1):                                                                      # mustard grab handles on the shoulders
            arc(a, (s*0.60, 0.37, 0.0), Z, Y, 0.09, 0.016, 4, 4, MUSTARD, 0.0, pi)


def create(a):
    for lod in (0, 1):
        a.asset('listening_post', lod)
        a.part('body', (0.0, 0.0, 0.0))
        listening_post(a, lod)
    for lod in (0, 1):
        a.asset('listener', lod)
        a.part('body', (0.0, 0.0, 0.0))
        listener(a, lod)
