from pathlib import Path
import runpy
from types import SimpleNamespace
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
"""Hard Shoulder FM · group 97 · bait. Treve, Nance, Jory and Martin. The room, and one person who is not in it.

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way they face. Expects two module level names, people and portraits, holding the
functions of art/Models/people.py and art/Models/portraits.py. Every colour is fixed except Treve's glove. All four are he, as in the brief.

  treve nance jory martin                                          levels 0 1, the 13 parts of walker0 on walker0's pivots, standard height
  portraittreve portraitnance portraitjory portraitmartin          level 0, parts head eyes closed on (0, 1.50, -0.005)

THE GLOVE   treve, forearmR only. Hand and wrist are channel 'accent', the flared cuff above them is channel 'door', both material rubber.
              on    accent 0x2A9D96   door 0x23857F
              off   accent 0xC88A67   door 0xD9D3C1     bare hand and a turned-back coat cuff
            The hand is the left hand's mesh mirrored, and the wrist is bare-wrist thick from y 0.858 to 0.896 (radius 0.033 by 0.037 round
            (0.280, y, 0.029)). Nothing hangs off his neck or arms
TREVE       gold tooth and the chewed ear are both on his left, -X. The four lot tickets in his hat band are over his right ear, pencil stub over
            the left. A blank brass buyer's token is pinned on his left chest, centre y 1.300, 43 mm across. In the portrait his right eyebrow is up
NANCE       hair parted dead centre, three finger waves a side, silver over the ears, waxed moustache. The knot is a full Windsor with one dimple and a
            fish for a tie pin, crossed sprats on the lapels. Reel, curly cord and little green pencil hang from his top pocket, -X, on torso:
            pencil from y 1.183 to 1.122 at about (-0.128, 1.152, 0.130). It is there the whole time he is looking for one
            His hands are 1.30 wide and 1.14 long, so his grip axis is (+-0.269, 0.734) where everybody else's is y 0.750. Wrists have not moved
JORY        hood, headphones and microphone are all on head. The hood's lower edge tucks into a roll collar on torso at the front and sides and hangs over
            it behind, so he can turn: 35 degrees each way is my guess, please check it. Cups reach x +-0.137, the back of the hood z -0.149, the
            foam is at (-0.043, 1.552, 0.116). The boom comes off his left ear
            His mark is the Slipway: mint ring, ramp, ball, sea, no words. Centre (0, 1.236), radius 0.050. Soles are mint with black treads for when
            the feet go up, and there is gum on the left one. A folded timetable, blank, stands out of his right-hand pocket
MARTIN      he slept on his right, so that cheek has the creases and that side of his hair is flat. The lock leans across from his left and tops out near
            y 1.835. On his left wrist a watch and one of Dace's teal hair ties, and a ring. Left pyjama leg rucked up, right slipper trodden flat.
            The smile is half a one, on his left. Belt ends stop at y 0.869 and are on torso
LONG COATS  treve's hem is y 0.583, nance's and martin's 0.462. The skirts are split front and back and each half belongs to its own thigh, overlapping
            16 mm at the middle with the left half over the right, so they stride and sit. The torso part stops at 0.858 like the others
POSE        everyone stands in the usual rest pose with loose hands. None of them holds anything

Triangles by hand count, near and mid: treve 4016 982, nance 3863 958, jory 4072 1006, martin 3983 1003.
Portraits: treve 2024, nance 1814, jory 1781, martin 1928.
"""
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012
BRASS, STEEL, GOLD = (0xC9A24A, 'metal'), (0x9BA6A8, 'metal'), (0xE5AE36, 'metal')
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


def drag(a, prof, p, q, w, h, key):
    """Drag fold between two (y, degrees) points on a profile, in any finish: four triangles rising to a soft crest."""
    A, B = people.frame(prof, *p, -0.003)[0], people.frame(prof, *q, -0.003)[0]
    c, _, _, n = people.frame(prof, (p[0] + q[0])/2, (p[1] + q[1])/2)
    side, root, top = people.unit(people.cross(n, people.sub(B, A))), people.add(c, n, -0.004), people.add(c, n, h)
    l, r = people.add(root, side, -w/2), people.add(root, side, w/2)
    solid(a, [((A, l, top), root, None), ((l, B, top), root, None), ((B, r, top), root, None), ((r, A, top), root, None)], key)


def dash(a, fr, w, h, key, lift=0.0):
    """A stitch, a stain, a scuff: one flat tile lying on a surface frame."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x*w/2), v, y*h/2), n, lift) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], people.add(c, n, -0.05), None)], key)


def badge(a, fr, shapes, lift=0.0):
    """Flat shapes on a surface frame: (outline in metres right and up, height, finish)."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x), v, y), n, lift + h) for x, y in pts], people.add(c, n, -0.05), key) for pts, h, key in shapes], 0xFFFFFF)


def disc(x, y, r, n, squash=1.0, turn=0.0):
    return [(x + r*cos(tau*k/n + turn), y + squash*r*sin(tau*k/n + turn)) for k in range(n)]


def coin(a, fr, r, n, t, key, taper=0.9):
    """A button, a token, a boss: a disc with an edge to it, sat on a surface frame."""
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


def clip(poly, x0, x1):
    """The part of a flat convex outline between two values of x."""
    for edge, s in ((x0, 1), (x1, -1)):
        out = []
        for p, q in zip(poly, poly[1:] + poly[:1]):
            u, v = s*(p[0] - edge), s*(q[0] - edge)
            if u >= 0:
                out.append(p)
            if u*v < 0:
                out.append((edge, p[1] + (q[1] - p[1])*u/(u - v)))
        poly = out
    return poly if len(poly) > 2 else []


def decal(a, prof, at, shapes, cuts):
    """Print on the front of a garment: (convex outline in metres about the height at, lift, finish). cuts are the x of the facet edges it folds over."""
    def P(x, y, h):
        lo, hi = 0.0, 180.0
        for _ in range(16):
            m = (lo + hi)/2
            lo, hi = (m, hi) if people.on(prof, at + y, m)[0] > x else (lo, m)
        return people.frame(prof, at + y, lo, h)[0]
    solid(a, [([P(x, y, h) for x, y in part], (0.0, at, -0.1), key) for pts, h, key in shapes for part in (clip(list(pts), u, v) for u, v in zip(cuts, cuts[1:])) if part], 0xFFFFFF)


def spring(a, path, r, turns, wire, key, per=6, n=3):
    """Curly cord round a path. r is a radius for each of its points, so it can start tight and end stretched."""
    pts, m = [], len(path) - 1
    for i in range(turns*per + 1):
        t = m*i/(turns*per)
        k = min(int(t), m - 1)
        d = people.unit(people.sub(path[k + 1], path[k]))
        e = people.unit(people.cross(d, (0.0, 0.0, 1.0) if abs(d[2]) < 0.8 else (1.0, 0.0, 0.0)))
        w, rad = tau*i/per, r[k] + (r[k + 1] - r[k])*(t - k)
        pts.append(people.add(people.add(people.mix(path[k], path[k + 1], t - k), e, rad*cos(w)), people.cross(d, e), rad*sin(w)))
    tube(a, pts, wire, n, key)


def neck(a, lod, r=1.0):
    people.stack(a, [(0, 1.380, -0.008, 0.054*r, 0.057*r), (0, 1.530, 0.000, 0.0455*r, 0.050*r)], 8 if lod == 0 else 4, 'skin')


def skull(a, lod, k=1.0, long=0.0, jaw=0.0):
    """The common head, k across. long pulls the chin down, jaw squares it. n 8 so people.face still sits on it."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k + jaw, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k + jaw, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)
    return rings, 8                                                                            # a profile, for anything that has to lie on the face


def hand(a, s, lod, palm='skin', curl=0.0, big=1.0, reach=1.0):
    """Four fingers and a thumb. curl 0 hangs easy, 1 closes round a handle. big widens the lot, reach lengthens it from the wrist down."""
    w, Y = WRIST, lambda y: 0.868 + (y - 0.868)*reach
    if lod:
        people.stack(a, [(s*(w + 0.004), Y(0.785), 0.047, 0.019*big, 0.040*big), (s*w, 0.868, 0.030, 0.025*big, 0.030*big)], 5, *full(palm), bottom=True)
        a.box((s*(w - 0.004), Y(0.748), 0.050), (0.036*big, 0.076*reach, 0.076*big), *full(palm))
        a.box((s*(w - 0.018), Y(0.788), 0.050 + 0.044*big), (0.022*big, 0.058*reach, 0.022*big), *full(palm))
        return
    people.stack(a, [(s*(w + 0.004), Y(0.780), 0.047, 0.0165*big, 0.040*big), (s*(w + 0.004), Y(0.814), 0.044, 0.0205*big, 0.0395*big), (s*w, 0.872, 0.030, 0.0245*big, 0.0290*big)], 8, *full(palm), bottom=True)
    for z, r, up in ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008)):
        loose = [(w + 0.004, 0.792 + 0.4*up), (w + 0.008, 0.758 + up), (w + 0.001, 0.730 + up), (w - 0.013, 0.708 + up)]
        shut = [(w + 0.004, 0.790 + 0.4*up), (w + 0.009, 0.757 + up), (w - 0.011, 0.733 + up), (w - 0.033, 0.744 + up)]
        line = [(s*(p[0] + (q[0] - p[0])*curl), Y(p[1] + (q[1] - p[1])*curl), 0.047 + (z - 0.047)*big + 0.002*i*(1 - curl)) for i, (p, q) in enumerate(zip(loose, shut))]
        tube(a, line, [big*r*t for t in (1.02, 1.0, 0.94, 0.72)], 5, palm, (False, True), side=(0, 0, 1))
    loose, shut = [(0.004, 0.842, 0.058), (0.012, 0.812, 0.083), (0.017, 0.784, 0.094), (0.019, 0.758, 0.092)], [(0.004, 0.842, 0.058), (0.015, 0.812, 0.088), (0.026, 0.780, 0.097), (0.031, 0.754, 0.088)]
    line = [(s*(w - p[0] - (q[0] - p[0])*curl), Y(p[1] + (q[1] - p[1])*curl), 0.047 + (p[2] + (q[2] - p[2])*curl - 0.047)*max(1.0, big*0.94)) for p, q in zip(loose, shut)]
    tube(a, line, [big*r for r in (0.0135, 0.0125, 0.0105, 0.0080)], 6, palm, (False, True))


# ----------------------------------------------------------------------------
# clothes everybody shares the cut of
# ----------------------------------------------------------------------------
def half_coat(a, s, rows, n, key, pick=None, lap=0.0):
    """One side of a long coat, split up the front and the back so each half goes with its own leg. rows are (y, half width, front, back, z), hem first.
    The halves overlap 16 mm at the middle. lap stands one of them proud, so they never share a plane."""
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
            faces.append(([p[k], p[k + 1], q[k + 1], q[k]], (s*0.03, (p[k][1] + q[k][1])/2, rows[i][4]), pick(i, k) if pick else None))
    solid(a, faces, key)


def foot(a, s, lod, rows, plan, key, sole, pick=None, y0=0.028, tall=0.036, low=None):
    """Shoe on the ankle pivot. rows run heel to toe as (z, half width, top), plan is the sole's edge as (z, half width)."""
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        w, top = max(r[1] for r in rows), sum(r[2] for r in rows)/len(rows)
        a.box((cx, (y0 + top)/2, (rows[0][0] + rows[-1][0])/2), (2.05*w, top - y0, rows[-1][0] - rows[0][0]), *full(key))
        a.box((cx, tall/2, (plan[0][0] + plan[-1][0])/2), (2.2*w, tall, plan[-1][0] - plan[0][0]), *full(sole))
        return
    skin(a, [[(cx + i*w, y0 + j*(top - y0), z) for i, j in ((0.96, 0.0), (1.0, 0.40), (0.84, 0.78), (0.38, 1.0), (-0.38, 1.0), (-0.84, 0.78), (-1.0, 0.40), (-0.96, 0.0))] for z, w, top in rows], key, (True, True), pick)
    edge = [(cx + w, z) for z, w in plan] + [(cx - w, z) for z, w in reversed(plan)]
    skin(a, [[(x, y + 0.010*max(0.0, (z - 0.11)/0.09)**2, z) for x, z in edge] for y in (0.0, 0.4*tall, tall)], sole, (True, True), lambda i, k: sole if i == 0 or low is None else low)


def upper_arm(s, k=1.0, n=10):
    return ([(s*ELBOW, 1.078, 0.004, 0.0560*k, 0.0610*k), (s*(ELBOW - 0.003), 1.130, 0.004, 0.0600*k, 0.0655*k, -0.006), (s*(ELBOW - 0.006), 1.180, 0.003, 0.0580*k, 0.0640*k, -0.006), (s*(SHOULDER + 0.009), 1.260, 0.001, 0.0640*k, 0.0700*k),
             (s*(SHOULDER - 0.010), 1.336, -0.001, 0.0690*k, 0.0745*k), (s*(SHOULDER - 0.030), 1.392, -0.003, 0.0610*k, 0.0660*k), (s*(SHOULDER - 0.054), 1.426, -0.005, 0.0380*k, 0.0450*k)], n)


def lower_arm(s, k=1.0, n=10, end=0.892, cuff=1.0):
    return ([(s*WRIST, end, 0.029, 0.0450*k*cuff, 0.0495*k*cuff), (s*(ELBOW + 0.009), end + 0.040, 0.024, 0.0470*k*(1 + cuff)/2, 0.0520*k*(1 + cuff)/2), (s*(ELBOW + 0.006), 0.995, 0.016, 0.0510*k, 0.0565*k), (s*(ELBOW + 0.003), 1.050, 0.010, 0.0565*k, 0.0620*k), (s*ELBOW, 1.114, 0.004, 0.0570*k, 0.0620*k)], n)


def sleeve(a, s, lod, k, key, end=0.892, cuff=1.0):
    """Arm of a coat, with its creases. Leaves the forearm part selected and returns both profiles."""
    n = 10 if lod == 0 else 5
    up, low = upper_arm(s, k, n), lower_arm(s, k, n, end, cuff)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [up[0][0], up[0][4], up[0][6]], 5, *full(key), top=True)
        joint(a, 'forearm', s)
        people.cloth(a, [low[0][0], low[0][4]], 5, *full(key))
        return up, low
    people.cloth(a, up[0], n, *full(key), top=True)
    for (y0, d0), (y1, d1) in (((1.325, 95), (1.268, 50)), ((1.330, -95), (1.266, -48)), ((1.210, 60), (1.160, 108)), ((1.200, -58), (1.150, -112))):
        drag(a, up, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, key)
    joint(a, 'forearm', s)
    people.cloth(a, low[0], n, *full(key))
    drag(a, low, (1.080, way(s, 50)), (1.020, way(s, 105)), 0.028, 0.008, key)
    drag(a, low, (1.010, way(s, 108)), (0.968, way(s, 60)), 0.026, 0.008, key)
    return up, low


def gaze(a, half=0.0, up=0.0, tone='skin'):
    """The shared face's eyes without its brows or its mouth. half is how far the lids have come down, up lifts the look."""
    for s in (1, -1):
        a.box((s*0.027, 1.6280, 0.0805), (0.026, 0.0130, 0.0120), 0xF4EFE2)
        a.box((s*0.027, 1.6280 + up, 0.0840), (0.012, 0.0120, 0.0100), 0x3A2A22)
        a.box((s*0.027, 1.6380 - 0.5*half, 0.0842), (0.031, 0.0070 + half, 0.0125), tone)


def nose(a, w, tip, z, key='skin', bridge=0.106):
    """Two planes and an underside. tip is the height it ends at and z how far out it gets."""
    a.mesh([(0, 1.650, 0.083), (0, 1.612, bridge), (0, tip, z), (-w, tip - 0.007, 0.083), (w, tip - 0.007, 0.083), (-0.6*w, 1.614, 0.086), (0.6*w, 1.614, 0.086)],
           [(0, 1, 6), (0, 5, 1), (1, 2, 6), (1, 5, 2), (2, 4, 6), (2, 5, 3), (2, 3, 4)], key)


def sprat(l, turn, x=0.0, y=0.0):
    """Outline of a very small fish, nose first: a lozenge and a tail."""
    c, s = cos(turn), sin(turn)
    return [[(x + l*(u*c - v*s), y + l*(u*s + v*c)) for u, v in part] for part in (((0.50, 0.0), (0.12, 0.17), (-0.28, 0.05), (-0.28, -0.05), (0.12, -0.17)), ((-0.22, 0.0), (-0.50, 0.20), (-0.50, -0.20)))]


# ----------------------------------------------------------------------------
# treve. Buys what nobody else will, and always knows what it is worth
# ----------------------------------------------------------------------------
TREVE = {'skin': 0xC88A67, 'wall': 0x9C6048, 'stone': 0x8F4A41, 'hair': 0x8D8A84, 'trim': 0xB9B5AC, 0x9C5548: 0x8F4A41, 0x3A2A22: 0x566B5C, 0xF4EFE2: 0xE9E0CC}
SMOCK, SMOCK2, SMOCK3, GRIME, GANSEY, GANSEY2, MOLE, MOLE2 = 0xD9D3C1, 0xC1B8A0, 0xA69B7C, 0x82775C, 0x2D3B4C, 0x223040, 0x4A433B, 0x38322D
MARIGOLD, GAUNTLET = ('accent', 'rubber'), ('door', 'rubber')                                   # live channels, so the glove can come off
WADER, WADER2, WADER3, FELT, FELT2, FELT3, RIBBON = (0x2B3134, 'paint'), (0x3B4346, 'paint'), (0x8F9A98, 'matte'), 0x5E5543, 0x483F32, 0x74694F, 0x2A2521
OLDCOAT = ([(0, 0.858, 0.000, 0.196, 0.150, 0, 0.008), (0, 0.960, 0.004, 0.194, 0.149, 0, -0.010), (0, 1.080, 0.010, 0.190, 0.144, 0, 0.008), (0, 1.200, 0.013, 0.195, 0.138), (0, 1.325, 0.004, 0.202, 0.123), (0, 1.376, -0.003, 0.201, 0.109),
            (0, 1.412, -0.007, 0.183, 0.097), (0, 1.440, -0.009, 0.127, 0.087), (0, 1.458, -0.009, 0.088, 0.080)], 16)
SLIPS = ((0xF1D45C, 'matte'), (0xEE9FB0, 'matte'), (0xF2EEE2, 'matte'), (0x9FC7D8, 'matte'))     # lot tickets, in the usual colours


