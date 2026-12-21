"""Hard Shoulder FM · group 71 · the Vane day office and its yard stock. Same firm and same paint as recovery.py.

Game axes: +X right, +Y up, +Z the service front, metres. One rigid 'body' per asset, origin on the ground at the middle.

  dayoffice   levels 0 1 2   inside x +-2.80, y 0 to 3.45, z +-1.35
  yardstock   levels 0 1     inside x +-1.80, y 0 to 2.32, z +-0.78
              live tints: 'paint' and 'paintDark' steelwork, 'accent' drum, 'door' can and crate, 'trim' small parts
"""
from math import cos, sin, sqrt, pi, tau, floor, ceil

INK, DARK, STEEL, ZINC = 0x101D28, 0x1D232B, 0x344754, 0x7F9092
TYRE, SILVER, GLASS = 0x14181D, 0xB7C8CD, 0x234457
CREAM, AMBER, YELLOW, RED = 0xF4EFE2, 0xF4A12C, 0xFECB4E, 0xD8422A
IVORY, SHADE, STAIN, OX, OXDARK = 0xE4D7B6, 0xD3C5A2, 0xB09876, 0x7A2B24, 0x54201D
BLUE, BLUEDARK, BLUELIGHT, WORN = 0x24435A, 0x182F42, 0x3D637C, 0x97A3A3
TIMBER, BOARD, ENAMEL, WARM = 0x654C44, 0xA9783F, 0x1746A2, 0xFBE3A0

# Flat blank fields and points for the engine, in dayoffice metres. Fields face +Z; size is width, height.
HARDPOINTS = {
    'name': dict(centre=(-0.80, 3.07, 0.985), size=(3.00, 0.32)),      # oxblood board on the roof, for light lettering
    'hours': dict(centre=(0.70, 1.57, 0.915), size=(0.32, 0.44)),      # cream plate between hatch and door, for dark lettering
    'door_lamp': (1.47, 2.445, 0.95),
    'desk_lamp': (-1.53, 1.38, 1.01),                                  # mouth of the shade, looking down at the counter
    'counter': dict(top=1.075, x=(-2.04, 0.44), z=(0.57, 1.27)),
    'door': dict(centre=(1.47, 1.30, 0.815), size=(0.90, 2.00), step=0.26),
}


# ----------------------------------------------------------------------------
# tools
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


def facet(a, pts, toward, col, mat='matte'):
    """One polygon of 3 or 4 points turned to look along toward. A warped quad splits along its proud diagonal."""
    p = list(pts)
    n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if dot(n, toward) < 0:
        p.reverse()
        n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if len(p) == 4:
        d = dot(n, sub(p[3], p[0])) / sqrt(dot(n, n))
        if abs(d) > 1e-4:
            for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3))):
                a.face([p[i] for i in t], col, mat)
            return
    a.face(p, col, mat)


def solid(a, verts, faces, col, mat='matte'):
    """Convex solid. Every face is turned to look away from the middle."""
    c, out = middle(verts), []
    for f in faces:
        p, q, r = (verts[i] for i in f[:3])
        out.append(tuple(f) if dot(cross(sub(q, p), sub(r, p)), sub(p, c)) > 0 else tuple(reversed(f)))
    a.mesh(verts, out, col, mat)


def extrude(a, pts, d, col, mat='matte'):
    """Convex outline pushed along d, both ends closed."""
    n = len(pts)
    faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2*n))]
    solid(a, list(pts) + [add(p, d) for p in pts], faces, col, mat)


SIDES = dict(B=(0, 2, 3, 1), F=(4, 5, 7, 6), L=(0, 4, 6, 2), R=(1, 3, 7, 5), U=(2, 6, 7, 3), D=(0, 1, 5, 4))


def on(a, at, u0, u1, v0, v1, d0, d1, col, mat='matte', skip='B'):
    """Box on a wall, at(u, v, d) with u to the reader's right, v up, d outwards. skip drops hidden faces:
    L R left and right, D U down and up, B F back and front."""
    v = [at(x, y, z) for z in (d0, d1) for y in (v0, v1) for x in (u0, u1)]
    a.mesh(v, [q for k, q in SIDES.items() if k not in skip], col, mat)


def block(a, x0, x1, y0, y1, z0, z1, col, mat='matte', skip=''):
    """Box by its limits in asset metres, same face letters."""
    on(a, lambda x, y, z: (x, y, z), x0, x1, y0, y1, z0, z1, col, mat, skip)


def plate(a, at, u0, u1, v0, v1, d, col, mat='matte'):
    """Flat patch on a wall."""
    facet(a, [at(u0, v0, d), at(u1, v0, d), at(u1, v1, d), at(u0, v1, d)], sub(at(0, 0, 1), at(0, 0, 0)), col, mat)


def opening(a, at, u0, u1, v0, v1, w, lip, depth, frame, back, root=0.0):
    """Framed hole u0..u1, v0..v1: a w wide frame standing at lip, its reveal, and a back pane at -depth. 26 triangles."""
    o = [(u0 - w, v0 - w), (u1 + w, v0 - w), (u1 + w, v1 + w), (u0 - w, v1 + w)]
    i = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    out = sub(at(0, 0, 1), at(0, 0, 0))
    for k in range(4):
        p, q, r, s = o[k], o[(k + 1) % 4], i[(k + 1) % 4], i[k]
        away = sub(at((p[0] + q[0])/2, (p[1] + q[1])/2, 0), at((u0 + u1)/2, (v0 + v1)/2, 0))
        facet(a, [at(*p, lip), at(*q, lip), at(*r, lip), at(*s, lip)], out, *frame)
        facet(a, [at(*p, lip), at(*q, lip), at(*q, root), at(*p, root)], away, *frame)
        facet(a, [at(*s, lip), at(*r, lip), at(*r, -depth), at(*s, -depth)], sub((0, 0, 0), away), *frame)
    plate(a, at, u0, u1, v0, v1, -depth, *back)


def turn(a, c, n, prof, sides, spin=0.5):
    """Surface turned about the axis n through c. prof is [(along, radius, (colour, material) of the band starting here)],
    run from the back centre, out, forwards and in to the front centre so every face looks outwards."""
    n = unit(n)
    e = unit(cross((0, 0, 1) if abs(n[1]) > 0.9 else (0, 1, 0), n))
    f = cross(n, e)

    def rim(o, r):
        return [add(add(add(c, n, o), e, r*cos(tau*(k + spin)/sides)), f, r*sin(tau*(k + spin)/sides)) for k in range(sides)]

    for (o0, r0, key), (o1, r1, _) in zip(prof, prof[1:]):
        if key is None:
            continue
        faces = []
        for k in range(sides):
            j = (k + 1) % sides
            faces.append((k, sides + j, sides + k) if r0 == 0 else (k, j, sides + k) if r1 == 0 else
                         (k, j, sides + j, sides + k))
        a.mesh(rim(o0, r0) + rim(o1, r1), faces, *key)


def clip(poly, f):
    """The part of a convex flat outline where f(x, y) is not negative."""
    out = []
    for p, q in zip(poly, poly[1:] + poly[:1]):
        fp, fq = f(*p), f(*q)
        if fp >= -1e-9:
            out.append(p)
        if fp*fq < -1e-14:
            t = fp / (fp - fq)
            out.append((p[0] + t*(q[0] - p[0]), p[1] + t*(q[1] - p[1])))
    return out


