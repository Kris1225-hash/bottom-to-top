"""Bottom to Top · group 68 · Steel End platform furniture: bookinghall, linekey, penninebench, totem. LOD 0 and 1.

Metres, +Y up, +Z to the platform. One 'body' part at zero per model and level. Foundations go to y -0.16.

bookinghall
  wall footprint     x -4.57..+4.57 (9.14), z -1.45..+1.45 (2.90); eaves y 3.25 (walls run on to 3.40 under the soffit)
  whole building     x +-4.80, z -1.66..+2.90 (sign face 2.904), top y 5.75 (chimney pots)
  below y 2.35       nothing in front of z 1.53 (bay frame and sills reach 1.52/1.53, drainpipe 1.525)
  main roof          ridge along X at y 4.50, eaves z +-1.66; cross wing over the bay: ridge along Z at y 5.05,
                     x +-1.75, z -1.66..+1.75, gabled front and back
  canopy             cantilevered from the wall: x +-4.30, y 3.10 at the wall falling to 2.86 at z 2.88, valance to
                     z 2.90 with its scallops down to y 2.48; five gussets, all above y 2.38
  STEEL END sign     on top of the canopy front: cream blank centre (0, 3.07, 2.904), 2.46 x 0.33, normal +Z,
                     in a dark board x +-1.30, y 2.90..3.24
  poster frame       platform wall: cream sheet centre (3.75, 1.60, 1.479), 0.60 wide x 0.80 high, normal +Z
  lit bay            x +-1.10, y 1.00..2.55, lit panes at z 1.39 in a honey frame; booking hatch x 2.2..3.0,
                     y 1.05..1.80 (closed shutter with a lit slit); vestibule x -3.7..-2.6, y 0..2.30, 0.45 deep,
                     with an inner door, lit fanlight and lamp
  ridge emblem       front gable, three peaks over a bar, x +-0.32, y 3.90..4.28, z 1.454/1.458
  back               three sash windows with stone lintels, the wing's rear gable, drainpipe
linekey   x +-0.27, z -0.18..+0.19 (lever grip to z 0.16), top y 1.66. All of these are on the +Z face:
  staff slot         a real recess in the brass trough: opening x +-0.150, y 1.005..1.035, mouth at z 0.190, bronze
                     walls back to a dark face at z 0.157 (33 mm deep), bright lip 5 mm wide round the mouth; staff along X
  lenses             two 56 mm cutouts, centres (-0.07, 1.16) red and (+0.07, 1.16) green, recessed disc at z 0.142
                     inside a brass ring standing to z 0.152; put the lenses at z 0.146
  LINE CLEAR label   cream blank centre (0, 1.28, 0.146), 0.24 x 0.06, normal +Z
  ticket aperture    x 0.07..0.17, y 0.905..0.920, z 0.146
  lever on +X, pivot (0.21, 0.98, 0), grip at (0.27, 1.13, 0.12); bell on top; grab handle on -X
penninebench  x +-1.05, z -0.305..+0.30, seat top y 0.447, back rail top y 0.90. Arms at the ends only, so seats
  at x 0 and +-0.65 are clear; middle legs at x +-0.33.
totem     board x +-1.435, y 1.60..2.24, z +-0.04; feet at x +-1.01 (z +-0.105); top y 2.24.
  lettering areas    deep red blanks, centre (0, 1.92), 2.33 x 0.36, at z +0.044 (normal +Z) and z -0.044 (normal -Z)

Nothing was run here. Rough estimates: bookinghall 2,400 / 600 (5,400 / 1,140), linekey 560 / 190 (1,680 / 352),
penninebench 480 / 150 (728 / 164), totem 130 / 110 (496 / 154).
"""
from math import cos, sin, sqrt, tau

BLUE, RUST, STONE, MAROON, HONEY, CREAM, SLATE, WARM, INK, GLASS = 0x3A4654, 0x9A4A35, 0xC9BFA6, 0x5B1F2A, 0xD9A441, 0xEFE3C9, 0x39424A, 0xFFD98A, 0x161B1F, 0x1E2D33
REDEN, DEEP, WHITE, TIMBER, BRASS, CAST, STEEL, POT = 0xA8322A, 0x7A1620, 0xF4F0E6, 0xB07A45, 0xC9A24A, 0x1F2E2B, 0x8D979A, 0xB5653C
C = (0.0, 1.8, 0.0)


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


