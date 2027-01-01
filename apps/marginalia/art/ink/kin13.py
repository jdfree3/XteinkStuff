"""What came with the bosses that stand behind their lanes (0.13.0): their minions, the bosses leaning over the page, the
Unwriter, the Blanks it writes, and the marks of a page that comes undone."""
import math, random
from brawl4 import *
from foes2 import hd, F as OLD
import cv2, numpy as np
from wet import wet

K13 = {}
# a chick of the Gryphon: all brow and beak, wings it cannot use yet
K13['gryphlet'] = (m(-.16, -.60, -.42, -1.10, .11, .06) + m(-.42, -1.10, -.60, -.52, .06, .11) + m(-.16, -.60, .0, -.54, .09, .09)
    + m(-.60, -.50, -.72, .12, .12, .13) + m(-.72, .12, -.50, .74, .13, .13) + m(-.50, .74, .0, .94, .13, .12)
    + m(-.46, -.42, -.10, -.22, .12, .10) + md(.27, -.14, .075, .10) + poly(-.17, -.16, .17, -.16, .13, .08, .0, .34, -.13, .08)
    + m(-.74, .0, -1.14, -.34, .13, .04) + m(-.78, .16, -1.22, .02, .12, .04) + m(-.74, .32, -1.12, .36, .11, .04)
    + ml(.06, 0, .56, -.22, .42) + ml(.06, 0, .76, -.16, .66) + m(-.26, .94, -.26, 1.12, .08, .08) + m(-.26, 1.14, -.46, 1.16, .08, .04) + m(-.26, 1.14, -.10, 1.16, .08, .04))
# a young fox in a mask, somebody else's purse in one hand
K13['cutpurse'] = (poly(-.72, -.58, -.34, -.72, -.22, -1.16, .18, -1.10, .36, -.72, .72, -.58, .0, -.50) + l(.07, .22, -1.06, .54, -1.26, .86, -1.02)
    + mp(.40, -.54, .82, -.86, .74, -.34, .56, -.24)
    + m(-.54, -.40, -.38, .0, .11, .10) + m(-.38, .0, .0, .34, .10, .09)
    + poly(-.52, -.40, .52, -.40, .42, -.08, .10, -.18, -.10, -.18, -.42, -.08) + mhole(.25, -.27, .085, .055) + d(0, .24, .09, .08)
    + m(-.20, .30, -.62, .54, .12, .13) + m(-.62, .54, -.72, 1.14, .13, .13) + s(-.72, 1.14, .72, 1.14, .12, .12) + ml(.07, 0, .48, -.20, 1.04)
    + s(.96, .62, .96, -.34, .15, .03) + s(.76, .62, 1.16, .62, .09, .09) + s(.96, .66, .96, .88, .11, .11)
    + at(poly(-.40, -.16, -.16, -.46, .16, -.46, .40, -.16, .50, .30, .28, .58, -.28, .58, -.50, .30) + poly(-.30, -.56, .0, -.50, .30, -.60, .16, -.44, -.16, -.44) + hole(-.16, .12, .10, .16), -1.06, .46, .62)
    + l(.05, -1.06, .08, -.98, -.14, -.84, -.20))
# Grimbert the badger, Reynard's nephew and his lawyer: two stripes and a writ to read out
K13['grimbert'] = (m(-.10, -.94, -.52, -.78, .11, .12) + m(-.52, -.78, -.60, -.34, .12, .12) + m(-.60, -.34, -.26, .16, .12, .10) + s(-.28, .18, .28, .18, .09, .09)
    + mp(.11, -.90, .36, -.82, .44, -.40, .24, .06, .10, .12, .17, -.34) + mhole(.28, -.36, .055, .055) + d(0, .08, .13, .09) + mp(.48, -.74, .58, -1.06, .80, -.86, .66, -.56)
    + m(-.44, .16, -.86, .38, .15, .17) + m(-.86, .38, -.94, 1.14, .17, .16) + s(-.94, 1.14, .94, 1.14, .14, .14)
    + ml(.06, 0, .44, -.34, .24) + rect(-.42, .54, .42, .98, .09) + s(-.24, .68, .24, .68, .05, .05) + s(-.24, .82, .10, .82, .05, .05) + md(.50, .78, .13, .14))