def chevrons(a, cx, half, y0, y1, z, pitch):
    """Amber and red bands at 45 degrees climbing to the centre line cx, tiled edge to edge, facing +Z."""
    for k in range(int((half + y1 - y0)/pitch) + 1):
        band = clip([(0, y0), (half, y0), (half, y1), (0, y1)], lambda x, y: x + y - y0 - k*pitch)
        band = clip(band, lambda x, y: (k + 1)*pitch - x - y + y0)
        area = sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(band, band[1:] + band[:1])) / 2
        if len(band) < 3 or area < 1e-5:
            continue
        for s in (-1, 1):
            pts = [(cx + s*x, y, z) for x, y in band]
            a.mesh(pts if s > 0 else pts[::-1], [tuple(range(len(pts)))], RED if k % 2 else AMBER, 'mark')


def vane(a, at, w, h, d0, d1, flat=False):
    """The firm's broken V, exactly as on the lorry's doors, on a wall between depths d0 and d1."""
    for piece in (((-0.50, 0.50), (-0.12, -0.50), (0.12, -0.50), (-0.26, 0.50)),
                  ((0.07, 0.00), (0.035, -0.092), (0.155, -0.408), (0.3556, 0.12)),
                  ((0.31, 0.54), (0.1504, 0.12), (0.436, 0.24), (0.55, 0.54))):
        top = [at(u*w, v*h, d1) for u, v in piece]
        if flat:
            facet(a, top, sub(at(0, 0, 1), at(0, 0, 0)), RED, 'paint')
        else:
            solid(a, [at(u*w, v*h, d0) for u, v in piece] + top,
                  [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], RED, 'paint')


# ----------------------------------------------------------------------------
# dayoffice shell. d = 0 is the valley of the ribbed sheet, its crests stand 30 mm out
# ----------------------------------------------------------------------------
PITCH, WAVE, FOOT, HEAD = 0.258, 0.030, 0.74, 2.56
KNOTS = (((0, 0), (0.34, 0), (0.46, 1), (0.88, 1), (1, 0)), ((0, 0), (0.5, 1), (1, 0)))
RUNS = (0, 0.95, 0, 0.45, 1.30, 0, 0.30, 0, 0.75, 0.20, 0, 1.55, 0)        # rain streak lengths, valley by valley


def front(u, v, d):
    return (u, v, 0.830 + d)


def rear(u, v, d):
    return (-u, v, -1.174 - d)


def right(u, v, d):
    return (2.55 + d, v, -0.172 - u)


def left(u, v, d):
    return (-2.55 - d, v, -0.172 + u)


def sheet(a, at, u0, u1, v0, v1, lod, seed):
    """Ribbed ivory sheet. Every piece of a wall shares one phase, so neighbours meet. At level 0 the valleys sit a tone
    darker and some carry a rain streak, tiled into the valley face, never laid over it."""
    out = sub(at(0, 0, 1), at(0, 0, 0))
    for i in range(floor(u0/PITCH), ceil(u1/PITCH)):
        for (t0, h0), (t1, h1) in zip(KNOTS[lod], KNOTS[lod][1:]):
            p, q = (i + t0)*PITCH, (i + t1)*PITCH
            lo, hi = max(p, u0), min(q, u1)
            if hi - lo < 0.004:
                continue
            d, e = (WAVE*(h0 + (h1 - h0)*(x - p)/(q - p)) for x in (lo, hi))
            valley = h0 == h1 == 0
            foot = (v0, v0)
            run = min(RUNS[(i + seed) % len(RUNS)], 0.8*(v1 - v0)) if valley else 0
            if run > 0.1:
                foot = (v1 - run, v1 - 0.84*run)
                facet(a, [at(lo, v0, d), at(hi, v0, e), at(hi, foot[1], e), at(lo, foot[0], d)], out, SHADE, 'paint')
            facet(a, [at(lo, foot[0], d), at(hi, foot[1], e), at(hi, v1, e), at(lo, v1, d)], out,
                  STAIN if run > 0.1 else SHADE if valley else IVORY, 'paint')


WALLS = (
    (front, 2.50, ((-2.50, 1.00), (1.94, 2.50)),
     ((-2.50, -2.00, FOOT, HEAD), (-2.00, 0.40, FOOT, 1.04), (-2.00, 0.40, 2.04, HEAD), (0.40, 1.00, FOOT, HEAD),
      (1.00, 1.94, 2.32, HEAD), (1.94, 2.50, FOOT, HEAD))),
    (rear, 2.50, ((-2.50, 2.50),),
     ((-2.50, -1.90, FOOT, HEAD), (-1.90, -1.10, FOOT, 1.62), (-1.90, -1.10, 2.06, HEAD), (-1.10, 0.30, FOOT, HEAD),
      (0.30, 1.10, FOOT, 1.62), (0.30, 1.10, 2.06, HEAD), (1.10, 2.50, FOOT, HEAD))),
    (left, 0.957, ((-0.957, 0.957),),
     ((-0.957, -0.50, FOOT, HEAD), (-0.50, 0.50, FOOT, 1.10), (-0.50, 0.50, 2.12, HEAD), (0.50, 0.957, FOOT, HEAD))),
    (right, 0.957, ((-0.957, 0.957),),
     ((-0.957, -0.50, FOOT, HEAD), (-0.50, 0.50, FOOT, 1.22), (-0.50, 0.50, 2.02, HEAD), (0.50, 0.957, FOOT, HEAD))),
)


def shell(a, lod):
    hi, blue = lod == 0, (BLUE, 'paint')
    block(a, -2.61, 2.61, 0.18, 0.32, -1.239, 0.895, *blue, 'U')                              # steel base, underside closed
    for s in (-1, 1):
        x0, x1 = min(s*2.50, s*2.61), max(s*2.50, s*2.61)
        for z0, z1 in ((0.785, 0.895), (-1.239, -1.129)):
            block(a, x0, x1, 0.32, 2.70, z0, z1, *blue, 'DU')                                 # corner posts
    for n, (at, half, skirts, sheets) in enumerate(WALLS):
        on(a, at, -half, half, 2.54, 2.70, 0, 0.055, *blue, 'BLRU')                           # head rail
        for u0, u1 in skirts:
            on(a, at, u0, u1, 0.32, FOOT, 0, 0.042, OX, 'paint', 'BLRD')                      # oxblood skirt, as on the lorry
        for u0, u1, v0, v1 in sheets:
            sheet(a, at, u0, u1, v0, v1, lod, 5*n)
    for x in (-2.25, 0, 2.25) if hi else (-2.25, 2.25):                                       # timber packs and jacks
        for z in (0.66, -1.00):
            if hi:
                block(a, x - 0.23, x + 0.23, 0, 0.09, z - 0.13, z + 0.13, TIMBER, 'matte', 'D')
                block(a, x - 0.05, x + 0.05, 0.09, 0.18, z - 0.05, z + 0.05, ZINC, 'metal', 'DU')
            else:
                block(a, x - 0.20, x + 0.20, 0, 0.18, z - 0.12, z + 0.12, TIMBER, 'matte', 'DU')


