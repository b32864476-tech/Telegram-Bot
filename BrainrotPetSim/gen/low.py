"""Low-poly studded style: sculpt -> decimate -> flat facets + stud texture + neon accents."""
import bpy,sys,os,math,time
import numpy as np
from scipy.spatial import cKDTree
from mathutils import Vector
sys.path.insert(0,'.'); from kit import *; import kit, pets3, brain
kit.lids=pets3.lids=lambda sc,*a,**k: sc      # smooth sockets: angry look comes from the brow slabs
S=lambda a:math.sin(math.radians(a)); C=lambda a:math.cos(math.radians(a))
class Raw:
    """hand-placed crisp shards: spikes and crystals"""
    def __init__(s,mat='gloss'): s.mat=mat; s.V=[];s.T=[];s.K=[]; s.sh=[]
    def shard(s,p,d,l,r,c,n=5,waist=.0,flat=1.0):
        p=A(*p); d=A(*d); d=d/np.linalg.norm(d); u=np.cross(d,A(0,0,1) if abs(d[2])<.9 else A(1,0,0)); u/=np.linalg.norm(u); w=np.cross(d,u); o=len(s.V); rings=[(0,r*(.7 if waist else 1))]+([(waist,r)] if waist else [])
        for h,rr in rings:
            for i in range(n): a=6.2832*i/n+.3; s.V.append(p+d*l*h+(u*math.cos(a)+w*math.sin(a)*flat)*rr)
        s.V.append(p+d*l); tip=len(s.V)-1; k=[]; s.sh.append((o,tip+1,n,d,l,r))
        for q in range(len(rings)-1):
            for i in range(n): j=(i+1)%n; k+=[(o+q*n+i,o+q*n+j,o+q*n+n+j),(o+q*n+i,o+q*n+n+j,o+q*n+n+i)]
        b=o+(len(rings)-1)*n; k+=[(b+i,b+(i+1)%n,tip) for i in range(n)]; q0=p+d*l*.35; k=[t if np.cross(s.V[t[1]]-s.V[t[0]],s.V[t[2]]-s.V[t[0]])@((s.V[t[0]]+s.V[t[1]]+s.V[t[2]])/3-q0)>0 else (t[0],t[2],t[1]) for t in k]; s.T+=k; base=hexc(c); s.K+=[np.clip(base*((.38+.72*((i*7)%5)/4) if s.mat=='glow' and waist else (.72+.5*((i*7)%5)/4)),0,1) for i in range(len(k))]; return s
    def two(s,p,d,*a,**k): s.shard(p,d,*a,**k); return s.shard((-p[0],p[1],p[2]),(-d[0],d[1],d[2]),*a,**k)
def solid(scs): return lambda p: np.minimum.reduce([q.field(np.asarray(p,'f4')) for q in scs])
def drop(R,ids):
    """remove whole shards by index"""
    rng=[R.sh[k][:2] for k in ids]; keep=[i for i,t in enumerate(R.T) if not any(o<=t[0]<e for o,e in rng)]; R.T=[R.T[i] for i in keep]; R.K=[R.K[i] for i in keep]; R.sh=[h for k,h in enumerate(R.sh) if k not in ids]
def plant(raws,scs):
    """seat every spike/crystal: base ring inside the body, tip outside; useless hidden ones are dropped"""
    f=solid(scs)
    def seat(V,n,d,rr):
        ring=V[:n]; st=np.arange(0,1.6,.03); dp=np.array([f(ring-d*t).max() for t in st]); ok=np.where(dp<-.03)[0]
        if len(ok) and ok[0]<16: return V-d*st[ok[0]]
        c=ring.mean(0)[None]; g=min(((abs(float(q.field(c.astype('f4'))[0])),q) for q in scs),key=lambda x:x[0])[1]; p,nn=surf(g,c); V=V+(p-c)[0]-nn[0]*.05
        for _ in range(18):
            if f(V[:n]).max()<-.02: break
            V=V-nn[0]*.03
        return V
    for R in raws:
        if getattr(R,'free',0) or isinstance(R,Veins) or hasattr(R,'ink'): continue
        dead=[]
        for q,(o,e,n,d,l,rr) in enumerate(R.sh):
            V=seat(np.array(R.V[o:e],float),n,np.array(d,float),rr); hid=lambda V,d: (f(V[:n].mean(0)+d*l*np.linspace(.5,.95,5)[:,None])<-.02).all()
            if hid(V,d):   # lies inside the body: tilt it towards the surface normal
                c=V[:n].mean(0); g=min(((abs(float(k.field(c[None].astype('f4'))[0])),k) for k in scs),key=lambda x:x[0])[1]; p,nn=surf(g,[c]); d2=np.array(d)*.35+nn[0]; d2/=np.linalg.norm(d2); ax=np.cross(d,d2); sn=np.linalg.norm(ax); cs=float(np.dot(d,d2)); ax=ax/(sn+1e-9); W=V-c; V=W*cs+np.cross(ax,W)*sn+ax*(W@ax)[:,None]*(1-cs)+p[0]+nn[0]*.0; V=seat(V,n,d2,rr); R.sh[q]=(o,e,n,d2,l,rr)
                if hid(V,d2): dead.append(q)
            if q not in dead and f(V[:n]).max()>.03: dead.append(q)   # cannot be seated: never leave it in the air
            for i in range(o,e): R.V[i]=V[i-o]
        if dead: drop(R,dead)
def clear_lines(raws,veins,scs):
    """no lock or spike of the detail layer may stand on a neon line"""
    f=solid(scs); vs=[(p,w) for v in veins if isinstance(v,Veins) for p,w in v.path]
    for R in raws:
        if type(R) is not Raw: continue
        bad=[q for q,(o,e,n,d,l,rr) in enumerate(R.sh) for ax in [np.array(R.V[o:e])[:n].mean(0)+np.array(d)*l*np.linspace(0,.6,7)[:,None]] for out in [ax[f(ax)>-.02][:2]] if len(out) and any(np.linalg.norm(p[:,None]-out[None],axis=2).min()<w+rr*.8 for p,w in vs)]
        if bad: drop(R,bad)
def surf(sc,p,it=10):
    """pull points onto a sculpture's surface -> points, normals"""
    p=np.array(p,'f4'); e=.012
    def grad(p): return np.stack([sc.field(p+A(*(e*(i==k) for k in range(3))))-sc.field(p-A(*(e*(i==k) for k in range(3)))) for i in range(3)],-1)/(2*e)
    for _ in range(it): g=grad(p); p=p-(sc.field(p)*.8/np.maximum((g*g).sum(-1),.05))[:,None]*g
    g=grad(p); return p,g/(np.linalg.norm(g,axis=1,keepdims=True)+1e-6)
