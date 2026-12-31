# writes src/puzzles.lua (3 x 160 puzzles from puzzles.json) and fills in the version, before bundling
import json, os, sys
here = os.path.dirname(os.path.abspath(__file__)); build = sys.argv[1]
p = json.load(open(os.path.join(here, 'puzzles.json')))
out = []
for k in ('easy', 'medium', 'hard'):
    assert all(len(s) == 81 for s in p[k]) and len(p[k]) == 160
    out.append("  %s = '%s'," % (k, ''.join(p[k])))
open(os.path.join(build, 'src', 'puzzles.lua'), 'w').write('return {\n%s\n}\n' % '\n'.join(out))
main = os.path.join(build, 'src', 'main.lua')
ver = json.load(open(os.path.join(here, 'app', 'manifest.json')))['version']
t = open(main).read().replace('@VERSION@', ver)
open(main, 'w').write(t)
