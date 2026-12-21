"""Bottom to Top · group 54 · Freehub: plover, a working courier bicycle. LOD 0 and 1, seven parts at both levels.

+Z forward, +X the rider's right, +Y up, metres. Root on the ground between the two wheel contacts. Geometry is
authored in the neutral pose in absolute coordinates.

  part     pivot                    contents
  body     (0, 0, 0)                frame, seat post, saddle (top at 0, 0.88, -0.245, nose to +Z), rear rack, the
                                    pannier on the left, rear mudguard, tail reflector, the two runs of chain
  wheelB   (0, 0.345, -0.535)       rear wheel, hub and sprocket; two amber reflector tabs on spokes a quarter turn apart
  wheelF   (0, 0.345, 0.535)        front wheel and hub; one amber reflector tab on a spoke
  fork     (0, 0.345, 0.535)        fork, crown, steerer, stem, flat bar, grips (centres +-0.275, 1.115, 0.425, along X),
                                    levers, bell, headlamp, front mudguard. The steering axis is the vertical through
                                    x 0, z 0.535; the frame's sleeve is on it from y 0.80 to 0.97 and the stem's collar
                                    sits on top of it. Everything in this part is in front of or above the frame.
  crank    (0, 0.310, -0.110)       axle, toothed chainring with five open windows, both arms (0.16 m)
  pedalR   (0.125, 0.310, 0.050)    level pedal; its tread is 0.012 above the axle
  pedalL   (-0.125, 0.310, -0.270)  the same, aft

Extents: x +-0.335 (grip ends), y 0 to 1.16, z -0.88 to +0.88 (the tyres; radius exactly 0.345 at the tread).
Rack and pannier: leading edge z -0.48, top y 0.752. Air: 21 mm or more between each tyre and its mudguard, 30 mm
or more between the front mudguard and the down tube, 24 mm between the rear mudguard and the seat tube.

Colour: 'paint' (material auto) the main triangle and the stays · 'accent' the pannier flap and its high-visibility
patch · cream 0xF3E4BF the fork, both mudguards and the frame's sleeve (the second tone) · chrome 0xAABBC1 ·
black 0x1B2631 · poppy 0xBD402F the tail reflector ('tail') and the bell's striker. Headlamp lens: white, 'lamp'.
Wheel reflector tabs and pedal reflectors: amber 0xF4A12C, 'paint'.

Triangles, counted by hand:  3840 close (ceiling 4200) · 1212 middle (1240)
  close:  body 716 · wheelB 896 · wheelF 840 · fork 688 · crank 516 · pedals 92 each
  middle: body 276 · wheelB 260 · wheelF 228 · fork 228 · crank 172 · pedals 24 each
"""
from math import cos, sin, tau, pi, sqrt, atan2

PAINT, ACCENT = ('paint', 'auto'), ('accent', 'matte')
CHROME, BLACK, POPPY, CREAM, AMBER = 0xAABBC1, 0x1B2631, 0xBD402F, 0xF3E4BF, 0xF4A12C
CHR, BLK, CRM, RUB, AMB = (CHROME, 'metal'), (BLACK, 'matte'), (CREAM, 'paint'), (BLACK, 'rubber'), (AMBER, 'paint')
AXB, AXF, BB, R = (0.0, 0.345, -0.535), (0.0, 0.345, 0.535), (0.0, 0.310, -0.110), 0.345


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


def tube(a, p, q, r, key, n, cap=False, top=None):
    """a.tube with a key; 2n triangles open, 4n - 4 capped."""
    a.tube(p, q, r, key[0], key[1], sides=n, top=top, cap=cap)


def polar(c, r, t, dx=0.0):
    """A point in the plane of a wheel about c: t is measured from +Z up towards +Y."""
    return (c[0] + dx, c[1] + r*sin(t), c[2] + r*cos(t))


