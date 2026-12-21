"""Bottom to Top · group 66 · Steel Valley street kit: stand24, flag24, riveroffice. LOD 0 and 1 each.

Metres, +Z faces the street, +Y up. One 'body' part at zero; origin centred in plan at paving height.
Posts, columns, the flag pole and the office plinth run down to y -0.21.

stand24      x +-1.94, z -0.79..+0.81 (columns' bases to 0.775), crown y 2.78.
  name fascia        front face z 0.810, x +-1.94, y 2.23..2.53 (centre y 2.38); 2.99 x 0.27 fits centred at x 0
  route medallion    lantern shape on the fascia, centre (1.72, 2.38); cream field 0.10 wide x 0.13 high at z 0.824
  timetable sheet    rear board, sheet x +-0.40, y 1.08..1.84 (0.80 x 0.76, centre y 1.46), face z -0.716, facing +Z;
                     marigold header x +-0.40, y 1.86..1.94 at the same z
  bench              three seats, laths top y 0.448, x +-0.90, z -0.70..-0.30
  lamp lens          cream 'glow', x +-0.55, z 0.12..0.28, underside y 2.60
flag24       x +-0.29, z +-0.105, top y 3.25 (lantern finial).
  flag blanks        0.536 x 0.648, centre (0, 2.68), front face z +0.040 and back face z -0.040;
                     marigold headers x +-0.268, y 3.012..3.068 on both faces
  timetable case     sheet 0.30 x 0.42, centre (0, 1.48), face z 0.089, facing +Z
riveroffice  roof x +-1.78, z +-1.13 (the whole footprint 3.56 x 2.26); walls x +-1.56, z +-0.91, so the roof
             overhangs 0.22 all round. Eaves y 2.90 (roof edge 2.86..2.94), ridge roll top y 3.68.
  name fascia        petrol, front face z 0.925, x +-1.45, y 2.47..2.71 (centre y 2.59); 2.78 x 0.24 fits
  clock machine      cast case x -1.10..-0.74, y 1.11..1.71 (centre (-0.92, 1.41)), front z 1.03
  clock dial         blank ivory disc, centre (-0.92, 1.50), radius 0.115, face z 1.048, facing +Z; bezel to 0.135
  clerk's shutter    lit pane x 0.265..0.735, y 1.09..1.435, z 0.852 (0.865 at the middle level), in the front window (x -0.25..1.25, y 1.05..2.30)
  The near office is hollow: floor, ceiling, lined walls, a counter under the front window, a cabinet on the rear
  wall and a pendant lamp. Side window on -X, door and step on +X, downpipe and gutter at the front right.

Nothing was run here. Rough triangle estimates: stand24 1,150 / 270 (1,850 / 452), flag24 190 / 80 (536 / 144),
riveroffice 950 / 150 (3,200 / 738).
"""
from math import cos, sin, tau

BRICK, BISCUIT, ENAMEL, PETROL, MARI, SAGE, TURQ, ALU, INK, WET = 0x935036, 0xE2CB9C, 0xEFE3C9, 0x124753, 0xF6A931, 0x638274, 0x5E9C97, 0xAEB6B8, 0x161B1F, 0x2B2F31
SLATE, CAST, WOOD, CREAM, WARM = 0x46524F, 0x23383D, 0x7A5B3C, 0xFFF1CC, 0xFFD98A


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
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if (dot(n, sub(cen(pts), c)) < 0) != toward:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def pbox(a, P, u0, u1, v0, v1, w0, w1, key, skip=''):
    """Box in the frame P(u, v, w); skip any of 'u0' 'u1' 'v0' 'v1' 'w0' 'w1' as a space-separated string."""
    c = P((u0 + u1)/2, (v0 + v1)/2, (w0 + w1)/2)
    faces = {'u0': [(u0, v0, w0), (u0, v1, w0), (u0, v1, w1), (u0, v0, w1)], 'u1': [(u1, v0, w0), (u1, v1, w0), (u1, v1, w1), (u1, v0, w1)],
             'v0': [(u0, v0, w0), (u1, v0, w0), (u1, v0, w1), (u0, v0, w1)], 'v1': [(u0, v1, w0), (u1, v1, w0), (u1, v1, w1), (u0, v1, w1)],
             'w0': [(u0, v0, w0), (u1, v0, w0), (u1, v1, w0), (u0, v1, w0)], 'w1': [(u0, v0, w1), (u1, v0, w1), (u1, v1, w1), (u0, v1, w1)]}
    for name, q in faces.items():
        if name not in skip.split():
            out(a, [P(*p) for p in q], c, key)


