"""Hard Shoulder FM · group 96 · notyet. A cake for sixty, and what else was on the table that morning.

Metres, +Y up, +Z the audience, each model standing on its own origin. Every pivot is 0, 0, 0. Somebody at +Z has +X on their left, so words on top run from
+X to -X. Frames are (middle; right; up; out) and text runs along right.

party       parts board front back last crumbs towel, all three levels (no crumbs at level 2). Board 0.86 x 0.64, cake 0.64 x 0.41, mast top y 0.289, towel top 0.296
  FOUR STATES   under the towel: board front back last towel.   whole: board front back last.   half gone: board back last crumbs.   NOT YET: board last crumbs
                The cuts are at x 0 and x -0.198. Fruit matches across each cut. crumbs carries the knife, lying where the front half stood; the crumbs that
                belong further aft are inside the back half and only show once that goes. The scored line at x 0 is on front and back, top and sides.
  HEDLEY        0, 0.1180, 0.085;  -0.9996, -0.0280, 0;  -0.0003, 0.0120, -0.9999;  -0.0280, 0.9995, 0.0120.  Letters up to 0.070 wide, 0.080 tall, middles at
                x 0.2505 0.1485 0.0475 -0.0475 -0.1485 -0.2505, y 0.1180 + 0.028 x. Then the scored line falls between D and L, and Y is whole on last
  41 YEARS      0, 0.1171, 0.158, same axes, clear 0.30 x 0.034. It stops short of the second cut, so last keeps nothing but its Y
  NOT YET       on towel: 0, 0.1715, 0.110;  -0.9996, -0.0280, 0;  -0.0091, 0.3259, -0.9454;  -0.0265, 0.9450, 0.3260.  Clear 0.31 x 0.105, sit it 4 mm out
                The towel is worked out to clear the mast, the stay, the wheelhouse, the flowers and little Hedley by 3 mm or more. It is dead flat under the patch
tallydoor   0.305 square, 0.018 thick, inside (+Z) face at z 0.009, tallies on the panel 4.5 mm down. Exactly 27 strokes in both levels: five bundles of five and two.
            Hinge down the -X edge, pin at x -0.154, z 0.010. Pull on the back at 0.115, 0.1525. It fits the hole in seathrift's tea cupboard, see that header
bagphone    parts body screen bag. Display middle 0, 0.0222, -0.028, 0.034 wide, 0.028 tall; right -1, 0, 0; up 0, 0, -1; out 0, 1, 0. The crack is on body, 1.8 mm
            above it, and stays dark or pale over whatever you light. bag is window material with white creases, and has no polythene over the display at all
swimbag     0.50 x 0.21 x 0.147 high, 0.237 to the top of the grip. Carry it at 0, 0.2165, 0. The sum: 4,750 twenties is 48 bundles, the last half full, stacked three
            long, two wide and eight high, 447 x 160 x 92 mm, and this is that with a zip round it. Loose threads are on the +Z grip near x 0.07
travelrug   0.45 x 0.20, axis X. Handle at 0, 0.235, 0, buckles above the +Z side
airletter   mouth and flap to -Z. Number: 0.020, 0.0138, 0.024;  -1, 0, 0;  0, 0.1867, -0.9824;  0, 0.9824, 0.1867.  Clear 0.095 x 0.030, flat, near level only
fishback    nose +X, back to -Z, belly to +Z, 0.30 long. Pick it up at 0.02, 0.017, 0. The underside is finished, with its own eye and fin

DRESSING    Cake in the middle of the table, bow to the audience's left. Nothing else within 0.45 of it, the towel needs to be the only strange thing out there.
            fishback wants to be lying straight on the table where a plate should be. tallydoor leans well against anything at 12 degrees, inside out. bagphone
            and airletter are made to lie side by side, 0.26 apart. swimbag goes under something, never on it. travelrug sits on the seat of a chair

Triangles by hand count, near middle far: party 4265 1058 52, tallydoor 516 111, bagphone 640 134, swimbag 902 172 40, travelrug 821 180 28, airletter 254 34,
fishback 243 84. I have not run any of it.
"""
from math import cos, sin, sqrt, pi, tau, atan2

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)
ORIGIN = (0.0, 0.0, 0.0)
BRASS, STEEL, DARK = (0xC79E45, 'metal'), (0xB4BFC3, 'metal'), (0x22272B, 'matte')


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


def table(rows, t):
    if t <= rows[0][0]:
        return rows[0][1]
    for (a, u), (b, v) in zip(rows, rows[1:]):
        if t <= b:
            return u + (v - u)*(t - a)/(b - a)
    return rows[-1][1]


def chance(n, seed=0.0):
    """The same number between 0 and 1 every time it is asked."""
    return (sin(12.9898*n + 78.233*seed)*43758.5453) % 1.0


def panel(pts, toward, key):
    """One face turned to look along toward, a direction or a function of its middle. Repeated points are dropped and a warped quad is split along its proud diagonal."""
    toward = toward(middle(pts)) if callable(toward) else toward
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-12 for r in p):
            p.append(q)
    if len(p) < 3 or key is None:
        return []
    n = ORIGIN
    for q, r in zip(p, p[1:] + p[:1]):
        n = add(n, cross(sub(q, p[0]), sub(r, p[0])))
    if dot(n, toward) < 0:
        p.reverse()
    if len(p) == 4:
        m = cross(sub(p[1], p[0]), sub(p[2], p[0]))
        d = dot(m, sub(p[3], p[0]))/(sqrt(dot(m, m)) or 1.0)
        if abs(d) > 5e-6:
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
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP), b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def prism(y0, y1, plan, key, ends=(True, True)):
    """An (x, z) outline standing from y0 to y1. key is a finish or key(k) for the edge from point k, -1 for the ends."""
    pick, plan = key if callable(key) else (lambda k: key), list(plan)
    s = 1 if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(plan, plan[1:] + plan[:1])) > 0 else -1
    out = []
    for k, (p, q) in enumerate(zip(plan, plan[1:] + plan[:1])):
        out += panel([(p[0], y0, p[1]), (q[0], y0, q[1]), (q[0], y1, q[1]), (p[0], y1, p[1])], (s*(q[1] - p[1]), 0, -s*(q[0] - p[0])), pick(k))
    for on, y, way in ((ends[0], y0, DOWN), (ends[1], y1, UP)):
        if on:
            out += panel([(x, y, z) for x, z in plan], way, pick(-1))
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
    spokes = ring(ORIGIN, d, 1.0, n, turn)
    for i, ((h0, r0), (h1, r1)) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            j = (k + 1) % n
            away = add(spokes[k], spokes[j])
            look = add((away[0]*(h1 - h0), away[1]*(h1 - h0), away[2]*(h1 - h0)), d, r0 - r1)
            out += panel([loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]], look, pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub(ORIGIN, d), pick(0, 0))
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
# party. The cake: 64 by 41 cm, a good 12 high, and nobody's spirit level was consulted
# ----------------------------------------------------------------------------
ICING, ICING2, ROSE, ROSE2, MARZIPAN, CAKE, CAKE2, CAKE3 = (0xF8F4EC, 'paint'), (0xEBE5DA, 'paint'), (0xF29BB5, 'paint'), (0xE283A2, 'paint'), (0xEBCF88, 'matte'), (0x4C2C1F, 'matte'), (0x5E3A28, 'matte'), (0x3B2118, 'matte')
SEA, SEA2, FOIL, DOILY, SATIN, SCORE, LEAF, STALK, THRIFT, THRIFT2 = (0xA7D2E3, 'paint'), (0x74B4D1, 'paint'), (0xC8CDCF, 'metal'), (0xFBFAF6, 'matte'), (0xDB6E98, 'paint'), (0xB7A78B, 'matte'), (0x6BA35C, 'paint'), (0x4C8650, 'paint'), (0xC63D78, 'paint'), (0xEC93B6, 'paint')
FRUIT = ((0x2A191C, 'matte'), (0x8C5A2B, 'matte'), (0xB5213A, 'paint'), (0x33201F, 'matte'), (0xE08E33, 'paint'), (0x7A4A24, 'matte'), (0xEAD6AC, 'matte'), (0x2A191C, 'matte'), (0xC32A42, 'paint'))      # raisin sultana cherry currant peel almond
CUT, FLOOR = -0.198, 0.012                                                                     # where the second cut goes, and the top of the board
CORNER = ((0.285, 0.205, 0.26, 0.97), (0.309, 0.196, 0.71, 0.71), (0.320, 0.172, 0.97, 0.26))  # one corner in plan: x, z, and the way it faces
ENDS = CORNER + tuple((x, -z, u, -w) for x, z, u, w in CORNER[::-1])
RUNS = dict(front=(((0.0, 0.205, 0.0, 1.0),) + ENDS + ((0.0, -0.205, 0.0, -1.0),),),
            back=(((CUT, 0.205, 0.0, 1.0), (0.0, 0.205, 0.0, 1.0)), ((0.0, -0.205, 0.0, -1.0), (CUT, -0.205, 0.0, -1.0))),
            last=(((CUT, -0.205, 0.0, -1.0),) + tuple((-x, z, -u, w) for x, z, u, w in ENDS[::-1]) + ((CUT, 0.205, 0.0, 1.0),),))     # the outside of each piece, walked round


def top(x, z):
    """The icing on top. One flat plane for the lettering, down a degree and a half towards the stern."""
    return 0.119 + 0.028*x - 0.012*z


def off(p, d, drop=None):
    """Point on the outside of the cake, d proud of the outline, drop below the top. No drop means the board."""
    x, z = p[0] + d*p[2], p[1] + d*p[3]
    return (x, FLOOR if drop is None else top(x, z) - drop, z)


def iced(name):
    """White icing over one piece: sides that lean out at the foot, a soft edge, and the top."""
    out, cx = [], dict(front=0.12, back=-0.1, last=-0.25)[name]
    for run in RUNS[name]:
        lines = [[off(p, d, drop) for p in run] for d, drop in ((0.004, None), (0.0, 0.013), (-0.0035, 0.0035), (-0.012, 0.0))]
        out += sheet(lines, lambda m: (m[0] - cx if name != 'back' else 0.0, 0.03, 1.5*m[2]), lambda i, k: ICING2 if i == 0 and k % 3 == 1 else ICING)
    return out + panel([off(p, -0.012, 0.0) for run in RUNS[name] for p in run], UP, ICING)


def cut_face(xc, way, seed):
    """A cut edge: white icing, rose sugarpaste, marzipan, then a very good fruit cake. Both sides of a cut get the same seed, so the cherries match."""
    side = ((0.209, None, -1.0, 0.0), (0.205, 0.013, -1.0, -0.25), (0.2015, 0.0035, -0.85, -0.85), (0.193, 0.0, -0.35, -1.0))
    path = [(s*z, FLOOR if drop is None else top(xc, s*z) - drop, s*iz, iy) for s, rows in ((1, side), (-1, side[::-1])) for z, drop, iz, iy in rows]
    lines = [[(xc, y + d*iy, z + d*iz) for z, y, iz, iy in path] for d in (0.0, 0.0070, 0.0115, 0.0215)]
    look = (way, 0, 0)
    out = sheet(lines, look, lambda i, k: (ICING, ROSE, MARZIPAN)[i]) + panel(lines[-1], look, CAKE)
    tall = top(xc, 0.0) - 0.0235 - FLOOR
    blob = lambda z, y, rz, ry, n, lift, turn: [(xc + way*lift, y + ry*(0.86 + 0.28*chance(k + turn, seed))*sin(tau*k/n + turn), z + rz*(0.86 + 0.28*chance(3*k + turn, seed))*cos(tau*k/n + turn)) for k in range(n)]
    for i in range(8):                                                                         # crumb: paler and darker patches
        for j in range(2):
            k = i + 8*j
            out += panel(blob(-0.150 + 0.0428*i + 0.005*chance(k, seed), FLOOR + tall*(0.27 + 0.47*j) + 0.003*chance(k + 40, seed), 0.0165, 0.0150, 4, 0.0010, 0.6 + 0.5*chance(k + 9, seed)), look, CAKE2 if (i + j) % 2 else CAKE3)
    for i in range(10):                                                                        # and fruit, a lot of it
        for j in range(3):
            k = i + 10*j
            z, y = -0.164 + 0.0344*i + 0.011*(j % 2) + 0.009*chance(k, seed + 0.3), FLOOR + tall*(0.165 + 0.325*j) + 0.0045*(chance(k + 70, seed) - 0.5)
            r = 0.0044 + 0.0036*chance(k + 21, seed)
            out += panel(blob(z, y, r*1.12, r*0.88, 5, 0.0024, tau*chance(k + 5, seed)), look, FRUIT[int(97*chance(k + 33, seed)) % 9])
    return out


