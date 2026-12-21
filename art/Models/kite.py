"""Hard Shoulder FM · group 74 · Kite, the police observer that comes sideways round the steeple.

Game axes, metres: +Y up, +Z the nose. Looking along +Z, +X is on the right, so +X is the pilot's right hand.

  kite   levels 0 1 2   parts body, main, tail and eye at every level. Skids stand on y 0, main shaft over the origin.

The hull is one skin from the nose to the end of the boom. Glass, seals, shut lines, coachline and checks are cut into that
skin rather than laid over it, so none of them can flicker. Only the lens of the eye uses 'lamp'; nothing else gives light.
"""
from math import cos, sin, sqrt, pi, tau

MAIN, TAIL, EYE = (0, 3.02, 0), (0.32, 2.80, -6.38), (0, 0.56, 2.25)

# Hardpoints, asset metres. "out" is the way a face looks, "runs" the way a line of type reads, "up" the tops of its letters.
HARDPOINTS = {
    # Pivots. Leading edges are cut for a main blade over the nose moving towards +X and a top tail blade moving towards +Z.
    'main': dict(pivot=MAIN, axis=(0, 1, 0), radius=5.20, blades=4, disc_height=3.02),
    'tail': dict(pivot=TAIL, axis=(1, 0, 0), radius=0.68, blades=4),
    'eye': dict(pivot=EYE, radius=0.235, lens=(0, 0.56, 2.432), lens_radius=0.13, out=(0, 0, 1)),
    # Flat, empty label areas. Size is along "runs" by along "up".
    'side_right': dict(centre=(1.0, 1.19, -0.05), out=(1, 0, 0), runs=(0, 0, 1), up=(0, 1, 0), size=(1.38, 0.30)),
    'side_left': dict(centre=(-1.0, 1.19, -0.05), out=(-1, 0, 0), runs=(0, 0, -1), up=(0, 1, 0), size=(1.38, 0.30)),
    'belly_across': dict(centre=(0, 0.603, 0.12), out=(0, -1, 0), runs=(-1, 0, 0), up=(0, 0, 1), size=(0.92, 1.62)),
    'belly_along': dict(centre=(0, 0.603, 0.12), out=(0, -1, 0), runs=(0, 0, 1), up=(1, 0, 0), size=(1.62, 0.92)),
    # Painted patches waiting for running lights
    'port_red': (-1.28, 1.890, -5.49), 'starboard_green': (1.28, 1.890, -5.49), 'tail_white': (0, 1.985, -6.66),
    'fin_beacon': (0, 3.398, -6.85), 'belly_beacon': (0, 0.600, -1.06), 'landing_white': (0, 0.632, 1.56),
    # For a faint instrument light on the crew at night, if you want one: just aft of the panel, shining aft
    'panel_glow': dict(centre=(0, 1.32, 1.88), out=(0, 0, -1)), 'helmets': ((-0.43, 1.79, 1.27), (0.43, 1.79, 1.27)),
    # Heights above the ground the skids stand on
    'clearance': dict(belly=0.603, eye=0.335, cross_tubes=0.525, step=0.300, blades=2.97, tail_blades=2.12),
}

YELLOW, ROYAL, NAVY = (0xFBCB12, 'auto'), (0x1C4DBE, 'auto'), (0x0F2145, 'auto')
LINE, LID = (0xF4EFE2, 'auto'), (0x1A3568, 'auto')
GLASS, SEAL, SILL = (0x234457, 'window'), (0x141C24, 'trim'), (0x1D232B, 'trim')
INK, BLACK, GRAPHITE = (0x1D232B, 'metal'), (0x12171C, 'metal'), (0x2A333B, 'paint')
ZINC, SILVER, HOT, SOOT = (0x8FA1A5, 'metal'), (0xB7C8CD, 'metal'), (0x7A6552, 'metal'), (0x0D1013, 'matte')
TIP, CREAM, TEAL = (0xFFD21E, 'paint'), (0xF4EFE2, 'paint'), (0x3FA9A2, 'paint')
RED, GREEN = (0xD8322A, 'paint'), (0x2FA65A, 'paint')
CAVE, TRIM, SEAT, SUIT = (0x1A222B, 'matte'), (0x33414D, 'matte'), (0x3B4A57, 'matte'), (0x35568A, 'matte')
SHADE, VEST, SKIN = (0x2A3C4A, 'trim'), (0xE9782B, 'matte'), (0xAE7150, 'matte')

# On this aircraft 'window' draws as a solid mirror of the sky. So the panes are cut open, with a dark return into the frame
# and a furnished cabin behind, and 'window' stays only where glass would flash: a strip along the top of every pane and a
# few glints. If the kite's window faces ever go through a see-through pass like the cars' glass, set this True and every
# pane is one full sheet again.
SHEET_GLASS = True

UP, DOWN, AHEAD, ASTERN, RIGHT = (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1), (1, 0, 0)


# ----------------------------------------------------------------------------
# tools
# ----------------------------------------------------------------------------
def add(p, q, k=1.0):
    return (p[0] + k*q[0], p[1] + k*q[1], p[2] + k*q[2])


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    d = sqrt(dot(p, p))
    return (p[0]/d, p[1]/d, p[2]/d)


def middle(pts):
    return tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))


def mix(p, q, t):
    return tuple(u + (v - u)*t for u, v in zip(p, q))


def turned(pts, toward):
    """The polygon wound so that it looks along toward."""
    n = (0, 0, 0)
    for p, q in zip(pts, pts[1:] + pts[:1]):
        n = add(n, cross(p, q))
    return pts if dot(n, toward) > 0 else pts[::-1]


def poly(a, pts, toward, col, mat='matte'):
    """Flat polygon with any number of sides, turned to look along toward."""
    a.mesh(turned(list(pts), toward), [tuple(range(len(pts)))], col, mat)


def facet(a, pts, toward, col, mat='matte'):
    """One polygon of 3 or 4 points turned to look along toward. Repeated points are dropped and a warped quad is
    split along the diagonal that stands proud."""
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-10 for r in p):
            p.append(q)
    if len(p) < 3:
        return
    n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if dot(n, toward) < 0:
        p.reverse()
        n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if len(p) == 4:
        d = dot(n, sub(p[3], p[0])) / (sqrt(dot(n, n)) or 1.0)
        if abs(d) > 5e-5:
            for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3))):
                a.face([p[i] for i in t], col, mat)
            return
    a.face(p, col, mat)


SIDES = dict(B=(0, 2, 3, 1), F=(4, 5, 7, 6), L=(0, 4, 6, 2), R=(1, 3, 7, 5), U=(2, 6, 7, 3), D=(0, 1, 5, 4))


def slab(a, at, u0, u1, v0, v1, d0, d1, col, mat='matte', skip=''):
    """Box in the right-handed frame of at(u, v, d). skip drops faces: L R at u0 u1, D U at v0 v1, B F at d0 d1."""
    v = [at(x, y, z) for z in (d0, d1) for y in (v0, v1) for x in (u0, u1)]
    a.mesh(v, [q for k, q in SIDES.items() if k not in skip], col, mat)


def block(a, x0, x1, y0, y1, z0, z1, col, mat='matte', skip=''):
    slab(a, lambda x, y, z: (x, y, z), min(x0, x1), max(x0, x1), y0, y1, z0, z1, col, mat, skip)


def turn(a, c, n, prof, sides, spin=0.5):
    """Surface turned about the axis n through c. prof is [(along, radius, (colour, material) of the band starting here)],
    run from the back centre, out, forwards and in to the front centre so every face looks outwards."""
    n = unit(n)
    e = unit(cross((0, 0, 1) if abs(n[1]) > 0.9 else (0, 1, 0), n))
    f = cross(n, e)

    def rim(o, r):
        return [add(add(add(c, n, o), e, r*cos(tau*(k + spin)/sides)), f, r*sin(tau*(k + spin)/sides)) for k in range(sides)]

    for (o0, r0, key), (o1, r1, _) in zip(prof, prof[1:]):
        if key is None:
            continue
        faces = []
        for k in range(sides):
            j = (k + 1) % sides
            faces.append((k, sides + j, sides + k) if r0 == 0 else (k, j, sides + k) if r1 == 0 else
                         (k, j, sides + j, sides + k))
        a.mesh(rim(o0, r0) + rim(o1, r1), faces, *key)


