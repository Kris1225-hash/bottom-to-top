"""Bottom to Top · group 7 · roadside stops: tape, callbox, relay, postcard, service, chapel.

Game axes: +X right, +Y up, +Z towards the viewer. Origin on the ground at the
footprint centre. Every model is one static 'body'. The renderer draws both
sides of each polygon, so layers are separated by at least 12 mm and thin
straps and rails are single skins.
"""
from math import cos, sin, pi, tau

INK, IRON, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x15191E, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
GLASS, SMOKE, FASCIA, CREAM, WARM = 0x234457, 0x4A545C, 0x16241F, 0xF4EFE2, 0xE9C27A
AMBER, MUSTARD, RED, SCARLET, OXIDE = 0xF4A12C, 0xE0902A, 0xD8422A, 0xC8281E, 0x984F3A
TEAL, TEALLT, SEAGREEN, GREEN, TAN, TIMBER, PINE = 0x16495D, 0x398D8A, 0x2F7F78, 0x7BE08A, 0xB98562, 0x2E241E, 0x8A6A48
BRASS, CONCRETE, BUFF = 0xC9A24A, 0xDDDDCF, 0xD9C08A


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


def lathe(a, levels, cols, top=None, bottom=None):
    """Stack of plan outlines, (y, [(x, z)...]) from the bottom up, each with its +X side heading to +Z first."""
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


def sq8(cx, cz, hx, hz, c):
    return [(cx + hx, cz - hz + c), (cx + hx, cz + hz - c), (cx + hx - c, cz + hz), (cx - hx + c, cz + hz),
            (cx - hx, cz + hz - c), (cx - hx, cz - hz + c), (cx - hx + c, cz - hz), (cx + hx - c, cz - hz)]


def sq4(cx, cz, hx, hz):
    return [(cx + hx, cz - hz), (cx + hx, cz + hz), (cx - hx, cz + hz), (cx - hx, cz - hz)]


def circ(cx, cz, r, n):
    return [(cx + r*cos(tau*(k + 0.5)/n), cz + r*sin(tau*(k + 0.5)/n)) for k in range(n)]


# Wall frames: author a wall in (u along the wall, y up, d outward) and place it on any side of a building.
def frame(kind, off):
    if kind == 'f':
        return lambda u, y, d=0.0: (u, y, off + d)
    if kind == 'b':
        return lambda u, y, d=0.0: (-u, y, -off - d)
    if kind == 'r':
        return lambda u, y, d=0.0: (off + d, y, -u)
    return lambda u, y, d=0.0: (-off - d, y, u)


def fq(a, M, u0, u1, y0, y1, d, c, m='matte'):
    a.face([M(u0, y0, d), M(u1, y0, d), M(u1, y1, d), M(u0, y1, d)], c, m)


def fp(a, M, pts, d, c, m='matte'):
    a.face([M(u, y, d) for u, y in pts], c, m)


def fbox(a, M, u0, u1, y0, y1, d0, d1, c, m='matte', skip=''):
    """Box standing on a wall frame from depth d0 to d1; skip any of f l r t u."""
    if 'f' not in skip: fq(a, M, u0, u1, y0, y1, d1, c, m)
    if 'l' not in skip: a.face([M(u0, y0, d0), M(u0, y0, d1), M(u0, y1, d1), M(u0, y1, d0)], c, m)
    if 'r' not in skip: a.face([M(u1, y0, d1), M(u1, y0, d0), M(u1, y1, d0), M(u1, y1, d1)], c, m)
    if 't' not in skip: a.face([M(u0, y1, d0), M(u0, y1, d1), M(u1, y1, d1), M(u1, y1, d0)], c, m)
    if 'u' not in skip: a.face([M(u0, y0, d0), M(u1, y0, d0), M(u1, y0, d1), M(u0, y0, d1)], c, m)


def fgrid(a, M, u0, u1, ys, ops, tone):
    """Wall cut round rectangular openings (u0, u1, y0, y1). ys: bottom, colour breaks, top. tone(y) -> (colour, material)."""
    cuts = sorted(set(ys) | {v for o in ops for v in (o[2], o[3])})
    for ya, yb in zip(cuts, cuts[1:]):
        ym, cur = (ya + yb) / 2, u0
        for o in sorted(o for o in ops if o[2] < ym < o[3]):
            if o[0] > cur + 1e-6:
                fq(a, M, cur, o[0], ya, yb, 0, *tone(ym))
            cur = o[1]
        if cur < u1 - 1e-6:
            fq(a, M, cur, u1, ya, yb, 0, *tone(ym))


def recess(a, M, o, r, rev, back):
    """Reveals and back plane of a rectangular opening o cut by fgrid."""
    u0, u1, y0, y1 = o
    a.face([M(u0, y0, 0), M(u0, y0, -r), M(u0, y1, -r), M(u0, y1, 0)], *rev)
    a.face([M(u1, y0, -r), M(u1, y0, 0), M(u1, y1, 0), M(u1, y1, -r)], *rev)
    a.face([M(u0, y1, -r), M(u1, y1, -r), M(u1, y1, 0), M(u0, y1, 0)], *rev)
    a.face([M(u0, y0, 0), M(u1, y0, 0), M(u1, y0, -r), M(u0, y0, -r)], *rev)
    if back:
        fq(a, M, u0, u1, y0, y1, -r, *back)


def record(a, x, y, z, r, sides, back=False):
    """The Tide mark: black disc with an amber label, on a face at z. back=True faces -Z."""
    s = -1 if back else 1
    a.tube((x, y, z), (x, y, z + s*0.012), r, INK, 'paint', sides=sides)
    a.tube((x, y, z + s*0.012), (x, y, z + s*0.024), r * 0.38, AMBER, 'paint', sides=max(6, sides - 4))


# ----------------------------------------------------------------------------
# tape · open-reel recorder in a mustard case on a battered freight crate · 1.1 x 0.88 footprint
# Crate top y=0.78, case body 0.78-1.02 (0.86 wide), controls at y=1.04, lid stands open at the back.
# ----------------------------------------------------------------------------
TAPE_LABEL = (0.0, 0.405, 0.455)              # front of the crate, middle slat; 0.50 wide x 0.10 high