def treve_torso(a, lod):
    joint(a, 'torso')
    rings, n = OLDCOAT
    if lod:
        people.stack(a, [rings[i][:5] for i in (0, 2, 4, 6, 8)], 9, SMOCK, top=True)
        neck(a, lod)
        people.stack(a, [(0, 1.436, -0.008, 0.078, 0.076), (0, 1.486, -0.005, 0.060, 0.061)], 7, GANSEY)
        people.pad(a, OLDCOAT, [0.870, 1.140, 1.420], 84, 97, 1, 0.008, SMOCK3)
        for s in (1, -1):
            people.slab(a, people.frame(OLDCOAT, 0.970, way(s, 46), 0.0), 0.100, 0.110, 0.012, SMOCK2)
            tube(a, [(s*0.030, 1.420, 0.094), (s*0.090, 1.452, 0.030), (s*0.050, 1.476, -0.076)], (0.012, 0.020, 0.012), 4, SMOCK2, (False, False), 0.4)
        people.pad(a, OLDCOAT, [0.862, 0.930], -150, -30, 2, 0.004, SMOCK3)
        for y, d, w, h, key in ((1.225, 60, 0.060, 0.044, SMOCK3), (1.100, 118, 0.070, 0.050, SMOCK3), (0.905, 20, 0.060, 0.050, GRIME), (1.050, -70, 0.080, 0.050, SMOCK3)):
            dash(a, people.frame(OLDCOAT, y, d, 0.006), w, h, key)
        people.slab(a, people.frame(OLDCOAT, 1.300, way(-1, 52), 0.0), 0.036, 0.036, 0.010, *BRASS, 0.010)
        return
    skin(a, ringed(rings, 16), SMOCK, (False, True), lambda i, k: SMOCK3 if i == 0 and k % 3 else SMOCK2 if i == 0 or (i + 2*k) % 7 == 0 or (i == 1 and k in (2, 3, 4, 9)) else SMOCK)
    neck(a, lod, 0.98)
    skin(a, ringed([(0, 1.430, -0.008, 0.0790, 0.0760), (0, 1.484, -0.005, 0.0610, 0.0620), (0, 1.489, -0.005, 0.0550, 0.0560)], 14, 0.016), GANSEY, pick=lambda i, k: GANSEY2 if k % 2 else GANSEY)
    # collar: up on one side, forgotten on the other
    ang = (68, 30, -12, -52, -88)
    for s, rows in ((1, ((1.436, 0.098), (1.470, 0.094), (1.500, 0.090))), (-1, ((1.444, 0.092), (1.472, 0.088), (1.446, 0.116), (1.424, 0.124)))):
        line = [[(s*r*cos(radians(d)), y + 0.004*sin(3*d), -0.008 + 0.94*r*sin(radians(d))) for d in ang] for y, r in rows]
        solid(a, [([p[k], p[k + 1], q[k + 1], q[k]], (0, p[k][1] - 0.02, -0.008), SMOCK3 if i == len(rows) - 2 else SMOCK2 if k % 2 else SMOCK) for i, (p, q) in enumerate(zip(line, line[1:])) for k in range(4)], SMOCK)
    people.pad(a, OLDCOAT, [0.868, 1.000, 1.140, 1.280, 1.420], 84, 97, 1, 0.006, SMOCK2)
    for i, y in enumerate((0.905, 1.020, 1.135, 1.250, 1.365)):                                # press studs, one gone and a bent nail doing its job
        if i == 2:
            tube(a, [people.frame(OLDCOAT, y - 0.012, 87, 0.012)[0], people.frame(OLDCOAT, y + 0.004, 91, 0.017)[0], people.frame(OLDCOAT, y + 0.010, 95, 0.011)[0]], 0.0028, 4, STEEL)
        else:
            people.slab(a, people.frame(OLDCOAT, y, 90.5, 0.007), 0.020, 0.020, 0.005, 0x8C928F, 'metal', 0.005)
    for s in (1, -1):
        fr = people.frame(OLDCOAT, 0.972, way(s, 46), 0.0)
        people.slab(a, fr, 0.104, 0.112, 0.012, SMOCK2, 'matte', 0.004)
        dash(a, (people.add(fr[0], fr[2], 0.046), *fr[1:]), 0.096, 0.018, GRIME, 0.0138)          # where forty years of hands have gone in
        dash(a, (people.add(fr[0], fr[2], 0.022), *fr[1:]), 0.070, 0.020, SMOCK3, 0.0138)
        for (y0, d0), (y1, d1) in (((1.330, 18), (1.250, 42)), ((1.330, -22), (1.240, -46)), ((1.180, -20), (1.100, -48)), ((1.110, 22), (1.045, 60)), ((0.930, -70), (1.000, -38))):
            drag(a, OLDCOAT, (y0, way(s, d0)), (y1, way(s, d1)), 0.030, 0.009, SMOCK if d0 > 0 else SMOCK2)
    for y, d, w, h, key in ((1.225, 60, 0.046, 0.030, SMOCK3), (1.085, 118, 0.060, 0.044, SMOCK3), (1.170, 122, 0.034, 0.050, SMOCK2), (0.905, 20, 0.050, 0.040, GRIME), (0.910, 150, 0.056, 0.034, GRIME), (1.050, -70, 0.070, 0.040, SMOCK3), (1.260, -104, 0.044, 0.056, SMOCK2),
                            (0.895, -96, 0.080, 0.030, GRIME), (1.330, 128, 0.030, 0.024, SMOCK3), (1.020, 64, 0.036, 0.028, GRIME)):
        dash(a, people.frame(OLDCOAT, y, d, 0.0035), w, h, key)                                # used to be white
    fr = people.frame(OLDCOAT, 1.300, way(-1, 52))                                             # buyer's token on a pin. The number is worn off, and he likes it that way
    coin(a, fr, 0.0215, 9, 0.0060, (0xA9843A, 'metal'))
    badge(a, fr, ((disc(0, 0, 0.0150, 9), 0.0078, BRASS),))


def treve_leg(a, s, lod):
    thigh = ([(s*KNEE, 0.470, 0.014, 0.0790, 0.0870, 0, 0.012), (s*(KNEE + 0.0005), 0.540, 0.014, 0.0870, 0.0950, 0.010, -0.020), (s*(HIP - 0.001), 0.640, 0.010, 0.0840, 0.0920, 0, 0.014), (s*HIP, 0.780, 0.004, 0.0870, 0.0980), (s*HIP, 0.915, 0.000, 0.0880, 0.1000)], 12)
    shin = ([(s*ANKLE, 0.336, -0.005, 0.0660, 0.0730), (s*ANKLE, 0.384, -0.004, 0.0810, 0.0890, 0, -0.020), (s*(KNEE - 0.002), 0.442, 0.003, 0.0760, 0.0840, 0.006, 0.016), (s*KNEE, 0.526, 0.012, 0.0780, 0.0850)], 12)
    boot = ([(s*ANKLE, 0.098, -0.002, 0.0510, 0.0590), (s*ANKLE, 0.150, -0.009, 0.0560, 0.0660, 0.003, 0.0), (s*ANKLE, 0.190, -0.009, 0.0550, 0.0640), (s*ANKLE, 0.262, -0.008, 0.0620, 0.0710), (s*ANKLE, 0.350, -0.006, 0.0690, 0.0770)], 12)
    tail = ((0.590, 0.176, 0.136, 0.128, 0.004), (0.583, 0.190, 0.150, 0.141, 0.004), (0.690, 0.189, 0.149, 0.140, 0.003), (0.810, 0.188, 0.146, 0.140, 0.002), (0.925, 0.187, 0.142, 0.141, 0.001))
    joint(a, 'thigh', s)
    if lod:
        half_coat(a, s, (tail[1], tail[3], tail[4]), 5, SMOCK, lambda i, k: SMOCK3 if i == 0 else SMOCK2, -0.002*s)
        people.stack(a, [thigh[0][i][:5] for i in (0, 2)], 6, MOLE)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (0, 1, 3)], 6, MOLE)
        people.stack(a, [boot[0][0][:5], (s*ANKLE, 0.356, -0.006, 0.0740, 0.0820)], 7, *WADER, top=True)
        people.stack(a, [(s*ANKLE, 0.328, -0.006, 0.0770, 0.0850), (s*ANKLE, 0.354, -0.006, 0.0785, 0.0865)], 7, *WADER3)
        return
    half_coat(a, s, tail, 8, SMOCK, lambda i, k: GRIME if i < 2 and (k*3 + i) % 5 == 1 else SMOCK3 if i < 2 else SMOCK2 if (i + k) % 3 == 0 else SMOCK, -0.002*s)
    skin(a, ringed(thigh[0][:4], 12), MOLE, pick=lambda i, k: MOLE2 if (i*5 + k*3) % 7 == 0 else MOLE)
    for (y0, d0), (y1, d1) in (((0.560, 50), (0.510, 112)), ((0.555, -56), (0.505, -112))):
        drag(a, thigh, (y0, way(s, d0)), (y1, way(s, d1)), 0.032, 0.011, MOLE)
    joint(a, 'shin', s)
    skin(a, ringed(shin[0], 12), MOLE, pick=lambda i, k: MOLE2 if (i*7 + k*5) % 9 == 0 else MOLE)
    drag(a, shin, (0.460, way(s, -64)), (0.408, way(s, -116)), 0.030, 0.011, MOLE)
    drag(a, shin, (0.428, way(s, 58)), (0.388, way(s, 118)), 0.030, 0.011, MOLE)
    skin(a, ringed(boot[0], 12), WADER, pick=lambda i, k: WADER2 if (i == 1 and k % 3 == 0) or (i == 3 and k in (2, 7)) else WADER)
    people.stack(a, [(s*ANKLE, 0.334, -0.006, 0.0700, 0.0780), (s*ANKLE, 0.332, -0.006, 0.0730, 0.0810), (s*ANKLE, 0.352, -0.006, 0.0745, 0.0825), (s*ANKLE, 0.356, -0.006, 0.0690, 0.0770)], 12, *WADER3)


