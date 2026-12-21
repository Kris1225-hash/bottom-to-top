"""Bottom to Top · group 25 · right-hand driving positions: cabin_road, cabin_sport, cabin_classic, cabin_work.

Cabin axes: origin at the driver's eye, +X right door, +Y up, +Z ahead. Everything the driver sees faces -Z.
One level each, two parts:
  'body'   pivot (0, 0, 0): dash x -1.19..0.46, y -0.61..-0.19, z 0.57..0.92; binnacle hood to y -0.133 with
           cheeks at x +-0.166; two blank dial faces at z 0.615; radio display face at z 0.585; column shroud z >= 0.45
  'wheel'  pivot (0, -0.252, 0.42): authored upright in the XY plane with the column side towards +Z; rim centre
           line radius 0.172; nothing above the 9-3 line but the rim itself

The four interiors share one kit and one set of fixed positions; a style table picks colours, bezels, vents,
switchgear and the wheel. Reserved for the engine and left blank: both dial faces inside radius 0.059 from
z 0.613, and the radio display x -0.516..-0.268, y -0.292..-0.228.
"""
from math import cos, sin, tau, pi, sqrt

INK, INK2, GRAPH, DIAL, ALU, AMBER, RED, MAHOG, ELM = 0x172129, 0x253440, 0x394650, 0xEDE7CC, 0x91A29F, 0xE69132, 0xD64C3B, 0x714433, 0xBB8856
BLACK, CHROME, RUBBER, WALNUT, BLUE, GREEN = 0x0B0E11, 0xC9D2D6, 0x14181B, 0x5A3423, 0x2F6FB5, 0x2E8B6A
WHEEL = (0.0, -0.252, 0.42)
ZF = 0.600                                                                                     # the fascia plane
L, C_ = (-0.076, -0.223), (0.076, -0.223)                                                      # dial centres (tach, speed)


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
    """Turned form about a Z axis through (cx, cy). prof is (radius, z) traced so that the solid lies on the left
    with radius to the right and +z upward (near face outward, then the outer wall away from the driver).
    keys: one (colour, material) or a list per band. face closes the first ring with a disc looking at the driver."""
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


# ----------------------------------------------------------------------------
# kit: dashboard, binnacle, centre stack, vents, switchgear, column
# ----------------------------------------------------------------------------
PROF = [(-0.19, 0.92), (-0.195, 0.70), (-0.205, 0.625), (-0.225, ZF), (-0.44, ZF), (-0.47, 0.625), (-0.61, 0.66), (-0.61, 0.92)]
HOOD_O = [(-0.166, -0.215), (-0.160, -0.170), (-0.120, -0.142), (-0.05, -0.133), (0.05, -0.133), (0.120, -0.142), (0.160, -0.170),
          (0.166, -0.215)]
HOOD_I = [(-0.152, -0.215), (-0.147, -0.176), (-0.112, -0.154), (-0.05, -0.146), (0.05, -0.146), (0.112, -0.154), (0.147, -0.176),
          (0.152, -0.215)]


def dash(a, S):
    T, F, W = (S['top'], 'matte'), (S['fascia'], 'matte'), (S['lower'], 'matte')
    keys = {0: T, 1: T, 2: T, 3: F, 4: W, 5: W, 6: W}
    prism_x(a, -1.19, -0.166, PROF, keys, ends=(-1.19,))
    prism_x(a, 0.166, 0.46, PROF, keys, ends=(0.46,))
    # behind the wheel: padded top behind the hood, then fascia only below the binnacle sill
    prism_x(a, -0.166, 0.166, [(-0.19, 0.92), (-0.197, 0.80), (-0.215, 0.80)], {0: T})
    prism_x(a, -0.166, 0.166, [(-0.312, ZF), (-0.44, ZF), (-0.47, 0.625), (-0.61, 0.66), (-0.61, 0.92)], {0: F, 1: W, 2: W, 3: W})


