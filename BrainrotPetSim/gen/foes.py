"""Enemies: one animal for every zone and one boss for every world -> game/assets/Props/<Name>.txt, joints, names and boss places -> game/data/Foes.json
python foes.py [Name...]   python foes.py data (only the json).  Front looks at -Y, Z up, size like the piggy bank (about 9 high)"""
import sys,json,math,os,numpy as np
import pack
from props import M,Limbs,S,C,rot,IR,GO
O=lambda *a:np.array(a,float)
IV='#f3e6c4'; INKY='#1a0f1c'
def fluff(m,c,R,r,col,n=16,var=.05):                    # wool, clouds, foam
    g=math.pi*(3-5**.5)
    for i in range(n):
        z=1-1.7*(i+.5)/n; w=math.sqrt(max(0,1-z*z)); m.ball((c[0]+w*math.cos(g*i)*R[0],c[1]+w*math.sin(g*i)*R[1],c[2]+z*R[2]),r*(1+.18*math.sin(i*2.3)),col,n=16,var=var,ink=0)
def crown(m,p,r,c=GO,n='#ff3b5c',tilt=-8):
    q=rot(tilt,0,0); p=O(*p)
    m.cone(p,r,r*1.12,r*.62,c,10,(tilt,0,0),ink=.14)
    for k in range(5): a=k*72+90; d=q@O(C(a)*.25,S(a)*.25,1); m.spike(p+q@O(C(a)*r*.98,S(a)*r*.98,r*.5),d,r*.95,r*.3,c,5,ink=.12); m.ball(p+q@O(C(a)*r*1.2,S(a)*r*1.2,r*1.5),r*.15,n,n=10,neon=True,ink=0)
def halo(m,p,r): m.ring(p,r,.24,'#ffe27a',14,neon=True,ink=0)
def eyes(h,x,y,z,s,c,dark,brow=True):
    for k in(-1,1):
        h.box((k*x,y,z),(1.3*s,.7*s,.95*s),INKY,(12,-k*14,-k*20),bev=.15,ink=0); h.box((k*x*.96,y-.3*s,z-.04),(.9*s,.3*s,.5*s),c,(12,-k*18,-k*20),neon=True,ink=0)
        if brow: h.box((k*x*1.04,y-.12*s,z+.62*s),(1.7*s,.8*s,.46*s),dark,(12,-k*22,-k*20),bev=.12,ink=0)
def horn(h,kind,x,y,z,s,c,tip=None,n=None):
    for k in(-1,1):
        if kind=='bull': P=[(x,y,z),(x+1.5,y,z+.35),(x+2.6,y-.3,z+1.3),(x+2.9,y-.7,z+2.7)]; R=[.62,.52,.36,.03]
        elif kind=='goat': P=[(x*.6,y,z),(x*.8,y+.5,z+1.6),(x,y+1.6,z+2.9),(x*1.2,y+3,z+3.4)]; R=[.55,.45,.3,.03]
        elif kind=='antler': P=[(x*.7,y,z),(x+.9,y+.4,z+1.6),(x+1.7,y+.3,z+3.4),(x+1.5,y-.3,z+5)]; R=[.42,.34,.24,.03]
        else: P=[(x*.7+min(a/200,1)*1.2+.0032*a,y+1.35-1.75*math.cos(math.radians(a)),z-.1+1.75*math.sin(math.radians(a))) for a in range(30,321,36)]; R=[.78-.075*i for i in range(len(P))]
        P=[O(k*a,b,d)*1. for a,b,d in P]; o=O(k*x*.6,y,z); P=[o+(p-o)*s for p in P]
        for i,(a,b) in enumerate(zip(P,P[1:])): h.rod(a,b+(b-a)*.06,R[i]*s,(tip or c) if i==len(P)-2 else c,max(R[i+1]*s,.02),7,ink=0,neon=bool(n) and i==len(P)-2)
        if kind=='antler': [h.spike(P[i],(k*.5,-.7,.9),1.5*s,.24*s,c,5,ink=0) for i in(1,2)]
def wing(m,k,c,c2,s,feather):
    b=O(k*1.5,-.6,7.2)
    if feather:
        for i in range(6): a=62-i*19; d=O(k*C(a),.35+.05*i,S(a)); L=(7.4-.7*i)*s; u=O(0,1,0); w=np.cross(d,u); w/=np.linalg.norm(w); p=b+O(0,i*.28,-.15*i); m.hull([p+d*L*f+w*q*s+u*e for f,q in((0,.35),(0,-.35),(.6,.85),(.6,-.75),(.92,.5),(1,-.1)) for e in(-.13,.13)],c if i%2 else c2,var=.03,ink=0)
        return
    j=b+O(k*3.2,.3,3.4)*s; m.rod(b,j,.5*s,c,.4*s,6,ink=0); T=[j+O(k*x,y,z)*s for x,y,z in((3.9,1.2,1.2),(4.1,1.8,-2.2),(2.2,2.2,-4.4))]
    for t in T: m.rod(j,t,.32*s,c,.05,5,ink=0)
    Q=[b+O(0,1.8,-1.6)]+T[::-1]
    for p,q in zip(Q,Q[1:]): m.hull([v+O(0,e,0) for v in(j,p,q,b if p is Q[0] else j,(p+q)/2*.86+j*.14) for e in(-.07,.07)],c2,var=.04,ink=0)
    m.spike(j,(k*.1,-.4,1),1.5*s,.3*s,IV,5,ink=0)
