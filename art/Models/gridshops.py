"""Hard Shoulder FM · group 90 · arcades. Three blocks for the Milton Keynes grid: portway, saxon, chaffron.

Game axes, metres: +Y up, +Z to the road, +X right. Seen from the road +X is on the viewer's LEFT and lettering on the +Z face runs
from +X to -X. One static part 'body' each, levels 0 1 2, origin on the ground in the middle. Walls x +-10, z +-8, down to y -1.35.

  sign        all three, every level: one flat rectangle 13.6 x 0.965, centre (0, 3.300, 8.280), facing +Z, nothing in front of it.
              portway navy #14233F, saxon petrol #123C45, chaffron oxide #6E2A22, all fixed colours so your letters always have a dark ground
  back name   a second blank plate for the car park, levels 0 and 1, facing -Z, lettering runs from -X to +X. Centre, then width x height
              portway (6.300, 3.200, -8.080) 5.20 x 0.60   saxon (0.700, 3.100, -8.080) 4.60 x 0.60   chaffron (4.000, 3.310, -8.130) 4.80 x 0.70

ROLES, with the defaults they were drawn for. Everything not listed here is a fixed colour.
  portway     wall #7A5A3A on 'metal', bronze frames      stone #C4BBA6 on 'matte', concrete       door #1D3557 on 'paint', service doors
  saxon       wall #7E3329 on 'stone', brick              stone #D9C7A2 on 'matte', all the trim    door #25614F on 'metal', roofs and panels, and on 'paint', door leaves
  chaffron    wall #E7D9BC on 'matte', precast panels     stone #D2C09C on 'matte', bands, coping   door #2C4F9E on 'paint', blue metalwork and doors
              paint #F2C230 on 'paint', the bright bits: two blade walls beside the drum, the entrance portal, the pointed hat
  all three   slate #4B4F52 on 'matte', flat roof deck
MATERIALS     office (upstairs glass)  window (lobby, drum, atrium, skylights)  lit (shop backs, stairs, clock, soffit)  paint matte metal stone, and leaf on portway's terrace

LIMITS        below y 2.65 nothing passes x +-10.18, z 8.18 or z -8.18. Above it: portway bands 0.15 out, planting to z 8.38. saxon tower caps 0.18 out.
              chaffron sunshade 0.30 out, middle bay to z 8.36, mosaic ring of the drum to x 10.31 and z 8.31
TOPS          portway parapet 9.80, top floor 12.00, plant 13.90, mast 14.90. saxon coping 12.00, clock gable 13.68, tower finials 14.80.
              chaffron coping 12.00, vault 14.85, ball on the drum 14.98
LIGHTS        portway arcade x 0 +-3.88 +-7.76, y 2.70, z 7.38, back stair (1.70, 5.0, -7.7). saxon arches x -2.72 0 2.72 5.44, y 2.3, z 7.2, cash machine
              (-5.44, 2.05, 7.6), back stair (5.0, 3.5 and 7.5, -7.0), clock (0, 12.78, 7.8). chaffron windows (-7.6, 2.5, 6.6) and (3.0, 2.5, 7.4),
              entrance (-2.0, 2.5, 7.4), half-round light over the bay (-2.0, 13.0, 8.4), drum centre (7.95, any, 5.95) radius 2.0
BACKS         goods doors centred portway x -5.60, saxon x -6.40, chaffron x -6.30 and -2.30. saxon's open stair is a real recess, x 3.40 to 6.60, 1.45 deep
CLOCK         saxon's says half past three, bank closing time. Centre (0, 12.780), dial face z 7.77, radius 0.50, hands are plain polygons on top of it

Triangles by hand count, near middle far: portway 2125 578 98, saxon 2184 568 98, chaffron 2078 573 97.
"""
from math import cos, sin, sqrt, pi, tau

UP, DOWN, RIGHT, LEFT, FRONT, REAR = (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)
OFFICE, GLASS, GLOW, COOL = (0x2A3B45, 'office'), (0x22333B, 'window'), (0xF4D299, 'lit'), (0xD9E4DC, 'lit')
INK, SOOT, STEEL, ZINC, YELLOW, WHITE = (0x1B2126, 'paint'), (0x24282B, 'matte'), (0x7C8788, 'metal'), (0xA3ACAB, 'metal'), (0xF2C230, 'paint'), (0xF1EFE6, 'paint')
CORAL, MUSTARD, CREAM, WOOD = (0xD9562F, 'paint'), (0xE3A32F, 'paint'), (0xEFE3C8, 'paint'), (0x6B4328, 'paint')
DOOR, DECK = ('door', 'paint'), ('slate', 'matte')


# ----------------------------------------------------------------------------
# tools. Everything returns [(polygon, finish)]; send() hands a list to Blender
# ----------------------------------------------------------------------------
def add(p, q, k=1.0):
    return (p[0] + k*q[0], p[1] + k*q[1], p[2] + k*q[2])


def sub(p, q):
    return (p[0] - q[0], p[1] - q[1], p[2] - q[2])


def cross(p, q):
    return (p[1]*q[2] - p[2]*q[1], p[2]*q[0] - p[0]*q[2], p[0]*q[1] - p[1]*q[0])


def dot(p, q):
    return p[0]*q[0] + p[1]*q[1] + p[2]*q[2]


def panel(pts, toward, key):
    """One face turned to look along toward."""
    n = (0, 0, 0)
    for q, r in zip(pts, pts[1:] + pts[:1]):
        n = add(n, cross(sub(q, pts[0]), sub(r, pts[0])))
    return [(pts if dot(n, toward) >= 0 else pts[::-1], key)]


def turn(c, prof, key, n=8, a0=None, a1=None, cap=False):
    """Upright turned surface. prof is (height, radius) from the foot up. Angle 0 faces +Z, a quarter turn faces +X. Whole turns put
    their flats square to the building. key is a finish or key(band, side)."""
    a0 = pi/n if a0 is None else a0
    a1 = a0 + tau if a1 is None else a1
    pick = key if callable(key) else (lambda i, k: key)
    at = lambda k, y, r: (c[0] + r*sin(a0 + (a1 - a0)*k/n), c[1] + y, c[2] + r*cos(a0 + (a1 - a0)*k/n))
    out = []
    for i, ((y0, r0), (y1, r1)) in enumerate(zip(prof, prof[1:])):
        for k in range(n):
            mid = a0 + (a1 - a0)*(k + 0.5)/n
            way = ((y1 - y0)*sin(mid), r0 - r1, (y1 - y0)*cos(mid))
            out += panel([at(k, y0, r0), at(k + 1, y0, r0)] + ([at(k + 1, y1, r1), at(k, y1, r1)] if r1 > 1e-6 else [at(0, y1, 0)]), way, pick(i, k))
    return out + (panel([at(k, *prof[-1]) for k in range(n)], UP, pick(len(prof) - 2, 0)) if cap else [])


def block(x0, x1, y0, y1, z0, z1, key, skip='b'):
    """Box by its limits. skip leaves faces out: l r (-X +X), b t (bottom top), k f (back front)."""
    P = lambda i, j, k: ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k])
    sides = {'l': (LEFT, ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0))), 'r': (RIGHT, ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1))), 'b': (DOWN, ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1))),
             't': (UP, ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0))), 'k': (REAR, ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0))), 'f': (FRONT, ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)))}
    return [piece for name, (way, pts) in sides.items() if name not in skip for piece in panel([P(*p) for p in pts], way, key)]


def lid(x0, x1, z0, z1, y, key, up=True):
    return panel([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], UP if up else DOWN, key)


def disc(at, r, n, d):
    """n points round a circle on at(u, v, d), a picture plane."""
    return [at(r*sin(tau*(k + 0.5)/n), r*cos(tau*(k + 0.5)/n), d) for k in range(n)]


def tuft(c, r, h, key):
    return turn(c, ((0.0, 0.55*r), (0.40*h, r), (h, 0.0)), key, 5)


