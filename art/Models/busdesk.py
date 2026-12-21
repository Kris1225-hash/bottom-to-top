"""Bottom to Top · group 65 · Steel Valley: cabin_wren, the driver's desk of the Wren 24. One level, two parts.

Cabin axes as in cabins.py: origin at the driver's eye, +X right, +Y up, +Z ahead; what the driver sees faces -Z.
  'body'   pivot (0, 0, 0): pod x -0.562..0.494, y -0.67..-0.19, z 0.563..0.96, both ends closed, nothing to the
           left of x -0.562. Binnacle hood to y -0.133 with cheeks at x +-0.166; two blank dial faces at z 0.615,
           centres (+-0.076, -0.223), bezels outside radius 0.0595; radio display face at z 0.585;
           column shroud z >= 0.45 (as on the other cabins, it comes forward of the fascia).
  'wheel'  pivot (0, -0.252, 0.42): upright in the XY plane, column side towards +Z; rim centre line radius 0.172,
           tube 0.018, outer 0.190; three spokes at 200, 270 and 340 degrees and a rounded rectangular horn boss,
           so nothing but the rim is above the 9-3 line.

Left blank for the engine:
  both dial faces inside radius 0.059 from z 0.613
  radio display          x -0.516..-0.268, y -0.292..-0.228, face z 0.585 (same as cabin_work)
  next stop annunciator  x -0.522..-0.262, y -0.1875..-0.1265 (0.260 x 0.061), face z 0.640, centre (-0.392, -0.157)
The annunciator is a small hooded box on the top of the pod at the left end: housing x -0.540..-0.244, y -0.205 to
-0.124, hood x -0.544..-0.240 at y -0.124..-0.118 reaching back to z 0.598, with two short cheeks. Its top is 15 mm
above the instrument hood and well below the horizon line.

Graphite fascia, pebble grey switch consoles (rocker plate under the radio, four rockers by the driver's right
hand), a petrol and marigold band along the foot of the fascia and the stack, green and red door buttons in black
sleeves at (0.255, -0.30) and (0.335, -0.30), narrow slatted grilles, rubber lips. No letters, numbers or marks.
Nothing was run here; about 2,500 triangles by estimate against 5,800.
"""
from math import cos, sin, tau, pi, sqrt

INK, GRAPH, GRAPH2, LOWER, PEBBLE, PETROL, MARI, TEAL = 0x1B2126, 0x2E363D, 0x3B454D, 0x262D33, 0xA9ADA6, 0x134851, 0xF9AE33, 0x2C7C88
BLACK, RUBBER, ALU, RED, GREEN, AMBER, DIAL = 0x0B0E11, 0x14181B, 0x91A29F, 0xD64C3B, 0x2E9B5F, 0xE69132, 0xEDE7CC
WHEEL = (0.0, -0.252, 0.42)
ZF = 0.600                                                                                     # the fascia plane
DIALS = ((-0.076, -0.223), (0.076, -0.223))
X0, X1 = -0.562, 0.494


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


def block(a, x0, x1, y0, y1, z0, z1, c, m='matte', skip='f'):
    """Box by extents. Faces: n near the driver (z0), f far (z1), l, r, t, u. The far face is skipped by default."""
    x0, x1 = min(x0, x1), max(x0, x1)
    y0, y1 = min(y0, y1), max(y0, y1)
    if 'n' not in skip: a.face([(x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)], c, m)
    if 'f' not in skip: a.face([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], c, m)
    if 'l' not in skip: a.face([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], c, m)
    if 'r' not in skip: a.face([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], c, m)
    if 't' not in skip: a.face([(x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0)], c, m)
    if 'u' not in skip: a.face([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], c, m)


