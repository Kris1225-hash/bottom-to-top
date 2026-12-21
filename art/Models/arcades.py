"""Bottom to Top · group 50 · Milton Keynes, under the arcades: lastcup, freehub, secondspin. LOD 0 and 1, one body each.

Each insert faces +Z with its origin on the floor against the rear of the display, centred across the bay:
x -2.85 to +2.85, y 0 to 2.55, z 0 to 1.44. The opening is x +-2.70, y 0.44 to 2.14 and is left empty for the pane at
z 1.365; only the four small corner fillets of the frame (z 1.44, 0.12 m) cross its corners. All stock and furniture
ends at z 1.29 or less. The fascia face is at z 1.44: fixed dark from y 2.21 to 2.55 (the sign zone x +-2.47,
y 2.23 to 2.47 is unmarked), with a painted lip below it from 2.14 to 2.21 in the shop's own colour.

Live channels: 'door' the jamb faces of the frame · 'trim' the reveals · 'slate' the plinth · 'stone' the display floor
and the coffee counter top · 'wall' the opaque back. Everything else is a fixed colour.
'glow' is used only for the strip under the fascia, the cake plate, the pendant bulb and the desk-lamp bulb.

Triangles, counted by hand, part by part (the figures in square brackets in the code):
  lastcup     754 / 128     (ceilings 860 / 136)
  freehub    1112 / 146     (1200 / 148)
  secondspin  609 / 134     (860 / 136)
"""
from math import cos, sin, pi, tau

CREAM, PETROL, CORAL, ALU = 0xF1DFBF, 0x115866, 0xC54E43, 0x2B3238
INK, STEELC, SILVER, BRASS, SAFFRON, TIMBER, WALNUT = 0x101D28, 0x7F9092, 0xB7C8CD, 0xC9A24A, 0xF4A12C, 0xA9703E, 0x6B4630
RED, SIGNBACK = 0xC2332A, 0x161C21
GLOW = (0xFFE2A8, 'glow')


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def K(c, m='matte'):
    return (c, m)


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


def qf(a, x0, x1, y0, y1, z, key):
    """One quad facing the street."""
    out(a, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], ((x0 + x1)/2, (y0 + y1)/2, z - 1.0), key)


def flat(a, pts, key, ref):
    """Convex polygon as a fan: len - 2 triangles, facing away from ref."""
    for k in range(1, len(pts) - 1):
        out(a, [pts[0], pts[k], pts[k + 1]], ref, key)


def prism(a, sec, x0, x1, key, skip=(), caps=True):
    """Extrude the convex section sec = [(z, y)] from x0 to x1. skip lists edges (i to i+1) left open. 2 triangles an
    edge, len - 2 for each end."""
    n = len(sec)
    c = ((x0 + x1)/2, sum(p[1] for p in sec)/n, sum(p[0] for p in sec)/n)
    for i in range(n):
        if i in skip:
            continue
        (za, ya), (zb, yb) = sec[i], sec[(i + 1) % n]
        out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], c, key)
    if caps:
        for x in (x0, x1):
            flat(a, [(x, y, z) for z, y in sec], key, c)


def hoop(a, c, n, prof, keys, phase=0.0):
    """Ring in the XY plane about c. prof is the closed cross-section [(radius, z offset)]; keys gives one key per
    edge of it, None to leave that edge open. 2 triangles per drawn edge per segment."""
    m = len(prof)
    mr = sum(p[0] for p in prof)/m
    for k in range(n):
        t0, t1 = phase + tau*k/n, phase + tau*(k + 1)/n
        tm = (t0 + t1)/2
        ref = (c[0] + mr*cos(tm), c[1] + mr*sin(tm), c[2])
        for e in range(m):
            if keys[e] is None:
                continue
            (r0, z0), (r1, z1) = prof[e], prof[(e + 1) % m]
            out(a, [(c[0] + r0*cos(t0), c[1] + r0*sin(t0), c[2] + z0), (c[0] + r0*cos(t1), c[1] + r0*sin(t1), c[2] + z0),
                    (c[0] + r1*cos(t1), c[1] + r1*sin(t1), c[2] + z1), (c[0] + r1*cos(t0), c[1] + r1*sin(t0), c[2] + z1)], ref, keys[e])


def spokes(a, c, n, r0, r1, key, phase=0.0):
    """Sparse flat spokes, drawn on both sides 8 mm apart: 4 triangles each."""
    for k in range(n):
        t = phase + tau*k/n
        d, p = (cos(t), sin(t)), (-0.004*sin(t), 0.004*cos(t))
        for dz in (0.004, -0.004):
            z = c[2] + dz
            out(a, [(c[0] + d[0]*r0 - p[0], c[1] + d[1]*r0 - p[1], z), (c[0] + d[0]*r1 - p[0], c[1] + d[1]*r1 - p[1], z),
                    (c[0] + d[0]*r1 + p[0], c[1] + d[1]*r1 + p[1], z), (c[0] + d[0]*r0 + p[0], c[1] + d[1]*r0 + p[1], z)],
                (c[0], c[1], c[2] - 100.0*dz), key)