def tape(a, lod):
    CASE = (MUSTARD, 'paint')
    if lod == 1:
        block(a, -0.55, 0.55, 0, 0.78, -0.44, 0.44, PINE, skip='u')
        for y in (0.20, 0.40, 0.60):
            qf(a, -0.48, 0.48, y - 0.008, y + 0.008, 0.455, DARK)
        block(a, -0.43, 0.43, 0.78, 1.02, -0.25, 0.25, *CASE, skip='u')
        block(a, -0.43, 0.43, 1.035, 1.52, -0.30, -0.25, *CASE)
        for cx in (-0.20, 0.20):
            a.tube((cx, 1.02, -0.06), (cx, 1.05, -0.06), 0.13, SMOKE, 'window', sides=6)
        for i, c in enumerate((RED, CREAM, TEALLT, AMBER, CREAM)):
            a.box((-0.24 + 0.12*i, 1.035, 0.19), (0.10, 0.03, 0.09), c, 'paint')
        record(a, 0.28, 0.90, 0.25, 0.075, 6)
        return
    # crate: dark core, five slats a side, corner posts, lid boards, steel corner protectors, stencil strips
    block(a, -0.50, 0.50, 0, 0.74, -0.39, 0.39, DARK, skip='tu')
    for i in range(5):
        y0 = 0.02 + 0.146 * i
        c = PINE if i % 2 == 0 else 0x7A5C3E
        block(a, -0.50, 0.50, y0, y0 + 0.13, 0.405, 0.44, c, skip='blr')
        block(a, -0.50, 0.50, y0, y0 + 0.13, -0.44, -0.405, c, skip='flr')
        block(a, 0.515, 0.55, y0, y0 + 0.13, -0.39, 0.39, c, skip='lfb')
        block(a, -0.55, -0.515, y0, y0 + 0.13, -0.39, 0.39, c, skip='rfb')
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx*0.47, sx*0.55))
            z0, z1 = sorted((sz*0.36, sz*0.455))
            block(a, x0, x1, 0, 0.74, z0, z1, 0x6B5138, skip='tu')
            for y0, y1 in ((0, 0.07), (0.70, 0.778)):
                xa, xb = sorted((sx*0.44, sx*0.565))
                za, zb = sorted((sz*0.33, sz*0.47))
                block(a, xa, xb, y0, y1, za, zb, ZINC, 'metal', skip='u' if y0 == 0 else '')
    block(a, -0.55, 0.55, 0.74, 0.765, -0.44, 0.44, PINE)
    qf(a, -0.25, 0.25, 0.355, 0.455, 0.455, DARK)                                             # stencil strip (label area)
    qf(a, 0.30, 0.44, 0.085, 0.10, 0.455, DARK)
    qf(a, 0.30, 0.44, 0.115, 0.13, 0.455, DARK)
    # case body and open lid, both bevelled
    a.box((0, 0.90, 0), (0.86, 0.24, 0.50), MUSTARD, 'paint', 0.02)
    a.box((0, 1.285, -0.275), (0.86, 0.50, 0.05), MUSTARD, 'paint', 0.015)
    for y in (1.14, 1.28, 1.42):                                                              # embossed ribs inside the lid
        block(a, -0.36, 0.36, y, y + 0.035, -0.25, -0.236, 0xC87E22, 'paint', skip='b')
    # inner lid: navy inset in four bands between and around the ribs (10 mm proud of the lid, behind the rib
    # faces), a cream and an amber wave, a little two-reel line diagram, steel corner caps
    NAVY = 0x1B2F4A
    zn, zm = -0.240, -0.226
    for y0, y1, hw in ((1.070, 1.132, 0.36), (1.183, 1.272, 0.36), (1.323, 1.412, 0.36), (1.463, 1.500, 0.22)):
        qf(a, -hw, hw, y0, y1, zn, NAVY, 'paint')                                             # top band stops short of the catches
    xs = [-0.33 + 0.11 * i for i in range(7)]
    for yc, c, ph in ((1.2275, CREAM, 0), (1.3675, AMBER, 1)):
        for i in range(6):
            ya = yc + (0.022 if (i + ph) % 2 == 0 else -0.022)
            yb = yc - (0.022 if (i + ph) % 2 == 0 else -0.022)
            a.face([(xs[i], ya - 0.009, zm), (xs[i+1], yb - 0.009, zm), (xs[i+1], yb + 0.009, zm), (xs[i], ya + 0.009, zm)], c, 'paint')
    for x in (-0.20, 0.20):
        a.face([(x - 0.024, 1.101, zm), (x, 1.077, zm), (x + 0.024, 1.101, zm), (x, 1.125, zm)], AMBER, 'paint')
    qf(a, -0.165, 0.165, 1.097, 1.105, zm, CREAM, 'paint')
    for sx in (-1, 1):
        x0, x1 = sorted((sx*0.365, sx*0.415))
        block(a, x0, x1, 1.462, 1.520, -0.25, -0.230, SILVER, 'metal', skip='b')
    record(a, 0.0, 1.29, -0.30, 0.16, 12, back=True)
    record(a, 0.28, 0.90, 0.25, 0.075, 10)
    # deck plate, smoked spools with cream hubs, rollers, head block, threaded tape
    block(a, -0.40, 0.40, 1.02, 1.035, -0.22, 0.225, IRON, skip='u')
    for cx in (-0.20, 0.20):
        a.tube((cx, 1.035, -0.06), (cx, 1.055, -0.06), 0.13, SMOKE, 'window', sides=12)
        a.tube((cx, 1.055, -0.06), (cx, 1.068, -0.06), 0.045, CREAM, 'paint', sides=6)
        a.tube((cx, 1.035, -0.06), (cx, 1.05, -0.06), 0.085, 0x5A3A28, 'matte', sides=8, cap=False)
    for cx in (-0.085, 0.085):
        a.tube((cx, 1.035, 0.075), (cx, 1.065, 0.075), 0.016, SILVER, 'metal', sides=6)
    a.box((0, 1.05, 0.10), (0.09, 0.03, 0.05), ZINC, 'metal')
    for p, q in (((-0.31, -0.02), (-0.10, 0.082)), ((-0.07, 0.085), (0.07, 0.085)), ((0.10, 0.082), (0.31, -0.02))):
        a.face([(p[0], 1.04, p[1]), (q[0], 1.04, q[1]), (q[0], 1.058, q[1]), (p[0], 1.058, p[1])], 0x5A3A28)
    # big piano keys, twin VU meters, two knobs
    for i, c in enumerate((RED, CREAM, TEALLT, AMBER, CREAM)):
        a.box((-0.24 + 0.12*i, 1.045, 0.185), (0.10, 0.035, 0.085), c, 'paint', 0.008)
    for cx in (-0.33, 0.33):
        a.box((cx, 1.055, 0.10), (0.11, 0.04, 0.08), ZINC, 'metal')
        qt(a, cx - 0.045, cx + 0.045, 1.090, 0.07, 0.13, WARM, 'lit')
        a.face([(cx - 0.02, 1.104, 0.075), (cx + 0.025, 1.104, 0.125), (cx + 0.031, 1.104, 0.12), (cx - 0.014, 1.104, 0.07)], IRON)
        a.tube((cx, 1.035, 0.19), (cx, 1.065, 0.19), 0.026, SILVER, 'metal', sides=8)
    # reflective catches, lid stays, tan leather handle on steel loops
    for cx in (-0.27, 0.27):
        a.box((cx, 0.985, 0.256), (0.06, 0.055, 0.014), SILVER, 'metal')
        a.box((cx, 1.50, -0.246), (0.06, 0.04, 0.014), SILVER, 'metal')
    for sx in (-1, 1):
        a.face([(sx*0.436, 1.03, 0.05), (sx*0.436, 1.05, 0.05), (sx*0.436, 1.33, -0.246), (sx*0.436, 1.31, -0.246)], SILVER, 'metal')
        a.box((sx*0.15, 0.92, 0.262), (0.035, 0.035, 0.03), SILVER, 'metal')
    for p, q in (((-0.15, 0.92, 0.275), (-0.11, 0.87, 0.305)), ((-0.11, 0.87, 0.305), (0.11, 0.87, 0.305)),
                 ((0.11, 0.87, 0.305), (0.15, 0.92, 0.275))):
        a.beam(p, q, 0.035, TAN, 'matte', depth=0.018)


# ----------------------------------------------------------------------------
# callbox · scarlet village phone kiosk · 1.15 square, 2.65 tall, doorway open to +Z
# ----------------------------------------------------------------------------
CALLBOX_SIGN = (0.0, 2.30, 0.587)             # cream panel over the doorway; 0.84 wide x 0.17 high
SCAR = (SCARLET, 'paint')


