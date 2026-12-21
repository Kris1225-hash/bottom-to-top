"""Bottom to Top · group 33 · Sound watch: watchhouse (old stone lifeboat house, walk-in).

Axes: +X right, +Y up, +Z out towards the sound. One part 'body'; origin on the floor beneath the ridge.

walls     outside x +-4.5, z +-6.0; 0.3 thick, inside faces x +-4.2, z +-5.7; eaves y 4.4, ridge y 7.4 along Z
opening   front gable, x +-2.25, floor to lintel soffit y 3.6, clear through the wall; gates folded flat outside at z 6.0..6.10
roof      slate slabs 0.14 thick, overhang 0.3 (x +-4.8, z +-6.3); ridge tiles to y 7.60; two round vents to y 7.98
lookout   glazed lantern astride the ridge at the rear, x +-1.45, z -5.05..-2.15, apex y 9.75; fish vane to y 10.52
interior  nothing inside x +-4.1, z +-5.45 below y 3.2 (wall fittings stand at most 0.06 off the walls; trusses from y 4.5)
skirt     granite footing to y -0.7, standing 0.3 above the floor line on the sides and back
sign      x +-1.95, y 4.65..5.34, z 6.30 is left clear; the gable porthole sits above it at (0, 6.2)
"""
from math import cos, sin, tau, sqrt, atan2, pi

WALL, STONE, QUOIN, SLATE, TRIM, GATE = ('wall', 'matte'), ('stone', 'stone'), (0xB9B5AA, 'stone'), ('slate', 'roof'), ('trim', 'paint'), ('door', 'paint')
ORANGE, GLASS, NAVY, PINE, PINE_D = ('accent', 'paint'), (0x234457, 'window'), (0x254453, 'metal'), (0xB09876, 'matte'), (0x8E7556, 'matte')
IN_WALL, CEIL, FLOOR, OCHRE, AMBER = (0xCFCBB4, 'matte'), (0xE4D7B6, 'matte'), (0x8E8C82, 'matte'), (0xD9A441, 'matte'), (0xF4A12C, 'lit')
XO, ZO, XI, ZI, EAVE, RIDGE = 4.5, 6.0, 4.2, 5.7, 4.4, 7.4
PITCH = (RIDGE - EAVE) / XO
LZ = -3.6                                                                                      # centre of the lookout
WINS = ((-3.75, -2.65), (-0.55, 0.55), (2.65, 3.75))                                           # side windows along z; y 1.6..3.0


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
    """Raised frame round a four-sided panel; alternate strips run through so the corners butt, never overlap."""
    for k in range(4):
        p, q = pts[k], pts[(k + 1) % 4]
        e = unit(sub(q, p))
        ext = w/2 if k % 2 == 0 else -w/2
        bar(a, add(p, e, -ext), add(q, e, ext), cross(up, e), up, w, h, key)


def grid(a, P, us, ys, holes, ref, key):
    """Wall sheet tiled on breakpoints us x ys, leaving out the cells in holes."""
    for i in range(len(us) - 1):
        for j in range(len(ys) - 1):
            if (i, j) not in holes:
                out(a, [P(us[i], ys[j]), P(us[i + 1], ys[j]), P(us[i + 1], ys[j + 1]), P(us[i], ys[j + 1])], ref, *key)