def pbox(a, P, u0, u1, v0, v1, w0, w1, key, skip=''):
    """Box in the frame P(u, v, w); skip any of 'u0' 'u1' 'v0' 'v1' 'w0' 'w1' (space separated)."""
    c = P((u0 + u1)/2, (v0 + v1)/2, (w0 + w1)/2)
    faces = {'u0': [(u0, v0, w0), (u0, v1, w0), (u0, v1, w1), (u0, v0, w1)], 'u1': [(u1, v0, w0), (u1, v1, w0), (u1, v1, w1), (u1, v0, w1)],
             'v0': [(u0, v0, w0), (u1, v0, w0), (u1, v0, w1), (u0, v0, w1)], 'v1': [(u0, v1, w0), (u1, v1, w0), (u1, v1, w1), (u0, v1, w1)],
             'w0': [(u0, v0, w0), (u1, v0, w0), (u1, v1, w0), (u0, v1, w0)], 'w1': [(u0, v0, w1), (u1, v0, w1), (u1, v1, w1), (u0, v1, w1)]}
    for name, q in faces.items():
        if name not in skip.split():
            out(a, [P(*p) for p in q], c, key)


XYZ = lambda u, v, w: (u, v, w)
BACK = lambda u, v, w: (u, v, -w)
LEFT = lambda u, v, w: (-w, v, u)
RIGHT = lambda u, v, w: (w, v, u)


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    pbox(a, XYZ, x0, x1, y0, y1, z0, z1, key, skip)


def fan(a, pts, c, key):
    for i in range(1, len(pts) - 1):
        out(a, [pts[0], pts[i], pts[i + 1]], c, key)


def ridge_emblem(a, cx, y0, z, k, outer, centre):
    """Three peaks over a bar, facing +Z; k scales it (k = 1 is 0.64 wide and 0.38 high)."""
    flat = lambda pts, zz, key: out(a, [(cx + x*k, y0 + y*k, zz) for x, y in pts], (cx, y0, zz - 1.0), key)
    flat([(-0.30, 0.05), (-0.10, 0.05), (-0.20, 0.25)], z, outer)
    flat([(0.10, 0.05), (0.30, 0.05), (0.20, 0.23)], z, outer)
    flat([(-0.15, 0.05), (0.15, 0.05), (0.0, 0.38)], z + 0.004, centre)
    flat([(-0.32, 0.0), (0.32, 0.0), (0.32, 0.05), (-0.32, 0.05)], z, outer)


# ----------------------------------------------------------------------------
# bookinghall
# ----------------------------------------------------------------------------
W, D = 4.57, 1.45


def brick(a, P, r0, r1, s0, s1, wo):
    """Wall face: blue engineering brick to y 0.75, rusty red above."""
    for t0, t1, col in ((s0, min(s1, 0.75), BLUE), (max(s0, 0.75), s1, RUST)):
        if t1 - t0 > 1e-6 and r1 - r0 > 1e-6:
            out(a, [P(r0, t0, wo), P(r1, t0, wo), P(r1, t1, wo), P(r0, t1, wo)], C, (col, 'matte'))


def wall(a, P, u0, u1, v0, v1, wo, holes):
    """A wall with real openings; each hole is (h0, h1, g0, g1, depth, reveal key), in order along u."""
    cur = u0
    for h0, h1, g0, g1, d, key in holes:
        brick(a, P, cur, h0, v0, v1, wo)
        brick(a, P, h0, h1, v0, g0, wo)
        brick(a, P, h0, h1, g1, v1, wo)
        m = P((h0 + h1)/2, (g0 + g1)/2, wo - d/2)
        for qa, qb in (((h0, g0), (h1, g0)), ((h0, g1), (h1, g1)), ((h0, g0), (h0, g1)), ((h1, g0), (h1, g1))):
            out(a, [P(qa[0], qa[1], wo), P(qb[0], qb[1], wo), P(qb[0], qb[1], wo - d), P(qa[0], qa[1], wo - d)], m, key, True)
        cur = h1
    brick(a, P, cur, u1, v0, v1, wo)


def dressings(a, P, h, wo):
    """Stone lintel and sill round an opening."""
    h0, h1, g0, g1 = h[:4]
    pbox(a, P, h0 - 0.12, h1 + 0.12, g1, g1 + 0.20, wo, wo + 0.02, (STONE, 'stone'), 'w0')
    pbox(a, P, h0 - 0.08, h1 + 0.08, g0 - 0.07, g0, wo, wo + 0.06, (STONE, 'stone'), 'w0')


