"""Bottom to Top · group 57 · Milton Keynes film society redways: rushbox, reelpost, sheffieldrack, clubseat.
LOD 0 and 1 each. Metres, +Y up, every model faces +Z and stands with its foot on the origin.

rushbox · parts 'body' (0, 0, 0) and 'shutter' (0, 1.01, 0.392)
  cabinet x +-0.52, z -0.40 to +0.448 (its front plane); head box x +-0.74 from y 1.66 to 2.10; canopy x +-0.82,
  y 2.10 to 2.20, z -0.42 to +0.50. Overall 1.64 wide, 2.20 high, 0.93 deep (downpipe at the back to z -0.43).
  opening x +-0.384, y 1.01 to 1.545, 56 mm deep to the shutter; behind it a compartment back to z -0.10 with its
  floor at y 1.01, for the tin at (0, 1.012, 0.121).
  shutter: a flat slatted panel x +-0.380, y 1.01 to 1.545, z 0.386 to 0.402. Its slot runs straight up behind the
  front wall (z 0.380 to 0.404) to y 2.09, lined dark; nothing else is in that slot, and the front wall and the
  fascia hide the shutter when it is parked 0.533 higher.
  fascia: plain, 'lit', flush at z 0.448, x +-0.70, y 1.753 to 1.973 (centre 1.863).
  body 'paint' (auto) · 'accent' the stripe round the cabinet at y 0.90 to 0.95 and the band under the fascia.
  The enquiry bell is on the right-hand pillar at (0.445, 1.28), its poppy button out to z 0.497; the mechanical
  collection tab (plate, pivot, poppy flag) is under it at (0.445, 1.125).
  Every vertical corner of the cabinet and the head box is pressed to a 35 mm radius (two facets close to, one at
  the middle level); the front plane, opening and fascia are unchanged. Close to, the hood's ends are drawn in and
  it has four recessed fastenings along its front edge (to z 0.505). A shallow 'glow' return light sits under the
  locker's roof at y 1.53 to 1.545, z 0.12 to 0.18, clear of the shutter's slot.

reelpost · one body. Post radius 0.038; disc radius 0.30 centred (0, 2.22, 0), top at y 2.52, with the same cream
  bicycle (no spokes) on both faces; two reflective bands at y 1.05 and 1.17. Route blade: dark and blank, face at
  z 0.078, x +-0.51, y 1.47 to 1.717, with poppy end caps to x +-0.53. Depth z +-0.11 (the base plate); above the
  ground everything is within z -0.038 to +0.082.

sheffieldrack · one body. Tube radius 0.027 on a centre line 0.876 wide and 0.798 high: 0.93 wide and 0.825 high
  overall. Plate feet 0.09 x 0.16, inside that width. Poppy tape round the left-hand bend.

clubseat · one body. x +-0.275, z -0.34 to +0.31, top y 0.94; seat surface y 0.443; the back reclines 11 degrees.
  'paint' (auto) on the seat canvas and three of the five back stripes; the other stripes and the piping are cream.

Fixed colours: parchment 0xF0DCB1, alloy 0xAABBC1 (metal), navy rubber 0x192737, petrol 0x165762, poppy 0xC64030.

Triangles, counted by hand:
  rushbox 1002 / 246 (ceiling 1260 / 360): body 940 / 234, shutter 62 / 12 · reelpost 468 / 122 (500 / 126) ·
  sheffieldrack 220 / 70 (232 / 76) · clubseat 284 / 72 (350 / 92)
"""
from math import cos, sin, tau, pi, sqrt

PARCH, ALLOY, NAVY, PETROL, POPPY = 0xF0DCB1, 0xAABBC1, 0x192737, 0x165762, 0xC64030
ALU, NVY, PET, POP, CRM, PAINT, ACC = (ALLOY, 'metal'), (NAVY, 'rubber'), (PETROL, 'paint'), (POPPY, 'paint'), (PARCH, 'paint'), ('paint', 'auto'), ('accent', 'matte')


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def unit(p):
    l = sqrt(dot(p, p)) or 1.0
    return (p[0]/l, p[1]/l, p[2]/l)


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
    """a.tube with a key: 2n triangles open, 4n - 4 capped."""
    a.tube(p, q, r, key[0], key[1], sides=n, top=top, cap=cap)


