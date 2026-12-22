"""Hard Shoulder FM · group 89 · towpath. Two mallards, one duckling, and what changes hands beside Reg's boat.

Game axes, metres: +Y up, +Z the way a bill points, +X the bird's right. Every part is authored in place on the unposed model,
so pivots are absolute points. Colours are fixed.

drake henmallard   levels 0 1, afloat with the waterline at y 0. Bill tip z 0.2775, tail z -0.2775, crown y 0.194
  parts       body (0, 0, 0)   head (0, 0.066, 0.096)   armR (0.050, 0.084, 0.060)   armL (-0.050, 0.084, 0.060)
              footR (0.034, -0.026, -0.030)   footL (-0.034, -0.026, -0.030)       all children of body, R is +X as on the gull
  turns       about +Z takes +X to +Y, about +X takes +Y to +Z, about +Y takes +Z to +X, as on the gull
    head      about X  -25 (up) to 62 (bill down, dabbling). About Y +-70. Together keep to 40 down with 45 of turn
    arms      about Z  0 to 55 on armR, 0 to -55 on armL lifts the wing outward. About Y 0 to -25 on armR, 0 to 25 on armL swings the tip
              out. A ruffle is 4 to 10 degrees of Z. The flank under each wing is finished
    feet      about X  -45 to 40, opposite ways. Positive swings the web back, which is the stroke. Dabbling, hold both near 30
    body      to upend, turn the whole bird about X to 75 round (0, 0, 0) and drop it 0.03. Tail and feet are made to be seen
duckling      levels 0 1, afloat on y 0. body (0, 0, 0), its feet and stub wings fixed to it. head (0, 0.038, 0.026), about X -20 to 45, about Y +-55.
              Bill tip z 0.101, tail z -0.084, crown y 0.088

logtin        on y 0, faces +Z, 0.276 x 0.207 x 0.104. Parts body, lid. lid (0, 0.080, -0.101) turns about X, 0 shut, -105 open, no further than
              -115. It swings back to z -0.21 and up to y 0.29. Takings lie between y 0.006 and 0.020
gatebook      one body on y 0, 0.436 x 0.296, head at -Z, fold along Z at x 0. Read it from +Z, where your right hand is -X
  pages       two flat planes at y 0.0200. Right-hand page corners x -0.042 to -0.209, z -0.142 to 0.142. Left-hand page the same at +X.
              Labels at y 0.0210, up. A line of writing runs from +X to -X, and its top is towards -Z
  rules       green, y 0.0203, both pages, x 0.047 to 0.201 either side, at z -0.104 -0.078 -0.052 -0.026 0 0.026 0.052 0.078 0.104
  open line   every line ends in a small green stamp but one: right-hand page, z 0.026, empty kingfisher box at (-0.197, 0.0204, 0.0185)
  pencil      along X, x 0.060 to 0.135, z -0.136, on the left-hand page at its far edge
codcone       one body, tip at (0, 0, 0), upright, 0.22 high, mouth radius 0.048 and lower at the front. Fish faces +Z
"""
from math import cos, sin, sqrt, pi, tau, radians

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
    """Tapering round form of n sides through a line of points. Facets count from side, the direction of the first corner."""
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


def turned(c, prof, n, key, ends=(False, False), axis=UP):
    """Revolved form. prof is (distance along axis, radius)."""
    s = unit(cross(axis, RIGHT if abs(axis[0]) < 0.9 else UP))
    t = cross(axis, s)
    return loft([[add(add(add(c, axis, y), s, r*cos(tau*(k + 0.5)/n)), t, r*sin(tau*(k + 0.5)/n)) for k in range(n)] for y, r in prof], key, ends)


def twin(pieces):
    """The same thing on the other side."""
    return [([(-x, y, z) for x, y, z in reversed(pts)], key) for pts, key in pieces]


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
# mallards
# ----------------------------------------------------------------------------
HEAD, WING, FOOT = (0, 0.066, 0.096), (0.050, 0.084, 0.060), (0.034, -0.026, -0.030)
CHESTNUT, CHESTNUT2, GREY, GREY2, BACK, SOOT, SOOT2, CHALK = (0x5F3522, 'matte'), (0x6E4029, 'matte'), (0xC8CBC6, 'matte'), (0xB7BBB6, 'matte'), (0x8A8276, 'matte'), (0x17191C, 'matte'), (0x24282B, 'matte'), (0xEAE7DB, 'matte')
GREEN, GREEN2, GREEN3, SHEEN, COLLAR = (0x0F5B45, 'paint'), (0x0B4637, 'paint'), (0x1B7A57, 'paint'), (0x24507A, 'paint'), (0xF3EEDD, 'matte')
KHAKI, KHAKI2, HONEY, BUFF, UMBER = (0x97784D, 'matte'), (0x7F6240, 'matte'), (0xC8A468, 'matte'), (0xD9BE8C, 'matte'), (0x54402A, 'matte')
SPEC, SPEC2, ORANGE, ORANGE2, EYE, GLINT = (0x2A58C4, 'metal'), (0x1B3C93, 'metal'), (0xE9772B, 'paint'), (0xC95F1E, 'paint'), (0x120D0B, 'metal'), (0xFFFFFF, 'paint')

#        z      half width  top     widest   bottom
HULL = ((-0.232, 0.020, 0.074, 0.062, 0.050), (-0.190, 0.047, 0.084, 0.052, 0.014), (-0.130, 0.076, 0.096, 0.042, -0.020), (-0.060, 0.091, 0.102, 0.036, -0.038), (0.010, 0.093, 0.100, 0.034, -0.044),
        (0.065, 0.083, 0.092, 0.034, -0.040), (0.105, 0.062, 0.080, 0.034, -0.026), (0.132, 0.034, 0.060, 0.032, -0.002), (0.143, 0.012, 0.042, 0.028, 0.014))
