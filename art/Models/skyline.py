"""Bottom to Top · group 10 · skyline: turbine, mast, receiver, dockcrane, stack, cooling, grain.

Game axes: +X right, +Y up, +Z front. Ground at y=0, bases buried to y=-1.6.
One static 'body' each, plus the turbine's 'rotor' (pivot (0, 53, 4), spins about Z).
The renderer draws both sides, so lattice bracing, ladders and rails are single flat bars.
"""
from math import cos, sin, sqrt, pi, tau

INK, IRON, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x15191E, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
IVORY, CREAM, WHITE, RED, SCARLET, AMBER, YELLOW = 0xEFE9D8, 0xF4EFE2, 0xF7F5EE, 0xD8422A, 0xC8281E, 0xF4A12C, 0xF2B21C
RUST, BRICK, SOOTBRICK, ENGBLUE, BLUEGREY, GLASS = 0x984F3A, 0xA5523C, 0x4A2E28, 0x3A4656, 0x5B7482, 0x234457
STONE, WALL, SHADE, TRIM, ACC = ('stone', 'stone'), ('wall', 'matte'), ('door', 'matte'), ('trim', 'paint'), ('accent', 'paint')


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cross(u, v):
    return (u[1]*v[2] - u[2]*v[1], u[2]*v[0] - u[0]*v[2], u[0]*v[1] - u[1]*v[0])


def unit(v):
    l = sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2]) or 1.0
    return (v[0]/l, v[1]/l, v[2]/l)


def mix(p, q, t):
    return tuple(p[i] + (q[i] - p[i]) * t for i in range(3))