def binnacle(a, S):
    H, D = (S['hood'], 'matte'), (BLACK, 'matte')
    zl, zp, zb = 0.580, 0.630, 0.80
    n = len(HOOD_O)
    flat = lambda p: (p[0], -0.197 + (p[1] + 0.215) * 0.06)                                     # the hood sinks into the pad at the back
    for i in range(n - 1):
        (xa, ya), (xb, yb) = HOOD_O[i], HOOD_O[i + 1]
        (ia, ja), (ib, jb) = HOOD_I[i], HOOD_I[i + 1]
        fa, fb = flat(HOOD_O[i]), flat(HOOD_O[i + 1])
        a.face([(xb, yb, zl), (xa, ya, zl), (fa[0], fa[1], zb), (fb[0], fb[1], zb)], *H)       # outer skin, facing up and out
        a.face([(ia, ja, zl), (xa, ya, zl), (xb, yb, zl), (ib, jb, zl)], *H)                    # lip facing the driver
        a.face([(ia, ja, zl), (ib, jb, zl), (ib, jb, zp), (ia, ja, zp)], INK, 'matte')         # inner skin, facing into the cowl
        a.face([(0.0, -0.215, zp), (ia, ja, zp), (ib, jb, zp)], *D)                             # plate under the arch
    # cheeks and sill framing the dials, and the dark plate behind them
    for s in (-1, 1):
        block(a, s*0.152, s*0.166, -0.312, -0.215, zl, zp, *H)
    block(a, -0.166, 0.166, -0.326, -0.312, zl, zp, *H)
    a.face([(-0.152, -0.312, zp), (-0.152, -0.215, zp), (0.152, -0.215, zp), (0.152, -0.312, zp)], *D)
    kind, bc, bm = S['bezel']
    for cx, cy in (L, C_):
        # blank dial face at z 0.615 on a short drum; the bezel stays outside radius 0.0595
        turnz(a, cx, cy, [(0.064, 0.615), (0.064, zp)], 28, D, face=D)
        if kind == 'ring':
            turnz(a, cx, cy, [(0.0595, 0.615), (0.0605, 0.604), (0.069, 0.604), (0.072, zp)], 28, (bc, bm))
        else:                                                                                  # tall square bezel
            for dx0, dx1, dy0, dy1 in ((-0.074, -0.066, -0.074, 0.074), (0.066, 0.074, -0.074, 0.074), (-0.066, 0.066, 0.066, 0.074),
                                       (-0.066, 0.066, -0.074, -0.066)):
                block(a, cx + dx0, cx + dx1, cy + dy0, cy + dy1, 0.604, zp, bc, bm)
    for i, col in enumerate((0x58D878, AMBER, RED, 0x4E8FD0)):                                 # warning lamps under the dials
        block(a, -0.052 + 0.028*i, -0.034 + 0.028*i, -0.307, -0.297, zp - 0.003, zp, col, 'lit')


def vent(a, kind, cx, cy, zb, frame, slat):
    n, ph, r = {'round': (20, 0.0, 0.045), 'eyeball': (20, 0.0, 0.036), 'angular': (6, 0.0, 0.050), 'square': (4, pi/4, 0.058)}[kind]
    ri = r * 0.78
    turnz(a, cx, cy, [(ri, zb - 0.004), (ri + 0.002, zb - 0.012), (r, zb - 0.012), (r + 0.003, zb)], n, frame, face=(BLACK, 'matte'), ph=ph)
    if kind == 'eyeball':
        turnz(a, cx, cy, [(0.008, zb - 0.020), (0.020, zb - 0.014), (0.024, zb - 0.004)], 12, frame, face=(BLACK, 'matte'))
        return
    w = ri * (0.62 if kind != 'square' else 0.66)
    for dy in (-0.45, 0.0, 0.45):
        block(a, cx - w, cx + w, cy + ri*dy - 0.003, cy + ri*dy + 0.003, zb - 0.011, zb - 0.004, *slat)
    if kind != 'eyeball':
        stud(a, cx, cy, zb - 0.011, 0.006, 0.004, 6, slat)                                     # direction tab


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


def streak(a, x, y, z, length, rise, w, key):
    """Faceted sliver of wood figure lying along X: a long thin kite facing the driver."""
    a.face([(x, y, z), (x + 0.3*length, y + rise*0.3 + w, z), (x + length, y + rise, z), (x + 0.4*length, y + rise*0.4 - w, z)], *key)