def zq(a, x0, x1, y0, y1, z, key, s=1):
    """One quad in a plane of constant z, facing +Z (s = 1) or -Z (s = -1)."""
    out(a, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], ((x0 + x1)/2, (y0 + y1)/2, z - s), key)


def xq(a, x, y0, y1, z0, z1, key, s=1):
    """One quad in a plane of constant x, facing +X (s = 1) or -X."""
    out(a, [(x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)], (x - s, (y0 + y1)/2, (z0 + z1)/2), key)


def yq(a, x0, x1, y, z0, z1, key, s=1):
    """One quad in a plane of constant y, facing up (s = 1) or down."""
    out(a, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], ((x0 + x1)/2, y - s, (z0 + z1)/2), key)


def prism(a, sec, x0, x1, key):
    """Extrude the convex section sec = [(z, y)] from x0 to x1, with both ends: 2 an edge, len - 2 an end."""
    n = len(sec)
    c = ((x0 + x1)/2, sum(p[1] for p in sec)/n, sum(p[0] for p in sec)/n)
    for i in range(n):
        (za, ya), (zb, yb) = sec[i], sec[(i + 1) % n]
        out(a, [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], c, key)
    for x in (x0, x1):
        P = [(x, y, z) for z, y in sec]
        for k in range(1, n - 1):
            out(a, [P[0], P[k], P[k + 1]], c, key)


# ----------------------------------------------------------------------------
# rushbox
# ----------------------------------------------------------------------------
XB, ZB, ZF, XO, XH, RC = 0.52, -0.40, 0.448, 0.384, 0.74, 0.035


def corner(xh, sx, sz, lod):
    """A pressed corner of radius RC in plan, from the end of the front or back face round to the side: two facets
    close to, one at the middle level. Points are (x, z)."""
    zf = ZF if sz > 0 else ZB
    pts = [(sx*(xh - RC), zf), (sx*(xh - 0.29*RC), zf - sz*0.29*RC), (sx*xh, zf - sz*RC)]
    return pts if lod == 0 else [pts[0], pts[2]]


def walls(a, lod, xh, y0, y1, key, front=True):
    """The skin of the cabinet between two heights, half-width xh, with its four soft corners.
    24 triangles close and 16 at the middle level; 2 fewer without the front face."""
    c = (0.0, (y0 + y1)/2, 0.02)
    if front:
        zq(a, -(xh - RC), xh - RC, y0, y1, ZF, key)
    zq(a, -(xh - RC), xh - RC, y0, y1, ZB, key, -1)
    for sx in (-1, 1):
        xq(a, sx*xh, y0, y1, ZB + RC, ZF - RC, key, sx)
        for sz in (-1, 1):
            P = corner(xh, sx, sz, lod)
            for i in range(len(P) - 1):
                out(a, [(P[i][0], y0, P[i][1]), (P[i + 1][0], y0, P[i + 1][1]), (P[i + 1][0], y1, P[i + 1][1]), (P[i][0], y1, P[i][1])], c, key)


def socket(a, x, y, z, r=0.016, proud=0.005):
    """A recessed fastening on a face of constant z: a pressed ring standing proud of the face, and a dark screw head
    down in the middle of it. 40 triangles."""
    R = [[(x + rr*cos(tau*k/6), y + rr*sin(tau*k/6), zz) for k in range(6)] for rr, zz in ((r, z), (r, z + proud), (0.56*r, z + proud), (0.56*r, z + 0.001))]
    mid = (x, y, z + proud/2)
    for i, ref in ((0, mid), (1, (x, y, z - 1.0)), (2, (x + 0.78*r, y, z + proud/2))):
        for k in range(6):
            j = (k + 1) % 6
            ring_ref = ref if i != 2 else (x + 0.78*r*cos(tau*(k + 0.5)/6), y + 0.78*r*sin(tau*(k + 0.5)/6), z + proud/2)
            out(a, [R[i][k], R[i][j], R[i + 1][j], R[i + 1][k]], ring_ref, ALU)
    for k in range(1, 5):
        out(a, [R[3][0], R[3][k], R[3][k + 1]], (x, y, z - 1.0), (0x1C242B, 'metal'))


