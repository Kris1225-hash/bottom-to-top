"""Bottom to Top · group 36 · Cornish high streets: fruitwindow, sunblind, pearsign. One part 'body' each, two levels.

Shared frame: wall face z = 0, +Z towards the pavement, display centred on x = 0, pavement y = 0. Nothing is offset.

fruitwindow  canted bay, x +-2.18 (4.36 wide), y 0..2.637, z 0.025..0.53; open display aperture y 0.67..2.40 with a
             transom at 1.82..1.88; opaque backdrop at z 0.025; stock stands between z 0.03 and 0.43
sunblind     x +-2.29 (4.58 wide); roller on the wall at y 2.745 (top 2.79); canvas cambered out to a front bar at
             (y 2.368, z 1.57); valance down to y 2.185; stays at x +-2.25 from y 2.30 on the wall; lowest solid y 2.185
pearsign     faces +-X, |x| <= 0.085; bracket from the wall out to z 1.32, y 3.30..3.95; board y 2.55..3.65, z 0.36..1.24
"""
from math import cos, sin, tau, pi, sqrt

GREEN, GREEN_D, CREAM, BRASS, WOOD, WICKER = ('door', 'paint'), (0x123B35, 'paint'), ('trim', 'paint'), (0xC9A24A, 'metal'), (0x9A6B43, 'matte'), (0xB58A52, 'matte')
ORANGE, APPLE, LEMON, RED, IRON = 0xF08A24, 0x8DB14A, 0xF2D04A, 0xC0392B, (0x1D232B, 'metal')
X, Y, Z = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)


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
    return tuple(sum(p[i] for p in pts) / len(pts) for i in range(3))