def rocker(a, x, y, zb, w, h, key, tip=None):
    """Rocker switch in a real gap: dark well, then a two-facet paddle standing off it."""
    block(a, x - w/2 - 0.003, x + w/2 + 0.003, y - h/2 - 0.003, y + h/2 + 0.003, zb - 0.002, zb, BLACK, 'matte')
    block(a, x - w/2, x + w/2, y, y + h/2, zb - 0.009, zb - 0.002, *key)
    block(a, x - w/2, x + w/2, y - h/2, y, zb - 0.006, zb - 0.002, *(tip or key))


def toggle(a, x, y, zb, key, guard=None):
    stud(a, x, y, zb, 0.008, 0.004, 8, (ALU, 'metal'))
    a.beam((x, y, zb - 0.004), (x, y + 0.012, zb - 0.030), 0.005, key[0], key[1])
    if guard:
        for dx in (-0.013, 0.013):
            block(a, x + dx - 0.002, x + dx + 0.002, y - 0.012, y + 0.016, zb - 0.026, zb, *guard)


def stack(a, S, kind):
    """Centre audio and heater unit standing 25 mm proud of the fascia, with the radio display let into it."""
    K = (S['stack'], 'matte')
    x0, x1, y0, y1, zn = -0.555, -0.235, -0.52, -0.212, 0.575
    dx0, dx1, dy0, dy1, zd = -0.516, -0.268, -0.292, -0.228, 0.585
    c = 0.006                                                                                  # chamfered shoulder all round the unit
    block(a, x0, x1, y0, y1, zn + c, ZF, *K, skip='nf')
    for q in chamfers(x0, x1, y0, y1, zn, c):
        a.face(q, S['edge'], 'matte')
    fx0, fx1, fy0, fy1 = x0 + c, x1 - c, y0 + c, y1 - c
    for xa, xb, ya, yb in ((fx0, dx0, fy0, fy1), (dx1, fx1, fy0, fy1), (dx0, dx1, dy1, fy1), (dx0, dx1, fy0, dy0)):   # face round the display
        a.face([(xa, ya, zn), (xa, yb, zn), (xb, yb, zn), (xb, ya, zn)], *K)
    B = (BLACK, 'matte')                                                                       # the four returns of the display recess, facing inward
    a.face([(dx0, dy0, zd), (dx0, dy0, zn), (dx0, dy1, zn), (dx0, dy1, zd)], *B)
    a.face([(dx1, dy0, zn), (dx1, dy0, zd), (dx1, dy1, zd), (dx1, dy1, zn)], *B)
    a.face([(dx0, dy1, zn), (dx1, dy1, zn), (dx1, dy1, zd), (dx0, dy1, zd)], *B)
    a.face([(dx0, dy0, zn), (dx0, dy0, zd), (dx1, dy0, zd), (dx1, dy0, zn)], *B)
    a.face([(dx0, dy0, zd), (dx0, dy1, zd), (dx1, dy1, zd), (dx1, dy0, zd)], 0x06080A, 'screen')
    acc = (S['accent'], 'lit' if kind in ('road', 'sport') else 'paint')
    knob = (CHROME, 'metal') if kind == 'classic' else (BLACK, 'matte')
    for x in (-0.536, -0.2515):                                                                # volume and tuning, either side of the display
        stud(a, x, -0.262, zn, 0.0125, 0.014, 12, knob)
    if kind == 'road':
        block(a, -0.49, -0.30, -0.327, -0.305, zn - 0.003, zn, 0x2B3640, 'matte')              # cassette door with its slot
        block(a, -0.47, -0.32, -0.318, -0.313, zn - 0.0045, zn - 0.003, BLACK, 'matte')
        pad(a, -0.497, -0.289, -0.356, -0.334, zn, 0.002, 0.0015, (0x10161B, 'matte'), (S['edge'], 'matte'))   # inset shoulder under the presets
        for i in range(6):                                                                     # amber preset buttons
            block(a, -0.492 + 0.033*i, -0.466 + 0.033*i, -0.352, -0.338, zn - 0.005, zn, *acc)
        for i, x in enumerate((-0.49, -0.395, -0.30)):                                         # three heater dials with index marks
            stud(a, x, -0.42, zn, 0.026, 0.012, 14, (BLACK, 'matte'))
            block(a, x - 0.002, x + 0.002, -0.418, -0.397, zn - 0.0145, zn - 0.012, DIAL, 'paint')
        stud(a, -0.395, -0.372, zn, 0.011, 0.005, 3, (RED, 'lit'), ph=pi/2)                    # hazard
    elif kind == 'sport':
        for i in range(4):                                                                     # guarded toggles
            toggle(a, -0.50 + 0.07*i, -0.345, zn, (ALU, 'metal'), guard=(RED if i == 3 else GRAPH, 'paint'))
        for i, x in enumerate((-0.47, -0.32)):
            stud(a, x, -0.43, zn, 0.030, 0.014, 6, (0x10161B, 'matte'))
            stud(a, x, -0.43, zn - 0.014, 0.012, 0.004, 6, (ALU, 'metal'))
        block(a, -0.42, -0.37, -0.455, -0.405, zn - 0.004, zn, 0x10161B, 'matte')
        stud(a, -0.395, -0.43, zn - 0.004, 0.012, 0.004, 3, (RED, 'lit'), ph=pi/2)
    elif kind == 'classic':
        pad(a, -0.493, -0.291, -0.335, -0.301, zn, 0.002, 0.0015, (0x3A241A, 'paint'), (CHROME, 'metal'))    # chrome-edged button plate
        for sx, sy, ln, rise, col in ((-0.545, -0.362, 0.27, 0.004, 0xA8642E), (-0.50, -0.413, 0.22, -0.003, 0x9A5A2A)):
            streak(a, sx, sy, zn - 0.0015, ln, rise, 0.0035, (col, 'paint'))                   # two richer warm streaks, clear of radio and switches
        for i in range(5):                                                                     # ivory push buttons
            block(a, -0.487 + 0.040*i, -0.457 + 0.040*i, -0.330, -0.306, zn - 0.010, zn, DIAL, 'paint')
        for i in range(5):                                                                     # chrome toggle stems
            toggle(a, -0.515 + 0.06*i, -0.39, zn, (CHROME, 'metal'))
        for x in (-0.47, -0.32):                                                               # two small chrome-ringed auxiliary gauges
            turnz(a, x, -0.455, [(0.024, zn - 0.002), (0.025, zn - 0.008), (0.030, zn - 0.008), (0.031, zn)], 16, (CHROME, 'metal'),
                  face=(BLACK, 'matte'))
    else:
        zr = pad(a, -0.527, -0.261, -0.373, -0.317, zn, 0.003, 0.002, (0x222B31, 'matte'), (S['edge'], 'matte'))   # rocker bank plate
        for i in range(5):                                                                     # row of rockers, one red
            rocker(a, -0.50 + 0.053*i, -0.345, zr, 0.034, 0.040, (GRAPH, 'matte'), tip=((RED, 'paint') if i == 4 else (S['accent'], 'paint')))
        for y in (-0.415, -0.455):                                                             # heater slides
            block(a, -0.50, -0.29, y - 0.004, y + 0.004, zn - 0.002, zn, BLACK, 'matte')
        block(a, -0.44, -0.415, -0.428, -0.402, zn - 0.014, zn - 0.002, S['accent'], 'paint')
        block(a, -0.36, -0.335, -0.468, -0.442, zn - 0.014, zn - 0.002, RED, 'paint')
    block(a, -0.52, -0.27, -0.508, -0.485, zn - 0.002, zn, BLACK, 'matte')                      # cubby mouth


