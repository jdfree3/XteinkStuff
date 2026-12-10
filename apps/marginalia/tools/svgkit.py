"""SVG building blocks shared with the Marginalia mockups: torn pages, filigree frames, seals,
ribbons and icons. Used by make_sprites.py."""
import random, json, math
FF = "'IM Fell English SC',serif"
LINK = '<link href="https://fonts.googleapis.com/css2?family=IM+Fell+English+SC&display=swap" rel="stylesheet">'
DEFS = ('<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs>'
        '<pattern id="hatch" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="5" stroke="#000" stroke-width="1.2"></line></pattern>'
        '<pattern id="xhatch" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><path d="M0 0V5M0 0H5" stroke="#000" stroke-width="1"></path></pattern>'
        '<pattern id="hatchL" width="13" height="13" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="13" stroke="#000" stroke-width="3"></line></pattern>'
        '<pattern id="xhatchL" width="13" height="13" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><path d="M0 0V13M0 0H13" stroke="#000" stroke-width="3"></path></pattern>'
        '</defs></svg>')

def f1(v): return ('%.1f' % v).rstrip('0').rstrip('.')

def torn_path(w, h, seed, heavy=5.0, m=2.0):
    """Outline of a page torn along its left (binding) edge, deckled lightly elsewhere."""
    r = random.Random(seed)
    pts, fibers = [], []
    x = m + heavy
    while x < w - m - 3:  # top: light deckle
        pts.append((x, m + r.uniform(0, 2))); x += r.uniform(4, 8)
    y = m + 2
    while y < h - m - 3:  # right
        pts.append((w - m - r.uniform(0, 1.4), y)); y += r.uniform(6, 10)
    x = w - m - 2
    while x > m + heavy:  # bottom
        pts.append((x, h - m - r.uniform(0, 1.4))); x -= r.uniform(5, 9)
    y = h - m - 2
    while y > m + 2:  # left: the torn binding edge
        d = r.uniform(0, heavy * .6)
        if r.random() < 0.3: d = heavy * .6 + r.uniform(0, heavy)
        pts.append((m + d, y))
        fibers.append((m + d + 2.2 + r.uniform(0, 1.2), y))
        y -= r.uniform(2.5, 6)
    d = 'M' + ' L'.join(f1(a) + ' ' + f1(b) for a, b in pts) + 'Z'
    fib = 'M' + ' L'.join(f1(a) + ' ' + f1(b) for a, b in fibers)
    return d, fib

def corner(cx, cy, sx, sy, s):
    k = lambda a, b: '%s %s' % (f1(cx + sx * s * a), f1(cy + sy * s * b))
    p = ('M' + k(0, 1) + 'V' + f1(cy + sy * s * .35) + 'Q' + k(0, 0) + ' ' + k(.35, 0) + 'H' + f1(cx + sx * s)
         + 'M' + k(1, 0) + 'C' + k(.72, .18) + ' ' + k(.55, .6) + ' ' + k(.8, .7) + 'C' + k(.97, .76) + ' ' + k(1.02, .5) + ' ' + k(.86, .44)
         + 'M' + k(0, 1) + 'C' + k(.18, .72) + ' ' + k(.6, .55) + ' ' + k(.7, .8) + 'C' + k(.76, .97) + ' ' + k(.5, 1.02) + ' ' + k(.44, .86)
         + 'M' + k(.22, .22) + 'L' + k(.42, .42))
    return p

def fleuron(cx, cy, s, up=1):
    k = lambda a, b: '%s %s' % (f1(cx + s * a), f1(cy + up * s * b))
    return ('M' + k(-1.6, 0) + 'C' + k(-1.1, -.5) + ' ' + k(-.5, -.5) + ' ' + k(-.25, 0) + 'M' + k(1.6, 0) + 'C' + k(1.1, -.5) + ' ' + k(.5, -.5) + ' ' + k(.25, 0)
            + 'M' + k(0, -.45) + 'L' + k(.25, 0) + 'L' + k(0, .45) + 'L' + k(-.25, 0) + 'Z')

