"""Bottom to Top · group 59 · Milton Keynes city arts trail: lanternegress, lightmosaic, railfrieze.
LOD 0 and 1, one body each. Metres, +Y up. Each panel lies against the wall plane z 0 and faces +Z; its origin is
the bottom centre on the facade; nothing stands more than 0.09 off the wall. The backs are not drawn.

lanternegress · x +-4.40, y -0.42 (the chamfered sill, which meets the wall and runs down to the lowest ground) to
  2.98. Glazed double doors 0.92 wide each and 2.06 high between the mullions at x +-1.0, with push bars; fluted
  spandrels below the windows of the four side bays; a clerestory from y 2.20 to 2.90; a brass wall light on each
  of the mullions at x +-2.9. Glass: 'office'. Door frames: 'door'. Sill, transom, head, spandrels: 'trim'.
  Mullions: fixed charcoal with a paler laminate line.

lightmosaic and railfrieze · x +-4.76, y 0.37 to 3.46. A dark backing 20 mm thick, then flat enamel pieces in
  layers 4 mm apart from z 0.030 to 0.082, and a frame at z 0.086.
  lightmosaic  a lighthouse on its rock at the left throws a broken beam across an indigo sky of slanted panels;
               a large broken sun at the right, a half sun setting behind the waves; three bands of teal sea with
               cream foam; a tiny red boat with a lifebuoy rides the middle band in the beam.
  railfrieze   a viaduct of three arches crosses the whole panel; a vermilion streamlined engine draws three
               midnight coaches with square amber lights to the right, steam and sparks trailing; a blue headland
               rises behind at the right, a pale moon with a halo at the left, its reflection in the water.

Triangles, counted by hand:
  lanternegress 328 / 96 (ceiling 448 / 124) · lightmosaic 310 / 122 (496 / 144) · railfrieze 290 / 114 (496 / 144)
"""
from math import cos, sin, tau, pi, sqrt

CREAM, POPPY, INDIGO, INDIGO2, BRASS, AMBER = 0xF0DCB1, 0xC64030, 0x2B2F6B, 0x232658, 0xC9A24A, 0xF4A12C
TEAL1, TEAL2, TEAL3, MIDNIGHT, VERMILION, SALT, BLUE = 0x0F4A52, 0x165762, 0x2F7F86, 0x141B3A, 0xD8422A, 0xEDE8D8, 0x1F3F8F
CHARCOAL = (0x2B3238, 'matte')


def E(c):
    """Enamel."""
    return (c, 'paint')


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


def poly(a, pts, z, key):
    """A flat convex piece at depth z, facing the path: len - 2 triangles."""
    for k in range(1, len(pts) - 1):
        out(a, [(pts[0][0], pts[0][1], z), (pts[k][0], pts[k][1], z), (pts[k + 1][0], pts[k + 1][1], z)], (pts[0][0], pts[0][1], z - 1.0), key)


def quad(a, x0, x1, y0, y1, z, key):
    poly(a, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z, key)


def diamond(a, c, r, z, key):
    poly(a, [(c[0] - r, c[1]), (c[0], c[1] - 1.5*r), (c[0] + r, c[1]), (c[0], c[1] + 1.5*r)], z, key)


def ngon(c, r, n, t0=0.0, t1=tau):
    return [(c[0] + r*cos(t0 + (t1 - t0)*k/n), c[1] + r*sin(t0 + (t1 - t0)*k/n)) for k in range(n if abs(t1 - t0 - tau) < 1e-9 else n + 1)]


def arcband(a, c, r0, r1, t0, t1, n, z, key):
    """Part of a ring between two radii: 2n triangles."""
    for k in range(n):
        ta, tb = t0 + (t1 - t0)*k/n, t0 + (t1 - t0)*(k + 1)/n
        poly(a, [(c[0] + r0*cos(ta), c[1] + r0*sin(ta)), (c[0] + r1*cos(ta), c[1] + r1*sin(ta)), (c[0] + r1*cos(tb), c[1] + r1*sin(tb)),
                 (c[0] + r0*cos(tb), c[1] + r0*sin(tb))], z, key)


