"""Bottom to Top · group 5 · regional streets.

Game axes: +X right, +Y up, +Z towards the street. Origin at the footprint
centre, pavement at y=0, front wall at z=depth/2, plinth carried down to -1.2.
Front walls are built as a grid around real openings, so windows and doors sit
in true reveals. Sides stay flat and cheap. Backs are a flat wall dressed by rear():
a kitchen light, a way out and an upper sash for every home, at the close and middle levels.
"""
from math import cos, sin, pi, tau

INK, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
GLASS, TEALGLASS, FASCIA = 0x234457, 0x2E5D62, 0x16241F
POT, CLAYRIDGE, BUFF, SAND, ENGBLUE = 0xBC6446, 0xAD7052, 0xD9C08A, 0xB98562, 0x3A4656
BRASS, AMBER, CREAM, MOSS, PEAT = 0xC9A24A, 0xF4A12C, 0xF4EFE2, 0x657344, 0x654C44
BASE = -1.2
TRIM, SLATE, DOOR, WALL, STONEWORK = ('trim', 'matte'), ('slate', 'roof'), ('door', 'matte'), ('wall', 'matte'), ('stone', 'stone')


# ----------------------------------------------------------------------------
# toolkit: oriented quads and open blocks
# ----------------------------------------------------------------------------
def qf(a, x0, x1, y0, y1, z, c, m='matte'):          # faces +Z (the street)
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
    """Box by extents; skip any of f b l r t u (front, back, left, right, top, under) that cannot be seen."""
    if 'f' not in skip: qf(a, x0, x1, y0, y1, z1, c, m)
    if 'b' not in skip: qb(a, x0, x1, y0, y1, z0, c, m)
    if 'l' not in skip: ql(a, x0, y0, y1, z0, z1, c, m)
    if 'r' not in skip: qr(a, x1, y0, y1, z0, z1, c, m)
    if 't' not in skip: qt(a, x0, x1, y1, z0, z1, c, m)
    if 'u' not in skip: qu(a, x0, x1, y0, z0, z1, c, m)


# ----------------------------------------------------------------------------
# toolkit: openings (sash, shop glazing, door recess, dark entry) with sills and heads
# ----------------------------------------------------------------------------
def op(x, y0, w, h, kind='sash', **kw):
    """Opening centred on x (relative to its unit), bottom at y0."""
    o = dict(x0=x - w/2, x1=x + w/2, y0=y0, y1=y0 + h, kind=kind)
    o.update(kw)
    return o


BACKS = {'sash': (GLASS, 'window'), 'shop': (GLASS, 'window'), 'door': DOOR, 'dark': (INK, 'matte'),
         'office': (TEALGLASS, 'office')}


def opening(a, o, z, lod, wall):
    x0, x1, y0, y1, k = o['x0'], o['x1'], o['y0'], o['y1'], o['kind']
    back = o.get('back', BACKS[k])
    if lod == 2:
        return
    if lod == 1:
        qf(a, x0, x1, y0, y1, z + 0.02, *back)
        return
    zb = z - o.get('r', 0.16)
    rv = o.get('reveal', wall)
    qr(a, x0, y0, y1, zb, z, *rv)
    ql(a, x1, y0, y1, zb, z, *rv)
    qu(a, x0, x1, y1, zb, z, *rv)
    if y0 > 0.02:
        qt(a, x0, x1, y0, zb, z, *rv)
    qf(a, x0, x1, y0, y1, zb, *back)
    T = o.get('frame', TRIM)
    w = x1 - x0
    if k == 'sash':
        ym = (y0 + y1) / 2
        qf(a, x0, x1, ym - 0.03, ym + 0.03, zb + 0.03, *T)                 # meeting rail
        for i in range(1, o.get('bars', 1)):
            xb = x0 + i * w / o.get('bars', 1)
            qf(a, xb - 0.02, xb + 0.02, y0, y1, zb + 0.03, *T)
        for i in range(o.get('rows', 0)):                                  # extra glazing bars for small panes
            yb = y0 + (i + 1) * (y1 - y0) / (o['rows'] + 1)
            if abs(yb - ym) > 0.05:
                qf(a, x0, x1, yb - 0.015, yb + 0.015, zb + 0.03, *T)
    elif k == 'shop':
        n = o.get('bars', 2)
        for i in range(1, n):
            xb = x0 + i * w / n
            qf(a, xb - 0.035, xb + 0.035, y0, y1, zb + 0.03, *T)
        qf(a, x0, x1, y1 - 0.50, y1 - 0.44, zb + 0.03, *T)                 # transom
    elif k == 'door':
        if o.get('fan'):
            qf(a, x0 + 0.06, x1 - 0.06, y1 - 0.38, y1 - 0.06, zb + 0.02, GLASS, 'window')
        qf(a, x0 + 0.12, x1 - 0.12, y0 + 0.98, y0 + 1.02, zb + 0.015, INK)
        qf(a, x1 - 0.20, x1 - 0.14, y0 + 1.04, y0 + 1.10, zb + 0.03, BRASS, 'metal')
    if o.get('step') and y0 > 0.05:
        block(a, x0 - 0.12, x1 + 0.12, 0, y0, z - 0.02, z + 0.40, *o['step'], skip='bu')
    if o.get('sill'):
        block(a, x0 - 0.10, x1 + 0.10, y0 - 0.12, y0, z - 0.02, z + 0.14, *o['sill'], skip='b')
    hd = o.get('head')
    if hd:
        style, c, m = hd
        if style == 'flat':
            block(a, x0 - 0.15, x1 + 0.15, y1, y1 + 0.24, z, z + 0.04, c, m, skip='b')
        elif style == 'arch':                                              # segmental arch in three facets
            zz, t = z + 0.04, w / 3
            I = [(x0, y1), (x0 + t, y1 + 0.15), (x1 - t, y1 + 0.15), (x1, y1)]
            O = [(x0 - 0.22, y1 + 0.05), (x0 + t - 0.06, y1 + 0.40), (x1 - t + 0.06, y1 + 0.40), (x1 + 0.22, y1 + 0.05)]
            for pts in ([O[0], I[0], I[1], O[1]], [I[1], I[2], O[2], O[1]], [I[2], I[3], O[3], O[2]], [I[0], I[3], I[2], I[1]]):
                a.face([(x, y, zz) for x, y in pts], c, m)
        elif style == 'surround':                                          # square dressed margins
            qf(a, x0 - 0.16, x1 + 0.16, y1, y1 + 0.20, z + 0.03, c, m)
            qf(a, x0 - 0.16, x0, y0, y1, z + 0.03, c, m)
            qf(a, x1, x1 + 0.16, y0, y1, z + 0.03, c, m)


def facade(a, x0, x1, top, z, ops, strata, lod):
    """Front wall from the plinth base to top. strata is [(y top, colour, material)] from the ground up.
    At the close level the wall is cut into piers and bands around every opening."""
    qf(a, x0, x1, BASE, 0, z, strata[0][1], strata[0][2])
    def tone(y):
        for yt, c, m in strata:
            if y < yt:
                return c, m
        return strata[-1][1], strata[-1][2]
    ys = {0.0, top} | {s[0] for s in strata if 0 < s[0] < top}
    if lod == 0:
        for o in ops:
            ys |= {o['y0'], o['y1']}
    ys = sorted(y for y in ys if 0 <= y <= top)
    for ya, yb in zip(ys, ys[1:]):
        ym = (ya + yb) / 2
        row = sorted((o for o in ops if o['y0'] < ym < o['y1']), key=lambda o: o['x0']) if lod == 0 else []
        cur = x0
        for o in row:
            if o['x0'] > cur + 1e-6:
                qf(a, cur, o['x0'], ya, yb, z, *tone(ym))
            cur = o['x1']
        if cur < x1 - 1e-6:
            qf(a, cur, x1, ya, yb, z, *tone(ym))
    wall = (strata[-1][1], strata[-1][2])
    for o in ops:
        opening(a, o, z, lod, wall)


