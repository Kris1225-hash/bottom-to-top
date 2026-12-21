"""Bottom to Top · group 31 · Island counter: cargo_hatch (timber service office with an open hatch).

Axes: +X right, +Y up, +Z front. One part 'body'; origin on the ground at the foot of the counter.

walls     x +-3.50, front face z 0.00, rear face z -4.25; granite plinth x +-3.55, z -4.30..+0.04, y -0.38..0.22
roof      asymmetric slate gable, ridge along X at z -1.5; slate to y 4.42, ridge tile 4.47, two vents 4.59
          eaves overhang 0.29 (z +0.29 / -4.54, x +-3.79)
opening   x +-1.26 clear from the floor (y -0.015) to the lintel at y 2.20; shutter curtain hangs to y 1.95 at z -0.04..-0.075
room      x +-2.0, z -0.10..-2.0, ceiling y 2.5; stock stays behind z -1.55 or outside x +-1.70
canopy    x -1.75..+3.35, z 0..1.215, y 2.305..2.47 (covers the hatch and the door)
door      front wall, x 2.25..3.15, sill y 0.34, two concrete steps out to z 0.66
FASCIA    blank board over the opening: centre (0, 2.77, 0.045), 3.10 wide x 0.50 high, facing +Z
"""
from math import sqrt

XW, ZR, HF, HR, RZ, RY, SLATE_T = 3.5, -4.25, 3.20, 2.55, -1.5, 4.30, 0.12
SF, SR = (RY - HF) / (0.0 - RZ), (RY - HR) / (RZ - ZR)
FASCIA = (0.0, 2.77, 0.045)

PAINT, PDARK, TRIM, DOOR = ('paint', 'paint'), ('paintDark', 'paint'), ('trim', 'paint'), ('door', 'paint')
SLATE, STONE, CONC = ('slate', 'roof'), ('stone', 'stone'), (0xB5B1A6, 'stone')
GLASS, ZINC, INK, BARE = (0x234457, 'window'), (0x7F9092, 'metal'), (0x1D232B, 'matte'), (0xB09876, 'matte')
IN_WALL, IN_BACK, IN_CEIL, IN_FLOOR, SHELF = (0x8A7458, 'matte'), (0x6F6250, 'matte'), (0x4A4038, 'matte'), (0x5E574C, 'matte'), (0x9A7B55, 'matte')
CARD = (0xB98F5E, 0xC9A26F, 0xA67C4E, 0xD2B07C)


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


def roof_y(z):
    """Underside of the slates."""
    return RY - (z - RZ)*SF if z >= RZ else RY - (RZ - z)*SR


def window(a, P, up, u0, u1, y0, y1, near):
    """Opaque framed light on a wall. P(u, y, k) is the wall point at span u, height y, standing k proud."""
    out(a, [P(u0, y0, 0.02), P(u1, y0, 0.02), P(u1, y1, 0.02), P(u0, y1, 0.02)], P((u0 + u1)/2, (y0 + y1)/2, -1.0), *GLASS)
    if near:
        frame(a, [P(u0, y0, 0.0), P(u1, y0, 0.0), P(u1, y1, 0.0), P(u0, y1, 0.0)], up, 0.08, 0.045, TRIM)
        um = (u0 + u1) / 2
        bar(a, P(um, y0 + 0.04, 0.0), P(um, y1 - 0.04, 0.0), sub(P(u1, y0, 0.0), P(u0, y0, 0.0)), up, 0.05, 0.045, TRIM)
        bar(a, P(u0 - 0.09, y0 - 0.075, 0.0), P(u1 + 0.09, y0 - 0.075, 0.0), (0.0, 1.0, 0.0), up, 0.05, 0.09, TRIM)   # sill