class Wall:
    """One elevation. u runs along it (x on front and back, z on the flanks), d stands out from the footprint line."""
    def __init__(self, side):
        self.way = {'front': FRONT, 'back': REAR, 'right': RIGHT, 'left': LEFT}[side]
        self.P = {'front': lambda u, y, d: (u, y, 8 + d), 'back': lambda u, y, d: (u, y, -8 - d), 'right': lambda u, y, d: (10 + d, y, u), 'left': lambda u, y, d: (-10 - d, y, u)}[side]
        self.along = RIGHT if side in ('front', 'back') else FRONT

    def shape(self, pts, d, key):
        return panel([self.P(u, y, d) for u, y in pts], self.way, key)

    def flat(self, u0, u1, y0, y1, d, key):
        return self.shape([(u0, y0), (u1, y0), (u1, y1), (u0, y1)], d, key)

    def slope(self, u0, u1, y0, d0, y1, d1, key, v0=None, v1=None):
        """Sloping strip, foot (y0, d0) to head (y1, d1). v0 v1 are its ends along the head."""
        way = add(tuple((y1 - y0)*k for k in self.way), UP, d0 - d1)
        return panel([self.P(u0, y0, d0), self.P(u1, y0, d0), self.P(u1 if v1 is None else v1, y1, d1), self.P(u0 if v0 is None else v0, y1, d1)], way, key)

    def shelf(self, u0, u1, y, d0, d1, key, up=True, v0=None, v1=None):
        return panel([self.P(u0, y, d0), self.P(u1, y, d0), self.P(u1 if v1 is None else v1, y, d1), self.P(u0 if v0 is None else v0, y, d1)], UP if up else DOWN, key)

    def cheek(self, u, y0, y1, d0, d1, key, plus=True, bev=0.0):
        """Upright face at u looking along +u or -u."""
        pts = [self.P(u, y0, d0), self.P(u, y0, d1), self.P(u, y1 - bev, d1)] + ([self.P(u, y1, d1 - bev)] if bev else []) + [self.P(u, y1, d0)]
        return panel(pts, self.along if plus else tuple(-k for k in self.along), key)

    def fin(self, u, w, y0, y1, d0, d1, key):
        return self.flat(u - w/2, u + w/2, y0, y1, d1, key) + self.cheek(u - w/2, y0, y1, d0, d1, key, False) + self.cheek(u + w/2, y0, y1, d0, d1, key)

    def band(self, u0, u1, y0, y1, d0, d1, key, ends='..', bev=0.0, top=True, under=True):
        """Course standing from d0 out to d1. Each end is . open, | closed or / mitred round the corner of the block. bev cuts its top edge."""
        lo = lambda d: u0 - d if ends[0] == '/' else u0
        hi = lambda d: u1 + d if ends[1] == '/' else u1
        out = self.flat(lo(d1), hi(d1), y0, y1 - bev, d1, key)
        if bev:
            out += self.slope(lo(d1), hi(d1), y1 - bev, d1, y1, d1 - bev, key, lo(d1 - bev), hi(d1 - bev))
        if top:
            out += self.shelf(lo(d0), hi(d0), y1, d0, d1 - bev, key, True, lo(d1 - bev), hi(d1 - bev))
        if under:
            out += self.shelf(lo(d0), hi(d0), y0, d0, d1, key, False, lo(d1), hi(d1))
        return out + (self.cheek(u0, y0, y1, d0, d1, key, False, bev) if ends[0] == '|' else []) + (self.cheek(u1, y0, y1, d0, d1, key, True, bev) if ends[1] == '|' else [])

    def niche(self, u0, u1, y0, y1, d0, d1, key, back=None, sill=True):
        """Hole from d0 in to d1: jambs, head, sill and something at the back of it."""
        out = self.cheek(u0, y0, y1, d1, d0, key) + self.cheek(u1, y0, y1, d1, d0, key, False) + self.shelf(u0, u1, y1, d1, d0, key, False)
        return out + (self.shelf(u0, u1, y0, d1, d0, key) if sill else []) + (self.flat(u0, u1, y0, y1, d1, back) if back else [])

    def row(self, u0, u1, n, pier, y0, y1, d, deep, key, glass, lod, sill=None):
        """n windows between n + 1 piers in one strip of wall. Real reveals near, flat panes in the same places at the middle level."""
        step = (u1 - u0 - pier)/n
        holes = [(u0 + step*k + pier, u0 + step*(k + 1)) for k in range(n)]
        if lod:
            return self.flat(u0, u1, y0, y1, d, key) + [f for p, q in holes for f in self.flat(p, q, y0 + 0.03, y1 - 0.03, d + 0.025, glass)]
        out = self.flat(u0, u1, y0, y1, d - deep, glass) + self.shelf(u0, u1, y0, d - deep, d, sill or key) + self.shelf(u0, u1, y1, d - deep, d, key, False)
        for p, q in zip([u0] + [q for _, q in holes], [p for p, _ in holes] + [u1]):
            out += self.flat(p, q, y0, y1, d, key)
        for p, q in holes:
            out += self.cheek(p, y0, y1, d - deep, d, key) + self.cheek(q, y0, y1, d - deep, d, key, False)
        return out

    def portal(self, u, w, y0, y1, d, frame, leaf):
        """Service door in a standing frame."""
        out = self.flat(u - w/2, u + w/2, y0, y1, d + 0.02, leaf) + self.flat(u + w/2 - 0.17, u + w/2 - 0.08, y0 + 0.92, y0 + 1.12, d + 0.045, ZINC)
        for s in (-1, 1):
            out += self.fin(u + s*(w/2 + 0.05), 0.10, y0, y1, d, d + 0.11, frame)
        return out + self.band(u - w/2 - 0.10, u + w/2 + 0.10, y1, y1 + 0.13, d, d + 0.13, frame, '||')

    def lamp(self, u, y, d=0.0, key=GLOW):
        return self.band(u - 0.16, u + 0.16, y, y + 0.13, d, d + 0.11, key, '||')

    def louvres(self, u0, u1, y0, y1, d, n, key):
        """Vent with sloping blades over a dark hole."""
        out, h = self.flat(u0, u1, y0, y1, d + 0.02, SOOT), (y1 - y0)/n
        for k in range(n):
            out += self.slope(u0, u1, y0 + h*k, d + 0.12, y0 + h*(k + 0.8), d + 0.03, key)
        return out

    def goods(self, u, w, top, d, lod, shutter):
        """Goods door: shutter well back in its opening, striped board over it, buffers either side."""
        out = self.niche(u - w/2, u + w/2, 0.0, top, d, d - 0.32, INK, shutter)
        if lod:
            return out
        for k in range(5):
            y = 0.30 + (top - 0.55)*k/5
            out += self.flat(u - w/2, u + w/2, y, y + 0.06, d - 0.295, INK)
        out += self.band(u - w/2 - 0.10, u + w/2 + 0.10, top + 0.10, top + 0.42, d, d + 0.06, YELLOW, '||')
        for k in range(5):
            v = u - w/2 + w*(k + 0.12)/5
            out += self.shape([(v, top + 0.10), (v + 0.26, top + 0.10), (v + 0.54, top + 0.42), (v + 0.28, top + 0.42)], d + 0.08, INK)
        for s in (-1, 1):
            out += self.band(u + s*(w/2 + 0.15) - 0.09, u + s*(w/2 + 0.15) + 0.09, 0.12, 0.90, d, d + 0.13, INK, '||')
        return out

    def loading(self, u, y, d, key):
        """Loading sign, no words: an arrow coming down into a tray."""
        out = self.band(u - 0.36, u + 0.36, y - 0.36, y + 0.36, d, d + 0.05, key, '||')
        out += self.shape([(u - 0.07, y + 0.26), (u - 0.07, y + 0.05), (u - 0.18, y + 0.05), (u, y - 0.13), (u + 0.18, y + 0.05), (u + 0.07, y + 0.05), (u + 0.07, y + 0.26)], d + 0.07, WHITE)
        return out + self.shape([(u - 0.26, y - 0.04), (u - 0.26, y - 0.27), (u + 0.26, y - 0.27), (u + 0.26, y - 0.04), (u + 0.19, y - 0.04), (u + 0.19, y - 0.20), (u - 0.19, y - 0.20), (u - 0.19, y - 0.04)], d + 0.07, WHITE)


    def arch(self, u, r, p, q, y0, spring, top, d, deep, n, key, soffit, back, trim, w=0.20, legs=True):
        """A bay of wall, p to q, with a round-headed opening in it, the recess behind and a bevelled stone surround 90 mm proud."""
        arc, P, lip, g = [(u + r*cos(pi*k/n), spring + r*sin(pi*k/n)) for k in range(n + 1)], self.P, d + 0.09, (r + w)/r
        out = self.shape([(p, y0), (u - r, y0)] + arc[::-1] + [(u + r, y0), (q, y0), (q, top), (p, top)], d, key) + self.shape([(u - r, y0), (u + r, y0)] + arc, d - deep, back)
        j = lip if legs else d
        out += self.cheek(u - r, y0, spring, d - deep, j, soffit) + self.cheek(u + r, y0, spring, d - deep, j, soffit, False) + self.shelf(u - r, u + r, y0, d - deep, j, trim)
        for (a0, b0), (a1, b1) in zip(arc, arc[1:]):
            inward = add(tuple((u - (a0 + a1)/2)*k for k in self.along), UP, spring - (b0 + b1)/2)
            out += panel([P(a0, b0, d - deep), P(a1, b1, d - deep), P(a1, b1, lip), P(a0, b0, lip)], inward, soffit)
            out += panel([P(a0, b0, lip), P(a1, b1, lip), P(u + (a1 - u)*g, spring + (b1 - spring)*g, d), P(u + (a0 - u)*g, spring + (b0 - spring)*g, d)], self.way, trim)
        for s in ((-1, 1) if legs else ()):
            out += panel([P(u + s*r, y0, lip), P(u + s*r, spring, lip), P(u + s*(r + w), spring, d), P(u + s*(r + w), y0, d)], self.way, trim)
        return out

    def eye(self, u, r, y0, spring, n, d, back, trim, w=0.20, foot=None):
        """The same opening laid flat on the wall, for the middle level. foot is where the stone starts."""
        head = lambda e, y: [(u - e, y), (u + e, y)] + [(u + e*cos(pi*k/n), spring + e*sin(pi*k/n)) for k in range(n + 1)]
        return self.shape(head(r + w, y0 if foot is None else foot), d + 0.03, trim) + self.shape(head(r, y0), d + 0.06, back)


F, B, R, L = Wall('front'), Wall('back'), Wall('right'), Wall('left')


def signband(key, foot, lod):
    """The tenant's board: a box whose whole front is one rectangle at z 8.28. foot is how far out the wall behind it stands."""
    return F.band(-6.8, 6.8, 2.8175, 3.7825, foot, 0.28, key, '||' if lod < 2 else '..')


def send(a, out):
    groups = {}
    for pts, key in out:
        groups.setdefault(key, []).append(pts)
    for (col, mat), polys in groups.items():
        verts, faces = [], []
        for pts in polys:
            faces.append(tuple(range(len(verts), len(verts) + len(pts))))
            verts += pts
        a.mesh(verts, faces, col, mat)


# ----------------------------------------------------------------------------
# portway, 1973. Bronze and mirror over a navy arcade
# ----------------------------------------------------------------------------
BRONZE, BRONZE2, CONC, CONC2 = ('wall', 'metal'), (0x3B2E24, 'metal'), ('stone', 'matte'), (0x8F897C, 'matte')
NAVY, NAVY2, PALE, PAVE, LEAF, LEAF2 = (0x14233F, 'paint'), (0x0E1A31, 'paint'), (0xD6CFBE, 'matte'), (0xA79F90, 'matte'), (0x5C7440, 'leaf'), (0x76904B, 'leaf')


def grid(W, u0, u1, n, lod, c0, c1, ends):
    """Two office floors of square mirror panes held in bronze, between concrete bands that run c0 to c1."""
    step, out = (u1 - u0)/n, []
    for f, (y0, y1) in enumerate(((4.24, 6.72), (7.06, 9.46))):
        mid = (y0 + y1)/2
        out += W.flat(u0, u1, y0, y1, -0.24, OFFICE)
        if lod == 0:
            out += W.band(u0, u1, mid - 0.045, mid + 0.045, -0.24, -0.06, BRONZE2)
            for k in range(n):                                                                  # a few vents below, a few blinds drawn above
                p, q, kind = u0 + step*k + 0.055, u0 + step*(k + 1) - 0.055, (5*k + 4 - 4*f) % 7
                out += W.flat(p, q, y0, mid - 0.045, -0.20, BRONZE) if kind == 1 else W.flat(p, q, y1 - 0.30 - 0.16*(k % 5), y1, -0.215, CREAM) if kind == 4 else []
    for y0, y1, d, key, bev in ((3.96, 4.24, 0.15, CONC, 0.05), (6.72, 7.06, 0.05, BRONZE, 0.0), (9.46, 9.80, 0.15, CONC, 0.05)):
        out += W.band(c0, c1, y0, y1, -0.24, d, key, ends, 0.0 if lod else bev)
    for k in range(1, n):
        u = u0 + step*k
        out += W.fin(u, 0.11, 4.24, 9.46, -0.24, 0.12, BRONZE) if lod == 0 or k % 2 == 0 else W.flat(u - 0.055, u + 0.055, 4.24, 9.46, 0.0, BRONZE)
    return out


