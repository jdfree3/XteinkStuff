"""Four tone hero art for the combat plate (72 px head), the hero page (196 x 274) and hero select.
Same treatment as Sir Escargot's (levels 45 to 210, Floyd Steinberg to four tones), from Josh's
engravings in art/heroes_src. Writes art/four_tone/<hero>_head72.png and <hero>_196.png.
Run from apps/marginalia: python3 tools/make_heroes.py [hero ...]"""
import os, sys
import numpy as np
from PIL import Image, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'art', 'heroes_src')
OUT = os.path.join(ROOT, 'art', 'four_tone')
FULL = (70, 70, 794, 1082)
HEAD = {'escargot': (455, 185, 700, 430), 'thistle': (330, 140, 590, 400), 'cinnabar': (300, 150, 540, 390),
        'gloss': (370, 210, 610, 450), 'scraper': (410, 140, 650, 380)}


def fs(a):
    levels = np.array([0, 85, 170, 255.])
    out = a.astype(float).copy()
    H, W = out.shape
    for y in range(H):
        for x in range(W):
            old = out[y, x]
            new = levels[np.argmin(abs(levels - old))]
            out[y, x] = new
            e = old - new
            if x + 1 < W: out[y, x + 1] += e * 7 / 16
            if y + 1 < H:
                if x > 0: out[y + 1, x - 1] += e * 3 / 16
                out[y + 1, x] += e * 5 / 16
                if x + 1 < W: out[y + 1, x + 1] += e / 16
    return np.clip(out, 0, 255).astype(np.uint8)


def tone4(name, box, w, h):
    g = ImageOps.grayscale(Image.open(os.path.join(SRC, name + '.jpg')).crop(box)).resize((w, h), Image.LANCZOS)
    a = np.clip((np.asarray(g).astype(float) - 45) / (210 - 45) * 255, 0, 255)
    return Image.fromarray(fs(a), 'L')


if __name__ == '__main__':
    names = sys.argv[1:] or [n for n in HEAD if n != 'escargot']
    for n in names:
        tone4(n, HEAD[n], 72, 72).save(os.path.join(OUT, n + '_head72.png'))
        tone4(n, FULL, 196, 274).save(os.path.join(OUT, n + '_196.png'))
        print('wrote', n)
