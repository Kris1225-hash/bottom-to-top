"""Hard Shoulder FM · group 76 · low water. A two-penny pusher that thinks it is the end of a pier.

Game axes, metres: +Y up, +Z out of the cabinet at the player. The player faces -Z, so +X is on their LEFT and lettering
runs from +X to -X. One asset 'tuppence', levels 0 1 2, one part 'body', pivot zero on the floor under the middle.
Envelope x +-0.520, z +-0.470, y 0 to 2.240.

HARDPOINTS
  sign        SAFE HARBOUR. Free rectangle x +-0.300, y 1.707 to 1.833, centre (0, 1.770, 0.4480), faces +Z. Letter at z 0.4495
              or more. The brass frame round it stands to z 0.4595.
  back plate  x +-0.362, y 0.700 to 1.629, z -0.305, faces +Z.
  lips        lower brass edge y 0.802 z 0.347, upper brass edge y 1.632 z 0.342, both x +-0.360.
  trench      floor y 0.640 from z 0.250 to 0.339. The rest of the well floor is y 0.700.
  button      top centre (-0.215, 0.783, 0.427), radius 0.034, faces (0, 0.751, 0.661). Press 0.010 along that, inwards.
  slide       grip centre (0.215, 0.778, 0.422), same way up, 0.060 wide. Runs along X from 0.125 to 0.305.
  dish        middle (-0.045, 0.757, 0.404), radius 0.024, for change.
  coin cup    mouth x +-0.155, y 0.500 to 0.625. Coins roll from (0, 0.550, 0.290) to rest near (0, 0.473, 0.415). Rim y 0.500.
  keys        ring centre (-0.262, 0.327, 0.429), cork float hangs below it to y 0.268. It would swing about X at the ring.

LAMPS, glass tips, in chase order. Mirror x for the other column.
  columns     x +-0.455, radius 0.0115, (y, z) facing (0, ny, nz), bottom to top:
              (0.889, 0.404) (0.278, 0.961)    (0.974, 0.383) (0.107, 0.994)    (1.062, 0.374) (0.107, 0.994)
              (1.148, 0.370) (0.025, 1.000)    (1.235, 0.368) (0.025, 1.000)    (1.322, 0.372) (-0.053, 0.999)
              (1.408, 0.379) (-0.164, 0.986)   (1.495, 0.394) (-0.164, 0.986)   (1.581, 0.417) (-0.278, 0.961)
  sunburst    z 0.333, radius 0.0085, face +Z: (0.097, 1.986) (0.067, 2.092) (-0.020, 2.158) (-0.130, 2.158) (-0.217, 2.092)
  scallops    (+-0.436, 1.746, 0.469), radius 0.007, face +Z
  lighthouse  lantern centre (-0.300, 2.199, 0.326), radius 0.016, 0.024 tall, shines all round. Sweep it about Y.
GLINTS       fish-eye mirror tip (-0.075, 1.995, 0.367), radius 0.071, faces +Z. Barley twist poles x +-0.402, z 0.426, y 0.86 to
             1.60, radius 0.0135. Mirror bevel round the window x +-0.373, from y 0.82 to 1.63, faces inwards and +Z.
"""
from math import cos, sin, sqrt, pi, tau

# paint, all sRGB. BULB and SIGN are the two finishes that give light: change the material here to hand them to the engine
TEAL, TEAL2, SEA, MILK = (0x16434C, 'paint'), (0x1D5560, 'paint'), (0x3F8C8B, 'paint'), (0x9CC3C6, 'paint')
WINE, WINE2, CREAM, CREAM2 = (0x6B1F2C, 'paint'), (0x83303A, 'paint'), (0xE9DCB9, 'paint'), (0xD3C29A, 'paint')
FOAM, SLATE, SLATE2, SLATE3 = (0xF1EBD6, 'matte'), (0x2A3843, 'matte'), (0x3D4F5B, 'matte'), (0x566A74, 'matte')
BRASS, BRASS2, CHROME, MIRROR = (0xC79A45, 'metal'), (0x8F6A2C, 'metal'), (0xA9B4B6, 'metal'), (0xDDE8E8, 'metal')
INK, PIT, PLATE, GAP = (0x121D24, 'matte'), (0x0A1116, 'matte'), (0x1F4C53, 'matte'), (0x0D161B, 'matte')
TIMBER, TIMBER2, TAR, RED = (0x7A5638, 'matte'), (0xA67F55, 'matte'), (0x2B2622, 'matte'), (0xC8281E, 'paint')
CORK, IRON, DRIFT = (0xC58F55, 'matte'), (0x5E4438, 'matte'), (0x8B7A66, 'matte')
BULB, SIGN = (0xFFDFA0, 'lit'), (0xF6E6BD, 'lit')

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)


# ----------------------------------------------------------------------------
# tools. Everything returns [(polygon, finish)]; send() hands a list to Blender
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
    d = sqrt(dot(p, p)) or 1.0
    return (p[0]/d, p[1]/d, p[2]/d)


def middle(pts):
    return tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))


def mix(p, q, t):
    return tuple(u + (v - u)*t for u, v in zip(p, q))


def panel(pts, toward, key):
    """One face turned to look along toward. Repeated points are dropped and a warped quad becomes two triangles along the
    diagonal that stands proud."""
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-10 for r in p):
            p.append(q)
    if len(p) < 3 or key is None:
        return []
    n = (0, 0, 0)
    for q, r in zip(p, p[1:] + p[:1]):
        n = add(n, cross(sub(q, p[0]), sub(r, p[0])))
    if dot(n, toward) < 0:
        p.reverse()
    if len(p) == 4:
        m = cross(sub(p[1], p[0]), sub(p[2], p[0]))
        d = dot(m, sub(p[3], p[0])) / (sqrt(dot(m, m)) or 1.0)
        if abs(d) > 2e-5:
            return [([p[i] for i in t], key) for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [(p, key)]


def loft(loops, key, ends=(False, False), closed=True):
    """Skin over equal loops. key is one finish, or key(i, k) for side k of band i, None to leave that side open."""
    out, n = [], len(loops[0])
    pick = key if callable(key) else (lambda i, k: key)
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = middle(p + q)
        for k in range(n if closed else n - 1):
            pts = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            out += panel(pts, sub(middle(pts), c), pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub(middle(loops[0]), middle(loops[1])), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], sub(middle(loops[-1]), middle(loops[-2])), pick(len(loops) - 2, 0))
    return out


