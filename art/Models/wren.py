"""Bottom to Top · group 63 · Steel Valley: wren, the Wren 24 low-entry midibus. LOD 0, 1 and 2.

Metres. +Z forward, +X the UK driver's side, +Y up. Origin on the ground under the centre of the body.

Parts (levels 0 and 1; level 2 is 'body' only)
  body       (0, 0, 0)
  frontL     (-1.003, 0.401,  1.341)    frontR  (+1.003, 0.401,  1.341)
  rearL      (-1.003, 0.401, -2.172)    rearR   (+1.003, 0.401, -2.172)     radius 0.401, tyre 0.228 wide
  entryFore  (-1.154, 0.329, 3.155)     the leaf from z 2.597 to 3.155
  entryAft   (-1.154, 0.329, 2.039)     the leaf from z 2.039 to 2.597
  Each leaf is 0.558 wide, 0.048 deep (x -1.155 to -1.107) and runs from y 0.329 to 2.379. With both removed the
  opening x -1.154, z 2.039 to 3.155, y 0.329 to 2.379 is completely clear, and so is the floor behind it.

Body: sides at x +-1.154 from z -3.52 to +3.25; rear face z -3.665 with chamfered corners; rounded nose to z 3.665;
bumpers, plates and lamps stand out to z +-3.68. Roof crown y 2.96; roof pods to y 3.155. Mirrors to x +-1.32.
Wheel openings: radius 0.46 about each wheel centre, open below the axle line. The dark well runs in to x 0.62 at the
front (room for about 40 degrees of lock) and x 0.80 at the rear. Nothing else is inside a well: the floor, deck,
lining and underside are all cut round it, and the cabin wheel box (opaque top at y 0.92) sits outside it.

Near level: a hollow body. Walls 54 mm thick with the glass 14 mm inside the outer skin; floor at y 0.329 from the
nose back to z -1.55, a step at y 0.555 and the engine deck at y 0.78 to the rear wall (z -3.58); dark lined ceiling at y 2.50;
wheel boxes inside; a dash cowl with a binnacle (no steering wheel or column); a yellow bell pole by the entrance and
two bell rails under the ceiling (x +-0.62, y 2.14, z -1.48 to +1.85 only, clear of the rear deck). The entrance floor (x -1.09 to -0.50) is a non-slip panel with a yellow nosing at
the kerb edge. Nothing stands between the entrance and the aisle.
  +X service door: part of the body. Wall to y 1.176, glass above to 2.322, a black seal round z 1.959 to 3.031,
  y 0.51 to 2.322, and a handle. Nothing is behind its glass but the open cab.

Lamps and blanks
  headlamps ('lamp')   two each side, centres (+-0.74, 0.86) and (+-0.36, 0.86), faces at z 3.680 and 3.675
  tail lanterns ('tail') three each side at x +-0.88, y 0.80 / 1.04 / 1.28, faces at z -3.680
  number plates ('mark', one quad each) 0.522 x 0.112, centre y 0.70: front z 3.679 (12 mm off a plinth on the
  curved nose), rear z -3.679 (14 mm off the flat rear face)
  destination displays (ink, flat, centred on y 2.58): front 1.72 x 0.33 at z 3.525; rear 1.37 x 0.28 at z -3.677
  Put the lit text at z 3.527 in front and z -3.679 at the rear.

Livery: petrol skirt 0x134851 to y 0.62, ivory 0xF2DEB3 above, charcoal 0x20262B pillars and reveals, tinted glass
('window'). The rising flash on each side is live 'paint' (auto), 12 mm proud, from the skirt at z -1.60 up to the
window sill at z +0.55, with a thin second stripe ahead of it.

Triangles, estimated by hand: about 4,100 near, 900 middle, 156 far (ceilings 6,800 / 1,550 / 264).
"""
from math import cos, sin, sqrt, pi, tau

