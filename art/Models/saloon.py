"""Bottom to Top · group 64 · Steel Valley: the Wren 24 saloon. Four single-level models, each one 'body' part at zero.

Metres. +Y up, +Z towards the windscreen.

wrenchair   one forward-facing left window seat; origin on the floor under the hip. x +-0.247, z -0.225 to +0.292.
            Cushion top y 0.443 (z -0.160 to +0.292). Moulded back shell z -0.225 to -0.190, back cushion face at
            z -0.150, shell top y 1.09. Open yellow handle on the aisle (+X) half of the top, to y 1.165.
            One pedestal on the aisle side with a floor foot; a wall bracket under the window (-X) side.
wrenbench   four seats on one plinth; origin on the engine deck under the middle of the four hips (x +-0.789,
            +-0.263). x +-1.044, same heights and fore/aft range. Two open handles at x +-0.526, to y 1.165.
wrenfare    ticket machine; origin on the floor at the centre of its base. x +-0.093, z +-0.122, top y 1.27.
            Slender column, a head with an angled contactless target and a green status lamp facing -X, six rubber
            buttons and a receipt slot below them on the -X face.
wrenstow    luggage shelf; origin at the centre of the flat top over the left front wheel. x +-0.155, z +-0.445,
            y 0 to 0.646. Four posts and a top rail all round; the aisle (+X) side and both ends also have a low
            retaining rail. A hard case stands at the back, a soft holdall lies at the front.

Moquette 0x233451 with paired orange 0xF69B3A and turquoise 0x36AFA8 flashes in a broken rising chevron: two sets on
each seat cushion and three on each back, 4 mm proud of the pad. Shells and piping 0x243342, rails 0xFFBF42.
Cushions have 28 mm rounded corners and sit inside the darker shell, so the two read apart at a distance.

Triangles by hand: wrenchair 212 (420), wrenbench 590 (890), wrenfare 186 (640), wrenstow 282 (430).
"""
from math import cos, sin, pi, tau

MOQ, ORANGE, TURQ, CHAR, YELLOW, STEEL, INK = 0x233451, 0xF69B3A, 0x36AFA8, 0x243342, 0xFFBF42, 0x2A2F36, 0x0E1216
VELVET, SHELL, RAIL, LEG = (MOQ, 'matte'), (CHAR, 'matte'), (YELLOW, 'paint'), (STEEL, 'metal')


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key):
    """Triangle or quad wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents, 2 triangles a face; skip any of f b l r t u (front +Z, back, left -X, right, top, under)."""
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    faces = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
             'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
             't': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for f in 'fblrtu':
        if f not in skip:
            out(a, faces[f], c, key)


def rounded(cu, cv, hu, hv, r, seg=2):
    """Outline of a rounded rectangle in (u, v): 4*(seg+1) points."""
    pts = []
    for q, (su, sv) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for k in range(seg + 1):
            t = pi/2*(q + k/seg)
            pts.append((cu + su*(hu - r) + r*cos(t), cv + sv*(hv - r) + r*sin(t)))
    return pts


def slab(a, pts, f, w0, w1, key, base=True):
    """Convex outline pts in (u, v) extruded from w0 to w1 through f(u, v, w); cap at w1, and at w0 if base."""
    n = len(pts)
    cu, cv = sum(p[0] for p in pts)/n, sum(p[1] for p in pts)/n
    c = f(cu, cv, (w0 + w1)/2)
    A, B = [f(u, v, w0) for u, v in pts], [f(u, v, w1) for u, v in pts]
    for i in range(n):
        j = (i + 1) % n
        out(a, [A[i], A[j], B[j], B[i]], c, key)
    for ring in ([B, A] if base else [B]):
        for i in range(1, n - 1):
            out(a, [ring[0], ring[i], ring[i + 1]], c, key)


def chevrons(a, f, v0, w, behind, half=0.165, rise=0.062, thick=0.02, gap=0.014):
    """A pair of flashes, orange under turquoise, as a broken rising chevron in the plane w of f."""
    c = f(0.0, v0, behind)
    for dv, key in ((0.0, (ORANGE, 'matte')), (0.042, (TURQ, 'matte'))):
        for s in (-1, 1):
            b = v0 + dv
            out(a, [f(s*half, b, w), f(s*gap, b + rise, w), f(s*gap, b + rise + thick, w), f(s*half, b + thick, w)], c, key)


