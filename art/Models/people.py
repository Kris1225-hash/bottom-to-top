"""Bottom to Top · group 4 · the courier and four pedestrians.

Game axes: +X is the figure's right-hand side of the screen (left is -X), +Y up, +Z forward.
Feet on y=0, about 1.75 m tall in a relaxed stand. Rigid segments overlap at
the joints: each lower segment starts as a slightly larger cuff over the one above.

Rest rig (asset coordinates), shared by every model and detail level:
  body      (0, 0, 0)          hips
  torso     (0, 0.91, 0)       jacket, neck, bags
  head      (0, 1.50, -0.005)
  thighL/R  hip, shinL/R knee, shoeL/R ankle, armL/R shoulder, forearmL/R elbow (with hand)
"""
from math import cos, sin, tau

INK, DARK, STEEL, ZINC, SILVER = 0x101D28, 0x1D232B, 0x344754, 0x7F9092, 0xB7C8CD
CREAM, WHITE = 0xE4D7B6, 0xF4EFE2
NAVY, TEAL, EMBER, OCHRE = 0x1B2F4A, 0x398D8A, 0xE4472B, 0x9A6A14
OXIDE, CLAY, PEAT, BROWN, LIP = 0x984F3A, 0xBC6446, 0x654C44, 0x3A2A22, 0x9C5548
LUMI = 0xFECB4E


# ----------------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------------
def send(a, verts, groups):
    for (col, mat), faces in groups.items():
        used = sorted({i for f in faces for i in f})
        m = {i: n for n, i in enumerate(used)}
        a.mesh([verts[i] for i in used], [tuple(m[i] for i in f) for f in faces], col, mat)


def stack(a, levels, n, col, mat='matte', top=False, bottom=False, fat=1.0):
    """Faceted form from elliptical profile loops. levels are (x, y, z, rx, rz), bottom to top."""
    verts, groups = [], {}
    for x, y, z, rx, rz in levels:
        for k in range(n):
            th = tau * (k + 0.5) / n
            verts.append((x + fat*rx*cos(th), y, z + fat*rz*sin(th)))
    key = (col, mat)
    for l in range(len(levels) - 1):
        for i in range(n):
            j = (i + 1) % n
            groups.setdefault(key, []).append((l*n + j, l*n + i, (l+1)*n + i, (l+1)*n + j))
    if top:
        c, base = len(verts), (len(levels) - 1) * n
        verts.append(levels[-1][:3])
        for i in range(n):
            groups.setdefault(key, []).append((c, base + (i + 1) % n, base + i))
    if bottom:
        c = len(verts)
        verts.append(levels[0][:3])
        for i in range(n):
            groups.setdefault(key, []).append((c, i, (i + 1) % n))
    send(a, verts, groups)


def pair(a, c, size, col, mat='matte', bevel=0.0):
    for s in (-1, 1):
        a.box((s * c[0], c[1], c[2]), size, col, mat, bevel)


def shoe(a, cx, lod, upper, sole, collar=0.155, st=0.04):
    """Shoe with a separate sole, heel counter, sloping instep and toe box. cx is the ankle x."""
    if lod == 1:
        a.box((cx, 0.07, 0.045), (0.10, 0.14, 0.27), upper)
        return
    # sole narrows to the heel, widens at the ball and springs up at the toe
    sv = [(cx - 0.043, 0, -0.106), (cx + 0.043, 0, -0.106), (cx - 0.047, st, -0.106), (cx + 0.047, st, -0.106),
          (cx - 0.056, 0.012, 0.186), (cx + 0.056, 0.012, 0.186), (cx - 0.056, st, 0.186), (cx + 0.056, st, 0.186)]
    a.mesh(sv, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 4, 6, 2), (1, 3, 7, 5), (2, 6, 7, 3), (0, 1, 5, 4)], sole)
    w, u = 0.049, 0.043
    v = [(cx - w, st, -0.09), (cx + w, st, -0.09), (cx + w, st, 0.178), (cx - w, st, 0.178),
         (cx - u, collar, -0.08), (cx + u, collar, -0.08), (cx + u, collar - 0.008, 0.035), (cx - u, collar - 0.008, 0.035),
         (cx - 0.044, st + 0.05, 0.168), (cx + 0.044, st + 0.05, 0.168)]
    faces = [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 9), (0, 3, 7, 4), (3, 8, 7), (4, 7, 6, 5), (7, 8, 9, 6), (8, 3, 2, 9)]
    a.mesh(v, faces, upper)


