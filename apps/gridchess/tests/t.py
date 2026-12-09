import sys, os, base64, json
from lupa import lua54
from PIL import Image, ImageDraw, ImageFont
import io
BUILD=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build')
L=lua54.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1')
ops=[]
store={}
def rec(*a): ops.append(a)
L.globals().rec=rec
L.execute(r'''
store = {}
local function M(t) local out={} for k,f in pairs(t) do out[k]=function(self,...) return f(...) end end return out end
local function font(lh) local f=M({measure=function(s) return #s*math.floor(lh*0.55) end}); f.line_height=lh; return f end
local gmt={}
gmt.__index=function(_,k) return function(_,...) rec(k,...) return true end end
gg=setmetatable({},gmt)
timers={}
fake=100000
ctx={ invalidate=function() end,
 storage=M({write=function(n,d) store[n]=d return true end, read=function(n) if store[n] then return store[n] end return nil,'not_found' end}),
 fonts={small=font(20),medium=font(24),large=font(30)},
 clock=M({millis=function() fake=fake+1 return fake end}),
 after=function(self,ms,fn) timers[#timers+1]=fn return true end,
 base64=M({decode=function(s) return b64decode(s) end}),
 image={ decode=function(self,b) return {bytes=b, width=1, height=1, release=function() end} end },
 package=M({open_text=function(name) return pkg_open(name) end}),
}
function run_timers(max) local n=0 while #timers>0 and n<(max or 100000) do local f=table.remove(timers,1) f(ctx) n=n+1 end return n end
__TEST={}
''')
def b64decode(s): return base64.b64decode(s).decode('latin-1')
L.globals().b64decode=b64decode
class Reader:
    def __init__(s,lines): s.l=lines; s.i=0
    def read_line(s):
        if s.i>=len(s.l): return None
        v=s.l[s.i]; s.i+=1; return v
    def close(s): pass
def pkg_open(name,*a):
    p=os.path.join(BUILD,'data',name)
    lines=open(p,encoding='latin-1').read().split('\n')
    lines=[l for l in lines if l!='']
    return Reader(lines)
L.globals().pkg_open=pkg_open
# method-call wrapper for reader: Lua calls r:read_line() -> python method via lupa works with colon
L.execute("dofile('%s/index.lua')"%BUILD)
G=L.globals()
G.on_load(G.ctx)
api=L.eval('__TEST.api')
def draw():
    del ops[:]
    G.on_draw(G.ctx,G.gg)
    return list(ops)
def tap(x,y):
    G.on_input(G.ctx,L.table(type='pointer',phase='down',x=x,y=y))
    G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=x,y=y))
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
fonts={20:ImageFont.truetype(FONT,16),24:ImageFont.truetype(FONT,19),30:ImageFont.truetype(FONT,24)}
tile_img=Image.open(io.BytesIO(base64.b64decode(open('/home/claude/chess2/assets/tile.b64').read()))).convert('L')
def og(opt,k):
    try:
        return opt[k] if opt is not None else None
    except Exception:
        return None
def render(path):
    o=draw()
    im=Image.new('L',(480,800),255); d=ImageDraw.Draw(im)
    for op in o:
        k=op[0]; a=op[1:]
        if k=='rect':
            x,y,w,h=a[:4]; opt=a[4] if len(a)>4 else None
            if og(opt,'fill'):
                col=og(opt,'color')
                d.rectangle((x,y,x+w-1,y+h-1),fill=255 if col==0 and col is not None else 0)
            else:
                lw=int(og(opt,'line_width') or 1)
                for i in range(lw): d.rectangle((x+i,y+i,x+w-1-i,y+h-1-i),outline=0)
        elif k=='line':
            d.line(a[:4],fill=0,width=1)
        elif k=='circle':
            x,y,r=a[:3]; opt=a[3] if len(a)>3 else None
            if og(opt,'fill'): d.ellipse((x-r,y-r,x+r,y+r),fill=0)
            else:
                lw=int(og(opt,'line_width') or 1)
                for i in range(lw): d.ellipse((x-r+i,y-r+i,x+r-i,y+r-i),outline=0)
        elif k=='text':
            x,y,s2=a[:3]; opt=a[3] if len(a)>3 else None
            f=og(opt,'font')
            lh=int(f['line_height']) if f is not None else 24
            d.text((x,y),s2,fill=0,font=fonts.get(lh,fonts[24]))
        elif k=='image':
            img,x,y=a[:3]; opt=a[3] if len(a)>3 else None
            bts=img['bytes']
            if len(bts)<400:
                w=int(og(opt,'w')); h=int(og(opt,'h')); d.rectangle((x,y,x+w-1,y+h-1),fill=255)
            else:
                im.paste(tile_img,(int(x),int(y)))
    im.save(path)
    return len(o)
if __name__=='__main__':
    os.makedirs('/tmp/shots',exist_ok=True)
    for name in sys.argv[1:] or ['home']:
        print(name)
