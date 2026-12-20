"""Bottom to Top · group 6 · landmarks: lizard, dunnet, tide, firth.

Game axes: +X right, +Y up, +Z towards the door (firth: +Z along the road).
Origin at ground level in the centre of the footprint. Rails, ladders and
awnings are single skins because the game draws both sides.
"""
from math import cos, sin, pi, tau

INK, IRON, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x15191E, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
GLASS, FASCIA, AMBER, RED, CREAM = 0x234457, 0x16241F, 0xF4A12C, 0xD8422A, 0xF4EFE2
OCHRE, SAND, BRASS, CONCRETE = 0xC9892E, 0xB98562, 0xC9A24A, 0xDDDDCF
WALL, STONE, TRIM, SLATE, BLACK = ('wall', 'matte'), ('stone', 'stone'), ('trim', 'matte'), ('slate', 'roof'), (IRON, 'matte')


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def qf(a, x0, x1, y0, y1, z, c, m='matte'):          # faces +Z
    a.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, m)


def qb(a, x0, x1, y0, y1, z, c, m='matte'):          # faces -Z
    a.face([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], c, m)


def qr(a, x, y0, y1, z0, z1, c, m='matte'):          # faces +X
    a.face([(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)], c, m)


def ql(a, x, y0, y1, z0, z1, c, m='matte'):          # faces -X
    a.face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, m)


def qt(a, x0, x1, y, z0, z1, c, m='matte'):          # faces up
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], c, m)


def qu(a, x0, x1, y, z0, z1, c, m='matte'):          # faces down
    a.face([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], c, m)


def block(a, x0, x1, y0, y1, z0, z1, c, m='matte', skip=''):
    """Box by extents; skip any of f b l r t u (front, back, left, right, top, under)."""
    if 'f' not in skip: qf(a, x0, x1, y0, y1, z1, c, m)
    if 'b' not in skip: qb(a, x0, x1, y0, y1, z0, c, m)
    if 'l' not in skip: ql(a, x0, y0, y1, z0, z1, c, m)
    if 'r' not in skip: qr(a, x1, y0, y1, z0, z1, c, m)
    if 't' not in skip: qt(a, x0, x1, y1, z0, z1, c, m)
    if 'u' not in skip: qu(a, x0, x1, y0, z0, z1, c, m)


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def lathe(a, levels, cols, top=None, bottom=None, omit=(), inward=False):
    """Stack of plan outlines. levels are (y, [(x, z)...]) from the bottom up; every plan runs with its
    +X side heading towards +Z first. cols[i] colours the band above level i, or None to leave it open.
    omit drops plan edges by index (for walls rebuilt with openings); inward turns the faces into a room."""
    n = len(levels[0][1])
    verts, groups = [], {}
    for y, plan in levels:
        verts += [(x, y, z) for x, z in plan]
    for l in range(len(levels) - 1):
        if cols[l]:
            for i in range(n):
                if i in omit:
                    continue
                j = (i + 1) % n
                f = (l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j)
                groups.setdefault(cols[l], []).append(f[::-1] if inward else f)
    for key, l, up in ((top, len(levels) - 1, True), (bottom, 0, False)):
        if key:
            y, plan = levels[l]
            c = len(verts)
            verts.append((sum(p[0] for p in plan) / n, y, sum(p[1] for p in plan) / n))
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(key, []).append((c, l*n + j, l*n + i) if up else (c, l*n + i, l*n + j))
    send(a, verts, groups)


def sq8(cx, cz, hx, hz, c):
    """Rectangle with cut corners."""
    return [(cx + hx, cz - hz + c), (cx + hx, cz + hz - c), (cx + hx - c, cz + hz), (cx - hx + c, cz + hz),
            (cx - hx, cz + hz - c), (cx - hx, cz - hz + c), (cx - hx + c, cz - hz), (cx + hx - c, cz - hz)]


def sq4(cx, cz, hx, hz):
    return [(cx + hx, cz - hz), (cx + hx, cz + hz), (cx - hx, cz + hz), (cx - hx, cz - hz)]


def circ(cx, cz, r, n):
    return [(cx + r*cos(tau*(k + 0.5)/n), cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


def prismx(a, outline, x0, x1, col, mat='matte', ends=True):
    """Convex (y, z) outline extruded along X."""
    (ya, za), (yb, zb), (yc, zc) = outline[:3]
    if (yb - ya) * (zc - za) - (zb - za) * (yc - ya) < 0:
        outline = outline[::-1]
    n = len(outline)
    verts = [(x1, y, z) for y, z in outline] + [(x0, y, z) for y, z in outline]
    faces = [tuple(range(n)), tuple(range(2*n - 1, n - 1, -1))] if ends else []
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, n + i, n + j, j))
    a.mesh(verts, faces, col, mat)


def posts(a, plan, y0, y1, width, col, mat='matte', every=1):
    for x, z in plan[::every]:
        a.beam((x, y0, z), (x, y1, z), width, col, mat)


