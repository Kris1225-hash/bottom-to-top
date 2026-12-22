from pathlib import Path
import runpy
from types import SimpleNamespace
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
"""Hard Shoulder FM · group 92 · rail. Three outfits for Jo, each a whole courier: oilcloth, chequer, prince.

Game axes, metres: +X the figure's right-hand side, +Y up, +Z the way Jo faces. Expects one module level name, people, holding the
functions of art/Models/people.py. Level 0 only. The 13 parts and pivots are the courier's, the head is people.jo_head untouched, and the
hands are where the courier's are, so anything held in them still fits.

COLOURS   three live channels each, plus skin and hair. Everything else is fixed. Default first, then two more that have been thought about
  oilcloth  coat      oilskin body, sleeves, pockets, outside of the collar, hood lining. On 'paint', so it shines like wet cloth
            accent    hood, hem binding, turned-back cuffs, edge of the storm flap, boot tabs, one mend, a stripe on each glove
            trousers  trousers, with a waxed knee
            #24435C #B8502A #3A3D3F    mackerel #3F5E58 #E0A53A #2C3136    lamp #D9A22B #2B4C63 #3B342E
  chequer   coat      jacket below the chevron, sleeves under the quilting, inside of the collar, throat tab
            accent    yoke, collar, cuffs, stripe down each leg, flashes on the shoes
            trousers  twill, waistband and pockets
            #BF3A2D #22334F #2B2E34    paddock #1F6B57 #E5D9BA #2B2E34    wet race #2F5FA8 #1B2126 #3A3D42
  prince    coat      ground of the check, sleeve heads, satin lapels, collar and pocket jets
            accent    shirt, its collar and cuffs, the overcheck, hem lining, pocket square
            trousers  trousers and turn-ups
            #35383E #EFE6D6 #3A3D43    midnight #1F2A44 #E9B8B4 #252E42    tobacco #5A4431 #EDE0C4 #4A3A2C
            Keep this coat dark. The bands of the check are fixed greys, #55595F and #8E9296, and need something to sit on

ON THE BACK   oilcloth a creel, y 0.932 to 1.238, z to -0.242      chequer a sling on the slant, y 0.97 to 1.29, z to -0.215
              prince a case of sevens, tilted 8 degrees, y 0.955 to 1.225, z to -0.216      the courier's satchel goes to z -0.226
HEMS          oilcloth 0.866, chequer 1.000, prince 0.984. Under the two short jackets the waistband, belt and back pockets are on body, and the
              shirt on torso tucks down to y 0.885 inside them, so bending does not open a gap
HANDS         chequer and prince have the courier's own, point for point. oilcloth's wool gloves are on the same centres and about a fifth bigger
SLEEVES       for the first person view: oilcloth coat on 'paint' with an accent cuff 54 mm deep, then cream wool #DDD0B4. chequer coat with cream
              quilting #EFE3C4 on the outside, a black and white checked band, accent rib. prince checked coat, accent shirt cuff 44 mm, brass link
AT NIGHT      chequer carries reflective 'mark' tape on the sling and both calves. The other two have none

Triangles by hand count: oilcloth 4555, chequer 4392, prince 4532, each with the 401 of the head.
"""
from math import cos, sin, tau, pi, sqrt, radians

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)
HIP, KNEE, ANKLE, SHOULDER, ELBOW, WRIST = 0.095, 0.095*0.97, 0.095*0.95, 0.228, 0.250, 0.262
INK, SEAM, SILVER, CREAM = (0x1D232B, 'matte'), (0x141C24, 'matte'), (0xB7C8CD, 'metal'), (0xF1E9D6, 'matte')


# ----------------------------------------------------------------------------
# tools. Cloth comes from people. Everything else returns [(polygon, finish)] and send() hands it to Blender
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


