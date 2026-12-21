"""Bottom to Top · group 47 · Close portraits: portraitlead, portraitdock, portraittown, portraitmix, portraitsatchel,
portraitisla. LOD 0 only. Full character coordinates: +X the figure's right-hand side of the screen, +Y up, +Z the nose.

Parts, all pivoting about the atlas joint (0, 1.50, -0.005):
  head    skull, jaw, neck sleeve, nose, lips, brows, ears, hair, hat
  eyes    whites, irises, pupils, catchlights and the upper lid lines
  closed  the lowered lashes alone (the skin under each eye is solid in 'head')

Fit to the walking rigs: neck sleeve radius 0.050 from y 1.470 to 1.527 (over the body's 0.047 neck, which ends at 1.53),
jaw underside a near-flat shelf from y 1.527 to 1.530; rear of the skull z -0.113; brow ridge z +0.086 at y 1.662; eyes centred y 1.621, x +-0.031.
Channels: 'skin'; 'wall' warm shadow of the skin (under the jaw, under the brow, hollows, freckles); 'stone' lips;
'hair'; 'trim' the light facets of the hair; 'accent' only where the walking rig already used it. Everything else is fixed.
Raised linework stands 1.8 to 2.4 mm off the surface below it.
"""
from math import cos, sin, tau, pi, sqrt, radians

PIVOT = (0.0, 1.50, -0.005)
CZ, N = -0.005, 16
NAVY, NAVY2, TEAL, EMBER, CLAY, OXIDE, STEEL = 0x1B2F4A, 0x22395A, 0x398D8A, 0xE4472B, 0xBC6446, 0x984F3A, 0x344754
SKIN, WALL, LIP, HAIR, TRIM = ('skin', 'matte'), ('wall', 'matte'), ('stone', 'matte'), ('hair', 'matte'), ('trim', 'matte')
LASH, WHITE, GLINT = (0x2A1E1A, 'matte'), (0xDDD2BA, 'matte'), (0xFFFFFF, 'matte')              # the whites are ecru, the glint stays white
PHI = [((tau*(j + 1)/N + pi) % tau) - pi for j in range(N)]                                     # centre angle of facet j; 0 is the nose
#        y      rx     rzf    rzb    jaw taper
BASE = [(1.470, 0.050, 0.050, 0.052, 0.00),      # neck sleeve, inside the collar
        (1.527, 0.050, 0.050, 0.052, 0.00),      # the sleeve runs right up under the jaw, so no crescent shows below the chin
        (1.530, 0.058, 0.068, 0.060, 0.20),      # under the jaw
        (1.548, 0.066, 0.085, 0.074, 0.30),      # chin and jaw line
        (1.578, 0.076, 0.090, 0.092, 0.14),      # mouth and cheeks
        (1.604, 0.081, 0.089, 0.100, 0.00),      # cheekbones
        (1.640, 0.081, 0.085, 0.106, 0.00),      # under the brow
        (1.662, 0.081, 0.091, 0.108, 0.00),      # brow ridge
        (1.700, 0.078, 0.086, 0.107, 0.00),      # forehead
        (1.730, 0.066, 0.068, 0.092, 0.00),
        (1.750, 0.038, 0.038, 0.054, 0.00)]


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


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


def ring(lv, off=0.0):
    """One loop of the head at a level (y, rx, rzf, rzb, jaw), grown by off. Point k sits at (k + 0.5) / N of a turn
    from the nose, so one facet lies square across the front and the next one each side carries an eye."""
    y, rx, rzf, rzb, jaw = lv
    pts = []
    for k in range(N):
        th = tau*(k + 0.5)/N
        s, c = sin(th), cos(th)
        pts.append(((rx + off)*s*(1.0 - jaw*max(c, 0.0)**2), y, CZ + ((rzf if c >= 0 else rzb) + off)*c))
    return pts


def between(lv, y):
    """The level at height y, between the given ones."""
    for i in range(len(lv) - 1):
        if lv[i][0] <= y <= lv[i + 1][0]:
            f = (y - lv[i][0])/(lv[i + 1][0] - lv[i][0])
            return tuple(lv[i][k] + (lv[i + 1][k] - lv[i][k])*f for k in range(5))
    return lv[0] if y < lv[0][0] else lv[-1]


def grown(lv, d, dx=0.0):
    return (lv[0], lv[1] + d + dx, lv[2] + d, lv[3] + d, lv[4])


