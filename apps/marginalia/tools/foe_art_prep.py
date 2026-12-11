"""Foe engravings, step 2: crop inside the frame and reduce to four tone with Floyd Steinberg, lane size
(84 px commons, 72 x 96 elites) and large portraits (220 px wide). Run from apps/marginalia/art/foes after
foe_art_clean.py; writes out/lane_NAME.png and out/big_NAME.png. Used for the mockups; not built into
the game yet."""
import sys, os, numpy as np
sys.path.insert(0, '/home/claude/xteinkstuff/apps/marginalia/tools')
import make_bosses as M
from PIL import Image, ImageOps
SQ = {n: (100, 100, 926, 926) for n in ['blemmye','bonnacon','creeping_vine','hooded_hare','inkling','margin_snail','paper_wasp','pipe_monkey']}
SQ['basilisk_chick'] = (124, 124, 902, 902)
SQ['hooded_hare'] = (150, 140, 870, 860)       # tight around the subject, as shown to Josh
PORT = {n: (60, 70, 804, 1092) for n in ['hedge_knight','green_man','corrector','index','mad_abbot']}
os.makedirs('out', exist_ok=True)
def four(im, size):
    w, h = size
    im = ImageOps.autocontrast(im, cutoff=1).resize((w * 2, h * 2), Image.LANCZOS).resize((w, h), Image.LANCZOS)
    a = np.clip((np.asarray(im).astype(float) - 45) / (210 - 45) * 255, 0, 255)
    return Image.fromarray(M.fs4(a).astype(np.uint8), 'L')
for n in list(SQ) + list(PORT):
    im = Image.open('clean/%s.png' % n)
    if n in SQ:
        c = im.crop(SQ[n]); lane = four(c, (84, 84)); big = four(c, (220, 220))
    else:
        c = im.crop(PORT[n]); lane = four(c, (72, 96)); big = four(c, (220, 296))
    for im2, m in ((lane, 2), (big, 4)):
        a = np.asarray(im2).copy(); a[:m] = 255; a[-m:] = 255; a[:, :m] = 255; a[:, -m:] = 255
        Image.fromarray(a, 'L').save('out/%s_%s.png' % ('lane' if im2 is lane else 'big', n))
    print(n, lane.size, big.size)
