"""Bottom to Top · group 1 · motors.  Game axes: +X right, +Y up, +Z nose, metres.

Bodies are lofted from explicit cross-sections so arches are real cutouts in
the skin and the shoulder, bonnet crown and roof catch their own highlights.
Each car is a spec for shell() plus its own hand-placed details.
"""
from math import cos, sin, sqrt, pi, tau

INK, DARK, STEEL, ZINC = 0x101D28, 0x1D232B, 0x344754, 0x7F9092
TYRE, SILVER, GLASS, WIRE = 0x14181D, 0xB7C8CD, 0x234457, 0x647880
CREAM, AMBER, YELLOW, RED, DEEPRED, LAMPRED = 0xF4EFE2, 0xF4A12C, 0xFECB4E, 0xD8422A, 0x9A1F1C, 0xB3261E
PAINT = ('paint', 'auto')


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def table(pts):
    """Piecewise-linear lookup over (z, value) pairs, clamped at both ends."""
    def f(z):
        if z <= pts[0][0]:
            return pts[0][1]
        for (z0, v0), (z1, v1) in zip(pts, pts[1:]):
            if z <= z1:
                return v0 + (v1 - v0) * (z - z0) / (z1 - z0)
        return pts[-1][1]
    return f


def tidy(f):
    out = []
    for i in f:
        if i not in out:
            out.append(i)
    return tuple(out) if len(out) >= 3 else None


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def ring(pts):
    """Half profile (right side, bottom to centreline) mirrored into a full ring."""
    return list(pts) + [(-x, y, z) for x, y, z in reversed(pts[:-1])]


