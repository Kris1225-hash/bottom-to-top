"""Bottom to Top · group 72 · Steel Valley smithy ironwork and stock: forgeframes, stripcoil, barrack, toolstore.
LOD 0 and 1 each. Metres, one 'body' part each, +Z towards the street or viewer.

forgeframes   overlay on 'forge' (same pivot). Everything is ironwork standing 20 to 120 mm off the stated glass.
  level 0     ends, panes at x +-10.02, y 1.5..7.2, 2.20 wide at z -4, 0, +4: uprights at x 10.05, rails at 10.07
              (4 lights wide, 7 rows), an opening light framed at 10.09, sill to 10.12. Downspout and hopper on each
              end (z +5.9 on +X, z -5.9 on -X) to x 10.15; six maintenance irons on the +X end at z -6.0.
              front, glass at z 6.78: openings at x -8, -4, 4, 8 (2.5 wide, y 1.3..7.3; 4 x 7 lights) and x 0
              (y 3.4..7.3; 4 x 5 lights): uprights at z 6.81, rails at 6.83, sills to z 6.94.
              door at z 6.75: five folds (x -0.8..0.8, y 0.15..2.3), a rail and a deep handle at (0.62, 1.2), all
              behind z 6.86 and below y 2.4, so the plaque is untouched.
  level 1     replacement end windows (dark glass at x +-10.03 with one upright and one rail at 10.05) and, on the
              front at z 7.04, one upright and two rails over each opening; a handle and rail on the door.
  Largest x 10.15, largest z 6.94 (level 1: 7.04).
stripcoil     bounds x -1.45..+1.45, y 0..1.738, z -0.80..+0.80. Two rolls, axis Z, radius 0.68, centres
              (+-0.74, 1.04), open bores radius 0.25, three navy straps each; two timber bearers (y 0..0.20) carry
              eight chocks that bite into the rolls; two steel ties.
barrack       bounds x -1.76..+1.78 (level 1: +-1.798), y 0..1.94, z -0.72..+0.72. Two bolted end frames at x +-1.2 with channel
              uprights; six 120 mm rounds on the bottom arms, five 100 mm squares in the middle, seven 80 mm rounds
              on top, all along X; some ends painted.
toolstore     bounds x -2.05..+2.05, y 0..3.55, z -1.12..+1.12 (clock bezel to z 1.09). Walls x +-1.94, z +-1.01,
              y 0.10..2.35 on two skids; ridge along X at y 2.97; roof overhang 0.11; chimney at (1.3, -0.45).
  clock dial  blank cream disc, centre (-1.25, 1.95, 1.072), normal +Z; 0.213 radius shows inside the bezel
              (which stands at z 1.09). Hands should sit between z 1.075 and 1.088.

Second pass: darker steel on the coils with three dark lap cuts on each front face and two steel tags on the front
bearer; the dial toned down with twelve hour ticks at z 1.073 (four at level 1) and the bezel kept at level 1; two
bolted enamel notices on the front, a striped one on the back, and a rain drip over the door.

Triangles, counted by hand: forgeframes 542 / 68 (1,170 / 226), stripcoil 860 / 132 (870 / 144),
barrack 820 / 92 (860 / 156), toolstore 647 / 126 (1,460 / 220). Nothing was run.
"""
from math import cos, sin, tau

IRON, OXIDE, STEELA, STEELB, STEELC, NAVY, TIMBER, CHOCK, CREAM, BRASS = 0x2B2F31, 0x8A3B2A, 0xC9D2D6, 0xB4BEC3, 0xA2ADB3, 0x1F2C44, 0x6B4A2E, 0x8A5A32, 0xCFC4A8, 0xC9A24A
FRAME, GLASSD, SHADOW, ROOFM = (IRON, 'metal'), (0x2B3A40, 'window'), (0x3A2E2A, 'matte'), (0x7C868A, 'metal')

F = lambda u, v, w: (u, v, w)
B = lambda u, v, w: (u, v, -w)
L = lambda u, v, w: (-w, v, u)
R = lambda u, v, w: (w, v, u)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key, toward=False):
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if (dot(n, sub(cen(pts), c)) < 0) != toward:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def Q(a, P, u0, u1, v0, v1, w, key):
    """Upright quad in the frame P, facing outward (+w). 2 triangles."""
    out(a, [P(u0, v0, w), P(u1, v0, w), P(u1, v1, w), P(u0, v1, w)], P((u0 + u1)/2, (v0 + v1)/2, w - 1.0), key)


