"""Hard Shoulder FM · group 84 · rafferty. The Aye Rights, five people who came in one stolen taxi.

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way they face. Expects two module level names, people and
portraits, holding the functions of art/Models/people.py and art/Models/portraits.py. Every colour is fixed.

  senga rafferty                 levels 0 1, the 13 parts of walker0 on walker0's pivots

HANDS     every hand is a loose fist round an axis along Z. In the rest pose that axis runs through (+-0.269, 0.757), z 0.010 to 0.086,
          with 11 mm of room either side of it. Knuckles away from the body, thumb over the front. The wrist is (+-0.283, 0.868, 0.030)
"""
from pathlib import Path
import runpy
from types import SimpleNamespace

# Both original rigs are part of this editable source pack.
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012

BRASS, SILVERY, INK, IVORY = 0xC9A24A, 0xB7C0C2, 0x1C2026, 0xEFE6D0


class Fixed:
    """The studio adapter with the live colour channels pinned to one person."""
    def __init__(self, a, tones):
        self.a, self.tones = a, tones

    def asset(self, name, lod):
        self.a.asset(name, lod)

    def part(self, name, pivot=(0, 0, 0)):
        self.a.part(name, pivot)

    def mesh(self, verts, faces, colour, material='matte', bevel=0.0):
        self.a.mesh(verts, faces, self.tones.get(colour, colour), material, bevel)

    def face(self, points, colour, material='matte'):
        self.a.face(points, self.tones.get(colour, colour), material)

    def box(self, centre, size, colour, material='matte', bevel=0.0):
        self.a.box(centre, size, self.tones.get(colour, colour), material, bevel)

    def beam(self, start, end, width, colour, material='matte', depth=None):
        self.a.beam(start, end, width, self.tones.get(colour, colour), material, depth)

    def tube(self, start, end, radius, colour, material='matte', sides=10, top=None, cap=True):
        self.a.tube(start, end, radius, self.tones.get(colour, colour), material, sides, top, cap)


def joint(a, name, s=0):
    at = dict(torso=(0, 0.91, 0), head=(0, 1.50, -0.005), thigh=(s*HIP, 0.91, 0), shin=(s*KNEE, 0.50, 0.012), shoe=(s*ANKLE, 0.13, 0),
              arm=(s*SHOULDER, 1.39, 0), forearm=(s*ELBOW, 1.10, 0.004))[name]
    a.part(name + {0: '', 1: 'R', -1: 'L'}[s], at)


def way(s, d):
    """Degrees round a body for the side s: 0 straight out to the side, 90 the front, -90 the back."""
    return d if s > 0 else 180 - d


def centre(pts):
    return tuple(sum(p[k] for p in pts)/len(pts) for k in range(3))


def solid(a, faces, key):
    """faces are (polygon, point it looks away from, finish or None for key). One mesh per finish."""
    groups = {}
    for pts, c, own in faces:
        n = (0, 0, 0)
        for p, q in zip(pts[1:], pts[2:]):
            n = people.add(n, people.cross(people.sub(p, pts[0]), people.sub(q, pts[0])))
        groups.setdefault(own or key, []).append(pts if people.dot(n, people.sub(centre(pts), c)) >= 0 else pts[::-1])
    for k, polys in groups.items():
        verts, index = [], []
        for pts in polys:
            index.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, index, *(k if isinstance(k, tuple) else (k, 'matte')))


def tube(a, line, r, n, key, ends=(True, True), flat=1.0, side=None, pick=None):
    """Bent tapering form through a line of points: fingers, rolls of hair, spectacle wire. r is a radius for each point."""
    radii, loops, e, m = r if isinstance(r, (tuple, list)) else [r]*len(line), [], side, len(line)
    for i, p in enumerate(line):
        d = people.unit(people.sub(line[min(i + 1, m - 1)], line[max(i - 1, 0)]))
        e = e or ((0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0))
        e = people.unit(people.add(e, d, -people.dot(e, d)))
        f = people.cross(d, e)
        loops.append([people.add(people.add(p, e, radii[i]*cos(tau*(k + 0.5)/n)), f, flat*radii[i]*sin(tau*(k + 0.5)/n)) for k in range(n)])
    faces = []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        faces += [([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], c, pick(i, k) if pick else None) for k in range(n)]
    for on, loop, inner in ((ends[0], loops[0], loops[1]), (ends[1], loops[-1], loops[-2])):
        if on:
            faces.append((loop, centre(inner), pick(0, 0) if pick else None))
    solid(a, faces, key)


def quilt(a, rings, n, pick, top=False, bottom=False):
    """people.stack with a colour for every facet: pick(band, facet), facet 0 beside +X and counting round by the front."""
    loops = [[(x + rx*cos(tau*(k + 0.5)/n), y, z + rz*sin(tau*(k + 0.5)/n)) for k in range(n)] for x, y, z, rx, rz in rings]
    faces = []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        faces += [([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], c, pick(i, k)) for k in range(n)]
    for on, loop, inner, i in ((bottom, loops[0], loops[1], 0), (top, loops[-1], loops[-2], len(rings) - 2)):
        if on:
            faces.append((loop, centre(inner), pick(i, 0)))
    solid(a, faces, None)


# ----------------------------------------------------------------------------
# hands, sleeves and trousers everybody shares the pattern of
# ----------------------------------------------------------------------------
def fist(a, s, lod, nails=None, fine=True):
    """Curled as if round a drumstick or the neck of a bass, all four fingers their own."""
    w = WRIST
    if lod:
        people.stack(a, [(s*(w + 0.004), 0.775, 0.047, 0.018, 0.040), (s*w, 0.868, 0.030, 0.025, 0.030)], 5, 'skin', bottom=True)
        a.box((s*(w - 0.013), 0.752, 0.047), (0.048, 0.040, 0.078), 'skin')
        return
    palm = [(s*(w + 0.004), 0.776, 0.047, 0.0165, 0.040), (s*(w + 0.004), 0.812, 0.044, 0.0200, 0.0395), (s*w, 0.872, 0.030, 0.0245, 0.0290)]
    people.stack(a, palm, 8 if fine else 6, 'skin', bottom=True)
    n = 5 if fine else 4
    for z, r, up in ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008)):
        line = [(s*(w + 0.004), 0.790 + 0.4*up, z), (s*(w + 0.009), 0.757 + up, z), (s*(w - 0.011), 0.733 + up, z), (s*(w - 0.033), 0.744 + up, z)]
        tube(a, line, (1.02*r, r, 0.94*r, 0.72*r), n, 'skin', (False, True), side=(0, 0, 1))
        if nails:
            tip = line[-1]
            solid(a, [([(tip[0] + s*0.0035, tip[1] - 0.0088, z - 0.62*r), (tip[0] + s*0.0035, tip[1] - 0.0088, z + 0.62*r), (tip[0] - s*0.0062, tip[1] - 0.0050, z + 0.52*r), (tip[0] - s*0.0062, tip[1] - 0.0050, z - 0.52*r)], people.add(tip, (0, 1, 0), 0.02), None)], (nails, 'paint'))
    tube(a, [(s*(w - 0.004), 0.842, 0.058), (s*(w - 0.015), 0.812, 0.088), (s*(w - 0.026), 0.780, 0.097), (s*(w - 0.031), 0.754, 0.088)], (0.0135, 0.0125, 0.0105, 0.0080), n, 'skin', (False, True))


def sleeve(s, wide, low, n=10):
    """Upper and lower sleeve for the side s, as profiles that pads and creases can be laid on."""
    k = 1.0 + wide
    top = [(s*ELBOW, 1.080, 0.004, 0.0465*k, 0.0505*k), (s*(ELBOW - 0.003), 1.130, 0.004, 0.0500*k, 0.0540*k), (s*(ELBOW - 0.006), 1.185, 0.002, 0.0495*k, 0.0545*k), (s*(SHOULDER + 0.008), 1.265, 0.000, 0.0545*k, 0.0595*k),
           (s*(SHOULDER - 0.016), 1.342, -0.002, 0.0605*k, 0.0645*k), (s*(SHOULDER - 0.034), 1.392, -0.003, 0.0545*k, 0.0585*k), (s*(SHOULDER - 0.054), 1.424, -0.005, 0.036, 0.042)]
    end = [(s*WRIST, low, 0.030, 0.0385*k, 0.0425*k), (s*(ELBOW + 0.010), 0.918, 0.026, 0.0395*k, 0.0435*k), (s*(ELBOW + 0.007), 0.985, 0.018, 0.0420*k, 0.0465*k), (s*(ELBOW + 0.003), 1.050, 0.010, 0.0465*k, 0.0510*k),
           (s*ELBOW, 1.112, 0.004, 0.0475*k, 0.0515*k)]
    return (top, n), (end, n)


def arm(a, s, lod, wide, low, col, folds=((1.325, 95, 1.270, 50), (1.330, -95, 1.268, -48), (1.210, 60, 1.165, 105)), pick=None):
    """Sleeve in two parts. Leaves the forearm selected and returns both profiles."""
    upper, lower = sleeve(s, wide, low, 10 if lod == 0 else 5)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [upper[0][0], upper[0][4], upper[0][6]], 5, col, top=True)
        joint(a, 'forearm', s)
        people.cloth(a, [lower[0][0], lower[0][4]], 5, col)
        return upper, lower
    if pick:
        quilt(a, upper[0], 10, pick, top=True)
    else:
        people.cloth(a, upper[0], 10, col, top=True)
    for y0, d0, y1, d1 in folds:
        people.crease(a, upper, (y0, way(s, d0)), (y1, way(s, d1)), 0.024, 0.007, col)
    joint(a, 'forearm', s)
    if pick:
        quilt(a, lower[0], 10, lambda i, k: pick(i + 6, k))
    else:
        people.cloth(a, lower[0], 10, col)
    return upper, lower


