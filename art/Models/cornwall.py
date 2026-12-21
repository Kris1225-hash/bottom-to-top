"""Bottom to Top · group 14 · Cornwall: three_spires (cathedral) and wheal (ruined engine house with a winding wheel).

Game axes: +X right, +Y up, +Z front. Origin on the ground at the footprint
centre. Both sides of every polygon are drawn, so walls are single skins,
openings are cut and recessed at LOD 0 and stand 6 cm proud as flat lights at
LOD 1. three_spires is one static body; wheal has a static body and the part
'drum' (pivot at the hub centre, axle along Z).
"""
from math import cos, sin, tau, pi, hypot

# cathedral
GRAN, GRAN_D, QUOIN, HONEY, SLATE, RIDGE = 0x9A9B96, 0x77797A, 0xB9B5AA, 0xD2B27A, 0x3B4248, 0x2A2F34
JADE, JADE_B, GOLD, LOUVRE, DOOR = 0x5FA08A, 0x3F7F6C, 0xD9B24C, 0x1A1D22, 0x4A2E22
GK, GDK, QK, HK, SK, RK = (GRAN, 'stone'), (GRAN_D, 'stone'), (QUOIN, 'stone'), (HONEY, 'stone'), (SLATE, 'roof'), (RIDGE, 'roof')
JK, JBK, LK, DK = (JADE, 'roof'), (JADE_B, 'roof'), (LOUVRE, 'matte'), (DOOR, 'paint')
BL1, BL2, GAR, LIT = (0x1E3F8F, 'window'), (0x2A5BB5, 'window'), (0x8E1F2E, 'window'), (0xE8B45A, 'lit')
BELF = (0xA86A26, 'lit')                                                                      # amber louvres behind the belfry tracery
# engine house
RUB, SOOT, OCHRE, OXIDE, OIL, IRON, VOID = 0x67625A, 0x47443F, 0xB98A3E, 0xB8632F, 0x1C1F22, 0x2A3036, 0x121416
PALEGRAN = 0x8C867B
OK_, XK, IK, VK = (OCHRE, 'stone'), (OXIDE, 'metal'), (IRON, 'metal'), (VOID, 'matte')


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


def lathe(a, levels, cols, top=None):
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
    if top:
        y, plan = levels[-1]
        c, l = len(verts), len(levels) - 1
        verts.append((sum(p[0] for p in plan) / n, y, sum(p[1] for p in plan) / n))
        for i in range(n):
            groups.setdefault(top, []).append((c, l*n + (i + 1) % n, l*n + i))
    send(a, verts, groups)


def sq4(cx, cz, h):
    return [(cx + h, cz - h), (cx + h, cz + h), (cx - h, cz + h), (cx - h, cz - h)]


