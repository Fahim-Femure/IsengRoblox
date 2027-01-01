"""The body every member of a special band starts from (D75): people with a face, each with measures of their own.

Clothes are flat-sided and pointed, as if cut out of sheet; heads, hands and toes are round. Hair is one bold mass. Who
plays what should be clear from the outline alone (look_bands.py, "dark", shows just that).

A figure may have 150 parts (build.py stops at that): every one of them is moved in every frame.
"""
from kit import *

INK = Paint("#2B2A2E")
CHARCOAL, GRAPHITE, SLATE, SILVER = Paint("#2B2A2E"), Paint("#45434A"), Paint("#6E6A74"), Paint("#BDB8B1")
CREAM, SAND, OAK, WALNUT = Paint("#F3E7D1"), Paint("#D8C09C"), Paint("#B9844F"), Paint("#6F4429")
AMBER, TOMATO, MUSTARD, TEAL = Paint("#F2A33A"), Paint("#DE5A3E"), Paint("#E9C24A"), Paint("#2E8C86")
BRICK, INDIGO, CHALK = Paint("#A55642"), Paint("#3D3A5A"), Paint("#FAF6EF")
WHITE = Paint("#FFFFFF")
SKINS = {k: Paint(v) for k, v in {
    "fair": "#E9BA94", "tan": "#DDA47B", "olive": "#C98F63", "brown": "#9C6644", "deep": "#7A4D33", "dark": "#573828"}.items()}


class Body:
    """Measures in studs. `rig` is what client/world/Pose needs to know of them."""

    def __init__(self, hip=1.86, hips=0.42, knee=0.98, waist=2.1, shoulder=3.4, wide=1.08, elbow=2.68, wrist=2.0,
                 neck=3.78, head=(1.5, 1.5, 1.36), skin="tan", floats=0.0):
        self.hip, self.hips, self.knee, self.waist = hip, hips, knee, waist
        self.shoulder, self.wide, self.elbow, self.wrist, self.neck = shoulder, wide, elbow, wrist, neck
        self.head = head
        self.skin = SKINS[skin] if isinstance(skin, str) else skin
        self.floats = floats  # studs over the ground, for who has no feet
        self.face_y = neck + 0.1 + head[1] / 2  # the middle of the head
        self.face_f = head[2] / 2

    def rig(self):
        return " ".join(num(v) for v in (self.neck, self.waist, self.wide, self.shoulder, self.elbow, self.hips, self.hip, self.knee, self.floats))


def side(s):
    """s = 1: the figure's left, which is to the right of who looks at it."""
    return "Left" if s > 0 else "Right"


# ------------------------------------------------------------------ head
def skull(b, r=None, neck=0.3, ears=True, back=True, bald=False):
    """The head: a block whose upright edges and whose chin are round; flat on top, where the hair goes. Its first part is
    what the picture in a list is cut to. `back`: the chin is round behind as well; not needed
    under long hair. `bald`: and so is the top."""
    w, h, d = b.head
    top, low = b.face_y + h / 2, b.face_y - h / 2
    with limb("Head"):
        r = r or min(w, d) * 0.3
        u, f = w / 2 - r, d / 2 - r
        high = top - (r if bald else 0) - low - r
        mid = low + r + high / 2
        box(0, mid, 0, w, high, 2 * f, b.skin)
        box(0, mid, 0, 2 * u, high, d, b.skin)
        if bald:
            top -= r
            for s in (1, -1):
                for g in (1, -1):
                    ball(s * u, top, g * f, r, b.skin)
                cyl(s * u, top, 0, r, 2 * f, b.skin, "f")
                cyl(0, top, s * f, r, 2 * u, b.skin, "u")
            box(0, top + r / 2, 0, 2 * u, r, 2 * f, b.skin)
        for s in (1, -1):
            cyl(s * u, mid, f, r, high, b.skin)
            cyl(s * u, mid if back else mid - r / 2, -f, r, high if back else high + r, b.skin)
            ball(s * u, low + r, f, r, b.skin)
            cyl(s * u, low + r, 0, r, 2 * f, b.skin, "f")
            if back:
                ball(s * u, low + r, -f, r, b.skin)
        cyl(0, low + r, f, r, 2 * u, b.skin, "u")
        if back:
            cyl(0, low + r, -f, r, 2 * u, b.skin, "u")
        box(0, low + r / 2, 0 if back else -r / 2, 2 * u, r, 2 * f if back else 2 * f + r, b.skin)
        if neck:
            cyl(0, b.neck, 0, neck, 0.5, b.skin.dark(0.14))
        if ears:
            for s in (1, -1):
                egg(s * (w / 2 + 0.03), b.face_y - 0.06, -0.04, 0.2, 0.38, 0.3, b.skin.dark(0.06))


