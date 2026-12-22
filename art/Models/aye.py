"""Hard Shoulder FM · group 83 · aye. What the Aye Rights play, out of three pawnshops and one skip.

Game axes, metres: +Y up, +Z to the audience, +X a player's own right. One rigid part 'body' per asset, pivot (0, 0, 0). No lettering.

boxbass      four strings along X, y 0.0285 0.0095 -0.0095 -0.0285 at the bridge, 0.0160 to -0.0160 at the nut, low string on top.
             Front of the strings is z 0. Only the knobs (z 0.006) and the string posts (z 0.003) come further forward
             x -0.940 to 0.274, y -0.180 to 0.172, back z -0.058
  right hand plucks at the origin, x -0.02 to 0.06 between the pickups. Thumb can rest on the first pickup (-0.052, 0.040, -0.004)
  left hand  neck runs from the body at x -0.128 to the nut at x -0.699. Its back is z -0.031 at x -0.20 and z -0.029 at x -0.62. Fretboard
             face z -0.0055, half width 0.0295 at x -0.20, 0.0215 at x -0.64. Good first position: thumb (-0.60, 0, -0.031), fingertips z 0.004
  frets      x = -0.699 + 0.864*(1 - 2**(-n/12)). Strings swing between the saddles x 0.165 and the nut
  strap      buttons (-0.350, 0.108, -0.035) and (0.268, 0.092, -0.035). Lead goes in at (0.202, -0.173, -0.037), pointing down and back

boxguitar    same layout. Six strings, y 0.0263 to -0.0263 every 0.0105 at the bridge x 0.060, 0.0178 to -0.0178 at the nut x -0.588.
             x -0.790 to 0.262, y -0.222 to 0.166, back z -0.055. The fin hangs off the bottom corner, clear of the right arm
  right hand strums across x -0.02 to 0.04, between the two chromed tubes. The rocking arm lies back towards the butt, tip (0.229, -0.064, 0.0115)
  left hand  neck from x -0.150 to -0.588, back z -0.030. Open chords at x -0.55, thumb (-0.55, 0, -0.030). frets x = -0.588 + 0.648*(1 - 2**(-n/12))
  strap      buttons (-0.266, 0.121, -0.034) and (0.241, 0.060, -0.034). Lead goes in at (0.228, -0.148, -0.036), pointing to +X

boxhorn      rim of the mouthpiece is z 0, lips meet it at (0, 0, 0). The tube to the lips lies on x 0 y 0, the bell on x -0.026 y 0,
             rim of the bell z 0.4925, radius 0.0615. y -0.098 to 0.062
  right hand valve tops (-0.013, 0.0442, 0.172) (-0.013, 0.0442, 0.198) (-0.013, 0.0442, 0.224), press 0.016 down. First finger on the one nearest
             the lips. Thumb between the first two casings (0.000, -0.020, 0.185), little finger in the hook (0, 0.018, 0.274)
  left hand  wraps the casings, palm at (-0.030, -0.045, 0.198), ring finger through the ring (-0.041, -0.026, 0.286)

boxfiddle    origin where the strings cross the bridge. Strings at y 0.0165 0.0055 -0.0055 -0.0165, low G at +y, tops z -0.005 -0.001 -0.001 -0.005.
             x -0.428 (scroll) to 0.167 (end button), y +-0.106, front of the belly z -0.034, back z -0.090
  bow        crosses at x -0.012 to -0.030, travelling along Y with its hair at z 0
  chin       cup centred (0.112, 0.054, -0.022), hollow, open towards +Z. Shoulder under the back at (0.10, 0, -0.090)
  left hand  thumb on the neck (-0.300, 0, -0.037), fingers come down on the board between x -0.310 and -0.200, z -0.017 to -0.013
boxbow       pivot is the thumb on the stick. Stick along +X, tip x 0.690, button x -0.060. Hair is the flat y +-0.0056 at z -0.0246 (0.0251 at the
             tip), facing -Z, playable from x 0.020 to 0.650. To play, lay it over the fiddle with its -Z towards the strings

raffkit      floor y 0, straight under her hips, she faces +Z. x -0.65 to 0.87, z 0.21 to 1.27, y to 1.33. Nearest things to her are a foot of
             the floor tom (0.436, 0, 0.231) and the snare's strainer (-0.070, 0.585, 0.300)
  strikes    where the tips should land:
             snare (-0.070, 0.662, 0.450), rim shot (-0.070, 0.672, 0.325)      rack tom (0.030, 0.848, 0.890), head leans back at her 17.7 degrees
             floor tom (0.470, 0.602, 0.440)      hats, top edge (-0.420, 0.918, 0.330), flat of the top one (-0.440, 0.926, 0.400)
             crash, near edge (-0.330, 1.176, 0.715), swing on its middle (-0.360, 1.240, 0.900) about its axis (0.093, 0.932, -0.336) a few degrees
             ride, bow (0.520, 0.975, 0.780), bell (0.553, 1.028, 0.905), swing on (0.560, 1.000, 0.920)
  feet       right on the kick pedal: heel (0.140, 0.020, 0.500), toe (0.140, 0.120, 0.750), the beater swings about X at (0.140, 0.235, 0.800)
             left on the hat pedal: heel (-0.280, 0.020, 0.475), toe (-0.280, 0.110, 0.680)
  hats       12 mm open. The rod is x -0.460, z 0.490, the top one can drop 0.012 straight down in your own copy if you ever split it
  THE AYE RIGHTS  cream front head, centre (0.140, 0.292, 1.245), radius 0.255 clear, faces +Z. Letters at z 1.250, its hoop stands to z 1.263

boxvoice     on the floor under the stem, singer at -Z. Grille centre (0, 1.509, -0.222), its nearest point z -0.250, pointing (0, 0.32, -0.95)
             Lips at (0, 1.52, -0.29). A hand on the stem fits at y 1.10. Lead leaves the stem at y 0.35 and lies out to (0.16, 0.01, 0.09)

ticketlight  put its (0, 0, 0) at (0, 1.545, 0.100) of the taxi, same axes, no turn. That is the skin of the roof under the old amber sign, which it
             swallows whole. x +-0.612, z +-0.30 (the lead trails to z -0.47), y to 0.604, so the cab stands 2.15 m
  TICKETS    front, white ground z 0.261, centre (0, 0.284), clear 0.88 x 0.22, faces +Z, runs +X to -X. Put letters at z 0.268
             rear, white ground z -0.261, centre (0, 0.284), the same size, faces -Z, runs -X to +X. Letters at z -0.268
             sides, centre (+-0.560, 0.252, 0), clear 0.35 x 0.18, face +-X, letters at x +-0.563. +X runs -Z to +Z, -X runs +Z to -Z
  price      two screw holes in the front at (-0.430, 0.206) and (-0.334, 0.209), z 0.267, over a paler patch 0.128 x 0.06
  bulbs      seven along the top of each face at y 0.44 to 0.58, z +-0.27, and one in each foil dish (+-0.506, 0.296, +-0.27)
"""
from math import cos, sin, sqrt, pi, tau

COPPER, COPPER2, COPPER3, SHADE, BAREWOOD = (0xB9562F, 'auto'), (0xD17443, 'auto'), (0x93402A, 'auto'), (0x5E2233, 'auto'), (0xC99A62, 'matte')
PEARL, PEARL2, CREAM, BLACK, INK = (0xEFE9DA, 'paint'), (0xDCD5C6, 'paint'), (0xE9DDBE, 'paint'), (0x16191C, 'paint'), (0x1E262B, 'matte')
CHROME, CHROME2, STEEL, BRASS, BRASS2 = (0xC9D2D6, 'metal'), (0x8F9A9F, 'metal'), (0xA3ACAF, 'metal'), (0xC79C43, 'metal'), (0x9C7732, 'metal')
MAPLE, MAPLE2, ROSEWOOD, ROSEWOOD2 = (0xD0A062, 'paint'), (0xB98549, 'paint'), (0x3E2620, 'paint'), (0x4C3028, 'paint')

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
        if all(dot(sub(q, r), sub(q, r)) > 1e-12 for r in p):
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
        if abs(d) > 1e-5:
            return [([p[i] for i in t], key) for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3)))]
    return [(p, key)]


def sheet(lines, toward, key):
    """Strips between open lines of points that all look roughly the same way. key is a finish or key(i, k)."""
    pick = key if callable(key) else (lambda i, k: key)
    return [piece for i, (p, q) in enumerate(zip(lines, lines[1:])) for k in range(len(p) - 1)
            for piece in panel([p[k], p[k + 1], q[k + 1], q[k]], toward, pick(i, k))]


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


def cord(line, r, n, key, ends=(False, False), shut=False):
    """Rope, pipe or spar of n sides through a line of points. r is one radius, or one for each point."""
    radii, loops, m, e = r if isinstance(r, (tuple, list)) else [r]*len(line), [], len(line), None
    if shut:                                                                                 # a hoop keeps its section square to its own plane
        o, hoop = middle(line), (0, 0, 0)
        for p, q in zip(line, line[1:] + line[:1]):
            hoop = add(hoop, cross(sub(p, o), sub(q, o)))
    for i, p in enumerate(line):
        a, b = (line[i - 1], line[(i + 1) % m]) if shut else (line[max(i - 1, 0)], line[min(i + 1, m - 1)])
        d = unit(sub(b, a))
        e = hoop if shut else e
        e = unit(add(e, d, -dot(e, d)) if e else cross(d, UP if abs(d[1]) < 0.9 else RIGHT))
        f = cross(d, e)
        loops.append([add(add(p, e, radii[i]*cos(tau*k/n)), f, radii[i]*sin(tau*k/n)) for k in range(n)])
    return loft(loops + loops[:1] if shut else loops, key, ends)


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


def pane(place, u0, u1, v0, v1, h, key):
    return panel([place(u0, v0, h), place(u1, v0, h), place(u1, v1, h), place(u0, v1, h)], out_of(place), key)


