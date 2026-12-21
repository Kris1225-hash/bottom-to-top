"""Bottom to Top · group 55 · Freehub rider kit: cyclelid and cyclegrip. One close level each, one part each.

cyclelid · part 'head', pivot (0, 1.50, -0.005), in the metres of portraitlead: +X the figure's right-hand side of the screen,
+Y up, +Z the nose. A vented helmet that sits over the crown of the courier's cap and leaves the cap in place.
  shell   x +-0.1125, z -0.158 to +0.124, y 1.685 at the front rim (1.655 at the back, which dips) to 1.827
          inside, at the rim, its half-width is 0.095 and its half-depths 0.112 front and 0.127 back, measured from
          z -0.008: clear of the cap (0.088, and 0.100 / 0.112 from z -0.005)
  the cap's peak (y 1.658 to 1.674, out to z 0.168) shows under the front rim; nothing comes below y 1.685 in front
  straps  a V either side of each ear, meeting at (+-0.090, 1.582, -0.008), then under the chin at y 1.521
  back    retention band and adjustment wheel at (0, 1.648, -0.142); warm reflective patch on the shell above it
Light on top (salt-white shell and ribs, a teal centre rib and rim), dark underneath (navy liner, navy vents).

cyclegrip · part 'body', pivot (0, 0, 0): the right hand on a grip of radius 0.017 along X, x -0.060 to +0.060. +Z forwards.
Described round the grip: bearing 0 is up (+Y), 90 forwards (+Z), 180 underneath. Knuckles at bearing -35, fingers
over the top, down the front and back under to bearing 195; index at x -0.0335, little finger at +0.031. The thumb
runs under the grip from the index side and ends at (-0.033, -0.033, 0.024). Nothing of the hand is further
forward than z 0.037, so the lever at (y -0.015, z 0.045) is clear. Cuff: axis -Z, centred (0, 0.015, -0.092),
outer radius 0.037, closed end at z -0.110 where the sleeve goes in. Only the fingers' inner faces come within
1.5 mm of the grip.

Fixed colours: navy 0x1B2F4A / 0x22395A, teal 0x398D8A, ember 0xE4472B, salt 0xF4EFE2. The reflective patch is amber
0xF4A12C with material 'lit'.

Triangles, counted by hand:  cyclelid 738 (ceiling 900) · cyclegrip 662 (720)
"""
from math import cos, sin, tau, pi, sqrt, radians

NAVY, NAVY2, TEAL, EMBER, SALT, DARK, PAD = 0x1B2F4A, 0x22395A, 0x398D8A, 0xE4472B, 0xF4EFE2, 0x121C2A, 0x0E1622


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def add(p, q, k=1.0):
    return (p[0] + q[0]*k, p[1] + q[1]*k, p[2] + q[2]*k)


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


def cen(pts):
    return tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))


