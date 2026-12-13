#!/usr/bin/env python3
"""Render assets/icons/svg/<app_id>.svg to assets/icons/<app_id>.png (96x96, 1 bit, black on white).

usage: python3 tools/make_icons.py [app_id ...]     (no arguments: every SVG)

Needs one SVG renderer on the PATH: rsvg-convert (librsvg), inkscape, or the cairosvg Python package,
plus pillow. The SVG viewBox is 64x64; see docs/icon-style.md for the style rules.
"""
import io, os, shutil, subprocess, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG = os.path.join(ROOT, 'assets', 'icons', 'svg')
OUT = os.path.join(ROOT, 'assets', 'icons')
SIZE = 96
THRESHOLD = 140   # grey level below which a pixel becomes black (anti aliased edges round to ink)


def render(svg_path):
    if shutil.which('rsvg-convert'):
        data = subprocess.run(['rsvg-convert', '-w', str(SIZE), '-h', str(SIZE), svg_path], check=True,
                              capture_output=True).stdout
    elif shutil.which('inkscape'):
        data = subprocess.run(['inkscape', svg_path, '-w', str(SIZE), '-h', str(SIZE), '--export-type=png',
                               '--export-filename=-'], check=True, capture_output=True).stdout
    else:
        try:
            import cairosvg
        except ImportError:
            sys.exit('need rsvg-convert, inkscape or cairosvg to render the SVG icons')
        data = cairosvg.svg2png(url=svg_path, output_width=SIZE, output_height=SIZE)
    im = Image.open(io.BytesIO(data)).convert('RGBA')
    bg = Image.new('RGBA', im.size, (255, 255, 255, 255))
    bg.alpha_composite(im)
    return bg.convert('L').point(lambda v: 0 if v < THRESHOLD else 255).convert('1')


def main():
    ids = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(SVG) if f.endswith('.svg') and not f.startswith('_'))
    for i in ids:
        render(os.path.join(SVG, i + '.svg')).save(os.path.join(OUT, i + '.png'))
        print('wrote assets/icons/%s.png' % i)


if __name__ == '__main__':
    main()
