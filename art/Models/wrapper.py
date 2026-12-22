"""Hard Shoulder FM · group 91 · wrapper. One free weekly paper and the things it is given away from.

Game axes, metres: +Y up, +Z toward the reader, +X right. Seen by the reader +X is on their LEFT and lettering on a +Z face runs from
+X to -X. Origins on the ground.

PALETTE       fixed on everything, so it is the same paper in every town: scarlet #C9281F, enamel white #F6F1E3, newsprint #E9E3D2, ink #2A2C2E,
              spot red #C8281F, chip gold #F2B632, chrome #C6CCCB, iron #1E2226
  door        the one live colour, on 'paint'. It is the local edition: bottle green #1F5D4A by default. Try navy #213954, oxblood #873929,
              petrol #115866, mustard #C78133, heather #6B4A72. Keep it darker than the enamel, the cone of chips sits on it
THE MARK      chips in a cone of this week's paper, on the local colour, enamel rim. Same drawing wherever it appears

paperbox      levels 0 1 2. x +-0.380, y 0 to 1.340 (a chip somebody left on top reaches 1.349), z -0.261 to 0.314
  parts       body (0, 0, 0)   flap (0, 1.093, 0.275), levels 0 and 1. At level 2 it is shut and baked into body
  flap        turns about X, 0 shut, -90 open and no further, it meets the enamel board there. Handle bar centre (0, 0.600, 0.3035) when shut,
              x +-0.150, radius 0.0105. There is no glass in it, only the thick rim and two slivers of glare clear of your text
  board       flat enamel, centre (0, 1.196, 0.295), 0.666 x 0.171, faces +Z, wants black or scarlet letters
  page        yours at z 0.246, centre (0, 0.854), 0.320 x 0.392. My blank sheet is behind it at z 0.244, its printed borders at z 0.2458 start at
              x +-0.162 and y 0.655 and 1.053. The rim leaves x +-0.204, y 0.640 to 1.066 open
  light       lit strip under the hood, (0, 1.098, 0.262), shining down the page
  back        blank service plate for a round number, centre (0, 0.775, -0.256), 0.164 x 0.074, faces -Z
  mount       four lugs with nuts, x +-0.350, z 0.150 and -0.195, flat on y 0

crier         levels 0 1 2, one part. x +-0.2915, y 0 to 0.988, z -0.230 to 0.230
  bill        sheet face at z 0.195 exactly, faces +Z. Clear x +-0.245, y 0.2095 to 0.9085, centre (0, 0.559, 0.195), wants black letters. Red rules are
              above y 0.9165 and below y 0.203. The hem ripples from y 0.2095 down. Nothing stands in front of the clear part
  shoes       'door', so the default is the green you asked for
  behind      last week's bill, torn, hangs on the back leg. The marks on it are plain ink bars, not letters

foldedcopy    levels 0 1. x +-0.188, z +-0.146, y 0 to 0.016, head toward -Z, lies flat. Read it from +Z, where the reader's left is +X
  masthead    blank red, centre (0, 0.0142, -0.120), 0.352 x 0.038, faces up. A line of lettering runs from +X to -X, its top toward -Z
  hold        fold is the +Z edge, clear of print for 9 mm. The underside is printed too, for when it is in Jo's hands
  photograph  the usual suspect in front of a height chart, with the evidence in his beak

vintagepress  levels 0 1 2, one part. x -1.346 to 1.342, y 0 to 2.724, z -0.920 to 0.930
  sign        blank enamel field at z 0.924, frame edge at z 0.930. Yours at (0, 2.185, 0.929), 2.10 x 0.24, sits 5 mm in front of the field
  counter     top y 1.061, centre y 1.036, z 0.020 to 0.585, x +-1.26. Free serving space x -0.35 to 0.05. Tea at x 0.12, till x 0.33 to 0.59
  one copy    tray on the counter, on the customer's right: put foldedcopy at (-0.580, 1.071, 0.335), no turn needed
  operator    stands at x -0.35 to 0.30, z -0.56 to 0.00, on a floor at y 0.24, headroom to y 2.28. Closed at the back, door drawn on
  opening     x +-1.10, y 1.061 to 2.12, front plane z 0.300. Clothed front rail at y 2.374, z 0.879
  lights      five lamps (0 +-0.45 +-0.90, 2.07, 0.35), and the till's little window (0.46, 1.22, 0.11)
  wheels      at x +-1.31, y 0.3925, z -0.30, radius 0.40, fixed. Legs hold it level

Triangles by hand count, near middle far: paperbox 1560 365 68, crier 760 176 36, foldedcopy 527 92, vintagepress 2859 633 104.
"""
from math import cos, sin, sqrt, pi, tau

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)
SCARLET, SCARLET2, SCARLET3 = (0xC9281F, 'paint'), (0x9C1C18, 'paint'), (0xDA3B2C, 'paint')
ENAMEL, ENAMEL2, IRON, CHROME, STEEL = (0xF6F1E3, 'paint'), (0xDCD4BF, 'paint'), (0x1E2226, 'paint'), (0xC6CCCB, 'metal'), (0x8C9595, 'metal')
NEWS, NEWS2, NEWS3, PINK, INK, INK2, INK3, SPOT = (0xE9E3D2, 'matte'), (0xD8D1BD, 'matte'), (0xC4BCA7, 'matte'), (0xE0B39E, 'matte'), (0x2A2C2E, 'matte'), (0x7B796F, 'matte'), (0x57585A, 'matte'), (0xC8281F, 'matte')
GOLD, GOLD2, GOLD3 = (0xF2B632, 'paint'), (0xDD9420, 'paint'), (0xF8CB5C, 'paint')
RIM, RIM2, RIM3, GLINT = (0xBDD6D3, 'paint'), (0xE4F2EF, 'paint'), (0x8DAFAD, 'paint'), (0xFAFFFE, 'paint')
EDITION, SHADOW, GLOW = ('door', 'paint'), (0x2B0F0D, 'matte'), (0xFFE3AE, 'lit')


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
        d = dot(m, sub(p[3], p[0])) / (sqrt(dot(m, m)) or 1.0)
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


def cord(line, r, n, key, ends=(False, False), side=None):
    """Tapering round form of n sides through a line of points."""
    radii, loops, m, e = r if isinstance(r, (tuple, list)) else [r]*len(line), [], len(line), side
    for i, p in enumerate(line):
        d = unit(sub(line[min(i + 1, m - 1)], line[max(i - 1, 0)]))
        e = unit(add(e, d, -dot(e, d)) if e else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))
        f = cross(d, e)
        loops.append([add(add(p, e, radii[i]*cos(tau*(k + 0.5)/n)), f, radii[i]*sin(tau*(k + 0.5)/n)) for k in range(n)])
    return loft(loops, key, ends)


def block(c, size, key, skip=''):
    """Box. skip leaves faces out: l r (-X +X), b t (bottom top), k f (back front)."""
    x, y, z = (s/2 for s in size)
    P = lambda i, j, k: (c[0] + i*x, c[1] + j*y, c[2] + k*z)
    sides = {'l': (LEFT, [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]), 'r': (RIGHT, [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]),
             'b': (DOWN, [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]), 't': (UP, [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]),
             'k': (REAR, [(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)]), 'f': (FRONT, [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)])}
    return [piece for name, (way, pts) in sides.items() if name not in skip for piece in panel([P(*p) for p in pts], way, key)]


