"""Bottom to Top · group 21 · Kelham Works, Sheffield: kelham (foundry hall), gantry, hoist, magnet, toolchest.

Game axes: +X right, +Y up, +Z front. Both face windings are seen, so walls and
roofs are single skins that read from inside and out, openings are cut and
recessed, flat graphics are tiled in one plane or stand 15 mm proud.

kelham: floor centre at the origin, footprint x +-15, z -13..13. The front wall
plane is z = 12.80 so that the fascia (z = 12.95) and the round window's ring
stay inside z = 13. Heavy piers are the wall plane itself; the bays between them
are sunk 0.35.
"""
from math import cos, sin, tau, pi, hypot

RED, RED_D, ENG, BUFF, CREAM, CONC = 0xA8452F, 0x963D2A, 0x4A4F5A, 0xD8BE8C, 0xF0E6CC, 0x8D8A82
STRUCT, STRUCT_D, YELLOW, BLACK, PIPE, STEEL = 0x2F7F78, 0x235F5A, 0xF2C230, 0x14171A, 0x23282D, 0x9AA5A8
ROOF, GLASS, PANE, FIRE, COPPER, TIMBER = 0x3A4046, 0xA9CFD6, 0x5F8FA3, 0x6E3A2A, 0xB5682F, 0xB98A52
GLOW, HOT, AMBER, SIGNAL, FASCIA = 0xFF6A1E, 0xFFB03A, 0xFFB52E, 0xD8281C, 0x16241F
RK, RDK, BK, SK, SDK, YK, KK = (RED, 'matte'), (RED_D, 'matte'), (BUFF, 'stone'), (STRUCT, 'paint'), (STRUCT_D, 'paint'), (YELLOW, 'paint'), (BLACK, 'paint')
GK, PK, ROOFK, GLOWK, LITK = (GLASS, 'window'), (PANE, 'window'), (ROOF, 'roof'), (GLOW, 'glow'), (AMBER, 'lit')
FASCIA_FACE = (0.0, 6.50, 12.95)                                                               # label area 10.0 wide x 1.10 high


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def qf(a, x0, x1, y0, y1, z, c, m='matte'):
    a.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], c, m)


def qb(a, x0, x1, y0, y1, z, c, m='matte'):
    a.face([(x0, y0, z), (x0, y1, z), (x1, y1, z), (x1, y0, z)], c, m)


def qr(a, x, y0, y1, z0, z1, c, m='matte'):
    a.face([(x, y0, z1), (x, y0, z0), (x, y1, z0), (x, y1, z1)], c, m)


