"""Hard Shoulder FM · group 73 · the small light. The coast book at Dunnet Head, and a run of Caithness dyke.

Game axes, metres: +Y up, +Z back down the road to Cornwall. Standing in front of the post +X is the reader's LEFT.

  coastbook   levels 0 1 2   parts body (0, 0, 0) and bulb (0, 2.29, -0.14)   inside x +-0.91, y 0 to 2.72, z +-0.56
  dyke        levels 0 1     part body   x -2 to +2 exactly, y -0.26 to 1.13, z +-0.38

Only the bulb uses 'lamp'. Nothing else gives light.
"""
from math import cos, sin, sqrt, pi, tau

# Hardpoints, asset metres. Text areas are flat and empty; "out" is the way they face, "runs" the way a line of type
# reads, size is width by height. Lift type off these faces: nothing is modelled in front of them.
HARDPOINTS = {
    'lamp': dict(centre=(0, 2.29, -0.14), radius=0.096, height=0.216),
    'sign': dict(centre=(0, 1.805, 0.012), out=(0, 0, 1), runs=(-1, 0, 0), size=(1.34, 0.495)),
    'walkers': dict(centre=(0.655, 0.905, 0.270), out=(0, 0, 1), runs=(-1, 0, 0), size=(0.30, 0.08)),
    'plaque': dict(centre=(0, 1.80, -0.214), out=(0, 0, -1), runs=(1, 0, 0), size=(0.38, 0.11)),
    'cable': dict(anchor=(0, 2.611, -0.14), neck_radius=0.034),            # neck of the insulator on top of the hood
    'shelf': dict(centre=(0, 0.979, 0.470), out=(0, 0.914, 0.407), size=(0.80, 0.10)),    # worn ledge below the book
    'book': dict(centre=(0, 1.087, 0.245), out=(0, 0.914, 0.407), size=(0.56, 0.29)),
    'horn': dict(mouth=(0.851, 1.077, 0.308), out=(0.936, 0.100, 0.339), pear=(0.515, 1.041, 0.187)),
}

IRON, IRONDEEP, IRONWORN, RUST = 0x173F45, 0x0F2A31, 0x47777A, 0x8A4A2B
BRASS, BRASSWORN, CREAM, WARM = 0xC2953C, 0xE3C478, 0xEFE3C9, 0xE6C583
TIMBER, TIMBERDEEP, TIMBERWORN = 0x8B7559, 0x5E4C3A, 0xC2AC8A
ENAMEL, PRIMER, PORCELAIN, RUBBER = 0x113844, 0x586966, 0xECE7DA, 0x1B1D20
PAGE, PAGEEDGE, LEATHER, STRING = 0xF4EAD2, 0xD8C69C, 0x5A2A20, 0xB8A27A
DEEPRED, YELLOW, GLOW = 0x9A1F1C, 0xFECB4E, 0xFFDDA3
FLAG, FLAGPALE, BEDDING, LICHEN, MOSS, STRAW = 0x7E827D, 0xA5A497, 0x434B4D, 0xBFA24C, 0x9BA48A, 0xA2955F

UP = (0, 1, 0)
PZ = -0.14                                                      # the post stands a little behind the origin
LAMP = (0, 2.29, PZ)
BOARD_Y, BOARD_Z = 1.805, 0.012                                 # centre height and front plane of the sign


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


def mix(p, q, t):
    return tuple(u + (v - u)*t for u, v in zip(p, q))


def facet(a, pts, toward, col, mat='matte'):
    """One polygon of 3 or 4 points turned to look along toward. Repeated points are dropped and a warped quad is
    split along the diagonal that stands proud."""
    p = []
    for q in pts:
        if all(dot(sub(q, r), sub(q, r)) > 1e-10 for r in p):
            p.append(q)
    if len(p) < 3:
        return
    n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if dot(n, toward) < 0:
        p.reverse()
        n = cross(sub(p[1], p[0]), sub(p[2], p[0]))
    if len(p) == 4:
        d = dot(n, sub(p[3], p[0])) / (sqrt(dot(n, n)) or 1.0)
        if abs(d) > 5e-5:
            for t in (((0, 1, 2), (0, 2, 3)) if d < 0 else ((0, 1, 3), (1, 2, 3))):
                a.face([p[i] for i in t], col, mat)
            return
    a.face(p, col, mat)


def poly(a, pts, toward, col, mat='matte'):
    """Flat convex polygon with any number of sides, turned to look along toward."""
    n = (0, 0, 0)
    for p, q in zip(pts, pts[1:] + pts[:1]):
        n = add(n, cross(p, q))
    a.mesh(pts if dot(n, toward) > 0 else pts[::-1], [tuple(range(len(pts)))], col, mat)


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


def slab(a, at, u0, u1, v0, v1, d0, d1, col, mat='matte', skip=''):
    """Box in the frame of at(u, v, d), right handed. skip drops faces: L R at u0 u1, D U at v0 v1, B F at d0 d1."""
    v = [at(x, y, z) for z in (d0, d1) for y in (v0, v1) for x in (u0, u1)]
    a.mesh(v, [q for k, q in SIDES.items() if k not in skip], col, mat)


def block(a, x0, x1, y0, y1, z0, z1, col, mat='matte', skip=''):
    slab(a, lambda x, y, z: (x, y, z), x0, x1, y0, y1, z0, z1, col, mat, skip)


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


def loft(a, loops, key, ends=(True, True)):
    """Skin over equal closed loops of a roughly convex section. key is one finish, or key(i, k) for side k of band i."""
    n, pick = len(loops[0]), key if callable(key) else (lambda i, k: key)
    for i, (p, q) in enumerate(zip(loops, loops[1:])):
        c = middle(list(p) + list(q))
        for k in range(n):
            pts = [p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]]
            facet(a, pts, sub(middle(pts), c), *pick(i, k))
    if ends[0]:
        poly(a, list(loops[0]), sub(middle(loops[0]), middle(loops[1])), *pick(0, 0))
    if ends[1]:
        poly(a, list(loops[-1]), sub(middle(loops[-1]), middle(loops[-2])), *pick(len(loops) - 2, 0))


