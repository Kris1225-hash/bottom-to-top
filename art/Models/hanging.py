"""Bottom to Top · group 51 · V6 projecting signs: cupblade, gearblade, waxblade. LOD 0 and 1, one body each.

The wall is the plane x = 0; the wall plate is centred on the origin and the sign projects along +X. Each sign is a
body in the XY plane with the same emblem on its +Z and -Z faces: every face piece is emitted twice, mirrored through
z = 0, each wound to look away from that plane. Layers step out 15 mm or more from the one below.

  cupblade   shield, x 0.47 to 1.97, y -0.84 to +0.80, z +-0.14
  gearblade  toothed ring, centre (1.25, 0), x 0.475 to 2.025, y +-0.775, z +-0.085
  waxblade   square sleeve x 0.47 to 1.57, y -0.66 to +0.44 with a disc (centre 1.38, 0.10, radius 0.62) drawn out of
             it up and to the right, and a pick-up arm from (1.93, 0.76); x to 2.00, y to 0.83, z +-0.155
Two standoff arms 30 mm square at y +-0.30 run from the wall plate (y +-0.42, z +-0.09) into the edge of each sign.

Emitting pieces (everything else is matte, paint or metal):
  cupblade   'glow'  the coral bead round the shield (50 mm), the two curls of steam (50 mm), the rim of the cup
             'lit'   the cream cup, saucer and handle
  gearblade  'glow'  the cyan bead round the ring (50 mm), the yellow bicycle on the hub (28 to 30 mm strokes)
  waxblade   'glow'  the two broken cream arcs near the edge of the disc (50 mm), the gold half sun, the amber stylus
             'lit'   the cream label and its three red-orange bars

Triangles, counted by hand (figures in square brackets in the code):
  cupblade   580 / 98      gearblade  538 / 96      waxblade  454 / 110      (ceilings 750 / 112)
"""
from math import cos, sin, pi, tau, sqrt

STEEL, BRASS, CREAM, INK, PETROL, CORAL = 0x242F3A, 0xC9A24A, 0xF1DFBF, 0x101D28, 0x115866, 0xC54E43


def K(c, m='matte'):
    return (c, m)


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
    """Box by extents; skip any of f b l r t u (front +Z, back, left -X, right, top, under)."""
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    faces = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
             'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
             't': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for f in 'fblrtu':
        if f not in skip:
            out(a, faces[f], c, key)


def ngon(c, r, n, phase=0.0):
    return [(c[0] + r*cos(phase + tau*k/n), c[1] + r*sin(phase + tau*k/n)) for k in range(n)]


def scaled(pts, c, f):
    return [(c[0] + (x - c[0])*f, c[1] + (y - c[1])*f) for x, y in pts]


def plate(a, pts, z, key):
    """A convex outline as a face on both sides of the sign, at +z and -z: 2 (n - 2) triangles."""
    cx, cy = sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)
    for s in (1, -1):
        for k in range(1, len(pts) - 1):
            out(a, [(pts[0][0], pts[0][1], s*z), (pts[k][0], pts[k][1], s*z), (pts[k + 1][0], pts[k + 1][1], s*z)], (cx, cy, 0.0), key)


def wall(a, pts, za, zb, key):
    """Edge wall round an outline given anticlockwise (seen from +Z), from za up to zb: it faces outward whatever
    the shape, teeth included. Give the outline clockwise for the inside of a hole. 2 n triangles."""
    n = len(pts)
    for i in range(n):
        p, q = pts[i], pts[(i + 1) % n]
        a.face([(p[0], p[1], za), (q[0], q[1], za), (q[0], q[1], zb), (p[0], p[1], zb)], key[0], key[1])


def slab(a, pts, z0, z1, key):
    """A raised piece on both sides: its face at z1 and its edge down to z0. 2 (n - 2) + 4 n triangles."""
    plate(a, pts, z1, key)
    wall(a, pts, z0, z1, key)
    wall(a, pts, -z1, -z0, key)


