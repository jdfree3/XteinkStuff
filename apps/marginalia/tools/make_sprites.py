"""Render the game's art to 1 bit sprites and four tone pictures for the device.

    python3 apps/marginalia/tools/make_sprites.py      (needs playwright with chromium, pillow)

Writes app/src/spritedata.lua and app/src/artdata.lua (the device test ramp; four tone pictures are
packed by tools/pack_art.py into app/data/art.txt). --only NAME,NAME re-renders just those sprites. Both are generated: edit this script and
the art in tools/ instead. Sprites are SVG rendered in Chromium with crisp edges at their exact
display size, thresholded to 1 bit, stored row by row (MSB left) with runs of zero bytes packed
as 0x00 <count>, then base64. Four tone pictures (black, two greys, white) are packed 2 bits per
pixel; src/art.lua turns them into 8 bit paletted BMPs on the device.
"""
import base64, json, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import svgkit as K
from art_new import ART

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MOCK = json.load(open(os.path.join(HERE, 'art_mockup.json')))
FONT = os.path.join(ROOT, 'assets', 'IMFellEnglishSC.ttf')


def art(key):
    """(viewBox, inner svg) for an art key, from the mockups or the new set."""
    if key in ART:
        return ART[key]
    a = MOCK[key]
    return a['vb'], a['g']


def svg(w, h, vb, inner, par='xMidYMid meet'):
    return ('<svg width="%d" height="%d" viewBox="%s" preserveAspectRatio="%s" style="position:absolute;left:0;top:0;overflow:visible">%s</svg>'
            % (w, h, vb, par, inner))


SPR = {}   # name -> (w, h, html)


def add(name, w, h, html):
    SPR[name] = (w, h, html)


# ---------------------------------------------------------------- card frames
INKS = ['neu', 'gilt', 'verm', 'gall', 'verd', 'lamp']
for ink in INKS:
    for v in (1, 2):
        seed = 1000 + INKS.index(ink) * 10 + v
        h = '<div style="position:absolute;left:4px;top:4px;width:112px;height:140px">%s' % K.page_svg(112, 140, seed, ink)
        h += '<div style="position:absolute;left:-4px;top:-4px">%s</div>' % K.seal_svg(30)
        h += '<div style="position:absolute;left:49px;top:-1px;width:20px;height:20px;border-radius:50%%;background:#fff;display:flex;align-items:center;justify-content:center">%s</div>' % K.icon(K.GLYPH[ink], 14)
        h += '<div style="position:absolute;left:4px;top:24px">%s</div></div>' % K.banner_svg(106, 19, 7)
        add('hand_%s_%d' % (ink, v), 116, 144, h)
    # full card for the card view: card at (8, 8) inside a 316 x 436 sprite
    h = '<div style="position:absolute;left:8px;top:8px;width:300px;height:420px">%s' % K.page_svg(300, 420, 2000 + INKS.index(ink), ink, stroke=1.6, sw=1.3)
    h += '<div style="position:absolute;left:-7px;top:-7px">%s</div>' % K.seal_svg(56, 18)
    h += '<div style="position:absolute;left:134px;top:-3px;width:32px;height:32px;border-radius:50%%;background:#fff;display:flex;align-items:center;justify-content:center">%s</div>' % K.icon(K.GLYPH[ink], 24)
    h += '<div style="position:absolute;left:46px;top:22px">%s</div>' % K.banner_svg(236, 33, 11)
    h += '<div style="position:absolute;left:24px;top:64px;width:252px;height:140px;box-sizing:border-box;border:1.5px solid #000"></div></div>'
    add('full_%s' % ink, 316, 436, h)

