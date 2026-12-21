"""Bottom to Top · group 28 · working boats: pilotrib (body + outboard), coble, canbuoy.

Axes: +X starboard, +Y up, +Z forward. Origin at the centre of the waterline (y = 0). Live tints: 'paint' orange /
hull colour, 'trim' pale, 'accent' small contrasts, 'door' dark. Hulls, tubes and floats are closed skins with their
immersed undersides; details are solid boxes, bars and turned pieces standing on them.

pilotrib   z -3.40..3.40 (tubes), beam 2.52, keel -0.55, deck y 0.338, hard transom z -2.75
           helm hub (0, 1.411, -0.095), rim radius 0.172, top tilted 12 degrees towards the bow
           part 'outboard' pivot (0, 0.46, -2.83): cowling, leg, skeg and prop, reaching z -3.74 and y -0.86
coble      z -2.75..2.75, beam 1.94, open, transom stern
canbuoy    radius 0.61, top of the lifting eye y 2.23, lamp centre BUOY_LAMP
"""
from math import cos, sin, tau, sqrt, radians

GRAPHITE, ORANGE, CHALK, LAMP, STEEL, BLACK, DECK = 0x1E2C36, 0xDB5729, 0xE8E7CF, 0xF3C252, 0xB7C8CD, 0x101417, 0x6E7B80
ROPE, GLASS, TIMBER, VARNISH, WICKER, NET, ANTIFOUL = 0xD8D2BC, 0x9CC3CF, 0x8A6A48, 0xB07A3E, 0xB8935A, 0x1F4A4A, 0x3A2A28
HUB = (0.0, 1.411, -0.095)
OUTBOARD = (0.0, 0.46, -2.83)
BUOY_LAMP = (0.0, 1.98, 0.0)


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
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


def skin(a, rings, tone, first=None, last=None, caps=(True, True)):
    """Closed skin over rings that advance from one to the next; the winding is fixed once from the first band.
    tone(band, i) -> (colour, material); caps are fans to first / last (default the end ring's centre) and take
    tone(-1, i) / tone(-2, i)."""
    n = len(rings[0])
    cen = lambda ring: tuple(sum(p[i] for p in ring) / len(ring) for i in range(3))
    mid = cen(rings[0] + rings[1])
    q = (rings[0][0], rings[0][1], rings[1][1])
    flip = dot(cross(sub(q[1], q[0]), sub(q[2], q[0])), sub(cen(list(q)), mid)) < 0

    def tri(p, q, r, key):
        a.face([p, r, q] if flip else [p, q, r], *key)

    for l in range(len(rings) - 1):
        r0, r1 = rings[l], rings[l + 1]
        for i in range(n):
            j = (i + 1) % n
            tri(r0[i], r0[j], r1[j], tone(l, i))
            tri(r0[i], r1[j], r1[i], tone(l, i))
    for i in range(n):
        j = (i + 1) % n
        if caps[0]:
            tri(rings[0][j], rings[0][i], first or cen(rings[0]), tone(-1, i))
        if caps[1]:
            tri(rings[-1][i], rings[-1][j], last or cen(rings[-1]), tone(-2, i))


def path_rings(stations, n):
    """Round rings along a path of (x, y, z, radius), each square to the path; bearing 0 is inboard-ish, 90 degrees down."""
    rings = []
    for k, s in enumerate(stations):
        t = unit(sub(stations[min(k + 1, len(stations) - 1)][:3], stations[max(k - 1, 0)][:3]))
        u = unit(cross(t, (0.0, 1.0, 0.0)))
        v = cross(t, u)
        rings.append([tuple(s[i] + s[3]*(u[i]*cos(tau*j/n) + v[i]*sin(tau*j/n)) for i in range(3)) for j in range(n)])
    return rings


def loft_x(a, stations, tone, caps=(True, True)):
    """Skin between (x, profile) stations of (y, z) points; a shrunken end profile makes a chamfered end."""
    rings = [[(x, y, z) for y, z in prof] for x, prof in stations]
    n = len(rings[0])
    cen = lambda r: tuple(sum(p[i] for p in r) / len(r) for i in range(3))
    for l in range(len(rings) - 1):
        ref = cen(rings[l] + rings[l + 1])
        for i in range(n):
            j = (i + 1) % n
            out(a, [rings[l][i], rings[l][j], rings[l + 1][j], rings[l + 1][i]], ref, *tone(l, i))
    whole = cen([p for r in rings for p in r])
    for flag, l in ((caps[0], 0), (caps[1], len(rings) - 1)):
        if flag:
            r = rings[l]
            for k in range(1, n - 1):
                out(a, [r[0], r[k], r[k + 1]], whole, *tone(min(l, len(rings) - 2), -1))


def shrink(prof, f):
    cy, cz = sum(p[0] for p in prof) / len(prof), sum(p[1] for p in prof) / len(prof)
    return [(cy + (y - cy) * f, cz + (z - cz) * f) for y, z in prof]


