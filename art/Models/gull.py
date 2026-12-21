"""Hard Shoulder FM · group 75 · off the pier. One adult herring gull, flying and standing.

Game axes, metres: +Y up, +Z the way the bill points, +X the bird's right. Every part is authored in place on the unposed
bird, so the pivots below are absolute points.

  gull       levels 0 1 2   body, head, armR, armL, tipR, tipL   origin in the torso at wing height, in a level glide
  quaygull   levels 0 1     body, head                           origin on the floor between the feet, standing

FAMILY   body is the root of both. head, armR and armL are siblings, children of body. tipR is a child of armR and tipL a
         child of armL: turn the tip about its wrist first, then the pair about the shoulder.
AXES     A positive turn about +Z takes +X towards +Y, about +X takes +Y towards +Z, about +Y takes +Z towards +X.
  flap   arms about +Z. Up is positive on the right wing and negative on the left. Joined from 26 degrees down to 41 up.
  wrist  tips about +Z, same signs, joined to 27 degrees either way. A few degrees about +X twist the hand, + is nose down.
  nod    head about +X, positive puts the bill down.
  turn   head about +Y, positive turns the bill towards +X.
         The neck ends in a ball inside a round collar on the head. gull is covered to about 30 degrees any way, quaygull to
         25 degrees of nod together with 45 of turn.
"""
from math import cos, sin, sqrt, pi, tau

NECK, SHOULDER, WRIST = (0, 0.018, 0.178), (0.050, 0.012, 0.045), (0.345, 0.046, 0.098)      # gull, right side
PERCH = (0, 0.373, 0.095)                                                                    # quaygull, top of the neck

HARDPOINTS = {
    'gull': dict(
        pivots=dict(body=(0, 0, 0), head=NECK, armR=SHOULDER, armL=(-0.050, 0.012, 0.045), tipR=WRIST, tipL=(-0.345, 0.046, 0.098)),
        parents=dict(head='body', armR='body', armL='body', tipR='armR', tipL='armL'),
        bill=(0, 0.0188, 0.3085), bill_from_head=(0, 0.0008, 0.1305),
        eye=(0.0178, 0.0330, 0.2280), eye_from_head=(0.0178, 0.0150, 0.0500), eye_looks=(0.955, 0.050, 0.290),     # mirror x for the left
        wrist_from_shoulder=(0.295, 0.034, 0.053), wingtip=(0.740, 0.030, -0.060), wingtip_from_wrist=(0.395, -0.016, -0.158),
        tail=(0, 0.0035, -0.320), feet=(0.015, -0.014, -0.232), span=1.48, length=0.6285),
    'quaygull': dict(
        pivots=dict(body=(0, 0, 0), head=PERCH), parents=dict(head='body'),
        bill=(0, 0.3888, 0.2015), bill_from_head=(0, 0.0158, 0.1065),
        eye=(0.0178, 0.4030, 0.1210), eye_from_head=(0.0178, 0.0300, 0.0260), eye_looks=(0.955, 0.050, 0.290),
        shoulder=(0.0545, 0.2305, 0.0725), wingtip=(0.012, 0.171, -0.335), sole=(0.035, 0, 0.010), crown_height=0.423),
}

WHITE, CHALK = (0xEFEDE6, 'matte'), (0xE1E4E3, 'matte')                                      # body, and the same in shade
MIST, PEARL, SLATE = (0xC2CCD2, 'matte'), (0xAEBAC2, 'matte'), (0x97A5AF, 'matte')           # mantle, lightest on the shoulder
BLACK, BILL, HORN, RED = (0x1D2329, 'matte'), (0xF0B235, 'paint'), (0xF3D58C, 'paint'), (0xCC2F1F, 'paint')
IRIS, RING, PUPIL, GAPE = (0xF8E27A, 'paint'), (0xCF6A1C, 'paint'), (0x0D1114, 'metal'), (0xA9571F, 'paint')
PINK, WEB, CLAW = (0xD58C84, 'matte'), (0xE0A49B, 'matte'), (0x3B3436, 'matte')

UP, DOWN, RIGHT, LEFT, ASTERN = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, -1)


# ----------------------------------------------------------------------------
# tools. Everything returns [(polygon, (colour, material))]; send() hands a list to Blender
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
    d = sqrt(dot(p, p))
    return (p[0]/d, p[1]/d, p[2]/d)


def middle(pts):
    return tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))


def mix(p, q, t):
    return tuple(u + (v - u)*t for u, v in zip(p, q))


def table(rows):
    """Straight-line lookup over (x, value) rows, clamped at both ends."""
    def f(x):
        if x <= rows[0][0]:
            return rows[0][1]
        for (x0, v0), (x1, v1) in zip(rows, rows[1:]):
            if x <= x1:
                return v0 + (v1 - v0)*(x - x0)/(x1 - x0)
        return rows[-1][1]
    return f