def treve_arm(a, s, lod):
    """Right arm ends in the gauntlet. Its hand is the left hand exactly, in 'accent'; the flare above the wrist is 'door'."""
    gloved = s > 0
    up, low = sleeve(a, s, lod, 0.96, SMOCK, 0.930 if gloved else 0.892, 0.82 if gloved else 0.98)
    if lod:
        if gloved:
            people.stack(a, [(s*WRIST, 0.862, 0.030, 0.0330, 0.0368), (s*WRIST, 0.896, 0.028, 0.0350, 0.0390)], 6, *MARIGOLD, bottom=True)
            people.stack(a, [(s*WRIST, 0.894, 0.028, 0.0350, 0.0390), (s*(ELBOW + 0.008), 0.984, 0.017, 0.0540, 0.0590)], 6, *GAUNTLET)
        else:
            people.stack(a, [(s*WRIST, 0.868, 0.030, 0.0330, 0.0370), (s*WRIST, 0.900, 0.028, 0.0360, 0.0400)], 5, GANSEY, bottom=True)
            people.stack(a, [(s*WRIST, 0.888, 0.029, 0.0460, 0.0505), (s*(ELBOW + 0.009), 0.918, 0.025, 0.0470, 0.0520)], 5, SMOCK3)
        return hand(a, s, 1, MARIGOLD if gloved else 'skin', 0.0, 1.06)
    people.pad(a, low, [1.020, 1.098], way(s, -130), way(s, -50), 2, 0.004, SMOCK3)            # elbows on every rail in Penryn
    if gloved:
        flare = [(s*(WRIST - 0.0004), 0.9120, 0.0262, 0.0375, 0.0415), (s*(WRIST - 0.002), 0.9320, 0.0235, 0.0425, 0.0470), (s*(ELBOW + 0.008), 0.9700, 0.0185, 0.0505, 0.0555), (s*(ELBOW + 0.0075), 0.9880, 0.0165, 0.0545, 0.0600), (s*(ELBOW + 0.0075), 0.9935, 0.0160, 0.0530, 0.0585), (s*(ELBOW + 0.0075), 0.9900, 0.0165, 0.0475, 0.0525)]
        skin(a, ringed([(s*WRIST, 0.8580, 0.0300, 0.0325, 0.0362), (s*WRIST, 0.8760, 0.0295, 0.0335, 0.0374), (s*WRIST, 0.8960, 0.0280, 0.0345, 0.0384), (s*(WRIST - 0.0004), 0.9120, 0.0262, 0.0375, 0.0415)], 12), MARIGOLD, (True, False))   # normal wrist
        skin(a, ringed(flare, 12), GAUNTLET)
        for (y0, d0), (y1, d1) in (((0.925, 20), (0.968, 48)), ((0.930, 118), (0.972, 92)), ((0.926, -50), (0.965, -20))):
            drag(a, (flare[:4], 12), (y0, way(s, d0)), (y1, way(s, d1)), 0.012, 0.004, GAUNTLET)
    else:
        skin(a, ringed([(s*WRIST, 0.856, 0.030, 0.0320, 0.0360), (s*WRIST, 0.900, 0.028, 0.0375, 0.0415)], 12, 0.020), GANSEY, (True, False), lambda i, k: GANSEY2 if k % 2 else GANSEY)
        people.stack(a, [(s*WRIST, 0.899, 0.029, 0.0340, 0.0380), (s*WRIST, 0.884, 0.029, 0.0455, 0.0500), (s*(ELBOW + 0.010), 0.914, 0.0255, 0.0470, 0.0515)], 10, SMOCK3)
    hand(a, s, 0, MARIGOLD if gloved else 'skin', 0.14, 1.06)
    if not gloved:
        for z, x in ((0.0785, 0.0160), (0.0580, 0.0220), (0.0360, 0.0222), (0.0165, 0.0180)):
            dash(a, ((s*(WRIST + x + 0.0022), 0.8010, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0105, 0.0125, 'wall')


def treve_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 0.955, 0.012, -0.001)
    crown = [(0, 1.690, -0.012, 0.0880, 0.1010), (0, 1.720, -0.012, 0.0875, 0.1000), (0, 1.762, -0.015, 0.0825, 0.0945), (0, 1.790, -0.018, 0.0735, 0.0860, -0.006)]
    if lod:
        people.stack(a, [(0, 1.572, -0.038, 0.0760, 0.0780), (0, 1.690, -0.022, 0.0840, 0.0970)], 7, 'hair', bottom=True)
        people.stack(a, [(0, 1.688, -0.009, 0.0880, 0.1010), (0, 1.682, -0.008, 0.1300, 0.1450), (0, 1.692, -0.008, 0.1290, 0.1440), (0, 1.698, -0.010, 0.0880, 0.1010)], 10, FELT)
        people.stack(a, crown[:2], 10, RIBBON)
        people.stack(a, [c[:5] for c in crown[1:]], 10, FELT2, top=True)
        a.mesh([(0, 1.648, 0.082), (0, 1.584, 0.135), (-0.017, 1.576, 0.082), (0.017, 1.576, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        a.box((0, 1.5490, 0.0805), (0.052, 0.014, 0.012), 0x2A1214)
        a.box((-0.0130, 1.5520, 0.0850), (0.008, 0.007, 0.006), *GOLD)
        a.box((0.0790, 1.612, -0.004), (0.014, 0.050, 0.030), 'skin')
        a.box((-0.0800, 1.606, -0.008), (0.018, 0.034, 0.030), 'wall')
        people.stack(a, [(0, 1.479, 0.022, 0.0395, 0.0485), (0, 1.538, 0.0104, 0.0610, 0.0750)], 6, 0xA87B66)
        for s in (1, -1):
            a.box((s*0.027, 1.6535, 0.086), (0.034, 0.010, 0.012), 'hair')
            a.box((s*0.027, 1.6270, 0.0835), (0.018, 0.009, 0.010), 0x3A2A22)
            a.box((s*0.0755, 1.6440, 0.0260), (0.014, 0.044, 0.018), 'hair')
        for k in (0, 1):
            solid(a, [([(0.0900, 1.700 + 0.004*k, 0.012 - 0.030*k), (0.0890, 1.700, -0.010 - 0.030*k), (0.0960, 1.748, -0.016 - 0.030*k), (0.0970, 1.752, 0.008 - 0.030*k)], (0, 1.72, 0), None)], SLIPS[k])
        return
    people.stack(a, [(0, 1.560, -0.041, 0.0725, 0.0740), (0, 1.622, -0.033, 0.0810, 0.0870), (0, 1.690, -0.022, 0.0835, 0.0965)], 12, 'hair', bottom=True)
    for s in (1, -1):                                                                          # it was last cut for a funeral
        for i, (x, z, y, l) in enumerate(((0.0720, 0.038, 1.654, 0.022), (0.0740, 0.024, 1.638, 0.036), (0.0765, -0.030, 1.600, 0.030), (0.0700, -0.062, 1.580, 0.034))):
            tube(a, [(s*x, y + 0.020, z), (s*(x + 0.007), y, z - 0.004), (s*(x + 0.002), y - l, z - 0.010)], (0.0060, 0.0085, 0.0010), 4, 'trim' if i % 2 else 'hair', (False, False))      # either side of the ears, never over them
    people.face(a, True, False)
    a.box((0.0785, 1.612, -0.004), (0.015, 0.050, 0.030), 'skin')                               # a good ear
    tube(a, [(-0.0750, 1.5860, 0.0000), (-0.0820, 1.5960, -0.0060), (-0.0835, 1.6120, -0.0110), (-0.0790, 1.6240, -0.0100)], (0.0070, 0.0120, 0.0150, 0.0060), 6, 'skin')        # and the one a conger had
    tube(a, [(-0.0850, 1.6060, 0.0040), (-0.0900, 1.6140, -0.0060), (-0.0850, 1.6250, -0.0160)], (0.0045, 0.0070, 0.0035), 5, 'wall')
    # long nose, long chin, and stubble like a doormat
    a.mesh([(0, 1.652, 0.083), (0, 1.612, 0.110), (0, 1.578, 0.138), (-0.0185, 1.570, 0.083), (0.0185, 1.570, 0.083), (-0.0110, 1.612, 0.086), (0.0110, 1.612, 0.086)],
           [(0, 1, 6), (0, 5, 1), (1, 2, 6), (1, 5, 2), (2, 4, 6), (2, 5, 3), (2, 3, 4)], 0xC17A5C)
    people.stack(a, [(0, 1.4785, 0.022, 0.0385, 0.0470), (0, 1.5180, 0.0125, 0.0625, 0.0775), (0, 1.5420, 0.0085, 0.0680, 0.0835)], 8, 0xA87B66)
    a.box((0, 1.4980, 0.0840), (0.036, 0.024, 0.016), 0xA87B66)
    # the grin: dark, wide, uneven, with something in it that catches the light
    a.box((0.0010, 1.5510, 0.0835), (0.056, 0.0170, 0.0060), 0x2A1214)
    for x, y, w, h, key in ((0.0065, 1.5555, 0.0095, 0.0070, (0xD8CBA6, 'matte')), (-0.0135, 1.5550, 0.0090, 0.0080, GOLD), (0.0175, 1.5550, 0.0070, 0.0055, (0xC9B98E, 'matte')), (-0.0015, 1.5450, 0.0100, 0.0050, (0xCDBE95, 'matte'))):
        a.box((x, y, 0.0870), (w, h, 0.0030), *key)
    for s in (1, -1):
        a.beam((s*0.0270, 1.5540, 0.0840), (s*0.0330, 1.5640, 0.0800), 0.0060, 'stone', 'matte', depth=0.008)
        a.beam((s*0.0270, 1.5880, 0.0870), (s*0.0380, 1.5580, 0.0770), 0.0036, 'wall', 'matte', depth=0.008)
        tube(a, [(s*0.0110, 1.6540, 0.0870), (s*0.0270, 1.6620, 0.0890), (s*0.0450, 1.6555, 0.0700)], (0.0050, 0.0080, 0.0024), 5, 'trim' if s > 0 else 'hair', (True, False))
    # the hat. Everything in the band is something he has bought, sold, or is about to
    wavy = [[(x, y + 0.0060*sin(2*tau*(k + 0.5)/16 + 0.6)*(j in (1, 2)), z) for k, (x, y, z) in enumerate(loop)] for j, loop in enumerate(ringed([(0, 1.6900, -0.010, 0.0875, 0.1005), (0, 1.6850, -0.008, 0.1310, 0.1470, -0.012), (0, 1.6795, -0.008, 0.1320, 0.1480, -0.012), (0, 1.6840, -0.010, 0.0850, 0.0980)], 16))]
    skin(a, wavy, FELT, pick=lambda i, k: FELT3 if i == 1 or (i == 0 and k in (3, 4, 11)) else FELT2 if i == 2 else FELT)
    skin(a, ringed(crown[:2], 16), RIBBON)
    dent = [(x*0.60, 1.7950 - 0.0100*max(0.0, z + 0.02)/0.06, -0.018 + 0.86*(z + 0.018)) for x, y, z in ringed([crown[3]], 16)[0]]
    fold = [(x*0.20, 1.7800 - 0.0120*max(0.0, z + 0.02)/0.06, -0.018 + 0.62*(z + 0.018)) for x, y, z in ringed([crown[3]], 16)[0]]
    skin(a, ringed(crown[1:], 16) + [dent, fold], FELT, (False, True), lambda i, k: FELT2 if i > 2 or (k + i) % 6 == 0 else FELT3 if (2*k + i) % 11 == 0 else FELT)
    for i, (d, lean, h) in enumerate(((8, 0.006, 0.050), (24, -0.005, 0.042), (-14, 0.010, 0.046), (40, 0.004, 0.036))):
        c, q = (0.0900*cos(radians(d)), 1.700, -0.012 + 0.1030*sin(radians(d))), (-sin(radians(d)), 0.0, cos(radians(d)))
        up = people.unit((0.30*cos(radians(d)), 1.0, 0.30*sin(radians(d))))
        pts = [people.add(c, q, -0.0105), people.add(c, q, 0.0105), people.add(people.add(c, q, 0.0105 + lean), up, h), people.add(people.add(c, q, -0.0105 + lean), up, h)]
        solid(a, [(pts, (0, 1.70, -0.012), None)], SLIPS[i])
    tube(a, [(-0.0905, 1.7040, 0.0100), (-0.0960, 1.7280, 0.0060), (-0.0990, 1.7500, 0.0020)], (0.0042, 0.0042, 0.0008), 5, (0xD8702C, 'paint'), pick=lambda i, k: (0xDDBE93, 'matte') if i else (0xD8702C, 'paint'))      # a pencil stub, somebody else's


def treve(a, lod):
    a.asset('treve', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.148, 0.118), (0, 0.870, 0.0, 0.178, 0.138), (0, 0.965, 0.0, 0.172, 0.132)][::1 if lod == 0 else 2], (12, 6)[lod], MOLE, bottom=True)
    treve_torso(a, lod)
    treve_head(a, lod)
    for s in (-1, 1):
        treve_leg(a, s, lod)
        foot(a, s, lod, ((-0.096, 0.031, 0.120), (-0.072, 0.0455, 0.152), (-0.018, 0.0490, 0.160), (0.050, 0.0490, 0.134), (0.112, 0.0525, 0.102), (0.166, 0.0455, 0.084), (0.194, 0.0200, 0.062)),
             ((-0.104, 0.028), (-0.080, 0.0480), (0.040, 0.0535), (0.110, 0.0580), (0.172, 0.0500), (0.202, 0.0220)), WADER, WADER3, lambda i, k: WADER2 if (i == 4 and k in (2, 3, 4)) or (i == 0 and k in (2, 4)) else WADER)
        treve_arm(a, s, lod)


# ----------------------------------------------------------------------------
# nance. Holds the market door as if it had a brass handle and a carpet behind it
# ----------------------------------------------------------------------------
NANCE = {'skin': 0xEBC3A6, 'wall': 0xC79880, 'stone': 0xB0675F, 'hair': 0x2A2523, 'trim': 0x4F4845, 0x9C5548: 0xB0675F, 0x3A2A22: 0x55626B, 0xF4EFE2: 0xF1ECE2}
LINEN, LINEN2, LINEN3, SHIRT, TIE, TIE2, SPOT = 0xFBFBF8, 0xEAECEB, 0xD3D8DB, 0xDDE8F2, 0x24304E, 0x1A2338, 0xE9D9A8
WORSTED, WORSTED2, CHALK, PEARL, CHROME = 0x35383E, 0x2A2D32, 0x8C939E, (0xF2F0E8, 'paint'), (0xC7CDD0, 'metal')
POLISH, POLISH2, GALOSH, GALOSH2, GLOSS, GLOSS2, SILVER = (0x17181B, 'paint'), (0x3B3F47, 'paint'), (0x4B5257, 'rubber'), (0x383E42, 'rubber'), ('hair', 'paint'), ('trim', 'paint'), (0xB9BCBF, 'paint')
WHITES = ([(0, 0.858, 0.000, 0.188, 0.142), (0, 0.970, 0.003, 0.180, 0.135), (0, 1.100, 0.009, 0.180, 0.132), (0, 1.210, 0.013, 0.193, 0.134), (0, 1.325, 0.004, 0.206, 0.123), (0, 1.376, -0.003, 0.204, 0.109), (0, 1.412, -0.007, 0.186, 0.098),
           (0, 1.440, -0.009, 0.129, 0.087), (0, 1.458, -0.009, 0.088, 0.080)], 16)
LAPEL = ((1.118, 0.5, 3.0), (1.180, 6.0, 11.0), (1.250, 11.0, 17.0), (1.310, 15.0, 20.0), (1.350, 18.0, 25.0), (1.361, 18.6, 14.0), (1.422, 27.0, 10.0))        # height, degrees off the middle, degrees across


def collar(a, col, spread, drop, open_, tip, r=1.0):
    """Two leaves of a shirt collar lying over whatever is under it. tip is how far forward the points come."""
    people.stack(a, [(0, 1.440, -0.009, 0.075*r, 0.073*r), (0, 1.490, -0.006, 0.062*r, 0.062*r)], 10, col)
    for s in (1, -1):
        a.mesh([(s*open_, 1.452, 0.076*r), (s*0.071*r, 1.478, 0.020), (s*0.068*r, 1.430, 0.083*r), (s*spread, 1.392 - drop, tip)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], col)


def nance_torso(a, lod):
    joint(a, 'torso')
    rings, n = WHITES
    front = lambda y: people.on(WHITES, y, 90)[2]
    fr = people.frame(WHITES, 1.226, way(-1, 50))                                              # his top pocket, on his left
    P = lambda x, y, h: people.add(people.add(people.add(fr[0], fr[1], x), fr[2], y), fr[3], h)
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 6, 8)], 9, LINEN, top=True)
        neck(a, lod)
        people.pad(a, WHITES, [1.130, 1.280, 1.424], 77, 103, 1, 0.008, SHIRT)
        people.pad(a, WHITES, [1.150, 1.290, 1.404], 85.5, 94.5, 1, 0.013, TIE)
        people.slab(a, people.frame(WHITES, 1.418, 90, 0.010), 0.044, 0.034, 0.012, TIE, 'matte', 0.008)
        people.stack(a, [(0, 1.440, -0.009, 0.077, 0.075), (0, 1.486, -0.006, 0.064, 0.064)], 7, SHIRT)
        for s in (1, -1):
            flap(a, WHITES, [(y, (90 - s*k, 90 - s*(k + w))) for y, k, w in (LAPEL[0], LAPEL[2], LAPEL[4], LAPEL[6])], 0.012, LINEN2)
            solid(a, [(((s*0.013, 1.452, 0.080), (s*0.072, 1.430, 0.087), (s*0.056, 1.396, 0.114)), (0, 1.43, 0), None)], SHIRT)
            people.slab(a, people.frame(WHITES, 0.975, way(s, 40), 0.004), 0.112, 0.036, 0.008, LINEN3)
        for y in (1.082, 1.000, 0.918):
            for d in (78, 102):
                people.slab(a, people.frame(WHITES, y, d, 0.004), 0.018, 0.018, 0.006, 0xCDD2D3, 'paint', 0.005)
        people.pad(a, WHITES, [1.036, 1.078], -130, -50, 2, 0.008, LINEN3)
        people.slab(a, fr, 0.078, 0.086, 0.010, LINEN3)
        people.slab(a, (P(0, 0.040, 0.0), *fr[1:]), 0.030, 0.030, 0.020, *CHROME, 0.007)
        a.beam(P(0.000, 0.026, 0.015), P(0.006, -0.044, 0.016), 0.007, 0x2B3138)
        a.beam(P(0.006, -0.044, 0.016), P(0.006, -0.102, 0.015), 0.009, 0x1F7A4D, 'paint')
        return
    people.stack(a, rings, 16, LINEN, top=True)
    neck(a, lod, 0.96)
    people.pad(a, WHITES, [1.122, 1.200, 1.280, 1.350, 1.424], 71, 109, 4, 0.003, SHIRT)
    for s in (1, -1):                                                                          # waistcoat, chalk stripe, his father's
        flap(a, WHITES, [(1.120, [90 - s*k for k in (0, 10, 20)]), (1.186, [90 - s*k for k in (0, 11, 21)]), (1.262, [90 - s*k for k in (10.5, 16, 21)])], 0.0062, WORSTED)
        for k in (5, 10):
            dash(a, people.frame(WHITES, 1.156, 90 - s*k, 0.0080), 0.0018, 0.056, CHALK)
    for y in (1.138, 1.170):
        people.slab(a, people.frame(WHITES, y, 90), 0.011, 0.011, 0.0100, WORSTED2, 'paint', 0.003)
    # the tie. A full Windsor, dead level, one dimple in the middle, and a small silver fish to hold it down
    blade = ((1.398, 0.0118, 0.0105, 0.0062), (1.374, 0.0165, 0.0115, 0.0050), (1.318, 0.0205, 0.0110, 0.0016), (1.250, 0.0228, 0.0100, 0.0), (1.178, 0.0240, 0.0042, 0.0))
    knot = ((1.446, 0.0185, 0.0060), (1.432, 0.0235, 0.0165), (1.411, 0.0195, 0.0190), (1.392, 0.0128, 0.0140), (1.388, 0.0110, 0.0060))
    down = [[(x*w, y, front(y) + h) for x, h in ((-1.0, 0.0032), (-0.42, hc), (0.0, hc - dip), (0.42, hc), (1.0, 0.0032))] for y, w, hc, dip in blade]
    tied = [[(x*w, y, front(y) + 0.0030 + h*f) for x, f in ((-1.0, 0.0), (-0.55, 0.92), (0.0, 1.0), (0.55, 0.92), (1.0, 0.0))] for y, w, h in knot]
    for lines, dark in ((down, lambda i, k: TIE2 if i < 2 and k in (1, 2) else None), (tied, lambda i, k: TIE2 if i == 3 else None)):
        solid(a, [(tri, (0, p[k][1], 0), dark(i, k)) for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(4) for tri in proud([p[k], p[k + 1], q[k + 1], q[k]], (0, p[k][1], 0))], TIE)
    high = lambda y: front(y) + (table([(r[0], r[2]) for r in blade[::-1]], y) if y < 1.390 else 0.0208)
    spots = [(x, y) for y, xs in ((1.282, (-0.0062, 0.0062)), (1.268, (0.0,)), (1.254, (-0.0070, 0.0070)), (1.240, (0.0,)), (1.226, (-0.0074, 0.0074)), (1.212, (0.0,)), (1.424, (0.0,)), (1.412, (-0.0060, 0.0060))) for x in xs]
    solid(a, [([(x + u, y + v, high(y) + 0.0016) for u, v in ((-0.0023, 0.0), (0.0, -0.0023), (0.0023, 0.0), (0.0, 0.0023))], (0, y, 0), None) for x, y in spots], SPOT)
    solid(a, [([(x, y, high(y) + 0.0030) for x, y in part], (0, 1.30, 0), None) for part in sprat(0.032, 0.0, 0.0, 1.302)], CHROME)
    collar(a, SHIRT, 0.057, -0.004, 0.0125, 0.1100, 1.03)
    # the coat: double-breasted, spotless, and pressed by him
    for s in (1, -1):
        flap(a, WHITES, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in LAPEL], 0.0105, LINEN2)
        pin = people.frame(WHITES, 1.322, 90 - s*27, 0.0105)
        badge(a, pin, [(part, 0.0018 + 0.0014*j, GOLD) for j, t in enumerate((0.95, pi - 0.95)) for part in sprat(0.026, t)])                                                # crossed sprats, where a hotel would have keys
        people.slab(a, people.frame(WHITES, 0.975, way(s, 40)), 0.112, 0.036, 0.0080, LINEN2, 'matte', 0.003)
        for (y0, d0), (y1, d1) in (((1.330, -22), (1.240, -46)), ((1.180, -20), (1.100, -48))):
            people.crease(a, WHITES, (y0, way(s, d0)), (y1, way(s, d1)), 0.026, 0.007, LINEN)
    flap(a, WHITES, [(0.862, (70.5, 74.0)), (0.970, (70.5, 74.0)), (1.092, (71.0, 75.0)), (1.119, (84.0, 89.5))], 0.0045, LINEN3)                              # left side over right
    for y in (1.082, 1.000, 0.918):
        for d in (78, 102):
            coin(a, people.frame(WHITES, y, d), 0.0098, 6, 0.0058, PEARL)
    people.pad(a, WHITES, [1.038, 1.076], -128, -52, 4, 0.006, LINEN2)
    for d in (-121, -59):
        coin(a, people.frame(WHITES, 1.057, d), 0.0090, 6, 0.0100, PEARL)
    # the pocket, the reel, the curly cord, and the pencil he is about to go and look for
    people.slab(a, fr, 0.076, 0.084, 0.0050, LINEN2)
    people.slab(a, (P(0, 0.038, 0.0), *fr[1:]), 0.080, 0.016, 0.0085, LINEN3)
    reel = (P(0, 0.040, 0.0), *fr[1:])
    coin(a, reel, 0.0165, 10, 0.0200, CHROME)
    badge(a, reel, ((disc(0, 0, 0.0095, 8), 0.0216, (TIE, 'paint')),))
    spring(a, [P(0.0, 0.026, 0.0150), P(0.0055, -0.043, 0.0170)], (0.0030, 0.0066), 5, 0.0013, (0x2B3138, 'paint'), 5)
    tube(a, [P(0.0060, -0.043, 0.0170), P(0.0100, -0.062, 0.0180), P(0.0100, -0.084, 0.0172), P(0.0062, -0.098, 0.0160), P(0.0042, -0.104, 0.0155)], (0.0042, 0.0044, 0.0044, 0.0016, 0.0004), 6, (0x1F7A4D, 'paint'),
         pick=lambda i, k: BRASS if i == 0 else ((0x1F7A4D, 'paint') if k % 2 else (0x2E9562, 'paint')) if i == 1 else (0xDDBE93, 'matte') if i == 2 else (0x26292D, 'matte'))


def nance_leg(a, s, lod):
    skirt = ((0.470, 0.169, 0.128, 0.125, 0.008), (0.462, 0.181, 0.140, 0.137, 0.008), (0.600, 0.182, 0.139, 0.137, 0.005), (0.770, 0.182, 0.137, 0.137, 0.002), (0.925, 0.180, 0.134, 0.136, 0.001))
    shin = ([(s*ANKLE, 0.092, 0.004, 0.0590, 0.0720, 0.004), (s*ANKLE, 0.150, -0.002, 0.0575, 0.0680, 0.0, 0.012), (s*ANKLE, 0.320, -0.004, 0.0610, 0.0690), (s*(KNEE - 0.001), 0.440, 0.004, 0.0655, 0.0730), (s*KNEE, 0.526, 0.012, 0.0690, 0.0760)], 10)
    joint(a, 'thigh', s)
    half_coat(a, s, skirt if lod == 0 else (skirt[1], skirt[3], skirt[4]), (8, 5)[lod], LINEN, lambda i, k: LINEN3 if i == 0 and lod == 0 else LINEN2 if k in (0, (7, 4)[lod]) else None, -0.002*s)
    people.stack(a, [(s*KNEE, 0.470, 0.014, 0.0690, 0.0760), (s*HIP, 0.800, 0.004, 0.0840, 0.0950)], (8, 5)[lod], WORSTED)
    joint(a, 'shin', s)
    if lod:
        people.stack(a, [shin[0][i][:5] for i in (0, 2, 4)], 6, WORSTED)
        return
    skin(a, ringed(shin[0], 10), WORSTED)
    people.pad(a, shin, [0.112, 0.300, 0.470], 88, 92, 1, 0.0035, WORSTED2)                    # you could cut fish with it
    drag(a, shin, (0.176, way(s, 36)), (0.140, way(s, 100)), 0.026, 0.008, WORSTED)
    drag(a, shin, (0.172, way(s, -40)), (0.142, way(s, -108)), 0.026, 0.008, WORSTED)


