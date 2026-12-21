"""Bottom to Top · group 53 · Domestic yards: wheelie, logshed, herbpair, airer. LOD 0 and 1, one body each.

Root at the centre of the ground footprint, +Y up, +Z towards the viewer. Ground contact (wheel treads, bin base,
shed posts, pot bases, airer feet) runs down to y -0.04. Extents, handles and hanging cloth included:

  wheelie   x +-0.31,  y -0.04 to 1.04, z -0.389 to +0.385   'door' body · 'accent' lid
  logshed   x +-0.745, y -0.04 to 1.34, z +-0.355            open to +Z, roof falls to the front
  herbpair  x -0.445 to +0.51, y -0.04 to 0.76, z -0.21 to +0.30   'accent' blossom and the small gold dots
  airer     x +-0.74,  y -0.04 to 1.145, z +-0.365           'trim' the plain shirt · 'accent' the towel

Triangles, counted by hand (figures in square brackets in the code):
  wheelie 318 / 72     logshed 493 / 83     herbpair 478 / 79     airer 384 / 84
  (ceilings 334 / 74, 520 / 98, 496 / 80, 420 / 94)
"""
from math import cos, sin, tau, sqrt, pi

TERRA, TERRA2, CHIP = (0xB5613F, 'matte'), (0xA2553A, 'matte'), (0xD9906B, 'matte')
BARKK, CUT, CUT2, TIMBER, TIMBER2 = (0x46332A, 'matte'), (0xD8B67E, 'matte'), (0xC49A62, 'matte'), (0x8A6A4A, 'matte'), (0xA5825C, 'matte')
FELT, ZINC, RUBBER, STEELK = (0x2A2F33, 'roof'), (0x7F9092, 'metal'), (0x1A1D20, 'rubber'), (0xB7C8CD, 'metal')
ROSE, ROSE2, STEM, NAST = (0x4F6E58, 'leaf'), (0x3A5545, 'leaf'), (0xA6BE78, 'leaf'), (0x6E9A4A, 'leaf')
BLOOM = ('accent', 'leaf')


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key):
    """Triangle or quad wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents, 2 triangles a face; skip any of f b l r t u (front +Z, back, left -X, right, top, under)."""
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    faces = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
             'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
             't': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for f in 'fblrtu':
        if f not in skip:
            out(a, faces[f], c, key)


def fan(a, pts, key, ref):
    for k in range(1, len(pts) - 1):
        out(a, [pts[0], pts[k], pts[k + 1]], ref, key)


def band(a, A, B, key, ref):
    """Quads between two rings of equal length; key may be a function of the facet index."""
    n = len(A)
    for k in range(n):
        j = (k + 1) % n
        out(a, [A[k], A[j], B[j], B[k]], ref, key(k) if callable(key) else key)


# ----------------------------------------------------------------------------
# wheelie
# ----------------------------------------------------------------------------
def ring8(hw, hd, ch, y, zc=0.0):
    """A chamfered rectangle of half-width hw and half-depth hd at height y."""
    return [(x, y, zc + z) for x, z in ((hw - ch, hd), (hw, hd - ch), (hw, ch - hd), (hw - ch, -hd), (ch - hw, -hd), (-hw, ch - hd), (-hw, hd - ch), (ch - hw, hd))]


