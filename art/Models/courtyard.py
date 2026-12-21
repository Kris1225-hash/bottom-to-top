"""Bottom to Top · group 58 · Milton Keynes courtyard garden: courtlamp, courtbed. LOD 0 and 1, one body each.
Metres, +Y up, origin centred on the feet.

courtlamp · 4.00 m high. Foot flange 0.186 across with four fixings, base 0.152 across to y 0.34 with a small service
  door facing +Z, stem 0.085 across. A brass sleeve round the stem from y 3.40 to 3.50, where the festoon wire meets
  it at 3.45. Pressed steel mushroom reflector 0.87 across, rim at y 3.825 to 3.845, crown at 4.00. The opal diffuser
  hangs under it from y 3.64 to 3.825 ('lamp' material), held by a thin dark lip and six radial clips.
  Dark green 0x1F4A3C · opal 0xF4EEDD · brass 0xC9A24A.

courtbed · trough x +-1.35, z +-0.57, on two stubby feet (y 0 to 0.10); trough y 0.10 to 0.53 with a 35 mm chamfer on
  every vertical corner and an aggregate bevel round the top edge; soil at y 0.47. Four board marks a side, three
  drainage slots along each long side, a teal pressed steel plate on each end. Nine lavender plants meander along
  it: a grey-green mound, eight stiff narrow leaves and five flowering spikes each, the tallest tip at y 1.22;
  six gold flowers among them. Flower spikes: live 'paint', material 'leaf'. Plants stay inside x +-1.31, z +-0.47.

Triangles, counted by hand:  courtlamp 552 / 122 (ceiling 580 / 132) · courtbed 1057 / 214 (1120 / 224)
"""
from math import cos, sin, tau, pi, sqrt

GREEN, OPAL, BRASS, TEAL, CREAM = 0x1F4A3C, 0xF4EEDD, 0xC9A24A, 0x165762, 0xF0DCB1
STEEL, LAMP, BRS, DARK = (GREEN, 'paint'), (OPAL, 'lamp'), (BRASS, 'metal'), (0x10221C, 'matte')
CONC, CONC2, AGG, SOIL = (0xA9A69B, 'stone'), (0x9B988D, 'stone'), (0x7D7A70, 'stone'), (0x3B2B22, 'matte')
SAGE, SAGE2, GOLD, BLOOM = (0x7E9A86, 'leaf'), (0x55705E, 'leaf'), (0xF4C430, 'leaf'), ('paint', 'leaf')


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


def turn(a, prof, n, keys, drops=None):
    """Lathe prof = [(radius, y)] about the Y axis: 2n triangles a band, n where a radius is 0. keys[i] colours band i.
    drops[i] moves band i's reference point down (or, negative, up), for bands that face up, down or inward."""
    for i in range(len(prof) - 1):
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
# courtlamp
# ----------------------------------------------------------------------------
def courtlamp(a, lod):
    if lod == 1:
        turn(a, [(0.093, 0.0), (0.076, 0.02), (0.076, 0.34), (0.0425, 0.46), (0.0425, 3.64)], 5, [STEEL]*4)                    # [40] column
        turn(a, [(0.05, 3.40), (0.05, 3.50)], 5, [BRS])                                                                         # [10] sleeve
        turn(a, [(0.0425, 3.64), (0.30, 3.70), (0.405, 3.825), (0.435, 3.835), (0.30, 3.96), (0.0, 4.0)], 8,
             [LAMP, LAMP, DARK, STEEL, STEEL], drops=(-1.0, -1.0, -1.0, 1.0, 1.0))                                              # [72] diffuser, lip, reflector
        return
    # column: foot flange, base, taper, stem                                                        [100]
    turn(a, [(0.093, 0.0), (0.093, 0.016), (0.076, 0.020), (0.076, 0.34), (0.0425, 0.46), (0.0425, 3.58)], 10, [STEEL]*5,
         drops=(0.0, 1.0, 0.0, 0.0, 0.0))
    for k in range(4):                                                                            # [40] fixings on the flange
        t = pi/4 + pi/2*k
        x, z = 0.0845*cos(t), 0.0845*sin(t)
        block(a, x - 0.007, x + 0.007, 0.014, 0.028, z - 0.007, z + 0.007, BRS, skip='u')
    block(a, -0.028, 0.028, 0.10, 0.28, 0.066, 0.078, STEEL, skip='b')                            # [10] service door on the +Z flat
    block(a, 0.012, 0.022, 0.18, 0.20, 0.078, 0.083, BRS, skip='b')                               # [10] its lock
    turn(a, [(0.0, 3.40), (0.05, 3.40), (0.05, 3.50), (0.0, 3.50)], 10, [BRS]*3, drops=(-1.0, 0.0, 1.0))   # [40] brass sleeve where the festoon meets the stem
    # head: flare, opal diffuser, dark lip, rim, pressed reflector                                  [304]
    turn(a, [(0.0425, 3.56), (0.085, 3.64), (0.20, 3.655), (0.33, 3.72), (0.405, 3.825), (0.435, 3.825), (0.435, 3.845), (0.41, 3.90),
             (0.28, 3.965), (0.10, 3.995), (0.0, 4.0)], 16, [STEEL, LAMP, LAMP, LAMP, DARK, STEEL, STEEL, STEEL, STEEL, STEEL],
         drops=(-1.0, -1.0, -1.0, -1.0, -1.0, 0.0, 1.0, 1.0, 1.0, 1.0))
    for k in range(6):                                                                            # [48] radial clips holding the diffuser in the lip
        t = tau*k/6 + 0.3
        d, w = (cos(t), sin(t)), (-sin(t), cos(t))
        P = lambda r, s, y: (d[0]*r + w[0]*s, y, d[1]*r + w[1]*s)
        m = P(0.405, 0.0, 3.82)
        for q in ([P(0.37, -0.012, 3.805), P(0.44, -0.012, 3.805), P(0.44, 0.012, 3.805), P(0.37, 0.012, 3.805)],
                  [P(0.37, -0.012, 3.805), P(0.44, -0.012, 3.805), P(0.44, -0.012, 3.83), P(0.37, -0.012, 3.83)],
                  [P(0.37, 0.012, 3.805), P(0.44, 0.012, 3.805), P(0.44, 0.012, 3.83), P(0.37, 0.012, 3.83)],
                  [P(0.37, -0.012, 3.805), P(0.37, 0.012, 3.805), P(0.37, 0.012, 3.83), P(0.37, -0.012, 3.83)]):
            out(a, q, m, DARK)


