"""Bottom to Top · group 19 · meadow garnish: bentgrass, sedge, buttercup (LOD 0 only).

Game axes: +X right, +Y up, +Z front. Root at (0, 0, 0), bases sunk to y=-0.12.
Material 'grass' throughout: 'wall' grass, 'door' shade, 'trim' lit tips, 'accent'
flowers only. Every face is two-sided in the engine, so blades are single skins.
Each blade starts in the basal clump at the centre, folds partway up and sweeps
off in its own plane; no two share a height, width or direction.
"""
from math import cos, sin, radians

SUNK = -0.12
WALL, DOOR, TRIM, ACCENT = 'wall', 'door', 'trim', 'accent'


class Tuft:
    """Collects triangles by colour channel and sends one mesh per channel."""
    def __init__(self):
        self.groups = {}

    def tri(self, p, q, r, col):
        self.groups.setdefault(col, []).append((p, q, r))

    def send(self, a):
        for col, tris in self.groups.items():
            verts = [v for t in tris for v in t]
            a.mesh(verts, [(3*i, 3*i + 1, 3*i + 2) for i in range(len(tris))], col, 'grass')


def base(deg, w, r=0.02, twist=0.0):
    """The two foot points of a blade, in the clump at the centre: r out along its bearing, w wide."""
    t = radians(deg)
    cx, cz = r*cos(t), r*sin(t)
    px, pz = -sin(t + twist), cos(t + twist)
    return (cx - px*w/2, SUNK, cz - pz*w/2), (cx + px*w/2, SUNK, cz + pz*w/2)


def polar(deg, r, y, side=0.0):
    """Point r out along a bearing at height y, pushed sideways by side."""
    t = radians(deg)
    return (r*cos(t) - side*sin(t), y, r*sin(t) + side*cos(t))


def kite(T, deg, w, fold, tip, low, high, twist=0.0):
    """Two-triangle blade: a broad lower facet up to the fold point, then a narrow facet swept on to the tip.
    The crease between them runs from one foot point to the fold, so the two facets lie in different planes."""
    b0, b1 = base(deg, w, twist=twist)
    T.tri(b0, b1, fold, low)
    T.tri(b0, fold, tip, high)


# ----------------------------------------------------------------------------
# bentgrass · five fine swept blades · 0.47 tall, radius 0.27 · 10 triangles
# ----------------------------------------------------------------------------
def bentgrass(a, lod):
    T = Tuft()
    #       bearing, width, fold (radius, height, side), tip (bearing, radius, height), lower colour
    for deg, w, (fr, fy, fs), (tdeg, tr, ty), low in (
            (20, 0.050, (0.06, 0.25, 0.020), (48, 0.17, 0.44), WALL),
            (95, 0.045, (0.09, 0.19, -0.018), (72, 0.23, 0.36), DOOR),
            (160, 0.040, (0.04, 0.27, 0.015), (178, 0.12, 0.47), WALL),
            (232, 0.050, (0.11, 0.15, 0.022), (262, 0.27, 0.29), DOOR),
            (300, 0.045, (0.07, 0.22, -0.020), (275, 0.19, 0.40), WALL)):
        kite(T, deg, w, polar(deg, fr, fy, fs), polar(tdeg, tr, ty), low, TRIM)
    T.send(a)


# ----------------------------------------------------------------------------
# sedge · three broad arching blades and a short basal leaf · 0.46 tall, radius 0.33 · 10 triangles
# ----------------------------------------------------------------------------
def sedge(a, lod):
    T = Tuft()
    #       bearing, width, fold line (radius, height, half width, twist), tip (bearing, radius, height), lower colour
    for deg, w, (mr, my, mw, tw), (tdeg, tr, ty), low in (
            (40, 0.09, (0.11, 0.30, 0.030, 0.5), (55, 0.26, 0.41), WALL),
            (150, 0.10, (0.15, 0.26, 0.035, -0.6), (132, 0.33, 0.28), DOOR),
            (265, 0.08, (0.07, 0.33, 0.028, 0.4), (288, 0.15, 0.46), WALL)):
        b0, b1 = base(deg, w)
        t = radians(deg) + tw                                                                 # the fold line is turned out of the base's plane
        c = polar(deg, mr, my)
        m0 = (c[0] + mw*sin(t), my - 0.012, c[2] - mw*cos(t))
        m1 = (c[0] - mw*sin(t), my + 0.012, c[2] + mw*cos(t))
        T.tri(b0, b1, m1, low)
        T.tri(b0, m1, m0, low)
        T.tri(m0, m1, polar(tdeg, tr, ty), TRIM)
    b0, b1 = base(335, 0.07)
    T.tri(b0, b1, polar(350, 0.17, 0.16), DOOR)                                                # short basal leaf
    T.send(a)


