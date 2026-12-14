"""The book cover title screen of Marginalia as SVG: cover board, perspective spine, filigree,
five ink medallion, occult seals, button plaques and ribbon. Text is drawn by the game on top.
Ported from the mockup generator; edit here, then run make_sprites.py."""
import math
CX = 256
def corner(x, y, sx, sy):
    # the filigree corner from the title page, origin at the frame corner; sx, sy = +1 or -1 mirror
    return ('<g transform="translate(%g %g) scale(%d %d) translate(-10 -10)">'
            '<path d="M10 40V20.5Q10 10 20.5 10H40M40 10C31.6 15.4 26.5 28 34 31C39.1 32.8 40.6 25 35.8 23.2M10 40C15.4 31.6 28 26.5 31 34C32.8 39.1 25 40.6 23.2 35.8M16.6 16.6L22.6 22.6" '
            'fill="none" stroke="#000" stroke-width="1.3" stroke-linecap="round"></path></g>') % (x, y, sx, sy)
L, T, R, B = 66, 26, 448, 756          # the face frame
g = []
# cover board, spine in perspective (its outer edge is shorter, so it recedes), pages only along the bottom
g.append('<path d="M50 8H452Q464 8 464 20V764Q464 776 452 776H50Z" fill="#fff" stroke="#000" stroke-width="2.4" stroke-linejoin="round"></path>')
g.append('<path d="M8 36L50 8V776L8 748Z" fill="#fff" stroke="#000" stroke-width="2.4" stroke-linejoin="round"></path>')
g.append('<path d="M56 8V776" fill="none" stroke="#000" stroke-width="1.4"></path>')
g.append('<path d="M60 14V770" fill="none" stroke="#000" stroke-width="1" stroke-dasharray="5 4"></path>')
def yo(y): return 36 + (y - 8) * 0.927
for y in (80, 230, 380, 530, 680):
    g.append('<path d="M8 %.1fL50 %dV%dL8 %.1fZ" fill="url(#hatch)" stroke="#000" stroke-width="1.6" stroke-linejoin="round"></path>' % (yo(y), y, y + 8, yo(y) + 8))
# diamonds between the bands, sheared like the bands so they turn with the spine's perspective
for y in (155, 305, 455, 605):
    yc = (y + yo(y)) / 2
    sl = (y - yo(y)) / 42.0                      # the band's slope here: rise over the spine's width
    a, b = 9.0, 8.0                              # half width along the band, half height along the spine
    pts = [(29 - a, yc - a * sl), (29, yc - b), (29 + a, yc + a * sl), (29, yc + b)]
    g.append('<path d="M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ" fill="none" stroke="#000" stroke-width="1.2"></path>' % tuple(v for p in pts for v in p))
# face frame, double rule and four corners
g.append('<path d="M%d %dH%d M%d %dH%d M%d %dV%d M%d %dV%d" fill="none" stroke="#000" stroke-width="1.5"></path>' % (L+40, T, R-40, L+40, B, R-40, L, T+40, B-40, R, T+40, B-40))
g.append('<path d="M%d %dH%d M%d %dH%d M%d %dV%d M%d %dV%d" fill="none" stroke="#000" stroke-width="1"></path>' % (L+40, T+4.5, R-40, L+40, B-4.5, R-40, L+4.5, T+40, B-40, R-4.5, T+40, B-40))
g.append(corner(L, T, 1, 1)); g.append(corner(R, T, -1, 1)); g.append(corner(L, B, 1, -1)); g.append(corner(R, B, -1, -1))
# title ornament under the name
g.append('<g transform="translate(%d 158)"><path d="M-140 0H-24M24 0H140" stroke="#000" stroke-width="1.3" fill="none"></path><path d="M-18.8 0C-9.8 -9 1 -9 5.5 0M18.8 0C9.8 -9 -1 -9 -5.5 0M0 -8.1L4.5 0L0 8.1L-4.5 0Z" fill="none" stroke="#000" stroke-width="1.3"></path></g>' % CX)
# medallion
cy = 268
g.append('<g transform="translate(%d %d)">' % (CX, cy))
g.append('<circle r="96" fill="none" stroke="#000" stroke-width="2"></circle><circle r="80" fill="none" stroke="#000" stroke-width="1.3"></circle>')
g.append('<circle r="88" fill="none" stroke="url(#hatchL)" stroke-width="16"></circle>'.replace('hatchL', 'hatch'))
g.append('<circle r="72" fill="none" stroke="#000" stroke-width="1" stroke-dasharray="2 4"></circle>')
# ceremonial seals and sparkles around the medallion, mirrored left and right
def penta(R, w=1.2):
    pts = [(R * math.sin(i * 2 * math.pi / 5), -R * math.cos(i * 2 * math.pi / 5)) for i in range(5)]
    return '<path d="M%s Z" fill="none" stroke="#000" stroke-width="%s" stroke-linejoin="round"></path>' % ('L'.join('%.1f %.1f' % pts[(i * 2) % 5] for i in range(5)), w)