XYZ = lambda u, v, w: (u, v, w)


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    pbox(a, XYZ, x0, x1, y0, y1, z0, z1, key, skip)


def fan(a, pts, c, key, toward=False):
    for i in range(1, len(pts) - 1):
        out(a, [pts[0], pts[i], pts[i + 1]], c, key, toward)


def lantern(cx, cy, w, h):
    """The lantern motif: a rectangle with a pointed top, as (x, y) points."""
    return [(cx - w/2, cy - h/2), (cx + w/2, cy - h/2), (cx + w/2, cy + h*0.22), (cx, cy + h/2), (cx - w/2, cy + h*0.22)]


# ----------------------------------------------------------------------------
# stand24
# ----------------------------------------------------------------------------
TOP = [(0.81, 2.53), (0.785, 2.56), (0.40, 2.70), (0.0, 2.78), (-0.40, 2.72), (-0.77, 2.60), (-0.79, 2.57)]
BOT = [(0.76, 2.53), (0.72, 2.54), (0.40, 2.62), (0.0, 2.70), (-0.40, 2.64), (-0.75, 2.53), (-0.79, 2.50)]


def canopy(a):
    x0, x1 = -1.94, 1.94
    roof, soffit, fascia, edge = (SAGE, 'roof'), (BISCUIT, 'matte'), (ENAMEL, 'paint'), (PETROL, 'paint')
    for i in range(6):
        (za, ya), (zb, yb) = TOP[i], TOP[i + 1]
        out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], (0.0, 0.0, 0.0), roof)
        (za, ya), (zb, yb) = BOT[i], BOT[i + 1]
        out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], (0.0, 9.0, 0.0), soffit)
    out(a, [(x0, 2.57, -0.79), (x1, 2.57, -0.79), (x1, 2.50, -0.79), (x0, 2.50, -0.79)], (0.0, 2.5, 0.0), (SAGE, 'paint'))   # rear edge
    out(a, [(x0, 2.23, 0.81), (x1, 2.23, 0.81), (x1, 2.53, 0.81), (x0, 2.53, 0.81)], (0.0, 2.4, 0.0), fascia)               # name fascia
    out(a, [(x0, 2.23, 0.76), (x1, 2.23, 0.76), (x1, 2.53, 0.76), (x0, 2.53, 0.76)], (0.0, 2.4, 2.0), edge)                 # its back
    out(a, [(x0, 2.23, 0.76), (x1, 2.23, 0.76), (x1, 2.23, 0.81), (x0, 2.23, 0.81)], (0.0, 9.0, 0.0), edge)                 # its foot
    for x in (x0, x1):                                                                            # the two ends
        c = (0.0, 2.6, 0.0)
        for i in range(6):
            out(a, [(x, TOP[i][1], TOP[i][0]), (x, TOP[i + 1][1], TOP[i + 1][0]), (x, BOT[i + 1][1], BOT[i + 1][0]), (x, BOT[i][1], BOT[i][0])], c, (SAGE, 'paint'))
        out(a, [(x, 2.23, 0.76), (x, 2.23, 0.81), (x, 2.53, 0.81), (x, 2.53, 0.76)], c, edge)