def wheelie(a, lod):
    body, lid, dark = ('door', 'matte'), ('accent', 'matte'), (0x23282C, 'matte')

    def at(y, proud=0.0):                                                                          # the tapered body at height y
        f = (y + 0.04)/0.97
        return ring8(0.22 + 0.05*f + proud, 0.24 + 0.06*f + proud, 0.05, y, -0.02 + 0.02*f)
    if lod == 1:
        lo, hi = [(x, -0.04, z - 0.02) for x, z in ((0.22, 0.24), (0.22, -0.24), (-0.22, -0.24), (-0.22, 0.24))], \
                 [(x, 0.93, z) for x, z in ((0.27, 0.30), (0.27, -0.30), (-0.27, -0.30), (-0.27, 0.30))]
        band(a, lo, hi, body, (0.0, 0.45, 0.0))                                                   # [8]
        block(a, -0.30, 0.30, 0.93, 1.02, -0.325, 0.345, lid, skip='u')                           # [10]
        block(a, -0.20, 0.20, 0.985, 1.01, 0.345, 0.385, lid, skip='bu')                          # [8]
        for s in (-1, 1):
            a.tube((s*0.255, 0.08, -0.25), (s*0.31, 0.08, -0.25), 0.12, RUBBER[0], 'rubber', sides=6)   # [40]
        a.tube((-0.27, 1.02, -0.375), (0.27, 1.02, -0.375), 0.016, dark[0], 'matte', sides=3, cap=False)   # [6]
        return
    core = (0.0, 0.45, 0.0)
    worn = lambda k: (0x9AA6A0, 'matte') if k in (0, 6) else body                                 # the two front corners are rubbed pale
    band(a, at(-0.04), at(0.58), worn, core)                                                      # [16] body, lower
    fan(a, at(-0.04), body, core)                                                                 # [6] base
    band(a, at(0.58), at(0.60, 0.012), body, core)                                                # [48] a stiffening rib round the body
    band(a, at(0.60, 0.012), at(0.64, 0.012), body, core)
    band(a, at(0.64, 0.012), at(0.66), body, core)
    band(a, at(0.66), at(0.90), worn, core)                                                       # [16] body, upper
    band(a, at(0.90), at(0.90, 0.02), body, (0.0, 1.5, 0.0))                                      # [16] under the rim
    band(a, at(0.90, 0.02), at(0.97, 0.02), body, core)                                           # [16] the rim
    # lid: overhangs the rim all round, with a rounded flange, two ribs and a front lip           [84]
    L0, L1, L2 = ring8(0.30, 0.335, 0.06, 0.97, 0.01), ring8(0.30, 0.335, 0.06, 1.00, 0.01), ring8(0.27, 0.30, 0.05, 1.025, 0.01)
    band(a, at(0.97, 0.02), L0, lid, (0.0, 1.5, 0.0))                                             # [16] underside of the overhang
    band(a, L0, L1, lid, core)                                                                    # [16]
    band(a, L1, L2, lid, core)                                                                    # [16]
    fan(a, L2, lid, core)                                                                         # [6]
    for x in (-0.17, 0.11):
        block(a, x, x + 0.06, 1.025, 1.04, -0.21, 0.23, lid, skip='u')                            # [20] ribs
    block(a, -0.20, 0.20, 0.985, 1.01, 0.345, 0.385, lid, skip='b')                               # [10] lip to lift it by
    # hinge brackets and the bar handle behind                                                    [32]
    for s in (-1, 1):
        block(a, s*0.235 - 0.02, s*0.235 + 0.02, 0.98, 1.04, -0.385, -0.30, dark, skip='f')
    a.tube((-0.27, 1.02, -0.375), (0.27, 1.02, -0.375), 0.014, dark[0], 'matte', sides=6, cap=False)
    # a pair of rubber wheels on an axle                                                          [80]
    for s in (-1, 1):
        a.tube((s*0.255, 0.08, -0.25), (s*0.31, 0.08, -0.25), 0.12, RUBBER[0], 'rubber', sides=10)
    a.tube((-0.255, 0.08, -0.25), (0.255, 0.08, -0.25), 0.02, STEELK[0], 'metal', sides=4, cap=False)
    # scuffs on the front                                                                         [4]
    zf = at(0.30)[0][2]
    out(a, [(-0.12, 0.24, zf + 0.012), (0.02, 0.26, zf + 0.012), (0.03, 0.30, zf + 0.012), (-0.11, 0.285, zf + 0.012)], core, (0x9AA6A0, 'matte'))
    zf = at(0.44)[0][2]
    out(a, [(0.06, 0.40, zf + 0.012), (0.14, 0.41, zf + 0.012), (0.14, 0.44, zf + 0.012), (0.07, 0.43, zf + 0.012)], core, (0x9AA6A0, 'matte'))


# ----------------------------------------------------------------------------
# logshed
# ----------------------------------------------------------------------------
CHECK = (0x4E3828, 'matte')
ENDS = (CUT, CUT2, (0xE6CB98, 'matte'))            # three tones of end grain, so neighbours differ