def cap(b, paint, front=0.3, back=-0.3, lift=0.1, out=0.07, sides=True, round_=0.34):
    """Hair, cut like a cap: down to `front` over the face and to `back` behind (from the middle of the head), `lift` higher
    than the skull."""
    w, h, d = b.head
    y = b.face_y
    with limb("Head"):
        r = min(w, d) * 0.3 + out
        high = h / 2 + lift - front
        soft(0, y + front + high / 2, 0, w + 2 * out, high, d + 2 * out, r, paint)
        if back < front:
            mid, long, f = y + (front + back) / 2, front - back + 0.02, d / 2 + out - r
            for s in (1, -1):
                cyl(s * (w / 2 + out - r), mid, -f, r, long, paint)
                if sides:
                    box(s * (w / 2 + out / 2), mid, -f / 2, out + 0.1, long, f + 0.1, paint)
            box(0, mid, -(d / 2 + out - r / 2), 2 * (w / 2 + out - r), long, r, paint)
        if round_:  # not flat on top
            egg(0, y + h / 2 + lift - 0.02, 0, (w + 2 * out) * 0.97, round_, (d + 2 * out) * 0.97, paint)


def eyes(b, apart=0.35, y=-0.02, size=(0.2, 0.34), tint=INK, white=False, lid=None, every=4.1, square=False):
    """Two eyes that blink. `white`: with the white of the eye around them. `lid`: how far they are closed, 0 to 1.
    `square`: out of pixels."""
    w, h = size
    f = b.face_f
    with limb("Head"):
        for s in (1, -1):
            u = s * apart
            if white:
                egg(u, b.face_y + y, f - 0.01, w * 1.8, h * 1.2, 0.08, WHITE)
            with live(f"blink {every}"):
                if square:
                    box(u, b.face_y + y, f, w, h, 0.08, tint)
                    box(u + w * 0.25, b.face_y + y + h * 0.25, f + 0.03, w * 0.5, h * 0.3, 0.08, WHITE)
                else:
                    egg(u, b.face_y + y, f + 0.01, w, h, 0.1, tint)
                    egg(u + w * 0.2, b.face_y + y + h * 0.22, f + 0.06, w * 0.38, h * 0.3, 0.04, WHITE)
            if lid:
                box(u, b.face_y + y + h * (0.62 - lid * 0.5), f + 0.04, w * (2.1 if white else 1.5), h * (0.2 + lid * 0.5), 0.1, b.skin.dark(0.1))


def brows(b, tint, apart=0.36, y=0.28, w=0.38, h=0.1, tilt=0, lift=0.0):
    """`tilt` in degrees: above 0 they come down to the nose. `lift`: one of them is higher by that."""
    with limb("Head"):
        for s in (1, -1):
            box(s * apart, b.face_y + y + (lift if s > 0 else 0), b.face_f + 0.03, w, h, 0.1, tint, (0, 0, s * tilt))


def nose(b, w=0.2, h=0.2, d=0.26, y=-0.2, tint=None):
    with limb("Head"):
        egg(0, b.face_y + y, b.face_f + 0.02, w, h, d, tint or b.skin.dark(0.12))


