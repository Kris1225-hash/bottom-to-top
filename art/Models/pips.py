from pathlib import Path
import runpy
from types import SimpleNamespace
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
"""Hard Shoulder FM · group 98, first half · pips. Loveday, and what she carries. It is raining in Wick.

Metres, +Y up, +Z forward, +X the figure's right. Expects two module level names, people and portraits, holding the functions of art/Models/people.py and
art/Models/portraits.py. Every colour is fixed. The ladder, camera, radio and sign are in pipskit.py.

  loveday          0 1   the 13 parts of walker0 on walker0's pivots, standard height, yours to scale to 1.56
  portraitloveday  0     head eyes closed on (0, 1.50, -0.005)
  comb             0 1   body
  rosecan          0 1   body, origin on the ground under the middle of the can, +Z the spout
  washmitt         0     body, drawn in rosecan's own coordinates: give both the same matrix and the hand is already on the handle

COMB MOUNT       on loveday's torso, at the mouth of her left breast pocket: (-0.1196, 1.2877, 0.1091). Comb +Y goes along (-0.060, 0.985, -0.164), comb +Z along
                 (-0.524, 0.108, 0.844), comb +X, the teeth, along (0.849, 0.137, 0.510). The pocket is as deep as the comb's hidden 80 mm; 47 mm shows
COMB IN HAND     pinch it at (-0.0095, 0.030, 0) between her right thumb and first finger, which nearly meet at (0.260, 0.742, 0.086) on forearmR. Comb +Y to the
                 hand's -Z, comb +Z to the hand's +Y, so the working end points forward
HANDLE IN HAND   her hands are nearly half shut round a bar 24 mm thick lying along Z through (+-0.266, 0.756), z 0.010 to 0.086
RADIO CLIP       on the belt over her right hip, torso: (0.147, 1.026, 0.073), facing (0.81, 0, 0.59)
SKIRTS           mac, raspberry lining and tweed skirt are split front and back and go with each thigh, hem y 0.458, so she can climb. The low camera will see the
                 lining. The ladder in her tights is on the outside of the left calf, y 0.224 to 0.330
GLASSES          rims only, no lenses, low on her nose so her eyes are over the top of them. Beaded cord is on head

ROSECAN          envelope x +-0.103, y 0 to 0.365, z -0.261 to 0.398
  rose           centre of the face (0, 0.3223, 0.3824), pour vector (0, 0.500, 0.866), holes out to radius 0.037, brass out to 0.046, 54 holes
                 standing level it points 30 degrees up, so water leaves it level at a 30 degree tip and falls away past that
  top handle     turned grip along Z, centre (0, 0.352, 0), radius 0.013, z -0.036 to 0.034. Her left hand: can axes and hand axes are the same
  rear handle    straight bar, centre (0, 0.1835, -0.2070), direction (0, 0.8173, -0.5762), radius 0.0095, 0.071 up the bar and 0.064 down. Her right hand: the
                 bar's direction to the hand's +Z, (0, 0.5762, 0.8173) to the hand's -Y, +X to +X
  GRAVES ONLY    true flat on +X, x 0.0996, centre (0.0996, 0.118, 0), lines run -Z to +Z, clear 0.106 by 0.076. Chips are kept to the margin
  inside         open at the back, half a lid over the front. If you want a surface, y 0.17, half width 0.083, half length 0.118

WASHMITT         five lines go on the back of the glove, a true flat on x 0.0475: centre (0.0475, 0.1576, -0.2438), lines run along (0, 0.5762, 0.8173), up is
                 (0, 0.8173, -0.5762), clear 0.062 by 0.056. Seen from +X. The slope is on purpose: tip the can 35 degrees and the writing is level,
                 with the sky behind it, the spout to the right and the arm coming up from below left. The sleeve is closed at its far end, about
                 0.46 from the grip. Drops hang off the low edge of the hand

Triangles by hand count: loveday 5068 923, portraitloveday 2395, comb 201 24, rosecan 2034 245, washmitt 1659.
"""
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012
BRASS, STEEL = (0xC9A24A, 'metal'), (0x9BA6A8, 'metal')
BACK = (0.0, 1.62, 0.0)


# ----------------------------------------------------------------------------
# tools. A key is a colour, a channel name, or (colour, material)
# ----------------------------------------------------------------------------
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


def full(key):
    return key if isinstance(key, tuple) else (key, 'matte')


def centre(pts):
    return tuple(sum(p[k] for p in pts)/len(pts) for k in range(3))


def table(rows, t):
    if t <= rows[0][0]:
        return rows[0][1]
    for (a, u), (b, v) in zip(rows, rows[1:]):
        if t <= b:
            return u + (v - u)*(t - a)/(b - a)
    return rows[-1][1]


def solid(a, faces, key):
    """faces are (polygon, point it looks away from, finish or None for key). One mesh per finish."""
    groups = {}
    for pts, c, own in faces:
        n, pts = (0, 0, 0), list(pts)
        for p, q in zip(pts[1:], pts[2:]):
            n = people.add(n, people.cross(people.sub(p, pts[0]), people.sub(q, pts[0])))
        groups.setdefault(full(own or key), []).append(pts if people.dot(n, people.sub(centre(pts), c)) >= 0 else pts[::-1])
    for k, polys in groups.items():
        verts, index = [], []
        for pts in polys:
            index.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, index, *k)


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


def ringed(rows, n, rib=0.0, turn=0.5):
    """Loops for rows (x, y, z, rx, rz[, tip, gather]). gather pleats a ring, rib does the same to all of them."""
    out = []
    for r in rows:
        x, y, z, rx, rz, tip, g = tuple(r) + (0.0,)*(7 - len(r))
        loop = []
        for k in range(n):
            t, m = tau*(k + turn)/n, 1 + ((g + rib) if k % 2 else -(g + rib))
            loop.append((x + m*rx*cos(t), y + tip*sin(t), z + m*rz*sin(t)))
        out.append(loop)
    return out


def proud(quad, c):
    """A warped quad as two triangles, split along the diagonal that stands out from c."""
    m = people.cross(people.sub(quad[1], quad[0]), people.sub(quad[2], quad[0]))
    d, out_ = people.dot(m, people.sub(quad[3], quad[0])), people.dot(m, people.sub(centre(quad), c))
    return [[quad[t] for t in tri] for tri in (((0, 1, 2), (0, 2, 3)) if d*out_ <= 0 else ((0, 1, 3), (1, 2, 3)))]


def skin(a, loops, key, ends=(False, False), pick=None, inward=False):
    """Faces between closed loops, each pair looking away from its own middle (or towards it, for a lining)."""
    n, faces = len(loops[0]), []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            j, tone = (k + 1) % n, pick(i, k) if pick else None
            quad = [p[k], p[j], q[j], q[k]]
            away = people.add(centre(quad), people.sub(centre(quad), c)) if inward else c
            faces += [(tri, away, tone) for tri in proud(quad, c)]
    if ends[0]:
        faces.append((loops[0], centre(loops[1]), pick(0, 0) if pick else None))
    if ends[1]:
        faces.append((loops[-1], centre(loops[-2]), pick(len(loops) - 2, 0) if pick else None))
    solid(a, faces, key)


def dash(a, fr, w, h, key, lift=0.0):
    """A stitch, a scuff, a crease in a face: one flat tile lying on a surface frame."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x*w/2), v, y*h/2), n, lift) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], people.add(c, n, -0.05), None)], key)


def badge(a, fr, shapes, lift=0.0):
    """Flat shapes on a surface frame: (outline in metres right and up, height, finish)."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x), v, y), n, lift + h) for x, y in pts], people.add(c, n, -0.05), key) for pts, h, key in shapes], 0xFFFFFF)


def disc(x, y, r, n, squash=1.0, turn=0.0):
    return [(x + r*cos(tau*k/n + turn), y + squash*r*sin(tau*k/n + turn)) for k in range(n)]


def coin(a, fr, r, n, t, key, taper=0.9):
    """A button, a boss, a brooch: a disc with an edge to it, sat on a surface frame."""
    c, u, v, m = fr
    tube(a, [people.add(c, m, -0.004), people.add(c, m, t)], (r, r*taper), n, key, (False, True), side=u)


def flap(a, prof, rows, off, key, pick=None):
    """Sewn panel with its own outline and turned edges. rows are (y, degrees across it), the same number of degrees in each."""
    top, low = ([[people.frame(prof, y, d, h)[0] for d in ds] for y, ds in rows] for h in (off, -0.004))
    m, n, faces = len(rows), len(top[0]), []
    for i in range(m - 1):
        for k in range(n - 1):
            under = centre([low[i][k], low[i][k + 1], low[i + 1][k + 1], low[i + 1][k]])
            faces += [(tri, under, pick(i, k) if pick else None) for tri in proud([top[i][k], top[i][k + 1], top[i + 1][k + 1], top[i + 1][k]], under)]
    rim = [(0, k) for k in range(n)] + [(i, n - 1) for i in range(1, m)] + [(m - 1, k) for k in range(n - 2, -1, -1)] + [(i, 0) for i in range(m - 2, 0, -1)]
    c = centre([top[i][k] for i, k in rim])
    for (i, k), (j, l) in zip(rim, rim[1:] + rim[:1]):
        faces.append(([top[i][k], top[j][l], low[j][l], low[i][k]], c, None))
    solid(a, faces, key)


