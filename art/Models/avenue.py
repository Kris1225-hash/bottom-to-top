"""Bottom to Top · group 52 · Street planting: hornbeam, limetree (LOD 0, 1, 2) and treeguard (LOD 0, 1).

Trees: origin at street grade on the trunk, +Y up, exactly 7.00 m high at every level, the trunk a plain stem down to
y -0.32 with no roots, 0.17 m across at the ground and 0.15 m at 2 m, upright to there. No foliage below 2.85 m.
Channels as in the Caledonian woods: 'stone' bark (matte) · 'door' the cool underside of every leaf mass · 'wall'
the green middle · 'trim' the lit tops and most leaf tips · 'accent' the lime tips on the crown. Foliage is 'leaf'.

Every leaf mass is a closed solid (a pad has a shoulder ring, 4n triangles; a tuft has none, 2n). Every pad has one
rim vertex on the axis of the nearest stem; every tuft has one inside the nearest pad or on a stem, whichever is
closer. A handful of leaves is three
sharp three-sided spikes whose feet are buried in their host (9 triangles; a single spike at the middle level, 3).
Tips are pulled back along their own line wherever they would pass the radius limit or 7.00 m.

  hornbeam   columnar: three upright stems from 2.95 m, tiers of two pads set off-centre, radius within 1.15 m
  limetree   rounded: four boughs from 3.5 m; nothing wider than 0.72 m below y 4.67, crown radius within 1.66 m
  treeguard  origin at street grade in the centre: grating 1.01 m square, edging down to y -0.085, top at +0.023,
             trunk hole 0.32 m across; four struts and two rims at radius 0.245 (outermost corner 0.262), top y 1.25

Triangles, counted by hand:
  hornbeam  742 / 180 / 44     limetree  749 / 180 / 44     (ceilings 760 / 182 / 45)
  treeguard 416 / 96           (480 / 110)
"""
from math import cos, sin, tau, sqrt, pi

BARK = ('stone', 'matte')
DOOR, WALL, TRIM, LIME = ('door', 'leaf'), ('wall', 'leaf'), ('trim', 'leaf'), ('accent', 'leaf')
IRON, RIMBRASS = (0x173436, 'metal'), (0x5E5230, 'metal')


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


def axis_at(pts, y):
    """The point on the centre line of a limb at height y."""
    for p, q in zip(pts, pts[1:]):
        if p[1] <= y <= q[1]:
            f = (y - p[1])/(q[1] - p[1])
            return (p[0] + (q[0] - p[0])*f, y, p[2] + (q[2] - p[2])*f)
    return (pts[-1][0], y, pts[-1][2])


def anchor(stems, c):
    """The nearest point to c on the axis of any stem, kept clear of the stem's foot and of its pointed tip."""
    best, far = None, 1e9
    for s in stems:
        p = axis_at(s, min(max(c[1], s[0][1] + 0.05), s[-1][1] - 0.12))
        d = dot(sub(p, c), sub(p, c))
        if d < far:
            best, far = p, d
    return best


def nearest(centres, c):
    return min(centres, key=lambda p: dot(sub(p, c), sub(p, c)))


def blob(a, c, r, n, pad, seed=0.0, crown='lit', tie=None):
    """One leaf mass at c with radii r = (x, up, z); the rim varies within +-12 percent. It rises 0.8 r-up above c
    and hangs 0.55 r-up below. crown: 'lit' trim top, 'dim' wall top, 'mix' half and half. tie: a point on a stem's
    axis or inside a neighbouring mass, to which the nearest rim vertex is carried."""
    rim, sh = [], []
    for k in range(n):
        t = seed + tau*k/n
        f = 1.0 + 0.12*sin(2.3*k + 5.0*seed)
        rim.append((c[0] + r[0]*f*cos(t), c[1], c[2] + r[2]*f*sin(t)))
        sh.append((c[0] + 0.62*r[0]*f*cos(t), c[1] + 0.45*r[1], c[2] + 0.62*r[2]*f*sin(t)))
    if tie:
        rim[min(range(n), key=lambda k: dot(sub(rim[k], tie), sub(rim[k], tie)))] = tie
    hi, lo = (c[0], c[1] + 0.8*r[1], c[2]), (c[0], c[1] - 0.55*r[1], c[2])
    lit = {'lit': TRIM, 'dim': WALL}.get(crown)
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