def log(a, x, y, r, zf, n=7, phase=0.0, key=CUT, checks=()):
    """A log laid end on: the flat cut end at zf and 0.10 m of bark behind it, 3n - 2 triangles. checks are the
    bearings of dark drying cracks that run from the heart to near the bark, 12 mm proud of the end: 1 each."""
    rim = [(x + r*cos(phase + tau*k/n), y + r*sin(phase + tau*k/n)) for k in range(n)]
    band(a, [(p[0], p[1], zf - 0.10) for p in rim], [(p[0], p[1], zf) for p in rim], BARKK, (x, y, zf - 0.05))
    fan(a, [(p[0], p[1], zf) for p in rim], key, (x, y, zf - 1.0))
    for t in checks:
        out(a, [(x + 0.012*cos(t), y + 0.012*sin(t), zf + 0.012), (x + 0.86*r*cos(t - 0.09), y + 0.86*r*sin(t - 0.09), zf + 0.012),
                (x + 0.86*r*cos(t + 0.09), y + 0.86*r*sin(t + 0.09), zf + 0.012)], (x, y, zf - 1.0), CHECK)


def split(a, pts, zf, key, mark=False):
    """A split piece end on: its pale end at zf and 0.10 m of its sides, (n - 2) + 2n triangles. mark adds one dark
    tool mark from the middle of the end towards its first corner: 1 more."""
    c = (sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts), zf - 0.05)
    band(a, [(p[0], p[1], zf - 0.10) for p in pts], [(p[0], p[1], zf) for p in pts], lambda k: BARKK if k == 0 else CUT2, c)
    fan(a, [(p[0], p[1], zf) for p in pts], key, (c[0], c[1], zf - 1.0))
    if mark:
        dx, dy = pts[0][0] - c[0], pts[0][1] - c[1]
        l = sqrt(dx*dx + dy*dy)
        px, py = c[0] + 0.72*dx, c[1] + 0.72*dy
        out(a, [(c[0], c[1], zf + 0.012), (px - 0.007*dy/l, py + 0.007*dx/l, zf + 0.012), (px + 0.007*dy/l, py - 0.007*dx/l, zf + 0.012)],
            (c[0], c[1], zf - 1.0), CHECK)


def seated(x, r, under):
    """The height at which a round of radius r at x bears on the rounds beneath it. The centres are set 10 percent
    closer than the radii add up to, so the flats of the two polygons actually cut into each other."""
    return max(u[1] + sqrt(max((0.9*(u[2] + r))**2 - (x - u[0])**2, 0.0)) for u in under)


