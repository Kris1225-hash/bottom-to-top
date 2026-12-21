"""Bottom to Top · group 71 · River Street, South Yorkshire: cutlers, rolling, grinders. LOD 0, 1 and 2 each.

Metres. One 'body' part each, floor origin at the centre, +Z faces the street. Walls at x +-10 and z +-7, base to
y -1.20. Brick is the 'wall' colour with the 'stone' material; the base is blue engineering brick; roofs are 'slate';
strings, quoins and plaques are 'stone'; cast iron, frames and rainwater goods are metal or 'trim'; doors 'door';
painted ironwork and mouldings 'accent'.

Every building has a central door (x +-0.9, y 0..2.35) and the plain plaque above it: x +-1.60, y 2.505..3.055
(centre y 2.78), visible face at z 7.030; nothing else touches it, so the whole 3.20 x 0.55 face is clear.
Projections: front details stand no more than 0.07 below y 2.6 (window sills) and 0.33 above it; sides 0.12; back
0.28. Window bars stand 40 and 58 mm off the wall over glass at 16 mm, so the lights are really divided.

cutlers   three storeys, eaves y 9.0, slate hip to a ridge at y 12.2 (x +-4.2). A gabled loading dormer rises flush
          from the front wall at x +-1.6 to y 11.6 with a hoist beam to z 7.33; two small dormers on the front slope;
          a stepped stack at the back right to y 14.0 (pots to 14.5). Quoins, two strings and a cornice; tall
          six-row windows on both end walls; downpipes on the end walls.
rolling   two gables to the street, eaves y 7.5, ridges at x +-5, y 10.4, with one long ridge ventilator on the left
          bay to y 11.0. An inset loading shutter (x 2.6..7.4, y 0..4.6, 0.45 deep) in the right bay, five uneven
          brick piers that start at y 2.6, warm upper glazing, a row of blue and buff lozenges in each gable, stone
          copings, and a bricked-up arched entrance in the -X side wall (z 1.9..4.5).
grinders  two storeys, cream window bands, green cornice at y 8.3..8.5 under a flat parapet to y 9.1 on the front
          only; three sawteeth behind it (north lights facing the street, tops y 10.6); a stair turret at the
          front left (x -10..-6.4, z 3.4..7) to a cornice at y 12.3 and a slate cap at y 13.2; a wide chimney on
          the back wall (x 2.8..6.2, 0.26 proud) with its stack to y 11.4 (pots to 11.85).

Triangles, counted by hand from the primitives:  cutlers 1,581 / 225 / 65 (2,150 / 350 / 84),
rolling 972 / 208 / 50 (1,780 / 324 / 76), grinders 1,422 / 194 / 80 (1,960 / 336 / 84). Nothing was run.
"""
BRICK, BLUEB, STONEK, SLATE, TRIM, DOOR, ACC = ('wall', 'stone'), (0x3A4654, 'stone'), ('stone', 'matte'), ('slate', 'roof'), ('trim', 'paint'), ('door', 'paint'), ('accent', 'paint')
IRON, GLASSD, GLASSW, SHADOW, OXIDE, CREAMB, NORTH, OLD = (0x2B2F31, 'metal'), (0x2B3A40, 'window'), (0x7F7974, 'office'), (0x5A3A2E, 'matte'), (0x8A3B2A, 'metal'), (0xD8CBA6, 'matte'), (0x8FA6AA, 'window'), (0x7A4232, 'stone')

