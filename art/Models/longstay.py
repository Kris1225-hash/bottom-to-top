"""Hard Shoulder FM · group 88 · longstay. Reg Odell's narrowboat, thirty one years of parking tickets in the making.

Game axes, metres: +Y up, waterline y 0, +Z the bow, +X starboard against the towpath. One rigid part 'body', fixed colours.
Facing the bow, +X is on your right. Lettering on the starboard side runs from the stern to the bow, on the port side bow to stern.

  size        z -8.25 to 8.25 with its fenders, beam 2.08 at the rubbing strake, keel plate y -0.56
WALK          the same at levels 0 and 1. From the coping at y 0.98
  aft deck    y 0.640. x +-0.90 for z -5.30 to -6.95, then a half circle of radius 0.90 about (0, -6.95). Gunwale round it y 0.82, 0.10 wide.
              Step 0.98 > 0.82 > 0.64. The rail is open on the starboard side from z -5.40 to -6.40, so board there
  aft hatch   way through the bulkhead x +-0.33. Tread y 0.470 for z -5.30 to -5.02, floor y 0.300 for z -5.02 to -4.50, x +-0.36.
              Open to the sky, so you can stand in it with your head out. Shut door at z -4.50
  bow well    y 0.460. z 5.10 to 6.70, half width 0.92 at the cabin and 0.66 at the front. Benches both sides y 0.680, z 5.25 to 6.15, 0.30 deep,
              the starboard one is the step. 0.98 > gunwale 0.86 > 0.68 > 0.46
  bow doors   way through x +-0.31, sill y 0.620, head 1.700. Floor inside y 0.300, z 4.35 to 5.10, x +-0.36, ceiling 1.80. Shut door at z 4.35
  roof        crown y 1.885, edges y 1.765 at x +-0.775, z -5.30 to 5.10. Best not walked on, see below
ROPES         bow      T stud on the foredeck, crossbar (0, 1.280, 7.280), 0.20 long in X. Take the rope round the post under it, y 1.24
              stern    dollies on the gunwale, neck at (+-0.957, 0.905, -6.750), radius 0.024 under a cap of 0.042
              middle   ring on the roof, top of the loop (0, 2.005, -0.600)
NAMES         LONG STAY, one flat cream board each side, clear 2.00 x 0.40, centre (+-0.841, 1.347, -3.550), out (+-0.992, 0.128, 0),
              which is 7.4 degrees up. Put letters 4 to 8 mm further out. Starboard reads towards +Z, port towards -Z
SIGN          blue square 0.56, centre (0, 2.500, -5.180), P and 4 already in the mesh on both faces, bottom edge y 2.220
LIGHT         warm flat windows on 'lit': starboard (0.830, 1.386, z) at z -1.45 and 0.35, 0.75 x 0.36, and a porthole z 3.40, radius 0.12.
              Port (-0.830, 1.386, 2.05). The rest are dark glass. Tunnel lamp face (0, 1.965, 5.052) looks +Z, unlit
MIND YOUR HEAD
  tiller      swan neck at z -7.62, bar from (0, 1.290, -7.400) to (0, 1.350, -6.460), over the middle of the aft deck
  rail        y 1.160, x +-0.945 and round the stern to z -7.90. Port side starts at z -5.48, starboard at z -6.45
  doors       lie back on the bulkheads, 0.05 deep. Aft x 0.38 to 0.69, bow x 0.375 to 0.665, both sides, y 0.66 to 1.70
  on the roof handrails x +-0.735 to y 1.871. Hatch x +-0.40, z -4.49 to -3.63, y 1.965. Vents (0.17, -2.95) (-0.17, 0.70) (0.17, 3.95), y 2.00.
              Flue (-0.42, 1.50) to y 2.48. Barrier arm x -0.585, z -2.70 to 2.90. Water can (0.30, -3.40) to y 2.27. Cone of geraniums
              (-0.20, -1.75) to y 2.55. Flower box (0.34, 0.12). Plank x 0.50, z 0.90 to 3.10. Deckchair z 1.49 to 2.61. Coal z 2.4 to 3.5
  outside     fenders hang to x +-1.135 at z -3.90, 0.60, 4.00, y 0.14 to 0.80. Rudder down to y -0.50, z -8.12. Top of everything y 2.78
"""
from math import cos, sin, sqrt, pi, tau

BLACK, BLACK2, BOTTLE, BOTTLE2, BURG, BURG2 = (0x15181B, 'paint'), (0x22272A, 'paint'), (0x124232, 'paint'), (0x0D3327, 'paint'), (0x6E1E2B, 'paint'), (0x54151F, 'paint')
CREAM, CREAM2, RED, DECK, DECK2, ROOF = (0xF0E3C2, 'paint'), (0xDCCB9F, 'paint'), (0xB4302A, 'paint'), (0x7A2C28, 'matte'), (0x8C3A33, 'matte'), (0x8F9C93, 'matte')
BRASS, BRASS2, STEEL, IRON, OAK, OAK2, OAK3 = (0xD0A448, 'metal'), (0xA67E31, 'metal'), (0xA9B2B3, 'metal'), (0x2A2E30, 'metal'), (0xA8713C, 'paint'), (0x8D5B2E, 'paint'), (0x5C3A20, 'paint')
GLASS, LIT, ROPE, ROPE2, DARK, BLUE, WHITE = (0x22383C, 'window'), (0xF6CE8A, 'lit'), (0xD9C79C, 'matte'), (0xB9A472, 'matte'), (0x17130F, 'matte'), (0x1557A8, 'paint'), (0xF5F4EC, 'paint')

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


def cord(line, r, n, key, ends=(False, False)):
    """Rope, pipe or bar of n sides through a line of points. r is one radius, or one for each point."""
    radii, loops, m, e = r if isinstance(r, (tuple, list)) else [r]*len(line), [], len(line), None
    for i, p in enumerate(line):
        d = unit(sub(line[min(i + 1, m - 1)], line[max(i - 1, 0)]))
        e = unit(add(e, d, -dot(e, d)) if e else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))
        f = cross(d, e)
        loops.append([add(add(p, e, radii[i]*cos(tau*(k + 0.5)/n)), f, radii[i]*sin(tau*(k + 0.5)/n)) for k in range(n)])
    return loft(loops, key, ends)