def shell(a, lod):
    near, far = lod == 0, lod == 2
    ref = (0.0, 1.2, -2.1)
    # front wall: one sheet at distance, otherwise three pieces round the open hatch
    if far:
        out(a, [(-XW, 0.0, 0.0), (XW, 0.0, 0.0), (XW, HF, 0.0), (-XW, HF, 0.0)], ref, *PAINT)
    else:
        for x0, x1, y0 in ((-XW, -1.26, 0.0), (1.26, XW, 0.0), (-1.26, 1.26, 2.20)):
            out(a, [(x0, y0, 0.0), (x1, y0, 0.0), (x1, HF, 0.0), (x0, HF, 0.0)], ref, *PAINT)
    for s in (-1, 1):                                                                          # gable ends
        x = s * XW
        out(a, [(x, 0.0, 0.0), (x, HF, 0.0), (x, HR, ZR), (x, 0.0, ZR)], ref, *PAINT)
        out(a, [(x, HF, 0.0), (x, RY, RZ), (x, HR, ZR)], ref, *PAINT)
    out(a, [(-XW, 0.0, ZR), (XW, 0.0, ZR), (XW, HR, ZR), (-XW, HR, ZR)], ref, *PAINT)
    # granite plinth, sunk 0.38 and standing 0.22, broken at the hatch
    if far:
        box(a, -3.55, 3.55, -0.38, 0.22, -4.30, 0.04, STONE, skip='y')
    else:
        for x0, x1, z0, z1 in ((-3.55, -1.26, -0.11, 0.04), (1.26, 3.55, -0.11, 0.04), (-3.55, 3.55, -4.30, -4.15),
                               (-3.55, -3.40, -4.15, -0.11), (3.40, 3.55, -4.15, -0.11)):
            box(a, x0, x1, -0.38, 0.22, z0, z1, STONE, skip='y')
        out(a, [(-1.26, -0.38, 0.04), (1.26, -0.38, 0.04), (1.26, -0.015, 0.04), (-1.26, -0.015, 0.04)], ref, *STONE)   # footing under the threshold
    # slate roof: two slabs with painted soffits, eave boards and bargeboards
    XO = 3.79
    for z0, z1 in ((0.29, RZ), (ZR - 0.29, RZ)):
        b = [(-XO, roof_y(z0), z0), (XO, roof_y(z0), z0), (XO, roof_y(z1), z1), (-XO, roof_y(z1), z1)]
        t = [(p[0], p[1] + SLATE_T, p[2]) for p in b]
        c = cen(b + t)
        out(a, t, c, *SLATE)
        out(a, b, c, *TRIM)
        out(a, [b[0], b[1], t[1], t[0]], c, *TRIM)
        out(a, [b[0], b[3], t[3], t[0]], c, *TRIM)
        out(a, [b[1], b[2], t[2], t[1]], c, *TRIM)
    if far:
        return
    bar(a, (-XO, RY + SLATE_T, RZ), (XO, RY + SLATE_T, RZ), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.24, 0.05, (0x344754, 'roof'))   # ridge tiles
    for x in (-1.9, 1.9):                                                                      # small roof vents astride the ridge
        box(a, x - 0.15, x + 0.15, RY + 0.08, RY + 0.26, RZ - 0.15, RZ + 0.15, ZINC, skip='y')
        if near:
            box(a, x - 0.19, x + 0.19, RY + 0.26, RY + 0.29, RZ - 0.19, RZ + 0.19, (0x344754, 'metal'))
    if not near:
        return
    # corner boards, a few cover battens on the ends and back (the front stays plain for the sign)
    for x, z, top in ((-XW, 0.0, HF), (XW, 0.0, HF), (-XW, ZR, HR), (XW, ZR, HR)):
        sx, sz = (1 if x > 0 else -1), (1 if z == 0.0 else -1)
        x0, x1 = sorted((x + sx*0.022, x - sx*0.09))
        z0, z1 = sorted((z + sz*0.022, z - sz*0.09))
        box(a, x0, x1, 0.22, top - 0.02, z0, z1, TRIM, skip='yY')
    for s in (-1, 1):
        for z in (-0.5, -1.0, -1.5, -3.1, -3.6):
            top = 3.28 if z == -1.5 else roof_y(z) - 0.02                                      # the middle batten stops under the louvre
            bar(a, (s*XW, 0.22, z), (s*XW, top, z), (0.0, 0.0, 1.0), (s, 0.0, 0.0), 0.05, 0.022, PDARK)
        E = lambda u, y, k, s=s: (s*(XW + k), y, u)
        out(a, [E(-1.85, 3.35, 0.016), E(-1.15, 3.35, 0.016), E(-1.15, 3.80, 0.016), E(-1.85, 3.80, 0.016)], (0.0, 3.5, -1.5), *INK)   # gable louvre
        frame(a, [E(-1.85, 3.35, 0.0), E(-1.15, 3.35, 0.0), E(-1.15, 3.80, 0.0), E(-1.85, 3.80, 0.0)], (s, 0.0, 0.0), 0.06, 0.04, TRIM)
        for y in (3.46, 3.575, 3.69):
            bar(a, E(-1.82, y, 0.0), E(-1.18, y, 0.0), (0.0, 1.0, 0.0), (s, 0.0, 0.0), 0.05, 0.036, TRIM)
    for i in range(11):
        x = -3.0 + 0.6*i
        bar(a, (x, 0.22, ZR), (x, HR - 0.02, ZR), (1.0, 0.0, 0.0), (0.0, 0.0, -1.0), 0.05, 0.022, PDARK)


