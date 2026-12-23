"""20 eggs: real egg profile, theme relief sculpted into the shell, and a zigzag crack that splits it into two hollow halves for the hatching scene.
python eggs.py [W1E1 ...] -> ../game/assets/Eggs/<id>.txt  (layers <lay>@Top / <lay>@Bot)"""
import sys,math,numpy as np,low,pack,bpy
from kit import *
S=lambda a:math.sin(math.radians(a)); C=lambda a:math.cos(math.radians(a))
HT=4.6
def prof(y):
    """radius of a hen's egg at height 0..HT: blunt below, slender above"""
    u=np.clip(y/HT,0,1); return 1.72*np.sqrt(np.clip(4*u*(1-u),0,1))*(1.13-.30*u)
def shell(d=0):
    def f(p):
        q=(p-A(0,HT/2,0)); r=np.sqrt(q[:,0]**2+q[:,2]**2); u=np.clip(q[:,1]/HT+.5,0,1); k=1.13-.30*u; k0=ln(np.stack([r/(1.72*k),q[:,1]/(HT/2)],1)); return (k0-1)*1.72*.93-d
    return f
def at(a,y,o=0): r=float(prof(np.array([y]))[0])+o; return (S(a)*r,y,-C(a)*r)
def nor(a,y): r=float(prof(np.array([y+.05]))[0]-prof(np.array([y-.05]))[0])/.1; return (S(a),-r,-C(a))
def spiral(a0,n,y0,y1,r,o=0,turn=360): return TB([at(a0+turn*i/n,y0+(y1-y0)*i/n,o) for i in range(n+1)],r)
def band(y,h,d): return lambda p,s=shell(d): np.maximum(s(p),np.abs(p[:,1]-y)-h)
def patch(a,y,r,d): c=at(a,y); return lambda p,s=shell(d): np.maximum(s(p),ln(p-A(*c))-r)
#          shell      relief     glow
PAL={'W1E1':('#efe6cf','#2f9a3e','#c7ff2e'),'W1E2':('#ffd98a','#d5452c','#ffe14a'),'W1E3':('#3a1c78','#1fb7d8','#ff4fd8'),'W1E4':('#3b2a2a','#7a2316','#ff7a1a'),
 'W2E1':('#8d8fae','#4a4c6e','#7dffd0'),'W2E2':('#4a2a86','#f0a02c','#ff6ad8'),'W2E3':('#1c3f78','#c3ccda','#4fe3ff'),'W2E4':('#241a3c','#6a3fd0','#d28bff'),
 'W3E1':('#dff2ff','#6cb6ea','#8ff4ff'),'W3E2':('#a9b6c8','#c0702c','#ffb03a'),'W3E3':('#8fd0f5','#2f6fc0','#d8fbff'),'W3E4':('#23405e','#e7f4ff','#39ffd0'),
 'W4E1':('#5a2020','#2a1518','#ff5a1a'),'W4E2':('#e2d3b4','#7a1c20','#ff3a2a'),'W4E3':('#2b2026','#8f97a6','#ff8a1a'),'W4E4':('#8a1418','#1b1216','#ffd02e'),
 'W5E1':('#fff6e6','#f0b83a','#ffe98a'),'W5E2':('#ffd3ec','#ffffff','#ff8ade'),'W5E3':('#d8ecff','#e0b04a','#8fd8ff'),'W5E4':('#fff3c8','#e79a1e','#fff06a')}