def leg(k,x,y,col,col2,foot,fc,w=1.,hind=False,neon=None):
    m=M(0); r=(1.6 if hind else 1.4)*w; m.ball((k*x,y,3.8),r,col,(.82,1.1,1.15),n=26,var=.035)
    e=.35 if hind else -.15; m.rod((k*(x+.12),y+.1,3.1),(k*(x+.18),y+e,1),1.0*w,col2,.78*w,9)
    p=(k*(x+.18),y+e)
    if neon: m.cone((*p,1.5),.98*w,.94*w,.3,neon,9,neon=True,ink=0)
    if foot=='hoof': m.cone((*p,0),1.12*w,.86*w,1.15,fc,8,ink=0)
    else:
        m.ball((p[0],p[1]-.35,.62),1.12*w,col2,(1,1.25,.6),n=20,var=.03)
        for j in(-1,0,1):
            m.ball((p[0]+j*.62*w,p[1]-1.35*w,.45),.46*w,col2,(1,1.1,.85),n=12,var=.02)
            if foot=='claw': m.spike((p[0]+j*.66*w,p[1]-1.65*w,.42),(j*.15,-1,-.18),1.05*w,.2*w,fc,5,ink=0)
    return m
def beast(c,c2,c3,dk,ey,*,girth=1.,long=1.,head=1.,snout='pig',ears='point',horns=None,hc=IV,ht=None,hs=1.,tail='tuft',back=None,bc=None,foot='hoof',fc='#33202c',w=1.,glow=None,wings=None,extra=None,boss=False):
    q=Limbs(); b=q.add('Body',M(0)); rx,ry,rz=3.0*girth,4.3*long,2.75*girth; z0=5.3
    b.ball((0,.4,z0),1,c,(rx,ry,rz),n=70,var=.04); b.ball((0,.1,z0-.55*girth),1,c3,(rx*.86,ry*.94,rz*.92),n=40,var=.03)
    b.ball((0,-2.1*long,z0+.35),1,c2,(rx*.95,ry*.5,rz*1.0),n=44,var=.04)                                          # chest and shoulders
    yb=lambda t:.4+ry*t; top=lambda t:z0+rz*math.sqrt(max(0,1-t*t))
    if glow:                                                                                                    # shining cracks along the flanks
        for k in(-1,1):
            for i,(t,u) in enumerate(((-.5,10),(-.1,25),(.3,8),(.62,22))):
                f=lambda a,e,g=1.005:O(k*rx*g*C(e)*math.sqrt(1-a*a),yb(a),z0+rz*g*S(e)*math.sqrt(1-a*a))
                P=[f(t-.1,u+22),f(t+.02,u+4),f(t-.04,u-12)]; [b.rod(p,r,.17,glow,.13,5,neon=True,ink=0) for p,r in zip(P,P[1:])]
    if back=='spikes': [b.spike((0,yb(t),top(t)-.25),(0,.45,1),l*(1.25 if boss else 1),.55,bc or dk,5,ink=0) for t,l in((-.72,1.7),(-.42,2.2),(-.1,2.3),(.22,2.0),(.52,1.6),(.78,1.1))]
    if back=='crystals':
        for t,l,a in((-.62,2.4,18),(-.35,3.3,-14),(-.05,2.8,20),(.25,3.1,-18),(.55,2.1,12),(-.2,2.2,46),(.1,2.0,-48)): b.gem((rx*S(a)*.8,yb(t),z0+rz*C(a)*math.sqrt(1-t*t)-.3),(S(a),.25,C(a)),l*(1.25 if boss else 1),.62,bc,5)
    if back=='plates':
        for t in(-.7,-.42,-.12,.18,.48,.76):
            r=math.sqrt(1-t*t); [b.box((rx*S(a)*r*1.02,yb(t),z0+rz*C(a)*r*1.02),(2.1*girth,1.35,.5),bc or IR,(0,a,0),bev=.2,ink=0) for a in(-52,0,52)]; b.spike((0,yb(t),top(t)),(0,.3,1),1.0,.4,GO,4,ink=0)
    if back=='shell':
        b.ball((0,.7,z0+.5),1,bc,(rx*1.22,ry*.98,rz*1.32),n=60,var=.09); b.ring((0,.7,z0+.1),1,.42,c3,16,ink=0); b.L['Body'].pop()
        for i in range(16): a0,a1=i*22.5,i*22.5+22.5; b.rod((C(a0)*rx*1.24,.7+S(a0)*ry*1.0,z0+.05),(C(a1)*rx*1.24,.7+S(a1)*ry*1.0,z0+.05),.5,dk,n=6,ink=0)
    if back=='wool': fluff(b,(0,.5,z0+.35),(rx*.98,ry*.9,rz*.92),1.45*girth,bc,26)
    if back=='bones':
        for t in(-.55,-.25,.05,.35,.65): r=math.sqrt(1-t*t); P=[(rx*1.06*S(a)*r,yb(t),z0+rz*1.06*C(a)*r) for a in range(-110,111,27)]; [b.rod(p,s,.3,IV,.3,6,ink=0) for p,s in zip(P,P[1:])]; b.ball((0,yb(t),top(t)+.25),.55,IV,(1,.9,1),n=14,var=.03)
    h=q.add('Head',M(0)); s=head; hy,hz=-3.9*long,7.3; hp=lambda x,y,z:(x*s,hy+(y+3.9)*s,hz+(z-7.3)*s)
    h.ball(hp(0,-3.5,6.4),1.75*s,c2,(1,1.3,1.05),n=26,var=.035)                                                     # neck
    h.ball(hp(0,-5.1,7.5),2.3*s,c,(1.03,1.02,.95),n=48,var=.035); hh=lambda x,y,z,r,col,sq=(1,1,1),n=24,**k:h.ball(hp(x,y,z),r*s,col,sq,n=n,var=.03,**k)
    if snout=='pig':
        h.cone(hp(0,-6.4,7.0),1.45*s,1.2*s,1.5*s,c2,12,(90,0,0),ink=0).cone(hp(0,-7.75,7.0),1.42*s,1.3*s,.5*s,c3,12,(90,0,0),ink=0); [hh(x*.52,-8.25,7.05,.32,INKY,(.8,.35,1.25),12) for x in(-1,1)]
        [h.spike(hp(x*1.05,-7.3,6.2),(x*.5,-.45,1),1.9*s,.36*s,hc,5,ink=0) for x in(-1,1)]; hh(0,-5.8,5.9,1.35,c2,(1.05,1.1,.6))
    elif snout=='bull':
        hh(0,-6.9,6.7,1.55,c3,(1.08,1.15,.88),34); [hh(x*.62,-8.45,6.95,.34,INKY,(1,.5,.9),12) for x in(-1,1)]; hh(0,-6.6,5.75,1.2,c2,(1,1.1,.55)); h.ring(hp(0,-8.6,6.25),.62*s,.14*s,GO,12,'x',ink=0)
    elif snout=='goat':
        hh(0,-6.8,6.7,1.25,c3,(.92,1.45,.85),30); [hh(x*.42,-8.45,6.95,.2,INKY,(1,.6,.8),10) for x in(-1,1)]; h.spike(hp(0,-7.1,5.9),(0,-.25,-1),2.2*s,.55*s,c3,6,ink=0)
    elif snout=='wolf':
        hh(0,-7.2,7.0,1.15,c3,(.9,1.75,.72),30); hh(0,-7.0,6.05,.95,c2,(.86,1.6,.42),22); hh(0,-9.1,7.45,.42,INKY,(1.15,.8,.85),14)
        for x in(-1,1): [h.spike(hp(x*(.8-.09*i),-7.1-.62*i,6.62),(0,-.1,-1),(.95 if i==2 else .6)*s,.18*s,'#ffffff',4,ink=0) for i in range(3)]; h.spike(hp(x*1.9,-4.6,6.9),(x*.9,.8,-.25),1.7*s,.75*s,c3,5,ink=0)
    elif snout=='rat':
        h.cone(hp(0,-6.2,7.0),1.6*s,.55*s,2.9*s,c2,10,(84,0,0),ink=0); hh(0,-9.2,6.8,.5,'#ff7fa8',(1.1,.9,.9),14); [h.box(hp(x*.27,-8.0,6.05),(.46*s,.26*s,1.0*s),'#fffbe8',bev=.06,ink=0) for x in(-1,1)]
        for x in(-1,1): [h.rod(hp(x*.6,-8.4,6.8),hp(x*2.6,-8.2+.3*i,6.5+.55*i),.06*s,dk,.03,4,ink=0) for i in range(3)]
    elif snout=='lizard':
        hh(0,-7.1,7.0,1.5,c2,(1.05,1.6,.62),34); hh(0,-7.0,6.2,1.35,c3,(1.05,1.55,.42),24); [hh(x*.55,-9.3,7.35,.2,INKY,(1,.6,.8),10) for x in(-1,1)]
        for x in(-1,1): [h.spike(hp(x*(1.25-.13*i),-6.6-.62*i,6.72),(0,0,-1),.62*s,.17*s,'#ffffff',4,ink=0) for i in range(4)]
    elif snout=='bear':
        hh(0,-6.9,6.8,1.2,c3,(1.05,1.15,.85),30); hh(0,-8.1,7.25,.5,INKY,(1.25,.8,.85),14)
    if snout=='skull': 
        hh(0,-7.1,6.95,1.25,IV,(.92,1.6,.7),30); hh(0,-6.8,5.95,1.0,IV,(.9,1.5,.35),22); hh(0,-8.95,7.3,.42,INKY,(1,.5,1),12); hh(0,-5.3,7.8,2.15,IV,(1.05,1,.9),40)
        for x in(-1,1): [h.spike(hp(x*(.8-.09*i),-7.0-.6*i,6.5),(0,-.05,-1),.7*s,.18*s,'#ffffff',4,ink=0) for i in range(4)]
    ez={'lizard':8.35,'rat':7.95}.get(snout,8.15); eyes(h,1.12*s,hp(0,-6.95 if snout!='rat' else -6.6,0)[1],hp(0,0,ez)[2],s*(1.05 if boss else .95),ey,dk)
    for x in(-1,1):
        e=x*1.5
        if ears=='point': h.hull([hp(*v) for v in((e-.6*x,-4.9,9.0),(e+.9*x,-4.7,8.6),(e+.2*x,-4.1,8.8),(e+.75*x,-4.8,11.3))],c2,ink=0); h.hull([hp(*v) for v in((e-.3*x,-5.05,9.1),(e+.6*x,-4.95,8.9),(e+.25*x,-4.8,9),(e+.6*x,-4.95,10.6))],dk,ink=0)
        if ears=='round': hh(x*1.95,-4.7,9.35,1.15,c2,(1,.42,1),22); hh(x*1.95,-5.05,9.35,.76,c3,(1,.42,1),16)
        if ears=='fold': h.hull([hp(*v) for v in((x*1.7,-4.9,8.7),(x*1.8,-4.3,8.3),(x*3.7,-4.9,8.1),(x*3.3,-5.1,7.3),(x*2.6,-4.4,8.5))],c2,ink=0)
    if horns: horn(h,horns,1.5*s,hp(0,-4.9,0)[1],hp(0,0,9.1)[2],hs*s,hc,ht,ht if ht else None)
    if wings:
        for n,k in(('WL',1),('WR',-1)): wing(q.add(n,M(0)),k,*wings[:2],wings[2]*(1.25 if boss else 1),wings[3])
    sx=1.95*girth; yf,yh=-2.2*long,3.0*long
    for n,k,y,hd in(('FL',1,yf,0),('FR',-1,yf,0),('BL',1,yh,1),('BR',-1,yh,1)): q.add(n,leg(k,sx,y,c,c2,foot,fc,w,hd,glow if boss else None))
    t=q.add('Tail',M(0)); ty=yb(.93); tz=z0+.9
    if tail=='tuft': P=[(0,ty+a*.55,tz+.5*math.sin(a*1.1)-.22*a) for a in range(6)]; [t.rod(a,b2,.3,dk,.24,6,ink=0) for a,b2 in zip(P,P[1:])]; t.ball(P[-1],.75,dk if not glow else glow,(.8,1.2,.9),n=18,neon=bool(glow))
    if tail=='fluff': [t.ball((0,ty+a*1.05,tz+.62*a-.09*a*a),r,c if i<2 else c3,(1,1.2,1),n=24,var=.05) for i,(a,r) in enumerate(((0,.75),(1,1.05),(2.1,1.15),(3.2,.85)))]; t.spike((0,ty+3.9,tz+1.4),(0,1,.35),1.9,.62,glow or c3,6,neon=bool(glow),ink=0)
    if tail=='ball': t.ball((0,ty+.35,tz+.5),1.05,bc or c3,n=22,var=.05)
    if tail in('long','spike'):
        P=[(0,ty+a*1.05,tz-.35*a+.075*a*a) for a in range(7)]; [t.rod(a,b2,.95-.13*i,c if tail=='spike' else c3,.83-.13*i,8,ink=0) for i,(a,b2) in enumerate(zip(P,P[1:]))]
        if tail=='spike': [t.spike((0,p[1],p[2]+.6-.08*i),(0,.5,1),1.0-.08*i,.3,bc or dk,4,ink=0) for i,p in enumerate(P[:-1])]; e=P[-1]; t.hull([(0,e[1]+2.2,e[2]+.3),(1.05,e[1]+.7,e[2]+.1),(-1.05,e[1]+.7,e[2]+.1),(0,e[1],e[2]+.45),(0,e[1],e[2]-.2)],glow or dk,neon=bool(glow),ink=0)
    J={'Head':(0,hy+.9,hz-.6),'Tail':(0,ty,tz),'FL':(sx,yf,4.4),'FR':(-sx,yf,4.4),'BL':(sx,yh,4.4),'BR':(-sx,yh,4.4),'WL':(1.4,-.6,7.2),'WR':(-1.4,-.6,7.2)}
    if extra: extra(q,hp,s,dict(rx=rx,ry=ry,rz=rz,z0=z0,top=top,yb=yb))
    if boss:                                                                                                    # armour of a king
        for k in(-1,1): 
            b.ball((k*rx*.86,-2.3*long,z0+1.5),1.75,bc if back=='plates' else IR,(1,1.15,.8),n=26,var=.04); b.ring((k*rx*.86,-2.3*long,z0+1.3),1,.1,GO,8,ink=0)
            [b.spike((k*(rx*.86+.5*o),-2.3*long+o2,z0+2.5),(k*(.5+.4*o),o2*.4,1),1.9,.45,GO,5,ink=0) for o,o2 in((0,-.9),(1,.1),(0,1.0))]
        b.ring((0,-3.1*long,z0+.5),2.5*girth,.36,GO,14,'x',ink=0); b.gem((0,-3.75*long,z0-1.4),(0,-1,-.2),1.5,.75,ey,5)
        crown(h,hp(0,-4.9,9.35),1.55*s,GO,ey)
    q.J={k:v for k,v in J.items() if k in q.limbs}; return q