def roof(a, lod):
    """Sloping tray with a folded lip, falling 100 mm to the gutter at the back."""
    def ring(e, dy):
        return [(x, y + dy, z) for x, y, z in ((2.74 - e, 2.82, 1.02 - e), (e - 2.74, 2.82, 1.02 - e),
                                               (e - 2.74, 2.72, e - 1.32), (2.74 - e, 2.72, e - 1.32))]
    rows = [ring(0, -0.13), ring(0, -0.03), ring(0.05, 0)] if lod == 0 else [ring(0, -0.13), ring(0, 0)]
    for r, q in zip(rows, rows[1:]):
        for k in range(4):
            pts = [r[k], r[(k + 1) % 4], q[(k + 1) % 4], q[k]]
            facet(a, pts, sub(middle(pts), (0, 2.70, -0.15)), BLUE, 'paint')
    facet(a, rows[-1], (0, 1, 0), STEEL, 'matte')
    facet(a, rows[0], (0, -1, 0), BLUEDARK, 'paint')


def sign(a, lod):
    """Name board on the front edge of the roof with an amber lens at each end, a big sister of the lorry's roof board."""
    hi = lod == 0
    block(a, -2.40, 0.80, 2.88 if hi else 2.79, 3.26, 0.930, 0.985, OX, 'paint')
    block(a, -2.56, -2.405, 2.885, 3.255, 0.905, 0.995, AMBER, 'mark', 'R')
    block(a, 0.805, 0.96, 2.885, 3.255, 0.905, 0.995, AMBER, 'mark', 'L')
    if not hi:
        return
    for y in (2.855, 3.255):
        block(a, -2.41, 0.81, y, y + 0.03, 0.920, 1.000, WORN, 'metal')
    for x in (-2.10, -0.80, 0.50):
        block(a, x - 0.03, x + 0.03, 2.78, 2.86, 0.930, 0.985, BLUE, 'paint', 'DU')
        a.beam((x, 3.16, 0.925), (x, 2.79, 0.42), 0.04, BLUE, 'paint')
    for x in (-1.90, -0.80, 0.30):                                                            # swan-neck sign lamps
        a.beam((x, 3.275, 0.955), (x, 3.370, 1.10), 0.022, DARK, 'trim')
        a.beam((x, 3.370, 1.10), (x, 3.335, 1.24), 0.022, DARK, 'trim')
        block(a, x - 0.13, x + 0.13, 3.300, 3.345, 1.205, 1.275, DARK, 'trim', 'D')
        facet(a, [(x - 0.13, 3.300, 1.205), (x + 0.13, 3.300, 1.205), (x + 0.13, 3.300, 1.275), (x - 0.13, 3.300, 1.275)],
              (0, -1, 0), WARM, 'lamp')


def hood(a, lod):
    """Folded rain hood over the hatch, chevron tape along its lip."""
    x0, x1, wall, lip = -2.12, 0.52, 0.862, 1.332
    facet(a, [(x0, 2.41, wall), (x1, 2.41, wall), (x1, 2.22, lip), (x0, 2.22, lip)], (0, 1, 0.4), OX, 'paint')
    facet(a, [(x0, 2.22, lip), (x1, 2.22, lip), (x1, 2.10, lip), (x0, 2.10, lip)], (0, 0, 1), OXDARK, 'paint')
    for x, s in ((x0, -1), (x1, 1)):
        facet(a, [(x, 2.41, wall), (x, 2.22, lip), (x, 2.10, lip), (x, 2.02, wall)], (s, 0, 0), OX, 'paint')
    chevrons(a, -0.80, 1.315, 2.108, 2.212, 1.346, 0.105 if lod == 0 else 0.26)
    if lod == 0:
        facet(a, [(x0, 2.385, wall), (x1, 2.385, wall), (x1, 2.198, 1.312), (x0, 2.198, 1.312)], (0, -1, 0), OXDARK, 'paint')
        facet(a, [(x0, 2.198, 1.312), (x1, 2.198, 1.312), (x1, 2.10, 1.312), (x0, 2.10, 1.312)], (0, 0, -1), OXDARK, 'paint')
        facet(a, [(x0, 2.10, 1.312), (x1, 2.10, 1.312), (x1, 2.10, lip), (x0, 2.10, lip)], (0, -1, 0), OXDARK, 'paint')
        on(a, front, x0 - 0.02, x1 + 0.02, 2.395, 2.440, 0.02, 0.055, BLUE, 'paint')


def hatch(a, lod):
    """Serving hatch set 270 mm deep: warm-by-night glazing at the back, the roller shutter stopped half way down."""
    hi = lod == 0
    opening(a, front, -1.98, 0.38, 1.06, 2.02, 0.07, 0.075, 0.27, (BLUE, 'paint'), (GLASS, 'window'))
    block(a, -2.04, 0.44, 1.035, 1.075, 0.565, 1.25, WORN, 'metal')                           # counter
    if not hi:
        plate(a, front, -1.98, 0.38, 1.60, 2.02, -0.03, ZINC, 'metal')
        plate(a, front, -1.98, 0.38, 1.55, 1.60, -0.012, OX, 'paint')
        block(a, -1.66, -1.52, 1.075, 1.46, 0.86, 1.00, ENAMEL, 'paint', 'D')                 # lamp and mug, as blocks
        block(a, 0.06, 0.15, 1.075, 1.165, 1.055, 1.145, CREAM, 'paint', 'D')
        return
    for k in range(8):
        v1, v0 = 2.02 - 0.0525*k, 2.02 - 0.0525*(k + 1)
        facet(a, [front(-1.98, v0, -0.026), front(0.38, v0, -0.026), front(0.38, v1, -0.050), front(-1.98, v1, -0.050)],
              (0, 0, 1), ZINC, 'metal')
        facet(a, [front(-1.98, v0, -0.026), front(0.38, v0, -0.026), front(0.38, v0, -0.050), front(-1.98, v0, -0.050)],
              (0, -1, 0), DARK, 'metal')
    on(a, front, -1.975, 0.375, 1.548, 1.604, -0.056, -0.010, OX, 'paint', '')                # shutter foot
    on(a, front, -1.98, -1.945, 1.075, 2.02, -0.075, 0.0, BLUEDARK, 'paint', 'BLUD')
    on(a, front, 0.345, 0.38, 1.075, 2.02, -0.075, 0.0, BLUEDARK, 'paint', 'BRUD')
    for u in (-1.20, -0.41):
        on(a, front, u - 0.018, u + 0.018, 1.075, 1.62, -0.27, -0.235, DARK, 'trim', 'BUD')
    on(a, front, -2.05, 0.45, 2.095, 2.300, 0.03, 0.200, BLUE, 'paint')                       # shutter box
    block(a, -2.05, 0.45, 1.028, 1.082, 1.25, 1.275, TIMBER, 'matte')                         # rubbed timber nosing
    for x in (-1.78, -0.815, 0.15):
        extrude(a, [(x, 1.035, 0.866), (x, 1.035, 1.20), (x, 0.72, 0.866)], (0.03, 0, 0), BLUE, 'paint')


