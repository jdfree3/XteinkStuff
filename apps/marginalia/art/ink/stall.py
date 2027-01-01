"""The Pedlar's stall (0.10.0): the Pedlar himself, a toad under a drooping hat with a pack as big as he is and a wren
asleep on top (Josh's pick of three, Dec 31 2026), and the bunting: torn scraps of page with the five inks' marks."""
import math, random
import numpy as np, cv2
from rune import s, d, G
from heroes import o, l
from glyphs import closed
def bird(x, y, k=1, f=1):
    X = lambda *p: [(x + f * k * a if i % 2 == 0 else y + k * a) for i, a in enumerate(p)]
    return closed(.055, *X(-.24, .02, -.14, -.14, .04, -.15, .10, -.24, .22, -.22, .24, -.10, .16, .06, .0, .12, -.14, .10)) + s(*X(.24, -.17, .34, -.13), .05, .02) + s(*X(-.24, .02, -.38, -.05), .05, .03) + d(*X(.16, -.16), .022, .03) + s(*X(-.06, -.02, .08, .02), .035, .02)
def lantern(x, y, k=1):
    return o(x, y - .24 * k, .07 * k, .07 * k) + s(x - .13 * k, y - .14 * k, x + .13 * k, y - .14 * k, .06, .06) + closed(.05, x - .13 * k, y - .10 * k, x + .13 * k, y - .10 * k, x + .18 * k, y + .10 * k, x + .11 * k, y + .26 * k, x - .11 * k, y + .26 * k, x - .18 * k, y + .10 * k) + d(x, y + .08 * k, .05 * k, .10 * k)
G['ped_toad']=(closed(.085,-.02,-.34,.10,-.66,.20,-.96,.44,-1.06,.66,-.94,.74,-.76,.56,-.84,.50,-.68,.62,-.50,.78,-.36)
 +l(.050,.08,-.52,.30,-.58,.60,-.52)+closed(.045,.56,-.56,.70,-.74,.92,-.78,.84,-.60,.66,-.52)
 +l(.085,-.40,-.10,-.16,-.30,.20,-.38,.62,-.38,.98,-.26,1.20,.0)+l(.070,-.40,-.10,-.06,-.16,.38,-.20,.80,-.14,1.20,.0)
 +l(.080,-.10,-.10,-.20,.14,-.08,.36,.20,.46,.54,.46,.84,.34,.94,.12,.90,-.06)+o(.20,.02,.105,.115)+o(.62,.02,.105,.115)+d(.235,.03,.042,.055)+d(.655,.03,.042,.055)
 +l(.050,-.02,.18,.12,.28,.38,.33,.66,.28,.80,.16)+d(.37,.12,.018,.022)+d(.47,.12,.018,.022)+s(-.06,.13,-.01,.20,.035,.03)+s(.84,.11,.79,.18,.035,.03)
 +l(.080,-.04,.42,-.16,.66,-.18,1.0)+l(.080,.86,.38,.98,.62,1.0,1.0)+l(.060,-.18,1.0,.04,1.05,.26,.99,.50,1.05,.76,.99,1.0,1.02)+o(.20,1.07,.15,.055)+o(.66,1.07,.15,.055)
 +l(.055,.10,.48,.32,.60,.60,.56,.78,.44)+l(.050,.40,.60,.34,.78,.42,.90)+l(.050,.48,.60,.54,.76,.50,.86)
 +l(.075,.92,.58,1.10,.60,1.24,.46)+l(.060,1.24,.46,1.22,.10,1.30,-.20,1.46,-.28,1.50,-.16)+lantern(1.50,.20,.92)
 +closed(.085,-.20,.08,-.44,-.12,-.86,-.16,-1.20,.02,-1.34,.40,-1.26,.80,-1.04,1.04,-.50,1.06,-.24,.96)+l(.050,-.34,.16,-.70,.28,-1.02,.24,-1.26,.14)+closed(.045,-.94,.54,-.64,.48,-.58,.76,-.88,.82)+s(-.98,.62,-.90,.60,.03,.03)+s(-.78,.46,-.76,.56,.03,.03)+s(-.62,.64,-.54,.62,.03,.03)
 +o(-.78,-.32,.44,.14)+o(-.34,-.32,.07,.13)+s(-.96,-.44,-.94,-.20,.04,.04)+l(.045,-1.20,.02,-1.40,.10,-1.46,.24)+closed(.055,-1.60,.34,-1.48,.26,-1.34,.34,-1.34,.56,-1.58,.56)+s(-1.60,.40,-1.70,.36,.05,.03)
 +bird(-.84,-.58,.95))

def bunting(wet, drips, W=480, H=46, n=12, seed=5):
    Z=8; r=random.Random(seed); I=np.full((H*Z,W*Z),255,np.uint8)
    sag=lambda x:3.5+6.5*abs(math.sin(math.pi*(x/(W/2))))          # two swags, pinned at the sides and in the middle
    step=W/n; marks=['sun','flame','quill','leaf','drop']; order=[0,3,1,4,2,0,4,1,3,2,0,3]; P=[]
    for i in range(n):
        x0,x1=i*step+4,(i+1)*step-4; y0,y1=sag(x0),sag(x1); ln=27+r.uniform(-1.5,2); cx=(x0+x1)/2+r.uniform(-1.5,1.5); Q=[(x0,y0),(x1,y1)]
        # down the right side, a ragged swallowtail at the foot, and up the left
        for t in(.35,.7): Q.append((x1-1.2*t+r.uniform(-.5,.5),y1+ln*t))
        Q+=[(x1-1.5,y1+ln),(cx+5,y1+ln-4+r.uniform(-1,1)),(cx,y0+ln-6),(cx-5,y0+ln-4+r.uniform(-1,1)),(x0+1.5,y0+ln)]
        for t in(.7,.35): Q.append((x0+1.2*t+r.uniform(-.5,.5),y0+ln*t))
        P.append((np.array([[int(a*Z),int(b*Z)] for a,b in Q],np.int32),(x0+x1)/2,(y0+y1)/2,i))
    for q,cx,y,i in P:
        cv2.fillPoly(I,[q],0 if i%2 else 255); cv2.polylines(I,[q],True,0,int(1.9*Z),cv2.LINE_AA)
    X=np.linspace(0,W,400); cv2.polylines(I,[np.array([[int(x*Z),int((sag(x)-.3)*Z)] for x in X],np.int32)],False,0,int(2.3*Z),cv2.LINE_AA)
    I=cv2.GaussianBlur(I,(0,0),Z*.35); a=np.where(cv2.resize(I,(W,H),interpolation=cv2.INTER_AREA)<128,0,255).astype(np.uint8)
    for q,cx,y,i in P:
        g=wet('i_'+marks[order[i]],17,17,7.6,1.05,runs=0)<128; X0,Y0=int(round(cx-8.5)),int(round(y+2)); v=a[Y0:Y0+17,X0:X0+17]; v[g]=255 if i%2 else 0
    # two scraps still wet
    a=drips(a,((int(step*3.5),30,9,1.3),(int(step*9.4),29,7,1.2))); return a