def loft(a, loops, key, ends=(True, True), shut=True):
    """Skin over equal loops of a roughly convex section. key is one finish, or key(i, k) for side k of band i, None to leave
    that one open. shut=False leaves out the side from the last point back to the first."""
    n, pick = len(loops[0]), key if callable(key) else (lambda i, k: key)
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = middle(list(p) + list(q))
        for k in range(n if shut else n - 1):
            pts, finish = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], pick(i, k)
            if finish:
                facet(a, pts, sub(middle(pts), c), *finish)
    if ends[0]:
        poly(a, loops[0], sub(middle(loops[0]), middle(loops[1])), *pick(0, 0))
    if ends[1]:
        poly(a, loops[-1], sub(middle(loops[-1]), middle(loops[-2])), *pick(len(loops) - 2, 0))


def pipe(a, path, wide, r, sides, key, ends=(True, True)):
    """Round bar bent along a path that lies in one plane; wide is the unit normal of that plane."""
    loops = []
    for i, p in enumerate(path):
        n = cross(wide, unit(sub(path[min(i + 1, len(path) - 1)], path[max(i - 1, 0)])))
        loops.append([add(add(p, wide, r*cos(tau*(k + 0.5)/sides)), n, r*sin(tau*(k + 0.5)/sides)) for k in range(sides)])
    loft(a, loops, key, ends)


def split(poly_, f):
    """Cut a convex polygon where f(p) = 0. Returns (part below, part above), None for an empty part. Points within 4 mm
    of the cut count as on it, so a cut never leaves a sliver."""
    near, far, e = [], [], 0.004
    for p, q in zip(poly_, poly_[1:] + poly_[:1]):
        d, g = f(p), f(q)
        if d < e:
            near.append(p)
        if d > -e:
            far.append(p)
        if d*g < 0 and min(abs(d), abs(g)) >= e:
            m = mix(p, q, d/(d - g))
            near.append(m)
            far.append(m)
    near = near if len(near) > 2 and min(f(p) for p in near) <= -e else None
    far = far if len(far) > 2 and max(f(p) for p in far) >= e else None
    return (near, far) if near or far else (poly_, None)


def carve(poly_, sides):
    """The part of a convex polygon inside every f(p) < 0, or None, and a list of what is left over."""
    if any(min(f(p) for p in poly_) > -0.004 for f in sides):
        return None, [poly_]
    off = []
    for f in sides:
        poly_, out = split(poly_, f)
        if out:
            off.append(out)
        if not poly_:
            break
    return poly_, off


def proud(pts):
    """A warped quad as two triangles along the diagonal that stands proud, any other polygon as it is."""
    if len(pts) == 4:
        n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
        d = dot(n, sub(pts[3], pts[0])) / (sqrt(dot(n, n)) or 1.0)
        if abs(d) > 5e-5:
            return [[pts[i] for i in t] for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [pts]


def twin(pts, key):
    """A polygon of the right side and its mirror image, facet for facet."""
    return [piece for f in proud(pts) for piece in ((f, key), ([(-x, y, z) for x, y, z in f[:1] + f[:0:-1]], key))]


def lay(a, pieces):
    """Send [(polygon, (colour, material))] as one mesh per finish."""
    groups = {}
    for pts, key in pieces:
        groups.setdefault(key, []).append(pts)
    for key, polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, *key)


# ----------------------------------------------------------------------------
# hull. Station, belly, crown, half width, foot and top of the upright side, half width of the flat belly.
# The foot of the side is also the paint line: navy below it from the chin to the tail
# ----------------------------------------------------------------------------
HULL = ((3.000, 1.140, 1.260, 0.090, 1.165, 1.220, 0.030), (2.982, 1.074, 1.310, 0.174, 1.138, 1.232, 0.058),
        (2.945, 1.000, 1.370, 0.270, 1.100, 1.250, 0.090), (2.880, 0.939, 1.452, 0.371, 1.070, 1.268, 0.133),
        (2.800, 0.885, 1.520, 0.460, 1.040, 1.290, 0.180), (2.560, 0.800, 1.680, 0.640, 1.005, 1.338, 0.290),
        (2.250, 0.735, 1.830, 0.790, 0.990, 1.365, 0.400), (1.880, 0.685, 1.965, 0.900, 0.990, 1.390, 0.490),
        (1.480, 0.645, 2.070, 0.970, 1.000, 1.400, 0.550), (1.060, 0.620, 2.135, 1.000, 1.000, 1.400, 0.570),
        (0.620, 0.620, 2.170, 1.000, 1.000, 1.400, 0.570), (0.000, 0.620, 2.185, 1.000, 1.000, 1.400, 0.570),
        (-0.800, 0.620, 2.185, 1.000, 1.000, 1.400, 0.570), (-1.120, 0.680, 2.180, 0.950, 1.055, 1.425, 0.520),
        (-1.460, 0.830, 2.172, 0.820, 1.180, 1.500, 0.420), (-1.800, 1.040, 2.160, 0.640, 1.350, 1.610, 0.300),
        (-2.160, 1.275, 2.145, 0.465, 1.530, 1.725, 0.195), (-2.560, 1.475, 2.125, 0.335, 1.680, 1.820, 0.125),
        (-3.050, 1.595, 2.108, 0.255, 1.765, 1.875, 0.090), (-3.700, 1.655, 2.095, 0.215, 1.810, 1.905, 0.075),
        (-4.500, 1.705, 2.092, 0.185, 1.850, 1.935, 0.065), (-5.300, 1.760, 2.098, 0.158, 1.890, 1.965, 0.055),
        (-6.100, 1.815, 2.108, 0.128, 1.930, 1.995, 0.045), (-6.620, 1.870, 2.105, 0.085, 1.960, 2.010, 0.030))

LOW = ((90, 65, 43, 21, 0), (90, 45, 0), (90, 0))                          # degrees round the bilge at each level
HIGH = ((0, 14, 27, 40, 58, 75, 90), (0, 30, 58, 90), (0, 45, 90))         # and from the waist over to the crown
PICKS = (tuple(range(24)), (0, 4, 5, 7, 9, 12, 14, 16, 18, 20, 23), (0, 5, 8, 12, 16, 23))


def section(st, lod):
    """Half section of the hull as (x, y), from the edge of the flat belly up the side and over to the crown."""
    z, yb, yt, w, y0, y1, bf = st
    lo = [(bf + (w - bf)*cos(t*pi/180), y0 - (y0 - yb)*sin(t*pi/180)) for t in LOW[lod]]
    up = [(w*abs(cos(t*pi/180))**0.87, y1 + (yt - y1)*sin(t*pi/180)**0.87) for t in HIGH[lod]]
    return lo + up


def between(rows, z):
    """Row of a station table at z, straight between its neighbours."""
    for p, q in zip(rows, rows[1:]):
        if q[0] <= z <= p[0]:
            return mix(p, q, (p[0] - z)/(p[0] - q[0]))
    return rows[0] if z > rows[0][0] else rows[-1]


def crown(x, z, lift=0.0):
    """Point on the upper hull at x and z, lift metres above it."""
    pts = section(between(HULL, z), 0)[len(LOW[0]):]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if x1 - 1e-6 <= abs(x) <= x0 + 1e-6:
            return (x, y0 + (y1 - y0)*(x0 - abs(x))/(x0 - x1) + lift, z)


