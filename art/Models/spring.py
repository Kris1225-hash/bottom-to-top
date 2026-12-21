"""Bottom to Top · group 60 · Milton Keynes, spring along the redways: maytree, hebe. LOD 0 and 1, one body each.
Metres, +Y up, ground-centred on the origin.

maytree · a young crab apple in blossom, y -0.18 to at most 4.74.
  One charcoal trunk 0.17 across from y 0.22 to the fork at 1.48, flaring to 0.24 across at its buried foot, with
  three short copper-tipped shoots. Three upright stems from the fork and five lighter branches off them; the
  thinnest branch is 20 mm across where it leaves its parent. Below y 2.1 nothing is further than 0.25 from the
  axis; the lowest leaf is at about y 2.6. Every mass is held inside a crown radius of 2.22.
  The crown is fourteen rounded masses of leaf, each a full ball (rounded underneath as well as on top): eight of
  about a metre across on the branch ends, overlapping their neighbours, and six smaller ones lower down along the
  branches, with gaps left between the main limbs. Thirty clusters of blossom sit on the sides and undersides of
  those masses, where they show from the path below, pink or white underneath as well as on top.
  Leaves use the woodland channels: 'door' underneath, 'wall' the mass, 'trim' the lit top and most leaf tips.
  Blossom is fixed apple white 0xF8ECE4 and shell pink 0xF2C4C0, with every third cluster live 'paint'; buds are a
  deeper pink 0xE58FA0; a few tips are last year's copper 0xB5673A. All foliage and blossom is 'leaf'.

hebe · three overlapping low shrubs in a bed of dark loam: x +-1.63, z +-0.535, y -0.14 to 0.78.
  The loam's edge rises from y -0.14 to 0.006, then a 40 mm bevel to its top at y 0.046. Each shrub is three
  rounded domes of different sizes and heights run into one another, so no shrub has a single peak. Fifteen
  leaf tips stand 0.16 clear of each shrub, all round it and over the top, front and back included; they cycle
  'accent' (live), lime 0xA9C45A and bronze 0x8A5A32. Six pale flower spikes stand above, the tallest to y 0.78.
  The two ends fray into a small tuft and single tips. Tips are held inside x +-1.60 and z +-0.52.

Every leaf mass is a closed solid with one vertex carried onto the axis of a branch or into a neighbouring mass;
every bud, leaf tip and flower stem starts inside the mass it grows from.

Triangles, counted by hand:  maytree 1000 / 256 (ceiling 1080 / 258) · hebe 552 / 95 (556 / 96)
"""
from math import cos, sin, tau, pi, sqrt