def along(run, pitch, d):
    """Places every pitch or so along the outline, d proud of it, fitted so that none straddles a cut: (x, z), forwards, outwards, half a step."""
    pts = [(p[0] + d*p[2], p[1] + d*p[3]) for p in run]
    legs = [sqrt((q[0] - p[0])**2 + (q[1] - p[1])**2) for p, q in zip(pts, pts[1:])]
    n = max(1, int(sum(legs)/pitch + 0.5))
    step, out = sum(legs)/n, []
    for k in range(n):
        s, i = (k + 0.5)*step, 0
        while s > legs[i] and i < len(legs) - 1:
            s, i = s - legs[i], i + 1
        fx, fz = (pts[i + 1][0] - pts[i][0])/legs[i], (pts[i + 1][1] - pts[i][1])/legs[i]
        out.append(((pts[i][0] + s*fx, 0.0, pts[i][1] + s*fz), (fx, 0.0, fz), (-fz, 0.0, fx), step/2))
    return out


def crest(c, f, o, l, w, h, key, under):
    """One little piped wave: a tail, two flanks and a curl leaning forwards."""
    p0, p1, p2, p3 = add(add(c, f, -l), o, w), add(add(c, f, -l), o, -w), add(add(c, f, 0.72*l), o, -w), add(add(c, f, 0.72*l), o, w)
    q, r = add(add(c, f, 0.96*l), UP, h), add(add(c, f, -0.25*l), UP, 0.74*h)
    back = sub(ORIGIN, f)
    return panel([p0, p1, r], add(back, UP), key) + panel([p0, r, q, p3], add(o, UP, 0.5), key) + panel([p1, p2, q, r], add(sub(ORIGIN, o), UP, 0.5), key) + panel([p3, q, p2], add(f, UP, -0.2), under)


def piping(name):
    """Shells round the foot, waves round the top, a satin ribbon in between."""
    out = []
    for run in RUNS[name]:
        for k, (c, f, o, l) in enumerate(along(run, 0.036, 0.006)):
            c = (c[0], FLOOR, c[2])
            a, b, e, g, m = add(c, f, -1.04*l), add(add(c, f, -0.45*l), o, 0.013), add(add(c, f, 0.45*l), o, 0.011), add(c, f, 1.04*l), add(add(add(c, f, -0.12*l), o, 0.003), UP, 0.0175)
            for p, q in ((a, b), (b, e), (e, g)):
                out += panel([p, q, m], add(o, UP, 0.6), ROSE if k % 4 == 2 else ICING)
        for c, f, o, l in along(run, 0.044, -0.0135):
            out += crest((c[0], top(c[0], c[2]) - 0.001, c[2]), f, o, l, 0.0092, 0.0138, ICING, SEA)
        out += sheet([[(p[0] + 0.0056*p[2], y, p[1] + 0.0056*p[3]) for p in run] for y in (0.034, 0.060)], lambda m: (m[0] if abs(m[2]) < 0.2 else 0.0, 0.0, 6*m[2]), SATIN)
    return out


def scored(s):
    """Half of the line down the middle. Somebody has already measured."""
    out = panel([(s*x, top(0, z) + 0.0018, z) for x, z in ((0.0006, -0.193), (0.0042, -0.193), (0.0042, 0.193), (0.0006, 0.193))], UP, SCORE)
    for w in (1, -1):
        out += panel([(s*0.0006, 0.063, w*0.2087), (s*0.0042, 0.063, w*0.2087), (s*0.0042, 0.104, w*0.2069), (s*0.0006, 0.104, w*0.2069)], (0, 0, w), SCORE)
    return out


def bow():
    """The ribbon's bow, on the audience's side of the front half."""
    c, out = (0.165, 0.047, 0.2125), []
    for s in (1, -1):
        for pts, key in (((0.004, 0.0035, 0.004), (0.036, 0.013, 0.0085), (0.036, 0.004, 0.0085), (0.004, 0.0, 0.004)), SATIN), (((0.004, 0.0, 0.004), (0.036, -0.004, 0.0085), (0.036, -0.013, 0.0085), (0.004, -0.0035, 0.004)), ROSE), (((0.004, 0.0, 0.0035), (0.036, 0.0045, 0.002), (0.036, -0.0045, 0.002)), ROSE2):
            out += panel([add(c, (s*x, y, z)) for x, y, z in pts], FRONT, key)
        out += panel([add(c, (s*0.036, 0.013, 0.0085)), add(c, (s*0.041, 0.0, 0.004)), add(c, (s*0.036, -0.013, 0.0085))], (s, 0, 0.5), ROSE2)
        out += panel([add(c, (s*0.002, -0.004, 0.003)), add(c, (s*0.010, -0.002, 0.003)), add(c, (s*0.027, -0.031, 0.0045)), add(c, (s*0.017, -0.034, 0.0045))], FRONT, SATIN)
    return out + block(c[0] - 0.0065, c[0] + 0.0065, c[1] - 0.007, c[1] + 0.007, c[2], c[2] + 0.0105, ROSE2, 'b')


def cake_board():
    """Foil drum with a ribbon round its edge and a paper doily under the cake."""
    out = block(-0.430, 0.430, 0.0, FLOOR, -0.320, 0.320, FOIL, 'd')
    for a, b in (((-0.4315, 0.3215), (0.4315, 0.3215)), ((0.4315, 0.3215), (0.4315, -0.3215)), ((0.4315, -0.3215), (-0.4315, -0.3215)), ((-0.4315, -0.3215), (-0.4315, 0.3215))):
        out += panel([(a[0], 0.0025, a[1]), (b[0], 0.0025, b[1]), (b[0], 0.0100, b[1]), (a[0], 0.0100, a[1])], (a[0] + b[0], 0, a[1] + b[1]), SATIN)
    y = FLOOR + 0.0016
    out += panel([(x, y, z) for x, z in ((-0.362, -0.247), (0.362, -0.247), (0.362, 0.247), (-0.362, 0.247))], UP, DOILY)
    for n, half, edge, along_x in ((11, 0.362, 0.247, True), (8, 0.247, 0.362, False)):         # scallops
        w = 2*half/n
        for k in range(n):
            u = -half + (k + 0.5)*w
            for s in (1, -1):
                pts = [(u - w/2, edge), (u - 0.30*w, edge + 0.017), (u + 0.30*w, edge + 0.017), (u + w/2, edge)]
                out += panel([(p, y, s*q) if along_x else (s*q, y, p) for p, q in pts], UP, DOILY)
    return out


# the boat on top. Forty centimetres of her, bow to +X, so the audience gets her port side
ZB = -0.095
LINES = ((-0.190, -0.196, 0.034, 0.044, 0.0520), (-0.150, -0.152, 0.050, 0.060, 0.0460), (-0.075, -0.075, 0.058, 0.068, 0.0415), (0.0, 0.0, 0.058, 0.068, 0.0425),
         (0.060, 0.061, 0.050, 0.064, 0.0475), (0.113, 0.116, 0.034, 0.051, 0.0570), (0.154, 0.161, 0.015, 0.031, 0.0700), (0.188, 0.203, 0.002, 0.006, 0.0860))      # x at the foot and the rail, half breadth at each, height
LIQUORICE, BISCUIT, SUIT, FACE, HAIR, BLACK, WHITE = (0x2B2226, 'matte'), (0xC08A4A, 'matte'), (0x5D3B29, 'matte'), (0xE48872, 'matte'), (0xF7F5EF, 'matte'), (0x1F2124, 'matte'), (0xF7F5EF, 'paint')


def aboard(x, y, z):
    return (x, top(x, ZB) - 0.0015 + y, ZB + z)


def little_hedley():
    """Marzipan, five centimetres, in his good suit. The baker had a photograph and a grudge."""
    out = block(-0.0095, 0.0095, 0.0, 0.0065, -0.0060, 0.0085, BLACK, 'd') + turned((0, 0.005, 0), UP, ((0.0, 0.0095), (0.012, 0.0120), (0.024, 0.0108), (0.0285, 0.0060)), 6, SUIT, (False, False), pi/6)
    out += panel([(-0.0040, 0.0325, 0.0092), (0.0040, 0.0325, 0.0092), (0.0, 0.0205, 0.0122)], FRONT, WHITE) + panel([(-0.0012, 0.0320, 0.0108), (0.0012, 0.0320, 0.0108), (0.0, 0.0215, 0.0138)], FRONT, THRIFT)
    out += rod((0.0095, 0.0275, 0.0), (0.0185, 0.0400, 0.0030), 0.0034, 4, SUIT) + turned((0.0185, 0.0395, 0.0030), (0.4, 0.9, 0.1), ((0.0, 0.0026), (0.0030, 0.0034), (0.0062, 0.0016)), 5, FACE)                 # waving
    out += cord([(-0.0095, 0.0275, 0.0), (-0.0170, 0.0195, 0.0010), (-0.0105, 0.0140, 0.0060)], 0.0033, 4, SUIT, ends=(False, True))
    out += turned((0, 0.0325, 0.0005), UP, ((0.0, 0.0045), (0.0040, 0.0088), (0.0120, 0.0092), (0.0165, 0.0065)), 6, FACE, (False, False), pi/6)
    out += turned((0, 0.0440, -0.0008), UP, ((0.0, 0.0094), (0.0045, 0.0099), (0.0078, 0.0066)), 6, HAIR, (False, True), pi/6)
    out += panel([(-0.0016, 0.0400, 0.0086), (0.0016, 0.0400, 0.0086), (0.0, 0.0432, 0.0086)], FRONT, (0xC9604F, 'matte')) + panel([(-0.0016, 0.0400, 0.0086), (0.0016, 0.0400, 0.0086), (0.0, 0.0404, 0.0114)], DOWN, (0xC9604F, 'matte'))
    for s in (1, -1):
        out += panel([(s*0.0034 + u, 0.0432 + v, 0.0092) for u, v in ((-0.0010, 0.0), (0.0, 0.0012), (0.0010, 0.0), (0.0, -0.0012))], FRONT, BLACK)
    return out