def shell(a, lod, lip):
    """Frame, plinth, fascia, lit strip and opaque back. 44 triangles close, 20 at the middle level."""
    qf(a, -2.70, 2.70, 0.44, 2.14, 0.02, K('wall'))                                               # [2] the back
    qf(a, -2.85, 2.85, 0.0, 0.44, 1.44, K('slate'))                                               # [2] plinth
    out(a, [(-2.85, 0.44, 0.0), (2.85, 0.44, 0.0), (2.85, 0.44, 1.44), (-2.85, 0.44, 1.44)], (0, 0, 0.7), K('stone', 'stone'))   # [2] floor
    out(a, [(-2.85, 2.14, 0.0), (2.85, 2.14, 0.0), (2.85, 2.14, 1.44), (-2.85, 2.14, 1.44)], (0, 2.5, 0.7), K(CREAM))            # [2] soffit
    for s in (-1, 1):
        qf(a, s*2.70, s*2.85, 0.44, 2.14, 1.44, K('door'))                                        # [4] jamb faces
        out(a, [(s*2.70, 0.44, 0.0), (s*2.70, 0.44, 1.44), (s*2.70, 2.14, 1.44), (s*2.70, 2.14, 0.0)], (s*3.0, 1.3, 0.7), K('trim'))   # [4] reveals
    if lod == 1:
        qf(a, -2.85, 2.85, 2.14, 2.55, 1.44, K(SIGNBACK))                                         # [2]
        qf(a, -2.50, 2.50, 2.06, 2.14, 1.20, GLOW)                                                # [2] the lit strip
        return
    qf(a, -2.85, 2.85, 2.21, 2.55, 1.44, K(SIGNBACK))                                             # [2] sign fascia
    qf(a, -2.85, 2.85, 2.14, 2.21, 1.44, lip)                                                     # [2] painted lip
    for s in (-1, 1):
        for y0, y1, key in ((0.0, 0.44, K('slate')), (0.44, 2.14, K('door')), (2.14, 2.55, K(SIGNBACK))):                         # [12] outer cheeks
            out(a, [(s*2.85, y0, 0.0), (s*2.85, y0, 1.44), (s*2.85, y1, 1.44), (s*2.85, y1, 0.0)], (0, 1.3, 0.7), key)
        for y, dy in ((0.44, 0.12), (2.14, -0.12)):                                               # [4] rounded corners of the frame
            out(a, [(s*2.70, y, 1.44), (s*2.58, y, 1.44), (s*2.70, y + dy, 1.44)], (0, 1.3, 0.0), lip)
    out(a, [(-2.85, 2.55, 0.0), (2.85, 2.55, 0.0), (2.85, 2.55, 1.44), (-2.85, 2.55, 1.44)], (0, 0, 0.7), K(SIGNBACK))            # [2] top
    block(a, -2.50, 2.50, 2.09, 2.14, 1.10, 1.22, GLOW, skip='tlr')                               # [6] the lit strip