# ---------------------------------------------------------------- pages and frames
add('plate', 468, 104, K.page_svg(468, 104, 55, 'gilt', inset=5, s=10, heavy=5))
add('slip', 440, 76, K.page_svg(440, 76, 411, 'neu', inset=4, s=8, heavy=4))
add('slip_wide', 456, 60, K.page_svg(456, 60, 412, 'neu', inset=5, s=9, heavy=5))
add('title_frame', 480, 800, '<svg width="480" height="800" viewBox="0 0 480 800" style="position:absolute;left:0;top:0">%s</svg>' % K.frame(480, 800, 'gilt', 10, 30, sw=1.3, tear=0))
add('gutter', 480, 8, '<svg width="480" height="8" viewBox="0 0 480 8" style="position:absolute;left:0;top:0"><path d="M8 4H222M258 4H472M160 1V7M320 1V7" stroke="#000" stroke-width="1.2"></path><path d="%s" fill="none" stroke="#000" stroke-width="1.2"></path></svg>' % K.fleuron(240, 4, 11))
import cover as COVER
add('cover', 480, 800, COVER.SVG)
add('wordmark_cover', 380, 72, '<div style="position:absolute;left:0;top:0;width:380px;text-align:center;font-family:Fell;font-size:66px;line-height:72px">Marginalia</div>')
add('rule300', 300, 14, '<svg width="300" height="14" viewBox="0 0 300 14" style="position:absolute;left:0;top:0"><path d="M10 7H116M184 7H290" stroke="#000" stroke-width="1.3"></path><path d="%s" fill="none" stroke="#000" stroke-width="1.3"></path></svg>' % K.fleuron(150, 7, 18))
add('wordmark', 340, 66, '<div style="position:absolute;left:0;top:0;width:340px;text-align:center;font-family:Fell;font-size:60px;line-height:66px">Marginalia</div>')
add('page_art', 226, 304, K.page_svg(226, 304, 41, 'neu', inset=6, s=14))
add('page_scene', 456, 240, K.page_svg(456, 240, 77, 'neu', inset=7, s=16))

# ---------------------------------------------------------------- icons
for name in ['sword', 'ward', 'wardh', 'heart', 'leaf', 'deck', 'discard', 'drop', 'flourish', 'hex', 'torn', 'thorn', 'menu', 'lock', 'sun', 'flame', 'quill', 'diamond']:
    add('i_' + name, 16, 16, K.icon(name, 16).replace('style="flex:none;"', 'style="position:absolute;left:0;top:0"'))