# ----------------------------------------------------------------------------
# toolkit: pitched roof, chimney
# ----------------------------------------------------------------------------
def roof(a, cx, cz, w, d, h, rise, along, lod, col=SLATE, over=0.35, gov=0.15, gables=(True, True), gcol=WALL,
         ridge=None, coping=None):
    """Pitched roof over a w x d plan with walls to height h. along='x' puts the ridge parallel to the
    street (eaves front and back); along='z' turns the gable to the street. Slab thickness 0.12."""
    span, run = (d, w) if along == 'x' else (w, d)
    hs, hl, t = span / 2, run / 2 + gov, 0.12
    s = hs + over
    e = h + t - rise * over / s                       # eave height that lands the underside on the wall top
    def P(u, y, v):
        return (cx + v, y, cz + u) if along == 'x' else (cx + u, y, cz + v)
    def F(pts, c, m):
        pts = [P(*p) for p in pts]
        a.face(pts[::-1] if along == 'x' else pts, c, m)
    for sg in (1, -1):
        slope = [(sg*s, e, -hl), (0, e + rise, -hl), (0, e + rise, hl), (sg*s, e, hl)]
        F(slope if sg > 0 else slope[::-1], *col)
        if lod < 2:
            fascia = [(sg*s, e - t, -hl), (sg*s, e, -hl), (sg*s, e, hl), (sg*s, e - t, hl)]
            F(fascia if sg > 0 else fascia[::-1], *col)
        if lod == 0:
            soffit = [(sg*hs, e - t, -hl), (sg*s, e - t, -hl), (sg*s, e - t, hl), (sg*hs, e - t, hl)]
            F(soffit if sg > 0 else soffit[::-1], *TRIM)
            for end in (1, -1):
                verge = [(sg*s, e - t, end*hl), (sg*s, e, end*hl), (0, e + rise, end*hl), (0, e + rise - t, end*hl)]
                F(verge if sg*end > 0 else verge[::-1], *col)
    apex = e + rise - t
    for i, (end, on) in enumerate(zip((-1, 1), gables)):
        if on:
            g = [(-hs, h, end*run/2), (hs, h, end*run/2), (0, apex, end*run/2)]
            F(g if end > 0 else g[::-1], *(gcol[i] if isinstance(gcol, list) else gcol))
    if lod == 0 and ridge:
        size = (run + 2*gov, 0.10, 0.20) if along == 'x' else (0.20, 0.10, run + 2*gov)
        a.box((cx, e + rise + 0.03, cz), size, ridge)
    if lod < 2 and coping:                              # raised coped gables
        for end in (-1, 1):
            for sg in (-1, 1):
                a.beam(P(sg*(s + 0.05), e + 0.02, end*(run/2 - 0.02)), P(0, e + rise + 0.10, end*(run/2 - 0.02)),
                       coping[0], coping[1], coping[2], depth=0.20)
    return e + rise


def chimney(a, x, z, y0, y1, sx, sz, lod, col=STONEWORK, pots=2, cap=TRIM):
    block(a, x - sx/2, x + sx/2, y0, y1, z - sz/2, z + sz/2, col[0], col[1], skip='u')
    if lod == 2:
        return
    block(a, x - sx/2 - 0.07, x + sx/2 + 0.07, y1, y1 + 0.12, z - sz/2 - 0.07, z + sz/2 + 0.07, cap[0], cap[1],
          skip='' if lod == 0 else 'u')
    if lod == 0:
        for i in range(pots):
            px = x + (i - (pots - 1) / 2) * min(0.42, sx / max(pots, 1))
            a.tube((px, y1 + 0.12, z), (px, y1 + 0.52, z), 0.13, POT, 'matte', sides=6, top=0.10)


# ----------------------------------------------------------------------------
# toolkit: end-wall dressing for the exposed outer sides of a group (close and middle levels only).
# sg is +1 for the right-hand wall at x, -1 for the left. Everything sits 20-130 mm proud of the wall.
# ----------------------------------------------------------------------------
def sq(a, sg, x, off, y0, y1, z0, z1, c, m='matte'):
    (qr if sg > 0 else ql)(a, x + sg*off, y0, y1, z0, z1, c, m)


def sideblock(a, sg, x, depth, y0, y1, z0, z1, c, m='matte', skip=''):
    xa, xb = sorted((x, x + sg*depth))
    block(a, xa, xb, y0, y1, z0, z1, c, m, skip=('l' if sg > 0 else 'r') + skip)


def sidewin(a, lod, sg, x, zc, y0, w, hh, sill=TRIM, head=TRIM, margin=None):
    """Painted sash on an end wall: pane, pale lintel, and at the close level a meeting rail and a sill
    whose top meets the bottom of the pane."""
    z0, z1 = zc - w/2, zc + w/2
    sq(a, sg, x, 0.02, y0, y0 + hh, z0, z1, GLASS, 'window')
    if head:
        sq(a, sg, x, 0.03, y0 + hh, y0 + hh + 0.22, z0 - 0.12, z1 + 0.12, *head)
    if lod == 0:
        sq(a, sg, x, 0.035, y0 + hh/2 - 0.03, y0 + hh/2 + 0.03, z0, z1, *TRIM)
        if sill:
            sideblock(a, sg, x, 0.13, y0 - 0.12, y0, z0 - 0.10, z1 + 0.10, sill[0], sill[1])
        if margin:
            sq(a, sg, x, 0.03, y0, y0 + hh, z0 - 0.12, z0, *margin)
            sq(a, sg, x, 0.03, y0, y0 + hh, z1, z1 + 0.12, *margin)


def sidepipe(a, lod, sg, x, z, y0, y1, c=DARK):
    if lod == 0:
        sideblock(a, sg, x, 0.09, y0, y1, z - 0.05, z + 0.05, c, 'matte', skip='u')


def sidevent(a, lod, sg, x, z, y):
    sq(a, sg, x, 0.02, y, y + 0.40, z - 0.18, z + 0.18, INK)
    if lod == 0:
        sq(a, sg, x, 0.03, y + 0.40, y + 0.48, z - 0.24, z + 0.24, *TRIM)


# ----------------------------------------------------------------------------
# toolkit: the rear elevation of a unit (close and middle levels). The back wall itself stays one flat quad at
# zb; everything here stands off it towards -Z, each layer at its own depth:
#   head 20 mm · pane and door leaf 40 · fanlight and handle 55 · casing and glazing bars 70 · downpipe 100 ·
#   rainwater head 140 · sill 160 · step 220 · gutter 240 (only under an eave that overhangs 150 or less)
# Close: a kitchen light costs 12 quads, an upper sash 13, a door 8 to 13, a pipe 3, a rainwater head 5, a gutter 5,
# a head 1. Middle: a pane and its sill 2, a door 1 or 2, a pipe 1.
# ----------------------------------------------------------------------------
CHARCOAL = (DARK, 'matte')


def rwin(x, y0, w, h, kind='sash'):
    """Rear window centred on x (relative to its unit). 'sash' has a charcoal meeting rail, 'kit' a mullion."""
    return dict(k=kind, x0=x - w/2, x1=x + w/2, y0=y0, y1=y0 + h)


def rdoor(x, y0, w, h, fan=True, step=True):
    return dict(k='door', x0=x - w/2, x1=x + w/2, y0=y0, y1=y0 + h, fan=fan, step=step)