def skull(a, lod, k=1.0, long=0.0, jaw=0.0):
    """The common head, k across. Returns it as a profile, for anything that has to lie on the face."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k + jaw, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k + jaw, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)
    return rings, 8


def hand(a, s, lod, palm, curl=0.0, big=1.0):
    """Four fingers and a thumb. curl 0 hangs easy, 1 closes round a handle."""
    w = WRIST
    if lod:
        people.stack(a, [(s*(w + 0.004), 0.785, 0.047, 0.019*big, 0.040*big), (s*w, 0.868, 0.030, 0.025*big, 0.030*big)], 5, *full(palm), bottom=True)
        a.box((s*(w - 0.004 - 0.010*curl), 0.750, 0.050), (0.036*big + 0.014*curl, 0.072, 0.076*big), *full(palm))
        a.box((s*(w - 0.018), 0.788, 0.094), (0.022, 0.058, 0.022), *full(palm))
        return
    people.stack(a, [(s*(w + 0.004), 0.780, 0.047, 0.0165*big, 0.040*big), (s*(w + 0.004), 0.814, 0.044, 0.0205*big, 0.0395*big), (s*w, 0.872, 0.030, 0.0245*big, 0.0290*big)], 8, *full(palm), bottom=True)
    for z, r, up in ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008)):
        loose = [(w + 0.004, 0.792 + 0.4*up), (w + 0.008, 0.758 + up), (w + 0.001, 0.730 + up), (w - 0.013, 0.708 + up)]
        shut = [(w + 0.004, 0.790 + 0.4*up), (w + 0.009, 0.757 + up), (w - 0.011, 0.733 + up), (w - 0.033, 0.744 + up)]
        line = [(s*(p[0] + (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, 0.047 + (z - 0.047)*big + 0.002*i*(1 - curl)) for i, (p, q) in enumerate(zip(loose, shut))]
        tube(a, line, [big*r*t for t in (1.02, 1.0, 0.94, 0.72)], 5, palm, (False, True), side=(0, 0, 1))
    loose, shut = [(0.004, 0.842, 0.058), (0.012, 0.812, 0.083), (0.017, 0.784, 0.094), (0.019, 0.758, 0.092)], [(0.004, 0.842, 0.058), (0.015, 0.812, 0.088), (0.026, 0.780, 0.097), (0.031, 0.754, 0.088)]
    line = [(s*(w - p[0] - (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, p[2] + (q[2] - p[2])*curl) for p, q in zip(loose, shut)]
    tube(a, line, [big*r for r in (0.0135, 0.0125, 0.0105, 0.0080)], 6, palm, (False, True))


def half_coat(a, s, rows, n, key, pick=None, lap=0.0, inside=False):
    """One side of a skirted thing, split up the front and the back so each half goes with its own leg. rows are (y, half width, front, back, z), hem first.
    The halves overlap 16 mm at the middle. lap stands one of them proud, inside turns the faces in, for a lining."""
    lines = []
    for y, w, f, b, z in rows:
        line = []
        for k in range(n + 1):
            t = pi/2 - pi*k/n
            c, q = max(cos(t), 0.0), sin(t)
            line.append((s*(w*c**0.78 - (0.008 if k in (0, n) else 0.0)), y, z + (f if q > 0 else -b)*abs(q)**0.88 + (lap if k == 0 else -lap if k == n else 0.0)))
        lines.append(line)
    faces = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(n):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            c, m = (s*0.03, (p[k][1] + q[k][1])/2, rows[i][4]), centre(quad)
            faces.append((quad, people.add(m, people.sub(m, c)) if inside else c, pick(i, k) if pick else None))
    solid(a, faces, key)


# ----------------------------------------------------------------------------
# loveday. Thirty-three years of telling whole villages to look at her and not at the bird
# ----------------------------------------------------------------------------
LOVEDAY = {'skin': 0xE9C3A8, 'wall': 0xC2937A, 'stone': 0xB5584C, 'hair': 0xA4A6A7, 'trim': 0xCED0CD, 0x9C5548: 0xB5584C, 0x3A2A22: 0x4C6E88, 0xF4EFE2: 0xF2EEE6}
MAC, MAC2, MAC3, SILK, BLOUSE, BLOUSE2, PIPING, TWEED, TWEED2 = 0x22304F, 0x1A2540, 0x2D3D61, 0xA83A5E, 0xF7F1E6, 0xE4DACB, 0x86A8C2, 0x6B6457, 0x7F7667
TIGHTS, TIGHTS2, TIGHTS3, CONKER, CONKER2, HEEL, LACE = 0xC9A07A, 0xB58A66, 0xEBCDAF, (0x5B2D1C, 'paint'), (0xA0603C, 'paint'), (0x2B201B, 'rubber'), 0x2E1B14
YELLOW, YELLOW2, YELLOW3, SCARLET, TORT, BEADS, HORN, SLATEY = (0xF7C81C, 'rubber'), (0xDDA50E, 'rubber'), (0xFFDD52, 'rubber'), (0xC5392C, 'paint'), (0x5A3420, 'paint'), (0x3FA7A0, 'paint'), (0x3A2C24, 'paint'), 0x7E8285
MACK = ([(0, 0.858, 0.002, 0.188, 0.144, 0, 0.010), (0, 0.930, 0.003, 0.178, 0.137, 0, -0.008), (0, 1.015, 0.005, 0.162, 0.124), (0, 1.100, 0.010, 0.172, 0.131), (0, 1.200, 0.014, 0.186, 0.138), (0, 1.320, 0.005, 0.198, 0.124),
         (0, 1.372, -0.002, 0.197, 0.110), (0, 1.410, -0.007, 0.180, 0.097), (0, 1.440, -0.009, 0.126, 0.086), (0, 1.458, -0.009, 0.086, 0.079)], 16)
REVERS = ((1.212, 0.5, 4.0), (1.268, 6.0, 17.0), (1.318, 12.0, 25.0), (1.350, 16.0, 31.0), (1.361, 17.0, 20.0), (1.420, 28.0, 13.0))                              # height, degrees off the middle, degrees across


def loveday_torso(a, lod):
    joint(a, 'torso')
    rings, n = MACK
    people.stack(a, [(0, 1.380, -0.008, 0.0490, 0.0520), (0, 1.530, 0.000, 0.0420, 0.0465)], (8, 4)[lod], 'skin')
    if lod:
        people.stack(a, [rings[i][:5] for i in (0, 2, 4, 6, 9)], 9, MAC, top=True)
        people.pad(a, MACK, [1.225, 1.330, 1.424], 74, 106, 1, 0.010, BLOUSE)
        people.stack(a, [(0, 1.010, 0.005, 0.1720, 0.1340), (0, 1.044, 0.007, 0.1730, 0.1350)], 9, MAC2)
        a.box((0, 1.026, 0.143), (0.044, 0.044, 0.010), *TORT)
        people.stack(a, [(0, 1.444, -0.009, 0.0760, 0.0740), (0, 1.480, -0.006, 0.0620, 0.0620)], 7, BLOUSE)
        for s in (1, -1):
            flap(a, MACK, [(y, (90 - s*k, 90 - s*(k + w))) for y, k, w in (REVERS[0], REVERS[3], REVERS[5])], 0.012, MAC3)
            solid(a, [(((s*0.006, 1.452, 0.072), (s*0.078, 1.448, 0.050), (s*0.092, 1.424, 0.078), (s*0.036, 1.410, 0.112)), (0, 1.40, 0), None)], BLOUSE)
        for y in (1.150, 0.950):
            people.slab(a, people.frame(MACK, y, 90, 0.004), 0.020, 0.020, 0.006, *HORN, 0.005)
        people.slab(a, people.frame(MACK, 1.246, way(-1, 52), 0.002), 0.074, 0.080, 0.010, MAC3)
        return
    skin(a, ringed(rings, 16), MAC, (False, True), lambda i, k: MAC2 if i == 0 and k % 2 else MAC3 if (i*3 + k*5) % 13 == 0 else MAC)
    for s in (1, -1):                                                                          # sixty-three years of holding her chin up
        tube(a, [(s*0.013, 1.415, 0.0460), (s*0.020, 1.460, 0.0440), (s*0.030, 1.510, 0.0340)], (0.0030, 0.0046, 0.0020), 4, 'skin', (False, False))
    people.pad(a, MACK, [1.218, 1.290, 1.360, 1.424], 71, 109, 4, 0.003, BLOUSE)
    for y in (1.255, 1.300, 1.345):
        people.slab(a, people.frame(MACK, y, 90), 0.0085, 0.0085, 0.0072, 0xF2F0E8, 'paint', 0.002)
    people.stack(a, [(0, 1.440, -0.009, 0.0740, 0.0720), (0, 1.480, -0.006, 0.0610, 0.0610), (0, 1.482, -0.006, 0.0565, 0.0560), (0, 1.470, -0.006, 0.0540, 0.0535)], 12, BLOUSE)
    for s in (1, -1):
        flap(a, MACK, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in REVERS], 0.0105 + 0.0010*(s > 0), MAC3)
        # her collar: big, round, starched on a Sunday, blue piping. It does half the talking
        ds = (87, 72, 54, 32, 8, -18, -46)
        rows = [[(s*r*cos(radians(d)), y - dip*max(0.0, sin(radians(d)))**2, -0.007 + r*sin(radians(d))*k) for d in ds] for r, y, dip, k in ((0.0630, 1.4790, 0.006, 0.98), (0.0900, 1.4660, 0.022, 0.98), (0.1130, 1.4520, 0.046, 1.02))]
        rows[2][0], rows[2][1] = (s*0.0170, 1.4170, 0.0935), (s*0.0420, 1.4040, 0.1020)
        rim = [people.add(p, (0, -1, 0), 0.0050) for p in rows[2]]
        solid(a, [(tri, (0, p[k][1] - 0.05, -0.007), BLOUSE2 if i == 2 else None) for i, (p, q) in enumerate(zip(rows + [rim], rows[1:] + [rim])) if i < 3 for k in range(6) for tri in proud([p[k], p[k + 1], q[k + 1], q[k]], (0, p[k][1] - 0.05, -0.007))], BLOUSE)
        tube(a, [people.add(people.add(p, people.unit((p[0], 0.0, p[2])), -0.0060), (0, 1, 0), 0.0036) for p in rows[2]], 0.0016, 3, PIPING, (False, False))
        for (y0, d0), (y1, d1) in (((1.310, -22), (1.230, -46)), ((1.170, -18), (1.080, -44)), ((1.150, 22), (1.060, 44)), ((0.985, 30), (0.905, 44))):
            people.crease(a, MACK, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, MAC)
        c, u, v, m = people.frame(MACK, 0.958, way(s, 42))                                     # slanted pockets
        u, v = people.add(people.mix((0, 0, 0), u, 0.93), v, 0.36*s), people.add(people.mix((0, 0, 0), v, 0.93), u, -0.36*s)
        people.slab(a, (c, u, v, m), 0.118, 0.026, 0.0080, MAC3, 'matte', 0.003)
    brooch = people.frame(([(0, 1.400, -0.007, 0.105, 0.100), (0, 1.470, -0.007, 0.080, 0.078)], 16), 1.4330, 90, 0.0060)                                             # the sun, at her throat. She knows exactly what she is doing
    coin(a, brooch, 0.0095, 10, 0.0060, BRASS)
    badge(a, brooch, [(((0.0100*cos(tau*(k - 0.22)/8), 0.0100*sin(tau*(k - 0.22)/8)), (0.0165*cos(tau*k/8), 0.0165*sin(tau*k/8)), (0.0100*cos(tau*(k + 0.22)/8), 0.0100*sin(tau*(k + 0.22)/8))), 0.0030, BRASS) for k in range(8)])
    # front edge, buttons, belt pulled in one hole further than is comfortable
    flap(a, MACK, [(0.862, (101.0, 105.0)), (0.930, (101.0, 105.0)), (1.010, (101.0, 105.0)), (1.170, (101.0, 105.0)), (1.212, (91.0, 95.0))], 0.0040, MAC2)
    for y in (1.150, 0.950, 0.885):                                                            # right over left
        coin(a, people.frame(MACK, y, 96), 0.0100, 7, 0.0066, HORN)
    people.hoop(a, MACK, 1.008, 1.044, 0.0085, MAC2)
    fr = people.frame(MACK, 1.026, 90, 0.0110)
    P = lambda x, y, h: people.add(people.add(people.add(fr[0], fr[1], x), fr[2], y), fr[3], h)
    square = [P(x, y, 0.0030) for x, y in ((-0.020, -0.024), (0.020, -0.024), (0.020, 0.024), (-0.020, 0.024))]
    tube(a, square + square[:2], 0.0042, 4, TORT, (False, False), side=fr[3])
    tube(a, [P(-0.020, 0.0, 0.0050), P(0.022, 0.001, 0.0070)], 0.0022, 4, BRASS)
    people.slab(a, people.frame(MACK, 1.024, 111, 0.0085), 0.062, 0.028, 0.0045, MAC3, 'matte', 0.004)
    # storm flap on her right shoulder, breast pocket on her left. The comb lives in the pocket: see COMB MOUNT
    flap(a, MACK, [(1.262, (28, 50, 68)), (1.330, (14, 44, 70)), (1.404, (4, 38, 64))], 0.0080, MAC)
    pocket = people.frame(MACK, 1.246, way(-1, 52))
    people.slab(a, pocket, 0.074, 0.078, 0.0055, MAC3, 'matte', 0.003)
    people.slab(a, (people.add(pocket[0], pocket[2], 0.035), *pocket[1:]), 0.078, 0.014, 0.0090, MAC2, 'matte', 0.003)
    people.pad(a, MACK, [0.862, 0.930, 1.000], -92, -88, 1, 0.0040, MAC2)
    flap(a, MACK, [(1.250, (-128, -90, -52)), (1.330, (-150, -90, -30)), (1.404, (-160, -90, -20))], 0.0070, MAC)      # cape back


def loveday_leg(a, s, lod):
    """A mac to the knee with a raspberry lining, a tweed skirt that is nobody's business, tan tights."""
    skirt = ((0.466, 0.186, 0.142, 0.140, 0.008), (0.458, 0.199, 0.155, 0.153, 0.008), (0.600, 0.193, 0.149, 0.147, 0.005), (0.760, 0.187, 0.144, 0.142, 0.003), (0.925, 0.182, 0.139, 0.139, 0.002))
    lining = ((0.466, 0.186, 0.142, 0.140, 0.008), (0.640, 0.180, 0.137, 0.135, 0.005), (0.820, 0.174, 0.131, 0.130, 0.002))
    tweed = ((0.506, 0.152, 0.116, 0.112, 0.008), (0.660, 0.158, 0.121, 0.117, 0.005), (0.840, 0.162, 0.122, 0.121, 0.002))
    shin = ([(s*ANKLE, 0.098, -0.004, 0.0345, 0.0400), (s*ANKLE, 0.118, -0.005, 0.0375, 0.0430, 0, 0.030), (s*ANKLE, 0.134, -0.006, 0.0338, 0.0398, 0, -0.022), (s*ANKLE, 0.200, -0.010, 0.0400, 0.0480), (s*ANKLE, 0.330, -0.012, 0.0500, 0.0590),
             (s*(KNEE - 0.002), 0.420, 0.000, 0.0480, 0.0545), (s*KNEE, 0.526, 0.012, 0.0530, 0.0580)], 12)
    joint(a, 'thigh', s)
    if lod:
        half_coat(a, s, (skirt[1], skirt[3], skirt[4]), 5, MAC, lambda i, k: MAC2 if k in (0, 4) else None, 0.002*s)
        half_coat(a, s, (lining[0], lining[2]), 5, SILK, inside=True)
        people.stack(a, [(s*KNEE, 0.470, 0.014, 0.0580, 0.0630), (s*HIP, 0.800, 0.004, 0.0800, 0.0890)], 5, TIGHTS)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (0, 4, 6)], 6, TIGHTS)
        return
    half_coat(a, s, skirt, 8, MAC, lambda i, k: MAC2 if i == 0 or k in (0, 7) else MAC3 if (i + 2*k) % 7 == 3 else None, 0.002*s)
    half_coat(a, s, lining, 6, SILK, inside=True)
    half_coat(a, s, tweed, 6, TWEED, lambda i, k: TWEED2 if (i + k) % 2 else TWEED, 0.001*s)
    people.stack(a, [(s*KNEE, 0.470, 0.014, 0.0535, 0.0585), (s*(HIP - 0.002), 0.620, 0.010, 0.0640, 0.0700), (s*HIP, 0.820, 0.004, 0.0760, 0.0850)], 10, TIGHTS)
    joint(a, 'shin', s)
    skin(a, ringed(shin[0], 12), TIGHTS, pick=lambda i, k: TIGHTS2 if (i < 3 and k % 2) or (i == 5 and k in (2, 3)) else TIGHTS)
    if s < 0:                                                                                  # there is a ladder in her tights as well
        for i, y in enumerate((0.232, 0.252, 0.271, 0.289, 0.306, 0.322)):
            dash(a, people.frame(shin, y, way(s, 28), 0.0016), 0.0100 - 0.0011*i, 0.0024, TIGHTS3)
        people.pad(a, shin, [0.224, 0.330], way(s, 27.4), way(s, 28.6), 1, 0.0012, TIGHTS3)


