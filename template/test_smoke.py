# Smoke test for the template: build first (python3 tools/build_app.py template), then
#   python3 template/test_smoke.py
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'tools'))
from harness import Harness

h = Harness(os.path.join(HERE, 'build'))
n = h.render(os.path.join(HERE, 'screen.png'))
assert n < 1000, 'too many draw commands: %d' % n
h.tap(130, 640); h.tap(130, 640)
assert h.api.S.count == 2, h.api.S.count
h.tap(350, 640)
assert h.api.S.count == 0
print('ok, %d draw commands, screenshot in template/screen.png' % n)