def stand24(a, lod):
    a.asset('stand24', lod)
    near = lod == 0
    canopy(a)
    if near:                                                                                      # rain runnels over the roof
        for x in (-1.6, -0.96, -0.32, 0.32, 0.96, 1.6):
            for i in range(1, 6):
                (za, ya), (zb, yb) = TOP[i], TOP[i + 1]
                a.beam((x, ya + 0.012, za), (x, yb + 0.012, zb), 0.035, WET, 'roof', depth=0.03)
    fan(a, [(x, y, 0.818) for x, y in lantern(1.72, 2.38, 0.15, 0.22)], (0.0, 2.4, 0.0), (MARI, 'paint'))   # route medallion: marigold lantern
    if near:                                                                                      # with a cream field
        fan(a, [(x, y, 0.824) for x, y in lantern(1.72, 2.375, 0.10, 0.13)], (0.0, 2.4, 0.0), (ENAMEL, 'paint'))
    block(a, -0.55, 0.55, 2.60, 2.66, 0.12, 0.28, (CREAM, 'glow'), skip='v1')                     # lamp lens, facing down
    for s in (-1, 1):
        x = s*1.68
        a.tube((x, -0.21, 0.70), (x, 2.55, 0.70), 0.05, TURQ, 'paint', sides=8 if near else 6, cap=False)   # front column
        block(a, x - 0.035, x + 0.035, -0.21, 2.54, -0.795, -0.725, (TURQ, 'paint'), skip='v0 v1')          # rear post
        pts = [(x, 1.95), (s*1.62, 2.22), (s*1.47, 2.42), (s*1.26, 2.53)]                         # arch brace under the fascia
        for (xa, ya), (xb, yb) in (zip(pts, pts[1:]) if near else [(pts[0], pts[3])]):
            a.beam((xa, ya, 0.70), (xb, yb, 0.70), 0.04, TURQ, 'paint', depth=0.04)
        a.box((x, 2.30, -0.03), (0.05, 0.06, 1.46), TURQ, 'paint')                                # tie from column to rear post
        # the half side: kick plate, vented panel, rail and end post
        block(a, x - 0.015, x + 0.015, 0.16, 0.50, -0.725, 0.05, (PETROL, 'paint'))
        block(a, x - 0.015, x + 0.015, 0.50, 1.20, -0.725, 0.05, (BISCUIT, 'paint'), skip='v0')
        a.box((x, 1.22, -0.34), (0.06, 0.05, 0.80), TURQ, 'paint')
        a.box((x, 0.6075, 0.05), (0.06, 1.275, 0.06), TURQ, 'paint')
        if near:
            a.tube((x, 0.0, 0.70), (x, 0.14, 0.70), 0.075, PETROL, 'paint', sides=8, cap=True)
            a.tube((x, 1.90, 0.70), (x, 1.96, 0.70), 0.065, PETROL, 'paint', sides=8, cap=True)
            for y in (0.62, 0.70, 0.78, 0.86):
                a.box((x, y, -0.34), (0.04, 0.03, 0.50), INK, 'matte')                            # vents
    # rear: rails, kick plate, slats to see through, the timetable board
    block(a, -1.68, 1.68, 0.10, 0.16, -0.79, -0.73, (TURQ, 'paint'))
    block(a, -1.68, 1.68, 2.05, 2.11, -0.79, -0.73, (TURQ, 'paint'))
    block(a, -1.68, 1.68, 0.16, 0.50, -0.775, -0.745, (PETROL, 'paint'), skip='v0')
    for y in ((1.20, 1.45, 1.70, 1.95) if near else (1.325, 1.825)):
        block(a, -1.68, 1.68, y - 0.025, y + 0.025, -0.775, -0.745, (TURQ, 'paint'))
    for x in (-0.50, 0.50):
        block(a, x - 0.025, x + 0.025, 0.16, 2.05, -0.785, -0.735, (TURQ, 'paint'), skip='v0 v1')
    block(a, -0.46, 0.46, 1.02, 1.98, -0.745, -0.72, (PETROL, 'paint'))
    out(a, [(-0.40, 1.08, -0.716), (0.40, 1.08, -0.716), (0.40, 1.84, -0.716), (-0.40, 1.84, -0.716)], (0.0, 1.4, -5.0), (ENAMEL, 'paint'))
    out(a, [(-0.40, 1.86, -0.716), (0.40, 1.86, -0.716), (0.40, 1.94, -0.716), (-0.40, 1.94, -0.716)], (0.0, 1.4, -5.0), (MARI, 'paint'))
    # the lath bench
    if near:
        for z in (-0.665, -0.555, -0.445, -0.335):
            a.box((0.0, 0.433, z), (1.80, 0.03, 0.07), WOOD, 'matte')
        for y in (0.72, 0.84):
            a.box((0.0, y, -0.72), (1.80, 0.07, 0.025), WOOD, 'matte')
        for x in (-0.30, 0.30):
            a.box((x, 0.47, -0.50), (0.03, 0.05, 0.36), ALU, 'metal')                             # seat dividers
    else:
        a.box((0.0, 0.433, -0.50), (1.80, 0.03, 0.40), WOOD, 'matte')
        a.box((0.0, 0.78, -0.72), (1.80, 0.19, 0.025), WOOD, 'matte')
    for x in (-0.65, 0.65):
        a.box((x, 0.20, -0.52), (0.05, 0.44, 0.36), CAST, 'metal')
        a.box((x, 0.62, -0.738), (0.05, 0.50, 0.03), CAST, 'metal')