def loft(a, lv, drawn, tone, thick=0.010, top=None, bottom=True, dome=False):
    """Shell through the levels lv. drawn(i, phi) says which facets of band i exist; every open edge is closed back to
    an inner shell thick inside, so hair and hats have real undersides and hairlines. top closes the crown to a point;
    with dome it first rounds over through a smaller ring, so the crown is flat and round, not a tent."""
    R, I = [ring(l) for l in lv], [ring(l, -thick) for l in lv]
    nb = len(lv) - 1
    D = [[drawn(i, PHI[j]) for j in range(N)] for i in range(nb)]
    for i in range(nb):
        ym = (lv[i][0] + lv[i + 1][0])/2
        c = (0.0, ym, CZ)
        for j in range(N):
            if not D[i][j]:
                continue
            k = (j + 1) % N
            key = tone(i, j)
            q = [R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]]
            out(a, q, c, *key)
            if (i == 0 and bottom) or (i > 0 and not D[i - 1][j]):
                out(a, [R[i][j], R[i][k], I[i][k], I[i][j]], (0.0, ym + 1.0, CZ), *key)
            if (i == nb - 1 and top is None) or (i < nb - 1 and not D[i + 1][j]):
                out(a, [R[i + 1][j], R[i + 1][k], I[i + 1][k], I[i + 1][j]], (0.0, ym - 1.0, CZ), *key)
            for e, nb_j in ((j, (j - 1) % N), (k, k)):
                if not D[i][nb_j]:
                    out(a, [R[i][e], R[i + 1][e], I[i + 1][e], I[i][e]], cen(q), *key)
    if top is not None and not dome:
        for j in range(N):
            out(a, [R[-1][j], R[-1][(j + 1) % N], (0.0, top, CZ)], (0.0, lv[-1][0] - 0.05, CZ), *tone(nb, j))
    elif top is not None:
        y1 = lv[-1][0]
        ym = y1 + 0.72*(top - y1)
        shrink = lambda ring_, yy: [(p[0]*0.52, yy, CZ + (p[2] - CZ)*0.52) for p in ring_]
        M, Mi = shrink(R[-1], ym), shrink(I[-1], ym - thick)
        tp, tpi, below = (0.0, top, CZ), (0.0, top - thick, CZ), (0.0, y1 - 0.05, CZ)
        for j in range(N):
            if not D[nb - 1][j]:
                continue
            k = (j + 1) % N
            key = tone(nb, j)
            q = [R[-1][j], R[-1][k], M[k], M[j]]
            out(a, q, below, *key)
            out(a, [M[j], M[k], tp], below, *key)
            for e, nb_j in ((j, (j - 1) % N), (k, k)):                                            # close the edge of a part-crown layer
                if not D[nb - 1][nb_j]:
                    out(a, [R[-1][e], M[e], Mi[e], I[-1][e]], cen(q), *key)
                    out(a, [M[e], tp, tpi, Mi[e]], cen(q), *key)


def deg(phi):
    return abs(phi)*180.0/pi


# ----------------------------------------------------------------------------
# the head itself
# ----------------------------------------------------------------------------
def levels(P):
    lv = []
    for i, (y, rx, rzf, rzb, jaw) in enumerate(BASE):
        if i in (2, 3, 4):
            rx += P.get('jaw', 0.0)
        if i == 2:                                                                              # a fuller underside eases the turn from chin to jaw
            rx += P.get('soft', 0.0)
            rzf += P.get('soft', 0.0)*1.5
        if i == 3:
            rzf += P.get('chin', 0.0)
        if i in (4, 5):
            rx += P.get('cheek', 0.0)
        lv.append((y, rx*P.get('wide', 1.0), rzf, rzb, jaw*P.get('taper', 1.0)))
    return lv


def skull(a, lv, P):
    R = [ring(l) for l in lv]
    for i in range(len(lv) - 1):
        c = (0.0, (lv[i][0] + lv[i + 1][0])/2, CZ)
        for j in range(N):
            k = (j + 1) % N
            key = SKIN
            if i == 1 or (i == 6 and j in (0, N - 2)) or (i == 3 and P.get('hollow') and j in (1, N - 3)):
                key = WALL                                                                      # under the jaw, under the brow, hollow cheeks
            out(a, [R[i][j], R[i][k], R[i + 1][k], R[i + 1][j]], c, *key)
    for j in range(N):
        out(a, [R[-1][j], R[-1][(j + 1) % N], (0.0, 1.758, CZ)], (0.0, 1.70, CZ), *SKIN)
    for j in range(1, N - 1):
        out(a, [R[0][0], R[0][j], R[0][j + 1]], (0.0, 1.50, CZ), *WALL)                           # underside of the neck sleeve


