"""Bottom to Top · group 56 · The long cut: picturehouse, lantern, filmcan. LOD 0 and 1 each.

Metres, +Y up. Screen and projector face the audience at +Z; the projector throws towards -Z.

picturehouse · one body, origin on the ground at the centre. x +-3.92, y 0 to 5.56, z +-1.14 (the outrigger feet).
  The canvas is one flat quad at z 0, x +-3.20, y 1.50 to 5.10, facing +Z, with a 25 mm dark surround in the same
  plane. Nothing else is in front of that rectangle: the frame's uprights are at x +-3.50, its beams at y 1.20 and
  5.45, the dark drapes above y 5.125 and below y 1.475, the scarlet side banners outside x 3.60. The back of the
  canvas is a separate face at z -0.012.

lantern · three parts at both levels
  body   (0, 0, 0)               flight case (top y 0.94), mustard rack, projector, lens centre (0, 1.29, -0.44)
  feed   (0.228, 1.70, 0.247)    full reel: film wound to radius 0.18
  take   (0.228, 1.70, -0.247)   nearly empty reel: film to 0.085, a poppy leader, spokes set at another angle
  Reels: radius 0.217, flanges at x 0.205 to 0.209 and 0.247 to 0.251, five open windows each. The body stays inside
  x 0.20 wherever a reel sweeps; the only body part beyond it is the spindle through each hub (to x 0.262).
  Operator's side: the speed dial, two toggle switches and a pilot lamp are on the +X face below the reels (y 1.17 to
  1.42); two more dials and a meter are on the back of the lamp house at z 0.40. x -0.45 to +0.45 (case), z +-0.56.

filmcan · one body, origin at the centre of its base. Tin radius 0.144, lid 0.148; the clasp (+Z) and hinge (-Z)
  reach radius 0.154, so 0.308 across; height 0.09. Lid: live 'paint' (auto). Label: 'accent', off-centre in the
  recessed top, beside a folding wire handle.

Fixed colours: poppy 0xC64030, petrol 0x165762, parchment 0xF0DCB1, ink 0x192737, alloy 0xAABBC1 (metal), mustard
0xD2A12E, timber 0x8A6A4A, leather 0x5A3A28, bakelite 0x33241E. 'glow' only on the projector's pilot lamp;
'window' on the lens glass.

Triangles, counted by hand:
  picturehouse 1288 / 284 (ceiling 1560 / 440) · lantern 1994 / 556 (2020 / 580) · filmcan 372 / 94 (376 / 108)
  lantern close: body 1090, feed 476, take 428 · middle: body 236, feed 180, take 140
"""
from math import cos, sin, tau, pi

POPPY, PETROL, PARCH, INK, ALLOY, MUSTARD, TIMBER, LEATHER, BAKE = 0xC64030, 0x165762, 0xF0DCB1, 0x192737, 0xAABBC1, 0xD2A12E, 0x8A6A4A, 0x5A3A28, 0x33241E
ALU, INKK, PET, CRM = (ALLOY, 'metal'), (INK, 'matte'), (PETROL, 'paint'), (PARCH, 'paint')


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


def two(a, pts, key):
    """A piece of cloth: the same face drawn from both sides. 4 triangles for a quad, 2 for a triangle."""
    a.face(list(pts), key[0], key[1])
    a.face(list(pts[::-1]), key[0], key[1])