def turnz(a, cx, cy, prof, n, keys, face=None, ph=0.0):
    """Turned form about a Z axis through (cx, cy); prof is (radius, z), near face first. face closes the first ring."""
    rings = [[(cx + r*cos(tau*k/n + ph), cy + r*sin(tau*k/n + ph), z) for k in range(n)] for r, z in prof]
    for l in range(len(prof) - 1):
        key = keys[l] if isinstance(keys, list) else keys
        for i in range(n):
            j = (i + 1) % n
            a.face([rings[l][i], rings[l][j], rings[l + 1][j], rings[l + 1][i]], *key)
    if face:
        c = (cx, cy, prof[0][1])
        for i in range(n):
            a.face([c, rings[0][(i + 1) % n], rings[0][i]], *face)


def stud(a, x, y, zb, r, h, n, key, ph=0.0, cap=None):
    """Knob, button or lamp standing h towards the driver from the surface at zb."""
    turnz(a, x, y, [(r, zb - h), (r, zb)], n, key, face=cap or key, ph=ph)


def prism_x(a, x0, x1, prof, keys, ends=None):
    """Profile of (y, z) points run along X. keys: {side index: (colour, material)}; side i joins prof[i] to prof[i+1]."""
    n = len(prof)
    c = ((x0 + x1) / 2, sum(p[0] for p in prof) / n, sum(p[1] for p in prof) / n)
    for i, key in keys.items():
        (ya, za), (yb, zb) = prof[i], prof[(i + 1) % n]
        out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], c, *key)
    for x in (ends or ()):
        pts = [(x, y, z) for y, z in prof]
        for k in range(1, n - 1):
            out(a, [pts[0], pts[k], pts[k + 1]], c, *keys[min(keys)])


def loft(a, st, n, key, cap0=None):
    """Skin over stations (centre, direction in the YZ plane, rx, ry) advancing along their direction."""
    rings = []
    for c, d, rx, ry in st:
        rings.append([(c[0] + rx*cos(tau*(k + 0.5)/n), c[1] + ry*sin(tau*(k + 0.5)/n)*d[2], c[2] - ry*sin(tau*(k + 0.5)/n)*d[1])
                      for k in range(n)])
    for l in range(len(st) - 1):
        for k in range(n):
            j = (k + 1) % n
            a.face([rings[l][k], rings[l][j], rings[l + 1][j], rings[l + 1][k]], *key)
    if cap0:
        for k in range(n):
            a.face([rings[0][(k + 1) % n], rings[0][k], st[0][0]], *cap0)


def chamfers(x0, x1, y0, y1, zn, c):
    """The four 45-degree shoulder facets between a rectangle at depth zn + c and its inset face at zn."""
    return [[(x0, y0, zn + c), (x0, y1, zn + c), (x0 + c, y1 - c, zn), (x0 + c, y0 + c, zn)],
            [(x1, y1, zn + c), (x1, y0, zn + c), (x1 - c, y0 + c, zn), (x1 - c, y1 - c, zn)],
            [(x0, y1, zn + c), (x1, y1, zn + c), (x1 - c, y1 - c, zn), (x0 + c, y1 - c, zn)],
            [(x1, y0, zn + c), (x0, y0, zn + c), (x0 + c, y0 + c, zn), (x1 - c, y0 + c, zn)]]


def pad(a, x0, x1, y0, y1, zb, h, c, key, edge=None):
    """Raised plate standing h off the surface at zb with a chamfered shoulder c wide. Returns the z of its face."""
    zf = zb - h
    block(a, x0, x1, y0, y1, zf + c, zb, *key, skip='nf')
    for q in chamfers(x0, x1, y0, y1, zf, c):
        a.face(q, *(edge or key))
    a.face([(x0 + c, y0 + c, zf), (x0 + c, y1 - c, zf), (x1 - c, y1 - c, zf), (x1 - c, y0 + c, zf)], *key)
    return zf