def ribbon(a, path, w, z0, z1, key, closed=False, walls=True, caps=True):
    """A bead of width w along a path, on both sides of the sign: its face at z1 and, with walls, its two edges down
    to z0, and its ends. Flat: 4 triangles a segment. With walls: 12 a segment, 8 for the two ends."""
    n = len(path)
    L, R = [], []
    for i in range(n):
        p0 = path[(i - 1) % n] if (closed or i > 0) else path[i]
        p1 = path[(i + 1) % n] if (closed or i < n - 1) else path[i]
        tx, ty = p1[0] - p0[0], p1[1] - p0[1]
        l = sqrt(tx*tx + ty*ty)
        nx, ny = -ty/l*w/2, tx/l*w/2
        L.append((path[i][0] + nx, path[i][1] + ny))
        R.append((path[i][0] - nx, path[i][1] - ny))
    segs = n if closed else n - 1
    for s in (1, -1):
        P = lambda p, z: (p[0], p[1], s*z)
        for i in range(segs):
            j = (i + 1) % n
            mx, my = (path[i][0] + path[j][0])/2, (path[i][1] + path[j][1])/2
            out(a, [P(L[i], z1), P(L[j], z1), P(R[j], z1), P(R[i], z1)], (mx, my, 0.0), key)
            if walls:
                core = (mx, my, s*(z0 + z1)/2)
                out(a, [P(L[i], z0), P(L[j], z0), P(L[j], z1), P(L[i], z1)], core, key)
                out(a, [P(R[i], z0), P(R[j], z0), P(R[j], z1), P(R[i], z1)], core, key)
        if walls and caps and not closed:
            for e, nb in ((0, 1), (n - 1, n - 2)):
                core = ((path[e][0] + path[nb][0])/2, (path[e][1] + path[nb][1])/2, s*(z0 + z1)/2)
                out(a, [P(L[e], z0), P(R[e], z0), P(R[e], z1), P(L[e], z1)], core, key)


def bracket(a, lod, reach):
    """Blackened wall plate with brass fasteners and two fine standoff arms; reach is where each arm ends, inside the
    sign. 66 triangles close, 14 at the middle level."""
    S = K(STEEL, 'metal')
    if lod == 1:
        out(a, [(0.02, -0.42, -0.09), (0.02, -0.42, 0.09), (0.02, 0.42, 0.09), (0.02, 0.42, -0.09)], (-1.0, 0.0, 0.0), S)   # [2]
        for y, x in zip((0.30, -0.30), reach):
            a.tube((0.0, y, 0.0), (x, y, 0.0), 0.02, STEEL, 'metal', sides=3, cap=False)          # [12]
        return
    block(a, 0.0, 0.03, -0.42, 0.42, -0.09, 0.09, S, skip='l')                                    # [10]
    for y, x in zip((0.30, -0.30), reach):
        block(a, 0.03, x, y - 0.015, y + 0.015, -0.015, 0.015, S, skip='lr')                      # [16]
    for y in (-0.37, 0.37):
        for z in (-0.05, 0.05):
            block(a, 0.03, 0.045, y - 0.025, y + 0.025, z - 0.025, z + 0.025, K(BRASS, 'metal'), skip='l')   # [40]


# ----------------------------------------------------------------------------
# cupblade: a coral shield, dark within, a lit cup and saucer under two curls of steam
# ----------------------------------------------------------------------------
SHIELD = [(0.47, 0.55), (0.47, -0.15), (0.62, -0.50), (0.90, -0.74), (1.22, -0.84), (1.54, -0.74), (1.82, -0.50), (1.97, -0.15),
          (1.97, 0.55), (1.80, 0.72), (1.50, 0.80), (0.94, 0.80), (0.64, 0.72)]
SHIELD9 = [(0.47, 0.55), (0.47, -0.15), (0.75, -0.62), (1.22, -0.84), (1.69, -0.62), (1.97, -0.15), (1.97, 0.55), (1.70, 0.80), (0.74, 0.80)]
CUP = [(0.92, 0.02), (0.95, -0.20), (1.05, -0.36), (1.37, -0.36), (1.47, -0.20), (1.50, 0.02)]
NIGHT = K(0x0B2730)