def block(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents, 2 triangles a face; skip any of f b l r t u (front +Z, back, left -X, right, top, under)."""
    c = ((x0 + x1)/2, (y0 + y1)/2, (z0 + z1)/2)
    faces = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)],
             'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)],
             't': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for f in 'fblrtu':
        if f not in skip:
            out(a, faces[f], c, key)


def tube(a, p, q, r, key, n, cap=False, top=None):
    """a.tube with a key: 2n triangles open, 4n - 4 capped."""
    a.tube(p, q, r, key[0], key[1], sides=n, top=top, cap=cap)


def prism(a, sec, x0, x1, key, skip=()):
    """Extrude the convex section sec = [(z, y)] from x0 to x1, with both ends: 2 an edge, len - 2 an end."""
    n = len(sec)
    c = ((x0 + x1)/2, sum(p[1] for p in sec)/n, sum(p[0] for p in sec)/n)
    for i in range(n):
        if i not in skip:
            (za, ya), (zb, yb) = sec[i], sec[(i + 1) % n]
            out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], c, key)
    for x in (x0, x1):
        P = [(x, y, z) for z, y in sec]
        for k in range(1, n - 1):
            out(a, [P[0], P[k], P[k + 1]], c, key)


def polar(c, r, t, dx=0.0):
    """A point in the plane of a reel about c: t is measured from +Z up towards +Y."""
    return (c[0] + dx, c[1] + r*sin(t), c[2] + r*cos(t))


def hoop(a, c, n, prof, keys):
    """Ring about the X axis through c. prof is the closed cross-section [(radius, x offset)]; keys gives one key per
    edge of it, None to leave that edge open. 2 triangles per drawn edge per segment."""
    m = len(prof)
    mr, mx = sum(p[0] for p in prof)/m, sum(p[1] for p in prof)/m
    for k in range(n):
        t0, t1 = tau*k/n, tau*(k + 1)/n
        ref = polar(c, mr, (t0 + t1)/2, mx)
        for e in range(m):
            if keys[e] is not None:
                (r0, d0), (r1, d1) = prof[e], prof[(e + 1) % m]
                out(a, [polar(c, r0, t0, d0), polar(c, r0, t1, d0), polar(c, r1, t1, d1), polar(c, r1, t0, d1)], ref, keys[e])


def spoke(a, c, t, r0, r1, hw, x0, x1, key):
    """A flat spoke set radially in a reel: its two faces and two edges; its ends are inside the hub and the rim. 8."""
    d, w = (0.0, sin(t), cos(t)), (0.0, cos(t), -sin(t))
    P = lambda r, s, x: (c[0] + x, c[1] + d[1]*r + w[1]*s, c[2] + d[2]*r + w[2]*s)
    m = P((r0 + r1)/2, 0.0, (x0 + x1)/2)
    for q in ([P(r0, -hw, x0), P(r1, -hw, x0), P(r1, hw, x0), P(r0, hw, x0)], [P(r0, -hw, x1), P(r1, -hw, x1), P(r1, hw, x1), P(r0, hw, x1)],
              [P(r0, -hw, x0), P(r1, -hw, x0), P(r1, -hw, x1), P(r0, -hw, x1)], [P(r0, hw, x0), P(r1, hw, x0), P(r1, hw, x1), P(r0, hw, x1)]):
        out(a, q, m, key)


def turn(a, prof, n, keys, drops=None):
    """Lathe prof = [(radius, y)] about the Y axis: 2n triangles a band; a radius of 0 closes it with n. drops[i] moves
    band i's reference point down, for a band that faces up or inward."""
    for i in range(len(prof) - 1):
        if keys[i] is None:                                                                       # a step in the profile that is not drawn
            continue
        (r0, y0), (r1, y1) = prof[i], prof[i + 1]
        ref = (0.0, (y0 + y1)/2 - (drops[i] if drops else 0.0), 0.0)
        for k in range(n):
            t0, t1 = tau*k/n, tau*(k + 1)/n
            A0, A1 = (r0*cos(t0), y0, r0*sin(t0)), (r0*cos(t1), y0, r0*sin(t1))
            if r1 == 0.0:
                out(a, [A0, A1, (0.0, y1, 0.0)], ref, keys[i])
            elif r0 == 0.0:
                out(a, [(0.0, y0, 0.0), (r1*cos(t0), y1, r1*sin(t0)), (r1*cos(t1), y1, r1*sin(t1))], ref, keys[i])
            else:
                out(a, [A0, A1, (r1*cos(t1), y1, r1*sin(t1)), (r1*cos(t0), y1, r1*sin(t0))], ref, keys[i])


# ----------------------------------------------------------------------------
# picturehouse
# ----------------------------------------------------------------------------
def picturehouse(a, lod):
    behind = (0.0, 3.3, -1.0)
    out(a, [(-3.20, 1.50, 0.0), (3.20, 1.50, 0.0), (3.20, 5.10, 0.0), (-3.20, 5.10, 0.0)], behind, (0xF4EFE2, 'matte'))          # [2] the blank canvas
    for x0, x1, y0, y1 in ((-3.225, -3.20, 1.475, 5.125), (3.20, 3.225, 1.475, 5.125), (-3.20, 3.20, 5.10, 5.125), (-3.20, 3.20, 1.475, 1.50)):
        out(a, [(x0, y0, 0.0), (x1, y0, 0.0), (x1, y1, 0.0), (x0, y1, 0.0)], behind, INKK)                                     # [8] dark surround
    out(a, [(-3.225, 1.475, -0.012), (3.225, 1.475, -0.012), (3.225, 5.125, -0.012), (-3.225, 5.125, -0.012)], (0.0, 3.3, 1.0), (0xCDBB95, 'matte'))   # [2] its back
    n = 6 if lod == 0 else 3
    for sx in (-1, 1):
        x = sx*3.50
        for sz in (-1, 1):
            tube(a, (x, 0.10, sz*0.09), (x, 5.50, sz*0.09), 0.03, ALU, n, cap=lod == 0)           # [80 / 24] uprights: two chords each
        tube(a, (x, 0.05, -1.14), (x, 0.05, 1.14), 0.05, ALU, 8 if lod == 0 else 4, cap=True)     # [56 / 24] outrigger feet, 2.28 m, base at y 0
        tube(a, (x, 0.10, -1.05), (x, 2.90, -0.09), 0.025, ALU, n)                                # [24 / 12] long brace behind
        tube(a, (x, 0.10, 1.05), (x, 1.25, 0.09), 0.025, ALU, n)                                  # [24 / 12] short brace in front, below the canvas
        tube(a, (x, 5.35, 0.0), (sx*3.93, 5.35, 0.0), 0.02, ALU, 4 if lod == 0 else 3, cap=lod == 0)   # [24 / 12] banner arm
        for sz in (-1, 1):                                                                        # [208 / 40] low ballast boxes on the feet
            z0, z1 = sorted((sz*0.62, sz*1.02))
            zm = (z0 + z1)/2
            # the box stands on the top of the foot tube at y 0.100: top and four sides drawn, the hidden underside not
            block(a, x - 0.22, x + 0.22, 0.10, 0.32, z0, z1, (0x3F4A52, 'matte'), skip='u')       # [10]
            if lod == 0:
                block(a, x - 0.03, x + 0.03, 0.32, 0.332, z0, z1, INKK, skip='u')                 # [10] strap, lying on the lid, ends closed
                for dx in (-0.09, 0.09):
                    block(a, x + dx - 0.012, x + dx + 0.012, 0.32, 0.36, zm - 0.012, zm + 0.012, ALU, skip='u')   # [20] risers from the lid
                a.beam((x - 0.10, 0.36, zm), (x + 0.10, 0.36, zm), 0.02, ALLOY, 'metal', depth=0.02)   # [12] handle, through both risers
        # scarlet canvas down the side in six scallops, billowing a little                         [72 / 72]
        for k in range(6):
            y1, y0 = 5.33 - 0.62*k, 5.33 - 0.62*(k + 1)
            z = 0.03 if k % 2 else -0.03
            pts = [(sx*3.60, y1, 0.0), (sx*3.80, y1 - 0.04, z), (sx*3.92, (y0 + y1)/2, z), (sx*3.80, y0 + 0.04, z), (sx*3.60, y0, 0.0)]
            if lod == 0:
                pts = pts[:2] + [(sx*3.89, y1 - 0.16, z)] + pts[2:3] + [(sx*3.89, y0 + 0.16, z)] + pts[3:]
            for i in range(1, len(pts) - 1):
                two(a, [pts[0], pts[i], pts[i + 1]], (POPPY, 'matte'))                            # [120 close: 5 a scallop, both sides]
    for y in (1.20, 5.45):
        if lod == 0:
            for sz in (-1, 1):
                tube(a, (-3.50, y, sz*0.09), (3.50, y, sz*0.09), 0.03, ALU, 6)                    # [48] beams: two chords each
            for k in range(12):
                tube(a, (-3.21 + 0.5836*k, y, -0.09), (-3.21 + 0.5836*k, y, 0.09), 0.015, ALU, 4)   # [192] their struts
        else:
            tube(a, (-3.50, y, 0.0), (3.50, y, 0.0), 0.06, ALU, 4)                                # [16]
    block(a, -3.42, 3.42, 5.125, 5.40, -0.03, 0.02, INKK)                                         # [12] dark drape above
    pleats = 24 if lod == 0 else 12
    P = [(-3.42 + 6.84*k/pleats, 0.03 if k % 2 == 0 else -0.05) for k in range(pleats + 1)]
    for k in range(pleats):                                                                       # [96 / 48] pleated dark drape below
        two(a, [(P[k][0], 0.22, P[k][1]), (P[k + 1][0], 0.22, P[k + 1][1]), (P[k + 1][0], 1.475, P[k + 1][1]), (P[k][0], 1.475, P[k][1])], INKK)
    if lod == 1:
        return
    for sx in (-1, 1):
        x = sx*3.50
        block(a, x - 0.06, x + 0.06, 5.40, 5.56, -0.12, 0.12, ALU)                                # [24] corner blocks
        for k in range(9):                                                                        # [288] rungs and diagonals in each upright
            y = 0.50 + 0.60*k
            tube(a, (x, y, -0.09), (x, y, 0.09), 0.015, ALU, 4)
            tube(a, (x, y, -0.09 if k % 2 else 0.09), (x, y + (0.60 if k < 8 else 0.20), 0.09 if k % 2 else -0.09), 0.012, ALU, 4)
        for k in range(10):                                                                       # [80] ties lacing the canvas to the frame
            y = 1.70 + 0.355*k
            dy = 0.05 if k % 2 else -0.05
            two(a, [(sx*3.225, y - 0.012, 0.0), (sx*3.45, y + dy - 0.012, 0.0), (sx*3.45, y + dy + 0.012, 0.0), (sx*3.225, y + 0.012, 0.0)], (PARCH, 'matte'))


# ----------------------------------------------------------------------------
# lantern
# ----------------------------------------------------------------------------
FEED, TAKE = (0.228, 1.70, 0.247), (0.228, 1.70, -0.247)
FILM = (0x241E1B, 'paint')


def reel(a, lod, c, full):
    """Open five-spoke reel about X. The feed reel is full; the take reel is nearly empty, with a poppy leader and its
    spokes at a different angle."""
    ph = 0.2 if full else 0.9
    if lod == 1:
        hoop(a, c, 10, [(0.217, -0.023), (0.217, 0.023), (0.185, 0.023), (0.185, -0.023)], [ALU]*4)   # [80] one rim for both flanges
        for k in range(5):
            spoke(a, c, ph + tau*k/5, 0.04, 0.19, 0.016, -0.023, 0.023, ALU)                      # [40]
        tube(a, (0.205, c[1], c[2]), (0.251, c[1], c[2]), 0.05 if full else 0.08, (PETROL if full else POPPY, 'paint'), 6, cap=True)   # [20]
        if full:
            hoop(a, c, 10, [(0.18, -0.018), (0.18, 0.018), (0.05, 0.018), (0.05, -0.018)], [None, FILM, None, FILM])   # [40] the film's two faces
        return
    for dx in (-0.021, 0.021):
        hoop(a, c, 20, [(0.217, dx - 0.002), (0.217, dx + 0.002), (0.185, dx + 0.002), (0.185, dx - 0.002)], [ALU, ALU, None, ALU])   # [240] flange rims
        for k in range(5):
            spoke(a, c, ph + tau*k/5, 0.045, 0.188, 0.014, dx - 0.002, dx + 0.002, ALU)           # [80]
    tube(a, (0.205, c[1], c[2]), (0.251, c[1], c[2]), 0.05, (PETROL if full else BAKE, 'paint'), 10, cap=True)   # [36] hub
    if full:
        hoop(a, c, 20, [(0.18, -0.019), (0.18, 0.019), (0.05, 0.019), (0.05, -0.019)], [FILM, FILM, None, FILM])   # [120] a full winding
    else:
        hoop(a, c, 10, [(0.085, -0.019), (0.085, 0.019), (0.05, 0.019), (0.05, -0.019)], [FILM, FILM, None, FILM])   # [60] a few turns
        t = ph + 0.63
        a.beam(polar(c, 0.08, t), polar(c, 0.16, t + 0.25), 0.03, POPPY, 'paint', depth=0.004)    # [12] the leader, lying on a spoke gap


def lantern_body(a, lod):
    wood, must, bake = (TIMBER, 'matte'), (MUSTARD, 'paint'), (BAKE, 'paint')
    block(a, -0.45, 0.45, 0.06 if lod == 0 else 0.0, 0.94, -0.56, 0.56, wood, skip='u')           # [10] flight case
    housing = [(-0.26, 1.16), (-0.26, 1.44), (-0.22, 1.50), (0.06, 1.50), (0.10, 1.46), (0.10, 1.16)]
    lamp = [(0.10, 1.16), (0.10, 1.52), (0.14, 1.58), (0.36, 1.58), (0.40, 1.52), (0.40, 1.16)]
    block(a, -0.17, 0.17, 1.10, 1.16, -0.30, 0.42, PET)                                           # [12] base
    prism(a, housing, -0.16, 0.17, CRM, skip=(5,))                                                # [18] cream mechanism housing
    prism(a, lamp, -0.15, 0.15, PET, skip=(5,))                                                   # [18] petrol lamp house
    a.beam((0.175, 1.47, 0.06), (0.185, 1.70, 0.247), 0.03, PETROL, 'paint', depth=0.05)          # [24] reel arms
    a.beam((0.175, 1.47, -0.14), (0.185, 1.70, -0.247), 0.03, PETROL, 'paint', depth=0.05)
    if lod == 1:
        block(a, -0.30, 0.30, 0.94, 1.10, -0.36, 0.36, must, skip='u')                            # [10] the rack, as one block
        tube(a, (0.0, 1.58, 0.25), (0.0, 1.67, 0.25), 0.06, PET, 5, cap=True)                     # [16] chimney
        tube(a, (0.0, 1.29, -0.26), (0.0, 1.29, -0.44), 0.055, INKK, 8, cap=True, top=0.066)      # [28] lens barrel
        tube(a, (0.0, 1.29, -0.435), (0.0, 1.29, -0.443), 0.05, (0x8FB6C8, 'window'), 6, cap=True)   # [20] glass
        tube(a, (0.17, 1.32, -0.12), (0.20, 1.32, -0.12), 0.05, bake, 8, cap=True)                # [28] speed dial
        a.box((0.185, 1.31, 0.0), (0.03, 0.14, 0.03), INK, 'matte')                               # [12] switches
        for x in (-0.07, 0.07):
            tube(a, (x, 1.40, 0.40), (x, 1.40, 0.44), 0.035, bake, 6, cap=True)                   # [40] rear dials
        return
    # flight case: feet, alloy edging round the lid, leather corners, latches, handle                [172]
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx*0.34, sx*0.42))
            z0, z1 = sorted((sz*0.44, sz*0.52))
            block(a, x0, x1, 0.0, 0.06, z0, z1, INKK, skip='t')                                   # [40]
            for y0, y1 in ((0.06, 0.15), (0.85, 0.948)):
                xa, xb = sorted((sx*0.37, sx*0.458))
                za, zb = sorted((sz*0.48, sz*0.568))
                block(a, xa, xb, y0, y1, za, zb, (LEATHER, 'matte'), skip=('l' if sx > 0 else 'r') + ('b' if sz > 0 else 'f') + 'u')   # [48] three faces show
    for z0, z1, x0, x1, skip in ((0.56, 0.568, -0.37, 0.37, 'blr'), (-0.568, -0.56, -0.37, 0.37, 'flr'), (-0.48, 0.48, 0.45, 0.458, 'lfb'),
                                 (-0.48, 0.48, -0.458, -0.45, 'rfb')):
        block(a, x0, x1, 0.70, 0.73, z0, z1, ALU, skip=skip)                                      # [24] the lid's edging
    for x in (-0.22, 0.22):
        a.box((x, 0.715, 0.575), (0.07, 0.10, 0.02), ALLOY, 'metal')                              # [24] latches
    for z in (-0.12, 0.12):
        a.box((0.47, 0.50, z), (0.04, 0.03, 0.03), ALLOY, 'metal')                                # [24] handle posts
    a.beam((0.49, 0.50, -0.12), (0.49, 0.50, 0.12), 0.025, LEATHER, 'matte', depth=0.025)         # [12] handle
    # the scuffed mustard rack that lifts the machine: legs, rails, shelf. The scuffing is in the paint: the two
    # rails and the leg on the operator's side are a worn, duller mustard                          [76]
    worn = (0xA8873A, 'matte')
    for sx in (-1, 1):
        for sz in (-1, 1):
            tube(a, (sx*0.30, 0.94, sz*0.36), (sx*0.30, 1.10, sz*0.36), 0.015, worn if (sx > 0 and sz > 0) else must, 4)   # [32]
        tube(a, (sx*0.30, 1.085, -0.36), (sx*0.30, 1.085, 0.36), 0.015, worn if sx > 0 else must, 4)   # [16]
        tube(a, (-0.30, 1.085, sx*0.36), (0.30, 1.085, sx*0.36), 0.015, worn if sx > 0 else must, 4)   # [16]
    block(a, -0.30, 0.30, 1.088, 1.10, -0.36, 0.36, INKK)                                         # [12]
    # lamp house: chimney and cap, three louvres on the far side                                   [86]
    tube(a, (0.0, 1.58, 0.25), (0.0, 1.66, 0.25), 0.06, PET, 8, cap=True)
    tube(a, (0.0, 1.67, 0.25), (0.0, 1.685, 0.25), 0.08, ALU, 8, cap=True)
    for y in (1.26, 1.34, 1.42):
        block(a, -0.165, -0.15, y, y + 0.03, 0.15, 0.35, INKK, skip='r')
    # lens: barrel, alloy front ring, glass, focus knob                                            [160]
    tube(a, (0.0, 1.29, -0.26), (0.0, 1.29, -0.40), 0.055, INKK, 12, cap=True)
    tube(a, (0.0, 1.29, -0.40), (0.0, 1.29, -0.44), 0.066, ALU, 12, cap=True)
    tube(a, (0.0, 1.29, -0.435), (0.0, 1.29, -0.443), 0.05, (0x8FB6C8, 'window'), 12, cap=True)
    tube(a, (0.05, 1.29, -0.33), (0.085, 1.29, -0.33), 0.02, bake, 8, cap=True)
    # spindles through the reels, and the bosses that carry them                                   [112]
    for c in (FEED, TAKE):
        tube(a, (0.17, c[1], c[2]), (0.262, c[1], c[2]), 0.012, ALU, 8, cap=True)
        tube(a, (0.17, c[1], c[2]), (0.20, c[1], c[2]), 0.035, PET, 8, cap=True)
    # operator's panel on +X: speed dial with pointer, two toggles, pilot lamp                     [178]
    block(a, 0.17, 0.185, 1.17, 1.42, -0.20, 0.05, INKK, skip='l')
    tube(a, (0.185, 1.32, -0.12), (0.20, 1.32, -0.12), 0.05, bake, 12, cap=True)
    tube(a, (0.20, 1.32, -0.12), (0.225, 1.32, -0.12), 0.032, bake, 8, cap=True)
    a.box((0.227, 1.34, -0.12), (0.004, 0.03, 0.008), PARCH, 'paint')
    for y in (1.26, 1.36):
        tube(a, (0.185, y, 0.0), (0.195, y, 0.0), 0.018, ALU, 6, cap=True)
        tube(a, (0.195, y, 0.0), (0.225, y + 0.02, 0.0), 0.006, bake, 4, cap=True)
    tube(a, (0.185, 1.21, -0.12), (0.20, 1.21, -0.12), 0.014, (0xFFB23E, 'glow'), 6, cap=True)
    # the back of the lamp house: two more dials and a meter                                       [132]
    for x in (-0.07, 0.07):
        tube(a, (x, 1.40, 0.40), (x, 1.40, 0.425), 0.035, bake, 10, cap=True)
        tube(a, (x, 1.40, 0.425), (x, 1.40, 0.45), 0.02, (PARCH if x < 0 else POPPY, 'paint'), 6, cap=True)
    block(a, -0.05, 0.05, 1.24, 1.31, 0.40, 0.41, INKK, skip='b')
    block(a, -0.04, 0.04, 1.25, 1.30, 0.41, 0.414, CRM, skip='b')
    # film path on +X above the panel: two sprocket drums; and a carrying handle on top            [92]
    for z in (-0.16, 0.02):
        tube(a, (0.17, 1.455, z), (0.20, 1.455, z), 0.028, ALU, 8, cap=True)
    for z in (-0.18, -0.02):
        a.box((0.0, 1.52, z), (0.03, 0.04, 0.03), ALLOY, 'metal')
    a.beam((0.0, 1.54, -0.18), (0.0, 1.54, -0.02), 0.025, LEATHER, 'matte', depth=0.02)


