"""Hard Shoulder FM · group 70 · Double parked · the Vane Recovery transporter.

Game axes: +X the lorry's right (offside), +Y up, +Z nose, metres. Origin on the road, middle of the 7.20 x 2.34 footprint.
Old ivory cab-over, oxblood skirt, dark blue steel bed, a broken vermilion V, amber and red chevrons on the tail.

Parts, levels 0 and 1 (level 2 is one fixed body, no ramp):
  body      (0, 0, 0)
  frontL/R  (-/+0.98, 0.42, 2.35)     tyre radius is the pivot height, 0.42. Arches clear 32 degrees of lock.
  rearL/R   (-/+0.89, 0.42, -2.00)    twin tyres
  ramp      (0, 1.12, -3.55)          both skids and their ties, run out flat to z -7.95

Nothing on the body stands above the deck, y 1.12, between z -3.60 and +0.70 at any width.
"""
from math import cos, sin, sqrt, pi, tau

INK, DARK, STEEL, ZINC = 0x101D28, 0x1D232B, 0x344754, 0x7F9092
TYRE, SILVER, GLASS = 0x14181D, 0xB7C8CD, 0x234457
CREAM, AMBER, YELLOW, RED, DEEPRED, LAMPRED = 0xF4EFE2, 0xF4A12C, 0xFECB4E, 0xD8422A, 0x9A1F1C, 0xB3261E
IVORY, OX, OXDARK = 0xE4D7B6, 0x7A2B24, 0x54201D
BLUE, BLUEDARK, BLUELIGHT, WORN, BOARD = 0x24435A, 0x182F42, 0x3D637C, 0x97A3A3, 0xA9783F

ZF, ZR, WR = 2.35, -2.00, 0.42                                  # axles and tyre radius
ARCH = 0.50                                                     # front wheel arch radius

# For the engine. Points are asset metres; "faces" is the outward direction of a flat, blank field.
HARDPOINTS = {
    'amber': [(-0.77, 2.765, 2.79), (0.77, 2.765, 2.79),        # lenses either side of the cab roof board
              (-0.92, 2.988, 0.785), (0.92, 2.988, 0.785)],     # beacons on top of the rack
    'worklamps': [(-0.39, 2.65, 0.722), (0.39, 2.65, 0.722)],   # rear facing floods under the rack beam
    'form': dict(centre=(-1.104, 1.42, 1.13), faces='-X', reads='+Z', size=(0.21, 0.285)),
    'winch': dict(cable=(0, 1.30, 0.735), drum=(0, 1.36, 1.06), drum_radius=0.118),
    'lettering': dict(
        roof=dict(centre=(0, 2.765, 2.895), faces='+Z', size=(1.12, 0.15)),
        rack=dict(centre=(0, 2.81, 0.712), faces='-Z', size=(1.36, 0.13)),
        skirts=dict(centre=(1.146, 0.70, -0.48), faces='+X, mirrored for -X', size=(1.50, 0.24))),
    'plates': dict(front=(0, 0.60, 3.597), rear=(0, 0.525, -3.572), size=(0.50, 0.11)),
    'levers': (-1.15, 0.80, -3.01),
    'ramp_stowed': (0, -0.07, 4.40),                            # translation that lays the ramp in the drawer under the deck
}


# ----------------------------------------------------------------------------
# tools
# ----------------------------------------------------------------------------
def add(p, q, k=1.0):
    return (p[0] + k*q[0], p[1] + k*q[1], p[2] + k*q[2])


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def middle(pts):
    return tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))


def flip(s, pts):
    return [(s*x, y, z) for x, y, z in pts]


def facet(a, pts, toward, col, mat='matte'):
    """One polygon of 3 or 4 points turned to look along toward. Repeated points are dropped and a warped quad is
    split along the diagonal that stands proud."""
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-9 for r in p):
            p.append(q)
    if len(p) < 3:
        return
    n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if dot(n, toward) < 0:
        p.reverse()
        n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if len(p) == 4:
        d = dot(n, sub(p[3], p[0])) / sqrt(dot(n, n))
        if abs(d) > 1e-4:
            for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3))):
                a.face([p[i] for i in t], col, mat)
            return
    a.face(p, col, mat)


def solid(a, verts, faces, col, mat='matte'):
    """Convex solid. Every face is turned to look away from the middle."""
    c, out = middle(verts), []
    for f in faces:
        p, q, r = (verts[i] for i in f[:3])
        out.append(tuple(f) if dot(cross(sub(q, p), sub(r, p)), sub(p, c)) > 0 else tuple(reversed(f)))
    a.mesh(verts, out, col, mat)


def extrude(a, pts, d, col, mat='matte', near=True, far=True):
    """Convex outline pushed along d. near and far close its two ends."""
    n = len(pts)
    faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    if near:
        faces.append(tuple(range(n)))
    if far:
        faces.append(tuple(range(n, 2*n)))
    solid(a, list(pts) + [add(p, d) for p in pts], faces, col, mat)


def block(a, x0, x1, y0, y1, z0, z1, col, mat='matte', skip='', bevel=0.0):
    """Box by its limits. skip drops hidden faces: L R are -X +X, D U down and up, B F back and front."""
    x0, x1 = min(x0, x1), max(x0, x1)
    v = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    f = dict(B=(0, 2, 3, 1), F=(4, 5, 7, 6), L=(0, 4, 6, 2), R=(1, 3, 7, 5), U=(2, 6, 7, 3), D=(0, 1, 5, 4))
    a.mesh(v, [q for k, q in f.items() if k not in skip], col, mat, bevel)


def side(a, s, x0, x1, y0, y1, z0, z1, col, mat='matte', skip='', bevel=0.0):
    """block() authored for the right-hand side, L inboard and R outboard. s=-1 mirrors it."""
    if s < 0:
        skip = skip.translate({ord('L'): 'R', ord('R'): 'L'})
    block(a, s*x0, s*x1, y0, y1, z0, z1, col, mat, skip, bevel)


def lens(a, x, y, z0, z1, r, n, col, mat):
    """Round lamp standing out from z0 to its face at z1, open at the back."""
    v = [(x + r*cos(tau*(k + 0.5)/n), y + r*sin(tau*(k + 0.5)/n), z) for z in (z0, z1) for k in range(n)]
    solid(a, v, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)] + [tuple(range(n, 2*n))], col, mat)


def clip(poly, f):
    """The part of a convex flat outline where f(x, y) is not negative."""
    out = []
    for p, q in zip(poly, poly[1:] + poly[:1]):
        fp, fq = f(*p), f(*q)
        if fp >= -1e-9:
            out.append(p)
        if fp*fq < -1e-14:
            t = fp / (fp - fq)
            out.append((p[0] + t*(q[0] - p[0]), p[1] + t*(q[1] - p[1])))
    return out