def face(a, kind=False, ears=True):
    """Nose wedge, eyes, brows, lips, ears and cheekbones on the head's front facets."""
    v = [(0, 1.642, 0.083), (0, 1.598, 0.118), (-0.017, 1.590, 0.083), (0.017, 1.590, 0.083)]
    a.mesh(v, [(0, 1, 3), (0, 2, 1), (1, 2, 3)], 'skin')
    if kind:                                                    # the courier gets whites and warm, open eyes
        pair(a, (0.027, 1.628, 0.0805), (0.026, 0.013, 0.012), WHITE)
        pair(a, (0.027, 1.628, 0.084), (0.012, 0.012, 0.010), BROWN)
        a.box((0, 1.553, 0.079), (0.044, 0.011, 0.012), LIP)
        pair(a, (0.026, 1.558, 0.079), (0.010, 0.008, 0.012), LIP)   # upturned corners
    else:
        pair(a, (0.027, 1.628, 0.083), (0.020, 0.010, 0.012), INK)
        a.box((0, 1.553, 0.079), (0.038, 0.011, 0.012), LIP)
    pair(a, (0.027, 1.652, 0.084), (0.030, 0.007, 0.012), 'hair')
    if ears:
        pair(a, (0.079, 1.612, -0.004), (0.016, 0.048, 0.030), 'skin')
    if kind:
        pair(a, (0.052, 1.600, 0.062), (0.030, 0.020, 0.030), 'skin')                # cheekbones


HAIR = [(0, 1.60, -0.024, 0.084, 0.096), (0, 1.68, -0.022, 0.089, 0.102), (0, 1.735, -0.016, 0.074, 0.088),
        (0, 1.757, -0.012, 0.030, 0.040)]
NAPE = [(0, 1.575, -0.030, 0.078, 0.085), (0, 1.665, -0.020, 0.084, 0.096)]      # hair showing below a hat


