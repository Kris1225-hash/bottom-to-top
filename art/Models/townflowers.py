"""Bottom to Top · group 37 · High street flowers: wallbasket, townpot, sillblooms. One part 'body' each, two levels.

No transparent planes: foliage is closed faceted masses, flowers are small solids, loose leaves are drawn on both faces.
'accent' is the engine-set flower colour; cream, lobelia blue and daisy yellow are fixed. Triangles are exact by construction:

wallbasket  672 / 174   wall z = 0, ground y = 0; basket rim at (0, 2.62, 0.60); bracket top y 3.58; foliage y 2.17..3.02,
                        |x| <= 0.58, z 0.08..1.17
townpot     996 / 222   on the central axis; octagonal cast tub 1.0 across its corners, lip y 0.65, base to y -0.08;
                        planting to radius 0.73 and y 1.34
sillblooms  408 / 102   root on the soil top; x +-0.70, y -0.28..0.36, z -0.12..0.31 (trails hang over the front of the box)
"""
from math import cos, sin, tau, pi, sqrt

IVY, MID, FRESH, CREAM, BLUE, YELLOW = 0x264F36, 0x3F6B45, 0x80924E, 0xF9E8BE, 0x7064AE, 0xECA830
IRON, GILT, CAST, CAST_D, WORN = (0x1D232B, 'metal'), (0xC9A24A, 'metal'), (0x1F4A3A, 'paint'), (0x17362C, 'paint'), (0x4F7A63, 'paint')
SMALL = (CREAM, BLUE, YELLOW, CREAM, BLUE)
Y, Z = (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)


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


def rng(seed):
    state = [seed * 7919 + 17]

    def f():
        state[0] = (state[0] * 1103515245 + 12345) & 0x7fffffff
        return state[0] / 0x7fffffff
    return f


