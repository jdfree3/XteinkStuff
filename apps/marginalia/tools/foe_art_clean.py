"""Foe engravings, step 1: paint out the printed frame lines. Run from apps/marginalia/art/foes:
    python3 -I ../../tools/foe_art_clean.py   (writes clean/NAME.png)
Not built into the game yet."""
import numpy as np, glob, os
from PIL import Image, ImageFilter, ImageOps
NAMES = {'Basilisk chick':'basilisk_chick','Blemmye':'blemmye','Bonnacon':'bonnacon','Creeping Vine':'creeping_vine','Hedge knight':'hedge_knight',
 'Hooded hare':'hooded_hare','Inkling':'inkling','Margin snail':'margin_snail','Paper wasp':'paper_wasp','Pipe monkey':'pipe_monkey',
 'The Green Man':'green_man','The corrector':'corrector','The index':'index','The mad abbot':'mad_abbot'}
def clean(path):
    g = Image.open(path).convert('L'); a = np.asarray(g).copy(); H, W = a.shape
    m = a < 150
    def longest(v):
        best = cur = 0
        for x in v:
            cur = cur + 1 if x else 0; best = max(best, cur)
        return best
    for x in range(W):
        if longest(m[:, x]) > 0.45 * H: a[:, max(0, x - 4):x + 5] = 255
    for y in range(H):
        if longest(m[y, :]) > 0.45 * W: a[max(0, y - 4):y + 5, :] = 255
    # frame margins: anything within 60 px of an edge is paper
    return Image.fromarray(a, 'L')
def bbox(im):
    a = np.asarray(im) < 120
    k = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))) > 0   # drop specks
    H, W = k.shape
    k[:50, :] = False; k[-50:, :] = False; k[:, :50] = False; k[:, -50:] = False
    ys, xs = np.where(k)
    return xs.min(), ys.min(), xs.max(), ys.max()
if __name__ == '__main__':
    os.makedirs('clean', exist_ok=True)
    for f in sorted(glob.glob('*.jpg')):
        n = NAMES.get(f[:-4], f[:-4]); im = clean(f); im.save('clean/%s.png' % n)
        print(n, im.size, bbox(im))
