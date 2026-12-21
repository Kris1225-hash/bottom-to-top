"""Bottom to Top · group 41 · North Kessock: firthhome, ferryinn, netloft. One part 'body' each, three levels.

Origin under the centre of the footprint at pavement height; +Z faces the waterfront. Stone footing continues to y -1.2.
Channels: 'wall' harling, 'stone' masonry, 'door' door paint, 'slate' roofs, 'trim' frames; glass is the cool 'window'.

firthhome  walls x +-4.50, z +-3.40; eaves y 3.4, ridge y 6.5 along X (slate top 6.62); chimneys on both gables, pots to
           y 7.78; two dormers in the front slope at x +-2.3; door at x 0 under a small hood; eaves overhang 0.30
ferryinn   walls x +-7.00, z +-4.20; eaves y 6.0, ridge y 9.1 along X; chimney pots to y 10.38; two-storey corner bay at
           the front left, x -6.9..-4.7, standing 0.38 proud up to y 5.70; canopy hung on two raking brackets;
           nothing on the front passes z 4.63 (bay window frames) or 4.62 (flashing over the fascia)
           LOD 0 ground floor is a real room: inside x +-6.76, z +-3.96, floor y 0.015, ceiling y 2.93, beams from
           y 2.60; entry open x -1..1, y 0.015..2.40; bar windows cut through at x -4.30..-2.90, 2.90..4.50,
           4.90..6.50, y 0.95..2.45, with no glass in them
           FASCIA blank dark teal: centre (0, 3.21, 4.57), 5.00 wide x 0.82 high, front face exactly z 4.57
netloft    walls x +-3.80, z +-3.40; gable to the water, ridge y 6.0 along Z (roof top 6.08); side eaves y 3.2;
           red double doors x +-1.5 to y 2.9; loft opening y 3.55..4.45; pulley hood y 4.85..5.45 out to z 3.83
"""
from math import cos, sin, tau, sqrt

WALL, STONE, DOORK, SLATE, TRIM = ('wall', 'matte'), ('stone', 'stone'), ('door', 'paint'), ('slate', 'roof'), ('trim', 'paint')
GLASS, EDGE, SOFFIT, IRON = (0x234457, 'window'), (0x1D232B, 'matte'), (0xD9D3BE, 'matte'), (0x1D232B, 'metal')
TIMBER, TIMBER_D, OXIDE, TIN, TIN_D = (0x8C7B66, 'matte'), (0x7A6A58, 'matte'), (0x8E3B2A, 'paint'), (0x8E9A94, 'metal'), (0x7B8782, 'metal')
FASCIA = (0.0, 3.21, 4.57)
X, Y, Z = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cen(pts):
    return tuple(sum(p[i] for p in pts) / len(pts) for i in range(3))


def out(a, pts, c, col, mat='matte'):
    """Face wound so that it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def box(a, x0, x1, y0, y1, z0, z1, key, skip=''):
    """Box by extents; skip any of the faces x (x0), X (x1), y, Y, z, Z."""
    c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    f = {'x': [(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], 'X': [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
         'y': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], 'Y': [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)],
         'z': [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], 'Z': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
    for k, pts in f.items():
        if k not in skip:
            out(a, pts, c, *key)


def bar(a, p0, p1, side, up, w, h, key):
    """Raised strip from p0 to p1 lying on a surface: w wide along side, standing h along up. No underside."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]], [q[0], q[1], t[1], t[0]], [q[3], q[2], t[2], t[3]]):
        out(a, f, c, *key)


def frame(a, pts, up, w, h, key):
    """Raised surround to a four-sided panel; alternate strips run through so the corners butt, never overlap."""
    for k in range(4):
        p, q = pts[k], pts[(k + 1) % 4]
        e = unit(sub(q, p))
        ext = w/2 if k % 2 == 0 else -w/2
        bar(a, add(p, e, -ext), add(q, e, ext), cross(up, e), up, w, h, key)


def faces(hx, hz):
    """Wall mappers P(u, y, k): u along the wall, k standing proud of it. Front, back, left, right, with their normals."""
    return {'front': (lambda u, y, k=0.0: (u, y, hz + k), Z), 'back': (lambda u, y, k=0.0: (-u, y, -hz - k), (0.0, 0.0, -1.0)),
            'left': (lambda u, y, k=0.0: (-hx - k, y, u), (-1.0, 0.0, 0.0)), 'right': (lambda u, y, k=0.0: (hx + k, y, -u), X)}