def mouth(b, kind="smile", y=-0.44, w=0.42, tint=None, u=0.0, f=None):
    tint = tint or Paint("#5B2A2A")
    f, y = (b.face_f - 0.02 if f is None else f), b.face_y + y
    with limb("Head"):
        if kind == "smile":
            box(u, y, f, w * 0.6, 0.06, 0.1, tint)
            for s in (1, -1):
                box(u + s * w * 0.4, y + 0.045, f, w * 0.28, 0.06, 0.1, tint, (0, 0, s * 32))
        elif kind == "grin":  # with teeth
            plate([(-w / 2, 0.1), (-w * 0.28, -0.1), (w * 0.28, -0.1), (w / 2, 0.1)], 0.1, tint, u, y, f)
            box(u, y + 0.055, f + 0.02, w * 0.74, 0.07, 0.1, WHITE)
        elif kind == "open":
            egg(u, y, f, w * 0.72, w * 0.66, 0.12, tint)
            egg(u, y - w * 0.15, f + 0.03, w * 0.44, w * 0.26, 0.1, Paint("#D9707A"))
        elif kind == "side":
            box(u + 0.03, y, f, w * 0.6, 0.06, 0.1, tint, (0, 0, 8))
            box(u + w * 0.38, y + 0.06, f, w * 0.22, 0.06, 0.1, tint, (0, 0, 46))
        else:  # flat
            box(u, y, f, w * 0.7, 0.06, 0.1, tint)


def cheeks(b, tint, apart=0.54, y=-0.26, size=0.26):
    with limb("Head"):
        for s in (1, -1):
            egg(s * apart, b.face_y + y, b.face_f - 0.05, size, size * 0.66, 0.1, tint)


# ------------------------------------------------------------------ body
def trunk(b, paint, chest=1.72, belt=1.28, deep=0.9, belt_paint=None, top=0.22):
    """From the waist to the shoulders: `chest` is how wide it is up there, `belt` down there."""
    high = b.shoulder + top
    with limb("UpperTorso"):
        taper(0, (b.waist + high) / 2, 0, high - b.waist, (belt, deep), (chest, deep), paint)
    with limb("LowerTorso"):
        box(0, b.waist - 0.08, 0, belt + 0.06, 0.36, deep + 0.06, belt_paint or paint.dark(0.3))


def arm(b, s, sleeve, hand=None, up=(0.62, 0.58), low=(0.56, 0.62), cuff=None, bare=False, glove=1.0, deep=None, cap=True, upper=None):
    """`up` and `low`: how wide the upper and the lower sleeve are at their top and bottom. `bare`: skin below the elbow;
    `upper`: another paint above it."""
    hand = hand or b.skin
    below = b.skin if bare else sleeve
    x = s * b.wide
    d = deep or up[0]
    with limb(side(s) + "UpperArm"):
        long = b.shoulder - b.elbow
        if cap:
            cyl(x, b.shoulder, 0, up[0] / 2, d - 0.03, upper or sleeve, "f")
        taper(x, b.shoulder - long / 2 - 0.04, 0, long + 0.08, (up[1], d), (up[0], d), upper or sleeve)
    with limb(side(s) + "LowerArm"):
        long = b.elbow - b.wrist
        d = deep or max(low)
        cyl(x, b.elbow, 0, min(low[0], d) * 0.48, low[0] * 0.98, below, "u")
        taper(x, b.elbow - long / 2, 0, long, (low[1], d), (low[0], d), below)
        if cuff:
            box(x, b.wrist + 0.07, 0, low[1] + 0.12, 0.2, d + 0.12, cuff)
    with limb(side(s) + "Hand"):
        k = glove
        cyl(x, b.wrist - 0.16 * k, 0, 0.27 * k, 0.4 * k, hand, "u")
        box(x, b.wrist - 0.06 * k, 0, 0.4 * k, 0.3 * k, 0.46 * k, hand)
        egg(x - s * 0.1 * k, b.wrist - 0.14 * k, 0.27 * k, 0.2 * k, 0.36 * k, 0.24 * k, hand, (16, 0, 0))  # the thumb, in front


def sticks(b, paint, tip=None, glove=1.0):
    """What a drummer has in both hands, pointing forward and up."""
    for s in (1, -1):
        x, y = s * b.wide, b.wrist - 0.16 * glove
        with limb(side(s) + "Hand"):
            rod((x, y - 0.12, -0.3), (x - s * 0.1, y + 0.5, 1.24), 0.05, paint)
            ball(x - s * 0.1, y + 0.51, 1.26, 0.085, tip or paint)