def turn(a, prof, n, cols, cx=0.0, cz=0.0, top=None, bottom=None):
    """Turned form about a vertical axis: prof is (y, radius) from the bottom up, cols one key per band."""
    rings = [[(cx + r*cos(tau*(k + 0.5)/n), y, cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)] for y, r in prof]
    for l in range(len(prof) - 1):
        if cols[l]:
            for i in range(n):
                j = (i + 1) % n
                a.face([rings[l][j], rings[l][i], rings[l + 1][i], rings[l + 1][j]], *cols[l])
    for key, ring, up in ((top, rings[-1], True), (bottom, rings[0], False)):
        if key:
            c = (cx, ring[0][1], cz)
            for i in range(n):
                j = (i + 1) % n
                a.face([c, ring[j], ring[i]] if up else [c, ring[i], ring[j]], *key)


# ----------------------------------------------------------------------------
# pilotrib
# ----------------------------------------------------------------------------
#        z, keel y, chine x, chine y, hull top x, hull top y, deck edge x, deck y
HULL = [(-2.75, -0.40, 0.80, -0.20, 0.93, 0.10, 0.80, 0.338), (-1.50, -0.46, 0.82, -0.20, 0.94, 0.10, 0.80, 0.338),
        (0.00, -0.52, 0.80, -0.18, 0.94, 0.11, 0.80, 0.338), (1.20, -0.55, 0.70, -0.12, 0.90, 0.16, 0.76, 0.338),
        (1.85, -0.52, 0.56, -0.04, 0.80, 0.22, 0.66, 0.338), (1.92, -0.515, 0.54, -0.03, 0.78, 0.23, 0.64, 0.50),
        (2.60, -0.40, 0.30, 0.08, 0.52, 0.32, 0.36, 0.50), (3.02, -0.16, 0.10, 0.26, 0.22, 0.42, 0.12, 0.50)]
#        x, y, z, radius of the starboard tube from its tail cone to the centre of the bow
TUBE = [(0.99, 0.19, -3.40, 0.10), (0.99, 0.19, -3.12, 0.25), (0.99, 0.19, -2.95, 0.27), (0.99, 0.19, -2.00, 0.27),
        (0.99, 0.195, -1.00, 0.27), (0.99, 0.20, 0.00, 0.27), (0.97, 0.23, 1.00, 0.27), (0.90, 0.28, 1.80, 0.268),
        (0.74, 0.35, 2.45, 0.262), (0.50, 0.42, 2.88, 0.255), (0.24, 0.48, 3.09, 0.25), (0.0, 0.50, 3.15, 0.25)]
RINGS_AT = (-1.5, 0.5)                                                                         # raised chamfered rings round each tube


def rib_hull(a, lod):
    st = HULL if lod < 2 else [HULL[i] for i in (0, 2, 5, 7)]
    rings = [[(-xd, yd, z), (-xt, yt, z), (-xc, yc, z), (0.0, yk, z), (xc, yc, z), (xt, yt, z), (xd, yd, z)]
             for z, yk, xc, yc, xt, yt, xd, yd in st]

    def tone(l, i):
        if i in (2, 3):
            return ('door', 'paint')                                                           # antifouled bottom
        if i == 6:
            if 0 <= l < len(st) - 1 and st[l][7] != st[l + 1][7]:
                return (LAMP, 'paint')                                                         # yellow nosing on the step to the foredeck
            return (DECK, 'matte')                                                             # working deck
        return ('trim', 'paint')

    skin(a, rings, tone, last=(0.0, 0.44, 3.20))


def rib_tubes(a, lod):
    n = (10, 6, 4)[lod]
    half = list(TUBE)
    if lod == 0:
        for zr in RINGS_AT:                                                                    # splice a raised ring into the straight run
            k = max(i for i, s in enumerate(half) if s[2] < zr)
            x, y, _, r = half[k]
            half[k + 1:k + 1] = [(x, y, zr - 0.05, r), (x, y, zr - 0.03, r + 0.012), (x, y, zr + 0.03, r + 0.012), (x, y, zr + 0.05, r)]
    elif lod == 2:
        half = [half[i] for i in (0, 2, 7, 11)]
    path = half + [(-x, y, z, r) for x, y, z, r in reversed(half[:-1])]
    rings = path_rings(path, n)
    band = {10: (4, 5), 6: (2, 3), 4: (2,)}[n]                                                 # the facets that face outboard

    def tone(l, i):
        if l < 0:
            return ('door', 'rubber')
        fat = path[l][3] > 0.275 or path[l + 1][3] > 0.275
        if fat or i in band:
            return (BLACK, 'rubber')                                                           # broad protective band and the raised rings
        return ('paint', 'paint')

    skin(a, rings, tone)
    if lod > 0:
        return
    # grab lines: five grey patches along the upper outboard quarter of each tube, with a rope sagging between them
    for s in (-1, 1):
        pts = []
        for z in (-2.2, -1.2, -0.25, 0.75, 1.6):
            k = max(i for i, t in enumerate(TUBE) if t[2] <= z)
            f = (z - TUBE[k][2]) / (TUBE[k + 1][2] - TUBE[k][2])
            x, y, r = (TUBE[k][j] + (TUBE[k + 1][j] - TUBE[k][j]) * f for j in (0, 1, 3))
            p = (s*(x + 0.574*(r + 0.004)), y + 0.819*(r + 0.004), z)
            pts.append(p)
            a.box(p, (0.07, 0.03, 0.12), GRAPHITE, 'rubber')
        for p, q in zip(pts, pts[1:]):
            m = ((p[0] + q[0]) / 2 + s*0.035, (p[1] + q[1]) / 2 - 0.05, (p[2] + q[2]) / 2)
            a.beam(p, m, 0.018, ROPE, 'matte')
            a.beam(m, q, 0.018, ROPE, 'matte')
        # dark textile wear patch on the shoulder of the bow, and a lifting handle
        a.box((s*0.62, 0.66, 2.62), (0.20, 0.03, 0.30), GRAPHITE, 'rubber')
        a.beam((s*0.80, 0.56, 2.10), (s*0.72, 0.60, 2.36), 0.03, GRAPHITE, 'rubber')