#        z       half width  widest  height over it   from and to, degrees above the horizontal
BLADE = ((0.074, 0.070, 0.036, 0.052, 74, 22), (0.036, 0.0965, 0.036, 0.069, 83, -4), (-0.026, 0.1005, 0.038, 0.072, 84, -12), (-0.084, 0.0965, 0.041, 0.069, 84, -10), (-0.130, 0.0840, 0.048, 0.060, 84, 0),
         (-0.176, 0.0600, 0.060, 0.044, 84, 10), (-0.214, 0.0340, 0.074, 0.026, 82, 22), (-0.238, 0.0160, 0.084, 0.010, 78, 40))


def rib(row, n):
    z, w, top, wide, low = row
    out = []
    for k in range(n):
        t = tau*(k + 0.5)/n
        out.append((w*cos(t), wide + (top - wide if sin(t) > 0 else wide - low)*sin(t), z))
    return out


def plumage(drake, n):
    """Colour for a facet of the body, by band from the tail and position round it."""
    def pick(i, k):
        z, high = (HULL_AT[i] + HULL_AT[i + 1])/2, sin(tau*(k + 1)/n)
        if drake:
            if z < -0.150:
                return SOOT if (i + k) % 3 else SOOT2
            if z > 0.045:
                return CHESTNUT2 if (i + 2*k) % 3 == 0 else CHESTNUT
            return BACK if high > 0.80 else GREY2 if (2*i + k) % 3 == 0 else GREY
        if high < -0.55:
            return BUFF
        return (KHAKI, UMBER, HONEY, KHAKI2, HONEY)[(3*i + 2*k) % 5]
    return pick


HULL_AT = []


def duck_body(drake, lod):
    n, rows = (12, 7)[lod], HULL if lod == 0 else tuple(HULL[k] for k in (0, 2, 4, 6, 8))
    HULL_AT[:] = [r[0] for r in rows]
    out = loft([rib(r, n) for r in rows], plumage(drake, n), (True, True))
    vane, edge = (CHALK, GREY) if drake else (BUFF, KHAKI2)
    if lod:
        return out + panel([(-0.030, 0.066, -0.215), (0.030, 0.066, -0.215), (0.016, 0.074, -0.2775), (-0.016, 0.074, -0.2775)], UP, vane) + panel([(-0.030, 0.064, -0.215), (0.030, 0.064, -0.215), (0.016, 0.072, -0.2775), (-0.016, 0.072, -0.2775)], DOWN, edge)
    for j, ang in enumerate((-26, -13, 0, 13, 26)):                                             # five tail feathers, the middle one on top
        t = radians(ang)
        d, s = (sin(t), 0.10, -cos(t)), (cos(t), 0.0, sin(t))
        root, h, ln = (0.020*sin(t), 0.064 - 0.0022*abs(j - 2), -0.205), 0.0026, 0.0725 - 0.009*abs(j - 2)
        P = lambda f, w, u: add(add(add(root, d, f*ln), s, w), UP, u)
        shape = ((0.0, 0.010), (0.70, 0.0125), (1.0, 0.004))
        top = [P(f, -w, h) for f, w in shape] + [P(f, w, h) for f, w in reversed(shape)]
        out += panel(top, UP, vane if j % 2 == 0 else edge) + panel([add(p, UP, -h) for p in top], DOWN, edge)
    if drake:                                                                                   # the curl
        for x in (-0.006, 0.006):
            line = [(x, 0.076, -0.196), (x, 0.094, -0.222), (0.8*x, 0.110, -0.224), (0.6*x, 0.114, -0.208), (0.6*x, 0.106, -0.200)]
            out += cord(line, (0.0050, 0.0052, 0.0044, 0.0032, 0.0012), 4, SOOT, (False, True))
    return out


def blade(drake, lod):
    """Right wing, folded. Outside, inside and the edges between, so it can lift off the flank."""
    m = 5 if lod == 0 else 2
    rows = BLADE if lod == 0 else tuple(BLADE[k] for k in (0, 2, 4, 7))
    at = lambda r, c, lift: ((r[1] + lift)*cos(radians(r[4] + (r[5] - r[4])*c/m)), r[2] + (r[3] + lift)*sin(radians(r[4] + (r[5] - r[4])*c/m)), r[0])
    skin, lining = [[[at(r, c, lift) for c in range(m + 1)] for r in rows] for lift in (0.0045, -0.0005)]
    out, axis = [], lambda z: (0.0, 0.040, z)
    for i, (p, q, u, v) in enumerate(zip(skin, skin[1:], lining, lining[1:])):
        z = (p[0][2] + q[0][2])/2
        for c in range(m):
            if drake:
                key = SOOT2 if z < -0.150 else BACK if c == 0 else GREY2 if (i + c) % 2 else (0xA59C8E, 'matte')
            else:
                key = UMBER if z < -0.185 else (HONEY, UMBER, KHAKI, HONEY, KHAKI2)[(2*i + 3*c) % 5]
            if lod == 0 and c == m - 1 and -0.135 < z < -0.080 or lod and c == 1 and -0.135 < z < -0.060:
                key = SPEC
            mid = middle([p[c], p[c + 1], q[c + 1], q[c]])
            out += panel([p[c], p[c + 1], q[c + 1], q[c]], sub(mid, axis(mid[2])), key)
            out += panel([u[c], u[c + 1], v[c + 1], v[c]], sub(axis(mid[2]), mid), CHALK if drake else BUFF) if lod == 0 else []
        if lod == 0:
            for c, way in ((0, (-1, 0.4, 0)), (m, (0.2, -1, 0))):
                out += panel([p[c], q[c], v[c], u[c]], way, SOOT2 if drake else UMBER)
    if lod == 0:
        out += panel(skin[0] + lining[0][::-1], FRONT, GREY2 if drake else KHAKI) + panel(skin[-1] + lining[-1][::-1], REAR, SOOT2 if drake else UMBER)
        for f0, f1, key in ((-0.02, 0.10, CHALK), (0.10, 0.18, SOOT), (0.86, 0.94, SOOT), (0.94, 1.05, CHALK)):      # bars either side of the speculum
            a, b = BLADE[3], BLADE[4]
            r0, r1 = mix(a, b, f0), mix(a, b, f1)
            out += panel([at(r0, m - 1.02, 0.0058), at(r1, m - 1.02, 0.0058), at(r1, m, 0.0058), at(r0, m, 0.0058)], (1, 0.1, 0), key)
        out += panel([at(mix(BLADE[3], BLADE[4], f), c, 0.0056) for f, c in ((0.20, m - 0.55), (0.84, m - 0.50), (0.84, m - 0.25), (0.20, m - 0.30))], (1, 0.1, 0), SPEC2)
    return out