def loveday_shoe(a, s, lod):
    """Proper lace-ups. You can see the sky in them."""
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.064, 0.038), (0.092, 0.076, 0.258), *CONKER)
        a.box((cx, 0.014, 0.041), (0.098, 0.028, 0.280), *HEEL)
        return
    rows = ((-0.092, 0.0290, 0.098), (-0.070, 0.0420, 0.112), (-0.020, 0.0445, 0.118), (0.038, 0.0440, 0.100), (0.094, 0.0470, 0.076), (0.146, 0.0420, 0.064), (0.176, 0.0220, 0.050))
    skin(a, [[(cx + i*w, 0.026 + j*(top - 0.026), z) for i, j in ((0.96, 0.0), (1.0, 0.40), (0.84, 0.78), (0.38, 1.0), (-0.38, 1.0), (-0.84, 0.78), (-1.0, 0.40), (-0.96, 0.0))] for z, w, top in rows], CONKER, (True, True),
         lambda i, k: CONKER2 if (i == 4 and k in (2, 3)) or (i == 0 and k in (2, 4)) or (i == 2 and k == 0) else CONKER)
    plan = ((-0.100, 0.026), (-0.076, 0.0440), (0.030, 0.0475), (0.100, 0.0515), (0.152, 0.0460), (0.184, 0.0235))
    edge = [(cx + w, z) for z, w in plan] + [(cx - w, z) for z, w in reversed(plan)]
    skin(a, [[(x, y + 0.010*max(0.0, (z - 0.11)/0.09)**2, z) for x, z in edge] for y in (0.0, 0.020, 0.030)], HEEL, (True, True), lambda i, k: HEEL if i == 0 else (0x7A4A30, 'paint'))
    for z, y in ((0.018, 0.1085), (0.038, 0.1015), (0.058, 0.0930)):
        tube(a, [(cx - 0.017, y, z), (cx + 0.017, y, z)], 0.0026, 3, LACE)
    for q in (1, -1):                                                                          # double bows
        tube(a, [(cx, 0.1140, 0.004), (cx + q*0.018, 0.1250, 0.008), (cx + q*0.029, 0.1130, 0.012), (cx + q*0.004, 0.1110, 0.007)], 0.0024, 3, LACE, (False, False))
        tube(a, [(cx, 0.1130, 0.006), (cx + q*0.016, 0.1080, 0.020), (cx + q*0.030, 0.0900, 0.024)], (0.0024, 0.0024, 0.0018), 3, LACE, (False, True))