def column(a, S):
    d = unit((0.0, -0.24, 0.97))
    key = (S['top'], 'matte')
    loft(a, [((0, -0.259, 0.45), d, 0.048, 0.040), ((0, -0.275, 0.52), d, 0.058, 0.050), ((0, -0.300, 0.62), d, 0.070, 0.062)], 8, key,
         cap0=(BLACK, 'matte'))
    for s in (-1, 1):                                                                          # indicator and wiper stalks
        a.beam((s*0.050, -0.264, 0.485), (s*0.150, -0.246, 0.470), 0.011, BLACK, 'matte')
        a.box((s*0.156, -0.245, 0.469), (0.022, 0.016, 0.016), GRAPH, 'matte')
    a.beam((0.058, -0.290, 0.52), (0.078, -0.296, 0.515), 0.014, ALU, 'metal')                 # ignition barrel


def cabin_body(a, kind):
    S = STYLES[kind]
    dash(a, S)
    binnacle(a, S)
    stack(a, S, kind)
    column(a, S)
    frame = {'road': (GRAPH, 'matte'), 'sport': (0x0F1418, 'matte'), 'classic': (CHROME, 'metal'), 'work': (0x222B31, 'matte')}[kind]
    slat = {'road': (0x10161B, 'matte'), 'sport': (ALU, 'metal'), 'classic': (BLACK, 'matte'), 'work': (0x10161B, 'matte')}[kind]
    zb = ZF
    if kind == 'classic':
        # wood fascia standing 3 mm off the dash, with a few darker grain slivers
        zb = ZF - 0.003
        zs = zb - 0.0015
        for xa, xb in ((-1.17, -0.575), (0.18, 0.45)):
            block(a, xa, xb, -0.435, -0.232, zb, ZF, ELM, 'paint')
        # figure in the wood: long dark and medium streaks running the length of the passenger panel, kept off the
        # vents, the glovebox lines and the latch; a few shorter ones by the driver's switches
        DK, MD, WM = (MAHOG, 'paint'), (0x9A6A3E, 'paint'), (0xA8642E, 'paint')
        for sx, sy, ln, rise, w, key in ((-1.16, -0.2355, 0.52, 0.001, 0.0020, MD), (-0.99, -0.246, 0.27, -0.003, 0.0025, DK),
                                         (-1.16, -0.328, 0.10, 0.002, 0.0030, DK), (-1.02, -0.330, 0.42, 0.001, 0.0028, WM),
                                         (-1.165, -0.372, 0.13, 0.004, 0.0035, MD), (-1.165, -0.408, 0.12, -0.003, 0.0030, DK),
                                         (-0.71, -0.356, 0.125, 0.003, 0.0032, DK), (-0.705, -0.395, 0.12, -0.002, 0.0030, MD),
                                         (-1.16, -0.4315, 0.13, 0.0005, 0.0018, DK), (-0.98, -0.384, 0.20, 0.004, 0.0030, MD),
                                         (-0.86, -0.405, 0.12, -0.003, 0.0026, DK),
                                         (0.185, -0.2355, 0.25, 0.001, 0.0020, MD), (0.19, -0.330, 0.09, 0.002, 0.0030, DK),
                                         (0.19, -0.420, 0.24, 0.003, 0.0032, DK), (0.30, -0.345, 0.14, -0.002, 0.0026, WM)):
            streak(a, sx, sy, zs, ln, rise, w, key)
    if kind == 'sport':
        for xa, xb in ((-1.17, -0.575), (0.185, 0.45)):                                        # speed stripe in the live paint colour
            block(a, xa, xb, -0.347, -0.335, ZF - 0.003, ZF, 'paint', 'paint')
    # piping along the roll of the padded top (broken by the binnacle), and a shut seam where the passenger
    # panel meets the centre unit
    pk = S['piping']
    for xa, xb in ((-1.19, -0.166), (0.166, 0.46)):
        block(a, xa, xb, -0.2185, -0.2125, 0.6065, 0.6135, pk[0], pk[1])
    a.face([(-0.5835, -0.44, ZF - 0.0015), (-0.5835, -0.226, ZF - 0.0015), (-0.5805, -0.226, ZF - 0.0015), (-0.5805, -0.44, ZF - 0.0015)], BLACK, 'matte')
    # three face vents: passenger door end, beside the stack, driver's door end
    for cx in (-1.09, -0.66, 0.335):
        vent(a, S['vent'], cx, -0.276, zb, frame, slat)
    # passenger side
    if kind == 'work':
        a.tube((-1.00, -0.365, ZF - 0.035), (-0.74, -0.365, ZF - 0.035), 0.011, ALU, 'metal', sides=8)   # grab bar on two stand-offs
        for x in (-0.99, -0.75):
            block(a, x - 0.012, x + 0.012, -0.377, -0.353, ZF - 0.035, ZF, ALU, 'metal')
        block(a, -1.02, -0.72, -0.445, -0.40, ZF - 0.030, ZF, 0x222B31, 'matte')               # tray lip
        block(a, -1.01, -0.73, -0.415, -0.40, ZF - 0.029, ZF - 0.003, BLACK, 'matte', skip='ft')
    else:
        g = (BLACK, 'matte')                                                                   # glovebox lid: four shut lines and a latch
        xa, xb, ya, yb, zg = -1.02, -0.72, -0.43, -0.335, zb - 0.0015
        for x0, x1, y0, y1 in ((xa, xb, ya, ya + 0.003), (xa, xb, yb - 0.003, yb), (xa, xa + 0.003, ya, yb), (xb - 0.003, xb, ya, yb)):
            a.face([(x0, y0, zg), (x0, y1, zg), (x1, y1, zg), (x1, y0, zg)], *g)
        stud(a, -0.87, -0.352, zb, 0.010, 0.006, 10, (CHROME, 'metal') if kind == 'classic' else (GRAPH, 'matte'))
    # driver's switch bank to the right of the binnacle
    if kind == 'sport':
        turnz(a, 0.26, -0.375, [(0.016, zb - 0.006), (0.017, zb - 0.010), (0.024, zb - 0.010), (0.026, zb)], 16, (ALU, 'metal'),
              face=(RED, 'lit'))                                                               # start button
        for x in (0.33, 0.39):
            toggle(a, x, -0.375, zb, (ALU, 'metal'), guard=(GRAPH, 'paint'))
    elif kind == 'classic':
        for x in (0.24, 0.30, 0.36, 0.42):
            toggle(a, x, -0.375, zb, (CHROME, 'metal'))
    else:
        tips = (AMBER, AMBER, RED) if kind == 'road' else (S['accent'], S['accent'], AMBER)
        zr = pad(a, 0.218, 0.422, -0.407, -0.343, zb, 0.004, 0.003, (0x10161B if kind == 'road' else 0x1B2328, 'matte'), (S['edge'], 'matte'))
        for i, x in enumerate((0.25, 0.32, 0.39)):
            rocker(a, x, -0.375, zr, 0.040, 0.044, (GRAPH if kind == 'road' else 0x222B31, 'matte'), tip=(tips[i], 'lit' if kind == 'road' else 'paint'))