def sash(a, P, h, wo, near):
    """A dark sash window set in its reveal, with a cream frame and meeting rail."""
    h0, h1, g0, g1, d = h[:5]
    wg = wo - d
    out(a, [P(h0, g0, wg), P(h1, g0, wg), P(h1, g1, wg), P(h0, g1, wg)], C, (GLASS, 'window'))
    dressings(a, P, h, wo)
    if not near:
        return
    K, b = (CREAM, 'paint'), 0.045
    pbox(a, P, h0, h0 + b, g0, g1, wg, wg + 0.04, K, 'u0 w0')
    pbox(a, P, h1 - b, h1, g0, g1, wg, wg + 0.04, K, 'u1 w0')
    pbox(a, P, h0 + b, h1 - b, g1 - b, g1, wg, wg + 0.04, K, 'v1 w0 u0 u1')
    pbox(a, P, h0 + b, h1 - b, g0, g0 + b, wg, wg + 0.04, K, 'v0 w0 u0 u1')
    gm = (g0 + g1)/2
    pbox(a, P, h0 + b, h1 - b, gm - 0.02, gm + 0.02, wg, wg + 0.03, K, 'w0 u0 u1')


def scallops(a, p, q, n, d, z, key):
    """A scalloped edge hanging below the line p-q in the plane z: n pointed drops d deep."""
    dx, dy = (q[0] - p[0])/n, (q[1] - p[1])/n
    l = sqrt(dx*dx + dy*dy)
    nx, ny = dy/l, -dx/l
    if ny > 0:
        nx, ny = -nx, -ny
    for i in range(n):
        ax, ay = p[0] + dx*i, p[1] + dy*i
        out(a, [(ax, ay, z), (ax + dx, ay + dy, z), (ax + dx/2 + nx*d, ay + dy/2 + ny*d, z)], (0.0, 3.0, z - 1.0), key)


def roofs(a, near):
    S, F, U = (SLATE, 'roof'), (MAROON, 'paint'), (0xD8CDB2, 'matte')
    up = (0.0, 9.0, 0.0)
    for s in (-1, 1):
        # main range, ridge along X
        out(a, [(-4.8, 3.30, s*1.66), (4.8, 3.30, s*1.66), (4.8, 4.50, 0.0), (-4.8, 4.50, 0.0)], C, S)
        out(a, [(-4.8, 3.22, s*1.66), (4.8, 3.22, s*1.66), (4.8, 4.42, 0.0), (-4.8, 4.42, 0.0)], up, U)
        out(a, [(-4.8, 3.22, s*1.66), (4.8, 3.22, s*1.66), (4.8, 3.30, s*1.66), (-4.8, 3.30, s*1.66)], C, F)
        for x in (-4.8, 4.8):
            out(a, [(x, 3.30, s*1.66), (x, 4.50, 0.0), (x, 4.26, 0.0), (x, 3.06, s*1.66)], C, F)   # bargeboards
        # cross wing, ridge along Z
        out(a, [(s*1.75, 3.25, -1.66), (s*1.75, 3.25, 1.75), (0.0, 5.05, 1.75), (0.0, 5.05, -1.66)], C, S)
        out(a, [(s*1.75, 3.17, -1.66), (s*1.75, 3.17, 1.75), (0.0, 4.97, 1.75), (0.0, 4.97, -1.66)], up, U)
        out(a, [(s*1.75, 3.17, -1.66), (s*1.75, 3.17, 1.75), (s*1.75, 3.25, 1.75), (s*1.75, 3.25, -1.66)], C, F)
        for z in (1.75, -1.66):
            out(a, [(s*1.75, 3.25, z), (0.0, 5.05, z), (0.0, 4.80, z), (s*1.75, 3.00, z)], C, F)
        if near:                                                                                  # scalloped, stitched front boards
            scallops(a, (s*1.75, 3.00), (0.0, 4.80), 9, 0.07, 1.75, F)
            for i in range(8):
                t = (i + 0.75)/9
                x, y = s*1.75*(1 - t), 3.125 + 1.80*t
                out(a, [(x - 0.02, y, 1.754), (x, y - 0.02, 1.754), (x + 0.02, y, 1.754), (x, y + 0.02, 1.754)], (0.0, 3.0, 0.0), (CREAM, 'paint'))
    for z in (D, -D):                                                                             # gable brickwork under the wing
        out(a, [(-1.526, 3.40, z), (1.526, 3.40, z), (0.0, 4.97, z)], C, (RUST, 'matte'))
    for x in (-W, W):                                                                             # end gables of the main range
        fan(a, [(x, 3.25, -D), (x, 3.25, D), (x, 3.37, D), (x, 4.42, 0.0), (x, 3.37, -D)], C, (RUST, 'matte'))
    block(a, -0.04, 0.04, 4.95, 5.36, 1.71, 1.79, F)                                              # finial on the front gable
    ridge_emblem(a, 0.0, 3.90, 1.454, 1.0, (CREAM, 'paint'), (HONEY, 'paint'))
    for x in (-3.3, 3.3):                                                                         # chimneys
        block(a, x - 0.28, x + 0.28, 4.0, 5.30, -0.22, 0.22, (RUST, 'matte'), skip='v0')
        block(a, x - 0.32, x + 0.32, 5.30, 5.40, -0.26, 0.26, (STONE, 'stone'))
        for dx in (-0.13, 0.13):
            a.tube((x + dx, 5.40, 0.0), (x + dx, 5.75, 0.0), 0.085, POT, 'matte', sides=8 if near else 6, cap=True)