def rushbox_body(a, lod):
    dark = (0x0E1A22, 'matte')
    block(a, -0.50, 0.50, 0.0, 0.08, -0.38, 0.43, NVY, skip='tu')                                 # [8] plinth
    # lower cabinet, y 0.08 to 1.01, with the accent stripe carried round all four faces and corners   [72 / 48]
    for y0, y1, key in ((0.08, 0.90, PAINT), (0.90, 0.95, ACC), (0.95, 1.01, PAINT)):
        walls(a, lod, XB, y0, y1, key)
    # the middle: two pillars, the opening's cheeks, floor, lintel and the compartment behind       [38 / 30]
    walls(a, lod, XB, 1.01, 1.545, PAINT, front=False)
    for s in (-1, 1):
        zq(a, s*XO, s*(XB - RC), 1.01, 1.545, ZF, PAINT)
        xq(a, s*XO, 1.01, 1.545, -0.10, ZF, CRM, -s)
    yq(a, -XO, XO, 1.01, -0.10, ZF, ALU)                                                          # floor and sill in one, y 1.01
    yq(a, -XO, XO, 1.545, 0.404, ZF, PAINT, -1)                                                   # lintel
    yq(a, -XO, XO, 1.545, -0.10, 0.380, CRM, -1)                                                  # compartment ceiling
    zq(a, -XO, XO, 1.01, 1.545, -0.10, CRM)                                                       # its back
    # the band above the opening, and the wider head box with the plain lit fascia                 [68 / 48]
    walls(a, lod, XB, 1.545, 1.66, PAINT)
    walls(a, lod, XH, 1.66, 2.10, PAINT, front=False)
    for s in (-1, 1):
        under = [(s*XB, ZB)] + corner(XH, s, -1, lod) + corner(XH, s, 1, lod)[::-1] + [(s*XB, ZF)]   # the head's overhang, seen from below
        for i in range(1, len(under) - 1):
            out(a, [(under[0][0], 1.66, under[0][1]), (under[i][0], 1.66, under[i][1]), (under[i + 1][0], 1.66, under[i + 1][1])], (0.0, 2.6, 0.0), PAINT)
        zq(a, s*0.70, s*(XH - RC), 1.753, 1.973, ZF, PAINT)
    zq(a, -0.70, 0.70, 1.753, 1.973, ZF, (PARCH, 'lit'))                                          # the fascia, left plain
    zq(a, -(XH - RC), XH - RC, 1.973, 2.10, ZF, PAINT)
    zq(a, -(XH - RC), XH - RC, 1.66, 1.753, ZF, ACC)
    # shallow pressed steel canopy, chamfered front and back; close to, its two ends are drawn in as well   [44 / 20]
    hood = [(-0.42, 2.10), (-0.42, 2.15), (-0.34, 2.20), (0.40, 2.20), (0.50, 2.145), (0.50, 2.10)]
    if lod == 1:
        prism(a, hood, -0.82, 0.82, ALU)
    else:
        small = [(0.04 + (z - 0.04)*0.93, 2.15 + (y - 2.15)*0.70) for z, y in hood]
        hc = (0.0, 2.15, 0.04)
        for i in range(6):
            j = (i + 1) % 6
            out(a, [(-0.79, hood[i][1], hood[i][0]), (0.79, hood[i][1], hood[i][0]), (0.79, hood[j][1], hood[j][0]), (-0.79, hood[j][1], hood[j][0])], hc, ALU)
            for s in (-1, 1):
                out(a, [(s*0.79, hood[i][1], hood[i][0]), (s*0.79, hood[j][1], hood[j][0]), (s*0.82, small[j][1], small[j][0]), (s*0.82, small[i][1], small[i][0])],
                    hc, ALU)
        for s in (-1, 1):
            for i in range(1, 5):
                out(a, [(s*0.82, small[0][1], small[0][0]), (s*0.82, small[i][1], small[i][0]), (s*0.82, small[i + 1][1], small[i + 1][0])], hc, ALU)
    block(a, -0.30, 0.30, 1.53, 1.545, 0.12, 0.18, (0xFFE2A8, 'glow'), skip='t')                  # [10] shallow return light inside the locker's roof
    # four drawers                                                                                  [40 / 120]
    for xa, xb in ((-0.46, -0.02), (0.02, 0.46)):
        for ya, yb in ((0.14, 0.48), (0.52, 0.86)):
            block(a, xa, xb, ya, yb, ZF, ZF + 0.014, PAINT, skip='b')
            if lod == 0:
                xm = (xa + xb)/2
                block(a, xm - 0.09, xm + 0.09, (ya + yb)/2 - 0.045, (ya + yb)/2 - 0.015, ZF + 0.014, ZF + 0.034, ALU, skip='b')   # pull
                block(a, xm - 0.06, xm + 0.06, yb - 0.10, yb - 0.05, ZF + 0.014, ZF + 0.020, CRM, skip='b')                    # blank card
    block(a, -0.44, 0.44, 0.975, 1.01, ZF, 0.50, ALU, skip='b')                                   # [10] loading shelf, level with the sill
    if lod == 1:
        tube(a, (0.445, 1.28, ZF), (0.445, 1.28, 0.49), 0.034, ALU, 6, cap=True, top=0.02)        # [20] bell
        return
    for x in (-0.65, -0.25, 0.25, 0.65):
        socket(a, x, 2.1225, 0.50)                                                                # [160] four recessed fastenings along the hood's front
    # the mechanical collection tab under the bell: plate, pivot and a poppy flag                   [48]
    block(a, 0.405, 0.485, 1.075, 1.175, ZF, ZF + 0.008, NVY, skip='b')
    tube(a, (0.445, 1.125, ZF + 0.008), (0.445, 1.125, ZF + 0.022), 0.014, ALU, 8, cap=True)
    block(a, 0.437, 0.453, 1.085, 1.125, ZF + 0.012, ZF + 0.020, POP, skip='b')
    # the shutter's slot, lined dark                                                               [6]
    zq(a, -0.39, 0.39, 1.545, 2.09, 0.404, dark, -1)
    zq(a, -0.39, 0.39, 1.545, 2.09, 0.380, dark)
    yq(a, -0.39, 0.39, 2.09, 0.380, 0.404, dark, -1)
    block(a, -0.82, 0.82, 2.07, 2.10, 0.485, 0.50, ALU, skip='t')                                 # [10] drip edge
    for x0, x1, y0, y1 in ((-0.404, -XO, 1.01, 1.565), (XO, 0.404, 1.01, 1.565), (-XO, XO, 1.545, 1.565)):
        block(a, x0, x1, y0, y1, ZF, ZF + 0.008, ALU, skip='b')                                   # [30] alloy trim round the opening
    # enquiry bell on the right-hand pillar                                                         [74]
    block(a, 0.405, 0.485, 1.22, 1.34, ZF, ZF + 0.008, NVY, skip='b')
    tube(a, (0.445, 1.28, ZF + 0.008), (0.445, 1.28, 0.485), 0.034, ALU, 10, cap=True, top=0.02)
    tube(a, (0.445, 1.28, 0.485), (0.445, 1.28, 0.497), 0.012, POP, 8, cap=True)
    tube(a, (-0.445, 1.28, ZF), (-0.445, 1.28, ZF + 0.008), 0.038, PET, 12, cap=True)             # [44] blank enamel roundel on the other pillar
    for s in (-1, 1):
        for y in (0.30, 0.52, 0.74):
            x0, x1 = sorted((s*XB, s*(XB + 0.008)))
            block(a, x0, x1, y, y + 0.06, -0.30, 0.34, PAINT, skip='l' if s > 0 else 'r')         # [60] pressed ribs on the sides
        tube(a, (s*XH, 1.88, 0.30), (s*(XH + 0.012), 1.88, 0.30), 0.03, POP, 8, cap=True)         # [56] side markers on the head
    # the back: service door with a handle and two hinges                                          [60]
    block(a, -0.40, 0.40, 0.14, 1.50, ZB - 0.008, ZB, PAINT, skip='f')
    block(a, 0.28, 0.32, 0.78, 0.90, ZB - 0.03, ZB - 0.008, ALU, skip='f')
    for y in (0.40, 1.24):
        tube(a, (-0.41, y, ZB - 0.012), (-0.41, y + 0.10, ZB - 0.012), 0.012, ALU, 6, cap=True)
    tube(a, (0.47, 2.10, -0.415), (0.47, 0.0, -0.415), 0.015, ALU, 6)                             # [12] downpipe from the canopy, down the flat of the back
    block(a, -0.48, 0.48, 0.08, 0.11, ZF, ZF + 0.006, ALU, skip='b')                              # [10] kick strip