def iced_boat(fore):
    """Half of a pink sugar boat, cut where the cake is cut. She has a barley sugar mast and a chocolate hatch."""
    rows, way = [r for r in LINES if (r[0] >= 0 if fore else r[0] <= 0)], -1 if fore else 1
    out = []
    for s in (1, -1):
        foot, strake, rail = ([aboard(mix((b,), (t,), f)[0], f*h, s*(w0 + (w1 - w0)*g)) for b, t, w0, w1, h in rows] for f, g in ((0.0, 0.0), (0.62, 0.72), (1.0, 1.0)))
        out += sheet([foot, strake, rail], lambda m: (0.4*m[0] if fore else 0.0, 0.0, s), lambda i, k: ROSE if (i + k) % 2 else (0xEE93AF, 'paint'))
        out += cord([add(p, (0, 0, s*0.001)) for p in strake], 0.0022, 3, ICING, turn=pi/6) + cord(rail, 0.0031, 4, WHITE, ends=(fore, not fore), turn=pi/4)
    deck = lambda s, r: aboard(r[0] + 0.72*(r[1] - r[0]), 0.72*r[4], s*(r[2] + 0.80*(r[3] - r[2]) - 0.0010))
    out += sheet([[deck(s, r) for r in rows] for s in (1, -1)], UP, lambda i, k: MARZIPAN if k % 2 else (0xF1DDA6, 'matte'))
    face = lambda i, lift: [add(aboard(0.0, y, z), (way*lift, 0, 0)) for z, y in ((-0.058 + i, 0.0), (-0.0652 + i, 0.0264), (-0.0660 + i, 0.0306 - 0.5*i), (0.0660 - i, 0.0306 - 0.5*i), (0.0652 - i, 0.0264), (0.058 - i, 0.0))]
    out += panel(face(0.0, 0.0), (way, 0, 0), ROSE) + panel(face(0.0040, 0.0010), (way, 0, 0), MARZIPAN) + panel(face(0.0085, 0.0020), (way, 0, 0), CAKE)                                                          # what she is made of
    for k, (z, y) in enumerate(((-0.040, 0.010), (-0.022, 0.018), (-0.004, 0.009), (0.016, 0.017), (0.036, 0.010))):
        out += panel([add(aboard(0.0, y + 0.0046*sin(tau*j/5 + k), z + 0.0058*cos(tau*j/5 + k)), (way*0.0032, 0, 0)) for j in range(5)], (way, 0, 0), FRUIT[2*k % 9])
    for z in (1, -1):                                                                          # the line goes over her as well
        out += panel([add(aboard(0.0, y, z*w), (-way*x, 0, 0)) for x, y, w in ((0.0006, 0.002, 0.0600), (0.0040, 0.002, 0.0600), (0.0040, 0.0262, 0.0670), (0.0006, 0.0262, 0.0670))], (0, 0, z), SCORE)
    out += panel([add(aboard(0.0, 0.0322, z), (-way*x, 0, 0)) for x, z in ((0.0006, -0.064), (0.0040, -0.064), (0.0040, 0.064), (0.0006, 0.064))], UP, SCORE)
    if fore:
        foot, head = aboard(0.052, 0.032, 0.0), aboard(0.052, 0.165, 0.0)
        out += cord([mix(foot, head, t) for t in (0.0, 0.25, 0.5, 0.75, 1.0)], 0.0043, 6, lambda i, k: (THRIFT2, ICING, ICING)[(i + k) % 3], ends=(False, True)) + turned(add(head, UP, -0.001), UP, ((0.0, 0.0030), (0.0025, 0.0052), (0.0050, 0.0025)), 6, THRIFT)
        out += rod(aboard(0.048, 0.062, 0.0), aboard(0.0085, 0.098, 0.0), 0.0028, 5, BISCUIT, (False, True))
        out += rod(add(head, UP, -0.012), aboard(0.200, 0.087, 0.0), 0.0011, 3, LIQUORICE) + rod(add(head, UP, -0.030), aboard(0.010, 0.099, 0.0), 0.0010, 3, LIQUORICE)
        for s in (1, -1):
            out += rod(add(head, UP, -0.014), aboard(0.066, 0.049, s*0.0625), 0.0011, 3, LIQUORICE)
        out += block(0.011, 0.040, aboard(0.025, 0.030, 0)[1], aboard(0.025, 0.0385, 0)[1], ZB - 0.021, ZB + 0.021, CAKE2, 'd')
        heap = [aboard(x, y, z) for x, y, z in ((0.010, 0.032, 0.030), (0.045, 0.034, 0.030), (0.048, 0.034, 0.055), (0.012, 0.032, 0.058), (0.028, 0.049, 0.043))]
        for k in range(4):
            out += panel([heap[k], heap[(k + 1) % 4], heap[4]], sub(add(middle((heap[k], heap[(k + 1) % 4])), UP, 0.012), middle(heap[:4])), LEAF if k % 2 else STALK)
        for k, x in enumerate((0.098, 0.112, 0.126)):                                         # three thrifts by the name, port side
            c = aboard(x, 0.041 + 0.0030*(k == 1) + 0.0035*k, (0.0546, 0.0522, 0.0462)[k])
            out += panel([add(c, (0.0042*cos(tau*j/6), 0.0042*sin(tau*j/6), 0.0)) for j in range(6)], FRONT, THRIFT)
        return out
    out += panel([aboard(-0.190, 0.0, 0.034), aboard(-0.196, 0.052, 0.044), aboard(-0.196, 0.052, -0.044), aboard(-0.190, 0.0, -0.034)], LEFT, ROSE) + cord([aboard(-0.196, 0.052, 0.046), aboard(-0.196, 0.052, -0.046)], 0.0031, 4, WHITE, turn=pi/4)
    y = lambda v, x=-0.097: aboard(x, v, 0)[1]
    out += block(-0.130, -0.064, y(0.029), y(0.094), ZB - 0.030, ZB + 0.030, (0xF6E6BE, 'paint'), 'du') + block(-0.135, -0.057, y(0.093), y(0.100), ZB - 0.036, ZB + 0.036, ICING, '')          # wheelhouse, with boiled sweets for windows
    for x0, x1 in ((-0.124, -0.100), (-0.094, -0.070)):
        for s in (1, -1):
            out += panel([(x, y(v), ZB + s*0.0316) for x, v in ((x0, 0.062), (x1, 0.062), (x1, 0.084), (x0, 0.084))], (0, 0, s), SEA2)
    for z0, z1 in ((-0.025, -0.003), (0.003, 0.025)):
        out += panel([(-0.0624, y(v), ZB + z) for z, v in ((z0, 0.062), (z1, 0.062), (z1, 0.084), (z0, 0.084))], RIGHT, SEA2)
    out += rod((-0.112, y(0.099), ZB - 0.012), (-0.112, y(0.109), ZB - 0.012), 0.0042, 5, CAKE2, (False, True))
    foot, head = aboard(-0.165, 0.034, 0.0), aboard(-0.165, 0.113, 0.0)
    out += rod(foot, head, 0.0030, 5, BISCUIT, (False, True)) + cord([mix(foot, head, t) for t in (0.14, 0.30, 0.66, 0.84)], (0.0040, 0.0085, 0.0080, 0.0035), 5, lambda i, k: (0x9A4A2C, 'matte') if (i + k) % 2 else (0x84391F, 'matte'), ends=(True, True))
    out += panel([aboard(-0.168, 0.105, 0.0), aboard(-0.168, 0.092, 0.0), aboard(-0.190, 0.098, 0.004)], FRONT, THRIFT)
    return out + placed(little_hedley(), aboard(-0.034, 0.0296, 0.036), 0.15)


def sea(fore):
    """Piped water round her, and a proper bow wave. Every crest keeps to its own side of the cuts."""
    out, breadth = [], [(b, w0) for b, t, w0, w1, h in LINES]
    for k, x in enumerate((0.032, 0.080, 0.127, 0.171) if fore else (-0.032, -0.080, -0.127, -0.170)):
        for s in (1, -1):
            z = ZB + s*(table(breadth, x) + 0.0145 + 0.003*chance(k, 0.4 + s))
            f = unit((-1.0, 0.0, s*(0.25 if fore and k > 1 else 0.05)))
            out += crest((x, top(x, z) - 0.001, z), f, (-f[2], 0.0, f[0]), 0.0215, 0.0098, 0.0125 + 0.004*chance(k + 3, s), SEA if k % 2 else SEA2, ICING)
    for s in (1, -1) if fore else ():
        f = unit((-0.75, 0.0, s*0.66))
        c = (0.206, top(0.206, ZB) - 0.001, ZB + s*0.013)
        out += crest(c, f, (-f[2], 0.0, f[0]), 0.0200, 0.0090, 0.0190, ICING, SEA)
    return out


def sugar_thrift(x, z, seed):
    """Three sugar thrifts in a tuft, stuck in with the end of a teaspoon."""
    c, out = (x, top(x, z) - 0.001, z), []
    for k in range(3):
        t, h = tau*k/3 + seed, 0.0210 + 0.0055*chance(k, seed)
        foot, head = add(c, (0.003*cos(t), 0.0, 0.003*sin(t))), add(c, (0.0125*cos(t), h, 0.0125*sin(t)))
        d = unit(sub(head, foot))
        out += rod(foot, head, 0.0013, 3, STALK) + turned(add(head, d, -0.003), d, ((0.0, 0.0040), (0.0045, 0.0092), (0.0095, 0.0080), (0.0130, 0.0030)), 6, lambda i, k: THRIFT if (i + k) % 2 else THRIFT2)
    for k in range(5):
        t = tau*k/5 + seed + 0.4
        out += panel([add(c, (0.003*cos(t + 0.8), 0.001, 0.003*sin(t + 0.8))), add(c, (0.003*cos(t - 0.8), 0.001, 0.003*sin(t - 0.8))), add(c, (0.017*cos(t), 0.011, 0.017*sin(t)))], UP, LEAF)
    return out


# the towel. It hangs off the cake's edges, comes up over the wheelhouse and the mast, and is stretched dead flat under the patch
LINEN, LINEN2, BLUE, CALICO, CALICO2, THREAD = (0xF5F3EB, 'matte'), (0xE8E6DD, 'matte'), (0x2E62A6, 'matte'), (0xF3E6C6, 'matte'), (0xE0D0A8, 'matte'), (0xB92F38, 'matte')
A, B, GAP, SLOPE = 0.336, 0.222, 0.0165, 0.345                                                 # where the edges turn down, how far it stands off the icing, and the rise of the front
RIDGE = ((-0.336, 0.1272), (-0.284, 0.1640), (-0.220, 0.2060), (-0.168, 0.2370), (-0.136, 0.2360), (-0.084, 0.2330), (-0.032, 0.2345), (0.0, 0.2420), (0.032, 0.2680), (0.052, 0.2960), (0.084, 0.2680), (0.116, 0.2530), (0.168, 0.2320), (0.200, 0.2225), (0.252, 0.1960), (0.336, 0.1460))
NEARER = ((-0.336, 0.1268), (-0.284, 0.1625), (-0.220, 0.2030), (-0.168, 0.2262), (-0.084, 0.2285), (-0.032, 0.2300), (0.0, 0.2340), (0.032, 0.2480), (0.052, 0.2600), (0.084, 0.2480), (0.116, 0.2360), (0.168, 0.2270), (0.200, 0.2200), (0.252, 0.1950), (0.336, 0.1455))
FARTHER = ((-0.336, 0.1276), (-0.284, 0.1600), (-0.220, 0.2000), (-0.168, 0.2290), (-0.084, 0.2270), (-0.032, 0.2270), (0.0, 0.2300), (0.032, 0.2480), (0.052, 0.2600), (0.084, 0.2480), (0.116, 0.2340), (0.168, 0.2190), (0.200, 0.2100), (0.252, 0.1860), (0.336, 0.1465))
COLUMNS = [s*x for s, xs in ((-1, (0.460, 0.424, 0.388, 0.368, 0.336, 0.304, 0.284, 0.252, 0.220, 0.200, 0.168, 0.136, 0.116, 0.084, 0.052, 0.032)), (1, (0.0, 0.032, 0.052, 0.084, 0.116, 0.136, 0.168, 0.200, 0.220, 0.252, 0.284, 0.304, 0.336, 0.368, 0.388, 0.424, 0.476))) for x in xs]
FOLDS = (-0.357, -0.318, -0.288, -0.262, -0.240, -0.222, -0.176, -0.130, -0.095, -0.062, -0.034, -0.005, 0.108, 0.222, 0.240, 0.262, 0.288, 0.318, 0.357)
COLUMNS1 = (-0.460, -0.388, -0.368, -0.336, -0.220, -0.200, -0.136, -0.116, -0.052, -0.032, 0.032, 0.052, 0.116, 0.136, 0.200, 0.220, 0.336, 0.368, 0.388, 0.476)
FOLDS1 = (-0.357, -0.222, -0.130, -0.095, -0.062, -0.005, 0.222, 0.357)


def lie(x, z):
    """Height of the towel anywhere over the cake."""
    front = min(top(x, B) + GAP + SLOPE*(B - z), top(A if x > 0 else -A, 0.0) + GAP + 0.64*(A - abs(x)))
    if z > -0.061:
        return front + 0.016*max(0.0, 1 - abs(x - 0.052)/0.075)*max(0.0, (-0.005 - z)/0.029)
    if z > -0.131:
        return table(NEARER if z > -0.08 else RIDGE if z > -0.11 else FARTHER, x)
    back, t = top(x, -B) + GAP, (z + B)/(B - 0.130)
    return back + (table(FARTHER, x) - back)*t - 0.004*sin(pi*t)


def cloth(u, v):
    """Where a point of the flat towel ends up: on top, down a side in soft folds, or out on the board."""
    cu, cv = max(-A, min(A, u)), max(-B, min(B, v))
    y, du, dv = lie(cu, cv), abs(u - cu), abs(v - cv)
    far = sqrt(du*du + dv*dv)
    if far < 1e-6:
        return (cu, y, cv)
    out = table(((0.0, 0.0), (0.018, 0.0120), (0.040, 0.0175), (0.066, 0.0215), (0.096, 0.0260), (0.125, 0.0310), (0.180, 0.0410)), far)
    drop = table(((0.0, 0.0), (0.018, 0.0110), (0.040, 0.0320), (0.066, 0.0580), (0.096, 0.0880), (0.125, 0.1163), (0.180, 0.1690)), far)
    corner = 2*du*dv/(far*far)                                                                 # 0 along a side, 1 on the diagonal, where the spare cloth goes
    along, edge, phase = (u, A, 1.1 if v > 0 else 2.6) if dv > du else (v, B, 0.4 if u > 0 else 1.9)
    out += 0.30*far*corner*corner + 0.085*far*(1 - corner)*(1 - min(1.0, abs(along)/edge)**4)*sin(61*along + phase)
    spare = max(0.0, drop - (y - 0.0165))                                                      # what reaches the board lies along it
    out, drop = out + 0.9*spare, drop - spare
    return (cu + (out*du/far if u > 0 else -out*du/far), y - drop, cv + (out*dv/far if v > 0 else -out*dv/far))


def patch_frame():
    """The sewn patch: middle, right (for whoever is reading it), up, out."""
    return (0.0, top(0.0, B) + GAP + SLOPE*(B - 0.110), 0.110), unit((-1.0, -0.028, 0.0)), unit((-0.009652, 0.34473, -1.0)), unit((-0.028, 1.0, SLOPE))