def logshed(a, lod):
    roof = [(-0.355, 1.29), (-0.355, 1.34), (0.355, 1.20), (0.355, 1.15)]                         # (z, y): falls to the front
    c = (0.0, 1.245, 0.0)
    for i in range(4):                                                                            # [12] roof: felt, with a zinc capping at the front
        (za, ya), (zb, yb) = roof[i], roof[(i + 1) % 4]
        out(a, [(-0.745, ya, za), (0.745, ya, za), (0.745, yb, zb), (-0.745, yb, zb)], c, ZINC if i == 2 else FELT)
    for x in (-0.745, 0.745):
        out(a, [(x, y, z) for z, y in roof], c, FELT)
    out(a, [(-0.745, 0.04, -0.33), (0.745, 0.04, -0.33), (0.745, 1.28, -0.33), (-0.745, 1.28, -0.33)], (0, 0.6, -1), TIMBER)   # [4] the back, inside
    out(a, [(-0.745, -0.04, -0.345), (0.745, -0.04, -0.345), (0.745, 1.29, -0.345), (-0.745, 1.29, -0.345)], (0, 0.6, 0), TIMBER)   # and outside
    dark = (0x1B1512, 'matte')
    lower = [(-0.575 + 0.23*k, 0.205, 0.10 + 0.008*((3*k) % 4), 0.26 + 0.02*((2*k) % 3)) for k in range(6)]
    for k in range(5):                                                                            # the second row beds in the notches of the first
        x, r = -0.46 + 0.23*k, 0.095 + 0.008*((2*k) % 3)
        lower.append((x, min(seated(x, r, [lower[k]]), seated(x, r, [lower[k + 1]])), r, 0.24 + 0.025*((k + 1) % 3)))
    thin = [(sx*0.64, seated(sx*0.64, 0.06, [lower[0 if sx < 0 else 5]]), 0.06, 0.23) for sx in (-1, 1)]   # each bears on the end round below
    # upper level: short split pieces, two rows, the top row stopping short on the right
    w = 0.165
    upper = []
    for k in range(8):
        x = -0.66 + w*k
        upper.append(([(x + 0.01, 0.63), (x + w - 0.01, 0.63), (x + w/2, 0.80)] if k % 2 == 0 else
                      [(x - 0.06, 0.795), (x + w/2, 0.635), (x + w + 0.06, 0.795)], 0.25 + 0.02*((3*k) % 4)))
    for k in range(6):
        x = -0.66 + 0.19*k
        upper.append(([(x + 0.01, 0.815), (x + 0.18, 0.815), (x + 0.17, 0.97 + 0.02*(k % 2)), (x + 0.03, 0.95)], 0.24 + 0.025*((2*k) % 3)))
    if lod == 1:
        for s in (-1, 1):
            out(a, [(s*0.745, -0.04, -0.33), (s*0.745, -0.04, 0.33), (s*0.745, 1.13, 0.33), (s*0.745, 1.27, -0.33)], (0, 0.6, 0), TIMBER)   # [8] sides
            out(a, [(s*0.715, 0.04, -0.33), (s*0.715, 0.04, 0.33), (s*0.715, 1.13, 0.33), (s*0.715, 1.27, -0.33)], (s*2.0, 0.6, 0), TIMBER)
            block(a, s*0.715 - 0.03, s*0.715 + 0.03, -0.04, 1.17, 0.27, 0.33, TIMBER2, skip='btu' + ('r' if s > 0 else 'l'))   # [8] front posts
        block(a, -0.70, 0.70, 0.04, 0.10, -0.30, 0.33, TIMBER2, skip='blrtu')                     # [2] floor edge
        block(a, -0.70, 0.70, 0.58, 0.62, -0.30, 0.31, TIMBER2, skip='blru')                      # [4] shelf
        for y0, y1 in ((0.10, 0.58), (0.62, 1.12)):
            out(a, [(-0.685, y0, 0.12), (0.685, y0, 0.12), (0.685, y1, 0.12), (-0.685, y1, 0.12)], (0, 0.5, -1), dark)   # [4] the dark behind the wood
        for i, (x, y, r, zf) in enumerate(lower[::2] + lower[7:9]):
            fan(a, [(x + r*cos(tau*k/6), y + r*sin(tau*k/6), zf) for k in range(6)], ENDS[i % 3], (x, y, -1.0))   # [32] eight log ends
        for i, (pts, zf) in enumerate(upper[1:7:2] + upper[8:11]):
            fan(a, [(p[0], p[1], zf) for p in pts], ENDS[(i + 1) % 3], (0.0, 0.8, -1.0))          # [9] six split ends
        return
    # frame: four posts, three boards a side, floor and shelf                                     [94]
    for sx in (-1, 1):
        for z, top in ((0.30, 1.17), (-0.30, 1.28)):                                              # both run up into the roof
            block(a, sx*0.715 - 0.03, sx*0.715 + 0.03, -0.04, top, z - 0.03, z + 0.03, TIMBER2, skip='tu')   # [32]
        for y0 in (0.08, 0.42, 0.76):
            block(a, sx*0.7325 - 0.0125, sx*0.7325 + 0.0125, y0, y0 + 0.28, -0.27, 0.27, TIMBER, skip='fb')  # [48]
    block(a, -0.70, 0.70, 0.04, 0.10, -0.30, 0.33, TIMBER2, skip='blru')                          # [4]
    block(a, -0.70, 0.70, 0.58, 0.62, -0.30, 0.31, TIMBER2, skip='blr')                           # [6]
    for sx in (-1, 1):                                                                            # [4] worn arrises on the front posts
        out(a, [(sx*0.70, 0.30, 0.342), (sx*0.73, 0.30, 0.342), (sx*0.73, 0.95, 0.342), (sx*0.70, 0.95, 0.342)], (0, 0.6, 0), CUT2)
    for y0, y1 in ((0.10, 0.58), (0.62, 1.12)):
        out(a, [(-0.685, y0, 0.12), (0.685, y0, 0.12), (0.685, y1, 0.12), (-0.685, y1, 0.12)], (0, 0.5, -1), dark)   # [4]
    # lower level: eleven logs end on, two drying cracks in each, and two thin ones on the end rounds   [235 + 22]
    for i, (x, y, r, zf) in enumerate(lower):
        log(a, x, y, r, zf, 7, 0.4*i, ENDS[i % 3], (0.7 + 1.9*i, 3.3 + 2.3*i))
    for x, y, r, zf in thin:
        log(a, x, y, r, zf, 5, 0.3, CUT2)
    for i, (pts, zf) in enumerate(upper):                                                         # [116 + 6] eight three-sided, six four-sided; six tool marks
        split(a, pts, zf, ENDS[(i + 1) % 3], mark=i in (0, 3, 5, 8, 10, 13))


