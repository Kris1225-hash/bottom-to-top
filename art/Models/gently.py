"""Hard Shoulder FM · group 93 · gently. A small yellow forklift with a tug's manners, and the tubs of fish it carries.

Game axes, metres, root on the floor: +X right, +Y up, +Z the way it drives and the way the forks point. One live channel in the whole file,
'paint', the forklift's yellow (#F2B327 suggested). Every other colour is fixed. No lettering.

FORKLIFT   parts and pivots, levels 0 and 1 alike
  body    (0, 0, 0)               x +-0.555, z -1.120 to 0.940, top 2.125
  wheelR  (0.424, 0.268, 0.571)   wheelL the same at -0.424. Roll about X. Radius 0.268, width 0.194
  wheelT  (0, 0.227, -0.797)      turn about Y first, then roll about X. Radius 0.227, width 0.215. It can turn right round: it sweeps 0.251
                                  and the nearest thing is the fender, 10 mm further out
  forks   (0, 0, 0.966)           up and down only, 1.000 m of rise. The rollers stay inside the uprights all the way and the chain is fixed, so its
                                  anchors simply travel up it. The backrest goes from 1.211 to 2.211. Heel z 1.015, tips z 2.054, blades y 0.032 to 0.071
  steer   (0, 1.120, 0.205)       spins about the axis (0, 0.940, -0.342), 20 degrees back from upright. The brass knob starts at the left
  DRIVER  hips (0, 0.920, -0.220) on a cushion at y 0.83, back rest only to y 1.030 so a bag has somewhere to go. Soles on the mat at y 0.439, about
          (+-0.110, 0.439, 0.240). Left hand on the knob (-0.140, 1.182, 0.236), right hand on the middle lever (0.223, 1.139, 0.252). For both hands on
          the rim, (+-0.150, 1.120, 0.205). Guard underside 2.02 at the back to 2.07 at the front, against about 1.79 for the top of a seated 1.76 m head
  GETTING ON  from the left, -X. Tread (-0.424, 0.236, 0.139), then the floor at y 0.425. Grab handle (-0.495, 1.200, 0.495)
  NAME    flat blank casting on the stern, faces -Z at z -1.070, middle (0, 0.780), clear for x +-0.400 and y 0.650 to 0.915. Seen from behind
          the letters run from -X to +X. The fender is lower down and the teapot stands above it, so nothing crosses it
  LIGHTS  head lamps (+-0.402, 1.836, 0.513) facing +Z, tail lamps (+-0.446, 1.358, -0.680) facing -Z, beacon (0.285, 2.065, -0.545) about Y
  TEAPOT  stands at (-0.235, 1.000, -0.800), spout to -X, 0.18 high. Steam from (-0.395, 1.145, -0.800)

LOTBIN     levels 0 and 1 have all five parts, level 2 is body only, drawn shut and strapped
  body    (0, 0, 0)               1.240 x 1.000, lip y 0.856. Truly hollow: floor y 0.176, clear to the tray at y 0.668, x +-0.540, z +-0.420
  lid     (0, 0.856, -0.500)      hinge on the -Z edge, turn about X to lift the front. Take the strap off first
  strap   (0, 0.856, 0)           ratchet at (0.195, 0.905, 0), highest point y 0.928, so do not stack one on a strapped tub
  fish    (0, 0.668, 0)           tray, ice and nine whiting. Lift 0.200 or more to clear the lip, then anywhere
  bung    (-0.405, 0.215, 0.4845) STARTS IN. To take it out: 0.034 along +Z, then let it drop to hang from the staple by moving the pivot to
                                  (-0.335, 0.145, 0.5165) and turning it a quarter about Z, so that its chain is uppermost
  HOLE    under the bung, bore 0.026, right through from z 0.428 to 0.4915. Room for a finger
  FORKS   two channels right through along Z, x +-0.185 to +-0.415, y 0 to 0.119. Drive in from -Z. On the truck the tub's origin is z 1.520 (5 mm off
          the heel) and it leaves the ground when the forks have risen 0.048. The tips then show 34 mm past the front
  TICKET  faces +Z at z 0.490, middle (-0.003, 0.500), clear 0.380 x 0.120. Seen from the front the figures run from +X to -X
  NAME    painted board, faces +Z at z 0.4905, middle (0, 0.710), clear 0.700 x 0.085

Triangles by hand count: forklift 6148 and 999, lotbin 3284, 415 and 82.
"""
from math import cos, sin, sqrt, pi, tau, radians

TRUCK, TUB = 'fisherlift', 'lotbin'

PAINT = ('paint', 'auto')                                                                      # the one live channel: tug yellow, #F2B327 suggested
INK, SHADE, TYRE, TYRE2, HOSE = (0x14191E, 'matte'), (0x232A2F, 'matte'), (0x1A1F23, 'rubber'), (0x2B3237, 'rubber'), (0x171B1F, 'rubber')
CAGE, CAGE2, IRON, IRON2 = (0x3C464D, 'paint'), (0x2C353B, 'paint'), (0x4B555A, 'metal'), (0x363F44, 'metal')
STEEL, STEEL2, BRIGHT, BRASS = (0x96A2A5, 'metal'), (0x6B767A, 'metal'), (0xCBD3D3, 'metal'), (0xC59B48, 'metal')
STRIPE, AMBER, RUST, GREASE = (0x1C2226, 'paint'), (0xB9801C, 'paint'), (0x8C4E2E, 'matte'), (0x2A2620, 'matte')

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
    """Strips between open lines of points that all look roughly the same way. key is a finish or key(i, k)."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def prism(x0, x1, side, key, ends=(True, True), skip=()):
    """A (z, y) outline carried across from x0 to x1. key is a finish or key(k) for the edge from point k. Any flat outline will do."""
    pick = key if callable(key) else (lambda k: key)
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
    """Tube, hose or rolled bar of n sides through a line of points. shut joins it into a hoop (flat is the way that hoop faces, if it stands
    on edge), wide flattens it, a list of radii tapers it."""
    loops, m, e = [], len(line), None
    radii = r if isinstance(r, (tuple, list)) else [r]*m
    for i, (p, r) in enumerate(zip(line, radii)):
        a, b = (line[i - 1], line[(i + 1) % m]) if shut else (line[max(i - 1, 0)], line[min(i + 1, m - 1)])
        d = unit(sub(b, a))
        e = flat or e
        e = unit(add(e, d, -dot(e, d)) if e and (flat or not shut) else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))                # carried along, so it never twists
        f = cross(d, e)
        loops.append([add(add(p, e, wide*r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)])
    return loft(loops + loops[:1] if shut else loops, key, ends)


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


# ----------------------------------------------------------------------------
# forklift: the parts that move
# ----------------------------------------------------------------------------
FRONT_AXLE, TAIL_AXLE, FORK = (0.424, 0.268, 0.571), (0.0, 0.227, -0.797), (0.0, 0.0, 0.966)
STEER, LEAN = (0.0, 1.120, 0.205), radians(20)                                                 # the rim's middle, and how far its axis tips back towards the driver


def tyre(c, r, w, n, face, shut=True):
    """Solid tyre, chevrons worked into the tread so you can see it roll. face is +1 or -1, the side the hub is on. shut closes the other side."""
    h, q = w/2, -pi/2                                                                          # a corner straight down, so it stands on the floor
    d = (face, 0, 0)
    out = turned(add(c, d, -h), d, ((0.0, 0.64*r), (0.0, 0.885*r), (0.020, r)), n, TYRE, (shut, False), q)
    left, mid, right = (ring(add(c, d, x), d, r, n, q + t) for x, t in ((0.020 - h, 0.0), (0.0, pi/n), (h - 0.020, 0.0)))
    for p in (left, right):
        for k in range(n):
            j = (k + 1) % n
            for tri, tone in (((p[k], p[j], mid[k]), k), ((p[j], mid[j], mid[k]), k + 1)):
                m = middle(tri)
                out += panel(tri, (0.0, m[1] - c[1], m[2] - c[2]), TYRE2 if tone % 2 else TYRE)
    return out + turned(add(c, d, h - 0.020), d, ((0.0, r), (0.020, 0.885*r), (0.020, 0.64*r)), n, TYRE, (False, False), q)


def front_wheel(s):
    """Yellow pressed centre, five nuts, a steel cap, and a run of grease down the dish."""
    c, d = (s*FRONT_AXLE[0], FRONT_AXLE[1], FRONT_AXLE[2]), (s, 0, 0)
    out = tyre(c, 0.268, 0.194, 18, s)
    out += turned(add(c, d, 0.074), d, ((0.020, 0.176), (0.020, 0.158), (-0.012, 0.140), (-0.018, 0.078), (0.010, 0.066), (0.019, 0.046)), 10,
                  lambda i, k: PAINT if i < 2 else (GREASE if k == 7 else AMBER) if i == 2 else STEEL2, (False, True))
    for k in range(5):
        t = tau*k/5 + 0.3
        nut = add(c, (d[0]*0.058, 0.109*sin(t), 0.109*cos(t)))
        out += turned(nut, d, ((0.0, 0.015), (0.016, 0.012)), 4, STEEL)
    return out


def tail_wheel():
    """The one that steers and drives. Hubs on both sides, since it can turn right round."""
    out = tyre(TAIL_AXLE, 0.227, 0.215, 16, 1, False)
    for s in (1, -1):
        out += turned(add(TAIL_AXLE, (s, 0, 0), 0.086), (s, 0, 0), ((0.018, 0.149), (0.018, 0.130), (-0.004, 0.112), (0.002, 0.050), (0.016, 0.040)), 8,
                      lambda i, k: PAINT if i < 2 else (GREASE if k == 5 else AMBER) if i == 2 else IRON, (False, True))
    return out


def fork(s):
    """One blade: hooked over the carriage, down, round the heel and out to a thin worn tip."""
    x, w = s*0.300, 0.057
    # (z, y) of the back or underside, then of the front or top, with the half width there
    line = (((0.975, 0.560), (1.015, 0.548), w), ((0.975, 0.105), (1.015, 0.120), w), ((0.988, 0.052), (1.018, 0.084), w), ((1.030, 0.032), (1.036, 0.071), w),
            ((1.560, 0.032), (1.560, 0.068), w), ((1.940, 0.034), (1.940, 0.054), w - 0.003), ((2.030, 0.036), (2.030, 0.048), w - 0.016), ((2.054, 0.038), (2.054, 0.045), w - 0.030))
    loops = [[(x - h, p[1], p[0]), (x + h, p[1], p[0]), (x + h, q[1], q[0]), (x - h, q[1], q[0])] for p, q, h in line]
    out = loft(loops, lambda i, k: BRIGHT if i > 4 or (i == 3 and k == 2) or (i == 4 and k == 2) else IRON, (True, True))
    for y in (0.150, 0.478):                                                                   # hooks, and the pin that stops it wandering
        out += block(x - 0.050, x + 0.050, y - 0.014, y + 0.070, 0.945, 0.977, IRON2, 'f')
    return out + turned((x, 0.545, 0.972), UP, ((0.0, 0.017), (0.038, 0.017), (0.046, 0.010)), 6, BRIGHT)


def forks():
    out = fork(1) + fork(-1)
    # carriage: two bars, plates between them, rollers that run in the mast
    out += block(-0.470, 0.470, 0.118, 0.186, 0.944, 0.974, CAGE) + block(-0.470, 0.470, 0.452, 0.528, 0.944, 0.974, CAGE)
    for s in (-1, 1):
        out += block(*sorted((s*0.150, s*0.196)), 0.186, 0.452, 0.946, 0.970, CAGE2, 'du')
        for y in (0.176, 0.470):
            out += rod((s*0.190, y, 0.876), (s*0.268, y, 0.876), 0.038, 8, STEEL, (False, True))
            out += block(*sorted((s*0.176, s*0.196)), y - 0.040, y + 0.040, 0.836, 0.946, CAGE2, 'f')
        out += block(*sorted((s*0.118, s*0.152)), 0.490, 0.566, 0.918, 0.946, STEEL2)          # where the lift chains are made fast
    for x in (-0.400, -0.200, 0.0, 0.200, 0.400):                                              # notches for the fork pins, five across
        out += block(x - 0.012, x + 0.012, 0.528, 0.537, 0.950, 0.968, BRIGHT if x else RUST, 'd')
    # load backrest. Nothing stands in the middle third, so the driver can see the tips
    for s in (-1, 1):
        out += cord([(s*0.452, 0.186, 0.959), (s*0.452, 1.150, 0.959), (s*0.418, 1.196, 0.959), (s*0.150, 1.196, 0.959), (0.0, 1.196, 0.959)], 0.021, 4, CAGE, turn=pi/4)
        for x in (0.345, 0.190):
            out += block(s*x - 0.014, s*x + 0.014, 0.528, 1.184, 0.948, 0.970, CAGE2, 'du')
        out += block(*sorted((s*0.204, s*0.437)), 0.846, 0.876, 0.950, 0.968, CAGE2, 'lr')
    return out


def steer():
    """Thin rim, two spokes and a brass finger knob, built flat and then tipped back on its column."""
    rim, out = [(0.150*cos(tau*k/16), 0.0, 0.150*sin(tau*k/16)) for k in range(16)], []
    out += cord(rim, 0.0125, 5, TYRE, True)
    for t in (0.0, pi):
        out += cord([(0.026*cos(t), -0.020, 0.0), (0.090*cos(t), -0.016, 0.0), (0.146*cos(t), 0.0, 0.0)], 0.011, 4, STEEL2, turn=pi/4, wide=1.0)
    out += turned((0.0, -0.040, 0.0), UP, ((0.0, 0.030), (0.034, 0.042), (0.046, 0.036), (0.052, 0.016)), 8, lambda i, k: INK if i < 2 else PAINT)
    out += turned((-0.140, 0.008, 0.050), UP, ((0.0, 0.009), (0.014, 0.009), (0.020, 0.021), (0.040, 0.024), (0.052, 0.012)), 7, BRASS)
    c, s = cos(LEAN), sin(LEAN)
    return [([(x, STEER[1] + y*c + z*s, STEER[2] - y*s + z*c) for x, y, z in pts], key) for pts, key in out]


# ----------------------------------------------------------------------------
# forklift: the body. A tug's stern in cast iron, with a pudding fender lashed round it
# ----------------------------------------------------------------------------
PLAN = ((0.555, -0.420, -1.0, 0.0), (0.555, -0.740, -1.0, 0.0), (0.537, -0.900, -0.94, 0.34), (0.488, -1.012, -0.62, 0.78), (0.410, -1.070, -0.15, 0.99))     # right half: x, z, and which way is in
ROPE, ROPE2 = (0xC6AA78, 'matte'), (0xA88C5E, 'matte')


def hull(y, inset=0.0):
    """The casting's outline at one height, from the right-hand front corner round the stern to the left."""
    half = [(x + inset*u, y, z + inset*v) for x, z, u, v in PLAN]
    return half + [(-x, y, z) for x, y, z in reversed(half)]