def person(a, name, lod, P):
    """Build one figure on the shared rig. P holds proportions, colours and optional detail hooks."""
    a.asset(name, lod)
    hi = lod == 0
    g, sw = P.get('g', 1.0), P.get('sw', 1.0)
    gl, ga = 0.75 + 0.25*g, 0.9 + 0.2*g                         # legs and arms follow the build gently
    nt, nl, fat = (8, 6, 1.0) if hi else (6, 4, 1.25)
    coat, sleeve, tro = P.get('coat', 'coat'), P.get('sleeve', P.get('coat', 'coat')), P.get('trousers', 'trousers')

    # body: hips
    if hi:
        stack(a, [(0, 0.79, 0, 0.150*g, 0.108*g), (0, 0.90, 0, 0.166*g, 0.118*g), (0, 0.99, 0, 0.156*g, 0.112*g)],
              nt, tro, bottom=True)
    else:
        stack(a, [(0, 0.80, 0, 0.150*g, 0.108*g), (0, 0.90, 0, 0.160*g, 0.115*g)], 4, tro, bottom=True, fat=1.25)

    # torso: hem, waist, chest, shoulders, collar base
    a.part('torso', (0, 0.91, 0))
    hem, belly = P.get('hem', 0.88), P.get('belly', 0.0)
    fl = P.get('flare', 1.0)                                    # hems stay at 0.855 or above to clear the leg swing
    lv = [(0, hem, 0, 0.178*g*fl, 0.128*g*fl)]
    lv += [(0, 1.02, 0.004 + belly/2, 0.168*g, 0.120*g + belly), (0, 1.20, 0.012, 0.190*max(g, 1.0), 0.132*g),
           (0, 1.33, 0.004, 0.205*sw, 0.126*g), (0, 1.415, -0.004, 0.190*sw, 0.104*g), (0, 1.46, -0.008, 0.075, 0.070)]
    if hi:
        stack(a, lv, nt, coat, top=True, bottom=True)
        # the neck runs well down inside the collar so the head never reads as detached
        stack(a, [(0, 1.38, -0.008, 0.056, 0.058), (0, 1.53, 0.0, 0.047, 0.050)], 6, 'skin')
    else:
        stack(a, [lv[0], lv[-4], lv[-3], (0, 1.50, -0.006, 0.060, 0.060)], nt, coat, top=True, bottom=True)
    if 'torso' in P:
        P['torso'](a, lod)

    # head
    a.part('head', (0, 1.50, -0.005))
    H = [(0, 1.492, 0.022, 0.040, 0.046), (0, 1.525, 0.012, 0.066, 0.076), (0, 1.58, 0.002, 0.078, 0.091),
         (0, 1.645, -0.004, 0.080, 0.096), (0, 1.705, -0.008, 0.068, 0.084), (0, 1.742, -0.008, 0.034, 0.044)]
    stack(a, H if hi else [H[0], H[2], H[4]], nt, 'skin', top=True, bottom=True)
    hair = P.get('hair', HAIR)
    lean = P.get('lean', False)                                 # pedestrians spend fewer loops than the courier
    if hair:
        stack(a, hair if hi or len(hair) < 3 else [hair[0], hair[1], hair[-1]], nt, 'hair', top=True,
              bottom=hi and not lean)
    if hi:
        face(a, P.get('kind', False), P.get('ears', True))
    if 'head' in P:
        P['head'](a, lod)

    for S, s in (('L', -1), ('R', 1)):
        hx = 0.095 * gl
        a.part('thigh' + S, (s*hx, 0.91, 0))
        stack(a, [(s*hx*0.97, 0.485, 0.012, 0.057*gl, 0.061*gl), (s*hx, 0.70, 0.006, 0.074*gl, 0.080*gl),
                  (s*hx*1.03, 0.91, 0, 0.088*gl, 0.093*gl)][::1 if hi else 2], nl, tro, fat=fat)
        a.part('shin' + S, (s*hx*0.97, 0.50, 0.012))
        stack(a, [(s*hx*0.95, 0.115, 0, 0.041*gl, 0.046*gl), (s*hx*0.95, 0.35, -0.006, 0.056*gl, 0.062*gl),
                  (s*hx*0.97, 0.52, 0.012, 0.063*gl, 0.067*gl)][::1 if hi and not lean else 2], nl, tro, fat=fat)
        a.part('shoe' + S, (s*hx*0.95, 0.13, 0))
        shoe(a, s*hx*0.95, lod, P.get('shoe', DARK), P.get('sole', DARK), P.get('collar', 0.155), P.get('st', 0.04))
        if hi and 'shoe_x' in P:
            P['shoe_x'](a, s*hx*0.95)

        sx = 0.228*sw + 0.02*(g - 1)
        ex = sx + 0.022
        a.part('arm' + S, (s*sx, 1.39, 0))
        arm = [(s*ex, 1.085, 0.004, 0.044*ga, 0.048*ga), (s*(sx + 0.012), 1.25, 0, 0.052*ga, 0.057*ga),
               (s*(sx - 0.023), 1.375, -0.002, 0.060*ga, 0.064*ga), (s*(sx - 0.035), 1.415, -0.004, 0.040, 0.046)]
        # the deltoid tops sit 25 mm inside the coat so no gap opens when the arm swings
        stack(a, [arm[0], arm[2]] if not hi else [arm[0], arm[1], arm[3]] if lean else arm, nl, sleeve, top=True, fat=fat)
        if hi and 'arm' in P:
            P['arm'](a, s, sx)
        a.part('forearm' + S, (s*ex, 1.10, 0.004))
        wx = ex + 0.012
        fore = [(s*wx, 0.865, 0.030, 0.031*ga, 0.035*ga), (s*(ex + 0.008), 0.98, 0.018, 0.041*ga, 0.045*ga),
                (s*ex, 1.11, 0.004, 0.047*ga, 0.051*ga)]
        stack(a, fore[::1 if hi else 2], nl, sleeve, fat=fat)
        hand = P.get('hand', 'skin')
        if hi:
            # cuff band, then a tapering palm and fingers with the thumb forward
            if not lean or 'cuff' in P:
                stack(a, [(s*wx, 0.862, 0.030, 0.035*ga, 0.039*ga), (s*(wx - 0.001), 0.90, 0.027, 0.037*ga, 0.041*ga)],
                      nl, P.get('cuff', sleeve), bottom=True)
            # relaxed hand: full palm, knuckles pushed forward, fingertips curling back in toward the leg
            palm = [(s*(wx - 0.006), 0.705, 0.046, 0.022, 0.025), (s*(wx + 0.002), 0.745, 0.058, 0.027, 0.036),
                    (s*(wx + 0.003), 0.805, 0.046, 0.030, 0.038), (s*wx, 0.868, 0.030, 0.026, 0.030)]
            stack(a, [palm[0], palm[1], palm[3]] if lean else palm, 6, hand, bottom=True)
            # thumb: two joints standing forward and inboard of the palm, clear of the fingers
            a.beam((s*(wx - 0.010), 0.835, 0.066), (s*(wx - 0.022), 0.785, 0.094), 0.026, hand, 'matte', depth=0.024)
            if not lean:
                a.beam((s*(wx - 0.022), 0.787, 0.094), (s*(wx - 0.024), 0.750, 0.098), 0.022, hand, 'matte', depth=0.020)
        else:
            stack(a, [(s*(wx - 0.002), 0.705, 0.050, 0.022, 0.028), (s*wx, 0.866, 0.030, 0.025, 0.030)], 4, hand,
                  bottom=True, fat=1.25)