def screen(g):
    """Sides of a windscreen, g metres outside its glass. The sill falls away from the beak like the rim of an eye. These
    lines run through hull vertices wherever they pass near one, so no slivers are cut."""
    return (lambda p: 0.060 - 0.8*g - abs(p[0]), lambda p: 1.594 - 0.40*abs(p[0]) - p[1] - 0.88*g,
            lambda p: 1.904 - 0.80*(p[1] - 1.36) - p[2] - 1.084*g, lambda p: p[1] - 2.020 - 1.2*g)


# One dark band holds the door and cabin windows. It leans back at the front with the pillar and at the rear with the fin
MASK = (lambda p: p[2] + 0.80*(p[1] - 1.36) - 1.745, lambda p: -0.525 - 0.43*(p[1] - 1.46) - p[2], lambda p: p[1] - 1.995)
DOORGLASS = (lambda p: p[2] + 0.80*(p[1] - 1.36) - 1.695, lambda p: p[2] - 1.53, lambda p: 0.80 - p[2], lambda p: p[1] - 1.965,
             lambda p: 1.445 - p[1], lambda p: 2.305 - p[1] - p[2], lambda p: p[1] - p[2] - 1.105)
CABINGLASS = (lambda p: p[2] - 0.62, lambda p: -0.47 - 0.43*(p[1] - 1.46) - p[2], lambda p: p[1] - 1.965, lambda p: 1.445 - p[1],
              lambda p: p[2] - p[1] + 0.885, lambda p: p[2] + p[1] - 2.525, lambda p: p[1] - p[2] - 2.565)
# Where the glass still flashes: the top edge of every pane, two slashes parallel to the windscreen pillar, one in the cabin
TINT = (lambda p: 1.885 - p[1],)
SCREENGLINTS = ((lambda p: 2.160 - p[2] - 0.80*(p[1] - 1.36), lambda p: p[2] + 0.80*(p[1] - 1.36) - 2.255),
                (lambda p: 2.300 - p[2] - 0.80*(p[1] - 1.36), lambda p: p[2] + 0.80*(p[1] - 1.36) - 2.335))
CABINGLINT = ((lambda p: 0.100 - p[2] - 0.43*(p[1] - 1.46), lambda p: p[2] + 0.43*(p[1] - 1.46) - 0.200),)
SEAMS = ((lambda p: p[2] + 0.80*(p[1] - 1.36) - 1.8205, lambda p: 1.7945 - p[2] - 0.80*(p[1] - 1.36), lambda p: p[1] - 1.995),
         (lambda p: p[2] - 0.723, lambda p: 0.697 - p[2], lambda p: p[1] - 1.995),
         (lambda p: p[2] + 0.800, lambda p: -0.826 - p[2], lambda p: p[1] - 2.03))

# Near level only: fresh-air slots on the beak, the sliding door's rail, the bar in the door window, a cream coachline along
# the paint line, cabin-air grilles in the bilge, the opening the eye turns in and two hatches ahead of the cross tube
NOSTRIL = (lambda p: 0.075 - abs(p[0]), lambda p: abs(p[0]) - 0.175, lambda p: p[2] + 0.10*abs(p[0]) - 2.9375,
           lambda p: 2.906 - p[2] - 0.10*abs(p[0]))
RAIL = (lambda p: 1.440 - p[1], lambda p: p[1] - 1.468, lambda p: p[2] + 0.826, lambda p: -1.460 - p[2])
WINDOWBAR = (lambda p: p[2] - 1.171, lambda p: 1.149 - p[2])
COACH = (lambda p: p[1] - between(HULL, p[2])[4] - 0.030,)
GRILLE = (lambda p: 0.667 - p[1], lambda p: p[1] - 0.730, lambda p: abs(p[2]) - 0.30)
SOCKET = tuple(lambda p, c=cos(tau*k/8), s=sin(tau*k/8): c*p[0] + s*(p[2] - EYE[2]) - 0.262 for k in range(8))


def hatch(s, g):
    return (lambda p: 0.150 - g - s*p[0], lambda p: s*p[0] - 0.440 - g, lambda p: p[2] - 1.780 - g, lambda p: 1.240 - g - p[2])


CUTS = (-0.90, -1.52, -2.09, -2.605, -3.09, -3.53, -3.93, -4.29)           # checks shrink towards the tail like bows on a kite
FARCUTS = (-0.90, -1.95, -3.05, -4.29)


def lean(p):
    """Station of a point, slid along so that every check edge sweeps back like the fin."""
    return p[2] + 0.43*(p[1] - 1.0)


def checks(pts, cuts):
    parts = [pts]
    for c in cuts:
        parts = [q for p in parts for q in split(p, lambda v: lean(v) - c) if q]
    return [(p, ROYAL if sum(lean(middle(p)) < c for c in cuts) % 2 else YELLOW) for p in parts]


def inward(p, d=0.035):
    """p moved d metres towards the middle of the cabin."""
    return add(p, unit((-p[0], 1.45 - p[1], min(0.0, 1.90 - p[2]))), d)


def glass(pts, pane, glints, lod):
    """One facet of a window: a full sheet, or open but for its top edge and glints, with a return along every frame it
    touches. Returns [(polygon, finish)]."""
    bar, clear = carve(pts, WINDOWBAR) if lod == 0 else (None, [pts])
    out = [(bar, SEAL)] if bar else []
    if SHEET_GLASS:
        return out + [(q, GLASS) for q in clear]
    for shine in (TINT,) + (glints if lod == 0 else ()):
        keep = []
        for q in clear:
            lit, off = carve(q, shine)
            keep += off
            if lit:
                out.append((lit, GLASS))
        clear = keep
    for q in clear if lod == 0 else ():
        for u, v in zip(q, q[1:] + q[:1]):
            if any(max(abs(f(u)), abs(f(v))) < 0.0045 for f in pane):
                out.append((turned([u, v, inward(v), inward(u)], sub(middle(q), middle([u, v]))), SEAL))
    return out


def dress(pts, kind, lod):
    """Cut one hull panel along its glass, seals, shut lines and checks. Returns [(polygon, finish)]."""
    if kind == 'low':
        vent, off = carve(pts, GRILLE) if lod == 0 else (None, [pts])
        return [(p, NAVY) for p in off] + ([(vent, SOOT)] if vent else [])
    if lod == 2:
        z = max(p[2] for p in pts)
        if kind == 'spine' and 2.0 < z < 2.7:
            return [(pts, GLASS)]
        if kind == 'upper' and 1.0 < z < 2.7:
            return [(pts, GLASS if SHEET_GLASS else SHADE)]                                # shade is an open cabin from afar
        return [(pts, YELLOW)] if kind == 'spine' else checks(pts, FARCUTS)
    out, rest = [], [pts]

    def claim(sides, fit):
        """Hand fit() the part of every remaining piece that lies inside sides."""
        keep = []
        for p in rest:
            inside, off = carve(p, sides)
            keep += off
            if inside:
                out.extend(fit(inside))
        rest[:] = keep

    def glazed(*panes):
        """Fitter for a dark sheet with panes let into it, each (sides, glints)."""
        def fit(sheet):
            got, left = [], [sheet]
            for pane, glints in panes:
                fresh = []
                for p in left:
                    inside, off = carve(p, pane)
                    fresh += off
                    if inside:
                        got += glass(inside, pane, glints, lod)
                left = fresh
            return got + [(p, SEAL) for p in left]
        return fit

    if lod == 0 and kind == 'side':
        claim(COACH, lambda p: [(p, LINE)])
    if max(p[2] for p in pts) > 1.25:
        claim(screen(0.0 if lod else 0.025), glazed((screen(0.0), SCREENGLINTS)))
    if kind == 'upper':
        claim(MASK, glazed((DOORGLASS, ()), (CABINGLASS, CABINGLINT)))
    if lod == 0:
        for line in (NOSTRIL,) if kind == 'spine' else SEAMS + (RAIL,):
            claim(line, lambda p: [(p, SEAL)])
    for p in rest:
        out += [(p, YELLOW)] if kind == 'spine' else checks(p, CUTS)
    return out