def rear(a, lod, ox, zb, R):
    FR, SL, DR = R.get('frame', TRIM), R.get('sill', TRIM), R.get('door', DOOR)
    PK, ST, HD = R.get('pipe', CHARCOAL), R.get('step', STONEWORK), R.get('head')
    f = 0.07
    for o in R.get('ops', ()):
        x0, x1, y0, y1, k = o['x0'] + ox, o['x1'] + ox, o['y0'], o['y1'], o['k']
        if k == 'door':
            qb(a, x0, x1, y0, y1, zb - 0.04, *DR)
            if o['fan']:                                                                   # a high fanlight
                qb(a, x0 + f + 0.03, x1 - f - 0.03, y1 - f - 0.36, y1 - f - 0.04, zb - 0.055, GLASS, 'window')
        else:
            qb(a, x0, x1, y0, y1, zb - 0.04, GLASS, 'window')
        if lod == 1:
            if k != 'door':
                qb(a, x0 - 0.08, x1 + 0.08, y0 - 0.10, y0, zb - 0.07, *SL)
            continue
        block(a, x0, x1, y0, y1, zb - f, zb, FR[0], FR[1], skip='fbu')                     # casing: its outer cheeks and top
        qb(a, x0, x1, y1 - f, y1, zb - f, *FR)                                             # and its face, three members
        qb(a, x0, x0 + f, y0, y1 - f, zb - f, *FR)
        qb(a, x1 - f, x1, y0, y1 - f, zb - f, *FR)
        if HD:
            qb(a, x0 - 0.12, x1 + 0.12, y1, y1 + 0.20, zb - 0.02, *HD)
        if k == 'door':
            qb(a, x0 + f + 0.06, x0 + f + 0.12, y0 + 1.00, y0 + 1.08, zb - 0.055, BRASS, 'metal')
            if o['step'] and y0 > 0.05:
                block(a, x0 - 0.10, x1 + 0.10, 0.0, y0, zb - 0.22, zb, ST[0], ST[1], skip='fu')
            continue
        if k == 'kit':
            xm = (x0 + x1) / 2
            qb(a, xm - 0.025, xm + 0.025, y0, y1 - f, zb - f, *CHARCOAL)
        else:
            ym = (y0 + y1) / 2
            qb(a, x0 + f, x1 - f, ym - 0.025, ym + 0.025, zb - f, *CHARCOAL)
        block(a, x0 - 0.08, x1 + 0.08, y0 - 0.10, y0, zb - 0.16, zb, SL[0], SL[1], skip='fu' if y0 < 2.5 else 'f')
    for x, y0, y1, hopper in R.get('pipes', ()):
        x += ox
        if lod == 1:
            qb(a, x - 0.05, x + 0.05, y0, y1, zb - 0.055, *PK)
            continue
        block(a, x - 0.05, x + 0.05, y0, y1, zb - 0.10, zb, PK[0], PK[1], skip='fut')
        if hopper:
            block(a, x - 0.12, x + 0.12, y1, y1 + 0.20, zb - 0.14, zb, PK[0], PK[1], skip='f')
    G = R.get('gutter')                                                                    # (x0, x1, top, eave overhang)
    if G and lod == 0:
        block(a, G[0] + ox, G[1] + ox, G[2] - 0.10, G[2], zb - G[3] - 0.09, zb - G[3], PK[0], PK[1], skip='f')


# ----------------------------------------------------------------------------
# toolkit: one building unit. Lots are assembled from one or more units side by side.
# ----------------------------------------------------------------------------
def unit(a, lod, U):
    ox, w, h, d = U.get('ox', 0.0), U['w'], U['h'], U['d']
    zf, zb = U.get('zf', d / 2), U.get('zb', -d / 2)
    x0, x1 = ox - w / 2, ox + w / 2
    W = U.get('wall', WALL)
    pt, P = U.get('plinth_top', 0.0), U.get('plinth', W)
    G = U.get('ground')                                  # optional (colour, material, top) for a painted ground storey
    strata = ([(pt,) + P] if pt > 0 else []) + ([(G[2], G[0], G[1])] if G else []) + [(h,) + W]
    ops = []
    for o in U.get('ops', []):
        o = dict(o)
        o['x0'] += ox
        o['x1'] += ox
        ops.append(o)
    facade(a, x0, x1, h, zf, ops, strata, lod)
    # sides and back: flat, with the plinth colour carried round
    for on, fn, x in ((U.get('sideL', True), ql, x0), (U.get('sideR', True), qr, x1)):
        if on:
            if pt > 0 and lod < 2:
                fn(a, x, BASE, pt, zb, zf, *P)
                fn(a, x, pt, h, zb, zf, *W)
            else:
                fn(a, x, BASE, h, zb, zf, *W)
    qb(a, x0, x1, BASE, h, zb, *U.get('back', W))
    if lod < 2 and U.get('backwins'):                    # backwins is now the rear elevation: see rear()
        rear(a, lod, ox, zb, U['backwins'])
    R = U.get('roof')
    top = h
    if R:
        top = roof(a, ox, (zf + zb) / 2, w, zf - zb, h, R['rise'], R.get('along', 'x'), lod, R.get('col', SLATE),
                   R.get('over', 0.35), R.get('gov', 0.15), R.get('gables', (True, True)), R.get('gcol', W),
                   R.get('ridge'), R.get('coping'))
    for c in U.get('chimneys', []):
        chimney(a, ox + c['x'], c.get('z', (zf + zb) / 2), c.get('y0', h + 0.2), c.get('y1', top + 0.9),
                c.get('sx', 0.9), c.get('sz', 0.6), lod, c.get('col', STONEWORK), c.get('pots', 2), c.get('cap', TRIM))
    return top


def flat_head(c=TRIM):
    return ('flat', c[0], c[1])


# ----------------------------------------------------------------------------
# granite · 12 x 5.8 x 10 · Cornwall: a granite home and its limewashed neighbour under one slate ridge
# ----------------------------------------------------------------------------
def granite(a, lod):
    h, d = 5.8, 10.0
    for ox, wall, m in ((-3.0, STONEWORK, 1), (3.0, WALL, -1)):
        ops = [op(-1.9*m, 0.15, 0.95, 2.05, 'door', fan=True, head=flat_head(), step=STONEWORK),
               op(0.9*m, 0.90, 1.30, 1.50, bars=2, sill=TRIM, head=flat_head()),
               op(-1.6*m, 3.55, 1.10, 1.40, bars=2, sill=TRIM, head=flat_head()),
               op(1.0*m, 3.55, 1.10, 1.40, bars=2, sill=TRIM, head=flat_head())]
        # rear: yard door, a two-light kitchen window and two upper sashes on granite sills; one pipe on the party line
        back = dict(sill=STONEWORK, pipes=[(2.95, 0.0, 5.7, False)] if ox < 0 else [],
                    ops=[rdoor(-1.7*m, 0.15, 0.90, 2.00), rwin(0.9*m, 0.95, 1.30, 1.25, 'kit'),
                         rwin(-1.5*m, 3.55, 1.00, 1.35), rwin(1.1*m, 3.55, 1.00, 1.35)])
        unit(a, lod, dict(ox=ox, w=6.0, h=h, d=d, wall=wall, ops=ops, backwins=back, sideL=ox < 0, sideR=ox > 0))
    top = roof(a, 0, 0, 12.0, d, h, 2.3, 'x', lod, gcol=[STONEWORK, WALL])
    for x in (-5.45, 0.0, 5.45):
        chimney(a, x, 0, h + 0.8, top + 1.0, 1.0, 0.7, lod, STONEWORK, 2)
    if lod < 2:
        # end walls: upper sashes with pale lintels, a pipe from the base, a gable vent; the granite end
        # also has a ground-floor window
        for sg in (-1, 1):
            for z in (-1.9, 1.9):
                sidewin(a, lod, sg, sg*6.0, z, 3.55, 1.00, 1.35)
            sidepipe(a, lod, sg, sg*6.0, -3.7, 0.0, h - 0.1)
            sidevent(a, lod, sg, sg*6.0, 0.0, h + 0.9)
        sidewin(a, lod, -1, -6.0, 1.9, 0.95, 1.00, 1.30)
    if lod == 0:
        block(a, -0.06, 0.06, 0, h, d/2, d/2 + 0.08, DARK, skip='bu')            # downpipe on the party line
        block(a, -6.0, 6.0, h - 0.10, h, d/2 + 0.30, d/2 + 0.42, DARK, skip='b')  # gutter


# ----------------------------------------------------------------------------
# harbour · 16 x 6 x 12 · Truro high street: a painted shop beside a lower rendered house
# ----------------------------------------------------------------------------
HARBOUR_FASCIA = (-3.75, 3.075, 6.31)          # centre of the shop fascia face; 8.3 wide x 0.50 high


