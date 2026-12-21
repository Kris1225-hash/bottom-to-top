"""Hard Shoulder FM · Jo's storm shell · standalone replacement for people.py (the courier and four pedestrians).

Game axes: +X is the figure's right-hand side of the screen (left is -X), +Y up, +Z forward.
Feet on y=0, about 1.75 m tall in a relaxed stand. Rigid segments overlap at
the joints: each lower segment starts as a slightly larger cuff over the one above.

Rest rig (asset coordinates), shared by every model and detail level:
  body      (0, 0, 0)          hips
  torso     (0, 0.91, 0)       jacket, neck, bags
  head      (0, 1.50, -0.005)
  thighL/R  hip, shinL/R knee, shoeL/R ankle, armL/R shoulder, forearmL/R elbow (with hand)

The pedestrians and their helpers are unchanged. Jo has a separate builder, jo(a), on the same rig.
"""
from math import cos, sin, tau, floor, radians, sqrt

INK, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
CREAM, WHITE = 0xE4D7B6, 0xF4EFE2
NAVY, TEAL, EMBER, OCHRE = 0x1B2F4A, 0x398D8A, 0xE4472B, 0x9A6A14
OXIDE, CLAY, PEAT, BROWN, LIP = 0x984F3A, 0xBC6446, 0x654C44, 0x3A2A22, 0x9C5548
LUMI = 0xFECB4E
SALT, RUST = 0xC4C9C2, 0xB23420                                 # reflective tape, trainer heel counter


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def stack(a, levels, n, col, mat='matte', top=False, bottom=False, fat=1.0):
    """Faceted form from elliptical profile loops. levels are (x, y, z, rx, rz), bottom to top."""
    verts, groups = [], {}
    for x, y, z, rx, rz in levels:
        for k in range(n):
            th = tau * (k + 0.5) / n
            verts.append((x + fat*rx*cos(th), y, z + fat*rz*sin(th)))
    key = (col, mat)
    for l in range(len(levels) - 1):
        for i in range(n):
            j = (i + 1) % n
            groups.setdefault(key, []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    if top:
        c, base = len(verts), (len(levels) - 1) * n
        verts.append(levels[-1][:3])
        for i in range(n):
            groups.setdefault(key, []).append((c, base + (i + 1) % n, base + i))
    if bottom:
        c = len(verts)
        verts.append(levels[0][:3])
        for i in range(n):
            groups.setdefault(key, []).append((c, i, (i + 1) % n))
    send(a, verts, groups)


def pair(a, c, size, col, mat='matte', bevel=0.0):
    for s in (-1, 1):
        a.box((s * c[0], c[1], c[2]), size, col, mat, bevel)


def shoe(a, cx, lod, upper, sole, collar=0.155, st=0.04):
    """Shoe with a separate sole, heel counter, sloping instep and toe box. cx is the ankle x."""
    if lod == 1:
        a.box((cx, 0.07, 0.045), (0.10, 0.14, 0.27), upper)
        return
    # sole narrows to the heel, widens at the ball and springs up at the toe
    sv = [(cx - 0.043, 0, -0.106), (cx + 0.043, 0, -0.106), (cx - 0.047, st, -0.106), (cx + 0.047, st, -0.106),
          (cx - 0.056, 0.012, 0.186), (cx + 0.056, 0.012, 0.186), (cx - 0.056, st, 0.186), (cx + 0.056, st, 0.186)]
    a.mesh(sv, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 4, 6, 2), (1, 3, 7, 5), (2, 6, 7, 3), (0, 1, 5, 4)], sole)
    w, u = 0.049, 0.043
    v = [(cx - w, st, -0.09), (cx + w, st, -0.09), (cx + w, st, 0.178), (cx - w, st, 0.178),
         (cx - u, collar, -0.08), (cx + u, collar, -0.08), (cx + u, collar - 0.008, 0.035), (cx - u, collar - 0.008, 0.035),
         (cx - 0.044, st + 0.05, 0.168), (cx + 0.044, st + 0.05, 0.168)]
    faces = [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 9), (0, 3, 7, 4), (3, 8, 7), (4, 7, 6, 5), (7, 8, 9, 6), (8, 3, 2, 9)]
    a.mesh(v, faces, upper)