def hoop(a, c, n, prof, keys, t0=0.0, t1=tau, teeth=None):
    """Ring or arc about the X axis through c. prof is the closed cross-section [(radius, x offset)], keys one key per
    edge of it (None leaves the edge open). teeth = (indices, lift) raises those profile points on every other
    station. 2 triangles per drawn edge per segment; an arc is closed at both ends (len(prof) - 2 each)."""
    m, full = len(prof), abs(t1 - t0 - tau) < 1e-9
    mr, mx = sum(p[0] for p in prof)/m, sum(p[1] for p in prof)/m

    def ring(k):
        t = t0 + (t1 - t0)*k/n
        lift = teeth[1] if teeth and k % 2 else 0.0
        return [polar(c, r + (lift if teeth and i in teeth[0] else 0.0), t, dx) for i, (r, dx) in enumerate(prof)]
    for k in range(n):
        A, B = ring(k), ring((k + 1) % n if full else k + 1)
        ref = polar(c, mr, t0 + (t1 - t0)*(k + 0.5)/n, mx)
        for e in range(m):
            if keys[e] is not None:
                out(a, [A[e], B[e], B[(e + 1) % m], A[(e + 1) % m]], ref, keys[e])
    if not full and None not in keys:
        for k, kk in ((0, 0.5), (n, n - 0.5)):
            S, ref = ring(k), polar(c, mr, t0 + (t1 - t0)*kk/n, mx)
            for i in range(1, m - 1):
                out(a, [S[0], S[i], S[i + 1]], ref, keys[0])


def tab(a, c, t, r0, r1, hw, x0, x1, key):
    """A small plate set radially in a wheel or chainring: from r0 to r1, 2 hw wide, x0 to x1 thick. 12 triangles."""
    d, w = (0.0, sin(t), cos(t)), (0.0, cos(t), -sin(t))
    P = lambda r, s, x: (c[0] + x, c[1] + d[1]*r + w[1]*s, c[2] + d[2]*r + w[2]*s)
    m = P((r0 + r1)/2, 0.0, (x0 + x1)/2)
    for q in ([P(r0, -hw, x0), P(r1, -hw, x0), P(r1, hw, x0), P(r0, hw, x0)], [P(r0, -hw, x1), P(r1, -hw, x1), P(r1, hw, x1), P(r0, hw, x1)],
              [P(r0, -hw, x0), P(r1, -hw, x0), P(r1, -hw, x1), P(r0, -hw, x1)], [P(r0, hw, x0), P(r1, hw, x0), P(r1, hw, x1), P(r0, hw, x1)],
              [P(r0, -hw, x0), P(r0, hw, x0), P(r0, hw, x1), P(r0, -hw, x1)], [P(r1, -hw, x0), P(r1, hw, x0), P(r1, hw, x1), P(r1, -hw, x1)]):
        out(a, q, m, key)


# ----------------------------------------------------------------------------
# wheels
# ----------------------------------------------------------------------------
def wheel(a, lod, c, rear):
    if lod == 0:
        # tyre 38 mm wide over a brushed rim: ten facets round the section, 32 round the wheel        [640]
        prof = [(R, 0.0), (0.339, 0.013), (0.323, 0.019), (0.309, 0.015), (0.294, 0.011), (0.288, 0.0), (0.294, -0.011), (0.309, -0.015),
                (0.323, -0.019), (0.339, -0.013)]
        hoop(a, c, 32, prof, [RUB, RUB, RUB, CHR, CHR, CHR, CHR, RUB, RUB, RUB])
        tube(a, (-0.045, c[1], c[2]), (0.045, c[1], c[2]), 0.018, CHR, 10, cap=True)               # [36] hub
        for s in (-1, 1):
            tube(a, (s*0.030, c[1], c[2]), (s*0.034, c[1], c[2]), 0.030, CHR, 10, cap=True)        # [72] flanges
        spokes, sides = 12, 3
    else:
        prof = [(R, 0.0), (0.325, 0.018), (0.292, 0.011), (0.292, -0.011), (0.325, -0.018)]
        hoop(a, c, 16, prof, [RUB, CHR, CHR, CHR, RUB])                                           # [160] still an open wheel
        tube(a, (-0.04, c[1], c[2]), (0.04, c[1], c[2]), 0.022, CHR, 6, cap=True)                 # [20]
        spokes, sides = 6, 3
    ends = []
    for k in range(spokes):                                                                       # [72 / 36] pale spokes, laced to alternate flanges
        t = tau*k/spokes + (0.3 if rear else 0.0)
        s = 1 if k % 2 else -1
        ends.append((polar(c, 0.026, t + 0.5, s*0.032), polar(c, 0.290, t, 0.0)))
        tube(a, ends[-1][0], ends[-1][1], 0.0035 if lod == 0 else 0.006, (CREAM, 'metal'), sides)
    # [12 each] reflector tabs, each clipped round one spoke two thirds of the way out: one on the front wheel, two on
    # the rear a quarter turn (close) or a sixth of a turn (middle) apart, so neither wheel looks the same twice a turn
    for k in (((5, 8) if lod == 0 else (2, 3)) if rear else (1,)):
        p, q = ends[k]
        dy, dz = p[1] + 0.68*(q[1] - p[1]) - c[1], p[2] + 0.68*(q[2] - p[2]) - c[2]
        r = sqrt(dy*dy + dz*dz)
        tab(a, c, atan2(dy, dz), r - 0.04, r + 0.04, 0.016, -0.012, 0.012, AMB)
    if lod == 0:
        tube(a, polar(c, 0.289, 4.9), polar(c, 0.255, 4.9), 0.004, CHR, 4)                         # [8] valve
    if rear:
        tube(a, (0.043 if lod == 0 else 0.038, c[1], c[2]), (0.055, c[1], c[2]), 0.038, CHR, 12 if lod == 0 else 6, cap=True)   # [44 / 20] sprocket, on the hub


