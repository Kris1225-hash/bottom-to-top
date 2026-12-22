from pathlib import Path
import runpy
from types import SimpleNamespace
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
"""Hard Shoulder FM · group 99 · passengers. Denise, Audrey and Hector.

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way they face. Expects two module level names, people and portraits, holding the
functions of art/Models/people.py and art/Models/portraits.py. Every colour is fixed. Denise and Audrey are she, Hector is he.

  denise audrey hector                                     levels 0 1, the 13 parts of walker0 on walker0's pivots, standard height, neutral pose
  portraitdenise portraitaudrey portraithector             level 0, parts head eyes closed on (0, 1.50, -0.005)

ONE THING EACH   Denise is a yellow line with a dark edge either side, like the route on a map. Audrey is road tape on orange, the 'mark' material, round the body,
                 arms, shins and down the back. Hector is black with a white arm
SITTING          Denise's and Audrey's coats are split at the knee. Each thigh carries its half of the skirt down to y 0.450 and each shin carries the rest, to y
                 0.300 for Denise and 0.138 for Audrey. The top of the shin piece runs on under the thigh piece as a hood swept round the knee pin
                 (y 0.50, z 0.012). Nobody sees it standing. Bend the knee and it comes out over the front and keeps the coat closed to about 95 degrees.
                 Denise's halves meet in front, right over left. Audrey's hang open 14 to 17 degrees each side of the middle, over an emerald frock on the
                 thighs, stockings and good shoes on the shins
ROOM             sleeves out to x +-0.34 Denise and Hector, +-0.35 Audrey. Skirts x +-0.22, front z 0.18 at most, back z -0.142 above the knee and -0.130
                 below it. Tops: Denise's hair y 1.84, Audrey's bobble 1.84, leaning back to z -0.09, Hector's hair 1.79. Denise's hair blows to her left,
                 x -0.145, and back to z -0.170, the same walking and close to. All of it goes through rein(), which cannot give a point past x +-0.160 or
                 z -0.190, so the window shuts. Close to, nothing is over y 1.86 or under 1.47. Hector's boots are 0.36 long
HANDS            nothing at any wrist belongs to another part. Denise's are a third closed round a bar along Z through (+-0.268, 0.757), z 0.010 to 0.086:
                 hang the bag there. Audrey's are nearly open, Hector's right is open for the keys and his left a quarter closed past the plaster
HECTOR'S CAST    forearmL only, from the knuckles (-0.287, 0.798, 0.045) to below the elbow (-0.275, 1.040, 0.011), 0.12 across at the top, bright white with two turns of
                 road tape at y 0.896 to 0.926 and 0.992 to 1.022. A stave and eleven notes are drawn along the outside, no words, and a heart faces front.
                 The left sleeve is cut and rolled above the elbow on armL
HECTOR'S CHEST   for the box: frills stand to z 0.164 from y 1.10 to 1.38 and the bow tie to z 0.136, y 1.39 to 1.46. White heather on his left lapel, z 0.15
EARRINGS         Denise wears start on her right and finish on her left

Triangles by hand count, near and mid: denise 4667 1157, audrey 5027 1194, hector 5045 1103.
Portraits: denise 2541, audrey 2369, hector 2775.
"""
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012
KNEEPIN = (0.50, 0.012)                                                                         # y and z of the axis the shins turn on
BRASS, STEEL, GOLD = (0xC9A24A, 'metal'), (0x9BA6A8, 'metal'), (0xE5AE36, 'metal')
BACK = (0.0, 1.62, 0.0)


# ----------------------------------------------------------------------------
# tools. A key is a colour, a channel name, or (colour, material)
# ----------------------------------------------------------------------------
class Fixed:
    """The studio adapter with the live colour channels pinned to one person."""
    def __init__(self, a, tones):
        self.a, self.tones = a, tones

    def tint(self, colour, material):
        """What the studio gets: a plain colour or channel, then a material name. A key that arrives whole, as (colour, material), is taken apart here."""
        if isinstance(colour, tuple):
            colour, material = colour
        return self.tones.get(colour, colour), material

    def asset(self, name, lod):
        self.a.asset(name, lod)

    def part(self, name, pivot=(0, 0, 0)):
        self.a.part(name, pivot)

    def mesh(self, verts, faces, colour, material='matte', bevel=0.0):
        self.a.mesh(verts, faces, *self.tint(colour, material), bevel)

    def face(self, points, colour, material='matte'):
        self.a.face(points, *self.tint(colour, material))

    def box(self, centre, size, colour, material='matte', bevel=0.0):
        self.a.box(centre, size, *self.tint(colour, material), bevel)

    def beam(self, start, end, width, colour, material='matte', depth=None):
        self.a.beam(start, end, width, *self.tint(colour, material), depth)

    def tube(self, start, end, radius, colour, material='matte', sides=10, top=None, cap=True):
        self.a.tube(start, end, radius, *self.tint(colour, material), sides, top, cap)


def rein(p):
    """Room for denise's hair in a small car with the window shut. Past 0.11 out or 0.14 back it gives way more and more, and it never gets to 0.16 or 0.19."""
    give = lambda u, start, stop: u if u <= start else start + (u - start)/(1 + (u - start)/(stop - start))
    x, y, z = p
    return (give(x, 0.110, 0.160) if x > 0 else -give(-x, 0.110, 0.160), y, z if z > 0 else -give(-z, 0.140, 0.190))


class Reined(Fixed):
    """The same adapter for anything the wind has got hold of: every vertex goes through rein on its way out."""
    def mesh(self, verts, faces, colour, material='matte', bevel=0.0):
        self.a.mesh([rein(p) for p in verts], faces, *self.tint(colour, material), bevel)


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


def open_skin(a, lines, key, pick=None, axis=(0.0, -0.010), drop=0.02):
    """Faces between open rows, looking away from an upright axis at x, z."""
    faces = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(len(p) - 1):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            c = (axis[0], centre(quad)[1] - drop, axis[1])
            faces += [(tri, c, pick(i, k) if pick else None) for tri in proud(quad, c)]
    solid(a, faces, key)


def dash(a, fr, w, h, key, lift=0.0):
    """A stitch, a stain, a crease in a face: one flat tile lying on a surface frame."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x*w/2), v, y*h/2), n, lift) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], people.add(c, n, -0.05), None)], key)


def badge(a, fr, shapes, lift=0.0):
    """Flat shapes on a surface frame: (outline in metres right and up, height, finish)."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x), v, y), n, lift + h) for x, y in pts], people.add(c, n, -0.05), key) for pts, h, key in shapes], 0xFFFFFF)


def disc(x, y, r, n, squash=1.0, turn=0.0):
    return [(x + r*cos(tau*k/n + turn), y + squash*r*sin(tau*k/n + turn)) for k in range(n)]


def coin(a, fr, r, n, t, key, taper=0.9):
    """A button, a stud, a boss: a disc with an edge to it, sat on a surface frame."""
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


def neck(a, lod, r=1.0):
    people.stack(a, [(0, 1.380, -0.008, 0.054*r, 0.057*r), (0, 1.530, 0.000, 0.0455*r, 0.050*r)], 8 if lod == 0 else 4, 'skin')


def skull(a, lod, k=1.0, long=0.0, jaw=0.0):
    """The common head, k across. Returns it as a profile, for anything that has to lie on the face."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k + jaw, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k + jaw, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[3], rings[4]], (8, 7)[lod], 'skin', top=True, bottom=True)
    return rings, 8


def hand(a, s, lod, palm='skin', curl=0.0, big=1.0, nail=None):
    """Four fingers and a thumb. curl 0 hangs easy, 1 closes round a handle."""
    w = WRIST
    if lod:
        people.stack(a, [(s*(w + 0.004), 0.785, 0.047, 0.019*big, 0.040*big), (s*w, 0.868, 0.030, 0.025*big, 0.030*big)], 6, *full(palm), bottom=True)
        a.box((s*(w - 0.004 - 0.010*curl), 0.750, 0.050), (0.034*big + 0.014*curl, 0.074, 0.076*big), *full(palm))
        a.box((s*(w - 0.018), 0.788, 0.094), (0.022, 0.058, 0.022), *full(palm))
        return
    people.stack(a, [(s*(w + 0.004), 0.780, 0.047, 0.0165*big, 0.040*big), (s*(w + 0.004), 0.814, 0.044, 0.0205*big, 0.0395*big), (s*w, 0.872, 0.030, 0.0245*big, 0.0290*big)], 8, *full(palm), bottom=True)
    for z, r, up in ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008)):
        loose = [(w + 0.004, 0.792 + 0.4*up), (w + 0.008, 0.758 + up), (w + 0.001, 0.730 + up), (w - 0.013, 0.708 + up)]
        shut = [(w + 0.004, 0.790 + 0.4*up), (w + 0.009, 0.757 + up), (w - 0.011, 0.733 + up), (w - 0.033, 0.744 + up)]
        line = [(s*(p[0] + (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, 0.047 + (z - 0.047)*big + 0.002*i*(1 - curl)) for i, (p, q) in enumerate(zip(loose, shut))]
        tube(a, line, [big*r*t for t in (1.02, 1.0, 0.94, 0.72)], 5, palm, (False, True), side=(0, 0, 1))
        if nail:
            d = people.unit(people.sub(line[3], line[2]))
            n = people.unit(people.add((s, 0.0, 0.0), d, -s*d[0]))
            dash(a, (people.add(people.add(line[3], d, -0.0010), n, 0.80*big*r), people.cross(d, n), d, n), 1.05*r, 0.0130, nail, 0.0012)
    loose, shut = [(0.004, 0.842, 0.058), (0.012, 0.812, 0.083), (0.017, 0.784, 0.094), (0.019, 0.758, 0.092)], [(0.004, 0.842, 0.058), (0.015, 0.812, 0.088), (0.026, 0.780, 0.097), (0.031, 0.754, 0.088)]
    line = [(s*(w - p[0] - (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, p[2] + (q[2] - p[2])*curl) for p, q in zip(loose, shut)]
    tube(a, line, [big*r for r in (0.0135, 0.0125, 0.0105, 0.0080)], 6, palm, (False, True))


def gaze(a, half=0.0, up=0.0, tone='skin'):
    """Eyes for the walking head. half is how far the lids have come down, up lifts the look."""
    for s in (1, -1):
        a.box((s*0.027, 1.6280, 0.0805), (0.026, 0.0130, 0.0120), 0xF4EFE2)
        a.box((s*0.027, 1.6280 + up, 0.0840), (0.012, 0.0120, 0.0100), 0x3A2A22)
        a.box((s*0.027, 1.6380 - 0.5*half, 0.0842), (0.031, 0.0070 + half, 0.0125), tone)


def nose(a, w, tip, z, key='skin', bridge=0.106):
    """Two planes and an underside. tip is the height it ends at and z how far out it gets."""
    a.mesh([(0, 1.650, 0.083), (0, 1.612, bridge), (0, tip, z), (-w, tip - 0.007, 0.083), (w, tip - 0.007, 0.083), (-0.6*w, 1.614, 0.086), (0.6*w, 1.614, 0.086)],
           [(0, 1, 6), (0, 5, 1), (1, 2, 6), (1, 5, 2), (2, 4, 6), (2, 5, 3), (2, 3, 4)], key)


def foot(a, s, lod, rows, plan, key, sole, pick=None, y0=0.028, tall=0.036, low=None):
    """Shoe on the ankle pivot. rows run heel to toe as (z, half width, top), plan is the sole's edge as (z, half width)."""
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        mid = len(rows)//2
        w, tops = max(r[1] for r in rows), [sum(r[2] for r in part)/len(part) for part in (rows[:mid + 1], rows[mid:])]
        for (z0, z1), top in zip(((rows[0][0], rows[mid][0]), (rows[mid][0], rows[-1][0])), tops):
            a.box((cx, (y0 + top)/2, (z0 + z1)/2), (2.05*w, top - y0, z1 - z0), *full(key))
        a.box((cx, tall/2, (plan[0][0] + plan[-1][0])/2), (2.2*w, tall, plan[-1][0] - plan[0][0]), *full(sole))
        return
    skin(a, [[(cx + i*w, y0 + j*(top - y0), z) for i, j in ((0.96, 0.0), (1.0, 0.40), (0.84, 0.78), (0.38, 1.0), (-0.38, 1.0), (-0.84, 0.78), (-1.0, 0.40), (-0.96, 0.0))] for z, w, top in rows], key, (True, True), pick)
    edge = [(cx + w, z) for z, w in plan] + [(cx - w, z) for z, w in reversed(plan)]
    skin(a, [[(x, y + 0.010*max(0.0, (z - 0.11)/0.09)**2, z) for x, z in edge] for y in (0.0, 0.4*tall, tall)], sole, (True, True), lambda i, k: sole if i == 0 or low is None else low)


# ----------------------------------------------------------------------------
# long coats that sit down. The thigh carries the skirt as far as the knee, the shin carries the rest
# ----------------------------------------------------------------------------
def panels(rows, s, cols, lap=0.0, edge=2.5):
    """Lines across one side of a skirt, front edge first, a narrow facing and then cols more. rows are (y, half width, front, back, z, degrees open at the front), hem first."""
    out = []
    for y, w, f, b, z, gap in rows:
        ds = [90 - gap] + [90 - edge - gap - (180 - edge - gap)*j/cols for j in range(cols + 1)]
        line = []
        for j, d in enumerate(ds):
            c, q = max(cos(radians(d)), 0.0), sin(radians(d))
            tuck = 0.008 if j == cols + 1 or (j == 0 and gap == 0) else 0.0
            line.append((s*(w*c**0.78 - tuck), y, z + (f if q > 0 else -b)*abs(q)**0.88 + (lap if j < 2 else -lap if j == cols + 1 else 0.0)))
        out.append(line)
    return out


def kneecap(line, turns=(27, 53, 78)):
    """More rows above the knee, swept round the knee pin. Standing they are hidden inside the skirt; bend the leg and they come out over the front of the knee and close the gap."""
    out = []
    for t in turns:
        row = []
        for x, y, z in line:
            r = z - KNEEPIN[1]
            row.append((x*(1 - 0.05*t/78), KNEEPIN[0] + r*sin(radians(t)), KNEEPIN[1] + r*cos(radians(t))) if r > 0 else (x*(1 - 0.05*t/78), KNEEPIN[0] + 0.034*t/78, z*(1 - 0.03*t/78)))
        out.append(row)
    return out


def drape(a, lines, s, key, pick=None, inside=False):
    """Faces for panels and kneecaps, looking away from the leg (or at it, for a lining)."""
    faces = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(len(p) - 1):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            m = centre(quad)
            c = (s*0.04, min(m[1], KNEEPIN[0]) if p[0][1] >= KNEEPIN[0] - 0.001 and q[0][1] > p[0][1] and len(lines) > 4 else m[1], 0.010)
            faces += [(tri, people.add(m, people.sub(m, c)) if inside else c, pick(i, k) if pick else None) for tri in proud(quad, c)]
    solid(a, faces, key)


def upper_arm(s, k=1.0, n=10):
    return ([(s*ELBOW, 1.078, 0.004, 0.0560*k, 0.0610*k), (s*(ELBOW - 0.003), 1.130, 0.004, 0.0600*k, 0.0655*k, -0.006), (s*(ELBOW - 0.006), 1.180, 0.003, 0.0580*k, 0.0640*k, -0.006), (s*(SHOULDER + 0.009), 1.260, 0.001, 0.0640*k, 0.0700*k),
             (s*(SHOULDER - 0.010), 1.336, -0.001, 0.0690*k, 0.0745*k), (s*(SHOULDER - 0.030), 1.392, -0.003, 0.0610*k, 0.0660*k), (s*(SHOULDER - 0.054), 1.426, -0.005, 0.0380*k, 0.0450*k)], n)


