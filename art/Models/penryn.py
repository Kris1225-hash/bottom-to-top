"""Hard Shoulder FM · group 79 · the blue gate. Mr Keast's garden, and the pennies in the back of the van.

Game axes, metres: +Y up, faces +Z, pivot at the middle of the base. One part 'body', levels 0 and 1, colours fixed except the
chair's stripe. Seen from the front +X is on the viewer's LEFT.

  sunchair    0.690 wide, 1.096 deep, 0.927 high. Stripe is the live channel 'accent', cream is fixed. The sling's lowest point
              for a sitter is (0, 0.314, 0.185), its back runs up to (0, 0.913, -0.420).
  elevenses   0.710 x 0.540, rim at y 0.520, things stand on the tray at y 0.508. Room is left for the wireless: put weatherbox
              at (-0.170, 0.508, -0.130) with a small yaw. Steam, if you want it: over the full mug at (0.020, 0.575, 0.020).
  weatherbox  0.258 x 0.113 x 0.155, handle to y 0.212, aerial tip (-0.254, 0.664, -0.150). Dial face centre (-0.072, 0.107, 0.0590),
              0.076 x 0.034, faces +Z. Speaker middle (0.046, 0.078, 0.0565) for sound.
  windowboat  2.950 long, bow at +X, 1.162 over the gunwales and inside 1.270 with the flowers. Stem 0.812, tallest bloom about
              1.06. Sits on y 0 with footings down to y -0.160. Blank name board on the transom, centre (-1.481, 0.430, 0),
              0.400 x 0.090, faces -X. The tipped pot lies on the +Z side at x -0.66.
  coinbag     0.310 x 0.250 x 0.340. Tag face centre (0.092, 0.118, 0.119), 0.064 x 0.100, faces (0.50, 0.16, 0.85).
  pennyskip   1.040 x 0.810 x 0.720 on its pallet, deck at y 0.126. Ten bags. Straps cross at x +-0.270.
Triangles by hand count, near and far: 1352 135, 1843 146, 801 66, 2467 288, 585 68, 2508 306.
"""
from math import cos, sin, sqrt, pi, tau

ASH, ASH2, ASH3, STEEL, STEEL2, BRASS = (0xBF925C, 'matte'), (0xAD804A, 'matte'), (0x8F683C, 'matte'), (0x9AA5A6, 'metal'), (0x6F797B, 'metal'), (0xC59B48, 'metal')
STRIPE, CREAM, CREAM2 = ('accent', 'matte'), (0xF1E7CF, 'matte'), (0xDCD0B2, 'matte')
ENAMEL, ENAMEL2, BLUE, FLECK = (0xF0E8D2, 'paint'), (0xE2D8BE, 'paint'), (0x2F5B7E, 'paint'), (0x4C6272, 'paint')
RED, MAROON, FOREST, GOLD, GOLD2 = (0xCE2229, 'paint'), (0x741C28, 'paint'), (0x1B3A33, 'paint'), (0xE8BC4C, 'paint'), (0xA08A42, 'paint')
TEA, CAKE, CAKE2, CURRANT = (0x9A5A2C, 'paint'), (0xC68A47, 'matte'), (0xA8692F, 'matte'), (0x3A2420, 'matte')
HIDE, HIDE2, GRILLE, DARK, DIAL, RUBBER = (0x6E452D, 'matte'), (0x54331F, 'matte'), (0xD8C08A, 'metal'), (0x171C20, 'matte'), (0xF3E3B4, 'paint'), (0x23282B, 'rubber')
PETROL, PETROL2, PETROL3, WHITE, SOIL, SOIL2 = (0x44707C, 'matte'), (0x3A6470, 'matte'), (0x587F88, 'matte'), (0xEDEAE0, 'matte'), (0x4A3527, 'matte'), (0x5A4231, 'matte')
OAK, ROPE, ROPE2, CLAY, CLAY2 = (0x7C6A52, 'matte'), (0xC9AC78, 'matte'), (0xAE9160, 'matte'), (0xB9653F, 'matte'), (0x9A5032, 'matte')
IVY, IVY2, LIME = (0x2F5F3F, 'leaf'), (0x447A48, 'leaf'), (0x8FA84C, 'leaf')
KNIT, KNIT2, KNIT3, TEAL, STRING, TAG = (0xD9C69D, 'matte'), (0xCBB687, 'matte'), (0xB9A273, 'matte'), (0x2F6C6A, 'matte'), (0xE6E0CC, 'matte'), (0xDDB877, 'matte')
INK, LEAD, PENNY, PENNY2, WEB = (0x27356B, 'matte'), (0x7E8788, 'metal'), (0xB3653A, 'metal'), (0x8A4A2B, 'metal'), (0xE0792E, 'matte')
BOARD, BOARD2, BOARD3 = (0xA98C62, 'matte'), (0x977A52, 'matte'), (0xB99B70, 'matte')

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)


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


def middle(pts):
    return tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))


def mix(p, q, t):
    return tuple(u + (v - u)*t for u, v in zip(p, q))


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


