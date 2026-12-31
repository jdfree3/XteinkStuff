# fills the version and the number of puzzles per level into src/main.lua before bundling
import json, os, sys
here = os.path.dirname(os.path.abspath(__file__)); build = sys.argv[1]
ver = json.load(open(os.path.join(here, 'app', 'manifest.json')))['version']
n = [sum(1 for l in open(os.path.join(here, 'app', 'data', f + '.txt'), encoding='latin-1') if l.strip())
     for f in ('mate1', 'mate2', 'easy', 'medium', 'hard', 'expert')]
p = os.path.join(build, 'src', 'main.lua')
m = open(p).read().replace('@VERSION@', ver).replace('@COUNTS@', ', '.join(map(str, n)))
open(p, 'w').write(m)