def window(a, face, u0, u1, y0, y1, lod, sill=True, mull=True):
    """Framed light on a wall: glass standing 2 cm proud; painted frame, glazing bar and stone sill up close."""
    P, n = face
    back = P((u0 + u1)/2, (y0 + y1)/2, -1.0)
    out(a, [P(u0, y0, 0.02), P(u1, y0, 0.02), P(u1, y1, 0.02), P(u0, y1, 0.02)], back, *GLASS)
    if lod:
        return
    frame(a, [P(u0, y0), P(u1, y0), P(u1, y1), P(u0, y1)], n, 0.09, 0.05, TRIM)
    um = (u0 + u1)/2
    if mull:
        bar(a, P(um, y0 + 0.045), P(um, y1 - 0.045), sub(P(u1, y0), P(u0, y0)), n, 0.05, 0.045, TRIM)
    if sill:
        bar(a, P(u0 - 0.10, y0 - 0.085), P(u1 + 0.10, y0 - 0.085), Y, n, 0.08, 0.10, STONE)


def door(a, face, u0, u1, y0, y1, lod, key=DOORK, light=True):
    """Storm door: painted slab standing proud in a frame, small top light, step, handle."""
    P, n = face
    back = P((u0 + u1)/2, (y0 + y1)/2, -1.0)
    out(a, [P(u0, y0, 0.03), P(u1, y0, 0.03), P(u1, y1, 0.03), P(u0, y1, 0.03)], back, *key)
    if lod:
        return
    frame(a, [P(u0, y0), P(u1, y0), P(u1, y1), P(u0, y1)], n, 0.10, 0.06, TRIM)
    um = (u0 + u1)/2
    if light:
        out(a, [P(u0 + 0.12, y1 - 0.42, 0.045), P(u1 - 0.12, y1 - 0.42, 0.045), P(u1 - 0.12, y1 - 0.12, 0.045), P(u0 + 0.12, y1 - 0.12, 0.045)], back, *GLASS)
    bar(a, P(u0 + 0.10, y0 + 0.9), P(u0 + 0.10, y0 + 1.05), sub(P(u1, y0), P(u0, y0)), n, 0.04, 0.07, (0xB7C8CD, 'metal'))
    bar(a, P(u0 - 0.15, y0 - 0.06), P(u1 + 0.15, y0 - 0.06), Y, n, 0.12, 0.32, STONE)                # step


def shell(a, M, hu, hv, eave, ridge, lod, foot=0.35, roof=SLATE, ov=0.30, og=0.25, t=0.12, edge=EDGE, strips=None, rstrips=None,
          wall=WALL, tones=None, front=True):
    """Gabled block with its ridge along u. M(u, y, v) maps to model space. Walls with a stone foot, a roof slab with
    dark edges. strips = (boards on the long walls, boards on the gables) tiles the walls in two tones; rstrips does
    the same for roof sheets. front=False leaves out the +v long wall and its foot, for a caller that cuts openings."""
    near, far = lod == 0, lod == 2
    pitch = (ridge - eave) / hv
    ref = M(0.0, eave/2, 0.0)
    y0 = -1.2 if far else foot
    two = tones or (wall, wall)
    for s in (-1, 1):
        v = s*hv
        n = strips[0] if strips and not far else 1
        for i in range(n if (front or s < 0) else 0):
            u0, u1 = -hu + 2*hu*i/n, -hu + 2*hu*(i + 1)/n
            out(a, [M(u0, y0, v), M(u1, y0, v), M(u1, eave, v), M(u0, eave, v)], ref, *two[i % 2])
        u = s*hu
        if strips and not far:
            n = strips[1]
            for i in range(n):
                v0, v1 = -hv + 2*hv*i/n, -hv + 2*hv*(i + 1)/n
                out(a, [M(u, y0, v0), M(u, y0, v1), M(u, eave + (hv - abs(v1))*pitch, v1), M(u, eave + (hv - abs(v0))*pitch, v0)], ref, *two[i % 2])
        else:
            out(a, [M(u, y0, -hv), M(u, y0, hv), M(u, eave, hv), M(u, eave, -hv)], ref, *wall)
            out(a, [M(u, eave, -hv), M(u, eave, hv), M(u, ridge, 0.0)], ref, *wall)
        if not far:
            if front or s < 0:
                out(a, [M(-hu, -1.2, v), M(hu, -1.2, v), M(hu, foot, v), M(-hu, foot, v)], ref, *STONE)
            out(a, [M(u, -1.2, -hv), M(u, -1.2, hv), M(u, foot, hv), M(u, foot, -hv)], ref, *STONE)
    ue, ve, ye = hu + og, hv + ov, eave - ov*pitch
    for s in (-1, 1):
        b = [M(-ue, ye, s*ve), M(ue, ye, s*ve), M(ue, ridge, 0.0), M(-ue, ridge, 0.0)]
        tp = [add(p, Y, t) for p in b]
        c = cen(b + tp)
        n = rstrips if rstrips and not far else 1
        for i in range(n):
            ua, ub = -ue + 2*ue*i/n, -ue + 2*ue*(i + 1)/n
            q = [M(ua, ye + t, s*ve), M(ub, ye + t, s*ve), M(ub, ridge + t, 0.0), M(ua, ridge + t, 0.0)]
            out(a, q, c, *(roof if i % 2 == 0 else (TIN_D if rstrips else roof)))
        out(a, [b[0], b[1], tp[1], tp[0]], c, *edge)
        if not far:
            out(a, b, c, *SOFFIT)
            out(a, [b[1], b[2], tp[2], tp[1]], c, *edge)
            out(a, [b[3], b[0], tp[0], tp[3]], c, *edge)
    return pitch