def under(pts):
    """A strip of the flat belly at the near level, open where the eye turns, with the two hatches let into it."""
    out, rest = [], carve(pts, SOCKET)[1]
    for s in (-1, 1):
        keep = []
        for p in rest:
            frame, off = carve(p, hatch(s, 0.018))
            keep += off
            if frame:
                lid, rim = carve(frame, hatch(s, 0.0))
                out += [(q, SEAL) for q in rim] + ([(lid, LID)] if lid else [])
        rest = keep
    return out + [(p, NAVY) for p in rest]


def hull(a, lod):
    """One skin from the nose to the end of the boom. The right side is cut, then mirrored facet for facet."""
    stations = [HULL[i] for i in PICKS[lod]]
    halves = [section(st, lod) for st in stations]
    foot = len(LOW[lod]) - 1
    kinds = ['low']*foot + ['side'] + ['upper' if t < 45 else 'spine' for t in HIGH[lod][:-1]]
    pieces = []
    for i, (p, q) in enumerate(zip(halves, halves[1:])):
        zp, zq = stations[i][0], stations[i + 1][0]
        flat = turned([(-p[0][0], p[0][1], zp), (p[0][0], p[0][1], zp), (q[0][0], q[0][1], zq), (-q[0][0], q[0][1], zq)], DOWN)
        pieces += [(flat, NAVY)] if lod else under(flat)
        centre = (p[foot][1] + p[foot + 1][1] + q[foot][1] + q[foot + 1][1])/4
        for j, kind in enumerate(kinds):
            quad = [(p[j][0], p[j][1], zp), (p[j + 1][0], p[j + 1][1], zp), (q[j + 1][0], q[j + 1][1], zq), (q[j][0], q[j][1], zq)]
            m = middle(quad)
            for pts, key in dress(turned(quad, (m[0], m[1] - centre, 0)), kind, lod):
                pieces += twin(pts, key)
    lay(a, pieces)
    for k, way in ((0, AHEAD), (-1, ASTERN)):                                              # blunt ends, painted like the sides
        half, z, y0 = halves[k], stations[k][0], stations[k][4]
        low, high = split([(x, y, z) for x, y in half] + [(-x, y, z) for x, y in reversed(half[:-1])], lambda p: p[1] - y0)
        if lod == 0:
            line, high = split(high, lambda p: p[1] - y0 - 0.030)
            poly(a, line, way, *LINE)
        poly(a, low, way, *NAVY)
        poly(a, high, way, *YELLOW)


# ----------------------------------------------------------------------------
# cabin, seen through the open panes
# ----------------------------------------------------------------------------
def crew(a, x, lod):
    """Blue flying suit, orange lifejacket, pale helmet with the dark visor down, sitting in a seat."""
    helmet, visor = (0xF1E8D4, 'paint'), (0x0F161D, 'metal')
    block(a, x - 0.22, x + 0.22, 1.00, 1.70, 1.00, 1.08, *SEAT, 'D')
    if lod:
        block(a, x - 0.19, x + 0.19, 1.06, 1.60, 1.13, 1.33, *SUIT, 'DF')
        turn(a, (x, 1.79, 1.27), UP, [(-0.14, 0.09, helmet), (0.0, 0.150, helmet), (0.146, 0, None)], 6)
        for w, y0, y1, z, key in ((0.19, 1.06, 1.60, 1.33, VEST), (0.10, 1.73, 1.83, 1.43, visor)):
            poly(a, [(x - w, y0, z), (x + w, y0, z), (x + w, y1, z), (x - w, y1, z)], AHEAD, *key)
        return
    block(a, x - 0.22, x + 0.22, 0.98, 1.07, 1.08, 1.52, *SEAT)
    block(a, x - 0.10, x + 0.10, 1.72, 1.88, 1.02, 1.08, *SEAT)                             # headrest
    loops = [[(x + w*cos(tau*k/6), y, z + d*sin(tau*k/6)) for k in range(6)] for y, w, d, z in
             ((1.06, 0.18, 0.13, 1.21), (1.36, 0.20, 0.14, 1.23), (1.54, 0.225, 0.12, 1.22), (1.64, 0.10, 0.085, 1.23))]
    loft(a, loops, lambda i, k: VEST if i == 1 and k < 3 else SUIT, (False, True))         # sides 0 to 2 face forwards
    turn(a, (x, 1.79, 1.27), UP, [(-0.135, 0.085, helmet), (-0.105, 0.122, helmet), (-0.03, 0.150, helmet), (0.05, 0.146, helmet),
                                  (0.11, 0.108, helmet), (0.148, 0, None)], 8)
    for r0, y0, r1, y1, key in ((0.120, 1.668, 0.154, 1.728, SKIN), (0.161, 1.728, 0.161, 1.832, visor)):
        low, high = ([(x + r*sin(t), y, 1.27 + r*cos(t)) for t in (-1.05, -0.35, 0.35, 1.05)] for r, y in ((r0, y0), (r1, y1)))
        for k in range(3):
            facet(a, [low[k], low[k + 1], high[k + 1], high[k]], AHEAD, *key)
    for s in (-1, 1):
        elbow = (x + s*0.25, 1.28, 1.42)
        a.tube((x + s*0.205, 1.53, 1.23), elbow, 0.054, *SUIT, sides=5, top=0.046, cap=False)
        a.tube(elbow, (x + s*0.10, 1.25, 1.74), 0.046, *SUIT, sides=5, top=0.036, cap=False)


def cabin(a, lod):
    """Dark tub with a sill up to the windows, glareshield hugging the nose, instrument panel, two crew, the observer's chair
    and rack. Everything stands at least a centimetre inside the skin."""
    if lod == 2:
        if SHEET_GLASS:
            block(a, -0.66, 0.66, 1.02, 1.89, -0.74, 1.04, *CAVE, 'D')
        return
    fit = 0.965 if lod else 1.0                                                            # the middle hull is a little tighter
    side = ((0.72, 2.25, 1.200), (0.805, 2.00, 1.235), (0.845, 1.86, 1.395), (0.90, 1.46, 1.405), (0.93, 1.06, 1.405),
            (0.93, -0.88, 1.405))                                                          # half width, station, top of the wall
    poly(a, [(fit*x, 0.92, z) for x, z, _ in side] + [(-fit*x, 0.92, z) for x, z, _ in reversed(side)], UP, *CAVE)
    wall = ((0.93, 0.92), (0.93, 1.42), (0.86, 1.72), (0.72, 1.93), (0.60, 1.985))
    poly(a, [(fit*x, y, -0.88) for x, y in wall] + [(-fit*x, y, -0.88) for x, y in reversed(wall)], AHEAD, *TRIM)
    top = ((0.52, 1.10), (0.64, 0.40), (0.64, -0.88)) if lod else \
          ((0.36, 1.60), (0.57, 1.32), (0.662, 0.92), (0.697, 0.40), (0.70, -0.88))
    poly(a, [(x, 1.985, z) for x, z in top] + [(-x, 1.985, z) for x, z in reversed(top)], DOWN, *CAVE)
    shield = ((0, 2.72), (0.25, 2.76), (0.45, 2.69), (0.60, 2.52), (0.71, 2.29), (0.79, 2.02), (0.80, 1.94), (0, 1.94)) if lod else \
             ((0, 2.73), (0.125, 2.785), (0.235, 2.815), (0.33, 2.815), (0.415, 2.79), (0.463, 2.75), (0.532, 2.67), (0.625, 2.555),
              (0.704, 2.40), (0.775, 2.25), (0.843, 2.02), (0.866, 1.94), (0, 1.94))
    w, foot = (0.80, 0.76) if lod else (0.866, 0.80)
    poly(a, [(-w, 1.55 - 0.40*w, 1.94), (0, 1.55, 1.94), (w, 1.55 - 0.40*w, 1.94), (foot, 0.94, 1.94), (-foot, 0.94, 1.94)],
         ASTERN, *TRIM)                                                                    # instrument panel under the shield
    run = (side[2], side[4], side[5]) if lod else side
    for s in (-1, 1):
        poly(a, [(s*x, 1.55 - 0.40*x, z) for x, z in shield], UP, *CAVE)
        crew(a, s*0.43, lod)
        for (x0, z0, h0), (x1, z1, h1) in zip(run, run[1:]):
            facet(a, [(s*fit*x0, 0.92, z0), (s*fit*x1, 0.92, z1), (s*fit*x1, h1, z1), (s*fit*x0, h0, z0)], (-s, 0, 0), *CAVE)
            if lod == 0 and h0 > 1.39:                                                     # sill from the wall out to the skin
                facet(a, [(s*x0, h0, z0), (s*x1, h1, z1), (s*(x1 + 0.045), h1, z1), (s*(x0 + 0.045), h0, z0)], UP, *CAVE)
    if lod:
        poly(a, [(-0.52, 1.985, 1.10), (0.52, 1.985, 1.10), (0.34, 1.945, 1.60), (-0.34, 1.945, 1.60)], DOWN, *CAVE)
        return
    for x in (-0.50, -0.20, 0.20, 0.50):
        poly(a, [(x + u, v, 1.925) for u, v in ((-0.11, 1.08), (0.11, 1.08), (0.11, 1.22), (-0.11, 1.22))], ASTERN, *TEAL)
    block(a, -0.12, 0.12, 0.92, 1.18, 1.10, 1.94, *TRIM, 'DF')                              # centre console
    block(a, -0.24, 0.24, 1.00, 1.68, 0.28, 0.36, *SEAT, 'D')                               # observer's chair, facing aft
    block(a, -0.62, 0.62, 0.92, 1.60, -0.62, -0.40, *TRIM, 'DB')                            # and rack
    for x in (-0.40, 0.0, 0.40):
        poly(a, [(x + u, v, -0.385) for u, v in ((-0.16, 1.28), (0.16, 1.28), (0.16, 1.52), (-0.16, 1.52))], AHEAD, *TEAL)


