"""Hard Shoulder FM · group 78 · the lollipop man. Winifred Hocking in and out of her copper coat, Mr Keast, both their
portraits, and his sign.

Game axes, metres: +X right of the figure's screen side, +Y up, +Z the way they face. Expects two module level names,
people and portraits, holding the functions of art/Models/people.py and art/Models/portraits.py. Every colour is fixed.

  wincopper wincardy keast    levels 0 1, the 13 parts of walker0 on walker0's pivots
  portraitwin portraitkeast   level 0, parts head eyes closed about (0, 1.50, -0.005)
  crossingstick               levels 0 1, part body, foot at the origin, faces +Z

COAT      Its skirt is two half shells, one on each thigh, lapped 7 degrees past the middle front and back and slit up both
          sides from y 0.48. Nothing hangs on the shins. The halves stay lapped to about 14 degrees of swing either way.
PENNIES   412 discs at level 0, 14 triangles each, so 5,768 triangles between OLD, MID and BRIGHT. Nothing else uses those.
SIGN      1.960 to the top. Yellow face centre (0, 1.728, 0.0125), radius 0.184, faces +Z. A bar fits x +-0.176, y +-0.030.
"""
from pathlib import Path
import runpy
from types import SimpleNamespace

# Both original rigs are part of this editable source pack.
people = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("people.py"))))
portraits = SimpleNamespace(**runpy.run_path(str(Path(__file__).with_name("portraits.py"))))
from math import cos, sin, tau, pi, sqrt, radians

# walker0's build, which sets every pivot
G, SW = 1.16, 1.08
GL = 0.75 + 0.25*G
HIP, KNEE, ANKLE = 0.095*GL, 0.095*GL*0.97, 0.095*GL*0.95
SHOULDER = 0.228*SW + 0.02*(G - 1)
ELBOW = SHOULDER + 0.022
WRIST = ELBOW + 0.012

# A closer pass on both portraits, the cardigan's cables and a pencil in her hair. Off, so the bake matches the one on test.
SECOND_PASS = False

OLD, MID, BRIGHT = 0x8A4A2B, 0xB3653A, 0xE39A62                                               # copper, and only the pennies
OILSKIN, OILSKIN2, LINING = 0x1F2B35, 0x2A3945, 0x7B2F4A
CARDY, CARDY2, CUFFS, BLOUSE = 0x86A392, 0x7A9686, 0x6C8878, 0xEFE6D2
SKIRTS, SKIRTS2, BRAID, SLIP = 0x74304A, 0x68293F, 0xE3C27A, 0xD9CDB6
STOCKING, COURT, COURT2, BRASS = 0xB88F78, 0x3B1C2A, 0x20141B, 0xC9A24A
SNOW, SNOW2, LEMON, TWILL, TWILL2 = 0xECEAE1, 0xD7D8D1, 0xE4EE3A, 0xB59B70, 0xA68C63
CHECK, CHECK2, CHECK3, KNIT = 0xE9E2CF, 0x9DB0B6, 0x5C7686, 0x39424D
TWEED, TWEED2, TWEED3, BROGUE, BROGUE2, IRONWARE = 0x343A40, 0x3F464C, 0x2A2F35, 0x5C361F, 0x2B1C13, 0x5D686B

WIN = {'skin': 0xE3B79C, 'wall': 0xC99177, 'stone': 0xC1223C, 'hair': 0xF3EEE2, 'trim': 0xD9D5CC, 0x9C5548: 0xC1223C, 0x3A2A22: 0x4F7C74}
KEAST = {'skin': 0xD9A98E, 'wall': 0xBD8570, 'stone': 0xB4756A, 'hair': 0xC9CCCA, 'trim': 0xE2E3DF, 0x3A2A22: 0x4E7391}


class Fixed:
    """The studio adapter with the live colour channels pinned to one person."""
    def __init__(self, a, tones):
        self.a, self.tones = a, tones

    def asset(self, name, lod):
        self.a.asset(name, lod)

    def part(self, name, pivot=(0, 0, 0)):
        self.a.part(name, pivot)

    def mesh(self, verts, faces, colour, material='matte', bevel=0.0):
        self.a.mesh(verts, faces, self.tones.get(colour, colour), material, bevel)

    def face(self, points, colour, material='matte'):
        self.a.face(points, self.tones.get(colour, colour), material)

    def box(self, centre, size, colour, material='matte', bevel=0.0):
        self.a.box(centre, size, self.tones.get(colour, colour), material, bevel)

    def beam(self, start, end, width, colour, material='matte', depth=None):
        self.a.beam(start, end, width, self.tones.get(colour, colour), material, depth)

    def tube(self, start, end, radius, colour, material='matte', sides=10, top=None, cap=True):
        self.a.tube(start, end, radius, self.tones.get(colour, colour), material, sides, top, cap)


def joint(a, name, s=0):
    at = dict(torso=(0, 0.91, 0), head=(0, 1.50, -0.005), thigh=(s*HIP, 0.91, 0), shin=(s*KNEE, 0.50, 0.012), shoe=(s*ANKLE, 0.13, 0),
              arm=(s*SHOULDER, 1.39, 0), forearm=(s*ELBOW, 1.10, 0.004))[name]
    a.part(name + {0: '', 1: 'R', -1: 'L'}[s], at)


def way(s, d):
    """Degrees round a body for the side s: 0 straight out to the side, 90 the front, -90 the back."""
    return d if s > 0 else 180 - d


def half(prof, s, ys, ds, off=0.0, fold=0.0, phase=0):
    """Loops of points over one side of a skirt or coat at the angles ds, lowest first. fold throws alternate lines out and
    in, more towards the hem. Where the two halves lap, the -X one is tucked 9 mm under."""
    low, high, rows = prof[0][0][1], prof[0][-1][1], []
    for y in ys:
        row = []
        for i, d in enumerate(ds):
            h = off + fold*(1 if (i + phase) % 2 else -1)*(high - y)/(high - low) - (0.009 if s < 0 and abs(d) > 80 else 0.0)
            row.append(people.frame(prof, y, way(s, d), h)[0])
        rows.append(row if s > 0 else row[::-1])
    return rows


def spread(d0, d1, n):
    return [d0 + (d1 - d0)*i/n for i in range(n + 1)]


# ----------------------------------------------------------------------------
# Win: what never changes, the skirt, the stockings and the shoes
# ----------------------------------------------------------------------------
SKIRT = ([(0, 0.118, -0.014, 0.250, 0.226), (0, 0.220, -0.010, 0.238, 0.212), (0, 0.400, -0.006, 0.222, 0.192), (0, 0.600, -0.002, 0.206, 0.172),
          (0, 0.800, 0.000, 0.190, 0.152), (0, 0.960, 0.000, 0.168, 0.128)], 16)


def win_hips(a, lod):
    """Hips and an underskirt that never moves, so when the two halves of the skirt part there is more skirt behind them."""
    n = (12, 8)[lod]
    people.stack(a, [(0, 0.190, -0.006, 0.172, 0.138), (0, 0.560, 0, 0.168, 0.134), (0, 0.860, 0, 0.158, 0.122)], n, SKIRTS2, bottom=True)
    people.stack(a, [(0, 0.840, 0, 0.166, 0.128), (0, 0.990, 0, 0.158, 0.120)], n, SKIRTS2, top=True)