def out(a, pts, c, col, mat='matte'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def cap(a, pts, inside, key):
    for i in range(1, len(pts) - 1):
        out(a, [pts[0], pts[i], pts[i + 1]], inside, *key)


def box(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents; skip any of the faces x (x0), X (x1), y, Y, z, Z."""
    c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    f = {'x': [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], 'X': [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
         'y': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], 'Y': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         'z': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], 'Z': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
    for k, pts in f.items():
        if k not in skip:
            out(a, pts, c, *key)


def bar(a, p0, p1, side, up, w, h, key):
    """Raised strip from p0 to p1 lying on a surface: w wide along side, standing h along up. No underside."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]], [q[0], q[1], t[1], t[0]], [q[3], q[2], t[2], t[3]]):
        out(a, f, c, *key)


def frame(a, pts, up, w, h, key):
    """Raised moulding round a four-sided panel; alternate strips run through so the corners butt, never overlap."""
    for k in range(4):
        p, q = pts[k], pts[(k + 1) % 4]
        e = unit(sub(q, p))
        ext = w/2 if k % 2 == 0 else -w/2
        bar(a, add(p, e, -ext), add(q, e, ext), cross(up, e), up, w, h, key)


def turn(a, cx, cz, prof, n, tones, caps=(None, None), ref=None):
    """Body of revolution about a vertical axis through (cx, cz). prof is [(y, r)]; r = 0 closes to a point.
    Faces look away from the axis, or away from ref when one is given (for the inside of a bowl)."""
    def ring(y, r):
        return [(cx + r*cos(tau*k/n), y, cz + r*sin(tau*k/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q, c = ring(y0, r0), ring(y1, r1), ref or (cx, (y0 + y1)/2, cz)
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    for idx, key in ((0, caps[0]), (-1, caps[1])):
        if key:
            y, r = prof[idx]
            cap(a, ring(y, r), (cx, prof[1][0] if idx == 0 else prof[-2][0], cz), key)


def arc(a, c, u, v, R, r, segs, sides, key, t0=0.0, t1=tau):
    """Round-section ring or part ring in the plane of u and v (unit, perpendicular), centred on c."""
    w = cross(u, v)

    def station(t):
        d = tuple(u[i]*cos(t) + v[i]*sin(t) for i in range(3))
        m = tuple(c[i] + d[i]*R for i in range(3))
        return m, [tuple(m[i] + d[i]*r*cos(tau*k/sides) + w[i]*r*sin(tau*k/sides) for i in range(3)) for k in range(sides)]
    for s in range(segs):
        m0, p = station(t0 + (t1 - t0)*s/segs)
        m1, q = station(t0 + (t1 - t0)*(s + 1)/segs)
        mid = tuple((m0[i] + m1[i])/2 for i in range(3))
        for k in range(sides):
            j = (k + 1) % sides
            out(a, [p[k], p[j], q[j], q[k]], mid, *key)


def octa(a, c, r, col):
    """One piece of fruit: 8 facets."""
    eq = [add(c, (r, 0.0, 0.0)), add(c, (0.0, 0.0, r)), add(c, (-r, 0.0, 0.0)), add(c, (0.0, 0.0, -r))]
    for k in range(4):
        j = (k + 1) % 4
        out(a, [add(c, Y, -r), eq[k], eq[j]], c, col, 'paint')
        out(a, [eq[k], eq[j], add(c, Y, r*0.95)], c, col, 'paint')


# ----------------------------------------------------------------------------
# fruitwindow
# ----------------------------------------------------------------------------
def plan(o):
    """Canted bay in plan as (x, z), wall return to wall return, pushed out by o for mouldings."""
    return [(-2.15 - o, 0.025), (-2.15 - o, 0.06), (-1.75 - 0.4*o, 0.50 + o), (1.75 + 0.4*o, 0.50 + o), (2.15 + o, 0.06), (2.15 + o, 0.025)]


def band(a, y0, y1, o, key, top=None, bottom=None):
    pl = plan(o)
    ref = (0.0, (y0 + y1)/2, 0.2)
    for i in range(5):
        (xa, za), (xb, zb) = pl[i], pl[i + 1]
        out(a, [(xa, y0, za), (xb, y0, zb), (xb, y1, zb), (xa, y1, za)], ref, *key)
    if top:
        cap(a, [(x, y1, z) for x, z in pl], (0.0, y1 - 1.0, 0.2), top)
    if bottom:
        cap(a, [(x, y0, z) for x, z in pl], (0.0, y0 + 1.0, 0.2), bottom)


def ball(a, c, r, col, col2, rot=0.0, tall=0.92):
    """Rounder fruit, 16 facets: two rings of four between the poles; col2 warms two flanks and the crown.
    tall stretches the top pole (1.5 makes a pear)."""
    lo = [(c[0] + 0.86*r*cos(rot + tau*k/4), c[1] - 0.45*r, c[2] + 0.86*r*sin(rot + tau*k/4)) for k in range(4)]
    hi = [(c[0] + 0.86*r*cos(rot + tau*k/4), c[1] + 0.42*r, c[2] + 0.86*r*sin(rot + tau*k/4)) for k in range(4)]
    bot, top = add(c, Y, -r), add(c, Y, r*tall)
    for k in range(4):
        j = (k + 1) % 4
        warm = col2 if k < 2 else col
        out(a, [bot, lo[k], lo[j]], c, col, 'paint')
        out(a, [lo[k], lo[j], hi[j], hi[k]], c, warm, 'paint')
        out(a, [hi[k], hi[j], top], c, col2 if k % 2 == 0 else warm, 'paint')


def leaves(a, p, ang):
    """A pair of small dark leaves at p, each drawn on both faces."""
    for s in (1, -1):
        d = (s*cos(ang), 0.0, s*sin(ang))
        q = [p, add(add(p, d, 0.055), Y, 0.028), add(add(add(p, d, 0.03), (-d[2], 0.0, d[0]), 0.022), Y, 0.004)]
        a.face(q, 0x2F5A3A, 'leaf')
        a.face(q[::-1], 0x2F5A3A, 'leaf')


def basket(a, cx, cz, y, r, col, col2, near, v=0):
    """Wicker basket heaped in three uneven layers; v varies the pile from basket to basket."""
    turn(a, cx, cz, [(y, r*0.72), (y + 0.11, r)], 8 if near else 6, [WICKER])
    if not near:
        turn(a, cx, cz, [(y + 0.10, r*0.92), (y + 0.21, 0.0)], 6, [(col, 'paint')])
        return
    fr = r*0.30
    for k in range(5):                                                                         # lower ring, mostly hidden
        t = tau*k/5 + 0.7*v
        octa(a, (cx + r*0.58*cos(t), y + 0.112 + 0.006*((k + v) % 3), cz + r*0.58*sin(t)), fr*(0.92 + 0.07*((k + v) % 3)), col)
    for k in range(3):                                                                         # middle three
        t = tau*k/3 + 0.5 + 1.1*v
        rr = fr*(1.0, 1.12, 0.94)[(k + v) % 3]
        ball(a, (cx + r*0.33*cos(t), y + 0.168 + 0.012*((k + v) % 2), cz + r*0.33*sin(t)), rr, col, col2, rot=0.6*k + v)
    ax, az = cx + r*0.10*cos(2.1*v), cz + r*0.10*sin(2.1*v)                                     # one big fruit on top, off centre
    ar = fr*(1.22 + 0.06*(v % 2))
    ball(a, (ax, y + 0.232 + 0.008*(v % 3), az), ar, col, col2, rot=0.4 + 0.9*v)
    leaves(a, (ax, y + 0.232 + 0.008*(v % 3) + ar*0.9, az), 0.5 + 1.3*v)
    t = 0.5 + 1.1*v
    leaves(a, (cx + r*0.33*cos(t), y + 0.168 + fr*0.95, cz + r*0.33*sin(t)), 2.0 + v)


def fruitwindow(a, lod):
    near = lod == 0
    INKG = (0x1A2622, 'matte')
    # carcass from the pavement up: plinth, dark stallriser, cream sill, then head, cornice and lead capping
    band(a, 0.0, 0.10, 0.03, INKG, top=INKG)
    band(a, 0.10, 0.61, 0.0, GREEN_D)
    band(a, 0.61, 0.67, 0.03, CREAM, top=CREAM, bottom=CREAM)                                    # the sill top is the display deck
    band(a, 2.40, 2.52, 0.0, GREEN, bottom=CREAM)                                               # cream ceiling
    band(a, 2.52, 2.60, 0.03, CREAM, top=CREAM, bottom=CREAM)
    band(a, 2.60, 2.637, 0.0, (0x647880, 'metal'), top=(0x647880, 'metal'))
    # opaque backdrop near the wall; every piece of stock stays in front of it
    out(a, [(-2.15, 0.67, 0.025), (2.15, 0.67, 0.025), (2.15, 2.40, 0.025), (-2.15, 2.40, 0.025)], (0.0, 1.5, -1.0), 0x234457, 'window')
    # posts: wall posts, cant corners, two front mullions; the aperture between them is open
    for s in (-1, 1):
        for xa, xb, z0, z1 in ((2.08, 2.15, 0.025, 0.075), (1.685, 1.755, 0.43, 0.50), (0.575, 0.625, 0.44, 0.50)):
            x0, x1 = sorted((s*xa, s*xb))
            box(a, x0, x1, 0.67, 2.40, z0, z1, GREEN, skip='yY')
        a.beam((s*2.115, 1.85, 0.075), (s*1.72, 1.85, 0.45), 0.045, 'door', 'paint', depth=0.06)   # transom on the cant
    box(a, -1.685, 1.685, 1.82, 1.88, 0.448, 0.494, GREEN, skip='xX')                            # front transom
    # display tier, upper shelf and stock
    box(a, -1.9, 1.9, 0.67, 0.86, 0.03, 0.165, WOOD, skip='yz')
    box(a, -1.7, 1.7, 1.30, 1.325, 0.03, 0.21, CREAM, skip='z')
    # baskets of tangerines and green apples: uneven spacing, sizes and piles; all stay inside z 0.17..0.43
    spots = ((-1.27, 0.30, 0.130), (-0.66, 0.31, 0.120), (0.02, 0.29, 0.135), (0.60, 0.31, 0.120), (1.25, 0.30, 0.130))
    for i, (x, z, r) in enumerate(spots):
        if i % 2 == 0:
            basket(a, x, z, 0.67, r, ORANGE, 0xDD6A1A, near, i)
        else:
            basket(a, x, z, 0.67, r, APPLE, 0xC9B64C, near, i)
    for i, x in enumerate((-1.2, 0.0, 1.2)):                                                    # trays on the tier: lemons, red apples, pears
        box(a, x - 0.36, x + 0.36, 0.86, 0.93, 0.045, 0.155, (0xD7B476, 'matte'), skip='y')
        col = (LEMON, RED, 0xC9C24A)[i]
        col2 = (0xF7E27A, 0xE0703A, 0xD9A94A)[i]
        if near:
            for k in range(6):                                                                 # six rounder fruit, jostled; the pears stand tall
                rr = (0.050, 0.054, 0.046)[(k + i) % 3]
                c = (x - 0.29 + 0.116*k + 0.012*((k*5 + i) % 3 - 1), 0.93 + rr*0.8, 0.090 + 0.028*((k + i) % 2))
                ball(a, c, rr, col, col2, rot=0.5*k + i, tall=1.55 if i == 2 else 0.92)
                if k in (1, 4):
                    leaves(a, add(c, Y, rr*(1.5 if i == 2 else 0.9)), 0.8*k + i)
        else:
            box(a, x - 0.32, x + 0.32, 0.93, 1.00, 0.06, 0.14, (col, 'paint'), skip='y')
    cordial = (RED, 0xD98A1E, 0x4E8B3A, RED)
    for i, x in enumerate((-1.35, -1.15, -0.95, -0.75)):                                        # bottles of cordial
        a.tube((x, 1.325, 0.12), (x, 1.50, 0.12), 0.035, cordial[i], 'paint', sides=6 if near else 4)
        if near:
            a.tube((x, 1.50, 0.12), (x, 1.60, 0.12), 0.035, cordial[i], 'paint', sides=6, top=0.013)
            a.tube((x, 1.60, 0.12), (x, 1.625, 0.12), 0.017, 0xC9A24A, 'metal', sides=6)
    # the scale: green base, brass bowl on a post, round cream dial facing the street
    box(a, 0.66, 1.02, 1.325, 1.36, 0.06, 0.19, GREEN, skip='y')
    a.tube((0.90, 1.66, 0.105), (0.90, 1.66, 0.145), 0.09, 'trim', 'paint', sides=10 if near else 6)
    if near:
        box(a, 0.888, 0.912, 1.36, 1.60, 0.10, 0.13, GREEN, skip='yY')
        arc(a, (0.90, 1.66, 0.145), X, Y, 0.09, 0.012, 10, 4, BRASS)                            # brass bezel
        bar(a, (0.90, 1.66, 0.145), (0.94, 1.725, 0.145), cross(Z, (0.04, 0.065, 0.0)), Z, 0.012, 0.012, (0x1D232B, 'matte'))   # needle
        a.tube((0.75, 1.36, 0.125), (0.75, 1.40, 0.125), 0.012, 0xC9A24A, 'metal', sides=5, cap=False)
        turn(a, 0.75, 0.125, [(1.40, 0.02), (1.42, 0.085), (1.455, 0.105)], 8, [BRASS, BRASS])  # a real bowl
        turn(a, 0.75, 0.125, [(1.455, 0.105), (1.455, 0.092), (1.43, 0.075), (1.425, 0.0)], 8, [BRASS, BRASS, BRASS],
             ref=(0.75, 1.2, 0.125))                                                           # rim and hollow, looking up
        octa(a, (0.72, 1.465, 0.115), 0.04, APPLE)
        octa(a, (0.79, 1.465, 0.14), 0.04, ORANGE)
        for x, col in ((0.20, 0xD98A1E), (0.38, 0xB3562B)):                                     # jars of preserve
            a.tube((x, 1.325, 0.12), (x, 1.45, 0.12), 0.05, col, 'paint', sides=8)
            a.tube((x, 1.45, 0.12), (x, 1.475, 0.12), 0.054, 0xF4EFE2, 'matte', sides=8)
        for x in (-0.9, 0.9):
            box(a, x - 0.02, x + 0.02, 1.22, 1.30, 0.03, 0.19, BRASS, skip='zY')                 # shelf brackets
        # a small stack of jars in the gap between the bottles and the preserves
        for x, y, col, lid in ((-0.43, 1.325, 0xD98A1E, 0xF4EFE2), (-0.31, 1.325, 0x8E2F3A, 0xF4EFE2), (-0.37, 1.475, 0xB3562B, 0xC9A24A)):
            a.tube((x, y, 0.12), (x, y + 0.125, 0.12), 0.05, col, 'paint', sides=6)
            a.tube((x, y + 0.125, 0.12), (x, y + 0.15, 0.12), 0.054, lid, 'matte', sides=6)
        # a melon on the deck between two baskets
        ball(a, (-0.32, 0.755, 0.31), 0.088, 0x5E8C4A, 0x86A85A, rot=0.4)
        # a tied bundle of slender leeks leaning out of the right-hand basket
        d = unit((0.40, 0.76, -0.12))
        sd = unit(cross(d, Z))
        for k in range(4):
            b = (1.29 + 0.026*(k % 2), 0.775 + 0.012*k, 0.235 + 0.022*(k // 2))
            m, e = add(b, d, 0.17), add(b, d, 0.34 + 0.02*k)                                    # tips stop at y 1.26, under the shelf
            a.tube(b, m, 0.017, 0xF1EEDC, 'matte', sides=4, cap=False)
            a.tube(m, e, 0.017, 0x6E9A4A, 'matte', sides=4, top=0.012, cap=False)
            for s in (1, -1):                                                                  # splayed leaf tips
                q = [add(e, sd, 0.012), add(e, sd, -0.012), add(add(e, d, 0.11), sd, 0.035*s)]
                a.face(q, 0x466F49, 'leaf')
                a.face(q[::-1], 0x466F49, 'leaf')
        a.tube(add((1.30, 0.787, 0.245), d, 0.11), add((1.30, 0.787, 0.245), d, 0.145), 0.042, 'accent', 'paint', sides=6)   # twine
    if not near:
        return
    # clerestory glazing bars, ceiling light strips, a brass guard rod
    for x in (-1.2, 0.0, 1.2):
        box(a, x - 0.015, x + 0.015, 1.88, 2.40, 0.455, 0.49, GREEN, skip='yY')
    for s in (-1, 1):
        box(a, s*1.95 - 0.015, s*1.95 + 0.015, 1.88, 2.40, 0.265, 0.295, GREEN, skip='yY')
    for z in (0.16, 0.36):
        box(a, -1.5, 1.5, 2.372, 2.40, z - 0.03, z + 0.03, (0xFFE2A8, 'lit'), skip='Y')
    a.tube((-1.70, 0.80, 0.465), (1.70, 0.80, 0.465), 0.009, 0xC9A24A, 'metal', sides=5)
    # stallriser: raised panel mouldings on the front and both cants, brass vent and kick strip
    for x0, x1 in ((-1.65, -0.62), (-0.52, 0.52), (0.62, 1.65)):
        frame(a, [(x0, 0.19, 0.50), (x1, 0.19, 0.50), (x1, 0.53, 0.50), (x0, 0.53, 0.50)], Z, 0.05, 0.02, GREEN)
    for s in (-1, 1):
        A_, B_ = (s*2.15, 0.06), (s*1.75, 0.50)
        C = lambda u, y: (A_[0] + (B_[0] - A_[0])*u, y, A_[1] + (B_[1] - A_[1])*u)
        frame(a, [C(0.16, 0.19), C(0.84, 0.19), C(0.84, 0.53), C(0.16, 0.53)], (s*0.44, 0.0, 0.40), 0.05, 0.02, GREEN)
    bar(a, (-0.22, 0.36, 0.50), (0.22, 0.36, 0.50), Y, Z, 0.09, 0.014, BRASS)
    bar(a, (-1.70, 0.125, 0.50), (1.70, 0.125, 0.50), Y, Z, 0.025, 0.012, BRASS)
    bar(a, (-1.70, 2.46, 0.50), (1.70, 2.46, 0.50), Y, Z, 0.02, 0.012, BRASS)                    # brass line on the frieze
    for x in (-0.95, 0.32, 0.95):                                                               # blank ticket cards among the baskets
        box(a, x - 0.04, x + 0.04, 0.80, 0.86, 0.395, 0.403, (0xF4EFE2, 'matte'))
        a.tube((x, 0.67, 0.399), (x, 0.80, 0.399), 0.004, 0x1D232B, 'matte', sides=3, cap=False)


# ----------------------------------------------------------------------------
# sunblind
# ----------------------------------------------------------------------------
def sunblind(a, lod):
    near = lod == 0
    stripes, segs = 16, (8 if near else 2)
    T, AC = ('trim', 'matte'), ('accent', 'matte')
    line = lambda t: (2.775 - 0.38*t + 0.05*sin(pi*t), 0.06 + 1.51*t)                           # (y, z) of the cambered canvas
    xs = [-2.29 + 4.58*i/stripes for i in range(stripes + 1)]
    for i in range(stripes):
        key = T if i % 2 == 0 else AC
        x0, x1 = xs[i], xs[i + 1]
        for j in range(segs):
            (ya, za), (yb, zb) = line(j/segs), line((j + 1)/segs)
            out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], (0.0, 0.0, 0.8), *key)
            if near:
                out(a, [(x0, ya - 0.012, za), (x1, ya - 0.012, za), (x1, yb - 0.012, zb), (x0, yb - 0.012, zb)], (0.0, 9.0, 0.8), *key)
        # canvas turned over the front bar, then the valance with a restrained scallop
        out(a, [(x0, 2.395, 1.57), (x1, 2.395, 1.57), (x1, 2.37, 1.598), (x0, 2.37, 1.598)], (0.0, 2.0, 1.4), *key)
        out(a, [(x0, 2.37, 1.598), (x1, 2.37, 1.598), (x1, 2.25, 1.598), (x0, 2.25, 1.598)], (0.0, 2.3, 0.0), *key)
        if near:
            out(a, [(x0, 2.25, 1.598), (x1, 2.25, 1.598), (x1 - 0.07, 2.185, 1.598), (x0 + 0.07, 2.185, 1.598)], (0.0, 2.3, 0.0), *key)
            out(a, [(x0, 2.37, 1.586), (x1, 2.37, 1.586), (x1, 2.25, 1.586), (x0, 2.25, 1.586)], (0.0, 2.3, 9.0), *key)
            out(a, [(x0, 2.25, 1.586), (x1, 2.25, 1.586), (x1 - 0.07, 2.185, 1.586), (x0 + 0.07, 2.185, 1.586)], (0.0, 2.3, 9.0), *key)
    if not near:                                                                                # plain underside and valance back at distance
        for j in range(segs):
            (ya, za), (yb, zb) = line(j/segs), line((j + 1)/segs)
            out(a, [(-2.29, ya - 0.012, za), (2.29, ya - 0.012, za), (2.29, yb - 0.012, zb), (-2.29, yb - 0.012, zb)], (0.0, 9.0, 0.8), *T)
        out(a, [(-2.29, 2.37, 1.586), (2.29, 2.37, 1.586), (2.29, 2.25, 1.586), (-2.29, 2.25, 1.586)], (0.0, 2.3, 9.0), *T)
    # rolled top on the wall, weighted wooden front bar, stays and brackets
    a.tube((-2.25, 2.745, 0.06), (2.25, 2.745, 0.06), 0.045, 'trim', 'matte', sides=10 if near else 5)
    a.tube((-2.29, 2.368, 1.57), (2.29, 2.368, 1.57), 0.026, 0x9A6B43, 'matte', sides=8 if near else 4)
    for s in (-1, 1):
        x0, x1 = sorted((s*2.25, s*2.29))
        box(a, x0, x1, 2.67, 2.79, 0.0, 0.115, IRON, skip='z')
        a.tube((s*2.25, 2.30, 0.03), (s*2.25, 2.36, 1.55), 0.014, 0x1D232B, 'metal', sides=6 if near else 3)
        xa, xb = sorted((s*2.22, s*2.28))
        box(a, xa, xb, 2.24, 2.36, 0.0, 0.05, IRON, skip='z')
        if near:
            a.tube((s*2.25, 2.368, 1.57), (s*2.25, 2.36, 1.50), 0.02, 0x1D232B, 'metal', sides=6)     # shoe where the stay meets the bar
            a.tube((s*2.292, 2.368, 1.57), (s*2.30, 2.368, 1.57), 0.032, 0xC9A24A, 'metal', sides=8)  # brass end cap


# ----------------------------------------------------------------------------
# pearsign
# ----------------------------------------------------------------------------
PEAR = [(0.00, -0.27), (0.10, -0.25), (0.17, -0.17), (0.18, -0.07), (0.13, 0.02), (0.08, 0.10), (0.065, 0.18), (0.03, 0.235),
        (-0.03, 0.235), (-0.065, 0.18), (-0.08, 0.10), (-0.13, 0.02), (-0.18, -0.07), (-0.17, -0.17), (-0.10, -0.25)]   # (dz, dy) round the fruit
RIM = [(1.00, 0.03), (1.02, 0.05), (1.07, 0.05), (1.10, 0.025), (1.10, -0.025), (1.07, -0.05), (1.02, -0.05), (1.00, -0.03)]


def pearsign(a, lod):
    near = lod == 0
    cz, cy, hw, hh = 0.80, 3.10, 0.40, 0.50
    n = 20 if near else 12
    E = lambda k, sc, x: (x, cy + hh*sc*sin(tau*k/n), cz + hw*sc*cos(tau*k/n))
    centre = (0.0, cy, cz)
    # enamel faces and the thick bevelled rim
    for s in (-1, 1):
        for k in range(n):
            out(a, [(s*0.03, cy, cz), E(k, 1.0, s*0.03), E(k + 1, 1.0, s*0.03)], centre, 'trim', 'paint')
    rim = RIM if near else [(1.00, 0.03), (1.09, 0.04), (1.09, -0.04), (1.00, -0.03)]
    for k in range(n):
        for i in range(len(rim) - 1):
            (s0, x0), (s1, x1) = rim[i], rim[i + 1]
            q = [E(k, s0, x0), E(k + 1, s0, x0), E(k + 1, s1, x1), E(k, s1, x1)]
            m = cen([E(k, 1.05, 0.0), E(k + 1, 1.05, 0.0)])
            out(a, q, m, *(GREEN if i not in (1, 5) else BRASS))
    # the pear, raised on both faces: faceted body with a blush, stalk and leaf
    for s in (-1, 1):
        P = lambda q, x: (s*x, cy - 0.03 + q[1], cz + q[0])
        mid = P((0.0, -0.07), 0.085 if near else 0.05)
        for k in range(len(PEAR)):
            j = (k + 1) % len(PEAR)
            if near or k % 2 == 0:
                q1 = PEAR[j] if near else PEAR[(k + 2) % len(PEAR)]
                out(a, [mid, P(PEAR[k], 0.048), P(q1, 0.048)], centre, 0xD98A3A if k < 5 else 0xC9C24A, 'paint')
            if near:
                out(a, [P(PEAR[k], 0.048), P(PEAR[j], 0.048), P(PEAR[j], 0.03), P(PEAR[k], 0.03)], P((0.0, -0.07), 0.04), 0xA9A23A, 'paint')
        leaf = [(0.01, 0.26), (0.07, 0.335), (0.17, 0.345), (0.10, 0.275)]
        lm = P((0.09, 0.305), 0.065)
        for k in range(4):
            out(a, [lm, P(leaf[k], 0.045), P(leaf[(k + 1) % 4], 0.045)], centre, 0x466F49 if k < 2 else 0x73945E, 'paint')
        if near:
            bar(a, P((0.0, 0.225), 0.03), P((0.015, 0.30), 0.03), Z, (s, 0.0, 0.0), 0.02, 0.022, (0x6B4A32, 'matte'))   # stalk
    # wrought bracket: wall plate, bar, scrolled brace, curled tip, two hangers
    box(a, -0.04, 0.04, 3.30, 3.95, 0.0, 0.02, IRON, skip='z')
    box(a, -0.015, 0.015, 3.76, 3.80, 0.02, 1.26, IRON, skip='z')
    sides = 4 if near else 3
    arc(a, (0.0, 3.36, 0.42), Z, Y, 0.40, 0.014, 8 if near else 4, sides, IRON, pi/2, pi)        # brace from the wall up to the bar
    arc(a, (0.0, 3.86, 1.26), Z, Y, 0.06, 0.012, 6 if near else 3, sides, IRON, -pi/2, pi)       # curl at the tip
    for z in (0.62, 0.98):
        box(a, -0.008, 0.008, 3.59, 3.765, z - 0.012, z + 0.012, BRASS, skip='yY')
    if near:
        arc(a, (0.0, 3.52, 0.24), Z, Y, 0.14, 0.011, 8, 4, IRON, 0.0, 1.5*pi)                    # inner scroll, touching the brace
        arc(a, (0.0, 3.85, 0.10), Z, Y, 0.05, 0.010, 6, 4, IRON, -pi/2, pi)                      # small curl standing on the bar at the wall
        for y in (3.36, 3.88):
            a.tube((-0.05, y, 0.03), (0.05, y, 0.03), 0.014, 0xC9A24A, 'metal', sides=6)         # brass fixings
        a.tube((0.0, 2.50, cz), (0.0, 2.545, cz), 0.022, 0xC9A24A, 'metal', sides=6, top=0.008)  # drop finial under the board


def create(a):
    for name, build in (('fruitwindow', fruitwindow), ('sunblind', sunblind), ('pearsign', pearsign)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