# ----------------------------------------------------------------------------
# lizard · Cornwall · square whitewashed beacon tower, 7 m footprint, 24 m tall
# ----------------------------------------------------------------------------
def lizard(a, lod):
    def P(h, c=0.35):
        return sq8(0, 0, h, h, c) if lod < 2 else sq4(0, 0, h, h)
    def half(y):                                             # shaft half width, tapering from 2.65 to 2.05
        return 2.65 - 0.60 * (y - 1.3) / 16.0
    # heavy plinth, tapering shaft, corbelled gallery in black iron, lantern base, cornice and dome
    lathe(a, [(-1.4, P(3.0, 0.5)), (1.0, P(3.0, 0.5)), (1.3, P(2.70, 0.4))], [STONE, STONE])
    lathe(a, [(1.3, P(2.65)), (17.3, P(2.05))], [WALL])
    lathe(a, [(17.3, P(2.05)), (17.8, P(2.80, 0.45)), (18.0, P(2.90, 0.45)), (18.0, P(1.75, 0.3))], [WALL, BLACK, BLACK])
    lathe(a, [(18.0, P(1.75, 0.3)), (18.9, P(1.75, 0.3))], [BLACK], top=BLACK)
    lathe(a, [(21.0, P(1.75, 0.3)), (21.15, P(1.98, 0.35)), (21.9, P(1.55, 0.3)), (22.5, P(0.95, 0.2)), (22.9, P(0.30, 0.08))],
          [BLACK] * 4, top=BLACK, bottom=BLACK)
    a.tube((0, 18.9, 0), (0, 21.0, 0), 0.75, AMBER, 'lamp', sides=(8, 6, 5)[lod])           # amber lens
    a.tube((0, 22.85, 0), (0, 24.0, 0), 0.04, IRON, 'metal', sides=4)                        # lightning finial
    if lod == 2:
        return
    # lantern mullions (the glazing is left open so the lens always shows), gallery rail, corner buttresses
    posts(a, sq8(0, 0, 1.75, 1.75, 0.3), 18.9, 21.0, 0.07, IRON, 'matte', 1 if lod == 0 else 2)
    for y in (18.50, 18.97):
        lathe(a, [(y, P(2.85, 0.45)), (y + 0.07, P(2.85, 0.45))], [BLACK])
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx, cz = sx * 2.75, sz * 2.75
            lathe(a, [(-1.4, sq4(cx, cz, 0.75, 0.75)), (3.6, sq4(cx * 0.97, cz * 0.97, 0.60, 0.60)),
                      (6.6, sq4(cx * 0.84, cz * 0.84, 0.26, 0.26))], [STONE, WALL], top=WALL)
    # ochre entry in a small gabled porch, one step
    zp = 3.0
    block(a, -1.0, 1.0, -1.4, 2.5, zp, zp + 0.9, *WALL, skip='b')
    a.face([(-1.0, 2.5, zp + 0.9), (1.0, 2.5, zp + 0.9), (0, 3.3, zp + 0.9)], *WALL)
    a.face([(1.15, 2.42, zp), (0, 3.38, zp), (0, 3.38, zp + 1.0), (1.15, 2.42, zp + 1.0)], *SLATE)
    a.face([(-1.15, 2.42, zp + 1.0), (0, 3.38, zp + 1.0), (0, 3.38, zp), (-1.15, 2.42, zp)], *SLATE)
    qf(a, -0.5, 0.5, 0.25, 2.15, zp + 0.92, OCHRE, 'paint')
    block(a, -0.8, 0.8, -0.2, 0.25, zp + 0.9, zp + 1.25, *STONE, skip='b')
    for y in (5.5, 9.5, 13.5):                                                                # front windows
        z = half(y + 0.5)
        qf(a, -0.30, 0.30, y, y + 1.0, z + 0.03, GLASS, 'window')
    if lod == 1:
        return

    posts(a, sq8(0, 0, 2.85, 2.85, 0.45), 18.0, 19.0, 0.05, IRON)
    lathe(a, [(19.9, P(1.75, 0.3)), (19.97, P(1.75, 0.3))], [BLACK])                          # lantern transom
    for (x0, z0), (x1, z1) in zip(sq8(0, 0, 2.12, 2.12, 0.35), sq8(0, 0, 2.72, 2.72, 0.45)):  # iron braces
        a.beam((x0, 16.2, z0), (x1, 17.75, z1), 0.06, IRON)
    for y in (7.0, 12.4):                                                                     # string courses
        lathe(a, [(y, P(half(y) + 0.06)), (y + 0.22, P(half(y + 0.22) + 0.06))], [STONE])
    for y in (5.5, 9.5, 13.5):                                                                # window dressings
        z = half(y + 0.5)
        block(a, -0.45, 0.45, y + 1.0, y + 1.2, z, z + 0.10, *STONE, skip='b')
        block(a, -0.45, 0.45, y - 0.15, y, z, z + 0.16, *STONE, skip='b')
        qf(a, -0.30, 0.30, y + 0.48, y + 0.52, z + 0.045, *TRIM)
    for y in (7.5, 11.5):                                                                     # side and back lights
        h = half(y + 0.5)
        qr(a, h + 0.03, y, y + 0.9, -0.28, 0.28, GLASS, 'window')
        ql(a, -h - 0.03, y, y + 0.9, -0.28, 0.28, GLASS, 'window')
        qb(a, -0.28, 0.28, y + 2.0, y + 2.9, -half(y + 2.5) - 0.03, GLASS, 'window')
        block(a, h, h + 0.14, y - 0.14, y, -0.42, 0.42, *STONE, skip='l')
        block(a, -h - 0.14, -h, y - 0.14, y, -0.42, 0.42, *STONE, skip='r')
    qf(a, -0.62, 0.62, 2.15, 2.33, zp + 0.92, *STONE)                                         # door lintel
    a.tube((0, 22.80, 0), (0, 23.10, 0), 0.13, IRON, 'metal', sides=6)                        # vent ball
    a.beam((-0.3, 23.55, 0), (0.3, 23.55, 0), 0.03, IRON)


