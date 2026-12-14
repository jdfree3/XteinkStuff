"""Pack every picture the game draws in four tone into the package data section.

    python3 apps/marginalia/tools/pack_art.py

Writes app/data/art1.txt, art2.txt ... and app/src/artindex.lua (both generated; do not edit).

Pictures are 2 bits a pixel (0 black, 1 and 2 greys, 3 white), rows padded to whole bytes, base64.
Each handpic_ and ally_ picture also has a 1 bit copy d_NAME (1 = black, index entry ends in 1) for the
paper layer.
art.txt is a record file: every line is '|' plus exactly 400 characters, so xtpack keeps it as fixed
length records (stride 402) and the game seeks straight to a picture's first line with
ctx.package. After the '|' each line carries its record number in three marker characters that are
not base64 (MARK, base 20), then 397 base64 characters; a picture's last line is padded with '.'.
The base64 decoder skips the markers and padding; the game checks the markers to tell whether
seeking works on the device. artindex.lua maps each name to { w, h, first record, record count }.

Sources:
  heroes   art/four_tone/escargot_head72.png (combat plate) and escargot_196.png (196 x 274, the hero page)
  bosses   art/bosses/*.jpg through make_bosses.make4: big_NAME 220 px, lane_NAME 96 px, four tone;
           the Blot stays 1 bit (make_bosses.make), stored with only black and white
  foes     art/prepped/lane_NAME.png (84 square, elites 72 x 96) and big_NAME.png (220 wide)
  allies   art/prepped/ally_NAME.png (62 x 58) and cardview_NAME.png (136 square, the full card view);
           card_NAME.png (92 square) is left out: nothing draws it yet
  icons    art/prepped/icon24/36/48/96_NAME.png
  tokens   the 1 bit sprites foe_snail_squire and ally_sapling from art/gen/spritedata.lua, so the lane
           strips can hold them (stored as lane_snail_squire, ally_sapling); the Kit has its engraving
"""
import base64, os, re, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
PREP = os.path.join(ROOT, 'art', 'prepped')
LINE = 400
MARK = '!$%&*,-:;<>?@[]^_`{}~'
DATA = LINE - 3