def seal(x, y, r, inner):
    return ('<g transform="translate(%.1f %.1f)"><circle r="%g" fill="#fff" stroke="#000" stroke-width="1.7"></circle><circle r="%g" fill="none" stroke="#000" stroke-width="0.9"></circle>'
            '<path d="%s" stroke="#000" stroke-width="1.2"></path>%s</g>') % (x, y, r, r - 3.5,
            ''.join('M%.1f %.1fL%.1f %.1f' % (r * math.cos(k * math.pi / 8), r * math.sin(k * math.pi / 8), (r + 3) * math.cos(k * math.pi / 8), (r + 3) * math.sin(k * math.pi / 8)) for k in range(16)), inner)
EYE = '<path d="M-8 0Q0 -7 8 0Q0 7 -8 0Z" fill="#fff" stroke="#000" stroke-width="1.2"></path><circle r="2.4" fill="#000"></circle>'
MOON = '<path d="M3 -8A8 8 0 1 0 3 8A6 6 0 1 1 3 -8Z" fill="none" stroke="#000" stroke-width="1.3" stroke-linejoin="round"></path><circle cx="6" cy="0" r="1.3" fill="#000"></circle>'
SUNSEAL = '<circle r="3" fill="#000"></circle><path d="M0 -9V-5M0 9V5M-9 0H-5M9 0H5M-6.4 -6.4L-3.5 -3.5M6.4 6.4L3.5 3.5M6.4 -6.4L3.5 -3.5M-6.4 6.4L-3.5 3.5" stroke="#000" stroke-width="1.2"></path>'
def spark(x, y, z):
    return '<path d="M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" fill="#000"></path>' % (
        x, y - z, x + 0.12 * z, y - 0.12 * z, x + z, y, x + 0.12 * z, y + 0.12 * z, x, y + z, x - 0.12 * z, y + 0.12 * z, x - z, y, x - 0.12 * z, y - 0.12 * z, x, y - z)
def link(x0, y0, x1, y1, bow):
    # a pair of fine lines from the ring to a seal
    out = []
    for o in (-2.5, 2.5):
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy); nx, ny = -dy / L, dx / L
        out.append('<path d="M%.1f %.1fQ%.1f %.1f %.1f %.1f" fill="none" stroke="#000" stroke-width="1"></path>' % (
            x0 + nx * o, y0 + ny * o, (x0 + x1) / 2 + nx * (o + bow), (y0 + y1) / 2 + ny * (o + bow), x1 + nx * o * 0.6, y1 + ny * o * 0.6))
    return ''.join(out)
# regular band of ticks and diamonds on the outer ring
for k in range(72):
    a = math.radians(k * 5)
    r1 = 106 if k % 6 == 0 else (103.5 if k % 2 == 0 else 102)
    g.append('<path d="M%.1f %.1fL%.1f %.1f" stroke="#000" stroke-width="%s"></path>' % (98 * math.cos(a), 98 * math.sin(a), r1 * math.cos(a), r1 * math.sin(a), '1.3' if k % 6 == 0 else '0.9'))
for sx in (1, -1):
    # axis seal with pentagram, small outer seal
    g.append('<path d="M%d 0H%d" stroke="#000" stroke-width="1"></path>' % (sx * 107, sx * 113))
    g.append(link(sx * 107, 0, sx * 117, 0, 0))
    g.append(seal(sx * 134, 0, 17, penta(9.5)))
    g.append('<path d="M%d 0H%d" stroke="#000" stroke-width="1.2"></path>' % (sx * 151, sx * 160))
    g.append(seal(sx * 169, 0, 9, '<circle r="2" fill="#000"></circle>'))
    g.append(spark(sx * 192, 0, 5))
    # diagonal seals: eye above, moon below
    for sy, inner in ((-1, EYE), (1, MOON)):
        px, py = sx * 104, sy * 78
        ang = math.atan2(py, px)
        g.append(link(99 * math.cos(ang), 99 * math.sin(ang), px - 15 * math.cos(ang), py - 15 * math.sin(ang), 3 * sx * sy))
        g.append(seal(px, py, 14, inner))
        g.append(spark(sx * 146, sy * 52, 6))
        g.append(spark(sx * 168, sy * 84, 4.5))
        g.append(spark(sx * 128, sy * 96, 3.5))
        for dx, dy in ((158, 64), (176, 38), (140, 82), (186, 70)):
            g.append('<circle cx="%d" cy="%d" r="1.4" fill="#000"></circle>' % (sx * dx, sy * dy))