def chimney(a, x0, x1, z0, z1, y0, y1, lod, pots, key=WALL):
    box(a, x0, x1, y0, y1, z0, z1, key, skip='y')
    if lod == 2:
        return
    box(a, x0 - 0.05, x1 + 0.05, y1, y1 + 0.10, z0 - 0.05, z1 + 0.05, STONE)
    for i in range(pots):
        px = x0 + (x1 - x0)*(i + 0.5)/pots
        a.tube((px, y1 + 0.10, (z0 + z1)/2), (px, y1 + 0.42 + 0.06*(i % 2), (z0 + z1)/2), 0.11, 0xAD7052, 'matte', sides=6 if lod == 0 else 4, top=0.085)


def downpipe(a, x, z, y0, y1, near):
    a.tube((x, y1, z), (x, y0, z), 0.04, 0x1D232B, 'metal', sides=6 if near else 3, cap=False)


# ----------------------------------------------------------------------------
# firthhome
# ----------------------------------------------------------------------------
def firthhome(a, lod):
    near, far = lod == 0, lod == 2
    hx, hz, eave, ridge = 4.5, 3.4, 3.4, 6.5
    pitch = shell(a, lambda u, y, v: (u, y, v), hx, hz, eave, ridge, lod)
    F = faces(hx, hz)
    for s in (-1, 1):                                                                          # a chimney on each gable
        x0, x1 = sorted((s*4.5, s*3.8))
        chimney(a, x0, x1, -0.3, 0.3, 5.9, 7.20, lod, 2)
    # two dormers in the front slope
    for cx in (-2.3, 2.3):
        zf, yb, ye, yr = 2.55, 4.30, 5.05, 5.55
        zc = hz - (ye - eave)/pitch                                                            # where the dormer eaves meet the slope
        zr = hz - (yr - eave)/pitch
        ref = (cx, 4.8, 2.0)
        out(a, [(cx - 0.70, yb, zf), (cx + 0.70, yb, zf), (cx + 0.70, ye, zf), (cx - 0.70, ye, zf)], ref, *WALL)
        out(a, [(cx - 0.70, ye, zf), (cx + 0.70, ye, zf), (cx, yr - 0.03, zf)], ref, *WALL)
        for s in (-1, 1):
            out(a, [(cx + s*0.70, yb, zf), (cx + s*0.70, ye, zf), (cx + s*0.70, ye, zc)], ref, *WALL)   # cheek
            out(a, [(cx + s*0.82, ye - 0.04, zf + 0.18), (cx, yr, zf + 0.18), (cx, yr, zr), (cx + s*0.82, ye - 0.04, zc)], ref, *SLATE)
            if not far:
                out(a, [(cx + s*0.82, ye - 0.04, zf + 0.18), (cx, yr, zf + 0.18), (cx, yr - 0.09, zf + 0.18), (cx + s*0.82, ye - 0.13, zf + 0.18)],
                    (cx, 5.2, 0.0), *EDGE)
        if not far:
            D = (lambda u, y, k=0.0, cx=cx, zf=zf: (cx + u, y, zf + k), Z)
            window(a, D, -0.45, 0.45, 4.38, 4.98, lod, sill=False)
    if far:
        out(a, [(-0.5, 0.0, hz + 0.03), (0.5, 0.0, hz + 0.03), (0.5, 2.1, hz + 0.03), (-0.5, 2.1, hz + 0.03)], (0.0, 1.0, 0.0), *DOORK)
        return
    # front: the lively door under a little slated hood, a window either side
    door(a, F['front'], -0.5, 0.5, 0.12, 2.15, lod)
    for x0 in (-3.0, 1.9):
        window(a, F['front'], x0, x0 + 1.1, 0.95, 2.30, lod)
    hood = [(-0.85, 2.40, hz), (0.85, 2.40, hz), (0.85, 2.28, hz + 0.42), (-0.85, 2.28, hz + 0.42)]
    hb = [add(p, Y, -0.07) for p in hood]
    hc = cen(hood + hb)
    out(a, hood, hc, *SLATE)
    out(a, hb, hc, *SOFFIT)
    for k in (1, 2, 3):
        out(a, [hood[k], hood[(k + 1) % 4], hb[(k + 1) % 4], hb[k]], hc, *EDGE)
    # back door and two windows; a small light in each gable
    door(a, F['back'], 1.6, 2.5, 0.12, 2.10, lod, light=False)
    for x0 in (-3.0, -0.6):
        window(a, F['back'], x0, x0 + 1.0, 1.05, 2.25, lod)
    for side in ('left', 'right'):
        window(a, F[side], -0.4, 0.4, 4.15, 5.05, lod)
        window(a, F[side], -2.3, -1.4, 1.05, 2.25, lod)
    # dark gutter and an exposed drainpipe at the front right
    downpipe(a, 4.25, hz + 0.07, 0.0, 3.25, near)
    if near:
        box(a, -4.6, 4.6, 3.16, 3.25, hz + 0.26, hz + 0.36, IRON)
        box(a, -4.6, 4.6, 3.16, 3.25, -hz - 0.36, -hz - 0.26, IRON)
        a.tube((4.25, 3.20, hz + 0.31), (4.25, 3.05, hz + 0.07), 0.04, 0x1D232B, 'metal', sides=6)   # swan neck
        for y in (0.6, 1.9):
            a.box((4.25, y, hz + 0.045), (0.14, 0.04, 0.09), 0x1D232B, 'metal')
        bar(a, (-4.75, ridge + 0.12, 0.0), (4.75, ridge + 0.12, 0.0), Z, Y, 0.24, 0.05, EDGE)      # ridge tiles
        for sx in (-1, 1):                                                                     # dressed stone margins at the front corners
            for k in range(6):
                w = 0.45 if k % 2 == 0 else 0.28
                x0, x1 = sorted((sx*hx, sx*(hx - w)))
                box(a, x0, x1, 0.37 + 0.50*k, 0.85 + 0.50*k, hz, hz + 0.025, STONE, skip='z')