def lower_arm(s, k=1.0, n=10, end=0.892, cuff=1.0):
    """Sleeve below the elbow, ending at y end. The middle line runs from the elbow to the wrist whatever the length."""
    at = lambda y: (s*(ELBOW + 0.012*(1.10 - y)/0.232), y, 0.004 + 0.026*(1.10 - y)/0.232)
    ys = [end, end + 0.34*(1.114 - end), end + 0.68*(1.114 - end), 1.114]
    return ([(*at(y), r*k*c, (r + 0.0050)*k*c) for y, r, c in zip(ys, (0.0455, 0.0480, 0.0540, 0.0570), (cuff, (1 + cuff)/2, 1.0, 1.0))], n)


def sleeve(a, s, lod, k, key, end=0.892, cuff=1.0, tone=None):
    """Arm of a coat, with its creases. Leaves the forearm part selected and returns both profiles."""
    n = 10 if lod == 0 else 6
    up, low = upper_arm(s, k, n), lower_arm(s, k, n, end, cuff)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [up[0][0], up[0][2], up[0][4], up[0][6]], 6, *full(key), top=True)
        joint(a, 'forearm', s)
        people.cloth(a, [low[0][0], low[0][3]], 6, *full(key))
        return up, low
    skin(a, ringed(up[0], n), key, (False, True), tone)
    for (y0, d0), (y1, d1) in (((1.325, 95), (1.268, 50)), ((1.330, -95), (1.266, -48)), ((1.210, 60), (1.160, 108)), ((1.200, -58), (1.150, -112))):
        fold(a, up, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, key)
    joint(a, 'forearm', s)
    skin(a, ringed(low[0], n), key, pick=(lambda i, k: tone(i + 6, k)) if tone else None)
    fold(a, low, (1.082, way(s, 50)), (1.026, way(s, 105)), 0.028, 0.008, key)
    return up, low


def fold(a, prof, p, q, w, h, key):
    """Drag fold between two (y, degrees) points on a profile, in any finish: four triangles rising to a soft crest."""
    A, B = people.frame(prof, *p, -0.003)[0], people.frame(prof, *q, -0.003)[0]
    c, _, _, n = people.frame(prof, (p[0] + q[0])/2, (p[1] + q[1])/2)
    side, root, top = people.unit(people.cross(n, people.sub(B, A))), people.add(c, n, -0.004), people.add(c, n, h)
    l, r = people.add(root, side, -w/2), people.add(root, side, w/2)
    solid(a, [((A, l, top), root, None), ((l, B, top), root, None), ((B, r, top), root, None), ((r, A, top), root, None)], key)


# ----------------------------------------------------------------------------
# denise. In four hundred yards, turn left. She has never once been told where they ended up
# ----------------------------------------------------------------------------
DENISE = {'skin': 0x7D4C36, 'wall': 0x593324, 'stone': 0xB4433F, 'hair': 0x2E201D, 'trim': 0x84452A, 0x9C5548: 0xB4433F, 0x3A2A22: 0x24160F, 0xF4EFE2: 0xF0E8DC}
ROUTE, ROUTE2, ROUTE3, CASING, CASING2, CHALK, JET, FROCK, FROCK2 = 0xFFCA1C, 0xE8AC0C, 0xFFDB52, 0x16243D, 0x24364F, 0xF5F3EB, 0x14171C, 0x1B6B70, 0x2A8488
PATENT, PATENT2, STRIPE, CORAL, START, SILVERY, GLINT = (0x15171B, 'paint'), (0x434954, 'paint'), (0xEFEDE5, 'rubber'), (0xE45A48, 'paint'), (0x2FA866, 'paint'), 0xCFCBC4, 0x5A3020
ROUTECOAT = ([(0, 0.858, 0.002, 0.186, 0.142), (0, 0.940, 0.004, 0.172, 0.131), (0, 1.020, 0.007, 0.158, 0.119), (0, 1.100, 0.011, 0.168, 0.128), (0, 1.200, 0.015, 0.186, 0.140), (0, 1.320, 0.005, 0.200, 0.125),
              (0, 1.374, -0.002, 0.200, 0.110), (0, 1.412, -0.007, 0.182, 0.098), (0, 1.440, -0.009, 0.127, 0.087), (0, 1.458, -0.009, 0.087, 0.080)], 16)


def denise_torso(a, lod):
    joint(a, 'torso')
    rings, n = ROUTECOAT
    wing = lambda s, rows, ds: [[(s*r*cos(radians(d)), y + rise*max(0.0, -sin(radians(d))) - dip*max(0.0, sin(radians(d)))**2, -0.010 + r*sin(radians(d))*k) for d in ds] for r, y, rise, dip, k in rows]
    big = ((0.0800, 1.4480, 0.004, 0.020, 0.98), (0.0920, 1.4980, 0.034, 0.040, 0.96), (0.1040, 1.5100, 0.034, 0.052, 0.96), (0.1420, 1.4800, 0.030, 0.084, 0.92), (0.1520, 1.4680, 0.028, 0.092, 0.92))
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 5, 7, 9)], 9, ROUTE, top=True)
        neck(a, lod)
        people.stack(a, [(0, 1.440, -0.009, 0.074, 0.072), (0, 1.500, -0.004, 0.058, 0.060)], 8, JET)
        flap(a, ROUTECOAT, [(0.862, (100, 106)), (1.200, (100, 106)), (1.420, (96, 102))], 0.010, CASING)
        people.pad(a, ROUTECOAT, [1.250, 1.424], 80, 100, 1, 0.007, CHALK)
        for s in (1, -1):
            lines = wing(s, [big[i] for i in (0, 2, 4)], (66, 28, -30, -90))
            open_skin(a, lines, ROUTE, lambda i, k: CASING if i == 1 and k == 0 else ROUTE)
        for y in (1.140, 1.020, 0.905):
            people.slab(a, people.frame(ROUTECOAT, y, 92, 0.006), 0.034, 0.034, 0.008, *PATENT, 0.009)
        return
    skin(a, ringed(rings, 16), ROUTE, (False, True), lambda i, k: CASING if i == 9 else ROUTE2 if (i*3 + k*5) % 9 == 0 else ROUTE3 if (i*5 + k*3) % 11 == 2 else ROUTE)
    neck(a, lod, 0.94)
    # scarf: sharp deviation of route, tied where a road sign would be
    people.pad(a, ROUTECOAT, [1.230, 1.300, 1.370, 1.424], 74, 106, 4, 0.004, JET)
    skin(a, ringed([(0, 1.436, -0.009, 0.0780, 0.0755), (0, 1.466, -0.007, 0.0735, 0.0720), (0, 1.494, -0.005, 0.0610, 0.0620), (0, 1.490, -0.005, 0.0530, 0.0550)], 18), JET, pick=lambda i, k: CHALK if (k + (i if k < 9 else -i)) % 3 == 0 else JET)
    front = lambda y: people.on(ROUTECOAT, y, 90)[2]
    for j in range(4):                                                                         # chevrons down the front, all pointing the same way
        y = 1.386 - 0.038*j
        solid(a, [([(x0, y + y0, front(y + y0) + 0.0066), (x1, y + y1, front(y + y1) + 0.0066), (x1, y + y1 + 0.015, front(y + y1 + 0.015) + 0.0066), (x0, y + y0 + 0.015, front(y + y0 + 0.015) + 0.0066)], (0, y, 0), None) for x0, y0, x1, y1 in ((0.030, 0.012, 0.0, -0.006), (0.0, -0.006, -0.030, 0.012))], CHALK)
    tube(a, [(-0.030, 1.424, 0.092), (0.0, 1.422, 0.106), (0.030, 1.428, 0.092)], (0.013, 0.019, 0.013), 6, JET, pick=lambda i, k: CHALK if k % 3 == 0 else JET)
    for s in (1, -1):
        lines = wing(s, big, (72, 50, 26, 0, -30, -60, -90))                                   # a collar with an opinion, edged like everything else she owns
        open_skin(a, lines, ROUTE, lambda i, k: CASING if i == 3 else ROUTE2 if i == 1 else ROUTE3 if i == 2 and k in (1, 2) else ROUTE)
        for (y0, d0), (y1, d1) in (((1.310, -22), (1.230, -46)), ((1.170, -18), (1.080, -44)), ((1.160, 22), (1.060, 40)), ((0.985, 26), (0.905, 42))):
            fold(a, ROUTECOAT, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, ROUTE)
        people.pad(a, ROUTECOAT, [0.862, 0.960, 1.060, 1.200, 1.320], way(s, 48), way(s, 50.5), 1, 0.0035, CASING)                                                   # seams, drawn on like a B road
        c, u, v, m = people.frame(ROUTECOAT, 0.945, way(s, 38))
        u, v = people.add(people.mix((0, 0, 0), u, 0.90), v, 0.43*s), people.add(people.mix((0, 0, 0), v, 0.90), u, -0.43*s)
        people.slab(a, (c, u, v, m), 0.116, 0.018, 0.0060, CASING, 'matte', 0.003)
    flap(a, ROUTECOAT, [(0.862, (99.5, 105.5)), (0.960, (99.5, 105.5)), (1.060, (99.5, 105.5)), (1.200, (99.5, 105.5)), (1.236, (93.0, 99.0))], 0.0050, CASING)
    for y in (1.190, 1.105, 1.020, 0.935):
        fr = people.frame(ROUTECOAT, y, 91)
        coin(a, fr, 0.0170, 10, 0.0070, PATENT)
        badge(a, fr, ((disc(0, 0, 0.0075, 6), 0.0088, ROUTE),))
    people.pad(a, ROUTECOAT, [1.000, 1.034], -132, -48, 4, 0.0060, CASING)
    pin = people.frame(ROUTECOAT, 1.300, way(-1, 54))                                           # a brooch: left at the roundabout, second exit
    coin(a, pin, 0.0190, 12, 0.0055, (0x1F4E8C, 'paint'))
    badge(a, pin, ((((0.0020, -0.0130), (0.0065, -0.0130), (0.0065, 0.0020), (0.0020, 0.0020)), 0.0072, (0xF4F6F6, 'paint')), (((0.0065, 0.0020), (0.0065, 0.0065), (-0.0040, 0.0065), (-0.0040, 0.0020)), 0.0072, (0xF4F6F6, 'paint')), (((-0.0040, 0.0120), (-0.0040, -0.0035), (-0.0125, 0.0042)), 0.0072, (0xF4F6F6, 'paint'))))


def denise_leg(a, s, lod):
    thigh = ((0.462, 0.200, 0.148, 0.128, 0.010, 0), (0.450, 0.212, 0.159, 0.137, 0.010, 0), (0.590, 0.205, 0.152, 0.135, 0.008, 0), (0.750, 0.193, 0.145, 0.135, 0.004, 0), (0.925, 0.180, 0.138, 0.136, 0.002, 0))
    shin = ((0.312, 0.208, 0.153, 0.132, 0.012, 5), (0.300, 0.220, 0.165, 0.142, 0.012, 5), (0.322, 0.219, 0.164, 0.141, 0.012, 5), (0.410, 0.212, 0.157, 0.137, 0.012, 4), (0.500, 0.203, 0.148, 0.128, 0.012, 3))
    boot = ([(s*ANKLE, 0.096, -0.002, 0.0420, 0.0500), (s*ANKLE, 0.150, -0.007, 0.0395, 0.0480), (s*ANKLE, 0.240, -0.010, 0.0480, 0.0570), (s*ANKLE, 0.340, -0.010, 0.0560, 0.0640), (s*(KNEE - 0.001), 0.424, 0.000, 0.0570, 0.0630), (s*(KNEE - 0.001), 0.432, 0.001, 0.0530, 0.0590)], 10)
    lap = 0.0025*s                                                                             # right side over left
    joint(a, 'thigh', s)
    if lod:
        drape(a, panels(thigh[1:], s, 5, lap), s, ROUTE, lambda i, k: CASING if k == 0 else ROUTE2 if (i + k) % 3 == 0 else ROUTE)
        people.stack(a, [(s*KNEE, 0.470, 0.014, 0.060, 0.066), (s*HIP, 0.800, 0.004, 0.082, 0.092)], 6, FROCK)
        joint(a, 'shin', s)
        lines = panels(shin[1:], s, 5, lap)
        drape(a, lines + kneecap(lines[-1], (40, 78)), s, ROUTE, lambda i, k: CASING if k == 0 or i == 0 else ROUTE2 if (i + k) % 3 == 0 else ROUTE)
        people.stack(a, [boot[0][i] for i in (0, 2, 4)], 7, *PATENT, top=True)
        return
    drape(a, panels(thigh, s, 8, lap), s, ROUTE, lambda i, k: CASING if k == 0 else ROUTE2 if i == 0 or (i*2 + k) % 5 == 0 else ROUTE3 if (i + 2*k) % 7 == 1 else ROUTE)
    half = panels(((0.400, 0.150, 0.112, 0.104, 0.010, 0), (0.560, 0.158, 0.118, 0.110, 0.008, 0), (0.820, 0.164, 0.122, 0.118, 0.003, 0)), s, 5)
    drape(a, half, s, FROCK, lambda i, k: FROCK2 if (i + k) % 2 else FROCK)
    people.stack(a, [(s*KNEE, 0.470, 0.014, 0.0550, 0.0600), (s*(HIP - 0.002), 0.640, 0.009, 0.0680, 0.0750)], 8, JET)
    joint(a, 'shin', s)
    lines = panels(shin, s, 8, lap)
    drape(a, lines + kneecap(lines[-1]), s, ROUTE, lambda i, k: CASING if k == 0 or i < 2 else ROUTE2 if (i*2 + k) % 5 == 0 else ROUTE3 if (i + 2*k) % 7 == 1 else ROUTE)
    skin(a, ringed(boot[0], 10), PATENT, (False, True), lambda i, k: PATENT2 if (k == 2 and i in (1, 2, 3)) or (k == 7 and i == 2) else PATENT)
    people.stack(a, [(s*KNEE, 0.425, 0.002, 0.0480, 0.0540), (s*KNEE, 0.526, 0.012, 0.0540, 0.0590)], 8, JET)


def denise_arm(a, s, lod):
    up, low = sleeve(a, s, lod, 0.94, ROUTE, 0.930, 1.10, lambda i, k: ROUTE2 if (i*3 + k*5) % 8 == 0 else ROUTE)
    x, z = ELBOW + 0.0088, 0.0230
    if lod:
        people.stack(a, [(s*x, 0.914, z, 0.0572, 0.0628), (s*x, 0.936, z - 0.002, 0.0576, 0.0632)], 7, CASING)
        people.stack(a, [(s*WRIST, 0.860, 0.030, 0.0270, 0.0310), (s*x, 0.950, 0.020, 0.0330, 0.0375)], 6, 'skin')
        return hand(a, s, 1, 'skin', 0.35)
    skin(a, ringed([(s*x, 0.924, z, 0.0480, 0.0535), (s*x, 0.916, z, 0.0555, 0.0610), (s*x, 0.932, z - 0.002, 0.0562, 0.0617), (s*(x - 0.002), 0.978, z - 0.007, 0.0590, 0.0645), (s*(x - 0.002), 0.984, z - 0.008, 0.0530, 0.0585)], 12), ROUTE, pick=lambda i, k: CASING if i < 2 else ROUTE2 if i == 3 or k % 5 == 0 else ROUTE)
    people.stack(a, [(s*WRIST, 0.858, 0.030, 0.0256, 0.0298), (s*WRIST, 0.900, 0.0275, 0.0268, 0.0312), (s*x, 0.960, 0.020, 0.0345, 0.0395)], 9, 'skin')
    for i, (y, key) in enumerate(((0.876, CORAL), (0.889, GOLD), (0.902, START)) if s > 0 else ((0.880, GOLD),)):       # bangles. You hear her before the turn
        people.stack(a, [(s*(WRIST + 0.002), y - 0.0035, 0.0290, 0.0300, 0.0342), (s*(WRIST + 0.002), y, 0.0290, 0.0326, 0.0368), (s*(WRIST + 0.002), y + 0.0035, 0.0290, 0.0300, 0.0342)], 10, *key)
    hand(a, s, 0, 'skin', 0.35, 0.97, CORAL)


