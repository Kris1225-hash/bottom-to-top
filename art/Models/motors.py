"""Bottom to Top · group 1 · motors.  Game axes: +X right, +Y up, +Z nose, metres.

Section 1: shared helpers and the Midge GT (asset 'hatch'), LOD 0/1/2.
Bodies are lofted from explicit cross-sections so arches are real cutouts in
the skin and the shoulder, bonnet crown and roof catch their own highlights.
"""
from math import cos, sin, sqrt, pi, tau

INK, DARK, STEEL = 0x101D28, 0x1D232B, 0x344754
TYRE, SILVER, GLASS = 0x14181D, 0xB7C8CD, 0x234457
CREAM, AMBER, YELLOW, RED, DEEPRED = 0xF4EFE2, 0xF4A12C, 0xFECB4E, 0xD8422A, 0x9A1F1C
PAINT = ('paint', 'auto')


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


def wheel(a, c, s, r, w, lod, rim=SILVER, barrel=STEEL, spokes=5):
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
                   (x, c[1] + 0.62*r*cos(t), c[2] + 0.62*r*sin(t)), 0.02, rim, 'metal', depth=0.06)
        a.tube((c[0] + s*(h - 0.055), c[1], c[2]), (c[0] + s*(h - 0.012), c[1], c[2]), 0.05, rim, 'metal', sides=8)


def arch(a, zc, wr, R, w, s, n, lod):
    """Flared, faceted wheel-arch lip with a dark liner. w = body half width at the axle."""
    xo, xi, xin = w + 0.045, w - 0.04, w - 0.30
    ts = [-0.2] + [pi * k / n for k in range(n + 1)] + [pi + 0.2]
    def P(r, t, x):
        return (x, wr + r*sin(t), zc + r*cos(t))
    for t0, t1 in zip(ts, ts[1:]):
        quad(a, [P(R, t0, xo), P(R, t1, xo), P(R + 0.055, t1, xo), P(R + 0.055, t0, xo)], 'paint', 'auto', s)
        quad(a, [P(R + 0.055, t0, xo), P(R + 0.055, t1, xo), P(R + 0.10, t1, xi + 0.02), P(R + 0.10, t0, xi + 0.02)], 'paint', 'auto', s)
        quad(a, [P(R, t0, xo), P(R, t0, xin), P(R, t1, xin), P(R, t1, xo)], INK, 'matte', s)
        if lod == 0:
            quad(a, [(xin, wr, zc), P(R, t1, xin), P(R, t0, xin)], INK, 'matte', s)
    if lod == 0:
        t = ts[0]
        quad(a, [P(R, t, xo), P(R + 0.055, t, xo), P(R + 0.10, t, xi + 0.02), P(R, t, xi)], 'paint', 'auto', s)
        t = ts[-1]
        quad(a, [P(R, t, xi), P(R + 0.10, t, xi + 0.02), P(R + 0.055, t, xo), P(R, t, xo)], 'paint', 'auto', s)