def harbour(a, lod):
    d = 12.0
    zf = d / 2
    # shop: 'accent' painted front below, 'wall' above
    ops = [op(-1.55, 0.60, 4.10, 1.95, 'shop', bars=3, r=0.30, sill=TRIM),
           op(2.65, 0.12, 1.10, 2.35, 'door', fan=True, r=0.55, step=STONEWORK),
           op(-2.2, 3.80, 1.20, 1.50, bars=2, sill=TRIM, head=flat_head()),
           op(1.9, 3.80, 1.20, 1.50, bars=2, sill=TRIM, head=flat_head())]
    # rear of the shop: stock door, store-room window, two upper sashes, a pipe by the party wall
    back = dict(pipes=[(4.10, 0.0, 5.9, False)],
                ops=[rdoor(2.6, 0.15, 1.00, 2.10), rwin(-0.6, 1.00, 1.40, 1.20, 'kit'),
                     rwin(-2.2, 3.80, 1.10, 1.40), rwin(1.6, 3.80, 1.10, 1.40)])
    top = unit(a, lod, dict(ox=-3.75, w=8.5, h=6.0, d=d, ops=ops, ground=('accent', 'matte', 2.80), backwins=back,
                            roof=dict(rise=2.2), chimneys=[dict(x=-3.6, sx=1.0, sz=0.7, pots=2)]))
    x0, x1 = -8.0, 0.5
    if lod < 2:
        block(a, x0 + 0.05, x1 - 0.05, 2.80, 3.35, zf, zf + 0.30, FASCIA, skip='b')       # dark projecting fascia
    if lod == 0:
        block(a, x0, x1, 3.35, 3.45, zf, zf + 0.38, *TRIM, skip='b')                      # cornice
        for xa, xb in ((x0, x0 + 0.36), (x1 - 2.75, x1 - 2.45), (x1 - 0.36, x1)):         # pilasters
            block(a, xa, xb, 0, 2.80, zf, zf + 0.14, *TRIM, skip='bu')
            block(a, xa - 0.04, xb + 0.04, 0, 0.30, zf, zf + 0.18, *TRIM, skip='bu')
        a.box((x1 - 1.6, 2.39, zf - 0.30), (0.16, 0.14, 0.16), CREAM, 'glow')             # lamp in the door recess
    # house: pale render, stone plinth and dressings, lower eaves, steeper roof
    S = STONEWORK
    ops = [op(-2.3, 0.15, 1.00, 2.10, 'door', fan=True, head=flat_head(S), step=S),
           op(1.0, 0.90, 1.70, 1.60, bars=3, sill=S, head=flat_head(S)),
           op(-2.0, 3.40, 1.10, 1.40, bars=2, sill=S, head=flat_head(S)),
           op(1.2, 3.40, 1.10, 1.40, bars=2, sill=S, head=flat_head(S))]
    # rear of the house: granite casings and sills against the pale render
    back = dict(frame=S, sill=S,
                ops=[rdoor(-2.2, 0.15, 0.95, 2.05), rwin(0.9, 0.95, 1.40, 1.20, 'kit'),
                     rwin(-1.8, 3.40, 1.05, 1.30), rwin(1.3, 3.40, 1.05, 1.30)])
    unit(a, lod, dict(ox=4.25, w=7.5, h=5.4, d=d, wall=TRIM, plinth=S, plinth_top=0.5, ops=ops, backwins=back,
                      roof=dict(rise=2.5), chimneys=[dict(x=3.1, sx=0.9, sz=0.9, pots=3, col=WALL)]))
    if lod < 2:
        # shop end wall: a painted advertisement board with an abstract motif (sun, sail and wave), no lettering
        x = -8.0
        sideblock(a, -1, x, 0.06, 3.30, 5.00, -2.3, 2.3, FASCIA)
        ql(a, x - 0.08, 3.45, 4.85, -2.15, 2.15, *TRIM)
        a.face([(x - 0.10, 3.60, -1.7), (x - 0.10, 3.60, 0.3), (x - 0.10, 4.70, -0.7)], 'accent')        # sail
        a.face([(x - 0.10, 4.05, 1.1), (x - 0.10, 3.75, 1.4), (x - 0.10, 4.05, 1.7), (x - 0.10, 4.35, 1.4)], AMBER)   # sun
        ql(a, x - 0.10, 3.52, 3.60, -1.9, 1.9, 'door')                                                    # wave line
        sidewin(a, lod, -1, x, 2.6, 0.95, 1.20, 1.40)
        sidepipe(a, lod, -1, x, -4.2, 0.0, 5.9)
        # house end wall: upper sashes with stone dressings, pipe, vent
        for z in (-2.0, 2.2):
            sidewin(a, lod, 1, 8.0, z, 3.40, 1.00, 1.30, S, S)
        sidepipe(a, lod, 1, 8.0, -4.2, 0.5, 5.3)
        sidevent(a, lod, 1, 8.0, 0.0, 6.2)
    if lod == 0:
        for x in (2.25, 5.45):                                                            # window boxes
            block(a, x - 0.62, x + 0.62, 3.12, 3.30, zf + 0.14, zf + 0.34, 'accent', skip='b')
            block(a, x - 0.56, x + 0.56, 3.30, 3.42, zf + 0.17, zf + 0.31, MOSS, skip='bu')


# ----------------------------------------------------------------------------
# inn · 17 x 5.9 x 13 · THE LAST STOP: painted pub front ('door'), plaster above ('wall'),
# striped awnings ('accent' and 'trim'), brass lanterns and a hanging sign
# ----------------------------------------------------------------------------
INN_FASCIA = (0.0, 3.07, 6.785)               # centre of the fascia face; 16.6 wide x 0.58 high


def inn(a, lod):
    h, d = 5.9, 13.0
    zf = d / 2
    ops = [op(x, 0.80, 2.00, 1.60, bars=4, rows=2, sill=TRIM) for x in (-6.4, -3.3, 3.3, 6.4)]
    ops += [op(0, 0.10, 2.30, 2.50, 'door', r=0.80, reveal=(INK, 'matte'))]
    ops += [op(x, 3.80, 1.15, 1.45, bars=2, sill=TRIM, head=flat_head()) for x in (-6.4, -3.2, 0.0, 3.2, 6.4)]
    # rear: cellar door, two kitchen windows, a sash to each upper room, cast pipes with rainwater heads at the ends
    back = dict(pipes=[(-7.9, 0.0, 5.58, True), (7.9, 0.0, 5.58, True)],
                ops=[rdoor(0.8, 0.15, 1.20, 2.15), rwin(-2.6, 0.95, 1.60, 1.20, 'kit'), rwin(4.2, 0.95, 1.60, 1.20, 'kit')]
                + [rwin(x, 3.80, 1.10, 1.40) for x in (-6.2, -2.9, 2.9, 6.2)])
    top = unit(a, lod, dict(w=17.0, h=h, d=d, ops=ops, ground=('door', 'matte', 2.78), plinth=STONEWORK, plinth_top=0.30,
                            backwins=back, roof=dict(rise=2.6, over=0.45),
                            chimneys=[dict(x=-7.8, sx=1.3, sz=0.8, pots=3), dict(x=7.8, sx=1.3, sz=0.8, pots=3)]))
    if lod == 2:
        return
    block(a, -8.3, 8.3, 2.78, 3.36, zf, zf + 0.28, FASCIA, skip='b')                      # wide fascia board
    # fold-out striped canvas either side of the door
    for xa, xb in ((-7.6, -2.0), (2.0, 7.6)):
        yi, yo, zi, zo = 2.74, 2.30, zf + 0.30, zf + 1.25
        n = 7 if lod == 0 else 1
        for k in range(n):
            u0, u1 = xa + (xb - xa) * k / n, xa + (xb - xa) * (k + 1) / n
            tone = 'accent' if k % 2 == 0 else 'trim'
            a.face([(u0, yi, zi), (u0, yo, zo), (u1, yo, zo), (u1, yi, zi)], tone)        # single skin, drawn both sides
            qf(a, u0, u1, 2.14, 2.30, zo, tone)                                           # stripes carry down the valance
    a.box((4.8, 4.25, zf + 0.68), (0.07, 0.95, 0.80), 'door')                             # hanging sign board
    # end walls: external chimney breast, upper sashes, a small-paned window and lantern on the left
    for sg in (-1, 1):
        x = sg * 8.5
        sideblock(a, sg, x, 0.16, BASE, h + 1.0, -0.75, 0.75, 'wall', 'matte', skip='u')
        for z in (-3.2, 3.2):
            sidewin(a, lod, sg, x, z, 3.80, 1.10, 1.40)
        sidepipe(a, lod, sg, x, -5.2, 0.3, h - 0.1)
    sidewin(a, lod, -1, -8.5, 3.4, 0.95, 1.50, 1.35)
    if lod == 0:
        for z in (2.9, 3.4, 3.9):
            ql(a, -8.5 - 0.035, 0.95, 2.30, z - 0.015, z + 0.015, *TRIM)                   # small panes
        a.beam((-8.5, 2.75, 5.3), (-8.95, 2.75, 5.3), 0.03, BRASS, 'metal')
        a.box((-8.9, 2.55, 5.3), (0.18, 0.28, 0.18), CREAM, 'glow')
        a.box((-8.9, 2.72, 5.3), (0.24, 0.06, 0.24), BRASS, 'metal')
    if lod == 1:
        return

    block(a, -8.3, 8.3, 3.36, 3.44, zf, zf + 0.36, *TRIM, skip='b')                       # cornice
    block(a, -8.3, 8.3, 2.74, 2.78, zf, zf + 0.31, BRASS, 'metal', skip='b')              # brass bead under the fascia
    for xa, xb in ((-7.6, -2.0), (2.0, 7.6)):
        for x in (xa + 0.03, xb - 0.03):
            a.beam((x, 2.50, zf + 0.02), (x, 2.31, zf + 1.22), 0.035, BRASS, 'metal')     # awning arms
    # recessed entrance: glazed double doors, brass pulls, lanterns on the jambs
    zr = zf - 0.80
    for s in (-1, 1):
        qf(a, s*0.60 - 0.36, s*0.60 + 0.36, 1.15, 2.25, zr + 0.02, GLASS, 'window')
        a.box((s*0.10, 1.25, zr + 0.05), (0.04, 0.34, 0.05), BRASS, 'metal')
        a.box((s*1.50, 2.30, zf + 0.20), (0.18, 0.28, 0.18), CREAM, 'glow')
        a.box((s*1.50, 2.47, zf + 0.20), (0.24, 0.06, 0.24), BRASS, 'metal')
        a.beam((s*1.50, 2.52, zf), (s*1.50, 2.52, zf + 0.20), 0.03, BRASS, 'metal')
    qf(a, -0.02, 0.02, 0.10, 2.60, zr + 0.02, INK)                                        # door meeting line
    # planters under the four pub windows
    for x in (-6.4, -3.3, 3.3, 6.4):
        block(a, x - 1.0, x + 1.0, 0, 0.42, zf + 0.05, zf + 0.45, PEAT, skip='bu')
        block(a, x - 0.9, x + 0.9, 0.42, 0.62, zf + 0.10, zf + 0.40, MOSS, skip='bu')
    # projecting sign: brass arm and stay, board with a low sun over a road
    xs, zs = 4.8, zf + 0.68
    a.beam((xs, 4.86, zf), (xs, 4.86, zf + 1.15), 0.05, BRASS, 'metal')
    a.beam((xs, 5.30, zf + 0.02), (xs, 4.88, zf + 0.70), 0.03, BRASS, 'metal')
    for dz in (-0.3, 0.3):
        a.beam((xs, 4.84, zs + dz), (xs, 4.72, zs + dz), 0.02, BRASS, 'metal')
    a.tube((xs - 0.05, 4.40, zs), (xs + 0.05, 4.40, zs), 0.22, AMBER, 'paint', sides=8)
    a.box((xs, 4.13, zs), (0.10, 0.05, 0.64), CREAM, 'paint')
    for dz in (-0.2, 0.0, 0.2):
        a.box((xs, 3.96, zs + dz), (0.10, 0.12, 0.07), CREAM, 'paint')
    block(a, -8.5, 8.5, h - 0.10, h, zf + 0.40, zf + 0.52, DARK, skip='b')                # gutter