def wrap(polys, off, key):
    """Flat shapes drawn as (distance round the hull, y) and folded round its corners, standing off by off. Distance 0 is the middle of the stern, + towards +X."""
    line = hull(0.0)[::-1]                                                                     # left front corner first, so distance grows towards +X
    run = [0.0]
    for p, q in zip(line, line[1:]):
        run.append(run[-1] + sqrt(dot(sub(q, p), sub(q, p))))
    run, out = [r - run[-1]/2 for r in run], []
    for poly in polys:
        for (p, q), (lo, hi) in zip(zip(line, line[1:]), zip(run, run[1:])):
            piece = list(poly)
            for edge, side in ((lo, 1), (hi, -1)):                                             # clip to this facet
                cut = []
                for (s0, y0), (s1, y1) in zip(piece, piece[1:] + piece[:1]):
                    a, b = side*(s0 - edge), side*(s1 - edge)
                    if a >= 0:
                        cut.append((s0, y0))
                    if a*b < 0:
                        cut.append((edge, y0 + (y1 - y0)*a/(a - b)))
                piece = cut
            if len(piece) > 2:
                n = unit(cross(sub(q, p), UP))
                n = n if dot(n, sub(middle((p, q)), (0.0, 0.0, -0.60))) > 0 else sub((0, 0, 0), n)
                out += panel([add((mix(p, q, (s - lo)/(hi - lo))[0], y, mix(p, q, (s - lo)/(hi - lo))[2]), n, off) for s, y in piece], n, key)
    return out


def casting():
    rows = ((0.505, 0.030), (0.522, 0.004), (0.625, 0.0), (0.925, 0.0), (0.972, 0.028), (1.000, 0.085))
    lines, out = [hull(*r) for r in rows], []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        lean = 0.6 if rows[i + 1][1] > rows[i][1] else -0.6
        for k in range(len(p) - 1):
            m = middle((p[k], p[k + 1], q[k + 1], q[k]))
            out += panel([p[k], p[k + 1], q[k + 1], q[k]], (m[0], lean, m[2] + 0.60), PAINT if i else SHADE)
    out += panel(lines[-1], UP, PAINT) + panel([l[0] for l in lines] + [l[-1] for l in reversed(lines)], FRONT, PAINT)
    # hazard stripes, a neat band under the name and nowhere near it
    lean, wide = 0.062, 0.078
    out += wrap([[(s, 0.530), (s + wide, 0.530), (s + wide + lean, 0.617), (s + lean, 0.617)] for s in (-0.850 + 0.160*k for k in range(11))], 0.0022, STRIPE)
    # skirts either side of the tail wheel, the tunnel it swings in, and the turntable over it
    skirt = ((0.522, -0.420), (0.522, -0.740), (0.503, -0.890), (0.454, -0.985), (0.396, -1.038), (0.318, -1.038), (0.318, -0.420))
    for s in (1, -1):
        loops = [[(s*(x - (g if x > 0.35 else 0.0)), y, z + (g if z < -0.8 else 0.0)) for x, z in skirt] for y, g in ((0.128, 0.032), (0.185, 0.0), (0.505, 0.0))]
        out += loft(loops, lambda i, k: INK if k == 5 else GREASE if i == 0 else PAINT, (True, False))
    out += panel([(x, 0.505, z) for x, z in ((-0.400, -1.060), (0.400, -1.060), (0.400, -0.420), (-0.400, -0.420))], DOWN, INK)
    out += panel([(x, y, -0.500) for x, y in ((-0.318, 0.128), (0.318, 0.128), (0.318, 0.505), (-0.318, 0.505))], REAR, INK)
    return out + turned((0.0, 0.505, -0.797), DOWN, ((0.0, 0.170), (0.020, 0.165), (0.026, 0.118)), 10, IRON2)


def pudding():
    """Rubber fender like the one on a tug's bow: fat in the middle of each bale, nipped in where it is lashed."""
    half = ((0.493, -0.690, 1.0, 0.0, 'e'), (0.493, -0.745, 1.0, 0.0, 'b'), (0.490, -0.830, 0.99, -0.12, 'p'), (0.487, -0.852, 0.98, -0.17, 'p'), (0.462, -0.946, 0.84, -0.54, 'b'),
            (0.418, -1.016, 0.58, -0.81, 'p'), (0.402, -1.030, 0.46, -0.89, 'p'), (0.300, -1.058, 0.0, -1.0, 'b'), (0.212, -1.058, 0.0, -1.0, 'p'), (0.190, -1.058, 0.0, -1.0, 'p'),
            (0.105, -1.058, 0.0, -1.0, 'b'), (0.011, -1.058, 0.0, -1.0, 'p'))
    line = list(half) + [(-x, z, -u, v, kind) for x, z, u, v, kind in reversed(half)]
    size = dict(e=(0.62, 0.74), b=(1.0, 1.0), p=(0.80, 0.86))
    loops = []
    for x, z, u, v, kind in line:
        d, h = size[kind]
        loops.append([(x + u*0.062*d*t, 0.420 + 0.085*h*y, z + v*0.062*d*t) for t, y in ((0.0, 1.0), (0.66, 0.92), (1.0, 0.48), (1.0, -0.48), (0.66, -0.92), (0.0, -1.0))])
    lashed = lambda i: line[i][4] == 'p' and line[i + 1][4] == 'p'
    return loft(loops, lambda i, k: None if k == 5 else (ROPE if k < 3 else ROPE2) if lashed(i) else TYRE2 if k in (0, 1) else TYRE, (True, True))


FLOOR, SILL = 0.425, 0.535                                                                     # top of the floor plate, and half the width across the sills


def middle_deck():
    """Battery box under the seat, sills, floor, the mounting step on the left and the mudguards."""
    out = block(-0.300, 0.300, 0.130, 0.405, -0.500, 0.800, SHADE, 'ub')
    out += block(-0.500, 0.500, 0.405, 0.745, -0.420, -0.035, PAINT, 'bd')
    for s in (-1, 1):
        for y in (0.665, 0.607, 0.549, 0.491):                                                 # stamped louvres, hot air out and spray off
            lip, top = s*0.517, s*0.5005
            a, b, c, d = (top, y + 0.036, -0.355), (top, y + 0.036, -0.115), (lip, y, -0.108), (lip, y, -0.362)
            out += panel([a, b, c, d], (s, 0.4, 0), PAINT) + panel([a, d, (top, y, -0.362)], REAR, PAINT) + panel([b, c, (top, y, -0.108)], FRONT, PAINT)
            out += panel([d, c, (top, y - 0.004, -0.108), (top, y - 0.004, -0.362)], (s*0.2, -1, 0), INK)
    # sills. The right-hand one runs through, the left is cut away for a boot
    out += block(0.300, SILL, 0.165, 0.405, -0.420, 0.275, PAINT, 'lb') + block(-SILL, -0.300, 0.165, 0.405, -0.420, 0.015, PAINT, 'rb')
    out += block(-SILL, -0.300, 0.165, 0.405, 0.258, 0.275, PAINT, 'r')
    # floor: steel, a yellow nosing worn at the place everybody gets on, and a ribbed mat
    out += block(-SILL, SILL, 0.405, FLOOR, -0.035, 0.275, STEEL2, 'lrb') + block(-0.302, 0.302, 0.405, FLOOR, 0.275, 0.500, STEEL2, 'bf')
    for s in (-1, 1):
        for z0, z1, key in ((-0.035, 0.050, PAINT), (0.050, 0.215, BRIGHT if s < 0 else PAINT), (0.215, 0.275, PAINT)):
            out += block(*sorted((s*(SILL - 0.004), s*(SILL + 0.008))), 0.396, 0.432, z0, z1, key, 'r' if s < 0 else 'l')
    out += block(-0.272, 0.272, FLOOR, FLOOR + 0.007, -0.010, 0.465, TYRE2, 'db')
    for k in range(5):
        out += block(-0.250, 0.250, FLOOR + 0.007, FLOOR + 0.014, 0.040 + 0.088*k, 0.066 + 0.088*k, TYRE, 'dlr')
    # the step: folded plate, six punched holes, rubbed back to steel in the middle
    x0, x1, z0, z1, y = -0.548, -0.300, 0.022, 0.256, 0.236
    for i in range(2):
        for k in range(3):
            u0, w0 = x0 + 0.124*i, z0 + 0.078*k
            cell = [(u0, y, w0), (u0 + 0.124, y, w0), (u0 + 0.124, y, w0 + 0.078), (u0, y, w0 + 0.078)]
            c = middle(cell)
            hole = [add(c, d, 0.025) for d in (REAR, RIGHT, FRONT, LEFT)]
            worn = BRIGHT if k == 1 or (i == 0 and k == 2) else PAINT
            for n in range(4):                                                                 # each corner of the cell, then the triangle along each side
                out += panel([cell[n], hole[n], hole[n - 1]], UP, worn) + panel([cell[n], cell[(n + 1) % 4], hole[n]], UP, worn)
    out += block(x0, x0 + 0.012, y - 0.045, y, z0, z1, PAINT, 'u') + block(x0 + 0.012, x1, y - 0.012, y - 0.002, z0, z0 + 0.016, PAINT, 'u') + block(x0 + 0.012, x1, y - 0.012, y - 0.002, z1 - 0.016, z1, PAINT, 'u')
    # mudguards, rolled over the front tyres and flat enough on top to stand a mug
    c = (0.571, 0.268)
    outer = [(0.268, 0.405), (0.284, 0.500), (0.350, 0.590), (0.430, 0.622), (0.715, 0.622), (0.796, 0.585), (0.848, 0.505), (0.866, 0.415)]
    inner = [(z - 0.020*(z - c[0])/sqrt((z - c[0])**2 + (y - c[1])**2), y - 0.020*(y - c[1])/sqrt((z - c[0])**2 + (y - c[1])**2)) for z, y in outer]
    guard = prism(0.312, 0.548, outer + inner[::-1], lambda k: PAINT if k < 8 else SHADE)
    return out + guard + mirrored(guard)