# ----------------------------------------------------------------------------
# herbpair
# ----------------------------------------------------------------------------
def turn(a, cx, cz, prof, n, key, drops=None, phase=0.0):
    """Lathe prof = [(radius, y)] about the vertical through (cx, cz): 2n triangles a band. key(i, k) colours facet k
    of band i. drops[i] moves the reference point for band i down, for a band that faces up and inward."""
    R = [[(cx + r*cos(phase + tau*k/n), y, cz + r*sin(phase + tau*k/n)) for k in range(n)] for r, y in prof]
    for i in range(len(prof) - 1):
        ref = (cx, (prof[i][1] + prof[i + 1][1])/2 - (drops[i] if drops else 0.0), cz)
        band(a, R[i], R[i + 1], (lambda k, i=i: key(i, k)), ref)
    return R


def blob(a, c, r, n, pad, keys, seed=0.0, tie=None):
    """A leaf mass (pad 4n, tuft 2n triangles): keys = (under, side, top). tie carries the nearest rim vertex to a point
    inside its support."""
    rim, sh = [], []
    for k in range(n):
        t = seed + tau*k/n
        f = 1.0 + 0.12*sin(2.3*k + 5.0*seed)
        rim.append((c[0] + r[0]*f*cos(t), c[1], c[2] + r[2]*f*sin(t)))
        sh.append((c[0] + 0.62*r[0]*f*cos(t), c[1] + 0.45*r[1], c[2] + 0.62*r[2]*f*sin(t)))
    if tie:
        rim[min(range(n), key=lambda k: dot(sub(rim[k], tie), sub(rim[k], tie)))] = tie
    hi, lo = (c[0], c[1] + 0.8*r[1], c[2]), (c[0], c[1] - 0.55*r[1], c[2])
    for k in range(n):
        j = (k + 1) % n
        out(a, [lo, rim[k], rim[j]], c, keys[0])
        if pad:
            out(a, [rim[k], rim[j], sh[j]], c, keys[1])
            out(a, [rim[k], sh[j], sh[k]], c, keys[1])
            out(a, [sh[k], sh[j], hi], c, keys[2])
        else:
            out(a, [rim[k], rim[j], hi], c, keys[2] if k % 2 else keys[1])


def spike(a, b, tip, w, key):
    """One bright stem: three faces from a small foot at b to a point. 3 triangles."""
    base = [(b[0] + w*cos(tau*k/3), b[1], b[2] + w*sin(tau*k/3)) for k in range(3)]
    for k in range(3):
        out(a, [base[k], base[(k + 1) % 3], tip], b, key)


def octa(a, c, r, key):
    """A bud or a flower: 8 triangles."""
    eq = [(c[0] + r, c[1], c[2]), (c[0], c[1], c[2] + r), (c[0] - r, c[1], c[2]), (c[0], c[1], c[2] - r)]
    for k in range(4):
        j = (k + 1) % 4
        out(a, [(c[0], c[1] - r, c[2]), eq[k], eq[j]], c, key)
        out(a, [eq[k], eq[j], (c[0], c[1] + r, c[2])], c, key)


def pot(a, cx, cz, s, chips):
    """Terracotta pot scaled by s, base at y -0.04: tapered body, a rim rolled out and over, soil. chips are the
    facets of the rim that show pale. 8 sides: 4 bands and the soil, 70 triangles. Returns the height of the soil."""
    P = lambda r, y: (r*s, -0.04 + (y + 0.04)*s)
    tone = lambda i, k: CHIP if (i == 2 and k in chips) or (i == 0 and k == 6) else (TERRA2 if i == 0 and k % 2 else TERRA)
    prof = [P(0.12, -0.04), P(0.175, 0.27), P(0.205, 0.285), P(0.195, 0.32), P(0.16, 0.30)]
    R = turn(a, cx, cz, prof, 8, tone, drops=(0, 0, 0, 1.0), phase=0.2)
    fan(a, R[-1], (0x3B2B22, 'matte'), (cx, -1.0, cz))
    return prof[-1][1]