def gusset(a, x, near):
    """A filigree bracket under the canopy, all above y 2.38: wall leg, top leg, a curved brace and a ring."""
    yu = lambda z: 3.02 - (z - 1.47)*0.168
    K = (MAROON, 'paint')
    arc = [(1.47, 2.42), (1.70, 2.62), (2.10, 2.76), (2.60, yu(2.60))]
    if not near:
        a.beam((x, 2.42, 1.47), (x, yu(2.60), 2.60), 0.04, K[0], K[1], depth=0.04)
        return
    a.box((x, 2.715, 1.47), (0.04, 0.63, 0.04), K[0], K[1])
    a.beam((x, yu(1.47), 1.47), (x, yu(2.60), 2.60), 0.04, K[0], K[1], depth=0.04)
    for (za, ya), (zb, yb) in zip(arc, arc[1:]):
        a.beam((x, ya, za), (x, yb, zb), 0.035, K[0], K[1], depth=0.035)
    cz, cy, r = 1.74, 2.82, 0.10
    for k in range(8):
        t0, t1 = tau*k/8, tau*(k + 1)/8
        a.beam((x, cy + r*sin(t0), cz + r*cos(t0)), (x, cy + r*sin(t1), cz + r*cos(t1)), 0.03, K[0], K[1], depth=0.02)