def nance_arm(a, s, lod):
    up, low = sleeve(a, s, lod, 0.93, LINEN, 0.892, 0.97)
    cuff = ([(s*WRIST, 0.862, 0.030, 0.0372, 0.0412), (s*WRIST, 0.900, 0.028, 0.0385, 0.0425)], 10)
    people.stack(a, cuff[0], (10, 5)[lod], SHIRT, bottom=True)
    hand(a, s, lod, 'skin', 0.08, 1.30, 1.14)
    if lod:
        return
    people.stack(a, [(s*WRIST, 0.899, 0.029, 0.0372, 0.0412), (s*WRIST, 0.891, 0.029, 0.0407, 0.0448)], 10, LINEN3)
    people.slab(a, people.frame(cuff, 0.879, way(s, 0)), 0.013, 0.013, 0.0055, *CHROME, 0.004)
    for y in (0.912, 0.932):
        people.slab(a, people.frame(low, y, way(s, -40)), 0.012, 0.012, 0.0055, *PEARL, 0.004)
    for z, x in ((0.0867, 0.0195), (0.0600, 0.0280), (0.0327, 0.0283), (0.0074, 0.0222)):
        dash(a, ((s*(WRIST + x + 0.0018), 0.7920, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0125, 0.0140, 'wall')


def nance_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 0.955, 0.005, -0.002)
    cap = [(0, 1.668, -0.023, 0.0815, 0.0955), (0, 1.706, -0.016, 0.0800, 0.0980), (0, 1.737, -0.013, 0.0680, 0.0850), (0, 1.753, -0.012, 0.0440, 0.0570), (0, 1.758, -0.012, 0.0180, 0.0240)]
    crown = [(1.6870, 0.0769)] + [(y, z + 0.981*rz + 0.0014) for _, y, z, _, rz in cap[1:]] + [(1.7595, -0.012), (1.7575, -0.050)]                                       # where the parting runs

    def over(y, z):
        """Half width of the combed hair at height y and depth z."""
        cz, rx, rz = (table([(r[1], r[j]) for r in cap], y) for j in (2, 3, 4))
        return rx*sqrt(max(0.02, 1 - ((z - cz)/rz)**2))
    if lod:
        people.stack(a, [(0, 1.585, -0.036, 0.0765, 0.0790), (0, 1.668, -0.023, 0.0815, 0.0955), (0, 1.728, -0.014, 0.0740, 0.0920), (0, 1.757, -0.012, 0.0340, 0.0440)], 8, *GLOSS, top=True, bottom=True)
        solid(a, [([(-0.002, 1.708, 0.0820), (0.002, 1.708, 0.0820), (0.002, 1.732, 0.0790), (-0.002, 1.732, 0.0790)], (0, 1.70, 0), None), ([(-0.002, 1.732, 0.0790), (0.002, 1.732, 0.0790), (0.002, 1.7605, 0.0300), (-0.002, 1.7605, 0.0300)], (0, 1.70, 0), None)], 'skin')
        a.mesh([(0, 1.648, 0.082), (0, 1.586, 0.128), (-0.015, 1.578, 0.082), (0.015, 1.578, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        a.box((0, 1.5510, 0.0810), (0.034, 0.008, 0.012), 0x9C5548)
        a.box((0, 1.5060, 0.0780), (0.032, 0.020, 0.014), 'skin')
        for s in (1, -1):
            a.beam((s*0.002, 1.5685, 0.0870), (s*0.036, 1.5720, 0.0800), 0.0060, *GLOSS)
            a.box((s*0.027, 1.6260, 0.0835), (0.018, 0.008, 0.010), 0x3A2A22)
            a.box((s*0.028, 1.6620, 0.0850), (0.032, 0.006, 0.012), 'hair')
            a.box((s*0.0780, 1.612, -0.004), (0.014, 0.046, 0.028), 'skin')
            a.box((s*0.0765, 1.650, 0.0200), (0.012, 0.040, 0.030), *SILVER)
            a.box((s*0.050, 1.598, 0.0620), (0.028, 0.018, 0.028), 'skin')
        return
    # hair: brilliantine, a parting ruled down the exact middle, three finger waves a side, silver over the ears
    people.stack(a, [(0, 1.575, -0.038, 0.0740, 0.0775), (0, 1.620, -0.031, 0.0795, 0.0880), (0, 1.672, -0.024, 0.0815, 0.0955)], 12, *GLOSS, bottom=True)
    skin(a, ringed(cap, 16), GLOSS, (False, True))
    solid(a, [([(-0.0018, y0, z0), (0.0018, y0, z0), (0.0018, y1, z1), (-0.0018, y1, z1)], (0, 1.70, -0.02), None) for (y0, z0), (y1, z1) in zip(crown, crown[1:])], 0xDDB095)
    for s in (1, -1):
        for y in (1.741, 1.720, 1.698):
            tube(a, [(s*over(y + w, z), y + w, z) for z, w in ((0.060, -0.004), (0.036, 0.004), (0.008, -0.002), (-0.022, 0.004), (-0.050, -0.002))], (0.0026, 0.0060, 0.0064, 0.0060, 0.0026), 4, GLOSS2, (True, True), 0.75)
        for i in range(2):
            tube(a, [(s*0.0725, 1.6840, 0.0300 - 0.022*i), (s*0.0765, 1.6600, 0.0240 - 0.022*i), (s*0.0745, 1.6340 - 0.006*i, 0.0240 - 0.020*i)], (0.0050, 0.0072, 0.0028), 4, SILVER, (False, False), 0.8)
        # moustache: two strokes and a quarter-turn of wax at each end
        tube(a, [(s*0.0026, 1.5715, 0.0890), (s*0.0170, 1.5690, 0.0890), (s*0.0310, 1.5695, 0.0830), (s*0.0385, 1.5790, 0.0795)], (0.0026, 0.0036, 0.0026, 0.0005), 5, GLOSS, (True, False))
        tube(a, [(s*0.0115, 1.6590, 0.0835), (s*0.0275, 1.6680 + 0.0020*(s > 0), 0.0815), (s*0.0430, 1.6600, 0.0660)], (0.0030, 0.0040, 0.0008), 4, 'hair', (True, False))      # eyebrows up, as if you had asked for a cheaper room
        a.box((s*0.0780, 1.612, -0.004), (0.014, 0.046, 0.028), 'skin')
        a.box((s*0.0500, 1.599, 0.0620), (0.028, 0.016, 0.028), 0xEDB9A2)
        a.box((s*0.0180, 1.5545, 0.0795), (0.0070, 0.0060, 0.0100), 0x9C5548)
    gaze(a, 0.0040)
    nose(a, 0.0142, 1.584, 0.129)
    a.box((0, 1.5515, 0.0805), (0.032, 0.0078, 0.0120), 0x9C5548)
    a.box((0, 1.5050, 0.0790), (0.030, 0.0190, 0.0130), 'skin')


def nance(a, lod):
    a.asset('nance', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.146, 0.114), (0, 0.870, 0.0, 0.172, 0.130), (0, 0.965, 0.0, 0.168, 0.126)][::1 if lod == 0 else 2], (12, 6)[lod], WORSTED, bottom=True)
    nance_torso(a, lod)
    nance_head(a, lod)
    for s in (-1, 1):
        nance_leg(a, s, lod)
        foot(a, s, lod, ((-0.094, 0.030, 0.090), (-0.070, 0.0430, 0.104), (-0.016, 0.0460, 0.112), (0.052, 0.0460, 0.100), (0.112, 0.0490, 0.078), (0.164, 0.0420, 0.066), (0.190, 0.0190, 0.050)),
             ((-0.102, 0.027), (-0.078, 0.0450), (0.040, 0.0500), (0.110, 0.0540), (0.170, 0.0465), (0.198, 0.0205)), POLISH, GALOSH2, lambda i, k: GALOSH if k in (0, 6) else POLISH2 if i == 4 and k in (2, 3) else POLISH, low=GALOSH)
        nance_arm(a, s, lod)


# ----------------------------------------------------------------------------
# jory. Nineteen, and reads out hake like the 7.42 to Truro, calling at all the usual fish
# ----------------------------------------------------------------------------
JORY = {'skin': 0xB07A54, 'wall': 0x875638, 'stone': 0x8C4F44, 'hair': 0x231A17, 'trim': 0x3F2D25, 0x9C5548: 0x8C4F44, 0x3A2A22: 0x2C1D17, 0xF4EFE2: 0xEDE6DA}
PITCH, PITCH2, PITCH3, MINT, MINT2, MARLED, MARLED2 = 0x23272A, 0x31373C, 0x181B1D, 0x8FE0C4, 0x6FCBAE, 0x8E9398, 0x7E8388
CANS, CANS2, FOAM, CANDY, CANVAS, CANVAS2, CREPE, CREPE2 = (0x2A2F33, 'paint'), (0x4A5257, 'paint'), (0x15181A, 'matte'), (0x8FE0C4, 'paint'), (0xE9EDEA, 'matte'), (0xC9D0CC, 'matte'), (0x8FE0C4, 'rubber'), (0x6FCBAE, 'rubber')
HOODIE = ([(0, 0.860, 0.000, 0.184, 0.138), (0, 0.888, 0.001, 0.183, 0.138), (0, 0.912, 0.002, 0.200, 0.154, 0, 0.010), (0, 0.990, 0.005, 0.198, 0.151, 0, -0.008), (0, 1.080, 0.009, 0.191, 0.144), (0, 1.190, 0.012, 0.193, 0.139), (0, 1.325, 0.004, 0.204, 0.124),
           (0, 1.376, -0.003, 0.202, 0.110), (0, 1.412, -0.007, 0.184, 0.098), (0, 1.440, -0.009, 0.130, 0.088), (0, 1.458, -0.009, 0.090, 0.082)], 16)
HOODUP = ((0.066, 0.0880, 0.1250, 0.195, 0.016), (0.040, 0.0985, 0.1420, 0.198, 0.012), (-0.010, 0.1060, 0.1500, 0.200, 0.006), (-0.065, 0.1040, 0.1460, 0.200, 0.000), (-0.112, 0.0840, 0.1200, 0.195, -0.004), (-0.140, 0.0480, 0.0740, 0.170, -0.006))
JERSEY = ((0.0665, 0.0815, 0.1185, 0.193, 0.016), (0.030, 0.0900, 0.1330, 0.196, 0.012), (-0.030, 0.0960, 0.1400, 0.198, 0.004))


def slipway(k=1.0):
    """The youth club's mark, k times life size: a ramp, a ball about to go down it, and the sea. As (outline, lift, finish)."""
    out = [(disc(0, 0, 0.0500, 16), 0.0030, MINT), (disc(0, 0, 0.0440, 16), 0.0048, PITCH3), (((-0.0380, 0.0200), (-0.0415, -0.0040), (0.0140, -0.0140), (0.0180, -0.0080)), 0.0066, MINT), (disc(-0.0062, 0.0138, 0.0085, 8), 0.0066, CANVAS)]
    for y, reach in ((-0.0225, 3), (-0.0325, 2)):
        pts = [(0.0100*i, y + (0.0028 if i % 2 else -0.0028)) for i in range(-reach, reach + 1)]
        out += [(((x0, y0 - 0.0018), (x1, y1 - 0.0018), (x1, y1 + 0.0018), (x0, y0 + 0.0018)), 0.0066, MINT2) for (x0, y0), (x1, y1) in zip(pts, pts[1:])]
    return [([(k*x, k*y) for x, y in pts], h, key) for pts, h, key in out]


def arc(z, w, up, down, dz, m, lo=-52.0, cy=1.625):
    """An arch over the head from one side of the neck to the other: half width, rise and drop about cy, and how far the top leans forward."""
    turn = [radians(lo + (180 - 2*lo)*k/m) for k in range(m + 1)]
    return [(w*cos(t), cy + (up if sin(t) > 0 else down)*sin(t), z + dz*sin(t)) for t in turn]


def hood(a, rows, lining, m, apex):
    """Hood with a head in it, black outside and mint inside. rows run from the face back, lining from the hem in."""
    S, E = [arc(*r, m) for r in rows], [arc(*r, m) for r in lining]
    faces, front = [], (0.0, 1.60, -1.0)
    for i, (p, q) in enumerate(zip(S, S[1:])):
        c = (0.0, 1.600, (p[0][2] + q[0][2])/2)
        faces += [(tri, c, PITCH2 if (i + 2*k) % 7 == 0 else None) for k in range(m) for tri in proud([p[k], p[k + 1], q[k + 1], q[k]], c)]
        if i >= len(S) - 3:
            faces.append(([p[0], p[m], q[m], q[0]], c, None))
    faces += [((S[-1][k], S[-1][(k + 1) % (m + 1)], apex), (0.0, 1.600, apex[2] + 0.10), None) for k in range(m + 1)]
    faces += [(tri, front, PITCH2) for k in range(m) for tri in proud([S[0][k], S[0][k + 1], E[0][k + 1], E[0][k]], front)]
    for i, (p, q) in enumerate(zip(E, E[1:])):
        for k in range(m):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            mid = centre(quad)
            axis = (0.0, 1.600, mid[2])
            faces += [(tri, people.add(mid, people.sub(mid, axis)), MINT if i == 0 else MINT2) for tri in proud(quad, axis)]
    solid(a, faces, PITCH)


def bend(p, n):
    """n steps along a curve pulled about by four points."""
    return [tuple(sum(c*q[j] for c, q in zip(((1 - t)**3, 3*t*(1 - t)**2, 3*t*t*(1 - t), t**3), p)) for j in range(3)) for t in (i/n for i in range(n + 1))]


def cans(a, x, top, n, m, path, per):
    """Headphones worn over the hood, x from the middle to each cushion, and a microphone on a bendy stalk from his left ear."""
    y, z = 1.612, -0.004
    line = [((x + 0.0135)*cos(t), y + 0.012 + (top - y - 0.012)*sin(t), z) for t in (radians(10 + 160*k/m) for k in range(m + 1))]
    tube(a, line, 0.0150, 4, CANS, (False, False), 0.36, side=(0, 0, 1), pick=lambda i, k: CANDY if m//2 - 2 <= i < m - m//2 + 2 else CANS)
    for s in (1, -1):
        P = lambda d: (s*(x + d), y, z)
        tube(a, [P(0.0), P(0.0160)], (0.0360, 0.0390), n, MINT, (False, True))
        tube(a, [P(0.0140), P(0.0280), P(0.0350)], (0.0345, 0.0345, 0.0265), n, CANS, (False, True))
        badge(a, (P(0.0350), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), ((disc(0, 0, 0.0140, 8), 0.0014, CANDY),))
    tube(a, bend(path, per), [0.0038 if i % 2 else 0.0028 for i in range(per + 1)], 4, CANS, pick=lambda i, k: CANS2 if i % 2 else CANS)
    e = path[3]
    tube(a, [people.add(e, (d, 0.0, -0.06*d)) for d in (-0.003, 0.004, 0.018, 0.025)], (0.0045, 0.0098, 0.0098, 0.0045), 6, FOAM)


def jory_torso(a, lod):
    joint(a, 'torso')
    rings, n = HOODIE
    if lod:
        people.stack(a, [rings[i][:5] for i in (0, 2, 4, 6, 8, 10)], 10, PITCH, top=True)
        neck(a, lod)
        people.stack(a, [(0, 1.434, -0.010, 0.104, 0.098), (0, 1.476, -0.010, 0.105, 0.099), (0, 1.482, -0.008, 0.082, 0.078)], 9, PITCH2)
        people.pad(a, HOODIE, [0.930, 1.048], 62, 118, 2, 0.012, PITCH2)
        badge(a, people.frame(HOODIE, 1.236, 90, 0.008), ((disc(0, 0, 0.052, 9), 0.0, MINT), (disc(0, 0, 0.043, 9), 0.0030, PITCH3), (((-0.036, 0.020), (-0.040, -0.004), (0.018, -0.018), (0.022, -0.010)), 0.0060, MINT), (disc(-0.004, 0.015, 0.009, 5), 0.0060, CANVAS)))
        for s in (1, -1):
            tube(a, [people.frame(HOODIE, y, 90 - s*14, 0.010)[0] for y in (1.425, 1.312)], 0.0045, 3, MINT, (False, True))
        return
    skin(a, ringed(rings, 16), PITCH, (False, True), lambda i, k: (PITCH3 if k % 2 else PITCH2) if i == 0 else PITCH2 if (i*3 + k*2) % 11 == 0 else PITCH)
    neck(a, lod)
    people.stack(a, [(0, 1.432, -0.010, 0.102, 0.096), (0, 1.462, -0.010, 0.107, 0.101), (0, 1.486, -0.008, 0.097, 0.092), (0, 1.478, -0.008, 0.082, 0.078)], 14, PITCH2)            # what the hood is sewn to
    decal(a, HOODIE, 1.236, slipway(), (-0.060, -0.038, 0.038, 0.060))
    # kangaroo pocket, and a folded timetable, because he does know what he sounds like
    leaf = people.frame(HOODIE, 1.040, 57)
    turn = lambda pts: [(x*cos(0.35) + y*sin(0.35), y*cos(0.35) - x*sin(0.35)) for x, y in pts]
    badge(a, leaf, [(turn(((-0.021, -0.045), (0.021, -0.045), (0.021, 0.036), (-0.021, 0.036))), 0.0060, 0xF0EDE2)] + [(turn(((-0.015, y), (w, y), (w, y + 0.0024), (-0.015, y + 0.0024))), 0.0076, c) for y, w, c in ((0.0250, 0.015, 0x2C6E8E), (0.0180, 0.006, 0x8B9296), (0.0120, 0.012, 0x8B9296), (0.0060, 0.009, 0x8B9296))])
    flap(a, HOODIE, [(0.926, (52, 77, 103, 128)), (0.990, (53, 77, 103, 127)), (1.052, (68, 82, 98, 112))], 0.0090, PITCH2)
    for s in (1, -1):
        tube(a, [people.frame(HOODIE, 0.992, 90 - s*36.5, 0.0100)[0], people.frame(HOODIE, 1.051, 90 - s*22, 0.0100)[0]], 0.0034, 4, MINT)
        end = 1.318 if s > 0 else 1.300                                                        # one end of the cord is always longer
        cord = [people.frame(HOODIE, y, 90 - s*d, h)[0] for y, d, h in ((1.436, 14, 0.010), (1.395, 15, 0.007), (1.350, 14, 0.005), (end, 13.5, 0.006))]
        tube(a, cord, 0.0030, 4, MINT, (False, False))
        tube(a, [cord[3], people.add(cord[3], people.unit(people.sub(cord[3], cord[2])), 0.016)], 0.0042, 5, CANS)
        for (y0, d0), (y1, d1) in (((1.330, 18), (1.250, 42)), ((1.330, -22), (1.240, -46)), ((1.180, -20), (1.100, -48)), ((1.100, 14), (1.020, 30))):
            people.crease(a, HOODIE, (y0, way(s, d0)), (y1, way(s, d1)), 0.032, 0.011, PITCH2 if d0 > 0 else PITCH)


def jory_leg(a, s, lod):
    thigh = ([(s*KNEE, 0.470, 0.014, 0.0720, 0.0790, 0, 0.010), (s*(KNEE + 0.0005), 0.540, 0.014, 0.0790, 0.0870, 0.010, -0.020), (s*(HIP - 0.001), 0.640, 0.009, 0.0820, 0.0900, 0, 0.014), (s*HIP, 0.780, 0.004, 0.0880, 0.0985), (s*HIP, 0.915, 0.000, 0.0900, 0.1040)], 12)
    shin = ([(s*ANKLE, 0.128, -0.006, 0.0510, 0.0560), (s*ANKLE, 0.160, -0.008, 0.0620, 0.0670, 0, -0.024), (s*ANKLE, 0.215, -0.007, 0.0610, 0.0680, 0.006, 0.020), (s*ANKLE, 0.330, -0.005, 0.0650, 0.0735, 0, -0.010), (s*(KNEE - 0.002), 0.440, 0.003, 0.0690, 0.0770, 0, 0.012), (s*KNEE, 0.526, 0.012, 0.0715, 0.0790)], 12)
    joint(a, 'thigh', s)
    if lod:
        people.stack(a, [thigh[0][i][:5] for i in (0, 2, 4)], 6, MARLED)
        people.pad(a, thigh, [0.480, 0.900], way(s, -6), way(s, 6), 1, 0.012, MINT)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (0, 1, 5)], 6, MARLED)
        people.pad(a, shin, [0.160, 0.510], way(s, -7), way(s, 7), 1, 0.010, MINT)
        people.stack(a, [(s*ANKLE, 0.080, -0.006, 0.0440, 0.0500), (s*ANKLE, 0.134, -0.006, 0.0520, 0.0570)], 6, CANVAS2[0])
        return
    marl = lambda i, k: MARLED2 if (i*5 + k*3) % 7 == 0 else 0x9BA0A4 if (i*4 + k*7) % 13 == 5 else MARLED
    skin(a, ringed(thigh[0], 12), MARLED, pick=marl)
    people.pad(a, thigh, [0.484, 0.600, 0.760, 0.900], way(s, -5), way(s, 5), 1, 0.0050, MINT)
    for (y0, d0), (y1, d1) in (((0.880, 112), (0.800, 60)), ((0.720, 40), (0.660, 92)), ((0.700, -60), (0.640, -112)), ((0.560, 50), (0.512, 112))):
        people.crease(a, thigh, (y0, way(s, d0)), (y1, way(s, d1)), 0.032, 0.011, MARLED)
    joint(a, 'shin', s)
    skin(a, ringed(shin[0], 12), MARLED, pick=marl)
    people.pad(a, shin, [0.166, 0.330, 0.500], way(s, -6), way(s, 6), 1, 0.0050, MINT)
    for (y0, d0), (y1, d1) in (((0.452, -64), (0.400, -116)), ((0.262, 58), (0.214, 118))):
        people.crease(a, shin, (y0, way(s, d0)), (y1, way(s, d1)), 0.030, 0.010, MARLED)
    skin(a, ringed([(s*ANKLE, 0.104, -0.006, 0.0445, 0.0500), (s*ANKLE, 0.137, -0.006, 0.0505, 0.0555)], 12, 0.022), MARLED2, pick=lambda i, k: MARLED2 if k % 2 else 0x6C7176)
    people.stack(a, [(s*ANKLE, 0.070, -0.006, 0.0405, 0.0460), (s*ANKLE, 0.112, -0.006, 0.0415, 0.0470)], 10, *CANVAS)


def jory_shoe(a, s, lod):
    """The cleanest things he owns. Made to be seen from underneath, on a desk."""
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.080, 0.046), (0.104, 0.080, 0.284), *CANVAS)
        a.box((cx, 0.023, 0.048), (0.118, 0.046, 0.314), *CREPE)
        a.box((cx, 0.150, 0.072), (0.060, 0.096, 0.020), MINT)
        a.box((cx, 0.068, 0.020), (0.108, 0.040, 0.090), PITCH2)
        return
    rows = ((-0.098, 0.034, 0.108), (-0.074, 0.0480, 0.124), (-0.022, 0.0500, 0.130), (0.036, 0.0505, 0.124), (0.092, 0.0555, 0.102), (0.148, 0.0545, 0.086), (0.186, 0.0425, 0.074), (0.202, 0.0240, 0.058))
    loops = [[(cx + i*w, 0.036 + j*(top - 0.036), z) for i, j in ((0.96, 0.0), (1.0, 0.40), (0.84, 0.78), (0.38, 1.0), (-0.38, 1.0), (-0.84, 0.78), (-1.0, 0.40), (-0.96, 0.0))] for z, w, top in rows]
    skin(a, loops, CANVAS, (True, True), lambda i, k: MINT if i == 0 else PITCH2 if i in (2, 3) and k in (0, 1, 5, 6) else CANVAS2 if i > 4 and k in (0, 6) else CANVAS)
    plan = ((-0.112, 0.032), (-0.090, 0.0520), (-0.012, 0.0535), (0.078, 0.0610), (0.150, 0.0605), (0.192, 0.0465), (0.214, 0.0240))
    edge = [(cx + w, z) for z, w in plan] + [(cx - w, z) for z, w in reversed(plan)]
    skin(a, [[(x, y + 0.010*max(0.0, (z - 0.11)/0.09)**2, z) for x, z in edge] for y in (0.0016, 0.024, 0.046)], CREPE, (True, True), lambda i, k: CREPE if i else CREPE2)
    tread = [([(cx + q*x, 0.0002, z + dz) for x, dz in ((0.0, 0.014), (0.040, 0.0), (0.040, 0.010), (0.0, 0.024))], (cx, 0.02, z), None) for z in (-0.086, -0.056, -0.026, 0.030, 0.062, 0.094) for q in (1, -1)]
    solid(a, tread, (0x23272A, 'rubber'))
    if s < 0:                                                                                  # and what he has trodden in
        solid(a, [([(cx + 0.012 + x, 0.0016, 0.146 + z) for x, z in disc(0, 0, 0.0120, 7, 0.8)], (cx, 0.02, 0.146), None)], (0xE98FA8, 'rubber'))
    tongue = [(cx, 0.104, 0.068), (cx, 0.146, 0.076), (cx, 0.190, 0.083), (cx, 0.217, 0.101)]
    tube(a, tongue, (0.0300, 0.0350, 0.0375, 0.0270), 6, MINT, (False, True), 0.34, side=(1, 0, 0))
    dash(a, ((cx, 0.1890, 0.0985), (-1.0, 0.0, 0.0), (0.0, 0.95, 0.31), (0.0, -0.31, 0.95)), 0.026, 0.017, PITCH2)
    for z, y in ((0.088, 0.1060), (0.103, 0.1010), (0.118, 0.0968), (0.133, 0.0925)):
        tube(a, [(cx - 0.024, y, z), (cx + 0.024, y, z)], 0.0036, 3, CANVAS2)


