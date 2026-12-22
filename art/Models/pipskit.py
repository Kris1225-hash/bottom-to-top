"""Hard Shoulder FM · group 98, second half · pipskit. A ladder, a camera, a radio and the town of Wick.

Metres, +Y up. Needs nothing at module level but math. No lettering anywhere. Levels 0 and 1 have the same parts, except that the radio's two inner
aerial sections are level 0 only.

LADDER       origin on the ground between the feet, climbed from +Z. Top step, upper face, y 1.500, 0.37 across, z -0.111 to 0.093. Treads at 0.25 to 1.25.
  parts      steps and prop both turn on the hinge pin (0, 1.455, -0.075), along X. bridlefront (0, 0.620, 0.257). bridleback (0, 0.620, -0.3017)
  folding    swing prop 30.8 degrees so its feet come forward under the steps. It ends up parallel behind them with 28 mm to spare at the treads.
             The bridle is a rope each side in two halves meeting at a ring, open position (0, 0.585, -0.0225), 0.2815 from either pivot. As the
             pivots close to a distance d, put the ring sqrt(0.2815^2 - d^2/4) below the midpoint and aim each half at it. d is 0.559 open, 0.099 shut
  short foot front, +X side. Its end is bare wood at (0.234, 0.017, 0.425), 17 mm off the floor. The others stand in rubber at y 0. Weight on that side
             rocks the ladder 2.3 degrees about the line from (-0.235, 0, 0.430) to (0.222, 0, -0.470) and lifts the back -X foot 16 mm. Tap

PORTRAITKIT  origin on the ground under the lens, looking down +Z. Lens centre (0, 1.100), front of the barrel z 0.0965
  parts      stand (0, 0, 0). head tilts and pans at (0, 0.975, -0.016). light (0, 1.0475, 0.052). flash (0, 1.1735, 0.043). print (0, 1.0225, 0.038)
             light, flash and print ride with head. Tripod feet reach 0.385 from the mast, one leg straight ahead
  print      starts inside with 1 mm showing between the rollers, picture side up, wide border first. Slide it along +Z: 0.092 leaves it held by its tail,
             0.112 is out. The picture is a flat 79 mm square, and there is a dark back. Cable release hangs at her left, pan handle at her right

SCHOOLRADIO  origin on the back where the clip touches the belt, +Z away from her, +Y up. Hang it on RADIO CLIP in pips.py. Case 0.074 by 0.118, z 0.008 to 0.037
  parts      body. dial turns about Z at (0.0095, -0.0265, 0.037). aerial, aerial2 and aerial3 share a pivot (0.027, 0.060, 0.025) and are pushed in:
             slide aerial2 up 0.080 and aerial3 up 0.150 and the tip is at y 0.317

WICKFLAT     origin on the ground under the middle, y 0.60 to 1.40, x +-0.95
  parts      board (0, 0.600, 0). legL (-0.620, 0.600, 0) and legR (0.620, 0.600, 0), whole legs with their own forks and skids, toes towards +Z. Drop them
             0.07 and they are off. They never touch, so they can run
  faces      WICK on z +0.0165, lines run +X to -X. The station on z -0.0165, lines run -X to +X. Both centred on y 1.000 and flat at both levels. Nothing at
             all inside x +-0.76, y 0.725 to 1.275. Black border on one, ivory keyline on the other, with a tuning scale along the bottom margin,
             y 0.670 to 0.712, and its red needle at x 0.20. Weather and what is left of old posters keep to the margins too

Triangles by hand count, near and mid: ladder 1808 276, portraitkit 3163 420, schoolradio 766 72, wickflat 1084 154.
"""
from math import cos, sin, tau, pi, sqrt, radians


# ----------------------------------------------------------------------------
# tools. A key is a colour or (colour, material)
# ----------------------------------------------------------------------------
def add(p, q, k=1.0):
    return (p[0] + k*q[0], p[1] + k*q[1], p[2] + k*q[2])


def sub(p, q):
    return add(p, q, -1.0)


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def unit(p):
    d = sqrt(dot(p, p))
    return (p[0]/d, p[1]/d, p[2]/d)


def mix(p, q, t):
    return tuple(x + (y - x)*t for x, y in zip(p, q))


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
            n = add(n, cross(sub(p, pts[0]), sub(q, pts[0])))
        groups.setdefault(full(own or key), []).append(pts if dot(n, sub(centre(pts), c)) >= 0 else pts[::-1])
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
        d = unit(sub(line[min(i + 1, m - 1)], line[max(i - 1, 0)]))
        e = e or ((0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0))
        e = unit(add(e, d, -dot(e, d)))
        f = cross(d, e)
        loops.append([add(add(p, e, radii[i]*cos(tau*(k + 0.5)/n)), f, flat*radii[i]*sin(tau*(k + 0.5)/n)) for k in range(n)])
    skin(a, loops, key, ends, pick)