# ----------------------------------------------------------------------------
# cowling, intake shoulders, exhausts
# ----------------------------------------------------------------------------
COWL = ((1.12, 0.22, 2.07, 2.10), (0.86, 0.34, 2.20, 2.28), (0.55, 0.42, 2.33, 2.45), (0.20, 0.46, 2.42, 2.57),
        (-0.15, 0.47, 2.44, 2.605), (-0.60, 0.465, 2.435, 2.60), (-1.10, 0.43, 2.39, 2.545), (-1.60, 0.36, 2.32, 2.445),
        (-2.10, 0.275, 2.24, 2.33), (-2.65, 0.175, 2.14, 2.205), (-3.25, 0.07, 2.05, 2.07))        # z, half width, side, crown

NACELLE = ((0.34, ((0.36, 2.08), (0.40, 2.36), (0.50, 2.46), (0.625, 2.45), (0.725, 2.34), (0.76, 2.17), (0.70, 1.975))),
           (-0.10, ((0.36, 2.08), (0.395, 2.38), (0.50, 2.485), (0.635, 2.475), (0.74, 2.36), (0.775, 2.18), (0.705, 1.965))),
           (-0.75, ((0.36, 2.08), (0.39, 2.36), (0.49, 2.465), (0.62, 2.455), (0.72, 2.345), (0.755, 2.17), (0.70, 1.955))),
           (-1.20, ((0.34, 2.06), (0.37, 2.32), (0.46, 2.41), (0.57, 2.40), (0.655, 2.305), (0.69, 2.15), (0.66, 1.935))),
           (-1.56, ((0.31, 2.04), (0.34, 2.25), (0.42, 2.32), (0.50, 2.31), (0.565, 2.24), (0.595, 2.12), (0.58, 1.92))))


def slats(a, s, base, v, wide, rows, high, key):
    """Louvre blades on a flank facet. base is its middle on the right side, v the (x, y) way up it, wide half their length."""
    b, v, n = (s*base[0], base[1], base[2]), (s*v[0], v[1], 0), (s*v[1], -v[0], 0)
    for w in rows:
        slab(a, lambda u, t, d: (b[0] + v[0]*t + n[0]*d, b[1] + v[1]*t + n[1]*d, b[2] - s*u),
             -wide, wide, w - high, w + high, -0.008, 0.015, *key, 'B')


def cowl(a, lod):
    """Long teardrop over the gearbox, falling away along the spine of the boom, with two joints near to."""
    joints = (0.450, -1.320) if lod == 0 else ()
    stops = sorted([COWL[i][0] for i in (range(11), (0, 2, 4, 6, 8, 10), (0, 3, 6, 10))[lod]] + list(joints) +
                   [z - 0.026 for z in joints], reverse=True)
    loops = []
    for stop in stops:
        z, w, m, t = between(COWL, stop)
        half = ([(w, 1.98), (0.98*w, m), (0.76*w, t - 0.3*(t - m)), (0.34*w, t)], [(w, 1.98), (0.94*w, m), (0.46*w, t)],
                [(w, 1.98), (0.66*w, t)])[lod]
        loops.append([(x, y, z) for x, y in half] + [(-x, y, z) for x, y in reversed(half)])
    loft(a, loops, lambda i, k: SEAL if stops[i] in joints else YELLOW, (False, False), shut=False)
    if lod == 0:
        ridge = ((-2.78, 2.113, 0.075, 0.046), (-4.00, 2.094, 0.066, 0.046), (-5.10, 2.096, 0.045, 0.042), (-5.34, 2.096, 0.018, 0.004))
        loft(a, [[(-w, y - 0.02, z), (-0.6*w, y + h, z), (0.6*w, y + h, z), (w, y - 0.02, z)] for z, y, w, h in ridge], YELLOW,
             (False, False), shut=False)                                                   # tail shaft cover down the spine
        turn(a, (0, 0, 0), UP, [(2.52, 0.205, SEAL), (2.622, 0.205, SEAL), (2.640, 0.180, SEAL), (2.640, 0.110, SOOT),
                                (2.615, 0.100, SOOT), (2.615, 0, None)], 12)               # collar round the shaft


def nacelles(a, lod):
    """Broad intake shoulders either side of the shaft, their mouths raked back, and a short jet pipe out of each."""
    keep = (range(7), (0, 1, 3, 5, 6), (0, 2, 4, 6))[lod]
    rows = [NACELLE[i] for i in (range(5), (0, 2, 4), (0, 3))[lod]]

    def raked(y):
        return 0.34 - 0.383*(y - 1.975)

    if lod:                                                                                # longer outer feet for the coarser roofs
        rows = [(z, arch[:6] + ((arch[6][0], arch[6][1] - 0.06),)) for z, arch in rows]
    for s in (-1, 1):
        loops = [[(s*arch[k][0], arch[k][1], raked(arch[k][1]) if i == 0 else z) for k in keep] for i, (z, arch) in enumerate(rows)]
        loft(a, loops, lambda i, k: HOT if lod == 0 and i == 3 else YELLOW, (False, False), shut=False)
        poly(a, loops[-1], ASTERN, *SOOT)
        if lod:
            poly(a, loops[0], AHEAD, *SOOT)
        else:
            lip = [(s*(0.565 + 0.82*(x - 0.565)), 2.22 + 0.82*(y - 2.22)) for x, y in NACELLE[0][1]]
            lip = [(x, y, raked(y)) for x, y in lip]
            deep = [(x, y, 0.09) for x, y, _ in lip]
            c = (s*0.565, 2.22, 0.20)
            for k in range(6):
                facet(a, [loops[0][k], loops[0][k + 1], lip[k + 1], lip[k]], AHEAD, *SILVER)
                pts = [lip[k], lip[k + 1], deep[k + 1], deep[k]]
                facet(a, pts, sub(c, middle(pts)), *SOOT)
            poly(a, deep, AHEAD, *SOOT)
            facet(a, [(s*0.385, 2.165, raked(2.165)), (s*0.71, 2.035, raked(2.035)), (s*0.71, 2.035, 0.09), (s*0.385, 2.165, 0.09)],
                  UP, *SEAL)
            for x in (0.505, 0.605):
                block(a, s*x - 0.008, s*x + 0.008, 2.06, 2.43, 0.10, 0.17, *ZINC, 'DUB')    # splitter vanes
            slats(a, s, (0.7475, 2.2638, -0.42), (-0.1935, 0.9811), 0.17, (-0.05, 0.0, 0.05), 0.012, SEAL)
        if lod < 2:
            prof = ([(0.16, 0.118, HOT), (0.42, 0.122, HOT), (0.53, 0.136, SILVER), (0.555, 0.136, SILVER), (0.555, 0.114, SOOT),
                     (0.34, 0.105, SOOT), (0.34, 0, None)], [(0.16, 0.120, HOT), (0.555, 0.136, SOOT), (0.50, 0, None)])[lod]
            turn(a, (s*0.52, 2.24, -1.30), (s*0.18, 0.09, -0.50), prof, (10, 6)[lod])


