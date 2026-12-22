"""Hard Shoulder FM · group 82 · platers. The Platers' Hall, Canting Basin, and what stands inside it.

Game axes, metres: +Y up, +Z out of the front, +X right. Seen from the street +X is on the viewer's LEFT and lettering on a
+Z face runs from +X to -X. One part 'body' per asset, static, pivot in the middle on the ground.

The men who built it only knew one way to make a roof, so it is a ship's hull upside down: red below the waterline, keel on top.

platers      walls x +-14.80, z +-8.50, down to y -1.20. Room x +-14.48, z +-8.18, floor y 0.00. Eaves y 7.42, keel 10.92, finial 13.98
  door       x +-2.10, y 0 to 3.15, clear right through from z 8.85 to the room. Its leaves lie flat on the inside wall, x +-2.12 to 4.12
  limits     sides and back stand out 0.27 at most (roof rim x +-15.03), front 0.35 below y 3.15, canopy to z 11.07 with its bulbs at y 3.15.
             Indoors nothing below y 2.60 is more than 0.135 off a wall. Lowest of the ceiling is y 6.27, where the frames meet the walls
  PLATERS HALL            face centre (-0.500, 8.010, 8.800), clear 10.90 x 1.10, deep green #17443E so cream letters sing. The last L has
                          come off: two bare pegs at x -5.52, y 7.76 and 8.28, z 8.86. Hang it from one of them
  JUST THE WAN / TONIGHT  letterboard centre (0, 3.930, 11.000), clear 6.70 x 0.86, opal #EFE4C6 on 'lit', wants black letters
  posters    blank cream. Street (-4.350, 1.650, 8.575) and (4.550, 1.650, 8.575), 1.24 x 1.74, face +Z. Inside the front wall
             (+-5.800, 2.360, 8.165), 1.12 x 1.60, face -Z. End walls (+-14.465, 2.360, 6.820), 1.12 x 1.60, face the room
  glitter ball  pivot (0, 6.800, 0), the foot of the pole. Dance floor x +-9.90, z -2.45 to 6.95, compass rose centred (0, 0, 2.25)
  lights     canopy (-2.2, 3.0, 9.9) (2.2, 3.0, 9.9) (6.8, 3.0, 9.9). Lamp room (7.30, 11.20, 8.75), glass stair (7.30, 7.30, 9.40).
             Sconces y 3.35: x +-7.25 and +-13.05 at z +-7.85, and x +-14.15 at z +-2.72 and +-5.45. Lit from behind, y 4.66 to 6.02, z +-8.1:
             x 0, +-2.9, +-5.8, +-8.7, +-11.6 on the front wall, +-8.7 and +-11.6 at the back. Fan windows (+-14.3, 7.8, 0)
  smoke      boiler flue (9.60, 12.56, -7.05)

bandstand    centre of the platform on the ground, +Z to the dancers. x +-7.00, z -2.58 to 2.56, floor y 0.85, crest y 5.97. At z -5.46 in
             the hall its back clears the wall by 0.14 and the brackets of the frames
  clear      x +-5.83, y 0.85 to 4.36, z -1.97 to 2.44, nothing in it
  THE AYE RIGHTS  gold disc #C9974B on 'paint', face at z -2.030, centre (0, 2.950), faces +Z, wants dark letters. Put the letters at
             z -2.022 (hall z -7.482), all of them inside radius 1.050. The rim round it stands to z -1.980, so anything between -2.024
             and -1.982 is safe at every level. An early draft had this disc in oxblood
  lights     footlights y 0.78, z 2.47, x -6 to 6 every 1.00. Side lamps (+-6.44, y 2.33 3.13 3.93, 0.94) pointing in and back.
             Both hidden steps of the proscenium glow on 'lit', x +-6.50 z 0.70 and x +-6.65 z 1.00

frontmix     on the floor under the middle. Engineer stands at +Z looking to -Z. x -1.17 to 1.09, z +-0.60, panel y 1.070
  yours      x +-0.421, z -0.422 to 0.420 at y 1.070 exactly, one blank dark quad (#24333B) with a 3 mm brass line just outside it
  at +X      (engineer's left) tape echo, reels centred (0.665, 1.262, -0.285) and (0.865, 1.262, -0.285) turning about Y, radius 0.096.
             Meters centred (0.665, 1.160, -0.041) and (0.865, 1.160, -0.041), 0.144 x 0.090, face +Z, needles hang from y 1.122
  at -X      (engineer's right) jack field, talkback mic grille (-0.72, 1.48, 0.06), headphones on the hook at (-1.118, 0.925, 0.120)
  scribble strip  blank tape front and back, centre (0.020, 0.9225, +-0.513), 0.64 x 0.045
mirrorball   pivot (0, 0, 0) at the top of the stem, centre (0, -0.660, 0), radius 0.391, turns about Y
stackbox     on the floor under the middle, faces +Z. 1.14 x 2.655 x 0.93. Bass cone centre (0, 0.900, 0.40), twelve (0, 1.735, 0.40),
             mouth of the flare (0, 2.320, 0.40). Two blank strips of tape at y 1.396 and 1.451, z 0.453
"""
from math import cos, sin, sqrt, pi, tau

OXBLOOD, OXBLOOD2, SALMON, SALMON2 = (0x6E2A28, 'paint'), (0x592120, 'paint'), (0xC08069, 'matte'), (0xAF705B, 'matte')
FAIENCE, FAIENCE2, TURQ, TURQ2 = (0xEADFC3, 'paint'), (0xD8CBAB, 'paint'), (0x3F9C92, 'paint'), (0x2C7772, 'paint')
SIGN, OPAL, INK, SOOT = (0x17443E, 'paint'), (0xEFE4C6, 'lit'), (0x1D2A30, 'paint'), (0x4A3631, 'stone')
GLASS, GLASS2, BRICK1, BRICK2, BRICK3 = (0x2B474F, 'window'), (0x3A6266, 'window'), (0xA9CFC6, 'window'), (0x86B5AE, 'window'), (0xF0D9A2, 'lit')
HULL1, HULL2, HULL3, PATCH = (0x8E3E30, 'paint'), (0x7D352A, 'paint'), (0x99493A, 'paint'), (0x6D7C7A, 'paint')
BRASS, IRON, STEEL, ZINC, COPPER = (0xC79C43, 'metal'), (0x262C2F, 'metal'), (0x838C8C, 'metal'), (0x98A3A4, 'metal'), (0x5F9C88, 'metal')
LAMP, AMBER, HONEY, DARK = (0xFFE0A8, 'lamp'), (0xE9A54C, 'lit'), (0xF4D299, 'lit'), (0x14191C, 'matte')
# indoors
OAK, OAK2, OAK3, WALNUT, WALNUT2 = (0xB57F49, 'paint'), (0xA57040, 'paint'), (0xC08C55, 'paint'), (0x5B3524, 'paint'), (0x6C412C, 'paint')
PLASTER, PLASTER2, CREAM, VELVET, VELVET2 = (0x4C8C87, 'matte'), (0xD8A086, 'matte'), (0xEBDDBB, 'matte'), (0x7C1F2B, 'matte'), (0x96303A, 'matte')
SKY = ((0xD68B6B, 'matte'), (0xE0A983, 'matte'), (0xE8C7A2, 'matte'), (0xD3D4BE, 'matte'), (0xA6CAC1, 'matte'))
PEACH, GILT = (0xE0B497, 'metal'), (0xC9A04E, 'metal')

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
        if abs(d) > 5e-5:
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
    """Moulding along u. rows are (v, h) points of its section: out from the wall, up the front, back over the top.
    key is a finish or key(i). An end is 0 open, 1 capped or 2 mitred round an outside corner."""
    o, out, pick = place(0, 0, 0), [], key if callable(key) else (lambda i: key)
    a, b = (lambda h: u0 - h if ends[0] == 2 else u0), (lambda h: u1 + h if ends[1] == 2 else u1)
    for i, ((v0, h0), (v1, h1)) in enumerate(zip(rows, rows[1:])):
        out += panel([place(a(h0), v0, h0), place(b(h0), v0, h0), place(b(h1), v1, h1), place(a(h1), v1, h1)], sub(place(0, h0 - h1, v1 - v0), o), pick(i))
    for u, s, on in ((u0, -1, ends[0]), (u1, 1, ends[1])):
        if on == 1:
            out += panel([place(u, v, h) for v, h in rows], sub(place(s, 0, 0), o), pick(0))
    return out


def wall(place, u0, u1, v0, v1, holes, key):
    """Flat face with rectangular holes, in upright strips cut on the jambs."""
    out, us = [], sorted({u0, u1, *(h for hole in holes for h in hole[:2])})
    for a, b in zip(us, us[1:]):
        cuts, low = sorted((h[2], h[3]) for h in holes if h[0] < (a + b)/2 < h[1]), v0
        for c, d in cuts + [(v1, v1)]:
            if c - low > 1e-6:
                out += pane(place, a, b, low, c, 0, key)
            low = d
    return out


def recess(place, a, b, v0, v1, h0, h1, key, sill=None):
    """Inside faces of an opening from h0 back to h1: two jambs, the head and, if it has a finish, the sill."""
    o, out = place(0, 0, 0), []
    for p, q, way, k in (((a, v0), (a, v1), (1, 0), key), ((b, v0), (b, v1), (-1, 0), key), ((a, v1), (b, v1), (0, -1), key), ((a, v0), (b, v0), (0, 1), sill)):
        out += panel([place(*p, h0), place(*q, h0), place(*q, h1), place(*p, h1)], sub(place(*way, 0), o), k)
    return out


def trail(place, line, rows, key, shut=False):
    """A moulding bent along any line of (u, v) points. rows are (distance off to the left of the way the line goes, h), in the
    same order as run() takes them. key is a finish or key(i, k)."""
    pick, m, off = key if callable(key) else (lambda i, k: key), len(line), []
    for i, (u, v) in enumerate(line):
        a, b = line[i - 1] if i or shut else line[i], line[(i + 1) % m] if i < m - 1 or shut else line[i]
        p, q = unit((u - a[0], v - a[1], 0)), unit((b[0] - u, b[1] - v, 0))
        p, q = (p if i or shut else q), (q if i < m - 1 or shut else p)
        n = unit((-p[1] - q[1], p[0] + q[0], 0))
        k = 1/max(n[1]*q[0] - n[0]*q[1], 0.4)
        off.append((k*n[0], k*n[1]))
    o, up, out = place(0, 0, 0), out_of(place), []
    lines = [[place(u + d*x, v + d*y, h) for (u, v), (x, y) in zip(line, off)] for d, h in rows]
    for i, ((d0, h0), (d1, h1)) in enumerate(zip(rows, rows[1:])):
        for k in range(m if shut else m - 1):
            j = (k + 1) % m
            side = sub(place(off[k][0] + off[j][0], off[k][1] + off[j][1], 0), o)
            out += panel([lines[i][k], lines[i][j], lines[i + 1][j], lines[i + 1][k]], add((side[0]*(h0 - h1), side[1]*(h0 - h1), side[2]*(h0 - h1)), up, 2*(d1 - d0)), pick(i, k))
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


def rod(p, q, r, n, key, ends=(False, False)):
    return turned(p, sub(q, p), ((0, r), (sqrt(dot(sub(q, p), sub(q, p))), r)), n, key, ends)


def bulb(p, way, r=0.035, key=LAMP):
    """Four-sided drop of light."""
    return turned(p, way, ((0, r), (1.2*r, 0)), 4, key)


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
# platers: the contract, then her lines
# ----------------------------------------------------------------------------
X, Z, IX, IZ, BASE, HEAD = 14.80, 8.50, 14.48, 8.18, -1.20, 7.62                              # walls outside and in, footing, wall head
DOOR = (-2.10, 2.10, 0.0, 3.15)
RIBS = (-13.05, -10.15, -7.25, -4.35, -1.45, 1.45, 4.35, 7.25, 10.15, 13.05)                  # frames of the hull, inside and out
SILL, LINTEL = 4.50, 6.62                                                                     # every high window sits between these
FBAYS, BBAYS, SBAYS = (-11.6, -8.7, -5.8, -2.9, 0.0, 2.9, 11.6), (-11.6, -8.7, -5.8, -2.9, 0.0, 2.9, 5.8, 8.7, 11.6), (-6.83, -4.085, -1.36, 1.36, 4.085, 6.83)
HULL = ((8.62, 7.42), (8.10, 8.40), (7.00, 9.38), (5.15, 10.10), (2.75, 10.52), (0.0, 10.64))   # roof (z, y) from the eaves to the keel
VAULT = ((8.18, 6.35), (7.72, 7.45), (6.60, 8.45), (4.80, 9.15), (2.50, 9.52), (0.0, 9.62))     # ceiling the same way