def egg(n):
    a,b,g=PAL[n]; w,z=int(n[1]),int(n[3]); B=Sc('gloss',.04); B.add(shell(),a); N=Sc('glow',.036); R=low.Raw(); X=low.Raw('glow'); D=Sc('gloss',.036); dk=low_t(b,.7)
    if n=='W1E1':     # moss, vine with leaves, daisies
        for t,y,r in((0,.55,1.0),(75,.7,.8),(150,.5,1.05),(230,.75,.85),(300,.55,.9),(40,3.9,.55),(200,3.6,.5)): D.add(patch(t,y,r,.09),b,0)
        D.add(spiral(-60,16,1.2,3.9,.1,.05,400),dk,.02); [R.shard(at(-60+400*i/10+8,1.2+2.7*i/10,.05),np.array(nor(-60+40*i,1.2+.27*i))+(0,.9,0),.5,.17,'#49c457',4) for i in range(1,10)]
        for t,y in((25,2.3),(150,2.9),(265,2.0)): [D.add(E(np.array(at(t,y,.05))+np.array((C(t)*S(q)*.2,C(q)*.2,S(t)*S(q)*.2)),.13),'#ffffff',.02) for q in range(0,360,72)]; N.add(E(at(t,y,.1),.13),g,0)
    if n=='W1E2':     # spaghetti wrap, meatball studs, fork-tooth crown
        [D.add(spiral(t,18,.9,2.6,.12,.05,430),'#f5c65a',0) for t in(0,90,180,270)]; [D.add(E(at(t,2.75+.25*(i%2),.12),.3),b,0) for i,t in enumerate(range(0,360,60))]; [R.shard(at(t,4.05),(S(t)*.35,1,-C(t)*.35),.8,.15,'#dfe5ee',4) for t in range(0,360,60)]; N.add(band(3.45,.06,.07),g)
    if n=='W1E3':     # arcade: circuit bands, buttons
        N.add(band(1.1,.055,.07),g).add(band(3.3,.055,.07),g); [N.add(TB([at(t,1.1,.02),at(t,1.9,.02),at(t+18,2.2,.02),at(t+18,3.3,.02)],.06),'#2ff3ff',0) for t in range(0,360,60)]; [D.add(CY(at(t,2.15,.05),.26,.12,.05,(90,-t,0)),('#ffd23a','#e23b5a',b)[i%3],0) for i,t in enumerate(range(45,360,60))]; D.add(CY((0,4.55,0),.5,.16,.06),b,0).add(CP((0,4.6,0),(0,5.1,0),.09),'#c3ccda',0); N.add(E((0,5.25,0),.25),'#ff3a5a',0)
    if n in('W1E4','W4E1','W4E3'):  # volcanic plates with glowing cracks
        rs=np.random.RandomState(w*7+z); P=[]
        for i in range(26): P.append(at(i*137.5%360,.35+3.9*((i+.5)/26)**.95))
        Q=np.array(P); B.paint(lambda p:np.zeros(len(p))+1,b)
        def cr(p): d=np.sort(np.linalg.norm(p[:,None]-Q[None],axis=2),1); return d[:,1]-d[:,0]
        D.add(lambda p,s=shell(.1):np.maximum(s(p),.075-cr(p)*.5),b if n!='W4E3' else '#4a3a42'); N.add(lambda p,s=shell(.03):np.maximum(s(p),cr(p)*.5-.09),g); B.g=[(1,shell(-.02),dk,0)]
        if n=='W4E1': [R.shard(at(t,3.7),(S(t)*.75,1,-C(t)*.75),1.0,.24,'#e7d8b8',5) for t in(35,145,215,325)]
        if n=='W4E3': [D.add(TO(at(0,1.1)*np.array((0,1,0)),float(prof(np.array([1.1]))[0])+.1,.13),b,0),D.add(TO((0,3.35,0),float(prof(np.array([3.35]))[0])+.1,.12),b,0)]; [R.shard(at(t,1.1,.12),(S(t),.1,-C(t)),.6,.17,'#c3ccda',4) for t in range(0,360,45)]
        if n=='W1E4': D.add(CY((0,4.35,0),.75,.14,.05),'#2b2f3a',0); [R.shard((S(t)*.6,4.4,-C(t)*.6),(S(t)*.4,1,-C(t)*.4),.7,.17,'#ffb01e',4) for t in range(0,360,72)]
    if n=='W2E1':     # moon craters
        for t,y,r in((10,2.6,.55),(95,1.5,.6),(170,3.0,.45),(250,1.9,.62),(320,3.3,.38),(330,.9,.45),(50,.8,.35),(205,.8,.4)): c=A(*at(t,y)); D.add(lambda p,c=c,r=r:np.abs(np.maximum(ln(p-c)-r,-9))-.11 if 0 else np.maximum(np.sqrt((ln(p-c)-r)**2+shell(.02)(p)**2)-.12,-9),b,0); B.paint(lambda p,c=c,r=r:ln(p-c)-r,'#6d6f92'); N.add(E(at(t,y,-.05),r*.32),g,0)
    if n=='W2E2': [N.add(spiral(t,16,.7,4.1,.07,.03,250),g,0) for t in(0,180)]; [D.add(spiral(t,16,.7,4.1,.14,.04,250),b,0) for t in(60,240)]; [X.shard(at(t,y),nor(t,y),.55,.16,'#ffd23a',5) for t,y in((30,2.2),(120,3.2),(200,1.4),(290,2.7))]
    if n=='W2E3': D.add(band(2.2,.32,.13),b).add(band(3.9,.16,.1),b).add(band(.7,.16,.1),b); [D.add(CY(at(t,2.2,.14),.2,.08,.03,(90,-t,0)),'#e08a2a',0) for t in range(0,360,45)]; D.add(CY(at(0,3.1,.02),.5,.12,.05,(108,0,0)),b,0); N.add(E(at(0,3.1,-.02),(.36,.36,.2)),g,0); [R.shard(at(t,1.3,-.05),(S(t),-.7,-C(t)),1.1,.3,'#e2443a',4) for t in(60,180,300)]
    if n=='W2E4': D.add(lambda p:np.sqrt((np.sqrt(L(p,(0,2.2,0),(18,0,12))[:,0]**2+L(p,(0,2.2,0),(18,0,12))[:,2]**2)-2.35)**2*.35+L(p,(0,2.2,0),(18,0,12))[:,1]**2)-.1,b,0); [X.shard(at(t,y),nor(t,y),.8,.2,g,5) for t,y in((0,3.2),(70,1.2),(140,2.6),(215,3.4),(290,1.5))]
    if n in('W3E1','W3E3'): B.paint(lambda p:p[:,1]-1.35-.3*np.sin(np.arctan2(p[:,0],p[:,2])*5),b); [R.shard(at(t,y),np.array(nor(t,y))+(0,.5 if y>1.6 else -.2,0),l,.24,'#c9efff' if i%2 else b,5) for i,(t,y,l) in enumerate([(q*51.4,.75+.35*(q%2),.75) for q in range(7)]+([(q*60+20,3.5,.9) for q in range(6)] if n=='W3E3' else []))]; D.add(lambda p,s=shell(.13):np.maximum(s(p),3.55-.28*np.sin(np.arctan2(p[:,0],p[:,2])*6)-p[:,1]),'#ffffff' if n=='W3E1' else '#d8f3ff'); [N.add(TB([np.array(at(t,2.45,.02))+np.array((C(t)*C(q)*.34*e,S(q)*.34*e,S(t)*C(q)*.34*e)) for e in(-1,1)],.05),g,0) for t in(0,120,240) for q in(0,60,120)]
    if n=='W3E2': D.add(band(2.1,.22,.13),b).add(band(3.7,.14,.1),b).add(band(.7,.14,.1),b); [D.add(E(at(t,2.1,.15),.12),'#e8edf5',0) for t in range(0,360,36)]; [D.add(CY(at(t,3.0,.02),.42,.1,.03,(90,-t,0)),b,0) or [D.add(RB(np.array(at(t,3.0,.03))+np.array((C(t)*C(q)*.46,S(q)*.46,S(t)*C(q)*.46)),(.1,.1,.1),.03,(0,-t,q)),b,0) for q in range(0,360,45)] or N.add(E(at(t,3.0,.1),.17),g,0) for t in(0,120,240)]; D.add(CP(at(180,3.9),(0,5.2,.5),.2),'#5d6778',0)
    if n=='W3E4': [D.add(spiral(t,14,.6,4.0,.13,.03,180),b,0) for t in(0,120,240)]; [N.add(spiral(t,14,.6,4.0,.08,.03,180),g,0) for t in(60,180,300)]; [R.shard((S(t)*.45,4.3,-C(t)*.45),(S(t)*.5,1,-C(t)*.5),1.0,.2,'#dff6ff',5) for t in range(0,360,60)]
    if n=='W4E2': [D.add(TB([at(t,3.9,.06),at(t+6,2.6,.1),at(t-4,1.5,.08)],[.12,.17,.1]),'#fff6e0',0) for t in range(0,360,45)]; D.add(band(3.95,.14,.1),b); [N.add(spiral(t,12,.5,1.6,.07,.02,120),g,0) for t in range(0,360,90)]; [R.shard(at(t,4.1),(S(t)*.5,1,-C(t)*.5),.9,.18,b,4) for t in(45,135,225,315)]
    if n=='W4E4': [D.add(TB([at(q,3.4),np.array(at(q,3.9,.55)),np.array(at(q,4.6,.75)),np.array(at(q,5.3,.45))],[.34,.28,.18,.04]),b,0) for q in(70,290)]; N.add(TB([at(-38,2.9,.03),at(-12,2.55,.03)],[.13,.06]),g,0).add(TB([at(38,2.9,.03),at(12,2.55,.03)],[.13,.06]),g,0); [R.shard(at(q,1.75,.0),(S(q)*.4,(-1)**i,-C(q)*.4),.42,.12,'#fff2d8',4) for i,q in enumerate(range(-30,31,10))]; D.add(band(.75,.14,.1),b)
    if w==5:
        D.add(band(2.0,.13,.1),b); [N.add(E(at(t,2.0,.12),.14),g,0) for t in range(0,360,45)]
        if z in(1,4): D.add(TO((0,5.25,0),.75,.1),b,0) ; D.add(U(*[TB([(S(t)*.75,5.25,-C(t)*.75),(S(t)*.3,4.35,-C(t)*.3)],.05) for t in(0,120,240)]),b,0)
        if z in(1,3): [R.shard(at(q*s,1.6+.42*i),(s*1,.35+.3*i,.25),1.35-.05*i,.26,'#ffffff' if i%2 else '#f2e4c4',4) for s in(1,-1) for i,q in enumerate((85,92,100))]
        if z==2: [D.add(E(at(q*30+15*(k%2),.7+.42*k,.02),(.36,.3,.36)),b,.06) for k in range(2) for q in range(12)]; [N.add(TB([np.array(at(t,3.1,.05))+np.array((C(t)*e*.2,.16-abs(e)*.0,S(t)*e*.2)) for e in(-1,0)]+[np.array(at(t,3.1,.05))+np.array((0,-.22,0))]+[np.array(at(t,3.1,.05))+np.array((C(t)*e*.2,.16,S(t)*e*.2)) for e in(1,0)],.07),g,0) for t in range(0,360,90)]
        if z==4: [D.add(spiral(t,14,2.0,4.2,.09,.03,150),b,0) for t in range(0,360,60)]; [R.shard(at(t,.9,-.05),(S(t),.4,-C(t)),.9,.22,'#ffd76a',5) for t in range(0,360,40)]
        if z==3: [N.add(spiral(t,14,2.2,4.2,.06,.03,200),g,0) for t in(0,120,240)]
    return [q for q in(B,D,N) if q.g]+[q for q in(R,X) if q.sh]