def wheel(a, lod):
    """Helm: rim of radius 0.172 about HUB, three spokes and a boss, its top tilted 12 degrees towards the bow."""
    ca, sa = cos(radians(12)), sin(radians(12))

    def W(x, y, z):                                                                            # wheel frame to boat frame
        return (HUB[0] + x, HUB[1] + y*ca - z*sa, HUB[2] + y*sa + z*ca)

    n, m, R, r = (24, 6, 0.172, 0.014) if lod == 0 else (12, 4, 0.172, 0.016)
    for j in range(n):
        t0, t1 = tau*j/n, tau*(j + 1)/n
        ref = W(R*cos((t0 + t1)/2), R*sin((t0 + t1)/2), 0)
        for i in range(m):
            p0, p1 = tau*i/m, tau*(i + 1)/m
            P = lambda t, p: W((R + r*cos(p))*cos(t), (R + r*cos(p))*sin(t), r*sin(p))
            out(a, [P(t0, p0), P(t1, p0), P(t1, p1), P(t0, p1)], ref, BLACK, 'rubber')
    for deg in (90, 210, 330):
        t = radians(deg)
        a.beam(W(0.03*cos(t), 0.03*sin(t), 0.02), W(0.168*cos(t), 0.168*sin(t), 0.0), 0.022, STEEL, 'metal', depth=0.008)
    a.tube(W(0, 0, -0.012), W(0, 0, 0.14), 0.034, STEEL, 'metal', sides=8 if lod == 0 else 5)          # boss and column into the console


