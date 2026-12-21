"""Bottom to Top · group 69 · Steel Valley: brassstaff, the miniature single-line staff for linekey. One level.

Metres. Long axis X, +Y up, +Z faces the worker. One 'body' part; its pivot (0, 0, 0) is the centre of the grip.

Turned about the X axis with 12 radial faces throughout. Overall x -0.144 to +0.144 (0.288 long).
Largest diameter 26 mm (the two big collars), so it lies in the 30 mm trough of linekey with 2 mm to spare all round.

  grip            x -0.047..+0.047 (the central 94 mm), plain, 19 mm diameter, nothing projecting
  identity stripe red enamel on the two grip facets that face +Z and -Z, each about 4.9 mm wide and 94 mm long,
                  so it reads from the worker's side and from behind
  each side, going outward from the grip:
    inner collar  |x| 0.049..0.061, 23 mm, worn brass, with 2 mm and 1.5 mm dark bronze bevels
    recessed band |x| 0.0645..0.0745, 16 mm, dark bronze, between 2 mm shoulders (the two distinctive bands)
    shaft         |x| 0.0765..0.098, 20 mm
    big collar    |x| 0.100..0.112, 26 mm, worn brass, 2 mm bevels
    neck          |x| 0.114..0.128, tapering 21 to 18 mm
  -X end          a rounded knob, 25 mm, x -0.144..-0.128
  +X end          a plain stepped tip, 22 mm, x 0.128..0.144

Front: the +Z side; hold it with the knob to the left (-X) and the stepped tip to the right (+X).
Brass and bronze are 'metal', the stripe is 'paint'. 740 triangles by count (30 bands x 24, two end fans of 10).
"""
from math import cos, sin, tau

BRASS, WORN, BRONZE, RED = 0xC9A24A, 0xE0B455, 0x5E4420, 0xA8322A
B, W, D = (BRASS, 'metal'), (WORN, 'metal'), (BRONZE, 'metal')
N = 12


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def out(a, pts, c, key):
    """Face wound to look away from the point c."""
    n = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
    m = tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))
    if dot(n, sub(m, c)) < 0:
        pts = pts[::-1]
    a.face(list(pts), key[0], key[1])


def side(s, end):
    """Profile of one side from the grip outward: (x, radius, key of the band that starts here)."""
    body = [(0.047, 0.0095, D), (0.049, 0.0115, W), (0.061, 0.0115, D), (0.0625, 0.0100, D), (0.0645, 0.0080, D), (0.0745, 0.0080, D),
            (0.0765, 0.0100, B), (0.098, 0.0100, D), (0.100, 0.0130, W), (0.112, 0.0130, D), (0.114, 0.0105, B), (0.128, 0.0090, D)]
    return [(s*x, r, k) for x, r, k in body + end]


KNOB = [(0.132, 0.0125, W), (0.140, 0.0125, D), (0.144, 0.0070, None)]
TIP = [(0.130, 0.0110, W), (0.139, 0.0110, D), (0.141, 0.0095, B), (0.144, 0.0085, None)]


def ring(x, r):
    # vertex k sits at angle (k - 0.5)/N of a turn from +Z, so face 0 is centred on +Z and face N/2 on -Z
    return [(x, r*sin(tau*(k - 0.5)/N), r*cos(tau*(k - 0.5)/N)) for k in range(N)]


def turned(a, prof):
    rings = [ring(x, r) for x, r, _ in prof]
    for j in range(len(prof) - 1):
        xm = (prof[j][0] + prof[j + 1][0])/2
        for k in range(N):
            k1 = (k + 1) % N
            out(a, [rings[j][k], rings[j][k1], rings[j + 1][k1], rings[j + 1][k]], (xm, 0.0, 0.0), prof[j][2])
    x, last = prof[-1][0], rings[-1]                                                              # flat end
    inside = (x*0.9, 0.0, 0.0)
    for k in range(1, N - 1):
        out(a, [last[0], last[k], last[k + 1]], inside, D)


def create(a):
    a.asset('brassstaff', 0)
    # the grip, with the enamel stripe on the faces towards +Z and -Z
    A, Z = ring(-0.047, 0.0095), ring(0.047, 0.0095)
    for k in range(N):
        k1 = (k + 1) % N
        out(a, [A[k], A[k1], Z[k1], Z[k]], (0.0, 0.0, 0.0), (RED, 'paint') if k in (0, N//2) else B)
    turned(a, side(-1, KNOB))
    turned(a, side(1, TIP))