# ----------------------------------------------------------------------------
# ferryinn
# ----------------------------------------------------------------------------
BAR_WINDOWS = ((-4.30, -2.90), (2.90, 4.50), (4.90, 6.50))                                      # cut through at LOD 0, y 0.95..2.45
OAK, OAK_D, PLASTER, DADO = (0x8A5A3A, 'matte'), (0x4A3424, 'matte'), (0xEDE3C8, 'matte'), (0x14606A, 'paint')


def lath(a, p0, p1, side, up, w, h, key):
    """Joinery strip from p0 to p1 on a wall: its face and both edges, no ends (they die into other trim)."""
    s, u = unit(side), unit(up)
    q = [add(p0, s, -w/2), add(p0, s, w/2), add(p1, s, w/2), add(p1, s, -w/2)]
    t = [add(p, u, h) for p in q]
    c = cen(q + t)
    for f in (t, [q[0], q[3], t[3], t[0]], [q[1], q[2], t[2], t[1]]):
        out(a, f, c, *key)


def inn_front(a, lod):
    """The +Z wall of the inn with the entry open (x -1..1, y 0.015..2.40) and, at LOD 0, the three bar windows cut
    through; then at LOD 0 the whole ground-floor room: inside faces everywhere, floor, ceiling, beams and joinery."""
    near = lod == 0
    zo, zi, xi, fl, cl = 4.2, 3.96, 6.76, 0.015, 2.93
    mid = (0.0, 3.0, 0.0)

    def rect(x0, x1, y0, y1, z, key, ref):
        out(a, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], ref, *key)
    # outside face: stone foot either side of the entry and under its threshold, harling round the openings
    for x0, x1, y1 in ((-7.0, -1.0, 0.35), (1.0, 7.0, 0.35), (-1.0, 1.0, fl)):
        rect(x0, x1, -1.2, y1, zo, STONE, mid)
    if not near:
        for x0, x1, y0, y1 in ((-7.0, -1.0, 0.35, 2.40), (1.0, 7.0, 0.35, 2.40), (-7.0, 7.0, 2.40, 6.0)):
            rect(x0, x1, y0, y1, zo, WALL, mid)
        oc = (0.0, 1.2, 3.2)                                                                   # a simple dark lobby behind the open entry
        for q in ([(-1.0, fl, 2.2), (1.0, fl, 2.2), (1.0, 2.40, 2.2), (-1.0, 2.40, 2.2)], [(-1.0, fl, 2.2), (-1.0, fl, zo), (-1.0, 2.40, zo), (-1.0, 2.40, 2.2)],
                  [(1.0, fl, 2.2), (1.0, fl, zo), (1.0, 2.40, zo), (1.0, 2.40, 2.2)], [(-1.0, 2.40, 2.2), (1.0, 2.40, 2.2), (1.0, 2.40, zo), (-1.0, 2.40, zo)],
                  [(-1.0, fl, 2.2), (1.0, fl, 2.2), (1.0, fl, zo), (-1.0, fl, zo)]):
            m = cen(q)
            out(a, q, (2*m[0] - oc[0], 2*m[1] - oc[1], 2*m[2] - oc[2]), 0x1A1614, 'matte')
        return
    gaps = ((-7.0, -4.30), (-2.90, -1.0), (1.0, 2.90), (4.50, 4.90), (6.50, 7.0))               # wall between the openings, y 0.95..2.45
    rect(-7.0, -1.0, 0.35, 0.95, zo, WALL, mid)
    rect(1.0, 7.0, 0.35, 0.95, zo, WALL, mid)
    for x0, x1 in gaps:
        rect(x0, x1, 0.95, 2.45, zo, WALL, mid)
    rect(-1.0, 1.0, 2.40, 2.45, zo, WALL, mid)
    rect(-7.0, 7.0, 2.45, 6.0, zo, WALL, mid)
    # inside face of the same wall: teal dado, cream plaster
    inref = (0.0, 1.5, 60.0)
    rect(-xi, -1.0, fl, 0.95, zi, DADO, inref)
    rect(1.0, xi, fl, 0.95, zi, DADO, inref)
    for x0, x1 in gaps:
        rect(max(x0, -xi), min(x1, xi), 0.95, 2.45, zi, PLASTER, inref)
    rect(-1.0, 1.0, 2.40, 2.45, zi, PLASTER, inref)
    rect(-xi, xi, 2.45, cl, zi, PLASTER, inref)
    # timber-lined reveals through the wall
    holes = [(-1.0, 1.0, fl, 2.40)] + [(x0, x1, 0.95, 2.45) for x0, x1 in BAR_WINDOWS]
    for n, (x0, x1, y0, y1) in enumerate(holes):
        oc = ((x0 + x1)/2, (y0 + y1)/2, (zo + zi)/2)
        for q in ([(x0, y0, zi), (x0, y0, zo), (x0, y1, zo), (x0, y1, zi)], [(x1, y0, zi), (x1, y0, zo), (x1, y1, zo), (x1, y1, zi)],
                  [(x0, y1, zi), (x1, y1, zi), (x1, y1, zo), (x0, y1, zo)], [(x0, y0, zi), (x1, y0, zi), (x1, y0, zo), (x0, y0, zo)]):
            m = cen(q)
            out(a, q, (2*m[0] - oc[0], 2*m[1] - oc[1], 2*m[2] - oc[2]), *(OAK if n or q[0][1] != q[2][1] or q[0][1] > 1.0 else (0x7A5A3C, 'matte')))
    # outside joinery: frame round the entry, outside the opening only; frames, mullions and sills to the open windows
    P, nz = (lambda u, y, k=0.0: (u, y, zo + k)), Z
    for s in (-1, 1):
        lath(a, P(s*1.06, fl), P(s*1.06, 2.52), X, nz, 0.12, 0.06, TRIM)
    lath(a, P(-1.12, 2.46), P(1.12, 2.46), Y, nz, 0.12, 0.065, TRIM)
    for x0, x1 in BAR_WINDOWS:
        frame(a, [P(x0, 0.95), P(x1, 0.95), P(x1, 2.45), P(x0, 2.45)], nz, 0.09, 0.05, TRIM)
        xm = (x0 + x1)/2
        box(a, xm - 0.03, xm + 0.03, 0.95, 2.45, zo - 0.08, zo, TRIM, skip='yY')                 # mullion standing in the opening
        bar(a, P(x0 - 0.10, 0.865), P(x1 + 0.10, 0.865), Y, nz, 0.08, 0.10, STONE)
    # the room: back and end walls, plank floor, ceiling, deep beams
    for q, key, ref in (([(-xi, fl, -zi), (xi, fl, -zi), (xi, 0.95, -zi), (-xi, 0.95, -zi)], DADO, (0.0, 1.5, -60.0)),
                        ([(-xi, 0.95, -zi), (xi, 0.95, -zi), (xi, cl, -zi), (-xi, cl, -zi)], PLASTER, (0.0, 1.5, -60.0)),
                        ([(-xi, cl, -zi), (xi, cl, -zi), (xi, cl, zi), (-xi, cl, zi)], (0xD9D0B8, 'matte'), (0.0, 60.0, 0.0))):
        out(a, q, ref, *key)
    for s in (-1, 1):
        out(a, [(s*xi, fl, -zi), (s*xi, fl, zi), (s*xi, 0.95, zi), (s*xi, 0.95, -zi)], (s*60.0, 1.5, 0.0), *DADO)
        out(a, [(s*xi, 0.95, -zi), (s*xi, 0.95, zi), (s*xi, cl, zi), (s*xi, cl, -zi)], (s*60.0, 1.5, 0.0), *PLASTER)
        lath(a, (s*xi, 0.95, -zi), (s*xi, 0.95, zi), Y, (-s, 0.0, 0.0), 0.08, 0.035, OAK)          # dado rail
    lath(a, (-xi, 0.95, -zi), (xi, 0.95, -zi), Y, Z, 0.08, 0.035, OAK)
    for i in range(6):                                                                         # scuffed planks running the length of the room
        z0, z1 = -zi + 2*zi*i/6, -zi + 2*zi*(i + 1)/6
        out(a, [(-xi, fl, z0), (xi, fl, z0), (xi, fl, z1), (-xi, fl, z1)], (0.0, -60.0, 0.0), 0x7A5A3C if i % 2 else 0x6B4E34, 'matte')
    for x in (-4.6, -1.6, 1.6, 4.6):                                                            # aged beams, undersides at y 2.60
        box(a, x - 0.11, x + 0.11, 2.60, cl, -zi, zi, OAK_D, skip='YzZ')
    # inside joinery: architraves to the entry and the three windows, and a window board under each
    I = lambda u, y: (u, y, zi)
    back = (0.0, 0.0, -1.0)
    for x0, x1, y0, y1 in holes:
        e = 0.07
        lath(a, I(x0 - e, y0), I(x0 - e, y1 + 2*e), X, back, 0.14, 0.04, OAK)
        lath(a, I(x1 + e, y0), I(x1 + e, y1 + 2*e), X, back, 0.14, 0.04, OAK)
        lath(a, I(x0 - 2*e, y1 + e), I(x1 + 2*e, y1 + e), Y, back, 0.14, 0.045, OAK)
        if y0 > 0.5:
            bar(a, I(x0 - 0.16, y0 - 0.025), I(x1 + 0.16, y0 - 0.025), Y, back, 0.05, 0.10, OAK)