# ----------------------------------------------------------------------------
# lastcup: the red machine at the -X end of the counter, the open till beside it, cake stand, tins, pendant
# ----------------------------------------------------------------------------
def lastcup(a, lod):
    shell(a, lod, K(CORAL))
    if lod == 1:
        block(a, -2.56, 0.96, 0.44, 1.35, 0.26, 0.96, K(PETROL), skip='bu')                       # [8] counter
        prism(a, [(0.36, 1.35), (0.36, 1.86), (0.74, 1.89), (0.88, 1.74), (0.80, 1.56), (0.66, 1.35)], -2.15, -1.25, K(RED, 'paint'),
              skip=(0, 5))                                                                        # [16] machine
        block(a, -1.97, -1.87, 1.48, 1.53, 0.74, 1.02, K(INK), skip='bu')                         # [8] one handle
        a.tube((0.45, 1.35, 0.62), (0.45, 1.525, 0.62), 0.06, GLOW[0], 'glow', sides=5, top=0.24)  # [16] cake stand
        block(a, -0.75, -0.25, 1.35, 1.60, 0.40, 0.80, K(ALU), skip='bu')                         # [8] till
        for y in (1.24, 1.60):
            block(a, 0.30, 2.40, y, y + 0.04, 0.02, 0.30, K(TIMBER), skip='btlr')                 # [8] shelves
        for x, y, c in ((0.55, 1.64, CREAM), (1.35, 1.64, PETROL), (1.85, 1.28, SAFFRON)):
            block(a, x - 0.10, x + 0.10, y, y + 0.24, 0.06, 0.26, K(c), skip='bu')                # [24] tins
        a.tube((1.55, 1.86, 0.75), (1.55, 1.70, 0.75), 0.05, CORAL, 'paint', sides=4, top=0.16)    # [12] shade
        block(a, 1.50, 1.60, 1.62, 1.70, 0.70, 0.80, GLOW, skip='bt')                             # [8] bulb
        return
    # counter: dark kick, petrol front with three cream panels, stone top                           [22]
    out(a, [(-2.50, 0.44, 0.90), (0.90, 0.44, 0.90), (0.90, 0.56, 0.90), (-2.50, 0.56, 0.90)], (0, 1, 0), K(INK))
    out(a, [(-2.50, 0.56, 0.90), (0.90, 0.56, 0.90), (0.90, 1.30, 0.90), (-2.50, 1.30, 0.90)], (0, 1, 0), K(PETROL, 'paint'))
    block(a, -2.50, 0.90, 0.44, 1.30, 0.30, 0.90, K(PETROL, 'paint'), skip='fbtu')
    block(a, -2.56, 0.96, 1.30, 1.35, 0.26, 0.96, K('stone', 'stone'), skip='bu')
    for x0, x1 in ((-2.30, -1.40), (-1.20, -0.30), (-0.10, 0.70)):
        qf(a, x0, x1, 0.68, 1.18, 0.915, K(CREAM))
    # the machine: lower body, and a head whose front panel curves through five facets          [222]
    red = K(RED, 'paint')
    block(a, -2.15, -1.25, 1.35, 1.58, 0.36, 0.66, red, skip='btu')                               # [6]
    prism(a, [(0.36, 1.58), (0.36, 1.84), (0.50, 1.89), (0.72, 1.89), (0.83, 1.84), (0.88, 1.75), (0.86, 1.65), (0.78, 1.58)],
          -2.15, -1.25, red, skip=(0,))                                                           # [26]
    block(a, -2.10, -1.30, 1.89, 1.92, 0.40, 0.72, K(BRASS, 'metal'), skip='u')                   # [10] cup rail
    for x in (-1.95, -1.70, -1.45):
        a.tube((x, 1.92, 0.56), (x, 2.00, 0.56), 0.045, CREAM, 'paint', sides=5, top=0.055)        # [48] warming cups
    for x, dx in ((-1.92, -0.10), (-1.48, 0.16)):
        a.tube((x, 1.58, 0.76), (x, 1.50, 0.76), 0.055, BRASS, 'metal', sides=6)                  # [40] brass group heads
        a.beam((x, 1.52, 0.78), (x + dx, 1.50, 1.02), 0.035, INK, 'matte')                        # [24] two handles, set at different angles
    block(a, -2.10, -1.30, 1.35, 1.39, 0.66, 0.92, K(STEELC, 'metal'), skip='bu')                 # [8] drip tray
    a.tube((-1.26, 1.62, 0.70), (-1.14, 1.42, 0.84), 0.012, SILVER, 'metal', sides=4, cap=False)   # [8] steam wand, into the jug
    a.tube((-1.70, 1.74, 0.87), (-1.70, 1.74, 0.895), 0.05, CREAM, 'paint', sides=6)              # [20] pressure dial
    for x in (-2.00, -1.40):
        a.tube((x, 1.80, 0.84), (x, 1.80, 0.90), 0.03, INK, 'matte', sides=5)                     # [32] knobs
    # the open till                                                                              [52]
    block(a, -0.75, -0.25, 1.35, 1.47, 0.40, 0.80, K(ALU), skip='bu')                             # [8]
    prism(a, [(0.50, 1.47), (0.50, 1.60), (0.60, 1.60), (0.80, 1.50), (0.80, 1.47)], -0.72, -0.28, K(CREAM), skip=(0, 4))   # [12] keys
    block(a, -0.60, -0.40, 1.60, 1.74, 0.50, 0.56, K(INK), skip='bu')                             # [8] display
    block(a, -0.72, -0.28, 1.37, 1.44, 0.80, 1.04, K(ALU), skip='but')                            # [6] the drawer, pulled out
    out(a, [(-0.72, 1.44, 0.80), (-0.28, 1.44, 0.80), (-0.28, 1.44, 1.04), (-0.72, 1.44, 1.04)], (-0.5, 0, 0.9), K(INK))    # [2] its dark tray
    for x0, x1, c in ((-0.68, -0.53, 0x7FA06E), (-0.47, -0.32, CREAM)):
        block(a, x0, x1, 1.44, 1.46, 0.84, 1.00, K(c), skip='bu')                                 # [16] notes
    # cups and the milk jug on the counter                                                       [52]
    a.tube((-1.00, 1.35, 0.62), (-1.00, 1.43, 0.62), 0.045, CREAM, 'paint', sides=5, top=0.055)
    a.tube((-0.95, 1.35, 0.78), (-0.95, 1.43, 0.78), 0.045, CORAL, 'paint', sides=5, top=0.055)
    a.tube((-1.12, 1.35, 0.86), (-1.12, 1.47, 0.86), 0.05, STEELC, 'metal', sides=6, top=0.04)
    # the lit cake stand with three pastries                                                     [70]
    a.tube((0.45, 1.35, 0.62), (0.45, 1.50, 0.62), 0.09, BRASS, 'metal', sides=6, top=0.03, cap=False)
    a.tube((0.45, 1.50, 0.62), (0.45, 1.525, 0.62), 0.24, GLOW[0], 'glow', sides=8)
    for x0, x1, z0, z1, c in ((0.31, 0.43, 0.62, 0.74, SAFFRON), (0.47, 0.60, 0.58, 0.70, 0x8A5A3A), (0.39, 0.52, 0.46, 0.57, CORAL)):
        block(a, x0, x1, 1.525, 1.60, z0, z1, K(c), skip='u')
    # two shelves of tins on the back wall                                                       [176]
    for y in (1.24, 1.60):
        block(a, 0.30, 2.40, y, y + 0.04, 0.02, 0.30, K(TIMBER), skip='b')                        # [20]
    for x, y, r, hh, c in ((0.55, 1.64, 0.09, 0.22, CREAM), (0.95, 1.64, 0.08, 0.28, PETROL), (1.35, 1.64, 0.09, 0.20, CORAL),
                           (2.15, 1.64, 0.10, 0.24, SAFFRON), (0.70, 1.28, 0.09, 0.24, PETROL), (1.50, 1.28, 0.08, 0.20, CREAM),
                           (2.20, 1.28, 0.09, 0.26, CORAL)):
        a.tube((x, y, 0.16), (x, y + hh, 0.16), r, c, 'paint', sides=6)                           # [140]
    block(a, 1.62, 1.92, 1.64, 1.86, 0.06, 0.26, K(CREAM, 'paint'), skip='bu')                    # [8]
    block(a, 1.02, 1.28, 1.28, 1.48, 0.06, 0.26, K(SAFFRON, 'paint'), skip='bu')                  # [8]
    # the pendant: cord, closed coral shade, warm bulb                                           [50]
    a.tube((1.55, 2.14, 0.75), (1.55, 1.86, 0.75), 0.008, INK, 'matte', sides=3, cap=False)
    a.tube((1.55, 1.86, 0.75), (1.55, 1.70, 0.75), 0.05, CORAL, 'paint', sides=8, top=0.16)
    a.tube((1.55, 1.72, 0.75), (1.55, 1.64, 0.75), 0.05, GLOW[0], 'glow', sides=5)
    # a stool beyond the counter                                                                 [56]
    a.tube((2.00, 0.44, 0.85), (2.00, 0.47, 0.85), 0.17, STEELC, 'metal', sides=6)
    a.tube((2.00, 0.47, 0.85), (2.00, 1.02, 0.85), 0.025, STEELC, 'metal', sides=4, cap=False)
    a.tube((2.00, 1.02, 0.85), (2.00, 1.09, 0.85), 0.16, CORAL, 'paint', sides=8)
    # a plain roundel on the wall behind the till                                                [10]
    flat(a, [(-0.5 + 0.24*cos(tau*k/8), 1.80 + 0.24*sin(tau*k/8), 0.035) for k in range(8)], K(CREAM), (0, 1.8, -1))
    flat(a, [(-0.5 + 0.13*cos(tau*k/6), 1.80 + 0.13*sin(tau*k/6), 0.050) for k in range(6)], K(CORAL), (0, 1.8, -1))