BARK = (0x2E2B2A, 'matte')
DOOR, WALL, TRIM = ('door', 'leaf'), ('wall', 'leaf'), ('trim', 'leaf')
WHITE, SHELL, BUD, COPPER, LIVE = (0xF8ECE4, 'leaf'), (0xF2C4C0, 'leaf'), (0xE58FA0, 'leaf'), (0xB5673A, 'leaf'), ('paint', 'leaf')
LOAM, LOAM2, LIME, BRONZE, ACC, SPIKE = (0x2A1F1A, 'matte'), (0x352820, 'matte'), (0xA9C45A, 'leaf'), (0x8A5A32, 'leaf'), ('accent', 'leaf'), (0xE9DDF0, 'leaf')
HEBE1, HEBE2 = (0x3F6B4E, 'leaf'), (0x2F5240, 'leaf')


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key):
    """Triangle or quad wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def limb(a, pts, n, key=BARK):
    """Tube through pts = (x, y, z, radius), n sides, 2n triangles a segment; a radius of 0 ends it in a point (n)."""
    axis = unit(sub(pts[-1][:3], pts[0][:3]))
    ref = (0.0, 0.0, 1.0) if abs(axis[2]) < 0.7 else (1.0, 0.0, 0.0)
    rings = []
    for i, p in enumerate(pts):
        d = unit(sub(pts[i + 1][:3], p[:3])) if i + 1 < len(pts) else unit(sub(p[:3], pts[i - 1][:3]))
        u = unit(cross(ref, d))
        v = cross(d, u)
        rings.append([add(add(p[:3], u, p[3]*cos(tau*k/n)), v, p[3]*sin(tau*k/n)) for k in range(n)] if p[3] > 0 else None)
    for i in range(len(pts) - 1):
        A, B, mid = rings[i], rings[i + 1], cen([pts[i][:3], pts[i + 1][:3]])
        for k in range(n):
            j = (k + 1) % n
            if B is None:
                out(a, [A[k], A[j], pts[i + 1][:3]], mid, key)
            else:
                out(a, [A[k], A[j], B[j]], mid, key)
                out(a, [A[k], B[j], B[k]], mid, key)


def along(pts, f):
    """The point a fraction f of the way along a branch, by segments."""
    s = min(f*(len(pts) - 1), len(pts) - 1 - 1e-6)
    i = int(s)
    t = s - i
    return tuple(pts[i][k] + (pts[i + 1][k] - pts[i][k])*t for k in range(3))


def anchor(branches, c):
    """The nearest point to c on the axis of any branch, kept back from its pointed tip and above y 2.2, so that no
    leaf is ever drawn down towards the clear trunk."""
    best, far = None, 1e9
    for b in branches:
        for f in (0.15, 0.3, 0.45, 0.6, 0.75, 0.9):
            p = along(b, f)
            d = dot(sub(p, c), sub(p, c))
            if d < far and p[1] >= 2.2:
                best, far = p, d
    return best


def blob(a, c, r, n, pad, keys, seed=0.0, tie=None):
    """A flatter mass of leaf or blossom (pad 4n, tuft 2n triangles); keys = (under, side, top). Its rim varies +-12
    percent. It rises 0.8 r-up above c and hangs 0.55 r-up below. tie carries the nearest rim vertex to its support."""
    rim, sh = [], []
    for k in range(n):
        t = seed + tau*k/n
        f = 1.0 + 0.12*sin(2.3*k + 5.0*seed)
        rim.append((c[0] + r[0]*f*cos(t), c[1], c[2] + r[2]*f*sin(t)))
        sh.append((c[0] + 0.62*r[0]*f*cos(t), c[1] + 0.45*r[1], c[2] + 0.62*r[2]*f*sin(t)))
    if tie:
        rim[min(range(n), key=lambda k: dot(sub(rim[k], tie), sub(rim[k], tie)))] = tie
    hi, lo = (c[0], c[1] + 0.8*r[1], c[2]), (c[0], c[1] - 0.55*r[1], c[2])
    for k in range(n):
        j = (k + 1) % n
        out(a, [lo, rim[k], rim[j]], c, keys[0])
        if pad:
            out(a, [rim[k], rim[j], sh[j]], c, keys[1])
            out(a, [rim[k], sh[j], sh[k]], c, keys[1])
            out(a, [sh[k], sh[j], hi], c, keys[2])
        else:
            out(a, [rim[k], rim[j], hi], c, keys[2] if k % 2 else keys[1])


def ball(a, c, r, n, keys, seed=0.0, tie=None, crown=1.0):
    """A full rounded mass: a ring low down, the widest ring at c, a ring high up, closed to a point above and below.
    6n triangles. keys = (underneath, lower half, upper half, top). Each ring varies +-10 percent, differently.
    It reaches r-up above and below c; crown lowers the top point for a flatter dome. tie carries the nearest vertex
    of the lower ring to its support."""
    R = []
    for lvl, (hh, f0) in enumerate(((-0.5, 0.80), (0.0, 1.0), (0.5, 0.78))):
        R.append([(c[0] + r[0]*f0*(1.0 + 0.10*sin(2.3*k + 5.0*seed + 1.7*lvl))*cos(seed + tau*k/n), c[1] + hh*r[1],
                   c[2] + r[2]*f0*(1.0 + 0.10*sin(2.3*k + 5.0*seed + 1.7*lvl))*sin(seed + tau*k/n)) for k in range(n)])
    if tie:
        R[0][min(range(n), key=lambda k: dot(sub(R[0][k], tie), sub(R[0][k], tie)))] = tie
    lo, hi = (c[0], c[1] - r[1], c[2]), (c[0], c[1] + crown*r[1], c[2])
    for k in range(n):
        j = (k + 1) % n
        out(a, [lo, R[0][k], R[0][j]], c, keys[0])
        out(a, [R[0][k], R[0][j], R[1][j]], c, keys[1])
        out(a, [R[0][k], R[1][j], R[1][k]], c, keys[1])
        out(a, [R[1][k], R[1][j], R[2][j]], c, keys[2])
        out(a, [R[1][k], R[2][j], R[2][k]], c, keys[2])
        out(a, [R[2][k], R[2][j], hi], c, keys[3])


def spike(a, b, tip, w, key):
    """A bud, a leaf tip or a stem: three faces from a small foot at b to a point. 3 triangles."""
    d = unit(sub(tip, b))
    u = cross(d, (0.0, 1.0, 0.0))
    u = unit(u) if dot(u, u) > 1e-6 else (1.0, 0.0, 0.0)
    v = cross(d, u)
    base = [add(add(b, u, w*cos(tau*k/3)), v, w*sin(tau*k/3)) for k in range(3)]
    for k in range(3):
        out(a, [base[k], base[(k + 1) % 3], tip], b, key)


def held(c, r, lim, top):
    """c drawn in towards the axis, and down, until a mass of radius r there stays inside the crown."""
    h = sqrt(c[0]**2 + c[2]**2)
    f = min(1.0, (lim - 1.12*r)/h) if h > 1e-6 else 1.0
    return (c[0]*f, min(c[1], top), c[2]*f)


# ----------------------------------------------------------------------------
# maytree
# ----------------------------------------------------------------------------
TRUNK = [(0.0, -0.18, 0.0, 0.12), (0.0, 0.22, 0.0, 0.085), (0.0, 1.48, 0.0, 0.08)]
STEMS = ([(0.0, 1.48, 0.0, 0.055), (-0.20, 2.10, 0.05, 0.045), (-0.75, 3.00, 0.15, 0.030), (-1.05, 3.90, 0.10, 0.0)],
         [(0.0, 1.48, 0.0, 0.055), (0.18, 2.10, -0.08, 0.045), (0.55, 2.90, -0.35, 0.030), (0.70, 3.80, -0.55, 0.0)],
         [(0.0, 1.48, 0.0, 0.050), (0.02, 2.30, 0.10, 0.040), (0.15, 3.30, 0.25, 0.028), (0.10, 4.20, 0.20, 0.0)])
SIDES = ([(-0.45, 2.50, 0.10, 0.028), (-1.25, 3.00, 0.55, 0.020), (-1.55, 3.45, 0.80, 0.0)],
         [(-0.75, 3.00, 0.15, 0.025), (-0.85, 3.40, -0.35, 0.018), (-0.80, 3.75, -0.75, 0.0)],
         [(0.40, 2.58, -0.24, 0.028), (1.20, 3.00, 0.10, 0.020), (1.60, 3.40, 0.25, 0.0)],
         [(0.55, 2.90, -0.35, 0.025), (0.85, 3.30, -1.00, 0.018), (0.90, 3.65, -1.40, 0.0)],
         [(0.10, 2.95, 0.21, 0.025), (0.28, 3.40, 0.95, 0.018), (0.30, 3.75, 1.35, 0.0)])
CROWN, HIGH = 2.22, 4.74


def bloom(i):
    """Blossom keys for cluster i: pink or white underneath too, and every third one takes the live paint."""
    top = (WHITE, SHELL, LIVE)[i % 3]
    return (SHELL if i % 2 else WHITE, top, WHITE if i % 3 == 1 else top)


def maytree(a, lod):
    limb(a, TRUNK, 7 if lod == 0 else 4)                                                          # [28 / 16]
    branches = list(STEMS) + list(SIDES)
    if lod == 0:
        for s in STEMS:
            limb(a, s, 5)                                                                         # [75]
        for s in SIDES:
            limb(a, s, 4)                                                                         # [60]
        for y, t in ((0.92, 0.6), (1.15, 2.9), (1.36, 4.6)):                                      # [9] short shoots on the trunk, copper at the tip
            spike(a, (0.05*cos(t), y, 0.05*sin(t)), (0.21*cos(t), y + 0.13, 0.21*sin(t)), 0.014, COPPER)
    else:
        for s in STEMS:
            limb(a, [s[0], s[2], s[3]], 3)                                                        # [27]
        for s in SIDES:
            limb(a, [s[0], s[1], s[2]], 3)                                                        # [45]
    masses = []                                                                                   # (centre, radius, up-radius)
    for i, b in enumerate(branches):                                                              # a rounded mass about a metre across on every branch end
        t = b[-1]
        r = 0.50 + 0.04*(i % 3)
        masses.append((held((t[0]*0.92, t[1] - 0.05, t[2]*0.92), r, CROWN, HIGH - 0.8*r - 0.03), r, 0.8*r))
    if lod == 1:
        for i, (c, r, ry) in enumerate(masses):
            blob(a, c, (1.1*r, 1.1*ry, 1.1*r), 4, True, (DOOR, WALL, TRIM), seed=0.7*i, tie=anchor(branches, c))   # [128]
        for i in (0, 2, 3, 5, 6):
            c, r, ry = masses[i]
            t = 1.3*i
            cc = held((c[0] + 0.9*r*cos(t), c[1] - 0.2*ry, c[2] + 0.9*r*sin(t)), 0.26, CROWN, HIGH - 0.3)
            blob(a, cc, (0.26, 0.24, 0.26), 4, False, bloom(i), seed=0.5*i, tie=c)                # [40]
        return
    for i, (bi, f) in enumerate(((0, 0.64), (1, 0.64), (2, 0.64), (3, 0.50), (5, 0.50), (7, 0.50))):   # six smaller ones lower down the branches
        p = along(branches[bi], f)
        t = 2.4*i + 0.8
        r = 0.40 + 0.03*(i % 2)
        masses.append((held((p[0] + 0.12*cos(t), max(p[1] + 0.10, 2.95), p[2] + 0.12*sin(t)), r, CROWN, 4.0), r, 0.8*r))
    for i, (c, r, ry) in enumerate(masses):                                                       # [468] eight of 36, six of 30
        ball(a, c, (r, ry, r), 6 if i < 8 else 5, (DOOR, DOOR if i % 2 else WALL, WALL, TRIM), seed=0.7*i, tie=anchor(branches, c))
    # thirty clusters of blossom on the sides and undersides of the masses                         [240]
    blossoms = []
    for i, (c, r, ry) in enumerate(masses):
        for j in range(3 if i < 8 else 1):
            t = 1.3*i + 2.2*j
            e = (-0.45, 0.20, -0.15)[(i + j) % 3]
            h = sqrt(1.0 - e*e)
            d = (h*cos(t), e, h*sin(t))
            cc = held((c[0] + 0.95*r*d[0], c[1] + 0.95*ry*d[1], c[2] + 0.95*r*d[2]), 0.20, CROWN, HIGH - 0.2)
            blossoms.append((cc, d, c))
    for i, (cc, d, host) in enumerate(blossoms):
        rr = 0.20 - 0.02*(i % 3)
        blob(a, cc, (rr, 0.9*rr, rr), 4, False, bloom(i), seed=0.9*i, tie=host)
    for i, (cc, d, host) in enumerate(blossoms[:24]):                                             # [72] buds standing out of them
        tip = (cc[0] + 0.24*d[0], min(cc[1] + 0.24*d[1] + 0.06, HIGH), cc[2] + 0.24*d[2])
        if sqrt(tip[0]**2 + tip[2]**2) > CROWN:
            tip = (cc[0], min(cc[1] + 0.26, HIGH), cc[2])
        spike(a, cc, tip, 0.04, BUD if i % 4 else COPPER)
    for i, (c, r, ry) in enumerate(masses + masses[:2]):                                          # [48] sixteen leaf tips, up and out
        t = 1.7*i + 1.0
        tip = (c[0] + 0.75*(r + 0.16)*cos(t), min(c[1] + 0.66*ry + 0.16, HIGH), c[2] + 0.75*(r + 0.16)*sin(t))
        if sqrt(tip[0]**2 + tip[2]**2) > CROWN:
            tip = (c[0], min(c[1] + ry + 0.14, HIGH), c[2])
        spike(a, (c[0] + 0.45*r*cos(t), c[1] + 0.35*ry, c[2] + 0.45*r*sin(t)), tip, 0.035, TRIM if i % 5 else COPPER)


# ----------------------------------------------------------------------------
# hebe
# ----------------------------------------------------------------------------
def outline(inset, y, n):
    return [((1.63 - inset)*cos(tau*k/n), y, (0.535 - inset)*sin(tau*k/n)) for k in range(n)]


def flower(a, b, top, key):
    """A flower spike: a stem from inside the shrub, then a slender head of bloom. 9 triangles."""
    neck = (b[0] + 0.7*(top[0] - b[0]), top[1] - 0.15, b[2] + 0.7*(top[2] - b[2]))
    spike(a, b, (neck[0], neck[1] + 0.03, neck[2]), 0.010, HEBE1)
    mid = (top[0], top[1] - 0.09, top[2])
    ring = [(mid[0] + 0.022*cos(tau*k/3 + 0.5), mid[1], mid[2] + 0.022*sin(tau*k/3 + 0.5)) for k in range(3)]
    for k in range(3):
        out(a, [neck, ring[k], ring[(k + 1) % 3]], mid, key)
        out(a, [ring[k], ring[(k + 1) % 3], top], mid, key)


def hebe(a, lod):
    n = 12 if lod == 0 else 8
    lo, mid, top = outline(0.0, -0.14, n), outline(0.0, 0.006, n), outline(0.04, 0.046, n)
    core = (0.0, -0.05, 0.0)
    for k in range(n):                                                                            # [58 / 38] loam: edge, 40 mm bevel, top
        j = (k + 1) % n
        out(a, [lo[k], lo[j], mid[j], mid[k]], core, LOAM)
        out(a, [mid[k], mid[j], top[j], top[k]], core, LOAM2)
    for k in range(1, n - 1):
        out(a, [top[0], top[k], top[k + 1]], core, LOAM)
    shrubs = ((-0.92, -0.07, 1.0, 1), (0.02, 0.09, 1.1, -1), (0.90, -0.05, 0.95, 1))               # x, z, size, which way it leans
    tipkeys = (ACC, LIME, BRONZE)
    clamp = lambda p: (max(-1.60, min(1.60, p[0])), min(p[1], 0.76), max(-0.52, min(0.52, p[2])))
    if lod == 1:
        for i, (x, z, s, m) in enumerate(shrubs):
            c = (x, 0.20, z)
            blob(a, c, (0.50*s, 0.42*s, 0.32*s), 4, True, (HEBE2, HEBE2, HEBE1), seed=0.9*i + 0.4)   # [48] three low domes
            d = ((0.3, 0.6, 0.8), (-0.3, 0.6, -0.8), (0.2, 0.7, 0.7))[i]                          # [9] one bold tip each: front, back, front
            spike(a, (c[0] + 0.3*d[0]*s, 0.30, c[2] + 0.2*d[2]*s), clamp((c[0] + 0.56*d[0]*s, 0.30 + 0.30*d[1], c[2] + 0.50*d[2]*s)), 0.05, tipkeys[i])
        return
    for i, (x, z, s, m) in enumerate(shrubs):
        # three domes of different sizes and heights, run into one another: the shrub has no single peak
        domes = (((x, 0.22, z), (0.42*s, 0.30*s, 0.30*s)),                                        # every dome's foot stays above the loam's base (y -0.14)
                 ((x + m*0.30, 0.17, z - m*0.10), (0.30, 0.28, 0.25)),
                 ((x - m*0.28, 0.13, z + m*0.12), (0.28, 0.24, 0.24)))
        for j, (c, r) in enumerate(domes):
            ball(a, c, r, 5, (HEBE2, HEBE2, HEBE1 if j else HEBE2, HEBE1), seed=0.9*i + 1.7*j, tie=domes[0][0] if j else None, crown=0.85)   # [90]
            for k in range(5):                                                                    # [45] leaf tips standing clear of it, all round and over the top
                t = tau*k/5 + 0.7*j + 0.4*i
                e = (0.35, 0.60, 0.85, 0.45, 0.70)[k]
                h = sqrt(1.0 - e*e)
                d = (h*cos(t), e, h*sin(t))
                foot = (c[0] + 0.70*r[0]*d[0], c[1] + 0.70*r[1]*d[1], c[2] + 0.70*r[2]*d[2])
                tip = clamp((c[0] + (r[0] + 0.16)*d[0], c[1] + (r[1] + 0.16)*d[1], c[2] + (r[2] + 0.16)*d[2]))
                spike(a, foot, tip, 0.035, tipkeys[(k + i + j) % 3])
        for k in range(2):                                                                        # [18] pale flower spikes, to different heights
            c, r = domes[k]
            t = 2.1*k + 1.3*i
            flower(a, (c[0] + 0.08*cos(t), c[1] + 0.5*r[1], c[2] + 0.06*sin(t)), (c[0] + 0.16*cos(t), 0.66 + 0.06*((k + i) % 3), c[2] + 0.10*sin(t)),
                   SPIKE if (k + i) % 2 else SHELL)
    # the two ends fray: a small tuft, then single tips                                            [35]
    for sx, sz, k0 in ((-1, 0.06, 0), (1, -0.02, 1)):
        e = (sx*1.37, 0.08, sz)
        home = (shrubs[0][0] - 0.28, 0.13, shrubs[0][1] + 0.12) if sx < 0 else (shrubs[2][0] + 0.30, 0.15, shrubs[2][1] - 0.10)
        blob(a, e, (0.15, 0.22, 0.13), 5, False, (HEBE2, HEBE1, HEBE1), seed=1.3*sx, tie=home)    # [20]
        for k in range(3 if sx < 0 else 2):                                                       # [15]
            t = (pi if sx < 0 else 0.0) + 0.6*(k - 1)
            spike(a, (e[0], 0.10, e[2]), clamp((e[0] + 0.21*cos(t), 0.17 + 0.04*k, e[2] + 0.21*sin(t))), 0.03, tipkeys[(k + k0) % 3])


def create(a):
    for name, fn in (('maytree', maytree), ('hebe', hebe)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