def rocker(a, x, y, zb, w, h, key, tip=None):
    """Rocker switch in a real gap: dark well, then a two-facet paddle standing off it."""
    block(a, x - w/2 - 0.003, x + w/2 + 0.003, y - h/2 - 0.003, y + h/2 + 0.003, zb - 0.002, zb, BLACK, 'matte')
    block(a, x - w/2, x + w/2, y, y + h/2, zb - 0.009, zb - 0.002, *key)
    block(a, x - w/2, x + w/2, y - h/2, y, zb - 0.006, zb - 0.002, *(tip or key))


def recess(a, x0, x1, y0, y1, dx0, dx1, dy0, dy1, zn, zd, key):
    """A flat face at zn from (x0..x1, y0..y1) round a dark display let in to zd; the display face is 'screen'."""
    for xa, xb, ya, yb in ((x0, dx0, y0, y1), (dx1, x1, y0, y1), (dx0, dx1, dy1, y1), (dx0, dx1, y0, dy0)):
        a.face([(xa, ya, zn), (xa, yb, zn), (xb, yb, zn), (xb, ya, zn)], *key)
    B = (BLACK, 'matte')
    a.face([(dx0, dy0, zd), (dx0, dy0, zn), (dx0, dy1, zn), (dx0, dy1, zd)], *B)
    a.face([(dx1, dy0, zn), (dx1, dy0, zd), (dx1, dy1, zd), (dx1, dy1, zn)], *B)
    a.face([(dx0, dy1, zn), (dx1, dy1, zn), (dx1, dy1, zd), (dx0, dy1, zd)], *B)
    a.face([(dx0, dy0, zn), (dx0, dy0, zd), (dx1, dy0, zd), (dx1, dy0, zn)], *B)
    a.face([(dx0, dy0, zd), (dx0, dy1, zd), (dx1, dy1, zd), (dx1, dy0, zd)], 0x06080A, 'screen')


def grille(a, x0, x1, y0, y1, zb):
    """A narrow ventilation grille: a dark slot with slats along its length."""
    block(a, x0, x1, y0, y1, zb - 0.002, zb, BLACK, 'matte')
    if x1 - x0 > y1 - y0:
        for i in range(2):
            y = y0 + (y1 - y0)*(i + 1)/3
            block(a, x0 + 0.004, x1 - 0.004, y - 0.002, y + 0.002, zb - 0.006, zb - 0.002, GRAPH2, 'matte')
    else:
        for i in range(3):
            x = x0 + (x1 - x0)*(i + 1)/4
            block(a, x - 0.002, x + 0.002, y0 + 0.004, y1 - 0.004, zb - 0.006, zb - 0.002, GRAPH2, 'matte')


# ----------------------------------------------------------------------------
# body
# ----------------------------------------------------------------------------
PROF = [(-0.19, 0.96), (-0.195, 0.70), (-0.205, 0.625), (-0.225, ZF), (-0.44, ZF), (-0.47, 0.625), (-0.67, 0.66), (-0.67, 0.96)]
HOOD_O = [(-0.166, -0.215), (-0.160, -0.170), (-0.120, -0.142), (-0.05, -0.133), (0.05, -0.133), (0.120, -0.142), (0.160, -0.170),
          (0.166, -0.215)]
HOOD_I = [(-0.152, -0.215), (-0.147, -0.176), (-0.112, -0.154), (-0.05, -0.146), (0.05, -0.146), (0.112, -0.154), (0.147, -0.176),
          (0.152, -0.215)]