def pressed(cx, y, z, rx, rz, fold, n):
    """One loop of a trouser leg with a corner dead ahead and another dead behind, pulled out into a crease."""
    out, q = [], round(n/4)
    for k in range(n):
        th = tau*(k - q)/n + pi/2
        ahead, behind = k == q, k == (q + n//2) % n
        out.append((cx + rx*cos(th), y, z + rz*sin(th) + (fold if ahead else -0.7*fold if behind else 0.0)))
    return out


def trouser(a, s, lod, thigh, shin, tones, crease, n=10):
    """thigh and shin are rows (y, z, rx, rz, fold) from the bottom. tones are two cloth colours and one for the ironed edge."""
    for part, cx0, cx1, rows in (('thigh', KNEE, HIP, thigh), ('shin', ANKLE, KNEE, shin)):
        joint(a, part, s)
        rows = rows if lod == 0 else (rows[0], rows[-1])
        m, lo, hi = n if lod == 0 else 4, rows[0][0], rows[-1][0]
        loops = [pressed(s*(cx0 + (cx1 - cx0)*(y - lo)/(hi - lo)), y, z, rx*(1 if lod == 0 else 1.18), rz*(1 if lod == 0 else 1.08), fold, m) for y, z, rx, rz, fold in rows]
        faces = []
        for i, (p, q) in enumerate(zip(loops, loops[1:])):
            c = centre(p + q)
            faces += [([p[k], p[(k + 1) % m], q[(k + 1) % m], q[k]], c, tones[1] if (k + 2*i) % 5 == 1 and lod == 0 else tones[0]) for k in range(m)]
        solid(a, faces, tones[0])
        if lod == 0 and crease:
            q = round(n/4)
            edge = [loop[q] for loop in loops]
            people.loft(a, [[(x + crease, y, z - 0.0035), (x, y, z + 0.0030), (x - crease, y, z - 0.0035)] for x, y, z in edge], tones[2], wrap=False)


def neck(a, lod, r=1.0):
    people.stack(a, [(0, 1.380, -0.008, 0.054*r, 0.057*r), (0, 1.530, 0.000, 0.0455*r, 0.050*r)], 8 if lod == 0 else 4, 'skin')


def skull(a, lod, k=1.0, long=0.0):
    """The common head, k across, long pulls the chin down. n 8 so people.face still sits on it."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)


def lapels(a, prof, rows, lean, wide, col, h=0.010, back=None):
    """Turned front edges either side of a V. lean is degrees off the middle for each row, wide how far each reaches round."""
    for s in (1, -1):
        inner = [people.frame(prof, y, 90 - s*k, h)[0] for y, k in zip(rows, lean)]
        outer = [people.frame(prof, y, 90 - s*(k + w), h - 0.003)[0] for y, k, w in zip(rows, lean, wide)]
        root = [people.frame(prof, y, 90 - s*(k + w + 1), -0.002)[0] for y, k, w in zip(rows, lean, wide)]
        under = [people.frame(prof, y, 90 - s*k, 0.000)[0] for y, k in zip(rows, lean)]
        lines = [root, outer, inner, under]
        people.loft(a, [[line[i] for line in (lines if s > 0 else lines[::-1])] for i in range(len(rows))], col, wrap=False)


def shirt_collar(a, col, spread=0.036, drop=0.0, open_=0.012):
    """Two leaves of a collar lying over whatever is under it."""
    people.stack(a, [(0, 1.440, -0.008, 0.077, 0.074), (0, 1.488, -0.006, 0.063, 0.062)], 10, col)
    for s in (1, -1):
        a.mesh([(s*open_, 1.450, 0.077), (s*0.073, 1.476, 0.021), (s*0.069, 1.430, 0.084), (s*spread, 1.388 - drop, 0.123)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], col)


def hoop_drop(a, s, x, y, z, bead, drop, lod):
    """A long earring: wire, ivory bead, red drop."""
    if lod:
        return
    tube(a, [(s*x, y, z), (s*(x + 0.001), y - 0.012, z)], 0.0012, 3, (BRASS, 'metal'), (False, False))
    for c, r, key in ((y - 0.0165, 0.0056, bead), (y - 0.036, 0.0082, drop)):
        tube(a, [(s*(x + 0.001), c + 1.05*r, z), (s*(x + 0.001), c + 0.25*r, z), (s*(x + 0.001), c - 0.55*r, z), (s*(x + 0.001), c - 1.5*r, z)], (0.25*r, 0.92*r, 0.80*r, 0.10*r), 6, (key, 'paint'))


# ----------------------------------------------------------------------------
# senga
# ----------------------------------------------------------------------------
SENGA = {'skin': 0x7B4E37, 'wall': 0x5B3726, 'stone': 0xB4202F, 'hair': 0x19161C, 'trim': 0x332D3A, 0x9C5548: 0xB4202F, 0x3A2A22: 0x2B1A12, 0xF4EFE2: 0xE9E0CF}
BLUE, BLUE2, BLUE3, SHIRT, SHIRT2 = 0x2B50A6, 0x23428C, 0x4D70BD, 0xE6E3D4, 0xCFCBB9
OAT, OAT2, OAT3, OXBOOT, OXBOOT2 = 0xB9AC92, 0xA99B80, 0xD8CCB2, 0x6B2329, 0x35161A
JACKET = ([(0, 0.972, 0.002, 0.161, 0.116), (0, 1.012, 0.003, 0.152, 0.110), (0, 1.062, 0.005, 0.154, 0.111), (0, 1.135, 0.008, 0.170, 0.119), (0, 1.230, 0.010, 0.189, 0.124),
           (0, 1.318, 0.006, 0.206, 0.119), (0, 1.374, 0.000, 0.209, 0.108), (0, 1.414, -0.005, 0.184, 0.097), (0, 1.441, -0.008, 0.128, 0.086), (0, 1.460, -0.009, 0.084, 0.077)], 16)


def swirl(a, c, x0, x1, r, n, lod, tilt=0.0, turns=2):
    """Roll of hair lying across the head, wound round itself so both ends show the coil."""
    cx, cy, cz = c
    if lod:
        tube(a, [(cx + x0, cy, cz), (cx + x1, cy + tilt, cz)], r, 6, 'hair')
        return
    at = lambda t: (cx + x0 + (x1 - x0)*t, cy + tilt*t, cz)
    tube(a, [at(t) for t in (0.0, 0.10, 0.36, 0.68, 0.92, 1.0)], (0.84*r, 0.98*r, 1.04*r, 1.0*r, 0.94*r, 0.78*r), n, 'hair', (False, False), side=(0, 1, 0), pick=lambda i, k: 'trim' if k in (0, 1, n - 1) and i % 4 else 'hair')
    for t, way_ in ((0.0, -1), (1.0, 1)):                                                       # the wound ends, sunk a little more at every turn
        o, big = at(t), (0.84 if t == 0 else 0.78)*r
        faces = []
        for j in range(turns):
            r0, r1, d0, d1 = big*(1 - j/turns), big*(1 - (j + 1)/turns), 0.10*r*j, 0.10*r*(j + 1)
            for k in range(n):
                p = [(o[0] - way_*d, o[1] + q*cos(tau*(k + e)/n), o[2] + q*sin(tau*(k + e)/n)) for q, d, e in ((r0, d0, 0.5), (r0, d0, 1.5), (r1 if r1 > 1e-6 else 0.0, d1, 1.5), (r1 if r1 > 1e-6 else 0.0, d1, 0.5))]
                faces.append((p if r1 > 1e-6 else p[:3], (o[0] - way_, o[1], o[2]), 'trim' if (k + 3*j) % n < n//3 else 'hair'))
        solid(a, faces, 'hair')


def pinned(c, x0, x1, tilt, r, x, d):
    """Point on a roll at x, d degrees up from the front, and the way out of it there."""
    y = c[1] + tilt*(x - c[0] - x0)/(x1 - x0)
    n = (0.0, sin(radians(d)), cos(radians(d)))
    return people.add((x, y, c[2]), n, r), n


def senga_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 0.955, 0.004)
    people.stack(a, [(0, 1.575, -0.034, 0.079, 0.084), (0, 1.668, -0.022, 0.0855, 0.096), (0, 1.722, -0.020, 0.078, 0.088), (0, 1.752, -0.018, 0.050, 0.060)][::1 if lod == 0 else 3], (10, 6)[lod], 'hair', top=True, bottom=True)
    swirl(a, (0.006, 1.773, 0.028), -0.082, 0.078, 0.047, 12, lod, 0.010)                        # the big one, over the brow
    swirl(a, (-0.002, 1.758, -0.052), -0.066, 0.066, 0.042, 12, lod, -0.006)
    swirl(a, (0.0, 1.604, -0.116), -0.058, 0.058, 0.030, 10, lod)
    if lod:
        a.box((0, 1.554, 0.080), (0.040, 0.012, 0.012), 0xB4202F)
        return
    people.face(a, True, True)
    for x, y in ((0.012, 1.606), (-0.009, 1.611), (0.022, 1.598), (-0.021, 1.601), (0.026, 1.610), (-0.027, 1.592)):           # freckles
        a.mesh([(x - 0.0016, y, 0.0872), (x + 0.0016, y, 0.0872), (x, y + 0.0026, 0.0872)], [(0, 1, 2)], 'wall')
    for x, d, key, r in ((0.050, 44, 0xC4303A, 0.0100), (0.028, 62, 0x2F8C86, 0.0080), (0.060, 12, IVORY, 0.0090)):      # enamel pins
        p, n = pinned((0.006, 1.773, 0.028), -0.082, 0.078, 0.010, 0.046, x, d)
        tube(a, [people.add(p, n, -0.005), people.add(p, n, 0.0045)], (r, 0.9*r), 6, (key, 'paint'), (False, True))
    for s in (1, -1):
        hoop_drop(a, s, 0.0865, 1.586, -0.004, IVORY, 0xC4303A, lod)


def senga_body(a, lod):
    people.stack(a, [(0, 0.785, 0, 0.150, 0.114), (0, 0.880, 0, 0.170, 0.124), (0, 0.950, 0.001, 0.160, 0.115), (0, 1.040, 0.003, 0.142, 0.103)][::1 if lod == 0 else 2], (12, 6)[lod], OAT, bottom=True)
    joint(a, 'torso')
    rings, n = JACKET
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 6, 9)], 8, BLUE, top=True, bottom=True)
        neck(a, lod)
        people.pad(a, JACKET, [1.250, 1.412], 77, 103, 1, 0.006, SHIRT)
        people.pad(a, JACKET, [1.255, 1.288], -150, -30, 2, 0.006, IVORY)
        return
    # sun and scaffolding have been at the shoulders and the hem
    quilt(a, rings, 16, lambda i, k: BLUE3 if (i == 0 and k % 3 != 1) or (i == 6 and k in (0, 7, 8, 15)) else BLUE2 if (3*i + 5*k) % 11 == 0 else BLUE, top=True, bottom=True)
    neck(a, lod, 0.96)
    people.pad(a, JACKET, [1.225, 1.300, 1.360, 1.414], 74, 106, 4, 0.004, SHIRT)
    people.pad(a, JACKET, [1.222, 1.310, 1.396], 88.4, 91.6, 1, 0.007, SHIRT2)
    for y in (1.262, 1.322):
        people.slab(a, people.frame(JACKET, y, 90, 0.007), 0.012, 0.012, 0.004, IVORY, 'paint', 0.003)
    lapels(a, JACKET, [1.196, 1.262, 1.330, 1.384, 1.424], (2.0, 6.5, 11.5, 16.0, 24.0), (5, 15, 21, 20, 14), BLUE2, 0.009)
    shirt_collar(a, SHIRT, 0.044, 0.002, 0.016)
    people.pad(a, JACKET, [0.978, 1.060, 1.140, 1.205], 83, 95, 2, 0.006, BLUE)                 # wrapped front, everything on it under 12 mm
    for y in (1.000, 1.052, 1.104, 1.156):
        people.slab(a, people.frame(JACKET, y, 86, 0.006), 0.019, 0.019, 0.005, BRASS, 'metal', 0.005)
    for s in (1, -1):
        people.pad(a, JACKET, [1.245, 1.322], way(s, 38), way(s, 61), 2, 0.006, BLUE)             # chest pockets and their flaps
        people.pad(a, JACKET, [1.308, 1.334], way(s, 37), way(s, 62), 2, 0.010, BLUE2)
        people.slab(a, people.frame(JACKET, 1.314, way(s, 49.5), 0.010), 0.011, 0.011, 0.003, BRASS, 'metal', 0.003)
        people.pad(a, JACKET, [0.984, 1.002], way(s, 2), way(s, 30), 2, 0.007, BLUE2)              # waist tabs
        people.slab(a, people.frame(JACKET, 0.993, way(s, 27), 0.007), 0.016, 0.020, 0.004, SILVERY, 'metal', 0.003)
        people.pad(a, JACKET, [1.392, 1.414], way(s, 4), way(s, 38), 2, 0.007, BLUE2)             # shoulder tabs
        for (y0, d0), (y1, d1) in (((1.040, 20), (1.110, 38)), ((1.205, 22), (1.140, 42)), ((1.120, -20), (1.050, -42)), ((1.330, -24), (1.250, -44))):
            people.crease(a, JACKET, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.008, BLUE)
    people.slab(a, people.frame(JACKET, 1.352, way(-1, 46), 0.006), 0.008, 0.046, 0.007, 0xE0A92E, 'paint', 0.002)           # joiner's pencil, somebody else's
    for y, d, key, w in ((1.360, 66, 0xC4303A, 0.017), (1.342, 58, IVORY, 0.014), (1.376, 56, 0x2F8C86, 0.013)):                # badges
        people.slab(a, people.frame(JACKET, y, d, 0.008), w, w, 0.004, key, 'paint', 0.004)
    people.pad(a, JACKET, [1.252, 1.284], -152, -28, 8, 0.005, IVORY)                          # yard stripe across the back, and what it was sewn over
    people.pad(a, JACKET, [1.100, 1.178], -108, -72, 2, 0.004, BLUE3)
    people.slab(a, people.frame(JACKET, 1.139, -90, 0.004), 0.036, 0.036, 0.004, BLUE2, 'matte', 0.012)


def boot(a, s, lod):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.055, 0.040), (0.088, 0.110, 0.262), OXBOOT)
        return
    people.stack(a, [(cx, 0.085, -0.020, 0.044, 0.056), (cx, 0.215, -0.012, 0.048, 0.054)], 8, OXBOOT)
    people.shoe(a, cx, 0, OXBOOT, OXBOOT2, collar=0.140, st=0.032)
    a.box((cx, 0.019, -0.074), (0.084, 0.038, 0.066), OXBOOT2)
    a.box((cx, 0.060, 0.158), (0.090, 0.040, 0.046), 0x7E2C32, 'paint', 0.008)                  # toe cap she still polishes
    a.box((cx, 0.0405, 0.044), (0.112, 0.006, 0.278), 0xC29A5B)                                 # welt stitching
    for y, z in ((0.1255, 0.052), (0.1130, 0.080), (0.1010, 0.106)):
        a.beam((cx - 0.024, y, z), (cx + 0.024, y, z), 0.008, 0xD8B36A, 'matte', depth=0.010)


def senga(a, lod):
    a.asset('senga', lod)
    senga_body(a, lod)
    senga_head(a, lod)
    thigh = ((0.468, 0.012, 0.0735, 0.081, 0.013), (0.560, 0.011, 0.0770, 0.084, 0.014), (0.690, 0.006, 0.0850, 0.091, 0.012), (0.810, 0.002, 0.0920, 0.098, 0.007), (0.912, 0.000, 0.0950, 0.101, 0.002))
    shin = ((0.096, -0.004, 0.0850, 0.102, 0.017), (0.124, -0.006, 0.0840, 0.099, 0.017), (0.190, -0.006, 0.0800, 0.093, 0.016), (0.320, -0.004, 0.0765, 0.087, 0.015), (0.440, 0.006, 0.0745, 0.083, 0.014), (0.520, 0.012, 0.0725, 0.080, 0.013))
    for s in (-1, 1):
        trouser(a, s, lod, thigh, shin, (OAT, OAT2, OAT3), 0.0065)
        if lod == 0:                                                                          # turn-ups, one of them coming down
            people.stack(a, [(s*ANKLE, 0.094, -0.005, 0.0870, 0.1045), (s*ANKLE, 0.130 if s > 0 else 0.123, -0.005, 0.0875, 0.1035)], 10, OAT2)
        boot(a, s, lod)
        upper, lower = arm(a, s, lod, 0.06, 0.878, BLUE)
        if lod == 0:
            people.pad(a, lower, [1.022, 1.092], way(s, -128), way(s, -52), 2, 0.005, BLUE3 if s > 0 else 0x7D6A55)          # one elbow bleached, the other one leather
            people.crease(a, lower, (1.075, way(s, 50)), (1.030, way(s, 100)), 0.022, 0.006, BLUE)
            people.stack(a, [(s*WRIST, 0.866, 0.030, 0.0350, 0.0390), (s*WRIST, 0.892, 0.029, 0.0365, 0.0405)], 10, SHIRT, bottom=True)
            people.hoop(a, lower, 0.886, 0.918, 0.004, BLUE3)
            joint(a, 'arm', s)
            people.hoop(a, upper, 1.196, 1.224, 0.005, IVORY)
            joint(a, 'forearm', s)
        fist(a, s, lod, 0xB4202F)


# ----------------------------------------------------------------------------
# rafferty
# ----------------------------------------------------------------------------
RAFF = {'skin': 0xEFC8AE, 'wall': 0xD79F83, 'stone': 0xC9523F, 'hair': 0xE2DCD2, 'trim': 0xC96F38, 0x9C5548: 0xC9523F, 0x3A2A22: 0x5B8A6E, 0xF4EFE2: 0xF1EBDD}
CANARY, TANGERINE, CHALK, VELVET, VELVET2, VELVET3 = 0xF0C02F, 0xE2722B, 0xF6EAC8, 0x6E1F35, 0x571829, 0x8C3049
JET, JET2, JET3, KIT, KIT2, SPECS = 0x25242C, 0x1D1C23, 0x3A3944, 0x3E938C, 0x2B6F6B, 0x2F62B8
FROCK = ([(0, 0.955, 0.000, 0.172, 0.128), (0, 1.010, 0.002, 0.163, 0.122), (0, 1.075, 0.006, 0.168, 0.130), (0, 1.150, 0.013, 0.183, 0.143), (0, 1.235, 0.016, 0.195, 0.146),
          (0, 1.315, 0.008, 0.205, 0.132), (0, 1.374, 0.000, 0.206, 0.114), (0, 1.414, -0.005, 0.181, 0.099), (0, 1.441, -0.008, 0.126, 0.087), (0, 1.460, -0.009, 0.084, 0.077)], 16)


def print_(i, k):
    """1966, off a roll from Paddy's Market: canary with tangerine and chalk lozenges."""
    return TANGERINE if (i + k) % 4 == 0 or (i - k) % 6 == 0 else CHALK if (i - k) % 4 == 2 and i % 2 else CANARY


HIVE = ((0.00, 0.093, 0.103, -0.014), (0.14, 0.106, 0.118, -0.018), (0.32, 0.111, 0.120, -0.024), (0.52, 0.103, 0.109, -0.030), (0.70, 0.086, 0.090, -0.034), (0.85, 0.060, 0.062, -0.034), (0.95, 0.030, 0.031, -0.030))


def beehive(a, n, steps, base=1.660, tall=0.205, brow=0.026):
    """Set on a Friday and not touched since. A smooth cone of hair wound once round itself, the copper still in the winding."""
    def size(t):
        for p, q in zip(HIVE, HIVE[1:]):
            if t <= q[0]:
                k = (t - p[0])/(q[0] - p[0])
                return [u + (v - u)*k for u, v in zip(p[1:], q[1:])]
        return HIVE[-1][1:]

    loops = []
    for i in range(steps + 1):
        t = 0.95*i/steps
        rx, rz, z = size(t)
        loop = []
        for k in range(n):
            th = tau*k/n                                                                       # 0 is the nose
            step = 1.0 + 0.045*(((th/tau + 1.35*t) % 0.5)/0.5 - 0.5)                            # two broad winds, each lapping over the next
            loop.append((step*rx*sin(th), base + tall*t + brow*max(cos(th), 0.0)*(1 - t)**2, z + step*rz*cos(th)))
        loops.append(loop)
    faces = []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            w = ((k + 0.5)/n + 1.35*0.95*(i + 0.5)/steps) % 0.5
            faces.append(([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], c, 'trim' if w < (0.13 if n > 12 else 0.17) else 0xCFC8BE if w > 0.42 else 'hair'))
    tip = (0.0, base + tall, -0.028)
    faces += [([loops[-1][k], loops[-1][(k + 1) % n], tip], (0, base, -0.03), 'hair') for k in range(n)]
    solid(a, faces, 'hair')


def spectacles(a, n, sides, wire, y=1.6245, x=0.0325, z=0.0965, rx=0.0225, ry=0.0170, reach=0.082, back=-0.012):
    """Blue ovals turned up a little at the outside corners, gold where the arms fold."""
    for s in (1, -1):
        rim = []
        for k in range(n + 1):
            th = tau*k/n
            lift = 0.0030*max(cos(th), 0.0)
            rim.append((s*(x + rx*cos(th)), y + ry*sin(th) + lift, z - 0.0070*max(cos(th), 0.0)))
        tube(a, rim, wire, sides, (SPECS, 'paint'), (False, False), side=(0, 0, 1))
        hinge = (s*(x + rx + 0.0010), y + 0.0045, z - 0.0085)
        tube(a, [hinge, (s*reach, y + 0.0035, z - 0.026)], (1.5*wire, 1.3*wire), 4, (BRASS, 'metal'))
        tube(a, [(s*reach, y + 0.0035, z - 0.026), (s*(reach + 0.004), y + 0.0010, back + 0.018), (s*(reach + 0.003), y - 0.0100, back)], (1.1*wire, wire, wire), 4, (SPECS, 'paint'), (False, True))
    tube(a, [(-(x - rx) - 0.001, y + 0.0030, z), (0.0, y + 0.0062, z + 0.0020), (x - rx + 0.001, y + 0.0030, z)], wire, 4, (BRASS, 'metal'), (False, False))


def raff_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 1.0)
    people.stack(a, [(0, 1.590, -0.036, 0.078, 0.082), (0, 1.676, -0.022, 0.092, 0.102)], (12, 6)[lod], 'hair', bottom=True)
    beehive(a, (16, 8)[lod], (9, 4)[lod])
    if lod:
        a.box((0, 1.554, 0.080), (0.042, 0.012, 0.012), 0xC9523F)
        for s in (1, -1):
            a.box((s*0.0325, 1.6245, 0.0925), (0.046, 0.034, 0.004), SPECS, 'paint')
        return
    people.face(a, True, True)
    spectacles(a, 10, 3, 0.0024)
    for s in (1, -1):
        hoop_drop(a, s, 0.0880, 1.590, -0.004, 0xF0C02F, 0x3E938C, lod)
        for p, q, tip in (((s*0.080, 1.668, 0.030), (s*0.084, 1.660, 0.004), (s*0.086, 1.604, 0.022)),):                       # a curl in front of each ear
            tube(a, [p, centre([p, q, tip]), tip], (0.0105, 0.0085, 0.0030), 5, 'trim')
    a.beam((-0.074, 1.792, 0.052), (0.066, 1.772, 0.070), 0.0065, 0xE0A92E, 'paint')            # pencil, for the raffle


