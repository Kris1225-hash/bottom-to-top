"""Bottom to Top · group 62 · Wayfinding, urban cantilever: kerbspan. LOD 0 and 1, one body.

Game axes: +X right, +Y up, +Z towards the approaching driver. The origin is on the road surface below the middle of
the panel. The panel is routeboard's, raised 3.25 m: x +-2.90, y 5.40 to 8.40, corner radius 0.19, every front face
in the plane z 0.120, tiled from the edge inwards as ivory border, a band of the live colour, a white keyline and
the live field ('paint' channel, 'sign' material), with rings at 0.07 / 0.11 / 0.14 inside the edge: the field
x +-2.73, y 5.57 to 8.23 is clear by 30 mm. The edge returns 40 mm in dark powder coat; the back is flat zinc 'metal'.

  pole     octagonal zinc, at x +2.42, z -0.32, solid from y -1.4 to 8.00: radius 0.155 at the base, 0.11 at the top
  foot     octagonal, 0.41 across its corners, y 0 to 0.05; a dark ochre band round the pole from y 0.50 to 0.60
  arms     two box arms 0.16 deep and 0.18 high behind the pole (z -0.64 to -0.48) at y 6.05 and 7.75, from the
           pole to x -2.72, each held to the pole by a bolted collar and braced to each other by a lattice of four
           bays; a strut from the pole at y 5.50 up to the lower arm
  panel    hung on two rolled rails across its back (y 5.62 and 8.18) and three upright sections, each upright
           bolted through standoff brackets to both arms
Below y 5.37 there is only the pole, its band and its foot. Extents x -2.90 to +2.90, z -0.68 to +0.12.

Triangles, counted by hand:  kerbspan 660 / 208 (ceiling 792 / 220)
"""
from math import cos, sin, pi

IVORY, WHITE, ZINC, ZINC_D, POWDER, OCHRE = 0xEFE4C4, 0xF4F4EE, 0x9AA5A8, 0x7F8A8E, 0x1C232B, 0x9A6B1E
FIELD, BORDER, KEY, Z, ZD, PW = ('paint', 'sign'), (IVORY, 'sign'), (WHITE, 'mark'), (ZINC, 'metal'), (ZINC_D, 'metal'), (POWDER, 'matte')
ZF, ZBK = 0.120, 0.080
PX, PZ, AZ0, AZ1, ARMS = 2.42, -0.32, -0.64, -0.48, (6.05, 7.75)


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


def tube(a, p, q, r, key, n, cap=False, top=None):
    """a.tube with a key: 2n triangles open, 4n - 4 capped."""
    a.tube(p, q, r, key[0], key[1], sides=n, top=top, cap=cap)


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


def kerbspan(a, lod):
    k = 3 if lod == 0 else 1
    rings = [rrect(-2.90 + d, 2.90 - d, 5.40 + d, 8.40 - d, 0.19 - d, k) for d in (0.0, 0.07, 0.11, 0.14)]
    panel(a, rings, (BORDER, FIELD, KEY))                                                         # [156 / 76]
    n = 8 if lod == 0 else 5
    tube(a, (PX, -1.4, PZ), (PX, 8.00, PZ), 0.155, Z, n, cap=True, top=0.11)                      # [28 / 16] the pole
    tube(a, (PX, 0.0, PZ), (PX, 0.05, PZ), 0.205, ZD, n, cap=True)                                # [28 / 16] its small foot
    tube(a, (PX, 0.50, PZ), (PX, 0.60, PZ), 0.160, (OCHRE, 'paint'), n, cap=lod == 0)             # [28 / 10] dark ochre band
    for y in ARMS:
        block(a, -2.72, PX + 0.14, y - 0.09, y + 0.09, AZ0, AZ1, Z)                               # [24] two heavy arms behind the pole
    uprights = (-2.20, -0.20, 1.80)
    for x in uprights:
        for y in ARMS:                                                                            # [48 / 24] standoff brackets, arm to upright
            block(a, x - 0.05, x + 0.05, y - 0.05, y + 0.05, AZ1, 0.02, ZD, skip='fb' if lod == 0 else 'fbtu')
        block(a, x - 0.06, x + 0.06, 5.50, 8.30, 0.02, ZBK, ZD, skip='f' if lod == 0 else 'ftu')  # [30 / 18] upright rolled sections
    if lod == 1:
        block(a, PX - 0.19, PX + 0.19, ARMS[0] - 0.14, ARMS[1] + 0.14, -0.68, -0.16, ZD)          # [12] the collars, as one sleeve
        tube(a, (-2.60, ARMS[0], -0.56), (-0.09, ARMS[1], -0.56), 0.035, Z, 3)                    # [12] two diagonals of the lattice
        tube(a, (-0.09, ARMS[1], -0.56), (PX, ARMS[0], -0.56), 0.035, Z, 3)
        return
    tube(a, (PX, 8.00, PZ), (PX, 8.04, PZ), 0.13, ZD, 8, cap=True)                                # [28] pole cap
    block(a, PX - 0.05, PX + 0.05, 0.85, 1.25, PZ + 0.130, PZ + 0.150, ZD, skip='b')              # [10] service door on the driver's side
    for y in ARMS:
        block(a, PX - 0.19, PX + 0.19, y - 0.14, y + 0.14, -0.68, -0.16, ZD)                      # [24] collars round pole and arm
        for sx in (-1, 1):
            for dy in (-0.09, 0.09):
                block(a, PX + sx*0.13 - 0.02, PX + sx*0.13 + 0.02, y + dy - 0.02, y + dy + 0.02, -0.16, -0.145, Z, skip='b')   # [80] collar bolts
    xs = (-2.60, -1.345, -0.09, 1.165, PX)
    for i, x in enumerate(xs[:4]):                                                                # [64] lattice between the arms: four bays
        tube(a, (x, ARMS[0], -0.56), (x, ARMS[1], -0.56), 0.035, Z, 4)
        y0, y1 = (ARMS[0], ARMS[1]) if i % 2 == 0 else (ARMS[1], ARMS[0])
        tube(a, (x, y0, -0.56), (xs[i + 1], y1, -0.56), 0.03, Z, 4)
    tube(a, (PX, 5.50, -0.46), (0.90, ARMS[0] - 0.05, -0.56), 0.05, Z, 6)                         # [12] strut from the pole's back up to the lower arm
    for y in (5.62, 8.18):                                                                        # [20] two rolled rails across the back of the panel,
        block(a, -2.70, 2.70, y - 0.05, y + 0.05, 0.035, ZBK, ZD, skip='f')                       # shallower than the uprights they cross
        for x in (-2.45, -1.20, 1.20, 2.45):
            block(a, x - 0.025, x + 0.025, y - 0.025, y + 0.025, 0.020, 0.035, Z, skip='f')       # [80] the bolts that let the panel come off


def create(a):
    for lod in (0, 1):
        a.asset('kerbspan', lod)
        kerbspan(a, lod)