def out(a, pts, c, col, mat='matte'):
    """Face wound so it looks away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    if dot(n, sub(cen(pts), c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), col, mat)


def skin(a, rings, tone, first=None, last=None, capkey=None):
    """Closed skin over a run of rings that advance from one to the next. Winding is decided once from the first
    band and held throughout. tone(band, i) -> (colour, material). Ends are closed with a fan to first / last
    (default: the end ring's centre). 2n triangles a band and n for each end."""
    n = len(rings[0])
    mid = cen(rings[0] + rings[1])
    q = (rings[0][0], rings[0][1], rings[1][1])
    flip = dot(cross(sub(q[1], q[0]), sub(q[2], q[0])), sub(cen(list(q)), mid)) < 0

    def tri(p, q, r, key):
        a.face([p, r, q] if flip else [p, q, r], *key)
    for l in range(len(rings) - 1):
        r0, r1 = rings[l], rings[l + 1]
        for i in range(n):
            j = (i + 1) % n
            tri(r0[i], r0[j], r1[j], tone(l, i))
            tri(r0[i], r1[j], r1[i], tone(l, i))
    a0, a1 = first or cen(rings[0]), last or cen(rings[-1])
    for i in range(n):
        j = (i + 1) % n
        tri(rings[0][j], rings[0][i], a0, capkey or tone(0, i))
        tri(rings[-1][i], rings[-1][j], a1, capkey or tone(len(rings) - 2, i))


def path_rings(stations, n, ref):
    """Round rings along a path of (centre, radius): each ring is square to the path at that point."""
    rings = []
    for k, (c, r) in enumerate(stations):
        t = unit(sub(stations[min(k + 1, len(stations) - 1)][0], stations[max(k - 1, 0)][0]))
        u = unit(cross(t, ref))
        v = cross(t, u)
        rings.append([tuple(c[i] + r*(u[i]*cos(tau*j/n) + v[i]*sin(tau*j/n)) for i in range(3)) for j in range(n)])
    return rings


def ribbon(a, p, q, w, n_out, t, col, mat='matte'):
    """A flat strap from p to q, w wide, t thick, lying with its face towards n_out. 12 triangles."""
    u = unit(sub(q, p))
    wd = unit(cross(n_out, u))
    nn = unit(cross(u, wd))
    C = [add(add(e, wd, sw*w/2), nn, sn*t/2) for e in (p, q) for sw, sn in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m = cen(C)
    for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        out(a, [C[i] for i in f], m, col, mat)


# ----------------------------------------------------------------------------
# cyclelid
# ----------------------------------------------------------------------------
A, BF, BK, Z0, N = 0.1125, 0.132, 0.150, -0.008, 16
#         scale  y      how far the back dips
RINGS = ((0.985, 1.685, 0.030), (1.0, 1.705, 0.014), (0.93, 1.760, 0.0), (0.74, 1.792, 0.0), (0.45, 1.810, 0.0))
CROWN = (0.0, 1.818, Z0)


def hp(s, y, th, dip=0.0):
    """A point of the shell: th is the bearing from the nose round towards +X."""
    c = cos(th)
    return (A*s*sin(th), y - dip*max(-c, 0.0)**2, Z0 + (BF if c >= 0 else BK)*s*c)


def top_y(x, w):
    """Height of the shell over the point (x, w), w being z measured from Z0 as a share of the half length."""
    s = min(sqrt((x/A)**2 + w*w), 1.0)
    prof = ((0.0, 1.818), (0.45, 1.810), (0.74, 1.792), (0.93, 1.760), (1.0, 1.705))
    for (s0, y0), (s1, y1) in zip(prof, prof[1:]):
        if s <= s1:
            return y0 + (y1 - y0)*(s - s0)/(s1 - s0)
    return prof[-1][1]


def on_top(x, w, lift):
    return (x, top_y(x, w) + lift, Z0 + w*(BF if w >= 0 else BK))


def cyclelid(a):
    core = (0.0, 1.72, Z0)
    R = [[hp(s, y, tau*k/N, d) for k in range(N)] for s, y, d in RINGS]
    for i in range(4):                                                                            # [128] shell: teal rim, salt-white above
        for k in range(N):
            j = (k + 1) % N
            out(a, [R[i][k], R[i][j], R[i + 1][j], R[i + 1][k]], core, TEAL if i == 0 else SALT, 'paint')
    for k in range(N):
        out(a, [R[4][k], R[4][(k + 1) % N], CROWN], core, SALT, 'paint')                          # [16]
    inner = [hp(0.985*0.86, 1.689, tau*k/N, 0.030) for k in range(N)]
    liner = [hp(0.80, 1.745, tau*k/N) for k in range(N)]
    for k in range(N):                                                                            # [64] dark underneath: rim and liner
        j = (k + 1) % N
        out(a, [R[0][k], R[0][j], inner[j], inner[k]], (0.0, 1.80, Z0), DARK)
        out(a, [inner[k], inner[j], liner[j], liner[k]], cen([R[1][k], R[1][j]]), NAVY)
    # five raised ribs from front to back; the centre one teal                                    [260]
    for u in (-0.072, -0.036, 0.0, 0.036, 0.072):
        L = sqrt(0.86 - ((abs(u) + 0.011)/A)**2)                                                  # both edges of the rib stay on the shoulder of the shell
        col = TEAL if u == 0.0 else SALT
        st = [L*cos(pi*k/8) for k in range(9)]
        T = [[on_top(u + sx*0.011, w, 0.009) for sx in (-1, 1)] for w in st]
        Bt = [[on_top(u + sx*0.011, w, -0.006) for sx in (-1, 1)] for w in st]
        for k in range(8):
            m = cen(Bt[k] + Bt[k + 1])
            out(a, [T[k][0], T[k][1], T[k + 1][1], T[k + 1][0]], m, col, 'paint')
            for e in (0, 1):
                out(a, [Bt[k][e], T[k][e], T[k + 1][e], Bt[k + 1][e]], m, col, 'paint')
        for k, nb in ((0, 1), (8, 7)):
            out(a, [Bt[k][0], Bt[k][1], T[k][1], T[k][0]], cen(Bt[nb]), col, 'paint')
    # dark vents in the channels between the ribs: front, back, and two over the crown           [40]
    for xg, w0, w1 in [(x, w0, w1) for x in (-0.054, -0.018, 0.018, 0.054) for w0, w1 in ((0.30, 0.62), (-0.62, -0.30))] + \
                      [(-0.018, -0.12, 0.12), (0.018, -0.12, 0.12)]:
        if abs(xg) > 0.05:
            w0, w1 = w0*0.8, w1*0.8
        wm = (w0 + w1)/2
        for wa, wb in ((w0, wm), (wm, w1)):
            out(a, [on_top(xg - 0.007, wa, 0.004), on_top(xg + 0.007, wa, 0.004), on_top(xg + 0.007, wb, 0.004), on_top(xg - 0.007, wb, 0.004)],
                core, NAVY)
    # straps: a V either side of each ear, then down under the chin, with a buckle and two sliders   [144]
    for s in (-1, 1):
        J, side = (s*0.090, 1.582, -0.008), (s*1.0, 0.0, 0.0)
        ribbon(a, (s*0.100, 1.700, 0.035), J, 0.014, side, 0.003, DARK)
        ribbon(a, (s*0.096, 1.695, -0.070), J, 0.014, side, 0.003, DARK)
        C1, C2 = (s*0.066, 1.538, 0.012), (s*0.030, 1.521, 0.044)
        ribbon(a, J, C1, 0.014, (s*0.9, -0.4, 0.0), 0.003, DARK)
        ribbon(a, C1, C2, 0.014, (s*0.5, -0.8, 0.3), 0.003, DARK)
        ribbon(a, add(J, (0.0, 0.012, 0.0)), add(J, (0.0, -0.012, 0.0)), 0.020, side, 0.007, TEAL)   # slider under the ear
    ribbon(a, (-0.030, 1.521, 0.044), (0.030, 1.521, 0.044), 0.014, (0.0, -0.7, 0.7), 0.003, DARK)
    ribbon(a, (0.006, 1.521, 0.045), (0.030, 1.521, 0.045), 0.020, (0.0, -0.7, 0.7), 0.008, EMBER)   # buckle, off-centre
    # the back: retention band below the shell, its adjustment wheel, and a warm reflective patch   [86]
    for s in (-1, 1):
        P0, P1, P2 = (s*0.094, 1.675, -0.080), (s*0.074, 1.652, -0.105), (0.0, 1.648, -0.136)
        ribbon(a, P0, P1, 0.016, (s*0.8, 0.0, -0.6), 0.004, DARK)
        ribbon(a, P1, P2, 0.016, (s*0.3, 0.0, -0.95), 0.004, DARK)
    a.tube((0.0, 1.648, -0.134), (0.0, 1.648, -0.150), 0.015, TEAL, 'paint', sides=8)             # [28]
    # the patch lies on the band between the widest ring and the one above it, across the centre of the back
    quad = [hp(1.0 - 0.07*f, 1.705 + 0.055*f, pi + t, 0.014*(1.0 - f)) for f, t in ((0.2, -0.3), (0.2, 0.3), (0.8, 0.3), (0.8, -0.3))]
    face = [add(p, (0.0, 0.002, -0.005)) for p in quad]
    foot = [(p[0]*0.97, p[1], Z0 + (p[2] - Z0)*0.97) for p in quad]
    out(a, face, core, 0xF4A12C, 'lit')                                                           # [10]
    for i in range(4):
        out(a, [foot[i], foot[(i + 1) % 4], face[(i + 1) % 4], face[i]], cen(foot), 0xF4A12C, 'lit')


# ----------------------------------------------------------------------------
# cyclegrip
# ----------------------------------------------------------------------------
def polar(phi, rho, x):
    """Bearing phi (degrees) round the grip's axis: 0 up, 90 forwards, 180 underneath."""
    t = radians(phi)
    return (x, rho*cos(t), rho*sin(t))


#        bearing, centre radius, radial half thickness, width factor
BEND = [(-62, 0.0330, 0.0100, 1.00), (-35, 0.0365, 0.0115, 1.05), (-10, 0.0335, 0.0098, 1.00), (20, 0.0282, 0.0090, 0.98),
        (55, 0.0282, 0.0093, 1.02), (92, 0.0276, 0.0089, 0.96), (130, 0.0272, 0.0084, 0.92), (168, 0.0264, 0.0072, 0.84)]
#          centre x, half width, size, curl, lift of the knuckle
FINGERS = [(-0.0335, 0.0100, 1.00, 0.97, 0.0000), (-0.0115, 0.0104, 1.04, 1.03, 0.0015), (0.0105, 0.0098, 0.98, 0.98, 0.0008),
           (0.0310, 0.0088, 0.86, 0.90, -0.0010)]


def finger(a, f, idx):
    xc, b, size, curl, lift = f
    n = 6
    rings = []
    for k, (phi, rho, th, wf) in enumerate(BEND):
        ph = phi*curl if phi > 0 else phi
        th = th*size
        rr = max(rho + (lift if k == 1 else 0.0), 0.0185 + th)                                    # never inside the grip
        c, er = polar(ph, rr, xc), polar(ph, 1.0, 0.0)
        rings.append([(xc + b*wf*sin(tau*j/n), c[1] + er[1]*th*cos(tau*j/n), c[2] + er[2]*th*cos(tau*j/n)) for j in range(n)])

    def tone(l, i):
        if l == 0 or (l == 1 and i in (0, n - 1)):
            return (PAD, 'matte')                                                                 # padded knuckle and its shoulder
        if i in (2, 3):
            return (DARK, 'rubber')                                                               # grip face against the bar
        if l == 3 and idx in (0, 2):
            return (TEAL, 'matte')                                                                # a teal panel on the index and ring fingers
        return (NAVY if (l + idx) % 2 else NAVY2, 'matte')
    skin(a, rings, tone, last=polar(195*curl, 0.0256, xc))                                        # [96]
    for ph in (-4, 8):                                                                            # [4] two raised seam stitches on the back of the finger
        fr = (ph + 10)/30.0
        rr = max(0.0335 + fr*(0.0282 - 0.0335), 0.0185 + 0.009*size) + (0.0098 + fr*(0.0090 - 0.0098))*size + 0.0008
        out(a, [polar(ph - 2.5, rr, xc - 0.0013), polar(ph + 2.5, rr, xc - 0.0013), polar(ph + 2.5, rr, xc + 0.0013), polar(ph - 2.5, rr, xc + 0.0013)],
            (xc, 0.0, 0.0), SALT)


OUTER = [(-140, 0.0300), (-112, 0.0420), (-85, 0.0470), (-58, 0.0460), (-35, 0.0380)]
INNER = [(-35, 0.0230), (-85, 0.0195), (-140, 0.0210)]
LEVELS = [(-0.0470, 0.72), (-0.0300, 0.96), (0.0000, 1.00), (0.0280, 0.96), (0.0450, 0.72)]
HEEL = (0.0, -0.004, -0.036)


def palm(a):
    rings = [[polar(phi, 0.0200 + (rho - 0.0200)*s, x) for phi, rho in OUTER] + [polar(phi, rho, x) for phi, rho in INNER] for x, s in LEVELS]

    def tone(l, i):
        if i >= 4:
            return (DARK, 'rubber')                                                               # inside of the hand
        return (NAVY2 if i in (1, 2) and l in (1, 2) else NAVY, 'matte')
    skin(a, rings, tone)                                                                          # [80]
    # a raised teal panel on the back of the hand                                                  [10]
    face = [polar(ph, 0.0505, x) for ph, x in ((-98, -0.014), (-72, -0.014), (-72, 0.018), (-98, 0.018))]
    foot = [polar(ph, 0.0440, x) for ph, x in ((-98, -0.014), (-72, -0.014), (-72, 0.018), (-98, 0.018))]
    m = polar(-85, 0.030, 0.002)
    out(a, face, m, TEAL)
    for i in range(4):
        out(a, [foot[i], foot[(i + 1) % 4], face[(i + 1) % 4], face[i]], m, TEAL)


def thumb(a):
    st = [((-0.034, -0.012, -0.034), 0.0120), ((-0.040, -0.026, -0.022), 0.0118), ((-0.040, -0.034, -0.004), 0.0110),
          ((-0.036, -0.035, 0.012), 0.0100)]
    rings = path_rings(st + [((-0.034, -0.034, 0.018), 0.0085)], 6, (1.0, 0.0, 0.0))
    skin(a, rings, lambda l, i: (PAD, 'matte') if l == 1 and i in (0, 5) else ((NAVY if (l + i) % 3 else NAVY2), 'matte'),
         last=(-0.033, -0.033, 0.024))                                                            # [60]


def wrist(a):
    st = [(HEEL, 0.0240), ((0.0, 0.004, -0.056), 0.0290), ((0.0, 0.012, -0.074), 0.0340), ((0.0, 0.015, -0.086), 0.0370),
          ((0.0, 0.015, -0.092), 0.0345), ((0.0, 0.015, -0.100), 0.0370), ((0.0, 0.015, -0.110), 0.0350)]
    rings = path_rings(st, 8, (1.0, 0.0, 0.0))

    def tone(l, i):
        if l < 2:
            return (TEAL if (l == 1 and i in (1, 2)) else NAVY, 'matte')                          # a teal gusset over the back of the wrist
        if l == 4:
            return (EMBER, 'matte')                                                               # the piping
        return (NAVY2 if l % 2 else DARK, 'matte')                                                # ribbed cuff
    skin(a, rings, tone, capkey=(DARK, 'matte'))                                                  # [112]


def cyclegrip(a):
    palm(a)
    for idx, f in enumerate(FINGERS):
        finger(a, f, idx)
    thumb(a)
    wrist(a)


def create(a):
    a.asset('cyclelid', 0)
    a.part('head', (0.0, 1.50, -0.005))
    cyclelid(a)
    a.asset('cyclegrip', 0)
    a.part('body', (0.0, 0.0, 0.0))
    cyclegrip(a)
