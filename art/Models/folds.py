"""Hard Shoulder FM · group 100 · folds. A squeezebox, a handbag, Keith and a scoop.

Metres, +Y up. Needs nothing at module level but math. No lettering anywhere. Levels 0 and 1 have the same parts on the same pivots.

SQUEEZEBOX   origin at the back of the case, half way up, on the seam between treble and folds. +X his right, +Z away from him, the same way round as he is
  on hector  box = actor - (-0.010, 1.203, 0.168) with no turn, so it hangs on torso at (-0.010, 0.293, 0.168) from the joint. The back is 4 mm off his frills, the top
             5 mm under his bow tie, and when he sits the feet are 5 mm over his lap
  parts      treble (0, 0, 0), folds (0, 0, 0), bass (-0.160, 0, 0), straps (0, 0, 0)
  bellows    scale folds in X by s and move bass along X by 0.160*(1 - s)
                 shut         s 0.40   bass +0.096
                 as drawn     s 1.00   bass  0
                 wide open    s 1.80   bass -0.128      2.10 is as much as the cloth looks able to stand
             right edge x 0.156. Left edge, his hand strap included, -(0.160*s + 0.159), which is -0.223 shut and -0.447 open. Use that against a car door
  right hand the forearm and hand are one stiff piece, 0.40 from elbow to fingertip, so the keys are laid back 26 degrees to meet it and face (0.438, 0, 0.899).
             Hold the elbow at actor (0.471, 1.210, 0.055) and leave it there. Palm to the keys, thumb up, forearm along (-0.899*cos(p), -sin(p), 0.438*cos(p)).
             The middle finger then lands on a white key at box (0.125, y, 0.058): p 0 gives y 0.066, which is the mended one, 9 degrees gives 0.008, 20 degrees
             gives -0.077. Swinging p is how he plays up and down
  left hand  palm flat to the outer face, thumb up, under the strap. The middle of the palm, neutral actor (-0.287, 0.812, 0.044), goes to box
             (-(0.160*s + 0.121), y, 0.050). Elbows are actor coordinates, turned in is the forearm's angle from +Z towards +X
                 shut         y -0.056   elbow (-0.254, 1.106, -0.064)   turned in 15
                 as drawn     y -0.047   elbow (-0.316, 1.115, -0.069)   turned in 8
                 wide open    y -0.009   elbow (-0.403, 1.153, -0.070)   turned in 0
             62 mm of room under the strap for 63 of plaster and hand. It is meant to be tight
  standing   shut, with the rail along X, it sits astride a gate rail up to 85 mm thick, four feet hanging either side. Support point (0, -0.1775, 0.0835), under the
             two chrome frames. On anything flat it stands on the feet, y -0.185. Hide straps when it is off him
  straps     one, cut to his jacket: right shoulder, across the back, out under the plaster arm to the foot of the treble. It goes with torso. The left one is rolled
             up on top of the case. Amber reflector in 'mark' between his shoulder blades
  picture    a sun on the treble, sky over land inside the folds, and a swallow on the bass with its tail streaming back across them. It only shows when he plays.
             The odd white key is middle C, y 0.067: a scarf joint, two brass butterflies, four pins

DENISEBAG    origin in the middle of the handle, which runs along Z and is 19 mm thick. Put it at actor (+-0.268, 0.757, 0.048) on her forearm. 0.245 along Z, 0.106
             through X, foot at y -0.305, 3 mm off her coat if her arm hangs dead straight, so give the arm a degree or two. The luggage label is on +X: for the
             left hand turn the bag half round Y

RIPPLE       origin under the middle of the base, 0.197 by 0.096 by 0.137
  parts      body. lid (0, 0.084, -0.068), its back edge, lifts or tips. band (0, 0, -0.008), an elastic band right round him: hide it before the lid moves
  words      the cream rectangle on the front, 0.094 by 0.034, centre (0, 0.0450, 0.0628), normal (0, -0.1065, 0.9943). Lines run +X to -X. Stand them 1 mm off. 8D2A42
             looks right. There is also a blank strip of masking tape on the lid, 0.095 by 0.022, centre (0.004, 0.0925, 0.026), read from the front, in case she
             has written on it. Ash inside at y 0.056 to 0.061

SCOOP        origin in the middle of the grip, which runs along Z, 0.106 long and 0.030 thick. The trough goes out to z 0.265 and opens upwards, 0.140 across with its
             rolled edge. It goes into the tub square on, X to X

Triangles, near and mid: squeezebox 4442 859 as baked. By hand count denisebag 1249 286, ripple 1011 206, scoop 637 73.
"""
from math import cos, sin, tan, tau, sqrt, radians, floor

OPEN = 'open'                                                                                   # what pick returns for a facet nobody can see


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
        n, pts = (0.0, 0.0, 0.0), list(pts)
        for p, q in zip(pts[1:], pts[2:]):
            n = add(n, cross(sub(p, pts[0]), sub(q, pts[0])))
        groups.setdefault(full(own or key), []).append(pts if dot(n, sub(centre(pts), c)) >= 0 else pts[::-1])
    for (colour, finish), polys in groups.items():
        verts, index = [], []
        for pts in polys:
            index.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, index, colour, finish)


def proud(quad, c):
    """A flat quad as it is, a warped one as two triangles split along the diagonal that stands out from c."""
    m = cross(sub(quad[1], quad[0]), sub(quad[2], quad[0]))
    d, out = dot(m, sub(quad[3], quad[0])), dot(m, sub(centre(quad), c))
    if abs(d) < 2e-5*sqrt(dot(m, m)):
        return [quad]
    return [[quad[t] for t in tri] for tri in (((0, 1, 2), (0, 2, 3)) if d*out <= 0 else ((0, 1, 3), (1, 2, 3)))]


def skin(a, loops, key, ends=(False, False), pick=None, inward=False):
    """Faces between closed loops, each pair looking away from its own middle (or towards it, for a lining). pick(band, facet) colours it."""
    n, faces = len(loops[0]), []
    lid = lambda i: None if pick is None or pick(i, 0) == OPEN else pick(i, 0)
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(n):
            tone = pick(i, k) if pick else None
            if tone == OPEN:
                continue
            quad = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            m = centre(quad)
            faces += [(f, add(m, sub(m, c)) if inward else c, tone) for f in proud(quad, c)]
    if ends[0]:
        faces.append((loops[0], centre(loops[1]), lid(0)))
    if ends[1]:
        faces.append((loops[-1], centre(loops[-2]), lid(len(loops) - 2)))
    solid(a, faces, key)