def front(a, lod):
    near, far = lod == 0, lod == 2
    # shallow cantilevered metal canopy over the hatch and the door
    x0, x1 = -1.75, 3.35
    t = [(x0, 2.47, 0.0), (x1, 2.47, 0.0), (x1, 2.38, 1.20), (x0, 2.38, 1.20)]
    b = [(p[0], p[1] - 0.04, p[2]) for p in t]
    c = cen(t + b)
    out(a, t, c, *ZINC)
    out(a, b, c, 0x647880, 'metal')
    for k in (1, 2, 3):
        out(a, [t[k], t[(k + 1) % 4], b[(k + 1) % 4], b[k]], c, *ZINC)
    if not far:
        box(a, x0 - 0.01, x1 + 0.01, 2.305, 2.395, 1.185, 1.215, TRIM)                          # painted front lip
        for x in (-1.68, 1.68, 3.28):                                                          # tie rods back to the wall
            a.tube((x, 2.41, 1.05), (x, 3.12, 0.03), 0.014, 0x7F9092, 'metal', sides=5 if near else 3)
    # blank fascia for the enamel sign
    if far:
        out(a, [(-1.55, 2.52, 0.045), (1.55, 2.52, 0.045), (1.55, 3.02, 0.045), (-1.55, 3.02, 0.045)], (0.0, 2.77, -1.0), *TRIM)
    else:
        box(a, -1.55, 1.55, 2.52, 3.02, 0.0, 0.045, TRIM, skip='z')
    # door with two concrete steps
    if far:
        out(a, [(2.25, 0.34, 0.03), (3.15, 0.34, 0.03), (3.15, 2.30, 0.03), (2.25, 2.30, 0.03)], (2.7, 1.3, -1.0), *DOOR)
        box(a, 2.10, 3.30, -0.05, 0.30, 0.04, 0.56, CONC, skip='yz')
        # closed hatch: worn timber below, dark shutter above
        out(a, [(-1.26, 0.0, 0.02), (1.26, 0.0, 0.02), (1.26, 0.94, 0.02), (-1.26, 0.94, 0.02)], (0.0, 0.5, -1.0), *IN_WALL)
        out(a, [(-1.26, 0.94, 0.02), (1.26, 0.94, 0.02), (1.26, 2.20, 0.02), (-1.26, 2.20, 0.02)], (0.0, 1.5, -1.0), 0x2A2F33, 'matte')
        return
    box(a, 2.25, 3.15, 0.34, 2.30, 0.0, 0.03, DOOR, skip='z')
    box(a, 2.10, 3.30, -0.05, 0.17, 0.04, 0.66, CONC, skip='yz')
    box(a, 2.15, 3.25, 0.17, 0.34, 0.04, 0.36, CONC, skip='yz')
    F = lambda u, y, k: (u, y, k)
    window(a, F, (0.0, 0.0, 1.0), -3.0, -2.2, 1.2, 2.1, near)
    if near:
        frame(a, [(2.25, 0.34, 0.0), (3.15, 0.34, 0.0), (3.15, 2.30, 0.0), (2.25, 2.30, 0.0)], (0.0, 0.0, 1.0), 0.09, 0.05, TRIM)
        out(a, [(2.42, 1.50, 0.045), (2.98, 1.50, 0.045), (2.98, 2.10, 0.045), (2.42, 2.10, 0.045)], (2.7, 1.8, -1.0), *GLASS)
        frame(a, [(2.42, 1.50, 0.03), (2.98, 1.50, 0.03), (2.98, 2.10, 0.03), (2.42, 2.10, 0.03)], (0.0, 0.0, 1.0), 0.04, 0.03, TRIM)
        box(a, 2.42, 2.98, 0.55, 1.28, 0.03, 0.046, DOOR, skip='z')                             # raised lower panel
        a.box((2.36, 1.38, 0.06), (0.04, 0.14, 0.05), 0xB7C8CD, 'metal')
        a.box((2.70, 1.39, 0.05), (0.28, 0.06, 0.03), 'accent', 'paint')                        # letter flap
        box(a, 1.66, 1.84, 2.06, 2.18, 0.0, 0.07, (0x344754, 'metal'), skip='z')                # amber work lamp between hatch and door
        box(a, 1.69, 1.81, 2.02, 2.06, 0.01, 0.06, (0xF4A12C, 'lit'), skip='Y')
    # hatch: bare worn liners, lintel, and the shutter raised behind it
    for s in (-1, 1):
        xa, xb = sorted((s*1.26, s*1.34))
        box(a, xa, xb, 0.0, 2.20, -0.10, 0.03, BARE, skip='y')
    box(a, -1.34, 1.34, 2.20, 2.30, -0.10, 0.03, BARE)
    box(a, -1.25, 1.25, 1.99, 2.20, -0.07, -0.04, ZINC, skip='Y')
    box(a, -1.25, 1.25, 1.95, 1.99, -0.075, -0.035, ('accent', 'paint'), skip='Y')


