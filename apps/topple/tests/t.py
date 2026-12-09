"""Topple Buddies tests on the PC, run after a build:

    python3 tools/build_app.py apps/topple
    python3 apps/topple/tests/t.py

Uses tools/harness.py with a stand in for the package's data section (the puzzle banks), solves
a table of each size with the Hint button, plays the win sequence to the end, and checks Reset,
Undo, Push and saving. Screenshots go to apps/topple/tests/out/.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import harness  # noqa: E402

BUILD = os.path.join(HERE, '..', 'build')
DATA = os.path.join(BUILD, 'data')
OUT = os.path.join(HERE, 'out')
os.makedirs(OUT, exist_ok=True)

FILES = ['6x6-easy.txt', '7x7-medium.txt', '8x8-hard.txt']
tsv = ''
for f in FILES:
    lines = open(os.path.join(DATA, f)).read().split('\n')[:-1]
    tsv += '%s\\t%d\\t%d\\t%s\\n' % (f, len(lines), len(lines[0]) + 1, f[:-4])
PKG = '''
local function text_reader(s)
  local pos = 1
  return { read_line = function(self) if pos > #s then return nil end local e = s:find('\\n', pos, true) or #s + 1
           local l = s:sub(pos, e - 1); pos = e + 1; return l end, close = function(self) end }
end
ctx.package = { open_text = function(self, name, opts)
  if name == 'banks.tsv' then return text_reader("%s") end
  local f = io.open([[%s/]] .. name, 'rb')
  if not f then return nil end
  return { read_line = function(self) return f:read('l') end, seek = function(self, p) f:seek('set', p); return true end,
           close = function(self) f:close() end }
end }
''' % (tsv, DATA.replace(os.sep, '/'))


class H(harness.Harness):
    """The repo harness plus the package data section, set up before on_load."""
    def __init__(self, build_dir):
        self.L = harness.lua55.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1')
        self.ops, self.imgs, self.fail_images = [], {}, None
        g = self.L.globals()
        g.rec = lambda *a: self.ops.append(a)
        g.pydecode = self._decode
        self.L.execute(harness.CTX)
        self.L.execute(PKG)
        self.L.execute("dofile('%s/index.lua')" % os.path.abspath(build_dir).replace('\\', '/'))
        self.G = g
        if g.on_load: g.on_load(g.ctx)
        self.api = self.L.eval('__TEST.api')

    def texts(self):
        return [str(o[3]) for o in self.draw() if o[0] == 'text']

    def tap_label(self, label):
        for o in self.draw():
            if o[0] == 'text' and str(o[3]) == label:
                self.tap(int(o[1]) + 3, int(o[2]) + 5)
                return
        raise AssertionError('no label %r in %r' % (label, self.texts()))

    def run_timers(self):
        n = 0
        while self.L.eval('#timers') > 0:
            self.L.eval('table.remove(timers, 1)')()
            n += 1
        return n


h = H(BUILD)
A = h.api
t = h.texts()
assert 'Topple Buddies' in t and 'Daily table' in t and 'How to play' in t, t
h.render(os.path.join(OUT, 'menu.png'))

maxcmd = 0
for lv in ['Easy', 'Medium', 'Hard']:
    if A.screen() == 'game': h.tap_label('Menu')
    h.tap_label(lv)
    k = 0
    while not A.G().done and k < 200:
        h.tap_label('Hint'); k += 1
        maxcmd = max(maxcmd, len(h.draw()))
    assert A.G().done, lv
    frames = h.run_timers()
    assert frames == len(A.P().path), (frames, len(A.P().path))
    assert 'Everyone fell!' in h.texts()
    print(lv, 'solved with', k, 'hints; win sequence', frames, 'frames, one buddy each')
    h.render(os.path.join(OUT, 'solved_%s.png' % lv.lower()))
    h.tap_label('Menu')

# Reset clears every link and one Undo brings them back; Push topples the chain
A.start_level('medium')
P = A.P()
path = [P.path[i] for i in range(1, len(P.path) + 1)]
for v in path[:6]:
    x, y = A.center(v); h.tap(int(x), int(y))
assert len(list(A.links().keys())) == 5
h.render(os.path.join(OUT, 'playing.png'))
h.tap_label('Reset')
assert len(list(A.links().keys())) == 0
h.tap_label('Undo')
assert len(list(A.links().keys())) == 5
h.tap_label('Push')
assert len(list(A.fallen().values())) == 6 and 'Stand' in h.texts()
h.render(os.path.join(OUT, 'pushed.png'))
h.tap_label('Menu')
h.tap_label('How to play')
h.render(os.path.join(OUT, 'rules.png'))

# saving: a fresh start keeps the game and offers Continue
store = dict(h.L.eval('store').items())
h2 = H(BUILD)
for k, v in store.items(): h2.L.eval('store')[k] = v
h2.G.on_load(h2.G.ctx)
assert 'Continue' in h2.texts(), h2.texts()
print('max draw commands', maxcmd)
assert maxcmd < 1000
print('all ok')