def vest(a, lod):
    """Maroon velvet waistcoat, let out twice."""
    n = (16, 8)[lod]
    rows = ((0.958, 0.007), (1.000, 0.008), (1.075, 0.009), (1.150, 0.009), (1.222, 0.009), (1.262, 0.007)) if lod == 0 else ((0.958, 0.008), (1.075, 0.010), (1.250, 0.008))
    loops = [[people.frame(FROCK, y, 360*(k + 0.5)/n, off)[0] for k in range(n)] for y, off in rows]
    faces = []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        faces += [([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], c, VELVET2 if (k + i) % 3 == 0 else VELVET3 if (2*k + i) % 7 == 1 else VELVET) for k in range(n)]
    solid(a, faces, VELVET)
    people.loft(a, [[people.frame(FROCK, 0.958, 360*(k + 0.5)/n, h)[0] for k in range(n)] for h in (-0.004, 0.007)], VELVET2)
    for s in (1, -1):                                                                         # fronts and back up over the shoulders
        people.pad(a, FROCK, [1.248, 1.310, 1.372, 1.412, 1.428] if lod == 0 else [1.240, 1.412], way(s, 40), way(s, 68), 3 if lod == 0 else 1, 0.009, VELVET)
    people.pad(a, FROCK, [1.248, 1.310, 1.372, 1.412, 1.428] if lod == 0 else [1.240, 1.412], -146, -34, 8 if lod == 0 else 3, 0.009, VELVET2)
    if lod:
        return
    for s in (1, -1):
        line = [(people.frame(FROCK, y, 90 - s*d, 0.011)[0], people.frame(FROCK, y, 90 - s*d, 0.011)[3]) for y, d in ((1.095, 1.0), (1.170, 6.0), (1.250, 14.0), (1.330, 22.0), (1.400, 29.0), (1.428, 38.0))]
        people.ribbon(a, line, 0.010, 0.010, VELVET3)                                           # corded edge of the V
        people.pad(a, FROCK, [1.030, 1.044], way(s, 34), way(s, 62), 2, 0.013, VELVET2)          # pocket welts
    for y in (0.985, 1.030, 1.075):
        people.slab(a, people.frame(FROCK, y, 90, 0.010), 0.017, 0.017, 0.006, BRASS, 'metal', 0.005)
    p, q = people.frame(FROCK, 1.052, 88, 0.017)[0], people.frame(FROCK, 1.036, 50, 0.016)[0]    # watch chain
    tube(a, [p, people.add(people.mix(p, q, 0.33), (0, -0.022, 0.006)), people.add(people.mix(p, q, 0.70), (0, -0.020, 0.005)), q], 0.0026, 4, (BRASS, 'metal'), (False, False))
    for i, key in enumerate((0xF2A6B4, 0xF7E27A, 0x9FD0E6)):                                   # a strip of raffle tickets in the other pocket
        c, u, v, nrm = people.frame(FROCK, 1.050 + 0.010*(i % 2), way(-1, 41 + 6.5*i), 0.012)
        people.slab(a, (c, u, v, nrm), 0.021, 0.034 + 0.008*i, 0.0035 + 0.0012*i, key, 'matte', 0.001)