def features(a, lv, P):
    """Nose, lips, brows and ears, sculpted on the head. Returns the surface function for the eyes."""
    def surf(x, y):
        l = between(lv, y)
        t = min(abs(x)/l[1], 0.98)
        return CZ + l[2]*sqrt(1.0 - t*t)

    def O(x, y, proud):
        return (x, y, surf(x, y) + proud)
    back = (0.0, 1.62, 0.0)
    # small nose: bridge, tip, wings, and a shadowed underside
    nl, nw, nt = P.get('nose', (0.040, 0.013, 0.024))
    top, tip = O(0.0, 1.640, 0.001), (0.0, 1.640 - nl, surf(0.0, 1.640 - nl) + nt)
    wl, wr = O(-nw, 1.636 - nl, 0.003), O(nw, 1.636 - nl, 0.003)
    bl, br = O(-nw*0.55, 1.640 - nl*0.45, 0.0), O(nw*0.55, 1.640 - nl*0.45, 0.0)
    for q, key in (([top, tip, br], SKIN), ([top, bl, tip], SKIN), ([br, tip, wr], SKIN), ([bl, wl, tip], SKIN), ([tip, wl, wr], WALL)):
        out(a, q, back, *key)
    # lips: upper and lower, with the line of the mouth between them; the corners carry the expression
    my, w = 1.566, P.get('lipw', 0.024)
    sl, sr = P.get('smile', (0.003, 0.003))                                                      # lift of the -X and +X corners
    full = P.get('full', 0.0075)
    xs = [-w, -w*0.5, 0.0, w*0.5, w]
    line = [my + sl, my + sl*0.25 - 0.0008, my - 0.0012, my + sr*0.25 - 0.0008, my + sr]
    upper = [line[0], line[1] + 0.0052, line[2] + 0.0042, line[3] + 0.0052, line[4]]
    lower = [line[0], line[1] - full*0.72, line[2] - full, line[3] - full*0.72, line[4]]
    def lip(q, i, key):
        """The lips close to a point at each corner of the mouth: a triangle there, never a quad with a doubled corner."""
        out(a, q[1:] if i == 0 else ([q[0], q[1], q[3]] if i == 3 else q), back, *key)
    if not P.get('beard'):
        for i in range(4):
            lip([O(xs[i], line[i], 0.002), O(xs[i + 1], line[i + 1], 0.002), O(xs[i + 1], upper[i + 1], 0.002), O(xs[i], upper[i], 0.002)], i, LIP)
    for i in range(4):
        lip([O(xs[i], lower[i], 0.002), O(xs[i + 1], lower[i + 1], 0.002), O(xs[i + 1], line[i + 1], 0.002), O(xs[i], line[i], 0.002)], i,
            LIP if not P.get('beard') else (0x8A5A4E, 'matte'))
        m0, m1 = (xs[i], line[i]), (xs[i + 1], line[i + 1])
        out(a, [O(m0[0], m0[1] - 0.0008, 0.0042), O(m1[0], m1[1] - 0.0008, 0.0042), O(m1[0], m1[1] + 0.0008, 0.0042), O(m0[0], m0[1] + 0.0008, 0.0042)],
            back, 0x4A2A28, 'matte')
    if P.get('lines'):                                                                           # soft smile lines for the older face
        for s in (-1, 1):
            out(a, [O(s*0.021, 1.596, 0.002), O(s*0.034, 1.574, 0.002), O(s*0.031, 1.572, 0.002), O(s*0.019, 1.593, 0.002)], back, *WALL)
    # brows: tapered strokes of hair on the ridge; either can be raised
    for s, rise in ((-1, P.get('brows', (0.0, 0.0))[0]), (1, P.get('brows', (0.0, 0.0))[1])):
        by, tilt, th = P.get('browy', 1.6475) + rise, P.get('browtilt', 0.002), P.get('browth', 0.0052)
        st = [(0.011, by - tilt + rise*0.3, th), (0.026, by + 0.0035, th*0.95), (0.040, by + 0.002, th*0.7), (0.051, by - 0.004, th*0.3)]
        for i in range(3):
            (x0, y0, t0), (x1, y1, t1) = st[i], st[i + 1]
            out(a, [O(s*x0, y0, 0.0024), O(s*x1, y1, 0.0024), O(s*x1, y1 + t1, 0.0024), O(s*x0, y0 + t0, 0.0024)], back, *P.get('browkey', HAIR))
    # ears
    for s, show in zip((-1, 1), P.get('ears', (True, True))):
        if not show:
            continue
        ex = between(lv, 1.62)[1]
        rim = [(-0.004, 1.650), (-0.020, 1.646), (-0.029, 1.628), (-0.027, 1.606), (-0.016, 1.590), (-0.006, 1.594), (-0.001, 1.622)]
        outer = [(s*(ex + 0.012 + 0.006*(i in (1, 2, 3))), y, CZ + z) for i, (z, y) in enumerate(rim)]
        root = [(s*(ex - 0.004), y, CZ + z*0.8) for z, y in rim]
        bowl = (s*(ex + 0.007), 1.622, CZ - 0.013)
        for i in range(7):
            j = (i + 1) % 7
            out(a, [bowl, outer[i], outer[j]], (0.0, 1.62, CZ - 0.013), *(WALL if i in (5, 6) else SKIN))
            out(a, [outer[i], outer[j], root[j], root[i]], cen(outer + root), *SKIN)
    return O