def callbox(a, lod):
    H = 0.575
    block(a, -H, H, 0, 0.12, -H, H, DARK, skip='u')                                           # plinth
    P = (lambda h: sq8(0, 0, h, h, 0.06)) if lod == 0 else (lambda h: sq4(0, 0, h, h))
    # head: fascia with cream panels, moulded dome
    lathe(a, [(2.18, P(0.575)), (2.42, P(0.575)), (2.46, P(0.60)), (2.50, P(0.60)), (2.56, P(0.50)), (2.62, P(0.30)),
              (2.65, P(0.10))], [SCAR] * 6, top=SCAR, bottom=(CREAM, 'matte'))
    for kind in 'fblr':
        M = frame(kind, H)
        fq(a, M, -0.42, 0.42, 2.215, 2.385, 0.012, CREAM, 'paint')                            # cream panels
        if kind != 'f':
            fq(a, M, -0.48, 0.48, 0.12, 0.55, 0, *SCAR)                                       # solid lower panels
            fq(a, M, -0.48, 0.48, 0.55, 2.18, -0.01, GLASS, 'window')
    for sx in (-1, 1):                                                                        # corner posts
        for sz in (-1, 1):
            x0, x1 = sorted((sx*0.485, sx*H))
            z0, z1 = sorted((sz*0.485, sz*H))
            block(a, x0, x1, 0.12, 2.18, z0, z1, *SCAR, skip='tu')
    a.box((0, 1.38, -0.50), (0.26, 0.42, 0.10), DARK)                                         # phone body
    a.box((-0.02, 1.42, -0.43), (0.06, 0.26, 0.05), INK)                                      # handset on its cradle
    if lod == 1:
        return
    # glazing bars on the three glazed sides: two uprights and six rails each, straddling the glass
    for kind in 'blr':
        M = frame(kind, H)
        for u in (-0.16, 0.16):
            fbox(a, M, u - 0.014, u + 0.014, 0.55, 2.18, -0.03, 0.012, *SCAR, skip='tu')
        for i in range(1, 7):
            y = 0.55 + i * 1.63 / 7
            fbox(a, M, -0.485, 0.485, y - 0.014, y + 0.014, -0.03, 0.012, *SCAR, skip='lr')
        fbox(a, M, -0.44, 0.44, 0.17, 0.50, 0.0, 0.015, 0xB02018, 'paint', skip='')           # raised lower panel
    # door frame head, threshold, interior: backboard, shelf, coin box, cord, light
    block(a, -0.485, 0.485, 2.10, 2.18, 0.50, H, *SCAR, skip='lrt')
    qt(a, -0.485, 0.485, 0.125, -0.485, 0.485, STEEL)
    block(a, -0.22, 0.22, 0.95, 1.75, -0.55, -0.535, CREAM, 'paint', skip='b')
    block(a, -0.30, 0.30, 1.02, 1.05, -0.53, -0.33, IRON, skip='b')
    a.box((0.07, 1.20, -0.47), (0.12, 0.16, 0.06), ZINC, 'metal')
    for dy in (0.115, -0.115):
        a.box((-0.02, 1.42 + dy, -0.405), (0.075, 0.07, 0.05), INK)
    for p, q in (((-0.02, 1.29, -0.42), (-0.10, 1.10, -0.40)), ((-0.10, 1.10, -0.40), (-0.04, 1.22, -0.46))):
        a.beam(p, q, 0.012, INK)
    a.box((0, 2.15, 0), (0.22, 0.04, 0.22), WARM, 'glow')
    for kind in 'lr':                                                                         # small amber diamonds on the side panels
        M = frame(kind, H)
        fp(a, M, [(0, 2.25), (0.05, 2.30), (0, 2.35), (-0.05, 2.30)], 0.026, AMBER, 'paint')


# ----------------------------------------------------------------------------
# relay · sea-green utility cabinet · 1.08 wide, 1.58 tall, 0.58 deep
# ----------------------------------------------------------------------------
RELAY_STATUS = (0.22, 1.24, 0.30)             # status window face; 0.15 wide x 0.08 high
RELAY_SYMBOL = (0.03, 0.38, 0.285)            # amber warning triangle; 0.32 wide x 0.28 high
RELAY_NICHE = (-0.30, 0.36, 0.62, 1.12)       # recessed control area (x0, x1, y0, y1), 0.09 deep


def relay(a, lod):
    W, D = 0.52, 0.27
    G = (SEAGREEN, 'paint')
    M = frame('f', D)
    N = RELAY_NICHE
    block(a, -0.54, 0.54, 0, 0.12, -0.29, 0.29, CONCRETE, skip='u')
    block(a, -0.55, 0.55, 1.50, 1.58, -0.29, 0.35, AMBER, 'paint')                            # amber rain lip
    qb(a, -W, W, 0.12, 1.50, -D, *G)
    ql(a, -W, 0.12, 1.50, -D, D, *G)
    qr(a, W, 0.12, 1.50, -D, D, *G)
    block(a, -0.52, -0.47, 0.20, 1.45, D, D + 0.03, AMBER, 'paint', skip='b')                 # vertical hinge
    fp(a, M, [(-0.13, 0.24), (0.19, 0.24), (0.03, 0.52)], 0.015, AMBER, 'paint')              # electric symbol
    fq(a, M, 0.145, 0.295, 1.20, 1.28, 0.03, INK, 'window')                                   # status window
    a.tube((-0.22, 1.27, D - 0.01), (-0.22, 1.27, D + 0.03), 0.085, ZINC, 'metal', sides=10 if lod == 0 else 6)
    if lod == 1:
        fq(a, M, -W, W, 0.12, 1.50, 0, *G)
        fq(a, M, N[0], N[1], N[2], N[3], 0.012, INK)
        a.box((0.0, 0.99, D + 0.03), (0.40, 0.06, 0.04), 0x2A2F38)
        return
    fgrid(a, M, -W, W, [0.12, 1.50], [N], lambda y: G)
    recess(a, M, N, 0.09, (IRON, 'matte'), (INK, 'matte'))
    # dark-fibre plugs in a row of sockets, brass terminals, three curved wires crossing between them
    xs = [-0.20 + 0.14 * i for i in range(4)]
    for i, x in enumerate(xs):
        a.tube((x, 0.99, D - 0.09), (x, 0.99, D - 0.065), 0.034, ZINC, 'metal', sides=8)
        a.box((x, 0.70, D - 0.075), (0.045, 0.045, 0.03), BRASS, 'metal')
        if i < 3:
            a.tube((x, 0.99, D - 0.065), (x, 0.99, D + 0.005), 0.022, 0x2A2F38, 'matte', sides=6)
    for (i, j), c in zip(((0, 1), (1, 3), (2, 0)), (AMBER, CREAM, RED)):
        p = [(xs[i], 0.975, D), (xs[i] + 0.03, 0.87, D + 0.035 + 0.012*i), (xs[j] - 0.02, 0.79, D + 0.03 + 0.012*i),
             (xs[j], 0.722, D - 0.06)]
        for s, e in zip(p, p[1:]):
            a.beam(s, e, 0.014, c)
    # status window frame, power meter dial and needle, bolt on the symbol, latch, hinge knuckles, door seam
    block(a, 0.13, 0.31, 1.185, 1.295, D, D + 0.015, ZINC, 'metal', skip='b')
    a.tube((-0.22, 1.27, D + 0.03), (-0.22, 1.27, D + 0.045), 0.068, CREAM, 'paint', sides=10)
    fp(a, M, [(-0.225, 1.262), (-0.215, 1.262), (-0.170, 1.315), (-0.180, 1.318)], 0.06, IRON)
    fp(a, M, [(0.05, 0.47), (-0.01, 0.37), (0.035, 0.37)], 0.03, IRON)
    fp(a, M, [(0.025, 0.385), (0.07, 0.385), (0.01, 0.285)], 0.03, IRON)
    a.box((0.41, 0.86, D + 0.02), (0.05, 0.14, 0.04), SILVER, 'metal')
    fq(a, M, 0.462, 0.474, 0.20, 1.45, 0.027, IRON)
    for y in (0.35, 0.82, 1.30):
        a.tube((-0.495, y - 0.06, D + 0.036), (-0.495, y + 0.06, D + 0.036), 0.022, AMBER, 'paint', sides=6)
    # rust on the lower right corner, side louvres, cable conduit
    fp(a, M, [(0.30, 0.12), (0.52, 0.12), (0.52, 0.44), (0.41, 0.30)], 0.012, OXIDE)
    a.face([(W + 0.012, 0.12, D), (W + 0.012, 0.12, D - 0.22), (W + 0.012, 0.28, D - 0.09), (W + 0.012, 0.40, D)], OXIDE)
    fp(a, M, [(0.36, 0.36), (0.43, 0.40), (0.40, 0.52), (0.35, 0.47)], 0.012, 0xAD7052)
    for i in range(4):
        y = 1.12 + 0.075 * i
        qr(a, W + 0.012, y, y + 0.03, -0.16, 0.16, IRON)
        ql(a, -W - 0.012, y, y + 0.03, -0.16, 0.16, IRON)
    a.tube((-0.40, 0.0, -0.31), (-0.40, 0.55, -0.31), 0.03, ZINC, 'metal', sides=6)