def box(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by its limits. skip leaves faces out: l r (-X +X), b t (bottom top), k f (back front)."""
    P = lambda i, j, k: ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k])
    sides = {'l': (LEFT, ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0))), 'r': (RIGHT, ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1))), 'b': (DOWN, ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1))),
             't': (UP, ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0))), 'k': (REAR, ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0))), 'f': (FRONT, ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)))}
    return [piece for name, (way, pts) in sides.items() if name not in skip for piece in panel([P(*p) for p in pts], way, key)]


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
# the rig, and what all three have in common
# ----------------------------------------------------------------------------
def joint(a, name, s=0):
    """Select one of the courier's parts on the courier's own pivot."""
    at = dict(torso=(0, 0.91, 0), thigh=(s*HIP, 0.91, 0), shin=(s*KNEE, 0.50, 0.012), shoe=(s*ANKLE, 0.13, 0), arm=(s*SHOULDER, 1.39, 0), forearm=(s*ELBOW, 1.10, 0.004))[name]
    a.part(name + {0: '', 1: 'R', -1: 'L'}[s], at)


def way(s, d):
    """Degrees round a body for the side s: 0 straight out to the side, 90 the front, -90 the back."""
    return d if s > 0 else 180 - d


def fold(a, prof, y0, d0, y1, d1, w, h, key):
    """Drag fold on a profile: four triangles rising to a soft crest."""
    A, B = people.frame(prof, y0, d0, -0.003)[0], people.frame(prof, y1, d1, -0.003)[0]
    c, _, _, n = people.frame(prof, (y0 + y1)/2, (d0 + d1)/2)
    side, root = unit(cross(n, sub(B, A))), add(c, n, -0.004)
    a.mesh([A, add(root, side, -w/2), B, add(root, side, w/2), add(c, n, h)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], *key)


def stitches(a, prof, marks, w, h, t, key):
    """Hand stitches at (y, degrees), or anything else small, flat and repeated."""
    for y, d in marks:
        people.slab(a, people.frame(prof, y, d, t), w, h, 0.0025, *key, edge=0.0008)


def neck(a):
    """The neck runs well down inside the collar so the head never reads as detached."""
    people.stack(a, [(0, 1.38, -0.008, 0.056, 0.058), (0, 1.53, 0.0, 0.047, 0.050)], 6, 'skin')


def slices(cx, rows, base):
    """A shoe upper cut across, heel to toe: eight corners each, from low on +X over the top. rows are (z, half width, top), and a fourth number where the underside is not at base."""
    return [[(cx + i*w, b + j*(top - b), z) for i, j in ((0.94, 0.0), (1.0, 0.42), (0.82, 0.80), (0.36, 1.0), (-0.36, 1.0), (-0.82, 0.80), (-1.0, 0.42), (-0.94, 0.0))] for z, w, top, b in (tuple(r) + (base,)*(4 - len(r)) for r in rows)]


def spot(cuts, z, turn, off=0.0015):
    """A place on that upper: z along it, turn round it counted in corners, lifted clear by off."""
    i = max(n for n in range(len(cuts) - 1) if n == 0 or cuts[n][0][2] <= z)
    k, t = min(int(turn), 6), (z - cuts[i][0][2])/(cuts[i + 1][0][2] - cuts[i][0][2])
    p, q = mix(cuts[i][k], cuts[i + 1][k], t), mix(cuts[i][k + 1], cuts[i + 1][k + 1], t)
    return add(mix(p, q, turn - k), unit((q[1] - p[1], p[0] - q[0], 0.0)), off)


def last(cx, rows, base, key):
    """Upper of a boot or shoe, rows as in slices."""
    loops, pick = slices(cx, rows, base), key if callable(key) else (lambda i, k: key)
    return loft(loops, lambda i, k: None if k == 7 else pick(i, k)) + panel(loops[0], REAR, pick(0, 0)) + panel(loops[-1], FRONT, pick(len(rows) - 2, 0))


def sole(cx, line, heights, keys, spring=0.012, caps=(True, True), heel=0.0):
    """Sole in layers. line is half the outline, (z, half width) heel to toe. The toe lifts by spring, the back by heel."""
    ring = [(cx + w, z) for z, w in line] + [(cx - w, z) for z, w in reversed(line)]
    lift = lambda z: spring*max(0.0, (z - 0.110)/0.080)**2 + heel*min(1.0, max(0.0, (0.030 - z)/0.070))
    return loft([[(x, y + lift(z), z) for x, z in ring] for y in heights], lambda i, k: keys[i], caps)


# ----------------------------------------------------------------------------
# oilcloth. A net loft in Mousehole: storm blue oilskin, rust hood, sea boots, and a creel somebody made properly
# ----------------------------------------------------------------------------
OILSKIN, RUST = ('coat', 'paint'), ('accent', 'paint')
WOOL, WOOL2, ROPE, HAZEL, TWINE, PAPER = (0xDDD0B4, 'matte'), (0xC3B28C, 'matte'), (0xCDB583, 'matte'), (0x9C6C3E, 'matte'), (0x2C6159, 'matte'), (0xB98B59, 'matte')
BOOT, GUM, TREAD, SALT, SAIL, FLOAT, WOOD = (0x2E4A44, 'paint'), (0xDDAE57, 'matte'), (0x3A2F22, 'matte'), (0xB4BEBD, 'matte'), (0xC8BDA2, 'matte'), (0xE8632C, 'paint'), (0x6E4727, 'paint')
OIL = ([(0, 0.872, 0.000, 0.206, 0.150, 0, 0.012), (0, 0.930, 0.000, 0.202, 0.147, 0, -0.006), (0, 1.000, 0.002, 0.194, 0.141), (0, 1.060, 0.004, 0.190, 0.138), (0, 1.130, 0.008, 0.191, 0.138), (0, 1.220, 0.011, 0.197, 0.139),
        (0, 1.320, 0.004, 0.210, 0.132), (0, 1.380, 0.000, 0.206, 0.119), (0, 1.416, -0.004, 0.190, 0.107), (0, 1.446, -0.007, 0.138, 0.092), (0, 1.462, -0.008, 0.092, 0.084)], 14)
HOOD = ([(0, 1.248, -0.150, 0.024, 0.012), (0, 1.285, -0.158, 0.062, 0.030), (0, 1.335, -0.160, 0.100, 0.043, 0, 0.03), (0, 1.390, -0.158, 0.130, 0.052, 0.006, -0.03), (0, 1.440, -0.151, 0.144, 0.055, 0.010, 0.022),
         (0, 1.484, -0.147, 0.140, 0.050, 0.014), (0, 1.502, -0.142, 0.126, 0.041, 0.014)], 12)


def sea_collar():
    """High, thick and open at the throat, blue outside and wool within. It stands clear of the jaw."""
    rows = ((0.1000, 0.0940, 1.438, 0.0), (0.1100, 0.1040, 1.484, 0.4), (0.1205, 0.1165, 1.526, 1.0), (0.1110, 0.1070, 1.539, 1.0), (0.1005, 0.0970, 1.526, 1.0), (0.0860, 0.0830, 1.464, 0.3))
    turn = [radians(116 + 308*i/14) for i in range(15)]
    at = lambda r, t: (r[0]*cos(t), r[2] - 0.013*r[3]*sin(t), -0.008 + r[1]*sin(t))
    out = []
    for j, (p, q) in enumerate(zip(rows, rows[1:])):
        for t0, t1 in zip(turn, turn[1:]):
            m = (t0 + t1)/2
            out += panel([at(p, t0), at(p, t1), at(q, t1), at(q, t0)], (cos(m)*(q[2] - p[2]), p[0] - q[0], sin(m)*(q[2] - p[2])), OILSKIN if j < 2 else WOOL)
    for t, s in ((turn[0], 1), (turn[-1], -1)):
        out += panel([at(r, t) for r in rows], (s*sin(t), 0, -s*cos(t)), OILSKIN)
    return out


def creel():
    """Flat to the back, hazel hoops standing off it, tarred net over the lot, a drawstring, and somebody's parcel inside."""
    hoop = lambda y, k=1.0: [(-0.128*k, y, -0.138), (-0.119*k, y, -0.190), (-0.063*k, y, -0.2215), (0.063*k, y, -0.2215), (0.119*k, y, -0.190), (0.128*k, y, -0.138)]
    out, bays = [], [hoop(y) for y in (0.972, 1.050, 1.128, 1.206)]
    for line in bays:
        out += cord(line, 0.0072, 4, HAZEL)
    for s in (-1, 1):
        out += box(*sorted((0.119*s, 0.137*s)), 0.958, 1.220, -0.146, -0.126, WOOD, 'f')
    for y in (0.972, 1.206):
        out += box(-0.119, 0.119, y - 0.008, y + 0.008, -0.144, -0.130, WOOD, 'lrf')
    out += panel(hoop(0.966), DOWN, WOOD) + panel(hoop(0.978), UP, WOOD)
    for p, q in zip(bays, bays[1:]):
        for j in range(5):
            out += cord([p[j], q[j + 1]], 0.0033, 3, TWINE) + cord([p[j + 1], q[j]], 0.0033, 3, TWINE)
    mouth = (0.0, 1.236, -0.184)
    for p in bays[-1]:
        out += cord([p, mouth], 0.0033, 3, TWINE)
    out += cord(hoop(1.219, 0.97), 0.0062, 4, ROPE) + box(-0.015, 0.015, 1.205, 1.231, -0.2345, -0.2150, ROPE)     # drawstring, knot, tails
    for s in (-1, 1):
        out += cord([(0.008*s, 1.212, -0.230), (0.024*s, 1.166, -0.2345), (0.020*s, 1.118, -0.2325)], (0.0058, 0.0055, 0.0072), 4, ROPE, (False, True))
    out += box(-0.090, 0.058, 0.984, 1.112, -0.205, -0.150, PAPER, 'b')                         # one for St Mary's, one still to find
    out += panel([(-0.022, 0.984, -0.2065), (-0.013, 0.984, -0.2065), (-0.013, 1.112, -0.2065), (-0.022, 1.112, -0.2065)], REAR, WOOL) + panel([(-0.090, 1.046, -0.2065), (0.058, 1.046, -0.2065), (0.058, 1.055, -0.2065), (-0.090, 1.055, -0.2065)], REAR, WOOL)
    out += panel([(-0.022, 1.1135, -0.205), (-0.013, 1.1135, -0.205), (-0.013, 1.1135, -0.150), (-0.022, 1.1135, -0.150)], UP, WOOL)
    out += loft([[(0.014 + 0.050*i - 0.016*j, 1.146 + 0.030*j + 0.016*i, z) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z in (-0.196, -0.156)], (0x8FA7AE, 'matte'), (True, True))
    float_ = [(0.932, 0.010), (0.952, 0.029), (0.984, 0.035), (1.012, 0.024), (1.024, 0.009)]
    out += loft([[(-0.157 + r*cos(tau*(k + 0.5)/7), y, -0.182 + r*sin(tau*(k + 0.5)/7)) for k in range(7)] for y, r in float_], lambda i, k: CREAM if i == 1 else FLOAT, (True, True))
    return out + cord([(-0.157, 1.020, -0.182), (-0.127, 1.050, -0.172)], 0.0045, 4, ROPE)


def oil_torso(a):
    joint(a, 'torso')
    people.cloth(a, OIL[0], OIL[1], *OILSKIN, True)                                             # the hem below closes it
    neck(a)
    people.stack(a, [(0, 0.866, 0, 0.2085, 0.1525), (0, 0.884, 0, 0.2085, 0.1525)], 14, *RUST, bottom=True)        # bound hem
    people.stack(a, [(0, 1.425, -0.006, 0.0800, 0.0780), (0, 1.470, -0.004, 0.0735, 0.0735), (0, 1.497, -0.002, 0.0690, 0.0700)], 10, *WOOL2, top=True)     # gansey
    people.cloth(a, HOOD[0], HOOD[1], *RUST, bottom=True)
    people.cloth(a, [(0, 1.502, -0.142, 0.126, 0.041, 0.014), (0, 1.462, -0.145, 0.104, 0.030, 0.008)], 12, 'coat', top=True)
    people.pad(a, HOOD, [1.292, 1.340, 1.395, 1.445, 1.480], -97, -83, 1, 0.006, *RUST)
    # front: storm flap, wooden pegs in rope loops, two deep pockets
    rows = [0.895, 1.020, 1.130, 1.250, 1.340, 1.408]
    people.pad(a, OIL, rows, 77, 103, 1, 0.005, *RUST)
    people.pad(a, OIL, rows, 79.5, 100.5, 1, 0.011, *OILSKIN)
    out = sea_collar() + creel()
    for y in (1.330, 1.195, 1.060):
        c, u, v, n = people.frame(OIL, y, 90, 0.017)
        out += cord([add(c, u, -0.029), c, add(c, u, 0.029)], (0.0045, 0.0090, 0.0045), 5, WOOD, (True, True), side=n)
        for d in (75.5, 104.5):                                                                 # over the edge of the flap and in under the peg
            people.slab(a, people.frame(OIL, y, d, 0.006), 0.073, 0.010, 0.006, *ROPE)
    for s in (1, -1):
        people.pad(a, OIL, [0.905, 1.012], way(s, 26), way(s, 62), 2, 0.009, *OILSKIN)
        people.pad(a, OIL, [0.998, 1.040], way(s, 24), way(s, 64), 2, 0.016, *OILSKIN)
        strap = [(1.285, -62), (1.365, -62), (1.425, -44), (1.447, -8), (1.436, 34), (1.385, 60), (1.300, 66), (1.205, 62), (1.115, 44), (1.050, 14), (1.010, -18)]
        line = [(0.126*s, 1.200, -0.136)] + [people.frame(OIL, y, way(s, d), 0.012)[0] for y, d in strap] + [(0.130*s, 0.972, -0.136)]      # made fast to the frame at both ends
        out += cord(line, 0.0105, 5, ROPE, (True, True))
        for y0, d0, y1, d1 in ((1.030, 18, 1.110, 34), (1.290, 20, 1.215, 40), (1.100, -16, 1.020, -38), (0.915, 4, 0.990, 18)):
            fold(a, OIL, y0, way(s, d0), y1, way(s, d1), 0.034, 0.010, OILSKIN)
    # a yoke, two mends that were not done by the same person, and where the spray has dried
    people.pad(a, OIL, [1.262, 1.271], -141.43, -38.57, 4, 0.005, *SEAM)                        # steps land on the coat's own corners
    people.pad(a, OIL, [0.900, 0.958], -66, -40, 2, 0.007, *SAIL)
    stitches(a, OIL, ((0.900, -60), (0.900, -47), (0.958, -58), (0.958, -45)), 0.005, 0.015, 0.007, INK)
    people.pad(a, OIL, [1.080, 1.125], 150, 168, 1, 0.006, *RUST)
    stitches(a, OIL, ((1.080, 154), (1.080, 164), (1.125, 154), (1.125, 164)), 0.004, 0.013, 0.006, CREAM)
    for y0, d0, y1, d1 in ((0.893, -170, 0.905, -132), (0.902, -118, 0.892, -84), (0.896, -36, 0.908, -4), (0.899, 22, 0.892, 52), (0.905, 128, 0.896, 160), (1.372, -30, 1.352, -66), (1.350, 152, 1.372, 118)):
        fold(a, OIL, y0, d0, y1, d1, 0.013, 0.0075, SALT)
    send(a, out)


def oil_leg(a, s):
    cx = s*ANKLE
    joint(a, 'thigh', s)
    thigh = ([(s*KNEE, 0.485, 0.012, 0.062, 0.066), (s*0.0925, 0.545, 0.012, 0.073, 0.078, 0.010), (s*0.0932, 0.590, 0.010, 0.070, 0.075, 0.008), (s*0.0940, 0.640, 0.008, 0.078, 0.084), (s*HIP, 0.720, 0.005, 0.081, 0.088),
              (s*0.0962, 0.810, 0.003, 0.085, 0.091), (s*HIP*1.03, 0.910, 0.000, 0.089, 0.094)], 9)
    people.cloth(a, thigh[0], 9, 'trousers')
    people.pad(a, thigh, [0.535, 0.625], way(s, 58), way(s, 122), 2, 0.007, 'trousers', 'paint')                    # waxed knee
    for y0, d0, y1, d1 in ((0.790, 118, 0.735, 74), (0.690, -64, 0.640, -104), (0.780, -58, 0.715, -100)):
        fold(a, thigh, y0, way(s, d0), y1, way(s, d1), 0.028, 0.008, ('trousers', 'matte'))
    joint(a, 'shin', s)
    people.cloth(a, [(cx, 0.330, -0.004, 0.060, 0.066), (cx, 0.378, -0.003, 0.0720, 0.0790), (s*0.0908, 0.422, 0.002, 0.0735, 0.0805, 0.008), (s*0.0915, 0.470, 0.008, 0.066, 0.071), (s*KNEE, 0.520, 0.012, 0.064, 0.068)], 9, 'trousers')
    shaft = ([(cx, 0.100, 0.002, 0.043, 0.050), (cx, 0.150, -0.006, 0.050, 0.059), (cx, 0.195, -0.008, 0.0525, 0.0610, 0.006), (cx, 0.235, -0.006, 0.0510, 0.0590, -0.006), (cx, 0.285, -0.005, 0.0600, 0.0670, 0.004), (cx, 0.340, -0.004, 0.0660, 0.0730)], 10)
    people.cloth(a, shaft[0], 10, *BOOT)
    people.cloth(a, [(cx, 0.322, -0.004, 0.0630, 0.0700), (cx, 0.316, -0.004, 0.0770, 0.0840), (cx, 0.372, -0.003, 0.0800, 0.0870), (cx, 0.381, -0.003, 0.0740, 0.0805)], 10, *WOOL)          # tops turned down
    people.slab(a, people.frame(shaft, 0.300, -90, 0.012), 0.024, 0.060, 0.006, *RUST)          # pull tab
    for y0, d0, y1, d1 in ((0.215, 60, 0.190, 110), (0.232, -70, 0.206, -120), (0.176, -62, 0.160, -112)):
        fold(a, shaft, y0, way(s, d0), y1, way(s, d1), 0.022, 0.007, BOOT)
    joint(a, 'shoe', s)
    send(a, last(cx, ((-0.098, 0.034, 0.128), (-0.072, 0.047, 0.158), (0.000, 0.050, 0.168), (0.052, 0.051, 0.142), (0.110, 0.054, 0.110), (0.160, 0.050, 0.094), (0.187, 0.032, 0.074)), 0.046, BOOT)
         + sole(cx, ((-0.108, 0.020), (-0.100, 0.043), (-0.050, 0.053), (0.040, 0.054), (0.110, 0.060), (0.165, 0.050), (0.195, 0.022)), (0.0, 0.013, 0.052), (TREAD, GUM)))


def oil_arm(a, s):
    joint(a, 'arm', s)
    upper = ([(s*ELBOW, 1.082, 0.004, 0.0520, 0.0565), (s*0.247, 1.125, 0.004, 0.0590, 0.0635, -0.008), (s*0.244, 1.160, 0.003, 0.0555, 0.0600, -0.008), (s*0.240, 1.205, 0.002, 0.0640, 0.0690), (s*0.235, 1.285, 0.000, 0.0645, 0.0695),
              (s*0.216, 1.348, -0.001, 0.0695, 0.0740), (s*0.206, 1.380, -0.002, 0.0670, 0.0715), (s*0.193, 1.418, -0.004, 0.0430, 0.0490)], 9)
    people.cloth(a, upper[0], 9, *OILSKIN, True)
    for y0, d0, y1, d1 in ((1.325, 95, 1.268, 48), (1.330, -95, 1.268, -46), (1.212, 60, 1.165, 106)):
        fold(a, upper, y0, way(s, d0), y1, way(s, d1), 0.026, 0.009, OILSKIN)
    if s < 0:
        people.pad(a, upper, [1.205, 1.262], way(s, -36), way(s, 14), 2, 0.006, *SAIL)
        stitches(a, upper, ((1.205, way(s, -26)), (1.205, way(s, 4)), (1.262, way(s, -26)), (1.262, way(s, 4))), 0.004, 0.013, 0.006, INK)
    joint(a, 'forearm', s)
    lower = ([(s*0.2615, 0.935, 0.024, 0.0520, 0.0560), (s*0.2595, 0.975, 0.019, 0.0530, 0.0580), (s*0.2560, 1.030, 0.013, 0.0525, 0.0575), (s*0.2525, 1.075, 0.008, 0.0555, 0.0605), (s*ELBOW, 1.112, 0.004, 0.0545, 0.0590)], 9)
    people.cloth(a, lower[0], 9, *OILSKIN)
    people.cloth(a, [(s*0.2616, 0.927, 0.025, 0.0400, 0.0440), (s*0.2618, 0.918, 0.025, 0.0600, 0.0640), (s*0.2600, 0.966, 0.020, 0.0620, 0.0660), (s*0.2598, 0.972, 0.020, 0.0535, 0.0575)], 9, *RUST)      # turned back
    fold(a, lower, 1.070, way(s, 50), 1.022, way(s, 102), 0.024, 0.007, OILSKIN)
    # hand-knitted, too big, warm
    people.cloth(a, [(s*WRIST, 0.866, 0.030, 0.0360, 0.0400), (s*WRIST, 0.884, 0.029, 0.0415, 0.0455, 0, 0.05), (s*0.2617, 0.928, 0.026, 0.0425, 0.0465, 0, 0.05)], 10, *WOOL2, bottom=True)
    people.stack(a, [(s*(WRIST - 0.006), 0.699, 0.046, 0.0265, 0.0310), (s*(WRIST + 0.002), 0.742, 0.058, 0.0335, 0.0440), (s*(WRIST + 0.003), 0.806, 0.046, 0.0375, 0.0460), (s*WRIST, 0.874, 0.030, 0.0325, 0.0365)], 7, *WOOL, bottom=True)
    people.stack(a, [(s*(WRIST + 0.003), 0.822, 0.0425, 0.0380, 0.0455), (s*(WRIST + 0.002), 0.842, 0.0375, 0.0372, 0.0435)], 7, 'accent')         # one stripe, the wool ran out
    a.beam((s*(WRIST - 0.010), 0.838, 0.066), (s*(WRIST - 0.024), 0.784, 0.098), 0.035, *WOOL, depth=0.033)
    a.beam((s*(WRIST - 0.024), 0.787, 0.098), (s*(WRIST - 0.026), 0.748, 0.103), 0.030, *WOOL, depth=0.028)


def oilcloth(a):
    a.asset('oilcloth', 0)
    people.stack(a, [(0, 0.79, 0, 0.152, 0.110), (0, 0.90, 0, 0.168, 0.120), (0, 0.99, 0, 0.158, 0.114)], 10, 'trousers', bottom=True)
    oil_torso(a)
    people.jo_head(a)
    for s in (-1, 1):
        oil_leg(a, s)
        oil_arm(a, s)


# ----------------------------------------------------------------------------
# chequer. Garage 14, a wet Sunday in 1988: cropped jacket, quilted sleeves, and a parcel bungeed to the bag
# ----------------------------------------------------------------------------
QUILT, YELLOW, YELLOW2, NAVY, CONE, WHITE, GLINT = (0xEFE3C4, 'matte'), (0xF0B62C, 'paint'), (0xC98F1C, 'paint'), (0x1F2F4D, 'matte'), (0xE2592B, 'matte'), (0xF4F1E8, 'matte'), (0xC4C9C2, 'mark')
JKT = ([(0, 1.000, 0.003, 0.1690, 0.1230), (0, 1.042, 0.005, 0.1730, 0.1260), (0, 1.086, 0.007, 0.1910, 0.1370), (0, 1.150, 0.010, 0.2000, 0.1410), (0, 1.230, 0.012, 0.2060, 0.1420), (0, 1.320, 0.005, 0.2170, 0.1340),
        (0, 1.378, 0.000, 0.2150, 0.1190), (0, 1.414, -0.004, 0.1980, 0.1060), (0, 1.444, -0.007, 0.1400, 0.0910), (0, 1.460, -0.008, 0.0880, 0.0800)], 14)
YOKE = (6, 6, 5, 4, 5, 6, 6, 6, 6, 5, 4, 5, 6, 6)          # ring where the second colour starts, corner by corner. Corners 3 and 10 are the middle front and back


def corners(prof):
    rings, n = prof
    return [[(r[0] + r[3]*cos(tau*(k + 0.5)/n), r[1], r[2] + r[4]*sin(tau*(k + 0.5)/n)) for k in range(n)] for r in rings]


def shell(prof, key, ends=(False, False)):
    """A profile as loose faces. key(row, column) is a finish, or (below, above, rising) to cut that facet corner to corner."""
    loops, out = corners(prof), []
    n = prof[1]
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = middle(p + q)
        for k in range(n):
            j, tone = (k + 1) % n, key(i, k)
            if tone is None:
                continue
            off = sub(middle([p[k], p[j], q[j], q[k]]), c)
            if len(tone) == 2:
                out += panel([p[k], p[j], q[j], q[k]], off, tone)
            elif tone[2]:
                out += panel([p[k], p[j], q[j]], off, tone[0]) + panel([p[k], q[j], q[k]], off, tone[1])
            else:
                out += panel([p[k], p[j], q[k]], off, tone[0]) + panel([p[j], q[j], q[k]], off, tone[1])
    return out + (panel(loops[0], DOWN, ends[0]) if ends[0] else []) + (panel(loops[-1], UP, ends[1]) if ends[1] else [])


def checks(prof, i, across, up, tones):
    """Chequerboard worked straight into row i of a profile."""
    loops, n, out = corners(prof), prof[1], []
    p, q = loops[i], loops[i + 1]
    c = middle(p + q)
    for k in range(n):
        j = (k + 1) % n
        at = lambda u, v: mix(mix(p[k], p[j], u), mix(q[k], q[j], u), v)
        for f in range(across):
            for g in range(up):
                quad = [at(f/across, g/up), at((f + 1)/across, g/up), at((f + 1)/across, (g + 1)/up), at(f/across, (g + 1)/up)]
                out += panel(quad, sub(middle(quad), c), tones[(k*across + f + g) % 2])
    return out


def quilt(prof, ys, s, degs, swell, key):
    """Padding stitched across in rolls. Its long edges run into the sleeve, so it needs no sides."""
    rows = [r for y0, y1 in zip(ys, ys[1:]) for r in ((y0, 0.0015), ((y0 + y1)/2, swell))] + [(ys[-1], 0.0015)]
    grid = [[people.frame(prof, y, way(s, d), -0.004 if i in (0, len(degs) - 1) else off)[0] for i, d in enumerate(degs)] for y, off in rows]
    out = []
    for r, (p, q) in enumerate(zip(grid, grid[1:])):
        for i in range(len(degs) - 1):
            out += panel([p[i], p[i + 1], q[i + 1], q[i]], people.frame(prof, (rows[r][0] + rows[r + 1][0])/2, way(s, (degs[i] + degs[i + 1])/2))[3], key)
    return out


def badge(fr, r, edge, key, art):
    """Sewn patch. edge and art are drawn in units of r, x to the right as you look at it."""
    c, u, v, m = fr
    P = lambda x, y, h: add(add(add(c, u, x*r), v, y*r), m, h)
    out = panel([P(x, y, 0.0045) for x, y in edge], m, key)
    for (x0, y0), (x1, y1) in zip(edge, edge[1:] + edge[:1]):
        out += panel([P(x0, y0, -0.010), P(x1, y1, -0.010), P(x1, y1, 0.0045), P(x0, y0, 0.0045)], sub(P((x0 + x1)/2, (y0 + y1)/2, 0), c), key)
    for j, (pts, tone) in enumerate(art):
        out += panel([P(x, y, 0.0060 + 0.0007*j) for x, y in pts], m, tone)
    return out


def rounded(n):
    return [(cos(tau*(k + 0.5)/n), sin(tau*(k + 0.5)/n)) for k in range(n)]


def sling():
    """A wedge on the slant, narrow end to the right shoulder, with the delivery held on by elastic."""
    o, v, u = (-0.012, 1.135, -0.117), unit((0.60, 0.80, 0.0)), unit((0.80, -0.60, 0.0))
    P = lambda i, j, d: add(add(add(o, u, i), v, j), REAR, d)
    ring = lambda j, w, d, c=0.018: [P(w, j, 0.008), P(w, j, d - c), P(w - c, j, d), P(c - w, j, d), P(-w, j, d - c), P(-w, j, 0.008), P(c - w, j, 0.0), P(w - c, j, 0.0)]
    size = ((-0.156, 0.048, 0.030), (-0.140, 0.078, 0.054), (-0.060, 0.092, 0.070), (0.034, 0.083, 0.068), (0.112, 0.058, 0.054), (0.168, 0.032, 0.032))
    out = loft([ring(*t) for t in size], lambda i, k: None if k in (5, 6, 7) and 0 < i < 4 else INK if i < 2 else YELLOW2 if k in (0, 4) else YELLOW, (True, True))
    out += cord([P(w - 0.004, j, d - 0.010) for j, w, d in size[1:]], 0.0042, 3, SILVER) + cord([P(size[4][1] - 0.004, 0.112, 0.046), P(size[4][1] + 0.012, 0.092, 0.050)], (0.003, 0.006), 4, CONE, (False, True))
    for j in (0.076, 0.092):                                                                     # reflective, for the chase camera at night
        w, d = 0.083 - 0.025*(j - 0.034)/0.078, 0.068 - 0.014*(j - 0.034)/0.078
        w2, d2 = w - 0.0026, d - 0.0015
        edge, edge2 = [P(w, j, d - 0.017), P(w - 0.017, j, d + 0.0025), P(0.017 - w, j, d + 0.0025), P(-w, j, d - 0.017)], [P(w2, j + 0.008, d2 - 0.017), P(w2 - 0.017, j + 0.008, d2 + 0.0025), P(0.017 - w2, j + 0.008, d2 + 0.0025), P(-w2, j + 0.008, d2 - 0.017)]
        for k in range(3):
            out += panel([edge[k], edge[k + 1], edge2[k + 1], edge2[k]], add(REAR, u, (1 - k)*0.5), GLINT)
    out += loft([[P(i*0.056, -0.040 + j*0.044, d) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for d in (0.060, 0.094)], (0xB98B59, 'matte'), (False, True))
    out += panel([P(0.030, -0.054, 0.0952), P(0.052, -0.054, 0.0952), P(0.052, -0.026, 0.0952), P(0.030, -0.026, 0.0952)], REAR, WHITE)      # somebody's address
    for s in (-1, 1):                                                                            # elastic, bent over the parcel's edges and hooked into the bag
        out += cord([P(-0.078*s, -0.106, 0.0425), P(-0.0575*s, -0.0815, 0.0955), P(0.0575*s, 0.0015, 0.0955), P(0.079*s, 0.026, 0.049)], 0.0038, 4, CONE)
    return out + cord([P(0.030, -0.152, 0.018), P(0.024, -0.178, 0.022), P(-0.024, -0.178, 0.022), P(-0.030, -0.152, 0.018)], 0.0060, 4, INK)


SLING = [(1.250, -66), (1.320, -63), (1.390, -58), (1.432, -38), (1.447, 0), (1.432, 38), (1.390, 60), (1.320, 78), (1.240, 100), (1.170, 125), (1.110, 150), (1.078, 180), (1.055, 208), (1.030, 232)]


def race_torso(a):
    joint(a, 'torso')
    red, blue = ('coat', 'matte'), ('accent', 'matte')

    def tone(i, k):
        h0, h1 = YOKE[k], YOKE[(k + 1) % 14]
        if i == 0:
            return None
        return blue if max(h0, h1) <= i else red if min(h0, h1) > i else (red, blue, h0 < h1)
    out = shell(JKT, tone, (red, blue)) + checks(JKT, 0, 3, 2, (INK, WHITE)) + sling()
    grid = corners(JKT)
    for k in range(14):                                                                         # piping along the join
        out += cord([grid[YOKE[k]][k], grid[YOKE[(k + 1) % 14]][(k + 1) % 14]], 0.0045, 3, QUILT)
    neck(a)
    people.stack(a, [(0, 0.885, 0.000, 0.1490, 0.1050), (0, 0.985, 0.002, 0.1535, 0.1095), (0, 1.030, 0.004, 0.1550, 0.1110)], 12, *WHITE, bottom=True)          # clean T-shirt, tucked in
    people.stack(a, [(0, 1.440, -0.008, 0.0910, 0.0860), (0, 1.492, -0.006, 0.0845, 0.0825)], 12, 'accent')
    people.stack(a, [(0, 1.492, -0.006, 0.0845, 0.0825), (0, 1.502, -0.006, 0.0785, 0.0765), (0, 1.494, -0.006, 0.0720, 0.0700)], 12, *QUILT)
    people.stack(a, [(0, 1.494, -0.006, 0.0720, 0.0700), (0, 1.466, -0.007, 0.0660, 0.0640)], 12, 'coat')
    rows = [1.046, 1.088, 1.150, 1.230, 1.320, 1.408]
    people.pad(a, JKT, rows, 82, 98, 1, 0.006, *QUILT)
    people.pad(a, JKT, rows, 87, 93, 1, 0.010, *SILVER)
    people.slab(a, people.frame(JKT, 1.392, 91, 0.010), 0.012, 0.030, 0.006, *CONE)
    people.slab(a, people.frame(([(0, 1.440, -0.008, 0.0910, 0.0860), (0, 1.492, -0.006, 0.0845, 0.0825)], 12), 1.468, 90, 0.002), 0.056, 0.020, 0.005, 'coat')      # throat tab and popper
    people.slab(a, people.frame(([(0, 1.440, -0.008, 0.0910, 0.0860), (0, 1.492, -0.006, 0.0845, 0.0825)], 12), 1.468, 80, 0.007), 0.011, 0.011, 0.004, *SILVER)
    for s in (1, -1):
        people.pad(a, JKT, [1.108, 1.120], way(s, 38.57), way(s, 64.29), 1, 0.006, *QUILT)
        for y0, d0, y1, d1 in ((1.180, 20, 1.110, 38), (1.300, 16, 1.235, 34), (1.170, -14, 1.095, -34)):
            fold(a, JKT, y0, way(s, d0), y1, way(s, d1), 0.030, 0.010, red)
    # club badges: the Flying Cones, the Dead Battery, and a scrutineer's mark on the back of the neck
    out += badge(people.frame(JKT, 1.262, 55, 0.004), 0.033, rounded(10), WHITE, (((( -0.95, 0.42), (-0.34, 0.02), (-0.24, 0.40)), NAVY), (((0.95, 0.42), (0.34, 0.02), (0.24, 0.40)), NAVY), (((-0.56, -0.62), (0.56, -0.62), (0.56, -0.44), (-0.56, -0.44)), CONE),
                 (((-0.36, -0.44), (0.36, -0.44), (0.11, 0.62), (-0.11, 0.62)), CONE), (((-0.255, -0.10), (0.255, -0.10), (0.185, 0.18), (-0.185, 0.18)), WHITE)))
    out += badge(people.frame(JKT, 1.264, 128, 0.004), 0.030, [(-0.85, 0.85), (0.85, 0.85), (0.85, -0.15), (0.0, -1.0), (-0.85, -0.15)], YELLOW, ((((0.18, 0.66), (-0.48, -0.06), (-0.06, -0.06), (-0.22, -0.68), (0.48, 0.12), (0.06, 0.12)), INK),))
    wedge = lambda t: [(0.0, 0.0)] + [(0.90*cos(t + pi/2*k/3), 0.90*sin(t + pi/2*k/3)) for k in range(4)]
    out += badge(people.frame(JKT, 1.352, -90, 0.004), 0.034, rounded(12), YELLOW, ((wedge(0.0), INK), (wedge(pi), INK)))
    line, keys = [], [m for p, q in zip(SLING, SLING[1:]) for m in (p, mix(p, q, 0.5))] + [SLING[-1]]
    for y, d in keys:
        p, _, _, n = people.frame(JKT, y, d, 0.016)
        line.append((p, n))
    fr = people.ribbon(a, line, 0.044, 0.022, 0x24282E)
    people.slab(a, fr[18], 0.032, 0.050, 0.007, *SILVER, 0.004)
    people.slab(a, fr[14], 0.074, 0.050, 0.020, *YELLOW, 0.006)                                 # stopwatch pocket
    send(a, out)


def race_leg(a, s):
    cx, twill = s*ANKLE, ('trousers', 'matte')
    joint(a, 'thigh', s)
    thigh = ([(s*KNEE, 0.485, 0.012, 0.0560, 0.0600), (s*0.0925, 0.560, 0.012, 0.0630, 0.0680), (s*0.0938, 0.640, 0.009, 0.0690, 0.0750), (s*HIP, 0.720, 0.006, 0.0755, 0.0820), (s*0.0962, 0.810, 0.003, 0.0815, 0.0880), (s*HIP*1.03, 0.910, 0.000, 0.0880, 0.0930)], 10)
    people.stack(a, thigh[0], 10, *twill)
    people.pad(a, thigh, [0.500, 0.620, 0.740, 0.870], way(s, -8), way(s, 8), 1, 0.005, 'accent')
    for y0, d0, y1, d1 in ((0.560, 92, 0.625, 64), (0.560, 88, 0.625, 116), (0.790, -62, 0.725, -104)):         # knee darts, one crease behind
        fold(a, thigh, y0, way(s, d0), y1, way(s, d1), 0.024, 0.007, twill)
    joint(a, 'shin', s)
    shin = ([(cx, 0.150, -0.004, 0.0480, 0.0540), (cx, 0.178, -0.006, 0.0490, 0.0555), (cx, 0.240, -0.007, 0.0500, 0.0570), (cx, 0.330, -0.007, 0.0560, 0.0630), (s*0.0908, 0.420, 0.001, 0.0580, 0.0645), (s*0.0916, 0.470, 0.008, 0.0610, 0.0660), (s*KNEE, 0.520, 0.012, 0.0620, 0.0660)], 10)
    people.stack(a, shin[0], 10, *twill, bottom=True)
    people.stack(a, [(cx, 0.100, 0.000, 0.0390, 0.0440), (cx, 0.165, -0.004, 0.0410, 0.0460)], 8, *WHITE)       # sock
    people.pad(a, shin, [0.200, 0.300, 0.400, 0.500], way(s, -8), way(s, 8), 1, 0.005, 'accent')
    people.pad(a, shin, [0.300, 0.318], way(s, -126), way(s, -54), 2, 0.006, *GLINT)
    for y0, d0, y1, d1 in ((0.455, -60, 0.405, -110), (0.235, 62, 0.200, 108)):
        fold(a, shin, y0, way(s, d0), y1, way(s, d1), 0.022, 0.007, twill)
    joint(a, 'shoe', s)
    rows = ((-0.106, 0.026, 0.084), (-0.092, 0.040, 0.120), (-0.050, 0.0435, 0.140), (0.020, 0.0445, 0.136), (0.070, 0.0470, 0.113), (0.125, 0.0485, 0.085), (0.168, 0.0410, 0.066), (0.190, 0.0240, 0.050))
    out, cuts = last(cx, rows, 0.022, WHITE), slices(cx, rows, 0.022)
    out += sole(cx, ((-0.112, 0.016), (-0.104, 0.034), (-0.060, 0.046), (0.030, 0.047), (0.100, 0.052), (0.155, 0.045), (0.196, 0.018)), (0.0, 0.008, 0.027), (INK, QUILT))
    out += last(cx, ((-0.114, 0.029, 0.074), (-0.097, 0.0435, 0.108), (-0.050, 0.0465, 0.086)), 0.025, YELLOW)          # heel you can find in the dark
    for y in (0.044, 0.062):
        out += box(cx - 0.024, cx + 0.024, y, y + 0.007, -0.1165, -0.1080, INK, 'f')
    out += box(cx - 0.013, cx + 0.013, 0.094, 0.150, -0.1040, -0.0925, CONE)                     # pull tab
    for t in (0, 7):                                                                            # two flashes a side, laid flat on the upper
        for z in (-0.016, 0.016):
            rungs = [[spot(cuts, z + lean + w, abs(t - turn)) for w in (0.0, 0.011)] for turn, lean in ((0.25, 0.026), (1.0, 0.012), (1.9, -0.006))]
            for p, q in zip(rungs, rungs[1:]):
                out += panel([p[0], p[1], q[1], q[0]], (1 if t == 0 else -1, 0.2, 0.0), ('accent', 'matte'))
    for y, z in ((0.1285, 0.036), (0.1160, 0.064), (0.1020, 0.092)):
        out += box(cx - 0.019, cx + 0.019, y - 0.004, y + 0.005, z - 0.006, z + 0.006, INK, 'b')
    send(a, out)


def race_arm(a, s):
    joint(a, 'arm', s)
    upper = ([(s*ELBOW, 1.082, 0.004, 0.0490, 0.0535), (s*0.247, 1.130, 0.004, 0.0540, 0.0585), (s*0.244, 1.175, 0.003, 0.0530, 0.0580), (s*0.240, 1.225, 0.002, 0.0580, 0.0630), (s*0.236, 1.290, 0.000, 0.0610, 0.0665), (s*0.217, 1.350, -0.001, 0.0700, 0.0740),
              (s*0.207, 1.384, -0.002, 0.0690, 0.0730), (s*0.194, 1.420, -0.004, 0.0440, 0.0500)], 10)
    people.stack(a, upper[0], 10, 'coat', top=True)
    send(a, quilt(upper, [1.118, 1.162, 1.206, 1.250, 1.294, 1.338], s, (-84, -54, -18, 18, 54, 84), 0.013, QUILT))
    joint(a, 'forearm', s)
    lower = ([(s*0.2615, 0.918, 0.026, 0.0420, 0.0465), (s*0.2590, 0.965, 0.020, 0.0480, 0.0530), (s*0.2560, 1.030, 0.013, 0.0490, 0.0540), (s*0.2525, 1.075, 0.008, 0.0515, 0.0565), (s*ELBOW, 1.112, 0.004, 0.0515, 0.0560)], 10)
    people.stack(a, lower[0], 10, 'coat')
    send(a, quilt(lower, [0.940, 0.980, 1.020, 1.060], s, (-84, -54, -18, 18, 54, 84), 0.011, QUILT)
         + checks(([(s*0.2622, 0.868, 0.030, 0.0360, 0.0400), (s*0.2614, 0.904, 0.027, 0.0410, 0.0455)], 10), 0, 2, 2, (INK, WHITE)))
    people.stack(a, [(s*0.2614, 0.904, 0.027, 0.0410, 0.0455), (s*0.2614, 0.920, 0.026, 0.0440, 0.0485)], 10, 'accent')
    people.stack(a, [(s*WRIST, 0.856, 0.030, 0.0330, 0.0370), (s*0.2622, 0.868, 0.030, 0.0360, 0.0400)], 10, 'accent', bottom=True)
    hand(a, s)


def hand(a, s):
    """Jo's own hands, point for point as the courier has them."""
    wx = WRIST
    people.stack(a, [(s*(wx - 0.006), 0.705, 0.046, 0.022, 0.025), (s*(wx + 0.002), 0.745, 0.058, 0.027, 0.036), (s*(wx + 0.003), 0.805, 0.046, 0.030, 0.038), (s*wx, 0.868, 0.030, 0.026, 0.030)], 6, 'skin', bottom=True)
    a.beam((s*(wx - 0.010), 0.835, 0.066), (s*(wx - 0.022), 0.785, 0.094), 0.026, 'skin', 'matte', depth=0.024)
    a.beam((s*(wx - 0.022), 0.787, 0.094), (s*(wx - 0.024), 0.750, 0.098), 0.022, 'skin', 'matte', depth=0.020)


def waist(a, belt, buckle, rows=((0.790, 0.150, 0.108), (0.900, 0.166, 0.118), (0.955, 0.1615, 0.1150), (0.986, 0.1580, 0.1130))):
    """High waistband on the hips part, belted, with what the back of a pair of trousers has. A cropped jacket shows all of it."""
    hips = ([(0, y, 0.0, rx, rz) for y, rx, rz in rows], 12)
    people.stack(a, hips[0], 12, 'trousers', top=True, bottom=True)
    people.stack(a, [(0, 0.950, 0, 0.1640, 0.1170), (0, 0.953, 0, 0.1670, 0.1200), (0, 0.980, 0, 0.1645, 0.1175), (0, 0.983, 0, 0.1600, 0.1140)], 12, *belt)
    people.slab(a, people.frame(hips, 0.9665, 90, 0.007), 0.046, 0.038, 0.007, *buckle, 0.004)
    for d in (45, 135, -45, -90, -135):
        people.slab(a, people.frame(hips, 0.9665, d, 0.006), 0.012, 0.046, 0.004, 'trousers')
    for d0, d1 in ((-120, -98), (-82, -60)):
        people.pad(a, hips, [0.835, 0.915], d0, d1, 1, 0.008, 'trousers')
        people.pad(a, hips, [0.909, 0.916], d0 - 1, d1 + 1, 1, 0.011, *SEAM)


def chequer(a):
    a.asset('chequer', 0)
    waist(a, INK, SILVER)
    race_torso(a)
    people.jo_head(a)
    for s in (-1, 1):
        race_leg(a, s)
        race_arm(a, s)


# ----------------------------------------------------------------------------
# prince. Saturday at the Slipway: glen check cut short, a carnation, two-tone shoes, and a box of sevens in case the band stops
# ----------------------------------------------------------------------------
CLOTH, SATIN, SHIRTING, BAND, MEET = ('coat', 'matte'), ('coat', 'paint'), ('accent', 'matte'), (0x55595F, 'matte'), (0x8E9296, 'matte')
OXBLOOD, SPAT, LEATHER, LEATHER2, BRASS, PETAL, PETAL2, STEM = (0x8A1E2C, 'paint'), (0xF0E7D2, 'paint'), (0x9A5427, 'paint'), (0x5E2F15, 'paint'), (0xC9A24A, 'metal'), (0xF3C531, 'matte'), (0xFFDF6B, 'matte'), (0x3F6B3A, 'matte')
SLEEVES = tuple((c, 'matte') for c in (0xE8DFC9, 0x2F8F8A, 0xD9562F, 0x29487A, 0xF0B62C, 0x7A3E6C, 0xC9C2B0))
SUIT = ([(0, 0.984, 0.002, 0.1760, 0.1280), (0, 1.046, 0.004, 0.1655, 0.1185), (0, 1.108, 0.006, 0.1720, 0.1240), (0, 1.170, 0.009, 0.1830, 0.1310), (0, 1.232, 0.011, 0.1940, 0.1350), (0, 1.294, 0.007, 0.2065, 0.1340),
         (0, 1.356, 0.002, 0.2145, 0.1245), (0, 1.410, -0.004, 0.2080, 0.1085), (0, 1.444, -0.007, 0.1500, 0.0920), (0, 1.460, -0.008, 0.0900, 0.0800)], 16)
SHIRT = ([(0, 0.885, 0.000, 0.1500, 0.1060), (0, 0.985, 0.002, 0.1535, 0.1095), (0, 1.046, 0.004, 0.1550, 0.1110), (0, 1.170, 0.009, 0.1660, 0.1215), (0, 1.294, 0.007, 0.1840, 0.1235), (0, 1.370, 0.001, 0.1800, 0.1110),
          (0, 1.415, -0.004, 0.1500, 0.0960), (0, 1.447, -0.007, 0.0940, 0.0840)], 12)


def plaid(prof, rows, cut=lambda i, k: False, cross=True):
    """Glen check woven into a profile: field, band down, band across, and the paler square where they meet."""
    loops, n, out = corners(prof), prof[1], []
    for i in rows:
        p, q = loops[i], loops[i + 1]
        c = middle(p + q)
        for k in range(n):
            if cut(i, k):
                continue
            j = (k + 1) % n
            at = lambda u, v: mix(mix(p[k], p[j], u), mix(q[k], q[j], u), v)
            patch = lambda u0, u1, v0, v1, tone: panel([at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1)], sub(at((u0 + u1)/2, (v0 + v1)/2), c), tone)
            out += patch(0.42, 1, 0.42, 1, CLOTH) + patch(0.42, 1, 0, 0.42, BAND)
            out += patch(0, 0.42, 0.42, 1, BAND) + patch(0, 0.42, 0, 0.42, MEET) if cross else patch(0, 0.42, 0, 1, BAND)
    return out


def jacket():
    """Open to one button, cut away below it. Facet 3 is the middle front, 11 the middle back."""
    loops = corners(SUIT)
    gone = lambda i, k: (i >= 4 and k in (2, 3, 4)) or (k == 3 and i in (0, 2, 3))
    out = plaid(SUIT, range(7), gone) + shell(SUIT, lambda i, k: CLOTH if i > 6 and k not in (2, 3, 4) else None)
    m2, m1 = mix(loops[2][3], loops[2][4], 0.5), mix(loops[1][3], loops[1][4], 0.5)
    for tri in ((loops[4][2], loops[4][3], loops[5][2]), (loops[4][4], loops[4][5], loops[5][5]), (loops[2][3], m2, loops[3][3]), (m2, loops[2][4], loops[3][4]), (loops[1][3], m1, loops[0][3]), (m1, loops[1][4], loops[0][4])):
        out += panel(list(tri), FRONT, CLOTH)
    for i in range(7):                                                                          # overcheck in the shirt's colour, every other field
        for k in range(1, 16, 2):
            if not gone(i, k):
                p, q = loops[i], loops[i + 1]
                away = unit((p[k][0] + p[(k + 1) % 16][0], 0.0, p[k][2] + p[(k + 1) % 16][2]))
                quad = [mix(r[k], r[(k + 1) % 16], u) for r, u in ((p, 0.67), (p, 0.75), (q, 0.75), (q, 0.67))]
                out += panel([add(v, away, 0.0022) for v in quad], away, SHIRTING)
    for k in range(16):                                                                         # lined hem, except where the fronts part
        if k == 3:
            continue
        j = (k + 1) % 16
        inner = [(0.86*v[0], v[1] + 0.006, 0.86*v[2]) for v in (loops[0][k], loops[0][j])]
        out += panel([loops[0][k], loops[0][j], inner[1], inner[0]], DOWN, SHIRTING)
    p, q = loops[0], loops[1]
    return out + panel([add(v, REAR, 0.002) for v in (mix(p[11], p[12], 0.40), mix(p[11], p[12], 0.60), mix(q[11], q[12], 0.50))], REAR, SEAM)       # vent


def lapels():
    """Peaked, satin faced, with an edge you could cut a record on. A facing runs back to the shirt, so the front is never hollow from the side."""
    # inner edge (y, degrees), outer edge (y, degrees), thickness. The top tucks under the collar, the peak rises out of its notch, the bottom meets at the button
    out, rows = [], ((1.452, 56.5, 1.452, 38, 0.002), (1.430, 56.5, 1.430, 42, 0.010), (1.410, 56.5, 1.394, 46, 0.010), (1.372, 56.5, 1.404, 32, 0.010),
                     (1.343, 57.5, 1.340, 36, 0.010), (1.275, 63, 1.268, 44, 0.010), (1.192, 77, 1.190, 61, 0.010), (1.112, 90, 1.112, 83, 0.004))
    for s in (1, -1):
        P = lambda y, d, off, on=SUIT: people.frame(on, y, way(s, d), off)[0]
        for (y0, a0, t0, b0, h0), (y1, a1, t1, b1, h1) in zip(rows, rows[1:]):
            p, q, r, o = P(y0, a0, h0), P(t0, b0, h0), P(t1, b1, h1), P(y1, a1, h1)
            look = people.frame(SUIT, (y0 + y1 + t0 + t1)/4, way(s, (a0 + a1 + b0 + b1)/4))[3]
            for part in ((p, q, o), (q, r, o)) if t1 > t0 else ((p, q, r, o),):                  # the notch only splits one way
                out += panel(part, look, SATIN)
            out += panel([q, P(t0, b0, -0.002), P(t1, b1, -0.002), r], UP if t1 > t0 else sub(q, p), SATIN)
            out += panel([p, o, P(y1, a1, -0.003, SHIRT), P(y0, a0, -0.003, SHIRT)], (-s, 0.4, 0.6), CLOTH)
    turn = [radians(126 + 288*i/12) for i in range(13)]
    rings = ((0.0900, 0.0870, 1.455), (0.1080, 0.1030, 1.452), (0.0880, 0.0850, 1.494))         # collar, lying over the back of the neck
    at = lambda r, t: (r[0]*cos(t), r[2], -0.007 + r[1]*sin(t))
    for p, q, up in ((rings[0], rings[1], -1.0), (rings[1], rings[2], 0.6)):
        for t0, t1 in zip(turn, turn[1:]):
            out += panel([at(p, t0), at(p, t1), at(q, t1), at(q, t0)], (cos((t0 + t1)/2), up, sin((t0 + t1)/2)), SATIN)
    for t, s in ((turn[0], 1), (turn[-1], -1)):
        out += panel([at(r, t) for r in rings], (s*sin(t), 0.0, -s*cos(t)), SATIN)
    return out


def carnation(fr):
    c, u, v, m = fr
    P = lambda r, t, h: add(add(add(c, u, r*cos(t)), v, r*sin(t)), m, h)
    out = []
    for n, r0, r1, h0, h1, top, tone in ((14, 0.0285, 0.0205, 0.004, 0.012, 0.015, PETAL), (12, 0.0200, 0.0135, 0.013, 0.019, 0.017, PETAL2)):
        edge = [P(r1 if k % 2 else r0, tau*k/n + r0*20, h1 if k % 2 else h0) for k in range(n)]
        for k in range(n):
            out += panel([edge[k], edge[(k + 1) % n], P(0.0, 0.0, top)], m, tone if (k//2) % 3 else (PETAL2 if tone == PETAL else PETAL))
    return out + panel([P(0.020, -1.2, 0.002), P(0.046, -1.75, 0.003), P(0.020, -1.95, 0.002)], m, STEM) + panel([P(0.018, -0.6, 0.003), P(0.040, -0.75, 0.007), P(0.020, -1.15, 0.003)], m, STEM)


TILT = 0.14


def crate(i, j, d):
    """A place on the record case, which hangs eight degrees off level: along it, up it, and out from the back."""
    return (0.004 + i*cos(TILT) + j*sin(TILT), 1.078 - i*sin(TILT) + j*cos(TILT), -0.119 - d)


def sevens():
    """Case for forty singles, tooled by hand, strapped down but never quite shut."""
    P, v = crate, (sin(TILT), cos(TILT), 0.0)
    ring = lambda w, j, d, c=0.012: [P(w, j, 0.006), P(w, j, d - c), P(w - c, j, d), P(c - w, j, d), P(-w, j, d - c), P(-w, j, 0.006), P(c - w, j, 0.0), P(w - c, j, 0.0)]
    out = loft([ring(0.101, -0.103, 0.081), ring(0.108, -0.094, 0.088), ring(0.108, 0.084, 0.088)], lambda i, k: None if k == 6 else LEATHER, (True, False))
    out += loft([ring(0.1105, 0.076, 0.0905), ring(0.1105, 0.092, 0.0905)], lambda i, k: None if k == 6 else LEATHER2)
    lip, well = ring(0.1105, 0.092, 0.0905), ring(0.099, 0.0915, 0.079)
    for k in range(8):
        out += panel([lip[k], lip[(k + 1) % 8], well[(k + 1) % 8], well[k]], v, LEATHER2)
    out += panel(ring(0.099, 0.074, 0.079), v, SEAM)
    for k, key in enumerate(SLEEVES):                                                           # seven of them, filed by who danced
        d, high = 0.0085 + 0.0098*k, 0.104 + 0.006*((3*k) % 4)
        out += loft([[P(i*0.088, j, d + e*0.0040) for i, e in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for j in (0.072, high)], key, (False, True))
    for k in range(5):                                                                          # one put back in a hurry
        for s, d in ((1, 0.0420), (-1, 0.0438)):
            rim = [P(-0.046 + 0.040*cos(pi*m/5), 0.096 + 0.038*sin(pi*m/5), d) for m in (k, k + 1)]
            out += panel(rim + [P(-0.046, 0.096, d)], (0, 0, s), INK)
    # tooling: a border, a record with its label, a fan in each corner
    face = lambda pts, h, key: panel([P(i, j, 0.088 + h) for i, j in pts], REAR, key)
    big, small = ((-0.090, -0.082), (0.090, -0.082), (0.090, 0.066), (-0.090, 0.066)), ((-0.084, -0.076), (0.084, -0.076), (0.084, 0.060), (-0.084, 0.060))
    for k in range(4):
        out += face((big[k], big[(k + 1) % 4], small[(k + 1) % 4], small[k]), 0.0016, LEATHER2)
    disc = lambda r, n: [(r*cos(tau*(k + 0.5)/n), -0.008 + r*sin(tau*(k + 0.5)/n)) for k in range(n)]
    a0, a1 = disc(0.058, 14), disc(0.050, 14)
    for k in range(14):
        out += face((a0[k], a0[(k + 1) % 14], a1[(k + 1) % 14], a1[k]), 0.0016, LEATHER2)
    out += face(disc(0.034, 10), 0.0016, LEATHER2) + face(disc(0.015, 8), 0.0030, BRASS)
    for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        x, y = 0.078*i, -0.008 + 0.062*j
        out += face(((x, y), (x - 0.026*i, y), (x - 0.010*i, y - 0.010*j), (x, y - 0.026*j)), 0.0016, LEATHER2)
        if j < 0:
            out += loft([[P(0.112*i - e*i*w, -0.106 + f*w, d) for e, f in ((0, 0), (1, 0), (1, 1), (0, 1))] for d, w in ((0.066, 0.022), (0.0915, 0.022))], BRASS, (False, True))
    for j0, j1, d0, d1, key in ((0.030, 0.130, 0.0890, 0.0935, LEATHER2), (0.123, 0.130, 0.0040, 0.0935, LEATHER2)):                # closing strap, up the back and over
        out += loft([[P(i*0.012, j, d) for i, j in ((-1, j0), (1, j0), (1, j1), (-1, j1))] for d in (d0, d1)], key, (True, True))
    return out + loft([[P(i*0.017, j, d) for i, j in ((-1, 0.040), (1, 0.040), (1, 0.066), (-1, 0.066))] for d in (0.0930, 0.0965)], BRASS, (False, True))


CARRY = [(1.170, -122), (1.250, -120), (1.320, -120), (1.390, -122), (1.432, -142), (1.447, -180), (1.432, -218), (1.390, -240), (1.320, -258), (1.240, -280), (1.170, -305), (1.110, -330), (1.075, -360), (1.050, -388), (1.010, -408)]


def ball_torso(a):
    joint(a, 'torso')
    neck(a)
    out = jacket() + lapels() + sevens() + shell(SHIRT, lambda i, k: SHIRTING if i < 2 or k < 5 else None, (SHIRTING, SHIRTING))
    # shirt collar over a slim tie, everything pressed
    people.stack(a, [(0, 1.440, -0.008, 0.0850, 0.0820), (0, 1.490, -0.006, 0.0790, 0.0775), (0, 1.497, -0.006, 0.0735, 0.0720), (0, 1.462, -0.007, 0.0660, 0.0645)], 12, 'accent')
    for s in (1, -1):
        leaf = [(0.006*s, 1.489, 0.0755), (0.060*s, 1.488, 0.0440), (0.070*s, 1.446, 0.0640), (0.036*s, 1.416, 0.0985)]
        out += panel(leaf, (0.4*s, 0.3, 1.0), SHIRTING)
    people.pad(a, SHIRT, [1.060, 1.120, 1.200, 1.294, 1.370, 1.438], 86, 94, 1, 0.006, *OXBLOOD)
    people.slab(a, ((0.0, 1.452, 0.0785), RIGHT, (0.0, 0.966, -0.259), (0.0, 0.259, 0.966)), 0.026, 0.030, 0.014, *OXBLOOD, 0.004)          # knot, up between the points
    people.slab(a, people.frame(SUIT, 1.098, 90, 0.002), 0.016, 0.016, 0.006, *INK, 0.004)
    out += carnation(people.frame(SUIT, 1.345, way(-1, 43), 0.012))
    fr = people.frame(SUIT, 1.226, way(-1, 40), 0.003)                                          # pocket square, two points
    people.slab(a, fr, 0.046, 0.009, 0.004, *SATIN)
    for x in (-0.010, 0.009):
        out += panel([add(add(add(fr[0], fr[1], x + i), fr[2], j), fr[3], 0.0025) for i, j in ((-0.010, 0.002), (0.010, 0.002), (0.002, 0.024 + x))], fr[3], SHIRTING)
    for s in (1, -1):
        people.pad(a, SUIT, [1.026, 1.050], way(s, 26), way(s, 56), 2, 0.007, *SATIN)            # jetted pockets, stitched shut to keep the line
    # strap, from one end of the case, over the left shoulder, round to the other end, with a brass keeper on each
    hold = [(crate(k*0.1125, j, 0.022), (k*cos(TILT), -k*sin(TILT), 0.0)) for k, j in ((-1, 0.050), (1, -0.062))]
    line, keys = hold[:1], [k for p, q in zip(CARRY, CARRY[1:]) for k in (p, mix(p, q, 0.5))] + [CARRY[-1]]
    for y, d in keys:
        p, _, _, n = people.frame(SUIT, y, d, 0.018)
        line.append((p, n))
    fr = people.ribbon(a, line + hold[1:], 0.028, 0.018, LEATHER[0])
    people.slab(a, fr[19], 0.030, 0.038, 0.006, *BRASS, 0.004)
    for (p, n), k in zip(hold, (-1, 1)):
        people.slab(a, (add(p, n, -0.0045), (0.0, 0.0, -k), (sin(TILT), cos(TILT), 0.0), n), 0.030, 0.034, 0.0085, *BRASS, 0.004)
    send(a, out)


def ball_leg(a, s):
    cx = s*ANKLE
    joint(a, 'thigh', s)
    # ten sides puts a corner at the very front and back, which is where the iron went
    thigh = ([(s*KNEE, 0.485, 0.012, 0.0610, 0.0720), (s*0.0925, 0.580, 0.011, 0.0655, 0.0780), (s*0.0940, 0.680, 0.008, 0.0720, 0.0845), (s*HIP, 0.790, 0.004, 0.0795, 0.0900), (s*HIP*1.03, 0.910, 0.000, 0.0885, 0.0945)], 10)
    people.stack(a, thigh[0], 10, 'trousers')
    for d in (62, 38):
        fold(a, thigh, 0.905, way(s, d), 0.790, way(s, d + 8), 0.018, 0.008, ('trousers', 'matte'))
    joint(a, 'shin', s)
    people.stack(a, [(cx, 0.160, -0.002, 0.0620, 0.0760), (cx, 0.250, -0.004, 0.0605, 0.0735), (s*0.0906, 0.360, 0.000, 0.0605, 0.0730), (s*KNEE, 0.520, 0.012, 0.0625, 0.0735)], 10, 'trousers')
    people.stack(a, [(cx, 0.158, -0.002, 0.0420, 0.0500), (cx, 0.150, -0.002, 0.0665, 0.0805), (cx, 0.190, -0.003, 0.0672, 0.0815), (cx, 0.194, -0.003, 0.0600, 0.0735)], 10, 'trousers')       # turn-ups
    people.stack(a, [(cx, 0.098, 0.000, 0.0390, 0.0440), (cx, 0.166, -0.002, 0.0425, 0.0505)], 10, *PETAL)     # socks to match the flower
    joint(a, 'shoe', s)
    rows = ((-0.104, 0.024, 0.080, 0.025), (-0.090, 0.037, 0.112, 0.025), (-0.046, 0.0405, 0.134, 0.024), (0.016, 0.0415, 0.130, 0.012), (0.062, 0.0440, 0.106, 0.009), (0.112, 0.0465, 0.080, 0.009), (0.160, 0.0360, 0.060, 0.013), (0.196, 0.0140, 0.040, 0.022))
    out, cuts = last(cx, rows, 0.010, lambda i, k: OXBLOOD if i in (0, 1, 5, 6) else SPAT), slices(cx, rows, 0.010)
    out += sole(cx, ((-0.109, 0.016), (-0.100, 0.034), (-0.052, 0.043), (0.020, 0.040), (0.105, 0.050), (0.160, 0.040), (0.201, 0.013)), (0.0, 0.010), (LEATHER2,), heel=0.016)
    out += loft([[(cx + i*w, y, z0 if j < 0 else z1) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w, z0, z1 in ((0.0, 0.034, -0.103, -0.050), (0.017, 0.038, -0.107, -0.046))], INK, (True, False))
    for edge, reach in ((0.112, -0.010), (-0.046, 0.010)):                                      # pinked where the colours meet, two teeth to a facet
        for t in range(14):
            tooth = [spot(cuts, edge, t/2, 0.001), spot(cuts, edge, (t + 1)/2, 0.001), spot(cuts, edge + reach, t/2 + 0.25, 0.001)]
            m = middle(tooth)
            out += panel(tooth, (m[0] - cx, m[1] - 0.040, 0.0), OXBLOOD)
    for y, z in ((0.1210, 0.030), (0.1110, 0.052), (0.1005, 0.074)):
        out += box(cx - 0.020, cx + 0.020, y - 0.004, y + 0.005, z - 0.005, z + 0.005, OXBLOOD, 'b')
    send(a, out)


def ball_arm(a, s):
    joint(a, 'arm', s)
    upper = ([(s*ELBOW, 1.082, 0.004, 0.0475, 0.0520), (s*0.2465, 1.146, 0.004, 0.0515, 0.0565), (s*0.2420, 1.210, 0.002, 0.0555, 0.0605), (s*0.2370, 1.274, 0.000, 0.0585, 0.0640), (s*0.2215, 1.337, -0.001, 0.0680, 0.0725),
              (s*0.2085, 1.390, -0.002, 0.0690, 0.0715), (s*0.1940, 1.422, -0.004, 0.0430, 0.0490)], 8)
    send(a, plaid(upper, range(4), cross=False) + shell(upper, lambda i, k: CLOTH if i > 3 else None, (None, CLOTH)))
    joint(a, 'forearm', s)
    lower = ([(s*0.2612, 0.906, 0.027, 0.0405, 0.0450), (s*0.2590, 0.972, 0.020, 0.0445, 0.0495), (s*0.2550, 1.040, 0.011, 0.0475, 0.0525), (s*ELBOW, 1.112, 0.004, 0.0500, 0.0545)], 8)
    send(a, plaid(lower, range(3), cross=False))
    people.stack(a, [(s*0.2614, 0.911, 0.027, 0.0300, 0.0340), (s*0.2612, 0.906, 0.027, 0.0405, 0.0450)], 8, 'coat')
    people.stack(a, [(s*WRIST, 0.862, 0.030, 0.0345, 0.0385), (s*0.2614, 0.912, 0.027, 0.0370, 0.0412)], 8, 'accent', bottom=True)       # half an inch of cuff
    people.slab(a, people.frame(([(s*WRIST, 0.862, 0.030, 0.0345, 0.0385), (s*0.2614, 0.912, 0.027, 0.0370, 0.0412)], 8), 0.884, way(s, 0), 0.001), 0.013, 0.013, 0.006, *BRASS, 0.004)
    for y in (0.926, 0.946):
        people.slab(a, people.frame(lower, y, way(s, -45), 0.001), 0.011, 0.011, 0.005, *INK, 0.003)
    hand(a, s)


def prince(a):
    a.asset('prince', 0)
    waist(a, OXBLOOD, BRASS)
    ball_torso(a)
    people.jo_head(a)
    for s in (-1, 1):
        ball_leg(a, s)
        ball_arm(a, s)


def create(a):
    oilcloth(a)
    chequer(a)
    prince(a)