# ----------------------------------------------------------------------------
# freehub: the road bike side on, on a podium at -X (x -1.99 to -0.31); helmets and a spare rim at +X
# ----------------------------------------------------------------------------
RA, FA, BB, ZB = (-1.65, 0.90), (-0.65, 0.90), (-1.24, 0.83), 0.75
PAINT, RUBBER, RIM = K(SAFFRON, 'paint'), K(0x1A1D20, 'rubber'), K(SILVER, 'metal')


def helmet(a, c, r, key, key2, n=8):
    """A road helmet: two bands and a crown, alternate upper panels in the second colour, closed underneath. 46."""
    R = [[(c[0] + r[0]*f*cos(tau*k/n), c[1] + r[1]*hh, c[2] + r[2]*f*sin(tau*k/n)) for k in range(n)] for hh, f in ((0.0, 1.0), (0.45, 0.9), (0.8, 0.55))]
    top, mid = (c[0] - 0.1*r[0], c[1] + r[1], c[2]), (c[0], c[1] + 0.4*r[1], c[2])
    for k in range(n):
        j = (k + 1) % n
        out(a, [R[0][k], R[0][j], R[1][j], R[1][k]], mid, key)
        out(a, [R[1][k], R[1][j], R[2][j], R[2][k]], mid, key2 if k % 2 == 0 else key)
        out(a, [R[2][k], R[2][j], top], mid, key)
    flat(a, R[0], K(INK), mid)