def counter_things(a, lod):
    """What was left out when the shutter stuck: desk lamp, enamel mug, docket pad, bell."""
    if lod:
        return
    y, blue, tin, up = 1.075, (ENAMEL, 'paint'), (CREAM, 'paint'), (0, 1, 0)
    turn(a, (-1.62, y, 0.90), up, [(0, 0.080, blue), (0.014, 0.078, blue), (0.028, 0, None)], 8)
    a.beam((-1.62, 1.095, 0.90), (-1.70, 1.30, 0.88), 0.014, *blue)
    a.beam((-1.70, 1.30, 0.88), (-1.55, 1.46, 0.98), 0.014, *blue)
    turn(a, (-1.55, 1.455, 0.98), (0.25, -0.85, 0.35),
         [(0, 0, blue), (0, 0.028, blue), (0.085, 0.078, (CREAM, 'matte')), (0.022, 0.032, (WARM, 'lamp')), (0.022, 0, None)], 8)
    turn(a, (0.10, y, 1.10), up, [(0, 0.042, tin), (0.082, 0.046, blue), (0.092, 0.047, blue), (0.092, 0.039, tin),
                                  (0.030, 0.037, (0x3A2A22, 'matte')), (0.030, 0, None)], 8)
    grip = ((0.143, 1.150, 1.10), (0.180, 1.142, 1.10), (0.178, 1.106, 1.10), (0.142, 1.096, 1.10))
    for p, q in zip(grip, grip[1:]):
        a.beam(p, q, 0.011, *tin)
    block(a, -0.86, -0.68, y, 1.089, 0.98, 1.20, BOARD, 'paint', 'D')
    block(a, -0.85, -0.69, 1.087, 1.101, 0.99, 1.17, CREAM, 'matte', 'D')
    block(a, -0.80, -0.74, 1.087, 1.113, 1.155, 1.205, SILVER, 'metal', 'D')
    a.beam((-0.64, 1.082, 1.02), (-0.58, 1.082, 1.15), 0.012, YELLOW, 'paint')
    turn(a, (-0.30, y, 1.10), up, [(0, 0.042, (DARK, 'trim')), (0.012, 0.040, (SILVER, 'metal')),
                                   (0.034, 0.028, (SILVER, 'metal')), (0.046, 0, None)], 8)


def door(a, lod):
    """Square steel door with a tall wired-glass slot, padlocked across the frame."""
    if lod:
        on(a, front, 0.95, 1.99, 0.25, 2.37, 0, 0.060, BLUEDARK, 'paint')
        plate(a, front, 1.02, 1.92, 0.30, 2.30, 0.075, BLUE, 'paint')
        plate(a, front, 1.13, 1.27, 1.34, 2.06, 0.090, GLASS, 'window')
        on(a, front, 1.36, 1.58, 2.395, 2.495, 0.03, 0.100, WARM, 'lamp')
        return
    opening(a, front, 1.02, 1.92, 0.30, 2.30, 0.07, 0.075, 0.015, (BLUEDARK, 'paint'), (BLUE, 'paint'))
    on(a, front, 1.06, 1.88, 0.34, 0.62, -0.015, 0.002, WORN, 'metal')                        # kick plate
    on(a, front, 1.40, 1.84, 0.74, 2.12, -0.015, 0.002, BLUELIGHT, 'paint')                   # pressed panel
    opening(a, front, 1.13, 1.27, 1.34, 2.06, 0.025, 0.012, 0.006, (INK, 'rubber'), (GLASS, 'window'), root=-0.015)
    plate(a, front, 1.197, 1.203, 1.34, 2.06, 0.001, SILVER, 'metal')                         # wire in the glass
    for k in range(5):
        plate(a, front, 1.13, 1.27, 1.457 + 0.12*k, 1.463 + 0.12*k, 0.001, SILVER, 'metal')
    on(a, front, 1.10, 1.15, 1.06, 1.24, -0.015, 0.006, SILVER, 'metal')                      # lever
    a.beam(front(1.125, 1.18, 0.022), front(1.26, 1.18, 0.030), 0.018, SILVER, 'metal')
    on(a, front, 0.98, 1.15, 0.925, 0.960, 0.068, 0.086, ZINC, 'metal')                       # hasp and padlock
    on(a, front, 1.070, 1.100, 0.930, 0.955, -0.015, 0.070, ZINC, 'metal')
    on(a, front, 1.055, 1.110, 0.858, 0.930, 0.066, 0.104, AMBER, 'metal')
    on(a, front, 1.50, 1.74, 1.02, 1.08, 0.0, 0.016, SILVER, 'metal')                         # letter plate
    on(a, front, 1.50, 1.72, 2.20, 2.25, -0.015, 0.050, DARK, 'trim')                         # closer
    a.beam(front(1.66, 2.255, 0.040), front(1.44, 2.310, 0.085), 0.016, DARK, 'trim')
    for v in (0.46, 1.24, 2.02):
        on(a, front, 1.900, 1.945, v, v + 0.10, 0.060, 0.092, ZINC, 'metal')
    on(a, front, 1.36, 1.58, 2.395, 2.495, 0.03, 0.090, DARK, 'trim')                         # bulkhead lamp with two guard bars
    on(a, front, 1.38, 1.56, 2.410, 2.480, 0.085, 0.118, WARM, 'lamp')
    for u in (1.434, 1.494):
        on(a, front, u, u + 0.012, 2.400, 2.490, 0.110, 0.130, DARK, 'trim')


def steps(a, lod):
    rail = (AMBER, 'paint')
    if lod:
        block(a, 0.96, 1.98, 0, 0.255, 0.900, 1.145, STEEL, 'metal', 'BD')
        block(a, 0.96, 1.98, 0, 0.130, 1.145, 1.345, STEEL, 'metal', 'BD')
        a.tube((2.02, 0, 1.25), (2.02, 1.14, 1.25), 0.025, *rail, sides=4, cap=False)
        a.tube((2.02, 1.14, 1.25), (2.02, 1.14, 0.86), 0.025, *rail, sides=4, cap=False)
        return
    for y, z0, z1 in ((0.255, 0.912, 1.145), (0.130, 1.150, 1.330)):
        block(a, 0.985, 1.955, y - 0.04, y, z0, z1, WORN, 'metal')                            # open steel treads
        block(a, 0.985, 1.955, y - 0.046, y + 0.007, z1, z1 + 0.016, AMBER, 'paint')
        for x in (1.08, 1.34, 1.60, 1.86):
            facet(a, [(x - 0.05, y + 0.005, z0 + 0.03), (x + 0.05, y + 0.005, z0 + 0.03), (x + 0.05, y + 0.005, z1 - 0.03),
                      (x - 0.05, y + 0.005, z1 - 0.03)], (0, 1, 0), DARK, 'metal')
        for x in (0.960, 1.955):
            block(a, x, x + 0.025, 0, y + 0.01, z0, z1 + 0.005, BLUE, 'paint', 'D')
    line = ((2.02, 0, 1.25), (2.02, 1.00, 1.25), (2.02, 1.16, 1.10), (2.02, 1.16, 0.87))
    for p, q in list(zip(line, line[1:])) + [((2.02, 0.58, 1.25), (2.02, 0.58, 0.87))]:
        a.tube(p, q, 0.021, *rail, sides=6, cap=False)
    block(a, 1.965, 2.075, 0, 0.012, 1.195, 1.305, ZINC, 'metal', 'D')
    on(a, front, 1.975, 2.065, 1.115, 1.205, 0.03, 0.055, ZINC, 'metal')


def hours(a, lod):
    """Small blank plate for the opening hours, in a blue tray beside the hatch."""
    on(a, front, 0.505, 0.895, 1.315, 1.825, 0.02, 0.070, BLUE, 'paint')
    if lod:
        plate(a, front, 0.53, 0.87, 1.34, 1.80, 0.085, CREAM, 'paint')
    else:
        on(a, front, 0.53, 0.87, 1.34, 1.80, 0.065, 0.085, CREAM, 'paint')