def dash(a):
    T, F, W = (INK, 'matte'), (GRAPH, 'matte'), (LOWER, 'matte')
    keys = {0: T, 1: T, 2: T, 3: F, 4: W, 5: W, 6: W}
    prism_x(a, X0, -0.166, PROF, keys, ends=(X0,))
    prism_x(a, 0.166, X1, PROF, keys, ends=(X1,))
    prism_x(a, -0.166, 0.166, [(-0.19, 0.96), (-0.197, 0.80), (-0.215, 0.80)], {0: T})
    prism_x(a, -0.166, 0.166, [(-0.312, ZF), (-0.44, ZF), (-0.47, 0.625), (-0.67, 0.66), (-0.67, 0.96)], {0: F, 1: W, 2: W, 3: W})
    for xa, xb in ((X0, -0.166), (0.166, X1)):                                                    # rubber lip along the roll of the top
        block(a, xa, xb, -0.2185, -0.2125, 0.6065, 0.6135, RUBBER, 'rubber')
    block(a, -0.235, X1, -0.438, -0.428, ZF - 0.002, ZF, PETROL, 'paint')                         # petrol and marigold band
    block(a, -0.235, X1, -0.428, -0.423, ZF - 0.002, ZF, MARI, 'paint', skip='fu')
    block(a, X0, X1, -0.60, -0.585, 0.641, 0.647, RUBBER, 'rubber')                               # kick lip on the lower panel


def binnacle(a):
    H, D = (INK, 'matte'), (BLACK, 'matte')
    zl, zp, zb = 0.580, 0.630, 0.80
    n = len(HOOD_O)
    flat = lambda p: (p[0], -0.197 + (p[1] + 0.215) * 0.06)
    for i in range(n - 1):
        (xa, ya), (xb, yb) = HOOD_O[i], HOOD_O[i + 1]
        (ia, ja), (ib, jb) = HOOD_I[i], HOOD_I[i + 1]
        fa, fb = flat(HOOD_O[i]), flat(HOOD_O[i + 1])
        a.face([(xb, yb, zl), (xa, ya, zl), (fa[0], fa[1], zb), (fb[0], fb[1], zb)], *H)
        a.face([(ia, ja, zl), (xa, ya, zl), (xb, yb, zl), (ib, jb, zl)], RUBBER, 'rubber')        # rubber lip facing the driver
        a.face([(ia, ja, zl), (ib, jb, zl), (ib, jb, zp), (ia, ja, zp)], BLACK, 'matte')
        a.face([(0.0, -0.215, zp), (ia, ja, zp), (ib, jb, zp)], *D)
    for s in (-1, 1):
        block(a, s*0.152, s*0.166, -0.312, -0.215, zl, zp, *H)
    block(a, -0.166, 0.166, -0.326, -0.312, zl, zp, *H)
    a.face([(-0.152, -0.312, zp), (-0.152, -0.215, zp), (0.152, -0.215, zp), (0.152, -0.312, zp)], *D)
    for cx, cy in DIALS:
        turnz(a, cx, cy, [(0.064, 0.615), (0.064, zp)], 28, D, face=D)                            # blank dial face
        turnz(a, cx, cy, [(0.0595, 0.615), (0.0605, 0.604), (0.069, 0.604), (0.072, zp)], 28, (PEBBLE, 'matte'))   # pebble bezel
    for i, col in enumerate((0x58D878, AMBER, RED, 0x4E8FD0)):                                    # warning lamps under the dials
        block(a, -0.052 + 0.028*i, -0.034 + 0.028*i, -0.307, -0.297, zp - 0.003, zp, col, 'lit')