def handful(a, c, d, L, lim, key, n=3):
    """Sharply tipped little leaves springing from inside the mass at c: n three-sided spikes, the first along d and
    L long from c, the others splayed and shorter. No tip passes the radius lim or the height 7.00."""
    d = unit(d)
    side = cross(d, (0.0, 1.0, 0.0))
    side = unit(side) if dot(side, side) > 1e-6 else (1.0, 0.0, 0.0)
    for i in range(n):
        di = unit(add(d, side, (0.0, -0.45, 0.45)[i]))
        reach = L*(1.0 if i == 0 else 0.8)
        tip = add(c, di, reach)
        while sqrt(tip[0]**2 + tip[2]**2) > lim or tip[1] > 7.0 + 1e-6:
            reach *= 0.92
            tip = add(c, di, reach)
        b = add(c, di, 0.2*reach)
        u = cross(di, (0.0, 1.0, 0.0))
        u = unit(u) if dot(u, u) > 1e-6 else (1.0, 0.0, 0.0)
        v = cross(di, u)
        base = [add(add(b, u, 0.06*cos(tau*k/3)), v, 0.06*sin(tau*k/3)) for k in range(3)]
        for k in range(3):
            out(a, [base[k], base[(k + 1) % 3], tip], b, key)


def outward(c, lift=0.57):
    """Away from the trunk and up, from a mass at c."""
    h = sqrt(c[0]**2 + c[2]**2) or 1.0
    f = sqrt(1.0 - lift*lift)
    return (c[0]/h*f, lift, c[2]/h*f)


def polar(off, y, ang):
    return (off*cos(ang), y, off*sin(ang))


def tree(a, lod, trunk, stems, pads, tufts, sprigs, lim):
    """pads / tufts: (centre, radius, up-radius, crown). sprigs: ('pad' | 'tuft', index, direction or None for
    outward, reach beyond the radius, key)."""
    limb(a, trunk, 6 if lod == 0 else 3)
    for s in stems:
        limb(a, s, 4 if lod == 0 else 3)
    n = (6, 5, 4)[lod]
    for i, (c, r, ry, crown) in enumerate(pads):
        blob(a, c, (r, ry, r), n, lod == 0, seed=0.7*i, crown=crown, tie=anchor(stems, c) if stems else None)
    centres = [p[0] for p in pads]
    for i, (c, r, ry, crown) in enumerate(tufts):
        blob(a, c, (r, ry, r), 5, False, seed=1.1*i, crown=crown, tie=nearest([nearest(centres, c), anchor(stems, c)], c))   # whichever is closer
    for kind, i, d, L, key in sprigs:
        c, r = (pads if kind == 'pad' else tufts)[i][:2]
        handful(a, c, d or outward(c), L if d else r + L, lim, key, 3 if lod == 0 else 1)


# ----------------------------------------------------------------------------
# hornbeam
# ----------------------------------------------------------------------------
H_TRUNK = [(0.0, -0.32, 0.0, 0.085), (0.0, 2.0, 0.0, 0.075), (0.03, 2.95, 0.0, 0.06)]
H_STEMS = ([(0.03, 2.95, 0.0, 0.05), (0.28, 4.0, 0.10, 0.04), (0.30, 5.2, 0.12, 0.03), (0.15, 6.3, 0.05, 0.0)],
           [(0.03, 2.95, 0.0, 0.05), (-0.22, 4.0, 0.18, 0.04), (-0.28, 5.3, 0.10, 0.03), (-0.10, 6.5, 0.0, 0.0)],
           [(0.03, 2.95, 0.0, 0.05), (0.0, 4.0, -0.28, 0.04), (0.05, 5.2, -0.30, 0.03), (0.0, 6.1, -0.12, 0.0)])
#          y     bearing (degrees)   offset  radius
H_TIERS = ((3.30, 20, 0.35, 0.60), (3.85, 110, 0.38, 0.62), (4.40, 50, 0.36, 0.64), (4.95, 140, 0.34, 0.62), (5.50, 70, 0.30, 0.58),
           (6.00, 170, 0.24, 0.50))