def bookinghall(a, lod):
    a.asset('bookinghall', lod)
    near = lod == 0
    Cr = (CREAM, 'paint')
    vest, small, bay, hatch = (-3.7, -2.6, 0.0, 2.30, 0.45, Cr), (-2.25, -1.75, 1.2, 2.2, 0.08, Cr), (-1.1, 1.1, 1.0, 2.55, 0.06, (HONEY, 'paint')), (2.2, 3.0, 1.05, 1.80, 0.08, Cr)
    rear = [(-3.4, -2.6, 1.1, 2.3, 0.08, Cr), (-0.45, 0.45, 1.1, 2.3, 0.08, Cr), (2.6, 3.4, 1.1, 2.3, 0.08, Cr)]
    end = (-0.4, 0.4, 1.2, 2.2, 0.08, Cr)
    wall(a, XYZ, -W, W, -0.16, 3.40, D, [vest, small, bay, hatch])
    wall(a, BACK, -W, W, -0.16, 3.40, D, rear)
    wall(a, LEFT, -D, D, -0.16, 3.25, W, [end])
    wall(a, RIGHT, -D, D, -0.16, 3.25, W, [end])
    sash(a, XYZ, small, D, near)
    for h in rear:
        sash(a, BACK, h, D, near)
    sash(a, LEFT, end, W, near)
    sash(a, RIGHT, end, W, near)
    # lit vestibule
    zb = D - 0.45
    out(a, [(-3.7, 0.0, zb), (-2.6, 0.0, zb), (-2.6, 2.30, zb), (-3.7, 2.30, zb)], C, Cr)
    out(a, [(-3.55, 0.0, zb + 0.012), (-2.75, 0.0, zb + 0.012), (-2.75, 2.0, zb + 0.012), (-3.55, 2.0, zb + 0.012)], C, (MAROON, 'paint'))
    out(a, [(-3.55, 2.04, zb + 0.012), (-2.75, 2.04, zb + 0.012), (-2.75, 2.24, zb + 0.012), (-3.55, 2.24, zb + 0.012)], C, (WARM, 'lit'))
    a.box((-3.15, 2.26, 1.25), (0.18, 0.08, 0.18), WARM, 'glow')
    block(a, -3.82, -2.48, 2.30, 2.50, D, D + 0.02, (STONE, 'stone'), skip='w0')
    if near:
        a.box((-2.80, 1.02, zb + 0.03), (0.03, 0.12, 0.04), BRASS, 'metal')                       # door handle
        for y in (0.25, 1.05):                                                                    # door panels
            out(a, [(-3.47, y, zb + 0.016), (-2.83, y, zb + 0.016), (-2.83, y + 0.70, zb + 0.016), (-3.47, y + 0.70, zb + 0.016)], C, (0x4A1822, 'paint'))
    # the lighted bay
    out(a, [(-1.1, 1.0, 1.39), (1.1, 1.0, 1.39), (1.1, 2.55, 1.39), (-1.1, 2.55, 1.39)], C, (WARM, 'lit'))
    block(a, -1.25, 1.25, 2.55, 2.80, D, D + 0.03, (STONE, 'stone'), skip='w0')
    block(a, -1.25, 1.25, 0.92, 1.00, D, 1.53, (STONE, 'stone'), skip='w0')
    H = (HONEY, 'paint')
    for x in ((-0.55, 0.0, 0.55) if near else (0.0,)):
        block(a, x - 0.025, x + 0.025, 1.07, 2.48, 1.39, 1.52, H, skip='w0 v0 v1')
    block(a, -1.1, -1.03, 1.0, 2.55, 1.39, 1.52, H, skip='w0 u0')
    block(a, 1.03, 1.1, 1.0, 2.55, 1.39, 1.52, H, skip='w0 u1')
    block(a, -1.03, 1.03, 2.48, 2.55, 1.39, 1.52, H, skip='w0 v1 u0 u1')
    block(a, -1.03, 1.03, 1.0, 1.07, 1.39, 1.52, H, skip='w0 v0 u0 u1')
    if near:
        block(a, -1.03, 1.03, 2.03, 2.07, 1.40, 1.50, H, skip='w0 u0 u1')
    # booking hatch: closed shutter with a lit slit, a shelf, a lintel
    out(a, [(2.2, 1.05, 1.37), (3.0, 1.05, 1.37), (3.0, 1.80, 1.37), (2.2, 1.80, 1.37)], C, (0xE5D9BC, 'paint'))
    out(a, [(2.3, 1.09, 1.374), (2.9, 1.09, 1.374), (2.9, 1.13, 1.374), (2.3, 1.13, 1.374)], C, (WARM, 'lit'))
    block(a, 2.12, 3.08, 1.00, 1.05, D, 1.52, H, skip='w0')
    block(a, 2.08, 3.12, 1.80, 2.00, D, D + 0.02, (STONE, 'stone'), skip='w0')
    if near:
        for i in range(1, 5):
            x = 2.2 + 0.16*i
            out(a, [(x - 0.004, 1.15, 1.374), (x + 0.004, 1.15, 1.374), (x + 0.004, 1.78, 1.374), (x - 0.004, 1.78, 1.374)], C, (0xB9AD90, 'paint'))
    # poster frame on the platform wall
    block(a, 3.40, 4.10, 1.15, 2.05, D, 1.475, (0x3A1218, 'paint'), skip='w0')
    out(a, [(3.45, 1.20, 1.479), (4.05, 1.20, 1.479), (4.05, 2.00, 1.479), (3.45, 2.00, 1.479)], C, Cr)
    # plinth course, drainpipes
    for x0, x1 in ((-4.59, -3.7), (-2.6, 4.59)):
        block(a, x0, x1, 0.72, 0.78, D, D + 0.02, (BLUE, 'matte'), skip='w0')
    block(a, -4.59, 4.59, 0.72, 0.78, -D - 0.02, -D, (BLUE, 'matte'), skip='w1')
    for x, z in ((4.42, 1.49), (-4.42, -1.49)):
        a.tube((x, 0.0, z), (x, 3.25, z), 0.035, CAST, 'paint', sides=6, cap=False)
    roofs(a, near)
    # cantilevered canopy with its valance, gussets and the name board
    out(a, [(-4.3, 3.10, D), (4.3, 3.10, D), (4.3, 2.86, 2.88), (-4.3, 2.86, 2.88)], C, (SLATE, 'roof'))
    out(a, [(-4.3, 3.05, D), (4.3, 3.05, D), (4.3, 2.81, 2.88), (-4.3, 2.81, 2.88)], (0.0, 9.0, 2.0), (0xD8CDB2, 'matte'))
    block(a, -4.3, 4.3, 2.56, 2.90, 2.86, 2.90, (MAROON, 'paint'))
    for x in (-4.3, 4.3):
        out(a, [(x, 3.10, D), (x, 2.86, 2.88), (x, 2.56, 2.88), (x, 2.80, D)], C, (MAROON, 'paint'))
    if near:
        scallops(a, (-4.3, 2.56), (4.3, 2.56), 43, 0.08, 2.90, (MAROON, 'paint'))
    for x in (-4.1, -2.05, 0.0, 2.05, 4.1):
        gusset(a, x, near)
    block(a, -1.30, 1.30, 2.90, 3.24, 2.86, 2.90, (0x2A1A1C, 'paint'), skip='v0')
    out(a, [(-1.23, 2.905, 2.904), (1.23, 2.905, 2.904), (1.23, 3.235, 2.904), (-1.23, 3.235, 2.904)], C, Cr)
    for x in (-1.0, 1.0):
        a.beam((x, 3.20, 2.87), (x, 3.01, 2.0), 0.03, CAST, 'paint', depth=0.03)