def sheet(lines, toward, key):
    """Strips between open lines of points that all look roughly the same way. key(i, k) as in loft."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


def slab(outline, place, h0, h1, face, edge=None, base=False):
    """Closed plate with any flat outline of (u, v) points, standing from h0 to h1 off the surface place(u, v, h)."""
    out = panel([place(u, v, h1) for u, v in outline], sub(place(0, 0, 1), place(0, 0, 0)), face)
    if base:
        out += panel([place(u, v, h0) for u, v in outline], sub(place(0, 0, 0), place(0, 0, 1)), face)
    area = sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(outline, outline[1:] + outline[:1]))
    s = 1 if area > 0 else -1
    for p, q in zip(outline, outline[1:] + outline[:1]):
        away = sub(place(s*(q[1] - p[1]), -s*(q[0] - p[0]), 0), place(0, 0, 0))
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], away, edge or face)
    return out


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def ring(c, axis, r, n, turn=0.0):
    """n points round c in the plane square to axis."""
    d = unit(axis)
    e = unit(cross(UP if abs(d[1]) < 0.9 else RIGHT, d))
    f = cross(d, e)
    return [add(add(c, e, r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)]


def turned(p, axis, rows, n, key, ends=(False, True), turn=0.0):
    """Lathe work from p along axis. rows are (distance, radius), up the outside, over the rim and down the inside."""
    d, out = unit(axis), []
    pick = key if callable(key) else (lambda i, k: key)
    loops = [ring(add(p, d, h), d, max(r, 1e-6), n, turn) for h, r in rows]
    spokes = ring((0, 0, 0), d, 1.0, n, turn)
    for i, ((h0, r0), (h1, r1)) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            j = (k + 1) % n
            away = add(spokes[k], spokes[j])
            way = add((away[0]*(h1 - h0), away[1]*(h1 - h0), away[2]*(h1 - h0)), d, r0 - r1)
            out += panel([loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]], way, pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub((0, 0, 0), d), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], d, pick(len(rows) - 2, 0))
    return out


def rod(p, q, r, n, key, r1=None):
    return turned(p, sub(q, p), ((0, r), (sqrt(dot(sub(q, p), sub(q, p))), r if r1 is None else r1)), n, key, (False, False))


def mirrored(pieces):
    return [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


def send(a, pieces):
    groups = {}
    for pts, key in pieces:
        groups.setdefault(key, []).append(pts)
    for key, polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, *key)


def bulb(p, way, r, lod):
    """Little incandescent lamp in a brass cup, looking along way."""
    n = 6 if lod == 0 else 4
    if lod:
        return turned(p, way, ((0, r), (1.5*r, 0)), n, BULB)
    return (turned(p, way, ((0, 1.45*r), (0.55*r, 1.25*r), (0.45*r, 1.0*r)), n, BRASS, (False, False)) +
            turned(p, way, ((0.45*r, 1.0*r), (1.25*r, 0.85*r), (1.75*r, 0)), n, BULB))


# ----------------------------------------------------------------------------
# cabinet. The side is one long wave: nose at the coin deck, waist at the window, crest over the light box, back down behind
# ----------------------------------------------------------------------------
EDGE = ((0.172, 0.400), (0.360, 0.396), (0.520, 0.404), (0.620, 0.424), (0.685, 0.452), (0.735, 0.462), (0.785, 0.456), (0.815, 0.432),
        (0.860, 0.398), (0.950, 0.372), (1.080, 0.358), (1.240, 0.354), (1.390, 0.362), (1.510, 0.382), (1.600, 0.408), (1.665, 0.438),
        (1.740, 0.452), (1.820, 0.450), (1.865, 0.432), (1.885, 0.395),                      # front, 20 points of (y, z)
        (1.885, 0.150), (1.868, 0.060), (1.825, -0.040), (1.770, -0.150), (1.728, -0.270), (1.708, -0.400), (1.700, -0.455))      # top
KEEP = (range(27), (0, 2, 4, 5, 7, 9, 11, 13, 15, 16, 18, 19, 20, 22, 24, 26), (0, 3, 5, 7, 9, 13, 16, 19, 20, 23, 26))
INNER, OUTER = 0.362, 0.500


def outward(pts, i):
    """Unit normal of the side profile at point i, as (y, z)."""
    p, q = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
    dy, dz = q[0] - p[0], q[1] - p[1]
    d = sqrt(dy*dy + dz*dz)
    return (-dz/d, dy/d)


def brow(y):
    """The front edge of the side at height y: its point and which way it faces, both as (y, z)."""
    for a, b in zip(EDGE, EDGE[1:20]):
        if a[0] <= y <= b[0]:
            return (y, a[1] + (b[1] - a[1])*(y - a[0])/(b[0] - a[0])), outward((a, b), 0)


def cheek(lod):
    """The +X side, a closed box 138 mm thick with a mirror bevel round the window and a brass bead round its edge."""
    pts = [EDGE[i] for i in KEEP[lod]]
    front, cut = sum(1 for y, z in pts if z > 0.30), 0.022 if lod < 2 else 0.0
    foot = [(0.172, -0.455)]
    inner = [(y, z - cut) if i < front else (y, z) for i, (y, z) in enumerate(pts)] + foot
    outer = pts + foot
    out = panel([(OUTER, y, z) for y, z in outer], RIGHT, TEAL) + panel([(INNER, y, z) for y, z in inner], LEFT, INK)
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        way = (0, *outward((p, q), 0))
        if i < front - 1:
            seen = 0.80 < (p[0] + q[0])/2 < 1.64
            out += panel([(INNER, *inner[i]), (INNER, *inner[i + 1]), (INNER + cut, *q), (INNER + cut, *p)], add(way, LEFT), MIRROR if seen else TEAL)
            out += panel([(INNER + cut, *p), (INNER + cut, *q), (OUTER, *q), (OUTER, *p)], way, WINE if seen else TEAL)
        else:
            out += panel([(INNER, *p), (INNER, *q), (OUTER, *q), (OUTER, *p)], way, TEAL)
    out += panel([(INNER, 1.700, -0.455), (OUTER, 1.700, -0.455), (OUTER, 0.172, -0.455), (INNER, 0.172, -0.455)], REAR, TEAL)
    if lod == 2:
        return out
    bead = []                                                                                # brass bead round the outer edge
    for i, (y, z) in enumerate(pts):
        ny, nz = outward(pts, i)
        bead.append([(OUTER + c, y + h*ny, z + h*nz) for c, h in ((-0.013, 0.0), (-0.008, 0.006), (0.004, 0.006), (0.008, -0.002), (0.0, -0.012))])
    return out + loft(bead, lambda i, k: None if k == 4 else BRASS)


def middle_box(lod):
    """Everything between the sides: the dark well, the coin deck, the hood, the light box, the roof and the back."""
    x, out = INNER, []

    def across(line, way, key):
        return [piece for p, q in zip(line, line[1:]) for piece in panel([(-x, *p), (x, *p), (x, *q), (-x, *q)], way, key)]

    if lod == 2:
        out += across([(0.700, -0.305), (1.629, -0.305)], FRONT, PLATE) + across([(1.629, -0.305), (1.629, 0.339)], DOWN, INK)
        out += across([(0.700, -0.305), (0.700, 0.342)], UP, PIT) + across([(0.700, 0.342), (0.803, 0.342)], REAR, PIT)
        out += across([(0.803, 0.342), (0.712, 0.452)], add(UP, FRONT), CREAM) + across([(0.712, 0.452), (0.655, 0.386)], add(DOWN, FRONT), CHROME)
        out += across([(1.629, 0.339), (1.668, 0.432)], add(DOWN, FRONT), WINE) + across([(1.668, 0.432), (1.690, 0.446), (1.885, 0.430)], FRONT, TEAL)
        out += across([(1.885, 0.430)] + [EDGE[i] for i in KEEP[lod] if i > 19], add(UP, REAR, 0.3), TEAL)
        return out + across([(1.700, -0.452), (0.172, -0.452)], REAR, TEAL2)
    out += across([(0.700, -0.305), (1.629, -0.305)], FRONT, PLATE)                          # back plate for the engine's picture
    out += across([(1.629, -0.305), (1.629, 0.339)], DOWN, INK)                              # ceiling of the well
    out += across([(0.700, -0.305), (0.700, 0.250)], UP, PIT) + across([(0.700, 0.250), (0.640, 0.250)], FRONT, PIT)
    out += across([(0.640, 0.250), (0.640, 0.339)], UP, PIT) + across([(0.640, 0.339), (0.798, 0.339)], REAR, PIT)      # trench
    out += across([(0.798, 0.339), (0.804, 0.342)], add(UP, REAR), BRASS) + across([(0.804, 0.342), (0.800, 0.352)], add(UP, FRONT), BRASS)

    def skin(line, way, key):
        """The same with its ends returned 30 mm, so the groove beside the cheeks never shows a raw edge."""
        ends = [piece for p, q in zip(line, line[1:]) for piece in panel([(x, *p), (x, *q), (x, q[0], q[1] - 0.030), (x, p[0], p[1] - 0.030)], RIGHT, key)]
        return across(line, way, key) + ends + mirrored(ends)

    out += skin([(0.800, 0.352), (0.712, 0.452)], add(UP, FRONT), CREAM)                      # coin deck
    out += skin([(0.712, 0.452), (0.690, 0.457)], FRONT, CHROME) + skin([(0.690, 0.457), (0.668, 0.441), (0.655, 0.386)], add(DOWN, FRONT), CHROME)
    out += across([(1.629, 0.339), (1.634, 0.345)], add(DOWN, FRONT), BRASS) + skin([(1.634, 0.345), (1.668, 0.432)], add(DOWN, FRONT), WINE)
    out += skin([(1.668, 0.432), (1.682, 0.446), (1.858, 0.446), (1.885, 0.420)], FRONT, TEAL)
    out += across([(1.885, 0.420), (1.885, 0.395)] + [EDGE[i] for i in KEEP[lod] if i > 19], add(UP, REAR, 0.3), TEAL)
    out += across([(1.700, -0.452), (0.172, -0.452)], REAR, TEAL2)
    return out


def frame(x0, x1, y0, y1, rows, key):
    """Mitred moulding round a rectangle on the front. rows are (grow, z) from its inner edge, over the top, to its outer edge."""
    loops = [[(x0 - g, y0 - g, z), (x1 + g, y0 - g, z), (x1 + g, y1 + g, z), (x0 - g, y1 + g, z)] for g, z in rows]
    out = []
    for (g0, z0), (g1, z1), p, q in zip(rows, rows[1:], loops, loops[1:]):
        for k, (a, b) in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))):
            out += panel([p[k], p[(k + 1) % 4], q[(k + 1) % 4], q[k]], (a*(z0 - z1), b*(z0 - z1), g1 - g0), key)
    return out


def bead(line, place, w, rise, key):
    """Low ridge along an open line of (u, v) points on a surface, closed down to it. w is its width, or (first, last)."""
    rows, (w0, w1) = [], w if isinstance(w, tuple) else (w, w)
    for i, p in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        d = 2*sqrt((b[0] - a[0])**2 + (b[1] - a[1])**2)/(w0 + (w1 - w0)*i/(len(line) - 1))
        nu, nv = (a[1] - b[1])/d, (b[0] - a[0])/d
        rows.append([place(p[0] + nu, p[1] + nv, 0), place(p[0], p[1], rise), place(p[0] - nu, p[1] - nv, 0)])
    out = sheet([list(r) for r in zip(*rows)], sub(place(0, 0, 1), place(0, 0, 0)), key)
    for r, q in ((rows[0], rows[1]), (rows[-1], rows[-2])):
        out += panel(r, sub(middle(r), middle(q)), key)
    return out


def shell(place, u0, v0, r, rise, keys, ribs=7):
    """Scallop in relief, hinge at the bottom."""
    up, o, rim = sub(place(0, 0, 1), place(0, 0, 0)), place(0, 0, 0), []
    for i in range(2*ribs + 1):
        t = pi*(0.93 - 0.86*i/(2*ribs))
        e, h = (r, rise) if i % 2 else (0.92*r, 0.35*rise)
        rim.append((u0 + e*cos(t), v0 + e*sin(t), h))
    hub, out = (u0, v0, 0.6*rise), []
    for i, (p, q) in enumerate(zip(rim, rim[1:])):
        out += panel([place(*hub), place(*p), place(*q)], up, keys[i % 2])
        out += panel([place(*p), place(*q), place(q[0], q[1], 0), place(p[0], p[1], 0)], sub(place(p[0] + q[0] - 2*u0, p[1] + q[1] - 2*v0, 0), o), keys[1])
    for p in (rim[0], rim[-1]):
        out += panel([place(*hub), place(*p), place(p[0], p[1], 0), place(u0, v0, 0)], sub(place(0, -1, 0), o), keys[1])
    k = 0.30*r
    return out + slab([(u0 - k, v0 - 0.45*k), (u0 + k, v0 - 0.45*k), (u0 + 0.75*k, v0 + 0.45*k), (u0 - 0.75*k, v0 + 0.45*k)], place, 0, 0.85*rise, keys[1])


SIGN_BOX = (0.310, 1.702, 1.838, 0.4480)                                                     # half width, bottom, top, face


def light_box(lod):
    """Blank lit sign in a moulded frame on the hood, a scallop at either end of it."""
    w, y0, y1, z = SIGN_BOX
    out = panel([(-w, y0, z), (w, y0, z), (w, y1, z), (-w, y1, z)], FRONT, SIGN)
    if lod == 2:
        return out
    out += frame(-w, w, y0, y1, ((0, z), (0.003, 0.4585), (0.012, 0.4595), (0.018, 0.4460)), BRASS)
    for u in (-0.436, 0.436):
        out += shell(lambda a, b, h: (-a, b, 0.4490 + h), u, 1.744, 0.056, 0.013, (CREAM, CREAM2), 7 if lod == 0 else 3)
        if lod == 0:
            out += bulb((-u, 1.746, 0.4570), FRONT, 0.007, lod)
    return out


def door(u, v, h):
    """On the lower front, u to the player's right."""
    return (-u, v, 0.386 + h)