def drummers_shoe(a, s, lod):
    """Flat, soft, thin in the sole, dyed to go with the kit."""
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.045, 0.038), (0.086, 0.090, 0.250), KIT)
        return
    people.stack(a, [(cx, 0.070, -0.020, 0.040, 0.050), (cx, 0.190, -0.010, 0.040, 0.045)], 8, CANARY)          # socks
    people.shoe(a, cx, 0, KIT, 0xE9DFC6, collar=0.098, st=0.020)
    a.box((cx, 0.046, 0.150), (0.092, 0.044, 0.062), 0xF1E6CC, 'matte', 0.008)
    a.box((cx, 0.075, -0.090), (0.052, 0.036, 0.012), 0xF1E6CC)
    a.box((cx, 0.0225, 0.040), (0.108, 0.006, 0.284), KIT2)
    for y, z in ((0.0905, 0.062), (0.0820, 0.086), (0.0730, 0.110)):
        a.beam((cx - 0.026, y, z), (cx + 0.026, y, z), 0.009, IVORY, 'matte', depth=0.010)
    a.beam((cx - 0.004, 0.0960, 0.052), (cx - 0.030, 0.0890, 0.070), 0.007, IVORY)
    a.beam((cx + 0.004, 0.0960, 0.052), (cx + 0.031, 0.0885, 0.068), 0.007, IVORY)


def rafferty(a, lod):
    a.asset('rafferty', lod)
    people.stack(a, [(0, 0.785, 0, 0.152, 0.118), (0, 0.880, 0, 0.175, 0.130), (0, 0.955, 0.001, 0.168, 0.123), (0, 1.030, 0.003, 0.155, 0.115)][::1 if lod == 0 else 2], (12, 6)[lod], JET, bottom=True)
    joint(a, 'torso')
    if lod:
        people.stack(a, [FROCK[0][i] for i in (0, 2, 4, 6, 9)], 8, CANARY, top=True, bottom=True)
        neck(a, lod)
        people.pad(a, FROCK, [1.270, 1.412], 80, 100, 1, 0.005, TANGERINE)
    else:
        quilt(a, FROCK[0], 16, print_, top=True, bottom=True)
        neck(a, lod, 1.0)
        for s in (1, -1):                                                                     # dagger collar, over the velvet
            for pts, key in (([(s*0.010, 1.452, 0.078), (s*0.074, 1.478, 0.020), (s*0.080, 1.428, 0.084), (s*0.074, 1.352, 0.136)], CANARY),
                             ([(s*0.020, 1.438, 0.0915), (s*0.066, 1.448, 0.069), (s*0.072, 1.420, 0.0945), (s*0.069, 1.374, 0.1265)], TANGERINE)):
                a.mesh(pts, [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], key)
        people.stack(a, [(0, 1.440, -0.008, 0.077, 0.074), (0, 1.490, -0.006, 0.063, 0.062)], 10, CANARY)
        people.slab(a, people.frame(FROCK, 1.362, 90, 0.010), 0.026, 0.030, 0.010, KIT, 'paint', 0.008)          # brooch at her throat
    vest(a, lod)
    raff_head(a, lod)
    thigh = ((0.470, 0.012, 0.0665, 0.0720, 0.009), (0.560, 0.011, 0.0730, 0.0790, 0.010), (0.690, 0.006, 0.0850, 0.0900, 0.009), (0.810, 0.002, 0.0935, 0.0990, 0.006), (0.912, 0.000, 0.0960, 0.1030, 0.002))
    shin = ((0.150, -0.006, 0.0500, 0.0570, 0.010), (0.178, -0.006, 0.0505, 0.0575, 0.010), (0.300, -0.006, 0.0565, 0.0635, 0.010), (0.420, 0.004, 0.0630, 0.0700, 0.010), (0.520, 0.012, 0.0655, 0.0710, 0.009))
    for s in (-1, 1):
        trouser(a, s, lod, thigh, shin, (JET, JET2, JET3), 0.0055)
        if lod == 0:
            people.stack(a, [(s*ANKLE, 0.148, -0.006, 0.0520, 0.0590), (s*ANKLE, 0.182, -0.006, 0.0525, 0.0595)], 10, JET3)
        drummers_shoe(a, s, lod)
        # full sleeves shoved up over the elbow, bare forearms that have done this for forty years
        upper, lower = sleeve(s, 0.20, 0.866, 10 if lod == 0 else 5)
        joint(a, 'arm', s)
        if lod:
            people.cloth(a, [upper[0][0], upper[0][4], upper[0][6]], 5, CANARY, top=True)
        else:
            quilt(a, upper[0], 10, lambda i, k: print_(i + 1, k if s > 0 else 14 - k), top=True)
            for y0, d0, y1, d1 in ((1.325, 95, 1.270, 50), (1.210, 60, 1.165, 105), (1.250, -70, 1.190, -110)):
                people.crease(a, upper, (y0, way(s, d0)), (y1, way(s, d1)), 0.026, 0.008, CANARY)
        joint(a, 'forearm', s)
        bare = [(s*WRIST, 0.856, 0.030, 0.0265, 0.0305), (s*(ELBOW + 0.010), 0.930, 0.026, 0.0315, 0.0355), (s*(ELBOW + 0.006), 1.010, 0.016, 0.0390, 0.0425), (s*ELBOW, 1.100, 0.004, 0.0420, 0.0455)]
        people.stack(a, bare if lod == 0 else bare[::3], (9, 5)[lod], 'skin')
        roll = [(s*(ELBOW + 0.006), 1.018, 0.015, 0.0475, 0.0520), (s*(ELBOW + 0.005), 1.030, 0.013, 0.0565, 0.0615), (s*(ELBOW + 0.003), 1.062, 0.009, 0.0580, 0.0630), (s*ELBOW, 1.112, 0.004, 0.0560, 0.0605)]
        if lod == 0:
            quilt(a, roll, 10, lambda i, k: TANGERINE if i == 0 else print_(i + 3, k), bottom=True)
            if s < 0:                                                                         # a man's watch, worn on the inside
                people.stack(a, [(s*WRIST, 0.884, 0.0295, 0.0305, 0.0345), (s*WRIST, 0.900, 0.0285, 0.0310, 0.0350)], 9, 0x5A3A28, bottom=True, top=True)
                a.tube((s*(WRIST - 0.029), 0.892, 0.029), (s*(WRIST - 0.037), 0.892, 0.029), 0.0135, BRASS, 'metal', sides=10)
            else:
                for y in (0.886, 0.896):                                                      # bangles
                    people.stack(a, [(s*WRIST, y, 0.029, 0.0335, 0.0380), (s*WRIST, y + 0.0050, 0.029, 0.0335, 0.0380)], 9, BRASS if y < 0.89 else KIT, 'metal' if y < 0.89 else 'paint', bottom=True, top=True)
        else:
            people.stack(a, roll[1::2], 5, CANARY, bottom=True)
        fist(a, s, lod, 0xC9523F)


# ----------------------------------------------------------------------------
# portraits
# ----------------------------------------------------------------------------
BACK = (0.0, 1.62, 0.0)


def bare_face(a, name, P):
    a.asset(name, 0)
    a.part('head', portraits.PIVOT)
    lv = portraits.levels(P)
    portraits.skull(a, lv, P)
    return lv, portraits.features(a, lv, P)


def patch(a, O, pts, proud, key):
    portraits.out(a, [O(x, y, proud) for x, y in pts], BACK, key)


def swell(a, O, pts, h, key, key2=None):
    """Soft raised facet: an outline on the skin rising to a point h above its middle."""
    m = O(sum(x for x, y in pts)/len(pts), sum(y for x, y in pts)/len(pts), h)
    for i, (p, q) in enumerate(zip(pts, pts[1:] + pts[:1])):
        portraits.out(a, [m, O(*p, 0.0006), O(*q, 0.0006)], BACK, key2 if key2 and i % 2 else key)


def stroke(a, O, pts, w, proud, key):
    """Line drawn on a face through (x, y) points, w its width at each."""
    for (x0, y0), (x1, y1), w0, w1 in zip(pts, pts[1:], w, w[1:]):
        portraits.out(a, [O(x0, y0 - w0, proud), O(x1, y1 - w1, proud), O(x1, y1 + w1, proud), O(x0, y0 + w0, proud)], BACK, key)


def combed(a, c, r, x, n, key, t0=-20.0, t1=200.0):
    """One lifted strand round a roll of hair at x."""
    line = [(x, c[1] + r*sin(radians(t0 + (t1 - t0)*i/n)), c[2] + r*cos(radians(t0 + (t1 - t0)*i/n))) for i in range(n + 1)]
    tube(a, line, [0.0004 + 0.0013*sin(pi*i/n) for i in range(n + 1)], 3, key, (False, False), side=(1, 0, 0))