def bvh(P):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons(P.reshape(-1,3).tolist(),np.arange(len(P)*3).reshape(-1,3).tolist())
class Veins(Raw):
    """ribbons that hug a sculpture; every vertex is snapped to the real low mesh. B = black border below"""
    def __init__(s,sc,c,mat='glow'): Raw.__init__(s,mat); s.sc=sc; s.c=c; s.B=[]; s.path=[]
    def line(s,pts,w=.05,lift=.09,taper=True,mir=False):
        if mir: s.line([(-x,y,z) for x,y,z in pts],w,lift,taper)
        pts=np.array(pts,'f4'); q=[pts[0]]
        for a,b in zip(pts[:-1],pts[1:]): m=max(1,int(np.linalg.norm(b-a)/.1)); q+=[a+(b-a)*(i+1)/m for i in range(m)]
        p,n=surf(s.sc,q); bv=lowbvh(s.sc); snap=lambda x: np.array([bv.find_nearest(Vector(v.tolist()))[0][:] for v in x])
        p=snap(p); t=np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True)+1e-6; sd=np.cross(t,n); sd/=np.linalg.norm(sd,axis=1,keepdims=True)+1e-6; m=len(p); s.path.append((p,w))
        g=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]); L_=g[-1]; e=min(.22,L_*.35); k=w*np.clip(np.minimum(g,L_-g)/e,0,1)
        def strip(p,k,h0,h1):
            l,c,r_=snap(p-sd*k[:,None])+n*h0,snap(p)+n*h1,snap(p+sd*k[:,None])+n*h0; o=[]
            for a,b in ((l,c),(c,r_)):
                for i in range(m-1):
                    for tr in ((a[i],b[i],b[i+1]),(a[i],b[i+1],a[i+1])):
                        x=np.cross(tr[1]-tr[0],tr[2]-tr[0])
                        if np.linalg.norm(x)>1e-7: o.append(tr if x@n[i]>0 else tr[::-1])
            return o
        pb=p.copy(); pb[0]-=t[0]*.07; pb[-1]+=t[-1]*.07; s.B+=strip(pb,k+.05,.03,.045)
        for tr in strip(p,k,.065,lift+.02): o=len(s.V); s.V+=list(tr); s.T.append((o,o+1,o+2)); s.K.append(hexc(s.c))
        return s
class Slab(Raw):
    sc=None
    """polygon laid onto a sculpture like a thick sticker (eyes, pupils, brows, nostrils)"""
    ink=0
    def add(s,sc,c,ux,uy,n,poly,lift,col,skirt=.1,clear=0):
        s.sc=sc; s.own=getattr(s,'own',[]); bv=lowbvh(sc); poly=np.array(poly,float); ar=np.sum(poly[:,0]*np.roll(poly[:,1],-1)-np.roll(poly[:,0],-1)*poly[:,1]); poly=poly if ar>0 else poly[::-1]
        from mathutils.geometry import tessellate_polygon
        T=[poly[list(t)] for t in tessellate_polygon([[Vector((x,y,0)) for x,y in poly]])]
        while True:
            N=[]; go=False
            for t in T:
                d=[np.linalg.norm(t[i]-t[(i+1)%3]) for i in range(3)]; i=int(np.argmax(d))
                if d[i]>.13: a,b,k=t[i],t[(i+1)%3],t[(i+2)%3]; h=(a+b)/2; N+=[np.array([a,h,k]),np.array([h,b,k])]; go=True
                else: N.append(t)
            T=N
            if not go: break
        def pr(q,l):
            x=c+ux*q[0]+uy*q[1]; h=bv.ray_cast(Vector((x+n*.9).tolist()),Vector((-n).tolist()),2.2); b=np.array(h[0]) if h[0] is not None else np.array(bv.find_nearest(Vector(x.tolist()))[0]); return b+n*l
        def put(tr,ref,sh):
            x=np.cross(tr[1]-tr[0],tr[2]-tr[0])
            if np.linalg.norm(x)<1e-9: return
            o=len(s.V); s.V+=list(tr if x@ref>0 else tr[::-1]); s.T.append((o,o+1,o+2)); s.own.append(sc); s.K.append(np.clip(hexc(col)*sh,0,1))
        for t in T: put([pr(q,lift) for q in t],n,1)
        for a,b in zip(poly,np.roll(poly,-1,0)):
            m=max(1,int(np.ceil(np.linalg.norm(b-a)/.13))); e=b-a; out=ux*e[1]-uy*e[0]
            for i in range(m): u,v=a+e*i/m,a+e*(i+1)/m; A0,B0,A1,B1=pr(u,lift),pr(v,lift),pr(u,lift-skirt),pr(v,lift-skirt); put([A0,B0,B1],out,.7); put([A0,B1,A1],out,.7)
        return s
def grow(poly,d):
    """2D mitred offset"""
    p=np.array(poly,float); ar=np.sum(p[:,0]*np.roll(p[:,1],-1)-np.roll(p[:,0],-1)*p[:,1]); p=p if ar>0 else p[::-1]; o=[]
    for i in range(len(p)): a=p[i]-p[i-1]; b=p[(i+1)%len(p)]-p[i]; na=np.array([a[1],-a[0]])/np.linalg.norm(a); nb=np.array([b[1],-b[0]])/np.linalg.norm(b); m=(na+nb)/max(1e-6,np.linalg.norm(na+nb)); o.append(p[i]+m*d/max(.55,m@na))
    return np.array(o)
def crystals(c,spots,mat='glow'):
    r=Raw(mat)
    for (x,y,z,dx,dy,dz,l) in spots:
        r.shard((x,y,z),(dx,dy,dz),l,l*.2,c,6,.6); r.shard((x+.1,y-.02,z+.06),(dx+.5,dy,dz+.2),l*.58,l*.14,c,5,.6); r.shard((x-.1,y-.02,z-.03),(dx-.45,dy,dz-.3),l*.45,l*.12,c,5,.6)
    return r
INK='#020103'; FINE=[False]
EYE={'CapybarelloTosterino':((.43,3.6,-.92),(.5,.22,-1),.27,24),'PinguinoGelatoni':((.25,5.12,-.55),(.42,.12,-1),.23,20)}   # position, facing, size, tilt
def geyes(e,glow,brow,scs,name='',tilt=20,s=1.5):
    x,y,z,r,*_=e.a; r*=s; g,p,b,k=Slab('glow'),Slab('gloss'),Slab('gloss'),Slab('gloss'); f=min(e.a[8],.42); fd=solid(scs); c0=A(x+e.x0,y,z-r*.5); sc=min(scs,key=lambda q:abs(float(q.field(c0[None])[0])))
    q0,n0=surf(sc,[c0]); n=n0[0]*A(1,.35,1)+A(f*.4,0,-.6); n/=np.linalg.norm(n)
    if name in EYE: a,n,r,tilt=EYE[name]; n=A(*n)/np.linalg.norm(n); sc=min(scs,key=lambda q:abs(float(q.field(A(*a)[None])[0]))); q0,_=surf(sc,[a])
    for q in (1,-1):
        m=A(q,1,1); c=q0[0]*m; nn=n*m; ex=np.cross(nn,A(0,1,0)); ex/=np.linalg.norm(ex); ex=ex if ex[0]*q>0 else -ex; up=np.cross(ex,nn); up=up if up[1]>0 else -up; t=math.radians(tilt); ux=ex*math.cos(t)+up*math.sin(t); uy=-ex*math.sin(t)+up*math.cos(t)
        P=lambda pl: [(a*r,h*r) for a,h in pl]
        eye=P([(-1.2,-.08),(-.5,.3),(1.25,.3),(.7,-.4),(-.35,-.46)]); pup=P([(.02,.27),(.2,-.06),(.02,-.4),(-.16,-.06)]); br=P([(-1.5,-.02),(-1.3,.42),(-.2,.78),(1.75,.86),(1.45,.4),(-.5,.36)])
        o_=.055
        if FINE[0]: o_=.028;br=P([(-1.35,.1),(-1.2,.4),(-.3,.62),(1.5,.66),(1.35,.36),(-.45,.34)])
        k.add(sc,c,ux,uy,nn,grow(eye,o_),.05,INK).add(sc,c,ux,uy,nn,grow(br,o_),.1,INK,.16); g.add(sc,c,ux,uy,nn,eye,.085,glow); p.add(sc,c,ux,uy,nn,pup,.115,INK,.05); b.add(sc,c,ux,uy,nn,br,.2,brow,.2)
    return [k,g,p,b]