def out(a, pts, c, col, mat='matte'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def both(a, pts, col):
    a.face(list(pts), col, 'leaf')
    a.face(list(pts[::-1]), col, 'leaf')


def cap(a, pts, inside, key):
    for i in range(1, len(pts) - 1):
        out(a, [pts[0], pts[i], pts[i + 1]], inside, *key)


def box(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    f = {'x': [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], 'X': [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
         'y': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], 'Y': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         'z': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], 'Z': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
    for k, pts in f.items():
        if k not in skip:
            out(a, pts, c, *key)


def turn(a, cx, cz, prof, n, tones, bottom=None):
    """Body of revolution about a vertical axis: 2n triangles a band (n where it closes to a point).
    A flat band (equal y) looks upward."""
    def ring(y, r):
        return [(cx + r*cos(tau*(k + 0.5)/n), y, cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]
    for i in range(len(prof) - 1):
        (y0, r0), (y1, r1) = prof[i], prof[i + 1]
        p, q = ring(y0, r0), ring(y1, r1)
        c = (cx, y0 - 1.0, cz) if y0 == y1 else (cx, (y0 + y1)/2, cz)
        for k in range(n):
            j = (k + 1) % n
            if r1 == 0:
                out(a, [p[k], p[j], q[0]], c, *tones[i])
            else:
                out(a, [p[k], p[j], q[j], q[k]], c, *tones[i])
    if bottom:
        cap(a, ring(*prof[0]), (cx, prof[1][0], cz), bottom)


def arc(a, c, u, v, R, r, segs, sides, key, t0, t1):
    """Round-section part ring in the plane of u and v: 2 * segs * sides triangles."""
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


def basis(n):
    u = cross(n, Y)
    u = unit(u if dot(u, u) > 0.01 else cross(n, Z))
    return u, cross(n, u)


def lump(a, c, rad, col, col2, rot=0.0, fine=True):
    """Closed mass of foliage with radii rad: 16 facets, or an 8-facet octahedron at distance."""
    rx, ry, rz = rad
    bot, top = add(c, Y, -ry), add(c, Y, ry)
    if fine:
        lo = [(c[0] + 0.86*rx*cos(rot + tau*k/4), c[1] - 0.45*ry, c[2] + 0.86*rz*sin(rot + tau*k/4)) for k in range(4)]
        hi = [(c[0] + 0.86*rx*cos(rot + 0.5 + tau*k/4), c[1] + 0.42*ry, c[2] + 0.86*rz*sin(rot + 0.5 + tau*k/4)) for k in range(4)]
        for k in range(4):
            j = (k + 1) % 4
            out(a, [bot, lo[k], lo[j]], c, IVY, 'leaf')
            out(a, [lo[k], lo[j], hi[j], hi[k]], c, col if k % 2 == 0 else col2, 'leaf')
            out(a, [hi[k], hi[j], top], c, col2 if k % 2 == 0 else FRESH, 'leaf')
    else:
        eq = [(c[0] + rx*cos(rot + tau*k/4), c[1], c[2] + rz*sin(rot + tau*k/4)) for k in range(4)]
        for k in range(4):
            j = (k + 1) % 4
            out(a, [bot, eq[k], eq[j]], c, col, 'leaf')
            out(a, [eq[k], eq[j], top], c, col2, 'leaf')


def pyr(a, p, n, r, h, col):
    """Small flower as an open-based pyramid standing on the foliage: 4 triangles."""
    u, v = basis(n)
    base = [add(add(p, u, r*cos(tau*k/4)), v, r*sin(tau*k/4)) for k in range(4)]
    apex = add(p, n, h)
    for k in range(4):
        out(a, [base[k], base[(k + 1) % 4], apex], add(p, n, -0.05), col, 'leaf')


def head(a, p, n, r, h, col):
    """Bold flower head: four dished petals round a yellow eye: 8 triangles."""
    u, v = basis(n)
    rim = [add(add(add(p, u, r*cos(tau*k/4)), v, r*sin(tau*k/4)), n, 0.35*h) for k in range(4)]
    eye = [add(add(add(p, u, 0.4*r*cos(tau*(k + 0.5)/4)), v, 0.4*r*sin(tau*(k + 0.5)/4)), n, 0.12*h) for k in range(4)]
    back = add(p, n, -0.05)
    for k in range(4):
        out(a, [p, rim[k], rim[(k + 1) % 4]], back, col, 'leaf')
        out(a, [eye[k], eye[(k + 1) % 4], add(p, n, h)], back, YELLOW, 'leaf')


def blade(a, b, t, w, col, fine=True):
    """Loose leaf from b to t on both faces: a diamond (4 triangles) or a single triangle (2)."""
    d = sub(t, b)
    s = cross(d, Y)
    s = unit(s if dot(s, s) > 0.0004 else cross(d, Z))
    if fine:
        m = add(add(b, d, 0.45), unit(cross(s, d)), 0.03)
        both(a, (b, add(m, s, w/2), t), col)
        both(a, (b, t, add(m, s, -w/2)), col)
    else:
        both(a, (add(b, s, w/2), add(b, s, -w/2), t), col)


def within(p, rmax):
    """p pulled in towards the Y axis so that its horizontal radius is at most rmax."""
    r = sqrt(p[0]*p[0] + p[2]*p[2])
    return p if rmax is None or r <= rmax else (p[0]*rmax/r, p[1], p[2]*rmax/r)


def trail(a, p, o, count, floor, rmax=None):
    """Ivy hanging from p, drifting along the horizontal direction o: count leaves, 2 triangles each.
    With rmax every vertex is held inside that horizontal radius."""
    s = (-o[2], 0.0, o[0])
    for i in range(count):
        q = add(p, s, 0.02*(1 if i % 2 else -1))
        tip = (q[0] + o[0]*0.02, max(q[1] - 0.11, floor), q[2] + o[2]*0.02)
        both(a, (within(add(q, s, 0.042), rmax), within(add(q, s, -0.042), rmax), within(tip, rmax)), IVY if i % 2 else MID)
        p = (p[0] + o[0]*0.012, p[1] - 0.085, p[2] + o[2]*0.012)


def strew(a, lumps, count, kind, rnd, lo, hi, emin, cols, size, rmax=None):
    """Scatter count flowers over the given masses. kind 'head' (8 triangles) or 'pyr' (4). The flower stands on the
    surface of its mass along the outward direction, then is held inside the box lo..hi (and inside the horizontal
    radius rmax, when given)."""
    for i in range(count):
        c, (rx, ry, rz) = lumps[i % len(lumps)]
        az, el = tau*rnd(), emin + (1.35 - emin)*rnd()
        d = (cos(el)*cos(az), sin(el), cos(el)*sin(az))
        p = (c[0] + d[0]*rx*0.97, c[1] + d[1]*ry*0.97, c[2] + d[2]*rz*0.97)
        p = within(tuple(min(max(p[k], lo[k]), hi[k]) for k in range(3)), rmax)
        n = unit((d[0]/rx, d[1]/ry, d[2]/rz))
        col = cols[i % len(cols)]
        if kind == 'head':
            head(a, p, n, size*(0.9 + 0.3*rnd()), size*0.9, col)
        else:
            pyr(a, p, n, size*(0.8 + 0.3*rnd()), size*1.3, col)


# ----------------------------------------------------------------------------
# wallbasket
# ----------------------------------------------------------------------------
def wallbasket(a, lod):
    near = lod == 0
    rnd = rng(37)
    # black iron bracket: wall plate, arm, scroll below, curl at the tip, hook and three chains
    box(a, -0.035, 0.035, 3.00, 3.58, 0.0, 0.02, IRON, skip='z')
    box(a, -0.014, 0.014, 3.40, 3.44, 0.02, 0.66, IRON, skip='z')
    arc(a, (0.0, 3.05, 0.37), Z, Y, 0.35, 0.013, 6 if near else 3, 3, IRON, pi/2, pi)
    if near:
        arc(a, (0.0, 3.50, 0.66), Z, Y, 0.06, 0.011, 5, 3, IRON, -pi/2, pi*0.9)
        a.tube((0.0, 3.40, 0.60), (0.0, 3.34, 0.60), 0.012, 0x1D232B, 'metal', sides=3, cap=False)
    for k in range(3):
        t = tau*k/3 + 0.5
        a.tube((0.0, 3.36, 0.60), (0.27*cos(t), 2.635, 0.60 + 0.27*sin(t)), 0.006, 0x1D232B, 'metal', sides=3, cap=False)
    # wire basket with a moss liner
    if near:
        turn(a, 0.0, 0.60, [(2.42, 0.08), (2.47, 0.21), (2.62, 0.27), (2.65, 0.28)], 8, [(0x6B5A3A, 'matte'), (0x7A6846, 'matte'), IRON],
             bottom=(0x6B5A3A, 'matte'))
    else:
        turn(a, 0.0, 0.60, [(2.42, 0.10), (2.63, 0.28)], 6, [(0x7A6846, 'matte')], bottom=(0x6B5A3A, 'matte'))
    # foliage: a dome above the rim, a ring spilling over it, three longer drops
    dome = [((0.0, 2.80, 0.60), (0.24, 0.18, 0.24)), ((-0.14, 2.76, 0.52), (0.18, 0.14, 0.18)), ((0.15, 2.77, 0.69), (0.18, 0.15, 0.18))]
    spill = []
    for k in range(8):
        t = tau*k/8 + 0.2
        spill.append(((0.30*cos(t), 2.55 - 0.05*(k % 3), 0.60 + 0.30*sin(t)), (0.15, 0.19 + 0.04*(k % 2), 0.15)))
    drops = [((0.27, 2.40, 0.76), (0.11, 0.16, 0.11)), ((-0.30, 2.42, 0.50), (0.11, 0.17, 0.11)), ((0.04, 2.38, 0.95), (0.11, 0.16, 0.11))]
    lo, hi = (-0.50, 2.26, 0.16), (0.50, 2.94, 1.09)                                             # flowers reach 0.08 beyond this box
    if near:
        masses = dome + spill + drops
        for i, (c, rad) in enumerate(masses):
            lump(a, c, rad, (IVY, MID)[i % 2], (MID, FRESH, IVY)[i % 3], rot=0.7*i)
        strew(a, dome + spill, 14, 'head', rnd, lo, hi, -0.2, ('accent',), 0.065)
        strew(a, masses, 20, 'pyr', rnd, lo, hi, -0.3, SMALL, 0.036)
        for k in range(10):                                                                    # ivy trails, none below y 2.17
            c, rad = (spill + drops)[k]
            o = unit((c[0], 0.0, c[2] - 0.60))
            trail(a, (c[0] + o[0]*rad[0]*0.7, max(c[1] - rad[1]*0.6, 2.47), c[2] + o[2]*rad[2]*0.7), o, 3, 2.17)
        for k in range(8):                                                                     # the odd frond standing out
            t = tau*k/8 + 0.4
            d = unit((cos(t), 0.55 + 0.3*(k % 2), sin(t)))
            b = add((0.0, 2.80, 0.60), (d[0]*0.20, d[1]*0.15, d[2]*0.20))
            tip = add(b, d, 0.21)
            tip = (min(max(tip[0], -0.58), 0.58), tip[1], min(max(tip[2], 0.08), 1.17))
            blade(a, b, tip, 0.07, (FRESH, MID)[k % 2])
    else:
        masses = [dome[0], spill[0], spill[3], spill[5], drops[2]]
        for i, (c, rad) in enumerate(masses):
            lump(a, c, (rad[0]*1.25, rad[1]*1.15, rad[2]*1.25), (IVY, MID)[i % 2], (MID, FRESH)[i % 2], rot=0.7*i, fine=False)
        strew(a, masses, 10, 'pyr', rnd, lo, hi, -0.2, ('accent',), 0.075)
        strew(a, masses, 4, 'pyr', rnd, lo, hi, -0.2, SMALL, 0.055)
        for k in (0, 1, 2):
            c, rad = drops[k]
            o = unit((c[0], 0.0, c[2] - 0.60))
            trail(a, (c[0], 2.36, c[2]), o, 1, 2.17)


# ----------------------------------------------------------------------------
# townpot
# ----------------------------------------------------------------------------
def townpot(a, lod):
    near = lod == 0
    rnd = rng(53)
    # octagonal cast tub: foot ring, flared body, gilt bead, worn highlight lip, soil
    if near:
        turn(a, 0.0, 0.0, [(-0.08, 0.36), (0.05, 0.38), (0.10, 0.45), (0.50, 0.50), (0.55, 0.50), (0.58, 0.515), (0.61, 0.50), (0.65, 0.545),
                           (0.65, 0.44), (0.65, 0.0)], 8, [CAST_D, CAST_D, CAST, CAST, GILT, GILT, WORN, WORN, (0x3A2E24, 'matte')])
        for sx in (-1, 1):
            for sz in (-1, 1):
                a.box((sx*0.30, -0.01, sz*0.30), (0.12, 0.14, 0.12), 0x17362C, 'paint')         # feet
        for k in range(8):                                                                     # a gilt stud on every face
            t = tau*k/8
            pyr(a, (0.437*cos(t), 0.30, 0.437*sin(t)), (cos(t), 0.0, sin(t)), 0.03, 0.022, 0xC9A24A)
    else:
        turn(a, 0.0, 0.0, [(-0.08, 0.36), (0.10, 0.45), (0.55, 0.50), (0.65, 0.545), (0.65, 0.0)], 8, [CAST_D, CAST, WORN, (0x3A2E24, 'matte')])
    # planting: a ring of masses over the lip with gaps between, a taller uneven dome inside
    ring = []
    for k in range(7):
        t = tau*k/7 + 0.3
        ring.append(((0.50*cos(t), 0.69 + 0.03*(k % 3), 0.50*sin(t)), (0.19, 0.15 + 0.03*(k % 2), 0.19)))
    dome = [((0.03, 0.88, -0.02), (0.30, 0.22, 0.30))]
    for k in range(4):
        t = tau*k/4 + 0.9
        dome.append(((0.25*cos(t), 0.80 + 0.03*(k % 2), 0.25*sin(t)), (0.21, 0.19, 0.21)))
    lo, hi = (-0.64, 0.56, -0.64), (0.64, 1.10, 0.64)                                           # flowers reach 0.085 beyond this box
    if near:
        for i, (c, rad) in enumerate(ring + dome):
            lump(a, c, rad, (IVY, MID)[i % 2], (MID, FRESH, IVY)[i % 3], rot=0.6*i)
        strew(a, ring + dome, 28, 'head', rnd, lo, hi, 0.0, ('accent',), 0.07, rmax=0.62)       # petal rim 0.084 + lift 0.022 stay inside 0.73
        strew(a, ring + dome, 40, 'pyr', rnd, lo, hi, -0.2, SMALL, 0.038, rmax=0.67)
        for k in range(10):                                                                    # ivy over the lip
            c, rad = ring[k % 7]
            o = unit((c[0], 0.0, c[2]))
            trail(a, (c[0] + o[0]*0.15 + 0.05*(k // 7), c[1] - 0.06, c[2] + o[2]*0.15), o, 3, 0.26, rmax=0.72)
        for k in range(12):                                                                    # fronds reaching out round the edge
            t = tau*k/12 + 0.15
            d = unit((cos(t), 0.35 + 0.25*(k % 3), sin(t)))
            b = (0.45*cos(t), 0.74, 0.45*sin(t))
            tip = add(b, d, 0.24)
            blade(a, b, (min(max(tip[0], -0.72), 0.72), tip[1], min(max(tip[2], -0.72), 0.72)), 0.08, (FRESH, MID, FRESH)[k % 3])
        for k in range(14):                                                                    # the taller note: upright grass
            t = tau*k/14
            b = (-0.08 + 0.07*cos(t), 0.95, 0.05 + 0.07*sin(t))
            blade(a, b, (b[0] + 0.16*cos(t), 1.22 + 0.12*((k*5) % 3)/2, b[2] + 0.16*sin(t)), 0.035, (FRESH, 0x9EB16A)[k % 2])
        for k in range(5):                                                                     # spikes of scarlet sage
            t = tau*k/5 + 0.6
            p = (0.14 + 0.13*cos(t), 0.98 + 0.02*k, -0.10 + 0.13*sin(t))
            pyr(a, p, Y, 0.038, 0.17, 'accent')
            pyr(a, add(p, Y, 0.11), Y, 0.026, 0.14, 'accent')
    else:
        masses = [ring[0], ring[2], ring[4], ring[5], dome[0], dome[1], dome[3]]
        for i, (c, rad) in enumerate(masses):
            lump(a, c, (rad[0]*1.15, rad[1]*1.1, rad[2]*1.15), (IVY, MID)[i % 2], (MID, FRESH)[i % 2], rot=0.6*i, fine=False)
        strew(a, masses, 14, 'pyr', rnd, lo, hi, 0.0, ('accent',), 0.085, rmax=0.60)             # base 0.094 + apex 0.11 stay inside 0.73
        strew(a, masses, 8, 'pyr', rnd, lo, hi, 0.0, SMALL, 0.06, rmax=0.63)
        for k in range(5):
            t = tau*k/5
            b = (-0.08 + 0.06*cos(t), 0.95, 0.05 + 0.06*sin(t))
            blade(a, b, (b[0] + 0.15*cos(t), 1.25 + 0.04*(k % 3), b[2] + 0.15*sin(t)), 0.07, FRESH, fine=False)
        for k in range(3):
            t = tau*k/3 + 0.6
            pyr(a, (0.14 + 0.12*cos(t), 0.98, -0.10 + 0.12*sin(t)), Y, 0.05, 0.30, 'accent')


# ----------------------------------------------------------------------------
# sillblooms
# ----------------------------------------------------------------------------
def sillblooms(a, lod):
    near = lod == 0
    rnd = rng(71)
    row = []
    for k in range(8):
        row.append(((-0.56 + 0.16*k, 0.07 + 0.02*(k % 3), 0.0 + 0.03*(k % 2)), (0.12, 0.09 + 0.02*(k % 2), 0.10)))
    spill = [((-0.30, -0.02, 0.17), (0.13, 0.10, 0.09)), ((0.36, -0.03, 0.18), (0.12, 0.10, 0.09))]
    lo, hi = (-0.62, -0.10, -0.05), (0.62, 0.30, 0.27)
    if near:
        for i, (c, rad) in enumerate(row + spill):
            lump(a, c, rad, (IVY, MID)[i % 2], (MID, FRESH, IVY)[i % 3], rot=0.8*i)
        strew(a, row, 10, 'head', rnd, lo, hi, 0.25, ('accent',), 0.06)
        strew(a, row + spill, 14, 'pyr', rnd, lo, hi, 0.0, SMALL, 0.034)
        for k in range(5):                                                                     # a few stems behind the bold heads
            x = -0.48 + 0.24*k
            blade(a, (x, 0.10, -0.02), (x + 0.03, 0.30, -0.05), 0.03, FRESH, fine=False)
        for k in range(9):                                                                     # ivy down over the front of the box
            x = -0.60 + 0.15*k
            trail(a, (x, 0.02 - 0.03*(k % 2), 0.20 + 0.02*(k % 3)), (0.15*((k % 3) - 1), 0.0, 1.0), 3, -0.28)
        for k in range(12):                                                                    # upright leaves, and the ends reaching out
            x = -0.62 + 0.113*k
            lean = -0.08 if k == 0 else (0.08 if k == 11 else 0.03*((k % 3) - 1))
            blade(a, (x, 0.10, -0.04 + 0.03*(k % 2)), (x + lean, 0.27 + 0.045*(k % 3), -0.09 + 0.05*(k % 2)), 0.06, (FRESH, MID, 0x9EB16A)[k % 3])
    else:
        masses = [row[0], row[2], row[4], row[6], spill[0]]
        for i, (c, rad) in enumerate(masses):
            lump(a, c, (rad[0]*1.15, rad[1]*1.2, rad[2]*1.15), (IVY, MID)[i % 2], (MID, FRESH)[i % 2], rot=0.8*i, fine=False)
        strew(a, masses[:4], 7, 'pyr', rnd, lo, hi, 0.3, ('accent',), 0.075)
        strew(a, masses, 4, 'pyr', rnd, lo, hi, 0.2, SMALL, 0.055)
        for k in range(4):
            trail(a, (-0.50 + 0.33*k, 0.0, 0.21), (0.0, 0.0, 1.0), 1, -0.28)
        for k in range(5):
            x = -0.60 + 0.30*k
            blade(a, (x, 0.10, -0.03), (x + 0.04*((k % 3) - 1), 0.33, -0.07), 0.09, FRESH, fine=False)


def create(a):
    for name, build in (('wallbasket', wallbasket), ('townpot', townpot), ('sillblooms', sillblooms)):
        for lod in (0, 1):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