# ----------------------------------------------------------------------------
# linekey
# ----------------------------------------------------------------------------
def linekey(a, lod):
    a.asset('linekey', lod)
    near = lod == 0
    n = 8 if near else 6
    K, M = (CAST, 'metal'), (0x5A1E22, 'paint')
    block(a, -0.20, 0.20, -0.16, 0.10, -0.18, 0.18, K, skip='v0')                                 # plinth
    a.tube((0.0, 0.10, 0.0), (0.0, 0.87, 0.0), 0.085, CAST, 'metal', sides=n, cap=False)          # pillar
    if near:
        for y in (0.10, 0.80):
            a.tube((0.0, y, 0.0), (0.0, y + 0.06, 0.0), 0.11, CAST, 'metal', sides=8, cap=True)
    block(a, -0.21, 0.21, 0.86, 1.36, -0.14, 0.14, M)                                             # instrument case
    hood = [(-0.14, 1.36), (0.14, 1.36), (0.09, 1.44), (-0.09, 1.44)]                             # bevelled top, (z, y)
    hc = (0.0, 1.39, 0.0)
    for i in range(4):
        (za, ya), (zb, yb) = hood[i], hood[(i + 1) % 4]
        if i != 0:
            out(a, [(-0.21, ya, za), (0.21, ya, za), (0.21, yb, zb), (-0.21, yb, zb)], hc, K)
    for x in (-0.21, 0.21):
        out(a, [(x, y, z) for z, y in hood], hc, K)
    front = (0.0, 1.1, -5.0)
    out(a, [(-0.12, 1.25, 0.146), (0.12, 1.25, 0.146), (0.12, 1.31, 0.146), (-0.12, 1.31, 0.146)], front, (CREAM, 'paint'))   # label
    for x in (-0.07, 0.07):                                                                       # lens cutouts
        a.tube((x, 1.16, 0.139), (x, 1.16, 0.142), 0.028, INK, 'matte', sides=12 if near else 6, cap=True)
        if near:
            a.tube((x, 1.16, 0.14), (x, 1.16, 0.152), 0.036, BRASS, 'metal', sides=12, cap=False)
    # staff trough: a brass casting with a real recess, x +-0.150, y 1.005..1.035, from the mouth at z 0.190 back to z 0.157
    block(a, -0.17, 0.17, 0.98, 1.06, 0.14, 0.19, (BRASS, 'metal'), skip='w0 w1')

    def surround(o, i, key):
        """The part of the front face (z 0.19) between an outer and an inner rectangle (x0, x1, y0, y1)."""
        for x0, x1, y0, y1 in ((o[0], o[1], o[2], i[2]), (o[0], o[1], i[3], o[3]), (o[0], i[0], i[2], i[3]), (i[1], o[1], i[2], i[3])):
            out(a, [(x0, y0, 0.19), (x1, y0, 0.19), (x1, y1, 0.19), (x0, y1, 0.19)], front, key)
    mouth = (-0.150, 0.150, 1.005, 1.035)
    surround((-0.17, 0.17, 0.98, 1.06), (-0.155, 0.155, 1.000, 1.040), (BRASS, 'metal'))
    surround((-0.155, 0.155, 1.000, 1.040), mouth, (0xE8C566, 'metal'))                           # bright lip
    inside = (0.0, 1.02, 0.1735)
    for (xa, ya), (xb, yb) in (((-0.15, 1.005), (0.15, 1.005)), ((-0.15, 1.035), (0.15, 1.035)), ((-0.15, 1.005), (-0.15, 1.035)), ((0.15, 1.005), (0.15, 1.035))):
        out(a, [(xa, ya, 0.19), (xb, yb, 0.19), (xb, yb, 0.157), (xa, ya, 0.157)], inside, (0x6B4E22, 'metal'), True)   # bronze interior
    out(a, [(-0.15, 1.005, 0.157), (0.15, 1.005, 0.157), (0.15, 1.035, 0.157), (-0.15, 1.035, 0.157)], front, (INK, 'matte'))   # dark back
    out(a, [(0.07, 0.905, 0.146), (0.17, 0.905, 0.146), (0.17, 0.920, 0.146), (0.07, 0.920, 0.146)], front, (INK, 'matte'))    # ticket aperture
    # lever on +X
    a.tube((0.20, 0.98, 0.0), (0.25, 0.98, 0.0), 0.04, CAST, 'metal', sides=n, cap=True)
    a.beam((0.245, 0.98, 0.0), (0.27, 1.10, 0.10), 0.02, STEEL, 'metal', depth=0.02)
    a.tube((0.27, 1.07, 0.085), (0.27, 1.16, 0.13), 0.018, INK, 'rubber', sides=6, cap=True)
    # grab handle on -X
    a.box((-0.225, 1.10, 0.0), (0.02, 0.30, 0.02), STEEL, 'metal')
    for y in (0.95, 1.25):
        a.box((-0.215, y, 0.0), (0.03, 0.02, 0.02), STEEL, 'metal')
    # ringed brass bell
    a.tube((0.0, 1.43, 0.0), (0.0, 1.54, 0.0), 0.015, CAST, 'metal', sides=6, cap=False)
    m = 10 if near else 6
    prof = [(0.0, 1.66), (0.05, 1.65), (0.085, 1.60), (0.095, 1.54), (0.10, 1.52)]
    rings = [[(r*cos(tau*k/m), y, r*sin(tau*k/m)) for k in range(m)] for r, y in prof]
    for j in range(len(prof) - 1):
        for k in range(m):
            k1 = (k + 1) % m
            out(a, [rings[j][k], rings[j][k1], rings[j + 1][k1], rings[j + 1][k]], (0.0, 1.45, 0.0), (BRASS, 'metal'))
    if near:
        a.tube((0.0, 1.512, 0.0), (0.0, 1.528, 0.0), 0.106, 0xA98432, 'metal', sides=10, cap=False)   # the ring round its lip
        a.beam((0.0, 1.44, 0.10), (0.0, 1.55, 0.115), 0.012, STEEL, 'metal', depth=0.012)             # striker
        a.box((0.0, 1.56, 0.112), (0.03, 0.03, 0.03), STEEL, 'metal')


