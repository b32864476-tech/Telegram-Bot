"""Anatomy of the generated pets: real skeleton proportions (ribcage, pelvis, shoulder-elbow-wrist, thigh-knee-hock), skull + muzzle + separate lower jaw. Every part knows its limb, so rig.py can animate it.
body(c) -> dict(H, hr, top, back, side, bo, eye, pv, kind)"""
import math,numpy as np
from kit import *
S=lambda a:math.sin(math.radians(a)); C=lambda a:math.cos(math.radians(a)); BK='#17181f'; WH='#ffffff'; RED='#7d1524'
HOOF=('horse','deer','llama','cow','pig','sheep','goat')
#            sh   W    len  neck(y,z)   leg  head r           muzzle(len,w,h) 
Q=dict(dog=(1.75,.82,1.0,(.75,-.55),.3,(.66,.62,.62),(.5,.34,.27)),wolf=(1.95,.85,1.1,(.75,-.6),.3,(.66,.6,.62),(.66,.3,.25)),fox=(1.75,.72,1.0,(.7,-.55),.25,(.66,.56,.58),(.62,.22,.2)),cat=(1.65,.72,1.0,(.75,-.5),.25,(.68,.6,.58),(.2,.34,.22)),
 tiger=(1.9,.95,1.15,(.7,-.6),.36,(.78,.68,.64),(.34,.42,.3)),lion=(1.95,.95,1.15,(.75,-.6),.36,(.76,.7,.64),(.38,.4,.3)),mouse=(1.2,.8,.85,(.6,-.5),.21,(.64,.58,.6),(.45,.24,.2)),hedgehog=(1.15,.9,.9,(.35,-.65),.22,(.58,.52,.55),(.5,.2,.18)),
 horse=(2.5,.82,1.15,(1.25,-.75),.27,(.5,.58,.58),(.75,.3,.32)),deer=(2.4,.7,1.05,(1.2,-.65),.2,(.5,.54,.54),(.6,.24,.24)),llama=(2.3,.78,1.0,(1.7,-.4),.24,(.5,.54,.52),(.42,.28,.26)),cow=(2.1,1.08,1.25,(.6,-.75),.34,(.66,.64,.62),(.52,.46,.38)),
 pig=(1.45,1.02,1.1,(.4,-.75),.32,(.76,.7,.62),(.34,.34,.3)),sheep=(1.75,.95,1.0,(.6,-.65),.26,(.56,.6,.56),(.42,.3,.28)),goat=(1.95,.76,1.0,(.85,-.6),.24,(.52,.58,.54),(.5,.26,.26)),elephant=(2.25,1.22,1.2,(.7,-.75),.48,(.95,.9,.75),(0,0,0)),
 rhino=(2.0,1.2,1.3,(.35,-.9),.44,(.74,.68,.7),(.62,.46,.42)),lizard=(1.0,.72,1.25,(.25,-.7),.24,(.66,.48,.62),(.5,.4,.2)),croc=(1.05,.95,1.35,(.15,-.85),.3,(.68,.44,.6),(1.05,.42,.18)),turtle=(1.05,1.15,1.2,(.35,-1.05),.32,(.6,.54,.56),(.2,.38,.24)),dragon=(1.75,.92,1.15,(1.15,-.65),.34,(.68,.6,.62),(.6,.38,.27)))
def skull(c,H,hr,mz,bel,limb='H',nose=True,jaw=True):
    """cranium, brow, cheeks, tapered muzzle, open lower jaw with a dark mouth between"""
    x,y,z=H; l,w,h=mz; hd=c.new(limb); hd.add(E(H,hr),c.a).two(E((hr[0]*.55,y-hr[1]*.3,z-hr[2]*.38),(hr[0]*.5,hr[1]*.5,hr[2]*.55)),c.a,.14).two(E((hr[0]*.48,y+hr[1]*.42,z-hr[2]*.72),(hr[0]*.42,.12,.17),(0,0,-14)),c.a,.14)
    z0=z-hr[2]*.6; z1=z-hr[2]-l; ym=y-hr[1]*.22
    hd.add(TB([(0,ym+.03,z0),(0,ym-.02,z1+w*.6)],[w*1.12,w*.84]),bel,.12)
    if h<w*.8: hd.g[-1]=(1,(lambda f,k=h/w:lambda p:f(A(0,ym,0)+(p-A(0,ym,0))*A(1,1/k,1))*k)(TB([(0,ym,z0),(0,ym,z1+w*.6)],[w*1.12,w*.84])),bel,.12)
    if nose: hd.add(E((0,ym+h*.62,z1+w*.02+.02),(w*.42,h*.34,.12)),BK,.02)
    if jaw:
        j=c.new('J'); jy=ym-h*1.02; j.add(TB([(0,jy-.02,z0+.1),(0,jy-.1,z1+w*.75)],[w*.78,w*.56]),bel,0); j.g[-1]=(1,(lambda f,k=.5:lambda p:f(A(0,jy,0)+(p-A(0,jy,0))*A(1,1/k,1))*k)(TB([(0,jy,z0+.1),(0,jy-.08,z1+w*.75)],[w*.86,w*.62])),c.tint(bel,.86),0); c.pv['J']=(0,jy+.05,z0+.15)
        t=c.new('J'); t.add(E((0,jy+h*.3,(z0+z1)/2+.05),(w*.4,.05,max(.12,(z0-z1)*.32))),'#d8506a',0)
    return hd,z1,ym
def leg(c,l,pts,r,col,foot,fc,sw=0):
    """upper limb, lower limb, foot: two bones with muscle bulges"""
    a,b,d,e=pts; u=c.new(l); u.two(TB([a,b],[r*1.22,r*.86]),col,0).two(E(((a[0]+b[0])/2,(a[1]*.62+b[1]*.38),(a[2]+b[2])/2+(.1 if l[0]=='B' else .02)),(max(r*1.12,abs(a[0]-b[0])*.4),max(abs(a[1]-b[1])*.52,r*1.12),r*1.45)),col,.12)
    k=c.new(l+'2'); k.two(TB([b,d,e],[r*.86,r*.62,r*.6]),col,.05).two(E(((b[0]*.7+d[0]*.3),b[1]*.7+d[1]*.3,b[2]*.7+d[2]*.3+.05),(r*.82,abs(b[1]-d[1])*.42+.08,r*.95)),col,.1)
    x,y,z=e
    if foot=='hoof': k.two(CY((x,.17,z-.03),r*.98,.17,.05,None,r*.72),BK,0)
    elif foot=='pad': k.two(CY((x,.2,z),r*1.12,.2,.08,None,r*.98),col,.08); c.R and [c.R.two((x+q*r*.6,.13,z-r*.92),(q*.3,.1,-1),.2,.13,c.horn,4) for q in(-1,0,1)]
    else:
        k.two(U(*[E((x+q*r*.62,.17,z-r*.75-(.08 if q==0 else 0)),(r*.44,.17,r*.72)) for q in(-1,0,1)]),fc,.05).two(E((x,.2,z-.02),(r*.92,.2,r*.8)),fc,.08)
        if foot=='claw': [c.R.two((x+q*r*.64,.13,z-r*1.3-(.08 if q==0 else 0)),(q*.18,-.12,-1),.26,.085,c.horn,4) for q in(-1,0,1)]
    c.pv[l]=a; c.pv[l+'2']=b
