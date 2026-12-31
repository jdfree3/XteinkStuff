import sys, os, json, random
# Usage: python3 apps/godfreegazette/tests/t_pics.py PATH_TO_x4-daily-paper   (after build_app.py)
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'../../..'))
sys.path.insert(0,ROOT+'/tools')
import harness
from harness import Harness, CTX
from io import BytesIO
from lupa import lua55
from PIL import Image, ImageDraw, ImageFont, ImageOps
REPO=os.path.join(sys.argv[1] if len(sys.argv)>1 else '../x4-daily-paper',''); BUILD=ROOT+'/apps/godfreegazette/build'; OUT='/tmp/gazette_shots/'; os.makedirs(OUT,exist_ok=True)
SER='/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'
F={20:ImageFont.truetype(SER,19),24:ImageFont.truetype(SER,23),30:ImageFont.truetype(SER,28)}
class P(Harness):
    """net answers from the repo folder, one answer per step(); offline / missing files can be faked"""
    def __init__(s, store=None, offline=False, missing=lambda u:False, corrupt=lambda u:False, fail_images=None):
        s.L=lua55.LuaRuntime(unpack_returned_tuples=True,encoding='latin-1')
        s.ops,s.imgs,s.alive,s.maxalive=[],{},set(),0; s.fail_images=fail_images; s.pend=[]; s.urls=[]
        s.offline,s.missing,s.corrupt=offline,missing,corrupt
        g=s.L.globals(); s.G=g
        s.inval=0
        def inv(*a): s.inval+=1
        g.rec=lambda *a:s.ops.append(a); g.pydecode=s._decode
        g.pyreq=lambda u,cb:(s.urls.append(u),s.pend.append((u,cb)))[0]
        g.pymeas=lambda t,lh:round(F[int(lh)].getlength(t)); g.pyinv=inv
        s.L.execute(CTX)
        s.L.execute('''local function mf(lh) return {line_height=lh, measure=function(self,s) return pymeas(s,lh) end} end
        ctx.fonts={small=mf(20),medium=mf(24),large=mf(30)}
        ctx.invalidate=function() pyinv() end
        ctx.net={request=function(self,o,cb) pyreq(o.url,cb) return true end, keep_wifi=function() end}
        ctx.qr={encode=function() return nil end}''')
        st=s.L.eval('store')
        for k,v in (store or {}).items(): st[k]=v
        s.L.execute("dofile('%s/index.lua')"%BUILD)
        g.on_load(g.ctx); s.api=s.L.eval('__TEST.api'); s.S=s.api['S']
    def _decode(s,b):
        t=Harness._decode(s,b)
        if t is not None:
            n=t['id']; s.alive.add(n); s.maxalive=max(s.maxalive,len(s.alive)); t['release']=lambda *a:s.alive.discard(n)
        return t
    def draw(s):
        ops=Harness.draw(s)
        for o in ops:
            if o[0]=='image': assert o[1]['id'] in s.alive,'drew a released image'
        return ops
    dark=False
    def step(s):
        if not s.pend: return False
        u,cb=s.pend.pop(0); path=REPO+u.split('/main/')[1]
        if s.offline: cb(s.G.ctx,s.L.table()); return True
        if s.missing(u) or not os.path.exists(path): cb(s.G.ctx,s.L.table(status=404,body='404')); return True
        b=open(path,'rb').read().decode('latin-1')
        if s.corrupt(u): b='\xff\xd8garbage'
        cb(s.G.ctx,s.L.table(status=200,body=b)); return True
    def run(s,n=9999):
        while n and s.step(): n-=1
    def store(s): return dict(s.L.eval('store').items())
    def shot(s,name):
        ops=s.draw(); im=Image.new('L',(480,800),255); d=ImageDraw.Draw(im)
        for o in ops:
            k=o[0]
            if k=='text':
                lh=int(o[4]['font']['line_height']); d.text((o[1],o[2]-1),o[3],font=F[lh],fill=0)
                assert o[1]+F[lh].getlength(o[3])<=481-0,(name,'text past edge',o[3]); assert o[2]+lh<=800,(name,o[3])
            elif k=='line': d.line(o[1:5],fill=0)
            elif k=='rect':
                op=o[5]; x,y,w,h=o[1:5]
                d.rectangle((x,y,x+w-1,y+h-1),fill=0 if op['fill'] else None,outline=0,width=int(op['line_width'] or 1))
            elif k=='polyline': d.line(list(o[1].values()),fill=0,width=1)
            elif k=='image':
                i=Image.open(BytesIO(s.imgs[o[1]['id']])).convert('L')
                if len(o)>4 and o[4]: i=i.resize((int(o[4]['w']),int(o[4]['h'])))
                if len(o)>4 and o[4] and o[4]['invert']: i=ImageOps.invert(i)
                im.paste(i.convert('1').convert('L'),(int(o[2]),int(o[3])))
        if s.dark: im=ImageOps.invert(im)          # what the firmware does to the finished screen
        im.save(OUT+name+'.png'); return ops