# ----------------------------------------------------------------------------
# penninebench
# ----------------------------------------------------------------------------
def penninebench(a, lod):
    a.asset('penninebench', lod)
    near = lod == 0
    R = (REDEN, 'paint')

    def strap(pts, w=0.05, d=0.04):
        for p, q in zip(pts, pts[1:]):
            a.beam(p, q, w, R[0], R[1], depth=d)
    if near:
        for z in (-0.13, -0.01, 0.11, 0.23):
            a.box((0.0, 0.432, z), (2.0, 0.03, 0.10), TIMBER, 'matte')
        for y in (0.64, 0.80):
            a.box((0.0, y, -0.262), (2.0, 0.09, 0.025), TIMBER, 'matte')
    else:
        a.box((0.0, 0.432, 0.05), (2.0, 0.03, 0.46), TIMBER, 'matte')
        a.box((0.0, 0.72, -0.262), (2.0, 0.25, 0.025), TIMBER, 'matte')
    a.tube((-1.02, 0.878, -0.275), (1.02, 0.878, -0.275), 0.022, CREAM, 'paint', sides=6, cap=near)   # cream rails
    if near:
        a.tube((-1.02, 0.40, 0.26), (1.02, 0.40, 0.26), 0.02, CREAM, 'paint', sides=6, cap=True)
    for s in (-1, 1):
        x = s*1.025
        if near:
            strap([(x, 0.0, 0.28), (x, 0.18, 0.25), (x, 0.41, 0.24)])                             # curved front leg
            strap([(x, 0.0, -0.285), (x, 0.20, -0.22), (x, 0.42, -0.21), (x, 0.90, -0.28)])       # rear leg into the back
            strap([(x, 0.40, -0.21), (x, 0.40, 0.24)])
            a.box((x, 0.535, 0.22), (0.05, 0.25, 0.04), REDEN, 'paint')                           # arm post
            strap([(x, 0.66, -0.25), (x, 0.66, 0.22)], d=0.035)                                   # arm
            a.tube((x - 0.025, 0.66, 0.24), (x + 0.025, 0.66, 0.24), 0.05, REDEN, 'paint', sides=8, cap=True)   # its round end
            for z in (-0.12, 0.0, 0.12):
                a.box((x, 0.683, z), (0.054, 0.012, 0.03), 0x8E2A24, 'paint')                     # ribs
            xm = s*0.33                                                                           # a plain middle leg frame
            strap([(xm, 0.0, 0.27), (xm, 0.41, 0.24)])
            strap([(xm, 0.0, -0.27), (xm, 0.42, -0.20)])
            strap([(xm, 0.40, -0.20), (xm, 0.40, 0.24)])
        else:
            strap([(x, 0.0, 0.28), (x, 0.41, 0.24)])
            strap([(x, 0.0, -0.285), (x, 0.42, -0.21), (x, 0.90, -0.28)])
            strap([(x, 0.66, -0.25), (x, 0.66, 0.26)])
            strap([(x, 0.40, -0.21), (x, 0.40, 0.24)])


