"""The Unwriter over the page, in parts (0.15.0): the black with its rays, ten heads and five places for each hand. Each part that
stands on the rays is two pictures, what it blackens (m) and what it whites out (w); the game puts them together (src/unwriter.lua)."""
import math, random
import cv2, numpy as np
from kin13 import _edge, _rays, _unw, _down, HAND

Z = 4
W, H, CX, CY = 480, 172, 240, 96                                 # the top of the page; the face stands at CX, CY
# turn: -1 left to 1 right; nod: -1 down to 1 up; tilt in degrees; at: where the head is; k: how near; look: where the lights in
# its eyes are, -1 to 1 each way; lid: how wide the eyes stand open; jaw: 0 shut, 1 hanging, 1.3 wide
HEADS = {
    'a': dict(look=(0, 0)),
    'b': dict(turn=-.9, look=(-1, .1), at=(-5, 0)),
    'c': dict(tilt=15, look=(.3, .2), jaw=.45, at=(7, 2), lid=1.05),
    'd': dict(turn=.9, look=(1, .1), at=(5, 0)),
    'e': dict(nod=-.9, look=(0, -.3), lid=.72, jaw=.12, at=(0, 4), k=1.05),
    'f': dict(tilt=-17, look=(-.5, .9), jaw=1.25, at=(-8, 2), lid=1.1),
    'g': dict(turn=-.75, tilt=9, look=(1, -.1), jaw=.3, at=(-3, 1), lid=.85),
    'h': dict(nod=.85, look=(0, 1), jaw=1.35, lid=1.0, at=(0, 2)),
    'i': dict(turn=.8, tilt=-10, look=(.4, 1), jaw=.7, at=(6, 3)),
    'j': dict(turn=.35, nod=-.45, look=(-1, .8), jaw=.1, lid=.9, at=(2, 3)),
}
HEAD_AT, HEAD_SIZE = (176, 36), (128, 120)

def _turner(turn=0, nod=0, tilt=0, at=(0, 0), k=1.0, **_):
    ya, pi = math.radians(32) * turn, math.radians(24) * nod; cy, sy, cp, sp = math.cos(ya), math.sin(ya), math.cos(pi), math.sin(pi)
    ro = math.radians(tilt); cr, sr = math.cos(ro), math.sin(ro)
    def place(x, y):                                             # tilted about the jaw, then put in its place
        y -= 14; x, y = x * cr - y * sr, x * sr + y * cr; return CX + at[0] + x * k, CY + at[1] + 14 + y * k
    def face(a, b, out=0):                                       # a point on the front of the skull
        z = 25 * math.sqrt(max(.03, 1 - min(1, abs(a) / 27) ** 2)) * (1 - .22 * max(0, abs(b + 4) / 50)) + out + max(0, b - 10) * .10
        x, q = a * cy + z * sy, z * cy - a * sy
        return place(x, b * cp - q * sp)
    def rim(a, b):                                               # a point on its outline
        s = turn * (2 + 5.5 * max(0, min(1, (b + 30) / 70)))
        if a * turn > 0: a = a * (1 - .10 * abs(turn) * (1 if b < 8 else .2))                                  # the far side is flatter
        else: a = a * (1 + .05 * abs(turn) * (1 if b < 8 else 0))
        y = b * (1 - .08 * abs(nod)) + (3 * -nod if b < 0 else 5 * -nod)
        return place(a + s, y)
    return face, rim, place

