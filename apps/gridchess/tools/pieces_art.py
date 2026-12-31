"""Josh's chess pieces: an original flat, rounded Staunton style set, drawn from curves (nothing traced).
piece('N', 48) gives (ink, mask) as 1 bit PIL images: ink is what is drawn black, mask is what is cleared
to white first (the silhouette plus a thin halo, so a piece stands out on a dotted square).
Run this file to write a sheet to /tmp/pieces.png."""
import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops
S = 10                       # work at 1000 px for a 100 unit grid

def curve(*segs):
    """points along cubic segments: first item is the start point, then (c1, c2, end) or a plain point"""
    pts = [segs[0]]
    for s in segs[1:]:
        if len(s) == 2: pts.append(s); continue
        p0, (c1, c2, p1) = pts[-1], s
        for i in range(1, 25):
            t = i / 24; u = 1 - t
            pts.append(tuple(u**3*p0[k] + 3*u*u*t*c1[k] + 3*u*t*t*c2[k] + t**3*p1[k] for k in (0, 1)))
    return pts
def mirror(pts): return pts + [(100 - x, y) for x, y in reversed(pts)]

class Art:
    def __init__(s): s.sil = Image.new('L', (1000, 1000), 0); s.d = ImageDraw.Draw(s.sil); s.lines = []; s.cuts = []; s.holes = []
    def poly(s, pts): s.d.polygon([(x*S, y*S) for x, y in pts], fill=255)
    def disc(s, x, y, r): s.d.ellipse(((x-r)*S, (y-r)*S, (x+r)*S, (y+r)*S), fill=255)
    def slab(s, x0, y0, x1, y1, r): s.d.rounded_rectangle((x0*S, y0*S, x1*S, y1*S), r*S, fill=255)
    def base(s, w=31, foot=94):
        s.slab(50-w, foot-13, 50+w, foot, 5)
        s.lines.append(((50-w+5, foot-13), (50+w-5, foot-13)))

def pawn():
    a = Art(); a.disc(50, 27, 16.5); a.slab(30, 41, 70, 54, 6)
    a.poly(mirror(curve((40, 50), ((40, 64), (29, 70), (24, 84)), (24, 88)))); a.base(29); return a
def rook():
    a = Art()
    a.poly([(23, 12), (35, 12), (35, 20), (44, 20), (44, 12), (56, 12), (56, 20), (65, 20), (65, 12), (77, 12), (77, 31), (69, 38), (31, 38), (23, 31)])
    a.poly(mirror(curve((33, 36), ((33, 58), (31, 70), (26, 84)))))
    a.lines.append(((32, 38), (68, 38))); a.base(32); return a
def bishop():
    a = Art(); a.disc(50, 11, 8)
    a.poly(mirror(curve((50, 15), ((34, 23), (22, 38), (25, 52)), ((29, 60), (34, 64), (39, 67)), (39, 70), ((38, 76), (32, 80), (28, 84)))))
    a.slab(30, 62, 70, 73, 5)
    a.cuts.append(((60, 27), (49, 45))); a.base(31); return a
def queen():
    a = Art()
    tips = [(12, 28), (34, 14), (66, 14), (88, 28)]
    pts = [(27, 84), (21, 62), (9, 28), (16, 26), (33, 46), (30, 14), (39, 13), (50, 42), (61, 13), (70, 14), (67, 46), (84, 26), (91, 28), (79, 62), (73, 84)]
    a.poly(pts)
    for x, y in tips: a.disc(x, y, 8)
    a.lines.append(((25, 69), (75, 69))); a.base(32); return a
def king():
    a = Art(); a.slab(43.5, 1, 56.5, 44, 3); a.slab(36, 7, 64, 19.5, 3)
    a.poly(mirror(curve((50, 41), ((44, 24), (11, 22), (11, 45)), ((12, 60), (24, 66), (27, 84)))))
    a.lines.append(((27, 70), (73, 70))); 
    a.base(32); return a
def knight():
    a = Art()
    a.poly(curve((28, 84), ((28, 70), (46, 64), (48, 50)), ((42, 54), (36, 54), (31, 60)), ((27, 65), (19, 64), (15, 57)), ((13, 52), (20, 44), (24, 36)),
                 ((27, 27), (32, 22), (38, 19)), (38, 7), (50, 16), ((74, 18), (86, 42), (80, 84))))
    a.holes.append((36, 33, 3.6)); a.lines.append(((61, 27), (70, 40))); a.lines.append(((70, 40), (72, 58))); a.base(31); return a
SHAPES = {'p': pawn, 'r': rook, 'b': bishop, 'q': queen, 'k': king, 'n': knight}

def piece(ch, size, stroke=None, halo=2):
    a = SHAPES[ch.lower()](); white = ch.isupper(); n = size + 2*halo + 2
    st = stroke or max(2, round(size / 24)); u = 1000 / size           # work pixels per final pixel
    def lines(items, w):
        im = Image.new('L', (1000, 1000), 0); d = ImageDraw.Draw(im); w = int(w*u)
        for (x0, y0), (x1, y1) in items:
            d.line((x0*S, y0*S, x1*S, y1*S), fill=255, width=w)
            for x, y in ((x0, y0), (x1, y1)): d.ellipse((x*S-w/2, y*S-w/2, x*S+w/2, y*S+w/2), fill=255)
        return im
    sil = a.sil
    if a.cuts: sil = ImageChops.subtract(sil, lines(a.cuts, max(2, size/15)))
    det = lines(a.lines, st*0.8 if white else max(1.3, st*0.62)); dots = Image.new('L', (1000, 1000), 0)
    for x, y, r in a.holes: ImageDraw.Draw(dots).ellipse(((x-r)*S, (y-r)*S, (x+r)*S, (y+r)*S), fill=255)
    if white:
        k = int(st*u)//2*2 + 1
        small = sil.resize((500, 500), Image.BOX); er = small
        for _ in range(1): er = er.filter(ImageFilter.MinFilter(k//2*2//2*2 + 1))
        er = er.resize((1000, 1000), Image.BILINEAR)
        ink = ImageChops.lighter(ImageChops.subtract(sil, er), ImageChops.multiply(ImageChops.lighter(det, dots), sil))
    else: ink = ImageChops.subtract(ImageChops.subtract(sil, det), dots)
    def down(im):
        o = Image.new('L', (n, n), 0); o.paste(im.resize((size, size), Image.BOX), (halo+1, halo+1))
        return o.point(lambda v: 255 if v >= 118 else 0)
    ink, solid = down(ink), down(a.sil)
    mask = solid.filter(ImageFilter.MaxFilter(3))
    for _ in range(halo-1): mask = mask.filter(ImageFilter.MaxFilter(3))
    return ink.convert('1'), mask.convert('1')

if __name__ == '__main__':
    sh = Image.new('1', (6*64+20, 2*64+140), 1); px = sh.load()
    for c in range(6):
        for r in range(2):
            if (c + r) % 2:
                for y in range(64):
                    for x in range(64):
                        if x % 2 == 0 and y % 2 == 0: px[10+c*64+x, 5+r*64+y] = 0
            ink, m = piece('kqrbnp'[c] if r == 0 else 'KQRBNP'[c], 54)
            at = (10+c*64+(64-ink.width)//2, 5+r*64+(64-ink.width)//2); sh.paste(1, at, m); sh.paste(0, at, ink)
    for i, c in enumerate('nkPp'):
        ink, m = piece(c, 104, 3); sh.paste(0, (i*100, 136), ink)
    sh.convert('L').resize((sh.width*2, sh.height*2), Image.NEAREST).save('/tmp/pieces.png')
