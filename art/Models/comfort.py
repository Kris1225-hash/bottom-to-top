from pathlib import Path
import runpy
from types import SimpleNamespace

# Both original rigs are part of this editable source pack.
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
"""Hard Shoulder FM · group 86 · comfort. Comfort Addo, Reg Odell and Imogen Last, and the only Cairn Six any of them can agree on.

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way they face. Expects two module level names, people and
portraits, holding the functions of art/Models/people.py and art/Models/portraits.py. Every colour is fixed.

  comfort reg imogen                               levels 0 1, the 13 parts of walker0 on walker0's pivots
  portraitcomfort portraitreg portraitimogen       level 0, parts head eyes closed on (0, 1.50, -0.005)

COATS     knee length and cut in three. The torso part carries the coat to y 0.862. Below that each thigh carries its own half of
          the skirt, lined, lapping past the middle front and back, so it opens over a stride and folds over a lap.
          Hems: comfort 0.505, reg 0.478, imogen 0.488. The women lap right over left, reg left over right.
HANDS     hang loose, hollow round an axis along Z through (+-0.269, 0.750), z 0.010 to 0.086. The wrist is (+-0.283, 0.868, 0.030)
          Imogen's are half closed, ready for an umbrella handle on that axis.
FOB       on comfort's torso part, face centre (0, 1.228, 0.199) looking +Z, 0.038 x 0.062
"""
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012

KINGFISHER, BRASS, SILVERY, INK = 0x0C7FA3, 0xC9A24A, 0xB7C0C2, 0x1C2026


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
    """Bent tapering form through a line of points. r is a radius for each point. pick(segment, facet) colours it."""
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
    for on, loop, inner, i in ((ends[0], loops[0], loops[1], 0), (ends[1], loops[-1], loops[-2], m - 2)):
        if on:
            faces.append((loop, centre(inner), pick(i, 0) if pick else None))
    solid(a, faces, key)


# ----------------------------------------------------------------------------
# cloth
# ----------------------------------------------------------------------------
def finer(rows, m):
    """The same profile resampled to m rings."""
    out = []
    for i in range(m):
        y = rows[0][1] + (rows[-1][1] - rows[0][1])*i/(m - 1)
        k = 0
        while k < len(rows) - 2 and y > rows[k + 1][1]:
            k += 1
        out.append(people.mix(rows[k], rows[k + 1], min(max((y - rows[k][1])/(rows[k + 1][1] - rows[k][1]), 0.0), 1.0)))
    return out


def puffed(a, rows, n, amp, col, top=False, bottom=False):
    """Diamond quilting: neighbouring points stand in and out by turns, and the skin is split along the proud diagonals."""
    loops = []
    for i, (x, y, z, rx, rz) in enumerate(rows):
        g = [1 + (amp if (i + k) % 2 else -amp) for k in range(n)]
        loops.append([(x + g[k]*rx*cos(tau*(k + 0.5)/n), y, z + g[k]*rz*sin(tau*(k + 0.5)/n)) for k in range(n)])
    people.loft(a, loops, col, top=top, bottom=bottom)


def skirt(a, s, lod, rows, col, lining, over, amp=0.0, n=11):
    """Half a coat skirt on one thigh. rows (y, z, rx, rz) from the hem. over says whether this half lies on top at the middle."""
    n, lap = n if lod == 0 else 4, 0.020
    rows = rows if lod == 0 else (rows[0], rows[-1])

    def shell(inset):
        out = []
        for i, (y, z, rx, rz) in enumerate(rows):
            proud = 0.005 if over else 0.0
            loop = [(-lap*s, y, z - rz + inset - proud)]
            for k in range(n + 1):
                t = radians(-90 + 180*k/n)
                g = 1 + (amp if (i + k) % 2 else -amp) if inset == 0 and 0 < k < n else 1.0
                loop.append((s*(g*rx - inset)*cos(t), y, z + (g*rz - inset + (proud if k in (0, n) else 0.0))*sin(t)))
            loop.append((-lap*s, y, z + rz - inset + proud))
            out.append(loop if s > 0 else loop[::-1])
        return out
    skin = shell(0.0)
    people.loft(a, skin, col, wrap=False)
    if lod:
        return
    inner = shell(0.008)
    people.loft(a, [loop[::-1] for loop in inner[::2] + ([] if len(inner) % 2 else inner[-1:])], lining, wrap=False)
    faces = [([p[k], p[k + 1], q[k + 1], q[k]], (0, rows[1][0], 0), None) for p, q in ((skin[0], inner[0]),) for k in range(len(p) - 1)]
    for k, c in ((0, 1), (-1, -2)):                                                            # bound edges down the front and the vent
        faces += [([p[k], q[k], v[k], u[k]], centre([p[c], q[c]]), None) for p, q, u, v in zip(skin, skin[1:], inner, inner[1:])]
    solid(a, faces, col)


def sleeve(s, wide, low, n=10):
    """Upper and lower sleeve for the side s, as profiles that pads and creases can be laid on."""
    k = 1.0 + wide
    top = [(s*ELBOW, 1.080, 0.004, 0.0465*k, 0.0505*k), (s*(ELBOW - 0.003), 1.130, 0.004, 0.0500*k, 0.0540*k), (s*(ELBOW - 0.006), 1.185, 0.002, 0.0495*k, 0.0545*k), (s*(SHOULDER + 0.008), 1.265, 0.000, 0.0545*k, 0.0595*k),
           (s*(SHOULDER - 0.016), 1.342, -0.002, 0.0605*k, 0.0645*k), (s*(SHOULDER - 0.034), 1.392, -0.003, 0.0545*k, 0.0585*k), (s*(SHOULDER - 0.054), 1.424, -0.005, 0.036, 0.042)]
    end = [(s*WRIST, low, 0.030, 0.0385*k, 0.0425*k), (s*(ELBOW + 0.010), 0.918, 0.026, 0.0395*k, 0.0435*k), (s*(ELBOW + 0.007), 0.985, 0.018, 0.0420*k, 0.0465*k), (s*(ELBOW + 0.003), 1.050, 0.010, 0.0465*k, 0.0510*k),
           (s*ELBOW, 1.112, 0.004, 0.0475*k, 0.0515*k)]
    return (top, n), (end, n)


def arm(a, s, lod, wide, low, col, amp=0.0, folds=((1.325, 95, 1.270, 50), (1.330, -95, 1.268, -48), (1.210, 60, 1.165, 105))):
    """Sleeve in two parts, quilted when amp is given. Leaves the forearm selected and returns both profiles."""
    upper, lower = sleeve(s, wide, low, 10 if lod == 0 else 5)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [upper[0][0], upper[0][4], upper[0][6]], 5, col, top=True)
        joint(a, 'forearm', s)
        people.cloth(a, [lower[0][0], lower[0][4]], 5, col)
        return upper, lower
    if amp:
        puffed(a, finer(upper[0], 10), 10, amp, col, top=True)
        joint(a, 'forearm', s)
        puffed(a, finer(lower[0], 7), 10, amp, col)
        return upper, lower
    people.cloth(a, upper[0], 10, col, top=True)
    for y0, d0, y1, d1 in folds:
        people.crease(a, upper, (y0, way(s, d0)), (y1, way(s, d1)), 0.024, 0.007, col)
    joint(a, 'forearm', s)
    people.cloth(a, lower[0], 10, col)
    return upper, lower


