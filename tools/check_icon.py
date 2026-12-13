#!/usr/bin/env python3
"""Check that an app icon follows the icon style (docs/icon-style.md).

usage: python3 tools/check_icon.py PATH.png [PATH.png ...]     one or more icon files
       python3 tools/check_icon.py PROJECT                     a project folder: checks PROJECT/app/icon.png
       python3 tools/check_icon.py --all                       every icon in assets/icons
       add --sheet OUT.png to also write a contact sheet (3x, plus a 1 bit copy at real size) for eyeballing

Exit code 0 when every icon passes, 1 otherwise. Needs pillow and numpy.
"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE = 96
RING = 4          # nothing may be inked this close to the edge: that would be a border
BOX = (6, 90)     # all ink inside this square (units are pixels of the 96 x 96 icon)
CENTER_TOL = 7    # ink bounding box centre within this many pixels of the icon centre
INK_MIN, INK_MAX = 0.06, 0.42
LOST_MAX = 0.08   # share of ink that disappears when strokes under 3 px are removed
MIN_SPECK = 8     # smaller connected pieces are noise


def erode(a):
    p = np.pad(a, 1, constant_values=False)
    r = np.ones_like(a)
    for dy in range(3):
        for dx in range(3):
            r &= p[dy:dy + a.shape[0], dx:dx + a.shape[1]]
    return r


def dilate(a):
    p = np.pad(a, 1, constant_values=False)
    r = np.zeros_like(a)
    for dy in range(3):
        for dx in range(3):
            r |= p[dy:dy + a.shape[0], dx:dx + a.shape[1]]
    return r


def components(a):
    seen = np.zeros_like(a)
    sizes = []
    h, w = a.shape
    for y in range(h):
        for x in range(w):
            if a[y, x] and not seen[y, x]:
                stack = [(y, x)]; seen[y, x] = True; n = 0
                while stack:
                    cy, cx = stack.pop(); n += 1
                    for ny, nx in ((cy+1, cx), (cy-1, cx), (cy, cx+1), (cy, cx-1)):
                        if 0 <= ny < h and 0 <= nx < w and a[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True; stack.append((ny, nx))
                sizes.append(n)
    return sizes


def check(path):
    problems = []
    im = Image.open(path)
    if im.size != (SIZE, SIZE):
        problems.append('size is %dx%d, must be %dx%d' % (im.size[0], im.size[1], SIZE, SIZE))
        return problems
    if im.mode != '1':
        grey = np.array(im.convert('L'))
        if ((grey > 0) & (grey < 255)).any():
            problems.append('mode %s with grey pixels: must be pure 1 bit black and white (run tools/make_icons.py)' % im.mode)
    ink = np.array(im.convert('L')) < 128
    cover = ink.mean()
    if not INK_MIN <= cover <= INK_MAX:
        problems.append('ink coverage %.0f%% outside %.0f to %.0f%% (too empty or too heavy)' % (cover * 100, INK_MIN * 100, INK_MAX * 100))
    if not ink.any():
        return problems + ['icon is empty']
    ring = ink.copy(); ring[RING:SIZE-RING, RING:SIZE-RING] = False
    if ring.any():
        problems.append('ink within %d px of the edge: no border, no art touching the edge' % RING)
    ys, xs = np.where(ink)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    if min(x0, y0) < BOX[0] or max(x1, y1) >= BOX[1]:
        problems.append('art spans x %d..%d, y %d..%d: keep it inside %d..%d' % (x0, x1, y0, y1, BOX[0], BOX[1] - 1))
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    if abs(cx - 47.5) > CENTER_TOL or abs(cy - 47.5) > CENTER_TOL:
        problems.append('art is off centre by %.0f, %.0f px' % (cx - 47.5, cy - 47.5))
    opened = dilate(erode(ink))
    lost = 1 - opened.sum() / ink.sum()
    if lost > LOST_MAX:
        problems.append('%.0f%% of the ink is thinner than 3 px (hairlines break up on the screen): use the 2.4 stroke' % (lost * 100))
    specks = [s for s in components(ink) if s < MIN_SPECK]
    if specks:
        problems.append('%d stray specks under %d px' % (len(specks), MIN_SPECK))
    return problems


def sheet(paths, out):
    n = len(paths)
    cols = min(n, 5)
    rows = (n + cols - 1) // cols
    cell = SIZE * 3 + 16
    img = Image.new('L', (cols * cell, rows * cell * 2), 255)
    for i, p in enumerate(paths):
        r, c = divmod(i, cols)
        ic = Image.open(p).convert('L')
        img.paste(ic.resize((SIZE * 3, SIZE * 3), Image.NEAREST), (c * cell + 8, r * cell * 2 + 8))
        img.paste(ic, (c * cell + 8, r * cell * 2 + SIZE * 3 + 12))
    img.save(out)


def main():
    args = sys.argv[1:]
    out = None
    if '--sheet' in args:
        i = args.index('--sheet'); out = args[i + 1]; del args[i:i + 2]
    if args == ['--all']:
        d = os.path.join(ROOT, 'assets', 'icons')
        args = [os.path.join(d, f) for f in sorted(os.listdir(d)) if f.endswith('.png')]
    paths = []
    for a in args:
        paths.append(os.path.join(a, 'app', 'icon.png') if os.path.isdir(a) else a)
    if not paths:
        sys.exit(__doc__)
    bad = 0
    for p in paths:
        problems = check(p)
        print('%s %s' % ('FAIL' if problems else 'ok  ', os.path.relpath(p)))
        for q in problems:
            print('       ' + q)
        bad += bool(problems)
    if out:
        sheet(paths, out); print('contact sheet written to', out)
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