def hornbeam(a, lod):
    lim = 1.15
    if lod == 2:
        limb(a, [(0.0, -0.32, 0.0, 0.085), (0.0, 6.6, 0.0, 0.0)], 3)                               # [3]
        tiers = (((0.08, 3.6, 0.05), 0.85, 0.9), ((-0.08, 4.6, -0.04), 0.92, 0.9), ((0.06, 5.6, 0.06), 0.85, 0.9), ((0.0, 6.45, 0.0), 0.55, 0.5625))
        for i, (c, r, ry) in enumerate(tiers):
            blob(a, c, (r, ry, r), 4, False, seed=0.8*i, crown='lit' if i >= 2 else 'mix')        # [32]
        handful(a, tiers[3][0], (0.0, 1.0, 0.0), 0.55, lim, LIME, 1)                              # [9] three tips
        handful(a, tiers[1][0], outward((1.0, 0.0, 0.3)), 1.2, lim, TRIM, 1)
        handful(a, tiers[2][0], outward((-0.6, 0.0, -1.0)), 1.1, lim, TRIM, 1)
        return
    pads = []
    for y, deg, off, r in H_TIERS:                                                                # two pads a tier, set off-centre
        for half in (0, 1):
            pads.append((polar(off, y + 0.12*half, (deg + 180*half)*pi/180), r*(1.0 if lod == 0 else 1.05), 0.75*r, 'mix' if y < 5.4 else 'lit'))
    top = ((0.02, 6.64, 0.0), 0.30, 0.35, 'lit')
    if lod == 0:
        pads += [((0.08, 6.42, 0.0), 0.42, 0.40, 'lit'), top]                                     # 14 pads [336]
        tufts = []
        for k in range(16):                                                                       # smaller masses out in front [160]
            t = k/15.0
            r = 0.34 - 0.08*t
            tufts.append((polar(0.70*(1.0 - 0.75*t*t), 3.25 + 3.3*t, 0.9 + 2.4*k), r, 0.6*r, ('lit', 'mix', 'dim')[k % 3]))
        sprigs = [('tuft', k, None, 0.20, TRIM if k < 12 else LIME) for k in (0, 2, 3, 5, 6, 8, 9, 11, 12, 14, 15)]
        sprigs += [('pad', i, None, 0.20, TRIM) for i in (1, 4, 7, 9, 11)]
        sprigs += [('pad', 13, (0.0, 1.0, 0.0), 0.36, LIME), ('pad', 12, (0.5, 1.0, 0.3), 0.50, LIME)]   # 18 handfuls [162]
    else:
        pads = pads[:10] + [((0.0, 6.10, 0.0), 0.52, 0.45, 'lit'), top]                           # 12 masses [120]
        tufts = []
        sprigs = [('pad', i, None, 0.20, TRIM) for i in (0, 2, 4, 6, 8, 9)] + [('pad', 11, (0.0, 1.0, 0.0), 0.36, LIME)]   # [21]
    stems = H_STEMS if lod == 0 else tuple([s[0], s[2], s[3]] for s in H_STEMS)                   # bark [84 / 39]
    tree(a, lod, H_TRUNK if lod == 0 else [H_TRUNK[0], H_TRUNK[1], H_TRUNK[2]], stems, pads, tufts, sprigs, lim)


# ----------------------------------------------------------------------------
# limetree
# ----------------------------------------------------------------------------
L_TRUNK = [(0.0, -0.32, 0.0, 0.085), (0.0, 2.0, 0.0, 0.075), (0.04, 3.5, 0.0, 0.065)]
L_BOUGHS = ([(0.04, 3.5, 0.0, 0.05), (0.45, 4.5, 0.15, 0.04), (0.85, 5.4, 0.25, 0.03), (0.95, 6.1, 0.20, 0.0)],
            [(0.04, 3.5, 0.0, 0.05), (-0.40, 4.5, 0.25, 0.04), (-0.80, 5.3, 0.45, 0.03), (-0.85, 6.0, 0.40, 0.0)],
            [(0.04, 3.5, 0.0, 0.05), (-0.15, 4.5, -0.45, 0.04), (-0.35, 5.4, -0.85, 0.03), (-0.30, 6.2, -0.80, 0.0)],
            [(0.04, 3.5, 0.0, 0.05), (0.10, 4.6, -0.05, 0.045), (0.12, 5.6, 0.0, 0.035), (0.05, 6.5, 0.0, 0.0)])