def dash():
    """Cowl, column, three hydraulic levers under the right hand, hour meter, and a key on a cork float."""
    side = [(0.520, 0.425), (0.520, 0.985), (0.478, 1.020), (0.392, 1.012), (0.334, 0.956), (0.346, 0.884), (0.440, 0.792), (0.474, 0.700), (0.474, 0.425)]
    out = prism(-0.300, 0.300, side, lambda k: PAINT if k in (-1, 0, 1, 2, 7) else INK, (True, True), (8,))
    slope = lambda x, t, h: (x, 1.012 - 0.056*t + 0.72*h, 0.392 - 0.058*t - 0.69*h)            # the driver's side of the cowl, t from top to bottom
    dial = lambda x, r, h, n: [slope(x + r*cos(tau*k/n), 0.5 - r*sin(tau*k/n)/0.081, h) for k in range(n)]
    look = (0.0, 0.72, -0.69)
    out += panel(dial(-0.130, 0.036, 0.0030, 10), look, STEEL) + panel(dial(-0.130, 0.029, 0.0050, 10), look, (0xF1E9D6, 'paint'))
    out += panel([slope(-0.130 + a, b, 0.0070) for a, b in ((-0.004, 0.55), (0.004, 0.55), (0.018, 0.27))], look, (0xC8321F, 'paint'))
    for k, tone in enumerate((0xC8321F, 0xF2A12C, 0x59C26A, 0x59C26A)):                        # charge left, two greens
        out += panel([slope(0.075 + 0.026*k + a, b, 0.0040) for a, b in ((0.0, 0.35), (0.020, 0.35), (0.020, 0.68), (0.0, 0.68))], look, (tone, 'lit' if k else 'paint'))
    s, c = sin(LEAN), cos(LEAN)
    foot, head = (0.0, 0.985, 0.372), (0.0, STEER[1] - 0.040*c, STEER[2] + 0.040*s)
    out += rod(foot, head, 0.044, 8, CAGE2, (False, True), 0.027) + cord([mix(foot, head, 0.72), add(mix(foot, head, 0.80), (-0.100, 0.012, -0.012)), add(mix(foot, head, 0.80), (-0.128, 0.030, -0.018))], 0.0070, 4, STEEL, ends=(False, True))
    out += block(0.158, 0.288, 1.006, 1.034, 0.396, 0.470, TYRE2, 'd')
    for k, tone in enumerate(((0xC8321F, 'paint'), INK, INK)):
        x = 0.180 + 0.043*k
        out += cord([(x, 1.028, 0.436), (x, 1.080, 0.390), (x, 1.128, 0.272 - 0.010*k)], 0.0068, 4, BRIGHT)
        out += turned((x, 1.124, 0.278 - 0.010*k), (0.0, 0.50, -0.87), ((-0.004, 0.009), (0.008, 0.019), (0.026, 0.020), (0.036, 0.011)), 6, tone)
    out += cord([(-0.215, 0.990, 0.352), (-0.215, 0.978, 0.338), (-0.214, 0.946, 0.330)], 0.0045, 3, BRASS) + turned((-0.214, 0.950, 0.330), DOWN, ((0.0, 0.010), (0.010, 0.019), (0.034, 0.019), (0.044, 0.010)), 6, (0xC08A50, 'matte'))
    return out


LAMP, TAIL, BEACON, LENS = (0xFFF0CC, 'lamp'), (0xC4261D, 'tail'), (0xFF9A1E, 'beacon'), (0x7E1A16, 'paint')
HOOP = ((0.476, 0.624, 0.640), (0.455, 1.880, 0.402), (0.449, 2.020, 0.360), (0.443, 2.082, 0.290), (0.440, 2.098, 0.195), (0.440, 2.024, -0.465), (0.440, 1.998, -0.548), (0.442, 1.935, -0.592),
        (0.447, 1.070, -0.640), (0.448, 0.992, -0.642))