def eyes(a, O, P):
    """Open eyes in part 'eyes', lowered lashes in part 'closed'."""
    back = (0.0, 1.62, 0.0)
    ey, lift, wide = 1.621, P.get('eyelift', 0.0012), P.get('eyeopen', 1.0)
    a.part('eyes', PIVOT)
    for s in (-1, 1):
        cx = s*0.031
        E = lambda dx, dy, pr: O(cx + s*dx, ey + dy, pr)
        # a lower, calmer upper lid; the outer corner is turned through two points so it is not a spike
        up = min(wide, 1.0)
        almond = [(-0.0145, -0.0010), (-0.0060, 0.0056*up), (0.0062, 0.0052*up + lift*0.5), (0.0132, 0.0028 + lift), (0.0146, 0.0002 + lift*0.6),
                  (0.0062, -0.0050*wide), (-0.0060, -0.0052*wide)]
        for i in range(7):
            out(a, [E(0.0, 0.0002, 0.0020), E(*almond[i], 0.0020), E(*almond[(i + 1) % 7], 0.0020)], back, *WHITE)
        # the iris rides high: its top sixth or so is tucked under the lid line
        ix, iy, ir = 0.0006 + P.get('gaze', 0.0)*s, 0.0012, 0.0060
        iris = [(ix + ir*cos(tau*k/6), iy + ir*sin(tau*k/6)) for k in range(6)]
        for i in range(1, 5):
            out(a, [E(*iris[0], 0.0040), E(*iris[i], 0.0040), E(*iris[i + 1], 0.0040)], back, P.get('iris', 0x6B4A2E), 'paint')
        pr = 0.0026
        out(a, [E(ix - pr, iy, 0.0060), E(ix, iy - pr, 0.0060), E(ix + pr, iy, 0.0060), E(ix, iy + pr, 0.0060)], back, 0x14110F, 'matte')
        out(a, [E(ix + s*0.0012, iy + 0.0022, 0.0080), E(ix + s*0.0034, iy + 0.0012, 0.0080), E(ix + s*0.0030, iy + 0.0032, 0.0080)], back, *GLINT)   # below the lid line
        lid = [almond[0], almond[1], almond[2], almond[3], (0.0158, 0.0024 + lift*1.3)]                 # upper lid line, heaviest over the iris
        thick, drop = (0.0012, 0.0024, 0.0024, 0.0016, 0.0005), (0.0003, 0.0008, 0.0008, 0.0005, 0.0)   # the lid dips over the top of the iris
        for i in range(4):
            (x0, y0), (x1, y1) = lid[i], lid[i + 1]
            out(a, [E(x0, y0 - drop[i], 0.0062), E(x1, y1 - drop[i + 1], 0.0062), E(x1, y1 + thick[i + 1], 0.0062), E(x0, y0 + thick[i], 0.0062)], back, *LASH)
    a.part('closed', PIVOT)
    for s in (-1, 1):
        cx = s*0.031
        E = lambda dx, dy, pr: O(cx + s*dx, ey + dy, pr)
        lash = [(-0.0145, -0.0006), (-0.0060, -0.0034), (0.0062, -0.0032 + lift*0.5), (0.0158, 0.0004 + lift)]
        for i in range(3):
            (x0, y0), (x1, y1) = lash[i], lash[i + 1]
            out(a, [E(x0, y0 - 0.0011, 0.0022), E(x1, y1 - 0.0011, 0.0022), E(x1, y1 + 0.0011, 0.0022), E(x0, y0 + 0.0011, 0.0022)], back, *LASH)
    a.part('head', PIVOT)


def nape(a, lv, lo=1.578, hi=1.668, angle=100.0):
    """Hair showing below a hat, behind the ears."""
    loft(a, [grown(between(lv, lo), 0.006), grown(between(lv, hi), 0.010)], lambda i, p: deg(p) >= angle,
         lambda i, j: TRIM if j % 5 == 2 else HAIR, thick=0.008)


def wedge(a, ra, rb, tip, apex, key):
    """Tapered lock of hair: two top planes meeting on a ridge, and its end."""
    c = cen([ra, rb, tip])
    out(a, [ra, apex, tip], c, *key)
    out(a, [apex, rb, tip], c, *key)
    out(a, [ra, rb, apex], c, *key)


def leaf(a, ra, rb, tip, apex, key):
    """A lock like wedge, with its underside as well, for hair that hangs clear of the brow."""
    wedge(a, ra, rb, tip, apex, key)
    out(a, [ra, rb, tip], apex, *key)


def on(levs, x, y, proud):
    """The point at (x, y) on the front of a shell through the levels levs, proud of it."""
    l = between(levs, y)
    t = min(abs(x)/l[1], 0.98)
    return (x, y, CZ + l[2]*sqrt(1.0 - t*t) + proud)