# locks of denise's hair as (start, over the top, crest, tip, fattest, tone). The wind is always from her right. FLICK is how much further each one goes past its tip,
# on the street and close to alike, and rein has the last word on all of it
FLICK = 0.30
BLOWN = (((0.040, 1.744, 0.062), (0.010, 1.782, 0.070), (-0.052, 1.770, 0.074), (-0.112, 1.728, 0.058), 0.0230, 2), ((0.046, 1.752, 0.030), (0.006, 1.804, 0.034), (-0.066, 1.796, 0.036), (-0.140, 1.756, 0.020), 0.0270, 0), ((0.046, 1.754, -0.004), (0.004, 1.812, -0.006), (-0.070, 1.806, -0.010), (-0.152, 1.776, -0.034), 0.0290, 1),
         ((0.040, 1.750, -0.040), (-0.004, 1.802, -0.050), (-0.072, 1.792, -0.062), (-0.146, 1.752, -0.094), 0.0290, 0), ((0.026, 1.734, -0.070), (-0.012, 1.774, -0.092), (-0.070, 1.756, -0.108), (-0.132, 1.708, -0.138), 0.0270, 1), ((-0.066, 1.716, 0.046), (-0.100, 1.700, 0.052), (-0.124, 1.660, 0.046), (-0.156, 1.640, 0.020), 0.0230, 0),
         ((-0.076, 1.690, 0.018), (-0.112, 1.668, 0.016), (-0.132, 1.622, 0.006), (-0.172, 1.600, -0.026), 0.0260, 1), ((-0.074, 1.690, -0.024), (-0.112, 1.660, -0.036), (-0.134, 1.606, -0.052), (-0.174, 1.576, -0.088), 0.0270, 0), ((-0.052, 1.690, -0.076), (-0.082, 1.650, -0.104), (-0.104, 1.590, -0.122), (-0.142, 1.548, -0.154), 0.0270, 1),
         ((-0.072, 1.640, 0.022), (-0.102, 1.604, 0.022), (-0.116, 1.556, 0.012), (-0.150, 1.526, -0.014), 0.0220, 0), ((-0.070, 1.620, -0.040), (-0.096, 1.576, -0.056), (-0.112, 1.526, -0.070), (-0.148, 1.496, -0.098), 0.0230, 2), ((0.000, 1.690, -0.096), (-0.018, 1.636, -0.128), (-0.042, 1.572, -0.140), (-0.080, 1.522, -0.160), 0.0280, 0),
         ((0.050, 1.690, -0.080), (0.040, 1.636, -0.114), (0.018, 1.574, -0.130), (-0.022, 1.520, -0.142), 0.0270, 1), ((0.076, 1.690, -0.036), (0.090, 1.640, -0.058), (0.086, 1.580, -0.082), (0.054, 1.526, -0.104), 0.0250, 0), ((0.078, 1.694, 0.012), (0.098, 1.654, 0.004), (0.100, 1.600, -0.016), (0.078, 1.546, -0.046), 0.0230, 1),
         ((0.060, 1.738, 0.040), (0.088, 1.712, 0.040), (0.100, 1.668, 0.028), (0.092, 1.618, 0.008), 0.0200, 2))