# ----------------------------------------------------------------------------
# tail: swept fin with its long fillet, keel fin and stinger, tailplane forked like the bird's
# ----------------------------------------------------------------------------
FIN = ((-4.70, 2.085, -6.66, 2.020, 0.045), (-5.42, 2.170, -6.71, 2.140, 0.080), (-5.98, 2.620, -6.80, 2.560, 0.068),
       (-6.40, 3.020, -6.90, 3.000, 0.054), (-6.60, 3.240, -6.96, 3.270, 0.040), (-6.70, 3.300, -6.955, 3.340, 0.014))
KEEL = ((-5.70, 1.900, -6.62, 1.950, 0.060), (-6.12, 1.600, -6.72, 1.620, 0.045), (-6.40, 1.360, -6.78, 1.360, 0.022))
PLANE = ((0.05, -4.72, -5.32, 1.915, 0.036), (0.62, -4.97, -5.45, 1.905, 0.032), (1.06, -5.21, -5.60, 1.895, 0.025),
         (1.26, -5.42, -5.71, 1.890, 0.012))


def foil(le, te, side, t, lod):
    """Thin wing section from leading to trailing edge, t metres either way along side."""
    shape = ((0, 0), (0.30, 1), (0.72, 0.62), (1, 0), (0.72, -0.62), (0.30, -1)) if lod == 0 else ((0, 0), (0.35, 1), (1, 0), (0.35, -1))
    return [add(mix(le, te, u), side, v*t) for u, v in shape]


def emblem(quad):
    """One flank facet of the fin with a little quartered kite cut into it, flying up the sweep. Returns [(polygon, finish)]."""
    def along(p):
        return 0.805*(p[1] - 2.372) - 0.594*(p[2] + 6.238) - 0.05                        # from the cross spar, up is positive

    def across(p):
        return 0.594*(p[1] - 2.372) + 0.805*(p[2] + 6.238)

    out = []
    for t, half, tones in zip((-1, 1), split(quad, across), ((ROYAL, LINE), (LINE, ROYAL))):
        inside, off = carve(half, (lambda p: (t*across(p)/0.115 + along(p)/0.12 - 1)/12.0,
                                   lambda p: (t*across(p)/0.115 - along(p)/0.26 - 1)/9.5))
        out += [(q, YELLOW) for q in off] + [(q, tone) for q, tone in zip(split(inside, along), tones) if q]
    return out


def tailplane(a, lod):
    if lod == 2:
        far = ((-5.30, 2.040, -6.68, 2.020, 0.070), FIN[4])
        loft(a, [foil((0, y0, z0), (0, y1, z1), RIGHT, t, 2) for z0, y0, z1, y1, t in far], YELLOW, (False, True))
        poly(a, [(0, 1.86, -5.75), (0, 1.36, -6.40), (0, 1.36, -6.78), (0, 1.90, -6.62)], RIGHT, *NAVY)
        for s in (-1, 1):
            poly(a, [(s*0.05, 1.915, -4.72), (s*1.27, 1.890, -5.42), (s*1.27, 1.890, -5.71), (s*0.05, 1.915, -5.32)], UP, *YELLOW)
        return
    rows = FIN if lod == 0 else [FIN[i] for i in (0, 1, 3, 5)]
    loops = [foil((0, y0, z0), (0, y1, z1), RIGHT, t, lod) for z0, y0, z1, y1, t in rows]
    loft(a, loops, lambda i, k: ROYAL if i >= (3, 2)[lod] else None if lod == 0 and i == 1 and k in (1, 4) else YELLOW, (False, True))
    if lod == 0:                                                                           # the two facets left open above
        flank = turned([loops[1][1], loops[1][2], loops[2][2], loops[2][1]], RIGHT)
        lay(a, [piece for pts, key in emblem(flank) for piece in twin(pts, key)])
    rows = KEEL if lod == 0 else (KEEL[0], KEEL[2])
    loft(a, [foil((0, y0, z0), (0, y1, z1), RIGHT, t, lod) for z0, y0, z1, y1, t in rows], NAVY, (False, True))
    rows = PLANE if lod == 0 else (PLANE[0], PLANE[2], PLANE[3])
    for s in (-1, 1):
        loft(a, [foil((s*x, y, z0), (s*x, y, z1), UP, t, lod) for x, z0, z1, y, t in rows],
             lambda i, k: ROYAL if i == len(rows) - 2 else YELLOW, (False, True))
    c = (0, TAIL[1], TAIL[2])                                                              # tail gearbox, drive on the right
    if lod:
        turn(a, c, RIGHT, [(0.02, 0.165, YELLOW), (0.185, 0.060, SEAL), (0.185, 0, None)], 6)
        return
    turn(a, c, RIGHT, [(0.02, 0.170, YELLOW), (0.070, 0.165, YELLOW), (0.105, 0.128, SEAL), (0.165, 0.080, SEAL), (0.190, 0.058, SEAL),
                       (0.190, 0, None)], 12)
    turn(a, c, (-1, 0, 0), [(0.02, 0.140, YELLOW), (0.066, 0.115, YELLOW), (0.082, 0, None)], 10)
    pipe(a, [(0, 1.44, -6.34), (0, 1.335, -6.52), (0, 1.325, -6.84)], RIGHT, 0.020, 6, ZINC)      # stinger


# ----------------------------------------------------------------------------
# skids, belly, eye socket
# ----------------------------------------------------------------------------
FORE, AFT = 1.14, -0.92                                                    # cross tubes