def seat(a, cx, hw):
    """One seat's cushions and their flashes, centred on x = cx."""
    top = lambda u, v, w: (cx + u, w, v)                                                          # seat cushion: u = x, v = z, w = y
    face = lambda u, v, w: (cx + u, v, w)                                                         # back cushion: u = x, v = y, w = z
    slab(a, rounded(0.0, 0.066, hw, 0.226, 0.028), top, 0.385, 0.443, VELVET, base=False)
    slab(a, rounded(0.0, 0.760, hw - 0.015, 0.290, 0.028), face, -0.190, -0.150, VELVET, base=False)
    for v0 in (-0.115, 0.085):
        chevrons(a, top, v0, 0.447, 0.0)
    for v0 in (0.530, 0.700, 0.870):
        chevrons(a, face, v0, -0.146, -1.0)


def shell(a, hw):
    """The moulded back, with chamfered top corners, and the seat pan."""
    pts = [(-hw, 0.33), (hw, 0.33), (hw, 1.04), (hw - 0.05, 1.09), (-hw + 0.05, 1.09), (-hw, 1.04)]
    slab(a, pts, lambda u, v, w: (u, v, w), -0.225, -0.190, SHELL)
    block(a, -hw, hw, 0.33, 0.385, -0.190, 0.280, SHELL, skip='b')


def handle(a, x0, x1):
    """An open, blunt loop on the top of the back: two short uprights and a capped bar, top at y 1.165."""
    z, r = -0.207, 0.013
    for x in (x0, x1):
        a.tube((x, 1.05, z), (x, 1.152, z), r, YELLOW, 'paint', sides=6, cap=False)
    a.tube((x0 - r, 1.152, z), (x1 + r, 1.152, z), r, YELLOW, 'paint', sides=6, cap=True)


def wrenchair(a):
    a.asset('wrenchair', 0)
    shell(a, 0.247)
    seat(a, 0.0, 0.232)
    handle(a, 0.06, 0.18)
    block(a, 0.12, 0.19, 0.01, 0.34, -0.08, 0.06, LEG, skip='tu')                                 # pedestal on the aisle side
    block(a, 0.06, 0.247, 0.0, 0.02, -0.14, 0.12, LEG, skip='u')                                  # its floor foot
    a.box((-0.235, 0.31, 0.03), (0.024, 0.06, 0.36), STEEL, 'metal')                              # wall bracket under the window side


def wrenbench(a):
    a.asset('wrenbench', 0)
    hw = 1.044
    block(a, -hw, hw, 0.0, 0.33, -0.225, 0.20, SHELL, skip='u')                                   # the shared plinth
    block(a, -hw, hw, 0.30, 0.33, 0.20, 0.212, RAIL, skip='b')                                    # a yellow edge strip
    shell(a, hw)
    for cx in (-0.789, -0.263, 0.263, 0.789):
        seat(a, cx, 0.240)
    for cx in (-0.526, 0.526):
        handle(a, cx - 0.07, cx + 0.07)
    for s in (-1, 1):                                                                             # low end cheeks
        x0, x1 = sorted((s*1.031, s*hw))
        block(a, x0, x1, 0.385, 0.60, -0.190, 0.24, SHELL, skip='u')