def jory_arm(a, s, lod):
    up, low = sleeve(a, s, lod, 0.98, PITCH, 0.905, 0.94)
    if lod:
        people.stack(a, [(s*WRIST, 0.862, 0.030, 0.0340, 0.0380), (s*WRIST, 0.912, 0.027, 0.0400, 0.0445)], 5, PITCH3, bottom=True)
        people.stack(a, [(s*WRIST, 0.872, 0.0295, 0.0385, 0.0430), (s*WRIST, 0.888, 0.0285, 0.0400, 0.0445)], 5, MINT)
        return hand(a, s, 1)
    skin(a, ringed([(s*WRIST, 0.862, 0.030, 0.0330, 0.0370), (s*WRIST, 0.914, 0.027, 0.0400, 0.0445)], 12, 0.022), PITCH2, (True, False), lambda i, k: PITCH3 if k % 2 else PITCH2)
    people.stack(a, [(s*WRIST, 0.874, 0.0293, 0.0364, 0.0406), (s*WRIST, 0.887, 0.0286, 0.0382, 0.0426)], 12, MINT)
    hand(a, s, 0, 'skin', 0.10)
    if s < 0:
        joint(a, 'arm', s)
        people.hoop(a, up, 1.200, 1.232, 0.0045, MINT)


def jory_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.96)
    stalk = ((-0.126, 1.596, 0.024), (-0.136, 1.566, 0.078), (-0.100, 1.548, 0.126), (-0.054, 1.5525, 0.1165))
    if lod:
        hood(a, [HOODUP[i] for i in (0, 1, 3, 5)], JERSEY[:2], 8, (0.0, 1.615, -0.149))
        people.stack(a, [(0, 1.664, -0.010, 0.0780, 0.0920), (0, 1.722, -0.010, 0.0660, 0.0860)], 7, 'hair', top=True)
        tube(a, [(0.114*cos(t), 1.624 + 0.159*sin(t), -0.004) for t in (radians(8 + 164*k/5) for k in range(6))], 0.0150, 3, CANS, (False, False), 0.5, side=(0, 0, 1))
        for s in (1, -1):
            tube(a, [(s*0.100, 1.612, -0.004), (s*0.117, 1.612, -0.004)], 0.0400, 6, MINT, (False, True))
            tube(a, [(s*0.114, 1.612, -0.004), (s*0.134, 1.612, -0.004)], (0.0350, 0.0290), 6, CANS, (False, True))
            a.box((s*0.027, 1.6250, 0.0835), (0.019, 0.007, 0.010), 0x3A2A22)
            a.box((s*0.028, 1.6480, 0.0840), (0.032, 0.007, 0.012), 'hair')
        tube(a, [stalk[0], (-0.122, 1.562, 0.090), stalk[3]], 0.0045, 3, CANS, (False, False))
        a.box((-0.042, 1.5525, 0.1155), (0.028, 0.017, 0.017), *FOAM)
        a.mesh([(0, 1.648, 0.082), (0, 1.590, 0.123), (-0.017, 1.582, 0.082), (0.017, 1.582, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        a.box((0, 1.5520, 0.0805), (0.036, 0.010, 0.012), 0x9C5548)
        return
    hood(a, HOODUP, JERSEY, 12, (0.0, 1.615, -0.149))
    cans(a, 0.100, 1.783, 10, 10, stalk, 10)
    people.stack(a, [(0, 1.655, -0.018, 0.0790, 0.0895), (0, 1.700, -0.012, 0.0765, 0.0920), (0, 1.738, -0.012, 0.0560, 0.0700)], 10, 'hair', top=True)
    for x, y, r, q in ((-0.034, 1.712, 0.0080, 1), (-0.015, 1.718, 0.0092, -1), (0.004, 1.714, 0.0086, 1), (0.022, 1.717, 0.0092, -1), (0.040, 1.708, 0.0076, 1)):         # what gets out
        z = -5.0*x*x
        tube(a, [(x, y, 0.0760 + z), (x + q*0.0080, y - 0.0100, 0.0930 + z), (x - q*0.0030, y - 0.0270, 0.0930 + z), (x + q*0.0050, y - 0.0370, 0.0850 + z)], (r, 1.1*r, 0.9*r, 0.25*r), 4, 'trim' if q < 0 else 'hair', (False, True))
    gaze(a, 0.0050, -0.0010)
    nose(a, 0.0158, 1.588, 0.124)
    a.box((0, 1.5525, 0.0800), (0.036, 0.0085, 0.0120), 0x9C5548)
    a.box((0, 1.5450, 0.0785), (0.026, 0.0060, 0.0110), 0x9A5C4E)
    for s in (1, -1):
        tube(a, [(s*0.0120, 1.6480, 0.0850), (s*0.0280, 1.6510, 0.0845), (s*0.0430, 1.6460, 0.0690)], (0.0036, 0.0044, 0.0010), 4, 'hair', (True, False))
        dash(a, people.frame(prof, 1.5675, 90 - s*8, 0.0024), 0.0160, 0.0034, 'trim')          # a moustache, he says
    for y, d in ((1.5220, 83), (1.5160, 102), (1.5660, 46), (1.5840, 56), (1.6000, 132), (1.5740, 121), (1.6720, 80)):
        dash(a, people.frame(prof, y, d, 0.0016), 0.0036, 0.0036, 0xA65A48)


def jory(a, lod):
    a.asset('jory', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.146, 0.116), (0, 0.870, 0.0, 0.176, 0.134), (0, 0.965, 0.0, 0.170, 0.130)][::1 if lod == 0 else 2], (12, 6)[lod], MARLED, bottom=True)
    jory_torso(a, lod)
    jory_head(a, lod)
    for s in (-1, 1):
        jory_leg(a, s, lod)
        jory_shoe(a, s, lod)
        jory_arm(a, s, lod)


# ----------------------------------------------------------------------------
# martin. Put his watch on before he put his face on. The other half of the bed was cold by four
# ----------------------------------------------------------------------------
MARTIN = {'skin': 0xE3B596, 'wall': 0xC08E72, 'stone': 0xB0706A, 'hair': 0x7A5C3C, 'trim': 0xA07F55, 0x9C5548: 0xB0706A, 0x3A2A22: 0x5E7A8C, 0xF4EFE2: 0xEEE3D8}
TOWEL, TOWEL2, TOWEL3, CORD, VEST, VEST2, TICKING, TICKING2 = 0x74839A, 0x8593A8, 0x66758C, 0xEFE7D3, 0xC9CBC6, 0xB3B7B2, 0xE9E4D6, 0x9DB0C0
SLIPPER, SLIPPER2, FLEECE, CREPE3, DACES = 0x8A4B3C, 0x733D31, 0xEFE3CB, 0x5B4A3C, 0x2E7F78     # the last one is the net twine she ties everything with
GOWNED = ([(0, 0.858, 0.002, 0.196, 0.150), (0, 0.955, 0.005, 0.189, 0.146), (0, 1.030, 0.008, 0.181, 0.140), (0, 1.110, 0.011, 0.189, 0.145, 0, 0.008), (0, 1.205, 0.013, 0.196, 0.140, 0, -0.006), (0, 1.325, 0.004, 0.206, 0.126),
           (0, 1.376, -0.003, 0.204, 0.112), (0, 1.412, -0.007, 0.185, 0.099), (0, 1.440, -0.009, 0.129, 0.088), (0, 1.458, -0.009, 0.089, 0.081)], 16)
SHAWL = ((1.050, 0.5, 8.0), (1.130, 5.0, 14.0), (1.220, 10.0, 18.0), (1.310, 15.0, 20.0), (1.380, 21.0, 20.0), (1.432, 36.0, 22.0))                               # height, degrees off the middle, degrees across


def marl(i, k):
    """Three yarns, none of them this colour when it was bought."""
    return TOWEL2 if (i*5 + k*3) % 7 in (0, 3) else TOWEL3 if (i*3 + k*7) % 11 == 4 else TOWEL


def martin_torso(a, lod):
    joint(a, 'torso')
    rings, n = GOWNED
    if lod:
        people.stack(a, [rings[i][:5] for i in (0, 2, 4, 7, 9)], 9, TOWEL, top=True)
        neck(a, lod)
        people.pad(a, GOWNED, [1.090, 1.250, 1.424], 74, 106, 1, 0.010, VEST)
        for s in (1, -1):
            flap(a, GOWNED, [(y, (90 - s*k, 90 - s*(k + w))) for y, k, w in (SHAWL[0], SHAWL[2], SHAWL[3], SHAWL[5])], 0.014, TOWEL2)
            tube(a, [(s*0.084, 1.446, 0.050), (s*0.094, 1.464, -0.020), (0.0, 1.482, -0.090)], (0.015, 0.021, 0.021), 4, TOWEL2, (False, False), 0.7)
            people.slab(a, people.frame(GOWNED, 0.946, way(s, 38), 0.004), 0.112, 0.098, 0.010, TOWEL2)
            dash(a, (people.add(people.frame(GOWNED, 0.946, way(s, 38))[0], (0, 1, 0), 0.044), *people.frame(GOWNED, 0.946, way(s, 38))[1:]), 0.106, 0.010, CORD, 0.0160)
            a.beam((s*0.010 - 0.008, 1.020, 0.166), (s*0.026 - 0.014, 0.886, 0.168), 0.024, TOWEL3, 'matte', depth=0.008)
        people.stack(a, [(0, 1.010, 0.008, 0.1920, 0.1510), (0, 1.052, 0.009, 0.1930, 0.1520)], 9, TOWEL3)
        a.box((-0.010, 1.030, 0.160), (0.048, 0.044, 0.030), TOWEL3)
        return
    skin(a, ringed(rings, 16), TOWEL, (False, True), lambda i, k: VEST if i == 8 else TOWEL3 if i == 0 and k % 2 else marl(i, k))
    neck(a, lod)
    people.pad(a, GOWNED, [1.100, 1.200, 1.300, 1.424], 70, 110, 4, 0.003, VEST)
    people.stack(a, [(0, 1.450, -0.008, 0.0720, 0.0700), (0, 1.470, -0.006, 0.0650, 0.0640), (0, 1.468, -0.006, 0.0570, 0.0560)], 12, VEST2)
    for s in (1, -1):
        flap(a, GOWNED, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in SHAWL], 0.0110 + 0.0010*(s < 0), TOWEL2, lambda i, k: TOWEL if (2*i + k) % 5 == 1 else TOWEL2)
        tube(a, [people.frame(GOWNED, y, 90 - s*(k + w), 0.0100)[0] for y, k, w in SHAWL], 0.0034, 3, CORD, (False, False))                                   # cord edging, coming away at the bottom
        tube(a, [(s*0.084, 1.446, 0.050), (s*0.098, 1.462, -0.006), (s*0.070, 1.476, -0.066), (0.0, 1.482, -0.090)], (0.014, 0.019, 0.020, 0.020), 5, TOWEL2, (False, False), 0.7)
        fr = people.frame(GOWNED, 0.944, way(s, 38))
        people.slab(a, fr, 0.108, 0.096, 0.0085, TOWEL2, 'matte', 0.004)
        dash(a, (people.add(fr[0], fr[2], 0.041), *fr[1:]), 0.099, 0.009, CORD, 0.0104)
        for (y0, d0), (y1, d1) in (((1.330, 16), (1.250, 40)), ((1.330, -22), (1.240, -46)), ((1.120, -16), (1.060, -44)), ((1.000, 4), (0.920, -20))):
            people.crease(a, GOWNED, (y0, way(s, d0)), (y1, way(s, d1)), 0.030, 0.010, TOWEL)
    # belt: twice round, one half-hearted bow
    people.hoop(a, GOWNED, 1.010, 1.052, 0.0090, TOWEL3)
    tube(a, [(-0.038, 1.035, 0.150), (-0.012, 1.030, 0.166), (0.014, 1.025, 0.152)], (0.015, 0.023, 0.016), 6, TOWEL)
    tube(a, [(-0.010, 1.032, 0.172), (0.018, 1.054, 0.184), (0.050, 1.044, 0.178), (0.044, 1.014, 0.174), (-0.004, 1.024, 0.170)], 0.0125, 4, TOWEL2, (False, False), 0.32, side=(0, 0, 1))
    for line in ([(-0.018, 1.022, 0.166), (-0.038, 0.962, 0.174), (-0.050, 0.902, 0.170), (-0.052, 0.888, 0.168)], [(0.002, 1.018, 0.168), (0.010, 0.950, 0.178), (0.004, 0.884, 0.172), (0.003, 0.869, 0.170)]):
        tube(a, line, (0.0125, 0.0165, 0.0165, 0.0170), 4, TOWEL3, (False, True), 0.32, side=(1, 0, 0), pick=lambda i, k: CORD if i == 2 else TOWEL3)