def shutter(a, lod):
    if lod == 1:
        block(a, -0.380, 0.380, 1.01, 1.545, 0.386, 0.402, ALU)                                   # [12]
        return
    n, h = 8, (1.545 - 1.04)/8
    for k in range(n):                                                                            # [32] eight pressed slats
        y0 = 1.04 + h*k
        out(a, [(-0.38, y0, 0.392), (0.38, y0, 0.392), (0.38, y0 + 0.6*h, 0.400), (-0.38, y0 + 0.6*h, 0.400)], (0.0, y0, 0.0), ALU)
        out(a, [(-0.38, y0 + 0.6*h, 0.400), (0.38, y0 + 0.6*h, 0.400), (0.38, y0 + h, 0.392), (-0.38, y0 + h, 0.392)], (0.0, y0, 0.0), ALU)
    zq(a, -0.38, 0.38, 1.04, 1.545, 0.386, ALU, -1)                                               # [2] its back
    for s in (-1, 1):
        xq(a, s*0.38, 1.04, 1.545, 0.386, 0.392, ALU, s)                                          # [4] edges
    yq(a, -0.38, 0.38, 1.545, 0.386, 0.392, ALU)                                                  # [2] top
    block(a, -0.38, 0.38, 1.01, 1.04, 0.386, 0.402, NVY)                                          # [12] rubber bottom rail
    block(a, -0.03, 0.03, 1.045, 1.075, 0.396, 0.403, POP, skip='b')                              # [10] lock