# ----------------------------------------------------------------------------
# dunnet · the last light · round tapered tower, 8 m at the base, 25 m to the vane
# ----------------------------------------------------------------------------
def dunnet(a, lod):
    n = (16, 10, 6)[lod]
    SB = (SAND, 'stone')
    def C(r):
        return circ(0, 0, r, n)
    def rad(y):                                              # shaft radius at height y
        if y < 9.5:
            return 3.55 - 0.55 * (y - 3.0) / 6.5
        if y < 11.5:
            return 3.00 - 0.15 * (y - 9.5) / 2.0
        return 2.85 - 0.47 * (y - 11.5) / 6.1
    # heavy stone base, white shaft with a bold sandstone band, corbelled gallery, lantern base, black cap
    lathe(a, [(-1.4, C(4.0)), (2.6, C(4.0)), (3.0, C(3.6))], [STONE, STONE])
    lathe(a, [(3.0, C(3.55)), (9.5, C(3.0)), (11.5, C(2.85)), (17.6, C(2.38))], [WALL, SB, WALL])
    lathe(a, [(17.6, C(2.38)), (18.2, C(3.10)), (18.4, C(3.20)), (18.4, C(1.90))], [WALL, BLACK, BLACK])
    lathe(a, [(18.4, C(1.90)), (19.3, C(1.90))], [BLACK], top=BLACK)
    lathe(a, [(21.6, C(1.90)), (21.75, C(2.18)), (22.5, C(1.70)), (23.1, C(0.95)), (23.5, C(0.28))],
          [BLACK] * 4, top=BLACK, bottom=BLACK)
    a.tube((0, 19.3, 0), (0, 21.6, 0), 0.85, AMBER, 'lamp', sides=(8, 6, 5)[lod])             # amber lens
    a.tube((0, 23.45, 0), (0, 25.0, 0), 0.04, BRASS, 'metal', sides=4)                        # vane spindle
    if lod == 2:
        return
    posts(a, circ(0, 0, 1.90, 8), 19.3, 21.6, 0.08, IRON, 'matte', 1 if lod == 0 else 2)       # black mullions
    for y in (18.90, 19.37):
        lathe(a, [(y, C(3.15)), (y + 0.07, C(3.15))], [BLACK])                                # balustrade rails
    # stone doorcase and door, stacked slit windows in projecting stone frames
    block(a, -0.75, 0.75, -1.4, 2.50, 3.60, 4.08, *STONE, skip='b')
    qf(a, -0.48, 0.48, 0.15, 2.20, 4.10, 'door')
    for y in (5.0, 7.3, 12.6, 14.9):
        r = rad(y)
        block(a, -0.30, 0.30, y - 0.15, y + 1.45, r - 0.30, r + 0.05, *STONE, skip='b')
        qf(a, -0.14, 0.14, y, y + 1.30, r + 0.07, INK)
    if lod == 1:
        return

    posts(a, circ(0, 0, 3.15, 16), 18.4, 18.95, 0.05, IRON, 'matte', 2)
    lathe(a, [(20.42, C(1.90)), (20.49, C(1.90))], [BLACK])                                   # lantern transom
    for y in (9.42, 11.42):                                                                   # band edge courses
        lathe(a, [(y, C(rad(y) + 0.06)), (y + 0.16, C(rad(y + 0.16) + 0.06))], [SB])
    for y in (6.2, 13.8):                                                                     # side slits
        r = rad(y)
        block(a, r - 0.30, r + 0.05, y - 0.15, y + 1.45, -0.30, 0.30, *STONE, skip='l')
        qr(a, r + 0.07, y, y + 1.30, -0.14, 0.14, INK)
        block(a, -r - 0.05, -r + 0.30, y - 0.15, y + 1.45, -0.30, 0.30, *STONE, skip='r')
        ql(a, -r - 0.07, y, y + 1.30, -0.14, 0.14, INK)
    qf(a, -0.60, 0.60, 2.20, 2.42, 4.10, SAND, 'stone')                                       # door lintel
    block(a, -1.0, 1.0, -0.3, 0.15, 4.08, 4.50, *STONE, skip='b')                             # step
    qf(a, -0.02, 0.02, 0.15, 2.20, 4.115, INK)
    # brass weather vane: ball, arrow with a tail, cardinal bar
    a.tube((0, 23.45, 0), (0, 23.75, 0), 0.14, BRASS, 'metal', sides=6)
    a.beam((-0.55, 24.6, 0), (0.60, 24.6, 0), 0.035, BRASS, 'metal')
    a.face([(-0.55, 24.45, 0), (-0.55, 24.75, 0), (-0.90, 24.85, 0), (-0.90, 24.35, 0)], BRASS, 'metal')
    a.face([(0.60, 24.48, 0), (0.85, 24.60, 0), (0.60, 24.72, 0)], BRASS, 'metal')
    a.beam((0, 24.15, -0.40), (0, 24.15, 0.40), 0.03, BRASS, 'metal')


# ----------------------------------------------------------------------------
# tide · Tide FM studio (also SOUTHWAVE) · 15 x 5 eaves x 9, curved front corner
# ----------------------------------------------------------------------------
TIDE_FASCIA = (-1.0, 4.545, 4.62)             # fascia face centre; 12.6 wide x 0.65 high


def tide_far(a, lod):
    """Closed facade with blank glass, used at the middle and far levels (the close level is tide_close)."""
    X, Z = 7.5, 4.5
    k = (4, 2, 1)[lod]
    def plan(s=1.0, cut=2.0):
        pts = [(X, -Z)] + [(X - cut + cut*cos(pi/2*i/k), Z - cut + cut*sin(pi/2*i/k)) for i in range(k + 1)]
        return [(x*s, z*s) for x, z in pts + [(-X, Z), (-X, -Z)]]
    # granite plinth, coloured walls, pale coping, slate mansard to a flat deck
    lathe(a, [(-1.2, plan()), (0.6, plan()), (5.0, plan())], [STONE, WALL])
    lathe(a, [(5.0, plan(1.012)), (5.22, plan(1.012)), (5.22, plan(0.93)), (6.9, plan(0.50))], [TRIM, TRIM, SLATE],
          top=(ZINC, 'matte'))
    block(a, -7.3, 5.3, 4.22, 4.87, Z, Z + 0.12, FASCIA, skip='b')                            # dark fascia for the name
    # guyed mast with a red warning light
    mx, mz = 2.0, -0.5
    a.tube((mx, 6.9, mz), (mx, 19.5, mz), 0.10, CREAM, 'paint', sides=(6, 5, 4)[lod], top=0.05)
    a.box((mx, 19.62, mz), (0.22, 0.24, 0.22), RED, 'glow')
    a.tube((3.6, 2.5, Z), (3.6, 2.5, Z + 0.08), 1.15, INK, 'paint', sides=(16, 10, 6)[lod])   # record emblem
    if lod == 2:
        return
    a.tube((3.6, 2.5, Z + 0.08), (3.6, 2.5, Z + 0.11), 0.45, AMBER, 'paint', sides=10 if lod == 0 else 6)
    # huge framed studio window, door, striped awning
    block(a, -4.8, 1.6, 0.85, 3.85, Z, Z + 0.10, *TRIM, skip='b')
    qf(a, -4.6, 1.4, 1.0, 3.70, Z + 0.12, GLASS, 'window')
    qf(a, -7.11, -5.25, 0.14, 2.75, Z + 0.03, 'door')                                         # same size as the walk-in doorway
    n = 8 if lod == 0 else 1
    for i in range(n):
        u0, u1 = -4.9 + 6.6 * i / n, -4.9 + 6.6 * (i + 1) / n
        tone = 'accent' if i % 2 == 0 else 'trim'
        a.face([(u0, 4.05, Z + 0.12), (u0, 3.55, Z + 1.20), (u1, 3.55, Z + 1.20), (u1, 4.05, Z + 0.12)], tone)
        qf(a, u0, u1, 3.40, 3.55, Z + 1.20, tone)
    lathe(a, [(3.95, plan(1.006)), (4.15, plan(1.006))], [('accent', 'matte')])               # colour band round the eaves
    for y in (14.0, 16.0, 18.0):                                                              # dipoles
        w = 0.9 - 0.15 * (y - 14.0) / 2
        a.beam((mx - w, y, mz), (mx + w, y, mz), 0.04, CREAM, 'paint')
    if lod == 1:
        return

    for x in (-2.6, -0.6):
        qf(a, x - 0.04, x + 0.04, 1.0, 3.70, Z + 0.135, *TRIM)                                # studio mullions
    block(a, -4.9, 1.7, 0.73, 0.85, Z, Z + 0.20, *STONE, skip='b')                            # window sill
    for xa, xb, ya, yb in ((-6.95, -6.8, 0.1, 2.45), (-5.8, -5.65, 0.1, 2.45), (-6.95, -5.65, 2.3, 2.45)):
        qf(a, xa, xb, ya, yb, Z + 0.045, *TRIM)                                               # door frame
    qf(a, -6.7, -5.9, 1.35, 2.15, Z + 0.045, GLASS, 'window')
    block(a, -7.0, -5.6, -0.2, 0.10, Z, Z + 0.45, *STONE, skip='b')                           # step
    a.box((-6.3, 2.72, Z + 0.08), (0.36, 0.16, 0.12), RED, 'glow')                            # on-air light
    for x in (-4.87, 1.67):
        a.beam((x, 3.95, Z + 0.10), (x, 3.57, Z + 1.17), 0.035, IRON)                         # awning arms
    # emblem: centre pin, tone arm
    a.tube((3.6, 2.5, Z + 0.11), (3.6, 2.5, Z + 0.14), 0.07, IRON, 'metal', sides=6)
    a.beam((4.95, 3.65, Z + 0.13), (4.10, 2.90, Z + 0.13), 0.05, SILVER, 'metal')
    a.box((4.06, 2.86, Z + 0.13), (0.16, 0.12, 0.06), SILVER, 'metal')
    # roof: vent, guys, dishes, yagi
    block(a, -3.4, -2.4, 6.9, 7.5, -1.6, -0.6, ZINC, 'metal', skip='u')
    block(a, -3.5, -2.3, 7.5, 7.58, -1.7, -0.5, *SLATE)
    for gx, gz in ((-3.4, 1.9), (3.5, -2.0), (-1.0, -2.1)):
        a.beam((mx, 17.0, mz), (gx, 6.9, gz), 0.025, IRON)
    a.tube((-2.2, 6.9, 0.8), (-2.2, 7.7, 0.8), 0.05, ZINC, 'metal', sides=5)
    a.tube((-2.2, 7.7, 0.8), (-2.45, 8.05, 1.25), 0.08, CREAM, 'paint', sides=10, top=0.60)
    a.tube((0.3, 6.9, 1.3), (0.3, 7.3, 1.3), 0.04, ZINC, 'metal', sides=5)
    a.tube((0.3, 7.3, 1.3), (0.45, 7.5, 1.6), 0.06, CREAM, 'paint', sides=8, top=0.36)
    a.tube((-3.2, 6.9, 1.4), (-3.2, 8.6, 1.4), 0.035, ZINC, 'metal', sides=5)
    a.beam((-3.2, 8.5, 1.0), (-3.2, 8.5, 2.2), 0.03, ZINC, 'metal')
    for z, w in ((1.1, 0.50), (1.5, 0.42), (1.9, 0.34), (2.2, 0.28)):
        a.beam((-3.2 - w, 8.5, z), (-3.2 + w, 8.5, z), 0.02, ZINC, 'metal')
    # side window and back door
    ql(a, -X - 0.03, 1.4, 3.0, -1.5, 1.5, GLASS, 'window')
    block(a, -X - 0.14, -X, 1.26, 1.40, -1.65, 1.65, *STONE, skip='r')
    qb(a, 3.0, 4.0, 0.1, 2.3, -Z - 0.03, 'door')