def ends(a, lod):
    """Offside end: window with a crooked blind, tow rope, extinguisher. Nearside end: the broken V and the radio mast."""
    hi, blue = lod == 0, (BLUE, 'paint')
    mark = lambda u, v, d: left(u, 1.60 + v, d)
    on(a, left, -0.50, 0.50, 1.10, 2.12, 0, 0.050, CREAM, 'paint')
    vane(a, mark, 0.66, 0.60, 0.046, 0.068, flat=not hi)
    if not hi:
        on(a, right, -0.56, 0.56, 1.16, 2.08, 0, 0.060, *blue)
        plate(a, right, -0.50, 0.50, 1.22, 2.02, 0.075, GLASS, 'window')
        a.tube((-2.77, 1.30, -0.90), (-2.77, 3.44, -0.90), 0.018, ZINC, 'metal', sides=4, top=0.006, cap=False)
        return
    opening(a, right, -0.50, 0.50, 1.22, 2.02, 0.06, 0.075, 0.070, blue, (GLASS, 'window'))
    on(a, right, -0.015, 0.015, 1.22, 2.02, -0.070, -0.050, DARK, 'trim', 'BUD')
    for k in range(9):                                                                        # one cord has let go
        v, sag = 1.99 - 0.055*k, 0.011*k
        facet(a, [right(-0.48, v, -0.040), right(0.48, v - sag, -0.040), right(0.48, v - sag - 0.036, -0.014),
                  right(-0.48, v - 0.036, -0.014)], (1, 0, 0), IVORY, 'paint')
    on(a, right, -0.60, 0.60, 1.115, 1.150, 0.02, 0.120, *blue)
    rope = (AMBER, 'matte')
    turn(a, right(-0.62, 0.92, 0.075), (1, 0, 0), [(-0.028, 0.140, rope), (0, 0.168, rope), (0.028, 0.140, rope),
                                                   (0, 0.112, rope), (-0.028, 0.140, None)], 10)
    on(a, right, -0.645, -0.595, 1.030, 1.060, 0.02, 0.115, ZINC, 'metal')
    red = (RED, 'paint')
    turn(a, right(0.74, 0.86, 0.105), (0, 1, 0), [(0, 0, red), (0, 0.062, red), (0.36, 0.062, red), (0.42, 0.024, (INK, 'trim')),
                                                 (0.47, 0.020, (INK, 'trim')), (0.47, 0, None)], 8)
    on(a, right, 0.69, 0.79, 1.02, 1.05, 0.02, 0.110, ZINC, 'metal')
    a.beam(right(0.74, 1.31, 0.105), right(0.83, 1.12, 0.150), 0.018, INK, 'rubber')
    # mast stands clear of the roof lip on two arms
    for v in (1.42, 2.36):
        on(a, left, -0.748, -0.708, v - 0.02, v + 0.02, 0.02, 0.220, ZINC, 'metal')
    a.tube((-2.77, 1.30, -0.90), (-2.77, 3.06, -0.90), 0.017, ZINC, 'metal', sides=6)
    a.tube((-2.77, 3.06, -0.90), (-2.77, 3.44, -0.90), 0.009, DARK, 'trim', sides=4, top=0.004, cap=False)
    for tip in ((-2.77, 2.97, -0.66), (-2.77, 2.97, -1.14), (-2.54, 2.97, -0.90)):
        a.beam((-2.77, 3.06, -0.90), tip, 0.010, DARK, 'trim')
    for p, q in (((-2.750, 3.02, -0.88), (-2.750, 1.62, -0.88)), ((-2.750, 1.62, -0.88), (-2.560, 1.50, -0.82))):
        a.tube(p, q, 0.007, INK, 'rubber', sides=4, cap=False)


def back(a, lod):
    """Barred windows, gutter and downpipe, meter box, and a crate of unstamped number plates nobody mentions."""
    hi, blue, deep = lod == 0, (BLUE, 'paint'), (BLUEDARK, 'paint')
    block(a, -2.70, 2.70, 2.50, 2.575, -1.345, -1.262, *deep, 'U')                            # gutter
    for u in (-1.90, 0.30):
        if not hi:
            on(a, rear, u - 0.05, u + 0.85, 1.57, 2.11, 0, 0.050, *blue)
            plate(a, rear, u, u + 0.80, 1.62, 2.06, 0.065, GLASS, 'window')
            continue
        opening(a, rear, u, u + 0.80, 1.62, 2.06, 0.05, 0.060, 0.050, blue, (GLASS, 'window'))
        on(a, rear, u - 0.07, u + 0.87, 1.535, 1.570, 0.02, 0.105, *blue)
        for k in range(5):
            x = u + 0.08 + 0.16*k
            a.tube(rear(x, 1.565, 0.078), rear(x, 2.105, 0.078), 0.010, DARK, 'metal', sides=4, cap=False)
    if not hi:
        return
    a.tube((2.36, 0.19, -1.300), (2.36, 2.52, -1.300), 0.034, *deep, sides=6, cap=False)
    a.tube((2.36, 0.20, -1.300), (2.24, 0.06, -1.300), 0.034, *deep, sides=6)
    for y in (0.90, 2.00):
        block(a, 2.315, 2.405, y, y + 0.035, -1.342, -1.190, ZINC, 'metal', 'F')
    # meter box with its conduit and a plain yellow hazard triangle
    on(a, rear, -0.92, -0.52, 1.02, 1.62, 0.02, 0.120, IVORY, 'paint')
    on(a, rear, -0.95, -0.49, 1.62, 1.650, 0.02, 0.140, *deep)
    on(a, rear, -0.58, -0.55, 1.24, 1.34, 0.115, 0.136, DARK, 'trim')
    facet(a, [rear(-0.84, 1.36, 0.132), rear(-0.64, 1.36, 0.132), rear(-0.74, 1.53, 0.132)], (0, 0, -1), YELLOW, 'paint')
    facet(a, [rear(-0.752, 1.39, 0.142), rear(-0.728, 1.39, 0.142), rear(-0.735, 1.485, 0.142), rear(-0.745, 1.485, 0.142)],
          (0, 0, -1), INK, 'matte')
    a.tube(rear(-0.80, 1.64, 0.075), rear(-0.80, 2.55, 0.075), 0.016, ZINC, 'metal', sides=6, cap=False)
    # crate
    wood = (TIMBER, 'matte')
    block(a, -1.16, -0.52, 0.02, 0.045, -1.340, -1.250, *wood)
    for x in (-1.16, -0.545):
        block(a, x, x + 0.025, 0, 0.30, -1.340, -1.250, *wood, 'D')
    for y in (0.06, 0.19):
        block(a, -1.165, -0.515, y, y + 0.075, -1.348, -1.336, *wood)
    for k, (h, col) in enumerate(((0.53, YELLOW), (0.50, CREAM), (0.54, CREAM), (0.51, YELLOW), (0.55, YELLOW))):
        x = -1.115 + 0.118*k
        block(a, x, x + 0.108, 0.045, 0.045 + h, -1.318 + 0.008*(k % 3), -1.310 + 0.008*(k % 3), col, 'mark', 'D')