def towel(near=True):
    """Blue-striped, big enough to hide a boat, and not very good at it."""
    us, vs = (COLUMNS, FOLDS) if near else (COLUMNS1, FOLDS1)
    grid = [[cloth(u, v) for u in us] for v in vs]
    look = lambda m: (3*m[0] if abs(m[0]) > A - 0.002 else 0.0, 0.35, 4*m[2] if abs(m[2]) > B - 0.002 else 0.0)

    def tone(i, k):
        u = abs(us[k] + us[k + 1])/2
        if us[k + 1] - us[k] < 0.0205 and abs(((u - 0.042)/0.084 + 0.5) % 1.0 - 0.5) < 0.1:
            return BLUE
        return LINEN2 if near and (i in (0, len(vs) - 2) or k in (0, len(us) - 2) or (i < 5 or i > 12) and (3*k + i) % 7 == 0) else LINEN
    out = sheet(grid, look, tone)
    c, right, up, n = patch_frame()
    P = lambda x, y, d: add(add(add(c, right, x), up, y), n, d)
    rim = ((-0.172, -0.066), (0.170, -0.069), (0.173, 0.067), (-0.169, 0.069))
    inner = ((-0.161, -0.056), (0.160, -0.058), (0.162, 0.057), (-0.159, 0.058))
    out += panel([P(x, y, 0.0022) for x, y in rim], n, CALICO)
    for k in range(4):                                                                         # its turned hem
        j = (k + 1) % 4
        out += panel([P(*rim[k], 0.0040), P(*rim[j], 0.0040), P(*inner[j], 0.0040), P(*inner[k], 0.0040)], n, CALICO2)
        m = (10 if k % 2 == 0 else 4) if near else 0
        for i in range(m):                                                                    # whipped down by hand, in red, in a hurry
            t = (i + 0.5 + 0.35*(chance(i + 10*k, 0.2) - 0.5))/m
            x, y = rim[k][0] + (rim[j][0] - rim[k][0])*t, rim[k][1] + (rim[j][1] - rim[k][1])*t
            ox, oy = ((0, -1), (1, 0), (0, 1), (-1, 0))[k]
            lean, reach = 0.0045 + 0.004*chance(i, 0.5 + k), 0.0052 + 0.0022*chance(i + 5, k)
            p, q = (x + ox*reach - oy*lean, y + oy*reach + ox*lean), (x - ox*0.0070 + oy*lean, y - oy*0.0070 - ox*lean)
            out += panel([P(p[0] - 0.0013*abs(oy), p[1] - 0.0013*abs(ox), 0.0046), P(p[0] + 0.0013*abs(oy), p[1] + 0.0013*abs(ox), 0.0046), P(q[0] + 0.0013*abs(oy), q[1] + 0.0013*abs(ox), 0.0058), P(q[0] - 0.0013*abs(oy), q[1] - 0.0013*abs(ox), 0.0058)], n, THREAD)
    return out


def knife():
    """Best silver, bone handle, a ribbon to match. Tip on the origin, handle along +z, lying flat."""
    plan = ((0.0, 0.0), (0.0120, 0.030), (0.0155, 0.085), (0.0155, 0.176), (-0.0125, 0.176), (-0.0125, 0.024))
    out = prism(0.0, 0.0022, plan, (0xBCC6C9, 'metal'), (False, True)) + block(-0.0135, 0.0135, 0.0, 0.0120, 0.172, 0.184, BRASS, 'd')
    out += cord([(0, 0.0095, 0.182), (0, 0.0110, 0.205), (0, 0.0115, 0.262), (0, 0.0100, 0.300)], (0.0078, 0.0092, 0.0105, 0.0070), 6, (0xEFE6CF, 'paint'), ends=(False, True))
    for s in (1, -1):
        out += panel([(0.0, 0.0215, 0.196), (s*0.024, 0.0230, 0.186), (s*0.026, 0.0170, 0.202), (0.0, 0.0195, 0.202)], UP, SATIN) + panel([(0.0, 0.0200, 0.198), (s*0.010, 0.0130, 0.222), (s*0.017, 0.0070, 0.228), (s*0.008, 0.0195, 0.200)], UP, ROSE2)
    out += panel([(x, 0.0040, z) for x, z in ((-0.0100, 0.040), (0.0060, 0.036), (0.0120, 0.066), (0.0020, 0.094), (-0.0090, 0.078))], UP, ICING)
    return out + panel([(x, 0.0058, z) for x, z in ((-0.0060, 0.050), (0.0060, 0.048), (0.0040, 0.076), (-0.0050, 0.070))], UP, ROSE)


def crumbs():
    """What is left where the cake was. The ones astern of the line are hidden inside the back half until that goes too."""
    out, y = [], FLOOR + 0.0014
    for k in range(38):
        near_cut = k % 3 == 0
        x = (0.012 + 0.030*chance(k, 0.1) if near_cut and k % 2 else CUT + 0.012 + 0.030*chance(k, 0.1)) if near_cut else CUT + 0.02 + 0.52*chance(k, 0.1)
        z, r, t = -0.195 + 0.39*chance(k, 0.7), 0.0030 + 0.0050*chance(k, 0.9)**2, tau*chance(k, 0.4)
        base, tip = [(x + r*cos(t + tau*j/3), y, z + r*sin(t + tau*j/3)) for j in range(3)], (x + 0.3*r*cos(t), y + 1.25*r, z + 0.3*r*sin(t))
        key = (CAKE, CAKE2, ICING, CAKE3, MARZIPAN, CAKE2, FRUIT[0], CAKE, FRUIT[2], ROSE)[k % 10]
        for j in range(3):
            p, q = base[j], base[(j + 1) % 3]
            out += panel([p, q, tip], (p[0] + q[0] - 2*x, 0.4*r, p[2] + q[2] - 2*z), key)
    for pts in (((0.318, -0.10), (0.326, -0.09), (0.325, 0.05), (0.319, 0.09), (0.314, 0.02)), ((0.05, 0.203), (0.19, 0.206), (0.24, 0.212), (0.12, 0.213)), ((-0.17, -0.205), (-0.03, -0.202), (0.09, -0.207), (0.02, -0.213), (-0.12, -0.212)), ((0.010, -0.15), (0.017, -0.05), (0.014, 0.11), (0.007, 0.03))):
        out += panel([(x, y + 0.0026, z) for x, z in pts], UP, ICING2)                         # the outline it left in the lace
    return out + placed(knife(), (0.052, y + 0.0010, 0.030), 1.10)


def party_near():
    return dict(board=cake_board(), towel=towel(), crumbs=crumbs(),
                front=iced('front') + cut_face(0.0, -1, 0.17) + piping('front') + scored(1) + bow() + iced_boat(True) + sea(True) + sugar_thrift(0.250, -0.150, 0.3) + sugar_thrift(0.262, -0.060, 1.7),
                back=iced('back') + cut_face(0.0, 1, 0.17) + cut_face(CUT, -1, 0.61) + piping('back') + scored(-1) + iced_boat(False) + sea(False),
                last=iced('last') + cut_face(CUT, 1, 0.61) + piping('last') + sugar_thrift(-0.250, -0.150, 2.2) + sugar_thrift(-0.262, -0.055, 0.9))


def plain_cut(xc, way):
    """The same strata from across the room, with the cherries that show."""
    side = ((0.209, None, -1.0, 0.0), (0.205, 0.013, -1.0, -0.25), (0.193, 0.0, -0.35, -1.0))
    path = [(s*z, FLOOR if drop is None else top(xc, s*z) - drop, s*iz, iy) for s, rows in ((1, side), (-1, side[::-1])) for z, drop, iz, iy in rows]
    lines = [[(xc, y + d*iy, z + d*iz) for z, y, iz, iy in path] for d in (0.0, 0.0070, 0.0115, 0.0215)]
    out = sheet(lines, (way, 0, 0), lambda i, k: (ICING, ROSE, MARZIPAN)[i]) + panel(lines[-1], (way, 0, 0), CAKE)
    for k, (z, y) in enumerate(((-0.135, 0.045), (-0.070, 0.070), (-0.010, 0.038), (0.060, 0.062), (0.130, 0.044), (0.095, 0.080))):
        out += panel([(xc + way*0.0024, y + v, z + w) for w, v in ((-0.011, 0.0), (0.0, 0.009), (0.011, 0.001), (0.001, -0.009))], (way, 0, 0), FRUIT[(2, 4, 6)[k % 3]])
    return out


def plain_trim(name):
    """Piping as one soft step at the foot, fewer and bigger waves on top, the ribbon."""
    out = []
    for run in RUNS[name]:
        look = lambda m: (m[0] if abs(m[2]) < 0.2 else 0.0, 0.2, 6*m[2])
        out += sheet([[(p[0] + d*p[2], y, p[1] + d*p[3]) for p in run] for d, y in ((0.018, FLOOR), (0.0045, 0.029))], look, ICING2) + sheet([[(p[0] + 0.0056*p[2], y, p[1] + 0.0056*p[3]) for p in run] for y in (0.034, 0.060)], look, SATIN)
        for c, f, o, l in along(run, 0.115, -0.0135):
            out += crest((c[0], top(c[0], c[2]) - 0.001, c[2]), f, o, l, 0.0092, 0.0138, ICING, SEA)
    return out


def plain_boat(fore):
    rows, way = [r for r in LINES if (r[0] >= 0 if fore else r[0] <= 0)], -1 if fore else 1
    out = []
    for s in (1, -1):
        foot, rail, cap = [aboard(b, 0.0, s*w0) for b, t, w0, w1, h in rows], [aboard(t, 0.86*h, s*w1) for b, t, w0, w1, h in rows], [aboard(t, 1.05*h, s*w1) for b, t, w0, w1, h in rows]
        out += sheet([foot, rail, cap], lambda m: (0.4*m[0] if fore else 0.0, 0.0, s), lambda i, k: WHITE if i else ROSE)
    out += sheet([[aboard(t, 0.75*h, s*(w1 - 0.0015)) for b, t, w0, w1, h in rows] for s in (1, -1)], UP, MARZIPAN) + panel([aboard(0.0, y, z) for z, y in ((-0.058, 0.0), (-0.0665, 0.0318), (0.0665, 0.0318), (0.058, 0.0))], (way, 0, 0), ROSE)
    out += panel([add(aboard(0.0, y, z), (way*0.0016, 0, 0)) for z, y in ((-0.050, 0.0), (-0.057, 0.0260), (0.057, 0.0260), (0.050, 0.0))], (way, 0, 0), CAKE)
    if fore:
        return out + rod(aboard(0.052, 0.030, 0.0), aboard(0.052, 0.165, 0.0), 0.0050, 4, THRIFT2, (False, True)) + rod(aboard(0.048, 0.062, 0.0), aboard(0.0085, 0.098, 0.0), 0.0032, 3, BISCUIT)
    y = lambda v: aboard(-0.097, v, 0)[1]
    out += panel([aboard(-0.190, 0.0, 0.034), aboard(-0.196, 0.054, 0.044), aboard(-0.196, 0.054, -0.044), aboard(-0.190, 0.0, -0.034)], LEFT, ROSE)
    out += block(-0.130, -0.064, y(0.029), y(0.094), ZB - 0.030, ZB + 0.030, (0xF6E6BE, 'paint'), 'du') + block(-0.135, -0.057, y(0.093), y(0.100), ZB - 0.036, ZB + 0.036, ICING, 'd')
    out += panel([(x, y(v), ZB + 0.0318) for x, v in ((-0.124, 0.062), (-0.070, 0.062), (-0.070, 0.084), (-0.124, 0.084))], FRONT, SEA2) + rod(aboard(-0.165, 0.034, 0.0), aboard(-0.165, 0.110, 0.0), 0.0065, 4, (0x9A4A2C, 'matte'), (False, True), 0.0030)
    c = aboard(-0.034, 0.0296, 0.036)                                                          # him, still
    return out + block(c[0] - 0.010, c[0] + 0.010, c[1], c[1] + 0.033, c[2] - 0.009, c[2] + 0.009, SUIT, 'du') + block(c[0] - 0.008, c[0] + 0.008, c[1] + 0.033, c[1] + 0.045, c[2] - 0.008, c[2] + 0.008, FACE, 'du') + block(c[0] - 0.009, c[0] + 0.009, c[1] + 0.045, c[1] + 0.051, c[2] - 0.009, c[2] + 0.009, HAIR, 'd')


def plain_thrift(x, z):
    return turned((x, top(x, z), z), UP, ((0.0, 0.0060), (0.0200, 0.0205), (0.0330, 0.0100)), 5, lambda i, k: LEAF if i == 0 else THRIFT if k % 2 else THRIFT2)