def wrenfare(a):
    a.asset('wrenfare', 0)
    block(a, -0.093, 0.093, 0.0, 0.02, -0.122, 0.122, LEG, skip='u')
    a.tube((0.0, 0.01, 0.0), (0.0, 0.96, 0.0), 0.028, CHAR, 'metal', sides=10, cap=False)
    a.tube((0.0, 0.60, 0.0), (0.0, 0.66, 0.0), 0.034, YELLOW, 'paint', sides=8, cap=True)        # a yellow collar on the column
    head = [(-0.085, 0.95), (0.085, 0.95), (0.085, 1.25), (0.0, 1.25), (-0.085, 1.10)]
    slab(a, head, lambda u, v, w: (u, v, w), -0.10, 0.10, SHELL)
    block(a, 0.0, 0.085, 1.25, 1.27, -0.09, 0.09, RAIL, skip='u')                                 # lid
    # the angled face runs from (-0.085, 1.10) up to (0, 1.25); t is metres along it, d metres off it
    S = lambda t, z, d: (-0.085 + 0.493*t - 0.870*d, 1.10 + 0.870*t + 0.493*d, z)
    inside = (0.0, 1.10, 0.0)
    out(a, [S(0.03, -0.06, 0.004), S(0.03, 0.06, 0.004), S(0.13, 0.06, 0.004), S(0.13, -0.06, 0.004)], inside, (0xE9E1CC, 'matte'))   # target plate
    for r, d, key in ((0.034, 0.008, (TURQ, 'matte')), (0.013, 0.012, SHELL)):                    # ring and centre
        ring = [S(0.08 + r*cos(tau*k/8), r*sin(tau*k/8), d) for k in range(8)]
        for k in range(1, 7):
            out(a, [ring[0], ring[k], ring[k + 1]], inside, key)
    out(a, [S(0.142, -0.02, 0.006), S(0.142, 0.02, 0.006), S(0.160, 0.02, 0.006), S(0.160, -0.02, 0.006)], inside, (0x58B86E, 'lit'))   # status lamp
    for i, y in enumerate((1.035, 1.075)):                                                        # six rubber buttons
        for j, z in enumerate((-0.045, 0.0, 0.045)):
            a.box((-0.086, y, z), (0.014, 0.026, 0.030), ORANGE if (i, j) == (0, 2) else 0x44505C, 'rubber')
    out(a, [(-0.089, 0.979, -0.055), (-0.089, 0.979, 0.055), (-0.089, 0.991, 0.055), (-0.089, 0.991, -0.055)], inside, (INK, 'matte'))   # receipt slot
    a.box((-0.088, 0.972, 0.0), (0.010, 0.006, 0.12), STEEL, 'metal')                             # its lip


def wrenstow(a):
    a.asset('wrenstow', 0)
    X, Z, r, T = 0.141, 0.431, 0.014, 0.632
    block(a, -0.155, 0.155, 0.0, 0.02, -0.445, 0.445, SHELL, skip='u')                            # tray
    for x in (-X, X):
        for z in (-Z, Z):
            a.tube((x, 0.01, z), (x, T, z), r, YELLOW, 'paint', sides=6, cap=True)
        a.tube((x, T, -Z), (x, T, Z), r, YELLOW, 'paint', sides=6, cap=False)                     # top rails
    for z in (-Z, Z):
        a.tube((-X, T, z), (X, T, z), r, YELLOW, 'paint', sides=6, cap=False)
        a.tube((-X, 0.25, z), (X, 0.25, z), r, YELLOW, 'paint', sides=6, cap=False)               # low end rails
    a.tube((X, 0.25, -Z), (X, 0.25, Z), r, YELLOW, 'paint', sides=6, cap=False)                   # low rail on the aisle side
    # a hard case standing at the back
    a.box((-0.005, 0.255, -0.205), (0.19, 0.49, 0.31), 0x2F6F73, 'paint')
    for z in (-0.28, -0.13):
        a.box((-0.005, 0.255, z), (0.20, 0.495, 0.02), 0x1F4E52, 'paint')
    a.box((-0.005, 0.51, -0.205), (0.03, 0.02, 0.12), CHAR, 'rubber')
    # a soft holdall lying at the front
    bag = [(0.115*cos(tau*(k + 0.5)/8), 0.140 + 0.135*sin(tau*(k + 0.5)/8)) for k in range(8)]
    slab(a, bag, lambda u, v, w: (u, v, w), 0.06, 0.38, (0xB5652F, 'matte'))
    for z in (0.14, 0.30):
        a.box((0.0, 0.140, z), (0.236, 0.270, 0.03), 0xE2C48A, 'matte')
    a.box((0.0, 0.262, 0.22), (0.03, 0.02, 0.14), CHAR, 'rubber')


def create(a):
    wrenchair(a)
    wrenbench(a)
    wrenfare(a)
    wrenstow(a)