def chevrons(a, x0, x1, y0, y1, z, pitch, facing=-1):
    """Amber and red bands at 45 degrees, climbing to the centre line, tiled edge to edge on both sides."""
    for k in range(int(x0/pitch), int((x1 + y1 - y0)/pitch) + 1):
        band = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        band = clip(band, lambda x, y: x + y - y0 - k*pitch)
        band = clip(band, lambda x, y: (k + 1)*pitch - x - y + y0)
        area = sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(band, band[1:] + band[:1])) / 2
        if len(band) < 3 or area < 1e-4:
            continue
        for s in (-1, 1):
            pts = [(s*x, y, z) for x, y in band]
            a.mesh(pts if s*facing > 0 else pts[::-1], [tuple(range(len(pts)))], RED if k % 2 else AMBER, 'mark')


def vane(a, at, w, h, lift, flat=False):
    """The broken V: one whole stroke, the other snapped and slipped. at(u, v, lift) places it, u to the reader's right."""
    for piece in (((-0.50, 0.50), (-0.12, -0.50), (0.12, -0.50), (-0.26, 0.50)),
                  ((0.07, 0.00), (0.035, -0.092), (0.155, -0.408), (0.3556, 0.12)),
                  ((0.31, 0.54), (0.1504, 0.12), (0.436, 0.24), (0.55, 0.54))):
        top = [at(u*w, v*h, lift) for u, v in piece]
        if flat:
            facet(a, top, sub(at(0, 0, 1), at(0, 0, 0)), RED, 'paint')
        else:
            root = [at(u*w, v*h, -0.004) for u, v in piece]
            solid(a, root + top, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], RED, 'paint')


# ----------------------------------------------------------------------------
# wheels
# ----------------------------------------------------------------------------
def wheel(a, name, s, x, z, h, lod, twin):
    """Tyre, steel rim and hub turned about the axle. h is the half width, the dished face looks along s."""
    a.part(name, (s*x, WR, z))
    r, n = WR, 16 if lod == 0 else 10
    R, M, D, K = (TYRE, 'rubber'), (SILVER, 'metal'), (ZINC, 'metal'), (INK, 'matte')
    rim = h - (0.13 if twin else 0.08)                          # edge and centre of the wheel disc along the axle
    eye = rim + (-0.02 if twin else 0.035)
    if lod:
        prof = [(-h, 0, R), (-h, r, R), (h, r, R), (h - 0.015, 0.66*r, M), (eye, 0, None)]
    else:
        prof = [(-h, 0, K), (-h, 0.64*r, R), (-h + 0.028, r, R)]
        if twin:                                                # the gap between the pair
            prof += [(-0.030, r, K), (0, 0.80*r, K), (0.030, r, R)]
        prof += [(h - 0.028, r, R), (h, 0.88*r, R), (h, 0.67*r, M), (h - 0.03, 0.61*r, D), (rim, 0.56*r, M), (eye, 0, None)]

    def at(o, q, t):
        return (s*(x + o), WR + q*cos(t), z + q*sin(t))

    for (o0, q0, key), (o1, q1, _) in zip(prof, prof[1:]):
        v = [at(o, q, tau*k/n) for o, q in ((o0, q0), (o1, q1)) for k in range(n)]
        f = []
        for k in range(n):
            j = (k + 1) % n
            p = (k, n + j, n + k) if q0 == 0 else (k, j, n + k) if q1 == 0 else (k, j, n + j, n + k)
            f.append(p if s > 0 else p[::-1])
        a.mesh(v, f, *key)
    if lod:
        return

    def disc(f, k, g):
        """Point 5 mm off facet k of the disc, f from the centre outwards, g across the facet."""
        c, p, q = at(eye + 0.005, 0, 0), at(rim + 0.005, 0.56*r, tau*k/n), at(rim + 0.005, 0.56*r, tau*(k + 1)/n)
        return tuple(c[i] + f*(p[i] + g*(q[i] - p[i]) - c[i]) for i in range(3))

    for k in range(0, n, 2):                                    # hand holes
        facet(a, [disc(0.62, k, 0.16), disc(0.62, k, 0.84), disc(0.90, k, 0.80), disc(0.90, k, 0.20)], (s, 0, 0), INK)
    a.tube(at(eye - 0.02, 0, 0), at(h - 0.03 if twin else h + 0.004, 0, 0), 0.066, OX, 'paint', sides=8, top=0.052)
    o = eye + (rim - eye)*0.112/(0.56*r)
    for k in range(8):                                          # wheel nuts
        t = tau*(k + 0.25)/8
        a.tube(at(o - 0.004, 0.112, t), at(o + 0.024, 0.112, t), 0.015, SILVER, 'metal', sides=4, top=0, cap=False)


def wheels(a, lod):
    for s, S in ((-1, 'L'), (1, 'R')):
        wheel(a, 'front' + S, s, 0.98, ZF, 0.14, lod, False)
        wheel(a, 'rear' + S, s, 0.89, ZR, 0.25, lod, True)
    a.part('body', (0, 0, 0))


# ----------------------------------------------------------------------------
# cab skin: ivory above an oxblood skirt, with the skirt cut round the front wheels
# ----------------------------------------------------------------------------
def belt(z):
    """Window line. It drops 140 mm ahead of the driver's elbow."""
    return 1.52 if z <= 2.62 else 1.38 if z >= 2.90 else 1.52 - 0.5*(z - 2.62)


def section(z, d=0.0):
    """Half section of the upper cab from its bottom edge to the roof centre. d draws it in for the back corner."""
    return [(1.14 - d, 1.005, z), (1.14 - d, belt(z), z), (1.075 - d, 2.34, z), (1.005 - d, 2.50 - 0.4*d, z),
            (0.90 - d, 2.575 - d, z), (0, 2.61 - d, z)]


# raked rings that turn the front corner: windscreen pillar, corner glass, flat front
PILLAR = [(1.14, 1.005, 3.26), (1.14, 1.38, 3.26), (1.075, 2.34, 3.13), (1.005, 2.50, 3.08), (0.90, 2.575, 3.02),
          (0, 2.61, 2.98)]
CORNER = [(1.085, 1.005, 3.42), (1.085, 1.38, 3.435), (1.025, 2.34, 3.265), (0.955, 2.50, 3.19), (0.855, 2.575, 3.10),
          (0, 2.61, 3.04)]
NOSE = [(0.95, 1.005, 3.50), (0.95, 1.38, 3.52), (0.90, 2.34, 3.335), (0.84, 2.50, 3.25), (0.76, 2.575, 3.15),
        (0, 2.605, 3.08)]


def arch(a, s, n, lod):
    """Front wheel arch: a dark lip, the liner, and a closed well deep enough for full lock."""
    def P(r, t, x):
        return (s*x, WR + r*sin(t), ZF + r*cos(t))
    xo, xs, xi, r1, r2 = 1.165, 1.126, 0.56, ARCH + 0.045, ARCH + 0.075
    lip = (OXDARK, 'auto')
    for k in range(n):
        t, u = pi*k/n, pi*(k + 1)/n
        out = (0, sin((t + u)/2), cos((t + u)/2))
        if lod == 0:
            facet(a, [P(ARCH, t, xo), P(ARCH, u, xo), P(r1, u, xo), P(r1, t, xo)], (s, 0, 0), *lip)
            facet(a, [P(r1, t, xo), P(r1, u, xo), P(r2, u, xs), P(r2, t, xs)], add(out, (s, 0, 0)), *lip)
        else:
            facet(a, [P(ARCH, t, xo), P(ARCH, u, xo), P(r2, u, xs), P(r2, t, xs)], add(out, (s, 0, 0)), *lip)
        facet(a, [P(ARCH, t, xo), P(ARCH, u, xo), P(ARCH, u, xi), P(ARCH, t, xi)], (0, -out[1], -out[2]), INK)
        facet(a, [(s*xi, WR, ZF), P(ARCH, t, xi), P(ARCH, u, xi)], (s, 0, 0), INK)
    for t in (0, pi):
        foot = [P(ARCH, t, xo), P(r1, t, xo), P(r2, t, xs), P(ARCH, t, xs)]
        facet(a, foot if lod == 0 else [foot[0]] + foot[2:], (0, -1, 0), *lip)