def denise_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.975)
    tones = ('hair', GLINT, 'trim')
    people.stack(a, [(0, 1.560, -0.040, 0.0760, 0.0820), (0, 1.640, -0.028, 0.0860, 0.0960), (0, 1.710, -0.020, 0.0840, 0.0960), (0, 1.756, -0.014, 0.0560, 0.0700)], (12, 8)[lod], 'hair', top=True, bottom=True)
    wind = Reined(a, {})
    for i, (*pts, r, tone) in enumerate(BLOWN):
        if lod:
            if i in (0, 2, 4, 6, 8, 11, 13):                                                   # the seven that make the outline
                tube(wind, [pts[0], pts[2], pts[3]], (0.8*r, 1.6*r, 0.05*r), 3, tones[tone], (False, False), 0.8)
            continue
        flick = people.add(pts[3], people.sub(pts[3], pts[2]), FLICK)
        tube(wind, [*pts, people.add(flick, (0, 1, 0), 0.012)], (0.45*r, r, 1.05*r, 0.62*r, 0.05*r), 5, tones[tone], (True, False), 0.72, pick=lambda j, k, t=tone: 'trim' if k == 1 and t == 0 and j in (1, 2) else tones[t])
    streak = [(0.030, 1.742, 0.076), (0.000, 1.776, 0.092), (-0.054, 1.766, 0.096), (-0.110, 1.722, 0.076), (-0.160, 1.700, 0.044)]                                       # one white one, straight through the middle, dead ahead
    tube(wind, streak if lod == 0 else streak[::2], (0.0080, 0.0125, 0.0130, 0.0095, 0.0010) if lod == 0 else (0.009, 0.014, 0.001), (5, 4)[lod], SILVERY, (True, False), 0.60)
    if lod:                                                                                    # earrings: start and finish
        a.box((0.0880, 1.576, 0.0100), (0.006, 0.024, 0.024), *START)
        a.box((-0.0880, 1.578, 0.0100), (0.006, 0.022, 0.022), CHALK, 'paint')
    else:
        for s in (1, -1):
            a.box((s*0.0790, 1.612, -0.004), (0.014, 0.046, 0.028), 'skin')
        tube(a, [(0.0840, 1.576, 0.0100), (0.0900, 1.576, 0.0100)], 0.0135, 8, START)
        for j in range(4):
            a.box((-0.0880, 1.584 - 0.011*(j//2), 0.0045 + 0.011*(j % 2)), (0.006, 0.011, 0.011), JET if j in (0, 3) else CHALK, 'paint')
    if lod:
        a.mesh([(0, 1.648, 0.082), (0, 1.590, 0.124), (-0.0185, 1.582, 0.082), (0.0185, 1.582, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        a.box((0, 1.5520, 0.0810), (0.044, 0.013, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.027, 1.6280, 0.0815), (0.025, 0.012, 0.010), 0xF4EFE2)
            a.box((s*0.027, 1.6280, 0.0845), (0.012, 0.012, 0.010), 0x3A2A22)
            a.box((s*0.029, 1.6560, 0.0835), (0.033, 0.007, 0.012), 'hair')
        return
    gaze(a, 0.0010, 0.0006, 0x8E4F3E)
    nose(a, 0.0190, 1.588, 0.124)
    a.box((0, 1.5560, 0.0805), (0.040, 0.0070, 0.0120), 0x9C5548)
    a.box((0, 1.5480, 0.0800), (0.034, 0.0075, 0.0120), 0xC24F49)
    a.box((0, 1.5070, 0.0790), (0.030, 0.0180, 0.0120), 'skin')
    for s in (1, -1):
        tube(a, [(s*0.0120, 1.6500, 0.0850), (s*0.0290, 1.6620, 0.0830), (s*0.0450, 1.6530, 0.0670)], (0.0030, 0.0042, 0.0008), 4, 'hair', (True, False))
        a.box((s*0.0520, 1.6000, 0.0620), (0.030, 0.0190, 0.0300), 0x8A563E)
        a.box((s*0.0215, 1.5565, 0.0785), (0.0080, 0.0070, 0.0110), 0x9C5548)
        dash(a, people.frame(prof, 1.6140, way(s, 68), 0.0022), 0.0200, 0.0022, 'wall')
        a.beam((s*0.0215, 1.5880, 0.0865), (s*0.0310, 1.5650, 0.0800), 0.0026, 'wall', 'matte', depth=0.007)
        for y0, y1 in ((1.6300, 1.6360), (1.6240, 1.6230)):
            a.beam((s*0.0490, y0, 0.0660), (s*0.0600, y1, 0.0530), 0.0022, 'wall', 'matte', depth=0.005)


def denise(a, lod):
    a.asset('denise', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.140, 0.110), (0, 0.870, 0.0, 0.162, 0.124), (0, 0.965, 0.0, 0.150, 0.112)][::1 if lod == 0 else 2], (12, 7)[lod], FROCK, bottom=True)
    denise_torso(a, lod)
    denise_head(a, lod)
    for s in (-1, 1):
        denise_leg(a, s, lod)
        foot(a, s, lod, ((-0.090, 0.0280, 0.104), (-0.068, 0.0410, 0.122), (-0.018, 0.0430, 0.128), (0.040, 0.0425, 0.106), (0.096, 0.0460, 0.080), (0.150, 0.0400, 0.066), (0.182, 0.0190, 0.052)),
             ((-0.098, 0.025), (-0.074, 0.0430), (0.030, 0.0465), (0.102, 0.0500), (0.156, 0.0435), (0.190, 0.0205)), PATENT, STRIPE, lambda i, k: PATENT2 if (i == 4 and k in (2, 3)) or (i == 1 and k == 1) else PATENT, 0.028, 0.034)
        denise_arm(a, s, lod)


# ----------------------------------------------------------------------------
# audrey. It is his coat, it is his shift, and he is not going to be late for it
# ----------------------------------------------------------------------------
AUDREY = {'skin': 0xF1C8B3, 'wall': 0xCE9581, 'stone': 0xBE6260, 'hair': 0xE8E5DC, 'trim': 0xFAF8F2, 0x9C5548: 0xBE6260, 0x3A2A22: 0x55703F, 0xF4EFE2: 0xF6F1E8}
HIVIS, HIVIS2, HIVIS3, BADGE, SALT, GRIT, QUILT, QUILT2, CORDY, CORDY2 = 0xEA641A, 0xC94D10, 0xF6823A, 0xF29A5E, 0xEDE5D6, 0x7A5236, 0x4A4038, 0x3A322C, 0x5B4230, 0x473324
TAPE, TAPE2, ZIPPER, STUD, PEARL = (0xDDE3DA, 'mark'), (0xBFC8C1, 'mark'), (0xB9A15E, 'metal'), (0x8D9697, 'metal'), (0xF6F2E6, 'paint')
EMERALD, EMERALD2, RICRAC, STOCKING, STOCKING2, OXBLOOD, OXBLOOD2, HEELS = 0x1C6B45, 0x27845A, 0xF7F0DD, 0xCFA287, 0xB98B71, (0x6E1D26, 'paint'), (0xA8454C, 'paint'), (0x2A1D1A, 'rubber')
RASP, RASP2, RASP3, RIPPLE, RIPPLE2 = 0xA82A50, 0x871D3E, 0xC24A6E, 0xF5EBD6, 0xDCCDB2
COUNCIL = ([(0, 0.858, 0.004, 0.208, 0.158), (0, 0.960, 0.008, 0.205, 0.156), (0, 1.080, 0.010, 0.205, 0.154), (0, 1.200, 0.012, 0.210, 0.149), (0, 1.320, 0.005, 0.216, 0.136), (0, 1.376, -0.003, 0.214, 0.120), (0, 1.412, -0.007, 0.196, 0.106),
            (0, 1.442, -0.009, 0.142, 0.095), (0, 1.462, -0.009, 0.104, 0.090)], 16)
BODICE = ([(0, 0.858, 0.004, 0.158, 0.116), (0, 1.000, 0.006, 0.142, 0.104), (0, 1.120, 0.012, 0.156, 0.116), (0, 1.230, 0.016, 0.172, 0.128), (0, 1.340, 0.004, 0.180, 0.110), (0, 1.410, -0.006, 0.150, 0.088), (0, 1.446, -0.009, 0.084, 0.076)], 12)


def shell(prof, ys, gap, m, tuck=0.024):
    """Rows of an open coat on a profile: from one front edge round the back to the other, both edges folded in."""
    ds = [90 - gap - (360 - 2*gap)*k/m for k in range(m + 1)]
    return [[people.frame(prof, y, ds[0], -tuck)[0]] + [people.frame(prof, y, d)[0] for d in ds] + [people.frame(prof, y, ds[-1], -tuck)[0]] for y in ys]


def upturned(rows, ds):
    """A collar that stands away from the neck. rows are (radius, height, rise at the back, dip at the front, depth)."""
    return [[(r*cos(radians(d)), y + rise*max(0.0, -sin(radians(d))) - dip*max(0.0, sin(radians(d)))**2, -0.010 + r*sin(radians(d))*k) for d in ds] for r, y, rise, dip, k in rows]


def audrey_torso(a, lod):
    joint(a, 'torso')
    rings, n = COUNCIL
    people.stack(a, BODICE[0][::1 if lod == 0 else 2], (12, 8)[lod], EMERALD, top=True)
    neck(a, lod, 0.98)
    up = ((0.0980, 1.4520, 0.000, 0.006, 0.96), (0.1080, 1.5120, 0.020, 0.030, 0.96), (0.1130, 1.5240, 0.020, 0.036, 0.96), (0.1300, 1.4900, 0.014, 0.052, 0.96), (0.1340, 1.4640, 0.010, 0.058, 0.96))
    if lod:
        lines = shell(COUNCIL, (0.858, 1.012, 1.066, 1.212, 1.266, 1.350, 1.412, 1.462), 13, 9)
        open_skin(a, lines, HIVIS, lambda i, k: TAPE if i in (1, 3) else QUILT if k in (0, 10) else HIVIS2 if (i + k) % 4 == 0 else HIVIS, (0.0, 0.004), 0.0)
        open_skin(a, upturned([up[i] for i in (0, 2, 4)], (62, 20, -30, -90, -150, -200, -242)), HIVIS2, lambda i, k: CORDY if i == 0 else HIVIS2)
        for s in (1, -1):
            people.slab(a, people.frame(COUNCIL, 0.946, way(s, 38), 0.004), 0.120, 0.112, 0.012, HIVIS2)
            people.pad(a, COUNCIL, [1.266, 1.410], way(s, 56), way(s, 65), 1, 0.010, *TAPE)
        dash(a, people.frame(COUNCIL, 1.330, way(-1, 38), 0.012), 0.060, 0.040, BADGE)
        people.slab(a, people.frame(BODICE, 1.270, 90, 0.004), 0.026, 0.030, 0.010, *GOLD, 0.006)
        return
    ys = (0.858, 0.930, 1.014, 1.064, 1.140, 1.214, 1.264, 1.325, 1.376, 1.412, 1.442, 1.462)
    lines = shell(COUNCIL, ys, 13, 16)
    open_skin(a, lines, HIVIS, lambda i, k: ZIPPER if k in (0, 17) and i < 9 else TAPE if i in (2, 5) else SALT if i == 0 and (k*5) % 7 == 1 else HIVIS2 if (i*3 + k*5) % 8 == 0 else HIVIS3 if (i*5 + k*3) % 11 == 2 else HIVIS, (0.0, 0.004), 0.0)
    lines = upturned(up, (62, 40, 16, -10, -38, -66, -90, -114, -142, -170, -196, -220, -242))
    open_skin(a, lines, HIVIS, lambda i, k: CORDY if i < 2 else (HIVIS2 if k % 4 == 1 else HIVIS) if i == 2 else HIVIS2)
    # underneath: the frock she wore to the mill social, and what they won in it
    people.stack(a, [(0, 1.436, -0.009, 0.0700, 0.0680), (0, 1.468, -0.006, 0.0600, 0.0600)], 10, RICRAC)
    for s in (1, -1):
        solid(a, [(((s*0.004, 1.456, 0.0660), (s*0.046, 1.456, 0.0480), (s*0.056, 1.420, 0.0820), (s*0.020, 1.402, 0.0980)), (0, 1.40, 0), None)], RICRAC)
    for y in (1.215, 1.165, 1.115):
        coin(a, people.frame(BODICE, y, 90), 0.0062, 6, 0.0050, PEARL)
    medal = people.frame(BODICE, 1.330, 98, 0.0040)
    badge(a, medal, [(((x0, -0.034), (x0 + 0.0062, -0.034), (x0 + 0.0062, 0.006), (x0, 0.006)), 0.0010, key) for x0, key in ((-0.0093, RASP), (-0.0031, RIPPLE), (0.0031, RASP))])
    coin(a, (people.add(medal[0], medal[2], -0.046), *medal[1:]), 0.0150, 12, 0.0050, GOLD)
    badge(a, (people.add(medal[0], medal[2], -0.046), *medal[1:]), ((disc(0, 0, 0.0095, 6), 0.0064, (0xF6CF6A, 'metal')),))
    for s in (1, -1):
        fr = people.frame(COUNCIL, 0.940, way(s, 38))
        people.slab(a, fr, 0.122, 0.112, 0.0100, HIVIS, 'matte', 0.004)
        people.slab(a, (people.add(fr[0], fr[2], 0.044), *fr[1:]), 0.128, 0.036, 0.0145, HIVIS2, 'matte', 0.003)
        dash(a, (people.add(fr[0], fr[2], 0.010), *fr[1:]), 0.090, 0.024, GRIT, 0.0118)          # twenty-six winters of grit
        dash(a, (people.add(people.add(fr[0], fr[2], -0.034), fr[1], 0.018), *fr[1:]), 0.050, 0.020, SALT, 0.0118)
        for d0, d1, y0 in ((54, 64, 1.266), (-66, -54, 1.266)):
            people.pad(a, COUNCIL, [y0, 1.340, 1.406], way(s, d0), way(s, d1), 1, 0.0045, *TAPE)
        people.pad(a, COUNCIL, [0.862, 1.012], way(s, -66), way(s, -54), 1, 0.0045, *TAPE2)
        for (y0, d0), (y1, d1) in (((1.335, 24), (1.275, 46)), ((1.330, -22), (1.275, -46)), ((1.200, -20), (1.090, -48)), ((1.190, 20), (1.085, 46)), ((1.000, 4), (0.900, -22))):
            fold(a, COUNCIL, (y0, way(s, d0)), (y1, way(s, d1)), 0.036, 0.013, HIVIS if d0 > 0 else HIVIS2)
    for y in (0.905, 0.985, 1.100, 1.180, 1.300, 1.370):
        coin(a, people.frame(COUNCIL, y, 73), 0.0085, 6, 0.0060, STUD)
    patch = people.frame(COUNCIL, 1.335, way(-1, 38), 0.0045)                                  # where they had their badge back off him
    dash(a, patch, 0.066, 0.042, BADGE)
    badge(a, patch, [(((x - 0.0016, y - 0.0008), (x + 0.0016, y - 0.0008), (x + 0.0016, y + 0.0008), (x - 0.0016, y + 0.0008)), 0.0016, GRIT) for x, y in ((-0.030, 0.018), (-0.012, 0.018), (0.029, 0.017), (-0.030, -0.018), (0.010, -0.018), (0.030, -0.017), (-0.031, 0.0))])
    people.slab(a, people.frame(COUNCIL, 1.352, way(1, 44)), 0.030, 0.014, 0.0090, HIVIS2, 'matte', 0.003)


def audrey_leg(a, s, lod):
    """The coat comes to her ankles. Thigh and shin have half each, open down the front, and the frock goes with the thigh."""
    thigh = ((0.462, 0.204, 0.156, 0.126, 0.010, 14), (0.450, 0.216, 0.167, 0.136, 0.010, 14), (0.620, 0.214, 0.163, 0.138, 0.008, 14), (0.780, 0.211, 0.159, 0.141, 0.005, 14), (0.925, 0.207, 0.154, 0.145, 0.003, 14))
    shin = ((0.150, 0.208, 0.160, 0.112, 0.012, 17), (0.138, 0.220, 0.171, 0.122, 0.012, 17), (0.208, 0.219, 0.169, 0.122, 0.012, 17), (0.262, 0.217, 0.167, 0.121, 0.012, 16), (0.380, 0.212, 0.162, 0.119, 0.012, 15), (0.500, 0.206, 0.156, 0.117, 0.012, 14))
    frock = ((0.456, 0.176, 0.134, 0.112, 0.010, 0), (0.482, 0.177, 0.134, 0.112, 0.010, 0), (0.640, 0.172, 0.130, 0.114, 0.007, 0), (0.830, 0.164, 0.124, 0.118, 0.003, 0))
    leg = ([(s*ANKLE, 0.080, -0.006, 0.0330, 0.0385), (s*ANKLE, 0.112, -0.006, 0.0335, 0.0395), (s*ANKLE, 0.190, -0.010, 0.0390, 0.0465), (s*ANKLE, 0.320, -0.012, 0.0480, 0.0560), (s*KNEE, 0.526, 0.012, 0.0520, 0.0570)], 10)
    joint(a, 'thigh', s)
    if lod:
        drape(a, panels(thigh[1:], s, 5), s, HIVIS, lambda i, k: ZIPPER if k == 0 else HIVIS2 if (i + k) % 3 == 0 else HIVIS)
        drape(a, panels((frock[0], frock[3]), s, 4), s, EMERALD)
        joint(a, 'shin', s)
        lines = panels(shin[1:], s, 5)
        drape(a, lines + kneecap(lines[-1], (78,)), s, HIVIS, lambda i, k: ZIPPER if k == 0 else TAPE if i == 1 else HIVIS2 if (i + k) % 3 == 0 else HIVIS)
        people.stack(a, [leg[0][0], leg[0][4]], 5, STOCKING)
        return
    drape(a, panels(thigh, s, 8), s, HIVIS, lambda i, k: ZIPPER if k == 0 else HIVIS2 if i == 0 or (i*2 + k) % 5 == 0 else HIVIS3 if (i + 2*k) % 7 == 1 else HIVIS)
    drape(a, panels(frock, s, 6), s, EMERALD, lambda i, k: RICRAC if i == 0 else EMERALD2 if (i + k) % 2 else EMERALD)
    for j in range(5):                                                                         # the hem of it, zigzagged by hand
        x0, x1 = 0.012 + 0.022*j, 0.023 + 0.022*j
        z = lambda x: 0.010 + 0.134*sqrt(max(0.0, 1 - (x/0.176)**2)) + 0.0050
        solid(a, [([(s*x, 0.500, z(x)), (s*x1, 0.512, z(x1)), (s*x1, 0.505, z(x1))], (0, 0.5, 0), None) for x in (x0, x1 + 0.011)], RICRAC)
    people.stack(a, [(s*KNEE, 0.470, 0.014, 0.0530, 0.0580), (s*HIP, 0.700, 0.007, 0.0700, 0.0780)], 8, STOCKING)
    joint(a, 'shin', s)
    lines = panels(shin, s, 8)
    drape(a, lines + kneecap(lines[-1]), s, HIVIS, lambda i, k: ZIPPER if k == 0 and i < 5 else TAPE if i == 2 else (SALT if (k*3) % 5 < 2 else GRIT if k % 3 == 0 else HIVIS2) if i == 1 else HIVIS2 if i == 0 or (i*2 + k) % 5 == 0 else HIVIS3 if (i + 2*k) % 7 == 1 else HIVIS)
    skin(a, ringed(leg[0], 10), STOCKING, pick=lambda i, k: STOCKING2 if i == 0 and k % 2 else STOCKING)


def audrey_shoe(a, s, lod):
    """Good shoes. Resoled twice, polished this morning, never once worn for gritting."""
    cx = s*ANKLE
    foot(a, s, lod, ((-0.086, 0.0270, 0.094), (-0.064, 0.0390, 0.104), (-0.018, 0.0410, 0.088), (0.036, 0.0410, 0.074), (0.092, 0.0445, 0.066), (0.140, 0.0390, 0.058), (0.168, 0.0200, 0.046)),
         ((-0.094, 0.024), (-0.070, 0.0410), (0.030, 0.0440), (0.098, 0.0485), (0.146, 0.0420), (0.176, 0.0210)), OXBLOOD, HEELS, lambda i, k: STOCKING if i == 2 and k in (2, 3, 4) else OXBLOOD2 if i == 4 and k in (2, 3) else OXBLOOD, 0.024, 0.030)
    if lod:
        return
    tube(a, [(cx + 0.0410, 0.074, 0.004), (cx + 0.0300, 0.098, 0.014), (cx, 0.105, 0.022), (cx - 0.0300, 0.098, 0.014), (cx - 0.0410, 0.074, 0.004)], 0.0072, 4, OXBLOOD, (False, False), 0.40, side=(0, 0, 1))      # T-bar
    tube(a, [(cx, 0.1040, 0.024), (cx, 0.0800, 0.064)], 0.0072, 4, OXBLOOD, (False, False), 0.40, side=(1, 0, 0))
    coin(a, ((cx + s*0.0330, 0.0930, 0.0120), (0.0, 0.0, -s), (-s*0.45, 0.89, 0.0), (s*0.89, 0.45, 0.0)), 0.0080, 6, 0.0040, GOLD)
    a.box((cx, 0.0140, -0.062), (0.070, 0.028, 0.062), *HEELS)


def audrey_arm(a, s, lod):
    """Turned back twice and still too long. The lining is where his hands went in."""
    up, low = sleeve(a, s, lod, 1.10, HIVIS, 0.925, 1.12, lambda i, k: HIVIS2 if (i*3 + k*5) % 8 == 0 else HIVIS3 if (i*5 + k*2) % 13 == 4 else HIVIS)
    x, z = ELBOW + 0.0090, 0.0236
    if lod:
        people.stack(a, [(s*x, 0.908, z, 0.0600, 0.0655), (s*x, 0.968, z - 0.007, 0.0650, 0.0705)], 7, QUILT)
        people.stack(a, [(s*(ELBOW + 0.004), 1.010, 0.0140, 0.0660, 0.0720), (s*(ELBOW + 0.002), 1.056, 0.0090, 0.0665, 0.0725)], 7, *TAPE)
        joint(a, 'arm', s)
        people.stack(a, [(s*(SHOULDER + 0.012), 1.200, 0.002, 0.0740, 0.0810), (s*(SHOULDER + 0.008), 1.250, 0.001, 0.0745, 0.0815)], 7, *TAPE)
        joint(a, 'forearm', s)
        return hand(a, s, 1, 'skin', 0.15, 0.92)
    people.hoop(a, low, 1.008, 1.052, 0.0040, *TAPE)
    skin(a, ringed([(s*x, 0.914, z, 0.0500, 0.0555), (s*x, 0.904, z, 0.0600, 0.0655), (s*x, 0.926, z - 0.002, 0.0635, 0.0690), (s*(x - 0.001), 0.932, z - 0.003, 0.0600, 0.0655), (s*(x - 0.001), 0.942, z - 0.004, 0.0650, 0.0705), (s*(x - 0.003), 0.972, z - 0.008, 0.0675, 0.0730), (s*(x - 0.003), 0.978, z - 0.009, 0.0600, 0.0655)], 12, 0.012), QUILT,
         pick=lambda i, k: QUILT2 if i in (2, 3) or k % 3 == 0 else QUILT)
    skin(a, ringed([(s*WRIST, 0.866, 0.0300, 0.0285, 0.0328), (s*WRIST, 0.910, 0.0265, 0.0330, 0.0372), (s*x, 0.950, 0.0210, 0.0360, 0.0410)], 12, 0.018), RIPPLE, (True, False), lambda i, k: RIPPLE2 if k % 2 else RIPPLE)
    hand(a, s, 0, 'skin', 0.15, 0.92)
    for z1, x1 in ((0.0750, 0.0145), (0.0560, 0.0192), (0.0370, 0.0194), (0.0190, 0.0160)):
        dash(a, ((s*(WRIST + x1 + 0.0018), 0.8010, z1), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0095, 0.0120, 'wall')
    if s < 0:                                                                                  # hers, on the hand it was put on
        tube(a, [(s*(WRIST + 0.0055), 0.7795, 0.0372), (s*(WRIST + 0.0062), 0.7745, 0.0374)], 0.0099, 8, GOLD)
    joint(a, 'arm', s)
    people.hoop(a, up, 1.200, 1.244, 0.0040, *TAPE)


def bobble(a, c, r, n, key, key2):
    """A pompom: a ball of wool cut with the kitchen scissors."""
    rows = [(-0.92, 0.36), (-0.55, 0.82), (0.0, 1.0), (0.55, 0.84), (0.92, 0.38)]
    loops = [[(c[0] + r*w*(1 + 0.13*sin(5.1*k + 3.3*i))*cos(tau*(k + 0.5*(i % 2))/n), c[1] + r*(h + 0.10*sin(4.0*k + i)), c[2] + r*w*(1 + 0.13*sin(5.1*k + 3.3*i))*sin(tau*(k + 0.5*(i % 2))/n)) for k in range(n)] for i, (h, w) in enumerate(rows)]
    skin(a, loops, key, (True, True), lambda i, k: key2 if (i*3 + k*2) % 5 < 2 else key)


def audrey_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.990, -0.002)
    cuff, crown = [(0, 1.646, -0.012, 0.0905, 0.1025), (0, 1.655, -0.012, 0.0965, 0.1085), (0, 1.700, -0.013, 0.0955, 0.1080), (0, 1.708, -0.013, 0.0870, 0.0990)], \
                  [(0, 1.700, -0.013, 0.0895, 0.1015), (0, 1.728, -0.016, 0.0900, 0.1020, -0.003), (0, 1.754, -0.020, 0.0830, 0.0950, -0.006), (0, 1.778, -0.026, 0.0640, 0.0750, -0.008), (0, 1.792, -0.032, 0.0320, 0.0400, -0.008)]
    if lod:
        people.stack(a, [(0, 1.572, -0.034, 0.0780, 0.0830), (0, 1.660, -0.022, 0.0850, 0.0970)], 8, 'hair', bottom=True)
        people.stack(a, [cuff[1], cuff[2], cuff[3]], 10, RASP2)
        people.stack(a, [crown[0][:5], crown[2][:5]], 10, RIPPLE)
        people.stack(a, [crown[2][:5], crown[3][:5], crown[4][:5]], 10, RASP, top=True)
        bobble(a, (0.0, 1.8020, -0.0560), 0.0330, 5, RIPPLE, RASP3)
        a.mesh([(0, 1.646, 0.082), (0, 1.594, 0.120), (-0.0150, 1.586, 0.082), (0.0150, 1.586, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 0xEDB09C)
        a.box((0, 1.5550, 0.0810), (0.036, 0.009, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.027, 1.6270, 0.0835), (0.018, 0.010, 0.010), 0x3A2A22)
            a.box((s*0.052, 1.598, 0.0640), (0.034, 0.028, 0.032), 0xE99383)
        return
    people.stack(a, [(0, 1.566, -0.038, 0.0750, 0.0790), (0, 1.612, -0.031, 0.0810, 0.0900), (0, 1.664, -0.022, 0.0850, 0.0975)], 12, 'hair', bottom=True)
    for s in (1, -1):                                                                          # set on Friday, slept on since
        for i, (x, y, z, dx, dz) in enumerate(((0.050, 1.664, 0.066, 0.010, 0.010), (0.068, 1.660, 0.044, 0.014, 0.006), (0.078, 1.650, 0.014, 0.012, -0.004), (0.079, 1.622, -0.030, 0.012, -0.010), (0.066, 1.596, -0.070, 0.010, -0.014))):
            tube(a, [(s*x, y, z), (s*(x + dx), y - 0.014, z + dz), (s*(x + 0.7*dx), y - 0.032, z + 0.4*dz), (s*(x + 0.1*dx), y - 0.030, z + 1.1*dz)], (0.0080, 0.0098, 0.0082, 0.0020), 4, 'trim' if i % 2 else 'hair', (False, True))
    # the hat: raspberry, ripple, and a bobble that lies down when she does not
    skin(a, ringed(cuff, 26, 0.014), RASP, pick=lambda i, k: RASP2 if k % 2 or i != 1 else RASP)
    skin(a, ringed(crown, 20, 0.013), RASP, (False, True), lambda i, k: (RIPPLE if (k + i) % 4 < 2 else RASP) if i in (0, 1) else RIPPLE2 if i == 2 and k % 4 == 1 else RASP2 if k % 2 else RASP)
    bobble(a, (0.0, 1.8020, -0.0560), 0.0330, 10, RIPPLE, RASP3)
    gaze(a, 0.0012, 0.0010, 0xE7B8A3)
    nose(a, 0.0150, 1.592, 0.121, 0xEDB09C, 0.102)
    a.box((0, 1.5570, 0.0805), (0.034, 0.0066, 0.0120), 0x9C5548)
    a.box((0, 1.5500, 0.0800), (0.028, 0.0062, 0.0120), 0xC97570)
    a.box((0, 1.5080, 0.0810), (0.028, 0.0190, 0.0130), 'skin')
    for s in (1, -1):
        tube(a, [(s*0.0120, 1.6500, 0.0840), (s*0.0270, 1.6540, 0.0830), (s*0.0420, 1.6500, 0.0690)], (0.0026, 0.0032, 0.0008), 4, 0xD8D3C8, (True, False))
        a.box((s*0.0510, 1.5985, 0.0635), (0.033, 0.0260, 0.0320), 0xE99383)                    # cheeks you can see from the bypass
        a.box((s*0.0200, 1.5590, 0.0790), (0.0080, 0.0060, 0.0110), 0x9C5548)
        a.beam((s*0.0215, 1.5890, 0.0860), (s*0.0310, 1.5620, 0.0800), 0.0032, 'wall', 'matte', depth=0.008)
        for y, d, w in ((1.6150, 67, 0.0220), (1.6320, 40, 0.0130), (1.6240, 38, 0.0140), (1.6160, 40, 0.0120)):
            dash(a, people.frame(prof, y, way(s, d), 0.0022), w, 0.0024, 'wall')


def audrey(a, lod):
    a.asset('audrey', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.146, 0.114), (0, 0.870, 0.0, 0.166, 0.128), (0, 0.965, 0.0, 0.154, 0.116)][::1 if lod == 0 else 2], (12, 7)[lod], EMERALD, bottom=True)
    audrey_torso(a, lod)
    audrey_head(a, lod)
    for s in (-1, 1):
        audrey_leg(a, s, lod)
        audrey_shoe(a, s, lod)
        audrey_arm(a, s, lod)


# ----------------------------------------------------------------------------
# hector. The suit still fits. It was the boots that nobody mentioned, in 1976
# ----------------------------------------------------------------------------
HECTOR = {'skin': 0xDA9F82, 'wall': 0xA86D54, 'stone': 0x9C574E, 'hair': 0xD6D4CD, 'trim': 0xF6F4EE, 0x9C5548: 0x9C574E, 0x3A2A22: 0x46596A, 0xF4EFE2: 0xEFE9DD}
BARATHEA, BARATHEA2, BARATHEA3, FRILL, FRILL2, PLUM, PLUM2, VELVET = 0x1B1C23, 0x141519, 0x2A2C36, 0xF7F4EA, 0xD9D4C6, 0x5C1830, 0x7B2444, 0x431022
SATIN, SATIN2, JETS, LINT, PLASTER, PLASTER2, INK, SCARLET = (0x0D0E12, 'paint'), (0x343846, 'paint'), (0x101114, 'paint'), 0xE9E5D8, 0xFBFAF5, 0xE4E2DA, 0x27396B, 0xC0372C
WRAP, HIDE, HIDE2, HIDE3, MUD, LUG, LACES = (0xE6ECE4, 'mark'), 0x4B2E1E, 0x64402A, 0x37211A, 0x7A664A, (0x1C1B19, 'rubber'), 0xE3802F
DINNER = ([(0, 0.858, 0.002, 0.191, 0.145), (0, 0.960, 0.004, 0.183, 0.137), (0, 1.060, 0.008, 0.178, 0.133), (0, 1.160, 0.012, 0.187, 0.136), (0, 1.260, 0.013, 0.201, 0.134), (0, 1.325, 0.004, 0.209, 0.124), (0, 1.376, -0.003, 0.207, 0.110),
           (0, 1.412, -0.007, 0.188, 0.098), (0, 1.440, -0.009, 0.130, 0.088), (0, 1.458, -0.009, 0.090, 0.081)], 16)
PEAK = ((1.062, 0.5, 4.0), (1.130, 5.0, 14.0), (1.220, 10.0, 23.0), (1.290, 14.0, 30.0), (1.332, 16.5, 37.0), (1.344, 17.0, 22.0), (1.420, 27.0, 13.0))        # height, degrees off the middle, degrees across


def hector_torso(a, lod):
    joint(a, 'torso')
    rings, n = DINNER
    front = lambda y: people.on(DINNER, y, 90)[2]
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 5, 7, 9)], 9, BARATHEA, top=True)
        neck(a, lod, 1.05)
        people.pad(a, DINNER, [1.070, 1.250, 1.424], 74, 106, 2, 0.012, FRILL)
        people.stack(a, [(0, 1.440, -0.009, 0.080, 0.078), (0, 1.488, -0.006, 0.066, 0.066)], 7, FRILL)
        for s in (1, -1):
            flap(a, DINNER, [(y, (90 - s*k, 90 - s*(k + w))) for y, k, w in (PEAK[0], PEAK[2], PEAK[4], PEAK[6])], 0.014, SATIN2)
            solid(a, [(((s*0.010, 1.424, 0.110), (s*0.074, 1.446, 0.104), (s*0.080, 1.404, 0.116)), (0, 1.42, 0), None), (((s*0.010, 1.424, 0.110), (s*0.080, 1.404, 0.116), (s*0.060, 1.398, 0.112)), (0, 1.42, 0), None)], PLUM)
            people.slab(a, people.frame(DINNER, 0.960, way(s, 40), 0.004), 0.110, 0.030, 0.008, *SATIN2)
        a.box((0, 1.4230, 0.1080), (0.030, 0.034, 0.024), VELVET)
        a.box((-0.110, 1.3200, 0.1260), (0.022, 0.042, 0.014), FRILL)
        return
    skin(a, ringed(rings, 16), BARATHEA, (False, True), lambda i, k: BARATHEA2 if (i*3 + k*5) % 7 == 0 else BARATHEA3 if (i*5 + k*3) % 13 == 2 else BARATHEA)
    neck(a, lod, 1.06)
    # the shirt: four rows of frills with black edges, exactly as worn once
    people.pad(a, DINNER, [1.066, 1.160, 1.250, 1.340, 1.424], 71, 109, 4, 0.003, FRILL)
    for x0, w, lean in ((-0.0410, -0.0170, 0), (-0.0170, -0.0170, 1), (0.0170, 0.0170, 1), (0.0410, 0.0170, 0)):
        ys = [1.100 + 0.0310*j for j in range(10)]
        spread = [min(1.0, 0.45 + 0.09*j) for j in range(10)]                                    # narrower where the jacket closes
        inner = [(x0*q, y, front(y) + 0.0050) for y, q in zip(ys, spread)]
        outer = [(x0*q + w*q, y - 0.0060, front(y) + (0.0190 if (j + lean) % 2 else 0.0100)) for j, (y, q) in enumerate(zip(ys, spread))]
        piped = [(p[0] + 0.0022*(1 if w > 0 else -1), p[1] - 0.0010, p[2] + 0.0004) for p in outer]
        for p, q, key in ((inner, outer, FRILL), (outer, piped, JETS)):
            solid(a, [(tri, (0, p[j][1] + 0.02, 0.0), FRILL2 if key is FRILL and (j + lean) % 2 else None) for j in range(9) for tri in proud([p[j], p[j + 1], q[j + 1], q[j]], (0, p[j][1], 0.0))], key)
    for y in (1.150, 1.220, 1.290):
        coin(a, people.frame(DINNER, y, 90), 0.0060, 6, 0.0070, JETS)
    # long-pointed collar, and a velvet bow the size of the decade
    people.stack(a, [(0, 1.440, -0.009, 0.0800, 0.0780), (0, 1.490, -0.006, 0.0655, 0.0655)], 12, FRILL)
    tilt = lambda x, y, z: (x, 1.4240 + y + 0.10*x, z)
    for s in (1, -1):
        a.mesh([(s*0.013, 1.454, 0.0800), (s*0.0750, 1.480, 0.0200), (s*0.0730, 1.432, 0.0860), (s*0.0780, 1.3760, 0.1130)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], FRILL)
        rows = [[tilt(s*x, y*h, z + d*t) for y, t in ((-1.0, 0.0), (-0.35, 1.0), (0.35, 1.0), (1.0, 0.0))] for x, h, z, d in ((0.0080, 0.0110, 0.1080, 0.0120), (0.0400, 0.0230, 0.1060, 0.0160), (0.0720, 0.0310, 0.1000, 0.0120), (0.0800, 0.0270, 0.0960, 0.0060))]
        faces = [(tri, (s*0.04, 1.424, 0.080), PLUM2 if k == 1 and i < 2 else VELVET if k == 0 else None) for i, (p, q) in enumerate(zip(rows, rows[1:])) for k in range(3) for tri in proud([p[k], p[k + 1], q[k + 1], q[k]], (s*0.04, 1.424, 0.080))]
        under = [[(x, y, z - 0.0120) for x, y, z in (r[0], r[3])] for r in rows]
        faces += [([p[0], p[1], q[1], q[0]], (0, 1.424, 0.2), VELVET) for p, q in zip(under, under[1:])]
        solid(a, faces, PLUM)
    tube(a, [tilt(0.0, -0.0190, 0.1100), tilt(0.0, 0.0, 0.1200), tilt(0.0, 0.0190, 0.1080)], (0.0110, 0.0150, 0.0110), 7, VELVET, pick=lambda i, k: PLUM if k % 3 == 0 else VELVET)
    # the jacket: satin wide enough to land on
    for s in (1, -1):
        flap(a, DINNER, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in PEAK], 0.0105 + 0.0010*(s < 0), SATIN, lambda i, k: SATIN2 if k == 1 and i in (2, 3) else SATIN)
        people.slab(a, people.frame(DINNER, 0.958, way(s, 40)), 0.114, 0.030, 0.0075, *SATIN2, 0.003)
        for (y0, d0), (y1, d1) in (((1.330, 18), (1.250, 42)), ((1.330, -22), (1.240, -46)), ((1.180, -20), (1.100, -48)), ((1.060, 66), (1.130, 30)), ((1.040, 60), (0.960, 26))):
            fold(a, DINNER, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, BARATHEA3 if d0 > 0 else BARATHEA)
    coin(a, people.frame(DINNER, 1.046, 91, 0.006), 0.0110, 8, 0.0060, SATIN2)                    # one button, doing a man's work
    flap(a, DINNER, [(0.862, (79.0, 82.0)), (0.950, (82.0, 85.0)), (1.036, (85.5, 88.5))], 0.0040, SATIN)
    pocket = people.frame(DINNER, 1.236, way(-1, 48))
    people.slab(a, pocket, 0.074, 0.014, 0.0080, *SATIN2, 0.003)
    badge(a, pocket, [(((-0.030, 0.004), (0.004, 0.004), (-0.012, 0.040)), 0.0050, PLUM), (((-0.008, 0.004), (0.030, 0.004), (0.014, 0.034)), 0.0064, PLUM2)])
    # white heather in the buttonhole. For luck, which is overdue
    c, u, v, m = people.frame(DINNER, 1.316, 90 + 33, 0.0130)
    at = lambda x, y, h: people.add(people.add(people.add(c, u, x), v, y), m, h)
    tube(a, [at(0.0, -0.030, 0.0), at(0.001, -0.006, 0.004), at(-0.002, 0.020, 0.006)], 0.0016, 3, 0x4E5F3A, (False, False))
    for j, (x, y) in enumerate(((-0.0070, 0.0090), (0.0060, 0.0140), (-0.0040, 0.0200), (0.0050, 0.0250), (0.0000, 0.0320))):
        tube(a, [at(x, y - 0.0040, 0.0040), at(x*1.2, y, 0.0085), at(x*1.2, y + 0.0045, 0.0070)], (0.0014, 0.0048, 0.0012), 4, FRILL if j % 2 else 0xEFE6EE, (False, False))
    people.pad(a, DINNER, [0.862, 0.930, 1.000], -92, -88, 1, 0.0040, BARATHEA2)


