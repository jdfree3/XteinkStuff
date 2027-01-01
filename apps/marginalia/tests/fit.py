"""Nothing on a card may run over its edge (Josh, Dec 31 2026). Every card, plain and Revised, is painted in layers, the
small one on all four leaves and the large one on one of the four: the leaf, the words with their icons, the picture, the
numbers. Fails where words come closer than one clear pixel to the edge, the picture, the numbers of an ally, the line
under the name or each other, and where a picture touches the edge.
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
TEXT, SPR, FILL, INV, N = L.text, L.sprite, L.fill, L.invert, 0
-- pass: 'leaf', 'cost', 'name', 'line', 'key', 'pic', 'stat', 'seal', 'mark' or nil for all
function page(list, pass, large)
  L.reset(); L.begin(); N = N + 1
  local cols, pw, ph, sw, sh = 4, 120, 156, 128, 152
  if large then cols, pw, ph, sw, sh = 2, 240, 300, 168, 288 end
  for i, e in ipairs(list) do
    local x, y = (i - 1) % cols * pw, (i - 1) // cols * ph + 4
    local c = { key = e[1], up = e[2] }
    L.stamp('fit' .. N .. ',' .. i, x, y, sw, sh, function()
      -- by order: the first words are the cost, the next the name, then the rule; after the sword the numbers
      local nt, stat = 0, false
      L.text = function(tx, ty, s, size, o)
        nt = nt + 1
        local what = stat and 'stat' or nt == 1 and 'cost' or nt == 2 and 'name' or 'key'
        if not pass or what == pass then return TEXT(tx, ty, s, size, o) end
        return L.width(s, size, o and o.bold)
      end
      L.sprite = function(n, sx, sy)
        if n == 'n_sword' then stat = true end
        if n == 'seal28' and pass then return true end
        local what = n:sub(1, 4) == 'leaf' and 'leaf' or (n:sub(1, 8) == 'handpic_' or n:sub(1, 4) == 'mid_') and 'pic'
          or n:sub(1, 2) == 'n_' and 'stat' or n:sub(1, 2) == 'i_' and 'key' or n:sub(1, 4) == 'rar_' and 'seal' or 'mark'
        if not pass or what == pass then return SPR(n, sx, sy) end
        return true
      end
      L.fill = function(...) if not pass or pass == 'line' then return FILL(...) end end
      L.invert = function(...) if not pass then return INV(...) end end      -- the black seal of a Revised card: its number is measured before
      local ok, e2 = pcall(large and U.large_face or U.card_face, D.def(c), c, e[3])
      L.text, L.sprite, L.fill, L.invert = TEXT, SPR, FILL, INV
      if not ok then error(e2) end
    end)
  end
  L.flush(gg)
end''')
PARTS = ('leaf', 'cost', 'name', 'line', 'key', 'pic', 'stat', 'seal', 'mark')
def page(items, p, large):
    h.ops.clear(); h.L.globals().LIST = h.L.table_from([h.L.table(k, u, v) for k, u, v in items]); h.L.execute('page(LIST, %s, %s)' % ("'%s'" % p if p else 'nil', 'true' if large else 'false'))
    im = [o for o in h.ops if o[0] == 'image'][-1]; return np.array(Image.open(BytesIO(h.imgs[int(im[1]['id'])])).convert('L')) < 128
def grow(a, n=1):
    b = a.copy()
    for dy in range(-n, n + 1):
        for dx in range(-n, n + 1): b |= np.roll(np.roll(a, dy, 0), dx, 1)
    return b
keys = list(h.L.globals().KEYS.values()); bad = {}; total = 0
for large in (False, True):
    size = 'large' if large else 'small'
    if large: items = [(k, u, (i + (2 if u else 0)) % 4 + 1) for i, k in enumerate(keys) for u in (False, True)]; per, cols, pw, ph, sw, sh = 4, 2, 240, 300, 168, 288
    else: items = [(k, u, v) for k in keys for u in (False, True) for v in (1, 2, 3, 4)]; per, cols, pw, ph, sw, sh = 20, 4, 120, 156, 120, 152
    for p0 in range(0, len(items), per):
        it = items[p0:p0 + per]; P = {k: page(it, k, large) for k in PARTS}
        if p0 % (per * 8) == 0 or len(sys.argv) > 1: Image.fromarray((~page(it, None, large)).astype(np.uint8) * 255).save('%s/%s%03d.png' % (OUT, size, p0 // per))
        for i, (k, u, v) in enumerate(it):
            x, y = i % cols * pw, i // cols * ph + 4; c = {q: a[y:y + sh, x:x + sw] for q, a in P.items()}; ally = h.L.eval("D.CARDS['%s'].type" % k) == 'ally'; total += 1
            def hit(a, b):
                m = grow(c[a]) & c[b]
                if m.any(): bad.setdefault('%s: %s on %s' % (size, a, b), {}).setdefault(k + ('+' if u else ''), []).append(int(m.sum()))
            for q in ('cost', 'name', 'key', 'stat', 'pic', 'mark', 'seal'): hit(q, 'leaf') if not (q == 'mark' and h.L.eval("D.CARDS['%s'].retain" % k)) else None
            for q in ('pic', 'seal', 'stat', 'line', 'name', 'mark'): hit('key', q)
            for q in ('cost', 'mark'): hit('name', q)
            hit('pic', 'line')
            side = c['key'].copy()
            for dx in (-2, -1, 1): side |= np.roll(c['key'], dx, 1)          # the line between an ally's numbers stands clear of them
            if (side & c['stat']).any(): bad.setdefault(size + ': key close to the numbers', {}).setdefault(k + ('+' if u else ''), []).append(int((side & c['stat']).sum()))
            if large: hit('pic', 'key')
            miss = [q for q in ('leaf', 'cost', 'name', 'key', 'pic') + (('stat',) if ally else ()) if not c[q].any()]
            if miss: bad.setdefault(size + ' missing ' + ' '.join(miss), {})[k] = [1]
for w in bad: print('%-30s %3d cards: %s' % (w, len(bad[w]), ', '.join('%s %d' % (k, max(v)) for k, v in sorted(bad[w].items(), key=lambda t: -max(t[1])))[:600]))
print('%d cards, ' % total, 'all ok' if not bad else 'FAILED'); sys.exit(bool(bad))
