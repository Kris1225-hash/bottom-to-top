"""Bottom to Top · group 35 · Atlantic gardens: cordyline, agapanthus, harakeke. One part 'body' each; ground at y 0.

Every leaf is a folded blade drawn on both faces. Triangle counts are exact by construction:
cordyline   1132 / 302 / 82   forked cabbage tree, bark foot to y -0.41, top y 5.2, leaning away from a +Z wind
agapanthus   438 / 90         five (three) umbels on bare stems to y 1.06 over a star of ribbon leaves, root to -0.15
harakeke     252 / 62         three wind-blown fans of flax, about 1.84 wide, blades to 1.3 and two flower stalks to 1.47
"""
from math import cos, sin, tau, sqrt, radians

SAGE, OLIVE, TIP, DARK = 0x73945E, 0x466F49, 0x9EB16A, 0x334B36
BARK, BARK_D, STRAW, STRAW_D, CREAM = 0xC79A73, 0xA67B5B, 0xB89A62, 0x8C6E45, 0xE9E0C2
BLUE, BLUE_L, RUSSET, FLAME = 0x6478B6, 0x8D9ED5, 0x8A5A3A, 0xC9482B
Y = (0.0, 1.0, 0.0)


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


def rng(seed):
    state = [seed * 7919 + 17]

    def f():
        state[0] = (state[0] * 1103515245 + 12345) & 0x7fffffff
        return state[0] / 0x7fffffff
    return f


def out(a, pts, c, col, mat='leaf'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))
    a.face(list(pts) if dot(n, sub(m, c)) > 0 else list(pts[::-1]), col, mat)


def both(a, pts, col):
    """One thin leaf triangle, drawn on both faces."""
    a.face(list(pts), col, 'leaf')
    a.face(list(pts[::-1]), col, 'leaf')


def leaf(a, b, t, w, fold, arch, c0, c1, side=None, fine=True):
    """Folded blade from base b to tip t. The midrib rises by arch at 45% of its length and both edges lift by fold,
    so the blade is a shallow V. fine: 8 triangles with a second colour towards the tip; otherwise 4."""
    d = sub(t, b)
    if side is None:
        s = cross(d, Y)
        side = s if dot(s, s) > 0.0025*dot(d, d) else cross(d, (1.0, 0.0, 0.0))
    s = unit(side)
    n = unit(cross(s, d))
    k = add(add(b, d, 0.45), n, arch)
    l, r = add(add(k, s, w/2), n, fold), add(add(k, s, -w/2), n, fold)
    if fine:
        both(a, (b, l, k), c0)
        both(a, (b, k, r), c0)
        both(a, (k, l, t), c1)
        both(a, (k, t, r), c1)
    else:
        both(a, (b, l, t), c0)
        both(a, (b, t, r), c1)


def limb(a, path, sides, col, mat='matte'):
    """Round tapering limb through [(point, radius)], no end caps: 2 * sides triangles per segment."""
    rings = []
    for i, (p, r) in enumerate(path):
        t = unit(sub(path[min(i + 1, len(path) - 1)][0], path[max(i - 1, 0)][0]))
        u = cross(t, (1.0, 0.0, 0.0))
        u = unit(u if dot(u, u) > 0.01 else cross(t, (0.0, 0.0, 1.0)))
        v = cross(t, u)
        rings.append([add(add(p, u, r*cos(tau*k/sides)), v, r*sin(tau*k/sides)) for k in range(sides)])
    for i in range(len(path) - 1):
        m = add(path[i][0], sub(path[i + 1][0], path[i][0]), 0.5)
        for k in range(sides):
            j = (k + 1) % sides
            q = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
            nrm = cross(sub(q[1], q[0]), sub(q[2], q[0]))
            c = tuple(sum(p[x] for p in q)/4 for x in range(3))
            a.face(q if dot(nrm, sub(c, m)) > 0 else q[::-1], col, mat)


# ----------------------------------------------------------------------------
# cordyline
# ----------------------------------------------------------------------------
FORK = (0.0, 2.3, -0.30)
HEADS = (((-0.25, 3.2, -0.55), (-0.35, 4.25, -0.80)),       # elbow, crown: the tall leader
         ((0.55, 3.0, -0.25), (0.95, 3.75, -0.35)),         # the right-hand head
         ((-0.10, 2.9, -0.90), (0.15, 3.35, -1.45)))        # the low leeward head


