"""The device's Lua has 32 bit integers: the tests must run on such a Lua, and a fault in the painting must leave a page that
can be read, with the whole message on it. python3 apps/marginalia/tests/int32.py"""
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
B = os.path.join(H_, '..', 'build'); bad = []
h = Harness(B)
if h.L.eval("string.packsize('j')") != 4: bad.append('the harness is not on 32 bit Lua')
h.draw()
if h.L.eval('tostring(__TEST.api.err())') != 'nil': bad.append(h.L.eval('tostring(__TEST.api.err())'))
# a painter that fails: text in the reader's own font, no image, the message in short lines, and a tap puts it away
h = Harness(B); h.L.execute("local p = string.pack; string.pack = function(f, ...) if #f > 900 then error('8-byte integer does not fit into Lua Integer, and some more words to make it long') end return p(f, ...) end")
ops = h.draw(); texts = [str(o[3]) for o in ops if o[0] == 'text']; h.render('/tmp/int32_fallback.png')
if any(o[0] == 'image' for o in ops): bad.append('an image was drawn')
if not any('Library' in t for t in texts): bad.append('no menu text')
if 'make it long' not in ''.join(texts): bad.append('message cut off: ' + repr(texts[-4:]))
h.tap(240, 790); h.draw()
if h.L.eval('tostring(__TEST.api.err())') != 'nil': bad.append('the message does not go away')
h.tap(256, 470); h.draw()
if h.L.eval('__TEST.api.S.screen') != 'heroes': bad.append('menu dead after the fault')
print('all ok' if not bad else bad); sys.exit(bool(bad))