def crab(c,c2,c3,dk,ey,top=None,glow=None,boss=False):
    q=Limbs(); b=q.add('Body',M(0)); b.ball((0,.3,4.6),1,c,(4.4,3.4,2.1),n=70,var=.05); b.ball((0,.1,4.0),1,c3,(4.0,3.15,1.6),n=40,var=.03)
    for i in range(13): a=200+i*140/12-40; b.spike((C(a)*4.15,.3+S(a)*3.15,4.7),(C(a),S(a),.35),.95,.42,dk,4,ink=0)
    for x,y in((-1.6,.9),(1.7,1.2),(0,2.1),(-2.9,.1),(2.9,0),(.1,.1)): b.ball((x,y,4.6+2.05*math.sqrt(max(0,1-(x/4.4)**2-((y-.3)/3.4)**2))),.5,glow or c2,(1,1,.45),n=14,neon=bool(glow))
    b.box((0,-2.95,4.1),(2.2,.5,.55),INKY,(-14,0,0),bev=.12,ink=0); [b.spike((x,-3.2,4.32),(0,-.15,-1),.55,.16,'#ffffff',4,ink=0) for x in(-.75,-.25,.25,.75)]
    h=q.add('Head',M(0))
    for k in(-1,1): h.rod((k*1.05,-2.4,5.6),(k*1.35,-2.9,7.7),.36,c2,.3,8,ink=0); h.ball((k*1.38,-2.95,8.2),.86,'#fff8ea',n=26); h.ball((k*1.34,-3.62,8.2),.42,ey,(.9,.5,1.15),n=14,neon=True); h.box((k*1.4,-3.2,8.95),(1.7,1.4,.45),dk,(10,-k*24,-k*8),bev=.12,ink=0)
    for n,k in(('FL',1),('FR',-1)):                                                                             # claws
        m=q.add(n,M(0)); m.rod((k*3.4,-1.6,4.4),(k*5.2,-3.1,4.2),.72,c2,.6,8,ink=0); m.ball((k*5.2,-3.1,4.2),.85,c,n=20); m.rod((k*5.2,-3.1,4.2),(k*4.7,-4.9,5),.6,c2,.75,8,ink=0)
        f=1.35 if boss else 1.1; p=O(k*4.6,-5.7,5.3); m.ball(p,1.5*f,c,(.8,1.1,1),n=36,var=.05)
        m.hull([p+O(k*a,y,z)*f for a,y,z in((.6,-.9,.5),(-.6,-.9,.5),(.5,-.6,1.4),(-.5,-.6,1.4),(.3,-2.6,1.7),(-.3,-2.6,1.7),(0,-3.6,.75))],c,var=.05,ink=0); m.hull([p+O(k*a,y,z)*f for a,y,z in((.5,-.8,-.3),(-.5,-.8,-.3),(.4,-.6,-1.1),(-.4,-.6,-1.1),(0,-2.9,-.55),(0,-2.3,-1.1))],c2,var=.05,ink=0)
        [m.spike(p+O(0,-1.5-.6*i,.62)*f,(0,-.1,-1),.55,.17,'#ffffff',4,ink=0) for i in range(3)]
    for n,k in(('BL',1),('BR',-1)):
        m=q.add(n,M(0))
        for i,y in enumerate((-.6,.9,2.3)): a=O(k*3.4,y,4.2); j=O(k*(5.7+.2*i),y+.5*i,5.3-.2*i); e=O(k*(6.7+.25*i),y+.9*i,0); m.rod(a,j,.52,c2,.44,7,ink=0); m.ball(j,.52,c,n=12); m.rod(j,e,.42,c,.05,6,ink=0)
    if top: top(b)
    if boss: crown(b,(0,.6,6.35),1.9,GO,ey,0); [b.spike((k*3.2,.6+y,5.6),(k*.7,y*.2,1),2.4,.6,GO,5,ink=0) for k in(-1,1) for y in(-1,.6,2)]
    q.J={'Head':(0,-2.4,5.6),'FL':(3.4,-1.6,4.4),'FR':(-3.4,-1.6,4.4),'BL':(3.4,.8,4.2),'BR':(-3.4,.8,4.2)}; return q
