"""Bottom to Top · group 45 · Inn furnishings: publicbar, snug, greenlamp, dartcase. One part 'body' each, near and mid.

publicbar  x +-2.68, y 0..2.56, z -1.225..1.215; origin on the floor, customers towards +Z. Counter body z 0.56..1.10, top
           y 1.08 (slab z 0.46..1.20); gantry against the back wall, nothing of it forward of z -0.73.
           Clear to the floor for the barman: x -1..1, z -0.69..0.44.
           PLAQUE  blank chalky slate on the customer face: centre (2.24, 0.56, 1.146), 0.44 wide x 0.30 high, facing +Z
           LAMPS   four warm strips under the upper shelf: centres (-1.95, 2.12, -1.00), (-0.65, 2.12, -1.00),
                   (0.65, 2.12, -1.00), (1.95, 2.12, -1.00); each 1.10 long (x), 0.04 x 0.06, glowing downward
           three hand pulls at x 1.15, 1.37, 1.59; a font of four taps on a brass T-bar at x -1.85..-1.25
snug       x +-1.64, y 0..1.37, z -0.94..0.63; bench along the back, table at (-0.15, 0.05), stool at (0.95, 0.45)
greenlamp  pivot at the top of the ceiling rose (y 0); hangs to y -0.48; diameter 0.58.
           TOP LIGHT  bulb centre (0, -0.40, 0), radius 0.045; the glowing mouth of the shade is at y -0.46, radius 0.27
dartcase   pivot centre back on the wall; uses x +-0.79, y -0.42..0.54, z 0..0.17, facing +Z, wings folded out flat
           TARGET  dark green backing, front surface z 0.072, x +-0.30, y +-0.30 (clear inside +-0.28)
           SLATES  blank chalk slates, front surface z 0.162, each 0.38 wide x 0.50 high:
                   left centre (-0.57, 0.00, 0.162), right centre (+0.57, 0.00, 0.162)
"""
from math import cos, sin, tau, pi, sqrt