def H(a, P, u0, u1, v, w0, w1, key, up=True):
    out(a, [P(u0, v, w0), P(u1, v, w0), P(u1, v, w1), P(u0, v, w1)], P((u0 + u1)/2, v - (1.0 if up else -1.0), (w0 + w1)/2), key)


def E(a, P, u, v0, v1, w0, w1, key, side):
    out(a, [P(u, v0, w0), P(u, v1, w0), P(u, v1, w1), P(u, v0, w1)], P(u - side, (v0 + v1)/2, (w0 + w1)/2), key)


def strip(a, P, u0, u1, v0, v1, wo, proud, key):
    """Face, top and shadowed underside of a projecting course. 6 triangles."""
    Q(a, P, u0, u1, v0, v1, wo + proud, key)
    H(a, P, u0, u1, v1, wo, wo + proud, key)
    H(a, P, u0, u1, v0, wo, wo + proud, SHADOW, False)


def rib(a, P, u, v0, v1, wo, key, w=0.03, proud=0.022):
    """A pressed rib: face and two returns. 6 triangles."""
    Q(a, P, u - w/2, u + w/2, v0, v1, wo + proud, key)
    E(a, P, u - w/2, v0, v1, wo, wo + proud, key, -1)
    E(a, P, u + w/2, v0, v1, wo, wo + proud, key, 1)


def bars(a, P, u0, u1, v0, v1, wg, nx, ny, key=FRAME):
    """Glazing bars over glass at wg: uprights 30 mm off it, rails 50 mm. 2*nx + 2*ny + 4 triangles."""
    b, wa, wb = 0.05, wg + 0.03, wg + 0.05
    Q(a, P, u0, u0 + b, v0, v1, wa, key)
    Q(a, P, u1 - b, u1, v0, v1, wa, key)
    Q(a, P, u0, u1, v1 - b, v1, wb, key)
    Q(a, P, u0, u1, v0, v0 + b, wb, key)
    for i in range(1, nx):
        u = u0 + (u1 - u0)*i/nx
        Q(a, P, u - 0.018, u + 0.018, v0, v1, wa, key)
    for j in range(1, ny):
        v = v0 + (v1 - v0)*j/ny
        Q(a, P, u0, u1, v - 0.018, v + 0.018, wb, key)