def room(a, lod):
    """The office behind the hatch: opaque walls looking inward, then stock on the back and side walls."""
    near = lod == 0
    X, ZB, ZF, Y0, Y1 = 2.0, -2.0, -0.10, -0.015, 2.5
    out(a, [(-X, Y0, 0.04), (X, Y0, 0.04), (X, Y0, ZB), (-X, Y0, ZB)], (0.0, -5.0, -1.0), *IN_FLOOR)
    out(a, [(-X, Y1, ZF), (X, Y1, ZF), (X, Y1, ZB), (-X, Y1, ZB)], (0.0, 9.0, -1.0), *IN_CEIL)
    out(a, [(-X, Y0, ZB), (X, Y0, ZB), (X, Y1, ZB), (-X, Y1, ZB)], (0.0, 1.0, -9.0), *IN_BACK)
    for s in (-1, 1):
        out(a, [(s*X, Y0, 0.0), (s*X, Y1, 0.0), (s*X, Y1, ZB), (s*X, Y0, ZB)], (s*9.0, 1.0, -1.0), *IN_WALL)
        out(a, [(s*1.34, Y0, ZF), (s*X, Y0, ZF), (s*X, Y1, ZF), (s*1.34, Y1, ZF)], (s*1.6, 1.0, 9.0), *IN_BACK)     # back of the front wall
    out(a, [(-1.34, 2.30, ZF), (1.34, 2.30, ZF), (1.34, Y1, ZF), (-1.34, Y1, ZF)], (0.0, 2.4, 9.0), *IN_BACK)
    # mail pigeonholes on the back wall: six by four
    px0, px1, py0, py1, pzb, pzf = -1.85, 0.55, 0.95, 2.15, -1.99, -1.74
    if not near:
        box(a, px0, px1, py0, py1, pzb, pzf, (0x3A3028, 'matte'), skip='z')
        box(a, px0, px1, 0.0, 0.82, pzb, -1.55, (0x6B5A48, 'matte'), skip='yz')
        box(a, 0.75, 1.95, 0.0, 1.9, pzb, -1.62, (CARD[0], 'matte'), skip='yz')
        box(a, -1.99, -1.70, 0.5, 1.9, -1.5, -0.35, (CARD[2], 'matte'), skip='xy')
        return
    out(a, [(px0, py0, -1.965), (px1, py0, -1.965), (px1, py1, -1.965), (px0, py1, -1.965)], (0.0, 1.5, -9.0), 0x241D18, 'matte')
    for i in range(7):
        x = px0 + 0.4*i
        box(a, x - 0.012, x + 0.012, py0, py1, pzb, pzf, SHELF, skip='zyY')
    for j in range(5):
        y = py0 + 0.3*j
        box(a, px0 - 0.012, px1 + 0.012, y - 0.012, y + 0.012, pzb, pzf - 0.01, SHELF, skip='zxX')
    mail = ((0, 0, 0xF4EFE2), (1, 0, 0xE4D7B6), (3, 0, 0xF4EFE2), (5, 0, 0xC9A26F), (0, 1, 0xE4D7B6), (2, 1, 0xF4EFE2), (4, 1, 'trim'),
            (5, 1, 0xF4EFE2), (1, 2, 0xC9A26F), (2, 2, 0xF4EFE2), (4, 2, 0xE4D7B6), (0, 3, 0xF4EFE2), (3, 3, 'accent'), (5, 3, 0xE4D7B6))
    for i, j, col in mail:                                                                     # letters leaning in the holes
        x, y = px0 + 0.4*i, py0 + 0.3*j
        w = 0.20 + 0.03*((i + j) % 3)
        out(a, [(x + 0.07, y + 0.02, -1.79), (x + 0.07 + w, y + 0.02, -1.79), (x + 0.07 + w, y + 0.21, -1.91), (x + 0.07, y + 0.21, -1.91)],
            (x, y, -9.0), col, 'matte')
    # low cupboard under the pigeonholes with parcels and a tray of paperwhites on top
    box(a, px0, px1, 0.0, 0.82, pzb, -1.55, (0x6B5A48, 'matte'), skip='yz')
    bar(a, (px0 + 0.03, 0.41, -1.55), (px1 - 0.03, 0.41, -1.55), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), 0.03, 0.012, (0x4A4038, 'matte'))

    def parcel(x0, x1, y0, y1, z0, z1, col, skip='y'):
        box(a, x0, x1, y0, y1, z0, z1, (col, 'matte'), skip=skip)
    parcel(-1.75, -1.30, 0.82, 0.92, -1.95, -1.62, CARD[1])
    box(a, -1.15, -0.55, 0.82, 0.93, -1.93, -1.60, (0xD7B476, 'matte'), skip='yY')              # flower tray
    out(a, [(-1.13, 0.925, -1.91), (-0.57, 0.925, -1.91), (-0.57, 0.925, -1.62), (-1.13, 0.925, -1.62)], (0.0, -5.0, -1.7), 0x38735E, 'matte')
    for k in range(6):
        x, z = -1.06 + 0.09*k, -1.84 + 0.14*(k % 2)
        col = 'accent' if k % 3 == 2 else 0xF6E9C1
        for dx0, dx1 in ((-0.04, 0.0), (0.0, 0.04)):
            out(a, [(x + dx0, 0.93, z + 0.03), (x + dx1, 0.93, z + 0.03), (x + (dx0 + dx1)/2, 1.02, z)], (x, 0.9, z - 0.2), col, 'matte')
            out(a, [(x + dx0, 0.93, z - 0.03), (x + dx1, 0.93, z - 0.03), (x + (dx0 + dx1)/2, 1.02, z)], (x, 0.9, z + 0.2), col, 'matte')
    # parcel shelves on the right of the back wall
    for y in (0.55, 1.15, 1.75):
        box(a, 0.75, 1.95, y - 0.015, y + 0.015, pzb, -1.62, SHELF, skip='z')
    for x in (0.75, 1.95):
        box(a, x - 0.02, x + 0.02, 0.0, 1.765, pzb, -1.62, SHELF, skip='zyY')
    stock = ((0.80, 1.30, 0.0, 0.42, 0), (1.34, 1.90, 0.0, 0.30, 2), (0.82, 1.12, 0.565, 0.84, 1), (1.18, 1.60, 0.565, 0.78, 3),
             (1.64, 1.90, 0.565, 0.98, 0), (0.80, 1.36, 1.165, 1.40, 2), (1.42, 1.72, 1.165, 1.52, 1), (0.84, 1.20, 1.765, 2.02, 3),
             (1.30, 1.86, 1.765, 1.94, 0))
    for k, (x0, x1, y0, y1, ci) in enumerate(stock):
        parcel(x0, x1, y0, y1, pzb + 0.02, -1.66 - 0.03*(k % 3), CARD[ci])
    parcel(1.20, 1.52, 0.78, 0.86, -1.90, -1.70, 0x18485F)                                      # a blue mail tray
    # shelf on the left wall, extinguisher on the right
    for y in (0.70, 1.30, 1.90):
        box(a, -1.99, -1.70, y - 0.015, y + 0.015, -1.50, -0.35, SHELF, skip='x')
    side = ((-1.45, -1.05, 0.715, 0.98, 1), (-0.95, -0.45, 0.715, 0.90, 0), (-1.40, -0.80, 1.315, 1.52, 3), (-0.70, -0.40, 1.315, 1.62, 2),
            (-1.30, -0.90, 1.915, 2.12, 0))
    for z0, z1, y0, y1, ci in side:
        parcel(-1.97, -1.74, y0, y1, z0, z1, CARD[ci])
    a.tube((1.90, 0.95, -0.95), (1.90, 1.40, -0.95), 0.07, 0xD8422A, 'paint', sides=8)
    a.box((1.97, 1.20, -0.95), (0.04, 0.10, 0.10), 0x1D232B, 'metal')
    # pendant work lamp, left of the clerk
    a.tube((-0.70, 2.50, -1.00), (-0.70, 2.31, -1.00), 0.012, 0x1D232B, 'matte', sides=4, cap=False)
    a.tube((-0.70, 2.32, -1.00), (-0.70, 2.22, -1.00), 0.05, 0x344754, 'metal', sides=8, top=0.15)
    a.box((-0.70, 2.215, -1.00), (0.07, 0.05, 0.07), 0xF4A12C, 'lit')


def cargo_hatch(a, lod):
    a.part('body', (0.0, 0.0, 0.0))
    shell(a, lod)
    front(a, lod)
    if lod == 2:
        return
    room(a, lod)
    for s in (-1, 1):                                                                          # opaque framed windows in both ends
        P = lambda u, y, k, s=s: (s*(XW + k), y, u)
        window(a, P, (s, 0.0, 0.0), -2.9, -1.7, 1.2, 2.1, lod == 0)


def create(a):
    for lod in (0, 1, 2):
        a.asset('cargo_hatch', lod)
        cargo_hatch(a, lod)
