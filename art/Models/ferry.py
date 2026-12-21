"""Bottom to Top · group 3 · MV Northline, a weathered coastal car ferry.

Game axes: +X starboard, +Y up, +Z bow, metres. Origin midships at the mean
waterline. Vehicle deck y=2.66, stern z=-13.7, stem z=+15.2, beam 11.2.
Parts: 'body', 'ramp' (hinge across X at the stern lip), 'radar' (spins on Y).
"""
from math import cos, sin, pi, tau

INK, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
WHITE, CREAM, HARL = 0xF4EFE2, 0xE4D7B6, 0xDDDDCF
BLUE, GREEN, GLASS = 0x16495D, 0x1A544B, 0x234457
OXIDE, BOOT, AMBER, YELLOW, RED = 0x984F3A, 0xE8742A, 0xF4A12C, 0xFECB4E, 0xD8422A
DECK, LANE = 0x4A5F63, 0x2C5A4F
DECKY, STERN, STEM = 2.66, -13.7, 15.2


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def table(pts):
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


def loft(a, rings, mats):
    """Skin rings ordered stern to bow. Ring points run keel, up starboard, across, down port, keel."""
    m = len(rings[0])
    verts = [p for r in rings for p in r]
    groups = {}
    for i in range(len(rings) - 1):
        for k in range(m - 1):
            f = tidy((i*m + k, i*m + k + 1, (i+1)*m + k + 1, (i+1)*m + k))
            if f:
                groups.setdefault(mats[min(k, m - 2 - k)], []).append(f)
    send(a, verts, groups)


def poly(a, pts, col, mat='matte'):
    """One polygon; repeated positions are dropped so no empty faces reach Blender."""
    out = []
    for p in pts:
        if p not in out:
            out.append(p)
    if len(out) >= 3:
        a.face(out, col, mat)


def quad(a, pts, col, mat='matte', s=1):
    """pts authored for starboard with outward winding; s=-1 mirrors to port."""
    poly(a, pts if s > 0 else [(-x, y, z) for x, y, z in reversed(pts)], col, mat)


def pair(a, c, size, col, mat='matte', bevel=0.0):
    for s in (-1, 1):
        a.box((s * c[0], c[1], c[2]), size, col, mat, bevel)


def prism(a, outline, x0, x1, col, mat='matte'):
    """Convex (y, z) outline extruded along X."""
    (ya, za), (yb, zb), (yc, zc) = outline[:3]
    if (yb - ya) * (zc - za) - (zb - za) * (yc - ya) < 0:
        outline = outline[::-1]
    n = len(outline)
    verts = [(x1, y, z) for y, z in outline] + [(x0, y, z) for y, z in outline]
    faces = [tuple(range(n)), tuple(range(2*n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, n + i, n + j, j))
    a.mesh(verts, faces, col, mat)


def flat(a, x0, x1, z0, z1, y, col, mat='paint'):
    """Deck paint: an upward-facing rectangle."""
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], col, mat)