# ----------------------------------------------------------------------------
# filmcan
# ----------------------------------------------------------------------------
def filmcan(a, lod):
    tin, lid = ALU, ('paint', 'auto')
    if lod == 1:
        turn(a, [(0.144, 0.0), (0.144, 0.05), (0.148, 0.05), (0.148, 0.078), (0.140, 0.088), (0.0, 0.088)], 10, [tin, None, lid, lid, lid],
             drops=(0.0, 0.0, 0.0, 0.0, 1.0))                                                     # [70]
        out(a, [(-0.04, 0.0895, -0.06), (0.07, 0.0895, -0.06), (0.07, 0.0895, 0.01), (-0.04, 0.0895, 0.01)], (0, 0, 0), ('accent', 'matte'))   # [2]
        block(a, -0.02, 0.02, 0.03, 0.07, 0.146, 0.154, tin, skip='b')                            # [10] clasp
        a.beam((-0.07, 0.0882, 0.06), (0.07, 0.0882, 0.06), 0.008, ALLOY, 'metal', depth=0.003)   # [12] handle, bedded in the lid: top at y 0.0897
        return
    turn(a, [(0.0, 0.0), (0.144, 0.0), (0.144, 0.05)], 20, [tin, tin], drops=(-1.0, 0.0))         # [60] base and wall
    turn(a, [(0.144, 0.048), (0.148, 0.048), (0.148, 0.078), (0.140, 0.088), (0.100, 0.088), (0.098, 0.082), (0.0, 0.082)], 20,
         [lid, lid, lid, lid, lid, lid], drops=(-1.0, 0.0, 0.0, 1.0, 1.0, 1.0))                   # [220] lid: lip, wall, bevel, raised ring, recess
    # the paper label, off-centre in the recess, 3 mm proud; a second slip beside it                [6]
    lab = [(-0.050, -0.070), (0.040, -0.070), (0.062, -0.050), (0.062, -0.012), (0.040, 0.004), (-0.050, 0.004)]
    for k in range(1, 5):
        out(a, [(lab[0][0], 0.085, lab[0][1]), (lab[k][0], 0.085, lab[k][1]), (lab[k + 1][0], 0.085, lab[k + 1][1])], (0, 0, 0), ('accent', 'matte'))
    out(a, [(-0.075, 0.085, -0.040), (-0.058, 0.085, -0.040), (-0.058, 0.085, 0.0), (-0.075, 0.085, 0.0)], (0, 0, 0), (PARCH, 'matte'))
    # clasp at +Z with its lever, hinge at -Z                                                      [30]
    block(a, -0.022, 0.022, 0.028, 0.07, 0.146, 0.152, tin, skip='b')
    block(a, -0.012, 0.012, 0.040, 0.075, 0.152, 0.154, (POPPY, 'paint'), skip='b')
    block(a, -0.03, 0.03, 0.040, 0.062, -0.154, -0.146, tin, skip='f')
    # a wire handle folded flat in the recess, on two lugs                                         [56]
    for x in (-0.06, 0.06):
        block(a, x - 0.008, x + 0.008, 0.082, 0.089, 0.035, 0.051, tin, skip='u')
        a.beam((x, 0.086, 0.043), (x*0.75, 0.086, 0.078), 0.005, ALLOY, 'metal', depth=0.004)
    a.beam((-0.045, 0.086, 0.078), (0.045, 0.086, 0.078), 0.005, ALLOY, 'metal', depth=0.004)


def create(a):
    for lod in (0, 1):
        a.asset('picturehouse', lod)
        picturehouse(a, lod)
    for lod in (0, 1):
        a.asset('lantern', lod)
        lantern_body(a, lod)
        a.part('feed', FEED)
        reel(a, lod, FEED, True)
        a.part('take', TAKE)
        reel(a, lod, TAKE, False)
    for lod in (0, 1):
        a.asset('filmcan', lod)
        filmcan(a, lod)