def web(lod):
    """Right foot, hanging a little forward: shank, three toes and the skin between them."""
    x, y, z = FOOT
    ankle = (x + 0.002, y - 0.046, z - 0.012)
    toes = [add(ankle, d) for d in ((-0.020, -0.026, 0.036), (0.002, -0.031, 0.046), (0.024, -0.026, 0.034))]
    out = cord([(x, y + 0.012, z), ankle], (0.0085, 0.0048), 5 if lod == 0 else 3, ORANGE2)
    skin = [ankle, toes[0], mix(mix(toes[0], toes[1], 0.5), ankle, 0.14), toes[1], mix(mix(toes[1], toes[2], 0.5), ankle, 0.14), toes[2]] if lod == 0 else [ankle] + toes
    for a, b in zip(skin[1:], skin[2:]):
        out += panel([ankle, a, b], (0, 0.8, 0.6), ORANGE) + panel([add(ankle, UP, -0.0016), add(a, UP, -0.0016), add(b, UP, -0.0016)], (0, -0.8, -0.6), ORANGE2)
    if lod == 0:
        for t in toes:
            out += cord([ankle, add(t, sub(t, ankle), 0.10)], (0.0036, 0.0016), 3, ORANGE, (False, True))
        out += cord([ankle, add(ankle, (0.0, -0.004, -0.014))], (0.0036, 0.0012), 3, ORANGE2, (False, True))
    return out


def bill(rows, n, key, nail):
    """Spatulate bill. rows are (z, half width, top, bottom)."""
    loops = []
    for z, w, top, low in rows:
        c, h = (top + low)/2, (top - low)/2
        loops.append([(w*cos(tau*(k + 0.5)/n), c + h*max(-0.72, min(1.0, 1.10*sin(tau*(k + 0.5)/n))), z) for k in range(n)])
    return loft(loops, lambda i, k: nail if i == len(rows) - 2 else key(i, sin(tau*(k + 1)/n)), (False, True))


def eye(c, r, way, n):
    """Wet black bead with the sky in it."""
    s = unit(cross(UP, way))
    t = cross(way, s)
    rim = [add(add(c, s, r*cos(tau*k/n)), t, r*sin(tau*k/n)) for k in range(n)]
    dome = [add(add(add(c, s, 0.55*r*cos(tau*k/n)), t, 0.55*r*sin(tau*k/n)), way, 0.45*r) for k in range(n)]
    out = []
    for k in range(n):
        j = (k + 1) % n
        out += panel([rim[k], rim[j], dome[j], dome[k]], add(sub(middle([rim[k], rim[j]]), c), way, r), EYE)
    out += panel(dome, way, EYE)
    g = add(add(add(c, t, 0.36*r), s, 0.24*r), way, 0.62*r)
    return out + panel([add(add(g, s, i*0.24*r), t, j*0.24*r) for i, j in ((-1, 0), (0, -1), (1, 0), (0, 1))], way, GLINT)


def duck_head(drake, lod):
    n = (10, 6)[lod]
    line = [((0, 0.050, 0.090), 0.0370), ((0, 0.078, 0.102), 0.0330), ((0, 0.096, 0.112), 0.0290), ((0, 0.105, 0.118), 0.0275), ((0, 0.124, 0.136), 0.0245), ((0, 0.144, 0.158), 0.0260),
            ((0, 0.158, 0.180), 0.0300), ((0, 0.164, 0.202), 0.0285), ((0, 0.161, 0.219), 0.0185), ((0, 0.158, 0.226), 0.0080)]
    if lod:
        line = [line[k] for k in (0, 2, 4, 6, 8)]

    def pick(i, k):
        high = cos(tau*(k + 1)/n)                                                              # 1 along the nape and crown, 0 at the sides
        if drake:
            if lod:
                return CHESTNUT if i == 0 else GREEN if k % 2 else GREEN2
            return (CHESTNUT, CHESTNUT2)[k % 2] if i < 2 else COLLAR if i == 2 else SHEEN if (i, k % 5) in ((5, 0), (6, 1)) else (GREEN, GREEN2, GREEN3)[(i + 2*k) % 3]
        if high > 0.75:
            return UMBER
        if not lod and i >= 5 and -0.10 < high < 0.45:
            return UMBER                                                                      # stripe through the eye
        return (BUFF, HONEY, KHAKI)[(i + 2*k) % 3] if i < 5 - 3*lod else BUFF
    out = cord([p for p, r in line], [r for p, r in line], n, pick, (True, True), side=(0, 0.7, -0.7) if n else None)
    base, dark = ((0xD8BC3E, 'paint'), (0xB79A2C, 'paint')) if drake else ((0xD07F33, 'paint'), (0x6A4A2C, 'paint'))
    rows = ((0.2120, 0.0135, 0.1735, 0.1470), (0.2260, 0.0122, 0.1655, 0.1465), (0.2420, 0.0116, 0.1585, 0.1465), (0.2580, 0.0124, 0.1545, 0.1465), (0.2700, 0.0116, 0.1528, 0.1470), (0.2775, 0.0066, 0.1515, 0.1480))
    rows = rows if lod == 0 else (rows[0], rows[3], rows[5])
    out += bill(rows, (8, 5)[lod], lambda i, h: dark if h < -0.2 or (not drake and h > 0.8 and i < 3) else base, SOOT)
    way = unit((0.93, 0.16, 0.32))
    e = eye((0.0258, 0.1700, 0.1990), 0.0060, way, 7) if lod == 0 else panel([(0.0268, 0.1640, 0.1930), (0.0250, 0.1640, 0.2050), (0.0232, 0.1750, 0.2040), (0.0250, 0.1750, 0.1930)], way, EYE)
    out += e + twin(e)
    if lod == 0:
        for s in (-1, 1):                                                                       # nostrils, and the line that looks like a smile
            out += panel([(s*0.0095, 0.1660, 0.2285), (s*0.0098, 0.1652, 0.2345), (s*0.0108, 0.1632, 0.2345), (s*0.0108, 0.1638, 0.2285)], (s, 0.7, 0.2), SOOT)
            out += panel([(s*0.0142, 0.1555, 0.2140), (s*0.0129, 0.1510, 0.2420), (s*0.0129, 0.1497, 0.2420), (s*0.0142, 0.1538, 0.2140)], (s, 0, 0.1), SOOT)
    return out