def home(h): h.S.screen='home'; return h
if __name__=='__main__':
    h=P(); h.run(3); n=len(h.shot('pend_home')); print('home before the photo arrives, ops',n, h.pend[0][0][-30:])
    h.run(); print('requests',len(h.urls),'duplicates',len(h.urls)-len(set(h.urls)), 'stored files',len(h.store()), 'redraw requests',h.inval)
    st=h.store()
    pics=[k for k in st if k.startswith('pic_')]; print('photos stored',len(pics)); E=[e['date'] for e in json.load(open(REPO+'editions/archive.json'))['editions']]; ix=json.load(open(REPO+f'editions/archive/{E[0]}/index.json')); assert len(pics)==sum('picture' in t for q in ix['sections'] for t in [q,*q['articles']])
    for d in E[:2]:
        h=P(store=st) if d==E[0] else h
        if d!=E[0]:
            h.S.sel=d; h.S.screen='summary'; h.draw(); hs=[v for k,v in h.S.hits.items()]; hs[1].fn()
        h.run(); h.S.status=None; h.shot('p_home_'+d[-2:])
        nsec=len(h.S.idx.sections)
        for i in range(1,nsec+1):
            h.S.screen='section'; h.S.sec=i; h.S.lpage=1; h.shot(f'p_sec_{d[-2:]}_{i}'); print(d,'section',i,'list pages',h.S.list_pages,end='; ')
            na=len(h.S.idx.sections[i].articles)
            for a in range(1,na+1):
                h.S.screen='section'; h.draw()
                hits=[v for k,v in h.S.hits.items()]; hits[a].fn() if h.S.list_pages==1 else None
                if h.S.screen!='read': continue
                assert h.S.art==a
                np=len(h.S.L.pages)
                txt=''
                for pg in range(1,np+1):
                    h.S.pg=pg; ops=h.shot(f'p_read_{d[-2:]}_{i}_{a}_{pg}')
                    body=[o for o in ops if o[0]=='text' and int(o[4]['font']['line_height'])==24 and o[2]>70]
                    txt+=' '.join(o[3] for o in body)+' '
                art=json.load(open(REPO+f'editions/archive/{d}/a/{h.S.idx.sections[i].articles[a].id}.json'))
                want=' '.join(art['pages']); want=want.split()
                got=txt.split()
                if h.S.L.cap: got[0]=h.S.L.cap+got[0] if len(want[0])>1 else got[0]; got=got if len(want[0])>1 else [h.S.L.cap]+got
                assert got==want or got==want[:len(got)] and want[len(got)]=='Source:',(d,i,a,len(got),len(want),[x for x in zip(got,want) if x[0]!=x[1]][:3])
        print()
    print('all story text intact; most images decoded at once',h.maxalive)
    # dark mode switch
    def inv(ops): return [bool(o[4] and o[4]['invert']) if len(o)>4 else False for o in ops if o[0]=='image' and not (len(o)>4 and o[4] and o[4]['w']==28)]
    k=P(store=st); k.run(); k.S.status=None; assert inv(k.draw())==[False,False]
    b=k.S.pic_box; hold=lambda x,y:k.G.on_input(k.G.ctx,k.L.table(type='pointer',phase='up',gesture='long',x=x,y=y))
    hold(b.x+50,b.y+50); k.dark=True; assert inv(k.shot('dark_home'))==[False,True] and k.S.screen=='home','photo inverted, masthead not'
    k.S.screen='section'; k.S.sec=2; assert inv(k.shot('dark_section'))==[True]
    [v for _,v in k.S.hits.items()][1].fn(); k.run(); assert inv(k.shot('dark_story'))==[True]
    k.S.screen='editions'; k.S.lpage=1; ops=k.shot('dark_editions'); assert any(o[0]=='text' and o[3]=='Photos: dark' for o in ops)
    k2=P(store=dict(k.L.eval('store').items())); k2.run(); assert k2.S.dark and inv(k2.draw())[-1]; print('choice kept after restart')
    k.S.screen='editions'; k.draw(); [v for _,v in k.S.hits.items()][1].fn(); assert not k.S.dark; k.S.screen='home'; assert inv(k.draw())==[False,False]; print('hold and button both switch photos')
    n=len(k.urls); hold(240,780); print('hold elsewhere still refreshes', len(k.urls)>n or len(k.pend)>0, k.S.dark)
    # sun and moon in the masthead
    t=P(store=st); t.run(); t.S.status=None
    def mark(): return [o for o in t.shot('mark_dark' if t.S.dark else 'mark_light') if o[0]=='image' and len(o)>4 and o[4] and o[4]['w']==28]
    a=mark(); ida=a[0][1]['id']; t.G.on_input(t.G.ctx,t.L.table(type='pointer',phase='up',gesture='tap',x=240,y=87)); assert t.S.dark and t.S.screen=='home'
    t.dark=True; b=mark(); assert b[0][1]['id']!=ida; print('mark at',b[0][2],b[0][3])
    t.G.on_input(t.G.ctx,t.L.table(type='pointer',phase='up',gesture='tap',x=240,y=87)); assert not t.S.dark; t.dark=False; assert mark()[0][1]['id']==ida; print('tapping the sun or moon switches')
    # failures
    e=P(store=st,offline=True); e.run(); e.shot('off_home'); print('offline with cache: photo shown',any(o[0]=='image' and o[1]['height']==116 for o in e.ops))
    m=P(missing=lambda u:'/p/' in u); m.run(); m.S.status=None; m.shot('miss_home'); m.S.screen='section'; m.S.sec=1; m.shot('miss_sec'); [v for k,v in m.S.hits.items()][1].fn(); m.shot('miss_read'); c=len(m.urls); [m.draw() for _ in range(20)]; m.run(); print('photos missing: extra requests',len(m.urls)-c)
    c=P(corrupt=lambda u:'/p/' in u); c.run(); [c.draw() for _ in range(9)]; c.run(); c.shot('bad_home'); print('corrupt photos ok')
    f=P(store=st,fail_images='all'); f.run(); f.shot('noimg'); print('no decoder ok')
    r=P(); r.run(4); r.S.screen='home'; r.draw(); r.S.hits[2].fn(); r.draw(); r.run(1); r.run(1); r.draw(); print('opened story early: next request', r.pend[0][0][-30:]); r.missing=lambda u:'/p/' in u; r.run(); r.shot('late_fail'); print('photo fails while reading: relaid',r.S.L.pic is None)
    old=json.load(open(REPO+'editions/archive.json'))['editions'][-1]['date']; o=P(store=st); o.run(); o.S.sel=old; o.S.screen='summary'; o.draw(); [v for k,v in o.S.hits.items()][1].fn(); o.run(); o.S.status=None; o.shot('old_home'); print('edition without photos ok',old)
    random.seed(5); z=P(); mx=0
    for i in range(5000):
        x=random.random()
        if x<.55: z.tap(random.randint(0,479),random.randint(0,799))
        elif x<.65: z.back()
        elif x<.8: z.key(random.choice(['up','down']))
        elif x<.9: z.G.on_input(z.G.ctx,z.L.table(type='pointer',phase='up',gesture=random.choice(['swipe_left','swipe_right','swipe_up','swipe_down','long']),x=240,y=400))
        if x>.5: z.step()
        mx=max(mx,len(z.draw()))
    print('fuzz ok, max ops',mx,'max images',z.maxalive)
    z.G.on_leave(); print('images alive after leaving',len(z.alive))