def rib_fit(a, lod):
    """Console with helm, windshield and dials, bow locker, stowage bench, transom, rails, cleats, aerial."""
    near = lod == 0
    C, G = ('trim', 'paint'), (GRAPHITE, 'paint')
    prof = [(0.338, 0.0), (1.05, 0.0), (1.08, -0.03), (1.44, 0.05), (1.47, 0.30), (1.30, 0.56), (0.338, 0.56)]
    if lod == 2:
        box(a, -0.34, 0.34, 0.338, 1.46, -0.02, 0.56, C, skip='y')
        box(a, -0.74, 0.74, 0.30, 0.62, -2.75, -2.68, C)
        return
    tone = lambda l, i: (CHALK, 'paint') if i == 2 else C                                      # enamel console, lighter helm face
    if near:
        loft_x(a, [(-0.36, shrink(prof, 0.93)), (-0.33, prof), (0.33, prof), (0.36, shrink(prof, 0.93))], tone)
    else:
        loft_x(a, [(-0.35, prof), (0.35, prof)], tone)
    wheel(a, lod)
    # short windshield, open above, to y 1.62
    out(a, [(-0.33, 1.47, 0.30), (0.33, 1.47, 0.30), (0.30, 1.62, 0.22), (-0.30, 1.62, 0.22)], (0, 1.5, 1.0), GLASS, 'window')
    # stepped locker ahead of the console, stowage bench behind the helm at z -1.68, hard transom
    box(a, -0.30, 0.30, 0.338, 0.74, 0.56, 0.84, C, skip='yz')
    box(a, -0.46, 0.46, 0.338, 0.78, -1.95, -1.42, C, skip='y')
    box(a, -0.74, 0.74, 0.30, 0.62, -2.75, -2.68, C)
    if not near:
        for s in (-1, 1):
            a.beam((s*0.42, 0.338, 0.50), (s*0.42, 1.40, 0.36), 0.035, STEEL, 'metal')
        a.beam((-0.42, 1.40, 0.36), (0.42, 1.40, 0.36), 0.035, STEEL, 'metal')
        return
    # frame round the screen, three dials and a row of lamps on the dash, throttle on the starboard cheek
    for s in (-1, 1):
        a.beam((s*0.33, 1.47, 0.30), (s*0.30, 1.62, 0.22), 0.022, STEEL, 'metal')
    a.beam((-0.30, 1.62, 0.22), (0.30, 1.62, 0.22), 0.022, STEEL, 'metal')
    dy, dz = 0.03 / 0.2518, 0.25 / 0.2518                                                      # along the dash, aft to forward
    for x in (-0.19, 0.0, 0.19):
        c = (x, 1.452 + 0.02, 0.15)
        ring = [(c[0] + 0.07*cos(tau*k/10), c[1] + 0.07*sin(tau*k/10)*dy, c[2] + 0.07*sin(tau*k/10)*dz) for k in range(10)]
        base = [(p[0], p[1] - 0.02, p[2]) for p in ring]
        for k in range(10):
            j = (k + 1) % 10
            out(a, [base[k], base[j], ring[j], ring[k]], (c[0], c[1] - 0.05, c[2]), STEEL, 'metal')
            out(a, [c, ring[k], ring[j]], (c[0], c[1] - 0.05, c[2]), BLACK, 'paint')
    for i, col in enumerate((LAMP, 0x58D878, 0xD64C3B)):
        a.box((-0.06 + 0.06*i, 1.275, 0.012), (0.03, 0.03, 0.012), col, 'lit')
    box(a, 0.36, 0.43, 1.10, 1.26, 0.10, 0.26, G)
    a.beam((0.395, 1.26, 0.18), (0.395, 1.40, 0.24), 0.028, STEEL, 'metal')
    a.box((0.395, 1.41, 0.245), (0.05, 0.04, 0.05), 'accent', 'paint')
    # stainless: a hoop over the console, angled quarter rails at the stern, bench back rail
    for s in (-1, 1):
        a.tube((s*0.43, 0.338, 0.52), (s*0.43, 1.42, 0.38), 0.018, STEEL, 'metal', sides=6)
        a.tube((s*0.70, 0.40, -2.66), (s*0.62, 0.98, -2.20), 0.018, STEEL, 'metal', sides=6)
        a.tube((s*0.62, 0.98, -2.20), (s*0.62, 0.42, -1.50), 0.018, STEEL, 'metal', sides=6)
        box(a, s*0.52 - 0.07, s*0.52 + 0.07, 0.62, 0.66, -2.76, -2.67, (STEEL, 'metal'))       # squat stern cleat: base
        box(a, s*0.52 - 0.11, s*0.52 + 0.11, 0.66, 0.69, -2.735, -2.695, (STEEL, 'metal'))     # and horns
    a.tube((-0.43, 1.42, 0.38), (0.43, 1.42, 0.38), 0.018, STEEL, 'metal', sides=6)
    a.tube((-0.46, 0.78, -1.93), (-0.46, 1.02, -1.97), 0.016, STEEL, 'metal', sides=5)
    a.tube((0.46, 0.78, -1.93), (0.46, 1.02, -1.97), 0.016, STEEL, 'metal', sides=5)
    a.tube((-0.46, 1.02, -1.97), (0.46, 1.02, -1.97), 0.016, STEEL, 'metal', sides=5)
    box(a, -0.44, 0.44, 0.78, 0.83, -1.92, -1.45, G)                                           # bench cushion
    box(a, -0.26, 0.26, 0.74, 0.77, 0.58, 0.82, G)                                             # locker pad
    for x in (-0.16, 0.16):                                                                    # locker latches in the accent colour
        a.box((x, 0.60, 0.842), (0.05, 0.03, 0.012), 'accent', 'paint')
    # VHF aerial and a small all-round light on the port quarter, clear of the helmsman's view
    a.tube((-0.62, 0.98, -2.20), (-0.64, 2.45, -2.26), 0.008, BLACK, 'matte', sides=4)
    a.tube((0.62, 0.98, -2.20), (0.62, 1.16, -2.20), 0.02, STEEL, 'metal', sides=5)
    a.box((0.62, 1.19, -2.20), (0.06, 0.06, 0.06), LAMP, 'lit')
    # mooring eye on the stem under the bow tube, transom clamp plate for the engine
    a.tube((0.0, 0.20, 3.02), (0.0, 0.20, 3.10), 0.035, STEEL, 'metal', sides=6)
    box(a, -0.16, 0.16, 0.30, 0.66, -2.80, -2.75, (STEEL, 'metal'), skip='Z')