# ----------------------------------------------------------------------------
# brick · 14 x 6 x 10 · Midlands: three red-brick houses, buff arched heads, blue base course, clay ridge
# ----------------------------------------------------------------------------
BRICK = ('wall', 'stone')


def brick(a, lod):
    h, d = 6.0, 10.0
    zf = d / 2
    arch, buff = ('arch', BUFF, 'stone'), (BUFF, 'stone')
    ops = []
    for i, c in enumerate((-4.667, 0.0, 4.667)):
        ops += [op(c - 1.3, 0.15, 0.95, 2.05, 'door', fan=True, head=arch, step=buff, r=0.60 if i == 1 else 0.16),
                op(c + 0.85, 0.90, 1.30, 1.50, bars=2, sill=buff, head=arch),
                op(c + 0.85, 3.60, 1.30, 1.40, bars=2, sill=buff, head=arch),
                op(c - 1.3, 3.75, 0.85, 1.25, sill=buff, head=arch)]
    # rear: each house has a level back door with a fanlight, a kitchen window and one upper sash, on buff sills
    back = dict(sill=buff, ops=[o for c in (-4.667, 0.0, 4.667) for o in (
        rdoor(c + 1.3, 0.02, 0.90, 2.05, step=False), rwin(c - 0.9, 0.95, 1.20, 1.25, 'kit'), rwin(c - 0.3, 3.60, 1.05, 1.35))])
    top = unit(a, lod, dict(w=14.0, h=h, d=d, wall=BRICK, plinth=(ENGBLUE, 'stone'), plinth_top=0.45, ops=ops, backwins=back,
                            roof=dict(rise=2.3, ridge=CLAYRIDGE),
                            chimneys=[dict(x=-2.33, sx=1.1, sz=0.7, col=BRICK, cap=buff, pots=3),
                                      dict(x=2.33, sx=1.1, sz=0.7, col=BRICK, cap=buff, pots=3)]))
    if lod < 2:
        for sg in (-1, 1):                                                                 # end walls
            sidewin(a, lod, sg, sg*7.0, 1.6, 3.60, 1.00, 1.35, buff, buff)
            sidepipe(a, lod, sg, sg*7.0, -3.6, 0.45, h - 0.1)
            sidevent(a, lod, sg, sg*7.0, 0.0, h + 0.9)
    if lod == 0:
        block(a, -7.0, 7.0, h - 0.32, h - 0.18, zf, zf + 0.07, BUFF, 'stone', skip='b')    # eaves band
        for x in (-2.33, 2.33):
            block(a, x - 0.05, x + 0.05, 0.45, h - 0.32, zf, zf + 0.08, DARK, skip='bu')   # downpipes


# ----------------------------------------------------------------------------
# grit · 14 x 6.1 x 11 · Yorkshire: two dressed-stone houses with coped gables turned to the street
# ----------------------------------------------------------------------------
def grit(a, lod):
    h, d = 6.1, 11.0
    zf = d / 2
    G, sur = STONEWORK, ('surround', 'trim', 'stone')
    dress = ('trim', 'stone')
    for ox, m in ((-3.5, 1), (3.5, -1)):
        ops = [op(-1.9*m, 0.45, 1.05, 2.20, 'door', head=sur, step=dress),
               op(1.2*m, 0.95, 1.25, 1.90, bars=2, sill=dress, head=sur),
               op(-1.7*m, 3.80, 1.10, 1.75, bars=2, sill=dress, head=sur),
               op(1.3*m, 3.80, 1.10, 1.75, bars=2, sill=dress, head=sur)]
        # rear gable: door and kitchen below, a sash either side of the flue above, all in dressed stone
        back = dict(frame=dress, sill=dress, step=dress, pipes=[(3.45, 0.0, 5.9, False)] if ox < 0 else [],
                    ops=[rdoor(-2.2*m, 0.15, 0.95, 2.10), rwin(1.5*m, 1.00, 1.30, 1.30, 'kit'),
                         rwin(-1.7, 3.80, 1.00, 1.55), rwin(1.7, 3.80, 1.00, 1.55)])
        top = unit(a, lod, dict(ox=ox, w=7.0, h=h, d=d, wall=G, ops=ops, backwins=back, sideL=ox < 0, sideR=ox > 0,
                                roof=dict(rise=2.5, along='z', over=0.12, gov=0.0, gcol=G, coping=(0.34, 'trim', 'stone')),
                                chimneys=[dict(x=0.0, z=-3.4, y0=h + 1.2, sx=0.9, sz=0.9, col=G, pots=2)]))
        if lod < 2:                                                                        # outer eaves wall
            sg = -1 if ox < 0 else 1
            for z in (-2.6, 2.4):
                sidewin(a, lod, sg, sg*7.0, z, 3.80, 1.00, 1.60, dress, dress)
            sidepipe(a, lod, sg, sg*7.0, 0.0, 0.0, h - 0.15)
        if lod == 0:
            qf(a, ox - 0.30, ox + 0.30, h + 0.75, h + 1.45, zf + 0.02, GLASS, 'window')    # attic light in the gable
            qf(a, ox - 0.42, ox + 0.42, h + 0.63, h + 0.75, zf + 0.03, *dress)
            x = ox - 1.9*m
            block(a, x - 0.95, x + 0.95, 0, 0.22, zf + 0.38, zf + 0.72, *dress, skip='bu') # lower stone step