# ----------------------------------------------------------------------------
# courier: mustard jacket (live 'coat'), navy and teal bag, ember trainers, navy cap
# ----------------------------------------------------------------------------
def courier_torso(a, lod):
    # stand collar with a teal lining edge, flat hood on the upper back, navy rib hem
    stack(a, [(0, 1.435, -0.006, 0.082, 0.078), (0, 1.50, -0.006, 0.074, 0.072)], 8, 'coat')
    stack(a, [(0, 1.495, -0.006, 0.076, 0.074), (0, 1.508, -0.006, 0.070, 0.068)], 8, TEAL, top=False)
    # hood: a soft folded hump swept from the yoke up into the collar, edged with reflective piping
    stack(a, [(0, 1.30, -0.112, 0.085, 0.022), (0, 1.37, -0.118, 0.115, 0.040), (0, 1.435, -0.105, 0.105, 0.050),
              (0, 1.475, -0.085, 0.070, 0.040)], 8, 'coat', top=True)
    for s in (-1, 1):
        a.beam((s*0.085, 1.425, -0.141), (0, 1.305, -0.139), 0.010, WHITE, 'mark')
        a.beam((s*0.105, 1.27, -0.120), (s*0.088, 0.94, -0.124), 0.008, OCHRE)        # back panel seams
        a.box((s*0.06, 0.905, 0.124), (0.016, 0.03, 0.012), TEAL)                    # hem drawcord toggles
    a.box((0, 1.285, -0.121), (0.30, 0.010, 0.012), OCHRE)                          # yoke seam
    stack(a, [(0, 0.872, 0, 0.182, 0.132), (0, 0.915, 0, 0.176, 0.126)], 8, NAVY, bottom=True)
    # front: teal zip, chest pocket, two flap pockets
    a.beam((0, 0.90, 0.122), (0, 1.20, 0.138), 0.012, TEAL)
    a.beam((0, 1.20, 0.138), (0, 1.42, 0.100), 0.012, TEAL)
    a.box((0.085, 1.27, 0.127), (0.07, 0.012, 0.012), OCHRE)
    pair(a, (0.095, 1.00, 0.108), (0.075, 0.03, 0.014), OCHRE)
    a.box((0, 1.05, -0.121), (0.22, 0.02, 0.008), WHITE, 'mark')                    # reflective strip above the bag hem
    # courier bag low on the back: navy body, teal flap, pale buckles, ember tag
    a.box((-0.02, 1.10, -0.165), (0.30, 0.22, 0.09), NAVY, 'matte', 0.02)
    a.box((-0.02, 1.155, -0.214), (0.305, 0.12, 0.012), TEAL)
    for x in (-0.11, 0.07):
        a.box((x, 1.075, -0.214), (0.035, 0.06, 0.012), NAVY)
        a.box((x, 1.10, -0.222), (0.03, 0.022, 0.008), SILVER, 'metal')
    a.box((0.10, 1.03, -0.214), (0.04, 0.05, 0.010), EMBER)
    a.box((-0.02, 1.215, -0.165), (0.10, 0.02, 0.03), TEAL)                         # grab handle
    # cross-body strap: up the back, over the right shoulder, down across the chest, round the left side
    # it lies on the cloth beside the collar, never above it
    for p, q in (((-0.17, 1.18, -0.190), (0.11, 1.44, -0.105)), ((0.11, 1.452, -0.100), (0.11, 1.452, 0.088)),
                 ((0.11, 1.445, 0.088), (-0.01, 1.24, 0.150)), ((-0.01, 1.24, 0.150), (-0.185, 1.04, 0.100)),
                 ((-0.19, 1.04, 0.090), (-0.185, 1.12, -0.130))):
        a.beam(p, q, 0.045, NAVY, 'matte', depth=0.012)
    a.box((0.051, 1.345, 0.123), (0.05, 0.035, 0.012), TEAL)                        # strap slider on the chest