def panel(pts, toward, key):
    """One face turned to look along toward. Repeated points are dropped, and a warped quad becomes two triangles along the
    diagonal that stands proud."""
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-10 for r in p):
            p.append(q)
    if len(p) < 3:
        return []
    n = (0, 0, 0)
    for q, r in zip(p, p[1:] + p[:1]):
        n = add(n, cross(q, r))
    if dot(n, toward) < 0:
        p.reverse()
    if len(p) == 4:
        m = cross(sub(p[1], p[0]), sub(p[2], p[0]))
        d = dot(m, sub(p[3], p[0])) / (sqrt(dot(m, m)) or 1.0)
        if abs(d) > 2e-5:
            return [([p[i] for i in t], key) for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [(p, key)]


def loft(loops, key, ends=(False, False)):
    """Skin over equal closed loops. key is one finish, or key(i, k) for side k of band i, None to leave that side open."""
    out, n = [], len(loops[0])
    pick = key if callable(key) else (lambda i, k: key)
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = middle(p + q)
        for k in range(n):
            finish, pts = pick(i, k), [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            if finish:
                out += panel(pts, sub(middle(pts), c), finish)
    if ends[0]:
        out += panel(loops[0], sub(middle(loops[0]), middle(loops[1])), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], sub(middle(loops[-1]), middle(loops[-2])), pick(len(loops) - 2, 0))
    return out


def mirrored(pieces):
    """The same faces on the other side of the bird."""
    return [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


def send(a, pieces):
    groups = {}
    for pts, key in pieces:
        groups.setdefault(key, []).append(pts)
    for key, polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, *key)


def hoop(top, bot, w, n, cx=0.0):
    """Oval ring of n points in the plane through top and bot, both (y, z), and w half wide. It starts at the top and goes
    round by the bird's right."""
    out = []
    for k in range(n):
        t = pi/2 - tau*k/n
        s = (1 + sin(t))/2
        out.append((cx + w*cos(t), bot[0] + (top[0] - bot[0])*s, bot[1] + (top[1] - bot[1])*s))
    return out


def stick(p, q, r0, r1, n, key):
    """Tapered n-sided stick from p to q."""
    d = unit(sub(q, p))
    e = unit(cross(d, UP if abs(d[1]) < 0.9 else RIGHT))
    f = cross(d, e)
    return loft([[add(add(c, e, r*cos(tau*k/n)), f, r*sin(tau*k/n)) for k in range(n)] for c, r in ((p, r0), (q, r1))], key)


def coat(i, k):
    """White plumage in two close tones, so its planes still read in flat light."""
    return CHALK if (2*i + k) % 3 == 0 else WHITE


# ----------------------------------------------------------------------------
# feathers. A folded sheet either side of a shaft. marks is ((from t, finish), ...): each entry is also a row of points, and
# the last one runs to the tip. The leading vane rides high and the trailing one low, so neighbours lap like slates
# ----------------------------------------------------------------------------
SOFT = table(((0, 0.80), (0.50, 1.00), (0.80, 0.96), (0.92, 0.62), (1, 0)))                  # broad, round ended
STEP = table(((0, 0.80), (0.30, 1.00), (0.76, 1.00), (0.92, 0.60), (1, 0)))                  # middle primaries
LONG = table(((0, 0.75), (0.40, 1.00), (0.60, 1.00), (0.86, 0.48), (1, 0)))                  # outer primaries, notched


def rounded(base, end, lod=0, t=0.80):
    """Marks for a feather that turns to its end colour at t. A second row rounds the end off when near."""
    return ((0, base), (t, end), (0.92, end)) if lod == 0 else ((0, base), (max(t, 0.84), end))


def vanes(rows, tip, toward, keys, flat=False):
    """Skin over the (shaft, leading edge, trailing edge) rows of a feather and its tip."""
    out = []
    for (p, l, t), (q, m, u), key in zip(rows, rows[1:], keys):
        out += panel([l, m, u, t], toward, key) if flat else panel([p, l, m, q], toward, key) + panel([p, q, u, t], toward, key)
    p, l, t = rows[-1]
    return out + (panel([l, tip, t], toward, keys[-1]) if flat else
                  panel([p, l, tip], toward, keys[-1]) + panel([p, tip, t], toward, keys[-1]))


def quill(root, tip, up, lead, trail, marks, shape=SOFT, fold=0.10, tilt=0.05, bow=0.0, flat=False):
    """Feather from root to tip lying square to up, lead and trail metres wide either side. Its leading side is the bird's
    front on a feather that points outwards, and the outside on one that points back."""
    d = unit(sub(tip, root))
    c = unit(cross(d, up))
    n = cross(c, d)
    rows = []
    for t, _ in marks:
        p, g = add(mix(root, tip, t), n, 4*bow*t*(1 - t)), shape(t)
        rows.append((p, add(add(p, c, lead*g), n, (tilt - fold)*lead*g), add(add(p, c, -trail*g), n, -(tilt + fold)*trail*g)))
    return vanes(rows, tip, n, [key for _, key in marks], flat)


# ----------------------------------------------------------------------------
# head, the same bird in both models. All of it is placed from the middle of the skull
# ----------------------------------------------------------------------------
# half sections from crown to chin, (x, y): ear, behind the eye, ahead of the eye, lores, base of the bill.
# The third point is the brow. It stands proud of the fourth, so it shades the eye and sets the stare
SKULL = (((0, 0.0262), (0.0118, 0.0238), (0.0202, 0.0140), (0.0218, 0.0010), (0.0210, -0.0100), (0.0130, -0.0195), (0, -0.0225)),
         ((0, 0.0258), (0.0112, 0.0232), (0.0212, 0.0140), (0.0178, 0.0040), (0.0205, -0.0085), (0.0125, -0.0185), (0, -0.0212)),
         ((0, 0.0222), (0.0095, 0.0200), (0.0192, 0.0120), (0.0142, 0.0042), (0.0172, -0.0070), (0.0105, -0.0158), (0, -0.0180)),
         ((0, 0.0158), (0.0068, 0.0140), (0.0124, 0.0086), (0.0104, 0.0030), (0.0112, -0.0048), (0.0072, -0.0115), (0, -0.0132)),
         ((0, 0.0108), (0.0048, 0.0094), (0.0078, 0.0056), (0.0078, 0.0010), (0.0076, -0.0042), (0.0048, -0.0088), (0, -0.0100)))
HOOK = (0, -0.0082, 0.0905)                                                                  # tip of the upper mandible
EYE, LOOK = (0.0178, 0.0060, 0.0100), unit((0.955, 0.050, 0.290))


def skull(half, m, z0, z1, n):
    """Ring of the skull leaning from z0 at the crown to z1 at the chin."""
    if n < 12:
        side = (max(half[3][0], half[4][0]), half[3][1] - 0.003)
        half = (half[0], half[1], side, half[5], half[6]) if n == 8 else (half[0], side, half[6])
    top, low = half[0][1], half[-1][1]
    right = [(x, m[1] + y, m[2] + z0 + (z1 - z0)*(top - y)/(top - low)) for x, y in half]
    return right + [(-x, y, z) for x, y, z in right[-2:0:-1]]


def bill(m, lod):
    """Heavy upper mandible that hooks over the end of a shallower lower one, which has the red spot on its angle."""
    def at(x, y, z):
        return (m[0] + x, m[1] + y, m[2] + z)

    upper = ((0.0300, 0.0082, 0.0120, 0.0000), (0.0520, 0.0063, 0.0096, -0.0010), (0.0680, 0.0051, 0.0079, -0.0015),
             (0.0780, 0.0042, 0.0054, -0.0022), (0.0855, 0.0026, 0.0010, -0.0046))           # station, half width, ridge, cutting edge
    lower = ((0.030, 0.0072, -0.0004, -0.0104), (0.060, 0.0054, -0.0012, -0.0100), (0.072, 0.0047, -0.0018, -0.0104))
    if lod:
        upper = (upper[0], upper[2])
    loops = [[at(0, r, z), at(w, e + 0.52*(r - e), z), at(0.86*w, e, z), at(-0.86*w, e, z), at(-w, e + 0.52*(r - e), z)]
             for z, w, r, e in upper] + [[at(*HOOK)]*5]
    end = len(upper) - (1 if lod else 2)                                                     # the pale hook starts at this band
    out = loft(loops, lambda i, k: None if k == 2 and i < end else HORN if i >= end else BILL)
    loops = [[at(w, t, z), at(0.6*w, b, z), at(-0.6*w, b, z), at(-w, t, z)] for z, w, t, b in lower] + [[at(0, -0.0042, 0.0835)]*4]
    out += loft(loops, lambda i, k: None if k == 3 else RED if i == 1 else BILL)
    if lod == 0:                                                                             # nostril, and the grim corner of the mouth
        marks = panel([at(0.0080, 0.0056, 0.0450), at(0.0080, 0.0036, 0.0455), at(0.0073, 0.0042, 0.0550)], RIGHT, CLAW)
        marks += panel([at(0.0092, -0.0002, 0.0350), at(0.0092, -0.0030, 0.0350), at(0.0164, -0.0056, 0.0200)], RIGHT, GAPE)
        out += marks + mirrored(marks)
    return out


def eyes(m, lod):
    """Pale iris in a dark orange ring drawn to a point at the front corner, sunk under the brow."""
    v = unit(sub(UP, tuple(LOOK[1]*k for k in LOOK)))
    f = cross(LOOK, v)
    c = add(m, EYE)

    def at(pts, h):
        return [add(add(add(c, f, x), v, y), LOOK, h) for x, y in pts]

    if lod:                                                                                  # leans back with the plainer skull
        v = add(v, LOOK, -0.33)
        out = panel(at(((0.0088, -0.0018), (0.0, 0.0056), (-0.0072, 0.0004), (0.0, -0.0058)), -0.0006), LOOK, IRIS)
        out += panel(at(((0.0036, 0.0), (0.0004, 0.0032), (-0.0028, 0.0), (0.0004, -0.0032)), 0.0010), LOOK, PUPIL)
        return out + mirrored(out)
    ring = at(((0.0105, -0.0024), (0.0042, 0.0056), (-0.0040, 0.0058), (-0.0080, 0.0004), (-0.0042, -0.0060), (0.0038, -0.0058)), -0.0008)
    iris = at(((0.0060, -0.0004), (0.0030, 0.0048), (-0.0030, 0.0048), (-0.0060, 0.0002), (-0.0030, -0.0050), (0.0030, -0.0050)), 0.0010)
    pupil = at(((0.0032, 0.0), (0.0018, 0.0024), (-0.0010, 0.0024), (-0.0024, 0.0), (-0.0010, -0.0024), (0.0018, -0.0024)), 0.0017)
    out = loft([ring, iris, pupil], lambda i, k: IRIS if i else RING) + panel(pupil, LOOK, PUPIL)
    return out + mirrored(out)


def head(o, f, lod, upright):
    """Skull, bill and eyes about the neck pivot o, with the middle of the skull at f from it. The first two rings are the
    round collar that turns on the ball at the top of the neck."""
    m, y, z, n = add(o, f), o[1], o[2], (12, 8, 4)[lod]
    if upright:                                                                              # neck comes up from below
        loops = [hoop((y - 0.0145, z - 0.0237), (y - 0.0145, z + 0.0237), 0.0237, n), hoop((y, z - 0.0278), (y, z + 0.0278), 0.0278, n),
                 hoop((y + 0.0215, z - 0.0275), (y + 0.0010, z + 0.0300), 0.0262, n), hoop((y + 0.0415, z - 0.0175), (y + 0.0022, z + 0.0325), 0.0235, n)]
        lean = ((1, -0.004, 0.0190), (2, 0.014, 0.0205), (3, 0.028, 0.0290), (4, 0.036, 0.0365))
    else:                                                                                    # neck comes in from behind
        loops = [hoop((y + 0.0265, z - 0.0165), (y - 0.0265, z - 0.0165), 0.0265, n), hoop((y + 0.0312, z), (y - 0.0312, z), 0.0312, n),
                 hoop((y + 0.0352, z + 0.0160), (y - 0.0225, z + 0.0140), 0.0268, n)]
        lean = ((0, -0.014, -0.014), (1, 0.004, 0.004), (2, 0.016, 0.016), (3, 0.028, 0.028), (4, 0.036, 0.036))
    loops += [skull(SKULL[i], m, z0, z1, n) for i, z0, z1 in lean]
    if lod == 2:
        return loft([loops[0], loops[4], loops[7], [add(m, HOOK)]*4], lambda i, k: BILL if i == 2 else WHITE)
    if lod:
        loops = [loops[i] for i in (0, 1, 3, 5, 7)]

    def face(i, k):                                                                          # clean white, shaded under the jaw and the brow
        j = min(k, n - 1 - k)
        return CHALK if 3*j >= n or (j == 2 and n == 12 and i > 2) else WHITE

    return loft(loops, face, (False, True)) + bill(m, lod) + eyes(m, lod)


# ----------------------------------------------------------------------------
# gull: torso, tail and tucked feet
# ----------------------------------------------------------------------------
TORSO = ((-0.206, 0.0030, 0.0070, 0.0030), (-0.165, 0.0240, 0.0210, -0.0240), (-0.115, 0.0380, 0.0300, -0.0500),
         (-0.055, 0.0500, 0.0360, -0.0740), (0.010, 0.0575, 0.0390, -0.0860), (0.065, 0.0575, 0.0400, -0.0780),
         (0.110, 0.0490, 0.0415, -0.0540), (0.143, 0.0385, 0.0440, -0.0290), (0.163, 0.0325, 0.0462, -0.0170),
         (0.178, 0.0288, 0.0468, -0.0108), (0.195, 0.0232, 0.0412, -0.0052))                 # station, half width, back, breast


def torso(lod):
    n = (12, 8, 6)[lod]
    rows = [TORSO[i] for i in (range(11), (0, 2, 4, 6, 8, 9, 10), (0, 3, 5, 9))[lod]]

    def plumage(i, k):
        z, high = (rows[i][0] + rows[i + 1][0])/2, min(k, n - 1 - k)                         # high is 0 beside the spine
        mantle = -0.10 < z < 0.09 and high < (2 if lod == 0 and z < 0.07 else 1)
        return PEARL if mantle else WHITE if lod == 2 else coat(i, k)

    out = loft([hoop((back, z), (breast, z), w, n) for z, w, back, breast in rows], plumage)
    if lod == 2:
        return out + panel([(-0.020, 0.012, -0.170), (0.020, 0.012, -0.170), (0.080, 0.001, -0.298), (-0.080, 0.001, -0.298)], UP, WHITE)
    # tail, a shallow fan with the middle feather on top
    fan = ((0, 0.170, 0.017), (9, 0.169, 0.017), (18, 0.163, 0.017), (27, 0.152, 0.017)) if lod == 0 else ((0, 0.170, 0.030), (17, 0.158, 0.030))
    side = []
    for i, (turn, long, w) in enumerate(fan):
        t = turn*pi/180
        root = (0.005*i, 0.0165 - 0.0012*i, -0.150)
        tip = (root[0] + long*sin(t), 0.0035 - 0.0015*i, root[2] - long*cos(t))
        feather = quill(root, tip, UP, w, w, rounded(WHITE, WHITE if i % 2 else CHALK, lod), tilt=0.05 if i else 0.0)
        if i:
            side += feather
        else:
            out += feather
    # feet trailed under it
    if lod == 0:
        side += stick((0.022, -0.046, -0.085), (0.017, -0.026, -0.165), 0.0048, 0.0036, 3, PINK)
        # shoulder feathers that bridge from the back to the wing
        for root, tip, end in (((0.020, 0.0390, 0.085), (0.052, 0.0290, 0.000), MIST), ((0.023, 0.0385, 0.040), (0.057, 0.0280, -0.048), PEARL),
                               ((0.018, 0.0370, -0.010), (0.044, 0.0240, -0.100), WHITE)):
            side += quill(root, tip, (0.30, 0.95, 0), 0.021, 0.021, ((0, MIST), (0.84, end)), fold=0.08, tilt=0.0)
    side += quill((0.017, -0.026, -0.160), (0.015, -0.014, -0.232), DOWN, 0.011, 0.011, ((0, PINK), (0.70, WEB)), fold=0.15, tilt=0.0, flat=lod > 0)
    return out + side + mirrored(side)


# ----------------------------------------------------------------------------
# gull: right wing. The deck is the height of the wing along the span: up from the shoulder, over the wrist, down to the tip
# ----------------------------------------------------------------------------
DECK = table(((0.022, 0.0085), (0.050, 0.0120), (0.120, 0.0245), (0.235, 0.0385), (0.345, 0.0460), (0.400, 0.0492), (0.470, 0.0505),
              (0.548, 0.0492), (0.640, 0.0425), (0.740, 0.0300)))
REAR = table(((0.045, -0.078), (0.150, -0.073), (0.250, -0.060), (0.345, -0.045), (0.420, -0.053), (0.520, -0.071), (0.620, -0.084)))
# solid part of the wing: span, leading edge, back of the coverts, height, thickness above and below
ARMBONE = ((0.022, 0.0795, -0.030, 0.0085, 0.0115, 0.0140), (0.120, 0.0950, -0.022, 0.0245, 0.0115, 0.0105),
           (0.235, 0.1100, -0.010, 0.0385, 0.0095, 0.0075), (0.353, 0.1195, 0.010, 0.0466, 0.0075, 0.0055))
HANDBONE = ((0.333, 0.1175, 0.020, 0.0452, 0.0052, 0.0036), (0.400, 0.1145, 0.030, 0.0492, 0.0062, 0.0045),
            (0.470, 0.0955, 0.032, 0.0505, 0.0050, 0.0035), (0.548, 0.0592, 0.036, 0.0492, 0.0022, 0.0015))
FRONT, BACK, THICK, UNDER = (table([(row[0], row[k]) for row in ARMBONE]) for k in (1, 2, 4, 5))


def bone(rows):
    """Solid front of the wing: narrow white leading edge, grey on top, white below, closed at its outer end."""
    loops = []
    for x, front, back, y, above, below in rows:
        c = front - back
        loops.append([(x, y - 0.001, front), (x, y + above, front - 0.13*c), (x, y + 0.75*above, front - 0.58*c), (x, y + 0.001, back),
                      (x, y - below, front - 0.30*c)])
    return loft(loops, lambda i, k: (WHITE, MIST, PEARL, WHITE, CHALK)[k]) + panel(loops[-1], RIGHT, MIST)


def plank(p, q):
    """The wing far off, between two rows of front edge, crest, white band and trailing edge, with a pale underside."""
    top = [piece for k, key in enumerate((PEARL, PEARL, WHITE)) for piece in panel([p[k], q[k], q[k + 1], p[k + 1]], UP, key)]
    return top + panel([p[0], q[0], q[2], p[2]], DOWN, CHALK)


def skyward(x, s=1):
    """Which way is up off the wing at span x, or down off it when s is -1."""
    return (-s*(DECK(x + 0.015) - DECK(x - 0.015))/0.030, s, 0)


def arm(lod):
    """Shoulder to wrist. The inner end stays inside the torso and the outer end sleeves over the hand."""
    if lod == 2:
        rows = []
        for x, above in ((0.022, 0.0115), (0.353, 0.0075)):
            y, f, r = DECK(x), FRONT(x), REAR(x)
            rows.append([(x, y - 0.001, f), (x, y + above, f + 0.35*(r - f)), (x, y, f + 0.80*(r - f)), (x, y - 0.0065, r)])
        return plank(*rows)
    out = bone([ARMBONE[i] for i in (range(4), (0, 2, 3))[lod]])
    if lod:
        for x, w in ((0.300, 0.056), (0.225, 0.048), (0.150, 0.048), (0.080, 0.048)):
            out += quill((x, DECK(x) + 0.0015, BACK(x) + 0.030), (x + 0.004, DECK(x) - 0.0065, REAR(x)), skyward(x), w, 0.050,
                         rounded(SLATE, WHITE, 0, 0.78), fold=0.0, tilt=0.03, flat=True)
        for x in (0.290, 0.190, 0.090):
            out += quill((x, DECK(x) + THICK(x) + 0.001, FRONT(x) - 0.030), (x, DECK(x) + 0.0055, BACK(x) - 0.024), skyward(x), 0.064, 0.068,
                         ((0, MIST), (0.84, MIST)), fold=0.0, tilt=0.02, flat=True)
        return out
    for i in range(9):                                                                       # secondaries, broad white at the trailing edge
        x = 0.322 - 0.0318*i
        t = x + 0.014 - 0.002*i
        lead, tilt = (0.028, 0.10) if i == 0 else (0.021, 0.05)                              # the outermost reaches over the wrist
        out += quill((x, DECK(x) + 0.0015, BACK(x) + 0.030), (t, DECK(t) - 0.0065, REAR(t)), skyward(x), lead, 0.027,
                     rounded(SLATE, WHITE, 0, 0.78), tilt=tilt)
    for i in range(6):                                                                       # greater coverts
        x = 0.322 - 0.052*i
        c = FRONT(x) - BACK(x)
        out += quill((x, DECK(x) + 0.82*THICK(x) + 0.0030, FRONT(x) - 0.50*c), (x + 0.004, DECK(x) + 0.0050, BACK(x) - 0.024), skyward(x),
                     0.032 if i else 0.040, 0.036, ((0, PEARL), (0.84, MIST if i % 2 else PEARL)), fold=0.06, tilt=0.03)
    for i in range(5):                                                                       # lesser coverts
        x = 0.305 - 0.062*i
        c = FRONT(x) - BACK(x)
        out += quill((x, DECK(x) + THICK(x) + 0.0012, FRONT(x) - 0.15*c), (x + 0.002, DECK(x) + 0.75*THICK(x) + 0.0052, FRONT(x) - 0.72*c),
                     skyward(x), 0.038, 0.043, ((0, MIST), (0.84, MIST)), fold=0.05, tilt=0.025)
    for root, end in (((0.056, 0.0190, -0.005), (0.064, 0.0125, -0.092)), ((0.036, 0.0150, 0.000), (0.040, 0.0085, -0.094))):   # tertials
        out += quill(root, end, skyward(0.06), 0.022, 0.024, rounded(PEARL, WHITE))
    for i in range(6):                                                                       # pale under coverts, for the view from below
        x = 0.318 - 0.050*i
        out += quill((x, DECK(x) - 0.75*UNDER(x) - 0.0014, FRONT(x) - 0.45*(FRONT(x) - BACK(x))), (x + 0.004, DECK(x) - 0.0075, BACK(x) - 0.018),
                     skyward(x, -1), 0.032, 0.032, ((0, WHITE), (0.84, CHALK)), fold=0.0, tilt=0.015, flat=True)
    return out


# root span and station, tip span and station, widths, shape, marks, droop of the tip below the deck. The outer four stand
# clear of each other past three quarters of their length. The rest lap right to their ends
GREY = rounded(PEARL, WHITE, 0, 0.86)
PRIMARIES = ((0.505, 0.0700, 0.7320, -0.0360, 0.0075, 0.0200, LONG, ((0, SLATE), (0.36, BLACK), (0.74, WHITE), (0.86, BLACK)), 0.0),
             (0.485, 0.0680, 0.7400, -0.0600, 0.0085, 0.0210, LONG, ((0, SLATE), (0.46, BLACK), (0.77, WHITE), (0.86, BLACK)), 0.0),
             (0.465, 0.0660, 0.7200, -0.0770, 0.0090, 0.0220, LONG, ((0, SLATE), (0.58, BLACK), (0.90, WHITE)), 0.0010),
             (0.445, 0.0640, 0.6780, -0.0850, 0.0095, 0.0220, LONG, ((0, PEARL), (0.68, BLACK), (0.90, WHITE)), 0.0020),
             (0.428, 0.0610, 0.6240, -0.0850, 0.0100, 0.0235, STEP, ((0, PEARL), (0.76, BLACK), (0.91, WHITE)), 0.0040),
             (0.412, 0.0580, 0.5680, -0.0790, 0.0110, 0.0270, STEP, ((0, PEARL), (0.83, BLACK), (0.92, WHITE)), 0.0050),
             (0.397, 0.0550, 0.5160, -0.0710, 0.0120, 0.0260, SOFT, GREY, 0.0055),
             (0.382, 0.0520, 0.4680, -0.0620, 0.0130, 0.0270, SOFT, GREY, 0.0060),
             (0.368, 0.0490, 0.4240, -0.0540, 0.0130, 0.0290, SOFT, GREY, 0.0065),
             (0.356, 0.0460, 0.3800, -0.0480, 0.0140, 0.0420, SOFT, GREY, 0.0065))           # and reaches back over the wrist


def tip(lod):
    """Wrist to wingtip. Its inner end is slimmer than the arm and starts 12 mm inside it."""
    if lod == 2:
        a, b = ([(x, DECK(x) - 0.001, f), (x, DECK(x) + above, f + 0.40*(r - f)), (x, DECK(x) - 0.004, f + 0.78*(r - f)), (x, DECK(x) - 0.006, r)]
                for x, f, r, above in ((0.337, 0.1180, -0.0462, 0.006), (0.560, 0.0540, -0.0770, 0.002)))
        p = [(x, DECK(x), z) for x, z in ((0.700, -0.0160), (0.672, -0.0845), (0.722, -0.0290), (0.705, -0.0780), (0.740, -0.0600))]
        return plank(a, b) + (panel([b[0], p[0], p[1], b[3]], UP, BLACK) + panel([p[0], p[2], p[3], p[1]], UP, WHITE) +
                              panel([p[2], p[4], p[3]], UP, BLACK))
    out = bone([HANDBONE[i] for i in (range(4), (0, 1, 3))[lod]])
    for i, (x0, z0, x1, z1, lead, trail, shape, marks, droop) in enumerate(PRIMARIES):
        if lod and i in (4, 6, 8):
            continue
        fold, tilt = (0.14, 0.08) if i < 5 else (0.10, 0.07) if i < 9 else (0.07, 0.07)
        if lod and i > 2:                                                                    # fewer, broader feathers that still lap
            lead, trail, fold, tilt = 0.0095 if i == 3 else 0.022, 0.042 if i < 6 else 0.052, 0.0, 0.05
        out += quill((x0, DECK(x0) + 0.001, z0), (x1, DECK(x1) - droop, z1), skyward((x0 + x1)/2), lead, trail, marks, shape,
                     fold, tilt, 0.004 if i < 4 else 0.002, lod > 0)
    if lod:
        return out
    for x0, z0, x1, z1, lead, trail in ((0.470, 0.0850, 0.585, 0.0320, 0.007, 0.026), (0.440, 0.0900, 0.545, 0.0180, 0.010, 0.030),
                                        (0.410, 0.0940, 0.500, 0.0050, 0.012, 0.032), (0.382, 0.0920, 0.455, -0.0060, 0.013, 0.036),
                                        (0.356, 0.0860, 0.408, -0.0150, 0.014, 0.046)):      # primary coverts
        out += quill((x0, DECK(x0) + 0.0068, z0), (x1, DECK(x1) + 0.0045, z1), skyward(x0), lead, trail, ((0, PEARL), (0.84, SLATE)),
                     fold=0.06, tilt=0.03)
        if x0 > 0.36:                                                                        # and four pale ones underneath
            out += quill((x0, DECK(x0) - 0.0045, z0 - 0.018), (x1 - 0.012, DECK(x1) - 0.0065, z1 - 0.010), skyward(x0, -1), 0.022, 0.022,
                         ((0, WHITE), (0.84, CHALK)), fold=0.0, tilt=0.015, flat=True)
    return out + quill((0.350, 0.0505, 0.1165), (0.432, 0.0540, 0.1085), UP, 0.006, 0.011, ((0, MIST), (0.80, WHITE)))    # alula


# ----------------------------------------------------------------------------
# quaygull: body and neck in one sweep, folded wings, tail, legs
# ----------------------------------------------------------------------------
STANCE = (((0.178, -0.2000), (0.172, -0.1990), 0.0030), ((0.202, -0.1500), (0.155, -0.1340), 0.0310), ((0.229, -0.0950), (0.138, -0.0660), 0.0510),
          ((0.251, -0.0360), (0.128, 0.0060), 0.0625), ((0.264, 0.0120), (0.135, 0.0680), 0.0640), ((0.274, 0.0420), (0.171, 0.1140), 0.0570),
          ((0.288, 0.0565), (0.225, 0.1330), 0.0440), ((0.311, 0.0640), (0.283, 0.1275), 0.0325), ((0.341, 0.0690), (0.332, 0.1210), 0.0262),
          ((0.373, 0.0698), (0.373, 0.1202), 0.0252), ((0.388, 0.0747), (0.388, 0.1153), 0.0203))      # back (y, z), breast (y, z), half width

# right wing folded: from the shoulder to the tail, each row from the spine down over the side to the flank
FOLD = (((0.0120, 0.2665, 0.0300), (0.0385, 0.2565, 0.0525), (0.0545, 0.2305, 0.0725), (0.0535, 0.1885, 0.0715)),
        ((0.0120, 0.2655, -0.0060), (0.0483, 0.2438, 0.0010), (0.0699, 0.2010, 0.0180), (0.0605, 0.1625, 0.0300)),
        ((0.0110, 0.2470, -0.0580), (0.0448, 0.2305, -0.0520), (0.0650, 0.1880, -0.0380), (0.0560, 0.1575, -0.0290)),
        ((0.0090, 0.2290, -0.1040), (0.0375, 0.2162, -0.1000), (0.0545, 0.1835, -0.0900), (0.0468, 0.1595, -0.0840)),
        ((0.0070, 0.2050, -0.1560), (0.0255, 0.2000, -0.1560), (0.0365, 0.1795, -0.1500), (0.0310, 0.1645, -0.1420)),
        ((0.0060, 0.1910, -0.2060), (0.0155, 0.1870, -0.2060), (0.0215, 0.1765, -0.2040), (0.0195, 0.1670, -0.2020)))
OUTWARD = (0.75, 0.60, 0.0)


def on_fold(u, v, h=0.0):
    """Point on the folded wing: u from the shoulder to the tail, 0 to 5, v from the spine to the flank, 0 to 3, h off it."""
    def p(u, v):
        i, j = min(int(u), 4), min(int(v), 2)
        return mix(mix(FOLD[i][j], FOLD[i][j + 1], v - j), mix(FOLD[i + 1][j], FOLD[i + 1][j + 1], v - j), u - i)

    u, v = min(max(u, 0.0), 5.0), min(max(v, 0.0), 3.0)
    back = sub(p(min(u + 0.15, 5.0), v), p(max(u - 0.15, 0.0), v))
    down = sub(p(u, min(v + 0.15, 3.0)), p(u, max(v - 0.15, 0.0)))
    return add(p(u, v), unit(cross(down, back)), h)


def drape(u0, u1, v, dv, marks, rise, flat=False):
    """Feather lying on the folded wing from u0 back to u1, dv half wide about v, rise above the skin."""
    rows = []
    for t, _ in marks:
        u, g, h = u0 + (u1 - u0)*t, dv*SOFT(t), rise + 0.0020 + 0.0022*t
        rows.append((on_fold(u, v, h), on_fold(u, v + g, h - 0.0010), on_fold(u, v - g, h - 0.0020)))
    return vanes(rows, on_fold(u1, v, rise + 0.0042), OUTWARD, [key for _, key in marks], flat)


def folded(lod):
    """Right wing at rest: a smooth shell, laps of feathers on it, white crescents, and black primaries crossing the tail."""
    rows = [FOLD[i] for i in (range(6), (0, 1, 3, 5))[lod]]
    out = []
    for i, (p, q) in enumerate(zip(rows, rows[1:])):
        for j, key in enumerate((MIST, PEARL, SLATE)):
            out += panel([p[j], p[j + 1], q[j + 1], q[j]], OUTWARD, key)
        out += panel([p[3], q[3], add(q[3], (-0.014, 0.004, 0)), add(p[3], (-0.014, 0.004, 0))], DOWN, CHALK)
    out += panel(list(rows[-1]), ASTERN, SLATE)
    if lod:
        out += drape(2.40, 5.00, 1.0, 0.95, ((0, PEARL), (0.74, WHITE)), 0.002)
        for root, end, w in (((0.019, 0.180, -0.170), (0.012, 0.171, -0.335), 0.010), ((0.020, 0.185, -0.160), (0.018, 0.176, -0.298), 0.012)):
            out += quill(root, end, (0.45, 0.89, 0), w, w, ((0, BLACK), (0.90, WHITE)), flat=True)
        return out
    for u0, u1, v, dv, base, end, rise in (
            (0.30, 1.60, 0.35, 0.42, MIST, MIST, 0.0040), (0.35, 1.75, 1.00, 0.45, MIST, MIST, 0.0036),          # scapulars
            (1.15, 2.70, 0.35, 0.42, PEARL, WHITE, 0.0030), (1.20, 2.80, 1.00, 0.45, PEARL, WHITE, 0.0026),
            (0.65, 1.95, 1.60, 0.42, PEARL, PEARL, 0.0028), (0.75, 1.95, 2.25, 0.42, PEARL, PEARL, 0.0030),      # coverts
            (1.60, 3.05, 1.65, 0.42, PEARL, MIST, 0.0014), (1.70, 3.10, 2.30, 0.42, SLATE, PEARL, 0.0010),
            (2.50, 4.70, 0.40, 0.40, PEARL, WHITE, 0.0012), (2.65, 5.00, 1.00, 0.42, PEARL, WHITE, 0.0008),      # tertials
            (2.80, 5.00, 1.65, 0.42, SLATE, WHITE, 0.0004), (2.85, 4.40, 2.35, 0.40, SLATE, WHITE, 0.0002),
            (0.10, 1.35, 2.62, 0.38, WHITE, WHITE, 0.0036), (0.95, 2.30, 2.70, 0.30, CHALK, WHITE, 0.0030)):     # flank, over the edge
        out += drape(u0, u1, v, dv, rounded(base, end, 0, 0.78), rise)
    for root, end in (((0.0190, 0.1800, -0.170), (0.012, 0.1710, -0.335)), ((0.0195, 0.1825, -0.165), (0.015, 0.1735, -0.318)),
                      ((0.0200, 0.1850, -0.160), (0.018, 0.1760, -0.298)), ((0.0205, 0.1870, -0.155), (0.021, 0.1785, -0.276))):
        out += quill(root, end, (0.45, 0.89, 0), 0.0085, 0.0095, ((0, BLACK), (0.90, WHITE)), STEP, fold=0.14, tilt=0.06, bow=0.003)
    return out


def leg(lod):
    """Right leg: feathered thigh, the backward knee that is really an ankle, and a webbed foot flat on y 0."""
    x, foot, n = 0.035, -0.010, (6, 4)[lod]
    out = loft([hoop((0.153, -0.035), (0.153, 0.011), 0.021, n, x + 0.001), hoop((0.108, -0.0205), (0.108, -0.0035), 0.0085, n, x)], WHITE)
    shank = ((0.114, -0.0120, 0.0050), (0.080, -0.0205, 0.0048), (0.072, -0.0225, 0.0070), (0.063, -0.0215, 0.0048), (0.010, -0.0100, 0.0050))
    out += loft([hoop((y, z - r), (y, z + r), r, (5, 3)[lod], x) for y, z, r in (shank if lod == 0 else (shank[0], shank[2], shank[4]))], PINK)
    turn_out = 8*pi/180

    def at(u, y, w):
        return (x + u*cos(turn_out) + w*sin(turn_out), y, foot + w*cos(turn_out) - u*sin(turn_out))

    heel, sole = at(0, 0.0115, 0.001), at(0, 0, -0.006)
    toes = [at(-0.0185, 0, 0.0390), at(0.0010, 0, 0.0500), at(0.0235, 0, 0.0390)]
    rim = toes if lod else [toes[0], at(-0.0085, 0, 0.0365), toes[1], at(0.0118, 0, 0.0370), toes[2]]
    for p, q in zip(rim, rim[1:]):
        out += panel([heel, p, q], UP, WEB)
    out += panel([sole] + rim, DOWN, WEB) + panel([heel, sole, rim[0]], LEFT, WEB) + panel([heel, rim[-1], sole], RIGHT, WEB)
    if lod:
        return out
    for t in toes:                                                                           # raised toes with dark claws
        d = unit((t[0] - heel[0], 0, t[2] - heel[2]))
        s = (d[2], 0, -d[0])
        a0, a1, claw = add(heel, UP, 0.0025), add(add(t, UP, 0.0050), d, -0.004), add(add(t, UP, 0.0006), d, 0.0045)
        for k in (-1, 1):
            b0, b1 = add(add(heel, s, 0.0034*k), UP, -0.0040), add(add(t, s, 0.0024*k), UP, 0.0004)
            side = add(UP, s, k)
            out += panel([a0, a1, b1, b0], side, PINK) + panel([a1, claw, b1], side, CLAW)
    return out + stick(at(0, 0.0115, -0.003), at(0, 0.0035, -0.018), 0.0030, 0.0, 3, PINK)


def stance(lod):
    n = (12, 8)[lod]
    rows = [STANCE[i] for i in (range(11), (0, 2, 4, 6, 8, 9, 10))[lod]]
    out = loft([hoop(back, breast, w, n) for back, breast, w in rows],
               lambda i, k: PEARL if min(k, n - 1 - k) == 0 and rows[i][0][0] < 0.27 else coat(i, k))       # mantle between the wings
    out += quill((0, 0.181, -0.150), (0, 0.157, -0.288), UP, 0.016, 0.016, rounded(WHITE, CHALK, lod), tilt=0.0)
    side = folded(lod) + leg(lod)
    if lod == 0:
        side += quill((0.008, 0.180, -0.150), (0.024, 0.1560, -0.280), UP, 0.014, 0.014, rounded(WHITE, WHITE))
    return out + side + mirrored(side)


# ----------------------------------------------------------------------------
def gull(a, lod):
    a.asset('gull', lod)
    send(a, torso(lod))
    a.part('head', NECK)
    send(a, head(NECK, (0, 0.009, 0.040), lod, False))
    inner, outer = arm(lod), tip(lod)
    for s, side in ((1, 'R'), (-1, 'L')):
        a.part('arm' + side, (s*SHOULDER[0], SHOULDER[1], SHOULDER[2]))
        send(a, inner if s > 0 else mirrored(inner))
        a.part('tip' + side, (s*WRIST[0], WRIST[1], WRIST[2]))
        send(a, outer if s > 0 else mirrored(outer))


def quaygull(a, lod):
    a.asset('quaygull', lod)
    send(a, stance(lod))
    a.part('head', PERCH)
    send(a, head(PERCH, (0, 0.024, 0.016), lod, True))


def create(a):
    for lod in (0, 1, 2):
        gull(a, lod)
    for lod in (0, 1):
        quaygull(a, lod)
