# usage: python3 art_prep.py LAYER_FOLDER OUT_LUA   (Rim Runner's portrait layers as the example)
# turns the portrait layer PNGs (140x140, black, grey, white, transparent) into app/src/portdata.lua:
#   [size][layer] = run length text for each display size, and sheet = the creator's option tiles as one picture.
# Runs are packed one character each (class and length 1..22); longer runs use a 5 character form.
import sys, numpy as np
from PIL import Image
SRC = sys.argv[1] if len(sys.argv) > 1 else 'portraits'
OUT_FILE = sys.argv[2] if len(sys.argv) > 2 else 'portdata.lua'
SIZES = [140, 88, 76, 72, 54, 42]
KEYS = []
for n, rng in [('coat', range(1, 7)), ('face', range(1, 7)), ('eyes', range(1, 4)), ('mouth', range(1, 4)),
               ('beard', range(2, 7)), ('hair', range(1, 7)), ('prop', range(2, 7))]:
    for i in rng: KEYS.append('%s_%d' % (n, i))

# the creator's option grid: must match main.lua (TILE_W, TILE_G, TILE_H, ROWH)
TILE_W, TILE_G, TILE_H, ROWH, INSET = 62, 4, 34, 38, 3
SHEET_W, SHEET_H = 6 * TILE_W + 5 * TILE_G, 4 * ROWH + TILE_H

def classes(path):
    a = np.array(Image.open(path).convert('RGBA'))
    al = a[:, :, 3] > 127; v = a[:, :, 0]
    k = al & (v < 60); g = al & (v >= 60) & (v < 200); w = al & (v >= 200)
    return k.astype(np.float32), g.astype(np.float32), w.astype(np.float32)

def reduce_box(k, g, w, win, ow, oh):
    """area average the source window into ow x oh output pixels: 0 none, 1 black, 2 grey, 3 white"""
    def bx(m): return np.array(Image.fromarray(m, mode='F').resize((ow, oh), Image.BOX, box=win))
    ck, cg, cw = bx(k), bx(g), bx(w); ink = ck + cg + cw
    out = np.where(ck >= 0.28, 1, np.where(ink < 0.45, 0, np.where(cg > cw, 2, 3)))
    return out.astype(np.uint8)

def reduce(k, g, w, s):
    if s == 140: return np.where(k > 0, 1, np.where(g > 0, 2, np.where(w > 0, 3, 0))).astype(np.uint8)
    return reduce_box(k, g, w, (0, 0, 140, 140), s, s)

ALPHA = ''.join(chr(c) for c in range(35, 127) if chr(c) not in "'\\")
assert len(ALPHA) >= 89

def rle(arr):
    f = arr.flatten(); out = []; i = 0; n = len(f)
    while i < n:
        j = i
        while j < n and f[j] == f[i]: j += 1
        c, m = int(f[i]), j - i
        if m <= 88:
            while m > 0:
                q = min(m, 22); out.append(ALPHA[c * 22 + q - 1]); m -= q
        else:
            out.append(ALPHA[88] + ALPHA[c] + ALPHA[m // 8100] + ALPHA[m // 90 % 90] + ALPHA[m % 90])
        i = j
    return ''.join(out)

LAY = {}
def layer(name):
    if name not in LAY: LAY[name] = classes('%s/%s.png' % (SRC, name))
    return LAY[name]

def stack(names):
    """composite the layers at full size into k, g, w masks"""
    k = np.zeros((140, 140), np.float32); g = k.copy(); w = k.copy()
    for n in names:
        lk, lg, lw = layer(n); on = (lk + lg + lw) > 0
        k = np.where(on, lk, k); g = np.where(on, lg, g); w = np.where(on, lw, w)
    return k, g, w

def bbox(names):
    k, g, w = stack(names); ys, xs = np.nonzero(k + g + w)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1

def fit(win, aw, ah):
    """grow the window to the tile's aspect, then scale to fit (never above 1:1)"""
    x0, y0, x1, y1 = win; ww, wh = x1 - x0, y1 - y0
    s = min(1.0, aw / ww, ah / wh)
    ow, oh = max(1, round(ww * s)), max(1, round(wh * s))
    return ow, oh

def tile(names, win):
    aw, ah = TILE_W - 2 * INSET, TILE_H - 2 * INSET
    k, g, w = stack(names)
    ow, oh = fit(win, aw, ah)
    t = reduce_box(k, g, w, tuple(float(v) for v in win), ow, oh)
    out = np.zeros((ah, aw), np.uint8)
    ox, oy = (aw - ow) // 2, (ah - oh) // 2
    out[oy:oy + oh, ox:ox + ow] = t
    return out

def cross():
    aw, ah = TILE_W - 2 * INSET, TILE_H - 2 * INSET
    out = np.zeros((ah, aw), np.uint8); c = aw // 2; r = ah // 2 - 4
    for d in range(-r, r + 1):
        for t in (0, 1):
            out[ah // 2 + d, c + d + t] = 1; out[ah // 2 + d, c - d + t] = 1
    return out

def union(*boxes):
    return (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))

def pad(b, m): return (max(0, b[0] - m), max(0, b[1] - m), min(140, b[2] + m), min(140, b[3] + m))

def sheet():
    base = ['face_1', 'eyes_1', 'mouth_1']
    faces = union(*[bbox(['face_%d' % i]) for i in range(1, 7)])
    hairs = union(*[bbox(['face_1'] + (['hair_%d' % i] if i > 1 else [])) for i in range(1, 7)])
    hairs = (hairs[0], hairs[1], hairs[2], 96)
    beards = pad(union(*[bbox(['beard_%d' % i]) for i in range(2, 7)]), 6)
    coats = union(*[bbox(['coat_%d' % i]) for i in range(1, 7)])
    rows = []
    rows.append([tile(['face_%d' % i, 'eyes_1', 'mouth_1'], faces) for i in range(1, 7)])
    rows.append([tile(['face_1', 'eyes_1'] + (['hair_%d' % i] if i > 1 else []), hairs) for i in range(1, 7)])
    rows.append([cross()] + [tile(base + ['beard_%d' % i], beards) for i in range(2, 7)])
    rows.append([tile(['coat_%d' % i], coats) for i in range(1, 7)])
    rows.append([cross()] + [tile(base + ['prop_%d' % i], pad(union(bbox(['prop_%d' % i]), (52, 66, 88, 100)), 6)) for i in range(2, 7)])
    sh = np.zeros((SHEET_H, SHEET_W), np.uint8)
    for r, row in enumerate(rows):
        for c, t in enumerate(row):
            x = c * (TILE_W + TILE_G) + INSET; y = r * ROWH + INSET
            sh[y:y + t.shape[0], x:x + t.shape[1]] = t
    return sh

if __name__ == '__main__':
    out = ['-- generated by art_prep.py from the portrait layer PNGs. size -> layer -> run length text.',
           '-- classes 0 none, 1 black, 2 grey, 3 white. One character per run: (class * 22 + length 1),',
           '-- or the 89th character, the class, and a 3 digit length, for runs longer than 88.',
           'return {', "  alpha = '%s'," % ALPHA]
    for s in SIZES:
        out.append('  [%d] = {' % s)
        for key in KEYS:
            out.append("    %s = '%s'," % (key, rle(reduce(*layer(key), s))))
        out.append('  },')
    out.append('}')
    open(OUT_FILE, 'w').write('\n'.join(out) + '\n')
    print(sum(len(l) + 1 for l in out), 'bytes')