def cupblade(a, lod):
    bracket(a, lod, (0.50, 0.56))
    lit, steam, heart = K(CREAM, 'lit'), K(0xFFF1CF, 'glow'), (1.22, -0.02)
    handle = [(1.50 + 0.13*cos(t), -0.13 + 0.13*sin(t)) for t in [(-75 + 150*k/(5 if lod == 0 else 3))*pi/180 for k in range(6 if lod == 0 else 4)]]
    if lod == 1:
        plate(a, SHIELD9, 0.08, NIGHT)                                                            # [14]
        wall(a, SHIELD9, -0.08, 0.08, K(CORAL, 'paint'))                                          # [18]
        plate(a, CUP, 0.095, lit)                                                                 # [8]
        plate(a, [(0.90, -0.49), (1.52, -0.49), (1.52, -0.39), (0.90, -0.39)], 0.095, lit)        # [4]
        ribbon(a, handle, 0.05, 0.08, 0.095, lit, walls=False)                                    # [12]
        for dx, m in ((0.0, 1), (0.26, -1)):
            ribbon(a, [(1.08 + dx, 0.06), (1.08 + dx - 0.05*m, 0.23), (1.08 + dx + 0.02*m, 0.40), (1.08 + dx - 0.02*m, 0.57)],
                   0.06, 0.08, 0.095, steam, walls=False)                                         # [24]
        plate(a, [(0.93, -0.03), (1.49, -0.03), (1.49, 0.02), (0.93, 0.02)], 0.11, steam)         # [4]
        return
    plate(a, SHIELD, 0.08, K(CORAL, 'paint'))                                                     # [22] enamel shield
    wall(a, SHIELD, -0.08, 0.08, K(CORAL, 'paint'))                                               # [26]
    plate(a, scaled(SHIELD, heart, 0.88), 0.095, NIGHT)                                           # [22] the dark field
    ribbon(a, scaled(SHIELD, heart, 0.80), 0.05, 0.095, 0.12, K(0xFF7A66, 'glow'), closed=True)   # [156] the bead round it
    slab(a, CUP, 0.095, 0.125, lit)                                                               # [32]
    slab(a, [(0.90, -0.41), (0.97, -0.48), (1.45, -0.48), (1.52, -0.41), (1.45, -0.385), (0.97, -0.385)], 0.095, 0.125, lit)   # [32] saucer
    ribbon(a, handle, 0.05, 0.095, 0.125, lit, caps=False)                                        # [60] handle, ends in the cup
    for dx, m in ((0.0, 1), (0.26, -1)):                                                          # [160] two curls of steam
        ribbon(a, [(1.08 + dx, 0.06), (1.08 + dx - 0.05*m, 0.15), (1.08 + dx + 0.01*m, 0.24), (1.08 + dx - 0.06*m, 0.33),
                   (1.08 + dx, 0.42), (1.08 + dx - 0.05*m, 0.50), (1.08 + dx - 0.02*m, 0.57)], 0.05, 0.095, 0.13, steam)
    plate(a, [(0.93, -0.03), (1.49, -0.03), (1.49, 0.02), (0.93, 0.02)], 0.14, steam)             # [4] the bright rim of the cup


# ----------------------------------------------------------------------------
# gearblade: a sixteen-tooth ring on five arms round a dark hub that carries a small bicycle; open between the arms
# ----------------------------------------------------------------------------
GC = (1.25, 0.0)


def polar(r, t):
    return (GC[0] + r*cos(t), GC[1] + r*sin(t))