def portraitsenga(a):
    P = dict(wide=0.965, cheek=0.0035, jaw=-0.0005, chin=0.0055, taper=0.92, soft=0.002, hollow=True, lines=True, smile=(0.0010, 0.0072), lipw=0.0270, full=0.0104, iris=0x4A2C1A,
             brows=(0.0004, 0.0062), browy=1.6490, browtilt=0.0030, browth=0.0058, browkey=(0x1A1416, 'matte'), nose=(0.0425, 0.0168, 0.0245), eyeopen=0.98, eyelift=0.0022, gaze=0.0008)
    lv, O = bare_face(a, 'portraitsenga', P)
    # hair drawn up tight off a high forehead, then the three rolls
    hs = [portraits.grown(portraits.between(lv, y), g) for y, g in ((1.585, 0.0050), (1.640, 0.0070), (1.682, 0.0080), (1.712, 0.0090), (1.736, 0.0100), (1.753, 0.0100))]
    open_ = (106.0, 92.0, 66.0, 40.0, 0.0)
    portraits.loft(a, hs, lambda i, p: portraits.deg(p) >= open_[i], lambda i, j: portraits.TRIM if (j + i) % 4 == 1 else portraits.HAIR, thick=0.008, top=1.766, dome=True)
    big, mid, low = (0.006, 1.7755, 0.030), (-0.002, 1.7620, -0.052), (0.0, 1.6040, -0.1200)
    swirl(a, big, -0.084, 0.080, 0.0480, 22, 0, 0.010, 4)
    swirl(a, mid, -0.069, 0.068, 0.0430, 18, 0, -0.006, 3)
    swirl(a, low, -0.060, 0.060, 0.0310, 14, 0, 0.0, 3)
    for c, r, slope, xs in ((big, 0.0492, 0.061, (-0.050, -0.020, 0.012, 0.040)), (mid, 0.0438, -0.044, (-0.030, 0.026))):
        for i, x in enumerate(xs):
            combed(a, (c[0], c[1] + slope*(x + 0.075), c[2]), r, x, 8, 0x4A4152 if i != 2 else 0xB9B2AE)                         # one of them has gone grey and she has left it
    for s in (1, -1):
        for x0, y0, x1, y1 in ((0.063, 1.690, 0.056, 1.668), (0.069, 1.676, 0.064, 1.655), (0.050, 1.708, 0.040, 1.692)):          # soft edges of the hairline
            stroke(a, O, [(s*x0, y0), (s*(0.6*x0 + 0.4*x1), 0.45*y0 + 0.55*y1), (s*x1, y1)], (0.0022, 0.0014, 0.0004), 0.0026, 0x241C1C)
        # lids: deep plum over the eye, a fold above that, tired underneath
        patch(a, O, [(s*0.0165, 1.6262), (s*0.0300, 1.6300), (s*0.0455, 1.6275), (s*0.0470, 1.6360), (s*0.0310, 1.6405), (s*0.0170, 1.6340)], 0.0016, 0x5A2740)
        stroke(a, O, [(s*0.0165, 1.6346), (s*0.0300, 1.6412), (s*0.0465, 1.6372)], (0.0004, 0.0008, 0.0003), 0.0024, 0x3A1E16)
        stroke(a, O, [(s*0.0195, 1.6112), (s*0.0310, 1.6078), (s*0.0430, 1.6108)], (0.0002, 0.0008, 0.0003), 0.0018, 'wall')
        for y0, y1 in ((1.6225, 1.6285), (1.6180, 1.6180), (1.6140, 1.6085)):                     # twenty years of laughing at the wrong moment
            stroke(a, O, [(s*0.0500, y0), (s*0.0590, y1)], (0.0006, 0.0003), 0.0018, 'wall')
        swell(a, O, [(s*0.0360, 1.5915), (s*0.0520, 1.5880), (s*0.0650, 1.5990), (s*0.0590, 1.6085), (s*0.0420, 1.6060)], 0.0058, 0x8A5A40, 0x92624A)
        patch(a, O, [(s*0.0042, 1.5975), (s*0.0098, 1.5968), (s*0.0092, 1.5990), (s*0.0050, 1.5994)], 0.0050, 0x3A2018)                        # nostrils
        patch(a, O, [(s*0.0100, 1.6500), (s*0.0125, 1.6440), (s*0.0145, 1.6500)], 0.0016, 'wall')
    for x, y in ((0.012, 1.612), (-0.010, 1.615), (0.021, 1.606), (-0.020, 1.608), (0.027, 1.601), (-0.029, 1.602), (0.034, 1.606), (-0.036, 1.605), (0.041, 1.600), (-0.043, 1.601), (0.017, 1.600),
                 (-0.015, 1.601), (0.047, 1.607), (-0.050, 1.608), (0.006, 1.6190), (-0.004, 1.6215), (0.031, 1.594), (-0.033, 1.594), (0.012, 1.664), (-0.021, 1.668), (0.030, 1.672)):      # freckles, no two alike
        r = 0.0011 + 0.0006*abs(sin(91.0*x + 37.0*y))
        portraits.out(a, [O(x - r, y, 0.0062 if 0.034 < abs(x) < 0.060 and y < 1.609 else 0.0019), O(x + r, y - 0.3*r, 0.0062 if 0.034 < abs(x) < 0.060 and y < 1.609 else 0.0019), O(x + 0.2*r, y + 1.7*r, 0.0062 if 0.034 < abs(x) < 0.060 and y < 1.609 else 0.0019)], BACK, 'wall')
    patch(a, O, [(-0.0075, 1.5608), (0.0050, 1.5612), (0.0062, 1.5590), (-0.0060, 1.5586)], 0.0032, 0xDB4A55)                        # shine on the lipstick
    stroke(a, O, [(0.0305, 1.5790), (0.0345, 1.5735), (0.0350, 1.5670)], (0.0003, 0.0009, 0.0003), 0.0020, 'wall')                    # the side the joke comes out of
    patch(a, O, [(-0.0012, 1.5455), (0.0012, 1.5455), (0.0016, 1.5395), (-0.0016, 1.5395)], 0.0018, 'wall')
    for x, d, key, r in ((0.052, 44, (0xC4303A, 'paint'), 0.0105), (0.026, 62, (0x2F8C86, 'paint'), 0.0085), (0.061, 12, (IVORY, 'paint'), 0.0095)):
        p, n = pinned(big, -0.084, 0.080, 0.010, 0.0478, x, d)
        tube(a, [people.add(p, n, -0.005), people.add(p, n, 0.0035), people.add(p, n, 0.0050)], (1.12*r, 1.12*r, 0.94*r), 10, (BRASS, 'metal'), (False, False))
        tube(a, [people.add(p, n, 0.0030), people.add(p, n, 0.0056)], (0.94*r, 0.86*r), 10, key, (False, True))
        tube(a, [people.add(p, n, 0.0050), people.add(p, n, 0.0066)], (0.42*r, 0.34*r), 5, (BRASS, 'metal'), (False, True))
    ex = portraits.between(lv, 1.62)[1]
    for s in (1, -1):
        long_drop(a, s, ex + 0.0095, 1.5905, -0.0170, IVORY, 0xC4303A)
    portraits.eyes(a, O, P)


def long_drop(a, s, x, y, z, bead, drop):
    """The same earring as the figure wears, turned properly."""
    tube(a, [(s*x, y + 0.002, z), (s*(x + 0.0022), y - 0.005, z), (s*(x + 0.0015), y - 0.012, z)], 0.0010, 4, (BRASS, 'metal'), (True, False))
    for c, r, key, prof in ((y - 0.0170, 0.0060, bead, ((1.0, 0.30), (0.55, 0.85), (0.0, 1.0), (-0.55, 0.85), (-1.0, 0.30))), (y - 0.0245, 0.0045, BRASS, ((0.45, 0.8), (-0.25, 0.9))),
                            (y - 0.0400, 0.0088, drop, ((1.55, 0.18), (0.9, 0.55), (0.1, 0.98), (-0.55, 0.88), (-1.0, 0.40)))):
        tube(a, [(s*(x + 0.0015), c + h*r, z) for h, q in prof], [q*r for h, q in prof], 8, (key, 'metal' if key == BRASS else 'paint'))


def portraitrafferty(a):
    P = dict(wide=1.000, cheek=0.0050, jaw=0.0015, chin=0.0030, taper=0.88, soft=0.0035, lines=True, smile=(0.0066, 0.0036), lipw=0.0235, full=0.0080, iris=0x5F9078,
             brows=(0.0046, 0.0010), browy=1.6555, browtilt=0.0026, browth=0.0040, browkey=(0xB4663A, 'matte'), nose=(0.0385, 0.0128, 0.0235), eyeopen=0.95, eyelift=0.0004)
    lv, O = bare_face(a, 'portraitrafferty', P)
    portraits.nape(a, lv, 1.576, 1.700, 92.0)
    beehive(a, 30, 17)
    for i, (x, y, z, r) in enumerate(((0.087, 1.668, 0.012, 0.0150), (-0.089, 1.666, 0.010, 0.0160), (0.092, 1.642, 0.008, 0.0125), (-0.093, 1.640, 0.006, 0.0130))):       # set curls in front of the ears
        portraits.coil(a, (x, y, z), r, 6, i, portraits.TRIM if i % 2 == 0 else portraits.HAIR)
    for i in range(6):                                                                          # the front wave, combed over a finger
        x = -0.062 + 0.0235*i
        lock = [(x, 1.6880 + 0.004*(i % 2), 0.0985 - 5.4*x*x), (x + 0.012, 1.7160, 0.1040 - 5.4*(x + 0.012)**2), (x + 0.026, 1.7430, 0.0990 - 5.4*(x + 0.026)**2), (x + 0.036, 1.7640, 0.0860 - 5.4*(x + 0.036)**2)]
        tube(a, lock, (0.0050, 0.0110, 0.0095, 0.0030), 5, 'trim' if i in (1, 4) else 'hair', (True, False))
    spectacles(a, 20, 5, 0.0021, y=1.6225, x=0.0322, z=0.0960, rx=0.0228, ry=0.0176, reach=0.0865, back=-0.020)
    for s in (1, -1):
        patch(a, O, [(s*0.0165, 1.6262), (s*0.0300, 1.6300), (s*0.0455, 1.6260), (s*0.0465, 1.6365), (s*0.0310, 1.6415), (s*0.0175, 1.6350)], 0.0016, 0x86AFC9)      # powder blue, same as 1966
        stroke(a, O, [(s*0.0170, 1.6356), (s*0.0305, 1.6422), (s*0.0465, 1.6374)], (0.0003, 0.0007, 0.0003), 0.0024, 0xC08A74)
        stroke(a, O, [(s*0.0190, 1.6108), (s*0.0310, 1.6066), (s*0.0435, 1.6104)], (0.0003, 0.0009, 0.0003), 0.0018, 'wall')
        for y0, y1 in ((1.6245, 1.6310), (1.6200, 1.6205), (1.6155, 1.6095), (1.6115, 1.6030)):
            stroke(a, O, [(s*0.0500, y0), (s*0.0600, y1)], (0.0006, 0.0003), 0.0018, 'wall')
        swell(a, O, [(s*0.0350, 1.5890), (s*0.0510, 1.5860), (s*0.0640, 1.5975), (s*0.0590, 1.6070), (s*0.0410, 1.6045)], 0.0066, 0xF2B7A0, 0xF0BFA8)                 # apples in her cheeks
        stroke(a, O, [(s*0.0355, 1.5700), (s*0.0390, 1.5620), (s*0.0385, 1.5530)], (0.0003, 0.0009, 0.0003), 0.0018, 'wall')
        patch(a, O, [(s*0.0036, 1.6010), (s*0.0080, 1.6004), (s*0.0074, 1.6022), (s*0.0042, 1.6026)], 0.0046, 0xA8604A)
        for x, y in ((0.013, 1.611), (0.022, 1.605), (0.030, 1.609), (0.040, 1.612), (0.018, 1.601), (0.027, 1.599), (0.009, 1.606), (0.034, 1.603)):                      # freckles that came with the hair
            x += 0.0016*sin(53*y + s)
            r = 0.0010 + 0.0004*abs(sin(70*x + 31*y))
            portraits.out(a, [O(s*x - r, y, 0.0030), O(s*x + r, y, 0.0030), O(s*x, y + 1.8*r, 0.0030)], BACK, 0xD08E68)
    for x in (-0.012, -0.006, 0.006, 0.012):                                                    # fine lines above the lip. None at x 0: a stroke standing dead upright has no area
        stroke(a, O, [(x, 1.5735), (0.9*x, 1.5768)], (0.0002, 0.0002), 0.0014, 'wall')
    for y, w in ((1.6700, 0.030), (1.6760, 0.024)):
        stroke(a, O, [(-w, y - 0.0010), (-0.3*w, y + 0.0014), (0.5*w, y + 0.0006), (w, y - 0.0016)], (0.0002, 0.0005, 0.0005, 0.0002), 0.0016, 'wall')
    patch(a, O, [(-0.0065, 1.5610), (0.0040, 1.5612), (0.0050, 1.5595), (-0.0050, 1.5592)], 0.0030, 0xE9806A)
    a.beam((-0.078, 1.7930, 0.0540), (0.070, 1.7730, 0.0740), 0.0062, 0xE0A92E, 'paint')         # the raffle pencil
    a.beam((0.070, 1.7730, 0.0740), (0.079, 1.7718, 0.0752), 0.0050, 0xE6CFA4)
    ex = portraits.between(lv, 1.62)[1]
    for s in (1, -1):
        long_drop(a, s, ex + 0.0095, 1.5915, -0.0170, 0xF0C02F, 0x3E938C)
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# donnie. Plaid that has been washed since 1984, one daffodil thing about him, and the moustache
# ----------------------------------------------------------------------------
DONNIE = {'skin': 0x9C6B4B, 'wall': 0x7C5138, 'stone': 0x8C4F43, 'hair': 0x3A3535, 'trim': 0x8F8984, 0x9C5548: 0x8C4F43, 0x3A2A22: 0x2E2018, 0xF4EFE2: 0xEAE1D0}
POLO, POLO2, DAFFODIL, CORD, CORD2, CORD3, SUEDE = 0x22252A, 0x30343A, 0xF2C22E, 0x5C4A3A, 0x4E3E30, 0x75614D, 0x7A5A3C
PLAID = (0x74857E, 0x9A5348, 0x5B6B70, 0xC7B98E)
DONKEY = ([(0, 0.868, 0.000, 0.178, 0.128), (0, 0.940, 0.000, 0.172, 0.122), (0, 1.020, 0.002, 0.166, 0.116), (0, 1.110, 0.006, 0.172, 0.119), (0, 1.200, 0.009, 0.184, 0.122),
           (0, 1.290, 0.007, 0.201, 0.119), (0, 1.362, 0.001, 0.209, 0.110), (0, 1.410, -0.004, 0.190, 0.099), (0, 1.440, -0.008, 0.132, 0.087), (0, 1.460, -0.009, 0.086, 0.078)], 16)


