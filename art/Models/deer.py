"""Bottom to Top · group 23 · Highland red deer: stag, hind.

Game axes: +X right, +Y up, +Z front (the deer face +Z). Origin on the ground
between the fore and hind feet. Eleven parts each, authored in root coordinates
(pivots are not subtracted): body, neck, head, lf, rf, lh, rh and the four
*_lower legs. l is x negative, r x positive, f fore (+z), h hind (-z).
Both models and both levels are built by the same calls from one table of
stations, so joints, part names and sole positions match; the hind is the stag
scaled by 0.84 and slimmed, without mane or antlers.

Stag (hind = these x 0.84):
  pivots  neck (0, 1.08, 0.42) · head (0, 1.68, 0.80)
          shoulders (+-0.13, 0.92, 0.36) · carpus (+-0.115, 0.50, 0.40)
          hips (+-0.13, 0.98, -0.40) · hocks (+-0.13, 0.56, -0.50)
  soles   fore (+-0.115, 0, 0.44) · hind (+-0.13, 0, -0.385)
"""
from math import cos, sin, tau, sqrt

COAT, COAT2, BACK, BELLY, RUMP, CHOC, CHOC2, MANE = 0x9A5A32, 0x8E5330, 0x6E4228, 0xC9A77A, 0xE2CBA0, 0x4A3020, 0x553826, 0x3A2619
LEG, HOOF, NOSE, EYE, EAR_IN, ANTLER, TIP = 0x8A5632, 0x1E1A18, 0x221C1A, 0x0E0C0C, 0xE3AE8C, 0xB89B72, 0xE6D8B8
EAR_DEEP, ROOT, ROOT2 = 0xC98C6C, 0x6A4C32, 0x8A6A46                                           # warm ear hollow; darker antler roots
UP = (0.0, 1.0, 0.0)
FWD = (0.0, 0.0, 1.0)


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c (used only for small rigid details)."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(v[i] for v in pts) / len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def loft(a, st, n, tone, cap0=None, cap1=None, jit=None, phase=0.0):
    """Faceted skin over stations (centre, direction in the YZ plane, rx, ry), which must advance along their direction.
    tone(band, k) -> colour. cap0 / cap1 = (point, colour) close the first / last ring with a fan. Fixed winding."""
    rings = []
    for l, (c, d, rx, ry) in enumerate(st):
        ring = []
        for k in range(n):
            t = tau * (k + 0.5 + phase) / n
            j = jit(l, k) if jit else 1.0
            w = ry * j * sin(t)
            ring.append((c[0] + rx*j*cos(t), c[1] + w*d[2], c[2] - w*d[1]))
        rings.append(ring)
    for l in range(len(st) - 1):
        r0, r1 = rings[l], rings[l + 1]
        for k in range(n):
            j = (k + 1) % n
            a.face([r0[k], r0[j], r1[j]], tone(l, k), 'matte')
            a.face([r0[k], r1[j], r1[k]], tone(l, k), 'matte')
    if cap0:
        for k in range(n):
            a.face([rings[0][(k + 1) % n], rings[0][k], cap0[0]], cap0[1], 'matte')
    if cap1:
        for k in range(n):
            a.face([rings[-1][k], rings[-1][(k + 1) % n], cap1[0]], cap1[1], 'matte')


def spar(a, p, q, r0, r1, n, col, mat='matte', tip=False):
    """Tapered n-sided spar from p to q (antler beams and tines). tip closes it to a point at q."""
    ax = unit(sub(q, p))
    u = unit(cross(ax, (1.0, 0.0, 0.0)) if abs(ax[0]) < 0.9 else cross(ax, UP))
    v = cross(ax, u)
    ra = [tuple(p[i] + r0*(u[i]*cos(tau*k/n) + v[i]*sin(tau*k/n)) for i in range(3)) for k in range(n)]
    rb = [tuple(q[i] + r1*(u[i]*cos(tau*k/n) + v[i]*sin(tau*k/n)) for i in range(3)) for k in range(n)]
    mid = tuple((p[i] + q[i]) / 2 for i in range(3))
    for k in range(n):
        j = (k + 1) % n
        if tip:
            out(a, [ra[k], ra[j], q], mid, col, mat)
        else:
            out(a, [ra[k], ra[j], rb[j], rb[k]], mid, col, mat)