F = lambda u, v, w: (u, v, w)
B = lambda u, v, w: (u, v, -w)
L = lambda u, v, w: (-w, v, u)
R = lambda u, v, w: (w, v, u)
FACES = ((F, 10.0, 7.0), (B, 10.0, 7.0), (L, 7.0, 10.0), (R, 7.0, 10.0))


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, key, toward=False):
    """Triangle or quad wound to look away from the point c, or towards it."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if (dot(n, sub(cen(pts), c)) < 0) != toward:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def Q(a, P, u0, u1, v0, v1, w, key):
    """Upright quad in the frame P, facing outward (+w). 2 triangles."""
    out(a, [P(u0, v0, w), P(u1, v0, w), P(u1, v1, w), P(u0, v1, w)], P((u0 + u1)/2, (v0 + v1)/2, w - 1.0), key)


def H(a, P, u0, u1, v, w0, w1, key, up=True):
    """Level quad at height v. 2 triangles."""
    out(a, [P(u0, v, w0), P(u1, v, w0), P(u1, v, w1), P(u0, v, w1)], P((u0 + u1)/2, v - (1.0 if up else -1.0), (w0 + w1)/2), key)


def E(a, P, u, v0, v1, w0, w1, key, side):
    """Return face at constant u, facing side (+1 or -1) along u. 2 triangles."""
    out(a, [P(u, v0, w0), P(u, v1, w0), P(u, v1, w1), P(u, v0, w1)], P(u - side, (v0 + v1)/2, (w0 + w1)/2), key)


def strip(a, P, u0, u1, v0, v1, wo, proud, key):
    """A projecting string course: face, top, and a painted shadow underneath. 6 triangles."""
    Q(a, P, u0, u1, v0, v1, wo + proud, key)
    H(a, P, u0, u1, v1, wo, wo + proud, key)
    H(a, P, u0, u1, v0, wo, wo + proud, SHADOW, False)


def window(a, P, u0, u1, v0, v1, wo, nx, ny, lod, glass=GLASSD):
    """Close-barred metal window: glass 16 mm off the wall, uprights at 40 mm, rails at 58 mm, a brick sill and an
    iron lintel. 2 triangles at levels 1 and 2; 2*nx + 2*ny + 14 at level 0."""
    Q(a, P, u0, u1, v0, v1, wo + 0.016, glass)
    if lod:
        return
    b, wa, wb = 0.05, wo + 0.040, wo + 0.058
    Q(a, P, u0, u0 + b, v0, v1, wa, TRIM)
    Q(a, P, u1 - b, u1, v0, v1, wa, TRIM)
    Q(a, P, u0, u1, v1 - b, v1, wb, TRIM)
    Q(a, P, u0, u1, v0, v0 + b, wb, TRIM)
    for i in range(1, nx):
        u = u0 + (u1 - u0)*i/nx
        Q(a, P, u - 0.018, u + 0.018, v0, v1, wa, TRIM)
    for j in range(1, ny):
        v = v0 + (v1 - v0)*j/ny
        Q(a, P, u0, u1, v - 0.018, v + 0.018, wb, TRIM)
    strip(a, P, u0 - 0.06, u1 + 0.06, v0 - 0.12, v0, wo, 0.07, (0x7E4636, 'stone'))                # bullnose brick sill
    Q(a, P, u0 - 0.06, u1 + 0.06, v1, v1 + 0.14, wo + 0.016, IRON)                                 # cast iron lintel


def pipe(a, P, u, v0, v1, wo, lod, key):
    """Downpipe 0.11 proud with a hopper head. 24 triangles at level 0, 8 at level 1."""
    a.tube(P(u, v0, wo + 0.06), P(u, v1, wo + 0.06), 0.05, key[0], key[1], sides=6 if lod == 0 else 4, cap=False)
    if lod == 0:
        a.box(P(u, v1, wo + 0.06), (0.12, 0.24, 0.12), key[0], key[1])


def door_and_plaque(a, lod):
    """Central door and the blank plaque. 66 triangles at level 0, 12 at level 1, 4 at level 2.
    The door: a panelled leaf (x +-0.9, y 0.08..2.0) with stiles and rails standing 34 mm in front of its four
    inset panels, a fanlight above (y 2.06..2.35), a brass handle and latch plate, a stone threshold, and a folded
    'trim' frame 0.10 wide round it (x +-1.0, top y 2.45). Nothing reaches the plaque, which starts at y 2.505."""
    Q(a, F, -0.9, 0.9, 0.0, 2.35, 7.016, DOOR)
    Q(a, F, -1.6, 1.6, 2.505, 3.055, 7.03, STONEK)
    if lod == 2:
        return
    for u0, u1, v0, v1 in ((-1.0, -0.9, 0.0, 2.45), (0.9, 1.0, 0.0, 2.45), (-0.9, 0.9, 2.35, 2.45)):   # the frame's face
        Q(a, F, u0, u1, v0, v1, 7.06, TRIM)
    Q(a, F, -0.9, 0.9, 2.06, 2.35, 7.034, GLASSW)                                                 # fanlight
    if lod:
        return
    E(a, F, -0.9, 0.0, 2.35, 7.016, 7.06, TRIM, 1)                                                # the frame folds back to the door
    E(a, F, 0.9, 0.0, 2.35, 7.016, 7.06, TRIM, -1)
    H(a, F, -0.9, 0.9, 2.35, 7.016, 7.06, TRIM, False)
    Q(a, F, -0.9, 0.9, 0.0, 0.08, 7.034, STONEK)                                                  # threshold
    Q(a, F, -0.9, 0.9, 2.0, 2.06, 7.05, TRIM)                                                     # transom under the fanlight
    for u in (-0.3, 0.3):
        Q(a, F, u - 0.015, u + 0.015, 2.06, 2.35, 7.05, TRIM)                                     # fanlight bars
    for u0, u1 in ((-0.9, -0.76), (-0.07, 0.07), (0.76, 0.9)):                                    # stiles
        Q(a, F, u0, u1, 0.08, 2.0, 7.05, DOOR)
    for v0, v1 in ((0.08, 0.30), (0.95, 1.11), (1.86, 2.0)):                                      # rails, between the stiles
        Q(a, F, -0.76, -0.07, v0, v1, 7.05, DOOR)
        Q(a, F, 0.07, 0.76, v0, v1, 7.05, DOOR)
    Q(a, F, 0.775, 0.885, 0.93, 1.13, 7.066, (0xC9A24A, 'metal'))                                 # brass latch plate
    a.box((0.83, 1.03, 7.078), (0.03, 0.12, 0.024), 0xC9A24A, 'metal')                            # brass handle
    H(a, F, -1.6, 1.6, 3.055, 7.0, 7.03, STONEK)
    H(a, F, -1.6, 1.6, 2.505, 7.0, 7.03, SHADOW, False)
    E(a, F, -1.6, 2.505, 3.055, 7.0, 7.03, STONEK, -1)
    E(a, F, 1.6, 2.505, 3.055, 7.0, 7.03, STONEK, 1)


def sides4(a, x0, x1, y0, y1, z0, z1, key):
    """The four upright faces of a box. 8 triangles."""
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    for pts in ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
                [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)]):
        out(a, pts, c, key)


def lid(a, x0, x1, y, z0, z1, key):
    out(a, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], (0.0, y - 1.0, 0.0), key)


# ----------------------------------------------------------------------------
# cutlers
# ----------------------------------------------------------------------------
def cutlers(a, lod):
    a.asset('cutlers', lod)
    near, far = lod == 0, lod == 2
    for P, hu, wo in FACES:
        if far:
            Q(a, P, -hu, hu, -1.2, 9.0, wo, BRICK)
        else:
            Q(a, P, -hu, hu, -1.2, 0.5, wo, BLUEB)
            Q(a, P, -hu, hu, 0.5, 9.0, wo, BRICK)
        # strings and cornice
        if near:
            strip(a, P, -hu - 0.10, hu + 0.10, 8.75, 9.0, wo, 0.10, STONEK)
            strip(a, P, -hu - 0.06, hu + 0.06, 3.25, 3.45, wo, 0.06, STONEK)
            if P is F or P is B:                                                                  # (the end walls' tall windows run through this level)
                strip(a, P, -hu - 0.05, hu + 0.05, 6.15, 6.30, wo, 0.05, STONEK)
        else:
            Q(a, P, -hu, hu, 8.75, 9.0, wo + 0.02, STONEK)
            if not far:
                Q(a, P, -hu, hu, 3.25, 3.45, wo + 0.02, STONEK)
    # slate hip
    C = (0.0, 5.0, 0.0)
    for s in (-1, 1):
        out(a, [(-10.0, 9.0, s*7.0), (10.0, 9.0, s*7.0), (4.2, 12.2, 0.0), (-4.2, 12.2, 0.0)], C, SLATE)
        out(a, [(s*10.0, 9.0, 7.0), (s*10.0, 9.0, -7.0), (s*4.2, 12.2, 0.0)], C, SLATE)
    if near:                                                                                      # quoins at all four corners
        for sx, SP in ((1, R), (-1, L)):
            for sz, FP in ((1, F), (-1, B)):
                for k in range(6):
                    y = 0.6 + 1.35*k
                    l1, l2 = (0.9, 0.5) if k % 2 == 0 else (0.5, 0.9)
                    u0, u1 = sorted((sx*(10.0 - l1), sx*10.0))
                    Q(a, FP, u0, u1, y, y + 0.7, 7.03, STONEK)
                    z0, z1 = sorted((sz*(7.0 - l2), sz*7.0))
                    Q(a, SP, z0, z1, y, y + 0.7, 10.03, STONEK)
    # windows
    if far:
        for v0, v1 in ((0.8, 2.5), (3.9, 5.9), (6.7, 8.5)):
            Q(a, F, -8.4, -2.2, v0, v1, 7.016, GLASSD)
            Q(a, F, 2.2, 8.4, v0, v1, 7.016, GLASSD)
        Q(a, B, -8.0, 8.0, 3.9, 5.9, 7.016, GLASSD)
        Q(a, B, -8.0, 8.0, 6.7, 8.5, 7.016, GLASSD)
        for P in (L, R):
            Q(a, P, -4.2, 4.2, 3.9, 8.4, 10.016, GLASSD)
    else:
        for x in (-7.6, -5.3, -3.0, 3.0, 5.3, 7.6):
            window(a, F, x - 0.75, x + 0.75, 0.8, 2.5, 7.0, 3, 3, lod)
        for v0, v1, g in ((3.9, 5.9, GLASSW), (6.7, 8.5, GLASSD)):
            for i in range(7):
                x = -7.65 + 2.55*i
                window(a, F, x - 0.75, x + 0.75, v0, v1, 7.0, 3, 3, lod, g)
        for v0, v1 in ((0.8, 2.5), (3.9, 5.9), (6.7, 8.5)):
            for x in (-7.2, -3.6, 0.0, 3.6, 7.2):
                window(a, B, x - 0.7, x + 0.7, v0, v1, 7.0, 2, 3, lod)
        for P in (L, R):                                                                          # the end walls: tall many-light windows
            for z in (-3.0, 3.0):
                window(a, P, z - 1.1, z + 1.1, 3.9, 8.4, 10.0, 4, 6, lod, GLASSW)
                window(a, P, z - 0.8, z + 0.8, 0.8, 2.5, 10.0, 3, 3, lod)
            pipe(a, P, -5.9, 0.0, 8.75, 10.0, lod, IRON)
            pipe(a, P, 5.9, 0.0, 8.75, 10.0, lod, IRON)
    door_and_plaque(a, lod)
    # loading dormer, flush with the front wall
    Q(a, F, -1.6, 1.6, 9.0, 10.6, 7.0, BRICK)
    out(a, [(-1.6, 10.6, 7.0), (1.6, 10.6, 7.0), (0.0, 11.6, 7.0)], C, BRICK)
    for s in (-1, 1):
        out(a, [(s*1.6, 10.6, 7.0), (0.0, 11.6, 7.0), (0.0, 11.6, 1.3125), (s*1.6, 10.6, 3.5)], C, SLATE)
        out(a, [(s*1.6, 9.0, 7.0), (s*1.6, 10.6, 7.0), (s*1.6, 10.6, 3.5)], C, BRICK)
    if not far:
        Q(a, F, -0.9, 0.9, 9.05, 10.5, 7.016, DOOR)
        for x in (-5.5, 5.5):                                                                     # two small dormers on the front slope
            Q(a, F, x - 0.7, x + 0.7, 9.9, 10.8, 5.03, BRICK)
            Q(a, F, x - 0.5, x + 0.5, 10.0, 10.7, 5.046, GLASSD)
            lid(a, x - 0.7, x + 0.7, 10.8, 3.06, 5.03, SLATE)
            for s in (-1, 1):
                out(a, [(x + s*0.7, 9.9, 5.03), (x + s*0.7, 10.8, 5.03), (x + s*0.7, 10.8, 3.06)], (x, 10.3, 4.3), BRICK)
    if near:
        a.box((0.0, 10.85, 7.15), (0.18, 0.20, 0.36), 0x3A2E26, 'matte')                          # hoist beam
        a.box((0.0, 10.65, 7.25), (0.10, 0.20, 0.10), IRON[0], IRON[1])                           # pulley block
    # stepped stack at the back right
    if far:
        sides4(a, 6.4, 8.2, 9.0, 14.0, -6.7, -5.3, BRICK)
        lid(a, 6.4, 8.2, 14.0, -6.7, -5.3, BRICK)
    else:
        for (x0, x1, z0, z1), y0, y1 in (((6.3, 8.3, -6.8, -5.2), 9.0, 11.2), ((6.5, 8.1, -6.6, -5.4), 11.2, 12.8), ((6.7, 7.9, -6.4, -5.6), 12.8, 14.0)):
            sides4(a, x0, x1, y0, y1, z0, z1, BRICK)
            lid(a, x0, x1, y1, z0, z1, STONEK)                                                      # each step's ledge, and the top
        if near:
            for x in (7.0, 7.6):
                a.tube((x, 14.0, -6.0), (x, 14.5, -6.0), 0.14, 0xB5653C, 'matte', sides=6, cap=True)


# ----------------------------------------------------------------------------
# rolling
# ----------------------------------------------------------------------------
def rolling(a, lod):
    a.asset('rolling', lod)
    near, far = lod == 0, lod == 2
    C = (0.0, 4.0, 0.0)
    if far:
        for P, hu, wo in FACES:
            Q(a, P, -hu, hu, -1.2, 7.5, wo, BRICK)
        Q(a, F, 2.6, 7.4, 0.0, 4.6, 7.016, DOOR)
    else:
        Q(a, F, -10.0, 10.0, -1.2, 0.0, 7.0, BLUEB)
        Q(a, F, -10.0, 2.6, 0.0, 0.45, 7.0, BLUEB)
        Q(a, F, 7.4, 10.0, 0.0, 0.45, 7.0, BLUEB)
        Q(a, F, -10.0, 2.6, 0.45, 7.5, 7.0, BRICK)
        Q(a, F, 7.4, 10.0, 0.45, 7.5, 7.0, BRICK)
        Q(a, F, 2.6, 7.4, 4.6, 7.5, 7.0, BRICK)
        for P, hu, wo in FACES[1:]:
            Q(a, P, -hu, hu, -1.2, 0.45, wo, BLUEB)
            Q(a, P, -hu, hu, 0.45, 7.5, wo, BRICK)
        # the inset loading shutter
        m = (5.0, 2.3, 6.8)
        for x in (2.6, 7.4):
            out(a, [(x, 0.0, 7.0), (x, 4.6, 7.0), (x, 4.6, 6.55), (x, 0.0, 6.55)], m, SHADOW, True)
        out(a, [(2.6, 4.6, 7.0), (7.4, 4.6, 7.0), (7.4, 4.6, 6.55), (2.6, 4.6, 6.55)], m, SHADOW, True)
        out(a, [(2.6, 0.0, 7.0), (7.4, 0.0, 7.0), (7.4, 0.0, 6.55), (2.6, 0.0, 6.55)], m, STONEK, True)
        Q(a, F, 2.6, 7.4, 0.0, 4.6, 6.55, DOOR)
        Q(a, F, 2.7, 7.3, 0.0, 0.2, 6.568, (0xB89A3A, 'paint'))                                   # worn yellow safety edge
        for u0, u1 in ((2.6, 2.7), (7.3, 7.4)):
            Q(a, F, u0, u1, 0.0, 4.6, 6.586, (0x7C868A, 'metal'))                                 # guide rails
        if near:
            a.box((5.0, 0.32, 6.59), (0.30, 0.10, 0.05), 0x7C868A, 'metal')                       # latch
        if near:
            for k in range(6):
                y = 0.5 + 0.7*k
                Q(a, F, 2.65, 7.35, y, y + 0.05, 6.566, IRON)
    # two gables and their roofs
    for c in (-5.0, 5.0):
        for z in (7.0, -7.0):
            out(a, [(c - 5.0, 7.5, z), (c + 5.0, 7.5, z), (c, 10.4, z)], C, BRICK)
        for s in (-1, 1):
            out(a, [(c + s*5.0, 7.5, -7.0), (c + s*5.0, 7.5, 7.0), (c, 10.4, 7.0), (c, 10.4, -7.0)], (c, 7.0, 0.0), SLATE)
    # the long ridge ventilator on the left bay
    V, vc = (0x6E7B80, 'metal'), (-5.0, 10.4, 0.0)
    for s in (-1, 1):
        out(a, [(-5.0 + s*0.55, 10.05, -5.5), (-5.0 + s*0.55, 10.05, 5.5), (-5.0 + s*0.55, 10.70, 5.5), (-5.0 + s*0.55, 10.70, -5.5)], vc, V)
        out(a, [(-5.0 + s*0.70, 10.65, -5.5), (-5.0 + s*0.70, 10.65, 5.5), (-5.0, 11.0, 5.5), (-5.0, 11.0, -5.5)], vc, V)
        if near:
            for y in (10.25, 10.47):
                out(a, [(-5.0 + s*0.57, y, -5.4), (-5.0 + s*0.57, y, 5.4), (-5.0 + s*0.57, y + 0.08, 5.4), (-5.0 + s*0.57, y + 0.08, -5.4)], vc, IRON)
    for z in (-5.5, 5.5):
        e = [(-5.55, 10.05, z), (-4.45, 10.05, z), (-4.45, 10.70, z), (-5.0, 11.0, z), (-5.55, 10.70, z)]
        for i in range(1, 4):
            out(a, [e[0], e[i], e[i + 1]], vc, V)
    if far:
        for c in (-5.0, 5.0):
            Q(a, F, c - 4.0, c + 4.0, 5.1, 7.0, 7.016, GLASSW)
        for P in (L, R):
            Q(a, P, -5.4, 5.4, 3.6, 6.6, 10.016, GLASSD)
        Q(a, B, -8.6, 8.6, 3.4, 5.6, 7.016, GLASSD)
        Q(a, F, -0.9, 0.9, 0.0, 2.35, 7.016, DOOR)
        Q(a, F, -1.6, 1.6, 2.505, 3.055, 7.03, STONEK)
        return
    door_and_plaque(a, lod)
    # five uneven piers on the front, starting above the pavement
    # (the two inner ones stand at x -2.3..-1.8 and 1.8..2.5, clear of both ends of the plaque at x +-1.6)
    for x, w in ((-9.5, 0.8), (-5.9, 1.0), (-2.05, 0.5), (2.15, 0.7), (9.5, 0.8)):
        Q(a, F, x - w/2, x + w/2, 2.6, 7.3, 7.30, BRICK)
        E(a, F, x - w/2, 2.6, 7.3, 7.0, 7.30, BRICK, -1)
        E(a, F, x + w/2, 2.6, 7.3, 7.0, 7.30, BRICK, 1)
        if near:
            H(a, F, x - w/2, x + w/2, 2.6, 7.0, 7.30, SHADOW, False)
        else:
            H(a, F, x - w/2, x + w/2, 7.3, 7.0, 7.30, BRICK)
    # string at the eaves, lozenges and copings in the gables
    for P, hu, wo in FACES:
        if near:
            strip(a, P, -hu - 0.06, hu + 0.06, 7.3, 7.5, wo, 0.33 if P is F else 0.06, STONEK)   # on the front it caps the piers
        else:
            Q(a, P, -hu, hu, 7.3, 7.5, wo + 0.02, STONEK)
    for z, zr in ((7.0, 0.0), (-7.0, 0.0)):
        sgn = 1 if z > 0 else -1
        for c in (-5.0, 5.0):
            if near:
                for i in range(5):
                    x, h = c + (i - 2)*0.8, 0.22
                    out(a, [(x, 8.3 - h, z + sgn*0.02), (x + h, 8.3, z + sgn*0.02), (x, 8.3 + h, z + sgn*0.02), (x - h, 8.3, z + sgn*0.02)], C, BLUEB if i % 2 == 0 else STONEK)
                for s in (-1, 1):
                    out(a, [(c + s*5.0, 7.5, z + sgn*0.05), (c, 10.4, z + sgn*0.05), (c, 10.15, z + sgn*0.05), (c + s*5.0, 7.52, z + sgn*0.05)], C, STONEK)
            else:
                out(a, [(c - 2.0, 8.1, z + sgn*0.02), (c + 2.0, 8.1, z + sgn*0.02), (c + 2.0, 8.5, z + sgn*0.02), (c - 2.0, 8.5, z + sgn*0.02)], C, STONEK)
    # windows: plain below, warm above
    window(a, F, -8.6, -6.9, 0.9, 2.5, 7.0, 3, 3, lod)
    window(a, F, -4.9, -2.4, 0.9, 2.5, 7.0, 4, 3, lod)
    for u0, u1 in ((-8.6, -6.9), (-5.3, -3.95), (-3.8, -2.45), (-0.7, 0.7), (2.7, 4.1), (4.3, 5.7), (5.9, 7.3), (7.7, 9.0)):
        window(a, F, u0, u1, 5.1, 7.0, 7.0, 3, 3, lod, GLASSW)
    for z in (-4.5, -1.5, 1.5, 4.5):
        window(a, R, z - 0.9, z + 0.9, 3.6, 6.6, 10.0, 3, 4, lod)
    for z in (-4.5, -1.5):
        window(a, L, z - 0.9, z + 0.9, 3.6, 6.6, 10.0, 3, 4, lod)
    window(a, L, 2.3, 4.1, 4.5, 6.6, 10.0, 3, 3, lod)
    for x in (-7.8, -5.0, -2.2, 2.2, 5.0, 7.8):
        window(a, B, x - 0.75, x + 0.75, 3.4, 5.6, 7.0, 2, 3, lod)
    Q(a, B, -0.8, 0.8, 0.0, 2.3, 7.016, DOOR)
    # the older entrance in the -X side, bricked up under its stone arch
    Q(a, L, 1.9, 4.5, 0.0, 3.4, 10.016, OLD)
    if near:
        Q(a, L, 1.7, 4.7, 3.4, 3.75, 10.034, STONEK)
        Q(a, L, 1.7, 1.9, 0.0, 3.4, 10.034, STONEK)
        Q(a, L, 4.5, 4.7, 0.0, 3.4, 10.034, STONEK)
        Q(a, L, 3.0, 3.4, 3.4, 3.95, 10.052, STONEK)                                              # keystone
    # oxide rainwater pipes
    pipe(a, R, -6.3, 0.0, 7.3, 10.0, lod, OXIDE)
    pipe(a, L, -6.3, 0.0, 7.3, 10.0, lod, OXIDE)
    pipe(a, B, 1.3, 0.0, 7.3, 7.0, lod, OXIDE)


# ----------------------------------------------------------------------------
# grinders
# ----------------------------------------------------------------------------
def grinders(a, lod):
    a.asset('grinders', lod)
    near, far = lod == 0, lod == 2
    C = (0.0, 4.0, 0.0)
    for v0, v1, key in ((-1.2, 0.5, BLUEB), (0.5, 2.75, CREAMB), (2.75, 4.3, BRICK), (4.3, 7.0, CREAMB), (7.0, 9.1, BRICK)):
        Q(a, F, -10.0, 10.0, v0, v1, 7.0, key)
    for P, hu, wo in FACES[1:]:
        if far:
            Q(a, P, -hu, hu, -1.2, 8.5, wo, BRICK)
        else:
            Q(a, P, -hu, hu, -1.2, 0.5, wo, BLUEB)
            Q(a, P, -hu, hu, 0.5, 8.5, wo, BRICK)
    # parapet: its back, its right-hand return, its coping, and the strip of flat roof behind it
    if not far:
        out(a, [(-6.4, 8.5, 6.7), (10.0, 8.5, 6.7), (10.0, 9.1, 6.7), (-6.4, 9.1, 6.7)], (0.0, 8.8, 9.0), BRICK)
        Q(a, R, 6.7, 7.0, 8.5, 9.1, 10.0, BRICK)
        H(a, F, -6.4, 10.0, 9.1, 6.7, 7.0, STONEK)
    lid(a, -6.4, 10.0, 8.5, 5.5, 6.7, (0x4A5258, 'roof'))
    # three sawteeth: north lights towards the street, slate backs
    for k in range(3):
        z0 = -7.0 + 12.5*k/3
        z1 = z0 + 12.5/3
        out(a, [(-10.0, 8.5, z1), (10.0, 8.5, z1), (10.0, 10.6, z1), (-10.0, 10.6, z1)], (0.0, 9.5, z1 - 1.0), NORTH)
        out(a, [(-10.0, 10.6, z1), (10.0, 10.6, z1), (10.0, 8.5, z0), (-10.0, 8.5, z0)], (0.0, 8.0, (z0 + z1)/2), SLATE)
        for x in (-10.0, 10.0):
            out(a, [(x, 8.5, z0), (x, 8.5, z1), (x, 10.6, z1)], C, BRICK)
        if near:
            for i in range(9):
                x = -9.0 + 2.25*i
                out(a, [(x - 0.04, 8.5, z1 + 0.03), (x + 0.04, 8.5, z1 + 0.03), (x + 0.04, 10.6, z1 + 0.03), (x - 0.04, 10.6, z1 + 0.03)], (x, 9.5, z1 - 1.0), TRIM)
    # stair turret at the front left
    Q(a, F, -10.0, -6.4, 9.1, 12.3, 7.0, BRICK)
    Q(a, L, 3.4, 7.0, 8.5, 12.3, 10.0, BRICK)
    out(a, [(-6.4, 8.5, 3.4), (-6.4, 8.5, 7.0), (-6.4, 12.3, 7.0), (-6.4, 12.3, 3.4)], (-8.2, 10.0, 5.2), BRICK)
    out(a, [(-10.0, 8.5, 3.4), (-6.4, 8.5, 3.4), (-6.4, 12.3, 3.4), (-10.0, 12.3, 3.4)], (-8.2, 10.0, 5.2), BRICK)
    apex = (-8.2, 13.2, 5.2)
    ring = [(-10.0, 12.3, 3.4), (-6.4, 12.3, 3.4), (-6.4, 12.3, 7.0), (-10.0, 12.3, 7.0)]
    for i in range(4):
        out(a, [ring[i], ring[(i + 1) % 4], apex], (-8.2, 12.0, 5.2), SLATE)
    # chimney on the back wall
    Q(a, B, 2.8, 6.2, -1.2, 8.5, 7.26, BRICK)
    E(a, B, 2.8, -1.2, 8.5, 7.0, 7.26, BRICK, -1)
    E(a, B, 6.2, -1.2, 8.5, 7.0, 7.26, BRICK, 1)
    sides4(a, 3.5, 5.5, 8.5, 11.2, -7.26, -6.6, BRICK)
    lid(a, 2.8, 6.2, 8.5, -7.26, -6.6, STONEK)
    if far:
        lid(a, 3.5, 5.5, 11.2, -7.26, -6.6, STONEK)
        Q(a, F, -5.7, -2.0, 0.8, 2.45, 7.016, GLASSD)
        Q(a, F, 2.0, 8.1, 0.8, 2.45, 7.016, GLASSD)
        Q(a, F, -5.7, 8.1, 4.5, 6.8, 7.016, GLASSW)
        for P in (L, R):
            Q(a, P, -5.7, 2.5, 4.5, 6.8, 10.016, GLASSD)
        Q(a, F, -0.9, 0.9, 0.0, 2.35, 7.02, DOOR)
        Q(a, F, -1.6, 1.6, 2.505, 3.055, 7.03, STONEK)
        return
    a.box((4.5, 11.3, -6.93), (2.2, 0.2, 0.70), 'stone', 'matte')
    if near:
        for x in (4.0, 5.0):
            a.tube((x, 11.4, -6.93), (x, 11.85, -6.93), 0.14, 0xB5653C, 'matte', sides=6, cap=True)
    door_and_plaque(a, lod)
    # green cornice, dentils and pilasters
    if near:
        strip(a, F, -10.0, 10.0, 8.3, 8.5, 7.0, 0.12, ACC)
        for i in range(20):
            u = -9.5 + i
            Q(a, F, u - 0.12, u + 0.12, 8.05, 8.3, 7.09, ACC)
            H(a, F, u - 0.12, u + 0.12, 8.05, 7.0, 7.09, SHADOW, False)
        for u in (-6.2, -1.3, 1.3, 9.7):
            # the two beside the door stop at y 2.455 and start again at y 3.105, leaving the plaque's field clear
            for v0, v1 in (((0.5, 2.455), (3.105, 8.05)) if abs(u) < 2.0 else ((0.5, 8.05),)):
                Q(a, F, u - 0.15, u + 0.15, v0, v1, 7.06, ACC)
                E(a, F, u - 0.15, v0, v1, 7.0, 7.06, ACC, -1)
                E(a, F, u + 0.15, v0, v1, 7.0, 7.06, ACC, 1)
                if v1 < 8.0:
                    H(a, F, u - 0.15, u + 0.15, v1, 7.0, 7.06, ACC)                               # end face on top of the lower length
                if v0 > 1.0:
                    H(a, F, u - 0.15, u + 0.15, v0, 7.0, 7.06, ACC, False)                        # and under the upper one
        for P, u0, u1, wo in ((F, -10.06, -6.34, 7.0), (L, 3.34, 7.06, 10.0)):                    # turret cornice on its street faces
            strip(a, P, u0, u1, 12.0, 12.3, wo, 0.08, ACC)
    else:
        Q(a, F, -10.0, 10.0, 8.3, 8.5, 7.02, ACC)
    # small-paned shop windows below, warm workshop windows above
    for x in (-4.8, -2.9, 2.9, 4.8, 7.2):
        window(a, F, x - 0.85, x + 0.85, 0.8, 2.55, 7.0, 4, 3, lod)
    for x in (-4.8, -2.4, 0.0, 2.4, 4.8, 7.2):
        window(a, F, x - 0.85, x + 0.85, 4.5, 6.8, 7.0, 3, 4, lod, GLASSW)
    for v0, v1 in ((1.4, 3.2), (5.0, 6.8), (9.6, 11.4)):                                          # stair lights climbing the turret
        window(a, F, -8.9, -7.5, v0, v1, 7.0, 2, 3, lod, GLASSW)
    for v0, v1 in ((4.6, 6.4), (9.6, 11.4)):
        window(a, L, 4.4, 6.0, v0, v1, 10.0, 2, 3, lod, GLASSW)
    for v0, v1 in ((0.9, 2.6), (4.5, 6.8)):
        for z in (-4.8, -1.6, 1.6, 4.8):
            window(a, R, z - 0.9, z + 0.9, v0, v1, 10.0, 3, 3, lod)
        for z in (-4.8, -1.6, 1.6):
            window(a, L, z - 0.9, z + 0.9, v0, v1, 10.0, 3, 3, lod)
        for x in (-7.5, -4.5, -1.5, 7.9):
            window(a, B, x - 0.75, x + 0.75, v0, v1, 7.0, 2, 3, lod)
    pipe(a, R, -6.3, 0.0, 8.3, 10.0, lod, IRON)
    pipe(a, B, -9.4, 0.0, 8.3, 7.0, lod, IRON)


def create(a):
    for lod in (0, 1, 2):
        cutlers(a, lod)
        rolling(a, lod)
        grinders(a, lod)