# ----------------------------------------------------------------------------
# body
# ----------------------------------------------------------------------------
def mudguard(a, lod, c, d0, d1, segs):
    """A cream mudguard 21 mm clear of the tyre: outer skin, two skirts and, close to, its underside."""
    if lod == 0:
        hoop(a, c, segs, [(0.374, -0.024), (0.374, 0.024), (0.366, 0.026), (0.366, -0.026)], [CRM, CRM, CRM, CRM], d0*pi/180, d1*pi/180)
    else:
        hoop(a, c, segs, [(0.374, -0.024), (0.374, 0.024), (0.364, 0.026), (0.364, -0.026)], [CRM, CRM, None, CRM], d0*pi/180, d1*pi/180)


def saddle(a, lod):
    if lod == 0:
        st = ((-0.375, 0.055, 0.890, 0.022), (-0.345, 0.082, 0.886, 0.030), (-0.245, 0.070, 0.880, 0.032), (-0.170, 0.034, 0.877, 0.028),
              (-0.115, 0.020, 0.876, 0.022), (-0.095, 0.012, 0.872, 0.016))
        sec = lambda z, hw, yt, dr: [(-hw, yt - dr, z), (-0.75*hw, yt - 0.006, z), (0.0, yt, z), (0.75*hw, yt - 0.006, z), (hw, yt - dr, z)]
    else:
        st = ((-0.375, 0.070, 0.888, 0.03), (-0.245, 0.070, 0.880, 0.03), (-0.095, 0.015, 0.874, 0.02))
        sec = lambda z, hw, yt, dr: [(-hw, yt - dr, z), (0.0, yt, z), (hw, yt - dr, z)]
    S = [sec(*s) for s in st]
    m = len(S[0])
    for i in range(len(S) - 1):                                                                   # [50 / 12] rolled up at the back, narrow at the nose
        c = cen(S[i] + S[i + 1])
        for e in range(m):
            out(a, [S[i][e], S[i + 1][e], S[i + 1][(e + 1) % m], S[i][(e + 1) % m]], c, BLK)
    for s, nb in ((S[0], S[1]), (S[-1], S[-2])):                                                  # [6 / 2]
        for i in range(1, m - 1):
            out(a, [s[0], s[i], s[i + 1]], cen(nb), BLK)