# ---------- things they wear
def pasta(b):
    for i in range(9): a=i*40; P=[(C(a+t*9)*(2.2-.18*t)*(1 if i%2 else .8),.4+S(a+t*9)*(1.9-.16*t),6.35+.28*t+.2*math.sin(t+i)) for t in range(7)]; [b.rod(p,s,.26,'#ffd35a',.26,5,ink=0) for p,s in zip(P,P[1:])]
    b.ball((0,.4,8.1),1.15,'#8a3f22',n=26,var=.08); b.ball((1.6,1,7.6),.85,'#8a3f22',n=20,var=.08); b.ball((0,.3,8.85),.75,'#d8301f',(1.2,1.1,.5),n=18)
def voidtop(b): [b.gem((x,y,5.9),(x*.2,.2,1),l,.65,'#a45cff',5) for x,y,l in((0,.6,3.4),(-1.8,1,2.4),(1.8,1.1,2.6),(-.8,2.2,1.9),(1,2.3,1.8))]
def phones(q,hp,s,g):
    h=q.limbs['Head']; P=[hp(2.5*S(a),-4.9,7.6+2.75*C(a)) for a in range(-90,91,20)]; [h.rod(a,b,.24,'#1c1838',.24,6,ink=0) for a,b in zip(P,P[1:])]
    for k in(-1,1): h.rod(hp(k*2.2,-4.9,7.6),hp(k*2.95,-4.9,7.6),.95*s,'#1c1838',.95*s,10,ink=0); h.rod(hp(k*2.95,-4.9,7.6),hp(k*3.1,-4.9,7.6),.6*s,'#4fe3ff',.6*s,10,neon=True,ink=0)
    b=q.limbs['Body']; b.rod((0,1,g['top'](.14)-.2),(0,1.2,g['top'](.14)+1.9),.28,'#c9ced8',.24,8,ink=0); b.ball((0,1.25,g['top'](.14)+2.3),.75,'#ff2a4a',n=22)