def bar(p, q, w, h, key, up=UP, ends=(True, True)):
    """Rectangular stick from p to q, w across and h deep."""
    d = unit(sub(q, p))
    s = unit(cross(up if abs(dot(d, up)) < 0.95 else RIGHT, d))
    t = cross(d, s)
    return loft([[add(add(o, s, i*w/2), t, j*h/2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for o in (p, q)], key, ends)


def twin(pieces):
    """The same thing on the other side."""
    return [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


def plane(o, x, y):
    """Picture plane. P(u, v, h) goes u along x, v along y and h out toward the reader."""
    n = cross(x, y)
    return lambda u, v, h=0.0: tuple(o[k] + u*x[k] + v*y[k] + h*n[k] for k in range(3))


def draw(P, pts, h, key):
    return panel([P(u, v, h) for u, v in pts], sub(P(0, 0, 1), P(0, 0, 0)), key)


def rect(P, u0, u1, v0, v1, h, key):
    return draw(P, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], h, key)


def circle(u, v, r, n):
    return [(u + r*cos(tau*(k + 0.5)/n), v + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


def card(u0, u1, v0, v1, r=0.0, n=1):
    """Outline of a rectangle, its corners taken off in n steps."""
    if not r:
        return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    return [(cu + r*cos(t + pi/2*k/n), cv + r*sin(t + pi/2*k/n)) for cu, cv, t in ((u1 - r, v0 + r, -pi/2), (u1 - r, v1 - r, 0), (u0 + r, v1 - r, pi/2), (u0 + r, v0 + r, pi)) for k in range(n + 1)]


def ring(P, a, ha, b, hb, key, out=1.0, side=0.0):
    """Strip between outline a at height ha and outline b at hb. out is how much it looks at the reader, side how much away from its middle."""
    n, m, res = sub(P(0, 0, 1), P(0, 0, 0)), len(a), []
    cu, cv = sum(p[0] for p in a)/m, sum(p[1] for p in a)/m
    for k in range(m):
        j = (k + 1) % m
        off = sub(P((a[k][0] + a[j][0])/2 - cu, (a[k][1] + a[j][1])/2 - cv), P(0, 0))
        res += panel([P(*a[k], ha), P(*a[j], ha), P(*b[j], hb), P(*b[k], hb)], add(tuple(out*c for c in n), unit(off), side), key)
    return res


def emboss(P, u0, u1, v0, v1, h0, h1, b, key, face=None):
    """Raised plate with a bevel b wide."""
    return ring(P, card(u0, u1, v0, v1), h0, card(u0 + b, u1 - b, v0 + b, v1 - b), h1, key, 1.0, 1.0) + rect(P, u0 + b, u1 - b, v0 + b, v1 - b, h1, face or key)


def bolt(P, u, v, h, r, t, key, n=6):
    return ring(P, circle(u, v, r, n), h, circle(u, v, 0.66*r, n), h + t, key, 1.0, 1.0) + draw(P, circle(u, v, 0.66*r, n), h + t, key)


def send(a, out):
    groups = {}
    for pts, key in out:
        groups.setdefault(key, []).append(pts)
    for (col, mat), polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, col, mat)


# ----------------------------------------------------------------------------
# what every edition has on it
# ----------------------------------------------------------------------------
def column(P, u0, u1, v, plan, h, k=1.0):
    """A column of newsprint from too far off to read, going down from v. r red box, . a line of type, p photograph, - red rule, b black advert,
    e the local colour, space is space."""
    size, out = {'r': (0.021, SPOT), '.': (0.005, INK2), 'p': (0.036, INK3), '-': (0.0026, SPOT), 'b': (0.040, INK), 'e': (0.028, EDITION), ' ': (0.006, None)}, []
    for c in plan:
        t, key = size[c]
        if key:
            out += rect(P, u0, u1, v - k*t, v, h, key)
        v -= k*(t + 0.004)
    return out


def mark(P, u, v, r, h, lod):
    """The paper's own mark, r to the outside of its rim: chips in a cone of this week's edition."""
    n, out = (20, 10, 6)[lod], []
    at = lambda x, y: (u + r*x, v + r*y)
    if lod == 0:
        out += ring(P, circle(u, v, r, n), h, circle(u, v, 0.95*r, n), h + 0.010, ENAMEL, 1.0, 1.0) + ring(P, circle(u, v, 0.95*r, n), h + 0.010, circle(u, v, 0.86*r, n), h + 0.010, ENAMEL)
    else:
        out += ring(P, circle(u, v, r, n), h, circle(u, v, 0.84*r, n), h + 0.010, ENAMEL, 1.0, 1.0) if lod == 1 else draw(P, circle(u, v, r, n), h + 0.006, ENAMEL)
    out += draw(P, circle(u, v, 0.88*r if lod < 2 else 0.84*r, n), h + (0.0065 if lod == 0 else 0.0085 if lod == 1 else 0.012), EDITION)
    chips = ((-0.30, -27, 0.52, GOLD), (-0.19, -14, 0.60, GOLD3), (-0.06, -5, 0.56, GOLD2), (0.07, 6, 0.62, GOLD), (0.20, 16, 0.55, GOLD3), (0.31, 29, 0.50, GOLD))
    h += (0.0085, 0.012, 0.018)[lod]
    if lod == 2:
        return out + draw(P, [at(-0.45, 0.10), at(0.45, 0.10), at(0.0, 0.62)], h, GOLD) + draw(P, [at(-0.42, 0.16), at(0.42, 0.19), at(0.05, -0.71)], h + 0.005, NEWS)
    for j, (x, deg, tall, key) in enumerate(chips if lod == 0 else (chips[0], chips[2], chips[3], chips[5])):
        s, c = sin(deg*pi/180), cos(deg*pi/180)
        w = 0.058 if lod == 0 else 0.080
        foot, top = (x, 0.06), (x + tall*s, 0.06 + tall*c)
        out += draw(P, [at(foot[0] - w*c, foot[1] + w*s), at(foot[0] + w*c, foot[1] - w*s), at(top[0] + w*c, top[1] - w*s), at(top[0] - w*c, top[1] + w*s)], h + 0.0011*j, key)
        if lod == 0:                                                                            # the shady side of each chip
            out += draw(P, [at(foot[0] + 0.35*w*c, foot[1] - 0.35*w*s), at(foot[0] + w*c, foot[1] - w*s), at(top[0] + w*c, top[1] - w*s), at(top[0] + 0.35*w*c, top[1] - 0.35*w*s)], h + 0.0011*j + 0.0006, GOLD2 if key != GOLD2 else (0xB87716, 'paint'))
    h += 0.0085
    a0, b0, tip = (-0.42, 0.14, 0), (0.42, 0.19, 0), (0.05, -0.71, 0)
    left, right = (lambda t: mix(a0, tip, t)), (lambda t: mix(b0, tip, t))
    strip = lambda t0, t1, e, d, key: draw(P, [at(*mix(left(t), right(t), f)[:2]) for t, f in ((t0, e), (t0, 1 - e), (t1, 1 - e), (t1, e))], h + d, key)
    out += draw(P, [at(*p[:2]) for p in (a0, b0, tip)], h, NEWS) + strip(0.05, 0.22, 0.0, 0.0024, SPOT)
    if lod == 0:
        out += draw(P, [at(0.09, 0.165), at(0.42, 0.19), at(0.05, -0.71)], h + 0.0012, NEWS2)
        for t0, t1, e in ((0.30, 0.345, 0.12), (0.40, 0.445, 0.14), (0.50, 0.545, 0.17), (0.61, 0.655, 0.22)):
            out += strip(t0, t1, e, 0.0024, INK3)
    return out


# ----------------------------------------------------------------------------
# paperbox. Somebody at the council thought it was a postbox and painted it to match
# ----------------------------------------------------------------------------
def front(y):
    return 0.256 if y >= 0.545 else 0.208 + (y - 0.095)*0.048/0.45


def shell(y, out=0.0):
    """Plan of the cabinet at height y. Corners cut, lower half leaning back to leave room for toes."""
    t = 0.414*out
    half = [(0.325 + t, y, -0.243 - out), (0.345 + out, y, -0.223 - t), (0.345 + out, y, front(y) - 0.034 + t), (0.311 + t, y, front(y) + out)]
    return half + [(-x, y, z) for x, y, z in reversed(half)]


def hood(lod):
    """Rolled enamel cap, a little higher in the middle than at the ends."""
    prof = ((0.286, 1.100, 0.0), (0.286, 1.302, 0.5), (0.266, 1.322, 0.8), (0.205, 1.337, 1.0), (0.040, 1.340, 1.0), (-0.185, 1.327, 1.0), (-0.250, 1.298, 0.5), (-0.250, 1.100, 0.0))
    if lod:
        prof = tuple(prof[k] for k in ((0, 1, 2, 4, 6, 7) if lod == 1 else (0, 1, 4, 6, 7)))
    half = (((0.380, 0.030), (0.364, 0.012), (0.200, 0.004)), ((0.380, 0.030), (0.364, 0.012)), ((0.380, 0.0),))[lod]
    loops = []
    for x, drop in [(-x, d) for x, d in half] + ([(0.0, 0.0)] if lod == 0 else []) + list(reversed(half)):
        end = abs(x) > 0.37 and lod < 2
        loops.append([(x, y - drop*w + (0.008 if end and w == 0 else 0.0), z*(0.952 if end else 1.0)) for z, y, w in prof])
    last = len(prof) - 1
    return loft(loops, lambda i, k: SCARLET2 if k == last else SCARLET3 if k in (1, 2) else SCARLET, (True, True))


def paperbox(a, lod):
    a.asset('paperbox', lod)
    near, Pf, Pb, Ps = lod == 0, plane((0, 0, 0.256), RIGHT, UP), plane((0, 0, -0.243), LEFT, UP), plane((0.345, 0, 0), REAR, UP)
    lean = plane((0, 0.318, front(0.318)), RIGHT, unit((0, 0.45, 0.048)))
    out = hood(lod) + rect(Pf, -0.333, 0.333, 1.1105, 1.2815, 0.039, ENAMEL)
    if lod == 2:
        box = lambda y: [(0.345, y, -0.243), (0.345, y, front(y)), (-0.345, y, front(y)), (-0.345, y, -0.243)]
        papers = rect(Ps, -0.155, 0.125, 0.640, 0.950, 0.004, NEWS2)
        out += loft([box(0.0), box(0.095)], IRON) + loft([box(0.095), box(0.545), box(1.10)], SCARLET) + papers + twin(papers) + mark(lean, 0, 0, 0.158, 0.0, 2)
        out += rect(Pf, -0.214, 0.214, 0.622, 1.070, 0.010, NEWS) + ring(Pf, card(-0.240, 0.240, 0.570, 1.086), 0.022, card(-0.204, 0.204, 0.634, 1.066), 0.022, RIM) + rect(Pf, -0.150, 0.150, 0.588, 0.612, 0.045, CHROME)
        send(a, out)
        return
    out += ring(Pf, card(-0.342, 0.342, 1.1035, 1.2905), 0.0305, card(-0.333, 0.333, 1.1105, 1.2815), 0.039, ENAMEL2, 1.0, 1.0)
    # iron skirt bolted to the pavement, then the cabinet with its three real openings
    out += loft([shell(0.0, 0.006), shell(0.086, 0.006), shell(0.096, -0.002)] if near else [shell(0.0, 0.006), shell(0.096, 0.006)], IRON)
    for s in (-1, 1):
        for z in (0.150, -0.195):
            out += block((0.350*s, 0.007, z), (0.056, 0.014, 0.060), IRON, 'b')
            if near:
                out += bolt(plane((0.3655*s, 0.014, z), RIGHT, REAR), 0, 0, 0.0, 0.0095, 0.008, CHROME)
    edge = lambda k: SCARLET3 if k % 2 == 0 else SCARLET
    out += loft([shell(0.095), shell(0.545)], lambda i, k: edge(k)) + loft([shell(0.545), shell(1.10)], lambda i, k: None if k in (1, 3, 5) else edge(k))
    hole = card(-0.214, 0.214, 0.622, 1.070)
    out += ring(Pf, card(-0.311, 0.311, 0.545, 1.10), 0.0, hole, 0.0, SCARLET)
    out += loft([shell(0.530), shell(0.533, 0.008), shell(0.553, 0.008), shell(0.556)] if near else [shell(0.530, 0.008), shell(0.556, 0.008)], ENAMEL)
    out += emboss(Pb, -0.262, 0.262, 0.135, 1.055, 0.0, 0.010, 0.012, SCARLET2, SCARLET)
    # the front page, blank where yours goes, busy down both edges
    out += rect(Pf, *((-0.192, 0.192, 0.640, 1.064) if near else (-0.214, 0.214, 0.622, 1.070)), -0.012, NEWS)
    if near:
        out += ring(Pf, hole, 0.0, hole, -0.024, SCARLET2, 0.0, -1.0) + rect(Pf, -0.214, 0.214, 0.622, 1.070, -0.024, SHADOW)
        out += rect(Pf, -0.199, 0.187, 0.634, 1.060, -0.0155, NEWS2) + rect(Pf, -0.186, 0.203, 0.629, 1.0665, -0.019, NEWS3)
        for u0, u1, v0, v1 in ((-0.1645, -0.1625, 0.6535, 1.0545), (0.1625, 0.1645, 0.6535, 1.0545), (-0.1625, 0.1625, 1.0525, 1.0545), (-0.1625, 0.1625, 0.6535, 0.6555)):
            out += rect(Pf, u0, u1, v0, v1, -0.0102, INK)
        out += column(Pf, 0.1675, 0.1890, 1.052, 'r...p....-b...e...p...r', -0.0102) + column(Pf, -0.1890, -0.1675, 1.052, 'p...-....e...b....-r...p', -0.0102)
        out += draw(Pf, [(-0.192, 0.640), (-0.171, 0.640), (-0.192, 0.661)], -0.0090, NEWS3)     # one corner already thumbed
        out += lamp_strip()
    else:
        out += rect(Pf, 0.1675, 0.1890, 0.660, 1.050, -0.0085, INK2) + rect(Pf, -0.1890, -0.1675, 0.660, 1.050, -0.0085, INK2)
    out += mark(lean, 0, 0, 0.158, 0.008 if near else 0.0, lod)
    # this side and its twin: bundles behind bars in a slot
    side, slot = [], card(-0.155, 0.125, 0.640, 1.005)
    if near:
        out += emboss(lean, -0.262, 0.262, -0.176, 0.186, 0.0, 0.008, 0.012, SCARLET3, SCARLET)
        side += ring(Ps, card(-0.222, 0.223, 0.545, 1.10), 0.0, slot, 0.0, SCARLET) + ring(Ps, card(-0.169, 0.139, 0.626, 1.019), 0.0, slot, 0.006, SCARLET3, 1.0, 1.0) + ring(Ps, slot, 0.006, slot, -0.024, SCARLET2, 0.0, -1.0)
        v = 0.640
        for k, t in enumerate((0.026, 0.020, 0.024, 0.018, 0.028, 0.022, 0.019, 0.025, 0.021, 0.027, 0.018, 0.024, 0.023)):
            side += rect(Ps, -0.155 + 0.005*((3*k) % 4), 0.125 - 0.004*((5*k + 1) % 4), v, v + t, -0.010 - 0.0022*((7*k) % 4), PINK if k == 7 else (NEWS, NEWS3, NEWS2)[(2*k + k//4) % 3])
            v += t
        side += rect(Ps, -0.155, 0.125, 0.640, 0.935, -0.024, SHADOW) + rect(Ps, -0.155, 0.125, 0.935, 1.005, -0.110, SHADOW)
        for u in (-0.155, 0.125):
            side += panel([Ps(u, 0.935, -0.024), Ps(u, 0.935, -0.110), Ps(u, 1.005, -0.110), Ps(u, 1.005, -0.024)], (0, 0, u), SHADOW)
        for e0, e1, y, key in ((-0.012, -0.110, 0.935, NEWS), (-0.026, -0.048, 0.9366, SPOT)):
            side += panel([Ps(-0.155, y, e0), Ps(0.125, y, e0), Ps(0.125, y, e1), Ps(-0.155, y, e1)], UP, key)
        for u in (-0.060, 0.035):
            side += cord([Ps(u, 0.634, 0.001), Ps(u, 1.011, 0.001)], 0.0042, 4, CHROME)
        side += emboss(Ps, -0.150, 0.195, 0.150, 0.500, 0.0, 0.007, 0.012, SCARLET3, SCARLET)
        for x in (0.1915, 0.2585):                                                              # the hinge's fixed knuckles
            side += cord([(x - 0.0155, 1.093, 0.275), (x + 0.0155, 1.093, 0.275)], 0.0085, 6, STEEL, (True, True)) + block((x, 1.093, 0.263), (0.027, 0.010, 0.016), STEEL, 'kf')
        side += bolt(Pf, 0.352, 1.135, 0.030, 0.0065, 0.0045, CHROME) + bolt(Pf, 0.352, 1.255, 0.030, 0.0065, 0.0045, CHROME)
        side += bolt(Pb, 0.293, 0.180, 0.0, 0.009, 0.006, CHROME) + bolt(Pb, 0.293, 1.010, 0.0, 0.009, 0.006, CHROME)
    else:
        side += rect(Ps, -0.222, 0.223, 0.545, 1.10, 0.0, SCARLET) + rect(Ps, -0.155, 0.125, 0.640, 1.005, 0.003, SHADOW)
        for k, key in enumerate((NEWS2, NEWS, NEWS3, NEWS)):
            side += rect(Ps, -0.150, 0.120, 0.646 + 0.075*k, 0.713 + 0.075*k, 0.006, key)
    out += side + twin(side)
    # it used to take ten pence. Now a plate covers the slot
    c, s = cos(0.42), sin(0.42)
    tag = lambda k: [(-0.277 + k*(u*c - v*s), 0.905 + k*(u*s + v*c)) for u, v in ((-0.025, -0.0085), (0.025, -0.0085), (0.025, 0.0085), (-0.025, 0.0085))]
    if near:
        out += bolt(Pf, -0.277, 0.905, 0.0, 0.031, 0.006, STEEL, 10) + rect(Pf, -0.2805, -0.2735, 0.888, 0.922, 0.0072, INK)
        out += ring(Pf, tag(1.0), 0.006, tag(1.0), 0.0100, EDITION, 0.0, 1.0) + draw(Pf, tag(1.0), 0.0100, EDITION)
        for e in (-0.018, 0.018):
            out += draw(Pf, circle(-0.277 + e*c, 0.905 + e*s, 0.0036, 4), 0.0112, CHROME)
        out += draw(Pf, [(0.268, 0.600), (0.286, 0.600), (0.286, 0.648), (0.301, 0.648), (0.277, 0.684), (0.253, 0.648), (0.268, 0.648)], 0.0015, ENAMEL)      # lift
        # the way in for whoever fills it
        for y in (0.260, 0.900):
            out += cord([(0.268, y - 0.040, -0.2505), (0.268, y + 0.040, -0.2505)], 0.0085, 6, STEEL, (True, True))
        out += bolt(Pb, 0.205, 0.600, 0.010, 0.017, 0.005, CHROME, 8) + rect(Pb, 0.2025, 0.2075, 0.592, 0.608, 0.0162, INK) + emboss(Pb, -0.085, 0.085, 0.735, 0.815, 0.010, 0.013, 0.003, ENAMEL)
        for k in range(3):
            y = 0.915 + 0.034*k
            out += rect(Pb, -0.095, 0.095, y, y + 0.018, 0.0115, SHADOW) + panel([Pb(-0.095, y + 0.004, 0.018), Pb(0.095, y + 0.004, 0.018), Pb(0.095, y + 0.020, 0.0115), Pb(-0.095, y + 0.020, 0.0115)], (0, 0.4, -1), SCARLET3)
        # a chip somebody left on the roof
        out += bar((0.128, 1.3435, 0.062), (0.186, 1.3435, 0.086), 0.0115, 0.0110, GOLD) + bar((0.176, 1.3425, 0.040), (0.204, 1.3425, 0.036), 0.0105, 0.0100, GOLD3)
    else:
        out += draw(Pf, circle(-0.277, 0.905, 0.031, 6), 0.004, STEEL) + draw(Pf, tag(1.0), 0.008, EDITION)
    send(a, out)
    # the flap: a thick acrylic rim, strap hinges down its sides, a chrome bar you can get a whole hand round
    a.part('flap', (0, 1.093, 0.275))
    n = 2 if near else 1
    o0, o1 = card(-0.240, 0.240, 0.570, 1.086, 0.030, n), card(-0.234, 0.234, 0.576, 1.080, 0.026, n)
    i1, i0 = card(-0.214, 0.214, 0.630, 1.079, 0.020, n), card(-0.204, 0.204, 0.640, 1.066, 0.014, n)
    out = ring(Pf, o0, 0.006, i0, 0.006, RIM3, -1.0) + ring(Pf, i1, 0.028, i0, 0.006, RIM2, 1.0, -1.0)
    if near:
        out += ring(Pf, o0, 0.006, o0, 0.022, RIM3, 0.0, 1.0) + ring(Pf, o0, 0.022, o1, 0.028, RIM2, 1.0, 1.0) + ring(Pf, o1, 0.028, i1, 0.028, RIM)
        out += emboss(Pf, -0.186, 0.186, 0.579, 0.621, 0.028, 0.031, 0.003, STEEL)
        out += cord([(-0.155, 0.600, 0.3035), (-0.150, 0.600, 0.3035), (0.150, 0.600, 0.3035), (0.155, 0.600, 0.3035)], (0.007, 0.0105, 0.0105, 0.007), 8, CHROME, (True, True))
        strap = cord([(0.120, 0.600, 0.287), (0.120, 0.600, 0.3035)], 0.0070, 6, CHROME) + bolt(Pf, 0.120, 0.600, 0.031, 0.0140, 0.006, STEEL)
        strap += emboss(Pf, 0.2135, 0.2375, 0.985, 1.079, 0.028, 0.0305, 0.002, STEEL) + bolt(Pf, 0.2255, 1.003, 0.0305, 0.0060, 0.0035, CHROME) + bolt(Pf, 0.2255, 1.040, 0.0305, 0.0060, 0.0035, CHROME)
        strap += cord([(0.209, 1.093, 0.275), (0.241, 1.093, 0.275)], 0.0085, 6, CHROME, (True, True))
        out += draw(Pf, [(0.166, 0.985), (0.172, 0.985), (0.200, 1.045), (0.194, 1.045)], 0.020, GLINT) + draw(Pf, [(0.180, 0.985), (0.1835, 0.985), (0.2025, 1.0255), (0.199, 1.0255)], 0.020, GLINT)
    else:
        out += ring(Pf, o0, 0.006, o0, 0.028, RIM3, 0.0, 1.0) + ring(Pf, o0, 0.028, i1, 0.028, RIM) + bar((-0.155, 0.600, 0.3035), (0.155, 0.600, 0.3035), 0.019, 0.019, CHROME)
        strap = block((0.120, 0.600, 0.290), (0.014, 0.014, 0.018), STEEL, 'kf') + rect(Pf, 0.2135, 0.2375, 0.985, 1.079, 0.031, STEEL) + bar((0.176, 1.093, 0.275), (0.274, 1.093, 0.275), 0.015, 0.015, STEEL)
    send(a, out + strap + twin(strap))


def lamp_strip():
    """Night light tucked up under the hood."""
    return panel([(-0.170, 1.0985, 0.257), (0.170, 1.0985, 0.257), (0.170, 1.0985, 0.267), (-0.170, 1.0985, 0.267)], DOWN, GLOW)


# ----------------------------------------------------------------------------
# crier. The bill outside the newsagent's, held up by wire and stubbornness
# ----------------------------------------------------------------------------
BILL = (0xF3EAD0, 'matte')


def squash(P, k):
    """The same picture plane with its relief made k times as deep, for small versions of things."""
    return lambda u, v, h=0.0: P(u, v, k*h)


def hem(x, t, back=0.0):
    """Bottom edge of the bill, t from 0 where it leaves the frame to 1 at the ripple."""
    return (x, 0.2095 - 0.0465*t, 0.195 - back + t*(0.0065*sin(24.0*x + 0.6) + 0.0035*sin(55.0*x)) + 0.011*(t if back else t*t))


def crier(a, lod):
    a.asset('crier', lod)
    near, Pf, Pb, Pl = lod == 0, plane((0, 0, 0.195), RIGHT, UP), plane((0, 0, 0.191), LEFT, UP), plane((0, 0.035, -0.199), LEFT, (0, 0.9183, 0.3958))
    if lod == 2:
        out = block((0, 0.046, 0.190), (0.583, 0.092, 0.078), EDITION, 'b') + rect(Pf, -0.262, 0.262, 0.163, 0.945, 0.0, BILL) + rect(Pb, -0.262, 0.262, 0.163, 0.945, 0.0, NEWS3) + rect(Pf, -0.245, 0.245, 0.9165, 0.9375, 0.004, SPOT)
        for u0, u1, v0, v1 in ((-0.2915, -0.274, 0.090, 0.958), (0.274, 0.2915, 0.090, 0.958), (-0.274, 0.274, 0.944, 0.958)):
            out += rect(Pf, u0, u1, v0, v1, 0.002, IRON) + rect(Pb, u0, u1, v0, v1, 0.002, IRON)
        for u in (-0.262, 0.262):
            leg = [Pl(u - 0.008, -0.035), Pl(u + 0.008, -0.035), Pl(u + 0.008, 0.947), Pl(u - 0.008, 0.947)]
            out += panel(leg, REAR, IRON) + panel(leg, FRONT, IRON)
        send(a, out)
        return
    # the bill itself, its red rules, and a hem that has been rained on
    out = rect(Pf, -0.262, 0.262, 0.2095, 0.945, 0.0, BILL) + rect(Pb, -0.262, 0.262, 0.2095, 0.945, 0.0, NEWS3)
    out += rect(Pf, -0.245, 0.245, 0.9165, 0.9285, 0.0015, SPOT) + rect(Pf, -0.245, 0.245, 0.9345, 0.9375, 0.0015, SPOT)
    n, rows = (14, ((0.0, 0.14, BILL), (0.14, 0.36, SPOT), (0.36, 1.0, BILL))) if near else (6, ((0.0, 0.36, SPOT), (0.36, 1.0, BILL)))
    for k in range(n):
        x0, x1 = -0.262 + 0.524*k/n, -0.262 + 0.524*(k + 1)/n
        for t0, t1, key in rows:
            out += panel([hem(x0, t0), hem(x1, t0), hem(x1, t1), hem(x0, t1)], FRONT, key)
        out += panel([hem(x0, 0.0, 0.004), hem(x1, 0.0, 0.004), hem(x1, 1.0, 0.004), hem(x0, 1.0, 0.004)], REAR, NEWS3)
    # wire: a front frame, a leg behind it, both clipped at the top
    if near:
        out += cord([(-0.285, 0.060, 0.190), (-0.285, 0.921, 0.190), (-0.276, 0.942, 0.190), (-0.255, 0.951, 0.190), (0.255, 0.951, 0.190), (0.276, 0.942, 0.190), (0.285, 0.921, 0.190), (0.285, 0.060, 0.190)], 0.0065, 8, IRON)
        out += cord([(-0.285, 0.148, 0.186), (0.285, 0.148, 0.186)], 0.0055, 6, IRON)
    else:
        out += cord([(-0.285, 0.060, 0.190), (-0.285, 0.951, 0.190), (0.285, 0.951, 0.190), (0.285, 0.060, 0.190)], 0.0075, 4, IRON)
    out += cord([(-0.262, 0.035, -0.199), (-0.262, 0.905, 0.176), (0.262, 0.905, 0.176), (0.262, 0.035, -0.199)], 0.0060 if near else 0.0075, 6 if near else 3, IRON)
    for x in (-0.165, 0.165):
        lo, hi = ([(x - 0.031, y, z0), (x + 0.031, y, z0), (x + 0.031, y, z1), (x - 0.031, y, z1)] for y, z0, z1 in ((0.9135, 0.1895, 0.2005), (0.950, 0.180, 0.211)))
        out += loft([lo, hi], STEEL, (False, True))
        for z0, z1 in (((0.1815, 0.176), (0.2095, 0.215)) if near else ()):
            lever = [(x - 0.016, 0.950, z0), (x + 0.016, 0.950, z0), (x + 0.011, 0.974, z1), (x - 0.011, 0.974, z1)]
            out += panel(lever, FRONT, CHROME) + panel(lever, REAR, CHROME)
    out += mark(squash(plane((0, 0, 0.2035), RIGHT, UP), 0.34), 0, 0.950, 0.038, 0.0, 0 if near else 2) + draw(plane((0, 0, 0.203), LEFT, UP), circle(0, 0.950, 0.038, 20 if near else 6), 0.0, IRON)
    # painted iron shoe across the front, two little ones behind
    prof = ((0.152, 0.0), (0.226, 0.0), (0.226, 0.046), (0.212, 0.072), (0.196, 0.090), (0.178, 0.090), (0.164, 0.072), (0.152, 0.046))
    if near:
        loops = [[(x, y*(0.93 if abs(x) > 0.28 else 1.0), 0.190 + (z - 0.190)*(0.86 if abs(x) > 0.28 else 1.0)) for z, y in prof] for x in (-0.2915, -0.276, 0.276, 0.2915)]
    else:
        loops = [[(x, y, z) for z, y in (prof[k] for k in (0, 1, 2, 4, 5, 7))] for x in (-0.2915, 0.2915)]
    out += loft(loops, EDITION, (True, True))
    for x in (-0.262, 0.262):
        out += loft([[(x + i*r, y, -0.205 + j*r) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, r in ((0.0, 0.025), (0.046, 0.015))], EDITION, (False, True))
    old = [(-0.235, 0.915), (0.235, 0.915), (0.235, 0.600), (0.190, 0.550), (0.130, 0.585), (0.060, 0.500), (-0.010, 0.545), (-0.090, 0.470), (-0.150, 0.520), (-0.235, 0.430)] if near else card(-0.235, 0.235, 0.500, 0.915)
    out += draw(Pl, old, 0.0080, NEWS2) + panel([Pl(u, v, 0.0072) for u, v in old], FRONT, NEWS3)      # most of last week's, round the back
    if near:
        out += ring(Pf, card(-0.262, 0.262, 0.2095, 0.945), 0.0, card(-0.262, 0.262, 0.2095, 0.945), -0.004, NEWS2, 0.0, 1.0)
        out += rect(Pf, -0.268, 0.254, 0.215, 0.9385, -0.0015, NEWS) + rect(Pf, -0.255, 0.2675, 0.212, 0.9310, -0.0028, PINK)
        for u0, u1, v0, v1, key in ((-0.220, 0.220, 0.885, 0.897, SPOT), (-0.200, -0.030, 0.740, 0.840, INK), (0.020, 0.190, 0.740, 0.840, INK), (-0.200, -0.080, 0.610, 0.695, INK), (-0.040, 0.130, 0.610, 0.695, INK)):
            out += rect(Pl, u0, u1, v0, v1, 0.0095, key)
        for u in (-0.13, 0.0, 0.13):
            out += cord([(u, 0.148, 0.1845), (u, 0.948, 0.1845)], 0.0038, 4, IRON) + cord([(-0.285, 0.545 + 1.5*u, 0.1845), (0.285, 0.545 + 1.5*u, 0.1845)], 0.0038, 4, IRON)
        out += cord([(-0.262, 0.420, -0.033), (0.262, 0.420, -0.033)], 0.0050, 6, IRON)
        out += emboss(plane((0, 0, 0.226), RIGHT, UP), -0.150, 0.150, 0.010, 0.036, 0.0, 0.004, 0.004, EDITION)
        for x in (-0.225, 0.225):
            out += bolt(plane((x, 0.090, 0.187), RIGHT, REAR), 0, 0, 0.0, 0.0085, 0.006, CHROME)
        for x in (-0.2735, 0.2735):
            out += block((x, 0.905, 0.184), (0.010, 0.030, 0.030), STEEL)
        for x in (-0.262, 0.262):                                                               # stays, so it cannot do the splits
            out += cord([(x, 0.088, 0.160), (x, 0.045, 0.060), (x, 0.030, -0.060), (x, 0.044, -0.196)], 0.0034, 4, STEEL)
    else:
        for y in (0.360, 0.740):
            out += cord([(-0.285, y, 0.1845), (0.285, y, 0.1845)], 0.0050, 3, IRON)
    send(a, out)


# ----------------------------------------------------------------------------
# foldedcopy. This week's front page: the usual suspect, photographed with the evidence
# ----------------------------------------------------------------------------
MILK, STAIN, GREY1, GREY2, GREY3 = (0xF0ECDF, 'matte'), (0xDFD2B2, 'matte'), (0xCBC7BB, 'matte'), (0xA3A098, 'matte'), (0x6F6E6B, 'matte')


def leaf(j, near):
    """Outline of one section, u along +X and v toward the head, trimmed by somebody with a bus to catch."""
    r = lambda k: 0.0011*((7*k + 5*j + k*k) % 5 - 2)
    if not near:
        return [(-0.1855, -0.139), (-0.1868 + 0.002*j, -0.020), (-0.1850, 0.1425), (-0.060, 0.1452 - 0.002*j), (0.070, 0.1430), (0.1860, 0.1446), (0.1855, -0.139)]
    return [(-0.1855 + r(k), -0.139 + 0.2825*k/6) for k in range(7)] + [(-0.1855 + 0.371*k/9, 0.1435 + r(k + 7)) for k in range(1, 10)] + [(0.1858 - 0.0014*(j % 2), 0.010), (0.1855, -0.139)]


def foldedcopy(a, lod):
    a.asset('foldedcopy', lod)
    near, T, U = lod == 0, plane((0, 0, 0), RIGHT, REAR), plane((0, 0, 0), RIGHT, FRONT)        # T looks up with h as height, U looks down
    tiers = (0.0008, 0.0038, 0.0069, 0.0100, 0.0130) if near else (0.0008, 0.0069, 0.0130)
    out = panel([T(u, v, 0.0008) for u, v in leaf(0, near)], DOWN, NEWS2)
    for j, (y0, y1) in enumerate(zip(tiers, tiers[1:])):
        line, last = leaf(j, near), y1 == tiers[-1]
        out += ring(T, line, y0, line, y1, (NEWS, NEWS3, NEWS2, NEWS)[j], 0.0, 1.0) + draw(T, line, y1, MILK if last else NEWS)
    prof = ((-0.139, 0.0130), (-0.1435, 0.0118), (-0.1458, 0.0069), (-0.1435, 0.0020), (-0.139, 0.0008)) if near else ((-0.139, 0.0130), (-0.1458, 0.0069), (-0.139, 0.0008))
    for (v0, h0), (v1, h1) in zip(prof, prof[1:]):                                              # the fold, nearest the reader
        out += panel([T(-0.1855, v0, h0), T(0.1855, v0, h0), T(0.1855, v1, h1), T(-0.1855, v1, h1)], (0, (h0 + h1)/2 - 0.0069, -(v0 + v1)/2 - 0.139), MILK if h0 > 0.0069 else NEWS2)
    for s in (-1, 1):
        out += panel([T(0.1855*s, v, h) for v, h in prof], (s, 0, 0), NEWS3)
    # front page. The reader's left is +X
    ink = 0.0142
    out += rect(T, -0.176, 0.176, 0.101, 0.139, ink, SPOT)
    for k, wide in enumerate((0.168, 0.150, 0.112)):
        out += rect(T, 0.176 - wide, 0.176, 0.078 - 0.018*k, 0.090 - 0.018*k, ink, INK)
    out += rect(T, -0.176, -0.008, -0.130, -0.088, ink, EDITION)
    Q = lambda pts: [(-0.092 - x/1000, 0.030 + y/1000) for x, y in pts]                         # the photograph, millimetres from its middle, x to the reader's right
    out += draw(T, Q(((-84, -60), (84, -60), (84, 60), (-84, 60))), 0.0136, GREY1)
    chip = ((50, -25), (58, -27), (68, 13), (60, 15))
    if near:
        out += rect(T, -0.176, 0.176, 0.0960, 0.0980, ink, INK) + ring(T, Q(((-84, -60), (84, -60), (84, 60), (-84, 60))), ink, Q(((-81.5, -57.5), (81.5, -57.5), (81.5, 57.5), (-81.5, 57.5))), ink, INK)
        for k in range(4):                                                                      # height chart on the wall behind him
            y = -33 + 24*k
            out += draw(T, Q(((-81.5, y), (81.5, y), (81.5, y + 1.8), (-81.5, y + 1.8))), 0.0141, GREY2)
        gull = ((-38, -57.5), (-41, -30), (-35, -8), (-27, 9), (-16, 23), (2, 31), (20, 28), (32, 17), (36, 4), (33, -7), (24, -17), (22, -35), (31, -57.5))
        out += draw(T, Q(gull), 0.0147, MILK) + draw(T, Q(((-38, -57.5), (-41, -30), (-35, -8), (-27, 9), (-24, -10), (-22, -31), (-15, -57.5))), 0.0152, GREY2)
        out += draw(T, Q(((30, 14), (50, 13), (66, 5), (70, -6), (62, -3), (34, 0))), 0.0152, GREY3) + draw(T, Q(((33, -2), (60, -5), (54, -12), (32, -9))), 0.0152, GREY2) + draw(T, Q(((46, -5), (52, -5.5), (51, -10), (46, -9.5))), 0.0157, SPOT)
        out += draw(T, Q(chip), 0.0157, (0xEDB437, 'matte')) + draw(T, Q(((55.5, -26.4), (58, -27), (68, 13), (65.5, 13.6))), 0.0160, (0xC98A1D, 'matte'))
        out += draw(T, Q(circle(15, 13, 4.6, 6)), 0.0152, INK3) + draw(T, Q(circle(16, 13.4, 2.0, 4)), 0.0157, MILK)
        for i, j, x, y in [(i, j, -76 + 7.6*i, -50 + 14*j) for i in range(5) for j in range(8)] + [(5 - i, j, 44 + 9*i, -51 + 9*j) for i in range(4) for j in range(3)]:
            d = 3.1 - 0.46*i                                                                    # halftone, coarse enough to count
            out += draw(T, Q(((x + 3.8*(j % 2) - d, y), (x + 3.8*(j % 2), y - d), (x + 3.8*(j % 2) + d, y), (x + 3.8*(j % 2), y + d))), 0.0144, GREY3)
        out += column(T, 0.124, 0.176, 0.030, '......p......', ink) + column(T, 0.066, 0.118, 0.030, '...b......-...', ink) + column(T, 0.008, 0.060, 0.030, '........e.....', ink) + column(T, -0.176, -0.060, -0.037, '...', ink)
        out += draw(T, [(-0.040, -0.122), (-0.026, -0.098), (-0.054, -0.098)], 0.0147, MILK) + draw(T, [(-0.050, -0.100), (-0.030, -0.100), (-0.026, -0.091), (-0.054, -0.091)], 0.0152, GOLD)
        out += draw(T, [(0.150, -0.036), (0.181, -0.052), (0.183, -0.098), (0.163, -0.128), (0.128, -0.133), (0.097, -0.112), (0.092, -0.076), (0.115, -0.046)], 0.0135, STAIN)      # vinegar got to it first
        # back page
        out += rect(U, 0.020, 0.172, -0.120, -0.020, -0.0003, EDITION) + rect(U, -0.172, -0.010, 0.080, 0.125, -0.0003, SPOT)
        for k in range(4):
            out += rect(U, -0.172, -0.010, -0.110 + 0.040*k, -0.092 + 0.040*k, -0.0003, INK2)
        for k in range(6):
            out += rect(U, 0.120 + 0.009*k, 0.1235 + 0.009*k + 0.002*(k % 2), 0.085, 0.122, -0.0003, INK)
    else:
        out += draw(T, Q(((-40, -58), (-34, -8), (-16, 23), (6, 31), (30, 18), (35, -4), (22, -22), (30, -58))), ink, MILK) + draw(T, Q(((30, 14), (68, 2), (34, -9))), 0.0148, GREY3) + draw(T, Q(chip), 0.0154, (0xEDB437, 'matte'))
        for u in (0.008, 0.066, 0.124):
            for v in (-0.030, -0.080, -0.130):
                out += rect(T, u, u + 0.052, v, v + 0.042, ink, GREY2)
        out += rect(U, 0.020, 0.172, -0.120, -0.020, -0.0003, EDITION) + rect(U, -0.172, -0.010, -0.110, 0.030, -0.0003, GREY2)
    send(a, out)


# ----------------------------------------------------------------------------
# vintagepress. Platform two, opposite the waiting room, shuts when the mints run out
# ----------------------------------------------------------------------------
WOOD, WOOD2, LINING, BRASS, ROPE = (0xB07F48, 'paint'), (0x84592F, 'paint'), (0xE7DABB, 'matte'), (0xC79C43, 'metal'), (0xB9925A, 'matte')
CLOTH_R, CLOTH_Y, CLOTH_R2, CLOTH_Y2 = (0xCE3326, 'matte'), (0xF5C043, 'matte'), (0x9E231C, 'matte'), (0xCB972C, 'matte')
COVERS = tuple((c, 'paint') for c in (0x2B6CA3, 0xE9B83A, 0xC8392B, 0x3F8F7A, 0xE8DFC9, 0x7A3E6C, 0xD9743A, 0x26313D))


def slab(x0, x1, y0, y1, z0, z1, key, skip='b'):
    """Box by its limits."""
    return block(((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2), (x1 - x0, y1 - y0, z1 - z0), key, skip)


def drum(c, prof, n, key, cap=True):
    """Upright turned thing standing on c. prof is (height, radius)."""
    return loft([[(c[0] + r*cos(tau*(k + 0.5)/n), c[1] + y, c[2] + r*sin(tau*(k + 0.5)/n)) for k in range(n)] for y, r in prof], key, (False, cap))


def glossy(P, u, v, w, t, h0, h1, k, near):
    """A magazine w by t leaning back from h0 at its foot to h1 at its head: cover, masthead, picture of something."""
    lie = lambda f, g, e: P(u + w*f, v + t*g, h0 + (h1 - h0)*g + e)
    quad = lambda f0, f1, g0, g1, e, key: panel([lie(f0, g0, e), lie(f1, g0, e), lie(f1, g1, e), lie(f0, g1, e)], sub(P(0, 0, 1), P(0, 0, 0)), key)
    out = quad(0.0, 1.0, 0.0, 1.0, 0.0, COVERS[k % 8])
    return out + (quad(0.08, 0.92, 0.76, 0.93, 0.0025, COVERS[(k + 4) % 8]) + quad(0.16, 0.80, 0.10, 0.66, 0.0025, COVERS[(k + 2) % 8]) if near else [])


def pile(x, z, w, d, y, sizes, seed, near):
    """Magazines stacked by somebody in a hurry. Left, right, front and top, which is all a customer sees."""
    out = []
    for k, t in enumerate(sizes):
        dx, dz, cover = 0.007*((5*k + seed) % 5 - 2), 0.007*((3*k + seed) % 4 - 1.5), COVERS[(3*k + seed) % 8]
        x0, x1, z0, z1 = x - w/2 + dx, x + w/2 + dx, z - d/2 + dz, z + d/2 + dz
        out += slab(x0, x1, y, y + t, z0, z1, (NEWS, NEWS2)[k % 2], 'bkt') + slab(x0, x1, y, y + t, z0, z1, cover, 'lrbkf')
        if near:
            out += panel([(x0, y + 0.60*t, z1 + 0.002), (x1, y + 0.60*t, z1 + 0.002), (x1, y + t, z1 + 0.002), (x0, y + t, z1 + 0.002)], FRONT, cover)
        y += t
    return out


def crisps(x, y, z, key):
    """One bag, more air than crisps."""
    p = [(x - 0.075, y + 0.022, z), (x + 0.075, y + 0.022, z), (x + 0.070, y + 0.190, z - 0.020), (x - 0.070, y + 0.190, z - 0.020)]
    out = [f for k in range(4) for f in panel([p[k], p[(k + 1) % 4], (x, y + 0.100, z + 0.036)], FRONT, key)]
    for y0, y1, e in ((0.0, 0.022, 0.0), (0.190, 0.212, -0.020)):
        out += panel([(x - 0.077, y + y0, z + e), (x + 0.077, y + y0, z + e), (x + 0.077, y + y1, z + e), (x - 0.077, y + y1, z + e)], FRONT, GOLD3)
    return out


def wheel(near):
    """The +X wheel, showman's yellow spokes in a red rim."""
    P, n = plane((1.310, 0.3925, -0.300), REAR, UP), 16 if near else 10
    big, small = circle(0, 0, 0.400, n), circle(0, 0, 0.325, n)
    out = ring(P, big, 0.0, small, 0.0, SCARLET) + ring(P, big, -0.052, big, 0.0, IRON, 0.0, 1.0)
    for k in range(8):
        c, s = cos(tau*(k + 0.5)/8), sin(tau*(k + 0.5)/8)
        if near:
            out += bar(P(0.055*c, 0.055*s, -0.020), P(0.332*c, 0.332*s, -0.025), 0.034, 0.028, GOLD, RIGHT, (False, False))
        else:
            out += draw(P, [(0.05*c + 0.018*s, 0.05*s - 0.018*c), (0.33*c + 0.018*s, 0.33*s - 0.018*c), (0.33*c - 0.018*s, 0.33*s + 0.018*c), (0.05*c - 0.018*s, 0.05*s + 0.018*c)], -0.012, GOLD)
    if not near:
        return out + draw(P, circle(0, 0, 0.075, 6), 0.012, SCARLET3)
    out += ring(P, small, 0.0, small, -0.050, SCARLET2, 0.0, -1.0) + ring(P, big, -0.052, small, -0.050, SCARLET2, -1.0) + cord([(1.190, 0.3925, -0.300), (1.262, 0.3925, -0.300)], 0.024, 6, IRON)
    return out + ring(P, circle(0, 0, 0.075, 8), -0.050, circle(0, 0, 0.068, 8), 0.018, SCARLET3, 0.0, 1.0) + ring(P, circle(0, 0, 0.068, 8), 0.018, circle(0, 0, 0.034, 8), 0.032, GOLD3, 1.0, 1.0) + draw(P, circle(0, 0, 0.034, 8), 0.032, BRASS)


def vintagepress(a, lod):
    a.asset('vintagepress', lod)
    near, cy, cz = lod == 0, 2.545, 0.085
    Po, Pk, Pr, Pl = plane((0, 0, 0.300), RIGHT, UP), plane((0, 0, -0.885), LEFT, UP), plane((1.200, 0, 0), REAR, UP), plane((-1.200, 0, 0), FRONT, UP)
    # carcass, open at the front from the counter to y 2.12
    out = rect(Pk, -1.20, 1.20, 0.16, 2.30, 0.0, SCARLET) + rect(Pr, -0.300, 0.885, 0.16, 2.30, 0.0, SCARLET) + rect(Pl, -0.885, 0.300, 0.16, 2.30, 0.0, SCARLET) + rect(Po, -1.20, 1.20, 0.16, 1.011, 0.0, SCARLET)
    out += rect(Po, -1.20, 1.20, 2.12, 2.30, 0.0, SCARLET) + rect(Po, -1.20, -1.10, 1.061, 2.12, 0.0, SCARLET) + rect(Po, 1.10, 1.20, 1.061, 2.12, 0.0, SCARLET)
    # the week's paper, rolled up and tied down where a sign might have gone
    reel = [(x, cy, cz) for x in ((-1.06, 0.60, 0.88, 1.06) if lod < 2 else (-1.06, 1.06))]
    out += cord(reel, 0.185, (12, 8, 6)[lod], lambda i, k: SPOT if i == 1 else NEWS2 if k % 4 == 1 else NEWS)
    ends = [plane((1.06*s, cy, cz), REAR if s > 0 else FRONT, UP) for s in (-1, 1)]
    if lod == 2:
        for P in ends:
            out += draw(P, circle(0, 0, 0.185, 6), 0.0, NEWS2)
        for k in range(7):
            x0, x1 = -1.32 + 2.64*k/7, -1.32 + 2.64*(k + 1)/7
            out += panel([(x0, 2.470, 0.335), (x1, 2.470, 0.335), (x1, 2.385, 0.885), (x0, 2.385, 0.885)], UP, (CLOTH_R, CLOTH_Y)[k % 2])
        out += rect(Po, -1.32, 1.32, 2.325, 2.385, 0.588, CLOTH_R) + rect(Po, -1.05, 1.05, 2.065, 2.305, 0.624, ENAMEL) + rect(Po, -1.10, 1.10, 1.061, 2.12, -0.40, LINING)
        out += slab(-1.25, 1.25, 2.30, 2.345, -0.92, 0.34, SCARLET2) + slab(-1.26, 1.26, 1.011, 1.061, 0.02, 0.585, WOOD, 'blrk') + mark(Po, 0, 0.585, 0.270, 0.0, 2)
        out += rect(Pr, -0.17, 0.76, 1.08, 2.16, 0.010, EDITION) + rect(Pl, -0.76, 0.17, 1.08, 2.16, 0.010, EDITION) + rect(Pk, -1.10, 1.10, 0.34, 2.16, 0.010, EDITION)
        for s in (-1, 1):
            out += slab(0.95*s - 0.125, 0.95*s + 0.125, 1.061, 1.56, 0.04, 0.36, COVERS[1 + s], 'bklr') + draw(plane((1.31*s, 0.3925, -0.300), REAR if s > 0 else FRONT, UP), circle(0, 0, 0.400, 8), 0.0, GOLD)
        send(a, out)
        return
    out += slab(-1.25, 1.25, 2.30, 2.345, -0.92, 0.34, SCARLET2, '' if near else 'b') + slab(-1.25, 1.25, 2.345, 2.470, 0.290, 0.335, SCARLET, '' if near else 'blr')
    for x, s in ((1.10, 1), (-1.10, -1)):
        out += panel([(x, 1.061, 0.22), (x, 1.061, 0.30), (x, 2.12, 0.30), (x, 2.12, 0.22)], (-s, 0, 0), SCARLET2) + panel([(1.16*s, 0.24, -0.845), (1.16*s, 0.24, 0.22), (1.16*s, 2.28, 0.22), (1.16*s, 2.28, -0.845)], (-s, 0, 0), LINING)
    out += panel([(-1.10, 2.12, 0.22), (1.10, 2.12, 0.22), (1.10, 2.12, 0.30), (-1.10, 2.12, 0.30)], DOWN, SCARLET2) + panel([(-1.16, 0.24, -0.845), (1.16, 0.24, -0.845), (1.16, 2.28, -0.845), (-1.16, 2.28, -0.845)], FRONT, LINING)
    out += panel([(-1.16, 2.28, -0.845), (1.16, 2.28, -0.845), (1.16, 2.28, 0.22), (-1.16, 2.28, 0.22)], DOWN, LINING) + panel([(-1.16, 0.24, -0.845), (1.16, 0.24, -0.845), (1.16, 0.24, 0.22), (-1.16, 0.24, 0.22)], UP, WOOD2)
    # local colour in cream-lined panels on every side
    board = lambda P, u0, u1, v0, v1: emboss(P, u0, u1, v0, v1, 0.0, 0.012, 0.018, ENAMEL, EDITION) if near else rect(P, u0, u1, v0, v1, 0.010, EDITION)
    out += board(Po, 0.36, 1.10, 0.28, 0.95) + board(Po, -1.10, -0.36, 0.28, 0.95) + board(Pr, -0.17, 0.76, 1.08, 2.16) + board(Pl, -0.76, 0.17, 1.08, 2.16)
    for u in (-0.76, 0.0, 0.76):
        out += board(Pk, u - 0.34, u + 0.34, 0.34, 2.16)
    out += mark(Po, 0, 0.585, 0.270, 0.0, lod) + mark(Pl, -0.295, 1.620, 0.400, 0.012, 0 if near else 2) + mark(squash(Pk, 0.6), 0, 1.700, 0.230, 0.018, 1 if near else 2)
    # +X flank: this month's glossies on a rack
    for r, y in enumerate((1.13, 1.47, 1.81)):
        for k in range(3):
            out += glossy(Pr, -0.140 + 0.300*k, y, 0.250, 0.300, 0.050, 0.022, 5*r + 3*k + 1, near)
        if near:
            out += cord([Pr(-0.165, y + 0.070, 0.058), Pr(0.755, y + 0.070, 0.058)], 0.0055, 4, BRASS)
    # counter, and a tray on it for one copy
    prof = ((0.020, 1.011), (0.560, 1.011), (0.585, 1.023), (0.585, 1.050), (0.572, 1.061), (0.020, 1.061)) if near else ((0.020, 1.011), (0.585, 1.011), (0.585, 1.061), (0.020, 1.061))
    out += loft([[(x, y, z) for z, y in prof] for x in (-1.26, 1.26)], WOOD, (True, True))
    out += emboss(plane((-0.58, 1.061, 0.335), RIGHT, REAR), -0.205, 0.205, -0.165, 0.165, 0.0, 0.010, 0.006, WOOD2)
    out += pile(0.95, 0.200, 0.25, 0.32, 1.061, (0.055, 0.042, 0.060, 0.046, 0.052, 0.040, 0.056, 0.044, 0.050, 0.047, 0.038) if near else (0.200, 0.180, 0.150), 1, near)
    out += pile(-0.95, 0.205, 0.25, 0.31, 1.061, (0.048, 0.058, 0.040, 0.054, 0.045, 0.060, 0.042, 0.050, 0.036) if near else (0.160, 0.150, 0.123), 4, near)
    # stock along the back
    for y in (1.22, 1.54, 1.86):
        out += slab(-1.14, 1.14, y - 0.028, y, -0.845, -0.600, WOOD, 'lrk' if near else 'lrkb')
    tins = ((-0.95, 1.22, 2), (-0.70, 1.22, 0), (-0.95, 1.372, 3), (0.58, 1.86, 5), (0.92, 1.86, 2))
    square = ((0.18, 1.22, 6), (0.46, 1.22, 3), (0.32, 1.335, 1))
    if near:
        for x, y, k in tins:
            out += drum((x, y, -0.725), ((0.0, 0.100), (0.118, 0.100)), 8, COVERS[k], False) + drum((x, y + 0.114, -0.725), ((0.0, 0.106), (0.036, 0.106)), 8, COVERS[(k + 2) % 8] if k % 2 else BRASS)
            out += rect(plane((x, y, -0.725), RIGHT, UP), -0.034, 0.034, 0.028, 0.092, 0.0945, ENAMEL)
        for x, y, k in square:
            out += slab(x - 0.115, x + 0.115, y, y + 0.112, -0.810, -0.630, COVERS[k], 'bk') + rect(plane((x, y, -0.630), RIGHT, UP), -0.115, 0.115, 0.082, 0.112, 0.003, COVERS[4]) + rect(plane((x, y, -0.630), RIGHT, UP), -0.060, 0.060, 0.018, 0.066, 0.003, ENAMEL)
        for x in (-0.38, 0.72):
            out += slab(x - 0.012, x + 0.012, 1.061, 2.10, -0.845, -0.590, WOOD, 'btk')
        for k, x in enumerate((-1.02, -0.84, -0.66, -0.48)):
            out += crisps(x, 1.54, -0.680, COVERS[(0, 2, 3, 6)[k]])
        for k, x in enumerate((-0.22, -0.02, 0.18, 0.38)):
            out += crisps(x, 1.86, -0.680, COVERS[(5, 1, 0, 2)[k]])
        for x, key in ((-0.10, (0x2F8F6B, 'paint')), (0.26, (0x2F6FB0, 'paint'))):              # mints
            out += slab(x - 0.130, x + 0.130, 1.54, 1.575, -0.800, -0.640, ENAMEL, 'bk') + slab(x - 0.120, x + 0.120, 1.570, 1.640, -0.800, -0.660, key, 'bk')
            for k in range(5):
                out += draw(plane((x, 1.602, -0.655), RIGHT, UP), circle(-0.100 + 0.050*k, 0.0, 0.025, 6), 0.0, ENAMEL if k % 2 else key)
        for x, key in ((-1.02, (0xD98B2B, 'paint')), (-0.82, (0xB8364A, 'paint')), (-0.62, (0x9FB84A, 'paint'))):        # jars
            out += drum((x, 1.86, -0.725), ((0.0, 0.066), (0.150, 0.066), (0.182, 0.044)), 6, key, False) + drum((x, 2.040, -0.725), ((0.0, 0.050), (0.030, 0.050)), 6, BRASS)
        out += pile(0.92, -0.730, 0.26, 0.21, 1.54, (0.058, 0.046, 0.052), 6, True)
    else:
        for x, y, k in tins + square:
            out += slab(x - 0.100, x + 0.100, y, y + 0.140, -0.820, -0.640, COVERS[k], 'bk')
        for k in range(8):
            x, y = (-1.02 + 0.18*k, 1.54) if k < 4 else (-0.22 + 0.20*(k - 4), 1.86)
            out += rect(plane((x, y, -0.670), RIGHT, UP), -0.075, 0.075, 0.0, 0.205, 0.0, COVERS[(0, 2, 3, 6, 5, 1, 0, 2)[k]])
    for k, x in enumerate((-0.92, -0.66, 0.66, 0.92)):                                          # pegged on a line across the top
        out += glossy(plane((0, 0, 0.240), RIGHT, UP), x - 0.100, 1.810, 0.200, 0.270, 0.0, 0.0, 2*k + 1, near)
        if near:
            out += panel([(x - 0.100, 1.810, 0.238), (x + 0.100, 1.810, 0.238), (x + 0.100, 2.080, 0.238), (x - 0.100, 2.080, 0.238)], REAR, COVERS[(2*k + 6) % 8])
    # striped cloth, sagging a bit, with a scalloped edge and your sign hung off the rail
    rows = ((0.335, 2.470), (0.620, 2.412), (0.885, 2.385)) if near else ((0.335, 2.470), (0.885, 2.385))
    w = 2.64/15
    for k in range(15):
        x0, x1, top, under = -1.32 + w*k, -1.32 + w*(k + 1), (CLOTH_R, CLOTH_Y)[k % 2], (CLOTH_R2, CLOTH_Y2)[k % 2]
        for (z0, y0), (z1, y1) in zip(rows, rows[1:]):
            q = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1)]
            out += panel(q, UP, top) + panel([(x, y - 0.006, z) for x, y, z in q], DOWN, under)
        drop = [(x0, 2.386), (x1, 2.386), (x1, 2.344), (x0 + 0.72*w, 2.322), (x0 + 0.28*w, 2.322), (x0, 2.344)] if near else [(x0, 2.386), (x1, 2.386), (x1, 2.326), (x0, 2.326)]
        out += panel([(x, y, 0.891) for x, y in drop], FRONT, top) + (panel([(x, y, 0.887) for x, y in drop], REAR, under) if near else [])
    for x in (-1.32, 1.32):
        cheek = [(x, 2.470, 0.335), (x, 2.412, 0.620), (x, 2.385, 0.885), (x, 2.342, 0.885), (x, 2.300, 0.335)] if near else [(x, 2.470, 0.335), (x, 2.385, 0.885), (x, 2.300, 0.335)]
        out += panel(cheek, RIGHT, CLOTH_R) + panel(cheek, LEFT, CLOTH_R)
    Ps, rim, field = plane((0, 0, 0.900), RIGHT, UP), card(-1.085, 1.085, 2.032, 2.338), card(-1.056, 1.056, 2.059, 2.311)
    out += ring(Ps, rim, 0.0, rim, 0.030, SCARLET2, 0.0, 1.0) + ring(Ps, rim, 0.030, field, 0.024, SCARLET) + rect(Ps, -1.056, 1.056, 2.059, 2.311, 0.024, ENAMEL) + rect(plane((0, 0, 0.900), LEFT, UP), -1.085, 1.085, 2.032, 2.338, 0.0, SCARLET2)
    for P in ends:
        if near:
            c0, c1 = circle(0.010, -0.006, 0.118, 12), circle(0.013, -0.004, 0.106, 12)
            out += ring(P, circle(0, 0, 0.185, 12), 0.0, c0, 0.0, NEWS2) + ring(P, c0, 0.0, c1, 0.0, INK2) + draw(P, c1, 0.0, NEWS) + draw(P, circle(0.004, 0.004, 0.040, 8), 0.002, INK2)
        else:
            out += draw(P, circle(0, 0, 0.185, 8), 0.0, NEWS2) + draw(P, circle(0, 0, 0.060, 6), 0.003, INK2)
    wheels = wheel(near)
    out += wheels + twin(wheels)
    # a step with two bundles on it, still in their string
    out += slab(0.44, 1.08, 0.0, 0.150, 0.300, 0.600, WOOD2, 'bk')
    for x, z, t, k in ((0.61, 0.440, 0.150, 0), (0.92, 0.455, 0.105, 1)):
        for j in range(3 if near else 1):
            h = t/(3 if near else 1)
            out += slab(x - 0.145 + 0.005*((j + k) % 2), x + 0.145 + 0.005*((j + k) % 2), 0.150 + h*j, 0.150 + h*(j + 1), z - 0.115, z + 0.115 - 0.004*(j % 2), (NEWS, NEWS3, NEWS2)[j], 'bk')
        if near:
            Pt, Pq = plane((x, 0.150 + t, z), RIGHT, REAR), plane((x, 0.150, z + 0.115), RIGHT, UP)
            out += rect(Pt, -0.008, 0.008, -0.118, 0.115, 0.003, ROPE) + rect(Pt, -0.150, 0.152, -0.008, 0.008, 0.004, ROPE) + rect(Pq, -0.008, 0.008, 0.0, t + 0.004, 0.003, ROPE) + rect(Pt, -0.125, 0.130, 0.060, 0.100, 0.002, SPOT)
    if near:
        out += fittings(Po, Pk, Pl, cy, cz)
    send(a, out)


def fittings(Po, Pk, Pl, cy, cz):
    """What only shows from the platform: brackets, lamps, till, string, door furniture."""
    out = []
    for x in (-1.150, -0.315, 0.315, 1.150):                                                    # counter brackets
        out += loft([[(x + e, y, z) for z, y in ((0.300, 1.011), (0.520, 1.011), (0.360, 0.900), (0.300, 0.800))] for e in (-0.018, 0.018)], SCARLET3, (True, True))
    out += slab(-0.785, -0.375, 1.061, 1.094, 0.500, 0.512, BRASS)
    out += rect(Po, 1.135, 1.165, 1.100, 2.080, 0.004, ENAMEL) + rect(Po, -1.165, -1.135, 1.100, 2.080, 0.004, ENAMEL) + rect(Po, -1.20, 1.20, 0.160, 0.225, 0.008, IRON)
    # till: brass drawer, two rows of keys, amount due
    out += loft([[(x, y, z) for z, y in ((0.030, 1.061), (0.240, 1.061), (0.240, 1.105), (0.160, 1.190), (0.050, 1.245), (0.030, 1.245))] for x in (0.330, 0.590)], IRON, (True, True))
    keys = plane((0.460, 1.1475, 0.200), RIGHT, unit((0, 0.085, -0.080)))
    for i in range(4):
        for v in (-0.026, 0.012):
            out += rect(keys, -0.105 + 0.056*i, -0.063 + 0.056*i, v, v + 0.024, 0.006, ENAMEL if (i + (v > 0)) % 3 else SPOT)
    out += rect(plane((0.460, 0, 0.240), RIGHT, UP), -0.115, 0.115, 1.068, 1.098, 0.003, BRASS) + rect(plane((0.460, 1.2175, 0.105), RIGHT, unit((0, 0.055, -0.110))), -0.085, 0.085, -0.036, 0.036, 0.003, GLOW)
    out += drum((0.120, 1.061, 0.140), ((0.0, 0.036), (0.085, 0.040)), 6, ENAMEL, False) + draw(plane((0.120, 1.134, 0.140), RIGHT, REAR), circle(0, 0, 0.0385, 6), 0.0, WOOD2)      # tea, going cold
    for k in range(5):                                                                          # lamps under the cloth
        out += drum((-0.90 + 0.45*k, 2.045, 0.350), ((0.0, 0.008), (0.024, 0.027), (0.054, 0.012)), 4, GLOW, False)
    out += cord([(-1.12, 2.106, 0.350), (1.12, 2.106, 0.350)], 0.006, 3, IRON) + cord([(-1.10, 2.082, 0.236), (1.10, 2.082, 0.236)], 0.003, 3, ROPE)
    out += cord([(-1.33, 2.374, 0.879), (1.33, 2.374, 0.879)], 0.011, 6, BRASS, (True, True))
    for x in (-1.0, 1.0):
        out += cord([(1.19*x, 2.050, 0.300), (1.19*x, 2.366, 0.872)], 0.010, 5, BRASS) + slab(0.80*x - 0.012, 0.80*x + 0.012, 2.336, 2.372, 0.874, 0.902, BRASS, 'bt')
        for z in (-0.800, 0.180):
            out += slab(1.06*x - 0.040, 1.06*x + 0.040, 0.0, 0.160, z - 0.040, z + 0.040, IRON, 'bt')
        out += slab(0.78*x - 0.040, 0.78*x + 0.040, 2.345, 2.425, cz - 0.170, cz + 0.170, WOOD2)
        out += cord([(0.43*x - 0.011, cy, cz), (0.43*x + 0.011, cy, cz)], 0.1890, 12, ROPE)
    # type running round the roll, and its loose edge lifting
    for deg in (30, 60):
        c, s = cos(deg*pi/180), sin(deg*pi/180)
        P = plane((0, cy + 0.1787*s, cz + 0.1787*c), RIGHT, (0, c, -s))
        for u0, u1 in ((-1.00, -0.62), (-0.32, 0.06), (0.14, 0.32)):
            for v in (-0.034, -0.010, 0.014):
                out += rect(P, u0, u1, v, v + 0.012, 0.0025, INK2)
    lip = [(-1.04, cy + 0.1308, cz + 0.1308), (1.04, cy + 0.1308, cz + 0.1308), (1.04, cy + 0.0933, cz + 0.1957), (-1.04, cy + 0.0933, cz + 0.1957)]
    out += panel(lip, UP, NEWS) + panel([(x, y - 0.002, z) for x, y, z in lip], DOWN, NEWS3)
    # the back door in the middle panel, vents beside it, a bar to push the whole thing home by
    for y in (0.520, 1.960):
        out += emboss(Pk, 0.300, 0.420, y, y + 0.050, 0.012, 0.022, 0.006, BRASS)
    out += bolt(Pk, -0.285, 1.180, 0.012, 0.026, 0.020, BRASS, 8) + rect(Pk, -0.300, -0.270, 1.050, 1.130, 0.016, BRASS)
    for k in range(4):
        y = 1.880 + 0.055*k
        out += rect(Pk, 0.560, 0.960, y, y + 0.032, 0.015, SHADOW) + panel([Pk(0.560, y + 0.006, 0.030), Pk(0.960, y + 0.006, 0.030), Pk(0.960, y + 0.038, 0.015), Pk(0.560, y + 0.038, 0.015)], (0, 0.4, -1), SCARLET3)
    return out + cord([Pl(-0.740, 1.030, 0.0), Pl(-0.740, 1.030, 0.130), Pl(0.140, 1.030, 0.130), Pl(0.140, 1.030, 0.0)], 0.016, 6, BRASS)


def create(a):
    for lod in (0, 1, 2):
        paperbox(a, lod)
        crier(a, lod)
    for lod in (0, 1):
        foldedcopy(a, lod)
    for lod in (0, 1, 2):
        vintagepress(a, lod)