def roof_kit(a, lod):
    """Standing seams, air box with a fan, flue, lifting lugs, and the football that has been up there since spring."""
    hi = lod == 0

    def top(z):
        return 2.72 + (z + 1.27)/2.24*0.10

    if not hi:
        block(a, 1.36, 2.16, 2.76, 3.18, -0.78, -0.14, IVORY, 'paint', 'D')
        plate(a, lambda u, v, d: (u, v, d), 1.44, 2.08, 2.88, 3.12, -0.125, DARK, 'trim')
        a.tube((2.36, 2.70, -0.95), (2.36, 3.30, -0.95), 0.060, ZINC, 'metal', sides=4, cap=False)
        turn(a, (2.36, 3.30, -0.95), (0, 1, 0), [(0, 0.120, (ZINC, 'metal')), (0.12, 0, None)], 4)
        return
    for k in range(10):
        x = -2.43 + 0.54*k
        for s in (-1, 1):
            facet(a, [(x + s*0.035, top(-1.25) - 0.004, -1.25), (x + s*0.035, top(0.95) - 0.004, 0.95),
                      (x, top(0.95) + 0.030, 0.95), (x, top(-1.25) + 0.030, -1.25)], (s, 1, 0), BLUELIGHT, 'matte')
    for s in (-1, 1):
        for z in (0.86, -1.14):
            block(a, s*2.60 - 0.012, s*2.60 + 0.012, 2.70, 2.905, z - 0.055, z + 0.055, BLUE, 'paint', 'D')
    for x in (1.42, 2.04):
        block(a, x, x + 0.06, 2.72, 2.84, -0.80, -0.12, DARK, 'trim', 'DU')
    block(a, 1.36, 2.16, 2.84, 3.16, -0.78, -0.14, IVORY, 'paint')
    block(a, 1.34, 2.18, 3.16, 3.19, -0.80, -0.12, BLUE, 'paint')
    for k in range(4):                                                                        # louvres
        y = 2.890 + 0.062*k
        facet(a, [(1.42, y + 0.050, -0.138), (1.74, y + 0.050, -0.138), (1.74, y, -0.108), (1.42, y, -0.108)], (0, 1, 1),
              SHADE, 'paint')
        facet(a, [(1.42, y, -0.138), (1.74, y, -0.138), (1.74, y, -0.108), (1.42, y, -0.108)], (0, -1, 0), DARK, 'trim')
    fan, hub = (1.955, 3.000, -0.140), (DARK, 'trim')
    turn(a, fan, (0, 0, 1), [(0, 0.140, hub), (0.030, 0.140, hub), (0.030, 0.114, hub), (0.006, 0.110, (INK, 'matte')),
                             (0.006, 0, None)], 10)
    for k in range(4):
        t = tau*k/4 + 0.35
        facet(a, [add(fan, (r*cos(t + b), r*sin(t + b), z)) for r, b, z in ((0.025, 0, 0.012), (0.100, -0.25, 0.012),
                                                                         (0.100, 0.35, 0.022), (0.025, 0.5, 0.022))],
              (0, 0, 1), ZINC, 'metal')
    for d in ((0.130, 0, 0), (0, 0.130, 0)):
        a.beam(add(add(fan, d, -1), (0, 0, 0.034)), add(add(fan, d), (0, 0, 0.034)), 0.010, SILVER, 'metal')
    pipe = (ZINC, 'metal')
    turn(a, (2.36, 2.70, -0.95), (0, 1, 0), [(0, 0.115, pipe), (0.09, 0.055, pipe), (0.56, 0.055, (INK, 'matte')),
                                             (0.62, 0.055, (DARK, 'metal')), (0.60, 0.120, pipe), (0.72, 0.012, pipe),
                                             (0.72, 0, None)], 8)
    ball, seam = (CREAM, 'paint'), (STEEL, 'paint')
    turn(a, (-0.35, top(-0.65) + 0.106, -0.65), (0.5, 0.8, 0.3), [(-0.110, 0, seam), (-0.078, 0.078, ball), (0, 0.110, ball),
                                                                 (0.078, 0.078, seam), (0.110, 0, None)], 7)


def left_out(a, lod):
    """Hi-vis on its hook, sand bucket, two wellingtons by the step, and one camera watching the gate."""
    if lod:
        return
    for s in (-1, 1):                                                                         # vest, folded at the zip
        def v(x, y, d):
            return front(-2.275 + s*x, y, d)
        for y0, y1, w0, w1, col, mat, lift in ((1.24, 1.60, 0.125, 0.135, YELLOW, 'paint', 0), (1.60, 1.80, 0.135, 0.070, YELLOW, 'paint', 0),
                                               (1.31, 1.35, 0.127, 0.128, CREAM, 'mark', 0.008),
                                               (1.45, 1.49, 0.131, 0.132, CREAM, 'mark', 0.008)):
            facet(a, [v(0, y0, 0.080 + lift), v(w0, y0, 0.045 + lift), v(w1, y1, 0.045 + lift), v(0, y1, 0.080 + lift)],
                  (0, 0, 1), col, mat)
    on(a, front, -2.292, -2.258, 1.79, 1.835, 0.02, 0.095, ZINC, 'metal')
    red, dark = (RED, 'paint'), (INK, 'rubber')
    turn(a, front(2.285, 1.02, 0.165), (0, 1, 0), [(0, 0, red), (0, 0.085, red), (0.22, 0.112, red), (0.22, 0.098, (INK, 'matte')),
                                                   (0.17, 0.094, (BOARD, 'matte')), (0.17, 0, None)], 8)
    for s in (-1, 1):
        a.beam(front(2.285 + s*0.106, 1.235, 0.165), front(2.285, 1.385, 0.150), 0.010, ZINC, 'metal')
    on(a, front, 2.268, 2.302, 1.37, 1.41, 0.02, 0.165, ZINC, 'metal')
    for x, z in ((0.70, 1.13), (0.835, 1.10)):
        turn(a, (x, 0.05, z), (0, 1, 0), [(0, 0.046, dark), (0.24, 0.058, red), (0.275, 0.059, dark), (0.275, 0.045, dark),
                                          (0.14, 0.040, dark), (0.14, 0, None)], 6)
        block(a, x - 0.046, x + 0.046, 0, 0.085, z - 0.052, z + 0.150, *dark)
    a.beam((2.535, 2.51, 0.88), (2.44, 2.47, 0.98), 0.03, ZINC, 'metal')                      # camera
    a.beam((2.475, 2.49, 0.945), (2.325, 2.435, 1.150), 0.075, IVORY, 'paint', depth=0.065)
    a.beam((2.326, 2.4354, 1.1485), (2.317, 2.432, 1.1610), 0.050, INK, 'trim', depth=0.045)
    # base furniture: fork pockets and corner castings
    for at in (front, rear):
        for u in (-0.62, 0.62):
            plate(a, at, u - 0.14, u + 0.14, 0.205, 0.292, 0.078, INK)
    for s in (-1, 1):
        for z0, z1, zh, dz in ((0.775, 0.907, 0.919, 1), (-1.251, -1.119, -1.263, -1)):
            x0, x1 = min(s*2.49, s*2.622), max(s*2.49, s*2.622)
            block(a, x0, x1, 0.165, 0.335, z0, z1, BLUEDARK, 'paint')
            c, h = s*2.556, (z0 + z1)/2
            facet(a, [(c - 0.028, 0.21, zh), (c + 0.028, 0.21, zh), (c + 0.028, 0.29, zh), (c - 0.028, 0.29, zh)], (0, 0, dz), INK)
            facet(a, [(s*2.634, 0.21, h - 0.028), (s*2.634, 0.21, h + 0.028), (s*2.634, 0.29, h + 0.028),
                      (s*2.634, 0.29, h - 0.028)], (s, 0, 0), INK)