def rib_outboard(a, lod):
    """Engine on its own pivot: vented graphite cowling with a painted stripe, leg, plate, gearcase, skeg and prop."""
    G, D = (GRAPHITE, 'paint'), (BLACK, 'matte')
    zc = -3.30

    def plan(hx, hz, c):
        return [(hx - c, zc - hz), (hx, zc - hz + c), (hx, zc + hz - c), (hx - c, zc + hz), (-hx + c, zc + hz), (-hx, zc + hz - c),
                (-hx, zc - hz + c), (-hx + c, zc - hz)]

    lv = [(0.56, 0.13, 0.26, 0.05), (0.66, 0.19, 0.36, 0.07), (0.74, 0.20, 0.40, 0.07), (0.80, 0.20, 0.42, 0.07), (0.98, 0.19, 0.44, 0.08),
          (1.06, 0.14, 0.36, 0.07)]
    if lod == 2:                                                                               # far: a cowling block on a leg
        box(a, -0.19, 0.19, 0.56, 1.06, -3.74, -2.86, G)
        box(a, -0.06, 0.06, -0.86, 0.56, -3.34, -3.10, D)
        return
    rings = [[(x, y, z) for x, z in plan(hx, hz, c)] for y, hx, hz, c in lv]
    skin(a, rings, lambda l, i: ('paint', 'paint') if l == 2 else G)                           # stripe round the cowling
    box(a, -0.07, 0.07, -0.44, 0.58, -3.32, -3.10, D if lod else (0x2A3036, 'metal'))          # leg
    box(a, -0.10, 0.10, 0.34, 0.60, -3.10, -2.86, (0x2A3036, 'metal'))                         # steering bracket to the transom clamp
    box(a, -0.17, 0.17, -0.43, -0.405, -3.52, -3.08, D)                                        # anti-ventilation plate
    a.tube((0.0, -0.62, -3.02), (0.0, -0.62, -3.44), 0.075, 0x2A3036, 'metal', sides=8 if lod == 0 else 5)   # gearcase
    out(a, [(0.0, -0.69, -3.08), (0.0, -0.86, -3.26), (0.0, -0.69, -3.40)], (1, 0, 0), *D)      # skeg, down to y -0.86
    out(a, [(0.012, -0.69, -3.08), (0.012, -0.86, -3.26), (0.012, -0.69, -3.40)], (-1, 0, 0), *D)
    for k in range(3):                                                                         # three-bladed prop
        t = tau*k/3 + 0.4
        c, s = cos(t), sin(t)
        out(a, [(0.03*c, -0.62 + 0.03*s, -3.45), (0.15*c - 0.05*s, -0.62 + 0.15*s + 0.05*c, -3.47),
                (0.15*c + 0.05*s, -0.62 + 0.15*s - 0.05*c, -3.50)], (0, -0.62, -3.0), STEEL, 'metal')
    if lod == 0:
        for s in (-1, 1):                                                                      # vents in the cowling's shoulders
            for i in range(3):
                z = -3.50 + 0.07*i
                out(a, [(s*0.202, 0.86, z), (s*0.202, 0.86, z + 0.04), (s*0.202, 0.93, z + 0.055), (s*0.202, 0.93, z + 0.015)], (0, 0.9, z), *D)
        a.box((0.0, 1.07, -3.30), (0.10, 0.03, 0.20), BLACK, 'rubber')                         # carrying handle
        a.tube((0.0, -0.62, -3.44), (0.0, -0.62, -3.52), 0.04, STEEL, 'metal', sides=6, top=0.01)


def pilotrib(a, lod):
    rib_hull(a, lod)
    rib_tubes(a, lod)
    rib_fit(a, lod)
    a.part('outboard', OUTBOARD)
    rib_outboard(a, lod)
    a.part('body', (0.0, 0.0, 0.0))


# ----------------------------------------------------------------------------
# coble · open clinker fishing boat with a high stem and a raked transom
# ----------------------------------------------------------------------------
#         z, half beam at the gunwale, gunwale height, keel depth
COBLE = [(-2.75, 0.70, 0.52, -0.10), (-2.00, 0.88, 0.50, -0.16), (-1.00, 0.96, 0.48, -0.22), (0.00, 0.97, 0.48, -0.26),
         (1.00, 0.90, 0.52, -0.30), (1.90, 0.66, 0.62, -0.33), (2.45, 0.32, 0.74, -0.32), (2.72, 0.035, 0.84, -0.20)]


def coble_ring(z, b, yg, yk, lap):
    t = min(0.05, 0.45*b)
    outer = [(0.38*b, yk + 0.05), (0.80*b, -0.02), (0.85*b, 0.06)]
    if lap:
        outer += [(0.94*b, 0.55*yg), (0.955*b + 0.012*min(1.0, b/0.3), 0.55*yg + 0.012)]        # the lapped edge of the sheer strake
    outer.append((b, yg))
    inner = [(b - t, yg), (0.90*b - t, 0.50*yg), (0.40*b, yk + 0.11)]
    ring = [(-x, y, z) for x, y in reversed(outer)] + [(0.0, yk, z)] + [(x, y, z) for x, y in outer]
    ring += [(x, y, z) for x, y in inner] + [(0.0, yk + 0.10, z)] + [(-x, y, z) for x, y in reversed(inner)]
    return ring