# ----------------------------------------------------------------------------
# postcard · enamel landscape board on two dark timber stems · 1.1 wide, 1.46 tall, posts 0.2 into the ground
# ----------------------------------------------------------------------------
POSTCARD_NAME = (0.0, 0.765, 0.062)           # dark place-name strip face; 0.92 wide x 0.13 high


def postcard(a, lod):
    for sx in (-0.36, 0.36):
        block(a, sx - 0.045, sx + 0.045, -0.20, 0.62, -0.045, 0.045, TIMBER, skip='ut')
    block(a, -0.48, 0.48, 0.69, 1.39, -0.03, 0.03, TEAL, 'paint', skip='lrtu')                # enamel field, back too
    AM = (AMBER, 'paint')
    block(a, -0.55, -0.48, 0.62, 1.46, -0.05, 0.05, *AM)                                      # thick amber frame
    block(a, 0.48, 0.55, 0.62, 1.46, -0.05, 0.05, *AM)
    block(a, -0.48, 0.48, 1.39, 1.46, -0.05, 0.05, *AM, skip='lr')
    block(a, -0.48, 0.48, 0.62, 0.69, -0.05, 0.05, *AM, skip='lr')
    block(a, -0.46, 0.46, 0.70, 0.83, 0.03, 0.062, FASCIA, skip='b')                          # place-name strip
    def layer(z, col, *polys):
        for pts in polys:
            a.face([(x, y, z) for x, y in pts], col, 'paint')
    a.tube((0.20, 1.20, 0.02), (0.20, 1.20, 0.045), 0.10, AMBER, 'paint', sides=10 if lod == 0 else 6)   # sun
    layer(0.045, TEALLT, [(-0.48, 0.86), (-0.05, 0.86), (-0.25, 1.12)], [(-0.15, 0.86), (0.48, 0.86), (0.48, 1.02), (0.18, 1.08)])
    layer(0.060, 0x1A544B, [(-0.48, 0.84), (0.20, 0.84), (-0.20, 1.00), (-0.48, 0.97)],
          [(0.0, 0.84), (0.48, 0.84), (0.48, 0.93), (0.30, 0.96)])
    layer(0.090, INK, [(-0.48, 0.83), (0.48, 0.83), (0.48, 0.865), (-0.48, 0.865)])           # dark sea
    if lod == 1:
        return
    layer(0.075, CREAM, [(-0.10, 0.84), (0.06, 0.84), (0.10, 0.90), (0.0, 0.90)],             # winding road
          [(0.0, 0.90), (0.10, 0.90), (0.02, 0.95), (-0.04, 0.95)], [(-0.04, 0.95), (0.02, 0.95), (0.03, 0.985), (0.0, 0.985)])
    layer(0.090, INK, *[[(-0.48 + 0.192*i, 0.865), (-0.288 + 0.192*i, 0.865), (-0.384 + 0.192*i, 0.905)] for i in range(5)])
    layer(0.105, TEALLT, *[[(-0.40 + 0.192*i, 0.838), (-0.30 + 0.192*i, 0.838), (-0.35 + 0.192*i, 0.856)] for i in range(5)])
    for i in range(6):                                                                        # sun rays
        t = pi * (0.1 + 0.16 * i)
        layer(0.045, 0xFECB4E, [(0.20 + 0.13*cos(t - 0.05), 1.20 + 0.13*sin(t - 0.05)), (0.20 + 0.19*cos(t), 1.20 + 0.19*sin(t)),
                                (0.20 + 0.13*cos(t + 0.05), 1.20 + 0.13*sin(t + 0.05))])
    for sx in (-0.515, 0.515):
        for y in (0.655, 1.425):
            a.box((sx, y, 0.052), (0.03, 0.03, 0.012), BRASS, 'metal')                        # frame rivets
    a.beam((-0.36, 0.30, -0.05), (0.36, 0.52, -0.05), 0.07, TIMBER, 'matte', depth=0.03)      # brace behind
    for sx in (-0.36, 0.36):
        block(a, sx - 0.06, sx + 0.06, 0.0, 0.05, -0.06, 0.06, 0x6B5138, skip='u')            # ground collars


# ----------------------------------------------------------------------------
# service · tyre and body repair shop · 15 wide, 5 high, 8 deep, base sunk 1.2
# Channels: 'wall' walls, 'slate' dado and roof, 'accent' name bar and canopy, 'door' shutters and doors.
# Nothing projects more than 0.48 beyond the front wall (z=4.0).
# ----------------------------------------------------------------------------
SERVICE_SIGN = (0.0, 4.375, 4.10)             # amber name bar face; 14.4 wide x 0.65 high
SV_BAY1, SV_BAY2 = (-6.4, -1.6, 0.0, 3.6), (-0.8, 3.2, 0.0, 3.6)
SV_DOOR, SV_WIN = (4.0, 5.0, 0.1, 2.3), (5.5, 7.0, 1.0, 2.3)


def gable_roof(a, w, d, h, rise, over, gov, lod, col=('slate', 'roof'), gcol=('wall', 'matte')):
    """Ridge along X over a w x d plan with walls to h. Returns (eave y, half span)."""
    s, L, t = d/2 + over, w/2 + gov, 0.12
    e = h + t - rise * over / s
    a.face([(-L, e, s), (L, e, s), (L, e + rise, 0), (-L, e + rise, 0)], *col)
    a.face([(L, e, -s), (-L, e, -s), (-L, e + rise, 0), (L, e + rise, 0)], *col)
    a.face([(w/2, h, d/2), (w/2, h, -d/2), (w/2, e + rise - t, 0)], *gcol)
    a.face([(-w/2, h, -d/2), (-w/2, h, d/2), (-w/2, e + rise - t, 0)], *gcol)
    if lod < 2:
        qf(a, -L, L, e - t, e, s, *col)
        qb(a, -L, L, e - t, e, -s, *col)
    if lod == 0:
        qu(a, -L, L, e - t, d/2, s, CREAM)
        qu(a, -L, L, e - t, -s, -d/2, CREAM)
        for x in (L, -L):
            a.face([(x, e - t, s), (x, e + rise - t, 0), (x, e + rise, 0), (x, e, s)], *col)
            a.face([(x, e - t, -s), (x, e, -s), (x, e + rise, 0), (x, e + rise - t, 0)], *col)
    return e, s


