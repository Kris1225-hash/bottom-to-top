"""Bottom to Top · group 46 · Ferry memorabilia: halfmodel, helmwheel, ferrybill, highseat, brassdart. One 'body' each, two levels.

halfmodel  pivot centre back, face +Z; x +-1.215, y +-0.53, z 0..0.14: layered timber and brass frame, teal board with a
           chart-ink sea, and the half-hull of a little steam car ferry (bow to the right) standing up to 0.11 off it
helmwheel  pivot centre back, face +Z; diameter 0.94 over the grips, z 0..0.17: eight spokes and grips, open between
ferrybill  pivot centre back, face +Z; x +-0.43, y -0.61..0.61, z 0..0.065
           USABLE  flat warm ivory rectangle: centre (0, -0.14, 0.030), 0.68 wide x 0.72 high (x +-0.34, y -0.50..0.22)
           the raised faded orange stripe is above it, y 0.26..0.36
highseat   pivot centre on the floor; 0.45 x 0.45, top of the pad y 0.755; foot ring at y 0.25
brassdart  tip at (0,0,0), flying along +Z, tail at z -0.151; barrel radius 0.0045, flights to radius 0.019.
           Only the flights use a colour channel ('paint'); everything else is a fixed colour.
"""
from math import cos, sin, tau, pi, sqrt

OAK, OAK_D, CARAMEL, WALNUT = (0x643D2B, 'matte'), (0x4A2E20, 'matte'), (0xA96935, 'matte'), (0x5A3A28, 'paint')
BRASS, INK, IVORY, ORANGE, TEAL, SEA = (0xC9A24A, 'metal'), (0x14181C, 'matte'), (0xF1E6CB, 'matte'), (0xD9814A, 'paint'), (0x1F5A5E, 'paint'), (0x1B3A44, 'paint')
CREAM, RED, IRON = (0xEADBBD, 'paint'), (0x7A2A26, 'matte'), (0x2A2F33, 'metal')
USABLE = (0.0, -0.14, 0.030)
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