def tower(a, plan, levels, mats, top=None, centre=None):
    """Stacked rings of one plan outline. plan is (x, z) with the starboard side heading forward first.
    levels are (y, scale about centre, z shift). mats[i] is a key or a function of the edge index."""
    n = len(plan)
    cx, cz = centre if centre else (sum(p[0] for p in plan) / n, sum(p[1] for p in plan) / n)
    verts, groups = [], {}
    for y, s, dz in levels:
        verts += [(cx + (x - cx)*s, y, cz + (z - cz)*s + dz) for x, z in plan]
    for l in range(len(levels) - 1):
        for i in range(n):
            j = (i + 1) % n
            key = mats[l](i) if callable(mats[l]) else mats[l]
            if key:
                groups.setdefault(key, []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    if top:
        y, s, dz = levels[-1]
        c, base = len(verts), (len(levels) - 1) * n
        verts.append((cx, y, cz + dz))
        for i in range(n):
            groups.setdefault(top, []).append((c, base + (i + 1) % n, base + i))
    send(a, verts, groups)


def ellipse(cx, cz, rx, rz, n):
    return [(cx + rx*cos(tau*(k + 0.5)/n - pi/2), cz + rz*sin(tau*(k + 0.5)/n - pi/2)) for k in range(n)]


def ladder(a, p0, p1, width, rungs, axis='x'):
    """Two stiles and rungs between p0 (foot) and p1 (head). Rungs lie along the given axis."""
    d = (width/2, 0, 0) if axis == 'x' else (0, 0, width/2)
    for s in (-1, 1):
        a.beam((p0[0] + s*d[0], p0[1], p0[2] + s*d[2]), (p1[0] + s*d[0], p1[1], p1[2] + s*d[2]), 0.05, ZINC, 'metal')
    for k in range(1, rungs + 1):
        t = k / (rungs + 1)
        c = [p0[i] + (p1[i] - p0[i]) * t for i in range(3)]
        a.beam((c[0] - d[0], c[1], c[2] - d[2]), (c[0] + d[0], c[1], c[2] + d[2]), 0.035, ZINC, 'metal')


# ----------------------------------------------------------------------------
# hull: curved sections, V bow in plan and profile, flare, sheer, rounded transom
# ----------------------------------------------------------------------------
keel = table([(-13.7, -0.9), (-12.5, -1.45), (-10, -1.6), (9, -1.6), (11.5, -1.35), (13.2, -0.5),
              (14.2, 0.6), (14.8, 1.5), (15.2, 2.3)])
beam = table([(-13.7, 4.6), (-13.2, 5.2), (-11.5, 5.48), (-6, 5.55), (4, 5.55), (8, 5.2), (11, 4.0),
              (13, 2.5), (14.4, 1.1), (15.2, 0.25)])
deckY = table([(6, 2.66), (10, 2.90), (13, 3.25), (15.2, 3.56)])
bulwark = table([(6, 1.10), (9, 0.95), (15.2, 0.90)])
fullness = table([(-13.7, 0.42), (-11, 0.30), (-4, 0.24), (5, 0.26), (9, 0.45), (12, 0.85), (14, 1.15), (15.2, 1.3)])
flare = table([(8, 0.05), (11.5, 0.22), (13.5, 0.22), (15.2, 0.06)])

AF, BT, HB, ST = (OXIDE, 'matte'), (BOOT, 'paint'), (BLUE, 'paint'), (CREAM, 'paint')
CAP, INNER, DK = (HARL, 'paint'), (CREAM, 'paint'), (DECK, 'matte')
HULLMATS = [AF, AF, AF, AF, BT, HB, ST, HB, HB, CAP, INNER, DK]


def section(z):
    """Starboard half section: 0 keel, 1-3 bottom, 4 waterline, 5 boot top, 6-7 stripe, 8 deck edge,
    9-10 bulwark top, 11 deck at the bulwark foot, 12 deck centre."""
    yk, yd, wd, e, fl = keel(z), deckY(z), beam(z), fullness(z), flare(z)
    yt = yd + bulwark(z)
    D = max(0.0, -yk)
    lv = [yk, yk + 0.07*D, yk + 0.30*D, yk + 0.62*D, 0.0, 0.32, 1.55, 1.70]
    for i in range(1, len(lv)):
        lv[i] = max(lv[i], lv[i-1] + 0.012)
    pts = [(wd * ((y - yk) / (yd - yk)) ** e, y, z) for y in lv]
    pts[0] = (0.0, yk, z)
    pts += [(wd, yd, z), (wd + fl, yt, z), (wd + fl - 0.18, yt, z), (max(0.05, wd - 0.14), yd, z), (0.0, yd, z)]
    return pts


def fine(z, nb, nu):
    """section(z) with nb extra rows across the blue band (between the boot top and the stripe) and nu between the
    stripe and the deck edge, all on the same section curve. Returns the points and, for each, the number of the
    section point it starts from (which names the paint of the band above it)."""
    base = section(z)
    yk, yd, wd, e = keel(z), deckY(z), beam(z), fullness(z)
    pts, src = [], []
    for i, p in enumerate(base):
        pts.append(p)
        src.append(i)
        n = nb if i == 5 else nu if i == 7 else 0
        for j in range(1, n + 1):
            y = p[1] + (base[i + 1][1] - p[1]) * j / (n + 1)
            pts.append((wd * ((y - yk) / (yd - yk)) ** e, y, z))
            src.append(i)
    return pts, src


def skin(a, rings, mats):
    """Hull plating as triangles. Every four-cornered panel is split along the diagonal that stands proud of the
    other, so each crease between the two halves is a ridge and never a dent. Empty triangles are dropped."""
    m = len(rings[0])
    verts = [p for r in rings for p in r]
    groups = {}

    def sub(p, q):
        return (p[0] - q[0], p[1] - q[1], p[2] - q[2])

    def cross(p, q):
        return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])

    for i in range(len(rings) - 1):
        for k in range(m - 1):
            q = (i*m + k, i*m + k + 1, (i+1)*m + k + 1, (i+1)*m + k)
            A, B, C, D = (verts[n] for n in q)
            n = cross(sub(C, A), sub(D, B))                                      # the panel's outward normal
            lift = sum(n[c] * ((A[c] + C[c]) - (B[c] + D[c])) for c in range(3))
            tris = ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if lift >= 0 else ((q[0], q[1], q[3]), (q[1], q[2], q[3]))
            for t in tris:
                P, Q, R = (verts[n] for n in t)
                c = cross(sub(Q, P), sub(R, P))
                if c[0]*c[0] + c[1]*c[1] + c[2]*c[2] > 1e-12:
                    groups.setdefault(mats[min(k, m - 2 - k)], []).append(t)
    send(a, verts, groups)