def F(u, v, h):
    return (u, v, Z + h)


def B(u, v, h):
    return (u, v, -Z - h)


def R(u, v, h):
    return (X + h, v, u)


def L(u, v, h):
    return (-X - h, v, u)


def IF(u, v, h):
    return (u, v, IZ - h)


def IB(u, v, h):
    return (u, v, -IZ + h)


def IR(u, v, h):
    return (IX - h, v, u)


def IL(u, v, h):
    return (-IX + h, v, u)


def bow(line, d=0.0):
    """A whole section from the front of the hall over to the back as (z, y), moved d out along its own normals."""
    pts, out = list(line) + [(-z, y) for z, y in line[-2::-1]], []
    for i, (z, y) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        n = unit((b[1] - a[1], a[0] - b[0], 0))
        out.append((z + d*n[0], y + d*n[1]))
    return out


def over(line, z):
    """Height of a section above z."""
    z = abs(z)
    for (z0, y0), (z1, y1) in zip(line, line[1:]):
        if z >= z1:
            return y0 + (y1 - y0)*(z0 - z)/(z0 - z1)
    return line[-1][1]


def shell(lod):
    """The four walls both sides, passage, ends under the roof, floor and ceiling. Nothing to see through anywhere but the door."""
    out = []
    for place, half, bays, w in ((F, X, FBAYS, 0.95), (B, X, BBAYS, 0.95), (R, Z, SBAYS, 0.85), (L, Z, SBAYS, 0.85)):
        door = (DOOR,) if place is F else ()
        if lod:
            out += wall(place, -half, half, BASE, HEAD, door, SALMON)
            continue
        out += wall(place, -half, half, BASE, SILL, door, SALMON) + pane(place, -half, half, LINTEL, HEAD, 0, SALMON2)
        out += wall(place, -half, half, SILL, LINTEL, [(c - w, c + w, SILL, LINTEL) for c in bays], SALMON2)
    top = [(z, y) for z, y in bow(HULL) if abs(z) <= 8.3]
    for place in (R, L):
        out += panel([place(Z, HEAD, 0)] + [place(z, y - 0.03, 0) for z, y in top] + [place(-Z, HEAD, 0)], out_of(place), SALMON2)
    if lod == 2:
        return out + pane(F, -2.10, 2.10, 0, 3.15, -0.20, DARK) + recess(F, -2.10, 2.10, 0, 3.15, 0, -0.20, TURQ2)
    out += recess(F, -2.10, 2.10, 0, 3.15, 0, IZ - Z, TURQ, None)
    out += panel([F(-2.10, 0, 0), F(2.10, 0, 0), F(2.10, 0, IZ - Z), F(-2.10, 0, IZ - Z)], UP, WALNUT)
    for v0, v1, key in ((0.0, 1.25, WALNUT), (1.25, 4.35, PLASTER), (4.35, 6.35, PLASTER2)):
        out += wall(IF, -IX, IX, v0, v1, (DOOR,) if v0 < 3 else (), key) + pane(IB, -IX, IX, v0, v1, 0, key)
        for place in (IR, IL):
            out += pane(place, -IZ, IZ, v0, v1, 0, key)
    pts = bow(VAULT)
    for place in (IR, IL):
        out += panel([place(z, y, 0) for z, y in pts], out_of(place), PLASTER2)
    for i, ((z0, y0), (z1, y1)) in enumerate(zip(pts, pts[1:])):
        out += panel([(-IX, y0, z0), (IX, y0, z0), (IX, y1, z1), (-IX, y1, z1)], (0, -1, -(z0 + z1)), SKY[min(i, 9 - i)])
    return out