# ----------------------------------------------------------------------------
# harl · 14 x 6.2 x 10 · Scotland: pale harling, corner stones, painted reveals and pipes, dormers
# ----------------------------------------------------------------------------
def dormer(a, x, zd, e, rise, s, lod):
    """Gabled dormer on the front slope of a roof with eave height e, rise and half span s."""
    def roof_y(z):
        return e + rise * (1 - z / s)
    def roof_z(y):
        return s * (1 - (y - e) / rise)
    yb = roof_y(zd)
    ye, yr = yb + 1.0, yb + 1.38
    zm, zr, zo = roof_z(ye), roof_z(yr), zd + 0.15
    qf(a, x - 0.55, x + 0.55, yb, ye, zd, *WALL)
    qf(a, x - 0.36, x + 0.36, yb + 0.22, yb + 0.90, zd + 0.02, GLASS, 'window')
    a.face([(x + 0.68, ye - 0.05, zm), (x, yr, zr), (x, yr, zo), (x + 0.68, ye - 0.05, zo)], *SLATE)
    a.face([(x - 0.68, ye - 0.05, zo), (x, yr, zo), (x, yr, zr), (x - 0.68, ye - 0.05, zm)], *SLATE)
    if lod == 0:
        a.face([(x - 0.55, ye, zd), (x + 0.55, ye, zd), (x, yr - 0.06, zd)], *WALL)
        a.face([(x + 0.55, yb, zd), (x + 0.55, ye, zm), (x + 0.55, ye, zd)], *WALL)
        a.face([(x - 0.55, yb, zd), (x - 0.55, ye, zd), (x - 0.55, ye, zm)], *WALL)
        qf(a, x - 0.36, x + 0.36, yb + 0.54, yb + 0.58, zd + 0.035, *TRIM)


def harl(a, lod):
    h, d = 6.2, 10.0
    zf = d / 2
    S, rev = STONEWORK, ('accent', 'matte')
    ops = []
    for c in (-4.667, 0.0, 4.667):
        ops += [op(c - 1.25, 0.15, 0.95, 2.05, 'door', fan=True, reveal=rev, step=S),
                op(c + 0.9, 0.95, 1.15, 1.45, bars=2, sill=S, reveal=rev),
                op(c + 0.9, 3.70, 1.15, 1.45, bars=2, sill=S, reveal=rev)]
    rise, over = 2.7, 0.30
    # rear: painted margins as on the front, a plain level door, kitchen and upper sash per house, one painted pipe
    back = dict(frame=rev, sill=S, pipe=('door', 'matte'), pipes=[(2.33, 0.0, h - 0.1, False)],
                ops=[o for c in (-4.667, 0.0, 4.667) for o in (
                    rdoor(c + 1.25, 0.02, 0.90, 2.00, fan=False, step=False), rwin(c - 0.9, 0.95, 1.15, 1.25, 'kit'),
                    rwin(c - 0.9, 3.70, 1.05, 1.40))])
    unit(a, lod, dict(w=14.0, h=h, d=d, ops=ops, backwins=back, roof=dict(rise=rise, over=over),
                      chimneys=[dict(x=-6.4, sx=1.0, sz=0.8, col=WALL, cap=S), dict(x=6.4, sx=1.0, sz=0.8, col=WALL, cap=S)]))
    s = d / 2 + over
    e = h + 0.12 - rise * over / s
    if lod < 2:
        for c in (-4.667, 0.0, 4.667):
            dormer(a, c - 0.2, zf - 0.9, e, rise, s, lod)
        for sg in (-1, 1):                                                                 # gable ends: painted margins
            sidewin(a, lod, sg, sg*7.0, 1.4, 3.70, 0.95, 1.40, S, rev, rev)
            sidewin(a, lod, sg, sg*7.0, 0.0, h + 0.9, 0.55, 0.70, S, None, rev)
            sidepipe(a, lod, sg, sg*7.0, -3.4, 0.0, h - 0.1, 'door')
    if lod == 0:
        for k in range(5):                                                                # corner stones
            y, ln = 0.15 + 1.2*k, 0.55 if k % 2 == 0 else 0.32
            block(a, -7.03, -7.0 + ln, y, y + 0.6, zf - 0.3, zf + 0.04, *S, skip='butr')
            block(a, 7.0 - ln, 7.03, y, y + 0.6, zf - 0.3, zf + 0.04, *S, skip='butl')
        for x in (-2.33, 2.33):
            block(a, x - 0.06, x + 0.06, 0, h - 0.1, zf, zf + 0.10, 'door', skip='bu')    # painted downpipes
        block(a, -7.0, 7.0, h - 0.10, h, zf + 0.26, zf + 0.38, 'door', skip='b')          # painted gutter


# ----------------------------------------------------------------------------
# croft · 11 x 3.55 x 9 · low white croft, stone end chimneys, gabled porch
# ----------------------------------------------------------------------------
def croft(a, lod):
    h, d = 3.55, 9.0
    zf = d / 2
    S = STONEWORK
    ops = [op(-3.2, 0.95, 1.00, 1.10, bars=2, sill=S), op(3.2, 0.95, 1.00, 1.10, bars=2, sill=S)]
    # rear: a painted yard door in the middle, two little two-light windows and two smaller ones, pipes at the corners
    back = dict(frame=('accent', 'matte'), sill=S, pipes=[(-5.1, 0.0, 3.13, True), (5.1, 0.0, 3.13, True)],
                ops=[rdoor(0.0, 0.12, 0.95, 1.95), rwin(-2.3, 0.95, 1.00, 1.00, 'kit'), rwin(2.3, 0.95, 1.00, 1.00, 'kit'),
                     rwin(-4.0, 1.10, 0.60, 0.80), rwin(4.0, 1.10, 0.60, 0.80)])
    unit(a, lod, dict(w=11.0, h=h, d=d, ops=ops, backwins=back, roof=dict(rise=2.3, over=0.25),
                      chimneys=[dict(x=-4.9, sx=1.0, sz=0.8, col=S, cap=S, pots=1, y1=h + 2.9),
                                dict(x=4.9, sx=1.0, sz=0.8, col=S, cap=S, pots=1, y1=h + 2.9)]))
    # porch: its gable, above the door, is the blank sign area
    unit(a, lod, dict(w=2.3, h=2.25, d=1.3, zf=zf + 1.3, zb=zf, ops=[op(0, 0.12, 0.95, 1.95, 'door', step=S)],
                      roof=dict(rise=1.05, along='z', over=0.18, gov=0.15, gables=(False, True))))
    if lod < 2:
        for sg in (-1, 1):                                                                 # gable ends
            sidewin(a, lod, sg, sg*5.5, 1.7, 1.00, 0.80, 0.95, S, None)
            sidevent(a, lod, sg, sg*5.5, -1.2, h + 0.5)
            sidepipe(a, lod, sg, sg*5.5, -3.6, 0.0, h - 0.1)
    if lod == 0:
        sideblock(a, 1, 5.5, 0.30, 0.0, 0.75, -3.2, -2.2, PEAT, skip='u')                  # fish box by the back corner
        qf(a, -0.02, 0.02, 0.12, 2.07, zf + 1.3 - 0.16 + 0.015, INK)
        block(a, -5.5, -4.6, 0, 0.9, zf, zf + 0.7, PEAT, skip='bu')                       # peat stack by the wall