def lath(a, p0, p1, side, up, w, h, key):
    """Moulding strip from p0 to p1 on a surface: its face and both edges, no ends."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]]):
        out(a, f, c, *key)


def turn(a, cx, cz, prof, n, tones, bottom=None):
    """Body of revolution about a vertical axis; r = 0 closes to a point; a flat band (equal y) looks upward."""
    def ring(y, r):
        return [(cx + r*cos(tau*k/n), y, cz + r*sin(tau*k/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q = ring(y0, r0), ring(y1, r1)
        c = (cx, y0 - 1.0, cz) if y0 == y1 else (cx, (y0 + y1)/2, cz)
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    if bottom:
        cap(a, ring(*prof[0]), (cx, prof[1][0], cz), bottom)


def spin(a, cx, cy, prof, n, tones, phase=0.0):
    """Body of revolution about an axis parallel to Z through (cx, cy). prof is [(z, r)]; r = 0 closes to a point.
    A flat band (equal z) is a step: it looks onward along the profile where the radius shrinks, back where it grows."""
    def ring(z, r):
        return [(cx + r*cos(tau*(k + phase)/n), cy + r*sin(tau*(k + phase)/n), z) for k in range(n)]
    onward = 1.0 if prof[-1][0] > prof[0][0] else -1.0
    for i in range(len(prof) - 1):
        (z0, r0), (z1, r1) = prof[i], prof[i + 1]
        p, q, c = ring(z0, r0), ring(z1, r1), (cx, cy, (z0 + z1)/2)
        if z0 == z1:
            c = (cx, cy, z0 - (onward if r1 < r0 else -onward))
        for k in range(n):
            j = (k + 1) % n
            if r0 == 0:
                out(a, [p[0], q[k], q[j]], c, *tones[i])
            elif r1 == 0:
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
# halfmodel
# ----------------------------------------------------------------------------
#          x      keel   sheer  half-breadth
FERRY = [(-0.95, -0.20, -0.02, 0.000),
         (-0.86, -0.27, -0.05, 0.060),
         (-0.62, -0.31, -0.07, 0.100),
         (-0.25, -0.32, -0.08, 0.110),
         (0.20, -0.32, -0.08, 0.110),
         (0.55, -0.31, -0.06, 0.095),
         (0.80, -0.28, -0.02, 0.060),
         (0.95, -0.17, 0.03, 0.000)]


def halfmodel(a, lod):
    near = lod == 0
    zb = 0.03                                                                                   # face of the board
    # teal board with a darker chart-ink sea along the foot
    for y0, y1, key in ((-0.44, -0.24, SEA), (-0.24, 0.44, TEAL)):
        out(a, [(-1.13, y0, zb), (1.13, y0, zb), (1.13, y1, zb), (-1.13, y1, zb)], (0.0, 0.0, -1.0), *key)
    # layered frame: dark outer moulding, caramel inner step, brass slip
    for x0, x1, y0, y1 in ((-1.215, -1.115, -0.53, 0.53), (1.115, 1.215, -0.53, 0.53), (-1.115, 1.115, 0.43, 0.53), (-1.115, 1.115, -0.53, -0.43)):
        box(a, x0, x1, y0, y1, 0.0, 0.10, OAK, skip='z')
    if near:
        for xa, xb, ya, yb in ((-1.10, 1.10, 0.415, 0.415), (-1.10, 1.10, -0.415, -0.415), (-1.10, -1.10, -0.43, 0.43), (1.10, 1.10, -0.43, 0.43)):
            lath(a, (xa, ya, zb), (xb, yb, zb), Y if ya == yb else X, Z, 0.05, 0.045, CARAMEL)
        for xa, xb, ya, yb in ((-1.07, 1.07, 0.385, 0.385), (-1.07, 1.07, -0.385, -0.385), (-1.07, -1.07, -0.40, 0.40), (1.07, 1.07, -0.40, 0.40)):
            lath(a, (xa, ya, zb), (xb, yb, zb), Y if ya == yb else X, Z, 0.014, 0.022, BRASS)
        box(a, -0.20, 0.20, -0.515, -0.445, 0.10, 0.108, BRASS, skip='z')                          # blank brass plate on the bottom rail
        for sx in (-1, 1):
            for sy in (-1, 1):
                spin(a, sx*1.165, sy*0.48, [(0.10, 0.022), (0.112, 0.018), (0.112, 0.0)], 6, [BRASS, BRASS])
    # the half-hull, standing off the board: ink below the waterline, faded orange topsides, cream sheer strake
    sts = FERRY if near else [FERRY[i] for i in (0, 1, 3, 5, 7)]
    rings = []
    for x, yk, yd, b in sts:
        h = yd - yk
        rings.append([(x, yk, zb), (x, yk + 0.30*h, zb + 0.78*b), (x, yk + 0.66*h, zb + 0.97*b), (x, yd, zb + b), (x, yd, zb)])
    tones = [(0x1B2A33, 'paint'), ORANGE, CREAM, (0xB98F5E, 'matte')]
    for i in range(len(rings) - 1):
        ref = ((sts[i][0] + sts[i + 1][0])/2, -0.20, zb)
        for j in range(4):
            q = [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]]
            if q[0] == q[1]:                                                                    # zero breadth at the end station: a triangle, not a quad
                q = q[1:]
            elif q[2] == q[3]:
                q = q[:3]
            out(a, q, ref, *tones[j])
    dk = -0.08                                                                                   # the car deck amidships
    # deckhouse and bridge forward, with tiny black windows; steeply raked funnel aft of them
    box(a, 0.10, 0.52, dk, dk + 0.15, zb, zb + 0.075, CREAM, skip='zy')
    box(a, 0.18, 0.46, dk + 0.15, dk + 0.27, zb, zb + 0.06, CREAM, skip='zy')
    fun = [(-0.10, dk), (0.04, dk), (-0.10, dk + 0.36), (-0.24, dk + 0.36)]                          # raked hard aft
    band = [(-0.062 - 0.14, dk + 0.27), (-0.062, dk + 0.27)]
    zf = zb + 0.06
    for q, key in (([fun[0], fun[1], band[1], band[0]], ORANGE), ([band[0], band[1], fun[2], fun[3]], INK)):
        out(a, [(x, y, zf) for x, y in q], (0.0, 0.1, zb), *key)
    for p, q, key in ((fun[1], band[1], ORANGE), (band[1], fun[2], INK), (fun[0], band[0], ORANGE), (band[0], fun[3], INK), (fun[3], fun[2], INK)):
        out(a, [(p[0], p[1], zb), (q[0], q[1], zb), (q[0], q[1], zf), (p[0], p[1], zf)], (-0.10, dk + 0.18, zb + 0.03), *key)
    # two cars on the deck aft, and the bow ramp raised
    for x, col in ((-0.62, 0x8E2F3A), (-0.38, 0x2F6FD6)):
        box(a, x - 0.09, x + 0.09, dk, dk + 0.05, zb, zb + 0.05, (col, 'paint'), skip='zy')
        box(a, x - 0.05, x + 0.04, dk + 0.05, dk + 0.09, zb, zb + 0.045, (col, 'paint'), skip='zy')
    out(a, [(0.80, -0.02, zb + 0.055), (0.95, 0.03, zb + 0.02), (1.02, 0.20, zb + 0.02), (0.88, 0.16, zb + 0.055)], (0.9, 0.1, -1.0), *IVORY)
    if not near:
        return
    out(a, [(0.80, -0.02, zb), (0.80, -0.02, zb + 0.055), (0.88, 0.16, zb + 0.055), (0.88, 0.16, zb)], (1.0, 0.1, zb + 0.03), *IVORY)
    for i in range(5):                                                                            # windows
        x = 0.14 + 0.075*i
        box(a, x, x + 0.04, dk + 0.07, dk + 0.115, zb + 0.075, zb + 0.081, INK, skip='z')
    for i in range(3):
        x = 0.21 + 0.085*i
        box(a, x, x + 0.05, dk + 0.185, dk + 0.235, zb + 0.06, zb + 0.066, INK, skip='z')
    def breadth(x):
        for i in range(len(FERRY) - 1):
            if FERRY[i][0] <= x <= FERRY[i + 1][0]:
                f = (x - FERRY[i][0])/(FERRY[i + 1][0] - FERRY[i][0])
                return FERRY[i][3] + (FERRY[i + 1][3] - FERRY[i][3])*f
        return 0.0
    for i in range(7):                                                                            # portholes along the topsides, just proud of the hull
        x = -0.70 + 0.21*i
        zp = zb + breadth(x) + 0.006
        cap(a, [(x + 0.018*cos(tau*k/6), -0.150 + 0.018*sin(tau*k/6), zp) for k in range(6)], (x, -0.150, 0.0), INK)
    a.tube((0.32, dk + 0.27, zb + 0.03), (0.285, dk + 0.44, zb + 0.03), 0.008, 0x4A2E20, 'matte', sides=4)    # mast, raked with the funnel
    a.tube((-0.82, dk - 0.0, zb + 0.03), (-0.84, dk + 0.20, zb + 0.03), 0.006, 0x4A2E20, 'matte', sides=4)   # ensign staff, no flag
    lath(a, (-0.86, -0.045, zb + 0.062), (0.06, -0.075, zb + 0.108), Y, Z, 0.012, 0.006, IVORY)                # rail along the car deck
    for x in (-0.31, -0.19):                                                                       # lifeboat in davits abaft the funnel
        a.tube((x, dk, zb + 0.07), (x, dk + 0.20, zb + 0.07), 0.006, 0x4A2E20, 'matte', sides=3, cap=False)
    box(a, -0.33, -0.17, dk + 0.15, dk + 0.19, zb + 0.045, zb + 0.095, IVORY)
    for i in range(6):                                                                            # a few pale wave crests in the sea
        x = -1.0 + 0.36*i + 0.05*(i % 2)
        lath(a, (x, -0.345 - 0.03*(i % 2), zb), (x + 0.16, -0.345 - 0.03*(i % 2), zb), Y, Z, 0.012, 0.006, (0x5E8A8C, 'paint'))


# ----------------------------------------------------------------------------
# helmwheel
# ----------------------------------------------------------------------------
def helmwheel(a, lod):
    near = lod == 0
    zc = 0.085                                                                                   # mid-plane of the wheel
    # iron boss holding it off the wall, timber nave, brass hub cap
    if near:
        spin(a, 0.0, 0.0, [(0.0, 0.05), (0.05, 0.05), (0.05, 0.085), (0.062, 0.095), (0.108, 0.095), (0.12, 0.085), (0.12, 0.06),
                           (0.135, 0.055), (0.158, 0.035), (0.17, 0.0)], 10,
             [IRON, IRON, CARAMEL, CARAMEL, CARAMEL, CARAMEL, BRASS, BRASS, BRASS])
    else:
        spin(a, 0.0, 0.0, [(0.0, 0.05), (0.05, 0.09), (0.12, 0.09), (0.17, 0.0)], 6, [IRON, CARAMEL, BRASS])
    # the rim: timber felloes with a brass band inside and out
    if near:
        n, r0, r1, z0, z1 = 24, 0.268, 0.332, zc - 0.022, zc + 0.022
        P = lambda r, k, z: (r*cos(tau*k/n), r*sin(tau*k/n), z)
        for k in range(n):
            m = (0.30*cos(tau*(k + 0.5)/n), 0.30*sin(tau*(k + 0.5)/n), zc)
            wood = CARAMEL if (k // 3) % 2 else (0x9A5E30, 'matte')                                 # eight felloes
            out(a, [P(r0, k, z1), P(r0, k + 1, z1), P(r1, k + 1, z1), P(r1, k, z1)], m, *wood)
            out(a, [P(r0, k, z0), P(r0, k + 1, z0), P(r1, k + 1, z0), P(r1, k, z0)], m, *wood)
            out(a, [P(r1, k, z0), P(r1, k + 1, z0), P(r1, k + 1, z1), P(r1, k, z1)], m, *BRASS)
            out(a, [P(r0, k, z0), P(r0, k + 1, z0), P(r0, k + 1, z1), P(r0, k, z1)], m, *BRASS)
    else:
        arc(a, (0.0, 0.0, zc), X, Y, 0.30, 0.03, 8, 3, CARAMEL)
    # eight spokes carried through the rim into turned grips
    for k in range(8):
        t = tau*k/8 + tau/16
        d = (cos(t), sin(t), 0.0)
        at = lambda r: (d[0]*r, d[1]*r, zc)
        if not near:
            a.tube(at(0.08), at(0.47), 0.02, 0x643D2B, 'matte', sides=3, cap=False)
            continue
        a.tube(at(0.09), at(0.150), 0.024, 0x643D2B, 'matte', sides=5, top=0.016, cap=False)          # turned spoke
        a.tube(at(0.150), at(0.275), 0.016, 0x643D2B, 'matte', sides=5, top=0.021, cap=False)
        a.tube(at(0.328), at(0.350), 0.024, 0xC9A24A, 'metal', sides=5, cap=False)                    # brass ferrule outside the rim
        a.tube(at(0.350), at(0.410), 0.014, 0x643D2B, 'matte', sides=5, top=0.025, cap=False)          # the grip swells
        a.tube(at(0.410), at(0.470), 0.025, 0x643D2B, 'matte', sides=5, top=0.011)                     # and tapers to its end


# ----------------------------------------------------------------------------
# ferrybill
# ----------------------------------------------------------------------------
def ferrybill(a, lod):
    near = lod == 0
    # the flat warm ivory rectangle for the lettering, and the raised faded orange stripe above it
    box(a, -0.34, 0.34, -0.50, 0.22, 0.0, 0.030, IVORY, skip='z')
    box(a, -0.34, 0.34, 0.26, 0.36, 0.0, 0.045, ORANGE, skip='z')
    out(a, [(-0.36, -0.54, 0.02), (0.36, -0.54, 0.02), (0.36, 0.40, 0.02), (-0.36, 0.40, 0.02)], (0.0, 0.0, -1.0), 0xD8CFB4, 'matte')   # mount
    # wooden frame
    for x0, x1, y0, y1 in ((-0.43, -0.36, -0.61, 0.47), (0.36, 0.43, -0.61, 0.47), (-0.36, 0.36, 0.40, 0.47), (-0.36, 0.36, -0.61, -0.54)):
        box(a, x0, x1, y0, y1, 0.0, 0.05, OAK, skip='z')
    # brass crest on the top rail
    if near:
        spin(a, 0.0, 0.535, [(0.0, 0.075), (0.05, 0.075), (0.058, 0.062), (0.058, 0.04), (0.065, 0.0)], 10, [BRASS, BRASS, BRASS, (0xD9B45A, 'metal')])
        for s in (-1, 1):                                                                         # wings along the top rail, ending in bosses
            lath(a, (s*0.07, 0.435, 0.05), (s*0.26, 0.435, 0.05), Y, Z, 0.035, 0.012, BRASS)
            spin(a, s*0.28, 0.435, [(0.05, 0.028), (0.062, 0.02), (0.062, 0.0)], 6, [BRASS, BRASS])
        for xa, xb, ya, yb in ((-0.35, 0.35, 0.39, 0.39), (-0.35, 0.35, -0.53, -0.53), (-0.35, -0.35, -0.54, 0.40), (0.35, 0.35, -0.54, 0.40)):
            lath(a, (xa, ya, 0.02), (xb, yb, 0.02), Y if ya == yb else X, Z, 0.016, 0.02, BRASS)        # brass slip inside the frame
    else:
        box(a, -0.09, 0.09, 0.45, 0.61, 0.0, 0.055, BRASS, skip='z')


# ----------------------------------------------------------------------------
# highseat
# ----------------------------------------------------------------------------
def highseat(a, lod):
    near = lod == 0
    n = 10 if near else 6
    # timber seat with a buttoned red pad
    if near:
        turn(a, 0.0, 0.0, [(0.665, 0.15), (0.68, 0.19), (0.705, 0.19), (0.705, 0.175), (0.735, 0.17), (0.752, 0.12), (0.755, 0.03), (0.748, 0.0)], n,
             [OAK_D, OAK, OAK, RED, RED, (0x8A322C, 'matte'), BRASS], bottom=OAK_D)
    else:
        turn(a, 0.0, 0.0, [(0.665, 0.16), (0.705, 0.19), (0.75, 0.15), (0.755, 0.0)], n, [OAK, RED, RED], bottom=OAK_D)
    # four splayed turned legs and the foot ring
    for k in range(4):
        t = tau*k/4 + tau/8
        d = (cos(t), sin(t))
        at = lambda r, y: (d[0]*r, y, d[1]*r)
        if not near:
            a.tube(at(0.12, 0.67), at(0.205, 0.0), 0.022, 0x4A2E20, 'matte', sides=3, cap=False)
            continue
        a.tube(at(0.120, 0.67), at(0.150, 0.43), 0.024, 0x4A2E20, 'matte', sides=6, top=0.017, cap=False)
        a.tube(at(0.150, 0.43), at(0.1625, 0.33), 0.017, 0x4A2E20, 'matte', sides=6, top=0.026, cap=False)   # turned swelling above the ring
        a.tube(at(0.1625, 0.33), at(0.180, 0.19), 0.026, 0x4A2E20, 'matte', sides=6, top=0.019, cap=False)
        a.tube(at(0.180, 0.19), at(0.204, 0.0), 0.019, 0x4A2E20, 'matte', sides=6, top=0.015)
    arc(a, (0.0, 0.25, 0.0), X, Z, 0.172, 0.011, 12 if near else 6, 4 if near else 3, BRASS)


# ----------------------------------------------------------------------------
# brassdart
# ----------------------------------------------------------------------------
def brassdart(a, lod):
    near = lod == 0
    STEEL, NICKEL, GROOVE = (0xB7C8CD, 'metal'), (0x5F6B6B, 'metal'), (0x14181C, 'matte')
    n = 8 if near else 4
    prof, tones = [(0.0, 0.0), (-0.026, 0.0014), (-0.029, 0.0045)], [STEEL, BRASS]
    if near:
        z = -0.029
        for g in range(3):                                                                        # brass lands and three black grooves
            prof += [(z - 0.008, 0.0045), (z - 0.009, 0.0036), (z - 0.012, 0.0036), (z - 0.013, 0.0045)]
            tones += [BRASS, GROOVE, GROOVE, GROOVE]
            z -= 0.013
        prof += [(-0.076, 0.0045), (-0.080, 0.0025), (-0.104, 0.0022), (-0.151, 0.0)]
        tones += [BRASS, BRASS, NICKEL, GROOVE]                                                    # nickel shaft, dark stem carrying the flights
    else:
        prof += [(-0.046, 0.0045), (-0.052, 0.0045), (-0.076, 0.0045), (-0.080, 0.0025), (-0.104, 0.0022), (-0.151, 0.0)]
        tones += [BRASS, GROOVE, BRASS, BRASS, NICKEL, GROOVE]
    spin(a, 0.0, 0.0, prof, n, tones)
    # four kite-shaped flights: live paint with a cream flash on the trailing half, each drawn as two faces 0.6 mm apart
    for k in range(4):
        t = tau*k/4 + tau/8
        d, s = (cos(t), sin(t), 0.0), (-sin(t), cos(t), 0.0)
        for e in (1, -1):
            o = (s[0]*0.0003*e, s[1]*0.0003*e, 0.0)
            F = add(add(o, d, 0.0015), Z, -0.104)
            T = add(add(o, d, 0.019), Z, -0.136)
            R = add(add(o, d, 0.0015), Z, -0.128)
            K = add(add(o, d, 0.0015), Z, -0.151)
            back = add(o, s, -e)
            if near:
                out(a, [F, T, R], back, 'paint', 'paint')
                out(a, [R, T, K], back, 0xF4EFE2, 'paint')
            else:
                out(a, [F, T, K], back, 'paint', 'paint')


def create(a):
    for name, build in (('halfmodel', halfmodel), ('helmwheel', helmwheel), ('ferrybill', ferrybill), ('highseat', highseat), ('brassdart', brassdart)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
