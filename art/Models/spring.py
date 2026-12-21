"""Bottom to Top · group 60 · Milton Keynes, spring along the redways: maytree, hebe. LOD 0 and 1, one body each.
Metres, +Y up, ground-centred on the origin.

maytree · a young crab apple in blossom, y -0.18 to at most 4.74.
  One charcoal trunk 0.17 across from y 0.22 to the fork at 1.48, flaring to 0.24 across at its buried foot, with
  three short copper-tipped shoots. Three upright stems from the fork and five lighter branches off them; the
  thinnest branch is 20 mm across where it leaves its parent. Below y 2.1 nothing is further than 0.25 from the
  axis; the lowest leaf is at y 2.3. Every mass is held inside a crown radius of 2.22.
  Leaves use the woodland channels: 'door' underneath, 'wall' the mass, 'trim' the lit top and most leaf tips.
  Blossom is fixed apple white 0xF8ECE4 and shell pink 0xF2C4C0, with every third cluster live 'paint'; buds are a
  deeper pink 0xE58FA0; a few tips are last year's copper 0xB5673A. All foliage and blossom is 'leaf'.

hebe · three overlapping low shrubs in a bed of dark loam: x +-1.63, z +-0.535, y -0.14 to 0.78.
  The loam's edge rises from y -0.14 to 0.006, then a 40 mm bevel to its top at y 0.046. The shrubs are bedded in
  it; the two ends fray into small tufts and single leaf tips; nine pale flower spikes stand above, the tallest to
  y 0.78. Leaf tips cycle 'accent' (live), lime 0xA9C45A and bronze 0x8A5A32.

Every leaf mass is a closed solid with one rim vertex carried onto the axis of a branch or into a neighbouring
mass; every bud, leaf tip and flower stem starts inside the mass it grows from.

Triangles, counted by hand:  maytree 1004 / 232 (ceiling 1080 / 258) · hebe 533 / 94 (556 / 96)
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


def nearest(points, c):
    return min(points, key=lambda p: dot(sub(p, c), sub(p, c)))


def blob(a, c, r, n, pad, keys, seed=0.0, tie=None):
    """A mass of leaf or blossom (pad 4n, tuft 2n triangles); keys = (under, side, top). Its rim varies +-12 percent.
    It rises 0.8 r-up above c and hangs 0.55 r-up below. tie carries the nearest rim vertex to its support."""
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
    """Blossom keys for cluster i: every third one takes the live paint."""
    top = (WHITE, SHELL, LIVE)[i % 3]
    return (SHELL, top, WHITE if i % 3 == 1 else top)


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
    leaf = (DOOR, WALL, TRIM)
    pads = []
    for i, b in enumerate(branches):                                                              # a spray of leaf at the end of every branch
        t = b[-1]
        r = 0.34 + 0.03*(i % 3)
        pads.append((held((t[0]*0.96, t[1] + 0.06, t[2]*0.96), r, CROWN, HIGH - 0.5*r), r))
    if lod == 1:
        for i, (c, r) in enumerate(pads):
            blob(a, c, (1.1*r, 0.6*r, 1.1*r), 5, False, leaf, seed=0.7*i, tie=anchor(branches, c))   # [80]
            cc = held((c[0] + 0.75*r*cos(1.1*i), c[1] + 0.12, c[2] + 0.75*r*sin(1.1*i)), 0.2, CROWN, HIGH - 0.2)
            blob(a, cc, (0.2, 0.14, 0.2), 4, False, bloom(i), seed=0.5*i, tie=c)                  # [64]
        return
    pads.append((held((-0.10, 3.45, 0.05), 0.36, CROWN, 4.0), 0.36))                              # two more, in towards the leader
    pads.append((held((-0.62, 3.25, 0.42), 0.34, CROWN, 4.0), 0.34))
    centres = [p[0] for p in pads]
    for i, (c, r) in enumerate(pads):
        blob(a, c, (r, 0.55*r, r), 6, True, leaf, seed=0.7*i, tie=anchor(branches, c))            # [240] ten pads
    tufts = []
    for i, b in enumerate(branches):                                                              # [160] two smaller masses out along each branch
        for j, f in enumerate((0.48, 0.76)):
            p = along(b, f)
            t = 2.4*(2*i + j)
            r = 0.22 + 0.03*((i + j) % 3)
            c = held((p[0] + 0.20*cos(t), max(p[1] + 0.12, 2.45), p[2] + 0.20*sin(t)), r, CROWN, HIGH - 0.5*r)
            tufts.append((c, r))
            blob(a, c, (r, 0.6*r, r), 5, False, leaf, seed=1.1*(2*i + j), tie=nearest([nearest(centres, c), anchor(branches, c)], c))
    blossoms = []
    for i, (c, r) in enumerate(pads):                                                             # [240] thirty clusters of blossom
        for j in range(2):
            t = 1.1*i + 2.6*j
            blossoms.append((held((c[0] + 0.8*r*cos(t), c[1] + (0.10 if j else -0.04), c[2] + 0.8*r*sin(t)), 0.15, CROWN, HIGH - 0.15), c))
    for i, (c, r) in enumerate(tufts[:10]):
        t = 0.7 + 1.9*i
        blossoms.append((held((c[0] + 0.18*cos(t), c[1] + 0.08, c[2] + 0.18*sin(t)), 0.13, CROWN, HIGH - 0.15), c))
    for i, (c, host) in enumerate(blossoms):
        r = 0.15 if i < 20 else 0.13
        blob(a, c, (r, 0.7*r, r), 4, False, bloom(i), seed=0.9*i, tie=host)
    hosts = [b[0] for b in blossoms] + centres                                                    # [120] forty buds
    for i, c in enumerate(hosts):
        t = 2.1*i + 0.4
        tip = (c[0] + 0.14*cos(t), min(c[1] + 0.13, HIGH), c[2] + 0.14*sin(t))
        if sqrt(tip[0]**2 + tip[2]**2) > CROWN:
            tip = (c[0], min(c[1] + 0.19, HIGH), c[2])
        spike(a, (c[0], c[1] + 0.02, c[2]), tip, 0.035, BUD if i % 4 else COPPER)
    tips = [(c, r) for c, r in pads] + tufts[:14]                                                 # [72] twenty-four leaf tips
    for i, (c, r) in enumerate(tips):
        t = 1.7*i + 1.0
        tip = (c[0] + (r + 0.10)*cos(t), min(c[1] + 0.16, HIGH), c[2] + (r + 0.10)*sin(t))
        if sqrt(tip[0]**2 + tip[2]**2) > CROWN:
            tip = (c[0], min(c[1] + 0.55*r + 0.12, HIGH), c[2])
        spike(a, (c[0] + 0.3*r*cos(t), c[1] + 0.04, c[2] + 0.3*r*sin(t)), tip, 0.03, TRIM if i % 5 else COPPER)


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
    leaf = (HEBE2, HEBE2, HEBE1)
    shrubs = ((-0.92, -0.07, 1.0), (0.02, 0.09, 1.1), (0.90, -0.05, 0.95))
    tipkeys = (ACC, LIME, BRONZE)
    if lod == 1:
        for i, (x, z, s) in enumerate(shrubs):
            blob(a, (x, 0.16, z), (0.52*s, 0.50*s, 0.33*s), 6, False, leaf, seed=0.9*i)           # [36] three shrubs
            if i != 1:                                                                            # [20] the frayed ends
                sx = -1 if i == 0 else 1
                blob(a, (x + sx*0.40, 0.12, z + 0.06*sx), (0.26, 0.32, 0.22), 5, False, (HEBE2, HEBE1, tipkeys[i]), seed=0.5*i, tie=(x, 0.16, z))
        return
    for i, (x, z, s) in enumerate(shrubs):
        c = (x, 0.16, z)
        blob(a, c, (0.50*s, 0.50*s, 0.32*s), 6, True, leaf, seed=0.9*i)                           # [72] the main mound of each, bedded in the loam
        sides = []
        for sx in (-1, 1):
            cc = (x + sx*0.34, 0.13, z - sx*0.06)
            sides.append(cc)
            blob(a, cc, (0.33, 0.36, 0.27), 6, True, leaf, seed=0.6*i + sx, tie=c)                # [144] a lower mound each side, run into it
        for k in range(12):                                                                       # [108] leaf tips round each shrub
            t = tau*k/12 + 0.4*i
            host = c if k % 3 == 0 else sides[0 if cos(t) < 0 else 1]
            rx, rz = (0.50*s, 0.32*s) if k % 3 == 0 else (0.33, 0.27)
            tx = max(-1.60, min(1.60, host[0] + (rx + 0.10)*cos(t)))                             # tucked in: no tip passes x +-1.60
            spike(a, (host[0] + 0.6*rx*cos(t), host[1] + 0.06, host[2] + 0.6*rz*sin(t)),
                  (tx, host[1] + 0.12 + 0.05*(k % 3), host[2] + (rz + 0.08)*sin(t)), 0.03, tipkeys[(k + i) % 3])
        for k in range(3):                                                                        # [81] pale flower spikes, to different heights
            t = 2.1*k + 1.3*i
            flower(a, (x + 0.12*cos(t), 0.42, z + 0.09*sin(t)), (x + 0.20*cos(t), 0.66 + 0.06*((k + i) % 3), z + 0.14*sin(t)), SPIKE if (k + i) % 2 else SHELL)
    # the two ends fray: small tufts, then single tips                                             [70]
    ends = []
    for sx, sz in ((-1, 0.10), (-1, -0.16), (1, 0.12), (1, -0.14)):
        e = (sx*1.36, 0.08, sz)
        ends.append(e)
        home = (shrubs[0][0] - 0.34, 0.13, shrubs[0][1] + 0.06) if sx < 0 else (shrubs[2][0] + 0.34, 0.13, shrubs[2][1] - 0.06)
        blob(a, e, (0.15, 0.22, 0.13), 5, False, (HEBE2, HEBE1, HEBE1), seed=1.3*sz, tie=home)    # [40]
    for k in range(10):
        e = ends[k % 4]
        t = (pi if e[0] < 0 else 0.0) + 0.5*(k % 5 - 2)
        spike(a, (e[0], 0.10, e[2]), (e[0] + 0.19*cos(t), 0.16 + 0.04*(k % 3), e[2] + 0.19*sin(t)), 0.025, tipkeys[k % 3])   # [30]


def create(a):
    for name, fn in (('maytree', maytree), ('hebe', hebe)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