def hector_leg(a, s, lod):
    """Dress trousers, satin stripe, and a boot that goes up under them."""
    thigh = ([(s*KNEE, 0.470, 0.014, 0.0760, 0.0830, 0, 0.008), (s*(KNEE + 0.0005), 0.545, 0.014, 0.0800, 0.0880, 0.008, -0.014), (s*(HIP - 0.001), 0.650, 0.009, 0.0820, 0.0900), (s*HIP, 0.780, 0.004, 0.0880, 0.0980), (s*HIP, 0.915, 0.000, 0.0900, 0.1030)], 12)
    shin = ([(s*ANKLE, 0.196, -0.002, 0.0740, 0.0850, 0.006), (s*ANKLE, 0.205, -0.002, 0.0790, 0.0905, 0.006), (s*ANKLE, 0.300, -0.004, 0.0750, 0.0845, 0, 0.010), (s*(KNEE - 0.001), 0.430, 0.003, 0.0730, 0.0805, 0, -0.010), (s*KNEE, 0.526, 0.012, 0.0750, 0.0820)], 12)
    shaft = ([(s*ANKLE, 0.100, -0.004, 0.0560, 0.0680), (s*ANKLE, 0.150, -0.010, 0.0555, 0.0640), (s*ANKLE, 0.215, -0.010, 0.0600, 0.0680), (s*ANKLE, 0.262, -0.009, 0.0610, 0.0690)], 10)
    joint(a, 'thigh', s)
    if lod:
        people.stack(a, [thigh[0][i][:5] for i in (0, 2, 4)], 7, BARATHEA)
        people.pad(a, thigh, [0.490, 0.900], way(s, -6), way(s, 6), 1, 0.012, *SATIN2)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (1, 3, 4)], 7, BARATHEA)
        people.stack(a, [shaft[0][0], shaft[0][3]], 7, HIDE)
        return
    skin(a, ringed(thigh[0], 12), BARATHEA, pick=lambda i, k: BARATHEA2 if (i*5 + k*3) % 7 == 0 else BARATHEA)
    people.pad(a, thigh, [0.486, 0.620, 0.760, 0.900], way(s, -6), way(s, 6), 1, 0.0045, *SATIN2)
    people.pad(a, thigh, [0.486, 0.660, 0.840], way(s, 87), way(s, 91), 1, 0.0050, BARATHEA3)     # the crease: he ironed it himself, one-handed
    joint(a, 'shin', s)
    skin(a, ringed(shin[0], 12), BARATHEA, pick=lambda i, k: MUD if i < 2 and (k*5 + i) % 7 == 0 else BARATHEA2 if (i*7 + k*5) % 9 == 0 else BARATHEA)
    people.pad(a, shin, [0.216, 0.350, 0.500], way(s, -6), way(s, 6), 1, 0.0045, *SATIN2)
    people.pad(a, shin, [0.216, 0.350, 0.500], way(s, 87), way(s, 91), 1, 0.0050, BARATHEA3)
    fold(a, shin, (0.262, way(s, 56)), (0.222, way(s, 112)), 0.030, 0.009, BARATHEA3)
    people.stack(a, shaft[0], 10, HIDE, top=True)
    for j, y in enumerate((0.160, 0.184)):                                                       # laces, orange, double-knotted
        tube(a, [people.frame(shaft, y, way(s, 62), 0.004)[0], people.frame(shaft, y + 0.004, 90, 0.007)[0], people.frame(shaft, y, way(s, 118), 0.004)[0]], 0.0034, 3, LACES, (False, False))


