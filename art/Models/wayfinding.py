"""Bottom to Top · group 61 · Wayfinding: routeboard, skygantry, countyplate. LOD 0 and 1, one body each.

Game axes: +X right, +Y up, +Z towards the approaching driver. Origin at the centre of the span on the road surface;
posts and columns are sunk to y -1.4. Every sign's front is one plane at z 0.120 and nothing passes it.

The front of each panel is tiled in that plane, from the edge inwards: ivory border, a band of the live colour, a
white keyline, then the live field ('paint' channel, 'sign' material), which is one unbroken face. The edge is
returned 40 mm back to z 0.080 in dark powder coat, and the back is a flat zinc 'metal' face with clamped channels.
The near and middle levels use the same outline, the same rings and the same mounting points.

  routeboard   panel x +-2.90, y 2.15 to 5.15, corners 0.19; rings at 0.07 / 0.11 / 0.14 inside the edge, so the
               field (x +-2.73, y 2.32 to 4.98) is clear by 30 mm. Posts x +-1.89, z -0.16, radius 0.072.
               Extents x +-2.90, z -0.265 to +0.12.
  skygantry    columns x +-10.36, z -0.28, 0.40 x 0.60, to y 7.66. Box truss on four chords, y 5.55 and 7.35,
               z -0.10 and -0.90; its lowest metal is at y 5.48 and the panel's foot at 5.40, over a clear 5.35.
               Panel x +-5.90, y 5.40 to 8.67; field x +-5.69, y 5.60 to 8.47 clear by 60 mm. A maintenance walk
               behind the panel at y 5.66 with a raked handrail (z to -1.07), and a ladder up the back of the +X
               column. Extents x +-10.58, z -1.07 to +0.12.
  countyplate  folded steel plate x +-2.22, foot y 1.25, corners of the top at y 3.36 rising in a shallow arch to
               3.63 at the centre; rings at 0.06 / 0.10 / 0.13; field (x +-2.01, y 1.43 to 3.17) clear. Posts
               x +-1.44, z -0.16, radius 0.071, each with an ochre sleeve from y 0.50 to 0.95.

Triangles, counted by hand:
  routeboard 434 / 138 (ceiling 540 / 146) · skygantry 1146 / 372 (1560 / 400) · countyplate 406 / 126 (430 / 130)
"""
from math import cos, sin, tau, pi