def front(lod):
    """Below the deck: coin return with a real mouth and a cup to scoop from, and the service door with its keys left in."""
    x, z, out = INNER, 0.386, []
    if lod == 2:
        out += panel([(-x, 0.172, z), (x, 0.172, z), (x, 0.655, z), (-x, 0.655, z)], FRONT, TEAL)
        out += panel([(-0.155, 0.480, z + 0.004), (0.155, 0.480, z + 0.004), (0.155, 0.625, z + 0.004), (-0.155, 0.625, z + 0.004)], FRONT, PIT)
        return out + panel([(-0.300, 0.200, z + 0.004), (0.300, 0.200, z + 0.004), (0.300, 0.425, z + 0.004), (-0.300, 0.425, z + 0.004)], FRONT, WINE)
    mx, m0, m1, back = 0.155, 0.470, 0.625, 0.262
    for x0, x1, y0, y1 in ((-x, x, 0.172, m0), (-x, x, m1, 0.655), (-x, -mx, m0, m1), (mx, x, m0, m1)):
        out += panel([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], FRONT, TEAL)
    out += panel([(-mx, 0.540, back), (mx, 0.540, back), (mx, m1, back), (-mx, m1, back)], FRONT, PIT)
    out += panel([(-mx, m0, z), (mx, m0, z), (mx, 0.540, back), (-mx, 0.540, back)], UP, CHROME)
    out += panel([(-mx, m1, z), (mx, m1, z), (mx, m1, back), (-mx, m1, back)], DOWN, PIT)
    jamb = panel([(mx, m0, z), (mx, m1, z), (mx, m1, back), (mx, 0.540, back)], LEFT, INK)
    jamb += panel([(x, 0.172, z), (x, 0.655, z), (x, 0.655, z - 0.030), (x, 0.172, z - 0.030)], RIGHT, TEAL)
    out += jamb + mirrored(jamb)
    # the cup
    rim = [(-0.172, z), (-0.166, 0.428), (-0.132, 0.450), (-0.066, 0.461), (0.0, 0.464), (0.066, 0.461), (0.132, 0.450), (0.166, 0.428), (0.172, z)]
    rim = rim if lod == 0 else [rim[i] for i in (0, 2, 4, 6, 8)]
    lines = [[(k*p, y, z + g*(q - z)) for p, q in rim] for k, y, g in ((0.86, 0.448, 0.72), (1.0, 0.500, 1.0), (0.96, 0.500, 0.90), (0.83, 0.4705, 0.62))]
    out += sheet(lines[:2], FRONT, CHROME) + sheet(lines[1:3], UP, BRASS) + sheet(lines[2:], REAR, CHROME)
    out += panel(lines[3], UP, CHROME) + panel(lines[0], DOWN, CHROME)
    out += frame(-mx, mx, m0, m1, ((0, z), (0.004, 0.396), (0.014, 0.398), (0.020, z)), BRASS)
    return out + service(lod)