ICON = {
 'sun': '<g fill="none" stroke="#000" stroke-width="1.6"><circle cx="10" cy="10" r="4"></circle><path d="M10 1V4M10 16V19M1 10H4M16 10H19M3.6 3.6L5.7 5.7M14.3 14.3L16.4 16.4M16.4 3.6L14.3 5.7M3.6 16.4L5.7 14.3"></path></g>',
 'flame': '<path d="M10 2Q16 8 14 13Q13 18 10 18Q6 18 6 13Q6 9 9 10Q8 6 10 2Z" fill="none" stroke="#000" stroke-width="1.6"></path>',
 'quill': '<path d="M4 18L14 4Q18 1 17 6L7 17ZM4 18L6 15" fill="none" stroke="#000" stroke-width="1.6"></path>',
 'leaf': '<path d="M3 17Q3 4 17 3Q16 17 3 17ZM3 17L12 8" fill="none" stroke="#000" stroke-width="1.8"></path>',
 'drop': '<path d="M10 2Q16 10 16 13Q16 18 10 18Q4 18 4 13Q4 10 10 2Z" fill="url(#xhatch)" stroke="#000" stroke-width="1.6"></path>'}
order = ['sun', 'flame', 'quill', 'leaf', 'drop']      # Gilt, Vermilion, Gall, Verdigris, Lampblack
rr, ro = 52, 29          # roundel radius 29: the game draws each ink's 36 px engraving inside it
cs = [(rr * math.cos(-math.pi / 2 + i * 2 * math.pi / 5), rr * math.sin(-math.pi / 2 + i * 2 * math.pi / 5)) for i in range(5)]
star = 'M' + 'L'.join('%.1f %.1f' % cs[(i * 2) % 5] for i in range(5)) + 'Z'
g.append('<path d="%s" fill="none" stroke="#000" stroke-width="1.3" stroke-linejoin="round"></path>' % star)
for (x, y), nm in zip(cs, order):
    # rings only: the picture (36 x 36, corners 25.5 from the centre) sits inside the inner ring
    g.append('<circle cx="%.1f" cy="%.1f" r="%d" fill="#fff" stroke="#000" stroke-width="1.8"></circle><circle cx="%.1f" cy="%.1f" r="%d" fill="none" stroke="#000" stroke-width="0.9"></circle>' % (x, y, ro, x, y, ro - 3))
g.append('<path d="M0 -9L7 0L0 9L-7 0Z" fill="#fff" stroke="#000" stroke-width="1.3"></path>')
g.append('</g>')
# plaques: double frame with rivets
def plaque(x, y, w, h, heavy):
    s = []
    s.append('<rect x="%g" y="%g" width="%g" height="%g" rx="5" fill="#fff" stroke="#000" stroke-width="%g"></rect>' % (x, y, w, h, 3 if heavy else 2))
    s.append('<rect x="%g" y="%g" width="%g" height="%g" rx="2" fill="none" stroke="#000" stroke-width="1"></rect>' % (x + 5, y + 5, w - 10, h - 10))
    for rx in (x + 11, x + w - 11):
        for ry in (y + 11, y + h - 11):
            s.append('<circle cx="%g" cy="%g" r="2.2" fill="none" stroke="#000" stroke-width="1.2"></circle>' % (rx, ry))
    return ''.join(s)
# Practice Fight, Choose Encounter, then Settings and Device Test side by side (0.1.8)
PL = [(106, 410, 300, 70, True), (106, 496, 300, 50, False), (106, 558, 145, 50, False), (261, 558, 145, 50, False)]
for x, y, w, h, heavy in PL:
    g.append(plaque(x, y, w, h, heavy))
# ribbon banner, outline only
g.append('<path d="M86 636H426L412 654L426 672H86L100 654Z" fill="#fff" stroke="#000" stroke-width="1.6" stroke-linejoin="round"></path><path d="M92 641H420M92 667H420" stroke="#000" stroke-width="1" fill="none"></path>')

DEFS = ('<defs><pattern id="xhatch" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><path d="M0 0V5M0 0H5" stroke="#000" stroke-width="1"></path></pattern>'
        '<pattern id="hatch" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="5" stroke="#000" stroke-width="1.2"></line></pattern></defs>')
SVG = ('<svg width="480" height="800" viewBox="0 0 480 800" style="position:absolute;left:0;top:0">%s%s</svg>' % (DEFS, ''.join(x for x in g if x)))
PLAQUES = PL