# ----------------------------------------------------------------------------
# courtbed
# ----------------------------------------------------------------------------
XT, ZT, CH = 1.35, 0.57, 0.035


def plan(inset, y):
    """The trough's outline at height y, drawn in by inset: a rectangle with its four corners chamfered."""
    x, z = XT - inset, ZT - inset
    return [(sx, y, sz) for sx, sz in ((x - CH, z), (x, z - CH), (x, CH - z), (x - CH, -z), (CH - x, -z), (-x, CH - z), (-x, z - CH), (CH - x, z))]


def band(a, A, B, key, ref=None):
    """Quads between two outlines. With no ref, each face looks in towards the middle of the trough."""
    for k in range(len(A)):
        j = (k + 1) % len(A)
        q = [A[k], A[j], B[j], B[k]]
        m = cen(q)
        out(a, q, ref or (2.0*m[0], m[1], 2.0*m[2]), key)


def fan(a, P, key, ref):
    for k in range(1, len(P) - 1):
        out(a, [P[0], P[k], P[k + 1]], ref, key)


def blob(a, c, r, n, pad, seed=0.0):
    """A mound of foliage (pad 4n, tuft 2n triangles): darker underneath, lighter on top; its rim varies +-12 percent."""
    rim, sh = [], []
    for k in range(n):
        t = seed + tau*k/n
        f = 1.0 + 0.12*sin(2.3*k + 5.0*seed)
        rim.append((c[0] + r[0]*f*cos(t), c[1], c[2] + r[2]*f*sin(t)))
        sh.append((c[0] + 0.62*r[0]*f*cos(t), c[1] + 0.45*r[1], c[2] + 0.62*r[2]*f*sin(t)))
    hi, lo = (c[0], c[1] + 0.8*r[1], c[2]), (c[0], c[1] - 0.55*r[1], c[2])
    for k in range(n):
        j = (k + 1) % n
        out(a, [lo, rim[k], rim[j]], c, SAGE2)
        if pad:
            out(a, [rim[k], rim[j], sh[j]], c, SAGE2 if k % 2 else SAGE)
            out(a, [rim[k], sh[j], sh[k]], c, SAGE2 if k % 2 else SAGE)
            out(a, [sh[k], sh[j], hi], c, SAGE)
        else:
            out(a, [rim[k], rim[j], hi], c, SAGE)


def spike(a, b, tip, w, key):
    """A stiff narrow leaf or a stem: three faces from a small foot at b to a point. 3 triangles."""
    base = [(b[0] + w*cos(tau*k/3), b[1], b[2] + w*sin(tau*k/3)) for k in range(3)]
    for k in range(3):
        out(a, [base[k], base[(k + 1) % 3], tip], b, key)


def flower(a, b, top, key):
    """A flowering spike: a bare stem from b, then a slender head of bloom up to top. 9 triangles."""
    neck = (b[0] + 0.72*(top[0] - b[0]), top[1] - 0.17, b[2] + 0.72*(top[2] - b[2]))
    spike(a, b, (neck[0], neck[1] + 0.03, neck[2]), 0.008, SAGE)
    mid = (top[0], top[1] - 0.10, top[2])
    ring = [(mid[0] + 0.022*cos(tau*k/3 + 0.5), mid[1], mid[2] + 0.022*sin(tau*k/3 + 0.5)) for k in range(3)]
    for k in range(3):
        out(a, [neck, ring[k], ring[(k + 1) % 3]], mid, key)
        out(a, [ring[k], ring[(k + 1) % 3], top], mid, key)