# ----------------------------------------------------------------------------
# tide, close level: walk-in studio. The front wall is cut through for the big window and the doorway.
#   window opening  x -4.6..1.4, y 1.0..3.70 (no pane; frame face at z=4.62)
#   doorway         x -7.11..-5.25 (centre -6.18, clear 1.86), floor y=0.14 to y=2.75
#   room            inner faces x=+/-7.25, z=+/-4.25 (front right corner rounded), floor 0.14, ceiling 4.10
# ----------------------------------------------------------------------------
TIMBER, TIMBERLT, FLOOR, CEIL = 0x4A3528, 0x8A6A48, 0x6B5138, 0x26282C
TEAL, TEALLT, VELVET, CORK, RUG, WARM, PLUM, GREEN = 0x16495D, 0x398D8A, 0x1A544B, 0xB98562, 0x984F3A, 0xE9C27A, 0x965F7B, 0x7BE08A
TIDE_WIN = (-4.6, 1.4, 1.0, 3.70)
TIDE_DOOR = (-7.11, -5.25, 0.14, 2.75)
TIDE_SIGN = (-1.3, 2.65, -4.21)               # dark sign on the back wall, facing +Z; 3.8 wide x 0.9 high


def wallgrid(a, x0, x1, ys, z, ops, tone, inward=False):
    """Flat wall at z cut round rectangular openings (x0, x1, y0, y1). ys are the bottom, any colour
    breaks and the top; tone(y) gives (colour, material)."""
    q = qb if inward else qf
    cuts = sorted(set(ys) | {v for o in ops for v in (o[2], o[3])})
    for ya, yb in zip(cuts, cuts[1:]):
        ym, cur = (ya + yb) / 2, x0
        for o in sorted(o for o in ops if o[2] < ym < o[3]):
            if o[0] > cur + 1e-6:
                q(a, cur, o[0], ya, yb, z, *tone(ym))
            cur = o[1]
        if cur < x1 - 1e-6:
            q(a, cur, x1, ya, yb, z, *tone(ym))