# ----------------------------------------------------------------------------
# wheel: upright in the XY plane at z = 0.42, column towards +Z; spokes only below the 9-3 line
# ----------------------------------------------------------------------------
def rim(a, R, r, n, m, tone, stitch=None):
    cx, cy, cz = WHEEL

    def P(t, p, rr=None):
        rr = r if rr is None else rr
        return (cx + (R + rr*cos(p))*cos(t), cy + (R + rr*cos(p))*sin(t), cz + rr*sin(p))

    for j in range(n):
        t0, t1 = tau*j/n, tau*(j + 1)/n
        tm = (t0 + t1) / 2
        ref = (cx + R*cos(tm), cy + R*sin(tm), cz)
        key = tone(j, n)
        for i in range(m):
            p0, p1 = tau*i/m, tau*(i + 1)/m
            out(a, [P(t0, p0), P(t1, p0), P(t1, p1), P(t0, p1)], ref, *key)
        if stitch:
            # one stitch per segment on the inner seam facing the driver, standing 1.5 mm off the grip
            ta, tb, pa, pb, rs = t0 + 0.3*(t1 - t0), t0 + 0.7*(t1 - t0), tau*0.61, tau*0.645, r + 0.0015
            out(a, [P(ta, pa, rs), P(tb, pa, rs), P(tb, pb, rs), P(ta, pb, rs)], ref, *stitch)


