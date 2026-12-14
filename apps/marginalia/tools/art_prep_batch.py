"""Four tone prep for the engravings that were added after the first boss and foe sets: foes (Volume II
and III commons and the Leucrota elite), ally summons and the five ink icons. Run from apps/marginalia:
    python3 -I tools/art_prep_batch.py
Reads art/foes, art/allies, art/icons (only the names listed below), writes art/prepped/*.png.
Subjects are auto cropped to their ink bounding box (frame lines painted out first) with a small margin,
so small subjects such as the Drip and the icons fill their slot.
Sizes: foe lane 84 square (Leucrota 72 x 96), foe large 220 wide (Leucrota 220 x 296); ally lane 62 x 58,
ally card 92 square, 136 square for the full card view and 60 by 44 for hand size cards; icons 24 px 1 bit, 36, 48 and 96 px four tone (36 is the title medallion size); spell cards 136 square
and 84 x 42; the Candle page 150 x 180 (lit and snuffed)."""
import os, sys, numpy as np
from PIL import Image, ImageOps, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_bosses as M
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')
OUT = os.path.join(ROOT, 'prepped'); os.makedirs(OUT, exist_ok=True)
FOES = ['sciapod', 'manticore_cub', 'cloister_shade', 'leucrota', 'drip', 'strikethrough', 'erratum', 'ink_hound', 'the_unwritten', 'the_smear']
ALLIES = ['squire', 'hedgehog', 'paladin', 'hart', 'old_oak', 'gilt_lion', 'red_imp', 'wasp', 'grave_moth', 'owl_scribe', 'copyist', 'book_worm', 'gargoyle', 'drake', 'kit']   # kit: Dec 13 2026, the Warren token
ICONS = ['sun', 'flame', 'quill', 'leaf', 'drop']
# spell and charm cards (Dec 13 2026): 136 square for the full card view, 84 x 42 for hand size cards
SPELLS = ['strike', 'parry', 'candle', 'lantern', 'bramble', 'warren']
# the Candle page: the lit candle before a choice, the snuffed one after; one crop for both so the
# candle stays put when it goes out
CANDLE = ('spells/candle', 'scenes/candle_out')

# Printed frames: inner picture box (left, top, right, bottom) inside the frame line, in source pixels.
FRAMED = {'kit': (68, 76, 764, 1172), 'sciapod': (94, 94, 931, 931), 'manticore_cub': (98, 98, 926, 926), 'cloister_shade': (106, 106, 918, 918),
          'leucrota': (56, 54, 812, 1098), 'drip': (90, 90, 935, 935)}
# Subject lives inside this box (source pixels); paper stains and frame wear outside it are painted out.
FRAMED.update({'sun': (300, 300, 724, 724), 'flame': (300, 300, 724, 724), 'quill': (300, 300, 724, 724),
               'leaf': (300, 300, 724, 724), 'drop': (300, 300, 724, 724), 'the_unwritten': (80, 300, 944, 720),
               'drip': (250, 100, 780, 900)})
# the Snail Squire is cut from the background of the Hedge Knight engraving (Dec 13 2026)
FRAMED['snail_squire'] = (507, 395, 815, 830)
SOURCE = {'snail_squire': 'hedge_knight'}
GLOBAL = ('the_smear',)          # large black mass: paper estimate would eat it, so use plain levels