IVORY, WHITE, ZINC, ZINC_D, POWDER, OCHRE = 0xEFE4C4, 0xF4F4EE, 0x9AA5A8, 0x7F8A8E, 0x1C232B, 0xC8922E
FIELD, BORDER, KEY, Z, ZD, PW = ('paint', 'sign'), (IVORY, 'sign'), (WHITE, 'mark'), (ZINC, 'metal'), (ZINC_D, 'metal'), (POWDER, 'matte')
ZF, ZBK = 0.120, 0.080


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def out(a, pts, c, key):
    """Triangle or quad wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts)/len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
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


def tube(a, p, q, r, key, n, cap=False):
    """a.tube with a key: 2n triangles open, 4n - 4 capped."""
    a.tube(p, q, r, key[0], key[1], sides=n, cap=cap)


def rrect(x0, x1, y0, y1, R, k):
    """A rounded rectangle, anticlockwise from the bottom right corner: 4 (k + 1) points."""
    pts = []
    for cx, cy, a0 in ((x1 - R, y0 + R, -pi/2), (x1 - R, y1 - R, 0.0), (x0 + R, y1 - R, pi/2), (x0 + R, y0 + R, pi)):
        pts += [(cx + R*cos(a0 + pi/2*j/k), cy + R*sin(a0 + pi/2*j/k)) for j in range(k + 1)]
    return pts


def panel(a, rings, keys):
    """A sign panel from concentric outlines of equal length, the outermost first. keys colour the bands between
    them; the innermost outline is filled with the live field. Then the edge return and the flat metal back.
    Triangles: 2n a band, n - 2 for the field, 2n for the return, n - 2 for the back."""
    n = len(rings[0])
    mid = (sum(p[0] for p in rings[0])/n, sum(p[1] for p in rings[0])/n)
    behind, ahead = (mid[0], mid[1], -5.0), (mid[0], mid[1], 5.0)
    for A, B, key in zip(rings, rings[1:], keys):
        for i in range(n):
            j = (i + 1) % n
            out(a, [(A[i][0], A[i][1], ZF), (A[j][0], A[j][1], ZF), (B[j][0], B[j][1], ZF), (B[i][0], B[i][1], ZF)], behind, key)
    F = rings[-1]
    for i in range(1, n - 1):
        out(a, [(F[0][0], F[0][1], ZF), (F[i][0], F[i][1], ZF), (F[i + 1][0], F[i + 1][1], ZF)], behind, FIELD)
    E = rings[0]
    for i in range(n):
        j = (i + 1) % n
        out(a, [(E[i][0], E[i][1], ZBK), (E[j][0], E[j][1], ZBK), (E[j][0], E[j][1], ZF), (E[i][0], E[i][1], ZF)], (mid[0], mid[1], 0.1), PW)
    for i in range(1, n - 1):
        out(a, [(E[0][0], E[0][1], ZBK), (E[i][0], E[i][1], ZBK), (E[i + 1][0], E[i + 1][1], ZBK)], ahead, Z)


def mount(a, lod, x, y, n_post_top, radius, zc=-0.16):
    """A clamp from a channel on the back of a panel round a post: close to, with a bolt head behind it."""
    if lod == 0:
        block(a, x - 0.10, x + 0.10, y - 0.03, y + 0.03, zc - 0.09, 0.02, ZD, skip='f')           # [10]
        block(a, x - 0.02, x + 0.02, y - 0.02, y + 0.02, zc - 0.105, zc - 0.09, Z, skip='f')      # [10]


# ----------------------------------------------------------------------------
# routeboard
# ----------------------------------------------------------------------------
def routeboard(a, lod):
    k = 3 if lod == 0 else 1
    rings = [rrect(-2.90 + d, 2.90 - d, 2.15 + d, 5.15 - d, 0.19 - d, k) for d in (0.0, 0.07, 0.11, 0.14)]
    panel(a, rings, (BORDER, FIELD, KEY))                                                         # [156 / 76]
    rails = (2.55, 3.65, 4.75)
    for sx in (-1, 1):
        tube(a, (sx*1.89, -1.4, -0.16), (sx*1.89, 5.05, -0.16), 0.072, Z, 10 if lod == 0 else 5, cap=True)   # [72 / 32] posts
        if lod == 0:
            tube(a, (sx*1.89, 0.0, -0.16), (sx*1.89, 0.03, -0.16), 0.16, ZD, 8, cap=True)         # [56] base flanges
            for y in rails:
                mount(a, lod, sx*1.89, y, 0, 0.072)                                               # [120] clamps and their bolts
        else:
            block(a, sx*1.89 - 0.10, sx*1.89 + 0.10, 2.50, 4.80, -0.25, 0.02, ZD, skip='ftu')     # [12] the clamps, as one strap a post
    for y in rails:                                                                               # [30 / 18] channels across the back
        block(a, -2.60, 2.60, y - 0.04, y + 0.04, 0.02, ZBK, ZD, skip='f' if lod == 0 else 'flr')


# ----------------------------------------------------------------------------
# skygantry
# ----------------------------------------------------------------------------
def skygantry(a, lod):
    k = 3 if lod == 0 else 1
    rings = [rrect(-5.90 + d, 5.90 - d, 5.40 + d, 8.67 - d, 0.19 - d, k) for d in (0.0, 0.07, 0.11, 0.14)]
    panel(a, rings, (BORDER, FIELD, KEY))                                                         # [156 / 76]
    XC, ZC, YB, YT, ZFR, ZRE = 10.36, -0.28, 5.55, 7.35, -0.10, -0.90
    for sx in (-1, 1):
        block(a, sx*XC - 0.20, sx*XC + 0.20, -1.4, 7.60, ZC - 0.30, ZC + 0.30, Z, skip='u')       # [20] columns
    n = 6 if lod == 0 else 3
    for y in (YB, YT):
        for z in (ZFR, ZRE):
            tube(a, (-XC, y, z), (XC, y, z), 0.07, Z, n)                                          # [48 / 24] four chords
    bays = 12 if lod == 0 else 6
    xs = [-XC + 2*XC*i/bays for i in range(bays + 1)]
    m = 4 if lod == 0 else 3
    for z in (ZFR, ZRE):                                                                          # [400 / 156] lattice on the front and rear faces
        for i, x in enumerate(xs):
            tube(a, (x, YB, z), (x, YT, z), 0.035, Z, m)
            if i < bays:
                y0, y1 = (YB, YT) if i % 2 == 0 else (YT, YB)
                tube(a, (x, y0, z), (xs[i + 1], y1, z), 0.03, Z, m)
    for x in xs:                                                                                  # [156 / 42] cross members: top, and close to, bottom
        tube(a, (x, YT, ZFR), (x, YT, ZRE), 0.03, ZD, 3)
        if lod == 0:
            tube(a, (x, YB, ZFR), (x, YB, ZRE), 0.03, ZD, 3)
    for x in (-4.7, -1.9, 1.9, 4.7):                                                              # [40 / 24] channels up the back of the panel
        block(a, x - 0.05, x + 0.05, 5.45, 8.60, 0.02, ZBK, ZD, skip='f' if lod == 0 else 'ftu')
    block(a, -5.90, 5.90, 5.62, 5.66, -0.86, -0.14, ZD)                                           # [12] maintenance walk
    if lod == 1:
        tube(a, (-5.90, 6.72, -1.04), (5.90, 6.72, -1.04), 0.03, Z, 3)                            # [6] handrail
        a.beam((XC, 0.30, -0.59), (XC, 5.62, -0.59), 0.28, ZINC, 'metal', depth=0.03)             # [12] ladder, as one strip on the column's back
        return
    for sx in (-1, 1):
        block(a, sx*XC - 0.22, sx*XC + 0.22, 0.0, 0.04, ZC - 0.335, ZC + 0.335, ZD, skip='u')     # [20] base plates
        block(a, sx*XC - 0.22, sx*XC + 0.22, 7.60, 7.66, ZC - 0.32, ZC + 0.32, ZD)                # [24] caps
    for x in (-4.7, -1.9, 1.9, 4.7):
        for y in (YB, YT):
            block(a, x - 0.06, x + 0.06, y - 0.05, y + 0.05, ZFR - 0.02, 0.02, ZD, skip='f')      # [80] brackets from the chords to the channels
        tube(a, (x, 8.45, 0.02), (x, YT, ZRE), 0.03, Z, 3)                                        # [24] braces back from the head of the panel
    # handrail behind the walk: top rail, mid rail, raked stanchions                              [58]
    tube(a, (-5.90, 6.72, -1.04), (5.90, 6.72, -1.04), 0.03, Z, 4)
    tube(a, (-5.90, 6.20, -0.985), (5.90, 6.20, -0.985), 0.022, Z, 4)
    for i in range(7):
        x = -5.85 + 1.95*i
        tube(a, (x, YB, -0.92), (x, 6.72, -1.04), 0.025, Z, 3)
    # ladder up the back of the +X column: stringers, rungs, standoffs                            [114]
    for dx in (-0.12, 0.12):
        a.beam((XC + dx, 0.30, -0.66), (XC + dx, 5.62, -0.66), 0.03, ZINC, 'metal', depth=0.03)
    for i in range(10):
        y = 0.60 + 0.52*i
        tube(a, (XC - 0.12, y, -0.66), (XC + 0.12, y, -0.66), 0.014, Z, 3)
    for y in (0.8, 3.0, 5.2):
        block(a, XC - 0.14, XC + 0.14, y - 0.02, y + 0.02, -0.66, -0.58, ZD, skip='fb')


# ----------------------------------------------------------------------------
# countyplate
# ----------------------------------------------------------------------------
def county(d, lod):
    """The plate's outline drawn in by d: rounded foot corners, upright sides, a shallow arched top."""
    k, m, R = (2, 8, 0.12) if lod == 0 else (1, 4, 0.12)
    top = lambda x: 3.36 + 0.27*(1.0 - (x/2.22)**2)
    base = [(-2.22 + R + R*cos(pi + pi/2*j/k), 1.25 + R + R*sin(pi + pi/2*j/k)) for j in range(k + 1)]
    base += [(2.22 - R + R*cos(-pi/2 + pi/2*j/k), 1.25 + R + R*sin(-pi/2 + pi/2*j/k)) for j in range(k + 1)]
    base += [(2.22*cos(pi*j/m), top(2.22*cos(pi*j/m))) for j in range(m + 1)]
    pts = []
    for x, y in base:
        H = top(x) - 1.25
        pts.append((x*(2.22 - d)/2.22, 1.25 + d + (y - 1.25)*(H - 2*d)/H))
    return pts