def scallop(a, c, r, z, key):
    """A lobe of foam or steam, flat edge down: 3 triangles."""
    poly(a, [(c[0] - r, c[1])] + [(c[0] + r*cos(pi - pi*k/3), c[1] + 0.8*r*sin(pi - pi*k/3)) for k in (1, 2)] + [(c[0] + r, c[1])] + [(c[0], c[1] - 0.12*r)], z, key)


def backing(a, frame_key):
    """The dark panel behind a mural, with real thickness [10], and its frame at the front [8]."""
    block(a, -4.76, 4.76, 0.37, 3.46, 0.0, 0.02, (0x11161C, 'matte'), skip='b')
    for x0, x1, y0, y1 in ((-4.76, -4.66, 0.37, 3.46), (4.66, 4.76, 0.37, 3.46), (-4.66, 4.66, 3.36, 3.46), (-4.66, 4.66, 0.37, 0.47)):
        quad(a, x0, x1, y0, y1, 0.086, frame_key)


# ----------------------------------------------------------------------------
# lanternegress
# ----------------------------------------------------------------------------
def lanternegress(a, lod):
    trim, door, glass = ('trim', 'matte'), ('door', 'matte'), (0x2E5D62, 'office')
    sill = [(0.0, -0.42), (0.09, -0.42), (0.09, 0.02), (0.06, 0.06), (0.0, 0.06)]                # (z, y): chamfered
    c = (0.0, -0.18, 0.04)
    for i in (1, 2, 3):                                                                           # [6] front, chamfer, top
        (za, ya), (zb, yb) = sill[i], sill[i + 1] if i < 4 else sill[0]
        out(a, [(-4.40, ya, za), (4.40, ya, za), (4.40, yb, zb), (-4.40, yb, zb)], c, trim)
    quad(a, -4.40, 4.40, 2.20, 2.90, 0.03, glass)                                                 # [2] clerestory
    for s in (-1, 1):
        for x0, x1 in ((1.06, 2.84), (2.96, 4.28)):
            xa, xb = sorted((s*x0, s*x1))
            quad(a, xa, xb, 1.08, 2.12, 0.03, glass)                                              # [8] side windows
        xa, xb = sorted((s*0.02, s*0.94))
        quad(a, xa, xb, 0.06, 2.12, 0.03, glass)                                                  # [4] door glass
    mullions = (-4.34, -2.90, -1.00, 1.00, 2.90, 4.34)
    if lod == 1:
        block(a, -4.40, 4.40, 2.90, 2.98, 0.0, 0.08, trim, skip='blrt')                           # [4] head
        quad(a, -4.40, 4.40, 2.12, 2.20, 0.07, trim)                                              # [2] transom
        for x in mullions:
            quad(a, x - 0.06, x + 0.06, 0.06, 2.90, 0.07, CHARCOAL)                               # [12]
        quad(a, -0.06, 0.06, 2.20, 2.90, 0.07, CHARCOAL)                                          # [2]
        for s in (-1, 1):
            for x0, x1 in ((1.06, 2.84), (2.96, 4.28)):
                xa, xb = sorted((s*x0, s*x1))
                quad(a, xa, xb, 0.06, 1.08, 0.045, trim)                                          # [8] spandrels
            xa, xb = sorted((s*0.02, s*0.94))
            quad(a, xa, xb, 0.06, 0.30, 0.055, door)                                              # [8] door rails
            quad(a, xa, xb, 2.00, 2.12, 0.055, door)
            a.tube((xa + 0.12, 1.05, 0.075), (xb - 0.12, 1.05, 0.075), 0.012, BRASS, 'metal', sides=3, cap=False)   # [12] push bars
            block(a, s*2.9 - 0.07, s*2.9 + 0.07, 2.28, 2.62, 0.07, 0.082, (BRASS, 'metal'), skip='b')              # [20] wall lights
            poly(a, ngon((s*2.9, 2.45), 0.045, 6), 0.086, (0xFFE2A8, 'glow'))                                      # [8]
        return
    for x in (-4.40, 4.40):
        out(a, [(x, y, z) for z, y in sill[:3]], c, trim)                                         # [6] the sill's ends
        out(a, [(x, sill[0][1], sill[0][0]), (x, sill[2][1], sill[2][0]), (x, sill[3][1], sill[3][0])], c, trim)
        out(a, [(x, sill[0][1], sill[0][0]), (x, sill[3][1], sill[3][0]), (x, sill[4][1], sill[4][0])], c, trim)
    block(a, -4.40, 4.40, 2.90, 2.98, 0.0, 0.08, trim, skip='b')                                  # [10] head
    block(a, -4.40, 4.40, 2.12, 2.20, 0.0, 0.07, trim, skip='blr')                                # [6] transom
    for x in mullions:                                                                            # [48] charcoal mullions with a paler laminate line
        block(a, x - 0.06, x + 0.06, 0.06, 2.90, 0.0, 0.07, CHARCOAL, skip='btu')
        quad(a, x - 0.015, x + 0.015, 0.06, 2.90, 0.074, (0x4A545C, 'matte'))
    block(a, -0.06, 0.06, 2.20, 2.90, 0.0, 0.07, CHARCOAL, skip='btu')                            # [6] the centre one, above the doors
    for x in (-3.6, -1.95, -0.5, 0.5, 1.95, 3.6):
        quad(a, x - 0.012, x + 0.012, 2.20, 2.90, 0.04, CHARCOAL)                                 # [12] glazing bars in the clerestory
    for s in (-1, 1):
        for x0, x1 in ((1.06, 2.84), (2.96, 4.28)):
            xa, xb = sorted((s*x0, s*x1))
            xs = [xa + (xb - xa)*i/12 for i in range(13)]
            for i in range(12):                                                                   # [96] fluted spandrels: six flutes a bay
                za, zb = (0.035, 0.060) if i % 2 == 0 else (0.060, 0.035)
                out(a, [(xs[i], 0.06, za), (xs[i + 1], 0.06, zb), (xs[i + 1], 1.00, zb), (xs[i], 1.00, za)], ((xa + xb)/2, 0.5, -1.0), trim)
            block(a, xa, xb, 1.00, 1.08, 0.0, 0.075, trim, skip='blru')                           # [16] chamfer-free window sills
        xa, xb = sorted((s*0.02, s*0.94))
        for x0, x1, y0, y1 in ((xa, xb, 0.06, 0.30), (xa, xb, 2.00, 2.12), (xa, xa + 0.08, 0.30, 2.00), (xb - 0.08, xb, 0.30, 2.00)):
            quad(a, x0, x1, y0, y1, 0.055, door)                                                  # [16] door frames
        quad(a, xa + 0.06, xb - 0.06, 0.09, 0.26, 0.059, (BRASS, 'metal'))                        # [4] kick plates
        a.tube((xa + 0.12, 1.05, 0.075), (xb - 0.12, 1.05, 0.075), 0.012, BRASS, 'metal', sides=4, cap=False)   # [16] push bars
        for x in (xa + 0.16, xb - 0.16):
            block(a, x - 0.015, x + 0.015, 1.035, 1.065, 0.055, 0.075, (BRASS, 'metal'), skip='fbu')            # [24] on standoffs
        # brass wall light on the mullion: shield, warm lens, little hood                           [48]
        block(a, s*2.9 - 0.07, s*2.9 + 0.07, 2.28, 2.62, 0.07, 0.082, (BRASS, 'metal'), skip='b')
        poly(a, ngon((s*2.9, 2.45), 0.045, 6), 0.086, (0xFFE2A8, 'glow'))
        block(a, s*2.9 - 0.09, s*2.9 + 0.09, 2.62, 2.66, 0.07, 0.09, (BRASS, 'metal'), skip='b')