def head(n):
    o = dict(HEADS[n]); look, lid, jaw = o.pop('look', (0, 0)), o.pop('lid', 1.0), o.pop('jaw', 1.0); F, R, P = _turner(**o)
    M = np.zeros((H * Z, W * Z), np.uint8); B = M.copy()
    f = lambda Q: np.array([[int(a * Z), int(b * Z)] for a, b in Q], np.int32)
    face = lambda Q, out=0: f([F(a, b, out) for a, b in Q])
    white = lambda q: cv2.fillPoly(B, [q], 255); black = lambda q: cv2.fillPoly(B, [q], 0)
    cv2.fillPoly(M, [f([R(a, b) for a, b in ((-40, 4), (-31, -27), (-14, -46), (0, -54), (14, -46), (31, -27), (40, 4))] + [(CX + 38, 138), (CX + 30, 143), (CX + 12, 147), (CX - 12, 147), (CX - 30, 143), (CX - 38, 138)])], 255)
    low = 47 - (1 - min(1, jaw)) * 9 + max(0, jaw - 1) * 14        # the chin comes up as the jaw shuts
    white(f([R(a, b) for a, b in ((-21, -21), (-10, -36), (10, -36), (21, -21), (23, -3), (17, 12), (13, low - 13), (6, low), (-6, low), (-13, low - 13), (-17, 12), (-23, -3))]))
    for s in (-1, 1):
        q = lambda Q, out=0: face([(s * a, b) for a, b in Q], out)
        m_ = -6; e = lambda Q: [(a, m_ + (b - m_) * lid) for a, b in Q]
        black(q(e([(2.4, -2), (8, -15), (18, -19), (20.4, -6), (13, 6), (5, 5)])))                          # an eye: a hole under a slanting brow
        black(q([(14, 2), (13.4, 24), (11.6, 31), (10, 24), (9.4, 3)])); black(q([(7.4, 2), (6.4, 15), (5.2, 2)]))
        gx, gy = look; u, v = s * 11.6 + gx * 4.6 * (1 if gx * s > 0 else .95), -7.4 + gy * (5.6 if gy > 0 else 5.0) * lid  # the light in it looks somewhere
        cx_, cy_ = F(u, v, -3); cv2.ellipse(B, (int(cx_ * Z), int(cy_ * Z)), (int(2.0 * Z), int(2.5 * Z)), 0, 0, 360, 255, -1)
        white(q([(1, -3), (2.6, 7), (1, 9)], 2)); black(q([(.6, 4), (3.4, 10.5), (1.6, 11.5)], 3))          # nose
        black(q([(22, -14), (18, -11), (20.5, -4)]))
    if jaw > .2:                                                 # the mouth, open as far as the jaw hangs
        t, d = 17, 40 - (1 - min(1, jaw)) * 11 + max(0, jaw - 1) * 14; w = 10.5 - max(0, jaw - 1) * 3
        black(face([(-w, t), (-4, t - 2), (4, t - 2), (w, t), (w - 1, t + (d - t) * .62), (5, d), (-5, d), (-w + 1, t + (d - t) * .62)]))
        g = min(1, .35 + .65 * jaw)
        for x, a, b in ((-7.6, 15.6, 23), (-4, 14.6, 25.5), (-.2, 14.6, 23.5), (3.8, 14.8, 26), (7.4, 15.6, 22.5)): white(face([(x - 1.5, a), (x + 1.5, a), (x + .2, a + (b - a) * g)]))
        for x, a, b in ((-5.6, -1, 7), (-1.8, 1, 7.5), (2.2, 1, 9.5), (5.8, -1, 6)): white(face([(x - 1.4, d + a), (x + 1.4, d + a), (x, d - b * g)]))
    else:                                                        # or shut, and grinning with every tooth
        black(face([(-14, 13), (-8, 18), (0, 19.5), (8, 18), (14, 13), (12, 22), (6, 27), (0, 28), (-6, 27), (-12, 22)]))
        for i in range(7):
            x = -9.6 + i * 3.2; c = 1.2 - abs(x) * .22; white(face([(x - 1.25, 18.2 + c), (x + 1.25, 18.2 + c), (x + .3, 22.8 + c)])); white(face([(x + .35, 25.8 + c * 1.4), (x + 2.85, 25.8 + c * 1.4), (x + 1.6, 21.6 + c)] if i < 6 else [(x, 24), (x, 24), (x, 24)]))
    return M, cv2.min(B, M)