OAK, OAK_D, CARAMEL, GREEN = (0x643D2B, 'matte'), (0x4A2E20, 'matte'), (0xA96935, 'matte'), (0x1C4840, 'paint')
BRASS, INK, CREAM, RED, WALNUT = (0xC9A24A, 'metal'), (0x1D232B, 'matte'), (0xEADBBD, 'matte'), (0x7A2A26, 'matte'), (0x5A3A28, 'paint')
SLATE, WARM, IRON = (0x2E3432, 'matte'), (0xF6E2B0, 'lit'), (0x23282B, 'metal')
PLAQUE = (2.24, 0.56, 1.146)
LAMPS = ((-1.95, 2.12, -1.00), (-0.65, 2.12, -1.00), (0.65, 2.12, -1.00), (1.95, 2.12, -1.00))
SLATE_L, SLATE_R = (-0.57, 0.0, 0.162), (0.57, 0.0, 0.162)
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
    """Moulding strip from p0 to p1 on a surface: its face and both edges, no ends (they die into other trim)."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]]):
        out(a, f, c, *key)


def turn(a, cx, cz, prof, n, tones, bottom=None, ref=None):
    """Body of revolution about a vertical axis; r = 0 closes to a point; a flat band (equal y) looks upward.
    With ref every face looks away from that point instead (for the inside of a shade)."""
    def ring(y, r):
        return [(cx + r*cos(tau*k/n), y, cz + r*sin(tau*k/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q = ring(y0, r0), ring(y1, r1)
        c = ref or ((cx, y0 - 1.0, cz) if y0 == y1 else (cx, (y0 + y1)/2, cz))
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            elif r0 == 0:
                out(a, [p[0], q[k], q[j]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    if bottom:
        cap(a, ring(*prof[0]), (cx, prof[1][0], cz), bottom)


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


def slab(a, x0, x1, y0, y1, z0, z1, c, key, topkey=None):
    """Block with chamfered upright corners and a chamfered top edge, standing on y0 (no underside): 38 triangles."""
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


# ----------------------------------------------------------------------------
# publicbar
# ----------------------------------------------------------------------------
BOTTLES = (0x2E6B4A, 0xA8621E, 0x7FA6B0, 0x3A2418, 0x8E2F3A, 0xD9A441)


def bottle(a, x, y, z, h, r, col, near):
    """Unbranded bottle with a plain cream label band."""
    if not near:
        box(a, x - r, x + r, y, y + h*0.7, z - r, z + r, (col, 'paint'), skip='y')
        return
    k = (col, 'paint')
    turn(a, x, z, [(y, r), (y + 0.20*h, r), (y + 0.42*h, r), (y + 0.58*h, r), (y + 0.72*h, 0.40*r), (y + h, 0.36*r), (y + h, 0.0)], 5,
         [k, (0xEADBBD, 'matte'), k, k, k, (0xC9A24A, 'metal')])


def publicbar(a, lod):
    near = lod == 0
    # the oak counter across the whole front: panelled body, overhanging top, plinth
    box(a, -2.68, 2.68, 0.0, 1.03, 0.56, 1.10, OAK, skip='yY')
    box(a, -2.68, 2.68, 1.03, 1.08, 0.46, 1.20, CARAMEL)
    box(a, -2.68, 2.68, 0.0, 0.12, 1.10, 1.13, OAK_D, skip='yz')
    # brass footrail and turned ends
    a.tube((-2.50, 0.20, 1.185), (2.50, 0.20, 1.185), 0.022, 0xC9A24A, 'metal', sides=8 if near else 3)
    for s in (-1, 1):
        if near:
            turn(a, s*2.60, 1.15, [(0.0, 0.065), (0.10, 0.065), (0.14, 0.045), (0.50, 0.06), (0.86, 0.045), (0.92, 0.065), (1.03, 0.065)], 6,
                 [OAK_D, OAK_D, CARAMEL, CARAMEL, OAK_D, OAK_D])
        else:
            box(a, s*2.60 - 0.06, s*2.60 + 0.06, 0.0, 1.03, 1.09, 1.21, OAK_D, skip='yY')
    # the chalky blank plaque on the customer face
    box(a, 2.02, 2.46, 0.41, 0.71, 1.10, 1.146, SLATE, skip='z')
    # three hand pulls on the right, a font of four taps on the left: both clear of the barman in the middle
    for i, x in enumerate((1.15, 1.37, 1.59)):
        if not near:
            box(a, x - 0.04, x + 0.04, 1.08, 1.62, 0.56, 0.66, INK, skip='y')
            continue
        box(a, x - 0.06, x + 0.06, 1.08, 1.12, 0.55, 0.69, BRASS, skip='y')
        a.tube((x, 1.12, 0.62), (x, 1.32, 0.62), 0.024, 0xC9A24A, 'metal', sides=6, cap=False)
        a.tube((x, 1.30, 0.62), (x, 1.36, 0.615), 0.034, 0xC9A24A, 'metal', sides=6)                   # ferrule
        a.tube((x, 1.36, 0.615), (x, 1.68, 0.55), 0.030, (0x1D232B, 0x643D2B, 0x1D232B)[i], 'paint', sides=6, top=0.022)   # the pull itself
        a.tube((x, 1.68, 0.55), (x, 1.705, 0.545), 0.026, 0xC9A24A, 'metal', sides=6)
        a.tube((x, 1.24, 0.63), (x, 1.19, 0.80), 0.014, 0xC9A24A, 'metal', sides=4)                    # swan-neck spout over the counter
        a.tube((x, 1.19, 0.80), (x, 1.14, 0.80), 0.014, 0xC9A24A, 'metal', sides=4)
    if near:
        box(a, 1.05, 1.69, 1.08, 1.095, 0.72, 0.90, (0x7C8989, 'metal'), skip='y')                     # drip tray under the spouts
        for x in (-1.85, -1.25):
            a.tube((x, 1.08, 0.70), (x, 1.42, 0.70), 0.03, 0xC9A24A, 'metal', sides=6, cap=False)
            a.tube((x, 1.08, 0.70), (x, 1.10, 0.70), 0.05, 0xC9A24A, 'metal', sides=6)
        a.tube((-1.93, 1.42, 0.70), (-1.17, 1.42, 0.70), 0.036, 0xC9A24A, 'metal', sides=8)
        for i in range(4):
            x = -1.78 + 0.153*i
            a.tube((x, 1.40, 0.72), (x, 1.36, 0.80), 0.018, 0xC9A24A, 'metal', sides=4, cap=False)     # tap body
            a.tube((x, 1.36, 0.80), (x, 1.27, 0.80), 0.014, 0xC9A24A, 'metal', sides=4)                # nozzle
            a.tube((x, 1.44, 0.74), (x, 1.56, 0.70), 0.022, (0x8E2F3A, 0xEADBBD, 0x1C4840, 0x213954)[i], 'paint', sides=5, top=0.03)   # paddle
        box(a, -1.95, -1.15, 1.08, 1.095, 0.74, 0.92, (0x7C8989, 'metal'), skip='y')
    else:
        box(a, -1.93, -1.17, 1.08, 1.46, 0.66, 0.74, BRASS, skip='y')
    if near:
        # panelled front: eight raised fields, the ninth bay taken by the plaque; a top rail and brackets to the footrail
        for i in range(9):
            x0 = -2.48 + 0.555*i
            if i != 8:
                box(a, x0 + 0.03, x0 + 0.525, 0.20, 0.90, 1.10, 1.12, CARAMEL, skip='z')
        lath(a, (-2.50, 0.96, 1.10), (2.50, 0.96, 1.10), Y, Z, 0.06, 0.025, OAK_D)
        for x in (-2.3, -1.15, 0.0, 1.15, 2.3):
            box(a, x - 0.015, x + 0.015, 0.185, 0.215, 1.10, 1.185, BRASS, skip='z')
        for xa, xb, ya, yb in ((2.00, 2.48, 0.39, 0.39), (2.00, 2.48, 0.73, 0.73), (2.00, 2.00, 0.39, 0.73), (2.48, 2.48, 0.39, 0.73)):
            lath(a, (xa, ya, 1.10), (xb, yb, 1.10), Y if ya == yb else X, Z, 0.04, 0.055, BRASS)        # brass frame round the plaque
        # two half-full glasses and a couple of mats on the customer side of the top
        for x, full in ((0.42, 0.6), (-0.55, 0.35)):
            turn(a, x, 1.02, [(1.08, 0.030), (1.08 + 0.14*full, 0.034), (1.22, 0.038), (1.22, 0.0)], 6,
                 [(0xB8741E, 'paint'), (0xD9E2DC, 'paint'), (0xD9E2DC, 'paint')])
        rbox(a, 0.42, 1.02, 0.10, 0.10, 1.08, 1.085, 0.3, CREAM)
        rbox(a, -0.20, 1.06, 0.10, 0.10, 1.08, 1.085, -0.4, CREAM)
    # ---- the gantry on the back wall ----
    box(a, -2.68, 2.68, 0.0, 2.56, -1.225, -1.20, GREEN, skip='z')
    box(a, -2.60, 2.60, 0.0, 0.92, -1.20, -0.76, OAK, skip='zy')
    box(a, -2.62, 2.62, 0.92, 0.96, -1.20, -0.73, CARAMEL, skip='z')
    for y in (1.36, 1.78, 2.14):
        box(a, -2.60, 2.60, y, y + 0.03, -1.20, -0.93, CARAMEL, skip='z')
    box(a, -2.66, 2.66, 2.40, 2.56, -1.20, -0.88, OAK, skip='z')
    for x in (-2.60, -1.30, 0.0, 1.30, 2.60):
        box(a, x - 0.03, x + 0.03, 0.96, 2.40, -1.20, -0.94, OAK_D, skip='zyY')
    for cx, cy, cz in LAMPS:                                                                      # warm strip lamps under the upper shelf
        box(a, cx - 0.55, cx + 0.55, cy - 0.02, cy + 0.02, cz - 0.03, cz + 0.03, WARM, skip='Y')
    bays = ((-2.57, -1.33), (-1.27, -0.03), (0.03, 1.27), (1.33, 2.57))
    # bottles: tall ones on the back counter in the outer bays, a shorter row on the first shelf in every bay
    n = 0
    for b in (0, 3):
        for i in range(5 if near else 2):
            x = bays[b][0] + 0.14 + (0.24 if near else 0.62)*i
            bottle(a, x, 0.96, -0.98 - 0.05*(i % 2), 0.30 + 0.03*(n % 3), 0.045, BOTTLES[(n*5 + b) % 6], near)
            n += 1
    for b in range(4):
        for i in range(3 if near else 1):
            x = bays[b][0] + 0.22 + 0.40*i
            bottle(a, x, 1.39, -1.05, 0.28 + 0.03*(n % 2), 0.042, BOTTLES[(n*5 + 1) % 6], near)
            n += 1
    # a vintage radio and four pewter mugs on the back counter in the middle bays; glasses on the second shelf
    box(a, -1.02, -0.42, 0.96, 1.28, -1.14, -0.90, WALNUT, skip='y')
    if near:
        cap(a, [(-0.57 + 0.07*cos(tau*k/8), 1.12 + 0.07*sin(tau*k/8), -0.888) for k in range(8)], (-0.57, 1.12, -2.0), CREAM)   # dial
        for y in (1.03, 1.09, 1.15, 1.21):
            lath(a, (-0.98, y, -0.90), (-0.70, y, -0.90), Y, Z, 0.03, 0.014, (0xD9B48A, 'matte'))    # speaker cloth bars
        for x in (-0.52, -0.62):
            a.tube((x, 1.00, -0.90), (x, 1.00, -0.875), 0.016, 0xC9A24A, 'metal', sides=5)           # knobs
        for i in range(4):
            x = 0.28 + 0.22*i
            turn(a, x, -0.98, [(0.96, 0.05), (1.07, 0.042), (1.07, 0.0)], 6, [(0x8E9A94, 'metal'), (0x5F6B6B, 'metal')])
            arc(a, (x + 0.045, 1.015, -0.98), X, Y, 0.03, 0.007, 4, 3, (0x8E9A94, 'metal'), -pi/2, pi/2)
        for b in range(4):
            for i in range(4):
                x = bays[b][0] + 0.20 + 0.28*i
                turn(a, x, -1.05, [(1.81, 0.036), (1.93, 0.030), (1.93, 0.0)], 5, [(0xD9E2DC, 'paint'), (0xC4D0CA, 'paint')])   # upturned glasses
    # two old speakers on the top shelf at the ends
    for s in (-1, 1):
        x0, x1 = sorted((s*2.50, s*2.18))
        box(a, x0, x1, 2.17, 2.39, -1.16, -0.95, INK, skip='y')
        if near:
            xm = (x0 + x1)/2
            a.tube((xm, 2.26, -0.95), (xm, 2.26, -0.938), 0.075, 0x4A525A, 'matte', sides=8)
            a.tube((xm + 0.09, 2.35, -0.95), (xm + 0.09, 2.35, -0.94), 0.025, 0x4A525A, 'matte', sides=6)
    if near:
        for i in range(6):                                                                        # cupboard doors in the back counter
            x0 = -2.52 + 0.85*i
            box(a, x0, x0 + 0.78, 0.10, 0.84, -0.76, -0.74, CARAMEL, skip='z')
            a.box((x0 + (0.70 if i % 2 == 0 else 0.08), 0.50, -0.735), (0.03, 0.08, 0.02), 0xC9A24A, 'metal')
        lath(a, (-2.66, 2.44, -0.88), (2.66, 2.44, -0.88), Y, Z, 0.03, 0.02, BRASS)                 # brass line on the cornice


# ----------------------------------------------------------------------------
# snug
# ----------------------------------------------------------------------------
def snug(a, lod):
    near = lod == 0
    # long upholstered bench against the back
    box(a, -1.64, 1.64, 0.0, 1.30, -0.94, -0.90, GREEN, skip='zy')
    box(a, -1.60, 1.60, 0.0, 0.30, -0.90, -0.44, OAK, skip='zy')
    box(a, -1.64, 1.64, 1.30, 1.37, -0.94, -0.82, OAK_D)
    for s in (-1, 1):                                                                             # bench ends with a rounded arm
        x0, x1 = sorted((s*1.60, s*1.64))
        box(a, x0, x1, 0.0, 0.70, -0.90, -0.38, OAK_D, skip='z')
        if near:
            a.tube((s*1.62, 0.70, -0.88), (s*1.62, 0.70, -0.38), 0.035, 0x4A2E20, 'matte', sides=6)
    if near:
        for i in range(3):
            x0 = -1.59 + 1.063*i
            slab(a, x0, x0 + 1.05, 0.30, 0.47, -0.90, -0.40, 0.03, RED, (0x8A322C, 'matte'))          # seat cushions
            box(a, x0 + 0.02, x0 + 1.03, 0.53, 1.18, -0.90, -0.81, RED, skip='z')                     # back cushions
            for k in range(2):                                                                    # deep buttons
                a.box((x0 + 0.35 + 0.35*k, 0.86, -0.805), (0.035, 0.035, 0.012), 0xC9A24A, 'metal')
        for i in range(22):                                                                       # brass tacks along the top rail
            x = -1.52 + 0.145*i
            zt = -0.885                                                                           # on the face of the rail
            for q in ([(x - 0.014, 1.24, zt), (x + 0.014, 1.24, zt)], [(x + 0.014, 1.24, zt), (x, 1.264, zt)], [(x, 1.264, zt), (x - 0.014, 1.24, zt)]):
                out(a, [q[0], q[1], (x, 1.248, zt + 0.015)], (x, 1.248, -0.95), *BRASS)
        box(a, -1.60, 1.60, 1.20, 1.30, -0.90, -0.885, OAK_D, skip='z')
    else:
        box(a, -1.59, 1.59, 0.30, 0.47, -0.90, -0.40, RED, skip='zy')
        box(a, -1.57, 1.57, 0.53, 1.18, -0.90, -0.81, RED, skip='z')
    # table on a cast pedestal, in front of the bench and left of centre
    tx, tz = -0.15, 0.05
    if near:
        slab(a, tx - 0.50, tx + 0.50, 0.70, 0.74, tz - 0.30, tz + 0.30, 0.02, CARAMEL)
        out(a, [(tx - 0.50, 0.70, tz - 0.30), (tx + 0.50, 0.70, tz - 0.30), (tx + 0.50, 0.70, tz + 0.30), (tx - 0.50, 0.70, tz + 0.30)], (tx, 1.0, tz), *OAK_D)
        turn(a, tx, tz, [(0.0, 0.20), (0.03, 0.20), (0.07, 0.06), (0.36, 0.045), (0.60, 0.06), (0.67, 0.13), (0.70, 0.15)], 8,
             [IRON, IRON, IRON, IRON, IRON, IRON])
        for k in range(3):
            t = tau*k/3 + 0.5
            a.beam((tx, 0.04, tz), (tx + 0.34*cos(t), 0.02, tz + 0.26*sin(t)), 0.05, 0x23282B, 'metal', depth=0.04)
    else:
        box(a, tx - 0.50, tx + 0.50, 0.70, 0.74, tz - 0.30, tz + 0.30, CARAMEL)
        box(a, tx - 0.06, tx + 0.06, 0.0, 0.70, tz - 0.06, tz + 0.06, IRON, skip='yY')
    # a separate low stool, to the right and forward
    sx, sz = 0.95, 0.45
    if near:
        turn(a, sx, sz, [(0.40, 0.15), (0.42, 0.17), (0.455, 0.17), (0.455, 0.155), (0.49, 0.15), (0.505, 0.11), (0.505, 0.0)], 8,
             [OAK, OAK, OAK, RED, RED, (0x8A322C, 'matte')], bottom=OAK_D)
        for k in range(3):
            t = tau*k/3 + 0.9
            a.tube((sx + 0.10*cos(t), 0.41, sz + 0.10*sin(t)), (sx + 0.17*cos(t), 0.0, sz + 0.17*sin(t)), 0.024, 0x643D2B, 'matte', sides=5, top=0.018)
        arc(a, (sx, 0.16, sz), X, Z, 0.14, 0.012, 6, 3, OAK_D)
    else:
        box(a, sx - 0.15, sx + 0.15, 0.40, 0.50, sz - 0.15, sz + 0.15, RED)
        for k in range(3):
            t = tau*k/3 + 0.9
            a.tube((sx + 0.10*cos(t), 0.41, sz + 0.10*sin(t)), (sx + 0.17*cos(t), 0.0, sz + 0.17*sin(t)), 0.024, 0x643D2B, 'matte', sides=3, cap=False)
    # on the table: two mugs, a dish, a hand of cards with the pack, a folded newspaper
    if not near:
        box(a, tx - 0.42, tx - 0.14, 0.74, 0.755, tz - 0.12, tz + 0.10, (0xD8D2C0, 'matte'), skip='y')
        box(a, tx + 0.22, tx + 0.30, 0.74, 0.85, tz - 0.16, tz - 0.08, (0x8E9A94, 'metal'), skip='y')
        return
    for mx, mz in ((tx + 0.26, tz - 0.12), (tx + 0.05, tz + 0.17)):
        turn(a, mx, mz, [(0.74, 0.042), (0.86, 0.036), (0.86, 0.030), (0.86, 0.0)], 6, [(0x8E9A94, 'metal'), (0x7C8989, 'metal'), (0x3A2418, 'matte')])
        arc(a, (mx + 0.038, 0.80, mz), X, Y, 0.032, 0.007, 4, 3, (0x8E9A94, 'metal'), -pi/2, pi/2)
    turn(a, tx + 0.36, tz + 0.14, [(0.74, 0.04), (0.765, 0.085), (0.765, 0.07), (0.765, 0.0)], 8,
         [CREAM, CREAM, (0xC78133, 'matte')])                                                      # dish of nuts, full to the rim
    rbox(a, tx - 0.28, tz - 0.01, 0.30, 0.21, 0.74, 0.752, 0.18, (0xD8D2C0, 'matte'))                 # folded newspaper, no print
    rbox(a, tx - 0.28, tz - 0.01, 0.30, 0.105, 0.752, 0.764, 0.18, (0xC9C2AE, 'matte'))
    rbox(a, tx - 0.02, tz - 0.20, 0.064, 0.09, 0.74, 0.757, -0.3, (0x213954, 'paint'))                # the pack
    for k in range(4):                                                                            # four cards laid in a row, not overlapping
        rbox(a, tx - 0.20 + 0.075*k, tz + 0.21 - 0.012*k, 0.058, 0.086, 0.74, 0.746, 0.25 - 0.17*k, (0xF4EFE2, 'matte') if k != 2 else (0x8E2F3A, 'paint'))


# ----------------------------------------------------------------------------
# greenlamp
# ----------------------------------------------------------------------------
def greenlamp(a, lod):
    near = lod == 0
    n = 14 if near else 8
    GLASSG, GLASSD = (0x1F6A4C, 'paint'), (0x17523B, 'paint')
    above = (0.0, 5.0, 0.0)                                                                     # inner faces of the shade look away from here: down into the room
    # brass ceiling rose and drop rod
    if near:
        turn(a, 0.0, 0.0, [(0.0, 0.065), (-0.012, 0.065), (-0.03, 0.04), (-0.05, 0.022)], n, [BRASS, BRASS, BRASS])
        a.tube((0.0, -0.05, 0.0), (0.0, -0.235, 0.0), 0.011, 0xC9A24A, 'metal', sides=5, cap=False)
        turn(a, 0.0, 0.0, [(-0.225, 0.02), (-0.24, 0.05), (-0.265, 0.062)], n, [BRASS, BRASS])       # gallery holding the shade
    else:
        turn(a, 0.0, 0.0, [(0.0, 0.065), (-0.05, 0.022)], n, [BRASS])
        a.tube((0.0, -0.05, 0.0), (0.0, -0.26, 0.0), 0.014, 0xC9A24A, 'metal', sides=3, cap=False)
    # green glass shade: outside, rolled rim, and the cream glow under it
    if near:
        turn(a, 0.0, 0.0, [(-0.26, 0.06), (-0.30, 0.14), (-0.40, 0.25), (-0.46, 0.29), (-0.48, 0.285)], n, [GLASSD, GLASSG, GLASSG, BRASS])
        turn(a, 0.0, 0.0, [(-0.48, 0.285), (-0.46, 0.27), (-0.40, 0.235), (-0.31, 0.13), (-0.28, 0.0)], n, [BRASS, WARM, WARM, WARM], ref=above)
        turn(a, 0.0, 0.0, [(-0.31, 0.022), (-0.36, 0.028), (-0.385, 0.045), (-0.42, 0.04), (-0.445, 0.0)], 8,
             [BRASS, (0xFFF3CF, 'lit'), (0xFFF3CF, 'lit'), (0xFFF3CF, 'lit')])                        # lampholder and bulb
    else:
        turn(a, 0.0, 0.0, [(-0.26, 0.06), (-0.46, 0.29), (-0.48, 0.285)], n, [GLASSG, BRASS])
        turn(a, 0.0, 0.0, [(-0.48, 0.285), (-0.30, 0.0)], n, [WARM], ref=above)


# ----------------------------------------------------------------------------
# dartcase
# ----------------------------------------------------------------------------
def dartcase(a, lod):
    near = lod == 0
    ref = (0.0, 0.0, 0.05)
    # the cabinet: a shallow walnut box with a dark green backing for the board at z 0.072
    out(a, [(-0.30, -0.30, 0.072), (0.30, -0.30, 0.072), (0.30, 0.30, 0.072), (-0.30, 0.30, 0.072)], (0.0, 0.0, -1.0), 0x16382E, 'matte')
    for x0, x1, y0, y1 in ((-0.33, -0.30, -0.33, 0.33), (0.30, 0.33, -0.33, 0.33), (-0.30, 0.30, 0.30, 0.33), (-0.30, 0.30, -0.33, -0.30)):
        box(a, x0, x1, y0, y1, 0.0, 0.13, WALNUT, skip='z')
    # the wings, folded right back so they lie flat either side with their chalk slates facing the room
    for s in (-1, 1):
        x0, x1 = sorted((s*0.335, s*0.79))
        box(a, x0, x1, -0.33, 0.33, 0.13, 0.155, WALNUT)
        sx0, sx1 = sorted((s*0.38, s*0.76))
        box(a, sx0, sx1, -0.25, 0.25, 0.155, 0.162, SLATE, skip='z')
        if not near:
            continue
        for xa, xb, ya, yb in ((sx0 - 0.015, sx1 + 0.015, -0.265, -0.265), (sx0 - 0.015, sx1 + 0.015, 0.265, 0.265),
                               (sx0 - 0.015, sx0 - 0.015, -0.28, 0.28), (sx1 + 0.015, sx1 + 0.015, -0.28, 0.28)):
            lath(a, (xa, ya, 0.155), (xb, yb, 0.155), Y if ya == yb else X, Z, 0.03, 0.012, (0x714433, 'matte'))   # slate frame, outside the slate
        for y in (-0.22, 0.22):
            a.box((s*0.333, y, 0.14), (0.03, 0.07, 0.03), 0xC9A24A, 'metal')                         # hinges
        a.box((s*0.775, 0.0, 0.16), (0.03, 0.06, 0.012), 0xC9A24A, 'metal')                          # clasp
        a.box((s*0.57, -0.305, 0.163), (0.30, 0.02, 0.014), 0x714433, 'matte')                       # chalk ledge
        a.box((s*0.57 + 0.06, -0.289, 0.163), (0.07, 0.012, 0.012), 0xF4EFE2, 'matte')               # a stick of chalk, loose on the ledge
    # cornice above and an apron below, standing on the wall
    box(a, -0.38, 0.38, 0.33, 0.39, 0.0, 0.15, WALNUT, skip='zy')
    box(a, -0.30, 0.30, -0.42, -0.33, 0.0, 0.10, WALNUT, skip='zY')
    if near:
        box(a, -0.40, 0.40, 0.39, 0.42, 0.0, 0.165, (0x4A2E20, 'paint'), skip='z')
        cr = [(-0.30, 0.42), (0.30, 0.42), (0.18, 0.50), (0.0, 0.54), (-0.18, 0.50)]                 # shaped crest
        f, b = [(x, y, 0.03) for x, y in cr], [(x, y, 0.0) for x, y in cr]
        cap(a, f, (0.0, 0.45, -1.0), WALNUT)
        for k in range(1, 5):
            out(a, [f[k], f[(k + 1) % 5], b[(k + 1) % 5], b[k]], (0.0, 0.45, 0.015), *WALNUT)
        a.tube((0.0, -0.375, 0.10), (0.0, -0.375, 0.112), 0.018, 0xC9A24A, 'metal', sides=6)          # brass knob on the apron drawer
        for x in (-0.20, -0.12, 0.12, 0.20):                                                       # spare-dart sockets either side of the knob
            a.tube((x, -0.375, 0.10), (x, -0.375, 0.106), 0.012, 0x1D232B, 'matte', sides=5)


def create(a):
    for name, build in (('publicbar', publicbar), ('snug', snug), ('greenlamp', greenlamp), ('dartcase', dartcase)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