def tide_close(a):
    X, Z, T, k = 7.5, 4.5, 0.25, 4
    def plan(s=1.0, cut=2.0, inset=0.0):
        x, z, c = X - inset, Z - inset, cut - inset
        pts = [(x, -z)] + [(x - c + c*cos(pi/2*i/k), z - c + c*sin(pi/2*i/k)) for i in range(k + 1)]
        return [(u*s, v*s) for u, v in pts + [(-x, z), (-x, -z)]]
    FRONT = k + 1                                            # plan edge that is the flat front wall
    W, D = TIDE_WIN, TIDE_DOOR
    zi = Z - T
    # outer shell: granite plinth, coloured walls, cut front, coping, slate mansard, deck
    lathe(a, [(-1.2, plan()), (0.6, plan()), (5.0, plan())], [STONE, WALL], omit=(FRONT,))
    wallgrid(a, -X, X - 2.0, [-1.2, 0.6, 5.0], Z, [W, D], lambda y: STONE if y < 0.6 else WALL)
    lathe(a, [(5.0, plan(1.012)), (5.22, plan(1.012)), (5.22, plan(0.93)), (6.9, plan(0.50))], [TRIM, TRIM, SLATE],
          top=(ZINC, 'matte'))
    # room lining: timber dado, deep teal above, floor right through the doorway, flat ceiling
    pin = plan(inset=T)
    lathe(a, [(0.14, pin), (1.10, pin), (4.10, pin)], [(TIMBER, 'matte'), (TEAL, 'matte')], omit=(FRONT,), inward=True)
    wallgrid(a, -X + T, X - 2.0, [0.14, 1.10, 4.10], zi, [W, D], lambda y: (TIMBER, 'matte') if y < 1.10 else (TEAL, 'matte'),
             inward=True)
    lathe(a, [(0.14, plan())], [], top=(FLOOR, 'matte'))
    lathe(a, [(4.10, pin)], [], bottom=(CEIL, 'matte'))
    # reveals through the wall thickness
    qr(a, W[0], W[2], W[3], zi, Z, *TRIM)
    ql(a, W[1], W[2], W[3], zi, Z, *TRIM)
    qu(a, W[0], W[1], W[3], zi, Z, *TRIM)
    qt(a, W[0], W[1], W[2], zi, Z, *TRIM)
    qr(a, D[0], D[2], D[3], zi, Z, *TRIM)
    ql(a, D[1], D[2], D[3], zi, Z, *TRIM)
    qu(a, D[0], D[1], D[3], zi, Z, *TRIM)
    # cream window frame as four bars round the empty pane, mullions, stone sill
    block(a, W[0] - 0.2, W[0], 0.85, 3.85, Z, Z + 0.12, *TRIM, skip='b')
    block(a, W[1], W[1] + 0.2, 0.85, 3.85, Z, Z + 0.12, *TRIM, skip='b')
    block(a, W[0], W[1], W[3], 3.85, Z, Z + 0.12, *TRIM, skip='blr')
    block(a, W[0], W[1], 0.85, W[2], Z, Z + 0.12, *TRIM, skip='blr')
    for x in (-2.6, -0.6):
        block(a, x - 0.04, x + 0.04, W[2], W[3], Z + 0.02, Z + 0.12, *TRIM, skip='tu')
    block(a, -4.9, 1.7, 0.73, 0.85, Z, Z + 0.20, *STONE, skip='b')
    # doorway: jamb and head trims, red on-air light, two steps, leaf folded flat against the left wall
    block(a, D[0] - 0.15, D[0], 0.14, 2.90, Z, Z + 0.06, *TRIM, skip='b')
    block(a, D[1], D[1] + 0.15, 0.14, 2.90, Z, Z + 0.06, *TRIM, skip='b')
    block(a, D[0], D[1], D[3], 2.90, Z, Z + 0.06, *TRIM, skip='blr')
    a.box((-6.18, 3.08, Z + 0.08), (0.40, 0.16, 0.12), RED, 'glow')
    block(a, -7.3, -5.05, -0.2, 0.14, Z, Z + 0.45, *STONE, skip='b')
    block(a, -7.45, -4.95, -0.2, 0.07, Z + 0.45, Z + 0.85, *STONE, skip='b')
    xl = -X + T
    block(a, xl, xl + 0.05, 0.14, 2.70, zi - 1.92, zi - 0.06, 'door', skip='l')
    qr(a, xl + 0.065, 1.40, 2.20, zi - 1.50, zi - 0.50, GLASS, 'window')
    a.box((xl + 0.08, 1.15, zi - 1.78), (0.05, 0.14, 0.04), BRASS, 'metal')
    # fascia, eaves band, awning, emblem, mast and roof kit as before
    block(a, -7.3, 5.3, 4.22, 4.87, Z, Z + 0.12, FASCIA, skip='b')
    lathe(a, [(3.95, plan(1.006)), (4.15, plan(1.006))], [('accent', 'matte')])
    for i in range(8):
        u0, u1 = -4.9 + 6.6 * i / 8, -4.9 + 6.6 * (i + 1) / 8
        tone = 'accent' if i % 2 == 0 else 'trim'
        a.face([(u0, 4.05, Z + 0.12), (u0, 3.55, Z + 1.20), (u1, 3.55, Z + 1.20), (u1, 4.05, Z + 0.12)], tone)
        qf(a, u0, u1, 3.40, 3.55, Z + 1.20, tone)
    for x in (-4.87, 1.67):
        a.beam((x, 3.95, Z + 0.10), (x, 3.57, Z + 1.17), 0.035, IRON)
    a.tube((3.6, 2.5, Z), (3.6, 2.5, Z + 0.08), 1.15, INK, 'paint', sides=16)
    a.tube((3.6, 2.5, Z + 0.08), (3.6, 2.5, Z + 0.11), 0.45, AMBER, 'paint', sides=10)
    a.tube((3.6, 2.5, Z + 0.11), (3.6, 2.5, Z + 0.14), 0.07, IRON, 'metal', sides=6)
    a.beam((4.95, 3.65, Z + 0.13), (4.10, 2.90, Z + 0.13), 0.05, SILVER, 'metal')
    a.box((4.06, 2.86, Z + 0.13), (0.16, 0.12, 0.06), SILVER, 'metal')
    mx, mz = 2.0, -0.5
    a.tube((mx, 6.9, mz), (mx, 19.5, mz), 0.10, CREAM, 'paint', sides=6, top=0.05)
    a.box((mx, 19.62, mz), (0.22, 0.24, 0.22), RED, 'glow')
    for y in (14.0, 16.0, 18.0):
        w = 0.9 - 0.15 * (y - 14.0) / 2
        a.beam((mx - w, y, mz), (mx + w, y, mz), 0.04, CREAM, 'paint')
    for gx, gz in ((-3.4, 1.9), (3.5, -2.0), (-1.0, -2.1)):
        a.beam((mx, 17.0, mz), (gx, 6.9, gz), 0.025, IRON)
    block(a, -3.4, -2.4, 6.9, 7.5, -1.6, -0.6, ZINC, 'metal', skip='u')
    block(a, -3.5, -2.3, 7.5, 7.58, -1.7, -0.5, *SLATE)
    a.tube((-2.2, 6.9, 0.8), (-2.2, 7.7, 0.8), 0.05, ZINC, 'metal', sides=5)
    a.tube((-2.2, 7.7, 0.8), (-2.45, 8.05, 1.25), 0.08, CREAM, 'paint', sides=10, top=0.60)
    a.tube((0.3, 6.9, 1.3), (0.3, 7.3, 1.3), 0.04, ZINC, 'metal', sides=5)
    a.tube((0.3, 7.3, 1.3), (0.45, 7.5, 1.6), 0.06, CREAM, 'paint', sides=8, top=0.36)
    a.tube((-3.2, 6.9, 1.4), (-3.2, 8.6, 1.4), 0.035, ZINC, 'metal', sides=5)
    a.beam((-3.2, 8.5, 1.0), (-3.2, 8.5, 2.2), 0.03, ZINC, 'metal')
    for z, w in ((1.1, 0.50), (1.5, 0.42), (1.9, 0.34), (2.2, 0.28)):
        a.beam((-3.2 - w, 8.5, z), (-3.2 + w, 8.5, z), 0.02, ZINC, 'metal')
    qb(a, 3.0, 4.0, 0.1, 2.3, -Z - 0.03, 'door')
    tide_room(a, X - T, Z - T)


