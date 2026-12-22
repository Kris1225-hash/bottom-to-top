"""Hard Shoulder FM · group 95 · thrift. SEA THRIFT, PQ 64: eleven metres of Cornish netter in the wrong pink.

One model, seathrift. Metres, +Y up, +Z bow, +X starboard, origin on the waterline amidships. Z -5.50 (rudder) to +5.50 (stem head), beam 3.70 over
the rail, draught 1.18, mast 4.92, mizzen 4.33, radio whip 6.05. The pink stops at y 0.10, so 10 cm of antifoul shows above the water.

PARTS           pivot                    levels    rides on
  bow           0, 0, 0                  0 1 2     itself: everything with z above 0. Hold, hatch, mast, boom, hauler, nets, fish, foredeck
  stern         0, 0, 0                  0 1 2     itself: everything with z below 0. Engine, wheelhouse, cupboard, screw, rudder, mizzen, boots
  bowmarks      0, 0, 0                  0 1       bow: her half of the chalk line (z 0.002 to 0.034), and the FRONT boards, both sides
  aftmarks      0, 0, 0                  0 1       stern: the other half, and the BACK boards
  bunting       0, 4.775, 1.906          0 1 2     bow: stem, masthead, boom end
  flag          0, 4.055, -4.421         0 1 2     stern: her own pennant at the mizzen head. The pivot is on the mast, so swing it about y
  locking1      1.771, 1.190, 0.240      0 1       bow: chain and padlock on the starboard midships cleat
  locking2      1.770, 1.160, -0.240     0 1       stern: the other owner's. Both are in one close shot, either side of the line
Nothing crosses z 0. The two halves meet there face to face with sawn plank edges, frames, floors, beams and a bulkhead each (z 2.40 and -3.10).
The hold and engine room go down to y -0.60, so keep the water plane out of them when she is in two pieces.

FOUR SCENES     this morning: all but the two locks.    chained up: bow, stern, flag, locking1, locking2, and the marks if you like, they clear.
                sawn in half: move bow (+bowmarks) and stern (+aftmarks, flag) apart along z, no bunting.    whole again: bow, stern, flag.

LETTERING       Frames are (middle; right; up; out). Text runs along right. Both hull panels are dead flat at levels 0 and 1. Sit letters 8 mm out.
  SEA THRIFT stbd   1.2838, 1.4635, 3.1966;  -0.2759, 0.2268, 0.9340;   0.3126, 0.9401, -0.1360;   0.9089, -0.2545, 0.3303    clear 1.04 x 0.26
             port  -1.2838, 1.4635, 3.1966;  -0.2759, -0.2268, -0.9340; -0.3126, 0.9401, -0.1360; -0.9089, -0.2545, 0.3303    three thrifts each side of it
  PQ 64      stbd   1.5135, 0.5125, 1.8500;  -0.2530, 0, 0.9675;        0.1424, 0.9891, 0.0373;    0.9569, -0.1472, 0.2503    clear 1.10 x 0.54
             port  -1.5135, 0.5125, 1.8500;  -0.2530, 0, -0.9675;      -0.1424, 0.9891, 0.0373;   -0.9569, -0.1472, 0.2503
  FRONT      stbd   1.8087, 1.0048, 0.7344;  -0.0434, 0.1012, 0.9939;   0.0888, 0.9913, -0.0970;   0.9951, -0.0840, 0.0520    clear 0.49 x 0.19, chalk
  BACK       stbd   1.8228, 0.9155, -0.7326;  0.0047, 0.0252, 0.9997;   0.0388, 0.9989, -0.0254;   0.9992, -0.0389, -0.0037   clear 0.49 x 0.19, chalk
             Port of any starboard frame: turn over x in the middle, up and out; keep x and turn over y and z in right.
OTHER POINTS    boom light: lens at 0, 2.890, 0.135 looking down.  masthead light 0, 4.630, 1.993.  side lights 0.829, 2.235, -1.772 green, and red to port.
                ropes: bow fairleads +-0.834, 2.060, 4.373; bitts 0, 1.510, 3.860; midships cleats +-1.771, 1.262, +-0.240; quarter fairleads +-1.404, 1.345, -4.640.
                stove smoke -0.520, 2.810, -2.560.  exhaust 0.520, 3.430, -3.410.  wheel 0, 1.300, -1.770, someone steering stands at 0, 0.640, -2.150.
                tea cupboard: four small gloss doors facing starboard at x -0.520, the upper after one missing, hole centre -0.520, 1.8375, -2.7375. It is
                straight across from the after starboard window. tallydoor (group 96) fits: origin at -0.521, 1.685, -2.7375, yaw -90 degrees, so its +Z looks
                to port and its +X to the bow, hinge on the after side. Tallies inside, pull out, which is how she would want it once the boat is hers.
anchors() at the bottom gives the same points from the same sums, port side included, if you would rather not copy numbers.

LEVELS          About 15210 near (Astra's draft bake was 15268, before the cupboard got its other three doors), 2670 middle, 520 far. Counted by hand, not baked.
"""
from math import cos, sin, sqrt, pi, tau, radians

NAME = 'seathrift'
UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)

# paint and what is under it
PINK, PINK2, PINK3, PINK4 = (0xF29BB5, 'paint'), (0xE98BA8, 'paint'), (0xF6ADC3, 'paint'), (0xE7A3B4, 'paint')
OLDRED, PRIMER, BARE, FOUL, FOUL2, WEED = (0xA8443C, 'matte'), (0x9DA5A2, 'matte'), (0xB99B78, 'matte'), (0x3B2A2C, 'matte'), (0x4A3234, 'matte'), (0x3F5238, 'matte')
WHITE, WHITE2, CREAM, CREAM2, CREAM3 = (0xF1EEE4, 'paint'), (0xDAD6C9, 'paint'), (0xEBDDB9, 'paint'), (0xDBCAA0, 'paint'), (0xF3E8CC, 'paint')
CAULK, TAR, RUST, RUST2, SAWN, SAWN2, OAK, OAK2, OAK3 = (0x6E3B49, 'matte'), (0x1E2122, 'matte'), (0x9B5128, 'matte'), (0x7C3F22, 'matte'), (0xDDB882, 'matte'), (0xCDA46C, 'matte'), (0x8A6A48, 'matte'), (0x75583B, 'matte'), (0x9C7C58, 'matte')
STEEL, STEEL2, IRON, BRASS, BRONZE, LEAD = (0x9AA6A8, 'metal'), (0x6C787B, 'metal'), (0x3C4448, 'metal'), (0xC79E45, 'metal'), (0x9A7238, 'metal'), (0x7F8788, 'metal')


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
        d = dot(m, sub(p[3], p[0]))/(sqrt(dot(m, m)) or 1.0)
        if abs(d) > 2e-5:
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


def sheet(lines, toward, key):
    """Strips between open lines of points. toward is a direction, or toward(middle of a panel). key is a finish or key(i, k)."""
    pick, look = key if callable(key) else (lambda i, k: key), toward if callable(toward) else (lambda m: toward)
    out = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(len(p) - 1):
            pts = [p[k], p[k + 1], q[k + 1], q[k]]
            out += panel(pts, look(middle(pts)), pick(i, k))
    return out


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def prism(x0, x1, side, key, ends=(True, True), skip=()):
    """A (z, y) outline carried across from x0 to x1. key is a finish or key(k) for the edge from point k."""
    pick = key if callable(key) else (lambda k: key)
    side = list(side)
    s = 1 if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(side, side[1:] + side[:1])) > 0 else -1
    out = []
    for k, (p, q) in enumerate(zip(side, side[1:] + side[:1])):
        if k not in skip:
            out += panel([(x0, p[1], p[0]), (x1, p[1], p[0]), (x1, q[1], q[0]), (x0, q[1], q[0])], (0, -s*(q[0] - p[0]), s*(q[1] - p[1])), pick(k))
    for on, x, way in ((ends[0], x0, x0 - x1), (ends[1], x1, x1 - x0)):
        if on:
            out += panel([(x, y, z) for z, y in side], (way, 0, 0), pick(-1))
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
            look = add((away[0]*(h1 - h0), away[1]*(h1 - h0), away[2]*(h1 - h0)), d, r0 - r1)
            out += panel([loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]], look, pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub((0, 0, 0), d), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], d, pick(len(rows) - 2, 0))
    return out


def rod(p, q, r, n, key, ends=(False, False), r1=None, turn=0.0):
    d = sub(q, p)
    return turned(p, d, ((0, r), (sqrt(dot(d, d)), r if r1 is None else r1)), n, key, ends, turn)


