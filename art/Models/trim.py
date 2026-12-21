"""Bottom to Top · group 27 · driver's seats and door trim: seat_road / _sport / _classic / _work and panel_road / _sport / _classic / _work.

Axes: +X right, +Y up, +Z ahead. Each model is level 0, one part 'body' at (0, 0, 0).

Seats: origin at the occupant's hip joint. Cushion x +-0.247, top y -0.086 under the hips (bolsters stand a little
higher at the sides), underside y -0.194, z -0.182..0.366. The backrest's front face passes (y 0.09, z -0.128) and
(y 0.475, z -0.194); it is authored in a tilted frame (s up the back, t out of its face). Headrest y 0.543..0.752,
x +-0.14. Nothing below y -0.215 or behind z -0.32.

Panels: the right-hand door's inner trim. Outer shell plane x = 0; everything stands into the cabin towards -X,
no further than x -0.105. z -0.45 (rear) .. 0.45 (front, the hinge edge), y 0..0.536. The card is a solid slab 38 mm
thick with a chamfered edge; its mating face is at x = 0. Inner release at (z 0.19, y 0.392).
"""
from math import cos, sin, tau, sqrt

INK, INK2, GRAPH, DIAL, ALU, AMBER, RED, MAHOG, ELM = 0x172129, 0x253440, 0x394650, 0xEDE7CC, 0x91A29F, 0xE69132, 0xD64C3B, 0x714433, 0xBB8856
BLACK, CHROME, BLUE, TEAL, RUBBER = 0x0B0E11, 0xC9D2D6, 0x2F6FB5, 0x2E8B8A, 0x14181B


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def box(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents; skip any of the faces x (x0), X (x1), y, Y, z, Z."""
    c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    f = {'x': [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], 'X': [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
         'y': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], 'Y': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         'z': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], 'Z': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
    for k, pts in f.items():
        if k not in skip:
            out(a, pts, c, *key)


def loft_x(a, stations, tone, caps=(True, True)):
    """Skin between (x, profile) stations, each profile the same count of (y, z) points. tone(band, side) -> key.
    A last station with a shrunken profile makes a chamfered end. caps closes the first / last station."""
    rings = [[(x, y, z) for y, z in prof] for x, prof in stations]
    n = len(rings[0])
    cen = lambda r: tuple(sum(p[i] for p in r) / len(r) for i in range(3))
    for l in range(len(rings) - 1):
        ref = cen(rings[l] + rings[l + 1])
        for i in range(n):
            j = (i + 1) % n
            out(a, [rings[l][i], rings[l][j], rings[l + 1][j], rings[l + 1][i]], ref, *tone(l, i))
    whole = cen([p for r in rings for p in r])
    for flag, l in ((caps[0], 0), (caps[1], len(rings) - 1)):
        if flag:
            r = rings[l]
            for k in range(1, n - 1):
                out(a, [r[0], r[k], r[k + 1]], whole, *tone(min(l, len(rings) - 2), -1))


def shrink(prof, f):
    cy, cz = sum(p[0] for p in prof) / len(prof), sum(p[1] for p in prof) / len(prof)
    return [(cy + (y - cy) * f, cz + (z - cz) * f) for y, z in prof]


def stud_x(a, x0, x1, cy, cz, r, n, key, cap=None, ph=0.0):
    """Round boss on the door standing from x0 out to x1 (towards the cabin), with a cap facing the cabin."""
    ring0 = [(x0, cy + r*cos(tau*k/n + ph), cz + r*sin(tau*k/n + ph)) for k in range(n)]
    ring1 = [(x1, y, z) for _, y, z in ring0]
    ref = ((x0 + x1) / 2 + 0.2, cy, cz)
    axis = ((x0 + x1) / 2, cy, cz)
    for k in range(n):
        j = (k + 1) % n
        out(a, [ring0[k], ring0[j], ring1[j], ring1[k]], axis, *key)
    for k in range(1, n - 1):
        out(a, [ring1[0], ring1[k], ring1[k + 1]], ref, *(cap or key))


# ----------------------------------------------------------------------------
# seats
# ----------------------------------------------------------------------------
Y0, Z0 = -0.10, -0.0954                                                                        # foot of the backrest's front face
UY, UZ = 0.9856, -0.1689                                                                       # up the back


def BF(s, t):
    """Backrest frame to (y, z): s up the back from its foot, t out of its front face."""
    return (Y0 + UY*s - UZ*t, Z0 + UZ*s + UY*t)


SEATS = {
    'road': dict(centre=0x151D24, side=INK2, edge=0x33434F, seam=0x4A5964, accent=AMBER, metal=(BLACK, 'matte'), raise_=0.016, wing=0.022),
    'sport': dict(centre=0x0F1418, side=0x1A232B, edge=0x2A363F, seam=RED, accent='paint', metal=(ALU, 'metal'), raise_=0.034, wing=0.048),
    'classic': dict(centre=0x432820, side=0x6A3E2A, edge=0x8A5A3C, seam=0x9A6A48, accent=CHROME, metal=(CHROME, 'metal'), raise_=0.010, wing=0.014),
    'work': dict(centre=0x20282E, side=GRAPH, edge=0x4A5860, seam=TEAL, accent=BLUE, metal=(BLUE, 'paint'), raise_=0.014, wing=0.018),
}


def seat(a, kind):
    S = SEATS[kind]
    Cn, Sd, Ed, Sm = (S['centre'], 'matte'), (S['side'], 'matte'), (S['edge'], 'matte'), (S['seam'], 'matte')
    up = S['raise_']
    # cushion: dark centre panel between two raised bolsters whose outer ends are chamfered
    Pc = [(-0.194, -0.182), (-0.194, 0.335), (-0.165, 0.366), (-0.115, 0.366), (-0.090, 0.340), (-0.086, 0.110), (-0.086, -0.182)]
    Pb = [(y + (up if y > -0.12 else 0.0), z) for y, z in Pc]
    loft_x(a, [(-0.15, Pc), (0.15, Pc)], lambda l, i: Cn if i in (4, 5) else Sd, caps=(False, False))
    for s in (-1, 1):
        loft_x(a, [(s*0.15, Pb), (s*0.222, Pb), (s*0.247, shrink(Pb, 0.86))], lambda l, i: Ed if l == 1 else Sd)
    # backrest: centre panel and forward-standing side bolsters, top rolled over
    wing = S['wing']
    Bc = [BF(0.0, 0.0), BF(0.56, 0.0), BF(0.60, -0.020), BF(0.609, -0.050), BF(0.59, -0.085), BF(0.0, -0.085)]
    Bb = [BF(0.0, wing), BF(0.55, wing), BF(0.60, wing - 0.024), BF(0.609, -0.050), BF(0.59, -0.085), BF(0.0, -0.085)]
    loft_x(a, [(-0.15, Bc), (0.15, Bc)], lambda l, i: Cn if i == 0 else Sd, caps=(False, False))
    for s in (-1, 1):
        loft_x(a, [(s*0.15, Bb), (s*0.222, Bb), (s*0.247, shrink(Bb, 0.88))], lambda l, i: Ed if l == 1 else Sd)
    # stitched bands and flutes, 1.5 mm proud of the centre panels
    e = 0.0015
    if kind == 'classic':
        bands, flutes = (0.14, 0.28, 0.42), (-0.075, 0.0, 0.075)                               # blocked leather: a grid
    elif kind == 'sport':
        bands, flutes = (0.20, 0.40), (-0.05, 0.05)
    else:
        bands, flutes = (0.12, 0.24, 0.36, 0.48), ()
    for sb in bands:
        (y0, z0), (y1, z1) = BF(sb - 0.004, e), BF(sb + 0.004, e)
        out(a, [(-0.148, y0, z0), (0.148, y0, z0), (0.148, y1, z1), (-0.148, y1, z1)], (0, 0.2, -1.0), *Sm)
    for xf in flutes:
        (y0, z0), (y1, z1) = BF(0.02, e), BF(0.54, e)
        out(a, [(xf - 0.003, y0, z0), (xf + 0.003, y0, z0), (xf + 0.003, y1, z1), (xf - 0.003, y1, z1)], (0, 0.2, -1.0), *Sm)
    for xf in (flutes or (-0.075, 0.075)):                                                     # seams along the cushion
        out(a, [(xf - 0.003, -0.086 + e, -0.14), (xf + 0.003, -0.086 + e, -0.14), (xf + 0.003, -0.086 + e, 0.10),
                (xf - 0.003, -0.086 + e, 0.10)], (0, -1.0, 0), *Sm)
    topy = lambda z: -0.086 if z <= 0.11 else -0.086 - (z - 0.11) * 0.004 / 0.23                # the cushion's top surface
    for zf in ((0.0, 0.20) if kind != 'road' else (0.20,)):                                    # bands across the cushion
        ya, yb = topy(zf - 0.004) + e, topy(zf + 0.004) + e
        out(a, [(-0.148, ya, zf - 0.004), (0.148, ya, zf - 0.004), (0.148, yb, zf + 0.004), (-0.148, yb, zf + 0.004)], (0, -1.0, 0), *Sm)
    # headrest with chamfered ends; on stalks, except the sport seat's which grows straight out of the shell
    foot = 0.612 if kind == 'sport' else 0.655
    top = 0.868 if kind != 'classic' else 0.800
    Hp = [BF(foot, -0.012), BF(top - 0.028, -0.012), BF(top, -0.030), BF(top, -0.058), BF(top - 0.028, -0.072), BF(foot, -0.072)]
    hw = 0.14 if kind != 'sport' else 0.125
    loft_x(a, [(-hw, shrink(Hp, 0.84)), (-hw + 0.022, Hp), (hw - 0.022, Hp), (hw, shrink(Hp, 0.84))],
           lambda l, i: Cn if (i == 0 and l == 1) else (Ed if l != 1 else Sd))
    if kind != 'sport':
        for x in (-0.06, 0.06):
            (ya, za), (yb, zb) = BF(0.585, -0.045), BF(0.665, -0.045)
            a.beam((x, ya, za), (x, yb, zb), 0.014, *S['metal'])
    else:
        # shoulder wings with harness slots through the upper back
        for s in (-1, 1):
            Wp = [BF(0.40, 0.03), BF(0.60, 0.03), BF(0.60, 0.085), BF(0.50, 0.095), BF(0.40, 0.07)]
            loft_x(a, [(s*0.165, Wp), (s*0.232, Wp), (s*0.247, shrink(Wp, 0.85))], lambda l, i: Ed if l == 1 else Sd)
            (y0, z0), (y1, z1) = BF(0.47, e), BF(0.545, e)
            out(a, [(s*0.045, y0, z0), (s*0.105, y0, z0), (s*0.105, y1, z1), (s*0.045, y1, z1)], (0, 0.2, -1.0), BLACK, 'matte')
        for s in (-1, 1):                                                                      # body-colour piping down the bolster fronts
            (y0, z0), (y1, z1) = BF(0.03, wing + e), BF(0.53, wing + e)
            out(a, [(s*0.152, y0, z0), (s*0.160, y0, z0), (s*0.160, y1, z1), (s*0.152, y1, z1)], (0, 0.2, -1.0), 'paint', 'paint')
    if kind == 'work':                                                                         # a blue band across the shoulders and a teal one at the knee
        (y0, z0), (y1, z1) = BF(0.50, e), BF(0.53, e)
        out(a, [(-0.148, y0, z0), (0.148, y0, z0), (0.148, y1, z1), (-0.148, y1, z1)], (0, 0.2, -1.0), BLUE, 'paint')
    if kind == 'road':                                                                         # one amber thread across the shoulders
        (y0, z0), (y1, z1) = BF(0.515, e), BF(0.523, e)
        out(a, [(-0.148, y0, z0), (0.148, y0, z0), (0.148, y1, z1), (-0.148, y1, z1)], (0, 0.2, -1.0), AMBER, 'paint')
    # runners under the cushion, recline wheel and slide lever on the door side
    for x in (-0.19, 0.19):
        box(a, x - 0.02, x + 0.02, -0.215, -0.194, -0.17, 0.33, (BLACK, 'metal'), skip='Y')
    a.tube((0.236, -0.105, -0.125), (0.251, -0.105, -0.125), 0.032, S['metal'][0], S['metal'][1], sides=8)
    a.beam((0.243, -0.165, 0.02), (0.244, -0.150, 0.24), 0.012, *S['metal'])
    a.box((0.243, -0.148, 0.25), (0.014, 0.022, 0.04), S['edge'] if kind != 'work' else BLUE, 'matte')


# ----------------------------------------------------------------------------
# door panels (right-hand door, seen from the cabin: faces look towards -X)
# ----------------------------------------------------------------------------
PANELS = {
    'road': dict(card=INK2, edge=0x33434F, pad=INK, trim=GRAPH, metal=(GRAPH, 'matte'), lever=(ALU, 'metal'), accent=('paint', 'paint')),
    'sport': dict(card=0x1A232B, edge=0x2A363F, pad=0x12181D, trim=0x232E37, metal=(ALU, 'metal'), lever=(ALU, 'metal'), accent=('paint', 'paint')),
    'classic': dict(card=0x6A3E2A, edge=0x8A5A3C, pad=0x432820, trim=ELM, metal=(CHROME, 'metal'), lever=(CHROME, 'metal'), accent=(ELM, 'paint')),
    'work': dict(card=GRAPH, edge=0x53616A, pad=0x2E3940, trim=0x222B31, metal=(BLUE, 'paint'), lever=(ALU, 'metal'), accent=(TEAL, 'paint')),
}


def rect(y0, y1, z0, z1, c=0.0):
    """Rectangle in (y, z); with c, its corners are cut by c."""
    if c <= 0:
        return [(y0, z0), (y0, z1), (y1, z1), (y1, z0)]
    return [(y0, z0 + c), (y0, z1 - c), (y0 + c, z1), (y1 - c, z1), (y1, z1 - c), (y1, z0 + c), (y1 - c, z0), (y0 + c, z0)]


def pad_x(a, xs, h, y0, y1, z0, z1, c, key, edge, corner=0.0):
    """Chamfered pad standing h into the cabin from the surface at xs. Returns the x of its face."""
    xf = xs - h
    loft_x(a, [(xs, rect(y0, y1, z0, z1, corner)), (xf + c, rect(y0, y1, z0, z1, corner)), (xf, rect(y0 + c, y1 - c, z0 + c, z1 - c, corner))],
           lambda l, i: (edge if l == 1 else key) if i >= 0 else key, caps=(False, True))
    return xf


def panel(a, kind):
    P = PANELS[kind]
    K, E, D, T = (P['card'], 'matte'), (P['edge'], 'matte'), (P['pad'], 'matte'), (P['trim'], 'matte')
    xs = -0.038
    # the card: a solid slab with cut corners and a chamfered inner edge; its mating face lies on the shell at x = 0
    loft_x(a, [(0.0, rect(0.0, 0.528, -0.45, 0.45, 0.03)), (xs + 0.008, rect(0.0, 0.528, -0.45, 0.45, 0.03)),
               (xs, rect(0.008, 0.520, -0.442, 0.442, 0.03))], lambda l, i: (E if l == 1 else K) if i >= 0 else K)
    # weather strip capping the card's top edge to y 0.536, standing a little proud of it into the cabin
    box(a, -0.044, -0.002, 0.518, 0.536, -0.42, 0.42, (RUBBER, 'rubber'))
    # upper padded roll under the window, with a narrow accent line through it
    xr = pad_x(a, xs, 0.016, 0.415, 0.505, -0.425, 0.425, 0.008, D, E)
    ya = 0.452 if kind != 'classic' else 0.430
    hb = 0.006 if kind != 'classic' else 0.022                                                 # the classic's is a broad wood capping
    box(a, xr - 0.003, xr, ya, ya + 2*hb, -0.40, 0.40, P['accent'], skip='X')
    if kind == 'classic':
        for z, ln in ((-0.36, 0.30), (-0.02, 0.22), (0.16, 0.20)):                             # figure in the wood
            out(a, [(xr - 0.0045, ya + 0.012, z), (xr - 0.0045, ya + 0.020, z + 0.3*ln), (xr - 0.0045, ya + 0.016, z + ln),
                    (xr - 0.0045, ya + 0.010, z + 0.4*ln)], (0.2, ya, z), MAHOG, 'paint')
    # armrest with a pull: a deep chamfered pad, hollowed on top
    xa = pad_x(a, xs, 0.056, 0.205, 0.272, -0.27, 0.21, 0.010, D, E)
    box(a, xa + 0.008, xs - 0.006, 0.2725, 0.2735, -0.20, 0.14, (BLACK, 'matte'), skip='yxXzZ')   # shadowed grip recess on top
    if kind == 'sport':
        a.beam((xs - 0.004, 0.33, -0.06), (xs - 0.030, 0.30, 0.10), 0.022, RED, 'matte', depth=0.004)   # fabric pull strap
        box(a, xs - 0.008, xs, 0.318, 0.342, -0.075, -0.045, P['metal'], skip='X')
    elif kind == 'work':
        a.tube((xs - 0.040, 0.335, -0.16), (xs - 0.040, 0.335, 0.06), 0.012, ALU, 'metal', sides=6)      # robust grab handle
        for z in (-0.15, 0.05):
            box(a, xs - 0.040, xs, 0.323, 0.347, z - 0.012, z + 0.012, P['metal'], skip='X')
    # inner release at (z 0.19, y 0.392): a dished plate with a lever
    xp = pad_x(a, xs, 0.006, 0.362, 0.422, 0.125, 0.255, 0.004, (BLACK, 'matte'), P['metal'], corner=0.01)
    a.beam((xp - 0.006, 0.392, 0.145), (xp - 0.012, 0.392, 0.238), 0.022, P['lever'][0], P['lever'][1], depth=0.006)
    stud_x(a, xp, xp - 0.008, 0.392, 0.150, 0.010, 6, P['lever'])
    # window: a winder on road, classic and work; a pair of switches on the sport
    if kind == 'sport':
        xw = pad_x(a, xa, 0.004, 0.222, 0.256, 0.05, 0.16, 0.003, (BLACK, 'matte'), P['metal'])
        for z in (0.08, 0.13):
            box(a, xw - 0.006, xw, 0.228, 0.250, z - 0.016, z + 0.016, (ALU, 'metal'), skip='X')
    else:
        wy, wz = 0.335, -0.02 if kind != 'work' else 0.20
        if kind == 'work':
            wy, wz = 0.300, 0.30
        stud_x(a, xs, xs - 0.014, wy, wz, 0.024, 8, P['lever'] if kind == 'classic' else P['metal'])
        a.beam((xs - 0.016, wy, wz), (xs - 0.020, wy - 0.045, wz - 0.060), 0.016, P['lever'][0], P['lever'][1], depth=0.006)
        stud_x(a, xs - 0.020, xs - 0.046, wy - 0.045, wz - 0.060, 0.012, 6, (BLACK, 'matte') if kind != 'classic' else (0x432820, 'paint'))
    # lower door: speaker grille on road and sport, a stitched map pocket on the classic, a deep open bin on the work
    if kind in ('road', 'sport'):
        gy, gz, gr = 0.105, 0.25, 0.075
        stud_x(a, xs, xs - 0.008, gy, gz, gr, 12, P['metal'] if kind == 'sport' else T, cap=(BLACK, 'matte'))
        for dy in (-0.04, -0.013, 0.013, 0.04):                                                # slats across the grille
            w = sqrt(gr*gr*0.72 - dy*dy)
            box(a, xs - 0.0115, xs - 0.008, gy + dy - 0.004, gy + dy + 0.004, gz - w, gz + w, T if kind == 'road' else (0x2A363F, 'matte'),
                skip='X')
        box(a, xs - 0.020, xs, 0.03, 0.15, -0.36, 0.10, D, skip='XY')                           # shallow pocket behind it
        box(a, xs - 0.019, xs - 0.001, 0.148, 0.149, -0.355, 0.095, (BLACK, 'matte'), skip='yxXzZ')
        box(a, xs - 0.003, xs, 0.176, 0.184, -0.42, 0.42, P['accent'], skip='X')                # narrow exterior-colour line
    elif kind == 'classic':
        xk = pad_x(a, xs, 0.014, 0.035, 0.165, -0.37, 0.33, 0.006, D, E, corner=0.02)
        for y in (0.050, 0.150):                                                               # stitched edges of the pocket
            out(a, [(xk - 0.0015, y, -0.34), (xk - 0.0015, y + 0.004, -0.34), (xk - 0.0015, y + 0.004, 0.30), (xk - 0.0015, y, 0.30)],
                (0.2, y, 0), 0x9A6A48, 'matte')
        box(a, xk - 0.003, xk, 0.158, 0.166, -0.36, 0.32, P['metal'], skip='X')                 # chrome pocket rail
    else:
        box(a, xs - 0.060, xs, 0.02, 0.17, -0.38, 0.20, T, skip='XY')                           # robust bin
        box(a, xs - 0.057, xs - 0.003, 0.166, 0.167, -0.375, 0.195, (BLACK, 'matte'), skip='yxXzZ')
        box(a, xs - 0.064, xs - 0.060, 0.14, 0.17, -0.38, 0.20, P['accent'], skip='X')          # teal lip
        box(a, xs - 0.004, xs, 0.0, 0.10, 0.24, 0.43, (ALU, 'metal'), skip='X')                 # kick plate at the front foot


def create(a):
    for kind in ('road', 'sport', 'classic', 'work'):
        a.asset('seat_' + kind, 0)
        a.part('body', (0.0, 0.0, 0.0))
        seat(a, kind)
    for kind in ('road', 'sport', 'classic', 'work'):
        a.asset('panel_' + kind, 0)
        a.part('body', (0.0, 0.0, 0.0))
        panel(a, kind)