add('i_faded', 16, 16, '<svg width="16" height="16" viewBox="0 0 20 20" style="position:absolute;left:0;top:0"><path d="M6 14L17 3M4 11L9 16M6 14L3 17" fill="none" stroke="#000" stroke-width="2.2" stroke-dasharray="3 2"></path></svg>')
def _icon20(name, inner):
    add('i_' + name, 16, 16, '<svg width="16" height="16" viewBox="0 0 20 20" style="position:absolute;left:0;top:0"><g fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % inner)
_icon20('volley', '<path d="M10 17L10 4M10 17L4 7M10 17L16 7M7 6L10 3L13 6"></path>')
_icon20('pierce', '<path d="M3 17L16 4M9 4H16V11"></path>')
_icon20('summon', '<path d="M10 18V9M10 12Q5 12 4 6Q9 6 10 12M10 9Q15 9 16 3Q11 3 10 9"></path>')
_icon20('steal', '<path d="M5 8H15L16 18H4ZM7 8Q10 1 13 8"></path>')
_icon20('aim', '<circle cx="10" cy="10" r="5.5"></circle><path d="M10 1V6M10 14V19M1 10H6M14 10H19"></path>')
_icon20('charge', '<path d="M3 4L9 10L3 16M10 4L16 10L10 16"></path>')
add('i_up', 16, 16, '<svg width="16" height="16" viewBox="0 0 20 20" style="position:absolute;left:0;top:0"><path d="M10 18V6M5 10L10 4L15 10" fill="none" stroke="#000" stroke-width="2.4"></path></svg>')
add('i_plus', 22, 22, '<svg width="22" height="22" viewBox="0 0 20 20" style="position:absolute;left:0;top:0"><path d="M10 3V17M3 10H17" stroke="#000" stroke-width="2.2"></path></svg>')
add('pip_on', 14, 14, '<svg width="14" height="14" viewBox="0 0 14 14" style="position:absolute;left:0;top:0"><circle cx="7" cy="7" r="6.5" fill="#000"></circle></svg>')
add('pip_off', 14, 14, '<svg width="14" height="14" viewBox="0 0 14 14" style="position:absolute;left:0;top:0"><circle cx="7" cy="7" r="6" fill="none" stroke="#000" stroke-width="1.5"></circle></svg>')
add('pip_cap', 14, 14, '<svg width="14" height="14" viewBox="0 0 14 14" style="position:absolute;left:0;top:0"><circle cx="7" cy="7" r="6" fill="none" stroke="#000" stroke-width="1.5" stroke-dasharray="2 2"></circle></svg>')
add('seal28', 28, 28, K.seal_svg(28, 10))
add('lane_open', 128, 128, '<svg width="128" height="128" viewBox="0 0 128 128" style="position:absolute;left:0;top:0"><circle cx="64" cy="64" r="56" fill="none" stroke="#000" stroke-width="3" stroke-dasharray="7 5"></circle><circle cx="64" cy="64" r="62" fill="none" stroke="#000" stroke-width="2"></circle></svg>')
add('falls_bar', 84, 14, '<svg width="84" height="14" viewBox="0 0 84 14" style="position:absolute;left:0;top:0"><rect x="1" y="1" width="82" height="12" fill="none" stroke="#000" stroke-width="2" stroke-dasharray="5 3"></rect></svg>')
add('ribbon', 12, 26, '<svg width="12" height="26" viewBox="0 0 12 26" style="position:absolute;left:0;top:0"><path d="M1 0H11V24L6 19L1 24Z" fill="url(#hatch)" stroke="#000" stroke-width="1.4"></path></svg>')

# ---------------------------------------------------------------- foes, allies, card pictures
FOES = {'margin_snail': 'margin_snail', 'pipe_monkey': 'monkey', 'hooded_hare': 'hooded_hare',
        'creeping_vine': 'vine', 'paper_wasp': 'paper_wasp', 'inkling': 'inkling',
        'hedge_knight': 'hedge_knight', 'snail_squire': 'snail_squire', 'green_man': 'green_man'}
for name, key in FOES.items():
    vb, inner = art(key)
    add('foe_' + name, 84, 84, svg(84, 84, vb, inner))
ALLY = {'squire': ('squire', None), 'hedgehog': ('hedgehog', None), 'paladin': ('paladin_full', '52 0 160 150'),
        'gilt_lion': ('gilt_lion', None), 'hart': ('hart', '20 0 70 64'), 'old_oak': ('old_oak', None),
        'bookworm': ('bookworm', '10 10 100 54'), 'kit': ('kit', None),
        'gargoyle': ('gargoyle', '0 -6 100 72'), 'drake': ('drake', '0 -6 100 72'), 'sapling': ('sapling', None)}
for name, (key, vb2) in ALLY.items():
    vb, inner = art(key)
    add('ally_' + name, 62, 58, svg(62, 58, vb2 or vb, inner))
# card pictures: (hand vignette art, viewBox override)
PIC = {
 'strike': ('strike', None), 'parry': ('parry', None), 'candle': ('candle', None), 'bookworm': ('bookworm', None),
 'squire': ('squire', '0 0 100 100'), 'gild': ('gild', None), 'lantern': ('lantern', None), 'shield_wall': ('shieldwall', None),
 'paladin': ('paladin', None), 'heraldry': ('heraldry', None), 'gilt_lion': ('gilt_lion', None), 'bulwark': ('bulwark', None),
 'hedgehog': ('hedgehog', None), 'warren': ('warren', None), 'bramble': ('bramble', None), 'burrow': ('burrow', None),
 'hart': ('hart', None), 'greening': ('greening', None), 'old_oak': ('old_oak', None), 'stampede': ('stampede', None),
 'stain': ('stain', None), 'gargoyle': ('gargoyle', None), 'drake': ('drake', None),
 'redraft': ('redraft', None), 'regret': ('regret', None),
}
for name, (key, vb2) in PIC.items():
    vb, inner = art(key)
    add('vig_' + name, 88, 40, svg(88, 40, vb2 or vb, inner))
    add('art_' + name, 168, 92, svg(168, 92, vb2 or vb, inner))


# ---------------------------------------------------------------- render
def page_html():
    parts = ['<html><head><style>@font-face{font-family:Fell;src:url(file://%s)}' % FONT,
             'body{margin:0;background:#fff}.s{position:absolute;overflow:hidden;background:#fff}'
             'svg,svg *{shape-rendering:crispEdges}</style></head><body>', K.DEFS]
    y = 0
    for name, (w, h, html) in SPR.items():
        parts.append('<div class="s" id="%s" style="left:0;top:%dpx;width:%dpx;height:%dpx">%s</div>' % (name, y, w, h, html))
        y += h + 4
    parts.append('</body></html>')
    return ''.join(parts), y


def pack_bits(im):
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
    return bw, base64.b64encode(bytes(out)).decode()


def render(only=None):
    """Render the sprites; with only (a list of names) re-render just those and patch them into the
    existing spritedata.lua, leaving every other sprite as it is."""
    from playwright.sync_api import sync_playwright
    global SPR
    if only:
        SPR = {k: v for k, v in SPR.items() if k in only}
    html, total = page_html()
    path = '/tmp/marginalia_sprites.html'
    open(path, 'w').write(html)
    lines = ['-- generated by tools/make_sprites.py; do not edit', 'local S = {}']
    shots = {}
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page(viewport={'width': 600, 'height': 800}, device_scale_factor=1)
        pg.goto('file://' + path)
        pg.wait_for_timeout(500)
        for name in SPR:
            el = pg.query_selector('#' + name)
            el.screenshot(path='/tmp/spr.png')
            im = Image.open('/tmp/spr.png').convert('L')
            shots[name] = im.copy()
            bw, b64 = pack_bits(im)
            lines.append("S['%s'] = { %d, %d, '%s' }" % (name, im.width, im.height, b64))
        b.close()
    lines.append('return S')
    out = os.path.join(ROOT, 'app', 'src', 'spritedata.lua')
    if only:
        old = open(out).read().split('\n')
        new = {l.split("'")[1]: l for l in lines if l.startswith("S['")}
        old = [new.get(l.split("'")[1], l) if l.startswith("S['") else l for l in old]
        open(out, 'w').write('\n'.join(old))
        print('patched', ', '.join(new), 'in', out)
        return
    open(out, 'w').write('\n'.join(lines) + '\n')
    print('wrote', out, os.path.getsize(out), 'bytes,', len(SPR), 'sprites')
    # contact sheet for review
    W = 620; x = y = rowh = 0
    sheet = Image.new('L', (W, 2400), 200)
    for name, im in shots.items():
        if im.width > 320: continue
        if x + im.width > W: x = 0; y += rowh + 6; rowh = 0
        sheet.paste(im.point(lambda v: 0 if v < 128 else 255), (x, y)); x += im.width + 6; rowh = max(rowh, im.height)
    sheet.crop((0, 0, W, y + rowh)).save('/tmp/sprites_sheet.png')


def four_tone():
    # the hero portraits moved to the package data section (tools/pack_art.py); only the device
    # test's JPEG ramp stays in code
    lines = ['-- generated by tools/make_sprites.py: the device test JPEG ramp; do not edit',
             'local A = {}']
    for name in []:
        im = Image.open(os.path.join(ROOT, 'art', 'four_tone', name + '.png')).convert('L')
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
        lines.append("A['%s'] = { %d, %d, '%s' }" % (name, w, h, base64.b64encode(bytes(raw)).decode()))
    # a 16 step grey ramp as a JPEG, to compare the JPEG path with the BMP path on the device
    from io import BytesIO
    ramp = Image.new('L', (448, 40), 255)
    for i in range(16):
        for x in range(28):
            for y in range(40):
                ramp.putpixel((i * 28 + x, y), int(i * 255 / 15))
    buf = BytesIO(); ramp.save(buf, 'JPEG', quality=92)
    lines.append("A['ramp_jpg'] = '%s'" % base64.b64encode(buf.getvalue()).decode())
    lines.append('return A')
    out = os.path.join(ROOT, 'app', 'src', 'artdata.lua')
    open(out, 'w').write('\n'.join(lines) + '\n')
    print('wrote', out, os.path.getsize(out), 'bytes')


if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[1] == '--only':
        render(sys.argv[2].split(','))
    else:
        render()
        four_tone()
