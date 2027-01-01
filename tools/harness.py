"""Run a built app on the PC: a fake ctx and gg under real Lua 5.5, tap and key simulation, and a
renderer that turns the recorded draw commands into a 480x800 PNG screenshot.

    from harness import Harness
    h = Harness('myproject/build')      # the folder build_app.py made (holds index.lua)
    h.render('/tmp/home.png')           # draw a frame and save it
    h.tap(240, 400); h.back()           # input, as the device sends it
    ops = h.draw(); len(ops)            # the draw commands of one frame (keep it under about 1000)
    h.api                               # whatever the app put in __TEST.api (see the template)

The fake is deliberately simple: fonts measure as a fixed share of their line height, storage is a
dict, the clock ticks on every call, images are decoded by Pillow. It finds logic errors, crashes,
overflowing text and draw counts. It does not prove the device accepts an image format or a call:
check those on the device.
"""
import os, sys
from io import BytesIO
from lua32 import lua55              # 32 bit integers, as on the device
from PIL import Image, ImageDraw, ImageFont

FONT = next((p for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
                         '/Library/Fonts/Arial.ttf', 'C:/Windows/Fonts/arial.ttf') if os.path.exists(p)), None)

CTX = r'''
store = {}
local function M(t) local out = {} for k, f in pairs(t) do out[k] = function(self, ...) return f(...) end end return out end
local function font(lh)
  local f = M({ measure = function(s) return #s * math.floor(lh * 0.52) end })
  f.line_height = lh
  return f
end
gg = setmetatable({}, { __index = function(_, k) return function(_, ...) rec(k, ...) return true end end })
timers, timer_due = {}, {}
fake = 100000
ctx = {
  invalidate = function() want = true end,
  storage = M({ write = function(n, d) store[n] = d return true end,
                read = function(n) if store[n] then return store[n] end return nil, 'not_found' end,
                remove = function(n) store[n] = nil return true end,
                list = function() local t = {} for k in pairs(store) do t[#t + 1] = k end return t end }),
  fonts = { small = font(20), medium = font(24), large = font(30) },
  clock = M({ millis = function() fake = fake + 137 return fake end, now = function() return 1765000000 end }),
  after = function(self, ms, fn) timers[#timers + 1] = fn timer_due[fn] = fake + ms return true end,
  image = { decode = function(self, b) return pydecode(b) end },
  package = { open_text = function(self, name, opts) return pyopen(name) end },
  capabilities = { image_decode = true },
  budget = { extend = function() end },
}
__TEST = {}
'''