def freehub(a, lod):
    shell(a, lod, K(PETROL))
    if lod == 1:
        block(a, -2.35, -0.05, 0.44, 0.56, 0.45, 1.05, K(CREAM), skip='bulr')                     # [4] podium
        for ax in (RA, FA):
            hoop(a, (ax[0], ax[1], ZB), 7, [(0.34, 0.0), (0.30, 0.02), (0.30, -0.02)], [RUBBER, None, RUBBER], phase=-pi/2)   # [56]
        # the top and down tubes run on to the axis of the steerer, which runs from the front axle up into the bars
        for p, q in ((BB, (-1.36, 1.40)), ((-1.36, 1.38), (-0.75, 1.42)), (BB, (-0.73, 1.31)), ((-0.76, 1.47), FA), ((-1.36, 1.37), RA), (BB, RA)):
            a.tube((p[0], p[1], ZB), (q[0], q[1], ZB), 0.026, SAFFRON, 'paint', sides=3, cap=False)   # [36] frame
        block(a, -1.50, -1.22, 1.38, 1.56, 0.69, 0.81, K(INK), skip='bu')                         # [8] saddle, down over the seat tube
        a.tube((-0.76, 1.47, 0.55), (-0.76, 1.47, 0.95), 0.03, CREAM, 'matte', sides=3, cap=False)   # [6] bars
        block(a, 0.90, 1.30, 0.44, 1.10, 0.35, 0.75, K(ALU), skip='bu')                           # [8] pedestal
        a.tube((1.10, 1.10, 0.55), (1.10, 1.24, 0.55), 0.15, CORAL, 'paint', sides=4, top=0.02, cap=False)   # [8] helmet
        return
    block(a, -2.35, -0.05, 0.44, 0.56, 0.45, 1.05, K(CREAM), skip='bu')                           # [8] podium
    # wheels: thin tyres over bright rims, eight spokes each, hubs                               [360]
    for ax in (RA, FA):
        c = (ax[0], ax[1], ZB)
        hoop(a, c, 16, [(0.34, 0.0), (0.325, 0.0125), (0.30, 0.0), (0.325, -0.0125)], [RUBBER, RIM, RIM, RUBBER])            # [256]
        spokes(a, c, 8, 0.02, 0.305, RIM, phase=0.2)                                              # [64]
        a.tube((ax[0], ax[1], 0.70), (ax[0], ax[1], 0.80), 0.025, SILVER, 'metal', sides=6)       # [40]
    # frame: one bright triangle, paired stays and fork blades                                   [110]
    P = lambda p, z=ZB: (p[0], p[1], z)
    for p, q, r in ((BB, (-1.36, 1.40), 0.020), ((-1.36, 1.38), (-0.83, 1.42), 0.018), (BB, (-0.80, 1.31), 0.022)):
        a.tube(P(p), P(q), r, SAFFRON, 'paint', sides=5, cap=False)                               # [30]
    a.tube(P((-0.795, 1.27)), P((-0.835, 1.47)), 0.024, SAFFRON, 'paint', sides=5)                # [16] head tube
    for s in (-1, 1):
        a.tube(P((-1.36, 1.37)), P(RA, ZB + s*0.055), 0.010, SAFFRON, 'paint', sides=4, cap=False)                # [16] seat stays
        a.tube(P(BB, ZB + s*0.02), P(RA, ZB + s*0.055), 0.011, SAFFRON, 'paint', sides=4, cap=False)             # [16] chain stays
        a.tube(P((-0.795, 1.27), ZB + s*0.02), P(FA, ZB + s*0.05), 0.012, CREAM, 'paint', sides=4, cap=False)    # [16] fork
    a.tube(P((-1.36, 1.40)), P((-1.385, 1.52)), 0.013, SILVER, 'metal', sides=4, cap=False)       # [8] seat post
    a.tube(P((-0.835, 1.46)), P((-0.72, 1.50)), 0.014, SILVER, 'metal', sides=4, cap=False)       # [8] stem
    # one saddle                                                                                 [22]
    block(a, -1.50, -1.30, 1.52, 1.56, 0.685, 0.815, K(INK))
    block(a, -1.30, -1.20, 1.525, 1.555, 0.725, 0.775, K(INK), skip='l')
    # low drop bars with hoods                                                                   [66]
    a.tube((-0.72, 1.50, 0.55), (-0.72, 1.50, 0.95), 0.013, SILVER, 'metal', sides=5, cap=False)
    for z in (0.56, 0.94):
        a.tube((-0.72, 1.50, z), (-0.60, 1.49, z), 0.013, CREAM, 'matte', sides=4, cap=False)
        a.tube((-0.60, 1.49, z), (-0.68, 1.35, z), 0.013, CREAM, 'matte', sides=4, cap=False)
        a.box((-0.59, 1.52, z), (0.05, 0.09, 0.035), INK, 'rubber')
    # cranks, chainring, pedals, chain and rear cog                                              [140]
    a.tube((-1.24, 0.83, 0.69), (-1.24, 0.83, 0.81), 0.028, SILVER, 'metal', sides=6)             # [20]
    a.tube((-1.24, 0.83, 0.79), (-1.24, 0.83, 0.80), 0.09, SILVER, 'metal', sides=8)              # [28]
    a.beam((-1.24, 0.83, 0.815), (-1.12, 0.72, 0.815), 0.022, SILVER, 'metal')                    # [12]
    a.beam((-1.24, 0.83, 0.685), (-1.36, 0.94, 0.685), 0.022, SILVER, 'metal')                    # [12]
    a.box((-1.11, 0.71, 0.86), (0.09, 0.02, 0.07), INK, 'matte')                                  # [12]
    a.box((-1.37, 0.95, 0.64), (0.09, 0.02, 0.07), INK, 'matte')                                  # [12]
    a.beam((-1.24, 0.915, 0.795), (-1.65, 0.935, 0.795), 0.012, 0x1D232B, 'metal')                # [12]
    a.beam((-1.24, 0.745, 0.795), (-1.65, 0.865, 0.795), 0.012, 0x1D232B, 'metal')                # [12]
    a.tube((-1.65, 0.90, 0.785), (-1.65, 0.90, 0.805), 0.04, SILVER, 'metal', sides=6)            # [20]
    # a display prop from the podium to each end of the rear axle                                [24]
    a.beam((-1.65, 0.90, 0.83), (-1.55, 0.56, 0.90), 0.02, ALU, 'metal')
    a.beam((-1.65, 0.90, 0.67), (-1.55, 0.56, 0.60), 0.02, ALU, 'metal')
    # three helmets on pedestals of different heights                                            [162]
    for x0, x1, top, z0, z1, c, c2 in ((0.35, 0.75, 0.80, 0.55, 0.95, CORAL, CREAM), (0.90, 1.30, 1.10, 0.35, 0.75, PETROL, SAFFRON),
                                       (1.40, 1.80, 0.62, 0.75, 1.15, SAFFRON, INK)):
        block(a, x0, x1, 0.44, top, z0, z1, K(ALU), skip='bu')
        helmet(a, ((x0 + x1)/2, top - 0.01, (z0 + z1)/2), (0.15, 0.13, 0.11), K(c, 'paint'), K(c2, 'paint'))   # bedded 10 mm into its pedestal
    # a spare rim on a stand                                                                     [172]
    block(a, 2.00, 2.40, 0.44, 0.48, 0.50, 0.90, K(ALU), skip='bu')
    a.tube((2.20, 0.48, 0.70), (2.20, 0.95, 0.70), 0.02, ALU, 'metal', sides=4, cap=False)
    hoop(a, (2.20, 1.25, 0.70), 14, [(0.31, 0.0), (0.30, 0.012), (0.28, 0.0), (0.30, -0.012)], [RIM]*4, phase=-pi/2)
    spokes(a, (2.20, 1.25, 0.70), 6, 0.02, 0.285, RIM, phase=0.5)
    a.tube((2.20, 1.25, 0.66), (2.20, 1.25, 0.74), 0.025, SILVER, 'metal', sides=6)
    # the wall: one big triangle behind the bike, a band behind the helmets                      [4]
    out(a, [(-2.30, 1.00, 0.035), (-0.40, 1.00, 0.035), (-1.20, 2.00, 0.035)], (0, 1.5, -1), K(PETROL))
    out(a, [(-1.75, 1.08, 0.050), (-0.95, 1.08, 0.050), (-1.25, 1.50, 0.050)], (0, 1.5, -1), K(CREAM))
    qf(a, 0.30, 2.50, 1.75, 1.90, 0.035, K(CORAL))