def martin_leg(a, s, lod):
    skirt = ((0.470, 0.172, 0.134, 0.130, 0.008), (0.462, 0.185, 0.146, 0.142, 0.008), (0.600, 0.187, 0.146, 0.142, 0.005), (0.760, 0.189, 0.146, 0.143, 0.003), (0.925, 0.190, 0.146, 0.146, 0.002))
    top = [(s*(KNEE - 0.001), 0.440, 0.004, 0.0710, 0.0795), (s*KNEE, 0.526, 0.012, 0.0740, 0.0820)]
    if s > 0:
        shin = ([(s*ANKLE, 0.082, 0.002, 0.0680, 0.0790, 0.004), (s*ANKLE, 0.140, -0.003, 0.0670, 0.0770, 0, 0.012), (s*ANKLE, 0.300, -0.004, 0.0680, 0.0775, 0, -0.008)] + top, 12)
    else:                                                                                      # the left leg is still asleep
        shin = ([(s*ANKLE, 0.176, -0.004, 0.0640, 0.0730), (s*ANKLE, 0.196, -0.004, 0.0740, 0.0840, 0.006, -0.030), (s*ANKLE, 0.226, -0.004, 0.0680, 0.0775, -0.006, 0.025), (s*ANKLE, 0.264, -0.004, 0.0725, 0.0820, 0, -0.012)] + top, 12)
    bare = [(s*ANKLE, 0.052, -0.006, 0.0370, 0.0440), (s*ANKLE, 0.112, -0.006, 0.0335, 0.0400), (s*ANKLE, 0.205, -0.008, 0.0410, 0.0490)]
    joint(a, 'thigh', s)
    half_coat(a, s, skirt if lod == 0 else (skirt[1], skirt[3], skirt[4]), (8, 5)[lod], TOWEL, (lambda i, k: TOWEL3 if i == 0 else marl(i + 3, k + (s > 0))) if lod == 0 else (lambda i, k: TOWEL2 if k % 2 else TOWEL), -0.002*s)
    people.stack(a, [(s*KNEE, 0.470, 0.014, 0.0730, 0.0810), (s*HIP, 0.800, 0.004, 0.0850, 0.0960)], (8, 5)[lod], TICKING)
    joint(a, 'shin', s)
    if lod:
        people.stack(a, [shin[0][i][:5] for i in (0, 2, len(shin[0]) - 1)], 6, TICKING)
        for d in (60, 120):
            people.pad(a, shin, [shin[0][0][1] + 0.010, 0.470], d - 7, d + 7, 1, 0.009, TICKING2)
        people.stack(a, [bare[0], bare[2]], 5, 'skin')
        return
    skin(a, ringed(shin[0], 12), TICKING, pick=lambda i, k: TICKING2 if k % 3 == 1 else TICKING)
    people.stack(a, bare[:3 if s < 0 else 2], 8, 'skin')
    for (y0, d0), (y1, d1) in (((0.450, -64), (0.396, -116)), ((0.330, 56), (0.286, 112))):
        people.crease(a, shin, (y0, way(s, d0)), (y1, way(s, d1)), 0.030, 0.009, TICKING)


def martin_shoe(a, s, lod):
    """Slippers. He has trodden the back of the right one flat, and she has said."""
    cx = s*ANKLE
    foot(a, s, lod, ((-0.092, 0.030, 0.052 if s < 0 else 0.040), (-0.068, 0.0430, 0.066 if s < 0 else 0.046), (-0.020, 0.0460, 0.076), (0.040, 0.0470, 0.088), (0.096, 0.0500, 0.080), (0.146, 0.0450, 0.066), (0.176, 0.0240, 0.050)),
         ((-0.100, 0.028), (-0.076, 0.0450), (0.030, 0.0500), (0.100, 0.0530), (0.150, 0.0480), (0.184, 0.0240)), SLIPPER, CREPE3, lambda i, k: 'skin' if i in (0, 1, 2) and k in (2, 3, 4) else SLIPPER2 if (i + k) % 3 == 0 else SLIPPER, 0.020, 0.024)
    back = (0.080, 0.076) if s < 0 else (0.058, 0.050)
    if lod:
        a.box((cx, 0.088, 0.036), (0.092, 0.026, 0.050), FLEECE)
        return
    line = [(cx + 0.040, 0.087, -0.022), (cx + 0.036, 0.097, 0.026), (cx, 0.103, 0.054), (cx - 0.036, 0.097, 0.026), (cx - 0.040, 0.087, -0.022), (cx - 0.031, back[0], -0.068), (cx, back[1], -0.090), (cx + 0.031, back[0], -0.068)]
    tube(a, line + line[:2], 0.0120, 5, FLEECE, (False, False), side=(0, 1, 0))


def martin_arm(a, s, lod):
    up, low = sleeve(a, s, lod, 1.04, TOWEL, 0.940, 1.16)
    if lod:
        people.stack(a, [(s*WRIST, 0.934, 0.028, 0.0590, 0.0645), (s*(ELBOW + 0.009), 0.988, 0.021, 0.0630, 0.0685)], 6, TOWEL2)
        people.stack(a, [(s*WRIST, 0.858, 0.030, 0.0280, 0.0320), (s*(ELBOW + 0.008), 0.985, 0.017, 0.0400, 0.0450)], 5, 'skin')
        if s < 0:
            people.stack(a, [(s*WRIST, 0.876, 0.029, 0.0330, 0.0380), (s*WRIST, 0.888, 0.029, 0.0330, 0.0380)], 5, DACES)
            a.box((s*(WRIST + 0.031), 0.908, 0.027), (0.014, 0.030, 0.030), *STEEL)
        return hand(a, s, 1)
    people.stack(a, [(s*WRIST, 0.942, 0.0275, 0.0500, 0.0550), (s*WRIST, 0.935, 0.0280, 0.0565, 0.0620), (s*(ELBOW + 0.009), 0.984, 0.0210, 0.0605, 0.0660), (s*(ELBOW + 0.009), 0.990, 0.0205, 0.0540, 0.0595)], 10, TOWEL2)              # turned back twice, because it was a present and he never said
    people.stack(a, [(s*(ELBOW + 0.009), 0.9780, 0.0215, 0.0618, 0.0673), (s*(ELBOW + 0.009), 0.9850, 0.0210, 0.0622, 0.0677)], 10, CORD)
    fore = ([(s*WRIST, 0.858, 0.0300, 0.0262, 0.0305), (s*WRIST, 0.902, 0.0275, 0.0274, 0.0318), (s*(ELBOW + 0.008), 0.985, 0.0170, 0.0370, 0.0420)], 9)
    people.stack(a, fore[0], 9, 'skin')
    hand(a, s, 0, 'skin', 0.12, 1.02)
    if s > 0:
        return
    # left wrist: a good watch, and one of her hair ties. Third finger: the ring
    people.stack(a, [(s*WRIST, 0.8990, 0.0278, 0.0290, 0.0334), (s*WRIST, 0.9130, 0.0265, 0.0304, 0.0350)], 10, 0x3A2F2A)
    dial = people.frame(([(s*WRIST, 0.880, 0.029, 0.0290, 0.0334), (s*WRIST, 0.930, 0.025, 0.0310, 0.0356)], 10), 0.906, way(s, 4))
    coin(a, dial, 0.0155, 9, 0.0060, STEEL)
    badge(a, dial, ((disc(0, 0, 0.0115, 9), 0.0072, (0xF2EFE6, 'paint')), (((-0.0008, 0.0), (0.0008, 0.0), (0.0004, 0.0090), (-0.0004, 0.0090)), 0.0086, 0x23282C), (((0.0, -0.0010), (0.0060, 0.0034), (0.0054, 0.0044), (-0.0006, 0.0008)), 0.0086, 0x23282C)))
    people.stack(a, [(s*WRIST, 0.8790, 0.0289, 0.0272, 0.0316), (s*WRIST, 0.8825, 0.0287, 0.0300, 0.0344), (s*WRIST, 0.8860, 0.0285, 0.0276, 0.0320)], 10, DACES)
    tube(a, [(s*(WRIST + 0.0057), 0.7790, 0.0366), (s*(WRIST + 0.0065), 0.7725, 0.0369)], 0.0110, 8, GOLD)