def coble(a, lod):
    near = lod == 0
    st = COBLE if near else [COBLE[i] for i in (0, 2, 4, 6, 7)]
    rings = [coble_ring(z, b, yg, yk, near) for z, b, yg, yk in st]
    m = 6 if near else 4                                                                       # faces from gunwale to keel on one side
    A, T, P, L, V, IN, FL = (ANTIFOUL, 'paint'), ('trim', 'paint'), ('paint', 'paint'), ('door', 'paint'), (VARNISH, 'paint'), (0xC9B48A, 'paint'), (TIMBER, 'matte')
    side = [P, L, P, T, A, A] if near else [P, T, A, A]

    def tone(l, i):
        if i < m:
            return side[i]
        if i < 2*m:
            return side[2*m - 1 - i]
        k = i - 2*m                                                                            # 0 gunwale cap, 1..2 inside, 3..4 floor, 5..6 inside, 7 cap
        if k in (0, 7):
            return V
        return FL if k in (3, 4) else IN

    skin(a, rings, tone, caps=(False, True))
    # raked transom: a hefty board closing the stern, seen from both sides
    z, b, yg, yk = COBLE[0]
    edge = [p for p in rings[0][:2*m + 1]]
    for zz, ref in ((z, (0, 0.2, 0.0)), (z + 0.05, (0, 0.2, -5.0))):
        c = (0.0, 0.25, zz)
        for i in range(len(edge) - 1):
            out(a, [c, (edge[i][0], edge[i][1], zz), (edge[i + 1][0], edge[i + 1][1], zz)], ref, *P)
        out(a, [c, (edge[-1][0], edge[-1][1], zz), (edge[0][0], edge[0][1], zz)], ref, *P)
    out(a, [(-b, yg, z), (b, yg, z), (b, yg, z + 0.05), (-b, yg, z + 0.05)], (0, 0, z), *V)
    # stem post, thwarts, stern sheets and a little foredeck
    a.beam((0.0, -0.26, 2.66), (0.0, 0.94, 2.76), 0.07, TIMBER, 'matte', depth=0.10)
    for zt, hw in ((-1.25, 0.86), (0.05, 0.88), (1.25, 0.76)):
        box(a, -hw, hw, 0.27, 0.31, zt - 0.11, zt + 0.11, V)
    box(a, -0.74, 0.74, 0.26, 0.30, -2.68, -2.10, V)
    out(a, [(-0.50, 0.63, 2.08), (0.50, 0.63, 2.08), (0.0, 0.78, 2.62)], (0, 0, 2.3), *V)
    # two oars stowed along the starboard side, blades forward
    for x, y in ((0.52, 0.335), (0.40, 0.34)):
        a.tube((x, y, -1.70), (x - 0.06, y + 0.01, 1.30), 0.022, VARNISH, 'paint', sides=5 if near else 3)
        box(a, x - 0.13, x + 0.01, y + 0.0, y + 0.02, 1.25, 1.85, V)
    # gear kept low: wicker creel, bundled net, three orange floats on a line
    a.tube((-0.42, -0.13, -0.55), (-0.42, 0.20, -0.55), 0.19, WICKER, 'matte', sides=8 if near else 5)
    box(a, -0.50, 0.20, -0.08, 0.10, -2.05, -1.55, (NET, 'matte'), skip='y')
    if not near:
        return
    a.tube((-0.42, 0.20, -0.55), (-0.42, 0.23, -0.55), 0.20, 0x9A7A46, 'matte', sides=8)       # creel lid
    box(a, -0.36, 0.06, 0.10, 0.17, -1.95, -1.65, (0x2A6060, 'matte'), skip='y')
    for i, (x, zf) in enumerate(((0.10, 0.62), (0.26, 0.80), (0.05, 0.92))):
        turn(a, [(-0.17, 0.01), (-0.08, 0.085), (0.01, 0.01)], 5, [(ORANGE, 'paint'), (ORANGE, 'paint')], cx=x, cz=zf)
    a.beam((0.10, -0.06, 0.62), (0.26, -0.06, 0.80), 0.012, ROPE, 'matte')
    a.beam((0.26, -0.06, 0.80), (0.05, -0.06, 0.92), 0.012, ROPE, 'matte')
    for zr in (-0.35, 0.95):                                                                   # rowlock blocks on both gunwales
        for s in (-1, 1):
            box(a, s*0.93 - 0.04, s*0.93 + 0.04, 0.47, 0.55, zr - 0.06, zr + 0.06, (TIMBER, 'matte'), skip='y')
    a.tube((0.0, 0.70, 2.70), (0.0, 0.70, 2.80), 0.03, STEEL, 'metal', sides=6)                # mooring ring on the stem
    for s in (-1, 1):                                                                          # transom knees
        box(a, s*0.52 - 0.03, s*0.52 + 0.03, 0.30, 0.50, -2.70, -2.40, (TIMBER, 'matte'), skip='y')

    # --- character from above: the boat's own timbers, then more working gear, all below the gunwale ---
    def at(z):
        """Half beam, gunwale height and keel depth at z, read off the station table."""
        k = max(i for i, s in enumerate(COBLE[:-1]) if s[0] <= z)
        f = (z - COBLE[k][0]) / (COBLE[k + 1][0] - COBLE[k][0])
        return tuple(COBLE[k][j] + (COBLE[k + 1][j] - COBLE[k][j]) * f for j in (1, 2, 3))

    for z in (-2.35, -1.75, -0.70, -0.25, 0.55, 0.85, 1.65, 2.05):                             # steamed ribs standing off the planking
        b, yg, yk = at(z)
        t = min(0.05, 0.45*b)
        line = [(b - t - 0.012, yg - 0.01), (0.90*b - t - 0.018, 0.50*yg + 0.006), (0.40*b - 0.004, yk + 0.128), (0.0, yk + 0.118)]
        for s in (-1, 1):
            for p, q in zip(line, line[1:]):
                out(a, [(s*p[0], p[1], z - 0.025), (s*p[0], p[1], z + 0.025), (s*q[0], q[1], z + 0.025), (s*q[0], q[1], z - 0.025)],
                    (s*3.0, -1.0, z), TIMBER, 'matte')
    zs = (-1.95, -1.0, 0.0, 1.0, 1.75)
    for x in (-0.22, 0.0, 0.22):                                                               # bottom boards laid over the ribs
        for z0, z1 in zip(zs, zs[1:]):
            y0, y1 = at(z0)[2] + 0.135, at(z1)[2] + 0.135
            out(a, [(x - 0.09, y0, z0), (x + 0.09, y0, z0), (x + 0.09, y1, z1), (x - 0.09, y1, z1)], (x, -2.0, 0.0), 0xA88A5E, 'matte')
    # anchor and a coil of warp in the bows
    a.beam((0.10, -0.19, 1.55), (0.02, -0.12, 1.98), 0.03, 0x2A3036, 'metal')                  # shank, lying on the boards
    a.beam((-0.14, -0.15, 1.92), (0.18, -0.10, 2.02), 0.03, 0x2A3036, 'metal')                 # arms
    a.beam((0.02, -0.12, 1.98), (0.02, 0.0, 2.02), 0.03, 0x2A3036, 'metal')                    # stock
    for layer, (r0, r1) in enumerate(((0.10, 0.17), (0.08, 0.14))):
        yc = at(1.45)[2] + 0.15 + 0.03*layer                                                   # resting on the bottom boards
        for k in range(8):
            t0, t1 = tau*k/8, tau*(k + 1)/8
            out(a, [(-0.30 + r0*cos(t0), yc, 1.45 + r0*sin(t0)), (-0.30 + r1*cos(t0), yc, 1.45 + r1*sin(t0)),
                    (-0.30 + r1*cos(t1), yc, 1.45 + r1*sin(t1)), (-0.30 + r0*cos(t1), yc, 1.45 + r0*sin(t1))], (-0.30, -2.0, 1.45), ROPE, 'matte')
    # bailer, a second creel, two fish boxes in the 'accent' colour with a float in one, a dan buoy laid along the port side
    a.tube((0.36, -0.10, -0.60), (0.36, 0.10, -0.60), 0.11, STEEL, 'metal', sides=6)
    a.beam((0.27, 0.11, -0.60), (0.45, 0.11, -0.60), 0.014, 0x2A3036, 'metal')
    a.tube((0.30, -0.15, 0.55), (0.30, 0.18, 0.55), 0.16, WICKER, 'matte', sides=7)
    a.tube((0.30, 0.18, 0.55), (0.30, 0.205, 0.55), 0.17, 0x9A7A46, 'matte', sides=7)
    for x0, x1, z0, z1, y1 in ((-0.52, -0.08, 0.30, 0.62, 0.02), (-0.50, -0.06, 0.66, 0.98, 0.00)):
        box(a, x0, x1, -0.15, y1, z0, z1, ('accent', 'paint'), skip='yY')
        box(a, x0 + 0.02, x1 - 0.02, -0.06, -0.05, z0 + 0.02, z1 - 0.02, (0x7C8C92, 'matte'), skip='yxXzZ')   # the catch, a dull silver bed
    turn(a, [(-0.07, 0.01), (0.01, 0.08), (0.09, 0.01)], 5, [(ORANGE, 'paint'), (ORANGE, 'paint')], cx=-0.30, cz=0.46)
    a.tube((-0.66, 0.36, -1.60), (-0.60, 0.36, 0.20), 0.014, TIMBER, 'matte', sides=3)         # dan buoy: pole, float, flag
    turn(a, [(0.30, 0.01), (0.36, 0.07), (0.42, 0.01)], 5, [(LAMP, 'paint'), (LAMP, 'paint')], cx=-0.64, cz=-0.90)
    out(a, [(-0.60, 0.37, 0.20), (-0.60, 0.37, -0.02), (-0.45, 0.37, 0.10)], (-0.55, -1.0, 0.1), 'accent', 'paint')
    for zp in (-0.47, -0.23, 0.83, 1.07):                                                      # thole pins beside the rowlock blocks
        b, yg, _ = at(zp)
        for s in (-1, 1):                                                                      # set through the gunwale capping
            a.tube((s*(b - 0.025), yg - 0.03, zp), (s*(b - 0.025), yg + 0.09, zp), 0.012, TIMBER, 'matte', sides=4)