# ----------------------------------------------------------------------------
# flag24
# ----------------------------------------------------------------------------
def flag24(a, lod):
    a.asset('flag24', lod)
    near = lod == 0
    a.tube((0.0, 0.0, 0.0), (0.0, 3.12, 0.0), 0.03, TURQ, 'paint', sides=8 if near else 6, cap=True)
    a.tube((0.0, -0.21, 0.0), (0.0, 0.20, 0.0), 0.06, PETROL, 'paint', sides=8 if near else 6, cap=True)     # capped foot
    if near:
        a.tube((0.0, 0.20, 0.0), (0.0, 0.23, 0.0), 0.075, ALU, 'metal', sides=8, cap=True)
    block(a, -0.29, 0.29, 2.33, 3.08, -0.036, 0.036, (PETROL, 'paint'))                           # the flag
    for z in (0.040, -0.040):
        c = (0.0, 2.7, 0.0)
        out(a, [(-0.268, 2.356, z), (0.268, 2.356, z), (0.268, 3.004, z), (-0.268, 3.004, z)], c, (ENAMEL, 'paint'))
        out(a, [(-0.268, 3.012, z), (0.268, 3.012, z), (0.268, 3.068, z), (-0.268, 3.068, z)], c, (MARI, 'paint'))
    pts = lantern(0.0, 3.175, 0.10, 0.15)                                                         # lantern finial
    c = (0.0, 3.17, 0.0)
    for z in (-0.04, 0.04):
        fan(a, [(x, y, z) for x, y in pts], c, (MARI, 'paint'))
    for i in range(5):
        (xa, ya), (xb, yb) = pts[i], pts[(i + 1) % 5]
        out(a, [(xa, ya, -0.04), (xb, yb, -0.04), (xb, yb, 0.04), (xa, ya, 0.04)], c, (MARI, 'paint'))
    block(a, -0.19, 0.19, 1.22, 1.74, 0.02, 0.085, (PETROL, 'paint'))                             # timetable case
    out(a, [(-0.15, 1.27, 0.089), (0.15, 1.27, 0.089), (0.15, 1.69, 0.089), (-0.15, 1.69, 0.089)], (0.0, 1.5, 0.0), (ENAMEL, 'paint'))
    if near:
        block(a, -0.21, 0.21, 1.74, 1.77, 0.0, 0.105, (SAGE, 'paint'))                            # its little hood
        for y in (1.30, 1.66):
            a.box((0.0, y, -0.02), (0.10, 0.03, 0.06), ALU, 'metal')                              # straps round the pole


# ----------------------------------------------------------------------------
# riveroffice
# ----------------------------------------------------------------------------
C = (0.0, 1.6, 0.0)
WX, WZ, T = 1.56, 0.91, 0.12