# ----------------------------------------------------------------------------
# forgeframes
# ----------------------------------------------------------------------------
def forgeframes(a, lod):
    a.asset('forgeframes', lod)
    SILL = (0x7E4636, 'stone')
    if lod == 0:
        for P in (L, R):
            for z in (-4.0, 0.0, 4.0):
                u0, u1 = z - 1.1, z + 1.1
                bars(a, P, u0, u1, 1.5, 7.2, 10.02, 4, 7)
                va, vb = 1.5 + 5.7*3/7, 1.5 + 5.7*5/7                                             # an opening light, two rows by two lights
                for q in ((z - 0.55, z + 0.55, vb - 0.04, vb), (z - 0.55, z + 0.55, va, va + 0.04), (z - 0.55, z - 0.51, va + 0.04, vb - 0.04),
                          (z + 0.51, z + 0.55, va + 0.04, vb - 0.04)):
                    Q(a, P, q[0], q[1], q[2], q[3], 10.09, (0x4A5258, 'metal'))
                strip(a, P, u0 - 0.08, u1 + 0.08, 1.36, 1.50, 10.02, 0.10, SILL)
        for P, u in ((R, 5.9), (L, -5.9)):                                                        # downspout with a worn cast hopper
            a.tube(P(u, 0.0, 10.08), P(u, 7.6, 10.08), 0.05, OXIDE, 'metal', sides=6, cap=False)
            a.box(P(u, 7.6, 10.08), (0.14, 0.26, 0.14), IRON, 'metal')
        for k in range(6):                                                                        # maintenance irons up the +X end
            a.box((10.08, 1.0 + 0.6*k, -6.0), (0.12, 0.03, 0.40), IRON, 'metal')
        for x in (-8.0, -4.0, 4.0, 8.0):
            bars(a, F, x - 1.25, x + 1.25, 1.3, 7.3, 6.78, 4, 7)
            strip(a, F, x - 1.25, x + 1.25, 1.18, 1.30, 6.78, 0.16, SILL)
        bars(a, F, -1.25, 1.25, 3.4, 7.3, 6.78, 4, 5)
        strip(a, F, -1.25, 1.25, 3.28, 3.40, 6.78, 0.16, SILL)
        for i in range(5):                                                                        # the door: folds, a rail, a deep handle
            x = -0.8 + 0.4*i
            Q(a, F, x - 0.03, x + 0.03, 0.15, 2.3, 6.772, (0x3F4A50, 'metal'))
        Q(a, F, -0.9, 0.45, 1.15, 1.25, 6.79, FRAME)
        Q(a, F, 0.54, 0.70, 1.00, 1.40, 6.79, (BRASS, 'metal'))
        a.box((0.62, 1.2, 6.81), (0.05, 0.30, 0.10), IRON, 'metal')
        return
    for P in (L, R):                                                                              # replacement end windows
        for z in (-4.0, 0.0, 4.0):
            Q(a, P, z - 1.1, z + 1.1, 1.5, 7.2, 10.03, GLASSD)
            Q(a, P, z - 0.03, z + 0.03, 1.5, 7.2, 10.05, FRAME)
            Q(a, P, z - 1.1, z + 1.1, 4.3, 4.38, 10.07, FRAME)
    for x, v0 in ((-8.0, 1.3), (-4.0, 1.3), (4.0, 1.3), (8.0, 1.3)):
        Q(a, F, x - 0.03, x + 0.03, v0, 7.3, 7.04, FRAME)
        Q(a, F, x - 1.25, x + 1.25, 3.3, 3.38, 7.06, FRAME)
        Q(a, F, x - 1.25, x + 1.25, 5.3, 5.38, 7.06, FRAME)
    Q(a, F, -0.03, 0.03, 3.4, 7.3, 7.04, FRAME)
    Q(a, F, -1.25, 1.25, 5.3, 5.38, 7.06, FRAME)
    Q(a, F, -0.9, 0.45, 1.15, 1.25, 7.04, FRAME)
    Q(a, F, 0.56, 0.68, 1.00, 1.40, 7.04, (BRASS, 'metal'))


# ----------------------------------------------------------------------------
# stripcoil
# ----------------------------------------------------------------------------
def roll(a, cx, cy, r, rb, z0, z1, n, bore):
    P = lambda rr, k, z: (cx + rr*cos(tau*k/n), cy + rr*sin(tau*k/n), z)
    tones = ((0x8E9AA1, 'metal'), (0x7C8990, 'metal'), (0x6A777F, 'metal'))                       # darker, bluer steel than the bar stock
    axis = (cx, cy, (z0 + z1)/2)
    for k in range(n):
        k1 = k + 1
        m = (cx + 0.5*r*cos(tau*(k + 0.5)/n), cy + 0.5*r*sin(tau*(k + 0.5)/n), (z0 + z1)/2)
        out(a, [P(r, k, z0), P(r, k1, z0), P(r, k1, z1), P(r, k, z1)], m, tones[k % 3])           # the wound face, toned by facet
        for z in (z0, z1):
            out(a, [P(rb, k, z), P(rb, k1, z), P(r, k1, z), P(r, k, z)], axis, (0x5E6A71, 'metal'))   # the sawn edge of the laps
        if bore:
            out(a, [P(rb, k, z0), P(rb, k1, z0), P(rb, k1, z1), P(rb, k, z1)], axis, (0x3A4044, 'metal'), True)
    if not bore:
        for z in (z0, z1):
            for k in range(1, n - 1):
                out(a, [P(rb, 0, z), P(rb, k, z), P(rb, k + 1, z)], axis, (0x2A2F33, 'matte'))


