"""Hard Shoulder FM · group 81 · canting. What floats in the Canting Basin and what stands round it.

Game axes, metres: +Y up, +Z forward, +X right. One part 'body' per asset, static. Names and boards are blank.

puffer       pivot amidships on the waterline. Bow +Z, starboard +X. z -10.15 to 10.17, x +-2.86 at the tyres, keel y -1.80, mast to y 11.24
  bow boards   face centre (+-2.510, 1.885, 5.406), clear 1.84 x 0.20. Upright, turned 4.93 degrees towards the bow: starboard normal
               (0.9963, 0, 0.0859), port the same with x negated. Starboard reads aft to forward (-Z to +Z), port forward to aft.
  stern board  face centre (0, 1.965, -10.150), clear 1.50 x 0.20, faces -Z, reads from -X to +X.
  stencils     board ground #17242C, its line and any lettering ochre #C88D35 or cream #E9DDBE. Hull oil blue #24506B, oxide #8E3B2C.
  deck         1.32 at the side amidships, 1.38 on the centre line, lifting to about 1.9 at the stem and 1.6 at the stern.
  smoke        funnel mouth (0, 6.44, -5.66). Steam: whistle (0.46, 5.90, -5.12), winch (0, 2.15, 5.30).
  lights       masthead (0, 8.72, 6.56), starboard green (1.19, 3.14, -3.10), port red (-1.19, 3.14, -3.10), stern (0, 2.74, -9.46).
  hook         hangs at (0.95, 3.66, -1.10) under the derrick head (0.95, 7.62, -1.10).
  half done    starboard side aft of z -5.3 is old paint and primer, with the painter's stage still slung there.

doohoose     pivot centre of the ground footprint, +Z to the water. x -2.17 to 2.16, z +-1.24 plus the shelf, top of the wheel y 5.72
  shelf        landing surface exactly y 2.480, x +-1.55, z 1.200 to 1.770, middle (0, 2.480, 1.485). Clear above it, ends included.
  hatch        hole x +-0.86, y 2.480 to 3.500, open from z 1.150 back to the nest boxes at z 0.44. Floor runs in level with the shelf.
  palette      live 'paint', 'accent', 'trim' and 'door', mixed with fixed bare wood, zinc and old ship's paint.
  street sign  blank white, black line, face centre (-0.980, 1.780, 1.196), clear 0.80 x 0.17, faces +Z, reads +X to -X.
  corn tin     lid centre (1.18, 0.67, 0.42). Steps climb the +X side to a door at x 1.80, y 1.42 to 3.06, z -0.58 to 0.06.

swivel       pivot centre of the ground, levers and hand wheel shaft towards +Z. x +-1.35, z -0.73 to 0.70, top of the levers y 1.63
  barrels      both on the shaft y 1.02, z 0. Ropes leave the tops at y 1.29, x -0.60 (four turns on) and x 0.42 (two).
  hand wheel   centre (1.20, 0.67, 0.4175), turns about X, radius 0.277. Maker's plate, blank brass, (0.28, 0.477, 0.503) 0.36 x 0.05.

clydebollard pivot centre of the stone on the ground. 1.04 x 0.93 x 0.79. Shank at x -0.10, z -0.04. A line to a boat should start
             on it at y 0.56, above the turns that are there. Spare coil at (0.31, 0.19, 0.215).

quayladder   y 0 the top of the quay, z 0 the face of the wall, +Z over the water. Rungs every 0.30 m from y -3.30 to 0, at z 0.165.
             Feet of the hoops stand on the quay at x +-0.295, z -0.385, so it needs 0.46 m of clear cope behind the edge.
"""
from math import cos, sin, sqrt, pi, tau

BLUE, BLUE2, OLDBLUE, OLDBLUE2 = (0x24506B, 'paint'), (0x2B5B78, 'paint'), (0x6E8993, 'matte'), (0x7F958F, 'matte')
OXIDE, OXIDE2, PRIMER, RUST = (0x8E3B2C, 'paint'), (0x763025, 'paint'), (0xA5533A, 'matte'), (0x8A4B2B, 'matte')
BLACK, TAR, CREAM, CREAM2 = (0x1C2023, 'paint'), (0x15181A, 'matte'), (0xE9DDBE, 'paint'), (0xD5C7A3, 'paint')
OCHRE, OCHRE2, ZINC, COPPER = (0xC88D35, 'paint'), (0xA87327, 'paint'), (0x98A3A4, 'metal'), (0x5F9C88, 'metal')
BRASS, STEEL, IRON, VARNISH = (0xC79C43, 'metal'), (0x838C8C, 'metal'), (0x24292C, 'metal'), (0x7B4526, 'paint')
PLANK, PLANK2, CANVAS, CANVAS2 = (0x8D6C48, 'matte'), (0x79593A, 'matte'), (0x36624C, 'matte'), (0x2C5140, 'matte')
ROPE, ROPE2, RUBBER, BOARD = (0xC9B080, 'matte'), (0xA98F5F, 'matte'), (0x24292C, 'rubber'), (0x17242C, 'paint')
GLASS, DARK, LAMP = (0x274350, 'window'), (0x101518, 'matte'), (0xFFE0A8, 'lamp')
REDLAMP, GREENLAMP = (0xE04A34, 'lamp'), (0x4FC58A, 'lamp')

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


def mix(p, q, t):
    return tuple(u + (v - u)*t for u, v in zip(p, q))