def service(lod):
    face = lambda u, v, h: door(u, v, h + 0.010)
    out = slab([(-0.300, 0.200), (0.300, 0.200), (0.300, 0.425), (-0.300, 0.425)], door, 0.0, 0.010, WINE, BRASS)
    if lod:
        return out
    out += frame(-0.218, 0.274, 0.226, 0.399, ((0, 0.3960), (0.002, 0.4005), (0.009, 0.4005), (0.011, 0.3960)), CREAM2)
    out += shell(face, -0.028, 0.270, 0.094, 0.011, (CREAM, CREAM2))
    for u in (-0.200, 0.144):                                                                # vents either side of the scallop
        for v in (0.258, 0.284, 0.310, 0.336, 0.362):
            out += bead([(u - 0.052, v), (u + 0.052, v)], face, 0.013, 0.005, BRASS2)
    for v in (0.242, 0.383):                                                                 # hinges on the player's left
        out += turned(door(-0.303, v - 0.026, 0.012), UP, ((0, 0.0062), (0.052, 0.0062)), 6, BRASS, (True, True))
        out += slab([(-0.297, v - 0.020), (-0.284, v - 0.020), (-0.284, v + 0.020), (-0.297, v + 0.020)], face, 0, 0.0025, BRASS)
    u, v = 0.262, 0.346                                                                      # lock, key, ring and a cork float
    out += turned(face(u, v, 0), FRONT, ((0, 0.020), (0.005, 0.020), (0.009, 0.014)), 10, BRASS)
    out += turned(face(u, v, 0.009), FRONT, ((0, 0.0075), (0.006, 0.0075)), 8, CHROME)
    c = face(u, v, 0.030)
    out += rod(face(u, v, 0.012), c, 0.0028, 4, CHROME)
    oval = [(0.013*cos(tau*k/8), 0.010*sin(tau*k/8)) for k in range(8)]
    out += slab(oval, lambda a, b, h: (c[0] + h, c[1] + a, c[2] + b), -0.0017, 0.0017, CHROME, CHROME, True)
    o = (c[0], c[1] - 0.019, c[2] + 0.003)
    links = [[(o[0] + (0.012 + 0.0016*cos(tau*j/3))*cos(tau*k/8), o[1] + (0.012 + 0.0016*cos(tau*j/3))*sin(tau*k/8), o[2] + 0.0016*sin(tau*j/3))
              for j in range(3)] for k in range(9)]
    out += loft(links, BRASS2)
    out += turned((o[0], o[1] - 0.009, o[2]), DOWN, ((0, 0.004), (0.006, 0.0125), (0.016, 0.0165), (0.026, 0.0165), (0.042, 0.0150), (0.050, 0.0090)), 8,
                  lambda i, k: RED if i == 2 else CORK)
    out += slab([(-0.006, 0), (0.004, 0), (0.004, -0.036), (-0.001, -0.040), (-0.006, -0.033)], lambda a, b, h: (o[0] + 0.012 + a, o[1] - 0.004 + b, o[2] + 0.006 + h),
                0, 0.0028, BRASS, BRASS, True)                                               # and the key to the cash box
    return out + turned(face(u, 0.394, 0), FRONT, ((0, 0.012), (0.008, 0.012), (0.011, 0.008)), 8, CHROME)      # catch


# ----------------------------------------------------------------------------
# coin deck
# ----------------------------------------------------------------------------
def deck(u, v, h):
    """On the sloping deck: u to the player's right, v up the slope from the nose, 0 to 0.133, h off it."""
    return (-u, 0.712 + 0.6607*v + 0.7507*h, 0.452 - 0.7507*v + 0.6607*h)


DECK_UP = (0, 0.7507, 0.6607)
BUTTON, SLIDE, DISH = (0.215, 0.066), (-0.215, 0.066), (0.045, 0.066)                        # (u, v) on the deck