class Harness:
    def __init__(self, build_dir, fail_images=None):
        self.L = lua55.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1')
        self.ops, self.imgs = [], {}
        self.fail_images = fail_images          # None, 'all', or 'bmp8' to test fallbacks
        g = self.L.globals()
        g.rec = lambda *a: self.ops.append(a)
        g.pydecode = self._decode
        g.pyopen = self._open_text
        self.data = self._load_data(build_dir)
        self.no_seek = False                    # True: emulate a package whose seek does nothing
        self.live_readers, self.max_live, self.refused_live = 0, 2, 0
        self.max_opens = None                   # a number: open_text fails after that many opens (a leaking reader)
        self.opens = 0
        self.read_fail = False                  # True: every read_line fails (a reader gone bad)
        self.L.execute(CTX)
        self.L.execute("dofile('%s/index.lua')" % os.path.abspath(build_dir).replace('\\', '/'))
        self.G = g
        if g.on_load: g.on_load(g.ctx)
        self.api = self.L.eval('__TEST.api')

    def _load_data(self, build_dir):
        """The package data section as xtpack would pack it (record files normalised)."""
        try:
            sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'vendor', 'touch-licorice-apps'))
            import xtpack
            return {n: b.decode('latin-1') for n, b in xtpack.collect_data_files(build_dir)}
        except Exception as e:
            print('harness: no data section (%s)' % e)
            return {}

    def _open_text(self, name):
        """ctx.package:open_text: a reader with read_line, seek (bytes) and close."""
        blob = self.data.get(name)
        if blob is None:
            return None
        if len(blob) >= 1024 * 1024:            # the device read nothing from a 1.06 MB file (Dec 14 2026)
            return None
        self.opens += 1
        if self.max_opens is not None and self.opens > self.max_opens:
            return None
        # Marginalia 0.4.1 and 0.4.2 (Dec 14 2026): with two art files and the sprites file open, the
        # pictures of one art file went missing; model a limit of two open readers
        if self.live_readers >= self.max_live:
            self.refused_live += 1
            return None
        self.live_readers += 1
        st = {'pos': 0, 'open': True}
        h = self

        def read_line(_self=None):
            if h.read_fail: return None
            if st['pos'] >= len(blob): return None
            j = blob.find('\n', st['pos'])
            if j < 0: j = len(blob)
            line = blob[st['pos']:j]; st['pos'] = j + 1
            return line

        def seek(_self, off):
            if not h.no_seek: st['pos'] = int(off)
            return True
        def close(*a):
            if st['open']:
                st['open'] = False
                h.live_readers -= 1
            return True
        return self.L.table(read_line=read_line, seek=seek, close=close)

    def run_timers(self, limit=200):
        """Fire the pending ctx:after callbacks (and any they schedule), oldest first."""
        n = 0
        while n < limit:
            fn = self.L.eval('table.remove(timers, 1)')
            if fn is None: break
            fn(); n += 1
        return n

    def wait(self, ms, draw=True):
        """Let time pass as on the reader: the ctx:after callbacks that fall due are called in order, and a frame
        is drawn whenever one was asked for. Returns the number of callbacks."""
        end, n = self.G.fake + ms, 0
        while True:
            if draw and self.G.want: self.draw(kept=True)
            fn = self.L.execute("""local b, at = nil, %d
              for i, f in ipairs(timers) do local d = timer_due[f] or 0 if d <= at and (not b or d < (timer_due[timers[b]] or 0)) then b = i end end
              if not b then return nil end
              local f = table.remove(timers, b)
              if (timer_due[f] or 0) > fake then fake = timer_due[f] end
              timer_due[f] = nil
              return f""" % end)
            if fn is None or n > 500: break
            fn(); n += 1
        if self.G.fake < end: self.G.fake = end
        return n

    def _decode(self, b):
        raw = b.encode('latin-1')
        if self.fail_images == 'all': return None
        if self.fail_images == 'bmp8' and raw[28:30] == b'\x08\x00': return None
        try:
            im = Image.open(BytesIO(raw)); im.load()
        except Exception:
            return None
        n = len(self.imgs) + 1
        self.imgs[n] = raw
        t = self.L.table(width=im.width, height=im.height, id=n)
        t['release'] = lambda *a: None
        return t

    def draw(self, kept=False):
        """One frame. An app that shows its last frame again when nothing was asked for can give __TEST.poked: it is
        called first, as a test may have changed the state by hand. kept=True: a frame as the host would draw it."""
        del self.ops[:]; self.G.want = False
        if not kept and self.L.eval('__TEST.poked'): self.L.execute('__TEST.poked()')
        self.G.on_draw(self.G.ctx, self.G.gg)
        return list(self.ops)

    def cost(self, act=None):
        """Lua steps spent on one action and the redraw after it, a stand in for speed on the device:
        h.cost(lambda: h.tap(240, 400)). Budget: 150000 for a tap within a screen (docs/workflow.md)."""
        self.L.execute('COST = 0 debug.sethook(function() COST = COST + 100 end, "", 100)')
        try:
            if act: act()
            self.draw()
        finally:
            self.L.execute('debug.sethook()')
        return int(self.G.COST)

    def _later(self):
        """The frame that was asked for is out, and a second has passed: an app may refuse a tap that comes sooner."""
        if self.G.want: self.draw(kept=True)
        self.G.fake = self.G.fake + 1000

    def tap(self, x, y):
        self._later()
        self.G.on_input(self.G.ctx, self.L.table(type='pointer', phase='down', x=x, y=y))
        self.G.on_input(self.G.ctx, self.L.table(type='pointer', phase='up', gesture='tap', x=x, y=y))

    def press(self, label):
        """Tap the button with this label (or whose label starts with it). Needs an app that keeps its tap areas
        as __TEST.api.U.hits(), each with x, y, w, h and label."""
        self._later()
        for t in reversed(list(self.L.eval('__TEST.api.U.hits()').values())):
            if t.label and (t.label == label or t.label.startswith(label)):
                return self.tap(t.x + t.w // 2, t.y + t.h // 2)
        raise AssertionError('no button ' + label + ' among ' + repr([t.label for t in self.L.eval('__TEST.api.U.hits()').values() if t.label]))

    def key(self, name):
        self._later()
        self.G.on_input(self.G.ctx, self.L.table(type='key', key=name, phase='down'))

    def back(self): self.key('back')

    def render(self, path, ops=None, ss=2):
        ops = ops if ops is not None else self.draw()
        im = Image.new('L', (480 * ss, 800 * ss), 255)
        d = ImageDraw.Draw(im)

        def og(opt, k):
            try: return opt[k] if opt is not None else None
            except Exception: return None

        def fill_col(opt):
            col = og(opt, 'color')
            return 255 if (col == 0 and col is not None) else 0

        for op in ops:
            k, a = op[0], op[1:]
            opt = None
            if k == 'rect':
                x, y, w, h = [int(q) * ss for q in a[:4]]; opt = a[4] if len(a) > 4 else None
                if og(opt, 'fill'): d.rectangle((x, y, x + w - 1, y + h - 1), fill=fill_col(opt))
                else:
                    for i in range(int(og(opt, 'line_width') or 1) * ss):
                        d.rectangle((x + i, y + i, x + w - 1 - i, y + h - 1 - i), outline=0)
            elif k == 'line':
                x1, y1, x2, y2 = [int(q) * ss for q in a[:4]]; opt = a[4] if len(a) > 4 else None
                d.line((x1, y1, x2, y2), fill=0, width=int(og(opt, 'line_width') or 1) * ss)
            elif k == 'circle':
                x, y, r = [int(q) * ss for q in a[:3]]; opt = a[3] if len(a) > 3 else None
                if og(opt, 'fill'): d.ellipse((x - r, y - r, x + r, y + r), fill=fill_col(opt))
                else: d.ellipse((x - r, y - r, x + r, y + r), outline=0, width=int(og(opt, 'line_width') or 1) * ss)
            elif k in ('polygon', 'polyline'):
                pts = [int(float(q)) * ss for q in a[0].values()] if hasattr(a[0], 'values') else []
                opt = a[1] if len(a) > 1 else None
                xy = list(zip(pts[0::2], pts[1::2]))
                if len(xy) < 2: continue
                if k == 'polygon' and og(opt, 'fill'): d.polygon(xy, fill=fill_col(opt))
                elif k == 'polygon': d.line(xy + [xy[0]], fill=0, width=int(og(opt, 'line_width') or 1) * ss)
                else: d.line(xy, fill=0, width=int(og(opt, 'line_width') or 1) * ss)
            elif k == 'image':
                pic = Image.open(BytesIO(self.imgs[int(a[0]['id'])])).convert('L')
                im.paste(pic.resize((pic.width * ss, pic.height * ss), Image.NEAREST), (int(a[1]) * ss, int(a[2]) * ss))
            elif k == 'text':
                x, y, s = a[:3]; opt = a[3] if len(a) > 3 else None
                f = og(opt, 'font'); lh = int(f['line_height']) if f is not None else 24
                ft = ImageFont.truetype(FONT, int(lh * 0.8) * ss) if FONT else ImageFont.load_default()
                d.text((int(x) * ss, int(y) * ss), str(s), fill=0, font=ft)
        im.resize((480, 800), Image.LANCZOS).save(path)
        return len(ops)