def tide_room(a, XI, ZI):
    """Control room fittings. Solid items a walker can hit (x0, x1, z0, z1, top):
         desk and gear     -3.70  1.10   0.30  1.80   0.84 (gear to 1.55; mic heads overhang to z=0.10 above y=1.40)
         record shelves     6.87  7.25  -3.80  1.50   1.92
         sofa               3.20  5.40  -4.25 -3.42   0.98
         open door leaf    -7.25 -7.20   2.33  4.19   2.70
       Everything else is on the walls or hangs above y=2.5."""
    F = 0.14
    # ---- broadcast desk, facing the window; the operator stands on the -Z side -------------------
    block(a, -3.70, 1.10, 0.78, 0.84, 0.30, 1.80, TIMBERLT)
    block(a, -3.70, -3.62, F, 0.78, 0.30, 1.80, TIMBER, skip='tu')
    block(a, 1.02, 1.10, F, 0.78, 0.30, 1.80, TIMBER, skip='tu')
    block(a, -3.62, 1.02, F, 0.78, 1.72, 1.80, TEAL, skip='tulr')
    xs = [-3.4 + 0.7 * i for i in range(7)]                                                   # wave on the desk front
    for i in range(6):
        ya, yb = (0.30, 0.58) if i % 2 == 0 else (0.58, 0.30)
        a.face([(xs[i], ya, 1.815), (xs[i+1], yb, 1.815), (xs[i+1], yb + 0.08, 1.815), (xs[i], ya + 0.08, 1.815)], AMBER, 'paint')
    # mixing console: sloped wedge, eight faders, cue buttons, level lamps, two lit VU windows
    prismx(a, [(0.84, 0.55), (0.84, 1.35), (1.06, 1.35), (0.90, 0.55)], -2.2, -0.4, DARK)
    def sy(z):
        return 0.90 + 0.20 * (z - 0.55)
    tones = (CREAM, AMBER, RED, TEALLT)
    for i in range(8):
        x = -2.05 + 0.21 * i
        a.face([(x - 0.012, sy(0.70) + 0.006, 0.70), (x - 0.012, sy(1.00) + 0.006, 1.00), (x + 0.012, sy(1.00) + 0.006, 1.00),
                (x + 0.012, sy(0.70) + 0.006, 0.70)], ZINC)
        zk = 0.74 + 0.03 * ((i * 5) % 8)
        a.box((x, sy(zk) + 0.016, zk), (0.05, 0.022, 0.035), CREAM if i % 3 else AMBER)
        a.box((x, sy(0.61) + 0.012, 0.61), (0.06, 0.02, 0.05), tones[i % 4], 'glow')          # cue buttons
        a.box((x, sy(1.08) + 0.010, 1.08), (0.035, 0.016, 0.035), (GREEN, GREEN, AMBER, RED)[i % 4], 'glow')
    for x in (-1.75, -0.85):
        a.box((x, sy(1.23) + 0.02, 1.23), (0.26, 0.04, 0.13), WARM, 'lit')                    # VU windows
        a.box((x + 0.04, sy(1.23) + 0.045, 1.23), (0.012, 0.012, 0.10), IRON)
    # twin turntables
    for cx in (-2.95, 0.35):
        a.box((cx, 0.88, 1.00), (0.50, 0.08, 0.42), ZINC, 'metal')
        a.tube((cx - 0.04, 0.92, 1.00), (cx - 0.04, 0.95, 1.00), 0.17, INK, 'paint', sides=10)
        a.tube((cx - 0.04, 0.95, 1.00), (cx - 0.04, 0.957, 1.00), 0.06, AMBER, 'paint', sides=8)
        a.beam((cx + 0.20, 0.975, 1.15), (cx + 0.07, 0.968, 0.93), 0.02, SILVER, 'metal')
        a.box((cx + 0.20, 0.95, 1.15), (0.05, 0.06, 0.05), SILVER, 'metal')
    # monitor speakers, level screen
    for cx in (-3.42, 0.82):
        a.box((cx, 1.07, 1.60), (0.30, 0.46, 0.26), DARK)
        a.tube((cx, 1.01, 1.47), (cx, 1.01, 1.455), 0.09, ZINC, 'metal', sides=8)
        a.tube((cx, 1.20, 1.47), (cx, 1.20, 1.455), 0.035, ZINC, 'metal', sides=6)
    a.box((-1.3, 1.36, 1.62), (0.62, 0.38, 0.04), IRON)
    a.beam((-1.3, 1.06, 1.64), (-1.3, 1.20, 1.64), 0.05, IRON)
    qb(a, -1.58, -1.02, 1.20, 1.52, 1.585, TEAL, 'lit')
    for i, hgt in enumerate((0.10, 0.20, 0.14, 0.24, 0.12, 0.18)):
        x = -1.52 + 0.085 * i
        qb(a, x, x + 0.05, 1.24, 1.24 + hgt, 1.57, AMBER if i % 2 else TEALLT, 'lit')
    # two boom microphones; the heads reach over the operator's side
    for bx, hx in ((-2.42, -1.95), (0.02, 0.52)):
        a.beam((bx, 0.84, 1.58), (bx, 1.48, 1.42), 0.03, IRON)
        a.beam((bx, 1.48, 1.42), (hx, 1.50, 0.24), 0.025, IRON)
        a.tube((hx, 1.50, 0.26), (hx, 1.46, 0.10), 0.035, SILVER, 'metal', sides=6)
        a.tube((hx, 1.445, 0.07), (hx, 1.44, 0.055), 0.06, IRON, sides=8)                     # pop shield
    a.tube((-0.15, 0.84, 0.45), (-0.15, 0.94, 0.45), 0.04, AMBER, 'paint', sides=6)            # mug
    a.box((0.78, 0.86, 0.50), (0.32, 0.04, 0.32), PLUM)                                       # a few sleeves
    a.box((0.80, 0.895, 0.52), (0.32, 0.03, 0.32), CREAM)
    # ---- light: glowing strip over the desk, two amber pendants ----------------------------------
    a.box((-1.3, 2.55, 1.05), (4.20, 0.04, 0.10), WARM, 'glow')
    for x in (-3.2, 0.6):
        a.beam((x, 2.57, 1.05), (x, 4.10, 1.05), 0.012, IRON)
    for x, z in ((3.8, 0.6), (-1.3, -2.4)):
        a.box((x, 3.10, z), (0.90, 0.14, 0.30), AMBER, 'glow')
        for dx in (-0.35, 0.35):
            a.beam((x + dx, 3.17, z), (x + dx, 4.10, z), 0.012, IRON)
    # ---- back wall: dark sign for game lettering, acoustic panels ---------------------------------
    zb = -ZI
    block(a, -3.2, 0.6, 2.20, 3.10, zb, zb + 0.04, FASCIA, skip='b')
    block(a, -3.26, 0.66, 2.14, 2.20, zb, zb + 0.05, BRASS, 'metal', skip='b')
    for i, x in enumerate((-6.5, -5.4, -4.3, 1.7, 2.8, 3.9, 5.0, 6.1)):
        for j, y in enumerate((1.25, 2.30)):
            block(a, x - 0.45, x + 0.45, y, y + 0.90, zb, zb + 0.06, TEALLT if (i + j) % 2 else TIMBERLT, skip='b')
    # ---- right wall: record shelves, a bright wave above them ------------------------------------
    for y in (F, 0.72, 1.30, 1.88):
        block(a, 6.87, XI, y, y + 0.04, -3.80, 1.50, TIMBERLT, skip='r')
    for z in (-3.80, -1.17, 1.46):
        block(a, 6.87, XI, F, 1.92, z, z + 0.04, TIMBERLT, skip='r')
    spines = (INK, PLUM, TEALLT, RUG, CREAM, AMBER, TEAL)
    n = 0
    for y in (0.18, 0.76, 1.34):
        for z0 in (-3.72, -2.85, -1.98, -1.08, -0.21, 0.66):
            block(a, 6.93, 7.21, y, y + 0.32 + 0.04 * (n % 3), z0, z0 + 0.78, spines[n % 7], skip='rbu')
            n += 1
    a.tube((7.05, 1.92, -3.3), (7.05, 2.10, -3.3), 0.10, 0xBC6446, sides=6)                   # plant on the shelves
    a.box((7.05, 2.26, -3.3), (0.26, 0.32, 0.26), 0x657344)
    zs = [-3.6 + 0.8 * i for i in range(7)]
    for i in range(6):
        ya, yb = (2.55, 2.95) if i % 2 == 0 else (2.95, 2.55)
        for off, c in ((0.0, AMBER), (0.16, CREAM)):
            a.face([(XI - 0.02, ya + off, zs[i]), (XI - 0.02, yb + off, zs[i+1]), (XI - 0.02, yb + off + 0.08, zs[i+1]),
                    (XI - 0.02, ya + off + 0.08, zs[i])], c, 'paint')
    # ---- back right: a small sofa ---------------------------------------------------------------
    block(a, 3.20, 5.40, F, 0.56, zb, zb + 0.83, VELVET, skip='bu')
    block(a, 3.20, 5.40, 0.56, 0.98, zb, zb + 0.22, VELVET, skip='bu')
    block(a, 3.20, 3.38, 0.56, 0.74, zb + 0.22, zb + 0.83, VELVET, skip='bu')
    block(a, 5.22, 5.40, 0.56, 0.74, zb + 0.22, zb + 0.83, VELVET, skip='bu')
    a.box((3.75, 0.68, zb + 0.42), (0.40, 0.24, 0.16), AMBER)
    # ---- left wall: corkboard with notes; front wall: sleeve art; floor: rug ---------------------
    xw = -XI
    qr(a, xw + 0.03, 1.20, 2.20, -1.20, 0.60, CORK)
    for z, y, c in ((-1.0, 1.75, CREAM), (-0.55, 1.35, AMBER), (-0.2, 1.80, TEALLT), (0.15, 1.45, CREAM), (0.3, 1.9, RED)):
        qr(a, xw + 0.045, y, y + 0.22, z, z + 0.20, c)
    for i, (c, d) in enumerate(((AMBER, INK), (TEALLT, CREAM), (PLUM, AMBER), (CREAM, RED), (RUG, CREAM))):
        x = 2.0 + 0.62 * i
        qb(a, x, x + 0.50, 1.60, 2.10, ZI - 0.03, c, 'paint')
        a.face([(x + 0.25, 1.70, ZI - 0.045), (x + 0.10, 1.85, ZI - 0.045), (x + 0.25, 2.00, ZI - 0.045), (x + 0.40, 1.85, ZI - 0.045)], d, 'paint')
    qb(a, 1.9, 5.2, 1.52, 1.58, ZI - 0.06, TIMBERLT)
    qt(a, -3.9, 1.3, F + 0.015, -1.7, 0.2, RUG)
    qt(a, -3.7, 1.1, F + 0.03, -1.5, 0.0, 0xAD7052)