def gearblade(a, lod):
    bracket(a, lod, (0.66, 0.66))
    ring, edge, hubk, bike = K(PETROL, 'paint'), K(0x2B3238, 'metal'), K(INK), K(0xFFD84A, 'glow')
    if lod == 1:
        # one solid toothed disc at this distance: eight broad teeth, the hub, and the bicycle as two wheels and a frame
        p = tau/8
        rim = [q for k in range(8) for q in (polar(0.70, k*p), polar(0.775, (k + 0.5)*p))]
        for s in (1, -1):
            for i in range(16):
                out(a, [(GC[0], GC[1], s*0.07), (rim[i][0], rim[i][1], s*0.07), (rim[(i + 1) % 16][0], rim[(i + 1) % 16][1], s*0.07)],
                    (GC[0], GC[1], 0.0), ring)                                                    # [32]
        wall(a, rim, -0.07, 0.07, edge)                                                           # [32]
        plate(a, ngon(GC, 0.36, 6), 0.085, hubk)                                                  # [8]
        for x in (-0.16, 0.16):
            plate(a, ngon((GC[0] + x, -0.07), 0.10, 4), 0.10, bike)                               # [8]
        plate(a, [(1.21, -0.07), (1.37, 0.09), (1.17, 0.09)], 0.10, bike)                         # [2]
        return
    p = tau/16
    rim = [q for k in range(16) for q in (polar(0.70, k*p), polar(0.775, (k + 0.3)*p), polar(0.775, (k + 0.7)*p))]
    inner = [polar(0.52, k*p) for k in range(16)]
    for k in range(16):                                                                           # [128] ring faces, tooth by tooth
        j = (k + 1) % 16
        plate(a, [inner[k], rim[3*k], rim[3*k + 1], rim[3*k + 2], rim[3*j], inner[j]], 0.07, ring)
    wall(a, rim, -0.07, 0.07, edge)                                                               # [96] the toothed edge
    wall(a, inner[::-1], -0.07, 0.07, edge)                                                       # [32] the inside of the ring
    ribbon(a, [polar(0.61, k*p) for k in range(16)], 0.05, 0.07, 0.085, K(0x6FE3E8, 'glow'), closed=True, walls=False)   # [64] bead
    for k in range(5):                                                                            # [40] spider arms; the gaps between are open
        t = pi/2 + tau*k/5
        d, n = (cos(t), sin(t)), (-0.045*sin(t), 0.045*cos(t))
        q = [(GC[0] + d[0]*r + sg*n[0], GC[1] + d[1]*r + sg*n[1]) for r, sg in ((0.30, 1), (0.54, 1), (0.54, -1), (0.30, -1))]
        plate(a, q, 0.05, ring)
        mid = (GC[0] + d[0]*0.42, GC[1] + d[1]*0.42, 0.0)
        for u, v in ((q[0], q[1]), (q[3], q[2])):
            out(a, [(u[0], u[1], -0.05), (v[0], v[1], -0.05), (v[0], v[1], 0.05), (u[0], u[1], 0.05)], mid, edge)
    hub = ngon(GC, 0.34, 10)
    plate(a, hub, 0.07, hubk)                                                                     # [16]
    wall(a, hub, -0.07, 0.07, edge)                                                               # [20]
    # the bicycle: two wheels, five frame strokes, saddle and bars                                 [76]
    for x in (1.10, 1.40):
        ribbon(a, ngon((x, -0.07), 0.085, 6), 0.03, 0.07, 0.085, bike, closed=True, walls=False)
    for u, v in (((1.10, -0.07), (1.23, -0.07)), ((1.23, -0.07), (1.19, 0.07)), ((1.19, 0.07), (1.36, 0.07)), ((1.23, -0.07), (1.36, 0.07)),
                 ((1.36, 0.07), (1.40, -0.07)), ((1.15, 0.10), (1.23, 0.10)), ((1.35, 0.10), (1.41, 0.12))):
        ribbon(a, [u, v], 0.028, 0.07, 0.085, bike, walls=False)


# ----------------------------------------------------------------------------
# waxblade: a record drawn out of its sleeve, a sunset on the label, two glints, and the arm coming in from the top
# ----------------------------------------------------------------------------
DC = (1.38, 0.10)