# ----------------------------------------------------------------------------
# lightmosaic
# ----------------------------------------------------------------------------
def lightmosaic(a, lod):
    backing(a, (BRASS, 'metal'))                                                                  # [18]
    SKY, BEAM, RAY, SUN, CLOUD, S1, S2, S3, FOAM, ROCK, TOWER, TDET, BOAT, BDET, RING = (0.030, 0.034, 0.038, 0.042, 0.046, 0.050, 0.054, 0.058,
                                                                                         0.062, 0.066, 0.070, 0.074, 0.074, 0.078, 0.082)
    n = 8 if lod == 0 else 2
    w = 9.40/n
    for k in range(n):                                                                            # [16 / 4] indigo sky in slanted panels
        x0 = -4.74 + w*k + 0.02
        poly(a, [(x0, 1.45), (x0 + w - 0.04, 1.45), (x0 + w - 0.04 + 0.06, 3.36), (x0 + 0.06, 3.36)], SKY, E(INDIGO if k % 2 == 0 else INDIGO2))
    seg = 10 if lod == 0 else 5
    for z, base, amp, fr, ph, col in ((S1, 1.50, 0.07, 1.6, 0.0, TEAL1), (S2, 1.15, 0.09, 1.3, 1.1, TEAL2), (S3, 0.80, 0.08, 1.9, 2.3, TEAL3)):
        top = lambda x: base + amp*sin(fr*x + ph)
        for i in range(seg):                                                                      # [60 / 30] three bands of sea
            xa, xb = -4.70 + 9.40*i/seg, -4.70 + 9.40*(i + 1)/seg
            poly(a, [(xa, 0.47), (xb, 0.47), (xb, top(xb)), (xa, top(xa))], z, E(col))
    crest2 = lambda x: 1.15 + 0.09*sin(1.3*x + 1.1)
    crest3 = lambda x: 0.80 + 0.08*sin(1.9*x + 2.3)
    foam = [(-4.2 + 1.25*k, crest2) for k in range(7)] + [(-3.7 + 1.2*k, crest3) for k in range(7)]
    for i, (x, f) in enumerate(foam if lod == 0 else foam[1::2][:6]):
        scallop(a, (x, f(x) + 0.02), 0.16 + 0.03*(i % 3), FOAM, E(CREAM))                         # [42 / 18] sea foam on the crests
    # the lighthouse on its rock                                                                   [21 / 13]
    poly(a, [(-4.5, 1.42), (-2.7, 1.42), (-2.9, 1.62), (-3.3, 1.74), (-3.9, 1.72), (-4.3, 1.58)], ROCK, E(0x1B1E33))
    tx = lambda y, s: -3.55 + s*(0.27 - 0.12*(y - 1.70)/1.02)
    poly(a, [(tx(1.70, -1), 1.70), (tx(1.70, 1), 1.70), (tx(2.72, 1), 2.72), (tx(2.72, -1), 2.72)], TOWER, E(CREAM))
    for y0, y1 in ((1.95, 2.15), (2.38, 2.56)):
        poly(a, [(tx(y0, -1), y0), (tx(y0, 1), y0), (tx(y1, 1), y1), (tx(y1, -1), y1)], TDET, E(POPPY))
    quad(a, -3.66, -3.44, 2.78, 2.98, TOWER, (0xFFD98A, 'lit'))
    poly(a, [(-3.70, 2.98), (-3.40, 2.98), (-3.55, 3.14)], TOWER, E(POPPY))
    # its beam, broken into pieces that widen towards the boat                                     [8 / 4]
    L, U, D = (-3.44, 2.88), (4.60, 2.75), (4.60, 1.65)
    at = lambda t, Q: (L[0] + (Q[0] - L[0])*t, L[1] + (Q[1] - L[1])*t)
    for i, (t0, t1) in enumerate(((0.05, 0.25), (0.30, 0.50), (0.55, 0.75), (0.80, 1.0)) if lod == 0 else ((0.05, 0.45), (0.55, 1.0))):
        poly(a, [at(t0, D), at(t1, D), at(t1, U), at(t0, U)], BEAM, E(0xE9CF8A if i % 2 == 0 else CREAM))
    # the large broken sun                                                                         [58 / 22]
    C = (2.55, 2.30)                                                                              # its longest ray tops out at y 3.32, inside the frame's opening (3.36)
    poly(a, ngon(C, 0.34, 8), SUN, E(BRASS))
    for k in range(6):
        arcband(a, C, 0.46, 0.58, tau*k/6 + 0.15, tau*k/6 + 0.15 + 0.70, 2 if lod == 0 else 1, SUN, E(AMBER))
    for k in range(8 if lod == 0 else 4):
        t = tau*k/(8 if lod == 0 else 4) + 0.2
        poly(a, [(C[0] + 0.86*cos(t - 0.10), C[1] + 0.86*sin(t - 0.10)), (C[0] + 0.86*cos(t + 0.10), C[1] + 0.86*sin(t + 0.10)),
                 (C[0] + 1.02*cos(t), C[1] + 1.02*sin(t))], RAY, E(CREAM))
    # the half sun going down behind the far band of waves                                         [15 / 4]
    H = (-0.9, 1.50)
    poly(a, [(H[0] - 0.42, H[1] - 0.2), (H[0] + 0.42, H[1] - 0.2)] + ngon(H, 0.42, 4, 0.0, pi), SUN, E(POPPY))   # [5] its foot is hidden by the sea
    # the tiny red boat, riding the middle band in the beam                                        [8 / 8, then 21 more close to]
    poly(a, [(1.28, 1.12), (1.90, 1.12), (2.05, 1.30), (1.15, 1.30)], BOAT, E(POPPY))
    quad(a, 1.50, 1.80, 1.30, 1.52, BOAT, E(CREAM))
    buoy = (1.34, 1.215)
    if lod == 1:
        poly(a, ngon(buoy, 0.085, 6), BDET, E(CREAM))                                             # the lifebuoy, as a disc
        return
    for k in range(5):                                                                            # [20] a second, broken ring round the sun
        arcband(a, C, 0.70, 0.78, tau*k/5 + 0.5, tau*k/5 + 0.5 + 0.80, 2, SUN, E(POPPY))
    for k in range(3):
        arcband(a, H, 0.52, 0.60, 0.35 + 0.85*k, 0.35 + 0.85*k + 0.60, 1, SUN, E(AMBER))          # [6]
    for k in range(5):
        t = 0.3 + 0.6*k
        poly(a, [(H[0] + 0.68*cos(t - 0.08), H[1] + 0.68*sin(t - 0.08)), (H[0] + 0.68*cos(t + 0.08), H[1] + 0.68*sin(t + 0.08)),
                 (H[0] + 0.86*cos(t), H[1] + 0.86*sin(t))], RAY, E(CREAM))                         # [5]
    quad(a, -3.78, -3.32, 2.72, 2.78, TDET, E(INDIGO2))                                           # [2] gallery
    quad(a, -3.60, -3.50, 1.74, 1.90, TDET, E(INDIGO2))                                           # [2] door
    for y in (2.24, 2.62):
        quad(a, -3.58, -3.52, y, y + 0.08, TDET, E(INDIGO2))                                      # [4] windows
    for k in range(6):                                                                            # [12] two streaks of cloud
        x, y = (-2.4 + 0.75*(k % 3), 3.10 - 0.07*(k % 3)) if k < 3 else (0.2 + 0.7*(k % 3), 2.20 + 0.06*(k % 3))
        poly(a, [(x - 0.32, y), (x, y - 0.045), (x + 0.32, y), (x, y + 0.045)], CLOUD, E(0x4A4F94 if k % 2 else CREAM))
    for x, y in ((-4.2, 3.0), (-1.7, 2.75), (-0.4, 3.15), (0.7, 2.9), (1.3, 3.2), (3.9, 3.2), (4.3, 2.2), (-2.0, 2.1)):
        diamond(a, (x, y), 0.035, CLOUD, E(BRASS))                                                # [16] sparks of light
    for x, y in ((-1.9, 2.52), (0.1, 2.62), (3.6, 1.9)):                                          # [6] gulls
        poly(a, [(x - 0.14, y + 0.05), (x, y), (x - 0.02, y + 0.03)], CLOUD, E(CREAM))
        poly(a, [(x + 0.14, y + 0.05), (x + 0.02, y + 0.03), (x, y)], CLOUD, E(CREAM))
    for k in range(4):
        diamond(a, (2.25 + 0.2*k, 0.72 - 0.05*k), 0.07 - 0.008*k, FOAM, E(AMBER))                 # [8] the sun on the water
    quad(a, 1.15, 2.05, 1.30, 1.335, BDET, E(CREAM))                                              # [2] gunwale
    quad(a, 1.57, 1.73, 1.38, 1.47, BDET, E(BRASS))                                               # [2] cabin window
    quad(a, 1.92, 1.95, 1.335, 1.78, BOAT, E(BRASS))                                              # [2] mast
    poly(a, [(1.95, 1.78), (1.95, 1.66), (2.14, 1.72)], BOAT, E(POPPY))                           # [1] pennant
    for k in range(6):
        arcband(a, buoy, 0.05, 0.085, tau*k/6, tau*(k + 1)/6, 1, RING, E(CREAM if k % 2 == 0 else POPPY))   # [12] the lifebuoy on the hull
    scallop(a, (1.05, 1.13), 0.10, FOAM, E(CREAM))                                                # [6] wake
    scallop(a, (0.85, 1.11), 0.07, FOAM, E(CREAM))