def mallard(a, name, lod):
    drake = name == 'drake'
    a.asset(name, lod)
    send(a, duck_body(drake, lod))
    a.part('head', HEAD)
    send(a, duck_head(drake, lod))
    wing, foot = blade(drake, lod), web(lod)
    for tag, s in (('R', 1), ('L', -1)):
        a.part('arm' + tag, (s*WING[0], WING[1], WING[2]))
        send(a, wing if s > 0 else twin(wing))
        a.part('foot' + tag, (s*FOOT[0], FOOT[1], FOOT[2]))
        send(a, foot if s > 0 else twin(foot))


# ----------------------------------------------------------------------------
# duckling
# ----------------------------------------------------------------------------
DOWNY, DOWNY2, DOWNY3, CHOC, CHOC2, STUB = (0xE8C150, 'matte'), (0xDDB03C, 'matte'), (0xF2D888, 'matte'), (0x4C3423, 'matte'), (0x5E4430, 'matte'), (0x5C5148, 'paint')
PUFF = ((-0.084, 0.007, 0.049, 0.044, 0.038), (-0.066, 0.023, 0.052, 0.031, 0.010), (-0.034, 0.035, 0.056, 0.023, -0.013), (0.002, 0.038, 0.055, 0.020, -0.018), (0.032, 0.030, 0.046, 0.019, -0.012), (0.049, 0.013, 0.034, 0.018, 0.004))


def duckling(a, lod):
    a.asset('duckling', lod)
    n = (9, 6)[lod]
    rows = PUFF if lod == 0 else (PUFF[0], PUFF[2], PUFF[4], PUFF[5])
    loops = []
    for i, r in enumerate(rows):                                                                # down stands out in tufts
        c = (0.0, r[3], r[0])
        loops.append([add(c, sub(p, c), 1.0 + (0.055 if (i + k) % 2 else -0.045)*(lod == 0)) for k, p in enumerate(rib(r, n))])

    def coat(i, k):
        high = sin(tau*(k + 1)/n)
        if high > 0.45:
            return DOWNY if lod == 0 and i == 2 and k % 2 else CHOC if (i + k) % 3 else CHOC2   # pale spots on a dark back
        return DOWNY3 if high < -0.4 else (DOWNY, DOWNY2)[(i + k) % 2]
    out = loft(loops, coat, (True, True))
    if lod == 0:
        for s in (-1, 1):
            tip, root = (s*0.042, 0.027, -0.030), (s*0.0365, 0.036, 0.012)                      # wings, if you can call them that
            pad = [root, (s*0.0405, 0.044, -0.006), tip, (s*0.0420, 0.020, -0.004)]
            m = (s*0.0445, 0.032, -0.008)
            for p, q in zip(pad, pad[1:] + pad[:1]):
                out += panel([m, p, q], (s, 0.2, 0), CHOC2)
            ankle = (s*0.016, -0.030, -0.010)                                                   # little dark feet, part of the body
            out += cord([(s*0.015, -0.010, -0.006), ankle], (0.0040, 0.0026), 3, STUB)
            web_ = [add(ankle, d) for d in ((-0.010, -0.010, 0.013), (0.001, -0.012, 0.018), (0.012, -0.010, 0.012))]
            for p, q in zip(web_, web_[1:]):
                out += panel([ankle, p, q], (0, 0.8, 0.5), STUB) + panel([ankle, p, q], (0, -0.8, -0.5), STUB)
    send(a, out)
    a.part('head', (0, 0.038, 0.026))
    m = (8, 5)[lod]
    line = [((0, 0.030, 0.022), 0.0205), ((0, 0.046, 0.030), 0.0180), ((0, 0.061, 0.042), 0.0210), ((0, 0.067, 0.058), 0.0205), ((0, 0.063, 0.071), 0.0130), ((0, 0.061, 0.077), 0.0050)]
    line = line if lod == 0 else [line[0], line[2], line[4]]

    def cap(i, k):
        high = cos(tau*(k + 1)/m)
        return CHOC if high > 0.55 or (lod == 0 and i == 3 and abs(high) < 0.2) else (DOWNY, DOWNY3)[(i + k) % 2]
    out = cord([p for p, r in line], [r for p, r in line], m, cap, (True, True), side=(0, 0.7, -0.7))
    rows = ((0.0730, 0.0082, 0.0685, 0.0555), (0.0850, 0.0074, 0.0628, 0.0550), (0.0950, 0.0072, 0.0600, 0.0552), (0.1010, 0.0042, 0.0586, 0.0558))
    out += bill(rows if lod == 0 else (rows[0], rows[3]), (6, 4)[lod], lambda i, h: STUB, STUB if lod else (0x7C6A58, 'paint'))
    way = unit((0.93, 0.14, 0.34))
    e = eye((0.0182, 0.0705, 0.0575), 0.0044, way, 5) if lod == 0 else panel([(0.0195, 0.066, 0.053), (0.0180, 0.066, 0.062), (0.0170, 0.074, 0.061), (0.0185, 0.074, 0.053)], way, EYE)
    send(a, out + e + twin(e))