def low_t(h,k): h=h.lstrip('#'); return '#%02x%02x%02x'%tuple(int(int(h[i:i+2],16)*k) for i in(0,2,4))
TEETH=9; INNER='#fff1d6'   # colour of the walls inside a half
def crack(p):
    """>0 above the zigzag line around the egg"""
    t=np.arctan2(p[:,0],-p[:,2])/(2*math.pi)*TEETH; z=np.abs((t%1)-.5)*2; k=np.floor(t)%3; return p[:,1]-(2.35+(z-.5)*(.62+.16*k))
def shape(ps,n,half):
    """half None: the whole egg; +1 / -1: a solid cup with thick walls, cut along the zigzag"""
    out=[]; tag={None:'All',1:'Top',-1:'Bot'}[half]; Q=[]
    for s in ps:
        if not isinstance(s,Sc): continue
        q=Sc(s.mat,s.vox); q.g=s.g; q.pt=list(s.pt); q.shade=0; k=(lambda p,f=s.field:f(p)) if half is None else (lambda p,f=s.field,w=(shell(-.2) if s is ps[0] else shell(-.06)):np.maximum.reduce([f(p),-w(p),-half*crack(p)*.62-0]))
        q.field=k
        if half and s is ps[0]: q.pt.append((lambda p,w=shell(-.045):w(p),INNER,.02,0))
        if half and (np.asarray(k(PTS))<0).sum()<6: continue
        Q.append(q)
    for s in Q:
        P,c=low.lowmesh(s,.8 if s is Q[0] else .55); oth=[q.field for q in Q if q is not s]
        if oth: pts=np.concatenate([P,P.mean(1,keepdims=True)],1).astype('f4').reshape(-1,3); m=~np.logical_or.reduce([(f(pts).reshape(-1,4)<-.04).all(1) for f in oth]); P,c=P[m],c[m]
        if s.mat=='glow': out+=pack.neon(P,c)
        else: out.append(('Body',P,low.grade(P,c,-1.6,5.0)))
    for s in ps:
        if isinstance(s,Sc): continue
        k='Neon' if s.mat=='glow' else 'Plain'; P,c=low.lowmesh(s); tg=np.array(s.T); O=low.hull(P,low.LINE*.9)
        for o,e,m,d,l,r in s.sh:
            q=(tg[:,0]>=o)&(tg[:,0]<e)
            if half is None or (crack(np.array(s.V[o:e])[:m].mean(0)[None])[0]>0)==(half>0): out+=[(k,P[q],c[q]),('Outline',O[q],np.zeros((q.sum(),3)))]
    h=Sc('glow',.05); h.g=ps[0].g; h.shade=0; F=[q.field for q in Q]; h.field=lambda p:np.minimum.reduce([f(p) for f in F])-low.LINE; V,I,_=h.mesh(); O=low.decimate(V,I,1300,False); out.append(('Outline',O if low.vol(O)<0 else O[:,::-1],np.zeros((len(O),3))))
    G={}
    for k,P,c in out: G.setdefault(k+('#%.2f,%.2f,%.2f'%tuple(c[0]) if k=='Neon' else ''),[]).append((P,c))
    return [(k.split('#')[0]+'@'+tag,np.concatenate([a for a,_ in v]),np.concatenate([b for _,b in v])) for k,v in G.items()]
g_=np.linspace(-2.6,2.6,40); PTS=np.stack(np.meshgrid(g_,np.linspace(-.2,5.6,44),g_,indexing='ij'),-1).reshape(-1,3).astype('f4')
if __name__=='__main__':
    for n in sys.argv[1:] or PAL:
        bpy.ops.wm.read_factory_settings(use_empty=True); ps=egg(n); print(n,*pack.save('Eggs/'+n,shape(ps,n,None)),*pack.save('Eggs/'+n+'_open',shape(ps,n,1)+shape(ps,n,-1)),flush=True)
