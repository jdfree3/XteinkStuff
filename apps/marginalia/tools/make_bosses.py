"""Boss portraits: Josh's engravings reduced for the device.

    python3 apps/marginalia/tools/make_bosses.py

Lane sprites (96 px, all seven) and the large Blot are 1 bit sprites in art/gen/bossdata.lua; since
0.1.6 the game draws them only when the picture data cannot be read. The four tone pictures (large
and lane, all but the Blot) come from make4 here and are packed by tools/pack_art.py.

Reads art/bosses/*.jpg, crops inside the printed border, levels the tones, reduces with area
averaging and error diffusion (Atkinson) at the exact display size, and writes art/gen/bossdata.lua in
the same sprite format as spritedata.lua (rows MSB left, zero runs packed, base64). Two sizes per
boss: boss_NAME (lane size) and bossbig_NAME (foe view and boss intro). Also writes preview PNGs.
"""
import base64, os
import numpy as np
from PIL import Image, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'art', 'bosses')
SIZES = {'boss': 96, 'bossbig': 220}
# crop boxes inside the engraved border (x0, y0, x1, y1); the Blot is a portrait page, cropped square
BOXES = {'blot': (30, 190, 834, 994)}
DEFAULT_BOX = (58, 58, 966, 966)
FOUR = ['gryphon', 'reynard', 'questing_beast', 'bestiarist', 'leviathan', 'wyvern_twins']
NAMES = ['gryphon', 'reynard', 'questing_beast', 'bestiarist', 'leviathan', 'wyvern_twins', 'blot']