def countyplate(a, lod):
    if lod == 0:
        panel(a, [county(d, lod) for d in (0.0, 0.06, 0.10, 0.13)], (BORDER, FIELD, KEY))         # [146]
    else:
        panel(a, [county(d, lod) for d in (0.0, 0.10, 0.13)], (BORDER, KEY))                      # [68]
    for sx in (-1, 1):
        x = sx*1.44
        tube(a, (x, -1.4, -0.16), (x, 3.30, -0.16), 0.071, Z, 10 if lod == 0 else 5, cap=True)    # [72 / 32] posts
        tube(a, (x, 0.50, -0.16), (x, 0.95, -0.16), 0.080, (OCHRE, 'paint'), 10 if lod == 0 else 5, cap=lod == 0)   # [72 / 20] ochre sleeves
        if lod == 0:
            tube(a, (x, 0.0, -0.16), (x, 0.03, -0.16), 0.16, ZD, 8, cap=True)                     # [56] base flanges
            for y in (1.75, 2.85):
                block(a, x - 0.10, x + 0.10, y - 0.03, y + 0.03, -0.25, 0.02, ZD, skip='f')       # [40] clamps
    for y in ((1.75, 2.85) if lod == 0 else (2.30,)):                                             # [20 / 6] channels across the back
        block(a, -1.95, 1.95, y - 0.04, y + 0.04, 0.02, ZBK, ZD, skip='f' if lod == 0 else 'flr')


def create(a):
    for name, fn in (('routeboard', routeboard), ('skygantry', skygantry), ('countyplate', countyplate)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