def stack(a):
    """The unit to the left of the wheel, 25 mm proud: radio display, rocker console, heater grille, small controls."""
    K, E = (GRAPH2, 'matte'), (RUBBER, 'rubber')
    x0, x1, y0, y1, zn = -0.555, -0.235, -0.52, -0.212, 0.575
    c = 0.006
    block(a, x0, x1, y0, y1, zn + c, ZF, *K, skip='nf')
    for q in chamfers(x0, x1, y0, y1, zn, c):
        a.face(q, *E)
    recess(a, x0 + c, x1 - c, y0 + c, y1 - c, -0.516, -0.268, -0.292, -0.228, zn, 0.585, K)
    for x in (-0.536, -0.2515):                                                                   # volume and tuning
        stud(a, x, -0.262, zn, 0.0125, 0.011, 12, (BLACK, 'matte'))
    zr = pad(a, -0.527, -0.261, -0.373, -0.317, zn, 0.003, 0.002, (PEBBLE, 'matte'), E)           # pebble rocker console
    for i, tip in enumerate((MARI, MARI, TEAL, TEAL, RED)):
        rocker(a, -0.50 + 0.053*i, -0.345, zr, 0.034, 0.040, (GRAPH, 'matte'), tip=(tip, 'paint'))
    grille(a, -0.50, -0.29, -0.424, -0.400, zn)
    stud(a, -0.50, -0.462, zn, 0.012, 0.008, 10, (ALU, 'metal'))                                  # key barrel
    block(a, -0.502, -0.498, -0.470, -0.454, zn - 0.010, zn - 0.008, BLACK, 'matte')
    stud(a, -0.395, -0.462, zn, 0.012, 0.005, 3, (RED, 'lit'), ph=pi/2)                           # hazard
    block(a, -0.315, -0.285, -0.476, -0.448, zn - 0.008, zn, MARI, 'paint')                       # kneel button
    block(a, x0 + c, x1 - c, -0.512, -0.502, zn - 0.002, zn, PETROL, 'paint')
    block(a, x0 + c, x1 - c, -0.502, -0.497, zn - 0.002, zn, MARI, 'paint', skip='fu')


def annunciator(a):
    """Next stop display on the left end of the top, under a little hood."""
    H = (INK, 'matte')
    x0, x1, y0, y1, zf, zd = -0.540, -0.244, -0.205, -0.124, 0.625, 0.640
    recess(a, x0, x1, y0, y1, -0.522, -0.262, -0.1875, -0.1265, zf, zd, (GRAPH, 'matte'))
    block(a, x0, x1, y0, y1, zf, 0.70, *H, skip='ntu')                                            # housing: sides and back
    block(a, x0 - 0.004, x1 + 0.004, y1, y1 + 0.006, 0.598, 0.70, *H, skip='')                    # hood
    for xa, xb in ((x0 - 0.004, x0), (x1, x1 + 0.004)):
        block(a, xa, xb, y0 + 0.020, y1, 0.605, zf, *H, skip='t')                                 # cheeks
    block(a, x0 - 0.004, x1 + 0.004, y1 - 0.003, y1, 0.598, 0.601, RUBBER, 'rubber', skip='ft')   # rubber lip under the hood's edge


def driver_side(a):
    """To the right of the binnacle: grille, door buttons, park knob and a pebble rocker console."""
    grille(a, 0.20, 0.47, -0.262, -0.238, ZF)
    for x, col in ((0.255, GREEN), (0.335, RED)):
        stud(a, x, -0.30, ZF, 0.021, 0.008, 12, (BLACK, 'matte'))                                 # black sleeve
        stud(a, x, -0.30, ZF - 0.008, 0.015, 0.006, 12, (col, 'paint'))                           # the button
        block(a, x - 0.008, x + 0.008, -0.302, -0.298, ZF - 0.0155, ZF - 0.014, DIAL, 'paint')    # a raised bar to find by touch
    stud(a, 0.425, -0.30, ZF, 0.014, 0.012, 10, (BLACK, 'matte'), cap=(MARI, 'paint'))            # park brake knob
    zr = pad(a, 0.205, 0.47, -0.418, -0.340, ZF, 0.004, 0.003, (PEBBLE, 'matte'), (RUBBER, 'rubber'))
    for i, tip in enumerate((MARI, TEAL, TEAL, AMBER)):
        rocker(a, 0.245 + 0.06*i, -0.379, zr, 0.040, 0.044, (GRAPH, 'matte'), tip=(tip, 'paint'))
    grille(a, -0.224, -0.178, -0.42, -0.245, ZF)                                                  # upright grille between stack and binnacle