def frame(w, h, ink, inset, s, sw=1.1, tear=5):
    x0, y0, x1, y1 = inset + tear * .7, inset, w - inset, h - inset
    rules = ('M%s %sH%s M%s %sH%s M%s %sV%s M%s %sV%s' % (
        f1(x0 + s), f1(y0), f1(x1 - s), f1(x0 + s), f1(y1), f1(x1 - s), f1(x0), f1(y0 + s), f1(y1 - s), f1(x1), f1(y0 + s), f1(y1 - s)))
    orn = corner(x0, y0, 1, 1, s) + corner(x1, y0, -1, 1, s) + corner(x0, y1, 1, -1, s) + corner(x1, y1, -1, -1, s)
    extra, fill = '', ''
    g = 3 if s < 20 else 4.5
    if ink == 'gilt':  # double rule with a line of dots
        extra = 'M%s %sH%s M%s %sH%s M%s %sV%s M%s %sV%s' % (
            f1(x0 + s), f1(y0 + g), f1(x1 - s), f1(x0 + s), f1(y1 - g), f1(x1 - s), f1(x0 + g), f1(y0 + s), f1(y1 - s), f1(x1 - g), f1(y0 + s), f1(y1 - s))
    elif ink == 'verm':  # hatched band between two rules
        fill = '<path d="M%s %sH%sV%sH%sZ M%s %sH%sV%sH%sZ" fill="url(#hatch)" fill-rule="evenodd" stroke="#000" stroke-width="%s"></path>' % (
            f1(x0 + s), f1(y0), f1(x1 - s), f1(y0 + g + 1), f1(x0 + s), f1(x0 + s), f1(y1 - g - 1), f1(x1 - s), f1(y1), f1(x0 + s), sw)
    elif ink == 'gall':  # long quill flourishes from each corner
        L = s * 1.9
        extra = ('M%s %sC%s %s %s %s %s %s' % (f1(x0 + s), f1(y0), f1(x0 + s + L * .4), f1(y0 + 4), f1(x0 + s + L * .7), f1(y0 - 2), f1(x0 + s + L), f1(y0 + 2))
                 + 'M%s %sC%s %s %s %s %s %s' % (f1(x1 - s), f1(y1), f1(x1 - s - L * .4), f1(y1 - 4), f1(x1 - s - L * .7), f1(y1 + 2), f1(x1 - s - L), f1(y1 - 2)))
    elif ink == 'verd':  # leaves strung along the rules
        n = int((x1 - x0 - 2 * s) // (s * .9))
        for i in range(n):
            px = x0 + s + (i + .5) * (x1 - x0 - 2 * s) / n
            for py, dirn in ((y0, 1), (y1, -1)):
                side = 1 if i % 2 else -1
                extra += 'M%s %sq%s %s %s %s q%s %s %s %s' % (f1(px), f1(py), f1(2 * side), f1(-3 * dirn * side), f1(5 * side), f1(-2 * dirn * side), f1(-1 * side), f1(3 * dirn * side), f1(-5 * side), f1(2 * dirn * side))
        m2 = int((y1 - y0 - 2 * s) // (s * .9))
        for i in range(m2):
            py = y0 + s + (i + .5) * (y1 - y0 - 2 * s) / m2
            for px, dirn in ((x0, 1), (x1, -1)):
                side = 1 if i % 2 else -1
                extra += 'M%s %sq%s %s %s %s q%s %s %s %s' % (f1(px), f1(py), f1(-3 * dirn * side), f1(2 * side), f1(-2 * dirn * side), f1(5 * side), f1(3 * dirn * side), f1(-1 * side), f1(2 * dirn * side), f1(-5 * side))
    elif ink == 'lamp':  # cross hatched corner triangles
        t = s * .95
        fill = '<path d="M%s %sh%sL%s %sZ M%s %sh%sL%s %sZ M%s %sh%sL%s %sZ M%s %sh%sL%s %sZ" fill="url(#xhatch)" stroke="#000" stroke-width="%s"></path>' % (
            f1(x0), f1(y0), f1(t), f1(x0), f1(y0 + t), f1(x1), f1(y0), f1(-t), f1(x1), f1(y0 + t),
            f1(x0), f1(y1), f1(t), f1(x0), f1(y1 - t), f1(x1), f1(y1), f1(-t), f1(x1), f1(y1 - t), sw)
    bot = fleuron(w / 2 + tear * .35, y1, s * .45, up=-1)
    return fill + '<path d="%s%s%s%s" fill="none" stroke="#000" stroke-width="%s" stroke-linecap="round"></path>' % (rules, orn, extra, bot, sw)

def page_svg(w, h, seed, ink='neu', inset=None, s=None, heavy=None, sw=1.1, stroke=1.4):
    inset = inset if inset is not None else (6 if w < 200 else 11)
    s = s if s is not None else (11 if w < 200 else 22)
    heavy = heavy if heavy is not None else (7 if w < 200 else 11)
    d, fib = torn_path(w, h, seed, heavy=heavy)
    return ('<svg width="%d" height="%d" viewBox="0 0 %d %d" style="position:absolute;left:0;top:0;overflow:visible" aria-hidden="true">'
            '<path d="%s" fill="#fff" stroke="#000" stroke-width="%s" stroke-linejoin="round"></path>'
            '<path d="%s" fill="none" stroke="#000" stroke-width="0.7" stroke-dasharray="1.5 2"></path>%s</svg>') % (
        w, h, w, h, d, stroke, fib, frame(w, h, ink, inset, s, sw=sw, tear=heavy))

def seal_svg(size, n=None):
    """A wax seal for the ink cost: scalloped disc with an inner ring."""
    r = size / 2; n = n or 12; pts = []
    for i in range(n * 2):
        a = math.pi * i / n; rr = r - 0.8 if i % 2 == 0 else r - 2.6
        pts.append('%s %s' % (f1(r + rr * math.cos(a)), f1(r + rr * math.sin(a))))
    return ('<svg width="%d" height="%d" viewBox="0 0 %d %d" style="position:absolute;left:0;top:0" aria-hidden="true">'
            '<path d="M%sZ" fill="#fff" stroke="#000" stroke-width="1.4" stroke-linejoin="round"></path>'
            '<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#000" stroke-width="0.9"></circle></svg>') % (
        size, size, size, size, ' L'.join(pts), f1(r), f1(r), f1(r - 5))

def banner_svg(w, h, tail=9):
    """A ribbon scroll for card names, drawn across the full width given."""
    W = w; x0, x1 = tail, W - tail
    return ('<svg width="%d" height="%d" viewBox="0 0 %d %d" style="position:absolute;left:0;top:0;overflow:visible" aria-hidden="true">'
            '<path d="M%s 4H0L4 %sL0 %sH%sZ M%s 4H%sL%s %sL%s %sH%sZ" fill="url(#hatch)" stroke="#000" stroke-width="1.1" stroke-linejoin="round"></path>'
            '<path d="M%s 0H%sQ%s %s %s %s H%sQ%s %s %s 0Z" fill="#fff" stroke="#000" stroke-width="1.3" stroke-linejoin="round"></path></svg>') % (
        W, h + 4, W, h + 4,
        f1(x0 + 3), f1((h + 4) / 2 + 2), f1(h + 4), f1(x0 + 3),
        f1(x1 - 3), f1(W), f1(W - 4), f1((h + 4) / 2 + 2), f1(W), f1(h + 4), f1(x1 - 3),
        f1(x0), f1(x1), f1(x1 + 2), f1(h / 2), f1(x1), f1(h), f1(x0), f1(x0 - 2), f1(h / 2), f1(x0))

ICON = {
 'sword': '<path d="M6 14L17 3M4 11L9 16M6 14L3 17" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round"></path>',
 'ward': '<path d="M10 2L17 5V10Q17 16 10 18Q3 16 3 10V5Z" fill="none" stroke="#000" stroke-width="2"></path>',
 'wardh': '<path d="M10 2L17 5V10Q17 16 10 18Q3 16 3 10V5Z" fill="url(#hatch)" stroke="#000" stroke-width="1.8"></path>',
 'heart': '<path d="M10 17Q2 11 3 6Q5 2 10 6Q15 2 17 6Q18 11 10 17Z" fill="none" stroke="#000" stroke-width="2"></path>',
 'leaf': '<path d="M3 17Q3 4 17 3Q16 17 3 17ZM3 17L12 8" fill="none" stroke="#000" stroke-width="1.8"></path>',
 'deck': '<path d="M3 5H13V18H3ZM6 2H17V15" fill="none" stroke="#000" stroke-width="1.8"></path>',
 'discard': '<path d="M4 4L14 2L16 15L6 17Z" fill="url(#hatch)" stroke="#000" stroke-width="1.8"></path>',
 'drop': '<path d="M10 2Q16 10 16 13Q16 18 10 18Q4 18 4 13Q4 10 10 2Z" fill="url(#xhatch)" stroke="#000" stroke-width="1.6"></path>',
 'sun': '<g fill="none" stroke="#000" stroke-width="1.6"><circle cx="10" cy="10" r="4"></circle><path d="M10 1V4M10 16V19M1 10H4M16 10H19M3.6 3.6L5.7 5.7M14.3 14.3L16.4 16.4M16.4 3.6L14.3 5.7M3.6 16.4L5.7 14.3"></path></g>',
 'flame': '<path d="M10 2Q16 8 14 13Q13 18 10 18Q6 18 6 13Q6 9 9 10Q8 6 10 2Z" fill="none" stroke="#000" stroke-width="1.6"></path>',
 'quill': '<path d="M4 18L14 4Q18 1 17 6L7 17ZM4 18L6 15" fill="none" stroke="#000" stroke-width="1.6"></path>',
 'diamond': '<path d="M10 3L17 10L10 17L3 10Z" fill="none" stroke="#000" stroke-width="1.6"></path>',
 'flourish': '<path d="M10 18V6M5 10L10 4L15 10" fill="none" stroke="#000" stroke-width="2.2"></path>',
 'hex': '<path d="M3 3H13L17 7V17H3Z" fill="none" stroke="#000" stroke-width="2"></path><path d="M10 8Q14 12 10 15Q6 12 10 8Z" fill="#000"></path>',
 'torn': '<path d="M3 3H17V17H3ZM9 3L12 9L8 12L11 17" fill="none" stroke="#000" stroke-width="2"></path>',
 'thorn': '<path d="M10 2L12 8L18 10L12 12L10 18L8 12L2 10L8 8Z" fill="none" stroke="#000" stroke-width="1.8"></path>',
 'menu': '<path d="M3 5H17M3 10H17M3 15H17" stroke="#000" stroke-width="2"></path>',
 'lock': '<path d="M6 9V6Q6 2 10 2Q14 2 14 6V9" fill="none" stroke="#000" stroke-width="2"></path><rect x="4" y="9" width="12" height="9" fill="#fff" stroke="#000" stroke-width="2"></rect><circle cx="10" cy="13" r="1.5" fill="#000"></circle>',
}
GLYPH = {'gilt': 'sun', 'verm': 'flame', 'gall': 'quill', 'verd': 'leaf', 'lamp': 'drop', 'neu': 'diamond'}

def icon(name, size=18, style=''):
    return '<svg width="%d" height="%d" viewBox="0 0 20 20" style="flex:none;%s" aria-hidden="true">%s</svg>' % (size, size, style, ICON[name])

CSS_BASE = ('body{margin:0}\na{color:#000}a:hover{color:#333}\n'
            '.hd{display:flex;align-items:center;gap:4px}\n'
            '.pc{position:absolute;box-sizing:border-box;color:#000;text-decoration:none;display:flex;flex-direction:column;align-items:center;text-align:center}\n'
            '.z{position:relative;z-index:1}\n'
            '.cost{position:absolute;z-index:2;display:flex;align-items:center;justify-content:center;font-weight:700}\n'
            '.st{position:absolute;z-index:2;box-sizing:border-box;border:1.5px solid #000;background:#fff;display:flex;align-items:center;justify-content:center}\n'
            '.atk{border-radius:50% 3px 50% 3px}.hp{border-radius:3px 3px 50% 50%}\n')