def loft(a, rings, pick, cap0=None, cap1=None):
    """Skin rings ordered from tail (-Z) to nose (+Z). pick(i, band) -> (colour, material) or None."""
    m = len(rings[0])
    verts = [p for r in rings for p in r]
    groups = {}
    for i in range(len(rings) - 1):
        for k in range(m - 1):
            key = pick(i, min(k, m - 2 - k))
            if key:
                f = tidy((i*m + k, i*m + k + 1, (i+1)*m + k + 1, (i+1)*m + k))
                if f:
                    groups.setdefault(key, []).append(f)
    last = (len(rings) - 1) * m
    for j in range(m // 2):
        if cap0:
            f = tidy((j, m - 1 - j, m - 2 - j, j + 1))
            if f:
                groups.setdefault(cap0, []).append(f)
        if cap1:
            f = tidy((last + j, last + j + 1, last + m - 2 - j, last + m - 1 - j))
            if f:
                groups.setdefault(cap1, []).append(f)
    send(a, verts, groups)


def quad(a, pts, col, mat, s=1):
    """pts authored for the right side with outward winding; s=-1 mirrors to the left."""
    a.face(pts if s > 0 else [(-x, y, z) for x, y, z in reversed(pts)], col, mat)


def pair(a, c, size, col, mat='matte', bevel=0.0):
    for s in (-1, 1):
        a.box((s * c[0], c[1], c[2]), size, col, mat, bevel)


def prism(a, poly, x0, x1, col, mat='matte'):
    """Convex (y, z) outline extruded along X from x0 to x1. Winding is normalised here."""
    (ya, za), (yb, zb), (yc, zc) = poly[:3]
    if (yb - ya) * (zc - za) - (zb - za) * (yc - ya) < 0:
        poly = poly[::-1]
    n = len(poly)
    verts = [(x1, y, z) for y, z in poly] + [(x0, y, z) for y, z in poly]
    faces = [tuple(range(n)), tuple(range(2*n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, n + i, n + j, j))
    a.mesh(verts, faces, col, mat)


def pane(b, t):
    """Point on a raked screen. b and t are (y, z, y falloff per metre of |x|, z shift per metre) on the
    centre line at the bottom and top edge. f(x, v, lift) with v from 0 (bottom) to 1 (top)."""
    dy, dz = t[0] - b[0], t[1] - b[1]
    ln = sqrt(dy*dy + dz*dz)
    ny, nz = abs(dz) / ln, (-dy if dz > 0 else dy) / ln
    def f(x, v, lift=0.0):
        ax = abs(x)
        y = (b[0] - b[2]*ax) * (1 - v) + (t[0] - t[2]*ax) * v
        z = (b[1] + b[3]*ax) * (1 - v) + (t[1] + t[3]*ax) * v
        return (x, y + ny*lift, z + nz*lift)
    return f


def wiper(a, f, x0, v0, x1, v1, col=INK):
    a.tube(f(x0, v0, 0.0), f(x0, v0, 0.032), 0.014, DARK, 'trim', sides=6)
    a.beam(f(x0, v0, 0.024), f(x1, v1, 0.024), 0.016, col, 'rubber')


def gasket(a, f, wb, wt, col=INK, mat='rubber'):
    for s in (-1, 1):
        a.beam(f(0, 0, 0.006), f(s*wb, 0, 0.006), 0.028, col, mat)
        a.beam(f(0, 1, 0.006), f(s*wt, 1, 0.006), 0.028, col, mat)
        a.beam(f(s*wb, 0, 0.006), f(s*wt, 1, 0.006), 0.028, col, mat)


def heater(a, f, wb, wt, rows=5):
    for i in range(rows):
        v = 0.22 + 0.58 * i / (rows - 1)
        hw = wb + (wt - wb) * v - 0.07
        for s in (-1, 1):
            a.beam(f(s*0.02, v, 0.012), f(s*hw, v, 0.012), 0.007, WIRE, 'trim')


def stripes(a, zs, f, x0, x1, col):
    """Twin stripes 16 mm proud of a surface y = f(x, z), sampled at zs (ascending)."""
    for s in (-1, 1):
        for z0, z1 in zip(zs, zs[1:]):
            quad(a, [(x0, f(x0, z0) + 0.016, z0), (x0, f(x0, z1) + 0.016, z1),
                     (x1, f(x1, z1) + 0.016, z1), (x1, f(x1, z0) + 0.016, z0)], col, 'paint', s)


def wheel(a, c, s, r, w, lod, rim=SILVER, barrel=STEEL, spokes=5, sw=0.06, knock=False):
    """Revolved tyre and rim about the X axle at c. s=+1 puts the rim face on +X."""
    n = 18 if lod == 0 else 8
    h = w / 2
    R, M, D = (TYRE, 'rubber'), (rim, 'metal'), (barrel, 'metal')
    if lod == 0:
        prof = [(-h, 0, (INK, 'matte')), (-h, 0.70*r, R), (-h + 0.025, r, R), (h - 0.025, r, R),
                (h, 0.88*r, R), (h, 0.66*r, M), (h - 0.012, 0.61*r, D), (h - 0.05, 0.55*r, D),
                (h - 0.055, 0, None)]
    else:
        prof = [(-h, 0, R), (-h, r, R), (h, r, R), (h, 0.64*r, M), (h - 0.04, 0.56*r, D), (h - 0.04, 0, None)]
    verts, idx, groups = [], [], {}
    for xo, rad, _ in prof:
        if rad == 0:
            verts.append((c[0] + s*xo, c[1], c[2]))
            idx.append([len(verts) - 1] * n)
        else:
            base = len(verts)
            for k in range(n):
                t = tau * k / n
                verts.append((c[0] + s*xo, c[1] + rad*cos(t), c[2] + rad*sin(t)))
            idx.append([base + k for k in range(n)])
    for j in range(len(prof) - 1):
        for k in range(n):
            k1 = (k + 1) % n
            f = (idx[j][k], idx[j][k1], idx[j+1][k1], idx[j+1][k])
            f = tidy(f if s > 0 else f[::-1])
            if f:
                groups.setdefault(prof[j][2], []).append(f)
    send(a, verts, groups)
    if lod == 0:
        x = c[0] + s * (h - 0.03)
        for k in range(spokes):
            t = tau * k / spokes + 0.3
            a.beam((x, c[1] + 0.10*r*cos(t), c[2] + 0.10*r*sin(t)),
                   (x, c[1] + 0.62*r*cos(t), c[2] + 0.62*r*sin(t)), 0.02, rim, 'metal', depth=sw)
        a.tube((c[0] + s*(h - 0.055), c[1], c[2]), (c[0] + s*(h - 0.012), c[1], c[2]), 0.05, rim, 'metal', sides=8)
        if knock:
            xk = c[0] + s * (h - 0.004)
            a.beam((xk, c[1] - 0.075, c[2]), (xk, c[1] + 0.075, c[2]), 0.014, rim, 'metal', depth=0.03)


def arch(a, zc, wr, R, w, s, n, lod, fl=0.045, lip=0.055):
    """Flared, faceted wheel-arch lip with a dark liner. w = body half width at the axle."""
    xo, xi, xin = w + fl, w - 0.04, w - 0.30
    ts = [-0.2] + [pi * k / n for k in range(n + 1)] + [pi + 0.2]
    r1, r2 = R + lip, R + lip + 0.045
    def P(r, t, x):
        return (x, wr + r*sin(t), zc + r*cos(t))
    for t0, t1 in zip(ts, ts[1:]):
        quad(a, [P(R, t0, xo), P(R, t1, xo), P(r1, t1, xo), P(r1, t0, xo)], 'paint', 'auto', s)
        quad(a, [P(r1, t0, xo), P(r1, t1, xo), P(r2, t1, xi + 0.02), P(r2, t0, xi + 0.02)], 'paint', 'auto', s)
        quad(a, [P(R, t0, xo), P(R, t0, xin), P(R, t1, xin), P(R, t1, xo)], INK, 'matte', s)
        if lod == 0:
            quad(a, [(xin, wr, zc), P(R, t1, xin), P(R, t0, xin)], INK, 'matte', s)
    if lod == 0:
        t = ts[0]
        quad(a, [P(R, t, xo), P(r1, t, xo), P(r2, t, xi + 0.02), P(R, t, xi)], 'paint', 'auto', s)
        t = ts[-1]
        quad(a, [P(R, t, xi), P(r2, t, xi + 0.02), P(r1, t, xo), P(R, t, xo)], 'paint', 'auto', s)


def shell(a, lod, S):
    """Lower body loft, arches, greenhouse and the four wheel parts from a spec.
    Leaves part 'body' selected and returns the surface lookups the details need."""
    a.asset(S['name'], lod)
    ZF, ZR, WR, R, WX, WW = S['ZF'], S['ZR'], S['WR'], S['R'], S['WX'], S['WW']
    belt, half, crown = table(S['belt']), table(S['half']), table(S['crown'])
    roofY, roofX = table(S['roofY']), table(S['roofX'])
    sill, waist, sh, inset = S['sill'], S['waist'], S['sh'], S['inset']

    def low(z):
        if lod < 2:
            for zc in (ZF, ZR):
                d = abs(z - zc)
                if d <= R + 1e-6:
                    return WR + sqrt(max(0.0, R*R - d*d))
        return sill

    def profile(z):
        w, b, y0 = half(z), belt(z), low(z)
        d = b + crown(z)
        p2 = b - sh
        p1 = min(max(waist, y0 + 0.015), p2 - 0.012)
        pts = [(w - 0.04, y0, z), (w, p1, z), (w - 0.012, p2, z), (w - 0.035, b - 0.3*sh, z),
               (w - 0.085, b, z), (0.45*w, d - 0.012, z), (0, d, z)]
        keep = (0, 1, 2, 3, 4, 5, 6) if lod == 0 else (0, 1, 2, 4, 5, 6) if lod == 1 else (0, 1, 4, 6)
        return ring([pts[i] for i in keep])

    if lod == 2:
        zs = list(S['z2'])
    else:
        n = 10 if lod == 0 else 4
        zs = list(S['z0'] if lod == 0 else S['z1'])
        for zc in (ZF, ZR):
            zs += [zc - R - 0.035, zc + R + 0.035] + [zc + R*cos(pi*k/n) for k in range(n + 1)]
        zs.sort()
    loft(a, [profile(z) for z in zs], lambda i, j: PAINT, cap0=PAINT, cap1=PAINT)

    # greenhouse: zero-height rings at the scuttle and tail give raked glass and tapering pillars
    gz = S['gz'][lod]
    keep = (0, 1, 2, 3, 4) if lod < 2 else (0, 1, 3, 4)

    def cabin(z):
        ry, xr = (roofY(z) if lod < 2 else S['roof2']), roofX(z)
        pts = [(half(z) - inset, belt(z) + 0.002, z), (xr, ry - 0.09, z), (xr - 0.05, ry - 0.035, z),
               (xr - 0.14, ry - 0.008, z), (0, ry + 0.005, z)]
        return ring([pts[i] for i in keep])

    def foot(zs_, zm):
        b, xb, dz = belt(zs_), half(zs_) - inset, zm - zs_
        pts = [(xb, b + 0.002, zs_), (xb - 0.02, b + 0.006, zs_ + 0.12*dz), (xb - 0.06, b + 0.012, zs_ + 0.35*dz),
               (xb - 0.15, b + 0.035, zs_ + 0.75*dz), (0, b + 0.065, zm)]
        return ring([pts[i] for i in keep])

    rings = [foot(*S['footR'])] + [cabin(z) for z in gz] + [foot(*S['footF'])]
    top, lastpair = len(keep) - 2, len(rings) - 2

    sg = S['sideglass'][lod] if 'sideglass' in S else None     # optional: which ring pairs carry side glass

    def glazing(i, j):
        if j == top:
            return (GLASS, 'window') if i == lastpair or (i == 0 and S.get('rearglass', True)) else PAINT
        if j == 0:
            glazed = (i in sg) if sg is not None else i != 0
            return (GLASS, 'window') if glazed else PAINT
        return PAINT
    loft(a, rings, glazing)

    def glassplane(ft, zt):
        zs_, zm = ft
        wb, wt = half(zs_) - inset - 0.15, roofX(zt) - 0.14
        b = (belt(zs_) + 0.065, zm, 0.03 / wb, 0.25 * (zs_ - zm) / wb)
        t = (roofY(zt) + 0.005, zt, 0.013 / wt, 0.0)
        return pane(b, t), wb, wt

    K = {'belt': belt, 'half': half, 'roofY': roofY, 'roofX': roofX, 'gz': gz, 'S': S,
         'deck': lambda x, z: belt(z) + crown(z) - 0.012 * x / (0.45 * half(z)),
         'roof': lambda x, z: roofY(z) + 0.005 - 0.013 * x / (roofX(z) - 0.14)}
    K['rear'], K['rearB'], K['rearT'] = glassplane(S['footR'], gz[0])
    K['screen'], K['screenB'], K['screenT'] = glassplane(S['footF'], gz[-1])

    if lod == 2:
        y, w = S['lamp2']
        a.box((0, y, S['z2'][-1] + 0.005), (w, 0.10, 0.02), S.get('lampcol', CREAM), 'lamp')
        y, w = S['tail2']
        a.box((0, y, S['z2'][0] - 0.005), (w, 0.11, 0.02), LAMPRED, 'tail')
        for z in (ZF, ZR):
            pair(a, (WX + 0.01, WR, z), (WW, 2*WR, 1.8*WR), TYRE, 'rubber')
        return K

    for zc in (ZF, ZR):
        for s in (-1, 1):
            arch(a, zc, WR, R, half(zc), s, 10 if lod == 0 else 4, lod, S.get('fl', 0.045), S.get('lip', 0.055))
    for name, s, z in (('frontL', -1, ZF), ('frontR', 1, ZF), ('rearL', -1, ZR), ('rearR', 1, ZR)):
        a.part(name, (s*WX, WR, z))
        wheel(a, (s*WX, WR, z), s, WR, WW, lod, **S.get('wheel', {}))
    a.part('body', (0, 0, 0))
    return K


def shut(a, K, s, z, full=True):
    """Door shut line following the side section."""
    S, w, b = K['S'], K['half'](z), K['belt'](z)
    if full:
        a.beam((s*(w - 0.036), S['sill'] + 0.03, z), (s*(w + 0.003), S['waist'], z), 0.012, DARK, 'trim', depth=0.008)
    a.beam((s*(w + 0.003), S['waist'], z), (s*(w - 0.009), b - S['sh'], z), 0.012, DARK, 'trim', depth=0.008)


def rail(a, K, s, zs, col=DARK, mat='trim'):
    """Waist rail under the side glass."""
    ins = K['S']['inset'] - 0.005
    for z0, z1 in zip(zs, zs[1:]):
        a.beam((s*(K['half'](z0) - ins), K['belt'](z0) + 0.012, z0), (s*(K['half'](z1) - ins), K['belt'](z1) + 0.012, z1),
               0.035, col, mat, depth=0.03)


def handle(a, K, s, z, col=SILVER):
    a.box((s*(K['half'](z) - 0.004), K['belt'](z) - K['S']['sh'], z), (0.022, 0.028, 0.13), col, 'metal')


def pillar(a, K, s, z, width=0.10, col=DARK, mat='trim'):
    a.beam((s*(K['half'](z) - K['S']['inset'] + 0.006), K['belt'](z), z),
           (s*(K['roofX'](z - 0.02) + 0.006), K['roofY'](z - 0.02) - 0.09, z - 0.02), width, col, mat, depth=0.03)


# ----------------------------------------------------------------------------
# Midge GT · hot hatch · 1.85 x 3.94 x 1.57
# ----------------------------------------------------------------------------
HATCH = dict(
    name='hatch', ZF=1.22, ZR=-1.20, WR=0.31, R=0.365, WX=0.79, WW=0.215,
    sill=0.20, waist=0.50, sh=0.10, inset=0.09,
    belt=[(-1.94, 0.86), (-1.87, 0.92), (-1.2, 0.92), (0.0, 0.88), (0.8, 0.86), (1.5, 0.80), (1.87, 0.70), (1.94, 0.66)],
    half=[(-1.94, 0.72), (-1.87, 0.80), (-1.6, 0.865), (-1.2, 0.875), (0.0, 0.865), (0.8, 0.872),
          (1.22, 0.875), (1.5, 0.87), (1.76, 0.83), (1.87, 0.77), (1.94, 0.66)],
    crown=[(0.0, 0.05)],
    roofY=[(-1.45, 1.50), (-1.15, 1.54), (-0.8, 1.56), (-0.4, 1.565), (-0.05, 1.54), (0.16, 1.49)],
    roofX=[(-1.45, 0.59), (-1.0, 0.625), (-0.4, 0.635), (0.16, 0.60)],
    gz=([-1.45, -1.15, -0.8, -0.4, -0.05, 0.16], [-1.45, -1.0, -0.4, 0.16], [-1.45, 0.16]), roof2=1.53,
    footR=(-1.84, -1.89), footF=(0.80, 0.88),
    z0=[-1.94, -1.87, -1.74, -0.3, 0.25, 1.76, 1.87, 1.94], z1=[-1.94, -1.87, 0.0, 1.80, 1.94],
    z2=[-1.94, -1.86, -1.0, 0.8, 1.6, 1.94], lamp2=(0.565, 1.14), tail2=(0.74, 1.30),
)


def hatch(a, lod):
    K = shell(a, lod, HATCH)
    if lod == 2:
        return
    belt, half, roofY, roofX = K['belt'], K['half'], K['roofY'], K['roofX']

    # nose: lamps, plate on the body face. tail: plate, bumper
    pair(a, (0.42, 0.565, 1.955), (0.29, 0.10, 0.024), CREAM, 'lamp')
    a.box((0, 0.475, 1.948), (0.50, 0.11, 0.016), CREAM, 'mark')
    a.box((0, 0.52, -1.961), (0.50, 0.11,0.012), YELLOW, 'mark')
    a.box((0, 0.29, -1.93), (1.40, 0.18, 0.07), INK, 'trim', 0.02 if lod == 0 else 0.0)
    # shaped roof spoiler: a wedge blade that grows out of the roof
    prism(a, [(1.500, -1.40), (1.535, -1.66), (1.490, -1.66), (1.492, -1.47)], -0.56, 0.56, 'paintDark', 'auto')
    pair(a, (0.94, 0.95, 0.60), (0.15, 0.10, 0.07), 'paint', 'auto', 0.015 if lod == 0 else 0.0)

    if lod == 1:
        a.box((0, 0.33, 1.945), (1.00, 0.16, 0.03), INK, 'trim')
        pair(a, (0.50, 0.74, -1.95), (0.33, 0.13, 0.02), LAMPRED, 'tail')
        return

    # lamp bezels, indicators, grille slot, emblem, fogs, splitter
    pair(a, (0.42, 0.565, 1.94), (0.36, 0.15, 0.03), DARK, 'trim')
    pair(a, (0.60, 0.565, 1.948), (0.05, 0.10, 0.03), AMBER, 'mark')
    a.box((0, 0.565, 1.948), (0.40, 0.07, 0.02), DARK, 'trim')
    a.box((0, 0.565, 1.962), (0.07, 0.035, 0.01), SILVER, 'metal')
    pair(a, (0.58, 0.33, 1.947), (0.09, 0.05, 0.02), CREAM, 'lamp')
    a.box((0, 0.215, 1.92), (1.36, 0.04, 0.10), INK, 'trim')
    # intake with depth: dark back, proud frame, two slats set back
    a.box((0, 0.33, 1.942), (0.96, 0.14, 0.008), INK, 'trim')
    a.box((0, 0.405, 1.955), (1.00, 0.025, 0.035), 'paintDark', 'auto')
    a.box((0, 0.255, 1.955), (1.00, 0.025, 0.035), 'paintDark', 'auto')
    pair(a, (0.4875, 0.33, 1.955), (0.025, 0.125, 0.035), 'paintDark', 'auto')
    for y in (0.305, 0.355):
        a.box((0, y, 1.951), (0.95, 0.016, 0.012), SILVER, 'metal')

    # tail clusters: chrome rim, dark bezel, deep red main lamp, amber outer, pale reverse inner
    pair(a, (0.50, 0.74, -1.943), (0.39, 0.20, 0.02), SILVER, 'metal')
    pair(a, (0.50, 0.74, -1.95), (0.35, 0.16, 0.02), DARK, 'trim')
    pair(a, (0.475, 0.74, -1.962), (0.17, 0.12, 0.016), LAMPRED, 'tail')
    pair(a, (0.615, 0.74, -1.962), (0.08, 0.12, 0.016), AMBER, 'mark')
    pair(a, (0.36, 0.74, -1.962), (0.045, 0.12, 0.016), CREAM, 'mark')
    a.box((0, 0.74, -1.95), (0.60, 0.03, 0.02), DEEPRED, 'tail')
    a.box((0, 0.645, -1.947), (0.09, 0.04, 0.012), SILVER, 'metal')          # tailgate emblem
    a.box((0, 0.52, -1.945), (0.60, 0.16, 0.02), DARK, 'trim')               # plate recess
    pair(a, (0.56, 0.30, -1.968), (0.16, 0.03, 0.008), DEEPRED, 'tail')
    for x in (0.33, 0.43):
        a.tube((x, 0.23, -1.86), (x, 0.23, -1.975), 0.035, SILVER, 'metal', sides=8)
        a.tube((x, 0.23, -1.90), (x, 0.23, -1.978), 0.025, INK, 'matte', sides=8)
    # spoiler end fins down to the C pillars, stop lamp let into the trailing edge
    for x0, x1 in ((0.53, 0.56), (-0.56, -0.53)):
        prism(a, [(1.49, -1.42), (1.53, -1.66), (1.475, -1.66), (1.36, -1.56)], x0, x1, 'paintDark', 'auto')
    a.box((0, 1.512, -1.664), (0.34, 0.022, 0.012), RED, 'tail')
    a.box((0, 1.555, -1.15), (0.04, 0.03, 0.14), DARK, 'trim')
    # rear screen: rubber surround, heater lines, wiper. front: twin wipers
    gasket(a, K['rear'], K['rearB'], K['rearT'])
    heater(a, K['rear'], K['rearB'], K['rearT'])
    wiper(a, K['rear'], 0.03, 0.05, 0.36, 0.24)
    wiper(a, K['screen'], 0.44, 0.04, 0.03, 0.11)
    wiper(a, K['screen'], -0.10, 0.04, -0.52, 0.11)

    for s in (-1, 1):
        a.beam((s*0.80, 0.90, 0.62), (s*0.89, 0.94, 0.60), 0.04, DARK, 'trim')
        a.box((s*0.94, 0.95, 0.562), (0.12, 0.075, 0.008), SILVER, 'metal')
        a.box((s*0.83, 0.215, 0.01), (0.06, 0.07, 1.60), INK, 'trim')
        handle(a, K, s, 0.05)
        handle(a, K, s, -0.72)
        shut(a, K, s, 0.72)
        shut(a, K, s, -0.33)
        shut(a, K, s, -0.80, False)
        pillar(a, K, s, -0.38)
        rail(a, K, s, [-1.45, -0.8, -0.1, 0.76])
    stripes(a, [0.90, 1.2, 1.5, 1.76, 1.87, 1.935], K['deck'], 0.06, 0.20, CREAM)
    stripes(a, K['gz'], K['roof'], 0.06, 0.20, CREAM)


# ----------------------------------------------------------------------------
# Vesper S · low mid-engined coupe · 2.02 x 4.60 x 1.27
# Wings stand proud of a sunken bonnet, wasp waist, side scoops, boat tail.
# ----------------------------------------------------------------------------
COUPE = dict(
    name='coupe', ZF=1.40, ZR=-1.32, WR=0.33, R=0.375, WX=0.86, WW=0.26,
    sill=0.16, waist=0.46, sh=0.05, inset=0.12,
    belt=[(-2.27, 0.80), (-2.12, 0.85), (-1.32, 0.88), (-0.5, 0.82), (0.5, 0.79), (1.1, 0.80), (1.4, 0.80),
          (1.8, 0.72), (2.15, 0.56), (2.27, 0.50)],
    half=[(-2.27, 0.66), (-2.15, 0.80), (-1.75, 0.93), (-1.32, 0.955), (-0.6, 0.93), (0.3, 0.90), (1.0, 0.94),
          (1.4, 0.955), (1.8, 0.93), (2.1, 0.84), (2.27, 0.70)],
    crown=[(-2.27, 0.02), (-1.0, 0.04), (0.6, 0.03), (1.1, -0.02), (1.6, -0.05), (2.27, -0.02)],
    roofY=[(-1.15, 1.10), (-0.8, 1.22), (-0.45, 1.265), (-0.1, 1.24), (0.25, 1.14)],
    roofX=[(-1.15, 0.50), (-0.45, 0.60), (0.25, 0.57)],
    gz=([-1.15, -0.8, -0.45, -0.1, 0.25], [-1.15, -0.45, 0.25], [-1.15, 0.25]), roof2=1.22,
    footR=(-1.62, -1.70), footF=(0.95, 1.05),
    z0=[-2.27, -2.15, -1.95, -0.6, -0.1, 0.4, 0.8, 2.0, 2.15, 2.27], z1=[-2.27, -2.12, -0.2, 0.5, 2.1, 2.27],
    z2=[-2.27, -2.12, -1.3, 0.5, 1.5, 2.1, 2.27], lamp2=(0.43, 1.24), tail2=(0.62, 1.14),
    wheel=dict(rim=ZINC, barrel=DARK, spokes=10, sw=0.03),
)


def coupe(a, lod):
    K = shell(a, lod, COUPE)
    if lod == 2:
        return
    half = K['half']
    # slim lamps, plates, ducktail, diffuser, mirrors
    pair(a, (0.45, 0.43, 2.276), (0.34, 0.045, 0.02), CREAM, 'lamp')
    a.box((0, 0.30, 2.277), (0.50, 0.11, 0.014), CREAM, 'mark')
    a.box((0, 0.40, -2.279), (0.50, 0.11,0.014), YELLOW, 'mark')
    prism(a, [(0.87, -2.00), (0.915, -2.285), (0.83, -2.285)], -0.62, 0.62, 'paint', 'auto')
    a.box((0, 0.24, -2.25), (1.20, 0.16, 0.08), INK, 'trim', 0.02 if lod == 0 else 0.0)
    pair(a, (1.02, 0.90, 0.78), (0.14, 0.07, 0.07), 'paint', 'auto', 0.015 if lod == 0 else 0.0)
    for s in (-1, 1):
        a.box((s*(half(-0.66) - 0.005), 0.60, -0.66), (0.03, 0.22, 0.40), INK, 'trim')     # scoop mouth

    if lod == 1:
        a.box((0, 0.60, -2.276), (1.14, 0.10, 0.02), LAMPRED, 'tail')
        return

    # nose: lamp bezels, hooked running lamps, twin framed intakes, splitter
    pair(a, (0.45, 0.43, 2.27), (0.40, 0.085, 0.02), DARK, 'trim')
    pair(a, (0.635, 0.40, 2.276), (0.03, 0.10, 0.02), CREAM, 'lamp')
    pair(a, (0.48, 0.26, 2.272), (0.34, 0.13, 0.008), INK, 'trim')
    for y in (0.335, 0.185):
        pair(a, (0.48, y, 2.283), (0.37, 0.02, 0.03), 'paintDark', 'auto')
    pair(a, (0.655, 0.26, 2.283), (0.02, 0.13, 0.03), 'paintDark', 'auto')
    pair(a, (0.305, 0.26, 2.283), (0.02, 0.13, 0.03), 'paintDark', 'auto')
    pair(a, (0.48, 0.26, 2.28), (0.33, 0.014, 0.012), ZINC, 'metal')
    a.box((0, 0.165, 2.24), (1.44, 0.03, 0.12), INK, 'trim')
    a.box((0, 0.46, 2.274), (0.06, 0.03, 0.01), SILVER, 'metal')

    # tail: dark panel, full-width blade, four round lamps in chrome rings, centre exhausts
    a.box((0, 0.60, -2.272), (1.22, 0.17, 0.02), DARK, 'trim')
    a.box((0, 0.665, -2.286), (1.14, 0.028, 0.012), DEEPRED, 'tail')
    for s in (-1, 1):
        for x, r, col, mat in ((0.50, 0.05, LAMPRED, 'tail'), (0.36, 0.036, CREAM, 'mark')):
            a.tube((s*x, 0.585, -2.28), (s*x, 0.585, -2.289), 0.06, SILVER, 'metal', sides=10)
            a.tube((s*x, 0.585, -2.28), (s*x, 0.585, -2.297), r, col, mat, sides=10)
        a.box((s*0.23, 0.585, -2.286), (0.10, 0.035, 0.012), AMBER, 'mark')
        a.tube((s*0.08, 0.27, -2.20), (s*0.08, 0.27, -2.298), 0.045, SILVER, 'metal', sides=8)
        a.tube((s*0.08, 0.27, -2.24), (s*0.08, 0.27, -2.30), 0.033, INK, 'matte', sides=8)
    a.box((0, 0.70, -2.277), (0.08, 0.03, 0.012), SILVER, 'metal')
    # engine-deck slats behind the screen
    for k in range(4):
        z = -1.80 - 0.07*k
        a.box((0, K['deck'](0, z) + 0.006, z), (0.56, 0.014, 0.035), INK, 'trim')

    gasket(a, K['rear'], K['rearB'], K['rearT'])
    wiper(a, K['screen'], 0.40, 0.04, -0.08, 0.14)
    for s in (-1, 1):
        w = half(-0.66)
        # scoop lip and strake
        a.box((s*(w + 0.025), 0.60, -0.88), (0.07, 0.26, 0.05), 'paint', 'auto')
        a.beam((s*(w + 0.0), 0.725, -0.46), (s*(w + 0.05), 0.73, -0.88), 0.03, 'paint', 'auto')
        a.beam((s*(w + 0.0), 0.475, -0.46), (s*(w + 0.05), 0.47, -0.88), 0.03, 'paint', 'auto')
        a.beam((s*0.90, 0.86, 0.80), (s*0.97, 0.89, 0.78), 0.035, DARK, 'trim')
        a.box((s*1.02, 0.90, 0.742), (0.11, 0.05, 0.008), SILVER, 'metal')
        a.box((s*0.89, 0.185, 0.02), (0.06, 0.06, 1.70), INK, 'trim')
        a.box((s*(half(-0.2) - 0.006), K['belt'](-0.2) - 0.075, -0.2), (0.012, 0.02, 0.12), SILVER, 'metal')
        shut(a, K, s, 0.70)
        shut(a, K, s, -0.42)
        rail(a, K, s, [-1.15, -0.45, 0.25, 0.92])


# ----------------------------------------------------------------------------
# Kestrel '71 · long-bonnet British fastback GT · 2.02 x 4.92 x 1.42
# Cabin set far back, coke-bottle hips, round lamps, chrome, wire wheels.
# ----------------------------------------------------------------------------
CLASSIC = dict(
    name='classic', ZF=1.55, ZR=-1.35, WR=0.34, R=0.39, WX=0.84, WW=0.20,
    sill=0.22, waist=0.52, sh=0.08, inset=0.09, fl=0.03, lip=0.04,
    belt=[(-2.43, 0.70), (-2.3, 0.84), (-1.35, 0.90), (-0.4, 0.88), (0.3, 0.88), (1.55, 0.86), (2.1, 0.80),
          (2.35, 0.72), (2.43, 0.66)],
    half=[(-2.43, 0.70), (-2.3, 0.84), (-1.35, 0.93), (-0.5, 0.89), (0.4, 0.90), (1.55, 0.93), (2.1, 0.90),
          (2.33, 0.82), (2.43, 0.72)],
    crown=[(-2.43, 0.03), (0.2, 0.045), (0.6, 0.06), (2.0, 0.06), (2.43, 0.03)],
    # the long fastback screen runs from the roof at z=-1.6 right down to the tail deck
    roofY=[(-1.6, 1.22), (-1.2, 1.36), (-0.75, 1.415), (-0.35, 1.36)],
    roofX=[(-1.6, 0.56), (-1.2, 0.60), (-0.75, 0.62), (-0.35, 0.59)],
    gz=([-1.6, -1.2, -0.75, -0.35], [-1.6, -0.75, -0.35], [-1.6, -0.35]), roof2=1.36,
    footR=(-2.12, -2.20), footF=(0.20, 0.28),
    z0=[-2.43, -2.3, -2.05, -0.5, 0.0, 0.4, 0.8, 2.1, 2.25, 2.35, 2.43], z1=[-2.43, -2.3, -0.3, 0.4, 2.2, 2.43],
    z2=[-2.43, -2.3, -1.35, 0.3, 1.55, 2.2, 2.43], lamp2=(0.55, 1.22), tail2=(0.58, 1.12),
    wheel=dict(rim=SILVER, barrel=ZINC, spokes=14, sw=0.014, knock=True),
)


def classic(a, lod):
    K = shell(a, lod, CLASSIC)
    if lod == 2:
        return
    half, belt = K['half'], K['belt']
    n = 12 if lod == 0 else 8
    for s in (-1, 1):
        a.tube((s*0.52, 0.55, 2.40), (s*0.52, 0.55, 2.455), 0.085, CREAM, 'lamp', sides=n)       # round headlamps
        a.tube((s*0.50, 0.58, -2.40), (s*0.50, 0.58, -2.452), 0.055, LAMPRED, 'tail', sides=n)   # round tail lamps
        a.tube((s*0.99, 0.98, 0.05), (s*0.99, 0.98, 0.09), 0.05, SILVER, 'metal', sides=8)       # bullet mirrors
    a.box((0, 0.36, 2.43), (1.62, 0.07, 0.07), SILVER, 'metal', 0.02 if lod == 0 else 0.0)       # chrome bumpers
    a.box((0, 0.40, -2.43), (1.60, 0.07, 0.07), SILVER, 'metal', 0.02 if lod == 0 else 0.0)
    a.box((0, 0.27, 2.432), (0.50, 0.11, 0.014), CREAM, 'mark')
    a.box((0, 0.29, -2.437), (0.50, 0.11, 0.014), YELLOW, 'mark')
    a.box((0, 0.50, 2.444), (0.34, 0.15, 0.008), INK, 'trim')                                     # grille mouth
    if lod == 1:
        return

    # nose: chrome bezels, inner driving lamps, oval grille frame and bars, indicators, overriders
    for s in (-1, 1):
        a.tube((s*0.52, 0.55, 2.40), (s*0.52, 0.55, 2.445), 0.10, SILVER, 'metal', sides=12)
        a.tube((s*0.315, 0.50, 2.40), (s*0.315, 0.50, 2.45), 0.055, 0xFBE3A0, 'lamp', sides=10)
        a.tube((s*0.315, 0.50, 2.40), (s*0.315, 0.50, 2.442), 0.066, SILVER, 'metal', sides=10)
    a.box((0, 0.50, 2.435), (0.40, 0.20, 0.02), SILVER, 'metal', 0.006)
    for k in range(-2, 3):
        a.box((0.055*k, 0.50, 2.451), (0.012, 0.15, 0.006), SILVER, 'metal')
    a.box((0, 0.625, 2.436), (0.06, 0.04, 0.012), SILVER, 'metal')
    pair(a, (0.52, 0.42, 2.437), (0.10, 0.03, 0.014), AMBER, 'mark')
    pair(a, (0.30, 0.37, 2.45), (0.05, 0.14, 0.04), SILVER, 'metal')
    # bonnet spine in chrome, three vents behind each front arch
    bz = [0.45, 1.2, 1.9, 2.3]
    for z0, z1 in zip(bz, bz[1:]):
        a.beam((0, K['deck'](0, z0) + 0.004, z0), (0, K['deck'](0, z1) + 0.004, z1), 0.02, SILVER, 'metal')

    # tail: chrome rings, amber inner lamps, fuel filler, overriders, twin pipes
    for s in (-1, 1):
        a.tube((s*0.50, 0.58, -2.40), (s*0.50, 0.58, -2.444), 0.068, SILVER, 'metal', sides=12)
        a.tube((s*0.355, 0.58, -2.40), (s*0.355, 0.58, -2.45), 0.045, AMBER, 'mark', sides=10)
        a.tube((s*0.355, 0.58, -2.40), (s*0.355, 0.58, -2.443), 0.057, SILVER, 'metal', sides=10)
        a.box((s*0.36, 0.41, -2.45), (0.05, 0.14, 0.04), SILVER, 'metal')
    a.tube((0, 0.60, -2.40), (0, 0.60, -2.447), 0.05, SILVER, 'metal', sides=10)
    a.box((0, 0.60, -2.451), (0.07, 0.016, 0.008), DARK, 'trim')
    for x in (-0.46, -0.56):
        a.tube((x, 0.25, -2.30), (x, 0.25, -2.455), 0.03, SILVER, 'metal', sides=8)
        a.tube((x, 0.25, -2.34), (x, 0.25, -2.458), 0.021, INK, 'matte', sides=8)

    # chrome-framed screens, wipers
    gasket(a, K['rear'], K['rearB'], K['rearT'], SILVER, 'metal')
    gasket(a, K['screen'], K['screenB'], K['screenT'], SILVER, 'metal')
    wiper(a, K['screen'], 0.40, 0.05, 0.02, 0.16, ZINC)
    wiper(a, K['screen'], -0.08, 0.05, -0.46, 0.16, ZINC)
    for s in (-1, 1):
        a.beam((s*0.90, 0.90, 0.07), (s*0.985, 0.975, 0.07), 0.022, SILVER, 'metal')              # mirror stalk
        a.box((s*0.87, 0.255, 0.1), (0.03, 0.035, 1.62), SILVER, 'metal')                          # sill strip
        for k in range(3):
            z = 0.98 - 0.07*k
            a.box((s*(half(z) - 0.006), 0.66, z), (0.012, 0.13, 0.028), INK, 'trim')
        handle(a, K, s, -0.62)
        shut(a, K, s, 0.16)
        shut(a, K, s, -0.82)
        pillar(a, K, s, -0.80, 0.045, SILVER, 'metal')
        rail(a, K, s, [-1.6, -1.0, -0.35, 0.18], SILVER, 'metal')


# ----------------------------------------------------------------------------
# Marten RX · wide rally hatch · 1.96 x 4.22 x 1.52
# Box arches, lamp pod, high wing on struts, roof vent, flaps and door panels.
# ----------------------------------------------------------------------------
RALLY = dict(
    name='rally', ZF=1.33, ZR=-1.25, WR=0.345, R=0.40, WX=0.82, WW=0.25,
    sill=0.24, waist=0.52, sh=0.10, inset=0.09, fl=0.075, lip=0.07,
    belt=[(-2.06, 0.88), (-1.98, 0.94), (-1.25, 0.95), (0.0, 0.92), (0.9, 0.90), (1.6, 0.86), (1.98, 0.76), (2.06, 0.72)],
    half=[(-2.06, 0.76), (-1.98, 0.83), (-1.25, 0.90), (-0.4, 0.86), (0.5, 0.86), (1.33, 0.90), (1.8, 0.87),
          (1.98, 0.80), (2.06, 0.70)],
    crown=[(0.0, 0.05)],
    roofY=[(-1.5, 1.39), (-1.1, 1.44), (-0.5, 1.455), (-0.1, 1.44), (0.2, 1.39)],
    roofX=[(-1.5, 0.58), (-0.5, 0.62), (0.2, 0.59)],
    gz=([-1.5, -1.1, -0.5, -0.1, 0.2], [-1.5, -0.5, 0.2], [-1.5, 0.2]), roof2=1.43,
    footR=(-1.92, -1.97), footF=(0.86, 0.94),
    z0=[-2.06, -1.98, -1.82, -0.4, 0.1, 0.5, 1.88, 1.98, 2.06], z1=[-2.06, -1.98, -0.2, 0.4, 1.95, 2.06],
    z2=[-2.06, -1.98, -1.2, 0.5, 1.5, 1.98, 2.06], lamp2=(0.62, 1.10), lampcol=YELLOW, tail2=(0.74, 1.36),
    wheel=dict(rim=CREAM, barrel=DARK, spokes=6, sw=0.07),
)


def rally(a, lod):
    K = shell(a, lod, RALLY)
    if lod == 2:
        return
    half, S = K['half'], RALLY
    # headlamps, four-lamp yellow pod on the bonnet lip
    pair(a, (0.47, 0.60, 2.068), (0.26, 0.11, 0.02), CREAM, 'lamp')
    a.box((0, 0.80, 2.02), (0.92, 0.05, 0.06), INK, 'trim')
    if lod == 0:
        for x in (-0.33, -0.14, 0.14, 0.33):
            a.tube((x, 0.86, 2.00), (x, 0.86, 2.07), 0.075, YELLOW, 'lamp', sides=10)
    else:
        a.box((0, 0.86, 2.035), (0.82, 0.14, 0.07), YELLOW, 'lamp')        # one bar at mid distance
    # bumpers, plates, tall tail lamps
    a.box((0, 0.33, 2.06), (1.50, 0.18, 0.08), INK, 'trim', 0.02 if lod == 0 else 0.0)
    a.box((0, 0.34, -2.05), (1.56, 0.18, 0.07), INK, 'trim', 0.02 if lod == 0 else 0.0)
    a.box((0, 0.48, 2.067), (0.50, 0.11, 0.014), CREAM, 'mark')
    a.box((0, 0.60, -2.067), (0.50, 0.11,0.014), YELLOW, 'mark')
    pair(a, (0.62, 0.72, -2.07), (0.11, 0.20, 0.02), LAMPRED, 'tail')
    # high wing with end plates, roof vent, mirrors, mud flaps
    prism(a, [(1.475, -1.72), (1.52, -2.04), (1.485, -2.05), (1.455, -1.74)], -0.80, 0.80, 'paintDark', 'auto')
    if lod == 0:
        pair(a, (0.80, 1.45, -1.89), (0.02, 0.15, 0.38), INK, 'trim')
    prism(a, [(1.44, -0.05), (1.515, -0.07), (1.445, -0.50)], -0.15, 0.15, 'paintDark', 'auto')
    pair(a, (0.96, 1.00, 0.66), (0.15, 0.10, 0.07), 'paint', 'auto')
    for zc in (S['ZF'], S['ZR']):
        pair(a, (0.83, 0.20, zc - S['R'] - 0.06), (0.26, 0.30, 0.02), RED)
    for s in (-1, 1):
        a.beam((s*0.35, 1.47, -1.86), K['rear'](s*0.35, 0.234), 0.03, INK, 'trim', depth=0.09)   # wing struts
        w = half(-0.1)
        a.box((s*w, 0.69, -0.1), (0.012, 0.30, 0.44), CREAM, 'paint')                             # door number panel
    if lod == 1:
        return

    # nose: lamp bezels, grille slot, sump guard, tow strap, bonnet pins, lamp guards
    pair(a, (0.47, 0.60, 2.06), (0.32, 0.16, 0.02), DARK, 'trim')
    pair(a, (0.635, 0.60, 2.066), (0.04, 0.11, 0.022), AMBER, 'mark')
    a.box((0, 0.60, 2.064), (0.50, 0.08, 0.012), INK, 'trim')
    a.box((0, 0.225, 1.95), (0.90, 0.03, 0.30), SILVER, 'metal')
    a.box((0.32, 0.30, 2.105), (0.03, 0.09, 0.02), RED)
    a.box((-0.32, 0.30, -2.09), (0.03, 0.09, 0.02), RED)
    for x in (-0.33, -0.14, 0.14, 0.33):
        a.tube((x, 0.86, 2.00), (x, 0.86, 2.062), 0.088, INK, 'trim', sides=10)
    for s in (-1, 1):
        a.tube((s*0.52, K['deck'](0.52, 1.75), 1.75), (s*0.52, K['deck'](0.52, 1.75) + 0.02, 1.75), 0.018, SILVER, 'metal', sides=6)
    # tail: bezel, amber over red over reverse, rain light, big-bore exhaust
    pair(a, (0.62, 0.72, -2.062), (0.15, 0.34, 0.02), DARK, 'trim')
    pair(a, (0.62, 0.855, -2.072), (0.11, 0.05, 0.02), AMBER, 'mark')
    pair(a, (0.62, 0.585, -2.072), (0.11, 0.04, 0.02), CREAM, 'mark')
    a.box((0, 0.34, -2.09), (0.12, 0.05, 0.012), RED, 'tail')
    a.box((0, 0.76, -2.066), (0.10, 0.04, 0.012), SILVER, 'metal')
    a.tube((0.45, 0.27, -1.95), (0.45, 0.27, -2.11), 0.055, SILVER, 'metal', sides=10)
    a.tube((0.45, 0.27, -2.0), (0.45, 0.27, -2.113), 0.042, INK, 'matte', sides=10)
    # roof vent mouth, aerial base
    a.box((0, 1.478, -0.047), (0.24, 0.05, 0.01), INK, 'trim')
    a.box((0, 1.455, -1.0), (0.05, 0.03, 0.10), DARK, 'trim')

    gasket(a, K['rear'], K['rearB'], K['rearT'])
    wiper(a, K['rear'], 0.03, 0.06, 0.34, 0.26)
    wiper(a, K['screen'], 0.44, 0.04, 0.03, 0.11)
    wiper(a, K['screen'], -0.10, 0.04, -0.52, 0.11)
    for s in (-1, 1):
        w = half(0.4)
        # rally graphics: twin amber slashes ahead of the door panel
        for dz in (0.0, 0.16):
            a.beam((s*(w + 0.004), 0.55, 0.78 - dz), (s*(w - 0.004), 0.82, 0.40 - dz), 0.012, AMBER, 'paint', depth=0.07)
        a.beam((s*0.82, 0.95, 0.68), (s*0.91, 0.99, 0.66), 0.04, DARK, 'trim')
        a.box((s*0.96, 1.00, 0.622), (0.12, 0.075, 0.008), SILVER, 'metal')
        a.box((s*0.83, 0.255, 0.04), (0.07, 0.07, 1.62), INK, 'trim')
        handle(a, K, s, 0.10, DARK)
        handle(a, K, s, -0.62, DARK)
        shut(a, K, s, 0.80)
        shut(a, K, s, -0.36)
        shut(a, K, s, -0.80, False)
        pillar(a, K, s, -0.40)
        rail(a, K, s, [-1.5, -0.8, -0.1, 0.82])
    stripes(a, [0.96, 1.3, 1.6, 1.82], K['deck'], 0.05, 0.17, YELLOW)


def sidequad(a, xf, y0, y1, z0, z1, col, mat='paint'):
    """Flat livery patch on both flanks. xf(y, z) gives the right-hand surface x including its offset."""
    for s in (-1, 1):
        quad(a, [(xf(y0, z0), y0, z0), (xf(y1, z0), y1, z0), (xf(y1, z1), y1, z1), (xf(y0, z1), y0, z1)], col, mat, s)


# ----------------------------------------------------------------------------
# Parcel 83 · panel van · 2.08 x 5.35 x 2.45
# Swept bonnet into a raked deep screen, peaked cab roof, slab cargo sides.
# ----------------------------------------------------------------------------
VAN = dict(
    name='van', ZF=1.75, ZR=-1.55, WR=0.36, R=0.415, WX=0.88, WW=0.24,
    sill=0.30, waist=0.60, sh=0.10, inset=0.05, rearglass=False,
    belt=[(-2.64, 1.25), (0.9, 1.25), (1.6, 1.16), (2.2, 1.02), (2.55, 0.90), (2.64, 0.84)],
    half=[(-2.64, 0.975), (-2.5, 0.985), (1.75, 0.985), (2.3, 0.95), (2.55, 0.88), (2.64, 0.78)],
    crown=[(0.0, 0.05)],
    roofY=[(-2.60, 2.40), (0.45, 2.40), (0.95, 2.44), (1.30, 2.40)],
    roofX=[(-2.60, 0.90), (0.45, 0.90), (1.30, 0.87)],
    gz=([-2.60, -1.0, 0.45, 0.95, 1.30], [-2.60, 0.45, 1.30], [-2.60, 0.45, 1.30]), roof2=2.42,
    sideglass=({3, 4, 5}, {2, 3}, {2, 3}),
    footR=(-2.62, -2.63), footF=(1.95, 2.05),
    z0=[-2.64, -2.5, -2.2, -0.6, 0.0, 0.6, 1.0, 2.3, 2.45, 2.55, 2.64], z1=[-2.64, -2.5, -0.4, 0.6, 2.4, 2.64],
    z2=[-2.64, -2.5, -1.5, 0.9, 1.75, 2.4, 2.64], lamp2=(0.70, 1.30), tail2=(0.95, 1.90),
    wheel=dict(rim=ZINC, barrel=DARK, spokes=4, sw=0.09),
)


def van(a, lod):
    K = shell(a, lod, VAN)
    if lod == 2:
        return
    def xf(off):
        return lambda y, z: 0.935 - 0.035 * (y - 1.252) / 1.058 + off
    # nose and bumpers, plates
    pair(a, (0.52, 0.70, 2.648), (0.26, 0.13, 0.02), CREAM, 'lamp')
    a.box((0, 0.42, 2.62), (1.70, 0.20, 0.10), INK, 'rubber', 0.03 if lod == 0 else 0.0)
    a.box((0, 0.42, -2.63), (2.00, 0.20, 0.09), INK, 'rubber', 0.03 if lod == 0 else 0.0)
    a.box((0, 0.42, 2.674), (0.50, 0.11, 0.012), CREAM, 'mark')
    a.box((0, 0.65, -2.666), (0.50, 0.11, 0.012), YELLOW, 'mark')
    # double back doors, vertical corner lamps, tall mirrors, side rub strips
    pair(a, (0.44, 1.40, -2.645), (0.84, 1.70, 0.03), 'paint', 'auto')
    pair(a, (0.90, 1.50, -2.625), (0.06, 0.44, 0.04), LAMPRED, 'tail')
    pair(a, (1.09, 1.55, 1.55), (0.08, 0.26, 0.12), INK, 'trim')
    pair(a, (0.99, 0.66, 0.10), (0.03, 0.14, 2.16), INK, 'rubber')
    sidequad(a, xf(0.015), 1.40, 2.15, -2.35, 0.25, 'paintDark', 'auto')      # long recessed cargo panel
    sidequad(a, xf(0.03), 1.50, 2.05, -1.30, -0.70, AMBER)                    # parcel emblem
    if lod == 1:
        return

    # nose: bezels, indicators, three slots, badge, lower slot in the bumper
    pair(a, (0.52, 0.70, 2.64), (0.32, 0.18, 0.02), DARK, 'trim')
    pair(a, (0.69, 0.70, 2.642), (0.05, 0.13, 0.025), AMBER, 'mark')
    for y in (0.64, 0.70, 0.76):
        a.box((0, y, 2.644), (0.56, 0.03, 0.012), INK, 'trim')
    a.box((0, 0.80, 2.63), (0.12, 0.05, 0.02), SILVER, 'metal')
    a.box((0, 0.36, 2.672), (1.10, 0.04, 0.008), DARK, 'trim')
    # parcel ribbon and speed stripes on the emblem panel
    sidequad(a, xf(0.045), 1.50, 2.05, -1.04, -0.96, CREAM)
    sidequad(a, xf(0.045), 1.74, 1.81, -1.30, -0.70, CREAM)
    for y in (1.56, 1.68):
        sidequad(a, xf(0.03), y, y + 0.06, -0.62, 0.20, AMBER)
    # back doors: split, windows, hinges, handle, amber lamp tops, step
    a.box((0, 1.40, -2.655), (0.03, 1.66, 0.012), DARK, 'trim')
    pair(a, (0.44, 1.86, -2.662), (0.56, 0.40, 0.008), GLASS, 'window')
    for y in (0.75, 1.40, 2.05):
        pair(a, (0.845, y, -2.665), (0.035, 0.09, 0.02), SILVER, 'metal')
    a.box((0.06, 1.30, -2.668), (0.03, 0.20, 0.02), SILVER, 'metal')
    pair(a, (0.90, 1.76, -2.625), (0.06, 0.08, 0.042), AMBER, 'mark')
    pair(a, (0.90, 1.25, -2.625), (0.06, 0.06, 0.042), CREAM, 'mark')
    a.box((0, 0.535, -2.63), (1.20, 0.03, 0.10), SILVER, 'metal')
    a.box((0, 2.30, -2.64), (0.30, 0.03, 0.012), RED, 'tail')

    wiper(a, K['screen'], 0.50, 0.03, 0.04, 0.10)
    wiper(a, K['screen'], -0.10, 0.03, -0.56, 0.10)
    gasket(a, K['screen'], K['screenB'], K['screenT'])
    for s in (-1, 1):
        a.beam((s*0.96, 1.42, 1.55), (s*1.07, 1.50, 1.55), 0.035, DARK, 'trim')
        a.beam((s*0.95, 1.68, 1.55), (s*1.07, 1.62, 1.55), 0.035, DARK, 'trim')
        a.box((s*1.09, 1.55, 1.486), (0.06, 0.22, 0.008), SILVER, 'metal')
        a.box((s*0.955, 0.36, 0.10), (0.05, 0.12, 2.10), INK, 'rubber')               # sill moulding
        for z in (-0.7, -0.2, 0.3, 0.8):
            a.box((s*1.008, 0.66, z), (0.012, 0.10, 0.20), DARK, 'rubber')           # moulding texture pads
        a.box((s*0.99, 0.66, -2.36), (0.03, 0.14, 0.50), INK, 'rubber')
        a.beam((s*0.945, 1.262, -1.0), (s*0.945, 1.262, 0.40), 0.03, DARK, 'trim')    # sliding door track
        handle(a, K, s, 0.62, DARK)
        handle(a, K, s, -0.80, DARK)
        shut(a, K, s, 1.22, False)
        shut(a, K, s, 0.45)
        shut(a, K, s, -0.95)
        pillar(a, K, s, 0.47, 0.12)
        rail(a, K, s, [0.45, 0.95, 1.6, 1.93])


# ----------------------------------------------------------------------------
# Harbour Cab · high-roof city taxi · 1.93 x 4.68 x 1.69
# Tall slope-sided bonnet, upright glass, solid rear quarters, amber roof box.
# ----------------------------------------------------------------------------
TAXI = dict(
    name='taxi', ZF=1.45, ZR=-1.40, WR=0.33, R=0.375, WX=0.83, WW=0.21,
    sill=0.22, waist=0.54, sh=0.10, inset=0.07, fl=0.04,
    belt=[(-2.30, 0.86), (-2.2, 0.96), (-1.4, 0.98), (0.9, 0.98), (1.3, 0.96), (2.0, 0.90), (2.22, 0.84), (2.30, 0.78)],
    half=[(-2.30, 0.80), (-2.2, 0.88), (-1.4, 0.915), (1.45, 0.915), (2.0, 0.86), (2.2, 0.78), (2.30, 0.68)],
    crown=[(1.0, 0.05), (1.4, 0.10), (2.2, 0.10), (2.3, 0.06)],
    roofY=[(-1.75, 1.48), (-1.3, 1.55), (-0.4, 1.56), (0.3, 1.54), (0.6, 1.48)],
    roofX=[(-1.75, 0.72), (-0.4, 0.76), (0.6, 0.73)],
    gz=([-1.75, -1.3, -0.4, 0.3, 0.6], [-1.75, -0.4, 0.6], [-1.75, 0.6]), roof2=1.54,
    footR=(-2.02, -2.08), footF=(0.92, 1.00),
    z0=[-2.30, -2.2, -2.0, -0.6, 0.0, 0.6, 0.95, 2.0, 2.12, 2.22, 2.30], z1=[-2.30, -2.2, -0.3, 0.5, 2.1, 2.30],
    z2=[-2.30, -2.2, -1.4, 0.9, 1.45, 2.1, 2.30], lamp2=(0.60, 1.20), tail2=(0.68, 1.40),
    wheel=dict(rim=SILVER, barrel=DARK, spokes=8, sw=0.05),
)


def taxi(a, lod):
    K = shell(a, lod, TAXI)
    # amber roof box on a dark plinth (all detail levels)
    a.box((0, 1.63, 0.10), (0.44, 0.11, 0.16), AMBER, 'lamp')
    if lod == 2:
        return
    a.box((0, 1.565, 0.10), (0.50, 0.03, 0.20), DARK, 'trim')
    n = 12 if lod == 0 else 8
    for s in (-1, 1):
        a.tube((s*0.50, 0.60, 2.27), (s*0.50, 0.60, 2.325), 0.08, CREAM, 'lamp', sides=n)
    pair(a, (0.64, 0.68, -2.31), (0.12, 0.22, 0.02), LAMPRED, 'tail')
    a.box((0, 0.55, 2.31), (0.46, 0.34, 0.05), SILVER, 'metal', 0.018 if lod == 0 else 0.0)   # rounded grille shell
    a.box((0, 0.55, 2.337), (0.38, 0.26, 0.008), INK, 'trim')
    a.box((0, 0.33, 2.30), (1.56, 0.09, 0.08), SILVER, 'metal', 0.02 if lod == 0 else 0.0)
    a.box((0, 0.34, -2.30), (1.70, 0.09, 0.08), SILVER, 'metal', 0.02 if lod == 0 else 0.0)
    a.box((0, 0.30, 2.345), (0.50, 0.11, 0.012), CREAM, 'mark')
    a.box((0, 0.60, -2.314), (0.50, 0.11, 0.012), YELLOW, 'mark')
    pair(a, (0.99, 1.05, 0.80), (0.12, 0.09, 0.06), INK, 'trim')
    if lod == 1:
        return

    # nose: chrome lamp rings, grille bars, sidelights, bonnet mascot strip
    for s in (-1, 1):
        a.tube((s*0.50, 0.60, 2.27), (s*0.50, 0.60, 2.315), 0.095, SILVER, 'metal', sides=12)
        a.box((s*0.50, 0.46, 2.305), (0.10, 0.035, 0.014), AMBER, 'mark')
    for k in range(-3, 4):
        a.box((0.05*k, 0.55, 2.343), (0.012, 0.26, 0.006), SILVER, 'metal')
    a.box((0, 0.745, 2.30), (0.05, 0.05, 0.03), SILVER, 'metal')
    bz = [1.10, 1.6, 2.1, 2.27]
    for z0, z1 in zip(bz, bz[1:]):
        a.beam((0, K['deck'](0, z0) + 0.004, z0), (0, K['deck'](0, z1) + 0.004, z1), 0.02, SILVER, 'metal')
    # tail: lamp bezels, amber tops, plate recess, boot handle, single pipe
    pair(a, (0.64, 0.68, -2.302), (0.16, 0.27, 0.012), SILVER, 'metal')
    pair(a, (0.64, 0.765, -2.312), (0.12, 0.05, 0.02), AMBER, 'mark')
    pair(a, (0.64, 0.59, -2.312), (0.12, 0.035, 0.02), CREAM, 'mark')
    a.box((0, 0.60, -2.303), (0.58, 0.16, 0.012), DARK, 'trim')
    a.box((0, 0.72, -2.306), (0.20, 0.025, 0.02), SILVER, 'metal')
    a.tube((-0.50, 0.25, -2.20), (-0.50, 0.25, -2.34), 0.03, SILVER, 'metal', sides=8)
    a.tube((-0.50, 0.25, -2.24), (-0.50, 0.25, -2.343), 0.021, INK, 'matte', sides=8)

    gasket(a, K['rear'], K['rearB'], K['rearT'], SILVER, 'metal')
    gasket(a, K['screen'], K['screenB'], K['screenT'], SILVER, 'metal')
    wiper(a, K['screen'], 0.46, 0.04, 0.04, 0.12)
    wiper(a, K['screen'], -0.10, 0.04, -0.54, 0.12)
    for s in (-1, 1):
        a.beam((s*0.86, 1.00, 0.82), (s*0.94, 1.04, 0.80), 0.035, DARK, 'trim')
        a.box((s*0.99, 1.05, 0.768), (0.10, 0.07, 0.008), SILVER, 'metal')
        a.box((s*0.875, 0.25, 0.02), (0.06, 0.05, 1.86), INK, 'trim')                     # running board
        handle(a, K, s, -0.05)
        handle(a, K, s, -0.85)
        shut(a, K, s, 0.86)
        shut(a, K, s, -0.18)
        shut(a, K, s, -0.93, False)
        pillar(a, K, s, -0.18, 0.09)
        rail(a, K, s, [-1.75, -1.0, -0.2, 0.6, 0.9], SILVER, 'metal')


# ----------------------------------------------------------------------------
# Division 6 · road policing estate · 1.97 x 4.75 x 1.54
# Long estate roof, checker flanks, chevron tailgate, blue and pale lightbar.
# ----------------------------------------------------------------------------
LUMI, ROYAL, CHEVRED, STROBE, STROBEPALE = 0xD8EE2A, 0x1746A2, 0xE8281E, 0x2A6CFF, 0xDCE8F4
PATROL = dict(
    name='patrol', ZF=1.45, ZR=-1.42, WR=0.335, R=0.38, WX=0.845, WW=0.235,
    sill=0.19, waist=0.50, sh=0.10, inset=0.09,
    belt=[(-2.33, 0.86), (-2.25, 0.93), (-1.42, 0.94), (0.0, 0.90), (0.9, 0.88), (1.6, 0.82), (2.2, 0.70), (2.33, 0.64)],
    half=[(-2.33, 0.80), (-2.22, 0.88), (-1.42, 0.93), (0.0, 0.915), (1.45, 0.93), (1.9, 0.90), (2.2, 0.82), (2.33, 0.70)],
    crown=[(0.0, 0.05)],
    roofY=[(-1.95, 1.38), (-1.2, 1.42), (-0.3, 1.43), (0.1, 1.41), (0.4, 1.36)],
    roofX=[(-1.95, 0.60), (-0.3, 0.64), (0.4, 0.60)],
    gz=([-1.95, -1.2, -0.3, 0.1, 0.4], [-1.95, -0.3, 0.4], [-1.95, 0.4]), roof2=1.41,
    footR=(-2.22, -2.27), footF=(1.00, 1.08),
    z0=[-2.33, -2.25, -2.05, -0.6, 0.0, 0.5, 0.9, 2.0, 2.12, 2.22, 2.33], z1=[-2.33, -2.25, -0.3, 0.5, 2.1, 2.33],
    z2=[-2.33, -2.25, -1.4, 0.9, 1.45, 2.1, 2.33], lamp2=(0.55, 1.22), tail2=(0.70, 1.52),
    wheel=dict(rim=ZINC, barrel=DARK, spokes=5, sw=0.07),
)


# Group 72 · road policing estate. Splice over patrol() in art/Models/motors.py, below the PATROL dictionary.
# Uses that file's own names (shell, table, pair, shut, PAINT, LUMI, ROYAL, STROBE ...). New names all start patrol_.


def patrol_split(poly, f):
    """Cut a convex polygon where f(p) = 0. Returns (part below, part above), None for an empty part. Points within
    4 mm of the cut count as on it, so a cut never leaves a sliver."""
    near, far, e = [], [], 0.004
    for p, q in zip(poly, poly[1:] + poly[:1]):
        d, g = f(p), f(q)
        if d < e:
            near.append(p)
        if d > -e:
            far.append(p)
        if d*g < 0 and min(abs(d), abs(g)) >= e:
            t = d / (d - g)
            m = tuple(u + (v - u)*t for u, v in zip(p, q))
            near.append(m)
            far.append(m)
    near = near if len(near) > 2 and min(f(p) for p in near) <= -e else None
    far = far if len(far) > 2 and max(f(p) for p in far) >= e else None
    return (near, far) if near or far else (poly, None)                        # a scrap lying along the cut is kept whole


def patrol_slice(poly, cuts):
    """All the pieces of a polygon after a list of cuts."""
    parts = [poly]
    for f in cuts:
        parts = [q for p in parts for q in patrol_split(p, f) if q]
    return parts


def patrol_mid(poly):
    return tuple(sum(p[k] for p in poly) / len(poly) for k in range(3))


def patrol_normal(poly):
    n = [0.0, 0.0, 0.0]
    for p, q in zip(poly, poly[1:] + poly[:1]):
        n[0] += (p[1] - q[1])*(p[2] + q[2])
        n[1] += (p[2] - q[2])*(p[0] + q[0])
        n[2] += (p[0] - q[0])*(p[1] + q[1])
    d = sqrt(n[0]*n[0] + n[1]*n[1] + n[2]*n[2]) or 1.0
    return (n[0]/d, n[1]/d, n[2]/d)


def patrol_lay(a, pieces):
    """Send [(polygon, (colour, material))] as one mesh per finish."""
    groups = {}
    for poly, key in pieces:
        groups.setdefault(key, []).append(poly)
    for (col, mat), polys in groups.items():
        verts, faces = [], []
        for poly in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(poly))))
            verts += poly
        a.mesh(verts, faces, col, mat)