def sheet(lines, toward, key):
    """Strips between open lines of points that all look roughly the same way. key is a finish or key(i, k)."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


def out_of(place):
    return sub(place(0, 0, 1), place(0, 0, 0))


def slab(outline, place, h0, h1, face, edge=None, base=False):
    """Closed plate with any flat outline of (u, v) points, standing from h0 to h1 off the surface place(u, v, h)."""
    outline = list(outline)
    out = panel([place(u, v, h1) for u, v in outline], out_of(place), face)
    if base:
        out += panel([place(u, v, h0) for u, v in outline], sub((0, 0, 0), out_of(place)), face)
    s = 1 if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(outline, outline[1:] + outline[:1])) > 0 else -1
    for p, q in zip(outline, outline[1:] + outline[:1]):
        away = sub(place(s*(q[1] - p[1]), -s*(q[0] - p[0]), 0), place(0, 0, 0))
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], away, edge or face)
    return out


def plate(place, u0, u1, v0, v1, h0, h1, face, edge=None, base=False):
    return slab([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], place, h0, h1, face, edge, base)


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def ring(c, axis, r, n, turn=0.0):
    d = unit(axis)
    e = unit(cross(UP if abs(d[1]) < 0.9 else RIGHT, d))
    f = cross(d, e)
    return [add(add(c, e, r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)]


def turned(p, axis, rows, n, key, ends=(False, True), turn=0.0):
    """Lathe work from p along axis. rows are (distance, radius), up the outside, over the rim and down the inside."""
    d, out = unit(axis), []
    pick = key if callable(key) else (lambda i, k: key)
    loops = [ring(add(p, d, h), d, max(r, 1e-6), n, turn) for h, r in rows]
    spokes = ring((0, 0, 0), d, 1.0, n, turn)
    for i, ((h0, r0), (h1, r1)) in enumerate(zip(rows, rows[1:])):
        for k in range(n):
            j = (k + 1) % n
            away = add(spokes[k], spokes[j])
            way = add((away[0]*(h1 - h0), away[1]*(h1 - h0), away[2]*(h1 - h0)), d, r0 - r1)
            out += panel([loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]], way, pick(i, k))
    if ends[0]:
        out += panel(loops[0], sub((0, 0, 0), d), pick(0, 0))
    if ends[1]:
        out += panel(loops[-1], d, pick(len(rows) - 2, 0))
    return out


def rod(p, q, r, n, key, ends=(False, False), r1=None):
    d = sub(q, p)
    return turned(p, d, ((0, r), (sqrt(dot(d, d)), r if r1 is None else r1)), n, key, ends)


def cord(line, r, n, key, shut=False):
    """Rope or wire of n sides through a line of points. shut joins it up into a hoop."""
    loops, m, e = [], len(line), None
    for i, p in enumerate(line):
        a, b = (line[i - 1], line[(i + 1) % m]) if shut else (line[max(i - 1, 0)], line[min(i + 1, m - 1)])
        d = unit(sub(b, a))
        e = unit(add(e, d, -dot(e, d)) if e and not shut else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))      # carried along, so it never twists
        f = cross(d, e)
        loops.append([add(add(p, e, r*cos(tau*k/n)), f, r*sin(tau*k/n)) for k in range(n)])
    return loft(loops + loops[:1] if shut else loops, key)


def frame(place, u0, u1, v0, v1, rows, key):
    """Mitred moulding round a rectangle. rows are (grow, h) from its inner edge, over the top, to its outer edge."""
    loops = [[place(u0 - g, v0 - g, h), place(u1 + g, v0 - g, h), place(u1 + g, v1 + g, h), place(u0 - g, v1 + g, h)] for g, h in rows]
    out, o = [], place(0, 0, 0)
    for (g0, h0), (g1, h1), p, q in zip(rows, rows[1:], loops, loops[1:]):
        for k, (a, b) in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))):
            out += panel([p[k], p[(k + 1) % 4], q[(k + 1) % 4], q[k]], sub(place(a*(h0 - h1), b*(h0 - h1), g1 - g0), o), key)
    return out


def bead(place, p, q, w, rise, key):
    """Low ridge between two (u, v) points on a surface, closed down to it."""
    d = sqrt((q[0] - p[0])**2 + (q[1] - p[1])**2)
    a, b = (p[1] - q[1])*w/2/d, (q[0] - p[0])*w/2/d
    rows = [[place(u + a, v + b, 0), place(u, v, rise), place(u - a, v - b, 0)] for u, v in (p, q)]
    out = sheet([list(r) for r in zip(*rows)], out_of(place), key)
    for r, s in (rows, rows[::-1]):
        out += panel(r, sub(middle(r), middle(s)), key)
    return out


def corner_box(w, h, r, n):
    """Rectangle +-w by +-h with rounded corners of n points each, going round anticlockwise."""
    return [(sx*(w - r) + r*cos(t), sy*(h - r) + r*sin(t)) for sx, sy, t0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180))
            for t in ((t0 + 90*k/(n - 1))*pi/180 for k in range(n))]


def pose(pieces, at=(0, 0, 0), yaw=0.0, lie=0.0, k=1.0):
    """Tip pieces forward about X by lie, turn them about Y by yaw, scale by k and set them down at at."""
    cl, sl, cy, sy = cos(lie), sin(lie), cos(yaw), sin(yaw)

    def move(p):
        x, y, z = p[0]*k, p[1]*k, p[2]*k
        y, z = y*cl - z*sl, y*sl + z*cl
        return (at[0] + x*cy + z*sy, at[1] + y, at[2] - x*sy + z*cy)
    return [([move(p) for p in pts], key) for pts, key in pieces]


def mirrored(pieces):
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


# ----------------------------------------------------------------------------
# sunchair. Two frames that scissor and a prop. All in the side view as (z, y)
# ----------------------------------------------------------------------------
BACK, SEAT = ((0.517, 0.0), (-0.452, 0.9163)), ((-0.497, 0.0), (0.412, 0.4104))              # foot to head of each long rail
SLING = ((-0.4565, 0.8900), (-0.4612, 0.9060), (-0.4552, 0.9202), (-0.4400, 0.9262), (-0.4200, 0.9130), (-0.3880, 0.8150), (-0.3300, 0.6900), (-0.2550, 0.5650), (-0.1650, 0.4600),
         (-0.0600, 0.3850), (0.0600, 0.3420), (0.1850, 0.3300), (0.2950, 0.3500), (0.3700, 0.3880), (0.3848, 0.4202), (0.4000, 0.4268), (0.4222, 0.4085))


def rail(x, p, q, key, lod, level=True, wide=0.021, thick=0.012):
    """Chamfered ash rail at x from p to q, both (z, y). With level its foot is sawn flat to the ground."""
    d = unit((0, q[1] - p[1], q[0] - p[0]))
    n, c = (0, d[2], -d[1]), 0.005
    if lod:
        shape = ((thick, wide), (-thick, wide), (-thick, -wide), (thick, -wide))
    else:
        shape = ((thick, wide - c), (thick - c, wide), (c - thick, wide), (-thick, wide - c), (-thick, c - wide), (c - thick, -wide), (thick - c, -wide), (thick, c - wide))

    def cut(end, back, k):
        m = add((x, end[1], end[0]), d, back)
        return [add(add(m, RIGHT, a*(1 if k == 1 else 0.8)), n, b*k) for a, b in shape]

    foot = cut(p, 0, 1)
    if level:
        foot = [add(v, d, -v[1]/d[1]) for v in foot]
    if lod:
        return loft([foot, cut(q, 0, 1)], key)
    loops = ([foot] if level else [cut(p, 0, 0.55), cut(p, 0.012, 1)]) + [cut(q, -0.012, 1), cut(q, 0, 0.55)]
    return loft(loops, key, (True, True))


def bar(z, y, half, r, key, lod):
    return turned((-half, y, z), RIGHT, ((0, r), (2*half, r)), 8 if lod == 0 else 4, key, (lod == 0, lod == 0))


def sunchair(a, lod):
    a.asset('sunchair', lod)
    out = []
    along = lambda ends, t: mix(ends[0], ends[1], t)
    run = unit((0, SEAT[1][1] - SEAT[0][1], SEAT[1][0] - SEAT[0][0]))                         # along the seat rail, and square to it
    up = (0, run[2], -run[1])
    hinge, notch = along(BACK, 0.62), along(SEAT, 0.20)
    rest = (notch[0] + 0.019*run[2] + 0.0325*up[2], notch[1] + 0.019*run[1] + 0.0325*up[1])   # the prop's bar, sat in front of its tooth
    prop = along((rest, hinge), -0.03), along((rest, hinge), 1.03)
    side = rail(0.327, *BACK, ASH, lod) + rail(0.299, *SEAT, ASH2, lod) + rail(0.271, *prop, ASH3, lod, False, 0.016, 0.010)
    if lod == 0:
        for t in (0.13, 0.20, 0.27, 0.34):                                                    # four teeth to choose from, none of them right
            z, y = along(SEAT, t)
            c = add((0.299, y, z), up, 0.019)
            side += slab([(-0.020, 0), (0.006, 0), (0.006, 0.014)], lambda u, v, h: add(add(add(c, run, u), up, v), RIGHT, h), -0.011, 0.011, ASH3, ASH3, True)
        pivot = along(BACK, 0.3382)                                                           # where the two frames cross
        for z, y in (pivot, hinge):
            side += turned((0.3385, y, z), RIGHT, ((0, 0.013), (0.0025, 0.013), (0.006, 0.006)), 6, STEEL)
        side += turned((0.258, hinge[1], hinge[0]), RIGHT, ((0, 0.0065), (0.074, 0.0065)), 5, STEEL, (True, False))
    out += side + mirrored(side)
    # rails across
    f, r = along(BACK, 0.10), along(SEAT, 0.10)
    bars = ((-0.440, 0.905, 0.345, 0.0165), (0.400, 0.405, 0.312, 0.0165), (f[0], f[1], 0.330, 0.013), (r[0], r[1], 0.301, 0.013), (rest[0], rest[1], 0.310, 0.012))
    for i, (z, y, half, rad) in enumerate(bars if lod == 0 else bars[:3]):
        out += bar(z, y, half, rad, (ASH2, ASH2, ASH, ASH3, ASH)[i], lod)
    if lod == 0:                                                                              # flat stay between the seat rails, well under the sitter
        z, y = along(SEAT, 0.46)
        out += slab([(-0.022, -0.006), (0.022, -0.006), (0.022, 0.006), (-0.022, 0.006)], lambda u, v, h: add(add((h, y, z), run, u), up, v), -0.288, 0.288, ASH3, ASH3, True)
    # the sling
    cols, w = 9, 0.512/9
    rows = SLING if lod == 0 else [SLING[i] for i in (3, 7, 10, 15)]
    line = lambda z, y, drop: [(-0.256 + w*k, y - drop*(1 - (2*k/cols - 1)**2), z) for k in range(cols + 1)]
    sag = lambda y, z: 0.016 if -0.36 < z < 0.33 else 0.0
    top = [line(z, y, sag(y, z)) for z, y in rows]
    tone = lambda i, k: STRIPE if k % 2 == 0 else CREAM
    out += sheet(top if lod else top[2:], (0, 1, 0.6), tone)
    if lod == 0:
        out += sheet(top[:3], (0, 0.3, -1), tone)                                             # round the back of the bar, and tacked there
        for k in range(cols):
            out += turned((-0.256 + w*(k + 0.5), 0.8985, -0.4596), (0, -0.28, -0.96), ((0, 0.0045), (0.0028, 0)), 5, BRASS, (False, False))
        under = [[add(p, unit((0, 1, 0.6)), -0.0045) for p in row] for row in top[4:14]]
        out += sheet(under, (0, -1, -0.6), tone)
        for k, way in ((0, LEFT), (cols, RIGHT)):
            out += sheet([[row[k] for row in top[4:14]], [row[k] for row in under]], way, tone(0, 0))
    for k in range(cols):                                                                     # scalloped edge, one to a stripe
        x0 = -0.256 + w*k
        if lod == 0:
            tab = [(x0, 0.410), (x0, 0.350), (x0 + 0.18*w, 0.335), (x0 + 0.5*w, 0.327), (x0 + 0.82*w, 0.335), (x0 + w, 0.350), (x0 + w, 0.410)]
            out += slab(tab, lambda u, v, h: (u, v, 0.4195 + 0.10*(0.410 - v) + h), 0, 0.003, tone(0, k))
        else:
            out += panel([(x0, 0.425, 0.405), (x0 + 0.5*w, 0.330, 0.424), (x0 + w, 0.425, 0.405)], FRONT, tone(0, k))
    send(a, out)


# ----------------------------------------------------------------------------
# elevenses
# ----------------------------------------------------------------------------
TARTAN = (('r', 0.026), ('g', 0.012), ('y', 0.004), ('g', 0.012), ('r', 0.034), ('g', 0.012), ('y', 0.004), ('g', 0.012), ('r', 0.034), ('g', 0.012), ('y', 0.004),
          ('g', 0.012), ('r', 0.022))


def handle(c, way, r, tall, thick, key, segs=5):
    """Loop handle on the side of something round, in the plane of UP and way."""
    pts = [add(add(c, unit(way), r*sin(pi*i/segs)), UP, tall*(0.5 - i/segs)) for i in range(segs + 1)]
    return cord(pts, thick, 4, key)


def flask(at):
    rows, tones, y = [(0.020, 0.0500)], [], 0.020
    for kind, tall in TARTAN:
        y += tall
        rows.append((y, 0.0500))
        tones.append(kind)

    def weave(i, k):
        across, down = tones[i], 'g' if k % 4 == 2 else 'r'
        if across == 'y':
            return GOLD if down == 'r' else GOLD2
        return {('r', 'r'): RED, ('g', 'g'): FOREST}.get((across, down), MAROON)
    out = turned(at, UP, ((0, 0.0450), (0.004, 0.0500), (0.020, 0.0512)), 16, STEEL, (False, False)) + turned(at, UP, rows, 16, weave, (False, False))
    out += turned(at, UP, ((0.220, 0.0512), (0.232, 0.0480), (0.250, 0.0360)), 16, STEEL, (False, False))
    out += turned(at, UP, ((0.244, 0.0410), (0.249, 0.0430), (0.296, 0.0405), (0.302, 0.0360)), 16, ENAMEL)
    return out + handle(add(add(at, UP, 0.272), unit((0.8, 0, 0.6)), 0.037), (0.8, 0, 0.6), 0.023, 0.036, 0.0040, ENAMEL2)


def mug(at, way, full):
    deep, r = (0.052, 0.0325) if full else (0.008, 0.0300)
    out = turned(at, UP, ((0, 0.0290), (0.003, 0.0330), (0.060, 0.0360), (0.0640, 0.0374), (0.0640, 0.0342), (deep, r)), 12,
                 lambda i, k: BLUE if i in (2, 3) else ENAMEL if i < 4 else ENAMEL2, (False, False))
    out += panel(ring(add(at, UP, deep), UP, r, 12), UP, TEA if full else ENAMEL2)
    if full:                                                                                  # the spoon is still in it
        out += rod(add(at, (0.0115, 0.0460, -0.0115)), add(at, (0.0440, 0.1014, -0.0440)), 0.0018, 4, STEEL, (False, True), 0.0042)
    return out + handle(add(add(at, UP, 0.034), unit(way), 0.0325), way, 0.0205, 0.036, 0.0036, BLUE)


def cake_tin(at):
    out = turned(at, UP, ((0, 0.1000), (0.003, 0.1040), (0.046, 0.1040), (0.0495, 0.1056), (0.0505, 0.1018), (0.008, 0.0990)), 16,
                 lambda i, k: BLUE if i == 1 else GOLD if i in (2, 3) else STEEL)
    top = lambda u, v, h: (at[0] + u, at[1] + h, at[2] - v)
    r, n = 0.0905, 18
    arc = [(r*cos(t), r*sin(t)) for t in ((-150 + 312*i/n)*pi/180 for i in range(n + 1))]
    out += slab([(0.0, 0.0)] + arc, top, 0.010, 0.043, CAKE, CAKE2)                           # heavy cake with one slice gone
    for s, cut in ((1, -0.0215), (-1, -0.0113)):                                              # scored like a net, as it should be
        for o in (-0.045, 0.0, 0.045):
            hi = sqrt((r - 0.006)**2 - o*o)
            lo = cut if o*s > 0 else -hi                                                     # two of the lines stop at the missing slice
            c, d = 0.7071, 0.7071*s
            p = lambda t, w: top(c*t - d*(o + w), d*t + c*(o + w), 0.0444 + 0.0004*(s > 0))
            out += panel([p(lo, -0.002), p(hi, -0.002), p(hi, 0.002), p(lo, 0.002)], UP, CAKE2)
    for u, v in ((0.020, 0.058), (0.062, 0.018), (0.050, -0.040), (0.010, -0.066), (-0.022, 0.030), (-0.050, 0.052), (-0.024, 0.074), (0.030, 0.006)):
        q = [top(u + 0.0045*cos(tau*k/3 + u*90), v + 0.0045*sin(tau*k/3 + u*90), 0.0425) for k in range(3)]
        tip = top(u, v, 0.0475)
        out += [piece for k in range(3) for piece in panel([q[k], q[(k + 1) % 3], tip], sub(middle([q[k], q[(k + 1) % 3]]), top(u, v, 0.040)), CURRANT)]
    return out


def elevenses(a, lod):
    a.asset('elevenses', lod)
    y = 0.508
    if lod:
        out = plate(lambda u, v, h: (u, h, -v), -0.355, 0.355, -0.270, 0.270, 0.496, 0.520, ENAMEL, BLUE, True)
        for x in (-0.285, 0.285):
            out += rod((x, 0.498, 0.215), (x, 0.0, -0.225), 0.012, 3, STEEL2) + rod((x, 0.498, -0.215), (x, 0.0, 0.225), 0.012, 3, STEEL2)
        out += turned((0.235, 0.520, -0.140), UP, ((0, 0.050), (0.210, 0.050), (0.232, 0.042), (0.290, 0.040)), 6, lambda i, k: (RED if k % 2 else MAROON, STEEL, ENAMEL)[i])
        for x, z in ((0.020, 0.020), (-0.030, 0.170)):
            out += turned((x, 0.520, z), UP, ((0, 0.032), (0.052, 0.037)), 5, ENAMEL)
        out += turned((0.170, 0.520, 0.100), UP, ((0, 0.104), (0.036, 0.104)), 8, lambda i, k: BLUE, (False, False))
        out += panel(ring((0.170, 0.553, 0.100), UP, 0.104, 8), UP, CAKE)
        out += turned((-0.215, 0.520, 0.105), UP, ((0, 0.108), (0.008, 0.106)), 8, BLUE)
        return send(a, out)
    # enamelled tray top with a blue rolled edge
    lines = []
    for g, h in ((-0.012, 0.497), (0.0, 0.503), (0.0, 0.517), (-0.006, 0.520), (-0.013, 0.518), (-0.018, y)):
        lines.append([(u, h, -v) for u, v in corner_box(0.355 + g, 0.270 + g, 0.040 + g, 3)])
    out = []
    for i, (p, q) in enumerate(zip(lines, lines[1:])):
        for k in range(12):
            m = middle([p[k], p[(k + 1) % 12]])
            away = unit((m[0], 0, m[2]))
            way = (add(away, DOWN), away, add(away, UP), UP, sub(UP, away))[i]
            out += panel([p[k], p[(k + 1) % 12], q[(k + 1) % 12], q[k]], way, BLUE if i < 4 else ENAMEL2)
    out += panel(lines[-1], UP, ENAMEL) + panel(lines[0], DOWN, STEEL2)
    for i in range(22):                                                                      # flecks, scattered like the real stuff
        x, z = 0.315*sin(2.4*i + 0.3)*(0.35 + 0.65*((7*i) % 11)/10), 0.225*cos(1.9*i + 1.1)*(0.4 + 0.6*((5*i) % 7)/6)
        r = 0.0035 + 0.0012*(i % 3)
        out += panel([(x + r*cos(tau*k/3 + i), y + 0.0012, z + r*sin(tau*k/3 + i)) for k in range(3)], UP, FLECK)
    for x, z, r in ((0.3286, 0.2590, 0.0070), (-0.3470, -0.090, 0.0070), (-0.120, 0.2620, 0.0065)):      # and chips down to the iron
        out += turned((x, 0.5150, z), UP, ((0, r), (0.0056, 0.8*r)), 5, DARK)
    # folding legs
    for x in (-0.285, 0.285):
        for s in (1, -1):
            xs = x + 0.010*s
            out += rod((xs, 0.500, 0.215*s), (xs, 0.016, -0.232*s), 0.0095, 6, STEEL2)
            out += turned((xs, 0.0, -0.246*s), (0, 0.4840, 0.447*s), ((0.0, 0.0130), (0.034, 0.0125)), 6, RUBBER)
        out += turned((x - 0.022, 0.2672, 0.0), RIGHT, ((0, 0.012), (0.044, 0.012)), 6, STEEL, (True, True))      # where the pair cross
    for s in (1, -1):
        for h, z in ((0.070, -0.182), (0.440, 0.160)):
            out += rod((-0.285 + 0.010*s, h, z*s), (0.285 + 0.010*s, h, z*s), 0.0075, 6, STEEL)
    out += flask((0.235, y, -0.140)) + mug((0.020, y, 0.020), (-0.8, 0, 0.5), True) + mug((-0.030, y, 0.170), (-0.4, 0, -0.9), False)
    out += cake_tin((0.170, y, 0.100))
    # the lid, with the missing slice and a bone-handled knife on it
    lid = (-0.215, y, 0.105)
    out += turned(lid, UP, ((0, 0.1060), (0.010, 0.1080), (0.0135, 0.1040)), 16, lambda i, k: BLUE if i == 0 else GOLD) + panel(ring(add(lid, UP, 0.0150), UP, 0.0880, 16), UP, BLUE)
    flat = lambda u, v, h: (lid[0] + 0.80*u - 0.60*v, lid[1] + 0.0150 + h, lid[2] - 0.60*u - 0.80*v)
    out += slab([(-0.0450, 0.0040), (0.0377, -0.0328), (0.0455, 0.0040), (0.0377, 0.0408)], flat, 0, 0.033, CAKE, CAKE2)
    out += slab([(-0.076, -0.052), (0.020, -0.052), (0.034, -0.046), (0.020, -0.036), (-0.076, -0.040)], flat, 0.003, 0.0045, STEEL, STEEL, True)
    out += plate(flat, -0.142, -0.074, -0.055, -0.037, 0, 0.010, CREAM, CREAM2, True)
    send(a, out)


# ----------------------------------------------------------------------------
# weatherbox
# ----------------------------------------------------------------------------
def weatherbox(a, lod):
    a.asset('weatherbox', lod)
    face = lambda u, v, h: (-u, v, 0.0565 + h)                                                # u to the listener's right
    tip = (-0.254, 0.664, -0.150)
    root = (-0.104, 0.158, -0.036)
    if lod:
        out = block(-0.129, 0.129, 0, 0.155, -0.0565, 0.0565, HIDE)
        out += panel([face(u, v, 0.002) for u, v in ((-0.112, 0.026), (0.020, 0.026), (0.020, 0.130), (-0.112, 0.130))], FRONT, GRILLE)
        out += panel([face(u, v, 0.002) for u, v in ((0.032, 0.090), (0.112, 0.090), (0.112, 0.126), (0.032, 0.126))], FRONT, DIAL)
        out += turned(face(0.072, 0.050, 0), FRONT, ((0, 0.024), (0.014, 0.020)), 6, CREAM)
        for x0, x1, y0, y1 in ((-0.114, -0.104, 0.140, 0.210), (0.104, 0.114, 0.140, 0.210), (-0.104, 0.104, 0.202, 0.210)):
            out += block(x0, x1, y0, y1, -0.012, 0.012, HIDE2, 'd' if x1 - x0 < 0.05 else 'lr')
        return send(a, out + rod(root, tip, 0.0040, 3, STEEL))
    loops = [[(u, 0.0805 + v, z) for u, v in corner_box(0.129 - g, 0.0745 - g, 0.018, 3)] for z, g in ((-0.0565, 0.005), (-0.0515, 0.0), (0.0490, 0.0), (0.0555, 0.004))]
    out = loft(loops, HIDE, (True, True))
    trim = [[(u, 0.0805 + v, z) for u, v in corner_box(0.129 - g, 0.0745 - g, 0.018 - g/2, 3)] for z, g in ((0.0470, -0.0002), (0.0560, 0.0010), (0.0575, 0.0040), (0.0558, 0.0085))]
    for i, (p, q) in enumerate(zip(trim, trim[1:])):                                          # plated edge round the front
        for k in range(12):
            m = middle([p[k], p[(k + 1) % 12]])
            away = unit((m[0], (m[1] - 0.0805)*1.6, 0))
            out += panel([p[k], p[(k + 1) % 12], q[(k + 1) % 12], q[k]], (away, add(away, FRONT), sub(FRONT, away))[i], GRILLE)
    out += panel([face(u, v, 0.0008) for u, v in ((-0.110, 0.028), (0.018, 0.028), (0.018, 0.128), (-0.110, 0.128))], FRONT, DARK)
    out += frame(face, -0.110, 0.018, 0.028, 0.128, ((0, 0.0004), (0.002, 0.0045), (0.005, 0.0045), (0.007, 0)), GRILLE)
    for i in range(10):                                                                      # plated slats over the speaker, a leather lozenge on top
        v = 0.0345 + 0.0097*i
        out += bead(face, (-0.107, v), (0.015, v), 0.0058, 0.0036, GRILLE)
    out += plate(lambda u, v, h: face(-0.046 + 0.7071*(u - v), 0.078 + 0.7071*(u + v), h), -0.013, 0.013, -0.013, 0.013, 0.001, 0.0062, HIDE2, BRASS)
    out += plate(face, 0.034, 0.110, 0.090, 0.124, 0, 0.0025, DIAL, BRASS)
    for i in range(12):                                                                      # stations, unnamed
        u, v1 = 0.040 + 0.0058*i, 0.1165 if i % 3 else 0.1205
        out += panel([face(u - 0.0006, 0.1100, 0.0037), face(u + 0.0006, 0.1100, 0.0037), face(u + 0.0006, v1, 0.0037), face(u - 0.0006, v1, 0.0037)], FRONT, DARK)
    out += panel([face(0.040, 0.1030, 0.0037), face(0.104, 0.1030, 0.0037), face(0.104, 0.1042, 0.0037), face(0.040, 0.1042, 0.0037)], FRONT, DARK)
    out += plate(face, 0.0782, 0.0802, 0.0925, 0.1215, 0.0025, 0.0050, RED)                    # the needle, where he leaves it
    out += turned(face(0.072, 0.052, 0), FRONT, ((0, 0.0250), (0.004, 0.0250), (0.006, 0.0215), (0.0155, 0.0205), (0.0165, 0.0165)), 12, lambda i, k: BRASS if i < 2 else CREAM if i == 2 else BRASS)
    out += plate(face, 0.0710, 0.0730, 0.0590, 0.0680, 0.0160, 0.0178, RED)
    out += turned(face(0.109, 0.036, 0), FRONT, ((0, 0.0080), (0.0090, 0.0072)), 8, CREAM) + turned(face(0.036, 0.036, 0), FRONT, ((0, 0.0080), (0.0090, 0.0072)), 8, CREAM)
    # strap handle, soft with use
    line = ((0.112, 0.138), (0.1145, 0.176), (0.104, 0.198), (0.070, 0.2075), (0.0, 0.2100), (-0.070, 0.2070), (-0.104, 0.197), (-0.1145, 0.175), (-0.112, 0.138))
    loops = []
    for i, (x, y) in enumerate(line):
        p, q = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        d = unit((q[0] - p[0], q[1] - p[1], 0))
        n = (d[1]*0.0022, -d[0]*0.0022)
        loops.append([(x + n[0], y + n[1], 0.011), (x - n[0], y - n[1], 0.011), (x - n[0], y - n[1], -0.011), (x + n[0], y + n[1], -0.011)])
    out += loft(loops, HIDE2)
    for x, way in ((0.1285, RIGHT), (-0.1285, LEFT)):
        out += turned((x - 0.022*way[0], 0.140, 0), way, ((0, 0.0085), (0.0225, 0.0085), (0.0250, 0.0055)), 8, BRASS)
    # aerial, all of it
    out += turned((root[0], 0.150, root[2]), UP, ((0, 0.0090), (0.008, 0.0090), (0.013, 0.0060)), 8, STEEL)
    for t0, t1, r in ((0.0, 0.29, 0.0040), (0.29, 0.56, 0.0032), (0.56, 0.80, 0.0024), (0.80, 1.0, 0.0017)):
        out += rod(mix(root, tip, t0), mix(root, tip, t1), r, 5, STEEL, (False, True))
    out += turned(tip, sub(tip, root), ((-0.004, 0.0020), (0.0, 0.0042), (0.004, 0.0030)), 5, STEEL)
    for x in (-0.095, 0.095):
        for z in (-0.038, 0.038):
            out += block(x - 0.012, x + 0.012, 0, 0.008, z - 0.007, z + 0.007, RUBBER, 'u')
    back = lambda u, v, h: (u, v, -0.0565 - h)
    out += plate(back, -0.070, 0.070, 0.030, 0.090, 0, 0.0025, HIDE2, HIDE2)
    for x in (-0.100, 0.100):
        out += turned(back(x, 0.118, 0), REAR, ((0, 0.0050), (0.0025, 0.0040)), 6, BRASS)
    send(a, out)


# ----------------------------------------------------------------------------
# windowboat
# ----------------------------------------------------------------------------
# station: x, half beam, height of the sheer, height of the keel. Then the shape of a section, as shares of beam and depth
STATIONS = ((-1.445, 0.370, 0.600, 0.150), (-1.060, 0.466, 0.566, 0.030), (-0.630, 0.530, 0.546, 0.000), (-0.170, 0.553, 0.540, -0.010), (0.290, 0.535, 0.550, -0.010),
            (0.720, 0.443, 0.584, 0.005), (1.070, 0.294, 0.634, 0.050), (1.310, 0.136, 0.690, 0.150), (1.435, 0.014, 0.745, 0.425))
BILGE = ((0.04, 0.0), (0.40, 0.06), (0.66, 0.16), (0.83, 0.30), (0.93, 0.48), (0.98, 0.71), (1.00, 1.0))
BLOOMS = ((0xE23A3F, 'matte'), (0x5866CC, 'matte'), (0xF6B52E, 'matte'), (0xD33B74, 'matte'), (0xF7F0DC, 'matte'), (0x8E7BD0, 'matte'))


def hull(i, j, s=1, lap=0.0):
    x, b, top, low = STATIONS[i]
    f, g = BILGE[j]
    lap *= min(1.0, b/0.16)
    return (x, low + (top - low)*g - 0.35*lap, s*(b*f + lap))


def girth(x):
    """Half beam, sheer and keel at x."""
    for p, q in zip(STATIONS, STATIONS[1:]):
        if x <= q[0]:
            return mix(p[1:], q[1:], max((x - p[0])/(q[0] - p[0]), 0.0))
    return STATIONS[-1][1:]


def leaf(p, way, up, long, wide, key):
    """Folded leaf of two facets, drooping at the tip."""
    d = unit(way)
    s = unit(cross(d, up))
    n = cross(s, d)
    n = n if dot(n, up) > 0 else sub((0, 0, 0), n)
    tip, mid = add(add(p, d, long), UP, -0.28*long), add(add(p, d, 0.45*long), n, 0.20*wide)
    return panel([p, add(mid, s, wide/2), tip], n, key) + panel([p, tip, add(mid, s, -wide/2)], n, key)


def flower(p, n, r, key, turn, eye):
    """Five petals round a raised eye, six triangles."""
    rim, out = ring(add(p, unit(n), 0.25*r), n, r, 15, turn), []
    for k in range(5):
        out += panel([p, rim[3*k], rim[3*k + 2]], n, key)
    return out + panel(ring(add(p, unit(n), 0.22*r), n, 0.34*r, 3, turn), n, eye)


def clump(c, r, tall, n, seed):
    """Rough dome of leaves, darker at its skirt."""
    low = [(c[0] + r*(1 + 0.16*sin(2.1*k + seed))*cos(tau*k/n + seed), c[1], c[2] + 0.80*r*(1 + 0.16*sin(2.1*k + seed))*sin(tau*k/n + seed)) for k in range(n)]
    top = [(c[0] + 0.72*r*cos(tau*(k + 0.4)/n + seed), c[1] + tall*(0.62 + 0.16*sin(1.7*k + 2*seed)), c[2] + 0.58*r*sin(tau*(k + 0.4)/n + seed)) for k in range(n)]
    peak = (c[0] + 0.12*r*sin(seed), c[1] + tall, c[2])
    out = loft([low, top], lambda i, k: IVY if k % 2 else IVY2)
    for k in range(n):
        out += panel([top[k], top[(k + 1) % n], peak], UP, IVY2 if k % 3 else LIME)
    return out


def trail(x, s, drop, seed):
    """Strand hung over the gunwale and down the planking."""
    b, sheer, keel = girth(x)
    pts = [(x, sheer + 0.028, s*(b - 0.030)), (x + 0.010, sheer + 0.030, s*(b + 0.034))]
    for t in (0.45, 1.0):
        y = sheer - drop*t
        g = (y - keel)/(sheer - keel)
        f = next(p[0] + (q[0] - p[0])*(g - p[1])/(q[1] - p[1]) for p, q in zip(BILGE, BILGE[1:]) if g <= q[1])
        pts.append((x + 0.030*sin(2.3*seed + 3*t), y, s*(b*f + 0.034)))
    out, side = [], (0, 0.25, s)
    for p, q in zip(pts, pts[1:]):
        out += panel([add(p, RIGHT, -0.005), add(p, RIGHT, 0.005), add(q, RIGHT, 0.004), add(q, RIGHT, -0.004)], side, IVY)
    spots = [pts[1], mix(pts[1], pts[2], 0.55), pts[2], mix(pts[2], pts[3], 0.5), pts[3]]
    for i, p in enumerate(spots):
        w = 1 if (i + seed) % 2 else -1
        out += leaf(p, (0.8*w, -0.35, 0.22*s), side, 0.095, 0.070, (IVY, IVY2, LIME)[(i + seed) % 3])
    for i in (0, 2, 4):
        w = -1 if (i + seed) % 2 else 1
        out += flower(add(add(spots[i], RIGHT, 0.030*w), (0, 0.010, 0.020*s)), (0.25*w, 0.35, s), 0.034, BLOOMS[(seed + i//2) % 6], seed + i, BLOOMS[2] if (seed + i//2) % 6 != 2 else SOIL)
    return out


BEDS = ((-1.22, 0.10, 0.20, 0.17), (-1.00, -0.18, 0.24, 0.21), (-0.74, 0.20, 0.24, 0.19), (-0.02, -0.20, 0.26, 0.23), (0.14, 0.22, 0.24, 0.18), (0.44, -0.12, 0.25, 0.24),
        (0.66, 0.16, 0.23, 0.20), (0.92, -0.05, 0.21, 0.19), (1.16, 0.02, 0.15, 0.15))       # x, z, radius, height


def windowboat(a, lod):
    a.asset('windowboat', lod)
    out = []
    at = range(9) if lod == 0 else (0, 2, 4, 6, 8)
    for s in (1, -1):
        if lod == 0:                                                                          # six lapped planks a side
            for j in range(6):
                out += sheet([[hull(i, j, s, 0.014) for i in at], [hull(i, j + 1, s) for i in at]], (0, -0.25, s), (PETROL2, PETROL, PETROL, PETROL2, PETROL, PETROL3)[j])
                if j:
                    out += sheet([[hull(i, j, s) for i in at], [hull(i, j, s, 0.014) for i in at]], (0, -1, 0.2*s), PETROL2)
        else:
            out += sheet([[hull(i, j, s) for i in at] for j in (0, 2, 4, 6)], (0, -0.25, s), lambda i, k: (PETROL2, PETROL, PETROL)[i])
        rim = lambda dz, dy: [(STATIONS[i][0], STATIONS[i][2] + dy, s*max(STATIONS[i][1] + dz, 0.0)) for i in at]
        if lod == 0:
            edge = [rim(0.002, -0.030), rim(0.028, -0.026), rim(0.028, 0.010), rim(-0.022, 0.010), rim(-0.022, -0.020)]
            for p, q, way in zip(edge, edge[1:], ((0, -1, 0.3*s), (0, 0, s), UP, (0, 0, -s))):
                out += sheet([p, q], way, WHITE)
            out += sheet([rim(-0.024, -0.014), rim(-0.034, -0.085)], (0, 0, -s), OAK)
            out += panel([row[0] for row in edge], LEFT, WHITE) + panel([row[-1] for row in edge], RIGHT, WHITE)      # sawn ends
        else:
            for p, q, way in ((rim(0.028, -0.030), rim(0.028, 0.010), (0, 0, s)), (rim(0.028, 0.010), rim(-0.022, 0.010), UP)):
                out += sheet([p, q], way, WHITE)
    js = range(7) if lod == 0 else (0, 2, 4, 6)
    stern = [(hull(0, j)[2], hull(0, j)[1]) for j in js] + [(-hull(0, j)[2], hull(0, j)[1]) for j in tuple(js)[::-1]]
    astern = lambda u, v, h: (-1.445 - h, v, u)
    if lod:
        out += panel([astern(u, v, 0.030) for u, v in stern], LEFT, PETROL)
        out += slab([(1.290, 0.060), (1.436, 0.330), (1.450, 0.800), (1.396, 0.812)], lambda u, v, h: (u, v, h), -0.022, 0.022, OAK, OAK)
        soil = [[(STATIONS[i][0], STATIONS[i][2] - 0.045 + (0.03 if c == 0 else 0), c*STATIONS[i][1]) for i in at] for c in (-0.95, 0, 0.95)]
        out += sheet(soil, UP, IVY)
        for i in (0, 1, 2, 3, 5, 6, 7):
            x, z, r, tall = BEDS[i]
            out += clump((x, girth(x)[1] - 0.030, z), r, 1.15*tall, 5, 1.3*i)
        for i in range(14):
            x, z, r, tall = BEDS[(i*4) % 9]
            t, e = 2.4*i, 0.5 + 0.4*(i % 3)
            n = (cos(t)*cos(e), sin(e), sin(t)*cos(e))
            c = (x + 0.9*r*n[0], girth(x)[1] - 0.02 + 1.15*tall*(0.25 + 0.75*n[1]), z + 0.75*r*n[2])
            p = ring(c, n, 0.052, 3, t)
            out += [piece for k in range(3) for piece in panel([p[k], p[(k + 1) % 3], add(c, n, 0.018)], n, BLOOMS[i % 6])]
        for s in (1, -1):
            for x in (-1.10, -0.42, 0.30, 0.86):
                b, sheer, keel = girth(x)
                out += leaf((x, sheer + 0.02, s*(b + 0.02)), (0.25, -0.95, 0.12*s), (0, 0.2, s), 0.270, 0.200, IVY2)
        out += turned((-0.660, 0.052, 0.455), (0.50, 0.26, 0.86), ((0, 0.052), (0.138, 0.084)), 5, CLAY)
        return send(a, out)
    out += slab(stern, astern, 0, 0.030, PETROL, WHITE) + plate(astern, -0.200, 0.200, 0.385, 0.475, 0.030, 0.036, CREAM, OAK)
    out += slab([(1.000, -0.030), (1.200, 0.030), (1.345, 0.150), (1.425, 0.330), (1.450, 0.560), (1.448, 0.800), (1.396, 0.812), (1.396, 0.560), (1.372, 0.360), (1.290, 0.190),
                 (1.150, 0.080), (1.000, 0.030)], lambda u, v, h: (u, v, h), -0.022, 0.022, OAK, OAK, True)
    out += block(-1.300, 1.050, -0.160, 0.030, -0.055, 0.055, OAK, 'u')                        # footing and two chocks
    for x in (-0.800, 0.580):
        out += block(x - 0.060, x + 0.060, -0.160, 0.105, -0.370, 0.370, OAK)
    soil = [[(STATIONS[i][0] + (0.02 if i == 0 else 0), STATIONS[i][2] - 0.062 + 0.030*(1 - c*c) + 0.010*sin(3*i + 5*c), 0.95*c*STATIONS[i][1]) for i in at] for c in (-1.0, -0.5, 0.0, 0.5, 1.0)]
    out += sheet(soil, UP, lambda i, k: SOIL if (i + k) % 2 else SOIL2)
    out += block(-0.470, -0.270, 0.500, 0.528, -0.518, 0.518, PETROL3)                         # the thwart he sat on
    for s in (1, -1):
        x, (b, sheer, keel) = 0.02, girth(0.02)
        z = s*(b + 0.004)
        out += rod((x, sheer - 0.01, z), (x, sheer + 0.034, z), 0.008, 4, STEEL2)
        out += cord([(x - 0.030, sheer + 0.095, z), (x - 0.032, sheer + 0.056, z), (x, sheer + 0.032, z), (x + 0.032, sheer + 0.056, z), (x + 0.030, sheer + 0.095, z)], 0.0070, 4, STEEL2)
    for i in range(2):                                                                       # painter: two turns round the stem head, over the gunwale, along the grass
        out += cord([(1.422 + 0.0365*cos(tau*k/9), 0.770 + 0.021*i + 0.006*sin(tau*k/9 + i), 0.034*sin(tau*k/9)) for k in range(9)], 0.0105, 4, (ROPE, ROPE2)[i], True)
    out += cord([(1.418, 0.776, 0.040), (1.396, 0.757, 0.078), (1.362, 0.700, 0.132), (1.300, 0.470, 0.162), (1.262, 0.230, 0.178), (1.190, 0.040, 0.232), (1.060, 0.012, 0.330),
                 (0.920, 0.012, 0.392), (0.810, 0.012, 0.350)], 0.0105, 4, ROPE)
    out += turned((0.816, 0.0125, 0.3523), (-0.110, 0, -0.042), ((0, 0.0125), (0.022, 0.0125)), 5, ROPE2, (True, True))
    way = unit((0.50, 0.26, 0.86))                                                            # on its side: foot and rim both on the ground
    out += turned((-0.660, 0.052, 0.455), way, ((0, 0.050), (0.012, 0.054), (0.108, 0.073), (0.110, 0.083), (0.138, 0.086), (0.139, 0.076), (0.030, 0.050)), 10,
                  lambda i, k: None if i in (3, 4) and k in (2, 3) else CLAY2 if i > 4 or i == 2 else CLAY, (True, True))
    out += turned((-0.588, -0.004, 0.556), UP, ((0, 0.070), (0.020, 0.044)), 6, SOIL2)
    for i, (x, z, r, tall) in enumerate(BEDS):
        base = (x, girth(x)[1] - 0.045, z)
        out += clump(base, r, tall, 7, 1.3*i)
        for k in range(11):
            t, e = tau*k/11 + i, 0.30 + 0.38*(k % 3)
            n = (cos(t)*cos(e), sin(e), sin(t)*cos(e))
            p = (base[0] + 0.86*r*n[0], base[1] + tall*(0.22 + 0.78*n[1]), base[2] + 0.70*r*n[2])
            if k % 2 == 0 and k < 10:
                out += flower(add(p, n, 0.012), n, 0.034 + 0.004*(k % 3), BLOOMS[(2*i + k//4) % 6], t, SOIL if (2*i + k//4) % 6 == 2 else BLOOMS[2])
            else:
                out += leaf(add(p, n, -0.02), add(n, UP, 0.2), n if abs(n[1]) < 0.9 else RIGHT, 0.105, 0.060, (IVY2, LIME, IVY)[k % 3])
    for i, (x, z, tall) in enumerate(((-1.08, 0.02, 0.36), (-0.90, 0.10, 0.44), (0.30, 0.02, 0.47), (0.52, 0.08, 0.38), (0.80, -0.04, 0.33))):      # agapanthus standing up
        foot = (x, girth(x)[1] - 0.03, z)
        head = add(foot, (0.03*sin(3*i), tall, 0.03*cos(2*i)))
        out += rod(foot, head, 0.007, 3, IVY2, (False, False), 0.005)
        out += turned(add(head, UP, -0.020), UP, ((0, 0.012), (0.026, 0.048), (0.062, 0.050), (0.092, 0)), 6, lambda i, k: BLOOMS[1] if (i + k) % 2 else BLOOMS[5], (False, False))
    for i, (x, drop) in enumerate(((-1.27, 0.20), (-1.02, 0.31), (-0.80, 0.24), (-0.55, 0.28), (-0.12, 0.22), (0.16, 0.34), (0.48, 0.25), (0.86, 0.30))):
        out += trail(x, 1, drop, 2*i) + trail(x + 0.09, -1, 0.50 - drop - 0.02*(i % 2), 2*i + 1)
    send(a, out)


# ----------------------------------------------------------------------------
# pennies by the bag
# ----------------------------------------------------------------------------
# height, half width, half depth, how square, how far the top has flopped over
SACK = ((0.000, 0.110, 0.085, 0.70, 0.000), (0.016, 0.135, 0.106, 0.70, 0.000), (0.060, 0.139, 0.111, 0.76, 0.000), (0.115, 0.132, 0.105, 0.84, 0.000), (0.165, 0.108, 0.088, 0.94, 0.000),
        (0.203, 0.070, 0.060, 1.00, 0.004), (0.226, 0.036, 0.033, 1.00, 0.010), (0.246, 0.044, 0.038, 1.00, 0.018), (0.282, 0.074, 0.056, 1.00, 0.038), (0.308, 0.080, 0.050, 1.00, 0.062))


def sack(detail, seed=0.0, trim=TEAL):
    """Knitted bag of coin, crooked at two corners, tied at the neck with its top flopped towards +X. detail 0 is in the hand,
    1 on the pallet, 2 the hand one from across the yard, 3 and 4 the lower and upper rank of the pallet from there."""
    n = (14, 10, 7, 5, 5)[detail]
    use = (range(10), (0, 1, 3, 4, 5, 6, 8, 9), (0, 2, 4, 6, 9), (1, 3, 6), (1, 3, 6, 9))[detail]
    loops = []
    for i in use:
        y, rx, rz, q, lop = SACK[i]
        loop = []
        for k in range(n):
            t = tau*k/n
            c, s = cos(t), sin(t)
            calm = 0.15 if detail == 0 and k in (3, 4) else 1.0
            m = 1 + calm*(0.045*sin(3*t + 1.7*i + seed) + 0.032*cos(5*t + 2.3*i + 1.3*seed))
            if i in (1, 2):
                m += 0.13*2.718**(-((t - 0.80)/0.32)**2) + 0.10*2.718**(-((t - 3.95)/0.32)**2)
            x, z = m*rx*(1 if c >= 0 else -1)*abs(c)**q, m*rz*(1 if s >= 0 else -1)*abs(s)**q
            loop.append((lop + x, y - (0.30*x if i > 7 else 0.0), z))
        loops.append(loop)

    def knit(j, k):
        i = use[j]
        if i in (4, 8) or detail == 4 and i == 6:
            return trim if k % 2 else KNIT2
        return (KNIT, KNIT2, KNIT, KNIT3)[(k + 2*j) % 4] if detail else (KNIT, KNIT2, KNIT3, KNIT2)[(k + j) % 4]
    out = loft(loops, knit, (detail != 3, detail in (1, 2, 4)))
    if detail > 1:
        return out
    neck = lambda y, r, m: [(0.010 + r*cos(tau*k/m), y + 0.003*sin(2*tau*k/m), 0.92*r*sin(tau*k/m)) for k in range(m)]
    if detail:
        return out + cord(neck(0.226, 0.042, 6), 0.0060, 3, STRING, True)
    top = loops[-1]
    m = middle(top)
    lip = [add(add(m, sub(p, m), 0.80), UP, -0.006) for p in top]
    for k in range(n):
        j = (k + 1) % n
        out += panel([top[k], top[j], lip[j], lip[k]], UP, KNIT2)
    out += panel(lip, UP, KNIT3)
    # municipal string: twice round, a bow, two tails
    out += cord(neck(0.221, 0.0410, 8), 0.0042, 3, STRING, True) + cord(neck(0.2305, 0.0405, 8), 0.0042, 3, STRING, True)
    knot = (0.004, 0.226, 0.043)
    for s in (1, -1):
        out += cord([knot, (0.004 + 0.026*s, 0.243, 0.054), (0.004 + 0.048*s, 0.240, 0.063), (0.004 + 0.050*s, 0.222, 0.067), (0.004 + 0.026*s, 0.217, 0.058), knot], 0.0038, 3, STRING)
        out += cord([knot, (0.004 + 0.014*s, 0.206, 0.062), (0.004 + 0.022*s, 0.178, 0.083), (0.004 + 0.034*s, 0.150 - 0.012*s, 0.104)], 0.0036, 3, STRING)
    out += turned((0.004, 0.226, 0.040), (0, 0.1, 1), ((0, 0.0130), (0.0050, 0.0140), (0.0080, 0.0100)), 7, LEAD)
    # the ink: one blot and its two splashes, on the flat front
    a, b, c = loops[2][3], loops[2][4], loops[3][4]
    n_ = unit(cross(sub(b, a), sub(c, b)))
    n_ = n_ if n_[2] > 0 else sub((0, 0, 0), n_)
    e = unit(sub(b, a))
    f = cross(n_, e)
    o = add(middle([loops[2][3], loops[2][4], loops[3][3], loops[3][4]]), n_, 0.0026)
    spot = lambda u, v: add(add(o, e, u), f, v)
    blot = [(0.022, 0.002), (0.015, 0.014), (0.002, 0.019), (-0.013, 0.014), (-0.021, 0.001), (-0.015, -0.013), (0.001, -0.021), (0.016, -0.012)]
    out += panel([spot(u, v) for u, v in blot], n_, INK)
    out += panel([spot(0.025, 0.017), spot(0.030, 0.020), spot(0.025, 0.022)], n_, INK) + panel([spot(-0.024, -0.016), spot(-0.020, -0.020), spot(-0.026, -0.022)], n_, INK)
    return out + ticket((0.092, 0.118, 0.118), (0.50, 0.16, 0.85), 0.032, 0.050) + cord([(0.030, 0.222, 0.036), (0.070, 0.190, 0.084), (0.086, 0.156, 0.115)], 0.0028, 3, STRING)


def ticket(c, n, half, long, eye=True):
    """Manila tag with cut corners and a reinforced eye, hanging with its face along n."""
    n = unit(n)
    e = unit(cross(UP, n))
    f = cross(n, e)
    face = lambda u, v, h: add(add(add(c, e, u), f, v), n, h)
    out = slab([(-half, -long), (half, -long), (half, 0.55*long), (0.45*half, long), (-0.45*half, long), (-half, 0.55*long)], face, -0.0012, 0.0012, TAG, TAG, True)
    return out + (turned(face(0, 0.74*long, 0.0012), n, ((0, 0.0070), (0.0014, 0.0060)), 6, RED) if eye else [])


def coinbag(a, lod):
    a.asset('coinbag', lod)
    out = sack(0 if lod == 0 else 2, 0.6)
    if lod:
        c, n = (0.092, 0.118, 0.118), unit((0.50, 0.16, 0.85))
        e = unit(cross(UP, n))
        out += panel([add(add(c, e, u), UP, v) for u, v in ((-0.032, -0.050), (0.032, -0.050), (0.032, 0.045), (-0.032, 0.045))], n, TAG)
    send(a, out)


# x, y, z, yaw, tipped over, seed. Six stand on the boards, three lie across them and the last one is sat on the lot
LOAD = ((-0.335, 0.125, 0.205, 0.15, 0.0, 0.4), (0.010, 0.125, 0.225, -0.20, 0.0, 1.9), (0.345, 0.125, 0.212, 2.89, 0.0, 3.1),
        (-0.330, 0.125, -0.190, -0.25, 0.0, 4.6), (0.005, 0.125, -0.205, 3.00, 0.0, 5.3), (0.340, 0.125, -0.200, 3.44, 0.0, 2.6),
        (-0.330, 0.482, -0.170, 0.10, 1.5, 0.9), (0.050, 0.486, 0.215, -0.08, -1.5, 3.8), (0.305, 0.480, -0.160, -0.12, 1.5, 5.9), (-0.010, 0.384, -0.215, 0.30, 0.0, 2.2))
# the straps in side view (z, y), hooked under the deck and pulled tight over whatever sticks out
BELT = ((0.350, 0.1010), (0.4065, 0.1010), (0.4065, 0.1290), (0.311, 0.250), (0.262, 0.440), (0.166, 0.562), (-0.040, 0.598), (-0.176, 0.598), (-0.308, 0.250),
        (-0.4065, 0.1290), (-0.4065, 0.1010), (-0.350, 0.1010))


def pennyskip(a, lod):
    a.asset('pennyskip', lod)
    out = []
    for i, (x, y, z, yaw, tip, seed) in enumerate(LOAD):
        out += pose(sack((1, 3 + (i > 5))[lod], seed, (TEAL, (0x8A3B3A, 'matte'), (0x3E5C86, 'matte'))[i % 3]), (x, y, z), yaw, tip)
    if lod:
        out += block(-0.520, 0.520, 0.095, 0.128, -0.405, 0.405, BOARD, 'd') + block(-0.500, 0.500, 0, 0.095, 0.330, 0.400, BOARD2, 'udb') + block(-0.500, 0.500, 0, 0.095, -0.400, -0.330, BOARD2, 'udf')
        for x in (-0.270, 0.270):
            line = [BELT[k] for k in (2, 3, 5, 7, 8, 9)]
            for (z0, y0), (z1, y1) in zip(line, line[1:]):
                out += panel([(x - 0.028, y0, z0), (x + 0.028, y0, z0), (x + 0.028, y1, z1), (x - 0.028, y1, z1)], (0, y0 + y1 - 0.4, z0 + z1), WEB)
        return send(a, out)
    # pallet: worn boards on three bearers
    for i in range(7):
        z = -0.405 + 0.1167*i
        out += block(-0.520 + 0.006*(i % 3), 0.520 - 0.005*((i*2) % 3), 0.104 - 0.002*(i % 2), 0.126 - 0.002*(i % 2), z + 0.004, z + 0.105, (BOARD, BOARD3, BOARD2)[(i*2) % 3])
    for i, x in enumerate((-0.470, 0.0, 0.470)):
        out += block(x - 0.042, x + 0.042, 0.022, 0.103, -0.396, 0.396, (BOARD2, BOARD, BOARD2)[i])
    for z in (-0.350, 0.0, 0.350):
        out += block(-0.512, 0.512, 0.0, 0.022, z - 0.045, z + 0.045, BOARD2)
    for x in (-0.270, 0.270):                                                                 # straps, with a ratchet on the front run of each
        loops = []
        for i, (z, y) in enumerate(BELT):
            p, q = BELT[max(i - 1, 0)], BELT[min(i + 1, len(BELT) - 1)]
            d = unit((0, q[1] - p[1], q[0] - p[0]))
            n = (0, -d[2]*0.0016, d[1]*0.0016)
            loops.append([(x - 0.024, y + n[1], z + n[2]), (x + 0.024, y + n[1], z + n[2]), (x + 0.024, y - n[1], z - n[2]), (x - 0.024, y - n[1], z - n[2])])
        out += loft(loops, WEB)
        on = lambda u, v, h: (x + u, 0.1895 + 0.7850*v + 0.6195*h, 0.3588 - 0.6195*v + 0.7850*h)      # u across the strap, v up it, h off it
        out += plate(on, -0.033, 0.033, -0.036, 0.030, 0.0016, 0.0140, STEEL2) + plate(on, -0.029, 0.029, -0.004, 0.058, 0.0120, 0.0230, STEEL)
        out += rod(on(-0.038, 0.008, 0.018), on(0.038, 0.008, 0.018), 0.009, 5, STEEL, (True, True))
    for i, (x, z) in enumerate(((0.170, 0.372), (0.190, 0.360), (-0.120, 0.380), (-0.440, 0.366))):      # a few got out
        out += turned((x, 0.1265 + 0.0022*(i == 1), z), (0.05*i, 1, 0.08*(i - 1)), ((0, 0.0150), (0.0024, 0.0150)), 8, PENNY if i % 2 else PENNY2)
    for i, c, n in ((0, (-0.350, 0.240, 0.319), (0.15, 0.10, 1)), (1, (-0.015, 0.236, 0.336), (-0.12, 0.10, 1)), (2, (0.395, 0.236, 0.334), (0.30, 0.05, 1))):
        x, y, z = LOAD[i][:3]
        neck, eye = (x + 0.3*(c[0] - x), y + 0.226, z + 0.040), (c[0], c[1] + 0.034, c[2] + 0.001)
        out += ticket(c, n, 0.028, 0.042, False) + cord([neck, add(mix(neck, eye, 0.5), (0, 0.004, 0.022)), eye], 0.0030, 3, STRING)
    send(a, out)


def create(a):
    for lod in (0, 1):
        sunchair(a, lod)
        elevenses(a, lod)
        weatherbox(a, lod)
        windowboat(a, lod)
        coinbag(a, lod)
        pennyskip(a, lod)