# Hands. Every one shows four fingers. Each is given for the left side; the right hand is its mirror picture, so the same name on
# both sides is a pair. over: fingers hooked over the edge of the black, as (middle, top, tip, lean of the tip) from the middle of the page
# up: a hand out of the dark beside the head, all bones: the wrist, the angle of the middle, the spread, the four lengths and how
# far each joint bends (minus: toward the head)
HANDS = {
    'a': ('over', [(71, 114, 160, -4), (86, 106, 169, -1), (101, 106, 168, 2), (116, 117, 160, 6)]),        # holding on to the edge
    'b': ('over', [(112, 121, 151, 5), (127, 117, 158, 1), (142, 117, 155, -1), (157, 121, 150, -5)]),      # farther out, reaching for the lanes
    'c': ('over', [(56, 121, 158, -6), (71, 115, 166, -2), (86, 114, 166, 1), (101, 121, 159, 7)]),         # closer in, toward the chin
    'd': ('up', (81, 133, -93, 19, (34, 41, 39, 30), (-4, -10))),                                            # raised, every finger spread
    'e': ('over', [(72, 106, 151, 3), (87, 102, 169, -1), (101, 112, 156, 2), (117, 117, 170, 8)]),         # drumming: two up, two down
    'f': ('up', (83, 133, -87, 14, (36, 42, 40, 34), (-34, -56))),                                           # a claw
}
HAND_BOX = {'over': (78, 84), 'up': (88, 96)}
def hand(n, side):
    kind, D_ = HANDS[n]; M = np.zeros((H * Z, W * Z), np.uint8); B = M.copy(); E = M.copy()
    f = lambda Q: np.array([[int(a * Z), int(b * Z)] for a, b in Q], np.int32); X = lambda x: CX + side * x
    def strip(C, ws, pen=1.9):
        """a shape along the points C, as wide as ws, with its outline"""
        L, R = [], []
        for i, (x, y) in enumerate(C):
            a, b = C[max(0, i - 1)], C[min(len(C) - 1, i + 1)]; dx, dy = b[0] - a[0], b[1] - a[1]; g = math.hypot(dx, dy) or 1; L.append((x - dy / g * ws[i], y + dx / g * ws[i])); R.append((x + dy / g * ws[i], y - dx / g * ws[i]))
        P = f([(X(a), b) for a, b in L + R[::-1]]); cv2.fillPoly(E, [P], 0); cv2.fillPoly(B, [P], 255); cv2.fillPoly(M, [P], 255); cv2.polylines(E, [P], True, 255, int(pen * Z))
    if kind == 'over':
        for d, t, e, l in D_:
            w = 4.6; m = (t + e) / 2 + 2; strip([(d, t), (d, t + 2.6), (d, t + 7), (d + l * .5, m), (d + l, e - 11), (d + l, e)], [w * .5, w * .86, w, w * .82, w * .62, .2])
            for y, q in ((t + 14, 1.5), (m + 1, 1.3)): cv2.line(E, tuple(f([(X(d + l * .25 - w * .8), y + 1)])[0].tolist()), tuple(f([(X(d + l * .25 + w * .8), y + .4)])[0].tolist()), 255, int(q * Z))
    else:
        px, py, mid, spread, lens, (c1, c2) = D_
        bone = lambda p, t, n_, w0, w1: (strip([(p[0] + math.cos(t) * n_ * u, p[1] + math.sin(t) * n_ * u) for u in (0, .12, .30, .62, .86, 1)], [w0 * .7, w0, w0 * .68, w1 * .66, w1, w1 * .6], 1.3), (p[0] + math.cos(t) * n_, p[1] + math.sin(t) * n_))[1]
        for i in (0, 3, 1, 2):
            t = math.radians(mid + (i - 1.5) * spread * .62); q = bone((px + (i - 1.5) * 4.6, py), t, 27, 2.7, 3.5)                 # the back of the hand
            t = math.radians(mid + (i - 1.5) * spread); n_ = lens[i]
            q = bone(q, t, n_ * .42, 3.9, 3.2); t += math.radians(c1); q = bone(q, t, n_ * .33, 3.4, 2.7); t += math.radians(c2)
            strip([q, (q[0] + math.cos(t) * n_ * .10, q[1] + math.sin(t) * n_ * .10), (q[0] + math.cos(t) * n_ * .36, q[1] + math.sin(t) * n_ * .36)], [2.0, 2.7, .2], 1.3)
    # no ray shows between the fingers
    pts = np.argwhere(M > 0)[:, ::-1].astype(np.int32); hull = np.zeros_like(M); cv2.fillPoly(hull, [cv2.convexHull(pts)], 255)
    hull = cv2.dilate(hull, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5 * Z + 1, 5 * Z + 1))); hull[int(138 * Z):] = 0
    M = cv2.max(cv2.max(M, E), hull); return M, cv2.min(B, 255 - E) & M
def hand_at(n, side):
    kind, D_ = HANDS[n]; w, h = HAND_BOX[kind]; m = sum(q[0] for q in D_) / 4 if kind == 'over' else D_[0]; y = 92 if kind == 'over' else 50
    return int(CX + side * m - w / 2), y
def hand_part(n, side, k): return _parts(*hand(n, side), hand_at(n, side), HAND_BOX[HANDS[n][0]])[k]

def _parts(M, B, at, size):
    """two pictures, black where the part is: what it blackens, what it whites out"""
    x, y = at; w, h = size; d = lambda I, c: np.where(cv2.resize(I, (W, H), interpolation=cv2.INTER_AREA) > c, 0, 255).astype(np.uint8)[y:y + h, x:x + w]
    return d(M, 127), d(B, 127)
def head_part(n, k): return _parts(*head(n), HEAD_AT, HEAD_SIZE)[k]

def rays_band(size, pose):
    """the black at the top of the page with the rays in it, without the Unwriter: 480 x 172, from the top of the page on"""
    r = random.Random(12); d_ = {6: 121, 34: 109, 66: 116, 200: 112, 284: 117, 350: 108, 448: 130, 472: 113}
    B = np.zeros((H * Z, W * Z), np.uint8); S = B.copy(); f = lambda Q: np.array([[int(a * Z), int(b * Z)] for a, b in Q], np.int32)
    cv2.fillPoly(B, [f([(x, y + 38) for x, y in _edge(480, 102, d_, r)])], 255)
    for q in _rays(size, pose): cv2.fillPoly(S, [f(q)], 255)
    return _down(B ^ S, np.zeros_like(B), W, H)