# ----------------------------------------------------------------------------
# one deer
# ----------------------------------------------------------------------------
def deer(a, lod, stag):
    near = lod == 0
    k = 1.0 if stag else 0.84                                                                 # overall scale
    slim = 1.0 if stag else 0.90                                                              # the hind is narrower in the body
    nk = 1.0 if stag else 0.80                                                                # and much finer in the neck

    def C(x, y, z):
        return (x*k, y*k, z*k)

    def S(c, d, rx, ry, f=1.0):
        return (C(*c), d, rx*k*f, ry*k*f)

    wob = (lambda l, i: 1 + 0.035 * sin(1.9*l + 2.7*i)) if near else None

    # ---- body: torso, rump patch, tail -------------------------------------------------
    a.part('body', (0.0, 0.0, 0.0))
    nb = 12 if near else 6

    def body_tone(l, i, last):
        s = sin(tau * (i + 1 + 0.5) / nb)
        if s < -0.6:
            return BELLY
        if l == 0 and s > -0.2:
            return RUMP                                                                       # light tan rump patch
        if s > 0.92:
            return BACK                                                                       # darker line along the spine
        return COAT if (l + i) % 2 else COAT2

    if near:
        torso = [((0, 0.98, -0.58), 0.165, 0.200), ((0, 0.99, -0.36), 0.215, 0.215), ((0, 0.99, -0.08), 0.200, 0.190),
                 ((0, 0.95, 0.20), 0.225, 0.255), ((0, 0.95, 0.40), 0.215, 0.275), ((0, 0.98, 0.54), 0.150, 0.200)]
    else:
        torso = [((0, 0.98, -0.58), 0.165, 0.200), ((0, 0.99, -0.34), 0.215, 0.215), ((0, 0.95, 0.30), 0.225, 0.268),
                 ((0, 0.98, 0.54), 0.150, 0.200)]
    loft(a, [S(c, FWD, rx * slim, ry) for c, rx, ry in torso], nb, lambda l, i: body_tone(l, i, len(torso) - 2),
         cap0=(C(0, 0.99, -0.68), RUMP), cap1=(C(0, 0.98, 0.60), COAT2), jit=wob, phase=0.5)
    tail = [C(-0.035, 1.10, -0.60), C(0.035, 1.10, -0.60), C(0.0, 1.13, -0.70)]
    tt = C(0.0, 0.93, -0.735)
    for i in range(3):
        out(a, [tail[i], tail[(i + 1) % 3], tt], C(0, 1.05, -0.62), COAT2 if i else BACK)

    # ---- neck (and the stag's mane) ----------------------------------------------------
    P = [(0, 1.02, 0.46), (0, 1.27, 0.64), (0, 1.50, 0.75), (0, 1.68, 0.80)]
    R = [(0.17, 0.21), (0.13, 0.16), (0.10, 0.115), (0.085, 0.09)]
    dn = [unit(sub(P[1], P[0])), unit(sub(P[2], P[0])), unit(sub(P[3], P[1])), unit(sub(P[3], P[2]))]
    # a fixed crest at the top front of the ribcage, just inside the neck's base ring: it stays with the body and
    # closes the joint when the neck tips down to graze
    pf = nk * 0.93
    loft(a, [S((0, 0.95, 0.38), dn[0], 0.17, 0.21, pf), S((0, 1.08, 0.50), dn[0], 0.15, 0.18, pf)], 6 if near else 4,
         lambda l, i: (CHOC2 if stag else COAT2), cap1=(C(0, 1.15, 0.55), CHOC2 if stag else COAT2))
    a.part('neck', C(0, 1.08, 0.42))
    nn = 8 if near else 5
    idx = (0, 1, 2, 3) if near else (0, 1, 3)

    def neck_tone(l, i):
        s = sin(tau * (i + 1) / nn)
        if stag:
            return CHOC if (l + i) % 2 else CHOC2
        return BELLY if s < -0.7 else (COAT2 if (l + i) % 2 else BACK)

    loft(a, [S(P[i], dn[i], R[i][0], R[i][1], nk) for i in idx], nn, neck_tone)
    if stag:
        # shaggy ruff low on the throat and chest, a size larger than the neck it hangs from
        M = [((0, 0.98, 0.50), 0.16, 0.21), ((0, 1.20, 0.67), 0.145, 0.175), ((0, 1.44, 0.755), 0.09, 0.10)]
        md = [unit((0, 0.74, 0.50)), unit((0, 0.85, 0.42)), unit((0, 0.93, 0.33))]
        mi = (0, 1, 2) if near else (0, 2)
        loft(a, [S(M[i][0], md[i], M[i][1], M[i][2]) for i in mi], 6 if near else 4, lambda l, i: MANE,
             jit=(lambda l, i: 1 + 0.07 * sin(2.3*l + 1.9*i)) if near else None)

    # ---- head: tapered skull and muzzle, dark eyes, big ears, the stag's antlers --------
    B = (0, 1.68, 0.80)
    dh = unit((0, -0.33, 0.94))
    vh = (0.0, dh[2], -dh[1])
    L = 0.37

    def H(x, t, w):
        return C(x, B[1] + t*dh[1] + w*vh[1], B[2] + t*dh[2] + w*vh[2])

    def HS(t, rx, ry):
        return (H(0, t, 0), dh, rx*k, ry*k)

    a.part('head', C(*B))
    nh = 6 if near else 4
    g = 1.0 if near else 1.25                                                                 # four-sided rings need a little more radius
    skull = [(-0.05, 0.075, 0.085), (0.08, 0.085, 0.095), (0.22, 0.060, 0.066), (L, 0.040, 0.043)] if near else \
            [(-0.05, 0.075, 0.085), (0.10, 0.082, 0.092), (L, 0.040, 0.043)]

    def head_tone(l, i):
        s = sin(tau * (i + 1) / nh)
        if s < -0.5:
            return BELLY                                                                      # pale jaw and chin
        if l == len(skull) - 2:
            return BACK                                                                       # darker bridge of the nose
        return COAT if (l + i) % 2 else COAT2

    loft(a, [HS(t, rx*g, ry*g) for t, rx, ry in skull], nh, head_tone, cap1=(H(0, L + 0.01, 0), NOSE))
    for s in (-1, 1):
        if near:
            c = H(0, 0.10, 0.035)                                                             # dark eye set into the side of the skull
            base = [H(s*0.066, 0.075, 0.035), H(s*0.066, 0.10, 0.058), H(s*0.066, 0.125, 0.035), H(s*0.066, 0.10, 0.012)]
            tip = H(s*0.090, 0.10, 0.035)
            for i in range(4):
                out(a, [base[i], base[(i + 1) % 4], tip], c, EYE, 'rubber')
        # ear: a broad cupped leaf held out to the side, not upright. Root inside the skull, two edge points that
        # stand forward of a sunk midrib, a soft tip; warm inside.
        er, et = H(s*0.050, -0.02, 0.045), H(s*0.235, -0.065, 0.125)
        ef, eb, em = H(s*0.155, 0.035, 0.125), H(s*0.140, -0.115, 0.110), H(s*0.145, -0.045, 0.070)
        if near:
            a.face([er, ef, em], EAR_IN, 'matte')
            a.face([er, em, eb], EAR_DEEP, 'matte')
            a.face([ef, et, em], EAR_DEEP, 'matte')
            a.face([em, et, eb], EAR_IN, 'matte')
        else:
            a.face([er, ef, et], EAR_IN, 'matte')
            a.face([er, et, eb], EAR_DEEP, 'matte')
        if stag:
            # antler: a heavy beam on a burr, curving back and out, then up and forward again at the top; brow, bez and
            # tray tines reach forward and curl up, a forked crown. The two sides differ a little in every tine.
            beam = [(0.050, 1.730, 0.840), (0.130, 1.880, 0.740), (0.220, 2.050, 0.640), (0.300, 2.220, 0.600), (0.310, 2.340, 0.660),
                    (0.260, 2.420, 0.770)]
            rad = [0.046, 0.038, 0.031, 0.025, 0.018]
            tone = [ROOT, ROOT2, ANTLER, ANTLER, TIP]
            if not near:
                beam, rad, tone = [beam[0], beam[2], beam[4], beam[5]], [0.050, 0.034, 0.020], [ROOT, ANTLER, TIP]
            na = 4 if near else 3
            Q = lambda p: C(s*p[0], p[1], p[2])
            for i in range(len(beam) - 1):
                last = i == len(beam) - 2
                spar(a, Q(beam[i]), Q(beam[i + 1]), rad[i]*k, 0.0 if last else rad[i + 1]*k, na, tone[i], tip=last)
            if near:
                spar(a, Q((0.046, 1.715, 0.850)), Q((0.056, 1.745, 0.830)), 0.058*k, 0.058*k, na, ROOT)   # burr
            u = 1.0 + 0.10*s                                                                  # uneven: longer brow on one side, longer tray on the other

            def tine(p, bend, tip, r):
                """From a point on the beam through a bend to the tip; the medium level goes straight to the tip."""
                if near:
                    spar(a, Q(p), Q(bend), r*k, r*0.6*k, na, ANTLER)
                    spar(a, Q(bend), Q(tip), r*0.6*k, 0.0, na, TIP, tip=True)
                else:
                    spar(a, Q(p), Q(tip), r*1.15*k, 0.0, na, TIP, tip=True)

            tine((0.075, 1.790, 0.805), (0.100, 1.860, 0.80 + 0.19*u), (0.110, 1.975, 0.80 + 0.27*u), 0.026)       # brow
            tine((0.205, 2.020, 0.655), (0.270, 2.110, 0.66 + 0.15/u), (0.290, 2.225, 0.66 + 0.21/u), 0.021)       # tray
            # crown, outer point (the medium beam runs straighter, so it starts where that beam actually is)
            tine((0.298, 2.215, 0.600) if near else (0.271, 2.215, 0.651), (0.380, 2.290, 0.560), (0.40 + 0.03*u, 2.365, 0.53), 0.017)
            if near:
                tine((0.128, 1.875, 0.742), (0.165, 1.965, 0.74 + 0.15/u), (0.175, 2.070, 0.74 + 0.20/u), 0.022)   # bez
                tine((0.309, 2.330, 0.655), (0.340, 2.385, 0.570), (0.345, 2.415, 0.50 - 0.03*u), 0.014)          # crown, rear point

    # ---- legs --------------------------------------------------------------------------
    nl = 8 if near else 4
    lg = 1.0 if near else 1.30

    def column(x, st):
        return [S((x, y, z), UP, rx*lg, rz*lg) for y, z, rx, rz in st]

    for name, sx in (('lf', -1), ('rf', 1)):
        x = sx * 0.115
        # shoulder and forearm: from just below the carpus up into the chest
        a.part(name, C(sx*0.13, 0.92, 0.36))
        upper = [(0.47, 0.402, 0.031, 0.036), (0.52, 0.400, 0.034, 0.040), (0.74, 0.385, 0.056, 0.082), (0.98, 0.360, 0.072, 0.130)] if near else \
                [(0.47, 0.402, 0.031, 0.036), (0.74, 0.385, 0.056, 0.082), (0.98, 0.360, 0.072, 0.130)]
        loft(a, column(sx*0.125, upper), nl, lambda l, i: COAT if (l + i) % 2 else COAT2)
        # cannon and hoof: carpus knob overlapping the forearm, fine cannon, fetlock, pastern, dark cloven-toed hoof on y=0
        a.part(name + '_lower', C(x, 0.50, 0.40))
        lower = [(0.0, 0.440, 0.034, 0.048), (0.05, 0.425, 0.030, 0.040), (0.07, 0.420, 0.026, 0.030), (0.11, 0.405, 0.029, 0.033),
                 (0.15, 0.400, 0.023, 0.027), (0.46, 0.400, 0.027, 0.032), (0.50, 0.402, 0.037, 0.043), (0.55, 0.400, 0.033, 0.038)] if near else \
                [(0.0, 0.440, 0.034, 0.048), (0.06, 0.422, 0.028, 0.036), (0.46, 0.400, 0.026, 0.031), (0.55, 0.400, 0.034, 0.040)]
        tones = [HOOF, HOOF, LEG, LEG, LEG, LEG, COAT2] if near else [HOOF, LEG, LEG]
        loft(a, column(x, lower), nl, lambda l, i: tones[l], cap0=(C(x, 0.0, 0.440), HOOF))
    for name, sx in (('lh', -1), ('rh', 1)):
        x = sx * 0.13
        # haunch and gaskin: from just below the hock, forward to the stifle, up into the hip
        a.part(name, C(x, 0.98, -0.40))
        upper = [(0.50, -0.505, 0.032, 0.044), (0.57, -0.495, 0.040, 0.058), (0.80, -0.310, 0.066, 0.115), (1.02, -0.400, 0.082, 0.170)] if near else \
                [(0.50, -0.505, 0.032, 0.044), (0.80, -0.310, 0.066, 0.115), (1.02, -0.400, 0.082, 0.170)]
        loft(a, column(x, upper), nl, lambda l, i: COAT if (l + i) % 2 else COAT2)
        # the backward hock, a long cannon stepping forward to the fetlock, hoof on y=0
        a.part(name + '_lower', C(x, 0.56, -0.50))
        lower = [(0.0, -0.385, 0.034, 0.048), (0.05, -0.400, 0.030, 0.040), (0.07, -0.405, 0.026, 0.030), (0.11, -0.420, 0.029, 0.034),
                 (0.15, -0.430, 0.023, 0.028), (0.50, -0.495, 0.028, 0.036), (0.56, -0.505, 0.038, 0.054), (0.62, -0.500, 0.034, 0.045)] if near else \
                [(0.0, -0.385, 0.034, 0.048), (0.06, -0.402, 0.028, 0.036), (0.50, -0.495, 0.028, 0.036), (0.62, -0.500, 0.036, 0.048)]
        tones = [HOOF, HOOF, LEG, LEG, LEG, LEG, COAT2] if near else [HOOF, LEG, LEG]
        loft(a, column(x, lower), nl, lambda l, i: tones[l], cap0=(C(x, 0.0, -0.385), HOOF))
    a.part('body', (0.0, 0.0, 0.0))


def stag(a, lod):
    deer(a, lod, True)


def hind(a, lod):
    deer(a, lod, False)


MODELS = [('stag', stag), ('hind', hind)]


def create(a):
    for name, fn in MODELS:
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