# ----------------------------------------------------------------------------
# secondspin: three tiers of sleeves and a sunset on the wall at -X; turntable, lamp, speakers and a lighthouse at +X
# ----------------------------------------------------------------------------
SIN, COS, SLV = 0.4226, 0.9063, 0.31             # sleeves lean back 25 degrees
ROWS = ((0.50, 1.22), (0.80, 0.92), (1.10, 0.62))   # foot of each tier: y, z
PALS = ((PETROL, CORAL, CREAM, SAFFRON), (CREAM, PETROL, CORAL, INK), (CORAL, CREAM, SAFFRON, PETROL), (INK, SAFFRON, CORAL, CREAM),
        (SAFFRON, INK, PETROL, CREAM))


def cover(a, P, d, pal):
    """One sleeve: a ground and an abstract design of flat shapes 12 mm above it. 9, 9, 10, 9, 8 triangles for d 0-4."""
    ref = P(0.5, 0.5, -1.0)
    bg, c1, c2, c3 = [K(c, 'paint') for c in pal]

    def F(pts, key, off=0.024):
        flat(a, [P(u, v, off) for u, v in pts], key, ref)
    F([(0, 0), (1, 0), (1, 1), (0, 1)], bg, 0.012)
    if d == 0:                                                                                     # a low sun over two bars
        F([(0.5 + 0.30*cos(pi*k/4), 0.42 + 0.30*sin(pi*k/4)) for k in range(5)], c1)
        F([(0.12, 0.26), (0.88, 0.26), (0.88, 0.34), (0.12, 0.34)], c2)
        F([(0.22, 0.12), (0.78, 0.12), (0.78, 0.20), (0.22, 0.20)], c3)
    elif d == 1:                                                                                   # a light on its rock
        F([(0.40, 0.12), (0.60, 0.12), (0.56, 0.66), (0.44, 0.66)], c2)
        F([(0.42, 0.66), (0.58, 0.66), (0.58, 0.78), (0.42, 0.78)], c1)
        F([(0.58, 0.72), (0.96, 0.62), (0.96, 0.86)], c3)
        F([(0.06, 0.04), (0.94, 0.04), (0.94, 0.12), (0.06, 0.12)], c3)
    elif d == 2:                                                                                   # two lines of waves, a small sun
        for r, key in ((0, c1), (1, c2)):
            for k in range(3):
                x = 0.10 + 0.27*k + 0.06*r
                F([(x, 0.18 + 0.26*r), (x + 0.24, 0.18 + 0.26*r), (x + 0.12, 0.34 + 0.26*r)], key)
        F([(0.72, 0.80), (0.80, 0.72), (0.88, 0.80), (0.80, 0.88)], c3)
    elif d == 3:                                                                                   # a moon, a horizon, its reflection
        F([(0.36 + 0.17*cos(tau*k/6), 0.66 + 0.17*sin(tau*k/6)) for k in range(6)], c3)
        F([(0.08, 0.30), (0.92, 0.30), (0.92, 0.38), (0.08, 0.38)], c1)
        F([(0.24, 0.27), (0.48, 0.27), (0.36, 0.08)], c2)
    else:                                                                                          # four rays from the ground
        for k in range(4):
            t = pi*(0.2 + 0.2*k)
            F([(0.5, 0.18), (0.5 + 0.55*cos(t - 0.07), 0.18 + 0.55*sin(t - 0.07)), (0.5 + 0.55*cos(t + 0.07), 0.18 + 0.55*sin(t + 0.07))],
              c1 if k % 2 else c2)
        F([(0.06, 0.06), (0.94, 0.06), (0.94, 0.16), (0.06, 0.16)], c3)