def service(a, lod):
    X, Z, h = 7.5, 4.0, 5.0
    WL, DADO, DR, AC = ('wall', 'matte'), ('slate', 'matte'), ('door', 'matte'), ('accent', 'paint')
    M = frame('f', Z)
    tone = lambda y: DADO if y < 0.8 else WL
    e, s = gable_roof(a, 2*X, 2*Z, h, 1.7, 0.35, 0.20, lod)
    if lod == 2:
        block(a, -X, X, -1.2, h, -Z, Z, *WL, skip='tu')
        fq(a, M, -7.2, 7.2, 4.05, 4.70, 0.10, *AC)
        fq(a, M, SV_BAY1[0], SV_BAY1[1], 0, 3.6, 0.03, *DR)
        fq(a, M, SV_BAY2[0], SV_BAY2[1], 0, 3.6, 0.03, *DR)
        return
    for q, x in ((ql, -X), (qr, X)):
        q(a, x, -1.2, 0.8, -Z, Z, *DADO)
        q(a, x, 0.8, h, -Z, Z, *WL)
    qb(a, -X, X, -1.2, 0.8, -Z, *DADO)
    qb(a, -X, X, 0.8, h, -Z, *WL)
    fbox(a, M, -7.2, 7.2, 4.05, 4.70, 0, 0.10, *AC)                                           # big name bar
    for u in (-4.0, 1.2, 4.5):                                                                # chunky lamps
        fbox(a, M, u - 0.20, u + 0.20, 3.80, 3.97, 0, 0.30, IRON)
        a.box((u, 3.775, Z + 0.17), (0.30, 0.05, 0.20), WARM, 'glow')
    a.tube((-2.08, 0.0, Z - 0.03), (-2.08, 0.62, Z - 0.03), 0.33, 0x14181D, 'rubber', sides=10 if lod == 0 else 6)
    if lod == 1:
        fq(a, M, -X, X, -1.2, 0.8, 0, *DADO)
        fq(a, M, -X, X, 0.8, h, 0, *WL)
        fq(a, M, SV_BAY1[0], SV_BAY1[1], 0, 3.6, 0.02, *DR)
        fq(a, M, SV_BAY1[0], SV_BAY1[1], 1.5, 2.1, 0.04, GLASS, 'window')
        fq(a, M, SV_BAY2[0], SV_BAY2[1], 1.9, 3.6, 0.02, *DR)
        fq(a, M, SV_BAY2[0], SV_BAY2[1], 0, 1.9, 0.02, INK)
        fq(a, M, SV_DOOR[0], SV_DOOR[1], 0.1, 2.3, 0.02, *DR)
        fq(a, M, SV_WIN[0], SV_WIN[1], 1.0, 2.3, 0.02, GLASS, 'window')
        return

    fgrid(a, M, -X, X, [-1.2, 0.8, h], [SV_BAY1, SV_BAY2, SV_DOOR, SV_WIN], tone)
    # bay 1: recessed roller shutter, down, with a glazed band; drum housing, guides, chain, hazard bottom bar
    u0, u1 = SV_BAY1[0], SV_BAY1[1]
    recess(a, M, SV_BAY1, 0.40, WL, None)
    fq(a, M, u0, u1, 0, 3.6, -0.44, INK)
    for i in range(11):
        y = 0.10 + 0.286 * i
        glazed = i in (5, 6)
        fq(a, M, u0 + 0.08, u1 - 0.08, y, y + 0.286, -0.40 + (0.02 if i % 2 else 0.0), *((GLASS, 'window') if glazed else DR))
    fbox(a, M, u0 + 0.08, u1 - 0.08, 0, 0.10, -0.42, -0.34, AMBER, 'paint', skip='lru')
    for sh in (SV_BAY1, SV_BAY2):
        fbox(a, M, sh[0], sh[1], 3.25, 3.60, -0.40, -0.08, ZINC, 'metal', skip='tlr')
        fbox(a, M, sh[0], sh[0] + 0.08, 0, 3.25, -0.40, -0.30, ZINC, 'metal', skip='tul')
        fbox(a, M, sh[1] - 0.08, sh[1], 0, 3.25, -0.40, -0.30, ZINC, 'metal', skip='tur')
        fq(a, M, sh[1] - 0.20, sh[1] - 0.185, 1.0, 3.25, -0.27, IRON)                          # hand chain
    # bay 2: shutter half raised over a dark workshop with a two-post lift and a lit bench
    u0, u1 = SV_BAY2[0], SV_BAY2[1]
    recess(a, M, SV_BAY2, 1.60, (DARK, 'matte'), (INK, 'matte'))
    for i in range(5):
        y = 1.90 + 0.27 * i
        fq(a, M, u0 + 0.08, u1 - 0.08, y, y + 0.27, -0.40 + (0.02 if i % 2 else 0.0), *DR)
    fbox(a, M, u0 + 0.08, u1 - 0.08, 1.82, 1.90, -0.42, -0.34, AMBER, 'paint', skip='lr')
    for u in (-0.55, 2.95):                                                                   # lift posts, set to the sides
        a.box((u, 0.95, Z - 0.75), (0.14, 1.9, 0.18), TEAL, 'paint')
        a.box((u, 1.86, Z - 0.75), (0.18, 0.08, 0.22), AMBER, 'paint')
        a.box((u + (0.40 if u < 1 else -0.40), 0.45, Z - 0.75), (0.8, 0.06, 0.09), IRON)
    # stocked workbench against the back wall: cabinet, timber top, red toolbox, boxed part, impact gun
    fbox(a, M, -0.55, 2.10, 0.0, 0.80, -1.60, -1.12, STEEL, skip='tu')
    fbox(a, M, -0.60, 2.15, 0.80, 0.86, -1.60, -1.05, PINE)
    for u in (0.33, 1.22):
        fq(a, M, u - 0.012, u + 0.012, 0.06, 0.49, -1.105, INK)                               # cabinet door gaps
        fq(a, M, u - 0.012, u + 0.012, 0.534, 0.74, -1.105, INK)
    fq(a, M, -0.50, 2.05, 0.50, 0.524, -1.105, INK)
    fbox(a, M, 1.25, 1.95, 0.86, 1.22, -1.50, -1.12, RED, 'paint')
    fq(a, M, 1.25, 1.95, 1.105, 1.125, -1.105, 0x7A1C16, 'paint')
    fq(a, M, 1.55, 1.65, 1.02, 1.09, -1.105, SILVER, 'metal')
    a.beam((1.40, 1.26, Z - 1.31), (1.80, 1.26, Z - 1.31), 0.03, SILVER, 'metal')
    fbox(a, M, 0.22, 0.70, 0.86, 1.14, -1.50, -1.15, TAN)
    fq(a, M, 0.42, 0.50, 0.86, 1.14, -1.135, CREAM)
    a.box((-0.20, 0.93, Z - 1.25), (0.26, 0.13, 0.10), SILVER, 'metal')                       # impact gun
    a.box((-0.14, 0.89, Z - 1.16), (0.07, 0.07, 0.14), 0xE0902A, 'paint')
    # pegboard with chrome tools, narrow work light under a hood, wall wheel with a metal hub
    fq(a, M, -0.50, 1.60, 1.35, 2.25, -1.585, 0x9A7B55)
    for u, y0, y1, w, c, m in ((-0.30, 1.50, 2.10, 0.035, SILVER, 'metal'), (0.05, 1.45, 2.05, 0.03, 0x6B5138, 'matte'),
                               (0.45, 1.55, 2.15, 0.035, SILVER, 'metal'), (0.85, 1.50, 2.00, 0.03, SILVER, 'metal'),
                               (1.25, 1.45, 2.10, 0.04, RED, 'paint')):
        fq(a, M, u - w, u + w, y0, y1, -1.565, c, m)                                          # shafts
        fq(a, M, u - 0.10, u + 0.10, y1, y1 + 0.09, -1.565, SILVER if c != RED else IRON, 'metal')   # heads
    fbox(a, M, -0.40, 1.90, 2.36, 2.42, -1.55, -1.40, WARM, 'glow', skip='t')
    fbox(a, M, -0.50, 2.00, 2.42, 2.46, -1.60, -1.32, IRON)
    a.tube((2.62, 1.70, Z - 1.61), (2.62, 1.70, Z - 1.42), 0.36, 0x14181D, 'rubber', sides=12)
    a.tube((2.62, 1.70, Z - 1.42), (2.62, 1.70, Z - 1.39), 0.18, ZINC, 'metal', sides=8)
    a.tube((2.62, 1.70, Z - 1.39), (2.62, 1.70, Z - 1.37), 0.05, SILVER, 'metal', sides=6)
    # hazard-striped panels either side of the office door
    for xa, xb in ((3.45, 3.90), (5.06, 5.34)):
        rise = 0.25 * (xb - xa) / 0.45
        fp(a, M, [(xa, 0.30), (xb, 0.30), (xb, 0.30 + rise)], 0.015, INK, 'paint')
        for k in range(8):
            y = 0.30 + 0.20 * k
            fp(a, M, [(xa, y), (xb, y + rise), (xb, y + rise + 0.20), (xa, y + 0.20)], 0.015, AMBER if k % 2 == 0 else INK, 'paint')
        fp(a, M, [(xa, 1.90), (xb, 1.90 + rise), (xa, 1.90 + rise)], 0.015, AMBER, 'paint')
        fbox(a, M, xa - 0.04, xa, 0.26, 1.94 + rise, 0, 0.03, ZINC, 'metal')
        fbox(a, M, xb, xb + 0.04, 0.26, 1.94 + rise, 0, 0.03, ZINC, 'metal')
        fbox(a, M, xa, xb, 0.26, 0.30, 0, 0.03, ZINC, 'metal', skip='lr')
        fbox(a, M, xa, xb, 1.90 + rise, 1.94 + rise, 0, 0.03, ZINC, 'metal', skip='lr')
    # service office: door with a light, canopy, window with sill and mullion
    recess(a, M, SV_DOOR, 0.12, WL, DR)
    fq(a, M, 4.15, 4.85, 1.25, 2.10, -0.105, GLASS, 'window')
    fbox(a, M, 3.8, 5.2, 2.45, 2.55, 0, 0.45, *AC)
    recess(a, M, SV_WIN, 0.12, WL, (GLASS, 'window'))
    fbox(a, M, 5.4, 7.1, 0.90, 1.00, 0, 0.12, CREAM)
    fq(a, M, 6.22, 6.28, 1.0, 2.3, -0.10, CREAM)
    # tyre stack tucked into bay 1, bollards at the bay jambs, oil drums by the office
    for i in range(1, 4):
        a.tube((-2.08 + 0.03 * (i % 2), 0.62 + 0.21 * (i - 1), Z - 0.03), (-2.08 + 0.03 * (i % 2), 0.82 + 0.21 * (i - 1), Z - 0.03),
               0.33, 0x14181D, 'rubber', sides=10)
    for y in (0.20, 0.41):                                                                    # joints between the lower tyres
        a.tube((-2.08, y, Z - 0.03), (-2.08, y + 0.02, Z - 0.03), 0.345, INK, sides=10, cap=False)
    a.tube((-2.05, 1.24, Z - 0.03), (-2.05, 1.245, Z - 0.03), 0.17, INK, sides=8)
    for u in (-6.55, -1.45, -0.95, 3.35):
        a.tube((u, 0.0, Z + 0.18), (u, 0.9, Z + 0.18), 0.09, AMBER, 'paint', sides=6)
    for u, c in ((7.05, TEAL), (6.55, OXIDE)):
        a.tube((u, 0.0, Z + 0.24), (u, 0.85, Z + 0.24), 0.22, c, 'paint', sides=10)
    # skylight on the front slope, flue, exposed king-post trusses on both gables
    def ry(z):
        return e + 1.7 * (1 - z / s)
    a.face([(-3.2, ry(3.1) + 0.04, 3.1), (3.2, ry(3.1) + 0.04, 3.1), (3.2, ry(1.1) + 0.04, 1.1), (-3.2, ry(1.1) + 0.04, 1.1)], ZINC, 'metal')
    a.face([(-3.0, ry(2.95) + 0.08, 2.95), (3.0, ry(2.95) + 0.08, 2.95), (3.0, ry(1.25) + 0.08, 1.25), (-3.0, ry(1.25) + 0.08, 1.25)], GLASS, 'window')
    a.tube((5.5, ry(1.5) - 0.1, -1.5), (5.5, 7.6, -1.5), 0.16, ZINC, 'metal', sides=8)
    apex = e + 1.7 - 0.12
    for sx in (-1, 1):
        x = sx * (X + 0.06)
        for p, q in (((h + 0.12, -3.7), (h + 0.12, 3.7)), ((h + 0.12, -3.7), (apex - 0.12, 0)), ((h + 0.12, 3.7), (apex - 0.12, 0)),
                     ((h + 0.12, 0), (apex - 0.12, 0)), ((h + 0.12, -1.85), (h + 0.85, 0)), ((h + 0.12, 1.85), (h + 0.85, 0))):
            a.beam((x, p[0], p[1]), (x, q[0], q[1]), 0.10, STEEL, 'matte', depth=0.12)
        (qr if sx > 0 else ql)(a, sx * (X + 0.02), 1.6, 3.2, -2.0, 2.0, GLASS, 'window')        # side glazing
        for z in (-0.68, 0.68):
            (qr if sx > 0 else ql)(a, sx * (X + 0.035), 1.6, 3.2, z - 0.03, z + 0.03, CREAM)
    qb(a, -5.5, -4.5, 0.1, 2.3, -Z - 0.02, *DR)