def cage():
    """Two hoops rolled from one length of tube each, front mudguard to counterweight, slatted between so rain runs off and the driver can still look up."""
    out = []
    for s in (1, -1):
        out += cord([(s*x, y, z) for x, y, z in HOOP], 0.0265, 8, lambda i, k: CAGE2 if i in (1, 2, 3, 5, 6, 7) and k % 2 else CAGE)
        out += block(*sorted((s*0.428, s*0.528)), 0.620, 0.634, 0.585, 0.695, CAGE2, 'd') + block(*sorted((s*0.404, s*0.469)), 0.998, 1.012, -0.700, -0.584, CAGE2, 'd')
        for x, y, z in ((0.508, 0.634, 0.602), (0.508, 0.634, 0.678), (0.446, 0.634, 0.602), (0.446, 0.634, 0.678), (0.414, 1.012, -0.690)):
            out += turned((s*x, y, z), UP, ((0.0, 0.011), (0.009, 0.009)), 4, STEEL)
        # the grab handle on the front post, rubbed bright on the side people climb up
        worn = BRIGHT if s < 0 else CAGE
        out += cord([(s*0.470, 1.035, 0.560), (s*0.498, 1.060, 0.522), (s*0.494, 1.330, 0.470), (s*0.462, 1.355, 0.500)], 0.0115, 5, lambda i, k: worn if i == 1 else CAGE)
        # lamps: a yellow bucket on a bracket, clear of the mast so the beam goes forward
        c = (s*0.402, 1.836, 0.470)
        out += turned(c, FRONT, ((-0.034, 0.018), (-0.020, 0.044), (0.030, 0.058), (0.046, 0.058), (0.046, 0.050), (0.034, 0.047)), 8, lambda i, k: PAINT if i < 2 else CAGE2, (True, False), pi/8)
        out += turned(c, FRONT, ((0.034, 0.047), (0.043, 0.026)), 8, LAMP, (False, True), pi/8) + block(*sorted((s*0.392, s*0.452)), 1.826, 1.846, 0.412, 0.446, CAGE2, '')
        # tail lamp on the rear post
        out += block(*sorted((s*0.412, s*0.480)), 1.290, 1.384, -0.672, -0.636, CAGE2, 'f') + block(*sorted((s*0.420, s*0.472)), 1.340, 1.376, -0.680, -0.672, TAIL, 'f') + block(*sorted((s*0.420, s*0.472)), 1.298, 1.332, -0.680, -0.672, LENS, 'f')
    bar = lambda y, z, w, h, tip, key: loft([[(x, y + w*a*sin(tip) + h*b*cos(tip), z + w*a*cos(tip) - h*b*sin(tip)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for x in (-0.436, 0.436)], key)
    out += bar(2.080, 0.292, 0.020, 0.020, 0.6, CAGE) + bar(1.999, -0.545, 0.020, 0.020, -0.5, CAGE)
    for k in range(6):                                                                         # slats, tipped like a half-open blind
        z = 0.185 - 0.112*k
        out += bar(2.098 - 0.112*(0.195 - z), z, 0.026, 0.0055, 0.55, CAGE2 if k % 2 else CAGE)
    # beacon, on the lower back edge of the roof so it stays under the height of the front one
    b = (0.285, 2.016, -0.545)
    out += turned(b, UP, ((0.0, 0.040), (0.018, 0.040), (0.018, 0.033), (0.058, 0.031), (0.078, 0.022)), 10, lambda i, k: INK if i < 2 else BEACON) + turned(add(b, UP, 0.078), UP, ((0.0, 0.022), (0.007, 0.012)), 6, INK)
    return out + cord([(0.285, 2.018, -0.572), (0.350, 1.985, -0.590), (0.436, 1.930, -0.620), (0.440, 1.820, -0.628)], 0.006, 3, HOSE)


def post(plan, y0, y1, key, ends=(False, True)):
    """An upright of any (x, z) section. key is a finish or key(k) for the side from point k."""
    pick = key if callable(key) else (lambda k: key)
    s, out = 1 if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(plan, plan[1:] + plan[:1])) > 0 else -1, []
    for k, (p, q) in enumerate(zip(plan, plan[1:] + plan[:1])):
        out += panel([(p[0], y0, p[1]), (q[0], y0, q[1]), (q[0], y1, q[1]), (p[0], y1, p[1])], (s*(q[1] - p[1]), 0, -s*(q[0] - p[0])), pick(k))
    for on, y, look in ((ends[0], y0, DOWN), (ends[1], y1, UP)):
        if on:
            out += panel([(x, y, z) for x, z in plan], look, pick(-1))
    return out


def mast():
    """Fixed uprights with the rams tucked in behind them and the chains close to the edges: the middle is all window."""
    out = []
    for s in (1, -1):
        rail = [(s*x, z) for x, z in ((0.302, 0.800), (0.302, 0.940), (0.222, 0.940), (0.222, 0.926), (0.288, 0.926), (0.288, 0.814), (0.222, 0.814), (0.222, 0.800))]
        out += post(rail, 0.058, 2.060, lambda k: BRIGHT if k in (2, 3) else CAGE2 if k in (4, 5) else CAGE, (True, True))                                # bright where the rollers polish it
        # lift ram behind the upright: barrel, gland, and the bright rod up to the crosshead
        x = s*0.262
        out += rod((x, 0.140, 0.764), (x, 1.420, 0.764), 0.032, 8, CAGE2, (True, False)) + turned((x, 1.420, 0.764), UP, ((0.0, 0.032), (0.0, 0.037), (0.034, 0.037), (0.034, 0.018)), 8, PAINT, (False, False))
        out += rod((x, 1.454, 0.764), (x, 1.990, 0.764), 0.018, 6, BRIGHT)
        # leaf chain from the carriage, over its wheel, and down to an anchor on the middle tie
        c = s*0.135
        for k in range(10):
            y0, y1 = 0.560 + 0.1422*k, 0.560 + 0.1422*(k + 1)
            w = 0.0120 if k % 2 else 0.0085
            out += block(c - w, c + w, y0, y1, 0.928, 0.938, STEEL if k % 2 else GREASE, 'du')
        out += block(c - 0.010, c + 0.010, 1.075, 1.985, 0.852, 0.861, GREASE, 'du')
        out += turned((c - 0.017, 1.986, 0.895), RIGHT, ((0.0, 0.047), (0.006, 0.047), (0.009, 0.038), (0.025, 0.038), (0.028, 0.047), (0.034, 0.047)), 8, STEEL2, (True, True))
        out += block(c - 0.028, c - 0.020, 1.950, 2.040, 0.830, 0.925, CAGE2, '') + block(c + 0.020, c + 0.028, 1.950, 2.040, 0.830, 0.925, CAGE2, '')
        # tilt ram, chassis to mast, a hint of how it leans
        foot, top = (s*0.328, 0.668, 0.500), (s*0.328, 0.905, 0.815)
        out += rod(foot, mix(foot, top, 0.66), 0.029, 8, CAGE2, (False, True)) + rod(mix(foot, top, 0.66), top, 0.014, 6, BRIGHT)
        out += block(*sorted((s*0.302, s*0.352)), 0.878, 0.932, 0.800, 0.836, IRON, 'r' if s < 0 else 'l') + block(*sorted((s*0.300, s*0.356)), 0.622, 0.698, 0.472, 0.512, IRON, 'd')
        for p in (foot, top):
            out += rod((s*0.350, p[1], p[2]), (s*0.364, p[1], p[2]), 0.013, 6, STEEL, (False, True))
    for y0, y1 in ((0.080, 0.150), (1.010, 1.078), (1.996, 2.056)):
        out += block(-0.290, 0.290, y0, y1, 0.800, 0.828, CAGE2, 'lr')
    return out + block(-0.286, 0.286, 1.988, 2.024, 0.744, 0.798, CAGE, 'd')


def plumbing():
    """Valve block on the front of the bulkhead, four hoses, a weep of oil under the oldest."""
    out = block(-0.090, 0.110, 0.640, 0.740, 0.520, 0.566, IRON2, 'b')
    for k, x in enumerate((-0.062, -0.012, 0.038, 0.088)):
        out += turned((x, 0.740, 0.543), UP, ((0.0, 0.013), (0.018, 0.013), (0.022, 0.009)), 6, BRASS)
    runs = (((-0.062, 0.760, 0.543), (-0.090, 0.900, 0.560), (-0.190, 1.000, 0.660), (-0.236, 1.045, 0.778)), ((0.088, 0.760, 0.543), (0.110, 0.880, 0.560), (0.200, 0.990, 0.660), (0.236, 1.045, 0.778)),
            ((-0.012, 0.760, 0.543), (-0.050, 0.855, 0.575), (-0.190, 0.845, 0.602), (-0.300, 0.735, 0.588)), ((0.038, 0.760, 0.543), (0.080, 0.840, 0.590), (0.200, 0.825, 0.606), (0.300, 0.735, 0.588)))
    for line in runs:
        out += cord(line, 0.0095, 5, HOSE) + turned(line[-1], sub(line[-1], line[-2]), ((-0.016, 0.0125), (0.008, 0.0125)), 6, BRASS, (True, True))
    return out + panel([(0.018, 0.638, 0.5225), (0.060, 0.638, 0.5225), (0.052, 0.560, 0.5225), (0.034, 0.440, 0.5225), (0.022, 0.560, 0.5225)], FRONT, GREASE)


VINYL, VINYL2, PIPING, TAPE = (0x7F2B2E, 'paint'), (0x642024, 'paint'), (0xE9DDBF, 'matte'), (0xAEB6B8, 'metal')
GLAZE, GLAZE2, SLIP, CLAY, CORK = (0x1F6D67, 'auto'), (0x18544F, 'auto'), (0xF1E7CF, 'auto'), (0xD9B48C, 'matte'), (0xB98A54, 'matte')


def seat():
    """Pleated oxblood vinyl with cream piping. A low wrap-round back: it holds the hips and leaves room behind for whatever is on them."""
    out = block(-0.205, 0.205, 0.745, 0.772, -0.385, -0.010, INK, 'd')
    # cushion: seams at 50 and 150, padding between them, bolsters outside, and a front edge that rolls over
    across = ((-0.245, 0.800), (-0.214, 0.846), (-0.166, 0.840), (-0.150, 0.824), (-0.100, 0.836), (-0.050, 0.824), (0.0, 0.836), (0.050, 0.824), (0.100, 0.836), (0.150, 0.824), (0.166, 0.840), (0.214, 0.846), (0.245, 0.800))
    along = ((-0.392, 0.0), (-0.250, -0.007), (-0.085, 0.0), (-0.020, -0.012), (0.012, -0.042))
    rows = [[(x, y + drop, z) for x, y in across] for z, drop in along]
    out += sheet(rows, UP, lambda i, k: VINYL2 if k in (0, 2, 9, 11) else VINYL)
    out += panel(rows[-1] + [(0.245, 0.768, 0.012), (-0.245, 0.768, 0.012)], FRONT, VINYL2)
    for k, s in ((0, -1), (-1, 1)):
        out += panel([r[k] for r in rows] + [(s*0.245, 0.768, 0.012), (s*0.245, 0.768, -0.392)], (s, 0, 0), VINYL2)
    edge = [add(r[1], (-0.006, 0.0, 0.0)) for r in rows] + [add(rows[-1][k], (0, 0.001, 0.003)) for k in (4, 8)] + [add(r[-2], (0.006, 0.0, 0.0)) for r in reversed(rows)]
    out += cord(edge, 0.0052, 4, PIPING)
    # one honest repair
    p = lambda u, v: add(mix(mix(rows[1][8], rows[1][9], u), mix(rows[2][8], rows[2][9], u), v), UP, 0.0022)
    out += panel([p(0.05, 0.30), p(0.98, 0.42), p(0.98, 0.62), p(0.05, 0.50)], UP, TAPE) + panel([add(p(0.30, 0.16), UP, 0.0012), add(p(0.72, 0.16), UP, 0.0012), add(p(0.62, 0.80), UP, 0.0012), add(p(0.20, 0.80), UP, 0.0012)], UP, TAPE)
    # back: (x, z), the way in towards the hips, and how much lower the top is there
    half = ((0.268, -0.190, -1.0, 0.05, 0.085), (0.262, -0.262, -0.97, 0.25, 0.060), (0.222, -0.322, -0.72, 0.69, 0.028), (0.140, -0.356, -0.30, 0.95, 0.008), (0.050, -0.370, -0.08, 1.0, 0.0))
    plan = list(half) + [(-x, z, -u, v, low) for x, z, u, v, low in reversed(half)]
    skin = ((0.000, 0.815, 0.0), (0.016, 0.895, 0.35), (0.004, 0.990, 0.9), (-0.020, 1.032, 1.0), (-0.044, 1.004, 0.9), (-0.046, 0.800, 0.0))
    walls = [[(x + u*d, y - low*f, z + v*d) for d, y, f in skin] for x, z, u, v, low in plan]
    for i, (p0, p1) in enumerate(zip(walls, walls[1:])):
        c = add(middle(p0 + p1), (0, 0, 0))
        for k in range(5):
            quad = [p0[k], p0[k + 1], p1[k + 1], p1[k]]
            out += panel(quad, sub(middle(quad), c), VINYL2 if k > 2 or i in (1, 7) else VINYL)
    for w, s in ((walls[0], 1), (walls[-1], -1)):
        out += panel(w, FRONT, VINYL2)
    return out + cord([add(w[3], (0.0, 0.002, 0.0)) for w in walls], 0.0052, 4, PIPING)


def teapot(at):
    """It has been round the quay more often than the truck has. Spout to the left, handle to the right, chipped where you would expect."""
    out = turned(at, UP, ((0.0, 0.098), (0.013, 0.103), (0.020, 0.090), (0.018, 0.060)), 8, CORK, (False, False))
    b = add(at, UP, 0.014)
    out += turned(b, UP, ((0.0, 0.056), (0.008, 0.062), (0.034, 0.087), (0.064, 0.094), (0.082, 0.088), (0.108, 0.060), (0.114, 0.050)), 12,
                  lambda i, k: CLAY if (i == 0 and k in (3, 4)) else SLIP if i == 3 else GLAZE2 if i == 0 else GLAZE, (False, False))
    out += turned(add(b, UP, 0.112), UP, ((0.0, 0.056), (0.007, 0.055), (0.020, 0.036), (0.025, 0.012), (0.033, 0.017), (0.045, 0.014), (0.050, 0.005)), 8,
                  lambda i, k: CLAY if (i == 0 and k in (4, 5)) or (i == 1 and k == 5) else SLIP if i in (3, 4, 5) else GLAZE)
    spout = [add(b, v) for v in ((-0.070, 0.038, 0.0), (-0.108, 0.052, 0.0), (-0.130, 0.082, 0.0), (-0.146, 0.112, 0.0), (-0.160, 0.122, 0.0))]
    out += cord(spout, (0.030, 0.022, 0.0155, 0.0125, 0.0115), 7, lambda i, k: CLAY if i == 3 and k in (1, 2, 3) else GLAZE)
    handle = [add(b, v) for v in ((0.072, 0.092, 0.0), (0.112, 0.106, 0.0), (0.140, 0.088, 0.0), (0.140, 0.056, 0.0), (0.116, 0.032, 0.0), (0.078, 0.028, 0.0))]
    return out + cord(handle, 0.0095, 6, GLAZE)


POT = (-0.235, 1.000, -0.800)


def forklift_near(a):
    a.asset(TRUCK, 0)
    send(a, casting() + pudding() + middle_deck() + dash() + cage() + mast() + plumbing() + seat() + teapot(POT))
    for name, s in (('wheelR', 1), ('wheelL', -1)):
        a.part(name, (s*FRONT_AXLE[0], FRONT_AXLE[1], FRONT_AXLE[2]))
        send(a, front_wheel(s))
    a.part('wheelT', TAIL_AXLE)
    send(a, tail_wheel())
    a.part('forks', FORK)
    send(a, forks())
    a.part('steer', STEER)
    send(a, steer())


# ----------------------------------------------------------------------------
# lotbin: an insulated tub of whiting, with room underneath for somebody who ought not to be there
# ----------------------------------------------------------------------------
BLUE, BLUE2, BLUE3 = (0x2D6C9B, 'paint'), (0x255A83, 'paint'), (0x4384AE, 'paint')
GRIME, GRIME2, LINER, LINER2, LINER3 = (0x39443F, 'matte'), (0x4B564B, 'matte'), (0xEEE5CC, 'paint'), (0xDDD2B4, 'paint'), (0xC9BD9E, 'paint')
PAPER, PAPER2, BOARD, GALV, DARK = (0xF3EBD3, 'matte'), (0xDCCFAD, 'matte'), (0xE7E2D2, 'paint'), (0x8E9A9C, 'metal'), (0x10161A, 'matte')
HOLE, LIP, LID_HINGE, TRAY_PIVOT = (-0.405, 0.215, 0.4845), 0.856, (0.0, 0.856, -0.500), (0.0, 0.668, 0.0)
R7 = sqrt(0.5)


def outline(y, hx, hz, r, notch=0.0):
    """Tub in plan at one height, from the +X side round by the front (+Z). notch lets the strap lie inside the width of the lip."""
    def corner(sx, sz, order):
        pts = [(sx*hx, sz*(hz - r)), (sx*(hx - r + r*R7), sz*(hz - r + r*R7)), (sx*(hx - r), sz*hz)]
        return pts if order else pts[::-1]
    side = lambda s: [(s*(hx - (notch if abs(z) < 0.06 else 0.0)), s*z) for z in (-0.078, -0.050, 0.050, 0.078)]
    plan = side(1) + corner(1, 1, True) + [(x, hz) for x in (0.200, -0.160, -0.360, -0.450)] + corner(-1, 1, False) + side(-1) + corner(-1, -1, True) + [(x, -hz) for x in (-0.200, 0.200)] + corner(1, -1, False)
    return [(x, y if not isinstance(y, (tuple, list)) else y[k], z) for k, (x, z) in enumerate(plan)]


# where the quay has got to, all the way round. It climbs round the drain (points 9 and 10) and at the corners the forks clip
TIDE = (0.205, 0.232, 0.198, 0.224, 0.268, 0.300, 0.246, 0.212, 0.238, 0.292, 0.292, 0.252, 0.286, 0.262, 0.210, 0.236, 0.204, 0.228, 0.282, 0.318, 0.274, 0.226, 0.246, 0.290, 0.322, 0.258)


def tub():
    rows = [outline(0.119, 0.588, 0.468, 0.085), outline(0.146, 0.604, 0.4840, 0.095), outline(TIDE, 0.6045, 0.4850, 0.096), outline(0.596, 0.606, 0.486, 0.097), outline(0.608, 0.597, 0.477, 0.090),
            outline(0.636, 0.597, 0.477, 0.090), outline(0.648, 0.606, 0.486, 0.097), outline(0.772, 0.606, 0.486, 0.097), outline(0.794, 0.620, 0.500, 0.108, 0.009), outline(0.848, 0.620, 0.500, 0.108, 0.009),
            outline(LIP, 0.613, 0.493, 0.103, 0.006), outline(LIP, 0.570, 0.450, 0.076), outline(0.846, 0.562, 0.442, 0.070), outline(0.200, 0.548, 0.428, 0.060), outline(0.176, 0.524, 0.404, 0.045)]
    n, corners = len(rows[0]), {4, 5, 11, 12, 18, 19, 23, 24}

    def tone(i, k):
        if i < 2:
            return GRIME if i == 0 or (k*7) % 3 else GRIME2
        if i in (3, 4, 5):
            return BLUE2
        if i > 9:
            return LINER if i in (10, 11) else (LINER2 if (k*5) % 4 else LINER3) if i == 12 else LINER3
        return BLUE3 if (k in corners and i in (2, 8, 9)) or (i == 9 and k % 4 == 1) else BLUE2 if (k in corners and i == 6) or i == 7 else BLUE
    out = []
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            j = (k + 1) % n
            if k == 9 and i in (1, 12):                                                        # the facets the drain goes through, dealt with below
                continue
            m = middle((p[k], p[j], q[j], q[k]))
            grow = sqrt(q[k][0]**2 + q[k][2]**2) - sqrt(p[k][0]**2 + p[k][2]**2)
            flip = -1 if i > 9 else 1                                                          # past the lip everything looks inwards
            look = (m[0]*flip, 0.8 if i > 8 else (-0.8 if grow > 0.004 else 0.8 if grow < -0.004 else 0.0), m[2]*flip)
            out += panel([p[k], p[j], q[j], q[k]], look, tone(i, k))
    out += panel(rows[-1], UP, LINER3) + panel(rows[0], DOWN, GRIME)
    # a real hole through a real wall: both skins cut, a moulded boss outside, and the bore between them
    for low, high, r, look, key in ((rows[1], rows[2], 0.030, FRONT, GRIME), (rows[13], rows[12], 0.013, REAR, LINER2)):
        (x1, y0, z0), (_, y1, z1), x0 = low[9], high[9], low[10][0]
        at = lambda x, y: (x, y, z0 + (z1 - z0)*(y - y0)/(y1 - y0))
        rim = [at(HOLE[0] + r*cos(tau*(k + 0.5)/8), HOLE[1] + r*sin(tau*(k + 0.5)/8)) for k in range(8)]
        box = [at(x1, y0), at(x1, y1), at(x0, y1), at(x0, y0)]                                 # +X low, then round
        for c, k in ((1, 0), (2, 2), (3, 4), (0, 6)):
            for tri in ((rim[k], rim[k + 1], box[c]), (rim[k + 1], rim[(k + 2) % 8], box[c]), (rim[(k + 2) % 8], box[c], box[(c + 1) % 4])):
                out += panel(tri, look, key)
    out += turned(HOLE, FRONT, ((0.0, 0.0300), (0.007, 0.0275), (0.007, 0.0140), (-0.0562, 0.0130)), 8, lambda i, k: DARK if i == 2 else BLUE2, (False, False), pi/8)
    # runners. Two clear channels between them, 0.23 wide and 0.119 high, open at both ends
    for x0, x1 in ((0.415, 0.586), (-0.185, 0.185), (-0.586, -0.415)):
        foot = [[(x0 + g, y, -0.462 + g), (x1 - g, y, -0.462 + g), (x1 - g, y, 0.462 - g), (x0 + g, y, 0.462 - g)] for y, g in ((0.0, 0.016), (0.018, 0.0), (0.119, 0.0))]
        out += loft(foot, lambda i, k: GRIME2 if i else GRIME, (True, False))
    return out


def fittings():
    """Hinge lugs, strap eyes, the lot ticket under its two pins, and a painted board for the boat's name."""
    out = []
    for s in (-1, 1):
        out += block(s*0.330 - 0.045, s*0.330 + 0.045, 0.806, 0.846, -0.5035, -0.498, GALV, 'f') + rod((s*0.330 - 0.028, 0.853, -0.496), (s*0.330 + 0.028, 0.853, -0.496), 0.0075, 6, STEEL, (True, True))
        out += block(*sorted((s*0.604, s*0.609)), 0.372, 0.436, -0.040, 0.040, GALV, 'r' if s < 0 else 'l')
        out += cord([(s*0.606, 0.420, -0.030), (s*0.6145, 0.420, -0.027), (s*0.6145, 0.420, 0.027), (s*0.606, 0.420, 0.030)], 0.0050, 5, STEEL)
    z = 0.4865
    out += block(-0.360, 0.360, 0.660, 0.760, z - 0.004, z + 0.004, BOARD, 'b')                # name board: face at z 0.4905
    ticket = [(-0.215, 0.372), (0.205, 0.366), (0.212, 0.560), (0.178, 0.585), (-0.210, 0.580)]                                                            # one corner lost to the weather
    out += panel([(x, y, z + 0.0035 + (0.010 if y < 0.4 else 0.0)) for x, y in ticket[:2]] + [(0.2075, 0.430, z + 0.0035), (-0.2135, 0.430, z + 0.0035)], FRONT, PAPER2)
    out += panel([(x, y, z + 0.0035) for x, y in ((-0.2135, 0.430), (0.2075, 0.430), (0.212, 0.560), (0.178, 0.585), (-0.210, 0.580))], FRONT, PAPER)
    out += panel([(0.212, 0.560, z + 0.0040), (0.178, 0.585, z + 0.0040), (0.176, 0.558, z + 0.0085)], FRONT, PAPER2)
    for x in (-0.150, 0.130):
        out += turned((x, 0.566, z + 0.003), FRONT, ((0.0, 0.008), (0.004, 0.008), (0.007, 0.004)), 6, BRASS)
    return out


LIDDING, LIDDING2, LIDDING3, WEBBING, WEBBING2, TRACER = (0xA9B3B4, 'paint'), (0x97A2A4, 'paint'), (0xBCC5C4, 'paint'), (0xF26B1D, 'matte'), (0xD2530F, 'matte'), (0xF7E9C8, 'matte')
BUNG, BUNG2, CHAIN, ANCHOR = (0xD12C22, 'paint'), (0xA31F1A, 'paint'), (0xA7B1B2, 'metal'), (-0.335, 0.215, 0.4910)


def lid():
    """Thin moulded sheet with a turned rim, a shallow pan so rain finds the edge, and a plug underneath that seats in the liner."""
    def plan(y, hx, hz, r, dip=0.0):
        """Four rounded corners, and the two low places the strap runs through."""
        half = [(hx - dip, z) for z in (-0.050, 0.050)] + [(hx, hz - r), (hx - r + r*R7, hz - r + r*R7), (hx - r, hz)]
        half += [(r - hx, hz), (r - hx - r*R7, hz - r + r*R7), (-hx, hz - r)]
        return [(x, y, z) for x, z in half + [(-x, -z) for x, z in half]]
    rows = [plan(0.858, 0.606, 0.486, 0.098, 0.002), plan(0.874, 0.611, 0.491, 0.102, 0.004), plan(0.8835, 0.603, 0.483, 0.096, 0.004), plan(0.8815, 0.586, 0.466, 0.082), plan(0.8765, 0.570, 0.450, 0.070), plan(0.8790, 0.300, 0.200, 0.060)]
    n, out = len(rows[0]), []
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            quad = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            m = middle(quad)
            out += panel(quad, (m[0], 0.0 if i == 0 else 1.0, m[2]), LIDDING2 if i in (0, 3) else LIDDING3 if i in (1, 2) else LIDDING if (k*3) % 5 else LIDDING2)
    out += panel(rows[-1], UP, LIDDING)
    under, plug, base = plan(0.858, 0.606, 0.486, 0.098, 0.002), plan(0.857, 0.556, 0.436, 0.064), plan(0.836, 0.548, 0.428, 0.060)
    for p, q, key in ((under, plug, LIDDING2), (plug, base, LINER2)):
        for k in range(n):
            m = middle((p[k], p[(k + 1) % n]))
            out += panel([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], (0.4*m[0], -0.5 if key == LIDDING2 else -0.05, 0.4*m[2]), key)
    out += panel(base, DOWN, LINER2)
    for s in (-1, 1):                                                                          # straps of the two hinges, and a lifting lip at the front
        out += block(s*0.330 - 0.036, s*0.330 + 0.036, 0.8755, 0.8875, -0.492, -0.418, GALV, 'd')
        out += block(s*0.330 - 0.020, s*0.330 + 0.020, 0.853, 0.8875, -0.497, -0.492, GALV, 'f')
    return out + block(-0.120, 0.120, 0.864, 0.874, 0.488, 0.4995, LIDDING3, 'b')


def strap():
    """One orange ratchet strap, tight over the lid from eye to eye, with the tail tucked and trying to escape."""
    line = [(0.6150, 0.446), (0.6145, 0.560), (0.6140, 0.790), (0.6148, 0.846), (0.6135, 0.876), (0.6010, 0.8885), (0.5700, 0.8875), (0.2950, 0.8850)]
    line2 = [(0.0950, 0.8850), (-0.2500, 0.8840), (-0.5700, 0.8875), (-0.6010, 0.8885), (-0.6135, 0.876), (-0.6148, 0.846), (-0.6140, 0.790), (-0.6145, 0.560), (-0.6150, 0.446)]
    out = []
    for run in (line, line2):
        faces = []
        for i, p in enumerate(run):
            a, b = run[max(i - 1, 0)], run[min(i + 1, len(run) - 1)]
            d = unit((b[0] - a[0], b[1] - a[1], 0.0))
            faces.append((p, (d[1], -d[0], 0.0)))                                              # a point, and which way is out of the tub there
        edge = lambda i, w, h: (faces[i][0][0] + faces[i][1][0]*h, faces[i][0][1] + faces[i][1][1]*h, w)
        for i in range(len(run) - 1):
            look = add(faces[i][1], faces[i + 1][1])
            out += panel([edge(i, -0.034, 0.0022), edge(i, 0.034, 0.0022), edge(i + 1, 0.034, 0.0022), edge(i + 1, -0.034, 0.0022)], look, WEBBING)
            for w in (-0.034, 0.034):
                out += panel([edge(i, w, -0.0022), edge(i, w, 0.0022), edge(i + 1, w, 0.0022), edge(i + 1, w, -0.0022)], (0, 0, w), WEBBING2)
            for w in (-0.020, 0.014):
                out += panel([edge(i, w, 0.0036), edge(i, w + 0.006, 0.0036), edge(i + 1, w + 0.006, 0.0036), edge(i + 1, w, 0.0036)], look, TRACER)
    # hooks into the eyes on the tub's sides
    for s in (-1, 1):
        out += block(*sorted((s*0.6105, s*0.6195)), 0.436, 0.462, -0.038, 0.038, STEEL2, '')
        for z in (-0.018, 0.018):
            out += cord([(s*0.6165, 0.438, z), (s*0.6190, 0.414, z), (s*0.6130, 0.404, z), (s*0.6075, 0.414, z)], 0.0038, 4, STEEL)
    return out + ratchet((0.195, 0.8845, 0.0))


def ratchet(at):
    """Two cheeks, a toothed wheel each side of the spool, a sprung handle folded flat, and a bow to lift it by."""
    x, y, z = at
    out = []
    side = [(-0.098, 0.002), (0.098, 0.002), (0.102, 0.012), (0.044, 0.030), (0.018, 0.040), (-0.024, 0.040), (-0.096, 0.016)]
    for s in (-1, 1):
        z0, z1 = sorted((s*0.037, s*0.0415))
        for face, way in ((z0, REAR), (z1, FRONT)):
            out += panel([(x + u, y + v, face) for u, v in side], way, STEEL)
        for (u0, v0), (u1, v1) in zip(side, side[1:] + side[:1]):
            out += panel([(x + u0, y + v0, z0), (x + u1, y + v1, z0), (x + u1, y + v1, z1), (x + u0, y + v0, z1)], (v1 - v0, u0 - u1, 0.0), BRIGHT if v0 > 0.02 and v1 > 0.02 else STEEL)
        teeth = [(x + (0.024 if k % 2 else 0.018)*cos(tau*k/16), y + 0.026 + (0.024 if k % 2 else 0.018)*sin(tau*k/16)) for k in range(16)]
        out += panel([(u, v, s*0.0455) for u, v in teeth], (0, 0, s), STEEL2)
    out += rod((x, y + 0.026, -0.037), (x, y + 0.026, 0.037), 0.0145, 8, lambda i, k: WEBBING if k % 2 else WEBBING2)
    out += rod((x + 0.086, y + 0.010, -0.050), (x + 0.086, y + 0.010, 0.050), 0.0055, 6, STEEL, (True, True)) + rod((x - 0.084, y + 0.010, -0.050), (x - 0.084, y + 0.010, 0.050), 0.0055, 6, STEEL, (True, True))
    grip = [(-0.030, 0.043), (-0.085, 0.036), (-0.122, 0.024)]
    loops = [[(x + u, y + v, -w), (x + u, y + v, w), (x + u, y + v - 0.009, w), (x + u, y + v - 0.009, -w)] for (u, v), w in zip(grip, (0.034, 0.034, 0.028))]
    out += loft(loops, lambda i, k: INK if i else STEEL2, (True, True))
    tail = [(-0.010, 0.0405), (0.040, 0.043), (0.092, 0.030), (0.130, 0.013), (0.176, 0.018), (0.212, 0.010)]
    for (u0, v0), (u1, v1) in zip(tail, tail[1:]):
        out += panel([(x + u0, y + v0, -0.030), (x + u0, y + v0, 0.030), (x + u1, y + v1, 0.034), (x + u1, y + v1, -0.026)], UP, WEBBING)
    return out


def bung():
    """Red rubber bung, in the hole at rest, with four links running to a staple. The staple itself is on the tub and stays there."""
    out = turned(HOLE, FRONT, ((-0.030, 0.0095), (-0.026, 0.0122), (0.0075, 0.0136)), 8, BUNG2, (True, False), pi/8)
    out += turned(HOLE, FRONT, ((0.0075, 0.0136), (0.0078, 0.0270), (0.0130, 0.0285), (0.0190, 0.0250), (0.0215, 0.0120), (0.0300, 0.0085)), 10, lambda i, k: BUNG2 if i == 0 else BUNG, (False, True))
    x, y, z = HOLE
    out += cord([(x, y, z + 0.028), (x + 0.010, y, z + 0.036), (x + 0.020, y, z + 0.030), (x + 0.010, y, z + 0.022)], 0.0024, 4, STEEL, True)
    link0, link1 = (x + 0.020, y - 0.001, z + 0.029), (ANCHOR[0], ANCHOR[1], ANCHOR[2] + 0.006)
    for k in range(4):                                                                         # a very short chain, sagging as much as it can
        a, b = mix(link0, link1, (k - 0.16)/4), mix(link0, link1, (k + 1.16)/4)
        sag = lambda t: -0.016*4*t*(1 - t)
        a, b = add(a, UP, sag(min(max(k/4, 0), 1))), add(b, UP, sag((k + 1)/4))
        d = unit(sub(b, a))
        w = unit(cross(d, FRONT)) if k % 2 else unit(cross(cross(d, FRONT), d))
        hoop = [a, add(mix(a, b, 0.25), w, 0.0052), add(mix(a, b, 0.75), w, 0.0052), b, add(mix(a, b, 0.75), w, -0.0052), add(mix(a, b, 0.25), w, -0.0052)]
        out += cord(hoop, 0.0021, 3, CHAIN, True, flat=unit(cross(d, w)))
    return out


def staple():
    c = ANCHOR
    out = turned((c[0], c[1], c[2] - 0.006), FRONT, ((0.0, 0.0130), (0.0045, 0.0125), (0.0060, 0.0080)), 8, STEEL2)
    return out + cord([(c[0], c[1] - 0.008, c[2]), (c[0], c[1] - 0.006, c[2] + 0.010), (c[0], c[1] + 0.006, c[2] + 0.010), (c[0], c[1] + 0.008, c[2])], 0.0024, 4, STEEL)


ICE, ICE2, ICE3, FLAKE, TRAY, TRAY2 = (0xDCEBEE, 'matte'), (0xC3DBE1, 'matte'), (0xEFF7F6, 'matte'), (0xF7FCFB, 'metal'), (0xB9C4C2, 'paint'), (0x9EAAA9, 'paint')
BACK, FLANK, BELLY, FIN, SPOT, EYE, PUPIL = (0x7E8A83, 'metal'), (0xC4CDCB, 'metal'), (0xEDEFE8, 'paint'), (0xA9A892, 'matte'), (0x2A2E2E, 'matte'), (0xE9D79A, 'metal'), (0x0C1114, 'window')


def whiting(at, yaw, k, tip=0.0, bend=0.0):
    """One fish on its side, nose along its own +X before the turn: pointed snout, big glassy eye, three fins on the back, two below, the dark spot at the gill."""
    # along the body: x, half depth, half thickness, and how far the middle line rides up the back
    form = ((0.205, 0.006, 0.004, -0.004), (0.176, 0.021, 0.014, -0.002), (0.128, 0.034, 0.021, 0.0), (0.040, 0.041, 0.023, 0.0), (-0.060, 0.028, 0.015, 0.003), (-0.140, 0.012, 0.007, 0.004), (-0.168, 0.010, 0.004, 0.004))
    c, s, ct, st = cos(yaw), sin(yaw), cos(tip), sin(tip)

    def put(x, y, z):
        """Fish space: x to the nose, y up off the ice, z towards the back."""
        z += bend*(x*x - 0.012)
        x, y, z = k*x, k*(y*ct - z*st), k*(y*st + z*ct)
        return (at[0] + x*c + z*s, at[1] + y, at[2] - x*s + z*c)
    loops = [[put(x, t*y, m + h*z) for y, z in ((0.0, 1.0), (0.82, 0.55), (1.0, -0.10), (0.55, -0.82), (0.0, -1.0), (-0.9, 0.0))] for x, h, t, m in form]
    out = loft(loops, lambda i, q: BACK if q in (0, 5) else FLANK if q == 1 else BELLY, (True, False))
    fan = lambda pts, key: panel([put(*p) for p in pts], sub(put(0, 1, 0), put(0, 0, 0)), key)
    out += fan([(-0.160, 0.0, 0.013), (-0.215, 0.002, 0.040), (-0.202, 0.0, 0.004), (-0.216, 0.002, -0.032), (-0.160, 0.0, -0.006)], FIN)
    for x0, x1, h, m in ((0.075, 0.020, 0.030, 0.036), (0.008, -0.060, 0.022, 0.032), (-0.068, -0.125, 0.018, 0.018)):
        out += fan([(x0, 0.004, m), (x0 - 0.018, 0.005, m + h), (x1, 0.004, m - 0.010)], FIN)
    for x0, x1, h, m in ((0.045, -0.050, 0.020, -0.038), (-0.058, -0.120, 0.014, -0.017)):
        out += fan([(x0, 0.004, m), (x0 - 0.026, 0.004, m - h), (x1, 0.004, m + 0.012)], FIN)
    out += fan([(0.098, 0.0208, 0.012), (0.070, 0.0206, 0.018), (0.052, 0.0232, 0.004), (0.090, 0.0226, 0.002)], SPOT)
    eye = lambda r, h: [(0.1555 + r*cos(tau*n/6), h, 0.0055 + r*sin(tau*n/6)) for n in range(6)]
    return out + fan(eye(0.0088, 0.0180), EYE) + fan(eye(0.0052, 0.0194), PUPIL)


# x, height, z, yaw, size, roll, bend. Two ranks, tails to the middle, laid by somebody quick
SHOAL = ((-0.262, 0.7965, -0.318, pi + 0.10, 0.94, 0.10, 0.5), (-0.285, 0.8000, -0.166, pi - 0.06, 1.00, -0.08, -0.4), (-0.248, 0.7960, -0.012, pi + 0.05, 0.90, 0.12, 0.7), (-0.280, 0.8000, 0.142, pi - 0.12, 0.98, 0.05, -0.6),
         (-0.250, 0.7970, 0.300, pi + 0.07, 0.93, -0.10, 0.3), (0.268, 0.7975, -0.262, -0.09, 0.98, 0.06, 0.6), (0.246, 0.8000, -0.096, 0.07, 0.92, -0.12, -0.5), (0.282, 0.7965, 0.076, -0.04, 1.00, 0.10, 0.4),
         (0.252, 0.8000, 0.248, 0.13, 0.95, -0.05, -0.7))


def tray():
    """Lift-out tray: its rim sits just inside the liner, its underside is the ceiling for anybody hiding below."""
    def plan(y, hx, hz, c):
        return [(x, y, z) for x, z in ((hx, c - hz), (hx, hz - c), (hx - c, hz), (c - hx, hz), (-hx, hz - c), (-hx, c - hz), (c - hx, -hz), (hx - c, -hz))]
    base, rim, inner, well = plan(0.668, 0.532, 0.412, 0.050), plan(0.830, 0.556, 0.436, 0.062), plan(0.830, 0.538, 0.418, 0.054), plan(0.776, 0.531, 0.411, 0.050)
    out = panel(base, DOWN, TRAY2)
    for p, q, flip, up, key in ((base, rim, 1, 0.0, TRAY), (rim, inner, 0, 1.0, TRAY), (inner, well, -1, 0.2, TRAY2)):
        for k in range(8):
            m = middle((p[k], p[(k + 1) % 8]))
            out += panel([p[k], p[(k + 1) % 8], q[(k + 1) % 8], q[k]], (flip*m[0], up, flip*m[2]), key)
    # a bed of flake ice, then loose bright chips where the fish leave room
    heave = lambda i, j: 0.7805 + 0.0065*sin(2.3*i + 1.7*j) + 0.0050*cos(3.1*i - 2.2*j)
    bed = [[(-0.534 + 1.068*i/6, heave(i, j), -0.414 + 0.828*j/5) for i in range(7)] for j in range(6)]
    out += sheet(bed, UP, lambda i, k: (ICE, ICE2, ICE, ICE3)[(i*3 + k*5) % 4])
    for n in range(24):
        x, z, r = 0.505*sin(2.399*n + 0.4)*(0.35 + 0.65*((n*7) % 12)/11), 0.385*cos(3.883*n), 0.013 + 0.004*(n % 4)
        t, y = 1.7*n, 0.782 + 0.003*(n % 3)
        foot = [(x + r*cos(t + tau*k/4)*(1.4 if k % 2 else 0.8), y - 0.006, z + r*sin(t + tau*k/4)*(1.4 if k % 2 else 0.8)) for k in range(4)]
        tip = (x + 0.4*r*cos(t), y + 0.9*r, z + 0.4*r*sin(t))
        for k in range(4):
            m = middle((foot[k], foot[(k + 1) % 4]))
            out += panel([foot[k], foot[(k + 1) % 4], tip], (m[0] - x, 0.02, m[2] - z), FLAKE if (n + k) % 3 == 0 else ICE3 if k % 2 else ICE2)
    for x, y, z, yaw, k, tip, bend in SHOAL:
        out += whiting((x, y, z), yaw, k, tip, bend)
    return out


def lotbin_near(a):
    a.asset(TUB, 0)
    send(a, tub() + fittings() + staple())
    a.part('lid', LID_HINGE)
    send(a, lid())
    a.part('strap', (0.0, LIP, 0.0))
    send(a, strap())
    a.part('fish', TRAY_PIVOT)
    send(a, tray())
    a.part('bung', HOLE)
    send(a, bung())


# ----------------------------------------------------------------------------
# further away: same parts, same pivots, same outline, far fewer facets
# ----------------------------------------------------------------------------
def plain_wheel(c, r, w, n, s, both=False):
    out = turned(add(c, (s, 0, 0), -w/2), (s, 0, 0), ((0.0, r), (w, r)), n, lambda i, k: TYRE2 if k % 2 else TYRE, (not both, False), -pi/2)
    for t in ((1, -1) if both else (1,)):
        d = (s*t, 0, 0)
        out += turned(add(c, d, w/2), d, ((0.0, r), (0.0, 0.64*r)), n, TYRE, (False, False), -pi/2) + panel(ring(add(c, d, w/2 - 0.006), d, 0.65*r, n, -pi/2), d, PAINT)
    return out


def forklift_far(a):
    a.asset(TRUCK, 1)
    lines = [hull(0.505, 0.020), hull(0.625), hull(0.925), hull(1.000, 0.070)]
    out = panel(lines[-1], UP, PAINT) + panel([l[0] for l in lines] + [l[-1] for l in reversed(lines)], FRONT, PAINT)
    for p, q in zip(lines, lines[1:]):
        for k in range(9):
            m = middle((p[k], p[k + 1], q[k + 1], q[k]))
            out += panel([p[k], p[k + 1], q[k + 1], q[k]], (m[0], 0.3, m[2] + 0.60), PAINT)
    out += wrap([[(s, 0.530), (s + 0.092, 0.530), (s + 0.154, 0.617), (s + 0.062, 0.617)] for s in (-0.800 + 0.250*k for k in range(7))], 0.006, STRIPE)
    # fender, skirts and tunnel
    half = ((0.493, -0.690, 1.0, 0.0), (0.487, -0.860, 0.98, -0.17), (0.410, -1.022, 0.52, -0.85), (0.200, -1.058, 0.0, -1.0))
    line = list(half) + [(-x, z, -u, v) for x, z, u, v in reversed(half)]
    out += loft([[(x + u*0.062*t, y, z + v*0.062*t) for t, y in ((0.0, 0.503), (0.8, 0.488), (1.0, 0.420), (0.8, 0.352), (0.0, 0.336))] for x, z, u, v in line], lambda i, k: None if k > 2 else TYRE2 if k == 0 else TYRE, (True, True))
    for s in (1, -1):
        out += post([(s*x, z) for x, z in ((0.522, -0.420), (0.522, -0.780), (0.440, -1.010), (0.318, -1.038), (0.318, -0.420))], 0.128, 0.505, lambda k: INK if k == 3 else PAINT, (True, False))
    out += panel([(x, 0.505, z) for x, z in ((-0.400, -1.060), (0.400, -1.060), (0.400, -0.420), (-0.400, -0.420))], DOWN, INK)
    out += panel([(x, y, -0.500) for x, y in ((-0.318, 0.128), (0.318, 0.128), (0.318, 0.505), (-0.318, 0.505))], REAR, INK)
    # deck
    out += block(-0.300, 0.300, 0.130, 0.405, -0.500, 0.800, SHADE, 'ub') + block(-0.500, 0.500, 0.405, 0.745, -0.420, -0.035, PAINT, 'bd')
    for s in (-1, 1):
        out += panel([(s*0.506, y, z) for y, z in ((0.500, -0.355), (0.500, -0.115), (0.696, -0.115), (0.696, -0.355))], (s, 0, 0), AMBER)
    out += block(0.300, SILL, 0.165, 0.405, -0.420, 0.275, PAINT, 'lbu') + block(-SILL, -0.300, 0.165, 0.405, -0.420, 0.015, PAINT, 'rbu')
    out += block(-0.543, 0.543, 0.400, 0.430, -0.035, 0.275, PAINT, 'bu') + panel([(x, 0.430, z) for x, z in ((-0.543, -0.035), (0.543, -0.035), (0.543, 0.275), (-0.543, 0.275))], UP, STEEL2)
    out += panel([(x, 0.430, z) for x, z in ((-0.302, 0.275), (0.302, 0.275), (0.302, 0.480), (-0.302, 0.480))], UP, TYRE2) + block(-0.548, -0.300, 0.212, 0.236, 0.022, 0.256, STEEL, 'r')
    guard = [[(x, y, z) for z, y in ((0.268, 0.405), (0.330, 0.575), (0.430, 0.622), (0.715, 0.622), (0.840, 0.530), (0.866, 0.415))] for x in (0.312, 0.548)]
    guard = [piece for k in range(5) for piece in panel([guard[0][k], guard[0][k + 1], guard[1][k + 1], guard[1][k]], sub(middle((guard[0][k], guard[0][k + 1])), (0.312, 0.268, 0.571)), PAINT)]
    out += guard + mirrored(guard)
    out += prism(-0.300, 0.300, [(0.520, 0.425), (0.520, 0.985), (0.460, 1.020), (0.334, 0.956), (0.474, 0.720), (0.474, 0.425)], lambda k: PAINT if k in (-1, 0, 1, 4) else INK, (True, True), (5,))
    out += rod((0.0, 0.985, 0.372), (0.0, 1.082, 0.219), 0.036, 3, CAGE2)
    for x in (0.180, 0.223, 0.266):
        out += panel([(x - 0.008, 1.028, 0.436), (x + 0.008, 1.028, 0.436), (x + 0.017, 1.140, 0.258), (x - 0.017, 1.140, 0.258)], UP, INK)
    # cage, lamps, beacon
    for s in (1, -1):
        out += cord([(s*x, y, z) for x, y, z in (HOOP[0], HOOP[1], HOOP[3], HOOP[5], HOOP[7], HOOP[9])], 0.030, 4, CAGE, turn=pi/4)
        c = (s*0.402, 1.836, 0.470)
        out += turned(c, FRONT, ((-0.034, 0.020), (0.040, 0.058)), 6, PAINT, (True, False)) + panel(ring(add(c, FRONT, 0.040), FRONT, 0.054, 6), FRONT, LAMP)
        out += block(*sorted((s*0.412, s*0.480)), 1.290, 1.384, -0.680, -0.640, TAIL, 'f')
    for y, z, w in ((2.080, 0.292, 0.020), (1.999, -0.545, 0.020), (2.084, 0.073, 0.030), (2.059, -0.151, 0.030), (2.034, -0.375, 0.030)):
        out += panel([(x, y + 0.008, z + t) for x, t in ((-0.43, -w), (0.43, -w), (0.43, w), (-0.43, w))], UP, CAGE) + panel([(x, t, z - w) for x, t in ((-0.43, y - 0.014), (0.43, y - 0.014), (0.43, y + 0.008), (-0.43, y + 0.008))], REAR, CAGE2)
    out += turned((0.285, 2.016, -0.545), UP, ((0.0, 0.038), (0.018, 0.034), (0.085, 0.022)), 5, lambda i, k: INK if i == 0 else BEACON)
    # mast, rams, chains
    for s in (1, -1):
        out += block(*sorted((s*0.222, s*0.302)), 0.058, 2.060, 0.800, 0.940, CAGE, 'd') + block(s*0.262 - 0.026, s*0.262 + 0.026, 0.140, 1.440, 0.736, 0.800, CAGE2, 'fd')
        out += panel([(s*0.262 + t, y, 0.764) for t, y in ((-0.018, 1.440), (0.018, 1.440), (0.018, 1.990), (-0.018, 1.990))], REAR, BRIGHT)
        out += block(s*0.135 - 0.012, s*0.135 + 0.012, 0.560, 1.985, 0.928, 0.938, STEEL2, 'dulr') + rod((s*0.328, 0.668, 0.500), (s*0.328, 0.905, 0.815), 0.026, 3, CAGE2)
    for y0, y1 in ((1.010, 1.078), (1.980, 2.056)):
        out += block(-0.226, 0.226, y0, y1, 0.790, 0.828, CAGE2, 'lrd')
    # seat and teapot
    out += block(-0.245, 0.245, 0.745, 0.836, -0.392, 0.010, VINYL, 'bd')
    plan = ((0.262, -0.200, 0.95), (0.232, -0.330, 0.985), (0.110, -0.366, 1.030), (-0.110, -0.366, 1.030), (-0.232, -0.330, 0.985), (-0.262, -0.200, 0.95))
    walls = [[(x, 0.800, z), (x, t, z), (x*1.10, t - 0.010, z - 0.046), (x*1.10, 0.800, z - 0.046)] for x, z, t in plan]
    for p, q in zip(walls, walls[1:]):
        m = middle(p + q)
        for k in range(3):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            out += panel(quad, sub(middle(quad), m), PIPING if k == 1 else VINYL if k == 0 else VINYL2)
    b = add(POT, UP, 0.014)
    out += turned(b, UP, ((0.0, 0.060), (0.050, 0.094), (0.082, 0.088), (0.126, 0.040), (0.160, 0.012)), 6, lambda i, k: SLIP if i == 1 else GLAZE)
    out += cord([add(b, (-0.070, 0.040, 0.0)), add(b, (-0.160, 0.122, 0.0))], (0.028, 0.012), 3, GLAZE) + cord([add(b, v) for v in ((0.072, 0.096, 0.0), (0.140, 0.086, 0.0), (0.084, 0.030, 0.0))], 0.010, 3, GLAZE)
    send(a, out)
    for name, s in (('wheelR', 1), ('wheelL', -1)):
        c = (s*FRONT_AXLE[0], FRONT_AXLE[1], FRONT_AXLE[2])
        a.part(name, c)
        send(a, plain_wheel(c, 0.268, 0.194, 10, s))
    a.part('wheelT', TAIL_AXLE)
    send(a, plain_wheel(TAIL_AXLE, 0.227, 0.215, 8, 1, True))
    a.part('forks', FORK)
    out = []
    for s in (1, -1):
        line = (((0.975, 0.560), (1.015, 0.548), 0.057), ((0.975, 0.060), (1.015, 0.090), 0.057), ((1.030, 0.032), (1.036, 0.071), 0.057), ((1.940, 0.034), (1.940, 0.056), 0.055), ((2.054, 0.038), (2.054, 0.045), 0.028))
        out += loft([[(s*0.300 - h, p[1], p[0]), (s*0.300 + h, p[1], p[0]), (s*0.300 + h, q[1], q[0]), (s*0.300 - h, q[1], q[0])] for p, q, h in line], lambda i, k: BRIGHT if i > 1 and k == 2 else IRON, (False, True))
        out += block(*sorted((s*0.437, s*0.467)), 0.186, 1.196, 0.944, 0.974, CAGE, 'd') + panel([(s*x, y, 0.959) for x, y in ((0.176, 0.528), (0.204, 0.528), (0.204, 1.180), (0.176, 1.180))], REAR, CAGE2)
    out += block(-0.470, 0.470, 0.118, 0.186, 0.944, 0.974, CAGE) + block(-0.470, 0.470, 0.452, 0.528, 0.944, 0.974, CAGE) + block(-0.437, 0.437, 1.176, 1.211, 0.944, 0.974, CAGE, 'lr')
    send(a, out)
    a.part('steer', STEER)
    c, s = cos(LEAN), sin(LEAN)
    flat = cord([(0.150*cos(tau*k/8), 0.0, 0.150*sin(tau*k/8)) for k in range(8)], 0.014, 3, TYRE, True) + panel([(x, -0.008, z) for x, z in ((-0.142, -0.013), (0.142, -0.013), (0.142, 0.013), (-0.142, 0.013))], UP, STEEL2)
    flat += panel([(0.040*cos(tau*k/6), 0.008, 0.040*sin(tau*k/6)) for k in range(6)], UP, PAINT)
    flat += turned((-0.140, 0.008, 0.050), UP, ((0.0, 0.010), (0.044, 0.022)), 4, BRASS)
    send(a, [([(x, STEER[1] + y*c + z*s, STEER[2] - y*s + z*c) for x, y, z in pts], key) for pts, key in flat])


def cut_plan(y, hx, hz, c):
    return [(x, y, z) for x, z in ((hx, c - hz), (hx, hz - c), (hx - c, hz), (c - hx, hz), (-hx, hz - c), (-hx, c - hz), (c - hx, -hz), (hx - c, -hz))]


def skirted(rows, keys):
    """Walls between eight-cornered plans, one finish to a storey, all looking outwards."""
    out = []
    for p, q, key in zip(rows, rows[1:], keys):
        for k in range(8):
            m = middle((p[k], p[(k + 1) % 8]))
            out += panel([p[k], p[(k + 1) % 8], q[(k + 1) % 8], q[k]], (m[0], 0.0, m[2]), key)
    return out


def lotbin_far(a):
    """Every part still comes off, and it is still hollow."""
    a.asset(TUB, 1)
    out = skirted([cut_plan(0.119, 0.592, 0.472, 0.050), cut_plan(0.250, 0.605, 0.485, 0.052), cut_plan(0.600, 0.606, 0.486, 0.052), cut_plan(0.645, 0.606, 0.486, 0.052), cut_plan(0.780, 0.606, 0.486, 0.052),
                   cut_plan(0.800, 0.620, 0.500, 0.058), cut_plan(LIP, 0.618, 0.498, 0.058)], (GRIME, BLUE, BLUE2, BLUE, BLUE2, BLUE))
    top, lip, foot = cut_plan(LIP, 0.618, 0.498, 0.058), cut_plan(LIP, 0.566, 0.446, 0.042), cut_plan(0.176, 0.546, 0.426, 0.036)
    for p, q, flip, up, key in ((top, lip, 0.0, 1.0, LINER), (lip, foot, -1.0, 0.1, LINER2)):
        for k in range(8):
            m = middle((p[k], p[(k + 1) % 8]))
            out += panel([p[k], p[(k + 1) % 8], q[(k + 1) % 8], q[k]], (flip*m[0], up, flip*m[2]), key)
    out += panel(foot, UP, LINER3) + panel(cut_plan(0.119, 0.592, 0.472, 0.050), DOWN, GRIME)
    for x0, x1 in ((0.415, 0.586), (-0.185, 0.185), (-0.586, -0.415)):
        out += block(x0, x1, 0.0, 0.119, -0.462, 0.462, GRIME2, 'ud')
    out += panel([(x, y, 0.4905) for x, y in ((-0.360, 0.660), (0.360, 0.660), (0.360, 0.760), (-0.360, 0.760))], FRONT, BOARD)
    out += panel([(x, y, 0.4900) for x, y in ((-0.215, 0.368), (0.207, 0.368), (0.212, 0.560), (0.178, 0.585), (-0.210, 0.580))], FRONT, PAPER)
    out += panel(ring(add(HOLE, FRONT, 0.004), FRONT, 0.024, 6), FRONT, DARK)
    send(a, out)
    a.part('lid', LID_HINGE)
    edge, crown, pan = cut_plan(0.859, 0.610, 0.490, 0.060), cut_plan(0.8835, 0.602, 0.482, 0.056), cut_plan(0.8775, 0.570, 0.450, 0.040)
    out = skirted([edge, crown], (LIDDING2,)) + panel(pan, UP, LIDDING) + panel(edge, DOWN, LIDDING2)
    for k in range(8):
        out += panel([crown[k], crown[(k + 1) % 8], pan[(k + 1) % 8], pan[k]], UP, LIDDING3)
    send(a, out)
    a.part('strap', (0.0, LIP, 0.0))
    line, out = ((0.6165, 0.420), (0.6190, 0.850), (0.6040, 0.8900), (-0.6040, 0.8900), (-0.6190, 0.850), (-0.6165, 0.420)), []
    for (x0, y0), (x1, y1) in zip(line, line[1:]):
        out += panel([(x0, y0, -0.034), (x0, y0, 0.034), (x1, y1, 0.034), (x1, y1, -0.034)], (x0 + x1, 0.4, 0.0), WEBBING)
    out += block(0.097, 0.297, 0.888, 0.902, -0.050, 0.050, STEEL, 'd') + block(0.090, 0.168, 0.900, 0.926, -0.034, 0.034, INK, 'd')
    send(a, out)
    a.part('fish', TRAY_PIVOT)
    base, rim = cut_plan(0.668, 0.532, 0.412, 0.050), cut_plan(0.830, 0.556, 0.436, 0.062)
    out = skirted([base, rim], (TRAY,)) + panel(base, DOWN, TRAY2) + panel(cut_plan(0.783, 0.549, 0.429, 0.058), UP, ICE)
    for n in range(16):
        x, z, r = 0.48*sin(2.4*n + 0.5), 0.37*cos(3.9*n), 0.024
        out += panel([(x - r, 0.784, z - r), (x + 0.8*r, 0.784, z - 0.5*r), (x, 0.800, z + r)], UP, ICE3 if n % 2 else ICE2)
    for x, y, z, yaw, k, tip, bend in SHOAL:                                                   # four sides and a tail each
        put = lambda u, h, w: (x + k*(u*cos(yaw) + w*sin(yaw)), y + h, z + k*(w*cos(yaw) - u*sin(yaw)))
        nose, tail = put(0.205, 0.0, 0.0), put(-0.160, 0.0, 0.0)
        for w0, h0, w1, h1, key in ((0.040, 0.0, 0.014, 0.022, BACK), (0.014, 0.022, -0.020, 0.018, FLANK), (-0.020, 0.018, -0.040, 0.0, BELLY)):
            out += panel([nose, put(0.090, h0, w0), put(0.090, h1, w1)], UP, key) + panel([put(0.090, h0, w0), put(0.090, h1, w1), tail], UP, key)
        out += panel([tail, put(-0.215, 0.002, 0.038), put(-0.215, 0.002, -0.032)], UP, FIN) + panel([put(0.166, 0.017, 0.004), put(0.150, 0.020, 0.012), put(0.148, 0.021, -0.003)], UP, PUPIL)
    send(a, out)
    a.part('bung', HOLE)
    out = turned(HOLE, FRONT, ((-0.026, 0.0110), (0.0078, 0.0136), (0.0078, 0.0280), (0.0300, 0.0110)), 6, lambda i, k: BUNG2 if i < 2 else BUNG, (True, True))
    send(a, out + block(HOLE[0] + 0.012, ANCHOR[0], 0.2030, 0.2090, 0.500, 0.506, CHAIN, 'lr'))


def lotbin_dot(a):
    """Shut, strapped and somebody else's problem."""
    a.asset(TUB, 2)
    out = skirted([cut_plan(0.090, 0.596, 0.476, 0.050), cut_plan(0.250, 0.606, 0.486, 0.052), cut_plan(LIP, 0.618, 0.498, 0.056), cut_plan(0.884, 0.606, 0.486, 0.056)], (GRIME, BLUE, LIDDING2)) + panel(cut_plan(0.884, 0.606, 0.486, 0.056), UP, LIDDING) + panel(cut_plan(0.090, 0.596, 0.476, 0.050), DOWN, GRIME)
    for x0, x1 in ((0.415, 0.586), (-0.185, 0.185), (-0.586, -0.415)):
        out += block(x0, x1, 0.0, 0.119, -0.462, 0.462, GRIME2, 'udlr')
    out += panel([(-0.606, 0.892, -0.040), (0.606, 0.892, -0.040), (0.606, 0.892, 0.040), (-0.606, 0.892, 0.040)], UP, WEBBING)
    for s in (-1, 1):
        out += panel([(s*0.624, y, z) for y, z in ((0.420, -0.040), (0.420, 0.040), (0.886, 0.040), (0.886, -0.040))], (s, 0, 0), WEBBING)
    out += panel([(x, y, 0.5035) for x, y in ((-0.360, 0.655), (0.360, 0.655), (0.360, 0.765), (-0.360, 0.765))], FRONT, BOARD)
    send(a, out + panel([(x, y, 0.4990) for x, y in ((-0.215, 0.368), (0.212, 0.368), (0.212, 0.585), (-0.215, 0.585))], FRONT, PAPER))


def create(a):
    forklift_near(a)
    forklift_far(a)
    lotbin_near(a)
    lotbin_far(a)
    lotbin_dot(a)