def turn(a, cx, cz, prof, n, tones, caps=(None, None), phase=0.0):
    """Body of revolution about a vertical axis through (cx, cz). prof is [(y, r)]; r = 0 closes to a point."""
    def ring(y, r):
        return [(cx + r*cos(tau*(k + phase)/n), y, cz + r*sin(tau*(k + phase)/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q, c = ring(y0, r0), ring(y1, r1), (cx, (y0 + y1)/2, cz)
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    for idx, key in ((0, caps[0]), (-1, caps[1])):
        if key:
            y, r = prof[idx]
            cap(a, ring(y, r), (cx, prof[1][0] if idx == 0 else prof[-2][0], cz), key)


def hoop(a, c, u, v, R, r, segs, sides, key):
    """Ring of round section in the plane of u and v (unit, perpendicular), centred on c."""
    w = cross(u, v)

    def station(t):
        d = tuple(u[i]*cos(t) + v[i]*sin(t) for i in range(3))
        m = tuple(c[i] + d[i]*R for i in range(3))
        return m, [tuple(m[i] + d[i]*r*cos(tau*k/sides) + w[i]*r*sin(tau*k/sides) for i in range(3)) for k in range(sides)]
    for s in range(segs):
        m0, p = station(tau*s/segs)
        m1, q = station(tau*(s + 1)/segs)
        mid = tuple((m0[i] + m1[i])/2 for i in range(3))
        for k in range(sides):
            j = (k + 1) % sides
            out(a, [p[k], p[j], q[j], q[k]], mid, *key)


def ry(x):
    """Underside of the roof."""
    return RIDGE - abs(x) * PITCH


# ----------------------------------------------------------------------------
def walls(a, lod):
    near, far = lod == 0, lod == 2
    mid = (0.0, 2.0, 0.0)
    # side walls: real window openings with reveals up close, plain sheets further off
    for s in (-1, 1):
        O = lambda u, y, s=s: (s*XO, y, u)
        I = lambda u, y, s=s: (s*XI, y, u)
        if near:
            us = [-ZO, WINS[0][0], WINS[0][1], WINS[1][0], WINS[1][1], WINS[2][0], WINS[2][1], ZO]
            holes = ((1, 1), (3, 1), (5, 1))
            grid(a, O, us, [0.0, 1.6, 3.0, EAVE], holes, mid, WALL)
            grid(a, I, [-ZI] + us[1:-1] + [ZI], [0.0, 1.6, 3.0, ry(XI)], holes, (s*9.0, 2.0, 0.0), IN_WALL)
            for z0, z1 in WINS:
                c = (s*4.35, 2.3, (z0 + z1)/2)
                for q in ([(s*XO, 1.6, z0), (s*XI, 1.6, z0), (s*XI, 1.6, z1), (s*XO, 1.6, z1)], [(s*XO, 3.0, z0), (s*XI, 3.0, z0), (s*XI, 3.0, z1), (s*XO, 3.0, z1)],
                          [(s*XO, 1.6, z0), (s*XI, 1.6, z0), (s*XI, 3.0, z0), (s*XO, 3.0, z0)], [(s*XO, 1.6, z1), (s*XI, 1.6, z1), (s*XI, 3.0, z1), (s*XO, 3.0, z1)]):
                    n = cross(sub(q[1], q[0]), sub(q[2], q[0]))                                 # reveals look into the opening
                    a.face(q if dot(n, sub(c, cen(q))) > 0 else q[::-1], 0xC4C0A8, 'matte')
                zm = (z0 + z1)/2
                for d in (1, -1):                                                              # a pane and glazing bars for each face, 4 cm apart
                    xg = s*(4.35 + d*0.02)
                    g = [(xg, 1.6, z0), (xg, 1.6, z1), (xg, 3.0, z1), (xg, 3.0, z0)]
                    if d > 0:
                        out(a, g, (0.0, 2.3, 0.0), *GLASS)                                     # frosted glass, seen from outside
                    else:
                        out(a, g, (s*9.0, 2.3, 0.0), 0x4F7384, 'lit')                          # and glowing from within
                    bar(a, (xg, 1.6, zm), (xg, 3.0, zm), (0.0, 0.0, 1.0), (s*d, 0.0, 0.0), 0.06, 0.03, TRIM)
                    bar(a, (xg, 2.45, z0), (xg, 2.45, zm - 0.03), (0.0, 1.0, 0.0), (s*d, 0.0, 0.0), 0.05, 0.03, TRIM)
                    bar(a, (xg, 2.45, zm + 0.03), (xg, 2.45, z1), (0.0, 1.0, 0.0), (s*d, 0.0, 0.0), 0.05, 0.03, TRIM)
                x0, x1 = sorted((s*XO, s*(XO + 0.08)))
                box(a, x0, x1, 1.52, 1.60, z0 - 0.08, z1 + 0.08, QUOIN, skip='x' if s > 0 else 'X')   # dressed sill
        else:
            grid(a, O, [-ZO, ZO], [0.0, EAVE], (), mid, WALL)
            grid(a, I, [-ZI, ZI], [0.0, ry(XI)], (), (s*9.0, 2.0, 0.0), IN_WALL)
            if not far:
                for z0, z1 in WINS:
                    out(a, [(s*(XO + 0.03), 1.6, z0), (s*(XO + 0.03), 1.6, z1), (s*(XO + 0.03), 3.0, z1), (s*(XO + 0.03), 3.0, z0)], mid, *GLASS)
                    out(a, [(s*(XI - 0.03), 1.6, z0), (s*(XI - 0.03), 1.6, z1), (s*(XI - 0.03), 3.0, z1), (s*(XI - 0.03), 3.0, z0)], (s*9.0, 2.3, 0.0), 0x4F7384, 'lit')
        x0, x1 = sorted((s*XO, s*(XO + 0.05)))
        box(a, x0, x1, -0.7, 0.3, -ZO, ZO, STONE, skip=('x' if s > 0 else 'X') + 'y')            # footing; the rear strip turns the corner
    # rear gable, outside and in
    out(a, [(-XO, 0.0, -ZO), (XO, 0.0, -ZO), (XO, EAVE, -ZO), (-XO, EAVE, -ZO)], mid, *WALL)
    out(a, [(-XO, EAVE, -ZO), (XO, EAVE, -ZO), (0.0, RIDGE, -ZO)], mid, *WALL)
    out(a, [(-XI, 0.0, -ZI), (XI, 0.0, -ZI), (XI, ry(XI), -ZI), (-XI, ry(XI), -ZI)], (0.0, 2.0, -9.0), *IN_WALL)
    out(a, [(-XI, ry(XI), -ZI), (XI, ry(XI), -ZI), (0.0, RIDGE, -ZI)], (0.0, 2.0, -9.0), *IN_WALL)
    box(a, -XO - 0.05, XO + 0.05, -0.7, 0.3, -ZO - 0.05, -ZO, STONE, skip='Zy')
    # front gable with the wide opening: outside, inside, jambs, soffit and the footing under the threshold
    for s in (-1, 1):
        x0, x1 = sorted((s*2.25, s*XO))
        out(a, [(x0, -0.7, ZO), (x1, -0.7, ZO), (x1, 0.3, ZO), (x0, 0.3, ZO)], mid, *STONE)
        out(a, [(x0, 0.3, ZO), (x1, 0.3, ZO), (x1, EAVE, ZO), (x0, EAVE, ZO)], mid, *WALL)
        xi0, xi1 = sorted((s*2.25, s*XI))
        out(a, [(xi0, 0.0, ZI), (xi1, 0.0, ZI), (xi1, ry(XI), ZI), (xi0, ry(XI), ZI)], (0.0, 2.0, 9.0), *IN_WALL)
        out(a, [(s*2.25, 0.0, ZI), (s*2.25, 3.6, ZI), (s*2.25, 3.6, ZO), (s*2.25, 0.0, ZO)], (s*3.0, 1.8, 5.85), *QUOIN)
    out(a, [(-2.25, 3.6, ZO), (2.25, 3.6, ZO), (2.25, EAVE, ZO), (-2.25, EAVE, ZO)], mid, *WALL)
    out(a, [(-XO, EAVE, ZO), (XO, EAVE, ZO), (0.0, RIDGE, ZO)], mid, *WALL)
    out(a, [(-2.25, 3.6, ZI), (2.25, 3.6, ZI), (2.25, ry(XI), ZI), (-2.25, ry(XI), ZI)], (0.0, 4.0, 9.0), *IN_WALL)
    out(a, [(-XI, ry(XI), ZI), (XI, ry(XI), ZI), (0.0, RIDGE, ZI)], (0.0, 5.0, 9.0), *IN_WALL)
    out(a, [(-2.25, 3.6, ZI), (2.25, 3.6, ZI), (2.25, 3.6, ZO), (-2.25, 3.6, ZO)], (0.0, 4.0, 5.85), *QUOIN)
    out(a, [(-2.25, -0.7, ZO), (2.25, -0.7, ZO), (2.25, 0.0, ZO), (-2.25, 0.0, ZO)], mid, *STONE)
    # floor
    out(a, [(-2.25, 0.0, ZI), (2.25, 0.0, ZI), (2.25, 0.0, ZO), (-2.25, 0.0, ZO)], (0.0, -1.0, 5.85), *QUOIN)   # stone threshold
    if not near:
        out(a, [(-XI, 0.0, -ZI), (XI, 0.0, -ZI), (XI, 0.0, ZI), (-XI, 0.0, ZI)], (0.0, -1.0, 0.0), *FLOOR)
        return
    # near floor: one plane, tiled round a curved ochre safety stripe that arcs in from the gateway
    corner = atan2(2*ZI, XI)
    angs = sorted([pi*k/12 for k in range(13)] + [corner, pi - corner])
    ray = lambda t, r: (r*cos(t), 0.0, ZI - r*sin(t))

    def edge(t):
        c, s = abs(cos(t)), sin(t)
        return ray(t, min(XI/c if c > 1e-9 else 1e9, 2*ZI/s if s > 1e-9 else 1e9))
    under = (0.0, -1.0, 0.0)
    for t0, t1 in zip(angs, angs[1:]):
        out(a, [(0.0, 0.0, ZI), ray(t0, 2.60), ray(t1, 2.60)], under, *FLOOR)
        out(a, [ray(t0, 2.60), ray(t1, 2.60), ray(t1, 2.85), ray(t0, 2.85)], under, *OCHRE)
        out(a, [ray(t0, 2.85), ray(t1, 2.85), edge(t1), edge(t0)], under, 0x858379, 'matte')


def roof(a, lod):
    near, far = lod == 0, lod == 2
    for s in (-1, 1):
        b = [(s*4.8, ry(4.8), -6.3), (s*4.8, ry(4.8), 6.3), (0.0, RIDGE, 6.3), (0.0, RIDGE, -6.3)]
        t = [(p[0], p[1] + 0.14, p[2]) for p in b]
        c = cen(b + t)
        out(a, t, c, *SLATE)
        out(a, b, c, *CEIL)                                                                    # light underside, seen from the floor
        out(a, [b[0], b[1], t[1], t[0]], c, *TRIM)
        out(a, [b[1], b[2], t[2], t[1]], c, *TRIM)
        out(a, [b[3], b[0], t[0], t[3]], c, *TRIM)
    # glazed lookout astride the ridge at the rear
    lc = (0.0, 7.5, LZ)                                                                        # base walls cut to the roof, so nothing hangs into the hall
    for s in (-1, 1):
        out(a, [(s*1.2, 6.65, LZ - 1.2), (s*1.2, 6.65, LZ + 1.2), (s*1.2, 7.9, LZ + 1.2), (s*1.2, 7.9, LZ - 1.2)], lc, *WALL)
        for h in (-1, 1):
            z = LZ + s*1.2
            out(a, [(h*1.2, 6.65, z), (0.0, 7.45, z), (0.0, 7.9, z), (h*1.2, 7.9, z)], lc, *WALL)
    box(a, -1.14, 1.14, 7.9 if far else 7.98, 8.9 if not far else 9.0, LZ - 1.14, LZ + 1.14, GLASS, skip='yY')
    apex, e = (0.0, 9.75, LZ), 1.45
    sq = [(-e, 9.0, LZ - e), (e, 9.0, LZ - e), (e, 9.0, LZ + e), (-e, 9.0, LZ + e)]
    for k in range(4):
        out(a, [sq[k], sq[(k + 1) % 4], apex], (0.0, 9.0, LZ), *SLATE)
    out(a, sq, (0.0, 9.5, LZ), *TRIM)
    if far:
        return
    box(a, -1.27, 1.27, 7.90, 7.98, LZ - 1.27, LZ + 1.27, TRIM)
    box(a, -1.27, 1.27, 8.90, 9.00, LZ - 1.27, LZ + 1.27, TRIM, skip='Y')
    bar(a, (0.0, RIDGE + 0.14, LZ + 1.2), (0.0, RIDGE + 0.14, 6.3), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.26, 0.06, (0x344754, 'roof'))   # ridge tiles
    bar(a, (0.0, RIDGE + 0.14, -6.3), (0.0, RIDGE + 0.14, LZ - 1.2), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.26, 0.06, (0x344754, 'roof'))
    for z in (1.4, 3.8):                                                                       # round-shouldered roof vents
        if near:
            turn(a, 0.0, z, [(7.42, 0.17), (7.74, 0.17), (7.82, 0.23), (7.90, 0.21), (7.96, 0.12), (7.98, 0.0)], 10,
                 [NAVY, NAVY, NAVY, NAVY, NAVY])
        else:
            turn(a, 0.0, z, [(7.42, 0.17), (7.78, 0.19), (7.98, 0.0)], 6, [NAVY, NAVY])
    a.tube((0.0, 9.70, LZ), (0.0, 10.50, LZ), 0.025, 0x254453, 'metal', sides=5 if near else 3)   # vane staff
    fish = [(-0.45, 10.30), (-0.20, 10.42), (0.15, 10.38), (0.30, 10.30), (0.15, 10.22), (-0.20, 10.18)]
    tail = [(0.30, 10.30), (0.52, 10.44), (0.52, 10.16)]
    for poly in (fish, tail):                                                                  # fish weather vane, nose to port
        f = [(x, y, LZ + 0.02) for x, y in poly]
        g = [(x, y, LZ - 0.02) for x, y in poly]
        c = cen(f + g)
        cap(a, f, c, ORANGE)
        cap(a, g, c, ORANGE)
        if near:
            for k in range(len(poly)):
                j = (k + 1) % len(poly)
                out(a, [f[k], f[j], g[j], g[k]], c, *ORANGE)
    if not near:
        return
    for sx in (-1, 1):                                                                         # corner posts and mullions of the lantern
        for sz in (-1, 1):
            x0, x1 = sorted((sx*1.20, sx*1.06))
            z0, z1 = sorted((LZ + sz*1.20, LZ + sz*1.06))
            box(a, x0, x1, 7.98, 8.90, z0, z1, TRIM, skip='yY')
        for u in (-0.38, 0.38):
            bar(a, (sx*1.14, 7.98, LZ + u), (sx*1.14, 8.90, LZ + u), (0.0, 0.0, 1.0), (sx, 0.0, 0.0), 0.07, 0.05, TRIM)
            bar(a, (u, 7.98, LZ + sx*1.14), (u, 8.90, LZ + sx*1.14), (1.0, 0.0, 0.0), (0.0, 0.0, sx), 0.07, 0.05, TRIM)
    for p0, p1 in (((-0.3, 9.98, LZ), (0.3, 9.98, LZ)), ((0.0, 9.98, LZ - 0.3), (0.0, 9.98, LZ + 0.3))):
        a.tube(p0, p1, 0.014, 0x254453, 'metal', sides=4)                                      # cardinal arms
    a.tube((0.0, 9.62, LZ), (0.0, 9.80, LZ), 0.07, 0x254453, 'metal', sides=6, top=0.03)


def porthole(a, zc, sg, near):
    """High round light in a gable; sg is the way it faces along z."""
    pts = lambda r, k: [(r*cos(tau*i/8), 6.2 + r*sin(tau*i/8), zc + sg*k) for i in range(8)]
    back = (0.0, 6.2, zc - sg)
    cap(a, pts(0.40, 0.02), back, GLASS if sg*zc > 0 else (0x4F7384, 'lit'))
    if near:
        i0, o0, o1 = pts(0.38, 0.05), pts(0.52, 0.05), pts(0.52, 0.0)
        for k in range(8):
            j = (k + 1) % 8
            out(a, [i0[k], i0[j], o0[j], o0[k]], back, *(QUOIN if sg*zc > 0 else TRIM))
            out(a, [o0[k], o0[j], o1[j], o1[k]], (0.0, 6.2, zc), *(QUOIN if sg*zc > 0 else TRIM))


def front(a, lod):
    near, far = lod == 0, lod == 2
    # double gates folded back flat against the wall
    for s in (-1, 1):
        x0, x1 = sorted((s*2.27, s*4.47))
        box(a, x0, x1, 0.06, 3.58, ZO, ZO + 0.07, GATE, skip='z')
        if not near:
            continue
        zf = ZO + 0.07
        G = lambda x, y: (s*x, y, zf)
        frame(a, [G(2.34, 0.13), G(4.40, 0.13), G(4.40, 3.51), G(2.34, 3.51)], (0.0, 0.0, 1.0), 0.14, 0.03, GATE)
        bar(a, G(2.41, 1.85), G(4.33, 1.85), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), 0.14, 0.03, GATE)
        bar(a, G(2.47, 0.26), G(4.27, 1.72), cross((0.0, 0.0, 1.0), sub(G(4.27, 1.72), G(2.47, 0.26))), (0.0, 0.0, 1.0), 0.11, 0.024, GATE)
        bar(a, G(2.47, 1.98), G(4.27, 3.38), cross((0.0, 0.0, 1.0), sub(G(4.27, 3.38), G(2.47, 1.98))), (0.0, 0.0, 1.0), 0.11, 0.024, GATE)
        for y in (0.45, 1.85, 3.25):                                                           # navy strap hinges at the jamb
            hx0, hx1 = sorted((s*2.20, s*3.05))
            box(a, hx0, hx1, y - 0.045, y + 0.045, zf, zf + 0.05, NAVY, skip='z')
        hx0, hx1 = sorted((s*4.22, s*4.30))
        box(a, hx0, hx1, 1.55, 2.15, zf, zf + 0.06, NAVY, skip='z')                             # drop bolt
    if far:
        return
    box(a, -2.6, 2.6, 3.60, 3.98, ZO, ZO + 0.06, QUOIN, skip='z')                               # dressed lintel
    porthole(a, ZO, 1, near)
    porthole(a, -ZO, -1, near)
    porthole(a, ZI, -1, near)
    porthole(a, -ZI, 1, near)
    if not near:
        return
    for s in (-1, 1):                                                                          # lamps over the gates, clear of the sign
        box(a, s*3.0 - 0.16, s*3.0 + 0.16, 4.10, 4.22, ZO, ZO + 0.18, NAVY, skip='z')
        box(a, s*3.0 - 0.10, s*3.0 + 0.10, 4.05, 4.10, ZO + 0.03, ZO + 0.15, AMBER, skip='Y')


def dressing(a):
    """Near level only: quoins, life rings, roof timbers and the kit that hangs above head height."""
    # dressed quoins: long and short work up every corner
    for sx in (-1, 1):
        for sz in (-1, 1):
            for k in range(8):
                y0 = 0.3 + 0.5125*k
                L = 0.60 if k % 2 == 0 else 0.35
                x0, x1 = sorted((sx*XO, sx*(XO + 0.025)))
                z0, z1 = sorted((sz*ZO, sz*(ZO - L)))
                box(a, x0, x1, y0 + 0.012, y0 + 0.50, z0, z1, QUOIN, skip='x' if sx > 0 else 'X')
                if sz < 0:
                    xa, xb = sorted((sx*(XO + 0.025), sx*(XO - (0.95 - L))))
                    box(a, xa, xb, y0 + 0.012, y0 + 0.50, -ZO - 0.025, -ZO, QUOIN, skip='Z')
    # orange life rings on boards outside both side walls, near the gateway
    Z, Y = (0.0, 0.0, 1.0), (0.0, 1.0, 0.0)
    for s in (-1, 1):
        x0, x1 = sorted((s*XO, s*(XO + 0.03)))
        box(a, x0, x1, 1.33, 2.17, 4.28, 5.12, PINE_D, skip='x' if s > 0 else 'X')
        hoop(a, (s*(XO + 0.095), 1.75, 4.70), Z, Y, 0.28, 0.065, 10, 5, ORANGE)
        for dz, dy in ((0.28, 0.0), (-0.28, 0.0), (0.0, 0.28), (0.0, -0.28)):                   # cream grab bands
            a.box((s*(XO + 0.095), 1.75 + dy, 4.70 + dz), (0.15, 0.15, 0.15), 0xF4EFE2, 'matte')
    # roof timbers: rafters, purlins, ridge board, tie beams and king posts
    for s in (-1, 1):
        n = (-s*(RIDGE - EAVE), -XO, 0.0)
        d = (-s*XO, RIDGE - EAVE, 0.0)
        for i in range(10):
            z = -5.4 + 1.2*i
            bar(a, (s*XI, ry(XI), z), (s*0.05, ry(0.05), z), (0.0, 0.0, 1.0), n, 0.07, 0.13, PINE)
        bar(a, (s*2.2, ry(2.2), -ZI), (s*2.2, ry(2.2), ZI), d, n, 0.10, 0.17, PINE_D)
    box(a, -0.04, 0.04, 7.18, 7.40, -ZI, ZI, PINE_D, skip='Y')
    for z in (-4.8, -2.4, 0.0, 2.4, 4.8):
        box(a, -XI, XI, 4.50, 4.68, z - 0.06, z + 0.06, PINE, skip='xX')
        box(a, -0.05, 0.05, 4.68, 7.18, z - 0.05, z + 0.05, PINE, skip='yY')
    # block and tackle hanging from the front tie beam, above head height
    a.tube((1.2, 4.50, 4.8), (1.2, 3.74, 4.8), 0.012, 0xE4D7B6, 'matte', sides=4, cap=False)
    a.tube((1.2, 3.61, 4.74), (1.2, 3.61, 4.86), 0.13, 0x254453, 'metal', sides=8)
    a.tube((1.2, 3.50, 4.8), (1.2, 3.34, 4.8), 0.03, 'accent', 'paint', sides=5, top=0.012)
    # hand winch high on the back wall
    a.tube((-0.5, 3.80, -5.36), (0.5, 3.80, -5.36), 0.20, 0x254453, 'metal', sides=10, cap=False)
    a.tube((-0.3, 3.80, -5.36), (0.3, 3.80, -5.36), 0.23, 0xB7C8CD, 'metal', sides=10)
    for x in (-0.52, 0.48):
        a.tube((x, 3.80, -5.36), (x + 0.04, 3.80, -5.36), 0.30, 0x254453, 'metal', sides=10)
    for x in (-0.66, 0.58):
        box(a, x, x + 0.08, 3.55, 4.05, -ZI, -5.30, NAVY, skip='z')
    a.box((0.72, 3.80, -5.36), (0.05, 0.34, 0.05), 'accent', 'paint')
    a.tube((0.74, 3.95, -5.36), (0.90, 3.95, -5.36), 0.025, 0x1D232B, 'rubber', sides=5)
    # amber lamps on the side walls and a framed chart and notice board on the back wall
    for s in (-1, 1):
        for z in (-1.6, 1.6):
            x0, x1 = sorted((s*XI, s*(XI - 0.06)))
            box(a, x0, x1, 3.36, 3.56, z - 0.11, z + 0.11, AMBER, skip=('X' if s > 0 else 'x') + 'Y')
            box(a, x0, x1, 3.56, 3.60, z - 0.14, z + 0.14, NAVY, skip='X' if s > 0 else 'x')
    zb = -ZI + 0.025
    out(a, [(-1.6, 1.3, zb), (0.2, 1.3, zb), (0.2, 2.7, zb), (-1.6, 2.7, zb)], (0.0, 2.0, -9.0), 0xDDD9C3, 'matte')      # chart
    out(a, [(0.2, 1.3, zb), (1.6, 1.3, zb), (1.6, 2.7, zb), (0.2, 2.7, zb)], (0.0, 2.0, -9.0), 0xAD7052, 'matte')       # cork
    frame(a, [(-1.6, 1.3, -ZI), (1.6, 1.3, -ZI), (1.6, 2.7, -ZI), (-1.6, 2.7, -ZI)], (0.0, 0.0, 1.0), 0.07, 0.05, (0x714433, 'matte'))
    bar(a, (0.2, 1.335, -ZI), (0.2, 2.665, -ZI), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), 0.05, 0.05, (0x714433, 'matte'))
    for x0, y0, w, h, col in ((0.40, 1.55, 0.30, 0.40, 0xF4EFE2), (0.85, 1.90, 0.42, 0.30, 0xE4D7B6), (1.05, 1.45, 0.26, 0.34, 'accent'),
                              (0.45, 2.15, 0.34, 0.36, 0xF4EFE2), (-1.25, 1.70, 0.55, 0.50, 0xA9C4BE), (-0.55, 2.05, 0.40, 0.34, 0xA9C4BE)):
        box(a, x0, x0 + w, y0, y0 + h, zb, zb + 0.016, (col, 'matte'), skip='z')


def watchhouse(a, lod):
    a.part('body', (0.0, 0.0, 0.0))
    walls(a, lod)
    roof(a, lod)
    front(a, lod)
    if lod == 0:
        dressing(a)


def create(a):
    for lod in (0, 1, 2):
        a.asset('watchhouse', lod)
        watchhouse(a, lod)