def controls(lod):
    """Drop button, slide with a grooved grip, a dish for your change and a hand rail worn pale in the middle."""
    (bu, bv), (su, sv) = BUTTON, SLIDE
    if lod == 2:
        out = []
        for u, v, w, d, key in ((bu, bv, 0.040, 0.036, RED), (su, sv, 0.032, 0.026, BRASS)):
            out += panel([deck(u - w, v - d, 0.012), deck(u + w, v - d, 0.012), deck(u + w, v + d, 0.012), deck(u - w, v + d, 0.012)], DECK_UP, key)
        return out
    p, n = deck(bu, bv, 0), (16, 8)[lod]
    if lod:
        out = turned(p, DECK_UP, ((0, 0.054), (0.012, 0.046)), n, BRASS, (False, False)) + turned(p, DECK_UP, ((0.008, 0.041), (0.034, 0.022)), n, RED)
        out += slab([(su - 0.130, sv - 0.036), (su + 0.130, sv - 0.036), (su + 0.130, sv + 0.036), (su - 0.130, sv + 0.036)], deck, 0, 0.004, WINE)
        out += slab([(su - 0.030, sv - 0.024), (su + 0.030, sv - 0.024), (su + 0.030, sv + 0.024), (su - 0.030, sv + 0.024)], deck, 0.004, 0.034, BRASS)
        return out + rod((-0.360, 0.700, 0.4555), (0.360, 0.700, 0.4555), 0.0115, 5, TIMBER)
    out = turned(p, DECK_UP, ((0, 0.054), (0.007, 0.054), (0.013, 0.047), (0.013, 0.041), (0.004, 0.038)), n, BRASS, (False, False))
    out += panel(ring(deck(bu, bv, 0.0035), DECK_UP, 0.0385, n), DECK_UP, GAP)
    out += turned(p, DECK_UP, ((0.004, 0.0345), (0.022, 0.0345), (0.031, 0.0280), (0.036, 0.0160), (0.037, 0)), n, RED, (False, False))
    out += slab([(su - 0.135, sv - 0.038), (su + 0.135, sv - 0.038), (su + 0.145, sv - 0.028), (su + 0.145, sv + 0.028), (su + 0.135, sv + 0.038),
                 (su - 0.135, sv + 0.038), (su - 0.145, sv + 0.028), (su - 0.145, sv - 0.028)], deck, 0, 0.003, WINE, BRASS)
    out += panel([deck(su - 0.126, sv - 0.009, 0.0045), deck(su + 0.126, sv - 0.009, 0.0045), deck(su + 0.126, sv + 0.009, 0.0045), deck(su - 0.126, sv + 0.009, 0.0045)], DECK_UP, GAP)
    for v in (sv - 0.013, sv + 0.013):
        out += slab([(su - 0.132, v - 0.003), (su + 0.132, v - 0.003), (su + 0.132, v + 0.003), (su - 0.132, v + 0.003)], deck, 0.003, 0.012, BRASS)
    out += slab([(su - 0.036, sv - 0.027), (su + 0.036, sv - 0.027), (su + 0.036, sv + 0.027), (su - 0.036, sv + 0.027)], deck, 0.0125, 0.0185, BRASS2)
    grip = [(-0.030, 0.0185), (-0.027, 0.033), (-0.019, 0.037), (-0.015, 0.030), (-0.011, 0.037), (-0.004, 0.0385), (0.0, 0.031), (0.004, 0.0385),
            (0.011, 0.037), (0.015, 0.030), (0.019, 0.037), (0.027, 0.033), (0.030, 0.0185)]
    out += slab(grip, lambda a, b, h: deck(su + a, sv + h, b), -0.022, 0.022, BRASS, BRASS, True)
    out += turned(deck(*DISH, 0), DECK_UP, ((0, 0.037), (0.005, 0.037), (0.008, 0.033), (0.003, 0.024), (0.002, 0)), 12, lambda i, k: BRASS if i < 2 else CHROME, (False, False))
    for line in ([(-0.356, 0.007), (0.356, 0.007)], [(-0.356, 0.125), (0.356, 0.125)], [(-0.354, 0.004), (-0.354, 0.128)], [(0.354, 0.004), (0.354, 0.128)]):
        out += bead(line, deck, 0.008, 0.003, BRASS)
    for x0, x1, key in ((-0.376, -0.130, TIMBER), (-0.130, 0.110, TIMBER2), (0.110, 0.376, TIMBER)):
        out += turned((x0, 0.700, 0.4555), RIGHT, ((0, 0.0110), (x1 - x0, 0.0110)), 8, key, (x0 < -0.3, x1 > 0.3))
    for x in (-0.369, -0.130, 0.110, 0.369):
        out += turned((x - 0.007, 0.700, 0.4555), RIGHT, ((0, 0.0110), (0, 0.0130), (0.014, 0.0130), (0.014, 0.0110)), 8, BRASS, (False, False))
    return out


# ----------------------------------------------------------------------------
# the pier it stands on: piles in painted water, crossed irons and a planked deck
# ----------------------------------------------------------------------------
def pier(lod):
    if lod == 2:
        return block(-0.430, 0.430, 0, 0.150, -0.440, 0.372, TAR, 'du') + block(-0.508, 0.508, 0.148, 0.174, -0.464, 0.464, TIMBER, 'd')
    out = block(-0.505, 0.505, 0, 0.026, -0.462, 0.462, SLATE, 'du') + panel([(x, 0.026, z) for x, z in ((-0.505, -0.462), (0.505, -0.462), (0.505, 0.462), (-0.505, 0.462))], UP, TEAL2)
    out += block(-0.430, 0.430, 0.026, 0.150, -0.440, 0.372, PIT, 'du') + block(-0.508, 0.508, 0.148, 0.172, -0.464, 0.460, TAR if lod == 0 else TIMBER)
    xs, zs = ((-0.470, -0.235, 0, 0.235, 0.470), (0.430, 0.130, -0.150, -0.430)) if lod == 0 else ((-0.470, 0, 0.470), (0.430, -0.430))
    for px, pz in [(x, zs[0]) for x in xs] + [(s*0.470, z) for s in (-1, 1) for z in zs[1:]]:
        out += turned((px, 0.026, pz), UP, ((0, 0.026), (0.045, 0.022), (0.122, 0.021)), 6 if lod == 0 else 4,
                      lambda i, k: TAR if i == 0 else TIMBER2, (False, False))
        if lod == 0:                                                                         # a frill of foam round each pile
            out += turned((px, 0.026, pz), UP, ((0, 0.034), (0.006, 0.030), (0.006, 0.022)), 6, FOAM, (False, False), 0.3)
    if lod:
        return out
    bays = [((x0, 0.430), (x1, 0.430)) for x0, x1 in zip(xs, xs[1:])]
    bays += [((s*0.470, z0), (s*0.470, z1)) for s in (-1, 1) for z0, z1 in zip(zs, zs[1:])]
    for (ax, az), (bx, bz) in bays:
        ex, ez = (0.0, 0.006) if az == bz else (0.006, 0.0)
        for s, y0, y1 in ((1, 0.046, 0.140), (-1, 0.140, 0.046)):
            out += rod((ax + s*ex, y0, az + s*ez), (bx + s*ex, y1, bz + s*ez), 0.0048, 4, IRON)
    w = 1.016/14
    for i in range(14):                                                                      # plank ends, no two quite level
        x0 = -0.508 + w*i
        out += block(x0 + 0.0014, x0 + w - 0.0014, 0.151, 0.1745 + 0.0006*((i*5) % 4), 0.340, 0.4618 + 0.0009*((i*3) % 5), (TIMBER, TIMBER2, DRIFT)[(i*2) % 3], 'bdlr')
    return out


# ----------------------------------------------------------------------------
# the sides, painted and in relief: the great wave again, running forward under a rising mirror
# ----------------------------------------------------------------------------
def side(u, v, h):
    """On the +X side: u forward, v up, h off the paint."""
    return (OUTER + h, v, u)