CFG={ # neon, brow, tilt, recolour map
 'CapybarelloTosterino':('#ffb01f','#2a1409'),'GattinoCactusini':('#c8ff2e','#1c120a'),'PinguinoGelatoni':('#35e6ff','#1c48c8'),'KrabbinoPizzarello':('#ffd21f','#4a0d08'),'PolpettoBurgerini':('#8dff3a','#1d0a3d'),'AnatraAvocadini':('#ffe02e','#04170f'),
 'RobottoLavatrice':('#ff2a2a','#15181c'),'DiscolinoLamarini':('#ff3fd8','#0d0818'),'TelevisioGufetto':('#3dffd0','#1a0f08'),'DraghettoPepperoni':('#ffc21f','#2a0605'),'MuccaUfolini':('#7dff3a','#0c0c10'),'ReFormaggioSupremo':('#ff2e3f','#17130f')}
REC={'CapybarelloTosterino':{'#7d5630':'#7a3f1c','#4a3322':'#3a1d0e','#33241b':'#3a1a0c','#35b8a6':'#0b6f73','#e9e4d8':'#2a3038','#dfe5ea':'#7f8b98','#8d6a42':'#8a4a22','#3d2a1d':'#5a2c12','#6b4c33':'#4a2410','#f4efe2':'#2a3038','#a85f22':'#7a3a10','#f3cf8a':'#e09a3a'},
 'PinguinoGelatoni':{'#1a2230':'#17306e','#0e1014':'#0b1230','#ece5d6':'#b9d8ea','#ff8fbd':'#b3125f','#dd9340':'#a8541a','#c97a2c':'#7a3510','#e3a93a':'#ffae1f','#e08a14':'#ff8a0a','#a8642a':'#7a3a14','#c8642a':'#c9520c','#141416':'#ff9416'},'GattinoCactusini':{'#8c7253':'#b0622a','#4a3726':'#2e130a','#e6dccb':'#f5e3c8','#3d7a34':'#1f7a35','#3d6b34':'#1f7a35'},
 'KrabbinoPizzarello':{'#a63e22':'#c41f1f','#94361e':'#9a1219','#7c2a18':'#6e0c14','#dcb58a':'#f09a5a','#b8663c':'#e0703a'},'PolpettoBurgerini':{'#7a3c34':'#5a21b8','#b0674f':'#7a35dd','#5c2b28':'#3a1286'},
 'AnatraAvocadini':{'#2f4a22':'#1e4a1c','#0c3d2a':'#0a5a3a','#145c4a':'#0f7a4e'},'RobottoLavatrice':{'#e2e4e4':'#5b6675','#aeb6bd':'#39424f','#5d666e':'#232a34','#8b949c':'#1f262f','#7a838b':'#2b333e','#9aa3ab':'#39424f'},
 'DiscolinoLamarini':{'#cdb48c':'#2b1b52','#6d4c31':'#5a35a8','#3a281b':'#150a2c','#7c1f1f':'#ff3fd8','#2e1f15':'#24104d'},'TelevisioGufetto':{'#5e4630':'#5a2d14','#43301f':'#351708','#cbb591':'#e8b060','#6b3f20':'#8a3b12','#8a6b48':'#0d2420','#c9ae86':'#12463c','#e2d2b4':'#1d8a72'},
 'DraghettoPepperoni':{'#8e1c13':'#b51212','#3b0d0a':'#3d0606','#b98a52':'#ff9a2a','#a2492a':'#e0501a','#6e1610':'#6e0a0a'},'MuccaUfolini':{'#8d979f':'#4a4f78','#aab2b8':'#6a70a0','#ddd6ca':'#f2eee8','#2d3338':'#7dff3a'},'ReFormaggioSupremo':{'#6a5f52':'#565070','#a89c8a':'#8f88ad','#6e0f1e':'#8a0a26','#c8922a':'#ffb414','#7d6458':'#6a5a80'}}