def gear(a, lod):
    """Two long skids with turned-up toes on bowed cross tubes. The wear shoes stand on y 0."""
    if lod == 2:
        for s in (-1, 1):
            a.tube((s*1.06, 0.045, -1.74), (s*1.06, 0.045, 1.66), 0.050, *ZINC, sides=3, cap=False)
            a.tube((s*1.06, 0.045, 1.66), (s*1.06, 0.340, 2.14), 0.050, *ZINC, sides=3, cap=False)
            for z in (FORE, AFT):
                a.tube((s*1.06, 0.06, z), (s*0.50, 0.60, z), 0.045, *ZINC, sides=3, cap=False)
        return
    toe = ((-1.74, 0.075), (-1.62, 0.060), (1.58, 0.060), (1.84, 0.090), (2.04, 0.190), (2.14, 0.340)) if lod == 0 else \
          ((-1.74, 0.060), (1.62, 0.060), (2.02, 0.180), (2.14, 0.340))
    bow = ((1.06, 0.075), (1.04, 0.220), (0.93, 0.400), (0.74, 0.520), (0.46, 0.565)) if lod == 0 else \
          ((1.06, 0.075), (0.95, 0.380), (0.46, 0.565))
    for s in (-1, 1):
        pipe(a, [(s*1.06, y, z) for z, y in toe], RIGHT, 0.048, (8, 5)[lod], ZINC)
    for z in (FORE, AFT):
        pipe(a, [(x, y, z) for x, y in bow] + [(-x, y, z) for x, y in reversed(bow)], AHEAD, 0.040, (6, 4)[lod], ZINC, (False, False))
    if lod:
        for s in (-1, 1):
            block(a, s*0.965, s*1.115, 0.300, 0.325, 0.70, 1.58, *SILL)
            block(a, s*1.03, s*1.09, 0, 0.03, -1.50, 1.50, *INK, 'U')
        return
    for s in (-1, 1):
        for z0, z1 in ((1.10, 1.56), (-0.30, 0.16), (-1.58, -1.12)):
            block(a, s*1.026, s*1.094, 0, 0.030, z0, z1, *INK, 'U')                         # wear shoes
        for z in (FORE, AFT):
            block(a, s*1.000, s*1.120, 0.030, 0.128, z - 0.085, z + 0.085, *INK)            # clamps on the skid
            block(a, s*0.350, s*0.460, 0.575, 0.660, z - 0.055, z + 0.055, *INK)            # and under the belly
        block(a, s*0.965, s*1.115, 0.300, 0.325, 0.70, 1.58, *SILL)                         # step below the front door
        block(a, s*1.105, s*1.125, 0.294, 0.331, 0.69, 1.59, *TIP)                          # its yellow edge
        for z in (0.80, 1.48):
            a.beam((s*1.06, 0.09, z), (s*1.06, 0.31, z), 0.030, *ZINC)


def belly(a, lod):
    """Flat board between the cross tubes for the big POLICE, keylined in yellow, and the socket the eye hangs in."""
    if lod == 2:
        return
    y = 0.603

    def frame(x, z0, z1):
        return [(-x, y, z0), (x, y, z0), (x, y, z1), (-x, y, z1)]

    rings = [frame(0.530, -0.760, 1.000), frame(0.505, -0.735, 0.975), frame(0.480, -0.710, 0.950)]
    for p, q, key in zip(rings, rings[1:], (NAVY, TIP)):
        for k in range(4):
            facet(a, [p[k], p[(k + 1) % 4], q[(k + 1) % 4], q[k]], DOWN, *key)
    poly(a, rings[-1], DOWN, *NAVY)
    top = [(1.04*x, 0.630, z + (0.02 if z > 0 else -0.02)) for x, _, z in rings[0]]
    loft(a, [rings[0], top], NAVY, (False, False))
    c = (EYE[0], 0, EYE[2])
    if lod:
        turn(a, c, DOWN, [(-0.82, 0.300, SEAL), (-0.655, 0.285, SEAL), (-0.700, 0.235, None)], 8)
        return
    turn(a, c, DOWN, [(-0.83, 0.305, NAVY), (-0.700, 0.305, SEAL), (-0.662, 0.290, SEAL), (-0.655, 0.252, SOOT), (-0.800, 0.250, SOOT),
                      (-0.860, 0.170, SOOT), (-0.875, 0, None)], 16)                       # 30 mm clear of the ball all round
    for s in (-1, 1):
        slats(a, s, (0.8181, 0.6982, 0), (0.8416, 0.5399), 0.285, (-0.034, 0.0, 0.034), 0.009, LID)
    turn(a, (0, 1.36, -2.35), DOWN, [(-0.09, 0.115, SEAL), (0.015, 0.115, CREAM), (0.065, 0.094, CREAM), (0.108, 0.048, CREAM),
                                     (0.122, 0, None)], 10)                                # downlink dome under the boom


# ----------------------------------------------------------------------------
# lights, aerials, sills, handles
# ----------------------------------------------------------------------------
def vane(a, x, y, z, h, key, chord=0.17):
    """Swept blade aerial h tall on the skin at x, y, z, hanging when h is negative."""
    back = 0.55*abs(h)
    loops = []
    for v, t, z0, z1 in ((0, 0.015, z + chord/2, z - chord/2), (h, 0.008, z + chord/2 - back, z - chord/2 - 0.7*back)):
        loops.append([(x, y + v, z0), (x + t, y + v, 0.6*z0 + 0.4*z1), (x, y + v, z1), (x - t, y + v, 0.6*z0 + 0.4*z1)])
    loft(a, loops, key, (False, True))


def fittings(a, lod):
    if lod == 2:
        return
    for s, key in ((-1, RED), (1, GREEN)):
        block(a, s*1.235, s*1.280, 1.872, 1.908, -5.56, -5.42, *key)
    n = (8, 5)[lod]
    turn(a, (0, 3.32, -6.85), UP, [(-0.004, 0, SEAL), (0, 0.042, SEAL), (0.020, 0.046, RED), (0.060, 0.036, RED), (0.078, 0, None)]
         if lod == 0 else [(-0.004, 0, SEAL), (0.010, 0.046, RED), (0.078, 0, None)], n)
    turn(a, (0, 0.685, -1.06), DOWN, [(0, 0.052, SEAL), (0.025, 0.056, RED), (0.065, 0.042, RED), (0.085, 0, None)] if lod == 0 else
         [(-0.04, 0.056, RED), (0.060, 0.044, RED), (0.085, 0, None)], n)
    turn(a, (0, 0.668, 1.56), DOWN, [(0, 0.095, SEAL), (0.030, 0.090, SEAL), (0.030, 0.070, CREAM), (0.036, 0, None)] if lod == 0 else
         [(0, 0.085, SEAL), (0.030, 0.080, CREAM), (0.036, 0, None)], (10, 6)[lod])
    vane(a, 0, 2.090, -3.50, 0.22, SEAL)
    vane(a, 0, 0.830, -1.36, -0.23, SEAL)
    if lod:
        return
    turn(a, (0, 1.985, -6.615), ASTERN, [(0, 0.045, CREAM), (0.028, 0.038, CREAM), (0.042, 0, None)], 8)
    vane(a, 0, 2.088, -4.10, 0.18, CREAM, 0.13)
    vane(a, 0, 1.632, -3.30, -0.17, SEAL)
    vane(a, 0, 2.065, 1.36, 0.165, SEAL, 0.20)                                             # wire cutter over the screens
    # long-wave rail down the left of the boom on three stand-offs
    p, q = (-0.375, 1.955, -2.85), (-0.275, 1.985, -4.60)
    a.tube(p, q, 0.014, *CREAM, sides=6)
    for t in (0.05, 0.50, 0.95):
        m = mix(p, q, t)
        a.tube(m, (m[0] + 0.13, m[1], m[2]), 0.010, *SEAL, sides=4, cap=False)
    for s in (-1, 1):
        loops = [[(s*(x + dx), y + dy, z) for dx, dy in ((-0.030, -0.030), (0.028, -0.018), (0.028, 0.012), (-0.030, 0.022))] for z, x, y in
                 ((2.06, 0.850, 0.985), (1.88, 0.900, 0.985), (1.48, 0.970, 0.990), (1.06, 1.000, 0.992), (-0.80, 1.000, 0.992),
                  (-0.92, 0.981, 1.004))]
        loft(a, loops, SILL)                                                               # sills along the paint line
        for z in (0.57, 0.86):
            block(a, s*0.995, s*1.022, 1.360, 1.385, z - 0.07, z + 0.07, *SILL)            # door handles
        arm = [crown(s*x, z, 0.014) for x, z in ((0.130, 2.765), (0.145, 2.560), (0.160, 2.250))]
        for u, v in zip(arm, arm[1:]):
            a.tube(u, v, 0.009, *SEAL, sides=4, cap=False)                                 # wipers, lying along the glass