def crest(a, pts, z, key):
    """Small flat emblem on a wheel boss: (dx, dy) points round the wheel centre, facing the driver."""
    cx, cy, _ = WHEEL
    out(a, [(cx + x, cy + y, z) for x, y in pts], (cx, cy, z + 1.0), *key)


def spoke(a, deg, r0, r1, w0, w1, t, zh, key, gap=0.0, webs=(), webkey=None):
    """Spoke from radius r0 at the dished hub (z = zh) out into the rim at radius r1 (z = wheel plane).
    gap > 0 makes it two rails with an open slot between them."""
    cx, cy, cz = WHEEL
    th = deg * tau / 360
    u, v = (cos(th), sin(th)), (-sin(th), cos(th))
    rails = [(-1.0, 1.0)] if gap <= 0 else [(-1.0, -gap), (gap, 1.0)]
    for fa, fb in rails:
        pts = []
        for rr, w, z in ((r0, w0, zh), (r1, w1, cz)):
            for f in (fa, fb):
                for dz in (-t/2, t/2):
                    pts.append((cx + u[0]*rr + v[0]*w*f, cy + u[1]*rr + v[1]*w*f, z + dz))
        c = tuple(sum(p[i] for p in pts) / 8 for i in range(3))
        for q in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
            out(a, [pts[i] for i in q], c, *key)
    for f in webs:
        # a short bridge across the slot at fraction f of the spoke, leaving lightening slots either side of it
        rr, w, z = r0 + (r1 - r0)*f, w0 + (w1 - w0)*f, zh + (cz - zh)*f
        pts = []
        for dr in (-0.006, 0.006):
            for fv in (-gap, gap):
                for dz in (-t/2, t/2):
                    pts.append((cx + u[0]*(rr + dr) + v[0]*w*fv, cy + u[1]*(rr + dr) + v[1]*w*fv, z + dz))
        c = tuple(sum(p[i] for p in pts) / 8 for i in range(3))
        for q in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
            out(a, [pts[i] for i in q], c, *(webkey or key))


