"""Hard Shoulder FM · group 87 · zone. Comfort Zone, H5, Milton Keynes. The kettle is always on.

Game axes, metres: +Y up, +Z out of the front, +X right. Seen from the forecourt +X is on the viewer's LEFT and lettering on a
+Z face runs from +X to -X. One static part 'body' per asset, every colour fixed.

comfortzone   walls x +-5.400, z +-3.250. Room x +-5.270, z +-3.120, floor y 0.000, ceiling y 2.930
  way in      x +-1.350, y 0 to 2.420, clear from the street into the room at every level
  sign        flat deep petrol #0B3A44, x +-4.510, y 3.095 to 4.105, face z 3.530, nothing in front of it. Its rim stands outside that field
  windows     open holes, no pane in any of them. Clear glass sizes (centre, width x height), fit yours on these planes:
              front (+-3.350, 1.525, 3.205) 2.59 x 1.04     right (5.355, 1.550, -0.200) 2.89 x 0.99 across Z
              left (-5.355, 1.550, 0.300) 2.69 x 0.99 across Z     back (-3.850, 1.800, -3.205) 1.29 x 0.59
  advert      back wall face z -3.120. Flat cream and empty from x 0.50 to 3.05, y 0.92 to 2.93, so yours at z -3.100 stands 20 mm off
  key board   back wall, centre (-1.350, 1.620), 1.50 x 0.98, cork face z -3.086. Hooks x -1.935 to -0.765 every 0.195, y 1.965 1.750
              1.535 1.320, tips at z -3.050. The one at (-0.765, 1.965) has a kingfisher label and no key. Four more are bare
  coat        by the way in, front wall inside, x 1.38 to 1.97, y 0.90 to 1.88, stands 0.21 off the wall
  switches    double rocker (-1.565, 1.245, 3.108), conduit up the wall to the ceiling and along to the lights
  lights      two unlit battens, undersides centred (+-2.500, 2.850, 0), 1.55 x 0.15 along X. Porch underside y 2.670, z 3.25 to 3.78
  the rest    night shutter rolled up over the way in, y 2.487 to 2.880, z 2.85 to 3.12. Clock (0.300, 2.420, -3.074) radius 0.160, stopped at 5.40.
              Six frames of the salesperson of the month, x 3.30 3.92 4.54, y 1.98 1.36. Trunking and sockets along the back at y 0.32.
              Fuse box (-5.225, 2.100, -2.410). Heater (-5.230, 0.400, 0.300). Smoke alarm (0, 2.890, -1.200). Extinguisher (5.180, 0.560, 2.560)
              Roller blinds inside every window, 0.14 to 0.21 in from the footprint line, none lower than 0.60 below the head
  roof        deck y 3.120, edge x +-5.51, z -3.38 to 3.42. Condenser (-3.70, 3.47, -1.10), flue cap (3.55, 4.02, -2.20), aerial to y 5.04 at
              (4.72, -2.72), dish (-4.95, 3.74, 2.10), cone (4.25, 1.60), flat football (1.30, -1.75), owl on the sign (-3.62, 4.145, 3.50)

salesdesk     x +-1.350, z +-0.475, top y 0.775. Seller at -Z, customer at +Z. Kneehole x +-0.635. Top clear for x +-0.80. Phone about x 1.08,
              papers about x -1.08, both under y 0.93
clubchair     x +-0.451, z +-0.445, y 0 to 1.085, seat y 0.452, faces +Z. Feet at (+-0.385, 0.350) and (+-0.350, -0.365)
zonecup       upside down, rim on y 0, foot y 0.115, radius 0.051, hollow to y 0.104 with radius 0.0455 inside. Handle to +X, out to x 0.091
plipper       face up on y 0, 0.044 x 0.073 x 0.020. Red button centre (0, 0.0200, 0.0090) radius 0.0098. LED (0, 0.0191, -0.0170). Ring centre
              (0, 0.0062, -0.0500). Key tip z -0.1420
"""
from math import cos, sin, sqrt, pi, tau

SHELL, SHELL2, PETROL, PETROL2, SIGN = (0xE9EBE4, 'paint'), (0xD3D8D2, 'paint'), (0x17434E, 'paint'), (0x0F3039, 'paint'), (0x0B3A44, 'paint')
TURQ, TURQ2, SUN, SUN2, KING = (0x1FA39C, 'paint'), (0x167A76, 'paint'), (0xF2BF2E, 'paint'), (0xC9962A, 'paint'), (0x0C7FA3, 'paint')
ALLOY, ALLOY2, STEEL, INK, SOOT, RUST = (0xC3C9C8, 'metal'), (0x8E9797, 'metal'), (0x7C8586, 'metal'), (0x1B2226, 'trim'), (0x262C2E, 'matte'), (0x8A4B2C, 'matte')
CREAM, CREAM2, WOOD, WOOD2, WOOD3 = (0xECDFC1, 'matte'), (0xE2D3B1, 'matte'), (0xB58453, 'paint'), (0xA97747, 'paint'), (0x6E4629, 'paint')
CARPET, CARPET2, CARPET3, TILE, TILE2, STAIN = (0x6A5A4B, 'matte'), (0x61513F, 'matte'), (0x4F6468, 'matte'), (0xEAE5D6, 'matte'), (0xE0DACA, 'matte'), (0xC8AC78, 'matte')
WHITE, MUSTARD, MUSTARD2, RED, BRASS = (0xF3F1E8, 'paint'), (0xD9982B, 'matte'), (0xB87C1E, 'matte'), (0xC8261E, 'paint'), (0xC79C43, 'metal')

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


def cord(line, r, n, key, ends=(False, False)):
    """Pipe, cable or bar of n sides through a line of points. r is one radius, or one for each point."""
    radii, loops, m, e = r if isinstance(r, (tuple, list)) else [r]*len(line), [], len(line), None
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