def extras(n,ps):
    g=CFG[n][0]; o=[]
    if n=='CapybarelloTosterino':
        t=ps[0]; b=ps[3]; F='#ff7a14'; B='#5a2410'; 
        ps[1].g[0]=(1,I(SH(RB((0,1.18,0),(1.68,1.04,1.18),.42),.05),lambda p:np.abs(p[:,1]-1.62)-.09),REC[n]['#dfe5ea'],0)
        v=Veins(t,F); [v.line([(x,.68,-1.3),(x+.13*q,.92,-1.3),(x,1.16,-1.3),(x+.13*q,1.4,-1.3)],.05) for x,q in ((-.45,1),(0,-1),(.45,-1))]; [v.line([(q*1.8,.7,z),(q*1.8,1.02,z+.13),(q*1.8,1.38,z)],.05) for q in (1,-1) for z in (-.62,.62)]
        w=Veins(b,F); w.line([(0,3.95,-.78),(0,3.7,-1.25)],.055).line([(.17,3.92,-.82),(.13,3.72,-1.15)],.04,mir=True).line([(.9,2.75,-.55),(.8,2.98,-.8),(.85,3.22,-.75)],.05,mir=True)
        s=Raw(); s.shard((0,3.8,.3),(0,.75,.7),.75,.17,B,4); [s.shard((x,y,.8),(x*.5,.3,1),l,.17,B,4) for x,y,l in ((0,3.15,.8),(.5,2.8,.65),(-.5,2.8,.65))]; s.two((.95,3.1,.55),(1,.45,.1),.7,.16,B,4).two((1.0,2.6,.55),(1,.2,.1),.6,.15,B,4)
        s.two((1.5,.95,-.95),(1,.15,-.8),.55,.16,'#3a4350',4).two((1.5,.95,.95),(1,.15,.8),.55,.16,'#3a4350',4)
        h=Raw(); h.two((.17,3.12,-1.69),(.0,-1,-.62),.55,.085,'#ffe6bf',4)
        k=Slab('gloss'); [k.add(b,A(q*.17,3.36,-1.8),A(q,0,0),A(0,1,0),A(0,0,-1),[(-.08,.02),(.02,.07),(.1,.02),(.04,-.05)],.035,INK,.05) for q in (1,-1)]
        lf=Raw(); lf.shard((.02,4.66,-.3),(.1,1,0),.3,.05,'#5b3a14',4).shard((.05,4.72,-.3),(1,.35,0),.62,.13,'#2fae2a',4,.45,.45); lf.thin=.7
        o=[v,w,s,h,k,lf]
    if n=='GattinoCactusini':
        pot,b,hd=ps[0],ps[2],ps[4]; Y='#ffe9a8'
        s=Raw(); [s.shard((S(a)*.95,y,C(a)*.95),(S(a),.3,C(a)),.5,.1,Y,4) for y,an in ((2.5,(135,165,195,225,15,345,45,315)),(1.9,(165,195,15,345))) for a in an]; s.two((2.0,2.55,-.05),(1,.15,0),.6,.11,Y,4).two((1.7,3.65,-.08),(.15,1,0),.7,.13,Y,4).two((2.0,3.15,-.05),(1,.4,0),.55,.11,Y,4)
        k=Raw(); [k.shard((0,4.6-.32*i,-.05+.22*i),(0,1-.25*i,.5+.2*i),.75-.07*i,.15,'#1f8a3a',4) for i in range(3)]; k.two((.72,3.6,-.2),(1,-.2,.1),.55,.14,'#7a2f10',4).two((.72,3.92,-.05),(1,.15,.2),.5,.13,'#7a2f10',4)
        e=Raw(); e.two((.47,4.3,-.12),(.2,1,.02),1.0,.36,'#b0622a',4,0,1); e2=Raw(); e2.two((.47,4.34,-.3),(.21,1,.1),.72,.23,'#3a1206',4,0,1)
        f=Raw(); f.two((.17,3.56,-1.13),(.04,-1,-.2),.46,.08,'#fff2d8',4)
        v=Veins(b,g); [v.line([(S(a)*1.2,1.55,C(a)*1.2),(S(a)*1.2,2.2,C(a)*1.2),(S(a)*1.1,2.9,C(a)*1.1)],.045) for a in (150,180,210,0,30,330)]; v.line([(1.72,3.4,-.6),(1.72,2.9,-.6),(1.62,2.55,-.6)],.04,mir=True)
        u=Veins(pot,g); [u.line([(S(a)*1.2,.95,C(a)*1.2),(S(a+18)*1.2,.55,C(a+18)*1.2),(S(a+36)*1.2,.95,C(a+36)*1.2)],.05) for a in range(-18,342,45)]
        w=Veins(hd,g); w.line([(0,4.66,-.6),(0,4.28,-.98)],.055).line([(.22,4.6,-.6),(.15,4.3,-.95)],.04,mir=True)
        x=Veins(hd,'#3a1206','gloss'); x.line([(.95,3.86,-.5),(.6,3.78,-.95)],.05,mir=True).line([(.92,3.64,-.5),(.58,3.62,-.9)],.05,mir=True)
        o=[s,k,e,e2,f,v,u,w,x,crystals(g,[(S(a)*1.09,1.38,C(a)*1.09,S(a)*.3,1,C(a)*.3,l) for a,l in ((125,.62),(235,.55),(55,.6),(305,.6))])]
    if n=='PinguinoGelatoni':
        cone,ic,b=ps[0],ps[1],ps[2]; N='#10245c'
        s=Raw(); [s.shard((x,5.3-abs(x)*.4,-.1+.1*i),(x*1.6,1,.55),.95-1.2*abs(x),.14,N,4) for i,x in enumerate((0,.22,-.22))]; [s.shard((0,4.95-.5*i,.42+.13*i),(0,.6,.9),.7,.17,N,4) for i in range(3)]
        [s.two((x,y,.05),(1,.45-.2*i,.35),l,.18,N,4) for i,(x,y,l) in enumerate(((.68,4.4,.95),(.95,3.9,.8),(1.05,3.4,.7)))]
        v=Veins(b,g); v.line([(0,4.2,-1),(0,3.8,-1.1),(0,3.3,-1.1)],.06).line([(.36,4.05,-.9),(.24,3.78,-1.0),(.0,3.62,-1.1)],.05,mir=True).line([(.4,3.62,-.9),(.24,3.42,-1.0),(.0,3.3,-1.1)],.05,mir=True).line([(1.2,3.85,-.35),(1.25,3.5,-.4),(1.2,3.15,-.4)],.045,mir=True)
        cs=Raw(); cs.shard((-.72,3.3,-.8),(.25,1,-.25),.6,.05,'#3f8a22',4); cs.thin=.7
        u=Veins(cone,g); [u.line([(S(a)*1.1,1.6,C(a)*1.1),(S(a+14)*1.0,1.22,C(a+14)*1.0),(S(a-6)*.8,.84,C(a-6)*.8),(S(a+6)*.7,.46,C(a+6)*.7)],.05) for a in range(0,360,45)]
        o=[s,v,u,cs,crystals(g,[(S(a)*1.05,2.6,C(a)*1.05,S(a)*.6,1,C(a)*.6,l) for a,l in ((148,.95),(318,1.35),(0,1.05))])]
    if n=='KrabbinoPizzarello': 
        s=Raw(); [s.two((1.35-.25*i,2.25,.9+.22*i),(1-.25*i,.7,.5+.2*i),.55,.13,'#6e0c14',4) for i in range(3)]; s.two((2.2,2.2,-1.7),(1,.3,0),.4,.12,'#6e0c14',4).two((2.0,1.5,-1.4),(1,.2,.2),.4,.12,'#6e0c14',4); r=Raw('glow'); [r.shard((S(a)*1.68,1.98-.12*C(a)*-1,.18+C(a)*1.68),(S(a)*.12,-1,C(a)*.12),.55,.1,'#ffb01f',4) for a in (150,200,235,100,300,20)]; o=[s,r]
    if n=='PolpettoBurgerini':
        r=Raw('glow')
        for i in range(8):
            a=i*45+22.5
            for q,y,w,l in ((1.3,1.2,2,.13),(1.7,.72,6,.11),(2.08,.44,14,.09),(2.42,.42,25,.07)): r.shard((S(a+w)*q,y,C(a+w)*q),(S(a)*.3,1,C(a)*.3),l,l,g,5)
        s=Raw(); s.two((.6,4.55,-.3),(.6,1,-.1),1.0,.2,'#2a0f5e',5).two((1.0,4.3,.2),(1,.7,.2),.8,.17,'#2a0f5e',5); o=[r,s]
    if n=='AnatraAvocadini': 
        s=Raw(); [s.shard((0,4.3-.1*i,-.35+.28*i),(0,1,.6+.3*i),.6-.08*i,.13,'#0a5a3a',4) for i in range(3)]; [s.two((1.3,2.1-.4*i,.3+.12*i),(1,-.35-.2*i,.3),.65,.17,'#163a14',4) for i in range(3)]; r=Raw('glow'); [r.shard((S(a)*.72,1.62+C(a)*.76,-1.28+.12*abs(S(a))),(S(a),C(a),-.35),.26,.075,g,4) for a in range(0,360,45)]; o=[s,r]
    if n=='RobottoLavatrice': 
        r=Raw('glow'); [r.shard((S(a)*.62,1.82+C(a)*.62,-1.12),(-C(a),S(a),0),.5,.05,'#ff2a2a',4) for a in range(0,360,45)]; s=Raw('metal'); [s.shard((0,3.35-.55*i,1.42),(0,.6,1),.6,.17,'#8b97a6',4) for i in range(4)]; s.two((1.3,3.2,.4),(1,.9,.1),.8,.2,'#8b97a6',4).two((1.3,2.7,.9),(1,.7,.4),.6,.17,'#8b97a6',4); o=[r,s]
    if n=='DiscolinoLamarini': o=[crystals(g,[(.75,3.0,.2,.6,1,0,.8),(-.7,3.0,.8,-.6,1,.1,.95),(.3,3.2,1.2,.1,1,.5,.8),(-.3,3.8,-.4,-.3,.8,.8,.6),(.3,4.3,-.5,.4,.8,.8,.55)])]
    if n=='TelevisioGufetto': 
        r=Raw('glow'); [r.two((.32+.2*i,2.2-.28*i,-1.05+.03*i),(.5,-1,0),.26,.07,g,4) for i in range(3)]; s=Raw(); [s.two((1.4,2.3-.35*i,.1+.15*i),(.8,-.8,.3),.7,.18,'#351708',4) for i in range(3)]; o=[r,s,crystals(g,[(.9,5.0,.5,.3,1,.3,.75),(-1.1,5.0,.4,-.4,1,.2,.6)])]
    if n=='DraghettoPepperoni': 
        r=Raw('glow'); [r.shard((0,1.05+.4*i,-1.0+.06*abs(i-2)),(0,.2,-1),.12,.13,'#ff7a1a',4) for i in range(5)]; s=Raw(); [s.shard((0,4.1-.55*i,.5+.22*i),(0,.8,.7),.75-.05*i,.17,'#3d0606',4) for i in range(5)]; o=[r,s]
    if n=='MuccaUfolini': 
        s=Raw('metal'); [s.shard((S(a)*2.2,1.35,C(a)*2.2),(S(a),.1,C(a)),.7,.2,'#3a3f66',4,0,.5) for a in range(18,378,36)]; r=Raw('glow'); [r.shard((S(a)*.5,.7,C(a)*.5),(S(a)*.25,-1,C(a)*.25),.6,.13,g,4) for a in range(0,360,72)]; o=[s,r]
    if n=='ReFormaggioSupremo': 
        s=Raw('metal'); 
        for i in range(8): a=i*45; s.shard((S(a)*.55,4.6,-C(a)*.55),(S(a)*.35,1,-C(a)*.35),.75 if i%2==0 else .5,.13,'#ffb414',4,0,.6)
        o=[s,crystals('#ff2e3f',[(1.2,1.8,.6,.5,1,.2,.7),(-1.3,1.8,-.6,-.4,1,-.2,.6),(-1.1,1.8,.8,-.4,1,.3,.85)])]
    return o