def hull(a, lod):
    keep = (list(range(13)), [0, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], [0, 2, 4, 5, 8, 9, 10, 11, 12])[lod]
    # close and middle: sections at every knot of the bow's tables (so each change of flare, sheer and fullness is
    # an edge and not a twist inside a panel) with fair spacing between them; the far level is as it was
    zs = ([-13.7, -13.2, -12.5, -11, -8, -4, 0, 4, 6, 8, 9, 9.5, 10, 10.5, 11, 11.5, 12, 12.5, 13, 13.2, 13.5, 13.8,
           14, 14.2, 14.4, 14.6, 14.8, 15.0, 15.2],
          [-13.7, -13.2, -11, -6, 0, 5, 8, 9.5, 11, 12, 13, 13.8, 14.4, 14.8, 15.2],
          [-13.7, -12.8, -6, 4, 9, 12.5, 14.4, 15.2])[lod]
    nb, nu = ((3, 1), (1, 0), (0, 0))[lod]
    rings, src = [], []
    for z in zs:
        pts, s = fine(z, nb, nu)
        if z == zs[-1]:
            # at the stem the inner skin (bulwark's inner top edge, its foot, the deck) stops 0.12 m short, so the
            # cream end of the trough stands behind the blue stem plate and never in its plane
            back = fine(z - 0.12, nb, nu)[0]
            pts = [back[n] if i >= 10 else p for n, (p, i) in enumerate(zip(pts, s))]
        sel = [n for n, i in enumerate(s) if i in keep]
        h = [pts[n] for n in sel]
        src = [s[n] for n in sel]
        rings.append(h + [(-x, y, zz) for x, y, zz in reversed(h[:-1])])
    mats = [HULLMATS[i] for i in src[:-1]]
    (skin if lod < 2 else loft)(a, rings, mats)
    m = len(rings[0])
    e8, e9, e10, e11 = (src.index(i) for i in (8, 9, 10, 11))
    # transom up to the deck only, so the stern stays open for vehicles
    r = rings[0]
    for j in range(e8):
        poly(a, [r[j], r[m-1-j], r[m-2-j], r[j+1]], *mats[j])
    for s in (-1, 1):
        quad(a, [r[e8], r[e11], r[e10], r[e9]], HARL, 'paint', s)       # bulwark ends at the stern
    # stem: the blue plate from keel to bulwark top at z 15.2; the capping carried across between the plate and the
    # inner skin; and the cream forward end of the trough, 0.12 m behind the plate, from the capping down to the deck
    r = rings[-1]
    for j in range(e9):
        poly(a, [r[j], r[j+1], r[m-2-j], r[m-1-j]], *mats[j])
    poly(a, [r[e9], r[e10], r[m-1-e10], r[m-1-e9]], *CAP)
    poly(a, [r[e10], r[e11], r[m-1-e11], r[m-1-e10]], CREAM, 'paint')