def office_far(a):
    a.asset('dayoffice', 2)
    block(a, -2.30, 2.30, 0, 0.18, -1.05, 0.70, INK, 'matte', 'DU')
    block(a, -2.61, 2.61, 0.18, 0.74, -1.239, 0.895, OX, 'paint', 'U')
    block(a, -2.59, 2.59, 0.74, 2.62, -1.215, 0.870, IVORY, 'paint', 'DU')
    block(a, -2.74, 2.74, 2.60, 2.80, -1.32, 1.02, BLUE, 'paint')
    block(a, -2.40, 0.80, 2.80, 3.26, 0.93, 0.985, OX, 'paint', 'D')                          # name board, amber ends
    block(a, -2.56, 0.96, 2.88, 3.24, 0.90, 0.950, AMBER, 'mark', 'D')
    for pts, out, col in (([(-2.12, 2.41, 0.86), (0.52, 2.41, 0.86), (0.52, 2.22, 1.332), (-2.12, 2.22, 1.332)], (0, 1, 1), OX),
                          ([(-2.12, 2.22, 1.332), (0.52, 2.22, 1.332), (0.52, 2.10, 1.332), (-2.12, 2.10, 1.332)], (0, 0, 1), RED)):
        facet(a, pts, out, col, 'paint')                                                      # rain hood
    for x, s in ((-2.12, -1), (0.52, 1)):
        facet(a, [(x, 2.41, 0.86), (x, 2.22, 1.332), (x, 2.10, 1.332), (x, 2.02, 0.86)], (s, 0, 0), OX, 'paint')
    block(a, -2.04, 0.44, 1.02, 1.08, 0.86, 1.27, WORN, 'metal', 'B')                         # counter, hatch, door, step
    plate(a, front, -1.98, 0.38, 1.08, 1.56, 0.075, GLASS, 'window')
    plate(a, front, -1.98, 0.38, 1.56, 2.02, 0.075, ZINC, 'metal')
    plate(a, front, 1.02, 1.92, 0.30, 2.30, 0.090, BLUE, 'paint')
    block(a, 0.96, 1.98, 0, 0.26, 0.90, 1.34, STEEL, 'metal', 'DB')
    plate(a, right, -0.50, 0.50, 1.22, 2.02, 0.075, GLASS, 'window')
    for u in (-1.90, 0.30):
        plate(a, rear, u, u + 0.80, 1.62, 2.06, 0.075, GLASS, 'window')
    vane(a, lambda u, v, d: left(u, 1.61 + v, d), 0.66, 0.60, 0, 0.075, flat=True)
    block(a, 1.36, 2.16, 2.76, 3.18, -0.78, -0.14, IVORY, 'paint', 'D')                       # air box, flue
    a.tube((2.36, 2.70, -0.95), (2.36, 3.42, -0.95), 0.07, ZINC, 'metal', sides=4, cap=False)


# ----------------------------------------------------------------------------
# yardstock
# ----------------------------------------------------------------------------
def rack(a, lod):
    """Two-tier wheel rack: end frames, shelves with a front lip, and lean rails for wheels tipped back face out."""
    hi, live, deep = lod == 0, ('paint', 'paint'), ('paintDark', 'paint')
    for x in (-1.705, 0.595):
        for z in (-0.565, 0.135):
            block(a, x - 0.035, x + 0.035, 0, 2.26, z - 0.035, z + 0.035, *live, 'D' if hi else 'DU')
        if hi:
            for y in (1.095, 1.905, 2.170):
                block(a, x - 0.020, x + 0.020, y, y + 0.05, -0.53, 0.10, *live, 'BF')
            a.beam((x, 0.12, 0.10), (x, 1.08, -0.53), 0.035, *live)
    for y in (0.40, 1.42):
        block(a, -1.67, 0.56, y - 0.025, y, -0.46, 0.12, *deep, 'LR')
    block(a, -1.67, 0.56, 2.17, 2.24, 0.105, 0.165, *live, 'LR')
    if not hi:
        return
    block(a, -1.67, 0.56, 2.17, 2.24, -0.595, -0.535, *live, 'LR')
    for y in (0.40, 1.42):
        block(a, -1.67, 0.56, y - 0.030, y + 0.050, 0.120, 0.145, *live, 'LR')
    for y, z in ((1.12, -0.340), (1.93, -0.262)):
        a.tube((-1.70, y, z), (0.59, y, z), 0.020, ZINC, 'metal', sides=6, cap=False)
    for y0, y1, z in ((0.45, 1.36, -0.592), (1.36, 0.45, -0.574)):
        a.beam((-1.67, y0, z), (0.56, y1, z), 0.012, *deep, depth=0.045)


def tyre(a, c, tip, r, w, style, lod):
    """Wheel standing at c, its tread on the shelf, tipped back by tip with the rim towards +Z."""
    n, up, h, rubber = (0, sin(tip), cos(tip)), (0, cos(tip), -sin(tip)), w/2, (TYRE, 'rubber')
    hub, face = add(c, up, r), h - 0.045
    bright, live, dull = (SILVER, 'metal'), ('trim', 'paint'), (ZINC, 'metal')
    if lod:
        skin = dict(alloy=bright, steel=live, lorry=dull)[style]
        turn(a, hub, n, [(-h, r, rubber), (h, r, rubber), (h, 0.62*r, skin), (h - 0.03, 0, None)], 7)
        return
    rim, disc = dict(alloy=(bright, (INK, 'matte')), steel=(live, live), lorry=(bright, dull))[style]
    turn(a, hub, n, [(-h, 0, (INK, 'matte')), (-h, 0.62*r, rubber), (-0.8*h, r, rubber), (0.8*h, r, rubber), (h, 0.66*r, rim),
                     (face, 0.58*r, disc), (face, 0, None)], 12)

    def at(q, t, o, b=0.0):
        """q out from the hub at angle t, b sideways, o along the axle."""
        return add(add(add(hub, n, o), (1, 0, 0), q*cos(t) - b*sin(t)), up, q*sin(t) + b*cos(t))

    if style == 'alloy':
        for k in range(5):
            t, q0, q1 = tau*k/5 + 0.31, 0.10*r, 0.585*r
            facet(a, [at(q0, t, face + 0.034, -0.024), at(q1, t, face + 0.022, -0.036), at(q1, t, face + 0.022, 0.036),
                      at(q0, t, face + 0.034, 0.024)], n, *bright)
            for s in (-1, 1):
                facet(a, [at(q0, t, face + 0.034, s*0.024), at(q1, t, face + 0.022, s*0.036), at(q1, t, face, s*0.046),
                          at(q0, t, face, s*0.034)], sub(at(q1, t, face, s), at(q1, t, face)), *bright)
    else:
        holes, q0, q1, b = (6, 0.33*r, 0.47*r, 0.27) if style == 'steel' else (8, 0.40*r, 0.51*r, 0.17)
        for k in range(holes):
            t = tau*(k + 0.5)/holes
            facet(a, [at(q0, t - b, face + 0.007), at(q1, t - b, face + 0.007), at(q1, t + b, face + 0.007),
                      at(q0, t + b, face + 0.007)], n, INK)
    cap, q0, q1, out, sides = ((OX, 'paint'), 0.24*r, 0.17*r, 0.060, 8) if style == 'lorry' else (dull, 0.17*r, 0.13*r, 0.042, 6)
    turn(a, add(hub, n, face), n, [(0, q0, cap), (out, q1, cap), (out, 0, None)], sides)


