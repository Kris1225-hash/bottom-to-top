from pathlib import Path
import runpy
from types import SimpleNamespace
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
"""Hard Shoulder FM · group 94 · share. Dace Krasta, Hedley Pascoe and Kelvin Trembath, called Halves.

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way they face. Expects two module level names, people and
portraits, holding the functions of art/Models/people.py and art/Models/portraits.py. Every colour is fixed.

  dace hedley                                      levels 0 1, the 13 parts of walker0 on walker0's pivots, standard height
  portraitdace portraithedley portraithalves       level 0, parts head eyes closed on (0, 1.50, -0.005)

D.K.      flat outer face of each white boot, on shinR and shinL: centre (+-0.1504, 0.222, -0.0086), facing +-X, clear 0.038 across Z and
          0.060 up. The trouser hem covers everything above y 0.255. Seen from outside, letters run -Z to +Z on her right boot and
          +Z to -Z on her left
HANDS     hang loose round an axis along Z through (+-0.269, 0.750), z 0.010 to 0.086, wrist (+-0.283, 0.868, 0.030). Dace's are a quarter
          closed already. Her right thumb is bare past the cut glove
SOFT ENDS dace's plait is on head and ends at (-0.134, 1.451, -0.008), resting on her left shoulder, so it moves with a turn of the head.
          hedley's knotted sleeves are on torso and stop at y 0.861. The hood behind him reaches z -0.235, a little past the courier's bag
MOUTHS    all three portraits have open lips and teeth modelled in head. Dace's is a small one-sided smile, enough to show the chip, her
          right front tooth
HALVES    crop where you like. What makes him him is all above the nose: mirror shades, wet hair pushed up behind them, a carpenter's
          pencil on his left ear, one raised eyebrow, and pale marks where the shades usually sit

Triangles by hand count, near and far: dace 5145 913, hedley 4974 833. Portraits: dace 2281, hedley 2739, halves 2622.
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


def skin(a, loops, key, ends=(False, False), pick=None, inward=False):
    """Faces between closed loops, each pair looking away from its own middle (or towards it, for a lining), warped ones split along the proud diagonal."""
    n, faces = len(loops[0]), []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            j, tone = (k + 1) % n, pick(i, k) if pick else None
            quad = [p[k], p[j], q[j], q[k]]
            m = people.cross(people.sub(quad[1], quad[0]), people.sub(quad[2], quad[0]))
            d, out_ = people.dot(m, people.sub(quad[3], quad[0])), people.dot(m, people.sub(centre(quad), c))
            split = ((0, 1, 2), (0, 2, 3)) if d*out_ <= 0 else ((0, 1, 3), (1, 2, 3))
            away = people.add(centre(quad), people.sub(centre(quad), c)) if inward else c
            faces += [([quad[t] for t in tri], away, tone) for tri in split]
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
    """A stitch, a freckle, a scuff: one flat tile lying on a surface frame."""
    c, u, v, n = fr
    solid(a, [([people.add(people.add(people.add(c, u, x*w/2), v, y*h/2), n, lift) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], people.add(c, n, -0.05), None)], key)


def sheet(a, grid, thick, key, under=None):
    """Stiff cloth through a grid of (point, outward normal): a face, turned edges all round, and the back of its top row if under is given."""
    m, faces = len(grid[0]), []
    top = [[p for p, _ in row] for row in grid]
    low = [[people.add(p, n, -thick) for p, n in row] for row in grid]
    for i in range(len(grid) - 1):
        for k in range(m - 1):
            inside = centre([low[i][k], low[i][k + 1], low[i + 1][k + 1], low[i + 1][k]])
            quad = [top[i][k], top[i][k + 1], top[i + 1][k + 1], top[i + 1][k]]
            faces += [((quad[0], quad[1], quad[2]), inside, None), ((quad[0], quad[2], quad[3]), inside, None)]
            if under and i == len(grid) - 2:
                faces.append(([low[i][k], low[i][k + 1], low[i + 1][k + 1], low[i + 1][k]], centre(quad), under))
    rim = [(0, k) for k in range(m)] + [(i, m - 1) for i in range(1, len(grid))] + [(len(grid) - 1, k) for k in range(m - 2, -1, -1)] + [(i, 0) for i in range(len(grid) - 2, 0, -1)]
    c = centre([top[0][0], top[0][-1], top[-1][0], top[-1][-1]])
    for (i, k), (j, l) in zip(rim, rim[1:] + rim[:1]):
        faces.append(([top[i][k], top[j][l], low[j][l], low[i][k]], c, None))
    solid(a, faces, key)


def webbing(a, line, w, thick, key):
    """Strap along line = [(point, outward normal)]: face and two edges. Returns a frame per point for its fittings."""
    rows, frames, faces = [], [], []
    for i, (p, n) in enumerate(line):
        t = people.unit(people.sub(line[min(i + 1, len(line) - 1)][0], line[max(i - 1, 0)][0]))
        s = people.unit(people.cross(n, t))
        l, r = people.add(p, s, -w/2), people.add(p, s, w/2)
        rows.append((people.add(l, n, -thick), l, r, people.add(r, n, -thick)))
        frames.append((p, t, s, people.cross(t, s)))
    for (u, v), (p, n) in zip(zip(rows, rows[1:]), line):
        c = people.add(centre((u[1], u[2], v[1], v[2])), n, -2*thick)
        faces += [([u[k], u[k + 1], v[k + 1], v[k]], c, None) for k in range(3)]
    solid(a, faces, key)
    return frames


def neck(a, lod, r=1.0):
    people.stack(a, [(0, 1.380, -0.008, 0.054*r, 0.057*r), (0, 1.530, 0.000, 0.0455*r, 0.050*r)], 8 if lod == 0 else 4, 'skin')


def skull(a, lod, k=1.0, long=0.0, jaw=0.0):
    """The common head, k across. long pulls the chin down, jaw squares it. n 8 so people.face still sits on it."""
    rings = [(0, 1.492 - long, 0.022, 0.040*k + jaw, 0.046), (0, 1.525 - 0.5*long, 0.012, 0.065*k + jaw, 0.076), (0, 1.580, 0.002, 0.078*k, 0.091), (0, 1.645, -0.004, 0.080*k, 0.096),
             (0, 1.705, -0.008, 0.068*k, 0.084), (0, 1.742, -0.008, 0.034*k, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)


def hand(a, s, lod, palm='skin', curl=0.0, thumb=None, big=1.0):
    """Four fingers and a thumb. curl 0 hangs easy, 1 closes round a handle. thumb is its own finish past the first joint, big widens the lot."""
    w = WRIST
    thumb = thumb or palm
    if lod:
        people.stack(a, [(s*(w + 0.004), 0.785, 0.047, 0.019*big, 0.040*big), (s*w, 0.868, 0.030, 0.025*big, 0.030*big)], 5, *full(palm), bottom=True)
        a.box((s*(w - 0.004), 0.748, 0.050), (0.036*big, 0.076, 0.076*big), *full(palm))
        a.box((s*(w - 0.018), 0.788, 0.094), (0.022, 0.058, 0.022), *full(thumb))
        return
    people.stack(a, [(s*(w + 0.004), 0.780, 0.047, 0.0165*big, 0.040*big), (s*(w + 0.004), 0.814, 0.044, 0.0205*big, 0.0395*big), (s*w, 0.872, 0.030, 0.0245*big, 0.0290*big)], 8, *full(palm), bottom=True)
    for z, r, up in ((0.0775, 0.0092, 0.003), (0.0570, 0.0097, 0.000), (0.0360, 0.0093, 0.002), (0.0165, 0.0080, 0.008)):
        loose = [(w + 0.004, 0.792 + 0.4*up), (w + 0.008, 0.758 + up), (w + 0.001, 0.730 + up), (w - 0.013, 0.708 + up)]
        shut = [(w + 0.004, 0.790 + 0.4*up), (w + 0.009, 0.757 + up), (w - 0.011, 0.733 + up), (w - 0.033, 0.744 + up)]
        line = [(s*(p[0] + (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, 0.047 + (z - 0.047)*big + 0.002*i*(1 - curl)) for i, (p, q) in enumerate(zip(loose, shut))]
        tube(a, line, [big*r*t for t in (1.02, 1.0, 0.94, 0.72)], 5, palm, (False, True), side=(0, 0, 1))
    loose, shut = [(0.004, 0.842, 0.058), (0.012, 0.812, 0.083), (0.017, 0.784, 0.094), (0.019, 0.758, 0.092)], [(0.004, 0.842, 0.058), (0.015, 0.812, 0.088), (0.026, 0.780, 0.097), (0.031, 0.754, 0.088)]
    line = [(s*(w - p[0] - (q[0] - p[0])*curl), p[1] + (q[1] - p[1])*curl, p[2] + (q[2] - p[2])*curl) for p, q in zip(loose, shut)]
    tube(a, line, [big*r for r in (0.0135, 0.0125, 0.0105, 0.0080)], 6, palm, (False, True), pick=lambda i, k: palm if i == 0 else thumb)
    if thumb != palm:                                                                          # where the scissors went
        tube(a, [people.mix(line[0], line[1], 0.82), people.mix(line[1], line[2], 0.18)], (0.0148*big, 0.0142*big), 6, palm, (False, False))


# ----------------------------------------------------------------------------
# dace. Everything she wears was made for somebody bigger, and she has dealt with it
# ----------------------------------------------------------------------------
DACE = {'skin': 0xE0B494, 'wall': 0xBD8A6C, 'stone': 0xA8605A, 'hair': 0x9C7842, 'trim': 0xC7A263, 0x9C5548: 0xA8605A, 0x3A2A22: 0x5F7B74, 0xF4EFE2: 0xECE6DA}
OIL, OIL2, OIL3, LINING = (0xF4B81C, 'paint'), (0xD6960F, 'paint'), (0xFFD250, 'paint'), (0xCFC6A2, 'matte')
THERMAL, THERMAL2, GLOVE, GLOVE2, TWINE = 0x24324C, 0x1A2539, (0x1B1E22, 'matte'), (0x2C3136, 'matte'), 0x2E7F78
WELLY, WELLY2, WELLY3, TREAD = (0xEEF0EA, 'paint'), (0xD2D7D2, 'paint'), (0xB4BCB8, 'paint'), (0x8FA0A2, 'matte')
WOOL, WOOL2, WOOL3, DARN = 0xB04A40, 0x973B34, 0xC4655A, 0xD9A441
RIBS = ([(0, 0.862, 0.000, 0.158, 0.116), (0, 0.980, 0.000, 0.152, 0.110), (0, 1.070, 0.002, 0.151, 0.109), (0, 1.160, 0.008, 0.163, 0.118), (0, 1.235, 0.013, 0.176, 0.127),
         (0, 1.325, 0.004, 0.191, 0.116), (0, 1.376, -0.003, 0.194, 0.104), (0, 1.412, -0.007, 0.177, 0.093), (0, 1.440, -0.009, 0.122, 0.084), (0, 1.458, -0.009, 0.082, 0.076)], 16)
SKINS = ([(0, 0.858, 0.000, 0.202, 0.156, 0, 0.012), (0, 0.920, 0.000, 0.206, 0.160, 0, -0.014), (0, 0.975, 0.001, 0.196, 0.152, 0, 0.016), (0, 1.030, 0.002, 0.190, 0.146, 0, -0.012), (0, 1.088, 0.003, 0.192, 0.148, 0, 0.010)], 18)


def bib_grid():
    """Front panel, cut narrower at the top. It is stiff, so it bridges the hollows instead of following them."""
    rows = ((1.060, 60, 0.040), (1.130, 55, 0.034), (1.200, 48, 0.022), (1.262, 42, 0.019), (1.318, 36, 0.024))
    return [[(lambda f: (f[0], f[3]))(people.frame(RIBS, y, 90 + half*t, off + 0.003*(t in (-0.5, 0.5)))) for t in (1.0, 0.72, 0.5, 0.2, -0.2, -0.5, -0.72, -1.0)] for y, half, off in rows]


def dace_torso(a, lod):
    joint(a, 'torso')
    rings, n = RIBS
    if lod:
        people.stack(a, [rings[i] for i in (1, 3, 5, 7, 9)], 9, THERMAL, top=True)
        neck(a, lod, 0.9)
        people.stack(a, [(0, 0.858, 0.000, 0.202, 0.156), (0, 0.990, 0.001, 0.198, 0.153), (0, 1.092, 0.003, 0.192, 0.148)], 9, *OIL, bottom=True)
        people.pad(a, RIBS, [1.070, 1.200, 1.316], 52, 128, 2, 0.026, *OIL)
        for s in (1, -1):
            webbing(a, [(lambda f: (f[0], f[3]))(people.frame(RIBS, y, way(s, d), 0.010)) for y, d in ((1.300, 60), (1.400, 48), (1.440, 0), (1.400, -46), (1.250, -84), (1.080, -112))], 0.038, 0.010, OIL2)
            people.slab(a, people.frame(RIBS, 1.300, way(s, 61), 0.024), 0.040, 0.040, 0.010, *BRASS)
        return
    people.stack(a, rings[1:], 16, THERMAL, top=True)
    neck(a, lod, 0.92)
    skin(a, ringed([(0, 1.436, -0.008, 0.0760, 0.0730), (0, 1.488, -0.005, 0.0600, 0.0610), (0, 1.492, -0.005, 0.0540, 0.0555)], 16, 0.018), THERMAL2)       # ribbed neck of the thermal
    # the oilskins: loose, heavy, and standing away from her all round the top
    loops = ringed(SKINS[0], 18)
    lip = [[(p[0]*k, p[1] + dy, p[2]*k) for p in loops[-1]] for k, dy in ((0.985, 0.006), (0.940, 0.002))]
    skin(a, loops + lip[:1], OIL, (True, False), lambda i, k: OIL3 if i == 4 else OIL2 if (i, k % 6) in ((1, 2), (2, 5), (0, 4)) else OIL)
    skin(a, [lip[0], lip[1], [(p[0]*0.86, 1.010, p[2]*0.86) for p in loops[-1]]], LINING, inward=True)
    sheet(a, bib_grid(), 0.007, OIL, LINING)
    for s in (1, -1):
        for (y0, d0), (y1, d1), w, h in (((0.880, 40), (0.985, 62), 0.040, 0.014), ((0.900, 8), (1.010, 30), 0.044, 0.016), ((0.875, -22), (0.980, -6), 0.040, 0.013), ((0.885, -66), (1.000, -44), 0.044, 0.015)):
            drag(a, SKINS, (y0, way(s, d0)), (y1, way(s, d1)), w, h, OIL)
        for (y0, d0), (y1, d1) in (((1.330, 18), (1.250, 42)), ((1.215, -14), (1.140, -38)), ((1.335, -22), (1.262, -46))):
            people.crease(a, RIBS, (y0, way(s, d0)), (y1, way(s, d1)), 0.026, 0.008, THERMAL)
        # taken in at the sides with net twine, by somebody who mends nets
        for i in range(6):
            y = 0.880 + 0.036*i
            dash(a, people.frame(SKINS, y, way(s, 0), 0.0065), 0.032, 0.007, TWINE)
        people.pad(a, SKINS, [0.866, 1.080], way(s, -2), way(s, 2), 1, 0.004, *OIL2)
        # brace: over the shoulder, crossed behind, and down to a button at the back
        path = ((1.312, 62, 0.031), (1.350, 59, 0.021), (1.402, 46, 0.013), (1.436, 18, 0.013), (1.444, -12, 0.013), (1.424, -40, 0.013), (1.372, -58, 0.013), (1.298, -72, 0.013), (1.215, -88, 0.014), (1.140, -104, 0.029), (1.070, -116, 0.045))
        line = [(lambda f: (f[0], f[3]))(people.frame(RIBS, y, way(s, d), off + (0.004 if s > 0 and y < 1.30 else 0.0))) for y, d, off in path]
        fr = webbing(a, line, 0.034, 0.009, OIL2)
        # brass clasp: a loop over a stud on the bib, and the slide she has moved as far as it goes
        c, u, v, m = people.frame(RIBS, 1.292, way(s, 62), 0.024)
        P = lambda x, y, h: people.add(people.add(people.add(c, u, x), v, y), m, h)
        tube(a, [P(x, y, 0.006) for x, y in ((-0.017, 0.022), (-0.017, -0.006), (-0.008, -0.020), (0.008, -0.020), (0.017, -0.006), (0.017, 0.022), (-0.017, 0.022))], 0.0034, 3, BRASS, (False, False), side=m)
        people.slab(a, (P(0, -0.007, 0.0), u, v, m), 0.018, 0.018, 0.009, *BRASS, 0.005)
        people.slab(a, fr[1], 0.014, 0.042, 0.004, *BRASS, 0.002)
        people.slab(a, (people.add(fr[-1][0], fr[-1][3], 0.001), fr[-1][1], fr[-1][2], fr[-1][3]), 0.020, 0.020, 0.007, *BRASS, 0.006)
    people.slab(a, people.frame(RIBS, 1.222, -90, 0.020), 0.050, 0.046, 0.006, *OIL3, 0.006)     # where the braces cross
    # pocket on the bib, and the notebook with every sixty-fourth written down in it
    c, u, v, m = people.frame(RIBS, 1.190, 90, 0.031)
    fr = lambda x, y, h: (people.add(people.add(people.add(c, u, x), v, y), m, h), u, v, m)
    people.slab(a, fr(0.004, 0.026, 0.0), 0.062, 0.070, 0.006, 0x1F5C78, 'paint', 0.003)
    dash(a, fr(0.004, 0.0545, 0.0085), 0.054, 0.005, 0xEFE7D0)
    people.slab(a, fr(0.022, 0.026, 0.002), 0.006, 0.072, 0.0055, 0xC8402F, 'matte', 0.001)
    people.slab(a, fr(0.0, -0.012, 0.004), 0.104, 0.086, 0.007, *OIL, 0.004)
    people.slab(a, fr(0.0, 0.026, 0.0095), 0.106, 0.010, 0.004, *OIL2, 0.002)


def dace_leg(a, s, lod):
    """Heavy trousers with the bottoms hacked off, doubled at the knee, over white boots."""
    thigh = ([(s*KNEE, 0.470, 0.014, 0.0830, 0.0900, 0, 0.010), (s*(KNEE + 0.0005), 0.530, 0.014, 0.0900, 0.0980, 0.012, -0.022), (s*(KNEE + 0.001), 0.585, 0.011, 0.0855, 0.0930, 0.010, 0.020), (s*(HIP - 0.001), 0.660, 0.008, 0.0930, 0.1010, 0, -0.014),
              (s*HIP, 0.745, 0.005, 0.0955, 0.1040, 0, 0.012), (s*HIP, 0.830, 0.002, 0.0985, 0.1080, 0, -0.008), (s*HIP, 0.915, 0.000, 0.0960, 0.1090)], 12)
    ragged = (0.0, 0.007, -0.004, 0.005, 0.010, -0.003, 0.002, 0.009, -0.005, 0.004, 0.0, 0.006)
    shin = ([(s*ANKLE, 0.262, -0.002, 0.0850, 0.0950, 0, 0.008), (s*ANKLE, 0.318, -0.004, 0.0800, 0.0885, 0, -0.022), (s*ANKLE, 0.362, -0.005, 0.0865, 0.0950, -0.010, 0.022), (s*ANKLE, 0.408, -0.003, 0.0790, 0.0865, 0.008, -0.016), (s*(KNEE - 0.001), 0.460, 0.006, 0.0840, 0.0910, 0, 0.012),
             (s*KNEE, 0.525, 0.012, 0.0790, 0.0860)], 12)
    joint(a, 'thigh', s)
    if lod:
        people.stack(a, [thigh[0][i][:5] for i in (0, 3, 6)], 6, *OIL)
        people.pad(a, thigh, [0.480, 0.610], way(s, 55), way(s, 125), 1, 0.010, *OIL2)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (0, 2, 5)], 6, *OIL)
        people.stack(a, [(s*ANKLE, 0.100, -0.004, 0.0520, 0.0600), (s*ANKLE, 0.300, -0.006, 0.0620, 0.0700)], 6, *WELLY)
        return
    skin(a, ringed(thigh[0], 12), OIL, pick=lambda i, k: OIL2 if (i*5 + k*3) % 11 == 0 else OIL)
    people.pad(a, thigh, [0.488, 0.545, 0.612], way(s, 45), way(s, 135), 3, 0.009, *OIL2)       # doubled knees, glued on
    for (y0, d0), (y1, d1), w, h in (((0.880, 112), (0.800, 60), 0.034, 0.012), ((0.720, 40), (0.660, 92), 0.032, 0.011), ((0.700, -60), (0.640, -112), 0.034, 0.012), ((0.860, -108), (0.790, -56), 0.034, 0.012), ((0.600, -52), (0.540, -110), 0.030, 0.011)):
        drag(a, thigh, (y0, way(s, d0)), (y1, way(s, d1)), w, h, OIL)
    people.pad(a, thigh, [0.480, 0.600, 0.740, 0.890], way(s, -3), way(s, 3), 1, 0.005, *OIL2)   # the seam she took in, and its stitches
    for i in range(9):
        dash(a, people.frame(thigh, 0.500 + 0.046*i, way(s, 0), 0.0075), 0.026, 0.007, TWINE)
    joint(a, 'shin', s)
    loops = ringed(shin[0], 12)
    loops[0] = [(x, y + ragged[k], z) for k, (x, y, z) in enumerate(loops[0])]
    skin(a, loops, OIL, pick=lambda i, k: OIL2 if (i*7 + k*5) % 12 == 0 else OIL)
    inside = [[(s*ANKLE + (x - s*ANKLE)*f, y + dy, z*f) for x, y, z in loops[0]] for f, dy in ((0.945, 0.001), (0.86, 0.060))]
    skin(a, [loops[0], inside[0], inside[1]], LINING, pick=lambda i, k: OIL3 if i == 0 else LINING, inward=True)
    for (y0, d0), (y1, d1) in (((0.452, -64), (0.400, -116)), ((0.392, 58), (0.352, 118)), ((0.350, -70), (0.300, -118))):
        drag(a, shin, (y0, way(s, d0)), (y1, way(s, d1)), 0.030, 0.011, OIL)
    for i in range(4):
        dash(a, people.frame(shin, 0.300 + 0.050*i, way(s, 0), 0.0045), 0.026, 0.007, TWINE)
    boot = [(s*ANKLE, 0.098, -0.002, 0.0500, 0.0580), (s*ANKLE, 0.142, -0.008, 0.0545, 0.0640), (s*ANKLE, 0.196, -0.009, 0.0580, 0.0665), (s*ANKLE, 0.268, -0.008, 0.0620, 0.0705), (s*ANKLE, 0.334, -0.007, 0.0650, 0.0735)]
    people.stack(a, boot, 10, *WELLY)                                                         # ten sides, so the outside of each boot is flat enough to write on
    for (y0, d0), (y1, d1) in (((0.172, 58), (0.146, 112)), ((0.176, -58), (0.150, -114))):
        drag(a, (boot, 10), (y0, way(s, d0)), (y1, way(s, d1)), 0.018, 0.006, WELLY2)


def dace_shoe(a, s, lod):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.060, 0.044), (0.098, 0.090, 0.262), *WELLY)
        a.box((cx, 0.014, 0.044), (0.104, 0.028, 0.280), *TREAD)
        return
    # foot of the boot, heel to toe: (z, half width, top)
    rows = ((-0.094, 0.030, 0.118), (-0.072, 0.0440, 0.150), (-0.020, 0.0480, 0.160), (0.036, 0.0470, 0.140), (0.090, 0.0500, 0.108), (0.140, 0.0490, 0.092), (0.176, 0.0360, 0.076), (0.192, 0.0180, 0.060))
    loops = [[(cx + i*w, 0.030 + j*(top - 0.030), z) for i, j in ((0.96, 0.0), (1.0, 0.40), (0.84, 0.78), (0.38, 1.0), (-0.38, 1.0), (-0.84, 0.78), (-1.0, 0.40), (-0.96, 0.0))] for z, w, top in rows]
    skin(a, loops, WELLY, (True, True), lambda i, k: WELLY3 if (i == 5 and k in (2, 3)) or (i == 0 and k in (1, 5)) else WELLY2 if k in (0, 6) else WELLY)
    line = ((-0.102, 0.026), (-0.080, 0.0460), (0.034, 0.0520), (0.100, 0.0560), (0.164, 0.0490), (0.200, 0.0200))
    plan = [(cx + w, z) for z, w in line] + [(cx - w, z) for z, w in reversed(line)]
    skin(a, [[(x, y + 0.010*max(0.0, (z - 0.11)/0.09)**2, z) for x, z in plan] for y in (0.0, 0.016, 0.040)], TREAD, (True, True), lambda i, k: TREAD if i == 0 else WELLY3)


def dace_arm(a, s, lod):
    """Thermal shoved up past the elbow, forearms that have hauled a net, black gloves. The right one has lost its thumb to the scissors."""
    n = 10 if lod == 0 else 5
    upper = ([(s*ELBOW, 1.078, 0.004, 0.0480, 0.0520), (s*(ELBOW - 0.003), 1.128, 0.004, 0.0520, 0.0565, -0.006), (s*(ELBOW - 0.006), 1.172, 0.003, 0.0500, 0.0550, -0.006), (s*(SHOULDER + 0.009), 1.252, 0.001, 0.0560, 0.0620),
              (s*(SHOULDER - 0.012), 1.330, -0.001, 0.0615, 0.0665), (s*(SHOULDER - 0.032), 1.386, -0.003, 0.0555, 0.0600), (s*(SHOULDER - 0.054), 1.422, -0.005, 0.0360, 0.0420)], n)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [upper[0][0], upper[0][4], upper[0][6]], 5, THERMAL, top=True)
        joint(a, 'forearm', s)
        people.stack(a, [(s*(ELBOW + 0.004), 1.020, 0.008, 0.0500, 0.0545), (s*ELBOW, 1.112, 0.004, 0.0480, 0.0520)], 5, THERMAL, bottom=True)
        people.stack(a, [(s*WRIST, 0.900, 0.028, 0.0300, 0.0335), (s*(ELBOW + 0.004), 1.030, 0.008, 0.0410, 0.0450)], 5, 'skin')
        people.stack(a, [(s*WRIST, 0.864, 0.030, 0.0330, 0.0370), (s*WRIST, 0.930, 0.025, 0.0350, 0.0390)], 5, *GLOVE, bottom=True, top=True)
        return hand(a, s, 1, GLOVE, 0.0, 'skin' if s > 0 else None, 1.08)
    people.cloth(a, upper[0], 10, THERMAL, top=True)
    for (y0, d0), (y1, d1) in (((1.318, 95), (1.262, 50)), ((1.322, -95), (1.260, -46)), ((1.205, 62), (1.160, 108)), ((1.196, -58), (1.150, -110))):
        people.crease(a, upper, (y0, way(s, d0)), (y1, way(s, d1)), 0.024, 0.008, THERMAL)
    people.pad(a, upper, [1.130, 1.300], way(s, -2), way(s, 2), 1, 0.003, THERMAL2)            # flat seam
    joint(a, 'forearm', s)
    # sleeve in three heavy rucks, then a ribbed cuff that has given up
    people.cloth(a, [(s*(ELBOW + 0.0045), 1.012, 0.010, 0.0470, 0.0510), (s*(ELBOW + 0.004), 1.026, 0.009, 0.0540, 0.0585, 0.004), (s*(ELBOW + 0.003), 1.040, 0.008, 0.0490, 0.0530, 0.005), (s*(ELBOW + 0.0025), 1.058, 0.007, 0.0555, 0.0600, -0.004),
                     (s*(ELBOW + 0.002), 1.074, 0.006, 0.0495, 0.0540, -0.005), (s*(ELBOW + 0.001), 1.094, 0.005, 0.0545, 0.0590), (s*ELBOW, 1.114, 0.004, 0.0490, 0.0530)], 10, THERMAL)
    skin(a, ringed([(s*(ELBOW + 0.005), 0.994, 0.011, 0.0445, 0.0485), (s*(ELBOW + 0.0045), 1.014, 0.010, 0.0475, 0.0515)], 12, 0.022), THERMAL2, (True, False))
    fore = ([(s*WRIST, 0.900, 0.028, 0.0275, 0.0310), (s*(WRIST - 0.002), 0.940, 0.023, 0.0320, 0.0365), (s*(ELBOW + 0.006), 0.982, 0.016, 0.0385, 0.0440), (s*(ELBOW + 0.004), 1.020, 0.010, 0.0410, 0.0460)], 9)
    people.stack(a, fore[0], 9, 'skin')
    for y, d in ((0.952, -6), (0.966, 14), (0.945, 22), (0.974, -20), (0.958, 34), (0.980, 4)):      # freckles go all the way down
        dash(a, people.frame(fore, y, way(s, d), 0.0014), 0.0052, 0.0052, 'wall')
    skin(a, ringed([(s*WRIST, 0.858, 0.030, 0.0320, 0.0360), (s*WRIST, 0.884, 0.029, 0.0345, 0.0385), (s*(WRIST - 0.001), 0.930, 0.024, 0.0365, 0.0410), (s*(WRIST - 0.001), 0.932, 0.024, 0.0300, 0.0345)], 10, 0.014), GLOVE, (True, False),
         lambda i, k: GLOVE2 if i == 1 and k % 2 else GLOVE)
    dash(a, people.frame(([(s*WRIST, 0.858, 0.030, 0.0320, 0.0360), (s*WRIST, 0.930, 0.024, 0.0365, 0.0410)], 10), 0.898, way(s, -36), 0.004), 0.018, 0.022, STEEL)                          # tightener
    hand(a, s, 0, GLOVE, 0.22, 'skin' if s > 0 else None, 1.06)
    for z, x in ((0.0785, 0.0160), (0.0580, 0.0220), (0.0360, 0.0222), (0.0165, 0.0180)):       # knuckles worn shiny
        dash(a, ((s*(WRIST + x + 0.0022), 0.8010, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0120, 0.0140, (0x3E464C, 'paint'))


def braid(a, line, r, n, pick, tail):
    """Three strands seen as two rows of fat lobes, each tucked under the next. line runs from the nape down. tail is the key for the brush at the end."""
    m = len(line) - 1
    for i in range(m):
        p, q = line[i], line[i + 1]
        d = people.unit(people.sub(q, p))
        across = people.unit(people.cross(d, (0.0, 0.0, 1.0) if abs(d[2]) < 0.8 else (1.0, 0.0, 0.0)))
        side, w = (1 if i % 2 else -1), r*(1 - 0.35*i/m)
        top, fat, end = people.add(people.add(p, d, -0.6*w), across, side*0.85*w), people.add(people.mix(p, q, 0.42), across, side*0.55*w), people.add(people.add(q, d, 0.55*w), across, -side*0.45*w)
        tube(a, [top, fat, end], (0.42*w, 0.92*w, 0.30*w), n, 'hair', (True, True), 0.80, side=across, pick=lambda j, k, i=i: pick(i, j, k))
    d = people.unit(people.sub(line[-1], line[-2]))
    c = people.add(line[-1], d, 0.35*r)
    tube(a, [people.add(c, d, -0.22*r), people.add(c, d, 0.22*r)], (0.62*r, 0.62*r), n, 0x2E7F78)                                                                                                                  # tied off with the same twine
    tube(a, [people.add(c, d, 0.20*r), people.add(c, d, 0.95*r), people.add(c, d, 1.9*r)], (0.50*r, 0.78*r, 0.12*r), n, tail, (False, True))


def dace_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 0.955, 0.001, 0.004)
    cuff, crown = [(0, 1.652, -0.012, 0.0885, 0.1000), (0, 1.660, -0.012, 0.0935, 0.1050), (0, 1.696, -0.013, 0.0925, 0.1045), (0, 1.703, -0.013, 0.0850, 0.0965)], \
                  [(0, 1.696, -0.013, 0.0865, 0.0985), (0, 1.724, -0.018, 0.0855, 0.0985, -0.004), (0, 1.752, -0.026, 0.0720, 0.0850, -0.010), (0, 1.772, -0.034, 0.0440, 0.0540, -0.012), (0, 1.780, -0.038, 0.0180, 0.0230, -0.012)]
    if lod:
        people.stack(a, [(0, 1.580, -0.034, 0.0760, 0.0820), (0, 1.660, -0.022, 0.0830, 0.0960)], 7, 'hair', bottom=True)
        people.stack(a, [cuff[1], cuff[2]], 9, WOOL2, bottom=True, top=True)
        people.stack(a, [c[:5] for c in (crown[0], crown[2], crown[3])], 9, WOOL, top=True)
        a.box((-0.040, 1.7220, 0.0680), (0.030, 0.028, 0.012), DARN)
        tube(a, [(-0.050, 1.560, -0.092), (-0.094, 1.490, -0.074), (-0.122, 1.436, -0.030)], (0.026, 0.024, 0.012), 5, 'hair')
        a.mesh([(0, 1.646, 0.082), (0, 1.590, 0.126), (-0.017, 1.582, 0.082), (0.017, 1.582, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        a.box((0, 1.553, 0.082), (0.040, 0.010, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.027, 1.640, 0.086), (0.032, 0.010, 0.012), 'hair')
            a.box((s*0.027, 1.626, 0.084), (0.018, 0.009, 0.010), 0x3A2A22)
        a.beam((0.086, 1.640, -0.070), (0.092, 1.654, 0.062), 0.010, 0xE0A92C, 'paint')
        return
    # hair showing under the hat, pulled back hard
    people.stack(a, [(0, 1.572, -0.036, 0.0740, 0.0800), (0, 1.615, -0.029, 0.0790, 0.0905), (0, 1.668, -0.022, 0.0820, 0.0960)], 12, 'hair', bottom=True)
    for s in (1, -1):
        for i in range(3):
            lock_ = [(s*(0.0745 - 0.002*i), 1.652 - 0.014*i, 0.040 - 0.021*i), (s*0.0835, 1.640 - 0.017*i, 0.008 - 0.024*i), (s*0.0800, 1.618 - 0.019*i, -0.040 - 0.016*i)]
            tube(a, lock_, (0.0075, 0.0085, 0.0040), 4, 'trim' if i % 2 else 'hair', (True, False))
    # the hat: ribbed and turned up, gone pink on the crown, darned over the left eye in whatever wool there was
    skin(a, ringed(cuff, 26, 0.014), WOOL2, (False, False), lambda i, k: (WOOL if k % 2 else WOOL2) if i == 1 else WOOL2)
    skin(a, ringed(crown, 20, 0.014), WOOL, (False, True), lambda i, k: WOOL3 if (i in (1, 2) and (k*7 + i) % 5 < 2) else WOOL2 if (k + 2*i) % 7 == 0 else WOOL)
    pate = ([c[:5] for c in crown], 20)
    people.pad(a, pate, [1.708, 1.738], 108, 130, 2, 0.0055, DARN)
    for i in range(3):                                                                         # the weave of the darn, and two stitches that missed
        people.pad(a, pate, [1.7115 + 0.0095*i, 1.7155 + 0.0095*i], 107, 131, 2, 0.0075, 0x8A6A2A)
    for y, d in ((1.742, 112), (1.704, 126)):
        people.slab(a, people.frame(pate, y, d, 0.003), 0.004, 0.012, 0.003, DARN, 'matte', 0.001)
    # face: the common one, then a longer straighter nose, cheekbones, a set jaw and a look that has done the sums
    people.face(a, True, True)
    a.mesh([(0, 1.650, 0.083), (0, 1.612, 0.106), (0, 1.590, 0.128), (-0.0155, 1.582, 0.083), (0.0155, 1.582, 0.083), (-0.0085, 1.618, 0.086), (0.0085, 1.618, 0.086)],
           [(0, 1, 6), (0, 5, 1), (1, 2, 6), (1, 5, 2), (2, 4, 6), (2, 5, 3), (2, 3, 4)], 'skin')
    for s in (1, -1):
        solid(a, [(q, (s*0.030, 1.600, 0.040), None) for q in (((s*0.030, 1.606, 0.090), (s*0.056, 1.614, 0.074), (s*0.050, 1.596, 0.086)), ((s*0.056, 1.614, 0.074), (s*0.072, 1.606, 0.040), (s*0.050, 1.596, 0.086)), ((s*0.030, 1.606, 0.090), (s*0.050, 1.596, 0.086), (s*0.036, 1.588, 0.090)))], 0xEAC3A4)
        for x, y, z in ((0.020, 1.604, 0.0872), (0.027, 1.598, 0.0876), (0.036, 1.6035, 0.0905), (0.046, 1.6015, 0.0892), (0.025, 1.6115, 0.0872), (0.013, 1.6085, 0.0880)):
            dash(a, ((s*x, y, z), (1, 0, 0), (0, 1, 0), (0, 0, 1)), 0.0046, 0.0046, 'wall')
    a.box((0, 1.5185, 0.081), (0.034, 0.018, 0.010), 'skin')                                    # chin
    a.box((0.0045, 1.5575, 0.0865), (0.0150, 0.0040, 0.003), 0xF2EBDD)                          # half a smile, and the corner missing from a tooth
    a.box((-0.0030, 1.5565, 0.0875), (0.0030, 0.0030, 0.003), 0x5A2A28)
    # pencil, behind the right ear
    tube(a, [(0.0900, 1.6385, -0.0800), (0.0935, 1.6480, 0.0480), (0.0925, 1.6500, 0.0640), (0.0915, 1.6515, 0.0760)], (0.0050, 0.0050, 0.0048, 0.0008), 6, (0xE0A92C, 'paint'), pick=lambda i, k: (0xE0A92C, 'paint') if i == 0 else (0xDDBE93, 'matte') if i == 1 else 0x24282C)
    # and the plait, over the left shoulder and no further
    line = [(-0.020, 1.578, -0.112), (-0.046, 1.558, -0.108), (-0.070, 1.534, -0.100), (-0.090, 1.508, -0.088), (-0.106, 1.484, -0.072), (-0.118, 1.467, -0.052), (-0.127, 1.458, -0.030), (-0.134, 1.451, -0.008)]
    braid(a, line, 0.0215, 5, lambda i, j, k: 'trim' if (k + i) % 6 in (0, 1) else 'hair', 'trim')


def dace(a, lod):
    a.asset('dace', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.150, 0.122), (0, 0.870, 0.0, 0.184, 0.142), (0, 0.965, 0.0, 0.176, 0.136)][::1 if lod == 0 else 2], (12, 6)[lod], *OIL, bottom=True)
    dace_torso(a, lod)
    dace_head(a, lod)
    for s in (-1, 1):
        dace_leg(a, s, lod)
        dace_shoe(a, s, lod)
        dace_arm(a, s, lod)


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


def jawline(lv):
    """Like the surface portraits.features hands back, but it knows the jaw narrows, so low patches lie on the skin."""
    def T(x, y, proud):
        l = portraits.between(lv, y)
        s = min(abs(x)/l[1], 0.98)
        for _ in range(4):
            s = min(abs(x)/(l[1]*(1 - l[4]*(1 - s*s))), 0.985)
        return (x, y, portraits.CZ + l[2]*sqrt(1 - s*s) + proud)
    return T


def patch(a, O, pts, proud, key):
    portraits.out(a, [O(x, y, proud) for x, y in pts], BACK, *full(key))


def swell(a, O, pts, h, key, key2=None):
    """Soft raised facet: an outline on the skin rising to a point h above its middle."""
    m = O(sum(x for x, y in pts)/len(pts), sum(y for x, y in pts)/len(pts), h)
    for i, (p, q) in enumerate(zip(pts, pts[1:] + pts[:1])):
        portraits.out(a, [m, O(*p, 0.0006), O(*q, 0.0006)], BACK, *full(key2 if key2 and i % 2 else key))


def stroke(a, O, pts, w, proud, key):
    """Line drawn on a face. w is half its width at each point, measured across the line whichever way it runs."""
    for (x0, y0), (x1, y1), w0, w1 in zip(pts, pts[1:], w, w[1:]):
        d = sqrt((x1 - x0)**2 + (y1 - y0)**2)
        nx, ny = (y0 - y1)/d, (x1 - x0)/d
        portraits.out(a, [O(x0 - nx*w0, y0 - ny*w0, proud), O(x1 - nx*w1, y1 - ny*w1, proud), O(x1 + nx*w1, y1 + ny*w1, proud), O(x0 + nx*w0, y0 + ny*w0, proud)], BACK, *full(key))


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


def ridge_nose(a, O, bump, wing, key, up=1.6385, mid=1.6180, low=1.6010, out_=(0.0040, 0.0205, 0.0290)):
    """A bridge with a bone in it, laid over the common nose."""
    for s in (1, -1):
        solid(a, [([O(0, up, out_[0]), O(0, mid, out_[1] + bump), O(s*wing, mid - 0.0040, 0.0020)], O(0, mid + 0.004, -0.03), None),
                  ([O(0, mid, out_[1] + bump), O(0, low, out_[2]), O(s*wing, mid - 0.0040, 0.0020)], O(0, mid - 0.006, -0.03), None),
                  ([O(0, low, out_[2]), O(s*(wing + 0.0030), low + 0.0010, 0.0024), O(s*wing, mid - 0.0040, 0.0020)], O(0, low, -0.03), None)], key)


def parted(a, O, w, lift, gap, skew, lip, y=1.5660, up=0.0052, down=0.0072, teeth=(), dark=0x3A1719, tooth=0xEFE8DA):
    """Lips a little open. lift is the rise of the -X and +X corners, gap how far they part, skew towards which side.
    teeth are (x0, x1, length, bite from the outer corner)."""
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
    for x0, x1, tall_, bite in teeth:
        s = 1 if x0 + x1 > 0 else -1
        top = lambda x: U(x/w) + 0.0004
        low = lambda x: max(U(x/w) - tall_, L(x/w) + 0.0003)
        worn = [(x1 - s*bite, low(x1 - s*bite)), (x1, low(x1) + 0.62*bite)] if bite else [(x1, low(x1))]
        portraits.out(a, [O(px, py, 0.0053) for px, py in [(x0, low(x0))] + worn + [(x1, top(x1)), (x0, top(x0))]], BACK, tooth)


def lid(a, O, s, key, key2, heavy=0.0):
    """Upper lid with some weight in it, from the crease down to the lashes. heavy lets it sag."""
    xs, crease, lash = (0.0158, 0.0228, 0.0310, 0.0396, 0.0474), (1.6318, 1.6368, 1.6384, 1.6374, 1.6330), (1.6238, 1.6282, 1.6290, 1.6284, 1.6258)
    rows = [[(x, y - 0.6*heavy, 0.0010) for x, y in zip(xs, crease)], [(x, 0.42*y0 + 0.58*y1 - heavy, 0.0060) for x, y0, y1 in zip(xs, crease, lash)], [(x, y - heavy, 0.0050) for x, y in zip(xs, lash)]]
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(4):
            portraits.out(a, [O(s*x, y, h) for x, y, h in (p[k], p[k + 1], q[k + 1], q[k])], BACK, *full(key2 if i == 0 and k in (0, 3) else key))


def nostrils(a, O, w, y, key, dark, h=0.0100):
    """Wings of the nose, and the dark under them."""
    for s in (1, -1):
        swell(a, O, [(s*(w - 0.0050), y - 0.0030), (s*(w + 0.0010), y - 0.0024), (s*(w + 0.0030), y + 0.0014), (s*(w + 0.0006), y + 0.0052), (s*(w - 0.0050), y + 0.0050)], h, key)
        patch(a, O, [(s*(w - 0.0092), y - 0.0036), (s*(w - 0.0030), y - 0.0046), (s*(w - 0.0036), y - 0.0020), (s*(w - 0.0082), y - 0.0012)], 0.0068, dark)


def knit(a, rows, n, amp, pick, cap=None):
    """Ribbed wool round a portrait head. rows are (y, rx, front rz, back rz, tilt); ribs stand in and out by amp."""
    loops = []
    for y, rx, rf, rb, tilt in rows:
        loop = []
        for k in range(n):
            t = tau*(k + 0.5)/n
            g = amp if k % 2 else -amp
            loop.append(((rx + g)*sin(t), y + tilt*cos(t), portraits.CZ + ((rf if cos(t) >= 0 else rb) + g)*cos(t)))
        loops.append(loop)
    skin(a, loops, WOOL, pick=pick)
    if cap:
        solid(a, [([loops[-1][k], loops[-1][(k + 1) % n], cap], (0, 1.70, -0.02), pick(len(rows) - 2, k)) for k in range(n)], WOOL)


def portraitdace(a):
    P = dict(wide=0.950, cheek=0.0046, jaw=0.0006, chin=0.0026, taper=0.98, soft=0.0010, smile=(0.0002, 0.0014), lipw=0.0160, full=0.0050, iris=0x5F7F78,
             brows=(0.0004, 0.0030), browy=1.6452, browtilt=0.0006, browth=0.0044, browkey=(0x7B5A30, 'matte'), nose=(0.0425, 0.0136, 0.0265), eyeopen=0.90, eyelift=0.0004, gaze=0.0)
    lv, O = bare_face(a, 'portraitdace', P)
    T = jawline(lv)
    dark, soft, warm, glow = 0xBD8A6C, 0xCFA083, 0xE0A488, 0xE9BC9E
    ridge_nose(a, O, 0.0012, 0.0078, 'skin')
    # the half smile she allows herself, and the tooth the winch had
    parted(a, O, 0.0226, (0.0006, 0.0048), 0.0052, 0.42, 'stone', y=1.5650, up=0.0048, down=0.0066,
           teeth=((0.0003, 0.0062, 0.0040, 0.0026), (-0.0003, -0.0060, 0.0041, 0.0), (0.0066, 0.0112, 0.0034, 0.0), (-0.0064, -0.0106, 0.0034, 0.0), (0.0116, 0.0158, 0.0036, 0.0)))
    for s in (1, -1):
        swell(a, O, [(s*0.0330, 1.5975), (s*0.0480, 1.5905), (s*0.0670, 1.6020), (s*0.0690, 1.6150), (s*0.0520, 1.6125), (s*0.0400, 1.6085)], 0.0082, warm, glow)       # cheekbones, wind and all
        patch(a, T, [(s*0.0370, 1.5880), (s*0.0560, 1.5890), (s*0.0600, 1.5790), (s*0.0480, 1.5660), (s*0.0400, 1.5740)], 0.0014, soft)                                        # and the shade under them
        lid(a, O, s, 0xD9A78A, dark, 0.0006)
        stroke(a, O, [(s*0.0185, 1.6118), (s*0.0300, 1.6082), (s*0.0420, 1.6112)], (0.0003, 0.0010, 0.0003), 0.0020, dark)      # up since four
        stroke(a, O, [(s*0.0500, 1.6212), (s*0.0590, 1.6232)], (0.0005, 0.0002), 0.0020, soft)
        stroke(a, O, [(s*0.0498, 1.6176), (s*0.0580, 1.6162)], (0.0005, 0.0002), 0.0020, soft)
        for q in (((0.0690, 1.5760), (0.0600, 1.5560), (0.0500, 1.5600), (0.0600, 1.5780)), ((0.0600, 1.5560), (0.0400, 1.5410), (0.0320, 1.5430), (0.0500, 1.5600))):              # the edge of the jaw
            patch(a, T, [(s*x, y) for x, y in q], 0.0014, soft)
    nostrils(a, O, 0.0118, 1.5985, 'skin', 0x8C5B47)
    stroke(a, O, [(0.0245, 1.5930), (0.0300, 1.5830), (0.0300, 1.5715)], (0.0002, 0.0009, 0.0003), 0.0022, dark)                  # the smile only creases one side
    stroke(a, O, [(0.0042, 1.6540), (0.0036, 1.6450)], (0.0006, 0.0003), 0.0020, dark)            # and a line for being told things late
    swell(a, T, [(-0.0140, 1.5420), (-0.0040, 1.5375), (0.0060, 1.5378), (0.0150, 1.5425), (0.0100, 1.5490), (-0.0095, 1.5488)], 0.0064, 'skin', glow)
    stroke(a, O, [(-0.0090, 1.5520), (0.0005, 1.5510), (0.0100, 1.5524)], (0.0002, 0.0009, 0.0002), 0.0020, soft)
    # freckles, thickest over the nose, none of them in rows
    for i in range(34):
        x = 0.062*sin(2.399*i + 0.7)*(0.22 + 0.78*((i*5) % 34)/33)
        y = 1.6015 + 0.0105*cos(1.73*i) + 0.0055*sin(4.1*i) - 0.020*abs(x)
        x = x if abs(x) > 0.0170 else (0.0170 if x >= 0 else -0.0170) + 0.3*x                  # not on the nose itself, where they would stand proud
        r = 0.0008 + 0.0005*((i*7) % 5)/4
        lift = 0.0022 + 0.0078*max(0.0, 1 - sqrt(((abs(x) - 0.0515)/0.0185)**2 + ((y - 1.6044)/0.0115)**2))                        # they follow the cheekbone up
        patch(a, O, [(x - 1.2*r, y - 0.2*r), (x + 0.1*r, y - 1.1*r), (x + 1.2*r, y + 0.2*r), (x - 0.1*r, y + 1.1*r)], lift, 0xB47E5C if i % 3 else 0xC4926F)
    # hat: turned-up ribs, a crown gone pink in the sun, and the darn
    cuff = lambda i, k: WOOL2 if i in (0, 1) or (i == 2 and k % 2) else WOOL if i < 4 else WOOL2
    knit(a, ((1.6690, 0.0805, 0.0940, 0.1100, 0.007), (1.6640, 0.0855, 0.0990, 0.1150, 0.007), (1.6705, 0.0905, 0.1035, 0.1200, 0.007), (1.7010, 0.0910, 0.1035, 0.1210, 0.007), (1.7080, 0.0870, 0.0990, 0.1165, 0.007), (1.7088, 0.0825, 0.0945, 0.1120, 0.007)), 44, 0.0012, cuff)
    crown = ((1.7030, 0.0850, 0.0955, 0.1140, 0.007), (1.7270, 0.0855, 0.0925, 0.1175, 0.004), (1.7510, 0.0775, 0.0795, 0.1130, 0.000), (1.7690, 0.0595, 0.0565, 0.0975, -0.004), (1.7800, 0.0330, 0.0250, 0.0720, -0.006))
    knit(a, crown, 32, 0.0011, lambda i, k: WOOL3 if (k*5 + 3*i) % 9 < 2 and i < 3 else WOOL2 if k % 2 else WOOL, (0.0, 1.7830, -0.0320))
    lay = lambda x, y, h: (x, y, portraits.CZ + table(((1.7100, 0.0955), (1.7310, 0.0925), (1.7510, 0.0795)), y)*sqrt(max(0.0, 1 - (x/0.0855)**2)) + h)
    solid(a, [([lay(x, y, 0.0040) for x, y in q], (0, 1.70, 0), DARN) for q in (((-0.0500, 1.7185), (-0.0385, 1.7175), (-0.0385, 1.7425), (-0.0500, 1.7415)), ((-0.0385, 1.7175), (-0.0240, 1.7190), (-0.0250, 1.7435), (-0.0385, 1.7425)))], DARN)
    for i in range(4):                                                                         # over, under, over
        y = 1.7210 + 0.0056*i
        for x0, x1 in ((-0.0520, -0.0440), (-0.0400, -0.0310), (-0.0285, -0.0225)):
            d = 0.0045 if i % 2 else 0.0
            solid(a, [([lay(x0 + d, y, 0.0056), lay(x1 + d, y, 0.0056), lay(x1 + d, y + 0.0024, 0.0056), lay(x0 + d, y + 0.0024, 0.0056)], (0, 1.70, 0), None)], 0xB07F2C)
    # hair, pulled back hard enough to mean it
    portraits.nape(a, lv, 1.5800, 1.6660, 92.0)
    ex = portraits.between(lv, 1.62)[1]
    for s in (1, -1):
        for i in range(5):
            y, z = 1.6620 - 0.0105*i, 0.0440 - 0.0125*i
            x = lambda q, w: s*(portraits.between(lv, q)[1]*sqrt(max(0.05, 1 - ((w - portraits.CZ)/portraits.between(lv, q)[2 if w > portraits.CZ else 3])**2)) + 0.0030)
            tube(a, [(x(y, z), y, z), (x(y - 0.004, z - 0.022) + s*0.0015, y - 0.004, z - 0.022), (x(y - 0.012, z - 0.052), y - 0.012, z - 0.052)], (0.0036, 0.0058, 0.0040), 4, 'trim' if i in (1, 3) else 'hair', (True, False))
    for (x0, y0, z0), (x1, y1, z1), (x2, y2, z2) in (((0.0725, 1.6640, 0.0420), (0.0790, 1.6420, 0.0440), (0.0770, 1.6180, 0.0360)), ((-0.0735, 1.6640, 0.0380), (-0.0800, 1.6450, 0.0420), (-0.0800, 1.6250, 0.0400)), ((-0.0720, 1.6640, 0.0460), (-0.0765, 1.6500, 0.0520), (-0.0750, 1.6360, 0.0510))):
        tube(a, [(x0, y0, z0), (x1, y1, z1), (x2, y2, z2)], (0.0022, 0.0018, 0.0003), 3, 'trim', (False, False))               # the bits that always get out
    for i in range(9):                                                                         # everything at the back of the neck runs to the top of the plait
        t = radians(180 + (-74 + 19*i))
        top, low = on_head(lv, 1.6480 - 0.0040*(i % 2), t, 0.0110), on_head(lv, 1.6080, pi + 0.62*(t - pi), 0.0120)
        tube(a, [top, low, (-0.014 - 0.0012*i, 1.5860, -0.1130 - 0.0010*(i % 3))], (0.0046, 0.0066, 0.0040), 4, 'trim' if i % 3 == 1 else 'hair', (True, False))
    line = [(-0.018, 1.5880, -0.1180), (-0.044, 1.5640, -0.1160), (-0.068, 1.5385, -0.1070), (-0.088, 1.5120, -0.0935), (-0.104, 1.4880, -0.0760), (-0.117, 1.4700, -0.0550), (-0.126, 1.4600, -0.0315), (-0.133, 1.4520, -0.0080)]
    braid(a, line, 0.0225, 7, lambda i, j, k: 'trim' if (2*k + i) % 7 in (0, 1, 2) else 0x86652F if (2*k + i) % 7 == 5 else 'hair', 'trim')
    # pencil: yellow, bitten, always there when somebody quotes a figure
    body, wood = (0xE3AC2A, 'paint'), (0xDDBE93, 'matte')
    tube(a, [(ex + 0.0050, 1.6365, -0.0930), (ex + 0.0062, 1.6385, -0.0800), (ex + 0.0092, 1.6545, 0.0340), (ex + 0.0088, 1.6568, 0.0490), (ex + 0.0084, 1.6580, 0.0560)], (0.0036, 0.0042, 0.0042, 0.0013, 0.0003), 6, body,
         pick=lambda i, k: 0xC0483C if i == 0 else ((0xF2C24A, 'paint') if k % 2 else body) if i == 1 else wood if i == 2 else 0x26292D)
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# hedley. The suit is his. The survival suit is the boat's, and so, he would say, is the fish
# ----------------------------------------------------------------------------
HEDLEY = {'skin': 0xD98D74, 'wall': 0xB4624F, 'stone': 0x9B4844, 'hair': 0xE4E3DB, 'trim': 0xF8F7F1, 0x9C5548: 0x9B4844, 0x3A2A22: 0x5C7F97, 0xF4EFE2: 0xEFEAE0}
COCOA, COCOA2, COCOA3, CREAMY, NAVY, GOLD, SILK = 0x5B3E2E, 0x452E22, 0x6F4D39, 0xEFE8D8, 0x24375C, 0xD9A940, 0xCFE0E4
FLARE, FLARE2, FLARE3, NEO, NEO2, SEA, SEA2, SOLE = (0xF26A21, 'matte'), (0xD0530F, 'matte'), (0xFF8A3C, 'matte'), (0x1D2226, 'matte'), (0x31383D, 'matte'), (0x15191C, 'paint'), (0x2A3135, 'paint'), (0x4A5357, 'matte')
SCALE, SCALE2, TAPE = (0xC9D1CF, 'metal'), (0x8B9791, 'metal'), (0xC4C9C2, 'mark')
PAUNCH = ([(0, 0.862, 0.004, 0.190, 0.146), (0, 0.960, 0.014, 0.206, 0.168), (0, 1.060, 0.022, 0.212, 0.180), (0, 1.150, 0.021, 0.209, 0.173), (0, 1.240, 0.013, 0.207, 0.154),
           (0, 1.325, 0.003, 0.213, 0.133), (0, 1.376, -0.003, 0.211, 0.117), (0, 1.412, -0.007, 0.191, 0.103), (0, 1.440, -0.009, 0.133, 0.091), (0, 1.458, -0.009, 0.091, 0.083)], 16)


def lapels(a, prof, rows, lean, wide, col, h=0.010):
    """Turned front edges either side of a V. lean is degrees off the middle for each row, wide how far each reaches round."""
    for s in (1, -1):
        lines = [[people.frame(prof, y, 90 - s*(k + b*w + c), d)[0] for y, k, w in zip(rows, lean, wide)] for b, c, d in ((1, 1, -0.002), (1, 0, h - 0.003), (0, 0, h), (0, 0, 0.0))]
        people.loft(a, [[line[i] for line in (lines if s > 0 else lines[::-1])] for i in range(len(rows))], col, wrap=False)


def collar(a, col, spread, drop, open_, r=1.0):
    """Two leaves of a shirt collar lying over whatever is under it."""
    people.stack(a, [(0, 1.440, -0.009, 0.075*r, 0.073*r), (0, 1.490, -0.006, 0.062*r, 0.062*r)], 10, col)
    for s in (1, -1):
        a.mesh([(s*open_, 1.452, 0.076*r), (s*0.071*r, 1.478, 0.020), (s*0.068*r, 1.430, 0.083*r), (s*spread, 1.392 - drop, 0.112*r)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], col)


def pocket_fish(a, fr, k=1.0):
    """A small whiting, nose down in the top pocket, tail where the handkerchief should be."""
    c, u, v, n = fr
    P = lambda x, y, h: people.add(people.add(people.add(c, u, k*x), v, k*y), n, k*h)
    rows = ((-0.012, 0.0135, 0.0085, 0.0040), (0.012, 0.0145, 0.0085, 0.0055), (0.034, 0.0105, 0.0065, 0.0075), (0.052, 0.0060, 0.0042, 0.0090), (0.062, 0.0045, 0.0030, 0.0095))
    loops = [[P(0.0035*sin(40*y) + w*x, y, h0 + t*z) for x, z in ((1.0, 0.0), (0.45, 0.9), (-0.45, 0.9), (-1.0, 0.0), (0.0, -0.9))] for y, w, t, h0 in rows]
    skin(a, loops, SCALE, (False, False), lambda i, q: SCALE2 if q in (0, 4) else SCALE)
    tail = [P(-0.0035, 0.060, 0.0095), P(-0.0215, 0.094, 0.0125), P(-0.0040, 0.083, 0.0105), P(0.0150, 0.092, 0.0075), P(0.0050, 0.060, 0.0095)]
    solid(a, [((tail[0], tail[1], tail[2]), c, None), ((tail[0], tail[2], tail[4]), c, None), ((tail[4], tail[2], tail[3]), c, None)], SCALE2)
    solid(a, [((P(-0.0135, 0.020, 0.006), P(-0.0260, 0.028, 0.007), P(-0.0085, 0.044, 0.008)), c, None), ((P(0.0140, 0.012, 0.006), P(0.0240, 0.022, 0.006), P(0.0100, 0.034, 0.007)), c, None)], 0x9FA79C)       # fins


def hedley_torso(a, lod):
    joint(a, 'torso')
    rings, n = PAUNCH
    if lod:
        people.stack(a, [rings[i] for i in (1, 3, 5, 7, 9)], 9, COCOA, top=True)
        neck(a, lod, 1.1)
        people.pad(a, PAUNCH, [1.100, 1.250, 1.420], 80, 100, 1, 0.005, CREAMY)
        people.pad(a, PAUNCH, [1.100, 1.260, 1.420], 87, 93, 1, 0.010, NAVY)
        people.stack(a, [(0, 0.858, 0.004, 0.200, 0.160), (0, 0.975, 0.012, 0.212, 0.176)], 9, *FLARE, bottom=True)
        people.stack(a, [(0, 0.968, 0.014, 0.216, 0.180), (0, 1.010, 0.018, 0.252, 0.216), (0, 1.052, 0.020, 0.216, 0.184)], 10, *FLARE2)
        tube(a, [(0, 1.010, -0.176), (0, 0.970, -0.204), (0, 0.892, -0.192)], (0.050, 0.074, 0.034), 6, FLARE2, (False, True), 0.38, side=(1, 0, 0))
        for s in (1, -1):
            tube(a, [(s*0.018, 1.010, 0.224), (s*0.052, 0.940, 0.244), (s*0.072, 0.880, 0.226)], (0.030, 0.034, 0.026), 5, FLARE, (False, True))
        fr = people.frame(PAUNCH, 1.262, way(-1, 52), 0.004)
        dash(a, (people.add(fr[0], fr[2], 0.034), *fr[1:]), 0.030, 0.070, SCALE, 0.008)
        return
    people.stack(a, rings[1:], 16, COCOA, top=True)
    neck(a, lod, 1.12)
    # shirt, and a narrow tie with stripes he will tell you the meaning of
    people.pad(a, PAUNCH, [1.100, 1.180, 1.260, 1.340, 1.424], 74, 106, 4, 0.003, CREAMY)
    ys = [1.090, 1.160, 1.240, 1.330, 1.402]
    people.pad(a, PAUNCH, ys, 86, 94, 1, 0.008, NAVY)
    for i in range(9):
        y = 1.100 + 0.034*i
        pts = [people.frame(PAUNCH, y + dy, d, 0.0100)[0] for dy, d in ((0.0, 86.4), (0.010, 93.6), (0.020, 93.6), (0.010, 86.4))]
        solid(a, [(pts, (0, y, 0), None)], GOLD if i % 2 else SILK)
    people.slab(a, people.frame(PAUNCH, 1.420, 90, 0.010), 0.027, 0.026, 0.010, NAVY, 'matte', 0.006)
    lapels(a, PAUNCH, [1.086, 1.150, 1.225, 1.300, 1.360, 1.426], (0.5, 5.0, 10.0, 14.5, 18.5, 27.0), (4, 13, 20, 24, 26, 14), COCOA2, 0.011)
    collar(a, CREAMY, 0.036, 0.002, 0.011, 1.12)
    people.slab(a, people.frame(PAUNCH, 1.078, 91, 0.006), 0.022, 0.022, 0.007, COCOA3, 'paint', 0.007)     # the one button still on speaking terms with him
    for s in (1, -1):
        for (y0, d0), (y1, d1), w in (((1.092, 74), (1.200, 34), 0.030), ((1.080, 60), (1.120, 14), 0.030), ((1.330, 18), (1.250, 42), 0.030), ((1.330, -22), (1.240, -46), 0.030), ((1.180, -20), (1.100, -48), 0.030)):
            people.crease(a, PAUNCH, (y0, way(s, d0)), (y1, way(s, d1)), w, 0.009, COCOA)       # everything pulls towards that button
        people.pad(a, PAUNCH, [1.386, 1.396], way(s, -30), way(s, 40), 4, 0.004, COCOA2)         # shoulder seam
    people.pad(a, PAUNCH, [1.060, 1.200, 1.340, 1.420], -91, -89, 1, 0.004, COCOA2)
    fr = people.frame(PAUNCH, 1.262, way(-1, 52), 0.004)
    pocket_fish(a, fr, 1.05)
    people.slab(a, (people.add(fr[0], fr[2], -0.004), *fr[1:]), 0.070, 0.017, 0.014, COCOA3, 'matte', 0.003)
    for y, d in ((1.345, 40), (1.300, 128), (1.190, 140), (1.215, 30), (1.390, 150), (1.360, 65), (1.180, -70), (1.300, -110), (1.240, -130), (1.370, -60)):
        dash(a, people.frame(PAUNCH, y, d, 0.0055), 0.0075, 0.0060, SCALE)                       # scales. He has not noticed
    # survival suit: the hips of it, the top half rolled down on itself, and the arms knotted in front
    skin(a, ringed([(0, 0.858, 0.004, 0.202, 0.162, 0, 0.012), (0, 0.920, 0.008, 0.212, 0.172, 0, -0.014), (0, 0.985, 0.013, 0.208, 0.172, 0, 0.012)], 16), FLARE, (True, False), lambda i, k: FLARE2 if (i + k) % 5 == 0 else FLARE)
    for y, rx, rz, z, r, m, wob, ph, key in ((1.018, 0.212, 0.178, 0.018, 0.034, 17, 0.16, 0.4, 0), (0.982, 0.216, 0.180, 0.014, 0.026, 13, 0.14, 2.0, 1)):
        line = [((rx + 0.004*sin(3*tau*k/m + ph))*cos(tau*k/m), y + 0.007*sin(2*tau*k/m + ph) - 0.012*(sin(tau*k/m) < -0.3), z + rz*sin(tau*k/m)) for k in range(m + 2)]      # laps itself by one, so there is no join
        radii = [r*(1 + wob*sin(5*tau*k/m + ph) + 0.25*max(0.0, -sin(tau*k/m))) for k in range(m + 2)]
        tube(a, line, radii, 6, FLARE, (False, False), 0.92, side=(0, 1, 0), pick=lambda i, k, key=key: (NEO if k in (1, 2) and i % 7 == 3 else FLARE3 if (i + 2*k) % 9 == 0 else FLARE2 if (3*i + k + key) % 4 == 0 else FLARE))
    tube(a, [(-0.034, 1.022, 0.218), (0.0, 1.030, 0.232), (0.036, 1.014, 0.220)], (0.022, 0.034, 0.024), 7, FLARE2)                                                         # the knot
    for s, drop in ((1, 0.000), (-1, 0.012)):
        arm_ = [(s*0.014, 1.012, 0.224), (s*0.040, 0.968, 0.246), (s*0.062, 0.926 - drop, 0.244), (s*0.076, 0.892 - drop, 0.230)]
        tube(a, arm_, (0.026, 0.032, 0.034, 0.029), 7, FLARE, (False, True), 0.75, pick=lambda i, k: FLARE2 if (i + k) % 3 == 0 else FLARE)
        tube(a, [arm_[-1], (s*0.082, 0.868 - 0.4*drop, 0.222)], (0.0265, 0.0245), 7, NEO, (False, True), 0.75)
        d = people.unit(people.sub(arm_[3], arm_[2]))
        tube(a, [people.add(arm_[2], d, -0.004), people.add(arm_[2], d, 0.012)], (0.0352, 0.0342), 7, TAPE, (False, False), 0.75)
    tube(a, [(0, 1.010, -0.176), (0, 0.985, -0.202), (0, 0.930, -0.206), (0, 0.890, -0.190)], (0.050, 0.074, 0.070, 0.030), 8, FLARE, (False, True), 0.38, side=(1, 0, 0),
         pick=lambda i, k: NEO if i == 2 and k in (1, 2) else FLARE2 if (i + k) % 3 == 0 else FLARE)                                                                         # the hood, hanging down behind


def hedley_leg(a, s, lod):
    thigh = ([(s*KNEE, 0.470, 0.014, 0.0860, 0.0930, 0, 0.012), (s*(KNEE + 0.0005), 0.532, 0.014, 0.0940, 0.1020, 0.012, -0.022), (s*(KNEE + 0.001), 0.590, 0.011, 0.0890, 0.0965, 0.010, 0.020), (s*(HIP - 0.001), 0.670, 0.008, 0.0965, 0.1050, 0, -0.016),
              (s*HIP, 0.760, 0.005, 0.0985, 0.1090, 0, 0.012), (s*HIP, 0.915, 0.000, 0.0985, 0.1130)], 12)
    shin = ([(s*ANKLE, 0.352, -0.004, 0.0700, 0.0770), (s*ANKLE, 0.386, -0.004, 0.0850, 0.0930, 0, -0.020), (s*(KNEE - 0.002), 0.428, 0.000, 0.0800, 0.0880, 0.006, 0.018), (s*(KNEE - 0.001), 0.470, 0.007, 0.0875, 0.0950, 0, -0.012), (s*KNEE, 0.526, 0.012, 0.0830, 0.0900)], 12)
    boot = ([(s*ANKLE, 0.096, -0.002, 0.0530, 0.0620), (s*ANKLE, 0.150, -0.010, 0.0580, 0.0680, 0.004, 0.0), (s*ANKLE, 0.186, -0.010, 0.0560, 0.0650, -0.004, 0.0), (s*ANKLE, 0.250, -0.009, 0.0630, 0.0720), (s*ANKLE, 0.340, -0.007, 0.0700, 0.0785)], 12)
    joint(a, 'thigh', s)
    if lod:
        people.stack(a, [thigh[0][i][:5] for i in (0, 3, 5)], 6, *FLARE)
        joint(a, 'shin', s)
        people.stack(a, [shin[0][i][:5] for i in (0, 1, 4)], 6, *FLARE)
        people.stack(a, [boot[0][0][:5], (s*ANKLE, 0.372, -0.006, 0.0790, 0.0870)], 7, *SEA, top=True)
        return
    skin(a, ringed(thigh[0], 12), FLARE, pick=lambda i, k: FLARE2 if (i*5 + k*3) % 9 == 0 else FLARE3 if (i*7 + k) % 13 == 5 else FLARE)
    people.pad(a, thigh, [0.488, 0.550, 0.616], way(s, 45), way(s, 135), 3, 0.010, *NEO2)      # knee pads
    for (y0, d0), (y1, d1), w, h in (((0.885, 112), (0.800, 60), 0.036, 0.013), ((0.740, 40), (0.670, 92), 0.034, 0.012), ((0.710, -60), (0.640, -112), 0.036, 0.013), ((0.870, -108), (0.790, -56), 0.036, 0.013)):
        drag(a, thigh, (y0, way(s, d0)), (y1, way(s, d1)), w, h, FLARE)
    loops = [[people.frame(thigh, y, 360*(k + 0.5)/12, off)[0] for k in range(12)] for y, off in ((0.700, 0.000), (0.700, 0.006), (0.738, 0.006), (0.738, 0.000))]
    skin(a, loops, TAPE)
    joint(a, 'shin', s)
    skin(a, ringed(shin[0], 12), FLARE, pick=lambda i, k: FLARE2 if (i*7 + k*5) % 9 == 0 else FLARE)
    for (y0, d0), (y1, d1) in (((0.462, -64), (0.410, -116)), ((0.420, 58), (0.386, 118))):
        drag(a, shin, (y0, way(s, d0)), (y1, way(s, d1)), 0.032, 0.012, FLARE)
    skin(a, ringed(boot[0], 12), SEA, pick=lambda i, k: SEA2 if (i == 1 and k % 3 == 0) or (i == 3 and k == 4) else SEA)
    people.stack(a, [(s*ANKLE, 0.326, -0.007, 0.0705, 0.0790), (s*ANKLE, 0.322, -0.007, 0.0800, 0.0890), (s*ANKLE, 0.374, -0.006, 0.0830, 0.0920), (s*ANKLE, 0.380, -0.006, 0.0770, 0.0850)], 12, *SEA2)       # tops turned down
    people.slab(a, people.frame(boot, 0.300, -90, 0.004), 0.030, 0.050, 0.006, *SOLE)


def hedley_shoe(a, s, lod):
    cx = s*ANKLE
    joint(a, 'shoe', s)
    if lod:
        a.box((cx, 0.058, 0.044), (0.104, 0.094, 0.272), *SEA)
        a.box((cx, 0.013, 0.044), (0.110, 0.026, 0.288), *SOLE)
        return
    rows = ((-0.098, 0.034, 0.122), (-0.074, 0.0480, 0.152), (-0.020, 0.0510, 0.162), (0.040, 0.0510, 0.138), (0.098, 0.0545, 0.108), (0.150, 0.0530, 0.094), (0.184, 0.0400, 0.080), (0.200, 0.0210, 0.062))
    loops = [[(cx + i*w, 0.028 + j*(top - 0.028), z) for i, j in ((0.96, 0.0), (1.0, 0.40), (0.84, 0.78), (0.38, 1.0), (-0.38, 1.0), (-0.84, 0.78), (-1.0, 0.40), (-0.96, 0.0))] for z, w, top in rows]
    skin(a, loops, SEA, (True, True), lambda i, k: SEA2 if (i == 5 and k in (1, 2, 3, 4, 5)) or (i == 0 and k in (2, 4)) else SEA)
    line = ((-0.106, 0.030), (-0.084, 0.0500), (0.036, 0.0555), (0.106, 0.0600), (0.172, 0.0530), (0.208, 0.0230))
    plan = [(cx + w, z) for z, w in line] + [(cx - w, z) for z, w in reversed(line)]
    skin(a, [[(x, y + 0.010*max(0.0, (z - 0.11)/0.09)**2, z) for x, z in plan] for y in (0.0, 0.014, 0.036)], SOLE, (True, True), lambda i, k: SOLE if i == 0 else SEA2)


def hedley_arm(a, s, lod):
    """Good cloth, gone at the elbow, an inch of cuff and a big sore hand."""
    n = 10 if lod == 0 else 5
    upper = ([(s*ELBOW, 1.078, 0.004, 0.0560, 0.0610), (s*(ELBOW - 0.003), 1.130, 0.004, 0.0600, 0.0655, -0.006), (s*(ELBOW - 0.006), 1.180, 0.003, 0.0580, 0.0640, -0.006), (s*(SHOULDER + 0.009), 1.260, 0.001, 0.0640, 0.0700),
              (s*(SHOULDER - 0.010), 1.336, -0.001, 0.0690, 0.0745), (s*(SHOULDER - 0.030), 1.392, -0.003, 0.0610, 0.0660), (s*(SHOULDER - 0.054), 1.426, -0.005, 0.0380, 0.0450)], n)
    lower = ([(s*WRIST, 0.892, 0.029, 0.0450, 0.0495), (s*(ELBOW + 0.009), 0.930, 0.024, 0.0470, 0.0520), (s*(ELBOW + 0.006), 0.995, 0.016, 0.0510, 0.0565), (s*(ELBOW + 0.003), 1.050, 0.010, 0.0565, 0.0620), (s*ELBOW, 1.114, 0.004, 0.0570, 0.0620)], n)
    joint(a, 'arm', s)
    if lod:
        people.cloth(a, [upper[0][0], upper[0][4], upper[0][6]], 5, COCOA, top=True)
        joint(a, 'forearm', s)
        people.cloth(a, [lower[0][0], lower[0][4]], 5, COCOA)
        people.stack(a, [(s*WRIST, 0.868, 0.030, 0.0360, 0.0400), (s*WRIST, 0.900, 0.028, 0.0390, 0.0430)], 5, CREAMY, bottom=True)
        return hand(a, s, 1, 'skin', 0.0, None, 1.14)
    people.cloth(a, upper[0], 10, COCOA, top=True)
    for (y0, d0), (y1, d1) in (((1.325, 95), (1.268, 50)), ((1.330, -95), (1.266, -48)), ((1.210, 60), (1.160, 108)), ((1.200, -58), (1.150, -112))):
        people.crease(a, upper, (y0, way(s, d0)), (y1, way(s, d1)), 0.028, 0.009, COCOA)
    joint(a, 'forearm', s)
    people.cloth(a, lower[0], 10, COCOA)
    people.stack(a, [(s*WRIST, 0.896, 0.029, 0.0340, 0.0380), (s*WRIST, 0.891, 0.029, 0.0450, 0.0495)], 10, COCOA2)
    people.crease(a, lower, (1.080, way(s, 50)), (1.020, way(s, 105)), 0.028, 0.008, COCOA)
    people.crease(a, lower, (1.010, way(s, 108)), (0.968, way(s, 60)), 0.026, 0.008, COCOA)
    people.pad(a, lower, [1.030, 1.092], way(s, -125), way(s, -55), 2, 0.006, COCOA3)           # leather would have been an admission
    for y in (0.908, 0.926, 0.944):
        people.slab(a, people.frame(lower, y, way(s, -40), 0.001), 0.012, 0.012, 0.005, 0x2A1C15, 'paint', 0.004)
    people.stack(a, [(s*WRIST, 0.864, 0.030, 0.0355, 0.0395), (s*WRIST, 0.900, 0.028, 0.0390, 0.0430)], 10, CREAMY, bottom=True)
    people.slab(a, people.frame(([(s*WRIST, 0.864, 0.030, 0.0355, 0.0395), (s*WRIST, 0.900, 0.028, 0.0390, 0.0430)], 10), 0.880, way(s, 0), 0.001), 0.013, 0.013, 0.005, *BRASS, 0.004)
    hand(a, s, 0, 'skin', 0.12, None, 1.14)
    for z, x in ((0.0815, 0.0175), (0.0585, 0.0235), (0.0345, 0.0237), (0.0125, 0.0195)):
        dash(a, ((s*(WRIST + x + 0.0018), 0.8010, z), (0.0, 0.0, -s), (0.0, 1.0, 0.0), (s, 0.0, 0.0)), 0.0110, 0.0130, 'wall')


def crest(radii, x, z, lo, hi):
    """Height of a head of hair above the point (x, z). radii(y) gives its centre z, half width, and front and back depth at height y."""
    for _ in range(20):
        y = (lo + hi)/2
        cz, rx, rf, rb = radii(y)
        if (x/rx)**2 + ((z - cz)/(rf if z >= cz else rb))**2 < 1:
            lo = y
        else:
            hi = y
    return lo


def strand(radii, lo, hi, z, xs, lifts, dz):
    """Points of one combed lock lying over the top of a head from side to side. xs are shares of the width there."""
    cz, _, rf, rb = radii(lo)
    w = sqrt(max(0.05, 1 - ((z - cz)/(rf if z >= cz else rb))**2))
    return [(x*w, crest(radii, x*w, z, lo, hi) + h, z + d) for x, h, d in zip(xs, lifts, dz)]


ICE = (0xDDF0F3, 'window')


def chip_of_ice(a, c, r):
    """One small hard piece, sat in his hair since the tub, catching every light in the room."""
    P = lambda x, y, z: (c[0] + r*x, c[1] + r*y, c[2] + r*z)
    low, high = [P(1.0, -0.5, 0.2), P(0.1, -0.6, 1.0), P(-0.9, -0.5, 0.1), P(0.0, -0.6, -0.8)], [P(0.7, 0.5, 0.4), P(-0.2, 0.7, 0.7), P(-0.6, 0.4, -0.3), P(0.3, 0.9, -0.5)]
    faces = [([low[k], low[(k + 1) % 4], high[k]], c, None) for k in range(4)] + [([low[(k + 1) % 4], high[(k + 1) % 4], high[k]], c, (0xF7FDFE, 'metal') if k in (0, 2) else None) for k in range(4)]
    solid(a, faces + [((high[0], high[1], high[3]), c, (0xFFFFFF, 'metal')), ((high[1], high[2], high[3]), c, None)], (0xBFE0E6, 'paint'))


def hedley_head(a, lod):
    joint(a, 'head')
    skull(a, lod, 1.075, 0.004, 0.007)
    if lod:
        people.stack(a, [(0, 1.580, -0.040, 0.0800, 0.0800), (0, 1.660, -0.026, 0.0900, 0.1000), (0, 1.728, -0.016, 0.0860, 0.0980), (0, 1.762, -0.014, 0.0520, 0.0640)], 8, 'hair', bottom=True, top=True)
        a.mesh([(0, 1.644, 0.084), (0, 1.590, 0.130), (-0.021, 1.580, 0.082), (0.021, 1.580, 0.082)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 0xC9705C)
        a.box((0, 1.5520, 0.083), (0.048, 0.011, 0.012), 0x9C5548)
        for s in (1, -1):
            a.box((s*0.029, 1.6545, 0.088), (0.038, 0.013, 0.014), 'hair')
            a.box((s*0.029, 1.6270, 0.085), (0.018, 0.009, 0.010), 0x3A2A22)
            a.box((s*0.056, 1.5960, 0.064), (0.036, 0.030, 0.034), 0xCB7762)
        return
    # hair: heavy, white, parted on his left and combed flat with whatever was to hand
    people.stack(a, [(0, 1.572, -0.042, 0.0770, 0.0770), (0, 1.618, -0.036, 0.0850, 0.0900), (0, 1.668, -0.027, 0.0895, 0.0990)], 12, 'hair', bottom=True)
    cap = [(0, 1.664, -0.026, 0.0900, 0.0990), (0, 1.704, -0.016, 0.0905, 0.1040), (0, 1.738, -0.013, 0.0800, 0.0930), (0, 1.758, -0.012, 0.0560, 0.0660), (0, 1.766, -0.012, 0.0260, 0.0320)]
    skin(a, ringed(cap, 22, 0.010), 'hair', (False, True), lambda i, k: 'trim' if (k + i) % 3 == 0 else 0xCFCEC5 if (k*5 + i) % 11 == 0 else 'hair')
    def dome(y):
        z, rx, rz = (table([(r[1], r[j]) for r in cap], min(y, 1.7660)) for j in (2, 3, 4))
        f = 1.0 if y <= 1.7660 else sqrt(max(0.001, (1.7705 - y)/0.0045))
        return z, rx*f, rz*f, rz*f
    for i in range(8):                                                                         # the sweep, from the parting right over to the other ear
        line = strand(dome, 1.690, 1.770, 0.074 - 0.0205*i, (-0.056, 0.004, 0.058, 0.0885), (0.0, 0.0050, 0.0045, 0.0005), (0.0, 0.005, 0.002, -0.008))
        tube(a, line, (0.0050, 0.0115, 0.0120, 0.0050), 5, 'trim' if i % 2 else 'hair', (True, True), 0.55, side=(0, 0, 1))
    chip_of_ice(a, (0.0360, crest(dome, 0.0360, 0.0350, 1.690, 1.770) + 0.0140, 0.0350), 0.0085)
    people.face(a, True, True)
    # a big weathered nose, jowls, and one eyebrow in two halves
    a.mesh([(0, 1.648, 0.084), (0, 1.612, 0.110), (0, 1.588, 0.133), (-0.0215, 1.580, 0.084), (0.0215, 1.580, 0.084), (-0.0110, 1.616, 0.087), (0.0110, 1.616, 0.087)],
           [(0, 1, 6), (0, 5, 1), (1, 2, 6), (1, 5, 2), (2, 4, 6), (2, 5, 3), (2, 3, 4)], 0xCC7560)
    for s in (1, -1):
        red, warm = 0xCB7560, 0xDB8E78
        solid(a, [(q, (s*0.034, 1.590, 0.030), t) for q, t in ((((s*0.030, 1.606, 0.090), (s*0.062, 1.612, 0.074), (s*0.056, 1.590, 0.084)), warm), (((s*0.062, 1.612, 0.074), (s*0.082, 1.600, 0.034), (s*0.056, 1.590, 0.084)), red), (((s*0.030, 1.606, 0.090), (s*0.056, 1.590, 0.084), (s*0.038, 1.582, 0.090)), red),
                  (((s*0.056, 1.590, 0.084), (s*0.082, 1.600, 0.034), (s*0.074, 1.552, 0.044)), warm), (((s*0.056, 1.590, 0.084), (s*0.074, 1.552, 0.044), (s*0.050, 1.538, 0.076)), 'skin'), (((s*0.038, 1.582, 0.090), (s*0.056, 1.590, 0.084), (s*0.050, 1.538, 0.076)), 'skin'))], 'skin')
        for x0, y0, x1, y1 in (((0.012, 1.655, 0.046, 1.660),) if s > 0 else ((0.012, 1.655, 0.025, 1.661), (0.031, 1.6615, 0.047, 1.657))):
            tube(a, [(s*x0, y0, 0.0900), (s*(x0 + x1)/2, (y0 + y1)/2 + 0.004, 0.0945), (s*x1, y1, 0.0840)], (0.0055, 0.0080, 0.0030), 5, 'trim', (True, False))
    a.beam((-0.0275, 1.6700, 0.0890), (-0.0290, 1.6530, 0.0905), 0.0030, 0xF0C3B2, 'matte', depth=0.004)                                                                    # the scar that did it
    a.box((-0.0280, 1.6525, 0.0900), (0.0060, 0.0100, 0.0036), 'skin')                          # keeps the gap open over the brow the shared face draws
    a.box((0, 1.5120, 0.084), (0.044, 0.020, 0.014), 'skin')
    a.box((0, 1.5565, 0.0860), (0.034, 0.0040, 0.003), 0xEEE6D6)                                # charm


def hedley(a, lod):
    a.asset('hedley', lod)
    people.stack(a, [(0, 0.775, 0.0, 0.156, 0.126), (0, 0.870, 0.002, 0.190, 0.146), (0, 0.965, 0.006, 0.184, 0.146)][::1 if lod == 0 else 2], (12, 6)[lod], *FLARE, bottom=True)
    hedley_torso(a, lod)
    hedley_head(a, lod)
    for s in (-1, 1):
        hedley_leg(a, s, lod)
        hedley_shoe(a, s, lod)
        hedley_arm(a, s, lod)


def combed(a, lv, line, n, m, lift, amp, tone, crown, sweep=0.0, back=0.0):
    """Hair combed over a portrait head from a hairline to the crown, in ridges like comb tracks. line gives (degrees from the nose, height),
    crown is the point it all closes on, sweep turns the tracks round the head as they climb."""
    loops, top = [], 1.7470
    for i in range(m + 1):
        loop = []
        for k in range(n):
            th = pi/2 - tau*(k + 0.5)/n + sweep*i/m
            away = ((th + pi) % tau) - pi
            foot = table(line, away*180/pi)
            y = foot + (top - foot)*i/m
            h = 0.0010 if i == 0 else lift*min(1.0, 0.40 + 0.35*i) + (amp if k % 2 else -amp) + back*max(0.0, -cos(th))
            loop.append(on_head(lv, y, th, h))
        loops.append(loop)
    for f in (0.66, 0.30):
        loops.append([(crown[0] + (p[0] - crown[0])*f, crown[1] + (p[1] - crown[1])*f*f, crown[2] + (p[2] - crown[2])*f) for p in loops[m]])
    skin(a, loops, 'hair', (False, True), tone)


def portraithedley(a):
    P = dict(wide=1.075, cheek=0.0050, jaw=0.0085, chin=0.0040, taper=0.62, soft=0.0060, lines=True, smile=(0.0040, 0.0022), lipw=0.0170, full=0.0050, iris=0x6C98AE,
             brows=(0.0010, 0.0030), browy=1.6480, browtilt=0.0010, browth=0.0010, browkey=('skin', 'matte'), nose=(0.0440, 0.0195, 0.0320), eyeopen=0.92, eyelift=0.0004, gaze=0.0)          # his real eyebrows are built below
    lv, O = bare_face(a, 'portraithedley', P)
    T = jawline(lv)
    dark, soft, red, red2, glow = 0xB4624F, 0xC87A65, 0xC96B58, 0xD27E69, 0xE3A08A
    ridge_nose(a, O, 0.0030, 0.0104, 0xCE7966, out_=(0.0045, 0.0235, 0.0350))
    nostrils(a, O, 0.0172, 1.5975, 0xC86E5B, 0x7A3830, 0.0140)
    swell(a, O, [(-0.0080, 1.5945), (0.0080, 1.5945), (0.0100, 1.6020), (0.0, 1.6070), (-0.0100, 1.6020)], 0.0365, 0xC4685A, 0xCE7966)
    # the smile that has sold the same boat twice
    parted(a, O, 0.0290, (0.0088, 0.0066), 0.0092, -0.18, 'stone', y=1.5640, up=0.0046, down=0.0078,
           teeth=tuple((s*x0, s*x1, t, 0.0) for s in (1, -1) for x0, x1, t in ((0.0002, 0.0074, 0.0060), (0.0078, 0.0140, 0.0054), (0.0144, 0.0200, 0.0052))), tooth=0xEDE4CF)
    for s in (1, -1):
        swell(a, O, [(s*0.0330, 1.5890), (s*0.0500, 1.5820), (s*0.0720, 1.5940), (s*0.0740, 1.6100), (s*0.0540, 1.6120), (s*0.0400, 1.6060)], 0.0108, red, red2)
        swell(a, T, [(s*0.0480, 1.5760), (s*0.0720, 1.5800), (s*0.0740, 1.5600), (s*0.0600, 1.5450), (s*0.0440, 1.5480)], 0.0100, 'skin', soft)                                    # jowls
        stroke(a, O, [(s*0.0230, 1.6000), (s*0.0350, 1.5880), (s*0.0410, 1.5740), (s*0.0390, 1.5620)], (0.0003, 0.0013, 0.0014, 0.0004), 0.0030, dark)
        lid(a, O, s, 0xCF8069, dark, 0.0014)
        swell(a, O, [(s*0.0185, 1.6115), (s*0.0310, 1.6088), (s*0.0440, 1.6115), (s*0.0410, 1.6020), (s*0.0240, 1.6012)], 0.0052, soft, glow)
        stroke(a, O, [(s*0.0195, 1.6005), (s*0.0315, 1.5978), (s*0.0440, 1.6008)], (0.0003, 0.0010, 0.0003), 0.0024, dark)
        for y0, y1 in ((1.6245, 1.6330), (1.6205, 1.6240), (1.6165, 1.6135), (1.6130, 1.6040)):
            stroke(a, O, [(s*0.0510, y0), (s*0.0645, y1)], (0.0007, 0.0003), 0.0022, dark)
        for x, y, w in ((0.0560, 1.6010, 0.0016), (0.0610, 1.5960, 0.0012), (0.0520, 1.5945, 0.0010)):
            stroke(a, O, [(s*x, y), (s*(x + 0.0060), y + 0.0024), (s*(x + 0.0095), y - 0.0006)], (0.0002, 0.0004, 0.0001), 0.0118, 0xA64A42)        # every winter since 1979
        # eyebrows: thick, white, and the left one still in two pieces
        for i in range(9):
            x = 0.0105 + 0.0050*i
            if s < 0 and i in (3, 4):
                continue
            root = O(s*x, 1.6490 + 0.0066*sin(pi*(i + 0.8)/9.5) + (0.0024 if s > 0 else 0.0), 0.0030)
            tip = (root[0] + s*(0.0064 + 0.0008*i), root[1] + 0.0064 - 0.0009*i, root[2] + 0.0062 - 0.0007*i)
            tube(a, [root, people.add(people.mix(root, tip, 0.5), (0, 0.0014, 0.0020)), tip], (0.0042, 0.0044, 0.0006), 4, 'trim' if i % 2 else 0xE9E8E0, (True, False))
    stroke(a, O, [(-0.0262, 1.6660), (-0.0282, 1.6560), (-0.0296, 1.6455)], (0.0004, 0.0011, 0.0004), 0.0030, 0xF1C6B5)
    for y, w in ((1.6700, 0.036), (1.6790, 0.040), (1.6875, 0.030)):
        stroke(a, O, [(-w, y - 0.0016), (-0.3*w, y + 0.0014), (0.35*w, y + 0.0004), (w, y - 0.0020)], (0.0002, 0.0008, 0.0008, 0.0002), 0.0020, soft)
    swell(a, T, [(-0.0190, 1.5400), (0.0, 1.5345), (0.0190, 1.5400), (0.0140, 1.5490), (-0.0140, 1.5490)], 0.0085, 'skin', glow)
    stroke(a, T, [(0.0, 1.5455), (0.0006, 1.5370)], (0.0009, 0.0004), 0.0082, dark)              # cleft chin. He used to be told about it
    # hair: a low parting on his left (-X) and every strand taken across from it
    tone = lambda i, k: 'trim' if (k + i//2) % 4 == 0 else 0xCBCAC1 if (k*5 + 2*i) % 13 == 0 else 'hair'
    combed(a, lv, ((-180, 1.5780), (-126, 1.5880), (-104, 1.6440), (-92, 1.6260), (-84, 1.6240), (-74, 1.6560), (-52, 1.6920), (-30, 1.7040), (0, 1.7020), (30, 1.6980), (54, 1.6860), (74, 1.6560), (84, 1.6240), (92, 1.6260), (104, 1.6440), (126, 1.5880), (180, 1.5780)),
           44, 8, 0.0098, 0.0011, tone, (-0.012, 1.7720, -0.018), 0.30, 0.0030)
    def dome(y):
        l = portraits.between(lv, min(y, 1.7470))
        f = 1.0 if y <= 1.7470 else sqrt(max(0.001, (1.7720 - y)/0.0250))
        return portraits.CZ, (l[1] + 0.0098)*f, (l[2] + 0.0098)*f, (l[3] + 0.0128)*f
    for i in range(13):
        h = 0.0030 + 0.0020*sin(5.1*i)
        line = strand(dome, 1.690, 1.7715, 0.0690 - 0.0128*i, (-0.054, -0.026, 0.020, 0.060, 0.0900), (0.0, h, h, 0.0030, 0.0), (0.0, 0.004, 0.006, 0.002, -0.006))
        tube(a, line, (0.0030, 0.0084, 0.0094, 0.0086, 0.0030), 5, ('trim', 'hair', 0xDAD9D0)[i % 3], (True, True), 0.55, side=(0, 0, 1))
    for i in range(5):                                                                         # one lick at the front that never obeyed anybody
        tube(a, [(-0.044 + 0.011*i, 1.7150 + 0.0020*i, 0.0740), (-0.030 + 0.013*i, 1.7230 + 0.0030*i, 0.0860), (-0.008 + 0.014*i, 1.7120 + 0.0040*i, 0.0850 - 0.003*i)], (0.0066, 0.0070, 0.0010), 4, 'trim' if i % 2 else 'hair', (True, False))
    for s in (1, -1):                                                                          # sideboards
        for i in range(3):
            tube(a, [on_head(lv, 1.6500 - 0.006*i, s*radians(84 + 7*i), 0.0050), on_head(lv, 1.6260 - 0.004*i, s*radians(83 + 7*i), 0.0068), on_head(lv, 1.6030 - 0.002*i, s*radians(80 + 6*i), 0.0024)], (0.0050, 0.0058, 0.0010), 4, 'trim' if i == 1 else 'hair', (True, False))
    chip_of_ice(a, (0.0330, crest(dome, 0.0330, 0.0420, 1.690, 1.7715) + 0.0115, 0.0420), 0.0072)
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# halves. Kelvin Trembath: buys a boat, sells the bow end as a seaside retreat and the stern end as another
# ----------------------------------------------------------------------------
HALVES = {'skin': 0xCB9268, 'wall': 0xA46E4B, 'stone': 0xA8665A, 'hair': 0x35261D, 'trim': 0x6B4D37}
WET, WET2, WET3, PALE, PALE2 = ('hair', 'paint'), ('trim', 'paint'), (0x231813, 'paint'), 0xE3B892, 0xD9AA82
FRAME, FRAME2, MIRROR = (0xF1F1EC, 'paint'), (0x23282C, 'paint'), ((0xF0772C, 'window'), (0xE2A03A, 'window'), (0x3C8FB0, 'window'), (0x25607F, 'window'))


def shades(a, c, v, n, ear):
    """Wrap-round mirror shades, parked. c is the bridge, v runs up the lenses, n looks out of them, ear is where the arms end."""
    P = lambda x, y, d=0.0: people.add(people.add(people.add(c, (1, 0, 0), x), v, y), n, d - 5.2*x*x)
    xs, top, low = (0.0050, 0.0240, 0.0440, 0.0590), (0.0125, 0.0180, 0.0170, 0.0080), (-0.0100, -0.0190, -0.0175, -0.0050)
    for s in (1, -1):
        for k in range(3):
            mid = [(top[j]*0.30 + low[j]*0.70) for j in (k, k + 1)]
            for y0, y1, t in (((low[k], low[k + 1]), mid, 0), (mid, (top[k], top[k + 1]), 2)):
                solid(a, [([P(s*xs[k], y0[0], 0.0012), P(s*xs[k + 1], y0[1], 0.0012), P(s*xs[k + 1], y1[1], 0.0012), P(s*xs[k], y1[0], 0.0012)], P(s*0.03, 0, -0.05), None)], MIRROR[t + (k + (s < 0)) % 2])
        rim = [P(s*x, y, 0.0004) for x, y in zip(xs, top)] + [P(s*x, y, 0.0004) for x, y in zip(xs[::-1], low[::-1])]
        tube(a, rim + rim[:2], 0.0024, 4, FRAME, (False, False), side=n, pick=lambda i, k: FRAME if i % 8 < 3 else FRAME2)
        hinge = P(s*0.0590, 0.0020, 0.0)
        end = (s*ear[0], ear[1], ear[2])
        tube(a, [hinge, people.add(people.mix(hinge, end, 0.40), (s*0.0100, 0.0030, 0.0)), people.add(people.mix(hinge, end, 0.78), (s*0.0040, 0.0030, 0.0)), end], (0.0034, 0.0032, 0.0030, 0.0022), 4, FRAME, (True, True), pick=lambda i, k: FRAME if i == 0 else FRAME2)
    tube(a, [P(-0.0060, 0.0050, 0.0010), P(0.0, 0.0072, 0.0030), P(0.0060, 0.0050, 0.0010)], 0.0024, 4, FRAME, (False, False))


def beard(a, lv, edge, n, reach, lift, amp, key, dark):
    """Close beard laid on the jaw. edge gives (degrees from the nose, height of its top line). Clean edges, because he pays for them."""
    rows, m = [], 4
    for i in range(m + 1):
        row = []
        for k in range(n + 1):
            d = -reach + 2*reach*k/n
            t, hi, lo = radians(d), table(edge, abs(d)), 1.5290 + 0.030*max(0.0, (abs(d) - 62)/40)
            h = 0.0008 if i == m else lift*(0.75 if i == 0 else 1.0) + (amp if (i + k) % 2 else -amp)
            row.append(on_head(lv, lo + (hi - lo)*i/m, t, h))
        rows.append(row)
    faces = []
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            tone = dark if (3*i + 5*k) % 7 == 0 else None
            c = (0.0, p[k][1] + 0.01, -0.02)
            faces += [((p[k], p[k + 1], q[k + 1]), c, tone), ((p[k], q[k + 1], q[k]), c, tone)]
    solid(a, faces, key)


def portraithalves(a):
    P = dict(wide=1.005, cheek=-0.0006, jaw=0.0050, chin=0.0045, taper=0.80, soft=0.0030, smile=(0.0030, 0.0030), lipw=0.0165, full=0.0044, iris=0x4F9A93,
             brows=(0.0052, 0.0006), browy=1.6458, browtilt=0.0016, browth=0.0050, browkey=(0x2B1E17, 'matte'), nose=(0.0440, 0.0152, 0.0290), eyeopen=0.88, eyelift=0.0008, gaze=0.0)
    lv, O = bare_face(a, 'portraithalves', P)
    T = jawline(lv)
    dark, soft, warm, glow = 0xA46E4B, 0xB98058, 0xC1845C, 0xD79F75
    ridge_nose(a, O, 0.0052, 0.0092, 'skin', up=1.6400, mid=1.6215, low=1.5985, out_=(0.0045, 0.0220, 0.0325))      # broken by a boom, and set by a friend
    nostrils(a, O, 0.0140, 1.5975, 'skin', 0x6E422E, 0.0115)
    for s in (1, -1):
        # where the glasses normally live: pale round the eyes, and a pale stripe back to each ear
        patch(a, O, [(s*0.0150, 1.6385), (s*0.0145, 1.6140), (s*0.0225, 1.6060), (s*0.0225, 1.6420)], 0.0010, PALE2)
        patch(a, O, [(s*0.0225, 1.6420), (s*0.0225, 1.6060), (s*0.0400, 1.6050), (s*0.0400, 1.6430)], 0.0010, PALE)
        patch(a, O, [(s*0.0400, 1.6430), (s*0.0400, 1.6050), (s*0.0530, 1.6110), (s*0.0560, 1.6380)], 0.0010, PALE)
        for y0, y1, t0, t1 in ((1.6240, 1.6330, 44, 62), (1.6250, 1.6330, 62, 80)):
            solid(a, [([on_head(lv, y0, s*radians(t0), 0.0014), on_head(lv, y0 + 0.001, s*radians(t1), 0.0014), on_head(lv, y1, s*radians(t1), 0.0014), on_head(lv, y1, s*radians(t0), 0.0014)], BACK, None)], PALE)
        lid(a, O, s, 0xD8A47E, dark, 0.0012)
        stroke(a, O, [(s*0.0185, 1.6112), (s*0.0305, 1.6080), (s*0.0430, 1.6110)], (0.0003, 0.0009, 0.0003), 0.0022, soft)
        for y0, y1 in ((1.6240, 1.6310), (1.6200, 1.6220), (1.6160, 1.6120), (1.6125, 1.6040)):
            stroke(a, O, [(s*0.0505, y0), (s*0.0635, y1)], (0.0007, 0.0002), 0.0026, dark)        # squinting at other people's boats
        swell(a, O, [(s*0.0340, 1.5950), (s*0.0500, 1.5880), (s*0.0690, 1.5980), (s*0.0690, 1.6080), (s*0.0500, 1.6070), (s*0.0400, 1.6040)], 0.0074, warm, glow)
        stroke(a, O, [(s*0.0205, 1.6000), (s*0.0315, 1.5890), (s*0.0365, 1.5800)], (0.0003, 0.0012, 0.0004), 0.0026, dark)
        # moustache, clipped to a line
        for q, tone in ((((0.0010, 1.5800), (0.0010, 1.5748), (0.0125, 1.5745), (0.0115, 1.5835)), None), (((0.0115, 1.5835), (0.0125, 1.5745), (0.0260, 1.5715), (0.0250, 1.5805)), 'trim'), (((0.0250, 1.5805), (0.0260, 1.5715), (0.0345, 1.5600), (0.0350, 1.5730)), None)):
            c = O(s*sum(x for x, _ in q)/4, sum(y for _, y in q)/4, 0.0110)
            for (x0, y0), (x1, y1) in zip(q, q[1:] + q[:1]):
                portraits.out(a, [c, O(s*x0, y0, 0.0030), O(s*x1, y1, 0.0030)], BACK, *full(tone or 'hair'))
    parted(a, O, 0.0240, (0.0072, 0.0056), 0.0072, 0.10, 'stone', y=1.5640, up=0.0042, down=0.0064,
           teeth=tuple((s*x0, s*x1, t, 0.0) for s in (1, -1) for x0, x1, t in ((0.0001, 0.0066, 0.0056), (0.0067, 0.0122, 0.0053), (0.0123, 0.0172, 0.0050))), tooth=0xFCFCFA)             # those were not cheap
    beard(a, lv, ((0, 1.5510), (14, 1.5520), (22, 1.5600), (29, 1.5745), (44, 1.5800), (60, 1.5900), (74, 1.6060), (84, 1.6360), (100, 1.6400)), 26, 96, 0.0062, 0.0009, 'hair', 'trim')
    patch(a, O, [(-0.0045, 1.5535), (0.0045, 1.5535), (0.0060, 1.5480), (-0.0060, 1.5480)], 0.0075, 'hair')                                                     # the bit under the lip
    for y, w in ((1.6720, 0.040), (1.6815, 0.034), (1.6900, 0.024)):
        stroke(a, O, [(-w, y + 0.0014), (-0.4*w, y + 0.0020), (0.3*w, y - 0.0002), (w, y - 0.0024)], (0.0002, 0.0008, 0.0007, 0.0002), 0.0022, soft)                 # one eyebrow does all the selling
    stroke(a, O, [(-0.0050, 1.6560), (-0.0042, 1.6450)], (0.0006, 0.0003), 0.0022, dark)
    # hair: a pot of something, a wide comb, straight back
    tone = lambda i, k: WET2 if k % 4 == 1 and i > 0 else WET3 if k % 4 == 3 else WET
    line = [(0, 1.7030), (18, 1.7070), (36, 1.7170), (52, 1.7040), (68, 1.6720), (80, 1.6400), (90, 1.6320), (102, 1.6420), (122, 1.5920), (180, 1.5760)]
    combed(a, lv, [(-d, y) for d, y in reversed(line[1:])] + line, 44, 8, 0.0100, 0.0021, tone, (0.0, 1.7690, -0.022), 0.0, 0.0040)

    def dome(y):
        l = portraits.between(lv, min(y, 1.7470))
        f = 1.0 if y <= 1.7470 else sqrt(max(0.001, (1.7690 - y)/0.0220))
        return portraits.CZ, (l[1] + 0.0110)*f, (l[2] + 0.0110)*f, (l[3] + 0.0150)*f
    for i in range(15):                                                                        # and what happens to it behind a pair of glasses
        x = -0.056 + 0.008*i
        z = 0.034 - 5.0*x*x - 0.004*(i % 2)
        y = crest(dome, x, z, 1.690, 1.7685)
        up = 0.0150 + 0.0070*sin(2.7*i + 0.6)
        tube(a, [(x, y - 0.004, z + 0.006), (1.04*x, y + 0.62*up, z + 0.001), (1.10*x + 0.003*sin(4.0*i), y + up, z - 0.017), (1.12*x + 0.004*sin(4.0*i), y + 0.45*up, z - 0.036)], (0.0060, 0.0068, 0.0046, 0.0008), 5, WET, (True, False),
             pick=lambda j, k, i=i: WET2 if (k + i) % 5 == 0 else WET3 if (k + i) % 5 == 3 else WET)
    ex = portraits.between(lv, 1.62)[1]
    shades(a, (0.0, 1.7390, 0.0665), people.unit((0.0, 0.62, -0.78)), people.unit((0.0, 0.78, 0.62)), (ex + 0.0110, 1.6680, -0.0280))
    # a carpenter's pencil, flat so it does not roll off half a deck
    red = (0xC9302A, 'paint')
    tube(a, [(-(ex + 0.0052), 1.6370, -0.0920), (-(ex + 0.0100), 1.6545, 0.0360), (-(ex + 0.0096), 1.6570, 0.0520), (-(ex + 0.0092), 1.6580, 0.0580)], (0.0072, 0.0072, 0.0030, 0.0006), 4, red, (True, True), 0.46, side=(0, 1, 0),
         pick=lambda i, k: (red if k % 2 else (0xE8D9B0, 'paint')) if i == 0 else 0xDDBE93 if i == 1 else 0x26292D)
    for i in range(11):                                                                        # sawdust. Iroko, by the colour
        d = (-68, -41, -20, 9, 27, 52, 71, -55, 38, -8, 60)[i]
        y = 1.5400 + 0.0042*((i*5) % 7) if i < 7 else 1.7050 + 0.0060*(i % 4)
        p, r = on_head(lv, y, radians(d), 0.0088 if i < 7 else 0.0135), 0.0011 + 0.0003*(i % 3)
        q = people.unit((sin(radians(d)), 0.0, cos(radians(d))))
        dash(a, (p, (q[2], 0.0, -q[0]), (0.0, 1.0, 0.0), q), 2*r, 1.5*r, 0xE2B36C)
    portraits.eyes(a, O, P)


def create(a):
    for lod in (0, 1):
        dace(Fixed(a, DACE), lod)
        hedley(Fixed(a, HEDLEY), lod)
    portraitdace(Fixed(a, DACE))
    portraithedley(Fixed(a, HEDLEY))
    portraithalves(Fixed(a, HALVES))
