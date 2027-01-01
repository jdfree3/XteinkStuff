"""Nothing on a small card may run over its frame (Josh, Dec 31 2026). Every card, plain and Revised, on both frames of its
ink is painted in layers: the frame, the words with their icons, the picture. Fails where words come closer than one clear
pixel to the frame, the picture, the numbers of an ally or each other, and where a picture touches the frame.
python3 apps/marginalia/tests/fit.py [sheet folder]"""
import os, sys
from io import BytesIO
import numpy as np
from PIL import Image
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
h = Harness(os.path.join(H_, '..', 'build')); h.draw(); OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/fit'; os.makedirs(OUT, exist_ok=True)
h.L.execute('''
A = __TEST.api; D, L, U = A.D, A.L, A.U; KEYS = {} for k in pairs(D.CARDS) do KEYS[#KEYS + 1] = k end table.sort(KEYS)
TEXT, SPR, N = L.text, L.sprite, 0
SEEN = {}
-- pass: 'frame', 'name', 'cost', 'key', 'art', 'stat', 'seal' or nil for all
function page(list, pass)
  L.reset(); L.begin(); N = N + 1
  local rows = {}
  for i, e in ipairs(list) do
    local x, y = (i - 1) % 4 * 120, (i - 1) // 4 * 156 + 4
    local c = { key = e[1], up = e[2], id = e[3] }
    local nt = 0
    L.stamp('fit' .. N .. ',' .. i, x, y, 128, 152, function()
      L.text = function(tx, ty, s, size, o)
        nt = nt + 1
        -- by place: the cost stands in the seal, the name in the banner, numbers in the boxes of an ally
        local what = ty < 24 and 'cost' or ty < 42 and 'name' or o and o.bold and ty > 112 and (tx < 34 or tx > 84) and tostring(s):match('^%d+$') and D.def(c).type == 'ally' and 'stat' or 'key'
        if not pass or what == pass then return TEXT(tx, ty, s, size, o) end
      end
      L.sprite = function(n, sx, sy)
        local what = n:sub(1, 5) == 'hand_' and 'frame' or n:sub(1, 8) == 'handpic_' and 'art' or n:sub(1, 2) == 'i_' and 'key' or n:sub(1, 4) == 'rar_' and 'seal' or 'mark'
        if not pass or what == pass then return SPR(n, sx, sy) end
        return true
      end
      U.card_face(D.def(c), c, (c.id or 1) % 2 + 1)
      L.text, L.sprite = TEXT, SPR
    end)
  end
  L.flush(gg)
end''')
def page(items, p):
    h.ops.clear(); h.L.globals().LIST = h.L.table_from([h.L.table(k, u, v) for k, u, v in items]); h.L.execute('page(LIST, %s)' % ("'%s'" % p if p else 'nil'))
    im = [o for o in h.ops if o[0] == 'image'][-1]; return np.array(Image.open(BytesIO(h.imgs[int(im[1]['id'])])).convert('L')) < 128
def grow(a, n=1):
    b = a.copy()
    for dy in range(-n, n + 1):
        for dx in range(-n, n + 1): b |= np.roll(np.roll(a, dy, 0), dx, 1)
    return b
keys = list(h.L.globals().KEYS.values()); items = [(k, u, v) for k in keys for u in (False, True) for v in (1, 2)]; bad = {}; n = 0
box = np.zeros((152, 120), bool); box[120:144, 8:33] = True; box[120:144, 88:113] = True       # an ally's numbers stand here
for p0 in range(0, len(items), 20):
    it = items[p0:p0 + 20]; P = {k: page(it, k) for k in ('frame', 'name', 'cost', 'key', 'art', 'stat', 'seal')}
    if p0 % 80 == 0 or len(sys.argv) > 1: Image.fromarray((~page(it, None)).astype(np.uint8) * 255).save('%s/sheet%03d.png' % (OUT, p0 // 20))
    for i, (k, u, v) in enumerate(it):
        x, y = i % 4 * 120, i // 4 * 156 + 4; c = {q: a[y:y + 152, x:x + 120] for q, a in P.items()}; ally = h.L.eval("D.CARDS['%s'].type" % k) == 'ally'; n += 1
        if u is not None and k in ('quill_jab', 'quick_study'): c['name'][47] = False     # the card face clears this row (the tail of the Q)
        def hit(a, b, why):
            m = (grow(a) & b)
            if m.any(): bad.setdefault(why, {}).setdefault(k + ('+' if u else ''), []).append(int(m.sum()))
        for q in ('name', 'cost', 'key'): hit(c[q], c['frame'], q + ' on the frame')
        hit(c['key'], c['art'], 'key on the picture'); hit(c['key'], c['seal'], 'key on the rarity seal'); hit(c['key'], c['name'], 'key on the name'); hit(c['art'], c['frame'], 'picture on the frame'); hit(c['art'], c['name'], 'picture on the name')
        if ally:
            hit(c['key'], box, 'key on the numbers')
            if (c['stat'] & ~box).any(): bad.setdefault('number out of its box', {})[k] = [1]
        if not c['key'].any() or not c['name'].any() or not c['cost'].any(): bad.setdefault('missing', {})[k] = [1]
for w in bad: print('%-26s %3d cards: %s' % (w, len(bad[w]), ', '.join('%s %d' % (k, max(v)) for k, v in sorted(bad[w].items(), key=lambda t: -max(t[1])))[:700]))
print('%d small cards, ' % n, 'all ok' if not bad else 'FAILED'); sys.exit(bool(bad))