def courier_head(a, lod):
    # navy cap: crown, brim, ember button, teal adjuster at the back
    stack(a, [(0, 1.665, -0.012, 0.086, 0.099), (0, 1.715, -0.012, 0.085, 0.097), (0, 1.752, -0.012, 0.060, 0.070)],
          8, NAVY, top=True)
    # visor: tapered, bowed at the front edge and dipping slightly
    v = [(-0.072, 1.674, 0.070), (-0.055, 1.662, 0.150), (0, 1.658, 0.168), (0.055, 1.662, 0.150), (0.072, 1.674, 0.070)]
    v += [(x, y - 0.012, z) for x, y, z in v]
    a.mesh(v, [(0, 1, 2), (0, 2, 4), (4, 2, 3), (5, 7, 6), (5, 9, 7), (9, 8, 7),
               (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4)], NAVY)
    a.box((0, 1.690, 0.082), (0.10, 0.008, 0.010), TEAL)                            # band above the visor
    for s in (-1, 1):
        a.beam((s*0.045, 1.67, 0.079), (s*0.030, 1.75, 0.045), 0.006, STEEL)         # crown panel seams
    a.box((0, 1.757, -0.012), (0.022, 0.012, 0.022), EMBER)
    a.box((0, 1.674, -0.108), (0.05, 0.016, 0.010), TEAL)


def courier_arm(a, s, sx):
    stack(a, [(s*(sx + 0.002), 1.285, 0, 0.066, 0.071), (s*(sx - 0.006), 1.315, 0, 0.068, 0.073)], 6, TEAL)
    a.beam((s*(sx + 0.072), 1.12, 0.004), (s*(sx + 0.064), 1.27, 0.0), 0.008, WHITE, 'mark')   # reflective sleeve piping