def bar(p, q, w, h, key, up=UP):
    """Rectangular strut from p to q, w across and h deep, with its ends."""
    d = unit(sub(q, p))
    s = unit(cross(up if abs(dot(d, up)) < 0.95 else RIGHT, d))
    t = cross(d, s)
    loops = [[add(add(o, s, i*w/2), t, j*h/2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for o in (p, q)]
    return loft(loops, key, (True, True))


def turned(c, prof, n, key, ends=(False, False), axis=UP):
    """Revolved form. prof is (distance along axis, radius)."""
    s = unit(cross(axis, RIGHT if abs(axis[0]) < 0.9 else UP))
    t = cross(axis, s)
    return loft([[add(add(add(c, axis, y), s, r*cos(tau*(k + 0.5)/n)), t, r*sin(tau*(k + 0.5)/n)) for k in range(n)] for y, r in prof], key, ends)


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
# comfortzone: walls. A wall is a frame W(u, y, d): u along it, d out of the building from the footprint line
# ----------------------------------------------------------------------------
WALLS = {'front': (lambda u, y, d: (u, y, 3.25 + d), FRONT, 5.40, ((-1.35, 1.35, 0.0, 2.42), (2.00, 4.70, 0.95, 2.10), (-4.70, -2.00, 0.95, 2.10))),
         'back': (lambda u, y, d: (u, y, -3.25 - d), REAR, 5.40, ((-4.55, -3.15, 1.45, 2.15),)),
         'right': (lambda u, y, d: (5.40 + d, y, u), RIGHT, 3.25, ((-1.70, 1.30, 1.00, 2.10),)),
         'left': (lambda u, y, d: (-5.40 - d, y, u), LEFT, 3.25, ((-1.10, 1.70, 1.00, 2.10),))}


def spans(lo, hi, u, holes):
    """The parts of lo..hi left at u once the holes are taken out."""
    cut = sorted((y0, y1) for u0, u1, y0, y1 in holes if u0 < u < u1)
    out = []
    for y0, y1 in cut:
        if y0 > lo + 1e-6:
            out.append((lo, y0))
        lo = max(lo, y1)
    return out + ([(lo, hi)] if hi > lo + 1e-6 else [])


def fluted(name, lod):
    """The outside: pressed white sheet, crests 12 mm in from the footprint and troughs 34 mm in."""
    W, way, half, holes = WALLS[name]
    out, pitch = [], (0.225, 0.54, None)[lod]
    us = {-half, half} | {h[k] for h in holes for k in (0, 1)}
    depth = lambda u: -0.012
    if pitch:
        n = round(2*half/pitch)
        step = 2*half/n
        us |= {-half + step*(i + f) for i in range(n) for f in (0.0, 0.44, 0.56, 0.88)}

        def depth(u):
            f = ((u + half)/step) % 1.0
            f = 0.0 if f > 0.9999 else f
            return -0.012 if f <= 0.44 else -0.012 - 0.022*(f - 0.44)/0.12 if f < 0.56 else -0.034 if f <= 0.88 else -0.034 + 0.022*(f - 0.88)/0.12
    us = sorted(us)
    us = [u for i, u in enumerate(us) if i == 0 or u - us[i - 1] > 1e-5]
    for u, v in zip(us, us[1:]):
        for y0, y1 in spans(0.14, 3.02, (u + v)/2, holes):
            shade = SHELL2 if depth(u) < -0.02 and depth(v) < -0.02 else SHELL
            out += panel([W(u, y0, depth(u)), W(v, y0, depth(v)), W(v, y1, depth(v)), W(u, y1, depth(u))], way, shade)
    return out


def lined(name, lod):
    """The inside: cream board over a wood effect dado, and the reveals of the holes."""
    W, way, half, holes = WALLS[name]
    back, inner = tuple(-k for k in way), half - 0.13
    out, us = [], {-inner, inner} | {h[k] for h in holes for k in (0, 1)}
    if lod == 0:
        us |= {-inner + 2*inner*i/round(2*inner/1.2) for i in range(1, round(2*inner/1.2))}
    us = sorted(us)
    for i, (u, v) in enumerate(zip(us, us[1:])):
        if v - u < 1e-5:
            continue
        for lo, hi, key in ((0.0, 0.92, WOOD2 if i % 2 and lod == 0 else WOOD), (0.92, 2.93, CREAM)):
            for y0, y1 in spans(lo, hi, (u + v)/2, [(p, q, max(r, lo), min(s, hi)) for p, q, r, s in holes if s > lo and r < hi]):
                out += panel([W(u, y0, -0.13), W(v, y0, -0.13), W(v, y1, -0.13), W(u, y1, -0.13)], back, key)
    for u0, u1, y0, y1 in holes:
        if lod == 2 and y0 > 0:
            continue
        key, mid = PETROL if y0 == 0 else SHELL2, W((u0 + u1)/2, (y0 + y1)/2, -0.07)
        ring = [(u0, y0), (u1, y0), (u1, y1), (u0, y1)]
        for k in range(4):
            if y0 == 0 and k == 0:
                continue                                                                      # nothing across the way in
            (ua, ya), (ub, yb) = ring[k], ring[(k + 1) % 4]
            pts = [W(ua, ya, -0.012), W(ub, yb, -0.012), W(ub, yb, -0.13), W(ua, ya, -0.13)]
            out += panel(pts, sub(mid, middle(pts)), key)
    return out


def wbox(W, u0, u1, y0, y1, d0, d1, key):
    """Box in a wall's own frame."""
    loops = [[W(u, y, d) for u, y in ((u0, y0), (u1, y0), (u1, y1), (u0, y1))] for d in (d0, d1)]
    return loft(loops, key, (True, True))


BLINDS = {('front', 0): (0.34, 0.34, MUSTARD), ('front', 1): (0.52, 0.30, MUSTARD), ('right', 0): (0.22, 0.22, MUSTARD), ('left', 0): (0.60, 0.60, MUSTARD), ('back', 0): (0.40, 0.44, MUSTARD)}


def window(name, k, hole, lod):
    """Flush sliding window: alloy frame, two sashes, one track behind the other. The panes are the game's."""
    W, way, half, holes = WALLS[name]
    u0, u1, y0, y1 = hole
    out, w, m = [], 0.055, (u0 + u1)/2
    for p in ((u0, u1, y0, y0 + w), (u0, u1, y1 - w, y1), (u0, u0 + w, y0 + w, y1 - w), (u1 - w, u1, y0 + w, y1 - w)):
        out += wbox(W, *p, -0.004, -0.075, ALLOY) if lod == 0 else panel([W(p[0], p[2], -0.004), W(p[1], p[2], -0.004), W(p[1], p[3], -0.004), W(p[0], p[3], -0.004)], way, ALLOY)
    out += wbox(W, m - 0.024, m + 0.024, y0 + w, y1 - w, -0.020, -0.062, ALLOY2)
    if lod:
        return out
    out += wbox(W, u0 - 0.06, u1 + 0.06, y0 - 0.045, y0 - 0.004, 0.0, -0.030, TURQ)            # sill strip
    out += wbox(W, m - 0.010, m + 0.034, y0 + 0.42, y0 + 0.54, -0.006, -0.020, INK)            # finger pull
    da, db, key = BLINDS[(name, k)]
    a0, a1, top = u0 + 0.02, u1 - 0.02, y1 + 0.06
    out += cord([W(a0 - 0.03, top, -0.175), W(a1 + 0.03, top, -0.175)], 0.032, 7, MUSTARD2, (True, True))
    for s, u in ((-1, a0 - 0.035), (1, a1 + 0.035)):
        out += wbox(W, u - 0.008, u + 0.008, top - 0.045, top + 0.045, -0.128, -0.215, ALLOY2)
    for d, face in ((-0.172, way), (-0.176, tuple(-c for c in way))):                           # cloth, both sides, not always level
        out += panel([W(a0, top, d), W(a1, top, d), W(a1, top - db, d), W(a0, top - da, d)], face, key)
    out += bar(W(a0, top - da, -0.174), W(a1, top - db, -0.174), 0.014, 0.024, WHITE)
    out += cord([W(a1 + 0.02, top, -0.20), W(a1 + 0.02, top - 0.95, -0.20)], 0.004, 3, WHITE)
    return out


def trims(lod):
    """The 1989 refit: belt stripes, a diagonal flash on each flank, petrol sheet where the corners rusted through."""
    out = []
    for name, (W, way, half, holes) in WALLS.items():
        runs = ((-5.40, -1.35), (1.35, 5.40)) if name == 'front' else ((-half, half),)
        for u0, u1 in runs:
            for y0, y1, key in ((0.560, 0.700, TURQ), (0.735, 0.785, SUN)):
                out += panel([W(u0, y0, -0.003), W(u1, y0, -0.003), W(u1, y1, -0.003), W(u0, y1, -0.003)], way, key)
        if name in ('right', 'left'):
            for u, w, key in ((1.72, 0.26, TURQ), (2.04, 0.11, SUN), (2.21, 0.16, PETROL)):
                out += panel([W(u, 0.785, -0.004), W(u + w, 0.785, -0.004), W(u + w + 0.62, 3.0, -0.004), W(u + 0.62, 3.0, -0.004)], way, key)
        if lod == 2:
            continue
        for s, wide, lo, hi in {'front': ((-1, 0.44, 0.0, 3.02), (1, 0.44, 0.0, 1.86)), 'back': ((-1, 0.38, 0.0, 1.20), (1, 0.52, 0.0, 3.02)),
                                'right': ((1, 0.36, 0.0, 1.86), (-1, 0.40, 0.0, 3.02)), 'left': ((1, 0.40, 0.0, 3.02), (-1, 0.30, 0.0, 1.20))}[name]:
            e = s*half
            ends = sorted((e, e - s*wide))
            if lod:
                out += panel([W(ends[0], lo, 0.0), W(ends[1], lo, 0.0), W(ends[1], hi, 0.0), W(ends[0], hi, 0.0)], way, PETROL)
                continue
            out += wbox(W, ends[0], ends[1], lo, hi, 0.0, -0.012, PETROL)
            for i in range(int((hi - lo)/0.42)):                                                # pop rivets, about half of them straight
                u, y = e - s*(wide - 0.035 - 0.006*(i % 2)), lo + 0.16 + 0.42*i
                tip = W(u, y, 0.006)
                rim = [W(u + 0.014*cos(tau*k/4), y + 0.014*sin(tau*k/4), 0.0) for k in range(4)]
                out += [piece for k in range(4) for piece in panel([rim[k], rim[(k + 1) % 4], tip], way, ALLOY2)]
    return out


def base(lod):
    out = []
    for x, w in ((-3.375, 4.05), (3.375, 4.05)):
        out += block((x, 0.02, 3.215), (w, 0.26, 0.05), SOOT, 'kb')
    out += block((0, 0.02, -3.215), (10.80, 0.26, 0.05), SOOT, 'fb')
    for s in (-1, 1):
        out += block((s*5.365, 0.02, 0), (0.05, 0.26, 6.50), SOOT, ('r' if s < 0 else 'l') + 'b')
    nx, nz = ((8, 5), (4, 2), (1, 1))[lod]
    for i in range(nx):
        for k in range(nz):
            x0, x1, z0, z1 = (-5.27 + 10.54*i/nx, -5.27 + 10.54*(i + 1)/nx, -3.12 + 6.24*k/nz, -3.12 + 6.24*(k + 1)/nz)
            tone = CARPET3 if (i, k) == (5, 3) else CARPET2 if (i + k) % 2 else CARPET             # one tile came from somewhere else
            out += panel([(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1)], UP, tone)
    out += panel([(-1.35, 0, 3.12), (1.35, 0, 3.12), (1.35, 0, 3.25), (-1.35, 0, 3.25)], UP, ALLOY2)     # threshold strip, level
    nx, nz = ((9, 5), (3, 1), (1, 1))[lod]
    for i in range(nx):
        for k in range(nz):
            x0, x1, z0, z1 = (-5.27 + 10.54*i/nx, -5.27 + 10.54*(i + 1)/nx, -3.12 + 6.24*k/nz, -3.12 + 6.24*(k + 1)/nz)
            tone = STAIN if (i, k) == (6, 1) else TILE2 if (2*i + 3*k) % 5 == 0 else TILE         # above where the bucket goes
            out += panel([(x0, 2.93, z0), (x1, 2.93, z0), (x1, 2.93, z1), (x0, 2.93, z1)], DOWN, tone)
    return out


def top(lod):
    """Roof, porch with its zigzag, and the sign."""
    out = block((0, 3.055, 0.02), (11.02, 0.13, 6.80), PETROL, 't') + panel([(-5.51, 3.12, -3.38), (5.51, 3.12, -3.38), (5.51, 3.12, 3.42), (-5.51, 3.12, 3.42)], UP, STEEL)
    for i in range((10, 0, 0)[lod]):
        out += block((-4.95 + 1.10*i, 3.137, -0.10), (0.045, 0.034, 6.40), ALLOY2, 'b')
    out += block((0, 2.845, 3.515), (3.90, 0.35, 0.53), PETROL2, 'kb') + panel([(-1.95, 2.67, 3.25), (1.95, 2.67, 3.25), (1.95, 2.67, 3.78), (-1.95, 2.67, 3.78)], DOWN, WHITE)
    n = (10, 10, 5)[lod]
    for shift, thick, key, z in ((0.0, 0.066, SUN, 3.794), (-0.075, 0.034, TURQ, 3.790)):       # the zigzag. She drew it herself
        pts = [(-1.90 + 3.80*i/n, (2.950 if i % 2 else 2.790) + shift) for i in range(n + 1)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            out += panel([(x0, y0 - thick, z), (x1, y1 - thick, z), (x1, y1, z), (x0, y0, z)], FRONT, key)
            if lod == 0:
                out += panel([(x0, y0, z), (x1, y1, z), (x1, y1, 3.775), (x0, y0, 3.775)], UP, key) + panel([(x0, y0 - thick, z), (x1, y1 - thick, z), (x1, y1 - thick, 3.775), (x0, y0 - thick, 3.775)], DOWN, key)
    out += panel([(-4.51, 3.095, 3.53), (4.51, 3.095, 3.53), (4.51, 4.105, 3.53), (-4.51, 4.105, 3.53)], FRONT, SIGN)
    out += block((0, 3.60, 3.495), (9.02, 1.01, 0.07), PETROL2, 'f')
    if lod < 2:
        for y, key in ((4.125, TURQ), (3.075, SUN)):                                            # rim, wholly outside the field
            out += block((0, y, 3.510), (9.10, 0.040, 0.080), key)
        for s in (-1, 1):
            out += block((s*4.530, 3.60, 3.510), (0.040, 1.01, 0.080), TURQ, 'bt')
        for x in (-3.9, -1.95, 0.0, 1.95, 3.9) if lod == 0 else (-3.9, 3.9):
            out += bar((x, 3.98, 3.44), (x, 3.13, 2.66), 0.045, 0.045, ALLOY2) + bar((x, 3.12, 3.44), (x, 4.08, 3.44), 0.050, 0.030, ALLOY2)
    return out


def disc(c, r, n, way, key):
    """Flat round face."""
    s = unit(cross(way, UP if abs(way[1]) < 0.9 else RIGHT))
    t = cross(way, s)
    return panel([add(add(c, s, r*cos(tau*(k + 0.5)/n)), t, r*sin(tau*(k + 0.5)/n)) for k in range(n)], way, key)


def keyboard(lod):
    """Twenty eight hooks on the back wall. The top right one has a kingfisher label and nothing on it."""
    x0, y0, z = -1.35, 1.62, -3.090
    out = block((x0, y0, -3.105), (1.50, 0.98, 0.030), WOOD3, 'k') + panel([(x0 - 0.71, y0 - 0.45, z + 0.004), (x0 + 0.71, y0 - 0.45, z + 0.004), (x0 + 0.71, y0 + 0.45, z + 0.004), (x0 - 0.71, y0 + 0.45, z + 0.004)], FRONT, (0xD0A469, 'matte'))
    tags = (RED, TURQ, SUN, WHITE, PETROL, SUN, (0xD9622B, 'paint'), WHITE, TURQ)
    for j in range(4):
        for i in range(7):
            x, y, n = x0 + 0.195*(i - 3), y0 + 0.345 - 0.215*j, 7*j + i
            bare = (i, j) in ((6, 0), (1, 2), (4, 1), (5, 3), (0, 3))
            if lod:
                if not bare:
                    out += panel([(x - 0.026, y - 0.10, z + 0.020), (x + 0.026, y - 0.10, z + 0.020), (x + 0.026, y - 0.015, z + 0.020), (x - 0.026, y - 0.015, z + 0.020)], FRONT, tags[(4*n + j) % 9])
                continue
            out += cord([(x, y, z), (x, y - 0.006, z + 0.030), (x, y + 0.014, z + 0.040)], 0.0045, 3, BRASS)
            if (i, j) == (6, 0):
                out += block((x, y - 0.055, z + 0.006), (0.090, 0.046, 0.006), KING, 'k')
            if bare:
                continue
            lean = 0.010*((3*n) % 5 - 2)
            for (u0, v0), (u1, v1), key, d in (((-0.021, -0.078), (0.021, -0.012), tags[(4*n + j) % 9], 0.026), ((0.006, -0.142), (0.018, -0.070), BRASS, 0.016), ((-0.016, -0.150), (-0.006, -0.070), ALLOY2, 0.012)):
                loops = [[(x + u + lean*v/-0.10, y + v, z + d + e) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))] for e in (0.0, 0.008)]
                out += loft(loops, key, (False, True))
    return out


def staff_wall():
    """Salesperson of the month, six months running. The sixth is the mug."""
    out = []
    for n in range(6):
        x, y, z = 3.30 + 0.62*(n % 3), 1.98 - 0.62*(n//3), -3.120
        F = lambda u, v, d: (x + u, y + v, z + d)
        out += block((x, y, z + 0.012), (0.42, 0.50, 0.024), (WOOD3, BRASS)[n % 2], 'k')
        out += panel([F(-0.17, -0.21, 0.027), F(0.17, -0.21, 0.027), F(0.17, 0.21, 0.027), F(-0.17, 0.21, 0.027)], FRONT, ((0xBFD9D2, 'matte'), (0xE9D9B0, 'matte'), (0xC9D3DA, 'matte'))[n % 3])
        if n == 5:
            out += panel([F(-0.075, -0.13, 0.030), F(0.075, -0.13, 0.030), F(0.080, 0.07, 0.030), F(-0.080, 0.07, 0.030)], FRONT, SUN) + panel([F(-0.077, -0.03, 0.032), F(0.077, -0.03, 0.032), F(0.078, 0.01, 0.032), F(-0.078, 0.01, 0.032)], FRONT, PETROL)
            continue
        out += panel([F(-0.15, -0.21, 0.030), F(0.15, -0.21, 0.030), F(0.09, -0.06, 0.030), F(-0.09, -0.06, 0.030)], FRONT, MUSTARD) + panel([F(-0.06, -0.09, 0.032), F(0.06, -0.09, 0.032), F(0.045, -0.035, 0.032), F(-0.045, -0.035, 0.032)], FRONT, KING)
        t = 0.012*(n - 2)                                                                       # a slightly different tilt of the head each month
        out += panel([F(-0.048 + t, -0.03, 0.034), F(0.048 + t, -0.03, 0.034), F(0.062 + t, 0.05, 0.034), F(0.040 + t, 0.115, 0.034), F(-0.040 + t, 0.115, 0.034), F(-0.062 + t, 0.05, 0.034)], FRONT, (0x6A4030, 'matte'))
        out += panel([F(-0.064 + t, 0.060, 0.036), F(-0.040 + t, 0.085, 0.036), F(0.040 + t, 0.085, 0.036), F(0.064 + t, 0.060, 0.036), F(0.045 + t, 0.130, 0.036), F(-0.045 + t, 0.130, 0.036)], FRONT, (0xD5D3CC, 'matte'))
    return out


def sheepskin():
    """A dealer's coat on the hook by the way in, left over from the previous management."""
    x, z, HIDE, HIDE2, FLEECE = 1.675, 3.120, (0x9B6A3F, 'matte'), (0x855730, 'matte'), (0xEADFC6, 'matte')
    out = block((x, 1.845, z - 0.012), (0.46, 0.075, 0.024), WOOD3, 'f')
    for u in (-0.16, 0.0, 0.16):
        out += cord([(x + u, 1.850, z - 0.020), (x + u, 1.842, z - 0.070), (x + u, 1.870, z - 0.088)], 0.008, 4, BRASS, (False, True))
    rows = ((0.900, 0.215, 0.100), (0.985, 0.212, 0.098), (1.200, 0.198, 0.092), (1.450, 0.192, 0.086), (1.610, 0.205, 0.078), (1.700, 0.165, 0.066), (1.765, 0.070, 0.045))
    loops = [[(x + (rx + 0.006*(-1)**(k + i))*cos(tau*(k + 0.5)/10), y, z - 0.105 + rz*sin(tau*(k + 0.5)/10)) for k in range(10)] for i, (y, rx, rz) in enumerate(rows)]
    out += loft(loops, lambda i, k: FLEECE if i == 0 or (k in (7,) and i < 5) else HIDE2 if (i + k) % 4 == 0 else HIDE, (True, True))
    out += cord([(x - 0.115, 1.640, z - 0.185), (x - 0.095, 1.755, z - 0.130), (x, 1.800, z - 0.075), (x + 0.095, 1.755, z - 0.130), (x + 0.115, 1.640, z - 0.185)], (0.020, 0.036, 0.040, 0.036, 0.020), 6, FLEECE, (True, True))
    for s in (-1, 1):
        out += cord([(x + s*0.175, 1.655, z - 0.105), (x + s*0.232, 1.420, z - 0.120), (x + s*0.238, 1.130, z - 0.140), (x + s*0.236, 1.060, z - 0.142)], (0.052, 0.058, 0.054, 0.060), 7, HIDE, (False, True))
        out += cord([(x + s*0.236, 1.075, z - 0.142), (x + s*0.236, 1.030, z - 0.143)], 0.066, 7, FLEECE, (True, True))
    return out


def fixtures(lod):
    out = keyboard(lod)
    F, _, _, _ = WALLS['front']
    B, L, Rt = WALLS['back'][0], WALLS['left'][0], WALLS['right'][0]
    for s in (-1, 1):                                                                           # ceiling battens, unlit
        out += block((s*2.50, 2.890, 0.0), (1.55, 0.080, 0.150), WHITE, 'tb') + panel([(s*2.50 - 0.775, 2.850, -0.075), (s*2.50 + 0.775, 2.850, -0.075), (s*2.50 + 0.775, 2.850, 0.075), (s*2.50 - 0.775, 2.850, 0.075)], DOWN, (0xFBF3DA, 'paint'))
    out += block((0, 2.690, 2.985), (3.02, 0.380, 0.270), ALLOY, 'f')                          # night shutter, rolled up over the way in
    if lod:
        out += block((1.675, 1.30, 3.010), (0.44, 0.86, 0.200), (0x9B6A3F, 'matte'), 'f')
        return out
    out += staff_wall() + sheepskin()
    for s in (-1, 1):
        out += block((s*1.395, 1.250, 3.098), (0.060, 2.50, 0.044), ALLOY2, 'fb')
    out += block((0, 2.502, 2.900), (2.70, 0.030, 0.050), ALLOY2)
    # switches by the way in, trunking up to the ceiling and round to the lights
    out += wbox(F, -1.625, -1.505, 1.200, 1.290, -0.129, -0.142, WHITE)
    for u in (-1.592, -1.538):
        out += wbox(F, u - 0.016, u + 0.016, 1.218, 1.272, -0.141, -0.148, CREAM2)
    out += wbox(F, -1.576, -1.554, 1.290, 2.930, -0.129, -0.146, WHITE)
    out += cord([(-1.565, 2.916, 3.100), (-1.565, 2.916, 0.100), (-1.720, 2.916, 0.000)], 0.012, 4, WHITE) + cord([(-1.725, 2.916, 0.0), (1.725, 2.916, 0.0)], 0.012, 4, WHITE)
    # sockets on a run of trunking, fuse box, heater, clock, alarm, extinguisher
    out += wbox(B, -5.24, 5.24, 0.300, 0.345, -0.129, -0.152, WHITE)
    for u in (-3.60, -0.30, 3.10):
        out += wbox(B, u - 0.075, u + 0.075, 0.280, 0.366, -0.129, -0.160, CREAM2)
        for w in (-0.034, 0.034):
            out += wbox(B, u + w - 0.010, u + w + 0.010, 0.336, 0.350, -0.159, -0.164, RED if u > 0 else WHITE)
    out += wbox(L, -2.620, -2.200, 1.940, 2.260, -0.129, -0.220, (0xB9BDB6, 'paint')) + wbox(L, -2.560, -2.260, 2.060, 2.130, -0.219, -0.226, INK)
    out += [piece for k in range(6) for piece in wbox(L, -2.545 + 0.046*k, -2.519 + 0.046*k, 2.078, 2.112 if k != 4 else 2.092, -0.225, -0.232, WHITE if k != 4 else RED)]
    out += wbox(L, -2.421, -2.399, 2.260, 2.930, -0.129, -0.148, WHITE)
    out += wbox(L, -0.360, 0.960, 0.180, 0.620, -0.140, -0.200, WHITE)
    for k in range(9):
        out += wbox(L, -0.270 + 0.130*k, -0.170 + 0.130*k, 0.592, 0.608, -0.199, -0.203, INK)
    out += turned((0.300, 2.420, -3.120), ((0.0, 0.180), (0.044, 0.180), (0.050, 0.156)), 16, PETROL, axis=FRONT) + disc((0.300, 2.420, -3.074), 0.160, 16, FRONT, WHITE)
    for ang, ln, w in ((2.967, 0.085, 0.011), (4.189, 0.125, 0.007)):                           # stopped at twenty to six. Nobody has asked
        d, s = (sin(ang), cos(ang), 0.0), (cos(ang), -sin(ang), 0.0)
        c = (0.300, 2.420, -3.068)
        out += panel([add(add(c, d, -0.02), s, -w/2), add(add(c, d, -0.02), s, w/2), add(add(c, d, ln), s, w/3), add(add(c, d, ln), s, -w/3)], FRONT, INK)
    out += turned((0.0, 2.930, -1.20), ((0.0, 0.070), (0.026, 0.066), (0.040, 0.040)), 10, WHITE, (False, True), DOWN)
    c = (5.180, 0.560, 2.560)
    out += turned(c, ((0.0, 0.074), (0.02, 0.082), (0.400, 0.082), (0.455, 0.050), (0.480, 0.024), (0.520, 0.024)), 10, RED, (True, True)) + turned(c, ((0.250, 0.0835), (0.330, 0.0835)), 10, CREAM)
    out += block(add(c, (0, 0.535, 0)), (0.030, 0.030, 0.110), INK) + cord([add(c, (-0.02, 0.50, 0.02)), add(c, (-0.105, 0.40, 0.05)), add(c, (-0.090, 0.18, 0.05))], 0.012, 5, INK, (False, True))
    return out


def owl(c, n):
    """Plastic, for the pigeons. The pigeons sit on it."""
    BROWN, PALE = (0x8A6742, 'paint'), (0xD9C59A, 'paint')
    out = turned(c, ((0.0, 0.070), (0.05, 0.098), (0.17, 0.104), (0.26, 0.080), (0.31, 0.086), (0.38, 0.078), (0.425, 0.036)) if n > 5 else ((0.0, 0.080), (0.17, 0.104), (0.425, 0.050)), n, lambda i, k: PALE if n > 5 and 1 <= i <= 2 and k in (n//2 - 2, n//2 - 1, n//2) else BROWN, (False, True))
    for s in (-1, 1):
        out += loft([[add(c, p) for p in ((s*0.030, 0.400, -0.030), (s*0.078, 0.385, -0.030), (s*0.060, 0.390, 0.040))], [add(c, (s*(0.074 + 0.002*k), 0.478, 0.002*k)) for k in range(3)]], BROWN)
        if n > 5:
            out += disc(add(c, (s*0.034, 0.345, 0.0860)), 0.027, 8, unit((s*0.25, 0, 1)), SUN) + disc(add(c, (s*0.035, 0.345, 0.0885)), 0.013, 6, unit((s*0.25, 0, 1)), INK)
    if n > 5:
        out += panel([add(c, (-0.012, 0.330, 0.084)), add(c, (0.012, 0.330, 0.084)), add(c, (0, 0.296, 0.104))], FRONT, INK)
    return out


def rooftop(lod):
    """Air conditioner, flue, aerial, dish, the owl, somebody's traffic cone and a football."""
    y = 3.120
    out = block((-3.70, y + 0.350, -1.10), (0.96, 0.62, 0.46), SHELL2, 'b') + (block((-3.70, y + 0.02, -1.10), (0.80, 0.06, 0.40), INK, 'b') if lod < 2 else [])
    if lod == 2:
        return out
    n = 12 if lod == 0 else 6
    out += owl((-3.62, 4.145, 3.500), 10 if lod == 0 else 5)
    out += turned((3.55, y, -2.20), ((0.0, 0.085), (0.74, 0.085)), n//2 + 2, ALLOY2) + turned((3.55, y + 0.80, -2.20), ((0.0, 0.150), (0.10, 0.030)), n//2 + 2, STEEL, (True, True))
    out += cord([(4.72, y - 0.02, -2.72), (4.72, y + 1.92, -2.72)], 0.020, 5 if lod == 0 else 3, ALLOY2, (False, True))
    out += turned((4.25, y, 1.60), ((0.03, 0.150), (0.60, 0.028)), n, (0xE4572B, 'paint'), (False, True)) + block((4.25, y + 0.017, 1.60), (0.40, 0.034, 0.40), INK, 'b')
    face = unit((0.47, 0.42, 0.78))                                                            # everybody's dish points the same way
    out += turned((-4.95, y + 0.62, 2.10), ((0.0, 0.330), (-0.075, 0.180), (-0.095, 0.02)), n, ALLOY, (False, False), face)
    if lod:
        return out + disc((-4.95, y + 0.62, 2.10), 0.330, n, face, ALLOY)
    out += [([p for p in pts[::-1]], key) for pts, key in turned((-4.95, y + 0.62, 2.10), ((0.0, 0.322), (-0.067, 0.176), (-0.086, 0.02)), n, SHELL2, (False, True), face)]
    c = (-4.95, y + 0.62, 2.10)
    out += bar((-4.95, y, 1.98), add(c, face, -0.09), 0.045, 0.045, ALLOY2) + cord([add(c, (0, -0.30, 0.03)), add(add(c, face, 0.30), (0, -0.10, 0))], 0.012, 4, ALLOY2) + block(add(add(c, face, 0.31), (0, -0.08, 0)), (0.05, 0.07, 0.05), INK)
    out += turned((4.25, y, 1.60), ((0.235, 0.1100), (0.385, 0.0780)), 12, WHITE)               # cone stripe, its paint is the only thing holding it on
    # aerial: boom, ten rods, a cable down to the back wall
    boom = lambda t: add((4.72, y + 1.78, -2.72), unit((-0.62, 0.03, -0.78)), t)
    out += bar(boom(-0.30), boom(0.92), 0.022, 0.022, ALLOY2)
    s = unit(cross(UP, unit((-0.62, 0.03, -0.78))))
    for k in range(8):
        r = 0.30 - 0.018*k if k else 0.36
        out += cord([add(boom(-0.24 + 0.155*k), s, -r), add(boom(-0.24 + 0.155*k), s, r)], 0.0075, 3, ALLOY, (True, True))
    out += cord([(4.745, y + 1.70, -2.72), (4.760, y + 0.60, -2.74), (4.700, y + 0.03, -2.95), (4.700, y - 0.02, -3.395), (4.700, 2.45, -3.262)], 0.010, 4, INK)
    # condenser: fan guard, louvres, pipes
    out += turned((-3.92, y + 0.350, -0.870), ((0.0, 0.235), (0.018, 0.225), (0.026, 0.190)), 14, ALLOY2, axis=FRONT) + disc((-3.92, y + 0.350, -0.850), 0.196, 14, FRONT, INK)
    for k in range(6):
        t = tau*k/6 + 0.2
        out += bar((-3.92, y + 0.350, -0.842), (-3.92 + 0.205*cos(t), y + 0.350 + 0.205*sin(t), -0.842), 0.010, 0.010, ALLOY2)
    for k in range(5):
        out += block((-3.47, y + 0.17 + 0.09*k, -0.865), (0.34, 0.022, 0.020), ALLOY2, 'k')
    out += cord([(-3.21, y + 0.22, -1.10), (-2.90, y + 0.10, -1.10), (-2.90, y + 0.03, -1.40), (-2.90, y + 0.03, -3.30)], 0.024, 6, WHITE)
    rows = ((0.0, 0.060), (0.035, 0.112), (0.085, 0.108), (0.120, 0.060))
    out += turned((1.30, y, -1.75), rows, 10, lambda i, k: WHITE if (i + k) % 3 else INK, (False, True))       # football, gone soft in 2003
    return out


def comfortzone(a, lod):
    a.asset('comfortzone', lod)
    out = base(lod) + top(lod) + trims(lod) + rooftop(lod) + (fixtures(lod) if lod < 2 else [])
    for name, (W, way, half, holes) in WALLS.items():
        out += fluted(name, lod) + lined(name, lod)
        for k, hole in enumerate(h for h in holes if h[2] > 0):
            out += window(name, k, hole, lod) if lod < 2 else []
    send(a, out)


# ----------------------------------------------------------------------------
# salesdesk. Comfort sits at -Z, the customer stands at +Z
# ----------------------------------------------------------------------------
ASH, ASH2, EDGE, PAPER, PAPER2, PHONE, PHONE2 = (0xC79A62, 'paint'), (0xB98A52, 'paint'), (0x17434E, 'paint'), (0xF3EFE2, 'matte'), (0xE6DFC9, 'matte'), (0xE2D9C2, 'paint'), (0xC9BFA6, 'paint')


def slab_top(x0, x1, z0, z1, y0, y1, cut, bev, key, edge):
    """Board with cut corners and a softened upper edge. Its top is dead flat at y1."""
    ring = lambda k, y: [(x, y, z) for x, z in ((x1 - k, z0 + cut), (x1 - k, z1 - cut), (x1 - cut, z1 - k), (x0 + cut, z1 - k), (x0 + k, z1 - cut), (x0 + k, z0 + cut), (x0 + cut, z0 + k), (x1 - cut, z0 + k))]
    return loft([ring(0.0, y0), ring(0.0, y1 - bev), ring(bev, y1)], edge, (True, False)) + panel(ring(bev, y1), UP, key)


def salesdesk(a, lod):
    a.asset('salesdesk', lod)
    out = slab_top(-1.35, 1.35, -0.475, 0.475, 0.725, 0.775, 0.045, 0.008, ASH, EDGE)
    for s in (-1, 1):                                                                           # pedestals, kneehole x +-0.62
        out += block((s*0.955, 0.385, 0.010), (0.640, 0.690, 0.840), ASH2, 't' + ('b' if lod else ''))
        out += block((s*0.955, 0.022, 0.010), (0.600, 0.044, 0.800), INK, 'tb')
        for k, (y, h) in enumerate(((0.600, 0.150), (0.430, 0.150), (0.205, 0.260))):           # drawers face the person in the chair
            out += block((s*0.955, y, -0.418), (0.580, h, 0.024), ASH, 'f') if lod == 0 else (panel([(s*0.955 - 0.29, y - h/2, -0.414), (s*0.955 + 0.29, y - h/2, -0.414), (s*0.955 + 0.29, y + h/2, -0.414), (s*0.955 - 0.29, y + h/2, -0.414)], REAR, ASH) if k == 2 else [])
            if lod == 0:
                out += cord([(s*0.955 - 0.070, y + 0.02, -0.428), (s*0.955 - 0.058, y + 0.02, -0.450), (s*0.955 + 0.058, y + 0.02, -0.450), (s*0.955 + 0.070, y + 0.02, -0.428)], 0.006, 5, BRASS)
    out += block((0, 0.420, 0.415), (1.270, 0.620, 0.030), ASH2, 'lr')                          # modesty panel to the customer
    for y0, y1, key in ((0.520, 0.590, TURQ), (0.485, 0.507, SUN)):
        out += panel([(-1.275, y0, 0.436), (1.275, y0, 0.436), (1.275, y1, 0.436), (-1.275, y1, 0.436)], FRONT, key)
    # phone at the customer's left hand, papers at the other. Nothing on top inside x +-0.80
    c = (1.075, 0.775, -0.060)
    P = lambda u, y, v: (c[0] + 0.97*u + 0.24*v, c[1] + y, c[2] - 0.24*u + 0.97*v)
    body = [[P(u, y, v) for u, v in ((-w, -d), (w, -d), (w, d), (-w, d))] for y, w, d in ((0.0, 0.092, 0.115), (0.030, 0.092, 0.115), (0.052, 0.080, 0.098))]
    out += loft(body, lambda i, k: PHONE2 if i == 0 else PHONE, (False, True))
    if lod:
        out += loft([[P(u, y, -0.075 + v) for y, v in ((0.055, -0.024), (0.055, 0.024), (0.098, 0.018), (0.098, -0.018))] for u in (-0.108, 0.108)], PHONE, (True, True))
        out += block((-1.075, 0.782, -0.080), (0.300, 0.014, 0.400), PAPER, 'b') + block((-1.080, 0.795, 0.200), (0.220, 0.012, 0.160), KING, 'b')
        send(a, out)
        return
    path = [(-0.105, 0.066), (-0.085, 0.088), (-0.040, 0.096), (0.040, 0.096), (0.085, 0.088), (0.105, 0.066)]
    out += loft([[P(u, y + dy, -0.072 + v) for dy, v in ((-r, -0.022), (-r, 0.022), (0.6*r, 0.016), (0.6*r, -0.016))] for (u, y), r in zip(path, (0.014, 0.020, 0.012, 0.012, 0.020, 0.014))], PHONE, (True, True))
    for i in range(3):
        for k in range(4):
            u, v = -0.034 + 0.034*i, -0.012 + 0.030*k
            out += loft([[P(u + e*i_, y, v + e*k_) for i_, k_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, e in ((0.0515, 0.0115), (0.0580, 0.0095))], WHITE if (i, k) != (2, 3) else RED, (False, True))
    curl = [P(-0.100, 0.052, -0.070)] + [P(-0.125 - 0.012*(k % 2) - 0.004*k, 0.012 + 0.012*((k + 1) % 2), -0.060 + 0.018*k) for k in range(9)] + [P(-0.092, 0.016, 0.100)]
    out += cord(curl, 0.0045, 4, PHONE2)
    out += cord([P(0.030, 0.012, -0.112), P(0.040, 0.005, -0.170), (1.140, 0.780, -0.330), (1.150, 0.770, -0.366)], 0.004, 4, PHONE2)
    out += turned((1.150, 0.775, -0.366), ((0.0, 0.026), (0.004, 0.022), (0.0045, 0.012)), 10, INK)      # and down through the grommet

    def sheet(x, y, z, w, d, turn, key, lines=0, curl_=0.0):
        """One loose sheet, a corner lifting if curl_ says so, with a few ruled marks."""
        Q = lambda u, v, h=0.0: (x + u*cos(turn) + v*sin(turn), y + h, z - u*sin(turn) + v*cos(turn))
        pts = [Q(-w/2, -d/2), Q(w/2, -d/2), Q(w/2, d/2, curl_), Q(-w/2, d/2)]
        got = panel(pts, UP, key) + panel([Q(-w/2, -d/2, -0.0016), Q(w/2, -d/2, -0.0016), Q(w/2, d/2, -0.0016), Q(-w/2, d/2, -0.0016)], DOWN, PAPER2)
        for k in range(lines):
            v = -d*0.34 + 0.030*k
            got += panel([Q(-w*0.36, v, 0.0016), Q(w*(0.34 - 0.16*(k % 3 == 2)), v, 0.0016), Q(w*(0.34 - 0.16*(k % 3 == 2)), v + 0.006, 0.0016), Q(-w*0.36, v + 0.006, 0.0016)], UP, SOOT)
        return got
    for x, z, h, w, turn, key in ((-1.080, -0.130, 0.022, 0.0, 0.10, PAPER), (-1.095, -0.150, 0.014, 0.0, -0.12, PAPER2)):      # two stacks nobody has filed
        y = 0.775 if key is PAPER else 0.797
        Q = lambda u, yy, v: (x + u*cos(turn) + v*sin(turn), yy, z - u*sin(turn) + v*cos(turn))
        out += loft([[Q(u, yy, v) for u, v in ((-0.105, -0.148), (0.105, -0.148), (0.105, 0.148), (-0.105, 0.148))] for yy in (y, y + h)], key, (False, True))
    out += sheet(-1.090, 0.8135, -0.140, 0.210, 0.297, 0.22, PAPER, 7) + sheet(-1.020, 0.7785, 0.175, 0.210, 0.297, -0.45, PAPER2, 5, 0.012) + sheet(-1.150, 0.7830, 0.260, 0.210, 0.260, 0.30, (0xF5E08A, 'matte'), 4)
    out += loft([[(-1.055 + u*0.966 + v*0.259, yy, 0.235 - u*0.259 + v*0.966) for u, v in ((-0.080, -0.110), (0.080, -0.110), (0.080, 0.110), (-0.080, 0.110))] for yy in (0.7950, 0.8120)], KING, (True, True))      # the only ledger, kingfisher cloth
    out += cord([(-0.905, 0.7815, -0.230), (-0.985, 0.7815, -0.105), (-0.992, 0.7815, -0.094)], (0.0045, 0.0045, 0.0010), 6, SUN, (True, False))
    out += turned((-1.255, 0.775, -0.340), ((0.0, 0.040), (0.095, 0.043)), 10, PETROL, (False, False)) + turned((-1.255, 0.775, -0.340), ((0.080, 0.040), (0.081, 0.010)), 10, INK, (False, True))      # pen pot
    for k, (dx, dz, key) in enumerate(((0.012, 0.010, RED), (-0.016, 0.004, SUN), (0.002, -0.018, KING))):
        out += cord([(-1.255 + 0.6*dx, 0.790, -0.340 + 0.6*dz), (-1.255 + 2.6*dx, 0.925 - 0.012*k, -0.340 + 2.6*dz)], 0.0042, 5, key, (False, True))
    out += turned((1.230, 0.775, 0.300), ((0.0, 0.062), (0.022, 0.066)), 10, (0x9B5A2C, 'paint')) + disc((1.230, 0.785, 0.300), 0.060, 10, UP, SOOT)      # ashtray, mints in it now
    for dx, dz, key in ((0.020, 0.010, WHITE), (-0.018, 0.016, WHITE), (0.002, -0.022, TURQ)):
        out += turned((1.230 + dx, 0.785, 0.300 + dz), ((0.0, 0.013), (0.010, 0.010)), 6, key, (False, True))
    send(a, out)


# ----------------------------------------------------------------------------
# zonecup. Upside down: rim on the table, foot in the air, handle to +X
# ----------------------------------------------------------------------------
MUG, MUG2, BLACK = (0xF2DE8E, 'paint'), (0xD9C26C, 'paint'), (0x17191B, 'paint')


def zonecup(a, lod):
    a.asset('zonecup', lod)
    n, stripe = (18, 8)[lod], (2, 1)[lod]
    outer = [(0.0, 0.0490), (0.0025, 0.0510), (0.0310, 0.0510), (0.0570, 0.0510), (0.0980, 0.0505), (0.1070, 0.0460), (0.1150, 0.0385)]
    ring = lambda y, r: [(r*cos(tau*(k + 0.5)/n), y, r*sin(tau*(k + 0.5)/n)) for k in range(n)]
    out = loft([ring(*p) for p in (outer if lod == 0 else [outer[k] for k in (0, 2, 3, 6)])], lambda i, k: PETROL if i == stripe else MUG, (False, lod == 1))
    if lod == 0:                                                                                # foot ring and the unglazed dish inside it
        for (y0, r0), (y1, r1), key in (((0.1150, 0.0385), (0.1150, 0.0345), MUG2), ((0.1150, 0.0345), (0.1115, 0.0330), MUG2)):
            for k in range(n):
                p, q = ring(y0, r0), ring(y1, r1)
                out += panel([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], UP, key)
        out += panel(ring(0.1115, 0.0330), UP, MUG2)
    inner = [(0.0, 0.0465), (0.0900, 0.0455), (0.1040, 0.0380)] if lod == 0 else [(0.0, 0.0465), (0.1000, 0.0430)]
    for (y0, r0), (y1, r1) in zip([(0.0, 0.0490)] + inner, inner):                              # lip, then the inside you see when it is lifted
        p, q = ring(y0, r0), ring(y1, r1)
        for k in range(n):
            m = middle([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]])
            out += panel([p[k], p[(k + 1) % n], q[(k + 1) % n], q[k]], DOWN if y0 == y1 else (-m[0], -0.02, -m[2]), MUG if y0 == y1 else MUG2)
    out += panel(ring(*inner[-1]), DOWN, MUG2)
    line = [(0.0485, 0.0235, 0), (0.0660, 0.0215, 0), (0.0800, 0.0320, 0), (0.0845, 0.0530, 0), (0.0790, 0.0745, 0), (0.0640, 0.0860, 0), (0.0480, 0.0850, 0)]
    if lod:
        line = [line[k] for k in (0, 2, 4, 6)]
    out += cord(line, [0.0078, 0.0068, 0.0066, 0.0066, 0.0068, 0.0072, 0.0082][:len(line)], (6, 4)[lod], BLACK)
    send(a, out)


# ----------------------------------------------------------------------------
# clubchair. Faces +Z
# ----------------------------------------------------------------------------
BURNT, BURNT2, BURNT3, PIPE, FOOT = (0xB9531F, 'matte'), (0x9E4318, 'matte'), (0xCD6C33, 'matte'), (0x74300F, 'matte'), (0x4A2C1A, 'paint')


def plump(x0, x1, z0, z1, r, y, inset=0.0):
    """One level of a cushion: a rectangle with rounded corners, twelve points."""
    out = []
    for cx, cz, t0 in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 1), (x0 + r, z0 + r, 2), (x1 - r, z0 + r, 3)):
        out += [(cx + (r - inset)*cos(pi/2*(t0 + f)), y, cz + (r - inset)*sin(pi/2*(t0 + f))) for f in (0.0, 0.5, 1.0)]
    return out


def clubchair(a, lod):
    a.asset('clubchair', lod)
    if lod == 2:
        out = block((0, 0.290, 0.095), (0.580, 0.324, 0.640), BURNT3, 'blrk') + block((0, 0.600, -0.330), (0.760, 0.940, 0.200), BURNT, 'b')
        for s in (-1, 1):
            out += block((s*0.370, 0.385, 0.020), (0.162, 0.510, 0.770), BURNT2, 'k')
        out += panel([(-0.451, 0.130, -0.430), (0.451, 0.130, -0.430), (0.451, 0.130, 0.405), (-0.451, 0.130, 0.405)], DOWN, INK)
        for x, z in ((-0.38, 0.35), (0.38, 0.35), (-0.36, -0.36), (0.36, -0.36)):
            out += block((x, 0.065, z), (0.05, 0.130, 0.05), FOOT, 'tbk' if z > 0 else 'tbf')
        send(a, out)
        return
    near = lod == 0
    # the back: a tall soft slab leaning away, narrowing at the shoulders
    rows = ((0.290, 0.360, -0.140, -0.405), (0.560, 0.374, -0.175, -0.424), (0.840, 0.384, -0.212, -0.440), (0.985, 0.374, -0.238, -0.445), (1.050, 0.346, -0.266, -0.436), (1.085, 0.296, -0.306, -0.412))
    rows = rows if near else (rows[0], rows[2], rows[4], rows[5])
    out = loft([plump(-w, w, zb, zf, min(0.080, (zf - zb)*0.42), y) for y, w, zf, zb in rows], lambda i, k: BURNT2 if k in (7, 8) else BURNT, (True, True))
    front = lambda y: rows_at(rows, y)
    n = 8 if near else 4
    if near:                                                                                    # deep buttoning, folds running between the buttons
        grid = []
        for j in range(n + 1):
            y = 0.470 + 0.530*j/n
            line = []
            for i in range(n + 1):
                edge = i in (0, n) or j in (0, n)
                button = not edge and (i + j) % 2 == 0
                line.append((-0.300 + 0.600*i/n, y, front(y) + (0.004 if edge else 0.012 if button else 0.052)))
            grid.append(line)
        for p, q in zip(grid, grid[1:]):
            for i in range(n):
                out += panel([p[i], p[i + 1], q[i + 1], q[i]], FRONT, BURNT3 if q[i][1] > 0.80 and i % 3 == 1 else BURNT)
        for j in range(1, n):
            for i in range(1, n):
                if (i + j) % 2 == 0:
                    x, y, z = grid[j][i]
                    rim = [(x + 0.013*cos(tau*k/6), y + 0.013*sin(tau*k/6), z + 0.004) for k in range(6)]
                    out += [piece for k in range(6) for piece in panel([rim[k], rim[(k + 1) % 6], (x, y, z + 0.013)], FRONT, PIPE)]
    else:
        out += panel([(-0.300, 0.470, front(0.47) + 0.030), (0.300, 0.470, front(0.47) + 0.030), (0.300, 1.000, front(1.0) + 0.026), (-0.300, 1.000, front(1.0) + 0.026)], FRONT, BURNT3)
    # wings, arms, seat
    prof = ((0.300, 0.130), (0.441, 0.130), (0.451, 0.300), (0.451, 0.555), (0.434, 0.616), (0.386, 0.646), (0.326, 0.632), (0.294, 0.586), (0.290, 0.300))
    prof = prof if near else tuple(prof[k] for k in (0, 1, 3, 5, 7))
    mx, my = 0.370, 0.390
    for s in (-1, 1):
        levels = ((-0.400, 0.020), (-0.360, 0.0), (0.372, 0.0), (0.398, 0.010), (0.408, 0.030)) if near else ((-0.390, 0.0), (0.400, 0.0))
        out += loft([[(s*(x - (0.0 if x > 0.44 and z < 0.37 and z > -0.38 else inset*(1 if x > mx else -1))), max(0.130, y - inset*(1 if y > my else 0)), z) for x, y in prof] for z, inset in levels], lambda i, k: BURNT3 if near and k in (4, 5) and i == 1 else BURNT, (True, True))
        wing = ((0.600, 0.300, 0.425, -0.170), (0.780, 0.318, 0.430, -0.120), (0.930, 0.322, 0.420, -0.150), (1.020, 0.316, 0.388, -0.240))
        wing = wing if near else (wing[0], wing[1], wing[3])
        out += loft([[(s*x, y, z) for x, z in ((x0, -0.400), (x1, -0.405), (x1 + 0.004, 0.5*(zf - 0.40)), (x1 - 0.022, zf), (x0 + 0.018, zf + 0.006), (x0, 0.5*(zf - 0.40)))] for y, x0, x1, zf in wing], lambda i, k: BURNT2 if k == 1 else BURNT, (True, True))
        if near:
            out += cord([(s*(x + (-0.0070 if x > mx else -0.004)), y + (0.004 if y > my else 0), 0.402) for x, y in prof[1:] + prof[:1]], 0.0070, 5, PIPE, (True, True))
            out += cord([(s*0.420, 0.610, -0.166), (s*0.426, 0.780, -0.116), (s*0.414, 0.930, -0.146), (s*0.380, 1.022, -0.238)], 0.0070, 5, PIPE, (True, True))
    out += block((0, 0.215, 0.360), (0.600, 0.170, 0.060), BURNT2, 'klr') + panel([(-0.440, 0.131, -0.400), (0.440, 0.131, -0.400), (0.440, 0.131, 0.390), (-0.440, 0.131, 0.390)], DOWN, INK)
    seat = ((0.296, 0.014), (0.318, 0.0), (0.380, -0.006), (0.428, 0.004), (0.446, 0.030), (0.452, 0.066)) if near else ((0.296, 0.0), (0.425, 0.0), (0.452, 0.050))
    lay = lambda y, i: plump(-0.286, 0.286, -0.200, 0.4335, 0.075, y, i)
    out += loft([lay(y, i) for y, i in seat], lambda i, k: BURNT3 if i >= len(seat) - 2 else BURNT, (True, False)) + panel(lay(*seat[-1]), UP, BURNT3)
    if near:
        for y, i in ((0.320, -0.004), (0.426, -0.001)):
            ring = lay(y, i)
            out += cord(ring + ring[:1], 0.0075, 5, PIPE)
        out += cord([(-0.300, 1.060, -0.283), (-0.150, 1.077, -0.300), (0.150, 1.077, -0.300), (0.300, 1.060, -0.283)], 0.0070, 5, PIPE, (True, True))
    for x, z in ((-0.385, 0.350), (0.385, 0.350), (-0.350, -0.365), (0.350, -0.365)):
        out += turned((x, 0.0, z), ((0.0, 0.020), (0.012, 0.025), (0.070, 0.026), (0.105, 0.036), (0.132, 0.038)), 10, FOOT, (True, False)) if near else block((x, 0.065, z), (0.056, 0.130, 0.056), FOOT, 't')
    send(a, out)


def rows_at(rows, y):
    """Front face of the chair back at height y."""
    for (y0, _, z0, _), (y1, _, z1, _) in zip(rows, rows[1:]):
        if y <= y1:
            return z0 + (z1 - z0)*(y - y0)/(y1 - y0)
    return rows[-1][2]


# ----------------------------------------------------------------------------
# plipper. Lies face up, key pointing to -Z
# ----------------------------------------------------------------------------
TEAL, TEAL2, KEY, KEY2 = (0x14807F, 'paint'), (0x0C5557, 'paint'), (0xC79C43, 'metal'), (0xA57E30, 'metal')


def plipper(a, lod):
    a.asset('plipper', lod)
    n, near = (14, 6)[lod], lod == 0

    def oval(y, inset):
        out = []
        for k in range(n):
            t = tau*(k + 0.5)/n
            c, s = cos(t), sin(t)
            out.append(((0.0220 - inset)*(abs(c)**0.80)*(1 if c > 0 else -1), y, (0.0365 - inset)*(abs(s)**0.80)*(1 if s > 0 else -1)))
        return out
    levels = ((0.0, 0.0040), (0.0030, 0.0004), (0.0082, 0.0), (0.0096, 0.0), (0.0140, 0.0012), (0.0170, 0.0052)) if near else ((0.0, 0.0020), (0.0100, 0.0), (0.0170, 0.0045))
    out = loft([oval(*p) for p in levels], lambda i, k: INK if near and i == 2 else TEAL2 if i < 2 and near else TEAL, (near, False)) + panel(oval(*levels[-1]), UP, TEAL)
    if near:
        out += turned((0, 0.0168, 0.0090), ((0.0, 0.0128), (0.0010, 0.0112)), 12, TEAL2, (False, True)) + turned((0, 0.0172, 0.0090), ((0.0, 0.0098), (0.0020, 0.0094), (0.0028, 0.0072)), 12, RED, (False, True))
        out += turned((0, 0.0168, -0.0170), ((0.0, 0.0040), (0.0008, 0.0034)), 6, INK, (False, True)) + turned((0, 0.0172, -0.0170), ((0.0, 0.0022), (0.0012, 0.0018), (0.0019, 0.0008)), 6, (0xE8463A, 'paint'), (False, True))
        for z in (0.0250, 0.0278):
            out += block((0, 0.0170, z), (0.0150, 0.0012, 0.0011), TEAL2, 'b')
        out += block((0, 0.0072, -0.0382), (0.0100, 0.0066, 0.0070), TEAL2, 'f')                 # lug
    else:
        out += turned((0, 0.0165, 0.0090), ((0.0, 0.0100), (0.0035, 0.0085)), 5, RED, (False, True)) + panel([(-0.0022, 0.0178, -0.0192), (0.0022, 0.0178, -0.0192), (0.0022, 0.0178, -0.0148), (-0.0022, 0.0178, -0.0148)], UP, (0xE8463A, 'paint'))
    m = (10, 4)[lod]
    hoop = [(0.0125*sin(tau*k/m), 0.0062 + 0.0036*cos(tau*k/m), -0.0500 + 0.0125*cos(tau*k/m)) for k in range(m + 1)]
    out += cord(hoop, 0.0011, 3, (0xB9C1C2, 'metal'))
    # key: pierced bow, shoulder, long blade with five cuts
    b, zc, y0, y1 = (10, 6)[lod], -0.0690, 0.0006, 0.0032
    rim = [(0.0118*cos(tau*k/b), 0.0118*sin(tau*k/b)) for k in range(b)]
    hole = [(0.0036*cos(tau*k/b), 0.0052 + 0.0036*sin(tau*k/b)) for k in range(b)]
    for k in range(b):
        (xa, za), (xb, zb), (ha, ia), (hb, ib) = rim[k], rim[(k + 1) % b], hole[k], hole[(k + 1) % b]
        out += panel([(xa, y1, zc + za), (xb, y1, zc + zb), (hb, y1, zc + ib), (ha, y1, zc + ia)], UP, KEY) + panel([(xa, y0, zc + za), (xb, y0, zc + zb), (xb, y1, zc + zb), (xa, y1, zc + za)], (xa + xb, 0, za + zb), KEY2)
        if near:                                                                                # inside the hole, and the underside
            out += panel([(ha, y0, zc + ia), (hb, y0, zc + ib), (hb, y1, zc + ib), (ha, y1, zc + ia)], (-(ha + hb), 0, 0.0104 - ia - ib), KEY2)
            out += panel([(xa, y0, zc + za), (xb, y0, zc + zb), (hb, y0, zc + ib), (ha, y0, zc + ia)], DOWN, KEY2)
    tip = -0.1420
    right = [(-0.0030, zc - 0.0105), (-0.0044, zc - 0.0160), (-0.0044, tip + 0.0050), (-0.0010, tip)]
    left = [(0.0044, zc - 0.0105)] + ([(0.0044, -0.0960), (0.0018, -0.0995), (0.0038, -0.1030), (0.0008, -0.1070), (0.0034, -0.1110), (0.0014, -0.1150), (0.0036, -0.1190), (0.0010, -0.1235), (0.0030, -0.1280)] if near else [(0.0034, -0.1280)]) + [(0.0010, tip)]
    edge = right + left[::-1]
    out += panel([(x, y1, z) for x, z in edge], UP, KEY) + (panel([(x, y0, z) for x, z in edge], DOWN, KEY2) if near else [])
    for (xa, za), (xb, zb) in zip(edge, edge[1:] + edge[:1]):
        dx, dz = xb - xa, zb - za
        out += panel([(xa, y0, za), (xb, y0, zb), (xb, y1, zb), (xa, y1, za)], (-dz, 0, dx) if area2(edge) < 0 else (dz, 0, -dx), KEY2)
    if near:
        out += block((-0.0020, 0.0033, -0.1080), (0.0016, 0.0005, 0.0480), KEY2, 'b')           # milled groove
    send(a, out)


def area2(pts):
    """Twice the signed area of an (x, z) outline."""
    return sum(p[0]*q[1] - q[0]*p[1] for p, q in zip(pts, pts[1:] + pts[:1]))


def create(a):
    for lod in (0, 1, 2):
        comfortzone(a, lod)
    for lod in (0, 1):
        salesdesk(a, lod)
        zonecup(a, lod)
        plipper(a, lod)
    for lod in (0, 1, 2):
        clubchair(a, lod)