def block(x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box between limits. skip names faces to leave out: l r (x0, x1), d u (y0, y1), b f (z0, z1)."""
    p = [(x, y, z) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    faces = dict(l=((0, 2, 6, 4), LEFT), r=((1, 3, 7, 5), RIGHT), d=((0, 1, 5, 4), DOWN), u=((2, 3, 7, 6), UP),
                 b=((0, 1, 3, 2), REAR), f=((4, 5, 7, 6), FRONT))
    return [piece for name, (idx, way) in faces.items() if name not in skip for piece in panel([p[i] for i in idx], way, key)]


def run(place, u0, u1, rows, key, ends=(0, 0)):
    """Moulding along u. rows are (v, h) points of its section: out from the wall, up the front, back over the top."""
    o, out, pick = place(0, 0, 0), [], key if callable(key) else (lambda i: key)
    for i, ((v0, h0), (v1, h1)) in enumerate(zip(rows, rows[1:])):
        out += panel([place(u0, v0, h0), place(u1, v0, h0), place(u1, v1, h1), place(u0, v1, h1)], sub(place(0, h0 - h1, v1 - v0), o), pick(i))
    for u, s, on in ((u0, -1, ends[0]), (u1, 1, ends[1])):
        if on:
            out += panel([place(u, v, h) for v, h in rows], sub(place(s, 0, 0), o), pick(0))
    return out


def clockwise(line):
    return list(line) if sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(line, line[1:] + line[:1])) < 0 else list(line)[::-1]


def leftward(line, shut):
    """Mitred step to the left of the way a line of (u, v) points is going, one for each point."""
    m, off = len(line), []
    for i, (u, v) in enumerate(line):
        a, b = line[i - 1] if i or shut else line[i], line[(i + 1) % m] if i < m - 1 or shut else line[i]
        p, q = unit((u - a[0], v - a[1], 0)), unit((b[0] - u, b[1] - v, 0))
        p, q = (p if i or shut else q), (q if i < m - 1 or shut else p)
        n = unit((-p[1] - q[1], p[0] + q[0], 0))
        k = 1/max(n[1]*q[0] - n[0]*q[1], 0.5)
        off.append((k*n[0], k*n[1]))
    return off


def trail(place, line, rows, key, shut=False):
    """A moulding bent along any line of (u, v) points. rows are (distance off to the left of the way the line goes, h), from the
    top or front down. key is a finish or key(i, k)."""
    pick, m, off = key if callable(key) else (lambda i, k: key), len(line), leftward(line, shut)
    o, up, out = place(0, 0, 0), out_of(place), []
    lines = [[place(u + d*x, v + d*y, h) for (u, v), (x, y) in zip(line, off)] for d, h in rows]
    for i, ((d0, h0), (d1, h1)) in enumerate(zip(rows, rows[1:])):
        for k in range(m if shut else m - 1):
            j = (k + 1) % m
            side = sub(place(off[k][0] + off[j][0], off[k][1] + off[j][1], 0), o)
            out += panel([lines[i][k], lines[i][j], lines[i + 1][j], lines[i + 1][k]], add((side[0]*(h0 - h1), side[1]*(h0 - h1), side[2]*(h0 - h1)), up, 2*(d1 - d0)), pick(i, k))
    return out


def carve(place, outline, rows, key, faces=(None, None)):
    """Solid with any flat outline and a worked edge. rows are (distance outside the outline, h) from the front to the back,
    faces the finishes of the flat front and back."""
    line = clockwise(outline)
    off, out = leftward(line, True), trail(place, line, rows, key, shut=True)
    for (d, h), s, face in ((rows[0], 1, faces[0]), (rows[-1], -1, faces[1])):
        way = out_of(place)
        out += panel([place(u + d*x, v + d*y, h) for (u, v), (x, y) in zip(line, off)], (s*way[0], s*way[1], s*way[2]), face)
    return out


def ring(c, axis, r, n, turn=0.0):
    d = unit(axis)
    e = unit(cross(UP if abs(d[1]) < 0.9 else RIGHT, d))
    f = cross(d, e)
    return [add(add(c, e, r*cos(tau*k/n + turn)), f, r*sin(tau*k/n + turn)) for k in range(n)]


def turned(p, axis, rows, n, key, ends=(False, False), turn=0.0):
    """Lathe work from p along axis. rows are (distance, radius), up the outside, over the rim and down the inside."""
    d, out = unit(axis), []
    pick = key if callable(key) else (lambda i, k: key)
    loops = [ring(add(p, d, h), d, max(r, 1e-7), n, turn) for h, r in rows]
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


def rod(p, q, r, n, key, ends=(False, False)):
    return turned(p, sub(q, p), ((0, r), (sqrt(dot(sub(q, p), sub(q, p))), r)), n, key, ends)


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


def S(u, v, h):
    return (u, v, h)


# ----------------------------------------------------------------------------
# what the two guitars have in common
# ----------------------------------------------------------------------------
def neck(nut, heel, end, w0, w1, lod, tip=ROSEWOOD, wood=MAPLE):
    """Fretboard from its body end to the nut and the round of the neck behind it. w0, w1 half widths at each."""
    wide = lambda x: w0 + (w1 - w0)*(x - end)/(nut - end)
    board = [(end, w0), (end, -w0), (nut, -w1), (nut, w1)]
    if lod == 2:
        return slab(board, S, -0.030, -0.0055, tip, wood)
    out = slab(board, S, -0.0115, -0.0055, tip, ROSEWOOD2)
    if lod:
        return out + loft([[(x, y*wide(x), z) for y, z in ((1, -0.0115), (0.6, -0.029), (-0.6, -0.029), (-1, -0.0115))] for x in (heel, nut)], wood)
    loops = []
    for x, deep in ((heel + 0.008, 0.045), (heel - 0.040, 0.0335), (heel - 0.110, 0.0305), (nut + 0.045, 0.0285), (nut, 0.0215)):
        loops.append([(x, y*wide(x), -0.0115 - z*(deep - 0.0115)) for y, z in ((1.0, 0.0), (0.93, 0.50), (0.60, 0.90), (0.0, 1.0), (-0.60, 0.90), (-0.93, 0.50), (-1.0, 0.0))])
    return out + loft(loops, lambda i, k: MAPLE2 if (k + i) % 4 == 1 else wood)


def frets(nut, scale, count, end, w0, w1, marks):
    out = []
    at = lambda n: nut + scale*(1 - 2**(-n/12))
    wide = lambda x: w0 + (w1 - w0)*(x - end)/(nut - end)
    for n in range(1, count + 1):
        x, w = at(n), wide(at(n)) - 0.0006
        out += run(lambda u, v, h: (v, u, h), -w, w, ((x - 0.0013, -0.0055), (x, -0.0039), (x + 0.0013, -0.0055)), STEEL)
    for n in marks:                                                                          # pearl darts, pointing home
        x, w = (at(n) + at(n - 1))/2, 0.42*wide(at(n))
        out += panel([(x - 0.006, 0, -0.0052), (x + 0.005, w, -0.0052), (x + 0.005, -w, -0.0052)], FRONT, PEARL)
    return out


def peg(x, y, edge, lod, key=CREAM, box=True):
    """Machine head: post in front, gears behind, button past the edge at height edge (either sign)."""
    s = 1 if edge > 0 else -1
    if lod:
        return plate(S, x - 0.010, x + 0.010, *sorted((edge, edge + s*0.026)), -0.027, -0.019, key)
    out = turned((x, y, -0.0065), FRONT, ((0, 0.0068), (0.0022, 0.0052), (0.0075, 0.0038), (0.0095, 0.0044)), 6, CHROME, (False, True))
    out += (block(x - 0.0095, x + 0.0095, *sorted((edge - s*0.026, edge - s*0.002)), -0.0290, -0.0205, CHROME2, 'f') if box else []) + rod((x, edge - s*0.004, -0.0245), (x, edge + s*0.008, -0.0245), 0.0026, 4, CHROME)
    shape = [(-0.0050, 0.006), (-0.0118, 0.016), (-0.0070, 0.028), (0.0070, 0.028), (0.0118, 0.016), (0.0050, 0.006)]
    return out + slab(shape, lambda u, v, h: (x + u, edge + s*v, -0.0245 + h), -0.0032, 0.0032, key, PEARL2, True)


def dial(x, y, z, r, lod, key=CHROME):
    """Control knob with a flat to feel for."""
    if lod:
        return turned((x, y, z), FRONT, ((0, r), (0.014, 0.8*r)), 5, key, (False, True))
    return turned((x, y, z), FRONT, ((0, 1.14*r), (0.0030, 1.04*r), (0.0138, 0.86*r), (0.0156, 0.70*r)), 8, lambda i, k: CHROME2 if i == 1 and k % 2 else key, (False, True)) + pane(S, x - 0.0012, x + 0.0012, y, y + 0.66*r, z + 0.0160, BLACK)


def button(p, way, lod):
    """Strap button."""
    return turned(p, way, ((0, 0.0045), (0.0065, 0.0040), (0.0105, 0.0088)) if lod == 0 else ((0, 0.006), (0.012, 0.008)), 7 if lod == 0 else 4, CHROME, (False, True))


# ----------------------------------------------------------------------------
# boxbass. Copper lacquer over plum, a long horn and a bite out of the butt
# ----------------------------------------------------------------------------
BASS = [(-0.128, 0.034), (-0.158, 0.052), (-0.205, 0.070), (-0.262, 0.082), (-0.318, 0.092), (-0.345, 0.108), (-0.336, 0.130), (-0.285, 0.152), (-0.205, 0.166), (-0.120, 0.155), (-0.045, 0.135),
        (0.030, 0.132), (0.105, 0.150), (0.170, 0.172), (0.226, 0.166), (0.258, 0.132), (0.264, 0.080), (0.253, 0.030), (0.241, -0.012), (0.251, -0.060), (0.246, -0.112), (0.212, -0.156),
        (0.150, -0.180), (0.085, -0.172), (0.022, -0.140), (-0.045, -0.124), (-0.110, -0.138), (-0.168, -0.158), (-0.212, -0.152), (-0.228, -0.124), (-0.205, -0.094), (-0.165, -0.068), (-0.128, -0.034)]
GUARD = [(-0.120, 0.036), (-0.150, 0.066), (-0.215, 0.096), (-0.235, 0.118), (-0.180, 0.130), (-0.100, 0.122), (-0.020, 0.104), (0.060, 0.106), (0.128, 0.118), (0.142, 0.060), (0.140, -0.052),
         (0.172, -0.078), (0.196, -0.112), (0.176, -0.142), (0.126, -0.150), (0.060, -0.134), (-0.010, -0.112), (-0.075, -0.104), (-0.140, -0.118), (-0.165, -0.104), (-0.140, -0.070), (-0.120, -0.036)]
BASSHEAD = [(-0.699, 0.0215), (-0.722, 0.036), (-0.765, 0.047), (-0.880, 0.060), (-0.940, 0.050), (-0.921, 0.020), (-0.897, 0.003), (-0.915, -0.022), (-0.880, -0.042), (-0.800, -0.034), (-0.735, -0.027), (-0.699, -0.0215)]


def boxbass(lod):
    if lod == 2:
        few = [BASS[i] for i in (0, 5, 8, 11, 14, 18, 22, 25, 29)]
        return slab(few, S, -0.058, -0.013, COPPER, SHADE, True) + neck(-0.699, -0.128, -0.09, 0.0315, 0.0215, 2) + slab([(-0.690, 0.024), (-0.940, 0.050), (-0.880, -0.042), (-0.690, -0.024)], S, -0.021, -0.006, COPPER, CREAM, True)
    if lod:
        few = [BASS[i] for i in (0, 2, 5, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 25, 27, 29, 32)]
        out = carve(S, few, ((-0.014, -0.013), (0.0, -0.024), (0.0, -0.058)), lambda i, k: SHADE if i else COPPER2, (COPPER, SHADE))
        out += panel([S(u, v, -0.011) for u, v in GUARD[::2]], FRONT, PEARL) + neck(-0.699, -0.128, -0.09, 0.0315, 0.0215, 1)
        out += slab([BASSHEAD[i] for i in (0, 2, 4, 6, 8, 10)], S, -0.021, -0.006, COPPER, CREAM, True)
        for x in (-0.052, 0.083):
            out += plate(S, x - 0.018, x + 0.018, -0.049, 0.049, -0.013, -0.005, CHROME)
        out += plate(S, 0.148, 0.222, -0.044, 0.044, -0.013, -0.003, CHROME2)
        for i in range(4):
            y0, y1 = 0.0285 - 0.0190*i, 0.0160 - 0.01067*i
            out += panel([(0.165, y0 - 0.0014, 0), (0.165, y0 + 0.0014, 0), (-0.699, y1 + 0.0014, 0), (-0.699, y1 - 0.0014, 0)], FRONT, STEEL) + peg(-0.748 - 0.045*i, 0, 0.044 + 0.005*i, 1)
        for x, y in ((0.158, -0.116), (0.114, -0.127), (0.070, -0.115)):
            out += dial(x, y, -0.011, 0.0115, 1)
        return out + button((-0.343, 0.108, -0.035), (-1, 0.15, 0), 1) + button((0.262, 0.092, -0.035), RIGHT, 1)
    # five planes round the edge, chipped to the wood where it leans on things
    chips = ((1, 5), (2, 5), (1, 14), (1, 22), (2, 22), (1, 12), (1, 28))
    out = carve(S, BASS, ((-0.0115, -0.0130), (-0.0045, -0.0160), (0.0, -0.0240), (0.0, -0.0480), (-0.0050, -0.0550), (-0.0100, -0.0580)),
                lambda i, k: BAREWOOD if (i, k) in chips else (COPPER2, COPPER3, SHADE, SHADE, SHADE)[i], (COPPER, SHADE))
    out += trail(S, clockwise(BASS), ((-0.0155, -0.0121), (-0.0112, -0.0121)), CREAM, shut=True)                            # binding
    out += slab(GUARD, S, -0.0130, -0.0100, PEARL, BLACK) + slab([(0.004 + 0.86*u, 0.86*v) for u, v in GUARD[9:18]], S, -0.0100, -0.0088, PEARL2, BLACK)
    out += neck(-0.699, -0.128, -0.09, 0.0315, 0.0215, 0) + frets(-0.699, 0.864, 20, -0.09, 0.0315, 0.0215, (3, 5, 7, 9, 12, 15, 17, 19))
    out += block(-0.704, -0.698, -0.0212, 0.0212, -0.0115, -0.0026, CREAM, 'b')
    out += carve(S, BASSHEAD, ((-0.005, -0.0060), (0.0, -0.0095), (0.0, -0.0185), (-0.004, -0.0215)), lambda i, k: (COPPER2, CREAM, MAPLE2)[i], (COPPER, MAPLE))
    for x in (-0.052, 0.083):                                                                # pickups, chromed lids with a slot
        out += carve(S, [(x - 0.018, -0.049), (x + 0.018, -0.049), (x + 0.018, 0.049), (x - 0.018, 0.049)], ((-0.0035, -0.0045), (0.0, -0.0070), (0.0, -0.0100)), CHROME, (CHROME, None))
        out += pane(S, x - 0.0045, x + 0.0045, -0.041, 0.041, -0.0040, BLACK)
        for i in range(4):
            y = 0.0290 - 0.0193*i
            out += pane(S, x - 0.0032, x + 0.0032, y - 0.0032, y + 0.0032, -0.0034, STEEL)
    out += plate(S, 0.148, 0.222, -0.044, 0.044, -0.0130, -0.0095, CHROME) + block(0.212, 0.222, -0.044, 0.044, -0.0095, -0.0030, CHROME, 'b')
    for i, r in enumerate((0.0015, 0.00125, 0.0010, 0.0008)):
        y0, y1, px, py = 0.0285 - 0.0190*i, 0.0160 - 0.01067*i, -0.748 - 0.045*i, 0.017 - 0.0075*i
        out += block(0.157, 0.177, y0 - 0.0085, y0 + 0.0085, -0.0095, -0.0024, BRASS, 'b') + rod((0.177, y0, -0.0062), (0.212, y0, -0.0062), 0.0016, 3, STEEL)
        out += rod((0.168, y0, -r), (-0.700, y1, -r), r, 4, STEEL) + rod((-0.700, y1, -r), (px, py + 0.0040, -0.0008 - r), r, 4, STEEL)
        out += peg(px, py, 0.044 + 0.005*i, 0)
    for x, y in ((0.158, -0.116), (0.114, -0.127), (0.070, -0.115)):
        out += dial(x, y, -0.0100, 0.0115, 0)
    out += block(-0.004, 0.044, 0.052, 0.064, -0.0100, -0.0010, ROSEWOOD, 'b')                                              # rest, worn by a thumb or two
    out += turned((0.196, -0.158, -0.035), (0.35, -0.85, -0.1), ((0, 0.0105), (0.008, 0.0105), (0.010, 0.0065), (0.018, 0.0060)), 7, CHROME2, (False, True))
    for x, y in ((-0.222, 0.117), (0.122, 0.107), (0.182, -0.128), (-0.150, -0.104)):       # screws
        out += turned((x, y, -0.0100), FRONT, ((0, 0.0032), (0.0012, 0.0018)), 5, STEEL, (False, True))
    return out + button((-0.343, 0.108, -0.035), (-1, 0.15, 0), 0) + button((0.262, 0.092, -0.035), RIGHT, 0)


# ----------------------------------------------------------------------------
# boxguitar. Harbour blue burning to gold in the middle, with a ferry's raked fin off the bottom corner
# ----------------------------------------------------------------------------
FERRY, SEA, SEA2, HARBOUR, GOLD, GOLD2 = (0x1E4F74, 'auto'), (0x2F8C8A, 'auto'), (0x277774, 'auto'), (0x153A58, 'auto'), (0xE0A93F, 'auto'), (0xC98A2E, 'auto')
TWIN = [(-0.150, 0.034), (-0.172, 0.060), (-0.208, 0.088), (-0.258, 0.108), (-0.262, 0.132), (-0.215, 0.160), (-0.140, 0.166), (-0.065, 0.146), (0.000, 0.132), (0.065, 0.142), (0.130, 0.166),
        (0.190, 0.158), (0.226, 0.118), (0.235, 0.050), (0.228, -0.030), (0.232, -0.110), (0.262, -0.214), (0.236, -0.222), (0.176, -0.170), (0.110, -0.176), (0.040, -0.160), (-0.020, -0.134),
        (-0.080, -0.130), (-0.145, -0.150), (-0.200, -0.146), (-0.234, -0.116), (-0.222, -0.092), (-0.182, -0.078), (-0.156, -0.056), (-0.150, -0.034)]
WAVE = [(-0.135, -0.040), (-0.060, -0.045), (0.020, -0.050), (0.090, -0.056), (0.150, -0.072), (0.190, -0.104), (0.172, -0.142), (0.105, -0.152), (0.040, -0.134), (-0.015, -0.108), (-0.075, -0.102),
        (-0.132, -0.122), (-0.166, -0.110), (-0.158, -0.076)]
TWINHEAD = [(-0.588, 0.0215), (-0.608, 0.034), (-0.650, 0.041), (-0.742, 0.046), (-0.790, 0.052), (-0.774, 0.016), (-0.782, -0.016), (-0.757, -0.043), (-0.650, -0.041), (-0.608, -0.034), (-0.588, -0.0215)]
POSTS = ((-0.640, 0.0165), (-0.687, 0.0135), (-0.734, 0.0095), (-0.734, -0.0095), (-0.687, -0.0135), (-0.640, -0.0165))


def boxguitar(lod):
    nut, heel, end, w0, w1 = -0.588, -0.150, -0.098, 0.0285, 0.0215
    if lod == 2:
        few = [TWIN[i] for i in (0, 4, 6, 8, 11, 15, 16, 19, 25)]
        return slab(few, S, -0.055, -0.013, SEA, FERRY, True) + neck(nut, heel, end, w0, w1, 2) + slab([(-0.580, 0.023), (-0.790, 0.050), (-0.757, -0.043), (-0.580, -0.023)], S, -0.021, -0.006, FERRY, CREAM, True) + pane(S, -0.040, 0.140, -0.034, 0.034, -0.010, GOLD)
    if lod:
        few = clockwise([TWIN[i] for i in (0, 2, 4, 5, 7, 8, 10, 12, 14, 16, 17, 18, 21, 24, 25, 27, 29)])
        out = trail(S, few, ((-0.011, -0.013), (0.0, -0.023), (0.0, -0.055)), lambda i, k: HARBOUR if i else FERRY, shut=True)
        lip = [(u - 0.011*x, v - 0.011*y) for (u, v), (x, y) in zip(few, leftward(few, True))]
        core = [(-0.02 + 0.74*(u + 0.02), 0.74*v) for u, v in lip]
        for k in range(17):
            j = (k + 1) % 17
            out += panel([S(*lip[k], -0.013), S(*lip[j], -0.013), S(*core[j], -0.013), S(*core[k], -0.013)], FRONT, SEA)
        out += panel([S(*p, -0.013) for p in core], FRONT, GOLD) + panel([S(*p, -0.055) for p in few], REAR, HARBOUR) + panel([S(u, v, -0.011) for u, v in WAVE[::2]], FRONT, CREAM)
        out += neck(nut, heel, end, w0, w1, 1) + slab([TWINHEAD[i] for i in (0, 2, 4, 5, 7, 9, 10)], S, -0.021, -0.006, FERRY, CREAM, True)
        for x in (-0.034, 0.030):
            out += plate(S, x - 0.008, x + 0.008, -0.040, 0.040, -0.013, -0.004, CHROME)
        out += plate(S, 0.052, 0.068, -0.036, 0.036, -0.013, -0.002, CHROME2)
        for i, (x, y) in enumerate(POSTS):
            y0, y1 = 0.02625 - 0.0105*i, 0.0178 - 0.00712*i
            out += panel([(0.060, y0 - 0.0010, 0), (0.060, y0 + 0.0010, 0), (nut, y1 + 0.0010, 0), (nut, y1 - 0.0010, 0)], FRONT, STEEL) + peg(x, y, 0.044 if y > 0 else -0.044, 1)[:3]
        return out + dial(0.128, -0.112, -0.011, 0.0105, 1, CREAM) + dial(0.090, -0.108, -0.011, 0.0105, 1, CREAM)
    chips = ((1, 4), (2, 4), (1, 11), (1, 16), (2, 16), (1, 17), (1, 24))
    out = trail(S, TWIN, ((-0.0110, -0.0130), (-0.0040, -0.0158), (0.0, -0.0230), (0.0, -0.0450), (-0.0050, -0.0520), (-0.0100, -0.0550)),
                lambda i, k: BAREWOOD if (i, k) in chips else (SEA, FERRY, HARBOUR, HARBOUR, HARBOUR)[i], shut=True)
    lip = [(u - 0.0110*x, v - 0.0110*y) for (u, v), (x, y) in zip(TWIN, leftward(TWIN, True))]
    rings = [lip] + [[(-0.02 + t*(u + 0.02), t*v) for u, v in lip] for t in (0.86, 0.70)]
    for i, (p, q) in enumerate(zip(rings, rings[1:])):                                       # the burst, sprayed on in three passes
        for k in range(30):
            j = (k + 1) % 30
            out += panel([S(*p[k], -0.013), S(*p[j], -0.013), S(*q[j], -0.013), S(*q[k], -0.013)], FRONT, (FERRY, SEA if k % 2 else SEA2)[i])
    out += panel([S(*p, -0.013) for p in rings[-1]], FRONT, GOLD) + panel([S(u - 0.0100*x, v - 0.0100*y, -0.055) for (u, v), (x, y) in zip(TWIN, leftward(TWIN, True))], REAR, HARBOUR)
    out += trail(S, TWIN, ((-0.0150, -0.0121), (-0.0107, -0.0121)), CREAM, shut=True) + slab(WAVE, S, -0.0130, -0.0100, CREAM, BLACK)
    out += neck(nut, heel, end, w0, w1, 0) + frets(nut, 0.648, 22, end, w0, w1, (3, 5, 7, 9, 12, 15, 17)) + block(nut - 0.005, nut + 0.001, -0.0212, 0.0212, -0.0115, -0.0024, CREAM, 'b')
    out += carve(S, TWINHEAD, ((-0.0045, -0.0060), (0.0, -0.0095), (0.0, -0.0185), (-0.0040, -0.0215)), lambda i, k: (SEA, CREAM, MAPLE2)[i], (FERRY, MAPLE))
    for x, turn in ((-0.034, 0.0), (0.030, -0.006)):                                         # two chromed tubes for pickups, the back one on the slant
        out += plate(S, x - 0.013, x + 0.013, -0.047, 0.047, -0.0130, -0.0112, BLACK)
        out += rod((x - turn, -0.041, -0.0122), (x + turn, 0.041, -0.0122), 0.0084, 8, CHROME, (True, True))
    # rocking bridge, trapeze tail and its arm swung back out of the way
    out += plate(S, 0.050, 0.070, -0.040, 0.040, -0.0130, -0.0085, CHROME2) + rod((0.060, -0.036, -0.0052), (0.060, 0.036, -0.0052), 0.0040, 6, CHROME, (True, True))
    out += slab([(0.108, -0.034), (0.108, 0.034), (0.168, 0.026), (0.218, 0.012), (0.218, -0.012), (0.168, -0.026)], S, -0.0130, -0.0090, CHROME, CHROME2) + rod((0.108, -0.034, -0.0065), (0.108, 0.034, -0.0065), 0.0046, 6, CHROME, (True, True))
    out += cord([(0.112, -0.026, -0.0060), (0.128, -0.034, 0.0060), (0.160, -0.046, 0.0100), (0.206, -0.058, 0.0110)], 0.0028, 5, CHROME) + turned((0.204, -0.0575, 0.0110), (1, -0.26, 0.02), ((0, 0.0040), (0.006, 0.0056), (0.026, 0.0044)), 6, CREAM, (True, True))
    for i, (px, py) in enumerate(POSTS):
        r, y0, y1 = 0.00105 - 0.00011*i, 0.02625 - 0.0105*i, 0.0178 - 0.00712*i
        out += rod((0.060, y0, -r), (nut - 0.002, y1, -r), r, 4, STEEL) + rod((nut - 0.002, y1, -r), (px, py + 0.0036, -0.0008 - r), r, 3, STEEL) + rod((0.060, y0, -r), (0.108, 0.9*y0, -0.0020), r, 3, STEEL)
        out += peg(px, py, (0.0415 if px > -0.68 else 0.0445)*(1 if py > 0 else -1), 0, CREAM, False)
    for s in (1, -1):
        out += block(-0.748, -0.626, *sorted((s*0.017, s*0.040)), -0.0290, -0.0205, CHROME2, 'f')
    for x, y in ((0.150, -0.112), (0.108, -0.118)):
        out += dial(x, y, -0.0100, 0.0105, 0, CREAM)
    out += rod((0.066, -0.106, -0.010), (0.060, -0.102, 0.006), 0.0026, 5, CHROME, (False, True))
    out += turned((0.214, -0.150, -0.034), (1, 0.15, -0.1), ((0, 0.0100), (0.012, 0.0100), (0.014, 0.0060)), 7, CHROME2, (False, True))
    return out + button((-0.260, 0.120, -0.034), (-1, 0.1, 0), 0) + button((0.2345, 0.060, -0.034), RIGHT, 0)


# ----------------------------------------------------------------------------
# boxhorn. Donnie's trumpet. Lacquer gone where hands go, brass bright where the thumb goes
# ----------------------------------------------------------------------------
LACQUER, LACQUER2, BRIGHT, TARNISH, NICKEL = (0xB8893A, 'metal'), (0xA27530, 'metal'), (0xE2BB62, 'metal'), (0x6F5630, 'metal'), (0xBFC6C2, 'metal')
BELLX, PISTON, VALVES = -0.026, -0.013, (0.172, 0.198, 0.224)


def bend(c, r, t0, t1, n):
    """Points round part of a circle in the plane x = c[0]. Angles in degrees from +Z towards +Y."""
    return [(c[0], c[1] + r*sin(pi*(t0 + (t1 - t0)*i/n)/180), c[2] + r*cos(pi*(t0 + (t1 - t0)*i/n)/180)) for i in range(n + 1)]


def boxhorn(lod):
    flare = ((0.0, 0.0062), (0.060, 0.0072), (0.115, 0.0092), (0.160, 0.0130), (0.193, 0.0200), (0.216, 0.0312), (0.231, 0.0465), (0.240, 0.0615))
    if lod == 2:
        out = turned((BELLX, 0, 0.250), FRONT, ((0, 0.007), (0.193, 0.020), (0.240, 0.0615)), 6, LACQUER)
        return out + cord([(0, 0, 0), (0, 0, 0.360), (0, -0.054, 0.345), (BELLX, -0.054, 0.080), (BELLX, 0, 0.250)], 0.0075, 3, LACQUER2) + block(-0.024, -0.002, -0.098, 0.044, 0.161, 0.235, LACQUER, 'd')
    if lod:
        out = turned((BELLX, 0, 0.250), FRONT, (flare[0], flare[2], flare[4], flare[5], flare[7]), 10, LACQUER) + turned((BELLX, 0, 0.250), FRONT, ((0.240, 0.0605), (0.210, 0.026), (0.160, 0.011)), 10, TARNISH, (False, True))
        out += cord([(0, 0, 0.025), (0, 0, 0.335), (0, -0.027, 0.362), (0, -0.054, 0.335), (-0.006, -0.054, 0.230)], 0.0062, 4, LACQUER)
        out += cord([(-0.020, -0.054, 0.170), (BELLX, -0.054, 0.105), (BELLX, -0.027, 0.078), (BELLX, 0, 0.105), (BELLX, 0, 0.252)], 0.0062, 4, LACQUER)
        out += cord([(-0.022, -0.040, 0.228), (-0.040, -0.040, 0.325), (-0.040, -0.066, 0.325), (-0.022, -0.066, 0.228)], 0.0062, 3, LACQUER2) + turned((0, 0, 0), FRONT, ((0, 0.0130), (0.012, 0.0125), (0.032, 0.006)), 5, NICKEL, (True, False))
        for z in VALVES:
            out += turned((PISTON, -0.098, z), UP, ((0, 0.0115), (0.116, 0.0115), (0.146, 0.0060)), 5, LACQUER, (False, True))
        return out
    worn = lambda i, k: TARNISH if (i, k) in ((3, 2), (4, 2), (4, 3), (5, 9), (6, 9), (6, 10)) else BRIGHT if (i + k) % 7 == 3 else LACQUER if i % 2 else LACQUER2
    out = turned((BELLX, 0, 0.250), FRONT, flare, 16, worn)
    out += turned((BELLX, 0, 0.250), FRONT, ((0.240, 0.0615), (0.2425, 0.0610), (0.2400, 0.0590), (0.2290, 0.0440), (0.2130, 0.0290), (0.1880, 0.0175), (0.1500, 0.0110)), 16, lambda i, k: BRIGHT if i < 2 else LACQUER if i < 4 else TARNISH, (False, True))
    # lead pipe, tuning slide and back into the third valve
    out += cord([(0, 0, 0.066), (0, 0, 0.198)] + bend((0, -0.027, 0.335), 0.027, 90, -90, 5) + [(0, -0.054, 0.262), (-0.008, -0.054, 0.230)], 0.0059, 7, lambda i, k: BRIGHT if i == 1 else LACQUER if (i + k) % 3 else LACQUER2)
    # out of the first valve, round the bow and up to the bell
    out += cord([(-0.018, -0.054, 0.166), (BELLX, -0.054, 0.140)] + bend((BELLX, -0.027, 0.105), 0.027, 270, 90, 5) + [(BELLX, 0, 0.252)], 0.0061, 7, lambda i, k: LACQUER if (i + k) % 3 else LACQUER2)
    # the three valve slides
    out += cord([(-0.004, -0.036, 0.168), (0.013, -0.036, 0.158), (0.015, -0.036, 0.120), (0.015, -0.049, 0.106), (0.015, -0.062, 0.120), (0.013, -0.062, 0.158), (-0.004, -0.062, 0.168)], 0.0056, 6, lambda i, k: NICKEL if i in (1, 4) else LACQUER)
    out += cord([(-0.022, -0.040, 0.228), (-0.038, -0.040, 0.240), (-0.041, -0.040, 0.322), (-0.041, -0.053, 0.337), (-0.041, -0.066, 0.322), (-0.038, -0.066, 0.240), (-0.022, -0.066, 0.228)], 0.0056, 6, lambda i, k: NICKEL if i in (1, 4) else LACQUER)
    out += cord([(-0.003, -0.040, 0.198), (0.024, -0.040, 0.198), (0.033, -0.050, 0.198), (0.024, -0.060, 0.198), (-0.003, -0.060, 0.198)], 0.0056, 6, LACQUER2)
    for i, z in enumerate(VALVES):
        out += turned((PISTON, -0.098, z), UP, ((0, 0.0080), (0.004, 0.0126), (0.014, 0.0118), (0.015, 0.0108), (0.104, 0.0108), (0.105, 0.0126), (0.116, 0.0050)), 8, lambda j, k: NICKEL if j in (0, 1, 5) else BRIGHT if j == 3 and (k + i) % 3 == 0 else LACQUER, (True, False))
        out += rod((PISTON, 0.016, z), (PISTON, 0.040, z), 0.0024, 5, NICKEL) + turned((PISTON, 0.039, z), UP, ((0, 0.0060), (0.0025, 0.0090), (0.0050, 0.0084)), 8, NICKEL) + panel(ring((PISTON, 0.0442, z), UP, 0.0084, 8), UP, PEARL)
    # mouthpiece, and the cup inside its rim
    out += turned((0, 0, 0), FRONT, ((0.0005, 0.0122), (0.0030, 0.0136), (0.0110, 0.0130), (0.0240, 0.0088), (0.0340, 0.0054), (0.0680, 0.0048)), 10, lambda i, k: NICKEL if k % 4 else CHROME2)
    out += turned((0, 0, 0), REAR, ((-0.0005, 0.0122), (0.0, 0.0106), (-0.0012, 0.0088), (-0.0110, 0.0030)), 10, NICKEL, (False, True))
    out += turned((0, 0, 0.0620), FRONT, ((0, 0.0060), (0.0010, 0.0078), (0.0160, 0.0074), (0.0170, 0.0058)), 7, NICKEL) + turned((0, 0, 0.3180), FRONT, ((0, 0.0060), (0.0010, 0.0076), (0.0160, 0.0076), (0.0170, 0.0058)), 7, NICKEL)
    for p, q in (((0, 0, 0.142), (BELLX, 0, 0.142)), ((0, 0, 0.292), (BELLX, 0, 0.292)), ((0, -0.002, 0.306), (0, -0.052, 0.306))):
        out += rod(p, q, 0.0022, 5, BRIGHT)
    out += cord([(0, 0.004, 0.268), (0, 0.022, 0.262), (0, 0.029, 0.272), (0, 0.023, 0.284), (0, 0.014, 0.286)], 0.0020, 4, LACQUER)          # hook for the little finger
    out += cord([(-0.041 + 0.0, -0.026 + 0.0125*sin(tau*k/8), 0.286 + 0.0125*cos(tau*k/8)) for k in range(8)], 0.0019, 3, BRIGHT, shut=True)
    return out + rod((0.004, -0.050, 0.345), (0.006, -0.030, 0.366), 0.0016, 4, BRIGHT) + turned((0.002, -0.030, 0.360), FRONT, ((0, 0.0042), (0.007, 0.0040)), 6, BRIGHT, (False, True))


# ----------------------------------------------------------------------------
# boxfiddle and boxbow
# ----------------------------------------------------------------------------
VARNISH, VARNISH2, VARNISH3, BLOND, EBONY, EBONY2 = (0x9A3A22, 'paint'), (0x7F2C1C, 'paint'), (0xB8542C, 'paint'), (0xD9B57C, 'paint'), (0x1C1A1C, 'paint'), (0x2D292C, 'paint')
BOUT = [(0.158, 0.022), (0.140, 0.071), (0.100, 0.100), (0.055, 0.1025), (0.024, 0.093), (0.004, 0.0885), (-0.004, 0.068), (-0.030, 0.0555), (-0.058, 0.0580), (-0.072, 0.0785), (-0.100, 0.0825), (-0.140, 0.0825),
        (-0.178, 0.062), (-0.198, 0.016)]                                                     # one side of her, tail to neck
FIDDLE = BOUT[::-1] + [(x, -y) for x, y in BOUT]


def belly(x, y):
    """Height of the arched front over (x, y)."""
    wide = BOUT[0][1]
    for (x0, y0), (x1, y1) in zip(BOUT, BOUT[1:]):
        if x1 <= x <= x0:
            wide = y0 + (y1 - y0)*(x0 - x)/(x0 - x1)
    q = abs(y)/wide
    for (q0, z0), (q1, z1) in zip(((0.0, -0.0340), (0.32, -0.0340), (0.62, -0.0375), (0.86, -0.0440), (1.0, -0.0445)), ((0.32, -0.0340), (0.62, -0.0375), (0.86, -0.0440), (1.0, -0.0445), (9.0, -0.0445))):
        if q <= q1:
            return z0 + (z1 - z0)*(q - q0)/(q1 - q0)
    return -0.0445


def boxfiddle(lod):
    small = lambda line, sx, sy, z: [(-0.02 + (x + 0.02)*sx, y*sy, z) for x, y in line]
    if lod == 2:
        few = [BOUT[i] for i in (0, 2, 7, 11)]
        out = slab(few[::-1] + [(x, -y) for x, y in few], S, -0.082, -0.038, VARNISH, VARNISH2, True)
        return out + slab([(0.0, 0.016), (0.0, -0.016), (-0.430, -0.012), (-0.430, 0.012)], S, -0.040, -0.010, EBONY, VARNISH2)
    if lod:
        few = [BOUT[i] for i in (0, 1, 3, 5, 7, 9, 11, 13)]
        line = few[::-1] + [(x, -y) for x, y in few]
        out = trail(S, line, ((0.0, -0.0445), (0.0, -0.0780)), lambda i, k: VARNISH2 if k % 2 else VARNISH, shut=True)
        for a, b in ((small(line, 1, 1, -0.0445), small(line, 0.70, 0.55, -0.0360)),):
            out += [f for k in range(16) for f in panel([a[k], a[(k + 1) % 16], b[(k + 1) % 16], b[k]], FRONT, VARNISH3)] + panel(b, FRONT, VARNISH3)
        out += panel(small(line, 1, 1, -0.0780), REAR, VARNISH)
        out += slab([(-0.062, 0.0205), (-0.062, -0.0205), (-0.328, -0.0120), (-0.328, 0.0120)], S, -0.0260, -0.0140, EBONY) + block(-0.395, -0.198, -0.010, 0.010, -0.0400, -0.0200, VARNISH2, 'r')
        out += turned((-0.411, -0.018, -0.0340), UP, ((0, 0.015), (0.036, 0.015)), 6, VARNISH, (True, True)) + plate(S, 0.052, 0.150, -0.014, 0.014, -0.0300, -0.0160, EBONY) + block(-0.002, 0.002, -0.018, 0.018, -0.0360, -0.0010, BLOND, 'd')
        out += slab([(0.112 + 0.034*cos(tau*k/6), 0.052 + 0.027*sin(tau*k/6)) for k in range(6)], S, -0.0420, -0.0180, EBONY)
        for i in range(4):
            y0, y1, s = 0.0165 - 0.0110*i, 0.0082 - 0.00547*i, 1 if i % 2 else -1
            out += panel([(0, y0 - 0.0006, -0.001), (0, y0 + 0.0006, -0.001), (-0.328, y1 + 0.0006, -0.0125), (-0.328, y1 - 0.0006, -0.0125)], FRONT, STEEL)
            out += pane(S, -0.346 - 0.0135*i, -0.338 - 0.0135*i, *sorted((s*0.008, s*0.036)), -0.0290, EBONY)
        for s in (1, -1):
            out += panel([(-0.032, s*0.028, -0.0335), (-0.026, s*0.025, -0.0335), (0.032, s*0.048, -0.0335), (0.026, s*0.052, -0.0335)], FRONT, EBONY)
        return out
    # ribs and the two lipped edges
    flame = lambda i, k: (VARNISH, VARNISH2, VARNISH3)[(2*k + k//4) % 3] if i == 2 else EBONY2 if i in (0, 4) and k % 5 == 1 else VARNISH2
    out = trail(S, FIDDLE, ((0.0030, -0.0445), (0.0030, -0.0478), (0.0, -0.0480), (0.0, -0.0748), (0.0030, -0.0750), (0.0030, -0.0782)), flame, shut=True)
    rim = [(u + 0.003*x, v + 0.003*y) for (u, v), (x, y) in zip(FIDDLE, leftward(FIDDLE, True))]
    front, back = [small(rim, *t) for t in ((1, 1, -0.0445), (0.92, 0.86, -0.0440), (0.76, 0.62, -0.0375), (0.52, 0.32, -0.0340))], [small(rim, *t) for t in ((1, 1, -0.0782), (0.80, 0.74, -0.0860), (0.50, 0.36, -0.0900))]
    for loops, way, tones in ((front, FRONT, ((VARNISH2, VARNISH2), (VARNISH3, VARNISH), (VARNISH3, VARNISH3))), (back, REAR, ((VARNISH, VARNISH2), (VARNISH3, VARNISH2)))):
        for i, (p, q) in enumerate(zip(loops, loops[1:])):
            for k in range(28):
                out += panel([p[k], p[(k + 1) % 28], q[(k + 1) % 28], q[k]], way, tones[i][k % 2])
        out += panel(loops[-1], way, VARNISH3)
    for s in (1, -1):                                                                        # sound holes, cut slightly different on each side
        mid = [(-0.034, 0.0250, 0.0012), (-0.030, 0.0300, 0.0024), (-0.021, 0.0335, 0.0026), (-0.008, 0.0355, 0.0019), (0.008, 0.0385, 0.0019), (0.020, 0.0430, 0.0026), (0.028, 0.0475, 0.0024), (0.033, 0.0510 + 0.001*s, 0.0012)]
        out += sheet([[(x - 0.3*w, s*(y + d*w), belly(x, y + d*w) + 0.0007) for x, y, w in mid] for d in (-1, 1)], FRONT, EBONY)
        for x, y in ((-0.0315, 0.0235), (0.0310, 0.0535)):
            out += panel([(x + 0.0033*cos(tau*k/6), s*(y + 0.0033*sin(tau*k/6)), belly(x, y) + 0.0009) for k in range(6)], FRONT, EBONY)
    # neck, board, pegbox and scroll
    out += loft([[(x, y*w, a - z*(a - b)) for y, z in ((1, 0), (0.80, 0.65), (0.30, 1), (-0.30, 1), (-0.80, 0.65), (-1, 0))] for x, w, a, b in ((-0.190, 0.0165, -0.0230, -0.0790), (-0.206, 0.0155, -0.0230, -0.0600), (-0.226, 0.0145, -0.0235, -0.0410), (-0.330, 0.0115, -0.0250, -0.0370))], lambda i, k: VARNISH3 if i == 2 else VARNISH2)
    out += loft([[(x, y*w, z0 + z) for y, z in ((1, -0.0030), (0.45, 0), (-0.45, 0), (-1, -0.0030), (-1, -0.0080), (1, -0.0080))] for x, w, z0 in ((-0.062, 0.0212, -0.0105), (-0.328, 0.0120, -0.0195))], lambda i, k: EBONY2 if k == 1 else EBONY, (True, True))
    out += block(-0.333, -0.327, -0.0120, 0.0120, -0.0270, -0.0182, EBONY2, 'b')
    out += loft([[(x, y*w, z) for y, z in ((1, a), (-1, a), (-1, b), (1, b))] for x, w, a, b in ((-0.332, 0.0118, -0.0215, -0.0375), (-0.372, 0.0105, -0.0225, -0.0420), (-0.402, 0.0088, -0.0215, -0.0470))], lambda i, k: EBONY if k == 0 else VARNISH2 if k == 2 else VARNISH, (False, True))
    out += turned((-0.4125, -0.0190, -0.0335), UP, ((0, 0.0040), (0.003, 0.0070), (0.006, 0.0115), (0.010, 0.0155), (0.028, 0.0155), (0.032, 0.0115), (0.035, 0.0070), (0.038, 0.0040)), 10,
                  lambda i, k: VARNISH3 if (k + 3*i) % 10 < 4 else VARNISH2 if i in (1, 5) else VARNISH, (True, True))
    # bridge, tailpiece, chin rest
    out += slab([(-0.0205, -0.0355), (-0.0120, -0.0355), (-0.0095, -0.0270), (0.0095, -0.0270), (0.0120, -0.0355), (0.0205, -0.0355), (0.0150, -0.0200), (0.0192, -0.0062), (0.0085, -0.0015), (-0.0085, -0.0015), (-0.0192, -0.0062), (-0.0150, -0.0200)],
                lambda u, v, h: (h, u, v), -0.0018, 0.0018, BLOND, BLOND, True)
    out += carve(S, [(0.052, 0.0205), (0.052, -0.0205), (0.118, -0.0125), (0.150, -0.0080), (0.150, 0.0080), (0.118, 0.0125)], ((-0.0045, -0.0135), (0.0, -0.0170), (-0.0010, -0.0220)), EBONY2, (EBONY, None))
    out += rod((0.150, 0, -0.0190), (0.1625, 0, -0.0520), 0.0022, 4, EBONY) + turned((0.156, 0, -0.0600), RIGHT, ((0, 0.0045), (0.007, 0.0065), (0.011, 0.0030)), 6, EBONY, (False, True))
    out += carve(S, [(0.112 + 0.036*cos(tau*k/10), 0.054 + 0.027*sin(tau*k/10)) for k in range(10)], ((-0.0085, -0.0240), (-0.0020, -0.0165), (0.0, -0.0195), (-0.0050, -0.0300)), lambda i, k: EBONY if i else EBONY2, (EBONY, None))
    out += block(0.100, 0.130, 0.060, 0.082, -0.0450, -0.0285, EBONY, 'fb') + rod((0.106, 0.1035, -0.0840), (0.106, 0.1035, -0.0320), 0.0020, 4, CHROME) + rod((0.128, 0.0915, -0.0840), (0.128, 0.0915, -0.0320), 0.0020, 4, CHROME)
    for i in range(4):
        y0, y1, r = 0.0165 - 0.0110*i, 0.0082 - 0.00547*i, 0.00060 - 0.00008*i
        z0, s, x = -0.0052 if i in (0, 3) else -0.0010, 1 if i % 2 else -1, -0.3430 - 0.0135*i
        out += rod((0, y0, z0 - r), (-0.330, y1, -0.0180), r, 4, STEEL) + rod((0, y0, z0 - r), (0.056, 0.82*y0, -0.0145), r, 3, STEEL) + rod((-0.330, y1, -0.0180), (x, 0.4*y1, -0.0290), r, 3, STEEL)
        out += turned((x, -s*0.0140, -0.0300), (0, s, 0), ((0, 0.0032), (0.0270, 0.0042), (0.0330, 0.0085), (0.0440, 0.0040)), 5, lambda j, k: EBONY2 if j == 1 else EBONY, (True, True))
    return out + turned((0.068, 0.0140, -0.0140), FRONT, ((0, 0.0030), (0.008, 0.0028)), 6, CHROME, (False, True))


def boxbow(lod):
    """Stick along X, hair underneath towards -Z. Thumb goes at the origin."""
    line = [(-0.050, 0, 0), (0.0, 0, 0), (0.120, 0, -0.0020), (0.300, 0, -0.0065), (0.480, 0, -0.0060), (0.620, 0, -0.0015), (0.676, 0, 0.0)]
    head = [(0.655, 0.0030), (0.690, 0.0042), (0.687, -0.0080), (0.677, -0.0255), (0.661, -0.0255), (0.665, -0.0080)]
    edge = lambda u, v, h: (u, h, v)
    if lod == 2:
        return rod(line[0], line[-1], 0.0045, 3, VARNISH2) + block(-0.045, 0.010, -0.006, 0.006, -0.0245, 0.0, EBONY, 'ulb') + panel([(0.0, -0.0055, -0.0240), (0.0, 0.0055, -0.0240), (0.670, 0.0055, -0.0240), (0.670, -0.0055, -0.0240)], REAR, CREAM) + panel([edge(u, v, 0) for u, v in head[1:5]], UP, VARNISH2)
    if lod:
        out = cord(line[::2], [0.0046, 0.0044, 0.0038, 0.0030], 4, VARNISH2) + slab(head[1:5] + head[:1], edge, -0.0050, 0.0050, VARNISH2, VARNISH2, True)
        return out + block(-0.045, 0.006, -0.0060, 0.0060, -0.0245, -0.0020, EBONY) + panel([(0.006, -0.0055, -0.0240), (0.006, 0.0055, -0.0240), (0.668, 0.0055, -0.0240), (0.668, -0.0055, -0.0240)], REAR, CREAM)
    out = cord(line, [0.0044, 0.0046, 0.0044, 0.0040, 0.0036, 0.0031, 0.0030], 7, lambda i, k: VARNISH3 if (i + k) % 4 == 0 else VARNISH2, (True, True))
    out += slab(head, edge, -0.0050, 0.0050, VARNISH2, VARNISH, True) + panel([(0.6605, -0.0052, -0.0262), (0.6605, 0.0052, -0.0262), (0.6780, 0.0052, -0.0262), (0.6780, -0.0052, -0.0262)], REAR, PEARL)
    out += turned((0.012, 0, 0), RIGHT, ((0, 0.0057), (0.023, 0.0055)), 8, EBONY2) + turned((0.036, 0, -0.0005), RIGHT, ((0, 0.0052), (0.036, 0.0050)), 8, lambda i, k: STEEL if k % 2 else BRASS)      # leather, then what is left of the silver
    out += slab([(-0.045, -0.0030), (0.004, -0.0030), (0.007, -0.0225), (0.002, -0.0250), (-0.040, -0.0250), (-0.047, -0.0190)], edge, -0.0062, 0.0062, EBONY, EBONY2, True)
    out += block(-0.002, 0.0085, -0.0068, 0.0068, -0.0256, -0.0190, NICKEL, 'l') + turned((-0.050, 0, 0), LEFT, ((0, 0.0050), (0.003, 0.0055), (0.010, 0.0046)), 7, NICKEL, (False, True))
    for s in (1, -1):
        out += turned((-0.022, s*0.0062, -0.0140), (0, s, 0), ((0, 0.0045), (0.0006, 0.0038)), 7, BRASS) + panel(ring((-0.022, s*0.0067, -0.0140), (0, s, 0), 0.0038, 7), (0, s, 0), PEARL)
    for z, way, wide in ((-0.0246, REAR, 0.0056), (-0.0234, FRONT, 0.0056)):                  # the hair, a flat ribbon with a few strands parted from it
        out += panel([(0.008, -wide, z), (0.008, wide, z), (0.662, wide, z - 0.0005), (0.662, -wide, z - 0.0005)], way, CREAM)
    for y in (-0.0072, 0.0064):
        out += rod((0.300, 0.7*y, -0.0240), (0.560, y, -0.0275 if y < 0 else -0.0262), 0.0004, 3, CREAM)
    return out


# ----------------------------------------------------------------------------
# raffkit. Mrs Rafferty's drums, turquoise glitter from before anybody asked her age
# ----------------------------------------------------------------------------
GLITTER = ((0x7FBDB4, 'metal'), (0x9AD0C6, 'metal'), (0x6AA9A2, 'metal'), (0xB5DED3, 'metal'))
HIDE, HIDE2, FACE, RUBBER, FELT = (0xE8DFC9, 'matte'), (0xD6CBB2, 'matte'), (0xEFE5CB, 'matte'), (0x202427, 'rubber'), (0xB5AEA0, 'matte')
CYMBAL, CYMBAL2, CYMBAL3 = (0xC9A24E, 'metal'), (0xB18A3C, 'metal'), (0xDDBB6C, 'metal')
KICK, SNARE, RACK, FLOOR = (0.140, 0.292), (-0.070, 0.660, 0.490), (0.030, 0.860, 0.930), (0.500, 0.600, 0.460)
HAT, CRASH, RIDE = (-0.460, 0.920, 0.490), (-0.360, 1.240, 0.900), (0.560, 1.000, 0.920)
LEAN, TILT, NOD = unit((0, 1, -0.32)), unit((0.10, 1, -0.36)), unit((-0.12, 1, -0.24))        # which way the rack tom, crash and ride face


def frame(axis):
    d = unit(axis)
    e = unit(cross(UP if abs(d[1]) < 0.9 else RIGHT, d))
    return e, cross(d, e), d


def drum(top, axis, r, deep, n, lugs, lod, head=HIDE, lower=HIDE2):
    """A shell with its rims, heads and tension lugs. top is the middle of the playing head, axis the way it faces."""
    e, f, d = frame(axis)
    foot = add(top, d, -deep)
    glitter = lambda i, k: GLITTER[(5*k + 3*i + (k*k) % 7) % 4]
    if lod == 2:
        return turned(foot, d, ((0, r), (deep, r)), n, glitter, (True, False)) + panel(ring(top, d, r, n), d, head)
    if lod:
        out = turned(foot, d, ((0, r + 0.010), (0.022, r + 0.006), (deep - 0.022, r + 0.002), (deep + 0.004, r + 0.010)), n, lambda i, k: glitter(i, k) if i == 1 else BLACK)
        return out + panel(ring(top, d, r + 0.008, n), d, head) + panel(ring(foot, d, r + 0.008, n), sub((0, 0, 0), d), lower)
    rows = ((0.0, r + 0.012), (0.022, r + 0.011), (0.023, r), (deep - 0.024, r), (deep - 0.023, r + 0.011), (deep + 0.006, r + 0.012), (deep + 0.006, r + 0.005), (deep, r - 0.001))
    out = turned(foot, d, rows, n, lambda i, k: glitter(i, k) if i == 2 else INK if i == 6 else BLACK)
    out += panel(ring(top, d, r - 0.001, n), d, head) + panel(ring(add(foot, d, 0.004), d, r + 0.004, n), sub((0, 0, 0), d), lower)
    for k in range(lugs):                                                                    # cast lugs and their rods
        t = tau*(k + 0.5)/lugs
        o, s = add(add((0, 0, 0), e, cos(t)), f, sin(t)), add(add((0, 0, 0), e, -sin(t)), f, cos(t))
        place = lambda u, v, h: add(add(add(add(foot, d, 0.5*deep), d, v), s, u), o, r + h)
        half = min(0.045, 0.24*deep)
        out += slab([(-0.007, -half), (0.007, -half), (0.011, 0), (0.007, half), (-0.007, half), (-0.011, 0)], place, -0.002, 0.012, CHROME, CHROME2)
        out += rod(place(0, half, 0.006), place(0, 0.5*deep - 0.004, 0.013), 0.0032, 3, CHROME)
    return out


def cymbal(c, axis, r, n, lod, wear=0):
    """Hammered brass, thumbed at the edge. c is on the underside at the middle."""
    if lod == 2:
        return panel(ring(add(c, unit(axis), 0.012), axis, r, n), axis, CYMBAL)
    rows = ((0.0, r), (0.0050, 0.84*r), (0.0115, 0.54*r), (0.0180, 0.220*r), (0.0310, 0.130*r), (0.0350, 0.030*r)) if lod == 0 else ((0.0, r), (0.013, 0.36*r), (0.032, 0.05*r))
    tone = lambda i, k: BRASS2 if (i, (k + wear) % n) in ((0, 2), (0, 3), (1, 3), (0, 11)) else (CYMBAL, CYMBAL3, CYMBAL2, CYMBAL2, CYMBAL3)[i] if (k + wear) % 5 else CYMBAL3 if i % 2 else CYMBAL
    out = turned(c, axis, rows, n, tone if lod == 0 else (lambda i, k: CYMBAL if i == 0 else CYMBAL3), (False, True))
    return out + turned(c, axis, ((0.011, 0.30*r), (-0.0012, 0.995*r)), n, CYMBAL2)


def tripod(base, reach, tall, lod, turn=0.0):
    """Double-braced folding legs round a tube standing at base."""
    out, n = [], (4, 3)[lod]
    x, _, z = base
    for k in range(3):
        c, s = cos(tau*k/3 + turn), sin(tau*k/3 + turn)
        tip, hub, low = (x + reach*c, 0.014, z + reach*s), (x + 0.018*c, tall, z + 0.018*s), (x + 0.018*c, 0.42*tall, z + 0.018*s)
        out += rod(hub, tip, 0.0085, n, CHROME2 if k == 1 else CHROME)
        if lod == 0:
            out += rod(low, mix(hub, tip, 0.60), 0.0060, 4, CHROME) + turned((tip[0], 0.0, tip[2]), UP, ((0, 0.018), (0.028, 0.009)), 6, RUBBER)
    return out


def stem(points, r, lod, n=7):
    """Telescoping tube with a clamp and wing nut at each joint."""
    out = []
    for i, (p, q) in enumerate(zip(points, points[1:])):
        w = r*(1 - 0.18*i)
        out += rod(p, q, w, n if lod == 0 else 4, CHROME if i % 2 == 0 else CHROME2)
        if i and lod == 0:
            d = unit(sub(q, p))
            out += turned(add(p, d, -0.018), d, ((0, 1.6*r), (0.030, 1.9*r), (0.037, 1.2*r)), 7, CHROME) + slab([(0.0, -0.007), (0.022, -0.015), (0.030, 0.0), (0.022, 0.015), (0.0, 0.007)], lambda u, v, h: add(add(add(p, frame(d)[0], 1.7*r + u), d, v), frame(d)[1], h), -0.003, 0.003, CHROME2, CHROME2, True)
    return out


def nuts(c, axis, lod):
    """Felt and wing nut on top of a cymbal."""
    d = unit(axis)
    if lod:
        return []
    return turned(add(c, d, 0.034), d, ((0, 0.017), (0.013, 0.012), (0.030, 0.006)), 7, lambda i, k: CHROME if i else FELT, (False, True)) + slab([(-0.022, 0.006), (-0.006, 0.0), (0.006, 0.0), (0.022, 0.006), (0.018, 0.018), (-0.018, 0.018)], lambda u, v, h: add(add(add(add(c, d, 0.048), frame(d)[0], u), d, v), frame(d)[1], h), -0.003, 0.003, CHROME, CHROME, True)


def treadle(x, z0, z1, lod, tilt=0.115):
    """Footboard from its heel plate at z0 to the toe at z1."""
    board = lambda u, v, h: (x + u, 0.022 + (tilt - 0.022)*v + h, z0 + 0.055 + (z1 - z0 - 0.055)*v)
    if lod == 2:
        return []
    out = plate(board, -0.040, 0.040, 0, 1, 0, 0.007, CHROME2, CHROME, lod == 0) + block(x - 0.043, x + 0.043, 0.0, 0.020, z0, z0 + 0.055, CHROME, 'd')
    if lod:
        return out
    for i in range(5):                                                                       # grip bars, the middle ones worn flat
        v = 0.14 + 0.17*i
        out += run(lambda u, w, h: board(u, w, h), -0.030, 0.030, ((v - 0.030, 0.007), (v, 0.0125 if i in (0, 4) else 0.0095), (v + 0.030, 0.007)), RUBBER if i % 2 else INK)
    return out


def raffkit(lod):
    kx, ky = KICK
    z0, z1 = 0.845, 1.245                                                                    # beater head and the head the house sees
    n = ((24, 20, 18, 20), (14, 11, 10, 11), (9, 6, 6, 6))[lod]
    # kick, with wooden hoops of its own colour
    if lod == 2:
        out = turned((kx, ky, z0), FRONT, ((0, 0.272), (z1 - z0, 0.272)), n[0], lambda i, k: GLITTER[k % 3], (True, False)) + panel(ring((kx, ky, z1), FRONT, 0.272, n[0]), FRONT, FACE)
    else:
        rows = ((-0.018, 0.268), (-0.018, 0.288), (0.024, 0.288), (0.024, 0.272), (0.200, 0.272), (0.376, 0.272), (0.376, 0.288), (0.418, 0.288), (0.418, 0.268), (0.400, 0.264)) if lod == 0 else ((-0.018, 0.286), (0.030, 0.280), (0.370, 0.272), (0.418, 0.288), (0.400, 0.264))
        tone = (lambda i, k: GLITTER[(5*k + 3*i + (k*k) % 7) % 4] if i in (3, 4) else INK if i in (0, 8) else BLACK) if lod == 0 else (lambda i, k: GLITTER[(3*k) % 4] if i == 1 else BLACK)
        out = turned((kx, ky, z0), FRONT, rows, n[0], tone) + panel(ring((kx, ky, z1), FRONT, 0.264, n[0]), FRONT, FACE) + panel(ring((kx, ky, z0), REAR, 0.268, n[0]), REAR, HIDE2)
    if lod == 0:
        for k in range(8):                                                                   # claws and lugs
            t = tau*(k + 0.5)/8
            o, s = (cos(t), sin(t), 0), (-sin(t), cos(t), 0)
            place = lambda u, v, h: add(add(add((kx, ky, z0 + 0.200), FRONT, v), s, u), o, 0.272 + h)
            out += slab([(-0.009, -0.060), (0.009, -0.060), (0.014, 0), (0.009, 0.060), (-0.009, 0.060), (-0.014, 0)], place, -0.002, 0.014, CHROME, CHROME2)
            for w in (1, -1):
                out += plate(place, -0.012, 0.012, *sorted((w*0.176, w*0.2235)), 0.016, 0.0225, CHROME)
        out += turned((kx, ky, z0 - 0.002), REAR, ((0, 0.052), (0.003, 0.048)), 12, FELT, (False, True))                    # patch where the beater lands
        for s in (1, -1):                                                                    # spurs
            out += rod((kx + s*0.268, 0.235, 1.130), (kx + s*0.345, 0.012, 1.215), 0.0080, 5, CHROME) + turned((kx + s*0.345, 0.0, 1.215), UP, ((0, 0.014), (0.028, 0.010)), 6, RUBBER, (False, True))
    out += drum(SNARE, UP, 0.165, 0.115, n[1], 8, lod, HIDE, HIDE2) + drum(RACK, LEAN, 0.152, 0.200, n[2], 6, lod) + drum(FLOOR, UP, 0.200, 0.360, n[3], 8, lod)
    # cymbals. The hats are a pair, belly to belly, 12 mm open
    m = ((20, 20, 18), (11, 11, 10), (6, 6, 6))[lod]
    out += cymbal(RIDE, NOD, 0.255, m[0], lod, 4) + cymbal(CRASH, TILT, 0.205, m[1], lod, 9) + cymbal(add(HAT, UP, -0.010), UP, 0.178, m[2], lod, 0)
    if lod < 2:
        out += cymbal(add(HAT, UP, -0.022), DOWN, 0.178, m[2], lod, 7)
    if lod == 2:
        for p, q in (((-0.28, 0, 0.73), HAT), ((-0.430, 0, 1.010), CRASH), ((0.640, 0, 1.020), RIDE)):
            out += rod(p, q, 0.016, 3, CHROME)
        for p, q in (((-0.07, 0, 0.52), (-0.07, 0.545, 0.49)), ((0.68, 0, 0.36), (0.68, 0.4, 0.36)), ((0.40, 0, 0.64), (0.40, 0.4, 0.64)), ((kx, 0.02, 0.56), (kx, 0.10, 0.80))):
            out += rod(p, q, 0.018, 3, CHROME2)
        return out
    out += nuts(RIDE, NOD, lod) + nuts(CRASH, TILT, lod)
    # stands
    out += tripod((0.640, 0, 1.020), 0.250, 0.330, lod, 0.55) + stem([(0.640, 0.05, 1.020), (0.640, 0.560, 1.020), (0.632, 0.860, 1.006), add(RIDE, NOD, 0.050)], 0.0125, lod)
    out += tripod((-0.430, 0, 1.010), 0.240, 0.340, lod, 1.65) + stem([(-0.430, 0.05, 1.010), (-0.430, 0.600, 1.010), (-0.418, 1.060, 0.990), add(CRASH, TILT, 0.050)], 0.0125, lod)
    # hi-hat: foot well forward of the cymbals, so the tube leans back to a knuckle under them
    knee = (HAT[0], 0.735, HAT[2])
    out += rod((-0.280, 0.050, 0.730), knee, 0.0125, 7 if lod == 0 else 4, CHROME) + rod(knee, add(HAT, UP, 0.095), 0.0048, 6 if lod == 0 else 3, CHROME2, (False, True))
    out += treadle(-0.280, 0.450, 0.700, lod)
    out += tripod((-0.280, 0, 0.745), 0.200, 0.270, lod, pi/2)                                # no leg points back under her foot
    if lod == 0:
        out += turned((knee[0], 0.715, knee[2]), UP, ((0, 0.018), (0.060, 0.021), (0.105, 0.0085), (0.162, 0.0085)), 7, CHROME, (True, True))
        out += turned(add(HAT, UP, 0.024), UP, ((0, 0.015), (0.010, 0.014), (0.011, 0.0095), (0.048, 0.0095)), 7, lambda i, k: FELT if i < 2 else CHROME, (False, True))
        out += block(-0.292, -0.268, 0.105, 0.150, 0.700, 0.722, CHROME2) + rod((-0.280, 0.112, 0.700), (-0.280, 0.250, 0.700), 0.0035, 4, STEEL)
    # snare stand and the wires underneath
    sx, sy, sz = SNARE
    out += tripod((sx, 0, 0.520), 0.185, 0.250, lod, pi/2) + rod((sx, 0.04, 0.520), (sx, 0.500, 0.495), 0.0115, 7 if lod == 0 else 4, CHROME)
    for k in range(3 if lod == 0 else 0):
        c, s = cos(tau*k/3 + 0.35), sin(tau*k/3 + 0.35)
        out += cord([(sx + 0.012*c, 0.492, sz + 0.012*s), (sx + 0.150*c, 0.522, sz + 0.150*s), (sx + 0.180*c, 0.534, sz + 0.180*s), (sx + 0.182*c, 0.566, sz + 0.182*s)], 0.0062, 5, lambda i, k: RUBBER if i == 2 else CHROME, (False, True))
    if lod == 0:
        out += plate(lambda u, v, h: (sx + u, 0.5425 - h, sz + v), -0.022, 0.022, -0.130, 0.130, 0, 0.004, STEEL) + block(sx - 0.030, sx + 0.030, 0.560, 0.610, sz - 0.190, sz - 0.166, CHROME)      # strainer
        out += slab([(-0.052, -0.021), (0.040, -0.027), (0.052, 0.020), (-0.044, 0.026)], lambda u, v, h: (sx - 0.072 + 0.6*u - 0.8*v, sy + h, sz + 0.062 + 0.8*u + 0.6*v), 0.0, 0.0085, OXHIDE, OXHIDE2)   # somebody's wallet, to stop it ringing
    # kick pedal
    out += treadle(kx, 0.475, 0.775, lod, 0.125) + rod((kx - 0.055, 0.235, 0.800), (kx + 0.055, 0.235, 0.800), 0.0080, 6 if lod == 0 else 3, CHROME, (True, True))
    out += rod((kx, 0.235, 0.800), (kx + 0.004, 0.395, 0.795), 0.0048, 5 if lod == 0 else 3, STEEL) + turned((kx + 0.004, 0.385, 0.770), FRONT, ((0, 0.022), (0.036, 0.027), (0.050, 0.019)) if lod == 0 else ((0, 0.026), (0.050, 0.024)), 8 if lod == 0 else 5, FELT, (True, True))
    for s in (1, -1):
        out += slab([(-0.012, 0.0), (0.016, 0.0), (0.010, 0.235), (0.0, 0.250), (-0.010, 0.235)], lambda u, v, h: (kx + s*0.052 + h, v, 0.800 + u), -0.005, 0.005, CHROME, CHROME2, True) if lod == 0 else block(kx + s*0.052 - 0.005, kx + s*0.052 + 0.005, 0.0, 0.245, 0.790, 0.812, CHROME, 'd')
    if lod == 0:
        out += plate(lambda u, v, h: (kx + u, v, 0.786 - h), -0.007, 0.007, 0.125, 0.232, 0, 0.004, STEEL) + block(kx - 0.060, kx + 0.060, 0.0, 0.014, 0.780, 0.850, CHROME2, 'd') + rod((kx + 0.070, 0.050, 0.800), (kx + 0.070, 0.225, 0.800), 0.0090, 6, CHROME2, (True, True))
    # rack tom arm off the kick, floor tom legs
    lift = add(RACK, LEAN, -0.120)
    out += rod((0.150, 0.560, 1.045), (0.150, 0.735, 1.045), 0.0130, 7 if lod == 0 else 4, CHROME, (False, True)) + rod((0.150, 0.715, 1.045), add(lift, unit(sub((0.150, 0.72, 1.045), lift)), 0.130), 0.0100, 6 if lod == 0 else 3, CHROME)
    if lod == 0:
        out += turned((0.150, 0.556, 1.045), UP, ((0, 0.034), (0.017, 0.020), (0.050, 0.018)), 7, CHROME2, (False, True)) + turned((0.150, 0.690, 1.045), UP, ((0, 0.019), (0.042, 0.022), (0.047, 0.016)), 7, CHROME, (True, True))
    fx, fy, fz = FLOOR
    for k in range(3):
        c, s = cos(tau*k/3 + 0.25), sin(tau*k/3 + 0.25)
        at = lambda q, y: (fx + q*c, y, fz + q*s)
        out += cord([at(0.219, 0.480), at(0.219, 0.105), at(0.238, 0.014)], 0.0072, 5 if lod == 0 else 3, CHROME, (True, False))
        if lod == 0:
            out += turned(at(0.238, 0.0), UP, ((0, 0.016), (0.030, 0.011)), 6, RUBBER, (False, True)) + block(fx + 0.214*c - 0.014, fx + 0.214*c + 0.014, 0.330, 0.395, fz + 0.214*s - 0.014, fz + 0.214*s + 0.014, CHROME2)
    return out


OXHIDE, OXHIDE2 = (0x6B3A22, 'matte'), (0x4E2918, 'matte')


# ----------------------------------------------------------------------------
# boxvoice
# ----------------------------------------------------------------------------
GRILLE, GRILLE2, TAPE1, TAPE2 = (0xB9C1C1, 'metal'), (0x8B9596, 'metal'), (0xC4402F, 'matte'), (0xE0B23C, 'matte')


def boxvoice(lod):
    tail, ball = (0, 1.4635, -0.0850), (0, 1.5090, -0.2220)
    d = unit(sub(ball, tail))
    if lod == 2:
        out = turned((0, 0, 0), UP, ((0, 0.150), (0.030, 0.030)), 5, INK) + rod((0, 0.02, 0), (0, 1.385, 0), 0.012, 3, CHROME)
        return out + rod((0, 1.345, 0.085), tail, 0.010, 3, CHROME2) + turned(tail, d, ((0, 0.016), (0.170, 0.028)), 3, GRILLE)
    n = (14, 8)[lod]
    out = turned((0, 0, 0), UP, ((0, 0.150), (0.010, 0.152), (0.022, 0.138), (0.034, 0.045), (0.060, 0.018)) if lod == 0 else ((0, 0.150), (0.020, 0.142), (0.045, 0.020)), n, lambda i, k: INK if (k + i) % 5 else BLACK)
    out += rod((0, 0.030, 0), (0, 0.850, 0), 0.0125, 7 if lod == 0 else 4, CHROME) + rod((0, 0.820, 0), (0, 1.385, 0), 0.0085, 6 if lod == 0 else 3, CHROME2)
    out += rod((0, 1.3450, 0.0850), (0, 1.4650, -0.0900), 0.0075, 5 if lod == 0 else 3, CHROME)
    if lod:
        out += turned((0, 0.800, 0), UP, ((0, 0.019), (0.080, 0.015)), 5, BLACK, (True, True)) + turned(tail, d, ((0, 0.012), (0.100, 0.018), (0.116, 0.031), (0.170, 0.012)), 6, lambda i, k: BRASS if i == 0 else GRILLE, (True, True))
        return out + cord([(0.012, 1.10, 0.012), (-0.016, 0.90, 0.004), (0.014, 0.70, -0.010), (0, 0.45, 0.018)], 0.006, 3, BLACK)
    out += turned((0, 0.800, 0), UP, ((0, 0.0155), (0.006, 0.0205), (0.066, 0.0190), (0.082, 0.0105)), 8, BLACK, (True, False))
    out += turned((0, 1.352, 0), UP, ((0, 0.0145), (0.046, 0.0175), (0.058, 0.0080)), 8, BLACK, (True, True))
    out += turned((0, 1.3420, 0.0894), (0, -0.565, 0.825), ((0, 0.0145), (0.038, 0.0175), (0.046, 0.0120)), 7, CHROME2, (True, True))
    # brass-bodied microphone with a grille somebody has dropped
    out += turned(add(tail, d, 0.0), d, ((-0.010, 0.0080), (0.0, 0.0125), (0.060, 0.0150), (0.098, 0.0205), (0.104, 0.0265), (0.112, 0.0265)), 9, lambda i, k: (BLACK, BRASS, BRASS2, BRASS, BLACK)[i], (True, False))
    out += turned(add(tail, d, 0.112), d, ((0, 0.0275), (0.014, 0.0310), (0.022, 0.0310), (0.036, 0.0265), (0.050, 0.0150), (0.0545, 0.0040)), 10, lambda i, k: BRASS if i == 1 else GRILLE2 if (i + k) % 3 == 0 or (i, k) in ((3, 4), (2, 4)) else GRILLE, (False, True))
    for y, r, key in ((0.300, 0.0140, TAPE1), (0.745, 0.0140, TAPE2), (1.235, 0.0100, TAPE1)):                               # tape, one colour for each pub it came from
        out += turned((0, y, 0), UP, ((0, r), (0.036, r)), 7, key)
    line = [(0, 1.4560, -0.0720), (0.010, 1.4100, -0.0300), (0.018, 1.3300, 0.0180)]
    line += [(0.0190*cos(tau*k/4 + 1.0), 1.290 - 0.0590*k, 0.0190*sin(tau*k/4 + 1.0)) for k in range(16)]                       # wound down the stem in long turns
    return out + cord(line + [(0.030, 0.330, 0.020), (0.075, 0.060, 0.060), (0.160, 0.008, 0.090)], 0.0048, 3, BLACK)


# ----------------------------------------------------------------------------
# ticketlight. A box office made of one sheet of ply, sat over the roof sign of the red cab
# ----------------------------------------------------------------------------
MAIZE, MAIZE2, OXBLOOD, OXBLOOD2, WHITE, PLY = (0xE3B341, 'paint'), (0xD49F2F, 'paint'), (0x6E2A28, 'paint'), (0x5B2121, 'paint'), (0xF1EAD8, 'paint'), (0xB88B57, 'matte')
FOIL, FOIL2, BULB, CLAMP, GHOST = (0xD5DDE0, 'metal'), (0xAEB9BD, 'metal'), (0xFFE0A8, 'lamp'), (0xB5382B, 'paint'), (0xDCCFB2, 'paint')
CUTOUT = [(-0.555, 0.400), (-0.470, 0.452), (-0.330, 0.470), (-0.235, 0.545), (-0.115, 0.590), (0.010, 0.604), (0.125, 0.588), (0.240, 0.540), (0.325, 0.474), (0.475, 0.446), (0.555, 0.395)]      # jigsaw, freehand


def ticketlight(lod):
    zf, zr, side = 0.255, -0.255, 0.555
    front, rear = (lambda u, v, h: (u, v, zf + h)), (lambda u, v, h: (-u, v, zr - h))
    right, left = (lambda u, v, h: (side + h, v, -u)), (lambda u, v, h: (-side - h, v, u))
    if lod == 2:
        arch = [CUTOUT[i] for i in (0, 3, 5, 7, 10)]
        out = panel([front(u, v, 0) for u, v in arch] + [front(0.555, 0.0, 0), front(-0.555, 0.0, 0)], FRONT, MAIZE) + panel([rear(u, v, 0) for u, v in arch] + [rear(0.555, 0.02, 0), rear(-0.555, 0.02, 0)], REAR, OXBLOOD)
        out += sheet([[(u, v, zf) for u, v in arch], [(-u, v, zr) for u, v in arch][::-1]], UP, OXBLOOD2)
        for place in (right, left):
            out += pane(place, -0.255, 0.255, 0.02, 0.400, 0, MAIZE2)
        return out + pane(front, -0.45, 0.45, 0.165, 0.405, 0.012, WHITE) + pane(rear, -0.45, 0.45, 0.165, 0.405, 0.012, WHITE)
    arch = CUTOUT if lod == 0 else [CUTOUT[i] for i in (0, 2, 3, 5, 7, 8, 10)]
    out = []
    for place, way, foot, (base, base2) in ((front, FRONT, 0.000, (MAIZE, OXBLOOD)), (rear, REAR, 0.018, (OXBLOOD, MAIZE))):
        shape = arch + [(0.555, foot), (-0.555, foot)]
        out += slab(shape, place, -0.018, 0.0, base, PLY, lod == 0)
        # stripes by eye, no two alike. Nothing painted crosses the white
        edges = (-0.555, -0.462, -0.395, -0.300, -0.232, -0.130, -0.052, 0.042, 0.118, 0.222, 0.286, 0.392, 0.468, 0.555) if lod == 0 else (-0.555, -0.40, -0.23, -0.05, 0.12, 0.29, 0.44, 0.555)
        for i, (a, b) in enumerate(zip(edges, edges[1:])):
            if i % 2:
                w = 0.010*sin(4.1*i + foot*90)
                out += panel([place(a + w, foot + 0.004, 0.003), place(b - 0.5*w, foot + 0.004, 0.003), place(b + 0.6*w, 0.140 - 0.4*w, 0.003), place(a - 0.8*w, 0.140 + 0.5*w, 0.003)], way, base2)
        out += panel([place(-0.462, 0.156, 0.006), place(0.466, 0.150, 0.006), place(0.459, 0.418, 0.006), place(-0.468, 0.411, 0.006)], way, WHITE)
        if lod:
            out += panel([place(u, v, 0.006) for u, v in ((-0.21, 0.452), (0.21, 0.452), (0.0, 0.575))], way, base2)
            for u, v in ((-0.400, 0.436), (0.0, 0.582), (0.400, 0.434)):
                out += turned(place(u, v, 0.0), way, ((0, 0.018), (0.030, 0.0)), 4, BULB)
            continue
        for i, (a, b) in enumerate(zip(((-0.205, 0.448), (-0.140, 0.512), (-0.055, 0.552), (0.050, 0.555), (0.138, 0.516), (0.206, 0.446)), ((-0.140, 0.512), (-0.055, 0.552), (0.050, 0.555), (0.138, 0.516), (0.206, 0.446)))):
            out += panel([place(0.004, 0.440, 0.004), place(*a, 0.004), place(*b, 0.004)], way, base2 if i % 2 == 0 else WHITE)      # a sunrise, more or less
        for x, y in ((-0.505, 0.300), (0.508, 0.292)):                                       # pie dish foil, crimped round a bulb
            rim = [(x + (0.046 if k % 2 else 0.038)*cos(tau*k/9), y + (0.046 if k % 2 else 0.038)*sin(tau*k/9)) for k in range(9)]
            for k in range(9):
                p, q = rim[k], rim[(k + 1) % 9]
                out += panel([place(x, y, 0.004), place(*p, 0.020 if k % 2 else 0.012), place(*q, 0.012 if k % 2 else 0.020)], way, FOIL if k % 2 else FOIL2)
            out += turned(place(x, y, 0.004), way, ((0, 0.009), (0.014, 0.017), (0.030, 0.010)), 6, BULB, (False, True))
        for u, v in ((-0.400, 0.440), (-0.282, 0.486), (-0.176, 0.546), (0.005, 0.582), (0.183, 0.544), (0.283, 0.488), (0.400, 0.438)):
            out += turned(place(u, v, 0.0), way, ((0, 0.0155), (0.026, 0.0100)), 5, BULB, (False, True))
    lines = [[(u, v, zf - 0.018) for u, v in arch], [(-u, v, zr + 0.018) for u, v in arch][::-1]]
    out += sheet(lines, UP, lambda i, k: OXBLOOD2 if k % 2 else PLY)
    for place, base, base2 in ((right, MAIZE2, OXBLOOD), (left, OXBLOOD, MAIZE)):
        out += pane(place, -0.238, 0.238, 0.012, 0.402, 0, base) + panel([place(-0.186, 0.152, 0.005), place(0.190, 0.156, 0.005), place(0.184, 0.352, 0.005), place(-0.190, 0.347, 0.005)], out_of(place), WHITE)
        for a, b in ((-0.225, -0.150), (-0.060, 0.020), (0.105, 0.190)) if lod == 0 else ():
            out += panel([place(a, 0.016, 0.003), place(b, 0.016, 0.003), place(b + 0.008, 0.136, 0.003), place(a - 0.005, 0.141, 0.003)], out_of(place), base2)
    # two lengths of fence rail across the roof, a screw clamp at each end
    for z, drop in ((0.170, -0.006), (-0.170, 0.006)):
        out += block(-0.600, 0.600, 0.022, 0.058, z - 0.024, z + 0.024, PLY, '' if lod == 0 else 'd')
        for s in (1, -1):
            x = s*0.586
            if lod:
                out += rod((x, drop - 0.008, z), (x, 0.105, z), 0.012, 3, CLAMP)
                continue
            out += turned((x, drop - 0.012, z), UP, ((0, 0.0255), (0.012, 0.0230), (0.018, 0.0080)), 7, RUBBER) + rod((x, drop, z), (x, 0.112, z), 0.0065, 5, STEEL)
            out += slab([(-0.036, 0.010), (0.026, 0.010), (0.026, 0.070), (-0.036, 0.070), (-0.036, 0.058), (0.012, 0.058), (0.012, 0.022), (-0.036, 0.022)], lambda u, v, h: (x + s*u, v, z + h), -0.011, 0.011, CLAMP, CLAMP, True)
            out += rod((x, 0.108, z - 0.030), (x, 0.108, z + 0.030), 0.0042, 4, STEEL, (True, True))
    if lod:
        return out
    # where the price was: paler paint, two holes, one of them split
    out += panel([front(-0.446, 0.176, 0.009), front(-0.318, 0.179, 0.009), front(-0.321, 0.238, 0.009), front(-0.444, 0.235, 0.009)], FRONT, GHOST)
    for u, v in ((-0.430, 0.206), (-0.334, 0.209)):
        out += panel([front(u + 0.0052*cos(tau*k/6), v + 0.0052*sin(tau*k/6), 0.012) for k in range(6)], FRONT, BLACK)
    return out + cord([(-0.300, 0.060, -0.262), (-0.330, 0.024, -0.330), (-0.420, 0.014, -0.420), (-0.560, 0.004, -0.470)], 0.0055, 4, BLACK) + panel([(-0.380, 0.0225, -0.350), (-0.350, 0.0225, -0.420), (-0.410, 0.0215, -0.440), (-0.440, 0.0215, -0.372)], UP, TAPE1)


def create(a):
    for name, make, levels in (('boxbass', boxbass, 3), ('boxguitar', boxguitar, 3), ('boxhorn', boxhorn, 3), ('boxfiddle', boxfiddle, 3), ('boxbow', boxbow, 3), ('raffkit', raffkit, 3), ('boxvoice', boxvoice, 3), ('ticketlight', ticketlight, 3)):
        for lod in range(levels):
            a.asset(name, lod)
            send(a, make(lod))