def cab_skin(a, lod):
    paint, glass = (IVORY, 'auto'), (GLASS, 'window')
    if lod == 0:
        rings = [section(1.46, 0.035), section(1.52), section(2.14), section(2.62), section(2.90), PILLAR, CORNER, NOSE]
        glazed = (2, 3, 4, 6)
    else:
        rings = [r[:4] + r[5:] for r in (section(1.46), section(2.14), section(2.62), section(2.90), PILLAR, NOSE)]
        glazed = (1, 2, 3)
    for i, (r, q) in enumerate(zip(rings, rings[1:])):
        for k in range(len(r) - 1):
            for s in (-1, 1):
                pts = flip(s, [r[k], r[k + 1], q[k + 1], q[k]])
                facet(a, pts, sub(middle(pts), (0, 1.75, 2.45)), *(glass if k == 1 and i in glazed else paint))
    for r, out in ((rings[0], -1), (rings[-1], 1)):             # back wall and front, windscreen in the second band
        for p, q in zip(r, r[1:]):
            key = glass if out > 0 and p[1] == 1.38 else paint
            facet(a, [p, q] + flip(-1, [q, p]), (0, 0, out), *key)
    facet(a, [(1.128, 0.42, 1.475), (1.128, 1.02, 1.475), (-1.128, 1.02, 1.475), (-1.128, 0.42, 1.475)], (0, 0, -1), INK)

    # skirt sides, their top edge tucked 12 mm behind the ivory
    n = 10 if lod == 0 else 5
    zs = [1.46] + [ZF - ARCH*cos(pi*k/n) for k in range(n + 1)] + [2.93 if lod == 0 else 3.28]
    for s in (-1, 1):
        for z, w in zip(zs, zs[1:]):
            lo, hi = (WR + sqrt(max(0.0, ARCH*ARCH - (v - ZF)**2)) for v in (z, w))
            facet(a, [(s*1.128, lo, z), (s*1.128, hi, w), (s*1.128, 1.02, w), (s*1.128, 1.02, z)], (s, 0, 0), OX, 'auto')
        arch(a, s, n, lod)

    # bumper: turned-under foot, upright face, and a ledge that runs in under the ivory
    edge = [(1.128, 3.28), (1.128, 3.35), (1.065, 3.475), (0.90, 3.565)]
    rows = [[(1.093, 0.36, 3.28), (1.093, 0.36, 3.335), (1.035, 0.36, 3.445), (0.885, 0.36, 3.53)],
            [(x, 0.44, z) for x, z in edge], [(x, 1.005, z) for x, z in edge],
            [(1.10, 1.03, 3.28), (1.10, 1.03, 3.34), (1.045, 1.03, 3.42), (0.90, 1.03, 3.48)]]
    for r, q in zip(rows[1 if lod else 0:], rows[2 if lod else 1:]):
        r, q = r + flip(-1, r[::-1]), q + flip(-1, q[::-1])
        for k in range(len(r) - 1):
            pts = [r[k], r[k + 1], q[k + 1], q[k]]
            facet(a, pts, sub(middle(pts), (0, 0.72, 2.6)), OX, 'auto')


# ----------------------------------------------------------------------------
# cab fittings
# ----------------------------------------------------------------------------
def pane(x, v, lift=0.0):
    """Point on the flat middle of the windscreen, v from its foot to its head."""
    return (x, 1.38 + 0.96*v + 0.189*lift, 3.52 - 0.185*v + 0.982*lift)


def cab_front(a, lod):
    hi = lod == 0
    for s in (-1, 1):                                           # angular headlamp clusters let into the bumper
        side(a, s, 0.49, 0.89, 0.715, 0.935, 3.55, 3.581, DARK, 'trim', 'B')
        side(a, s, 0.785, 0.875, 0.755, 0.895, 3.57, 3.594, AMBER, 'mark', 'B')
        if hi:
            side(a, s, 0.48, 0.90, 0.705, 0.945, 3.55, 3.572, SILVER, 'metal', 'B')
            side(a, s, 0.62, 0.77, 0.755, 0.895, 3.57, 3.594, CREAM, 'lamp', 'B')
            side(a, s, 0.51, 0.605, 0.755, 0.895, 3.57, 3.594, CREAM, 'lamp', 'B')
            lens(a, s*0.73, 0.49, 3.555, 3.588, 0.045, 8, CREAM, 'lamp')
        else:
            side(a, s, 0.51, 0.77, 0.755, 0.895, 3.57, 3.594, CREAM, 'lamp', 'B')
    block(a, -0.25, 0.25, 0.545, 0.655, 3.57, 3.597, CREAM, 'mark', 'B')                      # number plate
    block(a, -0.66, 0.66, 1.07, 1.325, 3.49, 3.535, INK, 'trim', 'B')                         # upper grille
    for s in (-1, 1):                                                                         # swept visor
        extrude(a, [(0, 2.475, 3.27), (0, 2.375, 3.50), (0, 2.345, 3.495), (0, 2.41, 3.25)],
                (s*0.97, -0.012, -0.075), DARK, 'trim', near=False)
    # roof board between two amber lenses
    block(a, -0.60, 0.60, 2.67 if hi else 2.585, 2.86, 2.69, 2.895, OX, 'paint', 'D')
    for s in (-1, 1):
        side(a, s, 0.605, 0.93, 2.675 if hi else 2.57, 2.855, 2.695, 2.885, AMBER, 'mark', 'L')
    if not hi:
        return
    block(a, -0.27, 0.27, 0.53, 0.67, 3.555, 3.578, INK, 'trim', 'B')
    block(a, -0.62, 0.62, 0.455, 0.52, 3.555, 3.577, INK, 'trim', 'B')                        # lower intake
    block(a, -0.44, 0.44, 0.735, 0.925, 3.555, 3.577, INK, 'trim', 'B')
    for y in (0.796, 0.864):
        block(a, -0.43, 0.43, y - 0.011, y + 0.011, 3.577, 3.590, SILVER, 'metal', 'B')
    for y in (1.111, 1.1975, 1.284):
        block(a, -0.64, 0.64, y - 0.011, y + 0.011, 3.535, 3.548, SILVER, 'metal', 'B')
    vane(a, lambda u, v, l: (u, 1.1975 + v, 3.55 + l), 0.26, 0.20, 0.014)
    block(a, -0.55, 0.55, 2.585, 2.67, 2.71, 2.87, DARK, 'trim', 'DU')
    for s in (-1, 1):
        side(a, s, 0.70, 0.84, 2.56, 2.675, 2.73, 2.85, DARK, 'trim', 'DU')
    # roof hatch, twin horns
    block(a, -0.30, 0.30, 2.595, 2.640, 1.70, 2.06, IVORY, 'auto', 'D')
    for x in (0.22, 0.38):
        a.tube((x, 2.668, 2.16), (x, 2.668, 2.54), 0.018, SILVER, 'metal', sides=8, top=0.055)
    block(a, 0.17, 0.43, 2.59, 2.655, 2.23, 2.27, DARK, 'trim', 'D')
    # windscreen rubber, following the corner glass, and wipers
    a.beam(pane(-0.95, 0, 0.004), pane(0.95, 0, 0.004), 0.02, INK, 'rubber', depth=0.03)
    a.beam(pane(-0.90, 1, 0.004), pane(0.90, 1, 0.004), 0.02, INK, 'rubber', depth=0.03)
    for s in (-1, 1):
        a.beam((s*0.95, 1.38, 3.524), (s*1.087, 1.38, 3.439), 0.02, INK, 'rubber', depth=0.03)
        a.beam((s*1.087, 1.38, 3.437), (s*1.027, 2.34, 3.267), 0.035, INK, 'rubber', depth=0.03)
    for x0, x1 in ((0.50, 0.05), (-0.07, -0.52)):
        a.tube(pane(x0, 0.03), pane(x0, 0.03, 0.032), 0.014, DARK, 'trim', sides=6)
        a.beam(pane(x0, 0.03, 0.026), pane(x1, 0.15, 0.026), 0.016, INK, 'rubber')