def limetree(a, lod):
    lim = 1.66
    if lod == 2:
        limb(a, [(0.0, -0.32, 0.0, 0.085), (0.05, 6.4, 0.0, 0.0)], 3)                              # [3]
        masses = (((0.10, 4.85, 0.0), 0.80, 0.70), ((0.05, 5.6, 0.0), 1.42, 1.0), ((-0.2, 5.9, 0.3), 1.10, 0.9), ((0.0, 6.3, 0.0), 0.95, 0.75))
        for i, (c, r, ry) in enumerate(masses):
            blob(a, c, (r, ry, r), 4, False, seed=0.6*i, crown='lit' if i >= 2 else 'mix')        # [32]
        handful(a, masses[3][0], (0.0, 1.0, 0.0), 0.70, lim, LIME, 1)                             # [9] three tips
        handful(a, masses[1][0], outward((1.0, 0.0, 0.5)), 1.75, lim, TRIM, 1)
        handful(a, masses[1][0], outward((-0.7, 0.0, -1.0)), 1.75, lim, TRIM, 1)
        return
    D = pi/180
    r0 = 0.68 if lod == 0 else 0.70
    pads = [(polar(0.85, 5.5 + 0.1*(k % 2), (10 + 72*k)*D), r0, 0.6*r0, 'mix') for k in range(5)]   # the widest ring of the crown
    pads += [(polar(0.50, 6.15, (40 + 90*k)*D), 0.62, 0.40, 'lit') for k in range(4)]
    pads += [((0.10, 6.62, 0.0), 0.55, 0.42, 'lit')]
    low = [(polar(0.55, 4.85, ang*D), 0.55, 0.33, 'dim') for ang in (60, 180, 300)]              # their feet are at y 4.67
    if lod == 0:
        pads += low                                                                               # 13 pads [312]
        tufts = [(polar(0.22, 3.95, 0.5), 0.30, 0.18, 'dim'), (polar(0.30, 4.25, 2.6), 0.32, 0.19, 'mix'), (polar(0.34, 4.50, 4.7), 0.34, 0.20, 'mix')]
        tufts += [(polar(1.13, 5.15 + 0.25*(k % 3), 0.63 + tau*k/9), 0.36, 0.22, ('lit', 'mix')[k % 2]) for k in range(9)]
        tufts += [(polar(0.68, 6.35 + 0.1*(k % 2), 0.3 + tau*k/6), 0.34, 0.20, 'lit') for k in range(6)]   # 18 tufts [180]
        sprigs = [('tuft', 3 + k, None, 0.20, TRIM) for k in range(9)] + [('tuft', 12 + k, None, 0.20, LIME) for k in (0, 2, 3, 5)]
        sprigs += [('pad', 0, None, 0.20, TRIM), ('pad', 2, None, 0.20, TRIM)]
        sprigs += [('pad', 9, (0.0, 1.0, 0.0), 0.38, LIME), ('pad', 9, (-0.5, 1.0, 0.4), 0.60, LIME)]     # 17 handfuls [153]
    else:
        pads += low[:2]                                                                           # 12 masses [120]
        tufts = []
        sprigs = [('pad', 0, None, 0.20, TRIM), ('pad', 2, None, 0.20, TRIM), ('pad', 3, None, 0.20, TRIM),
                  ('pad', 9, (0.0, 1.0, 0.0), 0.38, LIME)]                                        # [12]
    boughs = L_BOUGHS if lod == 0 else tuple([s[0], s[2], s[3]] for s in L_BOUGHS)                # bark [104 / 48]
    tree(a, lod, L_TRUNK, boughs, pads, tufts, sprigs, lim)


# ----------------------------------------------------------------------------
# treeguard
# ----------------------------------------------------------------------------
def hoop(a, n, prof, keys, phase=0.0):
    """Ring about the vertical axis. prof is the closed cross-section [(radius, y)]; keys gives one key per edge of
    it, None to leave that edge open. 2 triangles per drawn edge per segment."""
    m = len(prof)
    mr, my = sum(p[0] for p in prof)/m, sum(p[1] for p in prof)/m
    for k in range(n):
        t0, t1 = phase + tau*k/n, phase + tau*(k + 1)/n
        tm = (t0 + t1)/2
        ref = (mr*cos(tm), my, mr*sin(tm))
        for e in range(m):
            if keys[e] is None:
                continue
            (r0, y0), (r1, y1) = prof[e], prof[(e + 1) % m]
            out(a, [(r0*cos(t0), y0, r0*sin(t0)), (r0*cos(t1), y0, r0*sin(t1)), (r1*cos(t1), y1, r1*sin(t1)), (r1*cos(t0), y1, r1*sin(t0))], ref, keys[e])


def square(h, y):
    """Eight points round a square of half-side h: corners and the middles of the sides, at bearings 0, 45, 90..."""
    return [(h*x, y, h*z) for x, z in ((1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1))]