def tyres(a, lod):
    tyre(a, (-1.260, 1.444, -0.020), 0.24, 0.315, 0.20, 'alloy', lod)
    tyre(a, (-0.500, 1.440, -0.035), 0.24, 0.300, 0.17, 'steel', lod)
    tyre(a, (-1.060, 0.426, -0.040), 0.20, 0.420, 0.26, 'lorry', lod)


def cone(a, x, y, z, lower=False):
    """Road cone, rubber foot and one bright sleeve. lower keeps only what shows under another cone."""
    red = (RED, 'paint')
    block(a, x - 0.17, x + 0.17, y, y + 0.03, z - 0.17, z + 0.17, INK, 'rubber', 'D')
    if lower:
        turn(a, (x, y + 0.03, z), (0, 1, 0), [(0, 0.125, red), (0.10, 0.104, None)], 8)
    else:
        turn(a, (x, y + 0.03, z), (0, 1, 0), [(0, 0.125, red), (0.18, 0.087, (CREAM, 'mark')), (0.34, 0.053, red),
                                              (0.47, 0.026, None)], 8)
        facet(a, [(x - 0.016, y + 0.497, z - 0.016), (x + 0.016, y + 0.497, z - 0.016), (x + 0.016, y + 0.497, z + 0.016),
                  (x - 0.016, y + 0.497, z + 0.016)], (0, 1, 0), *red)


def drum(a, lod):
    """Paint drum in 'accent': two rolling hoops, a sunk lid, scuffs to bare metal and runs of 'trim' paint."""
    c, r, live = (1.22, 0, -0.30), 0.285, ('accent', 'paint')
    if lod:
        turn(a, c, (0, 1, 0), [(0, r, live), (0.88, r, live), (0.88, 0, None)], 7)
        turn(a, (1.50, 0, 0.40), (0, 1, 0), [(0, 0.16, (RED, 'paint')), (0.60, 0.02, None)], 5)
        return
    turn(a, c, (0, 1, 0), [(0, r, live), (0.88, r, live), (0.88, 0.262, live), (0.862, 0.260, (ZINC, 'metal')), (0.862, 0, None)], 10)
    for y in (0.29, 0.58):
        turn(a, add(c, (0, y, 0)), (0, 1, 0), [(0, r + 0.012, live), (0.026, r + 0.012, None)], 10)

    def skin(k, g, y):
        """Point 5 mm off the k-th flat of the drum, g across it."""
        p, q = tau*(k + 0.5)/10, tau*(k + 1.5)/10
        x, z = (1 - g)*cos(p) + g*cos(q), (1 - g)*sin(p) + g*sin(q)
        return (c[0] + (r + 0.0055)*x, y, c[2] + (r + 0.0055)*z)

    for k, g0, g1, g2, y0, y1, key in ((1, 0.15, 0.80, 0.55, 0.05, 0.21, (ZINC, 'metal')), (3, 0.30, 0.90, 0.40, 0.36, 0.50, (WORN, 'metal')),
                                       (7, 0.10, 0.70, 0.45, 0.10, 0.24, (WORN, 'metal')), (1, 0.55, 0.72, 0.66, 0.875, 0.655, ('trim', 'paint')),
                                       (2, 0.12, 0.34, 0.24, 0.875, 0.700, ('trim', 'paint')), (2, 0.52, 0.66, 0.60, 0.875, 0.790, ('trim', 'paint')),
                                       (8, 0.30, 0.52, 0.42, 0.875, 0.640, ('trim', 'paint'))):
        mid = tau*(k + 1)/10
        facet(a, [skin(k, g0, y0), skin(k, g1, y0), skin(k, g2, y1)], (cos(mid), 0, sin(mid)), *key)
    turn(a, (1.32, 0.862, -0.20), (0, 1, 0), [(0, 0.036, (SILVER, 'metal')), (0.020, 0.032, (SILVER, 'metal')), (0.020, 0, None)], 6)


def oddments(a, lod):
    """Cones, chocks, a fuel can, a crate of straps, and what hangs on the back of the rack."""
    if lod:
        return
    cone(a, 1.50, 0, 0.40, lower=True)
    cone(a, 1.50, 0.095, 0.40)
    cone(a, 0.96, 0, 0.46)
    for x in (-0.36, -0.08):
        extrude(a, [(x, 0, 0.26), (x, 0, 0.50), (x, 0.13, 0.26)], (0.13, 0, 0), YELLOW, 'paint')
    can = ('door', 'paint')
    block(a, 0.06, 0.24, 1.42, 1.755, -0.27, 0.03, *can, 'D')
    block(a, 0.135, 0.165, 1.805, 1.825, -0.24, -0.03, *can)
    for z in (-0.24, -0.05):
        block(a, 0.135, 0.165, 1.750, 1.810, z, z + 0.02, *can, 'DU')
    a.tube((0.15, 1.745, 0.0), (0.15, 1.800, 0.022), 0.026, DARK, 'trim', sides=6)
    opening(a, lambda u, v, d: (u, 0.40 + d, -v), -0.44, 0.40, -0.05, 0.33, 0.02, 0.25, -0.03, can, (INK, 'matte'))
    for x, z, key in ((-0.24, -0.13, (AMBER, 'matte')), (0.12, -0.18, ('accent', 'matte'))):
        turn(a, (x, 0.60, z), (0.1, 0.45, 1), [(-0.03, 0, key), (-0.03, 0.115, key), (0.03, 0.115, key), (0.03, 0, None)], 8)
    # back: air hose, two slings, wheel brace, blank load plate on the crossing of the braces
    hose = (INK, 'rubber')
    turn(a, (-1.15, 1.70, -0.665), (0, 0, -1), [(-0.028, 0.200, hose), (0, 0.232, hose), (0.028, 0.200, hose), (0, 0.168, hose),
                                               (-0.028, 0.200, None)], 9)
    a.beam((-1.15, 2.20, -0.605), (-1.15, 1.89, -0.670), 0.030, ZINC, 'metal')
    for x, y in ((-0.38, 1.18), (-0.24, 1.34)):
        a.beam((x, 2.225, -0.603), (x, y, -0.625), 0.050, AMBER, 'matte', depth=0.012)
    for p, q in (((0.06, 1.62, -0.625), (0.40, 1.96, -0.625)), ((0.06, 1.96, -0.625), (0.40, 1.62, -0.625))):
        a.beam(p, q, 0.022, SILVER, 'metal', depth=0.022)
    block(a, -0.80, -0.31, 0.79, 1.02, -0.632, -0.606, YELLOW, 'paint', 'F')


def create(a):
    for lod in (0, 1):
        a.asset('dayoffice', lod)
        for build in (shell, roof, sign, hood, hatch, counter_things, door, steps, hours, ends, back, roof_kit, left_out):
            build(a, lod)
    office_far(a)
    for lod in (0, 1):
        a.asset('yardstock', lod)
        for build in (rack, tyres, drum, oddments):
            build(a, lod)