# one of the thirty couple that bark in the Questing Beast: head thrown back, giving tongue
K13['belly_hound'] = (l(.32, .60, .14, .24, .0, -.14, .06) + l(.24, -.18, .04, -.34, -.26, -.38, -.52)
    + poly(-.16, -.66, -.30, -.92, -.56, -1.06, -.78, -1.28, -.84, -1.12, -.70, -.88, -.98, -.86, -1.06, -.72, -.74, -.60, -.50, -.36)
    + hole(-.42, -.82, .065, .055) + l(.17, -.24, -.70, .02, -.50, .04, -.18)
    + l(.13, -.22, .18, -.40, .56, -.36, 1.06) + l(.12, -.04, .20, .02, .60, -.10, 1.06) + l(.17, .62, .22, .82, .54, .58, .80, .66, 1.08) + l(.12, .48, .26, .42, .58, .26, .80, .30, 1.06)
    + l(.11, .72, .04, .96, -.24, .90, -.58) + s(-.38, 1.10, -.54, 1.12, .08, .04) + s(-.10, 1.10, -.26, 1.12, .08, .04) + s(.66, 1.12, .50, 1.14, .08, .04) + s(.30, 1.10, .14, 1.12, .08, .04)
    + l(.06, -1.02, -1.30, -1.14, -1.18, -1.16, -1.02) + l(.06, -1.22, -1.40, -1.38, -1.20, -1.38, -.98))
# a length of the Leviathan, come up between the lines
K13['coil'] = (l(.34, -.98, .96, -.92, .10, -.44, -.56, .10, -.52, .40, .04, .36, .96)
    + [q for a, b, c, e in ((-1.02, .50, -1.30, .36), (-.90, -.08, -1.16, -.32), (-.58, -.50, -.72, -.82), (-.14, -.66, -.10, -1.02), (.28, -.44, .48, -.74), (.48, .08, .74, -.10)) for q in s(a, b, c, e, .17, .03)]
    + hole(-.96, .46, .05, .11) + hole(-.80, -.02, .07, .09) + hole(-.40, -.44, .10, .06) + hole(.06, -.44, .10, .05) + hole(.36, .0, .05, .10) + hole(.40, .46, .05, .10)
    + l(.18, .82, .96, .80, .52, 1.02, .16) + poly(.90, .22, .78, -.22, 1.06, -.06, 1.28, -.34, 1.30, .04, 1.14, .28) + wave(-1.42, 1.42, 1.08, 9, .06, .08))
# half out of the egg and already angry
K13['hatchling'] = (l(.14, -.62, .30, -.70, .70, -.42, 1.06, .0, 1.18, .42, 1.06, .70, .70, .62, .30)
    + s(-.62, .30, -.42, .50, .10, .10) + s(-.42, .50, -.20, .28, .10, .10) + s(-.20, .28, .02, .50, .10, .10) + s(.02, .50, .24, .28, .10, .10) + s(.24, .28, .44, .50, .10, .10) + s(.44, .50, .62, .30, .10, .10)
    + l(.26, .10, .36, .30, .02, .22, -.34, .04, -.52) + at(hd, -.04, -.36, .62)
    + l(.11, .22, .06, .62, -.34, .98, -.44) + s(.98, -.44, 1.10, .06, .09, .03) + s(.80, -.42, .84, .10, .09, .03) + s(.60, -.30, .58, .14, .09, .03)
    + l(.06, -.34, .78, -.20, .90, -.24, 1.02) + d(.28, .82, .05, .06) + d(-.52, 1.24, .05, .04) + poly(-1.02, 1.16, -.86, .98, -.74, 1.18))