def hector_shoe(a, s, lod):
    """Hill boots, resoled in tyre. They have been to every dance."""
    cx = s*ANKLE
    foot(a, s, lod, ((-0.110, 0.0400, 0.140), (-0.086, 0.0560, 0.168), (-0.026, 0.0590, 0.174), (0.036, 0.0590, 0.156), (0.092, 0.0620, 0.126), (0.140, 0.0650, 0.118), (0.190, 0.0590, 0.108), (0.222, 0.0340, 0.084)),
         ((-0.120, 0.037), (-0.092, 0.0590), (0.030, 0.0620), (0.110, 0.0680), (0.180, 0.0660), (0.222, 0.0500), (0.242, 0.0250)), HIDE, LUG, lambda i, k: HIDE3 if i > 4 and k in (1, 2, 3, 4, 5) else MUD if k in (0, 6) and i % 2 else HIDE2 if (i + k) % 3 == 0 else HIDE, 0.044, 0.050, MUD)
    if lod:
        return
    for z, y in ((0.046, 0.1545), (0.068, 0.1430), (0.090, 0.1305)):
        tube(a, [(cx - 0.030, y - 0.006, z), (cx, y + 0.002, z + 0.004), (cx + 0.030, y - 0.006, z)], 0.0036, 3, LACES, (False, False))
    for q in (1, -1):
        tube(a, [(cx, 0.1660, 0.030), (cx + q*0.026, 0.1800, 0.040), (cx + q*0.040, 0.1620, 0.046), (cx + q*0.004, 0.1620, 0.036)], 0.0034, 3, LACES, (False, False))
        for z in (-0.062, 0.006, 0.084, 0.152):                                                  # lugs you could climb with
            a.box((cx + q*(0.0610 if z < 0.05 else 0.0655), 0.0130, z), (0.0110, 0.0260, 0.0340), *LUG)


CAST = ([(ELBOW + 0.0160, 0.798, 0.0450, 0.0290, 0.0480), (ELBOW + 0.0150, 0.828, 0.0420, 0.0330, 0.0500), (ELBOW + 0.0120, 0.866, 0.0320, 0.0370, 0.0445), (ELBOW + 0.0110, 0.900, 0.0280, 0.0420, 0.0475), (ELBOW + 0.0085, 0.950, 0.0210, 0.0490, 0.0540),
         (ELBOW + 0.0055, 1.000, 0.0152, 0.0545, 0.0595), (ELBOW + 0.0035, 1.040, 0.0107, 0.0570, 0.0620)], 14)


def girth(rings, y, k=1.0, off=0.0):
    """One more ring of a limb at height y, k times as big and off bigger again."""
    x, z, rx, rz = (table([(q[1], q[j]) for q in rings], y) for j in (0, 2, 3, 4))
    return (x, y, z, rx*k + off, rz*k + off)


def hector_arm(a, s, lod):
    """Right: melody. Left: plaster to the knuckles, put on by somebody who asked what he played, and then wrote it down."""
    if s > 0:
        up, low = sleeve(a, s, lod, 0.96, BARATHEA, 0.896, 0.98, lambda i, k: BARATHEA2 if (i*3 + k*5) % 8 == 0 else BARATHEA)
        cuff = ([(s*WRIST, 0.862, 0.0300, 0.0345, 0.0386), (s*WRIST, 0.905, 0.0270, 0.0365, 0.0408)], 12)
        people.stack(a, cuff[0], (12, 6)[lod], FRILL, bottom=True)
        if lod:
            return hand(a, s, 1, 'skin', 0.10, 1.05)
        for j in range(12):                                                                    # frilled there too, one edge black
            t0, t1 = tau*(j + 0.5)/12, tau*(j + 1.5)/12
            p = lambda t, r, y: (s*WRIST + (0.0350 + r)*cos(t), y, 0.0302 + (0.0392 + r)*sin(t))
            r0, r1 = (0.0070, 0.0120) if j % 2 else (0.0120, 0.0070)
            solid(a, [([p(t0, 0.0, 0.868), p(t1, 0.0, 0.868), p(t1, r1, 0.850), p(t0, r0, 0.850)], (s*WRIST, 0.90, 0.030), None), ([p(t0, r0, 0.850), p(t1, r1, 0.850), p(t1, r1 + 0.0012, 0.8475), p(t0, r0 + 0.0012, 0.8475)], (s*WRIST, 0.90, 0.030), JETS)], FRILL)
        for y in (0.912, 0.932):
            people.slab(a, people.frame(low, y, way(s, -36)), 0.012, 0.012, 0.0060, *SATIN2, 0.004)
        hand(a, s, 0, 'skin', 0.10, 1.05)
        for z, x in ((0.0785, 0.0160), (0.0580, 0.0220), (0.0360, 0.0222), (0.0165, 0.0180)):
            dash(a, ((s*(WRIST + x + 0.0020), 0.8010, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0105, 0.0130, 'wall')
        return
    n = (10, 6)[lod]
    up = upper_arm(s, 0.96, n)
    cast = ([(s*x, *rest) for x, *rest in CAST[0]], 14)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [up[0][0], up[0][2], up[0][4], up[0][6]], 6, BARATHEA, top=True)
        joint(a, 'forearm', s)
        people.stack(a, [cast[0][i] for i in (0, 2, 4, 6)], 8, PLASTER, bottom=True, top=True)
        people.stack(a, [(s*(ELBOW + 0.0030), 1.036, 0.0110, 0.0480, 0.0530), (s*ELBOW, 1.112, 0.0040, 0.0530, 0.0580)], 6, FRILL)
        for y0, y1 in ((0.896, 0.926), (0.992, 1.022)):
            people.stack(a, [girth(cast[0], y, 1.0, 0.0040) for y in (y0, y1)], 8, *WRAP)
        return hand(a, s, 1, 'skin', 0.25, 0.98)
    skin(a, ringed(up[0], 10), BARATHEA, (False, True), lambda i, k: BARATHEA2 if (i*3 + k*5) % 8 == 0 else BARATHEA)
    for (y0, d0), (y1, d1) in (((1.325, 95), (1.268, 50)), ((1.330, -95), (1.266, -48)), ((1.210, 60), (1.160, 108)), ((1.200, -58), (1.150, -112))):
        fold(a, up, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, BARATHEA3)
    people.stack(a, [(s*ELBOW, 1.074, 0.0040, 0.0500, 0.0550), (s*ELBOW, 1.066, 0.0040, 0.0590, 0.0640), (s*(ELBOW - 0.001), 1.096, 0.0040, 0.0625, 0.0680), (s*(ELBOW - 0.002), 1.104, 0.0040, 0.0570, 0.0625)], 12, BARATHEA3)            # sleeve cut and rolled above the elbow
    pin = [people.frame(up, y, way(s, d), h)[0] for y, d, h in ((1.128, 24, 0.0080), (1.096, 26, 0.0130), (1.076, 30, 0.0120), (1.080, 38, 0.0120), (1.126, 32, 0.0080))]
    tube(a, pin, 0.0018, 4, STEEL)                                                              # held by the pin off a kilt
    joint(a, 'forearm', s)
    people.stack(a, [(s*(ELBOW + 0.0030), 1.034, 0.0110, 0.0490, 0.0540), (s*(ELBOW + 0.0010), 1.080, 0.0060, 0.0530, 0.0580), (s*ELBOW, 1.114, 0.0040, 0.0510, 0.0560)], 10, FRILL)
    loops = ringed([(*r, 0.0, (0.010, -0.012, 0.008, -0.012, 0.012, -0.010, 0.008)[i]) for i, r in enumerate(cast[0])], 14)
    skin(a, loops, PLASTER, pick=lambda i, k: PLASTER2 if (k + 2*i) % 5 == 0 else PLASTER)
    for r, y1, ry in ((cast[0][0], 0.803, 0.86), (cast[0][6], 1.034, 0.88)):                      # lint showing at both ends
        skin(a, ringed([(r[0], r[1], r[2], r[3]*1.01, r[4]*1.01), (r[0], y1, r[2], r[3]*ry, r[4]*ry)], 14), LINT, inward=True)
    for y0, y1 in ((0.896, 0.926), (0.992, 1.022)):                                              # two turns of road tape. The A&E nurse drives home in the dark
        people.stack(a, [girth(cast[0], y, 1.013, 0.0016) for y in (y0, y1)], 14, *WRAP)
    # five lines and eleven notes along the outside of it, wrist to elbow
    line_ = lambda j: 34 - 6.5*j
    for j in range(5):
        for y0, y1 in ((0.852, 0.893), (0.929, 0.989)):
            p = [people.frame(cast, y, way(s, line_(j) + e), 0.0030)[0] for y, e in ((y0, -0.55), (y1, -0.55), (y1, 0.55), (y0, 0.55))]
            solid(a, [(p, (s*ELBOW, 0.93, 0.020), None)], INK)
    for y, j, tail in ((0.858, 3.0, 1), (0.867, 2.0, 1), (0.876, 2.5, 1), (0.885, 1.0, -1), (0.934, 0.5, -1), (0.943, 1.0, -1), (0.952, 2.0, 1), (0.961, 3.0, 1), (0.970, 1.5, -1), (0.979, 2.5, 1), (0.986, 4.0, 1)):
        fr = people.frame(cast, y, way(s, line_(j)), 0.0046)
        badge(a, fr, ((disc(0, 0, 0.0030, 5), 0.0, INK),))
        p, q = people.frame(cast, y + 0.0024, way(s, line_(j)), 0.0046)[0], people.frame(cast, y + 0.0024, way(s, line_(j) + tail*15), 0.0046)[0]
        solid(a, [([p, q, people.add(q, (0, 1, 0), 0.0009), people.add(p, (0, 1, 0), 0.0009)], (s*ELBOW, 0.93, 0.020), None)], INK)
    fr = people.frame(cast, 0.955, way(s, 74), 0.0034)                                           # and a heart, from whoever did it
    badge(a, fr, ((((0.0, -0.0110), (0.0100, 0.0020), (0.0050, 0.0080), (0.0, 0.0040)), 0.0, SCARLET), (((0.0, -0.0110), (0.0, 0.0040), (-0.0050, 0.0080), (-0.0100, 0.0020)), 0.0, SCARLET)))
    hand(a, s, 0, 'skin', 0.25, 0.98)


def hector_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.970, 0.010, 0.004)
    if lod:
        people.stack(a, [(0, 1.568, -0.042, 0.0760, 0.0780), (0, 1.660, -0.028, 0.0870, 0.1000), (0, 1.728, -0.020, 0.0850, 0.1020), (0, 1.772, -0.026, 0.0500, 0.0700)], 9, 'hair', top=True, bottom=True)
        for s in (1, -1):
            tube(a, [(s*0.030, 1.742, 0.056), (s*0.052, 1.776, 0.010), (s*0.050, 1.742, -0.110)], (0.016, 0.026, 0.006), 4, 'trim', (False, False), 0.6)
            a.box((s*0.0790, 1.6080, 0.0240), (0.014, 0.060, 0.024), 'hair')
            a.box((s*0.0820, 1.6100, -0.0080), (0.018, 0.056, 0.032), 'skin')
            a.box((s*0.0280, 1.6530, 0.0880), (0.036, 0.012, 0.014), 'trim')
            a.box((s*0.0270, 1.6250, 0.0835), (0.018, 0.009, 0.010), 0x3A2A22)
        a.mesh([(0, 1.648, 0.082), (0, 1.584, 0.132), (-0.0180, 1.574, 0.082), (0.0180, 1.574, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 0xCC8468)
        a.box((0, 1.5500, 0.0810), (0.040, 0.009, 0.012), 0x9C5548)
        a.box((0, 1.4980, 0.0760), (0.038, 0.024, 0.018), 'skin')
        return
    # a mane. He has kept that, at any rate
    people.stack(a, [(0, 1.562, -0.044, 0.0740, 0.0760), (0, 1.622, -0.035, 0.0820, 0.0900), (0, 1.684, -0.024, 0.0850, 0.0990), (0, 1.732, -0.018, 0.0760, 0.0930), (0, 1.758, -0.020, 0.0480, 0.0640)], 14, 'hair', top=True, bottom=True)
    for i in range(9):                                                                         # straight back off the brow
        t = -1 + 0.25*i
        x, h = 0.066*t, 0.030*(1 - 0.55*t*t)
        tube(a, [(x, 1.700 + 0.018*(1 - t*t), 0.0720 - 0.020*t*t), (1.10*x, 1.722 + h, 0.0560 - 0.016*t*t), (1.16*x, 1.744 + 0.90*h, -0.0060), (1.06*x, 1.716 + 0.80*h, -0.0880), (0.90*x, 1.640 + 0.40*h, -0.1260 + 0.012*t*t)],
             (0.0080, 0.0140, 0.0160, 0.0150, 0.0020), 5, ('hair', 'trim', 0xBDBAB2)[i % 3], (True, False), 0.62)
    for s in (1, -1):
        for i, (y, z) in enumerate(((1.650, -0.040), (1.612, -0.062), (1.588, -0.034))):
            tube(a, [(s*0.0790, y + 0.020, z + 0.020), (s*0.0880, y, z), (s*0.0820, y - 0.026, z - 0.020)], (0.0070, 0.0110, 0.0014), 4, 'trim' if i % 2 else 'hair', (False, False), 0.8)
        tube(a, [(s*0.0760, 1.6500, 0.0250), (s*0.0790, 1.6200, 0.0280), (s*0.0770, 1.5860, 0.0320), (s*0.0690, 1.5660, 0.0420)], (0.0070, 0.0100, 0.0130, 0.0040), 5, 'hair', (True, True), 0.8, pick=lambda j, k: 'trim' if (j + k) % 3 == 0 else 'hair')        # sideboards, original
        a.box((s*0.0820, 1.6100, -0.0080), (0.018, 0.056, 0.032), 'skin')
        a.box((s*0.0905, 1.6100, -0.0080), (0.004, 0.030, 0.014), 'wall')
        tube(a, [(s*0.0100, 1.6480, 0.0880), (s*0.0280, 1.6600, 0.0900), (s*0.0470, 1.6520, 0.0700)], (0.0060, 0.0092, 0.0026), 5, 'trim' if s > 0 else 'hair', (True, False))
        a.box((s*0.0520, 1.5960, 0.0620), (0.028, 0.0170, 0.0290), 0xD58D72)
        a.box((s*0.0205, 1.5530, 0.0785), (0.0080, 0.0060, 0.0110), 0x9C5548)
        a.beam((s*0.0230, 1.5870, 0.0870), (s*0.0335, 1.5530, 0.0790), 0.0036, 'wall', 'matte', depth=0.008)
        a.beam((s*0.0420, 1.5840, 0.0780), (s*0.0440, 1.5540, 0.0700), 0.0030, 'wall', 'matte', depth=0.006)
        for y, d, w in ((1.6130, 66, 0.0230), (1.6310, 40, 0.0140), (1.6230, 38, 0.0150), (1.6150, 40, 0.0130), (1.6800, 74, 0.0260), (1.6720, 78, 0.0200)):
            dash(a, people.frame(prof, y, way(s, d), 0.0022), w, 0.0026, 'wall')
    gaze(a, 0.0026, 0.0008, 0xC98C70)
    nose(a, 0.0190, 1.578, 0.134, 0xCF876B, 0.110)
    a.box((0, 1.5510, 0.0810), (0.038, 0.0076, 0.0120), 0x9C5548)
    a.box((0, 1.4960, 0.0770), (0.036, 0.0240, 0.0180), 'skin')


def hector(a, lod):
    a.asset('hector', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.148, 0.116), (0, 0.870, 0.0, 0.176, 0.134), (0, 0.965, 0.0, 0.170, 0.128)][::1 if lod == 0 else 2], (12, 7)[lod], BARATHEA, bottom=True)
    hector_torso(a, lod)
    hector_head(a, lod)
    for s in (-1, 1):
        hector_leg(a, s, lod)
        hector_shoe(a, s, lod)
        hector_arm(a, s, lod)