IVORY, PETROL, CHAR, INK, TYRE, SILVER, STEEL = 0xF2DEB3, 0x134851, 0x20262B, 0x0B0F14, 0x14181D, 0xB7C8CD, 0x344754
GLASSC, YELLOW, AMBER, RED, FLOORC, LINING, GRIP = 0x1E3A44, 0xF2C230, 0xF4A12C, 0xB3261E, 0x3A4248, 0x1B2024, 0x2A2F33
IV, PT, CH, GL, WELL, FLASH = (IVORY, 'auto'), (PETROL, 'auto'), (CHAR, 'matte'), (GLASSC, 'window'), (INK, 'matte'), ('paint', 'auto')
W, XI, XG = 1.154, 1.10, 1.14
YS, Y1, YW0, YW1, YC = 0.26, 0.62, 1.098, 2.326, 2.60
YFL, YDK, YCE = 0.329, 0.78, 2.50
WX, WR, WW, ZFA, ZRA, AR = 1.003, 0.401, 0.228, 1.341, -2.172, 0.46
ZSR, ZSF, ZREAR = -3.52, 3.25, -3.665
CORE = (0.0, 1.45, 0.0)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key, toward=False):
    """Triangle or quad wound to look away from the point c, or towards it."""
    pts = [p for i, p in enumerate(pts) if p not in pts[:i]]
    if len(pts) < 3:
        return
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if (dot(n, sub(cen(pts), c)) < 0) != toward:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents, 2 triangles a face; skip any of f b l r t u (front +Z, back, left -X, right, top, under)."""
    x0, x1 = min(x0, x1), max(x0, x1)
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    faces = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
             'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
             't': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for f in 'fblrtu':
        if f not in skip:
            out(a, faces[f], c, key)


def side_skip(s, letters):
    """Skip letters written for the +X side, mirrored for -X."""
    return letters if s > 0 else letters.replace('l', '#').replace('r', 'l').replace('#', 'r')


def ext(a, pts, key):
    """A face of the outer shell: it looks away from the middle of the cabin."""
    out(a, pts, CORE, key)


def lin(a, pts, key):
    """A face of the lining: it looks into the cabin."""
    out(a, pts, CORE, key, True)


def sq(a, s, x, z0, z1, y0, y1, key, inside=False):
    """A flat piece of a side: x fixed, z0 to z1, y0 to y1."""
    (lin if inside else ext)(a, [(s*x, y0, z0), (s*x, y0, z1), (s*x, y1, z1), (s*x, y1, z0)], key)


def tube(a, p, q, r, key, n, cap=False, top=None):
    a.tube(p, q, r, key[0], key[1], sides=n, top=top, cap=cap)


def mirrored(half):
    """Half outline from the +X side to the centre line, made whole."""
    return list(half) + [(-x, y, z) for x, y, z in reversed(half[:-1])]


def bands(a, A, B, key):
    """Quads between two outlines of equal length; key may be a function of the segment index."""
    for i in range(len(A) - 1):
        k = key(i) if callable(key) else key
        if k:
            ext(a, [A[i], A[i + 1], B[i + 1], B[i]], k)


# ----------------------------------------------------------------------------
# wheels
# ----------------------------------------------------------------------------
def wheel(a, c, s, lod):
    """Tyre and steel wheel revolved about the X axle at c; s = +1 puts the face on +X."""
    n, r, h = (16, WR, WW/2) if lod == 0 else (8, WR, WW/2)
    R, M, D = (TYRE, 'rubber'), (SILVER, 'metal'), (STEEL, 'metal')
    if lod == 0:
        prof = [(-h, 0.0, WELL), (-h, 0.62*r, R), (-h + 0.03, r, R), (h - 0.03, r, R), (h, 0.86*r, R), (h, 0.60*r, M), (h - 0.02, 0.55*r, D),
                (h - 0.075, 0.50*r, D), (h - 0.075, 0.27*r, M), (h - 0.03, 0.22*r, M), (h - 0.03, 0.0, None)]
    else:
        prof = [(-h, 0.0, R), (-h, r, R), (h, r, R), (h, 0.60*r, M), (h - 0.05, 0.50*r, D), (h - 0.05, 0.0, None)]
    rings = [[(c[0] + s*xo, c[1] + rad*cos(tau*k/n), c[2] + rad*sin(tau*k/n)) for k in range(n)] for xo, rad, _ in prof]
    for j in range(len(prof) - 1):
        mid = (c[0] + s*(prof[j][0] + prof[j + 1][0])/2, c[1], c[2])
        rm = (prof[j][1] + prof[j + 1][1])/2
        for k in range(n):
            k1 = (k + 1) % n
            t = tau*(k + 0.5)/n
            q = [rings[j][k], rings[j][k1], rings[j + 1][k1], rings[j + 1][k]]
            # the profile runs with the solid on its right, so each band looks away from a point just to that side
            dx, dr = prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1]
            m = sqrt(dx*dx + dr*dr)
            ex, er = 0.01*dr/m, -0.01*dx/m
            behind = (mid[0] + s*ex, c[1] + (rm + er)*cos(t), c[2] + (rm + er)*sin(t))
            out(a, q, behind, prof[j][2])
    if lod == 0:
        x0, x1 = c[0] + s*(h - 0.03), c[0] + s*(h - 0.012)
        tube(a, (x0, c[1], c[2]), (x1, c[1], c[2]), 0.045, (STEEL, 'metal'), 8, cap=True)          # hub cap
        for k in range(10):                                                                       # wheel nuts
            t = tau*(k + 0.5)/10
            p = (c[1] + 0.165*r*cos(t), c[2] + 0.165*r*sin(t))
            tube(a, (x0, p[0], p[1]), (c[0] + s*(h - 0.016), p[0], p[1]), 0.009, (SILVER, 'metal'), 6, cap=True)
        for k in range(8):                                                                        # hand holes in the dish
            t = tau*k/8
            p = (c[1] + 0.385*r*cos(t), c[2] + 0.385*r*sin(t))
            tube(a, (c[0] + s*(h - 0.075), p[0], p[1]), (c[0] + s*(h - 0.069), p[0], p[1]), 0.022, WELL, 6, cap=True)


# ----------------------------------------------------------------------------
# sides
# ----------------------------------------------------------------------------
def arch(a, s, zc, lod, floor):
    """A wheel opening: the skin round it, the returns into a dark well, and (near) the wheel box inside the cabin."""
    dzs = (-0.46, -0.4045, -0.30, -0.15, 0.0, 0.15, 0.30, 0.4045, 0.46) if lod == 0 else (-0.46, -0.4045, 0.0, 0.4045, 0.46)
    arc = [(zc + d, WR + sqrt(max(AR*AR - d*d, 0.0))) for d in dzs]
    xin = 0.62 if zc > 0 else 0.80                                                                # the steered pair gets room for full lock
    wc = (s*WX, WR, zc)
    for (za, ya), (zb, yb) in zip(arc, arc[1:]):
        if max(ya, yb) <= Y1 + 1e-6:                                                               # the two short end pieces lie in the skirt
            ext(a, [(s*W, ya, za), (s*W, yb, zb), (s*W, Y1, zb), (s*W, Y1, za)], PT)
            sq(a, s, W, za, zb, Y1, YW0, IV)
        else:
            ext(a, [(s*W, ya, za), (s*W, yb, zb), (s*W, YW0, zb), (s*W, YW0, za)], IV)
        out(a, [(s*W, ya, za), (s*W, yb, zb), (s*xin, yb, zb), (s*xin, ya, za)], wc, WELL, True)   # the roof of the well
    for z in (zc - AR, zc + AR):
        out(a, [(s*W, YS, z), (s*W, WR, z), (s*xin, WR, z), (s*xin, YS, z)], wc, WELL, True)       # its ends, below the axle line
    wall = [(s*xin, YS, zc - AR), (s*xin, YS, zc + AR)] + [(s*xin, y, z) for z, y in reversed(arc)]
    for i in range(1, len(wall) - 1):
        out(a, [wall[0], wall[i], wall[i + 1]], (0.0, WR, zc), WELL)                               # its back wall
    if lod == 0:
        # the box in the cabin: inner wall, two ends and an opaque top; no bottom, and nothing of it inside the well
        block(a, s*(xin - 0.02), s*XI, floor, 0.92, zc - 0.52, zc + 0.52, (FLOORC, 'matte'), skip=side_skip(s, 'ru'))
        k, xl = (AR + 0.035)/AR, s*(W + 0.012)                                                    # a dark lip round the opening
        for (za, ya), (zb, yb) in zip(arc, arc[1:]):
            ext(a, [(xl, ya, za), (xl, yb, zb), (xl, WR + (yb - WR)*k, zc + (zb - zc)*k), (xl, WR + (ya - WR)*k, zc + (za - zc)*k)], CH)
        for d in (-1, 1):
            sq(a, s, W + 0.012, zc + d*AR, zc + d*(AR + 0.035), YS, WR, CH)


def side(a, s, lod):
    kerb = s < 0
    # below the windows: skirt and ivory, between the wheel openings (and, on the kerb side, up to the entrance)
    spans = [(ZSR, ZRA - AR), (ZRA + AR, ZFA - AR)] + ([(ZFA + AR, 2.039), (3.155, ZSF)] if kerb else [(ZFA + AR, ZSF)])
    for z0, z1 in spans:
        sq(a, s, W, z0, z1, YS, Y1, PT)
        sq(a, s, W, z0, z1, Y1, YW0, IV)
    arch(a, s, ZFA, lod, YFL)
    arch(a, s, ZRA, lod, YDK)
    # the window band: charcoal pillars, glass 14 mm inside the skin
    pillars = [(ZSR, -3.25), (-2.05, -1.97), (-0.77, -0.69), (0.51, 0.59)] + ([(1.79, 2.039), (3.155, ZSF)] if kerb else [(1.79, 1.959), (3.031, ZSF)])
    for z0, z1 in pillars:
        if lod == 0:
            block(a, s*XI, s*W, YW0, YW1, z0, z1, CH, skip='tu')
        else:
            sq(a, s, W, z0, z1, YW0, YW1, CH)
    sq(a, s, XG if lod == 0 else W - 0.004, -3.25, 1.79, YW0, YW1, GL)
    if kerb:
        sq(a, s, W, ZSR, 2.039, YW1, YC, IV)                                                      # cantrail, stepped over the entrance
        sq(a, s, W, 2.039, 3.155, 2.379, YC, IV)
        sq(a, s, W, 3.155, ZSF, YW1, YC, IV)
        sq(a, s, W, 2.039, 3.155, YS, YFL, PT)                                                    # the sill under the entrance
    else:
        sq(a, s, W, ZSR, ZSF, YW1, YC, IV)
        # the service door: wall to y 1.176, glass above, a black seal round it, a handle
        sq(a, s, W, 1.959, 3.031, YW0, 1.176, IV)
        sq(a, s, XG if lod == 0 else W - 0.004, 1.959, 3.031, 1.176, YW1, GL)
        if lod == 0:
            out(a, [(s*XI, 1.176, 1.959), (s*XI, 1.176, 3.031), (s*W, 1.176, 3.031), (s*W, 1.176, 1.959)], (0.0, -5.0, 0.0), CH)   # top of the door wall
            for z0, z1, y0, y1 in ((1.959, 1.984, 0.51, 2.322), (3.006, 3.031, 0.51, 2.322), (1.984, 3.006, 0.51, 0.535), (1.984, 3.006, 1.151, 1.176)):
                sq(a, s, W + 0.012, z0, z1, y0, y1, WELL)
            a.box((s*(W + 0.02), 1.02, 2.10), (0.04, 0.05, 0.16), SILVER, 'metal')
    # the flash: live paint, rising towards the front, and a thin stripe ahead of it
    for q in ([(-1.60, 0.30), (-0.95, 0.30), (0.55, 1.08), (-0.10, 1.08)], [(-0.80, 0.30), (-0.62, 0.30), (0.88, 1.08), (0.70, 1.08)]):
        ext(a, [(s*(W + 0.012), y, z) for z, y in q], FLASH)
    if lod == 1:
        if kerb:
            sq(a, s, 1.06, 2.039, 3.155, YFL, 2.379, WELL)                                        # a dark recess behind the leaves
        return
    # repeat lamps: a small amber lantern ahead of the front wheel, a red one at the tail
    for zc, key in ((3.12 if not kerb else 1.93, (AMBER, 'lit')), (-3.36, (RED, 'tail'))):
        lant = [(zc - 0.045, 0.94), (zc + 0.045, 0.94), (zc + 0.045, 1.03), (zc, 1.075), (zc - 0.045, 1.03)]
        P = [(s*(W + 0.012), y, z) for z, y in lant]
        for i in range(1, 4):
            ext(a, [P[0], P[i], P[i + 1]], key)
    # lining: lower wall, sill, head, upper wall
    # (over each wheel box the wall starts at the box top, so nothing of it hangs in the wheel well)
    lows = [(-3.58, -2.692, YDK), (-2.692, -1.652, 0.92), (-1.652, -1.55, YDK), (-1.55, 0.82, YFL), (0.82, 1.86, 0.92)]
    lows += [(1.86, 2.039, YFL), (3.155, ZSF, YFL)] if kerb else [(1.86, ZSF, YFL)]
    # side detail: an engine bay vent ahead of the tail, a cantrail seam and two skirt seams
    sq(a, s, W + 0.012, -3.20, -2.75, 0.66, 0.98, WELL)
    for k in range(4):
        a.box((s*(W + 0.012), 0.71 + 0.075*k, -2.975), (0.024, 0.03, 0.41), CHAR, 'matte')
    sq(a, s, W + 0.006, ZSR, 2.039 if kerb else ZSF, 2.40, 2.408, CH)
    for z in (-1.20, 0.25):
        sq(a, s, W + 0.006, z, z + 0.008, YS, Y1, CH)
    for z0, z1, y0 in lows:
        sq(a, s, XI, z0, z1, y0, YW0, (IVORY, 'matte'), True)
    zend = 2.039 if kerb else ZSF
    lin(a, [(s*XI, YW0, -3.58), (s*XI, YW0, zend), (s*XG, YW0, zend), (s*XG, YW0, -3.58)], CH)   # sill, inside the glass
    ext(a, [(s*XG, YW0, -3.25), (s*XG, YW0, 1.79), (s*W, YW0, 1.79), (s*W, YW0, -3.25)], CH)     # and outside it
    out(a, [(s*XI, YW1, -3.58), (s*XI, YW1, zend), (s*W, YW1, zend), (s*W, YW1, -3.58)], (0.0, 3.5, 0.0), CH)   # head of the windows
    if kerb:
        sq(a, s, XI, -3.58, 2.039, YW1, YCE, (LINING, 'matte'), True)
        sq(a, s, XI, 2.039, 3.155, 2.379, YCE, (LINING, 'matte'), True)
        sq(a, s, XI, 3.155, ZSF, YW1, YCE, (LINING, 'matte'), True)
        # the entrance: head and both jambs of the opening
        out(a, [(-W, 2.379, 2.039), (-W, 2.379, 3.155), (-XI, 2.379, 3.155), (-XI, 2.379, 2.039)], (-1.12, 3.0, 2.6), CH)
        for z, away in ((2.039, 1.5), (3.155, 3.6)):
            out(a, [(-W, YFL, z), (-W, 2.379, z), (-XI, 2.379, z), (-XI, YFL, z)], (-1.12, 1.3, away), CH)
    else:
        sq(a, s, XI, -3.58, ZSF, YW1, YCE, (LINING, 'matte'), True)
        sq(a, s, XI, 1.959, 3.031, YW0, 1.176, (IVORY, 'matte'), True)


# ----------------------------------------------------------------------------
# roof, nose and tail
# ----------------------------------------------------------------------------
ROOF = ((1.154, 2.60), (1.12, 2.76), (0.98, 2.88), (0.62, 2.94), (0.0, 2.96))
PLAN = ((1.154, 3.25, 0.0), (1.10, 3.45, 0.35), (0.92, 3.585, 0.70), (0.55, 3.65, 0.95), (0.0, 3.665, 1.0))    # x, z, how much it leans back


def nose(y, lean):
    return mirrored([(x, y, z - lean*w) for x, z, w in PLAN])


def roof_and_ends(a, lod):
    R0 = mirrored([(x, y, 3.00) for x, y in ROOF])
    RB = mirrored([(x, y, -3.45) for x, y in ROOF])
    bands(a, RB, R0, IV)                                                                          # the roof, in eight long strips
    R1 = mirrored([(1.154, 2.60, 3.25), (1.12, 2.76, 3.22), (0.98, 2.87, 3.26), (0.62, 2.925, 3.30), (0.0, 2.94, 3.31)])
    HEAD = mirrored([(1.154, 2.60, 3.25), (1.10, 2.70, 3.39), (0.92, 2.75, 3.466), (0.55, 2.76, 3.4885), (0.0, 2.76, 3.495)])
    bands(a, R0, R1, IV)
    bands(a, R1, HEAD, IV)                                                                        # the dome over the cab
    A, B, C, D = nose(0.30, 0.0), nose(Y1, 0.0), nose(1.15, 0.0), nose(2.30, 0.15)
    bands(a, A, B, PT)
    bands(a, B, C, IV)
    bands(a, C, D, lambda i: CH if i in (0, 7) else GL)                                           # the big curved screen between two corner posts
    bands(a, D, HEAD, IV)
    # bumper: a charcoal band standing 15 mm proud round the nose, with a top ledge
    F0, F1 = [(x, 0.30, z + 0.015) for x, y, z in A], [(x, 0.52, z + 0.015) for x, y, z in A]
    L1 = [(x, 0.52, z) for x, y, z in A]
    bands(a, F0, F1, CH)
    for i in range(8):
        out(a, [F1[i], F1[i + 1], L1[i + 1], L1[i]], (0.0, -1.0, 3.0), CH)
    # the deep destination box: one flat inky face, returned into the header
    block(a, -0.86, 0.86, 2.415, 2.745, 3.44, 3.525, (INK, 'matte'), skip='b')
    # tail: flat rear face with chamfered corners, roof drawn down to it
    TOP = mirrored([(1.154, 2.60, ZSR), (1.06, 2.70, -3.64), (0.93, 2.79, ZREAR), (0.58, 2.84, ZREAR), (0.0, 2.85, ZREAR)])
    bands(a, TOP, RB, IV)
    for s in (-1, 1):
        k = (s*1.04, 2.60, ZREAR)
        P = [(s*x, y, z) for x, y, z in ((1.154, 2.60, ZSR), (1.06, 2.70, -3.64), (0.93, 2.79, ZREAR))]
        ext(a, [P[0], P[1], k], IV)
        ext(a, [P[1], P[2], k], IV)
        for y0, y1, key in ((YS + 0.04, Y1, PT), (Y1, 1.45, IV), (1.45, 2.34, CH), (2.34, 2.60, IV)):   # the chamfered corner
            ext(a, [(s*W, y0, ZSR), (s*1.04, y0, ZREAR), (s*1.04, y1, ZREAR), (s*W, y1, ZSR)], key)
        ext(a, [(s*0.80, 1.45, ZREAR), (s*1.04, 1.45, ZREAR), (s*1.04, 2.34, ZREAR), (s*0.80, 2.34, ZREAR)], CH)   # rear window posts
    ext(a, [(-1.04, 0.30, ZREAR), (1.04, 0.30, ZREAR), (1.04, Y1, ZREAR), (-1.04, Y1, ZREAR)], PT)
    ext(a, [(-1.04, Y1, ZREAR), (1.04, Y1, ZREAR), (1.04, 1.45, ZREAR), (-1.04, 1.45, ZREAR)], IV)
    ext(a, [(-0.80, 1.45, ZREAR + 0.015), (0.80, 1.45, ZREAR + 0.015), (0.80, 2.34, ZREAR + 0.015), (-0.80, 2.34, ZREAR + 0.015)], GL)   # back glass, inset
    edge = [(1.04, 2.60), (0.93, 2.79), (0.58, 2.84), (0.0, 2.85), (-0.58, 2.84), (-0.93, 2.79), (-1.04, 2.60)]
    for (xa, ya), (xb, yb) in zip(edge, edge[1:]):
        ext(a, [(xa, 2.34, ZREAR), (xb, 2.34, ZREAR), (xb, yb, ZREAR), (xa, ya, ZREAR)], IV)
    block(a, -1.02, 1.02, 0.30, 0.52, ZREAR - 0.015, ZREAR, CH, skip='fu')                        # rear bumper, 15 mm proud
    ext(a, [(-0.685, 2.44, -3.677), (0.685, 2.44, -3.677), (0.685, 2.72, -3.677), (-0.685, 2.72, -3.677)], (INK, 'matte'))   # rear destination
    out(a, [(-0.60, YS + 0.02, ZSR), (0.60, YS + 0.02, ZSR), (0.60, YS + 0.02, ZSF), (-0.60, YS + 0.02, ZSF)], (0.0, 1.0, 0.0), WELL)   # underside, between the wells


def lamps_and_plates(a, lod):
    n = 10 if lod == 0 else 6
    for s in (-1, 1):
        for x, zf, r in ((0.74, 3.680, 0.105), (0.36, 3.675, 0.075)):                              # two round headlamps a side
            if lod == 0:
                tube(a, (s*x, 0.86, zf - 0.075), (s*x, 0.86, zf - 0.012), r + 0.022, CH, n, cap=True)
            tube(a, (s*x, 0.86, zf - 0.07), (s*x, 0.86, zf), r, (0xFFF6DC, 'lamp'), n, cap=True)
        for i, y in enumerate((0.80, 1.04, 1.28)):                                                 # the lantern motif: three to a side at the tail
            lant = [(s*0.88 - 0.07, y - 0.075), (s*0.88 + 0.07, y - 0.075), (s*0.88 + 0.07, y + 0.04), (s*0.88, y + 0.095), (s*0.88 - 0.07, y + 0.04)]
            if lod == 0:
                back = [(s*0.88 + (x - s*0.88)*1.32, y + (yy - y - 0.01)*1.32 + 0.01, -3.672) for x, yy in lant]
                for k in range(1, 4):
                    ext(a, [back[0], back[k], back[k + 1]], CH)
            P = [(x, yy, -3.680) for x, yy in lant]
            for k in range(1, 4):
                ext(a, [P[0], P[k], P[k + 1]], (RED, 'tail') if i != 1 else (AMBER, 'lit'))        # brake, indicator, tail
        if lod == 0:
            a.box((s*0.86, 2.70, ZREAR - 0.005), (0.10, 0.04, 0.02), RED, 'lit')                  # high marker lamps
    if lod == 0:
        for k in range(4):                                                                        # louvres on the engine heat vent
            a.box((0.0, 3.10, -2.86 + 0.14*k), (0.70, 0.02, 0.05), CHAR, 'matte')
    block(a, -0.28, 0.28, 0.63, 0.77, 3.62, 3.667, CH, skip='b')                                  # a plinth on the curved nose for the plate
    ext(a, [(-0.261, 0.644, 3.679), (0.261, 0.644, 3.679), (0.261, 0.756, 3.679), (-0.261, 0.756, 3.679)], (0xF4F4EE, 'mark'))
    ext(a, [(-0.261, 0.644, -3.679), (0.261, 0.644, -3.679), (0.261, 0.756, -3.679), (-0.261, 0.756, -3.679)], (0xF4F4EE, 'mark'))


def trimmings(a, lod):
    """Mirrors on solid mounts, roof pods, and at the near level wipers, rear grilles and a lantern either side of the screen."""
    for s in (-1, 1):
        a.box((s*1.15, 2.20, 3.215), (0.06, 0.14, 0.07), CHAR, 'matte')                           # mount on the corner post
        a.beam((s*1.16, 2.22, 3.23), (s*1.275, 2.05, 3.42), 0.035, CHAR, 'matte', depth=0.035)    # arm
        a.box((s*1.285, 1.90, 3.44), (0.07, 0.36, 0.17), CHAR, 'matte')                           # head, to x 1.32
        if lod == 0:
            out(a, [(s*1.26, 1.75, 3.343), (s*1.31, 1.75, 3.343), (s*1.31, 2.05, 3.343), (s*1.26, 2.05, 3.343)], (s*1.285, 1.9, 3.6), (SILVER, 'metal'))
    for z0, z1, top, hw in ((0.55, 1.85, 3.155, 0.62), (-3.05, -2.25, 3.10, 0.50)):               # roof pods: battery cooler, engine heat vent
        y0 = 2.93
        sec = [(z0, y0), (z0 + 0.10, top), (z1 - 0.10, top), (z1, y0)]
        c = (0.0, y0, (z0 + z1)/2)
        for i in range(3):
            (za, ya), (zb, yb) = sec[i], sec[i + 1]
            out(a, [(-hw, ya, za), (hw, ya, za), (hw, yb, zb), (-hw, yb, zb)], c, (0xD9D3C4, 'auto'))
        for sx in (-1, 1):
            out(a, [(sx*hw, y, z) for z, y in sec], c, (0xD9D3C4, 'auto'))
    if lod == 1:
        return
    for x0, x1 in ((0.10, 0.55), (-0.62, -0.17)):                                                  # wipers on the screen
        tube(a, (x0, 1.16, 3.66), (x0, 1.19, 3.675), 0.02, CH, 6, cap=True)
        a.beam((x0, 1.18, 3.668), (x1, 1.72, 3.615), 0.018, INK, 'rubber')
    for x0 in (-0.74, 0.16):                                                                      # rear heat management: two louvred grilles
        block(a, x0, x0 + 0.58, 0.86, 1.34, ZREAR - 0.006, ZREAR, WELL, skip='f')
        for k in range(5):
            y = 0.90 + 0.09*k
            block(a, x0 + 0.02, x0 + 0.56, y, y + 0.045, ZREAR - 0.014, ZREAR - 0.006, CH, skip='f')
    for s in (-1, 1):                                                                             # an amber marker sunk into each corner of the nose
        a.box((s*1.0, 0.88, 3.52), (0.10, 0.16, 0.07), AMBER, 'lit')


# ----------------------------------------------------------------------------
# inside (near level only)
# ----------------------------------------------------------------------------
def inside(a):
    floor, grip = (FLOORC, 'matte'), (GRIP, 'matte')
    up = lambda pts, key: out(a, pts, (0.0, -5.0, 0.0), key)
    Q = lambda x0, x1, z0, z1, y: [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]
    up(Q(-XI, XI, -1.55, 0.82, YFL), floor)                                                       # the level floor, cut round the wheel boxes
    up(Q(-0.60, 0.60, 0.82, 1.86, YFL), floor)
    up(Q(-XI, XI, 1.86, 2.039, YFL), floor)
    up(Q(-0.50, XI, 2.039, 3.155, YFL), floor)
    up(Q(-XI, XI, 3.155, 3.30, YFL), floor)
    up(Q(-1.09, -0.50, 2.039, 3.155, YFL), grip)                                                  # non-slip entrance, level with the kerb edge
    up(Q(-W, -1.09, 2.039, 3.155, YFL), (YELLOW, 'matte'))                                        # its yellow nosing
    up(Q(-XI, XI, -3.58, -2.692, YDK), floor)                                                     # engine deck over the rear axle, cut likewise
    up(Q(-0.78, 0.78, -2.692, -1.652, YDK), floor)
    up(Q(-XI, XI, -1.652, -1.55, YDK), floor)
    lin(a, [(-XI, YFL, -1.55), (XI, YFL, -1.55), (XI, YDK, -1.55), (-XI, YDK, -1.55)], (LINING, 'matte'))   # its riser
    block(a, -0.45, 0.45, YFL, 0.555, -1.55, -1.27, floor, skip='bu')                             # one step up to it in the aisle
    block(a, -0.45, 0.45, 0.555, 0.565, -1.32, -1.27, (YELLOW, 'matte'), skip='u')                # with a yellow nosing
    out(a, Q(-XI, XI, -3.58, 3.30, YCE), (0.0, 9.0, 0.0), (LINING, 'matte'))                      # the dark lined ceiling
    for y0, y1, x0, x1 in ((YDK, 1.45, -XI, XI), (2.34, YCE, -XI, XI), (1.45, 2.34, -XI, -0.80), (1.45, 2.34, 0.80, XI)):
        lin(a, [(x0, y0, -3.58), (x1, y0, -3.58), (x1, y1, -3.58), (x0, y1, -3.58)], (IVORY, 'matte'))   # rear wall round the back glass
    block(a, -1.08, 1.08, YFL, 1.12, 3.30, 3.44, CH, skip='flru')                                 # dash cowl under the screen
    # a binnacle on the cowl; the steering wheel, column and dash are the game's
    a.box((0.546, 1.17, 3.36), (0.42, 0.12, 0.10), INK, 'matte')
    # the bell pole by the entrance (clear of the 0.62 m path) and two bell rails under the ceiling
    a.tube((-0.52, YFL, 1.95), (-0.52, YCE, 1.95), 0.018, YELLOW, 'paint', sides=6, cap=False)
    a.box((-0.52, 1.25, 1.95), (0.06, 0.09, 0.06), RED, 'paint')
    for s in (-1, 1):
        # the rail stops at z -1.48, ahead of the raised rear deck (which starts at z -1.55), with a fixing at each end
        a.tube((s*0.62, 2.14, -1.48), (s*0.62, 2.14, 1.85), 0.016, YELLOW, 'paint', sides=5, cap=True)
        for z in (-1.45, 0.2, 1.82):
            a.tube((s*0.62, 2.14, z), (s*0.62, YCE, z), 0.012, YELLOW, 'paint', sides=4, cap=False)
        for z in (-1.45, 1.82):
            a.box((s*0.62, YCE - 0.01, z), (0.06, 0.02, 0.06), YELLOW, 'paint')                   # ceiling plates of the end fixings
        a.box((s*0.62, 2.11, -0.7), (0.05, 0.05, 0.08), RED, 'paint')
        a.box((s*0.62, 2.11, 0.9), (0.05, 0.05, 0.08), RED, 'paint')


# ----------------------------------------------------------------------------
# entrance leaves
# ----------------------------------------------------------------------------
def leaf(a, z0, z1, lod):
    """One tall glass leaf: x -1.155 (outside) to -1.107, y 0.329 to 2.379."""
    xo, xi, y0, y1 = -1.155, -1.107, YFL, 2.379
    if lod == 1:
        block(a, xo + 0.004, xi, y0, y1, z0, z1, CH)
        out(a, [(xo, 0.72, z0 + 0.05), (xo, 0.72, z1 - 0.05), (xo, 2.30, z1 - 0.05), (xo, 2.30, z0 + 0.05)], (0.0, 1.4, 2.6), GL)
        return
    f = 0.045
    for x, away in ((xo, True), (xi, False)):                                                     # each face: frame, kick panel, glass
        ref = (0.0 if away else -5.0, 1.4, (z0 + z1)/2)
        for q, key in (([(z0, y0), (z1, y0), (z1, 0.66), (z0, 0.66)], PT), ([(z0, 2.30), (z1, 2.30), (z1, y1), (z0, y1)], CH),
                       ([(z0, 0.66), (z0 + f, 0.66), (z0 + f, 2.30), (z0, 2.30)], CH), ([(z1 - f, 0.66), (z1, 0.66), (z1, 2.30), (z1 - f, 2.30)], CH),
                       ([(z0 + f, 0.66), (z1 - f, 0.66), (z1 - f, 0.72), (z0 + f, 0.72)], CH), ([(z0 + f, 0.72), (z1 - f, 0.72), (z1 - f, 2.30), (z0 + f, 2.30)], GL)):
            out(a, [(x, y, z) for z, y in q], ref, key)
    block(a, xo, xi, y0, y1, z0, z1, (INK, 'rubber'), skip='lr')                                  # its four rubber edges


# ----------------------------------------------------------------------------
# far level
# ----------------------------------------------------------------------------
def far(a):
    zc0, zc1 = ZSR, 3.25
    for s in (-1, 1):
        for y0, y1, key in ((YS, Y1, PT), (Y1, YW0, IV), (YW0, YW1, GL), (YW1, YC, IV)):
            sq(a, s, W, zc0, zc1, y0, y1, key)
            ext(a, [(s*W, y0, zc0), (s*1.04, y0, ZREAR), (s*1.04, y1, ZREAR), (s*W, y1, zc0)], key if key != GL else CH)
            ext(a, [(s*W, y0, zc1), (s*0.75, y0, 3.64 - (0.12 if y0 > YW0 else 0.0)), (s*0.75, y1, 3.64 - (0.12 if y0 >= YW0 else 0.0)), (s*W, y1, zc1)], key)
        ext(a, [(s*(W + 0.012), 0.30, -1.60), (s*(W + 0.012), 0.30, -0.95), (s*(W + 0.012), 1.08, 0.55), (s*(W + 0.012), 1.08, -0.10)], FLASH)
        ext(a, [(s*W, YC, zc0), (s*W, YC, zc1), (s*0.75, 2.94, zc1), (s*0.75, 2.94, zc0)], IV)
        for z in (ZFA, ZRA):
            a.box((s*WX, WR, z), (WW, 2*WR, 1.7*WR), TYRE, 'rubber')
        sq(a, s, W + 0.006, 2.039 if s < 0 else 1.959, 3.155 if s < 0 else 3.031, 0.40, 2.33, CH)   # the door seam on each side
    ext(a, [(-0.75, 2.94, zc0), (0.75, 2.94, zc0), (0.75, 2.94, zc1), (-0.75, 2.94, zc1)], IV)
    for y0, y1, key in ((YS, Y1, PT), (Y1, YW0, IV), (YW0, YW1, GL), (YW1, YC, IV)):
        ext(a, [(-1.04, y0, ZREAR), (1.04, y0, ZREAR), (1.04, y1, ZREAR), (-1.04, y1, ZREAR)], key if key != GL else CH)
        lean = 0.12 if y0 >= YW0 else 0.0
        ext(a, [(-0.75, y0, 3.64 - (lean if y0 > YW0 else 0.0)), (0.75, y0, 3.64 - (lean if y0 > YW0 else 0.0)), (0.75, y1, 3.64 - lean), (-0.75, y1, 3.64 - lean)], key)
    ext(a, [(-1.04, YC, ZREAR), (1.04, YC, ZREAR), (0.75, 2.94, zc0), (-0.75, 2.94, zc0)], IV)
    ext(a, [(-0.75, YC, 3.52), (0.75, YC, 3.52), (0.75, 2.94, zc1), (-0.75, 2.94, zc1)], IV)
    for s in (-1, 1):
        ext(a, [(s*W, YC, zc0), (s*1.04, YC, ZREAR), (s*0.75, 2.94, zc0)], IV)
        ext(a, [(s*W, YC, zc1), (s*0.75, YC, 3.52), (s*0.75, 2.94, zc1)], IV)
    ext(a, [(-0.86, 2.415, 3.535), (0.86, 2.415, 3.535), (0.86, 2.745, 3.535), (-0.86, 2.745, 3.535)], (INK, 'matte'))
    ext(a, [(-0.685, 2.44, -3.677), (0.685, 2.44, -3.677), (0.685, 2.72, -3.677), (-0.685, 2.72, -3.677)], (INK, 'matte'))
    for s in (-1, 1):
        ext(a, [(s*0.30, 0.76, 3.655), (s*0.72, 0.76, 3.655), (s*0.72, 0.96, 3.655), (s*0.30, 0.96, 3.655)], (0xFFF6DC, 'lamp'))
        ext(a, [(s*0.80, 0.72, -3.68), (s*0.96, 0.72, -3.68), (s*0.96, 1.37, -3.68), (s*0.80, 1.37, -3.68)], (RED, 'tail'))
    block(a, -0.62, 0.62, 2.93, 3.155, 0.55, 1.85, (0xD9D3C4, 'auto'), skip='u')


def create(a):
    for lod in (0, 1):
        a.asset('wren', lod)
        for s in (1, -1):
            side(a, s, lod)
        roof_and_ends(a, lod)
        lamps_and_plates(a, lod)
        trimmings(a, lod)
        if lod == 0:
            inside(a)
        for name, s, z in (('frontL', -1, ZFA), ('frontR', 1, ZFA), ('rearL', -1, ZRA), ('rearR', 1, ZRA)):
            a.part(name, (s*WX, WR, z))
            wheel(a, (s*WX, WR, z), s, lod)
        a.part('entryFore', (-1.154, 0.329, 3.155))
        leaf(a, 2.597, 3.155, lod)
        a.part('entryAft', (-1.154, 0.329, 2.039))
        leaf(a, 2.039, 2.597, lod)
    a.asset('wren', 2)
    far(a)