for k, v in K13.items(): G['f_' + k] = v
KIN = list(K13)
# who stands in the lanes of a boss fight, 120 x 66
MINI = KIN + ['drip', 'erratum', 'strikethrough', 'blemmye', 'basilisk_chick', 'bonnacon', 'sciapod', 'manticore_cub', 'cloister_shade', 'inkling']

# the bosses leaning over the edge of their half, 103 tall: glyph, width, scale, middle, stroke
LOOM = {'gryphon': ('f_gryphon', 190, 68, 70, .92), 'reynard': ('f_reynard', 190, 84, 97, 1.05), 'questing_beast': ('f_questing_beast', 190, 72, 86, .95), 'bestiarist': ('f_bestiarist', 180, 74, 90, .95),
        'leviathan': ('f_leviathan_wide', 206, 58, 76, .98), 'wyvern_left': ('f_wyvern_left', 150, 58, 62, 1.0), 'wyvern_right': ('f_wyvern_right', 150, 58, 62, 1.0), 'blot': ('f_blot', 190, 64, 58, .95), 'editor': ('f_editor', 180, 70, 80, .9)}
def loom(k):
    g, w, r, cy, f = LOOM[k]; a = wet(g, w, 103, r, f, cy=cy, runs=0)
    if k == 'reynard': a[88:, 160:] = 255
    if k == 'leviathan': a[70:, 158:] = 255
    return a

# ---------------------------------------------------------------- the Unwriter: a hole in the page, and what leans out of it
# four fingers to a hand: where each leaves the hand, its top, its tip, its lean
HAND = ((60, 76, 122, -4), (73, 68, 131, -1), (87, 68, 130, 2), (101, 77, 121, 6))
def _unw(Z, W, H, cx, cy, k, seed=12, halo=True, hands=True, edge=None, outline=True, shards=None):
    """ink as 255 on a W x H page, Z times enlarged; the face stands at cx, cy and is k times the size of the one in the fights"""
    B = np.zeros((H * Z, W * Z), np.uint8); r = random.Random(seed)
    f = lambda P: np.array([[int(a * Z), int(b * Z)] for a, b in P], np.int32)
    ink = lambda P: cv2.fillPoly(B, [f(P)], 255); cut = lambda P: cv2.fillPoly(B, [f(P)], 0)
    T = lambda P: [(cx + a * k, cy + b * k) for a, b in P]
    if edge: ink(edge)
    if shards:
        R_ = np.zeros_like(B)
        for P in shards: cv2.fillPoly(R_, [f(P)], 255)
        B ^= R_                                                 # white on the black, black where they break out of it
    elif halo:
        for i in range(27):
            t = math.radians(-205 + i * (230 / 26)); L = r.uniform(68, 96) if i % 2 else r.uniform(50, 62); c, s_ = math.cos(t), math.sin(t); w_ = 2.3 if i % 2 else 1.5; a = 41
            cut(T([(c * a - s_ * w_, s_ * a * 1.02 + c * w_), (c * L * 1.2, s_ * L * .92), (c * a + s_ * w_, s_ * a * 1.02 - c * w_)]))
    ink(T([(-35, 48), (-40, 4), (-31, -27), (-14, -46), (0, -54), (14, -46), (31, -27), (40, 4), (35, 48)]))
    # the skull: wide at the brow, a long narrow jaw hanging open
    cut(T([(-21, -21), (-10, -36), (10, -36), (21, -21), (23, -3), (17, 12), (13, 34), (6, 47), (-6, 47), (-13, 34), (-17, 12), (-23, -3)]))
    for s_ in (-1, 1):
        q = lambda P: T([(s_ * a, b) for a, b in P])
        ink(q([(2.4, -2), (8, -15), (18, -19), (20.4, -6), (13, 6), (5, 5)]))                       # an eye: a hole under a slanting brow
        ink(q([(14, 2), (13.4, 24), (11.6, 31), (10, 24), (9.4, 3)])); ink(q([(7.4, 4), (6.4, 15), (5.2, 4)]))      # and what runs out of it
        cut(q([(11.4, -7.4), (13.4, -9.8), (14, -6.6), (12.2, -5.4)]))                              # a point of light far back
        cut(q([(1, -3), (2.6, 7), (1, 9)])); ink(q([(.6, 4), (3.4, 10.5), (1.6, 11.5)]))            # nose
        ink(q([(22, -14), (18, -11), (20.5, -4)]))
    ink(T([(-10.5, 17), (-4, 15), (4, 15), (10.5, 17), (9.5, 31), (5, 40), (-5, 40), (-9.5, 31)]))                 # the open mouth
    for x, a, b in ((-7.6, 15.6, 23), (-4, 14.6, 25.5), (-.2, 14.6, 23.5), (3.8, 14.8, 26), (7.4, 15.6, 22.5)): cut(T([(x - 1.5, a), (x + 1.5, a), (x + .2, b)]))
    for x, a, b in ((-5.6, 39, 32), (-1.8, 41, 33.5), (2.2, 41, 31.5), (5.8, 39, 33)): cut(T([(x - 1.4, a), (x + 1.4, a), (x, b)]))
    fing = np.zeros_like(B)
    if hands:
        for s_ in (-1, 1):
            for dx, top, tip, lean in HAND:
                y0, y1 = top - 58, tip - 58; w_ = 4.6; mid = (y0 + y1) / 2 + 2
                P = T([(s_ * dx - w_, y0 + 7), (s_ * dx - w_ * .5, y0), (s_ * dx + w_ * .5, y0), (s_ * dx + w_, y0 + 7), (s_ * (dx + lean * .5) + w_ * .82, mid), (s_ * (dx + lean) + w_ * .62, y1 - 11), (s_ * (dx + lean), y1), (s_ * (dx + lean) - w_ * .62, y1 - 11), (s_ * (dx + lean * .5) - w_ * .82, mid)])
                cut(P); cv2.polylines(fing, [f(P)], True, 255, int(1.9 * Z * max(k, .8)))
                for yy, wd in ((y0 + 14, 1.5), (mid + 1, 1.3)): ink(T([(s_ * (dx + lean * .25) - w_ * .8, yy + .8), (s_ * (dx + lean * .25) + w_ * .8, yy), (s_ * (dx + lean * .25) + w_ * .8, yy + wd), (s_ * (dx + lean * .25) - w_ * .8, yy + wd + .8)]))
    return B, fing