def cab_sides(a, lod):
    hi = lod == 0
    for s in (-1, 1):
        # the same broken V on both doors, never mirrored
        vane(a, lambda u, v, l: (s*(1.14 + l), 1.262 + v, 2.42 - s*u), 0.40, 0.34, 0.014, flat=not hi)
        # mirrors
        a.beam((s*1.06, 2.28, 3.15), (s*1.235, 2.26, 3.19), 0.03, DARK, 'trim')
        side(a, s, 1.205, 1.285, 1.80, 2.32, 3.13, 3.25, DARK, 'trim')
        if not hi:
            continue
        a.beam((s*1.09, 1.80, 3.21), (s*1.235, 1.87, 3.19), 0.03, DARK, 'trim')
        facet(a, [(s*x, y, 3.121) for x, y in ((1.214, 1.83), (1.276, 1.83), (1.276, 2.29), (1.214, 2.29))], (0, 0, -1),
              SILVER, 'metal')
        # door shuts, stepped window rail, quarterlight bar, handle, grab rail
        for p, q in (((1.143, 1.03, 2.06), (1.143, 1.52, 2.06)), ((1.143, 1.52, 2.06), (1.078, 2.34, 2.06)),
                     ((1.143, 1.03, 3.20), (1.143, 1.38, 3.20))):
            a.beam((s*p[0], p[1], p[2]), (s*q[0], q[1], q[2]), 0.010, DARK, 'trim', depth=0.012)
        rail = [(1.146, 1.522, 2.10), (1.146, 1.522, 2.62), (1.146, 1.382, 2.90), (1.146, 1.382, 3.26)]
        for p, q in zip(rail, rail[1:]):
            a.beam((s*p[0], p[1], p[2]), (s*q[0], q[1], q[2]), 0.024, DARK, 'trim', depth=0.03)
        a.beam((s*1.142, 1.39, 2.90), (s*1.078, 2.33, 2.87), 0.018, DARK, 'trim', depth=0.03)
        a.beam((s*1.079, 2.335, 2.12), (s*1.079, 2.335, 3.13), 0.018, DARK, 'trim', depth=0.03)
        side(a, s, 1.138, 1.158, 1.462, 1.490, 2.09, 2.21, SILVER, 'metal', 'L')
        a.tube((s*1.154, 1.10, 1.90), (s*1.154, 1.95, 1.90), 0.012, SILVER, 'metal', sides=6)
        for y in (1.12, 1.93):
            side(a, s, 1.09, 1.156, y - 0.012, y + 0.012, 1.888, 1.912, SILVER, 'metal', 'LR')
        # recessed step well ahead of the wheel
        for pts, out in (([(0.93, 0.42, 2.93), (0.93, 0.42, 3.28), (0.93, 0.955, 3.28), (0.93, 0.955, 2.93)], (s, 0, 0)),
                         ([(0.93, 0.955, 2.93), (0.93, 0.955, 3.28), (1.128, 0.955, 3.28), (1.128, 0.955, 2.93)], (0, -1, 0)),
                         ([(0.93, 0.42, 2.93), (1.128, 0.42, 2.93), (1.128, 0.955, 2.93), (0.93, 0.955, 2.93)], (0, 0, 1)),
                         ([(0.93, 0.42, 3.28), (1.128, 0.42, 3.28), (1.128, 0.955, 3.28), (0.93, 0.955, 3.28)], (0, 0, -1))):
            facet(a, flip(s, pts), out, INK)
        facet(a, flip(s, [(1.128, 0.955, 2.93), (1.128, 0.955, 3.28), (1.128, 1.02, 3.28), (1.128, 1.02, 2.93)]), (s, 0, 0),
              OX, 'auto')
        for y in (0.47, 0.715):
            side(a, s, 0.93, 1.140, y, y + 0.03, 2.942, 3.268, SILVER, 'metal', 'L')


def cab_back(a, lod):
    """Exhaust stack on the offside and the little rear window."""
    if lod:
        a.tube((0.86, 1.10, 1.36), (0.86, 2.78, 1.36), 0.055, SILVER, 'metal', sides=6)
        return
    block(a, -0.36, 0.36, 1.78, 2.14, 1.445, 1.47, GLASS, 'window', 'F')
    a.tube((0.86, 1.09, 1.36), (0.86, 2.70, 1.36), 0.045, ZINC, 'metal', sides=8, cap=False)
    a.tube((0.86, 1.40, 1.36), (0.86, 2.20, 1.36), 0.068, SILVER, 'metal', sides=8)
    a.tube((0.86, 2.69, 1.36), (0.86, 2.79, 1.30), 0.046, ZINC, 'metal', sides=8)