def clean(g, name):
    """Gray, paper flattened to white, frame and everything outside it painted out."""
    a = np.asarray(g.convert('L')).astype(float)
    if name in GLOBAL:
        paper = np.percentile(a, 75); a = np.clip(a / paper * 255, 0, 255)
    else:
        small = Image.fromarray(a.astype(np.uint8)).resize((a.shape[1] // 4, a.shape[0] // 4), Image.BOX)
        bg = np.asarray(small.filter(ImageFilter.MaxFilter(31)).filter(ImageFilter.GaussianBlur(6)).resize((a.shape[1], a.shape[0]), Image.BILINEAR)).astype(float)
        a = np.clip(a / np.maximum(bg, 1) * 255, 0, 255)
    if name in FRAMED:
        l, t, r, b = FRAMED[name]; m = np.full(a.shape, 255.0); m[t:b, l:r] = a[t:b, l:r]; a = m
    return Image.fromarray(np.clip((a - 120) / (235 - 120) * 255, 0, 255).astype(np.uint8), 'L')

def bbox(im, thr=170):
    """Bounding box of the real subject: dark pixels are grown, tiny specks far from the subject are dropped."""
    import cv2
    k = ((np.asarray(im) < thr) * 255).astype(np.uint8)
    d = cv2.dilate(k, np.ones((25, 25), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(d)
    big = max(st[i, cv2.CC_STAT_AREA] for i in range(1, n))
    keep = [i for i in range(1, n) if st[i, cv2.CC_STAT_AREA] >= 0.12 * big]
    x0 = min(st[i, 0] for i in keep); y0 = min(st[i, 1] for i in keep)
    x1 = max(st[i, 0] + st[i, 2] for i in keep); y1 = max(st[i, 1] + st[i, 3] for i in keep)
    return x0 + 12, y0 + 12, x1 - 12, y1 - 12

def crop_fit(im, aspect, pad=0.07):
    x0, y0, x1, y1 = bbox(im)
    w, h = (x1 - x0) * (1 + 2 * pad), (y1 - y0) * (1 + 2 * pad)
    if w / h < aspect: w = h * aspect
    else: h = w / aspect
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    im = im.copy(); m = Image.new('L', im.size, 0); m.paste(255, (max(0, x0 - 6), max(0, y0 - 6), x1 + 6, y1 + 6)); im = Image.composite(im, Image.new('L', im.size, 255), m)
    box = (int(cx - w / 2), int(cy - h / 2), int(cx + w / 2), int(cy + h / 2))
    out = Image.new('L', (box[2] - box[0], box[3] - box[1]), 255)
    out.paste(im, (-box[0], -box[1]))           # paper outside the picture stays white
    return out

def flat(g):
    return g          # clean() already set paper to white

def four(g, w, h, margin):
    g = flat(g).resize((w * 2, h * 2), Image.LANCZOS).resize((w, h), Image.LANCZOS)
    a = np.clip((np.asarray(g).astype(float) - 45) / (210 - 45) * 255, 0, 255)
    o = M.fs4(a)
    o[:margin] = 255; o[-margin:] = 255; o[:, :margin] = 255; o[:, -margin:] = 255
    return Image.fromarray(o, 'L')

def one(g, s):
    g = flat(g).filter(ImageFilter.MinFilter(3)).resize((s, s), Image.BOX)
    a = np.asarray(g); o = np.where(a < 190, 0, 255).astype(np.uint8)
    return Image.fromarray(o, 'L')

def main():
    for n in FOES:
        im = clean(Image.open(os.path.join(ROOT, 'foes', n + '.jpg')), n)
        if n == 'leucrota':
            c = crop_fit(im, 72 / 96.); four(c, 72, 96, 2).save(f'{OUT}/lane_{n}.png'); four(c, 220, 296, 4).save(f'{OUT}/big_{n}.png')
        else:
            c = crop_fit(im, 1.0); four(c, 84, 84, 2).save(f'{OUT}/lane_{n}.png'); four(c, 220, 220, 4).save(f'{OUT}/big_{n}.png')
    for n, src in SOURCE.items():
        im = clean(Image.open(os.path.join(ROOT, 'foes', src + '.jpg')), n)
        c = crop_fit(im, 1.0); four(c, 84, 84, 2).save(f'{OUT}/lane_{n}.png'); four(c, 220, 220, 4).save(f'{OUT}/big_{n}.png')
    for n in ALLIES:
        im = clean(Image.open(os.path.join(ROOT, 'allies', n + '.jpg')), n)
        four(crop_fit(im, 62 / 58.), 62, 58, 2).save(f'{OUT}/ally_{n}.png')
        four(crop_fit(im, 1.0), 92, 92, 2).save(f'{OUT}/card_{n}.png')
        four(crop_fit(im, 1.0), 136, 136, 2).save(f'{OUT}/cardview_{n}.png')   # the full card view (0.1.6)
        four(crop_fit(im, 60 / 44.), 60, 44, 1).save(f'{OUT}/handpic_{n}.png')   # hand size cards (0.2.0)
    for n in SPELLS:
        im = clean(Image.open(os.path.join(ROOT, 'spells', n + '.jpg')), n)
        four(crop_fit(im, 1.0), 136, 136, 2).save(f'{OUT}/cardview_{n}.png')
        four(crop_fit(im, 84 / 42.), 84, 42, 1).save(f'{OUT}/handpic_{n}.png')
    ims = [clean(Image.open(os.path.join(ROOT, p + '.jpg')), 'candle') for p in CANDLE]
    bs = [bbox(im) for im in ims]
    x0, y0 = min(b[0] for b in bs), min(b[1] for b in bs); x1, y1 = max(b[2] for b in bs), max(b[3] for b in bs)
    w, h = (x1 - x0) * 1.08, (y1 - y0) * 1.08
    if w / h < 150 / 180.: w = h * 150 / 180.
    else: h = w * 180 / 150.
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    for im, nm in zip(ims, ('scene_candle_lit', 'scene_candle_out')):
        c = im.crop((int(cx - w / 2), int(cy - h / 2), int(cx + w / 2), int(cy + h / 2)))
        four(c, 150, 180, 2).save(f'{OUT}/{nm}.png')
    # the blot left where a foe or an ally fell (Josh's charcoal smudge, Dec 14 2026)
    im = clean(Image.open(os.path.join(ROOT, 'scenes', 'blotted_out.jpg')), 'blotted_out')
    c = crop_fit(im, 1.0)
    four(c, 84, 84, 2).save(f'{OUT}/fallen_foe.png'); four(c, 62, 58, 2).save(f'{OUT}/ally_fallen.png')
    for n in ICONS:
        im = clean(Image.open(os.path.join(ROOT, 'icons', n + '.jpg')), n); c = crop_fit(im, 1.0, 0.04)
        one(c, 18).save(f'{OUT}/icon18_{n}.png'); one(c, 26).save(f'{OUT}/icon26_{n}.png'); one(c, 24).save(f'{OUT}/icon24_{n}.png'); four(c, 48, 48, 1).save(f'{OUT}/icon48_{n}.png'); four(c, 36, 36, 1).save(f'{OUT}/icon36_{n}.png'); four(c, 96, 96, 2).save(f'{OUT}/icon96_{n}.png')
if __name__ == '__main__':
    main()