# ----------------------------------------------------------------------------
# superstructure: lounge deckhouse, overhanging wheelhouse, wings, twin funnels, mast
# ----------------------------------------------------------------------------
WP = (WHITE, 'paint')
HOUSE = [(4.2, 3.4), (4.2, 8.0), (3.4, 8.8), (-3.4, 8.8), (-4.2, 8.0), (-4.2, 3.4)]
BRIDGE = [(2.9, 6.1), (2.9, 8.0), (2.2, 8.7), (-2.2, 8.7), (-2.9, 8.0), (-2.9, 6.1), (-2.5, 5.7), (2.5, 5.7)]
BC = (0.0, 7.2)                       # wheelhouse scale centre
RADAR = (0.0, 8.50, 7.05)


def superstructure(a, lod):
    # lounge deckhouse with a boat deck on top
    tower(a, HOUSE, [(2.60, 1.0, 0), (5.20, 1.0, 0)], [WP], top=(ZINC, 'matte'), centre=(0, 6.1))
    # wheelhouse: plinth, windows leaning out, fascia, soffit, roof slab with a real overhang
    glass = lambda i: WP if i == 6 else (GLASS, 'window')
    tower(a, BRIDGE, [(5.20, 1.0, 0), (6.15, 1.0, 0), (7.05, 1.07, 0), (7.20, 1.09, 0), (7.20, 1.22, 0), (7.34, 1.22, 0)],
          [WP, glass, WP, (CREAM, 'paint'), WP], top=(ZINC, 'matte'), centre=BC)
    # bridge wings overhang the deckhouse sides
    pair(a, (4.0, 5.26, 7.2), (2.3, 0.12, 1.5), WHITE, 'paint')
    pair(a, (5.11, 5.82, 7.2), (0.08, 1.0, 1.5), WHITE, 'paint')
    # twin raked funnels: steam red, cream band, navy band, sooty cap
    for sx in (-2.4, 2.4):
        tower(a, ellipse(sx, 4.55, 0.50, 0.75, 8 if lod < 2 else 6),
              [(5.15, 1.08, 0), (6.75, 0.96, -0.22), (6.95, 0.95, -0.25), (7.45, 0.92, -0.32), (7.75, 0.95, -0.36)],
              [(RED, 'paint'), (CREAM, 'paint'), (INK, 'paint'), (DARK, 'matte')], top=(DARK, 'matte'))
    # mast and radar: the scanner bar is its own spinning part
    a.tube((0, 7.34, 6.40), (0, 10.3, 6.25), 0.10, WHITE, 'paint', sides=8 if lod < 2 else 5, top=0.05)
    a.part('radar', RADAR)
    a.box((0, 8.57, 7.05), (1.80, 0.12, 0.18), WHITE, 'paint')
    a.part('body', (0, 0, 0))
    if lod == 2:
        return

    pair(a, (4.0, 5.82, 7.91), (2.3, 1.0, 0.08), WHITE, 'paint')                      # wing front dodgers
    a.beam((-1.3, 9.30, 6.30), (1.3, 9.30, 6.30), 0.06, WHITE, 'paint')               # yard
    a.box((0, 8.36, 6.85), (0.70, 0.06, 0.90), ZINC, 'metal')                         # radar platform
    a.tube((0, 8.39, 7.05), (0, 8.50, 7.05), 0.09, ZINC, 'metal', sides=6)
    # lounge windows, aft-facing door and windows over the vehicle deck
    for s in (-1, 1):
        for z in (4.3, 5.5, 6.7):
            a.box((s*4.215, 4.25, z), (0.03, 0.70, 0.90), GLASS, 'window')
        a.box((s*1.2, 4.25, 3.385), (1.60, 0.70, 0.03), GLASS, 'window')
        # liferaft canisters
        for z in (4.2, 5.3):
            a.tube((s*3.7, 5.54, z - 0.45), (s*3.7, 5.54, z + 0.45), 0.30, WHITE, 'paint', sides=8 if lod == 0 else 6)
    a.box((-3.2, 3.62, 3.385), (0.80, 1.90, 0.05), GREEN, 'paint')
    if lod == 1:
        return

    # window frames
    for s in (-1, 1):
        for z in (4.3, 5.5, 6.7):
            a.box((s*4.205, 4.25, z), (0.03, 0.86, 1.06), DARK, 'trim')
        a.box((s*1.2, 4.25, 3.39), (1.76, 0.86, 0.03), DARK, 'trim')
        a.box((s*3.05, 4.25, 8.42), (0.03, 0.70, 0.60), GLASS, 'window')
    a.box((-3.2, 4.15, 3.355), (0.30, 0.30, 0.02), GLASS, 'window')                   # door light
    a.box((-2.86, 3.60, 3.35), (0.04, 0.12, 0.04), SILVER, 'metal')
    # dark mullions on the wraparound windows
    def mull(x, z):
        cx, cz = BC
        a.beam((cx + (x - cx)*1.006, 6.15, cz + (z - cz)*1.006), (cx + (x - cx)*1.076, 7.05, cz + (z - cz)*1.076),
               0.07, DARK, 'trim')
    for x, z in BRIDGE[:6]:
        mull(x, z)
    for x in (-1.1, 0.0, 1.1):
        mull(x, 8.7)
    for s in (-1, 1):
        mull(s*2.9, 7.05)
        mull(s*2.55, 8.35)
    a.box((0.9, 6.08, 5.69), (0.70, 1.72, 0.04), GREEN, 'paint')                      # wheelhouse door, aft
    a.box((0.9, 6.55, 5.665), (0.30, 0.30, 0.02), GLASS, 'window')
    a.box((0, 7.37, 8.2), (0.9, 0.06, 0.5), DARK, 'trim')                             # roof hatch
    for s in (-1, 1):
        # wing knees, aft wing rail, side lights (port red, starboard green)
        a.beam((s*4.22, 4.55, 7.2), (s*5.0, 5.20, 7.2), 0.10, WHITE, 'paint')
        a.tube((s*2.95, 6.28, 6.47), (s*5.12, 6.28, 6.47), 0.03, ZINC, 'metal', sides=5)
        a.tube((s*4.0, 5.32, 6.47), (s*4.0, 6.28, 6.47), 0.025, ZINC, 'metal', sides=5)
        a.box((s*5.17, 5.95, 7.55), (0.05, 0.22, 0.40), RED if s < 0 else 0x398D8A, 'glow')
        # liferaft cradles and straps
        for z in (4.2, 5.3):
            a.box((s*3.7, 5.26, z), (0.50, 0.12, 0.70), DARK, 'trim')
            a.box((s*3.7, 5.54, z), (0.63, 0.63, 0.06), DARK, 'trim')
        # funnel exhaust stubs and whistle
        a.tube((s*2.4, 7.70, 4.05), (s*2.4, 7.98, 3.98), 0.11, DARK, 'metal', sides=6)
        a.tube((s*2.4, 7.70, 4.35), (s*2.4, 7.92, 4.30), 0.08, DARK, 'metal', sides=6)
        # boat-deck side rails
        for y in (5.72, 6.20):
            a.tube((s*4.12, y, 3.46), (s*4.12, y, 6.40), 0.028, ZINC, 'metal', sides=5)
        for z in (3.46, 4.9, 6.40):
            a.tube((s*4.12, 5.20, z), (s*4.12, 6.20, z), 0.025, ZINC, 'metal', sides=5)
    # aft boat-deck rail, cowl ventilators
    for y in (5.72, 6.20):
        a.tube((-4.12, y, 3.46), (4.12, y, 3.46), 0.028, ZINC, 'metal', sides=5)
    for x in (-1.4, 0.0, 1.4):
        a.tube((x, 5.20, 3.46), (x, 6.20, 3.46), 0.025, ZINC, 'metal', sides=5)
    for x in (-0.8, 0.8):
        a.tube((x, 5.20, 4.0), (x, 6.0, 4.0), 0.13, WHITE, 'paint', sides=8)
        a.tube((x, 5.98, 3.95), (x, 6.14, 4.32), 0.14, WHITE, 'paint', sides=8, top=0.25, cap=False)
        a.tube((x, 6.05, 4.10), (x, 6.13, 4.30), 0.12, INK, 'matte', sides=8, top=0.22)
    # mast details: masthead lamp, horn, aerial whips, ladder
    a.box((0, 9.80, 6.38), (0.12, 0.12, 0.12), CREAM, 'lamp')
    a.tube((0, 7.50, 8.60), (0, 7.50, 9.00), 0.07, RED, 'paint', sides=6, top=0.14)
    for x in (-1.25, 1.25):
        a.tube((x, 9.30, 6.30), (x, 10.5, 6.30), 0.012, DARK, 'trim', sides=4)
    ladder(a, (0, 7.36, 6.22), (0, 9.25, 6.14), 0.34, 6)
    # aft wall: ladder to the boat deck, lifebuoys, fire locker, floodlights
    ladder(a, (3.60, 2.66, 3.12), (3.60, 5.30, 3.36), 0.45, 8)
    for x in (-2.44, 2.45):
        a.tube((x, 3.75, 3.39), (x, 3.75, 3.30), 0.32, BOOT, 'paint', sides=10)
        a.tube((x, 3.75, 3.39), (x, 3.75, 3.285), 0.17, WHITE, 'paint', sides=8)
    a.box((0, 3.45, 3.34), (0.60, 0.80, 0.14), RED, 'paint')
    pair(a, (2.2, 5.05, 3.34), (0.34, 0.14, 0.14), CREAM, 'lamp')
    # foredeck: hatch, windlass, bollards, jackstaff, anchors in their pockets
    a.box((0, deckY(10.2) + 0.18, 10.2), (1.6, 0.36, 1.2), HARL, 'paint', 0.05)
    a.box((0, deckY(11.9) + 0.30, 11.9), (1.3, 0.60, 0.8), STEEL, 'metal', 0.06)
    a.tube((-1.0, deckY(11.9) + 0.42, 11.9), (1.0, deckY(11.9) + 0.42, 11.9), 0.22, DARK, 'metal', sides=8)
    for s in (-1, 1):
        for z in (12.9, 13.3):
            a.tube((s*1.0, deckY(z), z), (s*1.0, deckY(z) + 0.45, z), 0.11, DARK, 'metal', sides=6)
        a.box((s*2.66, 3.52, 13.0), (0.14, 0.34, 0.44), INK, 'matte')
        a.beam((s*2.72, 3.40, 13.0), (s*2.60, 2.45, 13.0), 0.10, ZINC, 'metal')
        a.box((s*2.60, 2.40, 13.0), (0.10, 0.16, 0.60), ZINC, 'metal')
    a.tube((0, 4.40, 15.0), (0, 5.70, 15.0), 0.03, WHITE, 'paint', sides=5)