def ferryinn(a, lod):
    near, far = lod == 0, lod == 2
    hx, hz, eave, ridge = 7.0, 4.2, 6.0, 9.1
    shell(a, lambda u, y, v: (u, y, v), hx, hz, eave, ridge, lod, front=far)
    if not far:
        inn_front(a, lod)
    F = faces(hx, hz)
    # chimney stacks: both gables and a cluster of pots mid-ridge
    chimney(a, -7.0, -6.2, -0.35, 0.35, 8.5, 9.80, lod, 2)
    chimney(a, 6.2, 7.0, -0.35, 0.35, 8.5, 9.80, lod, 2)
    chimney(a, 0.9, 2.3, -0.35, 0.35, 8.5, 9.75, lod, 4)
    # two-storey corner bay at the front left, 0.38 proud (window frames reach z 4.63), under the eaves with a flat lead top
    bx0, bx1, bz = -6.9, -4.7, hz + 0.38
    box(a, bx0, bx1, -1.2 if far else 0.35, 5.70, hz, bz, WALL, skip='yzY')
    out(a, [(bx0, 5.70, hz), (bx1, 5.70, hz), (bx1, 5.70, bz), (bx0, 5.70, bz)], ((bx0 + bx1)/2, 0.0, hz), *EDGE)
    if not far:
        box(a, bx0, bx1, -1.2, 0.35, hz, bz, STONE, skip='yzY')
    B = (lambda u, y, k=0.0: (u, y, bz + k), Z)
    # the blank dark teal fascia over the covered entry: front face exactly z 4.57
    box(a, -2.5, 2.5, 2.80, 3.62, hz, 4.57, (0x14606A, 'paint'), skip='z')
    if far:
        out(a, [(-4.2, 3.95, hz + 0.02), (6.4, 3.95, hz + 0.02), (6.4, 5.35, hz + 0.02), (-4.2, 5.35, hz + 0.02)], (0.0, 4.6, 0.0), *GLASS)
        out(a, [(-6.6, 1.0, bz + 0.02), (-5.0, 1.0, bz + 0.02), (-5.0, 5.35, bz + 0.02), (-6.6, 5.35, bz + 0.02)], (0.0, 3.0, 0.0), *GLASS)
        out(a, [(2.9, 0.95, hz + 0.02), (6.5, 0.95, hz + 0.02), (6.5, 2.45, hz + 0.02), (2.9, 2.45, hz + 0.02)], (0.0, 1.7, 0.0), *GLASS)
        out(a, [(-0.55, 0.0, hz + 0.03), (0.55, 0.0, hz + 0.03), (0.55, 2.2, hz + 0.03), (-0.55, 2.2, hz + 0.03)], (0.0, 1.0, 0.0), *DOORK)
        return
    for y0, y1 in ((0.95, 2.45), (3.95, 5.35)):
        window(a, B, bx0 + 0.3, bx1 - 0.3, y0, y1, lod, sill=False)                              # no sill: it would pass z 4.65
    # upper floor: four wide banks of windows; ground floor: the public bar front
    for x0 in (-4.2, -1.5, 1.2, 3.9):
        window(a, F['front'], x0, x0 + 2.0, 3.95, 5.35, lod)
    if not near:                                                                               # at LOD 0 these three are real openings (inn_front)
        for x0, x1 in BAR_WINDOWS:
            window(a, F['front'], x0, x1, 0.95, 2.45, lod)
    for x0 in (-2.2, 1.2):
        window(a, F['front'], x0, x0 + 1.0, 1.0, 2.25, lod, sill=False)                          # solid lights beside the entry, under the canopy
    if near:
        box(a, -2.6, 2.6, 3.62, 3.70, hz, hz + 0.42, EDGE, skip='z')                             # lead flashing over the fascia
        box(a, -2.5, 2.5, 2.74, 2.80, hz, hz + 0.34, SOFFIT, skip='zY')
        for s in (-1, 1):
            a.beam((s*2.36, 2.44, hz + 0.02), (s*2.36, 2.76, hz + 0.30), 0.05, 'trim', 'paint', depth=0.05)   # canopy hung on raking brackets
            a.box((s*3.0, 2.55, hz + 0.10), (0.20, 0.30, 0.20), 0x1D232B, 'metal')               # lanterns either side of the fascia
            a.box((s*3.0, 2.52, hz + 0.10), (0.13, 0.18, 0.21), 0xF4C46A, 'lit')
        bar(a, (-hx, 3.08, hz), (-2.55, 3.08, hz), Y, Z, 0.16, 0.06, STONE)                       # string course either side of the fascia
        bar(a, (2.55, 3.08, hz), (hx, 3.08, hz), Y, Z, 0.16, 0.06, STONE)
        bar(a, (-7.25, ridge + 0.12, 0.0), (7.25, ridge + 0.12, 0.0), Z, Y, 0.26, 0.05, EDGE)
        box(a, -7.1, 7.1, 5.76, 5.85, hz + 0.27, hz + 0.37, IRON)                               # gutters and two drainpipes
        box(a, -7.1, 7.1, 5.76, 5.85, -hz - 0.37, -hz - 0.27, IRON)
        for k in range(11):                                                                    # long and short quoins at the front right corner
            w = 0.50 if k % 2 == 0 else 0.30
            box(a, hx - w, hx, 0.37 + 0.50*k, 0.85 + 0.50*k, hz, hz + 0.025, STONE, skip='z')
    downpipe(a, 6.72, hz + 0.07, 0.0, 5.8, near)
    downpipe(a, -4.58, hz + 0.07, 0.0, 5.8, near)
    # the little attic light in the front slope
    pitch = (ridge - eave) / hz
    zl0, zl1 = 2.6, 1.9
    yl = lambda z: eave + (hz - z)*pitch + 0.14
    out(a, [(3.2, yl(zl0), zl0), (4.0, yl(zl0), zl0), (4.0, yl(zl1), zl1), (3.2, yl(zl1), zl1)], (3.6, 0.0, 0.0), *GLASS)
    # back: two rows of windows and the kitchen door; gable lights
    for x0 in (-5.6, -2.4, 0.8, 4.0):
        window(a, F['back'], x0, x0 + 1.4, 3.95, 5.25, lod, sill=False, mull=False)
    for x0 in (-5.6, -2.4, 4.0):
        window(a, F['back'], x0, x0 + 1.4, 1.0, 2.3, lod, sill=False, mull=False)
    door(a, F['back'], 1.1, 2.1, 0.12, 2.15, lod, light=False)
    for side in ('left', 'right'):
        window(a, F[side], -0.5, 0.5, 6.7, 7.7, lod, sill=False, mull=False)
        window(a, F[side], -2.6, -1.4, 3.95, 5.25, lod, sill=False, mull=False)
        window(a, F[side], 1.2, 2.4, 1.0, 2.3, lod, sill=False, mull=False)