def party_mid():
    y = FLOOR + 0.0014
    board = block(-0.430, 0.430, 0.0, FLOOR, -0.320, 0.320, FOIL, 'd') + panel([(x, FLOOR + 0.002, z) for x, z in ((-0.375, -0.260), (0.375, -0.260), (0.375, 0.260), (-0.375, 0.260))], UP, DOILY)
    bits = []
    for k in range(12):
        x, z, r = CUT + 0.03 + 0.50*chance(k, 0.1), -0.18 + 0.36*chance(k, 0.7), 0.005 + 0.005*chance(k, 0.9)
        for j in range(3):
            p, q = ((x + r*cos(tau*i/3 + k), y, z + r*sin(tau*i/3 + k)) for i in (j, j + 1))
            bits += panel([p, q, (x, y + 1.3*r, z)], (p[0] + q[0] - 2*x, 0.4*r, p[2] + q[2] - 2*z), (CAKE, ICING, CAKE2, MARZIPAN)[k % 4])
    bits += placed(block(-0.0140, 0.0150, 0.0, 0.0030, 0.0, 0.178, STEEL, 'd') + block(-0.0090, 0.0090, 0.0, 0.0190, 0.178, 0.300, (0xEFE6CF, 'paint'), 'd'), (0.052, y + 0.001, 0.030), 1.10)
    return dict(board=board, towel=towel(False), crumbs=bits,
                front=iced('front') + plain_cut(0.0, -1) + plain_trim('front') + scored(1)[:1] + plain_boat(True) + plain_thrift(0.250, -0.150) + plain_thrift(0.262, -0.060),
                back=iced('back') + plain_cut(0.0, 1) + plain_cut(CUT, -1) + plain_trim('back') + scored(-1)[:1] + plain_boat(False),
                last=iced('last') + plain_cut(CUT, 1) + plain_trim('last') + plain_thrift(-0.250, -0.150) + plain_thrift(-0.262, -0.055))


def party_far():
    """Boxes, for the far side of the harbour. The towel still has a ridge in it."""
    out = dict(board=block(-0.430, 0.430, 0.0, FLOOR, -0.320, 0.320, FOIL, 'dlrb'))
    for name, x0, x1 in (('front', 0.0, 0.320), ('back', CUT, 0.0), ('last', -0.320, CUT)):
        out[name] = block(x0, x1, 0.0, top((x0 + x1)/2, 0.0), -0.207, 0.207, ICING, 'd')
    around = lambda x0, x1, z0, z1, y: [(x, y, z) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]
    out['towel'] = loft([around(-0.372, 0.372, -0.262, 0.262, 0.016), around(-0.336, 0.336, -0.222, 0.222, 0.142), around(-0.170, 0.170, -0.130, -0.062, 0.240)], lambda i, k: LINEN2 if i == 0 else LINEN, (False, True))
    return out


# ----------------------------------------------------------------------------
# tallydoor. One missing cupboard door, and nine years of getting paid in boat
# ----------------------------------------------------------------------------
GLOSS, GLOSS2, BARE, PENCIL, PENCIL2 = (0xF2EFE6, 'paint'), (0xE6E2D6, 'paint'), (0xB98F5E, 'matte'), (0xC8402F, 'paint'), (0xDDBE93, 'matte')
GRAPHITE = ((0x74787C, 'matte'), (0x5C6064, 'matte'), (0x43474B, 'matte'))                     # the old ones have been wiped round a few times
# Every stroke, by hand: across and up from the bottom centre as you read the door, start then finish. Five bundles of five and two over. Twenty-seven.
TALLIES = (((-0.0985, 0.2385, -0.0970, 0.1745), (-0.0860, 0.2400, -0.0852, 0.1725), (-0.0735, 0.2378, -0.0741, 0.1750), (-0.0612, 0.2392, -0.0600, 0.1718), (-0.1070, 0.1835, -0.0505, 0.2290)),
           ((-0.0195, 0.2362, -0.0208, 0.1712), (-0.0068, 0.2410, -0.0072, 0.1738), (0.0058, 0.2375, 0.0049, 0.1722), (0.0182, 0.2398, 0.0170, 0.1760), (-0.0285, 0.1860, 0.0270, 0.2318)),
           ((0.0590, 0.2405, 0.0582, 0.1733), (0.0712, 0.2370, 0.0719, 0.1715), (0.0843, 0.2388, 0.0832, 0.1742), (0.0958, 0.2352, 0.0968, 0.1708), (0.0500, 0.1802, 0.1048, 0.2275)),
           ((-0.0992, 0.1335, -0.0978, 0.0692), (-0.0855, 0.1310, -0.0862, 0.0668), (-0.0742, 0.1342, -0.0730, 0.0705), (-0.0605, 0.1318, -0.0618, 0.0674), (-0.1072, 0.0768, -0.0512, 0.1262)),
           ((-0.0188, 0.1322, -0.0196, 0.0680), (-0.0073, 0.1348, -0.0060, 0.0698), (0.0062, 0.1305, 0.0057, 0.0662), (0.0175, 0.1338, 0.0186, 0.0688), (-0.0280, 0.0742, 0.0275, 0.1238)),
           ((0.0620, 0.1330, 0.0612, 0.0671), (0.0748, 0.1312, 0.0755, 0.0690)))