def cabin_wheel(a, kind):
    cx, cy, cz = WHEEL
    if kind == 'road':
        K = (BLACK, 'matte')
        rim(a, 0.172, 0.018, 40, 6, lambda j, n: K, stitch=(0x7F8C94, 'matte'))                  # stitched inner seam
        crest(a, [(-0.012, 0.0), (0.0, 0.016), (0.012, 0.0), (0.0, -0.016)], cz + 0.0065, (AMBER, 'paint'))      # amber lozenge on the pad
        crest(a, [(-0.005, 0.0), (0.0, 0.007), (0.005, 0.0), (0.0, -0.007)], cz + 0.005, (INK, 'paint'))
        for deg in (194, 346):                                                                 # four soft spokes, all a little below level
            spoke(a, deg, 0.050, 0.166, 0.026, 0.020, 0.016, cz + 0.030, K)
        for deg in (242, 298):
            spoke(a, deg, 0.050, 0.166, 0.022, 0.017, 0.016, cz + 0.030, K)
        turnz(a, cx, cy, [(0.030, cz + 0.008), (0.058, cz + 0.012), (0.070, cz + 0.034), (0.030, cz + 0.080)], 8, [K, (INK2, 'matte'), K],
              face=(INK2, 'matte'), ph=pi/8)                                                   # soft square horn pad
    elif kind == 'sport':
        K, A = (0x101519, 'matte'), (ALU, 'metal')
        rim(a, 0.172, 0.017, 40, 6, lambda j, n: ('paint', 'paint') if j in (9, 10) else K)     # top index in the body colour
        for deg in (188, 352, 270):                                                            # three open spokes
            spoke(a, deg, 0.040, 0.166, 0.024, 0.020, 0.006, cz + 0.022, A, gap=0.45)
        turnz(a, cx, cy, [(0.016, cz + 0.004), (0.040, cz + 0.006), (0.048, cz + 0.024), (0.028, cz + 0.080)], 6, [A, K, K], face=K)
        for pts in ([(-0.011, -0.007), (0.0, 0.012), (0.0, -0.002)], [(0.0, 0.012), (0.011, -0.007), (0.0, -0.002)]):
            crest(a, pts, cz + 0.0025, ('paint', 'paint'))                                     # body-colour chevron, as two triangles
    elif kind == 'classic':
        W, Cm = (WALNUT, 'paint'), (CHROME, 'metal')
        rim(a, 0.172, 0.015, 44, 6, lambda j, n: Cm if j in (0, 21, 22, 32, 33, 43) else W)     # walnut rim with chrome ferrules at the spokes
        for deg in (184, 356, 270):                                                            # thin polished spokes: twin rails bridged
            spoke(a, deg, 0.034, 0.168, 0.020, 0.013, 0.004, cz + 0.026, Cm, gap=0.42,          # twice, leaving three lightening slots
                  webs=(0.38, 0.70), webkey=(0x9FA7A6, 'metal'))                               # the bridges a shade tarnished
        turnz(a, cx, cy, [(0.020, cz + 0.002), (0.032, cz + 0.008), (0.040, cz + 0.026), (0.026, cz + 0.080)], 16, Cm, face=(MAHOG, 'paint'))
        for pts in ([(-0.015, 0.0), (0.0, 0.004), (0.015, 0.0), (0.0, -0.004)], [(-0.004, 0.0), (0.0, 0.015), (0.004, 0.0), (0.0, -0.015)]):
            crest(a, pts, cz + 0.0005, (0xD9B24C, 'metal'))                                    # small brass four-point star on the boss
    else:
        K = (RUBBER, 'rubber')
        acc = (STYLES['work']['accent'], 'paint')
        rim(a, 0.172, 0.020, 36, 6, lambda j, n: K)
        for deg in (200, 340, 270):                                                            # three thick spokes
            spoke(a, deg, 0.060, 0.164, 0.034, 0.026, 0.020, cz + 0.034, K)
        turnz(a, cx, cy, [(0.040, cz + 0.010), (0.074, cz + 0.014), (0.084, cz + 0.040), (0.032, cz + 0.085)], 12, [K, acc, K],
              face=(0x1C2226, 'matte'))
        block(a, cx - 0.030, cx + 0.030, cy - 0.0045, cy + 0.0045, cz + 0.0085, cz + 0.010, BLACK, 'matte')   # mechanical slot across the boss
        crest(a, [(-0.007, 0.012), (0.007, 0.012), (0.0, 0.024)], cz + 0.0085, acc)            # small pointer above it
        for i in range(4):                                                                     # four bright fixings round the pad
            t = tau * (i + 0.5) / 4
            stud(a, cx + 0.057*cos(t), cy + 0.057*sin(t), cz + 0.0125, 0.006, 0.004, 6, (ALU, 'metal'))