def plaid(i, k):
    """Big faded check: rust one way, slate the other, a cream thread where they cross."""
    return PLAID[3] if i % 3 == 1 and k % 4 == 1 else PLAID[1] if i % 3 == 1 else PLAID[2] if k % 4 == 1 else PLAID[0]


def plain_shoe(a, s, lod, upper, sole, extra=None, collar=0.110, st=0.030):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.052, 0.040), (0.088, 0.104, 0.262), upper)
        return
    people.shoe(a, cx, 0, upper, sole, collar=collar, st=st)
    if extra:
        extra(a, cx)


def donnie(a, lod):
    a.asset('donnie', lod)
    people.stack(a, [(0, 0.790, 0, 0.142, 0.106), (0, 0.900, 0, 0.158, 0.114), (0, 0.990, 0, 0.150, 0.108)][::1 if lod == 0 else 2], (10, 6)[lod], CORD, bottom=True)
    joint(a, 'torso')
    rings = DONKEY[0]
    if lod:
        quilt(a, [rings[i] for i in (0, 2, 4, 6, 9)], 8, lambda i, k: PLAID[1] if i == 1 else PLAID[2] if k % 4 == 1 else PLAID[0], top=True, bottom=True)
        people.pad(a, DONKEY, [0.900, 1.412], 80, 100, 1, 0.006, POLO)
    else:
        quilt(a, rings, 16, plaid, top=True, bottom=True)
        people.pad(a, DONKEY, [0.880, 1.000, 1.120, 1.240, 1.330, 1.414], 78, 102, 3, 0.003, POLO)                  # worn open over the polo neck
        for y in (0.960, 1.060, 1.160):
            people.pad(a, DONKEY, [y, y + 0.010], 80, 100, 2, 0.005, POLO2)
        lapels(a, DONKEY, [0.872, 1.000, 1.120, 1.240, 1.330, 1.400, 1.428], (12.0, 11.5, 11.0, 12.0, 14.0, 18.0, 26.0), (5, 5, 6, 13, 22, 20, 12), 0x5F6F69, 0.010)
        for s in (1, -1):
            people.pad(a, DONKEY, [0.912, 1.006], way(s, 26), way(s, 56), 2, 0.010, PLAID[0] if s > 0 else 0x6A6350)    # patch pockets, one of them a replacement
            people.pad(a, DONKEY, [0.996, 1.016], way(s, 25), way(s, 57), 2, 0.014, 0x5F6F69)
            for (y0, d0), (y1, d1) in (((1.060, 14), (1.130, 32)), ((1.120, -20), (1.050, -42)), ((1.320, -26), (1.245, -46))):
                people.crease(a, DONKEY, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.008, PLAID[0])
        c, u, v, n = people.frame(DONKEY, 1.352, 64, 0.012)                                     # the daffodil, in tin
        for i in range(5):
            t = tau*i/5 + 0.3
            p = people.add(people.add(c, u, 0.014*cos(t)), v, 0.014*sin(t))
            a.mesh([people.add(c, n, 0.003), people.add(people.add(p, u, -0.007*sin(t)), v, 0.007*cos(t)), people.add(people.add(p, u, 0.007*sin(t)), v, -0.007*cos(t))], [(0, 2, 1)], (DAFFODIL, 0xDDA920)[i % 2], 'paint')
        tube(a, [people.add(c, n, 0.001), people.add(c, n, 0.010)], (0.0045, 0.0062), 6, (0xE2872B, 'paint'), (False, True))
    neck(a, lod)
    people.stack(a, [(0, 1.428, -0.008, 0.074, 0.074), (0, 1.480, -0.006, 0.0615, 0.0635), (0, 1.508, -0.004, 0.0580, 0.0610), (0, 1.500, -0.004, 0.0520, 0.0550)][:4 if lod == 0 else 2], (12, 6)[lod], POLO)
    joint(a, 'head')
    skull(a, lod, 0.970)
    people.stack(a, [(0, 1.590, -0.026, 0.080, 0.086), (0, 1.660, -0.018, 0.0855, 0.098), (0, 1.712, -0.012, 0.0790, 0.0930), (0, 1.748, -0.010, 0.0520, 0.0620)][::1 if lod == 0 else 3], (12, 6)[lod], 'hair', top=True, bottom=True)
    if lod:
        a.box((0, 1.572, 0.088), (0.084, 0.018, 0.018), 'hair')
    else:
        people.face(a, True, True)
        for s in (1, -1):
            # out from under the nose, down past the mouth and up again at the ends
            tube(a, [(s*0.002, 1.5790, 0.0960), (s*0.016, 1.5765, 0.0985), (s*0.033, 1.5660, 0.0900), (s*0.047, 1.5570, 0.0720), (s*0.058, 1.5640, 0.0580), (s*0.063, 1.5760, 0.0520)], (0.0062, 0.0100, 0.0092, 0.0068, 0.0046, 0.0012), 6, 'hair', (True, False), pick=lambda i, k: 'trim' if (i + k) % 4 == 0 else 'hair')
            people.stack(a, [(s*0.0755, 1.592, 0.012, 0.0070, 0.0130), (s*0.0790, 1.652, 0.006, 0.0070, 0.0150)], 5, 'trim', bottom=True, top=True)      # grey at the temples
        a.box((0, 1.530, 0.0800), (0.018, 0.022, 0.014), 'trim')
    thigh = ((0.470, 0.012, 0.0620, 0.0680, 0.003), (0.570, 0.010, 0.0680, 0.0740, 0.003), (0.700, 0.006, 0.0770, 0.0830, 0.003), (0.912, 0.000, 0.0890, 0.0940, 0.001))
    shin = ((0.104, -0.004, 0.0600, 0.0720, 0.002), (0.200, -0.006, 0.0590, 0.0690, 0.002), (0.340, -0.005, 0.0595, 0.0660, 0.002), (0.520, 0.012, 0.0620, 0.0670, 0.002))

    def details(a, cx):
        a.box((cx, 0.074, 0.150), (0.080, 0.016, 0.040), 0x8E6C4A)
        a.beam((cx - 0.026, 0.1130, 0.058), (cx + 0.026, 0.1130, 0.058), 0.010, DAFFODIL, 'matte', depth=0.010)
        a.beam((cx - 0.026, 0.1020, 0.084), (cx + 0.026, 0.1020, 0.084), 0.010, DAFFODIL, 'matte', depth=0.010)
    for s in (-1, 1):
        trouser(a, s, lod, thigh, shin, (CORD, CORD2, CORD3), 0.0, 9 if lod == 0 else 4)
        plain_shoe(a, s, lod, SUEDE, 0xD9CDB2, details, 0.118, 0.034)
        upper, lower = arm(a, s, lod, 0.10, 0.872, PLAID[0], pick=(lambda i, k: plaid(i + 1, k)) if lod == 0 else None)
        if lod == 0:
            people.stack(a, [(s*WRIST, 0.858, 0.030, 0.0340, 0.0380), (s*WRIST, 0.892, 0.029, 0.0360, 0.0400)], 8, POLO, bottom=True)
            people.pad(a, lower, [1.024, 1.090], way(s, -126), way(s, -54), 2, 0.006, SUEDE)
        fist(a, s, lod, None, False)


# ----------------------------------------------------------------------------
# aggie. Fuchsia out of a catalogue, trousers off a building site
# ----------------------------------------------------------------------------
AGGIE = {'skin': 0xEBC2A6, 'wall': 0xCF9A7E, 'stone': 0xB95A58, 'hair': 0xE8CF8A, 'trim': 0x6B5238, 0x9C5548: 0xB95A58, 0x3A2A22: 0x4F7EA0, 0xF4EFE2: 0xF1EBDD}
FUCHSIA, FUCHSIA2, FUCHSIA3, WORK, WORK2, WORK3, TEE = 0xD8347F, 0xB92669, 0xEC5F9C, 0x2F4B3C, 0x263E32, 0x46654F, 0xE9E4D6
BOMBER = ([(0, 0.905, 0.000, 0.168, 0.122), (0, 0.950, 0.000, 0.170, 0.124), (0, 0.985, 0.002, 0.186, 0.137), (0, 1.060, 0.004, 0.189, 0.139), (0, 1.150, 0.008, 0.193, 0.139),
           (0, 1.240, 0.010, 0.202, 0.137), (0, 1.325, 0.005, 0.212, 0.128), (0, 1.380, 0.000, 0.208, 0.113), (0, 1.420, -0.005, 0.176, 0.098), (0, 1.448, -0.008, 0.112, 0.084)], 16)