def tallies(near):
    """Pencil strokes on the inside panel. Pressed hard in the middle, lifted off at the end."""
    out = []
    for b, bundle in enumerate(TALLIES):
        for k, (u0, v0, u1, v1) in enumerate(bundle):
            L = sqrt((u1 - u0)**2 + (v1 - v0)**2)
            nx, ny = (v0 - v1)/L, (u1 - u0)/L
            bend, z = 0.0009*sin(7.1*k + 3.3*b), 0.0064 + (0.0006 if k == 4 else 0.0)
            P = lambda t, w: (-(u0 + (u1 - u0)*t + nx*(w + bend*sin(pi*t))), v0 + (v1 - v0)*t + ny*(w + bend*sin(pi*t)), z)
            steps = ((0.0, 0.0007), (0.28, 0.0015), (0.72, 0.0013), (1.0, 0.0005)) if near else ((0.0, 0.0012), (1.0, 0.0010))
            for (t0, w0), (t1, w1) in zip(steps, steps[1:]):
                out += panel([P(t0, w0), P(t0, -w0), P(t1, -w1), P(t1, w1)], FRONT, GRAPHITE[min(b//2, 2)])
    return out


def tallydoor(lod):
    H, T = 0.1525, 0.009
    if lod:
        out = block(-H, H, 0.0, 2*H, -T, T, GLOSS) + panel([(x, y, T + 0.0018) for x, y in ((-0.1205, 0.032), (0.1205, 0.032), (0.1205, 0.273), (-0.1205, 0.273))], FRONT, GLOSS2)
        out += [([(x, y, z + 0.0058) for x, y, z in pts], key) for pts, key in tallies(False)]
        out += block(-0.158, -0.129, 0.215, 0.255, T, T + 0.004, BRASS, 'b') + panel([(x, y, T + 0.0018) for x, y in ((-0.151, 0.050), (-0.129, 0.050), (-0.129, 0.090), (-0.151, 0.090))], FRONT, BARE)
        return out + turned((0.115, 0.1525, -T), REAR, ((0.0, 0.007), (0.014, 0.014), (0.026, 0.010)), 5, BRASS) + rod((0.040, 0.016, 0.0125), (0.108, 0.016, 0.0125), 0.0042, 4, PENCIL)
    square = lambda i, z: [(x, H + y, z) for x, y in ((-H + i, -H + i), (H - i, -H + i), (H - i, H - i), (-H + i, H - i))]
    out = loft([square(0.0018, -T), square(0.0, -T + 0.0018), square(0.0, T - 0.0018), square(0.0018, T)], lambda i, k: GLOSS if i == 1 else GLOSS2)
    for s in (1, -1):                                                                          # rails and stiles, a bevel, a panel, both sides
        rim, lip, well = square(0.0018, s*T), square(0.0320, s*T), square(0.0360, s*(T - 0.0045))
        for k in range(4):
            j = (k + 1) % 4
            out += panel([rim[k], rim[j], lip[j], lip[k]], (0, 0, s), GLOSS) + panel([lip[k], lip[j], well[j], well[k]], add(sub((0, H, 0), middle((lip[k], lip[j]))), (0, 0, 0.3*s)), GLOSS2)
        out += panel(well, (0, 0, s), GLOSS)
    out += tallies(True)
    # the hinge that held, its other leaf bent, one screw still in it
    out += block(-0.1515, -0.1285, 0.2150, 0.2550, T, T + 0.0018, BRASS, 'b') + rod((-0.1540, 0.2130, T + 0.0010), (-0.1540, 0.2570, T + 0.0010), 0.0036, 6, BRASS, (True, True))
    out += sheet([[(-0.1570, y, T + 0.0020) for y in (0.2150, 0.2550)], [(-0.1690, y, T + 0.0040) for y in (0.2150, 0.2550)], [(-0.1780, y, T + 0.0110) for y in (0.2165, 0.2535)]], (0.4, 0, 1), (0xB08B3C, 'metal'))
    for x, y, z, key in ((-0.1400, 0.2215, T + 0.0036, STEEL), (-0.1345, 0.2350, T + 0.0036, STEEL), (-0.1400, 0.2485, T + 0.0036, STEEL), (-0.1640, 0.2250, T + 0.0050, DARK), (-0.1640, 0.2450, T + 0.0050, DARK)):
        out += panel([(x + 0.0026*cos(tau*k/6), y + 0.0026*sin(tau*k/6), z) for k in range(6)], FRONT, key)
    out += rod((-0.1735, 0.2350, T - 0.0020), (-0.1715, 0.2360, T + 0.0160), 0.0016, 4, STEEL, (True, True))
    # and the one that did not: bare wood, three holes, a split
    out += panel([(x, y, T + 0.0018) for x, y in ((-0.1505, 0.0490), (-0.1290, 0.0505), (-0.1280, 0.0900), (-0.1505, 0.0915))], FRONT, BARE)
    for x, y in ((-0.1400, 0.0570), (-0.1350, 0.0705), (-0.1410, 0.0840)):
        out += panel([(x + 0.0024*cos(tau*k/5), y + 0.0024*sin(tau*k/5), T + 0.0036) for k in range(5)], FRONT, DARK)
    out += panel([(-0.1420, 0.0862, T + 0.0036), (-0.1395, 0.0862, T + 0.0036), (-0.1440, 0.1120, T + 0.0030)], FRONT, (0x7A5A38, 'matte'))
    # knocks in the gloss, front and back, all of them on the edges and none of them straight
    for s, pts in ((1, ((0.1507, 0.020), (0.1390, 0.0225), (0.1420, 0.0130), (0.1507, 0.0105))), (1, ((0.0720, 0.3032), (0.0905, 0.3032), (0.0860, 0.2955), (0.0760, 0.2970))), (1, ((-0.0260, 0.0018), (-0.0040, 0.0018), (-0.0090, 0.0090), (-0.0220, 0.0070))),
                   (-1, ((0.1507, 0.1720), (0.1507, 0.1400), (0.1400, 0.1465), (0.1385, 0.1640))), (-1, ((-0.1507, 0.2950), (-0.1400, 0.3032), (-0.1507, 0.3032))), (-1, ((0.0300, 0.0018), (0.0620, 0.0018), (0.0560, 0.0085), (0.0370, 0.0100)))):
        out += panel([(x, y, s*(T + 0.0018)) for x, y in pts], (0, 0, s), BARE)
    # the pull, the same one the other three have, and her pencil on its string
    out += turned((0.115, 0.1525, -T), REAR, ((0.0, 0.0120), (0.0020, 0.0120), (0.0030, 0.0062), (0.0110, 0.0056), (0.0150, 0.0125), (0.0210, 0.0135), (0.0260, 0.0090)), 8, BRASS)
    out += cord([(0.0380, 0.0165, 0.0135), (0.0400, 0.0165, 0.0135), (0.0930, 0.0165, 0.0135), (0.1060, 0.0165, 0.0135), (0.1100, 0.0165, 0.0135)], (0.0036, 0.0043, 0.0043, 0.0014, 0.0003), 6, lambda i, k: (PENCIL2, PENCIL, PENCIL2, GRAPHITE[2])[i], ends=(True, False))
    out += cord([(0.0450, 0.0125, 0.0135), (0.0250, 0.0100, 0.0130), (0.0020, 0.0095, 0.0125), (-0.0180, 0.0170, 0.0125)], 0.0011, 3, (0xCDB27C, 'matte')) + turned((-0.0180, 0.0170, T), FRONT, ((0.0, 0.0011), (0.0045, 0.0011), (0.0050, 0.0028), (0.0060, 0.0020)), 5, STEEL)
    return out


# ----------------------------------------------------------------------------
# bagphone. Waterproof, up to a point
# ----------------------------------------------------------------------------
CASE, CASE2, KEYS, LCD, POLY, CREASE, KNOTTED = (0x2A3440, 'paint'), (0x3A4655, 'paint'), (0xCDD2D2, 'paint'), (0x93A586, 'matte'), (0xDCE9EE, 'window'), (0xF9FCFD, 'paint'), (0xE2EBEE, 'paint')


def lozenge(w, l, r, i, y, n):
    """Rounded oblong in plan, inset i, n points to a corner."""
    out = []
    for cx, cz, a in ((w - r, l - r, 0.0), (r - w, l - r, pi/2), (r - w, r - l, pi), (w - r, r - l, 1.5*pi)):
        out += [(cx + (r - i)*cos(a + pi/2*k/(n - 1)), y, cz + (r - i)*sin(a + pi/2*k/(n - 1))) for k in range(n)]
    return out


def key_cap(x, z, w, l, y, h, key):
    low, high = [[(x + s*(w - i), yy, z + t*(l - i)) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for i, yy in ((0.0, y), (0.0011, y + h))]
    return loft([low, high], key, (False, True))


def bagphone(lod):
    """The phone, its display and the bag, each on its own. Lying on its back, top towards -Z."""
    near, lid = lod == 0, 0.0205
    body = loft([lozenge(0.024, 0.059, 0.010, i, y, 4 if near else 2) for i, y in ((0.0040, 0.0020), (0.0, 0.0070), (0.0, 0.0155), (0.0032, lid))], lambda i, k: CASE2 if i == 2 else CASE, (near, True))
    x, z0, z1 = 0.0170, -0.0420, -0.0140
    square = lambda i, y: [(s*(x + i), y, z) for s, z in ((-1, z0 - i), (1, z0 - i), (1, z1 + i), (-1, z1 + i))]
    screen = panel(square(0.0, 0.0222), UP, LCD)
    if near:                                                                                   # a raised surround, so the display sits down inside it
        a, b = square(0.0026, 0.0240), square(0.0, 0.0240)
        body += loft([square(0.0042, lid), a], DARK) + flip(loft([square(0.0, 0.0215), b], DARK))
        for k in range(4):
            body += panel([a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]], UP, DARK)
    # the crack: a hit near the top, and rays that stop at the edge of the glass
    hit = (0.0085, 0.0240, -0.0325)
    rays, ends = ((0.5, 0.0080), (1.3, 0.0180), (2.2, 0.0225), (2.9, 0.0250), (3.6, 0.0170), (4.4, 0.0095), (5.5, 0.0085)), []
    for k, (t, L) in enumerate(rays if near else rays[1:4]):
        tip = (max(-x + 0.0004, min(x - 0.0004, hit[0] + L*cos(t))), hit[1], max(z0 + 0.0004, min(z1 - 0.0004, hit[2] + L*sin(t))))
        d = unit(sub(tip, hit))
        side, w = (-d[2], 0.0, d[0]), 0.00050 if k % 2 else 0.00075
        m = add(mix(hit, tip, 0.55), side, 0.0010*sin(5*k + 1))
        ends.append(m)
        body += panel([add(hit, side, w), add(hit, side, -w), add(m, side, -w), tip, add(m, side, w)], UP, CREASE)
    for p, q in zip(ends[1:4], ends[2:5]) if near else ():
        s = unit((p[2] - q[2], 0.0, q[0] - p[0]))
        body += panel([add(p, s, 0.0004), add(p, s, -0.0004), add(q, s, -0.0003), add(q, s, 0.0003)], UP, CREASE)
    if near:
        body += key_cap(0.0, -0.0045, 0.0092, 0.0036, lid, 0.0026, KEYS) + key_cap(0.0160, -0.0032, 0.0050, 0.0029, lid, 0.0022, (0x5F9E6A, 'paint')) + key_cap(-0.0160, -0.0032, 0.0050, 0.0029, lid, 0.0022, (0xC05545, 'paint'))
        for r in range(4):
            for c in (-1, 0, 1):
                body += key_cap(0.0142*c, 0.0090 + 0.0118*r - 0.0012*abs(c), 0.0052, 0.0040, lid, 0.0022, KEYS)
        for c in (-1, 0, 1):
            body += panel([(0.006*c + u, lid + 0.0016, -0.0505 + v) for u, v in ((-0.0019, -0.0009), (0.0019, -0.0009), (0.0019, 0.0009), (-0.0019, 0.0009))], UP, DARK)
        body += cord([(-0.0165, 0.0115, -0.0520), (-0.0165, 0.0115, -0.0650), (-0.0165, 0.0115, -0.0735)], (0.0046, 0.0044, 0.0034), 6, CASE, ends=(False, True))
    else:
        for r in range(4):
            body += panel([(u, lid + 0.0017, 0.0086 + 0.0118*r + v) for u, v in ((-0.0190, -0.0036), (0.0190, -0.0036), (0.0190, 0.0036), (-0.0190, 0.0036))], UP, KEYS)
    # the bag. Nothing of it lies over the display, there is a gap in the top sheet that only we know about
    n = 5 if near else 2
    flat, slack, taut = lozenge(0.060, 0.074, 0.024, 0.0, 0.0008, n), lozenge(0.046, 0.069, 0.018, 0.0, 0.0110, n), lozenge(0.0265, 0.0615, 0.012, 0.0, 0.0240, n)
    flat = [(px*(1 + 0.10*(chance(k, 0.3) - 0.5)), py, pz*(1 + 0.08*(chance(k, 0.8) - 0.5))) for k, (px, py, pz) in enumerate(flat)]
    slack = [(px*(1 + 0.12*(chance(k, 0.5) - 0.5)), py + 0.0090*(chance(k, 0.2) - 0.5), pz*(1 + 0.05*(chance(k, 0.6) - 0.5))) for k, (px, py, pz) in enumerate(slack)]
    out = lambda m: (m[0]*3, 0.12, m[2]*2)
    bag = sheet([line + line[:1] for line in ((flat, slack, taut) if near else (flat, taut))], out, POLY)
    for s, a, b in ((1, -0.0095, 0.0615), (-1, 0.0465, 0.0615)):
        bag += panel([(px, 0.0240, s*pz) for px, pz in ((-0.0265, a), (-0.0265, b - 0.012), (-0.0145, b), (0.0145, b), (0.0265, b - 0.012), (0.0265, a))], UP, POLY)
    for s in (1, -1):
        bag += panel([(s*px, 0.0240, pz) for px, pz in ((0.0212, -0.0465), (0.0265, -0.0465), (0.0265, -0.0095), (0.0212, -0.0095))], UP, POLY)
    for k in range(0, 20, 2) if near else (0, 5):                                              # where the light catches it
        j, m = (k + 1) % len(flat), chance(k, 0.9)
        k = k % len(flat)
        bag += panel([add(slack[k], UP, 0.0014), add(mix(slack[k], slack[j], 0.20), UP, 0.0014), add(mix(flat[k], flat[j], 0.2 + 0.5*m), UP, 0.0012)], out(slack[k]), CREASE)
        bag += panel([add(slack[k], UP, 0.0014), add(mix(slack[k], slack[j], 0.16), UP, 0.0014), add(mix(slack[k], taut[k], 0.55 + 0.35*m), UP, 0.0014)], out(slack[k]), CREASE)
    for pts in ((((-0.0230, 0.0520), (-0.0215, 0.0535), (0.0040, 0.0395), (-0.0050, 0.0425)), ((0.0235, 0.0060), (0.0238, 0.0090), (0.0120, 0.0225))) if near else ()):
        bag += panel([(px, 0.0254, pz) for px, pz in pts], UP, CREASE)
    m = 10 if near else 5
    oval = lambda z, rx, ry, y: [(rx*cos(tau*k/m), y + ry*sin(tau*k/m), z + 0.004*sin(3*k)*(rx > 0.01)) for k in range(m)]
    necks = [oval(-0.0640, 0.0480, 0.0112, 0.0122), oval(-0.0820, 0.0220, 0.0108, 0.0128), oval(-0.0975, 0.0062, 0.0058, 0.0125)]
    necks = necks if near else necks[::2]
    bag += loft(necks, POLY)
    for k in (1, 2, 3, 4, 7, 9) if near else (1,):                                             # gathers
        a, b = add(necks[-2][k], UP, 0.0012), add(necks[-1][k], UP, 0.0010)
        bag += panel([a, add(a, (0.0022, 0.0, 0.0)), b], UP, CREASE)
    if near:
        bag += cord([(0.0076*cos(tau*k/7), 0.0125 + 0.0072*sin(tau*k/7), -0.0990) for k in range(7)], 0.0017, 4, lambda i, k: (0xC23A35, 'matte') if i % 2 else (0xF0E9DC, 'matte'), True, flat=FRONT)
        bag += cord([(0.0060, 0.0185, -0.0985), (0.0130, 0.0165, -0.0930), (0.0195, 0.0060, -0.0905), (0.0260, 0.0022, -0.0850)], 0.0013, 3, (0xC23A35, 'matte')) + cord([(0.0050, 0.0190, -0.0995), (0.0120, 0.0190, -0.1060), (0.0190, 0.0080, -0.1110)], 0.0013, 3, (0xF0E9DC, 'matte'))
    else:
        bag += rod((0.0, 0.0125, -0.0960), (0.0, 0.0125, -0.1010), 0.0082, 5, (0xC23A35, 'matte'))
    c = 9 if near else 5                                                                       # and the tail of it, fanned out past the string
    for layer in (0, 1) if near else (0,):
        inner = [(0.0058*(2*k/(c - 1) - 1), 0.0125 + 0.0026*(1 if (k + layer) % 2 else -1), -0.0995) for k in range(c)]
        outer = [(0.0350*(2*k/(c - 1) - 1), 0.0100 + 0.0070*(1 if (k + layer) % 2 else -1) + 0.002*layer, -0.1360 - 0.0090*chance(k, 0.3 + layer) + 0.006*abs(2*k/(c - 1) - 1)) for k in range(c)]
        bag += sheet([inner, outer], UP, lambda i, k: KNOTTED if (k + layer) % 2 else CREASE)
    return dict(body=body, screen=screen, bag=bag)


# ----------------------------------------------------------------------------
# swimbag. 95,000 pounds in twenties is 4,750 notes: 48 bundles, the last one half full. Three long, two wide, eight high is 447 x 160 x 92 mm.
# This is what goes round that
# ----------------------------------------------------------------------------
NYLON, NYLON2, NYLON3, WEB, TAPE, REDLINE, THREADS = (0x2F56A6, 'matte'), (0x27488C, 'matte'), (0x1C2F5C, 'matte'), (0x1A2440, 'matte'), (0x161D2C, 'matte'), (0xD2432F, 'paint'), (0x9FB0D6, 'matte')
SACK = ((-0.250, 0.078, 0.0520), (-0.245, 0.088, 0.0610), (-0.205, 0.0990, 0.0700), (-0.140, 0.1015, 0.0735), (-0.0745, 0.0985, 0.0705), (0.0, 0.1030, 0.0750), (0.0745, 0.0990, 0.0710), (0.140, 0.1020, 0.0740), (0.205, 0.0985, 0.0695), (0.245, 0.0880, 0.0610), (0.250, 0.0780, 0.0520))


def sack(x, k, proud=0.0):
    """Corner k of twelve round the bag at x, on the facets rather than near them. 11 to 0 is the side facing +Z, 2 to 3 the top."""
    a = tau*(k % 12 + 0.5)/12
    w, h = table([(r[0], r[1]) for r in SACK], x), table([(r[0], r[2]) for r in SACK], x)
    c, s = cos(a), sin(a)
    n = unit((0.0, s, c))
    return (x, 0.9787*h + h*(1 if s > 0 else -1)*abs(s)**0.62 + proud*n[1], w*(1 if c > 0 else -1)*abs(c)**0.55 + proud*n[2])


def swimbag(lod):
    if lod == 2:
        out = loft([[sack(x, k) for k in (0, 2, 3, 5, 6, 8, 9, 11)] for x in (-0.240, 0.240)], lambda i, k: NYLON2 if k in (4, 5, 6) else NYLON, (True, True))
        return out + cord([(-0.085, 0.130, 0.0), (0.0, 0.226, 0.0), (0.085, 0.130, 0.0)], 0.016, 3, WEB)
    xs, ks = ([r[0] for r in SACK], range(12)) if lod == 0 else ([SACK[i][0] for i in (0, 2, 5, 8, 10)], (0, 2, 3, 5, 6, 8, 9, 11))
    base = (7, 8, 9) if lod == 0 else (4, 5, 6)
    out = loft([[sack(x, k) for k in ks] for x in xs], lambda i, k: NYLON3 if k in base else NYLON2 if (i + 2*k) % 5 == 0 or i in (0, len(xs) - 2) else NYLON, (True, True))
    side = lambda x, s, t: add(mix(sack(x, 11 if s > 0 else 6), sack(x, 0 if s > 0 else 5), t), FRONT, s*0.0025)
    run = xs[2:9] if lod == 0 else xs[1:4]
    for s in (1, -1):                                                                          # two fast stripes. They come to a point, because it was 1993
        for t0, t1, tip, key in ((0.16, 0.36, 0.46, REDLINE), (0.50, 0.70, 0.78, WHITE)):
            out += sheet([[side(x, s, t) for x in run] for t in (t0, t1)], (0, 0, s), key)
            out += panel([side(run[-1], s, t0), side(run[-1], s, t1), side(0.236, s, tip)], (0, 0, s), key)
    crown = lambda x, z, up: (x, sack(x, 2)[1] + up, z)
    zipped = xs[1:-1] if lod == 0 else xs[1:4]
    out += sheet([[crown(x, z, 0.0020) for x in zipped] for z in (-0.0080, 0.0080)], UP, TAPE)
    if lod:
        for s in (1, -1):
            out += cord([sack(-0.090, 1 if s > 0 else 4), (-0.052, 0.200, s*0.030), (0.0, 0.217, s*0.010), (0.052, 0.200, s*0.030), sack(0.090, 1 if s > 0 else 4)], 0.0085, 3, WEB)
            for x in (-0.090, 0.090):
                out += sheet([[sack(x + d, k, 0.003) for k in ((11, 0) if s > 0 else (6, 5))] for d in (-0.012, 0.012)], (0, 0, s), WEB)
        return out + rod((-0.045, 0.2165, 0.0), (0.045, 0.2165, 0.0), 0.0200, 5, NYLON3, (True, True))
    out += sheet([[crown(x, z, 0.0038) for x in zipped] for z in (-0.0016, 0.0016)], UP, STEEL)                                                   # teeth
    y = crown(0.196, 0.0, 0.0)[1]
    out += block(0.188, 0.204, y + 0.002, y + 0.0085, -0.0052, 0.0052, STEEL, 'd') + sheet([[(0.200, y + 0.0095, z), (0.214, y + 0.0015, z), (0.230, y - 0.0085, z)] for z in (-0.0035, 0.0035)], UP, STEEL)
    for i in (1, 9):                                                                           # piping round both ends
        out += cord([sack(SACK[i][0], k, 0.0015) for k in range(12)], 0.0036, 3, WHITE, True, flat=RIGHT)
    for s in (1, -1):                                                                          # webbing up the sides, then rolled for the hand
        for x in (-0.090, 0.090):
            out += sheet([[sack(x + d, k, 0.0030) for k in ((10, 11, 0, 1) if s > 0 else (7, 6, 5, 4))] for d in (-0.0125, 0.0125)], lambda m: (0.0, m[1] - 0.07, s*0.1), WEB)
        a = [add(sack(x, 1 if s > 0 else 4), UP, 0.001) for x in (-0.090, 0.090)]
        path = [a[0], (-0.085, 0.166, s*0.057), (-0.064, 0.196, s*0.034), (-0.034, 0.212, s*0.018), (0.0, 0.2170, s*0.0110), (0.034, 0.212, s*0.018), (0.064, 0.196, s*0.034), (0.085, 0.166, s*0.057), a[1]]
        out += cord(path, (0.0070, 0.0080, 0.0085, 0.0085, 0.0085, 0.0085, 0.0035 if s > 0 else 0.0085, 0.0052 if s > 0 else 0.0080, 0.0070), 5, WEB)
    for k in range(10):                                                                        # and the front one is on its last trip
        c, t = mix((0.052, 0.2035, 0.0260), (0.082, 0.172, 0.0520), chance(k, 0.2)), tau*chance(k, 0.6)
        d = unit((0.5*cos(t) + 0.3, 0.6*sin(t) - 0.2, 0.8*cos(2*t) + 0.3))
        out += panel([add(c, UP, 0.0012), add(c, UP, -0.0012), add(c, d, 0.014 + 0.014*chance(k, 0.8))], FRONT, THREADS if k % 3 else WHITE)
    out += turned((-0.045, 0.2165, 0.0), RIGHT, ((0.0, 0.0165), (0.006, 0.0205), (0.084, 0.0205), (0.090, 0.0165)), 8, lambda i, k: NYLON3 if k % 4 else WEB, (True, True))
    for s in (1, -1):                                                                          # end loops, eyelets at one end, floor dirt at both
        out += cord([(s*0.2570, 0.093 + 0.0135*sin(tau*k/6), 0.0170*cos(tau*k/6)) for k in range(6)], 0.0026, 4, STEEL, True, flat=RIGHT, turn=pi/4)
        out += sheet([[(s*0.2515, 0.118, z), (s*0.2595, 0.1080, z), (s*0.2545, 0.1000, z)] for z in (-0.0110, 0.0110)], (s, 0.3, 0), WEB)
        for z0, z1, h in ((-0.047, -0.012, 0.021), (0.008, 0.049, 0.016)):
            out += panel([(s*0.2520, 0.006, z0), (s*0.2520, 0.006, z1), (s*0.2520, 0.8*h, 0.7*z1 + 0.3*z0), (s*0.2520, h, 0.4*z1 + 0.6*z0)], (s, 0, 0), (0x6D6A62, 'matte'))
    for z in (-0.036, 0.0, 0.036):
        out += panel([(-0.2516, 0.052 + 0.0072*sin(tau*k/6), z + 0.0072*cos(tau*k/6)) for k in range(6)], LEFT, STEEL) + panel([(-0.2533, 0.052 + 0.0042*sin(tau*k/6), z + 0.0042*cos(tau*k/6)) for k in range(6)], LEFT, TAPE)
    for k in range(10):                                                                        # creases where the bundles meet
        s, x = 1 if k % 2 else -1, (-0.0745, 0.0745)[k % 4 < 2] + 0.030*(chance(k, 0.5) - 0.5)
        p, q = sack(x, 1 if s > 0 else 4, 0.0016), sack(x, 2 if s > 0 else 3, 0.0016)
        out += panel([mix(p, q, 0.08), add(mix(p, q, 0.10), RIGHT, 0.007), mix(p, q, 0.55 + 0.35*chance(k, 0.1))], (0, 1, s), NYLON3)
    return out


# ----------------------------------------------------------------------------
# travelrug. No clan would own up to it
# ----------------------------------------------------------------------------
GREEN, NAVY, RED, YELLOW, HIDE, HIDE2, BUCKLE = 0x2E5B46, 0x22365B, 0xB33B32, 0xE0B74C, (0x6A4128, 'matte'), (0x54321F, 'matte'), (0xBFC5C4, 'metal')
SETT = ((0.059, NAVY), (0.014, RED), (0.040, GREEN), (0.008, YELLOW), (0.050, GREEN), (0.044, NAVY), (0.020, RED), (0.044, NAVY), (0.050, GREEN), (0.008, YELLOW), (0.040, GREEN), (0.014, RED), (0.059, NAVY))
WEFT = (GREEN, GREEN, RED, NAVY, NAVY, YELLOW, NAVY, NAVY, RED, GREEN, GREEN, RED, NAVY, YELLOW, NAVY, RED)


def woven(p, q):
    """Two threads crossing: the average of them, as wool does."""
    return (sum((((p >> b) & 255) + ((q >> b) & 255))//2 << b for b in (16, 8, 0)), 'matte')


def rolled(j, n, x, proud=0.0):
    """Outside of the roll, j of n round from the lap, which lies above the front. It is a spiral, so the lap stands up a little."""
    t = 0.75 + tau*j/n
    r = 0.0995 - 0.0065*(1 - j/n) + proud
    return (x, max(0.0, 0.0985 + r*sin(t)), r*cos(t))


def travelrug(lod):
    if lod == 2:
        return loft([[(x, 0.099 + 0.099*sin(tau*(k + 0.5)/8), 0.099*cos(tau*(k + 0.5)/8)) for k in range(8)] for x in (-0.225, 0.225)], lambda i, k: ((GREEN, NAVY, RED)[k % 3], 'matte'), (True, True))
    n = 16 if lod == 0 else 10
    if lod:
        xs, warp = (-0.225, -0.145, -0.055, 0.055, 0.145, 0.225), (NAVY, GREEN, RED, GREEN, NAVY)
    else:
        xs, warp = [-0.225], [key for w, key in SETT]
        for w, key in SETT:
            xs.append(xs[-1] + w)
    away = lambda m: (0.0, m[1] - 0.0985, m[2])
    out = sheet([[rolled(j, n, x) for x in xs] for j in range(n + 1)], away, lambda i, k: woven(warp[k], WEFT[i*16//n]))
    out += panel([rolled(0, n, -0.225), rolled(0, n, 0.225), rolled(n, n, 0.225), rolled(n, n, -0.225)], (0.0, 0.7, -0.7), woven(RED, NAVY))                 # the edge of the lap
    for s in (1, -1):
        out += panel([rolled(j, n, s*0.2245) for j in range(n)], (s, 0, 0), woven(NAVY, NAVY))
        if lod == 0:                                                                           # the roll itself, three turns of it
            turn = [(0.0860 - 0.0033*k, 0.75 + tau*k/7.5) for k in range(23)]
            out += sheet([[(s*0.2268, 0.0985 + (r - d)*sin(t), (r - d)*cos(t)) for r, t in turn] for d in (0.0, 0.0085)], (s, 0, 0), lambda i, k: woven(GREEN, (RED, GREEN, GREEN, YELLOW)[k % 4]))
    for x in (-0.110, 0.110):                                                                  # a pair of old belts
        out += sheet([[rolled(j, n, x + d, 0.0036) for d in (-0.013, 0.013)] for j in range(n + 1)], away, lambda i, k: HIDE2 if i % 5 == 3 else HIDE)
        if lod:
            out += panel([rolled(1 + e, n, x + d, 0.0060) for e, d in ((-0.35, -0.017), (-0.35, 0.017), (0.35, 0.017), (0.35, -0.017))], away(rolled(1, n, x)), BUCKLE)
            continue
        for s in (1, -1):
            out += sheet([[rolled(j, n, x + s*0.013, p) for j in range(1, 9)] for p in (0.0, 0.0036)], (s, 0, 0), HIDE2)
        at = lambda j, d, p: rolled(j, n, x + d, p)
        frame = [at(j, d, 0.0068) for j, d in ((1.20, -0.0185), (1.20, 0.0185), (2.05, 0.0185), (2.05, -0.0185))]
        out += cord(frame, 0.0026, 4, BUCKLE, True, turn=pi/4, flat=unit(away(at(1.62, 0.0, 0.0)))) + rod(at(1.20, 0.0, 0.0085), at(2.08, 0.0, 0.0105), 0.0016, 3, BUCKLE)                                                  # brushed, not polished
        out += panel([at(2.05, -0.0115, 0.0064), at(2.05, 0.0115, 0.0064), at(3.00, 0.0115, 0.0062), at(3.35, 0.0, 0.0060), at(3.00, -0.0115, 0.0062)], away(at(2.5, 0, 0)), HIDE)
        for j in (2.35, 2.62, 2.89):
            out += panel([at(j - 0.05, 0.0, 0.0082), at(j, 0.0018, 0.0082), at(j + 0.05, 0.0, 0.0082), at(j, -0.0018, 0.0082)], away(at(j, 0, 0)), DARK)
    if lod:
        return out + cord([(-0.110, 0.200, 0.0), (-0.060, 0.232, 0.0), (0.060, 0.232, 0.0), (0.110, 0.200, 0.0)], 0.010, 3, HIDE2)
    out += cord([(-0.112, 0.1990, 0.0), (-0.088, 0.2210, 0.0), (-0.045, 0.2350, 0.0), (0.045, 0.2350, 0.0), (0.088, 0.2210, 0.0), (0.112, 0.1990, 0.0)], (0.0060, 0.0080, 0.0110, 0.0110, 0.0080, 0.0060), 6, lambda i, k: HIDE2 if i == 2 else HIDE)
    for k in range(13):                                                                        # fringe along the lap
        x = -0.212 + 0.0353*k
        p, q = rolled(n, n, x - 0.0045, 0.0008), rolled(n, n, x + 0.0045, 0.0008)
        r = rolled(0.55 + 0.15*chance(k, 0.4), n, x + 0.004*(chance(k, 0.7) - 0.5), 0.0022)
        out += panel([p, q, r], away(p), woven(GREEN, (RED, NAVY, YELLOW)[k % 3]))
    return out


# ----------------------------------------------------------------------------
# airletter. A long envelope with too much in it
# ----------------------------------------------------------------------------
PAPER, PAPER2, GUM, NOTE, NOTE2, NOTE3, RUBBER = (0xEFE9DA, 'matte'), (0xE0D8C5, 'matte'), (0xD3C6A6, 'matte'), (0x9A7FA8, 'matte'), (0xD9CBDC, 'matte'), (0x6E5384, 'matte'), (0xC4583C, 'rubber')


def airletter(lod):
    """Face up, flap undone and standing off the far edge, the notes on their way out."""
    def swell(x, z):
        if z >= 0.0079 and -0.0301 <= x <= 0.0701:                                             # dead flat here, for the number
            return 0.0168 - 0.19*(z - 0.008)
        h = 0.0024 + 0.0150*max(0.0, 1 - abs(x/0.110)**8)*max(0.0, 1 - max(0.0, z/0.055)**3)
        return h + 0.0016*(chance(int(1000*x + 200), int(1000*z + 60)*0.01) - 0.5)*(abs(x) < 0.10)
    if lod:
        xs, zs = (-0.110, -0.075, 0.075, 0.110), (-0.055, 0.008, 0.055)
        out = sheet([[(x, 0.0024 if abs(x) > 0.1 else (0.0150 if z < 0.05 else 0.0040), z) for x in xs] for z in zs], UP, PAPER)
    else:
        xs, zs = (-0.110, -0.102, -0.094, -0.068, -0.049, -0.030, 0.070, 0.084, 0.098, 0.110), (-0.055, -0.042, -0.028, -0.012, 0.008, 0.040, 0.048, 0.055)
        out = sheet([[(x, swell(x, z) if z < 0.05 else 0.0024, z) for x in xs] for z in zs], UP, lambda i, k: PAPER2 if (2*i + 3*k) % 7 == 0 and k != 5 else PAPER)
    out += panel([(x, 0.0006, z) for x, z in ((-0.110, -0.055), (0.110, -0.055), (0.110, 0.055), (-0.110, 0.055))], DOWN, PAPER2)
    flap = [[(-0.108, 0.0012, -0.0550), (0.108, 0.0012, -0.0550)], [(-0.099, 0.0015, -0.0785), (0.099, 0.0015, -0.0785)], [(-0.089, 0.0105, -0.0900), (0.090, 0.0098, -0.0902)], [(-0.078, 0.0230, -0.0960), (0.081, 0.0212, -0.0965)]]
    out += sheet(flap, (0, 1, 0.5), lambda i, k: GUM if i == 2 else PAPER)                     # it runs flat under the notes, then stands up behind them
    out += block(-0.0745, 0.0745, 0.0030, 0.0122, -0.0760, 0.0040, NOTE2, 'df')                # about two thousand pounds
    lay = lambda pts, y, turn: [(x*cos(turn) + z*sin(turn), y, -0.0370 - x*sin(turn) + z*cos(turn)) for x, z in pts]
    note = ((-0.0745, -0.0400), (0.0745, -0.0400), (0.0745, 0.0300), (-0.0745, 0.0300))
    if lod:
        return out + panel(lay(note, 0.0140, 0.03), UP, NOTE) + panel([(0.026, 0.0160, -0.0785), (0.034, 0.0160, -0.0785), (0.034, 0.0160, -0.0550), (0.026, 0.0160, -0.0550)], UP, RUBBER) + panel([(0.026, 0.0030, -0.0790), (0.034, 0.0030, -0.0790), (0.034, 0.0160, -0.0790), (0.026, 0.0160, -0.0790)], REAR, RUBBER)
    for k, turn in enumerate((0.050, -0.035, 0.018)):                                          # the top few have slid
        out += panel(lay(note, 0.0124 + 0.0005*k, turn), UP, NOTE2 if k < 2 else NOTE)
    out += panel(lay(((-0.068, -0.0350), (0.068, -0.0350), (0.068, -0.0195), (-0.068, -0.0195)), 0.0150, 0.018), UP, NOTE2) + panel(lay([(0.044 + 0.0125*cos(tau*k/8), -0.0275 + 0.0070*sin(tau*k/8)) for k in range(8)], 0.0166, 0.018), UP, NOTE3)
    out += panel(lay(((-0.062, -0.0330), (-0.012, -0.0330), (-0.018, -0.0215), (-0.056, -0.0215)), 0.0166, 0.018), UP, NOTE)                                                         # engraving, of nobody in particular
    for y in (0.0052, 0.0076, 0.0100):
        out += panel([(x, yy, -0.0778) for x, yy in ((-0.0740, y), (0.0740, y + 0.0002), (0.0740, y + 0.0009), (-0.0740, y + 0.0006))], REAR, NOTE3)
    for x, lean in ((0.0180, 0.0020), (0.0235, -0.0014)):                                      # one elastic band, round twice
        out += cord([(x + lean, 0.0178, -0.0530), (x, 0.0186, -0.0650), (x - lean, 0.0172, -0.0790), (x - lean, 0.0090, -0.0806), (x, 0.0030, -0.0790)], 0.0011, 4, RUBBER, turn=pi/4)
    for k in range(6):                                                                         # flashes down both short ends
        z = -0.0465 + 0.0148*k
        for s in (1, -1):
            pts = [(s*0.1080, z), (s*0.1080, z + 0.0085), (s*0.0995, z + 0.0050), (s*0.0995, z - 0.0035)]
            out += panel([(x, table(((0.098, swell(s*0.098, zz)), (0.110, 0.0024)), abs(x)) + 0.0028, zz) for x, zz in pts], UP, (0xB6413A, 'matte') if k % 2 else (0x33548F, 'matte'))
    for x0, z0, x1, z1 in ((-0.088, 0.047, -0.036, -0.030), (0.090, -0.046, 0.074, 0.030)):    # creases
        a, b = (x0, swell(x0, z0) + 0.0020, z0), (x1, swell(x1, z1) + 0.0020, z1)
        out += panel([a, b, add(mix(a, b, 0.5), RIGHT, 0.0011)], UP, GUM)
    return out


# ----------------------------------------------------------------------------
# fishback. The fish that is always there
# ----------------------------------------------------------------------------
BACK, FLANK, SILVER, BELLY, FIN, FIN2, GILT = (0x66777C, 'paint'), (0x9CA9A9, 'paint'), (0xD6DCDA, 'paint'), (0xF3F2EA, 'paint'), (0xA9A892, 'matte'), (0x7F8375, 'matte'), (0xD8C68A, 'metal')
WHITING = ((0.1500, 0.0024, 0.0020, 0.0022), (0.1400, 0.0078, 0.0070, 0.0062), (0.1180, 0.0152, 0.0148, 0.0108), (0.0920, 0.0212, 0.0222, 0.0152), (0.0600, 0.0248, 0.0288, 0.0174), (0.0220, 0.0244, 0.0282, 0.0170), (-0.0200, 0.0204, 0.0214, 0.0144),
           (-0.0600, 0.0150, 0.0150, 0.0104), (-0.0950, 0.0096, 0.0096, 0.0066), (-0.1180, 0.0070, 0.0070, 0.0044), (-0.1270, 0.0086, 0.0086, 0.0026))      # x, back, belly, half the thickness


def spine(x):
    """She has stiffened with a slight curl in the tail."""
    return 0.0135*(max(0.0, 0.02 - x)/0.17)**2


def flank(x, a, proud=0.0):
    """Point on the fish at x: a 0 along the back (towards -Z), 90 on top, 180 along the belly."""
    back, belly, thick = (table([(r[0], r[i]) for r in WHITING[::-1]], x) for i in (1, 2, 3))
    c, s = cos(a*pi/180), sin(a*pi/180)
    return (x, thick + (thick + proud)*s, spine(x) - ((back if c > 0 else belly) + proud)*c)


def fishback(lod):
    n = 8 if lod == 0 else 6
    rows = WHITING if lod == 0 else [WHITING[i] for i in (0, 2, 4, 6, 8, 10)]
    tone = (FLANK, SILVER, SILVER, BELLY, BELLY, SILVER, SILVER, FLANK) if lod == 0 else (FLANK, SILVER, BELLY, BELLY, SILVER, FLANK)
    out = loft([[flank(r[0], 360*k/n) for k in range(n)] for r in rows], lambda i, k: BACK if k in (0, n - 1) and i > 0 else tone[k], (True, True))
    mid = lambda x: table([(r[0], r[3]) for r in WHITING[::-1]], x)
    blade = lambda pts, key, up=0.0: panel([(x, mid(x) + up, spine(x) + z) for x, z in pts], UP, key)
    # three fins along the back, two along the belly, and the tail. They lie flat, wet and tidy
    fins = (((0.0600, -0.0235), (0.0470, -0.0415), (0.0270, -0.0300), (0.0220, -0.0230)), ((0.0140, -0.0225), (0.0050, -0.0360), (-0.0300, -0.0245), (-0.0420, -0.0170)), ((-0.0480, -0.0155), (-0.0570, -0.0265), (-0.0820, -0.0165), (-0.0920, -0.0095)),
            ((0.0420, 0.0275), (0.0300, 0.0400), (-0.0180, 0.0290), (-0.0340, 0.0185)), ((-0.0420, 0.0170), (-0.0520, 0.0270), (-0.0800, 0.0165), (-0.0900, 0.0100)))
    for k, pts in enumerate(fins):
        out += blade(pts, FIN if k < 3 else (0xD9D6C6, 'matte'))
        if lod == 0:
            for t in (0.30, 0.62):
                a, b = mix(pts[0], pts[3], t), mix(pts[1], pts[2], t)
                out += blade((a, (a[0] - 0.0016, a[1]), b), FIN2, 0.0014)
    tail = ((-0.1230, -0.0072), (-0.1500, -0.0215), (-0.1462, 0.0), (-0.1500, 0.0205), (-0.1230, 0.0072))
    out += panel([(x, 0.0030 if x > -0.13 else 0.0016, spine(x) + z) for x, z in tail], UP, FIN)
    eye, look = flank(0.1200, 62), unit((0.25, 1.0, -0.42))
    if lod:
        return out + panel([add(p, look, 0.0015) for p in ring(eye, look, 0.0066, 4)], look, DARK) + panel([flank(x, a, 0.0020) for x, a in ((0.0900, 100), (0.0560, 84), (0.0580, 118))], UP, FIN)
    for z in (-0.0130, -0.0045, 0.0045, 0.0125):
        out += panel([(-0.1250, 0.0044, spine(-0.125) + 0.35*z), (-0.1262, 0.0044, spine(-0.126) + 0.35*z + 0.0006), (-0.1470, 0.0032, spine(-0.147) + 1.35*z)], UP, FIN2)
    # the eye that is up, and the one that is not
    out += panel([add(p, look, 0.0012) for p in ring(eye, look, 0.0070, 8)], look, GILT) + panel([add(p, look, 0.0028) for p in ring(eye, look, 0.0044, 7)], look, (0x14181A, 'paint'))
    out += panel([add(add(eye, look, 0.0044), v) for v in ((-0.0012, 0.0, -0.0022), (0.0010, 0.0, -0.0026), (0.0002, 0.0, -0.0010))], look, WHITE)
    low, down = flank(0.1200, -62), unit((0.25, -1.0, -0.42))
    out += panel([add(p, down, 0.0010) for p in ring(low, down, 0.0064, 6)], down, (0x14181A, 'paint'))
    # mouth, chin, gill cover, the dark spot, the fin behind it and the line down her side
    out += panel([(0.1506, 0.0032, 0.0008), (0.1330, *flank(0.1330, 128, 0.0016)[1:]), (0.1335, *flank(0.1335, 140, 0.0016)[1:])], UP, DARK) + panel([flank(0.1400, 150, 0.0008), flank(0.1360, 160, 0.0008), (0.1350, 0.0040, 0.0125)], FRONT, FIN2)
    gill = [flank(x, a, 0.0018) for x, a in ((0.0960, 28), (0.0868, 62), (0.0850, 98), (0.0890, 134), (0.0985, 164))]
    out += sheet([gill, [add(p, RIGHT, 0.0022) for p in gill]], lambda m: (0.0, m[1] - 0.012, m[2]), FLANK)
    out += panel([flank(0.0835 + 0.0042*cos(tau*k/6), 76 + 13*sin(tau*k/6), 0.0024) for k in range(6)], UP, DARK)
    out += panel([flank(0.0830, 88, 0.0036), flank(0.0640, 66, 0.0050), flank(0.0470, 80, 0.0044), flank(0.0500, 98, 0.0040), flank(0.0660, 108, 0.0040)], UP, FIN)
    out += panel([flank(0.0830, -88, 0.0020), flank(0.0480, -74, 0.0016), flank(0.0560, -104, 0.0016)], DOWN, FIN)
    for dz in (0.0, 0.0050):
        out += panel([flank(0.0880 - dz, 158, 0.0010), flank(0.0820 - dz, 166, 0.0010), (0.0600 - dz, 0.0120 - dz, 0.0350 + dz)], UP, (0xE6E3D6, 'matte'))
    line = [flank(x, a, 0.0014) for x, a in ((0.0840, 48), (0.0600, 50), (0.0220, 62), (-0.0200, 80), (-0.0600, 90), (-0.0950, 90), (-0.1180, 90))]
    return out + sheet([line, [add(p, FRONT, 0.0013) for p in line]], UP, (0x8A7F63, 'matte'))


def create(a):
    for lod, parts in ((0, party_near), (1, party_mid), (2, party_far)):
        a.asset('party', lod)
        for part, pieces in parts().items():
            a.part(part, ORIGIN)
            send(a, pieces)
    for name, make, levels in (('tallydoor', tallydoor, 2), ('swimbag', swimbag, 3), ('travelrug', travelrug, 3), ('airletter', airletter, 2), ('fishback', fishback, 2)):
        for lod in range(levels):
            a.asset(name, lod)
            send(a, make(lod))
    for lod in (0, 1):
        a.asset('bagphone', lod)
        for part, pieces in bagphone(lod).items():
            a.part(part, ORIGIN)
            send(a, pieces)