def _down(B, fing, W, H):
    a = cv2.resize(B, (W, H), interpolation=cv2.INTER_AREA) > 127; b = cv2.resize(fing, (W, H), interpolation=cv2.INTER_AREA) > 120
    return np.where(a | b, 0, 255).astype(np.uint8)
def _edge(W, low, drips, r):
    e = [(W, low)]
    for x in sorted(drips, reverse=True): y = drips[x]; e += [(x + 11, low + r.uniform(-1, 2)), (x + 4, low + 5), (x + 3.2, y - 5), (x, y), (x - 3.2, y - 5), (x - 4, low + 5), (x - 11, low + r.uniform(-1, 2))]
    return [(0, 0), (W, 0)] + e + [(0, low)]
# The rays behind its head (0.13.1): they grow every turn and have two poses, which change places with every step of a turn.
# The largest break through the bar at the top of the page, where nothing is written once the word Turn has gone (ui.lua)
RAY_SIZES, BAR_FREE = 6, (245, 322)
def _rays(size, pose, cx=240, cy=96):
    r = random.Random(31); g = (0, .20, .40, .60, .80, 1.0)[size]; out = []; n = 27
    def far(c, s_):                                             # how long a ray can get at this angle and keep clear of the words
        L = 44
        while L < 260:
            x, y = cx + c * L * 1.2, cy + s_ * L * .92
            if y < 39 and not (g > .5 and BAR_FREE[0] < x < BAR_FREE[1]) or y < 3 or y > 135 or x < 5 or x > 475 or (x < 139 or x > 347) and y < 117: break
            L += 1
        return L - 2
    for i in range(n):
        long_, q = (i % 2 == 0) ^ (pose == 1), r.random()       # the other pose: long and short change places
        t = math.radians(-206 + i * (232 / (n - 1)) + (pose * 2.9 - 1.4) * (1 if i % 3 else -.7)); c, s_ = math.cos(t), math.sin(t)
        top = far(c, s_); small = 58 + 8 * q if long_ else 50 + 5 * q; big = top * (.90 + .10 * q if long_ else .52 + .16 * q)
        L = min(top, small + (max(big, small) - small) * g); m_ = 43 + (L - 43) * .42                          # widest a little way out, like a shard
        w0, w1 = 1.5, min((1.7 if long_ else 1.2) + 2.6 * g * (1 if long_ else .55), m_ * .060)
        p = lambda u, v: (cx + (c * u - s_ * v) * 1.2, cy + (s_ * u + c * v) * .92); out.append([p(38, -w0), p(m_, -w1), p(L, 0), p(m_, w1), p(38, w0)])
    return out
