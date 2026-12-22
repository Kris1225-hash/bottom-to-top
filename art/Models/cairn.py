from pathlib import Path
import runpy
from types import SimpleNamespace
motors = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("motors.py"))))
"""Hard Shoulder FM · group 85 · cairn. The Cairn Six, a hot shooting brake. Only two left, allegedly.

Game axes, metres: +X the driver's side, +Y up, +Z the nose, ground at 0. Expects a module level name motors holding the
functions of art/Models/motors.py. Body paint is live. The colour it was drawn for is kingfisher petrol, 0x0F5B73.

  DOOR      x 0.902  back -0.580  hinge 0.755  top 0.114  sill 0.262  belt 0.873  roof 1.300
  WHEELS    frontL frontR (-+0.795, 0.345, 1.405)   rearL rearR (-+0.795, 0.345, -1.405)   radius 0.345, tyre 0.235 wide, opening 0.392
  PLATES    front (0, 0.335, 2.395) faces +Z, white    rear (0, 0.660, -2.402) faces -Z, yellow    both 0.50 x 0.11
  MIRRORS   x 0.845 to 1.005, y 0.907 to 0.997, z 0.437 to 0.545, inside the door cut so they travel with it
  LAMPS     head (+-0.575, 0.540) and (+-0.434, 0.545), z about 2.30    tail (+-0.652, 0.647) (+-0.664, 0.747) (+-0.676, 0.835), z -2.39
            high brake lamp six blocks on x +-0.173, y 1.419, z -2.293
  SEAMS     drawn on the body side of your cut, at z -0.587 and 0.762 and y 0.253. Rear pillar trim z -0.631 to -0.583
  SHAPE     crisp crease 92 mm under the belt all the way round, flank falls in 20 mm below it. Widest: body 0.940, arches 0.955
Levels 0 and 1 carry the five parts, level 2 is body alone. Nothing here is a separate opening panel but the door you cut.
"""
from math import cos, sin, tau, pi, sqrt

INK, DARK, ZINC, TYRE, SATIN, GLASS = 0x101D28, 0x1D232B, 0x7F9092, 0x14181D, 0xBAC3C1, 0x1B3442
WHITE, YELLOW, AMBER, LAMP, TAIL, CREAM = 0xF4EFE2, 0xFECB4E, 0xF4A12C, 0xFFF4D6, 0xC4211C, 0xEFE3C4
PAINT, SHADE = ('paint', 'auto'), ('paintDark', 'auto')
ZF, ZR, WR, WX, R, HW = 1.405, -1.405, 0.345, 0.795, 0.392, 0.1175

HALF = [(-2.33, 0.868), (-2.20, 0.905), (-1.80, 0.926), (-1.405, 0.936), (-0.95, 0.918), (-0.58, 0.904), (0.10, 0.898), (0.755, 0.908), (1.05, 0.922), (1.405, 0.936), (1.80, 0.918), (2.06, 0.866)]
BELT = [(-2.33, 0.912), (-2.20, 0.920), (-1.405, 0.928), (-0.58, 0.898), (0.10, 0.880), (0.755, 0.873), (1.405, 0.862), (1.80, 0.822), (2.06, 0.766)]
CROWN = [(-2.33, 0.030), (-2.06, 0.014), (0.70, 0.014), (0.98, 0.056), (1.405, 0.046), (1.80, 0.034), (2.06, 0.024)]
WAIST = [(-2.33, 0.62), (-1.405, 0.66), (0.0, 0.60), (1.405, 0.63), (2.06, 0.55)]


def tab(rows, z):
    if z <= rows[0][0]:
        return rows[0][1]
    for (a, u), (b, v) in zip(rows, rows[1:]):
        if z <= b:
            return u + (v - u)*(z - a)/(b - a)
    return rows[-1][1]


def lay(a, faces, inner, key, way=1):
    """Polygons sent as one mesh, each wound to look away from the point inner, or at it with way -1."""
    verts, index = [], []
    for pts in faces:
        n = [0.0, 0.0, 0.0]
        for p, q in zip(pts, pts[1:] + pts[:1]):
            n = [n[0] + (p[1] - q[1])*(p[2] + q[2]), n[1] + (p[2] - q[2])*(p[0] + q[0]), n[2] + (p[0] - q[0])*(p[1] + q[1])]
        m = [sum(p[k] for p in pts)/len(pts) - inner[k] for k in range(3)]
        if way*(n[0]*m[0] + n[1]*m[1] + n[2]*m[2]) < 0:
            pts = pts[::-1]
        index.append(tuple(range(len(verts), len(verts) + len(pts))))
        verts += pts
    a.mesh(verts, index, *key)


# ----------------------------------------------------------------------------
# skin
# ----------------------------------------------------------------------------
def low(z):
    for zc in (ZF, ZR):
        d = abs(z - zc)
        if d <= R + 1e-6:
            return WR + sqrt(max(0.0, R*R - d*d))
    return 0.175