def sleeve_at(x, yb, zb, s=SLV, sn=SIN, cs=COS):
    return lambda u, v, off: (x + u*s, yb + v*s*cs + off*sn, zb - v*s*sn + off*cs)


def secondspin(a, lod):
    shell(a, lod, K(CREAM))
    for k, (yb, zb) in enumerate(ROWS):
        if lod == 0:
            block(a, -2.55, -0.40, 0.44, yb, zb - 0.27, zb + 0.03, K(WALNUT), skip='bu')          # [24] stepped risers
            prism(a, [(zb, yb), (zb - 0.14, yb + 0.30), (zb - 0.24, yb + 0.30), (zb - 0.24, yb)], -2.50, -0.45, K(INK), skip=(2, 3))   # [24] stock
        else:
            sec = [(zb, 0.44), (zb, yb), (zb - 0.14, yb + 0.30), (zb - 0.24, yb + 0.30), (zb - 0.24, 0.44)]
            prism(a, sec, -2.50, -0.45, K(WALNUT), skip=(3, 4), caps=False)                       # [18]
            flat(a, [(-0.45, y, z) for z, y in sec], K(WALNUT), (-1.5, yb, zb - 0.1))             # [9] the end seen from mid-window
        for i in range(5):
            P = sleeve_at(-2.45 + 0.41*i, yb, zb)
            if lod == 0:
                cover(a, P, (i + 2*k) % 5, PALS[(i + k) % 5])                                     # [135]
            else:
                flat(a, [P(0, 0, 0.012), P(1, 0, 0.012), P(1, 1, 0.012), P(0, 1, 0.012)], K(PALS[(i + k) % 5][0], 'paint'), P(0.5, 0.5, -1))   # [30]
    back = (0.0, 1.5, -1.0)
    sun = [(-1.5 + 0.42*cos(pi*k/6), 1.50 + 0.42*sin(pi*k/6), 0.035) for k in range(7)]
    if lod == 1:
        flat(a, sun[::2], K(CORAL), back)                                                         # [2] the sunset
        qf(a, 2.15, 2.33, 1.25, 1.95, 0.035, K(CREAM))                                            # [2] the lighthouse
        out(a, [(2.15, 1.90, 0.035), (0.80, 2.02, 0.035), (0.80, 1.84, 0.035)], back, K(SAFFRON))   # [1] its beam
        block(a, 0.55, 2.50, 0.44, 1.05, 0.40, 1.00, K(TIMBER), skip='bur')                       # [6] cabinet
        a.tube((1.36, 1.05, 0.70), (1.36, 1.15, 0.70), 0.20, INK, 'paint', sides=5)               # [16] turntable
        for x in (0.62, 2.10):
            block(a, x, x + 0.36, 1.05, 1.58, 0.50, 0.82, K(TIMBER), skip='bu')                   # [16] speakers
        a.tube((1.90, 1.05, 0.55), (1.56, 1.63, 0.66), 0.02, BRASS, 'metal', sides=3, cap=False)   # [6] lamp
        a.tube((1.56, 1.63, 0.66), (1.50, 1.50, 0.68), 0.03, BRASS, 'metal', sides=3, top=0.09)    # [8]
        return
    # -X wall: a setting sun with three rays                                                     [11]
    flat(a, sun, K(CORAL), back)
    flat(a, [(-1.5 + 0.24*cos(pi*k/4), 1.50 + 0.24*sin(pi*k/4), 0.050) for k in range(5)], K(SAFFRON), back)
    for t in (pi/4, pi/2, 3*pi/4):
        out(a, [(-1.5 + 0.48*cos(t - 0.07), 1.50 + 0.48*sin(t - 0.07), 0.035), (-1.5 + 0.48*cos(t + 0.07), 1.50 + 0.48*sin(t + 0.07), 0.035),
                (-1.5 + 0.58*cos(t), 1.50 + 0.58*sin(t), 0.035)], back, K(CREAM))
    # +X wall: a lighthouse, its beam and a line of waves                                        [12]
    qf(a, 2.15, 2.33, 1.25, 1.95, 0.035, K(CREAM))
    qf(a, 2.15, 2.33, 1.62, 1.74, 0.050, K(CORAL))
    qf(a, 2.13, 2.35, 1.95, 2.05, 0.035, K(SAFFRON))
    out(a, [(2.13, 2.05, 0.035), (2.35, 2.05, 0.035), (2.24, 2.08, 0.035)], back, K(INK))
    out(a, [(2.13, 2.00, 0.035), (0.80, 2.06, 0.035), (0.80, 1.90, 0.035)], back, K(SAFFRON))
    for k in range(4):
        x = 1.02 + 0.26*k
        out(a, [(x, 1.64, 0.035), (x + 0.22, 1.64, 0.035), (x + 0.11, 1.74, 0.035)], back, K(PETROL))
    # cabinet with three dark cubbies                                                            [14]
    block(a, 0.55, 2.50, 0.44, 1.05, 0.40, 1.00, K(TIMBER), skip='bu')
    for x0, x1 in ((0.65, 1.15), (1.25, 1.75), (1.85, 2.40)):
        qf(a, x0, x1, 0.54, 0.95, 1.015, K(WALNUT))
    # turntable: plinth, platter, a record with a label, arm                                     [156]
    block(a, 1.08, 1.72, 1.05, 1.12, 0.46, 0.94, K(PETROL, 'paint'), skip='bu')                   # [8]
    a.tube((1.36, 1.12, 0.70), (1.36, 1.14, 0.70), 0.20, STEELC, 'metal', sides=12)               # [44]
    a.tube((1.36, 1.14, 0.70), (1.36, 1.155, 0.70), 0.185, INK, 'paint', sides=12)                # [44]
    a.tube((1.36, 1.155, 0.70), (1.36, 1.17, 0.70), 0.06, CORAL, 'paint', sides=6)                # [20]
    a.tube((1.62, 1.12, 0.56), (1.62, 1.20, 0.56), 0.03, BRASS, 'metal', sides=5)                 # [16]
    a.beam((1.62, 1.19, 0.56), (1.47, 1.185, 0.80), 0.014, SILVER, 'metal')                       # [12]
    a.box((1.465, 1.178, 0.81), (0.03, 0.02, 0.05), INK, 'matte')                                 # [12]
    # the brass lamp, arched over the record                                                     [68]
    a.tube((1.90, 1.05, 0.55), (1.90, 1.075, 0.55), 0.08, BRASS, 'metal', sides=6)
    a.tube((1.90, 1.075, 0.55), (1.90, 1.50, 0.55), 0.012, BRASS, 'metal', sides=4, cap=False)
    a.tube((1.90, 1.50, 0.55), (1.55, 1.62, 0.66), 0.012, BRASS, 'metal', sides=4, cap=False)
    a.tube((1.56, 1.63, 0.66), (1.50, 1.50, 0.68), 0.03, BRASS, 'metal', sides=6, top=0.09)
    a.tube((1.505, 1.51, 0.68), (1.49, 1.48, 0.685), 0.045, GLOW[0], 'glow', sides=4)
    # a pair of timber speakers                                                                  [104]
    for x in (0.62, 2.10):
        block(a, x, x + 0.36, 1.05, 1.58, 0.50, 0.82, K(TIMBER), skip='bu')
        a.tube((x + 0.18, 1.22, 0.815), (x + 0.18, 1.22, 0.835), 0.12, INK, 'matte', sides=8)
        a.tube((x + 0.18, 1.45, 0.815), (x + 0.18, 1.45, 0.835), 0.05, STEELC, 'metal', sides=5)
    # one sleeve leaning on the cabinet                                                          [17]
    prism(a, [(1.22, 0.44), (1.033, 0.725), (1.013, 0.712), (1.20, 0.427)], 0.62, 0.96, K(CREAM), skip=(2, 3))
    cover(a, sleeve_at(0.62, 0.44, 1.22, 0.34, 0.55, 0.835), 1, PALS[1])


def create(a):
    for name, fn in (('lastcup', lastcup), ('freehub', freehub), ('secondspin', secondspin)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