# ----------------------------------------------------------------------------
# reelpost
# ----------------------------------------------------------------------------
def emblem(a, z, s, lod):
    """A cream bicycle without spokes on the disc's face at z (s = 1 the +Z face): 46 triangles, 5 at the middle level."""
    C = (0.0, 2.22)

    def F(pts):
        out(a, [(x, y, z) for x, y in pts], (0.0, 2.22, z - s), CRM)

    def stroke(p, q, w):
        dx, dy = q[0] - p[0], q[1] - p[1]
        l = sqrt(dx*dx + dy*dy)
        nx, ny = -dy/l*w/2, dx/l*w/2
        F([(p[0] - nx, p[1] - ny), (q[0] - nx, q[1] - ny), (q[0] + nx, q[1] + ny), (p[0] + nx, p[1] + ny)])
    RA, FA, BBk, ST, HT = (-0.115, 2.17), (0.115, 2.17), (-0.01, 2.17), (-0.045, 2.30), (0.075, 2.30)
    if lod == 1:
        for c in (RA, FA):
            F([(c[0] - 0.08, c[1]), (c[0], c[1] - 0.08), (c[0] + 0.08, c[1]), (c[0], c[1] + 0.08)])
        F([BBk, HT, ST])
        return
    for c in (RA, FA):                                                                            # [32] two rings
        for k in range(8):
            t0, t1 = tau*k/8, tau*(k + 1)/8
            F([(c[0] + r*cos(t), c[1] + r*sin(t)) for r, t in ((0.064, t0), (0.086, t0), (0.086, t1), (0.064, t1))])
    for p, q in ((RA, BBk), (BBk, ST), (ST, HT), (BBk, HT), (HT, FA)):                            # [10] frame
        stroke(p, q, 0.02)
    stroke((-0.075, 2.32), (-0.02, 2.32), 0.02)                                                   # [4] saddle and bars
    stroke((0.06, 2.335), (0.11, 2.335), 0.02)