# ----------------------------------------------------------------------------
# buttercup · leafy clump, crossed-ribbon stem, open six-petal head and a side bud · 0.43 tall, radius 0.24 · 28 triangles
# Head and bud each grow from a single point that is the stem's (or stalk's) own top vertex.
# ----------------------------------------------------------------------------
def cup(T, apex, axis, length, rad, n, col, turn=0.0):
    """n petals flaring from apex along axis to a rim: a little faceted flower joined at the apex."""
    ax, ay, az = axis
    l = (ax*ax + ay*ay + az*az) ** 0.5
    ax, ay, az = ax/l, ay/l, az/l
    ux, uy, uz = ay, -ax, 0.0                                                                 # any direction square to a mostly upright axis
    l = (ux*ux + uy*uy) ** 0.5
    ux, uy = ux/l, uy/l
    vx, vy, vz = ay*uz - az*uy, az*ux - ax*uz, ax*uy - ay*ux
    c = (apex[0] + ax*length, apex[1] + ay*length, apex[2] + az*length)
    rim = []
    for k in range(n):
        t = radians(360.0*k/n + turn)
        rim.append((c[0] + rad*(ux*cos(t) + vx*sin(t)), c[1] + rad*(uy*cos(t) + vy*sin(t)), c[2] + rad*(uz*cos(t) + vz*sin(t))))
    for k in range(n):
        T.tri(apex, rim[k], rim[(k + 1) % n], col)


def buttercup(a, lod):
    T = Tuft()
    # four broad low leaves, each folded and turned its own way
    for deg, w, (fr, fy, fs), (tdeg, tr, ty), low, high in (
            (35, 0.10, (0.10, 0.07, 0.035), (20, 0.22, 0.15), WALL, TRIM),
            (125, 0.09, (0.08, 0.10, -0.030), (150, 0.18, 0.19), DOOR, WALL),
            (215, 0.11, (0.11, 0.06, 0.040), (198, 0.24, 0.11), WALL, TRIM),
            (305, 0.09, (0.07, 0.09, -0.028), (328, 0.17, 0.17), DOOR, WALL)):
        kite(T, deg, w, polar(deg, fr, fy, fs), polar(tdeg, tr, ty), low, high)
    # stem: two crossed ribbons from y=-0.12, bent at the knee, both closing on the one vertex the head grows from,
    # so it shows its width from every side
    K, top, bud = (0.03, 0.19, 0.012), (0.045, 0.385, 0.02), (-0.06, 0.30, 0.055)
    for (dx, dz), col in (((1.0, 0.0), WALL), ((0.0, 1.0), DOOR)):
        b0, b1 = (-0.016*dx, SUNK, -0.016*dz), (0.016*dx, SUNK, 0.016*dz)
        k0, k1 = (K[0] - 0.013*dx, K[1], K[2] - 0.013*dz), (K[0] + 0.013*dx, K[1], K[2] + 0.013*dz)
        T.tri(b0, b1, k1, col)
        T.tri(b0, k1, k0, col)
        T.tri(k0, k1, top, col)
        T.tri(k0, k1, bud, col)                                                               # bud stalk: crossed too, off the same knee edge
    # open six-petal head with a small lit heart, and a three-petal bud; each grows from its stem's own top vertex
    cup(T, top, (0.25, 1.0, 0.12), 0.032, 0.070, 6, ACCENT)
    cup(T, top, (0.25, 1.0, 0.12), 0.030, 0.020, 3, TRIM, turn=30.0)
    cup(T, bud, (-0.35, 1.0, 0.3), 0.04, 0.030, 3, ACCENT, turn=20.0)
    T.send(a)


MODELS = [('bentgrass', bentgrass), ('sedge', sedge), ('buttercup', buttercup)]


def create(a):
    for name, fn in MODELS:
        a.asset(name, 0)
        fn(a, 0)