def mark(n):
    return MARK[n // 400] + MARK[n // 20 % 20] + MARK[n % 20]


def to2(im):
    """PIL L image -> packed 2 bit rows (MSB first, 3 = white)."""
    im = im.convert('L')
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
    return w, h, bytes(raw)


def sprite_1bit(name):
    """Decode a 1 bit sprite from art/gen/spritedata.lua into an L image."""
    s = open(os.path.join(ROOT, 'art', 'gen', 'spritedata.lua')).read()
    m = re.search(r"S\['%s'\] = \{ (\d+), (\d+), '([^']*)' \}" % re.escape(name), s)
    w, h, b64 = int(m.group(1)), int(m.group(2)), m.group(3)
    z = base64.b64decode(b64)
    raw, i = bytearray(), 0
    while i < len(z):
        if z[i] == 0:
            raw += bytes(z[i + 1]); i += 2
        else:
            raw.append(z[i]); i += 1
    bw = (w + 7) // 8
    im = Image.new('L', (w, h), 255)
    p = im.load()
    for y in range(h):
        for x in range(w):
            if raw[y * bw + x // 8] & (0x80 >> (x % 8)):
                p[x, y] = 0
    return im


def collect():
    import make_bosses as MB
    pics = []   # (name, PIL image)
    # the five heroes (tools/make_heroes.py): the combat plate head and the hero page (0.4.0: all five)
    for h in ('escargot', 'thistle', 'cinnabar', 'gloss', 'scraper'):
        pics.append((h + '_head72', Image.open(os.path.join(ROOT, 'art', 'four_tone', h + '_head72.png'))))
        pics.append((h + '_196', Image.open(os.path.join(ROOT, 'art', 'four_tone', h + '_196.png'))))
    for n in MB.FOUR:
        pics.append(('big_' + n, MB.make4(n, 220)))
        pics.append(('lane_' + n, MB.make4(n, 96)))
    for nm, args in MB.CROPS.items():
        pics.append((nm, MB.make4box(*args)))
    pics.append(('big_blot', MB.make('blot', 220)))
    pics.append(('lane_blot', MB.make('blot', 96)))
    for f in sorted(os.listdir(PREP)):
        if f.endswith('.png') and not f.startswith('card_'):
            pics.append((f[:-4], Image.open(os.path.join(PREP, f))))
    pics.append(('ally_sapling', sprite_1bit('ally_sapling')))
    return pics


def to1(im):
    """Four tone L image -> 1 bit rows (MSB left, 1 = black) with a 2 x 2 ordered pattern: dark grey is
    three dots in four, light grey one in four. These go straight into the paper layer (0.3.2), so the
    card and ally engravings cost no picture of their own."""
    im = im.convert('L')
    w, h = im.size
    px = im.load()
    bw = (w + 7) // 8
    raw = bytearray(bw * h)
    pat = {1: ((1, 1), (1, 0)), 2: ((0, 0), (0, 1))}
    for y in range(h):
        for x in range(w):
            t = min(3, int(round(px[x, y] / 85.0)))
            black = t == 0 or (t in pat and pat[t][y % 2][x % 2])
            if black:
                raw[y * bw + x // 8] |= 0x80 >> (x % 8)
    return w, h, bytes(raw)


ONE_BIT = ('handpic_', 'ally_', 'fallen_', 'icon18_', 'icon26_', 'icon36_')


# The device stopped showing every picture when art.txt grew past 1 MiB (0.4.0, 1.06 MB, Dec 14 2026;
# 972 KB worked). The pictures are split over files of at most CAP records (about 640 KB each); a
# picture never spans two files, and record numbers (and markers) start at 0 in each file.
CAP = 1600


def main():
    pics = collect()
    files, idx = [[]], []
    work = [(name, im, 2) for name, im in pics]
    work += [('d_' + name, im, 1) for name, im in pics if name.startswith(ONE_BIT) or name.endswith(('_head72', '_196'))]
    for name, im, depth in work:
        w, h, raw = to2(im) if depth == 2 else to1(im)
        b = base64.b64encode(raw).decode()
        n = (len(b) + DATA - 1) // DATA
        b = b.ljust(n * DATA, '.')
        if len(files[-1]) + n > CAP:
            files.append([])
        lines = files[-1]
        first = len(lines)
        for i in range(n):
            lines.append('|' + mark(first + i) + b[i * DATA:(i + 1) * DATA])
        idx.append("I['%s'] = { %d, %d, %d, %d, %d, %d }" % (name, w, h, first, n, 1 if depth == 1 else 2, len(files)))
    names = ['art%d.txt' % (i + 1) for i in range(len(files))]
    data = os.path.join(ROOT, 'app', 'data')
    os.makedirs(data, exist_ok=True)
    for f in os.listdir(data):
        if f.startswith('art') and f.endswith('.txt'):
            os.remove(os.path.join(data, f))
    for nm, lines in zip(names, files):
        assert len(lines) < 8000
        for l in lines:
            assert len(l) == LINE + 1
        open(os.path.join(data, nm), 'w').write('\n'.join(lines) + '\n')
        assert os.path.getsize(os.path.join(data, nm)) < 900 * 1024
    lua = ['-- generated by tools/pack_art.py: pictures in data/art1.txt, art2.txt ... (name -> w, h, first record,',
           '-- records, bits, file); do not edit',
           'local I = {}', "I._files, I._stride, I._mark = { %s }, %d, '%s'" % (
               ', '.join("'%s'" % n for n in names), LINE + 2, MARK)] + idx + ['return I']
    open(os.path.join(ROOT, 'app', 'src', 'artindex.lua'), 'w').write('\n'.join(lua) + '\n')
    print('%s: %s records, %s bytes; %d pictures; artindex.lua %d bytes' % (
        ', '.join(names), '/'.join(str(len(f)) for f in files),
        '/'.join(str(os.path.getsize(os.path.join(data, n))) for n in names), len(pics),
        os.path.getsize(os.path.join(ROOT, 'app', 'src', 'artindex.lua'))))


if __name__ == '__main__':
    main()