def cord(line, r, n, key, shut=False, ends=(False, False), turn=0.0, wide=1.0, flat=None):
    """Rope, hose or bar of n sides through a line of points. shut joins it into a hoop (flat is the way that hoop faces), wide flattens it,
    a list of radii tapers it."""
    loops, m, e = [], len(line), None
    radii = r if isinstance(r, (tuple, list)) else [r]*m
    for i, (p, r) in enumerate(zip(line, radii)):
        a, b = (line[i - 1], line[(i + 1) % m]) if shut else (line[max(i - 1, 0)], line[min(i + 1, m - 1)])
        d = unit(sub(b, a))
        e = flat or e
        e = unit(add(e, d, -dot(e, d)) if e and (flat or not shut) else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))
        f = cross(d, e)
        loops.append([add(add(p, e, wide*r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)])
    return loft(loops + loops[:1] if shut else loops, key, ends)


def mirrored(pieces):
    return [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


def flip(pieces):
    """The same faces looking the other way, for the insides of things."""
    return [(list(reversed(pts)), key) for pts, key in pieces]


def placed(pieces, to, yaw=0.0, pitch=0.0, roll=0.0):
    """Work made about the origin: rolled about z, pitched about x, turned about y, set down at to. Negative pitch lifts the +z end."""
    cy, sy, cp, sp, cr, sr = cos(yaw), sin(yaw), cos(pitch), sin(pitch), cos(roll), sin(roll)

    def go(p):
        x, y, z = p[0]*cr - p[1]*sr, p[0]*sr + p[1]*cr, p[2]
        y, z = y*cp - z*sp, y*sp + z*cp
        return (to[0] + x*cy + z*sy, to[1] + y, to[2] - x*sy + z*cy)
    return [([go(p) for p in pts], key) for pts, key in pieces]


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
# lines. Every plank, rail, rib and letter on this boat is measured from these
# ----------------------------------------------------------------------------
LINE = 0.10                                                                                    # where the pink stops and the antifoul starts
# station: rabbet height, half beam at LINE, at the rubbing strake, at the sheer, height of the sheer, height of the strake, round in the topside, V in the bottom
LINES = {-5.5: (-0.18, 0.920, 1.150, 1.190, 1.340, 0.985, 0.030, 0.30), -4.7: (-0.58, 1.190, 1.400, 1.435, 1.250, 0.895, 0.026, 0.55), -3.7: (-0.84, 1.450, 1.600, 1.632, 1.160, 0.805, 0.020, 0.36),
         -2.5: (-0.92, 1.640, 1.735, 1.762, 1.098, 0.750, 0.014, 0.16), -1.2: (-0.93, 1.720, 1.785, 1.800, 1.078, 0.732, 0.010, 0.06), 0.0: (-0.92, 1.730, 1.785, 1.800, 1.120, 0.770, 0.008, 0.06),
         1.2: (-0.90, 1.620, 1.740, 1.780, 1.230, 0.880, 0.000, 0.16), 2.5: (-0.82, 1.280, 1.4323, 1.5331, 1.450, 1.090, 0.000, 0.45), 3.9: (-0.66, 0.660, 1.016, 1.1224, 1.800, 1.420, 0.000, 0.80),
         4.4: (-0.58, 0.420, 0.750, 0.865, 1.965, 1.575, 0.000, 0.95), 4.9: (-0.56, 0.215, 0.440, 0.545, 2.130, 1.730, 0.000, 1.00), 5.5: (-0.55, 0.070, 0.070, 0.070, 2.340, 1.930, 0.000, 1.00)}
STEM = ((-0.55, 4.12), (-0.30, 4.42), (0.10, 4.73), (0.80, 5.00), (1.40, 5.18), (1.93, 5.315), (2.34, 5.42))        # inside edge of the stem, (y, z)
AFT, FORE = (-5.5, -5.1, -4.7, -4.2, -3.7, -3.1, -2.5, -1.85, -1.2, -0.6, 0.0), (0.0, 0.6, 1.2, 2.5, 3.9, 4.4, 4.9, 5.5)
BILGE, TOPS, WALE = (0.0, 0.30, 0.60, 0.84), (0.0, 0.25, 0.50, 0.75), (0.0, 0.5, 1.0)          # rows of planks: bottom, topside, bulwark


def table(rows, t):
    if t <= rows[0][0]:
        return rows[0][1]
    for (a, u), (b, v) in zip(rows, rows[1:]):
        if t <= b:
            return u + (v - u)*(t - a)/(b - a)
    return rows[-1][1]


def station(s):
    """The numbers for any station, faired between the given ones. From 1.2 to 3.9 it stays dead straight, because that is where the lettering goes."""
    if s in LINES:
        return LINES[s]
    keys = sorted(LINES)
    i = max(k for k in range(len(keys) - 1) if keys[k] <= s)
    a, b = keys[i], keys[i + 1]
    p, q, t = LINES[a], LINES[b], (s - a)/(b - a)
    if 1.2 <= a < 3.9:
        return mix(p, q, t)
    o, r = LINES[keys[max(i - 1, 0)]], LINES[keys[min(i + 2, len(keys) - 1)]]
    out = []
    for w, x, y, z in zip(o, p, q, r):
        m0 = (y - w)/(b - keys[max(i - 1, 0)])*(b - a)
        m1 = (z - x)/(keys[min(i + 2, len(keys) - 1)] - a)*(b - a)
        out.append(x*(2*t**3 - 3*t*t + 1) + m0*(t**3 - 2*t*t + t) + y*(3*t*t - 2*t**3) + m1*(t**3 - t*t))
    return tuple(out)


def raked(s, y):
    """Where a point at height y on station s really sits along the boat: the ends lean, the middle does not."""
    if s > 3.9:
        return s + (table(STEM, y) - s if s == 5.5 else {4.4: 0.28, 4.9: 0.62}.get(s, 0.62*(s - 3.9))*(table(STEM, y) - 5.42))
    if s < -4.2:
        return s + (-4.2 - s)/1.3*(0.15 + 0.08*(1.34 - y))                                     # straight in y, so the transom is one flat plane
    return s


def at(s, band, t, inset=0.0):
    """Point on the starboard side: band 'bilge' (rabbet to LINE), 'tops' (LINE to the strake) or 'wale' (strake to the sheer), t up it."""
    yk, xw, xr, xs, ys, yr, bulge, vee = station(s)
    if band == 'bilge':
        a = t*pi/2
        x, y = 0.080 + (xw - 0.080)*(sin(a)*(1 - vee) + t*vee), yk + (LINE - yk)*((1 - cos(a))*(1 - vee) + t*vee)
    elif band == 'tops':
        x, y = xw + (xr - xw)*t + 4*bulge*t*(1 - t), LINE + (yr - LINE)*t
    else:
        x, y = xr + (xs - xr)*t, yr + (ys - yr)*t
    return (max(x - inset, 0.0), y, raked(s, y))


ROWS = [('bilge', t) for t in BILGE] + [('tops', t) for t in TOPS] + [('wale', t) for t in WALE]


def side_of(pieces):
    return pieces + mirrored(pieces)


def planking(stations, near=True):
    """Outside of the hull, starboard. Strakes run with the sheer, and no two have weathered alike."""
    lines = [[at(s, *row) for s in stations] for row in ROWS]
    mend = {(5, 2.5): PINK4, (4, -2.5): PRIMER, (6, -1.2): PINK4, (8, 0.6): PINK4, (4, 1.2): PINK2, (7, -4.7): PINK4}

    def tone(i, k):
        s = stations[k]
        if i < 4:
            return WEED if i == 3 and (k*5 + 2) % 7 == 0 else FOUL2 if (i + 2*k) % 5 == 0 else FOUL
        return mend.get((i, s)) or (PINK, PINK2, PINK, PINK3, PINK, PINK2, PINK3)[(3*i + 2*k) % 7]
    look = lambda m: (max(m[0], 0.05), -0.35 if m[1] < 0 else 0.0, 0.25*m[2]/5.5)
    out = sheet(lines, look, tone)
    if near:                                                                                   # caulking between the planks, and the odd butt where one was replaced
        for band, t in (('tops', 0.25), ('tops', 0.5), ('tops', 0.75), ('wale', 0.5)):
            for s0, s1 in zip(stations, stations[1:]):
                if (band, s0) in (('wale', 2.5), ('tops', 1.2)):                               # her name and her number go here, so the seams stop short of them
                    continue
                p, q = at(s0, band, t, -0.006), at(s1, band, t, -0.006)
                out += panel([add(p, UP, -0.007), add(q, UP, -0.007), add(q, UP, 0.007), add(p, UP, 0.007)], (1, 0, 0), CAULK)
        for s0, s1 in zip(stations, stations[1:]):                                             # a white boot-top, wider at the bow, gone altogether where the punt rubs
            if s0 not in (-3.1, 0.6):
                out += panel([at(s0, 'tops', 0.0, -0.005), at(s1, 'tops', 0.0, -0.005), at(s1, 'tops', 0.05, -0.005), at(s0, 'tops', 0.05, -0.005)], (1, 0, 0), WHITE2)
        for s, band, t in ((-3.4, 'tops', 0.25), (-1.5, 'tops', 0.5), (0.85, 'tops', 0.0), (-0.4, 'wale', 0.0), (3.1, 'tops', 0.25), (-4.4, 'tops', 0.5), (-2.1, 'wale', 0.5)):
            if stations[0] <= s <= stations[-1]:
                e = 0.25 if band == 'tops' else 0.5
                p, q = on_plank(stations, s, band, t), on_plank(stations, s, band, t + e)
                out += panel([add(p, FRONT, -0.005), add(p, FRONT, 0.005), add(q, FRONT, 0.005), add(q, FRONT, -0.005)], (1, 0, 0), CAULK)
    return out


def on_plank(stations, s, band, t, off=0.006):
    """A point on the hull as it is actually faceted, off proud of it, for anything painted, nailed or streaked on the outside."""
    k = max(i for i in range(len(stations) - 1) if stations[i] <= s)
    a, b = stations[k], stations[k + 1]
    u = (s - a)/(b - a)
    return add(mix(at(a, band, t), at(b, band, t), u), RIGHT, off)


def transom(rows=ROWS):
    """Flat across the back and planked like the rest of her."""
    pts, under = [at(-5.5, *row) for row in rows], sum(1 for band, t in rows if band == 'bilge')
    out = []
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        out += panel([p, (-p[0], p[1], p[2]), (-q[0], q[1], q[2]), q], REAR, FOUL if i < under else PINK2 if i % 2 else PINK)
    return out


def backbone(fore, near=True):
    """Keel, forefoot and stem, or keel, deadwood, sternpost and shoe. One heavy piece of oak each side of the cut."""
    if fore:
        side = [(0.0, -0.86), (0.0, -1.10), (1.2, -1.08), (2.5, -1.03), (3.5, -0.94), (4.02, -0.78), (4.34, -0.52), (4.60, -0.20), (4.82, 0.10), (5.08, 0.80), (5.26, 1.40), (5.395, 1.93), (5.500, 2.36), (5.500, 2.52),
                (5.380, 2.54), (5.345, 2.30), (5.24, 1.90), (5.10, 1.38), (4.92, 0.78), (4.64, 0.10), (4.33, -0.28), (4.02, -0.48), (2.5, -0.74), (1.2, -0.82)]
        tone = lambda k: SAWN if k == 0 else WHITE if 11 <= k <= 14 else PINK2 if 8 <= k <= 18 else FOUL
        return prism(-0.080, 0.080, side, tone, (False, False)) + [piece for x, way in ((0.080, RIGHT), (-0.080, LEFT)) for piece in stem_cheeks(x, way, side)]
    side = [(0.0, -0.86), (-1.2, -0.87), (-2.5, -0.86), (-3.7, -0.78), (-4.34, -0.62), (-4.50, -0.30), (-4.62, -0.24), (-4.62, -0.98), (-4.98, -1.02), (-4.98, 0.02), (-5.16, 0.06), (-5.16, -1.18), (-3.7, -1.17), (-2.5, -1.15), (-1.2, -1.12), (0.0, -1.10)]
    return prism(-0.080, 0.080, side, lambda k: SAWN if k == 15 else FOUL2 if k in (11, 12, 13) else FOUL, (True, True))


def stem_cheeks(x, way, side):
    """The sides of the stem, cut where the colours change so the paint line carries right round the bow."""
    out = []
    for lo, hi, key in ((0, 8, FOUL), (8, 11, PINK2), (11, 14, WHITE)):
        a = side[lo:hi + 1]
        b = {0: side[19:24], 8: side[16:20], 11: side[14:17]}[lo]
        out += panel([(x, y, z) for z, y in a + b], way, key)
    return out


# ----------------------------------------------------------------------------
# rails, deck and bulwarks
# ----------------------------------------------------------------------------
DECK = ((-5.5, 0.800), (-4.7, 0.735), (-3.7, 0.660), (-2.5, 0.595), (-1.2, 0.560), (0.0, 0.565), (1.2, 0.635), (2.5, 0.800), (3.9, 1.090), (4.4, 1.215), (4.9, 1.350), (5.5, 1.520))
SHELL = 0.055                                                                                  # thickness of plank and frame together at the bulwark, and of the planking at the cut


def wide(s, y):
    """Half breadth of the outside of the hull at height y on a station."""
    yk, xw, xr, xs, ys, yr, bulge, vee = station(s)
    if y >= yr:
        return xr + (xs - xr)*(y - yr)/(ys - yr)
    t = max(0.0, (y - LINE)/(yr - LINE))
    return xw + (xr - xw)*t + 4*bulge*t*(1 - t)


def deck_at(s, share, lift=0.0):
    """Point on the deck, share of the way from the middle (0) to the starboard bulwark (1). It is cambered, so water runs off."""
    y = table(DECK, s)
    x = max(wide(s, y) - SHELL, 0.03)*share
    return (x, y + 0.055*(1 - share*share) + lift, raked(s, y))


def deck_y(x, z):
    """Height of the deck under any point, for standing things on it."""
    y = table(DECK, z)
    return y + 0.055*(1 - (x/max(wide(z, y) - SHELL, 0.03))**2)


def run(stations, where, section, key, ends=(None, None)):
    """A moulding carried along the side. section is (out, up) points from the line where(s); ends are finishes for its two cut ends."""
    loops = [[(where(s)[0] + u, where(s)[1] + v, where(s)[2]) for u, v in section] for s in stations]
    out = loft(loops, key)
    for loop, end, way in ((loops[0], ends[0], REAR), (loops[-1], ends[1], FRONT)):
        if end:
            out += panel(loop, way, end)
    return out


def rails(stations, fore):
    """White capping, worn through to oak where the nets go over, and a heavy belting with the paint knocked off the middle of it."""
    cut = (SAWN, None) if fore else (WHITE2, SAWN)
    worn = lambda i: stations[i] in (0.6, 0.0) and fore
    cap = run(stations, lambda s: at(s, 'wale', 1.0), ((0.045, -0.012), (0.045, 0.036), (0.030, 0.052), (-0.098, 0.052), (-0.112, 0.040), (-0.112, -0.012)),
              lambda i, k: OAK3 if worn(i) and k in (1, 2) else WHITE2 if k in (0, 5) or (i*3 + k) % 11 == 0 else WHITE, cut)
    belt = run(stations, lambda s: at(s, 'tops', 1.0), ((-0.010, 0.060), (0.026, 0.050), (0.045, 0.018), (0.045, -0.018), (0.026, -0.050), (-0.010, -0.060)),
               lambda i, k: None if k == 5 else BARE if k == 2 and i % 3 != 1 else IRON if k == 2 else WHITE2 if k > 2 else WHITE, cut)
    return cap + belt


def bulwarks(stations, fore):
    """Inside of the rail: pale boards, a timberhead every couple of feet, a scupper under each and a stain below that."""
    top = lambda s: (wide(s, station(s)[4]) - SHELL, station(s)[4] - 0.012, raked(s, station(s)[4]))
    low = lambda s: deck_at(s, 1.0, 0.0)
    out = sheet([[low(s) for s in stations], [mix(low(s), top(s), 0.16) for s in stations], [top(s) for s in stations]], (-1, 0, 0), lambda i, k: TAR if i == 0 else CREAM2 if k % 3 == 1 else CREAM)
    heads = (0.42, 1.02, 1.62, 2.22, 2.82, 3.42, 4.02) if fore else (-0.42, -1.02, -1.62, -2.22, -2.82, -3.42, -4.02, -4.62)
    for i, s in enumerate(heads):
        p, q = low(s), top(s)
        out += loft([[(x + dx, y, z + dz) for dx, dz in ((0.004, -0.040), (0.004, 0.040), (-0.070, 0.032), (-0.070, -0.032))] for x, y, z in (p, q)], lambda _, k: None if k == 0 else WHITE2 if k == 2 else CREAM2)
    return out


def scuppers(stations, fore):
    """Freeing ports through the bulwark, and what sixty winters have run down from them. Drawn on the outside."""
    out = []
    for i, s in enumerate((0.72, 3.32) if fore else (-0.72, -1.92, -3.12, -4.32)):              # none between 1.2 and 2.5: that is PQ 64's
        y = table(DECK, s) + 0.055
        k = max(j for j in range(len(stations) - 1) if stations[j] <= s)
        hull = lambda z, h, off: add(mix((wide(stations[k], h), h, raked(stations[k], h)), (wide(stations[k + 1], h), h, raked(stations[k + 1], h)), (z - stations[k])/(stations[k + 1] - stations[k])), RIGHT, off)
        out += panel([hull(s - 0.13, y - 0.030, 0.012), hull(s + 0.13, y - 0.030, 0.012), hull(s + 0.13, y + 0.034, 0.012), hull(s - 0.13, y + 0.034, 0.012)], RIGHT, TAR)
        low = y - 0.027
        for z0, z1, h, key in ((-0.10, -0.045, 0.24, RUST), (-0.02, 0.055, 0.38, RUST2), (0.07, 0.105, 0.17, RUST)):
            h = h*(1 + 0.25*sin(3.1*i + 40*z0))
            out += panel([hull(s + z0, low, 0.017), hull(s + z1, low, 0.017), hull(s + 0.6*z1 + 0.3*z0, low - 0.62*h, 0.012), hull(s + 0.5*(z0 + z1), low - h, 0.012), hull(s + 0.7*z0 + 0.3*z1, low - 0.55*h, 0.012)], RIGHT, key)
    return out


def deck(stations, fore):
    """Laid deck, planks alternately scrubbed and forgotten, a wet dark margin round the edge."""
    shares = (0.0, 0.17, 0.34, 0.51, 0.68, 0.86, 1.0)
    lines = [[deck_at(s, h) for s in stations] for h in shares]
    return sheet(lines, UP, lambda i, k: OAK2 if i == 5 else (0xA99B80, 'matte') if (i + k) % 3 == 0 else (0x9A8B70, 'matte') if (2*i + k) % 3 == 0 else (0xB3A68C, 'matte'))


# ----------------------------------------------------------------------------
# the cut. She is properly built, so she is properly built when you look inside
# ----------------------------------------------------------------------------
def lining(s, i, d, rows=ROWS):
    """Point d inside the planking on row i of a station, square to the plank."""
    p, a, b = at(s, *rows[i]), at(s, *rows[max(i - 1, 0)]), at(s, *rows[min(i + 1, len(rows) - 1)])
    n = unit((-(b[1] - a[1]), b[0] - a[0], 0.0))
    return (max(p[0] + d*n[0], 0.03), p[1] + d*n[1], p[2])


def inside(fore):
    """Everything the saw finds on one side of the line: sawn planks, frames, floors, beams, and a bulkhead further in."""
    way, sign, wall = (REAR, 1, 2.40) if fore else (FRONT, -1, -3.10)
    top = 7                                                                                    # rows that stay below the deck; under() closes the last gap up to it
    out = []

    def under(s, d):
        h = table(DECK, s) - 0.045
        return (wide(s, h) - d, h, raked(s, h))
    for i in range(len(ROWS) - 1):                                                             # the raw edge of every plank, with a dark seam between
        p, q = at(0.0, *ROWS[i]), at(0.0, *ROWS[i + 1])
        r, t = lining(0.0, i, SHELL), lining(0.0, i + 1, SHELL)
        out += panel([p, mix(p, q, 0.965), mix(r, t, 0.965), r], way, SAWN if i % 2 else SAWN2) + panel([mix(p, q, 0.965), q, t, mix(r, t, 0.965)], way, TAR)
    y = table(DECK, 0.0)
    edge = wide(0.0, y) - SHELL
    out += panel([(x, h, 0.0) for x, h in ((0.0, y + 0.055), (0.5*edge, y + 0.041), (edge, y), (edge, y - 0.045), (0.5*edge, y - 0.004), (0.0, y + 0.010))], way, SAWN)
    # skin inside, down to the bulkhead
    ss = (0.0, 0.6*sign, 1.2*sign, 1.85*sign, wall)
    out += sheet([[lining(s, i, SHELL) for s in ss] for i in range(top)] + [[under(s, SHELL) for s in ss]], lambda m: (-1, 0.5 if m[1] < 0 else 0, 0), lambda i, k: OAK2 if i < 2 else OAK if (i + k) % 2 else OAK3)
    out += panel([lining(wall, i, SHELL) for i in range(top)] + [under(wall, SHELL), (0.0, table(DECK, wall) + 0.01, wall), (0.0, -0.70, wall)], way, CREAM2 if fore else (0x8FA09B, 'paint'))
    for s in (0.26, 0.78, 1.30, 1.82):                                                         # frames
        s *= sign
        rib = [[add(lining(s, i, d), FRONT, dz) for d, dz in ((SHELL, -0.036), (SHELL + 0.075, -0.030), (SHELL + 0.075, 0.030), (SHELL, 0.036))] for i in (0, 1, 2, 3, 5)]
        rib.append([add(under(s, d), FRONT, dz) for d, dz in ((SHELL, -0.036), (SHELL + 0.075, -0.030), (SHELL + 0.075, 0.030), (SHELL, 0.036))])
        out += loft(rib, lambda i, k: None if k == 3 else SAWN2 if k == 1 else OAK3)
        b = table(DECK, s)
        out += block(0.0, wide(s, b) - SHELL, b - 0.140, b - 0.020, s - 0.045, s + 0.045, OAK3, 'lru')                                 # deck beam over each
        foot = [(0.0, -0.80), lining(s, 0, SHELL)[:2], lining(s, 1, SHELL)[:2], (lining(s, 1, SHELL)[0], -0.60), (0.0, -0.60)]      # and a floor across the keel
        for z, look in ((s - 0.040, REAR), (s + 0.040, FRONT)):
            out += panel([(x, h, z) for x, h in foot], look, OAK)
        out += panel([(x, -0.60, z) for x, z in ((0.0, s - 0.040), (foot[3][0], s - 0.040), (foot[3][0], s + 0.040), (0.0, s + 0.040))], UP, OAK3)
    return out


def keelson(fore):
    """On the middle line, so it is not mirrored."""
    z0, z1 = (0.0, 2.40) if fore else (-3.10, 0.0)
    out = block(-0.090, 0.090, -0.88, -0.56, z0, z1, OAK2, 'd' + ('f' if fore else 'b'))
    return [(pts, SAWN if abs(middle(pts)[2]) < 1e-6 else key) for pts, key in out]


# ----------------------------------------------------------------------------
# wheelhouse. All of it on the stern half, over the engine
# ----------------------------------------------------------------------------
GLASS, FRAME, PINE, PINE2, MUG, TIN, TIN2 = (0x2E4A50, 'window'), (0x8C5E36, 'paint'), (0xC59A62, 'matte'), (0xA97F4C, 'matte'), ((0xE9E3D2, 'paint'), (0x2F6E8E, 'paint'), (0xC64A3A, 'paint')), (0x1F6A60, 'paint'), (0xD9A23A, 'paint')
CORNERS = ((0.360, -1.420), (0.790, -1.700), (0.790, -3.400))                                  # starboard half in plan, front to back
SILL, HEAD, EAVES, FOOT = 1.600, 2.130, 2.360, 0.540


def face_of(A, B):
    """Wall between two (x, z) points: M(u, y, d) with u from A, y up and d outwards, and the wall's length. Outwards is to the right, going from A to B seen from above."""
    L = sqrt((B[0] - A[0])**2 + (B[1] - A[1])**2)
    ux, uz = (B[0] - A[0])/L, (B[1] - A[1])/L
    return (lambda u, y, d=0.0: (A[0] + u*ux - d*uz, y, A[1] + u*uz + d*ux)), L, (-uz, 0.0, ux)


def glazed(A, B, holes, pane=GLASS):
    """One wall: battered cream boards below, windows (u0, u1) in varnished frames above, a moulding between."""
    M, L, out_ = face_of(A, B)
    us, out = sorted({0.0, L} | {u for h in holes for u in h}), []
    for u0, u1 in zip(us, us[1:]):
        mid = (u0 + u1)/2
        for y0, y1, key in ((FOOT, 0.760, CREAM2), (0.760, SILL, CREAM), (SILL, HEAD, CREAM3), (HEAD, EAVES, CREAM3)):
            if y0 == SILL and any(h0 < mid < h1 for h0, h1 in holes):
                continue
            out += panel([M(u0, y0), M(u1, y0), M(u1, y1), M(u0, y1)], out_, key)
    for h0, h1 in holes:
        outer, inner = [(h0 - 0.034, SILL - 0.034), (h1 + 0.034, SILL - 0.034), (h1 + 0.034, HEAD + 0.034), (h0 - 0.034, HEAD + 0.034)], [(h0, SILL), (h1, SILL), (h1, HEAD), (h0, HEAD)]
        for k in range(4):
            j = (k + 1) % 4
            out += panel([M(*outer[k], 0.022), M(*outer[j], 0.022), M(*inner[j], 0.022), M(*inner[k], 0.022)], out_, FRAME)
            out += panel([M(*outer[k], 0.022), M(*outer[j], 0.022), M(*outer[j], 0.0), M(*outer[k], 0.0)], sub(M((outer[k][0] + outer[j][0])/2, (outer[k][1] + outer[j][1])/2), M((h0 + h1)/2, (SILL + HEAD)/2)), FRAME)
            out += panel([M(*inner[k], 0.022), M(*inner[j], 0.022), M(*inner[j], -0.030), M(*inner[k], -0.030)], sub(M((h0 + h1)/2, (SILL + HEAD)/2), M((inner[k][0] + inner[j][0])/2, (inner[k][1] + inner[j][1])/2)), FRAME)
        out += panel([M(u, y, -0.012) for u, y in inner], out_, pane)
    n = max(2, int(L/0.155))
    for k in range(1, n):
        u = L*k/n
        out += panel([M(u - 0.004, 0.585, 0.004), M(u + 0.004, 0.585, 0.004), M(u + 0.004, 1.500, 0.004), M(u - 0.004, 1.500, 0.004)], out_, (0xB9A77E, 'matte'))
    for y0, y1, d, key in ((1.506, 1.548, 0.026, PINK2), (FOOT, 0.585, 0.022, WHITE2)):          # she had some pink left over
        out += panel([M(0, y0, d), M(L, y0, d), M(L, y1, d), M(0, y1, d)], out_, key) + panel([M(0, y1, d), M(L, y1, d), M(L, y1, 0), M(0, y1, 0)], UP, key) + panel([M(0, y0, d), M(L, y0, d), M(L, y0, 0), M(0, y0, 0)], DOWN, key)
    return out


def house():
    (x0, z0), (x1, z1), (x2, z2) = CORNERS
    out = glazed((-x0, z0), (x0, z0), ((0.075, 0.645),))
    for s in (1, -1):
        A, B, C = (s*x0, z0), (s*x1, z1), (s*x2, z2)
        L = sqrt((x1 - x0)**2 + (z1 - z0)**2)
        out += glazed(A, B, ((0.075, L - 0.075),)) if s > 0 else glazed(B, A, ((0.075, L - 0.075),), PINE2)                                     # that pane went in the gales of March, and plywood is cheaper
        out += glazed(B, C, ((0.110, 0.700), (0.850, 1.440))) if s > 0 else glazed(C, B, ((1.220, 1.600),))                                     # two to starboard; one to port, clear of the cupboard
    out += glazed((x2, z2), (-x2, z2), ((0.130, 0.560),))
    # back door: planked, a brass knob, a hook that has worn a groove
    M, L, back = face_of((x2, z2), (-x2, z2))
    for u0, u1, key in ((0.730, 0.880, CREAM2), (0.880, 1.030, CREAM3), (1.030, 1.180, CREAM2), (1.180, 1.330, CREAM)):
        out += panel([M(u0, 0.640, 0.030), M(u1, 0.640, 0.030), M(u1, 2.080, 0.030), M(u0, 2.080, 0.030)], back, key)
    for a, b in (((0.690, 0.610), (0.730, 2.120)), ((1.330, 0.610), (1.370, 2.120)), ((0.690, 2.080), (1.370, 2.120))):
        p, q = M(a[0], a[1], 0.0), M(b[0], b[1], 0.044)
        out += block(min(p[0], q[0]), max(p[0], q[0]), a[1], b[1], min(p[2], q[2]), max(p[2], q[2]), FRAME, 'f')
    out += turned(M(0.790, 1.340, 0.030), back, ((0.0, 0.012), (0.022, 0.012), (0.026, 0.026), (0.046, 0.024), (0.052, 0.012)), 8, BRASS)
    # roof: canvas over boards, painted often, crowned so rain leaves
    plan = ((0.0, -1.310), (0.410, -1.310), (0.900, -1.625), (0.900, -3.505), (0.0, -3.505))
    for s in (1, -1):
        low, edge = [(s*x, 2.352, z) for x, z in plan], [(s*x, 2.410 + 0.075*(1 - (x/0.90)**2), z) for x, z in plan]
        for k in range(4):
            out += panel([low[k], low[k + 1], edge[k + 1], edge[k]], sub(middle((low[k], low[k + 1])), (0.0, 2.352, -2.40)), WHITE2 if k % 2 else WHITE)
        half = [(s*x, 2.410 + 0.075*(1 - (x/0.90)**2), z) for x, z in ((0.45, -1.336), (0.45, -3.505))]
        out += panel([edge[0], edge[1], half[0]], UP, WHITE2) + panel([edge[0], half[0], half[1], edge[4]], UP, WHITE) + panel([edge[1], edge[2], half[0]], UP, WHITE) + panel([half[0], edge[2], edge[3], half[1]], UP, WHITE2)
        out += panel(low, DOWN, CREAM2)
        out += cord([(s*0.830, 2.412, -1.780), (s*0.830, 2.490, -1.840), (s*0.830, 2.490, -3.240), (s*0.830, 2.412, -3.300)], 0.017, 6, WHITE2)                         # grab rail
        lamp = (0xB8281F, 'paint') if s < 0 else (0x1F8A54, 'paint')                             # port red, starboard green, each in its own dark box
        out += block(*sorted((s*0.792, s*0.850)), 2.170, 2.300, -1.990, -1.810, TAR, '') + block(*sorted((s*0.812, s*0.846)), 2.190, 2.280, -1.810, -1.772, lamp, 'b')
    # stove pipe with its hat on, for the kettle; and the exhaust, lagged with whatever was going
    out += turned((-0.520, 2.445, -2.560), UP, ((0.0, 0.080), (0.030, 0.080), (0.034, 0.046), (0.330, 0.046)), 8, STEEL2, (False, False)) + turned((-0.520, 2.735, -2.560), UP, ((0.0, 0.094), (0.030, 0.090), (0.070, 0.020)), 8, STEEL, (True, True))
    out += turned((0.520, 2.400, -3.300), UP, ((0.0, 0.072), (0.480, 0.072), (0.480, 0.052), (0.930, 0.052)), 8, lambda i, k: (0xD8CFB8, 'matte') if i == 0 and k % 3 else RUST if i == 0 else IRON, (False, False))
    return out + cord([(0.520, 3.320, -3.300), (0.520, 3.390, -3.330), (0.520, 3.430, -3.410)], 0.052, 8, IRON, ends=(False, True))


def cupboard():
    """The tea cupboard: four little gloss doors, one of them missing. The one that belongs in the hole is tallydoor, group 96, and it fits."""
    x0, x1, y0, y1, z0, z1 = -0.755, -0.520, 1.300, 2.030, -2.900, -2.260
    GLOSS = (0xF2EFE6, 'paint')
    out = block(x0, x1, y0, y1, z0, z1, PINE, 'lr')
    for a, b in ((z0, -2.892), (-2.583, -2.577), (-2.268, z1)):                                 # stiles, then a rail above, between and below
        out += panel([(x1, y, z) for y, z in ((y0, a), (y0, b), (y1, b), (y1, a))], RIGHT, PINE)
    for a, b in ((-2.892, -2.583), (-2.577, -2.268)):
        for c, d in ((y0, 1.338), (1.647, 1.683), (1.992, y1)):
            out += panel([(x1, y, z) for y, z in ((c, a), (c, b), (d, b), (d, a))], RIGHT, PINE)
    for z, y in ((-2.7375, 1.340), (-2.4225, 1.340), (-2.4225, 1.685)):                         # the three that are still here
        out += block(x1 - 0.010, x1 + 0.008, y, y + 0.305, z - 0.1525, z + 0.1525, GLOSS, 'l') + turned((x1 + 0.008, y + 0.1525, z + 0.115), RIGHT, ((0.0, 0.007), (0.014, 0.014), (0.026, 0.010)), 6, BRASS)
    out += flip(block(-0.745, x1, 1.683, 1.992, -2.892, -2.583, (0xE4D3AC, 'matte'), 'r')) + block(-0.745, x1 - 0.055, 1.826, 1.840, -2.892, -2.583, PINE2, 'lbf')
    out += block(x1, x1 + 0.005, 1.805, 1.870, -2.900, -2.893, BRASS, 'l')                      # its hinge, bent
    for k, (z, y) in enumerate(((-2.835, 1.683), (-2.738, 1.683), (-2.642, 1.683))):            # mugs, one of them Dace's and not to be touched
        c = (-0.630, y, z)
        out += turned(c, UP, ((0.0, 0.034), (0.082, 0.037), (0.082, 0.032), (0.020, 0.028)), 8, MUG[k], (False, True))
        out += cord([add(c, v) for v in ((0.034, 0.066, 0.0), (0.060, 0.062, 0.0), (0.058, 0.030, 0.0), (0.032, 0.022, 0.0))], 0.0065, 4, MUG[k])
    out += block(-0.690, -0.590, 1.840, 1.945, -2.870, -2.760, TIN, 'd') + block(-0.696, -0.584, 1.945, 1.968, -2.876, -2.754, TIN2, 'd') + block(-0.680, -0.600, 1.840, 1.950, -2.700, -2.620, (0xE9E6DA, 'matte'), 'd')            # tea, sugar
    # the locker underneath with the ring and the kettle on it
    out += block(-0.770, -0.360, 0.620, 1.080, -2.960, -2.200, CREAM2, 'dl') + block(-0.775, -0.345, 1.080, 1.105, -2.970, -2.190, PINE2, 'dl')
    k = (-0.440, 1.128, -2.400)
    out += turned(add(k, UP, -0.022), UP, ((0.0, 0.075), (0.018, 0.075), (0.020, 0.050)), 8, IRON, (False, True))
    out += turned(k, UP, ((0.0, 0.070), (0.012, 0.086), (0.060, 0.088), (0.108, 0.060), (0.116, 0.030), (0.128, 0.012), (0.140, 0.012)), 10, STEEL) + cord([add(k, v) for v in ((0.070, 0.050, 0.0), (0.118, 0.090, 0.0), (0.140, 0.112, 0.0))], (0.020, 0.013, 0.010), 6, STEEL)
    return out + cord([add(k, v) for v in ((-0.050, 0.108, 0.0), (-0.044, 0.180, 0.0), (0.0, 0.205, 0.0), (0.044, 0.180, 0.0), (0.050, 0.108, 0.0))], 0.008, 5, TAR)


def helm():
    """Six-spoked wheel, a shelf of instruments under the glass, throttle, and a stool with the stuffing coming out."""
    c, out = (0.0, 1.300, -1.770), []
    tilt = lambda p: (c[0] + p[0], c[1] + p[1]*0.966 - p[2]*0.259, c[2] + p[2]*0.966 + p[1]*0.259)                                                                                # leaning away at the top
    out += cord([tilt((0.235*cos(tau*k/14), 0.235*sin(tau*k/14), 0.0)) for k in range(14)], 0.017, 6, FRAME, True, flat=unit(sub(tilt((0, 0, 1)), c)))
    for k in range(6):
        t = tau*k/6 + 0.26
        out += cord([tilt((r*cos(t), r*sin(t), 0.0)) for r in (0.040, 0.240, 0.290, 0.330)], (0.013, 0.013, 0.018, 0.010), 5, FRAME, ends=(False, True))
    out += turned(tilt((0, 0, -0.045)), sub(tilt((0, 0, 1)), c), ((0.0, 0.030), (0.010, 0.050), (0.070, 0.054), (0.130, 0.030)), 8, BRASS, (True, False))
    out += block(-0.300, 0.300, 0.600, 1.260, -1.640, -1.480, CREAM2, 'df') + prism(-0.420, 0.420, [(-1.650, 1.420), (-1.650, 1.470), (-1.480, 1.520), (-1.480, 1.420)], lambda k: PINE if k in (0, 1) else PINE2)
    for x, r in ((-0.200, 0.052), (-0.060, 0.040), (0.070, 0.040)):
        out += turned((x, 1.486, -1.598), (0.0, 0.94, -0.34), ((0.0, r), (0.026, r), (0.026, 0.8*r)), 8, TAR, (False, False)) + turned((x, 1.486, -1.598), (0.0, 0.94, -0.34), ((0.020, 0.8*r), (0.021, 0.02*r)), 8, CREAM3, (False, False))
    out += block(0.170, 0.330, 1.490, 1.600, -1.630, -1.520, (0x2B3338, 'paint'), 'd') + cord([(0.400, 1.480, -1.600), (0.400, 1.600, -1.660)], 0.010, 5, STEEL) + turned((0.400, 1.590, -1.655), (0, 0.9, -0.44), ((0.0, 0.012), (0.010, 0.026), (0.036, 0.024), (0.046, 0.010)), 7, (0xC8321F, 'paint'))
    out += turned((0.080, 0.600, -2.500), UP, ((0.0, 0.140), (0.020, 0.140), (0.030, 0.026), (0.620, 0.026)), 8, STEEL2, (False, False)) + turned((0.080, 1.210, -2.500), UP, ((0.0, 0.120), (0.020, 0.165), (0.070, 0.165), (0.085, 0.130)), 9, lambda i, k: (0xD9C79A, 'matte') if i == 2 and k in (1, 2) else TIN, (True, True))
    return out + panel([(x, 0.625, z) for x, z in ((-0.355, -1.435), (0.355, -1.435), (0.780, -1.710), (0.780, -3.390), (-0.780, -3.390), (-0.780, -1.710))], UP, OAK2)


# ----------------------------------------------------------------------------
# working gear. Everything here lives on one half or the other
# ----------------------------------------------------------------------------
SPAR, SPAR2, WIRE, MANILA, MANILA2, BLUEROPE, GREENNET, GREENNET2, ORANGE, BLACK = (0xB98B52, 'paint'), (0x9C7140, 'paint'), (0x4A5559, 'metal'), (0xCDB27C, 'matte'), (0xB2935C, 'matte'), (0x2F6FA6, 'matte'), (0x2F6B5A, 'matte'), (0x24564A, 'matte'), (0xE9632B, 'paint'), (0x1B1F21, 'rubber')
MAST, TRUCK, HEEL = (0.0, 0.780, 2.083), (0.0, 4.920, 1.900), (0.0, 1.560, 1.955)              # foot of the mast, its top, and where the boom swings
BOOM = (0.0, 3.020, 0.210)                                                                     # end of the boom, still a hand's breadth short of the line


def stay(p, q, r=0.011, key=WIRE, n=4):
    return rod(p, q, r, n, key)


def mast():
    """Pitch pine mast in a tabernacle, derrick boom topped up over the hold, wire shrouds to the rail and a forestay to the stem."""
    k = lambda t: mix(MAST, TRUCK, t)
    out = cord([k(t) for t in (0.0, 0.10, 0.62, 0.86, 0.985, 1.0)], (0.092, 0.092, 0.078, 0.064, 0.052, 0.030), 10, lambda i, j: WHITE if i == 3 else WHITE2 if i == 4 else SPAR2 if j % 5 == 2 else SPAR, ends=(False, True))
    for s in (1, -1):                                                                          # tabernacle, and the band where the shrouds come down
        out += block(*sorted((s*0.096, s*0.150)), 0.760, 1.360, 1.990, 2.150, OAK, 'd')
        for z, t in ((1.46, 0.845), (1.92, 0.850)):
            foot = at(z, 'wale', 1.0, 0.020)
            foot = (s*foot[0], foot[1] + 0.045, foot[2])
            head = add(k(t), RIGHT, s*0.060)
            eye = mix(foot, head, 0.115)
            out += stay(eye, head) + rod(foot, eye, 0.017, 5, STEEL2) + rod(mix(foot, eye, 0.30), mix(foot, eye, 0.72), 0.026, 6, BRONZE, (True, True))                 # rigging screw
        for i in range(5):                                                                     # ratlines, because the ladder went missing in 1974
            t = 0.20 + 0.135*i
            a, b = (mix((s*at(z, 'wale', 1.0, 0.020)[0], at(z, 'wale', 1.0)[1] + 0.045, z), add(k(j), RIGHT, s*0.060), t) for z, j in ((1.46, 0.845), (1.92, 0.850)))
            out += rod(a, b, 0.013, 4, MANILA2, (True, True))
    out += turned(k(0.838), sub(TRUCK, MAST), ((0.0, 0.074), (0.0, 0.090), (0.070, 0.088), (0.070, 0.070)), 10, IRON, (False, False)) + turned(k(0.150), sub(TRUCK, MAST), ((0.0, 0.094), (0.0, 0.106), (0.060, 0.106), (0.060, 0.092)), 10, IRON, (False, False))
    out += stay(k(0.865), (0.0, 2.530, 5.400), 0.012) + turned((0.0, 2.500, 5.440), UP, ((0.0, 0.034), (0.050, 0.034), (0.060, 0.018)), 6, IRON)
    # boom, gooseneck, topping lift, and the fall made off with a proper hitch
    out += cord([mix(HEEL, BOOM, t) for t in (0.0, 0.05, 0.5, 0.95, 1.0)], (0.036, 0.052, 0.058, 0.044, 0.030), 8, lambda i, j: WHITE if i == 3 else SPAR if j % 4 else SPAR2, ends=(True, True))
    out += block(-0.030, 0.030, 1.500, 1.620, 1.945, 2.050, IRON) + turned(mix(HEEL, BOOM, 0.945), sub(BOOM, HEEL), ((0.0, 0.050), (0.0, 0.058), (0.050, 0.056), (0.050, 0.046)), 8, IRON, (False, False))
    tip = mix(HEEL, BOOM, 0.965)
    out += stay(add(tip, UP, 0.050), k(0.900), 0.012)
    for at_ in (add(tip, UP, -0.130), add(k(0.880), REAR, 0.120)):                             # blocks: cheeks and a bronze sheave
        for x in (-0.034, 0.016):
            out += [(tuple((p[0], at_[1] + (p[1] - at_[1])*1.45, p[2]) for p in pts), key) for pts, key in turned(add(at_, RIGHT, x), RIGHT, ((0.0, 0.050), (0.018, 0.050)), 8, OAK, (True, True))]
        out += turned(add(at_, RIGHT, -0.016), RIGHT, ((0.0, 0.040), (0.032, 0.040)), 8, BRONZE, (False, False))
    out += stay(add(tip, UP, -0.055), add(tip, UP, -0.020), 0.014, IRON, 5)
    fall = [add(tip, (0.0, -0.175, 0.0)), (0.0, 1.420, 0.420), (0.0, 1.240, 0.460)]
    out += cord(fall, 0.013, 5, MANILA) + cord([(0.0, 1.240, 0.460), (0.0, 1.170, 0.500), (0.0, 1.100, 0.450), (0.0, 1.150, 0.400), (0.0, 1.200, 0.430)], 0.017, 6, IRON, ends=(True, True))      # cargo hook
    out += stay(add(k(0.880), (0.0, -0.075, -0.120)), (0.110, 1.185, 1.962), 0.012, MANILA) + block(-0.170, 0.170, 1.150, 1.185, 1.945, 1.985, IRON, '')
    # masthead light, the radio whip somebody swapped for a bag of spuds, and a little brass bell
    out += turned(add(k(0.930), FRONT, 0.080), UP, ((-0.060, 0.030), (-0.050, 0.044), (-0.012, 0.044), (-0.012, 0.038), (0.050, 0.038), (0.050, 0.046), (0.070, 0.020)), 8, lambda i, j: (0xF6EBC8, 'lamp') if i == 3 else IRON, (True, True))
    out += stay(add(k(0.985), RIGHT, 0.055), (0.090, 6.050, 1.860), 0.006, WHITE2, 3)
    out += rod((0.0, 2.268, 2.060), (0.0, 2.268, 2.235), 0.011, 4, IRON, (False, True)) + turned((0.0, 2.262, 2.220), DOWN, ((0.0, 0.016), (0.012, 0.050), (0.075, 0.058), (0.105, 0.078), (0.108, 0.068), (0.060, 0.048)), 9, BRASS, (True, True))
    # working lamp under the boom end. The light itself is Astra's
    out += rod((0.0, 3.020, 0.225), (0.0, 2.995, 0.135), 0.012, 4, IRON)
    return out + turned((0.0, 3.000, 0.135), DOWN, ((0.0, 0.020), (0.060, 0.030), (0.120, 0.080), (0.128, 0.074), (0.110, 0.060)), 8, lambda i, j: (0xF6EBC8, 'lamp') if i == 3 else STEEL2 if i == 2 else TIN, (True, True))


def hatch():
    """Fish hold hatch between the mast and the line: coaming, four boards, one of them newer than the rest, wedges, and a tarpaulin half off."""
    x, z0, z1, y0, y1 = 0.620, 0.340, 1.560, 0.560, 0.880
    out = []
    for a, b, c, d in ((-x, -x + 0.050, z0, z1), (x - 0.050, x, z0, z1), (-x + 0.050, x - 0.050, z0, z0 + 0.050), (-x + 0.050, x - 0.050, z1 - 0.050, z1)):
        out += block(a, b, y0, y1, c, d, WHITE2 if b - a < 0.1 else WHITE, 'd')
    for k in range(4):
        u = -x + 0.050 + 0.285*k
        out += block(u + 0.004, u + 0.281, 0.850, 0.902, z0 + 0.030, z1 - 0.030, (0xD8B27A, 'matte') if k == 2 else OAK3 if k % 2 else OAK, 'd')
        for z in (z0 + 0.300, z1 - 0.300) if k > 1 else ():                                    # lifting irons, on the two boards the tarpaulin has left bare
            out += block(u + 0.090, u + 0.195, 0.902, 0.916, z - 0.012, z + 0.012, IRON, 'd')
    folds = [[(-0.660 + 0.020*sin(3*j), 0.700 + 0.02*sin(2.1*j), 0.300 + 0.33*j) for j in range(5)], [(-0.650, 0.905 + 0.008*sin(4*j), 0.300 + 0.33*j) for j in range(5)], [(-0.400, 0.922 + 0.012*sin(3.3*j + 1), 0.310 + 0.325*j) for j in range(5)],
             [(-0.190, 0.965 + 0.022*sin(2.7*j), 0.330 + 0.315*j) for j in range(5)], [(-0.090, 0.935 + 0.014*cos(3.9*j), 0.340 + 0.31*j) for j in range(5)], [(-0.130, 0.912, 0.350 + 0.305*j) for j in range(5)]]
    return out + sheet(folds, lambda m: (-1.0 if m[1] < 0.89 else -0.15, 1.0, 0.0), lambda i, k: (0x3F6653, 'matte') if (i + k) % 3 else (0x4E7862, 'matte'))


def hauler():
    """Net hauler on the starboard rail: a rubber-lipped drum on a galvanised post, its motor, two hoses, and a roller on the rail below it."""
    c, out = (1.330, 1.640, 0.980), []
    axis = unit((0.88, 0.0, -0.47))
    drum = add(c, axis, -0.170)
    x, _, z = add(drum, axis, -0.100)                                                          # the post stands under the motor, clear behind the drum
    base = (x, deck_y(x, z), z)
    out += rod(base, (x, 1.470, z), 0.050, 8, STEEL2) + turned(base, UP, ((0.0, 0.130), (0.022, 0.130), (0.030, 0.060)), 8, STEEL2)
    for k in range(4):
        t = tau*k/4 + pi/4
        out += turned((x + 0.100*cos(t), base[1] + 0.020, z + 0.100*sin(t)), UP, ((0.0, 0.016), (0.018, 0.014)), 5, RUST)
    out += block(x - 0.062, x + 0.062, 1.450, 1.585, z - 0.062, z + 0.062, STEEL2, '')
    out += turned(drum, axis, ((0.0, 0.080), (0.0, 0.215), (0.030, 0.250), (0.062, 0.240), (0.130, 0.150), (0.170, 0.135), (0.210, 0.150), (0.278, 0.240), (0.310, 0.250), (0.340, 0.215), (0.340, 0.080)), 16,
                  lambda i, k: BLACK if i in (1, 2, 3, 6, 7, 8) and (k % 2 or i in (1, 2, 7, 8)) else (0x2C3235, 'rubber') if 1 <= i <= 8 else STEEL, (True, True))
    out += turned(add(drum, axis, 0.340), axis, ((0.0, 0.085), (0.026, 0.080), (0.030, 0.046), (0.052, 0.040)), 8, (0xD9A23A, 'paint'))
    out += turned(add(drum, axis, -0.190), axis, ((0.0, 0.066), (0.020, 0.086), (0.150, 0.086), (0.190, 0.070)), 10, (0x2F6E8E, 'paint'), (True, False))
    for dy, dz in ((0.030, 0.0), (-0.035, 0.020)):
        p = add(drum, axis, -0.180)
        out += cord([(p[0], p[1] + dy, p[2] + dz), (p[0] - 0.120, p[1] + dy + 0.030, p[2] + 0.050 + dz), (1.020 + dz, 1.150, 1.180), (1.060 + dz, 0.850, 1.260), (1.090 + dz, base[1] + 0.02, 1.300)], 0.016, 5, BLACK)
    # roller let into the rail
    e = at(0.98, 'wale', 1.0)
    for z in (0.70, 1.26):
        out += block(e[0] - 0.090, e[0] + 0.030, e[1] + 0.005, e[1] + 0.150, z - 0.012, z + 0.012, STEEL2, 'd')
    return out + rod((e[0] - 0.030, e[1] + 0.105, 0.700), (e[0] - 0.030, e[1] + 0.105, 1.260), 0.040, 8, STEEL, (True, True))


# ----------------------------------------------------------------------------
# what lives aboard. Small things are made standing on the origin and then placed
# ----------------------------------------------------------------------------
WICKER, WICKER2, WICKER3, FISH, FISH2, ICE = (0xB98A4E, 'matte'), (0x9A6F3B, 'matte'), (0xD0A567, 'matte'), (0xCBD4D3, 'paint'), (0x7F9194, 'paint'), (0xDDEAEE, 'paint')


def coil(r, keys, turns=4, n=9, rope=0.022, tail=()):
    """Rope laid down in flat turns, two wide and two high, with the end left where somebody dropped it."""
    line = []
    for i in range(turns*n + 1):
        a, lap = tau*i/n, i//n
        w = r - 2.1*rope*(lap % 2) + 0.3*rope*sin(2.3*a)
        line.append((w*cos(a), rope*(0.95 + 1.75*(lap//2)), w*sin(a)))
    return cord(line + list(tail), rope, 4, lambda i, k: keys[(i//n + (k == 1)) % 2], ends=(True, True), turn=pi/4)


def hank(c, w, h, keys, loops=3, rope=0.015):
    """A coil made up and hung on a pin: loops that never quite match, and a turn round the neck of them."""
    out = []
    for k in range(loops):
        ring_ = [(c[0] + (w + 0.010*k)*sin(tau*i/7)*(0.80 - 0.20*cos(tau*i/7)), c[1] - (h - 0.022*k)*(1 - cos(tau*i/7))/2, c[2] + 0.026*(k - (loops - 1)/2)) for i in range(7)]
        out += cord(ring_, rope, 4, keys[k % 2], True, flat=FRONT, turn=pi/4)
    neck = [(c[0] + (0.62*w + 0.022)*cos(tau*i/6), c[1] - 0.30*h, c[2] + 0.052*sin(tau*i/6)) for i in range(6)]
    return out + cord(neck, 0.017, 4, keys[0], True, flat=UP, turn=pi/4)


def basket(r=0.235, h=0.300, n=11):
    """A willow maund. Woven, so every other rod catches the light, with two rope handles."""
    rows = ((0.0, 0.76*r), (0.30*h, 0.88*r), (0.60*h, 0.95*r), (0.88*h, 0.99*r), (0.90*h, 1.08*r), (1.02*h, 1.06*r), (1.02*h, 0.93*r), (0.40*h, 0.84*r))
    out = turned((0, 0, 0), UP, rows, n, lambda i, k: WICKER3 if i in (3, 4, 5) else WICKER2 if i > 5 or (i + k) % 2 else WICKER, (False, True))
    for s in (1, -1):
        out += cord([(s*1.02*r, 0.90*h, -0.32*r), (s*1.10*r, 1.20*h, -0.20*r), (s*1.10*r, 1.20*h, 0.20*r), (s*1.02*r, 0.90*h, 0.32*r)], 0.013, 4, MANILA2)
    return out


def catch():
    """A maund of whiting, some of it trying to leave."""
    out = basket() + panel(ring((0, 0.235, 0), UP, 0.205, 9), UP, FISH)
    for p, q in (((-0.12, 0.250, -0.10), (0.10, 0.310, 0.13)), ((0.13, 0.255, -0.08), (-0.10, 0.325, 0.10)), ((0.02, 0.270, 0.14), (0.04, 0.360, -0.17)), ((-0.15, 0.285, 0.05), (0.16, 0.330, 0.02)), ((0.08, 0.300, 0.12), (-0.17, 0.390, -0.06))):
        out += whiting(p, q)
    return out


def whiting(p, q, r=0.034):
    """One whiting, nose at p, tail at q. Grey back, silver belly, no opinions."""
    d, L = unit(sub(q, p)), sqrt(dot(sub(q, p), sub(q, p)))
    e = unit(cross(d, UP))
    out = turned(p, d, ((0.0, 0.25*r), (0.28*L, r), (0.80*L, 0.28*r)), 4, lambda i, k: FISH2 if k == 0 else FISH, (True, False), pi/4)
    return out + panel([add(p, d, 0.77*L), add(q, e, 1.1*r), add(q, e, -1.1*r)], UP, FISH2)


def cleat():
    """Iron horn cleat, horns along z, tall enough to get a chain under."""
    return block(-0.016, 0.016, -0.012, 0.072, -0.048, 0.048, IRON, 'd') + cord([(0, 0.072, -0.135), (0, 0.082, -0.045), (0, 0.082, 0.045), (0, 0.072, 0.135)], (0.008, 0.017, 0.017, 0.008), 4, STEEL2, ends=(True, True), turn=pi/4)


def chock():
    """Open fairlead, two horns leaning in to keep the rope."""
    out = block(-0.048, 0.048, -0.014, 0.026, -0.115, 0.115, STEEL2, 'd')
    for s in (1, -1):
        out += prism(-0.030, 0.030, [(s*0.112, 0.024), (s*0.112, 0.066), (s*0.044, 0.092), (s*0.072, 0.024)], STEEL2, skip=(3,))
    return out


def mooring(fore):
    """Where Astra's ropes go: a fairlead on each bow or quarter, and a cleat each side just clear of the line."""
    s, yaw, pitch = (4.4, -0.52, -0.28) if fore else (-4.7, 0.33, 0.12)
    p, q = at(s, 'wale', 1.0), on_plank(FORE if fore else AFT, 0.24 if fore else -0.24, 'wale', 1.0, 0.0)
    return side_of(placed(chock(), (p[0] - 0.031, p[1] + 0.052, p[2]), yaw, pitch) + placed(cleat(), (q[0] - 0.031, q[1] + 0.052, q[2]), 0.0, -0.07 if fore else -0.05))


def foredeck():
    """Forepeak hood, a vent, bitts with a turn of rope left on them, and the anchor lying where everyone trips over it."""
    out = prism(-0.300, 0.300, [(2.720, 0.820), (2.720, 1.340), (2.790, 1.405), (3.190, 1.385), (3.340, 1.285), (3.340, 0.930)], lambda k: PINK2 if k in (1, 2, 3) else CREAM2 if k == 4 else CREAM, skip=(5,))
    for x0, x1 in ((-0.205, -0.004), (0.004, 0.205)):
        out += block(x0, x1, 0.930, 1.310, 2.704, 2.722, PINE2, 'f')
    out += block(-0.034, 0.034, 1.140, 1.178, 2.690, 2.706, BRASS, 'f')
    out += turned((0.440, deck_y(0.440, 3.560) - 0.010, 3.560), UP, ((0.0, 0.048), (0.120, 0.048), (0.122, 0.092), (0.150, 0.086), (0.172, 0.030)), 8, lambda i, k: WHITE2 if i == 0 else BRASS)
    for s in (1, -1):
        x0, x1 = sorted((s*0.115, s*0.225))
        out += block(x0, x1, 1.040, 1.580, 3.805, 3.915, OAK2, 'd') + block(x0 - 0.004, x1 + 0.004, 1.580, 1.655, 3.801, 3.919, WHITE, '')
    out += rod((-0.350, 1.430, 3.860), (0.350, 1.430, 3.860), 0.026, 6, IRON, (True, True))
    out += cord([(-0.254, 1.505, 3.815), (0.0, 1.498, 3.788), (0.254, 1.510, 3.815), (0.254, 1.512, 3.905), (0.0, 1.520, 3.930), (-0.254, 1.510, 3.905)], 0.019, 4, MANILA, True, flat=UP, turn=pi/4)
    hook = rod((0, 0, 0), (0, 0, 0.860), 0.024, 6, IRON, (False, True)) + cord([(-0.270, 0, 0.170), (-0.170, 0, 0.045), (0, 0, -0.015), (0.170, 0, 0.045), (0.270, 0, 0.170)], (0.012, 0.022, 0.030, 0.022, 0.012), 5, IRON, ends=(True, True))
    hook += [([(s*0.262, -0.062, 0.085), (s*0.262, 0.062, 0.085), (s*0.290, 0.0, 0.215)], RUST) for s in (1, -1)] + rod((0.050, 0.020, 0.080), (0.050, 0.020, 0.790), 0.015, 5, RUST2, (True, True))
    hook += cord([(0.0, 0.046*cos(tau*k/6), 0.892 + 0.046*sin(tau*k/6)) for k in range(6)], 0.009, 3, IRON, True, flat=RIGHT)
    out += placed(hook, (-0.700, deck_y(-0.700, 2.800) + 0.034, 2.800), 0.10, -0.205)
    return out + placed(coil(0.205, (BLUEROPE, (0x275C8C, 'matte')), tail=((0.10, 0.075, -0.16), (0.02, 0.080, -0.02), (-0.09, 0.070, 0.06))), (0.600, deck_y(0.600, 3.020), 3.020), 0.4, -0.200)


def nets(plain=False):
    """Forty fathoms of green net dumped in the port pound, corks and all."""
    nu, nv = (3, 5) if plain else (5, 7)
    def lump(u, v, up=0.0):
        x, z = -1.560 + 0.800*u + 0.020*sin(9*v), 0.130 + 1.250*v
        h = 0.72*max(sin(pi*u), 0.0)**0.6*max(sin(pi*v), 0.0)**0.5*(0.86 + 0.13*sin(5.1*u + 7.3*v) + 0.10*sin(11*v - 4*u))
        return (x, deck_y(x, z) + 0.004 + h + up, z)
    out = sheet([[lump(u/nu, v/nv) for v in range(nv + 1)] for u in range(nu + 1)], lambda m: (0.6*(m[0] + 1.16), 1.0, 0.8*(m[2] - 0.755)), lambda i, k: GREENNET if (2*i + 3*k) % 5 < 3 else GREENNET2)
    path = [lump(0.5 + 0.33*sin(0.59*j), 0.06 + 0.078*j, 0.012) for j in range(12)]
    if plain:
        return out + [piece for j in (1, 3, 5, 7, 9) for piece in panel([add(path[j], v) for v in ((-0.06, 0.03, 0.0), (0.0, 0.03, 0.05), (0.06, 0.03, 0.0), (0.0, 0.03, -0.05))], UP, ORANGE)] + block(-0.738, -0.708, 0.580, 0.960, 0.140, 1.400, OAK3, 'dbf')
    out += cord(path, 0.010, 3, MANILA2)
    for j in range(1, 11):
        d = unit(sub(path[j + 1], path[j - 1]))
        out += turned(add(add(path[j], UP, 0.018), d, -0.048), d, ((0.0, 0.012), (0.048, 0.043), (0.096, 0.012)), 5, ORANGE if j % 3 else (0xE8C65A, 'paint'), (False, False))
    return out + block(-0.738, -0.708, 0.580, 0.960, 0.140, 1.400, OAK3, 'd') + block(-1.600, -0.708, 0.600, 0.940, 1.400, 1.428, OAK, 'd')


def crate(fill):
    """Fish box with ice in it up to fill."""
    w, l, h, t = 0.210, 0.360, 0.170, 0.016
    o, i = ((-w, -l), (w, -l), (w, l), (-w, l)), ((t - w, t - l), (w - t, t - l), (w - t, l - t), (t - w, l - t))
    out = block(-w, w, 0.0, h, -l, l, PINE, 'du') + flip(block(t - w, w - t, 0.0, h, t - l, l - t, PINE2, 'du')) + panel([(x, fill, z) for x, z in i], UP, ICE)
    for k in range(4):
        j = (k + 1) % 4
        out += panel([(o[k][0], h, o[k][1]), (o[j][0], h, o[j][1]), (i[j][0], h, i[j][1]), (i[k][0], h, i[k][1])], UP, WICKER3)
    return out


def sole(fore):
    """Bottom boards, laid loose so somebody can get at the bilge. Starboard ones; side_of does the rest."""
    planks, k, end = (((0.105, 0.400), (0.410, 0.705), (0.715, 1.010)), 0.55, 2.390) if fore else (((0.360, 0.660), (0.670, 0.970)), 0.84, -3.090)
    out = []
    for i, (x0, x1) in enumerate(planks):
        out += panel([(x0, -0.578, 0.0), (x1, -0.578, 0.0), (x1*k, -0.578, end), (x0*k, -0.578, end)], UP, OAK3 if i % 2 else OAK)
        out += panel([(x0, -0.600, 0.0), (x1, -0.600, 0.0), (x1, -0.578, 0.0), (x0, -0.578, 0.0)], REAR if fore else FRONT, SAWN)
    return out


def hold():
    """The fish room under the hatch: boxes, ice behind the pound boards, and what is left of this morning's whiting."""
    out = placed(crate(0.100), (-0.620, -0.578, 0.780), 0.10) + placed(crate(0.130), (-0.600, -0.408, 0.800), -0.07) + placed(crate(0.120), (0.640, -0.578, 1.020), -0.24)
    for p, q in (((-0.740, -0.252, 0.560), (-0.520, -0.250, 0.780)), ((-0.480, -0.250, 0.560), (-0.690, -0.246, 0.830)), ((-0.720, -0.250, 0.900), (-0.480, -0.244, 1.060)), ((-0.500, -0.246, 0.830), (-0.740, -0.250, 1.040)),
                 ((0.560, -0.432, 0.760), (0.760, -0.430, 0.980)), ((0.740, -0.430, 1.060), (0.520, -0.428, 1.220)), ((0.760, -0.430, 0.800), (0.560, -0.426, 1.060))):
        out += whiting(p, q)
    heap = [[(x*(1 - 0.16*i), -0.585 + 0.40*(1 - abs(x)/0.86)*(0.85 + 0.20*sin(4*x + 2*i)), 1.470 + 0.440*i) for x in (-0.780, -0.300, 0.250, 0.760)] for i in range(3)]
    out += sheet(heap, (0, 1, -0.3), lambda i, k: ICE if (i + k) % 2 else (0xC9DDE4, 'paint'))
    for k in range(3):
        out += block(-0.900, 0.900, -0.560 + 0.155*k, -0.415 + 0.155*k, 1.372, 1.402, OAK if k % 2 else OAK2, 'dlrf')
    for s in (1, -1):
        out += block(*sorted((s*0.390, s*0.450)), -0.600, 0.655, 1.402, 1.465, OAK3, 'du')
    return out


# ----------------------------------------------------------------------------
# aft. Engine, screw, rudder, mizzen, and the things people leave by the wheelhouse
# ----------------------------------------------------------------------------
GREY, GREY2, COPPER, LAG, TAN, TAN2 = (0x6F8F82, 'paint'), (0x557266, 'paint'), (0xB4683A, 'metal'), (0xD8CFB8, 'matte'), (0x8E3B26, 'matte'), (0x7A3120, 'matte')


def engine():
    """Three cylinders of grey-green diesel, older than both deckhands, on oak bearers with everything it leaks."""
    out, y0 = [], -0.255                                                                       # y0 is the middle of the crank
    chest = lambda w, a, b, c: [(-w + c, a), (w - c, a), (w, a + c), (w, b - c), (w - c, b), (-w + c, b), (-w, b - c), (-w, a + c)]
    for s in (1, -1):
        out += block(*sorted((s*0.230, s*0.340)), -0.620, -0.430, -3.090, -0.860, OAK2, 'db')
        for z in (-2.250, -1.450):
            out += block(*sorted((s*0.190, s*0.325)), -0.430, -0.398, z - 0.080, z + 0.080, GREY2, 'd' + ('l' if s > 0 else 'r'))
    for w, a, b, c, z0, z1, key in ((0.205, -0.500, -0.130, 0.060, -2.420, -1.220, GREY2), (0.160, -0.145, 0.100, 0.018, -2.340, -1.280, GREY)):
        out += loft([[(x, y, z) for x, y in chest(w, a, b, c)] for z in (z0, z1)], key, (True, True))
    for k in range(3):                                                                         # a head, a cover, a pipe, two doors and a branch for each cylinder
        z = -2.160 + 0.350*k
        out += block(-0.145, 0.145, 0.100, 0.180, z - 0.155, z + 0.155, GREY2, 'd')
        out += loft([[(x, y, z + e) for x, y in chest(0.088, 0.180, 0.262, 0.030)] for e in (-0.125, 0.125)], (0xC9CDC8, 'metal'), (True, True))
        out += cord([(-0.200, 0.010, -1.620 - 0.045*k), (-0.222, 0.130, -1.640 - 0.060*k), (-0.165, 0.240, z), (-0.120, 0.190, z)], 0.007, 3, COPPER)
        for s in (1, -1):
            out += panel([(s*0.213, y, z + e) for y, e in ((-0.425, -0.115), (-0.425, 0.115), (-0.205, 0.115), (-0.205, -0.115))], (s, 0, 0), GREY)
        out += rod((0.140, 0.055, z), (0.235, 0.060, z), 0.030, 6, RUST2)
    out += block(-0.235, -0.165, -0.060, 0.015, -1.790, -1.550, GREY2)                         # injection pump
    out += turned((0.0, y0, -1.205), FRONT, ((0.0, 0.235), (0.100, 0.235), (0.100, 0.188), (0.045, 0.168), (0.045, 0.072), (0.120, 0.060), (0.140, 0.056)), 12,
                  lambda i, k: WHITE if i == 1 and k == 4 else (0xA63C35, 'paint') if i in (0, 2) else STEEL if i == 1 else STEEL2, (True, True))                               # flywheel, timing mark and all
    out += turned((0.0, y0, -1.066), FRONT, ((0.0, 0.058), (0.044, 0.058)), 8, IRON) + turned((0.275, 0.050, -1.340), FRONT, ((0.0, 0.060), (0.225, 0.060), (0.262, 0.025), (0.264, 0.040), (0.318, 0.040)), 8, lambda i, k: TAR if i < 2 else STEEL2, (True, True))
    out += cord([(x, y, -1.046) for x, y in ((-0.049, -0.211), (-0.044, -0.304), (0.049, -0.299), (0.309, 0.019), (0.306, 0.084), (0.241, 0.081))], 0.009, 4, BLACK, True, flat=FRONT, turn=pi/4, wide=1.7) + rod((0.155, -0.030, -1.300), (0.250, 0.030, -1.260), 0.018, 4, GREY2)
    out += cord([(0.235, 0.060, -1.390), (0.240, 0.062, -2.260), (0.300, 0.150, -2.640), (0.460, 0.300, -2.930), (0.520, 0.440, -3.050)], 0.044, 7, LAG, ends=(True, False))
    out += turned((-0.235, 0.030, -2.300), UP, ((0.0, 0.068), (0.150, 0.068), (0.155, 0.082), (0.190, 0.072)), 8, TAR, (True, True))                                             # air cleaner
    out += turned((0.0, y0, -2.420), REAR, ((0.0, 0.175), (0.130, 0.165), (0.190, 0.110), (0.370, 0.095), (0.420, 0.060)), 8, GREY2) + rod((0.0, y0, -2.820), (0.0, -0.3215, -3.100), 0.026, 7, STEEL)      # gearbox and shaft
    out += rod((-0.110, -0.110, -2.520), (-0.170, 0.330, -2.470), 0.012, 5, STEEL, (False, True))
    out += turned((-0.285, -0.430, -1.020), UP, ((0.0, 0.048), (0.085, 0.048), (0.125, 0.010)), 6, (0xC8321F, 'paint')) + rod((-0.285, -0.310, -1.020), (-0.200, -0.250, -0.980), 0.006, 3, BRASS)          # oil can
    out += sheet([[(0.215, -0.400, -1.000), (0.215, -0.412, -0.900)], [(0.285, -0.421, -1.020), (0.285, -0.420, -0.890)], [(0.350, -0.480, -1.000), (0.352, -0.470, -0.920)]], (0.3, 1, 0), (0xB9473E, 'matte'))   # the rag
    out += turned((-1.180, 0.060, -2.780), FRONT, ((0.0, 0.150), (0.025, 0.215), (1.150, 0.215), (1.175, 0.150)), 9, LEAD, (True, True))                                         # fuel tank in the port wing
    out += block(0.520, 0.860, -0.600, -0.330, -1.420, -1.020, TAR, 'd') + block(0.510, 0.870, -0.330, -0.305, -1.430, -1.010, PINE2, 'd') + block(0.560, 0.800, -0.600, -0.440, -0.780, -0.330, (0x2F6E8E, 'paint'), 'd')
    return out + rod((0.520, 0.600, -3.300), (0.520, 2.430, -3.300), 0.060, 7, LAG)             # the exhaust on its way up through the wheelhouse


def steerage():
    """Stern tube, three-bladed screw, the rudder hung on the transom with its straps, yoke and chains, and a cap along the top."""
    down = unit((0.0, -0.2372, -1.0))
    hub = (0.0, -0.717, -4.745)
    out = turned((0.0, -0.684, -4.605), down, ((0.0, 0.056), (0.060, 0.056), (0.070, 0.034), (0.145, 0.034)), 8, BRONZE) + turned(hub, down, ((0.0, 0.044), (0.090, 0.048), (0.140, 0.034), (0.175, 0.008)), 8, BRONZE)
    e = RIGHT
    f = cross(down, e)
    for k in range(3):
        t = tau*k/3 + 0.5
        spoke, swing = add((cos(t), 0.0, 0.0), f, sin(t)), add((-sin(t), 0.0, 0.0), f, cos(t))
        edges = [[], []]
        for r, w, pitch in ((0.040, 0.030, 0.95), (0.120, 0.070, 0.70), (0.195, 0.066, 0.52), (0.232, 0.022, 0.45)):
            for side, line in ((1, edges[0]), (-1, edges[1])):
                line.append(add(add(add(add(hub, down, 0.050), spoke, r), swing, side*w*cos(pitch)), down, side*w*sin(pitch)))
        out += sheet(edges, down, BRONZE)
    low = [(-5.175, -1.150), (-5.175, -0.245), (-5.252, -0.205), (-5.270, 0.100), (-5.500, 0.100), (-5.500, -0.950), (-5.450, -1.150)]
    top = [(-5.270, 0.100), (-5.362, 1.250), (-5.400, 1.310), (-5.400, 1.520), (-5.500, 1.520), (-5.500, 0.100)]
    out += prism(-0.028, 0.028, low, FOUL2, skip=(3,)) + prism(-0.028, 0.028, top, WHITE, skip=(5,))
    for y, z in ((-0.880, -5.140), (-0.330, -5.140), (0.420, -5.270), (1.080, -5.322)):         # straps: two on the sternpost, two on the transom
        out += block(-0.038, 0.038, y - 0.024, y + 0.024, -5.470, z, RUST2 if y < 0 else IRON, 'f')
    out += block(-0.300, 0.300, 1.440, 1.478, -5.470, -5.420, IRON)
    for s in (1, -1):
        out += rod((s*0.285, 1.460, -5.440), (s*1.100, 1.405, -5.090), 0.009, 3, STEEL2) + turned((s*1.100, 1.355, -5.090), UP, ((0.0, 0.040), (0.065, 0.040)), 6, IRON)
        # inside of the transom, a knee in each corner
        out += panel([(s*1.160, 1.384, -5.240), (s*0.820, 1.384, -5.240), (s*1.200, 1.342, -4.960)], UP, WHITE2) + panel([(s*0.820, 1.384, -5.240), (s*1.200, 1.342, -4.960), (s*1.200, 1.290, -4.960), (s*0.820, 1.325, -5.240)], (-s, 0, 1), WHITE2)
    out += prism(-1.244, 1.244, [(-5.386, 1.328), (-5.386, 1.380), (-5.370, 1.397), (-5.240, 1.397), (-5.225, 1.384), (-5.225, 1.328)], lambda k: WHITE2 if k in (0, 5) else WHITE)
    return out + panel([(-1.067, 0.790, -5.250), (1.067, 0.790, -5.250), (1.134, 1.330, -5.293), (-1.134, 1.330, -5.293)], FRONT, CREAM)


def mizzen():
    """A steadying sail, barked tan and brailed up on its little mast. It has not been set since the engine was last reliable."""
    foot, head = (0.0, 0.740, -4.350), (0.0, 4.290, -4.426)
    out = cord([foot, mix(foot, head, 0.55), mix(foot, head, 0.975), head], (0.058, 0.050, 0.034, 0.024), 8, lambda i, k: WHITE if i == 2 else SPAR2 if k % 4 == 1 else SPAR, ends=(False, True))
    ys, rs = (1.300, 1.400, 1.700, 1.900, 1.935, 2.200, 2.480, 2.515, 2.800, 3.060, 3.095, 3.420, 3.560), (0.040, 0.105, 0.128, 0.088, 0.088, 0.138, 0.090, 0.090, 0.122, 0.078, 0.078, 0.092, 0.030)
    bundle = [(0.012*sin(7*y), y, -4.485 - 0.010*cos(5*y)) for y in ys]
    out += cord(bundle, rs, 7, lambda i, k: MANILA if i in (3, 6, 9) else TAN2 if (i + 2*k) % 3 == 0 else TAN, ends=(True, True))
    out += rod((0.0, 1.180, -4.560), (0.0, 3.760, -4.560), 0.020, 5, SPAR2, (True, True)) + turned((0.0, 4.285, -4.426), UP, ((0.0, 0.034), (0.022, 0.040), (0.046, 0.020)), 7, BRASS, (True, True))
    p = on_plank(AFT, -4.000, 'wale', 1.0, -0.030)
    for s in (1, -1):
        foot_ = (s*p[0], p[1] + 0.046, p[2])
        top = (s*0.036, 3.740, -4.414)
        out += stay(mix(foot_, top, 0.10), top) + rod(foot_, mix(foot_, top, 0.10), 0.018, 5, BRONZE)
    return out


def markers():
    """Two dan buoys stood up in the port quarter with their flags on, so the nets can be found again."""
    out = []
    for foot, head, float_, flag in (((-1.020, 0.690, -3.580), (-0.900, 3.460, -3.660), ORANGE, (0x202628, 'matte')), ((-1.160, 0.700, -3.760), (-1.130, 3.080, -4.000), (0xE8C65A, 'paint'), ORANGE)):
        d = unit(sub(head, foot))
        out += rod(foot, head, 0.015, 5, (0xCDA85E, 'matte'), (False, True)) + turned(mix(foot, head, 0.27), d, ((0.0, 0.030), (0.050, 0.095), (0.230, 0.095), (0.290, 0.030)), 7, lambda i, k: WHITE if i == 1 and k % 7 < 2 else float_)
        a, b = mix(foot, head, 0.985), mix(foot, head, 0.880)
        out += sheet([[a, add(a, (0.050, -0.030, -0.190)), add(a, (-0.010, -0.080, -0.360))], [b, add(b, (0.040, -0.020, -0.180)), add(b, (-0.020, -0.060, -0.330))]], RIGHT, flag)
        out += turned(add(foot, d, -0.010), d, ((0.0, 0.040), (0.090, 0.040)), 6, LEAD)
    return out


def boot(clean):
    """White sea boot standing on the origin, toe towards +z."""
    out = cord([(0, 0.300, -0.004), (0, 0.255, -0.004), (0, 0.086, 0.008), (0, 0.058, 0.088), (0, 0.052, 0.162), (0, 0.042, 0.212)], (0.063, 0.061, 0.058, 0.055, 0.051, 0.027), 8,
               lambda i, k: (0x2F6E8E, 'paint') if i == 0 else (0xFBF9F2, 'paint') if clean else (0xC9C1AC, 'paint') if i > 1 and (i + k) % 3 else (0xDDD7C6, 'paint'), ends=(False, True))
    return out + block(-0.042, 0.042, 0.0, 0.022, -0.060, 0.224, (0x8A8F8C, 'rubber'), 'd') + panel(ring((0, 0.282, -0.004), UP, 0.060, 8), UP, TAR)


def lifebuoy():
    """On the starboard side of the wheelhouse. White, and pink where it ought to be red."""
    c = (0.838, 1.120, -2.950)
    out = cord([add(c, (0.0, 0.212*cos(tau*k/12), 0.212*sin(tau*k/12))) for k in range(12)], 0.057, 6, lambda i, k: PINK2 if i % 3 == 0 else WHITE, True, flat=RIGHT, wide=0.75)
    return out + cord([add(c, (0.010, r*cos(tau*k/8 + pi/8), r*sin(tau*k/8 + pi/8))) for k, r in enumerate((0.292, 0.262)*4)], 0.008, 3, MANILA, True, flat=RIGHT)


def clutter():
    """An empty maund, a coil on the after deck, and Dace's boots. The left one is always a little cleaner."""
    y = deck_y(0.560, -1.220)
    out = placed(basket(), (1.240, deck_y(1.240, -0.900) - 0.006, -0.900), -0.4) + placed(coil(0.200, (MANILA, MANILA2), tail=((0.12, 0.070, 0.12), (0.00, 0.075, 0.03), (-0.10, 0.060, -0.05))), (0.640, deck_y(0.640, -4.300), -4.300), 1.1, 0.07)
    return out + placed(boot(True), (-0.620, deck_y(-0.620, -1.240) - 0.003, -1.260), 0.12) + placed(boot(False), (-0.475, y - 0.003, -1.225), -0.32)


# ----------------------------------------------------------------------------
# paint. The repairs she could afford, and three flowers either side of her name
# ----------------------------------------------------------------------------
THRIFT, THRIFT2, STALK, LEAF = (0xC63D78, 'paint'), (0xEC93B6, 'paint'), (0x3F7A4A, 'paint'), (0x5B9A54, 'paint')
CHOCK_RUST = ((-0.035, 0.20), (0.030, 0.20), (0.012, -0.32), (-0.004, -0.62))


def mends(stations, side, jobs):
    """Patches on one side only. A job is (finish, station, band, t, outline): metres along, shares of the band up. Lead gets its nails."""
    out = []
    for key, s, band, t, outline in jobs:
        spot = lambda ds, dt, off: on_plank(stations, s + ds, band, t + dt, off)
        out += panel([spot(ds, dt, 0.009) for ds, dt in outline], RIGHT, key)
        if key == LEAD:
            w, h = max(ds for ds, dt in outline) - 0.022, max(dt for ds, dt in outline) - 0.035
            for u in (-1.0, -0.35, 0.35, 1.0):
                for v in (-1.0, 1.0):
                    out += panel([spot(u*w + du, v*h + dv, 0.014) for du, dv in ((-0.008, 0.0), (0.0, 0.012), (0.008, 0.0), (0.0, -0.012))], RIGHT, IRON)
    return out if side > 0 else mirrored(out)


def repairs(fore):
    if fore:
        return mends(FORE, 1, ((OLDRED, 0.30, 'tops', 0.82, ((-0.17, 0.02), (-0.03, 0.075), (0.20, 0.03), (0.10, -0.05), (-0.08, -0.04))), (PRIMER, 3.00, 'tops', 0.58, ((-0.24, -0.13), (-0.22, 0.10), (0.02, 0.14), (0.24, 0.11), (0.22, -0.12))),
                               (OLDRED, 4.15, 'wale', 0.48, ((-0.10, 0.10), (0.02, 0.24), (0.12, 0.16), (0.06, -0.20), (-0.06, -0.14))), (RUST, 4.355, 'wale', 0.68, CHOCK_RUST), (BARE, 4.66, 'tops', 0.78, ((-0.12, -0.10), (-0.02, 0.06), (0.10, 0.10), (0.04, -0.06))))) \
            + mends(FORE, -1, ((BARE, 0.895, 'tops', 0.625, ((-0.27, -0.118), (-0.27, 0.118), (0.27, 0.118), (0.27, -0.118))), (RUST, 4.355, 'wale', 0.68, CHOCK_RUST),
                               (OLDRED, 2.74, 'tops', 0.30, ((-0.18, -0.05), (-0.10, 0.10), (0.12, 0.07), (0.20, -0.06))), (PRIMER, 4.64, 'wale', 0.42, ((-0.16, -0.20), (-0.14, 0.22), (0.15, 0.20), (0.17, -0.16)))))
    return mends(AFT, 1, ((LEAD, -2.12, 'tops', 0.50, ((-0.21, -0.20), (-0.21, 0.20), (0.21, 0.20), (0.21, -0.20))), (OLDRED, -0.32, 'tops', 0.82, ((-0.20, 0.0), (-0.04, 0.07), (0.18, 0.03), (0.05, -0.06))),
                          (OLDRED, -3.42, 'wale', 0.50, ((-0.16, -0.10), (0.02, 0.22), (0.18, 0.05), (0.06, -0.24))), (PRIMER, -4.46, 'tops', 0.42, ((-0.16, -0.16), (-0.18, 0.10), (0.04, 0.16), (0.17, 0.12), (0.15, -0.14))), (RUST, -4.62, 'wale', 0.68, CHOCK_RUST))) \
        + mends(AFT, -1, ((BARE, -2.82, 'tops', 0.375, ((-0.27, -0.118), (-0.27, 0.118), (0.27, 0.118), (0.27, -0.118))), (LEAD, -0.92, 'tops', 0.30, ((-0.17, -0.15), (-0.17, 0.15), (0.17, 0.15), (0.17, -0.15))),
                          (OLDRED, -3.95, 'tops', 0.83, ((-0.20, 0.01), (-0.02, 0.07), (0.20, 0.0), (0.03, -0.07))), (RUST, -4.62, 'wale', 0.68, CHOCK_RUST)))


def lettering(which):
    """Frame of a lettering panel, starboard: middle, right, up, out. Both are truly flat, because the lines were drawn to make them so."""
    s0, s1, band, s, t, lift = (2.5, 3.9, 'wale', 3.2, 0.5, 0.025) if which == 'name' else (1.2, 2.5, 'tops', 1.85, 0.4661, 0.0)
    base = 0.5 if which == 'name' else 0.0
    right = unit(sub(at(s1, band, base), at(s0, band, base)))
    out = unit(cross(sub(at(s0, band, 1.0), at(s0, band, 0.0)), right))
    up = cross(right, out)
    out, up = (out if out[0] > 0 else sub((0, 0, 0), out)), (up if up[1] > 0 else sub((0, 0, 0), up))
    return add(on_plank(FORE, s, band, t, 0.0), up, lift), right, up, out


def flowers(plain=False):
    """Sea thrift: three round pink heads on green stems over a tuft of leaves, fore and aft of the name. Somebody took real care over these."""
    c, right, up, n = lettering('name')
    sides = 6 if plain else 8
    P = lambda x, y, off: add(add(add(c, right, x), up, y), n, off)
    out = []
    for m, lean in ((-0.630, 1), (0.630, -1)):
        for dx, top, size in ((-0.058, 0.034, 0.031), (0.004, 0.076, 0.038), (0.060, 0.020, 0.029)):
            x, root = m + lean*dx, m + 0.25*lean*dx
            out += panel([P(root - 0.004, -0.112, 0.007), P(root + 0.004, -0.112, 0.007), P(x + 0.004, top, 0.007), P(x - 0.004, top, 0.007)], n, STALK)
            for rad, off, key, lift in ((size + 0.004, 0.014, THRIFT, 0.0),) if plain else ((size + 0.008, 0.009, CREAM3, 0.0), (size, 0.014, THRIFT, 0.0), (0.52*size, 0.019, THRIFT2, 0.28*size)):
                out += panel([P(x + rad*cos(tau*k/sides + 0.2), top + lift + 0.94*rad*sin(tau*k/sides + 0.2), off) for k in range(sides)], n, key)
        for k in () if plain else range(5):
            dx = 0.030*(k - 2)
            out += panel([P(m + 0.3*dx - 0.006, -0.116, 0.011), P(m + 0.3*dx + 0.006, -0.116, 0.011), P(m + 1.25*dx, -0.040 - 0.010*abs(k - 2), 0.011)], n, LEAF)
    return out


# ----------------------------------------------------------------------------
# what Astra can take off again: chalk and boards, bunting, flag, padlocks
# ----------------------------------------------------------------------------
CHALK, CHALK2, SLATE, SLATE2 = (0xF6F3EA, 'matte'), (0xE6E1D4, 'matte'), (0x2F403C, 'matte'), (0x8A6F4C, 'matte')
PIVOT = dict(bow=(0, 0, 0), stern=(0, 0, 0), bowmarks=(0, 0, 0), aftmarks=(0, 0, 0), bunting=(0.0, 4.775, 1.906), flag=(0.0, 4.055, -4.421), locking1=(1.771, 1.190, 0.240), locking2=(1.770, 1.160, -0.240))


def girth():
    """Outline of the boat at the line: up the outside from the water, over belting and rail, down inside and across the deck to the middle."""
    b, c = at(0.0, 'tops', 1.0), at(0.0, 'wale', 1.0)
    line = [mix(at(0.0, 'bilge', 0.84), at(0.0, 'tops', 0.0), 0.40)] + [at(0.0, 'tops', t) for t in (0.0, 0.25, 0.50, 0.75)]
    line += [(b[0] + u, b[1] + v) for u, v in ((-0.005, -0.058), (0.026, -0.050), (0.045, -0.018), (0.045, 0.018), (0.026, 0.050), (0.003, 0.058))]
    line += [(c[0] + u, c[1] + v) for u, v in ((-0.001, -0.012), (0.045, -0.012), (0.045, 0.036), (0.030, 0.052), (-0.098, 0.052), (-0.112, 0.040), (-0.112, -0.012), (-0.055, -0.012))]
    return [p[:2] for p in line + [deck_at(0.0, h) for h in (1.0, 0.66, 0.33, 0.0)]]


def chalk(sign, plain=False):
    """One half of the line. Drawn by two people who were not speaking, so it is never quite the same width twice."""
    line, out = girth(), []
    line = [line[i] for i in (0, 1, 5, 7, 8, 10, 12, 13, 15, 17, 19, 20, 21, 22)] if plain else line
    proud = []
    for i, p in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        n = unit((b[1] - a[1], a[0] - b[0], 0.0))
        proud.append((p[0] + 0.007*n[0], p[1] + 0.007*n[1], sign*(0.026 + 0.008*sin(5.3*i + sign))))
    for i, (p, q) in enumerate(zip(proud, proud[1:])):
        out += panel([(p[0], p[1], sign*0.002), (q[0], q[1], sign*0.002), q, p], (q[1] - p[1], p[0] - q[0], 0.0), CHALK if i % 3 else CHALK2)
    return out


def sign_frame(sign):
    """Frame of the board on one half, starboard side: middle of its face, right (towards the bow), up, out."""
    st = FORE if sign > 0 else AFT
    a, b = (on_plank(st, sign*z, 'wale', 0.5, 0.0) for z in ((0.46, 1.16) if sign > 0 else (1.16, 0.46)))
    right = unit(sub(b, a))
    out = unit(cross(sub(on_plank(st, sign*0.81, 'wale', 1.0, 0.0), on_plank(st, sign*0.81, 'wale', 0.0, 0.0)), right))
    up = cross(right, out)
    out, up = (out if out[0] > 0 else sub((0, 0, 0), out)), (up if up[1] > 0 else sub((0, 0, 0), up))
    return add(mix(a, b, 0.5), out, 0.028), right, up, out


def board(sign, plain=False):
    """The end of a fish box, tarred, wedged between belting and rail for someone to write FRONT or BACK on. The arrow is ours, the word is Astra's."""
    c, right, up, n = sign_frame(sign)
    P = lambda x, y, d=0.0: add(add(add(c, right, x), up, y), n, d)
    edge = ((-0.350, -0.118), (0.350, -0.118), (0.345, 0.118), (-0.350, 0.116)) if plain else ((-0.350, -0.118), (0.342, -0.118), (0.350, 0.062), (0.318, 0.120), (-0.336, 0.117), (-0.350, 0.070))
    out = panel([P(x, y) for x, y in edge], n, SLATE)
    for (x0, y0), (x1, y1) in zip(edge, edge[1:] + edge[:1]):
        out += panel([P(x0, y0), P(x1, y1), P(x1, y1, -0.018), P(x0, y0, -0.018)], add(add((0, 0, 0), right, x0 + x1), up, 3*(y0 + y1)), SLATE2)
    out += panel([P(sign*x, y, 0.004) for x, y in ((0.195, -0.010), (0.262, -0.014), (0.262, 0.012), (0.195, 0.009))], n, CHALK) + panel([P(sign*x, y, 0.004) for x, y in ((0.262, -0.052), (0.326, 0.001), (0.262, 0.049))], n, CHALK)
    for x, y in () if plain else ((-0.330, 0.040), (0.326, -0.088)):                           # one bent nail each end, clear of the word
        out += panel([P(sign*x + u, y + v, 0.004) for u, v in ((-0.007, 0.0), (0.0, 0.007), (0.007, 0.0), (0.0, -0.007))], n, RUST)
    return out


def bunting(plain=False):
    """Dressed overall, forward half only: stem, masthead, end of the boom. Made from what was in the drawer."""
    out, cloth = [], (WHITE, THRIFT, LEAF, (0xE9C65E, 'paint'), PINK3, (0x2F6E8E, 'paint'))
    for (p, q, sag, flags, bits) in (((0.045, 2.585, 5.430), (0.050, 4.775, 1.906), 0.130, 14, 8), ((0.050, 4.775, 1.906), (0.045, 3.062, 0.232), 0.100, 7, 5)):
        line = lambda t: add(mix(p, q, t), UP, -4*sag*t*(1 - t))
        bits = (bits + 1)//2 if plain else bits
        out += cord([line(k/bits) for k in range(bits + 1)], 0.006, 3, MANILA)
        half = 0.082/sqrt(dot(sub(q, p), sub(q, p)))
        for k in range(flags):
            t, flutter = (k + 0.55)/(flags + 0.7), 0.022*sin(2.4*k + flags)
            a, b, m = line(t - half), line(t + half), add(line(t), (flutter, -0.006, 0.0))
            tip = add(line(t), (-0.8*flutter, -0.235, 0.030*sin(1.7*k)))
            key = cloth[(k + flags) % 6]
            out += panel([a, b, tip], RIGHT, key) if plain else panel([a, m, tip], RIGHT, key) + panel([m, b, tip], RIGHT, key)
    return out


def pennant():
    """Her own flag, nobody else's: white, edged in pink, with one sea thrift on it. Swallow tail."""
    us, vs = (0.0, 0.18, 0.60, 0.73, 1.0), (0.0, 0.18, 0.50, 0.82, 1.0)
    wave = (0.0, 0.020, -0.038, 0.030, -0.010)
    F = lambda i, v: (wave[i], 4.236 - 0.360*v - 0.045*us[i], -4.462 - 0.640*(us[i] if i < 4 or v != 0.50 else 0.80))
    out = sheet([[F(i, v) for i in range(5)] for v in vs], RIGHT, lambda i, k: THRIFT if i in (0, 3) else WHITE)
    a, b = F(1, 0.0), F(2, 0.0)
    right = unit(sub(b, a))
    n = unit(cross(right, UP))
    c = add(mix(a, b, 0.5), UP, -0.360*0.40)
    for s in (1, -1):
        P = lambda x, y, off: add(add(add(c, right, x), UP, y), n, s*off)
        look = (s*n[0], s*n[1], s*n[2])
        out += panel([P(-0.005, -0.140, 0.005), P(0.005, -0.140, 0.005), P(0.005, 0.0, 0.005), P(-0.005, 0.0, 0.005)], look, STALK)
        for rad, off, key, lift, m in ((0.058, 0.010, THRIFT, 0.0, 8), (0.030, 0.015, THRIFT2, 0.016, 6)):
            out += panel([P(rad*cos(tau*k/m), lift + 0.94*rad*sin(tau*k/m), off) for k in range(m)], look, key)
        for x in (-0.052, 0.050):
            out += panel([P(-0.006, -0.140, 0.008), P(0.006, -0.140, 0.008), P(x, -0.074, 0.008)], look, LEAF)
    for v in (0.0, 1.0):
        out += rod((0.0, F(0, v)[1], -4.420), F(0, v), 0.006, 3, MANILA)
    return out


def chain(path, links, r=0.011):
    """Links laid along a line of points, each a quarter turn from the last."""
    far = [0.0]
    for p, q in zip(path, path[1:]):
        far.append(far[-1] + sqrt(dot(sub(q, p), sub(q, p))))

    def walk(t):
        d = t*far[-1]
        i = max(k for k in range(len(path) - 1) if far[k] <= d + 1e-9)
        return mix(path[i], path[i + 1], (d - far[i])/(far[i + 1] - far[i]))
    out = []
    for i in range(links):
        c, d = walk((i + 0.5)/links), unit(sub(walk((i + 1)/links), walk(i/links)))
        e = unit(cross(UP if abs(d[1]) < 0.8 else RIGHT, d))
        e = cross(d, e) if i % 2 else e
        out += cord([add(add(c, d, u), e, v) for u, v in ((0.051, 0.0), (0.024, 0.024), (-0.024, 0.024), (-0.051, 0.0), (-0.024, -0.024), (0.024, -0.024))], r, 3, STEEL if i % 2 else STEEL2, True, flat=cross(d, e))
    return out


def padlock(sign):
    """Chain round the midships cleat, over the rail and into a fat brass padlock, with a tail hanging down for Astra's shore chain."""
    p = on_plank(FORE if sign > 0 else AFT, sign*0.24, 'wale', 1.0, 0.0)
    P = lambda x, y, z: (p[0] + x, p[1] + y, p[2] + sign*z)
    half = ((0.080, -0.050, 0.016), (0.078, 0.030, 0.036), (0.045, 0.078, 0.066), (-0.031, 0.084, 0.086), (-0.100, 0.084, 0.040))
    out = chain([P(*q) for q in half] + [P(x, y, -z) for x, y, z in reversed(half)], 9)
    out += chain([P(0.082, -0.040, -0.052), P(0.084, -0.200, -0.078), P(0.082, -0.372, -0.082)], 4)
    body = [(-0.050, -0.198), (-0.038, -0.210), (0.038, -0.210), (0.050, -0.198), (0.050, -0.132), (0.038, -0.120), (-0.038, -0.120), (-0.050, -0.132)]
    out += prism(p[0] + 0.062, p[0] + 0.102, [(p[2] + z, p[1] + y) for z, y in body], BRASS)
    out += cord([P(0.082, y, z) for y, z in ((-0.122, -0.030), (-0.078, -0.030), (-0.052, -0.016), (-0.052, 0.016), (-0.078, 0.030), (-0.122, 0.030))], 0.0085, 5, STEEL)
    out += panel([P(0.106, -0.166 + 0.015*sin(tau*k/6), 0.015*cos(tau*k/6)) for k in range(6)], RIGHT, IRON)
    for y in (-0.190, -0.142):                                                                 # laminations
        out += panel([P(0.106, y, -0.048), P(0.106, y, 0.048), P(0.106, y + 0.005, 0.048), P(0.106, y + 0.005, -0.048)], RIGHT, (0x9C7830, 'metal'))
    return out


# ----------------------------------------------------------------------------
# further off. The same lines and colours with fewer planks
# ----------------------------------------------------------------------------
FORE1, AFT1, ROWS1 = (0.0, 1.2, 2.5, 3.9, 4.4, 4.9, 5.5), (-5.5, -4.7, -3.7, -2.5, -1.2, 0.0), [('bilge', 0.0), ('bilge', 0.45), ('bilge', 0.80), ('tops', 0.0), ('tops', 1.0), ('wale', 1.0)]


def shell(stations, rows, fore):
    """Planking, cap, belting, bulwark and deck, starboard half."""
    under = sum(1 for band, t in rows if band == 'bilge')
    out = sheet([[at(s, *row) for s in stations] for row in rows], lambda m: (max(m[0], 0.05), -0.35 if m[1] < 0 else 0.0, 0.25*m[2]/5.5),
                lambda i, k: (FOUL2 if (i + k) % 4 == 0 else FOUL) if i < under else (PINK, PINK2, PINK, PINK3)[(2*i + k) % 4])
    out += run(stations, lambda s: at(s, 'wale', 1.0), ((0.045, -0.012), (0.045, 0.044), (-0.108, 0.052), (-0.112, -0.012)), lambda i, k: None if k == 3 else WHITE if k == 1 else WHITE2, (SAWN, None) if fore else (WHITE2, SAWN))
    out += run(stations, lambda s: at(s, 'tops', 1.0), ((0.0, 0.056), (0.045, 0.0), (0.0, -0.056)), lambda i, k: None if k == 2 else WHITE if k == 0 else WHITE2, (SAWN, None) if fore else (None, SAWN))
    rim = lambda s: (wide(s, station(s)[4]) - SHELL, station(s)[4] - 0.012, raked(s, station(s)[4]))
    out += sheet([[deck_at(s, 1.0) for s in stations], [rim(s) for s in stations]], LEFT, lambda i, k: CREAM2 if k % 2 else CREAM)
    return out + sheet([[deck_at(s, h) for s in stations] for h in (0.0, 0.5, 1.0)], UP, lambda i, k: (0xA99B80, 'matte') if (i + k) % 2 else (0xB3A68C, 'matte'))


def section(fore):
    """The cut: sawn planks, the skin inside them, two frames with their beams, and the bulkhead. Starboard half."""
    way, sign, wall = (REAR, 1, 2.40) if fore else (FRONT, -1, -3.10)
    y, out = table(DECK, 0.0), []

    def skin(s, d=SHELL):
        h = table(DECK, s) - 0.045
        return [lining(s, i, d, ROWS1) for i in range(4)] + [(wide(s, h) - d, h, s)]
    for i in range(5):
        out += panel([at(0.0, *ROWS1[i]), at(0.0, *ROWS1[i + 1]), lining(0.0, i + 1, SHELL, ROWS1), lining(0.0, i, SHELL, ROWS1)], way, SAWN if i % 2 else SAWN2)
    edge = wide(0.0, y) - SHELL
    out += panel([(0.0, y + 0.055, 0.0), (edge, y, 0.0), (edge, y - 0.045, 0.0), (0.0, y + 0.010, 0.0)], way, SAWN)
    out += sheet([list(row) for row in zip(skin(0.0), skin(1.2*sign), skin(wall))], lambda m: (-1, 0.5 if m[1] < 0 else 0, 0), lambda i, k: OAK2 if i < 2 else OAK3 if k % 2 else OAK)
    out += panel(skin(wall) + [(0.0, table(DECK, wall) + 0.010, wall), (0.0, -0.700, wall)], way, CREAM2 if fore else (0x8FA09B, 'paint'))
    for s in (0.55*sign, 1.30*sign):
        out += sheet([skin(s), skin(s, SHELL + 0.085)], way, SAWN2)
        b = table(DECK, s)
        out += block(0.0, wide(s, b) - SHELL, b - 0.140, b - 0.020, s - 0.045, s + 0.045, OAK3, 'lru' + ('f' if fore else 'b'))
    return out


def spine(fore):
    """Keel, stem and sternpost with the corners left out."""
    if fore:
        low = [(0.0, -0.86), (0.0, -1.10), (2.5, -1.03), (4.02, -0.78), (4.60, -0.20), (4.82, 0.10), (4.64, 0.10), (4.02, -0.48), (2.5, -0.74)]
        top = [(4.82, 0.10), (5.08, 0.80), (5.50, 2.36), (5.50, 2.54), (5.37, 2.54), (5.10, 1.38), (4.64, 0.10)]
        return prism(-0.080, 0.080, low, lambda k: SAWN if k == 0 else FOUL, skip=(5, 6, 7, 8)) + prism(-0.080, 0.080, top, lambda k: WHITE if k in (2, 3) else PINK2, skip=(5, 6))
    post = [(0.0, -0.86), (0.0, -1.10), (-2.5, -1.15), (-5.16, -1.18), (-5.16, 0.02), (-4.98, 0.02), (-4.98, -1.02), (-4.62, -0.98), (-4.62, -0.50), (-2.5, -0.86)]
    return prism(-0.080, 0.080, post, lambda k: SAWN if k == 0 else FOUL, skip=(4, 8, 9))


def house_far(near):
    """Wheelhouse with flat panes. The nearer one keeps its door, its wheel and its cupboard."""
    (x0, z0), (x1, z1), (x2, z2) = CORNERS
    dark, out = (0x33494D, 'paint'), []
    for A, B, holes, pane in (((-x0, z0), (x0, z0), (0.06, 0.66), GLASS), ((x0, z0), (x1, z1), (0.06, 0.453), GLASS), ((x1, z1), (x2, z2), (0.10, 0.71, 0.84, 1.45), GLASS),
                              ((x2, z2), (-x2, z2), (0.12, 0.57), GLASS), ((-x2, z2), (-x1, z1), (1.21, 1.61), GLASS), ((-x1, z1), (-x0, z0), (0.06, 0.453), PINE2)):
        M, L, way = face_of(A, B)
        flat = lambda u0, u1, y0, y1, d, key: panel([M(u0, y0, d), M(u1, y0, d), M(u1, y1, d), M(u0, y1, d)], way, key)
        if near:
            out += flat(0, L, FOOT, SILL, 0.0, CREAM) + flat(0, L, HEAD, EAVES, 0.0, CREAM3) + flat(0, L, 1.500, 1.550, 0.012, PINK2)
            us = (0.0,) + holes + (L,)
            for k, (u0, u1) in enumerate(zip(us, us[1:])):
                out += flat(u0, u1, SILL, HEAD, 0.0, pane if k % 2 else CREAM3 if u1 - u0 > 0.2 else FRAME)
        else:
            out += flat(0, L, FOOT, EAVES, 0.0, CREAM) + flat(holes[0], holes[-1], SILL, HEAD, 0.025, dark if pane == GLASS else PINE2)
    for s in (1, -1):
        low, top = [(s*x, 2.352, z) for x, z in ((0.0, -1.310), (0.410, -1.310), (0.900, -1.625), (0.900, -3.505), (0.0, -3.505))], []
        top = [(x, 2.410 + 0.075*(1 - (x/0.90)**2), z) for x, y, z in low]
        for k in range(4):
            out += panel([low[k], low[k + 1], top[k + 1], top[k]], sub(middle((low[k], low[k + 1])), (0.0, 2.352, -2.40)), WHITE2)
        out += panel(top, UP, WHITE)
    n = 5 if near else 3
    out += rod((0.520, 2.400, -3.300), (0.520, 3.400, -3.300), 0.062, n, RUST, (False, True))
    if not near:
        return out
    out += rod((-0.520, 2.440, -2.560), (-0.520, 2.800, -2.560), 0.060, 5, STEEL2, (False, True)) + panel([(-0.540 + x, y, -3.432) for x, y in ((0.0, 0.640), (0.600, 0.640), (0.600, 2.080), (0.0, 2.080))], REAR, PINE2)
    out += block(-0.755, -0.520, 1.300, 2.030, -2.900, -2.260, PINE, 'lr') + flip(block(-0.745, -0.520, 1.683, 1.992, -2.892, -2.583, (0xE4D3AC, 'matte'), 'r')) + block(-0.770, -0.360, 0.620, 1.100, -2.960, -2.200, CREAM2, 'dl')
    for z0_, z1_, y0, y1 in ((-2.900, -2.260, 1.300, 1.683), (-2.583, -2.260, 1.683, 2.030), (-2.900, -2.583, 1.992, 2.030)):                    # round the hole
        out += panel([(-0.520, y, z) for y, z in ((y0, z0_), (y0, z1_), (y1, z1_), (y1, z0_))], RIGHT, WHITE)
    for z, y0, y1, key in ((-2.835, 1.683, 1.765, MUG[0]), (-2.738, 1.683, 1.765, MUG[1]), (-2.642, 1.683, 1.765, MUG[2]), (-2.815, 1.840, 1.960, TIN)):
        out += panel([(-0.590, y, z + e) for y, e in ((y0, -0.038), (y0, 0.038), (y1, 0.038), (y1, -0.038))], RIGHT, key)
    rim = lambda r, k: (r*cos(tau*k/8), 1.300 + 0.966*r*sin(tau*k/8), -1.770 + 0.259*r*sin(tau*k/8))
    for k in range(8):                                                                         # the wheel, flat
        out += panel([rim(0.250, k), rim(0.250, k + 1), rim(0.212, k + 1), rim(0.212, k)], REAR, FRAME)
    return out + block(-0.300, 0.300, 0.600, 1.260, -1.640, -1.480, CREAM2, 'df') + block(-0.420, 0.420, 1.430, 1.500, -1.650, -1.480, PINE2, 'flr')


def rig(near):
    """Mast, boom and the wires that matter."""
    k = lambda t: mix(MAST, TRUCK, t)
    n = 6 if near else 3
    out = (cord([k(0.0), k(0.62), k(1.0)], (0.092, 0.078, 0.045), n, SPAR, ends=(False, True)) if near else rod(k(0.0), k(1.0), 0.090, n, SPAR, (False, True), 0.055)) + stay(k(0.865), (0.0, 2.530, 5.400), 0.014, WIRE, 3)
    out += rod(HEEL, BOOM, 0.054, 5 if near else 3, SPAR2, (False, near))
    for s in (1, -1):
        for z, t in ((1.46, 0.845), (1.92, 0.850)) if near else ((1.92, 0.850),):
            p = at(z, 'wale', 1.0, 0.020)
            out += stay((s*p[0], p[1] + 0.045, z), add(k(t), RIGHT, s*0.055), 0.014, WIRE, 3)
    if not near:
        return out
    out += rod(k(0.860), k(0.992), 0.070, 6, WHITE, (False, False), 0.060) + stay(add(mix(HEEL, BOOM, 0.965), UP, 0.040), k(0.900), 0.013, WIRE, 3) + stay((0.0, 2.900, 0.275), (0.0, 1.120, 0.455), 0.015, MANILA, 3)
    for s in (1, -1):                                                                          # every other ratline
        for t in (0.20, 0.47, 0.74):
            a, b = (mix((s*at(z, 'wale', 1.0, 0.020)[0], at(z, 'wale', 1.0)[1] + 0.045, z), add(k(j), RIGHT, s*0.060), t) for z, j in ((1.46, 0.845), (1.92, 0.850)))
            out += rod(a, b, 0.014, 3, MANILA2)
    out += block(-0.150, 0.150, 0.760, 1.360, 1.990, 2.150, OAK, 'd') + block(0.050, 0.190, 0.880, 1.180, 1.885, 1.960, BLUEROPE, 'f')
    out += turned((0.0, 3.000, 0.135), DOWN, ((0.0, 0.025), (0.118, 0.080)), 6, TIN, (False, False)) + panel(ring((0.0, 2.888, 0.135), DOWN, 0.072, 6), DOWN, (0xF6EBC8, 'lamp'))
    c = add(k(0.930), FRONT, 0.080)
    return out + rod(add(c, UP, -0.050), add(c, UP, 0.055), 0.044, 5, (0xF6EBC8, 'lamp'), (True, True))


def mid_bow():
    out = side_of(shell(FORE1, ROWS1, True) + section(True) + flowers(True) + [p for p in scuppers(FORE1, True) if p[1] != RUST]) + [p for p in repairs(True) if p[1] != IRON]
    out += spine(True) + keelson(True) + rig(True) + nets(True)
    # hatch, with the tarpaulin still half off
    out += block(-0.620, 0.620, 0.560, 0.880, 0.340, 1.560, WHITE, 'd') + panel([(x, 0.900, z) for x, z in ((-0.120, 0.380), (0.285, 0.380), (0.285, 1.520), (-0.120, 1.520))], UP, (0xD8B27A, 'matte')) + panel([(x, 0.900, z) for x, z in ((0.285, 0.380), (0.570, 0.380), (0.570, 1.520), (0.285, 1.520))], UP, OAK3)
    out += sheet([[(x, y, z) for z in (0.310, 1.600)] for x, y in ((-0.665, 0.700), (-0.650, 0.910), (-0.100, 0.950))], (-0.5, 1.0, 0.0), (0x3F6653, 'matte'))
    # hauler
    axis = unit((0.88, 0.0, -0.47))
    drum = add((1.330, 1.640, 0.980), axis, -0.170)
    x, _, z = add(drum, axis, -0.100)
    e = at(0.98, 'wale', 1.0)
    out += turned(drum, axis, ((0.0, 0.235), (0.060, 0.245), (0.170, 0.135), (0.280, 0.245), (0.340, 0.235)), 8, BLACK, (True, True)) + panel(ring(add(drum, axis, 0.348), axis, 0.140, 6), axis, (0xD9A23A, 'paint'))
    out += rod(add(drum, axis, -0.190), drum, 0.084, 6, (0x2F6E8E, 'paint'), (True, False)) + rod((x, deck_y(x, z), z), (x, 1.560, z), 0.055, 5, STEEL2) + rod((e[0] - 0.030, e[1] + 0.095, 0.700), (e[0] - 0.030, e[1] + 0.095, 1.260), 0.045, 4, STEEL, (True, True))
    # foredeck, basket, and the hold
    out += prism(-0.300, 0.300, [(2.720, 0.820), (2.720, 1.390), (3.220, 1.380), (3.340, 1.285), (3.340, 0.930)], lambda k: PINK2 if k in (1, 2) else CREAM, skip=(4,))
    for s in (1, -1):
        out += block(*sorted((s*0.115, s*0.225)), 1.040, 1.640, 3.805, 3.915, OAK2, 'd')
    out += rod((-0.350, 1.430, 3.860), (0.350, 1.430, 3.860), 0.028, 4, IRON)
    out += placed(turned((0, 0, 0), UP, ((0.0, 0.225), (0.080, 0.205), (0.030, 0.110)), 8, BLUEROPE, (False, False)), (0.600, deck_y(0.600, 3.020), 3.020), 0.4, -0.200)
    out += placed(maund() + panel(ring((0, 0.275, 0), UP, 0.215, 6), UP, FISH), (1.130, deck_y(1.130, 0.360), 0.360))
    for x, y, z, yaw in ((-0.610, -0.578, 0.780, 0.05), (0.640, -0.578, 1.020, -0.24)):
        h = 0.330 if x < 0 else 0.165
        out += placed(block(-0.210, 0.210, 0.0, h, -0.360, 0.360, PINE, 'du') + panel([(-0.210, h, -0.360), (0.210, h, -0.360), (0.210, h, 0.360), (-0.210, h, 0.360)], UP, ICE), (x, y, z), yaw)
    return out + block(-0.900, 0.900, -0.560, -0.100, 1.372, 1.402, OAK2, 'dlrf')


def maund():
    return turned((0, 0, 0), UP, ((0.0, 0.180), (0.306, 0.252), (0.306, 0.210)), 7, lambda i, k: WICKER3 if i else WICKER, (False, False))


def mid_stern():
    out = side_of(shell(AFT1, ROWS1, False) + section(False) + [p for p in scuppers(AFT1, False) if p[1] != RUST]) + [p for p in repairs(False) if p[1] != IRON]
    out += spine(False) + keelson(False) + transom(ROWS1) + house_far(True)
    out += prism(-1.239, 1.239, [(-5.386, 1.328), (-5.386, 1.392), (-5.225, 1.396), (-5.225, 1.328)], WHITE) + panel([(-1.067, 0.790, -5.250), (1.067, 0.790, -5.250), (1.134, 1.330, -5.293), (-1.134, 1.330, -5.293)], FRONT, CREAM)
    # rudder and screw
    out += prism(-0.030, 0.030, [(-5.175, -1.150), (-5.175, -0.245), (-5.270, 0.100), (-5.500, 0.100), (-5.500, -1.000)], FOUL2, skip=(2,)) + prism(-0.030, 0.030, [(-5.270, 0.100), (-5.400, 1.310), (-5.400, 1.520), (-5.500, 1.520), (-5.500, 0.100)], WHITE, skip=(4,))
    out += block(-0.300, 0.300, 1.440, 1.478, -5.470, -5.420, IRON, 'd') + rod((0.0, -0.684, -4.605), (0.0, -0.750, -4.890), 0.045, 5, BRONZE, (False, True))
    for k in range(3):
        t = tau*k/3 + 0.5
        p = lambda r, w: (r*cos(t) - w*sin(t), -0.728 + r*sin(t) + w*cos(t), -4.794 + 0.7*w)
        out += panel([p(0.040, -0.030), p(0.200, -0.065), p(0.232, 0.0), p(0.200, 0.065), p(0.040, 0.030)], REAR, BRONZE)
    # mizzen
    foot, head = (0.0, 0.740, -4.350), (0.0, 4.290, -4.426)
    out += cord([foot, mix(foot, head, 0.55), head], (0.058, 0.050, 0.028), 5, SPAR, ends=(False, True)) + cord([(0.0, 1.300, -4.495), (0.0, 1.600, -4.485), (0.0, 2.250, -4.485), (0.0, 2.850, -4.485), (0.0, 3.560, -4.485)], (0.045, 0.125, 0.128, 0.115, 0.035), 5, lambda i, k: TAN2 if (i + k) % 2 else TAN, ends=(True, True))
    p = on_plank(AFT1, -4.000, 'wale', 1.0, -0.030)
    for s in (1, -1):
        out += stay((s*p[0], p[1] + 0.046, p[2]), (s*0.036, 3.740, -4.414), 0.013, WIRE, 3)
    # markers, boots, lifebuoy, rope, basket
    for a, b, tone, flag in (((-1.020, 0.690, -3.580), (-0.900, 3.460, -3.660), ORANGE, (0x202628, 'matte')), ((-1.160, 0.700, -3.760), (-1.130, 3.080, -4.000), (0xE8C65A, 'paint'), ORANGE)):
        q, r = mix(a, b, 0.985), mix(a, b, 0.880)
        out += rod(a, b, 0.018, 3, (0xCDA85E, 'matte')) + rod(mix(a, b, 0.27), mix(a, b, 0.37), 0.092, 5, tone, (True, True)) + panel([q, add(q, (0.0, -0.070, -0.350)), add(r, (0.0, -0.050, -0.330)), r], RIGHT, flag)
    for x, z, yaw, tone in ((-0.620, -1.260, 0.12, (0xFBF9F2, 'paint')), (-0.475, -1.225, -0.32, (0xCFC8B4, 'paint'))):
        out += placed(block(-0.056, 0.056, 0.090, 0.300, -0.062, 0.054, tone, 'd') + block(-0.048, 0.048, 0.0, 0.100, -0.058, 0.215, tone, 'd'), (x, deck_y(x, z), z), yaw)
    out += cord([(0.838, 1.120 + 0.212*cos(tau*k/8), -2.950 + 0.212*sin(tau*k/8)) for k in range(8)], 0.057, 3, lambda i, k: PINK2 if i % 2 else WHITE, True, flat=RIGHT)
    out += placed(turned((0, 0, 0), UP, ((0.0, 0.220), (0.080, 0.200), (0.030, 0.110)), 8, MANILA, (False, False)), (0.640, deck_y(0.640, -4.300), -4.300), 0.0, 0.07) + placed(maund(), (1.240, deck_y(1.240, -0.900), -0.900))
    # engine, from the cut
    out += block(-0.205, 0.205, -0.480, -0.130, -2.420, -1.220, GREY2, 'd') + block(-0.150, 0.150, -0.130, 0.180, -2.330, -1.290, GREY, 'd') + block(-0.085, 0.085, 0.180, 0.262, -2.285, -1.335, (0xC9CDC8, 'metal'), 'd')
    out += rod((0.0, -0.255, -1.205), (0.0, -0.255, -1.105), 0.235, 8, (0xA63C35, 'paint'), (False, True)) + panel(ring((0.0, -0.255, -1.096), FRONT, 0.150, 6), FRONT, STEEL2) + rod((0.240, 0.060, -1.390), (0.260, 0.090, -2.600), 0.048, 4, LAG, (True, False))
    out += rod((-1.180, 0.060, -2.760), (-1.180, 0.060, -1.620), 0.212, 6, LEAD, (False, True)) + block(0.510, 0.870, -0.600, -0.305, -1.430, -1.010, TAR, 'db')
    for s in (1, -1):
        out += block(*sorted((s*0.230, s*0.340)), -0.620, -0.430, -3.090, -0.860, OAK2, 'dbf')
    return out


def pennant_far(near):
    F = lambda x, u, v: (x, 4.236 - 0.360*v - 0.045*u, -4.462 - 0.640*u)
    if not near:
        return panel([F(0, 0, 0), F(0, 1, 0), F(0, 1, 1), F(0, 0, 1)], RIGHT, WHITE)
    out = sheet([[F(0.0, 0.0, v), F(-0.025, 0.55, v), F(0.010, 0.80 if v == 0.5 else 1.0, v)] for v in (0.0, 0.18, 0.5, 0.82, 1.0)], RIGHT, lambda i, k: THRIFT if i in (0, 3) else WHITE)
    for s in (1, -1):
        out += panel([add(F(-0.014, 0.30, 0.42), (s*0.012, 0.060*cos(tau*k/6), 0.064*sin(tau*k/6))) for k in range(6)], (s, 0, 0), THRIFT)
    return out


def padlock_far(sign):
    p = on_plank(FORE1 if sign > 0 else AFT1, sign*0.24, 'wale', 1.0, 0.0)
    P = lambda x, y, z: (p[0] + x, p[1] + y, p[2] + sign*z)
    half = ((0.080, -0.050, 0.016), (0.078, 0.030, 0.036), (0.045, 0.078, 0.066), (-0.031, 0.084, 0.086), (-0.100, 0.084, 0.040))
    out = cord([P(*q) for q in half] + [P(x, y, -z) for x, y, z in reversed(half)], 0.022, 3, lambda i, k: STEEL if i % 2 else STEEL2) + cord([P(0.082, -0.040, -0.052), P(0.084, -0.200, -0.078), P(0.082, -0.372, -0.082)], 0.022, 3, lambda i, k: STEEL if i % 2 else STEEL2)
    return out + prism(p[0] + 0.062, p[0] + 0.102, [(p[2] + z, p[1] + y) for z, y in ((-0.050, -0.210), (0.050, -0.210), (0.050, -0.120), (-0.050, -0.120))], BRASS) + cord([P(0.082, -0.122, -0.030), P(0.082, -0.056, -0.020), P(0.082, -0.056, 0.020), P(0.082, -0.122, 0.030)], 0.009, 3, STEEL)


# across the harbour: five planks a side, still a proper hull under the water
FORE2, AFT2, ROWS2 = (0.0, 1.2, 2.5, 3.9, 4.9, 5.5), (-5.5, -3.7, -1.2, 0.0), [('bilge', 0.0), ('bilge', 0.60), ('tops', 0.0), ('tops', 1.0), ('wale', 1.0)]


def far_half(fore):
    """Hull, white rail, white belting, deck, and a sawn face with the dark behind it. Starboard half of one half."""
    stations, way = (FORE2, REAR) if fore else (AFT2, FRONT)
    edge = lambda band, u, v: [add(at(s, band, 1.0), (u, v, 0.0)) for s in stations]
    y, thick = table(DECK, 0.0), 0.085
    out = sheet([[at(s, *row) for s in stations] for row in ROWS2], lambda m: (max(m[0], 0.05), -0.35 if m[1] < 0 else 0.0, 0.25*m[2]/5.5), lambda i, k: FOUL if i < 2 else PINK if (i + k) % 2 else PINK2)
    out += sheet([edge('wale', 0.045, -0.020), edge('wale', -0.112, 0.052)], (0.4, 1.0, 0.0), WHITE) + sheet([edge('tops', 0.024, -0.050), edge('tops', 0.024, 0.050)], RIGHT, WHITE2)
    out += sheet([[deck_at(s, 1.0) for s in stations], edge('wale', -0.100, 0.035)], LEFT, CREAM) + sheet([[deck_at(s, h) for s in stations] for h in (0.0, 1.0)], UP, (0xA99B80, 'matte'))
    for i in range(4):
        out += panel([at(0.0, *ROWS2[i]), at(0.0, *ROWS2[i + 1]), lining(0.0, i + 1, thick, ROWS2), lining(0.0, i, thick, ROWS2)], way, SAWN)
    return out + panel([(0.0, -0.850, 0.0)] + [lining(0.0, i, thick, ROWS2) for i in range(3)] + [(wide(0.0, y) - thick, y, 0.0), (0.0, y + 0.050, 0.0)], way, (0x3A2C22, 'matte'))


def far_bow():
    out = side_of(far_half(True)) + rig(False)
    out += prism(-0.080, 0.080, [(0.0, -1.100), (2.5, -1.030), (4.02, -0.780), (4.82, 0.100), (4.64, 0.100), (4.02, -0.480), (0.0, -0.860)], FOUL, skip=(3, 4, 5, 6))
    out += prism(-0.080, 0.080, [(4.82, 0.100), (5.50, 2.360), (5.50, 2.540), (5.36, 2.540), (4.64, 0.100)], PINK2, skip=(3, 4))
    axis = unit((0.88, 0.0, -0.47))
    drum = add((1.330, 1.640, 0.980), axis, -0.170)
    out += block(-0.620, 0.620, 0.600, 0.910, 0.340, 1.560, (0x4E7862, 'matte'), 'd') + rod(drum, add(drum, axis, 0.340), 0.235, 5, BLACK, (True, True))
    rim, peak = ((-1.540, 0.640, 0.140), (-0.740, 0.660, 0.140), (-0.740, 0.680, 1.380), (-1.540, 0.660, 1.380)), (-1.160, 1.300, 0.760)
    for k in range(4):
        m = middle((rim[k], rim[(k + 1) % 4]))
        out += panel([rim[k], rim[(k + 1) % 4], peak], (m[0] - peak[0], 0.6, m[2] - peak[2]), GREENNET if k % 2 else GREENNET2)
    return out


def far_stern():
    out = side_of(far_half(False)) + transom(ROWS2) + house_far(False)
    out += prism(-0.080, 0.080, [(0.0, -1.100), (-5.16, -1.180), (-5.16, 0.020), (-4.98, 0.020), (-4.98, -1.000), (-4.62, -0.980), (-4.62, -0.500), (0.0, -0.860)], FOUL, skip=(2, 3, 4, 5, 6, 7))
    out += prism(-0.035, 0.035, [(-5.175, -1.150), (-5.265, 0.100), (-5.500, 0.100), (-5.500, -1.000)], FOUL2, skip=(0, 1)) + prism(-0.035, 0.035, [(-5.270, 0.100), (-5.400, 1.520), (-5.500, 1.520), (-5.500, 0.100)], WHITE, skip=(0, 3))
    return out + rod((0.0, 0.740, -4.350), (0.0, 4.290, -4.426), 0.056, 3, SPAR, (False, True), 0.034) + cord([(0.0, 1.300, -4.490), (0.0, 1.950, -4.485), (0.0, 3.560, -4.485)], (0.060, 0.140, 0.055), 4, lambda i, k: TAN2 if k % 2 else TAN)


def far_bunting():
    """Every other flag, and twice the size, or there would be nothing to see."""
    out, cloth = [], (WHITE, THRIFT, LEAF, (0xE9C65E, 'paint'), PINK3, (0x2F6E8E, 'paint'))
    for p, q, flags in (((0.045, 2.585, 5.430), (0.050, 4.775, 1.906), 7), ((0.050, 4.775, 1.906), (0.045, 3.062, 0.232), 4)):
        half = 0.150/sqrt(dot(sub(q, p), sub(q, p)))
        for k in range(flags):
            t = (k + 0.5)/(flags + 0.2)
            c = mix(p, q, t)
            out += panel([mix(p, q, t - half), mix(p, q, t + half), (c[0], c[1] - 0.340, c[2])], RIGHT, cloth[(k + flags) % 6])
    return out


# ----------------------------------------------------------------------------
# the whole boat
# ----------------------------------------------------------------------------
def near_bow():
    half = planking(FORE) + rails(FORE, True) + bulwarks(FORE, True) + scuppers(FORE, True) + deck(FORE, True) + inside(True) + sole(True) + flowers()
    out = side_of(half) + repairs(True) + backbone(True) + keelson(True) + mast() + hatch() + hauler() + foredeck() + nets() + hold() + mooring(True)
    return out + placed(catch(), (1.130, deck_y(1.130, 0.360) - 0.006, 0.360), 0.5) + hank((0.120, 1.196, 1.928), 0.074, 0.330, (BLUEROPE, (0x275C8C, 'matte')))


def near_stern():
    half = planking(AFT) + rails(AFT, False) + bulwarks(AFT, False) + scuppers(AFT, False) + deck(AFT, False) + inside(False) + sole(False)
    out = side_of(half) + repairs(False) + transom() + backbone(False) + keelson(False) + house() + cupboard() + helm() + mooring(False)
    return out + engine() + steerage() + mizzen() + markers() + lifebuoy() + clutter()


def parts(lod):
    """Everything at one level, as (part, pieces)."""
    if lod == 2:
        return ('bow', far_bow()), ('stern', far_stern()), ('bunting', far_bunting()), ('flag', pennant_far(False))
    plain = lod == 1
    return (('bow', mid_bow() if plain else near_bow()), ('stern', mid_stern() if plain else near_stern()),
            ('bowmarks', side_of(chalk(1, plain) + board(1, plain))), ('aftmarks', side_of(chalk(-1, plain) + board(-1, plain))),
            ('bunting', bunting(plain)), ('flag', pennant_far(True) if plain else pennant()),
            ('locking1', padlock_far(1) if plain else padlock(1)), ('locking2', padlock_far(-1) if plain else padlock(-1)))


def anchors():
    """The header's fixed points, worked out from the lines instead of typed. A frame is (middle, right, up, out). Nothing here needs Blender."""
    port = lambda f: ((-f[0][0], f[0][1], f[0][2]), (f[1][0], -f[1][1], -f[1][2]), (-f[2][0], f[2][1], f[2][2]), (-f[3][0], f[3][1], f[3][2]))
    front, back = sign_frame(1), sign_frame(-1)
    spots = dict(name=lettering('name'), number=lettering('number'), front=(add(front[0], front[1], -0.0775),) + front[1:], back=(add(back[0], back[1], 0.0775),) + back[1:])
    spots.update({key + '_port': port(frame) for key, frame in list(spots.items())})
    bow, quarter = at(4.4, 'wale', 1.0), at(-4.7, 'wale', 1.0)
    spots.update(boomlight=(0.0, 2.890, 0.135), masthead=add(mix(MAST, TRUCK, 0.930), FRONT, 0.080), bitts=(0.0, 1.510, 3.860), bowchock=(bow[0] - 0.031, bow[1] + 0.095, bow[2]), quarterchock=(quarter[0] - 0.031, quarter[1] + 0.095, quarter[2]),
                 springs=(PIVOT['locking1'], PIVOT['locking2']), cupboard=(-0.520, 1.8375, -2.7375), wheel=(0.0, 1.300, -1.770), stove=(-0.520, 2.810, -2.560), exhaust=(0.520, 3.430, -3.410))
    return spots


def create(a):
    for lod in (0, 1, 2):
        a.asset(NAME, lod)
        for part, pieces in parts(lod):
            a.part(part, PIVOT[part])
            send(a, pieces)