def recolor(sc,m):
    if not isinstance(sc,Sc): return
    sc.g=[(op,f,m.get(c,c),k) for op,f,c,k in sc.g]; sc.pt=[(f,m.get(c,c),a,b) for f,c,a,b in sc.pt]
def pet(n,fn):
    if n in brain.NEW:
        _,g,brow,pos,face,size,tilt=brain.NEW[n]; EYE[n]=(pos,face,size,tilt); ps,ex=fn(g); import detail; ns,dx=detail.add(n,[q for q in ps if isinstance(q,Sc)],g); ps=ps+ns; ex=ex+dx; body=[q for q in ps if isinstance(q,Sc)]; solidp=[q for q in body if q.mat not in('glass','glow')]
        plant(ex,solidp); clear_lines(dx,ex,solidp); ex=[x for x in ex if len(x.T)]; return body+[x for e in ps if isinstance(e,Eye) for x in geyes(e,g,brow,solidp,n)]+ex
    ps=fn(); out=[]
    nocut=lambda q: (setattr(q,'g',[g for g in q.g if g[0]>0]),setattr(q,'pt',[]))
    if n=='CapybarelloTosterino': nocut(ps[3]); bf=ps[2].g[0][1]; ps[2].pt=[(lambda p: bf(np.stack([p[:,0],p[:,1],np.full(len(p),.55,'f4')],1))+.13,ps[2].pt[0][1],.02,0)]; g=[g for i,g in enumerate(ps[0].g) if i!=2]; ps[0].g=[(o,RB((0,2.2,.54),(1.12,.5,.38),.12),c,k) if o<0 and abs(float(f(A(0,2.2,.6)[None])[0]))>.1 and float(f(A(0,2.2,-.42)[None])[0])>0 else (o,f,c,k) for o,f,c,k in g]; ps[4].g=ps[4].g[:1]
    if n=='GattinoCactusini': nocut(ps[4]); nocut(ps[5]); ps[4].g=ps[4].g[:5]; ps[0].pt=[]
    if n=='PinguinoGelatoni': ps[0].g[0]=(1,CY((0,1.05,0),.6,1.05,.12,None,1.08),'#dd9340',.02); ps[0].g[1]=(1,CY((0,1.97,0),1.17,.14,.07),'#c97a2c',.04); ps[4].g=ps[4].g[:1]; ps[5].g=[(1,TB([(.62,2.55,.95),(.8,3.3,1.3),(1.05,4.5,1.75)],[.17,.19,.17]),'#a8642a',0)]
    for s in ps:
        recolor(s,REC.get(n,{}))
        if isinstance(s,Eye): out+=geyes(s,*CFG[n],[q for q in ps if isinstance(q,Sc) and q.mat!='glass'],n)
        elif n=='GattinoCactusini' and s is ps[3]: pass          # tiny spines -> real spikes
        elif s.mat=='matte' and s.vox==.02: pass                  # whiskers
        else: out.append(s)
    import detail; ns,dx=detail.add(n,ps,CFG[n][0]); ps=ps+ns; out+=ns; ex=extras(n,ps)+dx; sp_=[q for q in ps if isinstance(q,Sc) and q.mat!='glass' and q in out]; plant(ex,sp_); clear_lines(dx,ex,sp_); ex=[x for x in ex if len(x.T)]; return out+ex
TW,TH=256,256
def sqstud(h,rd,shade):
    """grey tile with one SQUARE stud drawn in it (flat, texture only)"""
    y,x=np.mgrid[0:TH,0:TW]/TW; x=x-.5+.5/TW; y=y-.5+.5/TH; sm=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1)); box=lambda x,y: np.sqrt(np.maximum(np.abs(x)-h+rd,0)**2+np.maximum(np.abs(y)-h+rd,0)**2)+np.minimum(np.maximum(np.abs(x),np.abs(y))-h+rd,0)-rd
    d=box(x,y); v=np.full(x.shape,.74); v-=(1-sm(-.02,.09,box(x-.045,y+.06)))*shade; top=1-sm(-.008,.006,d); v=v*(1-top)+.86*top; rim=np.exp(-((d+.022)/.014)**2); side=np.where(np.abs(x)>np.abs(y),-np.sign(x)*.6,np.sign(y)*.9); return np.clip(v+rim*side*.17,0,1)
def studtex():
    if 'StudTile' in bpy.data.images: return bpy.data.images['StudTile']
    v=sqstud(.30,.055,.34)
    im=bpy.data.images.new('StudTile',TW,TH); im.colorspace_settings.name='Non-Color'; im.pixels=np.stack([v,v,v,np.ones_like(v)],-1).astype('f4').ravel().tolist(); im.filepath_raw=os.path.abspath('../out/StudTile.png'); im.file_format='PNG'; im.save(); im.pack(); return im
R_=dict(skin=(.55,0),fur=(.65,0),gloss=(.42,0),matte=(.7,0),metal=(.35,.55),glass=(.05,0),glow=(.5,0))
def material(kind):
    n='LP_'+kind
    if n in bpy.data.materials: return bpy.data.materials[n]
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=next(k for k in nt.nodes if k.type=='BSDF_PRINCIPLED'); r,me=R_[kind]; b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=0; b.inputs['Specular IOR Level'].default_value=0
    a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'
    if kind in('glow','glass'): nt.links.new(a.outputs[0],b.inputs['Base Color'])
    else:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=studtex(); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; ci=[i for i in mx.inputs if i.type=='RGBA']; nt.links.new(a.outputs[0],ci[0]); nt.links.new(t.outputs[0],ci[1]); nt.links.new([o for o in mx.outputs if o.type=='RGBA'][0],b.inputs['Base Color'])
    if kind=='glow': nt.links.new(a.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1.0
    if kind=='glass': b.inputs['Alpha'].default_value=.22
    return m
STUD=.4
vol=lambda P: float(np.einsum('ij,ij->i',P[:,0],np.cross(P[:,1],P[:,2])).sum()/6)
GAME_SCALE=1.6   # pets in the game are 1.6x bigger than the sculpt
LINE=.065   # black outline thickness, studs
def lowbvh(s):
    if not hasattr(s,'_bv'): s._bv=bvh(lowmesh(s)[0])
    return s._bv
def lowmesh(s,density=1.0):
    if not hasattr(s,'_low'): s._low=lowmesh_(s,density)
    return s._low
def symmetric(s,V):
    p=V[::max(1,len(V)//1500)]; m=p*A(-1,1,1); return abs(np.abs(s.field(m)).max())<.02
def decimate(V,T,target,sym):
    """collapse to facets; symmetric sculptures are cut at x=0 and mirrored so both halves are identical"""
    import bmesh
    me=bpy.data.meshes.new('t'); me.from_pydata(V.tolist(),[],T.tolist()); bm=bmesh.new(); bm.from_mesh(me)
    if sym:
        bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],dist=1e-4,plane_co=(0,0,0),plane_no=(-1,0,0),clear_outer=True); target/=2
        for v in bm.verts:
            if abs(v.co.x)<2e-3: v.co.x=0
        bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.to_mesh(me)
    n=len(bm.faces); bm.free(); o=bpy.data.objects.new('t',me); bpy.context.scene.collection.objects.link(o); d=o.modifiers.new('d','DECIMATE'); d.ratio=min(1,target/max(n,1)); bpy.context.view_layer.update()
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); W=np.array([v.co[:] for v in e.vertices],'f4'); F=np.array([t.vertices[:] for t in e.loop_triangles]); bpy.data.objects.remove(o)
    if sym: W[np.abs(W[:,0])<.02,0]=0
    P=W[F]
    if sym: P=np.concatenate([P,(P*A(-1,1,1))[:,::-1]])
    a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1); return P[a>1e-7]
