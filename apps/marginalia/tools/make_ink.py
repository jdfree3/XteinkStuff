"""Draws every picture of the game in the wet ink style and saves them as PNG files.

    python3 apps/marginalia/tools/make_ink.py            all of them
    python3 apps/marginalia/tools/make_ink.py raven      only the files whose name holds 'raven'

The drawings are strokes in art/ink/*.py (rune, heroes, glyphs, allies2, spells, spells2, foes2, ui_ink;
wet.py is the pen). The files go to art/ink/png/NAME.png, black on white, named as in the asset list.
To use a picture made another way, save it over the PNG at the same size and list its name in
art/ink/png/keep.txt so this script leaves it alone. Then run tools/pack_sprites.py."""
import os, sys
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); INKDIR = os.path.join(ROOT, 'art', 'ink'); OUT = os.path.join(INKDIR, 'png')
sys.path[:0] = [INKDIR, HERE]
from ui_ink import *
import glyphs as Y, heroes as H, rune as Q
import figures                              # the heroes as whole figures, in outline
import stall, math, random
from relics3 import R3
from foes2 import F, TALL, B96
from allies2 import A2
from spells import S2
from spells3 import S3
from allies3 import A3
from notes_ink import NOTES, SEALS, LIB
from brawl4 import BRAWL                    # after notes_ink: it redraws two of the Notes

FIRST = 'badger great_stag raven rat_clerk reliquary_guard ash_wyrm cathedral lectern bonfire long_night inkpot regret'.split()
CARDS = FIRST + list(Y.CARD) + A2 + S2 + A3 + S3
ALLIES = A2 + A3 + 'badger great_stag raven rat_clerk reliquary_guard ash_wyrm hedgehog wasp squire red_imp copyist hart old_oak kit drake'.split()
FOES = sorted(set(list(Y.FOE) + list(F) + BRAWL + ['editor']))
TALL = set(TALL) | {'editor'}

def base(name):
    """a piece of line work of the first versions (art/gen/spritedata.lua), gone over with the pen here"""
    from pack_sprites import load, unpack
    if not base.D: base.D.update({n: unpack(w, h, d) for n, w, h, d in load(os.path.join(ROOT, 'art', 'gen', 'spritedata.lua'))})
    return base.D[name]
base.D = {}

def lane(k):
    if k == 'leviathan_wide': return wet('f_' + k, 144, 96, 36, .95, runs=1, cy=48)
    if k in TALL: return wet('f_' + k, 72, 96, 33, .9, runs=1, cy=51)
    if k in B96: return wet('f_' + k, 96, 96, 40, .78 if k == 'gryphon' else .95 if k == 'blot' else .92, runs=1, cy=50)
    return wet('f_' + k, 112, 96, 41, .90, runs=1)
def big(k):
    if k in TALL: return wet('f_' + k, 220, 296, 105, .88, runs=3)
    return wet('f_' + k, 220, 220, 92, .74 if k == 'gryphon' else .92, runs=3)
def head(k, z=80):
    m_ = Q.mask(H.HEAD[k], 200, 200, 100, 100, 60, 1.2); y, x = np.where(m_); b = [x.min() / S, x.max() / S, y.min() / S, y.max() / S]
    c = (z - 8) / max(b[1] - b[0], b[3] - b[2]); cx, cy = (b[0] + b[1]) / 2 - 100, (b[2] + b[3]) / 2 - 100
    G['H_' + k] = H.tr(H.HEAD[k], -cx / 60, -cy / 60, 1); return wet('H_' + k, z, z, 60 * c, .82, runs=0)
def node(k):
    G['r_' + k] = Y.o(0, 0, 1.0, 1.0)
    a = wet('r_' + k, 40, 40, 18.6 if k == 'E' else 19.0, 1.8 if k == 'E' else 1.0, runs=0, seed='2'); g = wet('n_' + k, 40, 40, 10.4, 1.12, runs=0)
    y, x = np.mgrid[0:40, 0:40]; g[(x - 19.5) ** 2 + (y - 19.5) ** 2 > 15.4 ** 2] = 255; return np.minimum(a, g)
def node_ring():
    I = np.zeros((54 * S, 54 * S), np.uint8); R = rng('nr')
    for i in range(16):
        a = np.pi * 2 * i / 16; cv2.circle(I, (int((27 + np.cos(a) * 25) * S), int((27 + np.sin(a) * 25) * S)), int(S * (1.15 + .2 * R.rand())), 255, -1)
    return np.where(cv2.resize(I, (54, 54), interpolation=cv2.INTER_AREA) > 120, 0, 255).astype(np.uint8)
