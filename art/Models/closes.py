"""Hard Shoulder FM · group 80 · closes. Three Glasgow tenements to stand shoulder to shoulder.

Game axes, metres: +Y up, +Z is the street, pivot on the pavement in the middle of the footprint. Seen from the street +X is on
the viewer's LEFT and lettering runs from +X to -X. One part 'body', levels 0 1 2. Everything is inside x +-7.80. Below y 2.60
nothing passes z +-5.80 except the stone steps, to z 5.94. Above it nothing passes z 6.38 or z -5.98. The cornice (top y 12.70,
z 6.375) and the ridge (y 16.50, z 0) are the same line on all three at every level, so a street of them runs through.

Triangles by hand count, near middle far: closehouse 2940 603 144, closebar 3444 682 151, closeshop 3095 564 144.

LETTERING. All blank, all face +Z. Centre of the face, then the clear width x height
  closehouse  number (0, 2.970, 5.845) 0.48 x 0.32 on the keystone        carved name (0, 3.700, 5.770) 2.60 x 0.32
  closebar    pub fascia, 'door' (1.090, 2.930, 5.900) 13.00 x 0.36        stair number (-6.700, 2.830, 5.780) 0.46 x 0.24
  closeshop   shop on +X, 'door' (4.290, 3.100, 5.860) 6.00 x 0.34         shop on -X, 'accent' (-4.290, 3.100, 5.860) 6.00 x 0.34
              stair number (0, 2.830, 5.780) 0.46 x 0.24
CLEAR HOLE for wares, closeshop, viewer's right: x -5.760 to -2.960, y 0.720 to 2.120, open at z 5.720, shelf back to dark glass at z 5.020.
DOORS       closehouse leaf x +-0.47, y 0.30 to 2.18, face z 4.345, floor y 0.30, passage x +-0.95, arch crown y 2.90
            closebar corner pair on the line (5.46, z 5.72) to (7.72, z 3.46), sill y 0.12, head y 2.16. Stair door x -6.70, face z 4.61
            closeshop stair door x 0, face z 4.61. Shop doors x 2.03 and x -6.60, y 0.05 to 2.08, face z 5.015
LIGHTS      material 'lamp' faces for you to put lights at: closehouse (0, 2.63, 4.97). closebar (6.95, 2.48, 4.95) in the corner porch,
            (-6.70, 2.36, 5.12) on the stair, swan necks x -4.95 -0.60 4.10 at y 3.47, z 6.21. closeshop (0, 2.36, 5.12), lobbies
            (2.03, 2.48, 5.36) (-6.60, 2.48, 5.36), swan necks x +-2.58 +-5.15 at y 3.61, z 6.21
BELL BOARDS closehouse (-1.55, 1.49, 5.742). closebar (-5.77, 1.43, 5.742). closeshop (-0.95, 1.43, 5.742)
SMOKE       closehouse x +-7.31, z -1.28 to 1.28, y 19.2. closebar x -7.31 y 19.1 and x 0.60 y 19.5. closeshop x 2.57 y 19.3, x -2.57 y 19.1
"""
from math import cos, sin, sqrt, pi, tau

WALL, STONE, SLATE, TRIM, DOOR, ACCENT = ('wall', 'stone'), ('stone', 'stone'), ('slate', 'roof'), ('trim', 'paint'), ('door', 'paint'), ('accent', 'paint')
SOOT, FLAG, SLATE2, LEAD = (0x51443E, 'stone'), (0x8B8478, 'stone'), (0x2E3A45, 'roof'), (0x7C868B, 'metal')
IRON, BRASS, BRASS2, DARK = (0x23292C, 'metal'), (0xC79C43, 'metal'), (0x9C7732, 'metal'), (0x12181C, 'matte')
CLAY, CLAY2, BUFF, CARD = (0xB06A45, 'matte'), (0x95533A, 'matte'), (0xCDB083, 'matte'), (0xEFE6CF, 'paint')
TILE, OCHRE, PLASTER = (0xE8DEC2, 'paint'), (0xCF9A3E, 'paint'), (0xDCD2B8, 'matte')
AMBER, GREEN, LAMP, MOSS = (0xB9803A, 'window'), (0x3C6B55, 'window'), (0xFFE0A8, 'lamp'), (0x5F6A3E, 'stone')
WASH = ((0.75, 0.86, (0xEAE3D2, 'matte')), (0.50, 0.62, (0x6C8CA3, 'matte')), (0.62, 0.74, (0xB24A40, 'matte')), (0.42, 0.90, (0xD7A743, 'matte')), (0.80, 0.80, (0xD9D8CE, 'matte')),
        (0.46, 0.66, (0x56616B, 'matte')), (0.58, 0.56, (0xE3C9B4, 'matte')))

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)
W, S, D, BASE, RIDGE, PITCH = 7.80, 7.72, 5.72, -1.30, 16.50, 0.699       # half width, gable field, wall face, footing, roof
FLOORS, SILLS, HEADS = (0.30, 3.42, 6.42, 9.42), (4.14, 7.14, 10.14), (5.96, 8.96, 11.96)
CUT = 3.46                                                                                     # z where the pub's corner door reaches the +X wall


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


