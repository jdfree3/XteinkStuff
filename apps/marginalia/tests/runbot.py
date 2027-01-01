"""Headless Volume I runs: a simple bot plays whole runs (map, fights, rewards, Candle, Pedlar,
events) to measure fight lengths, health lost and how often a run clears Volume I.
python3 tests/runbot.py [runs] [seed]"""
import sys, os
import sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from lua32 import lua55
HERE = os.path.dirname(os.path.abspath(__file__))
L = lua55.LuaRuntime(unpack_returned_tuples=True)
L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
N = int(sys.argv[1]) if len(sys.argv) > 1 else 100
SEED = int(sys.argv[2]) if len(sys.argv) > 2 else 1
BOT = open(os.path.join(HERE, 'bot.lua')).read()
print(L.execute(BOT + r'''
local N, SEED = ...
return run_many(N, SEED)
''', N, SEED))
