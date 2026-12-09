# fills the board tile pictures (base64 in assets/) into src/main.lua before bundling
import os, sys
here = os.path.dirname(os.path.abspath(__file__)); build = sys.argv[1]
tile = open(os.path.join(here, 'assets', 'tile.b64')).read().strip()
white = open(os.path.join(here, 'assets', 'white.b64')).read().strip()
p = os.path.join(build, 'src', 'main.lua')
m = open(p).read().replace('@TILE@', tile).replace('@WHITE@', white)
open(p, 'w').write(m)