def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def lathe(a, levels, cols, top=None, bottom=None):
    """Stack of plan outlines, (y, [(x, z)...]) bottom up, each with its +X side heading to +Z first."""
    n = len(levels[0][1])
    verts, groups = [], {}
    for y, plan in levels:
        verts += [(x, y, z) for x, z in plan]
    for l in range(len(levels) - 1):
        if cols[l]:
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(cols[l], []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    for key, l, up in ((top, len(levels) - 1, True), (bottom, 0, False)):
        if key:
            y, plan = levels[l]
            c = len(verts)
            verts.append((sum(p[0] for p in plan) / n, y, sum(p[1] for p in plan) / n))
            for i in range(n):
                j = (i + 1) % n
                groups.setdefault(key, []).append((c, l*n + j, l*n + i) if up else (c, l*n + i, l*n + j))
    send(a, verts, groups)


def circ(cx, cz, r, n):
    return [(cx + r*cos(tau*(k + 0.5)/n), cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


def sq4(cx, cz, hx, hz):
    return [(cx + hx, cz - hz), (cx + hx, cz + hz), (cx - hx, cz + hz), (cx - hx, cz - hz)]


def block(a, x0, x1, y0, y1, z0, z1, c, m='matte', skip=''):
    """Box by extents; skip any of f b l r t u (front +Z, back, left, right, top, under)."""
    F = {'f': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], 'b': [(x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0)],
         'l': [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 'r': [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)],
         't': [(x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0)], 'u': [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]}
    for k, pts in F.items():
        if k not in skip:
            a.face(pts, c, m)


def strip(a, p, q, w, n, c, m='matte'):
    """Flat bar from p to q, w wide, lying in the plane whose normal is n. Two triangles, seen from both sides."""
    s = unit(cross(sub(q, p), n))
    h = w / 2
    a.face([add(p, s, -h), add(q, s, -h), add(q, s, h), add(p, s, h)], c, m)


def bar(a, p, q, w, c, m, solid):
    """Lattice member: a square beam close up, a flat bar otherwise."""
    if solid:
        a.beam(p, q, w, c, m)
    else:
        mid = mix(p, q, 0.5)
        strip(a, p, q, w, unit((mid[0], 0.0, mid[2])) if abs(mid[0]) + abs(mid[2]) > 0.01 else (0, 0, 1), c, m)


def ladder(a, p, q, w, n, rungs, c=IRON):
    """Two stiles and rungs between p and q, flat in the plane with normal n."""
    s = unit(cross(sub(q, p), n))
    for k in (-1, 1):
        strip(a, add(p, s, k*w/2), add(q, s, k*w/2), 0.06, n, c, 'metal')
    for i in range(rungs):
        m = mix(p, q, (i + 0.5) / rungs)
        up = unit(sub(q, p))
        a.face([add(add(m, s, -w/2), up, -0.025), add(add(m, s, w/2), up, -0.025), add(add(m, s, w/2), up, 0.025),
                add(add(m, s, -w/2), up, 0.025)], c, 'metal')


# ----------------------------------------------------------------------------
# turbine · 53 m to the hub, 5 m square footprint, rotor radius 22 m
# ----------------------------------------------------------------------------
HUB = (0.0, 53.0, 4.0)


def loftz(a, rings, col, mat, square=False):
    """Skin of cut-corner rectangles (z, cy, hx, hy, c) strung along Z, with end caps."""
    verts = []
    for z, cy, hx, hy, c in rings:
        if square:
            verts += [(hx, cy - hy, z), (hx, cy + hy, z), (-hx, cy + hy, z), (-hx, cy - hy, z)]
        else:
            verts += [(hx - c, cy - hy, z), (hx, cy - hy + c, z), (hx, cy + hy - c, z), (hx - c, cy + hy, z),
                      (-hx + c, cy + hy, z), (-hx, cy + hy - c, z), (-hx, cy - hy + c, z), (-hx + c, cy - hy, z)]
    n = 4 if square else 8
    faces = []
    for i in range(len(rings) - 1):
        for j in range(n):
            k = (j + 1) % n
            faces.append((i*n + j, i*n + k, (i+1)*n + k, (i+1)*n + j))
    last = (len(rings) - 1) * n
    for j in range(1, n - 1):
        faces.append((0, j + 1, j))
        faces.append((last, last + j, last + j + 1))
    a.mesh(verts, faces, col, mat)


def blade(a, k, lod):
    """One scimitar blade in the rotor plane: broad shoulder, fine tip, swept back towards the trailing edge."""
    t = pi / 2 + tau * k / 3
    er, et = (cos(t), sin(t), 0.0), (-sin(t), cos(t), 0.0)
    C = (HUB[0], HUB[1], HUB[2] + 0.3)
    # every root starts at radius 0.65, well inside the 1.35 hub drum
    if lod == 0:
        S = [(0.65, 0.9, 0.36), (2.2, 1.3, 0.36), (4.5, 2.3, 0.30), (11.0, 1.5, 0.18), (18.5, 0.85, 0.10), (22.0, 0.20, 0.03)]
    elif lod == 1:
        S = [(0.65, 0.9, 0.34), (4.5, 2.3, 0.30), (18.5, 0.85, 0.10), (22.0, 0.20, 0.03)]
    else:
        S = [(0.65, 1.0, 0.0), (4.5, 2.2, 0.0), (22.0, 0.25, 0.0)]
    def P(s, tan, z):
        return (C[0] + er[0]*s + et[0]*tan, C[1] + er[1]*s + et[1]*tan, C[2] + z)
    rows = []
    for s, c, th in S:
        o = -1.6 * (s / 22.0) ** 2
        if lod == 0:
            rows.append([P(s, o + 0.3*c, 0), P(s, o - 0.1*c, th), P(s, o - 0.7*c, 0), P(s, o - 0.1*c, -th)])
        elif lod == 1:
            rows.append([P(s, o + 0.3*c, 0), P(s, o - 0.1*c, th), P(s, o - 0.7*c, 0)])
        else:
            rows.append([P(s, o + 0.3*c, 0), P(s, o - 0.7*c, 0)])
    m = len(rows[0])
    for i in range(len(rows) - 1):
        key = (SCARLET, 'paint') if S[i][0] >= 18.0 else (IVORY, 'paint')
        if lod == 2:
            a.face([rows[i][0], rows[i + 1][0], rows[i + 1][1], rows[i][1]], *key)
            continue
        for j in range(m):
            l = (j + 1) % m
            a.face([rows[i][j], rows[i][l], rows[i + 1][l], rows[i + 1][j]], *key)
    if lod == 0:
        a.face(rows[-1], SCARLET, 'paint')


def turbine(a, lod):
    n = (12, 8, 5)[lod]
    C = lambda r: circ(0, 0, r, n)
    # sunken concrete collar, ivory mast with a slight taper, yaw ring
    lathe(a, [(-1.6, C(2.5)), (0.4, C(2.5)), (0.4, C(2.0))], [WALL, WALL])
    if lod < 2:
        lathe(a, [(0.4, C(1.9)), (26.0, C(1.5)), (50.6, C(1.15)), (50.6, C(1.35)), (52.2, C(1.35))],
              [(IVORY, 'paint'), (IVORY, 'paint'), (ZINC, 'metal'), (ZINC, 'metal')])     # yaw ring runs up into the casing
    else:
        lathe(a, [(0.4, C(1.9)), (52.2, C(1.2))], [(IVORY, 'paint')])
    # shaped nacelle: tapered tail, full shoulder, snub nose behind the hub
    N = [(-5.6, 53.3, 0.9, 0.8, 0.25), (-4.6, 53.2, 1.5, 1.35, 0.4), (0.5, 53.1, 1.7, 1.6, 0.45), (2.8, 53.0, 1.5, 1.4, 0.4), (3.5, 53.0, 1.0, 1.0, 0.3)]
    if lod == 0:
        loftz(a, N, IVORY, 'paint')
    elif lod == 1:
        loftz(a, [N[0], N[2], N[4]], IVORY, 'paint', square=True)
    else:
        block(a, -1.6, 1.6, 51.5, 54.7, -5.4, 3.5, IVORY, 'paint')
    roof = (54.58, 54.30, 54.70)[lod]                                                          # casing top under the beacon
    a.box((0, roof + 0.10, -3.6), (0.3, 0.36, 0.3), RED, 'tail')                              # beacon, base sunk into the casing
    if lod < 2:
        # access door with steps
        zd = cos(pi / n)                                                                       # the front facet's inset
        a.face([(-0.45, 0.6, 1.9*zd + 0.03), (0.45, 0.6, 1.9*zd + 0.03), (0.45, 2.7, 1.86*zd + 0.03), (-0.45, 2.7, 1.86*zd + 0.03)], 'door', 'paint')
        block(a, -0.8, 0.8, 0.3, 0.6, 1.4, 2.3, *WALL, skip='u')                               # landing on the collar, run back into the mast
        block(a, -1.0, 1.0, -0.2, 0.2, 2.10, 2.85, *WALL, skip='u')                           # lower step, run back into the collar
    if lod == 0:
        # slim service hoist rail and cage up the right-hand side, nacelle vents, door frame, collar seam
        strip(a, (1.98, 1.0, 0), (1.22, 50.2, 0), 0.14, (0, 0, 1), ZINC, 'metal')
        a.box((2.25, 3.2, 0), (0.6, 2.0, 0.8), ZINC, 'metal')
        a.box((1.45, 50.9, 0), (0.5, 0.4, 0.6), ZINC, 'metal')
        for z in (-3.6, -2.8, -2.0):
            for sx in (-1, 1):
                a.face([(sx*1.72, 53.3, z), (sx*1.72, 53.3, z + 0.5), (sx*1.72, 53.9, z + 0.5), (sx*1.72, 53.9, z)], *SHADE)
        block(a, -0.4, 0.4, 54.45, 54.66, -4.0, -3.2, ZINC, 'metal', skip='u')                 # beacon plinth, set into the roof
        for x in (-0.52, 0.52):
            a.face([(x - 0.06, 0.6, 1.9*zd + 0.05), (x + 0.06, 0.6, 1.9*zd + 0.05), (x + 0.06, 2.8, 1.86*zd + 0.05), (x - 0.06, 2.8, 1.86*zd + 0.05)], ZINC, 'metal')
        lathe(a, [(13.0, C(1.72)), (13.25, C(1.72))], [(ZINC, 'metal')])
        lathe(a, [(38.0, C(1.36)), (38.25, C(1.36))], [(ZINC, 'metal')])
    # rotor: three blades and the spinner, one part, pivot on the hub
    a.part('rotor', HUB)
    hs = (8, 6, 5)[lod]
    a.tube((0, 53.0, 3.35), (0, 53.0, 4.68), 1.35, IVORY, 'paint', sides=hs)                  # solid hub drum the roots run into
    a.tube((0, 53.0, 4.68), (0, 53.0, 5.48), 1.35, IVORY, 'paint', sides=hs, top=0.0, cap=False)   # conical nose
    for k in range(3):
        blade(a, k, lod)
    a.part('body', (0, 0, 0))


# ----------------------------------------------------------------------------
# mast · radio relay lattice · 32 m to the beacon, 5 m footprint, three legs, red and cream bays
# ----------------------------------------------------------------------------
def mast(a, lod):
    ys = ([0, 4.5, 8.7, 12.6, 16.2, 19.5, 22.5, 25.2, 27.7, 30.0], [0, 7.0, 13.5, 19.5, 25.2, 30.0], [0, 10.0, 20.0, 30.0])[lod]
    ang = [pi/2 + tau*k/3 for k in range(3)]                                                 # one leg to the front
    def L(k, y):
        r = 2.6 - 2.15 * y / 30.0
        return (r*cos(ang[k % 3]), y, r*sin(ang[k % 3]))
    for i in range(len(ys) - 1):
        y0, y1 = ys[i], ys[i + 1]
        tone = (SCARLET, 'paint') if i % 2 == 0 else (CREAM, 'paint')
        w = 0.20 - 0.08 * y0 / 30.0
        for k in range(3):
            if lod < 2:
                a.beam(L(k, y0), L(k, y1), w, *tone)                                          # legs
            bar(a, L(k, y1), L(k + 1, y1), w * 0.6 if lod < 2 else 0.22, tone[0], tone[1], lod == 0)   # ring
            bar(a, L(k + (i % 2), y0), L(k + 1 - (i % 2), y1), w * 0.5 if lod < 2 else 0.20, tone[0], tone[1], lod == 0)   # cross-brace
    for k in range(3):
        if lod == 2:
            a.beam(L(k, -1.6), L(k, 30.0), 0.24, CREAM, 'paint')                              # far level: one beam a leg
            continue
        p = L(k, 0)                                                                           # wide splayed concrete footings
        lathe(a, [(-1.6, sq4(p[0]*1.08, p[2]*1.08, 0.75, 0.75)), (0.5, sq4(p[0], p[2], 0.32, 0.32))], [STONE], top=STONE)
    a.beam((0, 30.0, 0), (0, 31.7, 0), 0.10, CREAM, 'paint')
    a.box((0, 31.85, 0), (0.3, 0.3, 0.3), RED, 'tail')                                        # beacon at 32 m
    # white microwave drums near the top, facing out from the legs
    for k, y in ((0, 28.6), (1, 27.2), (2, 28.9)) if lod < 2 else ((0, 28.6),):
        p = L(k, y)
        d = unit((p[0], 0.0, p[2]))
        a.tube(add(p, d, 0.25), add(p, d, 0.85), 0.62, WHITE, 'paint', sides=(8, 6, 5)[lod])
    if lod == 2:
        return
    # work platform under the drums with a rail
    yp = 25.2
    P = [add(L(k, yp), unit((L(k, yp)[0], 0, L(k, yp)[2])), 0.75) for k in range(3)]
    a.face(P, ZINC, 'metal')
    for k in range(3):
        strip(a, add(P[k], (0, 1, 0), 1.0), add(P[(k + 1) % 3], (0, 1, 0), 1.0), 0.07, (0, 1, 0), IRON, 'metal')
        strip(a, P[k], add(P[k], (0, 1, 0), 1.0), 0.07, unit((P[k][0], 0, P[k][2])), IRON, 'metal')
    if lod == 1:
        return
    a.tube(add(L(1, 29.4), (0, 0, 0)), add(L(1, 29.4), unit((L(1, 29.4)[0], 0, L(1, 29.4)[2])), 0.6), 0.35, WHITE, 'paint', sides=8)
    ladder(a, add(L(0, 0.6), (0, 0, 0.14)), add(L(0, 25.2), (0, 0, 0.14)), 0.45, (0, 0, 1), 24)
    for x in (-0.25, 0.25):
        a.beam((x, 30.0, 0), (x * 1.6, 31.2, 0), 0.03, IRON, 'metal')                         # whip aerials
    a.box((0.5, 0.9, 1.6), (0.7, 1.4, 0.5), ZINC, 'metal')                                    # equipment cabinet by the front leg


# ----------------------------------------------------------------------------
# receiver · ground station dish · 8 m dish on a blue-grey yoke, facing +Z and tilted up 35 degrees, about 15 m overall
# ----------------------------------------------------------------------------
def receiver(a, lod):
    el = 35 * pi / 180
    A, EX, EY = (0.0, sin(el), cos(el)), (1.0, 0.0, 0.0), (0.0, cos(el), -sin(el))
    V = (0.0, 10.64, 0.79)                                                                    # dish vertex
    YOKE = (BLUEGREY, 'paint')
    def pt(r, phi, off=0.0):
        h = 1.15 * (r / 4.0) ** 2 + off
        return (V[0] + EX[0]*r*cos(phi), V[1] + A[1]*h + EY[1]*r*sin(phi), V[2] + A[2]*h + EY[2]*r*sin(phi))
    n = (24, 12, 8)[lod]
    rs = ((0.6, 1.6, 2.6, 3.4, 4.0), (0.6, 2.4, 4.0), (0.6, 4.0))[lod]
    verts = [pt(r, tau*i/n) for r in rs for i in range(n)]
    faces = [(j*n + i, j*n + (i + 1) % n, (j + 1)*n + (i + 1) % n, (j + 1)*n + i) for j in range(len(rs) - 1) for i in range(n)]
    a.mesh(verts, faces, CREAM, 'paint')                                                      # concave reflector
    a.mesh([pt(0.6, tau*i/n) for i in range(n)] + [pt(0, 0)], [(i, (i + 1) % n, n) for i in range(n)], ZINC, 'metal')
    # small red feed held in front on three struts
    feed = add(V, A, 3.3)
    a.box(feed, (0.5, 0.5, 0.5), RED, 'paint')
    if lod < 2:
        for k in range(3):
            bar(a, pt(3.8, pi/2 + tau*k/3), feed, 0.10, ZINC, 'metal', lod == 0)
    # pad, pedestal, turntable, yoke arms to the trunnions
    block(a, -3.2, 3.2, -1.6, 0.3, -3.2, 3.2, *STONE, skip='u')
    m = (8, 6, 5)[lod]
    if lod < 2:
        lathe(a, [(0.3, circ(0, 0, 1.6, m)), (4.6, circ(0, 0, 1.2, m)), (4.6, circ(0, 0, 2.3, m)), (5.2, circ(0, 0, 2.3, m))],
              [WALL, YOKE, YOKE], top=YOKE)
    else:
        lathe(a, [(0.3, circ(0, 0, 1.6, m)), (5.2, circ(0, 0, 1.3, m))], [WALL])
    for sx in (-1, 1):
        a.beam((sx*1.0, 5.2, 0.0), (sx*2.9, 10.1, 0.3), 0.55, *YOKE)
    if lod == 2:
        return
    # open frame behind the dish: radial stiffeners, hub, elevation arc
    ribs = 12 if lod == 0 else 6
    for k in range(ribs):
        phi = tau * k / ribs
        a.face([pt(0.7, phi, -0.06), pt(4.0, phi, -0.06), pt(3.1, phi, -0.85), pt(0.7, phi, -1.25)], *YOKE)
    a.tube(add(V, A, -1.3), add(V, A, -0.05), 0.8, BLUEGREY, 'paint', sides=m)
    a.face([add(V, A, -1.2), add(add(V, A, -2.6), EY, -1.0), add(add(V, A, -1.6), EY, -2.6)], *SHADE)
    a.beam((-2.4, 5.5, 0), (2.4, 5.5, 0), 0.5, *YOKE)
    if lod == 1:
        return
    for k in range(24):                                                                       # rim stiffening ring behind the edge
        p0, p1 = tau * k / 24, tau * (k + 1) / 24
        a.face([pt(4.0, p0, -0.06), pt(4.0, p1, -0.06), pt(3.85, p1, -0.32), pt(3.85, p0, -0.32)], *YOKE)
    for k in range(12):                                                                       # mid ring tying the stiffeners
        p0, p1 = tau * k / 12, tau * (k + 1) / 12
        strip(a, pt(2.4, p0, -0.75), pt(2.4, p1, -0.75), 0.12, A, BLUEGREY, 'paint')
    for sx in (-1, 1):
        a.box((sx*2.9, 10.1, 0.3), (0.7, 0.8, 0.8), BLUEGREY, 'paint')                        # trunnion housings
    ladder(a, (1.62, 0.4, 0), (1.25, 4.5, 0), 0.45, (1, 0, 0), 9)
    a.face([(-0.45, 0.35, 1.52), (0.45, 0.35, 1.52), (0.45, 2.3, 1.42), (-0.45, 2.3, 1.42)], 'door', 'paint')
    block(a, -2.9, -1.5, 0.3, 2.3, -2.9, -1.3, *WALL, skip='u')                               # equipment hut on the pad
    a.face([(-2.6, 1.2, -1.28), (-1.8, 1.2, -1.28), (-1.8, 1.9, -1.28), (-2.6, 1.9, -1.28)], GLASS, 'window')
    a.box((0, 5.45, 2.0), (0.25, 0.25, 0.25), RED, 'tail')                                    # low red marker lamp


# ----------------------------------------------------------------------------
# dockcrane · yellow shore crane · 48 m tall, 5 m square lattice mast, jib to x=32 at y=40
# ----------------------------------------------------------------------------
CRANE = (YELLOW, 'paint')


def dockcrane(a, lod):
    ys = ([0.8, 5.6, 10.4, 15.2, 20.0, 24.8, 29.6, 34.4, 39.2], [0.8, 10.4, 20.0, 29.6, 39.2], [0.8, 13.6, 26.4, 39.2])[lod]
    H = 2.2
    corners = [(H, -H), (H, H), (-H, H), (-H, -H)]
    block(a, -2.9, 2.9, -1.6, 0.8, -2.9, 2.9, *STONE, skip='u')                               # foundation
    if lod == 2:
        # far level: flat legs and one brace a face, single chords, the same outline
        for (x, z) in corners:
            strip(a, (x, 0.8, z), (x, 39.2, z), 0.45, unit((x, 0, z)), *CRANE)
        for i in range(len(ys) - 1):
            for k in range(4):
                p, q = corners[k], corners[(k + 1) % 4]
                p, q = (p, q) if i % 2 == 0 else (q, p)
                strip(a, (p[0], ys[i], p[1]), (q[0], ys[i + 1], q[1]), 0.3, unit((p[0] + q[0], 0, p[1] + q[1])), *CRANE)
        block(a, -2.8, 2.8, 39.2, 40.0, -2.8, 2.8, DARK, skip='u')
        a.beam((2.5, 40.2, 0), (32.0, 40.2, 0), 0.5, *CRANE)
        strip(a, (1.0, 42.4, 0), (30.2, 42.4, 0), 0.3, (0, 0, 1), *CRANE)
        strip(a, (30.2, 42.4, 0), (32.0, 40.3, 0), 0.3, (0, 0, 1), *CRANE)
        a.beam((-2.5, 40.2, 0), (-13.0, 40.2, 0), 0.5, *CRANE)
        block(a, -12.6, -8.2, 37.6, 40.0, -1.25, 1.25, *WALL, skip='t')
        for sx in (-1, 1):
            strip(a, (sx * 1.5, 40.0, 0), (0, 47.6, 0), 0.3, (0, 0, 1), *CRANE)
        a.box((0, 47.82, 0), (0.36, 0.36, 0.36), RED, 'tail')
        for q in ((14.0, 42.5, 0.0), (27.0, 42.5, 0.0), (-12.4, 40.3, 0.0)):
            strip(a, (0, 47.6, 0), q, 0.14, (0, 0, 1), IRON, 'metal')
        block(a, 30.4, 32.2, 39.9, 40.5, -0.4, 0.4, RED, 'paint')
        block(a, 2.9, 4.9, 37.0, 39.2, 1.0, 2.9, *CRANE, skip='t')
        strip(a, (21.0, 39.9, 0), (21.0, 19.7, 0), 0.10, (0, 0, 1), IRON, 'metal')
        a.box((21.0, 19.0, 0), (0.8, 1.4, 0.4), YELLOW, 'paint')
        return
    for (x, z) in corners:
        a.beam((x, 0.8, z), (x, 39.2, z), 0.34, *CRANE)                                       # mast legs
    for i in range(len(ys) - 1):
        y0, y1 = ys[i], ys[i + 1]
        for k in range(4):
            p, q = corners[k], corners[(k + 1) % 4]
            nrm = unit((p[0] + q[0], 0, p[1] + q[1]))
            strip(a, (p[0], y1, p[1]), (q[0], y1, q[1]), 0.22, nrm, *CRANE)
            if i % 2 == 0:
                strip(a, (p[0], y0, p[1]), (q[0], y1, q[1]), 0.18, nrm, *CRANE)
            else:
                strip(a, (q[0], y0, q[1]), (p[0], y1, p[1]), 0.18, nrm, *CRANE)
    # slewing deck, jib chords, counter-jib, counterweight, tower head
    block(a, -2.8, 2.8, 39.2, 40.0, -2.8, 2.8, DARK)
    for z in (-0.9, 0.9):
        a.beam((2.5, 40.2, z), (32.0, 40.2, z), 0.26, *CRANE)
        a.beam((-2.5, 40.2, z), (-13.0, 40.2, z), 0.26, *CRANE)
    a.beam((1.0, 42.4, 0), (30.2, 42.4, 0), 0.24, *CRANE)
    a.beam((30.2, 42.4, 0), (32.0, 40.3, 0), 0.24, *CRANE)
    block(a, -12.6, -8.2, 37.6, 40.0, -1.25, 1.25, *WALL)                                     # counterweight near x=-10
    apex = (0.0, 47.6, 0.0)
    for (x, z) in (corners if lod == 0 else corners[::2]):
        a.beam((x * 0.7, 40.0, z * 0.7), apex, 0.24, *CRANE)
    a.box((0, 47.82, 0), (0.36, 0.36, 0.36), RED, 'tail')                                     # beacon at 48 m
    for q in ((14.0, 42.5, 0.0), (27.0, 42.5, 0.0), (-12.4, 40.3, 0.0)):                      # stays
        bar(a, apex, q, 0.10, IRON, 'metal', lod == 0)
    # red and white end markings, cabin, trolley, cable, hook
    block(a, 30.4, 32.2, 39.95, 40.45, -1.1, 1.1, RED, 'paint')
    block(a, -13.3, -12.7, 39.6, 40.5, -1.3, 1.3, RED, 'paint')
    block(a, 2.9, 4.9, 37.0, 39.2, 1.0, 2.9, *CRANE)                                          # cabin under the jib root
    a.face([(4.92, 37.9, 2.92), (4.92, 37.9, 0.98), (4.4, 39.1, 0.98), (4.4, 39.1, 2.92)], GLASS, 'window')
    block(a, 20.3, 21.7, 39.6, 40.05, -0.8, 0.8, DARK)
    bar(a, (21.0, 39.6, 0), (21.0, 19.7, 0), 0.06, IRON, 'metal', lod == 0)
    a.box((21.0, 19.3, 0), (0.8, 0.8, 0.4), YELLOW, 'paint')
    a.beam((21.0, 18.9, 0), (21.0, 18.0, 0), 0.12, IRON, 'metal')
    if lod == 2:
        return
    a.beam((21.0, 18.05, 0), (21.38, 17.56, 0), 0.12, IRON, 'metal')                          # the hook: lowest point about 17.5
    a.beam((21.38, 17.56, 0), (21.72, 17.98, 0), 0.10, IRON, 'metal')
    block(a, 28.8, 30.4, 39.95, 40.45, -1.1, 1.1, WHITE, 'paint')
    a.face([(2.88, 37.7, 2.92), (4.9, 37.7, 2.92), (4.9, 38.9, 2.92), (2.88, 38.9, 2.92)], GLASS, 'window')
    xs = [2.5 + 2.95 * i for i in range(11)]
    step = 1 if lod == 0 else 2
    for i in range(0, 10, step):                                                              # jib lacing on both faces
        x0, x1 = xs[i], xs[min(i + step, 10)]
        xm = (x0 + x1) / 2
        for z in (-0.9, 0.9):
            nrm = unit((0, 0.4, z))
            strip(a, (x0, 40.2, z), (xm, 42.4, 0), 0.14, nrm, *CRANE)
            strip(a, (xm, 42.4, 0), (x1, 40.2, z), 0.14, nrm, *CRANE)
    if lod == 1:
        return
    for i in range(0, 10, 2):                                                                 # jib bottom lacing
        strip(a, (xs[i], 40.2, -0.9), (xs[i + 1], 40.2, 0.9), 0.14, (0, 1, 0), *CRANE)
        strip(a, (xs[i + 1], 40.2, 0.9), (xs[i + 2], 40.2, -0.9), 0.14, (0, 1, 0), *CRANE)
    a.face([(-2.5, 40.34, -0.9), (-13.0, 40.34, -0.9), (-13.0, 40.34, 0.9), (-2.5, 40.34, 0.9)], ZINC, 'metal')   # counter-jib deck
    block(a, -7.6, -4.0, 40.36, 42.2, -1.0, 1.0, ZINC, 'metal', skip='u')                     # machinery house
    a.face([(-7.62, 40.9, -0.6), (-7.62, 40.9, 0.6), (-7.62, 41.7, 0.6), (-7.62, 41.7, -0.6)], *SHADE)
    block(a, -12.2, -8.6, 37.2, 37.6, -1.1, 1.1, RUST, skip='t')                              # rusted lower slab
    a.box((21.0, 19.3, 0.22), (0.5, 0.18, 0.02), RED, 'paint')                                # stripe on the hook block
    a.box((21.0, 19.3, -0.22), (0.5, 0.18, 0.02), RED, 'paint')
    ladder(a, (0, 1.0, 2.2), (0, 39.0, 2.2), 0.5, (0, 0, 1), 38)
    a.face([(3.2, 37.02, 1.2), (4.7, 37.02, 1.2), (4.7, 37.02, 2.7), (3.2, 37.02, 2.7)], GLASS, 'window')   # floor light in the cabin
    for sx in (-1, 1):
        strip(a, (-13.0, 41.3, sx*0.9), (-2.6, 41.3, sx*0.9), 0.06, (0, 0, 1), IRON, 'metal')  # counter-jib handrails
        for x in (-13.0, -9.5, -8.0):
            strip(a, (x, 40.34, sx*0.9), (x, 41.3, sx*0.9), 0.06, (0, 0, 1), IRON, 'metal')


# ----------------------------------------------------------------------------
# stack · fluted brick chimney · 36 m high, 6 m across the blue-brick base, open sooty lip
# ----------------------------------------------------------------------------
def stack(a, lod):
    n = (16, 10, 6)[lod]
    def F(r):                                                                                 # fluted plan close up, round otherwise
        if lod > 0:
            return circ(0, 0, r, n)
        return [((r - (0.14 if k % 2 else 0.0)) * cos(tau*(k + 0.5)/n), (r - (0.14 if k % 2 else 0.0)) * sin(tau*(k + 0.5)/n)) for k in range(n)]
    def rad(y):
        return 2.65 - 1.10 * (y - 2.4) / 31.2
    RB, SB, EB = (BRICK, 'stone'), (SOOTBRICK, 'stone'), (ENGBLUE, 'stone')
    m = 8 if lod == 0 else 6
    lathe(a, [(-1.6, circ(0, 0, 3.0, m)), (2.4, circ(0, 0, 3.0, m)), (2.4, circ(0, 0, 2.6, m))], [EB, ('trim', 'stone')])
    if lod == 2:
        lathe(a, [(2.4, F(2.65)), (28.0, F(rad(28.0))), (34.4, F(1.60)), (36.0, F(1.90))], [RB, SB, SB], top=(INK, 'matte'))
        return
    lathe(a, [(2.4, F(2.65)), (12.0, F(rad(12.0))), (22.0, F(rad(22.0))), (28.5, F(rad(28.5))), (33.6, F(rad(33.6))),
              (34.4, F(1.88)), (36.0, F(1.88)), (36.0, F(1.48)), (33.0, F(1.38))],
          [RB, RB, RB, SB, SB, EB, SB, (INK, 'matte')], bottom=None)
    lathe(a, [(33.0, F(1.38))], [], top=(INK, 'matte'))                                       # the dark throat inside the open lip
    C = lambda r: circ(0, 0, r, n)
    for y in ((12.0, 22.0, 30.6) if lod == 0 else (12.0, 22.0)):                              # stone string courses
        lathe(a, [(y - 0.22, C(rad(y) + 0.13)), (y + 0.22, C(rad(y) + 0.13))], [('trim', 'stone')])
    if lod == 1:
        return
    for y in (7.0, 17.0, 26.4):                                                               # iron bands
        lathe(a, [(y - 0.07, C(rad(y) + 0.05)), (y + 0.07, C(rad(y) + 0.05))], [(IRON, 'metal')])
    for i in range(30):                                                                       # climbing rungs up the front
        y = 3.4 + i
        z = rad(y) + 0.12
        a.face([(-0.22, y, z), (0.22, y, z), (0.22, y + 0.05, z), (-0.22, y + 0.05, z)], IRON, 'metal')
    strip(a, (0.9, 2.4, rad(2.4) * 0.92), (0.55, 36.3, 1.75), 0.05, (0, 0, 1), IRON, 'metal') # lightning conductor
    a.face([(-0.5, 0.0, 3.0*cos(pi/8) + 0.03), (0.5, 0.0, 3.0*cos(pi/8) + 0.03), (0.5, 1.9, 3.0*cos(pi/8) + 0.03),
            (-0.5, 1.9, 3.0*cos(pi/8) + 0.03)], IRON, 'metal')                                # soot door in the base


# ----------------------------------------------------------------------------
# cooling · concrete cooling tower · 41 m across the base, 55 m high, open rim, raking foot struts
# ----------------------------------------------------------------------------
def cooling(a, lod):
    n = (24, 14, 8)[lod]
    C = lambda r: circ(0, 0, r, n)
    prof = ((6.2, 19.5), (16.0, 16.5), (28.0, 13.9), (38.0, 12.8), (46.0, 13.3), (55.0, 14.6))
    if lod == 1:
        prof = (prof[0], prof[2], prof[3], prof[5])
    if lod == 2:
        prof = (prof[0], prof[3], prof[5])
    lv = [(y, C(r)) for y, r in prof]
    lathe(a, lv + [(55.0, C(14.0))], [WALL] * (len(lv) - 1) + [SHADE])                         # shell and its thick rim
    lathe(a, [(-1.6, C(20.5)), (0.5, C(20.5)), (0.5, C(18.6))], [STONE, STONE], top=SHADE)    # pond wall and dark basin
    pairs = (22, 14, 8)[lod]
    for j in range(pairs):                                                                    # raking struts in V pairs
        t = tau * (j + 0.5) / pairs
        foot = (20.0 * cos(t), 0.4, 20.0 * sin(t))
        for s in (-1, 1):
            u = t + s * tau / pairs / 2
            head = (19.5 * cos(u), 6.3, 19.5 * sin(u))
            if lod == 0:
                a.beam(foot, head, 0.5, 'wall', 'matte')
            else:
                strip(a, foot, head, 0.7, unit((cos(t), 0, sin(t))), 'wall', 'matte')
    if lod == 2:
        return
    lathe(a, [(52.6, C(14.3)), (54.99, C(14.62))], [SHADE])                                   # weathering below the rim
    if lod == 1:
        return
    lathe(a, [(6.0, C(19.75)), (6.6, C(19.5))], [WALL])                                       # ring beam on the strut heads
    full = ((6.2, 19.5), (16.0, 16.5), (28.0, 13.9), (38.0, 12.8), (46.0, 13.3), (55.0, 14.6))
    def skin(x, y, off=0.10):
        """Point just proud of the shell's front, following the profile between its rings."""
        for (y0, r0), (y1, r1) in zip(full, full[1:]):
            if y <= y1:
                r = (r0 + (r1 - r0) * (y - y0) / (y1 - y0)) * cos(pi / n)
                return (x, y, sqrt(r*r - x*x) + off)
        return (x, y, 14.6 + off)
    for y0, y1, k in ((6.6, 16.0, 9), (16.0, 28.0, 11), (28.0, 38.0, 9), (38.0, 46.0, 7), (46.0, 54.6, 8)):   # ladder follows the curve
        ladder(a, skin(0, y0, 0.14), skin(0, y1, 0.14), 0.6, (0, 0.3, 1), k)
    a.face([skin(-1.9, 40.0), skin(-1.2, 40.0), skin(-1.0, 46.0), skin(-2.0, 46.0)], RUST)    # rust streaks under the rim
    a.face([skin(1.6, 30.0), skin(2.5, 30.0), skin(2.2, 37.5), (1.7, 37.5, skin(1.7, 37.5)[2])], RUST)


# ----------------------------------------------------------------------------
# grain · steel silo · 17 m across, 22 m high, banded shell, cone roof, crown vent, pipe, ladder, gallery
# ----------------------------------------------------------------------------
def grain(a, lod):
    n = (20, 12, 8)[lod]
    C = lambda r: circ(0, 0, r, n)
    Z, D, S = (ZINC, 'metal'), (STEEL, 'metal'), (SILVER, 'metal')
    if lod == 0:
        lathe(a, [(-1.6, C(8.8)), (0.6, C(8.8)), (0.6, C(8.5))], [STONE, STONE])
        lathe(a, [(0.6, C(8.5)), (15.5, C(8.5)), (15.5, C(8.85)), (20.0, C(1.3)), (21.4, C(1.3)), (22.0, C(0.2))],
              [Z, D, S, Z, S], top=S)                                                          # plain crown vent
    elif lod == 1:
        lathe(a, [(-1.6, C(8.8)), (0.6, C(8.8))], [STONE])
        lathe(a, [(0.6, C(8.5)), (15.5, C(8.5)), (15.5, C(8.85)), (20.0, C(1.2)), (21.2, C(1.2)), (22.0, C(0.2))], [Z, D, S, Z, S], top=S)
    else:
        lathe(a, [(-1.6, C(8.8)), (0.6, C(8.8))], [STONE])
        lathe(a, [(0.6, C(8.5)), (15.5, C(8.6)), (20.0, C(1.2)), (22.0, C(0.3))], [Z, S, Z], top=S)
        return
    for y in ((3.2, 6.0, 8.8, 11.6, 14.9) if lod == 0 else (5.0, 11.0)):                      # raised outer bands round the shell
        lathe(a, [(y - 0.18, C(8.64)), (y + 0.18, C(8.64))], [D])
    # external pipe from the crown down the right flank, door
    a.beam((1.2, 21.0, 0), (9.2, 16.2, 0), 0.5, *ACC)
    a.beam((9.2, 16.2, 0), (9.2, -0.3, 0), 0.5, *ACC)                                         # runs into the ground
    a.face([(-0.8, 0.6, 8.5*cos(pi/n) + 0.04), (0.8, 0.6, 8.5*cos(pi/n) + 0.04), (0.8, 2.9, 8.5*cos(pi/n) + 0.04),
            (-0.8, 2.9, 8.5*cos(pi/n) + 0.04)], 'door', 'paint')
    lathe(a, [(13.6, C(9.5)), (13.6, C(8.5))], [(IRON, 'metal')])                             # tiny gallery deck
    if lod == 1:
        return
    lathe(a, [(14.6, C(9.5)), (14.68, C(9.5))], [(IRON, 'metal')])                            # gallery rail
    for k in range(0, n, 2):
        p = C(9.5)[k]
        strip(a, (p[0], 13.6, p[1]), (p[0], 14.64, p[1]), 0.07, unit((p[0], 0, p[1])), IRON, 'metal')
    zl = 8.5*cos(pi/n)*0.94 + 0.2
    ladder(a, (-3.0, 0.6, zl), (-3.0, 13.6, zl), 0.5, (0, 0, 1), 16)
    for y in (2.0, 7.4, 12.6):
        a.box((-3.0, y, zl - 0.2), (0.62, 0.08, 0.5), IRON, 'metal')                          # ladder stand-offs, set into the shell
    for y in (4.2, 9.4, 15.0):
        a.box((8.75, y, 0), (1.1, 0.2, 0.6), IRON, 'metal')                                   # pipe brackets, set into the shell
    a.face([(4.0, 1.2, 7.62), (5.4, 1.2, 6.72), (5.0, 4.4, 6.98), (4.2, 3.8, 7.50)], RUST)    # rust patches
    a.face([(-6.6, 10.6, 5.52), (-5.6, 10.6, 6.52), (-5.9, 12.9, 6.24), (-6.5, 12.6, 5.63)], RUST)
    strip(a, (0, 20.2, 1.15), (0, 15.6, 8.7), 0.4, (0, 1, 0.5), IRON, 'metal')                # roof walkway to the vent


MODELS = [('turbine', turbine), ('mast', mast), ('receiver', receiver), ('dockcrane', dockcrane),
          ('stack', stack), ('cooling', cooling), ('grain', grain)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1, 2):
            a.asset(name, lod)
            fn(a, lod)
