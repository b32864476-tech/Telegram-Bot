"""Second detail layer: armour plates, fur locks, claws, bolts, gauges, chains. add(name, ps, neon) -> (new sculptures, new crisp parts)"""
from brain import *
import brain
HEX=[(-.5,-.28),(0,-.55),(.5,-.28),(.5,.28),(0,.55),(-.5,.28)]
SH=[(0,-.62),(.42,-.15),(.5,.42),(0,.6),(-.5,.42),(-.42,-.15)]
sc=lambda p,a,b=None:[(x*a,y*(b or a)) for x,y in p]
class Kit:
    def __init__(s): L=brain.low(); s.L=L; s.ink=L.Slab('gloss'); s.pl=L.Slab('gloss'); s.gl=L.Slab('glow'); s.sp=L.Raw(); s.fur=L.Raw(); s.neo=L.Raw('glow')
    def plate(s,h,c,n,poly,col,mir=True,lift=.12,bolt=None,rim=.045):
        stick(s.ink,h,c,n,s.L.grow(poly,rim).tolist(),s.L.INK,max(.05,lift-.055),lift+.03,mir); stick(s.pl,h,c,n,poly,col,max(.1,lift),max(.07,lift),mir)
        if bolt: stick(s.pl,h,c,n,disc(.07,6),bolt,lift+.05,.08,mir)
        return s
    def lamp(s,h,c,n,poly,col,mir=True,lift=.1):
        stick(s.ink,h,c,n,s.L.grow(poly,.05).tolist(),s.L.INK,max(.05,lift-.045),max(.05,lift),mir); stick(s.gl,h,c,n,poly,col,max(.105,lift),max(.05,lift-.02),mir); return s
    def locks(s,pts,l,r,col,mir=True):
        """fur: flat pointed locks. pts=[(p,d)]"""
        for i,(p,d) in enumerate(pts): (s.fur.two if mir else s.fur.shard)(p,d,l*(1,.86,.94)[i%3],r,col,4,0,.55)
        return s
    def spikes(s,pts,l,r,col,mir=True):
        for p,d in pts: (s.sp.two if mir else s.sp.shard)(p,d,l,r,col,4)
        return s
    def out(s): return [x for x in (s.ink,s.pl,s.gl,s.sp,s.fur,s.neo) if x.T]