def ql(a, x, y0, y1, z0, z1, c, m='matte'):
    a.face([(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], c, m)


def qt(a, x0, x1, y, z0, z1, c, m='matte'):
    a.face([(x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0)], c, m)


def qu(a, x0, x1, y, z0, z1, c, m='matte'):
    a.face([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], c, m)


def block(a, x0, x1, y0, y1, z0, z1, c, m='matte', skip=''):
    """Box by extents; skip any of f b l r t u (front, back, left, right, top, under)."""
    x0, x1 = min(x0, x1), max(x0, x1)
    z0, z1 = min(z0, z1), max(z0, z1)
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


def lathe(a, levels, cols, top=None, bottom=None):
    """Stack of plan outlines (y, [(x, z)...]) from the bottom up, each with its +X side heading to +Z first."""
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


def rect(cx, cz, hx, hz):
    return [(cx + hx, cz - hz), (cx + hx, cz + hz), (cx - hx, cz + hz), (cx - hx, cz - hz)]


def circ(cx, cz, r, n):
    return [(cx + r*cos(tau*(k + 0.5)/n), cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


def turn(a, prof, n, cols, cx=0.0, cz=0.0, top=None, bottom=None):
    lathe(a, [(y, circ(cx, cz, r, n)) for y, r in prof], cols, top=top, bottom=bottom)


# Wall frames (u along the wall, y up, d outward). Walk a plan +Z face first from -X to +X, then round.
def mk(A, B):
    L = hypot(B[0] - A[0], B[1] - A[1])
    ux, uz = (B[0] - A[0]) / L, (B[1] - A[1]) / L
    cx, cz = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2

    def M(u, y, d=0.0):
        return (cx + u*ux - d*uz, y, cz + u*uz + d*ux)
    return M, L


def xs(s, x, zhi, zlo):
    return ((x, zhi), (x, zlo)) if s > 0 else ((x, zlo), (x, zhi))


def zs(s, z, xlo, xhi):
    return ((xlo, z), (xhi, z)) if s > 0 else ((xhi, z), (xlo, z))


def fq(a, M, u0, u1, y0, y1, d, key):
    a.face([M(u0, y0, d), M(u1, y0, d), M(u1, y1, d), M(u0, y1, d)], *key)


def fp(a, M, pts, d, key):
    if len(pts) <= 4:
        a.face([M(u, y, d) for u, y in pts], *key)
    else:
        for k in range(1, len(pts) - 1):
            a.face([M(*pts[0], d), M(*pts[k], d), M(*pts[k + 1], d)], *key)


def fbox(a, M, u0, u1, y0, y1, d, key, d0=0.0):
    """Block standing on a wall from depth d0 out to d: front and four returns."""
    fq(a, M, u0, u1, y0, y1, d, key)
    a.face([M(u0, y0, d0), M(u0, y0, d), M(u0, y1, d), M(u0, y1, d0)], *key)
    a.face([M(u1, y0, d), M(u1, y0, d0), M(u1, y1, d0), M(u1, y1, d)], *key)
    a.face([M(u0, y1, d0), M(u0, y1, d), M(u1, y1, d), M(u1, y1, d0)], *key)
    a.face([M(u0, y0, d0), M(u1, y0, d0), M(u1, y0, d), M(u0, y0, d)], *key)


def fgrid(a, M, u0, u1, ys, ops, tone):
    """Wall cut round rectangular openings (u0, u1, y0, y1). ys: bottom, colour breaks, top. tone(y) -> key."""
    cuts = sorted(set(ys) | {v for o in ops for v in (o[2], o[3]) if ys[0] < v < ys[-1]})
    for ya, yb in zip(cuts, cuts[1:]):
        ym, cur = (ya + yb) / 2, u0
        for o in sorted(o for o in ops if o[2] < ym < o[3]):
            if o[0] > cur + 1e-6:
                fq(a, M, cur, o[0], ya, yb, 0, tone(ym))
            cur = o[1]
        if cur < u1 - 1e-6:
            fq(a, M, cur, u1, ya, yb, 0, tone(ym))


def win(u, y, w, hs, hh, glass, depth=-0.25, rev=None, curved=True, door=False):
    return dict(u=u, y=y, w=w, hs=hs, hh=hh, glass=glass, depth=depth, rev=rev, curved=curved, door=door)


def box_of(o):
    return (o['u'] - o['w']/2, o['u'] + o['w']/2, o['y'], o['y'] + o['hs'] + o['hh'])


def outline(o, curved):
    uc, y0, w, hs, hh = o['u'], o['y'], o['w'], o['hs'], o['hh']
    u0, u1, ys = uc - w/2, uc + w/2, y0 + hs
    if hh <= 0:
        return [(u0, y0), (u1, y0), (u1, ys), (u0, ys)]
    if curved:
        return [(u0, y0), (u1, y0), (u1, ys), (uc + 0.3*w, ys + 0.62*hh), (uc, ys + hh), (uc - 0.3*w, ys + 0.62*hh), (u0, ys)]
    return [(u0, y0), (u1, y0), (u1, ys), (uc, ys + hh), (u0, ys)]


def reveal(a, M, P, da, db, key, first=0):
    n = len(P)
    for i in range(first, n):
        j = (i + 1) % n
        a.face([M(*P[i], da), M(*P[j], da), M(*P[j], db), M(*P[i], db)], *key)


def opening(a, M, o, tone, curved=True):
    """Fill, returns and back plane of an opening whose bounding rectangle fgrid has cut. hh = 0 makes it square-headed;
    glass None leaves it open."""
    P = outline(o, curved and o['curved'])
    n = len(P)
    if n > 4:
        uc, w, ya = o['u'], o['w'], o['y'] + o['hs'] + o['hh']
        ap = (n + 1) // 2
        key = tone(o['y'] + o['hs'] + o['hh'] / 2)
        for i in range(2, ap):
            fp(a, M, [(uc + w/2, ya), P[i + 1], P[i]], 0, key)
        for i in range(ap, n - 1):
            fp(a, M, [(uc - w/2, ya), P[i + 1], P[i]], 0, key)
    reveal(a, M, P, 0.0, o['depth'], o['rev'] or tone(o['y'] + 0.1), 1 if o['door'] else 0)
    if o['glass']:
        fp(a, M, P, o['depth'], o['glass'])


def rose(a, M, uc, yc, r, n, ringkey, panes, df=0.18, dg=0.04, full=True):
    """Round window: a stone ring standing off the wall, wedge lights inside, a boss at the heart."""
    ri = 0.8 * r
    O = [(uc + r*cos(tau*k/n), yc + r*sin(tau*k/n)) for k in range(n)]
    I = [(uc + ri*cos(tau*k/n), yc + ri*sin(tau*k/n)) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        a.face([M(*O[k], df), M(*O[j], df), M(*I[j], df), M(*I[k], df)], *ringkey)
        a.face([M(uc, yc, dg), M(*I[k], dg), M(*I[j], dg)], *panes[k % len(panes)])
        if full:
            a.face([M(*O[k], 0), M(*O[j], 0), M(*O[j], df), M(*O[k], df)], *ringkey)
            a.face([M(*I[k], df), M(*I[j], df), M(*I[j], dg), M(*I[k], dg)], *ringkey)
            b0 = (uc + 0.22*r*cos(tau*k/n), yc + 0.22*r*sin(tau*k/n))
            b1 = (uc + 0.22*r*cos(tau*j/n), yc + 0.22*r*sin(tau*j/n))
            a.face([M(uc, yc, 0.15), M(*b0, dg), M(*b1, dg)], *ringkey)


def strip(a, z, p, q, w, key):
    """Flat steel member in the plane z between the (x, y) points p and q."""
    dx, dy = q[0] - p[0], q[1] - p[1]
    l = hypot(dx, dy)
    nx, ny = -dy / l * w / 2, dx / l * w / 2
    a.face([(p[0] - nx, p[1] - ny, z), (q[0] - nx, q[1] - ny, z), (q[0] + nx, q[1] + ny, z), (p[0] + nx, p[1] + ny, z)], *key)


def ngon(a, c, axis, r, n, key, turn=0.0):
    """Flat n-sided disc at c facing along axis ('x' or 'y'), as a fan (decal or cap)."""
    pts = []
    for k in range(n):
        t = tau*k/n + turn
        pts.append((c[0], c[1] + r*cos(t), c[2] + r*sin(t)) if axis == 'x' else (c[0] + r*cos(t), c[1], c[2] + r*sin(t)))
    for k in range(1, n - 1):
        a.face([pts[0], pts[k], pts[k + 1]], *key)


# ----------------------------------------------------------------------------
# kelham · the hall
# ----------------------------------------------------------------------------
FZ, EAVE, APEX, FOUND = 12.80, 10.25, 14.90, -1.25
SLOPE = (13.0 - EAVE) / (15.0 - 3.2)


def brick(y):
    if y < 0.6:
        return (ENG, 'matte')
    return BK if 9.45 < y < 9.90 else RK


def roof_y(x):
    return EAVE + (15.0 - abs(x)) * SLOPE


def bays_wall(a, A, B, bays, lod, extra=()):
    """Outer wall from A to B: engineering-brick plinth, red brick, a buff band under the eaves. At LOD 0 each bay
    (centre u, width, window or None) is a panel sunk 0.35 between piers with its window cut in the panel's back;
    at LOD 1 the windows are cut plainly in a flat wall; at LOD 2 only the extra openings remain."""
    M, L = mk(A, B)
    ys = [FOUND, 0.6, 9.45, 9.90, EAVE]
    xo = [box_of(o) for o in extra]
    if lod == 0:
        ops = [(u - w/2, u + w/2, 0.6, 9.40) for u, w, o in bays]
        fgrid(a, M, -L/2, L/2, ys, ops + xo, brick)
        for (u, w, o), op in zip(bays, ops):
            P = [(op[0], op[2]), (op[1], op[2]), (op[1], op[3]), (op[0], op[3])]
            reveal(a, M, P, 0.0, -0.35, RDK)
            Mb = lambda uu, yy, dd=0.0: M(uu, yy, dd - 0.35)
            if o:
                fgrid(a, Mb, op[0], op[1], [0.6, 9.40], [box_of(o)], lambda y: RDK)
                opening(a, Mb, o, lambda y: RDK)
            else:
                fq(a, Mb, op[0], op[1], 0.6, 9.40, 0, RDK)
    elif lod == 1:
        wins = [o for u, w, o in bays if o]
        fgrid(a, M, -L/2, L/2, ys, [box_of(o) for o in wins] + xo, brick)
        for o in wins:
            opening(a, M, o, brick, curved=False)
    else:
        fgrid(a, M, -L/2, L/2, [FOUND, 9.45, 9.90, EAVE], xo, lambda y: BK if 9.45 < y < 9.90 else RK)
    for o in extra:
        if lod < 2:
            opening(a, M, o, brick)
    return M, L


def light(u, w=1.8):
    return win(u, 4.2, w, 3.4, 0.9, PK, rev=BK)


def shell(a, lod):
    near = lod == 0
    # floor slab and its foundation edge (the walls carry the foundation down to -1.25)
    qt(a, -15, 15, 0.0, -13, FZ, CONC, 'stone')
    # side walls: six bays each
    for s in (1, -1):
        bays = [(((i + 0.5) / 6 - 0.5) * 25.8, 3.3, light(((i + 0.5) / 6 - 0.5) * 25.8)) for i in range(6)]
        bays_wall(a, *xs(s, s*15, FZ, -13), bays, lod)
    # rear wall: six bays under a plain gable
    bays = [(((i + 0.5) / 6 - 0.5) * 30, 3.6, light(((i + 0.5) / 6 - 0.5) * 30)) for i in range(6)]
    M, L = bays_wall(a, *zs(-1, -13, -15, 15), bays, lod)
    fp(a, M, [(-15, EAVE), (15, EAVE), (0, APEX)], 0, RK)
    # front wall: open entry x +-4.5 to y 5.4, two bays each side, tall gable with the round window and a date stone
    bays = [(u, w, light(u)) for u, w in ((-12.4, 3.4), (-7.5, 3.8), (7.5, 3.8), (12.4, 3.4))]
    entry = win(0, 0.0, 9.0, 5.4, 0.0, None, depth=-0.6, rev=BK, door=True)
    M, L = bays_wall(a, *zs(1, FZ, -15, 15), bays, lod, extra=[entry])
    fp(a, M, [(-15, EAVE), (15, EAVE), (0, APEX)], 0, RK)
    if lod == 2:
        fq(a, M, -5.0, 5.0, 5.95, 7.05, 0.15, (FASCIA, 'paint'))
        fp(a, M, [(-1.3, 11.6), (0, 10.3), (1.3, 11.6), (0, 12.9)], 0.06, PK)
        return
    rose(a, M, 0, 11.6, 1.45, 12 if near else 8, BK, [PK, (0x4E7C90, 'window')], full=near)
    fbox(a, M, -5.2, 5.2, 5.85, 7.15, 0.15, (FASCIA, 'paint'))                                 # fascia for the name, face z = 12.95
    fbox(a, M, -4.9, 4.9, 5.42, 5.80, 0.10, (PIPE, 'metal'))                                   # steel lintel over the entry
    if near:
        fbox(a, M, -0.55, 0.55, 13.25, 13.85, 0.08, BK)                                       # blank date stone
        fp(a, M, [(-0.2, 13.55), (0, 13.40), (0.2, 13.55), (0, 13.70)], 0.095, RK)
        for u in (-5.4, 5.4):                                                                 # lamps beside the fascia, on the piers
            fbox(a, M, u - 0.12, u + 0.12, 6.35, 6.65, 0.16, LITK)
            fbox(a, M, u - 0.05, u + 0.05, 6.65, 6.95, 0.10, (PIPE, 'metal'))
        for sg in (-1, 1):                                                                    # buff coping up the gable
            fp(a, M, [(sg*15, EAVE), (sg*14.6, EAVE), (0, APEX - 0.42), (0, APEX)] if sg < 0 else
                     [(sg*14.6, EAVE), (sg*15, EAVE), (0, APEX), (0, APEX - 0.42)], 0.02, BK)


def roofing(a, lod):
    """Pitched roof with roof lights tiled into each slope, and a glazed monitor along the ridge."""
    near = lod == 0
    ref = (0.0, 0.0, 0.0)
    cuts = [-13, -10.7, -7.7, -6.1, -3.1, -1.5, 1.5, 3.1, 6.1, 7.7, 10.7, FZ]
    for s in (1, -1):
        P = lambda x, z: (s*x, roof_y(x), z)
        if lod == 2:
            out(a, [P(15, -13), P(15, FZ), P(3.2, FZ), P(3.2, -13)], ref, *ROOFK)
        else:
            out(a, [P(15, -13), P(15, FZ), P(11, FZ), P(11, -13)], ref, *ROOFK)
            out(a, [P(6, -13), P(6, FZ), P(3.2, FZ), P(3.2, -13)], ref, *ROOFK)
            for i, (z0, z1) in enumerate(zip(cuts, cuts[1:])):
                out(a, [P(11, z0), P(11, z1), P(6, z1), P(6, z0)], ref, *(GK if i % 2 else ROOFK))
        for z0, z1 in ((-13, -11), (11, FZ)):                                                 # roof closes over the ends of the monitor
            out(a, [(s*3.2, 13.0, z0), (s*3.2, 13.0, z1), (0, roof_y(0), z1), (0, roof_y(0), z0)], ref, *ROOFK)
        # monitor: glazed side between steel posts, its own little roof
        if near:
            edges = [-11 + 2.2*i for i in range(11)]
            for i, z0 in enumerate(edges):
                (qr if s > 0 else ql)(a, s*3.2, 13.0, 13.9, z0 - 0.06, z0 + 0.06, *SK)
                if i < 10:
                    (qr if s > 0 else ql)(a, s*3.2, 13.0, 13.9, z0 + 0.06, z0 + 2.14, *GK)
        else:
            (qr if s > 0 else ql)(a, s*3.2, 13.0, 13.9, -11, 11, *(GK if lod == 1 else SK))
        out(a, [(s*3.5, 13.85, -11.2), (s*3.5, 13.85, 11.2), (0, 14.7, 11.2), (0, 14.7, -11.2)], (0, 13, 0), *ROOFK)
    for z in (-11, 11):
        out(a, [(-3.2, 13.0, z), (3.2, 13.0, z), (3.2, 13.9, z), (-3.2, 13.9, z)], (0, 13.4, 0), *SK)
        out(a, [(-3.2, 13.9, z), (3.2, 13.9, z), (0, 14.7, z)], (0, 13.4, 0), *SK)


def steelwork(a, lod):
    """Roof trusses above 9.4, the two crane runways with their columns, the rail across the bay."""
    near = lod == 0
    if lod == 2:
        for s in (1, -1):
            block(a, s*9.9, s*10.3, 7.1, 7.6, -11.9, 1.4, *SK, skip='fb')
        return
    for z in (-8.8, -4.4, 0.0, 4.4, 8.8):
        if near:
            a.beam((-14.6, 9.5, z), (14.6, 9.5, z), 0.2, STRUCT, 'paint')
        else:
            strip(a, z, (-14.6, 9.5), (14.6, 9.5), 0.2, SK)
        for s in (1, -1):
            strip(a, z, (s*14.6, roof_y(14.6) - 0.14), (s*3.2, 13.0 - 0.14), 0.22, SK)       # rafter under the roof
            if near:
                for xa, xb in ((10.0, 10.0), (10.0, 6.6), (6.6, 6.6), (6.6, 3.2)):
                    strip(a, z, (s*xa, 9.5), (s*xb, roof_y(xb) - 0.2), 0.14, SDK)
    for s in (1, -1):
        # runway girder with its rail: riding top exactly y = 7.6 on x = +-10.1
        block(a, s*9.9, s*10.3, 7.1, 7.52, -11.9, 1.4, *SK)
        block(a, s*10.05, s*10.15, 7.52, 7.6, -11.9, 1.4, PIPE, 'metal', skip='u')
        for z in (-11.7, -7.3, -2.9, 1.2):
            block(a, s*10.02, s*10.38, 0.0, 7.1, z - 0.18, z + 0.18, *SK, skip='tu')
            if near:
                block(a, s*9.95, s*10.50, 0.0, 0.06, z - 0.30, z + 0.30, *SDK, skip='u')
                for dz in (-1, 1):
                    if -11.9 < z + dz*0.9 < 1.4:
                        a.face([(s*10.2, 7.1, z + dz*0.9), (s*10.2, 7.1, z + dz*0.72), (s*10.2, 6.2, z), (s*10.2, 6.0, z)], *SDK)
        if near:
            for z0, z1 in ((-11.9, -11.64), (1.32, 1.40)):                                    # end stops, outside the travel area
                block(a, s*9.98, s*10.22, 7.6, 7.86, z0, z1, *YK, skip='u')
    # yellow rail across the bay at z = 2, 1.1 high
    posts = [-9.2 + 2.3*i for i in range(9)] if near else [-9.2, -4.6, 0.0, 4.6, 9.2]
    for x in posts:
        block(a, x - 0.04, x + 0.04, 0.0, 1.04, 1.96, 2.04, *YK, skip='tu')
    block(a, -9.24, 9.24, 1.04, 1.10, 1.95, 2.05, *YK)
    if near:
        block(a, -9.2, 9.2, 0.54, 0.60, 1.97, 2.03, *YK, skip='lr')


def console(a, lod):
    """Operator's desk centred (0, 3.35): 2.2 wide, 0.9 deep, 1.18 high at the back; the sloped panel faces the operator at +Z."""
    x0, x1, z0, z1, yl, yh = -1.1, 1.1, 2.9, 3.8, 0.9, 1.18
    qb(a, x0, x1, 0, yh, z0, *SK)
    for x, f in ((x0, ql), (x1, qr)):
        pts = [(x, 0, z0), (x, 0, z1), (x, yl, z1), (x, yh, z0)]
        out(a, pts, (0, 0.5, 3.35), *SK)
    a.face([(x0, yl, z1), (x1, yl, z1), (x1, yh, z0), (x0, yh, z0)], BLACK, 'paint')
    if lod > 0:
        qf(a, x0, x1, 0, yl, z1, *SK)
        return
    # operator's face: cream band over a row of hazard stripes, tiled in one plane
    qf(a, x0, x1, 0.62, yl, z1, CREAM, 'paint')
    qf(a, x0, x1, 0.0, 0.30, z1, *SK)
    for i in range(8):
        xa = x0 + 0.275*i
        qf(a, xa, xa + 0.275, 0.30, 0.62, z1, *(YK if i % 2 == 0 else KK))
    ny, nz = 0.955, 0.297

    def S(x, t, h=0.0):
        return (x, yl + (yh - yl)*t + h*ny, z1 - (z1 - z0)*t + h*nz)

    def sbox(xa, xb, ta, tb, h, key):
        top = [S(xa, ta, h), S(xb, ta, h), S(xb, tb, h), S(xa, tb, h)]
        base = [S(xa, ta), S(xb, ta), S(xb, tb), S(xa, tb)]
        a.face(top, *key)
        for i in range(4):
            j = (i + 1) % 4
            a.face([base[i], base[j], top[j], top[i]], *key)

    for i, x in enumerate((-0.80, -0.45, -0.10)):                                             # three cream dials with a needle each
        c = S(x, 0.62, 0.015)
        pts = [S(x + 0.13*cos(tau*k/8), 0.62 + 0.15*sin(tau*k/8), 0.015) for k in range(8)]
        for k in range(1, 7):
            a.face([pts[0], pts[k], pts[k + 1]], CREAM, 'paint')
        a.face([S(x - 0.012, 0.55, 0.016), S(x + 0.012, 0.55, 0.016), S(x + 0.05*(i - 1), 0.72, 0.03)], SIGNAL, 'paint')
    for x, col in ((-0.85, AMBER), (-0.62, 0x58D878), (-0.39, SIGNAL), (-0.16, AMBER)):       # small lamps along the front edge
        sbox(x - 0.05, x + 0.05, 0.14, 0.26, 0.03, (col, 'lit'))
    sbox(0.20, 0.52, 0.12, 0.40, 0.025, (STEEL, 'metal'))                                     # key plate
    sbox(0.24, 0.30, 0.50, 0.86, 0.02, YK)                                                    # lever gate
    a.beam(S(0.27, 0.68), S(0.27, 0.52, 0.24), 0.028, STEEL, 'metal')                         # the tiny lever
    kn = S(0.27, 0.52, 0.26)
    a.box(kn, (0.07, 0.07, 0.07), SIGNAL, 'paint')
    sbox(0.70, 0.98, 0.20, 0.80, 0.04, (0x101D28, 'screen'))                                  # small display


def furnace(a, s, lod):
    """Side furnace in the wing: fire-brick box x 11.2..14.6, z -7.4..-3.0, mouth glowing towards the hall."""
    near = lod == 0
    xi, xo, z0, z1, top = s*11.2, s*14.6, -7.4, -3.0, 4.4
    tone = lambda y: (FIRE, 'matte')
    mouth = win(0, 0.8, 2.0, 1.3, 0.8, GLOWK, depth=-1.0, rev=(0x2A1712, 'matte'))
    M, L = mk(*xs(-s, xi, z1, z0))
    if lod < 2:
        fgrid(a, M, -L/2, L/2, [0, top], [box_of(mouth)], tone)
        opening(a, M, mouth, tone, curved=near)
        fp(a, M, [(-0.7, 0.8), (0.7, 0.8), (0.45, 1.9), (-0.45, 1.9)], -0.94, (HOT, 'glow'))    # white-hot heart of the fire
    else:
        fq(a, M, -L/2, L/2, 0, top, 0, tone(1))
        fq(a, M, -1.0, 1.0, 0.8, 2.6, 0.06, GLOWK)
    xa, xb = min(xi, xo), max(xi, xo)
    qf(a, xa, xb, 0, top, z1, FIRE)
    qb(a, xa, xb, 0, top, z0, FIRE)
    qt(a, xa, xb, top, z0, z1, PIPE, 'metal')
    if lod == 2:
        return
    fq(a, M, -L/2, L/2, 2.95, 3.10, 0.04, SK)                                                 # steel straps and an amber strip over the mouth
    fq(a, M, -L/2, L/2, 0.30, 0.45, 0.04, SK)
    fq(a, M, -1.0, 1.0, 3.30, 3.42, 0.05, LITK)
    cx, cz = s*12.9, -5.2
    lathe(a, [(top, rect(cx, cz, 1.5, 2.0)), (5.8, rect(cx, cz, 0.55, 0.55))], [(PIPE, 'metal')])   # hood
    a.tube((cx, 5.8, cz), (cx, 10.55, cz), 0.42, PIPE, 'metal', sides=8 if near else 5)       # flue, ending under the roof
    if near:
        fbox(a, M, -1.5, 1.5, 0.0, 0.5, 0.5, (ENG, 'matte'))                                  # charging hearth below the mouth


def pot(a, s, lod):
    """Induction pot in the wing at z = -10.2: dark shell, copper coil bands, refractory rim, glowing melt."""
    px, pz = s*12.7, -10.2
    n = 10 if lod == 0 else 6
    a.tube((px, 0.0, pz), (px, 1.5, pz), 0.95, PIPE, 'metal', sides=n)
    a.tube((px, 1.5, pz), (px, 1.6, pz), 1.02, BUFF, 'stone', sides=n)
    a.tube((px, 1.58, pz), (px, 1.615, pz), 0.80, GLOW, 'glow', sides=n)
    if lod == 0:
        for y in (0.5, 0.95):
            a.tube((px, y, pz), (px, y + 0.12, pz), 1.0, COPPER, 'metal', sides=n)
        for dz in (-1.15, 1.15):                                                              # trunnion stands
            block(a, px - 0.18, px + 0.18, 0.0, 1.1, pz + dz - 0.12, pz + dz + 0.12, *SK, skip='u')


def fittings(a, lod):
    """Pipework, benches, drums, cabinets: all in the wings beyond x = 10.7 or behind x = 10 on the apron."""
    near = lod == 0
    for s in (1, -1):
        furnace(a, s, lod)
        if lod < 2:
            pot(a, s, lod)
        if lod == 2:
            continue
        a.tube((s*14.3, 6.3, -12.6), (s*14.3, 6.3, 12.4), 0.11, PIPE, 'metal', sides=6 if near else 4)
        if near:
            a.tube((s*14.3, 6.75, -12.6), (s*14.3, 6.75, 12.4), 0.07, PIPE, 'metal', sides=5)
            a.tube((s*14.3, 6.3, -5.2), (s*14.3, 5.2, -5.2), 0.09, PIPE, 'metal', sides=5)     # drop to the furnace hood
            a.tube((s*14.3, 6.3, -10.2), (s*13.5, 1.6, -10.2), 0.07, PIPE, 'metal', sides=5)   # feed to the pot
            # control cabinet by the runway end with a dial and an amber strip (in the wing, z -1.6..-0.2)
            block(a, s*13.7, s*14.6, 0.0, 1.9, -1.6, -0.2, *SK, skip='u')
            xf = s*13.7 - s*0.015
            ngon(a, (xf, 1.45, -0.9), 'x', 0.22, 8, (CREAM, 'paint'))
            (ql if s > 0 else qr)(a, xf, 1.00, 1.08, -1.4, -0.4, *LITK)
            (ql if s > 0 else qr)(a, xf, 0.55, 0.85, -1.4, -0.4, CREAM, 'paint')
    if lod == 2:
        return
    # left apron: workbench with a tool board, three drums
    block(a, -14.55, -13.35, 0.0, 0.82, 5.0, 8.4, *SDK, skip='u')
    block(a, -14.60, -13.30, 0.82, 0.90, 4.95, 8.45, TIMBER, 'matte', skip='u')
    if near:
        block(a, -14.62, -14.56, 1.2, 2.4, 5.2, 8.2, CREAM, 'paint')
        xt = -14.545
        qr(a, xt, 1.9, 2.0, 5.5, 6.1, *KK)                                                    # hammer
        qr(a, xt, 1.5, 2.0, 5.45, 5.55, *KK)
        qr(a, xt, 1.45, 2.1, 6.6, 6.7, *KK)                                                   # spanner
        a.face([(xt, 1.5, 7.1), (xt, 1.5, 7.9), (xt, 1.8, 7.9), (xt, 2.0, 7.1)], *KK)         # saw
        block(a, -14.0, -13.6, 0.90, 1.08, 7.6, 7.9, PIPE, 'metal', skip='u')                 # vice
    for (x, z), col in (((-12.9, 10.0), 0xE07A2A), ((-13.7, 10.5), STRUCT), ((-12.8, 10.9), PIPE)):
        a.tube((x, 0.0, z), (x, 0.9, z), 0.30, col, 'paint', sides=8 if near else 5)
    # right apron: instrument cabinet, gas cylinders, crates
    block(a, 13.6, 14.5, 0.0, 2.0, 4.6, 6.6, *SK, skip='u')
    if near:
        xf = 13.585
        ql(a, xf, 1.50, 1.62, 4.7, 6.5, CREAM, 'paint')
        for z in (5.0, 5.6, 6.2):
            ngon(a, (xf, 1.15, z), 'x', 0.16, 8, (CREAM, 'paint'))
        ql(a, xf, 0.70, 0.78, 4.8, 6.4, *LITK)
        for z in (7.4, 7.75, 8.1):
            a.tube((14.2, 0.0, z), (14.2, 1.35, z), 0.12, 0xC9D2D6 if z != 7.75 else SIGNAL, 'paint', sides=6)
            a.tube((14.2, 1.35, z), (14.2, 1.5, z), 0.05, PIPE, 'metal', sides=4)
        a.box((13.2, 0.35, 10.2), (1.0, 0.7, 1.2), TIMBER, 'matte')
        a.box((13.3, 1.0, 10.1), (0.7, 0.6, 0.8), 0xA57A46, 'matte')


def kelham(a, lod):
    shell(a, lod)
    roofing(a, lod)
    steelwork(a, lod)
    fittings(a, lod)
    if lod < 2:
        console(a, lod)


# ----------------------------------------------------------------------------
# moving pieces (each a static body; the engine moves their roots)
# ----------------------------------------------------------------------------
def hazard(a, x0, x1, y0, y1, z, n, ref):
    """Diagonal black and yellow stripes tiled in the plane z between x0 and x1, yellow wedges closing both ends."""
    rake = (y1 - y0) * 0.6
    w = (x1 - x0 - rake) / n
    out(a, [(x0, y0, z), (x0 + rake, y1, z), (x0, y1, z)], ref, *YK)
    for i in range(n):
        c0, c1 = x0 + w*i, x0 + w*(i + 1)
        out(a, [(c0, y0, z), (c1, y0, z), (c1 + rake, y1, z), (c0 + rake, y1, z)], ref, *(KK if i % 2 == 0 else YK))
    out(a, [(x1 - rake, y0, z), (x1, y0, z), (x1, y1, z)], ref, *YK)


# gantry · bridge crane. Root on the rail top at the bridge centre. Wheels touch y=0 at x = +-10.1, end bogies reach
# x +-10.55 and z +-0.95, twin girders along X with underside y=0.22 and top y=1.05 (trolley rails to 1.10).
# The slot between the girders (z -0.25..0.25) is open for the hoist.
def gantry(a, lod):
    near = lod == 0
    ref = (0.0, 0.6, 0.0)
    for s in (-1, 1):
        block(a, s*9.65, s*10.55, 0.10, 0.55, -0.95, 0.95, *KK, skip='' if near else 'u')
        for wz in (-0.65, 0.65):
            if near:
                a.tube((s*10.02, 0.16, wz), (s*10.18, 0.16, wz), 0.16, STEEL, 'metal', sides=8)
            else:
                block(a, s*10.02, s*10.18, 0.0, 0.32, wz - 0.16, wz + 0.16, STEEL, 'metal', skip='tu')
    for sz in (-1, 1):
        zi, zo = sz*0.25, sz*0.62
        block(a, -9.9, 9.9, 0.22, 1.05, zi, zo, *YK, skip='f' if sz > 0 else 'b')
        # outer web tiled in one plane: plain yellow between two hazard zones
        out(a, [(-7.5, 0.22, zo), (7.5, 0.22, zo), (7.5, 1.05, zo), (-7.5, 1.05, zo)], ref, *YK)
        hazard(a, -9.9, -7.5, 0.22, 1.05, zo, 5 if near else 3, ref)
        hazard(a, 7.5, 9.9, 0.22, 1.05, zo, 5 if near else 3, ref)
        if not near:
            continue
        block(a, -9.6, 9.6, 1.05, 1.10, sz*0.38, sz*0.50, PIPE, 'metal', skip='u')            # trolley rail
        zr = sz*0.632
        for i in range(7):                                                                    # web stiffeners
            x = -6.0 + 2.0*i
            block(a, x - 0.04, x + 0.04, 0.26, 1.01, zo, sz*0.66, 0xD9A91E, 'paint', skip='b' if sz > 0 else 'f')
        for i in range(15):                                                                   # rivet heads along both flanges
            x = -7.0 + 1.0*i + 0.5
            for y in (0.30, 0.97):
                out(a, [(x - 0.03, y, zr), (x, y - 0.03, zr), (x + 0.03, y, zr), (x, y + 0.03, zr)], ref, 0xB8891A, 'paint')
    for s in (-1, 1):
        block(a, s*8.9, s*9.3, 0.50, 0.90, -0.25, 0.25, *KK, skip='' if near else 'tu')       # end ties between the girders
        if near:
            block(a, s*9.92, s*10.50, 0.55, 0.90, 0.64, 0.95, *SK, skip='u')                  # travel motor on the bogie
            block(a, s*10.0, s*10.40, 0.90, 0.94, 0.70, 0.88, *LITK, skip='u')                # amber running light on top of it
            block(a, s*9.92, s*10.50, 0.55, 0.78, -0.95, -0.64, PIPE, 'metal', skip='u')      # gearbox


# hoist · trolley under the bridge. Origin at the top of the motor housing: top y=0, bottom y=-0.84, x +-0.85, z +-0.60.
# The cable leaves the sheave block at the bottom centre (0, -0.84, 0).
def hoist(a, lod):
    near = lod == 0
    ref = (0.0, -0.35, 0.0)
    block(a, -0.62, 0.62, -0.06, 0.0, -0.46, 0.46, PIPE, 'metal', skip='' if near else 'u')    # top plate
    if near:
        block(a, -0.50, 0.50, -0.60, -0.06, -0.40, 0.40, *YK, skip='tfb')
        for sz in (-1, 1):                                                                    # faces tiled: yellow over a hazard band
            z = sz*0.40
            out(a, [(-0.50, -0.40, z), (0.50, -0.40, z), (0.50, -0.06, z), (-0.50, -0.06, z)], ref, *YK)
            hazard(a, -0.50, 0.50, -0.60, -0.40, z, 6, ref)
            out(a, [(-0.36, -0.30, z + sz*0.013), (-0.06, -0.30, z + sz*0.013), (-0.06, -0.14, z + sz*0.013),
                    (-0.36, -0.14, z + sz*0.013)], ref, CREAM, 'paint')                       # blank rating plate
        block(a, 0.20, 0.34, -0.30, -0.16, 0.40, 0.46, *LITK, skip='b')                       # amber running lamp
        for sx in (-1, 1):
            for sz in (-1, 1):
                a.tube((sx*0.42, -0.10, sz*0.46), (sx*0.42, -0.10, sz*0.58), 0.10, STEEL, 'metal', sides=8)
        a.tube((0.50, -0.33, 0.0), (0.85, -0.33, 0.0), 0.22, STRUCT, 'paint', sides=8)        # motor with two cooling fins
        for x in (0.60, 0.72):
            a.tube((x, -0.33, 0.0), (x + 0.03, -0.33, 0.0), 0.255, STRUCT_D, 'paint', sides=8)
        block(a, -0.85, -0.50, -0.55, -0.12, -0.30, 0.30, *KK, skip='r')                      # gearbox
        a.tube((-0.40, -0.62, 0.0), (0.40, -0.62, 0.0), 0.15, PIPE, 'metal', sides=8)         # rope drum
    else:
        block(a, -0.50, 0.50, -0.60, -0.06, -0.40, 0.40, *YK, skip='t')
        for sx in (-1, 1):
            for sz in (-1, 1):
                block(a, sx*0.42 - 0.10, sx*0.42 + 0.10, -0.20, 0.0, sz*0.46, sz*0.58, STEEL, 'metal', skip='tu')
        a.tube((0.50, -0.33, 0.0), (0.85, -0.33, 0.0), 0.22, STRUCT, 'paint', sides=5)
        block(a, -0.85, -0.50, -0.55, -0.12, -0.30, 0.30, *KK, skip='r')
    block(a, -0.13, 0.13, -0.84, -0.60, -0.13, 0.13, PIPE, 'metal', skip='t')                  # sheave block, cable exit below


# magnet · round flared lifting magnet. Origin at the centre of the flat contact face (y=0), radius 0.68, eye top y=0.75.
def magnet(a, lod):
    Y, K, D = YK, KK, (PIPE, 'metal')
    if lod == 1:
        turn(a, [(0.0, 0.66), (0.10, 0.68), (0.16, 0.68), (0.40, 0.24), (0.52, 0.20)], 8, [K, ('accent', 'lit'), Y, K], top=K, bottom=D)
        qf(a, -0.07, 0.07, 0.50, 0.75, 0.0, STEEL, 'metal')
        qr(a, 0.0, 0.50, 0.75, -0.07, 0.07, STEEL, 'metal')
        return
    turn(a, [(0.0, 0.66), (0.10, 0.68), (0.16, 0.68), (0.30, 0.46), (0.40, 0.24), (0.52, 0.20)], 12, [K, Y, Y, Y, K], top=K, bottom=D)
    for k in range(3):
        t = tau * (k / 3 + 0.25)
        c, s = cos(t), sin(t)
        a.beam((0.64*c, 0.19, 0.64*s), (0.42*c, 0.33, 0.42*s), 0.06, 0xF4F4EE, 'paint')        # white guides down the flare
        u = tau * (k / 3 + 0.25 + 1/6)
        x, z = 0.60*cos(u), 0.60*sin(u)
        block(a, x - 0.045, x + 0.045, 0.14, 0.235, z - 0.045, z + 0.045, 'accent', 'lit', skip='u')   # status lamps on the rim
    # lifting eye: two cheeks and a pin, top at y = 0.75
    for sx in (-1, 1):
        a.beam((sx*0.13, 0.50, 0.0), (sx*0.08, 0.70, 0.0), 0.06, STEEL, 'metal')
    a.beam((-0.11, 0.715, 0.0), (0.11, 0.715, 0.0), 0.07, STEEL, 'metal')
    a.box((0.0, 0.47, 0.16), (0.16, 0.10, 0.12), BLACK, 'paint')                               # terminal box


# toolchest · signal red key chest. Origin at the base centre, 1.26 wide, 1.00 deep, flat lid top at exactly y = 0.80.
def toolchest(a, lod):
    R, D = (SIGNAL, 'paint'), (0x9B1C14, 'paint')
    X, Zh = 0.58, 0.455                                                                        # body; grips and latch bring it to 1.26 x 1.00
    # lid top tiled flat at y = 0.80: red margin round a steel plate, nothing standing above it
    qt(a, -X, X, 0.80, -Zh, -0.38, *R)
    qt(a, -X, X, 0.80, 0.38, Zh, *R)
    qt(a, -X, -0.51, 0.80, -0.38, 0.38, *R)
    qt(a, 0.51, X, 0.80, -0.38, 0.38, *R)
    qt(a, -0.51, 0.51, 0.80, -0.38, 0.38, STEEL, 'metal')
    if lod == 1:
        block(a, -X, X, 0.0, 0.80, -Zh, Zh, *R, skip='tu')
        qf(a, -0.07, 0.07, 0.52, 0.68, Zh + 0.015, *YK)
        for s in (-1, 1):
            (qr if s > 0 else ql)(a, s*(X + 0.015), 0.40, 0.48, -0.20, 0.20, *KK)
        return
    block(a, -X, X, 0.04, 0.60, -Zh, Zh, *R, skip='t')                                         # body
    block(a, -X + 0.02, X - 0.02, 0.60, 0.63, -Zh + 0.02, Zh - 0.02, BLACK, 'paint', skip='tu')   # shadow seam under the lid
    block(a, -X, X, 0.63, 0.80, -Zh, Zh, *D, skip='tu')                                        # lid skirt
    for sx in (-1, 1):
        block(a, sx*0.50, sx*0.20, 0.0, 0.04, -0.46, 0.46, BLACK, 'rubber', skip='tu')        # skids
        for sz in (-1, 1):                                                                    # slim corner guards
            block(a, sx*(X - 0.05), sx*(X + 0.012), 0.04, 0.79, sz*(Zh - 0.05), sz*(Zh + 0.012), STEEL, 'metal', skip='tu')
        # black grip on each end
        block(a, sx*X, sx*(X + 0.05), 0.40, 0.46, -0.20, 0.20, *KK, skip='l' if sx > 0 else 'r')
        for z in (-0.20, 0.20):
            block(a, sx*X, sx*(X + 0.03), 0.36, 0.50, z - 0.03, z + 0.03, STEEL, 'metal', skip='l' if sx > 0 else 'r')
    # yellow latch on the front, across the seam
    block(a, -0.07, 0.07, 0.50, 0.70, Zh, Zh + 0.03, *YK, skip='b')
    block(a, -0.035, 0.035, 0.44, 0.50, Zh, Zh + 0.045, STEEL, 'metal', skip='b')
    for sz in (-1, 1):                                                                        # rivet heads on front and back
        z = sz*(Zh + 0.013)
        for x in (-0.42, -0.22, 0.22, 0.42):
            out(a, [(x - 0.022, 0.72, z), (x, 0.698, z), (x + 0.022, 0.72, z), (x, 0.742, z)], (0, 0.4, 0), STEEL, 'metal')
            out(a, [(x - 0.022, 0.12, z), (x, 0.098, z), (x + 0.022, 0.12, z), (x, 0.142, z)], (0, 0.4, 0), STEEL, 'metal')


MODELS = [('kelham', kelham, (0, 1, 2)), ('gantry', gantry, (0, 1)), ('hoist', hoist, (0, 1)), ('magnet', magnet, (0, 1)),
          ('toolchest', toolchest, (0, 1))]


def create(a):
    for name, fn, lods in MODELS:
        for lod in lods:
            a.asset(name, lod)
            fn(a, lod)