def crown(a, c, count, fine_every, seed, wide, far=False):
    """Head of stiff pointed leaves sprayed round c, biased up and away from the +Z wind."""
    rnd = rng(seed)
    for i in range(count):
        t = i / max(count - 1, 1)
        el, az = -0.35 + 1.75*t, i*2.39996 + seed
        d = unit((cos(el)*cos(az), sin(el), cos(el)*sin(az) - 0.25))
        ln = 1.15 - 0.25*t + 0.08*(rnd() - 0.5)
        ln = min(ln, 0.87 / max(d[1], 0.01)) if d[1] > 0.5 else ln                              # keeps the top of the tree at 5.2
        b = add(c, d, 0.08)
        fine = (not far) and fine_every and i % 9 in (0, 2, 4, 6)
        tip = add(add(b, d, ln), Y, -0.10*ln if fine else -0.04*ln)
        c0 = (DARK, OLIVE, OLIVE)[i % 3]
        c1 = (SAGE, TIP, SAGE, OLIVE)[i % 4]
        leaf(a, b, tip, wide, wide*0.2, 0.10*ln if fine else 0.04*ln, c0, c1, fine=fine)


def cordyline(a, lod):
    near, far = lod == 0, lod == 2
    # apricot trunk, bent to leeward, then three uneven limbs
    if far:
        limb(a, [((0.0, -0.41, 0.0), 0.24), ((0.0, 1.2, -0.10), 0.15), (FORK, 0.13)], 3, BARK)
    else:
        limb(a, [((0.0, -0.41, 0.0), 0.25), ((0.0, 0.0, 0.0), 0.20), ((0.03, 0.9, -0.06), 0.15), ((0.0, 1.9, -0.22), 0.13), (FORK, 0.14)],
             6 if near else 4, BARK)
    for h, (elbow, top) in enumerate(HEADS):
        if near:
            limb(a, [(FORK, 0.11), (elbow, 0.085), (top, 0.075)], 5, BARK_D)
        else:
            limb(a, [(FORK, 0.10), (top, 0.075)], 3, BARK_D)
        if far:
            crown(a, top, (5, 4, 4)[h], False, 3 + h, 0.42, far=True)
            continue
        crown(a, top, 54 if near else 19, near, 3 + h, 0.10 if near else 0.20)
        for k in range(6 if near else 2):                                                      # dead straw skirt hanging under the head
            az = tau*k/(6 if near else 2) + h
            d = unit((0.45*cos(az), -0.9, 0.45*sin(az) - 0.12))
            b = add(top, Y, -0.10)
            leaf(a, b, add(b, d, 0.62), 0.12 if near else 0.22, 0.02, 0.03, STRAW_D, STRAW, fine=False)
    if near:                                                                                   # one pale blossom spike on the leader
        c = HEADS[0][1]
        limb(a, [(add(c, (0.0, 0.2, 0.0)), 0.03), (add(c, (0.08, 0.62, -0.16)), 0.075), (add(c, (0.15, 0.95, -0.30)), 0.012)], 4, CREAM)


# ----------------------------------------------------------------------------
# agapanthus
# ----------------------------------------------------------------------------
UMBELS = ((0.05, 0.94, 0.02), (-0.24, 0.84, 0.12), (0.22, 0.88, -0.16), (0.12, 0.76, 0.27), (-0.14, 0.90, -0.25))