def space(q,hp,s,g):
    b=q.limbs['Body']; b.ring((0,-3.3,6.6),2.1,.4,'#e8ecf4',14,'x',ink=0); b.box((0,1.2,8.6),(2.8,2.6,2.2),'#e8ecf4',bev=.4,ink=0); [b.cone((x*.8,2.7,8.5),.42,.6,1.2,'#ff8a2a',8,(-90,0,0),ink=0) for x in(-1,1)]; b.box((0,-.15,8.8),(1.6,.2,.7),'#4fe3ff',neon=True,ink=0)
    h=q.limbs['Head']; h.rod(hp(0,-4.6,9.4),hp(0,-4.6,11),.1*s,'#c9ced8',.08,5,ink=0); h.ball(hp(0,-4.6,11.2),.36*s,'#4fe3ff',n=12,neon=True)
def meteor(q,hp,s,g):
    b=q.limbs['Body']; [b.gem((x,y,8.2-abs(x)*.35-abs(y-.7)*.12),(x*.3,(y-.7)*.2,1),l,.7,'#ff8a2a',5) for x,y,l in((0,-.6,2.6),(-1.9,.8,2.1),(1.9,.4,2.3),(.2,2.4,2.2))]; [b.ball((x,y,7.7-abs(x)*.4),.8,'#4a3f52',(1,1,.6),n=14,var=.1) for x,y in((1.1,1.7),(-1.1,2),(-1.3,-.9),(1.4,-1.2))]