# ----------------------------------------------------------------------------
# relief. F(u, v, h): u to the right of whoever faces it, v up, h towards them
# ----------------------------------------------------------------------------
def shape(F, pts, h, key):
    return panel([F(u, v, h) for u, v in pts], sub(F(0, 0, 1.0), F(0, 0, 0.0)), key)


def bloom(F, u, v, r, h, dark, light, rise):
    """Pressed rose: petals lapping round a tight middle, standing rise off the metal at its heart."""
    out, look, up = [], sub(F(0, 0, 1.0), F(0, 0, 0.0)), rise/0.47
    for ring_, (n, r0, r1, h0, h1, off) in enumerate(((6, 1.0, 0.52, 0.0, 0.30, 0.0), (5, 0.62, 0.22, 0.26, 0.46, 0.5))):
        for k in range(n):
            t0, t1, tm = tau*(k + off)/n, tau*(k + 1.06 + off)/n, tau*(k + 0.5 + off)/n
            P = lambda t, q, z: F(u + r*q*cos(t), v + r*q*sin(t), h + up*z)
            out += panel([P(t0, r0*0.90, h0), P(tm, r0, h0), P(tm, r1, h1)], look, light) + panel([P(tm, r0, h0), P(t1, r0*0.90, h0 + 0.03), P(t1, r1, h1), P(tm, r1, h1)], look, dark if (k + ring_) % 2 else light)
    return out + panel([F(u + r*0.24*cos(tau*k/5), v + r*0.24*sin(tau*k/5), h + rise) for k in range(5)], look, dark)


def leaf(F, u, v, ln, t, h, key):
    a, b, look = (cos(t), sin(t)), (-sin(t), cos(t)), sub(F(0, 0, 1.0), F(0, 0, 0.0))
    P = lambda i, j, z: F(u + ln*(i*a[0] + j*b[0]), v + ln*(i*a[1] + j*b[1]), h + z)
    return panel([P(0, 0, 0), P(0.5, -0.24, 0), P(1, 0, 0), P(0.5, 0, 0.0008)], look, key) + panel([P(0, 0, 0), P(0.5, 0, 0.0008), P(1, 0, 0), P(0.5, 0.24, 0)], look, key)


# ----------------------------------------------------------------------------
# logtin
# ----------------------------------------------------------------------------
TIN, TIN2, IVORY, IVORY2, GILT, LACQUER, COIN, COIN2, STUBS = (0xA9271F, 'paint'), (0x7F1B18, 'paint'), (0xF1E5C5, 'paint'), (0xDDCDA3, 'paint'), (0xC79C43, 'metal'), (0xB99449, 'metal'), (0xD9AE4C, 'metal'), (0xB98C33, 'metal'), (0xF6F3E9, 'matte')
PINK, PINK2, VINE = (0xD9574E, 'paint'), (0xE98778, 'paint'), (0x3F7A4E, 'paint')


def outline(hx, hz, r, y, lod):
    """Rounded rectangle, twelve points near and eight far."""
    f = (0.0, 0.5, 1.0) if lod == 0 else (0.0, 1.0)
    return [(sx*(hx - r) + r*cos(pi/2*(q + g)), y, sz*(hz - r) + r*sin(pi/2*(q + g))) for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))) for g in f]


def inside(p, q, key):
    """Band between two loops, looking in at the middle."""
    n = len(p)
    return [piece for k in range(n) for piece in panel([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], tuple(-c for c in sub(middle([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]), middle(p + q))), key)]


HINGE = (0, 0.080, -0.1010)