def block(c, size, key, skip=''):
    """Box. skip leaves faces out: l r (-X +X), b t (bottom top), k f (back front)."""
    x, y, z = (s/2 for s in size)
    P = lambda i, j, k: (c[0] + i*x, c[1] + j*y, c[2] + k*z)
    sides = {'l': (LEFT, [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]), 'r': (RIGHT, [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]),
             'b': (DOWN, [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]), 't': (UP, [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]),
             'k': (REAR, [(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)]), 'f': (FRONT, [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)])}
    return [piece for name, (way, pts) in sides.items() if name not in skip for piece in panel([P(*p) for p in pts], way, key)]


def bar(p, q, w, h, key, up=UP):
    """Rectangular strut from p to q, w across and h deep, with its ends."""
    d = unit(sub(q, p))
    s = unit(cross(up if abs(dot(d, up)) < 0.95 else RIGHT, d))
    t = cross(d, s)
    loops = [[add(add(o, s, i*w/2), t, j*h/2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for o in (p, q)]
    return loft(loops, key, (True, True))


def turned(c, prof, n, key, ends=(False, False), axis=UP):
    """Revolved form. prof is (distance along axis, radius)."""
    s = unit(cross(axis, RIGHT if abs(axis[0]) < 0.9 else UP))
    t = cross(axis, s)
    return loft([[add(add(add(c, axis, y), s, r*cos(tau*(k + 0.5)/n)), t, r*sin(tau*(k + 0.5)/n)) for k in range(n)] for y, r in prof], key, ends)


def both(pieces):
    """A starboard list and its mirror image to port."""
    return pieces + [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


def send(a, out):
    groups = {}
    for pts, key in out:
        groups.setdefault(key, []).append(pts)
    for (col, mat), polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, col, mat)


# ----------------------------------------------------------------------------
# hull. Every level is one line of points from the middle of the stern round the starboard side to the stem
# ----------------------------------------------------------------------------
AFT, FORE = -5.30, 5.10                                                                         # the cabin bulkheads
ARC = ((0.0, 15.0, 30.0, 45.0, 60.0, 75.0, 90.0), (0.0, 30.0, 60.0, 90.0), (0.0, 50.0, 90.0))
SIDE = ((-5.30, -2.60, 0.0, 2.60, 5.10), (-5.30, 5.10), (-5.30, 5.10))
BOW = ((0.20, 0.38, 0.5442, 0.68, 0.80, 0.90, 0.96, 1.0), (0.30, 0.5442, 0.80, 1.0), (0.5442, 1.0))


def sheer(z):
    """Height of the gunwale."""
    return 0.82 + (0.60*((z - 4.60)/3.44)**2.4 if z > 4.60 else 0.030*((-6.0 - z)/2.0)**2 if z < -6.0 else 0.0)


def ring(lod, half, stem, fine, y, counter=True):
    """Outline at one level. half is its half beam, stem where it meets the bow, fine how full it is there. y is a height or y(z)."""
    pts = []
    for d in ARC[lod]:
        t = pi*d/180
        if counter:
            pts.append((half*sin(t), -6.95 - 1.0*cos(t)))
        else:                                                                                   # the swim, tapering in to the propeller
            pts.append((0.03 + (half - 0.03)*(d/90)**0.80, -7.32 + 1.96*d/90))
    pts += [(half, z) for z in SIDE[lod]] + [(half*(1 - u**fine), FORE + (stem - FORE)*u) for u in BOW[lod]]
    return [(x, y(z) if callable(y) else y, z) for x, z in pts]


def strip(p, q, toward, key):
    """Between two outlines. toward(mid) says which way a face should look."""
    out = []
    for a0, a1, b0, b1 in zip(p, p[1:], q, q[1:]):
        m = middle([a0, a1, b1, b0])
        out += panel([a0, a1, b1, b0], toward(m), key(m) if callable(key) else key)
    return out


def hull(lod):
    away = lambda m: (m[0] + 0.02, 0, 0.25*m[2] if abs(m[2]) > 6.0 else 0)
    lift = lambda base, k: (lambda z: base + k*(sheer(z) - 0.82))
    keel, turn = ring(lod, 0.93, 7.26, 1.75, -0.56, False), ring(lod, 0.985, 7.60, 2.00, lift(-0.06, 0.10), False)
    shelf, rub, top = ring(lod, 0.985, 7.60, 2.00, lift(-0.06, 0.10)), ring(lod, 1.005, 7.82, 2.25, lift(0.38, 0.55)), ring(lod, 1.015, 8.04, 2.40, sheer)
    out = strip(keel, turn, away, BLACK) + strip(turn, shelf, lambda m: DOWN, BLACK) + strip(shelf, rub, away, BLACK)
    out += panel([(0, -0.56, -7.32), (0.03, -0.56, -7.32), (0.03, -0.06, -7.32), (0, -0.06, -7.32)], REAR, BLACK)      # sternpost
    out += strip(rub, top, away, lambda m: BURG if m[2] > 5.4 or m[2] < -5.6 else BLACK2)       # painted ends, blacked middle
    out += [([(x, y, z) for x, y, z in pts], key) for i, (p, q) in enumerate(zip(keel, keel[1:])) for pts, key in panel([(0, p[1], p[2]), p, q, (0, q[1], q[2])], DOWN, BLACK2)]
    return both(out), rub, top


def inner(top, by):
    """The gunwale's inside edge, by in from the outline."""
    out = []
    for x, y, z in top:
        if z < -6.95:
            k = 1 - by
            out.append((x*k/1.0, y, -6.95 + (z + 6.95)*k))
        else:
            out.append((max(0.0, x - by), y, z if x > by else z - 0.6*(by - x)))
    return out


def decks(lod, top):
    """Gunwales, the aft deck, the bow well and the foredeck over it."""
    lip, out = inner(top, 0.115), []
    aft, mid = len(ARC[lod]), len(ARC[lod]) + len(SIDE[lod])
    front = mid + BOW[lod].index(0.5442)                                                        # where the foredeck begins, z 6.70
    out += strip(top, lip, lambda m: UP, DECK)
    low = lambda pts, y: [(x, y, z) for x, _, z in pts]
    stern, well = lip[:aft + 1], lip[mid - 1:front + 1]
    inward = lambda m: (-m[0] - 0.02, 0, -0.3 if m[2] > 0 else 0.6)
    out += strip(stern, low(stern, 0.64), inward, CREAM2) + strip(well, low(well, 0.46), lambda m: (-1, 0, -0.2), CREAM2)
    for p, q in zip(low(stern, 0.64), low(stern, 0.64)[1:]):
        out += panel([(0, 0.64, p[2]), p, q, (0, 0.64, q[2])], UP, DECK2)
    for p, q in zip(low(well, 0.46), low(well, 0.46)[1:]):
        out += panel([(0, 0.46, p[2]), p, q, (0, 0.46, q[2])], UP, DECK2)
    for p, q in zip(lip[front:], lip[front + 1:]):                                              # foredeck, following the sheer, crowned a little
        out += panel([(0, p[1] + 0.030*p[0], p[2]), p, q, (0, q[1] + 0.030*q[0], q[2])], UP, DECK)
    x, y, z = lip[front]
    out += panel([(0, 0.46, z), (x, 0.46, z), (x, y, z), (0, y + 0.030*x, z)], REAR, BURG)
    for y0, y1 in ((0.46, 0.68),) if lod < 2 else ():                                           # benches in the well, the starboard one is the step
        out += panel([(0.58, y1, 5.25), (0.88, y1, 5.25), (0.80, y1, 6.15), (0.50, y1, 6.15)], UP, OAK) + panel([(0.58, y0, 5.25), (0.58, y1, 5.25), (0.50, y1, 6.15), (0.50, y0, 6.15)], LEFT, BURG2)
        out += panel([(0.58, y0, 5.25), (0.88, y0, 5.25), (0.88, y1, 5.25), (0.58, y1, 5.25)], REAR, BURG2) + panel([(0.50, y0, 6.15), (0.80, y0, 6.15), (0.80, y1, 6.15), (0.50, y1, 6.15)], FRONT, BURG2)
    return both(out)


# ----------------------------------------------------------------------------
# cabin. Its sides are flat planes leaning in, S(z, v, h): v up the slope from 0 to 1, h out of it
# ----------------------------------------------------------------------------
LOW, HIGH = (0.895, 0.835), (0.775, 1.765)
SLOPE = sqrt((HIGH[0] - LOW[0])**2 + (HIGH[1] - LOW[1])**2)                                     # 0.9377 up the side
OUT = ((HIGH[1] - LOW[1])/SLOPE, (LOW[0] - HIGH[0])/SLOPE)                                      # 0.9918, 0.1280


def S(z, v, h=0.0):
    return (LOW[0] + (HIGH[0] - LOW[0])*v + h*OUT[0], LOW[1] + (HIGH[1] - LOW[1])*v + h*OUT[1], z)


CROWN = ((0.775, 1.765), (0.700, 1.803), (0.360, 1.862), (0.0, 1.885))


def cabin(lod):
    out = panel([S(AFT, -0.04), S(FORE, -0.04), S(FORE, 1), S(AFT, 1)], RIGHT, BURG)
    crown = CROWN if lod < 2 else (CROWN[0], CROWN[2], CROWN[3])
    for (x0, y0), (x1, y1) in zip(crown, crown[1:]):
        z0 = AFT if x0 > 0.361 or lod == 2 else -4.50                                           # the aft hatch is slid open
        out += panel([(x0, y0, z0), (x0, y0, FORE), (x1, y1, FORE), (x1, y1, z0)], UP, ROOF)
    for z, way, hx, sill, head in ((AFT, REAR, 0.33, 0.64, 9.0), (FORE, FRONT, 0.31, 0.62, 1.70)):
        foot = 0.64 if z < 0 else 0.46
        if lod == 2:
            out += panel([(0, foot, z), (0.92, foot, z), (0.895, 0.835, z)] + [(x, y, z) for x, y in crown], way, BURG2)
            out += panel([(0, sill, z + 0.01*way[2]), (hx, sill, z + 0.01*way[2]), (hx, 1.72, z + 0.01*way[2]), (0, 1.72, z + 0.01*way[2])], way, DARK)
            continue
        rim = [(0.92, foot, z), (0.895, 0.835, z), (0.775, 1.765, z), (0.700, 1.803, z), (0.360, 1.862, z)]
        out += panel([(hx, foot, z)] + rim + [(hx, 1.866, z)], way, BOTTLE)
        if head < 2:
            out += panel([(0, head, z), (hx, head, z), (hx, 1.866, z), (0, 1.885, z)], way, BOTTLE)
        if sill > foot:
            out += panel([(0, foot, z), (hx, foot, z), (hx, sill, z), (0, sill, z)], way, BOTTLE)
    if lod == 2:
        return both(out)
    # the two lobbies: walls, treads, a shut inner door
    for z0, z1, way, tread, top_, sill in ((AFT, -4.50, REAR, 0.47, 1.862, 0.64), (FORE, 4.35, FRONT, None, 1.80, 0.62)):
        out += panel([(0.36, 0.30, z0), (0.36, 0.30, z1), (0.36, top_, z1), (0.36, top_, z0)], LEFT, OAK2)
        out += panel([(0, 0.30, z0), (0.36, 0.30, z0), (0.36, 0.30, z1), (0, 0.30, z1)], UP, OAK3)
        out += panel([(0, 0.30, z1), (0.36, 0.30, z1), (0.36, top_, z1), (0, top_ + (0.023 if z0 < 0 else 0), z1)], way, OAK)
        out += panel([(0, 0.30, z0 - 0.002*way[2]), (0.36, 0.30, z0 - 0.002*way[2]), (0.36, sill, z0 - 0.002*way[2]), (0, sill, z0 - 0.002*way[2])], tuple(-k for k in way), OAK3)
        if tread:
            out += panel([(0, tread, z0), (0.36, tread, z0), (0.36, tread, z0 + 0.28), (0, tread, z0 + 0.28)], UP, OAK2) + panel([(0, 0.30, z0 + 0.28), (0.36, 0.30, z0 + 0.28), (0.36, tread, z0 + 0.28), (0, tread, z0 + 0.28)], FRONT, OAK3)
        else:
            out += panel([(0, top_, z0), (0.36, top_, z0), (0.36, top_, z1), (0, top_, z1)], DOWN, CREAM2)
    out += panel([(0.31, 0.62, FORE), (0.31, 1.70, FORE), (0.36, 1.70, FORE - 0.05), (0.36, 0.62, FORE - 0.05)], LEFT, OAK)
    return both(out)


# ----------------------------------------------------------------------------
# paint and brass. A picture surface is F(u, v, h): u to the viewer's right, v up, h towards them, all in metres
# ----------------------------------------------------------------------------
def wall(z, w, s):
    """Picture surface on the cabin side, centred at z and w metres up the slope. s 1 starboard, -1 port."""
    def F(u, v, h=0.0):
        x, y, zz = S(z + s*u, (w + v)/SLOPE, h)
        return (s*x, y, zz)
    return F


def flat(x, y, z, way):
    """Picture surface on an upright plane facing the stern (way -1) or the bow (way 1)."""
    return lambda u, v, h=0.0: (x - way*u, y + v, z + way*h)


def paint(F, pts, h, key):
    """One flat shape on a picture surface."""
    n = sub(F(0, 0, 1.0), F(0, 0, 0.0))
    return panel([F(u, v, h) for u, v in pts], n, key)


def box_(u0, u1, v0, v1):
    return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]


def rose(F, u, v, r, key, h, turn=0.0):
    """The way the old boat painters did it: a dark ball, then five loaded brush strokes and a heart."""
    deep, pale = {'r': ((0x8E1D22, 'paint'), (0xE4574A, 'paint')), 'w': ((0xC9A98A, 'paint'), (0xFBF2E0, 'paint')), 'y': ((0xB4781C, 'paint'), (0xF6CB45, 'paint'))}[key]
    out = paint(F, [(u + r*cos(tau*k/7 + turn), v + r*sin(tau*k/7 + turn)) for k in range(7)], h, deep)
    for k in range(5):
        t = tau*k/5 + turn + 0.3
        a, b = (cos(t), sin(t)), (-sin(t), cos(t))
        P = lambda i, j: (u + r*(i*a[0] + j*b[0]), v + r*(i*a[1] + j*b[1]))
        out += paint(F, [P(0.42, -0.42), P(0.86, -0.20), P(0.84, 0.26), P(0.50, 0.40)], h + 0.0015, pale)
    return out + paint(F, [(u + 0.26*r*cos(tau*k/4 + turn), v + 0.26*r*sin(tau*k/4 + turn)) for k in range(4)], h + 0.0015, pale)


def leaves(F, u, v, r, h, turns):
    out = []
    for k, t in enumerate(turns):
        a, b = (cos(t), sin(t)), (-sin(t), cos(t))
        P = lambda i, j: (u + r*(i*a[0] + j*b[0]), v + r*(i*a[1] + j*b[1]))
        out += paint(F, [P(0.75, 0.0), P(1.35, -0.34), P(2.05, 0.06), P(1.30, 0.34)], h, ((0x4E8C3A, 'paint'), (0x86B54A, 'paint'))[k % 2])
    return out


def posy(F, u, v, r, h):
    """Three roses and their leaves."""
    out = leaves(F, u, v, r, h, (0.5, 1.7, 2.7, 3.7, 4.9, 5.8))
    for du, dv, key, t in ((-0.75, -0.45, 'r', 0.2), (0.80, -0.30, 'y', 1.1), (0.05, 0.75, 'w', 2.0)):
        out += rose(F, u + r*du, v + r*dv, 0.86*r, key, h + 0.002, t)
    return out


def castle(F, w, h_, lift):
    """Castle, bridge, lake, mountains, one sail. Nobody has ever found out where it is."""
    X = lambda pts: [(u*w, v*h_) for u, v in pts]
    sky, sky2, hill, hill2, lake, wall_, roof, tree = (0xF3C98B, 'paint'), (0x9CC7D8, 'paint'), (0x5D7FA0, 'paint'), (0x3F6E4A, 'paint'), (0x2F6E9C, 'paint'), (0xF1E4C6, 'paint'), (0xB5392C, 'paint'), (0x24502F, 'paint')
    out = paint(F, X(box_(-0.5, 0.5, 0.18, 0.5)), lift, sky2) + paint(F, X(box_(-0.5, 0.5, -0.05, 0.18)), lift, sky) + paint(F, X(box_(-0.5, 0.5, -0.5, -0.05)), lift, lake)
    out += paint(F, X([(-0.5, -0.05), (0.5, -0.05), (0.5, 0.10), (0.30, 0.27), (0.12, 0.08), (-0.16, 0.24), (-0.34, 0.06), (-0.5, 0.15)]), lift + 0.001, hill)
    out += paint(F, X([(-0.5, -0.5), (-0.10, -0.5), (0.02, -0.26), (0.16, -0.08), (-0.5, -0.02)]), lift + 0.002, hill2)
    for u, half, foot, head in ((-0.33, 0.060, -0.10, 0.22), (-0.20, 0.080, -0.12, 0.13), (-0.06, 0.050, -0.12, 0.28)):
        out += paint(F, X(box_(u - half, u + half, foot, head)), lift + 0.003, wall_) + paint(F, X([(u - half - 0.02, head), (u + half + 0.02, head), (u, head + 0.15)]), lift + 0.003, roof)
        out += paint(F, X(box_(u - 0.014, u + 0.014, head - 0.13, head - 0.06)), lift + 0.004, DARK)
    for k in range(3):                                                                          # a bridge of three arches
        u = 0.05 + 0.15*k
        out += paint(F, X([(u, -0.13), (u, -0.23), (u + 0.035, -0.23), (u + 0.05, -0.175), (u + 0.10, -0.175), (u + 0.115, -0.23), (u + 0.15, -0.23), (u + 0.15, -0.13)]), lift + 0.003, wall_)
    out += paint(F, X([(0.20, -0.40), (0.36, -0.40), (0.33, -0.44), (0.23, -0.44)]), lift + 0.003, OAK3) + paint(F, X([(0.27, -0.39), (0.37, -0.38), (0.28, -0.24)]), lift + 0.003, WHITE)
    return out + paint(F, X([(0.40, -0.06), (0.49, -0.06), (0.47, 0.14), (0.43, 0.14)]), lift + 0.003, tree)


def framed(F, pts, glass, lod, brass=0.036):
    """Brass framed light. The frame stands 16 mm off the side, the glass sits 9 mm behind its face."""
    r = max(sqrt(u*u + v*v) for u, v in pts)
    if lod == 2:
        w, t = 0.92*max(u for u, v in pts), 0.92*max(v for u, v in pts)
        return paint(F, box_(-w, w, -t, t), 0.012, glass)
    inn, n, out = [(u*(1 - brass/r*1.25), v*(1 - brass/r*(1.9 if len(pts) == 8 else 1.25))) for u, v in pts], len(pts), []
    face = sub(F(0, 0, 1.0), F(0, 0, 0.0))
    for k in range(n):
        j = (k + 1) % n
        out += panel([F(*pts[k], 0.016), F(*pts[j], 0.016), F(*inn[j], 0.016), F(*inn[k], 0.016)], face, BRASS)
        if lod == 0:
            m = sub(F(*pts[k]), F(0, 0))
            out += panel([F(*pts[k], 0.016), F(*pts[j], 0.016), F(*pts[j], 0.0), F(*pts[k], 0.0)], add(m, sub(F(*pts[j]), F(0, 0))), BRASS2)
            out += panel([F(*inn[k], 0.016), F(*inn[j], 0.016), F(*inn[j], 0.007), F(*inn[k], 0.007)], sub(F(0, 0), middle([F(*inn[k]), F(*inn[j])])), BRASS2)
    return out + paint(F, inn, 0.007, glass)


LIGHTS = ((-1.45, 'r'), (0.35, 'r'), (2.05, 'r'), (3.40, 'p'), (4.35, 'p'))
WARM = {1: (0, 1, 3), -1: (2,)}                                                                 # which are lit, starboard then port
PLATE = (-3.55, 0.515, 2.00, 0.40)                                                              # name: z, metres up the slope, length, height


def livery(lod):
    out = []
    for s in (1, -1):
        for z0, z1 in ((-5.19, -2.42), (-2.32, 2.90), (3.00, 4.99)):                            # green fields, burgundy left showing round them
            F, w = wall((z0 + z1)/2, 0.475, s), (z1 - z0)/2
            out += paint(F, box_(-w, w, -0.385, 0.385), 0.004, BOTTLE)
            if lod == 0:                                                                        # one cream coachline inside each
                for b in (box_(-w + 0.05, w - 0.05, 0.325, 0.337), box_(-w + 0.05, w - 0.05, -0.337, -0.325), box_(-w + 0.05, -w + 0.062, -0.325, 0.325), box_(w - 0.062, w - 0.05, -0.325, 0.325)):
                    out += paint(F, b, 0.0065, CREAM)
        z, w, long_, tall = PLATE
        F = wall(z, w, s)
        out += paint(F, box_(-long_/2 - 0.025, long_/2 + 0.025, -tall/2 - 0.025, tall/2 + 0.025), 0.008, BURG) + paint(F, box_(-long_/2, long_/2, -tall/2, tall/2), 0.012, CREAM)
        for i, (z, kind) in enumerate(LIGHTS):
            glass = LIT if i in WARM[s] else GLASS
            shape = [(0.42, -0.14), (0.42, 0.14), (0.35, 0.21), (-0.35, 0.21), (-0.42, 0.14), (-0.42, -0.14), (-0.35, -0.21), (0.35, -0.21)] if kind == 'r' else [(0.165*cos(tau*(k + 0.5)/(12, 6)[lod > 0]), 0.165*sin(tau*(k + 0.5)/(12, 6)[lod > 0])) for k in range((12, 6)[lod > 0])]
            F = wall(z, 0.555, s)
            out += framed(F, shape, glass, lod)
            if kind == 'r' and lod == 0:
                out += paint(F, box_(-0.375, 0.375, 0.060, 0.082), 0.012, BRASS)                 # the hopper that opens
        if lod == 0:
            F = wall(-4.90, 0.500, s)
            out += paint(F, box_(-0.215, 0.215, -0.265, 0.265), 0.008, BRASS2) + castle(F, 0.39, 0.49, 0.010)
            for zz, ww in ((-2.20, 0.500), (2.74, 0.500), (3.88, 0.500), (-3.55, 0.170)):
                out += posy(wall(zz, ww, s), 0, 0, 0.060, 0.009)
        elif lod == 1:
            F = wall(-4.90, 0.500, s)
            out += paint(F, box_(-0.215, 0.215, -0.265, 0.0), 0.009, (0x2F6E9C, 'paint')) + paint(F, box_(-0.215, 0.215, 0.0, 0.265), 0.009, (0xF3C98B, 'paint')) + paint(F, [(-0.17, -0.10), (0.02, -0.10), (0.02, 0.10), (-0.075, 0.19), (-0.17, 0.10)], 0.013, CREAM)
            for zz in (-2.20, 2.74):
                out += paint(wall(zz, 0.500, s), [(0.09*cos(tau*k/6), 0.10*sin(tau*k/6)) for k in range(6)], 0.010, RED)
    return out


def doors(lod):
    """Four leaves folded back flat against the bulkheads, painted sides out."""
    out = []
    for x, y, z, way, w, h in ((0.535, 1.190, AFT, -1, 0.31, 1.02), (0.520, 1.170, FORE, 1, 0.29, 1.02)):
        for s in (1, -1):
            out += block((s*x, y, z + way*0.018), (w, h, 0.032), BURG, 'k' if way > 0 else 'f')
            F = flat(s*x, y, z + way*0.034, way)
            out += paint(F, box_(-w/2 + 0.03, w/2 - 0.03, 0.02, h/2 - 0.04), 0.003, BRASS2 if lod == 0 else (0x2F6E9C, 'paint')) + paint(F, box_(-w/2 + 0.03, w/2 - 0.03, -h/2 + 0.04, -0.03), 0.003, BOTTLE2)
            if lod == 0:
                top_ = flat(s*x, y + 0.245, z + way*0.034, way)
                out += castle(top_, w - 0.08, 0.43, 0.005) + posy(flat(s*x, y - 0.265, z + way*0.034, way), 0, 0.02, 0.062, 0.006)
                for v in (-0.36, 0.36):
                    out += block((s*(x - (w/2 - 0.01)), y + v, z + way*0.036), (0.030, 0.060, 0.012), BRASS)
    return out


def sign(lod):
    """The blue square off level 2, on two bent brackets over the hatch. Reads the right way round from both ends."""
    y, z, half = 2.500, -5.180, 0.280
    out = block((0, y, z), (2*half, 2*half, 0.024), BLUE)
    for s in (-1, 1):
        out += bar((s*0.420, 1.850, z), (s*0.225, y - half + 0.02, z), 0.030, 0.030, IRON) if lod < 2 else []
    for way in (-1, 1):
        F = flat(0, y, z + way*0.012, way)
        if lod == 0:
            for b in (box_(-0.262, 0.262, 0.250, 0.262), box_(-0.262, 0.262, -0.262, -0.250), box_(-0.262, -0.250, -0.250, 0.250), box_(0.250, 0.262, -0.250, 0.250)):
                out += paint(F, b, 0.003, WHITE)
        out += paint(F, box_(-0.165, -0.085, -0.170, 0.190), 0.004, WHITE)                      # P
        outer = [(-0.085, 0.190), (0.035, 0.190), (0.105, 0.130), (0.105, 0.045), (0.035, -0.015), (-0.085, -0.015)]
        inn = [(-0.085, 0.120), (0.010, 0.120), (0.030, 0.103), (0.030, 0.072), (0.010, 0.055), (-0.085, 0.055)]
        for k in range(5):
            out += paint(F, [outer[k], outer[k + 1], inn[k + 1], inn[k]], 0.004, WHITE)
        if lod < 2:
            for pts in (box_(0.183, 0.207, -0.225, -0.095), box_(0.110, 0.183, -0.196, -0.174), box_(0.207, 0.226, -0.196, -0.174), [(0.110, -0.174), (0.138, -0.174), (0.183, -0.122), (0.183, -0.095)]):
                out += paint(F, pts, 0.004, WHITE)                                              # 4
    return out


# ----------------------------------------------------------------------------
# fittings, and what Reg keeps on the roof
# ----------------------------------------------------------------------------
def roof_y(x):
    """Height of the roof x metres off the middle."""
    x = abs(x)
    for (x0, y0), (x1, y1) in zip(CROWN, CROWN[1:]):
        if x >= x1:
            return y0 + (y1 - y0)*(x0 - x)/(x0 - x1)
    return CROWN[-1][1]


def edges(lod, rub, top):
    """Rubbing strake, gunwale moulding, handrails and side fenders."""
    out = cord(rub, 0.035, (5, 3)[lod], BLACK2) + cord([(x, y - 0.045, z) for x, y, z in top], 0.022, (4, 3)[lod], BURG)
    out += bar((0.735, 1.846, -5.12), (0.735, 1.846, 4.94), 0.038, 0.050, CREAM)
    for k in range(9 if lod == 0 else 0):
        out += block((0.735, 1.803, -4.95 + 1.215*k), (0.034, 0.044, 0.110), CREAM, 'tb')
    for z in (-3.90, 0.60, 4.00):
        out += cord([(1.083, 0.520, z), (1.088, 0.440, z), (1.088, 0.200, z), (1.083, 0.140, z)] if lod == 0 else [(1.086, 0.520, z), (1.086, 0.140, z)], (0.026, 0.047, 0.047, 0.026) if lod == 0 else 0.044, (7, 4)[lod], ROPE2, (True, True))
        if lod == 0:
            out += cord([(1.083, 0.515, z), (1.052, 0.800, z), (0.990, 0.850, z)], 0.010, 3, ROPE)
    return both(out)


def stern_gear(lod):
    n = (10, 5)[lod]
    out = cord([(0, 0.640, -7.620), (0, 1.020, -7.645), (0, 1.200, -7.570), (0, 1.290, -7.400)], 0.030, (8, 4)[lod], IRON)       # swan neck
    stripes = (RED, CREAM, BOTTLE, CREAM)
    bars = [(0, 1.290 + 0.060*k/9, -7.400 + 0.900*k/9) for k in range(10)] if lod == 0 else [(0, 1.290, -7.400), (0, 1.320, -6.950), (0, 1.350, -6.500)]
    out += cord(bars, 0.024, (8, 4)[lod], lambda i, k: BRASS if i == 0 else OAK if i >= len(bars) - 3 and lod == 0 else stripes[(i + (k // 2 if lod == 0 else 0)) % 4], (True, True))
    if lod == 0:
        out += turned((0, 1.3505, -6.500), ((0.0, 0.026), (0.018, 0.033), (0.040, 0.020)), 8, BRASS, (True, True), unit((0, 0.066, 1.0))) + turned((0, 0.640, -7.620), ((0.0, 0.070), (0.022, 0.066), (0.030, 0.034)), 10, BRASS)
    # rudder, its stock and skeg, and the propeller
    out += loft([[(s*0.014, y, z) for s, z in ((-1, -7.560), (1, -7.560), (1, z1), (-1, z1))] for y, z1 in ((-0.500, -8.080), (-0.120, -8.120))], BLACK2, (True, True))
    out += cord([(0, -0.060, -7.620), (0, -0.540, -7.620)], 0.028, 6 if lod == 0 else 3, IRON) + bar((0, -0.540, -7.300), (0, -0.540, -7.680), 0.060, 0.030, IRON)
    if lod == 0:
        out += turned((0, -0.300, -7.300), ((0.0, 0.040), (0.120, 0.036), (0.150, 0.015)), 8, BRASS2, (False, True), REAR)
        for k in range(3):
            t = tau*k/3
            c, s = cos(t), sin(t)
            blade = [(r*c - w*s, -0.300 + r*s + w*c, -7.360 + d) for r, w, d in ((0.030, -0.030, 0.018), (0.180, -0.080, 0.034), (0.225, 0.0, 0.0), (0.180, 0.080, -0.034), (0.030, 0.030, -0.018))]
            out += panel(blade, REAR, BRASS2) + panel(blade, FRONT, BRASS2)
    # taff rail, open where you board
    path = [(0.945, -6.450), (0.945, -6.950)] + [(0.945*cos(pi*k/n), -6.950 - 0.935*sin(pi*k/n)) for k in range(1, n)] + [(-0.945, -6.950), (-0.945, -5.480)]
    for y, r in ((1.160, 0.019), (0.990, 0.012)) if lod == 0 else ((1.160, 0.020),):
        out += cord([(x, y, z) for x, z in path], r, 3 if lod else 6 if r > 0.015 else 4, STEEL, (True, True))
    for k, (x, z) in enumerate(path):
        if lod == 0 and k % 2 == 0 or k in (0, len(path) - 1):
            out += cord([(x, sheer(z), z), (x, 1.160, z)], 0.017, (6, 3)[lod], STEEL)
    out += cord([(-0.945, sheer(-6.95), -6.950), (-0.945, 1.160, -6.950)], 0.017, (6, 3)[lod], STEEL)
    for s in (-1, 1):                                                                           # dollies
        c = (s*0.957, 0.822, -6.750)
        out += turned(c, ((0.0, 0.030), (0.080, 0.024), (0.095, 0.042), (0.140, 0.038)), (10, 4)[lod], BRASS, (False, True))
    out += turned((0, 0.560, -7.930), ((0.0, 0.150), (0.100, 0.175), (0.220, 0.150), (0.320, 0.060)) if lod == 0 else ((0.0, 0.160), (0.180, 0.165), (0.320, 0.060)), n, lambda i, k: ROPE2 if (i + k) % 2 else ROPE, (False, True), REAR)
    return out


def bow_gear(lod):
    out = cord([(0.200, 1.080, 7.760), (0.105, 1.010, 7.985), (0.0, 0.980, 8.170), (-0.105, 1.010, 7.985), (-0.200, 1.080, 7.760)], (0.040, 0.066, 0.080, 0.066, 0.040), (8, 4)[lod], lambda i, k: ROPE if (i + k) % 2 else ROPE2, (True, True))
    out += cord([(0, 1.150, 7.280), (0, 1.310, 7.280)], 0.030, (8, 4)[lod], BRASS, (False, True)) + cord([(-0.100, 1.280, 7.280), (0.100, 1.280, 7.280)], 0.020, (8, 4)[lod], BRASS, (True, True))
    out += turned((0, 1.965, 4.930), ((0.0, 0.050), (0.060, 0.085), (0.130, 0.092)), (12, 6)[lod], BRASS, (True, False), FRONT) + panel([(0.086*cos(tau*(k + 0.5)/8), 1.965 + 0.086*sin(tau*(k + 0.5)/8), 5.052) for k in range(8)], FRONT, WHITE)      # tunnel lamp, unlit
    out += cord([(0, 1.870, 4.980), (0, 1.900, 4.980)], 0.018, 4, IRON)
    if lod == 0:
        out += turned((0.260, 1.925, 4.700), ((0.0, 0.012), (0.200, 0.016), (0.270, 0.042), (0.290, 0.055)), 8, BRASS, (True, False), FRONT) + block((0.260, 1.885, 4.760), (0.030, 0.060, 0.030), IRON, 'b')      # horn
        for s in (-1, 1):                                                                       # gas locker lids, lying to the slope of the foredeck
            out += bar((s*0.190, sheer(6.80) + 0.022, 6.800), (s*0.190, sheer(7.06) + 0.022, 7.060), 0.280, 0.022, BURG2)
        out += cord([(0.10 + 0.13*cos(1.05*k)*(1 - 0.015*k), 0.475 + 0.0060*k, 6.42 + 0.13*sin(1.05*k)*(1 - 0.015*k)) for k in range(15)], 0.012, 3, ROPE, (True, True))      # a coil in the well
    return out


def geranium(c, r, n):
    """Leaves in a heap with a few red heads standing out of it."""
    out = turned(c, ((0.0, 0.55*r), (0.45*r, r), (1.0*r, 0.62*r)), n, lambda i, k: ((0x3F7A35, 'leaf'), (0x5B9A44, 'leaf'), (0x2F6230, 'leaf'))[(2*i + k) % 3], (False, True))
    for k in range(3):
        t = 2.1*k + 0.4
        out += turned(add(c, (0.60*r*cos(t), (0.80 + 0.14*(k % 2))*r, 0.60*r*sin(t))), ((0.0, 0.16*r), (0.24*r, 0.33*r), (0.46*r, 0.10*r)), 4, ((0xD2342B, 'leaf'), (0xE86A5A, 'leaf'))[k % 2], (False, True))
    return out


def on_top(lod):
    near, n = lod == 0, (12, 6)[lod]
    out = block((0, 1.930, -4.060), (0.800, 0.070, 0.860), BURG, 'b')                           # hatch, slid forward
    for x, z in ((0.170, -2.950), (-0.170, 0.700), (0.170, 3.950)):                             # mushroom vents
        out += turned((x, roof_y(x) - 0.006, z), ((0.0, 0.078), (0.050, 0.070), (0.056, 0.122), (0.088, 0.116), (0.116, 0.060)) if near else ((0.0, 0.080), (0.055, 0.122), (0.116, 0.050)), (10, 6)[lod], BRASS, (False, True))
    fx, fz = -0.420, 1.500                                                                      # flue, brass rings and a coolie hat
    y = roof_y(fx) - 0.01
    out += turned((fx, y, fz), ((0.0, 0.110), (0.030, 0.090), (0.034, 0.068), (0.520, 0.068)) if near else ((0.0, 0.075), (0.520, 0.068)), n, IRON) + turned((fx, y + 0.560, fz), ((0.0, 0.135), (0.080, 0.012)), n, IRON, (True, True))
    if near:
        for d in (0.120, 0.300, 0.470):
            out += turned((fx, y + d, fz), ((0.0, 0.0735), (0.032, 0.0735)), n, BRASS)
        for t in (0.0, tau/3, 2*tau/3):
            out += cord([(fx + 0.064*cos(t), y + 0.510, fz + 0.064*sin(t)), (fx + 0.064*cos(t), y + 0.565, fz + 0.064*sin(t))], 0.006, 3, IRON)
        for s in (-1, 1):
            out += bar((s*0.395, 1.872, -5.280), (s*0.395, 1.872, -3.620), 0.022, 0.026, BRASS)
    # the arm of a car park barrier. It is a boat pole now
    px, py, m = -0.585, 1.925, 10 if near else 5
    for k in range(m):
        z0, z1 = -2.70 + 5.60*k/m, -2.70 + 5.60*(k + 1)/m
        out += block((px, py, (z0 + z1)/2), (0.052, 0.088, z1 - z0), RED if k % 2 else WHITE, ('' if k in (0, m - 1) else 'kf') if m > 1 else '')
    for z in (-1.90, 2.10):
        out += block((px, 1.858, z), (0.110, 0.060, 0.070), OAK3, 'b') if near else []
    # boarding plank with cleats, a Buckby can, geraniums in a box and in a traffic cone, coal
    out += bar((0.500, 1.866, 0.90), (0.500, 1.866, 3.10), 0.240, 0.030, OAK)
    cx, cz = 0.300, -3.400
    y = roof_y(cx)
    out += turned((cx, y, cz), ((0.0, 0.118), (0.030, 0.122), (0.110, 0.122), (0.170, 0.118), (0.205, 0.074), (0.240, 0.068), (0.256, 0.078)) if near else ((0.0, 0.120), (0.170, 0.118), (0.250, 0.070)), n, lambda i, k: RED if near and i == 1 else BOTTLE, (False, False)) + turned((cx, y + 0.248, cz), ((0.0, 0.070), (0.006, 0.012)), n, BOTTLE2, (False, True))
    out += block((0.340, 1.900, 0.120), (0.200, 0.120, 0.720), BURG, 'b')
    for k in range(4 if near else 2):
        out += geranium((0.340, 1.950, -0.150 + (0.180 if near else 0.500)*k), 0.110 if near else 0.140, 7) if near else turned((0.340, 1.955, -0.120 + 0.460*k), ((0.0, 0.10), (0.12, 0.13), (0.19, 0.05)), 5, ((0x3F7A35, 'leaf'), (0xD2342B, 'leaf'))[k % 2], (False, True))
    gx, gz = -0.200, -1.750
    y = roof_y(gx)
    out += turned((gx, y + 0.030, gz), ((0.0, 0.034), (0.420, 0.135)), n, lambda i, k: (0xE4572B, 'paint')) + block((gx, y + 0.024, gz), (0.260, 0.060, 0.260), OAK3, 'b')
    out += geranium((gx, y + 0.430, gz), 0.165, 8 if near else 5) if near else turned((gx, y + 0.430, gz), ((0.0, 0.12), (0.12, 0.17), (0.24, 0.06)), 5, (0x3F7A35, 'leaf'), (False, True))
    if not near:
        return out
    out += turned((gx, y + 0.030, gz), ((0.170, 0.0765), (0.270, 0.1010)), n, WHITE)            # the cone still has its stripe
    for z in (1.10, 1.75, 2.40, 2.95):
        out += block((0.500, 1.885, z), (0.230, 0.014, 0.030), OAK2, 'b')
    F = lambda t, h, r: (cx + r*cos(t), roof_y(cx) + h, cz + r*sin(t))
    out += cord([F(0.0, 0.215, 0.080), F(0.0, 0.330, 0.115), (cx, roof_y(cx) + 0.385, cz), F(pi, 0.330, 0.115), F(pi, 0.215, 0.080)], 0.009, 5, BRASS) + cord([F(-1.57, 0.090, 0.115), F(-1.57, 0.170, 0.190), F(-1.57, 0.300, 0.245)], (0.024, 0.017, 0.013), 6, BOTTLE, (False, True))
    for k in range(8):                                                                          # roses round its middle
        t = tau*(k + 0.5)/8
        w = (cos(t), 0.0, sin(t))
        c, s = add((cx, roof_y(cx) + 0.075, cz), w, 0.1235), (-sin(t), 0.0, cos(t))
        out += panel([add(add(c, s, 0.024*cos(tau*j/5)), UP, 0.024*sin(tau*j/5)) for j in range(5)], w, CREAM if k % 2 else (0xF6CB45, 'paint'))
    for (x, z, t), key in zip(((-0.250, 2.720, 0.3), (-0.300, 3.180, -0.2), (-0.230, 2.950, 0.1)), ((0x2B2D31, 'matte'), (0x33363B, 'matte'), (0x27292C, 'matte'))):      # coal, two sacks and one on top
        b = roof_y(x) - 0.01 + (0.150 if z == 2.950 else 0.0)
        out += loft([[(x + r*cos(tau*(k + 0.5)/7 + t)*0.24, b + h, z + r*sin(tau*(k + 0.5)/7 + t)*0.29) for k in range(7)] for h, r in ((0.0, 0.84), (0.070, 1.0), (0.130, 0.80), (0.165, 0.40))], key, (False, True))
    # blue and white deckchair, folded flat, and his mug on the hatch
    for k in range(7):
        out += block((0.060 + 0.048*(k - 3), 1.912, 2.050), (0.048, 0.030, 0.920), BLUE if k % 2 else WHITE, 'b')
    for x in (-0.115, 0.235):
        out += block((x, 1.912, 2.050), (0.028, 0.044, 1.120), OAK, 'b')
    out += turned((0.240, 1.965, -4.330), ((0.0, 0.040), (0.090, 0.043)), 9, (0xE9EEF0, 'paint')) + turned((0.240, 1.965, -4.330), ((0.070, 0.041), (0.071, 0.008)), 9, (0x5B3418, 'paint'), (False, True)) + cord([(0.281, 2.035, -4.330), (0.312, 2.020, -4.330), (0.306, 1.988, -4.330), (0.280, 1.982, -4.330)], 0.006, 4, BLUE)
    return out + cord([(0.055*sin(tau*k/10), 1.895 + 0.055 + 0.055*cos(tau*k/10), -0.600) for k in range(11)], 0.009, 4, STEEL)      # ring for a centre line


def far(lod):
    out = both(bar((0.735, 1.846, -5.12), (0.735, 1.846, 4.94), 0.038, 0.050, CREAM)[:4])
    return out + block((-0.420, 2.100, 1.500), (0.140, 0.560, 0.140), IRON, 'b') + block((0, 1.930, -4.060), (0.800, 0.070, 0.860), BURG, 'bkf') + block((0, 1.000, -7.600), (0.05, 0.700, 0.05), IRON, 'btk')


def longstay(a, lod):
    a.asset('longstay', lod)
    out, rub, top = hull(lod)
    out += decks(lod, top) + cabin(lod) + livery(lod) + sign(lod)
    out += far(lod) if lod == 2 else doors(lod) + edges(lod, rub, top) + stern_gear(lod) + bow_gear(lod) + on_top(lod)
    send(a, out)


def create(a):
    for lod in (0, 1, 2):
        longstay(a, lod)