def atkinson(a):
    out = a.astype(float).copy()
    h, w = out.shape
    for y in range(h):
        for x in range(w):
            old = out[y, x]
            new = 255.0 if old >= 128 else 0.0
            out[y, x] = new
            e = (old - new) / 8.0
            for dx, dy in ((1, 0), (2, 0), (-1, 1), (0, 1), (1, 1), (0, 2)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and yy < h:
                    out[yy, xx] += e
    return (out >= 128).astype(np.uint8) * 255


def make(name, size):
    im = Image.open(os.path.join(SRC, name + '.jpg')).convert('L').crop(BOXES.get(name, DEFAULT_BOX))
    im = ImageOps.autocontrast(im, cutoff=1)
    big = im.resize((size * 2, size * 2), Image.LANCZOS).resize((size, size), Image.LANCZOS)
    a = np.asarray(big).astype(float)
    a = 255 * (a / 255) ** 0.8          # lift midtones a little so dots stay open
    a = np.clip((a - 25) / (235 - 25) * 255, 0, 255)
    bw = atkinson(a)
    # a clean 2 px white margin so the picture never touches its neighbours
    bw[:2, :] = 255; bw[-2:, :] = 255; bw[:, :2] = 255; bw[:, -2:] = 255
    return Image.fromarray(bw, 'L')


def fs4(a):
    levels = np.array([0, 85, 170, 255.])
    out = a.astype(float).copy()
    h, w = out.shape
    for y in range(h):
        for x in range(w):
            old = out[y, x]
            new = levels[np.argmin(abs(levels - old))]
            out[y, x] = new
            e = old - new
            if x + 1 < w: out[y, x + 1] += e * 7 / 16
            if y + 1 < h:
                if x > 0: out[y + 1, x - 1] += e * 3 / 16
                out[y + 1, x] += e * 5 / 16
                if x + 1 < w: out[y + 1, x + 1] += e / 16
    return np.clip(out, 0, 255).astype(np.uint8)


def make4(name, size):
    """Four tone version, made the same way as the hero art (levels 45 to 210)."""
    im = Image.open(os.path.join(SRC, name + '.jpg')).convert('L').crop(BOXES.get(name, DEFAULT_BOX))
    im = ImageOps.autocontrast(im, cutoff=1).resize((size, size), Image.LANCZOS)
    a = np.clip((np.asarray(im).astype(float) - 45) / (210 - 45) * 255, 0, 255)
    out = fs4(a)
    out[:2, :] = 255; out[-2:, :] = 255; out[:, :2] = 255; out[:, -2:] = 255
    return Image.fromarray(out, 'L')


def make4box(name, box, w, h, lo=45, hi=210):
    """Four tone crop of part of an engraving (x0, y0, x1, y1 in source pixels) at w x h: the Wyvern
    heads for the outer lanes and the wide Leviathan across two lanes (milestone 3)."""
    im = Image.open(os.path.join(SRC, name + '.jpg')).convert('L').crop(box)
    im = ImageOps.autocontrast(im, cutoff=1).resize((w, h), Image.LANCZOS)
    a = np.clip((np.asarray(im).astype(float) - lo) / (hi - lo) * 255, 0, 255)
    out = fs4(a)
    out[:2, :] = 255; out[-2:, :] = 255; out[:, :2] = 255; out[:, -2:] = 255
    return Image.fromarray(out, 'L')


# lane crops for bosses that do not fit one square lane
CROPS = {'lane_wyvern_left': ('wyvern_twins', (60, 100, 540, 580), 96, 96),
         'lane_wyvern_right': ('wyvern_twins', (480, 90, 960, 570), 96, 96),
         'lane_leviathan_wide': ('leviathan', (70, 170, 970, 770), 144, 96),
         # the Unwriter, the Blot's second phase (Josh's engraving, Dec 14 2026; 864 x 1152 source)
         # its aged paper is darker than the other engravings: a lower white point keeps it white
         'lane_unwriter': ('unwriter', (150, 300, 710, 860), 96, 96, 40, 165),
         'big_unwriter': ('unwriter', (40, 140, 830, 930), 220, 220, 40, 165)}


def pack4(im):
    w, h = im.size
    px = im.load()
    raw = bytearray()
    for y in range(h):
        for x0 in range(0, w, 4):
            v = 0
            for i in range(4):
                x = x0 + i
                t = min(3, int(round(px[x, y] / 85.0))) if x < w else 3
                v = v * 4 + t
            raw.append(v)
    return base64.b64encode(bytes(raw)).decode()


def pack(im):
    w, h = im.size
    bw = (w + 7) // 8
    px = im.load()
    raw = bytearray()
    for y in range(h):
        for b in range(bw):
            v = 0
            for i in range(8):
                x = b * 8 + i
                v = v * 2 + (1 if x < w and px[x, y] < 128 else 0)
            raw.append(v)
    out = bytearray()
    i = 0
    while i < len(raw):
        if raw[i] == 0:
            n = 1
            while i + n < len(raw) and raw[i + n] == 0 and n < 255:
                n += 1
            out += bytes((0, n)); i += n
        else:
            out.append(raw[i]); i += 1
    return base64.b64encode(bytes(out)).decode()


if __name__ == '__main__':
    prev = {}
    lines = ['-- generated by tools/make_bosses.py; do not edit', 'local S = {}']
    for n in NAMES:                       # lane sprites: all seven, 1 bit
        im = make(n, SIZES['boss'])
        prev[('boss', n)] = im
        lines.append("S['boss_%s'] = { %d, %d, '%s' }" % (n, SIZES['boss'], SIZES['boss'], pack(im)))
    im = make('blot', SIZES['bossbig'])   # the Blot stays 1 bit at the large size too
    prev[('bossbig', 'blot')] = im
    lines.append("S['bossbig_blot'] = { %d, %d, '%s' }" % (SIZES['bossbig'], SIZES['bossbig'], pack(im)))
    lines.append('return S')
    out = os.path.join(ROOT, 'art', 'gen', 'bossdata.lua')
    open(out, 'w').write('\n'.join(lines) + '\n')
    print('wrote', out, os.path.getsize(out), 'bytes')
    # the four tone portraits (large and lane) are packed by tools/pack_art.py with make4
    os.makedirs('/tmp/bosspng4', exist_ok=True)
    for n in FOUR:
        im = make4(n, SIZES['bossbig'])
        prev[('bossbig', n)] = im
        im.save('/tmp/bosspng4/bossbig_%s.png' % n)
    sheet = Image.new('L', (len(NAMES) * 232, 232 + 120), 255)
    for i, n in enumerate(NAMES):
        sheet.paste(prev[('bossbig', n)], (i * 232 + 6, 6))
        sheet.paste(prev[('boss', n)], (i * 232 + 60, 236))
    sheet.save('/tmp/boss_sheet.png')