def loveday_arm(a, s, lod):
    """Navy sleeve, starched cuff turned back over it, and the yellow gloves, which are not for washing up."""
    n = 10 if lod == 0 else 5
    up = ([(s*ELBOW, 1.078, 0.004, 0.0520, 0.0570), (s*(ELBOW - 0.003), 1.130, 0.004, 0.0560, 0.0610, -0.006), (s*(ELBOW - 0.006), 1.180, 0.003, 0.0540, 0.0595, -0.006), (s*(SHOULDER + 0.009), 1.260, 0.001, 0.0600, 0.0655),
           (s*(SHOULDER - 0.010), 1.336, -0.001, 0.0650, 0.0705), (s*(SHOULDER - 0.030), 1.392, -0.003, 0.0580, 0.0630), (s*(SHOULDER - 0.054), 1.426, -0.005, 0.0370, 0.0440)], n)
    low = ([(s*(ELBOW + 0.0072), 0.960, 0.0197, 0.0500, 0.0550), (s*(ELBOW + 0.0054), 0.996, 0.0157, 0.0505, 0.0560), (s*(ELBOW + 0.003), 1.050, 0.0100, 0.0525, 0.0580), (s*ELBOW, 1.114, 0.0040, 0.0530, 0.0580)], n)
    flare = [(s*WRIST, 0.858, 0.0300, 0.0318, 0.0356), (s*WRIST, 0.874, 0.0298, 0.0336, 0.0376), (s*WRIST, 0.889, 0.0285, 0.0322, 0.0360), (s*(WRIST - 0.0015), 0.908, 0.0262, 0.0374, 0.0417),
             (s*(WRIST - 0.003), 0.934, 0.0230, 0.0478, 0.0528), (s*(WRIST - 0.0035), 0.9400, 0.0222, 0.0508, 0.0560), (s*(WRIST - 0.0035), 0.9430, 0.0222, 0.0440, 0.0490)]
    cuff = [(s*(WRIST - 0.0035), 0.930, 0.0225, 0.0420, 0.0465), (s*(WRIST - 0.0040), 0.946, 0.0215, 0.0520, 0.0572), (s*(ELBOW + 0.0060), 0.990, 0.0165, 0.0570, 0.0628), (s*(ELBOW + 0.0058), 0.996, 0.0160, 0.0560, 0.0618), (s*(ELBOW + 0.0058), 0.992, 0.0160, 0.0515, 0.0570)]
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [up[0][0], up[0][4], up[0][6]], 5, MAC, top=True)
        joint(a, 'forearm', s)
        people.cloth(a, [low[0][0], low[0][3]], 5, MAC)
        people.stack(a, [cuff[1], cuff[2]], 6, BLOUSE)
        people.stack(a, [flare[0], flare[2], flare[5]], 6, *YELLOW)
        return hand(a, s, 1, YELLOW, 0.45, 1.04)
    people.cloth(a, up[0], n, MAC, top=True)
    for (y0, d0), (y1, d1) in (((1.325, 95), (1.268, 50)), ((1.330, -95), (1.266, -48)), ((1.210, 60), (1.160, 108)), ((1.200, -58), (1.150, -112))):
        people.crease(a, up, (y0, way(s, d0)), (y1, way(s, d1)), 0.026, 0.009, MAC)
    joint(a, 'forearm', s)
    people.cloth(a, low[0], n, MAC)
    people.crease(a, low, (1.080, way(s, 50)), (1.030, way(s, 105)), 0.026, 0.008, MAC)
    skin(a, ringed(cuff, 12), BLOUSE, pick=lambda i, k: BLOUSE2 if i > 1 else BLOUSE)
    people.stack(a, [(cuff[2][0], 0.9830, 0.0173, 0.0575, 0.0633), (cuff[2][0], 0.9865, 0.0169, 0.0580, 0.0638)], 12, PIPING)
    coin(a, people.frame((cuff[1:3], 12), 0.966, way(s, 6)), 0.0062, 6, 0.0040, (0xF2F0E8, 'paint'))
    skin(a, ringed(flare, 14), YELLOW, (True, False), lambda i, k: YELLOW2 if i in (1, 5) or (i == 2 and k % 3 == 0) else YELLOW3 if i == 4 or (i == 3 and k % 4 == 1) else YELLOW)
    hand(a, s, 0, YELLOW, 0.45, 1.04)
    for z, x in ((0.0785, 0.0160), (0.0580, 0.0220), (0.0360, 0.0222), (0.0165, 0.0180)):       # shine on the knuckles
        dash(a, ((s*(WRIST + x + 0.0018), 0.8010, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0100, 0.0120, YELLOW3)


def bob(rows, m, tuck=0.013):
    """A head of hair open at the face. rows are (y, half width, front, back, degrees from the nose where it starts, centre z). Each row has its two front edges tucked under."""
    out = []
    for y, rx, rf, rb, open_, cz in rows:
        at = lambda d, g: ((rx - g)*sin(radians(d)), y, cz + ((rf if cos(radians(d)) >= 0 else rb) - g)*cos(radians(d)))
        ds = [open_ + (360 - 2*open_)*k/m for k in range(m + 1)]
        out.append([at(open_ + 3, tuck)] + [at(d, 0.0) for d in ds] + [at(357 - open_, tuck)])
    return out


def open_skin(a, lines, key, pick=None, axis=(0.0, -0.012)):
    """Faces between open rows, looking away from an upright axis at x, z."""
    faces = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(len(p) - 1):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            c = (axis[0], centre(quad)[1] - 0.02, axis[1])
            faces += [(tri, c, pick(i, k) if pick else None) for tri in proud(quad, c)]
    solid(a, faces, key)


BOB = ((1.540, 0.0800, 0.0600, 0.0880, 64, -0.012), (1.528, 0.0900, 0.0700, 0.0960, 60, -0.012), (1.546, 0.0985, 0.0790, 0.1040, 57, -0.012), (1.590, 0.1000, 0.0830, 0.1070, 58, -0.012), (1.640, 0.0970, 0.0880, 0.1090, 57, -0.012),
       (1.688, 0.0900, 0.0900, 0.1050, 44, -0.012), (1.726, 0.0760, 0.0820, 0.0920, 14, -0.012), (1.750, 0.0510, 0.0560, 0.0640, 2, -0.012))


def on_bob(rows, d, y, lift):
    """Point on the bob d degrees round from the nose towards +X, lift off the surface. It carries on over the forehead where the hair itself is open."""
    rx, rf, rb, cz = (table([(r[0], r[j]) for r in rows[2:]], y) + (lift if j < 5 else 0.0) for j in (1, 2, 3, 5))
    c = cos(radians(d))
    return (rx*sin(radians(d)), y, cz + (rf if c >= 0 else rb)*c)


def loveday_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.985, 0.001, 0.001)
    if lod:
        open_skin(a, bob([BOB[i] for i in (1, 3, 5, 7)], 8), 'hair', lambda i, k: 'trim' if (i + k) % 4 == 1 else 'hair')
        solid(a, [(bob([BOB[7]], 8)[0][1:-1], (0, 1.70, 0), None)], 'trim')
        for j in (0, 1):
            tube(a, [on_bob(BOB, d, y, 0.0040) for d, y in ((-28 + 8*j, 1.7440), (6 + 4*j, 1.7180 + 0.0160*j), (57, 1.6920 + 0.0120*j))], (0.010, 0.018, 0.010), 4, 'hair' if j else 'trim', (False, False), 0.6)
        a.box((0.0760, 1.7050, 0.0480), (0.012, 0.012, 0.034), *SCARLET)
        a.mesh([(0, 1.648, 0.082), (0, 1.592, 0.122), (-0.014, 1.584, 0.082), (0.014, 1.584, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        a.box((0, 1.5530, 0.0810), (0.034, 0.008, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.028, 1.6310, 0.0835), (0.019, 0.009, 0.010), 0x3A2A22)
            a.box((s*0.029, 1.6540, 0.0840), (0.030, 0.006, 0.012), SLATEY)
            a.box((s*0.050, 1.592, 0.0620), (0.028, 0.022, 0.028), 0xEDB8A0)
            ring = [(s*(0.0300 + 0.0220*cos(t)), 1.6130 + 0.0170*sin(t), 0.1000 - 0.35*abs(0.0220*cos(t) + 0.008)) for t in (tau*k/5 for k in range(6))]
            tube(a, ring, 0.0026, 3, TORT, (False, False))
        return
    # the bob: cut by herself, dead level, every six weeks since 1983
    lines = bob(BOB, 16)
    open_skin(a, lines, 'hair', lambda i, k: SLATEY if i == 0 else 'trim' if (k + i//2) % 5 == 1 else 0xBABCBB if (2*k + i) % 7 == 3 else 'hair')
    solid(a, [(lines[-1][1:-1], (0, 1.70, 0), None)], 'trim')
    for i in range(6):                                                                         # parted on her left, everything sent across to the clip
        line = [on_bob(BOB, d, y, h) for d, y, h in ((-30 + 3*i, 1.7440, 0.0010), (-4, 1.7140 + 0.0068*i, 0.0050), (26, 1.7030 + 0.0080*i, 0.0060), (55 + 3*i, 1.6910 + 0.0050*i, 0.0040))]
        tube(a, line, (0.0050, 0.0100, 0.0110, 0.0064), 5, ('trim', 'hair', 0xBABCBB)[i % 3], (True, True), 0.60)
    tube(a, [on_bob(BOB, d, y, h) for d, y, h in ((-32, 1.7440, 0.0010), (-45, 1.7150, 0.0050), (-55, 1.6700, 0.0050), (-59, 1.6250, 0.0010))], (0.0050, 0.0100, 0.0105, 0.0030), 5, 'trim', (True, False), 0.6)
    a.beam(on_bob(BOB, 52, 1.7040, 0.0130), on_bob(BOB, 77, 1.6960, 0.0130), 0.0110, *SCARLET, depth=0.0070)                                                         # the barrette
    a.beam(on_bob(BOB, 56, 1.7028, 0.0135), on_bob(BOB, 73, 1.6974, 0.0135), 0.0040, *BRASS, depth=0.0090)
    # a face that has seen every excuse there is
    gaze_ = 0.0022
    for s in (1, -1):
        a.box((s*0.0275, 1.6300, 0.0805), (0.026, 0.0130, 0.0120), 0xF4EFE2)
        a.box((s*0.0275, 1.6305, 0.0840), (0.012, 0.0120, 0.0100), 0x3A2A22)
        a.box((s*0.0275, 1.6395 - 0.5*gaze_, 0.0842), (0.030, 0.0062 + gaze_, 0.0125), 0xDFB296)
        tube(a, [(s*0.0125, 1.6510 + 0.0020*(s > 0), 0.0840), (s*0.0285, 1.6590 + 0.0030*(s > 0), 0.0820), (s*0.0435, 1.6520, 0.0670)], (0.0026, 0.0034, 0.0008), 4, SLATEY, (True, False))
        a.box((s*0.0510, 1.5960, 0.0615), (0.029, 0.0200, 0.0290), 0xEDB8A0)
        solid(a, [(((s*0.0420, 1.5840, 0.0760), (s*0.0640, 1.5760, 0.0500), (s*0.0500, 1.5500, 0.0670)), (s*0.03, 1.56, 0.02), None), (((s*0.0420, 1.5840, 0.0760), (s*0.0500, 1.5500, 0.0670), (s*0.0370, 1.5440, 0.0800)), (s*0.03, 1.56, 0.02), 'skin')], 0xE2B598)   # jowls, small, and carried well
        for y, d, w, h in ((1.6150, 66, 0.0220, 0.0026), (1.6320, 40, 0.0130, 0.0024), (1.6240, 38, 0.0140, 0.0024), (1.6170, 40, 0.0120, 0.0024), (1.6830, 74, 0.0260, 0.0022), (1.6740, 78, 0.0200, 0.0022)):
            dash(a, people.frame(prof, y, way(s, d), 0.0022), w, h, 'wall')
        a.beam((s*0.0185, 1.5890, 0.0880), (s*0.0290, 1.5600, 0.0815), 0.0034, 'wall', 'matte', depth=0.008)      # the line that is either a smile or a warning
        a.beam((s*0.0200, 1.5540, 0.0855), (s*0.0235, 1.5420, 0.0825), 0.0028, 'wall', 'matte', depth=0.008)
        a.box((s*0.0170, 1.5555 + 0.0020*(s < 0), 0.0800), (0.0070, 0.0050, 0.0110), 0x9C5548)
        ring = [(s*(0.0300 + 0.0215*cos(t)), 1.6110 + 0.0165*sin(t), 0.1010 - 0.40*max(0.0, 0.0300 + 0.0215*cos(t) - 0.018)) for t in (tau*k/10 for k in range(10))]
        tube(a, ring + ring[:2], 0.0019, 3, TORT, (False, False))
        tube(a, [ring[1], (s*0.0720, 1.6240, 0.0560), (s*0.0960, 1.6320, 0.0260)], 0.0018, 3, TORT, (False, False))
        cord = [(s*0.0960, 1.6320, 0.0300), (s*0.1040, 1.5900, 0.0420), (s*0.1070, 1.5350, 0.0360), (s*0.1010, 1.4900, 0.0060), (s*0.0820, 1.4700, -0.0560), (0.0, 1.4680, -0.1040)]
        tube(a, cord, 0.0018, 3, BEADS, (False, False))
        for k in (1, 2):
            tube(a, [people.mix(cord[k], cord[k + 1], t) for t in (-0.05, 0.0, 0.05)], (0.0012, 0.0042, 0.0012), 5, BEADS, (False, False))
    tube(a, [(-0.0095, 1.6150, 0.1000), (0.0, 1.6190, 0.1050), (0.0095, 1.6150, 0.1000)], 0.0019, 3, TORT, (False, False))
    a.mesh([(0, 1.650, 0.083), (0, 1.612, 0.103), (0, 1.590, 0.124), (-0.0142, 1.583, 0.083), (0.0142, 1.583, 0.083), (-0.0085, 1.614, 0.086), (0.0085, 1.614, 0.086)], [(0, 1, 6), (0, 5, 1), (1, 2, 6), (1, 5, 2), (2, 4, 6), (2, 5, 3), (2, 3, 4)], 'skin')
    a.box((0, 1.5530, 0.0810), (0.031, 0.0072, 0.0120), 0x9C5548)
    a.box((0, 1.5060, 0.0800), (0.030, 0.0190, 0.0130), 'skin')


def loveday(a, lod):
    a.asset('loveday', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.142, 0.112), (0, 0.870, 0.0, 0.166, 0.126), (0, 0.965, 0.0, 0.154, 0.116)][::1 if lod == 0 else 2], (12, 6)[lod], TWEED, bottom=True)
    loveday_torso(a, lod)
    loveday_head(a, lod)
    for s in (-1, 1):
        loveday_leg(a, s, lod)
        loveday_shoe(a, s, lod)
        loveday_arm(a, s, lod)


# ----------------------------------------------------------------------------
# comb. Has been through every head in the county, one tooth short
# ----------------------------------------------------------------------------
def comb(a, lod):
    """Stands on its own origin at the mouth of the pocket: +Y up out of it, +Z the outward face, teeth towards +X."""
    a.asset('comb', lod)
    spine = [(-0.0095, y, 0.0) for y in (-0.080, -0.052, -0.030, -0.006, 0.022, 0.047)]
    mottle = ((0x5E3520, 'paint'), (0x8A5430, 'paint'), (0x4A2817, 'paint'), (0xA36A3A, 'paint'), (0x5E3520, 'paint'))
    if lod:
        a.box((-0.0095, -0.0165, 0.0), (0.0105, 0.1270, 0.0050), *mottle[0])
        a.box((0.0055, -0.0165, 0.0), (0.0190, 0.1240, 0.0024), *mottle[1])
        return
    tube(a, spine, 0.0062, 6, mottle[0], (True, True), 0.45, side=(1, 0, 0), pick=lambda i, k: mottle[i])
    for y in (-0.0785, 0.0455):
        tube(a, [(-0.0080, y, 0.0), (0.0060, y, 0.0), (0.0155, y*0.995, 0.0)], (0.0024, 0.0022, 0.0012), 5, mottle[2], (False, True))
    teeth = [(0.0400 - 0.0047*i, 0.0017) for i in range(12)] + [(-0.0170 - 0.0033*i, 0.0012) for i in range(18)]                              # coarse at the top for wet hair, fine below for boys
    faces = []
    for i, (y, w) in enumerate(teeth):
        if i == 7:                                                                             # left in a Year Nine in 1994
            continue
        root, tip = [(-0.0050, y - w, 0.0015), (-0.0050, y + w, 0.0015), (-0.0050, y, -0.0019)], (0.0150 - 0.0008*(i % 3), y, 0.0)
        faces += [((root[k], root[(k + 1) % 3], tip), (0.0, y, 0.0), mottle[(i*2 + k) % 4] if i % 5 == 0 else mottle[0]) for k in range(3)]
    solid(a, faces, mottle[0])


# ----------------------------------------------------------------------------
# rosecan. Weather, by the gallon
# ----------------------------------------------------------------------------
ZINC, ZINC2, ZINC3, DULL, RUSTY, PATCH = (0x9FAAAD, 'metal'), (0x8B979A, 'metal'), (0xB5BFC1, 'metal'), (0x5F696C, 'matte'), (0x8C5E3E, 'matte'), (0xE6DEC4, 'matte')
ROSE, ROSE2, ROSE3, TURNED = (0xC79A3E, 'metal'), (0xA67C2C, 'metal'), (0xE0BA62, 'metal'), (0x9C6A3A, 'paint')
GRIP, WIDE, LONG = (0.0, 0.1835, -0.2070), (0.0, 0.8173, -0.5762), (0.0, 0.5762, 0.8173)        # rear handle: middle of the grip, along the bar from little finger to index, and the way the knuckles point
SPOUT_END, POUR = (0.0, 0.2920, 0.3300), (0.0, 0.5000, 0.8660)                                  # the rose looks along POUR when the can stands level
DENTS = (((-0.060, 0.112, 0.118), 0.062, 0.0120), ((-0.098, 0.140, -0.034), 0.048, 0.0080), ((0.058, 0.184, 0.120), 0.042, 0.0070), ((0.044, 0.030, -0.124), 0.046, 0.0070))


def oval(m):
    """Unit plan of the can: flat along both sides from z -0.46 to 0.46, round at the ends with m points in each."""
    ends = [(cos(pi*j/(m + 1)), 0.46 + 0.54*sin(pi*j/(m + 1))) for j in range(1, m + 1)]
    return [(1.0, -0.46), (1.0, 0.46)] + ends + [(-1.0, 0.46), (-1.0, -0.46)] + [(-x, -z) for x, z in ends]


def knocked(p):
    """Everything it has been dropped on. The flat of the +X side is left alone for the lettering."""
    x, y, z = p
    for (cx, cy, cz), r, deep in DENTS:
        f = deep*max(0.0, 1 - ((x - cx)**2 + (y - cy)**2 + (z - cz)**2)/r**2)**2
        d = sqrt(x*x + z*z) or 1.0
        x, z = x - f*x/d, z - f*z/d
    return (x, y, z)


def rosecan(a, lod):
    a.asset('rosecan', lod)
    top = [(0, 0.232, 0.112), (0, 0.290, 0.104), (0, 0.330, 0.076), (0, 0.349, 0.036), (0, 0.352, 0.000), (0, 0.346, -0.044), (0, 0.326, -0.084), (0, 0.288, -0.116), (0, 0.232, -0.1345)]
    rear = [(0, 0.205, -0.131), (0, 0.236, -0.172), (0, 0.260, -0.212), (0, 0.2660, -0.236), (0, 0.2580, -0.2515), (0, 0.2415, -0.2479), (0, 0.1310, -0.1700), (0, 0.1080, -0.1525), (0, 0.0920, -0.1320)]
    spout = [(0, 0.052, 0.112), (0, 0.060, 0.150), (0, 0.118, 0.212), (0.003, 0.205, 0.272), SPOUT_END]
    face = [people.add(SPOUT_END, POUR, t) for t in (-0.012, 0.008, 0.012, 0.016, 0.030, 0.046, 0.0515, 0.0555, 0.0585, 0.0605)]
    wide = (0.0185, 0.0200, 0.0215, 0.0192, 0.0270, 0.0440, 0.0462, 0.0452, 0.0330, 0.0150)
    if lod:
        plan = oval(3)
        rows = ((0.000, 0.0990, 0.1340), (0.180, 0.0985, 0.1335), (0.230, 0.1025, 0.1375), (0.230, 0.0960, 0.1310), (0.070, 0.0940, 0.1290))
        loops = [[(w*x, y, l*z) for x, z in plan] for y, w, l in rows]
        skin(a, loops[:4], ZINC, (True, False), lambda i, k: ZINC2 if k % 3 == 0 else ZINC)
        skin(a, loops[3:], DULL, inward=True)
        solid(a, [(loops[4], (0, 0, 0), None)], DULL)
        solid(a, [([(0.0960*x, 0.2310, 0.1310*z) for x, z in plan[1:6]], (0, 0, 0), None)], ZINC2)
        solid(a, [([(0.0996, y, z) for z, y in ((-0.058, 0.070), (0.058, 0.070), (0.058, 0.166), (-0.058, 0.166))], (0, 0.1, 0), None)], PATCH)
        tube(a, [spout[i] for i in (0, 2, 4)], (0.0270, 0.0205, 0.0165), 5, ZINC, (False, False))
        tube(a, [face[i] for i in (0, 4, 6, 7)], (0.0190, 0.0270, 0.0465, 0.0450), 8, ROSE, (False, True))
        tube(a, [(0, 0.230, 0.137), (0, 0.244, 0.286)], 0.0050, 3, ZINC2, (False, False))
        tube(a, [top[i] for i in (0, 2, 4, 6, 8)], (0.0070, 0.0075, 0.0120, 0.0075, 0.0070), 4, ZINC2, (False, False))
        tube(a, [rear[i] for i in (0, 2, 4, 6, 8)], 0.0100, 4, ZINC3, (False, False))
        return
    plan = oval(10)
    rows = ((0.0070, 0.0920, 0.1270), (0.0000, 0.0940, 0.1290), (0.0000, 0.0990, 0.1340), (0.0150, 0.1000, 0.1350), (0.0190, 0.0970, 0.1320), (0.0480, 0.0975, 0.1325), (0.0535, 0.1010, 0.1360), (0.0590, 0.0980, 0.1330), (0.0980, 0.0980, 0.1330), (0.1370, 0.0980, 0.1330),
            (0.1760, 0.0980, 0.1330), (0.1815, 0.1010, 0.1360), (0.1870, 0.0980, 0.1330), (0.2240, 0.0985, 0.1335), (0.2270, 0.1025, 0.1375), (0.2330, 0.1025, 0.1375), (0.2360, 0.0995, 0.1345), (0.2320, 0.0965, 0.1315))
    loops = [[knocked((w*x, y, l*z)) for x, z in plan] for y, w, l in rows]
    skin(a, loops, ZINC, pick=lambda i, k: RUSTY if i in (1, 2, 3) and (k*7 + i) % 11 < 2 else ZINC3 if (k*5 + i*3) % 11 == 0 else ZINC2 if (k*3 + i*7) % 5 < 2 else ZINC)      # spangle
    solid(a, [(loops[0], (0, 0.1, 0), None)], ZINC2)                                           # the bottom, which the low camera does see
    well = [[(0.0840*x, y, 0.1190*z) for x, z in plan] for y in (0.2050, 0.0140)]              # far enough in to stay behind the dents
    skin(a, [loops[-1]] + well, DULL, inward=True)
    solid(a, [(well[1], (0, 0, 0), None)], DULL)
    # half a lid over the front, with its edge folded back
    solid(a, [([(0.0965*x, 0.2335, 0.1315*z) for x, z in plan[1:13]], (0, 0, 0), None)], ZINC2)
    a.box((0, 0.2355, 0.0590), (0.1880, 0.0090, 0.0060), *ZINC3)
    # somebody's paint, somebody's rule. x 0.0996 is a true flat
    solid(a, [([(0.0996, y, z) for z, y in ((-0.0590, 0.0720), (-0.0540, 0.0690), (0.0120, 0.0700), (0.0180, 0.0725), (0.0570, 0.0695), (0.0600, 0.0760), (0.0590, 0.1600), (0.0540, 0.1670), (-0.0200, 0.1660), (-0.0260, 0.1640), (-0.0580, 0.1665), (-0.0605, 0.1560))], (0, 0.1, 0), None)], PATCH)
    for pts, key in ((((0.0480, 0.0700), (0.0570, 0.0700), (0.0595, 0.0790), (0.0530, 0.0770)), ZINC2), (((-0.0600, 0.1480), (-0.0560, 0.1500), (-0.0575, 0.1640), (-0.0600, 0.1620)), ZINC), (((-0.0590, 0.0740), (-0.0540, 0.0705), (-0.0500, 0.0725), (-0.0555, 0.0790)), RUSTY)):
        solid(a, [([(0.1010, y, z) for z, y in pts], (0, 0.1, 0), None)], key)                  # where it has chipped, all of it in the margins
    tube(a, spout, (0.0270, 0.0245, 0.0205, 0.0180, 0.0165), 12, ZINC, (False, False), pick=lambda i, k: ZINC2 if (k + 2*i) % 5 == 0 else ZINC3 if (k*3 + i) % 11 == 4 else ZINC)
    tube(a, [(0, 0.0495, 0.1240), (0, 0.0530, 0.1390)], (0.0345, 0.0280), 12, ZINC2, (False, False))
    tube(a, [(0, 0.2300, 0.1370), (0, 0.2440, 0.2860)], 0.0058, 4, ZINC2, flat=0.5, side=(1, 0, 0))
    # the rose: brass, spun, and the only thing she polishes
    tube(a, face, wide, 18, ROSE, (False, True), side=(1, 0, 0), pick=lambda i, k: ROSE3 if i in (1, 6) or (i == 4 and k % 6 == 1) else ROSE2 if i in (0, 2) or (i == 4 and k % 6 == 4) else ROSE)
    across, over = (1.0, 0.0, 0.0), people.cross(POUR, (1.0, 0.0, 0.0))
    holes = []
    for r, count, turn in ((0.0, 1, 0.0), (0.0090, 6, 0.0), (0.0180, 11, 0.3), (0.0270, 16, 0.1), (0.0355, 20, 0.2)):
        for j in range(count):
            t = tau*j/count + turn
            c = people.add(people.add(people.add(SPOUT_END, POUR, table(((0.0150, 0.0605), (0.0330, 0.0585), (0.0452, 0.0555)), r) + 0.0012), across, r*cos(t)), over, r*sin(t))
            holes.append(([people.add(people.add(c, across, 0.0015*x), over, 0.0015*y) for x, y in ((1, 0), (0, 1), (-1, 0), (0, -1))], SPOUT_END, None))
    solid(a, holes, (0x2A2216, 'matte'))
    # handles
    tube(a, top, 0.0066, 8, ZINC, (True, True), side=(1, 0, 0), pick=lambda i, k: ZINC3 if k in (1, 2) and i in (1, 6) else ZINC2 if k % 3 == 0 else ZINC)
    tube(a, [(0, 0.3500, 0.0340), (0, 0.3522, 0.0180), (0, 0.3524, -0.0080), (0, 0.3482, -0.0360)], (0.0112, 0.0128, 0.0130, 0.0110), 8, TURNED, side=(1, 0, 0), pick=lambda i, k: (0xB47F4A, 'paint') if (k + i) % 4 == 0 else TURNED)
    tube(a, rear, (0.0080, 0.0085, 0.0090, 0.0095, 0.0095, 0.0095, 0.0095, 0.0088, 0.0080), 8, ZINC2, (True, True), side=(1, 0, 0), pick=lambda i, k: ZINC3 if i == 5 and k % 2 else ZINC if i == 5 else ZINC2)                    # worn bright where the hand goes
    for y, z, h in ((0.2090, -0.1340, 0.044), (0.0940, -0.1345, 0.044)):
        a.box((0, y, z), (0.034, h, 0.0050), *ZINC2)
        for x in (-0.0115, 0.0115):
            a.box((x, y - 0.0150, z - 0.0030), (0.0070, 0.0070, 0.0050), *ZINC3)
    a.box((0, 0.2380, 0.1090), (0.032, 0.0050, 0.038), *ZINC2)
    a.box((0, 0.2345, -0.1385), (0.032, 0.030, 0.0050), *ZINC2)
    for x in (-0.0110, 0.0110):
        a.box((x, 0.2410, 0.1210), (0.0070, 0.0050, 0.0070), *ZINC3)


# ----------------------------------------------------------------------------
# washmitt. One hand, one shot, five things to remember
# ----------------------------------------------------------------------------
def on_grip(d, w, l):
    """A point on the glove: d out from the bar towards the back of the hand (+X), w along the bar towards the index finger, l the way the knuckles point."""
    return people.add(people.add(people.add(GRIP, (1.0, 0.0, 0.0), d), WIDE, w), LONG, l)


def hose(line, rs, n, side, along):
    """Loops at each point of a line with two radii apiece: one along side, one across it. along is the way each loop faces, so a rolled edge can double back."""
    loops, e = [], side
    for p, (u, v), d in zip(line, rs, along):
        e = people.unit(people.add(e, d, -people.dot(e, d)))
        f = people.cross(d, e)
        loops.append([people.add(people.add(p, e, u*cos(tau*(k + 0.5)/n)), f, v*sin(tau*(k + 0.5)/n)) for k in range(n)])
    return loops


def washmitt(a):
    a.asset('washmitt', 0)
    out = (1.0, 0.0, 0.0)
    # palm and back. The back is one flat rectangle, 66 by 60, at d 0.0475
    def ring(l, half, d0, d1, p):
        return [on_grip(d, w, l) for d, w in ((d1, 0.030*p), (d1, -0.030*p), (d1 - 0.0100, 0.0020 - half), (d1 - 0.0230, -half), (d0 + 0.0035, 0.0080 - half), (d0, -0.0130), (d0, 0.0130), (d0 + 0.0035, half - 0.0080), (d1 - 0.0230, half), (d1 - 0.0100, half - 0.0020))]
    block = [ring(-0.1000, 0.0310, 0.0125, 0.0465, 0.72), ring(-0.0780, 0.0370, 0.0110, 0.0475, 1.0), ring(-0.0120, 0.0440, 0.0115, 0.0475, 1.0), ring(0.0010, 0.0452, 0.0130, 0.0465, 1.08), ring(0.0100, 0.0440, 0.0200, 0.0420, 1.12)]
    skin(a, block, YELLOW, (True, True), lambda i, k: YELLOW3 if i > 1 and k == 0 else YELLOW2 if k in (4, 5, 6) else YELLOW)
    # fingers, shut round the bar. Loose rubber, so every joint has a ruck in it
    for j, (w, r, tight) in enumerate(((0.0345, 0.0120, 1.06), (0.0118, 0.0124, 1.0), (-0.0112, 0.0120, 0.98), (-0.0332, 0.0108, 0.94))):
        path = ((0.0335, -0.0060, 1.06), (0.0355, 0.0080, 1.10), (0.0318, 0.0205, 1.00), (0.0195, 0.0285, 1.07), (0.0015, 0.0292, 0.97), (-0.0150, 0.0208, 1.03), (-0.0218, 0.0035, 0.95), (-0.0205, -0.0092, 0.66))
        line = [on_grip(d*tight, w*(1 - 0.05*min(i, 4)/4), l*tight) for i, (d, l, _) in enumerate(path)]
        tube(a, line, [r*k for _, _, k in path], 9, YELLOW, (False, True), side=WIDE, pick=lambda i, k, j=j: YELLOW3 if i in (1, 3) and k in (6, 7) else YELLOW2 if i in (2, 4) and (k + j) % 3 == 0 else YELLOW)
    thumb = ((0.0270, 0.0280, -0.0720, 0.0165), (0.0185, 0.0440, -0.0510, 0.0170), (0.0020, 0.0565, -0.0315, 0.0150), (-0.0230, 0.0605, -0.0125, 0.0138), (-0.0280, 0.0590, 0.0080, 0.0130), (-0.0266, 0.0570, 0.0250, 0.0118), (-0.0238, 0.0555, 0.0345, 0.0070))
    tube(a, [on_grip(d, w, l) for d, w, l, _ in thumb], [r for *_, r in thumb], 9, YELLOW, (False, True), side=out, pick=lambda i, k: YELLOW3 if i == 3 and k in (2, 3) else YELLOW2 if (i*2 + k) % 7 == 0 else YELLOW)
    for w0, w1, l0, l1 in ((0.036, 0.047, -0.030, -0.052), (0.030, 0.040, -0.014, -0.030)):     # rucks in the web of the thumb
        tube(a, [on_grip(0.0400, w0, l0), on_grip(0.0350, (w0 + w1)/2 + 0.002, (l0 + l1)/2), on_grip(0.0240, w1, l1)], (0.0012, 0.0050, 0.0012), 4, YELLOW3, (False, False))
    # wrist, wrinkles, and the rolled cuff. arm is where her elbow is when the can is tipped forty degrees
    arm, back_ = people.unit((0.060, -0.872, -0.495)), people.add((0, 0, 0), LONG, -1.0)
    q = [on_grip(0.0300, -0.0010, -0.0930)]
    for d, step in ((back_, 0.0180), (people.unit(people.add(back_, arm)), 0.0160), (arm, 0.0130), (arm, 0.0120), (arm, 0.0120), (arm, 0.0200), (arm, 0.0220), (arm, 0.0050), (arm, 0.0040)):
        q.append(people.add(q[-1], d, step))
    line = q + [people.add(q[-1], arm, -0.0060)]
    rs = ((0.0190, 0.0330), (0.0208, 0.0338), (0.0236, 0.0326), (0.0262, 0.0340), (0.0254, 0.0312), (0.0292, 0.0342), (0.0368, 0.0400), (0.0466, 0.0492), (0.0500, 0.0526), (0.0484, 0.0510), (0.0436, 0.0462))
    along = [back_, people.unit(people.add(back_, arm, 0.35)), people.unit(people.add(arm, back_, 0.35))] + [arm]*8
    skin(a, hose(line, rs, 16, out, along), YELLOW, pick=lambda i, k: YELLOW2 if i in (3, 9) or (i == 1 and k % 3 == 0) else YELLOW3 if i in (7, 8) and k % 5 else YELLOW)
    # starched cuff, a pearl button, and the mac
    at = lambda t: people.add(q[-1], arm, t)
    skin(a, hose([at(-0.030), at(0.004), at(0.046), at(0.052), at(0.047)], ((0.0360, 0.0385), (0.0470, 0.0498), (0.0520, 0.0552), (0.0512, 0.0544), (0.0462, 0.0492)), 16, out, [arm]*5), BLOUSE, pick=lambda i, k: BLOUSE2 if i > 1 else BLOUSE)
    skin(a, hose([at(0.0395), at(0.0425)], ((0.0526, 0.0558), (0.0530, 0.0562)), 16, out, [arm]*2), PIPING)
    c = people.add(at(0.021), out, 0.0488)
    v = people.unit(people.add(arm, out, -people.dot(arm, out)))
    coin(a, (c, people.cross(v, out), v, out), 0.0068, 8, 0.0046, (0xF2F0E8, 'paint'))
    cloth = hose([at(0.040), at(0.066), at(0.100), at(0.128), at(0.168), at(0.205), at(0.255)], ((0.0455, 0.0485), (0.0505, 0.0540), (0.0482, 0.0528), (0.0540, 0.0575), (0.0520, 0.0572), (0.0585, 0.0620), (0.0570, 0.0610)), 16, out, [arm]*7)
    skin(a, cloth, MAC, (False, True), lambda i, k: MAC2 if (i*3 + k) % 7 == 0 else MAC3 if (i + 2*k) % 9 == 2 else MAC)
    for i, k in ((1, 0), (2, 13), (3, 2), (1, 5)):                                             # folds running into the elbow
        tube(a, [cloth[i][k], people.add(people.mix(cloth[i][k], cloth[i + 1][(k + 1) % 16], 0.5), out, 0.0040), cloth[i + 1][(k + 2) % 16]], (0.0012, 0.0060, 0.0012), 4, MAC3, (False, False))
    for d, w, l, s in ((0.0300, -0.0440, -0.0300, 1.0), (0.0180, -0.0440, -0.0560, 0.8), (-0.0130, -0.0440, 0.0190, 0.9), (0.0340, -0.0445, 0.0040, 0.7)):         # it is raining in Wick
        p = on_grip(d, w, l)
        tube(a, [people.add(p, (0, 1, 0), 0.0040*s), people.add(p, (0, -1, 0), 0.0040*s), people.add(p, (0, -1, 0), 0.0100*s)], (0.0006, 0.0042*s, 0.0020*s), 6, (0xD8ECF2, 'paint'), (False, True))


# ----------------------------------------------------------------------------
# portrait tools
# ----------------------------------------------------------------------------
def bare_face(a, name, P):
    a.asset(name, 0)
    a.part('head', portraits.PIVOT)
    lv = portraits.levels(P)
    portraits.skull(a, lv, P)
    return lv, portraits.features(a, lv, P)


def jawline(lv):
    """Like the surface portraits.features hands back, but it knows the jaw narrows, so low patches lie on the skin."""
    def T(x, y, lift):
        l = portraits.between(lv, y)
        s = min(abs(x)/l[1], 0.98)
        for _ in range(4):
            s = min(abs(x)/(l[1]*(1 - l[4]*(1 - s*s))), 0.985)
        return (x, y, portraits.CZ + l[2]*sqrt(1 - s*s) + lift)
    return T


def patch(a, O, pts, lift, key):
    portraits.out(a, [O(x, y, lift) for x, y in pts], BACK, *full(key))


def swell(a, O, pts, h, key, key2=None):
    """Soft raised facet: an outline on the skin rising to a point h above its middle."""
    m = O(sum(x for x, y in pts)/len(pts), sum(y for x, y in pts)/len(pts), h)
    for i, (p, q) in enumerate(zip(pts, pts[1:] + pts[:1])):
        portraits.out(a, [m, O(*p, 0.0006), O(*q, 0.0006)], BACK, *full(key2 if key2 and i % 2 else key))


def stroke(a, O, pts, w, lift, key):
    """Line drawn on a face. w is half its width at each point, measured across the line whichever way it runs."""
    for (x0, y0), (x1, y1), w0, w1 in zip(pts, pts[1:], w, w[1:]):
        d = sqrt((x1 - x0)**2 + (y1 - y0)**2)
        nx, ny = (y0 - y1)/d, (x1 - x0)/d
        portraits.out(a, [O(x0 - nx*w0, y0 - ny*w0, lift), O(x1 - nx*w1, y1 - ny*w1, lift), O(x1 + nx*w1, y1 + ny*w1, lift), O(x0 + nx*w0, y0 + ny*w0, lift)], BACK, *full(key))


def lid(a, O, s, key, key2, heavy=0.0):
    """Upper lid with some weight in it, from the crease down to the lashes. heavy lets it sag."""
    xs, fold, lash = (0.0158, 0.0228, 0.0310, 0.0396, 0.0474), (1.6318, 1.6368, 1.6384, 1.6374, 1.6330), (1.6238, 1.6282, 1.6290, 1.6284, 1.6258)
    rows = [[(x, y - 0.6*heavy, 0.0010) for x, y in zip(xs, fold)], [(x, 0.42*y0 + 0.58*y1 - heavy, 0.0060) for x, y0, y1 in zip(xs, fold, lash)], [(x, y - heavy, 0.0050) for x, y in zip(xs, lash)]]
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(4):
            portraits.out(a, [O(s*x, y, h) for x, y, h in (p[k], p[k + 1], q[k + 1], q[k])], BACK, *full(key2 if i == 0 and k in (0, 3) else key))


# ----------------------------------------------------------------------------
# loveday, close. Chin up. Not you, the car
# ----------------------------------------------------------------------------
CLOSEBOB = ((1.542, 0.0820, 0.0620, 0.1020, 64, -0.005), (1.529, 0.0930, 0.0720, 0.1110, 60, -0.005), (1.548, 0.1010, 0.0800, 0.1180, 57, -0.005), (1.592, 0.1020, 0.0840, 0.1210, 57, -0.005), (1.640, 0.0990, 0.0890, 0.1225, 56, -0.005),
            (1.684, 0.0930, 0.0920, 0.1200, 47, -0.005), (1.720, 0.0825, 0.0880, 0.1090, 28, -0.005), (1.750, 0.0610, 0.0690, 0.0850, 7, -0.005), (1.769, 0.0330, 0.0390, 0.0490, 2, -0.005))


def portraitloveday(a):
    P = dict(wide=0.985, cheek=0.0010, jaw=0.0022, chin=0.0008, taper=0.86, soft=0.0040, smile=(0.0012, 0.0026), lipw=0.0190, full=0.0046, iris=0x5F8AA8, brows=(0.0004, 0.0036), browy=1.6515, browtilt=0.0002, browth=0.0032,
             browkey=(SLATEY, 'matte'), nose=(0.0440, 0.0132, 0.0245), eyeopen=0.88, eyelift=0.0002, gaze=0.0, ears=(False, False))
    lv, O = bare_face(a, 'portraitloveday', P)
    T = jawline(lv)
    dark, soft, warm, glow, vein = 0xC2937A, 0xD8AC92, 0xECB49C, 0xF2CDB6, 0xD59A88
    for s in (1, -1):                                                                          # a small straight nose, for looking down
        solid(a, [([O(0, 1.6385, 0.0040), O(0, 1.6180, 0.0158), O(s*0.0080, 1.6140, 0.0020)], O(0, 1.622, -0.03), None), ([O(0, 1.6180, 0.0158), O(0, 1.6000, 0.0240), O(s*0.0080, 1.6140, 0.0020)], O(0, 1.612, -0.03), None),
                  ([O(0, 1.6000, 0.0240), O(s*0.0110, 1.6010, 0.0024), O(s*0.0080, 1.6140, 0.0020)], O(0, 1.601, -0.03), None)], 'skin')
        swell(a, O, [(s*0.0070, 1.5945), (s*0.0130, 1.5950), (s*0.0150, 1.5988), (s*0.0126, 1.6026), (s*0.0070, 1.6024)], 0.0096, 'skin')
        patch(a, O, [(s*0.0028, 1.5938), (s*0.0090, 1.5928), (s*0.0084, 1.5954), (s*0.0038, 1.5962)], 0.0068, 0x93604C)
        lid(a, O, s, 0xDDB094, dark, 0.0018)
        swell(a, O, [(s*0.0185, 1.6114), (s*0.0310, 1.6088), (s*0.0440, 1.6114), (s*0.0412, 1.6026), (s*0.0238, 1.6022)], 0.0040, soft, glow)
        stroke(a, O, [(s*0.0190, 1.6010), (s*0.0315, 1.5984), (s*0.0440, 1.6014)], (0.0003, 0.0010, 0.0003), 0.0022, dark)
        for y0, y1 in ((1.6240, 1.6325), (1.6205, 1.6245), (1.6170, 1.6155), (1.6135, 1.6065)):  # thirty-three years behind a viewfinder, one eye shut
            stroke(a, O, [(s*0.0505, y0), (s*0.0630, y1)], (0.0007, 0.0002), 0.0022, dark)
        swell(a, O, [(s*0.0350, 1.5930), (s*0.0500, 1.5860), (s*0.0690, 1.5980), (s*0.0700, 1.6110), (s*0.0520, 1.6090), (s*0.0410, 1.6050)], 0.0084, warm, glow)
        # the smile line, which could go either way, and the one under it, which could not
        stroke(a, O, [(s*0.0205, 1.5965), (s*0.0305, 1.5860), (s*0.0345, 1.5735), (s*0.0315, 1.5615)], (0.0003, 0.0014, 0.0015, 0.0003), 0.0028, dark)
        stroke(a, T, [(s*0.0205, 1.5650), (s*0.0245, 1.5560), (s*0.0236, 1.5470)], (0.0003, 0.0011, 0.0002), 0.0026, dark)
        swell(a, T, [(s*0.0470, 1.5740), (s*0.0680, 1.5760), (s*0.0660, 1.5560), (s*0.0480, 1.5440), (s*0.0380, 1.5520)], 0.0070, 'skin', soft)
        for x in (0.0035, 0.0085, 0.0135):
            stroke(a, O, [(s*x, 1.5728), (s*1.08*x, 1.5775)], (0.0004, 0.0001), 0.0030, vein)    # lipstick gets into these by ten o'clock
        stroke(a, O, [(s*0.0040, 1.6550), (s*0.0052, 1.6450)], (0.0002, 0.0006), 0.0022, dark)
    for y, w in ((1.6690, 0.034), (1.6780, 0.032)):
        stroke(a, O, [(-w, y - 0.0010), (-0.3*w, y + 0.0010), (0.35*w, y + 0.0018), (w, y + 0.0006)], (0.0002, 0.0007, 0.0008, 0.0002), 0.0020, soft)
    for y in (1.5080, 1.4920):
        stroke(a, O, [(-0.0320, y + 0.0040), (0.0010, y), (0.0330, y + 0.0036)], (0.0002, 0.0008, 0.0002), 0.0018, dark)
    swell(a, T, [(-0.0120, 1.5405), (0.0, 1.5355), (0.0120, 1.5405), (0.0092, 1.5485), (-0.0092, 1.5485)], 0.0062, 'skin', glow)
    # the bob, and every hair in it that has been told
    lines = bob(CLOSEBOB, 26)
    open_skin(a, lines, 'hair', lambda i, k: SLATEY if i == 0 else 'trim' if (k + i//2) % 6 == 1 else 0xBABCBB if (2*k + i) % 7 == 3 else 'hair', (0.0, -0.005))
    solid(a, [(lines[-1][1:-1], (0, 1.70, 0), None)], 'trim')
    for i, d in enumerate((64, 82, 102, 126, 153, 180, 207, 234, 258, 278, 296)):
        line = [on_bob(CLOSEBOB, d + e, y, h) for y, e, h in ((1.7380, 0, 0.0), (1.7020, 2, 0.0016), (1.6500, -1, 0.0020), (1.5950, 1, 0.0020), (1.5480, -2, 0.0))]
        tube(a, line, (0.0016, 0.0062, 0.0076, 0.0066, 0.0020), 4, ('trim', 0xBABCBB, 0x959899)[i % 3], (False, False), 0.45)
    for i in range(8):                                                                         # parted on her left, everything sent across to the clip
        line = [on_bob(CLOSEBOB, d, y, h) for d, y, h in ((-31 + 3*i, 1.7580 - 0.0010*i, 0.0010), (-17 + 2*i, 1.7300 + 0.0040*i, 0.0040), (5 + i, 1.7060 + 0.0062*i, 0.0056), (30, 1.6980 + 0.0068*i, 0.0060), (56 + 2*i, 1.6880 + 0.0046*i, 0.0036))]
        tube(a, line, (0.0040, 0.0078, 0.0092, 0.0096, 0.0050), 5, ('trim', 'hair', 0xBABCBB, 0x959899)[i % 4], (True, True), 0.56)
    for d0, r in ((-34, 0.0092), (-42, 0.0080)):
        tube(a, [on_bob(CLOSEBOB, d0 + e, y, h) for y, e, h in ((1.7560, 0, 0.0010), (1.7250, -8, 0.0044), (1.6880, -14, 0.0046), (1.6400, -18, 0.0040), (1.5900, -20, 0.0010))], (0.5*r, r, 1.1*r, 0.9*r, 0.2*r), 5, 'trim' if r > 0.009 else 'hair', (True, False), 0.56)
    clipped = [on_bob(CLOSEBOB, d, y, 0.0135) for d, y in ((49, 1.7050), (60, 1.7010), (72, 1.6955), (80, 1.6910))]                                                # a red barrette, the only thing about her that was ever young
    tube(a, clipped, (0.0040, 0.0062, 0.0062, 0.0040), 6, SCARLET, flat=0.6, side=(0, 1, 0))
    tube(a, [people.add(p, people.unit((p[0], 0.0, p[2])), 0.0036) for p in clipped[1:3]], 0.0016, 4, BRASS)
    # glasses, on their cord, for looking over
    for s in (1, -1):
        ring = [(s*(0.0310 + 0.0225*cos(t)), 1.6020 + 0.0170*sin(t), 0.1065 - 0.45*max(0.0, 0.0310 + 0.0225*cos(t) - 0.016)) for t in (tau*k/14 for k in range(14))]
        tube(a, ring + ring[:2], 0.0018, 3, TORT, (False, False))
        tube(a, [ring[1], (s*0.0800, 1.6160, 0.0520), (s*0.1035, 1.6260, 0.0230)], 0.0018, 4, TORT, (False, False))
        cord = [(s*0.1035, 1.6260, 0.0270), (s*0.1105, 1.5850, 0.0400), (s*0.1125, 1.5350, 0.0340), (s*0.1045, 1.4920, 0.0040), (s*0.0840, 1.4700, -0.0600), (0.0, 1.4660, -0.1120)]
        tube(a, cord, 0.0015, 3, BEADS, (False, False))
        for k, t in ((0, 0.45), (1, 0.20), (1, 0.75), (2, 0.40)):
            c, d = people.mix(cord[k], cord[k + 1], t), people.unit(people.sub(cord[k + 1], cord[k]))
            tube(a, [people.add(c, d, -0.0036), c, people.add(c, d, 0.0036)], (0.0010, 0.0036, 0.0010), 5, BEADS if (k + int(4*t)) % 2 else (0xF2EEE2, 'paint'), (False, False))
    tube(a, [(-0.0090, 1.6060, 0.1062), (0.0, 1.6095, 0.1105), (0.0090, 1.6060, 0.1062)], 0.0018, 4, TORT, (False, False))
    portraits.eyes(a, O, P)


def create(a):
    for lod in (0, 1):
        loveday(Fixed(a, LOVEDAY), lod)
        comb(a, lod)
        rosecan(a, lod)
    washmitt(a)
    portraitloveday(Fixed(a, LOVEDAY))