def reelpost(a, lod):
    n = 10 if lod == 0 else 5
    tube(a, (0.0, 0.0, 0.0), (0.0, 1.96, 0.0), 0.038, ALU, n, cap=True)                           # [36 / 16] post
    tube(a, (0.0, 0.0, 0.0), (0.0, 0.014, 0.0), 0.11, ALU, n, cap=True)                           # [36 / 16] base plate
    for y, key in ((1.05, POP), (1.17, (PARCH, 'lit'))):
        tube(a, (0.0, y, 0.0), (0.0, y + 0.06, 0.0), 0.042, key, n, cap=True)                     # [72 / 32] two reflective bands
    tube(a, (0.0, 2.22, -0.018), (0.0, 2.22, 0.018), 0.30, PET, 20 if lod == 0 else 10, cap=True)  # [76 / 36] the disc
    for s in (-1, 1):
        emblem(a, s*0.024, s, lod)                                                                # [92 / 10]
    block(a, -0.51, 0.51, 1.47, 1.717, 0.058, 0.078, (0x16212B, 'matte'))                         # [12] route blade, blank
    if lod == 1:
        return
    tube(a, (0.0, 1.86, 0.0), (0.0, 1.93, 0.0), 0.05, ALU, 10, cap=True)                          # [36] collar under the disc
    for s in (-1, 1):
        for k in range(20):                                                                       # [80] cream ring near the rim of each face
            t0, t1 = tau*k/20, tau*(k + 1)/20
            out(a, [(r*cos(t), 2.22 + r*sin(t), s*0.024) for r, t in ((0.262, t0), (0.285, t0), (0.285, t1), (0.262, t1))], (0.0, 2.22, 0.0), CRM)
        x0, x1 = sorted((s*0.51, s*0.53))
        block(a, x0, x1, 1.47, 1.717, 0.054, 0.082, POP, skip='l' if s > 0 else 'r')              # [20] end caps
    block(a, -0.05, 0.05, 1.50, 1.69, 0.0, 0.058, ALU, skip='fb')                                 # [8] clamp to the post


# ----------------------------------------------------------------------------
# sheffieldrack
# ----------------------------------------------------------------------------
def sheffieldrack(a, lod):
    galv = (0x9AA6A8, 'metal')
    if lod == 0:
        bend = [(0.338 + 0.10*cos(pi/2 - pi/8*k), 0.698 + 0.10*sin(pi/2 - pi/8*k)) for k in range(5)]   # top of the bend round to the leg
        path = [(-0.438, 0.0)] + [(-x, y) for x, y in bend[::-1]] + bend + [(0.438, 0.0)]
        n, taped = 8, (1, 2, 3, 4)
    else:
        path = [(-0.438, 0.0), (-0.438, 0.72), (-0.36, 0.798), (0.36, 0.798), (0.438, 0.72), (0.438, 0.0)]
        n, taped = 5, (1,)
    rings = []
    for k, (x, y) in enumerate(path):
        p, q = path[max(k - 1, 0)], path[min(k + 1, len(path) - 1)]
        t = unit((q[0] - p[0], q[1] - p[1], 0.0))
        u = (-t[1], t[0], 0.0)
        rings.append([(x + 0.027*u[0]*cos(tau*j/n), y + 0.027*u[1]*cos(tau*j/n), 0.027*sin(tau*j/n)) for j in range(n)])
    for l in range(len(rings) - 1):                                                               # [176 / 50] one continuous tube
        m = cen(rings[l] + rings[l + 1])
        for j in range(n):
            i = (j + 1) % n
            out(a, [rings[l][j], rings[l][i], rings[l + 1][i], rings[l + 1][j]], m, POP if l in taped else galv)
    for s in (-1, 1):
        x0, x1 = sorted((s*0.375, s*0.465))
        block(a, x0, x1, 0.0, 0.008, -0.08, 0.08, galv, skip='u')                                 # [20] plate feet
        if lod == 0:
            a.box((s*0.405, 0.012, 0.055), (0.02, 0.008, 0.02), 0x5C676B, 'metal')                # [24] a fixing bolt in each