def portway(a, lod):
    a.asset('portway', lod)
    near, out = lod == 0, signband(NAVY, 0.08 if lod < 2 else 0.0, lod)
    if lod == 2:
        out += F.flat(-10, 10, -1.35, 0.06, 0.0, CONC2) + F.flat(-10, 10, 0.06, 2.78, -0.9, GLOW) + F.flat(-10, 10, 2.78, 3.96, 0.0, NAVY2) + F.flat(-10, 10, 3.96, 4.24, 0.0, CONC)
        out += R.flat(-8, 8, -1.35, 4.24, 0.0, CONC) + L.flat(-8, 8, -1.35, 4.24, 0.0, CONC)
        for W, h, n in ((F, 10, 5), (R, 8, 3), (L, 8, 3)):
            out += W.flat(-h, h, 4.24, 9.46, 0.0, OFFICE) + W.flat(-h, h, 9.46, 9.80, 0.0, CONC) + W.flat(-h, h, 6.72, 7.06, 0.03, BRONZE)
            for k in range(n):
                u = -h + 2*h*(k + 0.5)/n
                out += W.flat(u - 0.14, u + 0.14, 4.24, 9.46, 0.06, BRONZE)
        out += B.flat(-10, 10, -1.35, 9.80, 0.0, CONC) + B.flat(-9.3, 9.3, 5.0, 6.5, 0.04, OFFICE) + B.flat(-9.3, 9.3, 7.6, 9.1, 0.04, OFFICE) + B.flat(0.9, 2.5, 0.0, 9.46, 0.08, GLOW) + B.flat(-7.3, -3.9, 0.0, 2.9, 0.04, STEEL)
        out += lid(-10, 10, -8, 8, 9.80, DECK) + block(-8.6, 8.6, 9.80, 11.62, -6.4, 6.4, OFFICE, 'bt') + block(-9.0, 9.0, 11.62, 12.0, -6.8, 6.8, CONC) + block(-3.4, 2.4, 12.0, 13.9, -3.6, 0.2, BRONZE2)
        send(a, out)
        return
    # the glass on three sides of it, a square post at each front corner and a concrete pier at each back one
    out += grid(F, -9.76, 9.76, 16, lod, -10, 10, '//')
    for W, s in ((R, 1), (L, -1)):
        out += grid(W, -7.70, 7.76, 12, lod, -7.70, 8, '|/')
        out += W.flat(-8, -7.70, 3.96, 9.80, 0.0, CONC) + W.cheek(-7.70, 3.96, 9.80, -0.24, 0.0, CONC)
        x0, x1 = sorted((s*9.76, s*10.08))
        out += block(x0, x1, 4.24, 9.46, 7.76, 8.08, BRONZE, 'bt' if near else 'btk' + ('l' if s > 0 else 'r'))
    # the arcade: six flared columns, a lit soffit, two shops and a lobby between them
    back = -1.80
    out += F.flat(-10, 10, -1.35, 0.06, 0.0, CONC2) + F.shelf(-10, 10, 0.06, back, 0.0, PAVE) + F.shelf(-10.08, 10.08, 2.78, back, 0.08, PALE, False) + F.flat(-10.08, 10.08, 2.78, 3.96, 0.08, NAVY2)
    for W in (R, L):
        out += W.flat(6.2, 8.08, 2.78, 3.96, 0.08, NAVY2) + W.cheek(6.2, 2.78, 3.96, 0.0, 0.08, NAVY2, False)
    for x in (-9.70, -5.82, -1.94, 1.94, 5.82, 9.70):
        out += turn((x, 0, 7.70), ((0.06, 0.26), (2.34, 0.26), (2.78, 0.40)), lambda i, k: (BRONZE2, CONC)[i]) if near else turn((x, 0, 7.70), ((0.06, 0.36), (2.78, 0.36)), BRONZE2, 4)
    for s in (-1, 1):
        u0, u1 = sorted((s*1.30, s*9.60))
        out += F.flat(u0, u1, 0.06, 0.48, back, NAVY) + F.flat(u0, u1, 2.26, 2.78, back, NAVY) + F.flat(min(s*9.60, s*10.0), max(s*9.60, s*10.0), 0.06, 2.78, back, CONC)
        out += F.niche(u0, u1, 0.48, 2.26, back, back - 1.05, CONC2, COOL if s > 0 else GLOW)
        if near:
            c = s*8.4                                                                           # house mark on the fascia: a square in a square
            out += F.flat(c - 0.36, c + 0.36, 3.00, 3.72, 0.10, BRONZE) + F.flat(c - 0.27, c + 0.27, 3.09, 3.63, 0.12, NAVY2) + F.flat(c - 0.12, c + 0.12, 3.24, 3.48, 0.14, BRONZE)
            out += F.flat(u0, u1, 2.42, 2.48, back + 0.02, GLOW)
            for k in range(6):
                out += F.fin(s*(1.34 + 8.22*k/5), 0.08, 0.48, 2.26, back - 0.07, back + 0.03, ZINC)
            x = s*3.88                                                                          # hanging sign, a round mark on each side of it
            out += block(x - 0.05, x + 0.05, 2.26, 2.78, 6.40, 7.18, NAVY if s > 0 else CORAL, 't')
            for w in (-1, 1):
                at = lambda u, v, d: (x + w*d, 2.51 + v, 6.79 + u)
                out += panel(disc(at, 0.19, 8, 0.070), (w, 0, 0), WHITE if s > 0 else INK) + panel(disc(at, 0.10, 6, 0.088), (w, 0, 0), INK if s > 0 else MUSTARD)
        else:
            for k in range(3):
                u = s*(1.36 + 4.09*k)
                out += F.flat(u - 0.06, u + 0.06, 0.48, 2.26, back + 0.02, ZINC)
    out += F.niche(-1.30, 1.30, 0.06, 2.78, back, back - 1.30, NAVY2, GLASS, False) + F.shelf(-1.30, 1.30, 0.06, back - 1.30, back, PAVE)
    if near:
        d = back - 1.27
        for s in (-1, 1):
            out += F.flat(s*0.60 - 0.55, s*0.60 + 0.55, 0.06, 2.22, d, BRONZE) + F.flat(s*0.60 - 0.44, s*0.60 + 0.44, 0.34, 2.10, d + 0.02, GLOW) + F.fin(s*0.15, 0.05, 0.92, 1.48, d + 0.02, d + 0.10, ZINC)
            out += panel([(s*1.28, 0.75, 5.15), (s*1.28, 0.75, 5.95), (s*1.28, 2.05, 5.95), (s*1.28, 2.05, 5.15)], (-s, 0, 0), COOL if s > 0 else CORAL)
        for x in (-7.76, -3.88, 0.0, 3.88, 7.76):
            out += lid(x - 0.85, x + 0.85, 7.26, 7.50, 2.765, GLOW, False)
        d = back - 0.75                                                                         # white goods, and televisions on a shelf over them
        for x in (2.30, 3.02, 5.80, 6.52):
            out += block(x - 0.30, x + 0.30, 0.48, 1.34, 5.17, 5.45, WHITE, 'bk') + panel(disc(lambda u, v, e: (x + u, 0.86 + v, 5.45 + e), 0.18, 7, 0.02), FRONT, INK)
            out += F.flat(x - 0.26, x + 0.26, 1.18, 1.27, d + 0.02, STEEL) + block(x - 0.25, x + 0.25, 1.64, 2.02, 5.20, 5.45, WOOD, 'bk') + F.flat(x - 0.19, x + 0.11, 1.69, 1.97, d + 0.02, (0x9FC4D8, 'lit'))
        for x in (2.66, 6.16):
            out += F.flat(x - 0.75, x + 0.75, 1.59, 1.64, d, INK) + F.shelf(x - 0.75, x + 0.75, 1.59, d - 0.28, d, INK, False)
        for x, h in ((4.40, 1.62), (8.30, 1.50)):
            out += block(x - 0.33, x + 0.33, 0.48, 0.48 + h, 5.17, 5.45, WHITE, 'bk') + F.flat(x + 0.22, x + 0.27, 0.48 + h*0.42, 0.48 + h*0.78, d + 0.03, STEEL) + F.flat(x - 0.33, x + 0.33, 0.48 + h*0.36, 0.48 + h*0.375, d + 0.015, INK)
        sleeves = (CORAL, MUSTARD, (0x1FA39C, 'paint'), (0x2B4FA0, 'paint'), CREAM, INK, (0x7A3E8C, 'paint'))
        for k in range(14):                                                                     # records
            x, y = -2.05 - 0.58*(k % 7), 0.72 + 0.60*(k//7)
            out += F.flat(x - 0.22, x + 0.22, y, y + 0.44, d, sleeves[(3*k + k//7) % 7])
        for r, n, e, key in ((0.76, 12, 0.0, INK), (0.26, 8, 0.02, CORAL)):
            out += panel(disc(lambda u, v, w: (-7.95 + u, 1.37 + v, 5.45 + w), r, n, e), FRONT, key)
    else:
        out += F.flat(-1.0, 1.0, 0.10, 2.16, back - 1.26, GLOW)
    # +X flank: ribbed concrete under a strip of stockroom windows
    out += R.band(-8, 4.6, -1.35, 0.32, 0.0, 0.05, CONC2, '||', under=False) + R.flat(4.6, 8, -1.35, 0.06, 0.0, CONC2) + R.flat(-8, 4.6, 0.32, 1.57, 0.0, CONC)
    out += R.row(-8, 4.6, 6, 0.50, 1.57, 2.87, 0.0, 0.32, CONC, GLOW, lod) + R.flat(4.6, 6.2, 0.06, 2.87, 0.0, CONC) + R.flat(-8, 6.2, 2.87, 3.96, 0.0, CONC)
    # -X flank: the paint they put on it in 1974
    out += L.band(-8, 6.2, -1.35, 0.32, 0.0, 0.05, CONC2, '||', under=False) + L.flat(6.2, 8, -1.35, 0.06, 0.0, CONC2) + L.flat(-8, 6.2, 0.32, 2.30, 0.0, CONC)
    out += L.flat(-8, -0.4, 2.30, 3.20, 0.0, CONC) + L.row(-0.4, 6.2, 4, 0.40, 2.30, 3.20, 0.0, 0.25, CONC, GLOW, lod) + L.flat(-8, 6.2, 3.20, 3.96, 0.0, CONC)
    n = 5 if near else 2
    for r, key in ((0.75, CREAM), (1.14, MUSTARD), (1.53, CORAL)):
        q = [[(-1.9 - e*sin(pi/2*k/n), 2.55 - e*cos(pi/2*k/n)) for k in range(n + 1)] for e in (r, r + 0.32)]
        out += L.flat(-1.9, 6.2, 2.23 - r, 2.55 - r, 0.02, key) + L.flat(-2.22 - r, -1.9 - r, 2.55, 3.96, 0.02, key)
        for k in range(n):
            out += L.shape([q[0][k], q[0][k + 1], q[1][k + 1], q[1][k]], 0.02, key)
    if near:
        out += R.band(-8, 4.6, 1.47, 1.57, 0.0, 0.14, CONC, '||') + R.portal(5.40, 0.92, 0.06, 2.08, 0.0, BRONZE2, DOOR)
        for k in range(12):
            out += R.fin(-7.70 + 1.085*k, 0.20, 0.32, 1.47, 0.0, 0.10, CONC)
        out += R.louvres(-4.90, -2.80, 3.06, 3.80, 0.0, 4, BRONZE2) + R.louvres(1.90, 4.00, 3.06, 3.80, 0.0, 4, BRONZE2)
        out += L.portal(-6.35, 0.92, 0.0, 2.06, 0.04, BRONZE2, DOOR) + L.louvres(-7.40, -4.60, 2.95, 3.72, 0.0, 4, BRONZE2)
    # the back: goods door, stairs lit the full height, ribbon windows, plant grille, a riser duct going up a pier
    out += B.flat(-10, 10, -1.35, 0.0, 0.0, CONC2) + B.goods(-5.60, 3.40, 2.90, 0.0, lod, STEEL)
    out += B.flat(-10, -7.30, 0.0, 3.96, 0.0, CONC) + B.flat(-7.30, -3.90, 2.90, 3.96, 0.0, CONC) + B.flat(-3.90, 0.90, 0.0, 3.96, 0.0, CONC) + B.flat(2.50, 10, 0.0, 3.96, 0.0, CONC)
    out += B.niche(0.90, 2.50, 0.0, 9.46, 0.0, -0.40, BRONZE2, GLOW) + B.flat(0.90, 2.50, 9.46, 9.80, 0.0, CONC)
    for u0, u1, n in ((-10, 0.90, 5), (2.50, 10, 4)):
        for y0, y1 in ((5.00, 6.50), (7.60, 9.10)):
            out += B.row(u0, u1, n, 0.70, y0, y1, 0.0, 0.30, CONC, OFFICE, lod, PALE)
        for y0, y1 in ((3.96, 5.00), (6.50, 7.60), (9.10, 9.80)):
            out += B.flat(u0, u1, y0, y1, 0.0, CONC)
    if near:
        for k in range(5):
            y = 2.20 + 1.60*k
            out += B.flat(0.90, 2.50, y, y + 0.15, -0.36, INK)
            if k < 4:
                p, q = (1.00, 2.40) if k % 2 else (2.40, 1.00)
                out += B.shape([(p, y + 0.15), (q, y + 1.60), (q, y + 1.80), (p, y + 0.35)], -0.34, INK)
        out += B.fin(1.70, 0.08, 2.35, 9.46, -0.40, -0.26, BRONZE2) + B.flat(1.22, 2.18, 0.0, 2.08, -0.36, DOOR) + B.flat(2.00, 2.09, 0.95, 1.15, -0.33, ZINC)
        out += B.louvres(4.20, 8.40, 0.95, 2.45, 0.0, 6, BRONZE2) + B.band(3.70, 8.90, 2.90, 3.50, 0.0, 0.08, NAVY, '||') + B.loading(-8.60, 1.75, 0.0, NAVY)
        out += B.portal(-2.90, 0.92, 0.0, 2.06, 0.0, BRONZE2, DOOR) + B.lamp(-2.90, 2.36)
        out += block(-1.79, -1.19, 0.50, 10.60, -8.17, -8.0, ZINC, '') + block(-1.87, -1.11, 10.60, 10.78, -8.24, -7.92, STEEL, '')
        for y in (3.30, 5.80, 8.40):
            out += B.flat(-1.82, -1.16, y, y + 0.12, 0.19, STEEL)
        for x in (-9.65, 2.85):
            out += B.fin(x, 0.12, 0.0, 9.30, 0.0, 0.12, INK) + B.band(x - 0.16, x + 0.16, 9.30, 9.56, 0.0, 0.18, INK, '||')
    else:
        out += B.flat(3.70, 8.90, 2.90, 3.50, 0.08, NAVY)
    # roof: a planted terrace, the top floor standing back on it, then the plant
    X, Z0, Z1 = 9.76, -7.70, 7.76
    if near:
        out += lid(-X, X, Z0, Z1, 9.45, DECK) + lid(-10, 10, -8, Z0, 9.80, CONC)
        for p, q, way in (((-X, Z1), (X, Z1), REAR), ((-X, Z0), (X, Z0), FRONT), ((X, Z0), (X, Z1), LEFT), ((-X, Z0), (-X, Z1), RIGHT)):
            out += panel([(p[0], 9.45, p[1]), (q[0], 9.45, q[1]), (q[0], 9.80, q[1]), (p[0], 9.80, p[1])], way, CONC2)
    else:
        out += lid(-X, X, -8, Z1, 9.80, DECK)
    out += block(-8.52, 8.52, 9.45, 11.62, -6.32, 6.32, OFFICE, 'bt') + block(-9.0, 9.0, 11.62, 12.0, -6.8, 6.8, CONC, '')
    out += block(-3.4, 2.4, 12.0, 13.9, -3.6, 0.2, CONC2) + block(4.2, 6.6, 12.0, 13.1, -4.6, -2.2, CONC2)
    if near:
        out += block(-8.6, 8.6, 9.45, 9.95, -6.4, 6.4, BRONZE2, 'bt')
        for k in range(8):
            x = -8.53 + 17.06*k/7
            for z, way in ((6.40, FRONT), (-6.40, REAR)):
                out += panel([(x - 0.07, 9.95, z), (x + 0.07, 9.95, z), (x + 0.07, 11.62, z), (x - 0.07, 11.62, z)], way, BRONZE)
        for k in range(6):
            z = -6.33 + 12.66*k/5
            for x, way in ((8.60, RIGHT), (-8.60, LEFT)):
                out += panel([(x, 9.95, z - 0.07), (x, 9.95, z + 0.07), (x, 11.62, z + 0.07), (x, 11.62, z - 0.07)], way, BRONZE)
        for k in range(5):                                                                      # blades right round the plant room
            y = 12.25 + 0.31*k
            for z, s in ((0.2, 1), (-3.6, -1)):
                out += panel([(-3.3, y, z + 0.14*s), (2.3, y, z + 0.14*s), (2.3, y + 0.25, z + 0.03*s), (-3.3, y + 0.25, z + 0.03*s)], (0, 0.5, s), BRONZE2)
            for x, s in ((2.4, 1), (-3.4, -1)):
                out += panel([(x + 0.14*s, y, -3.5), (x + 0.14*s, y, 0.1), (x + 0.03*s, y + 0.25, 0.1), (x + 0.03*s, y + 0.25, -3.5)], (s, 0.5, 0), BRONZE2)
        for x in (4.82, 5.98):
            out += turn((x, 13.1, -3.4), ((0.0, 0.48), (0.34, 0.48), (0.42, 0.34)), lambda i, k: (ZINC, STEEL)[i], cap=True)
        out += turn((-6.2, 12.0, 2.6), ((0.0, 0.10), (2.9, 0.05)), STEEL, 4, cap=True) + block(-6.9, -4.6, 12.0, 12.75, -3.9, -2.3, ZINC) + block(-4.6, -3.4, 12.15, 12.55, -3.3, -2.9, ZINC, 'lr')
        for x in (-7.6, -5.4):
            out += block(x, x + 1.4, 12.0, 12.35, 3.7, 5.0, COOL)
        for k, x in enumerate((-8.7, -6.9, -3.6, 0.8, 3.1, 7.7)):                               # what the third floor grows in its lunch hour
            out += tuft((x, 9.78, 7.88), 0.40 + 0.05*(k % 3), 0.62 + 0.13*((k*2) % 3), (LEAF, LEAF2)[k % 2])
    send(a, out)


# ----------------------------------------------------------------------------
# saxon, 1984. A bank that wanted to look as if it had always been there
# ----------------------------------------------------------------------------
BRICK, BRICK2, STONE, STONE2 = ('wall', 'stone'), (0x4E211C, 'stone'), ('stone', 'matte'), (0x8C8271, 'matte')
GREEN, PETROL, SKYLIGHT, TELL = ('door', 'metal'), (0x123C45, 'paint'), (0xA9CFC6, 'window'), (0x9FD8C4, 'lit')
S = -0.30                                                                                       # the walls between the towers and piers stand back this far


def lozenge(W, u, y, w, h, d, key):
    return W.shape([(u - w, y), (u, y - h), (u + w, y), (u, y + h)], d, key)


def clerk(c, y, d):
    """Somebody still at work: head and shoulders against the light."""
    return F.shape([(c + u, y + v) for u, v in ((-0.27, 0.0), (0.27, 0.0), (0.25, 0.24), (0.09, 0.33), (0.11, 0.45), (0.07, 0.57), (-0.07, 0.57), (-0.11, 0.45), (-0.09, 0.33), (-0.25, 0.24))], d, INK)


def saxon(a, lod):
    a.asset('saxon', lod)
    near, bays, out = lod == 0, [2.72*(k - 2) for k in range(5)], signband(PETROL, S if lod < 2 else 0.0, lod)
    towers = ((F, 8.4), (F, -8.4), (R, 6.4), (L, 6.4))
    if lod == 2:
        head = lambda W, u, r, y0, y1, key: W.shape([(u - r, y0), (u + r, y0), (u + r, y1 + 0.35*r), (u, y1 + r), (u - r, y1 + 0.35*r)], 0.04, key)
        for W, h in ((F, 10), (B, 10), (R, 8), (L, 8)):
            out += W.flat(-h, h, -1.35, 12.0, 0.0, BRICK)
        for c in bays:
            out += head(F, c, 1.0, 0.10, 1.60, GLOW) + head(F, c, 0.95, 4.20, 9.00, OFFICE)
        for W, u in towers:
            out += head(W, u, 0.90, 0.10, 6.15, OFFICE)
        for s in (-1, 1):
            out += block(8.4*s - 1.78, 8.4*s + 1.78, 12.0, 12.30, 4.62, 8.18, STONE) + turn((8.4*s, 12.30, 6.4), ((0.0, 2.40), (2.10, 0.0)), GREEN, 4)
            out += panel([(5.8*s, 12.0, 6.4), (5.8*s, 12.0, 2.4), (5.0*s, 13.3, 4.4)], (s, 0.5, 0), GREEN) + panel([(-5.8, 12.0, 4.4 + 2.0*s), (5.8, 12.0, 4.4 + 2.0*s), (5.0, 13.3, 4.4), (-5.0, 13.3, 4.4)], (0, 1, s), GREEN)
        out += lid(-10, 10, -8, 8, 12.0, DECK) + F.flat(-10, 10, 10.60, 10.95, 0.05, STONE) + B.flat(-9.0, 2.4, 7.90, 9.55, 0.04, OFFICE)
        out += panel([(-1.9, 12.0, 7.7), (1.9, 12.0, 7.7), (0.8, 13.6, 7.7), (-0.8, 13.6, 7.7)], FRONT, BRICK)
        send(a, out)
        return
    # the middle of the front: five deep arches under the board, two office floors of tall ones over it
    out += F.flat(-6.8, 6.8, -1.35, 0.10, S, STONE2) + F.band(-6.8, 6.8, 3.90, 4.20, S, S + 0.24, STONE, '..', 0.06 if near else 0.0)
    out += F.flat(-6.8, 6.8, 3.7825, 4.20 if near else 10.60, S, BRICK) + ([] if near else F.flat(-6.8, 6.8, 0.10, 2.8175, S, BRICK))
    for s in (-1, 1):
        out += F.cheek(6.8*s, -1.35, 10.60, S, 0.0, BRICK, s < 0)
    for k, c in enumerate(bays):
        if not near:
            out += F.eye(c, 1.0, 0.10, 1.60, 5, S, (STONE2, GLOW, GLOW, GLOW, COOL)[k], STONE) + F.eye(c, 0.95, 4.20, 9.00, 5, S, OFFICE, STONE, foot=8.80) + F.flat(c - 0.95, c + 0.95, 6.70, 7.35, S + 0.09, GREEN)
            continue
        out += F.arch(c, 1.0, c - 1.36, c + 1.36, 0.10, 1.60, 2.8175, S, 0.95 if k else 0.50, 8, BRICK, BRICK2, (STONE, GLOW, GLOW, GLOW, COOL)[k], STONE)
        out += F.arch(c, 0.95, c - 1.36, c + 1.36, 4.20, 9.00, 10.60, S, 0.50, 6, BRICK, BRICK2, OFFICE, STONE, 0.20, False)
        out += F.band(c - 0.95, c + 0.95, 6.70, 7.35, S - 0.50, S - 0.34, GREEN, '..', top=False) + F.flat(c - 0.045, c + 0.045, 4.20, 9.92, S - 0.44, GREEN)
        out += F.fin(c, 0.26, 9.88, 10.42, S, S + 0.17, STONE) + F.shelf(c - 0.13, c + 0.13, 9.88, S, S + 0.17, STONE, False)
    if near:
        edges = [-6.8] + [e for c in bays for e in (c - 0.95, c + 0.95)] + [6.8]
        for k in range(6):
            out += F.band(edges[2*k], edges[2*k + 1], 8.80, 9.00, S, S + 0.12, STONE, ('|' if k else '.') + ('|' if k < 5 else '.'), top=False)
        b, (c0, c1, c2, c3, c4) = S - 0.95, bays
        for c in (c1, c3, c4):                                                                  # banking hall windows
            out += F.band(c - 1.0, c + 1.0, 0.10, 0.72, b, b + 0.22, STONE2, '..', under=False) + F.flat(c - 1.0, c + 1.0, 1.60, 1.67, b + 0.18, GREEN)
            for u in (-0.34, 0.34):
                out += F.flat(c + u - 0.03, c + u + 0.03, 0.72, 2.50, b + 0.18, GREEN)
        out += clerk(c1, 1.0, b + 0.07) + F.flat(c1 - 0.94, c1 + 0.94, 0.72, 1.03, b + 0.10, INK)     # a teller, somebody with a screen, the rubber plant
        out += clerk(c3 + 0.67, 0.94, b + 0.07) + F.flat(c3 - 0.94, c3 + 0.94, 0.72, 0.97, b + 0.10, INK) + F.flat(c3 - 0.24, c3 + 0.20, 1.03, 1.36, b + 0.10, INK)
        out += F.flat(c4 - 0.17, c4 + 0.17, 0.72, 1.02, b + 0.10, INK)
        for u, v in ((-0.55, 1.95), (0.08, 2.35), (0.62, 1.80)):
            out += F.shape([(c4, 1.02), (c4 + 0.5*u + 0.13, 0.4 + 0.6*v), (c4 + u, v), (c4 + 0.5*u - 0.13, 0.4 + 0.6*v)], b + 0.07, INK)
        for s in (-1, 1):                                                                       # the front doors
            out += F.flat(s*0.43 - 0.41, s*0.43 + 0.41, 0.10, 2.02, b + 0.03, GREEN) + F.flat(s*0.43 - 0.31, s*0.43 + 0.31, 0.42, 1.90, b + 0.05, GLASS) + F.fin(s*0.10, 0.045, 0.95, 1.50, b + 0.05, b + 0.13, ZINC)
            out += F.shape([(s*0.03, 2.12), (s*0.09, 2.12), (s*0.47, 2.43), (s*0.41, 2.47)], b + 0.05, GREEN)
        out += F.band(-0.90, 0.90, 2.02, 2.12, b, b + 0.12, GREEN, '..', top=False)
        b = S - 0.50                                                                            # cash machine: screen, keys, card slot, drawer, a lit hood with three coins on it
        out += F.band(c0 - 0.46, c0 + 0.46, 0.85, 1.95, b, b + 0.12, PETROL, '||') + F.band(c0 - 0.54, c0 + 0.54, 1.95, 2.20, b, b + 0.30, GLOW, '||')
        out += F.flat(c0 - 0.30, c0 + 0.12, 1.42, 1.74, b + 0.14, TELL) + F.flat(c0 - 0.30, c0 + 0.12, 1.06, 1.26, b + 0.14, ZINC) + F.flat(c0 + 0.19, c0 + 0.36, 1.50, 1.56, b + 0.14, GLOW) + F.flat(c0 - 0.34, c0 + 0.34, 0.92, 0.98, b + 0.14, INK)
        for k in range(3):
            out += F.flat(c0 - 0.11 + 0.02*(k % 2), c0 + 0.11 + 0.02*(k % 2), 2.005 + 0.052*k, 2.045 + 0.052*k, b + 0.32, PETROL)
    # corner towers, the same tall arch on both street faces
    for W, u in towers:
        p, q = u - 1.6, u + 1.6
        if not near:
            out += W.flat(p, q, -1.35, 10.60, 0.0, BRICK) + W.eye(u, 0.90, 0.10, 6.15, 5, 0.0, OFFICE, STONE)
            out += W.flat(u - 0.90, u + 0.90, 2.86, 4.10, 0.09, GREEN) + W.flat(u - 0.82, u + 0.82, 0.74, 2.74, 0.09, GLOW) + W.flat(u - 0.75, u + 0.75, 8.35, 9.85, 0.03, OFFICE)
            continue
        out += W.flat(p, q, -1.35, 0.10, 0.0, STONE2) + W.arch(u, 0.90, p, q, 0.10, 6.15, 8.35, 0.0, 0.62, 6, BRICK, BRICK2, OFFICE, STONE)
        out += W.row(p, q, 1, 0.85, 8.35, 9.85, 0.0, 0.30, BRICK, OFFICE, lod, STONE) + W.flat(p, q, 9.85, 10.60, 0.0, BRICK) + W.flat(u - 0.95, u + 0.95, 9.88, 10.12, 0.03, STONE)
        out += W.band(u - 0.90, u + 0.90, 2.86, 4.10, -0.62, -0.46, GREEN, '..', top=False) + W.fin(u, 0.08, 0.10, 7.02, -0.62, -0.50, GREEN)
        if u < 0:                                                                               # the way up to the offices
            out += W.flat(u - 0.80, u - 0.06, 0.10, 2.30, -0.58, DOOR) + W.flat(u + 0.06, u + 0.80, 0.34, 2.30, -0.58, GLOW) + W.flat(u - 0.80, u + 0.80, 2.40, 2.74, -0.58, GLOW)
        else:
            out += W.flat(u - 0.82, u + 0.82, 0.74, 2.74, -0.59, GLOW) + W.band(u - 0.90, u + 0.90, 0.10, 0.74, -0.62, -0.44, STONE2, '..', under=False)
        if W is F:
            out += W.fin(u, 0.30, 6.98, 7.50, 0.0, 0.17, STONE) + W.shelf(u - 0.15, u + 0.15, 6.98, 0.0, 0.17, STONE, False)
    # flanks: barred windows below, tall green-panelled ones above, a pier at the back corner
    for W, glass in ((R, GLOW), (L, COOL)):
        out += W.cheek(-7.2, -1.35, 10.60, S, 0.0, BRICK) + W.cheek(4.8, -1.35, 10.60, S, 0.0, BRICK, False) + W.flat(-8, -7.2, -1.35, 10.60, 0.0, BRICK)
        out += W.flat(-7.2, 4.8, 0.45 if near else -1.35, 1.30, S, BRICK) + W.row(-7.2, 4.8, 4, 1.20, 1.30, 2.70, S, 0.32, BRICK, glass, lod, STONE)
        out += W.flat(-7.2, 4.8, 2.70, 4.20, S, BRICK) + W.row(-7.2, 4.8, 4, 1.20, 4.20, 10.0, S, 0.45, BRICK, OFFICE, lod, STONE) + W.flat(-7.2, 4.8, 10.0, 10.60, S, BRICK)
        if not near:
            out += W.flat(-7.2, 4.8, 3.90, 4.20, S + 0.04, STONE)
            continue
        out += W.band(-7.2, 4.8, -1.35, 0.45, S, S + 0.07, STONE2, '..', under=False) + W.band(-7.2, 4.8, 3.90, 4.20, S, S + 0.14, STONE) + W.band(-7.2, 4.8, 10.0, 10.22, S, S + 0.10, STONE) + W.flat(-7.2, 4.8, 6.70, 7.35, S - 0.39, GREEN)
        for k in range(4):
            c = -5.25 + 2.70*k
            out += W.flat(c - 0.04, c + 0.04, 4.20, 10.0, S - 0.41, GREEN) + lozenge(W, c, 11.39, 0.40, 0.33, 0.03, STONE)
            for j in (-1, 0, 1):
                out += W.flat(c + 0.40*j - 0.025, c + 0.40*j + 0.025, 1.30, 2.70, S - 0.12, INK)
    # the back: strongroom goods door, an open stair doubling back up its own recess, plant grille, way out
    out += B.flat(-10, 10, -1.35, 0.0, 0.0, STONE2) + B.goods(-6.40, 3.20, 2.90, 0.0, lod, GREEN)
    out += B.flat(-10, -8.0, 0.0, 4.75, 0.0, BRICK) + B.flat(-8.0, -4.8, 2.90, 4.75, 0.0, BRICK) + B.flat(-4.8, 3.4, 0.0, 4.75, 0.0, BRICK) + B.flat(6.6, 10, 0.0, 4.75, 0.0, BRICK)
    for u0, u1, n in ((-10, 3.4, 4), (6.6, 10, 1)):
        for y0, y1, y2 in ((4.75, 6.40, 7.90), (7.90, 9.55, 10.60)):
            out += B.row(u0, u1, n, 0.95, y0, y1, 0.0, 0.30, BRICK, OFFICE, lod, STONE) + B.flat(u0, u1, y1, y2, 0.0, BRICK)
        out += B.band(u0, u1, 3.90, 4.20, 0.0, 0.12, STONE, '||', top=False) if near else B.flat(u0, u1, 3.90, 4.20, 0.04, STONE)
    out += B.niche(3.4, 6.6, 0.0, 10.10, 0.0, -1.45, BRICK2, (0x6B2C24, 'stone')) + B.flat(3.4, 6.6, 10.10, 10.60, 0.0, BRICK)
    for k in range(4):
        y, s = 2.0*k, -1 if k % 2 else 1
        p, q, (e0, e1) = 5.0 - 0.75*s, 5.0 + 0.75*s, sorted((5.0 + 0.75*s, 5.0 + 1.6*s))
        out += B.shape([(p, y), (q, y + 1.72), (q, y + 2.0), (p, y + 0.28)], -0.35, STONE2) + B.flat(e0, e1, y + 1.72, y + 2.0, -0.35, STONE2)
        if near:
            out += panel([B.P(p, y, -0.35), B.P(q, y + 1.72, -0.35), B.P(q, y + 1.72, -1.45), B.P(p, y, -1.45)], DOWN, STONE2) + B.shelf(e0, e1, y + 1.72, -1.45, -0.35, STONE2, False)
            out += B.shape([(p, y + 1.23), (q, y + 2.95), (q, y + 3.02), (p, y + 1.30)], -0.33, GREEN) + B.flat(e0, e1, y + 2.95, y + 3.02, -0.33, GREEN)
            out += B.flat(4.62, 5.38, y + 1.52, y + 1.64, -1.42, GLOW)
    if near:
        out += panel([B.P(4.25, 0.28, -0.35), B.P(5.75, 2.0, -0.35), B.P(5.75, 2.0, -1.45), B.P(4.25, 0.28, -1.45)], UP, STONE2)
        out += B.flat(3.48, 4.18, 4.0, 5.98, -1.42, DOOR) + B.flat(3.48, 4.18, 8.0, 9.98, -1.42, DOOR)
        out += B.portal(-2.90, 0.92, 0.0, 2.06, 0.0, STONE, DOOR) + B.lamp(-2.90, 2.36) + B.loading(-9.05, 1.75, 0.0, PETROL) + B.louvres(-0.90, 2.30, 0.95, 2.35, 0.0, 5, GREEN)
        out += B.band(-1.60, 3.00, 2.80, 3.40, 0.0, 0.08, PETROL, '||') + B.fin(-9.52, 0.11, 0.0, 10.60, 0.0, 0.15, INK) + B.fin(3.12, 0.11, 0.0, 10.60, 0.0, 0.15, INK)
    else:
        out += B.flat(-1.60, 3.00, 2.80, 3.40, 0.08, PETROL)
    # cornice, brick parapet with stone lozenges, coping, all the way round between the towers
    out += F.band(-6.8, 6.8, 10.60, 10.95, S, S + 0.28, STONE, '..', 0.08 if near else 0.0) + F.flat(-6.8, 6.8, 10.95, 11.82, S, BRICK) + F.band(-6.8, 6.8, 11.82, 12.0, S - 0.30, S + 0.10, STONE)
    for W, u0, u1, ends in ((R, -8, 4.8, '/.'), (L, -8, 4.8, '/.'), (B, -10, 10, '//')):
        out += W.band(u0, u1, 10.60, 10.95, S, 0.10, STONE, ends, top=near) + W.flat(u0, u1, 10.95, 11.82, 0.0, BRICK) + W.band(u0, u1, 11.82, 12.0, -0.35, 0.08, STONE, ends, under=near)
    if near:
        out += lid(-9.65, 9.65, -7.65, 7.40, 11.0, DECK)
        for p, q, way in (((-6.8, 7.40), (6.8, 7.40), REAR), ((-9.65, -7.65), (9.65, -7.65), FRONT), ((9.65, -7.65), (9.65, 4.8), LEFT), ((-9.65, -7.65), (-9.65, 4.8), RIGHT)):
            out += panel([(p[0], 11.0, p[1]), (q[0], 11.0, q[1]), (q[0], 12.0, q[1]), (p[0], 12.0, p[1])], way, BRICK2)
        for c in (c0, c1, c3, c4):
            out += lozenge(F, c, 11.39, 0.40, 0.33, S + 0.03, STONE)
        for W, u in towers:
            out += lozenge(W, u, 11.50, 0.46, 0.36, 0.03, GREEN)
    else:
        out += lid(-9.65, 9.65, -7.65, 7.40, 12.0, DECK)
    for s in (-1, 1):                                                                           # tower heads
        x = 8.4*s
        out += block(x - 1.72, x + 1.72, 10.60, 10.95, 4.68, 8.12, STONE, '') + block(x - 1.6, x + 1.6, 10.95, 12.05, 4.8, 8.0, BRICK, 'bt') + block(x - 1.78, x + 1.78, 12.05, 12.30, 4.62, 8.18, STONE, '')
        out += turn((x, 12.30, 6.4), ((0.0, 2.40), (0.45, 1.86), (2.10, 0.0)) if near else ((0.0, 2.40), (2.10, 0.0)), GREEN, 4)
        if near:
            out += turn((x, 14.25, 6.4), ((0.0, 0.07), (0.25, 0.17), (0.55, 0.0)), STONE, 4)
    # stepped gable. The clock stopped at half past three, which is when British banks shut
    d0, d1, steps = S - 0.42, S + 0.02, [(-1.9, 12.0), (1.9, 12.0), (1.9, 12.70), (1.05, 12.70), (1.05, 13.50), (-1.05, 13.50), (-1.05, 12.70), (-1.9, 12.70)]
    out += F.shape(steps, d1, BRICK) + panel([F.P(u, y, d0) for u, y in steps], REAR, BRICK)
    for s in (-1, 1):
        out += F.cheek(1.9*s, 12.0, 12.70, d0, d1, BRICK, s > 0) + F.cheek(1.05*s, 12.70, 13.50, d0, d1, BRICK, s > 0)
        if near:
            x0, x1 = sorted((1.05*s, 2.02*s))
            out += block(x0, x1, 12.70, 12.86, 7.92 + d0, 8.08 + d1, STONE, 'l' if s > 0 else 'r')
    dial = lambda u, v, d: F.P(u, 12.78 + v, d)
    if near:
        out += block(-1.19, 1.19, 13.50, 13.68, 7.92 + d0, 8.08 + d1, STONE, '') + panel(disc(dial, 0.61, 12, d1 + 0.03), FRONT, STONE) + panel(disc(dial, 0.50, 10, d1 + 0.05), FRONT, GLOW)
        out += panel([dial(u, v, d1 + 0.07) for u, v in ((-0.022, 0.07), (0.022, 0.07), (0.022, -0.42), (-0.022, -0.42))], FRONT, INK)
        out += panel([dial(u, v, d1 + 0.085) for u, v in ((0.060, 0.045), (0.074, -0.009), (-0.264, -0.094), (-0.276, -0.052))], FRONT, INK)
    else:
        out += panel(disc(dial, 0.56, 8, d1 + 0.05), FRONT, GLOW)
    # three pitched skylights, their gables to the road
    z0, z1, e, h, w = -5.8, 6.4, 12.15, 13.95, 1.5
    for x in (-4.3, 0.0, 4.3):
        end = [(x - w, 11.0), (x + w, 11.0), (x + w, e), (x, h), (x - w, e)] if near else [(x - w, e), (x + w, e), (x, h)]
        out += panel([(u, y, z1) for u, y in end], FRONT, GREEN) + panel([(u, y, z0) for u, y in end], REAR, GREEN)
        for s in (-1, 1):
            up = (s*(h - e)/sqrt((h - e)**2 + w*w), w/sqrt((h - e)**2 + w*w), 0)
            out += panel([(x + s*w, 11.0, z0), (x + s*w, 11.0, z1), (x + s*w, e, z1), (x + s*w, e, z0)], (s, 0, 0), GREEN) + panel([(x + s*w, e, z0), (x + s*w, e, z1), (x, h, z1), (x, h, z0)], up, SKYLIGHT)
            if near:
                for k in range(4):
                    z = z0 + 0.09 + (z1 - z0 - 0.18)*k/3
                    out += panel([add(v, up, 0.04) for v in ((x + s*w, e, z - 0.08), (x + s*w, e, z + 0.08), (x, h, z + 0.08), (x, h, z - 0.08))], up, GREEN)
                out += panel([add(v, up, 0.05) for v in ((x + s*0.16, h - 0.16*(h - e)/w, z0), (x + s*0.16, h - 0.16*(h - e)/w, z1), (x, h, z1), (x, h, z0))], up, GREEN)
        if near:
            out += panel([(x - w + 0.34, e + 0.06, z1 + 0.03), (x + w - 0.34, e + 0.06, z1 + 0.03), (x, h - 0.32, z1 + 0.03)], FRONT, GLOW)
    send(a, out)


# ----------------------------------------------------------------------------
# chaffron, 1995. Cream precast, one round corner, and a staircase dressed for a party
# ----------------------------------------------------------------------------
PRE, PRE2, BLUE, ACCENT = ('wall', 'matte'), ('stone', 'matte'), ('door', 'paint'), ('paint', 'paint')
TEAL, TEAL2, GRANITE, GROOVE, OXIDE = (0x1E8686, 'paint'), (0x63BDB2, 'paint'), (0x4A4F54, 'matte'), (0xA79676, 'matte'), (0x6E2A22, 'paint')
ATRIUM, DRUM, ROOF2, BOARDS = (0x86B5AE, 'window'), (0x3A6266, 'window'), (0x8FA3AD, 'metal'), (0xB79468, 'matte')
CARPET = tuple((c, 'matte') for c in (0x9C2F35, 0x2F5D50, 0xD08A2E, 0x31477A, 0xC9B89A, 0x7B3F6B, 0xB5522F, 0x557C86))


class Run:
    """A wall that turns corners: plan points, each with the way it looks. Strips swept along it stay mitred all the way round."""
    def __init__(self, pts):
        self.pts = pts

    def at(self, i, y, d):
        (x, z), (e0, e1) = self.pts[i]
        return (x + e0*d, y, z + e1*d)

    def way(self, i):
        (e0, e1), (g0, g1) = self.pts[i][1], self.pts[i + 1][1]
        return ((e0 + g0)/2, 0, (e1 + g1)/2)

    def sweep(self, y0, d0, y1, d1, key, segs=None):
        """One strip from (y0, d0) to (y1, d1), outside on the right going up."""
        out = []
        for i in (range(len(self.pts) - 1) if segs is None else segs):
            w = self.way(i)
            out += panel([self.at(i, y0, d0), self.at(i + 1, y0, d0), self.at(i + 1, y1, d1), self.at(i, y1, d1)], (w[0]*(y1 - y0), d0 - d1, w[2]*(y1 - y0)), key)
        return out

    def post(self, i, f, w, y0, y1, d, key, d0=None):
        """Upright strip w wide, f of the way along segment i. Given d0 it has sides going back to there."""
        span = sub(self.at(i + 1, 0, d), self.at(i, 0, d))
        h = w/2/sqrt(dot(span, span))
        at = lambda t, y, e: tuple(u + (v - u)*t for u, v in zip(self.at(i, y, e), self.at(i + 1, y, e)))
        out = panel([at(f - h, y0, d), at(f + h, y0, d), at(f + h, y1, d), at(f - h, y1, d)], self.way(i), key)
        for s in (() if d0 is None else (-1, 1)):
            out += panel([at(f + s*h, y0, d0), at(f + s*h, y0, d), at(f + s*h, y1, d), at(f + s*h, y1, d0)], tuple(s*k for k in span), key)
        return out


def porthole(W, u, y, r, lod, rim, glass):
    n = 6 if lod else 10
    at = lambda e, k: (u + e*cos(tau*(k + 0.5)/n), y + e*sin(tau*(k + 0.5)/n))
    out = W.shape([at(r + 0.05, k) for k in range(n)], 0.025, glass)
    for k in range(0 if lod else n):
        out += panel([W.P(*at(r, k), 0.10), W.P(*at(r, k + 1), 0.10), W.P(*at(r + 0.16, k + 1), 0.0), W.P(*at(r + 0.16, k), 0.0)], W.way, rim)
    return out


def chaffron(a, lod):
    a.asset('chaffron', lod)
    near, n, q, out = lod == 0, (5, 3, 2)[lod], (10, 6, 4)[lod], signband(OXIDE, 0.06 if lod < 2 else 0.0, lod)
    bend = [((-7.4 - 2.6*cos(pi/2*k/n), 5.4 + 2.6*sin(pi/2*k/n)), (-cos(pi/2*k/n), sin(pi/2*k/n))) for k in range(n + 1)]
    # the skin: +X flank is segment 0, back 1, -X flank 2, the round corner 3 to n + 2, front n + 3
    skin = Run([((10, 4.65), (1, 0)), ((10, -8), (1, -1)), ((-10, -8), (-1, -1))] + bend + [((6.55, 8), (0, 1))])
    ring = lambda r: [(-2.0 + r*cos(pi*k/q), 12.0 + r*sin(pi*k/q)) for k in range(q + 1)]
    inner, outer, C = ring(2.55), ring(2.85), (7.95, 0, 5.95)
    for k in range(q):                                                                          # barrel vault running back from the middle bay
        (x0, y0), (x1, y1) = outer[k], outer[k + 1]
        out += panel([(x0, y0, 8.36), (x1, y1, 8.36), (x1, y1, -1.2), (x0, y0, -1.2)], (x0 + x1 + 4.0, y0 + y1 - 24.0, 0), SKYLIGHT if abs(k + 0.5 - q/2) < 0.22*q else ROOF2)
    out += F.shape(inner if lod < 2 else outer, 0.24, GLOW) + F.flat(-4.55, 0.55, 4.42, 12.0, 0.24, ATRIUM)
    if lod == 2:
        side = (0, 2, 3, 4, 5)
        out += skin.sweep(-1.35, 0.0, 12.0, 0.0, PRE) + skin.sweep(0.34, 0.05, 2.70, 0.05, GLOW, (3, 4, 5)) + skin.sweep(2.70, 0.06, 3.93, 0.06, TEAL, side) + skin.sweep(4.95, 0.05, 6.55, 0.05, OFFICE) + skin.sweep(8.05, 0.05, 9.65, 0.05, OFFICE, side)
        out += panel([skin.at(i, 12.0, 0.0) for i in range(7)] + [(6.55, 12.0, 4.65)], UP, DECK) + turn(C, ((-1.35, 2.0), (13.35, 2.0)), DRUM, 6) + turn(C, ((13.35, 2.44), (14.72, 0.0)), ACCENT, 6)
        out += panel([(6.55, -1.35, 7.3), (6.55, -1.35, 8.1), (6.55, 12.6, 8.1), (6.55, 12.6, 7.3)], RIGHT, ACCENT) + panel([(9.3, -1.35, 4.65), (10.1, -1.35, 4.65), (10.1, 12.6, 4.65), (9.3, 12.6, 4.65)], FRONT, ACCENT)
        send(a, out)
        return
    # everything above the shop, one profile taken right round: mosaic fascia, band, two ribbons of glass, coved coping
    for step in (((2.70, 0.06, 3.93, 0.06, TEAL), (3.93, 0.06, 3.93, 0.16, PRE2), (3.93, 0.16, 4.15, 0.16, PRE2), (4.15, 0.16, 4.27, 0.0, PRE2), (4.27, 0.0, 4.95, 0.0, PRE), (4.95, 0.0, 4.95, -0.22, PRE2),
                  (4.95, -0.22, 6.55, -0.22, OFFICE), (6.55, -0.22, 6.55, 0.0, PRE), (6.55, 0.0, 8.05, 0.0, PRE), (8.05, 0.0, 8.05, -0.22, PRE2), (8.05, -0.22, 9.65, -0.22, OFFICE), (9.65, -0.22, 9.65, 0.0, PRE),
                  (9.65, 0.0, 11.40, 0.0, PRE), (11.40, 0.0, 11.62, 0.17, PRE2), (11.62, 0.17, 11.88, 0.17, PRE2), (11.88, 0.17, 12.0, 0.05, PRE2)) if near else
                 ((2.70, 0.06, 3.93, 0.06, TEAL), (3.93, 0.06, 4.95, 0.0, PRE), (4.95, 0.0, 6.55, 0.0, OFFICE), (6.55, 0.0, 8.05, 0.0, PRE), (8.05, 0.0, 9.65, 0.0, OFFICE), (9.65, 0.0, 11.45, 0.0, PRE), (11.45, 0.0, 12.0, 0.14, PRE2))):
        out += skin.sweep(*step)
    out += panel([skin.at(i, 12.0, 0.05 if near else 0.14) for i in range(n + 5)] + [(6.55, 12.0, 4.65)], UP, DECK)
    along = lambda x: (x + 7.4)/13.95
    piers = [(n + 3, along(x), 0.95) for x in (-5.75, 1.45, 3.45, 5.45)] + [(i, 0.5, 0.46) for i in range(3, n + 3, 2 if near else 1)] + [(i, (k + 0.5)/5, 0.95) for i in (0, 2) for k in range(5)]
    for i, f, w in piers + ([(1, (k + 0.5)/6, 0.95) for k in range(6)] if near else []):
        out += skin.post(i, f, w, 8.05, 9.65, 0.0 if near else 0.03, PRE, -0.22 if near else None)
    shades = (Run([((-10, -7.6), (-1, 0))] + bend + [((-4.85, 8), (0, 1))]), Run([((0.85, 8), (0, 1)), ((6.52, 8), (0, 1))]), Run([((10, 4.52), (1, 0)), ((10, -7.6), (1, 0))]))
    for run in shades:                                                                          # blue sunshade over the first floor
        for step in ((6.60, 0.0, 6.60, 0.30, BLUE), (6.60, 0.30, 6.68, 0.30, BLUE), (6.68, 0.30, 6.68, 0.0, BLUE)) if near else ((6.46, 0.30, 6.70, 0.0, BLUE),):
            out += run.sweep(*step)
    if near:
        out += skin.sweep(2.70, 0.0, 2.70, 0.06, PRE2, (0, 1, 2)) + skin.sweep(7.32, 0.015, 7.36, 0.015, GROOVE)
        for i, f in [(n + 3, along(x)) for x in (-6.2, 1.9, 3.1, 4.3, 5.5)] + [(i, 0.5) for i in range(3, n + 3)] + [(i, (k + 0.5)/7) for i in (0, 2) for k in range(7)] + [(1, (k + 0.5)/9) for k in range(9)]:
            out += skin.post(i, f, 0.06, 4.95, 6.55, -0.19, BLUE)
        for i, f in [(n + 3, along(x)) for x in (-5.75, 1.45, 3.45)] + [(i, (k + 0.5)/5) for i in (0, 2) for k in range(4)] + [(1, (k + 0.5)/6) for k in range(5)]:
            out += skin.post(i, f, 0.035, 6.72, 8.05, 0.015, GROOVE) + skin.post(i, f, 0.035, 9.65, 11.40, 0.015, GROOVE)
        for i in range(3, n + 3):
            out += skin.post(i, 0.25, 0.36, 3.30, 3.62, 0.08, TEAL2) + skin.post(i, 0.75, 0.36, 2.98, 3.30, 0.08, TEAL2)
    # the stair drum in its corner: two bright blade walls, mosaic ring, lit string winding up behind blue fins, pointed hat
    m = 8 if near else 5
    drum = Run([((7.95 + 2.0*sin(pi*(k/m - 0.25)), 5.95 + 2.0*cos(pi*(k/m - 0.25))), (sin(pi*(k/m - 0.25)), cos(pi*(k/m - 0.25)))) for k in range(m + 1)])
    out += block(6.46, 6.78, -1.35, 12.9, 7.34, 8.18, ACCENT, 'b' if near else 'bk') + block(9.20, 10.18, -1.35, 12.9, 4.50, 4.80, ACCENT, 'b' if near else 'bkl')
    for step in (((-1.35, 0.05, 0.24, 0.05, GRANITE), (0.24, 0.05, 0.32, -0.04, GRANITE)) if near else ((-1.35, 0.05, 0.32, -0.04, GRANITE),)) + ((0.32, -0.04, 2.70, -0.04, GLOW), (2.70, -0.04, 2.70, 0.36, PALE), (2.70, 0.36, 3.93, 0.36, TEAL), (3.93, 0.36, 4.15, -0.04, PRE2), (4.15, -0.04, 13.35, -0.04, DRUM)):
        out += drum.sweep(*step)
    out += turn(C, ((12.0, 1.96), (13.35, 1.96)), DRUM, m, 0.75*pi, 1.75*pi) + turn(C, ((13.35, 1.90), (13.35, 2.44), (13.62, 2.44), (14.72, 0.0)), lambda i, k: (BLUE, BLUE, ACCENT)[i], 12 if near else 8)
    for j in range(3):
        for k in range(m):
            y, rise = 4.55 + 3.1*j + 1.55*k/m, 1.55/m
            out += panel([drum.at(k, y, 0.0), drum.at(k + 1, y + rise, 0.0), drum.at(k + 1, y + rise + 0.30, 0.0), drum.at(k, y + 0.30, 0.0)], drum.way(k), GLOW)
    for k in range(1, m):
        e0, e1 = drum.pts[k][1]
        fin = lambda y, d, s: add(drum.at(k, y, d), (e1, 0, -e0), 0.035*s)
        out += panel([fin(4.0, 0.22, -1), fin(4.0, 0.22, 1), fin(13.35, 0.22, 1), fin(13.35, 0.22, -1)], (e0, 0, e1), BLUE)
        for s in ((-1, 1) if near else ()):
            out += panel([fin(4.0, -0.06, s), fin(4.0, 0.22, s), fin(13.35, 0.22, s), fin(13.35, -0.06, s)], (e1*s, 0, -e0*s), BLUE)
    if near:
        out += turn((7.95, 14.62, 5.95), ((0.0, 0.07), (0.17, 0.18), (0.36, 0.0)), BLUE, 6) + drum.sweep(0.32, 0.0, 2.36, 0.0, DOOR, (3, 4))
        out += drum.post(3, 0.45, 0.42, 0.62, 2.12, 0.02, COOL) + drum.post(4, 0.55, 0.42, 0.62, 2.12, 0.02, COOL) + drum.post(3, 0.92, 0.05, 0.92, 1.48, 0.05, ZINC) + drum.post(4, 0.08, 0.05, 0.92, 1.48, 0.05, ZINC)
        for k in range(m):
            out += drum.post(k, 0.25, 0.40, 3.30, 3.62, 0.38, TEAL2) + drum.post(k, 0.75, 0.40, 2.98, 3.30, 0.38, TEAL2) + (drum.post(k, 0.5, 0.06, 0.32, 2.70, -0.01, BLUE) if k not in (3, 4) else [])
    # the glazed bay over the entrance, coming up through the parapet into the end of the vault
    out += F.band(-4.85, 0.85, 4.15, 4.42, 0.0, 0.36, BLUE, '||', top=near) + F.fin(-4.70, 0.30, 4.42, 12.0, 0.0, 0.36, BLUE) + F.fin(0.70, 0.30, 4.42, 12.0, 0.0, 0.36, BLUE) + panel([(x, y, -1.2) for x, y in outer], REAR, PRE)
    for k in range(q):
        i0, i1 = inner[k], inner[k + 1]
        out += F.shape([i0, i1, outer[k + 1], outer[k]], 0.36, BLUE)
        if near:
            out += panel([F.P(*i0, 0.24), F.P(*i1, 0.24), F.P(*i1, 0.36), F.P(*i0, 0.36)], (-4.0 - i0[0] - i1[0], 24.0 - i0[1] - i1[1], 0), BLUE)
    for u in (-1.35, 0.0, 1.35):
        y = 12.0 + sqrt(2.53**2 - u*u)
        out += F.fin(-2.0 + u, 0.08, 4.42, y, 0.24, 0.33, BLUE) if near else F.flat(-2.05 + u, -1.95 + u, 4.42, y, 0.30, BLUE)
    for y0, y1 in ((7.15, 7.60), (10.25, 10.55)):
        out += F.band(-4.55, 0.55, y0, y1, 0.24, 0.30, TEAL, '..', top=False) if near else F.flat(-4.55, 0.55, y0, y1, 0.27, TEAL)
    # carpet shop: a window that goes round the corner, another beside the drum, a way in between them
    for run, back in ((Run([((-10, 2.4), (-1, 0))] + bend + [((-3.5, 8), (0, 1))]), GLOW), (Run([((-0.5, 8), (0, 1)), ((6.55, 8), (0, 1))]), COOL)):
        for step in (((-1.35, 0.06, 0.24, 0.06, GRANITE), (0.24, 0.06, 0.34, -0.04, GRANITE)) if near else ((-1.35, 0.06, 0.34, -0.04, GRANITE),)) + ((0.34, -0.04, 0.34, -1.10, BOARDS), (0.34, -1.10, 2.70, -1.10, back), (2.70, -1.10, 2.70, 0.06, PALE)):
            out += run.sweep(*step)
        if near:
            for i in range(len(run.pts) - 1):
                for f in ((0.14, 0.40, 0.67, 0.90) if len(run.pts) == 2 else (0.5,)):
                    out += run.post(i, f, 0.045, 0.34, 2.70, -0.05, STEEL)
    out += F.cheek(-3.5, 0.06, 2.70, -1.30, 0.06, PRE2, False) + F.cheek(-0.5, 0.06, 2.70, -1.30, 0.06, PRE2)
    out += F.flat(-3.5, -0.5, -1.35, 0.06, 0.06, GRANITE) + F.shelf(-3.5, -0.5, 0.06, -1.30, 0.06, PAVE) + F.shelf(-3.5, -0.5, 2.70, -1.30, 0.06, PALE, False) + F.flat(-3.5, -0.5, 0.06, 2.70, -1.30, GLOW)
    out += F.cheek(-3.5, 0.06, 2.70, -1.30, 0.06, ATRIUM) + F.cheek(-0.5, 0.06, 2.70, -1.30, 0.06, ATRIUM, False)
    out += F.fin(-3.35, 0.30, 0.06, 2.70, -0.12, 0.17, ACCENT) + F.fin(-0.65, 0.30, 0.06, 2.70, -0.12, 0.17, ACCENT) + F.band(-3.2, -0.8, 2.40, 2.70, -0.12, 0.17, ACCENT, '..', top=False)
    for x, z in ((1.3, 7.72), (5.1, 7.72), (-9.04, 7.04), (3.2, 7.72), (-4.15, 7.72), (-9.72, 4.1))[:6 if near else 3]:
        out += turn((x, 0, z), ((0.34, 0.16), (2.70, 0.16)), BLUE, 8) if near else turn((x, 0, z), ((0.34, 0.21), (2.70, 0.21)), BLUE, 4)
    rolls = [(4.35, 7.22, 1.9, 0), (4.80, 7.05, 2.1, 0), (5.25, 7.22, 1.7, 0), (5.70, 7.05, 2.0, 0), (6.14, 7.22, 1.8, 0), (-0.05, 7.18, 1.9, 0), (0.42, 7.02, 2.1, 0), (-6.55, 7.12, 1.8, 0), (-7.00, 7.00, 2.05, 0)]
    rolls += [(-7.4 - 1.75*cos(t), 5.4 + 1.75*sin(t), h, t - pi/2) for t, h in ((1.12, 1.7), (0.78, 2.1), (0.44, 1.8))] + [(-9.12, 4.55, 2.0, -pi/2), (-9.02, 3.20, 1.75, -pi/2)]
    for k, (x, z, h, t) in enumerate(rolls):                                                    # carpet stood on end
        if near or k % 2 == 0:
            out += turn((x, 0.34, z), ((0.0, 0.19), (h, 0.19)), CARPET[(3*k + 1) % 8], 4 if near else 1, t - pi/2, t + pi/2)
    out += F.flat(1.05, 2.25, 0.85, 2.45, -1.07, CARPET[0]) + F.flat(2.55, 3.75, 0.85, 2.45, -1.07, CARPET[1])
    if near:
        out += L.cheek(2.4, 0.34, 2.70, -1.10, 0.0, PRE2) + F.cheek(6.50, 0.34, 2.70, -1.10, -0.60, PRE2, False) + F.flat(-3.5, -0.5, 2.24, 2.36, -1.25, BLUE)
        for x in (-3.42, -2.72, -2.0, -1.28, -0.58):
            out += F.flat(x - 0.035, x + 0.035, 0.06, 2.34, -1.265, BLUE)
        out += F.flat(1.2, 2.1, 1.0, 2.3, -1.05, CARPET[4]) + lozenge(F, 1.65, 1.65, 0.34, 0.52, -1.03, CARPET[3]) + block(2.35, 3.55, 0.34, 0.86, 7.05, 7.52, CARPET[6], 'bk')
        for y in (1.05, 1.57, 2.09):
            out += F.flat(2.55, 3.75, y, y + 0.17, -1.05, CARPET[2])
        for y in (0.50, 0.68):
            out += F.flat(2.35, 3.55, y, y + 0.03, -0.46, CARPET[4])
        for r, c, d, key in ((0.82, 12, -1.07, CARPET[5]), (0.56, 10, -1.05, CARPET[2]), (0.24, 6, -1.03, CARPET[0])):
            out += panel(disc(lambda u, v, w: F.P(-5.45 + u, 1.52 + v, w), r, c, d), FRONT, key)
    # flanks at pavement level: portholes, vents, the fire exit
    for W, end, holes in ((R, 4.55, (3.0, 0.9, -1.2)), (L, 2.4, (0.9, -1.2))):
        out += W.band(-8, end, -1.35, 0.30, 0.0, 0.06, GRANITE, '|.', under=False) + W.flat(-8, end, 0.30, 2.70, 0.0, PRE)
        for z in holes:
            out += porthole(W, z, 1.52, 0.52, lod, BLUE, GLOW if W is R else COOL)
    if near:
        out += R.portal(-4.40, 0.92, 0.0, 2.06, 0.05, BLUE, DOOR) + R.lamp(-4.40, 2.36) + R.louvres(-7.50, -5.60, 1.30, 2.35, 0.0, 4, STEEL) + L.louvres(-7.20, -4.60, 1.30, 2.35, 0.0, 4, STEEL)
    else:
        out += R.flat(-4.90, -3.90, 0.0, 2.10, 0.08, DOOR)
    # the back: two goods doors, way out, plant grille, cat ladder to the roof
    if near:
        out += B.flat(-10, 10, -1.35, 0.0, 0.0, GRANITE) + B.goods(-6.30, 3.20, 2.27, 0.0, lod, STEEL) + B.goods(-2.30, 2.20, 2.27, 0.0, 1, STEEL)
        for x0, x1, y in ((-10, -7.9, 0.0), (-7.9, -4.7, 2.27), (-4.7, -3.4, 0.0), (-3.4, -1.2, 2.27), (-1.2, 10, 0.0)):
            out += B.flat(x0, x1, y, 2.70, 0.0, PRE)
        out += B.portal(0.60, 0.92, 0.0, 2.06, 0.0, BLUE, DOOR) + B.lamp(0.60, 2.36) + B.lamp(-4.05, 2.36) + B.louvres(2.40, 5.60, 0.80, 2.30, 0.0, 6, STEEL) + B.loading(-8.95, 1.50, 0.0, BLUE)
        out += B.band(1.60, 6.40, 2.96, 3.66, 0.06, 0.13, OXIDE, '||') + B.fin(9.72, 0.11, 0.0, 11.42, 0.0, 0.14, PRE2) + B.fin(-9.72, 0.11, 0.0, 11.42, 0.0, 0.14, PRE2)
        out += B.fin(7.16, 0.05, 0.35, 12.75, 0.0, 0.18, BLUE) + B.fin(7.64, 0.05, 0.35, 12.75, 0.0, 0.18, BLUE)
        for k in range(16):
            out += B.flat(7.18, 7.62, 0.60 + 0.78*k, 0.65 + 0.78*k, 0.175, STEEL)
        out += turn((4.3, 13.3, -4.0), ((0.0, 0.62), (0.34, 0.62), (0.44, 0.44)), lambda i, k: (ZINC, STEEL)[i], cap=True) + block(-8.6, -6.2, 12.0, 12.9, -5.0, -3.0, STEEL)
    else:
        out += B.flat(-10, 10, -1.35, 2.70, 0.0, PRE) + B.flat(-7.9, -4.7, 0.0, 2.27, 0.03, STEEL) + B.flat(-3.4, -1.2, 0.0, 2.27, 0.03, STEEL) + B.flat(0.10, 1.10, 0.0, 2.10, 0.03, DOOR) + B.flat(2.40, 5.60, 0.80, 2.30, 0.03, SOOT) + B.flat(1.60, 6.40, 2.96, 3.66, 0.13, OXIDE)
    out += block(2.6, 6.0, 12.0, 13.3, -5.6, -2.4, PRE2)
    send(a, out)


def create(a):
    for lod in (0, 1, 2):
        portway(a, lod)
        saxon(a, lod)
        chaffron(a, lod)