# ----------------------------------------------------------------------------
# vehicle deck: lanes, stern quarters, hoist posts, lockers, rails, strake, fenders
# Centre lane is clear for 5.3 m from the stern to z=3; a second lane sits at x=-3.35.
# ----------------------------------------------------------------------------
def deck(a, lod):
    # stern quarter bulwarks either side of the 5.6 m ramp opening
    pair(a, (3.72, 3.21, -13.60), (1.75, 1.10, 0.18), BLUE, 'paint')
    if lod == 2:
        return
    pair(a, (3.72, 3.785, -13.60), (1.80, 0.05, 0.24), HARL, 'paint')
    # ramp hoist posts, clear of the ramp's swing
    for s in (-1, 1):
        a.tube((s*2.85, 2.66, -13.42), (s*2.85, 5.30, -13.42), 0.09, YELLOW, 'paint', sides=8 if lod == 0 else 5)
    # painted loading lane, lane lines, rubbing strake at the deck edge
    y = DECKY
    flat(a, -2.59, 2.59, -13.6, 3.0, y + 0.012, LANE)
    for x in (-2.65, 2.65):
        flat(a, x - 0.06, x + 0.06, -13.6, 3.0, y + 0.012, CREAM)
    zs = [-13.2, -11.5, -6, 4, 8, 11, 13, 14.4]
    for s in (-1, 1):
        for z0, z1 in zip(zs, zs[1:]):
            a.beam((s*(beam(z0) + 0.02), deckY(z0) - 0.06, z0), (s*(beam(z1) + 0.02), deckY(z1) - 0.06, z1),
                   0.14, DARK, 'rubber')
    pair(a, (4.72, 3.21, -12.3), (0.80, 1.10, 1.30), WHITE, 'paint', 0.04 if lod == 0 else 0.0)    # side lockers
    if lod == 1:
        return

    # outer lane lines, direction arrows, hatched keep-clear box before the deckhouse, stern threshold
    for x in (-4.55, 4.55):
        flat(a, x - 0.05, x + 0.05, -11.4, 2.6, y + 0.012, CREAM)
    for x, z in ((0, -9.5), (0, -3.5), (-3.35, -3.6), (3.35, -9.0), (3.35, -3.6)):
        flat(a, x - 0.12, x + 0.12, z - 1.3, z, y + 0.026, YELLOW)
        poly(a, [(x - 0.45, y + 0.026, z), (x, y + 0.026, z + 0.9), (x + 0.45, y + 0.026, z)], YELLOW, 'paint')
    for k in range(6):
        flat(a, -2.5 + 0.9*k, -2.1 + 0.9*k, 2.1, 2.9, y + 0.026, YELLOW)
    for k in range(10):
        flat(a, -2.5 + 0.5*k, -2.0 + 0.5*k, -13.55, -13.25, y + 0.026, YELLOW if k % 2 == 0 else DARK)
    for s in (-1, 1):
        # rail on the bulwark cap, scuppers, tyre fenders on chains
        a.tube((s*5.50, 4.22, -11.5), (s*5.50, 4.22, 3.0), 0.03, ZINC, 'metal', sides=5)
        for k in range(8):
            z = -11.5 + k * 14.5 / 7
            a.tube((s*5.50, 3.76, z), (s*5.50, 4.22, z), 0.025, ZINC, 'metal', sides=5)
        for z in (-11.0, -8.5, -6.0, -3.5, -1.0, 1.5):
            a.box((s*5.56, 2.80, z), (0.05, 0.12, 0.60), INK, 'matte')
        for z in (-9.0, -2.0, 4.5):
            a.tube((s*5.30, 2.05, z), (s*5.64, 2.05, z), 0.36, INK, 'rubber', sides=10)
            a.tube((s*5.62, 2.05, z), (s*5.66, 2.05, z), 0.16, DARK, 'matte', sides=8)
            a.beam((s*5.62, 2.38, z), (s*5.62, 3.74, z), 0.03, ZINC, 'metal')
        # locker doors and hose box, mooring bollards, quarter cleats, hoist heads
        a.box((s*4.31, 3.18, -12.3), (0.02, 0.90, 0.04), DARK, 'trim')
        a.box((s*4.72, 3.86, -12.3), (0.50, 0.20, 0.60), RED, 'paint')
        for z in (-10.9, -10.4):
            a.tube((s*4.85, 2.66, z), (s*4.85, 3.12, z), 0.12, DARK, 'metal', sides=6)
            a.tube((s*4.85, 3.10, z), (s*4.85, 3.16, z), 0.17, DARK, 'metal', sides=6)
        a.box((s*3.72, 3.84, -13.60), (0.50, 0.07, 0.14), DARK, 'metal')
        a.box((s*2.85, 5.36, -13.50), (0.26, 0.20, 0.44), ZINC, 'metal')
        a.box((s*2.85, 2.74, -13.42), (0.36, 0.16, 0.36), ZINC, 'metal')
        a.box((s*2.68, 2.52, -13.62), (0.14, 0.26, 0.20), ZINC, 'metal')              # hinge lugs, below deck level
    pair(a, (3.72, 3.45, -13.70), (0.30, 0.10, 0.03), CREAM, 'lamp')                    # stern lights on the quarter bulwarks