# ----------------------------------------------------------------------------
# portrait tools
# ----------------------------------------------------------------------------
def bare_face(a, name, P, long=0.0):
    """The studio head with this person's numbers. long lets the chin down, and the jaw goes with it."""
    a.asset(name, 0)
    a.part('head', portraits.PIVOT)
    lv = [(r[0] - long*{1: 1.0, 2: 1.0, 3: 0.8, 4: 0.25}.get(i, 0.0),) + tuple(r[1:]) for i, r in enumerate(portraits.levels(P))]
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


def on_head(lv, y, th, lift):
    """Point on the head at height y, th round from the nose towards +X, standing lift off the skin."""
    l, s, c = portraits.between(lv, y), sin(th), cos(th)
    return ((l[1] + lift)*s*(1 - l[4]*max(c, 0.0)**2), y, portraits.CZ + ((l[2] if c >= 0 else l[3]) + lift)*c)


def bridge(a, O, mid, low, wing, key, up=1.6385, ym=1.6180, yl=1.6005):
    """Planes laid over the common nose: how proud it stands at the bone and at the tip, and how wide."""
    for s in (1, -1):
        solid(a, [([O(0, up, 0.0040), O(0, ym, mid), O(s*wing, ym - 0.0040, 0.0020)], O(0, ym + 0.004, -0.03), None), ([O(0, ym, mid), O(0, yl, low), O(s*wing, ym - 0.0040, 0.0020)], O(0, ym - 0.006, -0.03), None),
                  ([O(0, yl, low), O(s*(wing + 0.0030), yl + 0.0010, 0.0024), O(s*wing, ym - 0.0040, 0.0020)], O(0, yl, -0.03), None)], key)


def nostrils(a, O, w, y, key, dark, h=0.0100):
    """Wings of the nose, and the dark under them."""
    for s in (1, -1):
        swell(a, O, [(s*(w - 0.0050), y - 0.0030), (s*(w + 0.0010), y - 0.0024), (s*(w + 0.0030), y + 0.0014), (s*(w + 0.0006), y + 0.0052), (s*(w - 0.0050), y + 0.0050)], h, key)
        patch(a, O, [(s*(w - 0.0092), y - 0.0036), (s*(w - 0.0030), y - 0.0046), (s*(w - 0.0036), y - 0.0020), (s*(w - 0.0082), y - 0.0012)], 0.0068, dark)


def parted(a, O, w, lift, gap, lip, y=1.5660, up=0.0052, down=0.0072, teeth=(), dark=0x3A1719, tooth=0xF1EBDD):
    """Lips a little open. lift is the rise of the -X and +X corners, gap how far they part. teeth are (x0, x1, length)."""
    ts = (-1.0, -0.64, -0.24, 0.24, 0.64, 1.0)
    U = lambda t: y + 0.0008 + (lift[t > 0] - 0.0008)*t*t
    L = lambda t: U(t) - gap*(1 - t*t)
    tall, deep = lambda t: up*(1 - 0.86*t*t) - (0.0011 if abs(t) < 0.3 else 0.0), lambda t: down*(1 - 0.86*t*t)
    bands = ((U, 0.0056, lambda t: U(t) + 0.5*tall(t), 0.0072), (lambda t: U(t) + 0.5*tall(t), 0.0072, lambda t: U(t) + tall(t), 0.0020), (L, 0.0056, lambda t: L(t) - 0.5*deep(t), 0.0080), (lambda t: L(t) - 0.5*deep(t), 0.0080, lambda t: L(t) - deep(t), 0.0020))
    for t, u in zip(ts, ts[1:]):
        hole = [O(w*t, L(t), 0.0046), O(w*u, L(u), 0.0046), O(w*u, U(u), 0.0046), O(w*t, U(t), 0.0046)]
        portraits.out(a, hole[1:] if t == -1 else [hole[0], hole[1], hole[3]] if u == 1 else hole, BACK, dark)
        for f0, h0, f1, h1 in bands:
            portraits.out(a, [O(w*t, f0(t), h0), O(w*u, f0(u), h0), O(w*u, f1(u), h1), O(w*t, f1(t), h1)], BACK, *full(lip))
    for x0, x1, tall_ in teeth:
        portraits.out(a, [O(x, y_, 0.0053) for x, y_ in ((x0, max(U(x0/w) - tall_, L(x0/w) + 0.0003)), (x1, max(U(x1/w) - tall_, L(x1/w) + 0.0003)), (x1, U(x1/w) + 0.0004), (x0, U(x0/w) + 0.0004))], BACK, tooth)


def lid(a, O, s, key, key2, heavy=0.0):
    """Upper lid with some weight in it, from the crease down to the lashes. heavy lets it sag."""
    xs, crease, lash = (0.0158, 0.0228, 0.0310, 0.0396, 0.0474), (1.6318, 1.6368, 1.6384, 1.6374, 1.6330), (1.6238, 1.6282, 1.6290, 1.6284, 1.6258)
    rows = [[(x, y - 0.6*heavy, 0.0010) for x, y in zip(xs, crease)], [(x, 0.42*y0 + 0.58*y1 - heavy, 0.0060) for x, y0, y1 in zip(xs, crease, lash)], [(x, y - heavy, 0.0050) for x, y in zip(xs, lash)]]
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(4):
            portraits.out(a, [O(s*x, y, h) for x, y, h in (p[k], p[k + 1], q[k + 1], q[k])], BACK, *full(key2 if i == 0 and k in (0, 3) else key))


def turned(rows, n, amp=0.0):
    """Loops round a portrait head for a hat. rows are (y, half width, front, back, tilt); tilt lifts the front, amp ribs it."""
    out = []
    for y, rx, rf, rb, tilt in rows:
        loop = []
        for k in range(n):
            t, g = tau*(k + 0.5)/n, amp if k % 2 else -amp
            loop.append(((rx + g)*sin(t), y + tilt*cos(t), portraits.CZ + ((rf if cos(t) >= 0 else rb) + g)*cos(t)))
        out.append(loop)
    return out


def scalp(a, lv, line, n, m, lift, tone, crown):
    """Hair close to a portrait head from a hairline to the crown, for longer hair to grow out of. line gives (degrees from the nose, height) for one side."""
    line = [(-d, y) for d, y in reversed(line[1:])] + list(line)
    loops, top = [], 1.7470
    for i in range(m + 1):
        loop = []
        for k in range(n):
            th = pi/2 - tau*(k + 0.5)/n
            low = table(line, (((th + pi) % tau) - pi)*180/pi)
            loop.append(on_head(lv, low + (top - low)*i/m, th, 0.0010 if i == 0 else lift + (0.0010 if k % 2 else -0.0010)))
        loops.append(loop)
    loops.append([(crown[0] + (p[0] - crown[0])*0.45, crown[1] + (p[1] - crown[1])*0.20, crown[2] + (p[2] - crown[2])*0.45) for p in loops[m]])
    skin(a, loops, 'hair', (False, True), tone)