def fish(place, u, v, long, tilt, rise):
    """Mackerel, dark above and silver below."""
    def at(a, b, h=0.0):
        return place(u + long*(a*cos(tilt) - b*sin(tilt)), v + long*(a*sin(tilt) + b*cos(tilt)), h)

    up = sub(place(0, 0, 1), place(0, 0, 0))
    top, root, notch = at(0.08, 0.02, rise), at(-0.34, 0, 0.5*rise), at(-0.42, 0)
    out = []
    for p, q, key in (((0.50, 0), (0.14, 0.14), SEA), ((0.14, 0.14), (-0.34, 0.03), SEA), ((-0.34, -0.03), (0.14, -0.14), CHROME), ((0.14, -0.14), (0.50, 0), CHROME)):
        out += panel([top, at(*p), at(*q)], up, key)
    out += panel([top, at(-0.34, 0.03), root], up, SEA) + panel([top, root, at(-0.34, -0.03)], up, CHROME)
    for s in (1, -1):
        out += panel([root, at(-0.34, 0.03*s), at(-0.52, 0.15*s)], up, TEAL2) + panel([root, at(-0.52, 0.15*s), notch], up, TEAL2)
    return out


def flank(lod):
    out = curl(side, 0.560, -0.374, 0.585, 0.015, lod)
    if lod == 2:
        return out
    out += slab([(-0.440, 0.566), (0.386, 0.566), (0.386, 0.588), (-0.440, 0.588)], side, 0, 0.018, BRASS)
    out += slab([(-0.425, 0.205), (0.336, 0.205), (0.352, 0.221), (0.352, 0.529), (0.336, 0.545), (-0.425, 0.545), (-0.441, 0.529), (-0.441, 0.221)], side, 0, 0.006, WINE, BRASS)
    u, v, n = 0.020, 1.120, (14, 8)[lod]
    out += slab([(u + 0.112*cos(tau*k/n), v + 0.112*sin(tau*k/n)) for k in range(n)], side, 0, 0.007, MIRROR, BRASS)
    reach = (0.285, 0.330, 0.450, 0.740, 0.660, 0.620, 0.620, 0.460, 0.420)
    for i, r in enumerate(reach):
        if lod and i % 2 == 0:
            continue
        t = (10 + 20*i)*pi/180
        out += bead([(u + 0.126*cos(t), v + 0.126*sin(t)), (u + r*cos(t), v + r*sin(t))], side, (0.012, 0.070 if r > 0.4 else 0.050), 0.006, WINE2 if i % 2 else CREAM)
    if lod:
        return out
    out += claws(side, 0.560, -0.374, 0.585, 0.015, 0.0)
    line = [EDGE[i] for i in range(27)]
    line = [(z - 0.030*outward(line, i)[1], y - 0.030*outward(line, i)[0]) for i, (y, z) in enumerate(line)]
    out += bead(line, side, 0.007, 0.0035, CREAM2)
    skirt = lambda a, b, h: side(a, b, h + 0.006)
    for a, b, long, tilt in ((0.250, 0.470, 0.120, 0.10), (0.120, 0.415, 0.135, 0.16), (0.262, 0.355, 0.105, 0.05), (0.030, 0.330, 0.115, 0.12), (0.165, 0.285, 0.095, -0.04), (-0.055, 0.440, 0.100, 0.20)):
        out += fish(skirt, a, b, long, tilt, 0.009)
    for b in (0.260, 0.284, 0.308, 0.332, 0.356, 0.380):                                     # ventilator
        out += bead([(-0.390, b), (-0.180, b)], skirt, 0.013, 0.005, BRASS2)
    return out


def flute(x, w, y0, y1, rise, key):
    """Ridge up the front of the +X side at x, following its curve."""
    pts = [(y0, brow(y0)[0][1])] + [p for p in EDGE[:20] if y0 < p[0] < y1] + [(y1, brow(y1)[0][1])]
    rows = []
    for i, (y, z) in enumerate(pts):
        ny, nz = outward(pts, i)
        rows.append([(x - w/2, y, z), (x, y + rise*ny, z + rise*nz), (x + w/2, y, z)])
    out = sheet([list(r) for r in zip(*rows)], FRONT, key)
    for r, q in ((rows[0], rows[1]), (rows[-1], rows[-2])):
        out += panel(r, sub(middle(r), middle(q)), key)
    return out


def rear(lod):
    """Service panel for whoever holds the keys. Never seen in the row, but it is there."""
    if lod:
        return []
    place = lambda u, v, h: (u, v, -0.452 - h)
    out = slab([(-0.300, 0.300), (0.300, 0.300), (0.300, 1.180), (-0.300, 1.180)], place, 0, 0.007, WINE, BRASS2)
    face = lambda u, v, h: place(u, v, h + 0.007)
    for v in (0.98, 1.01, 1.04, 1.07, 1.10):
        out += bead([(-0.200, v), (0.200, v)], face, 0.016, 0.006, BRASS2)
    for v in (0.42, 0.74, 1.06):
        out += turned(face(0.276, v, 0), REAR, ((0, 0.011), (0.005, 0.011)), 6, CHROME)
    return out


# ----------------------------------------------------------------------------
# the crown: a great wave, a sunburst mirror and slate at low water. Drawn as the player sees it, u to their right
# ----------------------------------------------------------------------------
def stage(u, v, h):
    return (-u, v, 0.300 + h)


BACKS = ((-0.10, 0.00), (0.02, 0.22), (0.10, 0.44), (0.22, 0.66), (0.38, 0.84), (0.57, 0.95), (0.76, 0.97), (0.93, 0.90), (1.03, 0.78), (1.06, 0.64))
FACES = ((1.32, 0.00), (0.95, 0.10), (0.70, 0.21), (0.57, 0.37), (0.55, 0.52), (0.62, 0.65), (0.74, 0.73), (0.87, 0.74), (0.98, 0.70), (1.06, 0.64))


def curl(place, scale, u0, v0, h, lod, back=False):
    """The great wave, carved in three flutes and curling over with foam on its back. Closed down to the surface behind."""
    take = (tuple(range(10)), (0, 2, 4, 5, 7, 9), (0, 3, 6, 9))[lod]

    def at(t, i, k):
        u, v = mix(BACKS[i], FACES[i], t)
        return place(u0 + scale*u, v0 + scale*v, h*k)

    rows = (((0, 0.0), (0, 0.62), (0.10, 1.0), (0.36, 0.55), (0.40, 0.95), (0.68, 0.50), (0.72, 0.80), (1, 0.45), (1, 0.0)),
            ((0, 0.0), (0, 0.8), (0.20, 1.0), (1, 0.55), (1, 0.0)), ((0, 0.9), (0.30, 1.0), (1, 0.6)))[lod]
    tone = ((FOAM, FOAM, TEAL2, SEA, SEA, MILK, MILK, TEAL), (FOAM, FOAM, SEA, TEAL), (FOAM, SEA))[lod]
    up = sub(place(0, 0, 1), place(0, 0, 0))
    out = panel([at(0, i, 0) for i in take] + [at(1, i, 0) for i in take[::-1]], sub((0, 0, 0), up), TEAL) if back else []
    for i, j in zip(take, take[1:]):
        for ((t0, k0), (t1, k1)), key in zip(zip(rows, rows[1:]), tone):
            way = up if t0 != t1 else sub(at(t0, i, 0), at(1 - t0, i, 0))
            out += panel([at(t0, i, k0), at(t0, j, k0), at(t1, j, k1), at(t1, i, k1)], way, key)
    return out