def turned(a, o, axis, rows, n, key, ends=(True, True), pick=None):
    """A thing off a lathe: rows are (distance along axis from o, radius). It can double back on itself."""
    axis = unit(axis)
    e = unit(cross(axis, (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (0.0, 0.0, 1.0)))
    f = cross(axis, e)
    skin(a, [[add(add(add(o, axis, t), e, r*cos(tau*(k + 0.5)/n)), f, r*sin(tau*(k + 0.5)/n)) for k in range(n)] for t, r in rows], key, ends, pick)


def skin(a, loops, key, ends=(False, False), pick=None, inward=False):
    """Faces between closed loops, each looking away from the middle of its own pair (or towards it)."""
    n, faces = len(loops[0]), []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            quad = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            m = centre(quad)
            faces.append((quad, add(m, sub(m, c)) if inward else c, pick(i, k) if pick else None))
    if ends[0]:
        faces.append((loops[0], centre(loops[1]), pick(0, 0) if pick else None))
    if ends[1]:
        faces.append((loops[-1], centre(loops[-2]), pick(len(loops) - 2, 0) if pick else None))
    solid(a, faces, key)


def cut(w, h, ch):
    """Rectangle w by h with its corners taken off, as eight points."""
    x, y = w/2, h/2
    return [(x, -y + ch), (x, y - ch), (x - ch, y), (-x + ch, y), (-x, y - ch), (-x, -y + ch), (-x + ch, -y), (x - ch, -y)]


def soft(w, h, r):
    """Rectangle w by h with rounded corners, as twelve points."""
    x, y, q = w/2, h/2, 0.30*r
    return [(x, -y + r), (x, y - r), (x - q, y - q), (x - r, y), (-x + r, y), (-x + q, y - q), (-x, y - r), (-x, -y + r), (-x + q, -y + q), (-x + r, -y), (x - r, -y), (x - q, -y + q)]


def post(a, line, w, d, key, ch=0.004, ends=(True, True), pick=None):
    """Sawn timber through a line of points, every section level, w across by d deep. ch 0 leaves it square."""
    shape = cut(w, d, ch) if ch else [(w/2, -d/2), (w/2, d/2), (-w/2, d/2), (-w/2, -d/2)]
    skin(a, [[(x + u, y, z + v) for u, v in shape] for x, y, z in line], key, ends, pick)


def rail(a, p, q, h, t, key, ch=0.003, up=(0, 1, 0), pick=None):
    """Batten from p to q, h tall along up and t thick."""
    d = unit(sub(q, p))
    v = unit(add(up, d, -dot(up, d)))
    u = cross(d, v)
    shape = cut(t, h, ch) if ch else [(t/2, -h/2), (t/2, h/2), (-t/2, h/2), (-t/2, -h/2)]
    skin(a, [[add(add(o, u, x), v, y) for x, y in shape] for o in (p, q)], key, (True, True), pick)


def flat(a, pts, away, key):
    solid(a, [(pts, away, None)], key)


# ----------------------------------------------------------------------------
# ladder. Three good feet
# ----------------------------------------------------------------------------
ASH, ASH2, ASH3, DIP, ZINC, ZINC2, ZINC3, STUD, TREADED, HEMP, HEMP2, TAPE = 0xBE935C, 0xA97E4B, 0xD0A870, 0xA8382C, (0xA3ADB0, 'metal'), (0x8A9598, 'metal'), (0xBAC4C6, 'metal'), (0x6F7A7D, 'metal'), (0x1F2427, 'rubber'), 0xC8B182, 0xA8905F, 0x272C31
PIN = (0.0, 1.4550, -0.0750)                                                                    # both halves turn on this
STEPS = (0.25, 0.50, 0.75, 1.00, 1.25)


def lean(y):
    """Middle of the climbing side at height y, as (half width, z)."""
    return 0.2350 - 0.0429*y, 0.4300 - 0.2792*y


def back(y):
    """The same for the prop."""
    return 0.2220 - 0.0495*y, -0.4700 + 0.2715*y


def bolt(a, c, n, r, t, key=STUD, sides=6):
    turned(a, c, n, ((-0.003, r), (t, r*0.88)), sides, key, (False, True))


def ladder(a, lod):
    a.asset('ladder', lod)
    grain = lambda i, k: DIP if i == 0 else ASH3 if k in (1, 5) else ASH2 if k in (0, 4) else ASH
    a.part('steps', PIN)
    for s in (1, -1):
        foot = 0.0170 if s > 0 else 0.0120                                                      # the +X front foot has lost its rubber. The other three have not
        line = [(s*lean(y)[0], y, lean(y)[1]) for y in (foot, 0.110, 1.468)]
        if lod:
            post(a, [line[0], line[2]], 0.026, 0.066, ASH, 0)
        else:
            post(a, line, 0.026, 0.066, ASH, 0.004, pick=grain)
        if s < 0:
            post(a, [(s*0.2350, 0.0, 0.4300), (s*0.2337, 0.031, 0.4213)], 0.036, 0.078, TREADED, 0 if lod else 0.006)
    for j, y in enumerate(STEPS):
        w, z = lean(y)
        w -= 0.013
        lip = ((0.046, -0.030), (0.046, -0.004), (0.042, 0.0), (-0.042, 0.0), (-0.046, -0.004), (-0.046, -0.024))
        if lod:
            a.box((0, y - 0.012, z), (2*w, 0.024, 0.092), *(ZINC if j % 2 else ZINC2))
            continue
        solid(a, [([(w, y + v0, z + u0), (-w, y + v0, z + u0), (-w, y + v1, z + u1), (w, y + v1, z + u1)], (0, y - 0.02, z), ZINC3 if i in (1, 3) else ZINC2 if i in (0, 4) else ZINC) for i, ((u0, v0), (u1, v1)) in enumerate(zip(lip, lip[1:]))], ZINC)      # folded steel
        for u in (-0.026, 0.0, 0.026):                                                          # three ribs to stand on, worn bright in the middle
            for x0, x1, key in ((-w + 0.020, -0.050, ZINC2), (-0.050, 0.050, ZINC3), (0.050, w - 0.020, ZINC2)):
                solid(a, [([(x0, y, z + u - 0.0045), (x1, y, z + u - 0.0045), (x1, y + 0.0030, z + u), (x0, y + 0.0030, z + u)], (0, y - 0.01, z + u), None), ([(x0, y, z + u + 0.0045), (x1, y, z + u + 0.0045), (x1, y + 0.0030, z + u), (x0, y + 0.0030, z + u)], (0, y - 0.01, z + u), None)], key)
        for s in (1, -1):
            flat(a, [(s*(w - 0.0010), y - 0.004, z - 0.034), (s*(w - 0.0010), y - 0.004, z + 0.034), (s*(w - 0.0010), y - 0.046, z + 0.006)], (0, y, z), ZINC2)
            bolt(a, (s*(w + 0.026), y - 0.016, z + 0.0045), (s, 0, 0), 0.0085, 0.0050)
    # the top: two boards and a steel nose, upper face y 1.500 exactly
    for z, d in ((-0.0610, 0.1000), (0.0440, 0.0980)):
        if lod:
            a.box((0, 1.4860, z), (0.372, 0.028, d), ASH3)
        else:
            rail(a, (-0.186, 1.4860, z), (0.186, 1.4860, z), 0.028, d, ASH, 0.004, pick=lambda i, k: ASH3 if k in (1, 2, 3) else ASH)
    if lod == 0:
        for z in (-0.0610, 0.0440):
            flat(a, [(-0.150, 1.5006, z - 0.030), (0.150, 1.5006, z - 0.030), (0.150, 1.5006, z + 0.030), (-0.150, 1.5006, z + 0.030)], (0, 1.4, z), 0x3A4045)                                                       # grit tape
        solid(a, [([(-0.188, 1.5004, 0.0860), (0.188, 1.5004, 0.0860), (0.188, 1.5004, 0.0945), (-0.188, 1.5004, 0.0945)], (0, 1.4, 0.05), None), ([(-0.188, 1.5004, 0.0945), (0.188, 1.5004, 0.0945), (0.188, 1.4700, 0.0945), (-0.188, 1.4700, 0.0945)], (0, 1.48, 0.0), None)], ZINC3)
        for x in (-0.150, 0.150):
            bolt(a, (x, 1.4850, 0.0945), (0, 0, 1), 0.0070, 0.0040)
            rail(a, (x, 1.4640, -0.1060), (x, 1.4640, 0.0850), 0.018, 0.034, ASH2)
        for y in (0.236, 0.986):                                                               # tie rods
            w, z = lean(y)
            turned(a, (-w, y - 0.050, z), (1, 0, 0), ((0.0, 0.0050), (2*w, 0.0050)), 6, ZINC2)
        for y0, y1, x in ((0.842, 0.902, -1),):                                                 # somebody has been here with gaffer tape
            post(a, [(x*lean(y)[0], y, lean(y)[1]) for y in (y0, y1)], 0.0290, 0.0690, TAPE, 0.004)
        for x, y, w, h, key in ((1, 0.330, 0.010, 0.036, 0xE9E3D2), (1, 0.372, 0.006, 0.010, 0xE9E3D2), (1, 0.640, 0.012, 0.022, 0x2E5F78), (1, 0.612, 0.004, 0.016, 0x2E5F78), (-1, 0.560, 0.011, 0.026, 0xD8A33A), (-1, 1.120, 0.013, 0.030, 0xE9E3D2), (1, 1.070, 0.008, 0.044, 0xC5392C), (-1, 0.200, 0.009, 0.020, 0x2E5F78)):
            c, z = lean(y)
            flat(a, [(x*c - w/2, y - h/2, z + 0.0349 + 0.2792*h/2), (x*c + w/2, y - h/2, z + 0.0349 + 0.2792*h/2), (x*c + w/2, y + h/2, z + 0.0349 - 0.2792*h/2), (x*c - w/2, y + h/2, z + 0.0349 - 0.2792*h/2)], (x*c, y, z), key)       # every backdrop she ever painted
    for s in (1, -1):                                                                          # hinge
        if lod:
            a.box((s*0.1700, 1.4550, -0.0420), (0.008, 0.050, 0.110), *ZINC2)
            continue
        flat(a, [(s*0.1885, 1.476, -0.095), (s*0.1885, 1.430, -0.095), (s*0.1885, 1.392, 0.034), (s*0.1885, 1.468, 0.046)], (0, 1.45, 0), ZINC2)
        flat(a, [(s*0.1840, 1.476, -0.095), (s*0.1840, 1.430, -0.095), (s*0.1840, 1.392, 0.034), (s*0.1840, 1.468, 0.046)], (s*0.3, 1.45, 0), ZINC2)
        turned(a, (s*0.1420, 1.4550, -0.0750), (s, 0, 0), ((0.0, 0.0085), (0.0465, 0.0085), (0.0470, 0.0140), (0.0530, 0.0125)), 9, STUD)
        for y, z in ((1.4180, 0.0180), (1.4500, 0.0260)):
            bolt(a, (s*0.1885, y, z), (s, 0, 0), 0.0070, 0.0040)
    # the prop, which holds everything up and gets no credit
    a.part('prop', PIN)
    for s in (1, -1):
        line = [(s*back(y)[0], y, back(y)[1]) for y in (0.012, 0.110, 1.470)]
        if lod:
            post(a, [line[0], line[2]], 0.022, 0.048, ASH2, 0)
        else:
            post(a, line, 0.022, 0.048, ASH2, 0.004, pick=lambda i, k: DIP if i == 0 else ASH if k in (1, 5) else ASH2)
        post(a, [(s*0.2220, 0.0, -0.4700), (s*0.2205, 0.029, -0.4621)], 0.031, 0.060, TREADED, 0 if lod else 0.005)
    for y in (0.340, 0.920):
        w, z = back(y)
        if lod:
            a.box((0, y, z - 0.026), (2*w + 0.022, 0.046, 0.016), ASH)
        else:
            rail(a, (-w - 0.012, y, z - 0.0300), (w + 0.012, y, z - 0.0300), 0.046, 0.016, ASH, pick=lambda i, k: ASH3 if k in (3, 4) else ASH)
            for s in (1, -1):
                bolt(a, (s*w, y, z - 0.0380), (0, 0, -1), 0.0070, 0.0040)
    p, q = (-back(0.360)[0], 0.360, back(0.360)[1] - 0.0400), (back(0.900)[0], 0.900, back(0.900)[1] - 0.0400)
    a.beam(p, q, 0.018, *ZINC2, depth=0.0035)
    # the bridle: a rope each side in two halves that meet at a ring, so it can go slack without a rope simulation
    for part, pivot, at, end in (('bridlefront', (0.0, 0.6200, 0.2570), lean, 0.2570), ('bridleback', (0.0, 0.6200, -0.3017), back, -0.3017)):
        a.part(part, pivot)
        for s in (1, -1):
            x = s*(at(0.62)[0] - (0.0130 if end > 0 else 0.0110) - 0.0060)
            line = [(x, 0.6200, end), (x, 0.6060, mix((end, 0, 0), (-0.0225, 0, 0), 0.25)[0]), (x, 0.5950, mix((end, 0, 0), (-0.0225, 0, 0), 0.50)[0]), (x, 0.5880, mix((end, 0, 0), (-0.0225, 0, 0), 0.75)[0]), (s*0.1900, 0.5850, -0.0225 + 0.012*(1 if end > 0 else -1))]
            if lod:
                tube(a, [line[0], line[2], line[4]], 0.0065, 3, HEMP, (False, False))
                continue
            tube(a, line, 0.0056, 5, HEMP, (False, False), pick=lambda i, k: HEMP2 if (i + k) % 2 else HEMP)
            tube(a, [(x - s*0.012, 0.6200, end), (x - s*0.002, 0.6200, end), (x + s*0.006, 0.6200, end)], (0.0070, 0.0115, 0.0060), 6, HEMP2)                                                   # a stopper knot
            e = line[4]
            tube(a, [add(e, (0, 0.0010, 0.014 if end > 0 else -0.014)), e, add(e, (0, 0, -0.006 if end > 0 else 0.006))], (0.0050, 0.0098, 0.0060), 6, HEMP2)
            if end > 0:
                loop = [(s*0.1900, 0.5850 + 0.0150*sin(tau*k/9), -0.0225 + 0.0150*cos(tau*k/9)) for k in range(9)]
                tube(a, loop + loop[:2], 0.0026, 4, ZINC2, (False, False), side=(1, 0, 0))


# ----------------------------------------------------------------------------
# wickflat. Scotland, from the front
# ----------------------------------------------------------------------------
CHALKY, CHALKY2, LINEB, INDIGO, INDIGO2, INDIGO3, IVORY, NEEDLE, ALLOY, ALLOY2, RUST, ALGAE = (0xECE9DD, 'paint'), 0xD6D1C0, (0x1A1D20, 'paint'), (0x1A2150, 'paint'), (0x232C64, 'paint'), (0x3A4270, 'matte'), (0xE8DDBE, 'paint'), (0xD2452F, 'paint'), (0x98A3A7, 'metal'), (0x7E898D, 'metal'), 0x8E5A3A, 0x6C7550


def wickflat(a, lod):
    a.asset('wickflat', lod)
    a.part('board', (0.0, 0.600, 0.0))
    top, low = 1.400, 0.600
    P = lambda x, y, z: (x, 1.000 + y, z)
    if lod:
        a.box((0, 1.000, 0), (1.900, 0.800, 0.031), *ALLOY)                                    # both faces stay where they are up close, so the lettering does too
    else:
        for p, q in (((-0.950, top - 0.015, 0), (0.950, top - 0.015, 0)), ((-0.950, low + 0.015, 0), (0.950, low + 0.015, 0))):
            rail(a, p, q, 0.030, 0.046, ALLOY, 0.006, pick=lambda i, k: ALLOY2 if k in (0, 4) else ALLOY)
        for x in (-0.935, 0.935):
            post(a, [(x, low + 0.029, 0), (x, top - 0.029, 0)], 0.030, 0.046, ALLOY, 0.006, (False, False), pick=lambda i, k: ALLOY2 if k in (0, 4) else ALLOY)
    e = 0.0165
    for q, ground, line, w in ((1, CHALKY, LINEB, 0.017), (-1, INDIGO, IVORY, 0.007)):
        z, away = q*e, (0, 1.0, -q)
        flat(a, [P(x, y, z) for x, y in ((-0.924, -0.374), (0.924, -0.374), (0.924, 0.374), (-0.924, 0.374))], away, ground)
        X, Y, z = 0.900, 0.350, q*(e + 0.0020)
        solid(a, [([P(x, y, z) for x, y in pts], away, None) for pts in (((-X, -Y), (X, -Y), (X, -Y + w), (-X, -Y + w)), ((-X, Y - w), (X, Y - w), (X, Y), (-X, Y)), ((-X, -Y + w), (-X + w, -Y + w), (-X + w, Y - w), (-X, Y - w)), ((X - w, -Y + w), (X, -Y + w), (X, Y - w), (X - w, Y - w)))], line)
    if lod:
        flat(a, [P(x, y, -e - 0.0020) for x, y in ((-0.76, -0.330), (0.76, -0.330), (0.76, -0.322), (-0.76, -0.322))], (0, 1.0, 1), IVORY)
    else:
        z = -0.0188                                                                            # a tuning scale along the bottom margin, for the station's side
        for j in range(39):
            x, h = -0.760 + 0.040*j, 0.030 if j % 5 == 2 else 0.016
            flat(a, [P(x + u, v, z) for u, v in ((-0.0022, -0.330), (0.0022, -0.330), (0.0022, -0.330 + h), (-0.0022, -0.330 + h))], (0, 1.0, 1), IVORY if j not in (6, 7, 21, 30) else INDIGO3)       # four of them have gone
        flat(a, [P(x, y, z - 0.0018) for x, y in ((0.196, -0.336), (0.204, -0.336), (0.204, -0.288), (0.196, -0.288))], (0, 1.0, 1), NEEDLE)
        for q in (1, -1):
            for x in (-0.909, -0.310, 0.310, 0.909):
                for y in (-0.362, 0.362):
                    turned(a, P(x, y, q*0.0165), (0, 0, q), ((-0.003, 0.0095), (0.0045, 0.0085)), 6, STUD, (False, True))
        # a few winters. All of it lives in the margins
        for x, w, h in ((-0.310, 0.010, 0.040), (0.310, 0.013, 0.058), (-0.312, 0.004, 0.066), (0.909, 0.009, 0.090), (-0.908, 0.012, 0.070)):
            flat(a, [P(x - w/2, 0.352, 0.0201), P(x + w/2, 0.352, 0.0201), P(x + 0.2*w, 0.352 - h, 0.0201), P(x - 0.3*w, 0.352 - h, 0.0201)], (0, 1.0, -1), RUST)
        for pts, key in ((((-0.924, -0.374), (-0.850, -0.374), (-0.856, -0.350), (-0.884, -0.322), (-0.924, -0.304)), ALLOY2), (((0.924, 0.374), (0.866, 0.374), (0.890, 0.350), (0.924, 0.322)), ALLOY2), (((0.560, -0.374), (0.700, -0.374), (0.680, -0.362), (0.590, -0.360)), ALGAE), (((-0.420, -0.374), (-0.220, -0.374), (-0.260, -0.358), (-0.380, -0.362)), ALGAE)):
            flat(a, [P(x, y, 0.0203) for x, y in pts], (0, 1.0, -1), key)
        for pts, key in ((((-0.924, 0.374), (-0.800, 0.374), (-0.812, 0.345), (-0.845, 0.318), (-0.890, 0.298), (-0.924, 0.290)), 0xCFC8B2), (((-0.924, 0.374), (-0.872, 0.374), (-0.890, 0.350), (-0.924, 0.338)), 0xB9B097), (((0.924, -0.374), (0.812, -0.374), (0.822, -0.345), (0.856, -0.318), (0.900, -0.303), (0.924, -0.300)), 0xCFC8B2), (((0.400, 0.374), (0.470, 0.374), (0.452, 0.356)), INDIGO3), (((-0.640, -0.374), (-0.500, -0.374), (-0.540, -0.360), (-0.610, -0.361)), ALGAE)):
            h = 0.0204 if key != 0xB9B097 else 0.0222
            flat(a, [P(x, y, -h) for x, y in pts], (0, 1.0, 1), key)                             # what is left of the poster before last
    # legs. One each side, so it can walk
    for s, part in ((-1, 'legL'), (1, 'legR')):
        x = s*0.620
        a.part(part, (x, 0.600, 0.0))
        if lod:
            a.box((x, 0.320, 0), (0.044, 0.560, 0.044), ASH)
            a.box((x, 0.022, 0.010), (0.056, 0.044, 0.440), ASH2)
            a.box((x, 0.626, 0), (0.060, 0.076, 0.058), *ZINC2)
            for q in (1, -1):
                a.beam((x, 0.300, q*0.010), (x, 0.040, q*0.160), 0.026, ASH2, 'matte', depth=0.026)
            continue
        post(a, [(x, 0.036, 0), (x, 0.594, 0)], 0.044, 0.044, ASH, 0.005, pick=lambda i, k: ASH3 if k in (1, 5) else ASH2 if k == 3 else ASH)
        # a skid with its toe turned up, soled in tyre
        toe = ((-0.215, 0.010, 0.030), (-0.190, 0.004, 0.044), (0.150, 0.004, 0.044), (0.205, 0.012, 0.046), (0.250, 0.036, 0.058), (0.262, 0.050, 0.060))
        skin(a, [[(x + u, (y0 + y1)/2 + v, z) for u, v in cut(0.056, y1 - y0, min(0.006, 0.4*(y1 - y0)))] for z, y0, y1 in toe], ASH2, (True, True), lambda i, k: ASH if k in (1, 2, 3) else ASH2)
        flat(a, [(x - 0.026, 0.0, -0.190), (x + 0.026, 0.0, -0.190), (x + 0.026, 0.0, 0.150), (x - 0.026, 0.0, 0.150)], (x, 0.1, 0), TREADED)
        for u in (1, -1):
            flat(a, [(x + u*0.026, 0.0, -0.190), (x + u*0.026, 0.0, 0.150), (x + u*0.026, 0.006, 0.150), (x + u*0.026, 0.006, -0.190)], (x, 0.003, 0), TREADED)
        for q in (1, -1):
            rail(a, (x, 0.300, q*0.014), (x, 0.040, q*0.160), 0.030, 0.026, ASH2, up=(0, 0, 1))
            bolt(a, (x + s*0.013, 0.285, q*0.022), (s, 0, 0), 0.0070, 0.0040)
            # fork over the bottom rail. Wing nut on the Wick side
            solid(a, [([(x + u, y, q*0.0262) for u, y in ((-0.030, 0.545), (0.030, 0.545), (0.030, 0.655), (0.018, 0.668), (-0.018, 0.668), (-0.030, 0.655))], (x, 0.6, 0), None)], ZINC)
            solid(a, [([(x + u, y0, q*0.0232), (x + u, y1, q*0.0232), (x + u, y1, q*0.0262), (x + u, y0, q*0.0262)], (x, 0.6, 0), None) for u, y0, y1 in ((-0.030, 0.545, 0.655), (0.030, 0.545, 0.655))], ZINC2)
        turned(a, (x, 0.6160, 0.0262), (0, 0, 1), ((0.0, 0.0110), (0.0040, 0.0110), (0.0045, 0.0050), (0.0170, 0.0050)), 8, STUD, (False, True))
        for u in (1, -1):
            solid(a, [([(x + u*0.004, 0.6120, 0.0340), (x + u*0.020, 0.6160, 0.0400), (x + u*0.022, 0.6240, 0.0420), (x + u*0.004, 0.6210, 0.0350)], (x, 0.616, 0.0), None)], ZINC3)
        bolt(a, (x, 0.6160, -0.0262), (0, 0, -1), 0.0100, 0.0050)


# ----------------------------------------------------------------------------
# portraitkit. Nobody blinks
# ----------------------------------------------------------------------------
GREY, GREY2, GREY3, HIDE, HIDE2, THREAD, CHROME, CHROME2, BLACK, RUBBER = (0x363B40, 'paint'), (0x2A2E33, 'paint'), (0x4A5157, 'paint'), 0x70452A, 0x593620, 0xE3D3AE, (0xC3CBCE, 'metal'), (0x949DA1, 'metal'), 0x121417, (0x1C2023, 'rubber')
GLASS, GLASS2, GLASS3, TELL, PANE, PANE2, WHITE, DEEP, SCARLET, AMBER = (0x16224A, 'paint'), (0x3C5596, 'paint'), (0xA9BCEA, 'paint'), (0xFF3A28, 'lit'), (0xF4F6EF, 'lit'), (0xDCE3DF, 'lit'), (0xF6F5F0, 'paint'), (0x14161A, 'paint'), (0xC5392C, 'paint'), (0xE8A23A, 'paint')
TILT, LENS, FLASH, LIGHT, PRINT = (0.0, 0.9750, -0.0160), (0.0, 1.1000, 0.0), (0.0, 1.1735, 0.0430), (0.0, 1.0475, 0.0520), (0.0, 1.0225, 0.0380)


def camera(a, lod):
    box = lambda y, w, d, r: [(x, y, z - 0.0160) for x, z in (soft(w, d, r) if lod == 0 else cut(w, d, r))]
    face = lambda y, z, w, h, r: [(x, y + v, z) for x, v in soft(w, h, r)]
    if lod:
        skin(a, [box(y, w, d, 0.018) for y, w, d in ((0.992, 0.142, 0.102), (1.048, 0.150, 0.112), (1.148, 0.150, 0.112), (1.201, 0.140, 0.104))], GREY, (True, True), lambda i, k: HIDE if i == 1 else GREY)
        a.box((0, 1.0900, 0.0440), (0.092, 0.108, 0.011), *GREY2)
        turned(a, LENS, (0, 0, 1), ((0.0480, 0.0400), (0.0840, 0.0415), (0.0960, 0.0350), (0.0820, 0.0250)), 10, GREY, (False, True), lambda i, k: GREY3 if i == 0 and k % 2 else CHROME if i == 1 else BLACK if k else GLASS)
        a.box((0, 1.1735, 0.0405), (0.118, 0.036, 0.010), *GREY3)
        a.box((0, 1.0225, 0.0400), (0.112, 0.026, 0.012), BLACK)
        a.box((0.030, 1.2150, -0.0240), (0.056, 0.030, 0.074), *GREY)
        a.box((-0.046, 1.2045, -0.0040), (0.020, 0.008, 0.020), *SCARLET)
        tube(a, [(-0.076, 1.120, -0.016), (-0.120, 1.060, 0.000), (-0.104, 0.920, 0.020)], 0.0034, 3, BLACK, (False, False))
        return
    rows = ((0.992, 0.132, 0.092), (0.997, 0.142, 0.102), (1.040, 0.149, 0.111), (1.0415, 0.153, 0.115), (1.0475, 0.153, 0.115), (1.0490, 0.149, 0.111), (1.1470, 0.149, 0.111), (1.1485, 0.153, 0.115), (1.1545, 0.153, 0.115), (1.1560, 0.149, 0.111), (1.190, 0.146, 0.108), (1.201, 0.132, 0.094))
    skin(a, [box(y, w, d, 0.022) for y, w, d in rows], GREY, (True, True), lambda i, k: (HIDE2 if k % 4 == 1 else HIDE) if i == 5 else CHROME2 if i in (3, 7) else GREY3 if i == 10 else GREY2 if i < 3 else GREY)
    skin(a, [face(1.0900, z, w, h, 0.014) for z, w, h in ((0.0360, 0.092, 0.108), (0.0465, 0.092, 0.108), (0.0495, 0.086, 0.102))], GREY2, (False, True))
    for x in (-0.0385, 0.0385):
        for y in (1.0425, 1.1375):
            turned(a, (x, y, 0.0495), (0, 0, 1), ((-0.002, 0.0036), (0.0018, 0.0032)), 5, CHROME2, (False, True))
    # the lens, looking straight down +Z at 1.100
    barrel = ((0.0480, 0.0400), (0.0560, 0.0400), (0.0575, 0.0380), (0.0640, 0.0380), (0.0655, 0.0415), (0.0840, 0.0415), (0.0855, 0.0390), (0.0930, 0.0375), (0.0960, 0.0350), (0.0965, 0.0330), (0.0900, 0.0300), (0.0810, 0.0250))
    turned(a, LENS, (0, 0, 1), barrel, 24, GREY, (False, False), lambda i, k: (GREY3 if k % 2 else BLACK) if i == 4 else CHROME if i in (7, 8) else CHROME2 if i == 1 else BLACK if i > 8 else GREY2 if i in (2, 3) else GREY)
    turned(a, LENS, (0, 0, 1), ((0.0800, 0.0255), (0.0850, 0.0180), (0.0870, 0.0080)), 16, GLASS, (False, True), lambda i, k: GLASS3 if i == 0 and k in (9, 10) else GLASS2 if (i == 0 and k in (8, 11, 2, 3)) or (i == 1 and k in (9, 10)) else GLASS)
    for j in range(9):                                                                         # distances: near, a class, a school
        t = radians(30 + 15*j)
        u, v = (cos(t), sin(t), 0.0), (-sin(t), cos(t), 0.0)
        c = add(add(LENS, u, 0.0399), (0, 0, 1), 0.0520)
        flat(a, [add(add(add(c, v, x), (0, 0, 1), z), u, 0.0010) for x, z in ((-0.0009, -0.0026), (0.0009, -0.0026), (0.0009, 0.0026), (-0.0009, 0.0026))], LENS, AMBER if j == 4 else WHITE)
    turned(a, (0, 1.0475, 0), (0, 0, 1), ((0.0490, 0.0082), (0.0525, 0.0078), (0.0525, 0.0062), (0.0505, 0.0060)), 12, CHROME, (False, False))
    skin(a, [face(1.1735, z, w, h, r) for z, w, h, r in ((0.0360, 0.118, 0.036, 0.006), (0.0455, 0.118, 0.036, 0.006), (0.0465, 0.110, 0.028, 0.004), (0.0405, 0.106, 0.024, 0.003))], GREY3, (False, True), lambda i, k: CHROME2 if i == 2 else GREY3)
    # the mouth the print comes out of, with its two rollers
    skin(a, [face(1.0225, z, w, h, r) for z, w, h, r in ((0.0300, 0.112, 0.026, 0.005), (0.0470, 0.112, 0.026, 0.005), (0.0480, 0.100, 0.0125, 0.003), (0.0385, 0.098, 0.0115, 0.003))], GREY2, (False, True), lambda i, k: BLACK if i == 2 else GREY2)
    for q in (1, -1):
        turned(a, (-0.0480, 1.0225 + q*0.0034, 0.0425), (1, 0, 0), ((0.0, 0.0022), (0.0960, 0.0022)), 6, CHROME)
    # on top: finder, button, a wheel for the light
    hump = lambda y, w, d: [(0.030 + x, y, z - 0.0240) for x, z in soft(w, d, 0.010)]
    skin(a, [hump(1.1960, 0.056, 0.074), hump(1.2220, 0.056, 0.074), hump(1.2300, 0.047, 0.064)], GREY, (False, True), lambda i, k: GREY3 if i == 1 else GREY)
    flat(a, [(0.030 + x, 1.2110 + y, 0.0140) for x, y in ((-0.019, -0.009), (0.019, -0.009), (0.019, 0.009), (-0.019, 0.009))], (0.03, 1.21, -0.1), GLASS2)
    turned(a, (0.030, 1.2120, -0.0600), (0, 0, -1), ((0.0, 0.0130), (0.0080, 0.0145), (0.0085, 0.0095), (0.0020, 0.0080)), 10, RUBBER, (False, True))
    turned(a, (-0.0460, 1.2000, -0.0040), (0, 1, 0), ((0.0, 0.0112), (0.0040, 0.0112), (0.0045, 0.0086), (0.0085, 0.0080)), 10, CHROME, (False, True), lambda i, k: SCARLET if i == 2 else CHROME)
    turned(a, (-0.0460, 1.2000, -0.0400), (0, 1, 0), ((0.0, 0.0138), (0.0064, 0.0138), (0.0072, 0.0122)), 14, GREY3, (False, True), lambda i, k: (GREY3 if k % 2 else GREY2) if i == 0 else CHROME2)
    # cable release, for her thumb
    tube(a, [(-0.0740, 1.120, -0.016), (-0.0960, 1.120, -0.015), (-0.1150, 1.092, -0.008), (-0.1220, 1.040, 0.002), (-0.1160, 0.985, 0.012), (-0.1040, 0.945, 0.020)], 0.0027, 5, BLACK)
    turned(a, (-0.1040, 0.9470, 0.0197), (0.21, -0.96, 0.14), ((0.0, 0.0050), (0.0120, 0.0062), (0.0140, 0.0112), (0.0170, 0.0112), (0.0180, 0.0044), (0.0360, 0.0044), (0.0370, 0.0082), (0.0410, 0.0074)), 8, CHROME, pick=lambda i, k: BLACK if i > 4 else CHROME2 if i in (0, 3) else CHROME)
    # strap, stitches, the door for the film pack
    tube(a, [(0.0750, 1.168, -0.016), (0.0980, 1.176, -0.016), (0.1100, 1.150, -0.016), (0.1105, 1.060, -0.016), (0.0990, 1.032, -0.016), (0.0750, 1.036, -0.016)], 0.0150, 4, HIDE2, (False, False), 0.18, side=(0, 0, 1))
    for y in (1.166, 1.036):
        turned(a, (0.0750, y, -0.016), (1, 0, 0), ((0.0, 0.0070), (0.0070, 0.0060)), 6, CHROME, (False, True))
    for y in (1.0545, 1.1415):
        for s in (1, -1):
            for z in (-0.050, -0.036, -0.022, -0.008, 0.006, 0.020):
                flat(a, [(s*0.0757, y - 0.0009, z - 0.004), (s*0.0757, y - 0.0009, z + 0.004), (s*0.0757, y + 0.0009, z + 0.004), (s*0.0757, y + 0.0009, z - 0.004)], (0, y, z), THREAD)
            flat(a, [(s*0.0500, y - 0.0009, 0.0408), (s*0.0580, y - 0.0009, 0.0408), (s*0.0580, y + 0.0009, 0.0408), (s*0.0500, y + 0.0009, 0.0408)], (0, y, 0), THREAD)
    skin(a, [face(1.0980, -z, w, h, 0.008) for z, w, h in ((0.0680, 0.122, 0.080), (0.0745, 0.122, 0.080), (0.0765, 0.116, 0.074))], GREY, (False, True), lambda i, k: GREY3 if i == 1 else GREY)
    flat(a, [(x, 1.1220 + y, -0.0780) for x, y in ((-0.045, -0.006), (-0.027, -0.006), (-0.027, 0.006), (-0.045, 0.006))], (0, 1.1, 0), GLASS2)
    a.box((0.0, 1.1395, -0.0760), (0.026, 0.007, 0.010), *CHROME)


def stand(a, lod):
    mast = lambda y: (0.0, y, -0.0160)
    if lod:
        turned(a, mast(0.610), (0, 1, 0), ((0.0, 0.0130), (0.360, 0.0130)), 5, CHROME2, (False, False))
        turned(a, mast(0.800), (0, 1, 0), ((0.0, 0.0440), (0.052, 0.0460)), 8, GREY2)
        turned(a, mast(0.928), (0, 1, 0), ((0.0, 0.0340), (0.050, 0.0240)), 7, GREY2)
        tube(a, [(0.020, 0.955, -0.040), (0.124, 0.884, -0.310)], (0.0060, 0.0110), 4, ASH2)
    else:
        turned(a, mast(0.600), (0, 1, 0), ((0.0, 0.0130), (0.335, 0.0130)), 10, CHROME)
        turned(a, mast(0.800), (0, 1, 0), ((0.0, 0.0200), (0.012, 0.0440), (0.050, 0.0460), (0.062, 0.0300), (0.072, 0.0160)), 12, GREY2, pick=lambda i, k: GREY3 if i == 1 and k % 2 else GREY2)
        turned(a, mast(0.925), (0, 1, 0), ((0.0, 0.0200), (0.005, 0.0340), (0.025, 0.0340), (0.031, 0.0220), (0.050, 0.0200)), 12, GREY, pick=lambda i, k: CHROME2 if i == 1 else GREY)
        turned(a, (-0.0420, 0.9640, -0.0160), (1, 0, 0), ((0.0, 0.0090), (0.0840, 0.0090)), 8, CHROME2)
        a.box((0, 0.9830, -0.0160), (0.066, 0.018, 0.062), *GREY2)
        a.beam((-0.0420, 0.9640, -0.0160), (-0.0480, 0.9320, 0.0040), 0.0080, *CHROME2, depth=0.0060)
        end = (0.1050, 0.9000, -0.2500)
        tube(a, [(0.0200, 0.9550, -0.0400), (0.0660, 0.9270, -0.1500), end], 0.0052, 6, CHROME2)                                                                  # pan handle, her side
        turned(a, end, (0.32, -0.25, -0.92), ((0.0, 0.0080), (0.0100, 0.0108), (0.0700, 0.0118), (0.0860, 0.0080)), 8, ASH2, pick=lambda i, k: ASH if k % 3 == 0 else ASH2)
        turned(a, (0.0430, 0.8260, -0.0160), (1, 0, 0), ((0.0, 0.0150), (0.0120, 0.0140)), 8, CHROME2, (False, True))                                              # crank
        a.beam((0.0560, 0.8260, -0.0160), (0.0590, 0.7860, -0.0160), 0.0085, *CHROME, depth=0.0045)
        turned(a, (0.0600, 0.7880, -0.0160), (1, 0, 0), ((0.0, 0.0050), (0.0200, 0.0062)), 6, BLACK)
        turned(a, mast(0.596), (0, 1, 0), ((0.0, 0.0200), (0.018, 0.0200)), 9, GREY2)
    for j in range(3):                                                                         # ash and zinc, one leg straight at the class
        t = tau*j/3
        u, w = (sin(t), 0.0, cos(t)), (cos(t), 0.0, -sin(t))
        hip, toe = add(mast(0.836), u, 0.046), add(mast(0.0), u, 0.385)
        K = lambda f: mix(hip, toe, f)
        if lod:
            tube(a, [K(0.0), K(0.54)], (0.0170, 0.0150), 4, ASH, flat=0.55, side=w)
            tube(a, [K(0.50), K(0.970)], 0.0100, 4, ZINC)
            tube(a, [K(0.950), K(0.992)], 0.0150, 4, RUBBER, (False, True))
            continue
        for q in (1, -1):
            tube(a, [add(K(0.0), w, q*0.0155), add(K(0.53), w, q*0.0130)], 0.0088, 6, ASH, pick=lambda i, k: ASH3 if k % 3 == 0 else ASH)
        tube(a, [K(0.38), K(0.965)], 0.0095, 8, ZINC, pick=lambda i, k: ZINC3 if k % 4 == 0 else ZINC)
        tube(a, [K(0.500), K(0.555)], 0.0230, 8, GREY2, flat=0.62, side=w)
        turned(a, add(K(0.528), u, 0.0120), u, ((0.0, 0.0050), (0.0080, 0.0125), (0.0180, 0.0112)), 7, BLACK, (False, True))
        tube(a, [add(hip, w, -0.0270), add(hip, w, 0.0270)], 0.0105, 8, CHROME2)
        tube(a, [K(0.945), K(0.984), K(0.9935)], (0.0115, 0.0150, 0.0132), 8, RUBBER)
        a.beam(K(0.460), add(mast(0.606), u, 0.0160), 0.0120, *ZINC2, depth=0.0040)


def portraitkit(a, lod):
    a.asset('portraitkit', lod)
    a.part('stand', (0.0, 0.0, 0.0))
    stand(a, lod)
    a.part('head', TILT)
    camera(a, lod)
    a.part('light', LIGHT)
    turned(a, (0, 1.0475, 0), (0, 0, 1), ((0.0500, 0.0061), (0.0538, 0.0054), (0.0556, 0.0030)) if lod == 0 else ((0.0480, 0.0075), (0.0545, 0.0050)), (10, 6)[lod], TELL, (False, True))
    a.part('flash', FLASH)
    if lod:
        flat(a, [(x, 1.1735 + y, 0.0466) for x, y in ((-0.053, -0.012), (0.053, -0.012), (0.053, 0.012), (-0.053, 0.012))], (0, 1.17, 0), PANE)
    else:
        xs = [-0.0528 + 0.0088*k for k in range(13)]
        solid(a, [([(x0, 1.1617, z0), (x1, 1.1617, z1), (x1, 1.1853, z1), (x0, 1.1853, z0)], (0, 1.17, 0), PANE2 if k % 2 else PANE) for k, (x0, x1) in enumerate(zip(xs, xs[1:])) for z0, z1 in (((0.0428, 0.0446) if k % 2 == 0 else (0.0446, 0.0428)),)], PANE)
    a.part('print', PRINT)
    a.box((0, 1.0225, -0.0140), (0.0880, 0.0012, 0.1070), *WHITE)
    flat(a, [(x, 1.0234, z) for x, z in ((-0.0395, -0.0620), (0.0395, -0.0620), (0.0395, 0.0170), (-0.0395, 0.0170))], (0, 1.0, 0), DEEP)
    if lod == 0:
        flat(a, [(x, 1.0216, z) for x, z in ((-0.0425, -0.0655), (0.0425, -0.0655), (0.0425, 0.0375), (-0.0425, 0.0375))], (0, 1.1, 0), DEEP)


# ----------------------------------------------------------------------------
# schoolradio. Knows all the words
# ----------------------------------------------------------------------------
ENAMEL, ENAMEL2, CREAM, CREAM2, GOLD = (0xC03A2C, 'paint'), (0x9E2C22, 'paint'), (0xEFE4C6, 'paint'), (0xD8C9A2, 'paint'), (0xEDBE3C, 'paint')
KNOB, STEM = (0.0095, -0.0265, 0.0370), (0.0270, 0.0600, 0.0250)


def schoolradio(a, lod):
    a.asset('schoolradio', lod)
    front = lambda x, y, z: (x, y, z)
    case = lambda z, w, h, r: [(x, y, z) for x, y in (soft(w, h, r) if lod == 0 else cut(w, h, r))]
    if lod:
        skin(a, [case(0.0090, 0.072, 0.116, 0.012), case(0.0370, 0.072, 0.116, 0.012)], ENAMEL, (True, True))
        flat(a, [front(x, y, 0.0384) for x, y in ((-0.030, 0.008), (0.030, 0.008), (0.030, 0.050), (-0.030, 0.050))], (0, 0, 0), CREAM)
        a.box((0, 0.004, 0.0040), (0.022, 0.056, 0.0080), *CHROME2)
    else:
        rows = ((0.0080, 0.064, 0.108, 0.012), (0.0110, 0.074, 0.118, 0.014), (0.0200, 0.074, 0.118, 0.014), (0.0205, 0.0752, 0.1192, 0.014), (0.0240, 0.0752, 0.1192, 0.014), (0.0245, 0.074, 0.118, 0.014), (0.0335, 0.074, 0.118, 0.014), (0.0370, 0.068, 0.112, 0.012))
        skin(a, [case(*r) for r in rows], ENAMEL, (True, True), lambda i, k: CREAM if i in (2, 3, 4) else ENAMEL2 if i == 0 or (i == 5 and k in (6, 7)) else ENAMEL)
        flat(a, [front(x, 0.0290 + y, 0.0386) for x, y in soft(0.0600, 0.0440, 0.006)], (0, 0, 0), CREAM)
        for i in range(8):                                                                     # the grille, drilled by eye
            for j in range(5):
                x, y = -0.0245 + 0.0070*i, 0.0150 + 0.0070*j
                flat(a, [front(x + u, y + v, 0.0402) for u, v in ((0.0021, 0), (0, 0.0021), (-0.0021, 0), (0, -0.0021))], (0, 0, 0), BLACK)
        for k in range(5):                                                                     # a gold star. She gave it to herself
            t0, t1, t2 = (tau*(k + d)/5 + pi/2 for d in (-0.5, 0.0, 0.5))
            flat(a, [front(-0.0250 + r*cos(t), -0.0380 + r*sin(t), 0.0386 + z) for r, t, z in ((0.0, 0.0, 0.0010), (0.0034, t0, 0.0), (0.0085, t1, 0.0), (0.0034, t2, 0.0))], (0, 0, 0), GOLD)
        for y, x0, x1 in ((-0.0510, -0.012, 0.030), (-0.0475, -0.004, 0.032)):
            flat(a, [front(x0, y, 0.0384), front(x1, y, 0.0384), front(x1, y + 0.0014, 0.0384), front(x0, y + 0.0014, 0.0384)], (0, 0, 0), ENAMEL2)
        turned(a, (-0.0315, 0.0000, 0.0190), (0, 0, 1), ((0.0, 0.0090), (0.0065, 0.0090)), 12, CREAM2, pick=lambda i, k: BLACK if k % 2 else CREAM2)                    # volume, on the edge
        turned(a, (0.0180, 0.0600, 0.0250), (1, 0, 0), ((0.0, 0.0052), (0.0180, 0.0052)), 8, CHROME2)
        flat(a, [(x, y, 0.0074) for x, y in ((-0.026, -0.050), (0.026, -0.050), (0.026, -0.022), (-0.026, -0.022))], (0, 0, 0.02), ENAMEL2)
        # the clip: sat on, trodden on, bent back with a fork
        tube(a, [(0.000, 0.0360, 0.0085), (0.000, 0.0355, 0.0030), (0.000, 0.0180, 0.0008), (0.001, -0.0060, 0.0010), (0.002, -0.0200, 0.0030), (0.003, -0.0270, 0.0062)], (0.0150, 0.0155, 0.0150, 0.0150, 0.0145, 0.0120), 4, CHROME2, (False, True), 0.10, side=(1, 0, 0))
        for x in (-0.0060, 0.0060):
            turned(a, (x, 0.0310, 0.0030), (0, 0, -1), ((0.0, 0.0024), (0.0016, 0.0020)), 5, CHROME, (False, True))
        for x, y, w, h in ((-0.004, 0.012, 0.0006, 0.018), (0.003, 0.004, 0.0005, 0.024), (0.006, 0.016, 0.0006, 0.010)):
            flat(a, [(x - w, y - h/2, -0.0014), (x + w, y - h/2, -0.0014), (x + 3*w, y + h/2, -0.0014), (x + w, y + h/2, -0.0014)], (0, 0, 0.02), CHROME)
    a.part('dial', KNOB)
    at = (KNOB[0], KNOB[1], 0.0)
    if lod:
        turned(a, at, (0, 0, 1), ((0.0370, 0.0235), (0.0440, 0.0220)), 8, CREAM, (False, True))
        a.part('aerial', STEM)
        tube(a, [STEM, add(STEM, (0, 1, 0), 0.092)], 0.0028, 3, CHROME)
        return
    turned(a, at, (0, 0, 1), ((0.0365, 0.0240), (0.0425, 0.0240), (0.0438, 0.0220), (0.0438, 0.0118), (0.0462, 0.0104)), 22, CREAM, (False, True), lambda i, k: (CREAM if k % 2 else CREAM2) if i == 0 else ENAMEL if i == 3 else CREAM)
    for k in range(12):
        t, l = tau*k/12, 0.0034 if k % 3 == 0 else 0.0020
        u, v = (cos(t), sin(t), 0.0), (-sin(t), cos(t), 0.0)
        flat(a, [add(add(at, u, r), v, x)[:2] + (0.0450,) for r, x in ((0.0205, -0.0005), (0.0205, 0.0005), (0.0205 - l, 0.0005), (0.0205 - l, -0.0005))], at, BLACK)
    flat(a, [(at[0] + x, at[1] + y, 0.0474) for x, y in ((-0.0011, 0.0010), (0.0011, 0.0010), (0.0004, 0.0092), (-0.0004, 0.0092))], at, WHITE)                          # never moves off it
    for name, y0, y1, r in (('aerial', 0.000, 0.090, 0.0031), ('aerial2', 0.008, 0.096, 0.0023), ('aerial3', 0.016, 0.102, 0.0015)):
        a.part(name, STEM)
        tube(a, [add(STEM, (0, 1, 0), y0), add(STEM, (0, 1, 0), y1)], r, 6, CHROME if name != 'aerial2' else CHROME2)
    turned(a, add(STEM, (0, 1, 0), 0.1010), (0, 1, 0), ((0.0, 0.0016), (0.0014, 0.0032), (0.0044, 0.0034), (0.0062, 0.0016)), 6, CHROME)


def create(a):
    for lod in (0, 1):
        ladder(a, lod)
        wickflat(a, lod)
        portraitkit(a, lod)
        schoolradio(a, lod)