# ----------------------------------------------------------------------------
# linen · 14 x 6 x 10 · Belfast: two warm brick town houses, white sashes, black plinth, dentil cornice
# ----------------------------------------------------------------------------
def linen(a, lod):
    h, d = 6.0, 10.0
    zf = d / 2
    for ox, m in ((-3.5, 1), (3.5, -1)):
        ops = [op(-2.0*m, 0.30, 1.05, 2.30, 'door', fan=True, head=flat_head(), step=TRIM),
               op(1.0*m, 1.00, 1.30, 1.75, bars=2, sill=TRIM, head=flat_head()),
               op(-1.9*m, 3.85, 1.15, 1.60, bars=2, sill=TRIM, head=flat_head()),
               op(1.0*m, 3.85, 1.15, 1.60, bars=2, sill=TRIM, head=flat_head())]
        # rear: white casings on the brick, door with fanlight, kitchen, two tall upper sashes, a pipe on the party line
        back = dict(pipes=[(3.45, 0.0, 5.8, False)] if ox < 0 else [],
                    ops=[rdoor(-2.1*m, 0.15, 1.00, 2.15), rwin(0.9*m, 1.00, 1.30, 1.35, 'kit'),
                         rwin(-1.8*m, 3.85, 1.05, 1.50), rwin(1.0*m, 3.85, 1.05, 1.50)])
        unit(a, lod, dict(ox=ox, w=7.0, h=h, d=d, wall=BRICK, plinth=(INK, 'matte'), plinth_top=0.5, ops=ops,
                          backwins=back, sideL=ox < 0, sideR=ox > 0))
        if lod == 0:
            x = ox - 2.0*m                                                                # door case: pilasters and hood
            for s in (-1, 1):
                block(a, x + s*0.70 - 0.09, x + s*0.70 + 0.09, 0.30, 2.60, zf, zf + 0.10, *TRIM, skip='bu')
            block(a, x - 0.90, x + 0.90, 2.84, 2.96, zf, zf + 0.22, *TRIM, skip='b')
    top = roof(a, 0, 0, 14.0, d, h, 2.0, 'x', lod, over=0.22, gcol=BRICK)
    chimney(a, 0.0, 0, h + 0.8, top + 1.0, 1.7, 0.7, lod, BRICK, 4)
    chimney(a, 6.35, 0, h + 0.8, top + 0.9, 1.0, 0.7, lod, BRICK, 2)
    if lod < 2:
        block(a, -7.0, 7.0, h - 0.22, h, zf, zf + 0.30, *TRIM, skip='b')                  # cornice
        for sg in (-1, 1):                                                                 # gable ends
            for z in (-2.0, 2.0):
                sidewin(a, lod, sg, sg*7.0, z, 3.85, 1.00, 1.50)
            sidepipe(a, lod, sg, sg*7.0, -3.8, 0.5, h - 0.1)
            if lod == 0:
                sq(a, sg, sg*7.0, 0.03, 2.90, 3.10, -5.0, 5.0, *TRIM)                      # string course
    if lod == 0:
        block(a, -7.0, 7.0, h - 0.46, h - 0.22, zf, zf + 0.16, *TRIM, skip='bt')
        for k in range(10):
            x = -6.5 + k * 13.0 / 9
            block(a, x - 0.14, x + 0.14, h - 0.62, h - 0.46, zf, zf + 0.12, *TRIM, skip='bt')   # dentils


# ----------------------------------------------------------------------------
# island · 11 x 3.8 x 9 · Orkney: flagstone longhouse, thick coped gables, sandstone margins, roped roof
# ----------------------------------------------------------------------------
def island(a, lod):
    h, d = 3.8, 9.0
    zf = d / 2
    F, sand = STONEWORK, (SAND, 'stone')
    sur = ('surround', SAND, 'stone')
    ops = [op(-0.6, 0.12, 0.95, 1.95, 'door', head=sur, step=sand),
           op(-3.5, 1.05, 0.80, 0.90, sill=sand, head=sur), op(2.3, 1.05, 0.80, 0.90, sill=sand, head=sur),
           op(4.1, 1.05, 0.80, 0.90, sill=sand, head=sur)]
    rise, over = 1.9, 0.15
    # rear: a plain yard door and three small sashes in sandstone margins, a gutter under the short eave, one pipe
    back = dict(frame=sand, sill=sand, step=sand, head=sand, pipes=[(5.0, 0.0, 3.38, True)], gutter=(-5.3, 5.3, 3.73, over),
                ops=[rdoor(-0.4, 0.12, 0.95, 1.95, fan=False), rwin(-2.9, 1.05, 0.80, 0.90), rwin(2.2, 1.05, 0.80, 0.90),
                     rwin(4.0, 1.05, 0.80, 0.90)])
    top = unit(a, lod, dict(w=11.0, h=h, d=d, wall=F, ops=ops, backwins=back,
                            roof=dict(rise=rise, over=over, gov=0.0, gcol=F, coping=(0.50, 'stone', 'stone')),
                            chimneys=[dict(x=-4.85, sx=1.3, sz=1.0, col=F, cap=sand, pots=1, y1=h + rise + 1.1)]))
    if lod < 2:
        sidewin(a, lod, 1, 5.5, 1.2, 1.05, 0.70, 0.80, sand, (SAND, 'stone'), (SAND, 'stone'))   # small gable window
        # left gable, under the stack: a stout dressed sandstone breast from the foundation, stepping in to a flue
        # that runs up to the stack (0.20 proud, so x stays inside -5.70), with a vent slit high on the flue and a
        # small sash in the same lighting group as the other gables. Close 48 triangles, middle 22.
        xg = -5.5
        sideblock(a, -1, xg, 0.20, BASE, 3.90, -0.65, 0.65, SAND, 'stone', skip='u')
        sideblock(a, -1, xg, 0.20, 3.90, 5.35, -0.42, 0.42, SAND, 'stone', skip='u')
        sq(a, -1, xg - 0.20, 0.02, 4.55, 4.85, -0.14, 0.14, INK)
        sq(a, -1, xg, 0.02, 1.25, 2.05, 2.00, 2.60, GLASS, 'window')
        sq(a, -1, xg, 0.03, 2.05, 2.27, 1.88, 2.72, *sand)
        # right gable, rear half: a small store-loft vent under a sandstone head, and dressed stones up the rear
        # corner (two at the middle level, four close). Close 18 triangles, middle 8. Nothing lit.
        sq(a, 1, 5.5, 0.02, 2.35, 2.75, -3.45, -3.05, INK)
        sq(a, 1, 5.5, 0.03, 2.75, 2.93, -3.57, -2.93, *sand)
        for k in range(4 if lod == 0 else 2):
            y, ln = (0.30 + 0.85*k, 0.50 if k % 2 == 0 else 0.30) if lod == 0 else (0.30 + 1.70*k, 0.50)
            sq(a, 1, 5.5, 0.03, y, y + 0.45, -zf, -zf + ln, *sand)
    if lod == 0:
        sq(a, 1, 5.5, 0.03, 2.27, 2.35, -3.53, -2.97, *sand)                               # sill under the vent
        for y, z0, z1 in ((1.15, -2.95, -2.45), (3.05, -4.20, -3.75)):                     # two weathered flagstones in the wall
            sq(a, 1, 5.5, 0.02, y, y + 0.28, z0, z1, *sand)
        sq(a, -1, xg - 0.20, 0.025, 4.85, 4.91, -0.20, 0.20, *sand)                        # drip over the vent
        sq(a, -1, xg, 0.035, 1.62, 1.68, 2.00, 2.60, *TRIM)                                # meeting rail, sill and margins
        sideblock(a, -1, xg, 0.13, 1.13, 1.25, 1.90, 2.70, SAND, 'stone')
        sq(a, -1, xg, 0.03, 1.25, 2.05, 1.88, 2.00, *sand)
        sq(a, -1, xg, 0.03, 1.25, 2.05, 2.60, 2.72, *sand)
        for k in range(4):                                                                 # dressed stones up the street corner
            y, ln = 0.30 + 0.85*k, 0.50 if k % 2 == 0 else 0.30
            sq(a, -1, xg, 0.03, y, y + 0.45, zf - ln, zf, *sand)
        s = d / 2 + over
        e = h + 0.12 - rise * over / s
        for x in (-2.6, 0.9, 3.6):                                                        # wind ropes and weight stones
            a.beam((x, e + rise + 0.05, 0), (x, e + 0.07, s + 0.02), 0.05, DARK)
            a.box((x, e - 0.20, s + 0.06), (0.24, 0.28, 0.16), 'stone', 'stone')


# ----------------------------------------------------------------------------
# grid · 18 x 10 x 14 · Milton Keynes: cream slabs ('wall'), teal ribbon glass, dark piers, arcade, canopy
# ----------------------------------------------------------------------------
ALU, WARM = 0x2B3238, 0xE9C27A
GRID_SIGN = (0.0, 2.80, 8.04)                 # canopy fascia face; 6.4 wide x 0.36 high