def body(a, lod):
    n, n2 = (10, 6) if lod == 0 else (5, 3)
    seat_top, post_top = (0.0, 0.74, -0.215), (0.0, 0.848, -0.2414)
    tube(a, (0.0, 0.705, -0.2065), (0.0, 0.95, 0.515), 0.016, PAINT, n)                           # [20 / 10] top tube
    tube(a, BB, (0.0, 0.86, 0.515), 0.020, PAINT, n)                                              # [20 / 10] down tube
    tube(a, BB, seat_top, 0.017, PAINT, n)                                                        # [20 / 10] seat tube, laid back
    tube(a, (0.0, 0.80, 0.535), (0.0, 0.97, 0.535), 0.024, CRM, 10 if lod == 0 else 6, cap=True)  # [36 / 20] the fixed sleeve on the steering axis
    tube(a, (-0.04, BB[1], BB[2]), (0.04, BB[1], BB[2]), 0.030, PAINT, 10 if lod == 0 else 6, cap=True)   # [36 / 20] bottom bracket
    tube(a, seat_top, post_top, 0.012, CHR, 8 if lod == 0 else 4)                                 # [16 / 8] seat post
    for s in (-1, 1):
        tube(a, (s*0.02, 0.70, -0.205), (s*0.06, AXB[1], AXB[2]), 0.008, PAINT, n2)               # [24 / 12] seat stays
        tube(a, (s*0.04, BB[1], BB[2]), (s*0.06, AXB[1], AXB[2]), 0.009, PAINT, n2)               # [24 / 12] chain stays
    saddle(a, lod)
    rails = [((s*0.07, 0.745, -0.48), (s*0.07, 0.745, -0.84)) for s in (-1, 1)]
    nr = 6 if lod == 0 else 3
    for p, q in rails + [((-0.07, 0.745, -0.48), (0.07, 0.745, -0.48)), ((-0.07, 0.745, -0.84), (0.07, 0.745, -0.84))]:
        tube(a, p, q, 0.007, BLK, nr)                                                             # [48 / 24] rack frame
    for s in (-1, 1):
        for z in (-0.56, -0.80):
            tube(a, (s*0.07, 0.745, z), (s*0.060, AXB[1], AXB[2]), 0.005, BLK, 4 if lod == 0 else 3)   # [32 / 24] legs to the dropouts
    mudguard(a, lod, AXB, 15, 155, 14 if lod == 0 else 7)                                         # [116 / 42]
    a.box((0.0, 0.737, -0.853), (0.07, 0.035, 0.03), POPPY, 'tail')                               # [12] tail reflector, on the rack's rear bar
    a.beam((0.062, BB[1] + 0.090, BB[2]), (0.052, AXB[1] + 0.036, AXB[2]), 0.006, BLACK, 'metal', depth=0.012)   # [24] chain, two runs
    a.beam((0.062, BB[1] - 0.090, BB[2]), (0.052, AXB[1] - 0.036, AXB[2]), 0.006, BLACK, 'metal', depth=0.012)
    # the messenger pannier, hung on the left of the rack
    a.box((-0.1425, 0.56, -0.65), (0.115, 0.32, 0.30), BLACK, 'matte')                            # [12]
    a.box((-0.1435, 0.675, -0.65), (0.129, 0.10, 0.314), 'accent', 'matte')                       # [12] flap
    block(a, -0.212, -0.20, 0.44, 0.56, -0.71, -0.59, ACCENT, skip='r')                           # [10] high-visibility patch, between the straps
    if lod == 1:
        return
    tube(a, (0.0, 0.735, -0.2139), (0.0, 0.755, -0.2187), 0.021, CHR, 8, cap=True)                # [28] seat clamp collar
    for s in (-1, 1):
        a.box((s*0.06, AXB[1], AXB[2]), (0.008, 0.05, 0.04), 'paint', 'auto')                     # [24] dropouts
        tube(a, (s*0.02, 0.852, -0.33), (s*0.02, 0.852, -0.14), 0.004, CHR, 3)                    # [12] saddle rails
        tube(a, (s*0.060, AXB[1], AXB[2]), polar(AXB, 0.37, 150*pi/180, s*0.027), 0.004, CHR, 3)  # [12] mudguard stays
    a.box((0.0, 0.85, -0.24), (0.05, 0.02, 0.04), CHROME, 'metal')                                # [12] saddle clamp
    for z in (-0.60, -0.72):
        a.box((0.0, 0.748, z), (0.14, 0.008, 0.05), BLACK, 'matte')                               # [24] rack slats
    for z in (-0.73, -0.57):
        a.box((-0.2105, 0.60, z), (0.006, 0.20, 0.026), CREAM, 'matte')                           # [24] straps, bedded in the flap
        a.box((-0.2145, 0.535, z), (0.010, 0.03, 0.034), CHROME, 'metal')                         # [24] buckles
        a.box((-0.085, 0.735, z), (0.03, 0.03, 0.02), BLACK, 'metal')                             # [24] hooks over the rail
    block(a, -0.20, -0.085, 0.42, 0.50, -0.50, -0.475, BLK, skip='b')                             # [10] end pocket
    for y0, y1, z0, z1 in ((0.41, 0.43, -0.78, -0.69), (0.415, 0.43, -0.58, -0.52)):              # [4] scuffs along the bottom edge
        out(a, [(-0.2065, y0, z0), (-0.2065, y0, z1), (-0.2065, y1, z1), (-0.2065, y1, z0)], (0.0, 0.5, -0.65), (0x4A555E, 'matte'))