def courier_shoe(a, cx):
    a.box((cx, 0.135, -0.086), (0.05, 0.05, 0.012), NAVY)                           # heel tab
    a.box((cx, 0.118, 0.085), (0.04, 0.012, 0.07), WHITE)                           # laces
    a.box((cx, 0.165, -0.02), (0.092, 0.03, 0.115), WHITE)                          # sock
    a.box((cx, 0.062, 0.168), (0.094, 0.036, 0.034), WHITE)                         # toe bumper
    for z in (-0.108, -0.06, 0.06, 0.12):
        a.box((cx, 0.006, z), (0.104, 0.012, 0.022), DARK)                          # outsole grip bars
    a.box((cx, 0.024, -0.108), (0.07, 0.012, 0.008), EMBER)                         # heel stripe on the white sole


COURIER = dict(kind=True, hair=NAPE, cuff=NAVY, shoe=EMBER, sole=WHITE,
               torso=courier_torso, head=courier_head, arm=courier_arm, shoe_x=courier_shoe)


# ----------------------------------------------------------------------------
# walker0: stocky dock worker · clay wool hat, beard, high-vis band, work gloves, heavy boots
# ----------------------------------------------------------------------------
def dock_torso(a, lod):
    if lod == 0:
        stack(a, [(0, 1.07, 0.013, 0.210, 0.166), (0, 1.12, 0.013, 0.216, 0.168)], 8, LUMI, 'paint')
        a.box((-0.085, 1.29, 0.142), (0.05, 0.08, 0.02), DARK)                      # radio on the chest
        a.tube((-0.10, 1.33, 0.142), (-0.10, 1.40, 0.142), 0.006, DARK, sides=4)


def dock_head(a, lod):
    if lod == 0:
        stack(a, [(0, 1.665, -0.012, 0.087, 0.100), (0, 1.715, -0.012, 0.086, 0.098), (0, 1.757, -0.012, 0.062, 0.072),
                  (0, 1.772, -0.012, 0.020, 0.025)], 8, CLAY, top=True)
        stack(a, [(0, 1.660, -0.012, 0.091, 0.104), (0, 1.700, -0.012, 0.091, 0.104)], 8, OXIDE, top=True, bottom=True)
        a.box((0, 1.522, 0.050), (0.10, 0.055, 0.06), 'hair')                       # beard
    else:
        stack(a, [(0, 1.662, -0.012, 0.090, 0.102), (0, 1.76, -0.012, 0.055, 0.065)], 6, CLAY, top=True)


WALKER0 = dict(lean=True, g=1.16, sw=1.08, belly=0.02, hair=NAPE, hand='accent', shoe=DARK, sole=STEEL,
               collar=0.21, st=0.055, torso=dock_torso, head=dock_head)


# ----------------------------------------------------------------------------
# walker1: tall, sharply dressed local · long overcoat, 'accent' scarf, tinted glasses, brown shoes
# ----------------------------------------------------------------------------
def sharp_torso(a, lod):
    a.box((-0.045, 1.32, 0.125), (0.065, 0.22, 0.022), 'accent')                    # scarf tail
    if lod == 0:
        stack(a, [(0, 1.425, -0.004, 0.088, 0.084), (0, 1.495, -0.004, 0.080, 0.078)], 8, 'accent')
        for y, z in ((1.16, 0.130), (1.03, 0.116), (0.91, 0.118)):
            a.box((0.035, y, z), (0.018, 0.018, 0.012), DARK)                       # buttons
        for s in (-1, 1):                                                           # long lapels suggest the coat's length
            a.beam((s*0.045, 1.42, 0.094), (s*0.012, 1.20, 0.133), 0.032, DARK, 'matte', depth=0.008)


def sharp_head(a, lod):
    if lod == 0:
        pair(a, (0.027, 1.628, 0.091), (0.030, 0.020, 0.004), DARK)
        a.box((0, 1.633, 0.091), (0.030, 0.005, 0.004), DARK)
        a.box((-0.03, 1.735, 0.045), (0.09, 0.03, 0.05), 'hair')                    # swept side parting