STYLES = {
    'road': dict(top=INK, fascia=INK2, lower=GRAPH, stack=0x1E2A33, hood=INK, bezel=('ring', GRAPH, 'matte'), vent='round', accent=AMBER,
                 edge=0x33434F, piping=(0x4A5964, 'matte')),
    'sport': dict(top=0x12181D, fascia=0x1A232B, lower=0x232E37, stack=0x151C22, hood=0x12181D, bezel=('ring', ALU, 'metal'), vent='angular',
                  accent=RED, edge=0x2A363F, piping=('paint', 'paint')),
    'classic': dict(top=0x2A2320, fascia=MAHOG, lower=0x3A2A22, stack=ELM, hood=0x2A2320, bezel=('ring', CHROME, 'metal'), vent='eyeball',
                    accent=DIAL, edge=0xD2A870, piping=(CHROME, 'metal')),
    'work': dict(top=GRAPH, fascia=0x47545C, lower=0x2E3940, stack=0x39464E, hood=GRAPH, bezel=('square', INK, 'matte'), vent='square',
                 accent=BLUE, edge=0x53616A, piping=(BLUE, 'paint')),
}


def create(a):
    for kind in ('road', 'sport', 'classic', 'work'):
        a.asset('cabin_' + kind, 0)
        a.part('body', (0.0, 0.0, 0.0))
        cabin_body(a, kind)
        a.part('wheel', WHEEL)
        cabin_wheel(a, kind)
        a.part('body', (0.0, 0.0, 0.0))
