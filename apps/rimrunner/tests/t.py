import sys, os, json
from lupa import lua55 as lua54
from PIL import Image, ImageDraw, ImageFont
BUILD=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build')
L=lua54.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1')
ops=[]
def rec(*a): ops.append(a)
L.globals().rec=rec
# DEVFONT=1: measure and draw text with a serif font sized to match the device photos (Dec 2026)
DEV=os.environ.get('DEVFONT')=='1'
DEVF={20:19,24:23,30:28}
_dfc={}
def _df(lh,ss=1):
    k=(lh,ss)
    if k not in _dfc: _dfc[k]=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf',DEVF.get(int(lh),int(lh*0.95))*ss)
    return _dfc[k]
if DEV: L.globals().devmeasure=lambda s,lh: int(round(_df(int(lh)).getlength(s)))
L.execute(r'''
store = {}
local function M(t) local out={} for k,f in pairs(t) do out[k]=function(self,...) return f(...) end end return out end
local function font(lh) local f=M({measure=function(s) if devmeasure then return devmeasure(s, lh) end return #s*math.floor(lh*0.52) end}); f.line_height=lh; return f end
gg=setmetatable({}, {__index=function(_,k) return function(_,...) rec(k,...) return true end end})
timers={}
fake=100000
ctx={ invalidate=function() end,
 storage=M({write=function(n,d) store[n]=d return true end, read=function(n) if store[n] then return store[n] end return nil,'not_found' end}),
 fonts={small=font(20),medium=font(24),large=font(30)},
 clock=M({millis=function() fake=fake+137 return fake end}),
 after=function(self,ms,fn) timers[#timers+1]=fn return true end,
}
__TEST={}
''')
L.execute("dofile('%s/index.lua')"%BUILD)
IMGS={}; IMGFAIL={'mode':None}
def pydecode(b):
    raw=b.encode('latin-1')
    if IMGFAIL['mode']=='all': return None
    if IMGFAIL['mode']=='bmp8' and raw[28:30]==b'\x08\x00': return None
    try:
        from io import BytesIO
        im=Image.open(BytesIO(raw)); im.load()
    except Exception as e:
        IMGS['err']=str(e); return None
    n=len(IMGS)+1; IMGS[n]=raw
    t=L.table(width=im.width,height=im.height,id=n)
    t['release']=lambda *a: IMGS.__setitem__('rel',IMGS.get('rel',0)+1)
    return t
L.globals().pydecode=pydecode
L.execute("ctx.image={decode=function(self,b) return pydecode(b) end}; ctx.capabilities={image_decode=true}; ctx.budget={extend=function() end}")
G=L.globals()
# the package data section: build/data files, read line by line like the device reader
class _Reader:
    def __init__(self, text): self.t=text; self.p=0
    def seek(self, n): self.p=int(n)
    def read_line(self, *a):
        if self.p>=len(self.t): return None
        e=self.t.index('\n',self.p); l=self.t[self.p:e]; self.p=e+1; return l
    def close(self, *a): pass
_DATA={}
REFUSE=set()   # 'opts', 'open', 'seek', 'text', 'image'
def _open_text(self, name, opts=None):
    if 'open' in REFUSE: return None
    if 'opts' in REFUSE and opts is not None: raise ValueError('invalid_argument')
    p=os.path.join(BUILD,'data',name)
    if not os.path.exists(p): return None
    big=os.path.getsize(p); lim=(opts['max_bytes'] if opts is not None and opts['max_bytes'] else 65536)
    if big>lim: return None
    if name not in _DATA: _DATA[name]=open(p,'rb').read().decode('latin-1')
    r=_Reader(_DATA[name]); t=L.table()
    t['read_line']=lambda self,*a: r.read_line(); t['seek']=(lambda self,n: None) if 'seek' in REFUSE else (lambda self,n: r.seek(n)); t['close']=lambda self: None
    return t
L.execute("ctx.package={}")
L.eval("ctx").package.open_text=_open_text
def _read_text(self, name):
    if 'text' in REFUSE: return None
    return open(os.path.join(BUILD,'data',name),'rb').read().decode('latin-1')
