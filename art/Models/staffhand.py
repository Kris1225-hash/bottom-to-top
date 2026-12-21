"""Bottom to Top · group 70 · Steel Valley close-up delivery: staffhand, the courier's right hand. One level.

Metres. X to the right along the staff, +Y up, +Z forward towards the instrument. The origin is the middle of the
staff's grip (9.5 mm radius, 47 mm either side); the staff itself is not modelled.

Parts and pivots (the pose is the closed contact pose)
  body     (0, 0, 0)                   palm, wrist and the navy cuff
  fingers  (0, 0.008, -0.052)          the four fingers; the pivot is the middle of their base-joint line, which runs
                                       along X from x -0.0435 to +0.0435 at about this y and z
  thumb    (-0.044, -0.012, -0.070)    the thumb, at its base joint
  Opening: turn 'fingers' up and 'thumb' down about their local X axes.

Fingers above, thumb underneath, pinching from the near side. Index at x -0.034, middle -0.011, ring +0.011,
little +0.034; each arches up from its base joint to a middle joint near (y 0.040, z -0.022) and down on to the staff.
Contact points on the staff surface (9.5 mm from the axis):
  index   (-0.034, 0.0089, -0.0032)    middle (-0.011, 0.0089, -0.0032)
  ring    (+0.011, 0.0089, -0.0032)    little (+0.034, 0.0089, -0.0032)
  thumb   (-0.014, -0.0090, -0.0029)
Fingertip centres sit one pad radius further out along the same lines (8 mm for the fingers, 7.5 mm for the little
finger, 9.5 mm for the thumb). Nothing of the fingers or thumb is forward of z +0.0054 (the nails), and the fingers
lie within x +-0.0436.

Wrist: the cuff is a short navy tube centred (0.019, -0.014), radius 0.034, from z -0.128 (closed back) to
z -0.108; the skin of the wrist ends inside it at z -0.114.
Bounds: x -0.058..+0.053, y -0.048..+0.050, z -0.128..+0.0054.

Skin uses the 'skin' channel; nails are a paler paint. Nothing was run here; about 830 triangles by estimate (1,300).
"""
from math import cos, sin, sqrt, tau

