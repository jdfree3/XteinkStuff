"""App icon: the M of the title (IM Fell English SC, as on the cover wordmark) over a short rule.
96 x 96, 1 bit, dark pixels black, no border. Run from apps/marginalia: python3 tools/make_icon.py"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
TTF = os.path.join(HERE, '..', 'assets', 'IMFellEnglishSC.ttf')
S = 8                                    # supersample, then box down so thin serifs keep their weight
big = Image.new('L', (96 * S, 96 * S), 255)
d = ImageDraw.Draw(big)
f = ImageFont.truetype(TTF, 104 * S)
x0, y0, x1, y1 = d.textbbox((0, 0), 'M', font=f)
f = ImageFont.truetype(TTF, int(104 * S * 80 * S / (x1 - x0)))     # 80 px wide
x0, y0, x1, y1 = d.textbbox((0, 0), 'M', font=f)
w, h = x1 - x0, y1 - y0
d.text(((96 * S - w) // 2 - x0, 12 * S - y0), 'M', font=f, fill=0)
d.rectangle((30 * S, 12 * S + h + 9 * S, 66 * S, 12 * S + h + 12 * S), fill=0)
small = big.resize((96, 96), Image.BOX)
a = np.asarray(small)
out = Image.fromarray(np.where(a < 150, 0, 255).astype(np.uint8)).convert('1')
out.save(os.path.join(HERE, '..', 'app', 'icon.png'))
print('M', w // S, 'x', h // S, 'px')