L.eval("ctx").package.read_text=_read_text
G.on_load(G.ctx)
api=L.eval('__TEST.api')
# these tests play a patient captain who waits for every screen; refreshtest.py covers the impatient one
if api.V is not None: L.execute('RAWINPUT=on_input local V=__TEST.api.V on_input=function(c,ev) V.drawn=V.asked V.changed=false timers={} return RAWINPUT(c,ev) end')
def draw():
    del ops[:]
    G.on_draw(G.ctx,G.gg)
    return list(ops)
def tap(x,y):
    G.on_input(G.ctx,L.table(type='pointer',phase='down',x=x,y=y))
    G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=x,y=y))
def back():
    G.on_input(G.ctx,L.table(type='key',key='back',phase='down'))
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
fonts={20:ImageFont.truetype(FONT,16),24:ImageFont.truetype(FONT,19),30:ImageFont.truetype(FONT,24)}
def og(opt,k):
    try: return opt[k] if opt is not None else None
    except Exception: return None
def render(path,o=None):
    o=o or draw()
    SS=2
    im=Image.new('L',(480*SS,800*SS),255); d=ImageDraw.Draw(im)
    def P(v): return [int(float(q))*SS for q in v]
    for op in o:
        k=op[0]; a=op[1:]
        if k=='rect':
            x,y,w,h=[int(q)*SS for q in a[:4]]; opt=a[4] if len(a)>4 else None
            if og(opt,'fill'):
                col=og(opt,'color'); d.rectangle((x,y,x+w-1,y+h-1),fill=255 if col==0 and col is not None else 0)
            else:
                lw=int(og(opt,'line_width') or 1)*SS
                for i in range(lw):
                    if x+w-1-i>=x+i and y+h-1-i>=y+i: d.rectangle((x+i,y+i,x+w-1-i,y+h-1-i),outline=0)
        elif k=='line':
            x1,y1,x2,y2=[int(q)*SS for q in a[:4]]; opt=a[4] if len(a)>4 else None
            d.line((x1,y1,x2,y2),fill=0,width=int(og(opt,'line_width') or 1)*SS)
        elif k=='circle':
            x,y,r=[int(q)*SS for q in a[:3]]; opt=a[3] if len(a)>3 else None
            if og(opt,'fill'):
                col=og(opt,'color'); d.ellipse((x-r,y-r,x+r,y+r),fill=255 if col==0 and col is not None else 0)
            else:
                lw=int(og(opt,'line_width') or 1)*SS
                d.ellipse((x-r,y-r,x+r,y+r),outline=0,width=lw)
        elif k in('polygon','polyline'):
            pts=P(a[0].values()) if hasattr(a[0],'values') else []
            opt=a[1] if len(a)>1 else None
            xy=list(zip(pts[0::2],pts[1::2]))
            if len(xy)<2: continue
            if k=='polygon':
                if og(opt,'fill'):
                    col=og(opt,'color'); d.polygon(xy,fill=255 if col==0 and col is not None else 0)
                else:
                    d.line(xy+[xy[0]],fill=0,width=int(og(opt,'line_width') or 1)*SS)
            else:
                d.line(xy,fill=0,width=int(og(opt,'line_width') or 1)*SS)
        elif k=='image':
            from io import BytesIO
            img=a[0]; x,y=int(a[1])*SS,int(a[2])*SS
            pic=Image.open(BytesIO(IMGS[int(img['id'])])).convert('L')
            opt=a[3] if len(a)>3 else None
            pic=pic.resize((int(og(opt,'w') or pic.width)*SS,int(og(opt,'h') or pic.height)*SS),Image.NEAREST)
            im.paste(pic,(x,y))
        elif k=='text':
            x,y,s2=a[:3]; opt=a[3] if len(a)>3 else None
            f=og(opt,'font'); lh=int(f['line_height']) if f is not None else 24
            if DEV:
                d.text((int(x)*SS,int(y)*SS-2*SS),s2,fill=0,font=_df(lh,SS))
            else:
                ft=ImageFont.truetype(FONT,int(lh*0.8)*SS)
                d.text((int(x)*SS,int(y)*SS),s2,fill=0,font=ft)
    im=im.resize((480,800),Image.LANCZOS)
    im.save(path)
    return len(o)