def win_legs(a, lod):
    for s in (-1, 1):
        joint(a, 'thigh', s)
        ds = spread(-97, 97, (10, 6)[lod])
        ys = ([0.118, 0.220, 0.400, 0.600, 0.800, 0.945], [0.118, 0.480, 0.945])[lod]
        rows = half(SKIRT, s, ys, ds, 0.0, 0.007)
        inner = half(SKIRT, s, [0.170, 0.118], ds, -0.010, 0.007)
        people.loft(a, inner + rows[:1], SKIRTS2, wrap=False)
        people.loft(a, rows, SKIRTS, wrap=False)
        if lod == 0:                                                                          # two rows of braid above the hem
            for y in (0.150, 0.182):
                people.loft(a, half(SKIRT, s, [y - 0.006], ds, -0.002, 0.007) + half(SKIRT, s, [y], ds, 0.005, 0.007) + half(SKIRT, s, [y + 0.006], ds, -0.002, 0.007), BRAID, wrap=False)
        joint(a, 'shin', s)
        leg = [(s*ANKLE, 0.090, 0.000, 0.033, 0.037), (s*ANKLE, 0.300, -0.006, 0.047, 0.053), (s*KNEE, 0.520, 0.012, 0.055, 0.058)]
        people.stack(a, leg if lod == 0 else leg[::2], (8, 4)[lod], STOCKING, top=True)
        joint(a, 'shoe', s)
        win_shoe(a, s*ANKLE, lod)


def win_shoe(a, cx, lod):
    """Dark plum court shoe with a strap, a small heel and a brass buckle. Always the same pair."""
    if lod:
        a.box((cx, 0.045, 0.040), (0.082, 0.090, 0.235), COURT)
        return
    people.shoe(a, cx, 0, COURT, COURT2, collar=0.098, st=0.026)
    a.box((cx, 0.020, -0.078), (0.062, 0.040, 0.052), COURT2)
    a.beam((cx - 0.046, 0.092, 0.052), (cx + 0.046, 0.092, 0.052), 0.018, COURT, 'matte', depth=0.012)
    a.box((cx + 0.030, 0.0985, 0.052), (0.016, 0.008, 0.022), BRASS, 'metal')
    a.box((cx, 0.080, 0.112), (0.036, 0.012, 0.016), COURT2)


# ----------------------------------------------------------------------------
# Win's coat and its 412 pennies
# ----------------------------------------------------------------------------
COAT = ([(0, 0.850, 0.000, 0.219, 0.172), (0, 0.930, 0.000, 0.204, 0.158), (0, 1.020, 0.004, 0.193, 0.148), (0, 1.120, 0.012, 0.202, 0.160),
         (0, 1.230, 0.018, 0.215, 0.168), (0, 1.330, 0.008, 0.223, 0.152), (0, 1.395, -0.002, 0.211, 0.126), (0, 1.435, -0.008, 0.152, 0.100),
         (0, 1.462, -0.010, 0.094, 0.084)], 16)
TAILS = ([(0, 0.150, -0.026, 0.292, 0.272), (0, 0.300, -0.018, 0.274, 0.248), (0, 0.480, -0.010, 0.256, 0.224), (0, 0.650, -0.004, 0.240, 0.204),
          (0, 0.800, 0.000, 0.225, 0.184), (0, 0.940, 0.000, 0.206, 0.160)], 16)


def sleeve(s, wide, low):
    """Upper and lower sleeve for the side s, as profiles that pennies and patches can be laid on."""
    k = 1.0 + wide
    top = [(s*ELBOW, 1.080, 0.004, 0.048*k, 0.052*k), (s*(ELBOW - 0.004), 1.160, 0.003, 0.050*k, 0.055*k), (s*(SHOULDER + 0.010), 1.260, 0.000, 0.055*k, 0.060*k),
           (s*(SHOULDER - 0.018), 1.345, -0.002, 0.062*k, 0.066*k), (s*(SHOULDER - 0.034), 1.392, -0.003, 0.056*k, 0.060*k), (s*(SHOULDER - 0.052), 1.424, -0.005, 0.036, 0.042)]
    end = [(s*WRIST, low, 0.030, 0.045*k, 0.049*k), (s*(ELBOW + 0.010), 0.910, 0.026, 0.041*k, 0.045*k), (s*(ELBOW + 0.006), 0.990, 0.017, 0.042*k, 0.046*k),
           (s*ELBOW, 1.115, 0.004, 0.045*k, 0.049*k)]
    return (top, 8), (end, 8)