def ears(c,an,H,hr):
    x,y,z=H; e=c.new('H'); a,dk,pk=c.a,c.dk,'#e08a8a' if c.lum(c.a)>.35 else '#8a4a5a'
    def pt(cx,cy,l,w,lean,t=.09): f=lambda s,d:TB([(cx,cy,z+.08-d),(cx+lean*l*.55,cy+l*.55,z+.1-d),(cx+lean*l,cy+l,z+.16-d)],[w*s,w*.7*s,w*.12*s]); return f
    if an in('cat','fox','wolf','tiger'):
        f=pt(hr[0]*.62,y+hr[1]*.55,.62 if an!='fox' else .85,.27,.28); fl=lambda g,q:lambda p:g((p-A(0,0,q))*A(1,1,1.9)+A(0,0,q))/1.9; e.two(fl(f(1,0),z+.1),dk,.05).two(fl(f(.62,.12),z-.02),pk,.02)
    elif an=='lion' or an=='bear': e.two(E((hr[0]*.78,y+hr[1]*.78,z+.1),(.27,.27,.15)),dk,.06).two(E((hr[0]*.78,y+hr[1]*.78,z-.02),(.16,.16,.1)),pk,.02)
    elif an=='mouse': e.two(E((hr[0]*.95,y+hr[1]*1.0,z+.12),(.5,.5,.1),(0,-18,0)),dk,.05).two(E((hr[0]*.95,y+hr[1]*1.0,z+.03),(.35,.35,.08),(0,-18,0)),pk,.02)
    elif an=='dog': e.two(TB([(hr[0]*.72,y+hr[1]*.72,z+.05),(hr[0]*1.22,y+hr[1]*.5,z-.0),(hr[0]*1.32,y-hr[1]*.35,z-.05)],[.17,.24,.17]),dk,.08)
    elif an=='pig': f=pt(hr[0]*.62,y+hr[1]*.6,.55,.26,.45); e.two(f(1,0),dk,.05)
    elif an=='hedgehog': e.two(E((hr[0]*.8,y+hr[1]*.6,z+.05),(.2,.22,.1)),dk,.05)
    elif an in('horse','llama','deer','goat','sheep','cow'):
        up=an in('horse','llama'); q=[(hr[0]*.55,y+hr[1]*.72,z+.12),(hr[0]*.75,y+hr[1]*1.35,z+.05),(hr[0]*.7,y+hr[1]*1.85,z+.0)] if up else [(hr[0]*.78,y+hr[1]*.42,z+.1),(hr[0]*1.5,y+hr[1]*.55,z+.1),(hr[0]*2.05,y+hr[1]*.4,z+.05)]; e.two(TB(q,[.12,.2,.05]),dk,.06)
    elif an=='rhino': e.two(TB([(hr[0]*.6,y+hr[1]*.75,z+.25),(hr[0]*.8,y+hr[1]*1.25,z+.25),(hr[0]*.82,y+hr[1]*1.5,z+.2)],[.13,.19,.06]),dk,.06)
    elif an=='elephant':
        w=c.new('A*'); w.two(E((hr[0]+.62,y+.02,z+.35),(.78,.95,.1),(0,-22,0)),dk,0).two(E((hr[0]+.55,y-.35,z+.33),(.5,.68,.09),(0,-22,0)),dk,.2).two(E((hr[0]+.6,y,z+.27),(.52,.68,.08),(0,-22,0)),pk,.02); c.pv['A*']=(hr[0]*.85,y+.2,z+.2)
    if not e.g: c.P.remove(e)
