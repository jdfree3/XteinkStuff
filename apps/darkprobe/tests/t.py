# Usage: python3 apps/darkprobe/tests/t.py   (after build_app.py). Fakes a host with a hidden dark flag.
import os, sys
from io import BytesIO
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..'))
sys.path.insert(0, ROOT + '/tools')
from harness import CTX, Harness
from lupa import lua55
from PIL import Image, ImageDraw, ImageFont, ImageOps
SER = '/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'
F = {20: ImageFont.truetype(SER, 19), 24: ImageFont.truetype(SER, 23), 30: ImageFont.truetype(SER, 28)}
OUT = '/tmp/darkprobe_shots/'; os.makedirs(OUT, exist_ok=True)
class D(Harness):
    def __init__(s, extra=''):
        s.L = lua55.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1'); s.ops, s.imgs, s.fail_images = [], {}, None
        s.G = g = s.L.globals(); g.rec = lambda *a: s.ops.append(a); g.pydecode = s._decode
        g.pymeas = lambda t, lh: round(F[int(lh)].getlength(t)); s.L.execute(CTX)
        s.L.execute('''local function mf(lh) return {line_height=lh, measure=function(self,s) return pymeas(s,lh) end} end
          ctx.fonts={small=mf(20),medium=mf(24),large=mf(30)}; CALLED={}
          ctx.frontlight={get=function() return {level=3} end, set=function() CALLED.set=true end, toggle_dark=function() CALLED.t=true end}
          ctx.quit=function() CALLED.quit=true end; ''' + extra)
        s.L.execute("dofile('%s/apps/darkprobe/build/index.lua')" % ROOT); g.on_load(g.ctx)
    def shot(s, name, dark=False):
        ops = s.draw(); im = Image.new('L', (480, 800), 255); d = ImageDraw.Draw(im)
        for o in ops:
            if o[0] == 'text':
                lh = int(o[4]['font']['line_height']); w = F[lh].getlength(o[3])
                assert o[1] + w <= 474 and o[2] + lh <= 800, (name, o[3], o[1] + w)
                d.text((o[1], o[2] - 1), o[3], font=F[lh], fill=0)
            elif o[0] == 'line': d.line(o[1:5], fill=0)
            elif o[0] == 'rect':
                x, y, w, h = o[1:5]; d.rectangle((x, y, x + w - 1, y + h - 1), fill=0 if o[5]['fill'] else None, outline=0, width=int(o[5]['line_width'] or 1))
            elif o[0] == 'image': im.paste(Image.open(BytesIO(s.imgs[o[1]['id']])).convert('1').convert('L'), (int(o[2]), int(o[3])))
            assert 'ERROR' not in str(o), o
        (ImageOps.invert(im) if dark else im).save(OUT + name + '.png'); return ops
    def press(s, label):
        ops = s.draw(); o = [o for o in ops if o[0] == 'text' and o[3] == label][-1]; s.tap(o[1] + 5, o[2] + 5); s.draw()
def words(ops): return [str(o[3]) for o in ops if o[0] == 'text']
def flow(extra, flip, name):
    h = D(extra); h.shot(name + '_home'); h.press('Save light'); h.L.execute(flip); h.press('Save dark'); h.shot(name + '_saved'); h.press('Compare')
    w = [' '.join(words(h.shot(name + '_report')))]; assert not dict(h.L.eval('CALLED').items()), 'called a setter'; return h, w
h, w = flow('', '', 'none'); assert 'DIFFERENT: 1 ' in w[0] and '_G.store.light.txt' in w[0], w   # only the fake storage itself; assert 'g.invert()' not in w[0]; print('no flag: nothing reported')
h.press('Back'); h.press('Picture test'); h.shot('pics'); h.shot('pics_dark', True)
h, w = flow('ctx.display2={night_mode=false}', 'ctx.display2.night_mode=true', 'plain'); assert any('night_mode: false in light, true in dark' in x for x in w), w; print('plain field: found')
h, w = flow('''DK=false; ctx.scr2=setmetatable({},{__index=function(_,k) if k=='dark_mode' then return DK end end})''', 'DK=true', 'hidden'); assert any('dark_mode' in x and 'true in dark' in x for x in w), w; print('field that is not listed: found')
h, w = flow('''DK=false; ctx.scr3={is_dark=function() return DK end}''', 'DK=true', 'getter'); assert any('is_dark()' in x for x in w), w; print('getter: found')
import random; random.seed(1)
for i in range(3000):
    r = random.random(); (h.tap(random.randint(0, 479), random.randint(0, 799)) if r < .7 else h.key(random.choice(['up', 'down', 'back']))); assert not any('ERROR' in x for x in words(h.draw()))
print('fuzz ok')