def cover():
    a = cv2.imread(os.path.join(INKDIR, 'cover0.png'), 0); a[150:374, 70:446] = 255; a = inkline(a, 'coverwet')
    e = wet('s_emblem_wet', 376, 224, 93, .82, cy=115, runs=0); yy, xx = np.mgrid[0:224, 0:376]
    for cx, cy in Y.CC: e[(xx - 188 - cx * 93) ** 2 + (yy - 115 - cy * 93) ** 2 < 23.0 ** 2] = 255      # the five inks go here
    a[150:374, 70:446] = np.minimum(a[150:374, 70:446], e)
    a[367:374, 124:392] = 255; a[642:667, 104:408] = 255                                               # room for the words
    return drips(a, ((372, 480, 11, 1.6), (133, 608, 17, 1.7), (352, 672, 24, 1.8), (361, 672, 11, 1.4)))

def sealed(k):
    """a hero not yet open: the outline of the picture, filled with angled hatching"""
    # without the drops around the figure and the ground under it, which would grow into the shape
    G['Fs_' + k] = [q for q in G['F_' + k] if not (q[0] == 'o' and q[3] < .06) and not (q[0] == 's' and q[2] > 1.395 and q[4] > 1.395)]
    a = wet('Fs_' + k, 196, 274, 83, .72, cy=133, runs=0); Z = 4
    b = cv2.resize(255 - a, None, fx=Z, fy=Z, interpolation=cv2.INTER_CUBIC); b = (b > 127).astype(np.uint8) * 255
    b = cv2.morphologyEx(b, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (57, 57)))
    P = cv2.copyMakeBorder(b, 40, 40, 40, 40, cv2.BORDER_CONSTANT); c, _ = cv2.findContours(P, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c = [q for q in c if cv2.contourArea(q) > 40000]
    M = np.zeros_like(P); cv2.drawContours(M, c, -1, 255, -1); H = np.zeros_like(P); h, w = P.shape
    for x in range(-h, w, 9 * Z): cv2.line(H, (x, h), (x + int(h * .8), 0), 255, int(1.5 * Z), cv2.LINE_AA)
    H = np.minimum(H, M); cv2.drawContours(H, c, -1, 255, 3 * Z, cv2.LINE_AA); H = H[40:-40, 40:-40]
    return np.where(cv2.resize(H, (196, 274), interpolation=cv2.INTER_AREA) > 120, 0, 255).astype(np.uint8)
def sealed_head():
    P = np.zeros((72 * S, 72 * S), np.uint8); M = P.copy()
    cv2.ellipse(M, (36 * S, 26 * S), (17 * S, 20 * S), 0, 0, 360, 255, -1); cv2.ellipse(M, (36 * S, 72 * S), (30 * S, 25 * S), 0, 180, 360, 255, -1); H = P.copy()
    for x in range(-72 * S, 72 * S, 8 * S): cv2.line(H, (x, 72 * S), (x + 58 * S, 0), 255, int(1.5 * S))
    H = np.minimum(H, M); c, _ = cv2.findContours(M, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(H, c, -1, 255, 3 * S)
    return np.where(cv2.resize(H, (80, 80), interpolation=cv2.INTER_AREA) > 120, 0, 255).astype(np.uint8)
def seal(k):
    """a wax seal: a black disc with the challenge's mark cut into it"""
    a = wet('seal_w', 64, 64, 31, 1.0, runs=0, seed=k); g = wet('seal_m_' + k, 64, 64, 27, 1.05, runs=0); y, x = np.mgrid[0:64, 0:64]
    a[(x - 31.5) ** 2 + (y - 31.5) ** 2 < 29 ** 2] = 0; r = np.hypot(x - 31.5, y - 31.5); a[(r > 25.2) & (r < 26.6)] = 255
    a[(g < 128) & (r < 23)] = 255; return a

def torn(w, h, seed, heavy, seal=True):
    """a leaf of the book for a card (0.10.0): torn along its left edge, one pen line round it, with the wax seal for the
    cost at its corner. The card starts at 3, 3 of the picture"""
    import svgkit as K, re
    d_, _ = K.torn_path(w, h, seed, heavy=heavy); P = [(float(a) + 3, float(b) + 3) for a, b in re.findall(r'([\d.]+) ([\d.]+)', d_)]; W, H_ = w + 3, h + 3; Z = 4
    I = np.full((H_ * Z, W * Z), 255, np.uint8); cv2.polylines(I, [np.array([[int(a * Z), int(b * Z)] for a, b in P], np.int32)], True, 0, int(1.5 * Z), cv2.LINE_AA)
    a = np.where(cv2.resize(I, (W, H_), interpolation=cv2.INTER_AREA) < 150, 0, 255).astype(np.uint8)
    if seal:
        b = marks()['seal28']; y, x = np.mgrid[0:28, 0:28]; a[:28, :28][(x - 13.5) ** 2 + (y - 13.5) ** 2 < 12.5 ** 2] = 255; a[:28, :28] = np.minimum(a[:28, :28], b)
    return a
def capital(c):
    """the initial of a story page: a block of ink with the letter cut out of it"""
    from PIL import Image, ImageDraw, ImageFont
    w = 68; Z = 4; r = random.Random(ord(c)); P = []
    def side(x0, y0, x1, y1):
        for i in range(5): t = i / 5; P.append((x0 + (x1 - x0) * t + r.uniform(-1.5, 1.5), y0 + (y1 - y0) * t + r.uniform(-1.5, 1.5)))
    side(6, 2, w - 6, 2); side(w - 2, 6, w - 2, w - 6); side(w - 6, w - 2, 6, w - 2); side(2, w - 6, 2, 6)
    I = np.zeros((w * Z, w * Z), np.uint8); cv2.fillPoly(I, [np.array([[int(a * Z), int(b * Z)] for a, b in P], np.int32)], 255); I = cv2.GaussianBlur(I, (0, 0), Z * 1.1)
    a = np.where(cv2.resize(I, (w, w), interpolation=cv2.INTER_AREA) > 120, 0, 255).astype(np.uint8)
    f = ImageFont.truetype(os.path.join(ROOT, 'assets', 'IMFellEnglishSC.ttf'), 60); f = f.font_variant(size=min(60, int(60 * 50 / f.getlength(c)))); g = Image.new('L', (160, 160), 0); dr = ImageDraw.Draw(g)
    for dx in (0, 1): dr.text((40 + dx, 110), c, font=f, fill=255, anchor='ls')
    g = np.array(g) > 110; y, x = np.nonzero(g); g = g[y.min():y.max() + 1, x.min():x.max() + 1]; h_, w_ = g.shape; Y, X = (w - h_) // 2, (w - w_) // 2
    a[Y:Y + h_, X:X + w_][g] = 255; return a
def leaf(i):
    """the first leaf of a few seeds whose tears keep clear of the words (tests/fit.py)"""
    return torn(114, 142, 40 + i, 3.6)

def jobs():
    J = {}
    for k in CARDS:
        J['handpic_' + k] = lambda k=k: wet(k, 104, 54, 22.6, 1.1)
        J['mid_' + k] = lambda k=k: wet(k, 138, 92, 32 if k in ('stampede', 'wild_hunt') else 36, 1.0, runs=1)
        J['cardview_' + k] = lambda k=k: wet(k, 250, 138, 52, .92, cy=66)
    for k in ALLIES: J['ally_' + k] = lambda k=k: wet(k, 112, 76, 31, 1.0, runs=1)
    for k in FOES:
        J['lane_' + k] = lambda k=k: lane(k)
        if k not in ('leviathan_wide', 'wyvern_left', 'wyvern_right'): J['big_' + k] = lambda k=k: big(k)
    for k in H.K:
        J[k + '_196'] = lambda k=k: wet('F_' + k, 196, 274, 83, .72, cy=133, runs=2)
        J[k + '_240'] = lambda k=k: wet('F_' + k, 240, 334, 101, .72, cy=162, runs=2)
        J[k + '_292'] = lambda k=k: wet('F_' + k, 292, 420, 127, .72, cy=206, runs=2)
        J[k + '_head80'] = lambda k=k: head(k)
    for k in Y.INK:
        for z in (18, 24, 26, 36, 48, 96): J['icon%d_%s' % (z, k)] = lambda k=k, z=z: wet('i_' + k, z, z, z * .43, 1.05, runs=0)
    for k in ('candle_lit', 'candle_out'): J['scene_' + k] = lambda k=k: wet('s_' + k, 150, 180, 60, .85, cy=96, runs=2)
    for k in ('reliquary', 'reliquary_shut'): J['scene_' + k] = lambda k=k: wet('s_' + k, 250, 138, 52, .90, cy=69)
    for k in NOTES: J['ev_' + k] = lambda k=k: wet('ev_' + k, 250, 138, 52, .90, cy=69)
    for k in SEALS: J['seal_' + k] = lambda k=k: seal(k)
    for k in LIB: J['lib_' + k] = lambda k=k: wet('lib_' + k, 56, 56, 25, 1.0, runs=0)
    for k in ('cinnabar', 'gloss', 'scraper'): J['sealed_' + k] = lambda k=k: sealed(k)
    J['sealed_head80'] = sealed_head
    for i in range(1, 5): J['leaf_%d' % i] = lambda i=i: leaf(i)
    for i in range(1, 5): J['leafmid_%d' % i] = lambda i=i: torn(150, 276, 70 + i, 4.6)
    J['leafplain'] = lambda: torn(114, 142, 99, 3.6, seal=False)
    for c in 'ABCDEFGHIJKLMNOPRSTUVWY': J['cap_' + c] = lambda c=c: capital(c)
    for k in R3: J['rl_' + k] = lambda k=k: wet('rl_' + k, 64, 58, 24, 1.0, runs=0)
    J['relic64'] = lambda: wet('u_relic', 64, 58, 21, 1.0, runs=0)
    J['leafbig'] = lambda: torn(300, 420, 91, 8)
    J['pedlar'] = lambda: wet('ped_toad', 150, 98, 40, .84, cy=50, runs=0)
    J['bunting'] = lambda: stall.bunting(wet, drips)
    J['glass'] = lambda: wet('hourglass', 34, 38, 14.5, 1.25, runs=0)
    J['vial54'] = lambda: icon('vial_empty', 54)
    for k in ('sword', 'ward', 'flourish', 'summon', 'volley', 'pierce', 'steal', 'aim', 'charge', 'diamond', 'faded', 'hex', 'torn', 'up'):       # what a foe is about to do
        if I_.get(k): J['k_' + k] = lambda k=k: icon(k, 22)
    for k in ('sword', 'heart'): J['n_' + k] = lambda k=k: icon(k, 14)
    J['fallen_foe'] = lambda: wet('fallen_foe', 112, 96, 41, .90, runs=0)
    J['ally_fallen'] = lambda: wet('ally_fallen', 112, 76, 31, 1, runs=0)
    J['page_art'] = lambda: wet('pg_art', 226, 304, 91, .80, cy=168, runs=2)
    J['page_scene'] = lambda: wet('pg_scene', 456, 240, 100, .80, runs=0)
    for k in Y.NODE: J['node_' + k] = lambda k=k: node(k)
    J['node_ring'] = node_ring; J['cover'] = cover
    for n in ('plate', 'slip', 'slip_wide', 'rule300', 'gutter', 'lane_open', 'title_frame'): J[n] = lambda n=n: inkline(base(n), n)
    for n in ('wordmark', 'wordmark_cover'): J[n] = lambda n=n: inkline(base(n), n, .36, .62, 3)
    for k in I_:
        if I_[k]: J['i_' + k] = lambda k=k: icon(k, 22 if k == 'plus' else 16)
    for k in ('heart', 'leaf', 'deck', 'menu', 'vial', 'vial_empty'): J['b_' + k] = lambda k=k: icon(k, 22)
    for n in ('pip_on', 'pip_off', 'pip_cap', 'rar_c13', 'rar_u13', 'rar_r13', 'rar_c20', 'rar_u20', 'rar_r20', 'seal28', 'ribbon', 'falls_bar'): J[n] = lambda n=n: marks()[n]
    return J

def one(n): cv2.imwrite(os.path.join(OUT, n + '.png'), JOBS[n](), [cv2.IMWRITE_PNG_BILEVEL, 1]); return n
if __name__ == '__main__':
    from multiprocessing import Pool
    os.makedirs(OUT, exist_ok=True); JOBS = jobs(); kf = os.path.join(OUT, 'keep.txt')
    keep = set(open(kf).read().split()) if os.path.exists(kf) else set()
    N = [n for n in JOBS if n not in keep and (len(sys.argv) < 2 or any(a in n for a in sys.argv[1:]))]
    with Pool() as p: print('%d pictures drawn to art/ink/png' % len(p.map(one, N, 8)))