def coil(a, c, r, n, i, light):
    """One rounded coil of curls: a squashed ball of 4n facets. The index i varies its proportions, the turn of its
    facets and the lean of its crown, so no two neighbours match; it never grows in z, so clearances hold."""
    rx, ry, rz = r*(1.0 + 0.14*sin(2.1*i)), r*(0.90 + 0.08*cos(1.7*i)), r*(0.94 + 0.06*sin(3.3*i + 1.0))
    ph = 0.9*i
    lo = [(c[0] + 0.89*rx*cos(ph + tau*k/n), c[1] - 0.45*ry, c[2] + 0.89*rz*sin(ph + tau*k/n)) for k in range(n)]
    hi = [(c[0] + 0.86*rx*cos(ph + tau*(k + 0.5)/n), c[1] + 0.50*ry, c[2] + 0.86*rz*sin(ph + tau*(k + 0.5)/n)) for k in range(n)]
    foot, crown = (c[0], c[1] - ry, c[2]), (c[0] + 0.18*rx*sin(1.3*i), c[1] + ry, c[2])
    for k in range(n):
        j = (k + 1) % n
        out(a, [foot, lo[k], lo[j]], c, *HAIR)
        out(a, [lo[k], lo[j], hi[k]], c, *HAIR)
        out(a, [lo[j], hi[j], hi[k]], c, *(light if k % 2 else HAIR))
        out(a, [hi[k], hi[j], crown], c, *light)


def arc(a, c, u, v, R, r, segs, sides, key, t0, t1):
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