# ----------------------------------------------------------------------------
# fork
# ----------------------------------------------------------------------------
def fork(a, lod):
    n = 8 if lod == 0 else 5
    for s in (-1, 1):
        tube(a, (s*0.05, AXF[1], AXF[2]), (s*0.05, 0.725, AXF[2]), 0.013, CRM, n if lod == 0 else 4, top=0.016)   # [32 / 16] legs
    tube(a, (-0.062, 0.725, 0.535), (0.062, 0.725, 0.535), 0.018, CRM, 8 if lod == 0 else 4, cap=True)             # [28 / 12] crown
    tube(a, (0.0, 0.725, 0.535), (0.0, 0.80, 0.535), 0.016, CHR, n)                               # [16 / 10] steerer, up into the sleeve
    tube(a, (0.0, 0.97, 0.535), (0.0, 1.07, 0.535), 0.013, CHR, n)                                # [16 / 10] quill, from the top of the sleeve
    tube(a, (0.0, 1.07, 0.535), (0.0, 1.115, 0.425), 0.014, CHR, n, cap=lod == 0)                 # [28 / 10] stem, back to the bar
    tube(a, (-0.335, 1.115, 0.425), (0.335, 1.115, 0.425), 0.011, CHR, n)                         # [16 / 10] flat bar
    for s in (-1, 1):
        tube(a, (s*0.215, 1.115, 0.425), (s*0.335, 1.115, 0.425), 0.017, RUB, 10 if lod == 0 else 6, cap=True)    # [72 / 40] chunky grips
        a.beam((s*0.19, 1.105, 0.432), (s*0.30, 1.095, 0.478), 0.012, CHROME, 'metal', depth=0.008)               # [24] brake levers, off the bar
    tube(a, (-0.13, 1.126, 0.425), (-0.13, 1.155, 0.425), 0.027, CHR, 10 if lod == 0 else 6, cap=True, top=0.016)  # [36 / 20] bell
    # [36 / 20] headlamp; at the middle level, with no bracket, its body runs back onto the steerer
    tube(a, (0.0, 0.80, 0.585 if lod == 0 else 0.548), (0.0, 0.80, 0.645), 0.035, BLK, 10 if lod == 0 else 6, cap=True, top=0.040)
    tube(a, (0.0, 0.80, 0.645), (0.0, 0.80, 0.652), 0.034, (0xFFFFFF, 'lamp'), 10 if lod == 0 else 6, cap=True)   # [36 / 20] its white lens
    mudguard(a, lod, AXF, 40, 150, 11 if lod == 0 else 6)                                         # [92 / 36]
    if lod == 1:
        return
    tube(a, (0.0, 0.97, 0.535), (0.0, 0.985, 0.535), 0.026, CHR, 10, cap=True)                    # [36] collar that turns on the sleeve
    tube(a, (-0.025, 1.115, 0.425), (0.025, 1.115, 0.425), 0.020, CHR, 8, cap=True)               # [28] bar clamp
    for s in (-1, 1):
        a.box((s*0.05, AXF[1], AXF[2]), (0.008, 0.05, 0.036), CREAM, 'paint')                     # [24] fork ends
        tube(a, (s*0.213, 1.115, 0.425), (s*0.221, 1.115, 0.425), 0.023, RUB, 10, cap=True)       # [72] grip flanges
        a.box((s*0.19, 1.112, 0.432), (0.02, 0.034, 0.04), BLACK, 'metal')                        # [24] lever clamps
        a.box((s*0.21, 1.103, 0.452), (0.03, 0.016, 0.022), BLACK, 'metal')                       # [24] lever perches
        tube(a, (s*0.05, AXF[1], AXF[2]), polar(AXF, 0.37, 140*pi/180, s*0.027), 0.004, CHR, 3)   # [12] mudguard stays
    a.box((-0.13, 1.118, 0.425), (0.022, 0.016, 0.03), BLACK, 'metal')                            # [12] bell clamp
    a.box((-0.103, 1.142, 0.44), (0.012, 0.012, 0.02), POPPY, 'paint')                            # [12] its striker
    a.beam((0.0, 0.735, 0.55), (0.0, 0.795, 0.60), 0.014, BLACK, 'metal', depth=0.008)            # [12] lamp bracket from the crown


