# writes index.lua from template.lua with the 3 x 160 puzzles of puzzles.json filled in
import json, os, sys
here = os.path.dirname(os.path.abspath(__file__)); build = sys.argv[1]
p = json.load(open(os.path.join(here, 'puzzles.json')))
t = open(os.path.join(here, 'template.lua')).read()
for k in ('easy', 'medium', 'hard'):
    assert all(len(s) == 81 for s in p[k]) and len(p[k]) == 160
    t = t.replace('@%s@' % k.upper(), ''.join(p[k]))
t = t.replace('@VERSION@', json.load(open(os.path.join(here, 'app', 'manifest.json')))['version'])
open(os.path.join(build, 'index.lua'), 'w').write(t)