# ----------------------------------------------------------------------------
# bodies
# ----------------------------------------------------------------------------
def hand(a, s, lod, palm='skin', tips=None, curl=0.0, nails=None):
    """Four fingers and a thumb. curl 0 hangs easy, 1 closes round a handle. tips is a second colour past the first knuckle."""
    w, tips = WRIST, tips or palm
    if lod:
        people.stack(a, [(s*(w + 0.004), 0.785, 0.047, 0.019, 0.040), (s*w, 0.868, 0.030, 0.025, 0.030)], 5, palm, bottom=True)
        a.box((s*(w - 0.004), 0.748, 0.050), (0.036, 0.076, 0.076), tips)
        return
    people.stack(a, [(s*(w + 0.004), 0.780, 0.047, 0.0165, 0.040), (s*(w + 0.004), 0.814, 0.044, 0.0205, 0.0395), (s*w, 0.872, 0.030, 0.0245, 0.0290)], 8, palm, bottom=True)
    colour = lambda i, k: palm if i == 0 else tips
    for z, r, up in ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008)):
        loose = [(w + 0.004, 0.792 + 0.4*up), (w + 0.008, 0.758 + up, ), (w + 0.001, 0.730 + up), (w - 0.013, 0.708 + up)]
        shut = [(w + 0.004, 0.790 + 0.4*up), (w + 0.009, 0.757 + up), (w - 0.011, 0.733 + up), (w - 0.033, 0.744 + up)]
        line = [(s*(p[0] + (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, z + 0.002*i*(1 - curl)) for i, (p, q) in enumerate(zip(loose, shut))]
        tube(a, line, (1.02*r, r, 0.94*r, 0.72*r), 5, palm, (False, True), side=(0, 0, 1), pick=colour)
        if nails:
            d = people.unit(people.sub(line[3], line[2]))
            out_ = people.unit(people.add((s, 0.0, 0.0), d, -s*d[0]))
            c = people.add(line[3], out_, 0.80*r)
            a.mesh([people.add(people.add(c, d, i*0.0050), (0, 0, 1), j*0.0044) for i, j in ((-1, -1), (-1, 1), (1, 0.8), (1, -0.8))], [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], nails, 'paint')
    loose, shut = [(0.004, 0.842, 0.058), (0.012, 0.812, 0.083), (0.017, 0.784, 0.094), (0.019, 0.758, 0.092)], [(0.004, 0.842, 0.058), (0.015, 0.812, 0.088), (0.026, 0.780, 0.097), (0.031, 0.754, 0.088)]
    line = [(s*(w - p[0] - (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, p[2] + (q[2] - p[2])*curl) for p, q in zip(loose, shut)]
    tube(a, line, (0.0135, 0.0125, 0.0105, 0.0080), 5, palm, (False, True), pick=colour)


def leg(a, s, lod, thigh, shin, col, dark):
    """thigh and shin are rows (y, z, rx, rz) from the bottom."""
    for part, x0, x1, rows in (('thigh', KNEE, HIP, thigh), ('shin', ANKLE, KNEE, shin)):
        joint(a, part, s)
        rows = rows if lod == 0 else (rows[0], rows[-1])
        people.stack(a, [(s*(x0 + (x1 - x0)*(y - rows[0][0])/(rows[-1][0] - rows[0][0])), y, z, rx, rz) for y, z, rx, rz in rows], (9, 5)[lod], col)
    if lod == 0:
        people.crease(a, ([(s*ANKLE, y, z, rx, rz) for y, z, rx, rz in shin], 9), (0.400, way(s, -70)), (0.330, way(s, -112)), 0.024, 0.007, dark)


def neck(a, lod, r=1.0):
    people.stack(a, [(0, 1.380, -0.008, 0.054*r, 0.057*r), (0, 1.530, 0.000, 0.0455*r, 0.050*r)], 8 if lod == 0 else 4, 'skin')


def skull(a, lod, k=1.0, long=0.0):
    """The common head, k across, long pulls the chin down. n 8 so people.face still sits on it."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)


def ringlet(a, s, c, r, wire, segs, n, turn=0.6):
    """Hoop earring hanging from the lobe, turned a little towards whoever she is talking to."""
    u = (s*sin(turn), 0.0, cos(turn))
    tube(a, [people.add(people.add(c, u, r*sin(tau*k/segs)), (0, 1, 0), r*cos(tau*k/segs)) for k in range(segs + 1)], wire, n, (0xE3B04B, 'metal'), (False, False), side=people.cross(u, (0, 1, 0)))


# ----------------------------------------------------------------------------
# comfort
# ----------------------------------------------------------------------------
COMFORT = {'skin': 0x6A4030, 'wall': 0x4C2B20, 'stone': 0x8E3B3E, 'hair': 0xD5D3CC, 'trim': 0xEFEDE6, 0x9C5548: 0x8E3B3E, 0x3A2A22: 0x2A1810, 0xF4EFE2: 0xEDE6D8}
MUSTARD, MUSTARD2, MUSTARD3, PLUM, PLUM2, CLEAN, CLEAN2, TORTOISE = 0xD9982B, 0xB87C1E, 0xE8AE48, 0x33283A, 0x281F2F, 0xF4F5F1, 0xD9DEDC, (0x7A4A22, 0xA56F35, 0x52301A)
PUFFER = ([(0, 0.862, 0.000, 0.206, 0.160), (0, 0.950, 0.002, 0.202, 0.158), (0, 1.048, 0.008, 0.195, 0.154), (0, 1.155, 0.015, 0.200, 0.163), (0, 1.212, 0.014, 0.206, 0.166),
           (0, 1.322, 0.004, 0.214, 0.150), (0, 1.368, -0.002, 0.214, 0.136), (0, 1.405, -0.006, 0.198, 0.118), (0, 1.434, -0.008, 0.146, 0.100), (0, 1.458, -0.009, 0.096, 0.086)], 16)


def goggles(a, c, v, n, w, h, gap, bar, thick, tail):
    """Heavy square glasses parked on top of a head. c is the bridge, v runs up the lenses, n looks out of them."""
    P = lambda x, y, d=0.0: people.add(people.add(people.add(c, (1, 0, 0), x), v, y), n, d)
    for s in (1, -1):
        x0, x1 = s*gap/2, s*(gap/2 + w)
        edge = [(x0, -0.42*h), (x1 - s*0.12*w, -0.52*h), (x1, -0.30*h), (x1, 0.50*h), (x0, 0.44*h)]
        inner = [((x0 + x1)/2 + (x - (x0 + x1)/2)*(1 - 2*bar/w), y*(1 - 2*bar/h)) for x, y in edge]
        faces = []
        for k in range(5):
            j, tone = (k + 1) % 5, (TORTOISE[(2*k + (s > 0)) % 3], 'paint')
            faces += [([P(*edge[k], thick), P(*edge[j], thick), P(*inner[j], thick), P(*inner[k], thick)], c, tone), ([P(*edge[k], thick), P(*edge[j], thick), P(*edge[j], -thick), P(*edge[k], -thick)], P((x0 + x1)/2, 0), tone),
                      ([P(*edge[k], -thick), P(*edge[j], -thick), P(*inner[j], -thick), P(*inner[k], -thick)], P((x0 + x1)/2, 0, 0.05), tone)]
        solid(a, faces, 'hair')
        solid(a, [([P(*p, 0.35*thick) for p in inner], P((x0 + x1)/2, 0, -0.05), None)], (0x7F9AA0, 'paint'))
        tube(a, [P(x1 - s*0.004, 0.10*h, -0.3*thick), people.mix(P(x1, 0.10*h), (s*tail[0], tail[1], tail[2]), 0.45), (s*tail[0], tail[1], tail[2])], (0.9*bar, 0.75*bar, 0.6*bar), 4, (TORTOISE[0], 'paint'), (True, True))
    a.beam(P(-gap/2 - 0.002, 0.12*h, 0.0), P(gap/2 + 0.002, 0.12*h, 0.0), 1.3*thick, TORTOISE[1], 'paint', depth=1.2*bar)


def scarf(a, lod):
    """Twice round and one end down the front, in the exact blue."""
    if lod:
        people.stack(a, [(0, 1.398, 0.002, 0.120, 0.118), (0, 1.440, -0.002, 0.126, 0.122), (0, 1.492, -0.004, 0.076, 0.076)], 7, KINGFISHER)
        people.pad(a, PUFFER, [1.130, 1.420], 52, 70, 1, 0.022, KINGFISHER)
        return
    deep, light = 0x096582, 0x2B9BBC
    for y, rx, rz, z, r, tilt, ph in ((1.424, 0.098, 0.104, 0.000, 0.031, 0.014, 0.4), (1.462, 0.082, 0.082, -0.002, 0.028, -0.012, 2.1)):
        line = [(rx*cos(tau*k/14 + ph), y + tilt*sin(tau*k/14 + ph), z + rz*sin(tau*k/14 + ph)) for k in range(15)]
        tube(a, line, [r*(1 + 0.10*sin(5*tau*k/14)) for k in range(14)] + [r], 7, KINGFISHER, (False, False), 0.86, side=(0, 1, 0), pick=lambda i, k: deep if (k + i//3) % 5 == 0 else light if (k + i//4) % 7 == 2 else KINGFISHER)
    rows = [1.108, 1.190, 1.270, 1.350, 1.410]
    people.pad(a, PUFFER, rows, 50, 71, 3, 0.022, KINGFISHER)
    for y in (1.128, 1.150):
        people.pad(a, PUFFER, [y, y + 0.009], 49.5, 71.5, 2, 0.026, deep)
    for k in range(6):                                                                          # tassels
        p, q = people.frame(PUFFER, 1.106, 52 + 3.4*k, 0.014)[0], people.frame(PUFFER, 1.066 - 0.004*(k % 2), 52 + 3.4*k, 0.016)[0]
        tube(a, [p, q], (0.0050, 0.0066), 4, light if k % 2 else KINGFISHER, (False, True))


def comfort_torso(a, lod):
    joint(a, 'torso')
    rings, n = PUFFER
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 6, 9)], 9, MUSTARD, top=True, bottom=True)
        neck(a, lod)
        scarf(a, lod)
        people.pad(a, PUFFER, [0.866, 1.380], 87, 93, 1, 0.006, MUSTARD2)
        people.slab(a, people.frame(PUFFER, 1.232, 90, 0.004), 0.040, 0.064, 0.020, 0xC8261E, 'paint', 0.004)
        return
    puffed(a, finer(rings, 15), 18, 0.021, MUSTARD, top=True, bottom=True)
    neck(a, lod, 1.04)
    people.pad(a, PUFFER, [0.866, 0.960, 1.050, 1.155, 1.250, 1.340, 1.400], 85, 95, 1, 0.010, MUSTARD2)            # storm flap and its poppers
    for y in (0.900, 1.000, 1.100, 1.325):
        people.slab(a, people.frame(PUFFER, y, 90, 0.010), 0.015, 0.015, 0.004, BRASS, 'metal', 0.004)
    people.hoop(a, PUFFER, 0.858, 0.878, 0.008, MUSTARD2)                                      # bound edge where the skirt begins
    for s in (1, -1):
        people.pad(a, PUFFER, [0.915, 1.020], way(s, 30), way(s, 36), 1, 0.012, MUSTARD2)        # pockets she keeps contracts in
        people.pad(a, PUFFER, [0.905, 0.916], way(s, 29), way(s, 58), 2, 0.010, MUSTARD2)
    scarf(a, lod)
    ribbon = 0x23303A
    for d0, d1 in ((75, 88.6), (104, 91.4)):                                                    # the fob on its ribbon
        line = []
        for y, d in ((1.396, d0), (1.330, d0 + 0.45*(d1 - d0)), (1.262, d1)):
            p, _, _, m = people.frame(PUFFER, y, d, 0.016)
            line.append((p, m))
        people.ribbon(a, line, 0.009, 0.006, ribbon)
    c, u, v, m = people.frame(PUFFER, 1.228, 90, 0.010)
    people.slab(a, (c, u, v, m), 0.038, 0.062, 0.016, 0xC8261E, 'paint', 0.005)
    for y, w, key in ((0.012, 0.016, 0xF0EDE2), (-0.008, 0.012, INK)):
        people.slab(a, (people.add(people.add(c, v, y), m, 0.015), u, v, m), w, w, 0.003, key, 'paint', 0.003)
    a.box(people.add(people.add(c, v, 0.036), m, 0.008), (0.014, 0.012, 0.006), SILVERY, 'metal')


def comfort_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 1.035)
    crop = [(0, 1.598, -0.030, 0.0825, 0.0875), (0, 1.648, -0.021, 0.0880, 0.0985), (0, 1.690, -0.013, 0.0870, 0.0965), (0, 1.724, -0.010, 0.0730, 0.0840), (0, 1.750, -0.009, 0.0430, 0.0520)]
    if lod:
        people.stack(a, [crop[0], crop[2], crop[4]], 8, 'hair', top=True, bottom=True)
        a.box((0, 1.554, 0.082), (0.044, 0.012, 0.012), 0x8E3B3E)
        for s in (1, -1):
            a.box((s*0.036, 1.728, 0.066), (0.056, 0.030, 0.022), TORTOISE[0], 'paint')
        return
    puffed(a, finer(crop, 7), 16, 0.016, 'hair', top=True, bottom=True)                         # cropped so close it catches the light
    people.face(a, True, True)
    goggles(a, (0, 1.7260, 0.0740), people.unit((0, 0.66, -0.75)), people.unit((0, 0.75, 0.66)), 0.056, 0.042, 0.018, 0.0075, 0.0055, (0.0925, 1.668, -0.030))
    a.box((0, 1.5535, 0.0860), (0.030, 0.0045, 0.003), 0xF3EBDD)                                # and there are the teeth
    for s in (1, -1):
        ringlet(a, s, (s*0.0915, 1.5680, -0.004), 0.0200, 0.0024, 8, 4)


def trainer(a, s, lod):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.056, 0.042), (0.096, 0.112, 0.270), CLEAN)
        return
    people.shoe(a, cx, 0, CLEAN, CLEAN2, collar=0.128, st=0.038)
    people.stack(a, [(cx, 0.112, -0.022, 0.0440, 0.0560), (cx, 0.142, -0.022, 0.0465, 0.0580), (cx, 0.140, -0.022, 0.0380, 0.0490)], 8, CLEAN2)      # padded collar
    a.box((cx, 0.060, 0.158), (0.098, 0.040, 0.050), CLEAN, 'matte', 0.010)
    a.box((cx, 0.0180, 0.040), (0.116, 0.007, 0.296), 0xC3CBCA)
    a.box((cx, 0.104, -0.088), (0.040, 0.050, 0.012), KINGFISHER)
    for y, z in ((0.1240, 0.044), (0.1125, 0.068), (0.1010, 0.092), (0.0900, 0.116)):
        a.beam((cx - 0.028, y, z), (cx + 0.028, y, z), 0.011, CLEAN2, 'matte', depth=0.011)
    for d in (-1, 1):
        a.beam((cx + d*0.0495, 0.050, 0.030), (cx + d*0.0475, 0.094, 0.004), 0.006, CLEAN2, 'matte', depth=0.018)


def comfort(a, lod):
    a.asset('comfort', lod)
    people.stack(a, [(0, 0.780, 0, 0.158, 0.120), (0, 0.880, 0, 0.180, 0.134), (0, 0.980, 0, 0.170, 0.126)][::1 if lod == 0 else 2], (10, 6)[lod], PLUM, bottom=True)
    comfort_torso(a, lod)
    comfort_head(a, lod)
    hem = ((0.505, 0.004, 0.213, 0.164), (0.560, 0.004, 0.212, 0.163), (0.615, 0.003, 0.210, 0.161), (0.670, 0.002, 0.208, 0.159), (0.725, 0.001, 0.206, 0.157), (0.780, 0.000, 0.203, 0.154),
           (0.835, 0.000, 0.197, 0.149), (0.890, 0.000, 0.190, 0.143), (0.940, 0.000, 0.180, 0.135))
    thigh = ((0.470, 0.012, 0.0700, 0.0760), (0.600, 0.010, 0.0780, 0.0840), (0.750, 0.005, 0.0850, 0.0920), (0.912, 0.000, 0.0880, 0.0980))
    shin = ((0.118, -0.004, 0.0470, 0.0560), (0.200, -0.006, 0.0520, 0.0610), (0.340, -0.006, 0.0640, 0.0710), (0.520, 0.012, 0.0680, 0.0740))
    for s in (-1, 1):
        leg(a, s, lod, thigh, shin, PLUM, PLUM2)
        joint(a, 'thigh', s)
        skirt(a, s, lod, hem, MUSTARD, MUSTARD2, s > 0, 0.018)
        trainer(a, s, lod)
        upper, lower = arm(a, s, lod, 0.36, 0.880, MUSTARD, 0.026)
        if lod == 0:
            people.stack(a, [(s*WRIST, 0.862, 0.030, 0.0400, 0.0445), (s*WRIST, 0.892, 0.029, 0.0440, 0.0485), (s*WRIST, 0.912, 0.027, 0.0410, 0.0450)], 10, MUSTARD2, bottom=True)
        hand(a, s, lod, nails=0xE3B04B)


# ----------------------------------------------------------------------------
# portrait tools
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
    """Line drawn on a face. w is half its width at each point, measured across the line whichever way it runs."""
    for (x0, y0), (x1, y1), w0, w1 in zip(pts, pts[1:], w, w[1:]):
        d = sqrt((x1 - x0)**2 + (y1 - y0)**2)
        nx, ny = (y0 - y1)/d, (x1 - x0)/d
        portraits.out(a, [O(x0 - nx*w0, y0 - ny*w0, proud), O(x1 - nx*w1, y1 - ny*w1, proud), O(x1 + nx*w1, y1 + ny*w1, proud), O(x0 + nx*w0, y0 + ny*w0, proud)], BACK, key)


def table(rows, t):
    if t <= rows[0][0]:
        return rows[0][1]
    for (a, u), (b, v) in zip(rows, rows[1:]):
        if t <= b:
            return u + (v - u)*(t - a)/(b - a)
    return rows[-1][1]


def on_head(lv, y, th, lift):
    """Point on the head at height y, th round from the nose towards +X, standing lift off the skin."""
    l, s, c = portraits.between(lv, y), sin(th), cos(th)
    return ((l[1] + lift)*s*(1 - l[4]*max(c, 0.0)**2), y, portraits.CZ + ((l[2] if c >= 0 else l[3]) + lift)*c)


def scalp(a, lv, line, n, m, lift, amp, col, crown=1.768, top=1.7495):
    """Close hair from a hairline to the crown. line gives (degrees from the nose, height). It starts flush, so it has no step."""
    loops = []
    for i in range(m + 1):
        loop = []
        for k in range(n):
            th = pi/2 - tau*(k + 0.5)/n
            foot = table(line, abs(((th + pi) % tau) - pi)*180/pi)
            y = foot + (top - foot)*i/m
            h = 0.0012 if i == 0 else lift*min(1.0, 0.45 + 0.30*i) + (amp if (i + k) % 2 else -amp)
            loop.append(on_head(lv, y, th, h))
        loops.append(loop)
    for f, up in ((0.62, 0.62), (0.26, 0.93)):
        loops.append([(p[0]*f, top + (crown - top)*up, portraits.CZ + (p[2] - portraits.CZ)*f) for p in loops[m]])
    people.loft(a, loops, col, top=True)


def grin(a, O, w, lift, drop, lip, gap=0.0, y=1.5660, up=0.0058, down=0.0082, teeth=0xF3EBDD):
    """Open smile: dark behind, upper teeth, and two lips with a rounded edge. w is half its width, lift raises the corners."""
    ts = (-1.0, -0.62, -0.22, 0.22, 0.62, 1.0)
    U = lambda t: y + 0.0010 + (lift - 0.0010)*t*t
    L = lambda t: y - drop + (lift + drop)*t*t
    for t, u in zip(ts, ts[1:]):
        row = lambda f0, h0, f1, h1: portraits.out(a, [O(w*t, f0(t), h0), O(w*u, f0(u), h0), O(w*u, f1(u), h1), O(w*t, f1(t), h1)], BACK, lip)
        dark = [O(w*t, L(t), 0.0046), O(w*u, L(u), 0.0046), O(w*u, U(u), 0.0046), O(w*t, U(t), 0.0046)]
        portraits.out(a, dark[1:] if t == -1 else [dark[0], dark[1], dark[3]] if u == 1 else dark, BACK, 0x2A1214)      # closes to a point each side
        tall, deep = lambda t: up*(1 - 0.85*t*t) - (0.0012 if abs(t) < 0.3 else 0.0), lambda t: down*(1 - 0.85*t*t)
        row(U, 0.0056, lambda t: U(t) + 0.5*tall(t), 0.0076)
        row(lambda t: U(t) + 0.5*tall(t), 0.0076, lambda t: U(t) + tall(t), 0.0020)
        row(L, 0.0056, lambda t: L(t) - 0.5*deep(t), 0.0084)
        row(lambda t: L(t) - 0.5*deep(t), 0.0084, lambda t: L(t) - deep(t), 0.0020)
    if teeth:
        for s in (1, -1):
            xs = [gap/2, 0.30*w, 0.55*w, 0.78*w]
            low = lambda x: max(U(x/w) - 0.0066 + 0.0030*(x/w)**2, L(x/w) + 0.0006)
            for p, q in zip(xs, xs[1:]):
                portraits.out(a, [O(s*p, low(p), 0.0058), O(s*q, low(q), 0.0058), O(s*q, U(q/w), 0.0058), O(s*p, U(p/w), 0.0058)], BACK, teeth)
            for x in xs[1:3]:
                stroke(a, O, [(s*x, low(x)), (s*x, U(x/w))], (0.0002, 0.0002), 0.0064, 0xB9AB98)


def portraitcomfort(a):
    P = dict(wide=1.055, cheek=0.0060, jaw=0.0035, chin=0.0020, taper=0.78, soft=0.0045, lines=True, smile=(0.0040, 0.0040), lipw=0.0170, full=0.0040, iris=0x3B2113,
             brows=(0.0040, 0.0008), browy=1.6500, browtilt=0.0018, browth=0.0058, browkey=(0xB9B4AA, 'matte'), nose=(0.0400, 0.0185, 0.0225), eyeopen=0.98, eyelift=0.0020, gaze=0.0004)
    lv, O = bare_face(a, 'portraitcomfort', P)
    scalp(a, lv, ((0, 1.7130), (25, 1.7110), (48, 1.7000), (66, 1.6800), (78, 1.6420), (86, 1.6120), (94, 1.6420), (112, 1.6480), (126, 1.6080), (150, 1.5800), (180, 1.5750)), 40, 11, 0.0078, 0.0011, 'hair')
    grin(a, O, 0.0300, 0.0088, 0.0108, 'stone', 0.0034)                                          # the gap, and no intention of hiding it
    dark, warm, glow = 0x4C2B20, 0x7C4C38, 0x8A5741
    for s in (1, -1):
        swell(a, O, [(s*0.0330, 1.5900), (s*0.0480, 1.5830), (s*0.0660, 1.5930), (s*0.0640, 1.6080), (s*0.0440, 1.6060)], 0.0088, warm, glow)
        stroke(a, O, [(s*0.0225, 1.5985), (s*0.0330, 1.5880), (s*0.0385, 1.5760), (s*0.0370, 1.5660)], (0.0003, 0.0010, 0.0011, 0.0003), 0.0024, dark)      # laughing since 1971
        patch(a, O, [(s*0.0165, 1.6265), (s*0.0300, 1.6300), (s*0.0455, 1.6275), (s*0.0465, 1.6370), (s*0.0310, 1.6415), (s*0.0175, 1.6345)], 0.0016, 0x7D3F4C)
        stroke(a, O, [(s*0.0165, 1.6350), (s*0.0305, 1.6420), (s*0.0470, 1.6378)], (0.0003, 0.0008, 0.0003), 0.0024, dark)
        stroke(a, O, [(s*0.0190, 1.6106), (s*0.0315, 1.6068), (s*0.0440, 1.6108)], (0.0003, 0.0010, 0.0003), 0.0020, dark)
        for y0, y1 in ((1.6245, 1.6315), (1.6195, 1.6205), (1.6150, 1.6090)):
            stroke(a, O, [(s*0.0500, y0), (s*0.0615, y1)], (0.0006, 0.0003), 0.0020, dark)
        patch(a, O, [(s*0.0050, 1.5990), (s*0.0118, 1.5982), (s*0.0108, 1.6010), (s*0.0060, 1.6014)], 0.0052, 0x2C1610)
        stroke(a, O, [(s*0.0070, 1.6560), (s*0.0062, 1.6470)], (0.0005, 0.0003), 0.0018, dark)
        ringlet(a, s, (s*(portraits.between(lv, 1.62)[1] + 0.0130), 1.5640, -0.0180), 0.0225, 0.0022, 14, 5)
    for y, w in ((1.6720, 0.034), (1.6805, 0.028)):
        stroke(a, O, [(-w, y - 0.0012), (-0.3*w, y + 0.0016), (0.4*w, y + 0.0008), (w, y - 0.0016)], (0.0002, 0.0007, 0.0007, 0.0002), 0.0018, dark)
    swell(a, O, [(-0.0130, 1.5440), (0.0, 1.5395), (0.0130, 1.5440), (0.0090, 1.5505), (-0.0090, 1.5505)], 0.0050, 0x74483A)       # chin
    goggles(a, (0, 1.7360, 0.0800), people.unit((0, 0.70, -0.714)), people.unit((0, 0.714, 0.70)), 0.060, 0.046, 0.019, 0.0080, 0.0058, (0.0985, 1.6660, -0.0320))
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# reg
# ----------------------------------------------------------------------------
REG = {'skin': 0xE2B79A, 'wall': 0xC08F74, 'stone': 0xB4776A, 'hair': 0xB9BDBD, 'trim': 0xDDE0DE, 0x9C5548: 0xB4776A, 0x3A2A22: 0x7F9AA8, 0xF4EFE2: 0xEDE9DF}
NAVY, NAVY2, NAVY3, SHIRT, TIE, MITT, MITT2, SLACK, SLACK2, POLISH, BROW = 0x1F2C43, 0x172133, 0x34466A, 0xE9E6DA, 0x17181C, 0x5B5F58, 0x484C46, 0x34373C, 0x292C31, 0x191A1E, 0xF1F2EE
GATE = ([(0, 0.862, 0.000, 0.172, 0.126), (0, 0.950, 0.000, 0.163, 0.119), (0, 1.050, 0.000, 0.155, 0.113), (0, 1.150, 0.001, 0.160, 0.114), (0, 1.245, 0.000, 0.173, 0.115),
         (0, 1.325, -0.004, 0.188, 0.111), (0, 1.374, -0.007, 0.193, 0.103), (0, 1.410, -0.009, 0.178, 0.093), (0, 1.438, -0.010, 0.124, 0.083), (0, 1.458, -0.010, 0.082, 0.076)], 16)


def lapels(a, prof, rows, lean, wide, col, h=0.010):
    """Turned front edges either side of a V. lean is degrees off the middle for each row, wide how far each reaches round."""
    for s in (1, -1):
        lines = [[people.frame(prof, y, 90 - s*(k + b*w + c), d)[0] for y, k, w in zip(rows, lean, wide)] for b, c, d in ((1, 1, -0.002), (1, 0, h - 0.003), (0, 0, h), (0, 0, 0.0))]
        people.loft(a, [[line[i] for line in (lines if s > 0 else lines[::-1])] for i in range(len(rows))], col, wrap=False)


def collar(a, col, spread, drop, open_, r=1.0):
    """Two leaves of a collar lying over whatever is under it."""
    people.stack(a, [(0, 1.440, -0.009, 0.075*r, 0.073*r), (0, 1.490, -0.006, 0.062*r, 0.062*r)], 10, col)
    for s in (1, -1):
        a.mesh([(s*open_, 1.452, 0.076*r), (s*0.071*r, 1.478, 0.020), (s*0.068*r, 1.430, 0.083*r), (s*spread, 1.392 - drop, 0.112*r)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], col)


def lock(a, base, mid, tip, r, key, n=4):
    """A wisp of hair, thick at the root and gone at the end."""
    tube(a, [base, mid, tip], (r, 0.8*r, 0.12*r), n, key, (False, False))


def reg_torso(a, lod):
    joint(a, 'torso')
    rings, n = GATE
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 6, 9)], 8, NAVY, top=True, bottom=True)
        neck(a, lod, 0.9)
        people.pad(a, GATE, [1.200, 1.420], 78, 102, 1, 0.006, SHIRT)
        people.pad(a, GATE, [1.195, 1.430], 86, 94, 1, 0.012, TIE)
        for y in (0.930, 1.060):
            people.pad(a, GATE, [y, y + 0.022], 86, 94, 1, 0.010, BRASS, 'metal')
        return
    people.stack(a, rings, 16, NAVY, top=True, bottom=True)
    neck(a, lod, 0.90)
    people.pad(a, GATE, [1.180, 1.260, 1.340, 1.420], 73, 107, 4, 0.003, SHIRT)
    people.pad(a, GATE, [1.176, 1.260, 1.350, 1.402], 85.5, 94.5, 1, 0.008, TIE)                # black tie, tied once in 1989 and loosened since
    people.slab(a, people.frame(GATE, 1.418, 90, 0.010), 0.026, 0.024, 0.008, TIE, 'matte', 0.005)
    lapels(a, GATE, [1.150, 1.215, 1.285, 1.345, 1.392, 1.426], (1.0, 5.0, 10.5, 15.0, 19.0, 27.0), (5, 15, 23, 25, 22, 14), NAVY2, 0.010)
    collar(a, SHIRT, 0.034, 0.004, 0.012, 0.98)
    people.pad(a, GATE, [0.866, 0.960, 1.060, 1.150], 88.8, 97, 1, 0.006, NAVY)                 # single breasted, left over right
    for y, w, key, mat in ((1.128, 0.022, BRASS, 'metal'), (1.044, 0.027, 0x8C5A30, 'paint'), (0.960, 0.022, BRASS, 'metal'), (0.884, 0.022, BRASS, 'metal')):      # the second one off another coat
        people.slab(a, people.frame(GATE, y, 91.5, 0.006), w, w, 0.007, key, mat, 0.007)
    for s in (1, -1):
        people.pad(a, GATE, [0.930, 0.962], way(s, 28), way(s, 60), 2, 0.010, NAVY2)             # pocket flaps
        for (y0, d0), (y1, d1) in (((1.060, 16), (1.130, 36)), ((1.330, 20), (1.250, 44)), ((1.120, -20), (1.050, -42)), ((1.330, -24), (1.245, -46))):
            people.crease(a, GATE, (y0, way(s, d0)), (y1, way(s, d1)), 0.026, 0.008, NAVY)
        people.pad(a, GATE, [1.388, 1.408], way(s, 2), way(s, 36), 2, 0.007, NAVY2)              # shoulder straps and a button on each
        people.slab(a, people.frame(GATE, 1.399, way(s, 31), 0.007), 0.012, 0.012, 0.004, BRASS, 'metal', 0.004)
    people.pad(a, GATE, [1.030, 1.058], -128, -52, 5, 0.007, NAVY2)                             # half belt behind
    for d in (-118, -62):
        people.slab(a, people.frame(GATE, 1.044, d, 0.007), 0.018, 0.018, 0.005, BRASS, 'metal', 0.005)
    c, u, v, m = people.frame(GATE, 1.330, way(-1, 60), 0.010)                                  # the works badge
    for w, d, key in ((0.021, 0.004, BRASS), (0.018, 0.0060, KINGFISHER)):
        people.slab(a, (c, u, v, m), w, w, d, key, 'metal' if key == BRASS else 'paint', 0.005)
    people.slab(a, (people.add(c, v, -0.0035), u, v, m), 0.013, 0.005, 0.0075, 0xF3E9CF, 'paint', 0.001)
    path = [people.frame(GATE, y, d, h)[0] for y, d, h in ((1.300, 66, 0.012), (1.225, 63, 0.012), (1.150, 60, 0.014), (1.115, 60, 0.015))]      # pencil on a string
    tube(a, path, 0.0017, 3, 0xCFC6AE, (False, False))
    c, u, v, m = people.frame(GATE, 1.078, 60, 0.014)
    line = [people.add(c, v, y) for y in (0.040, -0.026, -0.044)]
    tube(a, line, (0.0050, 0.0050, 0.0010), 6, (0xD8A226, 'paint'), pick=lambda i, k: (0xD8A226, 'paint') if i == 0 else (0xD9BE94, 'matte'))


def reg_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 0.940, 0.006)
    if lod:
        people.stack(a, [(0, 1.590, -0.036, 0.074, 0.080), (0, 1.676, -0.022, 0.082, 0.095)], 7, 'hair', bottom=True)
        people.stack(a, [(0, 1.672, -0.012, 0.083, 0.096), (0, 1.720, -0.014, 0.098, 0.108), (0, 1.742, -0.014, 0.080, 0.090)], 8, NAVY, top=True, bottom=True)
        a.box((0, 1.678, 0.098), (0.104, 0.010, 0.056), INK)
        a.box((0, 1.612, 0.098), (0.022, 0.044, 0.044), 'skin')
        a.box((0, 1.656, 0.086), (0.094, 0.012, 0.014), BROW)
        a.box((0, 1.690, -0.128), (0.080, 0.050, 0.044), 'hair')
        return
    people.stack(a, [(0, 1.580, -0.036, 0.0735, 0.0790), (0, 1.630, -0.028, 0.0800, 0.0900), (0, 1.680, -0.020, 0.0820, 0.0950)], 10, 'hair', bottom=True)
    people.face(a, True, True)
    a.mesh([(0, 1.645, 0.084), (0, 1.588, 0.137), (-0.0145, 1.581, 0.084), (0.0145, 1.581, 0.084)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')      # nose first into every room
    people.stack(a, [(0, 1.668, -0.012, 0.0840, 0.0970), (0, 1.694, -0.012, 0.0850, 0.0980)], 12, NAVY2, bottom=True)
    people.stack(a, [(0, 1.692, -0.012, 0.0850, 0.0980), (0, 1.722, -0.014, 0.1010, 0.1130), (0, 1.735, -0.014, 0.0980, 0.1100), (0, 1.744, -0.014, 0.0600, 0.0680)], 12, NAVY, top=True)
    v = [(-0.064, 1.676, 0.052), (-0.048, 1.664, 0.118), (0.0, 1.660, 0.136), (0.048, 1.664, 0.118), (0.064, 1.676, 0.052)]
    under = [(x, y - 0.007, z) for x, y, z in v]
    solid(a, [(v, (0, 1.60, 0.09), None), (under, (0, 1.72, 0.09), None)] + [([v[i], v[i + 1], under[i + 1], under[i]], (0, 1.667, 0.08), None) for i in range(4)], (INK, 'paint'))
    people.slab(a, ((0, 1.7080, 0.0915), (1, 0, 0), (0, 0.94, 0.34), (0, -0.34, 0.94)), 0.024, 0.020, 0.005, BRASS, 'metal', 0.004)
    for s in (1, -1):
        for x, y, z, x1, y1, z1 in ((0.012, 1.652, 0.090, 0.022, 1.664, 0.104), (0.022, 1.655, 0.091, 0.034, 1.669, 0.102), (0.032, 1.655, 0.089, 0.047, 1.667, 0.095), (0.041, 1.652, 0.084, 0.058, 1.658, 0.082)):
            lock(a, (s*x, y, z), (s*(0.6*x + 0.4*x1), y + 0.007, z + 0.007), (s*x1, y1, z1), 0.0068, BROW)
    for i, x in enumerate((-0.058, -0.040, -0.022, -0.004, 0.014, 0.032, 0.050)):              # the crest, let out at the back
        up = (0.036, 0.052, 0.044, 0.062, 0.050, 0.058, 0.034)[i]
        lock(a, (x, 1.655 - 0.010*(i % 2), -0.100 + 5.0*x*x), (1.15*x, 1.668 + 0.3*up, -0.134 + 4.0*x*x), (1.35*x, 1.670 + up, -0.158 + 3.0*x*x - 0.006*(i % 3)), 0.0150, 'trim' if i % 2 else 'hair', 5)
    a.box((0.0880, 1.630, -0.018), (0.010, 0.030, 0.012), 0xD9C3A4, 'paint', 0.003)             # hearing aid


def brogue(a, s, lod, col, sole):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.050, 0.040), (0.086, 0.100, 0.262), col)
        return
    people.shoe(a, cx, 0, col, sole, collar=0.112, st=0.026)
    a.box((cx, 0.052, 0.156), (0.090, 0.036, 0.050), col, 'paint', 0.008)
    for y, z in ((0.1060, 0.056), (0.0960, 0.080), (0.0860, 0.104)):
        a.beam((cx - 0.023, y, z), (cx + 0.023, y, z), 0.007, sole, 'matte', depth=0.009)


def reg(a, lod):
    a.asset('reg', lod)
    people.stack(a, [(0, 0.785, 0, 0.138, 0.104), (0, 0.890, 0, 0.152, 0.112), (0, 0.985, 0, 0.144, 0.106)][::1 if lod == 0 else 2], (10, 6)[lod], SLACK, bottom=True)
    reg_torso(a, lod)
    reg_head(a, lod)
    hem = ((0.478, -0.004, 0.182, 0.140), (0.560, -0.004, 0.179, 0.137), (0.640, -0.003, 0.177, 0.134), (0.720, -0.002, 0.174, 0.130), (0.800, -0.001, 0.170, 0.125), (0.870, 0.000, 0.163, 0.118), (0.940, 0.000, 0.154, 0.112))
    thigh = ((0.470, 0.012, 0.0600, 0.0660), (0.620, 0.009, 0.0660, 0.0720), (0.760, 0.004, 0.0740, 0.0800), (0.912, 0.000, 0.0800, 0.0880))
    shin = ((0.098, -0.004, 0.0570, 0.0700), (0.180, -0.006, 0.0560, 0.0660), (0.340, -0.005, 0.0570, 0.0630), (0.520, 0.012, 0.0590, 0.0640))
    for s in (-1, 1):
        leg(a, s, lod, thigh, shin, SLACK, SLACK2)
        joint(a, 'thigh', s)
        skirt(a, s, lod, hem, NAVY, 0x3A4048, s < 0, 0.007)
        brogue(a, s, lod, POLISH, 0x2B2420)
        upper, lower = arm(a, s, lod, -0.02, 0.892, NAVY)
        if lod == 0:
            people.crease(a, lower, (1.080, way(s, 50)), (1.020, way(s, 105)), 0.024, 0.007, NAVY)
            people.hoop(a, lower, 0.930, 0.942, 0.004, NAVY3)
            for y in (0.906, 0.920):
                people.slab(a, people.frame(lower, y, way(s, -38), 0.002), 0.011, 0.011, 0.004, BRASS, 'metal', 0.003)
            people.stack(a, [(s*WRIST, 0.856, 0.030, 0.0290, 0.0335), (s*WRIST, 0.905, 0.028, 0.0315, 0.0355)], 9, MITT2, bottom=True)      # knitted cuffs of the gloves
        hand(a, s, lod, MITT, 'skin', 0.15)


def portraitreg(a):
    P = dict(wide=0.935, cheek=-0.0030, jaw=-0.0045, chin=0.0050, taper=1.10, hollow=True, lines=True, smile=(0.0002, 0.0030), lipw=0.0235, full=0.0052, iris=0x9DB7C4,
             brows=(0.0010, 0.0046), browy=1.6470, browtilt=0.0010, browth=0.0046, browkey=(BROW, 'matte'), nose=(0.0470, 0.0140, 0.0360), eyeopen=0.90, eyelift=-0.0014, gaze=-0.0004)
    lv, O = bare_face(a, 'portraitreg', P)
    CZ, cloth = portraits.CZ, lambda c: (lambda i, j: (c, 'matte'))
    everywhere = lambda i, p: True
    # the cap: band, a thread of company blue, a crown that has been sat on, a polished peak
    portraits.loft(a, [(1.6640, 0.0865, 0.0980, 0.1090, 0.0), (1.6930, 0.0875, 0.0990, 0.1100, 0.0)], everywhere, cloth(NAVY2), thick=0.008)
    portraits.loft(a, [(1.6885, 0.0893, 0.1008, 0.1118, 0.0), (1.6930, 0.0893, 0.1008, 0.1118, 0.0)], everywhere, cloth(KINGFISHER), thick=0.004)
    portraits.loft(a, [(1.6920, 0.0875, 0.0990, 0.1100, 0.0), (1.7220, 0.1040, 0.1160, 0.1270, 0.0), (1.7360, 0.1025, 0.1140, 0.1240, 0.0), (1.7450, 0.0660, 0.0740, 0.0800, 0.0)], everywhere,
                   lambda i, j: (NAVY3 if i == 0 and j % 5 == 2 else NAVY2 if (i + j) % 4 == 0 else NAVY, 'matte'), thick=0.008, top=1.7475, bottom=False)
    v = [(-0.070, 1.673, 0.052), (-0.060, 1.664, 0.098), (-0.034, 1.659, 0.129), (0.0, 1.657, 0.139), (0.034, 1.659, 0.129), (0.060, 1.664, 0.098), (0.070, 1.673, 0.052)]
    under = [(x, y - 0.0055, z) for x, y, z in v]
    solid(a, [([v[i], v[i + 1], (0, 1.673, 0.060)], (0, 1.60, 0.09), None) for i in range(6)] + [([under[i], under[i + 1], (0, 1.6675, 0.060)], (0, 1.74, 0.09), None) for i in range(6)]
          + [([v[i], v[i + 1], under[i + 1], under[i]], (0, 1.667, 0.07), (0x3A414C, 'paint')) for i in range(6)], (INK, 'paint'))
    fr = ((0, 1.7065, 0.0985), (1, 0, 0), (0, 0.88, 0.47), (0, -0.47, 0.88))
    people.slab(a, fr, 0.026, 0.021, 0.0045, BRASS, 'metal', 0.004)
    people.slab(a, fr, 0.016, 0.012, 0.0062, KINGFISHER, 'paint', 0.003)
    for x in (-0.060, 0.060):
        people.slab(a, ((x, 1.6775, 0.0665), people.unit((0.74, 0.0, -0.67 if x > 0 else 0.67)), (0, 1, 0), people.unit((0.67 if x > 0 else -0.67, 0.0, 0.74))), 0.009, 0.009, 0.004, BRASS, 'metal', 0.003)
    # what is left of the hair, and where it has gone
    portraits.nape(a, lv, 1.582, 1.672, 96.0)
    for i in range(17):
        x = -0.072 + 0.009*i
        up = 0.026 + 0.036*abs(sin(2.3*i + 0.8))
        z = -0.112 + 6.0*x*x
        lock(a, (x, 1.650 + 0.012*sin(1.7*i), z), (1.12*x + 0.004*sin(3*i), 1.664 + 0.30*up, z - 0.030), (1.38*x + 0.010*sin(5*i), 1.667 + up, z - 0.050 - 0.012*abs(sin(i))), 0.0118 + 0.0025*(i % 3), 'trim' if i % 3 else 'hair', 5)
    dark, soft, warm = 0xC08F74, 0xCFA184, 0xDDA58A
    for s in (1, -1):
        for i in range(4):                                                                      # wisps over the ears
            lock(a, (s*0.0800, 1.655 - 0.012*i, 0.006 - 0.004*i), (s*0.0880, 1.650 - 0.013*i, 0.000 - 0.006*i), (s*(0.0900 + 0.003*(i % 2)), 1.632 - 0.013*i, -0.004 - 0.008*i), 0.0070, 'trim' if i % 2 else 'hair')
        for i in range(8):                                                                      # eyebrows you could lose a pencil in
            x = 0.0095 + 0.0058*i
            root = O(s*x, 1.6480 + 0.0062*sin(pi*(i + 0.6)/8.5) + (0.0036 if s > 0 else 0.0), 0.0035)
            out_ = (0.0050 + 0.0014*i, 0.0110 - 0.0009*i + 0.004*(i % 2), 0.0110 - 0.0010*i)
            tip = (root[0] + s*out_[0], root[1] + out_[1], root[2] + out_[2])
            lock(a, root, (root[0] + 0.45*s*out_[0], root[1] + 0.40*out_[1], root[2] + 0.75*out_[2]), tip, 0.0052, BROW if i % 3 else 0xD9DCD9)
        solid(a, [([O(0, 1.6370, 0.0035), O(0, 1.6180, 0.0230), O(s*0.0088, 1.6140, 0.0020)], O(0, 1.622, -0.03), None), ([O(0, 1.6180, 0.0230), O(0, 1.6010, 0.0322), O(s*0.0088, 1.6140, 0.0020)], O(0, 1.612, -0.03), None)], 'skin')      # the bridge, broken at Wolverton Works
        patch(a, O, [(s*0.0165, 1.6262), (s*0.0300, 1.6296), (s*0.0460, 1.6262), (s*0.0470, 1.6345), (s*0.0310, 1.6388), (s*0.0175, 1.6325)], 0.0016, 0xD6A285)
        stroke(a, O, [(s*0.0170, 1.6325), (s*0.0310, 1.6386), (s*0.0480, 1.6330)], (0.0004, 0.0009, 0.0004), 0.0024, dark)
        swell(a, O, [(s*0.0190, 1.6120), (s*0.0310, 1.6100), (s*0.0430, 1.6120), (s*0.0400, 1.6035), (s*0.0250, 1.6025)], 0.0046, warm, soft)      # bags, packed
        stroke(a, O, [(s*0.0200, 1.6015), (s*0.0315, 1.5990), (s*0.0430, 1.6020)], (0.0003, 0.0009, 0.0003), 0.0022, dark)
        swell(a, O, [(s*0.0400, 1.5985), (s*0.0560, 1.5965), (s*0.0670, 1.6060), (s*0.0600, 1.6150), (s*0.0490, 1.6120)], 0.0064, 0xE0A98E, 0xE6B99C)
        stroke(a, O, [(s*0.0180, 1.5990), (s*0.0280, 1.5880), (s*0.0330, 1.5760), (s*0.0320, 1.5600)], (0.0004, 0.0012, 0.0012, 0.0004), 0.0022, dark)
        stroke(a, O, [(s*0.0420, 1.5850), (s*0.0450, 1.5700), (s*0.0430, 1.5540)], (0.0002, 0.0010, 0.0003), 0.0020, soft)
        for y0, y1 in ((1.6240, 1.6320), (1.6195, 1.6215), (1.6150, 1.6090), (1.6110, 1.6010)):
            stroke(a, O, [(s*0.0500, y0), (s*0.0600, y1)], (0.0006, 0.0003), 0.0020, dark)
        patch(a, O, [(s*0.0034, 1.5925), (s*0.0092, 1.5915), (s*0.0084, 1.5945), (s*0.0042, 1.5950)], 0.0060, 0x8A5A48)
        stroke(a, O, [(s*0.0200, 1.5535), (s*0.0120, 1.5470), (0.0, 1.5450)], (0.0002, 0.0007, 0.0007), 0.0020, soft)
    for x in (-0.012, -0.005, 0.004, 0.011):
        stroke(a, O, [(x, 1.5740), (0.9*x, 1.5790)], (0.0004, 0.0002), 0.0016, dark)
    ex = portraits.between(lv, 1.62)[1]                                                         # hearing aid on the driver's side, wire and all
    tube(a, [(ex + 0.006, 1.6500, -0.014), (ex + 0.0145, 1.6440, -0.031), (ex + 0.0145, 1.6260, -0.039), (ex + 0.0100, 1.6120, -0.036)], (0.0030, 0.0056, 0.0060, 0.0040), 6, (0xD9C3A4, 'paint'))
    tube(a, [(ex + 0.006, 1.6500, -0.014), (ex + 0.0170, 1.6400, -0.008), (ex + 0.0120, 1.6240, -0.012)], 0.0011, 3, (0xE9EEF0, 'paint'))
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# imogen
# ----------------------------------------------------------------------------
IMOGEN = {'skin': 0xEDC7AD, 'wall': 0xCFA085, 'stone': 0xA94A52, 'hair': 0x1C1A1F, 'trim': 0x393742, 0x9C5548: 0xA94A52, 0x3A2A22: 0x55666F, 0xF4EFE2: 0xF0ECE4}
CHALK, CHALK2, CHALK3, SILK, TAN, TAN2, TIGHTS = 0xF1EFE8, 0xDCD8CC, 0xC9C4B6, 0x0E6787, 0xB98352, 0x98673D, 0x2B2A31
RAIN = ([(0, 0.862, 0.000, 0.178, 0.132), (0, 0.950, 0.002, 0.168, 0.124), (0, 1.050, 0.004, 0.158, 0.115), (0, 1.150, 0.009, 0.165, 0.120), (0, 1.240, 0.010, 0.178, 0.123),
         (0, 1.325, 0.004, 0.190, 0.115), (0, 1.374, -0.002, 0.192, 0.105), (0, 1.410, -0.006, 0.177, 0.094), (0, 1.438, -0.008, 0.125, 0.084), (0, 1.458, -0.009, 0.084, 0.077)], 16)


def curtain(a, rows, gap, n, thick, tilt, sheen=None):
    """Hair hanging as one cut sheet, open by gap degrees either side of the nose. rows are (y, z, rx, rz, share of the tilt)
    from the hem. It has an inside, a blunt hem and two clean front edges."""
    ang = [radians(90 + gap + (360 - 2*gap)*k/n) for k in range(n + 1)]
    shell = lambda off: [[((rx - off)*cos(t), y + tilt*w*sin(t), z + (rz - off)*sin(t)) for t in ang] for y, z, rx, rz, w in rows]
    skin, inner = shell(0.0), shell(thick)
    faces = []
    for i, (p, q) in enumerate(zip(skin, skin[1:])):
        faces += [([p[k], p[k + 1], q[k + 1], q[k]], (0, rows[i][0], rows[i][1]), sheen(i, k) if sheen else None) for k in range(n)]
    faces += [([skin[0][k], skin[0][k + 1], inner[0][k + 1], inner[0][k]], (0, rows[0][0] + 0.2, rows[0][1]), None) for k in range(n)]
    if gap:
        for k, c in ((0, 1), (-1, -2)):
            faces += [([p[k], q[k], v[k], u[k]], centre([p[c], q[c]]), None) for p, q, u, v in zip(skin, skin[1:], inner, inner[1:])]
    solid(a, faces, 'hair')
    people.loft(a, [loop[::-1] for loop in inner], 'hair', wrap=False)


def imogen_torso(a, lod):
    joint(a, 'torso')
    rings, n = RAIN
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 6, 9)], 8, CHALK, top=True, bottom=True)
        neck(a, lod, 0.92)
        people.stack(a, [(0, 1.426, -0.008, 0.108, 0.096), (0, 1.486, -0.006, 0.062, 0.062)], 8, CHALK2)
        people.pad(a, RAIN, [0.866, 1.420], 86, 95, 1, 0.006, CHALK2)
        return
    people.stack(a, rings, 16, CHALK, top=True, bottom=True)
    neck(a, lod, 0.92)
    people.pad(a, RAIN, [0.866, 0.960, 1.050, 1.150, 1.240, 1.330, 1.416], 85.5, 96, 1, 0.007, CHALK)      # fly front, right over left, every button done up
    people.pad(a, RAIN, [0.866, 0.960, 1.050, 1.150, 1.240, 1.330, 1.416], 96.0, 97.2, 1, 0.0045, CHALK3)
    for y in (0.905, 1.010, 1.115, 1.220, 1.325, 1.404):
        people.slab(a, people.frame(RAIN, y, 90.5, 0.007), 0.017, 0.017, 0.004, CHALK3, 'paint', 0.005)
    collar(a, CHALK, 0.030, 0.000, 0.003, 1.02)
    for s in (1, -1):
        a.mesh([(s*0.006, 1.4400, 0.0945), (s*0.0635, 1.4500, 0.0720), (s*0.0610, 1.4200, 0.0985), (s*0.0290, 1.4000, 0.1175)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], CHALK2)      # stitched facing on the collar
        people.pad(a, RAIN, [0.930, 1.022], way(s, 34), way(s, 40), 1, 0.009, CHALK2)            # welted pockets
        for y0, y1, d in ((0.870, 1.120, 63), (1.120, 1.300, 60)):
            people.pad(a, RAIN, [y0, y1], way(s, d), way(s, d + 1.3), 1, 0.0035, CHALK2)          # princess seams, dead straight
        for (y0, d0), (y1, d1) in (((1.050, 18), (1.115, 36)), ((1.330, -24), (1.250, -44))):
            people.crease(a, RAIN, (y0, way(s, d0)), (y1, way(s, d1)), 0.024, 0.006, CHALK)
    people.pad(a, RAIN, [1.262, 1.330, 1.400], -148, -32, 6, 0.008, CHALK)                      # storm yoke across the back
    people.pad(a, RAIN, [1.254, 1.263], -148, -32, 6, 0.006, CHALK3)
    people.pad(a, RAIN, [0.866, 1.050, 1.250], -90.8, -89.2, 1, 0.004, CHALK3)


def imogen_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 0.955)
    cap = [(0, 1.663, -0.012, 0.0932, 0.1035), (0, 1.704, -0.012, 0.0860, 0.0960), (0, 1.737, -0.011, 0.0620, 0.0720), (0, 1.756, -0.010, 0.0300, 0.0380)]
    sides = [(1.528, -0.016, 0.0880, 0.0960, 1.0), (1.545, -0.014, 0.0960, 0.1040, 0.9), (1.602, -0.012, 0.0980, 0.1065, 0.5), (1.670, -0.012, 0.0930, 0.1030, 0.0)]
    if lod:
        people.stack(a, [cap[0], cap[1], cap[3]], 8, 'hair', top=True, bottom=True)
        curtain(a, [sides[1], sides[3]], 54, 6, 0.010, -0.012)
        a.box((0, 1.554, 0.080), (0.036, 0.011, 0.012), 0xA94A52)
        return
    people.stack(a, cap, 16, 'hair', top=True, bottom=True)
    curtain(a, sides, 52, 14, 0.009, -0.012, lambda i, k: 'trim' if i == 1 and k % 4 != 2 else None)
    for k in range(5):                                                                          # light caught along the fringe
        x = -0.044 + 0.022*k
        z = -0.0115 + 0.1000*sqrt(1 - (x/0.0880)**2)
        a.mesh([(x - 0.0085, 1.6860, z + 0.0010), (x + 0.0085, 1.6860, z + 0.0010), (x + 0.0065, 1.6960, z - 0.0016), (x - 0.0065, 1.6960, z - 0.0016)], [(0, 1, 2, 3)], 'trim')
    people.face(a, True, False)


def flat(a, s, lod):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.036, 0.040), (0.080, 0.072, 0.252), INK)
        return
    people.stack(a, [(cx, 0.050, -0.020, 0.0360, 0.0480), (cx, 0.140, -0.008, 0.0390, 0.0440)], 8, TIGHTS)
    people.shoe(a, cx, 0, INK, 0x3A3640, collar=0.078, st=0.014)                                # over 0.012, where the shared shoe springs its toe
    a.box((cx, 0.0355, 0.158), (0.086, 0.034, 0.044), 0x26242B, 'paint', 0.009)
    a.box((cx, 0.0640, 0.112), (0.030, 0.007, 0.018), 0x3A3640, 'paint')


def imogen(a, lod):
    a.asset('imogen', lod)
    people.stack(a, [(0, 0.785, 0, 0.140, 0.108), (0, 0.880, 0, 0.158, 0.118), (0, 0.980, 0, 0.148, 0.110)][::1 if lod == 0 else 2], (10, 6)[lod], TIGHTS, bottom=True)
    imogen_torso(a, lod)
    imogen_head(a, lod)
    hem = ((0.488, 0.000, 0.204, 0.156), (0.565, 0.000, 0.200, 0.152), (0.640, 0.000, 0.195, 0.148), (0.715, 0.000, 0.189, 0.143), (0.790, 0.000, 0.181, 0.136), (0.865, 0.000, 0.169, 0.124), (0.940, 0.000, 0.158, 0.115))
    thigh = ((0.470, 0.012, 0.0560, 0.0610), (0.620, 0.009, 0.0640, 0.0700), (0.760, 0.004, 0.0740, 0.0800), (0.912, 0.000, 0.0820, 0.0900))
    shin = ((0.085, -0.008, 0.0370, 0.0420), (0.180, -0.008, 0.0380, 0.0440), (0.340, -0.010, 0.0500, 0.0580), (0.430, 0.000, 0.0500, 0.0560), (0.520, 0.012, 0.0540, 0.0590))
    for s in (-1, 1):
        leg(a, s, lod, thigh, shin, TIGHTS, TIGHTS)
        joint(a, 'thigh', s)
        skirt(a, s, lod, hem, CHALK, SILK, s > 0, 0.0)
        flat(a, s, lod)
        upper, lower = arm(a, s, lod, 0.02, 0.884, CHALK, folds=((1.325, 95, 1.280, 55), (1.205, 60, 1.165, 100)))
        if lod == 0:
            people.pad(a, lower, [0.914, 0.938], way(s, -60), way(s, 70), 4, 0.005, CHALK2)      # cuff tab
            people.slab(a, people.frame(lower, 0.926, way(s, 58), 0.005), 0.013, 0.013, 0.004, CHALK3, 'paint', 0.004)
            people.stack(a, [(s*WRIST, 0.852, 0.030, 0.0290, 0.0335), (s*WRIST, 0.900, 0.028, 0.0325, 0.0365)], 9, TAN, bottom=True)
            people.stack(a, [(s*WRIST, 0.866, 0.030, 0.0312, 0.0357), (s*WRIST, 0.875, 0.030, 0.0316, 0.0361)], 9, TAN2, bottom=True, top=True)
        hand(a, s, lod, TAN, None, 0.45)
        if lod == 0:                                                                          # knuckle holes in the driving gloves
            for z, x in ((0.0765, 0.0145), (0.0565, 0.0205), (0.0360, 0.0207), (0.0175, 0.0165)):      # x follows the back of the hand
                people.slab(a, ((s*(WRIST + x), 0.8010, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0110, 0.0130, 0.0015, TAN2, 'matte', 0.003)


def portraitimogen(a):
    P = dict(wide=0.940, cheek=0.0012, jaw=-0.0018, chin=0.0012, taper=1.12, soft=0.0015, smile=(0.0004, 0.0010), lipw=0.0200, full=0.0062, iris=0x4F6672,
             brows=(0.0, 0.0014), browy=1.6475, browtilt=-0.0004, browth=0.0036, browkey=(0x2A262C, 'matte'), nose=(0.0385, 0.0112, 0.0215), eyeopen=0.94, eyelift=0.0010, ears=(False, False))
    lv, O = bare_face(a, 'portraitimogen', P)
    gleam = lambda i, k: 'trim' if (i == 1 and k % 5 not in (1, 3)) or (i == 2 and k % 5 == 0) else None
    curtain(a, [(1.6600, -0.0130, 0.0880, 0.1112, 0.0), (1.6780, -0.0130, 0.0888, 0.1118, 0.0), (1.6980, -0.0130, 0.0868, 0.1088, 0.0), (1.7200, -0.0120, 0.0795, 0.1000, 0.0), (1.7380, -0.0115, 0.0670, 0.0860, 0.0),
                (1.7520, -0.0110, 0.0480, 0.0640, 0.0)], 0, 32, 0.0100, 0.0, gleam)               # crown and a fringe cut with a spirit level
    people.stack(a, [(0, 1.7505, -0.0110, 0.0495, 0.0655), (0, 1.7610, -0.0105, 0.0260, 0.0350)], 32, 'hair', top=True)
    curtain(a, [(1.5240, -0.0150, 0.0840, 0.0970, 1.0), (1.5370, -0.0145, 0.0925, 0.1070, 1.0), (1.5700, -0.0140, 0.0955, 0.1110, 0.7), (1.6100, -0.0135, 0.0945, 0.1125, 0.3), (1.6450, -0.0130, 0.0915, 0.1120, 0.0),
                (1.6720, -0.0130, 0.0878, 0.1105, 0.0)], 49, 26, 0.0095, -0.0130, lambda i, k: 'trim' if (i == 2 and k % 4 != 1) or (i == 3 and k % 4 == 3) else None)
    dark, soft = 0xCFA085, 0xDDB096
    for s in (1, -1):
        patch(a, O, [(s*0.0165, 1.6260), (s*0.0300, 1.6296), (s*0.0460, 1.6272), (s*0.0470, 1.6350), (s*0.0310, 1.6388), (s*0.0170, 1.6330)], 0.0016, 0xC79C8C)
        stroke(a, O, [(s*0.0165, 1.6334), (s*0.0305, 1.6392), (s*0.0475, 1.6350)], (0.0003, 0.0006, 0.0003), 0.0024, dark)
        stroke(a, O, [(s*0.0195, 1.6116), (s*0.0310, 1.6086), (s*0.0430, 1.6118)], (0.0002, 0.0007, 0.0002), 0.0018, soft)
        swell(a, O, [(s*0.0370, 1.5950), (s*0.0520, 1.5930), (s*0.0640, 1.6040), (s*0.0580, 1.6110), (s*0.0430, 1.6080)], 0.0048, 0xEFC9B1, 0xE9C0A6)
        stroke(a, O, [(s*0.0190, 1.5945), (s*0.0245, 1.5860), (s*0.0265, 1.5780)], (0.0002, 0.0006, 0.0002), 0.0018, soft)
        stroke(a, O, [(s*0.0505, 1.6205), (s*0.0580, 1.6215)], (0.0004, 0.0002), 0.0018, soft)
        patch(a, O, [(s*0.0034, 1.6010), (s*0.0074, 1.6004), (s*0.0068, 1.6022), (s*0.0040, 1.6026)], 0.0044, 0x9A6654)
    stroke(a, O, [(0.0035, 1.6540), (0.0030, 1.6465)], (0.0005, 0.0003), 0.0018, dark)            # one line, where a second one would be careless
    patch(a, O, [(-0.0060, 1.5612), (0.0045, 1.5614), (0.0054, 1.5594), (-0.0050, 1.5590)], 0.0030, 0xC2656B)
    portraits.eyes(a, O, P)


def create(a):
    for lod in (0, 1):
        comfort(Fixed(a, COMFORT), lod)
        reg(Fixed(a, REG), lod)
        imogen(Fixed(a, IMOGEN), lod)
    portraitcomfort(Fixed(a, COMFORT))
    portraitreg(Fixed(a, REG))
    portraitimogen(Fixed(a, IMOGEN))