def octa(a, c, r, key):
    eq = [(c[0] + r, c[1], c[2]), (c[0], c[1], c[2] + r), (c[0] - r, c[1], c[2]), (c[0], c[1], c[2] - r)]
    for k in range(4):
        j = (k + 1) % 4
        out(a, [(c[0], c[1] - r, c[2]), eq[k], eq[j]], c, key)
        out(a, [eq[k], eq[j], (c[0], c[1] + r, c[2])], c, key)


def courtbed(a, lod):
    core = (0.0, 0.3, 0.0)
    for sx in (-1, 1):
        x0, x1 = sorted((sx*0.60, sx*1.00))
        block(a, x0, x1, 0.0, 0.10, -0.47, 0.47, CONC2, skip='tu')                                # [16] two stubby feet
    soil = 0.47 if lod == 0 else 0.53
    if lod == 0:
        fan(a, plan(0.0, 0.10), CONC2, (0.0, 1.0, 0.0))                                           # [6] underside
        ys = (0.10, 0.21, 0.32, 0.43, 0.495)
        for i in range(4):                                                                        # [64] four board marks a side
            band(a, plan(0.0, ys[i]), plan(0.0, ys[i + 1]), CONC if i % 2 == 0 else CONC2, core)
    else:
        band(a, plan(0.0, 0.10), plan(0.0, 0.495), CONC, core)                                    # [16]
    band(a, plan(0.0, 0.495), plan(0.03, 0.53), AGG, core)                                        # [16] aggregate bevel
    band(a, plan(0.03, 0.53), plan(0.09, 0.53), CONC, (0.0, 0.0, 0.0))                            # [16] rim
    if lod == 0:
        band(a, plan(0.09, 0.53), plan(0.09, 0.47), CONC2)                                        # [16] inside of the rim, down to the soil
    fan(a, plan(0.09, soil), SOIL, (0.0, 0.0, 0.0))                                               # [6] soil (level with the rim at the middle level)
    plants = []
    for k in range(9):
        r = 0.18 + 0.03*((2*k) % 3)/2
        plants.append((-1.0 + 0.25*k, 0.16*sin(1.7*k + 0.4), r))
    if lod == 1:
        for k, (x, z, r) in enumerate(plants):
            blob(a, (x, 0.56, z), (r*1.15, 0.2, r*1.15), 5, False, seed=0.8*k)                    # [90]
            for i in range(2):
                t = 1.9*k + 2.7*i
                spike(a, (x + 0.05*cos(t), 0.62, z + 0.05*sin(t)), (x + 0.12*cos(t), 1.00 + 0.11*((k + i) % 3), z + 0.12*sin(t)), 0.025, BLOOM)   # [54]
        return
    for sz in (-1, 1):                                                                            # [12] drainage slots near the foot of each long side
        for x in (-0.80, 0.0, 0.80):
            out(a, [(x - 0.10, 0.12, sz*(ZT + 0.005)), (x + 0.10, 0.12, sz*(ZT + 0.005)), (x + 0.10, 0.15, sz*(ZT + 0.005)), (x - 0.10, 0.15, sz*(ZT + 0.005))],
                core, (0x1B1D1C, 'matte'))
    for sx in (-1, 1):                                                                            # [20] teal pressed steel plate on each end
        x0, x1 = sorted((sx*XT, sx*(XT + 0.006)))
        block(a, x0, x1, 0.25, 0.43, -0.30, 0.30, (TEAL, 'paint'), skip='l' if sx > 0 else 'r')
    for k, (x, z, r) in enumerate(plants):
        blob(a, (x, 0.55, z), (r, 0.16, r), 6, True, seed=0.8*k)                                  # [216] mounds, bedded in the soil
        for i in range(8):                                                                        # [216] stiff narrow leaves
            t = tau*i/8 + 0.5*k
            rr = r + 0.07 + 0.03*((i + k) % 3)/2
            spike(a, (x + 0.4*r*cos(t), 0.58, z + 0.4*r*sin(t)), (x + rr*cos(t), 0.72 + 0.04*((i*3 + k) % 4), z + rr*sin(t)), 0.016, SAGE if i % 2 else SAGE2)
        for i in range(5):                                                                        # [405] flowering spikes, each its own height and lean
            t = tau*i/5 + 1.3*k
            h = 0.98 + 0.06*((i*2 + k) % 5)
            flower(a, (x + 0.35*r*cos(t), 0.62, z + 0.35*r*sin(t)), (x + (0.5*r + 0.06)*cos(t), h, z + (0.5*r + 0.06)*sin(t)), BLOOM)
    for k, dx, dz in ((1, 0.08, 0.05), (1, -0.07, -0.08), (4, 0.09, -0.04), (4, -0.06, 0.09), (7, 0.07, 0.07), (7, -0.09, -0.02)):
        x, z, r = plants[k]
        octa(a, (x + dx, 0.655, z + dz), 0.03, GOLD)                                              # [48] a few gold flowers


def create(a):
    for name, fn in (('courtlamp', courtlamp), ('courtbed', courtbed)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