# ----------------------------------------------------------------------------
# chapel · market-town church · 13 wide, 24 long, 10 to the nave eaves, spire to about 27, base sunk 1.2
# Nave x +/-4.5 (z -12..6) with lean-to aisles to x +/-6.1, west tower z 6..11, porch to z 12.1.
# 'stone' channel masonry, buff dressings, 'slate' roofs, 'door' doors.
# ----------------------------------------------------------------------------
ST, DRESS, SL, DOORC = ('stone', 'stone'), (BUFF, 'stone'), ('slate', 'roof'), ('door', 'matte')
PANES = (0x8E2A2E, 0x23508C, 0xD49A2A, 0x2F7F5A)


def lancet(a, M, uc, y0, w, hr, ha, lod, wall, lights=2, hood=False, door=False, r=0.25):
    """Pointed opening on a wall frame: straight jambs hr high, then an arch rising ha to a point.
    The caller cuts the rectangle (uc-w/2, uc+w/2, y0, y0+hr+ha) with fgrid at the close level."""
    u0, u1, ys = uc - w/2, uc + w/2, y0 + hr
    yt = ys + ha
    if lod > 0:
        fq(a, M, u0, u1, y0, ys, 0.03, *(DOORC if door else (PANES[1], 'window')))
        fp(a, M, [(u0, ys), (u1, ys), (uc, yt)], 0.03, *(DOORC if door else (PANES[0], 'window')))
        return
    fp(a, M, [(u0, ys), (uc, yt), (u0, yt)], 0, *wall)                                        # spandrels beside the point
    fp(a, M, [(u1, ys), (u1, yt), (uc, yt)], 0, *wall)
    a.face([M(u0, y0, 0), M(u0, y0, -r), M(u0, ys, -r), M(u0, ys, 0)], *DRESS)                # dressed reveals
    a.face([M(u1, y0, -r), M(u1, y0, 0), M(u1, ys, 0), M(u1, ys, -r)], *DRESS)
    a.face([M(u0, ys, 0), M(u0, ys, -r), M(uc, yt, -r), M(uc, yt, 0)], *DRESS)
    a.face([M(u1, ys, -r), M(u1, ys, 0), M(uc, yt, 0), M(uc, yt, -r)], *DRESS)
    a.face([M(u0, y0, 0), M(u1, y0, 0), M(u1, y0, -r), M(u0, y0, -r)], *DRESS)
    if door:
        fq(a, M, u0, u1, y0, ys, -r, *DOORC)
        fp(a, M, [(u0, ys), (u1, ys), (uc, yt)], -r, *DOORC)
        fq(a, M, uc - 0.015, uc + 0.015, y0, ys, -r + 0.015, INK)
        for y in (y0 + 0.45, y0 + 1.55):                                                      # strap hinges
            fq(a, M, u0 + 0.04, uc - 0.12, y, y + 0.06, -r + 0.015, IRON)
            fq(a, M, uc + 0.12, u1 - 0.04, y, y + 0.06, -r + 0.015, IRON)
    else:
        for i in range(3):                                                                    # stained glass in bands
            fq(a, M, u0, u1, y0 + i*hr/3, y0 + (i + 1)*hr/3, -r, PANES[(i + lights) % 4], 'window')
        fp(a, M, [(u0, ys), (u1, ys), (uc, yt)], -r, PANES[3], 'window')
        fbox(a, M, u0 - 0.10, u1 + 0.10, y0 - 0.18, y0, 0, 0.14, *DRESS)
        for k in range(1, lights):                                                            # mullions
            ub = u0 + k * w / lights
            top = ys if lights == 2 else ys + ha * (1 - abs(ub - uc) / (w/2)) - 0.06
            fbox(a, M, ub - 0.05, ub + 0.05, y0, top, -r, -r + 0.12, *DRESS, skip='tu')
        if lights == 2:                                                                       # Y tracery
            for sg in (-1, 1):
                a.beam(M(uc, ys, -r + 0.06), M(uc + sg*w/4, ys + ha/2 - 0.03, -r + 0.06), 0.09, DRESS[0], DRESS[1])
    if hood:                                                                                  # hood mould
        for sg in (-1, 1):
            a.beam(M(uc + sg*(w/2 + 0.12), ys - 0.05, 0.05), M(uc, yt + 0.16, 0.05), 0.14, DRESS[0], DRESS[1], depth=0.10)


