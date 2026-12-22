from pathlib import Path
import runpy
from types import SimpleNamespace
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
"""Hard Shoulder FM · group 101 · dancers. Effie, Alec and a chair.

THE IDEA         One pair of gloves between the two of them. He has the right one, she has the left, and the two bare hands are for each other. Sitting in the doorway the
                 bare ones hold on between the chairs. Up and dancing they are the pair that is joined, and the red wool is on her back and on his shoulder, so from
                 a passing car you see two red hands holding on. Her ring goes on over the glove. His is on the bare hand, against hers
                 The younger pair: she had her 1976 frock taken up, and the bit that came off is his tie. She kept the colour of her hair and he kept the shape of
                 his. Same daisies in her hair and on his lapel, off the verge outside the hall

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way they face. Expects two module level names, people and portraits, as passengers did. Effie is she,
Alec is he. Every colour on them is fixed, and skin and hair are in EFFIE and ALEC if you see them otherwise.

  effie alec                       levels 0 1, the 13 parts of walker0 on walker0's pivots, neutral pose
  portraiteffie portraitalec       level 0, parts head eyes closed on (0, 1.50, -0.005)
  hallchair                        levels 0 1, one body

HEMS             all of them on the thighs and all of them over the knee pin (y 0.50), so nothing crosses a knee. Coat and frock are separate layers and each is in two
                 halves. Effie's coat stops at y 0.594 and her frock at 0.534. The coat falls open from the waist, 20 degrees each side at the hem, and is fluted so it
                 moves. Alec's coat stops at 0.586 over his trousers
ROOM             sleeves x +-0.34 both. Effie's coat x +-0.24, z -0.135 to 0.180. Alec's x +-0.22, z -0.13 to 0.172. His trouser hems are 8 mm apart standing still, so keep
                 his feet from crossing. Tops: her hair y 1.78, his 1.81

THE HOLD         in Alec's coordinates, him at the origin. Stand Effie at (0.07, 0, 0.38) and turn her half round, so any point p of hers is at
                 (0.07 - x, y, 0.38 - z). The middle of a palm is neutral actor (+-0.287, 0.812, 0.044). These all fit the arms as they are, upper 0.291 and elbow to
                 palm 0.291
                    his left, bare        palm (-0.660, 1.400, 0.179)   elbow (-0.458, 1.209, 0.091)   palm faces (0.22, -0.21, 0.95)
                    her right, bare       palm (-0.660, 1.400, 0.219)   elbow (-0.422, 1.252, 0.298)   palm faces (0.23, -0.14, -0.96)
                    his right, gloved     palm ( 0.246, 1.270, 0.463)   elbow ( 0.413, 1.330, 0.233)   palm faces (-0.69, 0, -0.72), on her shoulder blade
                    her left, gloved      palm ( 0.262, 1.474, 0.012)   elbow ( 0.508, 1.439, 0.164)   palm faces (0, -1, 0), on top of his shoulder
                 The fingers are set for it: hers hook 0.42 over the edge of his hand, his are 0.36 underneath, his right is nearly flat at 0.12 and her left is eased at
                 0.26. Both irises are turned a little to +X, because in this hold that is where the other one is
SITTING          she goes on his left, chairs 0.60 apart, so that the bare hands are the inside ones
CLOSED EYES      closed has its own lids, which come down to a lower lid that lives in head. Show eyes or closed, never both
PORTRAIT LIMITS  Effie |x| 0.12, z -0.175 to 0.13, y 1.470 to 1.795. Alec |x| 0.143, z -0.183 to 0.13, y 1.470 to 1.81. Hair comes from the same function or the same
                 table as the walking head

HALLCHAIR        origin on the floor under the middle of the seat, +Z front. Seat 0.436 wide, 0.450 at the rim and 0.444 where you sit, z -0.200 to 0.212. Back 0.897 high,
                 leaning to z -0.312. Paint is live: 'paint', 'paintDark' and 'paintLight', and everything worn down to wood or an older coat is fixed. Two chairs
                 want two colours, say 4F8073 and C2563C. The +X front foot stands in a rubber off a walking stick and the fourth stick is off a broom

Triangles by hand count, near and mid: effie 4878 1062, alec 4313 968, hallchair 1697 206. Portraits: effie 2707, alec 2532.
"""
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012
GOLD, GOLD2, PEARL = (0xE8B23A, 'metal'), (0xB98524, 'metal'), (0xF6F2E6, 'paint')
BACK = (0.0, 1.62, 0.0)


# ----------------------------------------------------------------------------
# tools. A key is a colour, a channel name, or (colour, material)
# ----------------------------------------------------------------------------
class Fixed:
    """The studio adapter with the live colour channels pinned to one person. A key that arrives whole, as (colour, material), is taken apart on the way through."""
    def __init__(self, a, tones):
        self.a, self.tones = a, tones

    def tint(self, colour, material):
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
    for (colour, finish), polys in groups.items():
        verts, index = [], []
        for pts in polys:
            index.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, index, colour, finish)


def proud(quad, c):
    """A flat quad as it is, a warped one as two triangles split along the diagonal that stands out from c."""
    m = people.cross(people.sub(quad[1], quad[0]), people.sub(quad[2], quad[0]))
    d, out_ = people.dot(m, people.sub(quad[3], quad[0])), people.dot(m, people.sub(centre(quad), c))
    if abs(d) < 2e-5*sqrt(people.dot(m, m)):
        return [quad]
    return [[quad[t] for t in tri] for tri in (((0, 1, 2), (0, 2, 3)) if d*out_ <= 0 else ((0, 1, 3), (1, 2, 3)))]


def skin(a, loops, key, ends=(False, False), pick=None, inward=False):
    """Faces between closed loops, each pair looking away from its own middle (or towards it, for a lining). pick(band, facet) colours it."""
    n, faces = len(loops[0]), []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            j, tone = (k + 1) % n, pick(i, k) if pick else None
            quad = [p[k], p[j], q[j], q[k]]
            away = people.add(centre(quad), people.sub(centre(quad), c)) if inward else c
            faces += [(f, away, tone) for f in proud(quad, c)]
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
            faces += [(f, c, pick(i, k) if pick else None) for f in proud(quad, c)]
    solid(a, faces, key)


def tube(a, line, r, n, key, ends=(True, True), flat=1.0, side=None, pick=None):
    """Bent tapering form through a line of points. r is a radius for each point. pick(segment, facet) colours it."""
    radii, loops, e, m = r if isinstance(r, (tuple, list)) else [r]*len(line), [], side, len(line)
    for i, p in enumerate(line):
        d = people.unit(people.sub(line[min(i + 1, m - 1)], line[max(i - 1, 0)]))
        e = e or ((0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0))
        e = people.unit(people.add(e, d, -people.dot(e, d)))
        f = people.cross(d, e)
        loops.append([people.add(people.add(p, e, radii[i]*cos(tau*(k + 0.5)/n)), f, flat*radii[i]*sin(tau*(k + 0.5)/n)) for k in range(n)])
    skin(a, loops, key, ends, pick)