def arc(r, d0, d1, n):
    return [(DC[0] + r*cos((d0 + (d1 - d0)*k/n)*pi/180), DC[1] + r*sin((d0 + (d1 - d0)*k/n)*pi/180)) for k in range(n + 1)]


def waxblade(a, lod):
    bracket(a, lod, (0.50, 0.50))
    sleeve = [(0.47, -0.66), (1.57, -0.66), (1.57, 0.44), (0.47, 0.44)]
    glint, sun, bars, vinyl = K(0xFFF1CF, 'glow'), K(0xFFC24A, 'glow'), K(0xF0582A, 'lit'), K(0x0B0D10, 'paint')
    plate(a, sleeve, 0.07, K(PETROL, 'paint'))                                                    # [4]
    wall(a, sleeve, -0.07, 0.07, K(CORAL, 'paint'))                                               # [8] enamel edge
    disc = ngon(DC, 0.62, 20 if lod == 0 else 9)
    plate(a, disc, 0.085, vinyl)                                                                  # [36 / 14]
    wall(a, disc, -0.085, 0.085, K(0x2B3238, 'metal'))                                            # [40 / 18] the glint on its dark edge
    half = [(DC[0] + 0.17*cos(pi*k/4), DC[1] - 0.02 + 0.17*sin(pi*k/4)) for k in range(5)]
    a.beam((1.93, 0.76, 0.0), (1.63, 0.37, 0.0), 0.26, STEEL, 'metal', depth=0.035)               # [12] the arm, through the sign
    a.box((1.615, 0.35, 0.0), (0.09, 0.07, 0.31), 0xFFB23E, 'glow')                               # [12] the bright stylus
    if lod == 1:
        plate(a, ngon(DC, 0.26, 6), 0.10, K(CREAM, 'lit'))                                        # [8]
        plate(a, [half[0], half[1], half[3], half[4]], 0.115, sun)                                # [4]
        ribbon(a, arc(0.545, 20, 80, 2), 0.06, 0.085, 0.10, glint, walls=False)                   # [8]
        ribbon(a, arc(0.545, 205, 250, 2), 0.06, 0.085, 0.10, glint, walls=False)                 # [8]
        return
    plate(a, [(0.47, -0.66), (0.82, -0.66), (0.47, -0.31)], 0.085, K(CORAL, 'paint'))             # [2] sleeve corner
    plate(a, [(0.90, -0.66), (1.02, -0.66), (0.47, -0.11), (0.47, -0.23)], 0.085, K(CREAM, 'paint'))   # [4] and its band
    ribbon(a, ngon(DC, 0.42, 20), 0.04, 0.085, 0.10, K(0x39424B, 'paint'), closed=True, walls=False)   # [80] one groove of sheen
    plate(a, ngon(DC, 0.26, 12), 0.10, K(CREAM, 'lit'))                                           # [20] the warm label
    plate(a, half, 0.115, sun)                                                                    # [6] half a sun
    for y0, y1, hw in ((-0.06, -0.10, 0.19), (-0.13, -0.17, 0.15), (-0.20, -0.23, 0.09)):
        plate(a, [(DC[0] - hw, DC[1] + y1), (DC[0] + hw, DC[1] + y1), (DC[0] + hw, DC[1] + y0), (DC[0] - hw, DC[1] + y0)], 0.115, bars)   # [12]
    plate(a, ngon(DC, 0.025, 6), 0.13, K(INK))                                                    # [8] spindle
    ribbon(a, arc(0.545, 20, 80, 5), 0.05, 0.085, 0.115, glint)                                   # [68] two broken arcs of light
    ribbon(a, arc(0.545, 205, 250, 4), 0.05, 0.085, 0.115, glint)                                 # [56]
    pivot = ngon((1.93, 0.76), 0.07, 6)
    plate(a, pivot, 0.13, K(STEEL, 'metal'))                                                      # [8] arm pivot
    wall(a, pivot, -0.13, 0.13, K(STEEL, 'metal'))                                                # [12]


def create(a):
    for name, fn in (('cupblade', cupblade), ('gearblade', gearblade), ('waxblade', waxblade)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