def treeguard(a, lod):
    R = 0.245
    posts = [(R*cos(pi/4 + pi/2*k), R*sin(pi/4 + pi/2*k)) for k in range(4)]
    outer_lo, outer = square(0.505, -0.085), square(0.505, 0.023)
    for k in range(1, 8, 2):                                                                      # [8] the edging, corner to corner
        out(a, [outer_lo[k], outer_lo[(k + 2) % 8], outer[(k + 2) % 8], outer[k]], (0.0, 0.0, 0.0), IRON)
    if lod == 1:
        ring = [(0.16*cos(tau*k/8), 0.023, 0.16*sin(tau*k/8)) for k in range(8)]
        for k in range(8):                                                                        # [16] the grating as one plate
            out(a, [outer[k], outer[(k + 1) % 8], ring[(k + 1) % 8], ring[k]], (0.0, -1.0, 0.0), IRON)
        for x, z in posts:
            a.tube((x, 0.0, z), (x, 1.25, z), 0.014, IRON[0], 'metal', sides=3, cap=False)        # [24]
        hoop(a, 8, [(R + 0.012, 1.18), (R + 0.012, 1.22), (R - 0.012, 1.22), (R - 0.012, 1.18)], [RIMBRASS, None, RIMBRASS, None], phase=pi/4)   # [32]
        hoop(a, 8, [(R + 0.012, 0.40), (R + 0.012, 0.44), (R - 0.012, 0.44), (R - 0.012, 0.40)], [RIMBRASS, None, None, None], phase=pi/4)       # [16]
        return
    inner_lo, inner = square(0.445, 0.005), square(0.445, 0.023)
    for k in range(1, 8, 2):
        j = (k + 2) % 8
        out(a, [outer[k], outer[j], inner[j], inner[k]], (0.0, -1.0, 0.0), IRON)                  # [8] frame, top
        out(a, [inner_lo[k], inner_lo[j], inner[j], inner[k]], cen([outer[k], outer[j]]), IRON)   # [8] frame, inside
    collar = [(0.20*cos(tau*k/8), 0.005, 0.20*sin(tau*k/8)) for k in range(8)]
    for k in range(8):                                                                            # [16] the dark bed under the bars
        out(a, [inner_lo[k], inner_lo[(k + 1) % 8], collar[(k + 1) % 8], collar[k]], (0.0, -1.0, 0.0), (0x0C1F21, 'matte'))
    hoop(a, 8, [(0.20, 0.005), (0.20, 0.023), (0.16, 0.023), (0.16, -0.085)], [IRON, IRON, IRON, None])   # [48] collar round the trunk hole
    for k in range(16):                                                                           # [96] sixteen radial bars
        t = tau*k/16
        c, s = cos(t), sin(t)
        r1 = 0.445/max(abs(c), abs(s))
        P = lambda r, w, y: (r*c - w*s, y, r*s + w*c)
        mid = P((0.20 + r1)/2, 0.0, 0.0)
        out(a, [P(0.20, -0.012, 0.023), P(r1, -0.012, 0.023), P(r1, 0.012, 0.023), P(0.20, 0.012, 0.023)], mid, IRON)
        for w in (-0.012, 0.012):
            out(a, [P(0.20, w, 0.005), P(r1, w, 0.005), P(r1, w, 0.023), P(0.20, w, 0.023)], mid, IRON)
    for x, z in posts:                                                                            # [40] four struts, standing on the diagonal bars
        c = (x, 0.6, z)
        for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = [(x + 0.012*(dx + dz*sg), y, z + 0.012*(dz + dx*sg)) for sg, y in ((-1, 0.0), (1, 0.0), (1, 1.25), (-1, 1.25))]
            out(a, p, c, IRON)
        out(a, [(x - 0.012, 1.25, z - 0.012), (x + 0.012, 1.25, z - 0.012), (x + 0.012, 1.25, z + 0.012), (x - 0.012, 1.25, z + 0.012)], c, IRON)
    for y in (0.42, 1.20):                                                                        # [192] two blackened brass rims
        hoop(a, 12, [(R + 0.012, y - 0.012), (R + 0.012, y + 0.012), (R - 0.012, y + 0.012), (R - 0.012, y - 0.012)], [RIMBRASS]*4)


def create(a):
    for name, fn, lods in (('hornbeam', hornbeam, (0, 1, 2)), ('limetree', limetree, (0, 1, 2)), ('treeguard', treeguard, (0, 1))):
        for lod in lods:
            a.asset(name, lod)
            fn(a, lod)