def split(P,f):
    """cut triangles along f=0 so a colour border is a clean line instead of a saw"""
    out=[]
    for _ in range(3):
        v=f(P.reshape(-1,3).astype('f4')).reshape(-1,3); ce=f(P.mean(1).astype('f4')); e=np.linalg.norm(P-np.roll(P,-1,1),axis=2).max(1); near=(np.abs(ce)<e*.55)&(e>.16)
        if not near.any(): break
        q=P[near]; k=np.linalg.norm(q-np.roll(q,-1,1),axis=2).argmax(1); i=np.arange(len(q)); a,b,c=q[i,k],q[i,(k+1)%3],q[i,(k+2)%3]; h=(a+b)/2; P=np.concatenate([P[~near],np.stack([a,h,c],1),np.stack([h,b,c],1)])
    v=f(P.reshape(-1,3).astype('f4')).reshape(-1,3); v=np.where(np.abs(v)<.004,.004*np.where(v.mean(1,keepdims=True)>0,1,-1),v); sg=v>0; mix=sg.any(1)&~sg.all(1); out=[P[~mix]]; N=[]
    for t,w in zip(P[mix],v[mix]):
        k=[i for i in range(3) if (w[i]>0)!=(w[(i+1)%3]>0 and w[(i+2)%3]>0 or (w[(i+1)%3]>0))and (w[i]>0)!=(w[(i+2)%3]>0)][0]; a,b,c=t[k],t[(k+1)%3],t[(k+2)%3]; wa,wb,wc=w[k],w[(k+1)%3],w[(k+2)%3]; x=a+(b-a)*wa/(wa-wb); y=a+(c-a)*wa/(wa-wc); N+=[(a,x,y),(x,b,c),(x,c,y)]
    return np.concatenate([P[~mix],np.array(N)]) if N else P
def tidy(P,lab):
    """merge coplanar same-colour triangles again"""
    import bmesh
    v,ix=np.unique(np.round(P.reshape(-1,3),4),axis=0,return_inverse=True); ix=ix.reshape(-1,3); bm=bmesh.new(); vs=[bm.verts.new(x) for x in v.tolist()]
    for t,l in zip(ix.tolist(),lab.tolist()):
        if len(set(t))==3:
            try: bm.faces.new([vs[i] for i in t]).material_index=l
            except ValueError: pass
    bm.normal_update(); bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(1.2),use_dissolve_boundaries=False,verts=bm.verts[:],edges=bm.edges[:],delimit={'MATERIAL'}); bmesh.ops.triangulate(bm,faces=bm.faces[:]); Q=np.array([[x.co[:] for x in f.verts] for f in bm.faces],'f4'); l=np.array([f.material_index for f in bm.faces]); bm.free(); a=np.linalg.norm(np.cross(Q[:,1]-Q[:,0],Q[:,2]-Q[:,0]),axis=1); return Q[a>1e-6],l[a>1e-6]
def lowmesh_(s,density=1.0):
    """-> triangle soup P[n,3,3], colour[n,3]"""
    if isinstance(s,(Veins,Slab)):
        P=np.array(s.V,'f4')[np.array(s.T)]; k,l=np.unique(np.round(np.array(s.K),5),axis=0,return_inverse=True); P,l=tidy(P,l.ravel()); return P,k[l].astype('f4')
    if isinstance(s,Raw): return np.array(s.V,'f4')[np.array(s.T)],np.array(s.K,'f4')
    s.vox=max(s.vox*1.5,.04) if s.vox>.024 else .032; s.shade=0
    V,T,_=s.mesh(); a=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1).sum()/2; s.sym=symmetric(s,V)
    P=decimate(V,T,int(np.clip(a*(30 if s.mat!='glass' else 6)*density*(1+1.2/(a+.4)),36,1000)),s.sym)
    if vol(P)<0: P=P[:,::-1]                     # faces must look outwards: Roblox culls backfaces
    ad=[(f,c) for op,f,c,k in s.g if op>0]; cols=list(dict.fromkeys([c for _,c in ad]+[c for _,c,_,_ in s.pt])); base=list(dict.fromkeys(c for _,c in ad))
    grp={c:(lambda p,F=[f for f,k in ad if k==c]: np.minimum.reduce([f(p) for f in F])) for c in base}
    if len(base)>1:
        for c in base[1:]: P=split(P,lambda p,c=c: grp[c](p)-np.minimum.reduce([grp[k](p) for k in base if k!=c]))
    for f,c,_,_ in s.pt: P=split(P,f)
    q=P.mean(1).astype('f4'); lab=np.array([cols.index(c) for c in base])[np.stack([grp[c](q) for c in base]).argmin(0)]
    for f,c,_,_ in s.pt: lab=np.where(f(q)<0,cols.index(c),lab)
    if len(cols)>1: P,lab=tidy(P,lab)
    return P,np.stack([hexc(c) for c in cols])[lab]
def finish(P,col,kind,plain=False):
    n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    if kind not in('glow','glass'): 
        j=((np.abs(np.sin(np.round(n*A(1,1,1)*[[1,1,1]],1)@A(12.9,78.2,37.7)*[1])*43758.5)%1)-.5)*.0; col=np.clip(col*(1+j[:,None])*(1.0+.12*n[:,1:2]),0,1)
    ax=np.abs(n).argmax(1); uv=np.empty((len(P),3,2),'f4')
    for a,(u,v) in enumerate(((2,1),(0,2),(0,1))): m=ax==a; uv[m]=P[m][:,:,[u,v]]/STUD
    if plain: uv[:]=.5       # spikes, eyes: flat centre of the stud tile, no cropped studs
    return n,col,uv
def grade(P,c,y0,H):
    """deep colour that sinks into the dark towards the feet"""
    y=(P.mean(1)[:,1]-y0)/(H-y0); l=c.mean(1,keepdims=True); c=np.clip(l+(c-l)*1.18,0,1); f=.42+.78*np.clip(y*1.25,0,1)**.8; return np.clip(c*f[:,None]*A(1,1,1),0,1)
def hull(P,t):
    """inverted hull of a crisp part: welded, pushed out with mitred corners, flipped"""
    v,ix=np.unique(np.round(P.reshape(-1,3),4),axis=0,return_inverse=True); ix=ix.reshape(-1,3); fn=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-9; n=np.zeros_like(v)
    for k in range(3): np.add.at(n,ix[:,k],fn)
    n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-6; d=np.ones(len(v))
    for k in range(3): np.minimum.at(d,ix[:,k],(fn*n[ix[:,k]]).sum(1))
    return (v+n*(t/np.clip(d,.72,1))[:,None])[ix][:,::-1]
def sdfhull(s,t):
    """outline of a sculpted part = its own offset surface: watertight, even thickness"""
    f0=Sc.field; h=Sc('glow',max(s.vox,.05)); h.g=[g for g in s.g if g[0]>0]; h.shade=0; h.field=lambda p: Sc.field(h,p)-t; V,T,_=h.mesh()
    P=decimate(V,T,max(60,len(s._low[0])*.7),getattr(s,'sym',False)); return P if vol(P)<0 else P[:,::-1]