def middle(pts):
    return tuple(sum(p[k] for p in pts)/len(pts) for k in range(3))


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
        if abs(d) > 5e-5:
            return [([p[i] for i in t], key) for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [(p, key)]


def sheet(lines, toward, key):
    """Strips between open lines of points that all look roughly the same way. key is a finish or key(i, k)."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


def loft(loops, key, ends=(False, False)):
    """Skin over equal closed loops, each band facing away from its own middle. key is a finish or key(i, k)."""
    out, n = [], len(loops[0])
    pick = key if callable(key) else (lambda i, k: key)
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = middle(p + q)
        for k in range(n):
            pts = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            out += panel(pts, sub(middle(pts), c), pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub(middle(loops[0]), middle(loops[1])), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], sub(middle(loops[-1]), middle(loops[-2])), pick(len(loops) - 2, 0))
    return out


def cord(line, r, n, key, ends=(False, False), shut=False):
    """Rope, pipe or spar of n sides through a line of points. r is one radius, or one for each point."""
    radii, loops, m, e = r if isinstance(r, (tuple, list)) else [r]*len(line), [], len(line), None
    if shut:                                                                                 # a hoop keeps its section square to its own plane
        o, hoop = middle(line), (0, 0, 0)
        for p, q in zip(line, line[1:] + line[:1]):
            hoop = add(hoop, cross(sub(p, o), sub(q, o)))
    for i, p in enumerate(line):
        a, b = (line[i - 1], line[(i + 1) % m]) if shut else (line[max(i - 1, 0)], line[min(i + 1, m - 1)])
        d = unit(sub(b, a))
        e = hoop if shut else e
        e = unit(add(e, d, -dot(e, d)) if e else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))
        f = cross(d, e)
        loops.append([add(add(p, e, radii[i]*cos(tau*k/n)), f, radii[i]*sin(tau*k/n)) for k in range(n)])
    return loft(loops + loops[:1] if shut else loops, key, ends)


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


def run(place, u0, u1, rows, key, ends=(0, 0)):
    """Moulding along u. rows are (v, h) points of its section: out from the wall, up the front, back over the top."""
    o, out = place(0, 0, 0), []
    for (v0, h0), (v1, h1) in zip(rows, rows[1:]):
        out += panel([place(u0, v0, h0), place(u1, v0, h0), place(u1, v1, h1), place(u0, v1, h1)], sub(place(0, h0 - h1, v1 - v0), o), key)
    for u, s, on in ((u0, -1, ends[0]), (u1, 1, ends[1])):
        if on:
            out += panel([place(u, v, h) for v, h in rows], sub(place(s, 0, 0), o), key)
    return out


def wall(place, u0, u1, v0, v1, holes, key):
    """Flat face with rectangular holes, in upright strips cut on the jambs."""
    out, us = [], sorted({u0, u1, *(h for hole in holes for h in hole[:2])})
    for a, b in zip(us, us[1:]):
        cuts, low = sorted((h[2], h[3]) for h in holes if h[0] < (a + b)/2 < h[1]), v0
        for c, d in cuts + [(v1, v1)]:
            if c - low > 1e-6:
                out += pane(place, a, b, low, c, 0, key)
            low = d
    return out


def recess(place, a, b, v0, v1, h0, h1, key):
    """Inside faces of an opening from h0 back to h1: two jambs, the head."""
    o, out = place(0, 0, 0), []
    for p, q, way in (((a, v0), (a, v1), (1, 0)), ((b, v0), (b, v1), (-1, 0)), ((a, v1), (b, v1), (0, -1))):
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], sub(place(*way, 0), o), key)
    return out


def ring(c, axis, r, n, turn=0.0):
    d = unit(axis)
    e = unit(cross(UP if abs(d[1]) < 0.9 else RIGHT, d))
    f = cross(d, e)
    return [add(add(c, e, r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)]


def turned(p, axis, rows, n, key, ends=(False, False), turn=0.0):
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


def ribbon(p, q, w, key):
    """A rope seen from too far off to have sides."""
    s = unit(cross(sub(q, p), UP if abs(unit(sub(q, p))[1]) < 0.95 else RIGHT))
    return panel([add(p, s, -w/2), add(p, s, w/2), add(q, s, w/2), add(q, s, -w/2)], cross(s, sub(q, p)), key)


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


# ----------------------------------------------------------------------------
# puffer: her lines. Fourteen frames from the middle of the stern to the stem
# ----------------------------------------------------------------------------
MZ = (-10.02, -9.96, -9.52, -8.72, -7.40, -5.30, -2.30, 1.10, 4.35, 6.45, 8.05, 9.20, 9.88, 10.15)
MX = (0.0, 0.70, 1.30, 1.80, 2.22, 2.46, 2.545, 2.56, 2.53, 2.34, 1.91, 1.26, 0.60, 0.07)
# height amidships, lift at the bow and stern, share of the full beam amidships, bow and stern, how far each end slides along Z
RAIL, EDGE = (2.02, 0.95, 0.42, 0.99, 1.02, 0.90, 0.0, 0.28), (1.46, 0.62, 0.26, 1.00, 1.00, 0.975, 0.0, 0.04)
UNDER, WALE = (1.26, 0.62, 0.26, 1.00, 0.985, 1.00, 0.0, 0.0), (0.66, 0.42, 0.20, 0.995, 0.92, 0.93, 0.0, 0.22)
BOOT, BILGE = (0.26, 0.16, 0.10, 0.985, 0.86, 0.80, 0.0, 0.62), (-1.05, 0.0, 0.0, 0.86, 0.62, 0.24, -0.10, 1.95)
KEEL = (-1.70, 0.0, 0.0, 0.03, 0.03, 0.03, -0.55, 2.35)


def knot(row, i):
    """One of her long lines at frame i, starboard. A row can also be (row, row, share) for a line between two."""
    if isinstance(row[0], tuple):
        return mix(knot(row[0], i), knot(row[1], i), row[2])
    y, lift, drop, mid, bow, stern, fore, aft = row
    b, s = max(0.0, (MZ[i] - 1.10)/9.05), max(0.0, (-MZ[i] - 2.30)/7.72)
    return (MX[i]*(mid + (bow - mid)*b**1.5 + (stern - mid)*s**1.5), y + lift*b*b + drop*s*s, MZ[i] + fore*b**3 + aft*s**3)


def outward(k, s=1):
    """Level direction straight off her side at frame k."""
    def at(i):
        if i in (0, 13):
            return REAR if i == 0 else (0.45, 0, 0.89)
        return unit((MZ[i + 1] - MZ[i - 1], 0, MX[i - 1] - MX[i + 1]))
    i = min(int(k), 12)
    n = unit(mix(at(i), at(i + 1), k - i))
    return (s*n[0], 0, n[2])


def rib(row, k, s=1, up=0.0, out=0.0):
    """Point on a hull line at frame k, which may fall between two, on side s, moved up and out from the plating."""
    i = min(int(k), 12)
    p, n = mix(knot(row, i), knot(row, i + 1), k - i), outward(k)
    return (s*(p[0] + out*n[0]), p[1] + up, p[2] + out*n[2])


def planking(rows, frames, key, sides=(1, -1)):
    """Skin between hull lines. rows are (line, up, out) from the keel up the outside, over the rail and down the inside."""
    out, pick = [], key if callable(key) else (lambda i, k, s: key)
    for s in sides:
        for i, (lo, hi) in enumerate(zip(rows, rows[1:])):
            for a, b in zip(frames, frames[1:]):
                p = [rib(lo[0], a, s, *lo[1:]), rib(lo[0], b, s, *lo[1:]), rib(hi[0], b, s, *hi[1:]), rib(hi[0], a, s, *hi[1:])]
                n, e = unit(add(outward(a, s), outward(b, s))), sub(add(p[2], p[3]), add(p[0], p[1]))
                out += panel(p, add((n[0]*e[1], 0, n[2]*e[1]), UP, -dot(e, n)), pick(i, a, s))
    return out


def where(z, row=EDGE):
    """Frame number of a place along her."""
    for i in range(13):
        a, b = knot(row, i)[2], knot(row, i + 1)[2]
        if z <= b:
            return i + max(0.0, (z - a)/(b - a))
    return 13.0


def deck(z, x=0.0):
    """Height of the deck: sheer along it, camber across it."""
    p = rib(EDGE, where(z), 1, -0.14, -0.06)
    return p[1] + 0.06*min(1.0, p[0]/1.2)*(1 - min(abs(x)/max(p[0], 0.1), 1.0))


def topsides(i, k, s):
    """Colours of the near hull, band by band. Starboard aft is as far as the painter has not got."""
    if i < 2:
        return OXIDE2 if (i + k) % 3 == 0 else OXIDE
    if i in (4, 5, 6):
        return BLACK
    if i > 7:
        return (OCHRE2, OCHRE, OCHRE2, CREAM2)[i - 8]
    if s > 0 and k < 5:
        return (PRIMER, OLDBLUE, OLDBLUE2)[(i + 2*k) % 3]
    return BLUE if (i + k) % 3 else BLUE2


def nameboard(c, n, half, lod):
    side = unit(cross(UP, n))
    on = lambda u, v, h: add(add(add(c, side, u), UP, v), n, h)
    if lod:
        return pane(on, -half, half, -0.135, 0.135, 0, BOARD)
    out = plate(on, -half, half, -0.135, 0.135, -0.036, 0, BOARD, OCHRE)
    for u0, u1, v0, v1 in ((-half + 0.02, half - 0.02, 0.108, 0.122), (-half + 0.02, half - 0.02, -0.122, -0.108), (-half + 0.02, -half + 0.034, -0.108, 0.108), (half - 0.034, half - 0.02, -0.108, 0.108)):
        out += pane(on, u0, u1, v0, v1, 0.006, OCHRE)
    return out


def porthole(p, n, r, rim=BRASS):
    return turned(p, n, ((0, r), (0.035, 0.74*r)), 7, rim) + panel(ring(add(p, unit(n), 0.028), n, 0.74*r, 7), n, GLASS)


def hull(lod):
    frames = (range(14), (0, 1, 2, 4, 6, 8, 10, 12, 13), (0, 2, 5, 8, 11, 13))[lod]
    if lod == 2:
        out = planking(((KEEL, 0, 0), (BOOT, 0, 0), (EDGE, 0, 0.05), (RAIL, 0.02, 0.05), (EDGE, -0.14, -0.06)), frames, lambda i, k, s: (OXIDE, OLDBLUE if s > 0 and k < 5 else BLUE, BLUE, CREAM2)[i])
    elif lod == 1:
        out = planking(((KEEL, 0, 0), (BOOT, 0, 0), (UNDER, 0, 0), (EDGE, -0.08, 0.085), (EDGE, 0, 0), (RAIL, 0.02, 0.05), (RAIL, 0.02, -0.15), (EDGE, -0.14, -0.06)), frames,
                       lambda i, k, s: (OXIDE, OLDBLUE if s > 0 and k < 5 else BLUE, BLACK, BLACK, OLDBLUE if s > 0 and k < 5 else BLUE, OCHRE, CREAM2)[i])
        out += planking((((WALE, UNDER, 0.28), 0, 0.05), ((WALE, UNDER, 0.50), 0, 0.05)), frames, BLACK)
    else:
        out = planking(((KEEL, 0, 0), (BILGE, 0, 0), (BOOT, 0, 0), (WALE, 0, 0), (UNDER, 0, 0), (UNDER, 0.04, 0.075), (EDGE, -0.05, 0.085), (EDGE, 0, 0), (RAIL, -0.10, 0.045),
                        (RAIL, 0.02, 0.055), (RAIL, 0.02, -0.15), (RAIL, -0.06, -0.15), (EDGE, -0.14, -0.06)), frames, topsides)
        out += planking((((WALE, UNDER, 0.26), 0, 0), ((WALE, UNDER, 0.31), 0, 0.055), ((WALE, UNDER, 0.46), 0, 0.060), ((WALE, UNDER, 0.53), 0, 0)), range(1, 13), BLACK)
        out += planking((((BOOT, WALE, -0.03), 0, 0.012), ((BOOT, WALE, 0.10), 0, 0.012)), frames, TAR)
    for a, b in zip(frames, frames[1:]):                                                     # deck
        p, q = rib(EDGE, a, 1, -0.14, -0.06), rib(EDGE, b, 1, -0.14, -0.06)
        l, m = (-p[0], p[1], p[2]), (-q[0], q[1], q[2])
        if lod == 2:
            out += panel([l, p, q, m], UP, PLANK)
            continue
        c, d = (0, p[1] + 0.06*min(1.0, p[0]/1.2), p[2]), (0, q[1] + 0.06*min(1.0, q[0]/1.2), q[2])
        out += panel([l, c, d, m], UP, PLANK) + panel([c, p, q, d], UP, PLANK if lod else PLANK2 if a % 3 == 1 else PLANK)
    if lod == 2:
        return out
    out += nameboard((2.5097, 1.885, 5.4064), unit((1, 0, 0.0862)), 0.97, lod) + nameboard((-2.5097, 1.885, 5.4064), unit((-1, 0, 0.0862)), 0.97, lod) + nameboard((0, 1.965, -10.15), REAR, 0.80, lod)
    side = lambda u, v, h: (h, v, u)
    out += slab([(9.96, 0.30), (10.17, 0.30), (10.17, 3.06), (9.94, 3.04)], side, -0.085, 0.085, BLACK, STEEL, True)      # the nose, bright where it has met things
    if lod:
        return out + slab([(-8.35, -1.70), (-9.20, -1.60), (-9.20, 0.20), (-8.60, 0.45)], side, -0.05, 0.05, OXIDE2)
    out += slab([(9.30, -1.80), (9.84, -1.62), (10.12, -1.05), (10.17, 0.30), (9.96, 0.30), (9.70, -1.45)], side, -0.075, 0.075, OXIDE2, OXIDE2, True)
    out += block(-0.07, 0.07, -1.80, -1.66, -7.90, 9.40, OXIDE2, 'u') + slab([(-8.35, -1.70), (-9.15, -1.62), (-9.30, -0.90), (-9.22, 0.10), (-8.80, 0.50), (-8.55, 0.50)], side, -0.05, 0.05, OXIDE2, OXIDE2, True)
    for i in range(4):                                                                       # screw
        t = tau*i/4 + 0.4
        out += panel([(0, -0.95, -8.18), (0.52*cos(t), -0.95 + 0.52*sin(t), -8.12), (0.58*cos(t + 0.5), -0.95 + 0.58*sin(t + 0.5), -8.26)], REAR, BRASS)
    for x in (-0.50, 0.50):                                                                  # stern board stands on two chocks
        out += block(x - 0.05, x + 0.05, 1.88, 2.04, -10.114, -9.72, BLACK, 'bf')
    for s in (1, -1):
        for k in (3.5, 5.0, 6.5, 8.0, 9.5):                                                  # butts of the plates
            for lo, hi in (((BOOT, WALE, 0.10), WALE), (WALE, (WALE, UNDER, 0.26))):
                out += panel([rib(lo, k - 0.008, s, 0, 0.010), rib(lo, k + 0.008, s, 0, 0.010), rib(hi, k + 0.008, s, 0, 0.010), rib(hi, k - 0.008, s, 0, 0.010)], outward(k, s), TAR)
        for k in (4.7, 6.3, 7.3, 8.55):                                                      # freeing ports, and what runs out of them
            out += panel([rib(EDGE, k, s, 0.05, 0.022), rib(EDGE, k + 0.14, s, 0.05, 0.022), rib(EDGE, k + 0.14, s, 0.19, 0.030), rib(EDGE, k, s, 0.19, 0.030)], outward(k, s), DARK)
            out += panel([rib(UNDER, k + 0.02, s, -0.01, 0.012), rib(UNDER, k + 0.10, s, -0.01, 0.012), rib(WALE, k + 0.06, s, 0.36, 0.012)], outward(k, s), RUST)
        for k in (4.6, 5.4, 6.2, 7.0, 7.8, 8.4, 9.0, 9.8, 10.6):                             # knees inside the bulwark
            out += panel([rib(RAIL, k, s, -0.06, -0.09), rib(EDGE, k, s, -0.12, -0.07), rib(EDGE, k, s, -0.12, -0.34)], FRONT, CREAM2)
        for k in (9.75, 10.35):
            out += porthole(rib((WALE, UNDER, 0.76), k, s, 0, 0.0), outward(k, s), 0.13)
        for x, spans in ((1.74, (-5.30, -2.30, 1.10, 4.35, 6.30)), (2.06, (-5.30, -2.30, 1.10, 4.35, 6.30)), (0.45, (6.62, 8.05, 9.00)), (0.92, (6.45, 8.05, 8.90)), (1.36, (5.75, 6.45, 8.05))):
            for z0, z1 in zip(spans, spans[1:]):                                             # pitch in the deck seams
                out += panel([(s*x + d, deck(z, x) + 0.012, z) for d, z in ((-0.012, z0), (0.012, z0), (0.012, z1), (-0.012, z1))], UP, TAR)
    dabs = (((5.0, 0.98), (4.62, 0.90), (4.70, 0.66), (5.0, 0.60)), ((5.0, 0.55), (4.78, 0.50), (4.86, 0.22), (5.0, 0.16)), ((5.0, 1.26), (4.66, 1.22), (4.74, 1.06), (5.0, 1.04)), ((4.40, 0.44), (4.18, 0.40), (4.22, 0.30), (4.42, 0.32)))
    for pts in dabs:                                                                         # the wet edge of the new blue
        out += panel([rib((BOOT, WALE, v) if v <= 1 else (WALE, UNDER, v - 1), k, 1, 0, 0.011) for k, v in pts], outward(4.8), BLUE2)
    return out


HX, H0, H1, HY = 1.50, -1.70, 4.30, 2.00


def hatch(lod):
    """Cargo hatch: riveted coaming, green cover over the boards, flat bars wedged down along the edges."""
    if lod == 2:
        return block(-HX, HX, 1.30, HY, H0, H1, OXIDE, 'du') + sheet([[(x, y, z) for z in (H0, H1)] for x, y in ((-HX, HY), (0, 2.25), (HX, HY))], UP, CANVAS)
    shape = ((-1.545, 1.84), (-1.545, 2.03), (-0.95, 2.17), (0.0, 2.25), (0.95, 2.17), (1.545, 2.03), (1.545, 1.84)) if lod == 0 else ((-1.545, 1.84), (-1.545, 2.03), (0.0, 2.25), (1.545, 2.03), (1.545, 1.84))
    n, out = 6 if lod == 0 else 1, block(-HX, HX, 1.28, HY, H0, H1, OXIDE, 'du')
    zs = [H0 - 0.045 + (H1 - H0 + 0.09)*i/n for i in range(n + 1)]
    sag = lambda i, j: 0.04 if i % 2 and 0 < j < len(shape) - 1 else 0.0
    for i, (za, zb) in enumerate(zip(zs, zs[1:])):
        for j, ((x0, y0), (x1, y1)) in enumerate(zip(shape, shape[1:])):
            out += panel([(x0, y0 - sag(i, j), za), (x1, y1 - sag(i, j + 1), za), (x1, y1 - sag(i + 1, j + 1), zb), (x0, y0 - sag(i + 1, j), zb)], (y0 - y1, x1 - x0, 0), CANVAS2 if (i + j) % 4 == 1 else CANVAS)
    for z, way in ((zs[0], REAR), (zs[-1], FRONT)):
        out += panel([(x, y, z) for x, y in shape], way, CANVAS2)
    tops = shape[1:-1]
    for z in (-0.68, 1.30, 3.28) if lod == 0 else (-0.68, 3.28):                             # locking bars over the top
        lines = [[(x, y + 0.012 + h, z + d) for x, y in tops] for d, h in (((-0.06, 0.0), (-0.05, 0.03), (0.05, 0.03), (0.06, 0.0)) if lod == 0 else ((-0.05, 0.03), (0.05, 0.03)))]
        for i, (p, q) in enumerate(zip(lines, lines[1:])):
            out += sheet([p, q], (REAR, UP, FRONT)[i] if lod == 0 else UP, IRON)
    if lod:
        return out
    star, port = (lambda u, v, h: (HX + h, v, u)), (lambda u, v, h: (-HX - h, v, u))
    fore, aft = (lambda u, v, h: (u, v, H1 + h)), (lambda u, v, h: (u, v, H0 - h))
    for place, a, b in ((star, H0, H1), (port, H0, H1), (fore, -HX, HX), (aft, -HX, HX)):
        out += run(place, a, b, ((1.66, 0), (1.68, 0.075), (1.74, 0.075), (1.77, 0)), OXIDE2) + plate(place, a, b, 1.885, 1.950, 0.045, 0.066, IRON)
    for place in (star, port):
        for i in range(5):
            u = -1.22 + 1.22*i
            out += panel([place(u, 1.66, 0), place(u, 1.66, 0.07), place(u, 1.36, 0)], FRONT, OXIDE2)
            out += block(*sorted((place(0, 0, 0.066)[0], place(0, 0, 0.135)[0])), 1.86, 1.985, u + 0.38, u + 0.52, PLANK, 'dl' if place is star else 'dr')      # wedges
    return out


def cowl(x, z, y, tall, r, lod):
    """Ventilator with its mouth turned to the bow."""
    n = 7 if lod == 0 else 5
    line = [(x, y, z), (x, y + tall, z), (x, y + tall + 0.24, z + 0.12), (x, y + tall + 0.30, z + 0.36)] if lod == 0 else [(x, y, z), (x, y + tall + 0.10, z), (x, y + tall + 0.28, z + 0.34)]
    radii = [r, r, 1.25*r, 1.65*r] if lod == 0 else [r, 1.1*r, 1.6*r]
    way = unit(sub(line[-1], line[-2]))
    return cord(line, radii, n, CREAM) + panel(ring(add(line[-1], way, -0.03), way, 1.5*r, n), way, OXIDE)


def casing(lod):
    """Engine casing abaft the hold: bunker lids, skylight, cowls and the cook's chimney."""
    x, z0, z1, y0, y1 = 1.30, -7.60, -2.35, 1.28, 2.42
    if lod == 2:
        return block(-x, x, y0, y1 + 0.06, z0, z1, CREAM, 'du') + block(-x, x, y0, y1 + 0.06, z0, z1, OXIDE, 'lrbfd')
    out = block(-x, x, y0, y1, z0, z1, CREAM, 'du') + block(-x - 0.05, x + 0.05, y1, y1 + 0.06, z0 - 0.05, z1 + 0.05, OXIDE, 'd')
    out += cowl(1.00, -6.55, 2.48, 1.10, 0.15, lod) + cowl(-1.00, -6.40, 2.48, 0.94, 0.15, lod)
    star, port = (lambda u, v, h: (x + h, v, u)), (lambda u, v, h: (-x - h, v, u))
    ridge = 2.98
    for s in (1, -1):                                                                        # skylight
        slope = lambda u, v, h: (s*(0.55*(1 - v) + 0.50*h), 2.66 + 0.32*v + 0.86*h, u)
        out += pane(slope, -7.20, -6.05, 0, 1, 0, OCHRE2 if lod == 0 else GLASS)
        for i in range(3) if lod == 0 else ():
            out += pane(slope, -7.14 + 0.37*i, -6.84 + 0.37*i, 0.12, 0.88, 0.014, GLASS)
    out += block(-0.55, 0.55, 2.48, 2.66, -7.20, -6.05, OCHRE2, 'du')
    for z, way in ((-7.20, REAR), (-6.05, FRONT)):
        out += panel([(-0.55, 2.66, z), (0.55, 2.66, z), (0, ridge, z)], way, OCHRE2)
    if lod:
        for place in (star, port):
            out += pane(place, -6.25, -5.55, 1.42, 2.30, 0.03, OCHRE2) + pane(place, -4.72, -4.42, 1.75, 2.05, 0.03, GLASS)
        return out + rod((-0.95, 2.48, -7.30), (-0.95, 3.75, -7.30), 0.09, 4, IRON)
    for place in (star, port):
        out += plate(place, -6.25, -5.55, 1.42, 2.30, 0, 0.045, OCHRE2) + rod(place(-5.68, 1.90, 0.075), place(-5.86, 1.80, 0.075), 0.018, 3, STEEL)
        for z in (-4.57, -7.02):
            out += porthole(place(z, 1.92, 0), out_of(place), 0.16)
        out += turned(place(-5.35, 2.48, -0.36), UP, ((0, 0.24), (0.05, 0.22)), 7, IRON, (False, True))      # bunker lids
        for z in (-7.50, -6.15, -4.85):                                                      # rail along the top
            out += rod(place(z, 2.46, 0), place(z, 3.12, 0), 0.016, 3, CREAM)
        out += rod(place(-7.50, 3.12, 0), place(-4.85, 3.12, 0), 0.018, 3, CREAM)
    for z in (-3.98, -3.62):                                                                 # ladder up from the side deck
        out += rod((1.62, 1.30, z), (1.37, 2.86, z), 0.020, 3, OCHRE2)
    for i in range(4):
        out += rod((1.575 - 0.048*i, 1.58 + 0.30*i, -3.98), (1.575 - 0.048*i, 1.58 + 0.30*i, -3.62), 0.016, 3, OCHRE2)
    return out + turned((-0.95, 2.48, -7.30), UP, ((0, 0.085), (1.20, 0.085), (1.22, 0.17), (1.38, 0)), 6, IRON)


def wheelhouse(lod):
    """Tongue and groove box the skipper stands in, copper on its roof."""
    x, z0, z1, y0, y1, out = 1.02, -4.40, -2.50, 2.48, 4.60, []
    fore, aft = (lambda u, v, h: (u, v, z1 + h)), (lambda u, v, h: (u, v, z0 - h))
    star, port = (lambda u, v, h: (x + h, v, u)), (lambda u, v, h: (-x - h, v, u))
    lights = ((fore, ((-0.90, -0.34), (-0.27, 0.27), (0.34, 0.90))), (star, ((-3.46, -2.68),)), (port, ((-4.22, -3.50), (-3.40, -2.68))), (aft, ((-0.36, 0.36),)))
    line = ((-1.30, 4.60), (-0.66, 4.75), (0.0, 4.80), (0.66, 4.75), (1.30, 4.60)) if lod == 0 else ((-1.30, 4.60), (0.0, 4.80), (1.30, 4.60))
    out += sheet([[(u, v, z) for z in (-4.72, -2.14)] for u, v in line], UP, COPPER)
    if lod == 2:
        return out + block(-x, x, y0, y1, z0, z1, CREAM, 'du') + pane(fore, -0.90, 0.90, 3.52, 4.32, 0.03, GLASS) + pane(star, -4.22, -2.68, 3.52, 4.32, 0.03, GLASS) + pane(port, -4.22, -2.68, 3.52, 4.32, 0.03, GLASS)
    for z, way in ((-4.72, REAR), (-2.14, FRONT)):
        out += panel([(-1.30, 4.53, z)] + [(u, v, z) for u, v in line] + [(1.30, 4.53, z)], way, VARNISH)
    out += block(-1.30, 1.30, 4.53, 4.60, -4.72, -2.14, VARNISH, 'dubf') + block(-x, x, y0, 3.46, z0, z1, BLUE, 'du')
    if lod:
        out += block(-x, x, 3.46, y1, z0, z1, CREAM, 'du') + pane(star, -4.25, -3.62, 2.52, 4.36, 0.03, VARNISH)
        for place, cuts in lights:
            for a, b in cuts:
                out += pane(place, a, b, 3.52, 4.32, 0.03, GLASS)
        return out + pane(star, -3.18, -3.02, 3.06, 3.22, 0.12, GREENLAMP) + pane(port, -3.18, -3.02, 3.06, 3.22, 0.12, REDLAMP)
    for place, cuts in lights:
        a, b = (-x, x) if place in (fore, aft) else (z0, z1)
        out += wall(place, a, b, 3.46, y1, [(p, q, 3.52, 4.32) for p, q in cuts], CREAM) + run(place, a, b, ((3.40, 0), (3.41, 0.045), (3.49, 0.045), (3.52, -0.06)), VARNISH)
        for p, q in cuts:
            out += recess(place, p, q, 3.52, 4.32, 0, -0.06, VARNISH) + pane(place, p, q, 3.52, 4.32, -0.06, GLASS)
        for i in range(3 if place is not aft else 0):
            u = a + (b - a)*(i + 1)/4
            out += pane(place, u - 0.007, u + 0.007, y0, 3.40, 0.010, TAR)
    for u in (-x, x):
        for z in (z0, z1):
            out += block(u - 0.045, u + 0.045, y0, y1, z - 0.045, z + 0.045, VARNISH, 'du')
    out += plate(star, -4.25, -3.62, 2.52, 4.36, 0, 0.035, VARNISH) + pane(star, -4.13, -3.74, 3.50, 4.20, 0.045, GLASS) + rod(star(-3.70, 3.30, 0.07), star(-3.82, 3.30, 0.07), 0.018, 3, BRASS)
    out += block(x, x + 0.26, 2.48, 2.60, -4.25, -3.62, PLANK, 'dl')                         # step
    for place, key in ((star, GREENLAMP), (port, REDLAMP)):                                  # side lights in their screens
        out += plate(place, -3.42, -2.76, 3.01, 3.27, 0.02, 0.05, BLACK) + plate(place, -3.17, -3.03, 3.06, 3.22, 0.05, 0.17, key)
    return out + turned((0.62, 4.46, -2.28), DOWN, ((0, 0.03), (0.05, 0.09), (0.17, 0.115), (0.23, 0.15)), 7, BRASS)      # bell


def funnel(lod):
    foot, axis = (0, 2.44, -5.30), unit((0, 4.0, -0.36))
    if lod == 2:
        return turned(foot, axis, ((0, 0.54), (2.60, 0.50), (4.00, 0.50)), 5, lambda i, k: BLACK if i else OCHRE, (False, True))
    if lod == 1:
        out = turned(foot, axis, ((0, 0.57), (2.30, 0.50), (2.85, 0.50), (4.00, 0.50), (4.00, 0.42)), 8, lambda i, k: (OCHRE, BLUE, BLACK, BLACK)[i])
        return out + panel(ring(add(foot, axis, 3.96), axis, 0.42, 8), axis, DARK) + rod((0.50, 2.48, -5.00), (0.46, 5.86, -5.12), 0.06, 4, BRASS)
    out = turned(foot, axis, ((0, 0.62), (0.09, 0.61), (0.13, 0.53), (2.30, 0.50), (2.85, 0.50), (3.84, 0.49), (3.87, 0.55), (4.02, 0.55), (4.02, 0.45), (3.45, 0.43)), 12,
                 lambda i, k: (BLACK, BLACK, OCHRE, BLUE, BLACK, STEEL, STEEL, STEEL, DARK)[i], (False, True))
    for x, z in ((1.12, -4.62), (-1.12, -4.62), (0.0, -7.55)):                                # stays
        out += rod(add(foot, axis, 3.55), (x, 2.48, z), 0.011, 3, STEEL)
    # whistle on its own steam pipe, brass that somebody polishes; the waste pipe behind has gone green
    top = (0.46, 5.30, -5.12)
    out += rod((0.52, 2.48, -5.00), top, 0.028, 5, BRASS) + turned(top, UP, ((0, 0.070), (0.10, 0.070), (0.13, 0.025), (0.18, 0.085), (0.46, 0.085), (0.54, 0)), 7, BRASS)
    for y in (3.60, 4.90):
        out += rod((0.49, y, -5.06), (0.30, y, -5.36), 0.016, 3, BRASS)
    return out + rod((-0.20, 2.48, -5.98), (-0.20, 6.10, -6.30), 0.055, 6, COPPER, (False, True)) + ribbon((0.46, 5.36, -5.05), (0.40, 4.80, -4.60), 0.014, ROPE)


HEEL, TIP = (0.0, 2.62, 6.12), (0.95, 7.62, -1.10)


def rig(lod):
    """Mast in its tabernacle, one derrick topped up over the hold, a gaff, and the wires that hold the lot."""
    head = (0, 11.10, 6.22)
    if lod == 2:
        out = rod((0, 1.50, 6.35), head, 0.12, 3, OCHRE) + rod(HEEL, TIP, 0.10, 3, OCHRE) + ribbon((0, 10.35, 6.20), TIP, 0.05, IRON) + ribbon((0, 10.20, 6.25), (0, 3.02, 9.95), 0.05, IRON)
        return out + ribbon(TIP, (0.95, 3.70, -1.10), 0.07, IRON) + ribbon((0, 9.75, 6.25), (2.30, 2.30, 6.10), 0.05, IRON)
    n = (8, 5)[lod]
    out = cord([(0, 1.45, 6.35), (0, 7.20, 6.30), head], [0.155, 0.130, 0.075], n, lambda i, k: BLACK if i else OCHRE)
    out += cord([HEEL, mix(HEEL, TIP, 0.45), TIP], [0.075, 0.115, 0.065], (7, 4)[lod], OCHRE, (False, lod == 0))
    out += rod((0, 7.55, 6.22), (0, 8.95, 3.95), 0.055, (5, 3)[lod], VARNISH)
    feet = [(s, rib(RAIL, where(z, RAIL), s, 0.02, -0.05)) for s in (1, -1) for z in (5.45, 6.35, 7.25)]
    if lod:
        for p, q in ((TIP, (0, 10.35, 6.20)), ((0, 10.20, 6.25), (0, 3.02, 9.95)), (TIP, (0.95, 4.10, -1.10)), ((0.06, 2.90, 5.95), add(TIP, UP, 0.14)), *(((0, 9.75, 6.25), q) for s, q in feet)):
            out += ribbon(p, q, 0.035, IRON)
        return out + block(0.86, 1.04, 3.62, 4.12, -1.16, -1.04, OCHRE2) + turned((0, 8.60, 6.56), UP, ((0, 0.10), (0.24, 0.10)), 4, LAMP, (False, True))
    out += turned(head, UP, ((0, 0.10), (0.08, 0.10), (0.14, 0)), 6, CREAM)
    for y, r in ((3.05, 0.170), (7.45, 0.150), (9.70, 0.115)):
        out += turned((0, y, 6.35 - 0.0117*(y - 1.45)), UP, ((0, r), (0.08, r)), n, IRON)
    y0 = deck(6.35)
    for x in (-0.24, 0.17):                                                                  # cheeks of the tabernacle
        out += block(x, x + 0.07, y0 - 0.02, 2.50, 6.12, 6.58, BLACK, 'd')
    out += block(-0.07, 0.07, 2.50, 2.74, 6.06, 6.22, IRON, 'd')
    out += rod((0, 10.35, 6.20), add(TIP, UP, 0.06), 0.014, 3, IRON) + rod((0, 10.20, 6.25), (0, 3.02, 9.95), 0.016, 3, IRON) + rod((0.06, 2.90, 5.95), add(TIP, UP, 0.15), 0.012, 3, ROPE2)
    out += rod((0.06, 2.90, 5.95), (0.06, 2.24, 5.26), 0.012, 3, ROPE2)
    for s, q in feet:
        out += rod((0, 9.75, 6.25), q, 0.013, 3, IRON) + turned(q, sub((0, 9.75, 6.25), q), ((0, 0.045), (0.34, 0.030)), 4, STEEL)
    for i in range(3, 9):                                                                    # ratlines, as far up as anybody goes
        for a, b in (feet[0:3:2], feet[3:6:2]):
            t = 0.045*i + 0.03
            out += ribbon(mix(a[1], (0, 9.75, 6.25), t), mix(b[1], (0, 9.75, 6.25), t), 0.026, ROPE2)
    # head block, falls, the lower block with its weight, and the hook
    x, y, z = TIP
    out += block(x - 0.05, x + 0.05, y - 0.34, y - 0.06, z - 0.11, z + 0.11, VARNISH)
    for d in (-0.05, 0.05):
        out += rod((x, y - 0.30, z + d), (x, 4.12, z + d), 0.011, 3, ROPE2)
    out += slab([(-0.11, 4.12), (0.11, 4.12), (0.13, 3.96), (0.07, 3.82), (-0.07, 3.82), (-0.13, 3.96)], lambda u, v, h: (x + h, v, z + u), -0.055, 0.055, OCHRE, BLACK, True)
    out += cord([(x, 3.84, z), (x, 3.72, z), (x, 3.62, z + 0.07), (x, 3.52, z), (x, 3.57, z - 0.10), (x, 3.67, z - 0.12)], [0.026, 0.026, 0.032, 0.034, 0.026, 0.010], 4, STEEL)
    return out + turned((0, 8.60, 6.56), UP, ((0, 0.06), (0.05, 0.10), (0.20, 0.10), (0.28, 0.03)), 6, lambda i, k: LAMP if i == 1 else BLACK)


def gearwheel(place, r, teeth, h0, h1, key, edge, base=True):
    """Cast wheel with coarse pointed teeth."""
    return slab([(q*cos(tau*(i + d)/teeth), q*sin(tau*(i + d)/teeth)) for i in range(teeth) for d, q in ((0, r), (0.5, 0.85*r))], place, h0, h1, key, edge, base)


def deckwinch(lod):
    """Forward steam winch between the mast and the hatch."""
    z, y = 5.24, deck(5.24)
    out = block(-0.80, 0.80, y - 0.06, y + 0.10, z - 0.42, z + 0.40, BLACK, 'd')
    if lod:
        for x in (-0.56, 0.51):
            out += block(x, x + 0.05, y + 0.10, y + 0.72, z - 0.22, z + 0.22, BLUE, 'd')
        return out + turned((-0.90, y + 0.56, z), RIGHT, ((0, 0.24), (1.80, 0.24)), 6, ROPE2, (True, True))
    cheek = ((-0.36, 0.10), (0.36, 0.10), (0.20, 0.62), (0.0, 0.76), (-0.20, 0.62))
    for x in (-0.56, 0.51):
        out += slab(cheek, lambda u, v, h: (x + h, y + v, z + u), 0, 0.05, BLUE, BLUE2, True)
    out += turned((-0.50, y + 0.56, z), RIGHT, ((0, 0.30), (0.05, 0.30), (0.05, 0.21), (0.95, 0.22), (0.95, 0.30), (1.0, 0.30)), 10, lambda i, k: (ROPE if k % 2 else ROPE2) if i == 2 else OXIDE)
    for s in (1, -1):                                                                        # warping heads
        out += turned((s*0.70, y + 0.56, z), (s, 0, 0), ((0, 0.16), (0.12, 0.10), (0.26, 0.17)), 7, STEEL, (False, True))
        out += turned((s*0.30, y + 0.24, z + 0.36), (0, 0.20, -1), ((0, 0.11), (0.52, 0.11)), 7, OXIDE, (True, True))
        out += rod((s*0.42, y + 0.10, z - 0.34), (s*0.42, y + 0.92, z - 0.52), 0.016, 4, STEEL) + turned((s*0.42, y + 0.90, z - 0.515), UP, ((0, 0.034), (0.07, 0)), 4, OXIDE)
    out += rod((-0.72, y + 0.56, z), (0.72, y + 0.56, z), 0.055, 5, STEEL)
    return out + gearwheel(lambda u, v, h: (0.60 + h, y + 0.56 + v, z + u), 0.37, 10, 0, 0.07, BLUE2, STEEL)


def post(p, tall, r, lod, key=BLACK):
    if lod:
        return turned(p, UP, ((0, r), (tall, 1.2*r)), 4, key, (False, True))
    return turned(p, UP, ((0, r), (0.80*tall, r), (0.94*tall, 1.42*r)), 6, key, (False, True))


def coil(p, r, lod, key=ROPE):
    if lod:
        return turned(p, UP, ((0, r), (0.16, 0.8*r)), 6, key, (False, True))
    return turned(p, UP, ((0, r), (0.07, 1.06*r), (0.15, 0.80*r), (0.08, 0.45*r)), 9, lambda i, k: ROPE2 if (i + k) % 3 == 0 else key)


def ends(lod):
    """What clutters her at bow and stern."""
    out = []
    for s in (1, -1):
        for x, z in ((1.54, 7.16), (1.44, 7.58)) if lod == 0 else ((1.49, 7.37),):
            out += post((s*x, deck(z, x) - 0.02, z), 0.50, 0.10, lod)
        out += post((s*1.10, deck(-8.75, 1.10) - 0.02, -8.75), 0.52, 0.10, lod)
    y = deck(7.62)
    out += block(-0.92, -0.22, y - 0.05, y + 0.62, 7.25, 8.02, OCHRE2, 'd') + coil((0.62, deck(7.55, 0.62), 7.55), 0.34, lod)      # way down to the fo'c'sle
    if lod:
        return out + rod((0.35, y, 6.95), (0.35, y + 1.05, 6.95), 0.07, 4, IRON) + ribbon((0, 2.45, -9.70), (0, 4.10, -9.98), 0.05, VARNISH)
    out += block(-0.97, -0.17, y + 0.62, y + 0.68, 7.20, 8.07, VARNISH, 'd') + turned((0.35, y - 0.02, 6.95), UP, ((0, 0.07), (0.98, 0.07), (1.00, 0.16), (1.14, 0)), 6, IRON)
    for s in (1, -1):                                                                        # hawse pipes
        p, n = rib((EDGE, RAIL, 0.30), 11.35, s, 0, 0.018), outward(11.35, s)
        out += turned(p, n, ((0, 0.15), (0.05, 0.10)), 7, STEEL) + panel(ring(add(p, n, 0.04), n, 0.10, 7), n, DARK)
    # anchor, lashed down on the starboard bow
    a = lambda u, v, h=0.10: (0.60 + 0.45*u + 0.89*v, deck(8.9, 0.6) + h, 8.92 + 0.89*u - 0.45*v)
    out += rod(a(0.42, 0), a(-0.52, 0), 0.032, 4, IRON) + rod(a(0.32, -0.34, 0.12), a(0.32, 0.34, 0.12), 0.024, 4, VARNISH)
    out += cord([a(-0.26, -0.36), a(-0.46, -0.20), a(-0.53, 0), a(-0.46, 0.20), a(-0.26, 0.36)], 0.030, 4, IRON)
    for s in (1, -1):
        out += panel([a(-0.20, s*0.40, 0.12), a(-0.36, s*0.24, 0.12), a(-0.34, s*0.42, 0.12)], UP, IRON)
    out += coil((-0.62, deck(-8.55, 0.62), -8.55), 0.40, 0, ROPE)
    out += rod((0, 2.44, -9.66), (0, 4.10, -9.98), 0.026, 4, VARNISH) + turned((0, 4.08, -9.976), UP, ((0, 0.045), (0.09, 0)), 5, BRASS)
    return out + turned((0, 2.60, -9.46), UP, ((0, 0.06), (0.05, 0.10), (0.22, 0.10), (0.30, 0.02)), 6, lambda i, k: LAMP if i == 1 else BLACK) + rod((0, 1.56, -9.46), (0, 2.62, -9.46), 0.03, 4, IRON)


def tyre(z, s, lod):
    """Fender. Outermost thing on her, so it is what sets the beam."""
    k = where(z, UNDER)
    c, n = rib((WALE, UNDER, 0.78), k, s, 0, 0.185), outward(k, s)
    if lod == 2:
        return panel(ring(add(c, n, 0.10), n, 0.42, 4), n, RUBBER)
    if lod == 1:
        return turned(c, n, ((-0.10, 0.42), (0.10, 0.36)), 6, RUBBER)
    return turned(c, n, ((-0.10, 0.40), (0.03, 0.42), (0.11, 0.35), (0.10, 0.25), (0.0, 0.22)), 8, RUBBER) + rod(rib(RAIL, k, s, 0.03, 0.07), add(c, UP, 0.41), 0.016, 3, ROPE)


def dinghy(lod):
    """Her punt, keel up on two skids over the port side deck."""
    out, loops = [], []
    for z, w, h in ((-7.35, 0.42, 0.42), (-6.60, 0.58, 0.50), (-5.70, 0.57, 0.50), (-4.90, 0.36, 0.46), (-4.35, 0.03, 0.34)) if lod == 0 else ((-7.35, 0.44, 0.42), (-6.0, 0.59, 0.50), (-4.35, 0.03, 0.34)):
        loops.append([(-1.90 + u*w, 2.30 + v*h, z) for u, v in ((-1, 0), (-0.80, 0.62), (0, 1), (0.80, 0.62), (1, 0))])
    if lod == 2:
        return sheet([[p[0], p[2], p[4]] for p in loops], UP, CREAM)
    for p, q in zip(loops, loops[1:]):
        for k in range(4):
            out += panel([p[k], p[k + 1], q[k + 1], q[k]], sub(middle([p[k], p[k + 1], q[k], q[k + 1]]), (-1.90, 2.30, (p[0][2] + q[0][2])/2)), CREAM if k in (1, 2) else BLUE2)
    out += panel(loops[0], REAR, OCHRE)
    for z in (-6.90, -5.10) if lod == 0 else ():
        out += block(-2.46, -1.28, 2.20, 2.30, z - 0.05, z + 0.05, PLANK2)
    return out


def paintstage(lod):
    """A plank on two ropes, two pots and a brush, knocked off for a cup of tea."""
    k = where(-5.60, WALE)
    c, n = rib(WALE, k, 1, 0.02, 0.10), outward(k)
    t = unit(cross(n, UP))
    on = lambda u, v, h: add(add(add(c, t, u), n, v), UP, h)
    if lod:
        return pane(on, -1.15, 1.15, 0, 0.22, 0.05, PLANK)
    out = plate(on, -1.15, 1.15, 0, 0.22, 0, 0.045, PLANK, PLANK2, True)
    for u in (-0.95, 0.95):
        top = rib(RAIL, where(on(u, 0, 0)[2], RAIL), 1, 0.03, 0.06)
        out += rod(on(u, 0.12, 0.04), top, 0.014, 3, ROPE)
    for u, key in ((-0.42, BLUE2), (-0.18, PRIMER)):
        out += turned(on(u, 0.11, 0.045), UP, ((0, 0.075), (0.17, 0.085)), 6, ZINC) + panel(ring(on(u, 0.11, 0.195), UP, 0.080, 6), UP, key)
    return out + rod(on(0.10, 0.10, 0.060), on(0.36, 0.13, 0.060), 0.016, 3, VARNISH)


def puffer(lod):
    out = hull(lod) + hatch(lod) + casing(lod) + wheelhouse(lod) + funnel(lod) + rig(lod) + dinghy(lod)
    for z, s in ((6.90, 1), (3.30, 1), (0.30, 1), (-3.70, 1), (-7.45, 1), (3.30, -1), (-0.90, -1), (-7.00, -1)):
        out += tyre(z, s, lod)
    if lod == 2:
        return out
    out += deckwinch(lod) + ends(lod) + paintstage(lod)                                      # and a lifebuoy on the casing
    return out + turned((1.30, 1.93, -3.30), RIGHT, ((0, 0.31), (0.08, 0.31), (0.08, 0.20), (0, 0.20)) if lod == 0 else ((0.0, 0.31), (0.08, 0.24)), (10, 6)[lod], lambda i, k: OXIDE if k % 5 == 0 else CREAM)


# ----------------------------------------------------------------------------
# doohoose. Pigeon loft on stilts, made out of whatever was going
# ----------------------------------------------------------------------------
PAINT, ACCENT, TRIM, DOOR = ('paint', 'paint'), ('accent', 'paint'), ('trim', 'paint'), ('door', 'paint')
FELT, FELT2, BARE, BARE2, WIRE = (0x2C3033, 'roof'), (0x3B4042, 'roof'), (0xA37F54, 'matte'), (0x85643F, 'matte'), (0xAEB7B4, 'metal')
BRICK, CONCRETE, CHAMOIS, CORN, INSIDE = (0x9A4A34, 'matte'), (0x9B988D, 'stone'), (0xD9B25E, 'matte'), (0xE0B23C, 'matte'), (0x2A211C, 'matte')
FZ, LX = 1.15, 1.80                                                                           # front and back wall planes, side wall planes


def planks(place, edges, v0, v1, keys, seed, lod):
    """Salvaged boards side by side, no two the same width, depth or length."""
    out = []
    for i, (a, b) in enumerate(zip(edges, edges[1:])):
        if lod:
            out += pane(place, a, b, v0, v1, 0.02, keys[i])
            continue
        w = [0.020*sin(2.7*i + 1.9*j + seed) for j in range(4)]
        h, u = 0.016 + 0.010*((3*i*i + i + seed) % 3), (a + b)/2 + 0.012*sin(5.0*i + seed)
        out += slab([(a + 0.005, v0 + w[0]), (b - 0.005, v0 + w[1]), (b - 0.005, v1 + w[2]), (a + 0.005, v1 + w[3])], place, 0, h, keys[i])
        for v in (v0 + 0.11, v1 - 0.11):
            out += pane(place, u - 0.010, u + 0.010, v - 0.010, v + 0.010, h + 0.004, IRON)
    return out


def netting(place, u0, u1, v0, v1, nu, nv, h):
    """Aviary wire, thick enough to see."""
    out = []
    for i in range(nu):
        u = u0 + (u1 - u0)*(i + 0.5)/nu
        out += pane(place, u - 0.005, u + 0.005, v0, v1, h, WIRE)
    for i in range(nv):
        v = v0 + (v1 - v0)*(i + 0.5)/nv
        out += pane(place, u0, u1, v - 0.005, v + 0.005, h + 0.004, WIRE)
    return out


def bars(place, u0, u1, v0, v1, w, h0, h1, key):
    """Four laths nailed round an opening."""
    out = []
    for a, b, c, d in ((u0 - w, u1 + w, v0 - w, v0), (u0 - w, u1 + w, v1, v1 + w), (u0 - w, u0, v0, v1), (u1, u1 + w, v0, v1)):
        out += plate(place, a, b, c, d, h0, h1, key)
    return out


def steps(lod):
    """Steep steps to the side door, with a rail."""
    foot, top, out = (2.105, -0.04), (1.865, 1.46), []
    at = lambda t, z, dx=0.0: (foot[0] + (top[0] - foot[0])*t + dx, foot[1] + (top[1] - foot[1])*t, z)
    if lod == 2:
        return panel([at(0, -0.52), at(0, 0.00), at(1, 0.00), at(1, -0.52)], RIGHT, BARE)
    for z in (-0.53, 0.01):
        out += rod(at(0, z), at(1, z), 0.048, 4, BARE2) if lod == 0 else ribbon(at(0, z), at(1, z), 0.09, BARE2)
    for i in range(5):
        x, y, _ = at(0.18*(i + 1), 0)
        out += block(x - 0.055, x + 0.065, y - 0.020, y + 0.016, -0.50, -0.02, BARE, 'd' if lod else '')
    if lod:
        return out + ribbon((2.12, 0.94, -0.55), (1.86, 2.46, -0.55), 0.04, BARE2)
    for p, q, r in ((at(0.02, -0.56), (2.120, 0.94, -0.56), 0.020), ((1.86, 1.46, -0.56), (1.86, 2.46, -0.56), 0.020), ((2.120, 0.94, -0.56), (1.86, 2.46, -0.56), 0.024)):
        out += rod(p, q, r, 4, ACCENT if r > 0.022 else BARE2)
    return out


def loftroof(lod):
    """Felt on boards: a steep one over the middle, a lean-to either side of it."""
    out = []
    for s in (1, -1):
        high = lambda u, v, h: (s*(0.8164*v + 0.5774*h), 4.98 - 0.5774*v + 0.8164*h, u)
        wing = lambda u, v, h: (s*(1.03 + 0.8683*v + 0.4962*h), 3.957 - 0.4962*v + 0.8683*h, u)
        for place, long, laps in ((high, 1.520, 3), (wing, 1.080, 2)):
            if lod == 2:
                out += pane(place, -1.235, 1.235, 0, long, 0, FELT)
                continue
            out += plate(place, -1.225, 1.225, 0, long, -0.050, 0, FELT, BARE2, True)
            if lod:
                continue
            for i in range(laps):                                                            # each length laps the one below it
                a, b = long*i/laps, long*(i + 1)/laps + 0.015
                out += sheet([[place(u, v, h) for u in (-1.235, 1.235)] for v, h in ((a, 0.004), (b, 0.016), (b, 0.002))], add(out_of(place), sub(place(0, 1, 0), place(0, 0, 0)), 0.3), FELT2 if (i + laps) % 2 else FELT)
            for u in (-0.72, 0.10, 0.80):
                out += plate(place, u - 0.018, u + 0.018, 0.02, long - 0.02, 0.012, 0.034, BARE2)
        if lod == 0:                                                                         # a brick that is only there for now, and a patch
            out += plate(wing, -0.42 - 0.30*s, -0.20 - 0.30*s, 0.50, 0.61, 0.014, 0.085, BRICK) + pane(high, 0.28, 0.66, 0.46, 0.92, 0.026, TAR)
        for z, way in ((1.205, 1), (-1.205, -1)) if lod < 2 else ():                         # barge boards
            edge = lambda u, v, h: (s*u, v, z + way*h)
            shape = [(0, 4.985), (1.255, 4.098), (1.255, 3.975), (0, 4.862)]
            out += slab(shape, edge, 0, 0.030, TRIM) if lod == 0 else panel([edge(u, v, 0.03) for u, v in shape], (0, 0, way), TRIM)
    if lod == 0:
        out += run(lambda u, v, h: (h, v, u), -1.24, 1.24, ((4.93, 0.10), (5.01, 0.035), (5.01, -0.035), (4.93, -0.10)), ZINC)
    return out


def whirligig(lod):
    """Bicycle wheel on a broom handle, tin vanes wired between the spokes."""
    c = (0, 5.42, 0.86)
    if lod == 2:
        return ribbon((0, 4.95, 0.86), c, 0.04, BARE2) + panel(ring(c, FRONT, 0.30, 6), FRONT, ACCENT)
    n = (12, 8)[lod]
    out = rod((0, 4.90, 0.80), (0, 5.44, 0.80), 0.022, (5, 3)[lod], BARE2)
    rim = ring(c, FRONT, 0.30, n)
    out += cord(rim, 0.016, 3, STEEL, shut=True) if lod == 0 else turned(add(c, REAR, 0.01), FRONT, ((0, 0.31), (0.02, 0.27)), n, STEEL)
    for k in range(0, n, 2 if lod == 0 else 4):
        p, q = add(c, sub(rim[k], c), 0.90), add(c, sub(rim[(k + 1) % n], c), 0.62)
        out += panel([c, p, add(q, FRONT, 0.06)], FRONT, (PAINT, TRIM, DOOR)[(k//2) % 3])
    return out + (turned(add(c, REAR, 0.06), FRONT, ((0, 0.030), (0.09, 0.022)), 5, IRON, (False, True)) if lod == 0 else [])


def doohoose(lod):
    front, back = (lambda u, v, h: (u, v, FZ + h)), (lambda u, v, h: (u, v, -FZ - h))
    right, left = (lambda u, v, h: (LX + h, v, u)), (lambda u, v, h: (-LX - h, v, u))
    out = loftroof(lod) + steps(lod) + whirligig(lod)
    # landing shelf. Its top is y 2.480 at every distance and nothing stands on it
    if lod == 0:
        for z0, z1, key in ((1.200, 1.386, TRIM), (1.391, 1.578, TRIM), (1.583, 1.770, PAINT)):
            out += block(-1.55, 1.55, 2.430, 2.480, z0, z1, key)
    else:
        out += block(-1.55, 1.55, 2.430, 2.480, 1.200, 1.770, TRIM, 'b')
    # hatch: hole, inside, and the floor running straight in off the shelf
    if lod == 2:
        for a, b, v0, v1, key in ((-LX, -0.60, 1.30, 2.44, PAINT), (-0.60, 0.60, 1.30, 2.44, ACCENT), (0.60, LX, 1.30, 2.44, DOOR), (-LX, LX, 2.44, 3.50, PAINT), (-1.06, 1.06, 3.50, 4.20, TRIM)):
            out += pane(front, a, b, v0, v1, 0.02, key)
        out += pane(front, -0.86, 0.86, 2.48, 3.50, 0.04, INSIDE) + panel([front(u, v, 0.02) for u, v in ((-1.06, 4.20), (1.06, 4.20), (0, 4.93))], FRONT, TRIM)
        out += pane(front, 1.16, 1.70, 2.64, 3.36, 0.05, INSIDE) + pane(front, -1.70, -1.16, 2.64, 3.36, 0.05, INSIDE)
        out += pane(back, -LX, LX, 1.30, 3.50, 0.02, PAINT) + pane(back, -1.06, 1.06, 3.50, 4.20, 0.02, ACCENT) + panel([back(u, v, 0.02) for u, v in ((-1.06, 4.20), (1.06, 4.20), (0, 4.93))], REAR, ACCENT)
        out += pane(right, -FZ, FZ, 1.30, 3.50, 0.02, PAINT) + pane(right, -0.58, 0.06, 1.42, 3.06, 0.04, DOOR) + pane(left, -FZ, FZ, 1.30, 3.50, 0.02, ACCENT)
        out += block(-2.165, -LX, 1.95, 3.05, -0.62, 0.62, WIRE, 'rd') + block(-1.86, 1.86, 1.26, 1.30, -1.19, 1.19, BARE2, 'u')
        for s in (1, -1):
            out += panel([(s*1.06, y, z) for y, z in ((3.86, -FZ), (3.86, FZ), (4.20, FZ), (4.20, -FZ))], (s, 0, 0), PAINT)
            for place, way in ((front, FRONT), (back, REAR)):
                out += panel([place(s*1.06, 3.50, 0.02), place(s*1.80, 3.50, 0.02), place(s*1.06, 3.89, 0.02)], way, PAINT)
        for x in (-1.66, 1.66):
            for z in (-1.02, 1.02):
                out += rod((x, -0.12, z), (x, 1.28, z), 0.08, 3, BARE2)
        return out
    o = -0.95
    for pts, way in (([(-0.86, 2.478, 0.05), (0.86, 2.478, 0.05), (0.86, 2.478, o), (-0.86, 2.478, o)], UP), ([(-0.86, 3.50, 0), (0.86, 3.50, 0), (0.86, 3.50, o), (-0.86, 3.50, o)], DOWN),
                     ([(-0.86, 2.478, 0), (-0.86, 3.50, 0), (-0.86, 3.50, o), (-0.86, 2.478, o)], RIGHT), ([(0.86, 2.478, 0), (0.86, 3.50, 0), (0.86, 3.50, o), (0.86, 2.478, o)], LEFT)):
        out += panel([front(*p) for p in pts], way, BARE2 if way == UP else INSIDE)
    out += pane(front, -0.86, 0.86, 2.478, 3.50, o, INSIDE)
    for u in (-0.86, -0.43, 0.0, 0.43, 0.86) if lod == 0 else (-0.43, 0.0, 0.43):            # nest boxes across the back
        out += block(u - 0.012, u + 0.012, 2.48, 3.48, FZ + o, FZ + o + 0.24, BARE, 'dub') if lod == 0 else pane(front, u - 0.015, u + 0.015, 2.48, 3.48, o + 0.03, BARE)
    for v in (2.80, 3.14):
        out += block(-0.86, 0.86, v - 0.012, v + 0.012, FZ + o, FZ + o + 0.24, BARE, 'lrb') if lod == 0 else pane(front, -0.86, 0.86, v - 0.015, v + 0.015, o + 0.03, BARE)
    # the walls, with something dark behind so the gaps between boards read as gaps
    if lod == 0:
        out += pane(front, -LX, LX, 1.29, 2.42, -0.012, INSIDE) + pane(back, -LX, LX, 1.29, 3.46, -0.012, INSIDE) + pane(right, -FZ, FZ, 1.29, 3.46, -0.012, INSIDE)
    keys = (PAINT, TRIM, ACCENT, PAINT, BARE, DOOR, PAINT, ACCENT, TRIM, PAINT, OXIDE)
    out += planks(front, (-1.80, -1.47, -1.16, -0.80, -0.49, -0.12, 0.20, 0.55, 0.88, 1.20, 1.50, 1.80), 1.29, 2.42, keys, 1, lod)
    out += planks(back, (-1.80, -1.45, -1.09), 1.29, 3.48, (ACCENT, PAINT), 2, lod) + planks(back, (-0.33, 0.02, 0.36, 0.74, 1.12, 1.46, 1.80), 1.29, 3.48, (PAINT, TRIM, PAINT, OLDBLUE, ACCENT, PAINT), 5, lod)
    out += planks(right, (-1.15, -0.87, -0.59), 1.29, 3.48, (TRIM, PAINT), 3, lod) + planks(right, (0.07, 0.36, 0.66, 0.92, 1.15), 1.29, 3.48, (PAINT, BARE, PAINT, ACCENT), 4, lod)
    out += planks(right, (-0.59, 0.07), 3.08, 3.48, (OLDBLUE,), 0, lod)
    across = lambda u, v, h: (v, u, FZ + h)
    out += planks(across, (3.51, 3.75, 3.98, 4.20), -1.05, 1.05, (PAINT, TRIM, ACCENT), 2, lod)
    n = 24 if lod == 0 else 1                                                                # a sheet of wriggly tin for the fourth side
    out += sheet([[left(-FZ + 2*FZ*i/n, y, 0.034*(i % 2)) for i in range(n + 1)] for y in (1.27, 3.49)], LEFT, ACCENT)
    for place, way in ((front, FRONT), (back, REAR)):
        out += panel([place(-1.06, 4.20, 0.012), place(1.06, 4.20, 0.012), place(0, 4.93, 0.012)], way, TRIM if place is front else PAINT)
        for s in (1, -1):
            out += panel([place(s*1.06, 3.46, 0.012), place(s*1.80, 3.46, 0.012), place(s*1.06, 3.89, 0.012)], way, PAINT)
    out += pane(back, -1.06, 1.06, 3.46, 4.20, 0.012, ACCENT)
    for s in (1, -1):
        out += panel([(s*1.06, y, z) for y, z in ((3.86, -FZ), (3.86, FZ), (4.20, FZ), (4.20, -FZ))], (s, 0, 0), PAINT)
        out += pane(front, *sorted((s*0.86, s*1.06)), 2.42, 3.51, 0.022, PAINT)              # either side of the hatch
        a, b = sorted((s*1.16, s*1.70))                                                      # wired window in each wing
        out += wall(front, *sorted((s*1.06, s*1.80)), 2.42, 3.46, [(a, b, 2.64, 3.32)], ACCENT if s > 0 else TRIM) + pane(front, a, b, 2.64, 3.32, -0.12, INSIDE)
        if lod == 0:
            out += recess(front, a, b, 2.64, 3.32, 0, -0.12, BARE2) + bars(front, a, b, 2.64, 3.32, 0.055, 0, 0.030, TRIM if s > 0 else PAINT)
        out += netting(front, a, b, 2.64, 3.32, (6, 3)[lod], (7, 3)[lod], 0.006)
    # drop door hauled up out of the way in its runners
    out += plate(front, -0.92, 0.92, 3.56, 4.24, 0.045, 0.070, DOOR) if lod == 0 else pane(front, -0.92, 0.92, 3.56, 4.24, 0.07, DOOR)
    if lod == 0:
        for i in range(4):
            out += plate(front, -0.88, 0.88, 3.62 + 0.155*i, 3.70 + 0.155*i, 0.070, 0.084, DOOR)
        out += plate(front, -0.16, 0.16, 3.585, 3.605, 0.070, 0.095, BRASS)
        for s in (1, -1):
            out += plate(front, *sorted((s*0.93, s*0.995)), 2.485, 4.26, 0.022, 0.080, BARE2) + ribbon(front(s*0.55, 4.24, 0.07), front(s*0.55, 4.40, 0.07), 0.014, ROPE)
            out += turned(front(s*0.55, 4.40, 0.012), FRONT, ((0, 0.050), (0.05, 0.050)), 7, IRON, (False, True))
            for u in (0.62, 1.36):                                                           # brackets under the shelf
                out += slab([(1.19, 2.43), (1.70, 2.43), (1.19, 1.98)], lambda p, q, h: (s*u + h, q, p), -0.024, 0.024, BARE2, BARE2, True)
        out += turned(front(0, 4.50, 0.012), FRONT, ((0, 0.135), (0.03, 0.105)), 8, DOOR) + panel(ring(front(0, 4.50, 0.026), FRONT, 0.105, 8), FRONT, INSIDE)
    # door at the head of the steps, ledged and braced
    out += plate(right, -0.58, 0.06, 1.42, 3.06, 0, 0.030, DOOR) if lod == 0 else pane(right, -0.58, 0.06, 1.42, 3.06, 0.03, DOOR)
    if lod == 0:
        for v in (1.62, 2.72):
            out += plate(right, -0.56, 0.04, v, v + 0.10, 0.030, 0.052, TRIM)
        out += slab([(-0.55, 1.73), (-0.44, 1.73), (0.03, 2.71), (-0.08, 2.71)], right, 0.030, 0.050, TRIM) + rod(right(-0.50, 2.28, 0.05), right(-0.50, 2.42, 0.05), 0.014, 4, IRON)
        for v in (1.67, 2.77):
            out += pane(right, -0.20, 0.05, v - 0.012, v + 0.012, 0.058, IRON)
    # sunning cage on the tin side, all old wire
    cage = lambda u, v, h: (-2.150 - h, v, u)
    out += block(-2.165, -LX, 1.95, 1.99, -0.62, 0.62, BARE2, 'r') + block(-2.165, -LX, 3.03, 3.06, -0.64, 0.64, BARE, 'r')
    for z in (-0.605, 0.605) + ((0.0,) if lod == 0 else ()):
        out += block(-2.165, -2.135, 1.99, 3.03, z - 0.015, z + 0.015, BARE, 'du')
    out += netting(cage, -0.60, 0.60, 1.99, 3.03, (11, 4)[lod], (9, 3)[lod], 0.018)
    for z, way in ((0.605, 1), (-0.605, -1)):
        out += netting(lambda u, v, h: (u, v, z + way*h), -2.14, -LX, 1.99, 3.03, (3, 1)[lod], (9, 3)[lod], 0.0)
    # stilts
    out += block(-1.86, 1.86, 1.25, 1.29, -1.19, 1.19, BARE2)
    for x in (-1.66, 0.0, 1.66):
        for z in (-1.02, 1.02):
            out += block(x - 0.055, x + 0.055, -0.14, 1.25, z - 0.055, z + 0.055, BARE if (x > 0) == (z > 0) else BARE2, 'du')
            if lod == 0:
                out += block(x - 0.15, x + 0.15, -0.14, 0.11, z - 0.13, z + 0.13, CONCRETE, 'd') + block(x - 0.040, x + 0.040, 1.14, 1.25, min(z, 0) - 0.0, max(z, 0), BARE2, 'ubf')
    wires = [((x0, 0.16, z), (x1, 1.20, z)) for z in (-1.08, 1.08) for x0, x1 in ((-1.66, 0.0), (1.66, 0.0))] + [((x, 0.16, z0), (x, 1.20, -z0)) for x in (-1.72, 1.72) for z0 in (1.02, -1.02)]
    for i, (p, q) in enumerate(wires):
        out += rod(p, q, 0.034, 4, OLDBLUE if i % 3 == 1 else BARE2) if lod == 0 else ribbon(p, q, 0.06, BARE2)
    # corn tin, a sack to fill it from
    k = (10, 6)[lod]
    out += turned((1.18, -0.02, 0.42), UP, ((0, 0.215), (0.30, 0.232), (0.32, 0.244), (0.34, 0.234), (0.60, 0.250)) if lod == 0 else ((0, 0.215), (0.60, 0.250)), k, ZINC)
    out += turned((1.18, 0.57, 0.42), UP, ((0, 0.264), (0.05, 0.264), (0.10, 0.060)) if lod == 0 else ((0, 0.264), (0.09, 0.10)), k, ACCENT, (False, True))
    loops = [[(0.66 + r*cos(tau*i/6), y, 0.62 + 0.8*r*sin(tau*i/6)) for i in range(6)] for y, r in ((-0.02, 0.17), (0.18, 0.21), (0.40, 0.17), (0.50, 0.20))]
    out += loft(loops if lod == 0 else loops[::3], ROPE2) + panel([add(p, DOWN, 0.05) for p in loops[-1]], UP, CORN)
    # blank street sign over a hole in the front. Black line, white ground
    out += plate(front, -1.42, -0.54, 1.66, 1.90, 0.030, 0.046, (0xEDE9DC, 'sign'), IRON) if lod == 0 else pane(front, -1.42, -0.54, 1.66, 1.90, 0.046, (0xEDE9DC, 'sign'))
    if lod:
        return out + turned(back(0.72, 2.56, 0.02), REAR, ((0, 0.32), (0.02, 0.31)), 6, ZINC, (False, True))
    for u0, u1, v0, v1 in ((-1.405, -0.555, 1.672, 1.682), (-1.405, -0.555, 1.878, 1.888), (-1.405, -1.395, 1.682, 1.878), (-0.565, -0.555, 1.682, 1.878)):
        out += pane(front, u0, u1, v0, v1, 0.052, TAR)
    out += turned(back(0.72, 2.56, 0.040), REAR, ((0, 0.320), (0.016, 0.320)), 14, ZINC, (False, True))      # a road sign, face to the wall
    for v in (2.40, 2.70):
        out += plate(back, 0.44, 1.00, v - 0.025, v + 0.025, 0.056, 0.080, STEEL)
    for u in (0.62, 0.82):
        out += pane(back, u - 0.012, u + 0.012, 2.36, 2.76, 0.088, IRON)
    # somebody's old room door does for part of the back
    out += plate(back, -1.08, -0.34, 1.30, 3.36, 0, 0.030, DOOR) + planks(back, (-1.09, -0.33), 3.37, 3.48, (BARE,), 1, 0) + turned(back(-0.42, 2.26, 0.030), REAR, ((0, 0.018), (0.035, 0.038), (0.06, 0)), 6, BRASS)
    for u0, u1 in ((-1.00, -0.75), (-0.67, -0.42)):
        for v0, v1 in ((1.44, 2.12), (2.36, 3.22)):
            out += plate(back, u0, u1, v0, v1, 0.030, 0.046, TRIM)
    # the chamois on its nail, and a pail
    line = lambda v, d: [right(0.44 + 0.10*j, v - 0.03*(j % 2), 0.055 + d*(1 + (j % 2))) for j in range(4)]
    out += sheet([[right(0.59 + 0.02*j, 2.26, 0.06) for j in range(4)], line(2.04, 0.012), line(1.80, 0.020)], RIGHT, CHAMOIS) + turned(right(0.62, 2.27, 0.03), RIGHT, ((0, 0.012), (0.06, 0)), 4, IRON)
    return out + turned((1.22, -0.02, -0.52), UP, ((0, 0.12), (0.28, 0.155), (0.27, 0.140), (0.06, 0.115)), 8, lambda i, j: ZINC if i < 2 else STEEL, (False, True))


# ----------------------------------------------------------------------------
# swivel. Dockside steam winch on a turntable
# ----------------------------------------------------------------------------
SEA, SEA2, GREASE, ORANGE = (0x2E6E6A, 'paint'), (0x245753, 'paint'), (0x2B2521, 'matte'), (0xDF692B, 'paint')
AXLE, SPUR = (1.02, 0.0), (0.67, 0.4175)                                                      # (y, z) of the barrel shaft and of the pinion shaft in front


def barrel(x, coils, lod):
    """Rope barrel 0.74 long, x is its -X end. coils is how many turns are still on it."""
    p = (x, AXLE[0], AXLE[1])
    if lod:
        return turned(p, RIGHT, ((0, 0.36), (0.045, 0.36), (0.045, 0.24), (0.695, 0.24), (0.695, 0.36), (0.74, 0.36)), 6, lambda i, k: (SEA, SEA, ROPE, SEA, SEA)[i], (True, True))
    rows, tones = [(0, 0.355), (0.045, 0.365), (0.045, 0.205)], [SEA, SEA2]
    for i in range(coils):
        rows += [(0.112 + 0.130*i, 0.272), (0.175 + 0.130*i, 0.225)]
        tones += [ROPE, ROPE2]
    rows += [(0.695, 0.205), (0.695, 0.365), (0.74, 0.355)]
    tones += [STEEL, SEA2, SEA]
    return turned(p, RIGHT, rows, 9, lambda i, k: tones[i], (True, True))


def swivel(lod):
    y, z = AXLE
    if lod == 2:
        out = turned((0, -0.02, 0), UP, ((0, 0.70), (0.46, 0.55)), 5, SEA2) + block(-1.08, 1.08, 0.44, 0.52, -0.50, 0.50, SEA)
        out += turned((-0.92, y, z), RIGHT, ((0, 0.33), (1.84, 0.33)), 5, ROPE2, (True, True))
        for x in (-1.04, 1.04):
            out += panel([(x, 0.50, -0.46), (x, 0.50, 0.46), (x, 1.12, 0.10), (x, 1.12, -0.10)], (x, 0, 0), SEA)
        out += panel([(1.20, SPUR[0] + 0.27*sin(t), SPUR[1] + 0.27*cos(t)) for t in (0.8, 2.37, 3.94, 5.51)], RIGHT, OXIDE)
        return out + sheet([[(u, y + 0.53*sin(t), z + 0.53*cos(t)) for u in (-0.16, 0.04)] for t in (-0.1, 1.0, 2.1, 3.2)], UP, ORANGE)
    n = (12, 8)[lod]
    rows = ((0, 0.70), (0.07, 0.70), (0.12, 0.60), (0.30, 0.47), (0.34, 0.60), (0.46, 0.60)) if lod == 0 else ((0, 0.70), (0.12, 0.62), (0.46, 0.56))
    out = turned((0, -0.02, 0), UP, rows, n, lambda i, k: SEA if i % 2 else SEA2) + block(-1.08, 1.08, 0.44, 0.51, -0.50, 0.50, SEA2, 'd' if lod else '')
    out += barrel(-0.92, 4, lod) + barrel(0.17, 2, lod)
    for s in (1, -1):                                                                        # end frames, open between the legs
        side = lambda u, v, h: (s*(1.00 + h), v, u)
        for t in (1, -1):
            leg = [(t*0.46, 0.50), (t*0.31, 0.50), (t*0.03, 0.97), (t*0.15, 1.05)]
            out += slab(leg, side, 0, 0.07, SEA, SEA2, True) if lod == 0 else panel([side(u, v, 0.07) for u, v in leg], (s, 0, 0), SEA)
        if lod == 0:
            out += block(*sorted((s*1.00, s*1.07)), 0.51, 0.58, -0.48, 0.48, SEA2, 'd') + turned((s*0.98, y, z), (s, 0, 0), ((0, 0.13), (0.11, 0.125)), 9, SEA, (True, True))
            out += turned((s*1.09, y, z), (s, 0, 0), ((0, 0.110), (0.06, 0.185), (0.15, 0.115), (0.26, 0.200)), 9, lambda i, k: STEEL, (False, True))
            out += panel([side(-0.03, 0.94, 0.074), side(0.05, 0.93, 0.074), side(0.015, 0.70, 0.074)], (s, 0, 0), GREASE)
        else:
            out += turned((s*1.07, y, z), (s, 0, 0), ((0, 0.12), (0.28, 0.20)), 6, STEEL, (False, True))
    # clutch guard over the top of the wheel, off something else and still its old colour
    m = 8 if lod == 0 else 4
    arc = [pi*(-4 + 190*i/m)/180 for i in range(m + 1)]
    hoop = lambda x, r: [(x, y + r*sin(t), z + r*cos(t)) for t in arc]
    for p, q, t in zip(range(m), range(1, m + 1), arc):
        w = (0, sin(t + 0.2), cos(t + 0.2))
        out += panel([hoop(-0.16, 0.53)[p], hoop(-0.16, 0.53)[q], hoop(0.04, 0.53)[q], hoop(0.04, 0.53)[p]], w, ORANGE)
        for x, way in ((-0.16, LEFT), (0.04, RIGHT)):
            out += panel([hoop(x, 0.53)[p], hoop(x, 0.53)[q], hoop(x, 0.38)[q], hoop(x, 0.38)[p]], way, ORANGE)
    wheel = lambda u, v, h: (1.20 + h, SPUR[0] + v, SPUR[1] + u)
    if lod:
        out += turned(wheel(0, 0, 0), RIGHT, ((0, 0.27), (0.03, 0.22)), 6, OXIDE) + rod((0.0, *SPUR), (1.21, *SPUR), 0.03, 3, STEEL)
        for x in (-0.40, 0.40):
            out += turned((x, 0.66, -0.715), FRONT, ((0, 0.14), (0.42, 0.14)), 5, SEA, (True, False))
        for i in range(3):
            out += ribbon((-0.60 + 0.10*i, 0.50, 0.46), (-0.60 + 0.10*i, 1.56 + 0.03*i, 0.60), 0.035, STEEL)
        return out
    out += gearwheel(lambda u, v, h: (h, y + v, z + u), 0.46, 16, -0.105, -0.020, SEA2, STEEL) + turned((-0.15, y, z), RIGHT, ((0, 0.12), (0.19, 0.12)), 8, GREASE)
    out += gearwheel(lambda u, v, h: (h, SPUR[0] + v, SPUR[1] + u), 0.145, 8, -0.115, -0.010, STEEL, STEEL)
    out += rod((-0.16, *SPUR), (1.22, *SPUR), 0.034, 5, STEEL) + rod((-1.10, y, z), (1.10, y, z), 0.060, 6, STEEL)
    # hand wheel on the end of the pinion shaft
    out += cord([wheel(0.255*cos(tau*i/12), 0.255*sin(tau*i/12), 0) for i in range(12)], 0.022, 3, OXIDE, shut=True) + turned(wheel(0, 0, -0.03), RIGHT, ((0, 0.055), (0.07, 0.045)), 6, OXIDE, (False, True))
    for i in range(4):
        out += rod(wheel(0, 0, 0), wheel(0.25*cos(tau*i/4 + 0.4), 0.25*sin(tau*i/4 + 0.4), 0), 0.015, 3, OXIDE)
    for x in (-0.40, 0.40):                                                                  # cylinders low at the back, rods running forward under the barrels
        out += turned((x, 0.655, -0.725), FRONT, ((0, 0.145), (0.07, 0.145), (0.07, 0.122), (0.37, 0.122), (0.43, 0.145)), 8, lambda i, k: (SEA2, SEA2, SEA, SEA2)[i], (True, True))
        out += rod((x, 0.64, -0.30), (x, 0.60, 0.38), 0.022, 4, STEEL) + turned((x - 0.03, *SPUR), RIGHT, ((0, 0.095), (0.06, 0.095)), 7, GREASE, (True, True))
    for i in range(3):                                                                       # levers in their quadrant
        x, top = -0.60 + 0.10*i, (-0.60 + 0.10*i, 1.53 + 0.02*i - 0.05*(i == 1), 0.60 - 0.10*(i == 1))
        out += rod((x, 0.50, 0.46), top, 0.017, 4, STEEL) + turned(top, sub(top, (x, 0.50, 0.46)), ((-0.02, 0.020), (0.02, 0.036), (0.06, 0)), 5, (OXIDE, BRASS, BLACK)[i])
    out += plate(lambda u, v, h: (u, v, 0.485 + h), -0.68, -0.32, 0.51, 0.74, 0, 0.035, SEA2, STEEL, True)
    out += cord([(0.40, 0.76, -0.60), (0.40, 0.94, -0.62), (-0.30, 0.94, -0.62), (-0.40, 0.78, -0.60)], 0.030, 5, COPPER)
    out += turned((0.72, 0.51, 0.34), UP, ((0, 0.065), (0.09, 0.065), (0.13, 0.020)), 6, BRASS, (False, True)) + rod((0.72, 0.62, 0.34), (0.86, 0.72, 0.40), 0.010, 3, BRASS)
    return out + pane(lambda u, v, h: (u, v, 0.503 + h), 0.10, 0.46, 0.452, 0.502, 0, BRASS)


# ----------------------------------------------------------------------------
# clydebollard and quayladder
# ----------------------------------------------------------------------------
YELLOW, YELLOW2, KERB, KERB2 = (0xF2BC2B, 'paint'), (0xD9A021, 'paint'), (0x8F8B80, 'stone'), (0x7B776D, 'stone')


def clydebollard(lod):
    """Cast bollard on its stone, three turns of a mooring rope on it and the tail flaked down beside."""
    if lod == 2:
        return block(-0.52, 0.52, -0.05, 0.16, -0.465, 0.465, KERB, 'd') + turned((-0.10, 0.16, -0.04), UP, ((0, 0.22), (0.63, 0.23)), 5, YELLOW2, (False, True)) + panel(ring((0.30, 0.20, 0.22), UP, 0.19, 4), UP, ROPE)
    c = (-0.10, 0.0, -0.04)
    tops = [[(sx*(0.52 - g), y, sz*(0.465 - g)) for sx, sz in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for y, g in ((-0.05, 0.0), (0.125, 0.0), (0.160, 0.035))]
    out = loft(tops if lod == 0 else tops[::2], lambda i, k: KERB2 if (i + k) % 2 else KERB, (False, True))
    if lod == 1:
        out += turned(add(c, UP, 0.16), UP, ((0, 0.25), (0.08, 0.18), (0.44, 0.165), (0.50, 0.245), (0.63, 0.190)), 6, lambda i, k: YELLOW if i > 1 else TAR, (False, True))
        out += turned(add(c, UP, 0.29), UP, ((0, 0.20), (0.03, 0.235), (0.16, 0.225)), 6, ROPE)
        return out + turned((0.30, 0.16, 0.22), UP, ((0, 0.19), (0.07, 0.15)), 6, ROPE, (False, True))
    chips = ((3, 2), (3, 7), (4, 5), (4, 6), (5, 1), (5, 9), (2, 4), (2, 8))                  # where wires have taken the yellow off
    out += turned(add(c, UP, 0.16), UP, ((0, 0.255), (0.045, 0.250), (0.085, 0.185), (0.430, 0.160), (0.485, 0.235), (0.570, 0.248), (0.630, 0.165)), 11,
                  lambda i, k: TAR if i < 2 or (i, k) in chips else YELLOW2 if i == 2 or k % 4 == 1 else YELLOW, (False, True))
    for i in range(4):                                                                       # splayed cast feet, bolted down
        t = tau*(i + 0.5)/4 + 0.44
        place = lambda u, v, h: (c[0] + u*cos(t) - h*sin(t), 0.16 + v, c[2] + u*sin(t) + h*cos(t))
        out += slab([(0.16, 0.0), (0.37, 0.0), (0.35, 0.05), (0.17, 0.25)], place, -0.028, 0.028, TAR, TAR, True) + turned(place(0.335, 0.045, 0), UP, ((0, 0.026), (0.026, 0.020)), 4, STEEL, (False, True))
    line = []
    for i in range(23):                                                                      # nearly three turns up the shank, then over and off
        t, r = tau*(i - 22)/8 + 1.0, 0.211 - 0.012*i/22
        line.append((c[0] + r*cos(t), 0.300 + 0.0088*i, c[2] + r*sin(t)))
    line += [(0.13, 0.43, 0.21), (0.26, 0.29, 0.31), (0.38, 0.192, 0.335)]
    for i in range(1, 11):                                                                   # the spare, coiled on the stone
        t, r = tau*i/8 + 1.06, 0.165 - 0.0078*i
        line.append((0.31 + r*cos(t), 0.190 + 0.0055*i, 0.215 + r*sin(t)))
    return out + cord(line, 0.030, 4, lambda i, k: ROPE2 if (i + k) % 3 == 0 else ROPE, (True, True))


def quayladder(lod):
    """Lifeline ladder. The stiles run up past the cope and come over in two hoops to hold on to."""
    path = ((0.165, -3.50), (0.165, 0.30), (0.150, 0.58), (0.060, 0.77), (-0.100, 0.812), (-0.260, 0.74), (-0.360, 0.56), (-0.385, 0.30), (-0.385, -0.01))
    out, x = [], 0.295
    if lod:
        path = [path[i] for i in ((0, 1, 3, 4, 6, 8) if lod == 1 else (0, 1, 4, 8))]
        for s in (1, -1):
            for (z0, y0), (z1, y1) in zip(path, path[1:]):
                out += rod((s*x, y0, z0), (s*x, y1, z1), 0.034, 3, YELLOW) if lod == 1 else panel([(s*(x - 0.03), y0, z0), (s*(x + 0.03), y0, z0), (s*(x + 0.03), y1, z1), (s*(x - 0.03), y1, z1)], (0, abs(z1 - z0), y1 - y0), YELLOW)
        for i in range(0, 12, 1 if lod == 1 else 2):
            y = -3.30 + 0.30*i
            out += pane(lambda u, v, h: (u, v, 0.18 + h), -x, x, y - 0.02, y + 0.02, 0, YELLOW2)
        return out
    grips = lambda i, k: TAR if i in (3, 4) else YELLOW
    for s in (1, -1):
        out += cord([(s*x, y, z) for z, y in path], 0.029, 6, grips)
        for y in (-0.55, -2.75):                                                             # stand-offs into the wall
            out += block(*sorted((s*(x - 0.025), s*(x + 0.025))), y - 0.035, y + 0.035, -0.02, 0.165, YELLOW2, 'bf')
        out += block(*sorted((s*(x - 0.065), s*0.325)), 0.0, 0.018, -0.455, -0.315, YELLOW2, 'd')
    for i in range(12):
        y = -3.30 + 0.30*i
        out += rod((-x, y, 0.165), (x, y, 0.165), 0.021, 5, YELLOW2 if i % 3 == 1 else YELLOW)
    return out


def create(a):
    for name, make, levels in (('puffer', puffer, 3), ('doohoose', doohoose, 3), ('swivel', swivel, 3), ('clydebollard', clydebollard, 3), ('quayladder', quayladder, 3)):
        for lod in range(levels):
            a.asset(name, lod)
            send(a, make(lod))