def panel(pts, toward, key):
    """One face turned to look along toward. Repeated points are dropped and a warped quad is split along its proud diagonal."""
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
        if abs(d) > 1e-4:
            return [([p[i] for i in t], key) for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [(p, key)]


def sheet(lines, toward, key):
    """Strips between open lines of points that all look roughly the same way. key is a finish or key(i, k)."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


def out_of(place):
    return sub(place(0, 0, 1), place(0, 0, 0))


def slab(outline, place, h0, h1, face, edge=None, base=False):
    """Closed plate with any flat outline of (u, v) points, standing from h0 to h1 off the surface place(u, v, h)."""
    outline = list(outline)
    out = panel([place(u, v, h1) for u, v in outline], out_of(place), face)
    if base:
        out += panel([place(u, v, h0) for u, v in outline], sub((0, 0, 0), out_of(place)), face)
    s = 1 if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(outline, outline[1:] + outline[:1])) > 0 else -1
    for p, q in zip(outline, outline[1:] + outline[:1]):
        away = sub(place(s*(q[1] - p[1]), -s*(q[0] - p[0]), 0), place(0, 0, 0))
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], away, edge or face)
    return out


def plate(place, u0, u1, v0, v1, h0, h1, face, edge=None, base=False):
    return slab([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], place, h0, h1, face, edge, base)


def pane(place, u0, u1, v0, v1, h, key):
    return panel([place(u0, v0, h), place(u1, v0, h), place(u1, v1, h), place(u0, v1, h)], out_of(place), key)


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def run(place, u0, u1, rows, key, ends=(1, 1)):
    """Moulding along u. rows are (v, h) points of its section: out from the wall, up the front, back over the top."""
    o, out = place(0, 0, 0), []
    for (v0, h0), (v1, h1) in zip(rows, rows[1:]):
        out += panel([place(u0, v0, h0), place(u1, v0, h0), place(u1, v1, h1), place(u0, v1, h1)], sub(place(0, h0 - h1, v1 - v0), o), key)
    for u, s, on in ((u0, -1, ends[0]), (u1, 1, ends[1])):
        if on:
            out += panel([place(u, v, h) for v, h in rows], sub(place(s, 0, 0), o), key)
    return out


def ring(c, axis, r, n, turn=0.0):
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


def rod(p, q, r, n, key, ends=(False, False)):
    return turned(p, sub(q, p), ((0, r), (sqrt(dot(sub(q, p), sub(q, p))), r)), n, key, ends)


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


# the four walls as drawing boards: u along the wall, v up, h out of it
def F(x, y, h):
    return (x, y, D + h)


def B(x, y, h):
    return (x, y, -D - h)


def R(z, y, h):
    return (S + h, y, z)


def L(z, y, h):
    return (-S - h, y, z)


# ----------------------------------------------------------------------------
# openings
# ----------------------------------------------------------------------------
def glass(i):
    """Five near neighbours of the same blue, so no two lights side by side are quite one pane."""
    return (0x274350, 0x2C4B56, 0x223B48, 0x31525C, 0x264650)[i % 5], 'window'


def wall(place, u0, u1, v0, v1, holes, key):
    """Flat face with rectangular holes, in upright strips cut on the jambs."""
    out, us = [], sorted({u0, u1, *(h for hole in holes for h in hole[:2])})
    for a, b in zip(us, us[1:]):
        cuts, low = sorted((h[2], h[3]) for h in holes if h[0] < (a + b)/2 < h[1]), v0
        for c, d in cuts + [(v1, v1)]:
            if c - low > 1e-6:
                out += pane(lambda u, v, h: place(u, v, h), a, b, low, c, 0, key)
            low = d
    return out


def recess(place, a, b, v0, v1, h0, h1, key):
    """Inside faces of an opening from h0 back to h1: two jambs, the head."""
    o, out = place(0, 0, 0), []
    for p, q, way in (((a, v0), (a, v1), (1, 0)), ((b, v0), (b, v1), (-1, 0)), ((a, v1), (b, v1), (0, -1))):
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], sub(place(*way, 0), o), key)
    return out


def margin(place, a, b, v0, v1, w=0.16, h=0.035, key=STONE):
    """Raised stone surround up both jambs and over the head."""
    o, out = place(0, 0, 0), []
    for u0, u1, y0, y1 in ((a - w, a, v0, v1 + w), (b, b + w, v0, v1 + w), (a, b, v1, v1 + w)):
        out += pane(place, u0, u1, y0, y1, h, key)
    for p, q, way in (((a - w, v0), (a - w, v1 + w), (-1, 0)), ((b + w, v0), (b + w, v1 + w), (1, 0)), ((a - w, v1 + w), (b + w, v1 + w), (0, 1))):
        out += panel([place(*p, 0), place(*q, 0), place(*q, h), place(*p, h)], sub(place(*way, 0), o), key)
    return out


def sash(place, u0, u1, v0, v1, h, key, bars=1):
    """Sliding sash: one painted board with its panes standing just clear of it, the upper light in front. bars is panes across the top."""
    m, w = (v0 + v1)/2 + 0.02, (u1 - u0 - 0.09)/bars
    out = pane(place, u0, u1, v0, v1, h, TRIM) + pane(place, u0 + 0.045, u1 - 0.045, v0 + 0.075, m - 0.022, h + 0.016, key)
    for i in range(bars):
        a = u0 + 0.045 + w*i
        out += pane(place, a + (0.012 if i else 0), a + w - (0.012 if i < bars - 1 else 0), m + 0.022, v1 - 0.05, h + 0.028, key)
    return out


def window(place, a, b, v0, v1, lod, key, bars=2, raised=0.035, sill=False):
    """A sash in its stone: raised margins, real reveals, timber set 140 mm back."""
    if lod == 2:
        return pane(place, a, b, v0, v1, 0.04, key)
    if lod == 1:
        return pane(place, a - 0.15, b + 0.15, v0 - 0.04, v1 + 0.15, 0.02, STONE) + pane(place, a, b, v0 + 0.03, v1, 0.04, key)
    out = margin(place, a, b, v0, v1, 0.16, raised) if raised else []
    out += recess(place, a, b, v0, v1, raised, -0.14, STONE) + sash(place, a, b, v0, v1, -0.135, key, bars)
    return out + (run(place, a - 0.20, b + 0.20, ((v0 - 0.14, 0), (v0 - 0.12, 0.075), (v0 - 0.03, 0.075), (v0 + 0.01, -0.14)), STONE) if sill else [])


# ----------------------------------------------------------------------------
# what every building on the street shares
# ----------------------------------------------------------------------------
def gables(lod, flues=(True, True), corner=False):
    """Party walls. Near to, the field sits 80 mm back between the corner stones and the flues. flues are for the +X and -X side,
    corner leaves the +X one open where the pub door is cut across it."""
    out = []
    for place, flue in ((R, flues[0]), (L, flues[1])):
        o, h, cut = place(0, 0, 0), 0.0 if lod == 0 else 0.08, corner and lod < 2 and place is R
        low = 2.62 if cut else BASE
        out += panel([place(-D, low, h), place(D, low, h), place(D, 12.50, h), place(0, RIDGE - 0.06, h), place(-D, 12.50, h)], out_of(place), WALL)
        if cut:
            out += pane(place, -D, CUT, BASE, low, h, WALL)
        if lod:
            continue
        for a, b, foot, top in ((-D, -5.22, BASE, 12.50), (5.22, D, low, 12.50), (-1.70, 1.70, BASE, 15.20))[:3 if flue else 2]:
            out += pane(place, a, b, foot, top, 0.08, WALL)
            for u, s in ((a, -1), (b, 1)):
                if abs(u) < D:
                    out += panel([place(u, foot, 0), place(u, top, 0), place(u, top, 0.08), place(u, foot, 0.08)], sub(place(s, 0, 0), o), WALL)
        for z, y in ((-3.40, 6.35), (3.40, 9.35)):                                            # tie plates
            out += turned(place(z, y, 0), out_of(place), ((0, 0.20), (0.06, 0)), 6, IRON, (False, False))
    if lod == 0:                                                                             # where a lower neighbour once leaned
        for s in (1, -1):
            out += slab([(s*1.72, 8.75), (s*5.20, 6.40), (s*5.20, 6.52), (s*1.72, 8.87)], R, 0, 0.045, SOOT)
    return out


def slope(s):
    """One side of the roof, s 1 to the street and -1 to the court: u along X, v down the slates from the ridge, h off them."""
    k = sqrt(1 + PITCH*PITCH)
    return lambda u, v, h: (u, RIDGE + (h - PITCH*v)/k, s*(v + PITCH*h)/k)


def roof(lod, lights):
    """Slates between raised stone skews. lights are (x, distance down the slope, side)."""
    out, k = [], sqrt(1 + PITCH*PITCH)
    for s, long in ((1, 5.60*k), (-1, 5.82*k)):
        on = slope(s)
        down = sub(on(0, 1, 0), on(0, 0, 0))
        if lod:
            w = 7.52 if lod == 1 else W
            out += pane(on, -w, w, 0, long, 0, SLATE)
        else:
            for i in range(8):
                a, b = long*i/8, long*(i + 1)/8
                out += sheet([[on(u, v, h) for u in (-7.52, 7.52)] for v, h in ((a, 0.002), (b, 0.034), (b, 0.0))], add(out_of(on), down, 0.3), SLATE if i % 3 else SLATE2)
        if lod < 2:
            edge = sheet([[on(7.50, v, h) for v in (0, long)] for h in (-0.05, 0.22)], LEFT, STONE) + pane(on, 7.50, W, 0, long, 0.22, STONE)
            edge += sheet([[on(W, v, h) for v in (0, long)] for h in (0.22, -0.30)], RIGHT, STONE)
            if lod == 0:
                edge += panel([on(u, long, h) for u, h in ((7.50, -0.30), (W, -0.30), (W, 0.22), (7.50, 0.22))], down, STONE)
            out += edge + mirrored(edge)
            for i, (u, v, side) in enumerate(lights):
                if side == s and lod == 0:
                    out += plate(on, u - 0.45, u + 0.45, v, v + 1.15, 0, 0.10, LEAD) + pane(on, u - 0.37, u + 0.37, v + 0.08, v + 1.07, 0.118, glass(i))
                elif side == s:
                    out += pane(on, u - 0.42, u + 0.42, v + 0.04, v + 1.11, 0.05, glass(i))
    if lod < 2:
        rows = ((-0.12, 0.17), (0.055, 0.05), (0.055, -0.05), (-0.12, -0.17)) if lod == 0 else ((-0.12, 0.17), (0.055, 0.0), (-0.12, -0.17))
        out += run(lambda u, v, h: (u, RIDGE + v, h), -7.50, 7.50, rows, LEAD, (0, 0))
    return out


CORNICE = (((12.06, 0.0), (12.14, 0.07), (12.28, 0.09), (12.30, 0.48), (12.46, 0.50), (12.62, 0.63), (12.70, 0.655), (12.72, -0.16), (12.56, -0.16)),
           ((12.06, 0.0), (12.28, 0.09), (12.30, 0.48), (12.62, 0.60), (12.70, 0.655), (12.72, -0.16)), ((12.06, 0.0), (12.30, 0.48), (12.70, 0.655), (12.72, -0.16)))


def cornice(lod, brackets):
    """The deep eaves the whole street has in common. Bays run up under it, brackets carry it between them."""
    out = run(F, -W, W, CORNICE[lod], STONE, (lod < 2, lod < 2))
    for u in brackets if lod == 0 else ():
        p = run(F, u - 0.09, u + 0.09, ((11.88, 0.0), (12.03, 0.29), (12.30, 0.44), (12.30, 0.0)), STONE)
        out += p[:2] + p[3:]                                                                 # its top is against the soffit
    return out


def stack(x0, x1, z0, z1, top, pots, lod, foot=14.90):
    """Chimney of ashlar with a moulded neck, a cope and a row of cans along Z."""
    m = (x0 + x1)/2
    if lod == 2:
        out = block(x0, x1, foot, top + 0.16, z0, z1, WALL, 'd')
        for x, way in ((x0 + 0.08, LEFT), (x1 - 0.08, RIGHT)):
            out += sheet([[(x, top + 0.16, z) for z in (z0 + 0.15, z1 - 0.15)], [(m, top + 0.90, z) for z in (z0 + 0.30, z1 - 0.30)]], way, CLAY)
        return out
    out = block(x0, x1, foot, top, z0, z1, WALL, 'du') + block(x0 - 0.08, x1 + 0.08, top, top + 0.16, z0 - 0.08, z1 + 0.08, STONE, 'd' if lod else '')
    if lod == 0:
        out += block(x0 - 0.05, x1 + 0.05, top - 0.62, top - 0.48, z0 - 0.05, z1 + 0.05, STONE)
    n = min(pots, 4) if lod else pots
    for i in range(n):
        p = (m, top + 0.16, z0 + (z1 - z0)*(i + 0.5)/n)
        if lod:
            out += turned(p, UP, ((0, 0.17), (0.74, 0.13)), 4, CLAY, (False, False))
        else:
            tall = (0.70, 0.86, 0.62, 0.78)[(3*i + pots) % 4]
            out += turned(p, UP, ((0, 0.17), (tall, 0.125)), 5, (CLAY, BUFF, CLAY2)[(2*i + pots) % 3], (False, False)) + panel(ring(add(p, UP, tall - 0.01), UP, 0.120, 5), UP, DARK)
    return out


def plinth(lod, gaps, vents=()):
    """Sooty base course either side of the doorways, with iron cellar vents."""
    us, out = [-W, *(u for g in gaps for u in g), W], []
    for a, b in zip(us[::2], us[1::2]):
        if b - a < 0.01:
            continue
        if lod:
            out += pane(F, a, b, BASE, 0.62, 0.05, SOOT)
            continue
        out += sheet([[F(u, v, h) for u in (a, b)] for v, h in ((BASE, 0.05), (0.58, 0.05), (0.70, 0.0))], (0, 0.3, 1), SOOT)
        for u, way in ((a, LEFT), (b, RIGHT)):
            out += panel([F(u, BASE, 0), F(u, BASE, 0.05), F(u, 0.58, 0.05), F(u, 0.70, 0)], way, SOOT)
    for x in vents if lod == 0 else ():
        out += pane(F, x - 0.34, x + 0.34, 0.14, 0.42, 0.062, DARK)
        for i in range(4):
            out += pane(F, x - 0.27 + 0.16*i, x - 0.21 + 0.16*i, 0.12, 0.44, 0.076, IRON)
    return out


def rainpipe(x, lod):
    """Cast pipe. It has to lie in close below 2.6 m and step out over the string courses above."""
    if lod:
        return rod(F(x, 0.66, 0.030), F(x, 12.10, 0.030), 0.045, 3, IRON)
    out, pts = [], [F(x, 0.66, 0.036), F(x, 2.64, 0.036), F(x, 2.98, 0.160), F(x, 11.76, 0.160)]
    for p, q in zip(pts, pts[1:]):
        out += rod(p, q, 0.042, 5, IRON)
    return out + block(x - 0.14, x + 0.14, 11.74, 12.02, D, D + 0.31, IRON, 'b') + turned(F(x, 7.60, 0.160), UP, ((0, 0.042), (0.03, 0.062), (0.09, 0.042)), 5, IRON, (False, False))


# ----------------------------------------------------------------------------
# canted bays
# ----------------------------------------------------------------------------
def plan(cx, y, wa, wb, d, g=0.0):
    """Corners of a bay at height y: half width at the wall and at the front, how far out, and all of it swollen by g."""
    k = sqrt((wa - wb)**2 + d*d)
    a, b = wa + g*k/d, wb + g*(k - wa + wb)/d
    return [F(cx - a, y, 0), F(cx - b, y, d + g), F(cx + b, y, d + g), F(cx + a, y, 0)]


def facets(pts):
    """The sides of a bay as drawing boards, each with its width."""
    out = []
    for p, q in zip(pts, pts[1:]):
        d = unit(sub(q, p))
        o = unit(cross(d, UP))
        out.append((lambda u, v, h, p=p, d=d, o=o: add(add(add(p, d, u), UP, v), o, h), sqrt(dot(sub(q, p), sub(q, p)))))
    return out


CANTED = (((0.12, 0.62),), ((0.14, 0.95), (1.15, 1.96)), ((0.12, 0.62),))                     # lights along the three sides


def bay(cx, lod, seed=0, shape=(1.60, 1.05, 0.50), cuts=CANTED, corbel=((2.66, 0.50, 0.02), (2.82, 0.36, 0.18), (3.04, 0.12, 0.39)), belt=True):
    """Three storeys of canted bay on a moulded corbel, a sash in every light. corbel rows are (y, how much narrower, how far out).
    With belt the first floor string course goes round it, without it stands on a shop cornice."""
    at = lambda y, g=0.0: plan(cx, y, *shape, g)
    low, sides, n = [plan(cx, y, shape[0] - t, shape[1] - t/2, d) for y, t, d in corbel], facets(plan(cx, 0, *shape)), seed
    spring = 3.22 if belt else 3.80
    if lod == 2:
        out = sheet([at(spring - 0.12), at(12.30)], FRONT, WALL) + (panel(at(spring - 0.12), DOWN, STONE) if belt else [])
        for i, (s, h) in enumerate(zip(SILLS, HEADS)):
            out += pane(sides[1][0], cuts[1][0][0], cuts[1][-1][1], s, h, 0.03, glass(seed + i))
        return out
    if lod == 1:
        out = sheet([low[0], at(spring)], (0, -1, 0.5), STONE) + sheet([at(spring), at(12.30)], FRONT, WALL)
    else:
        out, rows = [], [(p, STONE) for p in low]
        rows += [(at(3.22), STONE), (at(3.27, 0.07), STONE), (at(3.36, 0.07), STONE), (at(3.42), WALL)] if belt else [(at(spring), WALL)]
        for s, h in zip(SILLS, HEADS):
            rows += [(at(s - 0.17), STONE), (at(s - 0.13, 0.08), STONE), (at(s - 0.03, 0.08), STONE), (at(s + 0.01, -0.13), None), (at(h, -0.13), STONE), (at(h), WALL)]
        rows.append((at(12.30), None))
        for (p, key), (q, _) in zip(rows, rows[1:]):
            grow = q[1][2] - p[1][2]
            out += sheet([p, q], (0, -1, 0.5) if grow > 0.005 else (0, 1, 0.5) if grow < -0.005 else FRONT, key)
    for s, h in zip(SILLS, HEADS):
        if lod == 1:
            out += sheet([at(s - 0.17, 0.06), at(s, 0.06)], FRONT, STONE) + sheet([at(s, 0.02), at(h, 0.02)], FRONT, TRIM)
        for (face, long), holes in zip(sides, cuts):
            edge = [0.0, *(c for hole in holes for c in hole), long]
            for a, b in zip(edge[::2], edge[1::2]) if lod == 0 else ():
                out += pane(face, a, b, s, h, 0, STONE)
            for a, b in holes:
                n += 1
                if lod:
                    out += pane(face, a, b, s + 0.06, h - 0.04, 0.04, glass(n))
                else:
                    out += recess(face, a, b, s, h, 0, -0.13, STONE)[:2] + sash(face, a, b, s, h, -0.125, glass(n), len(holes))
    return out


# ----------------------------------------------------------------------------
# the back court
# ----------------------------------------------------------------------------
def washing(x0, x1, y, seed, lod):
    """A line between two iron arms with the week pegged out on it."""
    out, u = [], x0 + 0.16
    if lod == 0:
        for x in (x0, x1):
            out += block(x - 0.018, x + 0.018, y - 0.14, y + 0.02, -D - 0.15, -D, IRON, 'f')
        out += rod(B(x0, y, 0.120), B(x1, y, 0.120), 0.010, 3, CARD)
    for i in range(5):
        w, drop, key = WASH[(seed + i) % 7]
        if lod:
            out += pane(B, u, u + w, y - drop, y, 0.12, key)
        else:
            out += sheet([[B(u, y, 0.132), B(u + w/2, y, 0.132), B(u + w, y, 0.132)], [B(u + 0.02, y - drop, 0.155), B(u + w/2, y - drop - 0.02, 0.112), B(u + w - 0.03, y - drop, 0.160)]], REAR, key)
        u += w + 0.11
    return out


def rear(lod, cols, sx, ground, lines, drains, seed=0):
    """Back court side: kitchen sashes, stair lights half a floor out of step with them, drains, and the washing. sx is the stair
    and its door, drains are (x, how far off the kitchen that empties into it)."""
    kitchens, stairs = [(x, f + 0.80, f + 2.45) for x in cols for f in FLOORS[1:]], [(f - 0.47, f + 1.08) for f in FLOORS[1:]]
    if lod == 2:
        out = pane(B, -W, W, BASE, 12.50, 0, WALL)
        for i, (x, v0, v1) in enumerate(kitchens + [(sx, *s) for s in stairs]):
            out += pane(B, x - 0.52, x + 0.52, v0, v1, 0.04, glass(i + seed))
        return out
    kitchens += [(x, 1.20, 2.62) for x in ground]
    gutter = ((12.42, 0.08), (12.34, 0.12), (12.32, 0.19), (12.40, 0.25), (12.50, 0.25)) if lod == 0 else ((12.42, 0.08), (12.32, 0.16), (12.50, 0.25))
    out = [piece for p, q in zip(gutter, gutter[1:]) for piece in panel([B(-W, *p), B(W, *p), B(W, *q), B(-W, *q)], (0, -1, -0.6), IRON)]
    if lod == 1:
        out += pane(B, -W, W, BASE, 12.50, 0, WALL)
        for i, (x, v0, v1) in enumerate(kitchens + [(sx, *s) for s in stairs]):
            out += pane(B, x - 0.57, x + 0.57, v0 - 0.10, v1 + 0.05, 0.02, TRIM) + pane(B, x - 0.47, x + 0.47, v0 + 0.02, v1 - 0.04, 0.04, glass(i + seed))
        out += pane(B, sx - 0.60, sx + 0.60, 0, 2.15, 0.02, DOOR) + pane(B, sx - 0.45, sx + 0.45, 1.76, 2.06, 0.04, glass(2))
        for x, _ in drains:
            out += rod(B(x, 0.20, 0.032), B(x, 12.40, 0.032), 0.045, 3, IRON)
        return out + [piece for i, line in enumerate(lines) for piece in washing(*line, seed + 3*i, lod)]
    a, b = sx - 0.60, sx + 0.60
    out += wall(B, -W, W, BASE, 12.50, [(x - 0.50, x + 0.50, v0, v1) for x, v0, v1 in kitchens] + [(a, b, v0, v1) for v0, v1 in stairs + [(0.0, 2.15)]], WALL)
    for i, (x, v0, v1) in enumerate(kitchens):
        out += recess(B, x - 0.50, x + 0.50, v0, v1, 0, -0.14, STONE) + sash(B, x - 0.50, x + 0.50, v0, v1, -0.135, glass(i + seed))
        out += run(B, x - 0.60, x + 0.60, ((v0 - 0.13, 0), (v0 - 0.12, 0.08), (v0 - 0.02, 0.08), (v0 + 0.01, -0.14)), STONE, (0, 0))
    for i, (v0, v1) in enumerate(stairs):                                                    # leaded, with colour in the top row
        out += recess(B, a, b, v0, v1, 0, -0.16, STONE) + pane(B, a, b, v0, v1, -0.150, TRIM)
        out += run(B, a - 0.12, b + 0.12, ((v0 - 0.15, 0), (v0 - 0.13, 0.09), (v0 - 0.02, 0.09), (v0 + 0.01, -0.16)), STONE, (0, 0))
        for j, (y0, y1) in enumerate(((0.06, 0.55), (0.60, 1.09), (1.14, 1.49))):
            for k, u in enumerate((a + 0.05, sx + 0.025)):
                out += pane(B, u, u + 0.525, v0 + y0, v0 + y1, -0.132, ((AMBER, GREEN)[(i + k) % 2]) if j == 2 else glass(i + seed))
    out += recess(B, a, b, 0.0, 2.15, 0, -0.35, STONE) + pane(B, a, b, 0.0, 2.15, -0.34, DOOR) + pane(B, a + 0.10, b - 0.10, 1.80, 2.08, -0.320, glass(2))
    for i in range(3):
        out += pane(B, a + 0.10 + 0.345*i, a + 0.41 + 0.345*i, 0.16, 1.70, -0.318, DOOR)
    out += turned(B(sx + 0.42, 1.05, -0.318), REAR, ((0, 0.030), (0.045, 0)), 5, BRASS, (False, False))
    out += panel([B(a, 0.02, 0), B(b, 0.02, 0), B(b, 0.02, -0.35), B(a, 0.02, -0.35)], UP, FLAG)
    for x, off in drains:
        out += rod(B(x, 0.20, 0.036), B(x, 12.40, 0.036), 0.042, 5, IRON)
        for y in (4.90, 9.10):
            out += turned(B(x, y, 0.036), UP, ((0, 0.042), (0.05, 0.043)), 5, LEAD, (False, False))
        for f in FLOORS[1:]:                                                                  # sink wastes
            out += rod(B(x + off, f + 0.50, 0.030), B(x, f + 0.28, 0.034), 0.028, 3, IRON)
    return out + [piece for i, line in enumerate(lines) for piece in washing(*line, seed + 3*i, lod)]


# ----------------------------------------------------------------------------
# closehouse. Red sandstone, two full height bays and an arch between them
# ----------------------------------------------------------------------------
def bells(u, v, count=8, tubes=(-0.06, 0.06)):
    """Brass board by the close: a pull and a card for each flat, and the two speaking tubes that still work."""
    out = plate(F, u - 0.14, u + 0.14, v, v + (0.58 if tubes else 0.045 + 0.0525*count), 0, 0.022, BRASS)
    for i in range(count):
        x, y = u + (0.085 if i % 2 else -0.035), v + 0.075 + 0.105*(i//2)
        out += turned(F(x, y, 0.022), FRONT, ((0, 0.019), (0.020, 0)), 5, BRASS2, (False, False)) + pane(F, x - 0.075, x - 0.028, y - 0.016, y + 0.016, 0.030, CARD)
    for s in tubes:
        out += turned(F(u + s, v + 0.515, 0.022), FRONT, ((0, 0.014), (0.046, 0.034), (0.020, 0.012)), 6, BRASS2, (False, False))
        out += rod(F(u + s, v + 0.58, 0.026), F(u + s, 2.66, 0.026), 0.012, 4, BRASS2)
    return out


def closemouth(lod):
    """Arch, steps, tiled passage and the storm door a stride and a half inside it."""
    n = (8, 4, 2)[lod]
    a = [(0.95*cos(pi*i/n), 1.95 + 0.95*sin(pi*i/n)) for i in range(n + 1)]
    if lod == 2:
        return panel([F(u, v, 0.07) for u, v in [(0.95, 0.15)] + a + [(-0.95, 0.15)]], FRONT, DARK)
    out = panel([F(0.95, 3.22, 0), F(-0.95, 3.22, 0)] + [F(u, v, 0) for u, v in a[::-1]], FRONT, WALL)
    for i in range(n):
        p, q = a[i], a[i + 1]
        r, s = ((u*1.2316, 1.95 + (v - 1.95)*1.2316) for u, v in (p, q))
        key = WALL if i % 2 else STONE                                                       # voussoirs, turn about
        out += panel([F(*p, 0.06), F(*q, 0.06), F(*s, 0.06), F(*r, 0.06)], FRONT, key)
        out += panel([F(*p, 0.06), F(*q, 0.06), F(*q, -1.42), F(*p, -1.42)], (-p[0] - q[0], 3.90 - p[1] - q[1], 0), PLASTER)
        if lod == 0:
            out += panel([F(*r, 0), F(*s, 0), F(*s, 0.06), F(*r, 0.06)], (p[0] + q[0], p[1] + q[1] - 3.90, 0), key)
    for s in (1, -1):
        side = lambda u, v, h: (s*(0.95 - h), v, D + u)                                       # u into the street, h towards the middle of the close
        for v0, v1, key in ((0.15, 1.30, ACCENT), (1.30, 1.42, OCHRE), (1.42, 1.95, TILE)) if lod == 0 else ((0.15, 1.36, ACCENT), (1.36, 1.95, TILE)):
            out += pane(side, -1.42, 0.06, v0, v1, 0, key)
        out += pane(F, *sorted((s*0.95, s*1.17)), -0.30, 1.95, 0.06, STONE)
        if lod == 0:
            out += panel([F(s*1.17, -0.30, 0), F(s*1.17, 1.95, 0), F(s*1.17, 1.95, 0.06), F(s*1.17, -0.30, 0.06)], (s, 0, 0), STONE)
            out += plate(F, *sorted((s*0.93, s*1.21)), 1.89, 2.01, 0, 0.078, STONE)
            for i in range(6):                                                               # border tiles
                out += pane(side, -1.33 + 0.24*i, -1.245 + 0.24*i, 1.318, 1.402, 0.008, ACCENT)
    out += panel([(-0.95, 0.30, D - 0.10), (0.95, 0.30, D - 0.10), (0.95, 0.30, D - 1.42), (-0.95, 0.30, D - 1.42)], UP, FLAG)
    out += pane(F, -0.95, 0.95, 0.15, 0.30, -0.10, STONE) + block(-1.30, 1.30, BASE, 0.15, D - 0.10, 5.94, STONE, 'dblr' if lod else 'db')
    back = lambda u, v, h: F(u, v, h - 1.42)
    out += panel([back(u, v, 0) for u, v in [(0.95, 0.30)] + a + [(-0.95, 0.30)]], FRONT, TRIM)
    if lod:
        out += pane(back, -0.47, 0.47, 0.30, 2.18, 0.03, DOOR) + pane(back, -0.36, 0.36, 1.32, 2.04, 0.05, glass(1)) + pane(back, -0.52, 0.52, 2.26, 2.62, 0.03, AMBER)
        out += pane(F, -0.28, 0.28, 2.78, 3.16, 0.12, STONE) + pane(F, -1.42, 1.42, 3.50, 3.90, 0.05, STONE) + pane(F, -1.69, -1.41, 1.20, 1.78, 0.04, BRASS)
        return out + pane(back, -0.10, 0.10, 2.64, 2.80, 0.67, LAMP)
    out += plate(back, -0.47, 0.47, 0.30, 2.18, 0, 0.045, DOOR)
    for s in (1, -1):
        u0, u1 = sorted((s*0.06, s*0.38))
        out += pane(back, u0, u1, 1.34, 2.06, 0.060, glass(s + 1)) + plate(back, u0, u1, 0.50, 1.14, 0.045, 0.064, DOOR) + pane(back, *sorted((s*0.56, s*0.86)), 1.02, 1.92, 0.018, GREEN)
    for i in range(5):                                                                       # fanlight
        t = [pi*(22 + 27.6*i + j)/180 for j in (0, 24.5)]
        out += panel([back(0, 2.23, 0.018)] + [back(0.84*cos(k), 1.95 + 0.84*sin(k), 0.018) for k in t], FRONT, (AMBER, GREEN, glass(0))[i % 3])
    out += rod(back(0.42, 0.95, 0.082), back(0.42, 1.25, 0.082), 0.013, 5, BRASS, (True, True)) + pane(back, -0.43, 0.43, 0.33, 0.44, 0.060, BRASS)
    out += turned(back(0.0, 1.22, 0.045), FRONT, ((0, 0.016), (0.035, 0.034), (0.060, 0)), 6, BRASS, (False, False))
    out += turned((0, 2.89, 4.97), DOWN, ((0, 0.018), (0.16, 0.018)), 4, IRON, (False, False)) + turned((0, 2.73, 4.97), DOWN, ((0, 0.050), (0.05, 0.105), (0.17, 0.085), (0.20, 0)), 6, LAMP, (False, False))
    out += slab([(-0.27, 2.78), (0.27, 2.78), (0.32, 3.16), (-0.32, 3.16)], F, 0, 0.125, STONE) + plate(F, -1.42, 1.42, 3.50, 3.90, 0, 0.050, STONE)
    return out + bells(-1.55, 1.20)


def wallhead(lod):
    """Shaped gable over the middle of the front, with an attic light in it and its own bit of roof behind."""
    out = []
    for s in (1, -1):
        out += panel([(0, 14.30, 5.42), (0, 14.30, 3.15), (s*1.25, 12.95, 5.08), (s*1.25, 12.95, 5.42)], (s, 1, 0), SLATE)
    if lod == 2:
        return out + panel([F(u, v, 0) for u, v in ((-1.50, 12.66), (1.50, 12.66), (1.10, 13.90), (0, 14.96), (-1.10, 13.90))], FRONT, STONE)
    if lod == 1:
        shape = ((-1.55, 12.66), (1.55, 12.66), (1.45, 13.18), (1.02, 14.00), (0, 14.96), (-1.02, 14.00), (-1.45, 13.18))
        return out + slab(shape, F, -0.30, 0, WALL, STONE) + pane(F, -0.30, 0.30, 13.32, 13.92, 0.03, glass(3))
    half = ((1.55, 12.66), (1.55, 13.12), (1.16, 13.24), (1.00, 14.00), (0.42, 14.36))
    out += slab([*half, (0, 14.96), *((-u, v) for u, v in half[::-1])], F, -0.30, 0, WALL, STONE, True)
    return out + turned(F(0, 13.62, 0), FRONT, ((0, 0.42), (0.07, 0.31)), 8, STONE, (False, False)) + panel(ring(F(0, 13.62, 0.062), FRONT, 0.31, 8), FRONT, glass(3))


def closehouse(lod):
    out = gables(lod) + roof(lod, ((-3.40, 2.90, 1), (3.40, 2.90, 1), (0.30, 3.30, -1))) + cornice(lod, [s*u for u in (0.92, 1.43, 3.30, 7.05) for s in (1, -1)])
    out += stack(6.90, 7.72, -1.60, 1.60, 18.30, 5, lod) + stack(-7.72, -6.90, -1.60, 1.60, 18.05, 5, lod)
    out += wallhead(lod) + closemouth(lod) + bay(5.20, lod, 0) + bay(-5.20, lod, 2)
    out += plinth(lod, ((-1.17, 1.17),) if lod < 2 else (), (-5.20, -2.60, 2.60, 5.20))
    out += rear(lod, (-5.75, -3.05, 3.05, 5.75), 0.0, (-5.75, 5.75), ((2.35, 6.45, 3.66), (-6.45, -2.35, 6.68)), ((-1.55, -0.95), (1.55, 0.95)))
    flat = [(x - 0.51, x + 0.51, s, h) for x in (-2.35, 0.0, 2.35) for s, h in zip(SILLS, HEADS)]
    ones = [(s*2.60 - 0.52, s*2.60 + 0.52, 1.16, 2.78) for s in (1, -1)]
    twos = [(s*c - 0.49, s*c + 0.49, 1.16, 2.78) for s in (1, -1) for c in (4.59, 5.81)]
    if lod:
        out += wall(F, -W, W, 0.62, 12.30, [(-0.95, 0.95, 0.62, 3.22)] if lod == 1 else [], WALL)
    else:
        out += wall(F, -W, W, 0.70, 3.22, ones + twos + [(-0.95, 0.95, 0.70, 3.22)], WALL) + wall(F, -W, W, 3.22, 12.30, flat + [(s*5.20 - 1.60, s*5.20 + 1.60, 3.22, 12.30) for s in (1, -1)], WALL)
    for i, hole in enumerate(flat):
        out += window(F, *hole, lod, glass(2*i + 1))
    for i, hole in enumerate(ones):
        out += window(F, *hole, lod, glass(i + 3), sill=True)
    for i, s in enumerate((1, -1)):                                                          # pairs under the bays
        a, b = s*5.20 - 1.10, s*5.20 + 1.10
        if lod == 2:
            out += pane(F, a, b, 1.16, 2.78, 0.04, glass(i))
            continue
        if lod == 1:
            out += pane(F, a - 0.15, b + 0.15, 1.04, 2.93, 0.02, STONE)
        else:
            out += margin(F, a, b, 1.16, 2.78) + pane(F, s*5.20 - 0.12, s*5.20 + 0.12, 1.16, 2.78, 0.035, STONE)
            out += run(F, a - 0.20, b + 0.20, ((1.02, 0), (1.04, 0.075), (1.13, 0.075), (1.17, -0.14)), STONE)
        for j, (u0, u1, v0, v1) in enumerate(twos[2*i:2*i + 2]):
            out += pane(F, u0, u1, 1.19, 2.76, 0.04, glass(i + 2*j)) if lod else recess(F, u0, u1, v0, v1, 0.035, -0.14, STONE) + sash(F, u0, u1, v0, v1, -0.135, glass(i + 2*j), 2)
    for a, b in ((-W, -6.80), (-3.60, 3.60), (6.80, W)) if lod < 2 else ():                   # string course and the sill bands
        if lod:
            for v0, v1 in ((3.25, 3.42), *((s - 0.17, s) for s in SILLS)):
                out += pane(F, a, b, v0, v1, 0.06, STONE)
            continue
        out += run(F, a, b, ((3.22, 0), (3.27, 0.08), (3.36, 0.10), (3.42, 0)), STONE, (0, 0))
        for s in SILLS:
            out += run(F, a, b, ((s - 0.17, 0), (s - 0.13, 0.09), (s - 0.03, 0.09), (s + 0.01, -0.14)), STONE, (0, 0))
    if lod < 2:
        out += rainpipe(7.50, lod) + rainpipe(-7.50, lod)
    for s in (1, -1) if lod == 0 else ():                                                    # a century of wet behind each pipe, green at the foot
        out += pane(F, *sorted((s*7.40, s*7.62)), 0.72, 3.20, 0.015, SOOT)
        out += panel([F(s*u, v, 0.066) for u, v in ((7.30, 0.36), (7.72, 0.34), (7.66, 0.57), (7.42, 0.52))], FRONT, MOSS)
    return out


# ----------------------------------------------------------------------------
# plain close and shop joinery, used by the other two
# ----------------------------------------------------------------------------
def stairdoor(cx, lod, tiles, seed=0, half=0.62, top=2.46, deep=1.15, leaf=DOOR, board=0.93):
    """A plain square-headed close: one step, tiled to the ceiling, a painted door, a bell board beside it."""
    a, b = cx - half, cx + half
    if lod == 2:
        return pane(F, a, b, 0.15, top, 0.07, DARK)
    back, out = (lambda u, v, h: F(cx + u, v, h - deep)), []
    for s in (1, -1):
        side = lambda u, v, h: (cx + s*(half - h), v, D + u)
        for v0, v1, key in ((0.15, 1.16, tiles[0]), (1.16, top, tiles[2])) if lod else ((0.15, 1.10, tiles[0]), (1.10, 1.20, tiles[1]), (1.20, top, tiles[2])):
            out += pane(side, -deep, 0.035, v0, v1, 0, key)
        for i in range(4) if lod == 0 else ():
            out += pane(side, -1.02 + 0.26*i, -0.94 + 0.26*i, 1.112, 1.188, 0.008, tiles[0])
    for y, z, way, key in ((top, D + 0.035, DOWN, PLASTER), (0.15, D, UP, FLAG)):
        out += panel([(a, y, z), (b, y, z), (b, y, D - deep), (a, y, D - deep)], way, key)
    out += block(a - 0.16, b + 0.16, BASE, 0.15, D, 5.90, STONE, 'dblr' if lod else 'db') + pane(back, -half, half, 0.15, top, 0, TRIM)
    if lod:
        out += pane(back, -0.45, 0.45, 0.15, 2.02, 0.03, leaf) + pane(back, -0.50, 0.50, 2.10, 2.38, 0.03, glass(seed)) + pane(F, cx - 0.26, cx + 0.26, 2.68, 2.98, 0.05, STONE)
        return out + pane(F, cx + board - 0.14, cx + board + 0.14, 1.25, 1.61, 0.04, BRASS) + pane(back, -0.12, 0.12, 2.28, 2.40, 0.55, LAMP)
    out += margin(F, a, b, 0.15, top) + plate(back, -0.45, 0.45, 0.15, 2.02, 0, 0.040, leaf) + plate(back, -0.34, 0.34, 0.34, 1.08, 0.040, 0.056, leaf)
    out += pane(back, -0.34, 0.34, 1.26, 1.90, 0.054, glass(seed)) + pane(back, -0.50, -0.02, 2.10, 2.38, 0.016, glass(seed + 1)) + pane(back, 0.02, 0.50, 2.10, 2.38, 0.016, glass(seed + 1))
    out += pane(back, -0.13, 0.13, 1.14, 1.19, 0.054, BRASS) + turned(back(0.39, 1.12, 0.040), FRONT, ((0, 0.028), (0.045, 0)), 5, BRASS, (False, False))
    out += block(cx - 0.13, cx + 0.13, top - 0.10, top, D - 0.66, D - 0.54, LAMP, 'u') + plate(F, cx - 0.26, cx + 0.26, 2.68, 2.98, 0, 0.060, STONE)
    return out + bells(cx + board, 1.25, 6, ())


def fascia(a, b, v0, v1, h, key, trim, lod):
    """Shop fascia: one flat unbroken board between a bead and a small cornice, closed at both ends."""
    out = pane(F, a, b, v0, v1, h, key)
    if lod == 2:
        return out + run(F, a, b, ((v1, h), (v1 + 0.28, 0)), trim, (0, 0))
    under = ((v0 - 0.08, 0.0), (v0 - 0.08, h - 0.06), (v0 - 0.02, h - 0.03), (v0, h))
    over = ((v1, h), (v1 + 0.03, h + 0.12), (v1 + 0.11, h + 0.18), (v1 + 0.20, h + 0.24), (v1 + 0.28, 0.0))
    if lod:
        under, over = (under[0], under[1], under[3]), (over[0], over[2], over[3], over[4])
    out += run(F, a, b, under, trim, (0, 0)) + run(F, a, b, over, trim, (0, 0))
    for u, way in ((a, LEFT), (b, RIGHT)):
        out += panel([F(u, v, j) for v, j in under + over], way, trim)
    if lod == 0:
        for v in (v0 + 0.018, v1 - 0.032):
            out += pane(F, a, b, v, v + 0.014, h + 0.012, BRASS)
    return out


def swan(x, y, lod):
    """Lamp on a swan neck, thrown back at the fascia under it."""
    way, top = unit((0, -0.92, -0.40)), F(x, y + 0.04, 0.53)
    if lod:
        return panel(ring(top, way, 0.12, 4), way, LAMP)
    out = rod(F(x, y, 0.0), F(x, y + 0.16, 0.32), 0.018, 4, IRON) + rod(F(x, y + 0.16, 0.32), F(x, y + 0.03, 0.525), 0.018, 4, IRON)
    return out + turned(top, way, ((0, 0.035), (0.11, 0.105)), 6, IRON, (False, False)) + panel(ring(add(top, way, 0.095), way, 0.092, 6), way, LAMP)


# ----------------------------------------------------------------------------
# closebar. Blonde, with a pub along the bottom and a turret on the corner
# ----------------------------------------------------------------------------
PUB, GRANITE, FROST, ETCH = (0x1D2826, 'paint'), (0x59524F, 'stone'), (0x8FA8A0, 'window'), (0xCBD6C8, 'window')
CORNER, DIAG, OUTWARD = (5.46, 0, D), (0.7071, 0, -0.7071), (0.7071, 0, 0.7071)
ONSHOP = ((3.46, 0.34, 0.22), (3.62, 0.16, 0.38))                                             # bays standing on the pub cornice


def etched(place, u0, u1, v0, v1, h, lod):
    """Frosted light with a cut border and a made-up coat of arms. Nobody sees in, everybody sees there is somebody in."""
    out = pane(place, u0, u1, v0, v1, h, FROST)
    if lod:
        return out
    a, b, c, d, k = u0 + 0.05, u1 - 0.05, v0 + 0.05, v1 - 0.05, min(1.0, (u1 - u0)/0.90)
    for p in ((a, b, c, c + 0.018), (a, b, d - 0.018, d), (a, a + 0.018, c + 0.018, d - 0.018), (b - 0.018, b, c + 0.018, d - 0.018)):
        out += pane(place, *p, h + 0.008, ETCH)
    at = lambda x, y, j=0.008: place((u0 + u1)/2 + k*x, v0 + 0.54*(v1 - v0) + k*y, h + j)
    out += panel([at(x, y) for x, y in ((-0.17, 0.19), (0.17, 0.19), (0.17, -0.02), (0, -0.24), (-0.17, -0.02))], out_of(place), ETCH)
    for s in (1, -1):
        out += panel([at(s*x, y, 0.014) for x, y in ((0.0, 0.10), (0.14, -0.01), (0.14, -0.07), (0.0, 0.04))], out_of(place), FROST)
        out += panel([at(s*x, y) for x, y in ((0.20, 0.16), (0.31, -0.02), (0.19, -0.16))], out_of(place), ETCH)
    return out


def pubwindow(a, b, lod, seed):
    """One length of the bar front: panelled below, etched to above eye height, bottle glass over that, a brass rail to lean on."""
    y0, y1, w = 0.84, 2.62, (b - a)/3
    if lod == 2:
        return pane(F, a, b, 0.90, 2.50, 0.05, FROST)
    if lod == 1:
        out = pane(F, a, b, 0.24, 0.76, 0.02, ACCENT)
    else:
        out = pane(F, a, b, y0, y1, -0.13, PUB) + recess(F, a, b, y0, y1, 0, -0.13, PUB) + pane(F, a, b, 0.20, y0, 0, PUB)
        out += sheet([[F(u, v, h) for u in (a, b)] for v, h in ((BASE, 0.05), (0.18, 0.05), (0.20, 0))], (0, 0.3, 1), GRANITE) + plate(F, a + 0.10, b - 0.10, 0.29, 0.70, 0, 0.030, ACCENT)
        out += run(F, a, b, ((0.79, 0), (0.80, 0.055), (0.835, 0.060), (0.855, -0.13)), ACCENT, (0, 0)) + rod(F(a, 0.965, 0.045), F(b, 0.965, 0.045), 0.016, 4, BRASS)
        out += plate(F, a, b, 1.82, 1.90, -0.13, -0.050, ACCENT)
    for i in range(3):
        u0, u1, h = a + w*i + 0.045, a + w*(i + 1) - 0.045, 0.02 if lod else -0.115
        out += etched(F, u0, u1, 0.92, 1.80, h, lod)
        if lod:
            out += pane(F, u0, u1, 1.92, 2.48, h, (GREEN, AMBER, glass(seed))[(i + seed) % 3])
            continue
        k = (u1 - u0 + 0.03)/3
        for j in range(3):
            out += pane(F, u0 + k*j, u0 + k*j + k - 0.03, 1.92, 2.48, h, (GREEN, glass(seed + j), AMBER)[(i + 2*j + seed) % 3])
        if i:                                                                                # posts of the partitions inside
            out += plate(F, u0 - 0.075, u0 - 0.015, y0, y1, -0.13, -0.040, ACCENT)
    return out


def pilaster(u, lod):
    if lod:
        return pane(F, u - 0.14, u + 0.14, BASE, 2.62, 0.06, ACCENT)
    out = plate(F, u - 0.15, u + 0.15, 0.34, 2.28, 0, 0.050, ACCENT) + plate(F, u - 0.165, u + 0.165, BASE, 0.34, 0, 0.078, GRANITE) + plate(F, u - 0.165, u + 0.165, 2.28, 2.62, 0, 0.078, DOOR)
    return out + pane(F, u - 0.095, u + 0.095, 0.52, 2.10, 0.066, PUB) + pane(F, u - 0.15, u + 0.15, 2.215, 2.250, 0.066, BRASS)


def corner(lod):
    """The way in, cut across the corner under the turret, with one iron column doing the work."""
    if lod == 2:
        return pane(F, 5.60, 7.66, 0.12, 2.50, 0.05, DARK)
    on, long = (lambda u, v, h: add(add((CORNER[0], v, CORNER[2]), DIAG, u), OUTWARD, h)), (D - CUT)*1.41421
    m, a, b, c = long/2, (CORNER[0], D), (S, D), (S, CUT)
    out = pane(on, 0, long + (0.12 if lod else 0), 0.12, 2.62, 0, PUB) + pane(F, CORNER[0], S, BASE, 0.12, 0, GRANITE)
    for y, way, key in ((0.12, UP, FLAG), (2.62, DOWN, PLASTER)):
        out += panel([(x, y, z) for x, z in (a, b, c)], way, key)
    if lod:
        for s in (1, -1):
            u0, u1 = sorted((m + s*0.013, m + s*0.865))
            out += pane(on, u0, u1, 0.12, 2.16, 0.03, DOOR) + pane(on, u0 + 0.11, u1 - 0.11, 1.02, 2.02, 0.05, FROST)
        out += pane(on, 0.30, long - 0.30, 2.24, 2.54, 0.02, AMBER) + rod((7.40, 0.12, 5.40), (7.40, 2.62, 5.40), 0.13, 3, IRON)
        return out + panel(ring((6.95, 2.40, 4.95), DOWN, 0.12, 4), DOWN, LAMP)
    out += pane(R, CUT, D, BASE, 0.12, 0, GRANITE) + panel([(x, 0.128, z) for x, z in ((6.45, 5.45), (7.05, 5.45), (7.45, 4.75), (7.45, 4.15))], UP, OCHRE)
    for s in (1, -1):
        u0, u1 = sorted((m + s*0.013, m + s*0.865))
        out += plate(on, u0, u1, 0.12, 2.16, 0, 0.045, DOOR) + etched(on, u0 + 0.11, u1 - 0.11, 1.02, 2.02, 0.052, 0) + pane(on, u0 + 0.06, u1 - 0.06, 0.18, 0.40, 0.054, BRASS)
        out += plate(on, u0 + 0.11, u1 - 0.11, 0.50, 0.90, 0.045, 0.060, DOOR) + rod(on(m + s*0.09, 1.00, 0.105), on(m + s*0.09, 1.42, 0.105), 0.014, 5, BRASS, (True, True))
        u0, u1 = sorted((m + s*0.93, m + s*1.30))
        out += pane(on, u0, u1, 0.95, 2.10, 0.012, FROST) + pane(on, u0, u1, 0.30, 0.85, 0.012, ACCENT) + plate(on, *sorted((m + s*1.36, m + s*1.590)), 0.12, 2.62, 0, 0.050, ACCENT)
    for i in range(4):
        out += pane(on, 0.30 + 0.655*i, 0.93 + 0.655*i, 2.24, 2.54, 0.012, (AMBER, GREEN)[i % 2])
    out += turned((7.40, 0.12, 5.40), UP, ((0, 0.19), (0.16, 0.19), (0.21, 0.125), (2.30, 0.110), (2.50, 0.200)), 6, IRON, (False, False))
    return out + turned((6.95, 2.60, 4.95), DOWN, ((0, 0.050), (0.05, 0.105), (0.17, 0.085), (0.20, 0)), 6, LAMP, (False, False))


def turret(cx, lod, seed):
    """Half an octagon up the corner, the whole of it above the eaves, under a slated candle snuffer."""
    out = bay(cx, lod, seed, (1.16, 0.60, 0.56), (((0.12, 0.67),), ((0.17, 1.03),), ((0.12, 0.67),)), ONSHOP, False)
    c = (cx, 12.55, D + 0.56 - 1.449)
    if lod == 2:
        return out + turned(c, UP, ((0, 1.52), (2.05, 1.52), (6.25, 0)), 5, lambda i, k: SLATE if i else WALL, (False, False))
    if lod == 1:
        out += turned(c, UP, ((0, 1.568), (2.05, 1.64), (6.25, 0)), 8, lambda i, k: SLATE if i else WALL, (False, False), pi/8)
    else:
        out += turned(c, UP, ((0, 1.568), (1.90, 1.568), (1.97, 1.665), (2.07, 1.665)), 8, lambda i, k: STONE if i else WALL, (False, False), pi/8)
        out += turned(c, UP, ((2.05, 1.665), (2.50, 1.260), (6.25, 0)), 8, SLATE, (False, False), pi/8) + turned(add(c, UP, 6.10), UP, ((0, 0.07), (0.22, 0.14), (0.80, 0)), 5, LEAD, (False, False))
    faces = facets(ring((cx, 0, c[2]), UP, 1.568, 8, pi/8) + [ring((cx, 0, c[2]), UP, 1.568, 8, pi/8)[0]])
    for i, k in enumerate((6, 7, 0)):                                                        # the three sides that look at the street
        if lod == 0:
            out += pane(faces[k][0], 0.24, 0.96, 12.95, 14.15, 0.015, TRIM)
        out += pane(faces[k][0], 0.30, 0.90, 13.02, 14.08, 0.032, glass(seed + i))
    return out


def closebar(lod):
    out = gables(lod, (False, True), True) + roof(lod, ((-5.20, 2.90, 1), (3.20, 2.50, 1), (-5.90, 3.30, -1))) + cornice(lod, (-5.75, -4.72, -0.92, -0.28, 3.50, 4.70))
    out += stack(-7.72, -6.90, -1.60, 1.60, 18.20, 6, lod) + stack(0.15, 1.05, -1.50, 1.50, 18.62, 5, lod)
    out += bay(-2.80, lod, 1, corbel=ONSHOP, belt=False) + bay(1.60, lod, 4, corbel=ONSHOP, belt=False) + turret(6.22, lod, 3)
    out += stairdoor(-6.70, lod, (ACCENT, OCHRE, TILE), 1) + corner(lod) + fascia(-5.62, W, 2.70, 3.16, 0.180, DOOR, ACCENT, lod)
    posts = (-5.47, -1.83, 1.80, 5.31)
    for i, (a, b) in enumerate(zip(posts, posts[1:])):
        out += pubwindow(a + 0.15, b - 0.15, lod, i)
    flat = [(-7.18, -6.22, s, h) for s, h in zip(SILLS, HEADS)]
    for i, hole in enumerate(flat):
        out += window(F, *hole, lod, glass(2*i + 2))
    lines = ((-4.90, -0.60, 6.68), (2.00, 6.30, 3.66))
    out += rear(lod, (-4.30, -0.90, 2.60, 6.00), -6.70, (2.60,), lines[:1] if lod else lines, ((-5.45, 0.65), (4.30, 1.20)), 2)
    if lod == 2:
        return out + pane(F, -W, W, BASE, 12.30, 0, WALL) + pane(F, -5.62, W, BASE, 2.70, 0.02, PUB)
    for u in posts:
        out += pilaster(u, lod)
    for x in (-4.95, -0.60, 4.10):
        out += swan(x, 3.52, lod)
    e = 0.0 if lod else 0.16                                                                 # the raised margin only stands beside the door near to
    out += plinth(lod, ((-7.32 - e, -6.08 + e), (-5.62, W))) + rainpipe(-7.62, lod)
    out += wall(F, -W, -5.62, 0.62 if lod else 0.70, 3.44, [(-7.32, -6.08, 0.62 if lod else 0.70, 2.46)], WALL)
    spans = ((-W, -4.40), (-1.20, 0.0), (3.20, 5.06), (7.38, W))
    if lod:
        out += pane(F, -W, W, 3.44, 12.30, 0, WALL) + pane(F, -5.62, CORNER[0], BASE, 2.70, 0, PUB) + pane(B, -1.70, -0.10, 0.02, 2.10, 0.04, ACCENT)
        for a, b in spans[:3]:
            for s in SILLS:
                out += pane(F, a, b, s - 0.17, s, 0.06, STONE)
        return out
    out += wall(F, -W, W, 3.44, 12.30, flat + [(-4.40, -1.20, 3.80, 12.30), (0.0, 3.20, 3.80, 12.30), (5.06, 7.38, 3.80, 12.30)], WALL)
    for a, b in spans:
        for s in SILLS:
            out += run(F, a, b, ((s - 0.17, 0), (s - 0.13, 0.09), (s - 0.03, 0.09), (s + 0.01, -0.14)), STONE, (0, 0))
    for x, w, h in ((-2.80, 0.80, 0.50), (1.60, 0.80, 0.50), (6.22, 0.42, 0.56)):             # carved panels under the upper windows
        for y in (6.18, 9.18):
            out += plate(F, x - w, x + w, y, y + 0.60, h, h + 0.030, STONE)
    out += run(F, -7.42, -5.98, ((6.12, 0), (6.15, 0.14), (6.22, 0.16), (6.24, 0)), STONE) + slab([(-7.42, 6.24), (-5.98, 6.24), (-6.70, 6.62)], F, 0, 0.14, STONE)
    for s in (1, -1):                                                                        # where the barrels go in
        u0, u1 = sorted((-0.90 + s*0.02, -0.90 + s*0.78))
        out += plate(B, u0, u1, 0.02, 2.10, 0, 0.045, ACCENT) + pane(B, u0 + 0.05, u1 - 0.05, 0.42, 0.49, 0.058, IRON) + pane(B, u0 + 0.05, u1 - 0.05, 1.66, 1.73, 0.058, IRON)
    return out + plate(B, -1.80, 0.0, 2.12, 2.36, 0, 0.060, STONE)


# ----------------------------------------------------------------------------
# closeshop. Ochre, flat fronted, ruled across in stone, two small shops either side of the stair
# ----------------------------------------------------------------------------
NIGHT, SHELF, ZINC = (0x14222A, 'window'), (0x8A6846, 'matte'), (0x8C9798, 'metal')


def shopwindow(place, u0, u1, lod, seed, panes, wood, tile, spot, bare=False):
    """Shop window on a tiled riser. bare leaves the main light as an open display with dark glass at the back of it."""
    w = (u1 - u0)/panes
    if lod == 2:
        return pane(place, u0, u1, 0.74, 2.46, 0.05, NIGHT if bare else glass(seed))
    out = pane(place, u0, u1, 0.14, 0.64, 0.018 if lod else 0, tile)
    if bare:
        out += recess(place, u0, u1, 0.72, 2.12, 0, -0.70, wood) + pane(place, u0, u1, 0.72, 2.12, -0.70, NIGHT)
        out += panel([place(u0, 0.72, 0), place(u1, 0.72, 0), place(u1, 0.72, -0.70), place(u0, 0.72, -0.70)], UP, SHELF)
    if lod:
        for i in range(panes) if not bare else ():
            out += pane(place, u0 + w*i + 0.04, u0 + w*(i + 1) - 0.04, 0.76, 2.10, 0.022, glass(seed + i))
        return out + pane(place, u0 + 0.04, u1 - 0.04, 2.20, 2.46, 0.022, AMBER)
    out += pane(place, u0, u1, BASE, 0.14, 0.045, GRANITE) + run(place, u0, u1, ((0.64, 0), (0.65, 0.055), (0.70, 0.060), (0.72, 0.0 if bare else -0.10)), wood, (0, 0))
    n = round((u1 - u0)/0.52)
    for i in range(n):
        c = u0 + (u1 - u0)*(i + 0.5)/n
        out += panel([place(c + x, 0.39 + y, 0.016) for x, y in ((-0.12, 0), (0, -0.17), (0.12, 0), (0, 0.17))], out_of(place), spot)
    foot, n = (2.12, 3) if bare else (0.72, 2*panes)
    out += pane(place, u0, u1, foot, 2.50, -0.10, wood) + recess(place, u0, u1, foot, 2.50, 0, -0.10, wood) + plate(place, u0, u1, 2.12, 2.20, -0.10, -0.025, wood)
    for i in range(n):                                                                       # small lights over the transom
        k = (u1 - u0)/n
        out += pane(place, u0 + k*i + 0.04, u0 + k*(i + 1) - 0.04, 2.24, 2.46, -0.084, (AMBER, glass(seed), GREEN)[(i + seed) % 3])
    if bare:
        for i in (1, 2):
            out += pane(place, u0 + (u1 - u0)*i/3 - 0.02, u0 + (u1 - u0)*i/3 + 0.02, 0.72, 2.12, -0.684, wood)
        return out
    for i in range(panes):
        out += pane(place, u0 + w*i + 0.05, u0 + w*(i + 1) - 0.05, 0.78, 2.08, -0.084, glass(seed + i))
        if i:
            out += plate(place, u0 + w*i - 0.035, u0 + w*i + 0.035, 0.72, 2.50, -0.10, -0.020, wood)
    return out


def shopdoor(place, u0, u1, lod, seed, wood, leaf):
    """Glazed door at the back of its own small lobby, glass down both sides."""
    if lod == 2:
        return pane(place, u0, u1, 0.06, 2.46, 0.05, DARK)
    if lod == 1:
        out = pane(place, u0 + 0.06, u1 - 0.06, 0.06, 2.08, 0.020, leaf) + pane(place, u0 + 0.20, u1 - 0.20, 0.66, 1.96, 0.040, glass(seed))
        return out + pane(place, u0 + 0.06, u1 - 0.06, 2.16, 2.46, 0.020, glass(seed + 1))
    m, back = (u0 + u1)/2, lambda u, v, h: place(u, v, h - 0.75)
    out = pane(place, u0, u1, BASE, 0.05, 0, GRANITE)
    for y, way, key in ((0.05, UP, FLAG), (2.50, DOWN, PLASTER)):
        out += panel([place(u0, y, 0), place(u1, y, 0), place(u1, y, -0.75), place(u0, y, -0.75)], way, key)
    out += panel([place(m + x, 0.066, -0.36 + z) for x, z in ((-0.34, 0), (0, -0.24), (0.34, 0), (0, 0.24))], UP, OCHRE)
    for s, u in ((1, u0), (-1, u1)):
        side = lambda a, v, h: place(u + s*h, v, a)
        out += pane(side, -0.75, 0, 0.05, 2.50, 0, wood) + pane(side, -0.68, -0.07, 0.72, 2.12, 0.016, glass(seed + 2))
    out += pane(back, u0, u1, 0.05, 2.50, 0, wood) + plate(back, m - 0.42, m + 0.42, 0.05, 2.08, 0, 0.045, leaf) + pane(back, m - 0.29, m + 0.29, 0.62, 1.94, 0.060, glass(seed))
    out += pane(back, m - 0.42, m + 0.42, 2.16, 2.44, 0.016, glass(seed + 1)) + pane(back, m - 0.36, m + 0.36, 0.12, 0.36, 0.060, BRASS)
    out += rod(back(m - 0.34, 1.02, 0.088), back(m + 0.34, 1.02, 0.088), 0.013, 4, BRASS)
    return out + panel([place(m + x, 2.484, -0.36 + z) for x, z in ((-0.13, -0.09), (0.13, -0.09), (0.13, 0.09), (-0.13, 0.09))], DOWN, LAMP)


def pennant(x, lod, key):
    """Swallowtail on a short pole at the corner of a fascia."""
    foot, tip = F(x, 3.84, 0.0), F(x, 4.28, 0.590)
    along = lambda t, drop=0.0, lean=0.0: (x + lean, foot[1] + (tip[1] - foot[1])*t - drop, foot[2] + (tip[2] - foot[2])*t)
    if lod:
        return panel([along(0.45), along(0.98), along(0.98, 0.60), along(0.45, 0.42)], RIGHT, key)
    out = rod(foot, tip, 0.014, 4, BRASS2) + turned(tip, sub(tip, foot), ((0, 0.030), (0.05, 0)), 4, BRASS, (False, False))
    lines = [[along(0.45), along(0.45, 0.42, 0.03)], [along(0.72), along(0.72, 0.36, -0.04)], [along(0.98), along(0.98, 0.60, 0.03)]]
    return out + sheet(lines, RIGHT, key)


def shop(s, lod):
    """One 6.34 m front. s 1 is the shop on +X: door by the stair, three lights. s -1 has the open display and its door at the far end."""
    G = lambda u, v, h: F(s*u, v, h)
    wood, key, tile, spot = (TRIM, DOOR, TILE, ACCENT) if s > 0 else (PUB, ACCENT, OCHRE, DOOR)
    a, b = sorted((s*1.12, s*7.46))
    out = fascia(a, b, 2.88, 3.32, 0.140, key, wood, lod)
    if s > 0:
        gaps = ((1.12, 1.44), (2.62, 2.84), (7.22, 7.46))
        out += shopdoor(G, 1.44, 2.62, lod, 1, wood, key) + shopwindow(G, 2.84, 7.22, lod, 2, 3, wood, tile, spot)
    else:
        gaps = ((1.12, 1.36), (2.72, 2.96), (5.76, 6.00), (7.20, 7.46))
        out += shopdoor(G, 6.00, 7.20, lod, 4, wood, key) + shopwindow(G, 2.96, 5.76, lod, 0, 1, wood, tile, spot, True)
        out += shopwindow(G, 1.36, 2.72, lod, 3, 1, wood, tile, spot) if lod < 2 else []
    if lod == 2:
        return out + pane(F, a, b, BASE, 2.80, 0.02, wood)
    for u0, u1 in gaps:
        if lod:
            out += pane(G, u0, u1, BASE, 2.50, 0.050, key)
        else:
            out += plate(G, u0, u1, 0.34, 2.50, 0, 0.050, key) + plate(G, u0 - 0.012, u1 + 0.012, BASE, 0.34, 0, 0.072, GRANITE)
    if lod:
        out += wall(G, 1.12, 7.46, BASE, 2.62, [(2.96, 5.76, 0.72, 2.12)] if s < 0 else [], wood) + run(F, a, b, ((2.62, 0), (2.62, 0.25), (2.80, 0.25)), wood, (0, 0))
    else:                                                                                    # box for the blind, its painted lip and the rails it runs down
        out += pane(F, a, b, 2.50, 2.62, 0, wood) + run(F, a, b, ((2.62, 0), (2.62, 0.20), (2.66, 0.25), (2.77, 0.25), (2.80, 0)), wood)
        for i in range(10):
            out += pane(G, 1.18 + 0.622*i, 1.18 + 0.622*(i + 1), 2.672, 2.756, 0.266, CARD if i % 2 else key)
        for u0, u1 in (gaps[0], gaps[-1]):
            out += rod(G((u0 + u1)/2, 0.95, 0.062), G((u0 + u1)/2, 2.60, 0.062), 0.012, 4, BRASS2)
    for u in (1.26, 7.32):
        out += pennant(s*u, lod, key)
    for u in (2.58, 5.15):
        out += swan(s*u, 3.66, lod)
    return out


def lantern(lod):
    """Glazed light over the common stair, sat astride the ridge."""
    x, z, y0, y1, out = 0.85, 0.62, 16.02, 17.22, []
    eave = [(0.95, y1, 0.72), (-0.95, y1, 0.72), (-0.95, y1, -0.72), (0.95, y1, -0.72)]
    for p, q, way in zip(eave, eave[1:] + eave[:1], (FRONT, LEFT, REAR, RIGHT)):
        out += panel([p, q, (0, 17.86, 0)], add(way, UP), LEAD)
    for s in (1, -1):
        for place, half, n in ((lambda u, v, h: (u, v, s*(z + h)), x, 3), (lambda u, v, h: (s*(x + h), v, u), z, 2)):
            if lod == 0:
                out += pane(place, -half, half, y0, y1, 0, TRIM)
                for i in range(n):
                    out += pane(place, -half + 2*half*i/n + 0.045, -half + 2*half*(i + 1)/n - 0.045, y0 + 0.20, y1 - 0.06, 0.018, glass(i + n))
            elif lod == 1 or n == 3:
                out += pane(place, -half, half, y0, y1, 0, glass(n))
    return out + (turned((0, 17.82, 0), UP, ((0, 0.07), (0.42, 0)), 5, LEAD, (False, False)) if lod == 0 else [])


def closeshop(lod):
    out = gables(lod, (False, False)) + roof(lod, ((-5.30, 2.90, 1), (5.30, 2.90, 1), (4.60, 3.30, -1))) + cornice(lod, [s*u for u in (0.40, 2.25, 2.89, 4.83, 5.47, 7.25) for s in (1, -1)])
    out += stack(2.12, 3.02, -1.55, 1.55, 18.40, 6, lod) + stack(-3.02, -2.12, -1.55, 1.55, 18.16, 6, lod) + lantern(lod)
    out += stairdoor(0.0, lod, (ACCENT, CLAY2, TILE), 2, board=-0.95) + shop(1, lod) + shop(-1, lod)
    columns = (-6.44, -3.86, -1.28, 1.28, 3.86, 6.44)
    flat = [(x - 0.48, x + 0.48, s, h) for x in columns for s, h in zip(SILLS, HEADS)]
    for i, hole in enumerate(flat):
        out += window(F, *hole, lod, glass(i + i//3))
    out += rear(lod, (-6.00, -3.20, 3.20, 6.00), 0.0, (-6.00, 6.00), ((-6.60, -2.40, 3.66), (-6.60, -2.40, 9.68)), ((-1.60, -1.10), (1.60, 1.10)), 1)
    if lod == 2:
        return out + pane(F, -W, W, BASE, 12.30, 0, WALL)
    foot, e = (0.62, 0.62) if lod else (0.70, 0.78)
    out += plinth(lod, ((-7.46, -1.12), (-e, e), (1.12, 7.46))) + rainpipe(7.62, lod) + rainpipe(-7.62, lod)
    out += wall(F, -W, W, foot, 3.60, [(-0.62, 0.62, foot, 2.46), (1.12, 7.46, foot, 3.60), (-7.46, -1.12, foot, 3.60)], WALL)
    if lod:
        for v0, v1 in ((3.62, 3.76), (6.14, 6.32), (9.13, 9.30), *((s - 0.17, s) for s in SILLS)):
            out += pane(F, -W, W, v0, v1, 0.06, STONE)
        return out + pane(F, -W, W, 3.60, 12.30, 0, WALL) + pane(B, 4.44, 4.76, 2.70, 12.20, 0.22, ZINC)
    out += wall(F, -W, W, 3.60, 12.30, flat, WALL)
    for rows in (((3.60, 0), (3.64, 0.07), (3.73, 0.08), (3.77, 0)), ((6.14, 0), (6.14, 0.13), (6.20, 0.17), (6.28, 0.18), (6.32, 0)), ((9.13, 0), (9.16, 0.06), (9.26, 0.07), (9.30, 0)),
                 *(((s - 0.17, 0), (s - 0.13, 0.09), (s - 0.03, 0.09), (s + 0.01, -0.14)) for s in SILLS)):
        out += run(F, -W, W, rows, STONE, (0, 0))
    edges = [-W, *(x + d for x in columns for d in (-0.64, 0.64)), W]
    for a, b in zip(edges[::2], edges[1::2]):                                                # stone ruled across the piers between the windows
        for s in SILLS:
            for d in (0.30, 0.86, 1.42):
                out += pane(F, a, b, s + d, s + d + 0.15, 0.018, STONE)
    for x in columns:                                                                        # consoles under the first floor cornice
        for u in (x - 0.73, x + 0.73):
            p = run(F, u - 0.07, u + 0.07, ((5.80, 0), (5.90, 0.08), (6.14, 0.12), (6.14, 0)), STONE)
            out += p[:2] + p[3:]
    # extract flue off the fryers, up the back and clear of the gutter
    return out + block(4.44, 4.76, 2.70, 12.20, -D - 0.22, -D, ZINC, 'f') + block(4.38, 4.82, 12.06, 12.20, -D - 0.25, -D, ZINC, 'fu')


def create(a):
    for name, make in (('closehouse', closehouse), ('closebar', closebar), ('closeshop', closeshop)):
        for lod in (0, 1, 2):
            a.asset(name, lod)
            send(a, make(lod))