# ----------------------------------------------------------------------------
# Midge GT · hot hatch · 1.85 x 3.94 x 1.57
# ----------------------------------------------------------------------------
def hatch(a, lod):
    a.asset('hatch', lod)
    ZF, ZR, WR, R, WX, WW = 1.22, -1.20, 0.31, 0.365, 0.79, 0.215
    belt = table([(-1.94, 0.86), (-1.87, 0.92), (-1.2, 0.92), (0.0, 0.88), (0.8, 0.86),
                  (1.5, 0.80), (1.87, 0.70), (1.94, 0.66)])
    half = table([(-1.94, 0.72), (-1.87, 0.80), (-1.6, 0.865), (-1.2, 0.875), (0.0, 0.865), (0.8, 0.872),
                  (1.22, 0.875), (1.5, 0.87), (1.76, 0.83), (1.87, 0.77), (1.94, 0.66)])

    def low(z):
        if lod < 2:
            for zc in (ZF, ZR):
                d = abs(z - zc)
                if d <= R + 1e-6:
                    return WR + sqrt(max(0.0, R*R - d*d))
        return 0.20

    def profile(z):
        w, b, y0 = half(z), belt(z), low(z)
        d = b + 0.05
        p2 = b - 0.10
        p1 = min(max(0.50, y0 + 0.015), p2 - 0.012)
        pts = [(w - 0.04, y0, z), (w, p1, z), (w - 0.012, p2, z), (w - 0.035, b - 0.03, z),
               (w - 0.085, b, z), (0.45*w, d - 0.012, z), (0, d, z)]
        keep = (0, 1, 2, 3, 4, 5, 6) if lod == 0 else (0, 1, 2, 4, 5, 6) if lod == 1 else (0, 1, 4, 6)
        return ring([pts[i] for i in keep])

    # lower body: stations sit on the arch facets so the cutouts are true
    if lod == 2:
        zs = [-1.94, -1.86, -1.0, 0.8, 1.6, 1.94]
    else:
        n = 10 if lod == 0 else 4
        zs = [-1.94, -1.87, 1.94] + ([-1.74, -0.3, 0.25, 1.76, 1.87] if lod == 0 else [0.0, 1.80])
        for zc in (ZF, ZR):
            zs += [zc - R - 0.035, zc + R + 0.035] + [zc + R*cos(pi*k/n) for k in range(n + 1)]
        zs.sort()
    loft(a, [profile(z) for z in zs], lambda i, j: PAINT, cap0=PAINT, cap1=PAINT)

    # greenhouse: zero-height rings at the scuttle and tailgate give raked glass and tapering pillars
    roofY = table([(-1.45, 1.50), (-1.15, 1.54), (-0.8, 1.56), (-0.4, 1.565), (-0.05, 1.54), (0.16, 1.49)])
    roofX = table([(-1.45, 0.59), (-1.0, 0.625), (-0.4, 0.635), (0.16, 0.60)])
    gz = [-1.45, -1.15, -0.8, -0.4, -0.05, 0.16] if lod == 0 else [-1.45, -1.0, -0.4, 0.16] if lod == 1 else [-1.45, 0.16]
    keep = (0, 1, 2, 3, 4) if lod < 2 else (0, 1, 3, 4)

    def cabin(z):
        ry, xr = (roofY(z) if lod < 2 else 1.53), roofX(z)
        pts = [(half(z) - 0.09, belt(z) + 0.002, z), (xr, ry - 0.09, z), (xr - 0.05, ry - 0.035, z),
               (xr - 0.14, ry - 0.008, z), (0, ry + 0.005, z)]
        return ring([pts[i] for i in keep])

    def foot(zs_, zm):
        b, xb, dz = belt(zs_), half(zs_) - 0.09, zm - zs_
        pts = [(xb, b + 0.002, zs_), (xb - 0.02, b + 0.006, zs_ + 0.12*dz), (xb - 0.06, b + 0.012, zs_ + 0.35*dz),
               (xb - 0.15, b + 0.035, zs_ + 0.75*dz), (0, b + 0.065, zm)]
        return ring([pts[i] for i in keep])

    rings = [foot(-1.84, -1.89)] + [cabin(z) for z in gz] + [foot(0.80, 0.88)]
    top, lastpair = len(keep) - 2, len(rings) - 2

    def glazing(i, j):
        if j == top:
            return (GLASS, 'window') if i in (0, lastpair) else PAINT
        if j == 0:
            return PAINT if i == 0 else (GLASS, 'window')
        return PAINT
    loft(a, rings, glazing)

    # ---- fixed details --------------------------------------------------
    if lod == 2:
        a.box((0, 0.565, 1.945), (1.14, 0.10, 0.02), CREAM, 'lamp')
        a.box((0, 0.74, -1.945), (1.30, 0.11, 0.02), RED, 'tail')
        for z in (ZF, ZR):
            pair(a, (0.80, WR, z), (0.20, 2*WR, 0.56), TYRE, 'rubber')
        return

    for zc in (ZF, ZR):
        for s in (-1, 1):
            arch(a, zc, WR, R, half(zc), s, 10 if lod == 0 else 4, lod)

    # nose
    pair(a, (0.42, 0.565, 1.955), (0.29, 0.10, 0.024), CREAM, 'lamp')
    a.box((0, 0.33, 1.945), (1.00, 0.16, 0.03), INK, 'trim')
    a.box((0, 0.445, 1.966), (0.50, 0.11, 0.012), CREAM, 'mark')
    # tail
    pair(a, (0.50, 0.74, -1.955), (0.30, 0.11, 0.024), RED, 'tail')
    a.box((0, 0.52, -1.961), (0.52, 0.112, 0.012), YELLOW, 'mark')
    a.box((0, 0.29, -1.93), (1.40, 0.18, 0.07), INK, 'trim', 0.02 if lod == 0 else 0.0)
    a.box((0, 1.50, -1.53), (1.12, 0.03, 0.22), 'paintDark', 'auto')
    # mirrors
    pair(a, (0.94, 0.95, 0.60), (0.15, 0.10, 0.07), 'paint', 'auto', 0.015 if lod == 0 else 0.0)

    if lod == 0:
        # lamp bezels, indicators, grille, intake bar, fogs, splitter
        pair(a, (0.42, 0.565, 1.94), (0.36, 0.15, 0.03), DARK, 'trim')
        pair(a, (0.60, 0.565, 1.948), (0.05, 0.10, 0.03), AMBER, 'mark')
        a.box((0, 0.565, 1.948), (0.40, 0.07, 0.02), DARK, 'trim')
        a.box((0, 0.565, 1.962), (0.07, 0.035, 0.01), SILVER, 'metal')
        a.box((0, 0.33, 1.963), (0.90, 0.02, 0.01), SILVER, 'metal')
        pair(a, (0.56, 0.33, 1.962), (0.10, 0.05, 0.012), CREAM, 'lamp')
        a.box((0, 0.215, 1.92), (1.36, 0.04, 0.10), INK, 'trim')
        # tail bezels, indicators, light bar, plate recess, reflectors, twin exhaust, stop lamp, fin
        pair(a, (0.50, 0.74, -1.94), (0.36, 0.17, 0.03), DARK, 'trim')
        pair(a, (0.655, 0.74, -1.95), (0.04, 0.11, 0.03), AMBER, 'mark')
        a.box((0, 0.74, -1.95), (0.62, 0.03, 0.02), DEEPRED, 'tail')
        a.box((0, 0.52, -1.945), (0.60, 0.16, 0.02), DARK, 'trim')
        pair(a, (0.56, 0.30, -1.968), (0.16, 0.03, 0.008), DEEPRED, 'tail')
        for x in (0.33, 0.43):
            a.tube((x, 0.23, -1.86), (x, 0.23, -1.975), 0.035, SILVER, 'metal', sides=8)
        a.box((0, 1.478, -1.645), (0.30, 0.02, 0.012), RED, 'tail')
        a.box((0, 1.555, -1.15), (0.04, 0.03, 0.14), DARK, 'trim')
        for s in (-1, 1):
            # mirror stalk and glass
            a.beam((s*0.80, 0.90, 0.62), (s*0.89, 0.94, 0.60), 0.04, DARK, 'trim')
            a.box((s*0.94, 0.95, 0.562), (0.12, 0.075, 0.008), SILVER, 'metal')
            # rocker skirt, handles
            a.box((s*0.83, 0.215, 0.01), (0.06, 0.07, 1.60), INK, 'trim')
            for z in (0.05, -0.72):
                a.box((s*(half(z) - 0.004), belt(z) - 0.10, z), (0.022, 0.028, 0.13), SILVER, 'metal')
            # door shut lines follow the side section
            for z, full in ((0.72, True), (-0.33, True), (-0.80, False)):
                w, b = half(z), belt(z)
                if full:
                    a.beam((s*(w - 0.036), 0.23, z), (s*(w + 0.003), 0.50, z), 0.012, DARK, 'trim', depth=0.008)
                a.beam((s*(w + 0.003), 0.50, z), (s*(w - 0.009), b - 0.10, z), 0.012, DARK, 'trim', depth=0.008)
            # B pillar and waist rail frame the glass
            a.beam((s*(half(-0.38) - 0.084), belt(-0.38), -0.38), (s*(roofX(-0.40) + 0.006), roofY(-0.40) - 0.09, -0.40),
                   0.10, DARK, 'trim', depth=0.03)
            for z0, z1 in ((-1.45, -0.8), (-0.8, -0.1), (-0.1, 0.76)):
                a.beam((s*(half(z0) - 0.085), belt(z0) + 0.012, z0), (s*(half(z1) - 0.085), belt(z1) + 0.012, z1),
                       0.035, DARK, 'trim', depth=0.03)
            # twin GT stripes on bonnet and roof, 16 mm proud
            bz = [0.90, 1.2, 1.5, 1.76, 1.87, 1.935]
            def by(x, z):
                return belt(z) + 0.05 - 0.012 * x / (0.45 * half(z)) + 0.016
            def ry(x, z):
                return roofY(z) + 0.005 - 0.013 * x / (roofX(z) - 0.14) + 0.016
            for zlist, f in ((bz, by), (gz, ry)):
                for z0, z1 in zip(zlist, zlist[1:]):
                    quad(a, [(0.06, f(0.06, z0), z0), (0.06, f(0.06, z1), z1), (0.20, f(0.20, z1), z1), (0.20, f(0.20, z0), z0)],
                         CREAM, 'paint', s)

    for name, s, z in (('frontL', -1, ZF), ('frontR', 1, ZF), ('rearL', -1, ZR), ('rearR', 1, ZR)):
        a.part(name, (s*WX, WR, z))
        wheel(a, (s*WX, WR, z), s, WR, WW, lod)


def create(a):
    for lod in (0, 1, 2):
        hatch(a, lod)