def quad(c,an):
    sh,W,ln,(ny,nz),r,hr,mz=Q[an]; a,dk,bel,R=c.a,c.dk,c.bel,c.R; flat=an in('lizard','croc','turtle'); zf=-.62*ln; zb=1.0*ln; bh=.62*W+.25 if not flat else .5; big=an in('cow','pig','rhino','elephant','sheep','hedgehog')
    bo=c.new('B'); bo.add(E((0,sh,zf+.15),(W,bh*1.12,.82*ln)),a).add(E((0,sh+(.0 if big else .1),.3*ln),(W*(.98 if big else .8),bh*(1.02 if big else .84),.85*ln)),a,.3).add(E((0,sh+.05,zb-.1),(W*.94,bh*1.02,.68*ln)),a,.28)
    bo.two(E((W*.72,sh+.05,zf),(.3*W+.1,bh*.85,.45)),a,.16).two(E((W*.72,sh+.0,zb),(.3*W+.12,bh*.85,.55)),a,.16)   # shoulder blade and thigh muscle
    bo.add(E((0,sh-bh*.42,.15),(W*.7,bh*.72,1.05*ln)),bel,.06)
    H=(0,sh+bh*.35+ny,zf-.55+nz*.55); hx,hy,hz=H; nr=.42 if an in('horse','llama','deer','goat') else .3 if flat else .5
    n0=(0,sh+bh*.3,zf-.2); bo.add(TB([n0,(0,(n0[1]+hy)/2,(n0[2]+hz)/2+.02),(0,hy-.12,hz+.12)],[nr*1.35 if not flat else .42,nr*1.02,nr*.8]),a,.25)
    c.pv['H']=(0,hy-hr[1]*.35,hz+hr[2]*.45)
    mc=c.tint(bel,.85) if an in('cow','horse') else bel; hd,z1,ym=skull(c,H,hr,mz,mc,nose=an not in('elephant','pig','croc','lizard','turtle','dragon','rhino'),jaw=an!='elephant'); ears(c,an,H,hr)
    if an=='pig': hd.add(CY((0,ym+.05,z1+.02),.3,.1,.05,(90,0,0)),dk,.03).two(E((.11,ym+.07,z1-.1),(.05,.09,.05)),BK,.01)
    if an in('croc','lizard','dragon','rhino','horse','cow'): hd.two(E((mz[1]*.42,ym+mz[2]*.62,z1+mz[1]*.35),(.07,.05,.08)),BK,.01)
    if an in('dog','wolf','fox','tiger','lion','cat','dragon'): R.two((mz[1]*.55,ym-mz[2]*.55,z1+mz[1]*.55),(0,-1,-.05),.3,.075,WH,4)
    if an=='croc': [R.two((mz[1]*.78,ym-mz[2]*.35,z1+.3+.32*i),(.1,-1,0),.26,.075,WH,4) for i in range(4)]; hd.two(E((.3,hy+hr[1]*.75,hz-.1),(.22,.24,.26)),a,.1)
    if an in('mouse','fox','cat','tiger'): pass
    # legs
    foot='hoof' if an in HOOF else 'pad' if an in('elephant','rhino') else 'paw' if an in('mouse','hedgehog','dog','cat') else 'claw'; lc=a if an not in('fox',) else dk; fc=dk if an not in('elephant','rhino') else a
    if flat:
        for l,z0,d in(('F*',zf+.1,-1),('B*',zb-.1,1)): leg(c,l,[(W*.8,sh-.02,z0),(W+.55,sh+.02,z0+.12*d),(W+.62,.42,z0-.12),(W+.62,.24,z0-.2)],r,a,foot,fc)
    else:
        x=W*.78; kx=x+.02
        leg(c,'F*',[(x,sh-.12,zf+.02),(kx,sh*.56,zf+.2),(kx,.34,zf-.02),(kx,.24,zf-.05)],r,lc,foot,fc); leg(c,'B*',[(x,sh-.08,zb-.02),(kx,sh*.6,zb-.28),(kx,sh*.3,zb+.26),(kx,.24,zb+.02)],r*1.08,lc,foot,fc)
    # tail
    tz=zb+.62*ln; t=c.new('T'); t2=c.new('T2'); y=sh+.18; c.pv['T']=(0,y,tz-.2)
    def tail(P,rr,col,tip=None): t.add(TB(P[:2],rr[:2]),col,0); t2.add(TB(P[1:],rr[1:]),tip or col,.06); c.pv['T2']=P[1]
    if an in('fox','wolf'): tail([(0,y,tz-.15),(0,y+.1,tz+.35),(0,y+.35,tz+.8),(0,y+.85,tz+1.05)],[.16,.26,.36,.1],a); t2.add(E((0,y+.72,tz+1.02),(.2,.36,.2),(25,0,0)),bel if an=='fox' else dk,.08)
    elif an in('cat','tiger'): tail([(0,y,tz-.15),(0,y+.05,tz+.4),(0,y+.4,tz+.85),(0,y+1.05,tz+.8),(0,y+1.3,tz+.6)],[.15,.14,.13,.12,.1],a)
    elif an=='lion': tail([(0,y,tz-.15),(0,y-.05,tz+.4),(0,y-.05,tz+.85),(0,y+.35,tz+1.15)],[.13,.11,.1,.1],a); t2.add(E((0,y+.55,tz+1.2),(.2,.3,.2)),dk,.05)
    elif an=='dog': tail([(0,y,tz-.15),(0,y+.35,tz+.15),(0,y+.8,tz+.15)],[.17,.15,.07],a)
    elif an=='mouse': tail([(0,y-.2,tz-.2),(0,y-.25,tz+.4),(0,y+.1,tz+.9),(0,y+.7,tz+1.0)],[.1,.085,.07,.045],'#e0a0a0')
    elif an=='horse': tail([(0,y+.1,tz-.15),(0,y+.05,tz+.25),(0,y-.7,tz+.5),(0,y-1.3,tz+.4)],[.15,.2,.24,.08],c.b)
    elif an in('cow','elephant','rhino'): tail([(0,y+.1,tz-.1),(0,y-.3,tz+.15),(0,y-.95,tz+.18)],[.09,.07,.06],a); t2.add(E((0,y-1.1,tz+.18),(.12,.24,.12)),dk,.04)
    elif an=='pig': tail([(0,y,tz-.15),(.0,y+.05,tz+.12),(.13,y+.2,tz+.22),(0,y+.32,tz+.28),(-.1,y+.2,tz+.36)],[.07,.07,.065,.06,.04],dk)
    elif an in('croc','lizard','dragon','turtle'): k=.35 if an=='turtle' else 1; tail([(0,y-.05,tz-.3),(0,y-.15,tz+.5*k),(0,y-.38,tz+1.05*k),(0,y-.3,tz+1.6*k)],[.42*k+.05,.3*k+.03,.18*k+.03,.05],a)
    else: t.add(E((0,y+.1,tz),(.2,.24,.24)),bel,0); c.P.remove(t2)
    # special parts
    if an=='elephant':
        n=c.new('N'); n2=c.new('N2'); c.pv['N']=(0,hy-.1,hz-.6); c.pv['N2']=(0,hy-.95,hz-1.1); n.add(TB([(0,hy-.05,hz-.55),(0,hy-.45,hz-.98),(0,hy-.95,hz-1.1)],[.38,.32,.26]),a,0); n2.add(TB([(0,hy-.95,hz-1.1),(0,hy-1.45,hz-1.12),(0,hy-1.7,hz-1.4),(0,hy-1.62,hz-1.65)],[.26,.22,.18,.15]),a,0); R.two((.45,hy-.35,hz-.6),(.2,-.45,-1),.95,.14,c.horn,6)
    if an=='lion':
        [R.shard((S(t)*hr[0]*.92,hy-.05+C(t)*hr[1]*.95,hz+.28),(S(t),C(t)*1.05,.35),.72,.25,c.b if i%2 else dk,4) for i,t in enumerate(range(0,360,30)) if abs(t-180)>20]; [R.shard((S(t)*.5,hy-.55+C(t)*.25,hz+.55),(S(t),C(t)-.2,.4),.7,.26,dk,4) for t in(110,180,250)]
    if an=='sheep':
        w=c.new('B'); [w.add(E((S(t)*W*.72,sh+.1+C(t)*bh*.72,z),(.5,.46,.48)),'#f4efe2',.06) for t in(-100,-52,0,52,100) for z in(-.6,.1,.8,1.35)]; f=c.new('H'); [f.add(E((q*.28,hy+hr[1]*.8+(.12 if q==0 else 0),hz+.08),(.3,.26,.32)),'#f4efe2',.06) for q in(-1,0,1)]
    if an in('goat','cow','sheep'):
        h=c.new('H'); P={'goat':[(.24,hy+.42,hz+.02),(.38,hy+.95,hz+.15),(.5,hy+1.35,hz+.5),(.55,hy+1.5,hz+.9)],'cow':[(.4,hy+.42,hz+.1),(.85,hy+.6,hz+.08),(1.12,hy+.95,hz-.0),(1.12,hy+1.3,hz-.08)],'sheep':[(.42,hy+.45,hz+.2),(.85,hy+.6,hz+.35),(1.02,hy+.2,hz+.35),(.92,hy-.15,hz+.05),(.98,hy-.1,hz-.25)]}[an]; h.two(TB(P,[.17,.15,.11,.05] if len(P)==4 else [.17,.17,.15,.11,.05]),c.horn,0)
        if an=='goat': R.shard((0,ym-mz[2]*1.4,z1+.25),(0,-1,.15),.55,.16,bel,4)
        if an=='cow': bo.add(E((0,sh-bh*1.0,.75),(.38,.24,.36)),'#e8a0a0',.06)
    if an=='deer': h=c.new('H'); h.two(TB([(.2,hy+.42,hz+.05),(.5,hy+1.0,hz+.25),(.95,hy+1.5,hz+.1),(1.02,hy+2.0,hz-.1)],[.1,.09,.075,.03]),c.horn,0).two(TB([(.42,hy+.85,hz+.2),(.5,hy+1.25,hz-.25)],[.075,.03]),c.horn,.02).two(TB([(.8,hy+1.33,hz+.17),(1.35,hy+1.6,hz+.25)],[.07,.03]),c.horn,.02)
    if an=='rhino': R.shard((0,ym+mz[2]*.55,z1+.3),(0,1,-.4),1.15,.25,c.horn,6).shard((0,hy+.42,hz-.5),(0,1,-.15),.6,.19,c.horn,6)
    if an=='horse': [R.shard((0,hy+hr[1]*.85-.33*i,hz+.05+.19*i),(0,.75,.9),.62,.2,c.b if i%2 else dk,4) for i in range(5)]
    if an=='hedgehog': [R.two((S(t)*W*.86,sh+C(t)*bh*1.0,z),(S(t),C(t)*1.1,.45),.8,.17,dk if (i+j)%2 else c.horn,4) for i,t in enumerate((10,38,66,92)) for j,z in enumerate((-.45,.05,.55,1.05))]
    if an=='turtle': w=c.new('B'); w.add(E((0,sh+.32,.25),(1.32,.98,1.5)),c.b if c.lum(c.b)<.8 else dk).cut(RB((0,sh-.75,.25),(2,.75,2),.02)).add(TO((0,sh+.05,.25),1.18,.17),dk,.03); w.g[-1]=(1,(lambda f:lambda p:f((p-A(0,sh+.05,.25))*A(1,1,.87)+A(0,sh+.05,.25)))(TO((0,sh+.05,.25),1.27,.16)),dk,.03); [w.add(CY((x,sh+.32+.93*math.sqrt(max(0,1-(x/1.32)**2-((z-.25)/1.5)**2)),z),.3,.06,.03,(math.degrees((z-.25)*.42),0,math.degrees(-x*.55)),.24),c.tint(c.b,1.3) if c.lum(c.b)<.75 else c.b,0) for x,z in((0,.25),(0,-.55),(0,1.05),(.62,-.15),(-.62,-.15),(.62,.65),(-.62,.65))]
    if an in('croc','lizard'): [R.shard((0,sh+bh*.95-.02*i,zf+.1+.36*i),(0,1,.35),.5-.03*i,.17,c.b if i%2 else dk,4) for i in range(6)]
    if an=='tiger': c.stripes=[(W*.92,sh+.3,z) for z in(-.45,.15,.75)]
    if an=='dragon': wing(c,W*.7,sh+bh*.7,-.15,1.0); [R.shard((0,sh+bh*1.0,zf+.35+.4*i),(0,1,.35),.6-.06*i,.18,c.b,4) for i in range(4)]; h=c.new('H'); h.two(TB([(.3,hy+.45,hz+.1),(.5,hy+.85,hz+.5),(.6,hy+1.0,hz+1.0)],[.15,.12,.04]),c.horn,0)
    top=(0,sh+bh*1.0,.35); 
    if an=='turtle': top=(0,sh+1.28,.25)
    if an in('horse','llama','deer'): top=(0,sh+bh*1.02,.5)
    return dict(H=H,hr=hr,top=top,ht=(0,hy+hr[1]*.92,hz+.05),back=[],side=(W*.98,sh+.05,.15),bo=bo,kind='walk')