# ----------------------------------------------------------------------------
# netloft
# ----------------------------------------------------------------------------
def netloft(a, lod):
    near, far = lod == 0, lod == 2
    hx, hz, eave, ridge = 3.8, 3.4, 3.2, 6.0
    M = lambda u, y, v: (v, y, u)                                                              # ridge runs along Z: the gable faces the water
    shell(a, M, hz, hx, eave, ridge, lod, foot=0.9, roof=TIN, ov=0.28, og=0.28, t=0.08, edge=OXIDE,
          strips=(12, 16) if near else None, rstrips=14 if near else None, wall=TIMBER, tones=(TIMBER, TIMBER_D))
    F = faces(hx, hz)
    P, n = F['front']
    # pair of big red double doors, the loft opening above them, and the pulley hood high in the gable
    if far:
        out(a, [P(-1.5, 0.0, 0.04), P(1.5, 0.0, 0.04), P(1.5, 2.9, 0.04), P(-1.5, 2.9, 0.04)], (0.0, 1.5, 0.0), *DOORK)
        out(a, [P(-0.5, 3.55, 0.03), P(0.5, 3.55, 0.03), P(0.5, 4.45, 0.03), P(-0.5, 4.45, 0.03)], (0.0, 4.0, 0.0), 0x1A1410, 'matte')
        box(a, -0.45, 0.45, 4.85, 5.45, hz, hz + 0.43, OXIDE, skip='z')
        return
    for s in (-1, 1):
        x0, x1 = sorted((s*0.01, s*1.5))
        box(a, x0, x1, 0.02, 2.9, hz, hz + 0.05, DOORK, skip='z')
        if near:
            G = lambda x, y, s=s: (s*x, y, hz + 0.05)
            frame(a, [G(0.08, 0.10), G(1.43, 0.10), G(1.43, 2.82), G(0.08, 2.82)], Z, 0.13, 0.03, DOORK)
            bar(a, G(0.20, 0.25), G(1.32, 1.42), cross(Z, sub(G(1.32, 1.42), G(0.20, 0.25))), Z, 0.11, 0.025, DOORK)
            bar(a, G(0.20, 1.55), G(1.32, 2.70), cross(Z, sub(G(1.32, 2.70), G(0.20, 1.55))), Z, 0.11, 0.025, DOORK)
            bar(a, G(0.15, 1.48), G(1.36, 1.48), Y, Z, 0.11, 0.03, DOORK)
            for y in (0.5, 2.4):
                hx0, hx1 = sorted((s*1.56, s*0.85))
                box(a, hx0, hx1, y - 0.04, y + 0.04, hz + 0.05, hz + 0.09, IRON, skip='z')         # strap hinges from the jambs
    out(a, [P(-0.5, 3.55, 0.03), P(0.5, 3.55, 0.03), P(0.5, 4.45, 0.03), P(-0.5, 4.45, 0.03)], (0.0, 4.0, 0.0), 0x1A1410, 'matte')
    box(a, -0.45, 0.45, 5.39, 5.45, hz, hz + 0.43, OXIDE, skip='z')                                # hood over the hoist
    for s in (-1, 1):
        x0, x1 = sorted((s*0.45, s*0.39))
        box(a, x0, x1, 4.85, 5.39, hz, hz + 0.43, TIMBER_D, skip='zY')
    if near:
        frame(a, [P(-0.5, 3.55), P(0.5, 3.55), P(0.5, 4.45), P(-0.5, 4.45)], Z, 0.10, 0.06, OXIDE)
        box(a, 0.52, 1.02, 3.57, 4.43, hz + 0.02, hz + 0.06, DOORK, skip='z')                     # loft hatch folded back
        frame(a, [P(-1.55, 0.0), P(1.55, 0.0), P(1.55, 2.95), P(-1.55, 2.95)], Z, 0.12, 0.07, OXIDE)
        a.beam((0.0, 5.25, hz), (0.0, 5.25, hz + 0.40), 0.10, 0x7A6A58, 'matte', depth=0.12)       # hoist beam
        a.tube((-0.07, 5.10, hz + 0.30), (0.07, 5.10, hz + 0.30), 0.10, 0x1D232B, 'metal', sides=8)   # pulley
        a.tube((0.0, 5.02, hz + 0.33), (0.0, 3.15, hz + 0.33), 0.014, 0xC9B48A, 'matte', sides=4, cap=False)   # aged rope
        a.tube((0.0, 3.15, hz + 0.33), (0.0, 3.02, hz + 0.33), 0.035, 0x1D232B, 'metal', sides=5, top=0.01)
        bar(a, (0.0, ridge + 0.08, -hz - 0.28), (0.0, ridge + 0.08, hz + 0.28), X, Y, 0.30, 0.04, OXIDE)   # red oxide ridge capping
    # a small light in each side wall and a plain plank door at the back
    window(a, F['left'], -0.6, 0.6, 1.55, 2.45, lod, sill=False)
    window(a, F['right'], 0.4, 1.6, 1.55, 2.45, lod, sill=False)
    door(a, F['back'], -0.5, 0.5, 0.12, 2.15, lod, key=TIMBER_D, light=False)


def create(a):
    for name, build in (('firthhome', firthhome), ('ferryinn', ferryinn), ('netloft', netloft)):
        for lod in (0, 1, 2):
            a.asset(name, lod)
            a.part('body', (0.0, 0.0, 0.0))
            build(a, lod)