def unwriter_band(size, pose, top=False):
    """the top of a fight with the Unwriter: its half, 480 x 134 from under the bar down, or (top) what breaks through the bar, 96 x 38 at 232"""
    r = random.Random(12); d_ = {6: 121, 34: 109, 124: 127, 200: 112, 284: 117, 350: 108, 448: 130, 472: 113}
    edge = [(x, y + 38) for x, y in _edge(480, 102, d_, r)]
    a = _down(*_unw(4, 480, 172, 240, 96, 1.0, edge=edge, shards=_rays(size, pose)), 480, 172); return a[:38, 232:328] if top else a[38:]
def _pool(W, H, seed, n=46, j=.10):
    """a pool of ink with torn edges"""
    r = random.Random(seed); P = []
    for i in range(n):
        t = 2 * math.pi * i / n; q = 1 - j * r.random() - (.10 if i % 3 == 0 else 0); P.append((W / 2 + math.cos(t) * W * .495 * q, H / 2 + math.sin(t) * H * .495 * q))
    return P
def unwriter_big(): return _down(*_unw(4, 384, 262, 192, 110, 1.68, edge=_pool(384, 222, 4)), 384, 262)
def unwriter_lane(): return _down(*_unw(6, 96, 96, 48, 42, .68, edge=_pool(96, 84, 7), halo=False, hands=False), 96, 96)