def leg(b, s, paint, up=(0.76, 0.66), low=(0.62, 0.66), hem=None, foot=0.34):
    """`up` and `low`: how wide the trousers are at their top and bottom, above and below the knee."""
    x = s * b.hips
    with limb(side(s) + "UpperLeg"):
        long = b.hip - b.knee
        taper(x, b.hip - long / 2 + 0.04, 0, long + 0.16, (up[1], up[0]), (up[0], up[0]), paint)
    with limb(side(s) + "LowerLeg"):
        long = b.knee - foot
        taper(x, foot + long / 2 + 0.03, 0, long + 0.06, (low[1], max(low)), (low[0], max(low)), paint)
        if hem:
            box(x, foot + 0.1, 0, low[1] + 0.08, 0.16, max(low) + 0.08, hem)


def toecap(x, y, f, w, h, long, paint):
    """A block with a round front."""
    r = w / 2
    box(x, y, f - r / 2, w, h, long - r, paint)
    cyl(x, y, f + long / 2 - r, r, h, paint)


def boot(b, s, paint, sole=CHARCOAL, size=1.0, high=0.62, toe=None, lift=0.0):
    """A heavy boot with a round toe. `high`: how far up it goes; `lift`: a thicker sole."""
    x, k = s * b.hips, size
    with limb(side(s) + "Foot"):
        h = 0.15 + lift
        toecap(x, h / 2, 0.14 * k, 0.76 * k, h, 1.18 * k, sole)
        toecap(x, h + 0.16, 0.14 * k, 0.66 * k, 0.32, 1.04 * k, toe or paint)
        if high > 0.4:
            box(x, (h + high) / 2 + 0.06, -0.08, 0.62 * k, high - h, 0.64 * k, paint)


def skirt(b, y0, y1, low, high, paint, n=8, hem=None, squash=0.8, limb_="LowerTorso", other=None, start=0.0, thick=0.1):
    """Cloth panels round the hips: `low` and `high` are how far out they are at the bottom and the top."""
    with limb(limb_):
        wide = 2 * math.tan(math.pi / n)
        for i in range(n):
            a = math.radians(start + 360 / n * (i + 0.5))
            p, q = (math.sin(a) * high, y1, math.cos(a) * high * squash), (math.sin(a) * low, y0, math.cos(a) * low * squash)
            across = unit((math.cos(a), 0, -math.sin(a) * squash))
            tint = other if other and i % 2 else paint
            a0, a1 = add(q, mul(across, -low * wide / 2)), add(q, mul(across, low * wide / 2))
            b0, b1 = add(p, mul(across, -high * wide / 2)), add(p, mul(across, high * wide / 2))
            if high > 0.06:
                # a strip as wide as the top, and a ramp on each side of it
                bar(p, q, high * wide, thick, tint, up=unit(cross(sub(q, p), across)))
                corner(add(q, mul(across, -high * wide / 2)), b0, a0, thick, tint)
                corner(add(q, mul(across, high * wide / 2)), b1, a1, thick, tint)
            else:
                triangle(a0, a1, p, thick, tint)
            if hem:
                bar(a0, a1, 0.14, 0.14, hem, up=unit(sub(p, q)), over=0.02)


def tiers(b, steps, paint, trim, limb_="LowerTorso"):
    """A long skirt in round steps: (radius, its top, its bottom, how clear) for each, from the waist down."""
    with limb(limb_):
        for r, high, low, clear in steps:
            cyl(0, (high + low) / 2, 0, r, high - low, paint.faded(clear))
            cyl(0, low + 0.04, 0, r + 0.05, 0.08, trim.faded(clear))


def mist(points, paint, limb_="LowerTorso", beat=2.9):
    """What a ghost has for legs: a tail that fades. `points`: (u, y, f, width, height, how clear)."""
    with limb(limb_):
        for k, (u, y, f, w, h, clear) in enumerate(points):
            with live(f"bob {0.03 * (k + 1):.2f} 0 {-0.05 * (k + 1):.2f}  {beat} {0.5 * k:.1f}"):
                egg(u, y, f, w, h, w * 0.8, paint.faded(clear))