def column(a):
    d = unit((0.0, -0.24, 0.97))
    loft(a, [((0, -0.259, 0.45), d, 0.048, 0.040), ((0, -0.275, 0.52), d, 0.058, 0.050), ((0, -0.300, 0.62), d, 0.070, 0.062)], 8,
         (INK, 'matte'), cap0=(BLACK, 'matte'))
    for s in (-1, 1):                                                                             # indicator and wiper stalks
        a.beam((s*0.050, -0.264, 0.485), (s*0.150, -0.246, 0.470), 0.011, BLACK, 'matte')
        a.box((s*0.156, -0.245, 0.469), (0.022, 0.016, 0.016), PEBBLE, 'matte')


# ----------------------------------------------------------------------------
# wheel
# ----------------------------------------------------------------------------
def rim(a, R, r, n, m, key):
    cx, cy, cz = WHEEL
    P = lambda t, p: (cx + (R + r*cos(p))*cos(t), cy + (R + r*cos(p))*sin(t), cz + r*sin(p))
    for j in range(n):
        t0, t1 = tau*j/n, tau*(j + 1)/n
        tm = (t0 + t1) / 2
        ref = (cx + R*cos(tm), cy + R*sin(tm), cz)
        for i in range(m):
            p0, p1 = tau*i/m, tau*(i + 1)/m
            out(a, [P(t0, p0), P(t1, p0), P(t1, p1), P(t0, p1)], ref, *key)


def spoke(a, deg, r0, r1, w0, w1, t, zh, key):
    """Spoke from radius r0 at the dished boss (z = zh) out into the rim at radius r1 (z = wheel plane)."""
    cx, cy, cz = WHEEL
    th = deg * tau / 360
    u, v = (cos(th), sin(th)), (-sin(th), cos(th))
    pts = []
    for rr, w, z in ((r0, w0, zh), (r1, w1, cz)):
        for f in (-1.0, 1.0):
            for dz in (-t/2, t/2):
                pts.append((cx + u[0]*rr + v[0]*w*f, cy + u[1]*rr + v[1]*w*f, z + dz))
    c = tuple(sum(p[i] for p in pts) / 8 for i in range(3))
    for q in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
        out(a, [pts[i] for i in q], c, *key)


def rounded(hu, hv, r, seg=2):
    pts = []
    for q, (su, sv) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for k in range(seg + 1):
            t = pi/2*(q + k/seg)
            pts.append((su*(hu - r) + r*cos(t), sv*(hv - r) + r*sin(t)))
    return pts


def cabin_wheel(a):
    cx, cy, cz = WHEEL
    K = (RUBBER, 'rubber')
    rim(a, 0.172, 0.018, 36, 6, K)
    for deg in (200, 340, 270):
        spoke(a, deg, 0.036, 0.164, 0.026, 0.021, 0.018, cz + 0.030, K)
    # the horn boss: a rounded rectangle, 124 x 84 mm, with a petrol shoulder and a marigold press bar
    o = rounded(0.062, 0.042, 0.012)
    rings = [[(cx + x*s, cy + y*s, z) for x, y in o] for s, z in ((0.90, cz + 0.006), (1.0, cz + 0.012), (1.0, cz + 0.040), (0.5, cz + 0.080))]
    mid = (cx, cy, cz + 0.040)
    n = len(o)
    for l, key in enumerate(((PETROL, 'paint'), K, K)):
        for i in range(n):
            j = (i + 1) % n
            out(a, [rings[l][i], rings[l][j], rings[l + 1][j], rings[l + 1][i]], mid, *key)
    for i in range(1, n - 1):
        out(a, [rings[0][0], rings[0][i], rings[0][i + 1]], mid, GRAPH, 'matte')
    block(a, cx - 0.034, cx + 0.034, cy - 0.006, cy + 0.006, cz + 0.004, cz + 0.006, MARI, 'paint')


def create(a):
    a.asset('cabin_wren', 0)
    a.part('body', (0.0, 0.0, 0.0))
    dash(a)
    binnacle(a)
    stack(a)
    annunciator(a)
    driver_side(a)
    column(a)
    a.part('wheel', WHEEL)
    cabin_wheel(a)
    a.part('body', (0.0, 0.0, 0.0))