# ----------------------------------------------------------------------------
# clubseat
# ----------------------------------------------------------------------------
def clubseat(a, lod):
    wood = (0x9B7248, 'matte')
    F, J, T, Rr, Fs = (0.0, 0.29), (0.43, -0.21), (0.93, -0.31), (0.0, -0.32), (0.43, 0.27)        # (y, z) in each side frame
    back = lambda y: -0.21 - 0.10*(y - 0.43)/0.50                                                 # z of the back posts at height y
    for s in (-1, 1):
        xa, xb = s*0.25, s*0.222
        if lod == 0:
            a.beam((xa, F[0], F[1]), (xa, J[0], J[1]), 0.022, wood[0], 'matte', depth=0.032)      # [96] front leg up to the seat, on into the back post
            a.beam((xa, J[0], J[1]), (xa, T[0], T[1]), 0.022, wood[0], 'matte', depth=0.032)
            a.beam((xb, Rr[0], Rr[1]), (xb, Fs[0], Fs[1]), 0.022, wood[0], 'matte', depth=0.032)   # the crossing leg
            a.beam((xa, 0.425, J[1]), (xa, 0.425, Fs[1]), 0.022, wood[0], 'matte', depth=0.026)    # seat rail
            tube(a, (s*0.205, 0.2406, 0.0102), (s*0.275, 0.2406, 0.0102), 0.015, ALU, 6, cap=True)   # [40] pivot bolts where the legs cross
            for z in (F[1], Rr[1]):
                x = xa if z > 0 else xb
                block(a, x - 0.016, x + 0.016, 0.0, 0.02, z - 0.02, z + 0.02, NVY, skip='u')      # [40] feet
            x0, x1 = sorted((s*0.228, s*0.268))
            for y in (0.61, 0.89):
                block(a, x0, x1, y - 0.01, y + 0.01, back(y) - 0.006, back(y) + 0.03, CRM, skip='lr')   # [32] the canvas wrapped round each post
        else:
            for p, q, x in ((F, J, xa), (J, T, xa), (Rr, Fs, xb)):
                tube(a, (x, p[0], p[1]), (x, q[0], q[1]), 0.018, wood, 3)                          # [36]
    for y, z in ((0.12, 0.15), (0.12, -0.155)):
        x = 0.25 if z > 0 else 0.222
        tube(a, (-x, y, z), (x, y, z), 0.011, wood, 4 if lod == 0 else 3)                         # [16 / 12] stretchers
    block(a, -0.24, 0.24, 0.431, 0.443, J[1], Fs[1], PAINT)                                       # [12] canvas seat, top at y 0.443
    # the striped canvas back, reclined with the posts: five stripes close, three at the middle level
    stripes = 5 if lod == 0 else 3
    y0, y1 = 0.60, 0.90
    for k in range(stripes):                                                                      # [20 / 12] both faces
        xa, xb = -0.25 + 0.5*k/stripes, -0.25 + 0.5*(k + 1)/stripes
        key = PAINT if k % 2 == 0 else CRM
        for dz, sg in ((0.022, 1), (0.012, -1)):
            out(a, [(xa, y0, back(y0) + dz), (xb, y0, back(y0) + dz), (xb, y1, back(y1) + dz), (xa, y1, back(y1) + dz)], (0.0, 0.75, back(0.75) + dz - sg), key)
    if lod == 1:
        return
    for y, sg in ((y0, -1), (y1, 1)):                                                             # [4] its top and bottom edges
        yq(a, -0.25, 0.25, y, back(y) + 0.012, back(y) + 0.022, CRM, sg)
    tube(a, (-0.25, y1, back(y1) + 0.017), (0.25, y1, back(y1) + 0.017), 0.009, PET, 4)           # [24] piping: petrol on the back, cream on the seat
    tube(a, (-0.25, y0, back(y0) + 0.017), (0.25, y0, back(y0) + 0.017), 0.009, PET, 4)
    tube(a, (-0.24, 0.437, Fs[1]), (0.24, 0.437, Fs[1]), 0.009, CRM, 4)


def create(a):
    for lod in (0, 1):
        a.asset('rushbox', lod)
        rushbox_body(a, lod)
        a.part('shutter', (0.0, 1.01, 0.392))
        shutter(a, lod)
    for name, fn in (('reelpost', reelpost), ('sheffieldrack', sheffieldrack), ('clubseat', clubseat)):
        for lod in (0, 1):
            a.asset(name, lod)
            fn(a, lod)