def turned(a, o, axis, rows, n, key, ends=(True, True), pick=None):
    """A thing off a lathe: rows are (distance along axis from o, radius)."""
    axis = people.unit(axis)
    e = people.unit(people.cross(axis, (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (0.0, 0.0, 1.0)))
    f = people.cross(axis, e)
    skin(a, [[people.add(people.add(people.add(o, axis, t), e, r*cos(tau*(k + 0.5)/n)), f, r*sin(tau*(k + 0.5)/n)) for k in range(n)] for t, r in rows], key, ends, pick)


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


def dash(a, fr, w, h, key, lift=0.0):
    """A stitch, a nail, a crease in a face: one flat tile lying on a surface frame."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x*w/2), v, y*h/2), n, lift) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], people.add(c, n, -0.05), None)], key)


def badge(a, fr, shapes, lift=0.0):
    """Flat shapes on a surface frame: (outline in metres right and up, height, finish)."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x), v, y), n, lift + h) for x, y in pts], people.add(c, n, -0.05), key) for pts, h, key in shapes], 0xFFFFFF)


def disc(x, y, r, n, turn=0.0):
    return [(x + r*cos(tau*k/n + turn), y + r*sin(tau*k/n + turn)) for k in range(n)]


def coin(a, fr, r, n, t, key, taper=0.9):
    """A button, a stud: a disc with an edge to it, sat on a surface frame."""
    c, u, v, m = fr
    tube(a, [people.add(c, m, -0.004), people.add(c, m, t)], (r, r*taper), n, key, (False, True), side=u)


def flap(a, prof, rows, off, key, pick=None):
    """Sewn panel with its own outline and turned edges. rows are (y, degrees across it), the same number of degrees in each."""
    top, low = ([[people.frame(prof, y, d, h)[0] for d in ds] for y, ds in rows] for h in (off, -0.004))
    m, n, faces = len(rows), len(top[0]), []
    for i in range(m - 1):
        for k in range(n - 1):
            under = centre([low[i][k], low[i][k + 1], low[i + 1][k + 1], low[i + 1][k]])
            faces += [(f, under, pick(i, k) if pick else None) for f in proud([top[i][k], top[i][k + 1], top[i + 1][k + 1], top[i + 1][k]], under)]
    rim = [(0, k) for k in range(n)] + [(i, n - 1) for i in range(1, m)] + [(m - 1, k) for k in range(n - 2, -1, -1)] + [(i, 0) for i in range(m - 2, 0, -1)]
    c = centre([top[i][k] for i, k in rim])
    for (i, k), (j, l) in zip(rim, rim[1:] + rim[:1]):
        faces.append(([top[i][k], top[j][l], low[j][l], low[i][k]], c, None))
    solid(a, faces, key)


def fold(a, prof, p, q, w, h, key):
    """Drag fold between two (y, degrees) points on a profile: four triangles rising to a soft crest."""
    A, B = people.frame(prof, *p, -0.003)[0], people.frame(prof, *q, -0.003)[0]
    c, _, _, n = people.frame(prof, (p[0] + q[0])/2, (p[1] + q[1])/2)
    side, root, top = people.unit(people.cross(n, people.sub(B, A))), people.add(c, n, -0.004), people.add(c, n, h)
    l, r = people.add(root, side, -w/2), people.add(root, side, w/2)
    solid(a, [((A, l, top), root, None), ((l, B, top), root, None), ((B, r, top), root, None), ((r, A, top), root, None)], key)


def bloom(a, fr, r, key, eye, turn=0.0, lift=0.0014, petals=5):
    """A daisy as 1976 drew them."""
    shapes = []
    for j in range(petals):
        t = tau*j/petals + turn
        at = lambda u, v, t=t: (u*r*cos(t) - v*r*sin(t), u*r*sin(t) + v*r*cos(t))
        w = 0.40*5/petals
        shapes.append(((at(0.20, 0.0), at(0.66, -w), at(1.0, 0.0), at(0.66, w)), 0.0, key))
    shapes.append((disc(0.0, 0.0, 0.34*r, 6, turn), 0.0010, eye))
    badge(a, fr, shapes, lift)


# ----------------------------------------------------------------------------
# hems. Coat and frock are two separate layers, each in two halves, each half on its own thigh and finished above the knee
# ----------------------------------------------------------------------------
def panels(rows, s, cols, lap=0.0, edge=2.5):
    """Lines across one side of a skirt, front edge first, a narrow facing and then cols more. rows are (y, half width, front, back, z, degrees open at the front, flute), hem first."""
    out = []
    for y, w, f, b, z, gap, g in rows:
        ds = [90 - gap] + [90 - edge - gap - (180 - edge - gap)*j/cols for j in range(cols + 1)]
        line = []
        for j, d in enumerate(ds):
            c, q, m = max(cos(radians(d)), 0.0), sin(radians(d)), 1 + (0.0 if j < 2 or j > cols else g if j % 2 else -g)
            tuck = 0.008 if j == cols + 1 or (j == 0 and gap == 0) else 0.0
            line.append((s*(m*w*c**0.78 - tuck), y, z + m*(f if q > 0 else -b)*abs(q)**0.88 + (lap if j < 2 else -lap if j == cols + 1 else 0.0)))
        out.append(line)
    return out


def drape(a, lines, s, key, pick=None):
    """Faces for panels, looking away from the leg."""
    faces = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(len(p) - 1):
            quad = [p[k], p[k + 1], q[k + 1], q[k]]
            c = (s*0.04, centre(quad)[1], 0.010)
            faces += [(f, c, pick(i, k) if pick else None) for f in proud(quad, c)]
    solid(a, faces, key)


def on_panel(lines, s, i, k, u, v):
    """Frame on one panel of a skirt: row i, column k, u across it and v up it."""
    p, q = lines[i], lines[i + 1]
    lo, hi = people.mix(p[k], p[k + 1], u), people.mix(q[k], q[k + 1], u)
    c, up = people.mix(lo, hi, v), people.unit(people.sub(hi, lo))
    n = people.unit(people.cross(people.sub(p[k + 1], p[k]), up))
    if people.dot(n, (c[0] - s*0.04, 0.0, c[2] - 0.010)) < 0:
        n = people.sub((0.0, 0.0, 0.0), n)
    return c, people.cross(up, n), up, n


# ----------------------------------------------------------------------------
# the rest of a body
# ----------------------------------------------------------------------------
def neck(a, lod, r=1.0):
    people.stack(a, [(0, 1.380, -0.008, 0.054*r, 0.057*r), (0, 1.530, 0.000, 0.0455*r, 0.050*r)], 8 if lod == 0 else 4, 'skin')


def skull(a, lod, k=1.0, long=0.0, jaw=0.0):
    """The common head, k across. Returns it as a profile, for anything that has to lie on the face."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k + jaw, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k + jaw, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[3], rings[4]], (8, 7)[lod], 'skin', top=True, bottom=True)
    return rings, 8


FINGERS = ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008))                          # across the palm, thickness, and how much shorter


def finger(s, j, curl, big):
    """The line of one finger, 0 the first finger and 3 the little one, from the knuckle out."""
    w, (z, r, up) = WRIST, FINGERS[j]
    loose = [(w + 0.004, 0.792 + 0.4*up), (w + 0.008, 0.758 + up), (w + 0.001, 0.730 + up), (w - 0.013, 0.708 + up)]
    shut = [(w + 0.004, 0.790 + 0.4*up), (w + 0.009, 0.757 + up), (w - 0.011, 0.733 + up), (w - 0.033, 0.744 + up)]
    return [(s*(p[0] + (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, 0.047 + (z - 0.047)*big + 0.002*i*(1 - curl)) for i, (p, q) in enumerate(zip(loose, shut))]


def hand(a, s, lod, palm='skin', curl=0.0, big=1.0, nail=None):
    """Four fingers and a thumb. curl 0 hangs easy, 1 closes round a handle."""
    w = WRIST
    if lod:
        people.stack(a, [(s*(w + 0.004), 0.785, 0.047, 0.019*big, 0.040*big), (s*w, 0.868, 0.030, 0.025*big, 0.030*big)], 6, *full(palm), bottom=True)
        a.box((s*(w - 0.004 - 0.010*curl), 0.750, 0.050), (0.034*big + 0.014*curl, 0.074, 0.076*big), *full(palm))
        a.box((s*(w - 0.018), 0.788, 0.094), (0.022, 0.058, 0.022), *full(palm))
        return
    people.stack(a, [(s*(w + 0.004), 0.780, 0.047, 0.0165*big, 0.040*big), (s*(w + 0.004), 0.814, 0.044, 0.0205*big, 0.0395*big), (s*w, 0.872, 0.030, 0.0245*big, 0.0290*big)], 8, *full(palm), bottom=True)
    for j in range(4):
        line, r = finger(s, j, curl, big), FINGERS[j][1]
        tube(a, line, [big*r*t for t in (1.02, 1.0, 0.94, 0.72)], 5, palm, (False, True), side=(0, 0, 1))
        if nail:
            d = people.unit(people.sub(line[3], line[2]))
            n = people.unit(people.add((s, 0.0, 0.0), d, -s*d[0]))
            dash(a, (people.add(people.add(line[3], d, -0.0010), n, 0.80*big*r), people.cross(d, n), d, n), 1.05*r, 0.0130, nail, 0.0012)
    loose, shut = [(0.004, 0.842, 0.058), (0.012, 0.812, 0.083), (0.017, 0.784, 0.094), (0.019, 0.758, 0.092)], [(0.004, 0.842, 0.058), (0.015, 0.812, 0.088), (0.026, 0.780, 0.097), (0.031, 0.754, 0.088)]
    line = [(s*(w - p[0] - (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, p[2] + (q[2] - p[2])*curl) for p, q in zip(loose, shut)]
    tube(a, line, [big*r for r in (0.0135, 0.0125, 0.0105, 0.0080)], 6, palm, (False, True))


def ring_on(a, s, curl, big, key, proud_=1.0):
    """A wedding ring, on the third finger of the left hand, over whatever that finger has on."""
    line, r = finger(s, 2, curl, big), FINGERS[2][1]
    c, d = people.mix(line[0], line[1], 0.42), people.unit(people.sub(line[1], line[0]))
    tube(a, [people.add(c, d, -0.0024), people.add(c, d, 0.0024)], 1.16*big*r*proud_, 8, key)


def glove(a, s, lod, curl, big):
    """One of the pair. Scarlet, cream diamonds, a long ribbed cuff. Effie knitted them the first winter and has never finished the second pair."""
    hand(a, s, lod, WOOL, curl, big)
    x = s*WRIST
    if lod:
        people.stack(a, [(x, 0.858, 0.0305, 0.0300*big, 0.0345*big), (x, 0.925, 0.0260, 0.0350*big, 0.0395*big)], 7, WOOL3)
        return
    rows = [(x, 0.852, 0.0310, 0.0282*big, 0.0326*big), (x, 0.862, 0.0302, 0.0300*big, 0.0345*big), (x, 0.876, 0.0292, 0.0300*big, 0.0345*big), (x, 0.890, 0.0280, 0.0310*big, 0.0355*big), (x, 0.930, 0.0250, 0.0345*big, 0.0395*big)]
    skin(a, ringed(rows, 14, 0.030), WOOL, (True, False), lambda i, k: WOOL3 if i in (1, 3) and k % 2 else WOOL2 if k % 2 else WOOL3 if i == 1 else WOOL)
    fr = ((s*(WRIST + 0.0040 + 0.0194*big), 0.8230, 0.0440), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0))
    dia = lambda u, v, r, h: (((u - r, v), (u, v - 1.25*r), (u + r, v), (u, v + 1.25*r)), h, WOOL3 if h < 0.0018 else WOOL)
    badge(a, fr, [dia(0.0, 0.0, 0.0125*big, 0.0014), dia(0.0, 0.0, 0.0062*big, 0.0022), dia(-0.0190*big, 0.0050, 0.0060*big, 0.0014), dia(0.0190*big, 0.0050, 0.0060*big, 0.0014), dia(0.0, 0.0270*big, 0.0050*big, 0.0020)])


def gaze(a, half=0.0, up=0.0, tone='skin', aside=0.0):
    """Eyes for the walking head. half is how far the lids have come down, up lifts the look and aside turns it to +X."""
    for s in (1, -1):
        a.box((s*0.027, 1.6280, 0.0805), (0.026, 0.0130, 0.0120), 0xF4EFE2)
        a.box((s*0.027 + aside, 1.6280 + up, 0.0840), (0.012, 0.0120, 0.0100), 0x3A2A22)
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


def collar(rows, ds):
    """A collar that goes round the neck and lies down. rows are (radius, height, rise at the back, dip at the front, depth)."""
    return [[(r*cos(radians(d)), y + rise*max(0.0, -sin(radians(d))) - dip*max(0.0, sin(radians(d)))**2, -0.010 + r*sin(radians(d))*k) for d in ds] for r, y, rise, dip, k in rows]


def on_head(lv, y, th, lift):
    """Point on a head at height y, th round from the nose towards +X, standing lift off the skin. The hair of the walking head and of the portrait both come from here, so they are the same shape."""
    l, s, c = portraits.between(lv, y), sin(th), cos(th)
    return ((l[1] + lift)*s*(1 - l[4]*max(c, 0.0)**2), y, portraits.CZ + ((l[2] if c >= 0 else l[3]) + lift)*c)


# ----------------------------------------------------------------------------
# what they have on
# ----------------------------------------------------------------------------
WOOL, WOOL2, WOOL3 = 0xD02A2E, 0xA61D26, 0xF8EFDB                                                  # the gloves
PRINT, PRINT2, PETAL, PETAL2, PIP, PIP2 = 0x1B9A94, 0x157F7B, 0xFCF1D8, 0xF2812B, 0xF7BB33, 0x7E3517  # her frock, and so his tie
EFFIE = {'skin': 0xF3CCB6, 'wall': 0xD59A82, 'stone': 0xC25C58, 'hair': 0xC5753C, 'trim': 0xE6B281, 0x9C5548: 0xC25C58, 0x3A2A22: 0x3E6A58, 0xF4EFE2: 0xF8F2E8}
HEATHER, HEATHER2, HEATHER3, VELVET, VELVET2, TIGHTS, TIGHTS2 = 0xA0628F, 0x864C78, 0xB87FA8, 0x45203D, 0x62305A, 0x5C2D4C, 0x47213A
SILVER, SILVER2, HEEL = (0xD6DADA, 'metal'), (0xA7ADAE, 'metal'), (0x2B2124, 'rubber')
SWING = ([(0, 0.858, 0.003, 0.198, 0.151), (0, 0.940, 0.004, 0.180, 0.138), (0, 1.020, 0.007, 0.161, 0.122), (0, 1.100, 0.011, 0.170, 0.130), (0, 1.200, 0.015, 0.186, 0.139), (0, 1.320, 0.005, 0.199, 0.124),
          (0, 1.374, -0.002, 0.199, 0.109), (0, 1.412, -0.007, 0.181, 0.097), (0, 1.440, -0.009, 0.127, 0.087), (0, 1.458, -0.009, 0.087, 0.080)], 16)


# ----------------------------------------------------------------------------
# effie. She does the talking. She had these shoes in her handbag for fifty years, in case
# ----------------------------------------------------------------------------
def effie_torso(a, lod):
    joint(a, 'torso')
    rings, n = SWING
    round_neck = ((0.0800, 1.4540, 0.004, 0.016, 0.98), (0.0920, 1.4880, 0.016, 0.030, 0.96), (0.1160, 1.4720, 0.012, 0.040, 0.94), (0.1340, 1.4440, 0.008, 0.028, 0.92))
    lobes = ((1.300, 21.0, 12.0), (1.322, 16.0, 26.0), (1.370, 15.0, 36.0), (1.426, 20.0, 40.0))                                    # height, degrees off the middle, degrees across
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 5, 7, 9)], 9, HEATHER, top=True)
        neck(a, lod)
        flap(a, SWING, [(1.262, (87, 93)), (1.432, (70, 110))], 0.008, PRINT)
        for s in (1, -1):
            flap(a, SWING, [(y, (90 - s*k, 90 - s*(k + w))) for y, k, w in (lobes[0], lobes[2], lobes[3])], 0.013, VELVET)
        open_skin(a, collar([round_neck[i] for i in (1, 3)], (40, -20, -90, -160, -220)), VELVET)
        for y in (1.215, 1.110, 1.005):
            people.slab(a, people.frame(SWING, y, 91, 0.004), 0.034, 0.034, 0.009, VELVET2, 'paint', 0.009)
        people.pad(a, SWING, [1.005, 1.045], -140, -40, 2, 0.010, VELVET)
        return
    skin(a, ringed(rings, 16), HEATHER, (False, True), lambda i, k: HEATHER2 if (i*3 + k*5) % 8 == 0 else HEATHER3 if (i*5 + k*3) % 9 == 2 else HEATHER)
    neck(a, lod, 0.93)
    flap(a, SWING, [(1.248, (89.0, 91.0)), (1.330, (80.0, 100.0)), (1.390, (73.0, 107.0)), (1.434, (67.0, 113.0))], 0.0030, PRINT)
    flap(a, SWING, [(1.350, (88.0, 92.0)), (1.400, (78.0, 102.0)), (1.440, (71.0, 109.0))], 0.0050, 'skin')
    for y, d, r, key, eye, t in ((1.336, 84, 0.0130, PETAL, PIP, 0.3), (1.366, 104, 0.0140, PETAL2, PETAL, 0.9), (1.300, 94, 0.0110, PETAL2, PETAL, 0.1)):
        bloom(a, people.frame(SWING, y, d, 0.0032), r, key, eye, t)
    chain = [people.frame(SWING, y, d, 0.0066)[0] for y, d in ((1.442, 66), (1.412, 78), (1.392, 90), (1.412, 102), (1.442, 114))]
    tube(a, chain, 0.0014, 3, GOLD, (False, False))
    coin(a, people.frame(SWING, 1.384, 90, 0.0066), 0.0076, 8, 0.0034, GOLD)
    for s in (1, -1):                                                                          # a collar the shape they were the year she bought it
        flap(a, SWING, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in lobes], 0.0120, VELVET, lambda i, k: VELVET2 if i == 1 or (i == 2 and k == 1) else VELVET)
    open_skin(a, collar(round_neck, (52, 34, 14, -10, -36, -63, -90, -117, -144, -170, -194, -214, -232)), VELVET, lambda i, k: VELVET2 if i == 1 or (i == 2 and k % 3 == 1) else VELVET)
    flap(a, SWING, [(0.862, (97.0, 100.0)), (0.960, (97.0, 100.0)), (1.060, (97.0, 100.0)), (1.200, (96.5, 99.5)), (1.262, (92.5, 95.5))], 0.0050, VELVET2)                 # right over left
    for y in (1.215, 1.110, 1.005):
        fr = people.frame(SWING, y, 91)
        coin(a, fr, 0.0180, 10, 0.0074, (VELVET2, 'paint'))
        badge(a, fr, ((disc(0.0, 0.0, 0.0085, 6), 0.0088, (HEATHER3, 'paint')),))
    for s in (1, -1):
        people.pad(a, SWING, [0.862, 0.960, 1.060, 1.200, 1.310], way(s, 46), way(s, 48.5), 1, 0.0035, HEATHER2)
        c, u, v, m = people.frame(SWING, 0.950, way(s, 36))
        u, v = people.add(people.mix((0, 0, 0), u, 0.95), v, 0.31*s), people.add(people.mix((0, 0, 0), v, 0.95), u, -0.31*s)
        people.slab(a, (c, u, v, m), 0.112, 0.026, 0.0070, VELVET, 'matte', 0.003)
        for (y0, d0), (y1, d1) in (((1.310, -22), (1.230, -46)), ((1.170, -18), (1.080, -44)), ((1.160, 22), (1.066, 40)), ((0.985, 14), (0.900, -8)), ((0.990, -40), (0.900, -58))):
            fold(a, SWING, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.010, HEATHER3 if d0 > 0 else HEATHER)
        coin(a, people.frame(SWING, 1.025, -90 + s*42, 0.0070), 0.0120, 8, 0.0060, (VELVET2, 'paint'))
    people.pad(a, SWING, [1.004, 1.046], -140, -40, 5, 0.0070, VELVET)                             # half a belt at the back. When they turn, that is what you see
    people.pad(a, SWING, [0.862, 0.930, 0.996], -93, -87, 1, 0.0050, HEATHER2)


def effie_leg(a, s, lod):
    """Coat to y 0.594 and frock to y 0.534, both on the thigh. Below that there is only leg, and she has kept them."""
    coat = ((0.606, 0.214, 0.160, 0.124, 0.008, 20, 0.030), (0.594, 0.230, 0.175, 0.137, 0.008, 20, 0.034), (0.680, 0.217, 0.164, 0.134, 0.007, 13, 0.020), (0.770, 0.204, 0.153, 0.133, 0.005, 7, 0.008), (0.850, 0.191, 0.1440, 0.1360, 0.003, 3, 0.0), (0.925, 0.172, 0.128, 0.126, 0.002, 1, 0.0))
    frock = ((0.546, 0.191, 0.140, 0.112, 0.008, 0, 0.0), (0.534, 0.203, 0.152, 0.124, 0.008, 0, 0.010), (0.640, 0.191, 0.140, 0.118, 0.006, 0, 0.0), (0.830, 0.164, 0.120, 0.116, 0.003, 0, 0.0))
    leg = ([(s*ANKLE, 0.076, -0.006, 0.0300, 0.0355), (s*ANKLE, 0.110, -0.006, 0.0305, 0.0365), (s*ANKLE, 0.180, -0.011, 0.0350, 0.0430), (s*ANKLE, 0.290, -0.016, 0.0480, 0.0580), (s*(KNEE - 0.001), 0.390, -0.008, 0.0510, 0.0600), (s*KNEE, 0.460, 0.008, 0.0500, 0.0550), (s*KNEE, 0.528, 0.013, 0.0510, 0.0560)], 10)
    joint(a, 'thigh', s)
    if lod:
        drape(a, panels((coat[1], coat[2], coat[4], coat[5]), s, 5, 0.0025*s), s, HEATHER, lambda i, k: VELVET2 if k == 0 else HEATHER2 if (i + k) % 3 == 0 else HEATHER)
        lines = panels((frock[1], frock[3]), s, 5)
        drape(a, lines, s, PRINT, lambda i, k: PRINT2 if k % 2 else PRINT)
        for k, u in ((1, 0.5), (2, 0.4), (4, 0.6)):
            c, x, y, m = on_panel(lines, s, 0, k, u, 0.11)
            dash(a, (c, x, y, m), 0.034, 0.034, PETAL if k == 1 else PETAL2, 0.003)
        people.stack(a, [(s*KNEE, 0.470, 0.014, 0.052, 0.058), (s*HIP, 0.700, 0.007, 0.068, 0.076)], 5, TIGHTS)
        joint(a, 'shin', s)
        people.stack(a, [leg[0][i] for i in (0, 2, 4, 6)], 6, TIGHTS)
        return
    drape(a, panels(coat, s, 12, 0.0025*s), s, HEATHER, lambda i, k: VELVET2 if k == 0 else HEATHER2 if i == 0 or (k % 2 and i < 3) else HEATHER3 if (i + 2*k) % 7 == 1 else HEATHER)
    lines = panels(frock, s, 7)
    drape(a, lines, s, PRINT, lambda i, k: PRINT2 if i == 0 or (i + k) % 2 else PRINT)
    for j, (i, k, u, v) in enumerate(((1, 1, 0.55, 0.26), (1, 2, 0.60, 0.36), (1, 3, 0.55, 0.24), (1, 4, 0.55, 0.36), (1, 5, 0.50, 0.25), (1, 6, 0.55, 0.36), (1, 7, 0.45, 0.26), (1, 1, 0.80, 0.74), (2, 1, 0.45, 0.16), (2, 1, 0.75, 0.46))):       # the print goes all the way round
        bloom(a, on_panel(lines, s, i, k, u, v), 0.0215 if j % 2 else 0.0240, PETAL2 if j % 2 else PETAL, PETAL if j % 2 else PIP, 0.7*j, 0.0024)
    people.stack(a, [(s*KNEE, 0.468, 0.014, 0.0510, 0.0565), (s*HIP, 0.700, 0.007, 0.0680, 0.0760)], 8, TIGHTS)
    joint(a, 'shin', s)
    skin(a, ringed(leg[0], 10), TIGHTS, pick=lambda i, k: TIGHTS2 if (i*3 + k) % 5 == 0 or k in (6, 7, 8) else TIGHTS)


def effie_shoe(a, s, lod):
    """Silver, with a strap, and a heel that knows where the floor is."""
    cx = s*ANKLE
    foot(a, s, lod, ((-0.082, 0.0240, 0.090), (-0.062, 0.0345, 0.100), (-0.020, 0.0360, 0.078), (0.034, 0.0370, 0.064), (0.092, 0.0415, 0.058), (0.138, 0.0370, 0.052), (0.168, 0.0180, 0.040)),
         ((-0.088, 0.022), (-0.066, 0.0360), (0.026, 0.0330), (0.096, 0.0440), (0.144, 0.0390), (0.174, 0.0190)), SILVER, HEEL, lambda i, k: TIGHTS if i in (2, 3) and k in (2, 3, 4) else SILVER2 if (i + k) % 3 == 0 else SILVER, 0.022, 0.026)
    if lod:
        return
    tube(a, [(cx + 0.0370, 0.070, 0.000), (cx + 0.0300, 0.098, 0.010), (cx, 0.1080, 0.018), (cx - 0.0300, 0.098, 0.010), (cx - 0.0370, 0.070, 0.000)], 0.0062, 4, SILVER, (False, False), 0.40, side=(0, 0, 1))
    coin(a, ((cx + s*0.0325, 0.0920, 0.0080), (0.0, 0.0, -s), (-s*0.45, 0.89, 0.0), (s*0.89, 0.45, 0.0)), 0.0072, 6, 0.0040, GOLD)
    a.box((cx, 0.0140, -0.060), (0.052, 0.028, 0.048), *HEEL)
    bloom(a, ((cx, 0.0552, 0.1200), (1.0, 0.0, 0.0), (0.0, 0.13, -0.9915), (0.0, 0.9915, 0.13)), 0.0110, SILVER2, SILVER, 0.3, 0.0026)


def effie_arm(a, s, lod):
    """Right hand bare and hooked, to lie over his. Left hand in the glove, eased, for the top of his arm, and her ring goes on over the wool."""
    up, low = sleeve(a, s, lod, 0.95, HEATHER, 0.926, 1.10, lambda i, k: HEATHER2 if (i*3 + k*5) % 8 == 0 else HEATHER3 if (i*5 + k*2) % 13 == 4 else HEATHER)
    x, z = ELBOW + 0.0090, 0.0234
    if lod:
        people.stack(a, [(s*x, 0.908, z, 0.0560, 0.0612), (s*x, 0.950, z - 0.004, 0.0590, 0.0645)], 7, VELVET)
        if s > 0:
            people.stack(a, [(s*WRIST, 0.860, 0.030, 0.0262, 0.0302), (s*x, 0.940, 0.021, 0.0330, 0.0375)], 6, 'skin')
            return hand(a, s, 1, 'skin', 0.42, 0.90)
        return glove(a, s, 1, 0.26, 0.92)
    skin(a, ringed([(s*x, 0.920, z, 0.0480, 0.0535), (s*x, 0.910, z, 0.0565, 0.0620), (s*x, 0.926, z - 0.002, 0.0575, 0.0630), (s*(x - 0.002), 0.962, z - 0.006, 0.0600, 0.0655), (s*(x - 0.002), 0.968, z - 0.007, 0.0540, 0.0595)], 12), VELVET, pick=lambda i, k: VELVET2 if i == 1 or k % 5 == 0 else VELVET)
    if s < 0:
        glove(a, s, 0, 0.26, 0.92)
        return ring_on(a, s, 0.26, 0.92, GOLD, 1.06)
    people.stack(a, [(s*WRIST, 0.860, 0.030, 0.0248, 0.0288), (s*WRIST, 0.900, 0.0275, 0.0260, 0.0302), (s*x, 0.950, 0.020, 0.0340, 0.0388)], 9, 'skin')
    hand(a, s, 0, 'skin', 0.42, 0.90, (0xD9857E, 'paint'))


def hoop(a, c, axis, R, r, n, m, key, pick=None):
    """A ring: n round it, m round the wire."""
    axis = people.unit(axis)
    e = people.unit(people.cross(axis, (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (0.0, 0.0, 1.0)))
    f, loops = people.cross(axis, e), []
    for j in range(n + 1):
        t = tau*(j % n)/n
        u = people.add((e[0]*cos(t), e[1]*cos(t), e[2]*cos(t)), f, sin(t))
        loops.append([people.add(people.add(c, u, R + r*cos(tau*(k + 0.5)/m)), axis, r*sin(tau*(k + 0.5)/m)) for k in range(m)])
    skin(a, loops, key, pick=pick)


def effie_locks(count):
    """Her hair, as (points, thickest, tone): swept up off the brow, drawn back over the ears, and a wisp either side that has always got out. Walking head coordinates, for both heads."""
    out = []
    for i in range(count):
        t = -1 + 2*i/(count - 1)
        x, h, e = 0.064*t, 0.0250*(1 - 0.55*t*t), 0.0030*sin(4.0*i)
        out.append(([(x, 1.7010 + 0.0170*(1 - t*t), 0.0740 - 0.0210*t*t), (1.10*x + 0.0050 + e, 1.7250 + h, 0.0570 - 0.0170*t*t), (1.20*x + e, 1.7400 + 0.80*h, -0.0060), (1.02*x - e, 1.7100 + 0.50*h, -0.0800), (0.50*x, 1.6500, -0.1080)], 0.0150*8/(count - 1), i % 3))
    for s in (1, -1):
        out.append(([(s*0.0720, 1.6830, 0.0460), (s*0.0850, 1.6600, 0.0200), (s*0.0870, 1.6360, -0.0280), (s*0.0640, 1.6150, -0.0800), (s*0.0220, 1.6100, -0.1100)], 0.0140, 1 if s > 0 else 0))
        out.append(([(s*0.0760, 1.6420, -0.0160), (s*0.0830, 1.6200, -0.0360), (s*0.0720, 1.5980, -0.0640), (s*0.0440, 1.5880, -0.0920), (s*0.0160, 1.5920, -0.1080)], 0.0120, 2 if s > 0 else 1))
        out.append(([(s*0.0690, 1.6820, 0.0540), (s*0.0800, 1.6520, 0.0540), (s*0.0790, 1.6220, 0.0460), (s*0.0830, 1.6000, 0.0460), (s*0.0800, 1.5860, 0.0500)], 0.0034, 1))
    return out


BUN, DAISIES = (0.0, 1.6140, -0.1240), ((-0.0630, 1.6680, -0.1060, 0.0195), (-0.0880, 1.6440, -0.0700, 0.0180), (-0.0470, 1.6380, -0.1420, 0.0160))        # and three daisies, the last with a turn of the wrist


def daisy(a, p, r, away, turn=0.0):
    """One of the ones off the verge outside the hall. Two or three for her hair, one for his lapel."""
    n = people.unit(people.sub(p, away))
    u = people.unit(people.cross((0.0, 1.0, 0.0), n))
    bloom(a, (p, u, people.cross(n, u), n), r, PETAL, PIP, turn, 0.0010, 8)


def effie_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.965, -0.001)
    tones = ('hair', 'trim', 0xAD6230)
    cap = [(0, 1.574, -0.040, 0.0735, 0.0790), (0, 1.640, -0.028, 0.0835, 0.0940), (0, 1.704, -0.021, 0.0825, 0.0960), (0, 1.746, -0.017, 0.0610, 0.0760), (0, 1.766, -0.021, 0.0310, 0.0420)]
    if lod:
        people.stack(a, [cap[0], cap[1], cap[2], (0, 1.772, -0.020, 0.0500, 0.0620)], 9, 'hair', top=True, bottom=True)
        for pts, r, tone in effie_locks(4):
            if r > 0.013 and len(pts) == 5 and pts[0][1] > 1.70:
                tube(a, [pts[0], pts[2], pts[4]], (0.010, 0.022, 0.012), 3, tones[tone], (False, False), 0.8)
        turned(a, (0.0, 1.6140, -0.1020), (0, 0, -1), ((0.0, 0.0400), (0.0240, 0.0450), (0.0440, 0.0220)), 7, 'hair', (False, True), lambda i, k: 'trim' if k % 3 == 0 else 'hair')
        for x, y, z, r in DAISIES[:2]:
            n = people.unit(people.sub((x, y, z), (0.0, 1.6400, -0.0200)))
            u = people.unit(people.cross((0.0, 1.0, 0.0), n))
            badge(a, ((x, y, z), u, people.cross(n, u), n), ((disc(0.0, 0.0, r, 6), 0.0030, PETAL), (disc(0.0, 0.0, 0.40*r, 4), 0.0050, PIP)))
        a.mesh([(0, 1.646, 0.082), (0, 1.594, 0.119), (-0.0150, 1.586, 0.082), (0.0150, 1.586, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 0xEFB9A3)
        a.box((0, 1.5600, 0.0810), (0.040, 0.007, 0.012), 0x9C5548)
        a.box((0, 1.5510, 0.0800), (0.032, 0.012, 0.011), 0x6A2428)
        for s in (1, -1):
            a.box((s*0.027 + 0.001, 1.6280, 0.0835), (0.018, 0.011, 0.010), 0x3A2A22)
            a.box((s*0.0520, 1.6000, 0.0630), (0.032, 0.024, 0.031), 0xEDA594)
            a.box((s*0.0280, 1.6550, 0.0835), (0.030, 0.006, 0.011), 0xA8683E)
        return
    people.stack(a, cap, 14, 'hair', top=True, bottom=True)
    for i, (pts, r, tone) in enumerate(effie_locks(9)):
        thin = r < 0.005
        tube(a, pts, [r*k for k in ((1.0, 1.0, 0.9, 0.8, 0.2) if thin else (0.45, 0.88, 1.0, 0.94, 0.50))], 3 if thin else 4, tones[tone], (not thin, False), 1.0 if thin else 0.66, side=(1.0, 0.0, 0.0) if i < 9 else None)
    hoop(a, BUN, (0.0, 0.25, -1.0), 0.0250, 0.0190, 10, 5, 'hair', lambda i, k: 'trim' if (i + k) % 4 == 0 else 0xAD6230 if (i + k) % 4 == 2 else 'hair')              # coiled up in one go, from memory
    turned(a, (0.0, 1.6190, -0.1300), (0.0, 0.25, -1.0), ((0.0, 0.0200), (0.0110, 0.0165), (0.0170, 0.0070)), 7, 'trim', (False, True), lambda i, k: 'hair' if (i + k) % 2 else 'trim')
    for j, (x, y, z, r) in enumerate(DAISIES):
        daisy(a, (x, y, z), r, (0.0, 1.6300, -0.0300), 0.5*j)
    for s in (1, -1):
        a.box((s*0.0785, 1.6120, -0.0040), (0.014, 0.046, 0.028), 'skin')
        turned(a, (s*0.0840, 1.5840, -0.0010), (0, 1, 0), ((-0.0060, 0.0024), (0.0, 0.0062), (0.0060, 0.0024)), 5, PEARL)
    # the face. It is in the middle of a sentence
    gaze(a, 0.0004, 0.0008, 0xE2A58E, 0.0012)
    nose(a, 0.0152, 1.592, 0.1200, 0xEFB9A3, 0.102)
    a.box((0, 1.5615, 0.0805), (0.036, 0.0064, 0.0120), 0x9C5548)
    a.box((0, 1.5552, 0.0790), (0.030, 0.0066, 0.0110), 0x4E1A1E)
    a.box((0, 1.5572, 0.0800), (0.022, 0.0032, 0.0112), 0xF6F0E2)
    a.box((0, 1.5488, 0.0800), (0.030, 0.0068, 0.0120), 0xCB6A62)
    a.box((0, 1.5075, 0.0800), (0.028, 0.0180, 0.0120), 'skin')
    for s in (1, -1):
        tube(a, [(s*0.0120, 1.6530, 0.0845), (s*0.0280, 1.6630, 0.0830), (s*0.0440, 1.6560, 0.0680)], (0.0028, 0.0036, 0.0008), 4, 0xA8683E, (True, False))
        a.box((s*0.0515, 1.6000, 0.0635), (0.031, 0.0240, 0.0310), 0xEDA594)
        a.box((s*0.0205, 1.5615, 0.0785), (0.0090, 0.0064, 0.0110), 0x9C5548)
        a.beam((s*0.0215, 1.5890, 0.0862), (s*0.0315, 1.5610, 0.0798), 0.0030, 'wall', 'matte', depth=0.008)
        for y, d, w in ((1.6150, 67, 0.0210), (1.6340, 39, 0.0140), (1.6260, 37, 0.0150), (1.6180, 39, 0.0130)):
            dash(a, people.frame(prof, y, way(s, d), 0.0022), w, 0.0022, 'wall')


def effie(a, lod):
    a.asset('effie', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.142, 0.112), (0, 0.870, 0.0, 0.164, 0.126), (0, 0.965, 0.0, 0.152, 0.114)][::1 if lod == 0 else 2], (12, 7)[lod], PRINT, bottom=True)
    effie_torso(a, lod)
    effie_head(a, lod)
    for s in (-1, 1):
        effie_leg(a, s, lod)
        effie_shoe(a, s, lod)
        effie_arm(a, s, lod)


# ----------------------------------------------------------------------------
# alec. He does the humming. His tie is what came off the bottom of that frock when she had it taken up
# ----------------------------------------------------------------------------
ALEC = {'skin': 0x744A34, 'wall': 0x4F3021, 'stone': 0x8E4E45, 'hair': 0xECE9E1, 'trim': 0xCDC9BF, 0x9C5548: 0x8E4E45, 0x3A2A22: 0x24150F, 0xF4EFE2: 0xF0E8DB}
CAMEL, CAMEL2, CAMEL3, COCOA, COCOA2, TWEED, TWEED2, SHIRT, SHIRT2 = 0xC39458, 0xA77B44, 0xD6AE76, 0x4B2D1F, 0x63402D, 0x43332B, 0x54423A, 0xF7F0DE, 0xDCD2BB
HORN, HORN2, BROGUE, BROGUE2, WELT = (0x5B3A22, 'paint'), (0x2D1C12, 'paint'), (0x74401F, 'paint'), (0x9A6236, 'paint'), (0x211814, 'rubber')
SUNDAY = ([(0, 0.858, 0.003, 0.203, 0.156), (0, 0.960, 0.005, 0.194, 0.147), (0, 1.060, 0.008, 0.188, 0.140), (0, 1.160, 0.012, 0.194, 0.141), (0, 1.260, 0.013, 0.206, 0.138), (0, 1.325, 0.004, 0.213, 0.127),
           (0, 1.376, -0.003, 0.211, 0.113), (0, 1.412, -0.007, 0.192, 0.100), (0, 1.440, -0.009, 0.133, 0.089), (0, 1.458, -0.009, 0.093, 0.082)], 16)
LAPEL = ((1.075, 1.0, 5.0), (1.145, 6.0, 15.0), (1.235, 11.0, 25.0), (1.300, 15.0, 32.0), (1.336, 17.5, 40.0), (1.348, 18.0, 25.0), (1.424, 28.0, 14.0))                 # height, degrees off the middle, degrees across


def alec_torso(a, lod):
    joint(a, 'torso')
    rings, n = SUNDAY
    front = lambda y: people.on(SUNDAY, y, 90)[2]
    blade = ((1.404, 0.0170), (1.366, 0.0280), (1.290, 0.0410), (1.190, 0.0510), (1.082, 0.0530))                                  # the tie: four and a half inches at the wide end, like they were
    if lod:
        people.stack(a, [rings[i] for i in (0, 2, 4, 5, 7, 9)], 9, CAMEL, top=True)
        neck(a, lod, 1.05)
        people.pad(a, SUNDAY, [1.080, 1.250, 1.424], 74, 106, 1, 0.006, SHIRT)
        people.stack(a, [(0, 1.440, -0.009, 0.080, 0.078), (0, 1.490, -0.006, 0.066, 0.066)], 7, SHIRT)
        solid(a, [([(-0.017, 1.424, 0.118), (0.017, 1.424, 0.118), (0.040, 1.250, front(1.250) + 0.016), (-0.040, 1.250, front(1.250) + 0.016)], (0, 1.3, 0), PRINT), ([(-0.040, 1.250, front(1.250) + 0.016), (0.040, 1.250, front(1.250) + 0.016), (0.030, 1.082, front(1.082) + 0.012), (-0.030, 1.082, front(1.082) + 0.012)], (0, 1.2, 0), PRINT2)], PRINT)
        for y, r, key in ((1.300, 0.022, PETAL2), (1.205, 0.020, PETAL)):
            badge(a, ((0.0, y, front(y) + (0.019 if y > 1.25 else 0.0165)), (1, 0, 0), (0, 1, 0), (0, 0, 1)), ((disc(0.0, 0.0, r, 5), 0.0, key),))
        for s in (1, -1):
            flap(a, SUNDAY, [(y, (90 - s*k, 90 - s*(k + w))) for y, k, w in (LAPEL[0], LAPEL[2], LAPEL[4], LAPEL[6])], 0.016, CAMEL3)
            people.slab(a, people.frame(SUNDAY, 0.950, way(s, 38), 0.004), 0.116, 0.034, 0.009, CAMEL2)
        open_skin(a, collar(((0.0920, 1.4880, 0.012, 0.022, 0.96), (0.1300, 1.4460, 0.006, 0.020, 0.92)), (30, -20, -90, -160, -210)), COCOA)
        badge(a, people.frame(SUNDAY, 1.318, 121, 0.0190), ((disc(0.0, 0.0, 0.020, 6), 0.0, PETAL),))
        for y, d in ((1.036, 78), (1.036, 102), (0.945, 78), (0.945, 102)):
            people.slab(a, people.frame(SUNDAY, y, d, 0.004), 0.028, 0.028, 0.008, *HORN, 0.007)
        people.pad(a, SUNDAY, [1.010, 1.052], -138, -42, 2, 0.010, CAMEL2)
        return
    skin(a, ringed(rings, 16), CAMEL, (False, True), lambda i, k: CAMEL2 if (i*3 + k*5) % 8 == 0 else CAMEL3 if (i*5 + k*3) % 11 == 2 else CAMEL)
    neck(a, lod, 1.05)
    people.pad(a, SUNDAY, [1.070, 1.160, 1.250, 1.340, 1.424], 72, 108, 4, 0.003, SHIRT)
    people.stack(a, [(0, 1.440, -0.009, 0.0800, 0.0780), (0, 1.492, -0.006, 0.0655, 0.0655)], 12, SHIRT)
    for s in (1, -1):                                                                          # a collar you could land a glider with
        a.mesh([(s*0.012, 1.452, 0.0800), (s*0.0750, 1.480, 0.0200), (s*0.0730, 1.430, 0.0860), (s*0.0660, 1.3660, 0.1190)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], SHIRT)
    faces = []
    for (y0, w0), (y1, w1) in zip(blade, blade[1:]):
        for s in (1, -1):
            quad = [(0.0, y0, front(y0) + 0.0125), (s*w0, y0, front(y0) + 0.0070), (s*w1, y1, front(y1) + 0.0070), (0.0, y1, front(y1) + 0.0125)]
            faces += [(f, (0.0, centre(quad)[1], 0.0), PRINT2 if s < 0 else PRINT) for f in proud(quad, (0.0, centre(quad)[1], 0.0))]
    solid(a, faces, PRINT)
    tube(a, [(0.0, 1.3960, front(1.396) + 0.0080), (0.0, 1.4180, 0.1130), (0.0, 1.4370, 0.1030)], (0.0145, 0.0190, 0.0150), 7, PRINT, pick=lambda i, k: PRINT2 if k % 3 == 0 else PRINT)
    for x, y, r, k, t in ((-0.0060, 1.3340, 0.0170, 0, 0.2), (0.0120, 1.2700, 0.0190, 1, 0.8), (-0.0130, 1.2060, 0.0200, 0, 0.5), (0.0080, 1.1440, 0.0190, 1, 0.1)):          # the same flowers, and she matched the pattern
        bloom(a, ((x, y, front(y) + 0.0128), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)), r, PETAL2 if k else PETAL, PETAL if k else PIP, t, 0.0016)
    for s in (1, -1):
        flap(a, SUNDAY, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in LAPEL], 0.0115 + 0.0010*(s < 0), CAMEL3, lambda i, k: CAMEL if k == 1 and i in (2, 3) else CAMEL3)
        flap(a, SUNDAY, [(y, [90 - s*(k + w*f) for f in (0.0, 0.5, 1.0)]) for y, k, w in ((1.352, 18.0, 25.5), (1.386, 22.5, 20.5), (1.426, 28.5, 15.0))], 0.0150, COCOA, lambda i, k: COCOA2 if i == 0 else COCOA)
        people.slab(a, people.frame(SUNDAY, 0.950, way(s, 38)), 0.120, 0.036, 0.0085, CAMEL2, 'matte', 0.003)
        for (y0, d0), (y1, d1) in (((1.330, 18), (1.250, 40)), ((1.330, -22), (1.240, -46)), ((1.180, -20), (1.100, -48)), ((1.150, 20), (1.060, 40)), ((1.020, 14), (0.900, -6))):
            fold(a, SUNDAY, (y0, way(s, d0)), (y1, way(s, d1)), 0.030, 0.010, CAMEL3 if d0 > 0 else CAMEL)
        for y in (1.040, 0.945):
            fr = people.frame(SUNDAY, y, 90 + s*13)
            coin(a, fr, 0.0155, 9, 0.0070, HORN)
            badge(a, fr, ((disc(0.0, 0.0, 0.0070, 5), 0.0084, HORN2),))
        coin(a, people.frame(SUNDAY, 1.031, -90 + s*42, 0.0070), 0.0115, 8, 0.0060, HORN)
    people.slab(a, people.frame(SUNDAY, 0.998, way(1, 40)), 0.074, 0.024, 0.0075, CAMEL2, 'matte', 0.003)
    open_skin(a, collar(((0.0800, 1.4540, 0.004, 0.012, 0.98), (0.0930, 1.4880, 0.012, 0.020, 0.96), (0.1180, 1.4700, 0.008, 0.030, 0.94), (0.1310, 1.4450, 0.006, 0.020, 0.92)), (38, 16, -10, -36, -63, -90, -117, -144, -170, -196, -218)), COCOA, lambda i, k: COCOA2 if i == 1 or (i == 2 and k % 3 == 1) else COCOA)
    flap(a, SUNDAY, [(0.862, (69.0, 72.0)), (0.960, (69.0, 72.0)), (1.066, (71.0, 74.0))], 0.0045, CAMEL2)                                                                      # left over right
    c, u, v, m = people.frame(SUNDAY, 1.322, 121, 0.0140)
    daisy(a, people.add(c, m, 0.0040), 0.0205, people.add(c, m, -0.10), 0.3)                       # one for him. She put it in, so it is straight
    tube(a, [people.add(c, v, -0.034), people.add(people.add(c, v, -0.014), m, 0.0030), people.add(c, m, 0.0030)], 0.0016, 3, 0x5C7A3C, (False, False))
    people.pad(a, SUNDAY, [1.010, 1.054], -138, -42, 5, 0.0070, CAMEL2)
    people.pad(a, SUNDAY, [0.862, 0.930, 1.002], -92, -88, 1, 0.0045, CAMEL2)
    people.pad(a, SUNDAY, [1.062, 1.200, 1.330], -91, -89, 1, 0.0035, CAMEL2)


def alec_leg(a, s, lod):
    """Coat to y 0.586 on the thigh, and trousers with a bit of a flare that he has never explained."""
    coat = ((0.598, 0.202, 0.152, 0.122, 0.008, 9, 0.0), (0.586, 0.215, 0.165, 0.135, 0.008, 9, 0.008), (0.700, 0.210, 0.157, 0.134, 0.006, 6, 0.0), (0.850, 0.197, 0.1490, 0.1400, 0.003, 3, 0.0), (0.925, 0.182, 0.135, 0.130, 0.002, 2, 0.0))
    thigh = ([(s*KNEE, 0.470, 0.014, 0.0730, 0.0800, 0, 0.008), (s*(KNEE + 0.0005), 0.545, 0.014, 0.0770, 0.0850, 0.008, -0.012), (s*HIP, 0.700, 0.007, 0.0810, 0.0900), (s*HIP, 0.905, 0.000, 0.0880, 0.1000)], 12)
    shin = ([(s*ANKLE, 0.150, 0.006, 0.0840, 0.1050, 0.010), (s*ANKLE, 0.160, 0.006, 0.0900, 0.1120, 0.010), (s*ANKLE, 0.250, 0.000, 0.0800, 0.0950), (s*(KNEE - 0.001), 0.360, -0.002, 0.0720, 0.0820, 0, 0.008), (s*(KNEE - 0.001), 0.440, 0.004, 0.0700, 0.0770, 0, -0.008), (s*KNEE, 0.526, 0.012, 0.0725, 0.0795)], 12)
    joint(a, 'thigh', s)
    if lod:
        drape(a, panels((coat[1], coat[3], coat[4]), s, 5, -0.0025*s), s, CAMEL, lambda i, k: CAMEL2 if k == 0 or (i + k) % 3 == 0 else CAMEL)
        people.stack(a, [thigh[0][0][:5], thigh[0][2][:5]], 7, TWEED)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (1, 3, 5)], 7, TWEED)
        return
    drape(a, panels(coat, s, 9, -0.0025*s), s, CAMEL, lambda i, k: CAMEL2 if k == 0 or i == 0 or (i*2 + k) % 5 == 0 else CAMEL3 if (i + 2*k) % 7 == 1 else CAMEL)
    skin(a, ringed(thigh[0], 12), TWEED, pick=lambda i, k: TWEED2 if (i*5 + k*3) % 7 == 0 else TWEED)
    joint(a, 'shin', s)
    skin(a, ringed(shin[0], 12), TWEED, pick=lambda i, k: TWEED2 if i == 0 or (i*7 + k*5) % 9 == 0 else TWEED)
    people.pad(a, shin, [0.172, 0.340, 0.505], way(s, 87), way(s, 91), 1, 0.0050, TWEED2)         # pressed under the mattress
    fold(a, shin, (0.300, way(s, 60)), (0.240, way(s, 112)), 0.030, 0.008, TWEED2)


def alec_shoe(a, s, lod):
    """Brown brogues, best, on their fourth set of soles."""
    cx = s*ANKLE
    foot(a, s, lod, ((-0.098, 0.0330, 0.108), (-0.074, 0.0450, 0.122), (-0.020, 0.0470, 0.118), (0.040, 0.0460, 0.100), (0.098, 0.0490, 0.082), (0.150, 0.0440, 0.072), (0.194, 0.0220, 0.056)),
         ((-0.106, 0.030), (-0.080, 0.0470), (0.030, 0.0490), (0.104, 0.0530), (0.162, 0.0470), (0.206, 0.0240)), BROGUE, WELT, lambda i, k: BROGUE2 if (i == 4 and k in (2, 3, 4)) or (i == 1 and k in (1, 5)) else HORN2 if i == 5 and k in (0, 6) else BROGUE, 0.030, 0.034)
    if lod:
        return
    for z, y in ((0.030, 0.1070), (0.050, 0.1010), (0.070, 0.0950)):
        tube(a, [(cx - 0.024, y - 0.006, z), (cx, y + 0.001, z + 0.003), (cx + 0.024, y - 0.006, z)], 0.0028, 3, HORN2, (False, False))
    for x in (-0.026, -0.013, 0.0, 0.013, 0.026):                                              # punched toecap
        dash(a, ((cx + x, 0.0752 - 0.47*max(0.0, abs(x) - 0.0165), 0.1360 - 6.0*x*x), (1.0, 0.0, 0.0), (0.0, 0.19, -0.982), (0.0, 0.982, 0.19)), 0.0056, 0.0056, HORN2, 0.0030)
    a.box((cx, 0.0150, -0.066), (0.084, 0.030, 0.070), *WELT)


def alec_arm(a, s, lod):
    """Right hand in the glove and nearly flat, for the small of her back. Left hand bare, palm open, for hers."""
    up, low = sleeve(a, s, lod, 1.02, CAMEL, 0.904, 1.02, lambda i, k: CAMEL2 if (i*3 + k*5) % 8 == 0 else CAMEL3 if (i*5 + k*2) % 13 == 4 else CAMEL)
    if s > 0:
        glove(a, s, lod, 0.12, 1.05)
    else:
        people.stack(a, [(s*WRIST, 0.868, 0.0300, 0.0345, 0.0386), (s*WRIST, 0.920, 0.0265, 0.0370, 0.0413)], (12, 6)[lod], SHIRT, bottom=True)
        hand(a, s, lod, 'skin', 0.36, 1.05)
    if lod:
        return
    if s < 0:
        ring_on(a, s, 0.36, 1.05, GOLD)
        coin(a, people.frame(([(s*WRIST, 0.868, 0.0300, 0.0345, 0.0386), (s*WRIST, 0.920, 0.0265, 0.0370, 0.0413)], 12), 0.884, way(s, -30)), 0.0050, 6, 0.0040, GOLD)
        for j, x in enumerate((0.0160, 0.0220, 0.0222, 0.0180)):
            dash(a, ((s*(WRIST + x + 0.0020), 0.8010, 0.047 + (FINGERS[j][0] - 0.047)*1.05), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0105, 0.0130, 'wall')
    for y in (0.922, 0.942):
        coin(a, people.frame(low, y, way(s, -38)), 0.0068, 6, 0.0050, HORN)


HALO = ((0, 1.7080), (22, 1.7080), (40, 1.7000), (58, 1.6860), (70, 1.6560), (78, 1.6220), (86, 1.6200), (94, 1.6460), (108, 1.6380), (124, 1.6000), (150, 1.5800), (180, 1.5760))                     # degrees from the nose, height of the hairline
DEEP = ((0, 0.0260), (40, 0.0320), (75, 0.0440), (110, 0.0470), (180, 0.0460))                     # and how far it stands off his head


def cloud(a, lv, n, root, fine=0, lod=0):
    """His hair. It went white and it stayed the shape it was in 1976. One function for both heads."""
    loops, top = [], 1.7520
    steps = ((0.0, 0.0), (0.30, 0.94), (0.80, 1.0)) if lod else ((0.0, 0.0), (0.06, 0.55), (0.28, 0.92), (0.55, 1.0), (0.80, 1.0), (1.0, 0.98))
    turn = lambda th: abs((((th + pi) % tau) - pi)*180/pi)
    for i, (f, g) in enumerate(steps):
        loop = []
        for k in range(n):
            th = pi/2 - tau*(k + 0.5)/n
            low, stand = table(HALO, turn(th)), table(DEEP, turn(th))
            lump = 1 + (0.0 if lod else 0.09*sin(5*th + 2.0*i) + 0.06*sin(9*th - 3.1*i))
            loop.append(on_head(lv, low + (top - low)*f + (0.0035*sin(4*th + 1.7*i) if 0 < i < 5 and lod == 0 else 0.0), th, root if i == 0 else g*stand*lump))
        loops.append(loop)
    for y, k_ in (((1.7960, 0.55),) if lod else ((1.7830, 0.75), (1.8040, 0.41))):
        c = (0.0, 0.0, portraits.CZ - 0.0140)
        loops.append([(p[0]*k_, y + (0.0 if lod else 0.0020*sin(3.0*j)), c[2] + (p[2] - c[2])*k_) for j, p in enumerate(loops[len(steps) - 1])])
    skin(a, loops, 'hair', (False, True), lambda i, k: 0xFAF8F3 if (3*k + 2*i) % 7 == 0 else 'trim' if (k + 2*i) % 5 == 0 or i == 0 else 'hair')
    for j in range(fine):                                                                      # and the curl in it
        th, f = 2.39996*j, 0.12 + 0.88*(j + 0.5)/fine
        low, stand = table(HALO, turn(th)), table(DEEP, turn(th))
        r = (0.0165 if fine > 20 else 0.0215)*(1 + 0.16*sin(2.7*j))
        portraits.coil(a, on_head(lv, low + (top - low)*f + 0.004, th, 0.86*stand - 0.002), r, 5 if fine > 20 else 4, j, ('hair', 'matte') if j % 3 else ('trim', 'matte'))


def street():
    """The portrait head brought down to the size of the walking one, for hair to stand on."""
    return [(y, 0.965*rx, 0.98*f, 0.94*b, jaw) for y, rx, f, b, jaw in portraits.BASE]


def alec_head(a, lod):
    joint(a, 'head')
    prof = skull(a, lod, 0.995, 0.004, 0.003)
    cloud(a, street(), (16, 9)[lod], -0.0080, (20, 0)[lod], lod)
    if lod:
        a.mesh([(0, 1.646, 0.082), (0, 1.588, 0.122), (-0.0200, 1.580, 0.082), (0.0200, 1.580, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 0x6C4430)
        a.box((0, 1.5700, 0.0860), (0.056, 0.012, 0.016), 'hair')
        a.box((0, 1.5560, 0.0800), (0.034, 0.010, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.0820, 1.6120, -0.0040), (0.018, 0.046, 0.030), 'skin')
            a.box((s*0.027 + 0.001, 1.6270, 0.0835), (0.018, 0.009, 0.010), 0x3A2A22)
            a.box((s*0.0290, 1.6540, 0.0860), (0.034, 0.009, 0.013), 'hair')
        return
    gaze(a, 0.0024, 0.0002, 0x65402C, 0.0012)
    nose(a, 0.0208, 1.587, 0.1230, 0x6C4430, 0.103)
    a.box((0, 1.5580, 0.0800), (0.036, 0.0066, 0.0120), 0x9C5548)
    a.box((0, 1.5505, 0.0800), (0.031, 0.0074, 0.0125), 0xA05A50)
    a.box((0, 1.5040, 0.0790), (0.036, 0.0220, 0.0140), 'skin')
    for s in (1, -1):
        a.box((s*0.0815, 1.6120, -0.0040), (0.018, 0.050, 0.030), 'skin')
        a.box((s*0.0905, 1.6120, -0.0040), (0.004, 0.028, 0.014), 'wall')
        tube(a, [(s*0.0020, 1.5730, 0.0905), (s*0.0170, 1.5700, 0.0890), (s*0.0320, 1.5610, 0.0770), (s*0.0385, 1.5520, 0.0690)], (0.0058, 0.0072, 0.0060, 0.0014), 5, 'hair', (True, False), pick=lambda j, k: 'trim' if (j + k) % 3 == 0 else 'hair')            # a moustache for humming through
        tube(a, [(s*0.0110, 1.6500, 0.0880), (s*0.0290, 1.6600, 0.0880), (s*0.0470, 1.6520, 0.0690)], (0.0050, 0.0074, 0.0018), 5, 'hair', (True, False), pick=lambda j, k: 'trim' if k == 2 else 'hair')
        a.box((s*0.0520, 1.5990, 0.0630), (0.032, 0.0230, 0.0300), 0x83563F)
        a.beam((s*0.0260, 1.5880, 0.0850), (s*0.0385, 1.5600, 0.0750), 0.0032, 'wall', 'matte', depth=0.008)
        for y, d, w in ((1.6140, 66, 0.0230), (1.6320, 39, 0.0150), (1.6240, 37, 0.0160), (1.6160, 39, 0.0140), (1.6820, 76, 0.0240)):
            dash(a, people.frame(prof, y, way(s, d), 0.0022), w, 0.0026, 'wall')


def alec(a, lod):
    a.asset('alec', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.148, 0.116), (0, 0.870, 0.0, 0.174, 0.132), (0, 0.965, 0.0, 0.166, 0.124)][::1 if lod == 0 else 2], (12, 7)[lod], TWEED, bottom=True)
    alec_torso(a, lod)
    alec_head(a, lod)
    for s in (-1, 1):
        alec_leg(a, s, lod)
        alec_shoe(a, s, lod)
        alec_arm(a, s, lod)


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


# across an eye from the nose out: where the lid folds, where it stops when it is open, and the top of the lower lid, pushed up by the cheek. Shut, the one comes down to meet the other
ACROSS, CREASE, LASHES, RISE = (0.0158, 0.0228, 0.0310, 0.0396, 0.0474), (1.6318, 1.6368, 1.6384, 1.6374, 1.6330), (1.6238, 1.6282, 1.6290, 1.6284, 1.6258), (1.6194, 1.6179, 1.6176, 1.6182, 1.6208)


def strip(a, O, s, rows, key, key2=None):
    """Faces between lines that run across an eye. rows are (heights, lift of the middle, lift of the ends)."""
    lines = [[O(s*x, y, h1 if k in (0, 4) else h0) for k, (x, y) in enumerate(zip(ACROSS, ys))] for ys, h0, h1 in rows]
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(4):
            portraits.out(a, [p[k], p[k + 1], q[k + 1], q[k]], BACK, *full(key2 if key2 and i == 0 and k in (0, 3) else key))


def smiling(a, O, key, dark, under, heavy=0.0):
    """Lids with some weight in them, and lower lids that a smile has got into."""
    down = lambda ys, d: tuple(y - d for y in ys)
    for s in (1, -1):
        strip(a, O, s, ((down(CREASE, 0.6*heavy), 0.0010, 0.0010), (tuple(0.42*u + 0.58*v - heavy for u, v in zip(CREASE, LASHES)), 0.0062, 0.0050), (down(LASHES, heavy), 0.0052, 0.0044)), key, dark)
        strip(a, O, s, ((RISE, 0.0062, 0.0034), (down(RISE, 0.0032), 0.0058, 0.0030), (down(RISE, 0.0072), 0.0010, 0.0008)), under)


def shut(a, O, key, lash, heavy=0.0):
    """Closed eyes that work: the lid comes all the way down over the ball to the lower lid, and the lashes lie where they meet."""
    a.part('closed', portraits.PIVOT)
    meet = tuple(y + 0.0004 for y in RISE)
    for s in (1, -1):
        strip(a, O, s, ((tuple(y - heavy for y in LASHES), 0.0052, 0.0044), (tuple(0.5*(u - heavy) + 0.5*v for u, v in zip(LASHES, meet)), 0.0090, 0.0060), (meet, 0.0072, 0.0046)), key)
        stroke(a, O, [(s*x, y + 0.0002) for x, y in zip(ACROSS, meet)] + [(s*0.0515, 1.6202)], (0.0004, 0.0009, 0.0011, 0.0011, 0.0009, 0.0002), 0.0082, lash)
    a.part('head', portraits.PIVOT)


def scalp(a, lv, line, n, m, lift, tone, crown):
    """Hair close to a portrait head from a hairline to the crown, for longer hair to grow out of. line gives (degrees from the nose, height) for one side."""
    loops, top = [], 1.7470
    for i in range(m + 1):
        loop = []
        for k in range(n):
            th = pi/2 - tau*(k + 0.5)/n
            low = table(line, abs((((th + pi) % tau) - pi)*180/pi))
            loop.append(on_head(lv, low + (top - low)*i/m, th, 0.0010 if i == 0 else lift + (0.0010 if k % 2 else -0.0010)))
        loops.append(loop)
    loops.append([(crown[0] + (p[0] - crown[0])*0.45, crown[1] + (p[1] - crown[1])*0.20, crown[2] + (p[2] - crown[2])*0.45) for p in loops[m]])
    skin(a, loops, 'hair', (False, True), tone)


# ----------------------------------------------------------------------------
# effie, close. He asked her at a do like this one, and she is telling you what he had on
# ----------------------------------------------------------------------------
def portraiteffie(a):
    P = dict(wide=0.985, cheek=0.0050, jaw=0.0004, chin=0.0008, taper=0.94, soft=0.0042, smile=(0.0040, 0.0046), lipw=0.0160, full=0.0046, iris=0x5F9A7E, brows=(0.0022, 0.0042), browy=1.6485, browtilt=0.0002, browth=0.0034,
             browkey=(0xA8683E, 'matte'), nose=(0.0388, 0.0138, 0.0226), eyeopen=0.98, eyelift=0.0012, gaze=0.0014)
    lv, O = bare_face(a, 'portraiteffie', P)
    T = jawline(lv)
    dark, soft, rose, rose2, glow, freckle = 0xD59A82, 0xE6B49E, 0xF0A696, 0xE99484, 0xFBDDCD, 0xD08E68
    nostrils(a, O, 0.0118, 1.6042, 0xF0B7A2, 0xA0604E, 0.0096)
    swell(a, O, [(-0.0076, 1.5990), (0.0076, 1.5990), (0.0094, 1.6052), (0.0, 1.6100), (-0.0094, 1.6052)], 0.0264, 0xEFAF9B, 0xF7C6B2)
    parted(a, O, 0.0252, (0.0070, 0.0078), 0.0088, 'stone', y=1.5650, up=0.0046, down=0.0062, teeth=((0.0010, 0.0066, 0.0054), (-0.0010, -0.0066, 0.0054), (0.0070, 0.0118, 0.0047), (-0.0070, -0.0118, 0.0047), (0.0122, 0.0160, 0.0042), (-0.0122, -0.0160, 0.0042)))
    smiling(a, O, 0xEBBAA2, dark, 0xEFC1AC, 0.0004)
    for s in (1, -1):
        for y0, y1 in ((1.6250, 1.6350), (1.6212, 1.6268), (1.6176, 1.6172), (1.6142, 1.6078), (1.6108, 1.5996)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0655, y1)], (0.0007, 0.0002), 0.0024, dark)
        swell(a, O, [(s*0.0330, 1.5950), (s*0.0490, 1.5830), (s*0.0695, 1.5930), (s*0.0725, 1.6080), (s*0.0550, 1.6120), (s*0.0410, 1.6090)], 0.0140, rose, rose2)
        stroke(a, O, [(s*0.0215, 1.5985), (s*0.0325, 1.5890), (s*0.0368, 1.5770), (s*0.0345, 1.5650)], (0.0003, 0.0014, 0.0014, 0.0003), 0.0032, dark)
        stroke(a, T, [(s*0.0450, 1.5780), (s*0.0485, 1.5660), (s*0.0455, 1.5545)], (0.0002, 0.0010, 0.0002), 0.0028, dark)
        stroke(a, O, [(s*0.0170, 1.6545), (s*0.0300, 1.6590), (s*0.0420, 1.6570)], (0.0002, 0.0006, 0.0002), 0.0020, soft)
        for x, y in ((0.0150, 1.6110), (0.0215, 1.6060), (0.0265, 1.6080), (0.0315, 1.6045), (0.0100, 1.6215), (0.0275, 1.5995), (0.0110, 1.6840), (0.0290, 1.6800), (0.0385, 1.6720)):                                # freckles. He counted them once
            x += 0.0014*sin(900*y + s)
            portraits.out(a, [O(s*x - 0.0011, y, 0.0026), O(s*x + 0.0011, y, 0.0026), O(s*x, y + 0.0019, 0.0026)], BACK, freckle)
    for y, w in ((1.6700, 0.030), (1.6790, 0.024)):
        stroke(a, O, [(-w, y), (-0.3*w, y + 0.0018), (0.35*w, y + 0.0016), (w, y - 0.0002)], (0.0002, 0.0007, 0.0007, 0.0002), 0.0020, soft)
    for y in (1.5060, 1.4910):
        stroke(a, O, [(-0.0310, y + 0.0040), (0.0010, y), (0.0320, y + 0.0036)], (0.0002, 0.0009, 0.0002), 0.0018, dark)
    swell(a, T, [(-0.0125, 1.5395), (0.0, 1.5345), (0.0125, 1.5395), (0.0096, 1.5475), (-0.0096, 1.5475)], 0.0070, 'skin', glow)
    # hair, the colour it was, up the way it was. Drawn on the walking head and let out to fit this one
    tones = ('hair', 'trim', 0xAD6230)
    fit = lambda p: (1.03*p[0], 1.6240 + 1.06*(p[1] - 1.62), 1.10*p[2] - 0.004 if p[2] < 0 else p[2] + 0.005)
    scalp(a, lv, [(0, 1.7040), (16, 1.7030), (34, 1.6980), (50, 1.6870), (64, 1.6700), (76, 1.6440), (88, 1.6350), (104, 1.6340), (124, 1.5950), (152, 1.5740), (180, 1.5700)], 26, 4, 0.0095, lambda i, k: 'trim' if (k*3 + i) % 8 == 0 else 0xAD6230 if (k + 2*i) % 7 == 0 else 'hair', (0.0, 1.7740, -0.020))
    for i, (pts, r, tone) in enumerate(effie_locks(12)):
        pts, thin = [fit(p) for p in pts], r < 0.005
        tube(a, pts, [r*k for k in ((1.0, 1.0, 0.9, 0.8, 0.2) if thin else (0.45, 0.92, 1.06, 1.0, 0.50))], 4 if thin else 6, tones[tone], (not thin, False), 1.0 if thin else 0.66, side=(1.0, 0.0, 0.0) if i < 12 else None, pick=None if thin else lambda j, k, t=tone: 'trim' if k == 1 and t == 0 else 0xAD6230 if k == 4 and t == 0 else tones[t])
        if i % 2 == 0 and i < 12:                                                              # strands that have made their own arrangements
            tube(a, [people.add(people.add(p, (0.0, 1.0, 0.0), 0.80*r*k), (1.0, 0.0, 0.0), 0.35*r) for p, k in zip(pts, (0.4, 0.9, 1.0, 0.7, 0.2))], (0.0008, 0.0026, 0.0028, 0.0022, 0.0004), 4, tones[(tone + 1) % 3], (False, False))
    hoop(a, fit(BUN), (0.0, 0.25, -1.0), 0.0262, 0.0200, 16, 7, 'hair', lambda i, k: 'trim' if (i + k) % 5 == 0 else 0xAD6230 if (i + k) % 5 == 3 else 'hair')
    turned(a, fit((0.0, 1.6190, -0.1290)), (0.0, 0.25, -1.0), ((0.0, 0.0215), (0.0100, 0.0190), (0.0170, 0.0110), (0.0200, 0.0040)), 9, 'trim', (False, True), lambda i, k: 'hair' if (i + k) % 2 else 'trim')
    for j, (x, y, z, r) in enumerate(DAISIES):
        p = fit((x, y, z))
        n = people.unit(people.sub(p, fit((0.0, 1.6300, -0.0300))))
        u = people.unit(people.cross((0.0, 1.0, 0.0), n))
        bloom(a, (p, u, people.cross(n, u), n), 1.05*r, PETAL, PIP, 0.5*j, 0.0010, 9)
        coin(a, (people.add(p, n, 0.0020), u, people.cross(n, u), n), 0.30*r, 7, 0.0022, PIP, 0.6)
    ex = portraits.between(lv, 1.62)[1]
    for s in (1, -1):
        turned(a, (s*(ex + 0.0110), 1.5790, -0.0100), (0, 1, 0), ((-0.0062, 0.0022), (-0.0038, 0.0052), (0.0, 0.0064), (0.0038, 0.0052), (0.0062, 0.0022)), 7, PEARL)
        tube(a, [(s*(ex + 0.0110), 1.5846, -0.0100), (s*(ex + 0.0100), 1.5930, -0.0120)], 0.0010, 3, GOLD, (False, False))
    portraits.eyes(a, O, P)
    shut(a, O, 0xEBBAA2, 0x8A4E30, 0.0004)


# ----------------------------------------------------------------------------
# alec, close. Third verse
# ----------------------------------------------------------------------------
def portraitalec(a):
    P = dict(wide=1.000, cheek=0.0030, jaw=0.0036, chin=0.0026, taper=0.78, soft=0.0030, smile=(0.0026, 0.0044), lipw=0.0236, full=0.0082, iris=0x4A2E1C, brows=(0.0, 0.0), browy=1.6460, browtilt=0.0010, browth=0.0010, browkey=('skin', 'matte'),
             nose=(0.0420, 0.0196, 0.0256), eyeopen=0.86, eyelift=0.0002, gaze=0.0014)
    lv, O = bare_face(a, 'portraitalec', P, 0.004)
    T = jawline(lv)
    dark, soft, warm, glow = 0x4F3021, 0x5F3B29, 0x84543E, 0x9A684E
    bridge(a, O, 0.0138, 0.0256, 0.0104, 'skin')
    nostrils(a, O, 0.0182, 1.6000, 0x7A4E38, 0x33190F, 0.0122)
    swell(a, O, [(-0.0086, 1.5960), (0.0086, 1.5960), (0.0106, 1.6026), (0.0, 1.6080), (-0.0106, 1.6026)], 0.0296, 0x7A4E38, glow)
    swell(a, O, [(-0.0130, 1.5600), (0.0, 1.5572), (0.0130, 1.5600), (0.0088, 1.5640), (-0.0088, 1.5640)], 0.0064, 0xA05C50, 0xB06A5C)
    smiling(a, O, 0x6A4330, dark, 0x68412E, 0.0022)
    for s in (1, -1):
        for y0, y1 in ((1.6250, 1.6350), (1.6210, 1.6262), (1.6172, 1.6160), (1.6135, 1.6060)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0660, y1)], (0.0008, 0.0002), 0.0024, dark)
        swell(a, O, [(s*0.0350, 1.5960), (s*0.0500, 1.5850), (s*0.0700, 1.5960), (s*0.0720, 1.6100), (s*0.0540, 1.6120), (s*0.0420, 1.6085)], 0.0122, warm, glow)
        stroke(a, O, [(s*0.0265, 1.5985), (s*0.0375, 1.5880), (s*0.0430, 1.5740), (s*0.0415, 1.5590)], (0.0003, 0.0016, 0.0017, 0.0004), 0.0034, dark)
        stroke(a, T, [(s*0.0515, 1.5830), (s*0.0545, 1.5700), (s*0.0510, 1.5560)], (0.0002, 0.0012, 0.0002), 0.0028, dark)
        stroke(a, O, [(s*0.0050, 1.6590), (s*0.0062, 1.6460)], (0.0003, 0.0008), 0.0024, dark)
        for i in range(7):                                                                     # eyebrows that keep the time
            x = 0.0100 + 0.0062*i
            root = O(s*x, 1.6480 + 0.0074*sin(pi*(i + 0.9)/7.6) + (0.0024 if s > 0 else 0.0), 0.0028)
            tip = (root[0] + s*(0.0058 + 0.0010*i), root[1] + 0.0062 - 0.0011*i, root[2] + 0.0072 - 0.0008*i)
            tube(a, [root, people.add(people.mix(root, tip, 0.5), (0, 0.0016, 0.0022)), tip], (0.0044, 0.0046, 0.0006), 4, 'trim' if i % 3 == 1 else 'hair', (True, False))
        for i in range(8):                                                                     # and the moustache, that has every tune he knows in it
            x = 0.0024 + 0.0044*i
            root = O(s*x, 1.5800 - 0.0002*i*i, 0.0042)
            tip = (root[0] + s*(0.0052 + 0.0012*i), root[1] - 0.0112 - 0.0006*i, root[2] + 0.0046 - 0.0009*i)
            tube(a, [root, people.add(people.mix(root, tip, 0.5), (0, 0.0010, 0.0034)), tip], (0.0036, 0.0044, 0.0008), 4, 'trim' if i % 3 == 2 else 'hair', (True, False))
    for y, w in ((1.6700, 0.036), (1.6780, 0.040), (1.6860, 0.036)):
        stroke(a, O, [(-w, y - 0.0010), (-0.35*w, y + 0.0014), (0.30*w, y + 0.0016), (w, y + 0.0012)], (0.0002, 0.0009, 0.0009, 0.0002), 0.0020, soft)
    for y in (1.5030, 1.4890):
        stroke(a, O, [(-0.0320, y + 0.0044), (0.0010, y), (0.0330, y + 0.0040)], (0.0002, 0.0010, 0.0002), 0.0018, dark)
    swell(a, T, [(-0.0150, 1.5365), (0.0, 1.5305), (0.0150, 1.5365), (0.0115, 1.5455), (-0.0115, 1.5455)], 0.0082, 'skin', glow)
    cloud(a, lv, 24, 0.0010, 46)
    portraits.eyes(a, O, P)
    shut(a, O, 0x6A4330, 0x1E100A, 0.0022)


# ----------------------------------------------------------------------------
# hallchair. Somebody's kitchen, then the hall's kitchen, then every do since. No two of them came with the same table
# ----------------------------------------------------------------------------
PAINT, PAINT2, PAINT3 = ('paint', 'paint'), ('paintDark', 'paint'), ('paintLight', 'paint')
ELM, ELM2, ELM3, BARE, UNDER, UNDER2, BROOM, TWINE, TWINE2, FERRULE = 0xC79C66, 0xAE8350, 0xDDB988, 0xD3AC78, 0xEADFC2, 0x7C3226, 0xCDB083, 0xD9C28C, 0xB39A66, (0x1D1F21, 'rubber')
PLAN = ((0.2180, 0.1600), (0.1960, 0.1980), (0.1500, 0.2120), (-0.1500, 0.2120), (-0.1960, 0.1980), (-0.2180, 0.1600), (-0.2000, -0.1500), (-0.1860, -0.1860), (-0.1500, -0.2000), (0.1500, -0.2000), (0.1860, -0.1860), (0.2000, -0.1500))
POST = ((0.1760, 0.0000, -0.2300), (0.1725, 0.2000, -0.1900), (0.1690, 0.4200, -0.1780), (0.1720, 0.6000, -0.2060), (0.1775, 0.7800, -0.2500), (0.1800, 0.8900, -0.2830))         # back leg and back in one, right side


def on_post(y):
    """Middle of the right-hand post at height y, as (x, z)."""
    return table([(p[1], p[0]) for p in POST], y), table([(p[1], p[2]) for p in POST], y)


def on_leg(y):
    """Middle of the right-hand front leg at height y, as (x, z). It splays."""
    return 0.1860 - 0.0340*y, 0.1840 - 0.0580*y


def rung(a, p, q, r, lod, tones):
    """A turned stretcher, fattest in the middle. tones are (underneath, on top)."""
    d = people.sub(q, p)
    if lod:
        tube(a, [p, q], 0.90*r, 3, tones[0], (False, False))
        return
    tube(a, [people.add(p, d, t) for t in (0.0, 0.16, 0.50, 0.84, 1.0)], [r*k for k in (0.62, 0.86, 1.0, 0.86, 0.62)], 6, tones[0], (False, False), pick=lambda i, k: tones[1] if i in (1, 2) and k in (0, 4, 5) else tones[0])


def hallchair(a, lod):
    a.asset('hallchair', lod)
    shape = [PLAN[i] for i in (0, 1, 4, 5, 6, 7, 10, 11)] if lod else PLAN
    ring = lambda y, g, e=0.0: [(g*x, y, g*z + e) for x, z in shape]
    if lod:
        skin(a, [ring(0.4120, 0.97), ring(0.4500, 1.0)], PAINT, (True, True), lambda i, k: PAINT2 if k % 2 else PAINT)
        solid(a, [([(x, 0.4512, z) for x, z in ((0.170, 0.170), (-0.170, 0.170), (-0.155, -0.150), (0.155, -0.150))], (0, 0, 0), None)], BARE)
    else:                                                                                      # one plank of elm, painted round the edge by the hall and polished on top by everybody else
        skin(a, [ring(0.4120, 0.930), ring(0.4150, 0.975), ring(0.4230, 1.0), ring(0.4400, 1.0), ring(0.4490, 0.985), ring(0.4500, 0.940)], PAINT, (True, False),
             lambda i, k: PAINT2 if i < 2 else BARE if k == 2 and i > 2 else PAINT3 if i == 4 else PAINT)
        dish, faces = [ring(0.4500, 0.940), ring(0.4460, 0.660, -0.006), ring(0.4438, 0.300, -0.010)], []
        for i, (p, q) in enumerate(zip(dish, dish[1:])):
            for k in range(12):
                quad = [p[k], p[(k + 1) % 12], q[(k + 1) % 12], q[k]]
                c = (centre(quad)[0], 0.0, centre(quad)[2])
                faces += [(f, c, ELM3 if i and k % 3 else ELM2 if (3*k + i) % 5 == 0 else ELM) for f in proud(quad, c)]
        solid(a, faces + [(dish[2], (0.0, 0.0, 0.0), ELM3)], ELM)
    for s in (1, -1):
        side = lambda y, s=s: (s*on_leg(y)[0], y, on_leg(y)[1])
        foot_, head = side(0.012 if s > 0 and lod == 0 else 0.0), side(0.4180)
        if lod:
            tube(a, [foot_, side(0.300), head], (0.0140, 0.0195, 0.0190), 4, PAINT, (False, False))
            tube(a, [(s*p[0], p[1], p[2]) for p in (POST[0], POST[2], POST[5])], (0.0150, 0.0185, 0.0130), 4, PAINT2, (False, True))
            continue
        axis, long_ = people.unit(people.sub(foot_, head)), sqrt(people.dot(people.sub(foot_, head), people.sub(foot_, head)))
        rows = ((0.0, 0.0195), (0.0340, 0.0205), (0.0440, 0.0148), (0.0540, 0.0208), (0.0680, 0.0152), (0.1300, 0.0200), (0.2280, 0.0208), (0.2960, 0.0166), (0.3080, 0.0204), (0.3200, 0.0150), (long_ - 0.0060, 0.0132), (long_, 0.0140))
        turned(a, head, axis, rows, 8, PAINT, (False, True), lambda i, k: PAINT2 if i in (1, 3, 8) else UNDER if i == 5 and k == 2 else BARE if i == 9 and k in (1, 2, 3) else PAINT3 if i in (2, 7) and k % 2 else PAINT)
        tube(a, [(s*p[0], p[1], p[2]) for p in POST], (0.0145, 0.0175, 0.0195, 0.0175, 0.0155, 0.0118), 7, PAINT, (True, True), 0.88, pick=lambda i, k: PAINT2 if (i + 2*k) % 5 == 0 else BARE if i == 0 and k in (2, 3) else PAINT3 if i == 4 and k in (1, 5) else PAINT)
    # rungs: two each side, two in front, one behind
    leg, post = (lambda s, y: (s*on_leg(y)[0], y, on_leg(y)[1])), (lambda s, y: (s*on_post(y)[0], y, on_post(y)[1]))
    for s in (1, -1):
        rung(a, leg(s, 0.1500), post(s, 0.1400), 0.0125, lod, (PAINT, PAINT3))
        rung(a, leg(s, 0.2600), post(s, 0.2500), 0.0115, lod, (PAINT2, PAINT))
    rung(a, leg(-1, 0.2050), leg(1, 0.2050), 0.0140, lod, (PAINT, BARE))                          # fifty years of heels on this one
    rung(a, leg(-1, 0.3150), leg(1, 0.3150), 0.0118, lod, (PAINT2, PAINT))
    rung(a, post(-1, 0.1950), post(1, 0.1950), 0.0120, lod, (PAINT2, PAINT))
    # the back: a bowed rail and five sticks. The fourth is off a broom
    bow = lambda t: 0.0260*(1 - t*t)
    n = 4 if lod else 10
    loops = []
    for j in range(n + 1):
        t = -1 + 2*j/n
        x, z, h = 0.2060*t, -0.2760 - bow(t), 0.0560 + 0.0220*(1 - t*t)
        up, out_ = (0.0, 0.9580, -0.2870), (0.0, 0.2870, 0.9580)                                   # it leans back with the posts
        box = ((-0.0090, -0.5), (0.0090, -0.5), (0.0070, 0.5), (-0.0070, 0.5)) if lod else ((-0.0090, -0.44), (-0.0050, -0.5), (0.0050, -0.5), (0.0090, -0.44), (0.0085, 0.42), (0.0040, 0.5), (-0.0040, 0.5), (-0.0085, 0.42))
        loops.append([people.add(people.add((x, 0.8600, z), out_, u), up, v*h) for u, v in box])
    skin(a, loops, PAINT, (True, True), lambda i, k: PAINT if lod else BARE if k in (4, 5) and 3 <= i <= 6 else PAINT3 if k in (4, 6) else PAINT2 if k in (0, 1, 2) else PAINT)
    for j in range(5):
        t = -0.56 + 0.28*j
        lo, hi = (0.1960*t, 0.4400, -0.1640 - 0.35*bow(t)), (0.2060*t, 0.8360, -0.2700 - bow(t))
        if lod:
            tube(a, [lo, hi], 0.0085, 3, BROOM if j == 3 else PAINT, (False, False))
        elif j == 3:
            tube(a, [lo, people.mix(lo, hi, 0.5), hi], 0.0118, 7, BROOM, (False, False), pick=lambda i, k: UNDER2 if i == 1 and k in (0, 1, 6) else ELM2 if k % 4 == 3 else BROOM)
        else:
            tube(a, [lo, people.add(people.mix(lo, hi, 0.30), (0, 0, 1), 0.003), people.add(people.mix(lo, hi, 0.66), (0, 0, 1), 0.002), hi], (0.0072, 0.0094, 0.0088, 0.0066), 6, PAINT, (False, False), pick=lambda i, k, j=j: PAINT3 if k == 1 else UNDER if (i, k, j) in ((1, 5, 1), (2, 2, 4)) else PAINT2 if k in (3, 4) else PAINT)
    if lod:
        return
    # mended: twine on the rung that comes out, a plate on the rail that split, and one foot in a rubber off a walking stick
    p, q = leg(-1, 0.2050), leg(1, 0.2050)
    d = people.unit(people.sub(q, p))
    turned(a, people.add(p, d, 0.0140), d, [(0.0056*i, 0.0128 if i % 2 else 0.0148) for i in range(7)], 7, TWINE, (True, True), lambda i, k: TWINE2 if (i + k) % 3 == 0 else TWINE)
    hoop(a, people.add(p, (0.0, 1.0, 0.0), 0.0040), (0.15, 1.0, -0.10), 0.0224, 0.0034, 8, 4, TWINE, lambda i, k: TWINE2 if (i + k) % 3 == 0 else TWINE)
    foot_ = (on_leg(0.012)[0], 0.0, on_leg(0.0)[1])
    turned(a, foot_, (-0.034, 1.0, -0.058), ((0.0, 0.0195), (0.0060, 0.0210), (0.0100, 0.0186), (0.0340, 0.0166), (0.0360, 0.0140)), 9, FERRULE)

    def on_rail(x, v, h):
        """Frame on the front of the top rail, x across it, v above its middle, h off its middle line."""
        t = x/0.2060
        u, up = people.unit((1.0, 0.0, 0.0520*t/0.2060)), (0.0, 0.9580, -0.2870)
        out_ = people.unit(people.cross(u, up))
        return people.add(people.add((x, 0.8600, -0.2760 - bow(t)), up, v), out_, h), u, up, out_
    fr = on_rail(0.0824, 0.0, 0.0084)
    people.slab(a, fr, 0.0560, 0.0150, 0.0018, *GOLD2, 0.001)
    for x in (-0.0190, 0.0190):
        turned(a, people.add(people.add(fr[0], fr[1], x), fr[3], 0.0010), fr[3], ((0.0, 0.0036), (0.0020, 0.0028)), 6, GOLD, (False, True))
    # three coats of paint, and where to see the first two
    chips = (((0.2172, 0.4320, 0.1350), (0.0, 0.0, -1.0), (0.0, 1.0, 0.0), (1.0, 0.0, 0.0), ((-0.0140, -0.0060), (0.0100, -0.0075), (0.0130, 0.0030), (-0.0020, 0.0070)), UNDER), ((-0.1000, 0.4320, 0.2121), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), ((-0.0190, -0.0050), (0.0150, -0.0070), (0.0210, 0.0050), (-0.0110, 0.0072)), UNDER),
             ((-0.0960, 0.4320, 0.2127), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), ((-0.0080, -0.0030), (0.0070, -0.0040), (0.0060, 0.0034)), UNDER2), ((0.0840, 0.4310, 0.2121), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), ((-0.0100, -0.0060), (0.0060, -0.0040), (0.0110, 0.0058), (-0.0040, 0.0050)), UNDER2))
    for c, u, v, m, pts, key in chips:
        badge(a, (c, u, v, m), ((pts, 0.0006, key),))
    for x, y, r, key in ((-0.0900, 0.0120, 0.0090, UNDER), (-0.0860, 0.0130, 0.0040, UNDER2), (0.1500, -0.0040, 0.0075, UNDER), (0.0100, -0.0140, 0.0060, UNDER2)):
        badge(a, on_rail(x, y, 0.0091), ((disc(0.0, 0.0, r, 5, 7*x), 0.0010 if key == UNDER else 0.0017, key),))


def create(a):
    for lod in (0, 1):
        effie(Fixed(a, EFFIE), lod)
        alec(Fixed(a, ALEC), lod)
        hallchair(a, lod)
    portraiteffie(Fixed(a, EFFIE))
    portraitalec(Fixed(a, ALEC))