def logtin(a, lod):
    a.asset('logtin', lod)
    R = lambda hx, hz, y: outline(hx, hz, 0.022, y, lod)
    near = lod == 0
    out = loft([R(0.1335, 0.0990, 0.0), R(0.1360, 0.1010, 0.004), R(0.1360, 0.1010, 0.080)] if near else [R(0.1360, 0.1010, 0.0), R(0.1360, 0.1010, 0.080)], TIN, (near, False))
    lip, wall_, floor = R(0.1360, 0.1010, 0.080), R(0.1335, 0.0985, 0.0800), R(0.1335, 0.0985, 0.0060)
    for k in range(len(lip) if near else 0):
        j = (k + 1) % len(lip)
        out += panel([lip[k], lip[j], wall_[j], wall_[k]], UP, GILT)
    out += inside(wall_, floor, LACQUER) + panel(floor, UP, LACQUER)
    F = lambda u, v, h=0.0: (-u, 0.040 + v, 0.1010 + h)                                         # front, u runs to -X
    out += shape(F, [(-0.092, -0.026), (0.092, -0.026), (0.100, 0.0), (0.092, 0.026), (-0.092, 0.026), (-0.100, 0.0)], 0.0012, IVORY)
    if near:
        out += bloom(F, 0, 0, 0.021, 0.0012, PINK, PINK2, 0.0013)
        for u, t in ((0.022, 0.25), (0.022, -0.35), (-0.022, pi - 0.25), (-0.022, pi + 0.35)):
            out += leaf(F, u, 0, 0.030, t, 0.0012, VINE)
    # takings: pound coins and the white halves of tickets
    spots = ((-0.082, 0.020, 0.0, 0.0), (-0.060, -0.012, 0.0, 0.0), (-0.092, -0.030, 0.12, 0.0), (-0.070, 0.008, 0.10, 0.3), (-0.040, 0.030, 0.0, 0.0), (-0.034, -0.040, 0.0, 0.0), (-0.052, 0.012, 0.16, -0.2), (-0.076, -0.014, 0.05, 0.1), (-0.018, 0.004, 0.0, 0.0), (0.010, 0.046, 0.0, 0.0))
    for k, (x, z, tx, tz) in enumerate(spots if near else spots[:4]):
        y = 0.0062 + (0.0032 if k in (3, 6, 7) else 0.0)
        up_ = unit((tz, 1.0, tx))
        c = (x, y, z)
        side_ = unit(cross(up_, RIGHT))
        face_ = [add(add(add(c, up_, 0.0033), side_, 0.0082*cos(tau*j/6)), cross(up_, side_), 0.0082*sin(tau*j/6)) for j in range(6)]
        out += turned(c, ((0.0, 0.0113), (0.0030, 0.0113)), 8, COIN2, (False, True), up_) + panel(face_, up_, COIN) if near else panel([(x + 0.012*cos(tau*j/5), y + 0.004, z + 0.012*sin(tau*j/5)) for j in range(5)], UP, COIN)
    for k in range(11 if near else 3):
        x, z, t, y = 0.045 + 0.022*(k % 4) - 0.012*(k % 3), -0.055 + 0.011*k if near else -0.03 + 0.03*k, 0.9*k, 0.0070 + 0.0011*k
        c, s = cos(t), sin(t)
        w, d = 0.0125, 0.021
        pts = [(x + i*w*c + j*d*s, y + (0.004 if (i, j) == (1, 1) and near else 0.0), z - i*w*s + j*d*c) for i, j in ((-1, -1), (1, -1), (1, 1), (0.3, 0.86), (-0.4, 1.05), (-1, 0.9))] if near else [(x + i*w*c + j*d*s, y, z - i*w*s + j*d*c) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        out += panel(pts, UP, STUBS)
        if near:
            out += panel([(x + i*w*c + j*d*s, y + 0.0004, z - i*w*s + j*d*c) for i, j in ((-0.8, -0.80), (0.8, -0.80), (0.8, -0.55), (-0.8, -0.55))], UP, (0x4C8A6A, 'matte') if k % 3 else TIN)
    if near:
        for x in (-0.075, 0.075):
            out += turned((x - 0.013, 0.0800, -0.1018), ((0.0, 0.0024), (0.026, 0.0024)), 6, GILT, (True, True), RIGHT)
    send(a, out)
    a.part('lid', HINGE)
    out = loft([R(0.1380, 0.1035, 0.0775), R(0.1380, 0.1035, 0.0985), R(0.1340, 0.0995, 0.1030)], lambda i, k: TIN if i == 0 else TIN2, (False, False)) + panel(R(0.1340, 0.0995, 0.1030), UP, TIN)
    rim, soffit = R(0.1365, 0.1020, 0.0775), R(0.1365, 0.1020, 0.1005)
    out += inside(rim, soffit, LACQUER) + panel(soffit, DOWN, LACQUER)
    T = lambda u, v, h=0.0: (-u, 0.1030 + h, -v)                                                # top, seen from +Z, v runs to the hinge
    out += shape(T, [(-0.105, -0.072), (0.105, -0.072), (0.118, -0.058), (0.118, 0.058), (0.105, 0.072), (-0.105, 0.072), (-0.118, 0.058), (-0.118, -0.058)], 0.0002, IVORY)
    if near:
        for u, v, r in ((0.0, 0.0, 0.030), (-0.066, 0.020, 0.019), (0.066, -0.020, 0.019)):
            out += bloom(T, u, v, r, 0.0002, PINK, PINK2, 0.0008)                               # pressed shallow: the lid stops at y 0.104
        for u, v, t, ln in ((0.028, 0.010, 0.45, 0.034), (0.026, -0.014, -0.65, 0.030), (-0.028, -0.010, pi + 0.45, 0.034), (-0.026, 0.014, pi - 0.65, 0.030), (0.0, 0.030, 1.35, 0.026), (0.0, -0.030, -1.75, 0.026)):
            out += shape(T, [(u, v), (u + ln*(0.5*cos(t) + 0.22*sin(t)), v + ln*(0.5*sin(t) - 0.22*cos(t))), (u + ln*cos(t), v + ln*sin(t)), (u + ln*(0.5*cos(t) - 0.22*sin(t)), v + ln*(0.5*sin(t) + 0.22*cos(t)))], 0.0005, VINE)
        out += block((0, 0.0860, 0.1039), (0.026, 0.012, 0.0010), GILT, 'k')                    # thumb plate
    else:
        out += shape(T, [(0.030*cos(tau*k/6), 0.030*sin(tau*k/6)) for k in range(6)], 0.0009, PINK)
    send(a, out)


# ----------------------------------------------------------------------------
# gatebook. Read from +Z, so the right-hand page is the one at -X
# ----------------------------------------------------------------------------
CLOTH, CLOTH2, WORN, BOARD, PAGE, PAGE2, FORE, RULE, KING = (0x2C5788, 'matte'), (0x244870, 'matte'), (0x7694B3, 'matte'), (0xB8A078, 'matte'), (0xF3EAD0, 'matte'), (0xE9DDBE, 'matte'), (0xD9CBA6, 'matte'), (0x4E8F6A, 'matte'), (0x0C7FA3, 'matte')
LEAF = ((0.0, 0.0090), (0.0045, 0.0145), (0.0130, 0.0182), (0.0280, 0.0198), (0.0420, 0.0200), (0.2090, 0.0200))


def gatebook(a, lod):
    a.asset('gatebook', lod)
    near, out, z0, z1 = lod == 0, [], -0.1420, 0.1420
    prof = LEAF if near else (LEAF[0], LEAF[2], LEAF[4], LEAF[5])
    for s in (1, -1):
        out += block((s*0.1130, 0.0022, 0), (0.2100, 0.0044, 0.2960), CLOTH, '' if near else 'b')
        for (x0, y0), (x1, y1) in zip(prof, prof[1:]):
            out += panel([(s*x0, y0, z0), (s*x1, y1, z0), (s*x1, y1, z1), (s*x0, y0, z1)], UP, PAGE2 if near and x1 < 0.02 else PAGE)
        for z, way in ((z0, REAR), (z1, FRONT)):
            out += panel([(0, 0.0040, z)] + [(s*x, y, z) for x, y in prof] + [(s*0.2075, 0.0040, z)], way, FORE)
        out += panel([(s*0.2090, 0.0200, z0), (s*0.2090, 0.0200, z1), (s*0.2075, 0.0040, z1), (s*0.2075, 0.0040, z0)], (s, 0, 0), FORE)
        rows = [-0.1040 + 0.0260*j for j in range(9)] if near else [-0.0780 + 0.0520*j for j in range(4)]
        for j, z in enumerate(rows):                                                            # ruled in green, one line for every night
            w = 0.0005 if near else 0.0010
            out += panel([(s*0.0470, 0.0203, z - w), (s*0.2010, 0.0203, z - w), (s*0.2010, 0.0203, z + w), (s*0.0470, 0.0203, z + w)], UP, RULE)
            if near:                                                                            # closed off with a stamp at the right-hand end
                x, zz, e = (0.0510 if s > 0 else -0.1970), z - 0.0075, 0.0038
                if (s, j) == (-1, 5):
                    for i, k, wx, wz in ((0, -1, e, 0.0006), (0, 1, e, 0.0006), (-1, 0, 0.0006, e), (1, 0, 0.0006, e)):
                        cx, cz = x + i*e, zz + k*e
                        out += panel([(cx - wx, 0.0204, cz - wz), (cx + wx, 0.0204, cz - wz), (cx + wx, 0.0204, cz + wz), (cx - wx, 0.0204, cz + wz)], UP, KING)
                else:
                    out += panel([(x - e, 0.0204, zz - e), (x + e, 0.0204, zz - e), (x + e, 0.0204, zz + e), (x - e, 0.0204, zz + e)], UP, RULE)
        if near:
            for y in (0.0080, 0.0125, 0.0165):                                                  # page edges, a few standing proud
                x = 0.2075 + 0.0015*(y - 0.004)/0.016
                out += panel([(s*(x + 0.0006), y, z0), (s*(x + 0.0006), y, z1), (s*(x + 0.0006), y + 0.0009, z1), (s*(x + 0.0006), y + 0.0009, z0)], (s, 0, 0), BOARD)
            for z in (-1, 1):                                                                   # corners through to the board, cloth rubbed pale along the edge
                out += panel([(s*0.2182, 0.0046, z*0.1482), (s*0.2182, 0.0046, z*0.1370), (s*0.2070, 0.0046, z*0.1482)], UP, BOARD)
                out += panel([(s*0.0300, 0.0046, z*0.1478), (s*0.2060, 0.0046, z*0.1478), (s*0.2060, 0.0046, z*0.1452), (s*0.0300, 0.0046, z*0.1452)], UP, WORN)
    out += block((0, 0.0016, 0), (0.0170, 0.0032, 0.2960), CLOTH2, 'b')
    n = 6 if near else 4
    y, zp, r = 0.0200 + 0.0036, -0.1360, 0.0038                                                 # pencil along the far edge, chewed at one end
    line = [((0.0600, y, zp), r*0.86), ((0.0625, y, zp), r), ((0.1230, y, zp), r), ((0.1330, y - 0.0012, zp), 0.0010), ((0.1352, y - 0.0014, zp), 0.0004)] if near else [((0.0600, y, zp), r), ((0.1230, y, zp), r), ((0.1352, y, zp), 0.0006)]
    out += cord([p for p, q in line], [q for p, q in line], n, lambda i, k: (0x2A2A2C, 'matte') if i == len(line) - 2 else (0xDDBE92, 'matte') if i == len(line) - 3 and near else ((0xB3302A, 'paint'), (0x8E2521, 'paint'))[k % 2], (True, True))
    if near:
        cx, cz, m = -0.0920, 0.0880, 16                                                         # tea, 1998
        for k in range(m):
            t0, t1 = tau*k/m, tau*(k + 1)/m
            w0, w1 = 0.0012 + 0.0007*sin(3*t0), 0.0012 + 0.0007*sin(3*t1)
            if k not in (4, 5):
                out += panel([(cx + (0.034 + q)*cos(t), 0.0202, cz + (0.034 + q)*sin(t)) for q, t in ((-w0, t0), (w0, t0), (w1, t1), (-w1, t1))], UP, (0xD2B98C, 'matte'))
        for p, q in zip(((0.0, 0.0100, -0.1420), (0.0040, 0.0150, 0.0), (0.0030, 0.0120, 0.1430), (0.0060, 0.0020, 0.1530)), ((0.0040, 0.0150, 0.0), (0.0030, 0.0120, 0.1430), (0.0060, 0.0020, 0.1530))):
            for way in (UP, DOWN):
                out += panel([(p[0] - 0.0035, p[1] + 0.0008, p[2]), (p[0] + 0.0035, p[1] + 0.0008, p[2]), (q[0] + 0.0035, q[1] + 0.0008, q[2]), (q[0] - 0.0035, q[1] + 0.0008, q[2])], add(way, FRONT, 0.3 if way == UP else -0.3), KING)
    send(a, out)


# ----------------------------------------------------------------------------
# codcone. Stands on its tip at the origin
# ----------------------------------------------------------------------------
NEWS, NEWS2, PRINT, FISHRED, FISHBLUE, CHIP, CHIP2, CHIP3, PINE = (0xEFE9DA, 'matte'), (0xDDD6C4, 'matte'), (0x8C8A84, 'matte'), (0xC92F2A, 'paint'), (0x1F56A6, 'paint'), (0xE9B955, 'matte'), (0xD79A38, 'matte'), (0xF3D07C, 'matte'), (0xDDBE8A, 'matte')


def codcone(a, lod):
    a.asset('codcone', lod)
    near, n = lod == 0, (14, 7)[lod]
    top, wide = 0.158, 0.0480
    mouth = lambda t: top + 0.016*sin(t)*-1 + 0.004*sin(3*t)                                    # cut on the slant, higher at the back
    P = lambda t, f, off=0.0: ((wide*f + off)*cos(t), mouth(t)*f, (wide*f + off)*sin(t))
    ang = [tau*k/n for k in range(n)]
    out = loft([[P(t, f) for t in ang] for f in ((0.02, 0.45, 1.0) if near else (0.02, 1.0))], lambda i, k: NEWS2 if (k + i) % 4 == 0 else NEWS, (True, False))
    lip, deep = [P(t, 1.0) for t in ang], [P(t, 0.80, -0.0015) for t in ang]
    out += (inside(lip, deep, NEWS2) if near else []) + panel(deep, UP, CHIP2)

    def on(u, v, h=0.0):
        """Front of the cone: u to the right of whoever faces it (towards -X), v height."""
        t = pi/2 + u/max(wide*v/mouth(pi/2), 0.004)
        c = P(t, v/mouth(t), 0.0012 + h)
        return (c[0], v, c[2])
    face = lambda pts, h, key: panel([on(u, v, h) for u, v in pts], sub(middle([on(u, v, h) for u, v in pts]), (0, pts[0][1], 0)), key)

    def wrapped(cols, h, key):
        """Print that goes round the curve. cols are (u, v low, v high)."""
        return [piece for (u0, a0, b0), (u1, a1, b1) in zip(cols, cols[1:]) for piece in face([(u0, a0), (u1, a1), (u1, b1), (u0, b0)], h, key)]
    # a fish, two bands and what passes for the news
    steps = (-1.0, -0.6, -0.2, 0.2, 0.6, 1.0) if near else (-1.0, 0.0, 1.0)
    out += wrapped([(0.0240*q, 0.056, 0.064) for q in steps], 0.0004, FISHBLUE) + wrapped([(0.0190*q, 0.045, 0.050) for q in steps], 0.0004, FISHRED)
    out += wrapped([(-0.0220, 0.1000, 0.1010), (-0.0140, 0.0910, 0.1100), (-0.0040, 0.0875, 0.1135), (0.0060, 0.0890, 0.1120), (0.0155, 0.0985, 0.1030)], 0.0008, FISHRED)
    out += wrapped([(0.0145, 0.1000, 0.1015), (0.0205, 0.0935, 0.1080), (0.0265, 0.0895, 0.1120)], 0.0010, FISHBLUE)
    if near:
        out += face([(-0.0150, 0.1015), (-0.0125, 0.0995), (-0.0100, 0.1015), (-0.0125, 0.1040)], 0.0014, NEWS)
        for k in range(12):
            u, v = (-0.036, 0.038)[k % 2], 0.080 + 0.0085*(k//2)
            out += face([(u - 0.0068, v), (u + 0.0068 - 0.004*(k % 3 == 0), v), (u + 0.0068 - 0.004*(k % 3 == 0), v + 0.0026), (u - 0.0068, v + 0.0026)], 0.0004, PRINT)
        flap = [P(2.55, 1.0, 0.0012), P(2.95, 0.55, 0.0016), P(3.05, 0.10, 0.0010), P(2.80, 0.55, 0.0010)]
        out += panel(flap, (-1, 0, 0.3), NEWS2)                                                 # where it was wrapped round and tucked
    # chips
    sticks = ((0.000, 0.004, 0.02, 0.10, 0.082, 0.0140), (0.022, 0.006, 0.42, 0.10, 0.062, 0.0130), (-0.022, 0.010, -0.36, 0.16, 0.066, 0.0135), (0.010, -0.020, 0.16, -0.40, 0.060, 0.0130), (-0.014, -0.018, -0.24, -0.30, 0.052, 0.0145),
              (0.012, 0.024, 0.20, 0.44, 0.044, 0.0130), (-0.012, 0.026, -0.14, 0.52, 0.042, 0.0135), (0.028, -0.012, 0.50, -0.22, 0.042, 0.0125), (-0.028, -0.004, -0.52, -0.06, 0.040, 0.0130), (0.002, 0.012, -0.06, 0.24, 0.048, 0.0120))
    for k, (x, z, dx, dz, ln, w) in enumerate(sticks if near else sticks[:3]):
        d = unit((dx, 1.0, dz))
        foot = (x, 0.128, z)
        tip = add(foot, d, ln + 0.004)
        out += bar(foot, tip, w, w*0.88, (CHIP, CHIP3, CHIP2, CHIP)[k % 4], up=unit((0.4*k, 0.2, 1.0)), ends=(False, True))
    # wooden fork, two prongs up
    fork = lambda u, v: add(add((0.030, 0.158, 0.004), (0.80, 0.0, 0.60), u), unit((0.30, 1.0, 0.05)), v)
    for w in ((0.60, 0.0, -0.80), (-0.60, 0.0, 0.80)):
        lift = tuple(0.0009*c for c in w)
        for pts in ([(-0.0040, 0.0), (0.0040, 0.0), (0.0062, 0.040), (-0.0062, 0.040)], [(-0.0062, 0.040), (-0.0016, 0.040), (-0.0030, 0.058), (-0.0052, 0.058)], [(0.0016, 0.040), (0.0062, 0.040), (0.0052, 0.058), (0.0030, 0.058)]):
            out += panel([add(fork(u, v), lift) for u, v in pts], w, PINE) if near else []
    send(a, out)


def create(a):
    for lod in (0, 1):
        mallard(a, 'drake', lod)
        mallard(a, 'henmallard', lod)
        duckling(a, lod)
        logtin(a, lod)
        gatebook(a, lod)
        codcone(a, lod)