def tide(a, lod):
    if lod == 0:
        tide_close(a)
    else:
        tide_far(a, lod)


# ----------------------------------------------------------------------------
# firth · one pair of pale tapering bridge legs with a chamfered crosshead
# Origin in the centre of the road at pavement height, +Z along the road.
# Legs centred on x = +/-6.36, feet at y=-9, crown at y=29.5.
# ----------------------------------------------------------------------------
LEGX = 6.36
PALE = (CONCRETE, 'matte')
COLLAR_Y = [28.2 - 1.08 * i for i in range(7)]


def leg_hx(y):                                 # half thickness across the road
    return 0.82 - 0.27 * (y + 9.0) / 38.5


def leg_hz(y):                                 # half length along the road
    return 1.60 - 0.60 * (y + 9.0) / 38.5


def anchor_z(y):
    """Cable attachment: x = +/-6.36, z = +/-anchor_z(y) = +/-(1.7597 - 0.015584 * y), the collar's outer face."""
    return leg_hz(y) + 0.30


def firth(a, lod):
    DK = (STEEL, 'metal')
    for s in (-1, 1):
        cx = s * LEGX
        def L(y, gx=0.0, gz=0.0, c=0.22):
            hx, hz = leg_hx(y) + gx, leg_hz(y) + gz
            return sq8(cx, 0, hx, hz, c) if lod < 2 else sq4(cx, 0, hx, hz)
        def F(hx, hz):
            return sq8(cx, 0, hx, hz, 0.30) if lod < 2 else sq4(cx, 0, hx, hz)
        # footing, stout pier below the deck, slender leg, slightly waisted tower above the crosshead
        lathe(a, [(-9.0, F(1.45, 2.30)), (-6.6, F(1.45, 2.30)), (-6.2, L(-6.2, 0.14, 0.20))], [STONE, STONE])
        lathe(a, [(-6.2, L(-6.2, 0.14, 0.20)), (-1.2, L(-1.2, 0.14, 0.20)), (-0.9, L(-0.9)), (24.6, L(24.6)),
                  (24.9, L(24.9, -0.06)), (28.7, L(28.7, -0.06))], [PALE] * 5)
        # beacon cap: flared dark collar, stepped crown, red light finishing at y=29.5
        lathe(a, [(28.7, L(28.7, -0.06)), (28.8, L(28.8, 0.12, 0.12, 0.3)), (29.0, L(29.0, 0.12, 0.12, 0.3)),
                  (29.2, L(29.2, -0.25, -0.45, 0.15))], [DK, DK, DK], top=DK)
        a.box((cx, 29.35, 0), (0.30, 0.30, 0.30), RED, 'glow')
        if lod == 2:
            continue
        # cable anchor collars on both road-wise faces (one rib at the middle level)
        if lod == 0:
            for y in COLLAR_Y:
                hz = leg_hz(y)
                block(a, cx - 0.30, cx + 0.30, y - 0.16, y + 0.16, hz, hz + 0.30, *DK, skip='b')
                block(a, cx - 0.30, cx + 0.30, y - 0.16, y + 0.16, -hz - 0.30, -hz, *DK, skip='f')
        else:
            hz = leg_hz(25.0)
            block(a, cx - 0.30, cx + 0.30, 21.5, 28.4, hz, hz + 0.30, *DK, skip='b')
            block(a, cx - 0.30, cx + 0.30, 21.5, 28.4, -hz - 0.30, -hz, *DK, skip='f')
        # painted bearing shelf under the deck, on the inner face (all below y=-0.82)
        xi = LEGX - leg_hx(-1.2) - 0.14
        xa, xb = sorted((s * (xi - 0.75), s * xi))
        block(a, xa, xb, -1.60, -0.94, -0.95, 0.95, 'accent', 'matte', skip='r' if s > 0 else 'l')
        block(a, xa, xb, -0.94, -0.82, -0.80, 0.80, DARK, skip='u')
        if lod == 1:
            continue
        # construction joints, service ladder on the outer face, cap rail
        for y in (2.2, 6.6, 11.0, 15.4, 19.8):
            lathe(a, [(y, L(y, 0.02, 0.02)), (y + 0.09, L(y + 0.09, 0.02, 0.02))], [(ZINC, 'matte')])
        y0, y1 = -0.5, 22.3
        x0, x1 = cx + s * (leg_hx(y0) + 0.12), cx + s * (leg_hx(y1) + 0.12)
        for z in (-0.22, 0.22):
            a.face([(x0, y0, z - 0.02), (x0, y0, z + 0.02), (x1, y1, z + 0.02), (x1, y1, z - 0.02)], IRON)
        for i in range(23):
            y = y0 + 0.5 + i
            x = cx + s * (leg_hx(y) + 0.12)
            a.face([(x, y, -0.22), (x, y, 0.22), (x, y + 0.035, 0.22), (x, y + 0.035, -0.22)], IRON)
        for y in (5.0, 12.0, 19.0):                                                            # ladder stand-offs
            a.beam((cx + s * leg_hx(y), y, 0), (cx + s * (leg_hx(y) + 0.12), y, 0), 0.04, IRON)
        qf(a, cx - 0.25, cx + 0.25, 19.9, 21.4, leg_hz(20.6) + 0.02, STEEL, 'metal')            # access doors, below the collars
        qb(a, cx - 0.25, cx + 0.25, 19.9, 21.4, -leg_hz(20.6) - 0.02, STEEL, 'metal')
    # chamfered crosshead above the road, portal strut below the deck
    xe = LEGX - leg_hx(23.5) + 0.03
    prismx(a, [(22.4, -0.55), (22.4, 0.55), (22.75, 0.90), (24.25, 0.90), (24.6, 0.55), (24.6, -0.55), (24.25, -0.90),
               (22.75, -0.90)], -xe, xe, CONCRETE, 'matte', ends=False)
    xe = LEGX - leg_hx(-3.0) - 0.10
    prismx(a, [(-3.7, -0.50), (-3.7, 0.50), (-3.45, 0.75), (-2.45, 0.75), (-2.2, 0.50), (-2.2, -0.50), (-2.45, -0.75),
               (-3.45, -0.75)], -xe, xe, CONCRETE, 'matte', ends=False)
    if lod == 2:
        return
    a.box((0, 22.30, 0), (0.36, 0.20, 0.36), RED, 'glow')                                      # navigation light
    if lod == 1:
        return
    for sz in (-1, 1):                                                                          # recessed panels, walkway rail
        (qf if sz > 0 else qb)(a, -4.6, 4.6, 23.05, 23.95, sz * 0.92, ZINC)
        for y in (25.10, 25.55):
            a.face([(-5.6, y, sz*0.5), (5.6, y, sz*0.5), (5.6, y + 0.05, sz*0.5), (-5.6, y + 0.05, sz*0.5)], IRON)
        for i in range(8):
            x = -5.6 + 1.6 * i
            a.face([(x - 0.025, 24.6, sz*0.5), (x + 0.025, 24.6, sz*0.5), (x + 0.025, 25.6, sz*0.5), (x - 0.025, 25.6, sz*0.5)], IRON)
    for s in (-1, 1):                                                                           # haunches under the crosshead
        xi = s * (LEGX - leg_hx(22.0))
        a.face([(xi, 21.2, 0.5), (xi, 22.4, 0.5), (xi - s*1.3, 22.4, 0.5)][::s], CONCRETE)
        a.face([(xi, 21.2, -0.5), (xi - s*1.3, 22.4, -0.5), (xi, 22.4, -0.5)][::s], CONCRETE)
        a.face([(xi, 21.2, -0.5), (xi - s*1.3, 22.4, -0.5), (xi - s*1.3, 22.4, 0.5), (xi, 21.2, 0.5)][::s], CONCRETE)


MODELS = [('lizard', lizard), ('dunnet', dunnet), ('tide', tide), ('firth', firth)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1, 2):
            a.asset(name, lod)
            fn(a, lod)