def agapanthus(a, lod):
    near = lod == 0
    rnd = rng(11)
    # star of arching ribbon leaves
    n = 16 if near else 12
    for i in range(n):
        az = tau*i/n + 0.3*(rnd() - 0.5)
        reach, rise = 0.46 + 0.10*rnd(), 0.06 + 0.12*rnd()
        b = (0.04*cos(az), -0.15, 0.04*sin(az))
        t = (reach*cos(az), rise, reach*sin(az))
        leaf(a, b, t, 0.055 if near else 0.085, 0.012, 0.16, (DARK, OLIVE)[i % 2], (SAGE, TIP, SAGE)[i % 3], fine=near)
    # bare stems, each carrying a round umbel
    for u, c in enumerate(UMBELS if near else UMBELS[:3]):
        limb(a, [((c[0]*0.15, -0.15, c[2]*0.15), 0.014), (c, 0.010)], 3, OLIVE)
        r = 0.065
        if near:                                                                               # faceted ball: 24 triangles
            ring = lambda y, rr: [(c[0] + rr*cos(tau*k/6), c[1] + y, c[2] + rr*sin(tau*k/6)) for k in range(6)]
            lo, hi = ring(-0.03, r), ring(0.035, r)
            bot, top = add(c, Y, -0.075), add(c, Y, 0.08)
            for k in range(6):
                j = (k + 1) % 6
                out(a, [bot, lo[j], lo[k]], c, BLUE)
                out(a, [lo[k], lo[j], hi[j], hi[k]], c, BLUE)
                out(a, [hi[k], hi[j], top], c, BLUE_L)
            for k in range(16):                                                                # florets standing out all round
                el, az = -0.5 + 1.9*(k/15), k*2.39996 + u
                d = (cos(el)*cos(az), sin(el), cos(el)*sin(az))
                s = unit(cross(d, Y) if abs(d[1]) < 0.95 else (1.0, 0.0, 0.0))
                p = add(c, d, r*0.75)
                both(a, (add(p, s, 0.022), add(p, s, -0.022), add(c, d, r + 0.055)), (BLUE_L, BLUE, BLUE_L, 0x7C8DC6)[k % 4])
        else:                                                                                  # octahedron: 8 triangles
            e = 0.10
            eq = [add(c, (e, 0.0, 0.0)), add(c, (0.0, 0.0, e)), add(c, (-e, 0.0, 0.0)), add(c, (0.0, 0.0, -e))]
            for k in range(4):
                j = (k + 1) % 4
                out(a, [add(c, Y, -e), eq[j], eq[k]], c, BLUE)
                out(a, [eq[k], eq[j], add(c, Y, e)], c, BLUE_L)


# ----------------------------------------------------------------------------
# harakeke
# ----------------------------------------------------------------------------
def harakeke(a, lod):
    near = lod == 0
    rnd = rng(23)
    fans = ((0.0, 9), (62.0, 9), (-55.0, 8)) if near else ((0.0, 5), (62.0, 5), (-55.0, 4))
    for f, (yaw, count) in enumerate(fans):
        h = (cos(radians(yaw)), 0.0, sin(radians(yaw)))
        for i in range(count):
            tilt = radians(-46 + 92*i/(count - 1)) + 0.06*(rnd() - 0.5)
            d = add((h[0]*sin(tilt), 0.0, h[2]*sin(tilt)), Y, cos(tilt))
            s = add((h[0]*cos(tilt), 0.0, h[2]*cos(tilt)), Y, -sin(tilt))                      # blade lies in the plane of its fan
            if cross(s, d)[2] > 0:
                s = (-s[0], -s[1], -s[2])                                                      # so every blade arches to leeward
            ln = 1.28 + 0.16*rnd() - 0.20*abs(sin(tilt))
            b = (h[0]*0.10*sin(tilt) + 0.05*(f - 1), -0.16, h[2]*0.10*sin(tilt))
            t = add(add(b, d, ln), (0.0, -0.06, -0.24))
            c0 = (DARK, OLIVE, 0x55693F)[(i + f) % 3]
            c1 = RUSSET if (i + 2*f) % 5 == 0 else (SAGE, 0x6B7F48, TIP)[i % 3]
            leaf(a, b, t, 0.11 if near else 0.16, 0.022, 0.07, c0, c1, side=s, fine=near)
    # flower stalks standing clear of the blades
    if near:
        for sx in (1, -1):
            path = [((0.03*sx, -0.16, 0.0), 0.022), ((0.10*sx, 0.80, -0.10), 0.017), ((0.22*sx, 1.47, -0.30), 0.010)]
            limb(a, path, 3, 0x5A3E32)
            for k in range(5):                                                                 # orange-red blossoms up the top of the stalk
                p = add(path[1][0], sub(path[2][0], path[1][0]), 0.30 + 0.16*k)
                o = sx if k % 2 == 0 else -sx
                both(a, (p, add(p, (0.11*o, 0.05, 0.02)), add(p, (0.05*o, 0.13, -0.02))), FLAME)
    else:
        limb(a, [((0.03, -0.16, 0.0), 0.022), ((0.22, 1.47, -0.30), 0.012)], 3, 0x5A3E32)


def create(a):
    for name, build, lods in (('cordyline', cordyline, (0, 1, 2)), ('agapanthus', agapanthus, (0, 1)), ('harakeke', harakeke, (0, 1))):
        for lod in lods:
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