def face(a, kind=False, ears=True):
    """Nose wedge, eyes, brows, lips, ears and cheekbones on the head's front facets."""
    v = [(0, 1.642, 0.083), (0, 1.598, 0.118), (-0.017, 1.590, 0.083), (0.017, 1.590, 0.083)]
    a.mesh(v, [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
    if kind:                                                    # the courier gets whites and warm, open eyes
        pair(a, (0.027, 1.628, 0.0805), (0.026, 0.013, 0.012), WHITE)
        pair(a, (0.027, 1.628, 0.084), (0.012, 0.012, 0.010), BROWN)
        a.box((0, 1.553, 0.079), (0.044, 0.011, 0.012), LIP)
        pair(a, (0.026, 1.558, 0.079), (0.010, 0.008, 0.012), LIP)   # upturned corners
    else:
        pair(a, (0.027, 1.628, 0.083), (0.020, 0.010, 0.012), INK)
        a.box((0, 1.553, 0.079), (0.038, 0.011, 0.012), LIP)
    pair(a, (0.027, 1.652, 0.084), (0.030, 0.007, 0.012), 'hair')
    if ears:
        pair(a, (0.079, 1.612, -0.004), (0.016, 0.048, 0.030), 'skin')
    if kind:
        pair(a, (0.052, 1.600, 0.062), (0.030, 0.020, 0.030), 'skin')                # cheekbones


HAIR = [(0, 1.60, -0.024, 0.084, 0.096), (0, 1.68, -0.022, 0.089, 0.102), (0, 1.735, -0.016, 0.074, 0.088),
        (0, 1.757, -0.012, 0.030, 0.040)]
NAPE = [(0, 1.575, -0.030, 0.078, 0.085), (0, 1.665, -0.020, 0.084, 0.096)]      # hair showing below a hat


def person(a, name, lod, P):
    """Build one figure on the shared rig. P holds proportions, colours and optional detail hooks."""
    a.asset(name, lod)
    hi = lod == 0
    g, sw = P.get('g', 1.0), P.get('sw', 1.0)
    gl, ga = 0.75 + 0.25*g, 0.9 + 0.2*g                         # legs and arms follow the build gently
    nt, nl, fat = (8, 6, 1.0) if hi else (6, 4, 1.25)
    coat, sleeve, tro = P.get('coat', 'coat'), P.get('sleeve', P.get('coat', 'coat')), P.get('trousers', 'trousers')

    # body: hips
    if hi:
        stack(a, [(0, 0.79, 0, 0.150*g, 0.108*g), (0, 0.90, 0, 0.166*g, 0.118*g), (0, 0.99, 0, 0.156*g, 0.112*g)],
              nt, tro, bottom=True)
    else:
        stack(a, [(0, 0.80, 0, 0.150*g, 0.108*g), (0, 0.90, 0, 0.160*g, 0.115*g)], 4, tro, bottom=True, fat=1.25)

    # torso: hem, waist, chest, shoulders, collar base
    a.part('torso', (0, 0.91, 0))
    hem, belly = P.get('hem', 0.88), P.get('belly', 0.0)
    fl = P.get('flare', 1.0)                                    # hems stay at 0.855 or above to clear the leg swing
    lv = [(0, hem, 0, 0.178*g*fl, 0.128*g*fl)]
    lv += [(0, 1.02, 0.004 + belly/2, 0.168*g, 0.120*g + belly), (0, 1.20, 0.012, 0.190*max(g, 1.0), 0.132*g),
           (0, 1.33, 0.004, 0.205*sw, 0.126*g), (0, 1.415, -0.004, 0.190*sw, 0.104*g), (0, 1.46, -0.008, 0.075, 0.070)]
    if hi:
        stack(a, lv, nt, coat, top=True, bottom=True)
        # the neck runs well down inside the collar so the head never reads as detached
        stack(a, [(0, 1.38, -0.008, 0.056, 0.058), (0, 1.53, 0.0, 0.047, 0.050)], 6, 'skin')
    else:
        stack(a, [lv[0], lv[-4], lv[-3], (0, 1.50, -0.006, 0.060, 0.060)], nt, coat, top=True, bottom=True)
    if 'torso' in P:
        P['torso'](a, lod)

    # head
    a.part('head', (0, 1.50, -0.005))
    H = [(0, 1.492, 0.022, 0.040, 0.046), (0, 1.525, 0.012, 0.066, 0.076), (0, 1.58, 0.002, 0.078, 0.091),
         (0, 1.645, -0.004, 0.080, 0.096), (0, 1.705, -0.008, 0.068, 0.084), (0, 1.742, -0.008, 0.034, 0.044)]
    stack(a, H if hi else [H[0], H[2], H[4]], nt, 'skin', top=True, bottom=True)
    hair = P.get('hair', HAIR)
    lean = P.get('lean', False)                                 # pedestrians spend fewer loops than the courier
    if hair:
        stack(a, hair if hi or len(hair) < 3 else [hair[0], hair[1], hair[-1]], nt, 'hair', top=True,
              bottom=hi and not lean)
    if hi:
        face(a, P.get('kind', False), P.get('ears', True))
    if 'head' in P:
        P['head'](a, lod)

    for S, s in (('L', -1), ('R', 1)):
        hx = 0.095 * gl
        a.part('thigh' + S, (s*hx, 0.91, 0))
        stack(a, [(s*hx*0.97, 0.485, 0.012, 0.057*gl, 0.061*gl), (s*hx, 0.70, 0.006, 0.074*gl, 0.080*gl),
                  (s*hx*1.03, 0.91, 0, 0.088*gl, 0.093*gl)][::1 if hi else 2], nl, tro, fat=fat)
        a.part('shin' + S, (s*hx*0.97, 0.50, 0.012))
        stack(a, [(s*hx*0.95, 0.115, 0, 0.041*gl, 0.046*gl), (s*hx*0.95, 0.35, -0.006, 0.056*gl, 0.062*gl),
                  (s*hx*0.97, 0.52, 0.012, 0.063*gl, 0.067*gl)][::1 if hi and not lean else 2], nl, tro, fat=fat)
        a.part('shoe' + S, (s*hx*0.95, 0.13, 0))
        shoe(a, s*hx*0.95, lod, P.get('shoe', DARK), P.get('sole', DARK), P.get('collar', 0.155), P.get('st', 0.04))
        if hi and 'shoe_x' in P:
            P['shoe_x'](a, s*hx*0.95)

        sx = 0.228*sw + 0.02*(g - 1)
        ex = sx + 0.022
        a.part('arm' + S, (s*sx, 1.39, 0))
        arm = [(s*ex, 1.085, 0.004, 0.044*ga, 0.048*ga), (s*(sx + 0.012), 1.25, 0, 0.052*ga, 0.057*ga),
               (s*(sx - 0.023), 1.375, -0.002, 0.060*ga, 0.064*ga), (s*(sx - 0.035), 1.415, -0.004, 0.040, 0.046)]
        # the deltoid tops sit 25 mm inside the coat so no gap opens when the arm swings
        stack(a, [arm[0], arm[2]] if not hi else [arm[0], arm[1], arm[3]] if lean else arm, nl, sleeve, top=True, fat=fat)
        if hi and 'arm' in P:
            P['arm'](a, s, sx)
        a.part('forearm' + S, (s*ex, 1.10, 0.004))
        wx = ex + 0.012
        fore = [(s*wx, 0.865, 0.030, 0.031*ga, 0.035*ga), (s*(ex + 0.008), 0.98, 0.018, 0.041*ga, 0.045*ga),
                (s*ex, 1.11, 0.004, 0.047*ga, 0.051*ga)]
        stack(a, fore[::1 if hi else 2], nl, sleeve, fat=fat)
        hand = P.get('hand', 'skin')
        if hi:
            # cuff band, then a tapering palm and fingers with the thumb forward
            if not lean or 'cuff' in P:
                stack(a, [(s*wx, 0.862, 0.030, 0.035*ga, 0.039*ga), (s*(wx - 0.001), 0.90, 0.027, 0.037*ga, 0.041*ga)],
                      nl, P.get('cuff', sleeve), bottom=True)
            # relaxed hand: full palm, knuckles pushed forward, fingertips curling back in toward the leg
            palm = [(s*(wx - 0.006), 0.705, 0.046, 0.022, 0.025), (s*(wx + 0.002), 0.745, 0.058, 0.027, 0.036),
                    (s*(wx + 0.003), 0.805, 0.046, 0.030, 0.038), (s*wx, 0.868, 0.030, 0.026, 0.030)]
            stack(a, [palm[0], palm[1], palm[3]] if lean else palm, 6, hand, bottom=True)
            # thumb: two joints standing forward and inboard of the palm, clear of the fingers
            a.beam((s*(wx - 0.010), 0.835, 0.066), (s*(wx - 0.022), 0.785, 0.094), 0.026, hand, 'matte', depth=0.024)
            if not lean:
                a.beam((s*(wx - 0.022), 0.787, 0.094), (s*(wx - 0.024), 0.750, 0.098), 0.022, hand, 'matte', depth=0.020)
        else:
            stack(a, [(s*(wx - 0.002), 0.705, 0.050, 0.022, 0.028), (s*wx, 0.866, 0.030, 0.025, 0.030)], 4, hand,
                  bottom=True, fat=1.25)


# ----------------------------------------------------------------------------
# cloth tools for Jo: everything sewn on is placed from the faceted surface under it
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


def ridge(v, q):
    """Split a quad along the diagonal that stands proud, so a fold is never a dent."""
    i, j, k, l = q
    n = cross(sub(v[j], v[i]), sub(v[k], v[i]))
    return [(i, j, k), (i, k, l)] if dot(n, sub(v[l], v[i])) <= 0 else [(i, j, l), (j, k, l)]


def loft(a, loops, col, mat='matte', top=False, bottom=False, wrap=True):
    """Skin over equal loops, ordered as in stack(): lower loop first, each loop running from +X towards +Z."""
    n, v, f = len(loops[0]), [p for loop in loops for p in loop], []
    for l in range(len(loops) - 1):
        for i in range(n if wrap else n - 1):
            j = (i + 1) % n
            f += ridge(v, (l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    for on, base, up in ((bottom, 0, False), (top, (len(loops) - 1)*n, True)):
        if on:
            c = len(v)
            v.append(tuple(sum(v[base + i][k] for i in range(n)) / n for k in range(3)))
            for i in range(n):
                j = (i + 1) % n
                f.append((c, base + j, base + i) if up else (c, base + i, base + j))
    a.mesh(v, f, col, mat)


def cloth(a, rings, n, col, mat='matte', top=False, bottom=False):
    """Folded sleeve or leg. rings are (x, y, z, rx, rz[, tip, gather]): tip raises the front, gather pleats the ring."""
    loops = []
    for r in rings:
        x, y, z, rx, rz, tip, ga = tuple(r) + (0.0,)*(7 - len(r))
        loop = []
        for k in range(n):
            th, m = tau*(k + 0.5)/n, 1 + (ga if k % 2 else -ga)
            loop.append((x + m*rx*cos(th), y + tip*sin(th), z + m*rz*sin(th)))
        loops.append(loop)
    loft(a, loops, col, mat, top, bottom)


def on(prof, y, deg):
    """Point on the faceted surface of prof = (rings, sides). 0 degrees is +X, 90 the front, -90 the back."""
    rings, n = prof
    y = min(max(y, rings[0][1]), rings[-1][1])
    i = 0
    while i < len(rings) - 2 and y > rings[i+1][1]:
        i += 1
    r = mix(rings[i][:5], rings[i+1][:5], (y - rings[i][1]) / (rings[i+1][1] - rings[i][1]))
    u = deg/360*n - 0.5
    k = floor(u)
    t, p, q = u - k, tau*(k + 0.5)/n, tau*(k + 1.5)/n
    return (r[0] + r[3]*(cos(p)*(1 - t) + cos(q)*t), y, r[2] + r[4]*(sin(p)*(1 - t) + sin(q)*t))


def frame(prof, y, deg, off=0.0):
    """Lifted point, then right, up and outward directions as seen from outside."""
    v = unit(sub(on(prof, y + 0.012, deg), on(prof, y - 0.012, deg)))
    n = unit(cross(v, sub(on(prof, y, deg + 6), on(prof, y, deg - 6))))
    return add(on(prof, y, deg), n, off), cross(v, n), v, n


def slab(a, fr, w, h, t, col, mat='matte', edge=0.002):
    """Small raised fitting with sloped edges, rooted 6 mm below the point it sits on."""
    c, u, v, n = fr
    lo, hi = [], []
    for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        lo.append(add(add(add(c, u, x*w/2), v, y*h/2), n, -0.006))
        hi.append(add(add(add(c, u, x*(w/2 - edge)), v, y*(h/2 - edge)), n, t))
    a.mesh(lo + hi, [(4, 5, 6, 7)] + [(i, (i+1) % 4, 4 + (i+1) % 4, 4 + i) for i in range(4)], col, mat)


def pad(a, prof, ys, d0, d1, steps, off, col, mat='matte'):
    """Sewn panel that follows the surface from ys[0] to ys[-1] and from d0 to d1 degrees, with turned edges."""
    if d0 > d1:
        d0, d1 = d1, d0
    ds = [d1 + (d0 - d1)*i/steps for i in range(steps + 1)]
    m, rows = steps + 1, len(ys)
    v = [frame(prof, y, d, off)[0] for y in ys for d in ds]
    f = []
    for r in range(rows - 1):
        for i in range(steps):
            f += ridge(v, (r*m + i, r*m + i + 1, (r+1)*m + i + 1, (r+1)*m + i))
    rim = [(0, i) for i in range(m)] + [(r, m - 1) for r in range(1, rows)]
    rim += [(rows - 1, i) for i in range(m - 2, -1, -1)] + [(r, 0) for r in range(rows - 2, 0, -1)]
    base = len(v)
    v += [frame(prof, ys[r], ds[i], -0.004)[0] for r, i in rim]
    for k in range(len(rim)):
        l = (k + 1) % len(rim)
        f += ridge(v, (base + k, base + l, rim[l][0]*m + rim[l][1], rim[k][0]*m + rim[k][1]))
    a.mesh(v, f, col, mat)


def hoop(a, prof, y0, y1, off, col, mat='matte'):
    """Band sewn right round a sleeve."""
    n = prof[1]
    loft(a, [[frame(prof, y, 360*(k + 0.5)/n, o)[0] for k in range(n)]
             for y, o in ((y0, -0.003), (y0, off), (y1, off), (y1, -0.003))], col, mat)


def crease(a, prof, p, q, w, h, col):
    """Lens-shaped drag fold between two (y, degrees) points: four triangles rising to a soft crest."""
    A, B = frame(prof, p[0], p[1], -0.003)[0], frame(prof, q[0], q[1], -0.003)[0]
    c, _, _, n = frame(prof, (p[0] + q[0])/2, (p[1] + q[1])/2)
    side = unit(cross(n, sub(B, A)))
    root = add(c, n, -0.004)
    v = [A, add(root, side, -w/2), B, add(root, side, w/2), add(c, n, h)]
    a.mesh(v, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], col)


def ribbon(a, line, w, depth, col):
    """Webbing along line = [(outer face point, outward normal)]. Returns a frame per point for its fittings."""
    v, f, frames = [], [], []
    for i, (p, n) in enumerate(line):
        t = unit(sub(line[min(i + 1, len(line) - 1)][0], line[max(i - 1, 0)][0]))
        s = unit(cross(n, t))
        l, r = add(p, s, -w/2), add(p, s, w/2)
        v += [add(l, n, -depth), l, r, add(r, n, -depth)]
        frames.append((p, t, s, cross(t, s)))
    for i in range(len(line) - 1):
        for k in range(3):
            f += ridge(v, (4*i + k, 4*i + 4 + k, 4*i + 5 + k, 4*i + 1 + k))
    a.mesh(v, f, col)
    return frames


# ----------------------------------------------------------------------------
# Jo: waxed mustard storm shell (live 'coat'), loaded navy and teal radio satchel, ember trainers, navy cap
# ----------------------------------------------------------------------------
COAT = ([(0, 0.880, 0.000, 0.180, 0.130), (0, 0.960, 0.000, 0.174, 0.125), (0, 1.015, 0.003, 0.164, 0.1175),
         (0, 1.060, 0.005, 0.172, 0.123), (0, 1.130, 0.009, 0.183, 0.129), (0, 1.220, 0.012, 0.191, 0.132),
         (0, 1.330, 0.004, 0.205, 0.126), (0, 1.385, 0.000, 0.2005, 0.114), (0, 1.418, -0.004, 0.186, 0.103),
         (0, 1.445, -0.007, 0.135, 0.088), (0, 1.460, -0.008, 0.085, 0.078)], 12)

# satchel strap as (y, degrees) on the coat: out of the bag's right end, up under the hood, over the right shoulder,
# down across the chest and round the left side to the bag's other end
STRAP = [(1.185, -62), (1.25, -61), (1.32, -60), (1.39, -58), (1.432, -38), (1.447, 0), (1.432, 38), (1.39, 60),
         (1.32, 78), (1.24, 100), (1.17, 125), (1.11, 150), (1.07, 180), (1.09, 212)]


def jo_collar(a):
    # stand, then a teal lining edge that rolls over the top and down inside, round the neck
    stack(a, [(0, 1.440, -0.008, 0.087, 0.084), (0, 1.498, -0.006, 0.0805, 0.0785)], 12, 'coat')
    stack(a, [(0, 1.498, -0.006, 0.0805, 0.0785), (0, 1.508, -0.006, 0.073, 0.071), (0, 1.478, -0.007, 0.067, 0.065)],
          12, TEAL)
    # folded leaf: open at the throat, dropping to a point either side of the zip
    under, lower, fold = [], [], []
    for i in range(15):
        th = radians(104 + 332*i/14)
        c, s = cos(th), sin(th)
        y = 1.461 - 0.022*max(s, 0.0)**2
        under.append((0.090*c, y - 0.006, -0.006 + 0.087*s))
        lower.append((0.106*c, y, -0.006 + 0.101*s))
        fold.append((0.084*c, 1.503, -0.006 + 0.082*s))
    loft(a, [under, lower, fold], 'coat', wrap=False)
    a.mesh([under[0], lower[0], fold[0], under[-1], lower[-1], fold[-1]], [(0, 2, 1), (3, 4, 5)], 'coat')


def jo_hood(a):
    # half-packed hood: a slouched pouch behind the collar, lower at the back, its teal lining showing in the mouth
    cloth(a, [(0, 1.285, -0.112, 0.060, 0.016), (0, 1.330, -0.120, 0.098, 0.033, 0, 0.03),
              (0, 1.385, -0.127, 0.116, 0.045, 0.006, -0.03), (0, 1.435, -0.129, 0.121, 0.046, 0.008, 0.025),
              (0, 1.476, -0.130, 0.112, 0.043, 0.010), (0, 1.490, -0.129, 0.100, 0.035, 0.010)], 12, 'coat', bottom=True)
    cloth(a, [(0, 1.490, -0.129, 0.100, 0.035, 0.010), (0, 1.455, -0.128, 0.084, 0.026, 0.006)], 12, TEAL, top=True)


def jo_front(a):
    rows = [0.915, 1.015, 1.06, 1.22, 1.33, 1.405]
    pad(a, COAT, rows, 81.5, 98.5, 1, 0.004, TEAL)                                  # zip tape beside the storm flap
    pad(a, COAT, rows, 84.5, 98, 1, 0.010, 'coat')
    for y in (0.95, 1.06, 1.17, 1.375):
        slab(a, frame(COAT, y, 91, 0.010), 0.014, 0.014, 0.004, SILVER, 'metal', 0.003)
    for m in (0, 1):
        def d(x):
            return 180 - x if m else x
        pad(a, COAT, [0.922, 0.998], d(40), d(68), 2, 0.010, 'coat')                # hand pockets with topstitched flaps
        pad(a, COAT, [0.964, 0.974], d(41), d(67), 2, 0.014, OCHRE)
        pad(a, COAT, [0.980, 1.010], d(39), d(69), 2, 0.018, 'coat')
        slab(a, frame(COAT, 0.926, d(76)), 0.016, 0.034, 0.012, TEAL)               # hem toggles
        pad(a, COAT, [1.350, 1.412], d(76.5), d(79.5), 1, 0.008, NAVY)              # hood cords
        slab(a, frame(COAT, 1.345, d(78)), 0.014, 0.022, 0.012, TEAL)
    pad(a, COAT, [1.165, 1.235], 45, 70, 2, 0.010, 'coat')                          # chest pocket
    pad(a, COAT, [1.226, 1.248], 44, 71, 2, 0.015, OCHRE)


def jo_satchel(a):
    # packed body: chamfered loops that belly out between a soft base and top; its inner face beds into the coat
    body = []
    for y, hw, zf, zb, ch in ((0.992, 0.128, -0.112, -0.188, 0.022), (1.012, 0.146, -0.108, -0.202, 0.028),
                              (1.080, 0.150, -0.106, -0.210, 0.030), (1.160, 0.147, -0.107, -0.204, 0.028),
                              (1.200, 0.138, -0.110, -0.190, 0.024)):
        body.append([(-0.02 + x, y, z) for x, z in ((hw, zf - ch), (hw - ch, zf), (ch - hw, zf), (-hw, zf - ch),
                                                    (-hw, zb + ch), (ch - hw, zb), (hw - ch, zb), (hw, zb + ch))])
    loft(a, body, NAVY, top=True, bottom=True)
    # sea-green flap: over the top and down the back, its lower corners cut in
    flap = []
    for y, z, hw in ((1.205, -0.116, 0.146), (1.218, -0.150, 0.1525), (1.214, -0.190, 0.1525), (1.190, -0.208, 0.1525),
                     (1.115, -0.2165, 0.1525), (1.068, -0.217, 0.130)):
        d = unit((0, 1.10 - y, -0.160 - z))
        yi, zi = y + 0.012*d[1], z + 0.012*d[2]
        flap.append([(-0.02 - hw, yi, zi), (-0.02 + hw, yi, zi), (-0.02 + hw, y, z), (-0.02 - hw, y, z)])
    loft(a, flap, TEAL, top=True, bottom=True)
    for x in (-0.11, 0.07):
        a.box((x, 1.0975, -0.214), (0.030, 0.105, 0.016), DARK)                     # webbing tongues
        a.box((x, 1.078, -0.2225), (0.044, 0.030, 0.007), SILVER, 'metal')          # clasps
    a.box((0.106, 1.044, -0.2145), (0.024, 0.062, 0.012), EMBER)                    # woven pull
    a.box((-0.02, 1.022, -0.204), (0.20, 0.014, 0.012), SALT, 'mark')
    a.box((-0.02, 1.2205, -0.165), (0.09, 0.009, 0.022), NAVY)                      # grab handle
    # strap, lying on the cloth all the way
    keys = []
    for p, q in zip(STRAP, STRAP[1:]):
        keys += [p, mix(p, q, 0.5)]
    line = []
    for y, deg in keys + [STRAP[-1]]:
        p, _, _, n = frame(COAT, y, deg, 0.016)
        line.append((p, n))
    line.append(((-0.1705, 1.115, -0.135), unit((-1, 0, -0.1))))
    fr = ribbon(a, line, 0.042, 0.022, NAVY)
    slab(a, fr[16], 0.030, 0.052, 0.007, SILVER, 'metal', 0.004)                    # chest adjuster
    slab(a, fr[13], 0.054, 0.036, 0.016, DARK, 'matte', 0.005)                      # clipped radio microphone
    c, u, v, n = fr[13]
    slab(a, (add(c, n, 0.016), u, v, n), 0.030, 0.022, 0.003, ZINC, 'metal')


def jo_torso(a):
    a.part('torso', (0, 0.91, 0))
    stack(a, COAT[0], 12, 'coat', top=True, bottom=True)
    # the neck runs well down inside the collar so the head never reads as detached
    stack(a, [(0, 1.38, -0.008, 0.056, 0.058), (0, 1.53, 0.0, 0.047, 0.050)], 6, 'skin')
    stack(a, [(0, 0.868, 0, 0.1845, 0.1345), (0, 0.898, 0, 0.1855, 0.1355), (0, 0.912, 0, 0.174, 0.124)],
          12, NAVY, bottom=True)
    jo_collar(a)
    jo_hood(a)
    jo_front(a)
    pad(a, COAT, [1.258, 1.268], -150, -30, 4, 0.006, OCHRE)                        # back yoke seam
    pad(a, COAT, [0.934, 0.956], -142, -38, 4, 0.006, SALT, 'mark')                 # reflective tape below the bag
    for (y0, d0), (y1, d1) in (((1.025, 20), (1.105, 35)), ((1.285, 22), (1.215, 40)), ((1.100, -18), (1.030, -36)),
                               ((0.925, 8), (0.995, 20)), ((1.310, -24), (1.235, -46))):
        crease(a, COAT, (y0, d0), (y1, d1), 0.030, 0.009, 'coat')
        crease(a, COAT, (y0, 180 - d0), (y1, 180 - d1), 0.030, 0.009, 'coat')
    jo_satchel(a)


def courier_head(a, lod):
    # navy cap: crown, brim, ember button, teal adjuster at the back
    stack(a, [(0, 1.665, -0.012, 0.086, 0.099), (0, 1.715, -0.012, 0.085, 0.097), (0, 1.752, -0.012, 0.060, 0.070)],
          8, NAVY, top=True)
    # visor: tapered, bowed at the front edge and dipping slightly
    v = [(-0.072, 1.674, 0.070), (-0.055, 1.662, 0.150), (0, 1.658, 0.168), (0.055, 1.662, 0.150), (0.072, 1.674, 0.070)]
    v += [(x, y - 0.012, z) for x, y, z in v]
    a.mesh(v, [(0, 1, 2), (0, 2, 4), (4, 2, 3), (5, 7, 6), (5, 9, 7), (9, 8, 7),
               (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4)], NAVY)
    a.box((0, 1.690, 0.082), (0.10, 0.008, 0.010), TEAL)                            # band above the visor
    for s in (-1, 1):
        a.beam((s*0.045, 1.67, 0.079), (s*0.030, 1.75, 0.045), 0.006, STEEL)         # crown panel seams
    a.box((0, 1.757, -0.012), (0.022, 0.012, 0.022), EMBER)
    a.box((0, 1.674, -0.108), (0.05, 0.016, 0.010), TEAL)


def jo_head(a):
    a.part('head', (0, 1.50, -0.005))
    stack(a, [(0, 1.492, 0.022, 0.040, 0.046), (0, 1.525, 0.012, 0.066, 0.076), (0, 1.58, 0.002, 0.078, 0.091),
              (0, 1.645, -0.004, 0.080, 0.096), (0, 1.705, -0.008, 0.068, 0.084), (0, 1.742, -0.008, 0.034, 0.044)],
          8, 'skin', top=True, bottom=True)
    stack(a, NAPE, 8, 'hair', top=True, bottom=True)
    face(a, True, True)
    courier_head(a, 0)


def jo_leg(a, S, s):
    def d(x):
        return x if s > 0 else 180 - x
    hx = 0.095
    a.part('thigh' + S, (s*hx, 0.91, 0))
    thigh = [(s*hx*0.97, 0.485, 0.012, 0.057, 0.061), (s*0.093, 0.545, 0.012, 0.066, 0.071, 0.012),
             (s*0.094, 0.580, 0.010, 0.062, 0.067, 0.012), (s*0.0945, 0.625, 0.008, 0.071, 0.077),
             (s*hx, 0.70, 0.006, 0.075, 0.081), (s*0.0965, 0.80, 0.003, 0.081, 0.087), (s*hx*1.03, 0.91, 0, 0.088, 0.093)]
    cloth(a, thigh, 8, 'trousers')
    leg = (thigh, 8)
    pad(a, leg, [0.655, 0.70, 0.760], d(-30), d(30), 2, 0.009, 'trousers')          # thigh pocket
    pad(a, leg, [0.728, 0.738], d(-29), d(29), 2, 0.0125, OCHRE)
    pad(a, leg, [0.744, 0.774], d(-32), d(32), 2, 0.016, 'trousers')
    for p, q in (((0.790, 118), (0.735, 74)), ((0.665, 64), (0.615, 100)), ((0.760, -62), (0.700, -104))):
        crease(a, leg, (p[0], d(p[1])), (q[0], d(q[1])), 0.026, 0.007, 'trousers')

    a.part('shin' + S, (s*hx*0.97, 0.50, 0.012))
    cx = s*hx*0.95
    # the leg still runs down inside the shoe; a slouched hem rolls out over the canvas collar
    shin = [(cx, 0.118, 0, 0.041, 0.046), (cx, 0.158, -0.010, 0.055, 0.064), (cx, 0.185, -0.010, 0.058, 0.066, 0.005),
            (cx, 0.215, -0.007, 0.050, 0.057, 0.008), (cx, 0.250, -0.007, 0.058, 0.065, -0.008),
            (cx, 0.285, -0.006, 0.054, 0.060), (cx, 0.350, -0.006, 0.0585, 0.0645), (s*0.091, 0.430, 0.002, 0.0605, 0.066),
            (s*0.092, 0.475, 0.009, 0.066, 0.071), (s*hx*0.97, 0.52, 0.012, 0.063, 0.067)]
    cloth(a, shin, 8, 'trousers')
    leg = (shin, 8)
    pad(a, leg, [0.300, 0.320], -135, -45, 2, 0.006, SALT, 'mark')                  # reflective heel tab for the chase camera
    for p, q in (((0.455, -60), (0.400, -110)), ((0.415, 70), (0.360, 112)), ((0.385, -122), (0.345, -80)),
                 ((0.340, 60), (0.295, 95))):
        crease(a, leg, (p[0], d(p[1])), (q[0], d(q[1])), 0.024, 0.007, 'trousers')

    a.part('shoe' + S, (cx, 0.13, 0))
    shoe(a, cx, 0, EMBER, WHITE)
    a.box((cx, 0.135, -0.086), (0.05, 0.05, 0.012), NAVY)                           # heel tab
    a.box((cx, 0.074, -0.092), (0.066, 0.058, 0.018), RUST)                         # heel counter
    for y, z in ((0.1365, 0.060), (0.1235, 0.090), (0.1105, 0.120)):
        a.beam((cx - 0.027, y, z), (cx + 0.027, y, z), 0.012, WHITE, 'matte', depth=0.012)   # laces
    a.box((cx, 0.165, -0.02), (0.092, 0.03, 0.115), WHITE)                          # sock
    a.box((cx, 0.062, 0.168), (0.094, 0.036, 0.034), WHITE)                         # toe bumper
    for z in (-0.108, -0.06, 0.06, 0.12):
        a.box((cx, 0.006, z), (0.104, 0.012, 0.022), DARK)                          # outsole grip bars
    a.box((cx, 0.024, -0.108), (0.07, 0.012, 0.008), EMBER)                         # heel stripe on the white sole


def jo_arm(a, S, s):
    def d(x):
        return x if s > 0 else 180 - x
    sx, ex, wx = 0.228, 0.250, 0.262
    a.part('arm' + S, (s*sx, 1.39, 0))
    # the deltoid tops sit inside the coat so no gap opens when the arm swings
    upper = [(s*ex, 1.085, 0.004, 0.0485, 0.053), (s*0.247, 1.125, 0.004, 0.056, 0.060, -0.008),
             (s*0.244, 1.155, 0.003, 0.0515, 0.056, -0.008), (s*0.240, 1.200, 0.002, 0.060, 0.065),
             (s*0.236, 1.280, 0.000, 0.0595, 0.065), (s*0.215, 1.345, -0.001, 0.066, 0.071),
             (s*0.205, 1.375, -0.002, 0.066, 0.0705), (s*0.193, 1.415, -0.004, 0.042, 0.048)]
    cloth(a, upper, 8, 'coat', top=True)
    sleeve = (upper, 8)
    hoop(a, sleeve, 1.224, 1.250, 0.005, SALT, 'mark')
    for p, q in (((1.325, 95), (1.270, 50)), ((1.330, -95), (1.268, -48)), ((1.210, 60), (1.165, 105))):
        crease(a, sleeve, (p[0], d(p[1])), (q[0], d(q[1])), 0.024, 0.007, 'coat')

    a.part('forearm' + S, (s*ex, 1.10, 0.004))
    fore = [(s*wx, 0.868, 0.030, 0.034, 0.038), (s*0.2615, 0.905, 0.027, 0.041, 0.045), (s*0.260, 0.930, 0.024, 0.0385, 0.043),
            (s*0.258, 0.980, 0.018, 0.047, 0.052), (s*0.255, 1.030, 0.013, 0.0465, 0.051),
            (s*0.2525, 1.070, 0.008, 0.0515, 0.056), (s*ex, 1.110, 0.004, 0.0517, 0.0561)]
    cloth(a, fore, 8, 'coat')
    sleeve = (fore, 8)
    hoop(a, sleeve, 0.944, 0.964, 0.005, SALT, 'mark')
    pad(a, sleeve, [1.020, 1.078], d(-125), d(-35), 2, 0.006, OCHRE)                # elbow patch
    for p, q in (((1.070, 50), (1.025, 100)), ((1.015, 110), (0.978, 65))):
        crease(a, sleeve, (p[0], d(p[1])), (q[0], d(q[1])), 0.022, 0.006, 'coat')
    # gathered storm cuff with a teal tab
    cuff = [(s*wx, 0.858, 0.030, 0.036, 0.040), (s*wx, 0.878, 0.029, 0.041, 0.0455, 0, 0.04),
            (s*0.2615, 0.900, 0.027, 0.043, 0.0475, 0, 0.04), (s*0.261, 0.912, 0.026, 0.036, 0.040)]
    cloth(a, cuff, 12, NAVY, bottom=True)
    slab(a, frame((cuff, 12), 0.889, d(0), 0.002), 0.030, 0.014, 0.005, TEAL)
    # relaxed hand: full palm, knuckles pushed forward, fingertips curling back in toward the leg
    stack(a, [(s*(wx - 0.006), 0.705, 0.046, 0.022, 0.025), (s*(wx + 0.002), 0.745, 0.058, 0.027, 0.036),
              (s*(wx + 0.003), 0.805, 0.046, 0.030, 0.038), (s*wx, 0.868, 0.030, 0.026, 0.030)], 6, 'skin', bottom=True)
    # thumb: two joints standing forward and inboard of the palm, clear of the fingers
    a.beam((s*(wx - 0.010), 0.835, 0.066), (s*(wx - 0.022), 0.785, 0.094), 0.026, 'skin', 'matte', depth=0.024)
    a.beam((s*(wx - 0.022), 0.787, 0.094), (s*(wx - 0.024), 0.750, 0.098), 0.022, 'skin', 'matte', depth=0.020)


def jo(a):
    a.asset('courier', 0)
    stack(a, [(0, 0.79, 0, 0.150, 0.108), (0, 0.90, 0, 0.166, 0.118), (0, 0.99, 0, 0.156, 0.112)],
          8, 'trousers', bottom=True)
    jo_torso(a)
    jo_head(a)
    for S, s in (('L', -1), ('R', 1)):
        jo_leg(a, S, s)
        jo_arm(a, S, s)


# ----------------------------------------------------------------------------
# walker0: stocky dock worker · clay wool hat, beard, high-vis band, work gloves, heavy boots
# ----------------------------------------------------------------------------
def dock_torso(a, lod):
    if lod == 0:
        stack(a, [(0, 1.07, 0.013, 0.210, 0.166), (0, 1.12, 0.013, 0.216, 0.168)], 8, LUMI, 'paint')
        a.box((-0.085, 1.29, 0.142), (0.05, 0.08, 0.02), DARK)                      # radio on the chest
        a.tube((-0.10, 1.33, 0.142), (-0.10, 1.40, 0.142), 0.006, DARK, sides=4)


def dock_head(a, lod):
    if lod == 0:
        stack(a, [(0, 1.665, -0.012, 0.087, 0.100), (0, 1.715, -0.012, 0.086, 0.098), (0, 1.757, -0.012, 0.062, 0.072),
                  (0, 1.772, -0.012, 0.020, 0.025)], 8, CLAY, top=True)
        stack(a, [(0, 1.660, -0.012, 0.091, 0.104), (0, 1.700, -0.012, 0.091, 0.104)], 8, OXIDE, top=True, bottom=True)
        a.box((0, 1.522, 0.050), (0.10, 0.055, 0.06), 'hair')                       # beard
    else:
        stack(a, [(0, 1.662, -0.012, 0.090, 0.102), (0, 1.76, -0.012, 0.055, 0.065)], 6, CLAY, top=True)


WALKER0 = dict(lean=True, g=1.16, sw=1.08, belly=0.02, hair=NAPE, hand='accent', shoe=DARK, sole=STEEL,
               collar=0.21, st=0.055, torso=dock_torso, head=dock_head)


# ----------------------------------------------------------------------------
# walker1: tall, sharply dressed local · long overcoat, 'accent' scarf, tinted glasses, brown shoes
# ----------------------------------------------------------------------------
def sharp_torso(a, lod):
    a.box((-0.045, 1.32, 0.125), (0.065, 0.22, 0.022), 'accent')                    # scarf tail
    if lod == 0:
        stack(a, [(0, 1.425, -0.004, 0.088, 0.084), (0, 1.495, -0.004, 0.080, 0.078)], 8, 'accent')
        for y, z in ((1.16, 0.130), (1.03, 0.116), (0.91, 0.118)):
            a.box((0.035, y, z), (0.018, 0.018, 0.012), DARK)                       # buttons
        for s in (-1, 1):                                                           # long lapels suggest the coat's length
            a.beam((s*0.045, 1.42, 0.094), (s*0.012, 1.20, 0.133), 0.032, DARK, 'matte', depth=0.008)


def sharp_head(a, lod):
    if lod == 0:
        pair(a, (0.027, 1.628, 0.091), (0.030, 0.020, 0.004), DARK)
        a.box((0, 1.633, 0.091), (0.030, 0.005, 0.004), DARK)
        a.box((-0.03, 1.735, 0.045), (0.09, 0.03, 0.05), 'hair')                    # swept side parting


WALKER1 = dict(lean=True, g=0.93, sw=1.0, hem=0.855, flare=1.08, shoe=BROWN, sole=DARK, torso=sharp_torso, head=sharp_head)


# ----------------------------------------------------------------------------
# walker2: textured curls and sea-glass headphones · short bomber with 'trim' ribs, white trainers
# ----------------------------------------------------------------------------
CURLS = [(0, 1.60, -0.020, 0.092, 0.104), (0, 1.69, -0.020, 0.104, 0.114), (0, 1.745, -0.015, 0.085, 0.094),
         (0, 1.775, -0.012, 0.035, 0.040)]


def curls_torso(a, lod):
    if lod == 0:
        stack(a, [(0, 0.892, 0, 0.182, 0.132), (0, 0.93, 0, 0.176, 0.126)], 8, 'trim')


def curls_head(a, lod):
    if lod == 0:
        for x, y, z in ((0.06, 1.74, 0.060), (-0.06, 1.74, 0.060), (0.0, 1.70, -0.125)):
            a.box((x, y, z), (0.06, 0.06, 0.06), 'hair')
        for s in (-1, 1):
            a.tube((s*0.098, 1.615, -0.008), (s*0.130, 1.615, -0.008), 0.042, TEAL, 'paint', sides=6)
            a.beam((s*0.118, 1.64, -0.008), (s*0.095, 1.79, -0.008), 0.03, TEAL, 'paint', depth=0.012)
        a.beam((-0.095, 1.79, -0.008), (0.095, 1.79, -0.008), 0.03, TEAL, 'paint', depth=0.012)
    else:
        pair(a, (0.112, 1.615, -0.008), (0.03, 0.08, 0.08), TEAL, 'paint')


WALKER2 = dict(lean=True, ears=False, g=1.0, sw=0.98, hem=0.90, hair=CURLS, cuff='trim', shoe=WHITE, sole=CREAM,
               torso=curls_torso, head=curls_head)


# ----------------------------------------------------------------------------
# walker3: mature walker · long cardigan coat, peat satchel on a cross strap, hair in a bun
# ----------------------------------------------------------------------------
def satchel_torso(a, lod):
    a.box((0.12, 0.93, -0.165), (0.25, 0.19, 0.085), PEAT)
    if lod == 0:
        a.box((0.12, 0.975, -0.212), (0.255, 0.10, 0.012), 0x4E3A34)
        for s in (-1, 1):                                                           # shawl lapels suggest the long cardigan
            a.beam((s*0.045, 1.42, 0.107), (s*0.012, 1.20, 0.150), 0.032, 'trim', 'matte', depth=0.008)
        for p, q in (((0.13, 1.02, -0.160), (-0.14, 1.43, -0.105)), ((-0.14, 1.44, -0.105), (-0.13, 1.44, 0.090)),
                     ((-0.13, 1.43, 0.090), (0.0, 1.24, 0.157)), ((0.0, 1.24, 0.157), (0.185, 1.03, 0.110)),
                     ((0.19, 1.03, 0.100), (0.19, 1.00, -0.130))):
            a.beam(p, q, 0.035, PEAT, 'matte', depth=0.010)


def satchel_head(a, lod):
    if lod == 0:
        stack(a, [(0, 1.625, -0.118, 0.028, 0.028), (0, 1.66, -0.124, 0.046, 0.046), (0, 1.695, -0.118, 0.028, 0.028)],
              6, 'hair', top=True, bottom=True)
    else:
        a.box((0, 1.66, -0.122), (0.07, 0.07, 0.06), 'hair')


WALKER3 = dict(lean=True, g=1.06, sw=0.96, hem=0.855, flare=1.06, belly=0.01, shoe=0x5A4636, sole=DARK,
               torso=satchel_torso, head=satchel_head)


def create(a):
    jo(a)
    for name, P in (('walker0', WALKER0), ('walker1', WALKER1), ('walker2', WALKER2), ('walker3', WALKER3)):
        for lod in (0, 1):
            person(a, name, lod, P)