def garden(q,hp,s,g):
    b=q.limbs['Body']; import random; r=random.Random(4)
    for i,(x,y) in enumerate(((0,0),(-1.8,1),(1.8,.6),(.4,2.4),(-1.2,-1.6),(1.4,-1.3),(-1,2.9))):
        z=5.8+3.5*math.sqrt(max(0,1-(x/3.8)**2-((y-.7)/4.4)**2)); b.rod((x,y,z-.4),(x,y,z+.9),.12,'#2f9a3f',.1,5,ink=0); [b.ball((x+C(a)*.42,y+S(a)*.42,z+1),.32,('#ff7fc0','#fff4fb','#ffd23a')[i%3],(1,1,.6),n=10) for a in range(0,360,72)]; b.ball((x,y,z+1.1),.26,'#ffb81a' if i%3!=2 else '#ff7a2a',n=10)
def gift(q,hp,s,g):
    b=q.limbs['Body']; b.box((0,.9,9),(3.6,3.6,3),'#ffffff',(0,0,10),bev=.2,ink=0); b.box((0,.9,9),(3.75,.8,3.1),'#e23b5a',(0,0,10),ink=0); b.box((0,.9,9),(.8,3.75,3.1),'#e23b5a',(0,0,10),ink=0); [b.ball((k*.85,.9,11),.75,'#e23b5a',(1.2,.6,.75),n=16) for k in(-1,1)]; b.ball((0,.9,10.9),.4,'#ff8098',n=10)
    q.limbs['Body'].ring((0,-3.2,6.3),2.0,.4,'#ffffff',12,'x',ink=0)
def armour(q,hp,s,g):
    h=q.limbs['Head']; h.box(hp(0,-6.1,9.05),(3.2*s,2.6*s,.5*s),'#565e70',(-16,0,0),bev=.18,ink=0); h.box(hp(0,-7.3,8.1),(.6*s,1.8*s,1.6*s),'#565e70',(-14,0,0),bev=.15,ink=0); [h.ball(hp(x,-7.1,9.0),.2*s,GO,n=8) for x in(-1.2,1.2)]
def hal(q,hp,s,g): halo(q.limbs['Head'],hp(0,-4.9,11.6),1.9*s)
def croissant(q,hp,s,g):
    b=q.limbs['Body']; P=[(3.2*S(a),1+.2*abs(a)/30,g['top'](.1)-.3+3.0*C(a)*.35) for a in range(-75,76,25)]; [b.ball(p,1.35-.32*abs(i-3)*.75,'#e08a2a' if i%2 else '#f0a640',(.85,1.05,1),n=22,var=.05) for i,p in enumerate(P)]