# ----------------------------------------------------------------------------
# denise, close. Perfectly still, for as long as the microphone is on
# ----------------------------------------------------------------------------
def portraitdenise(a):
    P = dict(wide=0.998, cheek=0.0034, jaw=0.0012, chin=0.0014, taper=0.90, soft=0.0028, smile=(0.0036, 0.0042), lipw=0.0246, full=0.0092, iris=0x4A2C1C, brows=(0.0010, 0.0036), browy=1.6500, browtilt=0.0014, browth=0.0042,
             browkey=('hair', 'matte'), nose=(0.0410, 0.0184, 0.0250), eyeopen=1.02, eyelift=0.0022, gaze=0.0)
    lv, O = bare_face(a, 'portraitdenise', P)
    T = jawline(lv)
    dark, soft, warm, glow, bronze = 0x593324, 0x6E4130, 0x925640, 0xA96B4E, 0xB07A3E
    bridge(a, O, 0.0140, 0.0250, 0.0098, 'skin')
    nostrils(a, O, 0.0168, 1.6005, 0x84513A, 0x3A2018, 0.0116)
    swell(a, O, [(-0.0080, 1.5965), (0.0080, 1.5965), (0.0098, 1.6030), (0.0, 1.6080), (-0.0098, 1.6030)], 0.0288, 0x84513A, glow)
    swell(a, O, [(-0.0140, 1.5606), (0.0, 1.5576), (0.0140, 1.5606), (0.0092, 1.5644), (-0.0092, 1.5644)], 0.0066, 0xCF5A50, 0xDD7466)                             # lipstick called Junction 24
    for s in (1, -1):
        lid(a, O, s, bronze, dark, 0.0004)
        stroke(a, O, [(s*0.0460, 1.6225), (s*0.0530, 1.6262)], (0.0011, 0.0002), 0.0060, 0x1C120E)
        stroke(a, O, [(s*0.0190, 1.6110), (s*0.0310, 1.6078), (s*0.0435, 1.6110)], (0.0003, 0.0010, 0.0003), 0.0020, soft)
        for y0, y1 in ((1.6205, 1.6240), (1.6165, 1.6150)):
            stroke(a, O, [(s*0.0530, y0), (s*0.0620, y1)], (0.0006, 0.0002), 0.0022, dark)
        swell(a, O, [(s*0.0340, 1.5940), (s*0.0500, 1.5860), (s*0.0700, 1.5990), (s*0.0710, 1.6130), (s*0.0520, 1.6110), (s*0.0400, 1.6060)], 0.0112, warm, glow)
        stroke(a, O, [(s*0.0245, 1.5960), (s*0.0335, 1.5860), (s*0.0370, 1.5740)], (0.0003, 0.0012, 0.0003), 0.0026, dark)
        stroke(a, T, [(s*0.0330, 1.5700), (s*0.0350, 1.5640)], (0.0009, 0.0003), 0.0026, dark)   # a dimple, both sides, turned on when required
        patch(a, T, [(s*0.0400, 1.5820), (s*0.0600, 1.5830), (s*0.0610, 1.5700), (s*0.0480, 1.5600)], 0.0014, soft)
    patch(a, O, [(0.0298, 1.5798), (0.0310, 1.5786), (0.0322, 1.5798), (0.0310, 1.5810)], 0.0026, 0x2E1812)                                                      # beauty spot
    swell(a, T, [(-0.0140, 1.5405), (0.0, 1.5350), (0.0140, 1.5405), (0.0106, 1.5490), (-0.0106, 1.5490)], 0.0080, 'skin', warm)
    stroke(a, O, [(-0.0280, 1.6730), (-0.0060, 1.6748), (0.0160, 1.6742), (0.0320, 1.6726)], (0.0002, 0.0007, 0.0007, 0.0002), 0.0020, soft)
    # hair. There is never any wind in the studio, but there is always wind
    tones = ('hair', GLINT, 'trim')
    scalp(a, lv, [(0, 1.7010), (20, 1.7000), (40, 1.6940), (58, 1.6800), (72, 1.6560), (84, 1.6330), (100, 1.6340), (126, 1.5850), (180, 1.5700)], 26, 4, 0.0100, lambda i, k: GLINT if (k*3 + i) % 7 == 0 else 'hair', (-0.010, 1.7760, -0.020))
    close = lambda p: (1.03*p[0], 1.6240 + 1.06*(p[1] - 1.62), 1.10*p[2] - 0.004 if p[2] < 0 else p[2] + 0.003)
    wind = Reined(a, {})
    for i, (*pts, r, tone) in enumerate(BLOWN):
        pts = [close(p) for p in pts]
        flick = people.add(people.add(pts[3], people.sub(pts[3], pts[2]), FLICK), (0, 1, 0), 0.012)
        tube(wind, [*pts, flick], (0.45*r, r, 1.05*r, 0.62*r, 0.04*r), 6, tones[tone], (True, False), 0.72, pick=lambda j, k, t=tone: 'trim' if k == 1 and t == 0 and j in (1, 2) else GLINT if k == 4 and t == 0 else tones[t])
        side = people.unit(people.cross(people.sub(pts[2], pts[1]), (0.0, 0.0, 1.0) if i % 2 else (0.0, 1.0, 0.0)))
        thin = [people.add(people.add(p, side, 0.95*r*k), (0, 1, 0), 0.0030*j) for j, (p, k) in enumerate(zip([*pts, flick], (0.3, 0.9, 1.0, 0.9, 0.6)))]
        tube(wind, thin, (0.2*r, 0.34*r, 0.36*r, 0.24*r, 0.03*r), 4, tones[(tone + 1) % 3], (False, False))
    for dz, r in ((0.0, 0.0125), (-0.0110, 0.0070), (0.0100, 0.0060)):
        line = [close(p) for p in ((0.030, 1.742, 0.076 + dz), (0.000, 1.777, 0.093 + dz), (-0.054, 1.768, 0.097 + dz), (-0.110, 1.723, 0.077 + dz), (-0.162, 1.702, 0.044 + dz))]
        tube(wind, line, (0.6*r, r, 1.05*r, 0.75*r, 0.06*r), 5, SILVERY if dz <= 0 else 0xEDEAE4, (True, False), 0.60)
    # start, finish
    ex = portraits.between(lv, 1.62)[1]
    tube(a, [(ex + 0.0120, 1.5900, -0.0120), (ex + 0.0135, 1.5820, -0.0100)], 0.0012, 4, GOLD)
    tube(a, [(ex + 0.0105, 1.5690, -0.0080), (ex + 0.0165, 1.5690, -0.0080)], 0.0135, 12, START, pick=lambda i, k: START)
    a.box((-(ex + 0.0130), 1.5870, -0.0100), (0.0020, 0.0080, 0.0020), *GOLD)
    for j in range(9):
        a.box((-(ex + 0.0135), 1.5790 - 0.0080*(j//3), -0.0170 + 0.0080*(j % 3)), (0.0050, 0.0080, 0.0080), CHALK if j % 2 else JET, 'paint')
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# audrey, close. She has told him twice they are going
# ----------------------------------------------------------------------------
def portraitaudrey(a):
    P = dict(wide=0.996, cheek=0.0056, jaw=0.0006, chin=0.0006, taper=0.92, soft=0.0048, smile=(0.0036, 0.0036), lipw=0.0150, full=0.0044, iris=0x7A9A5A, brows=(0.0002, 0.0024), browy=1.6470, browtilt=0.0004, browth=0.0030,
             browkey=(0xD2CCC0, 'matte'), nose=(0.0390, 0.0138, 0.0230), eyeopen=0.94, eyelift=0.0008, gaze=0.0, ears=(False, False))
    lv, O = bare_face(a, 'portraitaudrey', P)
    T = jawline(lv)
    dark, soft, rose, rose2, glow, vein = 0xCE9581, 0xE0AE98, 0xEB9C8B, 0xE58877, 0xF8D9C8, 0xD2776C
    nostrils(a, O, 0.0118, 1.6035, 0xEFB5A1, 0x9A5E4E, 0.0096)
    swell(a, O, [(-0.0078, 1.5985), (0.0078, 1.5985), (0.0096, 1.6050), (0.0, 1.6100), (-0.0096, 1.6050)], 0.0270, 0xEBA593, 0xF2B9A7)                             # cold, from the first of November to the end of March
    parted(a, O, 0.0236, (0.0062, 0.0066), 0.0064, 'stone', y=1.5655, up=0.0044, down=0.0058, teeth=((0.0010, 0.0064, 0.0052), (-0.0010, -0.0064, 0.0052), (0.0068, 0.0114, 0.0046), (-0.0068, -0.0114, 0.0046), (0.0118, 0.0154, 0.0042), (-0.0118, -0.0154, 0.0042)))
    for s in (1, -1):
        lid(a, O, s, 0xE6B7A2, dark, 0.0016)
        swell(a, O, [(s*0.0185, 1.6114), (s*0.0310, 1.6086), (s*0.0440, 1.6114), (s*0.0415, 1.6020), (s*0.0235, 1.6016)], 0.0044, soft, glow)
        for y0, y1 in ((1.6245, 1.6335), (1.6208, 1.6252), (1.6172, 1.6158), (1.6138, 1.6068), (1.6105, 1.5990)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0650, y1)], (0.0007, 0.0002), 0.0024, dark)
        swell(a, O, [(s*0.0320, 1.5900), (s*0.0480, 1.5790), (s*0.0690, 1.5880), (s*0.0740, 1.6060), (s*0.0560, 1.6130), (s*0.0400, 1.6060)], 0.0136, rose, rose2)
        for x, y in ((0.0480, 1.6000), (0.0540, 1.5930), (0.0600, 1.6010)):
            stroke(a, O, [(s*x, y), (s*(x + 0.0050), y + 0.0020), (s*(x + 0.0085), y - 0.0008)], (0.0002, 0.0004, 0.0001), 0.0142, vein)
        stroke(a, O, [(s*0.0205, 1.5980), (s*0.0315, 1.5870), (s*0.0355, 1.5740), (s*0.0330, 1.5620)], (0.0003, 0.0014, 0.0014, 0.0003), 0.0030, dark)
        stroke(a, T, [(s*0.0440, 1.5760), (s*0.0480, 1.5640), (s*0.0450, 1.5520)], (0.0002, 0.0010, 0.0002), 0.0028, dark)
        for x in (0.0040, 0.0095):
            stroke(a, O, [(s*x, 1.5735), (s*1.08*x, 1.5790)], (0.0004, 0.0001), 0.0026, soft)
    for y, w in ((1.6655, 0.032),):
        stroke(a, O, [(-w, y), (-0.3*w, y + 0.0016), (0.35*w, y + 0.0014), (w, y - 0.0002)], (0.0002, 0.0007, 0.0007, 0.0002), 0.0020, soft)
    for y in (1.5060, 1.4900):
        stroke(a, O, [(-0.0320, y + 0.0040), (0.0010, y), (0.0330, y + 0.0036)], (0.0002, 0.0009, 0.0002), 0.0018, dark)
    swell(a, T, [(-0.0120, 1.5400), (0.0, 1.5350), (0.0120, 1.5400), (0.0092, 1.5480), (-0.0092, 1.5480)], 0.0068, 'skin', glow)
    # the hat, every stitch of it hers
    cuff = turned(((1.6660, 0.0850, 0.0965, 0.1140, 0.006), (1.6620, 0.0905, 0.1030, 0.1200, 0.006), (1.6690, 0.0955, 0.1080, 0.1250, 0.006), (1.7050, 0.0960, 0.1080, 0.1255, 0.006), (1.7125, 0.0905, 0.1020, 0.1190, 0.006)), 44, 0.0014)
    skin(a, cuff, RASP, pick=lambda i, k: RASP2 if k % 2 or i in (0, 3) else RASP)
    crown = turned(((1.7070, 0.0895, 0.1000, 0.1180, 0.005), (1.7290, 0.0910, 0.1000, 0.1215, 0.003), (1.7500, 0.0880, 0.0945, 0.1210, 0.000), (1.7720, 0.0780, 0.0810, 0.1130, -0.004), (1.7920, 0.0580, 0.0570, 0.0940, -0.008), (1.8030, 0.0300, 0.0250, 0.0640, -0.009)), 36, 0.0012)
    skin(a, crown, RASP, (False, True), lambda i, k: (RIPPLE if (k + (2*i if k % 12 < 6 else -2*i)) % 6 < 3 else RASP3) if i < 2 else RIPPLE2 if i == 2 and k % 4 == 1 else RASP2 if k % 2 else RASP)
    bobble(a, (0.0, 1.8140, -0.0620), 0.0345, 16, RIPPLE, RASP3)
    for j in range(14):                                                                        # and the ends of the wool, which will not be told
        t, h = 2.4*j, 0.9 - 1.5*j/13
        d = people.unit((cos(t)*sqrt(max(0.05, 1 - h*h)), h, sin(t)*sqrt(max(0.05, 1 - h*h))))
        c = people.add((0.0, 1.8140, -0.0620), d, 0.0310)
        tube(a, [c, people.add(c, d, 0.0100)], (0.0060, 0.0012), 4, RIPPLE if j % 3 else RASP3, (False, False))
    portraits.nape(a, lv, 1.5760, 1.6640, 92.0)
    ex = portraits.between(lv, 1.62)[1]
    for s in (1, -1):                                                                          # her set, what the hat has left of it
        for i, (d, y, r) in enumerate(((34, 1.6600, 0.0076), (46, 1.6560, 0.0090), (58, 1.6480, 0.0096), (72, 1.6360, 0.0098), (86, 1.6180, 0.0100), (102, 1.6020, 0.0098), (120, 1.5900, 0.0094))):
            th = s*radians(d)
            tube(a, [on_head(lv, y + 0.0140, th, 0.0020), on_head(lv, y + 0.0020, th*1.03, 0.0130), on_head(lv, y - 0.0130, th*0.99, 0.0130), on_head(lv, y - 0.0150, th*0.95, 0.0030), on_head(lv, y - 0.0050, th*0.95, 0.0040)], (0.6*r, r, 0.9*r, 0.6*r, 0.15*r), 5, 'trim' if i % 2 else 'hair', (True, False))
        turned_ = (s*(ex + 0.0075), 1.5960, -0.0060)
        tube(a, [people.add(turned_, (s, 0, 0), -0.0040), people.add(turned_, (s, 0, 0), 0.0030)], (0.0030, 0.0040), 6, PEARL)
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# hector, close. He knows exactly what he played. He would like to know what they danced to
# ----------------------------------------------------------------------------
def portraithector(a):
    P = dict(wide=0.972, cheek=0.0014, jaw=0.0046, chin=0.0050, taper=0.80, soft=0.0030, smile=(0.0014, 0.0034), lipw=0.0214, full=0.0046, iris=0x6D889B, brows=(0.0, 0.0), browy=1.6470, browtilt=0.0010, browth=0.0010,
             browkey=('skin', 'matte'), nose=(0.0480, 0.0178, 0.0340), eyeopen=0.84, eyelift=-0.0002, gaze=0.0, hollow=True)
    lv, O = bare_face(a, 'portraithector', P, 0.008)
    T = jawline(lv)
    dark, soft, red, red2, glow = 0xA86D54, 0xC08870, 0xD08468, 0xDA967B, 0xEAB79C
    bridge(a, O, 0.0225, 0.0318, 0.0098, 0xD2896D, yl=1.5985)
    nostrils(a, O, 0.0160, 1.5930, 0xCB8064, 0x6A3A2C, 0.0128)
    swell(a, O, [(-0.0084, 1.5895), (0.0084, 1.5895), (0.0104, 1.5970), (0.0, 1.6025), (-0.0104, 1.5970)], 0.0384, 0xC97C61, 0xD79278)
    stroke(a, O, [(0.0, 1.5860), (0.0, 1.5790)], (0.0012, 0.0016), 0.0018, soft)
    for s in (1, -1):
        lid(a, O, s, 0xCB8F74, dark, 0.0030)
        swell(a, O, [(s*0.0180, 1.6110), (s*0.0310, 1.6080), (s*0.0445, 1.6110), (s*0.0415, 1.5990), (s*0.0230, 1.5985)], 0.0060, soft, glow)
        stroke(a, O, [(s*0.0185, 1.5974), (s*0.0315, 1.5944), (s*0.0450, 1.5978)], (0.0003, 0.0012, 0.0003), 0.0026, dark)
        for y0, y1 in ((1.6240, 1.6330), (1.6200, 1.6240), (1.6160, 1.6140), (1.6125, 1.6045)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0655, y1)], (0.0008, 0.0002), 0.0024, dark)
        swell(a, O, [(s*0.0360, 1.5960), (s*0.0500, 1.5880), (s*0.0680, 1.5990), (s*0.0690, 1.6120), (s*0.0520, 1.6100), (s*0.0420, 1.6060)], 0.0086, red, red2)
        stroke(a, O, [(s*0.0230, 1.5960), (s*0.0345, 1.5840), (s*0.0395, 1.5690), (s*0.0365, 1.5520)], (0.0003, 0.0016, 0.0017, 0.0004), 0.0032, dark)
        stroke(a, T, [(s*0.0500, 1.5860), (s*0.0535, 1.5710), (s*0.0500, 1.5560)], (0.0002, 0.0014, 0.0002), 0.0028, dark)
        stroke(a, O, [(s*0.0050, 1.6580), (s*0.0062, 1.6450)], (0.0003, 0.0008), 0.0024, dark)
        for i in range(8):                                                                     # brows like two small animals listening
            x = 0.0090 + 0.0056*i
            root = O(s*x, 1.6470 + 0.0078*sin(pi*(i + 0.8)/8.5) + (0.0020 if s < 0 else 0.0), 0.0030)
            tip = (root[0] + s*(0.0056 + 0.0011*i), root[1] + 0.0078 - 0.0012*i, root[2] + 0.0088 - 0.0008*i)
            tube(a, [root, people.add(people.mix(root, tip, 0.5), (0, 0.0018, 0.0026)), tip], (0.0046, 0.0048, 0.0006), 4, 'trim' if i % 2 else 'hair', (True, False))
        # sideboards. They came back in. He never took them off
        for i in range(4):
            tube(a, [on_head(lv, 1.6560 - 0.003*i, s*radians(84 + 5*i), 0.0040), on_head(lv, 1.6240 - 0.004*i, s*radians(80 + 5*i), 0.0084), on_head(lv, 1.5920 - 0.004*i, s*radians(74 + 5*i), 0.0088), on_head(lv, 1.5620 + 0.003*i, s*radians(64 + 6*i), 0.0020)], (0.0040, 0.0066, 0.0078, 0.0014), 4, ('hair', 'trim')[i % 2], (True, False))
    for y, w in ((1.6700, 0.036), (1.6790, 0.040), (1.6880, 0.038), (1.6970, 0.028)):
        stroke(a, O, [(-w, y - 0.0012), (-0.35*w, y + 0.0016), (0.30*w, y + 0.0006), (w, y + 0.0014)], (0.0002, 0.0009, 0.0008, 0.0002), 0.0020, soft)
    for y in (1.5020, 1.4880):
        stroke(a, O, [(-0.0320, y + 0.0044), (0.0010, y), (0.0330, y + 0.0040)], (0.0002, 0.0010, 0.0002), 0.0018, dark)
    swell(a, T, [(-0.0160, 1.5345), (0.0, 1.5285), (0.0160, 1.5345), (0.0122, 1.5440), (-0.0122, 1.5440)], 0.0088, 'skin', glow)
    stroke(a, T, [(0.0, 1.5405), (0.0004, 1.5310)], (0.0010, 0.0004), 0.0092, dark)
    scalp(a, lv, [(0, 1.7090), (18, 1.7110), (34, 1.7190), (50, 1.7060), (66, 1.6800), (78, 1.6460), (88, 1.6330), (104, 1.6440), (126, 1.5860), (180, 1.5740)], 28, 4, 0.0100, lambda i, k: 'trim' if (k*3 + i) % 5 == 0 else 0xBDBAB2 if (k + 2*i) % 7 == 0 else 'hair', (0.0, 1.7720, -0.022))
    for row, (count, r, back) in enumerate(((12, 0.0124, 1.0), (8, 0.0112, 0.86))):             # straight back off the brow, as if somebody had just opened a door
        for i in range(count):
            t = -1 + 2*(i + 0.5*row)/(count - 1 + row)
            x, h, e = 0.0700*t, (0.0330 + 0.010*row)*(1 - 0.60*t*t), 0.003*sin(5.0*i + row)
            line = [(x, 1.7060 + 0.0130*(1 - t*t), 0.0790 - 0.0300*t*t), (1.08*x + e, 1.7300 + h, 0.0560 - 0.0200*t*t), (1.16*x + e, 1.7480 + 0.95*h, 0.0040 - 0.0120*t*t), (1.16*x, 1.7340 + 0.90*h, -0.0560*back), (1.06*x - e, 1.7000 + 0.70*h, -0.1050*back), (0.92*x, 1.6350 + 0.50*h, -0.1330*back - 0.004)]
            tube(a, line, (0.5*r, r, 1.15*r, 1.10*r, 0.95*r, 0.10*r), 5, ('hair', 'trim', 0xBDBAB2)[(i + row) % 3], (True, False), 0.60)
    for s in (1, -1):
        for i, d in enumerate((112, 126, 140, 156, 172)):
            th = s*radians(d)
            tube(a, [on_head(lv, 1.6640, th, 0.0090), on_head(lv, 1.6260, th*1.01, 0.0150), on_head(lv, 1.5900 - 0.003*(i % 2), th*0.99, 0.0130), on_head(lv, 1.5620 - 0.004*(i % 2), th*0.97, 0.0170)], (0.0060, 0.0104, 0.0096, 0.0010), 4, 'trim' if i % 2 else 'hair', (True, False), 0.7)
    portraits.eyes(a, O, P)


def create(a):
    for lod in (0, 1):
        denise(Fixed(a, DENISE), lod)
        audrey(Fixed(a, AUDREY), lod)
        hector(Fixed(a, HECTOR), lod)
    portraitdenise(Fixed(a, DENISE))
    portraitaudrey(Fixed(a, AUDREY))
    portraithector(Fixed(a, HECTOR))