def wall(a, P, u0, u1, v0, v1, wo, hole, near):
    """One wall in the frame P, outer face at wo, lined inside at wo - T, with an optional real opening."""
    def rects(a0, a1, b0, b1):
        if not hole:
            return [(a0, a1, b0, b1)]
        h0, h1, g0, g1 = hole
        return [(a0, h0, b0, b1), (h1, a1, b0, b1), (h0, h1, b0, g0), (h0, h1, g1, b1)]
    for r0, r1, s0, s1 in rects(u0, u1, v0, v1):
        out(a, [P(r0, s0, wo), P(r1, s0, wo), P(r1, s1, wo), P(r0, s1, wo)], C, (BRICK, 'matte'))
    wi = wo - T if near else wo - 0.06
    if near:
        for r0, r1, s0, s1 in rects(u0 + T, u1 - T, 0.44, 2.86):
            out(a, [P(r0, s0, wi), P(r1, s0, wi), P(r1, s1, wi), P(r0, s1, wi)], C, (BISCUIT, 'matte'), True)
    if hole:
        h0, h1, g0, g1 = hole
        m = P((h0 + h1)/2, (g0 + g1)/2, (wo + wi)/2)
        for q in ([(h0, g0), (h1, g0)], [(h0, g1), (h1, g1)], [(h0, g0), (h0, g1)], [(h1, g0), (h1, g1)]):
            out(a, [P(q[0][0], q[0][1], wo), P(q[1][0], q[1][1], wo), P(q[1][0], q[1][1], wi), P(q[0][0], q[0][1], wi)], m, (BISCUIT, 'paint'), True)


def window(a, P, hole, wo, near, mullions):
    """Glass set 70 mm in, with an aluminium frame, mullions and (near) a transom."""
    h0, h1, g0, g1 = hole
    wg = wo - 0.07 if near else wo - 0.06
    out(a, [P(h0, g0, wg), P(h1, g0, wg), P(h1, g1, wg), P(h0, g1, wg)], C, (0x24424A, 'window'))
    K = (ALU, 'metal')
    if not near:
        for u in mullions:
            out(a, [P(u - 0.02, g0, wo - 0.05), P(u + 0.02, g0, wo - 0.05), P(u + 0.02, g1, wo - 0.05), P(u - 0.02, g1, wo - 0.05)], C, K)
        return
    f0, f1 = wo - 0.11, wo - 0.03
    pbox(a, P, h0, h0 + 0.04, g0, g1, f0, f1, K, 'u0')
    pbox(a, P, h1 - 0.04, h1, g0, g1, f0, f1, K, 'u1')
    pbox(a, P, h0 + 0.04, h1 - 0.04, g1 - 0.04, g1, f0, f1, K, 'v1 u0 u1')
    pbox(a, P, h0 + 0.04, h1 - 0.04, g0, g0 + 0.04, f0, f1, K, 'v0 u0 u1')
    for u in mullions:
        pbox(a, P, u - 0.015, u + 0.015, g0 + 0.04, g1 - 0.04, f0, f1, K, 'v0 v1')
    pbox(a, P, h0 + 0.04, h1 - 0.04, g0 + 0.385, g0 + 0.415, f0 + 0.01, f1 - 0.015, K, 'u0 u1')   # transom, set back from the mullions
    pbox(a, P, h0 - 0.06, h1 + 0.06, g0 - 0.06, g0, wo, wo + 0.06, (ENAMEL, 'paint'), 'w0')        # sill