def ring(p,R,r,col,ro,mat='metal'): q=G(mat); q.two(TO(p,R,r,ro),col); return q
def add(name,ps,g):
    k=Kit(); L=k.L; ns=[]; ex=[]; n=name
    if n=='ScorpionoEspressono':
        b,t,h,l,a,q=ps[:6]; M='#aab4c2'
        k.plate(a,(1.75,1.95,-2.25),(.5,1,-.1),sc(HEX,.5),'#e06a24',bolt=M).plate(h,(0,1.95,-.95),(0,1,-.5),sc(SH,.62,.45),'#e06a24',False,bolt=M)
        for y,z,nz in ((2.75,2.25,.6),(3.4,2.45,1),(4.1,2.35,1)): k.plate(q,(0,y,z),(0,.15,nz),sc(HEX,.5,.4),'#e06a24',False)
        k.plate(b,(1.05,1.45,.95),(1,0,0),disc(.26,10),'#efe6d6',lift=.07); k.lamp(b,(1.05,1.1,-.35),(1,0,0),disc(.09,6),'#39ff88'); 
        k.spikes([((1.65,1.7,z+w*.35),(.3,1,.0)) for z,w in ((-.35,-.55),(.25,.05),(.85,.55),(1.25,1.15))],.45,.12,'#ffd9a0').spikes([((.35,y,z),(1,.2,.3)) for y,z in ((2.5,1.75),(3.2,2.0),(3.9,1.95))],.4,.12,'#5a200a')
        p=G('metal'); p.two(TB([(.75,2.1,1.3),(.9,2.7,1.2),(.95,2.75,.5),(.95,2.1,.3)],.085),M).add(CY((0,3.05,1.02),.0,.0),M,0) if 0 else p.two(TB([(.75,2.1,1.2),(.88,2.62,1.1),(.92,2.66,.5),(.9,2.1,.2)],.085),M); ns=[p]
        k.neo.two((1.05,.72,-.4),(.1,-1,-.1),.4,.1,g,5).two((1.05,.72,1.0),(.1,-1,.1),.32,.09,g,5)
    if n=='LupoMotorupo':
        c,sh,f,h,fe=ps[2],ps[3],ps[7],ps[8],ps[4]; W='#566289'; M='#c3ccda'
        co=G('metal'); co.add(TO((0,3.52,.05),.66,.1,(28,0,0)),'#b8860b'); ns=[co]
        k.spikes([((S(a)*.7,3.5-C(a)*.3,.05+C(a)*.62),(S(a),.05,C(a))) for a in (150,180,210,120,240,90,270)],.32,.1,M,False)
        k.locks([((x,y,-.1),(x*.5,-1,-.55)) for x,y in ((.15,3.2),(.4,3.15),(.0,2.95),(.28,2.85),(.12,2.6))],.55,.15,'#c9d3ea').locks([((.62,4.0-.22*i,-.35+.1*i),(1,-.55,.3)) for i in range(3)],.5,.15,W).locks([((.85,3.05-.2*i,.35-.22*i),(.9,-.5,.6)) for i in range(3)],.42,.13,W).locks([((.12*q,2.75+.22*i,2.12+.12*i),(.6*q,.7,.5)) for q in (1,) for i in range(2)],.45,.1,W)
        k.spikes([((.82+.1*q,2.9,-1.15),(q*.2,-.3,-1)) for q in (-1,0,1)],.24,.06,'#fff2d8').plate(sh,(0,1.62,-1.3),(0,.1,-1),sc(SH,.3,.34),'#ffb414',False)
        mi=G('metal'); mi.two(TB([(.75,2.9,-1.1),(.95,3.3,-1.05)],.05),'#8d97a8').two(E((.98,3.42,-1.05),(.2,.15,.06)),'#c3ccda',.02); ns.append(mi)
        k.plate(c,(.7,1.55,1.5),(1,.2,0),sc(HEX,.42,.36),'#ff5a1f',bolt=M).lamp(c,(0,1.55,2.4),(0,.1,1),rect(.2,.09),'#ff2a2a',False)
    if n=='MurenaTrombonena':
        b,t,m=ps[:3]; Au='#ffc24a'
        fi=G('skin'); ex_=L.Raw('glow'); [ex_.two((.55,4.72-.08*i,.1+.1*i),(1,.55-.5*i,.75),.62,.15,g,4,0,.35) for i in range(3)]; ex=[ex_]
        va=G('metal'); [va.two(CY((.3,y,1.72),.15,.22,.05,(0,0,90)),'#c3ccda',0) for y in (1.5,2.0,2.5)]; ns=[va]; [k.lamp(va,(.55,y,1.72),(1,0,0),disc(.07,6),g,lift=.05) for y in (1.5,2.0,2.5)]
        be=G('metal'); be.add(TO((0,1.0,0),.68,.08),Au).add(TO((0,.42,0),.5,.09),Au,0); ns.append(be); [k.plate(b,(S(a)*1.3,2.35,C(a)*1.3),(S(a),-.5,C(a)),sc(HEX,.26,.3),Au,False,lift=.07) for a in (30,90,150,210,270,330)]
        k.plate(m,(0,5.4,-.85),(0,1,-.15),sc(SH,.4,.55),'#17a37a',False,lift=.09)
        k.spikes([((S(a)*.95,.18,C(a)*.95),(S(a),.1,C(a))) for a in range(20,380,60)],.32,.12,Au,False)
    if n=='RagnoLampadagno':
        b,h,l,c=ps[:4]; Au='#ffc24a'
        k.plate(b,(0,3.0,1.85),(0,.6,.9),sc(SH,.75,.7),'#ffc24a',False).lamp(b,(0,3.0,1.85),(0,.6,.9),sc(SH,.42,.4),g,False,lift=.25)
        k.locks([((.85,2.2+.3*i,.4+.35*j),(1,.1+.2*i,.25*j)) for i in range(2) for j in range(3)],.42,.12,'#5a2a86').locks([((S(a)*.45,1.75,.85+C(a)*.6),(S(a)*.4,-1,C(a)*.4)) for a in (20,90,160)],.42,.12,'#5a2a86')
        for a in range(22,382,45): k.neo.shard((S(a)*.85,3.62,.85+C(a)*.85),(0,-1,0),.42,.09,g,6,.6)
        j=G('metal'); LG=[((1.35,3.2,-1.15),(2.0,2.3,-1.65)),((1.65,3.45,-.35),(2.35,2.4,-.5)),((1.7,3.45,.75),(2.35,2.4,.95)),((1.4,3.2,1.75),(2.0,2.3,2.3))]; [j.two(E(B_,(.22,.2,.22)),Au,0) for A_,B_ in LG]; ns=[j]
        k.spikes([(B_,(B_[0],.6,B_[2]*.5)) for A_,B_ in LG],.5,.13,Au)
    if n=='RinoceroTamburo':
        d,ho,b,l=ps[:4]; M='#c3ccda'; H='#5f6b8a'
        for a in (35,75,115): k.plate(d,(S(a)*1.25,2+C(a)*1.25,1.35),(S(a),C(a),0),rect(.09,.2),M,lift=.13)
        k.plate(b,(.8,2.4,-.8),(1,.3,-.1),sc(SH,.42),H,bolt='#ffb414').plate(b,(0,3.05,-1.05),(0,1,-.45),sc(SH,.55,.4),H,False).plate(b,(.45,1.88,-1.75),(1,0,-.2),sc(HEX,.36,.28),H)
        [k.plate(l,(1.1,.95,z),(1,.1,-.1),sc(SH,.42,.5),H,bolt='#ffb414') for z in (-.2,1.4)]
        st=G(); st.add(CP((-1.0,3.15,1.6),(.55,4.0,-.2),.07,.09),'#d9a066').add(CP((1.0,3.15,1.6),(-.55,4.15,-.2),.07,.09),'#d9a066',0).add(E((.6,4.03,-.26),.15),'#f0c890',.02).add(E((-.6,4.18,-.26),.15),'#f0c890',.02) if 0 else st.two(CP((1.15,2.6,1.2),(1.5,4.1,.6),.07,.09),'#d9a066').two(E((1.52,4.2,.56),(.15,.18,.15)),'#f0c890',.02); 
        ta=G('skin'); ta.add(TB([(0,2.4,1.6),(0,2.35,2.15),(0,1.6,2.4)],[.16,.11,.08]),'#46506a').add(E((0,1.45,2.42),(.15,.26,.15)),'#2f3750',.05); ns=[st,ta]; k.lamp(ho,(0,2.0,1.85),(0,0,1),disc(.55,10),g,False,lift=.05)
        k.spikes([((.72+q*.24,.12,z-.36),(q*.25,-.1,-1)) for q in (-1,0,1) for z in (-.2,1.4)],.3,.13,'#e8dcff')
    if n=='MammutoAspirauto':
        b,l,h,t,no,v,_,tk=ps[:8]; F='#96501f'; F2='#5e2c10'
        k.locks([((1.05,2.75-.42*i,-.1+.42*j+.2*(i%2)),(.75,-1,.12)) for i in range(3) for j in range(4)],.72,.2,F).locks([((.95-.18*i,1.55,-.35+.0*i),(.2,-1,-.5)) for i in range(1)],.6,.2,F2).locks([((.3+.28*i,3.75-.18*i,-1.2),(.5+.2*i,-.75,-.55)) for i in range(0)],.4,.14,F).locks([((.12,4.45,-.75),(.35,.6,-1)),((.36,4.35,-.65),(.9,.5,-.8)),((.55,4.2,-.4),(1,.3,-.2))],.6,.17,F2).locks([((1.12,2.95,-.4),(.3,-1,0)),((1.1,3.0,-.15),(.35,-1,.3))],.45,.15,F2)
        bd=G('metal'); bd.two(CY((.86,2.03,-2.12),.26,.09,.04,(70,0,0)),'#ffc24a').two(CY((.66,2.52,-1.42),.29,.09,.04,(40,0,0)),'#ffc24a',0); ca=G(); ca.add(TB([(0,2.6,1.95),(0,2.7,2.45),(0,2.1,2.75),(0,1.5,2.65)],.08),'#20242e').add(RB((0,1.28,2.65),(.2,.16,.15),.06),'#c3ccda',0).two(CP((.09,1.15,2.65),(.09,.92,2.65),.035),'#ffc24a',0); ns=[bd,ca]
        k.plate(v,(0,4.5,1.15),(0,1,0),rect(.22,.3),'#aab4c2',False).lamp(v,(0,3.75,2.1),(0,0,1),disc(.24,8),g,False); w=G(); w.two(CY((.86,.28,-2.4),.24,.08,.04,(0,0,90)),'#171a22'); ns.append(w)
    if n=='PipistrelloOmbrellello':
        b,h,c=ps[:3]
        k.locks([((S(a)*.55,3.52,C(a)*.5),(S(a)*.7,-.8,C(a)*.7-.1)) for a in (180,150,125,95,65,30)],.5,.16,'#8f78d6').locks([((.1,4.55,-.3),(.3,1,-.5)),((.62,3.95,-.1),(1,-.4,.1)),((.6,3.75,.05),(1,-.8,.2))],.42,.14,'#4a3a82')
        k.spikes([((.38+q*.1,1.72,-.26),(q*.4,-.8,-.7)) for q in (-1,0,1)],.3,.07,'#fff2d8').spikes([((1.0,3.78,.2),(.5,1,-.2))],.5,.12,'#fff2d8'); k.plate(b,(.0,2.25,-.45),(0,-.1,-1),disc(.17,8),'#ffc24a',False,bolt=g)
        r=G('metal'); r.add(TO((0,1.35,.1),.17,.05),'#ffc24a').add(TO((0,.95,.1),.17,.05),'#ffc24a',0); be=G(); be.add(TO((0,2.35,.1),.66,.08),'#8c5524'); ns=[r,be]
    if n=='GorilloFrigorillo':
        d,dr,m,h,a,l=ps[:6]; M='#aab4c2'
        k.locks([((1.95,2.95-.35*i,.1-.08*i),(1,-.75,.2)) for i in range(4)],.6,.19,'#3a4254').locks([((1.7,2.9-.35*i,.4-.06*i),(.4,-.7,1)) for i in range(3)],.55,.18,'#3a4254').locks([((.0,5.2,.05),(0,.8,.7)),((0,4.95,.4),(0,.5,1)),((0,4.6,.55),(0,.2,1))],.5,.17,'#3a4254',False).locks([((.7,4.05,.0),(1,-.7,.1)),((.55,3.9,-.35),(.7,-1,-.5))],.42,.14,'#3a4254')
        bd=G('metal'); bd.two(CY((1.9,1.5,-.27),.52,.17,.06,(14,0,-4)),M); ns=[bd]; [k.plate(bd,(1.9+S(q)*.55,1.5,-.27+C(q)*.55),(S(q),0,C(q)),disc(.09,6),'#ffc24a',lift=.05) for q in (90,150,210)]
        for x,y,s_ in ((.28,.15,'#ffc24a'),): k.plate(dr,(.62,2.3,-.9),(0,0,-1),sc(HEX,.22),'#ffc24a',False,lift=.05).plate(dr,(.3,2.36,-.9),(0,0,-1),sc(SH,.2),'#39ff88',False,lift=.05).plate(dr,(-.1,2.32,-.9),(0,0,-1),rect(.12,.09),'#ff4fc4',False,lift=.05)
        [k.plate(d,(1.12,1.6+.22*i,.2),(1,0,0),rect(.4,.05),'#5a0a18',lift=.04,rim=.02) for i in range(4)]; [k.neo.shard((x,1.2,-.55),(0,-1,-.05),l_,.11,g,5) for x,l_ in ((-.75,.45),(-.42,.65),(0,.4),(.38,.7),(.78,.5))]; k.plate(h,(0,4.98,-.42),(0,.8,-1),sc(SH,.34,.36),'#4d5568',False,lift=.08)
    if n=='ToroMartelloro':
        b,h,no,l,hr,hm=ps[:6]; Au='#ffb414'
        k.locks([((S(a)*.8,3.05-.1*abs(C(a)),-.45),(S(a),-.75,-.5)) for a in (25,55,85)],.7,.2,'#5e1a24').locks([((.75,2.55-.3*i,-.7),(.55,-.9,-.6)) for i in range(3)],.6,.18,'#5e1a24').locks([((.12,3.4,-1.45),(.25,-.1,-1)),((.3,3.38,-1.3),(.9,.35,-.6))],.42,.13,'#1c0a0f')
        k.plate(b,(1.1,2.7,.1),(1,.35,-.1),sc(SH,.7,.75),'#7f8ba0',bolt=Au).plate(b,(.95,2.85,1.35),(1,.6,.2),sc(HEX,.6),'#7f8ba0',bolt=Au)
        [k.plate(l,(1.05,.95,z),(1,.05,-.3),sc(SH,.36,.55),'#7f8ba0',bolt=Au) for z in (-.5,1.35)]
        bd=G('metal'); bd.two(CY((1.52,4.2,-1.45),.2,.09,.04),Au).two(CY((.72,3.38,-1.38),.24,.09,.04,(0,0,80)),Au,0).two(TB([(.0,1.75,-1.05),(.45,1.95,-1.15),(.9,2.6,-1.0)],.075),Au,0); ns=[bd]; [k.plate(l,(.76+S(q)*.3,.22,z+C(q)*.3),(S(q),0,C(q)),rect(.09,.09),Au,lift=.05) for q in (180,) for z in (-.47,1.38)]
        k.plate(hm,(2.36,4.75,-1.45),(1,0,0),disc(.24,8),Au,lift=.07); k.neo.shard((0,1.25,2.78),(0,-1,.1),.6,.09,g,5).two((.22,2.36,-2.3),(.45,-.35,-1),.32,.07,g,4)
    if n=='CapybarelloTosterino':
        t,c=ps[0],ps[3]; F='#a5561f'
        k.locks([((.8,2.95-.28*i,-.5+.1*i),(1,-.8,-.1)) for i in range(2)],.42,.14,F).locks([((x,2.35,-.95),(x*.3,-1,-.6)) for x in (.0,.25,.48)],.42,.14,F).plate(t,(1.65,.98,0),(1,0,0),rect(.32,.1),'#aab4c2',lift=.07)
        k.lamp(t,(-.5,1.1,1.2),(0,0,1),rect(.12,.3),g,False).lamp(t,(0,1.1,1.2),(0,0,1),rect(.12,.3),g,False).lamp(t,(.5,1.1,1.2),(0,0,1),rect(.12,.3),g,False)
    if n=='GattinoCactusini':
        p,hd,b=ps[0],ps[4],ps[2]; k.locks([((.68,3.72-.12*i,-.45-.12*i),(1,-.5-.3*i,-.25)) for i in range(2)],.36,.12,'#d9823a').locks([((.0,3.3,-.85),(0,-1,-.4)),((.24,3.3,-.8),(.35,-1,-.4))],.35,.12,'#fff2e0')
        fl=L.Raw(); [fl.two((1.7+S(a)*.12,3.62,-.05+C(a)*.12),(S(a),.5,C(a)),.36,.12,'#ff4f8a',4,.5,.5) for a in range(0,360,60)]; ex=[fl]
    if n=='PinguinoGelatoni':
        b=ps[2]; k.locks([((S(a)*.42,4.62,C(a)*.42),(S(a),-.75,C(a))) for a in (180,150,120,60,30)],.42,.14,'#1c48c8').locks([((.98,3.0-.12*i,-.2+.16*i),(.6,-1,.1)) for i in range(2)],.42,.12,'#1c48c8')
    return ns,k.out()+ex