def arrange():
    """Where every penny goes: a mantle of scales from the collar to the small of her back, a tail running on down the coat,
    a double hem, both front edges, the shoulders and the cuffs. The front edges take whatever is left of the 412."""
    out = {'torso': [], 'thigh': {1: [], -1: []}, 'arm': {1: [], -1: []}, 'forearm': {1: [], -1: []}}
    rows = (9, 10, 11, 12, 11, 12, 11, 12, 11, 12, 11, 10, 11, 10, 9, 10, 9, 8, 7)
    for r, m in enumerate(rows):
        for i in range(m):
            out['torso'].append((1.392 - 0.0272*r, -90 + 10.6*(i - (m - 1)/2), 0.001, (OLD, MID, MID, OLD, MID)[(3*r + 2*i) % 5]))
    for s in (1, -1):
        skirt = out['thigh'][s]
        for r, m in enumerate((4, 4, 3, 3, 3, 2, 2, 2, 1, 1, 1)):                              # 26, the tail
            skirt += [(0.866 - 0.033*r, -90 + 9.6*(i + 0.5), 0.004, (MID, OLD, MID)[(r + i) % 3]) for i in range(m)]
        for sign in (1, -1):                                                                   # 34, the hem
            skirt += [(0.176, sign*(11 + 9*i), 0.009, OLD if i % 3 else MID) for i in range(9)]
            skirt += [(0.206, sign*(15.5 + 9*i), 0.009, MID if i % 3 else OLD) for i in range(8)]
        skirt += [(0.256 + 0.046*i, 85, 0.007, BRIGHT if i > 8 else MID) for i in range(13)]    # 13, the front edge
        for r, m in enumerate((4, 5, 4)):                                                      # 13, the shoulder
            out['arm'][s] += [(1.372 - 0.028*r, 27*(i - (m - 1)/2), 0.001, (OLD, MID)[(r + i) % 2]) for i in range(m)]
        out['forearm'][s] += [(0.884, 40*i, 0.002, BRIGHT if i % 2 else MID) for i in range(9)]    # 9, the cuff
    left = 412 - len(out['torso']) - sum(len(out[k][s]) for k in ('thigh', 'arm', 'forearm') for s in (1, -1))
    for i in range(left):
        s, k = (1, -1)[i % 2], (i//2)/((left + 1)//2 - 1)
        y = 0.905 + 0.455*k
        out['torso'].append((y, 90 - s*(6.5 + 19*max(k - 0.30, 0)), 0.014, BRIGHT if 0.25 < k < 0.75 else MID))
    return out


def pennies(a, prof, spots, r=0.0185):
    """Old two-penny pieces sewn on by the top edge: an octagon and the lower half of its rim, 14 triangles each."""
    sets = {}
    for y, d, off, tone in spots:
        c, u, v, n = people.frame(prof, y, d, off)
        verts, faces = sets.setdefault(tone, ([], []))
        b = len(verts)
        for k, drop in [(k, 0.0) for k in range(8)] + [(k % 8, 0.0026) for k in range(4, 9)]:
            x, z = r*cos(tau*k/8), r*sin(tau*k/8)
            verts.append(people.add(people.add(people.add(c, u, x), v, z), n, 0.0072 - 0.20*z - drop))
        faces.append(tuple(b + k for k in range(8)))
        faces += [(b + 4 + j, b + 8 + j, b + 9 + j, b + (5 + j) % 8) for j in range(4)]
    for tone, (verts, faces) in sets.items():
        a.mesh(verts, faces, tone, 'metal')


def far_pennies(a, prof, spots):
    """The same scatter from across the lane: every third one, bigger, as a hexagon of 4 triangles."""
    for tone in (OLD, MID, BRIGHT):
        verts, faces = [], []
        for y, d, off, key in spots[1::3]:
            if key != tone:
                continue
            c, u, v, n = people.frame(prof, y, d, off + 0.006)
            faces.append(tuple(len(verts) + k for k in range(6)))
            for k in range(6):
                x, z = 0.031*cos(tau*k/6), 0.031*sin(tau*k/6)
                verts.append(people.add(people.add(people.add(c, u, x), v, z), n, 0.0060 - 0.16*z))
        if faces:
            a.mesh(verts, faces, tone, 'metal')


def coat_tails(a, s, lod):
    """One side of the coat below the waist: whole to the knee, then slit up the side into a front and a back panel."""
    joint(a, 'thigh', s)
    m = (5, 3)[lod]
    top = half(TAILS, s, ([0.480, 0.560, 0.650, 0.800, 0.935], [0.480, 0.935])[lod], spread(-97, 97, 2*m), 0.0, 0.007)
    people.loft(a, top, OILSKIN, wrap=False)
    for sign, phase in ((1, 1), (-1, 0)):                                                       # phase keeps the folds running through the knee
        def angles(y):
            ds = spread(6.0*(0.480 - y)/0.330, 97, m)
            return ds if sign > 0 else [-d for d in ds[::-1]]
        low = [half(TAILS, s, [y], angles(y), 0.0, 0.007, phase)[0] for y in ([0.150, 0.300, 0.400, 0.480], [0.150, 0.480])[lod]]
        people.loft(a, low, OILSKIN, wrap=False)
        people.loft(a, half(TAILS, s, [0.240, 0.150], angles(0.150), -0.010, 0.007, phase) + low[:1], LINING, wrap=False)      # lining, turned at the hem


def coat_body(a, lod):
    joint(a, 'torso')
    rings, n = COAT
    people.stack(a, rings if lod == 0 else [rings[i] for i in (0, 2, 4, 5, 8)], (16, 8)[lod], OILSKIN, top=True, bottom=True)
    people.stack(a, [(0, 1.380, -0.008, 0.056, 0.058), (0, 1.530, 0.000, 0.047, 0.050)], 6 if lod == 0 else 4, 'skin')
    if lod:
        people.stack(a, [(0, 1.430, -0.010, 0.104, 0.100), (0, 1.505, -0.016, 0.120, 0.118)], 6, OILSKIN2)
        people.pad(a, COAT, [1.180, 1.412], 78, 102, 1, 0.006, CARDY)
        far_pennies(a, COAT, arrange()['torso'])
        return
    storm_collar(a)
    # open at the throat: blouse and cardigan in the V, the turned front edges either side
    people.pad(a, COAT, [1.150, 1.230, 1.330, 1.412], 69, 111, 4, 0.004, CARDY)
    people.pad(a, COAT, [1.270, 1.340, 1.418], 79, 101, 2, 0.008, BLOUSE)
    for y in (1.170, 1.225):
        people.slab(a, people.frame(COAT, y, 89, 0.004), 0.020, 0.020, 0.006, 0xE8D9B4, 'paint', 0.005)
    for s in (1, -1):
        rows = [0.870, 1.010, 1.120, 1.230, 1.330, 1.405]
        lean = (2.0, 2.0, 6.0, 11.0, 15.0, 19.0)
        inner = [people.frame(COAT, y, 90 - s*k, 0.012)[0] for y, k in zip(rows, lean)]
        outer = [people.frame(COAT, y, 90 - s*(k + 12 + (5 if y > 1.2 else 0)), 0.012)[0] for y, k in zip(rows, lean)]
        root_i = [people.frame(COAT, y, 90 - s*k, -0.003)[0] for y, k in zip(rows, lean)]
        root_o = [people.frame(COAT, y, 90 - s*(k + 13 + (5 if y > 1.2 else 0)), -0.003)[0] for y, k in zip(rows, lean)]
        lines = [root_o, outer, inner, root_i]
        loops = [[line[i] for line in (lines if s > 0 else lines[::-1])] for i in range(len(rows))]
        people.loft(a, loops, OILSKIN2, wrap=False)
    for d in (52, 128):                                                                         # slanting pockets
        people.pad(a, COAT, [0.935, 1.035], d - 9, d + 9, 2, 0.010, OILSKIN2)
    people.slab(a, people.frame(COAT, 1.045, 90, 0.013), 0.052, 0.020, 0.008, BRASS, 'metal', 0.004)       # one brass hook does it up
    pennies(a, COAT, arrange()['torso'])


def storm_collar(a):
    """Stand-up collar, open in front, its lining showing where it rolls over."""
    under, edge, inside, root = [], [], [], []
    for i in range(15):
        th = radians(118 + 304*i/14)
        c, s = cos(th), sin(th)
        back = 0.5 - 0.5*s
        under.append((0.098*c, 1.436, -0.010 + 0.092*s))
        edge.append((0.122*c, 1.498 + 0.040*back, -0.016 + 0.118*s))
        inside.append((0.114*c, 1.500 + 0.040*back, -0.016 + 0.110*s))
        root.append((0.082*c, 1.440, -0.010 + 0.078*s))
    people.loft(a, [under, edge], OILSKIN2, wrap=False)
    people.loft(a, [edge, inside, root], LINING, wrap=False)


def hand(a, s, lod, skin='skin', ring=None):
    if lod:
        people.stack(a, [(s*(WRIST - 0.002), 0.705, 0.050, 0.022, 0.028), (s*WRIST, 0.866, 0.030, 0.025, 0.030)], 4, skin, bottom=True, fat=1.25)
        return
    people.stack(a, [(s*(WRIST - 0.006), 0.705, 0.046, 0.022, 0.025), (s*(WRIST + 0.002), 0.745, 0.058, 0.027, 0.036), (s*(WRIST + 0.003), 0.805, 0.046, 0.030, 0.038),
                     (s*WRIST, 0.868, 0.030, 0.026, 0.030)], 6, skin, bottom=True)
    a.beam((s*(WRIST - 0.010), 0.835, 0.066), (s*(WRIST - 0.022), 0.785, 0.094), 0.026, skin, 'matte', depth=0.024)
    a.beam((s*(WRIST - 0.022), 0.787, 0.094), (s*(WRIST - 0.024), 0.750, 0.098), 0.022, skin, 'matte', depth=0.020)
    if ring:
        a.box((s*(WRIST + 0.030), 0.748, 0.070), (0.010, 0.010, 0.014), ring, 'metal')


def wincopper(a, lod):
    a.asset('wincopper', lod)
    win_hips(a, lod)
    coat_body(a, lod)
    win_head(a, lod)
    win_legs(a, lod)
    plan = arrange()
    for s in (-1, 1):
        coat_tails(a, s, lod)
        sew = (pennies, far_pennies)[lod]
        sew(a, TAILS, [(y, way(s, d), off, tone) for y, d, off, tone in plan['thigh'][s]])
        upper, lower = sleeve(s, 0.24, 0.848)
        joint(a, 'arm', s)
        people.cloth(a, upper[0] if lod == 0 else upper[0][::2] + upper[0][-1:], (8, 5)[lod], OILSKIN, top=True)
        sew(a, upper, [(y, way(s, d), off, tone) for y, d, off, tone in plan['arm'][s]])
        joint(a, 'forearm', s)
        people.cloth(a, lower[0] if lod == 0 else lower[0][::3], (8, 5)[lod], OILSKIN)
        sew(a, lower, [(y, way(s, d), off, tone) for y, d, off, tone in plan['forearm'][s]])
        if lod == 0:
            people.stack(a, [(s*WRIST, 0.905, 0.027, 0.036, 0.040), (s*WRIST, 0.852, 0.030, 0.047, 0.051)], 8, LINING)     # up the cuff
        hand(a, s, lod, ring=BRASS)


# ----------------------------------------------------------------------------
# Win without it: a cardigan done up one button out
# ----------------------------------------------------------------------------
WOOL = ([(0, 0.838, 0.000, 0.199, 0.154), (0, 0.905, 0.000, 0.188, 0.144), (0, 1.020, 0.004, 0.179, 0.137), (0, 1.120, 0.012, 0.188, 0.150),
         (0, 1.230, 0.018, 0.202, 0.158), (0, 1.330, 0.008, 0.214, 0.144), (0, 1.395, -0.002, 0.204, 0.120), (0, 1.435, -0.008, 0.144, 0.094),
         (0, 1.460, -0.010, 0.088, 0.078)], 16)


def cardigan(a, lod):
    joint(a, 'torso')
    rings, n = WOOL
    people.stack(a, rings if lod == 0 else [rings[i] for i in (0, 2, 4, 5, 8)], (16, 8)[lod], CARDY, top=True, bottom=True)
    people.stack(a, [(0, 1.380, -0.008, 0.056, 0.058), (0, 1.530, 0.000, 0.047, 0.050)], 6 if lod == 0 else 4, 'skin')
    if lod:
        people.pad(a, WOOL, [0.840, 1.400], 86, 94, 1, 0.008, CUFFS)
        people.stack(a, [(0, 1.432, -0.008, 0.094, 0.090), (0, 1.478, -0.008, 0.068, 0.066)], 6, BLOUSE)
        return
    people.hoop(a, WOOL, 0.842, 0.888, 0.005, CUFFS)
    # her left front has ended up an inch low, so there is a button to spare at the top and a hole at the bottom
    people.pad(a, WOOL, [0.842, 1.020, 1.120, 1.230, 1.300], 90, 97, 1, 0.009, CUFFS)
    people.pad(a, WOOL, [0.872, 1.020, 1.120, 1.230, 1.332], 83.5, 90.5, 1, 0.014, CUFFS)
    a.box((-0.034, 0.822, 0.150), (0.058, 0.060, 0.014), CUFFS)
    for i in range(6):
        y = 0.885 + 0.083*i
        people.slab(a, people.frame(WOOL, y, 87.5 if i < 5 else 95, 0.014 if i < 5 else 0.009), 0.021, 0.021, 0.006, 0xE8D9B4, 'paint', 0.005)
    for d in (52, 128, 12, 168, -50, -76, -104, -130) if SECOND_PASS else ():                   # cables, front, sides and back
        rows = [0.900, 1.020, 1.120, 1.230, 1.330, 1.395]
        people.loft(a, [[people.frame(WOOL, y, d + e, h)[0] for e, h in ((-3.5, -0.001), (0, 0.0055), (3.5, -0.001))] for y in rows], CARDY2, wrap=False)
    people.pad(a, WOOL, [1.268, 1.340, 1.412], *((72, 108, 4) if SECOND_PASS else (82, 98, 2)), 0.003, BLOUSE)
    for s in (1, -1):                                                                           # shawl of rib, blouse collar, sagging pockets
        rows, lean = [1.262, 1.330, 1.392, 1.428], (3.0, 10.0, 17.0, 30.0)
        inner = [people.frame(WOOL, y, 90 - s*k, 0.010)[0] for y, k in zip(rows, lean)]
        outer = [people.frame(WOOL, y, 90 - s*(k + 13), 0.006)[0] for y, k in zip(rows, lean)]
        lines = [outer, inner]
        people.loft(a, [[line[i] for line in (lines if s > 0 else lines[::-1])] for i in range(4)], CUFFS, wrap=False)
        tip, neck = people.frame(WOOL, 1.372, 90 - s*15, 0.016)[0], (s*0.012, 1.452, 0.074)
        a.mesh([neck, (s*0.074, 1.466, 0.020), (s*0.066, 1.420, 0.086), tip, (s*0.020, 1.418, 0.112)], [(0, 4, 3), (0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 3, 4), (0, 2, 3), (0, 1, 2)], BLOUSE)
        people.pad(a, WOOL, [0.905, 1.000], way(s, 40), way(s, 66), 2, 0.012, CARDY2)
        people.pad(a, WOOL, [0.988, 1.012], way(s, 39), way(s, 67), 2, 0.017, CUFFS)
    people.slab(a, people.frame(WOOL, 1.018, 52, 0.014), 0.040, 0.034, 0.010, BLOUSE, 'matte', 0.008)          # hankie
    people.stack(a, [(0, 1.440, -0.008, 0.078, 0.074), (0, 1.486, -0.006, 0.066, 0.064)], 10, BLOUSE)
    people.slab(a, people.frame(WOOL, 1.340, 66, 0.004), 0.030, 0.026, 0.010, BRASS, 'metal', 0.007)           # brooch
    for (y0, d0), (y1, d1) in (((1.030, 22), (1.105, 38)), ((1.280, 24), (1.215, 44)), ((1.080, -22), (1.020, -44)), ((1.300, -26), (1.225, -50))):
        people.crease(a, WOOL, (y0, d0), (y1, d1), 0.028, 0.008, CARDY)
        people.crease(a, WOOL, (y0, 180 - d0), (y1, 180 - d1), 0.028, 0.008, CARDY)


def wincardy(a, lod):
    a.asset('wincardy', lod)
    win_hips(a, lod)
    cardigan(a, lod)
    win_head(a, lod)
    win_legs(a, lod)
    for s in (-1, 1):
        upper, lower = sleeve(s, 0.04, 0.862)
        joint(a, 'arm', s)
        people.cloth(a, upper[0] if lod == 0 else upper[0][::2] + upper[0][-1:], (8, 5)[lod], CARDY, top=True)
        if lod == 0:
            for p, q in (((1.325, 95), (1.270, 50)), ((1.210, 60), (1.165, 105))):
                people.crease(a, upper, (p[0], way(s, p[1])), (q[0], way(s, q[1])), 0.022, 0.007, CARDY)
        joint(a, 'forearm', s)
        people.cloth(a, lower[0] if lod == 0 else lower[0][::3], (8, 5)[lod], CARDY)
        if lod == 0:
            people.hoop(a, lower, 0.866, 0.906, 0.005, CUFFS)
            people.pad(a, lower, [1.030, 1.092], way(s, -125), way(s, -50), 2, 0.005, 0xB9A07E if s > 0 else CARDY2)        # one elbow darned in the wrong wool
        hand(a, s, lod, ring=BRASS)


# ----------------------------------------------------------------------------
# hair like a meringue
# ----------------------------------------------------------------------------
PIPED = ((0.00, 0.094, 0.106, -0.012), (0.10, 0.117, 0.128, -0.012), (0.21, 0.130, 0.140, -0.012), (0.32, 0.120, 0.129, -0.013), (0.43, 0.126, 0.133, -0.013),
         (0.55, 0.106, 0.111, -0.012), (0.65, 0.110, 0.113, -0.010), (0.77, 0.082, 0.085, -0.006), (0.86, 0.074, 0.075, -0.001), (0.95, 0.036, 0.037, 0.008),
         (1.00, 0.010, 0.010, 0.020))


def meringue(a, n, steps, lobes, base=1.652, tall=0.298):
    """Piped up from a star nozzle in one go: lobes that twist as they climb over three soft shelves to a flick."""
    def size(t):
        for p, q in zip(PIPED, PIPED[1:]):
            if t <= q[0]:
                k = (t - p[0])/(q[0] - p[0])
                return [u + (v - u)*k for u, v in zip(p[1:], q[1:])]
        return PIPED[-1][1:]

    loops = []
    for i in range(steps + 1):
        t = i/steps
        rx, rz, z = size(t)
        loop = []
        for k in range(n):
            th = tau*k/n                                                                       # 0 is the nose
            m = 1.0 + (0.070*cos(lobes*th + 2.4*t*lobes/3) if lobes else 0.0)
            lift = 0.050*max(cos(th), 0.0)*(1 - t)**2
            loop.append((m*rx*sin(th), base + tall*t + lift, z + m*rz*cos(th)))
        loops.append(loop[::-1])                                                               # from +X towards +Z
    tip = (0.0, base + tall + 0.012, 0.030)
    verts, faces = [p for loop in loops for p in loop] + [tip], {}
    for i in range(steps):
        for k in range(n):
            j = (k + 1) % n
            mid = tau*(n - k - 1.5)/n
            tone = 'trim' if (cos(lobes*mid + 2.4*(i + 0.5)/steps*lobes/3) < -0.35 if lobes else (i + k) % 3 == 0) else 'hair'
            faces.setdefault(tone, []).extend(people.ridge(verts, (i*n + j, i*n + k, (i + 1)*n + k, (i + 1)*n + j)))
    faces['hair'] += [(len(verts) - 1, steps*n + (k + 1) % n, steps*n + k) for k in range(n)]
    for tone, fs in faces.items():
        a.mesh(verts, fs, tone)


def pencil(a, sides):
    """The one she has been looking for since the spring."""
    p, q = (-0.140, 1.792, 0.034), (0.136, 1.846, -0.012)
    a.tube(p, q, 0.0048, 0xE0A92E, 'paint', sides=sides)
    a.tube(q, people.add(q, people.unit(people.sub(q, p)), 0.016), 0.0048, 0xE6CFA4, 'matte', sides=sides, top=0.0, cap=False)
    a.tube(people.add(p, people.unit(people.sub(p, q)), 0.010), p, 0.0052, 0xC9736B, 'matte', sides=sides)


def win_head(a, lod):
    joint(a, 'head')
    rings = [(0, 1.492, 0.022, 0.040, 0.046), (0, 1.525, 0.012, 0.066, 0.076), (0, 1.58, 0.002, 0.079, 0.091), (0, 1.645, -0.004, 0.080, 0.096),
             (0, 1.705, -0.008, 0.068, 0.084), (0, 1.742, -0.008, 0.034, 0.044)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)
    people.stack(a, [(0, 1.580, -0.034, 0.080, 0.084), (0, 1.672, -0.020, 0.094, 0.104)], (8, 6)[lod], 'hair', bottom=True)
    meringue(a, (18, 8)[lod], (9, 5)[lod], (6, 0)[lod])
    if lod:
        a.box((0, 1.554, 0.080), (0.042, 0.012, 0.012), 0xC1223C)
        return
    people.face(a, True, True)
    if SECOND_PASS:
        pencil(a, 5)
    for s in (-1, 1):
        a.box((s*0.089, 1.578, -0.002), (0.006, 0.026, 0.020), BRASS, 'metal')
        a.box((s*0.027, 1.6395, 0.0835), (0.030, 0.008, 0.010), 0x5FA3A0)                        # the good eye shadow


# ----------------------------------------------------------------------------
# Mr Keast
# ----------------------------------------------------------------------------
WHITES = ([(0, 0.850, 0.000, 0.206, 0.158), (0, 0.950, 0.002, 0.197, 0.150), (0, 1.060, 0.008, 0.196, 0.154), (0, 1.200, 0.012, 0.209, 0.157),
           (0, 1.330, 0.004, 0.222, 0.143), (0, 1.395, -0.002, 0.209, 0.119), (0, 1.432, -0.007, 0.148, 0.095), (0, 1.460, -0.009, 0.092, 0.080)], 16)
APRON = ([(0, 0.470, -0.006, 0.238, 0.202), (0, 0.600, -0.002, 0.229, 0.189), (0, 0.760, 0.000, 0.217, 0.175), (0, 0.940, 0.000, 0.200, 0.155)], 16)


def keast_coat(a, lod):
    joint(a, 'torso')
    rings, n = WHITES
    people.stack(a, rings if lod == 0 else [rings[i] for i in (0, 2, 4, 7)], (16, 8)[lod], SNOW, top=True, bottom=True)
    people.stack(a, [(0, 1.380, -0.008, 0.056, 0.058), (0, 1.530, 0.000, 0.047, 0.050)], 6 if lod == 0 else 4, 'skin')
    sash = [(1.445, 22), (1.400, 40), (1.330, 56), (1.240, 70), (1.140, 88), (1.060, 108), (1.010, 128)]
    behind = [(1.445, 22), (1.420, -12), (1.360, -38), (1.260, -64), (1.150, -92), (1.060, -122), (1.010, -146)]
    for path in (sash, behind) if lod == 0 else (sash[::2], behind[::2]):                      # lemon sash, front and back
        line = []
        for y, d in path:
            p, _, _, out = people.frame(WHITES, y, d, 0.016)
            line.append((p, out))
        people.ribbon(a, line, 0.058, 0.020, LEMON)
    people.hoop(a, (rings, 16) if lod == 0 else (rings, 8), 0.985, 1.040, 0.012, LEMON, 'paint')
    if lod:
        people.pad(a, WHITES, [1.240, 1.405], 81, 99, 1, 0.006, CHECK2)
        return
    people.slab(a, people.frame(WHITES, 1.012, 97, 0.012), 0.050, 0.060, 0.008, BRASS, 'metal', 0.006)         # belt buckle
    # a checked shirt and a plain knitted tie in the V
    ys, ds = (1.225, 1.270, 1.315, 1.360, 1.405), (72, 78, 84, 90, 96, 102, 108)
    for i, (y0, y1) in enumerate(zip(ys, ys[1:])):
        for k, (d0, d1) in enumerate(zip(ds, ds[1:])):
            q = [people.frame(WHITES, y, d, 0.005)[0] for y, d in ((y0, d1), (y0, d0), (y1, d0), (y1, d1))]
            a.mesh(q, [(0, 1, 2), (0, 2, 3)], (CHECK, CHECK2, CHECK3)[(i % 2) + (k % 2)])
    people.pad(a, WHITES, [1.215, 1.300, 1.408], 87.6, 92.4, 1, 0.012, KNIT)
    people.slab(a, people.frame(WHITES, 1.412, 90, 0.012), 0.030, 0.026, 0.010, KNIT, 'matte', 0.005)
    for s in (1, -1):
        rows, lean = [1.150, 1.240, 1.330, 1.400, 1.436], (1.0, 7.0, 13.0, 19.0, 34.0)
        inner = [people.frame(WHITES, y, 90 - s*k, 0.013)[0] for y, k in zip(rows, lean)]
        outer = [people.frame(WHITES, y, 90 - s*(k + w), 0.009)[0] for y, k, w in zip(rows, lean, (6, 14, 21, 20, 16))]
        root = [people.frame(WHITES, y, 90 - s*(k + w + 1), -0.002)[0] for y, k, w in zip(rows, lean, (6, 14, 21, 20, 16))]
        lines = [root, outer, inner]
        people.loft(a, [[line[i] for line in (lines if s > 0 else lines[::-1])] for i in range(5)], SNOW2, wrap=False)
        a.mesh([(s*0.010, 1.446, 0.078), (s*0.074, 1.476, 0.022), (s*0.068, 1.430, 0.086), (s*0.036, 1.386, 0.128)], [(0, 3, 2), (0, 2, 1)] if s > 0 else [(0, 2, 3), (0, 1, 2)], CHECK)
        people.pad(a, WHITES, [0.880, 0.965], way(s, 38), way(s, 66), 2, 0.010, SNOW2)
    people.stack(a, [(0, 1.440, -0.008, 0.078, 0.074), (0, 1.490, -0.006, 0.064, 0.062)], 10, CHECK)
    people.pad(a, WHITES, [0.858, 0.978, 1.048, 1.150], 86, 94, 1, 0.009, SNOW2)
    for y in (0.905, 1.100):
        people.slab(a, people.frame(WHITES, y, 90, 0.009), 0.022, 0.022, 0.006, 0xCFC9B8, 'paint', 0.005)
    people.pad(a, WHITES, [1.215, 1.300], 118, 142, 2, 0.008, SNOW2)                            # breast pocket with two pens
    for d, key in ((126, 0xB8322C), (133, 0x2C4F86)):
        people.slab(a, people.frame(WHITES, 1.312, d, 0.008), 0.009, 0.040, 0.008, key, 'paint', 0.002)
    people.slab(a, people.frame(WHITES, 1.335, 52, 0.008), 0.034, 0.034, 0.005, BRASS, 'metal', 0.010)         # his badge, blank now
    for (y0, d0), (y1, d1) in (((1.080, 20), (1.150, 38)), ((1.130, -20), (1.075, -42)), ((1.320, -28), (1.250, -48))):
        people.crease(a, WHITES, (y0, d0), (y1, d1), 0.030, 0.008, SNOW)
        people.crease(a, WHITES, (y0, 180 - d0), (y1, 180 - d1), 0.030, 0.008, SNOW)


def flat_cap(a, n):
    """Tweed cap pulled down in front over its own peak."""
    rings = ((1.660, 0.0890, 0.1020, 0.000, -0.008), (1.678, 0.1050, 0.1190, 0.010, -0.004), (1.704, 0.1110, 0.1310, 0.014, 0.000), (1.746, 0.0940, 0.1100, 0.016, -0.004),
             (1.768, 0.0520, 0.0600, 0.008, -0.010))
    loops = []
    for y, rx, rz, dip, z in rings:
        loops.append([(rx*cos(tau*(k + 0.5)/n), y - dip*sin(tau*(k + 0.5)/n), z + rz*sin(tau*(k + 0.5)/n)) for k in range(n)])
    verts, faces = [p for loop in loops for p in loop] + [(0, 1.773, -0.012)], {}
    for i in range(4):
        for k in range(n):
            j = (k + 1) % n
            tone = TWEED3 if i == 0 else (TWEED, TWEED2)[(k*8//n) % 2]
            faces.setdefault(tone, []).extend(people.ridge(verts, (i*n + j, i*n + k, (i + 1)*n + k, (i + 1)*n + j)))
    for k in range(n):
        faces.setdefault((TWEED, TWEED2)[(k*8//n) % 2], []).append((len(verts) - 1, 4*n + (k + 1) % n, 4*n + k))
    for tone, fs in faces.items():
        a.mesh(verts, fs, tone)
    m = 8 if n > 10 else 4                                                                      # the peak
    inner = [(0.086*cos(t), 1.668, -0.008 + 0.098*sin(t)) for t in (radians(28 + 124*i/m) for i in range(m + 1))]
    outer = [(0.096*cos(t), 1.650 + 0.006*abs(cos(t)), 0.010 + 0.136*sin(t)) for t in (radians(22 + 136*i/m) for i in range(m + 1))]
    down = lambda line: [(x, y - 0.009, z) for x, y, z in line]
    people.loft(a, [inner, outer][::-1], TWEED2, wrap=False)
    people.loft(a, [down(inner), down(outer), outer], TWEED3, wrap=False)


def keast_head(a, lod):
    joint(a, 'head')
    rings = [(0, 1.492, 0.022, 0.040, 0.046), (0, 1.525, 0.012, 0.064, 0.076), (0, 1.58, 0.002, 0.076, 0.091), (0, 1.645, -0.004, 0.079, 0.096),
             (0, 1.705, -0.008, 0.068, 0.084)]
    people.stack(a, rings if lod == 0 else [rings[0], rings[2], rings[4]], (8, 6)[lod], 'skin', top=True, bottom=True)
    people.stack(a, people.NAPE, (8, 6)[lod], 'hair', top=True, bottom=True)
    flat_cap(a, (12, 8)[lod])
    if lod:
        a.mesh([(0, 1.642, 0.083), (0, 1.590, 0.128), (-0.019, 1.584, 0.083), (0.019, 1.584, 0.083)], [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
        return
    people.face(a, True, True)
    a.mesh([(0, 1.646, 0.084), (0, 1.592, 0.131), (-0.020, 1.582, 0.084), (0.020, 1.582, 0.084), (0, 1.578, 0.112)],
           [(0, 1, 3), (0, 2, 1), (1, 2, 4), (1, 4, 3), (4, 2, 3)], 'skin')                       # a proper nose
    for s in (-1, 1):
        a.beam((s*0.012, 1.6555, 0.0885), (s*0.044, 1.6500, 0.0840), 0.011, 0x9BA0A1, 'matte', depth=0.012)


def keast(a, lod):
    a.asset('keast', lod)
    people.stack(a, [(0, 0.790, 0, 0.152, 0.112), (0, 0.900, 0, 0.166, 0.120), (0, 0.990, 0, 0.158, 0.114)][::1 if lod == 0 else 2], (8, 6)[lod], TWILL2, bottom=True)
    keast_coat(a, lod)
    keast_head(a, lod)
    for s in (-1, 1):
        joint(a, 'thigh', s)
        people.stack(a, [(s*KNEE, 0.470, 0.012, 0.063, 0.067), (s*HIP, 0.700, 0.006, 0.078, 0.084), (s*HIP*1.03, 0.910, 0, 0.090, 0.095)][::1 if lod == 0 else 2], (8, 4)[lod], TWILL, fat=(1.0, 1.25)[lod])
        ds = spread(-97, 97, (10, 6)[lod])
        rows = half(APRON, s, ([0.470, 0.600, 0.760, 0.935], [0.470, 0.935])[lod], ds, 0.0, 0.006)
        people.loft(a, half(APRON, s, [0.530, 0.470], ds, -0.010, 0.006) + rows[:1], SNOW2, wrap=False)
        people.loft(a, rows, SNOW, wrap=False)
        joint(a, 'shin', s)
        shin = [(s*ANKLE, 0.104, -0.004, 0.050, 0.060), (s*ANKLE, 0.135, -0.004, 0.050, 0.060), (s*ANKLE, 0.330, -0.006, 0.055, 0.061), (s*KNEE, 0.520, 0.012, 0.062, 0.066)]
        people.stack(a, shin if lod == 0 else shin[::3], (8, 4)[lod], TWILL, fat=(1.0, 1.25)[lod])
        if lod == 0:                                                                          # pressed this morning, turn-ups and all
            people.loft(a, [[(s*ANKLE + 0.0085, y, z - 0.004), (s*ANKLE, y, z + 0.006), (s*ANKLE - 0.0085, y, z - 0.004)] for y, z in ((0.150, 0.054), (0.330, 0.053), (0.500, 0.072))], TWILL2, wrap=False)
            people.stack(a, [(s*ANKLE, 0.102, -0.004, 0.054, 0.064), (s*ANKLE, 0.140, -0.004, 0.054, 0.064)], 8, TWILL2, bottom=True)
        joint(a, 'shoe', s)
        people.shoe(a, s*ANKLE, lod, BROGUE, BROGUE2, collar=0.128, st=0.034)
        if lod == 0:
            a.box((s*ANKLE, 0.082, 0.142), (0.094, 0.012, 0.012), BROGUE2)
            for y, z in ((0.1185, 0.060), (0.1090, 0.082), (0.0995, 0.104)):
                a.beam((s*ANKLE - 0.024, y, z), (s*ANKLE + 0.024, y, z), 0.008, BROGUE2, 'matte', depth=0.010)
        upper, lower = sleeve(s, 0.12, 0.856)
        joint(a, 'arm', s)
        people.cloth(a, upper[0] if lod == 0 else upper[0][::2] + upper[0][-1:], (8, 5)[lod], SNOW, top=True)
        if lod == 0:
            for p, q in (((1.325, 95), (1.270, 50)), ((1.330, -95), (1.268, -48)), ((1.210, 60), (1.165, 105))):
                people.crease(a, upper, (p[0], way(s, p[1])), (q[0], way(s, q[1])), 0.024, 0.007, SNOW)
        joint(a, 'forearm', s)
        people.cloth(a, lower[0] if lod == 0 else lower[0][::3], (8, 5)[lod], SNOW)
        if lod == 0:
            people.hoop(a, lower, 0.905, 0.960, 0.005, LEMON, 'paint')
            people.stack(a, [(s*WRIST, 0.846, 0.030, 0.037, 0.041), (s*WRIST, 0.880, 0.029, 0.037, 0.041)], 8, CHECK, bottom=True)
        hand(a, s, lod)


# ----------------------------------------------------------------------------
# portraits
# ----------------------------------------------------------------------------
def bare_face(a, name, P):
    a.asset(name, 0)
    a.part('head', portraits.PIVOT)
    lv = portraits.levels(P)
    portraits.skull(a, lv, P)
    return lv, portraits.features(a, lv, P)


def patch(a, O, pts, proud, key):
    portraits.out(a, [O(x, y, proud) for x, y in pts], (0.0, 1.62, 0.0), key)


def swell(a, O, pts, h, key, key2=None):
    """Soft raised facet: an outline on the skin rising to a point h above its middle."""
    m = O(sum(x for x, y in pts)/len(pts), sum(y for x, y in pts)/len(pts), h)
    for i, (p, q) in enumerate(zip(pts, pts[1:] + pts[:1])):
        portraits.out(a, [m, O(*p, 0.0006), O(*q, 0.0006)], (0.0, 1.62, 0.0), key2 if key2 and i % 2 else key)


def bulb(a, c, r, n, key, shade=None):
    """Rounded lump of a nose or an ear lobe, underside in shade."""
    rings = [[(c[0] + r[0]*k*cos(tau*i/n), c[1] + r[1]*h, c[2] + r[2]*k*sin(tau*i/n)) for i in range(n)] for h, k in ((-0.55, 0.80), (0.10, 1.0), (0.65, 0.74))]
    for i in range(n):
        j = (i + 1) % n
        portraits.out(a, [(c[0], c[1] - r[1], c[2]), rings[0][i], rings[0][j]], c, shade or key)
        portraits.out(a, [rings[0][i], rings[0][j], rings[1][j], rings[1][i]], c, key)
        portraits.out(a, [rings[1][i], rings[1][j], rings[2][j], rings[2][i]], c, key)
        portraits.out(a, [rings[2][i], rings[2][j], (c[0], c[1] + r[1], c[2])], c, key)


def crows_feet(a, O, x0, x1, rows):
    for s in (-1, 1):
        for y0, y1 in rows:
            portraits.out(a, [O(s*x0, y0 - 0.0006, 0.0018), O(s*x1, y1 - 0.0004, 0.0018), O(s*x1, y1 + 0.0004, 0.0018), O(s*x0, y0 + 0.0006, 0.0018)], (0, 1.62, 0), *portraits.WALL)


def portraitwin(a):
    P = dict(wide=1.01, cheek=0.004, jaw=0.001, chin=0.003, taper=0.9, soft=0.003, lines=True, smile=(0.0022, 0.0080), lipw=0.0265, full=0.0094, iris=0x5B938A,
             brows=(0.0020, 0.0066), browy=1.6535, browtilt=0.0040, browth=0.0036, browkey=(0x5A2C22, 'matte'), nose=(0.041, 0.0125, 0.026), eyeopen=0.94, eyelift=0.0026,
             gaze=0.0010)
    lv, O = bare_face(a, 'portraitwin', P)
    portraits.nape(a, lv, 1.574, 1.700, 96.0)
    if not SECOND_PASS:
        meringue(a, 24, 16, 8)
        for i, (x, y, z, r) in enumerate(((0.052, 1.716, 0.078, 0.022), (0.018, 1.726, 0.096, 0.024), (-0.020, 1.724, 0.096, 0.026), (-0.056, 1.714, 0.076, 0.023),
                                          (0.083, 1.690, 0.040, 0.022), (-0.086, 1.688, 0.038, 0.024), (0.092, 1.660, 0.004, 0.018), (-0.094, 1.658, 0.002, 0.019))):
            portraits.coil(a, (x, y, z), r, 6, i, portraits.TRIM if i % 3 == 1 else portraits.HAIR)
        for s in (-1, 1):
            patch(a, O, [(s*0.017, 1.6285), (s*0.030, 1.6320), (s*0.046, 1.6265), (s*0.044, 1.6385), (s*0.030, 1.6430), (s*0.018, 1.6370)], 0.0016, 0x5FA3A0)      # sea-green shadow
            patch(a, O, [(s*0.044, 1.590), (s*0.060, 1.596), (s*0.062, 1.606), (s*0.048, 1.604), (s*0.040, 1.597)], 0.0016, 0xDC8F80)                            # and rouge
            a.tube((s*0.092, 1.578, -0.016), (s*0.098, 1.578, -0.016), 0.0135, BRASS, 'metal', sides=10)
        crows_feet(a, O, 0.0500, 0.0590, ((1.6240, 1.6290), (1.6195, 1.6190), (1.6150, 1.6095)))  # sixty-eight years of laughing at people
        patch(a, O, [(0.0335, 1.5815), (0.0355, 1.5800), (0.0355, 1.5830)], 0.0022, 0x4A2A28)     # beauty spot
        portraits.eyes(a, O, P)
        return
    meringue(a, 30, 18, 10)
    curls = ((0.052, 1.716, 0.078, 0.022), (0.018, 1.727, 0.094, 0.023), (-0.020, 1.725, 0.094, 0.025), (-0.056, 1.714, 0.076, 0.023), (0.082, 1.692, 0.042, 0.022),
             (-0.085, 1.690, 0.040, 0.024), (0.093, 1.664, 0.006, 0.018), (-0.095, 1.662, 0.004, 0.019), (0.090, 1.640, -0.030, 0.017), (-0.091, 1.638, -0.032, 0.018))
    for i, (x, y, z, r) in enumerate(curls):
        portraits.coil(a, (x, y, z), r, 6, i, portraits.TRIM if i % 3 == 1 else portraits.HAIR)
    pencil(a, 6)
    for s in (-1, 1):
        patch(a, O, [(s*0.017, 1.6285), (s*0.030, 1.6320), (s*0.046, 1.6265), (s*0.045, 1.6375), (s*0.031, 1.6425), (s*0.018, 1.6365)], 0.0016, 0x5FA3A0)      # sea-green shadow
        patch(a, O, [(s*0.017, 1.6362), (s*0.031, 1.6415), (s*0.045, 1.6365), (s*0.045, 1.6375), (s*0.031, 1.6428), (s*0.017, 1.6374)], 0.0026, 0x3E7C7B)      # the fold above it
        swell(a, O, [(s*0.036, 1.590), (s*0.052, 1.588), (s*0.063, 1.598), (s*0.058, 1.608), (s*0.041, 1.606)], 0.0062, 0xDE9A88, 0xE2A592)                    # cheeks up, and rouged
        patch(a, O, [(s*0.020, 1.6115), (s*0.031, 1.6085), (s*0.043, 1.6115), (s*0.042, 1.6100), (s*0.031, 1.6070), (s*0.021, 1.6100)], 0.0018, 'wall')
        a.tube((s*0.093, 1.580, -0.016), (s*0.099, 1.580, -0.016), 0.0140, BRASS, 'metal', sides=10)
        a.tube((s*0.099, 1.580, -0.016), (s*0.102, 1.580, -0.016), 0.0085, 0xF0E2C0, 'paint', sides=8, top=0.004)
    crows_feet(a, O, 0.0500, 0.0600, ((1.6240, 1.6300), (1.6195, 1.6195), (1.6150, 1.6090)))      # sixty-eight years of laughing at people
    patch(a, O, [(-0.007, 1.5605), (0.006, 1.5608), (0.004, 1.5588), (-0.005, 1.5586)], 0.0030, 0xE4586C)        # shine on the lipstick
    patch(a, O, [(0.0335, 1.5815), (0.0355, 1.5800), (0.0355, 1.5830)], 0.0022, 0x4A2A28)        # and a beauty spot, pencilled
    portraits.eyes(a, O, P)


def portraitkeast(a):
    P = dict(wide=0.985, cheek=-0.001, jaw=0.001, chin=0.004, taper=0.8, hollow=True, lines=True, smile=(0.0030, 0.0026), lipw=0.0245, full=0.0058, iris=0x5D86A3,
             brows=(0.0010, 0.0042), browy=1.6440, browtilt=-0.0034, browth=0.0088, browkey=(0x9BA0A1, 'matte'), nose=(0.050, 0.0165, 0.033), eyeopen=0.90, eyelift=-0.0014)
    lv, O = bare_face(a, 'portraitkeast', P)
    portraits.nape(a, lv, 1.572, 1.682, 98.0)
    if not SECOND_PASS:
        flat_cap(a, 16)
        portraits.eyes(a, O, P)
        return
    flat_cap(a, 24)
    a.tube((0, 1.769, -0.012), (0, 1.778, -0.012), 0.0085, TWEED3, 'matte', sides=8, top=0.006)
    tip = O(0.0, 1.592, 0.0)[2]
    bulb(a, (0.0, 1.5935, tip + 0.0225), (0.0142, 0.0112, 0.0125), 8, 'skin', 'wall')            # the kindly nose, all of it
    for s in (-1, 1):
        bulb(a, (s*0.0125, 1.5890, tip + 0.0085), (0.0078, 0.0068, 0.0105), 6, 'skin', 'wall')
        for i in range(6):                                                                       # eyebrows that stand up and ask
            x, up = 0.010 + 0.0074*i, (0.0050, 0.0044, 0.0030, 0.0016, 0.0002, -0.0020)[i] + (0.0032 if s > 0 else 0.0)
            ra, rb = O(s*(x - 0.0046), 1.6450 + up, 0.0020), O(s*(x + 0.0050), 1.6440 + up, 0.0020)
            portraits.leaf(a, ra, rb, O(s*(x + 0.0052), 1.6545 + up, 0.0110 - 0.0008*i), O(s*x, 1.6490 + up, 0.0078), (0xB4B8B8 if i % 2 else 0x8E9495, 'matte'))
        side_ = [portraits.grown(portraits.between(lv, y), 0.005) for y in (1.594, 1.622, 1.668)]
        portraits.loft(a, side_, lambda i, p: 60.0 < p*s*180/pi < 95.0, lambda i, j: portraits.TRIM if i else portraits.HAIR, thick=0.006)          # sideburns, trimmed level
        ex = portraits.between(lv, 1.62)[1]
        bulb(a, (s*(ex + 0.0085), 1.5880, -0.0165), (0.0052, 0.0085, 0.0075), 6, 'skin')          # long lobes
        patch(a, O, [(s*0.019, 1.6110), (s*0.031, 1.6070), (s*0.044, 1.6110), (s*0.042, 1.6080), (s*0.031, 1.6035), (s*0.021, 1.6080)], 0.0018, 'wall')        # tired, kind eyes
        swell(a, O, [(s*0.040, 1.590), (s*0.054, 1.590), (s*0.062, 1.600), (s*0.055, 1.607), (s*0.042, 1.603)], 0.0046, 0xCF9079, 0xD3977F)                    # windburn
        patch(a, O, [(s*0.040, 1.5760), (s*0.0445, 1.5640), (s*0.0430, 1.5520), (s*0.0415, 1.5640)], 0.0018, 'wall')
    crows_feet(a, O, 0.0505, 0.0620, ((1.6245, 1.6310), (1.6190, 1.6190), (1.6140, 1.6070)))
    patch(a, O, [(-0.0010, 1.5470), (0.0010, 1.5470), (0.0014, 1.5400), (-0.0014, 1.5400)], 0.0018, 'wall')      # chin, set for the traffic
    portraits.eyes(a, O, P)


# ----------------------------------------------------------------------------
# his sign
# ----------------------------------------------------------------------------
def disc(a, y, z, r, n, colour, material, back=False):
    pts = [(r*cos(tau*k/n), y + r*sin(tau*k/n), z) for k in range(n)]
    a.mesh(pts, [tuple(range(n)) if not back else tuple(range(n))[::-1]], colour, material)


def crossingstick(a, lod):
    a.asset('crossingstick', lod)
    y, n, pz = 1.728, (28, 12)[lod], -0.0215
    red, yellow, yellow2, chrome, tin, white, black = 0xB5382E, 0xE3BE3C, 0xD6B24A, 0xB9C2C3, 0x8F9997, 0xE6E0CF, 0x23272B

    def band(r0, z0, r1, z1, colour, material='paint', skip=()):
        v = [(r*cos(tau*k/n), y + r*sin(tau*k/n), z) for r, z in ((r0, z0), (r1, z1)) for k in range(n)]
        a.mesh(v, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n) if k not in skip], colour, material)
    disc(a, y, 0.0125, 0.184, n, yellow, 'paint')
    band(0.218, 0.0125, 0.184, 0.0125, red)
    if lod:
        band(0.232, -0.0060, 0.218, 0.0125, chrome, 'metal')
        disc(a, y, -0.0060, 0.232, n, tin, 'metal', True)
        for y0, y1, key in ((0.0, 0.560, white), (0.560, 1.080, black), (1.080, 1.900, white)):
            a.tube((0, y0, pz), (0, y1, pz), 0.0155, key, 'paint', sides=4, cap=False)
        return
    # a rolled chrome bead, the plating gone in three places where it gets put down
    worn = (4, 5, 13, 21, 22)
    rolls = ((0.2160, 0.0125), (0.2190, 0.0172), (0.2262, 0.0176), (0.2320, 0.0112), (0.2320, -0.0030), (0.2240, -0.0086), (0.2100, -0.0060))
    for (r1, z1), (r0, z0) in zip(rolls, rolls[1:]):
        band(r0, z0, r1, z1, chrome, 'metal', worn)
        band(r0, z0, r1, z1, 0x8C7B5C, 'matte', [k for k in range(n) if k not in worn])
    disc(a, y, -0.0060, 0.210, n, tin, 'metal', True)
    for r0, z0, r1, z1 in ((0.158, -0.0060, 0.150, -0.0100), (0.150, -0.0100, 0.142, -0.0060)):    # pressed stiffening ring on the back
        v = [(r*cos(tau*k/n), y + r*sin(tau*k/n), z) for r, z in ((r0, z0), (r1, z1)) for k in range(n)]
        a.mesh(v, [(k, n + k, n + (k + 1) % n, (k + 1) % n) for k in range(n)], tin, 'metal')
    # pole: rubber foot, bands of black and white, bare ash where the sign bolts on, string whipping at hand height
    a.tube((0, 0.0, pz), (0, 0.052, pz), 0.0195, black, 'rubber', sides=10, top=0.0175)
    for i, (y0, y1) in enumerate(zip((0.050, 0.300, 0.560, 0.820, 1.080, 1.340), (0.300, 0.560, 0.820, 1.080, 1.340, 1.470))):
        a.tube((0, y0, pz), (0, y1, pz), 0.0145, (white, black)[i % 2], 'paint', sides=10, cap=False)
    a.tube((0, 1.470, pz), (0, 1.905, pz), 0.0140, 0x94714A, 'matte', sides=10)
    for i in range(5):
        a.tube((0, 1.125 + 0.026*i, pz), (0, 1.149 + 0.026*i, pz), 0.0172, 0xB59A6A if i % 2 else 0xA38757, 'matte', sides=8, cap=i in (0, 4))
    for yc in (1.600, 1.840):                                                                   # two saddle clamps with their wing nuts
        a.box((0, yc, pz - 0.0145), (0.046, 0.026, 0.006), IRONWARE, 'metal')
        for s in (-1, 1):
            a.box((s*0.024, yc, -0.0170), (0.006, 0.026, 0.024), IRONWARE, 'metal')
            a.box((s*0.040, yc, -0.0080), (0.032, 0.026, 0.005), IRONWARE, 'metal')
            a.tube((s*0.042, yc, -0.0100), (s*0.042, yc, -0.0190), 0.0068, BRASS, 'metal', sides=6)
    a.box((0.0, 1.700, -0.0085), (0.115, 0.050, 0.004), 0xD9CFB4)                              # his name went here, behind the pole
    for x, yp, w, h in ((0.120, 1.655, 0.030, 0.006), (-0.095, 1.790, 0.022, 0.005), (-0.140, 1.700, 0.012, 0.012)):          # chips on the face
        a.mesh([(x - w/2, yp, 0.0137), (x + 0.3*w, yp - h/2, 0.0137), (x + w/2, yp + h/3, 0.0137), (x - 0.2*w, yp + h/2, 0.0137)], [(0, 1, 2, 3)], yellow2)


def create(a):
    win, him = Fixed(a, WIN), Fixed(a, KEAST)
    for lod in (0, 1):
        wincopper(win, lod)
        wincardy(win, lod)
        keast(him, lod)
        crossingstick(a, lod)
    portraitwin(win)
    portraitkeast(him)