def patrol_solid(a, verts, faces, col, mat):
    """Convex solid with every face turned away from its middle."""
    c, out = patrol_mid(verts), []
    for f in faces:
        n, p = patrol_normal([verts[i] for i in f]), verts[f[0]]
        out.append(tuple(f) if sum(n[k]*(p[k] - c[k]) for k in range(3)) > 0 else tuple(reversed(f)))
    a.mesh(verts, out, col, mat)


def patrol_skin(a, lod):
    """Stand-in for the adapter while shell() runs. White bodywork is cut along the livery and recoloured where it lies,
    so each check is the car's own skin and wraps every corner with it. Glass, liners, wheels and lamps pass straight
    through. Checks are 465 mm long in two rows that meet at the waist crease, y 0.50."""
    belt, ZF, ZR = table(PATROL['belt']), PATROL['ZF'], PATROL['ZR']
    bright, royal, navy = (LUMI, 'paint'), (ROYAL, 'paint'), (0x10234A, 'paint')

    def check(i, row):
        return bright if (i + row) % 2 == 0 else royal

    def body(poly):
        x, y, z = patrol_mid(poly)
        nx, ny, nz = patrol_normal(poly)
        if z > 2.329:                                                          # flat nose
            return [(poly, bright if y > 0.50 else royal)]
        if z < -2.329:                                                         # flat tail, see patrol_tail
            return [(poly, PAINT if y > 0.86 else bright if y > 0.50 else (CHEVRED, 'paint'))] if lod == 2 else []
        if ny > 0.98 and y > 1.33 and lod < 2:                                 # roof: white between two checked ends
            out = []
            for p in patrol_slice(poly, [lambda q: q[2] - 0.10, lambda q: q[2] + 1.60]):
                if -1.60 < patrol_mid(p)[2] < 0.10:
                    out.append((p, PAINT))
                else:
                    for r in patrol_slice(p, [lambda q: abs(q[0]) - 0.25]):
                        out.append((r, bright if abs(patrol_mid(r)[0]) < 0.25 else royal))
            return out
        if ny > 0.88 and y < 1.0:                                              # bonnet, forward of the scuttle
            if z < 1.14:
                return [(poly, PAINT)]
            if lod == 2 and 1.45 < z < 2.10:
                return [(p, navy if abs(patrol_mid(p)[0]) < 0.45 else bright)
                        for p in patrol_slice(poly, [lambda q: abs(q[0]) - 0.45])]
            if lod < 2 and 1.45 < z < 1.865:
                return [(p, royal if abs(patrol_mid(p)[0]) > 0.53 else bright)
                        for p in patrol_slice(poly, [lambda q: abs(q[0]) - 0.53])]
            return [(poly, bright)]
        if abs(nx) < 0.5 or y > belt(z) - (0.0 if lod == 2 else 0.098) or ny > 0.80:
            return [(poly, PAINT)]                                             # shoulders, pillars, cant rails stay live white
        row = 1 if y > 0.50 else 0
        if lod == 2:                                                           # longer checks, only the upper row is cut
            if row == 0 and -1.0 < z < 0.5:
                return [(poly, bright)]
            cuts = [lambda q: q[2] - 0.1333, lambda q: q[2] + 0.6333] if row else []
            out = []
            for p in patrol_slice(poly, cuts):
                w = patrol_mid(p)[2]
                out.append((p, check(6 if w > 2.10 else 4 + int((w - 0.90)//0.7667), row)))
            return out
        cuts = [lambda q, c=c: q[2] - c for c in (-0.93, -0.465, 0.0, 0.465, 0.93)] if abs(z) < 1.05 else []
        return [(p, check(int((patrol_mid(p)[2] + 0.93)//0.465), row)) for p in patrol_slice(poly, cuts)]

    def flare(poly):
        """Arch lips carry the rows across the wheels, changing over the axle."""
        out = []
        for p in patrol_slice(poly, [lambda q: q[1] - 0.50]):
            x, y, z = patrol_mid(p)
            i = (5 if z > ZF else 4) if z > 0 else (-1 if z > ZR else -2)
            out.append((p, check(i, 1 if y > 0.50 else 0)))
        return out

    class Skin:
        def __getattr__(self, name):
            return getattr(a, name)

        def mesh(self, verts, faces, colour, material='matte', bevel=0.0):
            if (colour, material) == PAINT:
                patrol_lay(a, [piece for f in faces for piece in body([verts[i] for i in f])])
            else:
                a.mesh(verts, faces, colour, material, bevel)

        def face(self, points, colour, material='matte'):
            if (colour, material) == PAINT:
                patrol_lay(a, flare(list(points)))
            else:
                a.face(points, colour, material)

    return Skin()


def patrol_tail(a, lod):
    """The flat tail at z -2.33, retiled edge to edge: white sill and lip, yellow and red chevrons between them."""
    z, w, b = -2.33, table(PATROL['half'])(-2.33), table(PATROL['belt'])(-2.33)
    rim = [(0, 0.19), (w - 0.04, 0.19), (w, 0.50), (w - 0.012, b - 0.10), (w - 0.035, b - 0.03), (w - 0.085, b),
           (0.45*w, b + 0.038), (0, b + 0.05)]
    if lod:
        rim.pop(4)                                                             # the middle level has no shoulder break
    foot, rest = patrol_split([(x, y, z) for x, y in rim], lambda p: p[1] - 0.39)
    field, head = patrol_split(rest, lambda p: p[1] - b)
    pieces = [(foot, PAINT), (head, PAINT)]
    for k in range(7):
        band, field = patrol_split(field, lambda p: p[0] + 0.708*(p[1] - 0.39) - 0.155*(k + 1)) if k < 6 else (field, None)
        pieces.append((band, (CHEVRED if k % 2 else LUMI, 'paint')))
    patrol_lay(a, [(poly[::-1], key) for poly, key in pieces])
    patrol_lay(a, [([(-x, y, z) for x, y, z in poly], key) for poly, key in pieces])


def patrol_bar(a, lod):
    """Roof bar in four blocks, STROBE and STROBEPALE by turns from the left, so each phase lights one outer and one inner
    block and the flash leaps across the car. The ends sweep back. Top stays at y 1.535."""
    if lod == 2:
        for x, col in ((-0.285, STROBE), (0.285, STROBEPALE)):
            a.box((x, 1.4725, -0.20), (0.55, 0.125, 0.26), col, 'police')      # stands on the roof, no plinth out here
        return

    def depth(x):
        return 0.130 - 0.060*max(0.0, (abs(x) - 0.40)/0.18)

    def cell(x0, x1, col, mat, g=0.0, top=1.526):
        """Lens or fin between x0 and x1, open underneath where it sits on the plinth."""
        verts = []
        for x in (x0, x1):
            h = depth(x) + g
            side = [(1.462, h), (1.505, h - 0.012), (top, h - 0.040)] if lod == 0 else [(1.462, h), (top, h - 0.035)]
            verts += [(x, y, -0.20 + d) for y, d in side] + [(x, y, -0.20 - d) for y, d in reversed(side)]
        n = len(verts)//2
        patrol_solid(a, verts, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)] + [tuple(range(n)), tuple(range(n, 2*n))],
                     col, mat)

    if lod:
        a.box((0, 1.446, -0.20), (1.16, 0.034, 0.28), DARK, 'trim')
        for k, x in enumerate((-0.562, -0.277, 0.008, 0.293)):
            cell(x, x + 0.269, STROBEPALE if k % 2 else STROBE, 'police')
        return
    # plinth, lofted through four stations so it follows the sweep
    verts, faces = [], []
    for x in (-0.580, -0.400, 0.400, 0.580):
        side = [(1.428, depth(x) + 0.010), (1.450, depth(x) + 0.022), (1.463, depth(x) + 0.012)]
        verts += [(x, y, -0.20 + d) for y, d in side] + [(x, y, -0.20 - d) for y, d in reversed(side)]
    for i in range(3):
        faces += [(6*i + k, 6*i + (k + 1) % 6, 6*i + 6 + (k + 1) % 6, 6*i + 6 + k) for k in range(6)]
    patrol_solid(a, verts, faces + [tuple(range(6)), tuple(range(18, 24))], DARK, 'trim')
    # eight lenses, dark fins between them standing 4 mm proud, cheeks at the ends, a spine along the top
    for k in range(8):
        x = -0.562 + 0.1425*k
        cell(x, x + 0.1265, STROBEPALE if k//2 % 2 else STROBE, 'police')
        if k < 7:
            cell(x + 0.1265, x + 0.1425, DARK, 'trim', 0.004, 1.531)
    cell(-0.580, -0.562, DARK, 'trim', 0.004, 1.531)
    cell(0.562, 0.580, DARK, 'trim', 0.004, 1.531)
    a.box((0, 1.5305, -0.20), (1.124, 0.009, 0.050), DARK, 'trim')
    pair(a, (0.50, 1.43, -0.20), (0.08, 0.04, 0.22), DARK, 'trim')             # feet


def patrol_pod(a, K, s, z0, z1, lod, col):
    """Blue repeater seated on the shoulder chamfer between z0 and z1, seen from ahead, beside and above."""
    half, belt = K['half'], K['belt']

    def P(z, f, h):
        """f climbs the chamfer from its foot to its top, h stands off it."""
        return (s*(half(z) - 0.012 - 0.073*f + 0.8077*h), belt(z) - 0.10 + 0.10*f + 0.5896*h, z)

    def hump(f0, f1, q0, q1, h0, h1, i, c, mat):
        verts = [P(q0, f0, h0), P(q1, f0, h0), P(q1, f1, h0), P(q0, f1, h0),
                 P(q0 + i, f0 + 6*i, h1), P(q1 - i, f0 + 6*i, h1), P(q1 - i, f1 - 6*i, h1), P(q0 + i, f1 - 6*i, h1)]
        patrol_solid(a, verts, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], c, mat)

    if lod:
        hump(0.15, 0.90, z0, z1, 0.0, 0.045, 0.014, col, 'police')
    else:
        hump(0.08, 0.96, z0, z1, 0.0, 0.036, 0.012, DARK, 'trim')
        hump(0.22, 0.82, z0 + 0.018, z1 - 0.018, 0.030, 0.054, 0.010, col, 'police')


def patrol_board(a, belt):
    """Flat navy label board let into the bonnet. Its skirts run down into the skin all round."""
    x, zr, zf = 0.44, 1.62, 2.09
    top = [(x, belt(zr) + 0.066, zr), (-x, belt(zr) + 0.066, zr), (-x, belt(zf) + 0.066, zf), (x, belt(zf) + 0.066, zf)]
    foot = [(px*(x + 0.014)/x, py - 0.055, pz + (0.014 if pz == zf else -0.014)) for px, py, pz in top]
    patrol_solid(a, top + foot, [(0, 1, 2, 3), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0x10234A, 'paint')


def patrol(a, lod):
    """Division 6 road policing estate.

    Label patches, car metres. "out" is the outward normal, "right" the reading direction. Lift labels 6 to 10 mm.
      bonnet  centre (0, 0.835, 1.855)          usable 0.84 x 0.44, flat navy board, levels 0 and 1
              out (0, 0.981, 0.196), an 11.3 degree fall to the nose; right +X, tops of the letters towards the screen
      tail    centre (0, 0.50, -2.350)          usable 0.78 x 0.10, royal blue, out -Z, right -X (unchanged)
      doors   centre (+-0.912, 0.645, 0.232)    usable 0.42 x 0.24, royal check on each front door, no shut line
              out +-X leaning 2 degrees up; right -Z on the +X side, +Z on the -X side
    Lights, all 'police'. STROBE is the left of each pair, STROBEPALE the right.
      bar         blocks centred x -0.4275 S, -0.1425 P, 0.1425 S, 0.4275 P at (y 1.494, z -0.20), each 0.27 x 0.064 x 0.26
      shoulders   (+-0.864, 0.722, 2.01) nose, (+-0.880, 0.915, -2.12) tail
      grille      (+-0.12, 0.55, 2.349)
      mirrors     (+-1.00, 0.965, 0.824) level 0 only
      tail panel  (+-0.72, 0.555, -2.346) level 0 only
    """
    K = shell(patrol_skin(a, lod), lod, PATROL)
    half, belt = K['half'], K['belt']
    patrol_bar(a, lod)
    if lod == 2:
        return
    patrol_tail(a, lod)
    patrol_board(a, belt)
    for s, col in ((-1, STROBE), (1, STROBEPALE)):
        patrol_pod(a, K, s, 1.93, 2.09, lod, col)
        patrol_pod(a, K, s, -2.20, -2.04, lod, col)
        a.box((s*0.12, 0.55, 2.338), (0.09, 0.044, 0.022), col, 'police')
    a.box((0, 0.50, -2.34), (0.80, 0.12, 0.02), ROYAL, 'paint')               # flat panel for POLICE
    # lamps, bumpers, plates, mirrors
    pair(a, (0.46, 0.55, 2.338), (0.30, 0.08, 0.02), CREAM, 'lamp')
    pair(a, (0.705, 0.72, -2.34), (0.13, 0.22, 0.02), LAMPRED, 'tail')
    a.box((0, 0.30, 2.335), (1.10, 0.14, 0.02), INK, 'trim')
    a.box((0, 0.30, -2.32), (1.60, 0.18, 0.07), INK, 'trim', 0.02 if lod == 0 else 0.0)
    a.box((0, 0.43, 2.338), (0.50, 0.11, 0.016), CREAM, 'mark')
    a.box((0, 0.31, -2.36), (0.50, 0.11, 0.012), YELLOW, 'mark')
    pair(a, (1.00, 0.98, 0.78), (0.15, 0.10, 0.07), 'paint', 'auto', 0.015 if lod == 0 else 0.0)
    if lod == 1:
        return

    # nose: bezels, grille slot round the repeaters, splitter, bonnet emblem blank
    pair(a, (0.46, 0.55, 2.33), (0.36, 0.13, 0.02), DARK, 'trim')
    pair(a, (0.635, 0.55, 2.336), (0.04, 0.08, 0.022), AMBER, 'mark')
    a.box((0, 0.55, 2.336), (0.44, 0.07, 0.014), INK, 'trim')
    a.box((0, 0.205, 2.31), (1.40, 0.04, 0.10), INK, 'trim')
    a.box((0, 0.61, 2.335), (0.07, 0.03, 0.012), SILVER, 'metal')
    # tail: bezels, amber and reverse sections, strobes under the lamps, exhaust. Repeaters in the mirror faces
    pair(a, (0.705, 0.72, -2.332), (0.17, 0.27, 0.012), DARK, 'trim')
    pair(a, (0.705, 0.805, -2.342), (0.13, 0.05, 0.02), AMBER, 'mark')
    pair(a, (0.705, 0.63, -2.342), (0.13, 0.035, 0.02), CREAM, 'mark')
    for s, col in ((-1, STROBE), (1, STROBEPALE)):
        a.box((s*0.72, 0.555, -2.338), (0.12, 0.03, 0.016), col, 'police')
        a.box((s*1.00, 0.965, 0.816), (0.09, 0.030, 0.016), col, 'police')
    a.tube((0.50, 0.22, -2.24), (0.50, 0.22, -2.365), 0.035, SILVER, 'metal', sides=8)
    a.tube((0.50, 0.22, -2.28), (0.50, 0.22, -2.368), 0.025, INK, 'matte', sides=8)
    # roof aerials
    a.tube((0.25, 1.42, -1.45), (0.25, 1.53, -1.52), 0.008, DARK, 'trim', sides=5)
    a.box((0, 1.432, -1.0), (0.05, 0.03, 0.12), DARK, 'trim')

    gasket(a, K['rear'], K['rearB'], K['rearT'])
    heater(a, K['rear'], K['rearB'], K['rearT'], 4)
    wiper(a, K['rear'], 0.03, 0.08, 0.36, 0.30)
    wiper(a, K['screen'], 0.44, 0.04, 0.03, 0.11)
    wiper(a, K['screen'], -0.10, 0.04, -0.52, 0.11)
    for s in (-1, 1):
        a.beam((s*0.86, 0.93, 0.80), (s*0.95, 0.97, 0.78), 0.04, DARK, 'trim')
        a.box((s*1.00, 0.98, 0.742), (0.12, 0.075, 0.008), SILVER, 'metal')
        a.box((s*0.885, 0.205, 0.0), (0.06, 0.07, 1.80), INK, 'trim')
        for z in (0.10, -0.72):
            a.box((s*(half(z) - 0.02), belt(z) - 0.06, z), (0.022, 0.026, 0.13), DARK, 'trim')
        shut(a, K, s, 0.82)
        shut(a, K, s, -0.30)
        pillar(a, K, s, -0.32)
        pillar(a, K, s, -1.25, 0.07)
        rail(a, K, s, [-1.95, -1.0, -0.1, 0.9])


# ----------------------------------------------------------------------------
# Atlas Freight · cab-over box lorry · 2.34 x 7.20 x 3.22
# Tall raked cab over the front axle, ladder chassis, pale ribbed box body.
# ----------------------------------------------------------------------------
def truck(a, lod):
    a.asset('truck', lod)
    ZF, ZR, WR, R = 2.35, -2.00, 0.50, 0.58
    PALE, RIB, DOOR = 0xE4D7B6, 0xD3C5A2, 0xEFE6CC

    def low(z):
        d = abs(z - ZF)
        if lod < 2 and d <= R + 1e-6:
            return WR + sqrt(max(0.0, R*R - d*d))
        return 0.70

    keep = (0, 1, 2, 3, 4, 5) if lod < 2 else (0, 2, 3, 5)
    def cut(pts):
        return ring([pts[i] for i in keep])
    def cabring(z):
        return cut([(1.10, low(z), z), (1.14, 1.25, z), (1.14, 1.85, z), (1.08, 2.62, z), (1.00, 2.70, z), (0, 2.72, z)])
    if lod == 2:
        zs = [1.50]
    else:
        n = 10 if lod == 0 else 4
        zs = sorted(([1.50, 1.62] if lod == 0 else [1.50]) + [ZF - R - 0.035, ZF + R + 0.035]
                    + [ZF + R*cos(pi*k/n) for k in range(n + 1)])
    # the last two rings rake the screen back and cut the front corners
    shoulder = cut([(1.10, 0.70, 3.38), (1.14, 1.25, 3.40), (1.14, 1.85, 3.40), (1.08, 2.62, 3.08), (1.00, 2.70, 3.02), (0, 2.72, 3.00)])
    face = cut([(1.00, 0.70, 3.50), (1.04, 1.25, 3.52), (1.04, 1.85, 3.52), (0.98, 2.62, 3.20), (0.92, 2.70, 3.12), (0, 2.72, 3.10)])
    gband = 2 if lod < 2 else 1

    def glazing(i, j):
        if j != gband:
            return PAINT
        if lod == 2:
            return (GLASS, 'window') if i == 1 else PAINT
        if i >= len(zs) - 1 or (zs[i] + zs[i + 1]) / 2 > 2.0:
            return (GLASS, 'window')
        return PAINT
    loft(a, [cabring(z) for z in zs] + [shoulder, face], glazing, cap0=PAINT)
    m = len(face)
    for j in range(m // 2):
        pts = []
        for p in (face[j], face[j + 1], face[m - 2 - j], face[m - 1 - j]):
            if p not in pts:
                pts.append(p)
        a.face(pts, GLASS if j == gband else 'paint', 'window' if j == gband else 'auto')

    # roof fairing, box body, chassis
    prism(a, [(2.70, 1.56), (3.20, 1.62), (3.20, 1.80), (2.72, 3.00)], -1.0, 1.0, 'paint', 'auto')
    a.box((0, 2.175, -1.08), (2.28, 2.05, 4.96), PALE, 'paint')
    a.box((0, 1.04, -1.08), (1.00, 0.22, 4.90), DARK, 'trim')
    if lod == 2:
        a.box((0, 0.84, 3.525), (1.90, 0.14, 0.02), CREAM, 'lamp')
        a.box((0, 0.98, -3.565), (1.90, 0.12, 0.02), LAMPRED, 'tail')
        pair(a, (0.98, WR, ZF), (0.32, 2*WR, 1.8*WR), TYRE, 'rubber')
        pair(a, (0.89, WR, ZR), (0.50, 2*WR, 1.8*WR), TYRE, 'rubber')
        return
    pair(a, (0.42, 0.82, -0.45), (0.10, 0.22, 6.10), STEEL, 'metal')            # ladder rails

    for s in (-1, 1):
        arch(a, ZF, WR, R, 1.14, s, 10 if lod == 0 else 4, lod, 0.025, 0.05)
    # front: bumper with lamps and plate, grille. rear: frame, lamps, plate, doors, red border, underrun
    a.box((0, 0.82, 3.53), (2.24, 0.36, 0.12), INK, 'trim', 0.03 if lod == 0 else 0.0)
    pair(a, (0.80, 0.84, 3.594), (0.34, 0.14, 0.012), CREAM, 'lamp')
    a.box((0, 0.82, 3.596), (0.50, 0.11, 0.012), CREAM, 'mark')
    a.box((0, 1.48, 3.525), (1.50, 0.34, 0.02), INK, 'trim')
    a.box((0, 0.98, -3.50), (2.10, 0.20, 0.10), DARK, 'trim')
    pair(a, (0.80, 0.98, -3.556), (0.30, 0.12, 0.012), LAMPRED, 'tail')
    a.box((0, 0.98, -3.556), (0.50, 0.11, 0.012), YELLOW, 'mark')
    pair(a, (0.565, 2.17, -3.57), (1.09, 1.96, 0.02), DOOR, 'paint')
    a.box((0, 3.17, -3.572), (2.28, 0.05, 0.024), RED, 'mark')
    a.box((0, 1.18, -3.572), (2.28, 0.05, 0.024), RED, 'mark')
    pair(a, (1.115, 2.175, -3.572), (0.05, 1.94, 0.024), RED, 'mark')
    a.box((0, 0.56, -3.50), (2.20, 0.12, 0.08), CREAM, 'paint')
    # mirrors, mudguards, tanks, livery
    pair(a, (1.26, 2.15, 3.22), (0.05, 0.44, 0.16), INK, 'trim')
    pair(a, (0.90, 1.07, -2.00), (0.54, 0.04, 1.30), INK, 'trim')
    a.tube((-0.80, 0.72, 0.20), (-0.80, 0.72, 1.00), 0.16, SILVER, 'metal', sides=10 if lod == 0 else 6)
    a.box((0.80, 0.70, 0.50), (0.46, 0.42, 1.00), ZINC, 'metal', 0.04 if lod == 0 else 0.0)
    flat = lambda off: (lambda y, z: 1.14 + off)
    sidequad(a, flat(0.015), 1.70, 2.90, -2.30, 0.20, CREAM)                    # flat lettering panel
    sidequad(a, flat(0.030), 1.62, 1.70, -2.30, 0.20, 'paint', 'auto')
    x = 1.17
    for s in (-1, 1):                                                           # triangular mountain mark
        quad(a, [(x, 1.75, -2.20), (x, 2.45, -1.71), (x, 2.45, -1.29), (x, 1.75, -0.80)], 'paint', 'auto', s)
        quad(a, [(x, 2.45, -1.71), (x, 2.75, -1.50), (x, 2.45, -1.29)], SILVER, 'paint', s)
        quad(a, [(x, 1.75, -0.80), (x, 2.35, -0.35), (x, 1.75, 0.10)], STEEL, 'paint', s)
    wheels = (('frontL', -1, ZF, 0.98, 0.32), ('frontR', 1, ZF, 0.98, 0.32),
              ('rearL', -1, ZR, 0.89, 0.50), ('rearR', 1, ZR, 0.89, 0.50))
    for name, s, z, wx, ww in wheels:
        a.part(name, (s*wx, WR, z))
        wheel(a, (s*wx, WR, z), s, WR, ww, lod, rim=ZINC, barrel=DARK, spokes=8, sw=0.08)
    a.part('body', (0, 0, 0))
    if lod == 1:
        return

    # corrugated box sides: ribs and cant rails
    for s in (-1, 1):
        for z in (-3.40, -3.10, -2.80, -2.50, 0.40, 0.70, 1.00, 1.30):
            a.box((s*1.148, 2.175, z), (0.016, 1.90, 0.06), RIB, 'paint')
        for y in (1.21, 3.14):
            a.box((s*1.15, y, -1.08), (0.02, 0.08, 4.96), RIB, 'paint')
    # rear doors: split, lock bars, hinges, underrun ends and hangers, flaps
    a.box((0, 2.17, -3.576), (0.02, 1.96, 0.012), DARK, 'trim')
    for x in (-0.84, -0.30, 0.30, 0.84):
        a.tube((x, 1.25, -3.585), (x, 3.10, -3.585), 0.015, SILVER, 'metal', sides=6)
        a.box((x, 1.90, -3.59), (0.10, 0.03, 0.016), SILVER, 'metal')
    for y in (1.45, 2.17, 2.90):
        pair(a, (1.075, y, -3.584), (0.06, 0.10, 0.016), SILVER, 'metal')
    pair(a, (0.95, 0.56, -3.542), (0.30, 0.12, 0.008), RED, 'mark')
    pair(a, (0.58, 0.98, -3.556), (0.10, 0.12, 0.012), AMBER, 'mark')
    for s in (-1, 1):
        a.beam((s*0.42, 0.74, -3.44), (s*0.42, 0.58, -3.49), 0.06, DARK, 'trim')
        for z in (-2.66, -1.34):
            a.box((s*0.90, 0.84, z), (0.54, 0.46, 0.03), INK, 'rubber')
        a.box((s*1.10, 0.66, -0.25), (0.04, 0.10, 2.10), SILVER, 'metal')       # side underrun rail
    for z in (-3.0, -1.2, 0.0, 1.2):
        a.box((0, 0.82, z), (0.84, 0.12, 0.08), STEEL, 'metal')                 # cross-members
    # cab: grille slats, badge, visor, screen trim, wipers, steps, doors, grab rails, mirror arms
    for y in (1.38, 1.48, 1.58):
        a.box((0, y, 3.538), (1.40, 0.03, 0.008), SILVER, 'metal')
    a.box((0, 1.74, 3.528), (0.16, 0.06, 0.02), SILVER, 'metal')
    a.box((0, 2.66, 3.19), (1.90, 0.05, 0.16), INK, 'trim')
    pair(a, (0.50, 0.84, 3.594), (0.10, 0.10, 0.012), AMBER, 'mark')
    scr = pane((1.85, 3.52, 0.0, 0.0), (2.62, 3.20, 0.0, 0.0))
    gasket(a, scr, 1.02, 0.96)
    wiper(a, scr, 0.60, 0.04, 0.08, 0.12)
    wiper(a, scr, -0.08, 0.04, -0.60, 0.12)
    for s in (-1, 1):
        a.beam((s*1.05, 1.85, 3.50), (s*0.99, 2.62, 3.185), 0.07, 'paint', 'auto', depth=0.05)   # A pillar
        a.box((s*1.125, 0.94, 3.18), (0.03, 0.40, 0.30), INK, 'trim')
        for y in (0.76, 0.98):
            a.box((s*1.135, y, 3.18), (0.06, 0.03, 0.28), SILVER, 'metal')
        a.box((s*1.143, 1.55, 2.02), (0.008, 0.60, 0.012), DARK, 'trim')
        a.box((s*1.143, 1.55, 3.02), (0.008, 0.60, 0.012), DARK, 'trim')
        a.box((s*1.15, 1.72, 2.16), (0.022, 0.03, 0.14), SILVER, 'metal')
        a.tube((s*1.155, 1.30, 1.64), (s*1.155, 2.30, 1.64), 0.014, SILVER, 'metal', sides=6)
        a.beam((s*1.13, 2.34, 3.30), (s*1.25, 2.32, 3.24), 0.03, DARK, 'trim')
        a.beam((s*1.13, 1.96, 3.34), (s*1.25, 1.98, 3.24), 0.03, DARK, 'trim')
        a.box((s*1.26, 2.15, 3.136), (0.035, 0.40, 0.008), SILVER, 'metal')


CARS = [hatch, coupe, classic, rally, van, taxi, patrol, truck]


def create(a):
    for car in CARS:
        for lod in (0, 1, 2):
            car(a, lod)