def floor(lod):
    """Sprung boards running to the stage, a painted border round them, dark boards out to the walls. All one plane at y 0."""
    flat = lambda x0, x1, z0, z1, key: panel([(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1)], UP, key)
    x, z0, z1, out = 9.90, -2.45, 6.95, []
    out += flat(-IX, IX, z1, IZ, WALNUT2) + flat(-IX, IX, -IZ, z0, WALNUT2) + flat(-IX, -x, z0, z1, WALNUT2) + flat(x, IX, z0, z1, WALNUT2)
    for wide, key in ((0.16, INK), (0.42, OXBLOOD), (0.10, FAIENCE), (0.20, TURQ2)) if lod == 0 else ((0.88, OXBLOOD),):      # painted border, mitred by the overlap of its strips
        out += flat(-x, x, z1 - wide, z1, key) + flat(-x, x, z0, z0 + wide, key) + flat(-x, -x + wide, z0 + wide, z1 - wide, key) + flat(x - wide, x, z0 + wide, z1 - wide, key)
        x, z0, z1 = x - wide, z0 + wide, z1 - wide
    n = 22 if lod == 0 else 5
    for i in range(n):
        a, b = -x + 2*x*i/n, -x + 2*x*(i + 1)/n
        cut = z0 + (z1 - z0)*(0.36 + 0.27*((5*i) % 3)/2)
        rose = lod == 0 and 8 <= i < 14                                                      # six boards stop either side of the compass rose
        for c, d, k in ((z0, 2.25 - 0.82*3 if rose else cut, i), (2.25 + 0.82*3 if rose else cut, z1, i + 1 + i//3)) if lod == 0 else ((z0, z1, i),):
            out += flat(a, b, c, d, (OAK, OAK2, OAK3)[k % 3])
    if lod:
        return out
    star, edge = [], []
    for k in range(16):
        c, s, r = cos(tau*k/16), sin(tau*k/16), (2.20 if k % 4 == 0 else 1.72) if k % 2 == 0 else 0.74
        star.append((r*c, 0, 2.25 + r*s))
        edge.append((2.46*c/max(abs(c), abs(s)), 0, 2.25 + 2.46*s/max(abs(c), abs(s))))
    for k in range(16):
        j = (k + 1) % 16
        long = min(k % 4, 4 - k % 4) if k % 2 == 0 else min(j % 4, 4 - j % 4)                # 0 for the four long points
        out += panel([(0, 0, 2.25), star[k], star[j]], UP, (FAIENCE if k % 2 else OXBLOOD) if long == 0 else (FAIENCE if k % 2 else TURQ2))
        out += panel([star[k], star[j], edge[j], edge[k]], UP, WALNUT)
    return out


def roof(lod):
    """Hull upside down. Strakes lap in and out as they were taught, boot-topping at the eaves, a keel along the ridge."""
    pts, out, end = bow(HULL), [], X + 0.20
    n = (8, 1, 1)[lod]
    for i, ((z0, y0), (z1, y1)) in enumerate(zip(pts, pts[1:])):
        way, lift = unit((0, z0 - z1, y1 - y0)), 0.040 if min(i, 9 - i) % 2 and lod == 0 else 0.0
        for k in range(n):
            a, b = -end + 2*end*k/n, -end + 2*end*(k + 1)/n
            key = INK if i in (0, 9) else PATCH if (k, i) in ((2, 3), (5, 1), (6, 7)) else (HULL1, HULL2, HULL3, HULL1)[(k + 2*i) % 4]
            out += panel([add((a, y0, z0), way, lift), add((b, y0, z0), way, lift), add((b, y1, z1), way, lift), add((a, y1, z1), way, lift)], way, key)
        for z, y, s in ((z0, y0, 1), (z1, y1, -1)) if lift else ():                          # edges of the strakes that stand out
            out += panel([(-end, y, z), (end, y, z), add((end, y, z), way, lift), add((-end, y, z), way, lift)], (0, s*(y0 - y1), s*(z0 - z1)), HULL2)
    for s in (1, -1) if lod < 2 else ():                                                     # rim plate at each end, turned down over the gable
        low = bow(HULL, -0.24)
        for (p, q), (u, v) in zip(zip(pts, pts[1:]), zip(low, low[1:])):
            out += panel([(s*end, p[1], p[0]), (s*end, q[1], q[0]), (s*end, v[1], v[0]), (s*end, u[1], u[0])], (s, 0, 0), FAIENCE)
            if lod < 2:
                out += panel([(s*end, u[1], u[0]), (s*end, v[1], v[0]), (s*X, v[1], v[0]), (s*X, u[1], u[0])], (0, -1, -u[0] - v[0]), FAIENCE2)
    return out + block(-end - 0.03, end + 0.03, 10.58, 10.92, -0.13, 0.13, INK, 'd')


# ----------------------------------------------------------------------------
# platers: brick, glaze and faience round the outside
# ----------------------------------------------------------------------------
def rib(place, u, lod, half=0.28):
    """Brick pier. Oxblood to the street and turquoise down its returns, so the wall changes colour as you walk along it."""
    if lod == 2:
        return []
    out = pane(place, u - half, u + half, BASE if lod else 0.46, 7.02, 0.22, OXBLOOD)
    for s in (1, -1):
        out += panel([place(u + s*half, BASE, 0), place(u + s*half, BASE, 0.22), place(u + s*half, 7.02, 0.22), place(u + s*half, 7.02, 0)], sub(place(s, 0, 0), place(0, 0, 0)), TURQ)
    if lod:
        return out
    out += pane(place, u - half, u + half, BASE, 0.46, 0.22, INK)
    return out + run(place, u - half - 0.05, u + half + 0.05, ((6.40, 0.0), (6.50, 0.27), (7.02, 0.27), (7.08, 0.0)), FAIENCE, (1, 1))


def light(place, c, w, h0, lod, lit=False):
    """High window: green glazed reveal, steel bars, and the glass well back."""
    if lod:
        return pane(place, c - w, c + w, SILL, LINTEL, h0 + 0.02, HONEY if lit else GLASS)
    out = recess(place, c - w, c + w, SILL, LINTEL, h0, -0.20, TURQ2, FAIENCE2)
    out += pane(place, c - w, c + w, SILL, 5.86, -0.18, HONEY if lit else GLASS) + pane(place, c - w, c + w, 5.86, LINTEL, -0.18, GLASS2)
    for u in (c - 0.36*w, c + 0.36*w):
        out += pane(place, u - 0.025, u + 0.025, SILL, LINTEL, -0.14, INK)
    return out + pane(place, c - w, c + w, 5.83, 5.89, -0.13, INK)


def dress(lod):
    out = []
    walls = ((B, X, BBAYS, 0.95, (*RIBS, -14.47, 14.47), ((-X, X),)), (R, Z, SBAYS, 0.85, (-8.17, -5.45, -2.72, 0.0, 2.72, 5.45, 8.17), ((-Z, Z),)),
             (L, Z, SBAYS, 0.85, (-8.17, -5.45, -2.72, 0.0, 2.72, 5.45, 8.17), ((-Z, Z),)), (F, X, (-11.6, -8.7, -5.8, 11.6), 0.95, (-14.47, -13.05, -10.15, -7.25, 10.15, 13.05, 14.47), ((-X, -4.55), (8.7, X))))
    for w, (place, half, bays, wide, piers, spans) in enumerate(walls):
        for i, c in enumerate(bays):
            out += light(place, c, wide, 0.0, lod, (3*i + 2*w) % 7 == 1)
        for u in piers:
            out += rib(place, u, lod)
        top = 0.0 if place in (R, L) else 0.12                                               # on the long walls the cornice is what the roof lands on
        for a, b in spans:
            ends = (2 if a == -half else 0, 2 if b == half else 0)
            rows = (((7.00, 0.0), (7.04, 0.15), (7.18, 0.15), (7.24, 0.24), (7.36, 0.24), (7.42 if top else 7.46, top)), ((7.00, 0.0), (7.20, 0.24), (7.36, 0.24), (7.42, top)), ((7.00, 0.0), (7.14, 0.24), (7.42, top)))[lod]
            out += run(place, a, b, rows, FAIENCE, (ends[0], 1 if b < 0 else ends[1]))
            if lod == 0:
                for rows in (((4.32, 0.0), (4.34, 0.08), (4.46, 0.08), (SILL, 0.0)), ((LINTEL, 0.0), (6.64, 0.07), (6.76, 0.07), (6.80, 0.0))):
                    out += run(place, a, b, rows, FAIENCE, ends)
        for a, b in ((-X, -2.80), (2.80, X)) if place is F else ((-half, half),):
            if lod < 2:
                out += run(place, a, b, ((BASE, 0.06), (1.10, 0.06), (1.16, 0.0)), OXBLOOD2, (2 if a == -half else 0, 2 if b == half else 0))
    return out


SWEEP = [(-3.6 - 5.2*sin(pi*i/12), 7.42 + 2.93*cos(pi*i/12)) for i in range(7)]                # the big curve at the -X end of the front
RUST = (0x7A4A2C, 'matte')


def front(lod):
    """Faience front with a sweep at one end like the shoulder of a liner, the name across it, a brass screw and its wake above."""
    Q, curve = (lambda u, v, h: F(u, v, 0.16 + h)), SWEEP[::lod + 1]
    out = wall(Q, -4.55, 5.75, 3.90, 7.42, [(c - 0.95, c + 0.95, SILL, LINTEL) for c in (-2.9, 0.0, 2.9)] if lod == 0 else (), FAIENCE)
    out += panel([Q(*p, 0) for p in [(5.75, 7.42), (5.75, 10.35)] + curve + [(-8.8, 7.36), (-4.55, 7.36), (-4.55, 7.42)]], FRONT, FAIENCE)
    out += panel([F(*p, -0.22) for p in [(5.75, 7.90), (5.75, 10.35)] + curve[:-1] + [(-8.73, 7.90)]], REAR, SALMON2)
    for c in (-2.9, 0.0, 2.9):
        out += light(F, c, 0.95, 0.16, lod, c == 0.0)
    out += pane(F, -5.95, 4.95, 7.46, 8.56, 0.30, SIGN)
    if lod == 2:
        return out + trail(F, curve[::-1] + [(5.75, 10.35)], ((0.10, 0.20), (0.10, -0.26)), FAIENCE2)
    out += panel([F(-4.55, 3.90, 0), F(-4.55, 3.90, 0.16), F(-4.55, 7.42, 0.16), F(-4.55, 7.42, 0)], LEFT, TURQ)
    out += trail(F, curve[::-1] + [(5.75, 10.35)], ((-0.05, 0.16), (0.02, 0.28), (0.17, 0.28), (0.17, -0.32), (-0.05, -0.22)), FAIENCE2)
    out += trail(F, [(-5.95, 7.46), (-5.95, 8.56), (4.95, 8.56), (4.95, 7.46)], ((0, 0.30), (0, 0.38), (0.10, 0.38), (0.10, 0.12)), FAIENCE2, shut=True)
    for off, x in ((0.40, 3.50), (0.66, 3.32), (0.92, 3.26)):                                # the wake, three glazed ribs
        rows = ((-off - 0.06, 0.0), (-off - 0.04, 0.05), (-off + 0.04, 0.05), (-off + 0.06, 0.0)) if lod == 0 else ((-off - 0.05, 0.03), (-off + 0.05, 0.03))
        out += trail(Q, curve[::-1] + [(x, 10.35)], rows, TURQ)
    c, n = (3.95, 9.45), (16, 8)[lod]                                                        # and the screw that made it
    out += turned(Q(*c, 0), FRONT, ((0, 0.72), (0.09, 0.72), (0.09, 0.61), (0.03, 0.59)) if lod == 0 else ((0, 0.72), (0.09, 0.66)), n, FAIENCE2)
    out += panel(ring(Q(*c, 0.032 if lod == 0 else 0.09), FRONT, 0.595 if lod == 0 else 0.66, n), FRONT, TURQ2)
    for k in range(4):
        at = lambda r, t, h: Q(c[0] + r*cos(tau*k/4 + 0.5 + t), c[1] + r*sin(tau*k/4 + 0.5 + t), h + (0.07 if lod else 0.0))
        p = [at(0.08, -0.50, 0.05), at(0.32, -0.50, 0.05), at(0.52, -0.22, 0.06), at(0.54, 0.22, 0.10), at(0.34, 0.30, 0.13), at(0.09, 0.50, 0.11)]
        out += panel([p[0], p[1], p[4], p[5]], FRONT, BRASS) + panel([p[1], p[2], p[3], p[4]], FRONT, BRASS)
    for s in (1, -1):                                                                        # entrance piers, round on the outside corner
        plan = [(2.10, 0.0), (2.10, 0.35), (2.46, 0.35), (2.66, 0.28), (2.78, 0.14), (2.80, 0.0)] if lod == 0 else [(2.10, 0.0), (2.10, 0.35), (2.58, 0.35), (2.80, 0.0)]
        for y0, y1, key in ((BASE, 0.32, INK), (0.32, 2.70, OXBLOOD), (2.70, 3.22, FAIENCE)):
            for i, (p, q) in enumerate(zip(plan, plan[1:])):
                out += panel([F(s*p[0], y0, p[1]), F(s*q[0], y0, q[1]), F(s*q[0], y1, q[1]), F(s*p[0], y1, p[1])], (s*(p[1] - q[1]), 0, q[0] - p[0]), TURQ if i == 0 and key is OXBLOOD else key)
    if lod:
        return out
    out += turned(Q(*c, 0.04), FRONT, ((0, 0.12), (0.10, 0.11), (0.17, 0)), 8, BRASS)
    for x in (-4.32, -4.08, -1.69, -1.45, -1.21, 1.21, 1.45, 1.69, 4.10, 4.36, 4.62, 4.88):  # reeds between the windows
        out += run(lambda u, v, h: Q(v, u, h), 3.98, 7.32, ((x - 0.07, 0.0), (x, 0.07), (x + 0.07, 0.0)), FAIENCE2)
    for y in (7.76, 8.28):                                                                   # two pegs and a rust run where a letter used to be
        out += turned(F(-5.52, y, 0.30), FRONT, ((0, 0.025), (0.06, 0.025)), 5, IRON, (False, True)) + pane(F, -5.545, -5.505, y - 0.24, y - 0.01, 0.304, RUST)
    return out


PROW = [(-5.0, 8.50)] + [(-3.8 - 1.2*cos(pi*i/8), 9.74 + 1.2*sin(pi*i/8)) for i in range(5)] + [(7.30 + 2.19*sin(pi*i/180), 8.75 + 2.19*cos(pi*i/180)) for i in (0, 16, 32, 48, 64, 80, 96.55)]


def walk(line, step, start):
    """Points every step along a line, each with the way out to its left."""
    out, left = [], start
    for p, q in zip(line, line[1:]):
        long = sqrt((q[0] - p[0])**2 + (q[1] - p[1])**2)
        while left < long:
            t = left/long
            out.append((p[0] + (q[0] - p[0])*t, p[1] + (q[1] - p[1])*t, -(q[1] - p[1])/long, (q[0] - p[0])/long))
            left += step
        left -= long
    return out


def marquee(lod):
    """One long canopy, round at both ends, that sets off from the wall and finishes wrapped about the foot of the stair."""
    line = PROW if lod == 0 else [PROW[i] for i in ((0, 1, 3, 5, 6, 8, 10, 12) if lod == 1 else (0, 1, 5, 6, 9, 12))]
    level = lambda u, v, h: (u, h, v)
    rows = ((0.0, 3.94), (0.0, 3.76), (0.05, 3.74), (0.05, 3.62), (0.0, 3.60), (0.0, 3.34), (0.05, 3.32), (0.05, 3.22), (0.0, 3.20)) if lod == 0 else ((0.0, 3.94), (0.0, 3.62), (0.03, 3.34), (0.0, 3.20)) if lod == 1 else ((0.0, 3.94), (0.0, 3.20))
    keys = (FAIENCE, FAIENCE2, TURQ, FAIENCE2, FAIENCE, FAIENCE2, BRASS, BRASS) if lod == 0 else (TURQ, FAIENCE, BRASS) if lod == 1 else (FAIENCE,)
    out = trail(level, line, rows, lambda i, k: keys[i])
    out += panel([level(*p, 3.94) for p in line], UP, ZINC) + panel([level(*p, 3.20) for p in line], DOWN, CREAM)
    E = lambda u, v, h: (u, v, 11.00 + h)                                                    # letterboard
    if lod == 2:
        return out + pane(E, -3.45, 3.45, 3.40, 4.46, 0, OPAL)
    out += pane(E, -3.35, 3.35, 3.50, 4.36, 0, OPAL) + pane(lambda u, v, h: (u, v, 10.65 - h), -3.55, 3.55, 3.94, 4.56, 0, INK)
    out += trail(E, [(-3.35, 3.50), (-3.35, 4.36), (3.35, 4.36), (3.35, 3.50)], ((0, 0.0), (0, 0.03), (0.20, 0.03), (0.20, -0.35)), lambda i, k: (BRASS, OXBLOOD, FAIENCE)[i], shut=True)
    if lod:
        return out
    for i in range(15):                                                                      # bulbs: round the letters, along the edge, over your head
        for v in (3.40, 4.46):
            out += bulb(E(-3.22 + 0.46*i, v, 0.03), FRONT)
    for u in (-3.45, 3.45):
        for v in (3.72, 4.10):
            out += bulb(E(u, v, 0.03), FRONT)
    for x, z, nx, nz in walk(line, 0.44, 0.30):
        if z < 10.9 or abs(x) > 3.7:
            out += bulb((x, 3.47, z), (nx, 0, nz))
    for i in range(11):
        for z in (9.12, 9.84, 10.52):
            out += bulb((-3.94 + 1.16*i, 3.20, z), DOWN, 0.040)
    for x in (-4.20, -1.45, 1.45):                                                           # and the rods that hold it up
        out += rod((x, 6.95, Z + 0.16), (x, 3.92, 10.30), 0.022, 4, IRON)
    return out


# ----------------------------------------------------------------------------
# platers: the stair, a drum of glass bricks with a lamp room on it
# ----------------------------------------------------------------------------
def stair(lod):
    cx, cz, r = 7.30, 8.75, 1.70
    at = lambda t, q, y: (cx + q*sin(pi*t/180), y, cz + q*cos(pi*t/180))
    n, m = (12, 6, 4)[lod], (10, 5, 1)[lod]
    turns, levels = [-100 + 200*k/n for k in range(n + 1)], [4.55 + 5.60*i/m for i in range(m + 1)]
    out = []
    for t0, t1 in zip(turns, turns[1:]):
        way = at((t0 + t1)/2, 1.0, 0.0)
        way = (way[0] - cx, 0, way[2] - cz)
        k = turns.index(t0)
        for i, (y0, y1) in enumerate(zip(levels, levels[1:])):
            key = BRICK1 if lod == 2 else BRICK3 if (3*i + 5*k + i*k) % 11 < 2 else BRICK1 if (i + k) % 2 else BRICK2
            out += panel([at(t0, r, y0), at(t1, r, y0), at(t1, r, y1), at(t0, r, y1)], way, key)
        out += panel([at(t0, r, 3.90), at(t1, r, 3.90), at(t1, r, 4.55), at(t0, r, 4.55)], way, FAIENCE)
    back = [100 + 160*k/(8, 4, 2)[lod] for k in range((9, 5, 3)[lod])]                       # round the back, from just over the ceiling up
    foot = lambda t: 7.30 if at(t, r, 0)[2] > 8.15 else over(VAULT, at(t, r, 0)[2]) + 0.12
    for t0, t1 in zip(back, back[1:]):
        way = at((t0 + t1)/2, 1.0, 0.0)
        out += panel([at(t0, r, foot(t0)), at(t1, r, foot(t1)), at(t1, r, 10.15), at(t0, r, 10.15)], (way[0] - cx, 0, way[2] - cz), FAIENCE)
    base = (cx, 0, cz)
    if lod == 2:
        return out + turned(base, UP, ((10.15, 1.84), (10.50, 1.10), (11.90, 1.10), (12.80, 0.30), (13.95, 0.04)), 5, lambda i, k: (FAIENCE, BRICK3, COPPER, IRON)[i])
    n = (18, 10)[lod]
    out += turned(base, UP, ((10.12, 1.69), (10.20, 1.88), (10.42, 1.88), (10.50, 1.66), (10.50, 1.00)) if lod == 0 else ((10.12, 1.69), (10.20, 1.88), (10.48, 1.80), (10.50, 1.00)), n, FAIENCE)
    n = (12, 6)[lod]
    out += turned(base, UP, ((10.50, 1.10), (11.92, 1.10)), n, BRICK3)
    out += turned(base, UP, ((11.90, 1.10), (11.90, 1.36), (12.06, 1.36), (12.42, 1.16), (12.72, 0.78), (12.90, 0.30), (13.02, 0.08)) if lod == 0 else ((11.90, 1.10), (11.92, 1.36), (12.42, 1.16), (13.00, 0.08)), n, COPPER)
    out += rod((cx, 12.95, cz), (cx, 13.95, cz), 0.028, 4, IRON, (False, True))
    fin = [(1.60, 3.92), (2.12, 3.92), (2.12, 11.30), (2.02, 11.90), (1.74, 12.36), (1.30, 12.62), (1.05, 12.62), (1.05, 10.45), (1.60, 10.45)]      # one blade up the front of it
    out += slab(fin if lod == 0 else fin[:3] + fin[5:], lambda u, v, h: (cx + h, v, cz + u), -0.09, 0.09, OXBLOOD, FAIENCE, True)
    if lod:
        return out
    for t in (*turns[2:6:2], *turns[8:11:2]):                                                # cream ribs between the bricks, the blade does for the middle one
        out += rod(at(t, 1.71, 4.50), at(t, 1.71, 10.15), 0.045, 4, FAIENCE)
    for k in range(6):
        p = at(60*k + 30, 1.10, 0)
        out += rod(add(p, UP, 10.50), add(p, UP, 11.92), 0.035, 4, FAIENCE)
    return out + turned((cx, 13.90, cz), UP, ((-0.10, 0.0), (0.0, 0.10), (0.08, 0.0)), 6, GILT)


# ----------------------------------------------------------------------------
# platers: fan windows in the ends, and what stands on the roof
# ----------------------------------------------------------------------------
FAN = ((6.00, 7.60, 1.96), (6.10, 6.62, 2.30))                                                # half width, sill and rise of the big end windows, outside and in


def fan(place, lod, h, inside=False):
    """Half-ellipse of glass like a stern window: a ring of small lights round a rising sun."""
    a, y, b = FAN[inside]
    n = (10, 6, 4)[lod]
    at = lambda k, r, d=0.0: place(a*r*cos(pi*k/n), y + b*r*sin(pi*k/n), h + d)
    o, out = out_of(place), []
    if lod == 2:
        return panel([at(k, 1.0) for k in range(n + 1)], o, GLASS)
    hub = 0.42
    for k in range(n):
        lamp = (AMBER, HONEY) if inside else (GLASS, GLASS2)
        out += panel([at(k, hub), at(k + 1, hub), at(k + 1, 1.0), at(k, 1.0)], o, lamp[k % 2])
    out += panel([at(k, hub, 0.02) for k in range(n + 1)], o, HONEY if inside else BRICK3)
    rows = ((-0.02, 0.0), (0.0, 0.11), (0.20, 0.11), (0.26, 0.0)) if lod == 0 else ((0.0, 0.08), (0.24, 0.0))
    arch = [(a*cos(pi*k/n), y + b*sin(pi*k/n)) for k in range(n, -1, -1)]
    out += trail(lambda u, v, d: place(u, v, h + d), arch, rows, GILT if inside else FAIENCE)
    out += run(lambda u, v, d: place(u, v, h + d), -a - 0.24, a + 0.24, ((y - 0.16, 0.0), (y - 0.13, 0.12), (y - 0.02, 0.12), (y + 0.02, 0.0)), GILT if inside else FAIENCE, (1, 1))
    if lod:
        return out
    for k in range(1, n):                                                                    # bars, thick enough to count from the quay
        p, q, s = at(k, hub, 0.02), at(k, 1.0, 0.02), sub(at(k + 0.1, 0.8), at(k - 0.1, 0.8))
        s = unit(add(s, unit(sub(q, p)), -dot(s, unit(sub(q, p)))))
        out += sheet([[add(p, s, -0.045), add(q, s, -0.045)], [add(p, o, 0.05), add(q, o, 0.05)], [add(p, s, 0.045), add(q, s, 0.045)]], o, GILT if inside else INK)
    for r in (hub, 0.74):
        ribs = [(a*r*cos(pi*k/n), y + b*r*sin(pi*k/n)) for k in range(n, -1, -1)]
        out += trail(lambda u, v, d: place(u, v, h + d), ribs, ((-0.035, 0.065), (0.035, 0.065)), GILT if inside else INK)
    return out


def vent(x, z, r, tall, lod, key=ZINC):
    """Ridge ventilator, a drum under a conical hat with its lip turned down."""
    y = over(HULL, z) - 0.10
    rows = ((0, 1.35*r), (0.24, r), (tall, r), (tall, 1.6*r), (tall + 0.14, 1.6*r), (tall + 0.14 + 0.7*r, 0.1*r)) if lod == 0 else ((0, r), (tall, r), (tall + 0.05, 1.6*r), (tall + 0.14 + 0.7*r, 0.1*r))
    return turned((x, y, z), UP, rows, (8, 6)[lod], lambda i, k: (INK, key, key, FAIENCE2, key)[i] if lod == 0 else key, (False, True))


def cowl(x, z, tall, r, lod):
    """Ship's ventilator with its mouth to the river."""
    y = over(HULL, z) - 0.10
    line = [(x, y, z), (x, y + tall, z), (x, y + tall + 0.30, z + 0.12), (x, y + tall + 0.38, z + 0.46)] if lod == 0 else [(x, y, z), (x, y + tall + 0.10, z), (x, y + tall + 0.34, z + 0.42)]
    way = unit(sub(line[-1], line[-2]))
    n = (8, 5)[lod]
    return cord(line, [r, r, 1.25*r, 1.75*r] if lod == 0 else [r, 1.1*r, 1.7*r], n, FAIENCE) + panel(ring(add(line[-1], way, -0.03), way, 1.55*r, n), way, OXBLOOD)


def topside(lod):
    """Ventilators down the keel, bilge keels to hold the snow, the boiler flue at the back."""
    out = []
    for place in (R, L):
        out += fan(place, lod, 0.02)
    if lod == 2:
        return out + block(-5.05, -4.15, 10.5, 11.75, -0.45, 0.45, ZINC, 'd')
    for x, r, tall in ((-1.4, 0.32, 0.55), (-4.6, 0.45, 0.75), (-10.8, 0.36, 0.60)):
        out += vent(x, 0.0, r, tall, lod)
    for x, z, tall, r in ((-7.4, 2.9, 0.75, 0.20), (-8.5, 2.9, 0.55, 0.17), (12.9, 2.9, 0.75, 0.20), (2.8, -3.4, 0.70, 0.20)):
        out += cowl(x, z, tall, r, lod)
    for s in (1, -1):                                                                        # bilge keels
        out += panel([(-12.4, 9.36, s*7.02), (12.4, 9.36, s*7.02), (12.0, 9.62, s*7.28), (-12.0, 9.62, s*7.28)], (0, 0.3, s), INK)
    x, z = 9.6, -7.05                                                                        # boiler flue
    out += block(x - 0.42, x + 0.42, 8.70, 11.70, z - 0.42, z + 0.42, SALMON2, 'du') + block(x - 0.52, x + 0.52, 11.70, 11.96, z - 0.52, z + 0.52, FAIENCE)
    out += turned((x, 11.96, z), UP, ((0, 0.24), (0.60, 0.21), (0.60, 0.15), (0.30, 0.14)) if lod == 0 else ((0, 0.24), (0.60, 0.20)), (8, 5)[lod], INK, (False, lod == 1))
    if lod:
        return out
    for y in (9.60, 10.70):
        out += block(x - 0.46, x + 0.46, y, y + 0.10, z - 0.46, z + 0.46, IRON, 'du')
    for px in (-13.05, 4.35):                                                                # rainwater pipes down the back
        out += rod((px + 0.42, BASE, -Z - 0.10), (px + 0.42, 7.10, -Z - 0.10), 0.055, 6, IRON) + block(px + 0.28, px + 0.56, 6.72, 7.04, -Z - 0.24, -Z, IRON, 'uf')
    return out


def posters(lod):
    """Two glazed cases under the canopy, blank."""
    out = []
    for x in (-4.35, 4.55):
        out += pane(F, x - 0.62, x + 0.62, 0.78, 2.52, 0.075, CREAM)
        out += trail(F, [(x - 0.62, 0.78), (x - 0.62, 2.52), (x + 0.62, 2.52), (x + 0.62, 0.78)], ((0, 0.075), (0, 0.12), (0.09, 0.12), (0.09, 0.0)) if lod == 0 else ((0, 0.12), (0.09, 0.12), (0.09, 0.0)), BRASS, shut=True)
    return out


# ----------------------------------------------------------------------------
# platers: the room. Below y 2.60 nothing stands more than 0.135 off a wall
# ----------------------------------------------------------------------------
def frames(lod):
    """The hull from inside: ten frames, stringers along the plate edges, the keelson, and the pole for the glitter ball."""
    a, b, out = bow(VAULT), bow(VAULT, -0.20), block(-IX, IX, 9.28, 9.64, -0.22, 0.22, WALNUT, 'ulr')
    if lod:
        a, b = [a[i] for i in (0, 1, 2, 5, 8, 9, 10)], [b[i] for i in (0, 1, 2, 5, 8, 9, 10)]
    for x in RIBS:
        for p, q, r, s in zip(a, a[1:], b, b[1:]):
            out += panel([(x - 0.12, r[1], r[0]), (x + 0.12, r[1], r[0]), (x + 0.12, s[1], s[0]), (x - 0.12, s[1], s[0])], (0, -1, -r[0] - s[0]), FAIENCE)
            for d in (-0.12, 0.12) if lod == 0 else ():
                out += panel([(x + d, p[1], p[0]), (x + d, q[1], q[0]), (x + d, s[1], s[0]), (x + d, r[1], r[0])], (d, 0, 0), CREAM)
    if lod:
        return out
    for i in (1, 2, 3, 4, 6, 7, 8, 9):
        o = (0, a[i][1], a[i][0])
        t, n = unit((0, a[i + 1][1] - a[i - 1][1], a[i + 1][0] - a[i - 1][0])), unit((0, b[i][1] - a[i][1], b[i][0] - a[i][0]))
        out += sheet([[(x, p[1], p[2]) for x in (-IX, IX)] for p in (add(o, t, -0.07), add(o, n, 0.08), add(o, t, 0.07))], n, GILT)
    return out + rod((0, 9.30, 0), (0, 6.94, 0), 0.030, 5, BRASS) + turned((0, 6.80, 0), UP, ((0, 0.10), (0.16, 0.10), (0.22, 0.03)), 8, BRASS, (True, False))


def pilaster(place, u, lod, short=False):
    """Thin pier under a frame. Short ones are only the bracket, over the door and behind the stage."""
    o, out = place(0, 0, 0), []
    if not short:
        out += pane(place, u - 0.17, u + 0.17, 0, 6.25, 0.12, CREAM)
        for s in (1, -1) if lod == 0 else ():
            out += panel([place(u + s*0.17, 0, 0), place(u + s*0.17, 0, 0.12), place(u + s*0.17, 5.75, 0.12), place(u + s*0.17, 5.75, 0)], sub(place(s, 0, 0), o), CREAM)
    if lod:
        return out
    return out + run(place, u - 0.24, u + 0.24, ((5.62, 0.0), (5.76, 0.17), (6.08, 0.25), (6.30, 0.25), (6.30, 0.0)), GILT, (1, 1))


def sconce(place, u, v=2.86):
    """Half bowl of light on the face of a pier."""
    rim = [place(u + 0.24*cos(pi*k/6), v + 0.36, 0.12 + 0.20*sin(pi*k/6)) for k in range(7)]
    foot, out = place(u, v, 0.125), panel([place(u + 0.24*cos(pi*k/6), v + 0.35, 0.12 + 0.20*sin(pi*k/6)) for k in range(7)], UP, LAMP)
    for p, q in zip(rim, rim[1:]):
        out += panel([p, q, foot], add(sub(middle([p, q]), place(u, v + 0.36, 0.12)), DOWN, 0.1), GILT)
    return out


def drape(place, u0, u1, v0, v1, n=12):
    """Velvet in folds under a gilt pole box."""
    row = lambda v: [place(u0 + (u1 - u0)*i/n, v, 0.128 if i % 2 else 0.072) for i in range(n + 1)]
    out = sheet([row(v0), row(v1)], out_of(place), lambda i, k: VELVET2 if k % 2 else VELVET)
    return out + run(place, u0 - 0.06, u1 + 0.06, ((v1 - 0.06, 0.0), (v1 - 0.06, 0.13), (v1 + 0.14, 0.13), (v1 + 0.18, 0.0)), GILT, (1, 1))


def framed(place, u0, u1, v0, v1, key, edge, deep=0.05, wide=0.08):
    """Flat blank ground in a plain frame."""
    line = [(u0, v0), (u0, v1), (u1, v1), (u1, v0)]
    return pane(place, u0, u1, v0, v1, 0.015, key) + trail(place, line, ((0, deep), (wide, deep), (wide, 0.0)), edge, shut=True)


def looking_glass(place):
    """Peach mirror in seven leaves, each hung a hair out of line with the next so the lights break up in it."""
    top = lambda u: 3.36 + 0.84*sqrt(max(0.0, 1 - (u/2.1)**2))
    out, us = [], [-2.1 + 0.6*i for i in range(8)]
    for i, (a, b) in enumerate(zip(us, us[1:])):
        h, k = (0.030, 0.052) if i % 2 else (0.052, 0.030)
        out += panel([place(a + 0.008, 1.50, h), place(b - 0.008, 1.50, k), place(b - 0.008, top(b), k), place(a + 0.008, top(a), h)], out_of(place), PEACH)
    return out + trail(place, [(-2.1, 1.50)] + [(u, top(u)) for u in us] + [(2.1, 1.50)], ((0, 0.085), (0.11, 0.085), (0.11, 0.0)), GILT, shut=True)


def grille(u):
    """Brass organ pipes over the heating, one each side of the band."""
    out = framed(IB, u - 1.02, u + 1.02, 1.56, 4.08, DARK, FAIENCE, 0.07, 0.10)
    for i in range(9):
        c, tall = u - 0.88 + 0.22*i, 4.02 - 0.23*abs(i - 4)
        out += run(lambda v, w, h: IB(w, v, h), 1.60, tall, ((c - 0.055, 0.02), (c, 0.095), (c + 0.055, 0.02)), GILT)
    return out


def leaves(lod):
    """The front doors, folded right back on to the inside of the wall. Ship's joinery: a port in each and a brass foot."""
    out = []
    for s in (1, -1):
        a, b = sorted((s*2.12, s*4.12))
        out += plate(IF, a, b, 0.012, 3.10, 0.012, 0.070, TURQ2)
        out += pane(IF, a + 0.05, b - 0.05, 0.06, 0.46, 0.078, BRASS)
        if lod:
            continue
        c = s*3.12
        out += turned(IF(c, 1.96, 0.070), REAR, ((0, 0.40), (0.045, 0.37), (0.045, 0.30), (0.012, 0.29)), 12, BRASS) + panel(ring(IF(c, 1.96, 0.084), REAR, 0.295, 12), REAR, GLASS)
        out += rod(IF(a + 0.18, 1.12, 0.112), IF(b - 0.18, 1.12, 0.112), 0.020, 6, BRASS, (True, True))
        for u in (a + 0.26, b - 0.26):
            out += block(u - 0.03, u + 0.03, 1.08, 1.16, IZ - 0.115, IZ - 0.070, BRASS, 'f')
    return out


def room(lod):
    out = frames(lod) + leaves(lod)
    for place in (IR, IL):
        out += fan(place, lod, 0.02, True)
    for place, bays in ((IF, (-11.6, -8.7, -5.8, -2.9, 0.0, 2.9, 5.8, 8.7, 11.6)), (IB, (-11.6, -8.7, 8.7, 11.6))):      # clerestory, lit from behind
        for i, c in enumerate(bays):
            key = HONEY if i % 2 else AMBER
            if lod:
                out += pane(place, c - 1.05, c + 1.05, 4.66, 6.02, 0.02, key)
                continue
            out += framed(place, c - 1.05, c + 1.05, 4.66, 6.02, key, FAIENCE, 0.07, 0.09)
            for u in (c - 0.36, c + 0.36):
                out += pane(place, u - 0.03, u + 0.03, 4.66, 6.02, 0.045, WALNUT)
            out += pane(place, c - 1.05, c + 1.05, 5.50, 5.55, 0.050, WALNUT)
    if lod:
        return out
    for x in RIBS:
        out += pilaster(IF, x, lod, abs(x) < 2) + pilaster(IB, x, lod, abs(x) < 5)
    for x in (-13.05, -7.25, 7.25, 13.05):
        out += sconce(IF, x) + sconce(IB, x)
    for place, spans in ((IF, ((-IX, -4.16), (4.16, IX))), (IB, ((-IX, IX),)), (IR, ((-IZ, IZ),)), (IL, ((-IZ, IZ),))):
        for a, b in spans:
            out += run(place, a, b, ((0.0, 0.045), (0.17, 0.045), (0.20, 0.0)), INK) + run(place, a, b, ((1.19, 0.0), (1.22, 0.065), (1.31, 0.065), (1.34, 0.0)), FAIENCE)
    for place, half in ((IF, IX), (IB, IX), (IR, IZ), (IL, IZ)):
        out += run(place, -half, half, ((4.27, 0.0), (4.31, 0.09), (4.42, 0.09), (4.46, 0.0)), GILT)
    for place in (IR, IL):
        out += looking_glass(place)
        for z in (-5.45, -2.72, 2.72, 5.45):
            out += pilaster(place, z, lod) + sconce(place, z)
        for a, b in ((-5.12, -3.05), (3.05, 5.12)):
            out += drape(place, a, b, 0.24, 4.02)
        out += framed(place, 6.26, 7.38, 1.56, 3.16, CREAM, GILT) + drape(place, -7.85, -5.80, 0.24, 4.02)
    for s in (1, -1):
        out += grille(s*8.70) + framed(IF, s*5.80 - 0.56, s*5.80 + 0.56, 1.56, 3.16, CREAM, GILT)
    # a ship's clock over the door, stopped at the last waltz
    out += turned(IF(0, 3.84, 0.0), REAR, ((0, 0.40), (0.10, 0.38), (0.10, 0.31), (0.05, 0.30)), 14, BRASS) + panel(ring(IF(0, 3.84, 0.052), REAR, 0.305, 14), REAR, CREAM)
    for t, long, w in ((2.59, 0.17, 0.022), (1.20, 0.25, 0.014)):
        d = (cos(t), sin(t))
        out += panel([IF(-0.05*d[0] - w*d[1], 3.84 - 0.05*d[1] + w*d[0], 0.062), IF(-0.05*d[0] + w*d[1], 3.84 - 0.05*d[1] - w*d[0], 0.062), IF(long*d[0], 3.84 + long*d[1], 0.062)], REAR, INK)
    return out


def platers(lod):
    out = shell(lod) + roof(lod) + dress(lod) + front(lod) + marquee(lod) + stair(lod) + topside(lod)
    return out if lod == 2 else out + posters(lod) + floor(lod) + room(lod)


# ----------------------------------------------------------------------------
# bandstand. Three steps of proscenium with the light hidden between them, velvet inside that, a bronze scallop behind the band
# ----------------------------------------------------------------------------
RED, RED2, RED3, PLUM, PLUM2 = (0x9E202B, 'matte'), (0xB8333B, 'matte'), (0x741720, 'matte'), (0x2C1722, 'matte'), (0x3A1E2C, 'matte')
BRONZE, BRONZE2, HONEYGOLD, STAGE, STAGE2 = (0xB9853F, 'metal'), (0x8E6230, 'metal'), (0xC9974B, 'paint'), (0x7A5232, 'paint'), (0x6B472B, 'paint')
CREST = [(-7.0, 0.0), (-7.0, 4.75), (-6.90, 5.15), (-6.62, 5.42), (-6.20, 5.55), (-1.70, 5.55), (-1.20, 5.72), (-0.62, 5.90), (0.0, 5.97)]
CREST += [(-x, y) for x, y in CREST[-2::-1]]


def S(u, v, h):
    return (u, v, h)


def swag(x0, x1, lod):
    """One bay of the valance with its fringe. Lowest point y 4.36."""
    n, m = ((8, 4), (4, 1))[lod]
    rows = [[(x0 + (x1 - x0)*i/n, 4.97 - j/m*(0.17 + 0.37*sin(pi*i/n)), 0.16 + 0.11*sin(pi*i/n)*(0.4 + 0.6*j/m) + 0.035*(j % 2)) for i in range(n + 1)] for j in range(m + 1)]
    out = sheet(rows, FRONT, lambda j, i: (RED2, RED3, RED, RED3)[j] if lod == 0 else RED)
    return out + (sheet([rows[-1], [(x, y - 0.06, z + 0.012) for x, y, z in rows[-1]]], FRONT, BRONZE) if lod == 0 else [])


def tieback(s, lod):
    """Side curtain caught back with a gilt rope, all of it outside x 5.83."""
    spec = ((4.97, 5.85, 6.62, 0.08), (3.90, 5.85, 6.64, 0.09), (2.95, 5.91, 6.66, 0.09), (2.30, 6.10, 6.68, 0.07), (1.98, 6.29, 6.64, 0.045), (1.80, 6.27, 6.66, 0.05), (1.25, 6.05, 6.68, 0.08), (0.86, 5.97, 6.70, 0.09))
    n = 14 if lod == 0 else 5
    lines = [[(s*(a + (b - a)*i/n), y, 0.10 + (d if i % 2 else -d)) for i in range(n + 1)] for y, a, b, d in (spec if lod == 0 else (spec[0], spec[2], spec[4], spec[7]))]
    out = sheet(lines, FRONT, lambda j, i: RED2 if i % 2 else RED)
    if lod:
        return out
    out += cord([(s*(6.465 + 0.21*cos(tau*i/8)), 1.94 - 0.05*cos(tau*i/8), 0.10 + 0.10*sin(tau*i/8)) for i in range(8)], 0.026, 4, BRONZE, shut=True)
    return out + turned((s*6.30, 1.90, 0.22), DOWN, ((0, 0.02), (0.07, 0.055), (0.12, 0.035), (0.34, 0.065)), 6, BRONZE, (False, True))


def scallop(lod):
    """Blank bronze shell on the backcloth."""
    c = (0, 2.95)
    if lod == 2:
        return panel(ring((0, 2.95, -2.05), FRONT, 1.42, 8), FRONT, BRONZE)
    n = 14 if lod == 0 else 7
    if lod == 0:
        edge = [(c[0] + r*cos(tau*(k + d)/n), c[1] + r*sin(tau*(k + d)/n)) for k in range(n) for d, r in ((0.0, 1.36), (0.25, 1.50), (0.5, 1.545), (0.75, 1.50))]
        out = slab(edge, S, -2.20, -2.10, BRONZE2, BRONZE)
        for k in range(n):                                                                   # one raised rib to every lobe
            t = tau*(k + 0.5)/n
            p, q, w = (c[0] + 1.10*cos(t), c[1] + 1.10*sin(t), -2.09), (c[0] + 1.50*cos(t), c[1] + 1.50*sin(t), -2.095), (-0.085*sin(t), 0.085*cos(t), 0)
            out += panel([add(p, w, -0.6), add(p, FRONT, 0.075), add(q, FRONT, 0.02), add(q, w, -1)], FRONT, BRONZE) + panel([add(p, FRONT, 0.075), add(p, w, 0.6), add(q, w, 1), add(q, FRONT, 0.02)], FRONT, BRONZE)
        out += turned((c[0], c[1], -2.11), FRONT, ((0, 1.17), (0.13, 1.17), (0.13, 1.09), (0.08, 1.07)), 26, GILT)
        return out + panel(ring((c[0], c[1], -2.03), FRONT, 1.075, 26), FRONT, HONEYGOLD)
    return turned((c[0], c[1], -2.20), FRONT, ((0, 1.50), (0.10, 1.44), (0.17, 1.12)), 14, BRONZE) + panel(ring((c[0], c[1], -2.03), FRONT, 1.12, 14), FRONT, HONEYGOLD)


def bandstand(lod):
    # platform, and a brass lip with the footlights slung below it
    out = []
    if lod == 0:
        for i in range(10):
            out += panel([(-7.0, 0.85, -2.58 + 0.502*i), (7.0, 0.85, -2.58 + 0.502*i), (7.0, 0.85, -2.58 + 0.502*(i + 1)), (-7.0, 0.85, -2.58 + 0.502*(i + 1))], UP, STAGE if (i*i) % 3 else STAGE2)
        out += run(S, -7.0, 7.0, ((0.70, 2.38), (0.74, 2.47), (0.825, 2.47), (0.85, 2.44)), BRASS, (1, 1))
    else:
        out += panel([(-7.0, 0.85, -2.58), (7.0, 0.85, -2.58), (7.0, 0.85, 2.44), (-7.0, 0.85, 2.44)], UP, STAGE)
    out += pane(S, -7.0, 7.0, 0.0, 0.85, 2.38 if lod == 0 else 2.44, OXBLOOD) + pane(lambda u, v, h: (u, v, -h), -7.0, 7.0, 0.0, 5.20, 2.42, PLUM)
    for s in (1, -1):
        nose = 2.38 if lod == 0 else 2.44
        out += panel([(s*7.0, 0, -2.58), (s*7.0, 0, nose), (s*7.0, 0.85, nose), (s*7.0, 0.85, -2.58)], (s, 0, 0), OXBLOOD)
        out += panel([(s*6.98, 0.85, -2.42), (s*6.98, 0.85, 1.20), (s*6.98, 4.75, 1.20), (s*6.98, 4.75, -2.42)], (s, 0, 0), TURQ2)
        if lod < 2:
            out += panel([(s*6.98, 4.75, -2.42), (s*6.98, 4.75, 1.20), (s*6.40, 5.36, 1.20), (s*6.40, 5.36, -2.42)], (s, 1, 0), INK)
            out += panel([(s*6.80, 0.85, -2.40), (s*6.80, 0.85, 0.55), (s*6.80, 5.20, 0.55), (s*6.80, 5.20, -2.40)], (-s, 0, 0), PLUM)
    out += panel([(-6.8, 5.20, -2.42), (6.8, 5.20, -2.42), (6.8, 5.20, 0.55), (-6.8, 5.20, 0.55)], DOWN, PLUM) + panel([(-6.4, 5.36, -2.42), (6.4, 5.36, -2.42), (6.4, 5.36, 1.20), (-6.4, 5.36, 1.20)], UP, INK)
    n, m = (52, 2) if lod == 0 else (18, 1) if lod == 1 else (1, 1)                           # backcloth, darker as it goes up
    lines = [[(-6.8 + 13.6*i/n, y, -2.33 + (0.045 if i % 2 else -0.045)) for i in range(n + 1)] for y in ((5.20, 3.60, 0.85) if m == 2 else (5.20, 0.85))]
    out += sheet(lines, FRONT, lambda j, i: (PLUM2 if i % 2 else PLUM) if j or m == 1 else PLUM)
    out += scallop(lod)
    # the proscenium
    steps = ((6.35, 4.95, 0.55), (6.50, 5.10, 0.85), (6.65, 5.25, 1.15), (0, 0, 1.45))
    if lod < 2:
        for k, ((a, t, z), (b, u, zz)) in enumerate(zip(steps[:2], steps[1:])):
            for s in (1, -1):
                out += pane(S, *sorted((s*a, s*b)), 0.85, u, z, (OXBLOOD, FAIENCE)[k])
                out += panel([(s*b, 0.85, z), (s*b, 0.85, zz), (s*b, u, zz), (s*b, u, z)], (-s, 0, 0), AMBER)
            out += pane(S, -a, a, t, u, z, (OXBLOOD, FAIENCE)[k]) + panel([(-b, u, z), (b, u, z), (b, u, zz), (-b, u, zz)], DOWN, AMBER)
        for s in (1, -1):
            out += panel([(s*6.65, 0.85, 1.15), (s*6.65, 0.85, 1.45), (s*6.65, 5.25, 1.45), (s*6.65, 5.25, 1.15)], (-s, 0, 0), OXBLOOD)
        out += panel([(-6.65, 5.25, 1.15), (6.65, 5.25, 1.15), (6.65, 5.25, 1.45), (-6.65, 5.25, 1.45)], DOWN, OXBLOOD)
    face = [(x, max(y, 0.85)) for x, y in CREST]
    out += panel([S(x, y, 1.45) for x, y in face + [(6.65, 0.85), (6.65, 5.25), (-6.65, 5.25), (-6.65, 0.85)]], FRONT, FAIENCE)
    if lod == 2:
        for s in (1, -1):
            out += pane(S, *sorted((s*5.85, s*6.65)), 0.85, 5.25, 0.20, RED)
        return out + pane(S, -5.85, 5.85, 4.45, 5.25, 0.20, RED)
    out += trail(S, face, ((-0.09, 1.45), (-0.09, 1.51), (0.0, 1.51), (0.0, 1.05)) if lod == 0 else ((0.0, 1.45), (0.0, 1.05)), GILT)
    for i in range(8):
        out += swag(-6.35 + 1.5875*i, -6.35 + 1.5875*(i + 1), lod)
    out += tieback(1, lod) + tieback(-1, lod)
    for k in range(9 if lod == 0 else 5):                                                    # shell on the crown of it
        w = pi/(9 if lod == 0 else 5)
        p, q = (0.60*cos(w*k), 5.30 + 0.60*sin(w*k), 1.46), (0.60*cos(w*(k + 1)), 5.30 + 0.60*sin(w*(k + 1)), 1.46)
        top = (0.645*cos(w*(k + 0.5)), 5.30 + 0.645*sin(w*(k + 0.5)), 1.56)
        out += panel([(0, 5.30, 1.52), p, top], FRONT, BRONZE) + panel([(0, 5.30, 1.52), top, q], FRONT, BRONZE2 if lod == 0 else BRONZE)
    for i in range(13):                                                                      # footlights: a gilt shell to the house, the lamp behind it
        x = -6.0 + i
        if lod:
            out += panel([(x - 0.16, 0.62, 2.50), (x + 0.16, 0.62, 2.50), (x + 0.16, 0.82, 2.55), (x - 0.16, 0.82, 2.55)], FRONT, BRONZE) + panel([(x - 0.16, 0.82, 2.55), (x + 0.16, 0.82, 2.55), (x + 0.16, 0.82, 2.44), (x - 0.16, 0.82, 2.44)], UP, LAMP)
            continue
        rim = [(x + 0.185*cos(pi*k/6), 0.65 + 0.185*sin(pi*k/6), 2.555 - 0.05*cos(pi*k/6)**2) for k in range(7)]
        for k, (p, q) in enumerate(zip(rim, rim[1:])):
            out += panel([(x, 0.60, 2.49), p, q], FRONT, BRONZE if k % 2 else GILT)
        out += turned((x, 0.62, 2.475), UP, ((0, 0.04), (0.14, 0.065), (0.205, 0.025)), 5, LAMP, (True, True))
    if lod:
        return out
    for i in range(9):                                                                       # jabots where the swags meet
        x = -6.35 + 1.5875*i
        for d in (-1, 1):
            if abs(x + 0.13*d) < 6.45:
                out += panel([(x, 4.97, 0.29), (x + 0.13*d, 4.97, 0.18), (x + 0.07*d, 4.50, 0.20), (x, 4.40, 0.27)], FRONT, RED2 if d > 0 else RED)
    for s in (1, -1):
        for x in (6.775, 6.875):                                                             # reeds up the piers
            out += run(lambda u, v, h: (s*v, u, h), 0.98, 4.62, ((x - 0.045, 1.45), (x, 1.495), (x + 0.045, 1.45)), TURQ)
        for z in (-2.0, -1.2, -0.4, 0.4):                                                    # and round the sides
            out += run(lambda u, v, h: (s*(6.98 + h), u, v), 0.95, 4.65, ((z - 0.16, 0.0), (z, 0.02), (z + 0.16, 0.0)), FAIENCE2)
        for y in (2.35, 3.15, 3.95):                                                         # three lamps a side, turned in on the band
            o, d = (s*6.50, y, 0.99), unit((-s, -0.18, -0.75))
            out += rod((s*6.66, y + 0.02, 1.0), o, 0.022, 4, IRON) + turned(add(o, d, -0.10), d, ((0, 0.05), (0.03, 0.085), (0.20, 0.10), (0.20, 0.085)), 8, INK, (True, False)) + panel(ring(add(o, d, 0.085), d, 0.09, 8), d, LAMP)
    for i in range(14):                                                                      # rays along the header
        x = (-5.9 + 0.38*i) if i < 7 else (5.9 - 0.38*(i - 7))
        base, tip = (x, 5.29), (x*1.045, 5.46)
        out += panel([S(x - 0.10, 5.29, 1.455), S(x, 5.29, 1.50), S(*tip, 1.46)], FRONT, GILT) + panel([S(x, 5.29, 1.50), S(x + 0.10, 5.29, 1.455), S(*tip, 1.46)], FRONT, BRONZE)
    for i in range(27):                                                                      # rounded slats along the front of the platform
        x = -6.76 + 0.52*i
        out += run(lambda u, v, h: (v, u, h), 0.10, 0.60, ((x - 0.17, 2.38), (x - 0.08, 2.43), (x + 0.08, 2.43), (x + 0.17, 2.38)), OXBLOOD2 if i % 3 else TURQ2)
    return out + run(S, -7.0, 7.0, ((0.0, 2.45), (0.09, 2.45), (0.12, 2.38)), INK)


# ----------------------------------------------------------------------------
# frontmix. An old desk that lives in its own flight case, stood on two trestles that never matched
# ----------------------------------------------------------------------------
CASE, CASE2, SCUFF, ALLOY, DECK, DECK2 = (0x20262B, 'matte'), (0x2C343A, 'matte'), (0x59636A, 'matte'), (0xAAB4B8, 'metal'), (0x24333B, 'paint'), (0x2F4650, 'paint')
IVORY, OCHRE, TEAL, POPPY, TAPE, BLACK = (0xEDE3C8, 'paint'), (0xD29A3C, 'paint'), (0x2F8C86, 'paint'), (0xC4402F, 'paint'), (0xCFCBBE, 'matte'), (0x14181B, 'paint')
GREENLIT, AMBERLIT, REDLIT, VULIT = (0x6FD08A, 'lit'), (0xF3AE4A, 'lit'), (0xE2503A, 'lit'), (0xF6DDA0, 'lit')
TOP = 1.070                                                                                    # the panel, dead flat


def level(u, v, h):
    return (u, h, v)


def knob(x, z, r, key, t):
    """Turned knob with a white line on it, pointing somewhere someone once liked."""
    tip = lambda q, d: (x + q*cos(t + d), TOP + 1.3*r + 0.0025, z + q*sin(t + d))
    return turned((x, TOP, z), UP, ((0, r), (1.3*r, 0.74*r)), 6, key, (False, True)) + panel([tip(0.05*r, 0), tip(0.72*r, -0.24), tip(0.72*r, 0.24)], UP, IVORY)


def reel(x, z, lod):
    """Tape reel lying flat: pack, three spokes, open flange."""
    y = 1.262
    if lod:
        return turned((x, 1.235, z), UP, ((0, 0.085), (0.035, 0.085)), 7, OXBLOOD2, (False, True))
    out = turned((x, 1.240, z), UP, ((0, 0.066), (0.022, 0.066)), 10, OXBLOOD2, (False, True)) + turned((x, y, z), UP, ((0, 0.026), (0.018, 0.022)), 6, ALLOY, (False, True))
    for k in range(3):
        a, b = (cos(tau*k/3 + 0.4), sin(tau*k/3 + 0.4)), 0.013
        out += panel([(x + 0.02*a[0] - b*a[1], y + 0.004, z + 0.02*a[1] + b*a[0]), (x + 0.02*a[0] + b*a[1], y + 0.004, z + 0.02*a[1] - b*a[0]),
                      (x + 0.086*a[0] + 1.8*b*a[1], y + 0.004, z + 0.086*a[1] - 1.8*b*a[0]), (x + 0.086*a[0] - 1.8*b*a[1], y + 0.004, z + 0.086*a[1] + 1.8*b*a[0])], UP, ALLOY)
    return out + turned((x, y - 0.006, z), UP, ((0, 0.096), (0.012, 0.096), (0.012, 0.079)), 11, ALLOY)


def echo(lod):
    """Tape echo at the +X end, meters to the engineer."""
    out = block(0.565, 0.965, TOP, 1.235, -0.455, -0.045, TEAL, 'd')
    for x in (0.665, 0.865):
        out += reel(x, -0.285, lod)
    V = lambda u, v, h: (u, v, -0.045 + h)
    for x in (0.665, 0.865):
        out += pane(V, x - 0.072, x + 0.072, 1.115, 1.205, 0.004, VULIT)
        if lod:
            continue
        out += trail(V, [(x - 0.072, 1.115), (x - 0.072, 1.205), (x + 0.072, 1.205), (x + 0.072, 1.115)], ((0, 0.004), (0, 0.014), (0.012, 0.014), (0.012, 0.0)), BLACK, shut=True)
        t = 2.15 if x < 0.8 else 1.75
        out += panel([V(x - 0.003, 1.122, 0.008), V(x + 0.003, 1.122, 0.008), V(x + 0.070*cos(t), 1.122 + 0.070*sin(t), 0.008)], FRONT, BLACK) + pane(V, x - 0.062, x - 0.022, 1.186, 1.193, 0.007, POPPY)
    if lod:
        return out
    out += block(0.605, 0.925, 1.235, 1.241, -0.440, -0.070, IVORY, 'd') + block(0.715, 0.815, 1.241, 1.275, -0.155, -0.105, ALLOY, 'd')      # deck plate, head cover
    for x in (0.640, 0.890):
        out += turned((x, 1.241, -0.130), UP, ((0, 0.014), (0.030, 0.014)), 6, BRASS, (False, True))
    for p, q in (((0.600, -0.270), (0.626, -0.130)), ((0.640, -0.116), (0.890, -0.116)), ((0.904, -0.130), (0.930, -0.270))):     # the tape, going round and round
        out += panel([(p[0], 1.247, p[1]), (q[0], 1.247, q[1]), (q[0], 1.260, q[1]), (p[0], 1.260, p[1])], FRONT, OXBLOOD2)
    return out


def patchbay(lod):
    """Jack field at the -X end with three leads left in."""
    if lod:
        return block(-0.960, -0.470, TOP, 1.078, -0.450, -0.240, IVORY, 'd')
    out = block(-0.960, -0.470, TOP, 1.076, -0.450, -0.240, IVORY, 'd')
    hole = lambda i, j: (-0.920 + 0.0665*i, 1.076, -0.400 + 0.110*j)
    for i in range(7):
        for j in range(2):
            out += panel(ring(add(hole(i, j), UP, 0.003), UP, 0.022, 6), UP, ALLOY) + panel(ring(add(hole(i, j), UP, 0.006), UP, 0.014, 6), UP, BLACK)
    for (a, b), key, rise in ((((0, 0), (3, 1)), POPPY, 0.13), (((2, 0), (6, 0)), OCHRE, 0.16), (((4, 1), (5, 0)), TEAL, 0.10)):
        p, q = hole(*a), hole(*b)
        for o in (p, q):
            out += turned(o, UP, ((0, 0.011), (0.052, 0.008)), 5, key)
        line = [add(p, UP, 0.050)] + [add(add(mix(p, q, t), UP, 0.050 + rise*4*t*(1 - t)), FRONT, 0.05*sin(pi*t)) for t in (0.12, 0.37, 0.65, 0.90)] + [add(q, UP, 0.050)]
        out += cord(line, 0.0065, 4, key)
    return out


def microphone(lod):
    """Talkback: brass, on a bent black stem, at the back corner of the -X end."""
    line = [(-0.950, TOP, -0.198), (-0.950, 1.240, -0.200), (-0.928, 1.390, -0.182), (-0.868, 1.482, -0.128), (-0.790, 1.510, -0.050), (-0.738, 1.486, 0.022)]
    n = (6, 3)[lod]
    d = unit(sub(line[-1], line[-2]))
    out = cord(line if lod == 0 else line[::2] + line[-1:], 0.009 if lod == 0 else 0.012, n, BLACK)
    if lod:
        return out + turned(line[-1], d, ((0, 0.016), (0.03, 0.034), (0.10, 0.030)), 5, BRASS, (True, True))
    out += turned(line[0], UP, ((0, 0.032), (0.012, 0.030), (0.026, 0.013)), 8, BRASS)
    return out + turned(line[-1], d, ((-0.010, 0.016), (0.030, 0.021), (0.037, 0.038), (0.066, 0.042), (0.096, 0.036), (0.114, 0.018)), 8, lambda i, k: (BRASS, BRASS, BRONZE2, BRASS, BRONZE2)[i], (True, True))


def headphones(lod):
    """Cue cans on a hook off the -X end of the case."""
    c = (-1.118, 0.925, 0.120)
    arc = [(c[0], c[1] + 0.092*sin(t), c[2] + 0.088*cos(t)) for t in [pi*k/(8 if lod == 0 else 4) for k in range(9 if lod == 0 else 5)]]
    out = cord([(c[0], 0.850, c[2] + 0.092)] + arc + [(c[0], 0.850, c[2] - 0.092)], 0.011, 4 if lod == 0 else 3, BLACK)
    for s in (1, -1):
        out += turned((c[0], 0.822, c[2] + s*0.108), (0, 0, -s), ((0, 0.036), (0.009, 0.046), (0.034, 0.046), (0.056, 0.036)) if lod == 0 else ((0, 0.046), (0.05, 0.038)), 8 if lod == 0 else 5,
                      lambda i, k: (OCHRE, BLACK, CASE2)[i] if lod == 0 else BLACK, (True, True))
    if lod:
        return out
    out += rod((-1.035, 1.000, c[2]), (-1.150, 1.012, c[2]), 0.009, 5, ALLOY, (False, True))
    return out + cord([(c[0], 0.780, c[2] + 0.108), (c[0] + 0.01, 0.660, c[2] + 0.130), (-1.085, 0.560, 0.060), (-1.070, 0.640, -0.060), (-1.060, 0.830, -0.110)], 0.006, 4, BLACK)


def trestle(x, key, key2, lod):
    """A-frame. The far legs of one have been let in with a bit of something else."""
    n = (4, 3)[lod]
    out = block(x - 0.045, x + 0.045, 0.690, 0.772, -0.500, 0.500, key, 'u')
    for s in (1, -1):
        for t in (1, -1):
            out += rod((x + t*0.200, -0.02, s*0.560), (x + t*0.030, 0.745, s*0.430), 0.034, n, key2 if s*t < 0 and x > 0 else key)
        if lod == 0:
            out += block(x - 0.165, x + 0.165, 0.235, 0.290, s*0.518 - 0.016, s*0.518 + 0.016, key2)
    return out + (rod((x, 0.262, -0.520), (x, 0.262, 0.520), 0.018, 4, key2) if lod == 0 else [])


def frontmix(lod):
    a, b = 1.040, 0.515
    if lod == 2:
        out = block(-a, a, 0.772, TOP, -b, b, CASE) + block(0.565, 0.965, TOP, 1.25, -0.455, -0.045, TEAL, 'd') + block(-0.960, -0.470, TOP, 1.085, -0.450, 0.400, IVORY, 'd')
        for x in (-0.66, 0.66):
            for s in (1, -1):
                out += rod((x, -0.02, s*0.560), (x, 0.78, s*0.430), 0.05, 3, PLANKED)
        return out + rod((-0.950, TOP, -0.198), (-0.790, 1.50, -0.05), 0.018, 3, BLACK) + turned((-0.780, 1.50, -0.04), (0.6, -0.2, 0.7), ((0, 0.03), (0.10, 0.03)), 4, BRASS, (True, True)) + turned((0.42, 0, 0.16), UP, ((0, 0.23), (0.09, 0.19)), 5, BLACK, (False, True))
    w, d = 0.985, 0.460
    out = []
    for x0, x1, z0, z1, key in ((-0.421, 0.421, -0.422, 0.420, DECK), (-0.421, 0.421, -d, -0.422, DECK2), (-0.421, 0.421, 0.420, d, DECK2), (0.421, w, -d, d, DECK2), (-w, -0.421, -d, d, DECK2)):
        out += panel([(x0, TOP, z0), (x1, TOP, z0), (x1, TOP, z1), (x0, TOP, z1)], UP, key)
    box = [(-a, b), (a, b), (a, -b), (-a, -b)]
    rows = ((-0.055, TOP), (-0.050, 1.088), (0.0, 1.088), (0.0, 1.050), (-0.006, 1.050), (-0.006, 0.806), (0.0, 0.806), (0.0, 0.772)) if lod == 0 else ((-0.055, TOP), (-0.050, 1.088), (0.0, 1.088), (0.0, 0.772))
    out += trail(level, box, rows, lambda i, k: (ALLOY, ALLOY, ALLOY, ALLOY, CASE, ALLOY, ALLOY)[i] if lod == 0 else (ALLOY, ALLOY, CASE)[i], shut=True)
    out += panel([(x, 0.772, z) for x, z in box], DOWN, CASE) + echo(lod) + patchbay(lod) + microphone(lod) + headphones(lod)
    out += trestle(-0.66, PLANKED, PLANKED2, lod) + trestle(0.66, OLDBLUE, PLANKED2, lod)
    tones = (POPPY, IVORY, OCHRE, TEAL, IVORY)
    if lod:
        for x in (-0.86, -0.72, -0.58, 0.58, 0.72, 0.86):
            for z in (0.05, 0.17, 0.29):
                out += turned((x, TOP, z), UP, ((0, 0.030), (0.034, 0)), 4, tones[int(20*z) % 5])
        return out + turned((0.42, -0.01, 0.16), UP, ((0, 0.22), (0.10, 0.24), (0.11, 0.13), (0.04, 0.11)), 8, BLACK)
    for s in (1, -1):                                                                        # wings
        for i in range(4):
            x = s*(0.515 + 0.125*i)
            out += pane(lambda u, v, h: (u, TOP + h, v), x - 0.042, x + 0.042, 0.005 if s > 0 else -0.215, 0.345, 0.003, (DECK, OXBLOOD2, DECK, TURQ2)[i])
            for j in range(4):
                z = 0.045 + 0.088*j if s > 0 else -0.155 + 0.135*j
                out += knob(x, z, 0.0225 if j else 0.0265, tones[(j + (i == 2)) % 5], 1.1*sin(3.1*i + 1.7*j + s) - pi/2)
                if (i + j) % 2 == 0:
                    out += turned((x + 0.033, TOP + 0.003, z + 0.040), UP, ((0, 0.0065), (0.008, 0)), 4, (GREENLIT, GREENLIT, AMBERLIT, REDLIT)[(i*j + j) % 4])
            out += block(x - 0.026, x + 0.026, TOP, 1.083, 0.382, 0.424, (AMBERLIT if i == 1 else IVORY), 'd')
    for z in (-0.4245, 0.4225):                                                              # fine line round the part you play
        out += pane(lambda u, v, h: (u, TOP + h, v), -0.430, 0.430, z - 0.0015, z + 0.0015, 0.003, BRASS)
    for x in (-0.4255, 0.4255):
        out += pane(lambda u, v, h: (u, TOP + h, v), x - 0.0025, x + 0.0025, -0.426, 0.424, 0.003, BRASS)
    for x, z in box:                                                                         # ball corners
        out += turned((x*0.992, 1.030, z*0.985), UP, ((0, 0.022), (0.030, 0.042), (0.064, 0.020)), 6, ALLOY, (True, True))
    front, back = (lambda u, v, h: (u, v, b + h)), (lambda u, v, h: (u, v, -b - h))
    for place in (front, back):
        for x in (-0.56, 0.56):                                                              # butterfly latches
            out += plate(place, x - 0.055, x + 0.055, 0.858, 0.978, -0.004, 0.006, ALLOY) + plate(place, x - 0.010, x + 0.010, 0.880, 0.956, 0.006, 0.026, STEEL)
        out += pane(place, -0.30, 0.34, 0.900, 0.945, -0.002, TAPE)
        for x, y, long in ((-0.86, 0.850, 0.22), (0.14, 0.985, 0.30), (0.78, 0.830, 0.17)):  # where it has met door frames
            out += panel([place(x, y, -0.002), place(x + long, y + 0.022, -0.002), place(x + 0.96*long, y + 0.034, -0.002), place(x + 0.05*long, y + 0.012, -0.002)], out_of(place), SCUFF)
    out += cord([(1.035, 0.905, -0.090), (1.075, 0.915, -0.080), (1.085, 0.915, 0.0), (1.075, 0.915, 0.080), (1.035, 0.905, 0.090)], 0.013, 5, BLACK)
    for r, y, x, z in ((0.205, 0.026, 0.42, 0.16), (0.215, 0.080, 0.41, 0.17)):              # multicore, coiled and dropped
        out += cord([(x + r*cos(tau*k/10), y, z + r*sin(tau*k/10)) for k in range(10)], 0.030, 4, CASE2 if y > 0.05 else BLACK, shut=True)
    return out + cord([(0.60, 0.085, 0.10), (0.78, 0.030, 0.02), (0.90, 0.022, -0.20), (0.88, 0.150, -0.44), (0.80, 0.560, -0.535), (0.76, 0.780, -0.520)], 0.020, 5, CASE2)


PLANKED, PLANKED2, OLDBLUE = (0x93704A, 'matte'), (0x7B5A39, 'matte'), (0x3E6C82, 'paint')


# ----------------------------------------------------------------------------
# mirrorball
# ----------------------------------------------------------------------------
SILVER = ((0xDDE5E8, 'metal'), (0xC0CCD2, 'metal'), (0xF2F5F4, 'metal'), (0xCFD9DD, 'metal'))
TINTS = {0: (0xE88FA8, 'metal'), 5: (0x86BEE8, 'metal'), 9: (0xF3C56E, 'metal'), 12: (0xAE93E2, 'metal')}


def mirrorball(lod):
    """Flat tiles, none of them quite square to its neighbour, and three that fell in the punch in 1979."""
    n, m = ((13, 24), (7, 12), (4, 6))[lod]

    def at(i, k):
        t, a, r = pi*i/n, tau*(k % m)/m, 0.391 - (0.0035*((5*i + 3*(k % m)) % 4)/3 if lod == 0 and 0 < i < n else 0.0)
        return (r*sin(t)*cos(a), -0.66 + r*cos(t), r*sin(t)*sin(a)) if 0 < i < n else (0.0, -0.66 + r*cos(t), 0.0)

    out = []
    for i in range(n):
        for k in range(m):
            pts = [at(i, k), at(i, k + 1), at(i + 1, k + 1), at(i + 1, k)]
            key = DARK if lod == 0 and (i, k) in ((7, 3), (8, 3), (4, 17)) else TINTS.get((5*i + 7*k) % 16, SILVER[(i + 2*k + i*k) % 4])
            out += panel(pts, sub(middle(pts), (0, -0.66, 0)), key)
    if lod == 2:
        return out + panel([(-0.014, 0, 0), (0.014, 0, 0), (0.014, -0.28, 0), (-0.014, -0.28, 0)], FRONT, STEEL)
    s = (8, 5)[lod]
    out += rod((0, 0, 0), (0, -0.275, 0), 0.012, (5, 3)[lod], STEEL)
    return out + turned((0, 0, 0), DOWN, ((0, 0.055), (0.018, 0.055), (0.032, 0.020)) if lod == 0 else ((0, 0.055), (0.030, 0.030)), s, BRASS, (False, True)) + turned((0, -0.215, 0), DOWN, ((0, 0.020), (0.020, 0.042), (0.066, 0.075)) if lod == 0 else ((0, 0.024), (0.066, 0.075)), s, STEEL, (True, False))


# ----------------------------------------------------------------------------
# stackbox
# ----------------------------------------------------------------------------
TOLEX, TOLEX2, CONE, CONE2, FLARE, FLARE2 = (0x1F2427, 'matte'), (0x2A3034, 'matte'), (0x33383A, 'matte'), (0x15191B, 'rubber'), (0x9E3B2C, 'paint'), (0x6E2A22, 'paint')


def baffle(place, loop, u0, u1, v0, v1, h, key):
    """Flat board with a hole the shape of loop in the middle of it."""
    c, out = (sum(p[0] for p in loop)/len(loop), sum(p[1] for p in loop)/len(loop)), []

    def cast(p):
        du, dv = p[0] - c[0], p[1] - c[1]
        t = min(((u1 if du > 0 else u0) - c[0])/du if abs(du) > 1e-9 else 1e9, ((v1 if dv > 0 else v0) - c[1])/dv if abs(dv) > 1e-9 else 1e9)
        return (c[0] + t*du, c[1] + t*dv)

    for p, q in zip(loop, loop[1:] + loop[:1]):
        a, b, pts = cast(p), cast(q), [p, q]
        pts.append(b)
        if abs(a[0] - b[0]) > 1e-6 and abs(a[1] - b[1]) > 1e-6:                              # going round a corner of the board
            pts.append((a[0], b[1]) if min(abs(a[0] - u0), abs(a[0] - u1)) < 1e-6 else (b[0], a[1]))
        out += panel([place(*x, h) for x in pts + [a]], out_of(place), key)
    return out


def driver(y, r, n):
    """Cast frame, rolled surround, paper cone, dust cap."""
    rows = ((0, r), (0.024, 0.985*r), (0.024, 0.90*r), (0.010, 0.88*r), (0.026, 0.82*r), (-0.27*r, 0.27*r), (-0.18*r, 0.0))
    return turned((0, y, 0.400), FRONT, rows, n, lambda i, k: (ALLOY, ALLOY, BLACK, CONE2, CONE2 if k % 6 else SCUFF, TOLEX2)[i] if i < 4 or i == 5 else CONE if k % 5 else CONE2)


def stackbox(lod):
    """Bass bin below, twelve and an arched flare above, on a flight case lid with wheels under it."""
    boxes = ((0.550, 0.172, 1.418), (0.550, 1.430, 2.652))
    if lod == 2:
        out = block(-0.57, 0.57, 0.0, 0.17, -0.465, 0.465, CASE2) + block(-0.55, 0.55, 0.17, 2.66, -0.44, 0.44, TOLEX, 'd')
        return out + panel(ring((0, 0.86, 0.46), FRONT, 0.43, 6), FRONT, CONE) + panel(ring((0, 1.72, 0.46), FRONT, 0.27, 5), FRONT, CONE) + panel([(-0.46, 2.04, 0.46), (0.46, 2.04, 0.46), (0.42, 2.48, 0.46), (0, 2.62, 0.46), (-0.42, 2.48, 0.46)], FRONT, FLARE)
    arch = [(-0.455, 2.055), (-0.455, 2.330), (-0.395, 2.490), (-0.235, 2.585), (0.0, 2.610), (0.235, 2.585), (0.395, 2.490), (0.455, 2.330), (0.455, 2.055)]
    out = block(-0.565, 0.565, 0.055, 0.165, -0.460, 0.460, CASE)
    for x, y0, y1 in boxes:
        out += block(-x, x, y0, y1, -0.440, 0.425, TOLEX, 'f' if lod == 0 else '')
    if lod:
        for y, r in ((0.860, 0.44), (1.735, 0.27)):
            out += turned((0, y, 0.425), FRONT, ((0, r), (0.025, 0.92*r)), 9, ALLOY) + panel(ring((0, y, 0.440), FRONT, 0.93*r, 9), FRONT, CONE)
        return out + panel([S(u, v, 0.445) for u, v in arch], FRONT, FLARE2) + trail(S, arch, ((0, 0.455), (0.03, 0.455)), FLARE, shut=True)
    for x, z in ((-0.47, -0.36), (0.47, -0.36), (-0.47, 0.36), (0.47, 0.36)):                # wheels
        out += turned((x - 0.020, 0.035, z), RIGHT, ((0, 0.036), (0.040, 0.036)), 7, CONE2, (True, True))
    out += trail(level, [(-0.565, 0.460), (0.565, 0.460), (0.565, -0.460), (-0.565, -0.460)], ((-0.030, 0.168), (0.005, 0.168), (0.005, 0.138)), ALLOY, shut=True)
    for x, y0, y1 in boxes:                                                                  # lip round the front of each box, worn along the bottom
        line = [(-x + 0.045, y0 + 0.045), (-x + 0.045, y1 - 0.045), (x - 0.045, y1 - 0.045), (x - 0.045, y0 + 0.045)]
        out += trail(S, line, ((0, 0.400), (0, 0.450), (0.045, 0.450), (0.045, 0.425)), lambda i, k: SCUFF if (i, k) == (2, 3) else TOLEX2 if i == 1 else TOLEX, shut=True)
        for sx in (1, -1):
            for y, w in ((y0, 1), (y1, -1)):                                                 # pressed corners
                a, b = sorted((sx*(x - 0.075), sx*(x + 0.006)))
                c, d = sorted((y - 0.004*w, y + 0.075*w))
                out += block(a, b, c, d, 0.360, 0.456, ALLOY, 'b' + ('l' if sx > 0 else 'r') + ('u' if w > 0 else 'd'))
    hole = lambda y, r, n: [(r*cos(tau*k/n), y + r*sin(tau*k/n)) for k in range(n)]
    out += baffle(S, hole(0.900, 0.415, 12), -0.505, 0.505, 0.440, 1.373, 0.400, CONE2) + driver(0.900, 0.440, 18)
    out += baffle(S, hole(1.735, 0.245, 12), -0.505, 0.505, 1.475, 2.020, 0.400, CONE2) + driver(1.735, 0.258, 14)
    mouth = [(u, 2.055 + 0.955*(v - 2.055)) for u, v in arch]
    out += baffle(S, mouth, -0.505, 0.505, 2.000, 2.607, 0.400, CONE2)
    flare = [[(k*u, 2.290 + k*(v - 2.290), z) for u, v in mouth] for k, z in ((1.0, 0.400), (0.62, 0.230), (0.24, 0.020))]
    for i, (p, q) in enumerate(zip(flare, flare[1:])):
        for k in range(9):
            pts = [p[k], p[(k + 1) % 9], q[(k + 1) % 9], q[k]]
            out += panel(pts, add(sub((0, 2.290, 0), (middle(pts)[0], middle(pts)[1], 0)), FRONT, 0.3), (FLARE, FLARE2)[i])
    out += panel(flare[-1], FRONT, DARK) + trail(S, [(p[0], p[1]) for p in flare[0]], ((0, 0.400), (0.004, 0.418), (0.030, 0.418), (0.034, 0.400)), FLARE, shut=True)
    for x in (-0.15, 0.15):                                                                  # vanes in the flare
        out += panel([(0.4*x, 2.21, 0.10), (x, 2.075, 0.385), (x, 2.555, 0.385), (0.4*x, 2.37, 0.10)], (1 if x < 0 else -1, 0, 0), FLARE2)
    for x in (-0.27, 0.27):                                                                  # ports
        out += pane(S, x - 0.17, x + 0.17, 0.262, 0.392, 0.404, DARK) + trail(S, [(x - 0.17, 0.262), (x - 0.17, 0.392), (x + 0.17, 0.392), (x + 0.17, 0.262)], ((0, 0.404), (0.018, 0.416), (0.026, 0.400)), TOLEX2, shut=True)
    out += pane(S, -0.505, 0.505, 0.217, 0.440, 0.400, CONE2)
    for s in (1, -1):
        for y in (0.86, 2.10):                                                               # bar handles let into the sides
            side = lambda u, v, h: (s*(0.550 + h), v, u)
            out += pane(side, -0.115, 0.115, y - 0.050, y + 0.050, 0.004, DARK) + trail(side, [(-0.115, y - 0.050), (-0.115, y + 0.050), (0.115, y + 0.050), (0.115, y - 0.050)], ((0, 0.004), (0.010, 0.010), (0.022, 0.0)), ALLOY, shut=True)
            out += rod(side(-0.110, y, 0.012), side(0.110, y, 0.012), 0.008, 4, ALLOY)
    out += cord([(0.18, 2.12, -0.440), (0.19, 2.02, -0.450), (0.31, 1.55, -0.452), (0.27, 1.10, -0.452), (0.16, 0.92, -0.450), (0.15, 0.84, -0.440)], 0.013, 4, POPPY)
    out += pane(S, -0.33, 0.02, 1.380, 1.412, 0.4530, TAPE) + pane(S, 0.10, 0.36, 1.436, 1.466, 0.4530, TAPE)
    return out + panel([(-0.40, 2.655, 0.10), (-0.05, 2.655, 0.14), (-0.06, 2.655, 0.19), (-0.41, 2.655, 0.15)], UP, TAPE) + panel([(-0.42, 1.150, 0.4530), (-0.505, 1.150, 0.4530), (-0.505, 0.920, 0.4530)], FRONT, SCUFF)


def create(a):
    for name, make, levels in (('platers', platers, 3), ('bandstand', bandstand, 3), ('frontmix', frontmix, 3), ('mirrorball', mirrorball, 3), ('stackbox', stackbox, 3)):
        for lod in range(levels):
            a.asset(name, lod)
            send(a, make(lod))