def tube(p,closed,rad):
    m=len(p); t=(np.roll(p,-1,0)-np.roll(p,1,0)) if closed else np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True)+1e-9; u=np.cross(t[0],(0,0,1) if abs(t[0][2])<.9 else (1,0,0)); R=[]; ring=[]
    for i in range(m): u=u-t[i]*(u@t[i]); u/=np.linalg.norm(u)+1e-9; w=np.cross(t[i],u); ring.append([p[i]+(u*math.cos(k*math.pi/2)+w*math.sin(k*math.pi/2))*rad for k in range(4)])
    for i in range(m if closed else m-1):
        a,b=ring[i],ring[(i+1)%m]; o=min(range(4),key=lambda q:np.linalg.norm(b[q]-a[0])) if closed and i==m-1 else 0
        for k in range(4): l=(k+1)%4; R+=[(a[k],a[l],b[(l+o)%4]),(a[k],b[(l+o)%4],b[(k+o)%4])]
    return R
def rdp(p,e):
    if len(p)<3: return p
    a,b=p[0],p[-1]; d=b-a; L_=np.linalg.norm(d); h=np.linalg.norm(p-a,axis=1) if L_<1e-6 else np.linalg.norm(np.cross(p-a,d/L_),axis=1); i=int(h.argmax()); return np.concatenate([rdp(p[:i+1],e)[:-1],rdp(p[i:],e)]) if h[i]>e else np.array([a,b])
def seams(ps,rad=.034):
    """one continuous ink line along every curve where two parts meet. ps=[(P,is_crisp)]"""
    B=[bvh(P) for P,_ in ps]; R=[]
    def hit(S0,S1,T):
        e1=T[:,1]-T[:,0]; e2=T[:,2]-T[:,0]; d=S1-S0; h=np.cross(d,e2); a=(e1*h).sum(1); a=np.where(np.abs(a)<1e-12,1e-12,a); q=S0-T[:,0]; u=(q*h).sum(1)/a; c=np.cross(q,e1); v=(d*c).sum(1)/a; t=(e2*c).sum(1)/a; z=1e-6; return (u>=-z)&(v>=-z)&(u+v<=1+z)&(t>=-z)&(t<=1+z),S0+d*t[:,None]
    for i in range(len(ps)):
        for j in range(i+1,len(ps)):
            o=np.array(B[i].overlap(B[j]))
            if not len(o): continue
            a,b=ps[i][0][o[:,0]].astype(float),ps[j][0][o[:,1]].astype(float); H=[hit(a[:,k],a[:,(k+1)%3],b) for k in range(3)]+[hit(b[:,k],b[:,(k+1)%3],a) for k in range(3)]; ok=np.stack([h[0] for h in H],1); X=np.stack([h[1] for h in H],1); E=[]
            for q in np.where(ok.sum(1)>=2)[0]:
                x=X[q][ok[q]]; D=np.linalg.norm(x[:,None]-x[None],axis=2); u,v=np.unravel_index(D.argmax(),D.shape)
                if D[u,v]>1e-4: E.append((x[u],x[v]))
            if not E: continue
            _,ix=np.unique(np.round(np.array(E).reshape(-1,3)/.004),axis=0,return_inverse=True); ix=ix.ravel(); m=np.zeros((ix.max()+1,3)); np.add.at(m,ix,np.array(E).reshape(-1,3)); m/=np.bincount(ix)[:,None]; adj={}
            for u,v in ix.reshape(-1,2):
                if u!=v: adj.setdefault(u,set()).add(v); adj.setdefault(v,set()).add(u)
            ends=[k for k in adj if len(adj[k])!=2]+list(adj)
            for st in ends:
                while adj[st]:
                    ch=[st]; cur=st
                    while adj[cur]: nx=next(iter(adj[cur])); adj[cur].discard(nx); adj[nx].discard(cur); ch.append(nx); cur=nx
                    p=m[ch]; closed=ch[0]==ch[-1] or np.linalg.norm(p[0]-p[-1])<.03; L_=np.linalg.norm(np.diff(p,axis=0),axis=1).sum()
                    if L_<.2: continue
                    crisp=ps[i][1] or ps[j][1]
                    if not crisp:
                        k=max(5,int(L_/.05)); g=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]); p=np.stack([np.interp(np.linspace(0,L_,k),g,p[:,c]) for c in range(3)],1)
                        for _ in range(12):
                            if closed: p=p[:-1]; p=.5*p+.25*(np.roll(p,1,0)+np.roll(p,-1,0)); p=np.concatenate([p,p[:1]])
                            else: p[1:-1]=.5*p[1:-1]+.25*(p[2:]+p[:-2])
                    p=rdp(p,.02 if crisp else .012); 
                    if closed and len(p)>3: p=p[:-1]
                    if len(p)>1: R+=tube(p,closed and len(p)>2,rad)
    return np.array(R) if R else np.zeros((0,3,3))
def linemat():
    if 'LP_line' in bpy.data.materials: return bpy.data.materials['LP_line']
    m=bpy.data.materials.new('LP_line'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); g=nt.nodes.new('ShaderNodeNewGeometry'); t=nt.nodes.new('ShaderNodeBsdfTransparent'); e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(.004,.003,.006,1); lp=nt.nodes.new('ShaderNodeLightPath'); mx=nt.nodes.new('ShaderNodeMixShader'); mt=nt.nodes.new('ShaderNodeMath'); mt.operation='SUBTRACT'; mt.use_clamp=True
    nt.links.new(lp.outputs['Is Camera Ray'],mt.inputs[0]); nt.links.new(g.outputs['Backfacing'],mt.inputs[1]); nt.links.new(mt.outputs[0],mx.inputs[0]); nt.links.new(t.outputs[0],mx.inputs[1]); nt.links.new(e.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],o.inputs[0]); return m
LAST=[]
def build(name,parts,col=None,density=1.0):
    col=col or bpy.context.scene.collection; root=bpy.data.objects.new(name,None); col.objects.link(root); G={}; tri=0; hl=[]; raw=[(s,)+lowmesh(s,density) for s in parts]
    LAST.clear(); y0=min(float(P[:,:,1].min()) for _,P,_ in raw); H=max(float(P[:,:,1].max()) for _,P,_ in raw)
    for s,P,c in raw:
        k={'glow':'_Neon','glass':'_Glass'}.get(s.mat,'_Body'); _,c,uv=finish(P,c,s.mat,isinstance(s,Raw))
        if k=='_Body': c=grade(P,c,y0,H)
        oth=[q for q,_,_ in raw if q is not s and isinstance(q,Sc) and q.mat!='glass']
        def seen(P):
            if not oth or not len(P): return np.ones(len(P),bool)
            pts=np.concatenate([P,P.mean(1,keepdims=True)],1).astype('f4'); return ~np.logical_or.reduce([(q.field(pts.reshape(-1,3)).reshape(-1,4)<-.05).all(1) for q in oth])
        kp=seen(P); P,c,uv=P[kp],c[kp],uv[kp]; nh=len(hl)
        ink=getattr(s,'ink',.8 if k=='_Neon' else 1)
        if k=='_Glass' or not ink or not len(P): pass
        elif isinstance(s,Veins): hl.append(tidy(np.array(s.B),np.zeros(len(s.B),int))[0])
        elif isinstance(s,Raw): hl.append(hull(P,LINE*ink*getattr(s,'thin',1)))
        else: hl.append(sdfhull(s,LINE*ink*getattr(s,'thin',1)*float(np.clip(np.ptp(P.reshape(-1,3),axis=0).max()/.9,.4,1))))
        hl[nh:]=[h[seen(h)] for h in hl[nh:]]; LAST.append((s,k,P,hl[nh] if len(hl)>nh else None))
        G.setdefault(k,[]).append((P,c,uv))
    hl.append(seams([(P,isinstance(s,Raw)) for s,P,_ in raw if s.mat!='glass' and not isinstance(s,(Veins,Slab))])); hp=np.concatenate(hl); G['_Outline']=[(hp,np.zeros((len(hp),3)),np.zeros((len(hp),3,2)))]
    for k,L_ in G.items():
        P,c,uv=[np.concatenate([x[i] for x in L_]) for i in range(3)]; tri+=len(P); W=np.stack([P[:,:,0],-P[:,:,2],P[:,:,1]],-1).reshape(-1,3)
        me=bpy.data.meshes.new(name+k); me.from_pydata(W.tolist(),[],np.arange(len(W)).reshape(-1,3).tolist()); a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); a.data.foreach_set('color',np.concatenate([np.repeat(c,3,0),np.ones((len(W),1))],1).astype('f4').ravel()); u=me.uv_layers.new(name='UV'); u.data.foreach_set('uv',uv.reshape(-1,2).astype('f4').ravel())
        me.materials.append(linemat() if k=='_Outline' else material({'_Neon':'glow','_Glass':'glass'}.get(k,'gloss'))); o=bpy.data.objects.new(name+k,me); o.parent=root; col.objects.link(o)
    root['h']=H; root['w']=max(float(np.ptp(P[:,:,0])) for _,P,_ in raw); root['tris']=tri; return root