def aggie(a, lod):
    a.asset('aggie', lod)
    people.stack(a, [(0, 0.780, 0, 0.150, 0.114), (0, 0.880, 0, 0.170, 0.124), (0, 0.980, 0, 0.158, 0.114)][::1 if lod == 0 else 2], (10, 6)[lod], WORK, bottom=True)
    joint(a, 'torso')
    rings = BOMBER[0]
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 6, 9)], 8, FUCHSIA, top=True, bottom=True)
        people.pad(a, BOMBER, [1.200, 1.420], 80, 100, 1, 0.006, TEE)
    else:
        quilt(a, rings, 16, lambda i, k: (FUCHSIA2 if k % 2 else 0xA31F5B) if i == 0 else FUCHSIA3 if (2*i + 3*k) % 9 == 0 else FUCHSIA2 if (i + 2*k) % 7 == 0 else FUCHSIA, top=True, bottom=True)
        people.pad(a, BOMBER, [1.170, 1.260, 1.340, 1.420], 78, 102, 3, 0.003, TEE)
        for y in (1.215, 1.260, 1.305):                                                         # sailor's stripes on the shirt
            people.pad(a, BOMBER, [y, y + 0.018], 80, 100, 2, 0.0055, 0x2C3F63)
        lapels(a, BOMBER, [0.912, 1.040, 1.160, 1.260, 1.350, 1.420, 1.440], (1.2, 1.6, 3.5, 9.0, 12.5, 16.0, 22.0), (3, 3, 4, 7, 9, 10, 9), FUCHSIA2, 0.009)
        people.pad(a, BOMBER, [0.915, 1.030, 1.140], 88.8, 91.2, 1, 0.011, SILVERY, 'metal')      # zip
        for s in (1, -1):
            people.pad(a, BOMBER, [1.000, 1.110], way(s, 34), way(s, 42), 1, 0.008, FUCHSIA2)
            for (y0, d0), (y1, d1) in (((1.000, 18), (1.070, 34)), ((1.180, 20), (1.110, 44)), ((1.060, -20), (0.995, -42)), ((1.330, -24), (1.250, -46))):
                people.crease(a, BOMBER, (y0, way(s, d0)), (y1, way(s, d1)), 0.032, 0.010, FUCHSIA)
        c, u, v, n = people.frame(BOMBER, 1.318, way(-1, 60), 0.009)                            # enamel anchor
        put = lambda x, y, h=0.004: people.add(people.add(people.add(c, u, x), v, y), n, h)
        navy = (0x223C66, 'paint')
        tube(a, [put(0, 0.016), put(0, -0.018)], 0.0030, 5, navy)
        tube(a, [put(-0.010, 0.010), put(0.010, 0.010)], 0.0024, 5, navy)
        tube(a, [put(-0.016, -0.006), put(-0.011, -0.015), put(0, -0.019), put(0.011, -0.015), put(0.016, -0.006)], (0.0010, 0.0026, 0.0032, 0.0026, 0.0010), 5, navy)
        tube(a, [put(0.0055*cos(tau*k/6), 0.0205 + 0.0055*sin(tau*k/6)) for k in range(7)], 0.0016, 4, (BRASS, 'metal'), (False, False))
    neck(a, lod, 0.95)
    people.stack(a, [(0, 1.436, -0.008, 0.104, 0.088), (0, 1.476, -0.012, 0.094, 0.086), (0, 1.468, -0.012, 0.084, 0.076)][:3 if lod == 0 else 2], (12, 6)[lod], FUCHSIA2)
    joint(a, 'head')
    skull(a, lod, 0.965)
    people.stack(a, [(0, 1.605, -0.028, 0.0795, 0.0860), (0, 1.670, -0.018, 0.0850, 0.0980), (0, 1.722, -0.012, 0.0760, 0.0900), (0, 1.752, -0.010, 0.0440, 0.0540)][::1 if lod == 0 else 3], (10, 6)[lod], 'trim', top=True, bottom=True)
    spikes = ((90, 1.700, 0.030, 0.024), (60, 1.708, 0.050, 0.020), (122, 1.706, 0.044, 0.022), (30, 1.694, 0.040, 0.004), (152, 1.692, 0.046, 0.006), (0, 1.682, 0.034, -0.012), (180, 1.684, 0.036, -0.010), (-35, 1.686, 0.040, -0.020),
              (215, 1.684, 0.038, -0.022), (-70, 1.690, 0.042, -0.026), (-108, 1.686, 0.046, -0.028), (75, 1.742, 0.060, 0.020), (118, 1.744, 0.056, 0.012), (30, 1.738, 0.052, 0.004), (160, 1.738, 0.054, 0.002), (-60, 1.738, 0.050, -0.022),
              (-125, 1.738, 0.052, -0.020), (88, 1.758, 0.058, -0.004)) if lod == 0 else ((90, 1.700, 0.040, 0.02), (20, 1.700, 0.045, 0.0), (160, 1.700, 0.045, 0.0), (-90, 1.700, 0.045, -0.02), (80, 1.745, 0.060, 0.0))
    for i, (d, y, long, sweep) in enumerate(spikes):                                             # roots dark, ends bleached, none of them agreeing
        k = 0.78 if y > 1.73 else 1.0
        k = 0.30 if y > 1.75 else k
        p = (0.076*k*cos(radians(d)), y, -0.012 + 0.090*k*sin(radians(d)))
        out_ = people.unit((cos(radians(d))*(0.8 if y < 1.73 else 0.35), 0.75 if y < 1.73 else 1.0, 0.9*sin(radians(d))*(0.8 if y < 1.73 else 0.35)))
        tip = people.add(people.add(p, out_, long), (0.35, 0.0, 1.0), 0.5*sweep)
        if lod == 0:
            tube(a, [people.add(p, out_, -0.010), people.add(p, out_, 0.35*long), tip], (0.0215, 0.0150, 0.0012), 5, 'hair', (False, False), pick=lambda i, k: 'trim' if i == 0 and k % 2 else 'hair')
        else:
            tube(a, [people.add(p, out_, -0.012), tip], (0.034, 0.002), 4, 'hair', (False, False))
    if lod:
        a.box((0, 1.554, 0.080), (0.040, 0.012, 0.012), 'stone')
    else:
        people.face(a, True, True)
        for s, ys in ((1, (1.612, 1.600)), (-1, (1.606,))):
            for y in ys:
                a.box((s*0.088, y - 0.010, -0.004), (0.006, 0.008, 0.008), SILVERY, 'metal')
        a.mesh([(0.0300, 1.6600, 0.0862), (0.0385, 1.6600, 0.0760), (0.0370, 1.6440, 0.0775), (0.0310, 1.6440, 0.0850)], [(0, 1, 2), (0, 2, 3)][::-1], 'wall')      # a scar through one eyebrow
    thigh = ((0.470, 0.012, 0.0720, 0.0780, 0.002), (0.575, 0.010, 0.0800, 0.0860, 0.002), (0.700, 0.006, 0.0880, 0.0930, 0.002), (0.912, 0.000, 0.0950, 0.1010, 0.001))
    shin = ((0.150, -0.006, 0.0620, 0.0700, 0.0), (0.200, -0.006, 0.0740, 0.0820, 0.0), (0.350, -0.004, 0.0730, 0.0800, 0.0), (0.520, 0.012, 0.0725, 0.0780, 0.0))

    def details(a, cx):
        people.stack(a, [(cx, 0.090, -0.022, 0.044, 0.056), (cx, 0.176, -0.016, 0.047, 0.056)], 8, 0x22262C)
        a.box((cx, 0.052, 0.166), (0.096, 0.040, 0.046), TEE, 'matte', 0.008)
        a.box((cx, 0.0275, 0.040), (0.114, 0.007, 0.294), 0xC4303A)
        for y, z in ((0.1370, 0.036), (0.1235, 0.058), (0.1110, 0.080), (0.0990, 0.102)):
            a.beam((cx - 0.026, y, z), (cx + 0.026, y, z), 0.009, TEE, 'matte', depth=0.010)
        a.box((cx + (0.046 if cx > 0 else -0.046), 0.135, -0.022), (0.008, 0.028, 0.028), TEE)
    for s in (-1, 1):
        trouser(a, s, lod, thigh, shin, (WORK, WORK2, WORK3), 0.0, 9 if lod == 0 else 4)
        if lod == 0:
            leg = ([(s*KNEE, 0.470, 0.012, 0.0720, 0.0780), (s*HIP, 0.700, 0.006, 0.0880, 0.0930), (s*HIP, 0.912, 0.000, 0.0950, 0.1010)], 9)
            joint(a, 'thigh', s)
            people.pad(a, leg, [0.620, 0.700, 0.760], way(s, -28), way(s, 30), 2, 0.012, WORK2)     # cargo pocket and flap
            people.pad(a, leg, [0.742, 0.776], way(s, -30), way(s, 32), 2, 0.018, WORK3)
            people.pad(a, leg, [0.480, 0.560], way(s, 62), way(s, 118), 3, 0.009, WORK3)           # double knees
            joint(a, 'shin', s)
            people.stack(a, [(s*ANKLE, 0.146, -0.006, 0.0640, 0.0720), (s*ANKLE, 0.176, -0.006, 0.0650, 0.0730)], 9, WORK3)
        plain_shoe(a, s, lod, 0x22262C, TEE, details, 0.120, 0.034)
        upper, lower = arm(a, s, lod, 0.22, 0.892, FUCHSIA)
        if lod == 0:
            people.stack(a, [(s*WRIST, 0.858, 0.030, 0.0335, 0.0375), (s*WRIST, 0.906, 0.028, 0.0365, 0.0405)], 10, FUCHSIA2, bottom=True)
            people.crease(a, lower, (1.080, way(s, 55)), (1.020, way(s, 110)), 0.026, 0.008, FUCHSIA)
        fist(a, s, lod, 0x2C3F63 if s < 0 else None, False)


# ----------------------------------------------------------------------------
# maryhill. Immaculate
# ----------------------------------------------------------------------------
MARY = {'skin': 0xB07A55, 'wall': 0x8E5D3F, 'stone': 0x99594C, 'hair': 0x8D8A88, 'trim': 0xC4C1BC, 0x9C5548: 0x99594C, 0x3A2A22: 0x2C1E15, 0xF4EFE2: 0xEFE8DA}
VIOLET, VIOLET2, VIOLET3, DINNER, DINNER2, SATIN, NIGHT, NIGHT2, NIGHT3 = 0x4B2A74, 0x3B205E, 0x65409A, 0xEDE3CC, 0xD8CCB1, 0xF6EFDF, 0x1E1D24, 0x17161C, 0x34333D
DINNERS = ([(0, 0.848, 0.000, 0.182, 0.134), (0, 0.930, 0.000, 0.177, 0.128), (0, 1.030, 0.002, 0.168, 0.120), (0, 1.120, 0.007, 0.176, 0.125), (0, 1.215, 0.010, 0.191, 0.128),
            (0, 1.305, 0.007, 0.206, 0.123), (0, 1.370, 0.001, 0.212, 0.112), (0, 1.412, -0.004, 0.190, 0.100), (0, 1.441, -0.008, 0.130, 0.087), (0, 1.460, -0.009, 0.086, 0.078)], 16)