def scars(q,hp,s,g): pass
Z={ # name, title, builder, attacks, way to die, colours of the hit: light, chips
'CrabPasta':('Pasta Crab',lambda:crab('#ff6a2a','#ff8f4a','#ffd9a8','#b3361a','#2a1a10',pasta),'crab','splat','#ffd35a','#ff7a3a'),
'RatArcade':('Pixel Rat',lambda:beast('#7a3fe0','#9a63f5','#d9b8ff','#3a1a7a','#4fe3ff',girth=.92,snout='rat',ears='round',tail='long',foot='paw',extra=phones),'rat','glitch','#4fe3ff','#9a63f5'),
'BullLava':('Lava Bull',lambda:beast('#4a2f38','#5e3b42','#7a4a48','#26151c','#ffd21a',girth=1.12,snout='bull',ears='fold',horns='bull',hc='#e8d8b8',ht='#ff7a1a',tail='tuft',back='spikes',bc='#2f1d25',glow='#ff6a14',w=1.12),'bull','burn','#ff8a2a','#5e3b42'),
'GoatMoon':('Moon Goat',lambda:beast('#c9d0e0','#dfe5f2','#f4f7ff','#7a86a6','#4fe3ff',snout='goat',ears='fold',horns='goat',hc='#9aa6c4',tail='ball',extra=space),'goat','float','#4fe3ff','#c9d0e0'),
'TurtleMeteor':('Meteor Turtle',lambda:beast('#8a7466','#a08a78','#c9b49c','#4a3a3a','#ff8a2a',girth=.95,head=.82,snout='lizard',ears=None,tail='ball',back='shell',bc='#5a4c60',foot='claw',fc=IV,extra=meteor),'turtle','crumble','#ff8a2a','#5a4c60'),
'LizardDisco':('Disco Lizard',lambda:beast('#ff4fc4','#ff7ad6','#ffd0f0','#8a1f7a','#4fe3ff',girth=.88,long=1.08,snout='lizard',ears=None,tail='spike',back='spikes',bc='#4fe3ff',foot='claw',fc='#ffffff'),'lizard','glitch','#ff7ad6','#ff4fc4'),
'CrabVoid':('Void Crab',lambda:crab('#4a2f9a','#6a48c8','#8a6ae0','#20124a','#ff4fe0',voidtop,'#c07aff'),'crab','implode','#c07aff','#4a2f9a'),
'BoarSnow':('Snow Boar',lambda:beast('#e4eef8','#f4f9ff','#ffffff','#86a4c4','#2f9aff',girth=1.08,snout='pig',ears='point',hc='#9fe4ff',tail='tuft',back='wool',bc='#ffffff',w=1.05),'pig','freeze','#bfeaff','#f4f9ff'),
'GoatIce':('Icicle Goat',lambda:beast('#5aa8e8','#7cc0f5','#cfeaff','#2a5f9a','#ffffff',snout='goat',ears='fold',horns='goat',hc='#bfeaff',hs=1.25,tail='ball',back='crystals',bc='#8fdcff'),'goat','freeze','#bfeaff','#7cc0f5'),
'RatGift':('Gift Rat',lambda:beast('#c2873f','#d9a05a','#ffe2b0','#6a4018','#e23b5a',girth=.92,snout='rat',ears='round',tail='long',foot='paw',extra=gift),'rat','party','#ff8098','#e23b5a'),
'WolfAurora':('Aurora Wolf',lambda:beast('#24506a','#2f6a86','#a8f0e0','#12303f','#39ffb0',girth=.9,long=1.05,snout='wolf',ears='point',tail='fluff',foot='claw',fc=IV,glow='#39ffb0'),'wolf','float','#39ffb0','#2f6a86'),
'BoarAsh':('Ash Boar',lambda:beast('#5c5458','#726a6e','#928a8c','#2c2629','#ff5a1f',girth=1.08,snout='pig',ears='point',hc=IV,tail='tuft',back='spikes',bc='#2c2629',glow='#ff5a1f',w=1.05),'pig','burn','#ff8a4a','#5c5458'),
'HoundBone':('Bone Hound',lambda:beast('#5a3a3a','#704a48','#8a5e58','#2c1a1c','#ff3b2a',girth=.86,long=1.05,snout='skull',ears='point',tail='long',back='bones',foot='claw',fc=IV),'wolf','collapse','#fff0d0','#f3e6c4'),
'BullForge':('Forge Bull',lambda:beast('#8a2f22','#a83c2a','#c9604a','#3a1512','#ffd21a',girth=1.15,snout='bull',ears='fold',horns='bull',hc='#565e70',ht='#ffb03a',tail='tuft',back='plates',bc='#565e70',w=1.15,extra=armour),'bull','collapse','#ffd23a','#565e70'),
'DrakeFire':('Fire Drake',lambda:beast('#c2281e','#e0402a','#ffb84a','#5a0f12','#ffe12e',girth=.92,long=1.05,snout='lizard',ears=None,horns='goat',hc=IV,tail='spike',back='spikes',bc='#ffb01a',foot='claw',fc=IV,wings=('#8a1a18','#ff7a2a',.9,False)),'drake','burn','#ff8a2a','#e0402a'),
'SheepCloud':('Cloud Sheep',lambda:beast('#f0d8c8','#f8e6da','#fff4ec','#8a90b8','#5ab8ff',snout='goat',head=.86,ears='fold',tail='ball',back='wool',bc='#ffffff',girth=1.02,extra=hal),'goat','heaven','#ffffff','#ffffff'),
'TurtleGarden':('Garden Turtle',lambda:beast('#7ac46a','#92d880','#d8f5b8','#3a7a3a','#ff7fc0',girth=.95,head=.82,snout='lizard',ears=None,tail='ball',back='shell',bc='#4f9a4a',foot='paw',extra=garden),'turtle','party','#ff9fd0','#92d880'),
'BearBakery':('Bakery Bear',lambda:beast('#c47a30','#d99446','#ffe0b0','#6a3a12','#fff4c0',girth=1.18,snout='bear',ears='round',tail='ball',foot='claw',fc='#fff0d0',w=1.18,extra=croissant),'bear','splat','#ffd23a','#e08a2a'),
'RamHalo':('Halo Ram',lambda:beast('#fff4dc','#fffaf0','#ffffff','#c99a3a','#ffc21a',girth=1.05,snout='goat',ears='fold',horns='ram',hc='#ffc83a',hs=1.05,tail='ball',back='wool',bc='#fffdf4',extra=hal,wings=('#fff8e0','#ffe9a8',.8,True)),'goat','heaven','#ffe27a','#fff4dc'),
'BossBull':('King Magmato',lambda:beast('#3a2430','#50303a','#7a4640','#1c0f16','#ffe12e',girth=1.2,snout='bull',ears='fold',horns='bull',hc='#e8d8b8',ht='#ff7a1a',hs=1.45,tail='tuft',back='crystals',bc='#ff7a1a',glow='#ff6a14',w=1.25,boss=True),'bull','boss','#ff8a2a','#50303a'),
'BossCrab':('Emperor Pinzone',lambda:crab('#3a2090','#5a38c0','#8a6ae0','#170b3a','#ff4fe0',voidtop,'#c07aff',True),'crab','boss','#c07aff','#4a2f9a'),
'BossWolf':('Alpha Brinastro',lambda:beast('#dcecf8','#f2f9ff','#ffffff','#5a86b0','#39d8ff',girth=1.08,long=1.05,snout='wolf',ears='point',tail='fluff',back='crystals',bc='#6fd0ff',foot='claw',fc='#bfeaff',glow='#5fe0ff',w=1.15,boss=True),'wolf','boss','#bfeaff','#f2f9ff'),
'BossDrake':('Lord Cenerone',lambda:beast('#2c1a20','#42242a','#ff8a3a','#12090c','#ffe12e',girth=1.05,long=1.05,snout='lizard',ears=None,horns='goat',hc=IV,hs=1.4,tail='spike',back='spikes',bc='#ff5a14',foot='claw',fc=IV,glow='#ff5a14',wings=('#42242a','#ff4a14',1.1,False),w=1.15,boss=True),'drake','boss','#ff6a1a','#42242a'),
'BossRam':('Saint Cornadoro',lambda:beast('#fff0c8','#fffaf0','#ffffff','#b8842a','#ffd23a',girth=1.15,snout='goat',ears='fold',horns='ram',hc='#ffbe2a',hs=1.35,tail='ball',back='wool',bc='#fffdf4',extra=hal,wings=('#ffffff','#ffd96a',1.1,True),w=1.15,boss=True),'goat','boss','#ffe27a','#fff4dc')}
ZONES=[['PiggyBank','CrabPasta','RatArcade','BullLava'],['GoatMoon','TurtleMeteor','LizardDisco','CrabVoid'],['BoarSnow','GoatIce','RatGift','WolfAurora'],['BoarAsh','HoundBone','BullForge','DrakeFire'],['SheepCloud','TurtleGarden','BearBakery','RamHalo']]
BOSS=['BossBull','BossCrab','BossWolf','BossDrake','BossRam']
def spots():
    """two free round places in every zone for the boss: level ground, far from everything"""
    from scipy.spatial import cKDTree
    out=[]
    for w in range(1,6):
        W=json.load(open(f'../game/data/World{w}.json')); n0=lambda k:k.startswith(('Flower','Lily'))
        P=np.array([(p[1],p[3],3.5*max(p[5],p[7]) if len(p)>7 else 4) for p in W['props'] if not n0(W['kinds'][p[0]-1])]); B=np.array([(b[1],b[3]) for b in W['br']]); E=np.array([(e[1],e[3]) for e in W['eggs']]+[(e[2],e[4]) for e in W['eggs']])
        T=np.concatenate([np.array(f[3]).reshape(-1,3,2) for f in W['floors']]); Hh=np.concatenate([[f[1]]*(len(f[3])//6) for f in W['floors']]); Zz=np.concatenate([[f[0]]*(len(f[3])//6) for f in W['floors']])
        def at(x,y):
            a,b,c=T[:,0],T[:,1],T[:,2]; d=(b[:,1]-c[:,1])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,1]-c[:,1]); d=np.where(abs(d)<1e-9,1e-9,d); u=((b[:,1]-c[:,1])*(x-c[:,0])+(c[:,0]-b[:,0])*(y-c[:,1]))/d; v=((c[:,1]-a[:,1])*(x-c[:,0])+(a[:,0]-c[:,0])*(y-c[:,1]))/d; k=(u>=0)&(v>=0)&(u+v<=1)
            if not k.any(): return None
            i=np.where(k)[0][np.argmax(Hh[k])]; return Hh[i],Zz[i]
        L=[]
        for z in range(1,5):
            m=np.array([(b[1],b[3]) for b in W['br'] if b[5]==z]); lo,hi=m.min(0),m.max(0); c=[]
            for x in np.arange(lo[0],hi[0],14):
                for y in np.arange(lo[1],hi[1],14):
                    h=at(x,y)
                    if not h: continue
                    r=min((np.hypot(P[:,0]-x,P[:,1]-y)-P[:,2]).min(),np.hypot(B[:,0]-x,B[:,1]-y).min()-4)
                    if r<11 or np.hypot(*(m-(x,y)).T).min()>70: continue
                    if any((lambda g:g is None or abs(g[0]-h[0])>.6)(at(x+C(a)*q,y+S(a)*q)) for a in range(0,360,45) for q in(10,22)): continue
                    c.append((r,x,h[0],y))
            c.sort(reverse=True); got=[]
            for r,x,h,y in c:
                if all(np.hypot(x-g[0],y-g[2])>90 for g in got): got.append([round(float(x),1),round(float(h),2),round(float(y),1)])
                if len(got)==3: break
            print('world',w,'zone',z,len(c),'places',got); assert got; L.append(got)
        out.append(L)
    return out
if __name__=='__main__':
    a=[x for x in sys.argv[1:] if x!='data']; D={'zones':ZONES,'boss':BOSS,'kinds':{}}
    for n,(t,f,act,die,l,ch) in Z.items():
        q=f()
        if not sys.argv[1:] or n in a:
            L=[(k+'@'+i,T,c) for i,o in q.limbs.items() for k,T,c in pack.fromM({**o.L,'Outline':[]})]; s,t2=pack.save('Props/'+n,L); print(n,s,t2,flush=True)
        D['kinds'][n]={'title':t,'act':act,'die':die,'light':l,'chip':ch,'j':{k:[round(v[0],2),round(v[2],2),round(-v[1],2)] for k,v in q.J.items()}}
    D['kinds']['PiggyBank']={'title':'Angry Piggy','act':'pig','die':'burst','light':'#ffde5a','chip':'#ff82aa','j':{'Head':[0,5.6,2.6],'Tail':[0,5.4,-4.9],'FL':[2.1,4.2,2.1],'FR':[-2.1,4.2,2.1],'BL':[2.1,4.2,-3.3],'BR':[-2.1,4.2,-3.3]}}
    D['spots']=spots(); json.dump(D,open('../game/data/Foes.json','w'),separators=(',',':'))