def wing(c,x,y,z,k=1.0):
    """bat / dragon wing: shoulder bone, elbow, fingers, membrane"""
    w=c.new('W*'); e=(x+.95*k,y+.85*k,z+.35); w.two(TB([(x,y,z),e],[.17,.13]),c.dk,0); w.two(tri((x,y,z),e,(x+.8*k,y-.45*k,z+.5),.05),c.lt if c.lum(c.a)<.6 else c.b,.04)
    v=c.new('W*2'); T=[(x+2.25*k,y+1.0*k,z+.75),(x+2.35*k,y+.15*k,z+.85),(x+1.65*k,y-.55*k,z+.75)]; [v.two(TB([e,t],[.12,.045]),c.dk,0) for t in T]; [v.two(tri(e,*q,.045),c.lt if c.lum(c.a)<.6 else c.b,.03) for q in((T[0],T[1]),(T[1],T[2]),(T[2],(x+.8*k,y-.45*k,z+.5)))]; c.pv['W*']=(x,y,z); c.pv['W*2']=e; c.N.two(e,(0,1,-.1),.45,.11,c.g,5)
def tri(a,b,d,t):
    a,b,d=[A(*q) for q in(a,b,d)]; n=np.cross(b-a,d-a); n=n/np.linalg.norm(n); m=(a+b+d)/3; ed=[]
    for p,q in((a,b),(b,d),(d,a)): u=np.cross(q-p,n); u/=np.linalg.norm(u); u=u if (m-p)@u<0 else -u; ed.append((p,u))
    return lambda p: np.maximum.reduce([np.abs((p-a)@n)-t]+[(p-o)@u for o,u in ed])