# ----------------------------------------------------------------------------
# stern ramp: its own part, modelled lowered and level, hinge across X at the stern lip
# ----------------------------------------------------------------------------
HINGE = (0.0, DECKY, STERN)


def ramp(a, lod):
    a.part('ramp', HINGE)
    y, z0, z1 = DECKY, STERN, STERN - 4.3            # plate, then a 0.5 m toe to z=-18.5
    a.box((0, y - 0.09, (z0 + z1) / 2), (5.0, 0.18, 4.3), ZINC, 'matte')
    pair(a, (2.42, y + 0.14, (z0 + z1) / 2), (0.16, 0.28, 4.3), YELLOW, 'paint')        # kerbs
    if lod < 2:
        prism(a, [(y, z1), (y - 0.18, z1), (y - 0.10, z1 - 0.5), (y - 0.06, z1 - 0.5)], -2.5, 2.5, ZINC, 'matte')
        for k in range(10):                                                             # high-vis toe blocks
            x0 = -2.5 + 0.5*k
            a.face([(x0, y - 0.045, z1 - 0.5), (x0, y + 0.015, z1), (x0 + 0.5, y + 0.015, z1), (x0 + 0.5, y - 0.045, z1 - 0.5)],
                   YELLOW if k % 2 == 0 else DARK, 'paint')
        # chevrons on the underside face aft when the ramp is raised
        yb = y - 0.195
        a.face([(-2.45, yb, z1 + 0.1), (2.45, yb, z1 + 0.1), (2.45, yb, z0 - 0.1), (-2.45, yb, z0 - 0.1)], RED, 'paint')
        for k in range(6):
            x0 = -2.4 + 0.8*k
            a.face([(x0, yb - 0.015, z1 + 0.3), (x0 + 0.4, yb - 0.015, z1 + 0.3), (x0 + 0.9, yb - 0.015, z0 - 0.3),
                    (x0 + 0.5, yb - 0.015, z0 - 0.3)], YELLOW, 'paint')
        for s in (-1, 1):
            a.tube((s*2.42, y + 0.89, z0 - 0.3), (s*2.42, y + 0.89, z1), 0.035, ZINC, 'metal', sides=5)
        a.tube((-2.5, y - 0.09, z0), (2.5, y - 0.09, z0), 0.09, ZINC, 'metal', sides=8 if lod == 0 else 5)
    if lod == 0:
        for k in range(8):
            a.box((0, y + 0.012, z0 - 0.6 - 0.45*k), (4.5, 0.024, 0.06), DARK, 'trim')  # grip bars
        for s in (-1, 1):
            for z in (z0 - 0.5, z0 - 1.7, z0 - 2.9, z1 + 0.1):
                a.tube((s*2.42, y + 0.28, z), (s*2.42, y + 0.89, z), 0.03, ZINC, 'metal', sides=5)
            a.tube((s*2.42, y + 0.58, z0 - 0.5), (s*2.42, y + 0.58, z1 + 0.1), 0.025, ZINC, 'metal', sides=5)
            a.box((s*2.42, y + 0.31, z0 - 2.3), (0.22, 0.06, 0.40), DARK, 'metal')      # cleats
            a.box((s*2.42, y + 0.33, z1 + 0.5), (0.20, 0.10, 0.20), DARK, 'metal')      # lifting lugs
            a.box((s*2.505, y + 0.14, (z0 + z1) / 2), (0.012, 0.10, 3.9), DARK, 'paint')
    a.part('body', (0, 0, 0))


def create(a):
    for lod in (0, 1, 2):
        a.asset('northline', lod)
        hull(a, lod)
        superstructure(a, lod)
        deck(a, lod)
        ramp(a, lod)