# ----------------------------------------------------------------------------
# rack, winch and stores between the bed and the cab. Everything here stays forward of z 0.71
# ----------------------------------------------------------------------------
def rack(a, lod):
    hi = lod == 0
    steel = (BLUE, 'paint')
    for s in (-1, 1):
        side(a, s, 1.03, 1.11, 1.09, 2.90, 0.745, 0.825, *steel, 'D')                         # posts
        side(a, s, 0.36, 1.03, 1.09, 1.90, 0.765, 0.79, *steel, 'DUR')                        # bulkhead beside the winch
    block(a, -0.36, 0.36, 1.56, 1.90, 0.765, 0.79, *steel, 'LRU')
    block(a, -1.03, 1.03, 1.90, 1.96, 0.76, 0.82, *steel, 'LR')
    block(a, -1.03, 1.03, 2.72, 2.90, 0.755, 0.825, *steel, 'LR')
    block(a, -0.72, 0.72, 2.73, 2.89, 0.712, 0.755, IVORY, 'paint', 'F')                      # blank name board
    chevrons(a, 0.70, 1.105, 1.98, 2.70, 0.712, 0.16 if hi else 0.24)                         # seen either side of a loaded car
    for x in (-0.54, -0.27, 0, 0.27, 0.54) if hi else (-0.42, 0, 0.42):
        a.tube((x, 1.95, 0.79), (x, 2.73, 0.79), 0.016 if hi else 0.02, ZINC, 'metal', sides=6 if hi else 4, cap=False)
    if not hi:
        for s in (-1, 1):
            side(a, s, 0.87, 0.97, 2.90, 3.045, 0.735, 0.835, AMBER, 'mark', 'D')
        return
    for s in (-1, 1):
        side(a, s, 0.70, 1.105, 1.98, 2.70, 0.727, 0.745, DARK, 'trim', 'F')                  # plate behind the chevrons
        for x in (0.58, 0.82):
            side(a, s, x - 0.02, x + 0.02, 1.20, 1.80, 0.748, 0.765, BLUELIGHT, 'paint', 'F')
        a.beam((s*0.60, 2.74, 0.82), (s*0.60, 1.10, 1.385), 0.05, *steel)                     # raking stays
        side(a, s, 0.30, 0.48, 2.60, 2.72, 0.735, 0.80, DARK, 'trim', 'U')                    # work lamps
        side(a, s, 0.315, 0.465, 2.615, 2.69, 0.722, 0.74, CREAM, 'mark', 'F')
        a.tube((s*0.92, 2.89, 0.785), (s*0.92, 2.932, 0.785), 0.062, DARK, 'trim', sides=8)   # beacons
        a.tube((s*0.92, 2.932, 0.785), (s*0.92, 3.045, 0.785), 0.052, AMBER, 'mark', sides=8, top=0.042)


def winch(a, lod):
    """Drum across the lorry, its cable led out through four rollers in the bulkhead opening."""
    y, z = 1.36, 1.06
    block(a, -0.36, 0.36, 1.10, 1.14, 0.84, 1.26, DARK, 'trim', 'D')
    if lod:
        a.tube((-0.26, y, z), (0.44, y, z), 0.14, STEEL, 'metal', sides=8)
        return
    for s in (-1, 1):
        extrude(a, [(s*0.27, 1.14, 0.90), (s*0.27, 1.14, 1.24), (s*0.27, 1.40, 1.20), (s*0.27, 1.50, 1.10),
                    (s*0.27, 1.50, 1.00), (s*0.27, 1.38, 0.90)], (s*0.025, 0, 0), BLUE, 'paint')
        a.tube((s*0.24, y, z), (s*0.262, y, z), 0.165, WORN, 'metal', sides=10)               # drum flanges
        side(a, s, 0.135, 0.160, 1.20, 1.40, 0.745, 0.825, BLUEDARK, 'paint')
        a.tube((s*0.12, 1.22, 0.80), (s*0.12, 1.38, 0.80), 0.02, SILVER, 'metal', sides=6)    # fairlead, upright rollers
        a.tube((-0.135, 1.30 + s*0.052, 0.767), (0.135, 1.30 + s*0.052, 0.767), 0.02, SILVER, 'metal', sides=6)
    block(a, -0.16, 0.16, 1.10, 1.20, 0.755, 0.815, BLUEDARK, 'paint', 'D')
    a.tube((-0.24, y, z), (0.24, y, z), 0.118, STEEL, 'metal', sides=10, cap=False)           # wound cable
    a.tube((0, 1.30, 0.767), (0, 1.474, 1.035), 0.008, STEEL, 'metal', sides=5, cap=False)
    a.tube((0.295, y, z), (0.44, y, z), 0.10, ZINC, 'metal', sides=10)                        # gearbox, motor, two hoses
    a.tube((0.44, y, z), (0.60, y, z), 0.055, DARK, 'trim', sides=8)
    for line in (((0.53, 1.41, 1.06), (0.61, 1.50, 1.14), (0.70, 1.44, 1.16)),
                 ((0.53, 1.31, 1.06), (0.61, 1.21, 1.14), (0.70, 1.24, 1.16))):
        for p, q in zip(line, line[1:]):
            a.tube(p, q, 0.014, INK, 'rubber', sides=5, cap=False)


def tray(a, x, wall, floor, y0, y1, z0, z1, t, col, mat):
    """Shallow open box on the verge side: rim at x, walls back to wall, a dark floor inside."""
    outer = [(y0, z0), (y0, z1), (y1, z1), (y1, z0)]
    inner = [(y0 + t, z0 + t), (y0 + t, z1 - t), (y1 - t, z1 - t), (y1 - t, z0 + t)]
    for k in range(4):
        p, q, u, v = outer[k], outer[(k + 1) % 4], inner[k], inner[(k + 1) % 4]
        out = (0, (p[0] + q[0] - y0 - y1)/2, (p[1] + q[1] - z0 - z1)/2)
        facet(a, [(x,) + p, (x,) + q, (x,) + v, (x,) + u], (-1, 0, 0), col, mat)
        facet(a, [(x,) + p, (x,) + q, (wall,) + q, (wall,) + p], out, col, mat)
        facet(a, [(x,) + u, (x,) + v, (floor,) + v, (floor,) + u], (0, -out[1], -out[2]), col, mat)
    facet(a, [(floor,) + p for p in inner], (-1, 0, 0), INK)