def grid(a, lod):
    X, Z, h = 9.0, 7.0, 10.0
    OG = (TEALGLASS, 'office')
    if lod == 2:
        block(a, -X, X, BASE, h, -Z, Z, *WALL, skip='u')
        for y0, y1 in ((4.2, 6.3), (7.2, 9.1)):
            qf(a, -X, X, y0, y1, Z + 0.03, *OG)
            qr(a, X + 0.03, y0, y1, -Z, Z, *OG)
            ql(a, -X - 0.03, y0, y1, -Z, Z, *OG)
        block(a, -6.0, 2.0, h, h + 2.2, -5.0, 1.0, ZINC, 'metal', skip='u')
        return
    # glazed core, three deep slabs
    gx, gz = X - 0.35, Z - 0.35
    qf(a, -gx, gx, 4.2, h - 0.9, gz, *OG)
    qb(a, -gx, gx, 4.2, h - 0.9, -gz, *OG)
    qr(a, gx, 4.2, h - 0.9, -gz, gz, *OG)
    ql(a, -gx, 4.2, h - 0.9, -gz, gz, *OG)
    for y0, y1 in ((3.0, 4.2), (6.3, 7.2), (9.1, h)):
        block(a, -X, X, y0, y1, -Z, Z, *WALL)
    # ground floor: arcade recessed 2.2 m behind dark columns, lit lobby in the middle
    za = Z - 2.2
    ql(a, -X, BASE, 3.0, -Z, za, *WALL)
    qr(a, X, BASE, 3.0, -Z, za, *WALL)
    qb(a, -X, X, BASE, 3.0, -Z, *WALL)
    qf(a, -X, X, BASE, 0.0, Z, *WALL)                                                     # plinth under the arcade
    ql(a, -X, BASE, 0.0, za, Z, *WALL)
    qr(a, X, BASE, 0.0, za, Z, *WALL)
    qf(a, -X, X, 0.0, 0.5, za, ALU, 'metal')
    qf(a, -X, X, 0.5, 3.0, za, *OG)
    qf(a, -1.6, 1.6, 0.0, 2.6, za + 0.03, WARM, 'lit')
    cols = (-9, -6, -3, 0, 3, 6, 9) if lod == 0 else (-9, -3, 3, 9)
    for x in cols:
        xa, xb = max(-X, x - 0.25), min(X, x + 0.25)
        block(a, xa, xb, BASE, 3.0, Z - 0.5, Z, ALU, 'metal', skip='tu')
    # dark aluminium piers across the ribbons
    for y0, y1 in ((4.2, 6.3), (7.2, 9.1)):
        for x in ((-9, -7.5, -6, -4.5, -3, -1.5, 0, 1.5, 3, 4.5, 6, 7.5, 9) if lod == 0 else (-9, -3, 3, 9)):
            xa, xb = max(-X, x - 0.14), min(X, x + 0.14)
            block(a, xa, xb, y0, y1, gz, Z, ALU, 'metal', skip='btu')
        if lod == 0:
            for z in (-3.5, 0.0, 3.5):
                block(a, gx, X, y0, y1, z - 0.14, z + 0.14, ALU, 'metal', skip='ltu')
                block(a, -X, -gx, y0, y1, z - 0.14, z + 0.14, ALU, 'metal', skip='rtu')
    # cantilevered entrance canopy with a dark fascia (the sign area) and a lit soffit
    block(a, -3.2, 3.2, 2.62, 2.98, Z, Z + 1.0, *WALL, skip='b')
    block(a, -3.2, 3.2, 2.62, 2.98, Z + 1.0, Z + 1.04, FASCIA, skip='b')
    # stepped roof: louvred plant room, taller stair core
    block(a, -6.0, 2.0, h, h + 2.2, -5.0, 1.0, ZINC, 'metal', skip='u')
    block(a, 3.5, 7.5, h, h + 3.4, -5.5, -1.5, *WALL, skip='u')
    if lod == 1:
        return

    qu(a, -2.8, 2.8, 2.615, Z + 0.1, Z + 0.9, CREAM, 'glow')
    for x in (-6.0, 6.0):
        qu(a, x - 2.2, x + 2.2, 2.995, za + 0.5, za + 0.9, CREAM, 'glow')                 # arcade downlights
    for x in (-1.6, 0.0, 1.6):
        qf(a, x - 0.04, x + 0.04, 0.0, 2.6, za + 0.05, ALU, 'metal')                      # lobby door frames
    qf(a, -1.6, 1.6, 2.56, 2.64, za + 0.05, ALU, 'metal')
    # stair core light slot, plant louvres, roof plant and flues
    qf(a, 5.2, 5.8, h + 0.3, h + 3.0, -1.48, WARM, 'lit')
    qr(a, 7.52, h + 0.3, h + 3.0, -3.8, -3.2, WARM, 'lit')
    for k in range(4):
        qf(a, -5.6, 1.6, h + 0.35 + 0.45*k, h + 0.55 + 0.45*k, 1.03, DARK)
    for x in (-8.0, -7.0):
        block(a, x - 0.4, x + 0.4, h, h + 0.9, 3.0, 4.4, ZINC, 'metal', skip='u')
    for x in (-4.5, -3.3):
        a.tube((x, h + 2.2, -3.0), (x, h + 3.3, -3.0), 0.22, SILVER, 'metal', sides=6)
    block(a, 3.0, 8.0, h, h + 0.5, 2.0, 2.12, ALU, 'metal', skip='u')                     # roof screen
    # side elevation: full-height dark service panel with a glowing stair slot
    ql(a, -X - 0.03, 0.0, h, 1.0, 3.4, ALU, 'metal')
    ql(a, -X - 0.05, 0.4, h - 0.4, 2.0, 2.4, WARM, 'lit')
    qr(a, X + 0.02, 0.2, 2.6, -5.0, -2.0, ALU, 'metal')                                   # loading shutter


# ----------------------------------------------------------------------------
# forge · 20 x 9 x 14 · Sheffield: red brick mill, tall glazing between buttresses, sawtooth roof, stack
# ----------------------------------------------------------------------------
FORGE_SIGN = (0.0, 2.78, 7.03)                # stone panel over the yard door; 3.2 wide x 0.55 high


def forge(a, lod):
    X, Z, h = 10.0, 7.0, 9.0
    buff, arch = (BUFF, 'stone'), ('arch', BUFF, 'stone')
    ops = [op(x, 1.3, 2.5, 6.0, 'office', sill=buff, head=arch, r=0.22) for x in (-8, -4, 4, 8)]
    ops += [op(0, 3.4, 2.5, 3.9, 'office', sill=buff, head=arch, r=0.22), op(0, 0.10, 2.6, 2.30, 'door', r=0.25)]
    unit(a, lod, dict(w=2*X, h=h, d=2*Z, wall=BRICK, plinth=(ENGBLUE, 'stone'), plinth_top=0.6, ops=ops))
    # sawtooth roof: glazed north lights facing -X, slate slopes, brick gable teeth front and back
    for k in range(4):
        x0, x1 = -X + 5*k, -X + 5*k + 5
        ql(a, x0, h, h + 2.4, -Z, Z, TEALGLASS, 'office')
        a.face([(x1, h, -Z), (x0, h + 2.4, -Z), (x0, h + 2.4, Z), (x1, h, Z)], *SLATE)
        a.face([(x0, h, Z), (x1, h, Z), (x0, h + 2.4, Z)], *BRICK)
        a.face([(x0, h, -Z), (x0, h + 2.4, -Z), (x1, h, -Z)], *BRICK)
    a.tube((7.6, h - 0.5, -4.6), (7.6, 18.5, -4.6), 0.95, 'wall', 'stone', sides=(8, 6, 5)[lod], top=0.66)
    if lod == 2:
        return
    for x in (-9.65, -6, -2, 2, 6, 9.65):                                                 # buttresses with weathered caps
        block(a, x - 0.35, x + 0.35, BASE, 8.0, Z, Z + 0.35, *BRICK, skip='bu')
        a.face([(x - 0.35, 8.0, Z + 0.35), (x + 0.35, 8.0, Z + 0.35), (x + 0.35, 8.5, Z), (x - 0.35, 8.5, Z)], *buff)
    qf(a, -1.6, 1.6, 2.50, 3.05, Z + 0.03, *buff)                                         # blank stone panel for a sign
    if lod == 1:
        return
    block(a, -X, X, 8.5, 8.7, Z, Z + 0.07, *buff, skip='b')
    a.tube((7.6, 17.4, -4.6), (7.6, 17.9, -4.6), 0.80, BUFF, 'stone', sides=8, cap=False)
    qf(a, -0.03, 0.03, 0.10, 2.40, Z - 0.25 + 0.02, INK)                                  # yard door leaves
    for z in (-4.0, 0.0, 4.0):                                                            # flat side glazing
        qr(a, X + 0.02, 1.5, 7.2, z - 1.1, z + 1.1, TEALGLASS, 'office')
        ql(a, -X - 0.02, 1.5, 7.2, z - 1.1, z + 1.1, TEALGLASS, 'office')
        qr(a, X + 0.04, 1.3, 1.5, z - 1.25, z + 1.25, *buff)
        ql(a, -X - 0.04, 1.3, 1.5, z - 1.25, z + 1.25, *buff)


MODELS = [('granite', granite), ('harbour', harbour), ('inn', inn), ('brick', brick), ('grit', grit), ('harl', harl),
          ('croft', croft), ('linen', linen), ('island', island), ('grid', grid), ('forge', forge)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1, 2):
            a.asset(name, lod)
            fn(a, lod)