def stripcoil(a, lod):
    a.asset('stripcoil', lod)
    near = lod == 0
    for cx in (-0.74, 0.74):
        roll(a, cx, 1.04, 0.68, 0.25, -0.80, 0.784 if near else 0.80, 20 if near else 8, near)
        if near:
            for r0 in (0.36, 0.47, 0.58):                                                         # dark cuts between the laps on the front face
                for k in range(10):
                    p = lambda rr, kk: (cx + rr*cos(tau*kk/10), 1.04 + rr*sin(tau*kk/10), 0.80)
                    out(a, [p(r0, k), p(r0, k + 1), p(r0 + 0.014, k + 1), p(r0 + 0.014, k)], (cx, 1.04, 0.0), (0x2F373C, 'matte'))
            for zc in (-0.5, 0.0, 0.5):                                                           # navy strapping
                for k in range(20):
                    p = lambda kk, z: (cx + 0.698*cos(tau*kk/20), 1.04 + 0.698*sin(tau*kk/20), z)
                    out(a, [p(k, zc - 0.03), p(k + 1, zc - 0.03), p(k + 1, zc + 0.03), p(k, zc + 0.03)], (cx, 1.04, zc), (NAVY, 'paint'))
    if not near:
        a.box((0.0, 0.20, 0.0), (2.9, 0.40, 1.1), TIMBER, 'matte')
        return
    for z in (-0.55, 0.55):
        a.box((0.0, 0.10, z), (2.9, 0.20, 0.16), TIMBER, 'matte')                                 # bearers
        for cx in (-0.74, 0.74):
            for s in (-1, 1):                                                                     # chocks biting into the roll
                sec = [(cx + s*0.18, 0.20), (cx + s*0.62, 0.20), (cx + s*0.62, 0.64), (cx + s*0.56, 0.64), (cx + s*0.18, 0.36)]
                c = (cx + s*0.45, 0.35, z)
                for i in range(5):
                    (xa, ya), (xb, yb) = sec[i], sec[(i + 1) % 5]
                    out(a, [(xa, ya, z - 0.08), (xb, yb, z - 0.08), (xb, yb, z + 0.08), (xa, ya, z + 0.08)], c, (CHOCK, 'matte'))
                for zz in (z - 0.08, z + 0.08):
                    for i in range(1, 4):
                        out(a, [(sec[0][0], sec[0][1], zz), (sec[i][0], sec[i][1], zz), (sec[i + 1][0], sec[i + 1][1], zz)], c, (CHOCK, 'matte'))
    for x in (-1.30, 1.30):
        a.box((x, 0.10, 0.0), (0.10, 0.12, 1.06), IRON, 'metal')                                  # steel ties
    for x in (-0.35, 0.35):                                                                       # small steel tags on the front bearer
        Q(a, F, x - 0.06, x + 0.06, 0.06, 0.14, 0.646, (0xB4BEC3, 'metal'))


# ----------------------------------------------------------------------------
# barrack
# ----------------------------------------------------------------------------
def barrack(a, lod):
    a.asset('barrack', lod)
    near = lod == 0
    RACK = (OXIDE, 'paint')
    if not near:
        for x in (-1.2, 1.2):
            a.box((x, 0.97, 0.0), (0.08, 1.94, 1.32), OXIDE, 'paint')
            a.box((x, 0.04, 0.0), (0.16, 0.08, 1.44), IRON, 'metal')
        a.box((0.0, 0.46, 0.0), (3.52, 0.12, 1.02), STEELB, 'metal')
        a.box((0.0, 1.05, 0.0), (3.40, 0.10, 0.90), STEELC, 'metal')
        a.box((0.0, 1.64, 0.0), (3.56, 0.08, 0.92), STEELA, 'metal')
        for y, col in ((0.46, 0xD9A12E), (1.64, 0xB3261E)):
            for s in (-1, 1):
                out(a, [(s*1.798, y - 0.05, -0.2), (s*1.798, y - 0.05, 0.2), (s*1.798, y + 0.05, 0.2), (s*1.798, y + 0.05, -0.2)], (0.0, y, 0.0), (col, 'paint'))
        return
    for x in (-1.2, 1.2):
        for z in (-0.62, 0.62):                                                                   # channel uprights: a web and two flanges
            a.box((x, 0.97, z), (0.012, 1.94, 0.10), RACK[0], RACK[1])
            for dz in (-0.05, 0.05):
                a.box((x + 0.03, 0.97, z + dz), (0.06, 1.94, 0.012), RACK[0], RACK[1])
        for y in (0.36, 0.96, 1.56):                                                              # arms
            a.box((x - 0.03, y, 0.0), (0.06, 0.08, 1.24), RACK[0], RACK[1])
        a.box((x, 0.04, 0.0), (0.16, 0.08, 1.44), IRON, 'metal')                                  # foot
        for y in (0.36, 0.96, 1.56):                                                              # bolt heads
            a.box((x + 0.012, y, 0.62), (0.03, 0.05, 0.05), STEELC, 'metal')
    for z in (-0.62, 0.62):
        a.box((0.0, 0.14, z), (2.40, 0.06, 0.05), RACK[0], RACK[1])                               # long ties
    a.beam((-1.2, 0.20, -0.62), (1.2, 1.50, -0.62), 0.05, RACK[0], RACK[1], depth=0.012)          # diagonal brace at the back
    tones = (STEELA, STEELB, STEELC)
    for i in range(6):                                                                            # 120 mm rounds
        z, l = -0.45 + 0.18*i, 1.70 + 0.02*(i % 3)
        a.tube((-l, 0.455, z), (l + 0.04, 0.455, z), 0.06, tones[i % 3], 'metal', sides=8, cap=True)
    for i in range(5):                                                                            # 100 mm squares
        z, l = -0.40 + 0.20*i, 3.30 + 0.06*(i % 2)
        a.box((0.02*(i - 2), 1.045, z), (l, 0.10, 0.10), tones[(i + 1) % 3], 'metal')
    for i in range(7):                                                                            # 80 mm rounds
        z, l = -0.42 + 0.14*i, 1.72 + 0.02*(i % 3)
        a.tube((-l, 1.635, z), (l, 1.635, z), 0.04, tones[(i + 2) % 3], 'metal', sides=6, cap=True)
    # painted ends: collars on four rounds, caps on two squares
    for y, z, x, r, col in ((0.46, -0.45, 1.69, 0.076, 0xD9A12E), (0.46, 0.09, 1.71, 0.076, 0xD9A12E), (1.64, -0.28, 1.70, 0.056, 0xB3261E), (1.64, 0.14, 1.70, 0.056, 'accent')):
        a.tube((x, y, z), (x + 0.07, y, z), r, col, 'paint', sides=6, cap=True)
    for z, x in ((-0.40, 1.60), (0.20, 1.63)):
        a.box((x, 1.05, z), (0.08, 0.132, 0.132), 'accent', 'paint')