def stores(a, lod):
    if lod:
        block(a, 0.68, 1.06, 1.10, 1.56, 0.88, 1.26, BLUELIGHT, 'paint', 'D')
        block(a, -1.06, -0.66, 1.10, 2.11, 0.87, 1.40, BLUE, 'paint', 'D')
        block(a, -1.145, -1.06, 1.225, 1.625, 0.98, 1.28, DARK, 'trim', 'R')
        for x, y0, y1, z0, z1, col, mat in ((-1.158, 1.2775, 1.5625, 1.025, 1.235, CREAM, 'matte'),
                                            (-1.076, 1.645, 2.045, 0.985, 1.275, GLASS, 'window')):
            facet(a, [(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], (-1, 0, 0), col, mat)
        return
    # offside: oil tank with filler and sight glass, a traffic cone riding on top
    block(a, 0.68, 1.06, 1.10, 1.56, 0.88, 1.26, BLUELIGHT, 'paint', bevel=0.025)
    a.tube((0.75, 1.55, 1.00), (0.75, 1.605, 1.00), 0.04, DARK, 'trim', sides=8)
    block(a, 1.055, 1.072, 1.20, 1.45, 1.03, 1.07, CREAM, 'mark', 'L')
    block(a, 0.80, 1.06, 1.562, 1.585, 0.98, 1.24, RED, 'paint', 'D')
    a.tube((0.93, 1.58, 1.11), (0.93, 1.97, 1.11), 0.10, RED, 'paint', sides=8, top=0.022)
    a.tube((0.93, 1.70, 1.11), (0.93, 1.81, 1.11), 0.084, CREAM, 'mark', sides=8, top=0.062, cap=False)
    # verge side: tall cabinet with the waterproof form box on its outer face, clear lid thrown up above it
    block(a, -1.06, -0.66, 1.10, 2.08, 0.87, 1.40, BLUE, 'paint', 'DU')
    block(a, -1.075, -0.645, 2.08, 2.115, 0.855, 1.41, BLUEDARK, 'paint')
    tray(a, -1.160, -1.055, -1.074, 1.225, 1.625, 0.98, 1.28, 0.014, DARK, 'trim')
    block(a, -1.090, -1.070, 1.255, 1.600, 1.012, 1.248, BOARD, 'paint', 'R')                 # clipboard, form, clip
    block(a, -1.104, -1.086, 1.2775, 1.5625, 1.025, 1.235, CREAM, 'matte', 'R')
    block(a, -1.126, -1.086, 1.560, 1.603, 1.085, 1.175, SILVER, 'metal', 'R')
    block(a, -1.080, -1.055, 1.645, 2.045, 0.985, 1.275, GLASS, 'window', 'R')
    block(a, -1.096, -1.075, 2.000, 2.030, 1.095, 1.165, DARK, 'trim', 'R')
    a.tube((-1.088, 1.635, 0.99), (-1.088, 1.635, 1.27), 0.011, SILVER, 'metal', sides=6)


# ----------------------------------------------------------------------------
# bed: two tracks at y 1.12, a sunk middle, and an open drawer below them (y 0.955 to 1.086, x +-1.045, z to 0.93)
# ----------------------------------------------------------------------------
REAR, FRONT = -3.55, 0.74


def cleat(a, s, x0, x1, z, y0, y1, w0, w1, ends=True):
    """Tread bar across a track with sloped faces and a flat worn top. w0 and w1 are half widths at foot and top."""
    v = [(s*x, y, z + d) for x in (x0, x1) for y, d in ((y0, -w0), (y0, w0), (y1, w1), (y1, -w1))]
    f = [(1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)] + ([(0, 1, 2, 3), (4, 5, 6, 7)] if ends else [])
    solid(a, v, f, WORN, 'metal')


def deck(a, lod):
    hi = lod == 0
    blue, dark, worn = (BLUE, 'paint'), (BLUEDARK, 'paint'), (WORN, 'metal')
    for s in (-1, 1):
        if hi:                                                  # side rave with a worn top corner
            o = [(1.045, 1.12), (1.130, 1.12), (1.155, 1.095), (1.155, 0.985), (1.135, 0.955), (1.045, 0.955)]
            for k, key in enumerate((blue, worn, blue, dark, dark, dark)):
                p, q = o[k], o[(k + 1) % 6]
                facet(a, flip(s, [p + (REAR,), q + (REAR,), q + (1.42,), p + (1.42,)]),
                      (s*((p[0] + q[0])/2 - 1.10), (p[1] + q[1])/2 - 1.0375, 0), *key)
            for cap in (o[:4], o[3:] + o[:1]):
                facet(a, flip(s, [p + (REAR,) for p in cap]), (0, 0, -1), *blue)
            for k in range(6):
                side(a, s, 1.150, 1.169, 0.99, 1.09, -3.17 + 0.80*k, -3.13 + 0.80*k, *dark, 'L')
            for z in (-3.40, -1.15, 0.45, 1.28):
                side(a, s, 1.150, 1.168, 1.015, 1.06, z - 0.045, z + 0.045, AMBER, 'mark', 'L')
            side(a, s, 0.490, 0.522, 1.08, 1.12, REAR, FRONT, *blue, 'D')
        else:
            side(a, s, 1.045, 1.155, 0.955, 1.12, REAR, 1.42, *blue, 'F')
            for z in (-3.35, -1.15, 1.00):
                facet(a, [(s*1.168, y, z + d) for y, d in ((1.01, -0.05), (1.01, 0.05), (1.065, 0.05), (1.065, -0.05))],
                      (s, 0, 0), AMBER, 'mark')
        facet(a, flip(s, [(0.505, 1.106, REAR), (1.045, 1.106, REAR), (1.045, 1.106, FRONT), (0.505, 1.106, FRONT)]),
              (0, 1, 0), STEEL, 'metal')
        x = 0.522 if hi else 0.505                              # rear lip, starting outside the seam angle
        facet(a, flip(s, [(x, 1.086, REAR), (1.045, 1.086, REAR), (1.045, 1.106, REAR), (x, 1.106, REAR)]),
              (0, 0, -1), *worn)
        for k in range(12 if hi else 6):
            if hi:
                cleat(a, s, 0.522, 1.045, -3.47 + 0.36*k, 1.100, 1.12, 0.034, 0.016, False)
            else:
                cleat(a, s, 0.505, 1.045, -3.42 + 0.77*k, 1.100, 1.12, 0.055, 0.030, False)
    x = 0.490 if hi else 0.505                                  # sunk middle, its lip, the floor under the winch
    facet(a, [(-x, 1.090, REAR), (x, 1.090, REAR), (x, 1.090, 0.80), (-x, 1.090, 0.80)], (0, 1, 0), *blue)
    facet(a, [(-x, 1.070, REAR), (x, 1.070, REAR), (x, 1.090, REAR), (-x, 1.090, REAR)], (0, 0, -1), *worn)
    facet(a, [(-1.045, 1.106, FRONT), (1.045, 1.106, FRONT), (1.045, 1.106, 1.42), (-1.045, 1.106, 1.42)], (0, 1, 0), *dark)
    facet(a, [(-1.045, 0.955, 0.93), (1.045, 0.955, 0.93), (1.045, 1.106, 0.93), (-1.045, 1.106, 0.93)], (0, 0, -1), INK)
    if hi:
        for k in range(6):
            block(a, -0.490, 0.490, 1.085, 1.113, -3.22 + 0.70*k, -3.18 + 0.70*k, BLUELIGHT, 'paint', 'DLR')
        block(a, -0.045, 0.045, 1.085, 1.106, REAR + 0.01, FRONT - 0.01, *worn, 'D')          # where the cable runs


def running_gear(a, lod):
    hi = lod == 0
    n, sweep = 7 if hi else 4, 0.14
    for s in (-1, 1):
        side(a, s, 0.38, 0.46, 0.60, 0.895, -3.47, 3.05, STEEL, 'metal', 'U')                 # chassis rail

        def P(r, t, x):
            return (s*x, WR + r*sin(t), ZR + r*cos(t))
        for k in range(n):                                      # rear mudguard
            t, u = (sweep + (pi - 2*sweep)*i/n for i in (k, k + 1))
            facet(a, [P(0.50, t, 0.61), P(0.50, u, 0.61), P(0.50, u, 1.15), P(0.50, t, 1.15)],
                  (0, sin((t + u)/2), cos((t + u)/2)), OXDARK, 'auto')
            facet(a, [P(0.50, t, 1.15), P(0.50, u, 1.15), P(0.46, u, 1.15), P(0.46, t, 1.15)], (s, 0, 0), OXDARK, 'auto')
        side(a, s, 0.60, 1.130, 0.46, 0.935, -1.38, 0.42, OXDARK, 'auto', 'L')                # long locker
        if not hi:
            facet(a, flip(s, [(0.66, 0.13, -2.62), (1.13, 0.13, -2.62), (1.13, 0.93, -2.62), (0.66, 0.93, -2.62)]),
                  (0, 0, -1), INK, 'rubber')
            facet(a, flip(s, [(1.146, 0.50, -1.33), (1.146, 0.50, 0.37), (1.146, 0.885, 0.37), (1.146, 0.885, -1.33)]),
                  (s, 0, 0), OX, 'auto')
            continue
        side(a, s, 0.66, 1.13, 0.13, 0.90, -2.632, -2.612, INK, 'rubber')                     # flap and its weight
        side(a, s, 0.66, 1.13, 0.15, 0.19, -2.646, -2.630, SILVER, 'metal', 'F')
        side(a, s, 1.128, 1.146, 0.50, 0.885, -1.33, 0.37, OX, 'auto', 'L')                   # flat locker door, lettering field
        for z in (-1.05, 0.09):
            side(a, s, 1.144, 1.160, 0.838, 0.866, z - 0.06, z + 0.06, SILVER, 'metal', 'L')
        side(a, s, 1.128, 1.158, 0.902, 0.925, -1.38, 0.42, SILVER, 'metal', 'L')
        side(a, s, 1.128, 1.150, 0.460, 0.485, -1.38, 0.42, DARK, 'trim', 'L')
        for z0, y0, z1, y1 in ((-2.56, 0.52, -2.00, 0.475), (-2.00, 0.475, -1.44, 0.52)):     # leaf spring and clamp
            a.beam((s*0.50, y0, z0), (s*0.50, y1, z1), 0.07, STEEL, 'metal', depth=0.05)
        side(a, s, 0.455, 0.545, 0.40, 0.53, -2.07, -1.93, DARK, 'trim')
    # verge side: pump locker with louvres. Offside: fuel tank with straps and cap
    side(a, -1, 0.60, 1.130, 0.46, 0.935, 0.48, 1.38, OXDARK, 'auto', 'L')
    a.tube((0.86, 0.68, 0.50), (0.86, 0.68, 1.36), 0.235, SILVER, 'metal', sides=12 if hi else 8)
    if not hi:
        block(a, -0.64, 0.64, 0.36, 0.48, -2.06, -1.94, DARK, 'trim', 'LR')
        return
    for y in (0.54, 0.63, 0.72, 0.81):
        side(a, -1, 1.128, 1.148, y, y + 0.045, 0.56, 1.30, OX, 'auto', 'L')
    for z in (0.70, 1.16):
        a.tube((0.86, 0.68, z - 0.022), (0.86, 0.68, z + 0.022), 0.246, DARK, 'trim', sides=12, cap=False)
    a.tube((1.02, 0.84, 0.93), (1.062, 0.882, 0.93), 0.04, DARK, 'trim', sides=8)
    for z in (-3.15, -2.62, -1.30, -0.55, 0.20, 0.95):          # cross-bearers under the drawer
        block(a, -1.12, 1.12, 0.895, 0.948, z - 0.035, z + 0.035, BLUEDARK, 'paint')
    a.tube((-0.66, WR, ZR), (0.66, WR, ZR), 0.055, DARK, 'trim', sides=8, cap=False)          # axle, differential, prop shaft
    a.tube((0, WR, ZR - 0.17), (0, WR + 0.01, ZR + 0.20), 0.16, DARK, 'trim', sides=8, top=0.08)
    a.tube((0, 0.45, -1.82), (0, 0.60, 1.30), 0.035, ZINC, 'metal', sides=6, cap=False)


# ----------------------------------------------------------------------------
# tail: chevron beam below the drawer mouth, lamp bar, plate, stabiliser legs, bed controls
# ----------------------------------------------------------------------------
def tail(a, lod):
    hi = lod == 0
    block(a, -1.15, 1.15, 0.64, 0.92, REAR, -3.47, BLUEDARK, 'paint')
    chevrons(a, 0, 1.145, 0.645, 0.915, -3.566, 0.16 if hi else 0.24)
    block(a, -1.14, 1.14, 0.43, 0.615, -3.545, -3.48, DARK, 'trim')                           # lamp bar
    block(a, -0.25, 0.25, 0.47, 0.58, -3.572, -3.55, YELLOW, 'mark', 'F')                     # number plate
    if not hi:
        for s in (-1, 1):
            for x0, x1, col, mat in ((0.97, 1.10, AMBER, 'mark'), (0.68, 0.95, LAMPRED, 'tail'), (0.56, 0.65, CREAM, 'mark')):
                side(a, s, x0, x1, 0.465, 0.58, -3.585, -3.54, col, mat, 'F')
            side(a, s, 0.61, 0.71, 0.17, 0.90, -3.33, -3.23, STEEL, 'metal', 'U')
            side(a, s, 0.80, 1.13, 0.62, 0.90, -3.24, -2.78, BLUEDARK, 'paint', 'L')
        return
    block(a, -0.285, 0.285, 0.452, 0.598, -3.556, -3.54, INK, 'trim', 'F')
    for s in (-1, 1):
        side(a, s, 0.11, 0.17, 0.588, 0.612, -3.583, -3.54, DARK, 'trim', 'F')                # plate lamps
        side(a, s, 0.53, 1.12, 0.445, 0.600, -3.556, -3.54, SILVER, 'metal', 'F')
        for x, r, n, col, mat in ((1.035, 0.062, 10, AMBER, 'mark'), (0.885, 0.062, 10, LAMPRED, 'tail'),
                                  (0.735, 0.062, 10, LAMPRED, 'tail'), (0.610, 0.045, 8, CREAM, 'mark')):
            lens(a, s*x, 0.5225, -3.55, -3.597, r, n, col, mat)
        side(a, s, 0.38, 0.46, 0.46, 0.66, -3.50, -3.44, STEEL, 'metal', 'U')
        side(a, s, 1.055, 1.140, 0.985, 1.025, -3.564, REAR, DEEPRED, 'tail', 'F')            # reflectors on the raves
        a.tube((s*0.53, 0.935, -3.528), (s*1.02, 0.935, -3.528), 0.018, SILVER, 'metal', sides=8)    # drawer rollers
        # stabiliser: jacket, bright rod, foot, bracket
        a.tube((s*0.66, 0.42, -3.28), (s*0.66, 0.90, -3.28), 0.05, BLUE, 'paint', sides=8)
        a.tube((s*0.66, 0.20, -3.28), (s*0.66, 0.43, -3.28), 0.03, SILVER, 'metal', sides=8, cap=False)
        side(a, s, 0.56, 0.76, 0.17, 0.205, -3.36, -3.20, AMBER, 'paint')
        a.beam((s*0.42, 0.80, -3.28), (s*0.64, 0.80, -3.28), 0.07, BLUEDARK, 'paint', depth=0.10)
        side(a, s, 0.80, 1.130, 0.62, 0.90, -3.24, -2.78, BLUEDARK if s < 0 else OXDARK, 'paint', 'L')
        side(a, s, 1.128, 1.142, 0.645, 0.875, -3.21, -2.81, ZINC if s < 0 else OX, 'metal' if s < 0 else 'auto', 'L')
    for z, col in ((-3.13, RED), (-3.05, INK), (-2.97, INK), (-2.89, YELLOW)):                # bed levers, verge side
        a.beam((-1.138, 0.73, z), (-1.156, 0.835, z), 0.012, SILVER, 'metal')
        block(a, -1.169, -1.145, 0.825, 0.850, z - 0.013, z + 0.013, col, 'paint')


# ----------------------------------------------------------------------------
# ramp: two skids tied into one frame. Running surface y 1.12, only the outside return stands above it
# ----------------------------------------------------------------------------
def ramp(a, lod):
    hi = lod == 0
    a.part('ramp', (0, 1.12, -3.55))
    z0, z1 = -3.556, -7.95                                      # 6 mm of daylight at the hinge line
    kerb = [(1.10, -3.62), (1.15, -3.70), (1.15, -7.52), (1.10, -7.74), (1.045, -7.42), (1.045, -3.62)]
    for s in (-1, 1):
        extrude(a, [(s*1.006, y, z) for y, z in (kerb if hi else kerb[1:3] + kerb[4:])], (s*0.028, 0, 0), AMBER, 'paint')
        if not hi:
            extrude(a, [(s*0.51, y, z) for y, z in ((1.106, z0), (1.106, z1), (1.095, z1), (1.03, -7.50), (1.03, -3.60))],
                    (s*0.50, 0, 0), STEEL, 'metal')
            for k in range(7):
                cleat(a, s, 0.51, 1.01, -3.85 - 0.62*k, 1.100, 1.12, 0.055, 0.030, False)
            continue
        for x in (0.51, 0.985):                                 # side webs, thinning to the toe
            extrude(a, [(s*x, y, z) for y, z in ((1.12, z0), (1.12, z1), (1.100, z1), (1.030, -7.50), (1.030, -3.64),
                                                 (1.070, z0))], (s*0.025, 0, 0), WORN, 'metal')
        facet(a, flip(s, [(0.535, 1.106, z0), (0.985, 1.106, z0), (0.985, 1.106, z1 + 0.02), (0.535, 1.106, z1 + 0.02)]),
              (0, 1, 0), STEEL, 'metal')
        for k in range(24):                                     # teeth
            cleat(a, s, 0.535, 0.985, -3.70 - 0.178*k, 1.100, 1.12, 0.034, 0.014, False)
        side(a, s, 0.535, 0.985, 1.100, 1.12, z1, z1 + 0.05, WORN, 'metal', 'LR')
        for z in (-4.35, -5.10, -6.20, -6.75):
            side(a, s, 0.535, 0.985, 1.045, 1.085, z - 0.025, z + 0.025, BLUEDARK, 'paint', 'LR')
        for x in (0.56, 0.86):                                  # hinge knuckles
            a.tube((s*x, 1.085, -3.590), (s*(x + 0.10), 1.085, -3.590), 0.03, DARK, 'trim', sides=8)
    for z in (-3.80, -5.65, -7.30) if hi else (-3.80, -7.30):   # ties across the pair
        block(a, -0.515, 0.515, 1.045, 1.085, z - 0.03, z + 0.03, BLUE, 'paint', 'LR')


# ----------------------------------------------------------------------------
# far level: one fixed body
# ----------------------------------------------------------------------------
def far(a):
    a.asset('recovery', 2)
    half = [(1.13, 0.45), (1.14, 1.005), (1.14, 1.45), (1.07, 2.36), (0.92, 2.59)]
    rings = [[p + (z,) for p in half] for z in (1.46, 2.14)]
    rings.append([p + (z,) for p, z in zip(half, (3.28, 3.28, 3.28, 3.13, 3.02))])
    rings.append([(0.92, 0.40, 3.56), (0.95, 1.005, 3.54), (0.95, 1.40, 3.52), (0.90, 2.36, 3.335), (0.78, 2.59, 3.12)])
    keys = [(OX, 'auto'), (IVORY, 'auto'), (IVORY, 'auto'), (IVORY, 'auto')]
    glass = (GLASS, 'window')
    for i, (r, q) in enumerate(zip(rings, rings[1:])):
        for k in range(4):
            for s in (-1, 1):
                pts = flip(s, [r[k], r[k + 1], q[k + 1], q[k]])
                facet(a, pts, sub(middle(pts), (0, 1.5, 2.45)), *(glass if i == 1 and k == 2 else keys[k]))
        facet(a, [r[4], q[4]] + flip(-1, [q[4], r[4]]), (0, 1, 0), IVORY, 'auto')
    for r, out in ((rings[0], -1), (rings[-1], 1)):
        for k in range(4):
            facet(a, [r[k], r[k + 1]] + flip(-1, [r[k + 1], r[k]]), (0, 0, out), *(glass if out > 0 and k == 2 else keys[k]))
    block(a, -0.90, 0.90, 0.76, 0.90, 3.53, 3.585, CREAM, 'lamp', 'B')
    block(a, -1.10, 1.10, 0.46, 0.585, -3.59, REAR, LAMPRED, 'tail', 'F')
    block(a, -0.93, 0.93, 2.58, 2.86, 2.69, 2.89, AMBER, 'mark', 'D')
    block(a, -1.155, 1.155, 0.92, 1.12, REAR, 1.45, BLUE, 'paint')
    block(a, -1.14, 1.14, 0.46, 0.925, -1.38, 1.38, OX, 'auto', 'U')
    block(a, -1.14, 1.14, 0.43, 0.925, REAR, -2.75, INK, 'trim', 'U')
    block(a, -1.06, 1.06, 1.12, 1.62, 0.87, 1.40, BLUEDARK, 'paint', 'D')
    block(a, -1.03, 1.03, 2.70, 2.90, 0.745, 0.825, BLUE, 'paint', 'LR')
    chevrons(a, 0, 1.145, 0.645, 0.915, -3.58, 0.48)
    chevrons(a, 0.70, 1.105, 1.98, 2.70, 0.712, 0.40)
    for s in (-1, 1):
        side(a, s, 1.03, 1.11, 1.12, 2.90, 0.745, 0.825, BLUE, 'paint', 'D')
        side(a, s, 0.87, 0.97, 2.89, 3.045, 0.735, 0.835, AMBER, 'mark', 'D')
        side(a, s, 0.86, 1.165, 0, 2*WR, ZF - 0.9*WR, ZF + 0.9*WR, TYRE, 'rubber', 'L')
        side(a, s, 0.64, 1.150, 0, 2*WR, ZR - 0.9*WR, ZR + 0.9*WR, TYRE, 'rubber', 'L')


def create(a):
    for lod in (0, 1):
        a.asset('recovery', lod)
        wheels(a, lod)
        for build in (cab_skin, cab_front, cab_sides, cab_back, rack, winch, stores, deck, running_gear, tail, ramp):
            build(a, lod)
    far(a)