def roof(a, near):
    x0, x1, ze, ya, yr = -1.78, 1.78, 1.13, 2.94, 3.66
    for s in (-1, 1):
        out(a, [(x0, ya, s*ze), (x1, ya, s*ze), (x1, yr, 0.0), (x0, yr, 0.0)], C, (SLATE, 'roof'))
        out(a, [(x0, 2.86, s*ze), (x1, 2.86, s*ze), (x1, ya, s*ze), (x0, ya, s*ze)], C, (SAGE, 'paint'))                    # eaves edge
        out(a, [(x0, 2.86, s*ze), (x1, 2.86, s*ze), (x1, 3.58, 0.0), (x0, 3.58, 0.0)], (0.0, 9.0, 0.0), (WET, 'matte'))    # soffit
        for x in (x0, x1):                                                                        # bargeboards
            out(a, [(x, 2.86, s*ze), (x, ya, s*ze), (x, yr, 0.0), (x, 3.58, 0.0)], C, (SAGE, 'paint'))
        if near:                                                                                  # standing seams
            k = (yr - ya)/ze
            for i in range(7):
                x = -1.5 + 0.5*i
                a.beam((x, ya + k*0.03 + 0.01, s*1.10), (x, ya + k*1.09 + 0.01, s*0.04), 0.03, 0x3A4543, 'roof', depth=0.03)
    for s in (-1, 1):                                                                             # gable walls up under the roof
        fan(a, [(s*WX, 2.9, -WZ), (s*WX, 2.9, WZ), (s*WX, 3.0, WZ), (s*WX, 3.58, 0.0), (s*WX, 3.0, -WZ)], C, (BRICK, 'matte'))
    a.tube((x0, 3.635, 0.0), (x1, 3.635, 0.0), 0.045, SAGE, 'paint', sides=6, cap=True)           # ridge roll, top y 3.68
    if near:
        a.tube((-1.0, 3.20, -0.55), (-1.0, 3.60, -0.55), 0.05, CAST, 'metal', sides=8, cap=False)   # stove flue
        a.tube((-1.0, 3.60, -0.55), (-1.0, 3.64, -0.55), 0.08, CAST, 'metal', sides=8, cap=True)