def herbpair(a, lod):
    bx, bz, sx, sz, ss = -0.24, 0.0, 0.27, 0.06, 0.72
    if lod == 1:
        for cx, cz, s in ((bx, bz, 1.0), (sx, sz, ss)):
            P = lambda r, y: (r*s, -0.04 + (y + 0.04)*s)
            R = turn(a, cx, cz, [P(0.12, -0.04), P(0.19, 0.27), P(0.20, 0.32)], 5, lambda i, k: TERRA)   # [40]
            fan(a, R[-1], (0x3B2B22, 'matte'), (cx, -1.0, cz))                                    # [6]
        blob(a, (bx, 0.46, bz), (0.13, 0.30, 0.13), 4, False, (ROSE2, ROSE2, ROSE))               # [8] rosemary, standing in the soil
        spike(a, (bx + 0.03, 0.30, bz), (bx + 0.05, 0.75, bz - 0.02), 0.02, STEM)                 # [3]
        top = -0.04 + 0.36*ss
        blob(a, (sx, top + 0.03, sz), (0.14, 0.10, 0.14), 4, False, (NAST, NAST, NAST))           # [8] nasturtium mound, bedded in the pot
        a.tube((sx + 0.08, top + 0.02, sz + 0.06), (sx + 0.18, 0.02, sz + 0.20), 0.016, NAST[0], 'leaf', sides=3, cap=False)   # [6] a trail
        octa(a, (sx + 0.13, top - 0.10, sz + 0.13), 0.035, BLOOM)                                 # [8] one flower on it
        return
    soil = pot(a, bx, bz, 1.0, (1, 4))                                                            # [70]
    soil2 = pot(a, sx, sz, ss, (6,))                                                              # [70]
    # rosemary: five upright masses, each on a stem that stands in the soil, seven more bright stems, four gold dots   [128]
    for i, (dx, dz, y, ry) in enumerate(((0.0, 0.0, 0.50, 0.26), (0.07, 0.03, 0.44, 0.22), (-0.07, 0.04, 0.45, 0.24), (0.02, -0.08, 0.43, 0.21),
                                         (-0.03, 0.08, 0.41, 0.20))):
        c = (bx + dx, y, bz + dz)
        blob(a, c, (0.065, ry, 0.065), 6, False, (ROSE2, ROSE2, ROSE), seed=0.9*i)                # [60]
        spike(a, (c[0], soil - 0.02, c[2]), (c[0] + 0.02*dx, y + 0.8*ry + 0.05, c[2]), 0.014, STEM)   # [15]
        if i < 4:
            octa(a, (c[0], y + 0.8*ry, c[2]), 0.016, BLOOM)                                       # [32]
    for k in range(7):                                                                            # [21]
        t = 0.6 + tau*k/7
        spike(a, (bx + 0.10*cos(t), soil - 0.02, bz + 0.10*sin(t)), (bx + 0.16*cos(t), 0.50 + 0.04*(k % 3), bz + 0.16*sin(t)), 0.012, STEM)
    # nasturtium: a low mound, four trails over the rim, nine round leaves, six flowers          [210]
    top = soil2
    blob(a, (sx, top + 0.03, sz), (0.15, 0.10, 0.15), 6, True, (NAST, NAST, (0x86B25C, 'leaf')))  # [24]
    trails = []
    for k, (t, drop) in enumerate(((0.3, 0.02), (1.3, 0.10), (2.5, 0.16), (5.4, 0.06))):
        d = (cos(t), sin(t))
        p0, p1, p2 = (sx + 0.08*d[0], top + 0.03, sz + 0.08*d[1]), (sx + 0.165*d[0], top + 0.07, sz + 0.165*d[1]), (sx + 0.215*d[0], drop, sz + 0.215*d[1])
        a.tube(p0, p1, 0.011, NAST[0], 'leaf', sides=3, cap=False)                                # [48]
        a.tube(p1, p2, 0.011, NAST[0], 'leaf', sides=3, cap=False)
        trails.append((p1, p2))
    leaves = [(trails[0][0], 0.055), (trails[1][0], 0.06), (trails[2][0], 0.055), (trails[3][0], 0.06)]
    leaves += [(cen([p1, p2]), 0.05) for p1, p2 in trails] + [((sx - 0.05, top + 0.09, sz - 0.04), 0.055)]
    for i, (p, r) in enumerate(leaves):                                                           # [90] each leaf has a vertex on its stalk
        blob(a, (p[0] + 0.02*cos(2.0*i), p[1] + 0.012, p[2] + 0.02*sin(2.0*i)), (r, 0.3*r, r), 5, False, (NAST, NAST, (0x86B25C, 'leaf')),
             seed=0.7*i, tie=p if i < 8 else (sx, top + 0.06, sz))
    for p1, p2 in trails:
        octa(a, (p1[0] + 0.4*(p2[0] - p1[0]), p1[1] + 0.4*(p2[1] - p1[1]), p1[2] + 0.4*(p2[2] - p1[2])), 0.026, BLOOM)   # [32]
    for dx, dz in ((0.06, -0.07), (-0.08, 0.05)):
        octa(a, (sx + dx, top + 0.085, sz + dz), 0.026, BLOOM)                                    # [16]