def hollow(k, w, h, r, fat=1.3, pen=1.7):
    """an ally the Unwriter has emptied: only its outline is left, broken here and there"""
    Z = 4; m_ = (wet(k, w * Z, h * Z, r * Z, fat, runs=0) < 128).astype(np.uint8)
    m_ = cv2.morphologyEx(m_, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41))); c, _ = cv2.findContours(m_, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c = [q for q in c if cv2.contourArea(q) > 300]; I = np.full((h * Z, w * Z), 255, np.uint8); cv2.drawContours(I, c, -1, 0, int(pen * Z))
    R = random.Random(sum(map(ord, k)))
    for q in c:
        for _ in range(max(1, len(q) // 700)): x, y = q[R.randrange(len(q))][0]; cv2.circle(I, (int(x), int(y)), int(2.6 * Z), 255, -1)
    return np.where(cv2.resize(I, (w, h), interpolation=cv2.INTER_AREA) < 150, 0, 255).astype(np.uint8)

BIGR = {'cutpurse': 74, 'belly_hound': 74, 'coil': 76, 'hatchling': 82, 'grimbert': 88}
def big_kin(k): return wet('f_' + k, 220, 220, BIGR.get(k, 90), .95, cy=118 if k == 'belly_hound' else 110, cx=118 if k == 'cutpurse' else None, runs=1)

# ---------------------------------------------------------------- the page coming undone, once the Unwriter is in it
def _small(I, w, h, cut=128): return np.where(cv2.resize(I, (w, h), interpolation=cv2.INTER_AREA) > cut, 0, 255).astype(np.uint8)
def ink_run(h, seed, w=16, top=9.0, thin=2.6, drop=3.6):
    """ink that runs down from a line above: wide where it leaves it, then a thread, and the drop it ends in"""
    Z = 6; r = random.Random(seed); I = np.zeros((h * Z, w * Z), np.uint8); a = r.uniform(0, 6)
    for i in range(h * 3):
        y = i / 3; t = y / h; x = w / 2 + math.sin(a + t * 5) * 1.1 * min(1, t * 3)
        wd = thin * (1 - .25 * t) + (top - thin) * math.exp(-y / 3.0) + (drop * 2 - thin) * math.exp(-((h - drop - 1 - y) / (drop * 1.15)) ** 2) * (1 if y < h - 1.2 else 0)
        if y < h - 1.0: cv2.circle(I, (int(x * Z), int(y * Z)), max(1, int(wd * Z / 2)), 255, -1)
    return _small(I, w, h)
def smear(w, h, seed, slant=-.10, dry=.40):
    """a sleeve dragged through wet ink: streaks that break up toward the end"""
    Z = 3; R = np.random.RandomState(seed); W_, H_ = w * Z, h * Z; y, x = np.mgrid[0:H_, 0:W_].astype(np.float32)
    v = y - slant * (x - W_ / 2); rows = cv2.GaussianBlur(R.rand(1, H_ + 400).astype(np.float32), (0, 0), 1.9)[0]; rows = (rows - rows.min()) / (rows.max() - rows.min())
    n = rows[np.clip(v + 200, 0, H_ + 399).astype(int)]; br = cv2.resize(R.rand(H_ // 4 + 2, W_ // 40 + 2).astype(np.float32), (W_, H_), interpolation=cv2.INTER_CUBIC)
    t = x / W_; env = np.clip(1 - np.abs((v - H_ / 2) / (H_ * .40)) ** 2.5, 0, 1) * np.clip(t * 9, 0, 1)
    return _small(((n * .75 + br * .35) * env > dry + .30 * t).astype(np.uint8) * 255, w, h, 120)
def thumb(w, h, seed):
    """a thumb, and not one of yours"""
    Z = 4; I = np.zeros((h * Z, w * Z), np.uint8); cx, cy = w * .52, h * .60
    for i in range(1, 9):
        a = i * w * .062; b = a * 1.34
        for j in range(0, 360, 4):
            if random.Random(seed * 977 + i * 131 + j // 20).random() < .18: continue
            t0, t1 = math.radians(j), math.radians(j + 5); p = lambda t: (int((cx + math.cos(t) * a + math.sin(t * 2 + i) * .5) * Z), int((cy + math.sin(t) * b * (1.0 if math.sin(t) < 0 else .82) - i * .5) * Z))
            cv2.line(I, p(t0), p(t1), 255, int(1.25 * Z))
    return _small(I, w, h, 120)
def spatter(w, h, seed, n=16):
    Z = 5; r = random.Random(seed); I = np.zeros((h * Z, w * Z), np.uint8); cx, cy = w * r.uniform(.3, .6), h * r.uniform(.35, .6)
    for i in range(n):
        a = r.uniform(0, 6.28); q = abs(r.gauss(0, .34)); x, y = cx + math.cos(a) * q * w * .8, cy + math.sin(a) * q * h * .8; z = max(.8, (3.6 if i == 0 else 2.6) * r.random() ** 1.5 + .7)
        if z < x < w - z and z < y < h - z: cv2.circle(I, (int(x * Z), int(y * Z)), int(z * Z), 255, -1)
    return _small(I, w, h)
def creep(w, h, seed, side='l'):
    """ink that has found the edge of the page"""
    Z = 5; r = random.Random(seed); P = [(0, 0)]; y = 0
    while y < h: P.append((w * (.25 + .7 * r.random() ** 1.6) * math.sin(math.pi * min(1, max(.06, y / h))) ** .5, y)); y += r.uniform(5, 13)
    P.append((0, h)); I = np.zeros((h * Z, w * Z), np.uint8); cv2.fillPoly(I, [np.array([[int(a * Z), int(b * Z)] for a, b in P], np.int32)], 255); I = (cv2.GaussianBlur(I, (0, 0), 1.3 * Z) > 110).astype(np.uint8) * 255
    a = _small(I, w, h); return a if side == 'l' else a[:, ::-1]
UNDONE = {'run1': lambda: ink_run(22, 1), 'run2': lambda: ink_run(38, 2), 'run3': lambda: ink_run(64, 3), 'run4': lambda: ink_run(104, 4, top=11), 'run5': lambda: ink_run(170, 5, top=12, thin=3.0, drop=4.2),
    'smear1': lambda: smear(96, 30, 3), 'smear2': lambda: smear(74, 24, 8, .12), 'smear3': lambda: smear(150, 34, 12, -.05), 'thumb1': lambda: thumb(44, 56, 1), 'thumb2': lambda: thumb(38, 48, 5),
    'spat1': lambda: spatter(56, 44, 3), 'spat2': lambda: spatter(40, 34, 9, 12), 'creep1': lambda: creep(10, 138, 2), 'creep2': lambda: creep(9, 84, 6, 'r'), 'creep3': lambda: creep(9, 84, 11)}

# ---------------------------------------------------------------- small marks (0.13.0)
def rarity(n, z):
    """how rare a card is: one, two or three diamonds; a hollow one for a starter"""
    Z = 8; w, h = (9, 11) if z == 0 else (12, 15); g = 2; k = max(1, n); W_ = k * w + (k - 1) * g; I = np.zeros((h * Z, W_ * Z), np.uint8)
    for i in range(k):
        x = (i * (w + g) + w / 2) * Z; y = h / 2 * Z; q = lambda m_: np.array([[int(x), int(y - (h / 2 - m_) * Z)], [int(x + (w / 2 - m_) * Z), int(y)], [int(x), int(y + (h / 2 - m_) * Z)], [int(x - (w / 2 - m_) * Z), int(y)]], np.int32)
        cv2.fillPoly(I, [q(.2)], 255)
        if n == 0: cv2.fillPoly(I, [q(2.3)], 0)
    return _small(I, W_, h)
def vial_mark(full, w=22, h=22):
    """a Vial in the bar: solid ink with a light on it, or the faint dotted shape of an empty place"""
    Z = 8; I = np.full((22 * Z, 22 * Z), 255, np.uint8); P = np.array([[8, 2], [14, 2], [14, 8], [18.4, 16], [16.6, 20.4], [5.4, 20.4], [3.6, 16], [8, 8]]) * Z
    if full:
        cv2.fillPoly(I, [P.astype(np.int32)], 0); cv2.rectangle(I, (6 * Z, 1 * Z), (16 * Z - 1, int(3.4 * Z)), 0, -1); cv2.line(I, (int(7.3 * Z), int(15.5 * Z)), (int(9.2 * Z), int(11.5 * Z)), 255, int(1.3 * Z))
        return np.where(cv2.resize(I, (w, h), interpolation=cv2.INTER_AREA) < 128, 0, 255).astype(np.uint8)
    cv2.polylines(I, [P.astype(np.int32)], True, 0, int(1.1 * Z)); a = np.where(cv2.resize(I, (w, h), interpolation=cv2.INTER_AREA) < 140, 0, 255).astype(np.uint8); y, x = np.mgrid[0:h, 0:w]; a[(x + y) % 3 == 0] = 255; return a
def relic_mark(z=20):
    Z = 8; I = np.full((20 * Z, 20 * Z), 255, np.uint8); g = lambda *q: np.array([[a * Z, b * Z] for a, b in q], np.int32)
    cv2.polylines(I, [g((5, 3), (15, 3), (19, 8), (10, 18.5), (1, 8))], True, 0, int(1.7 * Z)); cv2.polylines(I, [g((1, 8), (19, 8))], False, 0, int(1.3 * Z)); cv2.polylines(I, [g((7, 8), (10, 18), (13, 8))], False, 0, int(1.1 * Z))
    return np.where(cv2.resize(I, (z, z), interpolation=cv2.INTER_AREA) < 140, 0, 255).astype(np.uint8)