# ----------------------------------------------------------------------------
# headwear and hair, one per portrait
# ----------------------------------------------------------------------------
def lead_top(a, lv, O):
    """The courier's navy peaked cap: panelled crown, teal band and adjuster, ember button, the same peak length."""
    cap = [(1.660, 0.088, 0.100, 0.112, 0.0), (1.715, 0.087, 0.099, 0.110, 0.0), (1.750, 0.062, 0.072, 0.080, 0.0)]
    loft(a, cap, lambda i, p: True, lambda i, j: (NAVY if (j // 2) % 2 else NAVY2, 'matte'), thick=0.008, top=1.763)
    loft(a, [grown(between(cap, 1.682), 0.0025), grown(between(cap, 1.698), 0.0025)], lambda i, p: deg(p) <= 60.0, lambda i, j: (TEAL, 'matte'), thick=0.004)
    loft(a, [grown(between(cap, 1.667), 0.003), grown(between(cap, 1.684), 0.003)], lambda i, p: deg(p) >= 150.0, lambda i, j: (TEAL, 'matte'), thick=0.004)
    v = [(-0.072, 1.674, 0.070), (-0.055, 1.662, 0.150), (0.0, 1.658, 0.168), (0.055, 1.662, 0.150), (0.072, 1.674, 0.070)]
    lo = [(x, y - 0.012, z) for x, y, z in v]
    c = (0.0, 1.662, 0.11)
    for q in ([v[0], v[1], v[2]], [v[0], v[2], v[4]], [v[4], v[2], v[3]]):
        out(a, q, c, NAVY, 'matte')
    for q in ([lo[0], lo[1], lo[2]], [lo[0], lo[2], lo[4]], [lo[4], lo[2], lo[3]]):
        out(a, q, c, NAVY2, 'matte')
    for i in range(4):
        out(a, [v[i], v[i + 1], lo[i + 1], lo[i]], c, NAVY2, 'matte')
    a.box((0.0, 1.766, CZ), (0.022, 0.012, 0.022), EMBER, 'matte')                                # the fine orange button
    for s in (-1, 1):
        a.beam((s*0.045, 1.672, 0.084), (s*0.028, 1.748, 0.052), 0.005, STEEL, 'matte')           # front panel seams
    nape(a, lv)


def dock_top(a, lv, O):
    """Folded ribbed knitted hat in clay and oxide, hair at the nape, a full beard and moustache."""
    crown = [(1.690, 0.090, 0.100, 0.114, 0.0), (1.735, 0.081, 0.091, 0.101, 0.0), (1.765, 0.050, 0.056, 0.062, 0.0)]
    cuff = [(1.652, 0.093, 0.104, 0.118, 0.0), (1.702, 0.094, 0.105, 0.119, 0.0)]
    loft(a, crown, lambda i, p: True, lambda i, j: (CLAY if j % 2 else 0xA9583E, 'matte'), thick=0.008, top=1.779, bottom=False)
    loft(a, cuff, lambda i, p: True, lambda i, j: (OXIDE if j % 2 else 0x86432F, 'matte'), thick=0.012)
    nape(a, lv)
    ys = (1.522, 1.548, 1.566, 1.585, 1.606)
    beard = [grown(between(lv, y), 0.007 if k == 0 else 0.011) for k, y in enumerate(ys)]
    lo_hi = ((0.0, 125.0), (40.0, 125.0), (40.0, 125.0), (62.0, 125.0))
    loft(a, beard, lambda i, p: lo_hi[i][0] <= deg(p) <= lo_hi[i][1], lambda i, j: TRIM if (i + j) % 4 == 1 else HAIR, thick=0.010)
    back = (0.0, 1.58, 0.0)
    for s in (-1, 1):                                                                             # moustache, drooping at the ends
        st = [(0.002, 1.5725, 0.0085), (0.014, 1.5715, 0.0090), (0.027, 1.5650, 0.0060), (0.034, 1.5560, 0.0025)]
        for i in range(3):
            (x0, y0, t0), (x1, y1, t1) = st[i], st[i + 1]
            out(a, [O(s*x0, y0, 0.0046), O(s*x1, y1, 0.0046), O(s*x1, y1 + t1, 0.0046), O(s*x0, y0 + t0, 0.0046)], back, *HAIR)


def town_top(a, lv, O):
    """Slim and smart: short back and sides, a swept side part with the fringe cut in planes and tapered wedges."""
    hs = [grown(between(lv, 1.600), 0.006), grown(between(lv, 1.662), 0.010), grown(between(lv, 1.700), 0.012), grown(between(lv, 1.730), 0.014),
          grown(between(lv, 1.750), 0.014)]
    open_ = (100.0, 60.0, 35.0, 0.0)
    loft(a, hs, lambda i, p: deg(p) >= open_[i], lambda i, j: TRIM if (i >= 2 and j in (2, 3, 4)) else HAIR, thick=0.009, top=1.768, dome=True)
    # a second layer lies over the crown from the parting round to the back; its step is the parting, its lower edge is stepped
    over = [grown(between(hs, y), 0.004) for y in (1.712, 1.731, 1.750)]
    loft(a, over, lambda i, p: (p > -0.5 or p < -2.2) and (i > 0 or (deg(p) >= 35.0 and round(deg(p)/22.5) % 3 != 1)),
         lambda i, j: TRIM if j in (0, 5) else HAIR, thick=0.007, top=1.772, dome=True)
    # the parting is on -X; the fringe sweeps across the forehead to +X in five overlapping locks
    for i in range(5):
        x = -0.030 + 0.020*i
        ra, rb = (x - 0.012, 1.742 - 0.004*i, 0.052 + 0.006*i), (x + 0.014, 1.746 - 0.004*i, 0.040 + 0.006*i)
        tip = (x + 0.034, 1.690 - 0.003*i, 0.090 - 0.004*max(i - 2, 0))
        apex = (x + 0.006, 1.748 - 0.003*i, 0.070 + 0.004*i)
        wedge(a, ra, rb, tip, apex, TRIM if i % 2 else HAIR)


def mix_top(a, lv, O):
    """Springy curls of several sizes under the band of the sea-glass over-ear headphones."""
    # the under-shell stays inside the band's sweep (centre y 1.672, inner radius 0.108) all the way over the crown
    hs = [grown(between(lv, 1.600), 0.012), grown(between(lv, 1.662), 0.020), grown(between(lv, 1.700), 0.020), grown(between(lv, 1.735), 0.016),
          grown(between(lv, 1.754), 0.020)]
    open_ = (100.0, 60.0, 35.0, 0.0)
    loft(a, hs, lambda i, p: deg(p) >= open_[i], lambda i, j: HAIR, thick=0.012, top=1.774, dome=True)
    # two clusters of coils, one before the band and one behind it. The band lies in z -0.018 to +0.002: every coil
    # ahead keeps z - r >= 0.004 and every coil behind keeps z + r <= -0.020, so the band beds in the valley between.
    #         x       y      z      r    facets round
    coils = ((0.004, 1.744, 0.070, 0.027, 6), (0.040, 1.738, 0.060, 0.021, 5), (-0.036, 1.741, 0.062, 0.025, 6), (0.068, 1.716, 0.036, 0.022, 5),
             (-0.071, 1.712, 0.040, 0.026, 6), (0.022, 1.766, 0.040, 0.024, 6), (-0.026, 1.770, 0.034, 0.020, 5), (0.086, 1.690, 0.030, 0.018, 5),
             (-0.088, 1.688, 0.028, 0.016, 5), (-0.058, 1.748, 0.030, 0.023, 6), (0.022, 1.716, 0.088, 0.016, 5), (-0.020, 1.714, 0.090, 0.018, 5),
             (0.030, 1.772, -0.052, 0.027, 6), (-0.034, 1.768, -0.046, 0.023, 5), (0.070, 1.738, -0.060, 0.026, 6), (-0.074, 1.734, -0.058, 0.022, 5),
             (0.004, 1.752, -0.100, 0.029, 6), (0.088, 1.694, -0.050, 0.020, 5), (-0.090, 1.690, -0.056, 0.024, 6), (0.050, 1.690, -0.110, 0.025, 6),
             (-0.052, 1.684, -0.112, 0.021, 5), (0.000, 1.650, -0.128, 0.024, 6), (0.030, 1.626, -0.112, 0.017, 5), (0.000, 1.778, -0.042, 0.020, 5))
    for i, (x, y, z, r, n) in enumerate(coils):
        coil(a, (x, y, z), r, n, i, TRIM if i % 3 != 1 else HAIR)
    for s in (-1, 1):                                                                             # ear cups with darker cushions
        a.tube((s*0.086, 1.615, -0.008), (s*0.098, 1.615, -0.008), 0.047, 0x2A6A68, 'matte', sides=10)
        a.tube((s*0.098, 1.615, -0.008), (s*0.130, 1.615, -0.008), 0.042, TEAL, 'paint', sides=10, top=0.036)
        a.box((s*0.116, 1.665, -0.008), (0.014, 0.05, 0.03), TEAL, 'paint')                         # yoke up to the band
    arc(a, (0.0, 1.672, -0.008), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), 0.118, 0.010, 10, 4, (TEAL, 'paint'), 0.0, pi)


def satchel_top(a, lv, O):
    """Hair drawn softly back with grey streaks from the temples, tied in a bun."""
    hs = [grown(between(lv, 1.585), 0.008), grown(between(lv, 1.662), 0.012), grown(between(lv, 1.700), 0.013), grown(between(lv, 1.732), 0.013),
          grown(between(lv, 1.752), 0.012)]
    open_ = (105.0, 80.0, 35.0, 0.0)
    loft(a, hs, lambda i, p: deg(p) >= open_[i], lambda i, j: TRIM if j in (2, 3, N - 5, N - 4) and i >= 1 else HAIR, thick=0.009, top=1.767, dome=True)
    # a second layer each side, drawn back to the bun; the groove left between them is a soft centre parting
    over = [grown(between(hs, y), 0.004) for y in (1.704, 1.732, 1.752)]
    loft(a, over, lambda i, p: 8.0 < deg(p) < 170.0 and (i > 0 or (deg(p) >= 35.0 and round(deg(p)/22.5) % 3 != 0)),
         lambda i, j: TRIM if j in (2, N - 4) else HAIR, thick=0.007, top=1.771, dome=True)
    bun = [(1.628, 0.026), (1.648, 0.044), (1.672, 0.046), (1.694, 0.028)]
    bz = -0.132
    for i in range(3):
        for k in range(8):
            t0, t1 = tau*k/8, tau*(k + 1)/8
            (y0, r0), (y1, r1) = bun[i], bun[i + 1]
            out(a, [(r0*cos(t0), y0, bz + r0*sin(t0)), (r0*cos(t1), y0, bz + r0*sin(t1)), (r1*cos(t1), y1, bz + r1*sin(t1)), (r1*cos(t0), y1, bz + r1*sin(t0))],
                (0.0, (y0 + y1)/2, bz), *(TRIM if k in (1, 5) else HAIR))
    for k in range(8):
        t0, t1 = tau*k/8, tau*(k + 1)/8
        out(a, [(0.028*cos(t0), 1.694, bz + 0.028*sin(t0)), (0.028*cos(t1), 1.694, bz + 0.028*sin(t1)), (0.0, 1.702, bz)], (0.0, 1.66, bz), *HAIR)
        out(a, [(0.026*cos(t0), 1.628, bz + 0.026*sin(t0)), (0.026*cos(t1), 1.628, bz + 0.026*sin(t1)), (0.0, 1.622, bz)], (0.0, 1.66, bz), *HAIR)
    a.tube((0.0, 1.655, -0.110), (0.0, 1.665, -0.118), 0.022, 0x654C44, 'matte', sides=6)             # the tie


def isla_top(a, lv, O):
    """Side-swept bob to the jaw with a high parting above the +X eye (x +0.043 at the hairline). The fringe leaves it
    in tapered locks that sweep diagonally towards -X and stop above the brow; both brows stay clear. The +X side is
    tucked behind the ear, which carries one small brass hoop. The bob ends at y 1.532, clear of the high collar."""
    hs = [grown(between(lv, 1.532), 0.016, 0.014), grown(between(lv, 1.585), 0.016, 0.006), grown(between(lv, 1.662), 0.014), grown(between(lv, 1.700), 0.014),
          grown(between(lv, 1.733), 0.014), grown(between(lv, 1.754), 0.013)]

    def drawn(i, p):
        d, right = deg(p), p > 0.01
        if i == 0:
            return d >= (125.0 if right else 60.0)
        if i == 1:
            return d >= (105.0 if right else 60.0)
        if i == 2:
            return d >= 60.0                                                                    # the forehead and both brows are open
        return True
    loft(a, hs, drawn, lambda i, j: TRIM if (i in (2, 3) and j in (N - 3, N - 2, 3)) or (i <= 1 and j in (N - 6, 7)) else HAIR, thick=0.011, top=1.769,
         dome=True)
    # the second layer: over the crown from the parting round the -X side to the back, then down the sides of the bob
    # in locks that end at three different heights, close to the cheek
    over = [grown(between(hs, y), 0.004) for y in (1.548, 1.592, 1.646, 1.700, 1.733, 1.754)]

    def lies(i, p):
        k = round(p*N/tau)                                                                      # facets from the nose, + towards +X
        if i == 0:
            return k in (-4, -6, 7)
        if i == 1:
            return k in (-3, -4, -6, -7, 6, 7)
        if i == 2:
            return k <= -3 or k >= 6
        return not 2 <= k <= 5                                                                  # the step at k 1 to 2 is the parting
    loft(a, over, lies, lambda i, j: TRIM if (i + j) % 3 == 0 else HAIR, thick=0.007, top=1.773, dome=True)
    # the fringe: tapered locks from the parting, each tip at its own height, all above the brows
    #          root a          root b          tip             ridge
    locks = ((0.034, 1.726, 0.012, 1.732, -0.004, 1.692, 0.016, 1.716),
             (0.016, 1.730, -0.008, 1.734, -0.030, 1.681, -0.006, 1.712),
             (-0.004, 1.732, -0.028, 1.732, -0.052, 1.672, -0.028, 1.706),
             (-0.026, 1.730, -0.048, 1.724, -0.066, 1.677, -0.046, 1.704))
    for n, (xa, ya, xb, yb, xt, yt, xp, yp) in enumerate(locks):
        up = 0.003*(n % 2)
        leaf(a, on(over, xa, ya, 0.001), on(over, xb, yb, 0.001), O(xt, yt, 0.005 + up), on(over, xp, yp, 0.002 + up), TRIM if n % 2 else HAIR)
    leaf(a, on(hs, 0.046, 1.726, 0.002), on(hs, 0.064, 1.718, 0.002), O(0.070, 1.688, 0.005), on(hs, 0.058, 1.708, 0.006), HAIR)        # the short side of the parting
    ex = between(lv, 1.62)[1]
    wedge(a, (ex + 0.004, 1.668, 0.020), (ex + 0.006, 1.660, -0.006), (ex + 0.010, 1.590, -0.036), (ex + 0.013, 1.650, 0.006), HAIR)   # the tucked strand
    arc(a, (ex + 0.013, 1.580, CZ - 0.014), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0), 0.010, 0.0016, 8, 3, (0xC9A24A, 'metal'), 0.0, tau)      # brass hoop
    back = (0.0, 1.62, 0.0)
    for x, y in ((-0.036, 1.602), (-0.027, 1.596), (-0.044, 1.596), (-0.014, 1.606), (0.013, 1.607), (0.026, 1.597), (0.036, 1.603), (0.045, 1.596),
                 (-0.004, 1.612), (0.005, 1.618)):
        out(a, [O(x - 0.0013, y, 0.0018), O(x + 0.0013, y, 0.0018), O(x, y + 0.0022, 0.0018)], back, *WALL)                             # subtle freckles


PORTRAITS = (
    ('portraitlead', dict(jaw=0.002, chin=0.002, smile=(0.0018, 0.0052), iris=0x6B4A2E, brows=(0.0, 0.0012), browth=0.0054, gaze=0.0006), lead_top),
    ('portraitdock', dict(wide=1.04, jaw=0.007, chin=0.004, taper=0.6, hollow=True, beard=True, smile=(0.001, 0.001), full=0.0062, iris=0x5E7C8A,
                          browy=1.6455, browtilt=0.0035, browth=0.0068, nose=(0.042, 0.015, 0.026), eyeopen=0.88, eyelift=0.0004), dock_top),
    ('portraittown', dict(wide=0.955, jaw=-0.0015, taper=1.0, soft=0.004, smile=(0.002, 0.002), lipw=0.022, full=0.0066, iris=0x4E6A4A, browth=0.0044,
                          nose=(0.041, 0.011, 0.024), eyelift=0.0016), town_top),
    ('portraitmix', dict(cheek=0.002, smile=(0.0046, 0.0046), lipw=0.026, full=0.0086, iris=0x4A3222, browth=0.0056, nose=(0.038, 0.015, 0.022),
                         ears=(False, False), eyeopen=1.06), mix_top),
    ('portraitsatchel', dict(wide=1.02, cheek=0.004, jaw=0.003, taper=0.7, lines=True, smile=(0.0034, 0.0034), full=0.0064, iris=0x6E8794,
                             browy=1.6485, browtilt=-0.0012, browth=0.0040, browkey=TRIM, nose=(0.040, 0.014, 0.023), eyeopen=0.92, eyelift=-0.0006), satchel_top),
    ('portraitisla', dict(wide=0.97, cheek=0.001, taper=0.95, soft=0.004, smile=(0.0012, 0.0056), lipw=0.023, full=0.0082, iris=0x4F8A5E, brows=(0.0, 0.0046),
                          browth=0.0044, nose=(0.037, 0.011, 0.022), ears=(False, True), eyeopen=1.05, eyelift=0.0020, gaze=0.0010), isla_top),
)


def create(a):
    for name, P, top in PORTRAITS:
        a.asset(name, 0)
        a.part('head', PIVOT)
        lv = levels(P)
        skull(a, lv, P)
        O = features(a, lv, P)
        top(a, lv, O)
        eyes(a, O, P)