# ----------------------------------------------------------------------------
# airer
# ----------------------------------------------------------------------------
def drape(a, x0, x1, z, y, prof, key, t=0.012):
    """Cloth over a rung at (z, y): a folded solid t thick. prof = [(dz, dy)] runs from the front hem, over the rung,
    to the back hem; its first half hangs in front of the rung. 8 triangles a fold, 4 for the two hems."""
    n = len(prof)
    O = [(z + dz, y + dy) for dz, dy in prof]
    I = [(z + dz - t*(1 if i < n//2 else (-1 if i > n//2 else 0)), y + dy - (t if i == n//2 else 0.0)) for i, (dz, dy) in enumerate(prof)]
    for i in range(n - 1):
        sec = [O[i], O[i + 1], I[i + 1], I[i]]
        c = ((x0 + x1)/2, sum(p[1] for p in sec)/4, sum(p[0] for p in sec)/4)
        for p, q in ((O[i], O[i + 1]), (I[i], I[i + 1])):
            out(a, [(x0, p[1], p[0]), (x1, p[1], p[0]), (x1, q[1], q[0]), (x0, q[1], q[0])], c, key)
        for x in (x0, x1):
            out(a, [(x, p[1], p[0]) for p in sec], c, key)
        if i in (0, n - 2):
            e = 0 if i == 0 else n - 1
            out(a, [(x0, O[e][1], O[e][0]), (x1, O[e][1], O[e][0]), (x1, I[e][1], I[e][0]), (x0, I[e][1], I[e][0])], c, key)


def tent(a, x0, x1, z, y, f, b, key):
    """Middle level: cloth over a rung as a closed ridge, read from both sides. 6 triangles."""
    F, T, B = (x0, y - f, z + 0.05), (x0, y + 0.02, z), (x0, y - b, z - 0.05)
    c = ((x0 + x1)/2, y - 0.2, z)
    for p, q in ((F, T), (T, B)):
        out(a, [p, (x1, p[1], p[2]), (x1, q[1], q[2]), q], c, key)
    for x in (x0, x1):
        out(a, [(x, F[1], F[2]), (x, T[1], T[2]), (x, B[1], B[2])], c, key)


def airer(a, lod):
    steel = (0xC8CDD0, 'metal')
    Z = lambda y: -0.34 + 0.64*(y + 0.04)/1.14                                                    # one leg of the X; the other is its mirror
    plain, towel, stripe, pin, sock = ('trim', 'matte'), ('accent', 'matte'), (0xDCE3EA, 'matte'), (0x3C5A8A, 'matte'), (0x4C4F58, 'matte')
    n = 4 if lod == 0 else 3
    for sx in (-1, 1):                                                                            # legs [32 / 24]
        for sz in (-1, 1):
            a.tube((sx*0.70, -0.04, sz*Z(-0.04)), (sx*0.70, 1.10, sz*Z(1.10)), 0.011, steel[0], 'metal', sides=n, cap=False)
    rungs = [(1.10, 1), (1.10, -1), (0.80, 1), (0.80, -1)] + ([(0.45, 1), (0.45, -1)] if lod == 0 else [])
    for y, sz in rungs:                                                                           # rungs [48 / 24]
        a.tube((-0.74, y, sz*Z(y)), (0.74, y, sz*Z(y)), 0.008, steel[0], 'metal', sides=n, cap=False)
    zt, zm, zl = Z(1.10), Z(0.80), Z(0.45)
    if lod == 1:
        tent(a, -0.58, -0.10, zt, 1.10, 0.62, 0.50, plain)                                        # [6] plain shirt, front top rung
        tent(a, 0.08, 0.54, -zt, 1.10, 0.48, 0.60, stripe)                                        # [6] striped shirt, back top rung
        tent(a, 0.00, 0.50, zm, 0.80, 0.52, 0.40, towel)                                          # [6] towel, front middle rung
        tent(a, -0.52, -0.30, -zm, 0.80, 0.22, 0.26, sock)                                        # [6] something small
        for k in range(3):                                                                        # [12] pinstripes on both faces, 12 mm proud
            x = 0.16 + 0.12*k
            for s, ln in ((1, 0.48), (-1, 0.60)):
                zz = lambda h: -zt + s*(0.05*(1.12 - h)/(ln + 0.02) + 0.012)
                h0, h1 = 1.10 - ln + 0.04, 1.02
                out(a, [(x, h0, zz(h0)), (x + 0.025, h0, zz(h0)), (x + 0.025, h1, zz(h1)), (x, h1, zz(h1))], (x, 0.8, -zt), pin)
        return
    for sx in (-1, 1):                                                                            # [12] spreader stays
        a.tube((sx*0.70, 0.30, Z(0.30)), (sx*0.70, 0.30, -Z(0.30)), 0.007, steel[0], 'metal', sides=3, cap=False)
        for sz in (-1, 1):
            a.box((sx*0.70, -0.025, sz*Z(-0.04)), (0.035, 0.03, 0.045), RUBBER[0], 'rubber')      # [48] feet
    hang = lambda f, b, sag, sw: [(0.022 + sw, -f), (0.022 + sag, -f/2), (0.0, 0.02), (-0.022 - sag, -b/2), (-0.022 - sw, -b)]

    def strip(x0, x1, zr, y, s, ln, sag, sw, d0, d1, key):
        """A stripe on the lower half of one hanging side (s = 1 the side towards +Z), from d0 to d1 above its hem,
        parallel to the cloth and 12 mm proud of it."""
        zz = lambda d: zr + s*(0.022 + sw + (sag - sw)*d/(ln/2) + 0.012)
        out(a, [(x0, y - ln + d0, zz(d0)), (x1, y - ln + d0, zz(d0)), (x1, y - ln + d1, zz(d1)), (x0, y - ln + d1, zz(d1))], (x0, y - ln/2, zr), key)
    # plain shirt over the front top rung: body, two sleeves, collar                              [72]
    drape(a, -0.58, -0.10, zt, 1.10, hang(0.62, 0.50, 0.025, 0.035), plain)
    for s in (-1, 1):
        a.beam((-0.34 + s*0.23, 1.06, zt + 0.012), (-0.34 + s*0.31, 0.74, zt + 0.025), 0.014, 'trim', 'matte', depth=0.11)   # starts in the body
    a.box((-0.34, 1.13, zt), (0.14, 0.03, 0.07), 'trim', 'matte')
    # striped shirt over the back top rung, with four pinstripes on each hanging half             [88]
    drape(a, 0.08, 0.54, -zt, 1.10, hang(0.48, 0.60, 0.02, 0.03), stripe)
    for s in (-1, 1):
        a.beam((0.31 + s*0.22, 1.06, -zt - 0.012), (0.31 + s*0.30, 0.72, -zt - 0.025), 0.014, stripe[0], 'matte', depth=0.11)
    a.box((0.31, 1.13, -zt), (0.14, 0.03, 0.07), stripe[0], 'matte')
    for k in range(4):
        x = 0.13 + 0.10*k
        for s, ln in ((1, 0.48), (-1, 0.60)):
            strip(x, x + 0.02, -zt, 1.10, s, ln, 0.02, 0.03, 0.0, ln/2, pin)
    # towel over the front middle rung, two pale bands near each hem                              [44]
    drape(a, 0.00, 0.50, zm, 0.80, hang(0.52, 0.40, 0.02, 0.025), towel)
    for s, ln in ((1, 0.52), (-1, 0.40)):
        strip(0.0, 0.50, zm, 0.80, s, ln, 0.02, 0.025, 0.05, 0.10, (0xF1DFBF, 'matte'))
        strip(0.0, 0.50, zm, 0.80, s, ln, 0.02, 0.025, 0.13, 0.15, (0xF1DFBF, 'matte'))
    # two small things: a cloth on the back middle rung, a pair of socks low at the front         [40]
    drape(a, -0.52, -0.30, -zm, 0.80, [(0.03, -0.22), (0.0, 0.02), (-0.03, -0.26)], sock)
    drape(a, -0.45, -0.33, zl, 0.45, [(0.03, -0.20), (0.0, 0.02), (-0.03, -0.14)], (0xC54E43, 'matte'))


def create(a):
    for name, fn in (('wheelie', wheelie), ('logshed', logshed), ('herbpair', herbpair), ('airer', airer)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