WALKER1 = dict(lean=True, g=0.93, sw=1.0, hem=0.855, flare=1.08, shoe=BROWN, sole=DARK, torso=sharp_torso, head=sharp_head)


# ----------------------------------------------------------------------------
# walker2: textured curls and sea-glass headphones · short bomber with 'trim' ribs, white trainers
# ----------------------------------------------------------------------------
CURLS = [(0, 1.60, -0.020, 0.092, 0.104), (0, 1.69, -0.020, 0.104, 0.114), (0, 1.745, -0.015, 0.085, 0.094),
         (0, 1.775, -0.012, 0.035, 0.040)]


def curls_torso(a, lod):
    if lod == 0:
        stack(a, [(0, 0.892, 0, 0.182, 0.132), (0, 0.93, 0, 0.176, 0.126)], 8, 'trim')


def curls_head(a, lod):
    if lod == 0:
        for x, y, z in ((0.06, 1.74, 0.060), (-0.06, 1.74, 0.060), (0.0, 1.70, -0.125)):
            a.box((x, y, z), (0.06, 0.06, 0.06), 'hair')
        for s in (-1, 1):
            a.tube((s*0.098, 1.615, -0.008), (s*0.130, 1.615, -0.008), 0.042, TEAL, 'paint', sides=6)
            a.beam((s*0.118, 1.64, -0.008), (s*0.095, 1.79, -0.008), 0.03, TEAL, 'paint', depth=0.012)
        a.beam((-0.095, 1.79, -0.008), (0.095, 1.79, -0.008), 0.03, TEAL, 'paint', depth=0.012)
    else:
        pair(a, (0.112, 1.615, -0.008), (0.03, 0.08, 0.08), TEAL, 'paint')


WALKER2 = dict(lean=True, ears=False, g=1.0, sw=0.98, hem=0.90, hair=CURLS, cuff='trim', shoe=WHITE, sole=CREAM,
               torso=curls_torso, head=curls_head)


# ----------------------------------------------------------------------------
# walker3: mature walker · long cardigan coat, peat satchel on a cross strap, hair in a bun
# ----------------------------------------------------------------------------
def satchel_torso(a, lod):
    a.box((0.12, 0.93, -0.165), (0.25, 0.19, 0.085), PEAT)
    if lod == 0:
        a.box((0.12, 0.975, -0.212), (0.255, 0.10, 0.012), 0x4E3A34)
        for s in (-1, 1):                                                           # shawl lapels suggest the long cardigan
            a.beam((s*0.045, 1.42, 0.107), (s*0.012, 1.20, 0.150), 0.032, 'trim', 'matte', depth=0.008)
        for p, q in (((0.13, 1.02, -0.160), (-0.14, 1.43, -0.105)), ((-0.14, 1.44, -0.105), (-0.13, 1.44, 0.090)),
                     ((-0.13, 1.43, 0.090), (0.0, 1.24, 0.157)), ((0.0, 1.24, 0.157), (0.185, 1.03, 0.110)),
                     ((0.19, 1.03, 0.100), (0.19, 1.00, -0.130))):
            a.beam(p, q, 0.035, PEAT, 'matte', depth=0.010)


def satchel_head(a, lod):
    if lod == 0:
        stack(a, [(0, 1.625, -0.118, 0.028, 0.028), (0, 1.66, -0.124, 0.046, 0.046), (0, 1.695, -0.118, 0.028, 0.028)],
              6, 'hair', top=True, bottom=True)
    else:
        a.box((0, 1.66, -0.122), (0.07, 0.07, 0.06), 'hair')


WALKER3 = dict(lean=True, g=1.06, sw=0.96, hem=0.855, flare=1.06, belly=0.01, shoe=0x5A4636, sole=DARK,
               torso=satchel_torso, head=satchel_head)


def create(a):
    person(a, 'courier', 0, COURIER)
    for name, P in (('walker0', WALKER0), ('walker1', WALKER1), ('walker2', WALKER2), ('walker3', WALKER3)):
        for lod in (0, 1):
            person(a, name, lod, P)