NAVY, NAIL = 0x1F2C44, 0xEBCFC0
SKIN = ('skin', 'matte')
FINGERS, THUMB = (0.0, 0.008, -0.052), (-0.044, -0.012, -0.070)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key):
    """Face wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def limb(a, path, n, key):
    """Skin through (centre, rx, ry) stations: rx across (horizontal), ry in the plane of the bend. Squared a little
    by starting the ring half a step round, so each digit has a flat top, pad and sides. Both ends are closed."""
    pts = [p for p, _, _ in path]
    rings = []
    for i, (c, rx, ry) in enumerate(path):
        d = unit(sub(pts[min(i + 1, len(pts) - 1)], pts[max(i - 1, 0)]))
        u = unit(sub((1.0, 0.0, 0.0), (d[0]*d[0], d[1]*d[0], d[2]*d[0])))                         # X, squared off against the digit
        v = cross(d, u)
        rings.append([add(add(c, u, rx*cos(tau*(k + 0.5)/n)), v, ry*sin(tau*(k + 0.5)/n)) for k in range(n)])
    for i in range(len(path) - 1):
        m = cen([pts[i], pts[i + 1]])
        for k in range(n):
            k1 = (k + 1) % n
            out(a, [rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]], m, key)
    for ring, inside in ((rings[0], pts[1]), (rings[-1], pts[-2])):
        for k in range(1, n - 1):
            out(a, [ring[0], ring[k], ring[k + 1]], inside, key)


def finger(a, x, r, base):
    """One finger from its base joint (y, z) over the top and down on to the staff."""
    ty, tz = (0.0095 + r)*0.94, -(0.0095 + r)*0.34                                                # tip centre, one pad radius off the staff
    path = [((x, base[0], base[1]), r*1.2, r*1.15), ((x, 0.040, -0.022), r*1.12, r*1.05), ((x, 0.034, -0.004 - (0.0085 - r)), r*1.05, r),
            ((x, ty, tz), r, r), ((x, ty - 0.003, tz - 0.0004), r*0.62, r*0.62)]
    limb(a, path, 10, SKIN)
    w = r*0.72                                                                                    # a short neat nail on the far side
    out(a, [(x - w, 0.030, tz + r + 0.0030), (x + w, 0.030, tz + r + 0.0030), (x + w, 0.019, tz + r + 0.0012), (x - w, 0.019, tz + r + 0.0012)],
        (x, 0.025, -0.05), (NAIL, 'paint'))


def ring8(cx, cy, hw, hh, z, c=0.006):
    return [(cx + hw - c, cy + hh, z), (cx - hw + c, cy + hh, z), (cx - hw, cy + hh - c, z), (cx - hw, cy - hh + c, z),
            (cx - hw + c, cy - hh, z), (cx + hw - c, cy - hh, z), (cx + hw, cy - hh + c, z), (cx + hw, cy + hh - c, z)]


def palm(a):
    st = [ring8(0.0, 0.006, 0.046, 0.012, -0.048), ring8(0.006, -0.002, 0.046, 0.014, -0.080), ring8(0.016, -0.011, 0.033, 0.018, -0.105),
          ring8(0.019, -0.014, 0.028, 0.019, -0.114)]
    for i in range(3):
        m = cen(st[i] + st[i + 1])
        for k in range(8):
            k1 = (k + 1) % 8
            out(a, [st[i][k], st[i][k1], st[i + 1][k1], st[i + 1][k]], m, SKIN)
    for k in range(1, 7):
        out(a, [st[0][0], st[0][k], st[0][k + 1]], (0.0, 0.0, -0.08), SKIN)                       # the front, behind the finger bases
    a.box((-0.034, -0.008, -0.085), (0.030, 0.020, 0.040), 'skin', 'matte')                       # the pad at the base of the thumb
    for x in (-0.034, -0.011, 0.011, 0.034):                                                      # knuckles and the tendons behind them
        a.box((x, 0.0165, -0.054), (0.014, 0.008, 0.014), 'skin', 'matte')
        a.beam((x, 0.0175, -0.058), (0.016 + 0.35*x, 0.0075, -0.100), 0.005, 'skin', 'matte', depth=0.004)
    # the cuff: closed at the back, the wrist entering its front
    a.tube((0.019, -0.014, -0.128), (0.019, -0.014, -0.108), 0.034, NAVY, 'matte', sides=12, cap=True)
    a.tube((0.019, -0.014, -0.113), (0.019, -0.014, -0.1075), 0.0348, 0x2B3B5A, 'matte', sides=12, cap=False)   # its turned edge


def thumb(a):
    r = 0.0095
    tip = (-0.014, -(0.0095 + r)*0.95, -(0.0095 + r)*0.31)
    path = [(THUMB, 0.0125, 0.0115), ((-0.030, -0.022, -0.034), 0.0112, 0.0102), (tip, r, r), (add(tip, (0.0016, 0.0003, 0.0028)), r*0.62, r*0.62)]
    limb(a, path, 10, SKIN)
    d = unit(sub(tip, path[1][0]))                                                                # nail on the underside
    p = unit(cross((0.0, 1.0, 0.0), d))
    c = add(add(path[1][0], sub(tip, path[1][0]), 0.72), (0.0, -0.0103, 0.0))
    q = [add(add(c, d, sa*0.006), p, sb*0.0055) for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    out(a, q, add(c, (0.0, 0.05, 0.0)), (NAIL, 'paint'))


def create(a):
    a.asset('staffhand', 0)
    palm(a)
    a.part('fingers', FINGERS)
    for x, r, base in ((-0.034, 0.0080, (0.008, -0.052)), (-0.011, 0.0084, (0.009, -0.054)), (0.011, 0.0080, (0.008, -0.052)),
                       (0.034, 0.0075, (0.006, -0.048))):
        finger(a, x, r, base)
    a.part('thumb', THUMB)
    thumb(a)