# ----------------------------------------------------------------------------
# toolstore
# ----------------------------------------------------------------------------
def toolstore(a, lod):
    a.asset('toolstore', lod)
    near = lod == 0
    WALL, RIB, POST, DARK = ('accent', 'paint'), ('accent', 'matte'), (0x4A5258, 'metal'), (IRON, 'metal')
    FACES = ((F, 1.94, 1.01), (B, 1.94, 1.01), (L, 1.01, 1.94), (R, 1.01, 1.94))
    C = (0.0, 1.2, 0.0)
    for P, hu, wo in FACES:
        Q(a, P, -hu, hu, 0.10, 2.35, wo, WALL)
        for s in (-1, 1):                                                                         # corner strips, 45 mm
            u0, u1 = sorted((s*(hu - 0.045), s*hu))
            Q(a, P, u0, u1, 0.10, 2.35, wo + 0.03, POST)
        if near:
            Q(a, P, -hu, hu, 0.10, 0.20, wo + 0.022, POST)                                        # base channel
    for x in (-1.94, 1.94):
        out(a, [(x, 2.35, -1.01), (x, 2.35, 1.01), (x, 2.95, 0.0)], C, WALL)                      # gables
    # pitched metal roof, 0.11 overhang
    for s in (-1, 1):
        out(a, [(-2.05, 2.30, s*1.12), (2.05, 2.30, s*1.12), (2.05, 2.97, 0.0), (-2.05, 2.97, 0.0)], C, ROOFM)
        if near:
            out(a, [(-2.05, 2.26, s*1.12), (2.05, 2.26, s*1.12), (2.05, 2.30, s*1.12), (-2.05, 2.30, s*1.12)], C, DARK)
            out(a, [(-2.05, 2.26, s*1.12), (2.05, 2.26, s*1.12), (2.05, 2.33, s*1.01), (-2.05, 2.33, s*1.01)], (0.0, 9.0, 0.0), DARK)
            for x in (-2.05, 2.05):
                out(a, [(x, 2.30, s*1.12), (x, 2.97, 0.0), (x, 2.91, 0.0), (x, 2.24, s*1.12)], C, DARK)   # barge
            out(a, [(-2.05, 2.975, 0.0), (2.05, 2.975, 0.0), (2.05, 2.93, s*0.09), (-2.05, 2.93, s*0.09)], (0.0, 2.0, 0.0), DARK)   # ridge cap
            for i in range(9):                                                                    # roof ribs
                x = -1.8 + 0.45*i
                out(a, [(x - 0.02, 2.335, s*1.10), (x + 0.02, 2.335, s*1.10), (x + 0.02, 2.975, s*0.03), (x - 0.02, 2.975, s*0.03)], (0.0, 2.0, 0.0), (0x69747A, 'metal'))
    # skids
    if near:
        for z in (-0.75, 0.75):
            a.box((0.0, 0.05, z), (4.0, 0.10, 0.14), IRON, 'metal')
    else:
        a.box((0.0, 0.05, 0.0), (4.0, 0.10, 1.9), IRON, 'metal')
    # the high strip of small glazing wrapped round the front right corner
    Q(a, F, 0.45, 1.895, 1.75, 2.15, 1.026, GLASSD)
    Q(a, R, -0.20, 0.965, 1.75, 2.15, 1.956, GLASSD)
    # the round iron clock on the street face, and its blank dial
    cx, cy, n = -1.25, 1.95, 12 if near else 8
    ring = lambda r, z: [(cx + r*cos(tau*k/n), cy + r*sin(tau*k/n), z) for k in range(n)]
    A, Bk = ring(0.26, 1.01), ring(0.26, 1.09)
    for k in range(n):
        k1 = (k + 1) % n
        out(a, [A[k], A[k1], Bk[k1], Bk[k]], (cx, cy, 1.05), DARK)
    dial = ring(0.225, 1.072)
    for k in range(1, n - 1):
        out(a, [dial[0], dial[k], dial[k + 1]], (cx, cy, 0.0), (CREAM, 'paint'))
    inner = ring(0.213, 1.09)                                                                     # bezel round the dial, at both levels
    for k in range(n):
        k1 = (k + 1) % n
        out(a, [Bk[k], Bk[k1], inner[k1], inner[k]], (cx, cy, 0.0), DARK)
    for h in range(0, 12, 1 if near else 3):                                                      # hour ticks at z 1.073, the cardinals stronger
        t = tau*h/12
        r0, hw = (0.150, 0.011) if h % 3 == 0 else (0.172, 0.006)
        ux, uy = cos(t), sin(t)
        tick = [(cx + ux*r + (-uy)*w, cy + uy*r + ux*w, 1.073) for r, w in ((r0, -hw), (0.205, -hw), (0.205, hw), (r0, hw))]
        out(a, tick, (cx, cy, 0.0), (0x1E2224, 'matte'))
    # door
    Q(a, F, -0.55, 0.30, 0.12, 2.00, 1.03, ('door', 'paint'))
    Q(a, F, -0.55, 0.30, 0.12, 0.42, 1.046, (0xC9A24A, 'metal'))                                  # kick plate
    # chimney
    a.tube((1.3, 2.50, -0.45), (1.3, 3.45, -0.45), 0.07, IRON, 'metal', sides=8 if near else 4, cap=False)
    if near:
        a.tube((1.3, 3.45, -0.45), (1.3, 3.55, -0.45), 0.11, IRON, 'metal', sides=8, cap=True)
        a.box((1.3, 2.70, -0.45), (0.26, 0.06, 0.26), ROOFM[0], ROOFM[1])                         # flashing
    else:
        a.box((1.3, 3.50, -0.45), (0.2, 0.10, 0.2), IRON, 'metal')
        for x in (-1.5, -0.75, 0.0, 0.75, 1.5):
            Q(a, B, x - 0.02, x + 0.02, 0.2, 2.3, 1.032, RIB)
        return
    a.box((cx, cy + 0.30, 1.04), (0.08, 0.10, 0.06), IRON, 'metal')                               # hanging lug of the clock
    # enamel notices, bolted over the ribs (no lettering), and a drip over the door
    bolt = lambda P, u, v, w: Q(a, P, u - 0.015, u + 0.015, v - 0.015, v + 0.015, w, (0x8D979A, 'metal'))
    Q(a, F, -1.75, -1.15, 0.75, 1.25, 1.055, (0xE4DCC6, 'paint'))                                 # a cream plate with a red band
    Q(a, F, -1.70, -1.20, 1.08, 1.18, 1.071, (0xB3261E, 'paint'))
    Q(a, F, 0.95, 1.55, 0.72, 1.28, 1.055, (0x23282B, 'paint'))                                   # a dark plate with a yellow warning triangle
    out(a, [(1.03, 0.80, 1.071), (1.47, 0.80, 1.071), (1.25, 1.19, 1.071)], (1.25, 1.0, 0.0), (0xF2C230, 'paint'))
    for u0, u1, v0, v1 in ((-1.75, -1.15, 0.75, 1.25), (0.95, 1.55, 0.72, 1.28)):
        for u in (u0 + 0.04, u1 - 0.04):
            for v in (v0 + 0.04, v1 - 0.04):
                bolt(F, u, v, 1.072)
    Q(a, B, -0.45, 0.25, 0.80, 1.20, 1.055, (0xF2C230, 'paint'))                                  # a striped plate on the back
    for i in range(3):
        u = -0.40 + 0.22*i
        out(a, [B(u, 0.80, 1.071), B(u + 0.10, 0.80, 1.071), B(u + 0.20, 1.20, 1.071), B(u + 0.10, 1.20, 1.071)], B(0.0, 1.0, 0.0), (0x23282B, 'paint'))
    strip(a, F, -0.66, 0.41, 2.09, 2.13, 1.01, 0.09, POST)                                        # rain drip
    # pressed ribs
    for x in (-1.8, -1.5, -1.2, -0.9):
        rib(a, F, x, 0.2, 1.6, 1.01, RIB)
    for x in (0.6, 0.9, 1.2, 1.5, 1.8):
        rib(a, F, x, 0.2, 1.65, 1.01, RIB)
    for i in range(13):
        x = -1.8 + 0.3*i
        if abs(x - 0.9) > 0.5:                                                                    # (leaving room for the back window)
            rib(a, B, x, 0.2, 2.3, 1.01, RIB)
    for P in (L, R):
        for i in range(7):
            u = -0.84 + 0.28*i
            rib(a, P, u, 0.2, 1.65 if (P is R and u > -0.3) else 2.3, 1.94, RIB)
    # glazing bars and sills
    for P, u0, u1, wo, m in ((F, 0.45, 1.895, 1.01, 6), (R, -0.20, 0.965, 1.94, 5)):
        Q(a, P, u0, u1, 2.15, 2.19, wo + 0.045, POST)
        Q(a, P, u0, u1, 1.71, 1.75, wo + 0.045, POST)
        for i in range(m):
            u = u0 + (u1 - u0)*i/m
            Q(a, P, u, u + 0.03, 1.75, 2.15, wo + 0.034, POST)
        strip(a, P, u0, u1, 1.66, 1.71, wo, 0.05, POST)
    # door furniture: frame, folds, lever, hinges
    for u0, u1, v0, v1 in ((-0.62, -0.55, 0.12, 2.07), (0.30, 0.37, 0.12, 2.07), (-0.55, 0.30, 2.00, 2.07)):
        Q(a, F, u0, u1, v0, v1, 1.05, POST)
    for u in (-0.27, 0.02):
        Q(a, F, u - 0.02, u + 0.02, 0.45, 1.95, 1.046, ('door', 'matte'))
    Q(a, F, 0.16, 0.26, 0.98, 1.16, 1.046, DARK)
    a.box((0.17, 1.07, 1.075), (0.16, 0.03, 0.03), 0xC9A24A, 'metal')                             # lever
    for y in (0.5, 1.6):
        a.box((-0.56, y, 1.06), (0.10, 0.06, 0.03), IRON, 'metal')
    # back window, vent, lifting lugs
    Q(a, B, 0.55, 1.25, 1.35, 1.95, 1.026, GLASSD)
    for u0, u1, v0, v1 in ((0.50, 0.55, 1.30, 2.00), (1.25, 1.30, 1.30, 2.00), (0.55, 1.25, 1.95, 2.00), (0.55, 1.25, 1.30, 1.35)):
        Q(a, B, u0, u1, v0, v1, 1.045, POST)
    a.box((-1.2, 1.9, -1.03), (0.5, 0.3, 0.04), 0x4A5258, 'metal')
    for x in (-1.6, 1.6):
        a.box((x, 3.02, 0.0), (0.03, 0.16, 0.14), IRON, 'metal')


def create(a):
    for lod in (0, 1):
        forgeframes(a, lod)
        stripcoil(a, lod)
        barrack(a, lod)
        toolstore(a, lod)