def dastaar(a, n, turns, lod):
    """Turban tied for a wedding: folds laid one over the next from either temple to meet in a clean peak above the brow."""
    crown = ((1.628, 0.092, 0.104, -0.012), (1.668, 0.107, 0.120, -0.012), (1.715, 0.115, 0.126, -0.013), (1.762, 0.106, 0.114, -0.015), (1.796, 0.080, 0.084, -0.018), (1.814, 0.044, 0.046, -0.020))
    loops = []
    for y, rx, rz, z in crown:
        loop = []
        for k in range(n):
            t = tau*k/n
            up = max(sin(t), 0.0)
            rise = (0.040*up**3 - 0.014*max(-sin(t), 0.0))*max(0.0, (1.790 - y)/0.16)                # higher over the brow, lower at the nape
            loop.append((rx*cos(t), y + rise, z + rz*sin(t)))
        loops.append(loop)
    faces = []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            t = tau*(k + 0.5)/n
            tone = (VIOLET, VIOLET2, VIOLET, VIOLET3)[int(2.2*i + 4.0*abs(cos(t)) + 0.5) % 4]
            faces.append(([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], c, tone))
    faces += [([loops[-1][k], loops[-1][(k + 1) % n], (0.0, 1.819, -0.020)], (0, 1.7, -0.015), VIOLET) for k in range(n)]
    solid(a, faces, VIOLET)
    if lod:
        return
    for j in range(turns):                                                                      # the lapping edges, five a side
        y0, y1, reach = 1.640 + 0.019*j, 1.690 + 0.020*j, 1.012 + 0.006*j
        for s in (1, -1):
            line = []
            for i in range(7):
                t = radians(-10 + 97*i/6)
                y = y0 + (y1 - y0)*(i/6)**1.6
                w = min(range(len(crown) - 1), key=lambda m: abs((crown[m][0] + crown[m + 1][0])/2 - y + 0.018*sin(t)))
                (ya, xa, za, ca), (yb, xb, zb, cb) = crown[w], crown[w + 1]
                f = min(max((y - 0.030*max(sin(t), 0)**3 - ya)/(yb - ya), 0.0), 1.0)
                rx, rz, z = xa + (xb - xa)*f, za + (zb - za)*f, ca + (cb - ca)*f
                line.append((s*reach*rx*cos(t), y, z + reach*rz*sin(t)))
            tube(a, line, (0.0035, 0.0052, 0.0060, 0.0062, 0.0060, 0.0052, 0.0030), 4, VIOLET3 if j % 2 else VIOLET2, (False, False))
    people.stack(a, [(0, 1.655, 0.020, 0.060, 0.070), (0, 1.690, 0.020, 0.058, 0.070)], 8, 0x8E2F4C)                    # a sliver of the cloth under it


def maryhill(a, lod):
    a.asset('maryhill', lod)
    people.stack(a, [(0, 0.790, 0, 0.146, 0.110), (0, 0.900, 0, 0.162, 0.118), (0, 0.990, 0, 0.154, 0.112)][::1 if lod == 0 else 2], (10, 6)[lod], NIGHT, bottom=True)
    joint(a, 'torso')
    rings = DINNERS[0]
    people.stack(a, rings if lod == 0 else [rings[i] for i in (0, 2, 4, 6, 9)], (16, 8)[lod], DINNER, top=True, bottom=True)
    neck(a, lod)
    if lod:
        people.pad(a, DINNERS, [1.130, 1.416], 80, 100, 1, 0.006, 0xF7F3E8)
        a.box((0, 1.432, 0.096), (0.090, 0.034, 0.020), NIGHT)
    else:
        people.pad(a, DINNERS, [1.095, 1.200, 1.300, 1.370, 1.418], 74, 106, 4, 0.003, 0xF7F3E8)
        for k in (-2, -1, 1, 2):                                                                # pleats in the shirt front
            people.pad(a, DINNERS, [1.110, 1.240, 1.385], 90 + 3.6*k - 0.8, 90 + 3.6*k + 0.8, 1, 0.0055, 0xE3DDCD)
        for y in (1.150, 1.225, 1.300):
            people.slab(a, people.frame(DINNERS, y, 90, 0.004), 0.010, 0.010, 0.004, 0x23222A, 'paint', 0.003)
        lapels(a, DINNERS, [1.080, 1.170, 1.260, 1.340, 1.396, 1.430], (1.5, 5.0, 9.5, 14.0, 18.0, 28.0), (5, 13, 19, 21, 17, 12), SATIN, 0.011)      # shawl, no notch
        people.pad(a, DINNERS, [0.856, 0.960, 1.075], 88.6, 93.5, 1, 0.006, DINNER2)
        people.slab(a, people.frame(DINNERS, 1.045, 91, 0.008), 0.018, 0.018, 0.006, SATIN, 'paint', 0.005)
        for s in (1, -1):
            people.pad(a, DINNERS, [0.955, 0.972], way(s, 28), way(s, 58), 2, 0.009, DINNER2)
            for (y0, d0), (y1, d1) in (((1.050, 14), (1.120, 32)), ((1.130, -20), (1.060, -42))):
                people.crease(a, DINNERS, (y0, way(s, d0)), (y1, way(s, d1)), 0.026, 0.006, DINNER)
            # bow tie, tied by hand
            wing = [(s*0.008, 1.436, 0.094), (s*0.050, 1.456, 0.080), (s*0.054, 1.434, 0.084), (s*0.050, 1.412, 0.090), (s*0.008, 1.426, 0.099)]
            solid(a, [([wing[0], wing[1], wing[2], wing[4]], (0, 1.43, 0.0), 0x34333D), ([wing[4], wing[2], wing[3]], (0, 1.43, 0.0), None), ([wing[0], wing[1], (s*0.045, 1.452, 0.066), (s*0.008, 1.438, 0.076)], (0, 1.40, 0.08), None)], NIGHT)
        a.box((0, 1.431, 0.0975), (0.017, 0.019, 0.012), NIGHT3, 'paint', 0.003)
        people.pad(a, DINNERS, [1.292, 1.306], way(-1, 34), way(-1, 58), 2, 0.007, DINNER2)
        c, u, v, n = people.frame(DINNERS, 1.306, way(-1, 46), 0.007)                            # silk square to match, three points
        for x, h in ((-0.014, 0.022), (0.0, 0.030), (0.014, 0.024)):
            a.mesh([people.add(c, u, x - 0.011), people.add(c, u, x + 0.011), people.add(people.add(people.add(c, u, x), v, h), n, 0.006)], [(0, 1, 2)], VIOLET3 if x == 0 else VIOLET)
    people.stack(a, [(0, 1.440, -0.008, 0.076, 0.074), (0, 1.492, -0.006, 0.0625, 0.0615)], (10, 6)[lod], 0xF7F3E8)
    joint(a, 'head')
    skull(a, lod, 0.985)
    dastaar(a, (18, 8)[lod], 4, lod)
    if lod:
        people.stack(a, [(0, 1.500, 0.030, 0.050, 0.056), (0, 1.590, 0.006, 0.0815, 0.0925)], 6, 'hair', bottom=True)
        a.box((0, 1.556, 0.0985), (0.034, 0.008, 0.008), 'stone')
    else:
        people.face(a, True, True)
        # beard kept close and brushed, moustache turned up at the ends by about the width of a match
        beard = [(0, 1.488, 0.032, 0.040, 0.050), (0, 1.505, 0.026, 0.060, 0.070), (0, 1.535, 0.014, 0.0760, 0.0860), (0, 1.566, 0.006, 0.0830, 0.0915)]
        loops = [[(x + rx*cos(radians(-28 + 236*k/12)), y, z + rz*sin(radians(-28 + 236*k/12))) for k in range(13)] for x, y, z, rx, rz in beard]
        faces = []
        for i, (p, q) in enumerate(zip(loops, loops[1:])):
            faces += [([p[k], p[k + 1], q[k + 1], q[k]], (0, 1.54, 0.0), 'trim' if (k in (5, 6) and i < 2) or (k + 2*i) % 5 == 0 else 'hair') for k in range(12) if not (i == 2 and k in (5, 6))]
        faces += [([loops[0][k], loops[0][k + 1], (0, 1.500, 0.010)], (0, 1.58, 0.01), 'hair') for k in range(12)]
        solid(a, faces, 'hair')
        for s in (1, -1):
            people.stack(a, [(s*0.0800, 1.560, 0.012, 0.0060, 0.0200), (s*0.0815, 1.640, 0.006, 0.0060, 0.0160)], 5, 'hair', top=True, bottom=True)
            tube(a, [(s*0.001, 1.5755, 0.0960), (s*0.018, 1.5745, 0.0965), (s*0.034, 1.5690, 0.0860), (s*0.046, 1.5735, 0.0730)], (0.0052, 0.0074, 0.0052, 0.0010), 5, 'hair', (True, False), pick=lambda i, k: 'trim' if (i + k) % 3 == 0 else 'hair')
    thigh = ((0.470, 0.012, 0.0660, 0.0725, 0.010), (0.570, 0.010, 0.0720, 0.0785, 0.010), (0.700, 0.006, 0.0810, 0.0870, 0.009), (0.912, 0.000, 0.0920, 0.0980, 0.002))
    shin = ((0.098, -0.004, 0.0600, 0.0760, 0.011), (0.180, -0.006, 0.0600, 0.0715, 0.011), (0.340, -0.005, 0.0620, 0.0690, 0.011), (0.520, 0.012, 0.0655, 0.0715, 0.010))

    def details(a, cx):
        a.box((cx, 0.058, 0.156), (0.090, 0.036, 0.050), 0x4A2A1C, 'paint', 0.008)                # tan on the toe and heel, cream between
        a.box((cx, 0.070, -0.080), (0.080, 0.062, 0.034), 0x4A2A1C, 'paint')
        a.box((cx, 0.0275, 0.040), (0.110, 0.006, 0.282), 0x8A6038)
        for y, z in ((0.1060, 0.058), (0.0960, 0.082), (0.0860, 0.106)):
            a.beam((cx - 0.024, y, z), (cx + 0.024, y, z), 0.008, 0x4A2A1C, 'matte', depth=0.010)
    for s in (-1, 1):
        trouser(a, s, lod, thigh, shin, (NIGHT, NIGHT2, NIGHT3), 0.0050)
        if lod == 0:                                                                          # satin down the outside
            for part, cx0, cx1, rows in (('thigh', KNEE, HIP, thigh), ('shin', ANKLE, KNEE, shin)):
                joint(a, part, s)
                line = []
                for y, z, rx, rz, fold in rows:
                    x = cx0 + (cx1 - cx0)*(y - rows[0][0])/(rows[-1][0] - rows[0][0]) + rx*0.955
                    line.append(((s*(x + 0.0025), y, z), (s, 0.0, 0.0)))
                people.ribbon(a, line, 0.016, 0.006, 0x4A4955)
        plain_shoe(a, s, lod, 0xEBE0C6, 0x3A2318, details, 0.112, 0.030)
        upper, lower = arm(a, s, lod, 0.06, 0.886, DINNER, folds=((1.330, 95, 1.285, 55), (1.200, 60, 1.160, 100)))
        if lod == 0:
            people.stack(a, [(s*WRIST, 0.864, 0.030, 0.0335, 0.0375), (s*WRIST, 0.900, 0.029, 0.0360, 0.0400)], 10, 0xF7F3E8, bottom=True)
            people.slab(a, ((s*(WRIST + 0.034), 0.876, 0.030), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.010, 0.010, 0.004, BRASS, 'metal', 0.003)
            for y in (0.905, 0.920, 0.935):
                people.slab(a, people.frame(lower, y, way(s, -35), 0.002), 0.009, 0.009, 0.004, SATIN, 'paint', 0.003)
        fist(a, s, lod, None, False)


def create(a):
    for lod in (0, 1):
        senga(Fixed(a, SENGA), lod)
        rafferty(Fixed(a, RAFF), lod)
        donnie(Fixed(a, DONNIE), lod)
        aggie(Fixed(a, AGGIE), lod)
        maryhill(Fixed(a, MARY), lod)
    portraitsenga(Fixed(a, SENGA))
    portraitrafferty(Fixed(a, RAFF))