CLAWS = (((0.50, 0.92), (0.66, 0.965), (0.66, 1.075)), ((0.68, 0.97), (0.82, 0.955), (0.90, 1.060)), ((0.82, 0.95), (0.94, 0.89), (1.06, 0.985)),
         ((0.93, 0.90), (1.02, 0.79), (1.16, 0.860)), ((1.01, 0.80), (1.06, 0.66), (1.20, 0.700)), ((1.06, 0.68), (0.98, 0.70), (1.10, 0.520)),
         ((0.98, 0.71), (0.88, 0.74), (0.96, 0.560)), ((0.87, 0.75), (0.76, 0.735), (0.83, 0.610)))


def claw(place, p, q, tip, low, high):
    """Finger of foam from the base p q out to tip."""
    a, b, c = place(*p, low), place(*q, low), place(*tip, (low + high)/2)
    m, up = place((p[0] + q[0])/2, (p[1] + q[1])/2, high), sub(place(0, 0, 1), place(0, 0, 0))
    return panel([a, m, c], up, FOAM) + panel([m, b, c], up, FOAM) + panel([a, b, c], sub((0, 0, 0), up), FOAM)


def claws(place, scale, u0, v0, h, low):
    return [piece for three in CLAWS for piece in claw(place, *[(u0 + scale*a, v0 + scale*b) for a, b in three], low*h, 1.1*h)]


def rollers(lod):
    """Rows of waves across the front of the stage."""
    out, n = [], (7, 5, 3)[lod]
    rows = ((1.965, 0.050, 0.030, TEAL2, 0.35, 1.884), (1.938, 0.088, 0.026, SEA, 0.0, 1.884), (1.912, 0.124, 0.022, MILK, 0.6, 1.866))
    for row, (y, h, amp, key, shift, foot) in enumerate(rows[2:] if lod == 2 else rows):
        crest = [(-0.490, y)]
        step = 0.980/n
        for i in range(n):
            left = -0.490 + step*i
            for t, k in (((0.18 + 0.1*shift, -0.55), (0.48 + 0.1*shift, 0.25), (0.70 + 0.1*shift, 1.0), (0.84 + 0.1*shift, 0.35)) if lod == 0 else
                         ((0.25 + 0.1*shift, -0.5), (0.68 + 0.1*shift, 1.0))):
                crest.append((left + step*t, y + amp*k))
        crest.append((0.490, y))
        lines = [[stage(u, v - 0.004, h - 0.030) for u, v in crest], [stage(u, v, h - 0.004) for u, v in crest],
                 [stage(u, v - 0.012, h + 0.004) for u, v in crest], [stage(u, foot, h + 0.010) for u, v in crest]]
        lines = (lines, [lines[0], lines[1], lines[3]], [lines[1], lines[3]])[lod]
        out += sheet(lines, add(FRONT, UP, 0.8), lambda i, k: key if i == len(lines) - 2 else FOAM)
        if row == 0 and lod == 0:
            out += sheet([lines[0], [stage(u, foot, h - 0.030) for u, v in crest]], REAR, TEAL)
        for u in (-0.490, 0.490) if lod < 2 else ():                                         # ends
            out += panel([stage(u, y - 0.004, h - 0.030), stage(u, y, h - 0.004), stage(u, foot, h + 0.010), stage(u, foot, h - 0.030)],
                         (-u, 0, 0), key)
    return out


SUN = (0.075, 1.995)


def sunburst(lod):
    """Round fish-eye mirror with a brass rim and spear rays. The rays make the skyline between the wave and the rocks."""
    (u, v), out = SUN, []
    if lod == 2:
        for t in (0.21*pi, 0.50*pi, 0.79*pi):
            d, c = (cos(t), sin(t)), (-sin(t), cos(t))
            out += panel([stage(u + r*d[0] + w*c[0], v + r*d[1] + w*c[1], 0.020) for r, w in ((0.05, 0), (0.12, 0.034), (0.236, 0), (0.12, -0.034))], FRONT, BRASS)
        return out + panel(ring(stage(u, v, 0.045), FRONT, 0.084, 6), FRONT, MIRROR)
    n, count = (16, 10)[lod], (13, 9)[lod]
    for i in range(count):
        t = -0.12*pi + 1.24*pi*i/(count - 1)
        long, w = 0.236 if i % 2 == 0 else 0.186, (0.016, 0.022)[lod]
        d, c = (cos(t), sin(t)), (-sin(t), cos(t))
        if lod == 0 and i % 2 and i > 1:                                                     # a lamp on the end of each short ray
            out += bulb(stage(u + 0.172*d[0], v + 0.172*d[1], 0.018), FRONT, 0.0085, lod)
        a0, tip = (u + 0.060*d[0], v + 0.060*d[1]), (u + long*d[0], v + long*d[1])
        mid = (u + 0.120*d[0], v + 0.120*d[1])
        l, r = (mid[0] + w*c[0], mid[1] + w*c[1]), (mid[0] - w*c[0], mid[1] - w*c[1])
        key = BRASS if i % 2 == 0 else CREAM
        top = stage(*mid, 0.030)
        for p, q in ((a0, l), (l, tip), (tip, r), (r, a0)):
            out += panel([stage(*p, 0.016), stage(*q, 0.016), top], FRONT, key)
        out += panel([stage(*p, 0.016) for p in (a0, l, tip, r)], REAR, BRASS2)
    c = stage(u, v, 0.0)
    out += turned(c, FRONT, ((0.010, 0.086), (0.040, 0.086), (0.046, 0.078), (0.040, 0.071)) if lod == 0 else ((0.010, 0.084), (0.040, 0.080)), n, BRASS, (True, lod > 0))
    if lod == 0:
        out += turned(c, FRONT, ((0.040, 0.071), (0.056, 0.052), (0.064, 0.028), (0.067, 0)), n, MIRROR, (False, False))
    elif lod == 1:
        out += turned(c, FRONT, ((0.041, 0.070), (0.062, 0)), n, MIRROR, (False, False))
    return out


ROCKS = (((0.180, 1.884), (0.200, 1.960), (0.232, 1.985), (0.246, 2.036), (0.286, 2.052), (0.330, 2.046), (0.350, 2.002), (0.374, 1.988), (0.382, 1.960), (0.488, 1.948), (0.488, 1.884)),
         ((0.215, 1.884), (0.238, 1.930), (0.262, 1.990), (0.300, 2.006), (0.318, 1.960), (0.360, 1.948), (0.380, 1.884)),
         ((0.340, 1.884), (0.356, 1.944), (0.392, 1.934), (0.412, 1.965), (0.446, 1.930), (0.470, 1.884)))