def riveroffice(a, lod):
    a.asset('riveroffice', lod)
    near = lod == 0
    F = XYZ                                                                                       # front: u = x, w = z
    B = lambda u, v, w: (u, v, -w)                                                                # rear
    L = lambda u, v, w: (-w, v, u)                                                                # -X side: u = z
    R = lambda u, v, w: (w, v, u)                                                                 # +X side
    block(a, -1.58, 1.58, -0.21, 0.42, -0.93, 0.93, (0x7E432E, 'matte'), skip='v0')               # raised brick plinth
    front, left = (-0.25, 1.25, 1.05, 2.30), (-0.45, 0.45, 1.05, 2.30)
    wall(a, F, -WX, WX, 0.42, 3.0, WZ, front, near)                                               # front and rear run up to the soffit
    wall(a, B, -WX, WX, 0.42, 3.0, WZ, None, near)
    wall(a, L, -WZ, WZ, 0.42, 2.9, WX, left, near)
    wall(a, R, -WZ, WZ, 0.42, 2.9, WX, None, near)
    window(a, F, front, WZ, near, (0.25, 0.75))
    window(a, L, left, WX, near, (0.0,))
    zs = 0.852 if near else 0.865                                                                 # clerk's half shutter
    out(a, [(0.265, 1.09, zs), (0.735, 1.09, zs), (0.735, 1.435, zs), (0.265, 1.435, zs)], C, (WARM, 'lit'))
    roof(a, near)
    # name fascia and its marigold line
    block(a, -1.45, 1.45, 2.47, 2.71, WZ, 0.925, (PETROL, 'paint'), skip='w0')
    block(a, -1.45, 1.45, 2.445, 2.47, WZ, 0.92, (MARI, 'paint'), skip='w0 v1')
    # the clock machine
    block(a, -1.10, -0.74, 1.11, 1.71, WZ, 1.03, (CAST, 'metal'), skip='w0')
    nd = 16 if near else 8
    dial = [(-0.92 + 0.115*cos(tau*k/nd), 1.50 + 0.115*sin(tau*k/nd), 1.048) for k in range(nd)]
    fan(a, dial, C, (ENAMEL, 'paint'))
    if near:
        bezel = [(-0.92 + 0.135*cos(tau*k/16), 1.50 + 0.135*sin(tau*k/16), 1.036) for k in range(16)]
        fan(a, bezel, C, (ALU, 'metal'))
        block(a, -1.12, -0.72, 1.71, 1.74, WZ, 1.05, (CAST, 'metal'), skip='w0')                  # hood
        block(a, -1.02, -0.82, 1.03, 1.11, WZ, 1.00, (CAST, 'metal'), skip='w0 v1')               # bracket
        block(a, -1.00, -0.84, 1.20, 1.225, 1.03, 1.036, (INK, 'matte'), skip='w0')               # ticket slot
        block(a, -1.02, -0.82, 1.17, 1.185, 1.03, 1.055, (ALU, 'metal'), skip='w0')               # its lip
        a.beam((-0.75, 1.36, 0.97), (-0.66, 1.36, 0.97), 0.03, ALU, 'metal', depth=0.03)          # side handle
        a.box((-0.65, 1.40, 0.97), (0.035, 0.11, 0.035), ENAMEL, 'paint')
    # outside lamp: a lantern on a short arm above the clock
    pts, cl = lantern(-0.92, 2.16, 0.12, 0.20), (-0.92, 2.16, 1.01)
    for z in (0.96, 1.06):
        fan(a, [(x, y, z) for x, y in pts], cl, (CREAM, 'glow'))
    for i in range(5):
        (xa, ya), (xb, yb) = pts[i], pts[(i + 1) % 5]
        out(a, [(xa, ya, 0.96), (xb, yb, 0.96), (xb, yb, 1.06), (xa, ya, 1.06)], cl, (CREAM, 'glow'))
    block(a, -0.935, -0.905, 2.12, 2.15, WZ, 0.97, (PETROL, 'paint'), skip='w0')
    # door and step on +X
    pbox(a, R, -0.42, 0.42, 0.42, 2.25, WX, WX + 0.02, (PETROL, 'paint'), 'w0')
    out(a, [R(-0.28, 1.35, WX + 0.032), R(0.28, 1.35, WX + 0.032), R(0.28, 2.05, WX + 0.032), R(-0.28, 2.05, WX + 0.032)], C, (0x24424A, 'window'))
    block(a, WX, 1.78, -0.21, 0.21, -0.45, 0.45, (0x7E432E, 'matte'), skip='u0 v0')
    if near:
        pbox(a, R, -0.50, 0.50, 2.25, 2.31, WX, WX + 0.14, (SAGE, 'paint'), 'w0')                 # door hood
        a.box((WX + 0.04, 1.25, 0.33), (0.04, 0.05, 0.12), ALU, 'metal')                          # handle
    # downpipe and gutter at the front right
    a.tube((1.48, 0.0, 1.02), (1.48, 2.84, 1.02), 0.035, TURQ, 'paint', sides=6, cap=False)
    block(a, -1.70, 1.70, 2.82, 2.88, 0.98, 1.10, (SAGE, 'paint'))
    if near:
        for y in (0.60, 2.20):
            a.box((1.48, y, 0.955), (0.10, 0.03, 0.09), TURQ, 'paint')
        # inside
        xi, zi = WX - T, WZ - T
        out(a, [(-xi, 0.44, -zi), (xi, 0.44, -zi), (xi, 0.44, zi), (-xi, 0.44, zi)], (0.0, -5.0, 0.0), (0x5B4A3C, 'matte'))   # floor
        out(a, [(-xi, 2.86, -zi), (xi, 2.86, -zi), (xi, 2.86, zi), (-xi, 2.86, zi)], (0.0, 9.0, 0.0), (BISCUIT, 'matte'))     # ceiling
        block(a, -0.20, 1.20, 0.44, 1.00, 0.50, zi, (WOOD, 'matte'), skip='v0 w1')                # counter under the window
        block(a, -1.30, -0.30, 0.44, 1.90, -zi, -0.55, (CAST, 'matte'), skip='v0 w0')             # cabinet on the rear wall
        for i in range(3):
            y = 0.75 + 0.36*i
            out(a, [(-1.24, y, -0.545), (-0.36, y, -0.545), (-0.36, y + 0.26, -0.545), (-1.24, y + 0.26, -0.545)], (0.0, 1.0, -5.0), (INK, 'matte'))
        a.tube((0.5, 2.55, 0.2), (0.5, 2.86, 0.2), 0.01, INK, 'matte', sides=4, cap=False)        # pendant lamp
        a.box((0.5, 2.51, 0.2), (0.22, 0.08, 0.22), CREAM, 'glow')


def create(a):
    for lod in (0, 1):
        stand24(a, lod)
        flag24(a, lod)
        riveroffice(a, lod)