def chapel(a, lod):
    NX, AX, ZE, ZW, TZ = 4.5, 6.1, -12.0, 6.0, 8.5
    rise = 4.5
    s = NX + 0.35
    e = 10 + 0.12 - rise * 0.35 / s
    apex = e + rise
    z0 = ZE - 0.3
    stone = lambda y: ST
    # nave roof and gables, aisle lean-to roofs
    a.face([(s, e, z0), (0, apex, z0), (0, apex, ZW), (s, e, ZW)], *SL)
    a.face([(-s, e, ZW), (0, apex, ZW), (0, apex, z0), (-s, e, z0)], *SL)
    a.face([(-NX, 10, ZE), (0, apex - 0.12, ZE), (NX, 10, ZE)], *ST)
    yw = 10 + (apex - 0.12 - 10) * (1 - 2.5 / NX)             # west gable only beside the tower, never behind it
    a.face([(-NX, 10, ZW), (-2.5, 10, ZW), (-2.5, yw, ZW)], *ST)
    a.face([(2.5, 10, ZW), (NX, 10, ZW), (2.5, yw, ZW)], *ST)
    for sx in (-1, 1):
        pts = [(sx*(AX + 0.3), 5.42, z0), (sx*NX, 7.6, z0), (sx*NX, 7.6, ZW + 0.2), (sx*(AX + 0.3), 5.42, ZW + 0.2)]
        a.face(pts if sx > 0 else pts[::-1], *SL)
    # west tower: four faces, parapet, slender spire
    TF = [lambda u, y, d=0.0: (u, y, 11.0 + d), lambda u, y, d=0.0: (-u, y, 6.0 - d),
          lambda u, y, d=0.0: (2.5 + d, y, TZ - u), lambda u, y, d=0.0: (-2.5 - d, y, TZ + u)]
    WW = (-0.8, 0.8, 7.2, 10.8)
    for i, F in enumerate(TF):
        if i == 0 and lod == 0:
            fgrid(a, F, -2.5, 2.5, [-1.2, 18.3], [WW], stone)
        else:
            fq(a, F, -2.5, 2.5, -1.2, 18.3, 0, *ST)
    n = (8, 6, 4)[lod]
    lathe(a, [(18.3, sq4(0, TZ, 2.5, 2.5)), (18.42, sq4(0, TZ, 2.62, 2.62)), (18.75, sq4(0, TZ, 2.62, 2.62)),
              (18.75, sq4(0, TZ, 2.30, 2.30))], [DRESS, ST, ST], top=(STEEL, 'matte'))
    lathe(a, [(18.75, circ(0, TZ, 1.75, n)), (19.6, circ(0, TZ, 1.45, n)), (26.6, circ(0, TZ, 0.08, n))], [SL, SL], top=SL)
    if lod == 2:
        block(a, -NX, NX, -1.2, 10, ZE, ZW, *ST, skip='tuf')
        for sx in (-1, 1):
            (qr if sx > 0 else ql)(a, sx*AX, -1.2, 5.5, ZE, ZW, *ST)
            for z, flip in ((ZW, False), (ZE, True)):
                pts = [(sx*NX, -1.2, z), (sx*AX, -1.2, z), (sx*AX, 5.5, z), (sx*NX, 7.6, z)]
                a.face(pts[::-1] if (sx < 0) != flip else pts, *ST)
        return
    a.beam((0, 26.5, TZ), (0, 27.3, TZ), 0.07, BRASS, 'metal')                                # spire cross
    a.beam((-0.25, 27.0, TZ), (0.25, 27.0, TZ), 0.07, BRASS, 'metal')
    lancet(a, TF[0], 0, 7.2, 1.6, 2.6, 1.0, lod, ST, hood=True)                               # west window
    for F in TF:                                                                              # belfry openings
        fq(a, F, -0.55, 0.55, 14.2, 16.0, 0.03, INK)
        fp(a, F, [(-0.55, 16.0), (0.55, 16.0), (0, 16.9)], 0.03, INK)
    # aisles: walls with lancets between buttresses, clerestory above, end walls
    wz = (-9.6, -5.2, -0.8, 3.6)
    for sx in (-1, 1):
        kind = 'r' if sx > 0 else 'l'
        M, Mc = frame(kind, AX), frame(kind, NX)
        uz = (lambda z: -z) if sx > 0 else (lambda z: z)
        ua, ub = sorted((uz(ZE), uz(ZW)))
        wins = [uz(z) for z in wz]
        fgrid(a, M, ua, ub, [-1.2, 5.5], [(u - 0.6, u + 0.6, 1.6, 4.5) for u in wins] if lod == 0 else [], stone)
        for u in wins:
            lancet(a, M, u, 1.6, 1.2, 2.0, 0.9, lod, ST)
        for z in (-11.7, -7.4, -3.0, 1.4, 5.7):
            u = uz(z)
            fbox(a, M, u - 0.3, u + 0.3, -1.2, 4.4, 0, 0.45, *ST, skip='tu' if lod == 0 else 'u')
            if lod == 0:
                a.face([M(u - 0.3, 4.4, 0.45), M(u + 0.3, 4.4, 0.45), M(u + 0.3, 5.0, 0), M(u - 0.3, 5.0, 0)], *DRESS)
        fq(a, M, ua - 0.2, ub + 0.2, 5.30, 5.42, 0.30, *SL)
        cops = [(u - 0.45, u + 0.45, 8.2, 9.4) for u in wins]
        fgrid(a, Mc, ua, ub, [7.6, 10], cops if lod == 0 else [], stone)
        for i, o in enumerate(cops):
            if lod == 0:
                recess(a, Mc, o, 0.18, DRESS, (PANES[i % 4], 'window'))
            else:
                fq(a, Mc, o[0], o[1], o[2], o[3], 0.03, PANES[i % 4], 'window')
        for z, flip in ((ZW, False), (ZE, True)):
            pts = [(sx*NX, -1.2, z), (sx*AX, -1.2, z), (sx*AX, 5.5, z), (sx*NX, 7.6, z)]
            a.face(pts[::-1] if (sx < 0) != flip else pts, *ST)
        (qr if sx > 0 else ql)(a, sx*s, e - 0.12, e, z0, ZW, *SL)                             # nave eaves fascia
    # east end: three-light window under a hood mould, gable cross; west flanks beside the tower
    Mb = frame('b', -ZE)
    fgrid(a, Mb, -NX, NX, [-1.2, 10], [(-1.5, 1.5, 2.4, 8.2)] if lod == 0 else [], stone)
    lancet(a, Mb, 0, 2.4, 3.0, 4.2, 1.6, lod, ST, lights=3, hood=True)
    Mf = frame('f', ZW)
    fq(a, Mf, -NX, -2.5, -1.2, 10, 0, *ST)
    fq(a, Mf, 2.5, NX, -1.2, 10, 0, *ST)
    # gabled porch on the tower front with a pointed doorway
    PX, PZ = 1.7, 12.1
    Mp = frame('f', PZ)
    fgrid(a, Mp, -PX, PX, [-1.2, 3.6], [(-0.8, 0.8, 0.05, 3.05)] if lod == 0 else [], stone)
    lancet(a, Mp, 0, 0.05, 1.6, 2.2, 0.8, lod, ST, hood=True, door=True)
    qr(a, PX, -1.2, 3.6, 11.0, PZ, *ST)
    ql(a, -PX, -1.2, 3.6, 11.0, PZ, *ST)
    a.face([(-PX, 3.6, PZ), (PX, 3.6, PZ), (0, 5.0, PZ)], *ST)
    sp, ep = PX + 0.2, 3.55
    a.face([(sp, ep, 11.0), (0, ep + 1.6, 11.0), (0, ep + 1.6, PZ + 0.2), (sp, ep, PZ + 0.2)], *SL)
    a.face([(-sp, ep, PZ + 0.2), (0, ep + 1.6, PZ + 0.2), (0, ep + 1.6, 11.0), (-sp, ep, 11.0)], *SL)
    # battlements: corner merlons at the middle level, the full set close up
    mer = [(-2.1, 10.92), (2.1, 10.92), (-2.1, 6.08), (2.1, 6.08)]
    if lod == 0:
        mer += [(0.0, 10.92), (0.0, 6.08)]
    for x, z in mer:
        block(a, x - 0.52, x + 0.52, 18.75, 19.55, z - 0.20, z + 0.20, *ST, skip='u')
    if lod == 1:
        return

    for x in (-2.42, 2.42):
        block(a, x - 0.20, x + 0.20, 18.75, 19.55, TZ - 0.5, TZ + 0.5, *ST, skip='u')
    for y in (6.3, 13.2):                                                                     # string courses
        lathe(a, [(y, sq4(0, TZ, 2.56, 2.56)), (y + 0.2, sq4(0, TZ, 2.56, 2.56))], [DRESS])
    for F in TF:                                                                              # louvres and hoods
        for y in (14.45, 14.95, 15.45):
            fq(a, F, -0.55, 0.55, y, y + 0.14, 0.05, ZINC)
        for sg in (-1, 1):
            a.beam(F(sg*0.67, 15.95, 0.05), F(0, 17.06, 0.05), 0.12, DRESS[0], DRESS[1], depth=0.10)
    for sg in (-1, 1):                                                                        # tower buttresses
        fbox(a, TF[0], sg*2.2 - 0.3, sg*2.2 + 0.3, -1.2, 9.0, 0, 0.5, *ST, skip='tu')
        a.face([TF[0](sg*2.2 - 0.3, 9.0, 0.5), TF[0](sg*2.2 + 0.3, 9.0, 0.5), TF[0](sg*2.2 + 0.3, 9.7, 0), TF[0](sg*2.2 - 0.3, 9.7, 0)], *DRESS)
    block(a, -1.3, 1.3, -0.2, 0.05, PZ, PZ + 0.40, *DRESS, skip='b')                          # porch step
    a.beam((0, 5.0, PZ + 0.05), (0, 5.75, PZ + 0.05), 0.07, DRESS[0], DRESS[1])               # porch and east gable crosses
    a.beam((-0.22, 5.50, PZ + 0.05), (0.22, 5.50, PZ + 0.05), 0.07, DRESS[0], DRESS[1])
    a.beam((0, apex - 0.1, ZE + 0.06), (0, apex + 1.0, ZE + 0.06), 0.10, DRESS[0], DRESS[1])
    a.beam((-0.32, apex + 0.62, ZE + 0.06), (0.32, apex + 0.62, ZE + 0.06), 0.10, DRESS[0], DRESS[1])
    for sx in (-1, 1):                                                                        # east verge of the nave roof
        pts = [(sx*s, e - 0.12, z0), (sx*s, e, z0), (0, apex, z0), (0, apex - 0.12, z0)]
        a.face(pts if sx < 0 else pts[::-1], *SL)


MODELS = [('tape', tape, (0, 1)), ('callbox', callbox, (0, 1)), ('relay', relay, (0, 1)), ('postcard', postcard, (0, 1)),
          ('service', service, (0, 1, 2)), ('chapel', chapel, (0, 1, 2))]


def create(a):
    for name, fn, lods in MODELS:
        for lod in lods:
            a.asset(name, lod)
            fn(a, lod)
