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
from foes2 import F, TALL, B96
from allies2 import A2
from spells import S2

FIRST = 'badger great_stag raven rat_clerk reliquary_guard ash_wyrm cathedral lectern bonfire long_night inkpot regret'.split()
CARDS = FIRST + list(Y.CARD) + A2 + S2
ALLIES = A2 + 'badger great_stag raven rat_clerk reliquary_guard ash_wyrm hedgehog wasp squire red_imp copyist hart old_oak kit drake'.split()
FOES = sorted(set(list(Y.FOE) + list(F)))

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
    return wet('f_' + k, 84, 84, 36, .92, runs=2)
def big(k):
    if k in TALL: return wet('f_' + k, 220, 296, 105, .88, runs=3)
    return wet('f_' + k, 220, 220, 92, .74 if k == 'gryphon' else .92, runs=3)
def head(k):
    m_ = Q.mask(H.HEAD[k], 200, 200, 100, 100, 60, 1.2); y, x = np.where(m_); b = [x.min() / S, x.max() / S, y.min() / S, y.max() / S]
    c = (72 - 12) / max(b[1] - b[0], b[3] - b[2]); cx, cy = (b[0] + b[1]) / 2 - 100, (b[2] + b[3]) / 2 - 100
    G['H_' + k] = H.tr(H.HEAD[k], -cx / 60, -cy / 60, 1); return wet('H_' + k, 72, 72, 60 * c, .88, runs=0)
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

def jobs():
    J = {}
    for k in CARDS:
        al = k in ALLIES; w, h, r = (60, 44, 18.2) if al else (84, 42, 17.6)
        J['handpic_' + k] = lambda k=k, w=w, h=h, r=r: wet(k, w, h, r, 1.12)
        J['cardview_' + k] = lambda k=k: wet(k, 250, 138, 52, .92, cy=66)
    for k in ALLIES: J['ally_' + k] = lambda k=k: wet(k, 62, 58, 23.6, 1.0, runs=1)
    for k in FOES:
        J['lane_' + k] = lambda k=k: lane(k)
        if k not in ('leviathan_wide', 'wyvern_left', 'wyvern_right'): J['big_' + k] = lambda k=k: big(k)
    for k in H.K:
        J[k + '_196'] = lambda k=k: wet('F_' + k, 196, 274, 83, .72, cy=133, runs=2)
        J[k + '_head72'] = lambda k=k: head(k)
    for k in Y.INK:
        for z in (18, 24, 26, 36, 48, 96): J['icon%d_%s' % (z, k)] = lambda k=k, z=z: wet('i_' + k, z, z, z * .43, 1.05, runs=0)
    for k in ('candle_lit', 'candle_out'): J['scene_' + k] = lambda k=k: wet('s_' + k, 150, 180, 60, .85, cy=96, runs=2)
    J['fallen_foe'] = lambda: wet('fallen_foe', 84, 84, 36, .92, runs=0)
    J['ally_fallen'] = lambda: wet('ally_fallen', 62, 58, 24, 1, runs=0)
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
