"""Bottom to Top · group 48 · The Caledonian woods: scots, larch, silver, rowan. Three LODs each, one body.

Origin on the slope at the trunk, +Y up, metres. Every tree stands exactly 10.0 m at every level, its trunk is centred
on the origin for the first 1.8 m and runs down to y -0.92, with three roots at LOD 0.
Channels: 'stone' bark (matte) · 'door' the dark underskirt of every foliage mass · 'wall' the mass · 'trim' the skylit
tops · 'accent' the copper elbows and upper stem of the pine, the golden birch clusters and the rowan berries.
Foliage uses 'leaf'. The only fixed colour is the dark birch bark mark.

Every foliage mass is a closed solid: a dark fan underneath, an irregular rim and a lit top. A pad (4n triangles) has a
shoulder ring as well; a tuft (2n) does not. Limbs are open tubes of 2n triangles a segment, n where they end in a point;
their open feet are inside the trunk or under the ground.

Triangles, counted by hand from those rules:
  scots   459 / 101 / 24      (ceilings 470 / 104 / 24)
  larch   353 /  73 / 15      (362 / 76 / 18)
  silver  357 /  80 / 19      (362 / 86 / 20)
  rowan   344 /  76 / 19      (344 / 78 / 20)
"""
from math import cos, sin, tau, sqrt