def circ(cx, cz, r, n):
    return [(cx + r*cos(tau*(k + 0.5)/n), cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


# Walls are authored in a frame (u along the wall, y up, d outward). mk(A, B) frames the wall from plan point A
# to plan point B; walk a building's plan +Z face first from -X to +X, then round, and every wall faces outward.
def mk(A, B):
    L = hypot(B[0] - A[0], B[1] - A[1])
    ux, uz = (B[0] - A[0]) / L, (B[1] - A[1]) / L
    cx, cz = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2

    def M(u, y, d=0.0):
        return (cx + u*ux - d*uz, y, cz + u*uz + d*ux)
    return M, L


def xs(s, x, zhi, zlo):
    """End points of a wall at x facing s*X."""
    return ((x, zhi), (x, zlo)) if s > 0 else ((x, zlo), (x, zhi))


def zs(s, z, xlo, xhi):
    """End points of a wall at z facing s*Z."""
    return ((xlo, z), (xhi, z)) if s > 0 else ((xhi, z), (xlo, z))


def fq(a, M, u0, u1, y0, y1, d, key):
    a.face([M(u0, y0, d), M(u1, y0, d), M(u1, y1, d), M(u0, y1, d)], *key)


def fp(a, M, pts, d, key):
    """Convex polygon of (u, y) points, anticlockwise seen from outside."""
    if len(pts) <= 4:
        a.face([M(u, y, d) for u, y in pts], *key)
    else:
        for k in range(1, len(pts) - 1):
            a.face([M(*pts[0], d), M(*pts[k], d), M(*pts[k + 1], d)], *key)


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


def win(u, y, w, hs, hh, glass, **kw):
    """Arched opening: centre u, sill y, width w, height hs to the springing and hh more to the point."""
    o = dict(u=u, y=y, w=w, hs=hs, hh=hh, glass=glass, depth=-0.3, orders=(), door=False, rev=None, curved=True, far=False)
    o.update(kw)
    return o


def row(n, L, glasses, **kw):
    return [win(((i + 0.5) / n - 0.5) * L, glass=glasses[i % len(glasses)], **kw) for i in range(n)]


def outline(uc, y0, w, hs, hh, curved):
    u0, u1, ys = uc - w/2, uc + w/2, y0 + hs
    if curved:
        return [(u0, y0), (u1, y0), (u1, ys), (uc + 0.3*w, ys + 0.62*hh), (uc, ys + hh), (uc - 0.3*w, ys + 0.62*hh), (u0, ys)]
    return [(u0, y0), (u1, y0), (u1, ys), (uc, ys + hh), (u0, ys)]


def reveal(a, M, P, da, db, key, first):
    n = len(P)
    for i in range(first, n):
        j = (i + 1) % n
        a.face([M(*P[i], da), M(*P[j], da), M(*P[j], db), M(*P[i], db)], *key)


def arch(a, M, o, tone):
    """Fill, reveals, moulded orders and back plane of an arched opening whose bounding rectangle fgrid has cut."""
    uc, y0, w, hs, hh = o['u'], o['y'], o['w'], o['hs'], o['hh']
    P = outline(uc, y0, w, hs, hh, o['curved'])
    n, ya = len(P), y0 + hs + hh
    ap = (n + 1) // 2
    key = tone(y0 + hs + hh / 2)
    for i in range(2, ap):
        fp(a, M, [(uc + w/2, ya), P[i + 1], P[i]], 0, key)
    for i in range(ap, n - 1):
        fp(a, M, [(uc - w/2, ya), P[i + 1], P[i]], 0, key)
    rev, d0, first = o['rev'] or key, 0.0, 1 if o['door'] else 0
    for w2, d2, k2 in o['orders']:
        reveal(a, M, P, d0, d2, rev, first)
        P2 = outline(uc, y0, w2, hs, hh * w2 / w, o['curved'])
        for i in range(1, n):
            j = (i + 1) % n
            a.face([M(*P[i], d2), M(*P[j], d2), M(*P2[j], d2), M(*P2[i], d2)], *k2)
        P, d0, rev = P2, d2, k2
    reveal(a, M, P, d0, o['depth'], rev, first)
    if o['glass']:
        fp(a, M, P, o['depth'], o['glass'])
    if o.get('tracery') and o['curved']:
        # louvre slats near the back, then a stone mullion forking to the arch; every bar ends on a reveal
        u0, u1, ys, dl, dt = uc - w/2, uc + w/2, y0 + hs, o['depth'] + 0.10, -0.14
        for f in (0.22, 0.50, 0.78):
            fq(a, M, u0, u1, y0 + f*hs - 0.09, y0 + f*hs + 0.09, dl, LK)
        fq(a, M, uc - 0.08, uc + 0.08, y0, ys, dt, HK)
        for sg in (-1, 1):
            e = (uc + sg*0.3*w, ys + 0.62*hh)
            pts = [(uc, ys - 0.16), (uc, ys + 0.10), (e[0], e[1] + 0.02), (e[0] + sg*0.02, e[1] - 0.20)]
            fp(a, M, pts[::-1] if sg > 0 else pts, dt, HK)


def panel(a, M, o):
    """Shallow rectangular sunk panel whose rectangle fgrid has cut: four returns and a back."""
    u0, u1, y0, y1 = o['u'] - o['w']/2, o['u'] + o['w']/2, o['y'], o['y'] + o['hs'] + o['hh']
    P = [(u0, y0), (u1, y0), (u1, y1), (u0, y1)]
    reveal(a, M, P, 0.0, o['depth'], o['rev'], 0)
    fp(a, M, P, o['depth'], o['glass'])


def overlay(a, M, o, d=0.06):
    if not o['glass']:
        return
    u0, u1, ys = o['u'] - o['w']/2, o['u'] + o['w']/2, o['y'] + o['hs']
    fq(a, M, u0, u1, o['y'], ys, d, o['glass'])
    fp(a, M, [(u0, ys), (u1, ys), (o['u'], ys + o['hh'])], d, o['glass'])


def wall(a, A, B, y0, y1, wins, lod, tone, breaks=(), cut=False):
    """One wall from A to B. LOD 0 cuts and recesses its openings, LOD 1 lays them on as lights,
    LOD 2 keeps only those marked far. cut=True recesses them (plainly) at LOD 1 too, so nothing stands proud."""
    M, L = mk(A, B)
    ys = sorted({y0, y1} | {b for b in breaks if y0 < b < y1})
    if lod == 1 and cut:
        wins = [dict(o, curved=False, orders=()) for o in wins if not o.get('rect')]
    if (lod == 0 or (lod == 1 and cut)) and wins:
        fgrid(a, M, -L/2, L/2, ys, [(o['u'] - o['w']/2, o['u'] + o['w']/2, o['y'], o['y'] + o['hs'] + o['hh']) for o in wins], tone)
        for o in wins:
            if o.get('rect'):
                panel(a, M, o)
            else:
                arch(a, M, o, tone)
    else:
        for ya, yb in zip(ys, ys[1:]):
            fq(a, M, -L/2, L/2, ya, yb, 0, tone((ya + yb) / 2))
        for o in wins:
            if (lod == 1 or o['far']) and not o.get('rect'):
                overlay(a, M, o)
    return M, L


def band3(a, cx, cz, h, y0, y1, p, key):
    """String course on the two sides and the back of a tower only: nothing stands forward of its +Z face."""
    block(a, cx + h, cx + h + p, y0, y1, cz - h - p, cz + h, *key, skip='l')
    block(a, cx - h - p, cx - h, y0, y1, cz - h - p, cz + h, *key, skip='r')
    block(a, cx - h, cx + h, y0, y1, cz - h - p, cz - h, *key, skip='flr')


def butt(a, M, u, y0, y1, w, d, key, cap):
    """Buttress with a weathered slope back to the wall."""
    ul, ur, ys = u - w/2, u + w/2, y1 - 0.9
    fq(a, M, ul, ur, y0, ys, d, key)
    a.face([M(ul, y0, 0), M(ul, y0, d), M(ul, ys, d), M(ul, y1, 0)], *key)
    a.face([M(ur, y0, d), M(ur, y0, 0), M(ur, y1, 0), M(ur, ys, d)], *key)
    a.face([M(ul, ys, d), M(ur, ys, d), M(ur, y1, 0), M(ul, y1, 0)], *cap)


def crag(a, M, yb, prof, key):
    """Broken wall head: from the level yb up to a ragged profile of (u, y) points."""
    for (ua, ya), (ub, yc) in zip(prof, prof[1:]):
        a.face([M(ua, yb), M(ub, yb), M(ub, yc), M(ua, ya)], *key)


def band(a, cx, cz, h, y0, y1, p, key):
    """String course round a square tower."""
    lathe(a, [(y0 - 0.12, sq4(cx, cz, h)), (y0, sq4(cx, cz, h + p)), (y1, sq4(cx, cz, h + p)), (y1 + 0.12, sq4(cx, cz, h))], [key, key, key])


def pinnacle(a, cx, cz, h, y0, y1, y2, key, cap, lod):
    if lod == 0:
        block(a, cx - h, cx + h, y0, y1, cz - h, cz + h, *key, skip='tu')
        lathe(a, [(y1, sq4(cx, cz, h + 0.08)), (y2, sq4(cx, cz, 0.02))], [cap])
    else:
        lathe(a, [(y0, sq4(cx, cz, h)), (y2, sq4(cx, cz, 0.02))], [cap])


def spire(a, cx, cz, y0, r0, yt, bands, key, bkey, n=8):
    """Octagonal spire with decorative bands [(ya, yb)] in a second tone."""
    ys = [y0] + [v for b in bands for v in b] + [yt - 0.03]
    r = lambda y: r0 * (yt - y) / (yt - y0)
    cols = [bkey if any(b[0] <= (ya + yb) / 2 <= b[1] for b in bands) else key for ya, yb in zip(ys, ys[1:])]
    lathe(a, [(y, circ(cx, cz, r(y), n)) for y in ys], cols)


def finial(a, cx, cz, y, h):
    a.tube((cx, y - 0.6, cz), (cx, y + 0.55*h, cz), 0.13, GOLD, 'metal', sides=4)
    lathe(a, [(y + 0.55*h, circ(cx, cz, 0.06, 4)), (y + 0.78*h, circ(cx, cz, 0.30, 4)), (y + h, circ(cx, cz, 0.02, 4))],
          [(GOLD, 'metal'), (GOLD, 'metal')])


def lucarne(a, cx, cz, phi, rf, y0, w, h, back, key):
    """Little gabled spire light on the facet facing the angle phi, its front rf out from the axis."""
    nx, nz = cos(phi), sin(phi)
    ox, oz = cx + nx*rf, cz + nz*rf
    M, _ = mk((ox - nz, oz + nx), (ox + nz, oz - nx))
    ye, ya, hw = y0 + 0.6*h, y0 + h, w / 2
    fp(a, M, [(-hw, y0), (hw, y0), (hw, ye), (0, ya), (-hw, ye)], 0, key)
    a.face([M(-hw, y0, -back), M(-hw, y0, 0), M(-hw, ye, 0), M(-hw, ye, -back)], *key)
    a.face([M(hw, y0, 0), M(hw, y0, -back), M(hw, ye, -back), M(hw, ye, 0)], *key)
    ref = M(0, y0, -back / 2)
    out(a, [M(-hw, ye, 0), M(0, ya, 0), M(0, ya, -back), M(-hw, ye, -back)], ref, *JBK)
    out(a, [M(hw, ye, 0), M(0, ya, 0), M(0, ya, -back), M(hw, ye, -back)], ref, *JBK)
    overlay(a, M, win(0, y0 + 0.15*h, 0.4*w, 0.33*h, 0.25*h, LK), 0.05)


def rose(a, M, uc, yc, r, lod):
    """Rose window: a freestone ring standing off the wall, alternating lights inside, a boss at the heart."""
    n = 12 if lod == 0 else 8
    ri, df, dg = 0.8*r, 0.18, 0.04
    O = [(uc + r*cos(tau*k/n), yc + r*sin(tau*k/n)) for k in range(n)]
    I = [(uc + ri*cos(tau*k/n), yc + ri*sin(tau*k/n)) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        a.face([M(*O[k], df), M(*O[j], df), M(*I[j], df), M(*I[k], df)], *HK)
        a.face([M(uc, yc, dg), M(*I[k], dg), M(*I[j], dg)], *((BL1, GAR, BL2, GAR)[k % 4]))
        if lod == 0:
            a.face([M(*O[k], 0), M(*O[j], 0), M(*O[j], df), M(*O[k], df)], *HK)
            a.face([M(*I[k], df), M(*I[j], df), M(*I[j], dg), M(*I[k], dg)], *HK)
            b0 = (uc + 0.25*r*cos(tau*k/n), yc + 0.25*r*sin(tau*k/n))
            b1 = (uc + 0.25*r*cos(tau*j/n), yc + 0.25*r*sin(tau*j/n))
            a.face([M(uc, yc, 0.16), M(*b0, dg), M(*b1, dg)], *HK)


# ----------------------------------------------------------------------------
# three_spires · 27 across X (transept buttresses), z -24.4 to 24.5, west front to +Z, 46.0 to the central finial
# Central spire on (0, -3); west towers on (+-6.5, 21.5), finials at 32.4.
# ----------------------------------------------------------------------------
PL, NW, AW, EAVE, TOP = -1.7, 4.2, 8.2, 15.0, 20.5
WF, TZ0, CR0, CR1, CHE = 24.0, 18.5, 1.5, -7.5, -19.5


def stone(y):
    return GDK if y < 0.6 else GK


def cwall(a, A, B, y0, y1, wins, lod):
    return wall(a, A, B, y0, y1, wins, lod, stone, breaks=(0.6,))


def three_spires(a, lod):
    if lod == 2:
        return spires_far(a)
    near = lod == 0
    for s in (1, -1):
        # nave aisle with buttresses and a lean-to roof, clerestory above it
        M, L = cwall(a, *xs(s, s*AW, TZ0, 0.5), PL, 7.5, row(4, 18, (BL1, GAR, BL2, BL1), y=2.2, w=1.3, hs=2.8, hh=1.3), lod)
        for u in (-4.5, 0.0, 4.5):
            butt(a, M, u, PL, 6.9, 0.7, 0.8, GK, HK)
        out(a, [(s*8.5, 7.3, TZ0), (s*8.5, 7.3, 0.5), (s*NW, 10.5, 0.5), (s*NW, 10.5, TZ0)], (s*6, 0, 9), *SK)
        cwall(a, *xs(s, s*NW, TZ0, CR0), 10.5, EAVE, row(4, 17, (BL2, BL1, LIT, BL1), y=11.2, w=1.1, hs=1.9, hh=1.0), lod)
        # nave and choir roofs with dark ridges
        for z0, z1 in ((WF, CR0), (CR1, CHE)):
            ref = (0, 10, (z0 + z1) / 2)
            out(a, [(s*4.55, 14.7, z0), (s*4.55, 14.7, z1), (0, TOP, z1), (0, TOP, z0)], ref, *SK)
            if near:
                out(a, [(s*0.4, TOP - 0.38, z0), (s*0.4, TOP - 0.38, z1), (0, TOP + 0.22, z1), (0, TOP + 0.22, z0)], ref, *RK)

        # west tower
        tx, tz = s*6.5, 21.5
        door = win(0, 0, 1.6, 2.4, 1.1, DK, door=True, orders=[(1.2, -0.25, HK)], depth=-0.5)
        lanc = win(0, 5.8, 1.1, 2.6, 1.2, BL1 if s > 0 else BL2)
        belf = win(0, 13.4, 1.5, 3.0, 1.4, BELF, depth=-0.4, tracery=True)
        # paired sunk vertical returns flanking the lancet and the belfry light (LOD 0)
        pair = [win(su*1.95, y, 0.5, hgt, 0.0, QK, rect=True, rev=QK, depth=-0.18) for su in (-1, 1) for y, hgt in ((4.6, 5.6), (12.9, 5.4))]
        # the front is cut at LOD 1 as well, so no light stands forward of z = 24.5
        wall(a, *zs(1, 24.5, tx - 3, tx + 3), PL, 20, [door, lanc, belf] + pair, lod, stone, breaks=(0.6,), cut=True)
        cwall(a, *xs(s, tx + s*3, 24.5, TZ0), PL, 20, [lanc, belf] + (pair if near else []), lod)
        cwall(a, *zs(-1, TZ0, tx - 3, tx + 3), PL, 20, [belf], lod)
        cwall(a, *xs(-s, tx - s*3, 24.5, TZ0), PL, 20, [], lod)
        qt(a, tx - 3, tx + 3, 19.95, TZ0, 24.5, *SK)
        band3(a, tx, tz, 3.0, 19.3, 19.7, 0.15, HK)
        if near:
            band3(a, tx, tz, 3.0, 12.3, 12.6, 0.12, HK)
            for ox, oz in ((s, 1), (-s, 1), (s, -1)):                                          # stepped pale corner piers
                kx, kz = tx + ox*3, tz + oz*3
                for hp, off, ya, yb in ((0.55, 0.25, PL, 10.5), (0.40, 0.28, 10.5, 19.3)):
                    za, zb = kz - oz*off - hp, kz - oz*off + hp
                    if oz > 0:                                                                 # front piers stop flush at z = 24.5
                        zb = 24.5
                    block(a, kx - ox*off - hp, kx - ox*off + hp, ya, yb, za, zb, *QK, skip=('u' if ya == PL else 'tu') + ('f' if oz > 0 else ''))
        for ox in (-1, 1):
            for oz in (-1, 1):
                pinnacle(a, tx + ox*2.4, tz + oz*2.4, 0.5, 20, 21.6, 23.5, HK, JK, lod)
        spire(a, tx, tz, 20, 2.9, 31.2, [(23.2, 23.8), (27.0, 27.4)], JK, JBK)
        if near:
            for k in range(4):
                lucarne(a, tx, tz, k*pi/2, 2.9*cos(pi/8) + 0.12, 20.3, 1.1, 2.1, 1.5, JK)
        finial(a, tx, tz, 31.2, 1.2)

        # transept: end wall with three lancets under a gable, side walls, cross roof
        M, L = cwall(a, *xs(s, s*12.6, 0.5, -6.5), PL, EAVE,
                     [win(-2.2, 4.0, 1.1, 4.6, 1.6, BL1), win(0, 4.0, 1.5, 6.0, 2.0, GAR, far=True), win(2.2, 4.0, 1.1, 4.6, 1.6, BL2)], lod)
        fp(a, M, [(-3.5, EAVE), (3.5, EAVE), (0, 20.0)], 0, GK)
        for u in (-3.1, 3.1):
            butt(a, M, u, PL, 11.0, 0.7, 0.9, GK, HK)
        cwall(a, *zs(1, 0.5, s*4.5 if s > 0 else s*12.6, s*12.6 if s > 0 else s*4.5), PL, EAVE, [win(s*2.0, 3.0, 1.2, 4.0, 1.6, BL2)], lod)
        cwall(a, *zs(-1, -6.5, s*4.5 if s > 0 else s*12.6, s*12.6 if s > 0 else s*4.5), PL, EAVE, [win(-s*2.0, 3.0, 1.2, 4.0, 1.6, BL1)], lod)
        ref = (s*9, 10, -3)
        for ze in (0.85, -6.85):
            out(a, [(s*4.5, 14.7, ze), (s*12.9, 14.7, ze), (s*12.9, 20.0, -3), (s*4.5, 20.0, -3)], ref, *SK)
        if near:
            for ze in (-2.6, -3.4):
                out(a, [(s*4.5, 19.62, ze), (s*12.9, 19.62, ze), (s*12.9, 20.22, -3), (s*4.5, 20.22, -3)], ref, *RK)

        # choir: clerestory, low aisle with its own lean-to
        cwall(a, *xs(s, s*NW, CR1, CHE), PL, EAVE, row(3, 12, (GAR, BL1, BL2), y=10.6, w=1.1, hs=2.2, hh=1.1), lod)
        M, L = cwall(a, *xs(s, s*7.4, -6.5, -17.5), PL, 7.0, row(2, 11, (BL2, GAR), y=2.0, w=1.2, hs=2.6, hh=1.2), lod)
        butt(a, M, 0.0, PL, 6.4, 0.7, 0.8, GK, HK)
        cwall(a, *zs(-1, -17.5, s*NW if s > 0 else s*7.4, s*7.4 if s > 0 else s*NW), PL, 7.0, [], lod)
        out(a, [(s*7.7, 6.8, -6.5), (s*7.7, 6.8, -17.8), (s*NW, 9.6, -17.8), (s*NW, 9.6, -6.5)], (s*6, 0, -12), *SK)

    # west front between the towers: layered doorway, rose, gable and cross
    door = win(0, 0, 3.4, 3.4, 2.3, DK, door=True, orders=[(2.7, -0.35, HK), (2.0, -0.7, GDK)], depth=-1.0, far=True)
    M, L = cwall(a, (-3.5, WF), (3.5, WF), PL, EAVE, [door], lod)
    fq(a, M, -3.5, 3.5, EAVE, 15.9, 0, GK)
    fp(a, M, [(-3.5, 15.9), (3.5, 15.9), (0, TOP)], 0, GK)
    rose(a, M, 0, 11.2, 2.3, lod)
    block(a, -2.6, 2.6, PL, 0.0, WF, 24.5, *GDK, skip='bu')
    if near:
        overlay(a, M, win(0, 16.4, 0.8, 1.2, 0.8, LK))
        a.beam((0, TOP - 0.2, WF - 0.12), (0, 22.3, WF - 0.12), 0.18, HONEY, 'stone')
        a.beam((-0.55, 21.6, WF - 0.12), (0.55, 21.6, WF - 0.12), 0.18, HONEY, 'stone')
        a.beam((0, TOP - 0.2, CHE), (0, 21.9, CHE), 0.16, HONEY, 'stone')
        a.beam((-0.45, 21.3, CHE), (0.45, 21.3, CHE), 0.16, HONEY, 'stone')

    # crossing tower and the great spire
    cz = -3.0
    faces = [((-4.5, CR0), (4.5, CR0)), ((4.5, CR0), (4.5, CR1)), ((4.5, CR1), (-4.5, CR1)), ((-4.5, CR1), (-4.5, CR0))]
    for A, B in faces:
        wall(a, A, B, 14.0, 27.0, [win(-1.9, 21.4, 1.3, 2.5, 1.3, BELF, depth=-0.4, tracery=True), win(1.9, 21.4, 1.3, 2.5, 1.3, BELF, depth=-0.4, tracery=True)], lod, lambda y: GK)
    qt(a, -4.5, 4.5, 26.9, CR1, CR0, *SK)
    band(a, 0, cz, 4.5, 26.2, 26.6, 0.18, HK)
    if near:
        band(a, 0, cz, 4.5, 20.8, 21.1, 0.14, HK)
        for ox in (-1, 1):
            for oz in (-1, 1):
                kx, kz = ox*4.5, cz + oz*4.5
                block(a, kx - ox*0.30 - 0.45, kx - ox*0.30 + 0.45, 15.0, 26.2, kz - oz*0.30 - 0.45, kz - oz*0.30 + 0.45, *QK, skip='tu')
    for ox in (-1, 1):
        for oz in (-1, 1):
            pinnacle(a, ox*3.8, cz + oz*3.8, 0.6, 27.0, 28.6, 31.4, HK, JK, lod)
    spire(a, 0, cz, 27.0, 3.3, 44.4, [(30.4, 31.0), (35.4, 35.9), (39.8, 40.2)], JK, JBK)
    for k in range(4):
        lucarne(a, 0, cz, k*pi/2, 3.3*cos(pi/8) + 0.12, 27.3, 1.5, 2.8, 1.8, JK)
        if near:
            lucarne(a, 0, cz, (k + 0.5)*pi/2, 2.35*cos(pi/8) + 0.10, 32.0, 1.0, 2.0, 1.3, JK)
    finial(a, 0, cz, 44.4, 1.6)

    # polygonal east end: three faces, tall lights, buttresses, faceted roof
    P = [(NW, CHE), (2.2, -23.6), (-2.2, -23.6), (-NW, CHE)]
    for i, g in enumerate((BL1, GAR, BL2)):
        M, L = cwall(a, P[i], P[i + 1], PL, EAVE, [win(0, 5.0, 1.3, 5.6, 1.9, g, far=(i == 1))], lod)
        for u in ((L/2 - 0.5,) if i == 0 else (-L/2 + 0.5,) if i == 2 else (-1.75, 1.75)):
            butt(a, M, u, PL, 12.0, 0.6, 0.8, GK, HK)
    E = [(4.55, 14.7, CHE), (2.4, 14.7, -23.9), (-2.4, 14.7, -23.9), (-4.55, 14.7, CHE)]
    for i in range(3):
        out(a, [E[i], E[i + 1], (0, TOP, CHE)], (0, 10, -21), *SK)


def spires_far(a):
    """LOD 2: masses, roofs and the three spires only."""
    for s in (1, -1):
        tx, tz = s*6.5, 21.5
        block(a, tx - 3, tx + 3, PL, 20, TZ0, 24.5, *GK, skip='tu')
        spire(a, tx, tz, 20, 2.9, 31.2, [], JK, JBK, n=6)
        block(a, s*NW, s*AW, PL, 7.5, 0.5, TZ0, *GK, skip='tufb' + ('l' if s > 0 else 'r'))
        out(a, [(s*8.5, 7.3, TZ0), (s*8.5, 7.3, 0.5), (s*NW, 10.5, 0.5), (s*NW, 10.5, TZ0)], (s*6, 0, 9), *SK)
        (qr if s > 0 else ql)(a, s*NW, 10.5, EAVE, CR0, TZ0, *GK)
        (qr if s > 0 else ql)(a, s*NW, PL, EAVE, CHE, CR1, *GK)
        for z0, z1 in ((WF, CR0), (CR1, CHE)):
            out(a, [(s*4.55, 14.7, z0), (s*4.55, 14.7, z1), (0, TOP, z1), (0, TOP, z0)], (0, 10, (z0 + z1) / 2), *SK)
        M, L = wall(a, *xs(s, s*12.6, 0.5, -6.5), PL, EAVE, [win(0, 4.0, 1.5, 6.0, 2.0, GAR, far=True)], 2, lambda y: GK)
        fp(a, M, [(-3.5, EAVE), (3.5, EAVE), (0, 20.0)], 0, GK)
        block(a, s*4.5, s*12.6, PL, EAVE, -6.5, 0.5, *GK, skip='tulr')
        for ze in (0.85, -6.85):
            out(a, [(s*4.5, 14.7, ze), (s*12.9, 14.7, ze), (s*12.9, 20.0, -3), (s*4.5, 20.0, -3)], (s*9, 10, -3), *SK)
    M, L = wall(a, (-3.5, WF), (3.5, WF), PL, 15.9, [win(0, 0, 3.4, 3.4, 2.3, DK, far=True)], 2, lambda y: GK)
    fp(a, M, [(-3.5, 15.9), (3.5, 15.9), (0, TOP)], 0, GK)
    fp(a, M, [(-1.6, 11.2), (0, 9.6), (1.6, 11.2), (0, 12.8)], 0.06, BL1)
    block(a, -4.5, 4.5, 14.0, 27.0, CR1, CR0, *GK, skip='tu')
    spire(a, 0, -3.0, 27.0, 3.3, 44.4, [(30.4, 31.0), (35.4, 35.9)], JK, JBK)
    a.beam((0, 44.2, -3.0), (0, 46.0, -3.0), 0.3, GOLD, 'metal')
    P = [(NW, CHE), (2.2, -23.6), (-2.2, -23.6), (-NW, CHE)]
    E = [(4.55, 14.7, CHE), (2.4, 14.7, -23.9), (-2.4, 14.7, -23.9), (-4.55, 14.7, CHE)]
    for i in range(3):
        wall(a, P[i], P[i + 1], PL, EAVE, [], 2, lambda y: GK)
        out(a, [E[i], E[i + 1], (0, TOP, CHE)], (0, 10, -21), *SK)


# ----------------------------------------------------------------------------
# wheal · ruined engine house x -4.6..2.6, z -4.5..2.5, roof ridge 12.3; boiler-house ruin to -X;
# wheel pier to +X carrying the part 'drum': hub centre (5.8, 3.4, 1.6), axle along Z, radius 2.5
# Label: plain front wall (z = 2.5) left of the door, x -4.3..-0.7, y 0.6..4.0.
# ----------------------------------------------------------------------------
DRUM = (5.8, 3.4, 1.6)
WHEAL_LABEL = (-2.5, 2.2, 2.5)


def rubble(y):
    return (SOOT, 'stone') if y > 6.0 else (RUB, 'stone')


def wwall(a, A, B, y0, y1, wins, lod):
    return wall(a, A, B, y0, y1, wins, lod, rubble, breaks=(6.0,))


def hole(u, y, w, hs, hh, **kw):
    return win(u, y, w, hs, hh, VK, rev=OK_, depth=-0.8, far=True, **kw)


def drum(a, lod):
    cx, cy = DRUM[0], DRUM[1]
    n = (16, 10, 8)[lod]
    z0, z1, ro, ri = 1.45, 1.75, 2.5, 2.28

    def P(r, t, z):
        return (cx + r*cos(t), cy + r*sin(t), z)

    for k in range(n):                                                                        # rim
        t0, t1 = tau*k/n, tau*(k + 1)/n
        a.face([P(ri, t0, z1), P(ro, t0, z1), P(ro, t1, z1), P(ri, t1, z1)], *IK)
        if lod < 2:
            a.face([P(ro, t0, z0), P(ro, t1, z0), P(ro, t1, z1), P(ro, t0, z1)], *IK)
            a.face([P(ri, t1, z0), P(ro, t1, z0), P(ro, t0, z0), P(ri, t0, z0)], *IK)
        if lod == 0:
            a.face([P(ri, t1, z0), P(ri, t0, z0), P(ri, t0, z1), P(ri, t1, z1)], OIL, 'metal')
    m = (8, 6, 4)[lod]                                                                        # spokes from inside the hub into the rim
    off = (pi/8, 0.0, pi/4)[lod]
    for i in range(m):
        t = off + tau*i/m
        if lod < 2:
            a.beam(P(0.30, t, 1.6), P(2.33, t, 1.6), 0.14, IRON, 'metal', depth=0.12)
        else:
            a.face([P(0.30, t - 0.3, 1.6), P(2.30, t - 0.045, 1.6), P(2.30, t + 0.045, 1.6), P(0.30, t + 0.3, 1.6)], *IK)
    a.tube((cx, cy, 1.35), (cx, cy, 1.85), 0.45, IRON, 'metal', sides=(8, 6, 4)[lod])        # hub on the axle
    a.tube((cx, cy, 1.05), (cx, cy, 2.60), 0.14, OIL, 'metal', sides=(6, 4, 4)[lod])
    # counterweight cast between the two lowest spokes
    ta, tb = ((-5*pi/8, -3*pi/8), (-2*pi/3, -pi/3), (-0.62*pi, -0.38*pi))[lod]
    tm = (ta + tb) / 2
    for t0, t1 in ((ta, tm), (tm, tb)):
        a.face([P(1.55, t0, z1), P(ri, t0, z1), P(ri, t1, z1), P(1.55, t1, z1)], *XK)
        if lod < 2:
            a.face([P(1.55, t1, z0), P(ri, t1, z0), P(ri, t0, z0), P(1.55, t0, z0)], *XK)
            a.face([P(1.55, t1, z0), P(1.55, t0, z0), P(1.55, t0, z1), P(1.55, t1, z1)], *XK)


def wheal(a, lod):
    near = lod == 0
    X0, X1, Z0, Z1 = -4.6, 2.6, -4.5, 2.5
    # bob wall (front): plug door, tall opening above, broken head
    # At LOD 0 both openings step back through an ochre order before the dark, and the upper one has a sill.
    step = dict(orders=[(1.5, -0.3, OK_)]) if near else {}
    wo = 1.9 if near else 1.5
    M, L = wwall(a, (X0, Z1), (X1, Z1), -1, 7.6,
                 [hole(1.3, 0, wo, 2.5, 0.75 * wo / 1.5, door=True, **step), hole(-0.3, 4.4, wo, 2.1, 0.75 * wo / 1.5, **step)], lod)
    if near:
        block(a, -2.45, -0.15, 4.16, 4.40, Z1, Z1 + 0.20, PALEGRAN, 'stone', skip='b')          # sill, above the label area
        block(a, X0 + 0.18, -0.72, -1, 0.50, Z1, Z1 + 0.14, PALEGRAN, 'stone', skip='bu')       # plinth course, below it
        block(a, 1.32, X1 - 0.18, -1, 0.50, Z1, Z1 + 0.14, PALEGRAN, 'stone', skip='bu')
        for y in (1.2, 2.6):                                                                  # stones bonding the right door jamb
            block(a, 1.26, 1.60, y, y + 0.4, Z1, Z1 + 0.10, PALEGRAN, 'stone', skip='b')
        # broken slate and granite round the foot of the pier, clear of the wheel
        for c, sz, col, mat in (((3.6, 0.10, 3.0), (0.8, 0.35, 0.6), RUB, 'stone'), ((4.5, 0.03, 3.5), (0.9, 0.08, 0.6), SLATE, 'roof'),
                                ((7.2, 0.12, 3.1), (0.7, 0.40, 0.55), PALEGRAN, 'stone'), ((7.9, 0.02, 2.2), (0.6, 0.07, 0.8), SLATE, 'roof'),
                                ((6.3, 0.08, 3.6), (0.55, 0.30, 0.5), SOOT, 'stone'), ((8.05, 0.10, 3.9), (0.5, 0.35, 0.6), RUB, 'stone')):
            a.box(c, sz, col, mat)
    crag(a, M, 7.6, [(-3.6, 7.9), (-2.6, 8.7), (-1.5, 8.2), (-0.6, 9.1), (0.4, 8.4), (1.4, 8.9), (2.4, 7.9), (3.6, 8.1)]
         if lod < 2 else [(-3.6, 8.0), (-0.6, 9.0), (3.6, 8.1)], (SOOT, 'stone'))
    # side walls: two tiers of openings on the wheel side, one on the boiler side; roofed at the back, broken forward
    M, L = wwall(a, *xs(1, X1, Z1, Z0), -1, 7.8, [hole(0.8, 1.2, 1.2, 2.0, 0.6), hole(0.8, 5.0, 1.2, 1.9, 0.6)], lod)
    crag(a, M, 7.8, [(-3.5, 8.1), (-2.6, 8.6), (-1.6, 8.3), (-0.5, 9.6), (3.5, 9.6)], (SOOT, 'stone'))
    M, L = wwall(a, *xs(-1, X0, Z1, Z0), -1, 7.8, [hole(-0.8, 5.0, 1.2, 1.9, 0.6)], lod)
    crag(a, M, 7.8, [(-3.5, 9.6), (0.5, 9.6), (1.6, 8.3), (2.6, 8.6), (3.5, 8.1)], (SOOT, 'stone'))
    # rear gable with one tall narrow opening
    M, L = wwall(a, (X1, Z0), (X0, Z0), -1, 9.6, [hole(0, 1.5, 1.4, 4.6, 0.7)], lod)
    fp(a, M, [(-3.6, 9.6), (3.6, 9.6), (0, 12.2)], 0, (SOOT, 'stone'))
    # the surviving slate roof over the back of the house, an iron tie across its open end
    ref = (-1.0, 5.0, -2.5)
    for x in (X0 - 0.3, X1 + 0.3):
        out(a, [(x, 9.5, -4.8), (x, 9.5, -0.5), (-1.0, 12.3, -0.5), (-1.0, 12.3, -4.8)], ref, *SK)
    if lod < 2:
        a.beam((X0, 9.55, -0.5), (X1, 9.55, -0.5), 0.26, OXIDE, 'metal')
        a.beam((-1.0, 9.6, -0.5), (-1.0, 12.2, -0.5), 0.18, OXIDE, 'metal')
        # rusted bob beam through the upper opening, canopy over the door on two braces
        a.beam((-1.3, 6.1, -2.0), (-1.3, 6.9, 3.6), 0.45, OXIDE, 'metal', depth=0.6)
        a.face([(-0.8, 3.9, 2.5), (-0.8, 3.4, 4.0), (1.4, 3.4, 4.0), (1.4, 3.9, 2.5)], *XK)
        for x in (-0.7, 1.3):
            a.beam((x, 2.9, 2.5), (x, 3.38, 3.9), 0.08, IRON, 'metal')
    # boiler-house ruin: three low broken walls and the old boiler
    for A, B, prof in (((-8.4, 1.0), (X0, 1.0), [(-1.9, 3.1), (-1.0, 2.6), (0.0, 3.4), (1.0, 2.5), (1.9, 3.6)]),
                       ((-8.4, -4.0), (-8.4, 1.0), [(-2.5, 3.0), (-1.2, 2.4), (0.0, 3.2), (1.3, 2.5), (2.5, 3.1)]),
                       ((X0, -4.0), (-8.4, -4.0), [(-1.9, 3.3), (-0.8, 2.5), (0.4, 3.0), (1.9, 2.4)])):
        M, L = wwall(a, A, B, -1, 2.2, [], lod)
        crag(a, M, 2.2, prof if lod < 2 else [prof[0], prof[-1]], (RUB, 'stone'))
    if lod < 2:
        a.tube((-6.5, 0.95, -3.4), (-6.5, 0.95, 0.4), 0.95, OXIDE, 'metal', sides=8 if near else 6)
    # wheel pier with an ochre cap, bearing blocks, iron A-frame in front of the wheel
    block(a, X1, 8.2, -1, 4.1, 0.1, 1.0, RUB, 'stone', skip='ul')
    block(a, X1, 8.3, 4.1, 4.35, 0.0, 1.1, OCHRE, 'stone', skip='l' if near else 'lu')
    block(a, 5.45, 6.15, 3.05, 3.75, 1.0, 1.25, IRON, 'metal', skip='b')
    block(a, 5.5, 6.1, 3.1, 3.7, 2.3, 2.6, IRON, 'metal')
    for sx in (-1, 1):
        a.beam((5.8 + sx*1.5, -1.0, 2.45), (5.8 + sx*0.1, 3.3, 2.45), 0.18, IRON, 'metal')
    if lod < 2:
        a.beam((4.95, 1.0, 2.45), (6.65, 1.0, 2.45), 0.12, IRON, 'metal')
    if near:
        # ochre corner returns up the front of the house, fallen stones by the boiler house
        for x in (X0, X1):
            block(a, x - 0.18, x + 0.18, -1, 7.6, Z1 - 0.18, Z1 + 0.18, OCHRE, 'stone', skip='u')
        for c, sz, col in (((-6.9, 0.18, 2.3), (0.9, 0.5, 0.6), RUB), ((-5.6, 0.12, 3.2), (0.6, 0.4, 0.7), SOOT),
                           ((-7.7, 0.10, 3.4), (0.5, 0.3, 0.4), RUB), ((-6.2, 0.10, 4.1), (0.7, 0.3, 0.5), OCHRE),
                           ((-3.9, 0.15, 3.4), (0.6, 0.45, 0.5), SOOT), ((-5.0, 0.08, 2.0), (0.45, 0.3, 0.45), RUB)):
            a.box(c, sz, col, 'stone')
    a.part('drum', DRUM)
    drum(a, lod)
    a.part('body', (0, 0, 0))


MODELS = [('three_spires', three_spires), ('wheal', wheal)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1, 2):
            a.asset(name, lod)
            fn(a, lod)