def sweep(a, path, wide, w, t, key, ends=(True, True)):
    """Flat bar bent along path: w across the unit vector wide, t thick."""
    loops = []
    for i, p in enumerate(path):
        n = cross(wide, unit(sub(path[min(i + 1, len(path) - 1)], path[max(i - 1, 0)])))
        loops.append([add(add(p, wide, u*w/2), n, v*t/2) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    loft(a, loops, key, ends)


def cord(a, path, r, sides, col, mat='matte'):
    for p, q in zip(path, path[1:]):
        a.tube(p, q, r, col, mat, sides=sides, cap=False)


def rounded(hw, hh, r, seg):
    """Rounded rectangle about the origin as (x, y), anticlockwise."""
    pts = []
    for cx, cy, t0 in ((hw - r, r - hh, -pi/2), (hw - r, hh - r, 0), (r - hw, hh - r, pi/2), (r - hw, r - hh, pi)):
        pts += [(cx + r*cos(t0 + pi/2*k/seg), cy + r*sin(t0 + pi/2*k/seg)) for k in range(seg + 1)]
    return pts


# ----------------------------------------------------------------------------
# post, lantern and bulb
# ----------------------------------------------------------------------------
def post(a, lod):
    """Cast-iron column: bolted foot, two rings, a capital that opens into the lamp gallery. Rubbed bright on its edges."""
    iron, deep, worn = (IRON, 'paint'), (IRONDEEP, 'paint'), (IRONWORN, 'paint')
    if lod:
        turn(a, (0, 0, PZ), UP, [(0.128, 0.150, iron), (0.200, 0.100, iron), (0.320, 0.070, iron), (0.800, 0.058, iron),
                                 (2.060, 0.048, iron), (2.126, 0.132, worn), (2.146, 0.132, deep), (2.146, 0, None)], 8)
        return
    turn(a, (0, 0, PZ), UP, [
        (0.128, 0.152, iron), (0.150, 0.152, worn), (0.160, 0.140, iron), (0.178, 0.108, iron), (0.225, 0.086, iron),
        (0.292, 0.074, deep), (0.300, 0.091, worn), (0.326, 0.091, deep), (0.336, 0.067, iron), (0.796, 0.058, deep),
        (0.806, 0.074, worn), (0.856, 0.074, deep), (0.866, 0.055, iron), (1.460, 0.050, iron), (2.050, 0.046, deep),
        (2.058, 0.061, worn), (2.078, 0.061, deep), (2.088, 0.050, iron), (2.112, 0.088, iron), (2.126, 0.132, worn),
        (2.146, 0.132, deep), (2.146, 0, None)], 12)
    for k in range(4):                                          # foot bolts
        t = tau*(k + 0.5)/4
        turn(a, (0.126*cos(t), 0.150, PZ + 0.126*sin(t)), UP, [(0, 0.015, (IRONDEEP, 'metal')), (0.017, 0.013, (IRONWORN, 'metal')),
                                                              (0.017, 0, None)], 6)


def lantern(a, lod):
    """Flared rain hood on two flat side bars with four round guard wires, open to the front and the back. The insulator
    on top takes the overhead line."""
    hi = lod == 0
    dark, iron, worn, white = (IRONDEEP, 'paint'), (IRON, 'paint'), (IRONWORN, 'paint'), (CREAM, 'paint')
    brass, pot = (BRASS, 'metal'), (PORCELAIN, 'paint')
    c = (0, 0, PZ)
    if hi:
        turn(a, c, UP, [(2.446, 0.044, white), (2.436, 0.120, white), (2.400, 0.250, worn), (2.410, 0.260, dark),
                        (2.428, 0.196, dark), (2.456, 0.128, dark), (2.492, 0.082, dark), (2.532, 0.058, worn),
                        (2.544, 0.058, dark), (2.548, 0.038, None)], 18)
        turn(a, c, UP, [(2.390, 0, brass), (2.390, 0.041, brass), (2.450, 0.048, None)], 10)              # lampholder
        turn(a, c, UP, [(2.540, 0.040, brass), (2.562, 0.040, pot), (2.566, 0.030, pot), (2.574, 0.050, pot),
                        (2.594, 0.055, pot), (2.602, 0.034, pot), (2.620, 0.034, pot), (2.627, 0.046, pot),
                        (2.645, 0.045, pot), (2.664, 0.016, pot), (2.664, 0, None)], 10)
        cord(a, [(0.008, 2.610, PZ - 0.033), (0.014, 2.578, PZ - 0.072), (0.014, 2.532, PZ - 0.082), (0.006, 2.494, PZ - 0.066)],
             0.007, 5, RUBBER, 'rubber')                                                                  # drip loop
        ring = (IRON, 'metal')
        turn(a, (0, 2.186, PZ), UP, [(-0.005, 0.131, ring), (0.000, 0.141, ring), (0.005, 0.131, ring), (-0.005, 0.131, None)], 12)
    else:
        turn(a, c, UP, [(2.440, 0.050, white), (2.400, 0.250, worn), (2.410, 0.260, dark), (2.456, 0.128, dark),
                        (2.544, 0.056, dark), (2.550, 0.040, pot), (2.575, 0.054, pot), (2.611, 0.036, pot), (2.664, 0, None)], 10)
        turn(a, c, UP, [(2.390, 0.041, brass), (2.442, 0.050, None)], 6)
    for s in (-1, 1):
        path = ((0.118, 2.130), (0.172, 2.190), (0.190, 2.290), (0.182, 2.370), (0.160, 2.424))
        sweep(a, [(s*x, y, PZ) for x, y in (path if hi else path[::2])], (0, 0, 1), 0.030, 0.012, iron, (False, False))
    for k in range(4):
        t = tau*(k + 0.5)/4
        path = ((0.112, 2.140), (0.140, 2.200), (0.150, 2.300), (0.138, 2.428)) if hi else ((0.120, 2.140), (0.146, 2.424))
        cord(a, [(r*cos(t), y, PZ + r*sin(t)) for r, y in path], 0.0055 if hi else 0.007, 4, IRON, 'metal')


def bulb(a, lod):
    """The light. Its own part, pivot at the middle of the glass."""
    a.part('bulb', LAMP)
    g = (GLOW, 'lamp')
    prof = ([(-0.108, 0, g), (-0.104, 0.034, g), (-0.086, 0.066, g), (-0.050, 0.089, g), (-0.005, 0.096, g), (0.040, 0.089, g),
             (0.074, 0.069, g), (0.096, 0.046, g), (0.108, 0.040, g), (0.108, 0, None)],
            [(-0.108, 0, g), (-0.080, 0.070, g), (0.000, 0.096, g), (0.080, 0.064, g), (0.108, 0, None)],
            [(-0.108, 0, g), (0.000, 0.100, g), (0.108, 0, None)])[lod]
    turn(a, LAMP, UP, prof, (14, 8, 6)[lod])
    a.part('body', (0, 0, 0))


# ----------------------------------------------------------------------------
# enamel sign
# ----------------------------------------------------------------------------
def sign(a, lod):
    """Dark teal enamel board. The face is one flat polygon; two warm rims stand outside the text area."""
    hi = lod == 0
    seg = 3 if hi else 1

    def ring(hw, hh, r, z):
        return [(x, BOARD_Y + y, z) for x, y in rounded(hw, hh, r, seg)]

    face, warm, gilt = (ENAMEL, 'paint'), (WARM, 'paint'), (BRASS, 'metal')
    z = BOARD_Z
    loops = [ring(0.728, 0.293, 0.050, z - 0.024), ring(0.730, 0.295, 0.052, z - 0.006), ring(0.724, 0.289, 0.048, z)]
    loft(a, loops if hi else [loops[0], loops[2]], face, (False, True))
    poly(a, loops[0], (0, 0, -1), PRIMER, 'paint')
    for hw, hh, r, w, h, key in ((0.722, 0.287, 0.047, 0.016, 0.009, gilt), (0.692, 0.264, 0.036, 0.009, 0.007, warm)):
        o0, o1 = ring(hw, hh, r, z - 0.001), ring(hw - 0.002, hh - 0.002, r, z + h)
        i1, i0 = ring(hw - w, hh - w, r - w*0.6, z + h), ring(hw - w - 0.002, hh - w - 0.002, r - w*0.6, z - 0.001)
        n = len(o0)
        for p, q, out in ((o0, o1, 1), (o1, i1, 0), (i1, i0, -1)) if hi else ((o1, i1, 0),):
            for k in range(n):
                j = (k + 1) % n
                pts = [p[k], p[j], q[j], q[k]]
                m = middle(pts)
                facet(a, pts, (0, 0, 1) if out == 0 else (out*m[0], out*(m[1] - BOARD_Y)*4, 0.3), *key)


# ----------------------------------------------------------------------------
# desk. bed(u, s, h): u across (+ is the reader's left), s up the 24 degree slope from the front edge, h off the boards
# ----------------------------------------------------------------------------
def bed(u, s, h):
    return (u, 0.935 + 0.4067*s + 0.9135*h, 0.500 - 0.9135*s + 0.4067*h)


def lid(u, t, h):
    """Frame of the open lid: t up from its hinge, h out of the face that looks at the reader."""
    return (u, 1.1556 + 0.9903*t + 0.1392*h, 0.0783 - 0.1392*t + 0.9903*h)


def plinth(a, lod):
    """Two Caithness flags laid flat, dark bedding showing at their edges and lichen on top."""
    low = ((0.44, 0.16), (0.30, 0.24), (-0.22, 0.25), (-0.46, 0.12), (-0.45, -0.34), (-0.28, -0.50), (0.26, -0.49), (0.46, -0.30))
    top = ((0.31, 0.09), (0.18, 0.15), (-0.17, 0.14), (-0.32, 0.04), (-0.30, -0.31), (-0.16, -0.40), (0.19, -0.39), (0.33, -0.22))

    def ring(pts, y, inset):
        out = []
        for x, z in pts:
            d = sqrt(x*x + (z - PZ)**2)
            out.append((x*(1 - inset/d), y, PZ + (z - PZ)*(1 - inset/d)))
        return out

    for pts, col, rows in ((low, FLAG, ((0, 0), (0.028, 0.002), (0.036, 0.011), (0.060, 0.004), (0.072, 0.020))),
                           (top, FLAGPALE, ((0.068, 0.002), (0.094, 0), (0.101, 0.009), (0.121, 0.003), (0.132, 0.018)))):
        loops = [ring(pts, y, i) for y, i in (rows if lod == 0 else (rows[0], rows[-1]))]
        band = (col, BEDDING, col, FLAGPALE) if lod == 0 else (col,)
        loft(a, loops, lambda i, k: (band[i], 'matte'), (False, False))
        poly(a, loops[-1], UP, col)
    if lod:
        return
    for x, z, y, r, col in ((0.24, 0.02, 0.136, 0.045, LICHEN), (-0.25, -0.22, 0.136, 0.038, MOSS), (0.37, 0.10, 0.076, 0.040, MOSS),
                            (-0.38, -0.05, 0.076, 0.046, LICHEN), (0.20, -0.44, 0.076, 0.036, LICHEN)):
        poly(a, [(x + r*q*cos(tau*k/6), y, z + r*q*0.8*sin(tau*k/6)) for k, q in enumerate((1.0, 0.7, 1.1, 0.9, 0.65, 1.05))],
             UP, col)


def braces(a, lod):
    """Clamp plates round the post, two arms under the desk and one long curved strut."""
    hi, iron, worn = lod == 0, (IRON, 'paint'), (IRONWORN, 'paint')
    for s in (-1, 1):
        path = [(s*0.17, 0.895, -0.205), (s*0.17, 0.895, 0.047), (s*0.17, 0.852, 0.455)]
        sweep(a, path if hi else path[::2], (1, 0, 0), 0.036, 0.020, iron)
    path = [(0, 0.455, -0.090), (0, 0.500, 0.000), (0, 0.575, 0.095), (0, 0.675, 0.185), (0, 0.775, 0.262), (0, 0.868, 0.330)]
    sweep(a, path if hi else [path[0], path[2], path[5]], (1, 0, 0), 0.036, 0.026, iron)
    if hi:
        for z0, z1 in ((-0.212, -0.192), (-0.090, -0.070)):
            block(a, -0.205, 0.205, 0.874, 0.918, z0, z1, *worn)
        for x in (-0.09, 0.09):
            a.tube((x, 0.896, -0.224), (x, 0.896, -0.058), 0.010, IRONDEEP, 'metal', sides=6)


def desk(a, lod):
    """Weathered timber desk. Its front ledge is dished and pale where everybody leans to write."""
    hi, wood, deep, pale = lod == 0, (TIMBER, 'matte'), (TIMBERDEEP, 'matte'), (TIMBERWORN, 'matte')
    extrude(a, [(-0.395, y, z) for x, y, z in ((0, 0.905, 0.047), (0, 0.858, 0.492), bed(0, 0.0, 0.0), bed(0, 0.492, 0.0))],
            (0.79, 0, 0), *deep)
    if lod == 2:
        return
    if not hi:
        for s in (-1, 1):
            extrude(a, [(s*0.395, 0.900, 0.040), (s*0.395, 0.850, 0.502), (s*0.395, 0.962, 0.523), (s*0.395, 1.177, 0.040)],
                    (s*0.026, 0, 0), *wood)
        slab(a, bed, -0.425, 0.425, -0.024, 0.118, -0.030, 0.034, *pale)
        slab(a, lid, -0.40, 0.40, 0.0, 0.345, -0.022, 0.0, *wood)
        return
    for s in (-1, 1):
        extrude(a, [(s*0.395, 0.900, 0.040), (s*0.395, 0.850, 0.502), (s*0.395, 0.945, 0.5235), (s*0.395, 0.9638, 0.519),
                    (s*0.395, 1.177, 0.040)], (s*0.026, 0, 0), *wood)
        u0, u1 = min(s*0.3935, s*0.4225), max(s*0.3935, s*0.4225)
        slab(a, bed, u0, u1, 0.120, 0.470, 0.032, 0.038, *pale, 'B')                          # rubbed top edges
    for y0, y1, col in ((0.898, 1.018, TIMBER), (1.024, 1.150, 0x7F6B52)):
        block(a, -0.396, 0.396, y0, y1, 0.030, 0.050, col, 'matte')                           # back boards
    loops = []
    for x in (-0.428, -0.28, -0.12, 0.12, 0.28, 0.428):
        w = 0.009*(1 - (x/0.428)**2)
        loops.append([bed(x, s, h) for s, h in ((-0.022, -0.030), (-0.024, 0.020 - w), (-0.010, 0.036 - w), (0.098, 0.036 - w),
                                                (0.118, 0.022), (0.118, -0.004))])
    loft(a, loops, lambda i, k: pale if (0 < i < 4 and k in (1, 2)) or k == 1 else wood)


def lid_open(a, lod):
    """Three-board lid standing open under the sign: battens, a postcard somebody pinned up, hinges, hasp and a brass stay."""
    if lod:
        return
    iron, brass = (IRONDEEP, 'metal'), (BRASS, 'metal')
    for t0, t1, col in ((0.0, 0.112, TIMBER), (0.115, 0.228, 0x94805F), (0.231, 0.343, 0x83704F)):
        slab(a, lid, -0.40, 0.40, t0, t1, -0.022, 0.0, col)
    slab(a, lid, -0.392, 0.392, 0.341, 0.348, -0.021, -0.001, TIMBERWORN)
    for u in (-0.31, 0.31):
        slab(a, lid, u - 0.026, u + 0.026, 0.018, 0.326, 0.0, 0.015, TIMBERDEEP, 'matte', 'B')
        slab(a, lid, u - 0.018, u + 0.018, -0.006, 0.215, -0.031, -0.022, *iron, 'F')          # strap hinge on the back
        a.tube(lid(u - 0.034, -0.004, -0.030), lid(u + 0.034, -0.004, -0.030), 0.012, *iron, sides=6)
    # postcard from the other end of the road: sky, sea, a headland and its white tower
    def card(pts, h, col):
        poly(a, [lid(0.10 + 0.17*u, 0.105 + 0.118*t, h) for u, t in pts], (0, 0.139, 0.990), col, 'paint')
    card([(0, 0.02), (1, 0), (1, 0.98), (0, 1)], 0.0035, CREAM)
    card([(0.05, 0.42), (0.95, 0.40), (0.95, 0.92), (0.05, 0.94)], 0.0060, 0x9DBCC2)
    card([(0.05, 0.08), (0.95, 0.06), (0.95, 0.40), (0.05, 0.42)], 0.0060, 0x2F7078)
    card([(0.05, 0.30), (0.52, 0.30), (0.40, 0.55), (0.22, 0.62), (0.05, 0.60)], 0.0085, 0x6A7445)
    card([(0.20, 0.58), (0.29, 0.58), (0.275, 0.82), (0.215, 0.82)], 0.0110, CREAM)
    for u in (0.115, 0.257):
        a.tube(lid(u, 0.214, 0.002), lid(u, 0.214, 0.010), 0.006, *brass, sides=5, top=0, cap=False)
    # hasp folded down on the lid, its staple on the ledge
    slab(a, lid, -0.024, 0.024, 0.258, 0.336, 0.0, 0.006, *brass, 'B')
    slab(a, lid, -0.007, 0.007, 0.272, 0.306, 0.005, 0.0085, RUBBER, 'matte', 'B')
    cord(a, [bed(0, 0.103, 0.020), bed(0, 0.100, 0.046), bed(0, 0.080, 0.046), bed(0, 0.077, 0.020)], 0.0045, 4, *brass)
    p, q = bed(-0.427, 0.330, 0.012), lid(-0.427, 0.205, -0.010)
    a.beam(p, q, 0.005, *brass, depth=0.014)                                                  # stay and its two studs
    for m in (p, q):
        turn(a, add(m, (0.028, 0, 0)), (-1, 0, 0), [(0, 0.012, brass), (0.036, 0.010, (BRASSWORN, 'metal')), (0.036, 0, None)], 6)


# ----------------------------------------------------------------------------
# book, pencil. Page heights off the bed as (u, h) from the gutter outwards: the left-hand side has seen more use
# ----------------------------------------------------------------------------
LEAVES = {1: ((0.000, 0.015), (0.020, 0.036), (0.055, 0.046), (0.120, 0.042), (0.200, 0.034), (0.272, 0.026)),
          -1: ((0.000, 0.015), (0.018, 0.030), (0.050, 0.037), (0.120, 0.033), (0.200, 0.027), (0.272, 0.020))}


def leaf(u):
    """Height of the open page at u."""
    pts, x = LEAVES[1 if u > 0 else -1], abs(u)
    for (u0, h0), (u1, h1) in zip(pts, pts[1:]):
        if x <= u1:
            return h0 + (h1 - h0)*(x - u0)/(u1 - u0)
    return pts[-1][1]


def book(a, lod):
    """The coast book, open and never shut. Leather boards, a heavy spine, two swelling leaves, many hands of writing."""
    hi, page, edge, hide = lod == 0, (PAGE, 'matte'), (PAGEEDGE, 'matte'), (LEATHER, 'matte')
    s0, s1, out = 0.150, 0.440, (0, 0.914, 0.407)
    if not hi:
        slab(a, bed, -0.300, 0.300, 0.138, 0.452, 0.0, 0.011, *hide, 'B')
        for s in (-1, 1):
            pts = [(s*u, h) for u, h in (LEAVES[s][0], LEAVES[s][2], LEAVES[s][5])]
            for (u0, h0), (u1, h1) in zip(pts, pts[1:]):
                facet(a, [bed(u0, s0, h0), bed(u1, s0, h1), bed(u1, s1, h1), bed(u0, s1, h0)], out, *page)
                facet(a, [bed(u0, s0, 0.010), bed(u1, s0, 0.010), bed(u1, s0, h1), bed(u0, s0, h0)], (0, -0.407, 0.914), *edge)
            facet(a, [bed(s*0.272, s0, 0.010), bed(s*0.272, s1, 0.010), bed(s*0.272, s1, pts[2][1]), bed(s*0.272, s0, pts[2][1])],
                  (s, 0, 0), *edge)
            for k in range(6 if s > 0 else 3):
                t = 0.405 - 0.040*k
                facet(a, [bed(s*u, v, leaf(s*u) + 0.004) for u, v in ((0.075, t), (0.250, t), (0.250, t + 0.012), (0.075, t + 0.012))],
                      out, 0x5C6470)
        return
    for s in (-1, 1):
        u0, u1 = min(s*0.012, s*0.300), max(s*0.012, s*0.300)
        slab(a, bed, u0, u1, 0.138, 0.452, 0.001, 0.010, *hide, 'B')
        for v, w in ((0.138, 1), (0.452, -1)):                                                # brass corners
            facet(a, [bed(s*0.300, v, 0.012), bed(s*0.262, v, 0.012), bed(s*0.300, v + w*0.038, 0.012)], out, BRASS, 'metal')
        pts = [(s*u, h) for u, h in LEAVES[s]]
        for (p, h0), (q, h1) in zip(pts, pts[1:]):
            facet(a, [bed(p, s0, h0), bed(q, s0, h1), bed(q, s1, h1), bed(p, s1, h0)], out, *page)
            for v, w in ((s0, -1), (s1, 1)):
                facet(a, [bed(p, v, 0.010), bed(q, v, 0.010), bed(q, v, h1), bed(p, v, h0)], (0, 0.407*w, -0.914*w), *edge)
        facet(a, [bed(s*0.272, s0, 0.010), bed(s*0.272, s1, 0.010), bed(s*0.272, s1, pts[-1][1]), bed(s*0.272, s0, pts[-1][1])],
              (s, 0, 0), *edge)
    extrude(a, [bed(u, 0.134, h) for u, h in ((-0.024, 0.0), (-0.030, 0.007), (-0.014, 0.0135), (0.014, 0.0135), (0.030, 0.007),
                                             (0.024, 0.0))], sub(bed(0, 0.456, 0), bed(0, 0.134, 0)), 0x43201A, 'matte')
    # the bottom corner of the left-hand leaf lifting in the wind
    fold = [bed(0.180, s0, leaf(0.180) + 0.0015), bed(0.222, s0 + 0.002, 0.039), bed(0.270, 0.200, 0.036),
            bed(0.271, 0.245, leaf(0.271) + 0.0015)]
    facet(a, fold, out, *page)
    facet(a, [fold[1], bed(0.262, s0 + 0.010, 0.060), fold[2]], out, *page)
    # Writing. A line runs from the reader's left, so towards -X: a date, a name, a place. Nothing legible.
    pens = (0x26313D, 0x3B4F73, 0x54402F, 0x26313D, 0x3F5F5A, 0x6A3A34)
    names, places = (0.34, 0.28, 0.40, 0.31, 0.24, 0.37, 0.29, 0.42, 0.33), (0.24, 0.30, 0.18, 0.28, 0.33, 0.20, 0.27, 0.16, 0.25)

    def stroke(start, v, p0, p1, tall, lean, col, over=0.0):
        """Slanted dash between p0 and p1 of the 0.185 m writing width."""
        ends = [(start - 0.185*p0, v), (start - 0.185*p1, v), (start - 0.185*p1 - lean, v + tall), (start - 0.185*p0 - lean, v + tall)]
        lift = (0.0045 if start > 0 else 0.0028) + over
        facet(a, [bed(u, w, leaf(u) + lift) for u, w in ends], out, col)

    for start, rows in ((0.146, 9), (-0.066, 4)):
        for k in range(rows):
            v, col = 0.410 - 0.0268*k, pens[(k + (start < 0)) % 6]
            wide = 0.45 if start > 0 else 1.0                                                 # the left page writes inside its flat half
            stroke(start, v, 0.0, 0.11*wide, 0.0075, 0.002, col)
            stroke(start, v - 0.001, 0.19*wide, (0.19 + names[k])*wide, 0.0085, 0.003, col)
            stroke(start, v, 0.68*wide, (0.68 + places[k])*wide, 0.0070, 0.002, col)
            if k % 2 == 0:
                stroke(start, v - 0.006, 0.24*wide, 0.27*wide, 0.021, 0.004, col, 0.0012)     # a capital with a tail
        # signatures on the outer half of the full page
        if start > 0:
            for k in range(4):
                stroke(0.262, 0.404 - 0.040*k, 0.04*(k % 3), 0.04*(k % 3) + 0.34, 0.010, 0.004, pens[(k*5 + 2) % 6])
    # ribbon out of the spine, down the page and over the ledge
    strip = ((-0.006, 0.452, 0.020), (-0.012, 0.400, leaf(-0.012) + 0.004), (-0.026, 0.250, leaf(-0.026) + 0.005),
             (-0.034, 0.150, leaf(-0.034) + 0.005), (-0.036, 0.132, 0.026), (-0.040, 0.085, 0.031), (-0.044, -0.010, 0.031),
             (-0.046, -0.028, 0.012), (-0.050, -0.026, -0.045))
    for (u0, v0, h0), (u1, v1, h1) in zip(strip, strip[1:]):
        facet(a, [bed(u0 - 0.007, v0, h0), bed(u0 + 0.007, v0, h0), bed(u1 + 0.007, v1, h1), bed(u1 - 0.007, v1, h1)], out,
              DEEPRED, 'matte')
    # a ringed beach pebble to hold the place
    stone, band = (0x59646A, 'matte'), (PORCELAIN, 'matte')
    turn(a, bed(0.205, 0.415, leaf(0.205) - 0.002), out, [(0, 0.020, stone), (0.009, 0.028, band), (0.014, 0.026, stone),
                                                         (0.022, 0.013, stone), (0.024, 0, None)], 8)


def pencil(a, lod):
    """Stub of a pencil on a string, left on the blank half of the page."""
    p, q = bed(-0.232, 0.196, leaf(-0.232) + 0.006), bed(-0.120, 0.222, leaf(-0.120) + 0.006)
    d = unit(sub(q, p))
    if lod:
        a.tube(p, q, 0.006, YELLOW, 'paint', sides=4, cap=False)
        return
    a.tube(p, q, 0.0050, YELLOW, 'paint', sides=6)
    a.tube(q, add(q, d, 0.014), 0.0050, TIMBERWORN, 'matte', sides=6, top=0.0018, cap=False)
    a.tube(add(q, d, 0.013), add(q, d, 0.019), 0.0020, 0x26313D, 'matte', sides=5, top=0, cap=False)
    a.tube(add(p, d, -0.010), p, 0.0054, BRASS, 'metal', sides=6)
    cord(a, [add(p, d, 0.006), bed(-0.268, 0.168, 0.026), bed(-0.292, 0.112, 0.036), bed(-0.330, 0.030, 0.037),
             bed(-0.352, -0.026, 0.032), bed(-0.376, -0.036, -0.040), bed(-0.405, -0.030, -0.072), bed(-0.432, 0.000, -0.062),
             bed(-0.426, 0.030, -0.034)], 0.0028, 4, STRING)
    turn(a, bed(-0.418, 0.030, -0.030), (-1, 0, 0), [(0, 0.010, (BRASS, 'metal')), (0.012, 0.008, (BRASS, 'metal')), (0.012, 0, None)], 6)


# ----------------------------------------------------------------------------
# sign back and plaque, horn, pencil tin, what people have left
# ----------------------------------------------------------------------------
def astern(u, v, d):
    """Frame on the back of the post at the height of the sign: u towards -X, v up, d out behind."""
    return (-u, BOARD_Y + v, -0.192 - d)


def sign_back(a, lod):
    """Channels and clamps that carry the board, a cream plaque on the post, and the enamel's few chips."""
    hi, dark, brass = lod == 0, (IRONDEEP, 'metal'), (BRASS, 'metal')
    for y in (1.655, 1.955):
        block(a, -0.62, 0.62, y - 0.018, y + 0.018, -0.036, -0.011, *dark, 'F')
        if hi:
            block(a, -0.080, 0.080, y - 0.024, y + 0.024, -0.206, -0.188, *dark)
            for x in (-0.066, 0.066):
                a.tube((x, y, -0.216), (x, y, -0.030), 0.007, IRONWORN, 'metal', sides=5)
            for x in (-0.57, 0.57):
                a.tube((x, y, -0.030), (x, y, -0.047), 0.013, IRONWORN, 'metal', sides=6, top=0.009)
        else:
            block(a, -0.070, 0.070, y - 0.024, y + 0.024, -0.200, -0.030, *dark, 'F')
    slab(a, astern, -0.225, 0.225, -0.087, 0.077, -0.008, 0.013, *brass, 'B')
    slab(a, astern, -0.206, 0.206, -0.069, 0.059, 0.010, 0.022, CREAM, 'paint', 'B')
    if not hi:
        return
    for x in (-0.44, 0.44):
        block(a, x - 0.016, x + 0.016, 1.560, 2.050, -0.029, -0.011, *dark, 'F')
    for x, y, w, drop in ((-0.566, 1.635, 0.020, 0.085), (0.574, 1.635, 0.016, 0.060), (0.030, 1.930, 0.022, 0.110)):
        facet(a, [(x - w, y, -0.0155), (x + w, y, -0.0155), (x + w*0.3, y - drop, -0.0155)], (0, 0, -1), RUST)
    for x, y, w, h in ((-0.40, -0.277, 0.034, 0.007), (0.27, 0.277, 0.045, 0.006), (0.712, 0.10, 0.006, 0.030),
                       (-0.712, -0.13, 0.006, 0.022), (0.55, -0.277, 0.020, 0.007)):
        poly(a, [(x + w*p, BOARD_Y + y + h*q, BOARD_Z + 0.0115) for p, q in ((-1, -0.4), (-0.3, -1), (0.8, -0.7), (1, 0.5), (0, 1))],
             (0, 0, 1), RUST)


HORN, AXIS = (0.648, 1.055, 0.235), (0.9357, 0.0995, 0.3384)     # where the bell begins and the way it points


def horn(a, lod):
    """Brass squeeze horn on the reader's left, the rubber pear within reach of the desk, WALKERS plate hung below it."""
    hi, brass, rub, inside = lod == 0, (BRASS, 'metal'), (RUBBER, 'rubber'), (0x6B4E1E, 'metal')
    polish, iron = (BRASSWORN, 'metal'), (IRON, 'paint')

    def along(k):
        return add(HORN, AXIS, k)

    back = (-AXIS[0], -AXIS[1], -AXIS[2])
    if hi:
        turn(a, HORN, AXIS, [(0, 0.0125, brass), (0.050, 0.0135, brass), (0.110, 0.0185, brass), (0.155, 0.028, brass),
                             (0.188, 0.042, brass), (0.208, 0.058, polish), (0.216, 0.064, polish), (0.218, 0.060, inside),
                             (0.190, 0.038, inside), (0.150, 0.022, (RUBBER, 'matte')), (0.150, 0, None)], 14)
        a.tube(along(-0.082), along(0.004), 0.0118, *brass, sides=8, cap=False)
        swing = [add(add(along(-0.040 + 0.030*sin(tau*k/8)), UP, -0.031 + 0.031*cos(tau*k/8)), (0.3384, 0, -0.9357), -0.016*(k/8))
                 for k in range(9)]
        cord(a, swing, 0.0085, 5, *brass)                                                     # one turn of pipe
        turn(a, along(-0.074), back, [(0, 0.017, polish), (0.012, 0.019, brass), (0.014, 0.017, rub), (0.026, 0.031, rub),
                                      (0.050, 0.046, rub), (0.078, 0.047, rub), (0.104, 0.036, rub), (0.120, 0.016, rub),
                                      (0.123, 0, None)], 12)
        arm = [(0.416, 0.975, 0.235), (0.560, 0.975, 0.247), (0.700, 0.975, 0.262), (0.800, 0.985, 0.275), (0.828, 1.006, 0.280)]
        sweep(a, arm, (0, 0, 1), 0.028, 0.009, iron)
        block(a, 0.418, 0.430, 0.940, 1.010, 0.200, 0.270, *iron)                             # wall flange, two bolts
        for z in (0.214, 0.256):
            a.tube((0.428, 0.975, z), (0.438, 0.975, z), 0.008, IRONWORN, 'metal', sides=5, top=0.006)
        for k, z in ((-0.050, 0.251), (0.045, 0.261)):                                        # two clips up to the pipe
            p = along(k)
            a.beam((p[0], 0.976, z), (p[0], p[1] - 0.004, p[2]), 0.018, *iron, depth=0.007)
            turn(a, add(p, AXIS, -0.009), AXIS, [(0, 0.0165, iron), (0.018, 0.0165, None)], 8)
        for x, z in ((0.545, 0.246), (0.765, 0.270)):
            cord(a, [(x, 0.973, z), (x, 0.952, 0.257)], 0.005, 4, *brass)
    else:
        turn(a, HORN, AXIS, [(-0.080, 0.014, brass), (0.110, 0.020, brass), (0.188, 0.042, brass), (0.216, 0.064, inside),
                             (0.150, 0, None)], 8)
        turn(a, along(-0.078), back, [(0, 0.018, rub), (0.050, 0.047, rub), (0.100, 0.037, rub), (0.119, 0, None)], 6)
        block(a, 0.418, 0.810, 0.970, 0.980, 0.240, 0.268, *iron, 'L')
    block(a, 0.485, 0.825, 0.850, 0.960, 0.250, 0.262, *((IRON, 'paint') if hi else (IRONDEEP, 'paint')))
    block(a, 0.497, 0.813, 0.861, 0.949, 0.260, 0.270, CREAM, 'paint', 'B')


def tin(a, lod):
    """Enamel mug of spare stubs strapped to the other side of the desk."""
    c, tin_, rim = (-0.468, 0.955, 0.250), (CREAM, 'paint'), (0x2F6F78, 'paint')
    if lod:
        turn(a, c, UP, [(0, 0.034, tin_), (0.100, 0.038, (RUBBER, 'matte')), (0.092, 0, None)], 6)
        return
    turn(a, c, UP, [(0, 0, tin_), (0, 0.034, tin_), (0.092, 0.0375, rim), (0.101, 0.0385, rim), (0.101, 0.0325, tin_),
                    (0.030, 0.030, (0x3A3A36, 'matte')), (0.030, 0, None)], 10)
    turn(a, add(c, (0, 0.044, 0)), UP, [(0, 0.0395, (IRONDEEP, 'metal')), (0.016, 0.0400, None)], 10)
    block(a, -0.436, -0.418, 0.995, 1.017, 0.232, 0.268, IRONDEEP, 'metal', 'R')
    for x, z, dx, dz, h, col in ((0.012, 0.010, 0.012, 0.010, 0.148, DEEPRED), (-0.014, 0.006, -0.012, 0.004, 0.136, 0x2F6F78),
                                 (0.002, -0.016, 0.002, -0.014, 0.126, YELLOW)):
        p, q = add(c, (x, 0.032, z)), add(c, (x + dx, h, z + dz))
        a.tube(p, q, 0.0050, col, 'paint', sides=5, cap=False)
        a.tube(q, add(q, unit(sub(q, p)), 0.013), 0.0050, TIMBERWORN, 'matte', sides=5, top=0, cap=False)


def offerings(a, lod):
    """A few stones carried the length of the country, and dry grass round the flags."""
    quartz, red, slate, green = (0xE4E1D5, 'matte'), (0x9C5A48, 'matte'), (0x56626A, 'matte'), (0x466250, 'matte')
    if lod:
        turn(a, (0.245, 0.130, 0.045), UP, [(0, 0.045, slate), (0.050, 0.034, quartz), (0.090, 0, None)], 5)
        return
    y = 0.131
    for r, h, key, dx, dz, tip in ((0.052, 0.036, slate, 0, 0, (0.05, 1, 0)), (0.040, 0.030, red, 0.006, -0.004, (-0.08, 1, 0.05)),
                                   (0.029, 0.024, quartz, -0.004, 0.003, (0.06, 1, -0.07)), (0.017, 0.019, green, 0.002, 0.002, (0, 1, 0.1))):
        turn(a, (0.245 + dx, y, 0.045 + dz), tip, [(0, 0.68*r, key), (0.42*h, r, key), (h, 0.58*r, key), (h, 0, None)], 7)
        y += h - 0.002
    for x, z, y, r, key in ((-0.235, 0.075, 0.131, 0.030, quartz), (-0.170, 0.098, 0.131, 0.021, green), (0.080, 0.112, 0.131, 0.024, red),
                            (-0.375, 0.105, 0.071, 0.033, slate), (0.395, 0.050, 0.071, 0.027, quartz)):
        turn(a, (x, y, z), (0.05, 1, 0.08), [(0, 0.7*r, key), (0.5*r, r, key), (1.05*r, 0.45*r, key), (1.05*r, 0, None)], 6)
    for x, z, n, h, turn_ in ((0.47, 0.17, 5, 0.17, 0.3), (-0.48, 0.02, 4, 0.14, 1.1), (-0.35, -0.46, 5, 0.18, 2.0), (0.42, -0.42, 4, 0.15, 0.8),
                              (0.05, 0.275, 3, 0.10, 1.7)):
        for k in range(n):
            t, reach = turn_ + tau*k/n, h*(0.25 + 0.12*(k % 3))
            root, bend = (x + 0.012*cos(t), 0, z + 0.012*sin(t)), (x + 0.45*reach*cos(t), 0.62*h, z + 0.45*reach*sin(t))
            tip = (x + reach*cos(t), h*(1 - 0.1*(k % 2)), z + reach*sin(t))
            side = (-0.0055*sin(t), 0, 0.0055*cos(t))
            col = STRAW if k % 2 else 0x7F7B4E
            facet(a, [add(root, side), add(root, side, -1), add(bend, side, -0.7), add(bend, side, 0.7)], (cos(t), 0.4, sin(t)), col, 'grass')
            facet(a, [add(bend, side, 0.7), add(bend, side, -0.7), tip], (cos(t), 0.4, sin(t)), col, 'grass')


# ----------------------------------------------------------------------------
# dyke. Courses are (bottom, top, half depth, joints along x). Both ends share one section, so runs meet edge to edge
# ----------------------------------------------------------------------------
COURSES = (((-0.260, 0.015, 0.345, (-2, -1.02, 0.08, 1.10, 2)), (0.020, 0.135, 0.318, (-2, -1.42, -0.55, 0.42, 1.36, 2)),
            (0.140, 0.215, 0.300, (-2, -0.98, 0.02, 0.80, 1.62, 2)), (0.220, 0.345, 0.306, (-2, -1.55, -0.66, 0.22, 1.05, 2)),
            (0.350, 0.425, 0.284, (-2, -1.16, -0.30, 0.64, 1.48, 2)), (0.430, 0.545, 0.292, (-2, -1.62, -0.82, 0.05, 0.93, 2)),
            (0.550, 0.620, 0.268, (-2, -1.08, -0.15, 0.55, 1.40, 2)), (0.625, 0.735, 0.276, (-2, -1.50, -0.58, 0.36, 1.24, 2)),
            (0.740, 0.795, 0.312, (-2, -0.90, 0.25, 1.30, 2))),
           ((-0.260, 0.200, 0.332, (-2, -0.62, 0.80, 2)), (0.205, 0.500, 0.298, (-2, -1.20, 0.25, 2)),
            (0.505, 0.795, 0.290, (-2, -0.35, 1.05, 2))))


def chance(i, j, k=0):
    """Repeatable number from 0 to 1 for stone j of course i."""
    v = sin(i*12.9898 + j*78.233 + k*37.719)*43758.5453
    return v - v//1


def dyke(a, lod):
    """Dry-laid Caithness flag: through-stones in thin courses, dark in the joints, a leaning cope with one flag gone."""
    a.asset('dyke', lod)
    hi = lod == 0
    tones = ('stone', 'wall', 'slate', 'stone', 'trim', 'wall', 'slate')
    faces = [f for k, f in SIDES.items() if k != 'D']
    if hi:
        block(a, -2, 2, -0.26, 0.74, -0.17, 0.17, BEDDING, 'matte', 'UDLR')
    for r, (y0, y1, half, joints) in enumerate(COURSES[lod]):
        for i, (p, q) in enumerate(zip(joints, joints[1:])):
            ends = []
            for e, x in ((0, p), (1, q)):
                loose = 0.0 if abs(x) == 2 else 1.0                     # stones at the two ends are laid true

                def stray(k, size):
                    return loose*size*(chance(r, 2*i + e, k) - 0.5)
                gap = loose*(0.005 + 0.013*chance(r, i + e, 9))
                ends.append((x + (gap if e == 0 else -gap), y0 + (stray(1, 0.010) if r else 0.0), y1 + stray(2, 0.016),
                             half + stray(3, 0.050), stray(4, 0.050) - half))
            (xa, la, ta, fa, ba), (xb, lb, tb, fb, bb) = ends
            v = [(xa, la, ba), (xb, lb, bb), (xa, ta, ba + 0.010), (xb, tb, bb + 0.010),
                 (xa, la, fa), (xb, lb, fb), (xa, ta, fa - 0.010), (xb, tb, fb - 0.010)]
            a.mesh(v, faces, 'slate' if r == 0 else tones[(3*r + 2*i + int(3*chance(r, i, 5))) % 7], 'matte')
            if hi and r and chance(r, i, 6) > 0.60:                     # lichen, laid on the face of its own stone
                s = 1 if chance(r, i, 7) > 0.45 else -1
                low, high = (v[4:6], v[6:8]) if s > 0 else (v[0:2], v[2:4])
                cu, wide = 0.25 + 0.5*chance(r, i, 8), (0.05 + 0.05*chance(r, i, 10))/(q - p)
                pts = []
                for du, dw in ((-1, -0.25), (-0.2, -0.40), (0.9, -0.28), (0.7, 0.30), (-0.4, 0.38)):
                    m = mix(mix(low[0], low[1], cu + wide*du), mix(high[0], high[1], cu + wide*du), 0.5 + dw)
                    pts.append((m[0], m[1], m[2] + 0.005*s))
                poly(a, pts, (0, 0, s), LICHEN if chance(r, i, 11) > 0.4 else MOSS)
    n = 18 if hi else 6
    for i in range(n):
        if hi and i == 11:
            continue                                                    # the missing flag
        x, last = -1.985 + 4.0*i/n, i == n - 1
        t = (0.055 if last else 0.050 + 0.024*chance(20, i)) if hi else 0.36
        lean = (0.140 if last else 0.110 + 0.050*chance(21, i)) if hi else 0.16
        tall, f, b = 0.245 + 0.075*chance(22, i), 0.235 + 0.060*chance(23, i), -0.235 - 0.060*chance(24, i)
        y, top, cut = 0.785, 0.785 + tall, 0.025 + 0.050*chance(25, i)
        v = [(x, y, b), (x + t, y, b), (x + lean, top, b + cut), (x + lean + t, top - 0.018, b + cut),
             (x, y, f), (x + t, y, f), (x + lean, top, f - cut), (x + lean + t, top - 0.018, f - cut)]
        a.mesh(v, faces, ('slate', 'stone', 'wall', 'slate', 'stone')[int(5*chance(26, i))], 'matte')
    if not hi:
        return
    for k in range(20):                                                 # short dead grass along both feet
        s, x, h = (1 if k % 2 else -1), -1.88 + 0.196*k + 0.05*chance(30, k), 0.10 + 0.09*chance(31, k)
        drift, col = 0.10*(chance(32, k) - 0.5), STRAW if k % 3 else 0x7F7B4E
        root, bend, tip = (x, -0.03, 0.346*s), (x + 0.4*drift, 0.6*h, 0.360*s), (x + drift, h, 0.374*s)
        facet(a, [add(root, (0.008, 0, 0)), add(root, (-0.008, 0, 0)), add(bend, (-0.006, 0, 0)), add(bend, (0.006, 0, 0))],
              (0, 0.2, s), col, 'grass')
        facet(a, [add(bend, (0.006, 0, 0)), add(bend, (-0.006, 0, 0)), tip], (0, 0.2, s), col, 'grass')


def coastbook_far(a):
    a.asset('coastbook', 2)
    block(a, -0.40, 0.40, 0, 0.13, -0.44, 0.18, FLAG, 'matte', 'D')
    a.tube((0, 0.13, PZ), (0, 2.13, PZ), 0.066, IRON, 'paint', sides=5, cap=False)
    desk(a, 2)
    extrude(a, [(-0.40, 1.156, 0.078), (-0.40, 1.498, 0.030), (-0.40, 1.495, 0.008), (-0.40, 1.153, 0.056)], (0.80, 0, 0), TIMBER)
    facet(a, [bed(-0.28, 0.15, 0.030), bed(0.28, 0.15, 0.030), bed(0.28, 0.44, 0.030), bed(-0.28, 0.44, 0.030)], (0, 1, 0), PAGE)
    block(a, -0.73, 0.73, BOARD_Y - 0.295, BOARD_Y + 0.295, -0.012, 0.004, WARM, 'paint')
    facet(a, [(-0.70, BOARD_Y - 0.265, 0.024), (0.70, BOARD_Y - 0.265, 0.024), (0.70, BOARD_Y + 0.265, 0.024),
              (-0.70, BOARD_Y + 0.265, 0.024)], (0, 0, 1), ENAMEL, 'paint')
    turn(a, (0, 0, PZ), UP, [(2.440, 0, (CREAM, 'paint')), (2.400, 0.255, (IRONDEEP, 'paint')), (2.540, 0.050, (PORCELAIN, 'paint')),
                             (2.664, 0, None)], 6)
    for s in (-1, 1):
        a.tube((s*0.150, 2.12, PZ), (s*0.175, 2.42, PZ), 0.013, IRON, 'paint', sides=3, cap=False)
    turn(a, HORN, AXIS, [(-0.180, 0.044, (RUBBER, 'rubber')), (-0.060, 0.016, (BRASS, 'metal')), (0.216, 0.064, None)], 4)
    block(a, 0.420, 0.820, 0.855, 0.955, 0.250, 0.268, CREAM, 'paint', 'U')
    sweep(a, [(0, 0.455, -0.090), (0, 0.868, 0.330)], (1, 0, 0), 0.036, 0.030, (IRON, 'paint'), (False, False))
    bulb(a, 2)


def create(a):
    for lod in (0, 1):
        a.asset('coastbook', lod)
        for build in (plinth, post, lantern, bulb, sign, sign_back, braces, desk, lid_open, book, pencil, horn, tin, offerings):
            build(a, lod)
    coastbook_far(a)
    for lod in (0, 1):
        dyke(a, lod)