def washer(a, p, q, away, key):
    """Flat ring between two loops, looking away from a point."""
    n = len(p)
    solid(a, [([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], away, None) for k in range(n)], key)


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
    """A thing off a lathe: rows are (distance along axis from o, radius)."""
    axis = unit(axis)
    e = unit(cross(axis, (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (0.0, 0.0, 1.0)))
    f = cross(axis, e)
    skin(a, [[add(add(add(o, axis, t), e, r*cos(tau*(k + 0.5)/n)), f, r*sin(tau*(k + 0.5)/n)) for k in range(n)] for t, r in rows], key, ends, pick)


def ribbon(a, line, w, t, key, ends=(True, True), pick=None):
    """Webbing along line = [(point on its outer face, way out)], t thick. w is one width or one for each point. Facet 0 is the outer face."""
    loops, m = [], len(line)
    ws = w if isinstance(w, (tuple, list)) else [w]*m
    for i, (p, n) in enumerate(line):
        d = unit(sub(line[min(i + 1, m - 1)][0], line[max(i - 1, 0)][0]))
        s = unit(cross(n, d))
        n = cross(d, s)
        l, r = add(p, s, -ws[i]/2), add(p, s, ws[i]/2)
        loops.append([l, r, add(r, n, -t), add(l, n, -t)])
    skin(a, loops, key, ends, pick)


def cut(w, h, ch):
    """Rectangle w by h with its corners taken off, as eight points."""
    x, y = w/2, h/2
    return [(x, -y + ch), (x, y - ch), (x - ch, y), (-x + ch, y), (-x, y - ch), (-x, -y + ch), (-x + ch, -y), (x - ch, -y)]


def soft(w, h, r):
    """Rectangle w by h with rounded corners, as twelve points."""
    x, y, q = w/2, h/2, 0.30*r
    return [(x, -y + r), (x, y - r), (x - q, y - q), (x - r, y), (-x + r, y), (-x + q, y - q), (-x, y - r), (-x, -y + r), (-x + q, -y + q), (-x + r, -y), (x - r, -y), (x - q, -y + q)]


def slab(a, fr, w, h, t, key, edge=0.0015, root=0.003):
    """Small raised fitting with sloped edges on a frame (point, right, up, out)."""
    c, u, v, n = fr
    at = lambda x, y, z: add(add(add(c, u, x), v, y), n, z)
    lo = [at(x*w/2, y*h/2, -root) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    hi = [at(x*(w/2 - edge), y*(h/2 - edge), t) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    under = at(0.0, 0.0, -root)
    solid(a, [(hi, under, None)] + [([lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]], under, None) for i in range(4)], key)


def decal(a, fr, shapes):
    """Flat shapes on a frame: (outline in metres right and up, height, finish)."""
    c, u, v, n = fr
    solid(a, [([add(add(add(c, u, x), v, y), n, h) for x, y in pts], add(c, n, -0.05), tone) for pts, h, tone in shapes], 0xFFFFFF)


def disc(x, y, r, n, turn=0.0):
    return [(x + r*cos(tau*k/n + turn), y + r*sin(tau*k/n + turn)) for k in range(n)]


def on(prof, y, deg):
    """Point on a faceted body. prof is (rings, sides), 0 degrees is +X, 90 the front, -90 the back."""
    rings, n = prof
    y, i = min(max(y, rings[0][1]), rings[-1][1]), 0
    while i < len(rings) - 2 and y > rings[i + 1][1]:
        i += 1
    r = mix(rings[i], rings[i + 1], (y - rings[i][1])/(rings[i + 1][1] - rings[i][1]))
    u = deg/360*n - 0.5
    k = floor(u)
    t, p, q = u - k, tau*(k + 0.5)/n, tau*(k + 1.5)/n
    return (r[0] + r[3]*(cos(p)*(1 - t) + cos(q)*t), y, r[2] + r[4]*(sin(p)*(1 - t) + sin(q)*t))


# ----------------------------------------------------------------------------
# squeezebox. Sun on the horizon at the treble end, land and sky across the folds, and a swallow on the bass that flies whenever he plays
# ----------------------------------------------------------------------------
RED, RED2, RED3, RED4 = (0xB5172B, 'paint'), (0x9C1023, 'paint'), (0xC62C3C, 'paint'), (0xD95862, 'paint')
CHROME, CHROME2, CHROME3, BRASS, BRASS2 = (0xC6CCCB, 'metal'), (0x979E9D, 'metal'), (0xE4E9E5, 'metal'), (0xD0A749, 'metal'), (0x8C6A2C, 'metal')
IVORY, IVORY2, IVORY3, NEW, NEW2 = (0xF0E5C9, 'paint'), (0xE7D8B5, 'paint'), (0xF5EDD8, 'paint'), (0xEDF2F8, 'paint'), (0xFCFEFF, 'paint')
EBONY, EBONY2, EBONY3, CHESTNUT, AMBER, RUBBER = (0x131318, 'paint'), (0x272731, 'paint'), (0x3A3A46, 'paint'), (0xA8431F, 'paint'), (0xFF9A2E, 'mark'), (0x1B1D20, 'rubber')
SLOT, INKY, INKY2, SKY, SKY2, LAND, LAND2, TAPED = 0x150E12, 0x171A24, 0x262A36, 0x2A8C90, 0x1D6C72, 0xE0A033, 0xB97C20, 0xF5F3EC
HIDE, HIDE2, HIDE3, THREAD, BAIZE, BAIZE2 = 0x6A4026, 0x7F5131, 0x4A2A18, 0xE6D6B0, 0x21473B, 0x2F5C4D

W, ZC = 0.1600, 0.0835                                                                          # the folds as drawn, and the middle of the case front to back
HANG = (-0.0100, 1.2030, 0.1680)                                                                # where the origin hangs on hector
SUN, SIDE, ENDS = -0.0500, 0.1160, 0.1440                                                       # height of the horizon at the treble, and where the rays stop
SHARPS = (0, 1, 2, 4, 5, 7, 8, 9, 11, 12)                                                       # white keys with a black one below them, counted from the chin
TREBLE = ([(0.0060, 0.0040), (0.0780, 0.0040), (0.0860, 0.0120), (0.0860, 0.1060), (0.0840, 0.1240), (0.0775, 0.1395), (0.0670, 0.1520), (0.0540, 0.1600), (0.0400, 0.1630), (0.0060, 0.1630)],
          [(0.0060, 0.0040), (0.0860, 0.0120), (0.0860, 0.1100), (0.0680, 0.1510), (0.0400, 0.1630), (0.0060, 0.1630)])
BASS = ([(0.0060, 0.0040), (0.0790, 0.0040), (0.0880, 0.0130), (0.0880, 0.0995), (0.0605, 0.1580), (0.0540, 0.1630), (0.0060, 0.1630)],
        [(0.0060, 0.0040), (0.0880, 0.0100), (0.0880, 0.0995), (0.0582, 0.1630), (0.0060, 0.1630)])
# the front of the treble from the folds round to the keys, how far round each corner is, and which way each one faces
SWEEP = [(0.0, 0.1630), (0.0400, 0.1630), (0.0540, 0.1600), (0.0670, 0.1520), (0.0775, 0.1395), (0.0840, 0.1240), (0.0860, 0.1060), (0.0860, 0.0600)]
RUNS = [sqrt((q[0] - p[0])**2 + (q[1] - p[1])**2) for p, q in zip(SWEEP, SWEEP[1:])]
ROUND = [sum(RUNS[:i]) for i in range(len(SWEEP))]
PLANES = [unit((p[1] - q[1], q[0] - p[0], 0.0)) for p, q in zip(SWEEP, SWEEP[1:])]
FACING = [PLANES[0]] + [unit(add(m, n)) for m, n in zip(PLANES, PLANES[1:])] + [PLANES[-1]]
# hector's dinner jacket, as passengers.py has it
CHEST = ([(0, 0.858, 0.002, 0.191, 0.145), (0, 0.960, 0.004, 0.183, 0.137), (0, 1.060, 0.008, 0.178, 0.133), (0, 1.160, 0.012, 0.187, 0.136), (0, 1.260, 0.013, 0.201, 0.134),
          (0, 1.325, 0.004, 0.209, 0.124), (0, 1.376, -0.003, 0.207, 0.110), (0, 1.412, -0.007, 0.188, 0.098), (0, 1.440, -0.009, 0.130, 0.088), (0, 1.458, -0.009, 0.090, 0.081)], 16)


def pearl(i, k, t=0):
    """Red celluloid with the light caught in it."""
    return (RED, RED2, RED, RED3, RED2, RED, RED3, RED, RED4, RED, RED2)[(7*i + 5*k + 4*t + 3*i*k) % 11]


def horizon(t):
    """Where the land stops: the sun at the treble, t 0, up to the swallow at the bass, t 1."""
    return SUN + 0.0850*(0.45*t + 0.55*t*t*(3 - 2*t))


def trail(t, q):
    """The two streamers off the swallow's tail, q 1 and -1. They run together at the sun."""
    return horizon(t) + q*(0.0032 + 0.0075*t)


def over(u, y, h=0.0):
    """Point on the front of the treble case, u metres round from the folds at height y, standing h off it."""
    i = 0
    while i < len(SWEEP) - 2 and u > ROUND[i + 1]:
        i += 1
    t = (u - ROUND[i])/(ROUND[i + 1] - ROUND[i])
    (x0, z0), (x1, z1), n = SWEEP[i], SWEEP[i + 1], mix(FACING[i], FACING[i + 1], t)
    return (x0 + (x1 - x0)*t + h*n[0], y, z0 + (z1 - z0)*t + h*n[1])


def lay(x, y, z):
    """The keyboard is hung off the case at x 0.086, z 0.070 and laid back 26 degrees, to meet a hand that has no wrist to bend."""
    k, t = x - 0.0860, z - 0.0700
    return (0.0860 + 0.8988*k + 0.4384*t, y, 0.0700 - 0.4384*k + 0.8988*t)


def casing(a, x0, s, shapes, lod, trim=()):
    """One end of the box. Its section is (out from the seam at x0, front to back), run from the floor to the chin, turned in at both ends with a chrome edge. trim are facets that are chrome all the way."""
    shape = shapes[lod]
    rows = [(-0.1750, 0.0090), (-0.1640, 0.0), (0.1640, 0.0), (0.1750, 0.0090)] if lod else \
           [(-0.1750, 0.0120), (-0.1718, 0.0045), (-0.1650, 0.0)] + [(-0.1500 + 0.0300*j, 0.0) for j in range(11)] + [(0.1650, 0.0), (0.1718, 0.0045), (0.1750, 0.0120)]
    bright = (0, 2) if lod else (1, len(rows) - 3)
    loops = [[(x0 + s*(0.0060 + (d - 0.0060)*(1 - e/0.080)), y + (0.0090*sin(2.3*j + 1.9*k + s) if abs(y) < 0.14 else 0.0), ZC + (z - ZC)*(1 - e/0.0795)) for k, (d, z) in enumerate(shape)] for j, (y, e) in enumerate(rows)]
    faces = []
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = centre(p + q)
        for k in range(len(shape) - 1):                                                         # the side against the folds stays open
            A, B, C, D = p[k], p[k + 1], q[k + 1], q[k]
            if i in bright or (k in trim and lod == 0):
                faces.append(([A, B, C, D], c, (CHROME, CHROME2, CHROME, CHROME3)[(i + k) % 4]))
            elif lod:
                faces.append(([A, B, C, D], c, (RED2, RED, RED3)[k % 3]))
            else:
                faces += [(tri, c, pearl(i, k, t)) for t, tri in enumerate(((A, B, C), (A, C, D)) if (i + k) % 2 else ((A, B, D), (B, C, D)))]
    faces += [(loops[0], centre(loops[1]), RED2), (loops[-1], centre(loops[-2]), RED)]
    solid(a, faces, RED)


def rim(a, x, s, lod):
    """Chrome frame the folds are pinned to. s is the way into the case. The two streamers cross it as dark lines."""
    if lod:
        a.box((x + s*0.0040, 0.0, ZC), (0.0080, 0.3550, 0.1630), *CHROME)
        return
    row = lambda d, w, h, r: [(x + s*d, y, ZC + z) for z, y in soft(w, h, r)]
    rows = [row(0.0, 0.1605, 0.3520, 0.0170), row(0.0020, 0.1630, 0.3550, 0.0180), row(0.0066, 0.1630, 0.3550, 0.0180), row(0.0088, 0.1590, 0.3500, 0.0170)]
    washer(a, row(0.0, 0.1450, 0.3350, 0.0150), rows[0], (x + s, 0.0, ZC), CHROME2)
    skin(a, rows, CHROME, pick=lambda i, k: CHROME3 if i == 0 else CHROME2 if i == 2 or k in (3, 9) else CHROME)
    t = 0.0 if s > 0 else 1.0
    solid(a, [([(x + s*d, trail(t, q) + v, 0.1655) for d, v in ((0.0022, -0.0013), (0.0066, -0.0013), (0.0066, 0.0013), (0.0022, 0.0013))], (x, 0.0, 0.0), None) for q in (1, -1)], EBONY)


def reach(t):
    """How far a ray at this angle runs before the front does."""
    return min(SIDE/cos(t), (ENDS - SUN if t > 0 else ENDS + SUN)/max(abs(sin(t)), 0.001))


def sunrise(a, lod):
    """A chrome sun sat on the horizon, thirteen rays let into the red all the way round to the keys, and slots between them to let the noise out."""
    faces, half, first, step = [], radians(3.1), radians(-72), radians(12.5)
    deep = lambda pts: (0.0300, centre(pts)[1], 0.0950)
    for j in range(13):
        t = first + step*j
        lines = (t + half, t - half) if lod else (t + half, t, t - half)
        far = min(reach(v)*cos(v) for v in lines)
        folds_ = [u for u in ((ROUND[2], ROUND[4]) if lod else ROUND[1:6]) if u < far - 0.003]
        stops = [[max(0.0260, 0.0105/cos(v))*cos(v) for v in lines]] + [[u]*len(lines) for u in folds_] + [[reach(v)*cos(v) for v in lines]]
        rows = [[over(u, SUN + u*tan(v), 0.0028 if lod else 0.0024 + 0.016*u/cos(v) if n == 1 else 0.0) for n, (u, v) in enumerate(zip(us, lines))] for us in stops]
        for i, (p, q) in enumerate(zip(rows, rows[1:])):
            for n in range(len(lines) - 1):
                quad = [p[n], p[n + 1], q[n + 1], q[n]]
                faces += [(f, deep(quad), (CHROME3 if (i + j) % 2 else CHROME) if lod or n == 0 else CHROME2) for f in proud(quad, deep(quad))]
        if lod == 0:
            faces += [(rows[-1], centre(rows[-2]), CHROME), (rows[0], centre(rows[1]), CHROME)]
    n = 3 if lod else 6                                                                         # the sun, half up
    edge = [over(0.0088 + 0.0165*cos(radians(180*k/n - 90)), SUN + 0.0165*sin(radians(180*k/n - 90)), 0.0004) for k in range(n + 1)]
    faces += [([over(0.0088, SUN, 0.0058), p, q], (0.0200, SUN, 0.1000), CHROME3 if k % 2 else CHROME) for k, (p, q) in enumerate(zip(edge, edge[1:]))]
    line = [over(u, v, 0.0014) for u, v in ((0.1178, -0.1454), (0.1202, -0.1454), (0.1202, 0.1454), (0.1178, 0.1454))]
    faces.append((line, deep(line), CHROME3))
    if lod == 0:
        for j in range(12):
            t, w = first + step*(j + 0.5), radians(1.9)
            for u0, u1 in zip([0.0200] + [u + 0.0016 for u in ROUND[1:6]], [u - 0.0016 for u in ROUND[1:6]] + [0.1145]):
                pts = [over(u, SUN + u*tan(v), 0.0007) for u, v in ((u0, t - w), (u1, t - w), (u1, t + w), (u0, t + w))]
                if u0/cos(t) > 0.0620 and max(abs(p[1]) for p in pts) < 0.1410:
                    faces.append((pts, deep(pts), SLOT))
        us = [0.0100] + ROUND[1:6] + [0.1202]
        for q in (1, -1):
            for u0, u1 in zip(us, us[1:]):
                pts = [over(u, q*v, 0.0014) for u, v in ((u0, 0.1454), (u1, 0.1454), (u1, 0.1478), (u0, 0.1478))]
                faces.append((pts, deep(pts), CHROME3))
    solid(a, faces, CHROME)


def keyboard(a, lod):
    """F to F, low at the chin and high at the floor. Middle C is not the one it was made with."""
    if lod:
        skin(a, [[lay(x, y, z) for x, z in ((0.0780, 0.0300), (0.1610, 0.0300), (0.1610, 0.0640), (0.0780, 0.0640))] for y in (-0.1750, 0.1750)], RED, (True, True), lambda i, k: OPEN if k == 3 else CHROME2 if k == 1 else RED2)
        for q in (1, -1):
            skin(a, [[lay(x, q*y, z) for x, z in ((0.0780, 0.0500), (0.1680, 0.0500), (0.1680, 0.0800), (0.0780, 0.0800))] for y in (0.1674, 0.1755)], RED3, (True, True), lambda i, k: OPEN if k == 3 else RED3)
        faces = [([lay(x, y, 0.0652) for x, y in ((0.0800, -0.1674), (0.1640, -0.1674), (0.1640, 0.1674), (0.0800, 0.1674))], lay(0.12, 0.0, 0.0), SLOT)]
        for i in range(15):
            y, tone = 0.1554 - 0.0222*i, NEW2 if i == 4 else IVORY2 if i % 3 == 1 else IVORY
            faces += [([lay(x, y + v, 0.0700) for x, v in ((0.0800, -0.0098), (0.1655, -0.0098), (0.1655, 0.0098), (0.0800, 0.0098))], lay(0.12, y, 0.0), tone),
                      ([lay(0.1655, y + v, z) for v, z in ((-0.0098, 0.0590), (0.0098, 0.0590), (0.0098, 0.0700), (-0.0098, 0.0700))], lay(0.0, y, 0.0645), tone)]
        solid(a, faces, IVORY)
        for i in SHARPS:
            y = 0.1443 - 0.0222*i
            skin(a, [[lay(x, y + v, z) for v, z in ((-0.0062, 0.0690), (-0.0052, top), (0.0052, top), (0.0062, 0.0690))] for x, top in ((0.0780, 0.0818), (0.1345, 0.0800))], EBONY, (False, True), lambda j, k: OPEN if k == 3 else EBONY2 if k == 1 else EBONY)
        return
    bed = ((0.0780, 0.0280), (0.1570, 0.0280), (0.1645, 0.0355), (0.1645, 0.0560), (0.0780, 0.0560))
    skin(a, [[lay(x, -0.1735 + 0.0694*j, z) for x, z in bed] for j in range(6)], RED, (True, True), lambda i, k: pearl(i, k, 1) if k == 0 else CHROME if k == 1 else CHROME2 if k == 2 else SLOT if k == 3 else OPEN)
    cheek = ((0.0780, 0.0500), (0.1610, 0.0500), (0.1685, 0.0565), (0.1685, 0.0735), (0.1610, 0.0805), (0.0780, 0.0805))
    for q in (1, -1):
        skin(a, [[lay(0.1232 + (x - 0.1232)*g, q*y, 0.0652 + (z - 0.0652)*g) for x, z in cheek] for y, g in ((0.1672, 1.0), (0.1734, 1.0), (0.1758, 0.93))], RED, (True, True), lambda i, k: CHROME if i == 1 else pearl(k, i))
    for i in range(15):
        y, t = 0.1554 - 0.0222*i, 0.0700 + (0.0003, -0.0002, 0.0, 0.0004)[7*i % 4] - (0.0016 if i == 11 else 0.0)              # one of them sticks
        tone = NEW if i == 4 else (IVORY, IVORY2, IVORY3)[(5*i + 1) % 3]
        end = lambda drop: ((0.0800, t - 0.0110), (0.1655, t - 0.0110), (0.1664, t - 0.0070), (0.1645, t - 0.0018 - drop), (0.1580, t - drop), (0.0800, t - drop))
        skin(a, [[lay(x, y + v, z) for x, z in end(drop)] for v, drop in ((-0.0106, 0.0012), (-0.0094, 0.0), (0.0094, 0.0), (0.0106, 0.0012))], tone, (True, True), lambda j, k, tone=tone: OPEN if k in (0, 5) else IVORY2 if k < 3 and tone != NEW else tone)
    # the mend: a scarf joint, two brass butterflies let in across it, each held with two pins. Nobody was ever going to look
    fr = (lay(0.1460, 0.0666, 0.0703), (0.0, 1.0, 0.0), (0.8988, 0.0, -0.4384), (0.4384, 0.0, 0.8988))
    d, n = (0.863, 0.505), (-0.505, 0.863)
    at = lambda s, x: (s*d[0] + x*n[0], s*d[1] + x*n[1])
    shapes = [(((-0.0094, -0.0055), (0.0094, 0.0055), (0.0094, 0.0120), (-0.0094, 0.0120)), 0.0004, NEW2), ([at(s, x) for s, x in ((-0.0106, -0.00035), (0.0106, -0.00035), (0.0106, 0.00035), (-0.0106, 0.00035))], 0.0007, 0x5E5040)]
    for s in (-0.0052, 0.0052):
        for e in (1, -1):
            shapes += [([at(s - 0.0019, e*0.0036), at(s + 0.0019, e*0.0036), at(s + 0.0007, 0.0), at(s - 0.0007, 0.0)], 0.0010, BRASS), (disc(*at(s, e*0.0025), 0.0006, 4), 0.0014, BRASS2)]
    decal(a, fr, shapes)
    for i in SHARPS:
        y = 0.1443 - 0.0222*i
        loops = [[lay(x, y + v, z - low) for v, z in ((-0.0064, 0.0680 + low), (-0.0059, 0.0800), (-0.0042, 0.0822), (0.0042, 0.0822), (0.0059, 0.0800), (0.0064, 0.0680 + low))] for x, low in ((0.0780, 0.0), (0.1290, 0.0003), (0.1352, 0.0100))]
        skin(a, loops, EBONY, (False, True), lambda j, k: OPEN if k == 5 else EBONY3 if k == 2 and j == 1 else EBONY2 if k in (1, 2, 3) else EBONY)


def treble(a, lod):
    a.part('treble', (0.0, 0.0, 0.0))
    casing(a, 0.0, 1, TREBLE, lod)
    rim(a, 0.0, 1, lod)
    sunrise(a, lod)
    keyboard(a, lod)
    # the left strap, rolled up on top. It will not go over the plaster
    coil = (0.0520, 0.1892, 0.0460)
    if lod:
        turned(a, coil, (1, 0, 0), ((0.0, 0.0148), (0.0300, 0.0148)), 6, HIDE)
        return
    turned(a, coil, (1, 0, 0), ((-0.0006, 0.0085), (0.0, 0.0148), (0.0300, 0.0148), (0.0306, 0.0085)), 10, HIDE, (True, True), lambda i, k: HIDE3 if i != 1 else HIDE2 if k % 3 == 0 else HIDE)
    slab(a, ((0.0670, 0.2030, 0.0500), (1, 0, 0), (0.0, 0.27, -0.963), (0.0, 0.963, 0.27)), 0.0340, 0.0150, 0.0026, BRASS)
    for j, tone in enumerate((IVORY, EBONY, RED4, EBONY, IVORY)):                              # couplers, up against the keys. The second one is in
        fr, t = ((0.0860, 0.0960 - 0.0480*j, 0.0950), (0, 0, -1), (0, 1, 0), (1, 0, 0)), 0.0026 if j == 1 else 0.0048
        slab(a, fr, 0.0170, 0.0205, t, tone)
        decal(a, fr, [(disc(0.0, 0.0, 0.0024, 4), t + 0.0007, EBONY if tone == IVORY else IVORY)])
    skin(a, [[(0.0420 + x, y, z) for x, y in soft(0.0560 - i, 0.2700 - i, 0.0140)] for z, i in ((0.0042, 0.0), (0.0012, 0.0040))], BAIZE, (False, True))             # felt, for the shirt's sake
    solid(a, [([(0.0420 + x, y, 0.0004) for x, y in ((-0.018, 0.030), (0.004, 0.018), (0.019, 0.040), (0.016, 0.084), (-0.006, 0.098), (-0.020, 0.072))], (0.0420, 0.0, 0.1), None)], BAIZE2)
    for x, q, ring in ((0.0660, 1, True), (0.0220, 1, False), (0.0260, -1, True), (0.0660, -1, False)):                         # four lugs, two of them out of work
        y = q*0.1520
        slab(a, ((x, y, 0.0040), (-1, 0, 0), (0, 1, 0), (0, 0, -1)), 0.0240, 0.0150, 0.0024, CHROME2)
        if ring:
            tube(a, [(x - 0.0200, y + q*0.0040, 0.0030), (x - 0.0212, y + q*0.0100, -0.0040), (x + 0.0212, y + q*0.0100, -0.0040), (x + 0.0200, y + q*0.0040, 0.0030)], 0.0022, 4, CHROME, (False, False))
    slab(a, ((0.0240, 0.1745, 0.1050), (1, 0, 0), (0, 0, -1), (0, 1, 0)), 0.0340, 0.0160, 0.0040, HIDE)                          # the tab that keeps it shut in the wardrobe
    turned(a, (0.0340, 0.1780, 0.1050), (0, 1, 0), ((0.0, 0.0052), (0.0030, 0.0044)), 6, CHROME, (False, True))
    for z in (0.0300, 0.1370):
        turned(a, (0.0400, -0.1745, z), (0, -1, 0), ((0.0, 0.0090), (0.0105, 0.0075)), 8, RUBBER, (False, True))


def pleats(a, lod):
    """Dark tape on every ridge, chrome on every corner, and between them sky over land. Shut, it is a black box with a dotted line across it. Open, it is a view."""
    a.part('folds', (0.0, 0.0, 0.0))
    n, tape = ((9, 0.0078), (4, 0.0150))[lod]
    p, rows = W/n, []
    for i in range(n + 1):
        rows += [(-i*p + (0.5*tape if i else 0.0), 0), (-i*p - (0.5*tape if i < n else 0.0), 0)]
        if i < n:
            rows.append((-(i + 0.5)*p, 1))
    loops = []
    for x, deep in rows:
        w, h = 0.1490 - 0.0400*deep, 0.3390 - 0.0400*deep
        ring = [(x, y, ZC + z) for z, y in (cut(w, h, 0.0170 - 0.006*deep) if lod else soft(w, h, 0.0160 - 0.006*deep))]
        loops.append([ring[0], (x, horizon(-x/W), ZC + w/2), *ring[1:]])
    corners, sky = ((2, 3, 5, 6, 8, 9, 11, 12), (2, 4, 6, 8))[lod], (7, 5)[lod]

    def tone(i, k):
        r = i//3                                                                                # ridge, counted from the treble
        if rows[i][1] == rows[i + 1][1]:
            if k in corners:
                return TAPED if lod == 0 and r == 5 and k > 10 else CHROME if k % 2 else CHROME2  # the nurse who did his arm did this corner while she was at it
            return INKY2 if (5*r + 3*k) % 7 == 0 else INKY
        lit = rows[i][1] == 1                                                                   # the side of a fold that faces the keys
        return (SKY if lit else SKY2) if 1 <= k <= sky else (LAND if lit else LAND2)
    skin(a, loops, INKY, pick=tone)
    faces, z = [], ZC + 0.0745 + 0.0008
    for r in range(n + 1):
        x0, x1 = rows[3*r][0], rows[3*r + 1][0]
        for q in (1, -1):
            faces.append(([(x, trail(-x/W, q) + v, z) for x, v in ((x0, -0.0017), (x1, -0.0017), (x1, 0.0017), (x0, 0.0017))], (x0, 0.0, 0.0), None))
    solid(a, faces, CHROME3)


def swallow(a, b, lod):
    """They always go back to the same barn."""
    cx, cy, (dx, dy), (px, py) = b - 0.0325, 0.0385, (-0.99027, 0.13917), (0.13917, 0.99027)
    fly = lambda f, l, h: (cx + 0.001*(f*dx + l*px), cy + 0.001*(f*dy + l*py), 0.1630 + 0.001*h)     # forward, across and up, in millimetres
    shapes = []
    for s in (1, -1):
        P = lambda f, l, h, s=s: fly(f, s*l, h)
        A, B, C, T, D = P(9.0, 4.0, 1.8), P(11.5, 25.0, 1.8), P(3.0, 51.0, 1.8), P(-15.0, 77.0, 2.4), P(-5.5, 44.0, 1.8)
        E, G, R1, R2, R3 = P(-6.0, 20.0, 1.8), P(-7.0, 4.6, 1.8), P(2.0, 5.0, 4.4), P(5.0, 25.5, 4.2), P(-1.6, 49.5, 3.4)
        beak, cheek, crown, back, rump, tail = P(19.5, 0.0, 2.0), P(13.5, 4.2, 1.8), P(11.5, 0.0, 6.2), P(1.5, 0.0, 6.6), P(-17.0, 2.0, 1.8), P(-15.0, 0.0, 3.6)
        if lod:
            shapes += [([A, C, T, D], CHROME3), ([A, D, G], CHROME), ([beak, A, G, tail], CHROME)]
            continue
        shapes += [([A, B, R2, R1], CHROME3), ([B, C, R3, R2], CHROME3), ([C, T, R3], CHROME3), ([R1, R2, E, G], CHROME2), ([R2, R3, D, E], CHROME2), ([R3, T, D], CHROME2),
                   ([beak, cheek, crown], CHESTNUT), ([cheek, A, back, crown], CHROME3), ([A, R1, back], CHROME), ([R1, G, back], CHROME), ([G, rump, tail, back], CHROME2),
                   ([P(15.4, 2.1, 3.9), P(14.6, 2.9, 3.9), P(13.8, 2.1, 3.9), P(14.6, 1.3, 3.9)], EBONY)]
    for q in (1, -1):                                                                          # tail streamers, off across the folds
        lo, hi = sorted((fly(-16.0, q*0.8, 1.6), fly(-16.0, q*3.0, 1.6)), key=lambda p: p[1])
        shapes.append(([lo, (b - 0.0088, trail(1.0, q) - 0.0015, 0.1646), (b - 0.0088, trail(1.0, q) + 0.0015, 0.1646), hi], CHROME3))
    if lod == 0:
        shapes.append(([fly(-17.0, 2.0, 1.8), fly(-15.0, 0.0, 3.6), fly(-17.0, -2.0, 1.8)], CHROME2))
        for x, y, k in ((b - 0.0400, -0.0930, 0.26), (b - 0.0285, -0.1065, 0.24)):              # and two more, a long way ahead of it, together
            at = lambda f, l, h, x=x, y=y, k=k: (x + 0.001*k*(f*dx + l*px), y + 0.001*k*(f*dy + l*py), 0.1630 + h)
            shapes += [([at(10, 3*s, 0.0014), at(10, 26*s, 0.0014), at(-14, 66*s, 0.0014), at(-4, 26*s, 0.0014)], CHROME3) for s in (1, -1)]
            shapes.append(([at(20, 0, 0.0020), at(6, 5, 0.0020), at(-20, 0, 0.0020), at(6, -5, 0.0020)], CHROME))
    faces = []
    for pts, key in shapes:
        m = centre(pts)
        faces += [(f, (m[0], m[1], 0.1000), key) for f in (proud(pts, (m[0], m[1], 0.1000)) if len(pts) == 4 else [pts])]
    solid(a, faces, CHROME)


def bass(a, lod):
    b = -W
    a.part('bass', (b, 0.0, 0.0))
    casing(a, b, -1, BASS, lod, (4,))
    rim(a, b, -1, lod)
    swallow(a, b, lod)
    S = lambda q, y, h: (b - 0.0605 - 0.42543*q - 0.90501*h, y, 0.1580 - 0.90501*q + 0.42543*h)   # the slope the buttons are on, q back from its front edge
    way = (-0.90501, 0.0, 0.42543)
    board, dots = cut(0.0566, 0.2760, 0.0080), [(0.0148 + 0.0172*j, 0.1015 - 0.0290*i + 0.0085*(j - 1), i, j) for i in range(8) for j in range(3)]
    if lod:
        solid(a, [([S(0.0323 + u, v, 0.0016) for u, v in ((-0.0283, -0.138), (0.0283, -0.138), (0.0283, 0.138), (-0.0283, 0.138))], (b, 0.0, 0.05), EBONY)]
              + [([S(q + u, y + v, 0.0052) for u, v in ((-0.0048, -0.0048), (0.0048, -0.0048), (0.0048, 0.0048), (-0.0048, 0.0048))], (b, y, 0.05), IVORY) for q, y, i, j in dots], EBONY)
    else:
        skin(a, [[S(0.0323 + u, v, h) for u, v in board] for h in (-0.0010, 0.0022)], CHROME2)
        solid(a, [([S(0.0323 + u, v, 0.0022) for u, v in board], (b, 0.0, 0.05), None)], EBONY)
        for q, y, i, j in dots:                                                                 # twenty-four, less one. That one is a shirt stud
            odd = (i, j) == (5, 2)
            turned(a, S(q, y, 0.0020), way, ((0.0, 0.0050), (0.0046, 0.0050), (0.0061, 0.0036)), 6, IVORY, (False, True), lambda m, k, odd=odd, i=i, j=j: (EBONY if m else BRASS) if odd else IVORY3 if m else IVORY2 if (i + j) % 3 == 0 else IVORY)
    # the strap for his left hand, let out to the last hole and then to one more he made with a nail
    path = [(0.0840, 0.1580), (0.0935, 0.1565), (0.1110, 0.1430), (0.1310, 0.1160), (0.1465, 0.0760), (0.1560, 0.0270), (0.1590, -0.0250), (0.1570, -0.0700), (0.1460, -0.1080), (0.1240, -0.1390), (0.0960, -0.1570), (0.0840, -0.1590)]
    path = [(b - d, y, 0.0500) for d, y in (path[::2] + path[-1:] if lod else path)]
    line = []
    for i, p in enumerate(path):
        d = unit(sub(path[min(i + 1, len(path) - 1)], path[max(i - 1, 0)]))
        line.append((p, (d[1], -d[0], 0.0)))
    ribbon(a, line, 0.0440, 0.0040, HIDE, pick=lambda i, k: HIDE3 if k == 2 else HIDE2 if k != 0 or i in (4, 5, 6) else HIDE)
    if lod:
        return
    faces = []
    for i in range(1, 10):
        (p, _), (q, _) = line[i], line[i + 1]
        d = unit(sub(q, p))
        m = (d[1], -d[0], 0.0)
        for t in (0.25, 0.75):
            c = add(mix(p, q, t), m, 0.0008)
            faces += [([add(add(c, d, u), (0, 0, 1), e*0.0180 + v) for u, v in ((-0.0036, -0.0007), (0.0036, -0.0007), (0.0036, 0.0007), (-0.0036, 0.0007))], add(c, m, -0.05), None) for e in (1, -1)]
    solid(a, faces, THREAD)
    for t, r in ((0.15, 0.0021), (0.55, 0.0021), (0.98, 0.0014)):                               # two holes, and the one he made
        (p, m), q = line[8], line[9][0]
        d = unit(sub(q, p))
        c = add(mix(p, q, t), (d[1], -d[0], 0.0), 0.0009)
        solid(a, [([add(add(c, d, x), (0, 0, 1), y) for x, y in disc(0.0, 0.0, r, 5)], add(c, m, -0.05), None)], SLOT)
    for y in (0.1560, -0.1560):
        slab(a, ((b - 0.0880, y, 0.0500), (0, 0, 1), (0, 1, 0), (-1, 0, 0)), 0.0530, 0.0180, 0.0080, CHROME, 0.0030)
    slab(a, ((b - 0.0880, -0.0300, 0.0500), (0, 0, 1), (0, 1, 0), (-1, 0, 0)), 0.0500, 0.1800, 0.0036, BAIZE, 0.0030)
    turned(a, (b - 0.0600, 0.1745, 0.0400), (0, 0, 1), ((0.0, 0.0105), (0.0090, 0.0105)), 10, CHROME, pick=lambda i, k: CHROME3 if k % 2 else CHROME2)              # takes the strap up. He does not need it
    turned(a, (b - 0.0875, 0.1240, 0.0720), (-1, 0, 0), ((0.0, 0.0078), (0.0060, 0.0074), (0.0072, 0.0050)), 8, CHROME, (False, True), lambda i, k: CHROME3 if i else CHROME2)      # lets the air out without a word
    turned(a, (b - 0.0240, 0.1745, 0.1050), (0, 1, 0), ((0.0, 0.0052), (0.0040, 0.0044)), 6, CHROME, (False, True))
    edge = lambda d0, d1, y0, y1: ([(b - d0, y0, 0.1644), (b - d1, y0, 0.1644), (b - d1, y1, 0.1644), (b - d0, y1, 0.1644)], (b, 0.0, 0.0), None)
    solid(a, [edge(0.0110, 0.0534, 0.1454, 0.1478), edge(0.0110, 0.0534, -0.1478, -0.1454), edge(0.0110, 0.0134, -0.1454, 0.1454)], CHROME3)
    for d in (0.0165, 0.0466):
        for y in (0.1390, -0.1390):
            turned(a, (b - d, y, 0.1630), (0, 0, 1), ((-0.0010, 0.0028), (0.0016, 0.0023)), 5, CHROME2, (False, True))
    for z in (0.0300, 0.1370):
        turned(a, (b - 0.0440, -0.1745, z), (0, -1, 0), ((0.0, 0.0090), (0.0105, 0.0075)), 8, RUBBER, (False, True))


def worn(y, deg, off):
    """A point off hector's jacket and the way out of it, in the box's own coordinates."""
    v = unit(sub(on(CHEST, y + 0.012, deg), on(CHEST, y - 0.012, deg)))
    n = unit(cross(v, sub(on(CHEST, y, deg + 6), on(CHEST, y, deg - 6))))
    return sub(add(on(CHEST, y, deg), n, off), HANG), n


def straps(a, lod):
    """The one strap he can still get on: over the right shoulder, across his back and out under the plaster arm to the foot of the case."""
    a.part('straps', (0.0, 0.0, 0.0))
    line = [((0.0660, 0.1580, -0.0060), (0.0, 0.2, 0.98)), ((0.0690, 0.1720, -0.0120), (0.0, 0.5, 0.87)), ((0.0900, 0.1900, -0.0350), (0.1, 0.7, 0.7))]
    line += [worn(*r) for r in ((1.400, 57, 0.0180), (1.424, 46, 0.0130), (1.441, 30, 0.0110), (1.4475, 4, 0.0100), (1.441, -24, 0.0100), (1.418, -48, 0.0100), (1.380, -57, 0.0100), (1.330, -69, 0.0100), (1.275, -82, 0.0100), (1.220, -96, 0.0100),
                                (1.170, -112, 0.0100), (1.130, -130, 0.0100), (1.100, -149, 0.0100), (1.078, -168, 0.0100), (1.062, -187, 0.0100), (1.050, -206, 0.0100), (1.042, -225, 0.0110), (1.037, -243, 0.0130))]
    line += [((-0.0120, -0.1680, -0.0180), (0.0, -0.1, 1.0)), ((0.0260, -0.1640, -0.0060), (0.0, -0.3, 0.95))]
    ribbon(a, line[::2] if lod else line, 0.0360, 0.0045, HIDE, pick=lambda i, k: HIDE3 if k == 2 else HIDE2 if k != 0 or i % 4 == 1 else HIDE)
    pad = [worn(1.424, 46, 0.0185), worn(1.441, 30, 0.0170), worn(1.4475, 4, 0.0165), worn(1.441, -24, 0.0165), worn(1.418, -48, 0.0160)]
    ribbon(a, pad[::2] if lod else pad, (0.0420, 0.0550, 0.0420) if lod else (0.0400, 0.0520, 0.0550, 0.0520, 0.0400), 0.0110, INKY, pick=lambda i, k: INKY2 if (i + k) % 2 else INKY)
    p, n = line[12]
    d = unit(sub(line[13][0], line[11][0]))
    fr = (p, cross(d, n), d, n)
    slab(a, fr, 0.0480, 0.0300, 0.0036, CHROME)
    c = add(mix(line[10][0], line[11][0], 0.35), n, 0.0010)                                       # a bicycle reflector, so the road can find him from behind as well
    turned(a, c, line[10][1], ((-0.0030, 0.0165), (0.0045, 0.0165), (0.0065, 0.0130)) if lod == 0 else ((-0.0030, 0.0165), (0.0060, 0.0145)), (8, 6)[lod], AMBER, (False, True), lambda i, k: AMBER if lod or i else CHROME2)
    if lod == 0:
        decal(a, fr, [(((-0.0170, -0.0085), (0.0170, -0.0085), (0.0170, 0.0085), (-0.0170, 0.0085)), 0.0044, HIDE3), (((-0.0020, -0.0130), (0.0020, -0.0130), (0.0014, 0.0120), (-0.0014, 0.0120)), 0.0056, CHROME3)])


def squeezebox(a, lod):
    a.asset('squeezebox', lod)
    treble(a, lod)
    pleats(a, lod)
    bass(a, lod)
    straps(a, lod)


# ----------------------------------------------------------------------------
# denisebag. Navy with a yellow line round it, which is her coat the other way about. It shuts with a click you could navigate by
# ----------------------------------------------------------------------------
NAVY, NAVY2, NAVY3, ROUTE, SIGN = (0x1A2946, 'paint'), (0x25385C, 'paint'), (0x3D5484, 'paint'), (0xFFCA1C, 'paint'), (0xF5F3EB, 'paint')
GILT, GILT2, GILT3 = (0xE2AE3C, 'metal'), (0xB98724, 'metal'), (0xF6D77C, 'metal')


def hoop(a, c, axis, R, r, n, m, key, pick=None):
    """A ring: n round it, m round the wire."""
    axis = unit(axis)
    e = unit(cross(axis, (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (0.0, 0.0, 1.0)))
    f, loops = cross(axis, e), []
    for j in range(n + 1):
        u = add(mix((0.0, 0.0, 0.0), e, cos(tau*(j % n)/n)), f, sin(tau*(j % n)/n))
        loops.append([add(add(c, u, R + r*cos(tau*(k + 0.5)/m)), axis, r*sin(tau*(k + 0.5)/m)) for k in range(m)])
    skin(a, loops, key, pick=pick)


def denisebag(a, lod):
    a.asset('denisebag', lod)
    levels = ((-0.3000, 0.0980, 0.2360, 0.0120), (-0.2965, 0.1060, 0.2440, 0.0140), (-0.2600, 0.1050, 0.2420, 0.0160), (-0.2100, 0.0920, 0.2300, 0.0180), (-0.1650, 0.0700, 0.2120, 0.0180), (-0.1350, 0.0400, 0.1980, 0.0140), (-0.1260, 0.0180, 0.1880, 0.0080))
    box = lambda i: [(x, levels[i][0], z) for x, z in (cut if lod else soft)(*levels[i][1:])]
    arch = [(0.0, y, z) for y, z in ((-0.1180, -0.0600), (-0.0800, -0.0630), (-0.0420, -0.0590), (-0.0140, -0.0480), (-0.0010, -0.0340), (0.0, 0.0), (-0.0010, 0.0340), (-0.0140, 0.0480), (-0.0420, 0.0590), (-0.0800, 0.0630), (-0.1180, 0.0600))]
    if lod:
        skin(a, [box(i) for i in (1, 2, 4, 6)], NAVY, (True, True), lambda i, k: NAVY2 if k % 2 or i == 2 else NAVY)
        for k0, k1 in ((0, 1), (4, 5)):
            tube(a, [box(i)[k0] for i in (6, 4, 1)] + [box(i)[k1] for i in (1, 4, 6)], 0.0034, 3, ROUTE, (False, False))
        a.box((0.0, -0.1240, 0.0), (0.0240, 0.0110, 0.1960), *GILT)
        tube(a, [arch[i] for i in (0, 2, 4, 6, 8, 10)], 0.0092, 4, NAVY2, (False, False))
        for q in (1, -1):
            hoop(a, (q*0.0058, -0.1095, -q*0.0100), (1, 0, 0), 0.0135, 0.0036, 6, 3, GILT)
            turned(a, (q*0.0058, -0.0978, -q*0.0032), (0, 1, 0), ((-0.0060, 0.0030), (0.0, 0.0074), (0.0060, 0.0030)), 4, GILT3)
        solid(a, [([(0.0480, -0.2140, 0.0920), (0.0480, -0.2140, 0.0420), (0.0410, -0.1840, 0.0420), (0.0410, -0.1840, 0.0920)], (0.0, -0.21, 0.066), None)], SIGN)
        return
    skin(a, [box(i) for i in range(7)], NAVY, (True, True), lambda i, k: NAVY if i == 0 else NAVY3 if k % 3 == 1 and i in (2, 3) else NAVY2 if k % 3 or (i == 3 and k in (0, 6)) else NAVY)
    for k0, k1 in ((0, 1), (6, 7)):                                                             # piping, down one side, along and up the other. The road home
        tube(a, [box(i)[k0] for i in (6, 5, 4, 3, 2, 1)] + [box(i)[k1] for i in (1, 2, 3, 4, 5, 6)], 0.0027, 4, ROUTE, (False, False))
    for q in (1, -1):                                                                          # two halves of a frame, two rings, two gilt berries that have to pass each other to let you in
        tube(a, [(q*0.0062, y, z) for y, z in ((-0.1600, -0.1010), (-0.1360, -0.0975), (-0.1262, -0.0880), (-0.1240, 0.0), (-0.1262, 0.0880), (-0.1360, 0.0975), (-0.1600, 0.1010))], 0.0060, 6, GILT, pick=lambda i, k: GILT3 if k % 3 == 1 else GILT)
        hoop(a, (q*0.0058, -0.1095, -q*0.0100), (1, 0, 0), 0.0135, 0.0030, 12, 5, GILT, lambda i, k: GILT3 if (i + k) % 4 == 0 else GILT2 if k == 2 else GILT)
        turned(a, (q*0.0058, -0.0978, -q*0.0032), (0, 1, 0), ((-0.0064, 0.0022), (-0.0040, 0.0054), (0.0, 0.0068), (0.0040, 0.0054), (0.0064, 0.0022)), 7, GILT, pick=lambda i, k: GILT3 if i > 1 and k % 2 else GILT)
        turned(a, (0.0, -0.0990, q*0.0620), (0, -1, 0), ((0.0, 0.0072), (0.0030, 0.0088), (0.0180, 0.0088), (0.0240, 0.0064)), 8, GILT, pick=lambda i, k: GILT2 if i == 1 and k % 2 else GILT)
        for x in (0.0360, -0.0360):
            turned(a, (x, -0.2995, q*0.1000), (0, -1, 0), ((0.0, 0.0070), (0.0055, 0.0052)), 6, GILT2, (False, True))
    tube(a, arch, (0.0062, 0.0070, 0.0082, 0.0090, 0.0094, 0.0096, 0.0094, 0.0090, 0.0082, 0.0070, 0.0062), 8, NAVY, (False, False), pick=lambda i, k: ROUTE if k == 1 and 1 < i < 8 else NAVY2 if k in (0, 2) else NAVY)
    # a luggage label, on the side that faces the road. One arrow, and it means it
    tube(a, [(0.0070, -0.1120, 0.0680), (0.0230, -0.1460, 0.0690), (0.0385, -0.1790, 0.0690)], 0.0016, 3, GILT2, (False, False))
    fr = ((0.0452, -0.2020, 0.0690), (0.0, 0.0, 1.0), (-0.2370, 0.9715, 0.0), (0.9715, 0.2370, 0.0))
    slab(a, fr, 0.0560, 0.0440, 0.0034, GILT2, 0.0020)
    decal(a, fr, [([(x, y) for x, y in cut(0.0490, 0.0370, 0.0040)], 0.0041, SIGN), (((0.0060, -0.0130), (0.0120, -0.0130), (0.0120, 0.0070), (0.0060, 0.0070)), 0.0048, NAVY), (((0.0060, 0.0070), (0.0060, 0.0010), (-0.0070, 0.0010), (-0.0070, 0.0070)), 0.0048, NAVY), (((-0.0060, 0.0130), (-0.0060, -0.0050), (-0.0170, 0.0040)), 0.0048, NAVY)])


# ----------------------------------------------------------------------------
# ripple. Keith, two litres, family size
# ----------------------------------------------------------------------------
TUB, TUB2, LID, LID2, STICKER, ELASTIC = (0xF1EDE2, 'paint'), (0xE1DBCB, 'paint'), (0xF6F2E8, 'paint'), (0xE6E0D1, 'paint'), (0xFFD12E, 'paint'), (0xB4242C, 'rubber')
CARD, CARD2, FADED, FADED2, PALE, BERRY, BERRY2, BERRY3, SEPAL, CREAMY, MASKING, MASKING2, ASHES, ASHES2 = 0xEFE5D2, 0xDDD0B8, 0xC24A59, 0xB03E50, 0xE6A5A3, 0xA83A52, 0x8D2A42, 0xC8667C, 0x74845A, 0xFBF6EA, 0xE4D5A8, 0xD6C592, 0xBFBAB0, 0xADA79C
WORDS = (0.0470, 0.0280, 0.0620)                                                                # half width, foot and head of the space for the words


def wall(y):
    """Width, depth and corner of the tub at height y. It leans out 6.1 degrees, so they stack."""
    t = (y - 0.0100)/0.0700
    return 0.1700 + 0.0150*t, 0.1100 + 0.0150*t, 0.0250 + 0.0030*t


def wrap(f, y, h, lod):
    """Point on the side of the tub. f goes once round its facets from the +X end by way of the front, and the whole part of it is the facet."""
    w, d, r = wall(y)
    pts, i = (cut if lod else soft)(w + 2*h, d + 2*h, r + h), floor(f)
    p, q, t = pts[i % len(pts)], pts[(i + 1) % len(pts)], f - i
    return (p[0] + (q[0] - p[0])*t, y, p[1] + (q[1] - p[1])*t)


def facing(k):
    """Frames on one flat side of the tub: 0 front, 1 the +X end, 2 back, 3 the -X end. Ask for metres to the reader's right of the middle, height and lift."""
    out, u = ((0.0, 0.0, 1.0), (1.0, 0.0, 0.0), (0.0, 0.0, -1.0), (-1.0, 0.0, 0.0))[k], ((-1.0, 0.0, 0.0), (0.0, 0.0, 1.0), (1.0, 0.0, 0.0), (0.0, 0.0, -1.0))[k]
    v, n = unit(add((0.0, 1.0, 0.0), out, 0.1071)), unit(add(out, (0.0, 1.0, 0.0), -0.1071))
    return lambda x, y, h: (add(add((0.0, y, 0.0), u, x), out, wall(y)[0 if k % 2 else 1]/2 + h), u, v, n)


def raspberry(a, fr, k, turn=0.0):
    """Seven snips of red paper and three of green."""
    spots = [(0.0, 0.0)] + [(0.0041*k*cos(tau*j/6 + turn), 0.0045*k*sin(tau*j/6 + turn)) for j in range(6)]
    shapes = [(disc(x, y, 0.0027*k, 5, turn + j), 0.0014 if j == 0 else 0.0004 + 0.0005*(j % 2), (BERRY3, BERRY, BERRY2, BERRY, BERRY3, BERRY2, BERRY)[j]) for j, (x, y) in enumerate(spots)]
    for j, t in enumerate((-0.6, 0.1, 0.8)):
        c, s = cos(1.571 + t + turn), sin(1.571 + t + turn)
        shapes.append((((0.0050*k*c - 0.0018*k*s, 0.0050*k*s + 0.0018*k*c), (0.0050*k*c + 0.0018*k*s, 0.0050*k*s - 0.0018*k*c), (0.0104*k*c, 0.0104*k*s)), 0.0014 + 0.0004*(j == 1), SEPAL))
    decal(a, fr, shapes)


def ripple(a, lod):
    a.asset('ripple', lod)
    ring = lambda y, w, d, r: [(x, y, z) for x, z in (cut if lod else soft)(w, d, r)]
    if lod:
        skin(a, [ring(0.0, 0.1640, 0.1040, 0.0220), ring(0.0815, 0.1850, 0.1250, 0.0270), ring(0.0830, 0.1790, 0.1190, 0.0250)], TUB, (True, False), lambda i, k: TUB2 if k % 2 else TUB)
        skin(a, [ring(0.0830, 0.1790, 0.1190, 0.0250), ring(0.0570, 0.1745, 0.1145, 0.0245)], TUB2, inward=True)
        solid(a, [(ring(0.0575, 0.1745, 0.1145, 0.0245), (0.0, 0.0, 0.0), None)], ASHES)
    else:
        skin(a, [ring(0.0000, 0.1560, 0.0960, 0.0200), ring(0.0030, 0.1660, 0.1060, 0.0240), ring(0.0100, 0.1700, 0.1100, 0.0250), ring(0.0800, 0.1850, 0.1250, 0.0280), ring(0.0804, 0.1915, 0.1315, 0.0300),
                 ring(0.0836, 0.1915, 0.1315, 0.0300), ring(0.0840, 0.1880, 0.1280, 0.0288), ring(0.0841, 0.1800, 0.1200, 0.0260)], TUB, (True, False), lambda i, k: TUB2 if i < 2 or (i == 2 and k % 3) else TUB)
        skin(a, [ring(0.0841, 0.1800, 0.1200, 0.0260), ring(0.0560, 0.1745, 0.1145, 0.0245)], TUB2, inward=True)
        heap = [ring(0.0560, 0.1745, 0.1145, 0.0245), [(x, y + 0.0016*sin(3.7*k), z) for k, (x, y, z) in enumerate(ring(0.0585, 0.1120, 0.0660, 0.0180))], ring(0.0606, 0.0460, 0.0260, 0.0080)]
        skin(a, heap, ASHES, (False, True), lambda i, k: ASHES2 if (2*i + k) % 3 == 0 else ASHES)      # he was a big man
    # the sleeve. Somebody drew this in 1983 with scissors
    n = 8 if lod else 12
    if lod:
        skin(a, [[wrap(k, y, 0.0012, lod) for k in range(n)] for y in (0.0130, 0.0740)], CARD)
    else:
        skin(a, [[wrap(k, y, h, lod) for k in range(n)] for y, h in ((0.0126, 0.0001), (0.0130, 0.0012), (0.0740, 0.0012), (0.0744, 0.0001))], CARD, pick=lambda i, k: CARD2 if i != 1 or k in (7, 8) else CARD)
    run = [0.0]
    for k in range(n):
        d = sub(wrap(k + 1, 0.0450, 0.0, lod), wrap(k, 0.0450, 0.0, lod))
        run.append(run[-1] + sqrt(dot(d, d)))
    stops = [k + j/m for k, m in enumerate((2, 1, 4, 1, 2, 1, 4, 1) if lod else (4, 1, 1, 9, 1, 1, 4, 1, 1, 9, 1, 1)) for j in range(m)] + [n]
    once = [(run[min(floor(f), n - 1)] + (f - min(floor(f), n - 1))*(run[min(floor(f), n - 1) + 1] - run[min(floor(f), n - 1)]))/run[-1] for f in stops]
    snip = [0.0 if lod or i in (0, len(stops) - 1) else 0.0011*(7*i % 5 - 2) for i in range(len(stops))]                          # not a steady hand
    crest = [0.0385 + 0.0120*sin(tau*(2*s + 0.08)) + 0.0040*sin(tau*(5*s + 0.30)) + e for s, e in zip(once, snip)]
    tide = [(c + 0.0034, c + 0.0098 + 0.0036*sin(tau*(3*s + 0.20)) - 0.5*e) for c, s, e in zip(crest, once, snip)]
    faces = []
    for i, (f, g) in enumerate(zip(stops, stops[1:])):
        strips = [(0.0140, 0.0140, crest[i], crest[i + 1], FADED2 if i % 4 == 1 and lod == 0 else FADED)] + ([] if lod else [(tide[i][0], tide[i + 1][0], tide[i][1], tide[i + 1][1], PALE)])
        for y0, y1, y2, y3, key in strips:
            quad = [wrap(f, y0, 0.0021, lod), wrap(g, y1, 0.0021, lod), wrap(g, y3, 0.0021, lod), wrap(f, y2, 0.0021, lod)]
            c = (0.0, centre(quad)[1], 0.0)
            faces += [(p, c, key) for p in proud(quad, c)]
    solid(a, faces, FADED)
    front, (w, y0, y1) = facing(0), WORDS
    space = lambda e, h: [front(x, y, h)[0] for x, y in ((-w - e, y0 - e), (w + e, y0 - e), (w + e, y1 + e), (-w - e, y1 + e))]
    solid(a, [(space(0.0, 0.0040), (0.0, 0.045, 0.0), CREAMY)] + ([] if lod else [(space(0.0030, 0.0030), (0.0, 0.045, 0.0), FADED2)]), CREAMY)                   # the words go here
    if lod == 0:
        for k, x, y, size, turn in ((0, -0.0520, 0.0640, 1.15, 0.3), (0, 0.0500, 0.0270, 1.30, -0.4), (0, 0.0565, 0.0420, 0.90, 0.5), (1, -0.0140, 0.0600, 1.10, 0.2), (3, 0.0150, 0.0300, 1.20, -0.3), (2, 0.0500, 0.0610, 1.15, 0.4), (2, -0.0530, 0.0600, 1.00, -0.2)):
            raspberry(a, facing(k)(x, y, 0.0044 if k == 0 else 0.0026), size, turn)
        for k, x, y in ((0, -0.0530, 0.0270), (1, 0.0170, 0.0270), (3, -0.0160, 0.0610)):       # and cream
            decal(a, facing(k)(x, y, 0.0040 if k == 0 else 0.0025), [(disc(u, v, r, 7, 0.4*u*900), 0.0003, CREAMY) for u, v, r in ((0.0, 0.0, 0.0062), (0.0062, 0.0018, 0.0042), (-0.0050, 0.0034, 0.0040))])
        back = facing(2)(-0.0200, 0.0350, 0.0026)
        bars = [(-0.0170 + 0.0030*j + 0.0006*(j*j % 3), 0.0007 + 0.0004*(3*j % 4)) for j in range(11)]
        decal(a, back, [(((-0.0220, -0.0130), (0.0220, -0.0130), (0.0220, 0.0130), (-0.0220, 0.0130)), 0.0002, CREAMY)] + [(((x - t, -0.0100), (x + t, -0.0100), (x + t, 0.0100), (x - t, 0.0100)), 0.0008, 0x2A2526) for x, t in bars])
        decal(a, facing(2)(0.0280, 0.0350, 0.0026), [(((-0.0170, -0.0130), (0.0170, -0.0130), (0.0170, 0.0130), (-0.0170, 0.0130)), 0.0002, CREAMY)] + [(((-0.0140, y), (-0.0140 + l, y), (-0.0140 + l, y + 0.0016), (-0.0140, y + 0.0016)), 0.0008, 0x8C8078) for y, l in ((0.0085, 0.0280), (0.0045, 0.0230), (0.0005, 0.0280), (-0.0035, 0.0180), (-0.0075, 0.0260), (-0.0112, 0.0120))])
    # the lid
    a.part('lid', (0.0, 0.0840, -0.0680))
    if lod:
        skin(a, [ring(0.0815, 0.1965, 0.1365, 0.0300), ring(0.0930, 0.1965, 0.1365, 0.0300), ring(0.0943, 0.1890, 0.1290, 0.0280)], LID, (False, True), lambda i, k: LID2 if k % 2 else LID)
    else:
        skin(a, [ring(0.0815, 0.1955, 0.1355, 0.0310), ring(0.0850, 0.1972, 0.1372, 0.0318), ring(0.0915, 0.1972, 0.1372, 0.0318), ring(0.0940, 0.1930, 0.1330, 0.0300), ring(0.0943, 0.1800, 0.1200, 0.0255)], LID, pick=lambda i, k: LID2 if i == 0 or (i < 3 and k % 3) else LID)
        skin(a, [ring(0.0943, 0.1800, 0.1200, 0.0255), ring(0.0918, 0.1770, 0.1170, 0.0245)], LID2, inward=True)
        skin(a, [ring(0.0816, 0.1925, 0.1325, 0.0300), ring(0.0895, 0.1925, 0.1325, 0.0300)], LID2, inward=True)
        solid(a, [(ring(0.0918, 0.1770, 0.1170, 0.0245), (0.0, 0.0, 0.0), None), (ring(0.0895, 0.1925, 0.1325, 0.0300), (0.0, 1.0, 0.0), LID2)], LID)
        for s in (1, -1):                                                                      # two corners to click it off by
            slab(a, ((s*0.0885, 0.0845, s*0.0585), (0.7071, 0.0, -0.7071), (0.0, 1.0, 0.0), (s*0.7071, 0.0, s*0.7071)), 0.0250, 0.0056, 0.0075, LID, 0.0025)
    top = 0.0943 if lod else 0.0918
    lay_ = lambda x, z, t: ((x, top, z), (-cos(t), 0.0, sin(t)), (-sin(t), 0.0, -cos(t)), (0.0, 1.0, 0.0))                       # read from the front, looking down
    tape = [(((-0.0480, -0.0110), (0.0470, -0.0110), (0.0470, 0.0110), (-0.0480, 0.0110)), 0.0007, MASKING)]
    if lod == 0:                                                                                # torn off with her teeth
        tape += [(((-0.0480, -0.0110), (-0.0480, -0.0020), (-0.0512, -0.0070)), 0.0007, MASKING2), (((-0.0480, -0.0020), (-0.0480, 0.0110), (-0.0503, 0.0050)), 0.0007, MASKING), (((0.0470, -0.0110), (0.0470, 0.0010), (0.0498, -0.0060)), 0.0007, MASKING), (((0.0470, 0.0010), (0.0470, 0.0110), (0.0506, 0.0075)), 0.0007, MASKING2)]
    decal(a, lay_(0.0040, 0.0260, 0.05), tape)
    decal(a, lay_(-0.0480, -0.0320, -0.16), [(((-0.0190, -0.0115), (0.0190, -0.0115), (0.0190, 0.0115), (-0.0190, 0.0115)), 0.0007, STICKER)] + ([] if lod else [(((-0.0160, y), (-0.0160 + l, y), (-0.0160 + l, y + h), (-0.0160, y + h)), 0.0013, 0x2A2526) for y, l, h in ((0.0050, 0.0320, 0.0026), (-0.0030, 0.0200, 0.0050), (-0.0085, 0.0270, 0.0020))]))
    # one red elastic band, dropped by a postman
    a.part('band', (0.0, 0.0, -0.0080))
    path = [(0.0, -0.0006), (0.0775, -0.0006), (0.0850, 0.0022), (0.0900, 0.0130), (0.0966, 0.0760), (0.1000, 0.0838), (0.1000, 0.0918), (0.0950, 0.0956)]
    path = path[::2] + path[-1:] if lod else path
    path += [(-x, y) for x, y in path[::-1]]                                                    # up the +X end, over the lid, down the other and back to where it started
    line = []
    for i, (x, y) in enumerate(path):
        p, q = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        d = unit((q[0] - p[0], q[1] - p[1], 0.0))
        line.append(((x, y, -0.0080), (d[1], -d[0], 0.0)))
    ribbon(a, line, 0.0060, 0.0014, ELASTIC, (False, False), lambda i, k: OPEN if k == 2 else ELASTIC)


# ----------------------------------------------------------------------------
# scoop. His. Twenty-six winters of the A9 went out over that lip, and there is one trip left in it
# ----------------------------------------------------------------------------
COUNCIL, COUNCIL2, ZINC, ZINC2, SCOURED, SCOURED2, RUST, SALT, ASHWOOD, ASHWOOD2, TWINE, GRITS = 0xE0672B, 0xC04F1C, (0x8C9694, 'metal'), (0x757F7E, 'metal'), (0xB4BCB8, 'metal'), (0x9FA8A5, 'metal'), 0x8A4A2B, 0xE9E3D5, 0xB88D58, 0x9B7446, 0xD5BC82, 0xB28564
SECTION = ((-0.0660, 0.0240), (-0.0672, 0.0000), (-0.0590, -0.0225), (-0.0370, -0.0365), (0.0, -0.0410), (0.0370, -0.0365), (0.0590, -0.0225), (0.0672, 0.0000), (0.0660, 0.0240))
NOSE, HEEL = (0.1870, 0.2090, 0.2380, 0.2580, 0.2650, 0.2580, 0.2380, 0.2090, 0.1870), 0.0770         # where each line of the trough ends, and where they all start


def scoop(a, lod):
    a.asset('scoop', lod)
    lines, along = (range(0, 9, 2), (0.0, 1.0)) if lod else (range(9), (0.0, 0.30, 0.65, 1.0))
    point = lambda k, f, inside: (SECTION[k][0]*(0.973 if inside else 1.0), SECTION[k][1] + (0.0018*min(1.0, max(0.0, -SECTION[k][1]/0.030)) if inside else 0.0), HEEL + (0.0016 if inside and f == 0 else 0.0) + f*(NOSE[k] - HEEL))
    skins = [[[point(k, f, inside) for k in lines] for f in along] for inside in (False, True)]
    painted = lambda i, k: (COUNCIL2 if k in (2, 5) else COUNCIL) if i == 0 else (COUNCIL if k in (0, 6) else COUNCIL2 if k in (1, 7) else ZINC if k in (3, 4) else ZINC2) if i == 1 else (RUST if k in (0, 7) else ZINC2 if k % 2 else ZINC)
    faces = []
    for inside, rows in zip((False, True), skins):
        for i, (p, q) in enumerate(zip(rows, rows[1:])):
            for k in range(len(p) - 1):
                quad = [p[k], p[k + 1], q[k + 1], q[k]]
                m = centre(quad)
                c = (0.0, 0.0100, m[2])
                tone = (SALT if i == 0 and k in (3, 4) else SCOURED2 if (i + k) % 2 else SCOURED) if inside else (COUNCIL if k % 3 == 0 else ZINC) if lod else painted(i, k)
                faces += [(f, add(m, sub(m, c)) if inside else c, tone) for f in proud(quad, c)]
    outer, inner = skins
    faces += [(outer[0], (0.0, 0.0, 1.0), COUNCIL), (inner[0], (0.0, 0.0, -1.0), SCOURED2)]       # the plate at the heel
    if lod:
        solid(a, faces, ZINC)
        tube(a, [(-0.0660, 0.0250, 0.1870), (-0.0660, 0.0260, 0.0790), (0.0660, 0.0260, 0.0790), (0.0660, 0.0250, 0.1870)], 0.0042, 3, ZINC2, (False, False))
        turned(a, (0.0, 0.0, 0.0790), (0, 0, -1), ((0.0, 0.0230), (0.0150, 0.0140), (0.0220, 0.0150), (0.1320, 0.0140)), 5, ASHWOOD, (False, True), lambda i, k: COUNCIL2 if i == 0 else COUNCIL if (i + k) % 3 == 0 else ASHWOOD)
        return
    faces += [([outer[-1][k], outer[-1][k + 1], inner[-1][k + 1], inner[-1][k]], (0.0, 0.0, 0.1100), SCOURED) for k in range(8)]
    # what is left of the orange, and what has got through it
    def chip(k, corners, tone, h=0.0006):
        pts = []
        for t, f in corners:
            p = mix(point(k, f, False), point(k + 1, f, False), t)
            pts.append(add(p, unit(sub(p, (0.0, 0.0100, p[2]))), h))
        return pts, (0.0, 0.0100, centre(pts)[2]), tone
    faces += [chip(*c) for c in ((3, ((0.1, 0.30), (0.9, 0.30), (0.7, 0.41), (0.3, 0.37)), COUNCIL), (4, ((0.0, 0.30), (0.6, 0.30), (0.3, 0.45)), COUNCIL), (2, ((0.2, 0.30), (1.0, 0.30), (0.9, 0.39), (0.5, 0.48), (0.2, 0.43)), COUNCIL), (5, ((0.1, 0.30), (0.8, 0.30), (0.6, 0.52)), COUNCIL),
                                 (0, ((0.2, 0.65), (0.9, 0.65), (0.8, 0.74), (0.4, 0.80)), COUNCIL), (6, ((0.3, 0.65), (0.9, 0.65), (0.5, 0.78)), COUNCIL), (7, ((0.1, 0.65), (0.6, 0.65), (0.5, 0.71), (0.2, 0.75)), COUNCIL2),
                                 (3, ((0.2, 0.05), (0.7, 0.03), (0.8, 0.15), (0.4, 0.20)), ZINC2), (0, ((0.3, 0.10), (0.7, 0.13), (0.6, 0.23), (0.35, 0.20)), RUST), (6, ((0.2, 0.36), (0.6, 0.34), (0.7, 0.47), (0.3, 0.52)), ZINC2), (1, ((0.3, 0.44), (0.8, 0.40), (0.7, 0.56)), RUST), (5, ((0.4, 0.06), (0.8, 0.11), (0.5, 0.20)), RUST))]
    solid(a, faces, ZINC)
    # the edge, rolled so it would not have his fingers
    roll = [(0.0655, 0.0245, 0.1900), (0.0660, 0.0250, 0.1530), (0.0660, 0.0250, 0.1150), (0.0655, 0.0255, 0.0870), (0.0590, 0.0265, 0.0785), (0.0300, 0.0272, 0.0774)]
    tube(a, roll + [(-x, y, z) for x, y, z in roll[::-1]], 0.0039, 5, ZINC, pick=lambda i, k: RUST if (5*i + 3*k) % 11 == 0 else COUNCIL if 3 <= i <= 7 and k % 2 else ZINC2 if k == 2 else ZINC)
    for x in (-0.0170, 0.0170):                                                                # two ribs pressed in the floor of it
        z0, z1, y = 0.0910, 0.2260, -0.0378
        sides = [[(x + s*0.0042, y, z0), (x, y + 0.0038, z0 + 0.010), (x, y + 0.0038, z1 - 0.010), (x + s*0.0042, y, z1)] for s in (1, -1)]
        tips = [[(x + 0.0042, y, z), (x - 0.0042, y, z), (x, y + 0.0038, z + e)] for z, e in ((z0, 0.010), (z1, -0.010))]
        solid(a, [(pts, (x, y - 0.0100, 0.1585), None) for pts in sides + tips], SCOURED)
    turned(a, (0.0, 0.0, 0.0780), (0, 0, -1), ((0.0, 0.0260), (0.0030, 0.0250), (0.0110, 0.0158), (0.0290, 0.0150)), 9, COUNCIL2, (False, True), lambda i, k: RUST if (i + k) % 5 == 0 else COUNCIL2 if i else COUNCIL)
    for x, y in ((0.0190, 0.0110), (-0.0190, 0.0110), (0.0, -0.0220)):
        turned(a, (x, y, 0.0732), (0, 0, -1), ((-0.0010, 0.0042), (0.0024, 0.0034)), 5, ZINC2, (False, True))
        turned(a, (x, y, 0.0784), (0, 0, 1), ((-0.0010, 0.0046), (0.0020, 0.0036)), 5, SCOURED2, (False, True))
    # the grip. Painted by the council, repainted by the council, and then just held
    turned(a, (0.0, 0.0, 0.0530), (0, 0, -1), ((0.0, 0.0128), (0.0060, 0.0142), (0.0360, 0.0158), (0.0720, 0.0152), (0.0940, 0.0140), (0.1010, 0.0150), (0.1060, 0.0112)), 9, ASHWOOD, (True, True), lambda i, k: COUNCIL if i in (0, 4, 5) and (i + k) % 4 else ASHWOOD2 if (3*i + k) % 4 == 0 else COUNCIL2 if i == 3 and k in (1, 5) else ASHWOOD)
    loop = [(0.0, 0.0, -0.0520), (0.0040, -0.0060, -0.0590), (0.0080, -0.0240, -0.0690), (0.0030, -0.0420, -0.0740), (-0.0050, -0.0400, -0.0720), (-0.0060, -0.0210, -0.0660), (-0.0030, -0.0050, -0.0580), (0.0, 0.0, -0.0520)]
    tube(a, loop, 0.0015, 3, TWINE, (False, False))                                            # the nail it hung on is still in the shed
    for x, z, r, t in ((-0.0200, 0.0840, 0.0042, 0.3), (-0.0120, 0.0900, 0.0032, 1.1), (0.0060, 0.0835, 0.0038, 2.0), (0.0240, 0.0870, 0.0044, 0.8), (0.0310, 0.0970, 0.0030, 1.7), (-0.0310, 0.0930, 0.0034, 2.6)):
        turned(a, (x, 0.1250*abs(x) - 0.0396, z), (0.2*sin(t), 1.0, 0.2*cos(t)), ((0.0, r), (0.9*r, 0.55*r)), 4, GRITS, (False, True), lambda i, k, t=t: SALT if k == int(3*t) % 4 else GRITS)


def create(a):
    for lod in (0, 1):
        squeezebox(a, lod)
        denisebag(a, lod)
        ripple(a, lod)
        scoop(a, lod)