# ----------------------------------------------------------------------------
# crank and pedals
# ----------------------------------------------------------------------------
def crank(a, lod):
    c = (0.062, BB[1], BB[2])                                                                     # the ring runs outside the right chain stay
    tube(a, (-0.075, BB[1], BB[2]), (0.075, BB[1], BB[2]), 0.012, CHR, 8 if lod == 0 else 5, cap=True)   # [28 / 16] axle
    ring = [(0.095, -0.003), (0.095, 0.003), (0.078, 0.003), (0.078, -0.003)]
    if lod == 0:
        hoop(a, c, 32, ring, [CHR]*4, teeth=((0, 1), 0.005))                                      # [256] sixteen teeth
        for k in range(5):
            tab(a, c, 0.4 + tau*k/5, 0.018, 0.082, 0.009, -0.003, 0.003, CHR)                     # [60] spider: five open windows
        tube(a, (0.040, BB[1], BB[2]), (0.068, BB[1], BB[2]), 0.025, CHR, 10, cap=True)           # [36] boss
    else:
        hoop(a, c, 12, ring, [CHR]*4)                                                             # [96]
        for k in range(3):
            tab(a, c, 0.4 + tau*k/3, 0.010, 0.082, 0.010, -0.003, 0.003, CHR)                     # [36]
    for s, z in ((1, 0.16), (-1, -0.16)):                                                         # right arm forward, left arm aft
        x0, x1 = sorted((s*0.068, s*0.082))
        z0, z1 = sorted((BB[2], BB[2] + z))
        block(a, x0, x1, BB[1] - 0.011, BB[1] + 0.011, z0, z1, CHR)                               # [24]
        if lod == 0:
            for zz in (BB[2], BB[2] + z):
                tube(a, (x0 - 0.002, BB[1], zz), (x1 + 0.002, BB[1], zz), 0.017, CHR, 8, cap=True)   # [112] bosses at each end


def pedal(a, lod, c):
    s = 1 if c[0] > 0 else -1
    x0, x1 = sorted((c[0] - s*0.040, c[0] + s*0.040))
    if lod == 1:
        block(a, x0, x1, c[1] - 0.012, c[1] + 0.012, c[2] - 0.045, c[2] + 0.045, BLK)             # [12]
        tube(a, (c[0] - s*0.045, c[1], c[2]), (c[0] + s*0.040, c[1], c[2]), 0.008, CHR, 4, cap=True)   # [12]
        return
    for z in (-0.0375, 0.0375):
        block(a, x0, x1, c[1] - 0.012, c[1] + 0.012, c[2] + z - 0.0075, c[2] + z + 0.0075, BLK)   # [24] tread rails, top at +0.012
        a.box((c[0], c[1], c[2] + z + (0.0105 if z > 0 else -0.0105)), (0.05, 0.012, 0.006), AMBER, 'paint')   # [24] reflectors
    for x in (x0 + 0.003, x1 - 0.003):
        block(a, x - 0.003, x + 0.003, c[1] - 0.011, c[1] + 0.011, c[2] - 0.03, c[2] + 0.03, BLK)  # [24] end plates
    tube(a, (c[0] - s*0.045, c[1], c[2]), (c[0] + s*0.040, c[1], c[2]), 0.010, CHR, 6, cap=True)   # [20] barrel, into the crank arm


def create(a):
    for lod in (0, 1):
        a.asset('plover', lod)
        a.part('body', (0.0, 0.0, 0.0))
        body(a, lod)
        a.part('wheelB', AXB)
        wheel(a, lod, AXB, True)
        a.part('wheelF', AXF)
        wheel(a, lod, AXF, False)
        a.part('fork', AXF)
        fork(a, lod)
        a.part('crank', BB)
        crank(a, lod)
        a.part('pedalR', (0.125, 0.310, 0.050))
        pedal(a, lod, (0.125, 0.310, 0.050))
        a.part('pedalL', (-0.125, 0.310, -0.270))
        pedal(a, lod, (-0.125, 0.310, -0.270))