def martin_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.985, 0.0, 0.002)
    cap = [(0, 1.666, -0.023, 0.0858, 0.0968), (0, 1.706, -0.015, 0.0850, 0.0985), (0, 1.738, -0.012, 0.0740, 0.0870), (0, 1.758, -0.012, 0.0480, 0.0580), (0, 1.764, -0.012, 0.0200, 0.0260)]
    lock = [(-0.034, 1.722, 0.062), (-0.041, 1.768, 0.070), (-0.031, 1.806, 0.058), (-0.005, 1.825, 0.032), (0.024, 1.817, 0.017), (0.042, 1.800, 0.020)]                    # the heroic one
    if lod:
        people.stack(a, [(0, 1.580, -0.036, 0.0780, 0.0800), cap[0], cap[2], cap[3]], 8, 'hair', top=True, bottom=True)
        tube(a, [lock[i] for i in (0, 1, 3, 5)], (0.018, 0.024, 0.017, 0.004), 5, 'trim', (False, True), 0.65)
        for x, z in ((-0.060, 0.010), (0.034, -0.050)):
            tube(a, [(x, 1.734, z), (1.25*x, 1.776, z - 0.006)], (0.018, 0.003), 4, 'hair', (False, False))
        a.mesh([(0, 1.648, 0.082), (0, 1.588, 0.126), (-0.017, 1.580, 0.082), (0.017, 1.580, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        people.stack(a, [(0, 1.491, 0.022, 0.0440, 0.0490), (0, 1.546, 0.0080, 0.0640, 0.0780)], 6, 0xC79C82)
        a.box((0, 1.5535, 0.0815), (0.038, 0.009, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.027, 1.6250, 0.0835), (0.019, 0.007, 0.010), 0x3A2A22)
            a.box((s*0.028, 1.6530, 0.0850), (0.033, 0.008, 0.012), 'hair')
            a.box((s*0.0795, 1.612, -0.004), (0.015, 0.048, 0.030), 'skin')
            a.box((s*0.0500, 1.598, 0.0620), (0.030, 0.018, 0.030), 0xE6AF93)
        return
    people.stack(a, [(0, 1.575, -0.038, 0.0765, 0.0785), (0, 1.622, -0.031, 0.0835, 0.0895), (0, 1.672, -0.023, 0.0860, 0.0970)], 12, 'hair', bottom=True)
    loops = [[(x*(0.955 if x > 0.02 else 1.03 if x < -0.05 else 1.0), y, z) for x, y, z in loop] for loop in ringed(cap, 16, 0.012)]                                          # he sleeps on his right
    skin(a, loops, 'hair', (False, True), lambda i, k: 'trim' if (3*k + i) % 8 == 1 else 0x6A4F33 if (k + 2*i) % 5 == 0 else 'hair')
    tube(a, lock, (0.0150, 0.0200, 0.0180, 0.0130, 0.0080, 0.0014), 6, 'trim', (False, True), 0.62, pick=lambda i, k: 'hair' if k in (0, 3) else 'trim')
    tube(a, [(-0.019, 1.728, 0.069), (-0.021, 1.772, 0.080), (-0.009, 1.806, 0.069), (0.016, 1.817, 0.046)], (0.0100, 0.0125, 0.0100, 0.0012), 5, 'hair', (False, False), 0.7)
    tube(a, [(-0.050, 1.720, 0.044), (-0.061, 1.762, 0.047), (-0.053, 1.797, 0.031), (-0.030, 1.812, 0.010)], (0.0110, 0.0135, 0.0105, 0.0012), 5, 'hair', (False, False), 0.7)
    for x, y, z, dx, dy, dz in ((-0.074, 1.712, 0.012, -0.020, 0.022, 0.010), (-0.080, 1.690, -0.022, -0.026, 0.008, -0.004), (-0.050, 1.744, -0.020, -0.014, 0.030, -0.012), (-0.010, 1.758, -0.034, 0.004, 0.028, -0.020), (0.030, 1.752, -0.040, 0.012, 0.016, -0.026),
                                (0.052, 1.728, 0.034, 0.012, -0.018, 0.020), (0.036, 1.732, 0.052, 0.010, -0.022, 0.018)):
        tube(a, [(x, y, z), (x + 0.60*dx, y + 0.70*dy + 0.004, z + 0.55*dz), (x + dx, y + dy, z + dz)], (0.0100, 0.0085, 0.0008), 4, 'trim' if dy < 0 else 'hair', (True, False))
    gaze(a, 0.0055, 0.0004)
    nose(a, 0.0160, 1.586, 0.126)
    people.stack(a, [(0, 1.4905, 0.022, 0.0425, 0.0470), (0, 1.5250, 0.0122, 0.0675, 0.0775), (0, 1.5440, 0.0086, 0.0720, 0.0830)], 8, 0xC79C82)
    a.box((0, 1.5040, 0.0800), (0.034, 0.0200, 0.0130), 0xC79C82)
    a.box((0, 1.5530, 0.0805), (0.036, 0.0085, 0.0120), 0x9C5548)
    for s in (1, -1):
        a.box((s*0.0190, 1.5560 + 0.0010*(s < 0), 0.0795), (0.0080, 0.0065, 0.0100), 0x9C5548)  # it is there if you look
        tube(a, [(s*0.0120, 1.6530, 0.0855), (s*0.0280, 1.6580, 0.0845), (s*0.0440, 1.6520, 0.0680)], (0.0038, 0.0050, 0.0012), 4, 'hair', (True, False))
        a.box((s*0.0795, 1.612, -0.004), (0.015, 0.048, 0.030), 'skin')
        a.box((s*0.0500, 1.598, 0.0620), (0.030, 0.018, 0.030), 0xE6AF93)
        dash(a, people.frame(prof, 1.6130, 90 - s*20, 0.0024), 0.0220, 0.0026, 'wall')
    for y0, d0, y1, d1 in ((1.6220, 30, 1.5700, 52), (1.5960, 26, 1.5540, 46), (1.6300, 14, 1.5900, 24)):      # and the pillow is still on his right cheek
        p, q = people.frame(prof, y0, d0, 0.0022)[0], people.frame(prof, y1, d1, 0.0022)[0]
        solid(a, [((people.add(p, (0, 1, 0), 0.0012), people.add(q, (0, 1, 0), 0.0012), people.add(q, (0, 1, 0), -0.0012), people.add(p, (0, 1, 0), -0.0012)), (0, 1.60, 0), None)], 0xCB8B74)


def martin(a, lod):
    a.asset('martin', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.148, 0.118), (0, 0.870, 0.0, 0.176, 0.136), (0, 0.965, 0.0, 0.170, 0.130)][::1 if lod == 0 else 2], (12, 6)[lod], TICKING, bottom=True)
    martin_torso(a, lod)
    martin_head(a, lod)
    for s in (-1, 1):
        martin_leg(a, s, lod)
        martin_shoe(a, s, lod)
        martin_arm(a, s, lod)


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


def ridge_nose(a, O, bump, wing, key, up=1.6385, mid=1.6180, low=1.6010, out_=(0.0040, 0.0205, 0.0290)):
    """A bridge with a bone in it, laid over the common nose."""
    for s in (1, -1):
        solid(a, [([O(0, up, out_[0]), O(0, mid, out_[1] + bump), O(s*wing, mid - 0.0040, 0.0020)], O(0, mid + 0.004, -0.03), None),
                  ([O(0, mid, out_[1] + bump), O(0, low, out_[2]), O(s*wing, mid - 0.0040, 0.0020)], O(0, mid - 0.006, -0.03), None),
                  ([O(0, low, out_[2]), O(s*(wing + 0.0030), low + 0.0010, 0.0024), O(s*wing, mid - 0.0040, 0.0020)], O(0, low, -0.03), None)], key)


def parted(a, O, w, lift, gap, skew, lip, y=1.5660, up=0.0052, down=0.0072, teeth=(), lower=(), dark=0x3A1719, tooth=0xEFE8DA):
    """Lips a little open. lift is the rise of the -X and +X corners, gap how far they part, skew towards which side.
    teeth are (x0, x1, length, bite from the outer corner[, finish]) hung from the top lip, lower are (x0, x1, height[, finish]) stood on the bottom one."""
    ts = (-1.0, -0.64, -0.24, 0.24, 0.64, 1.0)
    U = lambda t: y + 0.0008 + (lift[t > 0] - 0.0008)*t*t
    L = lambda t: U(t) - gap*(1 - t*t)*(1 + skew*t)
    for t, u in zip(ts, ts[1:]):
        def row(f0, h0, f1, h1, key):
            q = [O(w*t, f0(t), h0), O(w*u, f0(u), h0), O(w*u, f1(u), h1), O(w*t, f1(t), h1)]
            portraits.out(a, q, BACK, *full(key))
        hole = [O(w*t, L(t), 0.0046), O(w*u, L(u), 0.0046), O(w*u, U(u), 0.0046), O(w*t, U(t), 0.0046)]
        portraits.out(a, hole[1:] if t == -1 else [hole[0], hole[1], hole[3]] if u == 1 else hole, BACK, dark)
        tall, deep = lambda t: up*(1 - 0.86*t*t) - (0.0011 if abs(t) < 0.3 else 0.0), lambda t: down*(1 - 0.86*t*t)
        row(U, 0.0056, lambda t: U(t) + 0.5*tall(t), 0.0072, lip)
        row(lambda t: U(t) + 0.5*tall(t), 0.0072, lambda t: U(t) + tall(t), 0.0020, lip)
        row(L, 0.0056, lambda t: L(t) - 0.5*deep(t), 0.0080, lip)
        row(lambda t: L(t) - 0.5*deep(t), 0.0080, lambda t: L(t) - deep(t), 0.0020, lip)
    for x0, x1, tall_, bite, *own in teeth:
        s = 1 if x0 + x1 > 0 else -1
        top = lambda x: U(x/w) + 0.0004
        low = lambda x: max(U(x/w) - tall_, L(x/w) + 0.0003)
        worn = [(x1 - s*bite, low(x1 - s*bite)), (x1, low(x1) + 0.62*bite)] if bite else [(x1, low(x1))]
        portraits.out(a, [O(px, py, 0.0053) for px, py in [(x0, low(x0))] + worn + [(x1, top(x1)), (x0, top(x0))]], BACK, *full(own[0] if own else tooth))
    for x0, x1, tall_, *own in lower:
        portraits.out(a, [O(x0, L(x0/w) + 0.0002, 0.0052), O(x1, L(x1/w) + 0.0002, 0.0052), O(x1, L(x1/w) + tall_, 0.0052), O(x0, L(x0/w) + tall_, 0.0052)], BACK, *full(own[0] if own else tooth))


def lid(a, O, s, key, key2, heavy=0.0):
    """Upper lid with some weight in it, from the crease down to the lashes. heavy lets it sag."""
    xs, fold, lash = (0.0158, 0.0228, 0.0310, 0.0396, 0.0474), (1.6318, 1.6368, 1.6384, 1.6374, 1.6330), (1.6238, 1.6282, 1.6290, 1.6284, 1.6258)
    rows = [[(x, y - 0.6*heavy, 0.0010) for x, y in zip(xs, fold)], [(x, 0.42*y0 + 0.58*y1 - heavy, 0.0060) for x, y0, y1 in zip(xs, fold, lash)], [(x, y - heavy, 0.0050) for x, y in zip(xs, lash)]]
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(4):
            portraits.out(a, [O(s*x, y, h) for x, y, h in (p[k], p[k + 1], q[k + 1], q[k])], BACK, *full(key2 if i == 0 and k in (0, 3) else key))


def nostrils(a, O, w, y, key, dark, h=0.0100):
    """Wings of the nose, and the dark under them."""
    for s in (1, -1):
        swell(a, O, [(s*(w - 0.0050), y - 0.0030), (s*(w + 0.0010), y - 0.0024), (s*(w + 0.0030), y + 0.0014), (s*(w + 0.0006), y + 0.0052), (s*(w - 0.0050), y + 0.0050)], h, key)
        patch(a, O, [(s*(w - 0.0092), y - 0.0036), (s*(w - 0.0030), y - 0.0046), (s*(w - 0.0036), y - 0.0020), (s*(w - 0.0082), y - 0.0012)], 0.0068, dark)


def beard(a, lv, edge, n, reach, lift, amp, key, dark, foot_=1.5290, m=4):
    """Beard or stubble laid on the jaw. edge gives (degrees from the nose, height of its top line)."""
    rows = []
    for i in range(m + 1):
        row = []
        for k in range(n + 1):
            d = -reach + 2*reach*k/n
            hi, lo = table(edge, abs(d)), foot_ + 0.030*max(0.0, (abs(d) - 62)/40)
            row.append(on_head(lv, lo + (hi - lo)*i/m, radians(d), 0.0008 if i == m else lift*(0.75 if i == 0 else 1.0) + (amp if (i + k) % 2 else -amp)))
        rows.append(row)
    faces = []
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            tone, c = dark if (3*i + 5*k) % 7 == 0 else None, (0.0, p[k][1] + 0.01, -0.02)
            faces += [((p[k], p[k + 1], q[k + 1]), c, tone), ((p[k], q[k + 1], q[k]), c, tone)]
    solid(a, faces, key)


def turned(rows, n, amp=0.0):
    """Loops round a portrait head for a hat or a hood. rows are (y, half width, front, back, tilt); tilt lifts the front, amp ribs it."""
    out = []
    for y, rx, rf, rb, tilt in rows:
        loop = []
        for k in range(n):
            t, g = tau*(k + 0.5)/n, amp if k % 2 else -amp
            loop.append(((rx + g)*sin(t), y + tilt*cos(t), portraits.CZ + ((rf if cos(t) >= 0 else rb) + g)*cos(t)))
        out.append(loop)
    return out


# ----------------------------------------------------------------------------
# treve, close. Everybody in the room is reading this face, and it has never told them anything
# ----------------------------------------------------------------------------
def portraittreve(a):
    P = dict(wide=0.955, cheek=0.0030, jaw=0.0020, chin=0.0050, taper=0.90, soft=0.0020, smile=(0.0030, 0.0030), lipw=0.0165, full=0.0050, iris=0x71876F, brows=(0.0, 0.0), browy=1.6470, browtilt=0.0010, browth=0.0010,
             browkey=('skin', 'matte'), nose=(0.0490, 0.0165, 0.0370), eyeopen=0.80, eyelift=0.0006, gaze=0.0, ears=(False, True))      # his real eyebrows and his other ear are built below
    lv, O = bare_face(a, 'portraittreve', P, 0.010)
    T = jawline(lv)
    dark, soft, warm, glow, rough, rough2 = 0x9C6048, 0xB1775A, 0xC17A5C, 0xD79B79, 0xA97D68, 0x9B7160
    # a nose that arrives first
    ridge_nose(a, O, 0.0040, 0.0095, 0xC27B5D, up=1.6390, mid=1.6190, low=1.6000, out_=(0.0040, 0.0180, 0.0318))
    nostrils(a, O, 0.0150, 1.5925, 0xBD7458, 0x5E3426, 0.0125)
    swell(a, O, [(-0.0080, 1.5890), (0.0080, 1.5890), (0.0100, 1.5965), (0.0, 1.6020), (-0.0100, 1.5965)], 0.0410, 0xBD7458, 0xC98265)
    # the grin: one gold, one gone, one chipped on a bet
    ivory = 0xD8CBA6
    parted(a, O, 0.0310, (0.0105, 0.0080), 0.0125, -0.10, 'stone', y=1.5660, up=0.0046, down=0.0066, dark=0x2A1214, tooth=ivory,
           teeth=((0.0004, 0.0080, 0.0074, 0.0), (-0.0004, -0.0076, 0.0070, 0.0026), (-0.0081, -0.0148, 0.0074, 0.0, GOLD), (0.0150, 0.0206, 0.0056, 0.0, 0xC4B48C), (-0.0190, -0.0236, 0.0046, 0.0, 0xC4B48C)),
           lower=((-0.0062, 0.0004, 0.0042, 0xCDBE95), (0.0010, 0.0070, 0.0036, 0xBFAE86), (0.0112, 0.0162, 0.0032, 0xC4B48C)))
    for s in (1, -1):
        swell(a, O, [(s*0.0340, 1.5880), (s*0.0500, 1.5800), (s*0.0680, 1.5930), (s*0.0700, 1.6100), (s*0.0530, 1.6110), (s*0.0400, 1.6050)], 0.0110, warm, glow)
        stroke(a, O, [(s*0.0225, 1.5975), (s*0.0345, 1.5880), (s*0.0415, 1.5760), (s*0.0395, 1.5620)], (0.0003, 0.0015, 0.0015, 0.0004), 0.0032, dark)
        stroke(a, T, [(s*0.0480, 1.5790), (s*0.0512, 1.5680), (s*0.0490, 1.5570)], (0.0002, 0.0011, 0.0002), 0.0040, dark)       # and the second bracket the grin makes
        swell(a, O, [(s*0.0185, 1.6112), (s*0.0310, 1.6085), (s*0.0440, 1.6112), (s*0.0410, 1.6020), (s*0.0240, 1.6015)], 0.0048, soft, glow)
        stroke(a, O, [(s*0.0195, 1.6005), (s*0.0315, 1.5980), (s*0.0440, 1.6008)], (0.0003, 0.0010, 0.0003), 0.0024, dark)
        lid(a, O, s, 0xBE8061, dark, 0.0016)
        for y0, y1 in ((1.6245, 1.6330), (1.6205, 1.6240), (1.6165, 1.6135), (1.6130, 1.6040)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0645, y1)], (0.0008, 0.0003), 0.0024, dark)       # forty years of looking at boats against the sun
        for i in range(7):                                                                     # eyebrows he could comb. The one on his right is up: that is a question, and it costs money
            x = 0.0105 + 0.0062*i
            root = O(s*x, 1.6478 + 0.0060*sin(pi*(i + 0.8)/7.5) + (0.0034 if s > 0 else 0.0), 0.0030)
            tip = (root[0] + s*(0.0068 + 0.0009*i), root[1] + 0.0060 - 0.0012*i, root[2] + 0.0078 - 0.0008*i)
            tube(a, [root, people.add(people.mix(root, tip, 0.5), (0, 0.0016, 0.0022)), tip], (0.0044, 0.0046, 0.0006), 4, 'trim' if i % 2 else 'hair', (True, False))
        for q in (((0.0, 1.5838), (0.0, 1.5742), (0.0120, 1.5740), (0.0110, 1.5830)), ((0.0110, 1.5830), (0.0120, 1.5740), (0.0255, 1.5768), (0.0240, 1.5880))):
            patch(a, O, [(s*x, y) for x, y in q], 0.0016, rough if q[0][0] == 0.0 else rough2)
    stroke(a, O, [(-0.0360, 1.6670), (-0.0100, 1.6698), (0.0140, 1.6710), (0.0380, 1.6700)], (0.0002, 0.0009, 0.0009, 0.0002), 0.0022, dark)
    beard(a, lv, ((0, 1.5452), (10, 1.5490), (16, 1.5550), (22, 1.5640), (28, 1.5740), (36, 1.5800), (50, 1.5880), (66, 1.5970), (80, 1.6180), (94, 1.6320)), 22, 94, 0.0018, 0.0003, rough, rough2, 1.5190)      # what a Tuesday looks like on him
    swell(a, T, [(-0.0150, 1.5330), (0.0, 1.5275), (0.0150, 1.5330), (0.0120, 1.5430), (-0.0120, 1.5430)], 0.0088, rough, 0xB58972)
    # hair, let out at the sides and forgotten about behind
    portraits.nape(a, lv, 1.5700, 1.6860, 104.0)
    for s in (1, -1):
        for i, d in enumerate((66, 75, 84, 114, 126, 140, 156)):
            th, y = s*radians(d), 1.6560 - 0.0060*max(0, i - 2)
            tube(a, [on_head(lv, y + 0.0280, th, 0.0040), on_head(lv, y, th, 0.0098), on_head(lv, y - 0.0300 - 0.0050*(i % 3), th*1.02, 0.0040)], (0.0056, 0.0080, 0.0008), 4, 'trim' if i % 3 == 1 else 'hair', (True, False))
    # the ear a conger had: a bite out of the top edge, and the rest of it healed however it liked
    ex = portraits.between(lv, 1.62)[1]
    rim = [(-0.0040, 1.6480), (-0.0165, 1.6455), (-0.0165, 1.6340), (-0.0275, 1.6290), (-0.0280, 1.6080), (-0.0170, 1.5915), (-0.0065, 1.5940), (-0.0010, 1.6210)]
    edge = [(-(ex + 0.0130 + 0.0050*(i in (2, 3, 4))), y, portraits.CZ + z) for i, (z, y) in enumerate(rim)]
    root, bowl = [(-(ex - 0.0040), y, portraits.CZ + 0.8*z) for z, y in rim], (-(ex + 0.0080), 1.6160, portraits.CZ - 0.0140)
    solid(a, [((bowl, edge[i], edge[(i + 1) % 8]), (0.0, 1.62, portraits.CZ - 0.013), 'wall' if i in (1, 2, 6) else None) for i in range(8)] + [((edge[i], edge[(i + 1) % 8], root[(i + 1) % 8], root[i]), centre(edge + root), None) for i in range(8)], 'skin')
    tube(a, [(-(ex + 0.0120), 1.6010, portraits.CZ - 0.0110), (-(ex + 0.0165), 1.6085, portraits.CZ - 0.0190), (-(ex + 0.0150), 1.6200, portraits.CZ - 0.0220)], (0.0040, 0.0078, 0.0036), 5, warm)
    tube(a, [(-(ex + 0.0120), 1.6340, portraits.CZ - 0.0100), (-(ex + 0.0140), 1.6250, portraits.CZ - 0.0065), (-(ex + 0.0125), 1.6120, portraits.CZ - 0.0060)], (0.0022, 0.0036, 0.0016), 4, dark)
    # the hat, which is a transaction
    hat(a)
    portraits.eyes(a, O, P)


def hat(a, n=28):
    """Treve's hat at portrait size: the same dents, the same four tickets, the same pencil."""
    loops = turned(((1.6930, 0.0860, 0.0975, 0.1180, 0.0), (1.6885, 0.1300, 0.1420, 0.1560, -0.012), (1.6830, 0.1312, 0.1432, 0.1572, -0.012), (1.6870, 0.0835, 0.0950, 0.1150, 0.0)), n)
    for j in (1, 2):
        loops[j] = [(x, y + 0.0055*sin(2*tau*(k + 0.5)/n - 0.6), z) for k, (x, y, z) in enumerate(loops[j])]
    skin(a, loops, FELT, pick=lambda i, k: FELT3 if i == 1 or (i == 0 and k in (3, 4, 17)) else FELT2 if i == 2 or (i == 0 and k % 5 == 0) else FELT)
    skin(a, turned(((1.6930, 0.0866, 0.0981, 0.1186, 0.0), (1.7210, 0.0862, 0.0976, 0.1180, 0.0)), n), RIBBON, pick=lambda i, k: 0x352F29 if k % 7 == 3 else RIBBON)
    top = turned(((1.7210, 0.0856, 0.0970, 0.1174, 0.0), (1.7620, 0.0815, 0.0905, 0.1120, -0.002), (1.7900, 0.0725, 0.0815, 0.1035, -0.006)), n)
    top.append([(0.60*x, 1.7950 - 0.0100*max(0.0, z + 0.02)/0.06, -0.018 + 0.86*(z + 0.018)) for x, y, z in top[2]])
    top.append([(0.20*x, 1.7800 - 0.0120*max(0.0, z + 0.02)/0.06, -0.018 + 0.62*(z + 0.018)) for x, y, z in top[2]])
    skin(a, top, FELT, (False, True), lambda i, k: FELT2 if i == 3 or (k + i) % 6 == 0 else FELT3 if (2*k + i) % 11 == 0 else FELT)
    for i, (d, lean, h) in enumerate(((50, 0.004, 0.036), (66, -0.005, 0.044), (82, 0.006, 0.050), (104, 0.010, 0.046))):         # one from every market between here and Newlyn
        t = radians(d)
        o, q = (sin(t), 0.0, cos(t)), (cos(t), 0.0, -sin(t))
        c = (0.0866*sin(t), 1.7000, portraits.CZ + (0.0981 if d < 90 else 0.1186)*cos(t))
        P = lambda x, y, z: people.add(people.add(people.add(c, q, x + lean*y/h), (0, 1, 0), y), o, 0.0016 + 0.22*y + 3.0*y*y + z)
        ink = (0x8A6A2C, 0xA25468, 0x8C887C, 0x55808F)[i]
        faces = [([P(-0.0108, y0, 0), P(0.0108, y0, 0), P(0.0108 - (0.0050 if i == 1 and y1 == h else 0.0), y1, 0), P(-0.0108, y1, 0)], (0, 1.70, -0.01), None) for y0, y1 in ((0.0, 0.55*h), (0.55*h, h))]
        faces += [([P(-0.0070, y, 0.0009), P(w, y, 0.0009), P(w, y + 0.0028, 0.0009), P(-0.0070, y + 0.0028, 0.0009)], (0, 1.70, -0.01), ink) for y, w in ((0.80*h, 0.0030), (0.64*h, 0.0066))]
        solid(a, faces, SLIPS[i])
    t = radians(-84)
    c, o = (0.0890*sin(t), 1.7040, portraits.CZ + 0.1010*cos(t)), (sin(t), 0.0, cos(t))
    tube(a, [c, people.add(people.add(c, (0, 1, 0), 0.0280), o, 0.0060), people.add(people.add(c, (0, 1, 0), 0.0420), o, 0.0088), people.add(people.add(c, (0, 1, 0), 0.0480), o, 0.0100)], (0.0044, 0.0044, 0.0016, 0.0004), 6, (0xD8702C, 'paint'),
         pick=lambda i, k: ((0xD8702C, 'paint') if k % 2 else (0xE58846, 'paint')) if i == 0 else (0xDDBE93, 'matte') if i == 1 else (0x26292D, 'matte'))


def combed(a, lv, line, n, m, lift, amp, tone, crown, sweep=0.0, back=0.0, wave=0.0):
    """Hair laid over a portrait head from a hairline to the crown in ridges, like comb tracks. line gives (degrees from the nose, height), crown is where
    it all closes, sweep turns the tracks round the head as they climb, wave sets it in finger waves."""
    loops, top = [], 1.7470
    for i in range(m + 1):
        loop = []
        for k in range(n):
            th = pi/2 - tau*(k + 0.5)/n + sweep*i/m
            low = table(line, (((th + pi) % tau) - pi)*180/pi)
            h = 0.0010 if i == 0 else lift*min(1.0, 0.40 + 0.35*i) + (amp if k % 2 else -amp) + back*max(0.0, -cos(th)) + wave*cos(pi*i + 1.5*sin(3*th))
            loop.append(on_head(lv, low + (top - low)*i/m, th, h))
        loops.append(loop)
    for f in (0.66, 0.30):
        loops.append([(crown[0] + (p[0] - crown[0])*f, crown[1] + (p[1] - crown[1])*f*f, crown[2] + (p[2] - crown[2])*f) for p in loops[m]])
    skin(a, loops, 'hair', (False, True), tone)


def mirrored(line):
    """A hairline given for one side of the head, from the nose round to the nape."""
    return [(-d, y) for d, y in reversed(line[1:])] + list(line)