def section(w, b, c, y0, waist, valley):
    """Right half of a body section, sill to centreline: tucked sill, flank, crisp crease 92 mm under the belt with the flank
    falling in below it, shoulder, wing crest, valley, bonnet."""
    p2 = max(waist, y0 + 0.022)
    return [(w - 0.058, y0), (w - 0.024, max(0.30, y0 + 0.010)), (w - 0.016, p2), (w + 0.004, max(b - 0.092, p2 + 0.010)), (w - 0.044, b - 0.014), (w - 0.112, b),
            (0.62*w, b - valley), (0.34*w, b + 0.80*c), (0.0, b + c)]


def profile(z, whole=False):
    """Section at z. whole leaves the wheel openings out, for the far level."""
    return section(tab(HALF, z), tab(BELT, z), tab(CROWN, z), 0.175 if whole else low(z), tab(WAIST, z), 0.012 if z > 0.99 else 0.0)


def bowed(w, b, c, y0, waist, zs, zc):
    """End section whose middle runs ahead of its corners."""
    return [(x, y, zc - (zc - zs)*(x/w)**2) for x, y in section(w, b, c, y0, waist, 0.006)]


NOSE = [(0.866, 0.766, 0.024, 0.175, 0.55, 2.050, 2.085), (0.812, 0.708, 0.017, 0.175, 0.50, 2.160, 2.262), (0.735, 0.640, 0.010, 0.185, 0.435, 2.235, 2.345)]
REAR = [(0.822, 0.888, 0.022, 0.200, 0.60, -2.345, -2.380), (0.870, 0.910, 0.028, 0.190, 0.62, -2.295, -2.330)]


def side(y, z):
    """x of the right flank at height y."""
    pts = profile(z)[:6]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if y <= y1:
            return x0 + (x1 - x0)*min(max((y - y0)/(y1 - y0), 0.0), 1.0)
    return pts[-1][0]


def deck(x, z):
    pts = profile(z)[4:]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if abs(x) >= x1:
            return y0 + (y1 - y0)*min(max((x0 - abs(x))/(x0 - x1), 0.0), 1.0)
    return pts[-1][1]


def front(x, y, h=0.0):
    zc = tab([(0.17, 2.345), (0.24, 2.376), (0.44, 2.376), (0.545, 2.362), (0.64, 2.345)], y)
    return (x, y, zc - (zc - 2.235)*(x/0.735)**2 + h)


def back(x, y, h=0.0):
    return (x, y, -2.380 + 0.035*(x/0.822)**2 - h)


def flank(s):
    return lambda z, y, h=0.0: (s*(side(y, z) + h), y, z)


KEEP = ((0, 1, 2, 3, 4, 5, 6, 7, 8), (0, 2, 3, 5, 8), (0, 2, 5, 8))                                # section points that survive at each level


def cap(a, edge, F, top):
    """Close an end with a grid that keeps the bow of F and lands on every point of the last ring. top is where the deck begins."""
    xs = [p[0] for p in edge[top + 1:]]
    rows = [[edge[j]] + [F(x, edge[j][1]) for x in xs] for j in range(top)] + [edge[top:]]
    for s in (1, -1):
        faces = [[(s*p[0], p[1], p[2]) for p in (u[k], v[k], v[k + 1], u[k + 1])] for u, v in zip(rows, rows[1:]) for k in range(len(xs))]
        lay(a, faces, (0, 0.45, 0), PAINT)