# ----------------------------------------------------------------------------
# canbuoy · float, pillar, broad can daymark, caged lantern
# ----------------------------------------------------------------------------
def canbuoy(a, lod):
    P, T, M, D = ('paint', 'paint'), ('trim', 'paint'), (STEEL, 'metal'), ('door', 'paint')
    if lod == 1:
        turn(a, [(-0.90, 0.40), (-0.55, 0.61), (0.42, 0.61), (0.55, 0.20)], 6, [D, P, P], bottom=D)
        turn(a, [(0.55, 0.10), (0.95, 0.10)], 4, [M])
        turn(a, [(0.95, 0.42), (1.25, 0.42), (1.55, 0.42)], 6, [P, T], top=P, bottom=P)
        for k in range(4):                                                                     # cage legs as flat blades in the radial plane
            t = tau*(k + 0.5)/4
            c, s = cos(t), sin(t)
            a.face([(0.27*c, 1.55, 0.27*s), (0.33*c, 1.55, 0.33*s), (0.17*c, 2.10, 0.17*s), (0.12*c, 2.10, 0.12*s)], *M)
        turn(a, [(1.86, 0.10), (2.10, 0.10)], 4, [('accent', 'glow')], top=M)
        return
    n = 10
    # float: weighted cone below the water, drum with a pale band, chamfered shoulder and deck
    turn(a, [(-1.45, 0.07), (-0.90, 0.09), (-0.90, 0.40), (-0.55, 0.61), (0.16, 0.61), (0.34, 0.61), (0.42, 0.61), (0.50, 0.54), (0.55, 0.20)],
         n, [D, D, D, P, T, P, P, (0x6E7B80, 'matte')], bottom=D)
    turn(a, [(0.55, 0.10), (0.95, 0.10)], 8, [M])
    # daymark: a broad can with a pale band, lid and underside
    turn(a, [(0.95, 0.36), (1.00, 0.42), (1.22, 0.42), (1.36, 0.42), (1.50, 0.42), (1.55, 0.36)], n, [P, P, T, P, P], top=P, bottom=P)
    # cage: four legs and two hoops round the lantern
    for k in range(4):
        t = tau*(k + 0.5)/4
        a.beam((0.30*cos(t), 1.55, 0.30*sin(t)), (0.15*cos(t), 2.12, 0.15*sin(t)), 0.025, STEEL, 'metal')
    for y, r in ((1.74, 0.25), (2.12, 0.15)):
        ring = [(r*cos(tau*k/8), y, r*sin(tau*k/8)) for k in range(8)]
        for k in range(8):
            p, q = ring[k], ring[(k + 1) % 8]
            out(a, [(p[0], y - 0.02, p[2]), (q[0], y - 0.02, q[2]), (q[0], y + 0.02, q[2]), (p[0], y + 0.02, p[2])], (0, y, 0), *M)
    # lantern: base, glowing lens centred on BUOY_LAMP, cap, and the lifting eye to y 2.23
    turn(a, [(1.55, 0.12), (1.86, 0.10)], 8, [M])
    turn(a, [(1.86, 0.085), (1.92, 0.105), (2.04, 0.105), (2.10, 0.085)], 8, [('accent', 'glow')] * 3)
    turn(a, [(2.10, 0.13), (2.15, 0.05)], 8, [M], bottom=M)
    for k in range(6):                                                                         # the eye: a flat hexagonal ring standing on the cap
        t0, t1 = tau*k/6, tau*(k + 1)/6
        out(a, [(0.045*cos(t0), 2.185 + 0.045*sin(t0), 0.0), (0.045*cos(t1), 2.185 + 0.045*sin(t1), 0.0),
                (0.022*cos(t1), 2.185 + 0.022*sin(t1), 0.0), (0.022*cos(t0), 2.185 + 0.022*sin(t0), 0.0)], (0, 2.185, 1.0), *M)
    # two lifting eyes on the float's shoulder, a few chips through the paint, mooring ring under the tail
    for s in (-1, 1):
        box(a, s*0.40 - 0.02, s*0.40 + 0.02, 0.50, 0.62, -0.05, 0.05, M, skip='y')
    for t, y, w in ((0.3, 0.02, 0.10), (2.1, -0.20, 0.14), (3.9, 0.08, 0.08), (5.2, 1.10, 0.09)):
        r = (0.61 if y < 0.9 else 0.42) * cos(tau/(2*n)) + 0.012                               # just proud of the facet's flat
        k = int(t / (tau/n))
        tm = tau*(k + 1)/n
        ux, uz = -sin(tm), cos(tm)
        c = (r*cos(tm), y, r*sin(tm))
        out(a, [(c[0] - ux*w/2, y - 0.03, c[2] - uz*w/2), (c[0] + ux*w/2, y - 0.05, c[2] + uz*w/2), (c[0] + ux*w/2, y + 0.04, c[2] + uz*w/2),
                (c[0] - ux*w/3, y + 0.05, c[2] - uz*w/3)], (0, y, 0), 0x7A5A48, 'matte')
    a.tube((0.0, -1.52, 0.0), (0.0, -1.45, 0.0), 0.10, STEEL, 'metal', sides=6)


def create(a):
    for lod in (0, 1, 2):
        a.asset('pilotrib', lod)
        pilotrib(a, lod)
    for name, fn in (('coble', coble), ('canbuoy', canbuoy)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