# ----------------------------------------------------------------------------
# railfrieze
# ----------------------------------------------------------------------------
def railfrieze(a, lod):
    backing(a, (SALT, 'matte'))                                                                   # [18]
    SKY, MOON, HEAD, RIDGE, WATER, REFL, VIA, RING, TRAIN, TDET, SPARK = 0.030, 0.034, 0.038, 0.042, 0.046, 0.050, 0.056, 0.060, 0.066, 0.070, 0.074
    quad(a, -4.74, 0.0, 0.47, 3.36, SKY, E(MIDNIGHT))                                             # [4] midnight sky
    quad(a, 0.0, 4.74, 0.47, 3.36, SKY, E(0x1A2248))
    M = (-2.9, 2.75)
    poly(a, ngon(M, 0.38, 10 if lod == 0 else 8), MOON, (SALT, 'lit'))                            # [8 / 6] pale moon
    poly(a, [(0.6, 0.47), (4.74, 0.47), (4.74, 2.55), (3.9, 2.70), (3.0, 2.45), (2.1, 1.95), (1.2, 1.30)], HEAD, E(BLUE))   # [5] headland
    quad(a, -4.74, 4.74, 0.47, 0.95, WATER, E(TEAL1))                                             # [2] water
    # the viaduct: deck, three elliptical arches, piers                                            [58 / 34]
    stone = E(0x0F3A40)
    quad(a, -4.74, 4.74, 1.98, 2.16, VIA, stone)
    arch = lambda x, c: 1.05 + 0.75*sqrt(max(1.0 - ((x - c)/1.26)**2, 0.0))
    seg = 8 if lod == 0 else 4
    for c in (-3.04, 0.0, 3.04):
        xs = [c - 1.26 + 2.52*i/seg for i in range(seg + 1)]
        for i in range(seg):
            poly(a, [(xs[i], arch(xs[i], c)), (xs[i + 1], arch(xs[i + 1], c)), (xs[i + 1], 1.98), (xs[i], 1.98)], VIA, stone)
            if lod == 0:                                                                          # [48] a paler ring of stones under each arch
                f = lambda x, y: (c + (x - c)*0.93, 1.05 + (y - 1.05)*0.90)
                poly(a, [f(xs[i], arch(xs[i], c)), f(xs[i + 1], arch(xs[i + 1], c)), (xs[i + 1], arch(xs[i + 1], c)), (xs[i], arch(xs[i], c))], RING, E(TEAL3))
    for x0, x1 in ((-4.74, -4.30), (-1.78, -1.26), (1.26, 1.78), (4.30, 4.74)):
        quad(a, x0, x1, 0.47, 1.98, VIA, stone)
    # the express: streamlined engine, three coaches, square amber lights, a pale speed line        [31 / 31, more lights close to]
    poly(a, [(1.30, 2.19), (3.25, 2.19), (3.55, 2.30), (3.62, 2.45), (3.45, 2.62), (3.0, 2.70), (1.30, 2.70)], TRAIN, E(VERMILION))
    coaches = ((-3.90, -2.25), (-2.15, -0.50), (-0.40, 1.25))
    for x0, x1 in coaches:
        quad(a, x0, x1, 2.19, 2.66, TRAIN, E(0x24306B))
        k = 5 if lod == 0 else 3
        for i in range(k):                                                                        # [30 / 18]
            x = x0 + (x1 - x0)*(i + 0.5)/k
            quad(a, x - 0.08, x + 0.08, 2.42, 2.58, TDET, (AMBER, 'lit'))
    quad(a, -3.90, 3.50, 2.30, 2.34, TDET, E(SALT))
    steam = ((1.25, 2.74, 0.20), (0.75, 2.80, 0.26), (0.10, 2.88, 0.30), (-0.65, 2.94, 0.26), (-1.35, 2.97, 0.20))
    for x, y, r in (steam if lod == 0 else steam[1:3]):
        scallop(a, (x, y), r, TRAIN, E(SALT))                                                     # [15 / 6] steam streaming back
    sparks = ((1.1, 2.24), (0.3, 2.22), (-0.9, 2.25), (-2.4, 2.23), (1.9, 2.05), (0.9, 1.9), (-0.2, 2.05), (-1.6, 1.92), (-3.1, 2.04), (-4.1, 2.30))
    for i, (x, y) in enumerate(sparks if lod == 0 else sparks[:4]):
        diamond(a, (x, y), 0.03, SPARK, (VERMILION if i % 2 else AMBER, 'lit'))                   # [20 / 8] sparks
    if lod == 1:
        return
    for k in range(8):
        arcband(a, M, 0.50, 0.56, tau*k/8 + 0.1, tau*k/8 + 0.1 + 0.55, 1, MOON, E(0x8FA3C8))      # [16] halo
    diamond(a, (-3.02, 2.84), 0.05, HEAD, E(0xCFC9B6))                                            # [4] two marks on the moon
    diamond(a, (-2.80, 2.62), 0.035, HEAD, E(0xCFC9B6))
    for x, y in ((-4.3, 3.1), (-1.6, 3.15), (-0.7, 2.6), (0.6, 3.2), (2.0, 3.05), (4.2, 3.2), (-4.0, 2.5), (-1.9, 2.45)):
        diamond(a, (x, y), 0.03, MOON, E(SALT))                                                   # [16] stars
    poly(a, [(2.4, 0.47), (4.74, 0.47), (4.74, 1.9), (3.6, 1.75), (2.9, 1.2)], RIDGE, E(0x2A55B8))   # [3] nearer ridge
    for i in range(8):                                                                            # [16] ripples
        xa, xb = -4.70 + 1.175*i, -4.70 + 1.175*(i + 1)
        poly(a, [(xa, 0.47), (xb, 0.47), (xb, 0.66 + 0.04*sin(2.1*xb)), (xa, 0.66 + 0.04*sin(2.1*xa))], REFL, E(TEAL2))
    for k in range(4):
        diamond(a, (-2.9 + 0.12*sin(2.0*k), 0.86 - 0.09*k), 0.09 - 0.012*k, 0.054, E(SALT))       # [8] the moon in the water
    quad(a, -4.74, 4.74, 2.16, 2.19, RING, E(SALT))                                               # [2] parapet line
    quad(a, 3.02, 3.30, 2.46, 2.60, TDET, (AMBER, 'lit'))                                         # [2] cab window
    diamond(a, (3.55, 2.42), 0.035, TDET, (0xFFE2A8, 'lit'))                                      # [2] headlamp


def create(a):
    for name, fn in (('lanternegress', lanternegress), ('lightmosaic', lightmosaic), ('railfrieze', railfrieze)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