def hull(a, lod):
    zs, n = ([-2.20, -2.06, -1.93, -0.86, -0.58, -0.15, 0.30, 0.755, 0.92, 1.92], 10) if lod == 0 else ([-2.06, -0.58, 0.92], 4) if lod == 1 else ([-1.95, -0.58, 0.92, 1.85], 0)
    for zc in (ZF, ZR) if lod < 2 else ():
        zs += [zc - R - 0.03, zc + R + 0.03] + [zc + R*cos(pi*k/n) for k in range(n + 1)]
    zs.sort()
    keep, whole = KEEP[lod], lod == 2
    rings = [bowed(*r) for r in REAR[:2 - lod//2]] + [[(x, y, z) for x, y in profile(z, whole)] for z in zs] + [bowed(*r) for r in NOSE[lod if lod < 2 else 2:]]
    rings = [[r[k] for k in keep] for r in rings]
    top = keep.index(5)

    def pick(i, band):
        z = (rings[i][-1][2] + rings[i + 1][-1][2])/2
        return (DARK, 'trim') if band >= top and -2.27 < z < 0.97 else PAINT
    motors.loft(a, [motors.ring(r) for r in rings], pick)
    cap(a, rings[-1], front, top)
    cap(a, rings[0], back, top)


def arch(a, zc, s, deep, lod):
    """Flared lip that grows out of the skin, and a dark well behind it."""
    n = 10 if lod == 0 else 4
    xo, ts = tab(HALF, zc) + 0.019, [-0.30] + [pi*k/n for k in range(n + 1)] + [pi + 0.30]

    def P(r, t, x=None):
        y, z = WR + r*sin(t), zc + r*cos(t)
        return (s*(side(y, z) - 0.002 if x is None else x), y, z)
    lip, well, disc = [], [], []
    for t0, t1 in zip(ts, ts[1:]):
        lip += [[P(R, t0, xo), P(R, t1, xo), P(R + 0.030, t1, xo), P(R + 0.030, t0, xo)], [P(R + 0.030, t0, xo), P(R + 0.030, t1, xo), P(R + 0.078, t1), P(R + 0.078, t0)]]
        well.append([P(R, t0, xo), P(R, t1, xo), P(R, t1, deep), P(R, t0, deep)])
        disc.append([P(R, t0, deep), P(R, t1, deep), (s*deep, WR, zc)])
    lay(a, lip, (0, WR, zc), PAINT)
    lay(a, well, (s*0.75, WR, zc), (INK, 'matte'), -1)                                          # looks in at the wheel
    if lod == 0:
        lay(a, disc, (0, WR, zc), (INK, 'matte'))
    else:
        lay(a, [[P(R, t, deep) for t in ts]], (0, WR, zc), (INK, 'matte'))


# ----------------------------------------------------------------------------
# glass
# ----------------------------------------------------------------------------
def house():
    """Greenhouse sections from the tail glass to the scuttle: sill, jewel crease, glass top, gutter, cant rail, roof, crown."""
    base = lambda z: (tab(HALF, z) - 0.085, tab(BELT, z) - 0.008, z)
    foot = lambda pts: [(x, deck(x, z) - 0.006, z) for x, z in pts]
    rows = [foot([(0.795, -2.215), (0.772, -2.250), (0.742, -2.276), (0.700, -2.292), (0.650, -2.302), (0.360, -2.318), (0.0, -2.324)]),
            [base(-2.08), (0.785, 1.100, -2.105), (0.645, 1.298, -2.125), (0.618, 1.346, -2.135), (0.570, 1.378, -2.145), (0.330, 1.409, -2.155), (0.0, 1.417, -2.160)],
            [base(-1.56), (0.790, 1.100, -1.800), (0.655, 1.300, -2.000), (0.628, 1.348, -1.800), (0.580, 1.380, -1.800), (0.330, 1.408, -1.800), (0.0, 1.416, -1.800)]]
    for z, y1, x1, y2, x2, y3, y4, y5, y6 in ((-1.15, 1.085, 0.792, 1.320, 0.660, 1.366, 1.396, 1.424, 1.432), (-0.60, 1.080, 0.780, 1.330, 0.662, 1.372, 1.402, 1.430, 1.438),
                                              (-0.20, 1.075, 0.775, 1.322, 0.660, 1.360, 1.388, 1.414, 1.422)):
        rows.append([base(z), (x1, y1, z), (x2, y2, z), (x2 - 0.026, y3, z), (x2 - 0.072, y4, z), (0.330, y5, z), (0.0, y6, z)])
    rows.append([base(0.150), (0.772, 1.060, 0.150), (0.655, 1.296, 0.150), (0.628, 1.330, 0.142), (0.585, 1.352, 0.135), (0.330, 1.374, 0.125), (0.0, 1.380, 0.120)])
    rows.append(foot([(0.822, 0.790), (0.813, 0.800), (0.800, 0.815), (0.764, 0.850), (0.725, 0.885), (0.400, 0.975), (0.0, 1.012)]))
    return rows


def greenhouse(a, lod):
    keep, own = (((0, 1, 2, 3, 4, 5, 6), range(8)), ((0, 1, 2, 4, 6), (0, 1, 2, 4, 6, 7)), ((0, 2, 4, 6), (0, 1, 2, 4, 6, 7)))[lod]
    rows = [[house()[i][k] for k in keep] for i in own]
    last, roof_, glass = len(rows) - 2, keep.index(4), keep.index(2)

    def pick(i, band):
        if band >= roof_:
            return (GLASS, 'window') if i in (0, last) else PAINT
        if band < glass:
            return PAINT if own[i] < 2 else (GLASS, 'window')                                   # solid rear pillar at every level
        return (DARK, 'trim') if lod == 0 and band == 2 and i >= 2 else PAINT
    motors.loft(a, [motors.ring(r) for r in rows], pick)


# ----------------------------------------------------------------------------
# wheels: twelve turbine vanes round a six sided cap
# ----------------------------------------------------------------------------
def wheel(a, s, zc, lod=0):
    n, c = (20, 10)[lod], (s*WX, WR, zc)
    P = lambda x, r, t: (c[0] + s*x, WR + r*cos(t), zc + r*sin(t))
    T, M, D = (TYRE, 'rubber'), (SATIN, 'metal'), (DARK, 'metal')
    if lod:
        turn = [tau*k/n for k in range(n + 1)]
        lay(a, [[P(-HW, 0.345, t), P(HW, 0.345, t), P(HW, 0.345, u), P(-HW, 0.345, u)] for t, u in zip(turn, turn[1:])], c, T)
        lay(a, [[P(HW, 0.345, t), P(HW, 0.345, u), P(HW - 0.004, 0.240, u), P(HW - 0.004, 0.240, t)] for t, u in zip(turn, turn[1:])], (0, WR, zc), T)
        lay(a, [[P(HW - 0.004, 0.240, t) for t in turn[:-1]]], (0, WR, zc), (DARK, 'metal'))
        lay(a, [[P(-HW, 0.345, t) for t in turn[:-1]]], (c[0]*2, WR, zc), (INK, 'matte'))
        lay(a, [[P(HW + 0.004, 0.030, tau*k/6 - 0.4), P(HW + 0.004, 0.230, tau*k/6 + 0.10), P(HW + 0.004, 0.230, tau*k/6 + 0.62), P(HW + 0.004, 0.030, tau*k/6 + 0.4)] for k in range(6)], (0, WR, zc), M)
        return
    prof = [(-HW, 0.235, T), (-HW + 0.022, 0.345, T), (HW - 0.022, 0.345, T), (HW, 0.312, T), (HW - 0.002, 0.247, M), (HW - 0.020, 0.232, D), (HW - 0.075, 0.215, None)]
    for (x0, r0, key), (x1, r1, _) in zip(prof, prof[1:]):
        faces = [[P(x0, r0, tau*k/n), P(x1, r1, tau*k/n), P(x1, r1, tau*(k + 1)/n), P(x0, r0, tau*(k + 1)/n)] for k in range(n)]
        lay(a, faces, c, key, 1 if key is T else -1)                                            # rim lip and barrel look in at the axle
    for x, r, way, key in ((-HW, 0.235, -1, (INK, 'matte')), (HW - 0.075, 0.215, 1, (INK, 'matte'))):
        lay(a, [[P(x, r, tau*k/n) for k in range(n)]], (c[0] - way*s, WR, zc), key)
    vanes = []
    for k in range(12):
        t = tau*k/12
        u, v, w, q = P(HW - 0.020, 0.046, t - 0.20), P(HW - 0.014, 0.236, t + 0.32), P(HW - 0.050, 0.232, t + 0.62), P(HW - 0.040, 0.046, t + 0.20)
        vanes += [[u, v, w, q], [u, v, P(HW - 0.050, 0.236, t + 0.32), P(HW - 0.050, 0.046, t - 0.20)]]
    lay(a, vanes[::2], (c[0] - s*0.5, WR, zc), M)
    for k in range(12):
        lay(a, [vanes[2*k + 1]], P(HW - 0.03, 0.15, tau*k/12 + 0.35), M)
    a.tube((c[0] + s*(HW - 0.060), WR, zc), (c[0] + s*(HW - 0.006), WR, zc), 0.054, SATIN, 'metal', sides=6, top=0.046)
    a.tube((c[0] + s*(HW - 0.010), WR, zc), (c[0] + s*(HW - 0.001), WR, zc), 0.028, 'paint', 'auto', sides=6)


# ----------------------------------------------------------------------------
# fittings laid on a surface F(u, v, lift)
# ----------------------------------------------------------------------------
def plaque(a, F, pts, h0, h1, inset, key, s=1):
    """Raised plate with sloping sides. pts run round its foot, inset pulls the face in, s=-1 mirrors in u."""
    cu, cv = sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)
    grow = lambda u, v: (u - inset*(u - cu)/max(sqrt((u - cu)**2 + (v - cv)**2), 1e-6), v - inset*(v - cv)/max(sqrt((u - cu)**2 + (v - cv)**2), 1e-6))
    foot = [F(s*u, v, h0) for u, v in pts]
    face = [F(s*p[0], p[1], h1) for p in (grow(u, v) for u, v in pts)]
    n, mid = len(pts), F(s*cu, cv, h1)
    faces = [[mid, face[k], face[(k + 1) % n]] for k in range(n)] + [[foot[k], foot[(k + 1) % n], face[(k + 1) % n], face[k]] for k in range(n)]
    lay(a, faces, F(s*cu, cv, h0 - 0.05), key)


def hexagon(x, y, r, flat=0.0):
    return [(x + r*cos(tau*k/6 + flat), y + r*sin(tau*k/6 + flat)) for k in range(6)]


STONE = [(-0.50, -0.14), (-0.37, -0.50), (0.37, -0.50), (0.50, -0.10), (0.41, 0.36), (0.14, 0.50), (-0.23, 0.47), (-0.45, 0.24)]


def stone(x, y, w, h):
    return [(x + w*u, y + h*v) for u, v in STONE]


def emblem(a, F, x, y, k):
    """Three stones, one on another."""
    for dy, w, h in ((-0.017, 0.056, 0.019), (0.002, 0.042, 0.016), (0.018, 0.027, 0.013)):
        plaque(a, F, stone(x, y + k*dy, k*w, k*h), 0.0, 0.010, 0.002, (SATIN, 'metal'))


def strip(a, F, cols, h, key, edge=0.0):
    """Wide panel laid in columns (u, v low, v high) so it follows the bow. edge closes the top and bottom back to the skin."""
    faces, up, down = [], [], []
    for (u0, a0, b0), (u1, a1, b1) in zip(cols, cols[1:]):
        faces.append([F(u0, a0, h), F(u1, a1, h), F(u1, b1, h), F(u0, b0, h)])
        up.append([F(u0, b0, h), F(u1, b1, h), F(u1, b1, -edge), F(u0, b0, -edge)])
        down.append([F(u0, a0, h), F(u1, a1, h), F(u1, a1, -edge), F(u0, a0, -edge)])
    mid = F(cols[len(cols)//2][0], (cols[0][1] + cols[0][2])/2, -0.30)
    lay(a, faces, mid, key)
    if edge:
        lay(a, up + down, F(cols[len(cols)//2][0], (cols[0][1] + cols[0][2])/2, 0.0), key)


def nose(a):
    # lower mouth, plate, six bar grille in a satin hexagon
    strip(a, front, [(x, 0.222 + 0.05*abs(x)**3, 0.408 - 0.06*abs(x)**2) for x in (-0.610, -0.4557, -0.2499, 0.0, 0.2499, 0.4557, 0.610)], 0.006, (INK, 'trim'))
    a.box((0, 0.335, 2.387), (0.50, 0.11, 0.016), WHITE, 'mark')
    plaque(a, front, [(-0.262, 0.512), (-0.212, 0.432), (0.212, 0.432), (0.262, 0.512), (0.212, 0.598), (-0.212, 0.598)], 0.0, 0.014, 0.004, (SATIN, 'metal'))
    plaque(a, front, [(-0.240, 0.512), (-0.200, 0.447), (0.200, 0.447), (0.240, 0.512), (0.200, 0.583), (-0.200, 0.583)], 0.010, 0.018, 0.002, (INK, 'trim'))
    for k in range(6):
        x = -0.150 + 0.060*k
        a.beam(front(x, 0.452, 0.022), front(x, 0.578, 0.022), 0.013, SATIN, 'metal', depth=0.012)
    emblem(a, front, 0.0, 0.618, 0.62)
    # headlamps: two hexagons a side in a dark leaf
    leaf = [(0.318, 0.512), (0.400, 0.474), (0.600, 0.466), (0.690, 0.500), (0.704, 0.556), (0.655, 0.606), (0.470, 0.614), (0.346, 0.588)]
    for s in (1, -1):
        plaque(a, front, leaf, 0.0, 0.010, 0.006, (DARK, 'trim'), s)
        for x, y, r in ((0.575, 0.540, 0.064), (0.434, 0.545, 0.053)):
            plaque(a, front, hexagon(x, y, r + 0.010), 0.006, 0.020, 0.004, (SATIN, 'metal'), s)
            plaque(a, front, hexagon(x, y, r), 0.016, 0.026, 0.006, (LAMP, 'lamp'), s)
        plaque(a, front, [(0.652, 0.515), (0.684, 0.516), (0.694, 0.553), (0.664, 0.580)], 0.006, 0.018, 0.003, (AMBER, 'mark'), s)
    a.box((0, 0.183, 2.285), (1.30, 0.020, 0.150), INK, 'rubber')                               # splitter


def tail(a):
    # two little cairns of light, three stones each side
    for s in (1, -1):
        plaque(a, back, [(0.500, 0.594), (0.796, 0.594), (0.800, 0.700), (0.776, 0.800), (0.762, 0.884), (0.588, 0.884), (0.560, 0.800), (0.505, 0.705)], 0.0, 0.008, 0.005, (DARK, 'trim'), s)
        for x, y, w, h in CAIRN:
            plaque(a, back, stone(x, y, w, h), 0.004, 0.024, 0.007, (TAIL, 'tail'), s)
    plaque(a, back, [(-0.300, 0.588), (0.300, 0.588), (0.300, 0.732), (-0.300, 0.732)], 0.0, 0.008, 0.004, (DARK, 'trim'))
    a.box((0, 0.660, -2.395), (0.50, 0.11, 0.014), YELLOW, 'mark')
    emblem(a, back, 0.0, 0.806, 1.0)
    a.box((0, 0.518, -2.378), (1.50, 0.040, 0.034), INK, 'rubber')
    strip(a, back, [(x, 0.222, 0.368 - 0.10*x*x) for x in (-0.640, -0.5096, -0.2795, 0.0, 0.2795, 0.5096, 0.640)], 0.010, (INK, 'trim'), 0.010)


def flanks(a):
    for s in (1, -1):
        F = flank(s)
        line = lambda pts, w, key, h=0.003, d=0.008: [a.beam(F(*p, h), F(*q, h), w, key[0], key[1], depth=d) for p, q in zip(pts, pts[1:])]
        for z in (-0.587, 0.762):                                                               # door shuts, just outside the cut
            line([(z, y) for y in (0.255, 0.30, tab(WAIST, z), tab(BELT, z) - 0.085, tab(BELT, z) - 0.016)], 0.011, (DARK, 'trim'))
        line([(-0.587, 0.253), (0.10, 0.253), (0.762, 0.253)], 0.011, (DARK, 'trim'))
        for z0, z1 in ((-0.96, -0.58), (-0.58, 0.10), (0.10, 0.755), (0.755, 0.98)):              # rubber sill with a bright bead on it
            a.beam(F(z0, 0.205, 0.004), F(z1, 0.205, 0.004), 0.050, INK, 'rubber', depth=0.050)
            a.beam(F(z0, 0.238, 0.006), F(z1, 0.238, 0.006), 0.012, SATIN, 'metal', depth=0.016)
        a.box((s*(side(0.800, -0.46) + 0.006), 0.800, -0.46), (0.020, 0.024, 0.130), SATIN, 'metal')
        a.beam((s*0.818, 0.880, 0.505), (s*0.895, 0.940, 0.498), 0.034, DARK, 'trim')            # mirror, wholly behind the raked front of the door
        a.box((s*0.925, 0.952, 0.495), (0.160, 0.090, 0.100), 'paint', 'auto', 0.020)
        a.box((s*0.925, 0.952, 0.442), (0.130, 0.066, 0.010), SATIN, 'metal')


def roof(a, lod):
    """Kick at the end of the roof with the high brake lamp in its edge."""
    if lod == 2:
        lay(a, [[(-0.56, 1.402, -2.08), (0.56, 1.402, -2.08), (0.56, 1.418, -2.27), (-0.56, 1.418, -2.27)]], (0, 1.2, -2.17), SHADE)
        return
    for s in (1, -1):
        top = [[(0.0, 1.420, -2.08), (0.0, 1.434, -2.285)], [(0.36, 1.412, -2.08), (0.36, 1.426, -2.280)], [(0.575, 1.382, -2.07), (0.560, 1.402, -2.235)]]
        low_ = [[(x, y - 0.026, z) for x, y, z in r] for r in top]
        faces = [[top[i][0], top[i][1], top[i + 1][1], top[i + 1][0]] for i in (0, 1)] + [[low_[i][0], low_[i][1], low_[i + 1][1], low_[i + 1][0]] for i in (0, 1)]
        faces += [[top[i][1], top[i + 1][1], low_[i + 1][1], low_[i][1]] for i in (0, 1)] + [[top[2][0], top[2][1], low_[2][1], low_[2][0]]]
        lay(a, [[(s*x, y, z) for x, y, z in f] for f in faces], (s*0.28, 1.401, -2.17), SHADE)
    for k in range(6) if lod == 0 else ():
        a.box((-0.150 + 0.060*k, 1.419, -2.288), (0.046, 0.012, 0.010), TAIL, 'tail')


LOUVRES = ((0.955, -1.715), (0.997, -1.768), (1.039, -1.821))                                 # height and front end of each slot in the rear pillar
GILLS = ((0.500, 0.812), (0.548, 0.828), (0.596, 0.844))                                      # height and rear end of each slot behind the front wheel


def quarter(s):
    """Skin of the rear pillar beside the load bay, as F(z, y, lift)."""
    def F(z, y, h=0.0):
        foot, crest = 0.8263 + 0.040*(z + 2.08), 0.785 + 0.0164*(z + 2.105)
        return (s*(foot + (crest - foot)*(y - 0.915)/0.185 + h), y, z)
    return F


def dress(a):
    """Level 0 only: everything that rewards a slow walk round it."""
    glazed = lambda b, t: motors.pane(b, t)
    y0, y1 = deck(0.0, 1.012) - 0.006, deck(0.400, 0.975) - 0.006
    screen = glazed((y0, 1.012, (y0 - y1)/0.40, -0.0925), (1.380, 0.120, 0.018, 0.015))
    motors.wiper(a, screen, 0.40, 0.03, -0.02, 0.10)
    motors.wiper(a, screen, -0.05, 0.03, -0.40, 0.10)
    motors.wiper(a, glazed((deck(0.0, -2.324) - 0.006, -2.324, 0.033, 0.0167), (1.417, -2.160, 0.024, 0.015)), 0.02, 0.05, 0.34, 0.22)
    zs = (1.06, 1.405, 1.80, 2.04)
    for s in (1, -1):
        P, F = quarter(s), flank(s)
        for y, z1 in LOUVRES:                                                                   # three slots a side, long at the bottom
            plaque(a, P, [(-1.985, y - 0.012), (z1, y - 0.012), (z1 - 0.030, y + 0.012), (-1.985, y + 0.012)], -0.006, 0.010, 0.003, (INK, 'trim'))
            a.beam(P(-1.988, y - 0.017, 0.009), P(z1 + 0.004, y - 0.017, 0.009), 0.012, SATIN, 'metal', depth=0.007)
        for y, z0 in GILLS:
            plaque(a, F, [(z0, y - 0.014), (0.935, y - 0.014), (0.935, y + 0.014), (z0 + 0.024, y + 0.014)], -0.004, 0.007, 0.003, (INK, 'trim'))
            a.beam(F(z0 - 0.003, y - 0.019, 0.006), F(0.938, y - 0.019, 0.006), 0.012, SATIN, 'metal', depth=0.007)
        plaque(a, F, [(0.858, 0.652), (0.935, 0.652), (0.935, 0.670), (0.868, 0.670)], -0.004, 0.010, 0.003, (AMBER, 'mark'))
        for run in ((-1.055, -0.983, -0.86, -0.58, -0.15, 0.30, 0.755, 0.92, 1.055), (-2.19, -2.06, -1.93, -1.80, -1.755)):
            strip(a, F, [(z, 0.700, 0.716) for z in run], 0.006, (CREAM, 'paint'), 0.004)      # coach stripe
        rail = [(s*(tab(HALF, z) - 0.081), tab(BELT, z) - 0.002, z) for z in (-1.56, -1.15, -0.60, -0.20, 0.15, 0.77)]
        for p, q in zip(rail, rail[1:]):
            a.beam(p, q, 0.016, SATIN, 'metal', depth=0.014)
        a.beam((s*0.8215, 0.888, -0.607), (s*0.783, 1.080, -0.607), 0.048, DARK, 'trim', depth=0.012)
        a.beam((s*0.783, 1.080, -0.607), (s*0.665, 1.330, -0.607), 0.048, DARK, 'trim', depth=0.012)
        for xa, xb in ((0.036, 0.060), (0.086, 0.165), (0.136, 0.270)):                         # six ribs up the bonnet, one a cylinder
            at = lambda z: xb + (xa - xb)*(z - 1.06)/0.98
            row = [[(s*(at(z) + d), deck(at(z) + d, z) + h, z) for d, h in ((-0.013, -0.003), (0.0, t), (0.013, -0.003))] for z, t in zip(zs, (0.001, 0.012, 0.012, 0.001))]
            lay(a, [[u[k], u[k + 1], v[k + 1], v[k]] for u, v in zip(row, row[1:]) for k in (0, 1)], (s*0.15, 0.40, 1.5), PAINT)
        for z0, z1 in zip((0.99, 1.405, 1.80), (1.405, 1.80, 2.04)):                            # bonnet shuts, down in the valleys
            x0, x1 = 0.62*tab(HALF, z0), 0.62*tab(HALF, z1)
            a.beam((s*x0, deck(x0, z0) + 0.001, z0), (s*x1, deck(x1, z1) + 0.001, z1), 0.010, DARK, 'trim', depth=0.008)
        a.beam(back(s*0.478, 0.548, 0.001), back(s*0.478, 0.886, 0.001), 0.010, DARK, 'trim', depth=0.008)
        a.beam(back(0.0, 0.552, 0.001), back(s*0.478, 0.552, 0.001), 0.008, DARK, 'trim', depth=0.010)
        plaque(a, back, [(0.590, 0.436), (0.735, 0.436), (0.735, 0.466), (0.590, 0.466)], -0.004, 0.012, 0.004, (AMBER, 'mark'), s)
        plaque(a, back, [(0.450, 0.436), (0.570, 0.436), (0.570, 0.466), (0.450, 0.466)], -0.004, 0.012, 0.004, (CREAM, 'mark'), s)
        a.tube((s*0.470, 0.262, -2.300), (s*0.470, 0.262, -2.402), 0.043, SATIN, 'metal', sides=10)
        a.tube((s*0.470, 0.262, -2.350), (s*0.470, 0.262, -2.404), 0.033, INK, 'matte', sides=10)


CAIRN = ((0.652, 0.647, 0.262, 0.094), (0.664, 0.747, 0.208, 0.080), (0.676, 0.835, 0.146, 0.068))      # each side's three tail lamps


def panel(a, F, pts, h, key, s=1):
    """One flat face on a surface, for the farther levels."""
    lay(a, [[F(s*u, v, h) for u, v in pts]], F(s*pts[0][0], pts[0][1], -0.30), key)


def simple(a, lod):
    """Levels 1 and 2: the same lamps, plates and stripes on the same surfaces, one face each."""
    out = 0.022                                                                                 # the bowed face already clears the flatter ends out here
    for s in (1, -1):
        if lod == 1:
            panel(a, front, [(0.318, 0.512), (0.400, 0.474), (0.600, 0.466), (0.690, 0.500), (0.704, 0.556), (0.655, 0.606), (0.470, 0.614), (0.346, 0.588)], out - 0.014, (DARK, 'trim'), s)
            for x, y, r in ((0.575, 0.540, 0.070), (0.434, 0.545, 0.059)):
                panel(a, front, hexagon(x, y, r), out, (LAMP, 'lamp'), s)
            panel(a, back, [(0.500, 0.594), (0.796, 0.594), (0.776, 0.800), (0.762, 0.884), (0.588, 0.884), (0.560, 0.800)], 0.012, (DARK, 'trim'), s)
            for x, y, w, h in CAIRN:
                panel(a, back, [stone(x, y, w, h)[k] for k in (0, 1, 2, 3, 4, 6)], 0.024, (TAIL, 'tail'), s)
        else:
            panel(a, front, [(0.375, 0.500), (0.640, 0.488), (0.640, 0.592), (0.375, 0.598)], out, (LAMP, 'lamp'), s)
            for x, y, w, h in CAIRN:
                panel(a, back, [(x - 0.5*w, y - 0.5*h), (x + 0.5*w, y - 0.5*h), (x + 0.40*w, y + 0.5*h), (x - 0.40*w, y + 0.5*h)], 0.020, (TAIL, 'tail'), s)
    panel(a, front, [(-0.250, 0.512), (-0.205, 0.440), (0.205, 0.440), (0.250, 0.512), (0.205, 0.590), (-0.205, 0.590)], 0.018, (INK, 'trim'))
    if lod == 2:
        return
    for k in range(6):                                                                          # the six bars still count in a mirror
        x = -0.150 + 0.060*k
        panel(a, front, [(x - 0.009, 0.452), (x + 0.009, 0.452), (x + 0.009, 0.578), (x - 0.009, 0.578)], 0.027, (SATIN, 'metal'))
    strip(a, front, [(x, 0.225, 0.400) for x in (-0.590, 0.0, 0.590)], 0.008, (INK, 'trim'))
    panel(a, front, [(-0.25, 0.28), (0.25, 0.28), (0.25, 0.39), (-0.25, 0.39)], 0.036, (WHITE, 'mark'))
    panel(a, back, [(-0.25, 0.605), (0.25, 0.605), (0.25, 0.715), (-0.25, 0.715)], 0.022, (YELLOW, 'mark'))
    strip(a, back, [(x, 0.215, 0.372) for x in (-0.620, 0.0, 0.620)], 0.010, (INK, 'trim'))
    for s in (1, -1):
        F = flank(s)
        strip(a, F, [(z, 0.180, 0.246) for z in (-0.98, 0.0, 0.98)], 0.016, (INK, 'rubber'))
        strip(a, F, [(z, 0.694, 0.718) for z in (-0.98, -0.58, 0.92)], 0.010, (CREAM, 'paint'))
        for y, z1 in LOUVRES:
            panel(a, quarter(s), [(-1.985, y - 0.013), (z1, y - 0.013), (z1 - 0.030, y + 0.013), (-1.985, y + 0.013)], 0.012, (INK, 'trim'))
        for y, z0 in GILLS:
            panel(a, F, [(z0, y - 0.015), (0.915, y - 0.015), (0.915, y + 0.015), (z0 + 0.024, y + 0.015)], 0.014, (INK, 'trim'))
        panel(a, back, hexagon(0.470, 0.266, 0.043), 0.024, (SATIN, 'metal'), s)
        a.box((s*0.925, 0.952, 0.495), (0.160, 0.090, 0.100), 'paint', 'auto')


def cairn(a, lod):
    a.asset('cairn', lod)
    hull(a, lod)
    greenhouse(a, lod)
    roof(a, lod)
    if lod == 0:
        nose(a)
        tail(a)
        flanks(a)
        dress(a)
    else:
        simple(a, lod)
    if lod == 2:
        for s in (1, -1):
            for z in (ZF, ZR):
                a.box((s*(WX + 0.055), WR, z), (2*HW, 2*WR, 0.625), TYRE, 'rubber')             # 30 mm proud of the closed flank
        return
    for s in (1, -1):
        arch(a, ZF, s, 0.520, lod)
        arch(a, ZR, s, 0.620, lod)
    for name, s, z in (('frontL', -1, ZF), ('frontR', 1, ZF), ('rearL', -1, ZR), ('rearR', 1, ZR)):
        a.part(name, (s*WX, WR, z))
        wheel(a, s, z, lod)
    a.part('body', (0, 0, 0))


def create(a):
    for lod in (0, 1, 2):
        cairn(a, lod)