BARK, COPPER = ('stone', 'matte'), ('accent', 'matte')
DOOR, WALL, TRIM, GLOW = ('door', 'leaf'), ('wall', 'leaf'), ('trim', 'leaf'), ('accent', 'leaf')
MARK = (0x2B2A28, 'matte')


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p))
    return (p[0]/l, p[1]/l, p[2]/l)


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key):
    """Triangle wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def limb(a, pts, n, keys=BARK, cap=False):
    """Tube through pts = (x, y, z, radius), n sides. A radius of 0 ends the limb in a point. keys is one key or one
    per segment. cap closes the far end (n - 2 triangles), for a broken stub."""
    if not isinstance(keys, list):
        keys = [keys]*(len(pts) - 1)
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
                out(a, [A[k], A[j], pts[i + 1][:3]], mid, keys[i])
            else:
                out(a, [A[k], A[j], B[j]], mid, keys[i])
                out(a, [A[k], B[j], B[k]], mid, keys[i])
    if cap and rings[-1]:
        E = rings[-1]
        for k in range(1, n - 1):
            out(a, [E[0], E[k], E[k + 1]], pts[-2][:3], keys[-1])


def roots(a, r):
    for k in range(3):
        t = 0.5 + tau*k/3
        limb(a, [(0.5*r*cos(t), 0.36, 0.5*r*sin(t), r*0.42), (2.7*r*cos(t), -0.72, 2.7*r*sin(t), 0.0)], 3)


def blob(a, c, r, n, pad, seed=0.0, yaw=0.0, top=0.0, bot=0.0, crown='lit', tie=None):
    """One foliage mass at c with radii r = (along, up, across), turned by yaw about the vertical. The rim is irregular
    within +-12 percent. top and bot slide the upper and lower points along the 'along' axis, which makes a sweeping
    spray. It rises 0.8 r-up above c and hangs 0.55 r-up below. crown: 'lit' trim top, 'dim' wall top, 'mix' half and
    half, 'gold' accent top. tie is a point on the axis of a limb, or inside a neighbouring mass: the nearest rim
    vertex is carried to it, so the mass is driven through its support, never left to hover beside it."""
    cy, sy = cos(yaw), sin(yaw)

    def at(lx, ly, lz):
        return (c[0] + lx*cy - lz*sy, c[1] + ly, c[2] + lx*sy + lz*cy)
    rim, sh = [], []
    for k in range(n):
        t = seed + tau*k/n
        f = 1.0 + 0.12*sin(2.3*k + 5.0*seed)
        rim.append(at(r[0]*f*cos(t), 0.0, r[2]*f*sin(t)))
        sh.append(at(0.62*r[0]*f*cos(t) + 0.5*top, 0.45*r[1], 0.62*r[2]*f*sin(t)))
    if tie:
        rim[min(range(n), key=lambda k: dot(sub(rim[k], tie), sub(rim[k], tie)))] = tie
    hi, lo = at(top, 0.8*r[1], 0.0), at(bot, -0.55*r[1], 0.0)
    lit = {'lit': TRIM, 'dim': WALL, 'gold': GLOW}.get(crown)
    for k in range(n):
        j = (k + 1) % n
        key = lit if lit else (TRIM if k < n//2 else WALL)
        out(a, [lo, rim[k], rim[j]], c, DOOR)
        if pad:
            out(a, [rim[k], rim[j], sh[j]], c, WALL)
            out(a, [rim[k], sh[j], sh[k]], c, WALL)
            out(a, [sh[k], sh[j], hi], c, key)
        else:
            out(a, [rim[k], rim[j], hi], c, key)


# ----------------------------------------------------------------------------
# scots: old, wind-pruned towards +X; x -2.72 to +4.35, z -3.03 to +3.13
# ----------------------------------------------------------------------------
#             x     y     z    along across
SCOTS_PADS = ((3.0, 5.75, 0.9, 1.2, 1.1),       # the long low arm: the dominant branch at every level
              (-1.6, 6.5, -1.0, 1.0, 1.0),
              (2.3, 7.15, -1.8, 1.25, 1.1),
              (0.3, 7.7, 1.9, 1.2, 1.1),
              (2.7, 8.55, 0.4, 1.4, 1.2),
              (-0.6, 8.9, -0.6, 1.2, 1.1),
              (1.3, 9.36, 0.0, 1.5, 1.3))        # the crown; its top is y 10.0
SCOTS_ARMS = (((0.23, 4.0, 0.0), (1.5, 4.5, 0.5), (2.4, 5.3, 0.7), (3.0, 5.5, 0.9)),
              ((0.35, 4.6, 0.0), (-1.0, 5.0, -0.6), (-1.5, 5.8, -0.9), (-1.7, 6.3, -1.0)),
              ((0.58, 5.6, 0.0), (1.3, 6.0, -1.0), (1.9, 6.7, -1.6), (2.3, 6.9, -1.9)),
              ((0.68, 6.0, 0.0), (0.4, 6.5, 1.1), (0.2, 7.2, 1.7), (0.3, 7.5, 2.0)),
              ((0.90, 7.0, 0.0), (1.9, 7.4, 0.3), (2.5, 8.1, 0.4), (2.8, 8.3, 0.4)),
              ((0.95, 7.2, 0.0), (0.1, 7.8, -0.4), (-0.5, 8.5, -0.6), (-0.7, 8.7, -0.6)))
#              x     y     z     r    crown   each overlaps the pad or pads beside it; the sky shows between the low arm and the crown
SCOTS_TUFTS = ((2.6, 6.15, 0.2, 0.8, 'mix'), (2.0, 9.0, 0.6, 0.9, 'lit'), (0.2, 9.3, -0.7, 0.8, 'lit'), (1.6, 7.5, -1.3, 0.8, 'mix'),
               # the fifth tuft is lowered into the cap of the pad beside it, and tied to that pad's core below
               (-1.2, 6.72, -0.5, 0.7, 'mix'), (0.9, 8.0, 1.5, 0.8, 'mix'), (3.4, 8.75, -0.2, 0.8, 'lit'), (2.2, 5.45, 1.5, 0.8, 'dim'),
               (-1.9, 6.3, -1.7, 0.7, 'dim'), (2.9, 6.9, -2.2, 0.7, 'dim'))


def scots(a, lod):
    if lod == 0:
        limb(a, [(0.0, -0.92, 0.0, 0.34), (0.0, 1.8, 0.0, 0.27), (0.25, 4.2, 0.05, 0.22), (0.75, 6.3, -0.05, 0.17), (1.1, 7.9, 0.1, 0.11),
                 (1.3, 9.2, 0.0, 0.05)], 6, [BARK, BARK, BARK, COPPER, BARK])
        roots(a, 0.34)
        for i, (p0, p1, p2, p3) in enumerate(SCOTS_ARMS):                                          # contorted, copper at each elbow
            limb(a, [p0 + (0.12,), p1 + (0.10,), p2 + (0.08,), p3 + (0.04,)], 3, [BARK, COPPER, BARK])
        limb(a, [(0.125, 3.0, 0.0, 0.07), (-0.7, 3.3, 0.2, 0.05)], 3, cap=True)                    # two broken stubs below the canopy
        limb(a, [(0.19, 3.6, 0.0, 0.07), (0.5, 3.9, -0.7, 0.05)], 3, cap=True)
        for i, (x, y, z, rx, rz) in enumerate(SCOTS_PADS):
            blob(a, (x, y, z), (rx, 0.8 if i == 6 else 0.55, rz), 6, True, seed=0.7*i)
        for i, (x, y, z, r, crown) in enumerate(SCOTS_TUFTS):
            blob(a, (x, y, z), (r, 0.6*r, r), 5, False, seed=1.1*i, crown=crown, tie=(-1.6, 6.72, -1.0) if i == 4 else None)
    elif lod == 1:
        limb(a, [(0.0, -0.92, 0.0, 0.34), (0.0, 1.8, 0.0, 0.27), (0.75, 6.3, -0.05, 0.17), (1.3, 9.2, 0.0, 0.05)], 4)
        limb(a, [(0.4, 4.2, 0.0, 0.12), (3.0, 5.5, 0.9, 0.04)], 3)
        for (x, y), i in (((0.5, 4.8), 1), ((0.63, 5.6), 2), ((0.7, 6.0), 3), ((0.87, 7.0), 4), ((0.92, 7.2), 5)):
            px, py, pz = SCOTS_PADS[i][:3]
            limb(a, [(x, y, 0.0, 0.10), (px, py - 0.1, pz, 0.0)], 3)
        for i, (x, y, z, rx, rz) in enumerate(SCOTS_PADS):
            blob(a, (x, y, z), (rx, 0.8 if i == 6 else 0.7, rz), 4, False, seed=0.7*i, crown='lit' if i >= 4 else 'mix')
    else:
        limb(a, [(0.0, -0.92, 0.0, 0.34), (1.2, 9.0, 0.0, 0.0)], 3)
        blob(a, (1.2, 8.96, 0.0), (2.5, 1.3, 2.0), 3, False, seed=0.4)
        blob(a, (0.3, 7.1, -0.2), (2.5, 1.5, 2.7), 3, False, seed=1.5, crown='mix')
        blob(a, (2.9, 5.75, 0.9), (1.3, 0.6, 1.1), 3, False, seed=2.2, crown='mix')
        limb(a, [(0.6435, 4.4, 0.0, 0.10), (2.9, 5.75, 0.9, 0.0)], 3)                              # the low arm, from the stem's axis at 4.4 m: 24 in all


# ----------------------------------------------------------------------------
# larch: a leaning spire of staggered sweeps; within 2.5 m of the stem at its widest, 5.0 m across
# ----------------------------------------------------------------------------
LARCH_STEM = ([(0.0, -0.92, 0.0, 0.26), (0.0, 1.8, 0.0, 0.21), (0.1, 5.0, 0.0, 0.14), (0.3, 8.2, 0.0, 0.07), (0.45, 10.0, 0.0, 0.0)],
              [(0.0, -0.92, 0.0, 0.26), (0.1, 5.0, 0.0, 0.14), (0.45, 10.0, 0.0, 0.0)],
              [(0.0, -0.92, 0.0, 0.26), (0.45, 10.0, 0.0, 0.0)])


def axis_at(pts, y):
    """The point on the centre line of a limb at height y, along the actual chords of that level."""
    for p, q in zip(pts, pts[1:]):
        if p[1] <= y <= q[1]:
            f = (y - p[1])/(q[1] - p[1])
            return (p[0] + (q[0] - p[0])*f, y, p[2] + (q[2] - p[2])*f)
    return (pts[-1][0], y, pts[-1][2])


def sweeps(a, stem, count, n, fat, tall):
    """Sprays up the stem, each turned 137 degrees from the last, so no tier stacks on another. Each hangs from the
    stem: its inboard rim vertex is on the stem's own axis at that level, its lit point leans back to the trunk, its
    dark hem droops outward. Reach and depth vary spray to spray, and the tree is fuller towards +X."""
    for k in range(count):
        t = k/(count - 1.0)
        y = 2.6 + 6.8*t**0.9
        ang = 0.7 + 2.4*k
        R = (2.0 - 1.6*t)*(0.85 + 0.15*sin(1.7*k))*(1.0 + 0.12*cos(ang - 0.6))
        ry = min((0.45 + 0.25*(1.0 - t))*tall, (9.95 - y)/0.8)
        s = axis_at(stem, y)
        c = (s[0] + 0.55*R*cos(ang), y, s[2] + 0.55*R*sin(ang))
        blob(a, c, (0.5*R, ry, fat*R + 0.18), n, False, seed=0.9*k, yaw=ang, top=-0.175*R, bot=0.225*R,
             crown='lit' if k % 4 == 3 else ('mix' if k % 2 else 'dim'), tie=s)


def larch(a, lod):
    limb(a, LARCH_STEM[lod], (5, 3, 3)[lod])
    if lod == 0:
        roots(a, 0.26)
        for y, t in ((2.0, 1.2), (2.3, 3.6), (3.0, 5.3)):                                           # dead lower twigs
            s = axis_at(LARCH_STEM[0], y)
            limb(a, [(s[0], y, 0.0, 0.05), (s[0] + 1.0*cos(t), y - 0.25, 1.0*sin(t), 0.0)], 3)
        sweeps(a, LARCH_STEM[0], 30, 5, 0.34, 1.0)
    elif lod == 1:
        sweeps(a, LARCH_STEM[1], 8, 4, 0.80, 2.2)
    else:
        blob(a, (0.3, 4.6, 0.2), (2.2, 2.6, 2.1), 3, False, seed=0.3, crown='mix')
        blob(a, (0.35, 7.6, 0.1), (1.3, 2.9, 1.2), 3, False, seed=1.4)


# ----------------------------------------------------------------------------
# silver: the trunk divides at 2.6 m into two twisting stems; x -2.77 to +3.17
# ----------------------------------------------------------------------------
STEM_A = ((0.1, 2.6, 0.0, 0.12), (-0.5, 4.6, 0.3, 0.09), (-0.9, 6.8, 0.2, 0.06), (-0.7, 8.6, 0.0, 0.03))
STEM_B = ((0.1, 2.6, 0.0, 0.12), (0.9, 4.4, -0.2, 0.09), (1.3, 6.6, -0.5, 0.06), (1.0, 9.1, -0.3, 0.03))
#                x     y     z     r    twig from (None: the lobe sits on a stem)
SILVER_LOBES = ((-0.7, 8.9, 0.0, 0.95, None), (0.9, 9.36, -0.3, 0.9, None), (-1.6, 7.2, 0.6, 0.9, None), (2.0, 7.0, -0.9, 0.9, None),
                (-1.5, 5.3, 0.9, 0.85, (-0.5, 4.6, 0.3)), (1.9, 5.2, 0.4, 0.85, (0.9, 4.4, -0.2)), (0.2, 8.0, -0.9, 0.8, (1.2, 7.4, -0.4)),
                (-1.3, 7.9, -0.8, 0.8, (-0.85, 7.2, 0.15)), (1.9, 8.3, 0.5, 0.8, (1.2, 7.6, -0.4)), (0.0, 6.3, 1.1, 0.8, (-0.75, 5.8, 0.25)))
#                x      y     z      r     crown   tie: a point inside the lobe it hangs from
SILVER_TUFTS = ((-2.0, 6.75, 0.85, 0.6, 'gold', (-1.6, 7.1, 0.6)), (2.4, 6.6, -1.05, 0.6, 'mix', (2.0, 6.9, -0.9)),
                (-1.85, 4.95, 1.25, 0.55, 'mix', (-1.5, 5.2, 0.9)), (2.25, 4.9, 0.75, 0.55, 'gold', (1.9, 5.1, 0.4)),
                (0.3, 8.9, 0.7, 0.6, 'gold', None))
# lobes that sit beside a stem reach one rim vertex onto that stem's axis: lobe index -> point, at close and medium range
SILVER_TIES = ({2: (-0.856, 7.2, 0.156), 3: (1.252, 7.0, -0.468)},
               {2: (-0.856, 7.2, 0.156), 3: (1.252, 7.0, -0.468), 4: (-0.543, 5.3, 0.129), 5: (0.880, 5.2, -0.325), 6: (-0.781, 6.3, 0.176)})


def mark(a, y, t, r, face):
    """A fine dark lenticel across the middle of one flat of the trunk (t is that flat's bearing, face its distance
    from the axis as a share of the radius): a ridge 25 mm proud whose two ends are sunk in the bark."""
    f = face*r
    L, R = (f*cos(t - 0.5), y, f*sin(t - 0.5)), (f*cos(t + 0.5), y, f*sin(t + 0.5))
    U, D = ((f + 0.025)*cos(t), y + 0.05, (f + 0.025)*sin(t)), ((f + 0.025)*cos(t), y - 0.05, (f + 0.025)*sin(t))
    out(a, [L, D, U], (0.0, y, 0.0), MARK)
    out(a, [R, U, D], (0.0, y, 0.0), MARK)


def silver(a, lod):
    if lod == 0:
        limb(a, [(0.0, -0.92, 0.0, 0.22), (0.0, 1.8, 0.0, 0.17), (0.1, 2.6, 0.0, 0.15)], 5)
        limb(a, list(STEM_A), 4)
        limb(a, list(STEM_B), 4)
        roots(a, 0.22)
        # the five flats of the trunk, all on its upright part below 1.8 m
        for y, t in ((0.7, 1.257), (1.1, 3.770), (1.5, 0.0), (1.75, 2.513), (1.3, 5.027), (1.65, 1.257)):
            mark(a, y, t, 0.22 - 0.05*(y + 0.92)/2.72, 0.81)
        for i, (x, y, z, r, twig) in enumerate(SILVER_LOBES):
            if twig:
                limb(a, [twig + (0.05,), (x, y, z, 0.0)], 3)
            blob(a, (x, y, z), (r, 0.8 if i == 1 else 0.85*r, r), 5, True, seed=0.8*i, tie=SILVER_TIES[0].get(i))
        for i, (x, y, z, r, crown, tie) in enumerate(SILVER_TUFTS):
            blob(a, (x, y, z), (r, 0.9*r, r), 5, False, seed=1.3*i, bot=0.15, crown=crown, tie=tie)
    elif lod == 1:
        limb(a, [(0.0, -0.92, 0.0, 0.22), (0.1, 2.6, 0.0, 0.15)], 3)
        limb(a, [STEM_A[0], (-0.9, 6.8, 0.2, 0.06), (-0.7, 8.6, 0.0, 0.0)], 3)
        limb(a, [STEM_B[0], (1.3, 6.6, -0.5, 0.06), (1.0, 9.1, -0.3, 0.0)], 3)
        for i, (x, y, z, r) in enumerate(((-0.7, 8.9, 0.0, 1.05), (0.9, 9.36, -0.3, 1.0), (-1.6, 7.2, 0.6, 1.0), (2.0, 7.0, -0.9, 1.0),
                                          (-1.3, 5.3, 0.7, 1.0), (1.7, 5.2, 0.2, 1.0), (-0.3, 6.3, 0.8, 0.95))):
            blob(a, (x, y, z), (r, 0.8 if i == 1 else 0.85*r, r), 4, False, seed=0.8*i, crown='lit' if i < 2 else 'mix', tie=SILVER_TIES[1].get(i))
    else:
        limb(a, [(0.0, -0.92, 0.0, 0.22), (0.2, 9.0, -0.1, 0.0)], 3)
        blob(a, (-1.0, 6.6, 0.4), (1.7, 2.2, 1.6), 4, False, seed=0.5, crown='mix')
        blob(a, (1.3, 7.92, -0.4), (1.6, 2.6, 1.5), 4, False, seed=1.6)


# ----------------------------------------------------------------------------
# rowan: three boughs that arch out and back in under a compact dome; x -3.08 to +3.08
# ----------------------------------------------------------------------------
BOUGHS = (((0.05, 2.9, 0.0, 0.15), (-1.0, 4.6, 0.3, 0.12), (-1.7, 6.5, 0.4, 0.08), (-1.5, 8.2, 0.2, 0.04)),     # the dominant bough
          ((0.05, 2.9, 0.0, 0.15), (1.0, 4.8, -0.4, 0.12), (1.6, 6.9, -0.5, 0.08), (1.2, 8.8, -0.3, 0.04)),
          ((0.05, 2.9, 0.0, 0.15), (0.1, 4.9, 1.0, 0.11), (0.2, 6.8, 1.5, 0.07), (0.1, 8.3, 1.1, 0.04)))
ROWAN_LOBES = ((0.0, 9.3, 0.1, 1.25), (-1.5, 8.3, 0.2, 1.2), (1.3, 8.8, -0.4, 1.15), (0.1, 8.4, 1.2, 1.1), (-1.8, 6.7, 0.5, 1.1),
               (1.7, 7.0, -0.6, 1.1), (0.2, 6.9, 1.6, 1.0), (0.0, 7.6, -1.3, 1.1), (-0.9, 5.2, 0.5, 0.8))
#               x     y     z     r     tie: a point inside the lobe it leans on
ROWAN_TUFTS = ((1.2, 5.3, -0.5, 0.7, None), (-2.2, 7.7, -0.3, 0.7, (-1.6, 8.15, 0.1)), (2.1, 8.3, 0.1, 0.7, (1.4, 8.7, -0.3)),
               (0.3, 5.4, 1.3, 0.65, None))
ROWAN_TOP_TIE = (1.242, 8.6, -0.321)             # on the axis of the second bough, just below its tip: the top lobe reaches down to it
ROWAN_BACK = [(1.0, 4.8, -0.4, 0.07), (0.0, 7.6, -1.3, 0.0)]          # a slender fourth bough into the heart of the back lobe (close)
ROWAN_BACK_MID = [(0.786, 4.8, -0.2375, 0.07), (0.0, 7.6, -1.3, 0.0)]  # the same from the medium level's straighter bough
BERRIES = ((-1.5, 6.64, 1.5), (2.2, 6.94, 0.32), (-0.2, 6.84, 2.47), (0.8, 8.34, 1.98))            # each bedded in the rim of a lobe


def rowan(a, lod):
    if lod == 0:
        limb(a, [(0.0, -0.92, 0.0, 0.30), (0.0, 1.8, 0.0, 0.24), (0.05, 2.9, 0.0, 0.22)], 4)
        roots(a, 0.30)
        for b in BOUGHS:
            limb(a, list(b), 4)
        for i, (x, y, z, r) in enumerate(ROWAN_LOBES):
            blob(a, (x, y, z), (r, 0.7*r, r), 5, True, seed=0.9*i, crown='lit' if i < 4 else 'dim', tie=ROWAN_TOP_TIE if i == 0 else None)
        limb(a, ROWAN_BACK, 3)
        for i, (x, y, z, r, tie) in enumerate(ROWAN_TUFTS):
            blob(a, (x, y, z), (r, 0.7*r, r), 5, False, seed=1.2*i, crown='dim', tie=tie)
        for i, p in enumerate(BERRIES):
            blob(a, p, (0.28, 0.30, 0.28), 3, False, seed=0.6*i, crown='gold')
    elif lod == 1:
        limb(a, [(0.0, -0.92, 0.0, 0.30), (0.05, 2.9, 0.0, 0.22)], 3)
        for b in BOUGHS:
            limb(a, [b[0], b[2], b[3][:3] + (0.0,)], 3)
        for i, (x, y, z, r) in enumerate(((0.0, 9.3, 0.1, 1.4), (-1.5, 8.0, 0.2, 1.4), (1.5, 8.0, -0.5, 1.4), (0.1, 7.5, 1.4, 1.3),
                                          (0.0, 7.6, -1.3, 1.2))):
            blob(a, (x, y, z), (r, 0.875 if i == 0 else 0.7*r, r), 4, False, seed=0.9*i, crown='lit' if i == 0 else 'mix',
                 tie=ROWAN_TOP_TIE if i == 0 else None)
        limb(a, ROWAN_BACK_MID, 3)
    else:
        limb(a, [(0.0, -0.92, 0.0, 0.30), (0.0, 8.0, 0.0, 0.0)], 3)
        blob(a, (0.0, 8.6, 0.1), (2.7, 1.75, 2.5), 4, False, seed=0.4)
        blob(a, (-0.3, 7.0, 0.3), (2.4, 1.6, 2.3), 4, False, seed=1.3, crown='mix')


def create(a):
    for name, build in (('scots', scots), ('larch', larch), ('silver', silver), ('rowan', rowan)):
        for lod in (0, 1, 2):
            a.asset(name, lod)
            build(a, lod)