def biped(c,an):
    a,dk,bel,R=c.a,c.dk,c.bel,c.R; X=dict(bear=(1.12,1.95,.42),gorilla=(1.2,2.0,.46),rabbit=(.82,1.75,.27),frog=(1.0,1.45,.28),penguin=(1.02,1.75,.3),mole=(1.0,1.6,.33))[an]; W,y,r=X
    bo=c.new('B'); bo.add(E((0,y-.42,.18),(W*.92,.68,.78)),a).add(E((0,y+.42,.12),(W*.98,.72,.72)),a,.35).add(E((0,y-.28,-.28),(W*.68,.78,.42)),bel,.08).two(E((W*.42,y+.5,-.36),(W*.42,.36,.26)),a if an in('gorilla','bear') else bel,.1)
    hy=y+1.35+(.12 if an=='gorilla' else 0); hz=-.2; bo.add(CP((0,y+.7,.05),(0,hy-.1,hz+.1),.52,.42),a,.25); hr=dict(bear=(.82,.72,.7),gorilla=(.76,.74,.72),rabbit=(.72,.68,.64),frog=(.98,.6,.78),penguin=(.74,.72,.7),mole=(.7,.64,.66))[an]; H=(0,hy,hz); c.pv['H']=(0,hy-hr[1]*.6,hz+.12)
    mz=dict(bear=(.32,.36,.28),gorilla=(.16,.46,.34),rabbit=(.14,.32,.24),frog=(.12,.78,.24),penguin=(0,0,0),mole=(.55,.24,.2))[an]
    if an=='penguin':
        hd=c.new('H'); hd.add(E(H,hr),a).two(E((.34,hy-.05,hz-.4),(.36,.42,.36)),bel,.05); hd.add(CP((0,hy-.12,hz-.62),(0,hy-.2,hz-1.15),.2,.07),'#f08a1c',.02); j=c.new('J'); j.add(CP((0,hy-.26,hz-.55),(0,hy-.33,hz-.98),.13,.05),'#c9640c',0); c.pv['J']=(0,hy-.22,hz-.5); z1=hz-1.2; ym=hy
    else: hd,z1,ym=skull(c,H,hr,mz,bel,nose=an not in('frog','gorilla'))
    if an=='gorilla': hd.add(E((0,hy+.55,hz+.2),(.4,.42,.5)),a,.2).add(E((0,hy+.16,hz-.62),(.62,.15,.2)),a,.08).two(E((.13,ym+.3,z1+.12),(.09,.07,.08)),BK,.02).two(E((.8,hy+.02,hz+.1),(.14,.22,.16)),dk,.05)
    if an=='bear': ears(c,'bear',H,hr)
    if an=='mole': hd.add(E((0,ym+.1,z1),(.2,.18,.16)),'#e08a9a',.03)
    if an=='rabbit':
        e=c.new('A*2x' if 0 else 'H'); e.two(TB([(.28,hy+.5,hz+.1),(.42,hy+1.15,hz+.2),(.5,hy+1.75,hz+.1)],[.16,.25,.09]),a,.06).two(TB([(.31,hy+.75,hz-.03),(.42,hy+1.15,hz+.05),(.47,hy+1.5,hz+.0)],[.08,.15,.05]),'#e8a0a0',.02); R.two((.09,ym-.16,z1+.12),(0,-1,-.05),.32,.1,WH,4)
    if an=='frog': hd.two(E((.52,hy+.5,hz-.28),(.36,.36,.36)),a,.08); c.froge=(.52,hy+.52,hz-.3)
    # arms: shoulder, elbow, wrist, hand with fingers
    s0=(W*.92,y+.62,.05); el=(W+.32,y-.12,.12) if an!='gorilla' else (W+.5,y-.2,.05); wr=(W+.2,y-.72,-.42) if an!='gorilla' else (W+.38,y-1.15,-.35); u=c.new('A*'); f=c.new('A*2'); c.pv['A*']=s0; c.pv['A*2']=el
    if an=='penguin': u.two(TB([s0,(W+.25,y+.1,.1)],[.24,.24]),a,0); f.two(TB([(W+.25,y+.1,.1),(W+.42,y-.65,.05)],[.24,.12]),a,0); c.pv['A*2']=(W+.25,y+.1,.1)
    else:
        u.two(TB([s0,el],[r*1.12,r*.82]),a,0).two(E((W*.96,y+.55,.05),(r*1.2,r*1.15,r*1.2)),a,.1).two(E(((s0[0]+el[0])/2,(s0[1]+el[1])/2,-.06),(r*.95,r*1.15,r*1.0)),a,.1); f.two(TB([el,wr],[r*.84,r*.62]),a,0).two(E((el[0]*.7+wr[0]*.3,el[1]*.7+wr[1]*.3,el[2]*.7+wr[2]*.3),(r*.92,r*1.1,r*.92)),a,.1)
        hx,hyy,hzz=wr; f.two(E((hx,hyy-.12,hzz-.12),(r*.85,r*.62,r*.8)),dk,.06).two(U(*[CP((hx+q*r*.55,hyy-.18,hzz-.3),(hx+q*r*.62,hyy-.34,hzz-.3-r*.75),r*.3,r*.24) for q in(-1,0,1)]),dk,.05).two(CP((hx-r*.7,hyy-.05,hzz-.15),(hx-r*1.15,hyy-.12,hzz-.42),r*.27,r*.2),dk,.05)
        if an in('bear','mole'): [R.two((hx+q*r*.62,hyy-.38,hzz-.36-r*.8),(q*.1,-.5,-1),.32 if an=='bear' else .5,.08,c.horn,4) for q in(-1,0,1)]
    # legs
    hp=(W*.55,y-.72,.12); 
    if an=='frog': kn=(W+.35,.85,-.35); an_=(W*.85,.26,.3)
    elif an=='rabbit': kn=(W*.78,.72,-.32); an_=(W*.72,.26,.3)
    else: kn=(W*.62,.68,-.1); an_=(W*.6,.26,.12)
    lr=r*1.05 if an!='penguin' else .24; u=c.new('G*'); u.two(TB([hp,kn],[lr*1.35,lr*.95]),a,0).two(E(((hp[0]+kn[0])/2+.03,(hp[1]+kn[1])/2+.05,(hp[2]+kn[2])/2),(lr*1.28,lr*1.35,lr*1.4)),a,.12); f=c.new('G*2'); f.two(TB([kn,an_],[lr*.92,lr*.66]),a if an!='penguin' else '#f08a1c',0); fx,fy,fz=an_; L_=dict(rabbit=.62,frog=.6,penguin=.42).get(an,.45); fc='#f08a1c' if an=='penguin' else dk
    f.two(E((fx,.17,fz-L_*.45),(lr*.85+.05,.17,L_*.85)),fc,.08).two(U(*[E((fx+q*lr*.72,.14,fz-L_*1.15+abs(q)*.07),(lr*.36,.14,.2)) for q in(-1,0,1)]),fc,.05); c.pv['G*']=hp; c.pv['G*2']=kn
    if an in('bear','gorilla','mole'): [R.two((fx+q*lr*.74,.12,fz-L_*1.15-.15+abs(q)*.07),(q*.12,-.1,-1),.22,.075,c.horn,4) for q in(-1,0,1)]
    if an in('rabbit','bear','penguin','mole'): t=c.new('T'); t.add(E((0,y-.75,.95),(.27,.27,.27) if an!='penguin' else (.35,.16,.34)),bel if an=='rabbit' else a,0); c.pv['T']=(0,y-.75,.8)
    return dict(H=H,hr=hr,top=(0,hy+hr[1]*.9+(.3 if an=='gorilla' else 0),hz+.08),ht=(0,hy+hr[1]*.9+(.3 if an=='gorilla' else 0),hz+.08),onhead=True,back=[(0,y+.85,.85),(0,y+.3,.95)],side=(W*.96,y+.35,-.0),bo=bo,kind='hop2' if an in('rabbit','frog') else 'waddle' if an=='penguin' else 'walk2',eye=getattr(c,'froge',None))