def floortex():
    """tile for floors: one flat SQUARE stud drawn in the texture"""
    if 'FloorTile' in bpy.data.images: return bpy.data.images['FloorTile']
    v=sqstud(.32,.05,.32)
    im=bpy.data.images.new('FloorTile',TW,TH); im.colorspace_settings.name='Non-Color'; im.pixels=np.stack([v,v,v,np.ones_like(v)],-1).astype('f4').ravel().tolist(); im.filepath_raw=os.path.abspath('../out/FloorTile.png'); im.file_format='PNG'; im.save(); im.pack(); return im
def floor(col='#1c7a2b',tile=1.0,size=80):
    m=bpy.data.materials.new('floor'); m.use_nodes=True; nt=m.node_tree; b=next(k for k in nt.nodes if k.type=='BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=.9; b.inputs['Specular IOR Level'].default_value=0
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=floortex(); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; ci=[i for i in mx.inputs if i.type=='RGBA']; ci[0].default_value=(*hexc(col),1); nt.links.new(t.outputs[0],ci[1]); nt.links.new([o for o in mx.outputs if o.type=='RGBA'][0],b.inputs['Base Color'])
    me=bpy.data.meshes.new('floor'); q=size; me.from_pydata([(-q,-q,0),(q,-q,0),(q,q,0),(-q,q,0)],[],[(0,1,2,3)]); u=me.uv_layers.new(name='UV'); u.data.foreach_set('uv',[c*q/tile for c in (-1,-1,1,-1,1,1,-1,1)]); me.materials.append(m); o=bpy.data.objects.new('floor',me); bpy.context.scene.collection.objects.link(o)
def backdrop(top='#1d6fd8',low='#9fdcff',y=20):
    m=bpy.data.materials.new('sky'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.new('ShaderNodeEmission'); r=nt.nodes.new('ShaderNodeValToRGB'); t=nt.nodes.new('ShaderNodeTexCoord'); x=nt.nodes.new('ShaderNodeSeparateXYZ'); r.color_ramp.elements[0].color=(*hexc(low),1); r.color_ramp.elements[1].color=(*hexc(top),1); r.color_ramp.elements[1].position=.55
    nt.links.new(t.outputs['Generated'],x.inputs[0]); nt.links.new(x.outputs[2],r.inputs[0]); nt.links.new(r.outputs[0],e.inputs[0]); nt.links.new(e.outputs[0],o.inputs[0]); me=bpy.data.meshes.new('sky'); me.from_pydata([(-60,y,-1),(60,y,-1),(60,y,30),(-60,y,30)],[],[(0,1,2,3)]); me.materials.append(m); ob=bpy.data.objects.new('sky',me); ob.visible_shadow=False; ob.visible_diffuse=False; ob.visible_glossy=False; bpy.context.scene.collection.objects.link(ob)
def bn(ob): import re; return re.sub(r"\.\d+$","",ob.data.name if ob.type=="MESH" else ob.name)
def shoot(out,bloom=.9):
    """beauty render + cheap neon-only pass -> bloom (what Roblox does with Neon + BloomEffect)"""
    from PIL import Image; from scipy.ndimage import gaussian_filter as gf
    s=bpy.context.scene; out=os.path.abspath(out); s.view_settings.view_transform='Standard'; s.view_settings.look='None'; s.view_settings.exposure=-.35; s.render.resolution_percentage=int(os.environ.get('PCT',100)); s.render.filepath=out; bpy.ops.render.render(write_still=True)
    blk=bpy.data.materials.new('blk'); blk.use_nodes=True; nt=blk.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(0,0,0,1); nt.links.new(e.outputs[0],o.inputs[0])
    for ob in bpy.data.objects:
        if ob.type=="LIGHT" or bn(ob).endswith(("_Outline","_Glass")): ob.hide_render=True
        elif ob.type=="MESH" and not bn(ob).endswith("_Neon"): ob.data.materials.clear(); ob.data.materials.append(blk)
    s.world=None; s.cycles.samples=4; s.cycles.use_denoising=False; s.cycles.max_bounces=0; s.render.resolution_percentage//=2; s.view_settings.exposure=0; s.render.filepath=out+'_n.png'; bpy.ops.render.render(write_still=True)
    im=np.asarray(Image.open(out).convert('RGB'),'f4')/255; g=np.asarray(Image.open(out+'_n.png').convert('RGB').resize((im.shape[1],im.shape[0]),2),'f4')/255; os.remove(out+'_n.png'); k=im.shape[1]/1500
    b=sum(w*gf(g,(q*k,q*k,0)) for q,w in ((3,.22),(10,.42),(30,.62))); im=1-(1-im)*(1-np.clip(b*bloom,0,1)); im=np.clip(im+.10*g*g.max(-1,keepdims=True)**2,0,1); Image.fromarray((im*255).astype('u1')).save(out)
def scene(names,out,w=1500,h=760,turn=None,samples=int(os.environ.get('SPP',12))):
    import rend; bpy.ops.wm.read_factory_settings(use_empty=True); t=time.time()
    if turn: names=[names[0]]*len(turn)
    n=len(names); r=None
    for i,(k,f) in enumerate(names):
        if turn and r:
            r0=r; r=bpy.data.objects.new(k+str(i),None); bpy.context.scene.collection.objects.link(r)
            for c in r0.children: o=bpy.data.objects.new('v%d%s'%(i,c.name[c.name.rindex('_'):].split('.')[0]),c.data); o.parent=r; bpy.context.scene.collection.objects.link(o)
        else: r=build(k,pet(k,f)); print(k,r['tris'],round(r['h'],2),round(time.time()-t,1),flush=True)
        k_=min(1,4.5/max(r.get('w',1),1e-3)) if not turn else k_ if i else min(1,5.0/r['w'],5.0/max(r['w'],1)); r.scale=(k_,)*3; r.location=((i-(n-1)/2)*5.6,0,.26); r.rotation_euler=(0,0,math.radians(180+(turn[i] if turn else [22,-8,-24][i%3])))
    rend.studio(w,h,(0,-19,6.0),80,47,samples,ground='#14661f')
    for l,e in zip([o.data for o in bpy.data.objects if o.type=='LIGHT'],(4200,1000,700)): l.energy=e; l.specular_factor=0
    bpy.data.objects.remove(bpy.data.objects['g']); floor(); backdrop(); shoot(out)
if __name__=='__main__':
    q=sys.argv[2:]; L_=[x for x in pets3.PETS[:3]+brain.PETS if any(k in x[0] for k in q)]
    if sys.argv[1].startswith('turn_'): scene(L_[:1],f'../out/{sys.argv[1]}.png',turn=[35,90,180])
    else: scene(L_,f'../out/{sys.argv[1]}.png')