# ----------------------------------------------------------------------------
# totem
# ----------------------------------------------------------------------------
def totem(a, lod):
    a.asset('totem', lod)
    near = lod == 0
    x0, y0, y1, c = 1.435, 1.60, 2.24, 0.12
    o = [(-x0 + c, y0), (x0 - c, y0), (x0, y0 + c), (x0, y1 - c), (x0 - c, y1), (-x0 + c, y1), (-x0, y1 - c), (-x0, y0 + c)]
    mid = (0.0, 1.92, 0.0)
    for z in (-0.04, 0.04):
        fan(a, [(x, y, z) for x, y in o], mid, (MAROON, 'paint'))
    for i in range(8):
        (xa, ya), (xb, yb) = o[i], o[(i + 1) % 8]
        out(a, [(xa, ya, -0.04), (xb, yb, -0.04), (xb, yb, 0.04), (xa, ya, 0.04)], mid, (MAROON, 'paint'))
    shrink = lambda k: [(x - k*(1 if x > 0 else -1), 1.92 + (y - 1.92)*(0.32 - k)/0.32) for x, y in o]
    A, B = shrink(0.03), shrink(0.045)
    for z in (-0.044, 0.044):
        out(a, [(-1.165, 1.74, z), (1.165, 1.74, z), (1.165, 2.10, z), (-1.165, 2.10, z)], mid, (DEEP, 'paint'))      # lettering blank
        if near:
            for i in range(8):                                                                    # thin white outer line
                j = (i + 1) % 8
                out(a, [(A[i][0], A[i][1], z), (A[j][0], A[j][1], z), (B[j][0], B[j][1], z), (B[i][0], B[i][1], z)], mid, (WHITE, 'paint'))
    for s in (-1, 1):
        block(a, s*1.01 - 0.05, s*1.01 + 0.05, 0.10, 1.62, -0.035, 0.035, (MAROON, 'paint'), skip='v0 v1')            # post
        block(a, s*1.01 - 0.08, s*1.01 + 0.08, -0.16, 0.12, -0.105, 0.105, (CAST, 'metal'), skip='v0')                # foot
        if near:
            block(a, s*1.01 - 0.065, s*1.01 + 0.065, 1.54, 1.60, -0.05, 0.05, (CAST, 'metal'))                        # collar under the board


def create(a):
    for lod in (0, 1):
        bookinghall(a, lod)
        linekey(a, lod)
        penninebench(a, lod)
        totem(a, lod)