def bird(c,an):
    a,dk,bel,R=c.a,c.dk,c.bel,c.R; GO='#e09a1c'; tall=an=='flamingo'; y=2.0 if not tall else 2.75; W=dict(owl=.98,chicken=.92,eagle=.95,flamingo=.72,peacock=.85)[an]
    bo=c.new('B'); bo.add(E((0,y,.28),(W,.88,1.02),(-20,0,0)),a).add(E((0,y+.12,-.35),(W*.86,.78,.6)),bel,.14).add(E((0,y-.05,1.05),(W*.55,.42,.6),(-12,0,0)),a,.25)
    hy=y+1.25+(.95 if tall else .15 if an in('peacock','eagle') else 0); hz=-.55 if not tall else -.85; hr=dict(owl=(.82,.72,.7),chicken=(.56,.56,.56),eagle=(.6,.56,.62),flamingo=(.46,.44,.5),peacock=(.48,.48,.5))[an]; H=(0,hy,hz); c.pv['H']=(0,hy-hr[1]*.7,hz+.15)
    if tall: bo.add(TB([(0,y+.45,-.45),(0,y+.85,-1.0),(0,y+1.45,-.75),(0,hy-.1,hz+.1)],[.3,.22,.19,.2]),a,.18)
    else: bo.add(CP((0,y+.4,-.2),(0,hy-.1,hz+.1),W*.62,hr[0]*.72),a,.22)
    hd=c.new('H'); hd.add(E(H,hr),a if an!='eagle' else '#f6f1e4').two(E((hr[0]*.5,hy+hr[1]*.4,hz-hr[2]*.6),(hr[0]*.4,.1,.2),(0,0,-14)),a if an!='eagle' else '#f6f1e4',.08)
    if an=='owl': hd.two(E((.34,hy+.05,hz-.42),(.4,.44,.32)),bel,.04); R.two((.45,hy+.5,hz+.05),(.5,1,.1),.7,.2,dk,4)
    bz=hz-hr[2]*.78; bl=.55 if an!='flamingo' else .5; hook=an in('owl','eagle','flamingo'); hd.add(TB([(0,hy-.06,bz+.12),(0,hy-.1,bz-bl*.55),(0,hy-(.36 if hook else .16),bz-bl*(.8 if hook else 1.1))],[.21,.15,.04]),GO if an!='flamingo' else '#f0e0d0',.02); j=c.new('J'); j.add(TB([(0,hy-.23,bz+.12),(0,hy-.3,bz-bl*.5)],[.13,.045]),c.tint(GO,.75),0); c.pv['J']=(0,hy-.2,bz+.1)
    # wings: arm + hand with feathers
    s0=(W*.86,y+.45,-.15); el=(W+.22,y+.05,.5); w=c.new('W*'); w.two(E((W*.98,y+.12,.2),(.24,.62,.72),(-22,0,-6)),dk,0).two(E((W*.96,y+.42,-.05),(.24,.34,.4)),a,.1); c.pv['W*']=s0; v=c.new('W*2'); c.pv['W*2']=el; v.two(E((W+.06,y-.12,.95),(.18,.42,.72),(-30,0,-4)),dk,0); [v.two(TB([(W+.1,y+.02-.17*i,.95),(W+.14,y-.22-.2*i,1.62-.12*i)],[.15,.05]),c.lt if i%2 else c.b,.02) for i in range(4)]
    # legs: feathered thigh, thin shank, three toes and a back toe
    t=c.new('G*'); hp=(W*.48,y-.55,.25); kn=(W*.5,y-1.02 if not tall else 1.15,.38 if not tall else .3); t.two(TB([hp,kn],[.34,.2] if not tall else [.22,.1]),a,0); f=c.new('G*2'); q=(W*.5,.14,.12); f.two(CP(kn,q,.11,.095),GO if not tall else c.b,0); [f.two(CP(q,(W*.5+S(t_)*.42,.09,.12-C(t_)*.52),.11,.075),GO if not tall else c.b,.04) for t_ in(-32,0,32,180)]; [R.two((W*.5+S(t_)*.44,.09,.12-C(t_)*.54),(S(t_),-.15,-C(t_)),.2,.07,BK,4) for t_ in(-32,0,32)]; c.pv['G*']=hp; c.pv['G*2']=kn
    # tail feathers
    T=c.new('T'); T.add(E((0,y-.1,1.35),(.34,.2,.35)),dk,0); c.pv['T']=(0,y-.05,1.1); n=9 if an=='peacock' else 5
    for i,g in enumerate(np.linspace(-72 if n==9 else -34,72 if n==9 else 34,n)):
        if an=='peacock': d=(S(g),.35+C(g),.4); R.shard((S(g)*.2,y+.05+C(g)*.12,1.35),d,2.0,.27,(c.lt,c.b,dk)[i%3],4); m=np.array(d)/np.linalg.norm(d)*1.42; c.N.shard((S(g)*.2+m[0],y+.05+C(g)*.12+m[1],1.35+m[2]-.12),(m[0],m[1],m[2]-.2),.34,.15,c.g,5)
        else: R.shard((S(g)*.16,y-.05,1.5),(S(g),.35 if an!='chicken' else 1.2,1),.95,.18,(c.lt,c.b,dk)[i%3],4)
    if an=='chicken': [R.shard((0,hy+hr[1]*.8,hz-.3+.24*i),(0,1,.1+.25*i),.42,.16,'#d6202c',4) for i in range(3)]; hd.two(E((.09,hy-.5,bz+.05),(.1,.22,.09)),'#d6202c',.03)
    if an in('eagle','flamingo','peacock'): [R.shard((0,hy+hr[1]*.8,hz-.1+.17*i),(0,.9,.5+.3*i),.5,.11,c.lt,4) for i in range(3)]
    return dict(H=H,hr=hr,top=(0,hy+hr[1]*.88,hz+.1),ht=(0,hy+hr[1]*.88,hz+.1),onhead=True,back=[],side=(W*.8,y-.1,-.5),bo=bo,kind='walk2' if an in('chicken','flamingo','peacock') else 'fly')