# ----------------------------------------------------------------------------
# nance, close. How may he help. With what. Is one expected
# ----------------------------------------------------------------------------
def portraitnance(a):
    P = dict(wide=0.965, cheek=-0.0006, jaw=-0.0012, chin=0.0030, taper=0.96, soft=0.0010, smile=(0.0026, 0.0026), lipw=0.0190, full=0.0050, iris=0x6F828F, brows=(0.0006, 0.0034), browy=1.6530, browtilt=0.0012, browth=0.0036,
             browkey=('hair', 'matte'), nose=(0.0470, 0.0120, 0.0270), eyeopen=0.80, eyelift=0.0012, gaze=0.0)
    lv, O = bare_face(a, 'portraitnance', P, 0.003)
    T = jawline(lv)
    dark, soft, warm, glow = 0xC79880, 0xD9AF94, 0xEDB8A2, 0xF2CBB2
    ridge_nose(a, O, 0.0010, 0.0078, 'skin', up=1.6390, mid=1.6180, low=1.5985, out_=(0.0035, 0.0150, 0.0262))
    nostrils(a, O, 0.0108, 1.5945, 0xE4B597, 0x93604C, 0.0092)
    for s in (1, -1):
        # the moustache: waxed at ten to four every morning, and it stays at ten to four
        tube(a, [O(s*x, y, h) for x, y, h in ((0.0024, 1.5775, 0.0045), (0.0110, 1.5790, 0.0066), (0.0215, 1.5766, 0.0078), (0.0315, 1.5752, 0.0088), (0.0395, 1.5798, 0.0108), (0.0420, 1.5872, 0.0136), (0.0396, 1.5928, 0.0160))],
             (0.0016, 0.0030, 0.0032, 0.0026, 0.0018, 0.0012, 0.0004), 5, GLOSS, (True, False), pick=lambda i, k: GLOSS2 if k == 1 and i < 4 else GLOSS)
        stroke(a, O, [(s*0.0215, 1.5965), (s*0.0335, 1.5850), (s*0.0388, 1.5700)], (0.0002, 0.0010, 0.0003), 0.0022, dark)
        lid(a, O, s, 0xE2B79B, dark, 0.0022)
        stroke(a, O, [(s*0.0190, 1.6115), (s*0.0310, 1.6080), (s*0.0435, 1.6112)], (0.0003, 0.0009, 0.0003), 0.0020, soft)
        for y0, y1 in ((1.6225, 1.6290), (1.6180, 1.6165)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0610, y1)], (0.0006, 0.0002), 0.0022, dark)
        swell(a, O, [(s*0.0360, 1.5960), (s*0.0500, 1.5900), (s*0.0680, 1.6010), (s*0.0690, 1.6130), (s*0.0520, 1.6110), (s*0.0410, 1.6070)], 0.0076, warm, glow)
        patch(a, T, [(s*0.0400, 1.5850), (s*0.0580, 1.5860), (s*0.0600, 1.5720), (s*0.0470, 1.5600)], 0.0014, soft)
        for y, ds in ((1.7265, (8, 24, 42, 62, 84)), (1.7090, (24, 37, 52, 68, 84))):          # the two waves you can hang a hat on
            tube(a, [on_head(lv, y + 0.0036*(-1)**j, s*radians(d), 0.0112) for j, d in enumerate(ds)], (0.0014, 0.0040, 0.0046, 0.0040, 0.0014), 4, GLOSS2, (True, True), 0.75)
    for y, w in ((1.6700, 0.034), (1.6775, 0.036), (1.6850, 0.028)):                           # those eyebrows have been up since 1986
        stroke(a, O, [(-w, y - 0.0012), (-0.3*w, y + 0.0012), (0.35*w, y + 0.0020), (w, y + 0.0008)], (0.0002, 0.0007, 0.0008, 0.0002), 0.0020, soft)
    swell(a, T, [(-0.0110, 1.5380), (0.0, 1.5330), (0.0110, 1.5380), (0.0085, 1.5465), (-0.0085, 1.5465)], 0.0062, 'skin', glow)
    stroke(a, T, [(0.0, 1.5425), (0.0004, 1.5370)], (0.0008, 0.0003), 0.0072, dark)
    stroke(a, O, [(0.0, 1.5865), (0.0, 1.5815)], (0.0010, 0.0014), 0.0018, soft)
    for r, h, key in ((0.0032, 0.0018, 0xF7F5EF), (0.0011, 0.0030, 0xB2382F)):                 # he cut himself shaving. He is hoping it does not show
        patch(a, T, [(-0.0470 + r*x, 1.5600 + r*y) for x, y in ((-1.0, -0.6), (0.7, -1.0), (1.1, 0.5), (-0.5, 1.0))], h, key)
    # hair: a comb, a ruler and most of a tin
    def tone(i, k):
        th = pi/2 - tau*(k + 0.5)/44
        d = abs((((th + pi) % tau) - pi)*180/pi)
        if 62 < d < 104 and i < 4:
            return (0xD6D8DA, 'paint') if (k + i) % 3 == 0 else SILVER
        return GLOSS2 if cos(pi*i + 1.5*sin(3*th)) > 0.45 else GLOSS
    combed(a, lv, mirrored([(0, 1.7030), (14, 1.7010), (30, 1.6940), (46, 1.6850), (60, 1.6750), (72, 1.6540), (80, 1.6240), (92, 1.6260), (104, 1.6460), (126, 1.5880), (180, 1.5770)]), 44, 8, 0.0085, 0.0004, tone, (0.0, 1.7680, -0.020), 0.0, 0.0020, 0.0026)
    q = on_head(lv, 1.7470, 0.0, 0.0085)
    ruled = [on_head(lv, 1.7025, 0.0, 0.0024)] + [on_head(lv, y, 0.0, 0.0124) for y in (1.7150, 1.7290, 1.7440)] + [(0.0, 1.7680 + (q[1] - 1.7680)*max(f*f, 0.09) + 0.0022, -0.020 + (q[2] + 0.020)*f) for f in (0.66, 0.30, 0.0, -0.25)]
    solid(a, [([(-0.0011, *p[1:]), (0.0011, *p[1:]), (0.0011, *r[1:]), (-0.0011, *r[1:])], (0.0, 1.70, -0.020), None) for p, r in zip(ruled, ruled[1:])], 0xDDB095)
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# jory, close. Awake, technically
# ----------------------------------------------------------------------------
def portraitjory(a):
    P = dict(wide=0.985, cheek=0.0012, jaw=0.0002, chin=0.0012, taper=1.0, soft=0.0016, smile=(0.0004, 0.0002), lipw=0.0200, full=0.0078, iris=0x523729, brows=(0.0, 0.0), browy=1.6460, browtilt=-0.0004, browth=0.0052,
             browkey=('hair', 'matte'), nose=(0.0410, 0.0152, 0.0250), eyeopen=0.72, eyelift=-0.0004, gaze=0.0, ears=(False, False))
    lv, O = bare_face(a, 'portraitjory', P)
    T = jawline(lv)
    dark, soft, warm, glow = 0x875638, 0x9A6845, 0xB8795A, 0xC08A62
    nostrils(a, O, 0.0140, 1.6005, 'skin', 0x5E3826, 0.0105)
    swell(a, O, [(-0.0070, 1.5965), (0.0070, 1.5965), (0.0086, 1.6030), (0.0, 1.6078), (-0.0086, 1.6030)], 0.0282, 'skin', glow)
    swell(a, O, [(-0.0120, 1.5606), (0.0, 1.5588), (0.0120, 1.5606), (0.0080, 1.5642), (-0.0080, 1.5642)], 0.0056, 0x9A5C4E)
    for s in (1, -1):
        lid(a, O, s, 0xA06D49, dark, 0.0034)
        stroke(a, O, [(s*0.0190, 1.6118), (s*0.0310, 1.6086), (s*0.0430, 1.6116)], (0.0003, 0.0011, 0.0003), 0.0020, dark)
        swell(a, O, [(s*0.0340, 1.5950), (s*0.0500, 1.5880), (s*0.0670, 1.5980), (s*0.0680, 1.6100), (s*0.0500, 1.6090), (s*0.0400, 1.6050)], 0.0068, warm, glow)
        for i in range(5):                                                                     # he has had a word with it, and it is doing its best
            stroke(a, O, [(s*(0.0040 + 0.0042*i), 1.5800 - 0.0006*i), (s*(0.0052 + 0.0046*i), 1.5742 - 0.0004*i)], (0.0004, 0.0001), 0.0020, 'trim')
    patch(a, O, [(-0.0382, 1.6430), (-0.0408, 1.6430), (-0.0394, 1.6560), (-0.0368, 1.6560)], 0.0042, 'skin')                                                    # the notch he did himself, one side only
    for x, y, r in ((0.0120, 1.5445, 0.0016), (-0.0170, 1.5400, 0.0013), (-0.0050, 1.5380, 0.0011), (0.0420, 1.5760, 0.0015), (0.0475, 1.5705, 0.0011), (-0.0440, 1.5810, 0.0016), (-0.0500, 1.5740, 0.0012), (0.0090, 1.6760, 0.0014), (-0.0220, 1.6700, 0.0011)):
        patch(a, T, [(x - r, y), (x, y - r), (x + r, y), (x, y + r)], 0.0026, 0xA65A48)
        if r > 0.0014:
            patch(a, T, [(x - 0.4*r, y), (x, y - 0.4*r), (x + 0.4*r, y), (x, y + 0.4*r)], 0.0040, 0xD8B08A)
    swell(a, T, [(-0.0120, 1.5385), (0.0, 1.5340), (0.0120, 1.5385), (0.0090, 1.5475), (-0.0090, 1.5475)], 0.0052, 'skin', glow)
    # hair, what the hood lets out
    skin(a, turned(((1.6930, 0.0800, 0.0880, 0.1090, 0.005), (1.7250, 0.0745, 0.0860, 0.1060, 0.0), (1.7480, 0.0540, 0.0640, 0.0800, 0.0)), 18), 'hair', (False, True))
    for i in range(9):
        x, q = -0.052 + 0.013*i, 1 if i % 2 else -1
        y = 1.7290 - 2.4*x*x + 0.0020*sin(5.0*i)
        tube(a, [O(x, y, 0.0040), O(x + q*0.0070, y - 0.0110, 0.0165), O(x - q*0.0040, y - 0.0230, 0.0160), O(x + q*0.0050, y - 0.0340, 0.0110), O(x - q*0.0010, y - 0.0400 - 0.0030*(i % 3), 0.0050)], (0.0070, 0.0088, 0.0080, 0.0056, 0.0010), 4, 'trim' if i % 3 == 1 else 'hair', (True, False))
    # hood up, cans on over it, microphone where he can ignore it
    rows = ((0.064, 0.0900, 0.1280, 0.190, 0.017), (0.040, 0.1005, 0.1450, 0.195, 0.013), (-0.008, 0.1085, 0.1560, 0.198, 0.006), (-0.066, 0.1075, 0.1530, 0.198, 0.000), (-0.118, 0.0890, 0.1290, 0.194, -0.004), (-0.150, 0.0520, 0.0800, 0.172, -0.006))
    hood(a, rows, ((0.0645, 0.0835, 0.1215, 0.188, 0.017), (0.030, 0.0920, 0.1370, 0.194, 0.012), (-0.030, 0.0985, 0.1460, 0.196, 0.004)), 16, (0.0, 1.615, -0.160))
    S = [arc(*r, 16) for r in rows]
    for u, v, w in ((3, 4, 4), (5, 6, 7), (13, 12, 12), (11, 10, 9), (2, 2, 3), (14, 14, 13)):   # folds, running back from the edge
        tube(a, [S[1][u], S[2][v], S[3][w]], (0.0014, 0.0062, 0.0014), 4, PITCH2, (False, False))
    cans(a, 0.1030, 1.7920, 12, 12, ((-0.130, 1.596, 0.024), (-0.140, 1.566, 0.080), (-0.102, 1.548, 0.128), (-0.054, 1.5540, 0.1180)), 13)
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# martin, close. There was a cup of tea by the bed. It was still warm, and she was not there
# ----------------------------------------------------------------------------
def portraitmartin(a):
    P = dict(wide=0.990, cheek=0.0020, jaw=0.0030, chin=0.0020, taper=0.92, soft=0.0030, smile=(0.0044, 0.0022), lipw=0.0235, full=0.0064, iris=0x7397AC, brows=(0.0030, 0.0004), browy=1.6475, browtilt=-0.0028, browth=0.0056,
             browkey=('hair', 'matte'), nose=(0.0430, 0.0150, 0.0260), eyeopen=0.74, eyelift=-0.0006, gaze=0.0)
    lv, O = bare_face(a, 'portraitmartin', P)
    T = jawline(lv)
    dark, soft, warm, glow, rough, rough2, pillow = 0xC08E72, 0xD2A184, 0xE6AA8E, 0xEDC3A8, 0xC99F85, 0xBA8F77, 0xC98770
    ridge_nose(a, O, 0.0014, 0.0088, 'skin', out_=(0.0040, 0.0150, 0.0262))
    nostrils(a, O, 0.0136, 1.5985, 0xDCA98A, 0x8A5743, 0.0112)
    for s in (1, -1):
        lid(a, O, s, 0xD9A98B, dark, 0.0030)
        swell(a, O, [(s*0.0185, 1.6116), (s*0.0310, 1.6090), (s*0.0440, 1.6116), (s*0.0415, 1.6020), (s*0.0235, 1.6016)], 0.0052, warm, glow)                      # not enough sleep, and then too much
        stroke(a, O, [(s*0.0190, 1.6004), (s*0.0315, 1.5976), (s*0.0445, 1.6008)], (0.0003, 0.0011, 0.0003), 0.0024, dark)
        for y0, y1 in ((1.6235, 1.6310), (1.6190, 1.6200), (1.6145, 1.6090)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0630, y1)], (0.0007, 0.0002), 0.0022, dark)       # all of them from laughing, at least until recently
        swell(a, O, [(s*0.0350, 1.5940), (s*0.0500, 1.5870), (s*0.0690, 1.5980), (s*0.0700, 1.6100), (s*0.0520, 1.6080), (s*0.0410, 1.6040)], 0.0082, 0xE09E86 if s > 0 else warm, 0xE6AA92 if s > 0 else glow)
        for q in (((0.0, 1.5850), (0.0, 1.5735), (0.0125, 1.5732), (0.0115, 1.5840)), ((0.0115, 1.5840), (0.0125, 1.5732), (0.0255, 1.5735), (0.0240, 1.5860))):
            patch(a, O, [(s*x, y) for x, y in q], 0.0014, rough if q[0][0] == 0.0 else rough2)
    stroke(a, O, [(-0.0245, 1.5945), (-0.0335, 1.5840), (-0.0350, 1.5725)], (0.0002, 0.0012, 0.0003), 0.0026, dark)                                              # half a smile, at nobody, on his left
    stroke(a, O, [(0.0235, 1.5945), (0.0305, 1.5860)], (0.0002, 0.0007), 0.0024, dark)
    beard(a, lv, ((0, 1.5500), (12, 1.5505), (20, 1.5560), (28, 1.5690), (38, 1.5790), (52, 1.5850), (68, 1.5960), (82, 1.6230), (96, 1.6330)), 22, 96, 0.0017, 0.0003, rough, rough2)
    # the pillow: four creases down his right cheek and one across his forehead, going pink
    for pts in (((0.0300, 1.6120), (0.0430, 1.5960), (0.0520, 1.5760)), ((0.0410, 1.6150), (0.0540, 1.6000), (0.0620, 1.5820)), ((0.0360, 1.5880), (0.0460, 1.5720), (0.0500, 1.5600)), ((0.0560, 1.6190), (0.0650, 1.6060), (0.0690, 1.5930)),
                ((0.0080, 1.6900), (0.0260, 1.6780), (0.0480, 1.6720))):
        rise = lambda x, y: 0.0024 + 0.0084*max(0.0, 1 - sqrt(((x - 0.0525)/0.0185)**2 + ((y - 1.5995)/0.0125)**2))
        U = lambda x, y, h: O(x, y, rise(x, y) + h)
        stroke(a, U, pts, (0.0002, 0.0012, 0.0002), 0.0, pillow)
        stroke(a, U, [(x + 0.0016, y + 0.0010) for x, y in pts], (0.0001, 0.0006, 0.0001), 0.0004, glow)
    for y, w in ((1.6690, 0.030), (1.6780, 0.034)):
        stroke(a, O, [(-w, y + 0.0010), (-0.35*w, y + 0.0024), (0.10*w, y + 0.0004)], (0.0002, 0.0008, 0.0002), 0.0020, soft)
    swell(a, T, [(-0.0140, 1.5400), (0.0, 1.5345), (0.0140, 1.5400), (0.0105, 1.5480), (-0.0105, 1.5480)], 0.0070, rough, 0xD3AA90)
    # hair: well cut, a fortnight ago. Flat where the pillow was, and one lock that has seen its chance
    combed(a, lv, mirrored([(0, 1.7020), (16, 1.7010), (32, 1.7080), (46, 1.7030), (58, 1.6840), (70, 1.6560), (80, 1.6280), (90, 1.6280), (102, 1.6440), (126, 1.5880), (180, 1.5770)]), 40, 7, 0.0086, 0.0014,
           lambda i, k: 'trim' if (3*k + i) % 9 == 1 else 0x6A4F33 if (k + 2*i) % 5 == 0 else 'hair', (0.006, 1.7700, -0.020), 0.24, 0.0030)
    lock = [(-0.034, 1.7240, 0.0600), (-0.043, 1.7600, 0.0725), (-0.041, 1.7950, 0.0710), (-0.025, 1.8220, 0.0530), (0.001, 1.8330, 0.0310), (0.026, 1.8250, 0.0180), (0.045, 1.8060, 0.0220)]
    tube(a, lock, (0.0145, 0.0190, 0.0190, 0.0165, 0.0120, 0.0072, 0.0010), 7, 'trim', (False, False), 0.58, pick=lambda i, k: 'hair' if k in (0, 4) else 0xB4915F if (i + k) % 4 == 1 else 'trim')
    for pts, r in ((((-0.018, 1.7290, 0.0680), (-0.021, 1.7700, 0.0830), (-0.010, 1.8060, 0.0730), (0.016, 1.8200, 0.0480)), 0.0118), (((-0.051, 1.7200, 0.0420), (-0.064, 1.7600, 0.0480), (-0.057, 1.7980, 0.0320), (-0.032, 1.8160, 0.0080)), 0.0130),
                   (((-0.060, 1.7080, 0.0300), (-0.080, 1.7380, 0.0340), (-0.083, 1.7680, 0.0200), (-0.072, 1.7880, 0.0020)), 0.0100), (((-0.004, 1.7350, 0.0560), (0.004, 1.7640, 0.0720), (0.022, 1.7760, 0.0780), (0.040, 1.7690, 0.0760)), 0.0084)):
        tube(a, pts, (0.9*r, r, 0.75*r, 0.0010), 5, 'hair', (False, False), 0.66, pick=lambda i, k: 'trim' if k == 1 else 'hair')
    for x, y, z, dx, dy, dz in ((-0.078, 1.7000, 0.0040, -0.020, 0.014, 0.006), (-0.084, 1.6720, -0.0260, -0.020, 0.002, -0.010), (-0.056, 1.7440, -0.0280, -0.016, 0.026, -0.016), (-0.016, 1.7600, -0.0420, 0.002, 0.026, -0.024), (0.030, 1.7560, -0.0480, 0.012, 0.014, -0.026),
                                (0.052, 1.7260, 0.0360, 0.012, -0.018, 0.018), (0.034, 1.7330, 0.0540, 0.010, -0.022, 0.018), (0.068, 1.7100, 0.0080, 0.018, -0.016, 0.004)):
        tube(a, [(x, y, z), (x + 0.60*dx, y + 0.70*dy + 0.004, z + 0.55*dz), (x + dx, y + dy, z + dz)], (0.0100, 0.0085, 0.0008), 4, 'trim' if dy < 0 else 'hair', (True, False))
    portraits.eyes(a, O, P)


def create(a):
    for lod in (0, 1):
        treve(Fixed(a, TREVE), lod)
        nance(Fixed(a, NANCE), lod)
        jory(Fixed(a, JORY), lod)
        martin(Fixed(a, MARTIN), lod)
    portraittreve(Fixed(a, TREVE))
    portraitnance(Fixed(a, NANCE))
    portraitjory(Fixed(a, JORY))
    portraitmartin(Fixed(a, MARTIN))