# ----------------------------------------------------------------------------
# moving parts, each authored in place about its own pivot
# ----------------------------------------------------------------------------
BLADE = ((0.62, 0.055, -0.075, 0.000, 0.040, 0.100), (0.98, 0.100, -0.230, 0.006, 0.046, 0.100), (2.60, 0.096, -0.216, 0.022, 0.040, 0.070),
         (4.70, 0.087, -0.187, 0.014, 0.031, 0.040), (5.03, 0.078, -0.178, 0.006, 0.026, 0.035),
         (5.195, 0.000, -0.150, 0.000, 0.012, 0.030))                      # radius, leading and trailing edge, height, thickness, pitch


def main_rotor(a, lod):
    """Four tapered blades with yellow, raked tips on a dark hub. Parked at 45 degrees to the hull."""
    a.part('main', MAIN)

    def at(k, x, y, r):
        """x towards the leading edge, y up, r out along blade k."""
        t = tau*(k + 0.5)/4
        return (MAIN[0] + r*sin(t) + x*cos(t), MAIN[1] + y, MAIN[2] + r*cos(t) - x*sin(t))

    if lod == 2:
        block(a, -0.11, 0.11, 2.56, 3.08, -0.11, 0.11, *BLACK)
        for k in range(4):
            for r0, r1, x0, x1, key in ((0.10, 4.70, 0.090, -0.190, GRAPHITE), (4.70, 5.19, 0.080, -0.170, TIP)):
                poly(a, [at(k, x0, 0, r0), at(k, x1, 0, r0), at(k, x1, 0, r1), at(k, x0, 0, r1)], UP, *key)
        return
    rows = BLADE if lod == 0 else [BLADE[i] for i in (0, 1, 3, 5)]
    wing = ((0, 0), (0.09, 0.34), (0.30, 0.55), (1, 0), (0.30, -0.45), (0.09, -0.28)) if lod == 0 else \
           ((0, 0), (0.30, 0.55), (1, 0), (0.30, -0.45))
    for k in range(4):
        loops = []
        for r, xl, xt, y, t, pitch in rows:
            loops.append([at(k, x, y + x*pitch + h*t, r) for x, h in ((xl - u*(xl - xt), h) for u, h in wing)])
        loft(a, loops, lambda i, j: TIP if i >= (3, 2)[lod] else ZINC if lod == 0 and j in (0, 5) else GRAPHITE, (False, True))
        grip = ((0.10, 0.075, 0.050), (0.36, 0.082, 0.050), (0.54, 0.058, 0.034), (0.86, 0.068, 0.027)) if lod == 0 else \
               ((0.10, 0.080, 0.050), (0.86, 0.068, 0.030))
        loft(a, [[at(k, u*w, v*h, r) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for r, w, h in grip], INK, (False, True))
        if lod == 0:
            slab(a, lambda u, v, d: at(k, u, v, d), 0.070, 0.172, -0.020, 0.020, 0.27, 0.33, *INK, 'L')      # pitch horn
            a.tube(at(k, 0.155, -0.010, 0.300), at(k, 0.100, -0.225, 0.145), 0.013, *ZINC, sides=5, cap=False)
            a.tube(at(k, -0.120, -0.012, 0.110), at(k, -0.078, -0.004, 0.460), 0.021, *ZINC, sides=6)        # drag damper
    if lod:
        turn(a, MAIN, UP, [(-0.46, 0.062, BLACK), (-0.335, 0.190, BLACK), (-0.205, 0.175, BLACK), (-0.09, 0.070, INK), (0.05, 0.170, INK),
                           (0.155, 0, None)], 7)
        return
    turn(a, MAIN, UP, [(-0.46, 0.060, BLACK), (-0.335, 0.060, BLACK), (-0.330, 0.195, ZINC), (-0.290, 0.195, BLACK), (-0.282, 0.085, BLACK),
                       (-0.245, 0.085, BLACK), (-0.240, 0.176, INK), (-0.205, 0.176, BLACK), (-0.195, 0.062, BLACK), (-0.090, 0.062, INK),
                       (-0.060, 0.170, INK), (0.050, 0.170, INK), (0.095, 0.105, BLACK), (0.145, 0.078, BLACK), (0.155, 0, None)], 10)


def tail_rotor(a, lod):
    """Four short paddles on the right of the fin, 0.27 m out from it."""
    a.part('tail', TAIL)

    def at(k, x, y, r):
        """x towards the leading edge, y outboard, r out along blade k."""
        t = tau*(k + 0.5)/4
        return (TAIL[0] + y, TAIL[1] + r*cos(t) - x*sin(t), TAIL[2] + r*sin(t) + x*cos(t))

    if lod == 2:
        for k in range(4):
            poly(a, [at(k, 0.045, 0, 0.0), at(k, -0.080, 0, 0.0), at(k, -0.080, 0, 0.67), at(k, 0.045, 0, 0.67)], RIGHT, *GRAPHITE)
        return
    if lod:
        turn(a, TAIL, RIGHT, [(-0.15, 0.035, BLACK), (0.02, 0.070, INK), (0.085, 0, None)], 5)
        for k in range(4):
            for r0, r1, key in ((0.05, 0.50, GRAPHITE), (0.50, 0.675, TIP)):
                poly(a, [at(k, 0.044, 0.006, r0), at(k, -0.078, -0.011, r0), at(k, -0.074, -0.010, r1), at(k, 0.040, 0.006, r1)], RIGHT, *key)
        return
    for k in range(4):
        loops = []
        for r, xl, xt, t in ((0.045, 0.030, -0.030, 0.026), (0.140, 0.045, -0.085, 0.026), (0.500, 0.042, -0.078, 0.019), (0.675, 0.034, -0.070, 0.010)):
            xm = xl - 0.3*(xl - xt)
            loops.append([at(k, x, 0.14*x + h, r) for x, h in ((xl, 0), (xm, 0.5*t), (xt, 0), (xm, -0.5*t))])
        loft(a, loops, lambda i, _: TIP if i == 2 else GRAPHITE, (False, True))
    turn(a, TAIL, RIGHT, [(-0.15, 0.032, ZINC), (-0.045, 0.032, INK), (-0.040, 0.068, INK), (0.040, 0.068, INK), (0.058, 0.046, BLACK),
                          (0.090, 0.030, BLACK), (0.096, 0, None)], 8)


def eye(a, lod):
    """Searchlight ball. It looks along +Z at rest and stays inside 0.235 m of its pivot however it turns."""
    a.part('eye', EYE)
    ball, bezel, lens = (0x262F38, 'metal'), (0x0F1419, 'metal'), (0xFFF6DC, 'lamp')
    prof = ([(-0.225, 0, ball), (-0.208, 0.086, ball), (-0.159, 0.159, ball), (-0.086, 0.208, ball), (0, 0.225, ball), (0.086, 0.208, ball),
             (0.140, 0.176, bezel), (0.168, 0.149, bezel), (0.168, 0.137, bezel), (0.158, 0.130, lens), (0.176, 0.080, lens), (0.182, 0, None)],
            [(-0.225, 0, ball), (-0.140, 0.176, ball), (0.020, 0.224, ball), (0.140, 0.176, bezel), (0.168, 0.149, bezel), (0.164, 0.130, lens),
             (0.182, 0, None)],
            [(-0.220, 0, ball), (0, 0.222, ball), (0.165, 0.145, lens), (0.182, 0, None)])[lod]
    turn(a, EYE, AHEAD, prof, (16, 8, 6)[lod])
    if lod:
        return
    for s in (-1, 1):
        turn(a, EYE, (s, 0, 0), [(0.190, 0.078, INK), (0.224, 0.070, ZINC), (0.224, 0, None)], 8)        # trunnions
    turn(a, EYE, (0, -0.92, 0.39), [(0.205, 0.056, bezel), (0.224, 0.046, (0x3A6E8C, 'metal')), (0.226, 0, None)], 8)     # small sight


def create(a):
    for lod in (0, 1, 2):
        a.asset('kite', lod)
        for build in (hull, cabin, cowl, nacelles, tailplane, gear, belly, fittings, main_rotor, tail_rotor, eye):
            build(a, lod)