def fish(c,an):
    a,dk,bel,R=c.a,c.dk,c.bel,c.R; whale=an=='whale'; W=1.12 if whale else .82; y=2.1; bo=c.new('B'); bo.add(E((0,y,-.55),(W,W*.95,1.45)),a).add(TB([(0,y,-.2),(0,y+.02,.75)],[W*.82,W*.62]),a,.3).add(E((0,y-.3,-.55),(W*.82,W*.72,1.3)),bel,.06)
    H=(0,y,-1.25); hr=(W*.8,W*.72,.75); 
    if an=='seal': bo.add(E((0,y+.55,-1.45),(.62,.58,.62)),a,.35); H=(0,y+.6,-1.45); hr=(.62,.56,.6)
    t=c.new('T'); t2=c.new('T2'); c.pv['T']=(0,y,.75); c.pv['T2']=(0,y+.08,1.75); t.add(TB([(0,y,.7),(0,y+.08,1.75)],[W*.64,.24]),a,0)
    if an=='shark': t2.add(TB([(0,y+.08,1.7),(0,y+.6,2.15),(0,y+1.15,2.6)],[.22,.17,.05]),dk,0).add(TB([(0,y+.05,1.75),(0,y-.35,2.1),(0,y-.65,2.35)],[.2,.13,.05]),dk,.1); f=c.new('B'); f.add(tri((0,y+.55,-.75),(0,y+1.75,.05),(0,y+.55,.35),.1),dk,.03)
    else: t2.two(TB([(0,y+.08,1.7),(.5,y+.12,2.1),(1.05,y+.2,2.35)],[.22,.18,.06]),dk,0).two(TB([(0,y+.08,1.8),(.5,y+.1,2.3)],[.16,.08]),dk,.12)
    p=c.new('A*'); s=(W*.85,y-.35,-.75); p.two(TB([s,(W+.55,y-.75,-.4),(W+1.05,y-1.05,.05)],[.24,.19,.06]),dk,.08); c.pv['A*']=s
    jy=H[1]-hr[1]*(.62 if an!='seal' else .4); fz=-1.95 if an!='seal' else -2.0
    if an=='shark': bo.add(CP((0,y+.05,-1.6),(0,y+.12,-2.35),.6,.2),a,.25); j=c.new('J'); j.add(E((0,y-.52,-1.5),(.5,.17,.52)),bel,0).add(E((0,y-.42,-1.5),(.4,.12,.42)),RED,.01); c.pv['J']=(0,y-.45,-1.05); [R.two((.1+.15*i,y-.3-.01*i,-1.93+.09*i),(0,-1,-.05),.24,.075,WH,4) for i in range(3)]; [bo.two(RB((W*.93,y-.05,-.75+.2*i),(.05,.26,.035),.02,(0,0,-8)),dk,0) for i in range(3)]
    elif whale: j=c.new('J'); j.add(E((0,y-.62,-1.25),(.85,.26,.85)),bel,0); c.pv['J']=(0,y-.55,-.6); c.R.shard((0,y+W*.85,-.9),(0,1,0),.12,.3,dk,8)
    else: bo.two(E((.2,H[1]-.18,-1.98),(.24,.2,.22)),bel,.05).add(E((0,H[1]-.02,-2.12),(.13,.1,.09)),BK,.02); j=c.new('J'); j.add(E((0,H[1]-.42,-1.85),(.24,.1,.26)),bel,0); c.pv['J']=(0,H[1]-.35,-1.6)
    return dict(H=H,hr=hr,top=(0,y+W*.9,-.25) if an!='shark' else (0,y+W*.88,-1.05),ht=(0,H[1]+hr[1]*.9,H[2]+.1),back=[],side=(W*.92,y+.1,.1),bo=bo,kind='swim',nohead=True)
def snake(c,an):
    a,dk,bel,R=c.a,c.dk,c.bel,c.R; bo=c.new('B'); n=22; P=[(C(t)*1.25*(1-.12*i/n),.38+.42*i/n*(i/n),.45+S(t)*1.1) for i,t in enumerate(np.linspace(-80,300,n))]; bo.add(TB(P,[.16+.22*min(1,i/6) for i in range(n)]),a); e=P[-1]
    k=c.new('B'); k.add(TB([e,(e[0]*.5,1.15,-.25),(0,1.7,.1),(0,2.35,.1)],[.38,.4,.4,.36]),a,0); H=(0,3.0,-.25); hr=(.68,.48,.72); hd=c.new('H'); hd.add(TB([(0,2.3,.1),(0,2.75,-.02)],[.36,.36]),a,0).add(E(H,hr),a,.2).add(E((0,2.86,-.85),(.46,.3,.4)),bel,.12).two(E((.36,3.22,-.6),(.26,.12,.26),(0,0,-14)),a,.08).two(E((.13,2.98,-1.22),(.05,.05,.05)),BK,.01); c.pv['H']=(0,2.3,.1); j=c.new('J'); j.add(E((0,2.56,-.72),(.4,.11,.46)),bel,0); c.pv['J']=(0,2.62,-.35); R.two((.17,2.66,-1.05),(0,-1,.05),.36,.08,WH,4); t=c.new('J'); t.add(TB([(0,2.66,-.9),(0,2.6,-1.35)],[.05,.04]),'#d8304a',0).two(TB([(0,2.6,-1.35),(.12,2.62,-1.58)],[.035,.02]),'#d8304a',0); T=c.new('T'); p0=P[0]; T.add(TB([p0,(p0[0]+.55,.42,p0[2]-.25),(p0[0]+.95,.75,p0[2]-.1)],[.18,.12,.05]),dk,0); c.pv['T']=p0
    [R.shard((0,1.75+.42*i,.42-.05*i),(0,.6,1),.42,.14,c.b,4) for i in range(3)]
    return dict(H=H,hr=hr,top=(0,3.42,-.2),ht=(0,3.42,-.2),onhead=True,back=[],side=(.38,2.0,.0),bo=k,kind='slither')