def slates(lod):
    """Low water rocks with a lighthouse, an engine house and the sea breaking on them."""
    out = slab(list(ROCKS[0]) if lod == 0 else [ROCKS[0][i] for i in (0, 3, 5, 7, 9, 10)], stage, 0.0, 0.060, SLATE2, SLATE3, lod < 2)
    base, n = stage(0.300, 2.030, 0.026), (8, 6, 4)[lod]
    if lod:
        out += turned(base, UP, ((0, 0.034), (0.150, 0.023)), n, CREAM, (False, False))
        return out + turned(add(base, UP, 0.150), UP, ((0, 0.028), (0.058, 0)), n, WINE, (lod == 1, False))
    out += slab(list(ROCKS[1]), stage, 0.060, 0.074, SLATE, SLATE3) + slab(list(ROCKS[2]), stage, 0.060, 0.080, SLATE, SLATE3)
    out += turned(base, UP, ((0, 0.034), (0.050, 0.030), (0.100, 0.026), (0.150, 0.023)), n, lambda i, k: (CREAM, WINE, CREAM)[i], (False, False))
    out += turned(add(base, UP, 0.150), UP, ((0, 0.031), (0.007, 0.031)), n, TEAL, (True, True))
    out += turned(add(base, UP, 0.157), UP, ((0, 0.016), (0.024, 0.016)), n, BULB, (False, False))
    out += turned(add(base, UP, 0.181), UP, ((0, 0.024), (0.012, 0.018), (0.027, 0)), n, WINE, (True, False))
    # engine house on the ledge, its stack beside it
    out += slab([(0.392, 1.942), (0.442, 1.942), (0.442, 2.006), (0.417, 2.032), (0.392, 2.006)], stage, 0.012, 0.044, SLATE3, SLATE2, True)
    out += slab([(0.408, 1.955), (0.426, 1.955), (0.426, 1.988), (0.417, 1.997), (0.408, 1.988)], stage, 0.044, 0.0455, INK)
    out += turned(stage(0.459, 1.940, 0.028), UP, ((0, 0.0090), (0.084, 0.0072), (0.084, 0.0066), (0.112, 0.0060)), 6, lambda i, k: SLATE3 if i < 2 else WINE2)
    for p, q, tip in (((0.166, 1.950), (0.192, 1.946), (0.158, 2.010)), ((0.186, 1.950), (0.212, 1.952), (0.196, 2.046)), ((0.208, 1.954), (0.234, 1.950), (0.232, 2.020)),
                      ((0.330, 1.940), (0.352, 1.944), (0.338, 1.992)), ((0.350, 1.940), (0.370, 1.938), (0.366, 1.978))):
        out += claw(stage, p, q, tip, 0.060, 0.092)                                          # spray
    return out


def lugger(lod):
    """Running for home under the curl of the wave."""
    s, t = 0.85, -0.13

    def at(a, b, h):
        return stage(-0.150 + s*(a*cos(t) - b*sin(t)), 1.953 + s*(a*sin(t) + b*cos(t)), 0.062 + h)

    out = slab([(-0.047, 0.018), (-0.036, 0.000), (0.034, 0.000), (0.053, 0.027), (0.018, 0.016)], at, 0, 0.017, INK, CREAM, True)
    out += slab([(-0.036, 0.024), (0.001, 0.021), (-0.002, 0.090), (-0.022, 0.084)], at, 0.004, 0.009, WINE2, WINE, True)
    out += slab([(0.009, 0.022), (0.041, 0.030), (0.027, 0.074), (0.012, 0.077)], at, 0.006, 0.011, WINE2, WINE, True)
    if lod:
        return out
    return out + rod(at(-0.010, 0.012, 0.0105), at(-0.007, 0.097, 0.0105), 0.0016, 3, TIMBER2) + rod(at(0.019, 0.012, 0.0125), at(0.021, 0.083, 0.0125), 0.0014, 3, TIMBER2)


def crown(lod):
    out = curl(stage, 0.300, -0.452, 1.884, 0.075, lod, lod < 2) + sunburst(lod) + slates(lod) + rollers(lod)
    if lod < 2:
        out += claws(stage, 0.300, -0.452, 1.884, 0.075, 0.5) + lugger(lod)
        out += block(-0.130, -0.020, 1.884, 1.935, 0.284, 0.311, TAR, 'd')                   # foot of the sunburst
    return out


def wear():
    """Fifty years of palms, boots and salt. Thin closed chips, 1.4 mm proud of the paint they have taken off."""
    out, ground = [], lambda u, v, h: door(u, v, h)
    chips = ((deck, CREAM2, ((0.292, 0.012), (0.330, 0.010), (0.336, 0.030), (0.318, 0.052), (0.300, 0.036))),          # below the button hand
             (deck, CREAM2, ((-0.030, 0.010), (0.092, 0.012), (0.070, 0.024), (0.018, 0.027), (-0.018, 0.020))),        # where wrists rest
             (deck, BRASS2, ((0.342, 0.112), (0.350, 0.100), (0.350, 0.120))),
             (ground, IRON, ((0.306, 0.186), (0.352, 0.182), (0.356, 0.232), (0.340, 0.214), (0.332, 0.196))),          # boots, bottom right
             (ground, IRON, ((-0.354, 0.180), (-0.262, 0.182), (-0.300, 0.192), (-0.336, 0.206))),
             (ground, IRON, ((0.176, 0.452), (0.186, 0.452), (0.183, 0.436))),                                          # rust under the cup
             (ground, IRON, ((-0.186, 0.456), (-0.174, 0.456), (-0.179, 0.434))),
             (ground, CREAM2, ((-0.360, 0.560), (-0.352, 0.566), (-0.349, 0.612), (-0.360, 0.622))))
    for place, key, outline in chips:
        out += slab(list(outline), place, 0, 0.0014, key)
    return out


def poles(lod):
    """Barley twist brass, as on a galloper."""
    if lod == 2:
        return []
    loops, turns, steps = [], 3.5, 28 if lod == 0 else 8
    for i in range(steps + 1):
        y = 0.800 + 0.860*i/steps
        loops.append(ring((0.402, y, 0.426), UP, 0.0135, 4, tau*turns*i/steps if lod == 0 else 0))
    if lod:
        return loft([loops[0], loops[-1]], BRASS)
    out = loft(loops, BRASS)
    for y, way in ((0.822, UP), (1.640, DOWN)):                                              # turned sockets
        out += turned((0.402, y, 0.426), way, ((0, 0.0215), (0.020, 0.0215), (0.025, 0.0180), (0.034, 0.0160)), 8, BRASS)
    return out


def lamps(lod):
    """Nine lamps up the front of each side between brass beads."""
    out = []
    if lod == 2:
        rows = [(y, brow(y)[0][1] + 0.008) for y in (0.885, 1.235, 1.585)]
        return sheet([[(0.443, y, z) for y, z in rows], [(0.467, y, z) for y, z in rows]], FRONT, BULB)
    for y in ([0.885 + 0.0875*i for i in range(9)] if lod == 0 else [0.90 + 0.17*i for i in range(5)]):
        at, way = brow(y)
        out += bulb((0.455, *at), (0, *way), 0.0115 if lod == 0 else 0.016, lod)
    if lod == 0:
        for x in (0.430, 0.480):
            out += flute(x, 0.007, 0.845, 1.632, 0.004, BRASS)
        for x in (0.407, 0.436, 0.465):
            out += flute(x, 0.017, 0.215, 0.625, 0.006, CREAM2)
    return out


def create(a):
    for lod in (0, 1, 2):
        a.asset('tuppence', lod)
        wing = cheek(lod) + poles(lod) + lamps(lod) + flank(lod)
        send(a, wing + mirrored(wing) + middle_box(lod) + light_box(lod) + front(lod) + controls(lod) + pier(lod) + crown(lod) + rear(lod) +
             (wear() if lod == 0 else []))