def many(c,an):
    a,dk,bel,R=c.a,c.dk,c.bel,c.R
    if an=='octopus':
        hd=c.new('B'); hd.add(E((0,3.0,.15),(1.12,1.2,1.1)),a).add(E((0,2.05,-.05),(.92,.62,.85)),a,.3).two(E((.55,2.5,-.72),(.36,.36,.3)),a,.1).two(E((.6,3.75,.1),(.26,.16,.26)),c.lt,.04).add(E((.0,4.0,.45),(.22,.14,.22)),c.lt,.04)
        for i in range(4):
            t=25+44*i; d=lambda r_,y_:(S(t)*r_,y_,-C(t)*r_); u=c.new(f'Q{i+1}*'); v=c.new(f'Q{i+1}*2'); u.two(TB([d(.55,1.75),d(1.05,1.15),d(1.45,.62)],[.4,.36,.29]),a if i%2 else dk,0); v.two(TB([d(1.45,.62),d(1.85,.26),d(2.3,.2),d(2.65,.42),d(2.7,.75)],[.29,.23,.17,.11,.05]),a if i%2 else dk,0); c.pv[f'Q{i+1}*']=d(.7,1.7); c.pv[f'Q{i+1}*2']=d(1.45,.62)
        return dict(H=(0,2.5,-.0),hr=(1.0,.75,.95),top=(0,4.1,.15),ht=(0,4.1,.15),back=[],side=(1.05,3.0,.2),bo=hd,kind='crawl',eye=(.55,2.55,-1.0),nohead=True)
    sp=an=='spider'
    if sp: bo=c.new('B'); bo.add(E((0,2.05,1.15),(.98,.88,1.12),(-12,0,0)),a).add(E((0,1.65,-.25),(.72,.5,.68)),dk,.1); hd=c.new('H'); H=(0,1.75,-.95); hr=(.6,.5,.48); hd.add(E(H,hr),dk).two(CP((.2,1.45,-1.3),(.22,1.15,-1.5),.15,.12),dk,.05); c.pv['H']=(0,1.7,-.55); R.two((.22,1.12,-1.5),(-.15,-1,-.1),.4,.09,c.horn,5); Z=(-.6,-.3,.0,.3); AN=(38,72,108,142)
    else: bo=c.new('B'); bo.add(E((0,1.45,.1),(1.45,.62,1.0)),a).add(E((0,1.25,-.05),(1.25,.45,.92)),bel,.05).two(E((1.05,1.62,.0),(.42,.36,.6)),a,.12); H=(0,1.55,-.35); hr=(1.0,.5,.65); [R.two((.35+.34*i,1.72-.05*i,-.85+.12*i),(.15*i,.7,-1),.32,.13,c.b,4) for i in range(3)]; AN=(78,104,130); hd=bo
    for i,t in enumerate(AN):
        r0=.6 if sp else 1.15; k=(1.25,2.55) if sp else (1.95,1.95); f=(2.45 if sp else 2.75); d=lambda r_,y_:(S(t)*r_,y_,-C(t)*r_+(-.2 if sp else .15)); u=c.new(f'Q{i+1}*'); v=c.new(f'Q{i+1}*2'); y0=1.6 if sp else 1.35; u.two(TB([d(r0,y0),d(*k)],[.2,.15]),a if sp else dk,0); v.two(TB([d(*k),d((k[0]+f)/2+.2,1.15),d(f,.06)],[.16,.12,.04]),dk if sp else a,0).two(E(d(*k),(.19,.19,.19)),c.b,.03); c.pv[f'Q{i+1}*']=d(r0,y0); c.pv[f'Q{i+1}*2']=d(*k)
    if not sp:
        u=c.new('A*'); v=c.new('A*2'); u.two(TB([(1.15,1.45,-.55),(1.75,1.75,-1.05)],[.24,.2]),dk,0); v.two(TB([(1.75,1.75,-1.05),(1.62,2.1,-1.45)],[.21,.24]),dk,0).two(E((1.55,2.5,-1.6),(.5,.56,.36)),a,.06).two(TB([(1.25,2.8,-1.65),(1.2,3.2,-1.75),(1.42,3.5,-1.8)],[.2,.16,.05]),a,.05); w=c.new('A*2'); w.two(TB([(1.85,2.75,-1.6),(2.0,3.15,-1.7),(1.72,3.45,-1.78)],[.2,.15,.05]),dk,0); c.pv['A*']=(1.15,1.45,-.55); c.pv['A*2']=(1.75,1.75,-1.05)
        e=c.new('B'); e.two(CP((.42,1.85,-.65),(.45,2.35,-.8),.12,.1),dk,0).two(E((.46,2.5,-.85),(.27,.27,.27)),a,.04)
    return dict(H=H,hr=hr,top=(0,2.85,1.15) if sp else (0,2.02,.3),ht=(0,2.02,.3),back=[],side=(.95,2.1,1.0) if sp else (1.4,1.6,.2),bo=bo,kind='crawl',eye=None if sp else (.46,2.52,-1.05),nohead=not sp)
def bug(c,an):
    a,dk,bel,R=c.a,c.dk,c.bel,c.R; IR='#22252f'; y=2.4
    if an=='bat':
        bo=c.new('B'); bo.add(E((0,y,.1),(.68,.88,.6)),a).add(E((0,y+.1,-.25),(.5,.62,.4)),bel,.1); H=(0,y+1.12,-.15); hr=(.68,.6,.58); c.pv['H']=(0,y+.7,0); hd,z1,ym=skull(c,H,hr,(.12,.26,.22),bel); e=c.new('H'); e.two(TB([(.42,y+1.45,-.05),(.68,y+2.0,.0),(.82,y+2.45,.1)],[.26,.28,.05]),dk,.06).two(TB([(.46,y+1.6,-.22),(.68,y+2.0,-.2),(.78,y+2.25,-.12)],[.14,.17,.04]),'#c87a8a',.02); R.two((.12,ym-.14,z1+.1),(0,-1,0),.3,.075,WH,4); wing(c,.52,y+.45,.15,1.0); l=c.new('G*'); l.two(TB([(.3,y-.7,.05),(.34,y-1.1,-.05)],[.16,.11]),dk,0); c.pv['G*']=(.3,y-.7,.05); [R.two((.34+q*.1,y-1.15,-.1),(q*.3,-.6,-1),.24,.06,c.horn,4) for q in(-1,0,1)]
        return dict(H=H,hr=hr,top=(0,y+1.68,-.1),ht=(0,y+1.68,-.1),onhead=True,back=[],side=(.62,y,-.1),bo=bo,kind='fly')
    bo=c.new('B'); bo.add(E((0,y,-.15),(.62,.6,.6)),IR); T=c.new('T'); c.pv['T']=(0,y,.35); T.add(E((0,y-.12,1.05),(.82,.76,1.05),(14,0,0)),a)
    for z in(.65,1.2,1.7): T.pt.append(((lambda z:lambda p:np.abs(p[:,2]-z)-.13)(z),IR,.02,0))
    R.shard((0,y-.42,2.0),(0,-.25,1),.6,.15,BK,5); H=(0,y+.35,-.95); hr=(.66,.6,.56); c.pv['H']=(0,y+.15,-.5); hd=c.new('H'); hd.add(E(H,hr),a).two(TB([(.22,y+.85,-1.05),(.36,y+1.3,-1.25),(.55,y+1.45,-1.6)],[.06,.055,.1]),IR,0).two(CP((.12,y+.0,-1.4),(.05,y-.15,-1.55),.09,.05),IR,.02)
    w=c.new('W*'); s=(.38,y+.5,.0); w.two(TB([s,(1.35,y+1.25,.35),(1.95,y+1.35,.6)],[.09,.3,.42]),'#d8f0ff',.05); w.g[-1]=(1,(lambda f:lambda p:f((p-A(1.2,y+1.05,.3))@rot((0,0,0))*A(1,1,1)+A(1.2,y+1.05,.3)))(E((1.35,y+1.15,.45),(1.1,.09,.5),(0,-14,32))),'#d8f0ff',0); w.two(E((1.0,y+.7,.75),(.72,.08,.36),(0,-30,18)),'#bfe4fb',0); c.pv['W*']=s
    for i,z in enumerate((-.4,-.1,.2)): l=c.new(f'Q{i+1}*'); l.two(TB([(.42,y-.35,z),(.85,y-.55,z-.05),(.8,y-1.05,z-.12)],[.1,.09,.06]),IR,0); c.pv[f'Q{i+1}*']=(.42,y-.35,z)
    return dict(H=H,hr=hr,top=(0,y+.92,-.85),ht=(0,y+.92,-.85),onhead=True,back=[],side=(.6,y+.1,-.1),bo=T,kind='fly')
def body(c,an):
    if an in Q: return quad(c,an)
    f=dict(owl=bird,chicken=bird,eagle=bird,flamingo=bird,peacock=bird,bear=biped,gorilla=biped,rabbit=biped,frog=biped,penguin=biped,mole=biped,shark=fish,whale=fish,seal=fish,snake=snake,octopus=many,crab=many,spider=many,bee=bug,bat=bug)[an]; return f(c,an)
