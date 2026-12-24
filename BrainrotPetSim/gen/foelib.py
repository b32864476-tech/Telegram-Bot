"""Bodies of the 300 enemies (gen/foes300.py). Game axes: x to the side, y up, z to the front; about 9 high.
A creature is a set of limbs (Body Head Tail FL FR BL BR WL WR), every limb a Soup of triangles, and the joints they turn around."""
import math,random,zlib,numpy as np
from scipy.spatial import ConvexHull
import pack
A=np.array; S=lambda d:math.sin(math.radians(d)); C=lambda d:math.cos(math.radians(d))
INKY='#1a0f1c'; IV='#f3e6c4'; GOLD='#e8a51c'; IRON='#565e70'; WHITE='#fffaf0'
def hexc(h): h=h.lstrip('#'); return A([(int(h[i:i+2],16)/255)**2.2 for i in(0,2,4)])
def hx(c): return '#%02x%02x%02x'%tuple(int(round(255*min(max(v,0),1)**(1/2.2))) for v in c)
def mix(a,b,k): return hx(hexc(a)*(1-k)+hexc(b)*k)
def dim(a,k): return hx(hexc(a)*k)
def nz(v): v=np.asarray(v,float); return v/(np.linalg.norm(v)+1e-12)
def rot(x,y,z):
    a,b,c=map(math.radians,(x,y,z)); X=A([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); Y=A([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]); Z=A([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]]); return X@Y@Z
SH=(.86,1.,1.16,.93,1.08)
def solid(T,col,mid): T=A(T,float); n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); f=((T.mean(1)-mid)*n).sum(1)<0; T[f]=T[f][:,::-1]; return T,A(col,float)
class Soup:
    def __init__(s): s.L={'Body':[],'Neon':[]}
    def hull(s,P,col,neon=False,var=.05):
        P=A(P,float); h=ConvexHull(P,qhull_options='QJ Pp'); T=P[h.simplices].copy(); N=h.equations[:,:3]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); f=(n*N).sum(1)<0; T[f]=T[f][:,::-1]
        c=np.tile(hexc(col),(len(T),1))
        if not neon: r=random.Random(len(P)*7+int(abs(P.sum())*13)%9973); m={}; c=c*A([m.setdefault(tuple(q),1+r.uniform(-var,var)) for q in np.round(N,1)])[:,None]
        s.L['Neon' if neon else 'Body'].append((T,np.clip(c,0,1))); return s
    def box(s,at,sz,col,r=(0,0,0),bev=.15,neon=False,var=.04):
        x,y,z=[q/2 for q in sz]; b=min(bev,min(sz)*.3); P=[(a*(x-i*b),e*(y-j*b),f*(z-l*b)) for a in(1,-1) for e in(1,-1) for f in(1,-1) for i,j,l in((0,1,1),(1,0,1),(1,1,0))]; return s.hull(A(P)@rot(*r).T+A(at),col,neon,var)
    def ball(s,at,r,col,sq=(1,1,1),n=24,neon=False,low=None,var=.045):
        g=math.pi*(3-5**.5); i=np.arange(n); y=1-2*(i+.5)/n; w=np.sqrt(1-y*y); P=np.stack([w*np.cos(g*i),y,w*np.sin(g*i)],1)*A(sq)*r+A(at)
        if low is not None: P[:,1]=np.maximum(P[:,1],low)
        return s.hull(P,col,neon,var)
    def rod(s,a,b,r,col,r1=None,n=7,neon=False):
        a,b=A(a,float),A(b,float); d=nz(b-a); u=nz(np.cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0))); v=np.cross(d,u); r1=r if r1 is None else r1
        return s.hull([p+(u*C(360*i/n)+v*S(360*i/n))*q for p,q in((a,r),(b,max(r1,.02))) for i in range(n)],col,neon)
    def path(s,P,r,col,r1=None,n=7,neon=False):
        k=len(P)-1; r1=r if r1 is None else r1
        for i in range(k): s.rod(P[i],A(P[i+1],float)+(A(P[i+1],float)-A(P[i],float))*.05,r+(r1-r)*i/k,col,r+(r1-r)*(i+1)/k,n,neon)
        return s
    def ring(s,at,R,r,col,n=12,up=(0,1,0),neon=False,sq=(1,1)):
        w=nz(up); u=nz(np.cross(w,(0,0,1) if abs(w[2])<.9 else (1,0,0))); v=np.cross(w,u); P=[A(at)+u*C(360*i/n)*R*sq[0]+v*S(360*i/n)*R*sq[1] for i in range(n+1)]; return s.path(P,r,col,n=5,neon=neon)
    def horn(s,p,d,l,r,col,n=6,bend=(0,0,0),tip=None,neon=False):   # thick at the bottom, round, bent: never a flat splinter
        p,d,b=A(p,float),nz(d),A(bend,float); a=p+d*l*.5+b*l*.25; e=p+d*l+b*l; s.rod(p,a+(a-p)*.04,r,col,r*.62,n,neon); return s.rod(a,e,r*.62,tip or mix(col,'#ffffff',.18),.03,n,neon)
    def gem(s,p,d,l,r,col,neon=False): p,d=A(p,float),nz(d); s.rod(p,p+d*l*.62,r*.72,col,r,5,neon); return s.rod(p+d*l*.62,p+d*l,r,mix(col,'#ffffff',.25) if not neon else col,.03,5,neon)
    def blade(s,p,n,d,w,L,col,tip,kind='fur',h=.12,lift=.2):          # one lock of fur, scale or feather that lies on the skin
        p=A(p,float); n=nz(n); d=nz(A(d,float)-n*(A(d,float)@n)); x=np.cross(n,d); P=lambda a,b,c:p+x*a*w+d*b*L+n*c; r0,r1,r2=P(-.42,0,-.05),P(.42,0,-.05),P(0,0,h*.6)
        if kind=='feather':
            m0,m1,r3=P(-.5,.6,lift*.6),P(.5,.6,lift*.6),P(0,.6,lift*.6+h); t0,t1,t=P(-.3,.9,lift),P(.3,.9,lift),P(0,1.06,lift)
            T=[(r0,r2,r3),(r0,r3,m0),(r2,r1,m1),(r2,m1,r3),(m0,r3,t0),(r3,t,t0),(r3,m1,t1),(r3,t1,t),(r0,m0,m1),(r0,m1,r1),(m0,t0,t1),(m0,t1,m1),(t0,t,t1)]; K=[col*.94]*2+[col*1.05]*2+[tip*.95]*2+[tip*1.05]*2+[col*.6]*5
        else:
            k=.3 if kind=='fur' else .5; m0,m1,r3=P(-.5,k,lift*.55),P(.5,k,lift*.55),P(0,k,lift*.55+h); t=P(0,1,lift)
            T=[(r0,r2,r3),(r0,r3,m0),(r2,r1,m1),(r2,m1,r3),(m0,r3,t),(r3,m1,t),(r0,m0,m1),(r0,m1,r1),(m0,t,m1)]; K=[col*.93]*2+[col*1.06]*2+[tip*.95,tip*1.08]+[col*.6]*3
        T,K=solid(T,K,p+d*L*.45+n*lift*.4); s.L['Body'].append((T,np.clip(K,0,1))); return s
    def lock(s,p,d,up,L,w,th,col,tip,bend=.25):                        # one fat lock of a mane
        p=A(p,float); d=nz(d); x=nz(np.cross(d,up)); u=np.cross(x,d); R=[];T=[];K=[]
        for q,k in((-.1,.5),(.4,1),(.72,.75)): c=p+d*L*q+u*bend*L*q*q; R.append([c+x*w*k*.5,c+u*th*k*.5,c-x*w*k*.5,c-u*th*k*.5])
        e=p+d*L+u*bend*L
        for a in range(2):
            for i in range(4): j=(i+1)%4; z=(1.08,1.08,.78,.78)[i]; T+=[(R[a][i],R[a][j],R[a+1][j]),(R[a][i],R[a+1][j],R[a+1][i])]; K+=[col*z]*2
        for i in range(4): T.append((R[2][i],R[2][(i+1)%4],e)); K.append(tip*(1.08,1.08,.78,.78)[i])
        T,K=solid(T,K,p+d*L*.42+u*bend*L*.12); s.L['Body'].append((T,np.clip(K,0,1))); return s
class Pal:   # main, second, accent, eyes -> all the rest
    def __init__(s,t):
        s.c,s.c2,s.a,s.e=['#'+q for q in t.split()]; k=hexc(s.c)@A((.3,.59,.11)); s.c3=mix(s.c,'#fff0dc',.55) if k<.55 else mix(s.c2,'#ffffff',.5); s.dk=dim(s.c,.28) if k>.09 else dim(s.c,.5); s.tip=hx(np.clip(hexc(s.c)*1.3+A((.045,.04,.03)),0,1)) if k<.6 else mix(s.c,s.c2,.45); s.g=GOLD if hexc(s.a)@A((.3,.59,.11))<.5 or s.c2=='#e8a51c' else '#c9ced8'
class Foe:
    def __init__(s,o): s.o=o; s.l={}; s.J={}; s.hat=None; s.spine=[]; s.big=None; s.act='pig'
    def __call__(s,n,j=None):
        if n not in s.l: s.l[n]=Soup()
        if j is not None: s.J[n]=j
        return s.l[n]
    def layers(s):
        out=[]
        for n,m in s.l.items():
            if m.L['Body']: out.append(('Body@'+n,np.concatenate([t for t,_ in m.L['Body']]),np.concatenate([c for _,c in m.L['Body']])))
            if m.L['Neon']: out+=[('Neon@'+n,t,c) for _,t,c in pack.neon(np.concatenate([t for t,_ in m.L['Neon']]),np.concatenate([c for _,c in m.L['Neon']]))]
        return out
# ---------- skin: rows of locks on an egg. along 'z': an animal on four legs, from the head to the tail; 'y': one that stands, from the neck down
V=0   # a number of its own for every enemy: which eyes, mouth, straps it gets
FINE={'fur':(1.5,.66,1.12),'feather':(1.3,.8,.95),'scale':(1.3,.8,.88)}
def coat(m,c,R,col,tip,kind='fur',along='z',rows=7,w=1.,L=1.25,skip=None,span=112,dense=1.,front=48):
    if not kind: return
    a_,b_,d_=FINE[kind]; rows=int(math.ceil(rows*a_)); shut=along=='z' and R[0]<9; rows=int(rows)+int(shut); w*=b_; L*=d_; rnd=random.Random(V*31+rows*7+int(w*100))
    c,R=A(c,float),A(R,float); col,tip=hexc(col),hexc(tip)
    for i in range(rows):
        t=.9-(1.86 if shut else 1.68)*(i+.5)/rows; q=math.sqrt(1-t*t); per=2*math.pi*q*(R[0]+(R[1] if along=='z' else R[2]))/2
        n=max(int(per*(2*span/360 if along=='z' else 1)/(w*1.04)*dense),4)
        for j in range(n):
            if along=='z': a=(j-(n-1)/2)*2*span/max(n-1,1)+(i%2)*.5*2*span/n; u=A((S(a)*q,C(a)*q,t)); d=A((S(a)*.2+rnd.uniform(-.13,.13),-.16,-1.))
            else:
                a=360*(j+.5*(i%2))/n; a=(a+180)%360-180
                if abs(a)<front: continue
                u=A((S(a)*q,t,C(a)*q)); d=A((rnd.uniform(-.15,.15),-1.,rnd.uniform(-.15,.15)))
            p=c+u*R; nn=nz(u/R)
            if skip and skip(p,nn): continue
            v=SH[(i*3+j*2)%5]; big=rnd.random()<.2 and kind=='fur'
            m.blade(p-nn*.04,nn,d,w*(1.25 if big else rnd.uniform(.92,1.1)),L*(1.3 if big else rnd.uniform(.88,1.12)),col*v,np.clip(tip*v*(1.08 if big else 1),0,1),kind,.12,.32 if big else .2 if kind!='fur' else rnd.uniform(.14,.26))
def sleeve(m,P,R,col,tip,kind='fur',rows=5,w=.62,L=1.,low=None,skip=None):   # locks all around a leg, an arm, a neck: from P[0] to the end
    if not kind: return
    rnd=random.Random(V*7+rows*3+int(P[0][0]*10)); furry=kind=='fur'
    P=[A(p,float) for p in P]; seg=[np.linalg.norm(P[i+1]-P[i]) for i in range(len(P)-1)]; tot=sum(seg); col,tip=hexc(col),hexc(tip); lo=hexc(low) if low else col
    for i in range(rows):
        f=(i+.15)/rows; t=f*tot; k=0
        while k<len(seg)-1 and t>seg[k]: t-=seg[k]; k+=1
        d=nz(P[k+1]-P[k]); p=P[k]+d*t; r=R[0]+(R[1]-R[0])*f; u=nz(np.cross(d,(0,0,1) if abs(d[2])<.9 else (1,0,0))); v=np.cross(d,u); n=max(int(2*math.pi*r/(w*.98)),5); base=col*(1-f*f)+lo*f*f
        for j in range(n):
            a=360*(j+.5*(i%2))/n; q=u*C(a)+v*S(a)
            if skip and skip(p+q*r,q): continue
            z=SH[(i*3+j*2)%5]; big=furry and rnd.random()<.28; dd=d+(-u*S(a)+v*C(a))*rnd.uniform(-.28,.28)*furry
            m.blade(p+q*(r-.05)+d*rnd.uniform(-.12,.12)*furry,q,dd,w*(1.12 if big else rnd.uniform(.8,1.02) if furry else 1),L*((1.55 if big else rnd.uniform(1.,1.35)) if furry else 1.),base*z,np.clip(tip*z*(1.1 if big else 1),0,1),kind,.13,(.42 if big else rnd.uniform(.18,.34)) if furry else .2)
def skin(m,kind,col,keep=None,n=44,gap=.8,size=1.):   # small things all over a bare surface: rivets, seeds, chips of stone, bark
    if not m.L['Body']: return
    T=np.concatenate([t for t,_ in m.L['Body']]); e1,e2=T[:,1]-T[:,0],T[:,2]-T[:,0]; N=np.cross(e1,e2); ar=np.linalg.norm(N,axis=1); ok=ar>1e-6; T,e1,e2,N,ar=T[ok],e1[ok],e2[ok],N[ok]/ar[ok][:,None],ar[ok]
    g=np.random.default_rng(V+17); got=[]
    for i in g.choice(len(T),n*7,p=ar/ar.sum()):
        a,b=g.random(2); a,b=(1-a,1-b) if a+b>1 else (a,b); p=T[i,0]+e1[i]*a+e2[i]*b; q=N[i]
        if q[1]<-.5 or keep and keep(p,q) or any(np.linalg.norm(p-x)<gap for x,_ in got): continue
        o_=p+q*.03; h_=np.cross(q,e2); de=(e1*h_).sum(1); de=np.where(abs(de)<1e-9,1e-9,de); s_=o_-T[:,0]; u=(s_*h_).sum(1)/de; q_=np.cross(s_,e1); v=(q*q_).sum(1)/de; t=(e2*q_).sum(1)/de
        if ((u>0)&(v>0)&(u+v<1)&(t>.01)).any(): continue
        got.append((p,q))
        if len(got)>=n: break
    c=hexc(col) if isinstance(col,str) else col
    for i,(p,q) in enumerate(got):
        k=size*(.8+.4*((i*7)%5)/4); up=nz(np.cross(q,(.3,1,.2))); sd=np.cross(q,up); cc=hx(np.clip(c*SH[i%5],0,1))
        if kind=='rivet': m.rod(p-q*.05,p+q*.13*k,.24*k,cc,.15*k,7)
        elif kind=='seed': m.hull([p+up*x*.3*k+sd*y*.17*k+q*z*.16*k for x,y,z in((1.2,0,0),(.2,1,0),(.2,-1,0),(-.9,.5,0),(-.9,-.5,0),(.1,0,1),(0,0,-1))],cc)
        elif kind=='chip': m.hull([p+up*x*.42*k+sd*y*.36*k+q*z*.2*k for x,y,z in((1,.2,-.5),(.1,1,-.5),(-.9,.4,-.5),(-.5,-.8,-.5),(.6,-.8,-.5),(.6,.2,1),(-.3,.4,1),(0,-.5,.9))],cc)
        elif kind=='bark': w=nz(A((0,1.,0))-q*q[1]) if abs(q[1])<.9 else up; x_=np.cross(q,w); m.hull([p+w*x*.8*k+x_*y*.26*k+q*z*.2*k for x,y,z in((1,0,-.4),(.6,1,-.4),(-.7,1,-.4),(-1,0,-.4),(-.6,-1,-.4),(.7,-1,-.4),(.6,0,1),(-.6,0,1))],cc)
        elif kind=='bump': m.ball(p,.3*k,cc,(1,1,1),10)
        elif kind=='wart': m.ball(p,.34*k,cc,(1,.8,1),11); m.ball(p+q*.2*k,.16*k,hx(np.clip(c*1.35,0,1)),n=7)
def mane(m,c,r,col,tip,n=13,L=1.5,w=.8,span=140,z=0.):
    a_,b_=hexc(col),hexc(tip)
    for ring,(k,l,zz,sp) in enumerate(((n,1.,.35,span),(n-1,.78,0.,span*.92))):
        for j in range(k):
            a=(j-(k-1)/2)*2*sp/(k-1); d=(S(a),C(a),-.6+.2*ring); v=SH[min(j,k-1-j)%5]; m.lock(A(c)+A((S(a)*r*.8,C(a)*r*.8,z-zz)),d,(0,.25,-1.) if abs(C(a))>.3 else (0,0,-1.),L*l,w*(1 if ring==0 else .85),.26,np.clip(a_*v,0,1),np.clip(b_*v,0,1))
# ---------- faces
def eyes(h,x,y,z,k,iris,brow,yaw=14,big=False):
    k*=1.12; t=V%4; lid=hx(np.clip(hexc(brow)*1.7+.01,0,1))
    for w in(1,-1):
        h.box((w*x,y,z),(1.42*k,(1.3 if big else 1.12)*k,.6*k),INKY,(0,w*yaw,w*14),.16)
        if t==1:   # white with a coloured pupil
            h.box((w*x*.98,y-.04,z+.3*k),(1.02*k,.7*k,.3*k),'#fffdf5',(0,w*yaw,w*14),.12); h.box((w*(x*.98-.14*k),y-.06,z+.42*k),(.5*k,.6*k,.24*k),iris,(0,w*yaw,w*14),.1,True); h.box((w*(x*.98-.14*k),y-.06,z+.53*k),(.2*k,.36*k,.16*k),INKY,(0,w*yaw,w*14),.05)
        else:
            h.box((w*x*.97,y-.05,z+.3*k),(.94*k,(.8 if big else .62)*k,.3*k),iris,(0,w*yaw,w*14),.1,True)
            if t==2: h.box((w*(x*.97-.08*k),y-.05,z+.44*k),(.17*k,.58*k,.2*k),INKY,(0,w*yaw,w*6),.04)
            if t==3: h.box((w*x,y-.42*k,z+.3*k),(1.3*k,.3*k,.5*k),lid,(0,w*yaw,w*6),.08)
        if brow:   # thick at the nose, thin and high outside; a second row of hair on top
            M=rot(0,w*yaw,0); b0=A((w*x*1.02,y+(.8 if big else .68)*k,z+.14*k)); h.hull([b0+M@A((w*a*k,b*k,c*k)) for a,b,c in((-1.,-.34,-.4),(-1.,-.34,.5),(-.95,.1,.48),(-.95,.1,-.4),(.15,.46,.48),(.15,.44,-.4),(.1,.02,.5),(1.05,.62,-.3),(1.05,.52,.3),(.85,.3,.4))],brow)
            h.hull([b0+M@A((w*a*k,b*k,c*k)) for a,b,c in((-.7,.08,.38),(-.7,.08,-.3),(-.5,.3,.05),(.2,.64,0),(.2,.4,.38),(.2,.4,-.3),(.96,.86,-.15),(.86,.52,.2))],lid)
def mouth(m,y,z,w,teeth='#ffffff',n=4,k=1.):
    t=V//4%4; lip=INKY; m.box((0,y,z),(w*1.06,(.72 if t!=2 else .9)*k,.42),lip,bev=.14); X=[(i-(n-1)/2)*w/(n+.2) for i in range(n)]
    if t in(0,1): [m.rod((x,y+.36*k,z+.18),(x,y-(.42 if t==0 and i in(0,n-1) else .28)*k,z+.24),.2*k,teeth,.03,4) for i,x in enumerate(X)]
    if t==1: [m.rod((x+w/(n+.2)/2,y-.36*k,z+.18),(x+w/(n+.2)/2,y+.12*k,z+.22),.17*k,teeth,.03,4) for x in X[:-1]]
    if t==2: m.box((0,y-.22*k,z+.16),(w*.55,.34*k,.3),'#e8506a',bev=.1); [m.rod((x,y+.44*k,z+.18),(x,y-(.3 if i in(0,n-1) else 0)*k,z+.24),.2*k,teeth,.04,4) for i,x in enumerate(X)]
    if t==3: [m.rod((s_*w*.4,y-.4*k,z+.2),(s_*w*.47,y+.75*k,z+.34),.27*k,IV,.03,6) for s_ in(1,-1)]; [m.box((x*.75,y+.16*k,z+.18),(w/(n+2.2),.3*k,.16),teeth,bev=.04) for x in X]
def ears(h,kind,x,y,z,s,o,fur='fur',ele=False):
    fk='fur' if fur=='fur' else 'scale'
    for k in(1,-1):
        e=k*x
        if kind=='point': h.hull([(e-.75*k*s,y-.2,z),(e+.75*k*s,y-.5*s,z-.2),(e,y-.3,z-.75*s),(e+.35*k*s,y+1.9*s,z-.3)],o.c2); h.hull([(e-.4*k*s,y,z+.12),(e+.5*k*s,y-.25*s,z),(e,y,z-.3),(e+.3*k*s,y+1.35*s,z-.1)],o.dk); [h.lock((e+i*.28*s,y-.1,z+.12),(i*.3+.1*k,1,.25),(0,0,1),(1.05-.2*abs(i))*s,.36*s,.16*s,hexc(o.c3)*SH[i+1],hexc(mix(o.c3,'#ffffff',.3))) for i in(-1,0,1)]
        if kind=='round': h.ball((e*1.1,y+.25*s,z-.1),1.05*s,o.c2,(1,1,.5),20); h.ball((e*1.1,y+.25*s,z+.25*s),.68*s,o.c3,(1,1,.5),14)
        if kind=='fold': lobe(h,[(e-.1*k,y-.15,z-.1),(e+1.1*k*s,y+.1,z-.05),(e+2.5*k*s,y-1.05*s,z+.1)],(0,.75,-.65),.85*s,(.75,1.,.95,.6,.15),o.c,o.c3,o.tip,o.c2,fk,.34*s,.3,5,.62*s,.85*s,rl=.45*s)
        if kind=='flop': lobe(h,[(e-.15*k,y+.1,z),(e+1.*k*s,y+.05,z),(e+1.45*k*s,y-1.3*s,z+.12),(e+1.45*k*s,y-3.1*s,z+.3)],(0,0,1),1.05*s,(.6,.85,1.,1.1,1.,.45),o.c2,o.c2,o.tip,o.c,fk,.42*s,.28,7,.72*s,1.*s,rl=.55*s)
        if kind=='long': lobe(h,[(e*.6,y-.2,z-.1),(e*.75,y+1.7*s,z-.15),(e*1.1,y+3.2*s,z-.45),(e*1.35,y+4.2*s,z-1.)],(1,0,0),.78*s,(.7,1.,1.05,.8,.2),o.c,o.c3,o.tip,o.c2,fk,.45*s,-.32,7,.62*s,.95*s,rl=.45*s)
        if kind=='big': lobe(h,[(e-.1*k,y-1.1*s,z),(e+(1.5 if ele else 1.1)*k*s,y-(.9 if ele else .45)*s,z+.05),(e+(3.3 if ele else 2.3)*k*s,y+(-.7 if ele else .35)*s,z-.7)],(0,1,0),(1.75 if ele else 1.2)*s,(.6,1.,1.08,.95,.35),o.c,o.c3,o.tip,o.c2,fk,.35*s,-.22,7 if ele else 6,(.85 if ele else .7)*s,(1.05 if ele else .85)*s,rl=(.45 if ele else .4)*s,paint=lambda u,v,f_:(o.a if abs(u)+abs(v-.5)*1.6<.32 else None) if f_ else None)
        if kind=='fin': fan(h,[((e-.1*k,y-.35*i*s,z-.1),(e+k*(1.1-.1*i)*s,y+(.75-.65*i)*s,z-.45),(e+k*(2.2-.3*i)*s,y+(1.15-.95*i)*s,z-1.)) for i in range(4)],o.a,o.c2,.13*s,.16*s,.2,3,4)
def horns(h,kind,x,y,z,s,col):
    if kind=='nose': h.horn((0,y,z),(0,1,.55),2.6*s,.75*s,col,7,(0,.1,-.3)); return
    if kind=='uni': h.horn((0,y,z),(0,1,.35),3.4*s,.5*s,col,7); [h.ring((0,y+(.5+.75*i)*s,z+(.17+.26*i)*s),(.45-.1*i)*s,.1*s,mix(col,'#ffffff',.4),8,(0,1,.35)) for i in range(3)]; return
    for k in(1,-1):
        if kind=='bull': P=[(x,y,z),(x+1.4*s,y+.3*s,z),(x+2.2*s,y+1.3*s,z+.2),(x+2.2*s,y+2.6*s,z+.6)]; r=.62
        elif kind=='goat': P=[(x*.7,y,z),(x*.9,y+1.6*s,z-.4),(x*1.2,y+2.9*s,z-1.5*s),(x*1.4,y+3.3*s,z-2.8*s)]; r=.55
        elif kind=='devil': P=[(x*.8,y-.1,z),(x*1.2,y+1.1*s,z+.1),(x*1.1,y+2.3*s,z+.3)]; r=.52
        elif kind=='antler': P=[(x*.7,y,z),(x+.9*s,y+1.6*s,z-.4),(x+1.6*s,y+3.2*s,z-.2),(x+1.3*s,y+4.6*s,z+.5)]; r=.4
        elif kind=='ram': P=[(x*.8+(.1*i+.6*min(i/3,1))*s,y-1.1*s+1.5*s*C(38*i),z-.6*s+-1.5*s*S(38*i)) for i in range(8)]; r=.75
        P=[(k*a,b,c) for a,b,c in P]; h.path(P,r*s,col,.07 if kind!='ram' else .2)
        if kind=='antler': [h.horn(P[i],(k*.4,.8,.8),1.5*s,.24*s,col) for i in(1,2)]
def frogmouth(h,P,s,o):   # the mouth runs round the snout and goes up at the ends
    E=lambda a,d,g=1.:P(2.03*g*S(a)*math.cos(d),-.6+.98*g*math.sin(d),1.+1.33*g*C(a)*math.cos(d)); D=lambda a:-.12+.55*(abs(a)/72)**2; X=range(-72,73,12)
    h.path([E(a,D(a),1.) for a in X],.15*s,INKY,n=6); h.path([E(a,D(a)+.2,1.) for a in X],.17*s,o.c,n=6); h.path([E(a,D(a)-.21,1.) for a in X],.15*s,o.c2,n=6)
    for k in(1,-1): h.ball(E(k*76,D(76),1.),.27*s,o.c2,n=12); h.horn(E(k*26,D(26)+.02,1.03),(0,-1,.1),.6*s,.17*s,'#ffffff',5); h.ball(P(k*.42,.12,2.1),.13*s,INKY,n=8); [h.ball(E(k*a,d,1.),.16*s,mix(o.c3,o.c2,.5),(1,1,1),8) for a,d in((52,-.45),(38,-.62),(24,-.5))]
def head(q,kind,at,s=1.,ear='point',hrn=None,hc=IV,joint=None,fur='fur',brow=None,hatup=0.,md=False):
    """a whole head around `at` (its middle); returns nothing, notes where a hat sits"""
    s*=1.1; at=(at[0],at[1]+.12,at[2]+.12); o=q.o; h=q('Head',joint or (at[0],at[1]-1.2*s,at[2]-1.*s)); x0,y0,z0=at; P=lambda x,y,z:(x0+x*s,y0+y*s,z0+z*s); B=lambda x,y,z,r,c,sq=(1,1,1),n=22:h.ball(P(x,y,z),r*s,c,sq,n)
    R=(2.05,1.85,1.9); h.ball(at,s,o.c,R,46); ey,ez,ex,ek=.35,1.55,.95,.95
    if kind=='pig': h.rod(P(0,-.45,1.5),P(0,-.5,2.7),1.*s,o.c3,.95*s,11); [h.box(P(k*.38,-.45,2.75),(.3*s,.55*s,.14*s),INKY) for k in(1,-1)]; [h.horn(P(k*1.,-1.,1.8),(k*.35,1,.45),1.3*s,.26*s,IV) for k in(1,-1)]
    elif kind=='bull': B(0,-.75,1.7,1.25,o.c3,(1.15,.85,.95),30); [B(k*.55,-.6,2.8,.27,INKY,(1,.9,.5),10) for k in(1,-1)]; h.ring(P(0,-1.25,2.75),.5*s,.13*s,GOLD,9,(0,.4,1))
    elif kind=='goat': B(0,-.7,1.85,1.05,o.c3,(.95,.85,1.3),26); [B(k*.38,-.5,3.1,.18,INKY,(1,1,.6),8) for k in(1,-1)]; h.horn(P(0,-1.35,2.1),(0,-1,.15),1.9*s,.5*s,o.c3)
    elif kind=='wolf':
        B(0,-.55,2.05,1.,o.c3,(.95,.72,1.6),28); B(0,-1.15,1.8,.8,o.c2,(.95,.45,1.6),20); B(0,-.2,3.55,.4,INKY,(1.15,.9,.8),12); [h.horn(P(k*(.72-.08*i),-.75,2.1+.5*i),(0,-1,.1),.62*s,.17*s,'#ffffff',4) for k in(1,-1) for i in range(3)]
        [h.lock(P(k*1.55,-.4-.4*i,.6),(k*.9,-.35-.2*i,-.3),(0,1,0),1.5*s,.7*s,.3*s,hexc(o.c3)*SH[i],hexc(o.tip)) for k in(1,-1) for i in range(3)]
    elif kind=='cat': [B(k*.42,-.65,1.75,.62,o.c3,(1,.8,.9),16) for k in(1,-1)]; B(0,-.3,2.2,.28,o.a,(1.2,.8,.7),10); [h.rod(P(k*.7,-.65-.15*i,2.),P(k*2.5,-.45-.42*i,1.7),.06*s,o.dk,.03,4) for k in(1,-1) for i in range(3)]; [h.horn(P(k*.35,-1.05,2.),(0,-1,.1),.65*s,.17*s,'#ffffff',4) for k in(1,-1)]
    elif kind=='bear': B(0,-.6,1.6,.95,o.c3,(1.1,.85,1.),26); B(0,-.2,2.45,.4,INKY,(1.3,.85,.8),12); mouth(h,y0-1.15*s,z0+2.1*s,1.*s,k=.6*s)
    elif kind=='lizard': B(0,-.6,1.7,1.3,o.c2,(1.1,.62,1.35),30); B(0,-1.05,1.5,1.2,o.c3,(1.05,.4,1.35),22); [B(k*.45,-.25,3.05,.17,INKY,n=8) for k in(1,-1)]; [h.horn(P(k*(1.05-.12*i),-.8,1.75+.5*i),(0,-1,.05),.55*s,.16*s,'#ffffff',4) for k in(1,-1) for i in range(4)]
    elif kind=='croc': h.box(P(0,-.45,2.6),(1.9*s,.65*s,3.8*s),o.c2,(3,0,0),.25*s); h.box(P(0,-1.15,2.3),(1.75*s,.45*s,3.4*s),o.c3,(-5,0,0),.2*s); [h.horn(P(k*.88,-.7,1.5+.6*i),(0,-1,0),.55*s,.17*s,'#ffffff',4) for k in(1,-1) for i in range(5)]; [B(k*.45,0,4.2,.3,o.c,n=10) for k in(1,-1)]
    elif kind=='rat': h.rod(P(0,-.35,1.2),P(0,-.65,3.2),1.15*s,o.c2,.4*s,9); B(0,-.6,3.35,.42,'#ff7fa8',n=12); [h.box(P(k*.24,-1.2,2.6),(.4*s,.85*s,.2*s),'#fffbe8',bev=.05) for k in(1,-1)]; [h.rod(P(k*.5,-.6,2.7),P(k*2.3,-.3-.45*i,2.5),.06*s,o.dk,.03,4) for k in(1,-1) for i in range(3)]
    elif kind=='elephant': h.path([P(0,-.3,1.4),P(0,-1.,2.7),P(0,-2.4,3.4),P(0,-3.6,3.6),P(0,-4.2,4.4)],.85*s,o.c2,.48*s,8); [h.ring(P(0,-1.5-.75*i,2.95+.2*i),(.74-.08*i)*s,.1*s,o.dk,8,(0,1,-.3)) for i in range(3)]; [h.path([P(k*.95,-1.,1.5),P(k*1.25,-1.8,2.5),P(k*1.15,-1.4,3.7)],.34*s,IV,.05) for k in(1,-1)]
    elif kind=='hippo': B(0,-.75,1.85,1.5,o.c2,(1.25,.85,1.05),36); [B(k*.75,.15,2.75,.42,o.c3,n=12) for k in(1,-1)]; [B(k*.75,.25,3.1,.2,INKY,n=8) for k in(1,-1)]; [h.box(P(k*.8,-1.75,2.7),(.45*s,.95*s,.4*s),'#fffbe8',bev=.1) for k in(1,-1)]
    elif kind=='rhino': B(0,-.75,1.8,1.2,o.c2,(1.05,.85,1.2),28); horns(h,'nose',0,y0-.1*s,z0+2.5*s,.95*s,hc); h.horn(P(0,.5,1.8),(0,1,.4),1.1*s,.42*s,hc)
    elif kind=='horse': h.rod(P(0,-.2,.9),P(0,-1.4,2.9),1.25*s,o.c,.85*s,9); B(0,-1.45,2.9,.95,o.c3,(1,.8,.85),20); [B(k*.4,-1.2,3.6,.2,INKY,n=8) for k in(1,-1)]
    elif kind=='mole': h.rod(P(0,-.3,1.3),P(0,-.2,2.8),.95*s,o.c3,.55*s,9); [h.rod(P(0,-.15,2.8),P(1.*C(a),-.15+1.*S(a),3.2),.24*s,'#ff7fa8',.08*s,5) for a in range(0,360,45)]
    elif kind=='frog': B(0,-.6,1.,1.75,o.c3,(1.15,.55,.75),30); [B(k*1.1,1.35,.6,.95,o.c,n=20) for k in(1,-1)]; frogmouth(h,P,s,o); ey,ez,ex,ek=1.45,1.4,1.1,.85
    elif kind=='duck': h.box(P(0,-.5,2.5),(1.9*s,.35*s,2.2*s),o.a,(4,0,0),.2*s); h.box(P(0,-.85,2.3),(1.6*s,.3*s,1.7*s),mix(o.a,'#8a3a00',.3),(-4,0,0),.15*s)
    elif kind=='beak': h.rod(P(0,-.2,1.5),P(0,-.6,3.3),.75*s,o.a,.1,7); h.rod(P(0,-.75,1.5),P(0,-.95,2.6),.45*s,mix(o.a,'#5a2a00',.35),.08,6)
    elif kind=='hook': h.path([P(0,0,1.5),P(0,-.1,2.7),P(0,-1.2,3.3)],.8*s,o.a,.08); h.rod(P(0,-.75,1.5),P(0,-.95,2.5),.42*s,mix(o.a,'#5a2a00',.35),.08,6)
    elif kind=='toucan': h.path([P(0,-.1,1.3),P(0,.05,2.9),P(0,-.4,4.3),P(0,-1.3,5.)],.95*s,o.a,.2*s); h.path([P(0,-.75,1.3),P(0,-.8,2.7),P(0,-1.2,4.)],.5*s,mix(o.a,'#5a1a00',.45),.1*s); h.ring(P(0,-.05,1.9),.92*s,.16*s,INKY,10,(0,0,1))
    elif kind=='shark': h.hull([P(1.5,.3,.5),P(-1.5,.3,.5),P(0,1.4,.4),P(0,-.6,.5),P(.9,.2,2.2),P(-.9,.2,2.2),P(0,.7,3.2),P(0,.1,3.1)],o.c); h.box(P(0,-.75,1.6),(2.2*s,.75*s,1.7*s),INKY,bev=.2); [h.horn(P((i-2.5)*.4,-.4,2.4-.12*abs(i-2.5)),(0,-1,.1),.6*s,.2*s,'#ffffff',4) for i in range(6)]; [h.horn(P((i-2)*.4,-1.1,2.3),(0,1,.1),.45*s,.18*s,'#ffffff',4) for i in range(5)]
    elif kind=='none': mouth(h,y0-.85*s,z0+1.72*s,1.8*s,k=s)
    eyes(h,ex*s,y0+ey*s,z0+ez*s,ek*s,o.e,brow or o.dk)
    if ear: ears(h,ear,1.25*s,y0+1.35*s,z0+.1*s,s,o,fur,kind=='elephant')
    if hrn and hrn!='nose': horns(h,hrn,1.1*s,y0+1.35*s,z0+(.1 if hrn!='uni' else .9)*s,s*.9,hc)
    if fur=='fur' and kind in('bull','goat','cat','bear','rat','pig','mole','hippo'): [h.lock(P(k*1.6,.1-.5*i,.45-.1*i),(k*.8,-.45-.22*i,-.35),(0,1,0),(1.35-.1*i)*s,.62*s,.28*s,hexc(o.c if i%2 else o.c3)*SH[i],hexc(o.tip)) for k in(1,-1) for i in range(4)]
    if fur=='fur' and not (hrn in('uni','nose')): [h.lock(P(x*.42,1.7,.75-.12*abs(x)),(x*.4,.55,.75),(0,1,-.3),(1.05-.18*abs(x))*s,.55*s,.26*s,hexc(o.c)*SH[x+1],hexc(o.tip),-.35) for x in(-1,0,1)]
    if fur: coat(h,(x0,y0,z0),A(R)*s*1.01,o.c,o.tip,fur,'z',4,.8*s,.95*s,skip=lambda p,n:p[2]>z0+.55*s or p[1]<y0-.7*s,span=100)
    q.hat=((x0,y0+1.72*s+hatup,z0-.05*s),1.45*s)
def armor(q,l,at,r,up=(0,1,0)): q.l[l].ring(at,r,.2,q.o.g,9,up); q.l[l].gem(A(at)+A((0,0,r+.05)),(0,0,1),.42,.3,q.o.a)
def leg(q,n,x,y,z,r,foot,o,hind=False,fur=None):
    k=1 if x>0 else -1; m=q(n,(x,y,z)); m.ball((x,y-.2,z),r*1.3,o.c,(.9,1.25,1.1),24); b=.35 if hind else -.1; m.rod((x+.1*k,y-.6,z-b*.4),(x+.15*k,.8,z-b),r*1.,o.c2,r*.82,8); p=(x+.15*k,z-b)
    if foot=='hoof': m.rod((p[0],0,p[1]+.1),(p[0],1.05,p[1]),r*1.12,o.dk,r*.88,8)
    elif foot=='pad': m.rod((p[0],0,p[1]),(p[0],1.1,p[1]),r*1.25,o.c2,r*1.05,9); [m.ball((p[0]+i*r*.7,.35,p[1]+r*1.1),.32*r,IV,n=8) for i in(-1,0,1)]
    else:
        m.ball((p[0],.55,p[1]+.35),r*1.15,o.c2,(1,.55,1.35),18,low=0)
        for i in(-1,0,1): m.horn((p[0]+i*r*.62,.3,p[1]+r*1.45),(i*.2,-.12,1),r*.85,r*.26,IV if foot=='claw' else o.dk,5)
    top=(x,y+.35,z); end=(x+.15*k,1.15,z-b)
    if fur and y>1.6: sleeve(m,[top,end],(r*1.32,r*1.02),o.c,o.tip,fur,max(int((y-.6)*1.75),3),.62 if fur=='fur' else .72,1.05,low=o.c2,skip=lambda P,N:N[0]*k<-.6 and P[1]>2.4)
    if V%3!=1: m.ring((x+.15*k,1.32,z-b),r*1.18+(.12 if fur else 0),.19,o.g,10); m.gem((x+.15*k,1.32,z-b+r*1.2+.1),(0,0,1),.36,.27,o.a)
def tail(q,kind,y,z,o,s=1.):
    if not kind: return
    t=q('Tail',(0,y,z))
    if kind=='tuft': t.path([(0,y,z+.2),(0,y+.3*s,z-1.2*s),(0,y-.7*s,z-2.3*s),(0,y-1.8*s,z-2.7*s)],.28*s,o.c2,.2*s); [t.lock((0,y-1.7*s,z-2.7*s),(.5*S(a),-1,-.4+.5*C(a)),(0,0,-1),1.5*s,.6*s,.35*s,hexc(o.dk)*1.3,hexc(o.a)) for a in range(0,360,72)]
    if kind=='fluff':   # a fox's brush
        P=[A((0,y+v*s,z-w*s)) for v,w in((-.1,-.3),(.35,1.1),(1.2,2.3),(2.5,3.1),(3.9,3.4))]; Q=(.7,1.05,1.25,1.05,.55)
        for i,(p,r) in enumerate(zip(P,Q)):
            f=nz(P[min(i+1,4)]-P[max(i-1,0)]); col=hexc(o.c if i<3 else o.c3); tip=hexc(o.tip if i<3 else mix(o.c3,'#ffffff',.3)); t.ball(p,r*s,hx(col),n=22); u=A((1.,0,0)); v=np.cross(f,u)
            if i: [t.blade(p+(u*S(a)+v*C(a))*r*s*.94-f*.55*s,u*S(a)+v*C(a),f,.95*s,1.5*s,col*SH[(i+j)%5],tip) for j,a in enumerate(range(i%2*25,360,51))]
        t.lock(P[4],(0,1,.05),(0,0,-1),1.7*s,.95*s,.7*s,hexc(o.c3),hexc(mix(o.c3,'#ffffff',.4)),.1)
    if kind=='ball': t.ball((0,y+.2,z-.5*s),1.*s,o.c3,n=24); [t.lock((0,y+.2,z-.5*s),(S(a),C(a),-.5),(0,0,-1),1.35*s,.7*s,.3*s,hexc(o.c3)*SH[a//60%5],hexc(o.tip)) for a in range(0,360,60)]
    if kind=='long': P=[(.5*math.sin(i*.9)*s,y+(.05*i*i-.45*i)*s*.8,z-(.95*i-.2)*s) for i in range(7)]; t.path(P,.5*s,o.c2,.06)
    if kind=='curl': P=[(0,y+(1.1-1.*C(a))*s,z-(.3+1.1*S(a)+a*.0025)*s) for a in range(0,400,40)]; t.path(P,.36*s,o.c2,.16*s)
    if kind in('spike','croc'):
        P=[(0,y+(.09*i*i-.55*i)*s*(.6 if kind=='croc' else 1),z-(1.05*i-.3)*s) for i in range(6)]; t.path(P,1.15*s,o.c,.14*s,8); [t.horn((0,p[1]+(.95-.17*i)*s,p[2]),(0,1,-.5),(1.05-.1*i)*s,.32*s,o.a,5) for i,p in enumerate(P[:-1])]
        if kind=='spike': e=P[-1]; t.ball(e,.42*s,o.a,n=14); [t.horn(e,(x,.25,z_),l_*s,.34*s,o.a,6) for x,z_,l_ in((0,-1,2.),(.8,-.7,1.6),(-.8,-.7,1.6))]
    if kind=='fan': [t.blade((.25*i,y+.1*abs(i),z),(0,.35,1),(.28*i,1.,-.55),1.15*s,(3.6-.15*abs(i))*s,hexc(o.c2 if i%2 else o.c),hexc(o.a),'feather',.2,.5) for i in range(-3,4)]
    if kind=='fish': t.path([(0,y,z+.4),(0,y,z-1.*s)],.8*s,o.c,.4*s); [fan(t,[((0,y,z-.5*s),(0,y+k*.55*h_*s,z-(1.3+.1*i)*s),(.06*i,y+k*h_*s,z-w_*s)) for i,(h_,w_) in enumerate(H_)],o.a,o.c2,.17*s,.12*s,.16,3,4) for k,H_ in((1,((2.5,2.7),(1.9,3.1),(1.1,2.8),(.25,2.1))),(-1,((1.9,2.4),(1.4,2.8),(.8,2.6),(.1,2.1))))]
# ---------- nothing flat: wings, fins and ears are bent bodies with scales on both sides (lobe) or skin between ribs (fan)
def along(L,v):
    L=A([A(p,float) for p in L]); x=np.linspace(0,1,len(L)); return A([np.interp(v,x,L[:,i]) for i in range(3)])
def lobe(m,L,side,W,prof,c1,c2,tip,rim,kind='scale',th=.3,cup=.35,rows=8,w=.9,l=1.05,paint=None,rl=.6,core=None,face=(0,0,1)):
    """a leaf along the line L, `side` is the way across; c1 the back, c2 the front; paint(u,v,front) may give another colour; the front looks to `face`"""
    side=nz(side); hw=lambda v:W*float(np.interp(v,np.linspace(0,1,len(prof)),prof)); K=lambda c:hexc(c) if isinstance(c,str) else A(c)
    def fr(v,g=1): t=nz(along(L,min(v+.05,1))-along(L,max(v-.05,0))); x=nz(side-t*(side@t)); return t,x,np.cross(x,t)*g
    g_=1 if fr(.35)[2]@A(face,float)>=0 else -1; fr=lambda v,f=fr:f(v,g_)
    def P(u,v,f): t,x,n=fr(v); e=abs(u); return along(L,v)+x*u*hw(v)+n*(-cup*W*e*e+th*(1-e**1.5)*(f-.5)+.05*(f-.5))
    c1,c2,tip,rim=map(K,(c1,c2,tip,rim)); core=hx(np.clip(mix2(c1,c2,.5)*.8,0,1)) if core is None else core
    U=(-1,-.5,0,.5,1); Vv=[i/6 for i in range(7)]
    for a,b in zip(U,U[1:]):
        for c,e in zip(Vv,Vv[1:]): m.hull([P(x,y,f_) for x in(a,b) for y in(c,e) for f_ in(0,1)],core,var=.03)
    for f_ in(0,1):
        for i in range(rows):
            v=.04+.9*i/(rows-1); n=max(int(2*hw(v)/(w*.86)+.5),1)
            for j in range(n):
                u=((j+.5+(.25 if i%2 else -.25)*(n>1))/n*2-1)*.95
                if abs(u)>.97: continue
                t,x,nn=fr(v); q=nz(nn+x*2*cup*W/max(hw(v),.2)*u)*(1 if f_ else -1); k=(paint and paint(u,v,f_)); k=(c2 if f_ else c1) if k is None else K(k); z=SH[(i*3+j*2)%5]*.6+.4
                m.blade(P(u,v,f_),q,t+x*u*.4,w*(1.12 if kind!='fur' else 1.),l,np.clip(k*z,0,1),np.clip(mix2(k,tip,.4)*z*1.05,0,1),kind,.09,.12)
    N=max(int(rows*1.1),5)
    for k in(1,-1):
        for i in range(N): v=.08+.86*i/(N-1); t,x,nn=fr(v); q=(P(k,v,0)+P(k,v,1))/2; m.lock(q-x*k*.12-t*rl*.25,x*k*.7+t,nn,rl*1.35,rl*.85,th*.9+.12,rim*(SH[i%5]*.5+.5),np.clip(mix2(rim,tip,.5),0,1),.05)
    t,x,nn=fr(.98); q=along(L,.95); m.lock(q,t,nn,rl*1.8,rl*1.15,th+.12,rim,np.clip(mix2(rim,tip,.5),0,1),.05)
def fan(m,S_,col,rib,r=.16,sag=.3,cut=.2,nu=4,nv=5,claw=None,spots=None,fade=.55,cl=.6):
    """skin between ribs: it sags, has folds, gets lighter to the edge, and the edge is cut in arcs. S_: the ribs, each a line from the root to the tip"""
    c0=hexc(col) if isinstance(col,str) else A(col); lt=np.clip(c0*1.35+.03,0,1); T=[];K=[]; ctr=np.mean([along(s,.5) for s in S_],axis=0)
    for g,(a,b) in enumerate(zip(S_,S_[1:])):
        n=nz(np.cross(along(a,1)-along(a,0),along(b,1)-along(b,0))+1e-6)
        def P(i,j,f):
            u=i/nu; v=j/nv*(1-cut*4*u*(1-u)); wv=.07*(1 if i%2 else -1)*(j/nv); return along(a,v)*(1-u)+along(b,v)*u+n*(sag*4*u*(1-u)*math.sin(math.pi*min(v*.8+.1,1))+wv+(.05 if f else -.05))
        for i in range(nu):
            for j in range(nv):
                v=(j+.5)/nv; k=c0*fade*(1-v)+(c0 if v<.75 else lt)*v; k=k*(1.07 if (i+j)%2 else .93)
                if spots is not None and (i in(1,2)) and j==nv-2: k=hexc(spots)
                for f in(1,0):
                    q=[P(i,j,f),P(i+1,j,f),P(i+1,j+1,f),P(i,j+1,f)]
                    for t in((q[0],q[1],q[2]),(q[0],q[2],q[3])):
                        t=A(t); d=np.cross(t[1]-t[0],t[2]-t[0]); T.append(t if (d@n>0)==bool(f) else t[::-1]); K.append(k if f else k*.88)
            e=[P(i,nv,0),P(i+1,nv,0),P(i+1,nv,1),P(i,nv,1)]; o_=along(a,1)-along(a,0)+along(b,1)-along(b,0)
            for t in((e[0],e[1],e[2]),(e[0],e[2],e[3])): t=A(t); d=np.cross(t[1]-t[0],t[2]-t[0]); T.append(t if d@o_>0 else t[::-1]); K.append(lt)
    m.L['Body'].append((A(T),np.clip(A(K),0,1)))
    for s in S_:
        p=[along(s,v) for v in(0,.35,.7,1)]; m.path(p,r,rib,r*.45,6); d=nz(p[3]-p[2])
        if claw: m.horn(p[3]-d*.1,d,cl,r*.95,claw,5)
def wings(q,kind,x,y,z,s,o):
    for n,k in(('WL',1),('WR',-1)):
        m=q(n,(k*x,y,z)); b=A((k*x,y,z))
        if kind=='feather':
            for i in range(6): a=58-i*20; d=A((k*C(a),S(a),-.35-.05*i)); m.blade(b+A((k*.1*i,-.12*i,-.18*i)),(-.3*k*S(a),C(a)*.3,1),d,1.35*s,(5.2-.42*i)*s,hexc(o.c if i%2 else o.c2)*SH[i%5],hexc(o.a),'feather',.25,.25)
            for i in range(6): a=62-i*21; d=A((k*C(a),S(a),-.3)); [m.blade(b+d*x*s+A((0,0,.2+.1*x)),(-.2*k*S(a),C(a)*.2,1),d,w_*s,2.*s,hexc(o.c)*SH[(i+r_)%5],hexc(o.tip),'feather',.16,.2) for r_,(x,w_) in enumerate(((1.15,.95),(.25,.8)))]
            m.path([b,b+A((k*1.8,1.5,-.3))*s],.5*s,o.c,.25*s)
        elif kind=='bat':
            j=b+A((k*2.4,2.8,-.5))*s; T=[(j+A((k*a*.5,c*.5+h_,e*.5))*s,j+A((k*a,c,e))*s) for a,c,e,h_ in((3.5,1.,-.6,.35),(3.9,-1.2,-.9,.3),(2.9,-3.3,-1.1,.2),(1.1,-4.3,-1.1,.1))]
            fan(m,[(j,*t) for t in T]+[(j*.35+b*.65,b+A((k*.5,-1.6,-.5))*s,b+A((k*.3,-2.9,-.8))*s)],o.a,o.c,.19*s,.34*s,.24,claw=IV,cl=.7*s,spots=mix(o.a,'#ffffff',.35))
            m.path([b,(b+j)/2+A((0,.25,0)),j],.5*s,o.c,.36*s,8); m.ball(j,.5*s,o.c2,n=16); sleeve(m,[b,j],(.5*s,.38*s),o.c,o.tip,getattr(o,'arm','fur'),5,.6*s,.95*s); m.horn(j,(k*.15,1,.35),1.25*s,.3*s,IV,6)
        elif kind=='bug':
            for i,(a,l,w) in enumerate(((30,5.,1.25),(-10,3.7,1.))):   # cells of glass between veins
                d=A((k*C(a),S(a),-.35)); u=nz(np.cross(d,(0,0,1)))*k; E=lambda x,h_:b+d*l*x*s+u*h_*w*s*math.sin(math.pi*min(x*.85+.12,1))**.7+A((0,0,-.35*h_*h_+.25*math.sin(x*3)))
                X=(.03,.25,.5,.74,.93); H_=(-1.,-.35,.35,1.); g=mix(o.a,'#ffffff',.55 if i else .4)
                for p_,(x0,x1) in enumerate(zip(X,X[1:])):
                    for r_,(h0,h1) in enumerate(zip(H_,H_[1:])): m.hull([E(x,h_)+A((0,0,e)) for x in(x0,x1) for h_ in(h0,h1) for e in(-.05,.05)],mix(g,'#ffffff',.3) if (p_+r_)%2 else g)
                for h_ in H_: m.path([E(x,h_) for x in X],.11*s,o.dk,.07*s,5)
                [m.path([E(v_,h_) for h_ in H_],.07*s,o.dk,n=5) for v_ in X[1:-1]]
                m.path([E(X[-1],h_) for h_ in H_],.1*s,o.dk,n=5); m.path([b,E(.5,1.)],.2*s,o.dk,.1*s,6); m.ball(E(.86,.7),.26*s,o.dk,(1,1,.6),10)
# ---------- bodies. o: colours, keyword arguments: what makes this animal different
def wear(q,how,y,R,G,L=1.):   # what the owner of the zone gave it: a collar, a strap with studs, a blanket, shoulder guards
    o=q.o; b=q.l['Body']; t=V//16%4
    if how=='quad':
        ell=lambda z,k,a:(R[0]*k*S(a)*math.sqrt(max(0,1-z*z)),y+R[1]*k*C(a)*math.sqrt(max(0,1-z*z)),-.3+R[2]*z)
        if t in(0,2):   # a belt with studs right behind the shoulders
            b.path([ell(.02,1.12,a) for a in range(0,361,24)],.3,o.dk,n=6); [b.path([ell(.02+e,1.13,a) for a in range(0,361,24)],.1,o.g,n=4) for e in(-.085,.085)]; [b.gem(ell(.02,1.15,a),nz((S(a),C(a),0)),.42,.3,o.a if a%90 else o.g) for a in(-90,-45,45,90)]
        if t==1:   # a blanket
            [b.hull([A(ell(z,1.13,a)) for z in(.3,-.28) for a in(a0,a0+26)]+[A(ell(z,1.2,a)) for z in(.27,-.25) for a in(a0+2,a0+24)],o.a if i%2 else o.c3) for i,a0 in enumerate(range(-78,78,26))]; [b.path([ell(z,1.2,a) for a in range(-80,81,20)],.15,o.g,n=5) for z in(.31,-.29)]
        if t==3: [(b.ball((k*R[0]*.86,y+R[1]*.62,-.3+R[2]*.42),1.,o.dk,(.6,.85,1.1),22),[b.horn((k*(R[0]*.86+.35),y+R[1]*.62+.2*x,-.3+R[2]*.42+.75*x),(k,.75,.3*x),1.15,.32,o.g,6) for x in(-1,0,1)]) for k in(1,-1)]
    else:
        if t in(0,2): b.path([(R[0]*1.14*S(a)*math.sqrt(max(.3,1-(h_/2.6)**2)),y+h_,R[2]*1.14*C(a)*math.sqrt(max(.3,1-(h_/2.6)**2))) for a in range(0,361,24) for h_ in(1.55*S(a+0)*(-1),)],.27,o.dk,n=6); b.gem((0,y,R[2]*1.24),(0,0,1),.55,.5,o.a); b.ring((0,y,R[2]*1.24),.55,.13,o.g,10,(0,0,1))
        if t==1: [b.path([(R[0]*1.1*S(a)*.93,y-1.15+e,R[2]*1.13*C(a)*.95) for a in range(0,361,24)],.2,o.dk,n=5) for e in(0,.3)]; b.box((0,y-1.,R[2]*1.1),(1.2,1.,.35),o.g,(-8,0,0),.15); b.gem((0,y-1.,R[2]*1.14+.14),(0,0,1),.34,.32,o.a)
        if t==3: [(b.ball((k*2.05*G,y+1.95,.05),1.05,o.dk,(1.05,.6,1.1),22),[b.horn((k*(2.1*G+.4*x),y+2.35,.3*x),(k*(.45+.3*x),1,.2*x),1.2,.32,o.g,6) for x in(-1,0,1)]) for k in(1,-1)]
def neckring(q,p,r,up): h=q.l['Head']; h.ring(p,r,.24,q.o.dk,12,up); h.ring(A(p)+A((0,.02,0)),r+.12,.1,q.o.g,12,up)
def quad(q,hd='pig',L=1.,G=1.,H=1.,hs=1.,ear='point',hrn=None,hc=IV,tl='tuft',foot='hoof',neck=0.,fur='fur',act='pig',mn=0,w=None,ts=1.,stripe=0,bump=0,hz=0.):
    fur=fur or 'scale'
    o=q.o; q.act=act; b=q('Body'); y=2.7*H+2.2; R=(2.55*G,2.25*G,3.5*L); c=(0,y,-.3)
    b.ball(c,1,o.c,R,72); b.ball((0,y-.45*G,-.1),1,o.c3,(R[0]*.86,R[1]*.9,R[2]*.93),44); b.ball((0,y+.1,1.6*L),1,o.c2 if not fur else o.c,(R[0]*.98,R[1]*1.02,R[2]*.5),40)
    if bump: b.ball((0,y+R[1]*.75,-.8),1.5*bump*G,o.c,(1,1,1.2),26)
    if stripe: [b.path([(R[0]*1.03*S(a)*math.sqrt(1-t*t),y+R[1]*1.03*C(a)*math.sqrt(1-t*t),-.3+R[2]*t) for a in range(-100,101,25)],.2,o.a,n=5) for t in(-.62,-.32,0.,.3)]
    coat(b,c,(R[0]*1.01,R[1]*1.02,R[2]*1.01),o.c,o.tip,fur,'z',8 if L>1.1 else 7,1.02,1.35,skip=lambda p,n:p[1]<y-.5*G)
    at=(0,y+.9+neck*1.,3.*L+.6+neck*.25+hz)
    if neck: m=q('Head',(0,y+.4,2.3*L)); m.path([(0,y+.2,2.2*L),(0,y+.6+neck*.5,2.9*L),(at[0],at[1]-.4,at[2]-.6)],1.35*G,o.c,1.05*hs,9); fur and coat(m,(0,y+.5+neck*.5,2.7*L),(1.3*G,1.2+neck*.6,1.35),o.c,o.tip,fur,'y',4,.8,1.,front=50)
    head(q,hd,at,hs,ear,hrn,hc,(0,y+.4,2.3*L),fur=fur)
    if mn: mane(q.l['Head'],(0,at[1],at[2]-.55*hs),2.*hs,o.c2 if mn==1 else o.a,o.a if mn==1 else o.tip,13,1.75*hs,.95*hs)
    r=.95*(w or G); [leg(q,n,k*1.75*G,y-.7,zz,r*(1.08 if hd_ else 1),foot,o,hd_,fur) for n,k,zz,hd_ in(('FL',1,1.7*L,0),('FR',-1,1.7*L,0),('BL',1,-2.1*L,1),('BR',-1,-2.1*L,1))]
    wear(q,'quad',y,R,G,L)
    tail(q,tl,y+.5,-.3-R[2]*.9,o,ts)
    q.spine=[((0,y+R[1]*1.0*math.sqrt(1-t*t),-.3+R[2]*t),(0,1,-.25+t*.3),1-.35*abs(t+.1)) for t in(.35,.1,-.18,-.46,-.72)]; q.big=((0,y+R[1]*.98,-.7),(0,1,-.12),G); q.chest=((0,y+.1,-.3+R[2]*1.03),G); q.wide=(R[0],y,-.3)
def boxing(m,p,d,r,k,o):   # a boxing glove: a cuff with laces, a padded fist with a seam, a thumb
    x=nz(A((1.,0,0))-d*d[0]); n=np.cross(x,d); n=n*(1 if n[2]>0 else -1); W=lambda a,b,c:p+(x*a+n*b+d*c)*r; dk,lt=mix(o.a,'#1a0f1c',.4),mix(o.a,'#ffffff',.18)
    m.rod(W(0,0,-1.15),W(0,0,-.1),r*1.15,dk,r*1.02,12); m.ring(W(0,0,-1.15),r*1.15,.17,o.g,12,d); m.ring(W(0,0,-.15),r*1.08,.15,WHITE,12,d)
    m.ball(W(0,0,.65),r*1.35,o.a,(1.05,1,1),30); m.ball(W(0,.35,1.15),r*1.22,lt,(1.12,.95,.95),28); m.ball(W(0,-.45,1.2),r*.95,o.a,(1.1,.9,.95),20)
    m.path([W(-1.25,.2,.95),W(-.65,.05,1.95),W(0,0,2.28),W(.65,.05,1.95),W(1.25,.2,.95)],.1*r+.03,dk,n=5)
    m.path([W(-k*1.05,.3,0),W(-k*1.5,.65,.65),W(-k*1.2,.85,1.4)],r*.48,o.a,r*.4,8); m.ball(W(-k*1.2,.85,1.4),r*.42,lt,n=12)
    for i in range(3): c=-.95+.33*i; m.rod(W(-.4,1.1,c),W(.4,1.1,c+.2),.09,WHITE,n=5); m.rod(W(.4,1.1,c),W(-.4,1.1,c+.2),.09,WHITE,n=5)
    m.gem(W(0,1.3,1.35),n,.35*r+.1,.42*r,o.g)
def biped(q,hd='bear',G=1.,H=1.,hs=1.,ear='round',hrn=None,hc=IV,arm='paw',foot='paw',tl=None,fur='fur',act='ape',al=1.,belly=True,mn=0,ts=1.,shorts=False,stripe=0):
    o=q.o; q.act=act; b=q('Body'); y=2.2*H+2.4; R=(2.2*G,2.6,1.95*G); c=(0,y,0)
    b.ball(c,1,o.c,R,68); belly and b.ball((0,y-.25,.45*G),1,o.c3,(1.75*G,2.15,1.75*G),40)
    if stripe: [b.path([(R[0]*1.03*S(a)*math.sqrt(1-t*t),y+R[1]*t,R[2]*1.03*C(a)*math.sqrt(1-t*t)) for a in range(60,301,30)],.2,o.a,n=5) for t in(-.35,0.,.35)]
    if shorts: b.ball((0,y-1.35,0),1,o.a,(R[0]*1.03,1.35,R[2]*1.05),36); b.ring((0,y-.75,0),2.05*G,.22,o.g,14,sq=(.93,1.02))
    coat(b,c,(R[0]*1.01,R[1]*1.01,R[2]*1.02),o.c,o.tip,fur or 'scale','y',7,1.,1.3,front=(52 if belly else 30) if fur else 62)
    at=(0,y+3.1+.4*(hs-1),.55); head(q,hd,at,hs,ear,hrn,hc,(0,y+2.,.1),fur=fur or 'scale')
    if mn: mane(q.l['Head'],(0,at[1]-.1,at[2]-.4),1.95*hs,o.c2 if mn==1 else o.a,o.a if mn==1 else o.tip,13,1.6*hs,.9*hs)
    for n,k in(('FL',1),('FR',-1)):
        j=(k*2.05*G,y+1.35,.1); m=q(n,j)
        if arm=='wing': m.ball(j,.95,o.c,n=18); lobe(m,[(j[0],j[1]+.35,0),(j[0]+k*.75,j[1]-1.2,.05),(j[0]+k*1.35,y-1.3*al,.15),(j[0]+k*1.95,y-2.5*al,.4)],(0,0,1),.98,(.75,1.,1.,.8,.3),o.c,o.c3,o.tip,o.c2,'scale',.5,.2,8,.68,1.05,rl=.5,face=(-k,0,0)); continue
        e=(k*(2.9*G+.2),y-.3*al,.5); h_=(k*(2.95*G+.25),y-1.9*al,1.35); r=(.78 if arm!='big' else 1.12)*(.6+.4*G); m.ball(j,r*1.25,o.c,n=20); m.path([j,e,h_],r,o.c,r*.92,8); m.ball(h_,r*(1.35 if arm=='big' else 1.2),o.c2,(1,.9,1.1),20)
        if arm=='claw': [m.horn((h_[0]+i*.4,h_[1]-.3,h_[2]+.7),(i*.2,-.5,1),1.2,.24,IV,5) for i in(-1,0,1)]
        elif arm=='glove': boxing(m,A(h_),nz(A(h_)-A(e)),r,k,o)
        else: [m.ball((h_[0]+i*r*.6,h_[1]-.45*r,h_[2]+.75*r),r*.48,o.c3 if arm=='paw' else o.c2,(1,1,1.25),10) for i in(-1,0,1)]
        if fur: sleeve(m,[A(j)+A((0,r*.9,0)),e,h_],(r*1.15,r*.98),o.c,o.tip,fur,8,.6,1.,low=o.c2,skip=lambda p,n_:n_[0]*k<-.6 and p[1]>y-.4)
        if not fur: sleeve(m,[A(j)+A((0,r*.9,0)),e,h_],(r*1.12,r*.96),o.c,o.tip,'scale',7,.72,1.05,skip=lambda p,n_:n_[0]*k<-.5 or n_[2]>.75)
        m.ring((k*(2.93*G+.22),y-1.15*al,.98),r*1.12,.17,o.g,9,(0,1,-.5))
    [leg(q,n,k*1.15*G,2.2*H+.6,-.1,(.95 if hd_ else 1)*(.7+.3*G),foot,o,hd_,fur) for n,k,hd_ in(('BL',1,1),('BR',-1,1))]
    if belly and fur: [b.blade((S(a)*1.5*G*w_,y+h2,.45*G+1.62*G*math.sqrt(max(0,1-((h2+.25)/2.15)**2))*C(a)),(S(a),.05,C(a)),(0,-1,0),.62,.85,hexc(o.c3)*SH[(i+j_)%5],hexc(mix(o.c3,'#ffffff',.3)),'fur',.1,.12) for j_,(h2,w_) in enumerate(((1.35,.9),(.7,1.05),(0.,1.1),(-.7,1.08),(-1.3,.95))) for i,a in enumerate(range(-52+13*(j_%2),53,26))]
    wear(q,'biped',y,R,G)
    tail(q,tl,y-1.4,-1.5*G,o,ts)
    q.spine=[((0,y+R[1]*t,-R[2]*math.sqrt(1-t*t)),(0,.45+t*.5,-1),1-.3*abs(t)) for t in(.72,.42,.1,-.22,-.52)]; q.big=((0,y+.5,-R[2]*.95),(0,.12,-1),G); q.chest=((0,y+.75,R[2]*.98),G); q.wide=(R[0],y,0)
def bird(q,hd='beak',neck=0.,H=1.,G=1.,hs=.92,crest='spikes',tl='fan',fly=1.,act='bird',ts=1.,foot=None,mn=0):
    o=q.o; q.act=act; b=q('Body'); y=2.*H+2.6; R=(2.45*G,2.35*G,2.9*G); c=(0,y,-.2); b.ball(c,1,o.c,R,64); b.ball((0,y-.3,.4),1,o.c3,(2.05*G,2.*G,2.55*G),36)
    coat(b,c,(R[0]*1.01,R[1]*1.01,R[2]*1.01),o.c,o.tip,'feather','z',7,1.,1.4,skip=lambda p,n:p[1]<y-1.3*G and p[2]>-1.); coat(b,(0,y-.2,.5),(2.05*G,1.95*G,2.6*G),o.c3,mix(o.c3,'#ffffff',.4),'feather','y',4,.85,1.,front=0,skip=lambda p,n:n[2]<.45)
    at=(0,y+2.9*G+neck,1.7*G+.15*neck); m=q('Head',(0,y+1.1*G,1.2*G)); m.path([(0,y+.9*G,1.*G),(0,y+1.8*G+neck*.45,1.75*G+.1*neck),(0,at[1]-.6,at[2]-.3)],1.35*G if neck<1 else .95*G,o.c,1.25*hs if neck<1 else .75*G,9)
    if neck>=1: coat(m,(0,(y+.9*G+at[1])/2,1.6*G),(.95*G,neck*.6+1.2,.95*G),o.c,o.tip,'feather','y',5,.75,1.,front=0)
    head(q,hd,at,hs,None,None,IV,(0,y+1.1*G,1.2*G),fur='feather'); T=(0,at[1]+1.65*hs,at[2])
    if crest=='spikes': [m.lock((i*.4,T[1]-.2,T[2]-.2*abs(i)),(i*.32,1,-.5),(0,.2,-1),1.9*hs,.65,.4,hexc(o.c2)*SH[i+2],hexc(o.a)) for i in(-1,0,1)]
    if crest=='comb': [m.ball((0,T[1]+.25-.1*abs(i),T[2]+.7-.62*(i+1)),.55,'#e8322a',(.55,1.15,.8),14) for i in(-1,0,1,2)]; [m.ball((k*.35,at[1]-1.35,at[2]+1.65),.36,'#e8322a',(.8,1.5,.8),10) for k in(1,-1)]
    if crest=='fan': [m.lock((i*.2,T[1]-.2,T[2]-.2),(i*.42,1,-.25),(0,0,-1),2.3*hs,.38,.25,hexc(o.c2),hexc(o.a)) for i in range(-2,3)]
    if crest=='tufts': [m.lock((k*1.1,T[1]-.4,T[2]),(k*.75,1,-.15),(0,0,-1),1.8*hs,.7,.4,hexc(o.c),hexc(o.a)) for k in(1,-1)]
    if mn: mane(m,(0,at[1]-.7,at[2]-.3),1.5*hs,o.c2,o.a,11,1.3*hs,.7)
    wings(q,'feather',2.05*G,y+.9*G,.6,.92*fly,o); tail(q,tl,y+.3,-2.6*G,o,ts*.95)
    for n,k in(('BL',1),('BR',-1)):
        x=1.15*G; m=q(n,(k*x,y-1.7*G,0)); m.ball((k*x,y-1.9*G,-.1),.95*G,o.c2,(1,1.1,1),16); m.rod((k*x,y-2.2*G,0),(k*(x+.1),.4,-.1),.32,o.a,.28,6)
        if foot=='web': m.hull([(k*(x+.1),.45,-.3),(k*(x+.1)-1.,.02,1.5),(k*(x+.1)+1.,.02,1.5),(k*(x+.1),.02,1.8),(k*(x+.1),.02,-.5)],o.a)
        else: [m.horn((k*(x+.1),.28,-.1),(i*.55,-.08,1),1.55,.27,o.a,5) for i in(-1,0,1)]; m.horn((k*(x+.1),.28,-.1),(0,-.05,-1),1.,.24,o.a,5)
    q.spine=[((0,y+R[1]*math.sqrt(1-t*t),-.2+R[2]*t),(0,1,-.4),.8) for t in(.1,-.2,-.5)]; q.big=((0,y+R[1],-.8),(0,1,-.3),.85*G); q.chest=((0,y+.2,-.2+R[2]*1.02),G)
def pincer(m,p,k,o,g=1.):   # a palm with scales and two bent jaws with teeth, open
    m0,m=m,Soup(); W=lambda x,y,z:(p[0]+k*x,p[1]+.1+y,p[2]+z); m.ball(W(.05,0,.55),1.5,o.c,(1.02,.85,1.),34)
    coat(m,W(.05,0,.55),(1.55,1.29,1.52),o.c,o.tip,'scale','z',4,.85,.9,skip=lambda q,n:n[1]<-.25,span=125)
    m.ring(W(0,-.05,-.75),.85,.2,o.a,10,(0,0,1))
    for P,r,c,t in(([W(.75,0,1.2),W(1.6,.1,2.2),W(1.5,.12,3.4),W(.45,.1,4.5)],.88,o.c,o.a),([W(-.7,-.05,1.2),W(-1.4,-.05,2.),W(-1.25,0,3.),W(-.35,.05,3.9)],.68,o.c2,o.a)):
        m.path(P,r,c,.1,8); inn=-1 if P[1][0]*k>p[0]*k else 1
        for f in(.42,.56,.7,.84): q=along(P,f); m.horn(q+A((k*inn*r*(.95-f)*.9,0,0)),(k*inn,0,.25),.55,.2,'#fffbe8',4)
        for f in(.2,.42,.62): q=along(P,f); m.horn(q+A((-k*inn*.1,r*(1-f*.8)*.8,0)),(-k*inn*.45,1,.1),.75-.4*f,.26,t,5)
    m0.L['Body']+=[((T-A(p))*g+A(p),c) for T,c in m.L['Body']]
def shell(m,c,R,col,edge,n=34,keep=None):   # plates with a raised middle and a dark seam
    c,R=A(c,float),A(R,float); sq=lambda v:math.sqrt(max(v,0))
    for i in range(n):
        y=1-.92*(i+.5)/n; r=sq(1-y*y); a=i*137.5; u=A((r*S(a),y,r*C(a))); p=c+u*R; nn=nz(u/R); x=nz(np.cross(nn,(.2,.1,1.))); z=np.cross(nn,x); w=1.02*sq(34/n)*R.mean()/3.4; v=SH[i%5]*.55+.45
        if keep and keep(p,nn): continue
        m.hull([p+(x*C(b)+z*S(b))*w-nn*.2 for b in range(0,360,60)]+[p+(x*C(b)+z*S(b))*w*.92+nn*.1 for b in range(0,360,60)],hx(hexc(edge)*v),var=.02)
        m.hull([p+(x*C(b)+z*S(b))*w*.78+nn*.05 for b in range(0,360,60)]+[p+(x*C(b)+z*S(b))*w*.45+nn*.36 for b in range(0,360,60)],hx(np.clip(hexc(col)*v,0,1)),var=.07)
def crawler(q,kind='beetle',G=1.,hc=IV):
    o=q.o; q.act='scorpion' if kind=='scorpion' else 'spider'; b=q('Body'); h=q('Head',(0,3.8,2.)); y=4.1
    if kind=='beetle': b.ball((0,y+.3,-1.2),1,o.c,(3.1*G,2.5*G,3.5*G),64); b.ball((0,y-.3,1.6),1,o.c2,(2.2,1.6,1.5),30); b.path([(0,y+.3+2.55*G*math.sqrt(1-t*t),-1.2+3.55*G*t) for t in(.85,.5,.15,-.2,-.55,-.9)],.15,o.dk,n=5); top=(y+.3,2.5*G,3.5*G,-1.2)
    elif kind=='ant': b.ball((0,y+.6,-3.),1,o.c,(2.1*G,1.9*G,2.5*G),48); b.ball((0,y,-.3),1.25,o.c2,(1,1,1.1),26); b.ball((0,y,1.5),1.2,o.c,(1,1,1.05),24); top=(y+.6,1.9*G,2.5*G,-3.)
    elif kind=='scorpion': b.ball((0,y-.3,-.6),1,o.c,(2.5*G,1.6*G,3.3*G),56); [b.path([(2.52*G*math.sqrt(1-t*t)*S(a),y-.3+1.62*G*math.sqrt(1-t*t)*C(a),-.6+3.3*G*t) for a in range(-90,91,30)],.17,o.dk,n=5) for t in(-.55,-.2,.15,.5)]; top=(y-.3,1.6*G,3.3*G,-.6)
    elif kind=='lobster': b.ball((0,y,.1),1,o.c,(2.7*G,2.15*G,2.9*G),60); b.ball((0,y-.5,.2),1,o.c3,(2.45*G,1.8*G,2.7*G),36); coat(b,(0,y,.1),(2.75*G,2.2*G,2.95*G),o.c,o.tip,'scale','z',4,1.35,1.25,skip=lambda p,n:p[1]<y+.1,span=100); [b.ball((0,y-.3+.1*i,-2.1-1.05*i),1.6-.2*i,o.c if i%2 else o.c2,(1.1,.85,.75),24) for i in range(4)]; top=(y,2.15*G,2.9*G,.1)
    else: b.ball((0,y+.9,-2.4),1,o.c,(2.7*G,2.5*G,3.*G),60); b.ball((0,y,.9),1.6,o.c2,(1.05,.9,1.1),30); top=(y+.9,2.5*G,3.*G,-2.4)
    if kind=='spider' : coat(b,(0,top[0],top[3]),(2.72*G,top[1],top[2]),o.c,o.tip,'fur','z',6,.95,1.2,skip=lambda p,n:p[1]<top[0]-.4)
    else: [b.ball((x*G,top[0]+top[1]*.93*math.sqrt(max(0,1-(x*G/(top[1]*1.25))**2-((z-top[3])/top[2])**2)),z),.55,o.a,(1,.45,1),14) for x,z in((1.35,top[3]+.8),(-1.35,top[3]+.8),(1.55,top[3]-1.),(-1.55,top[3]-1.),(0,top[3]-1.9),(0,top[3]+1.7))]
    if kind!='spider': skin(b,'wart' if kind in('ant','scorpion') else 'chip',mix(o.c,'#ffffff',.14),lambda p,n:p[1]<y-.4,34,.8,.95); coat(b,(0,top[0],top[3]),((2.55 if kind!='beetle' else 3.15)*G,top[1]*1.01,top[2]*1.01),o.c,o.tip,'scale','z',4,1.2,1.1,skip=lambda p,n:p[1]<top[0]-.2 or kind=='beetle' and abs(p[0])>2.2,span=95) if kind in('scorpion','ant') else None
    if kind=='beetle': shell(b,(0,y+.3,-1.2),(3.12*G,2.52*G,3.52*G),o.c,mix(o.dk,o.c,.25),40,lambda p,n:p[2]>1.4)
    h.ball((0,y,2.95),1.6,o.c2 if kind=='beetle' else o.c,(1.15,.98,1),36); eyes(h,.75,y+.5,4.2,.82,o.e,o.dk); mouth(h,y-.55,4.4,1.3,k=.7)
    if kind in('ant','beetle','lobster'): [h.path([(k*.6,y+1.35,3.3),(k*1.3,y+2.9,4.),(k*2.,y+3.5,5.1)],.16,o.dk,.12,5) for k in(1,-1)]; [h.ball((k*2.,y+3.5,5.1),.32,o.a,n=10) for k in(1,-1)]
    if kind in('ant','beetle','spider'): [h.path([(k*.8,y-.8,4.),(k*1.25,y-1.2,4.9),(k*.45,y-1.35,5.6)],.4,hc,.05) for k in(1,-1)]
    if kind=='beetle': h.horn((0,y+1.2,3.6),(0,.9,.7),2.6,.55,hc,7,(0,.2,-.4))
    q.hat=((0,y+1.45,2.9),1.35)
    if kind=='scorpion':
        t=q('Tail',(0,y,-3.4*G)); P=[(0,y,-3.4),(0,y+1.6,-5.),(0,y+3.6,-5.3),(0,y+5.3,-4.2),(0,y+5.9,-2.6)]; [t.ball(p,1.05-.11*i,o.c if i%2 else o.c2,n=20) for i,p in enumerate(P)]; t.path(P,.6,o.c,.45); t.horn((0,y+5.9,-2.4),(0,-.35,1),2.1,.55,o.a,7,(0,-.4,0))
    for n,k,zz in(('FL',1,(1.7,.7)),('FR',-1,(1.7,.7)),('BL',1,(-.5,-1.6)),('BR',-1,(-.5,-1.6))):
        m=q(n,(k*1.35,y-.1,zz[0]*.6))
        for i,z in enumerate(zz):
            if kind in('scorpion','lobster') and n[0]=='F' and i==0:
                a,e,p=(k*1.5,y,1.8),(k*3.4,y+.2,3.),(k*3.3,y+.1,4.6); m.path([a,e,p],.72,o.c2,.62); m.ball(e,.85,o.a,n=16); m.horn(A(e)+A((0,.5,0)),(k*.4,1,0),1.1,.32,o.c3,5); pincer(m,p,k,o); continue
            a,j,e=(k*1.2,y-.1,z*.9),(k*3.7,y+(2. if kind=='spider' else 1.),z*1.75),(k*4.9,2.1,z*2.3); m.rod(a,j,.6,o.c2,.5,8); m.ball(j,.68,o.a,n=14); m.horn(A(j)+A((0,.35,0)),(k*.3,1,0),.95,.28,o.c3,5); m.rod(j,e,.55,o.c,.42,8); m.ring(A(j)*.45+A(e)*.55,.56,.12,o.c2,8,A(e)-A(j)); m.ball(e,.48,o.c2,n=11); m.rod(e,(k*5.4,0,z*2.55),.44,o.dk,.05,7)
            sleeve(m,[A(a)*.75+A(j)*.25,j],(.62,.54),o.c if kind=='spider' else o.c2,o.tip,'fur' if kind=='spider' else 'scale',3,.55,.75); sleeve(m,[j,e],(.6,.46),o.c,o.tip,'fur' if kind=='spider' else None,4,.5,.8)
    q.spine=[((0,top[0]+top[1]*math.sqrt(1-t*t),top[3]+top[2]*t),(0,1,-.2),.8) for t in(.35,0,-.35,-.65)]; q.big=((0,top[0]+top[1],top[3]),(0,1,0),.9*G); q.chest=None
mix2=lambda a,b,k=.45:a*(1-k)+b*k
def cobra(h,o,G=1.):   # the hood grows out of the neck: a bent shield with scales on both sides, a drawing and a rim; never one flat plate
    ys=(3.,4.6,6.6,8.8); zs=(.35,.1,.9,1.1); prof=lambda v:float(np.interp(v,(0,.15,.35,.55,.72,.88,1),(1.1,1.8,3.1,3.95,4.,3.2,1.7)))*G
    def P(u,v,f=0.):   # u: from side to side, v: from below, f: 0 the back, 1 the front
        y=3.2+5.3*v; z=float(np.interp(y,ys,zs)); e=abs(u); t=.95*(1-e**1.5)+.2
        return A((prof(v)*math.sin(u*1.35)/math.sin(1.35),y-.25*e*e,z-1.12*(1-e*e)+.75*e**3+t*f))
    U=[-1+i/4 for i in range(9)]; Vv=[i/7 for i in range(8)]
    for a,b in zip(U,U[1:]):
        for c,e in zip(Vv,Vv[1:]): h.hull([P(x,y,f) for x in(a,b) for y in(c,e) for f in(.06,.94)],mix(o.c,o.c2,.5),var=.02)
    c1,c2,ac,tp,dk=hexc(o.c),hexc(o.c2),hexc(o.a),hexc(o.tip),hexc(o.dk)
    for side in(0,1):
        rows=11 if side else 12
        for i in range(rows):
            v=.99-.95*i/(rows-1); w=prof(v); n=max(int(w*(2.9 if side else 2.6)),4)
            for j in range(n):
                u=((j+.5*(i%2))/(n-.5)*2-1)*.93
                if abs(u)>.95 or side and abs(u)<.3 and v<.85: continue   # the bars of the belly lie there
                p=P(u,v,side); nn=nz(np.cross(P(min(u+.04,1),v,side)-P(max(u-.04,-1),v,side),P(u,min(v+.03,1),side)-P(u,max(v-.03,0),side)))*(1 if side else -1)
                r=math.hypot((abs(u)-.63)*1.5,(v-.6)*1.9)   # the front: two eyes; the back: arrows
                k=(dk if r<.15 else ac if r<.36 else c2) if side else (ac if abs((v+.32*abs(u))%.36-.12)<.055 else c1)
                h.blade(p,nn,(u*.35,-1,0),*((1.08,.95) if side else (1.,1.05)),k*(SH[(i*3+j)%5]*.5+.5),mix2(k,tp,.22 if side else .4),'scale',.07 if side else .11,.09 if side else .18)
    for k in(1,-1):   # the rim: thick locks that point down and out
        for i in range(9): v=.06+.88*i/8; q=(P(k,v,0)+P(k,v,1))/2; h.lock(q-A((k*.2,0,0)),(k*.8,-.6 if v<.75 else .25,.05),(0,0,1),.85,.78,.42,ac*(SH[i%5]*.5+.5),mix2(ac,tp,.5),.05)
def snake(q,hood=True,G=1.,hd='lizard',kind='snake'):
    o=q.o; q.act='snake'; b=q('Body'); h=q('Head',(0,3.,.6))
    if kind=='snake':
        for R,y,r in((3.3,.95,1.05),(2.5,2.4,.95)): P=[(R*G*C(a),y+.0012*a,-.6+R*G*S(a)) for a in range(0,361,30)]; b.path(P,r,o.c,r,8); [b.box((R*G*C(a)*1.02+0,y+.95*r,-.6+R*G*S(a)*1.02),(1.05,.3,1.05),o.a if a%90==0 else o.c2,(0,-a,0),.1) for a in range(0,360,45)]
        [b.blade((3.95*C(a),1.35,-.6+3.95*S(a)),(C(a),.5,S(a)),(-S(a),0,C(a)),1.05,1.25,hexc(o.c)*SH[i%5],hexc(o.tip),'scale') for i,a in enumerate(range(0,360,16))]
        P=[(0,2.6,.4),(0,4.6,.1),(0,6.6,.9)]; h.path(P,1.3*G,o.c,1.1,9); [h.box((0,3.5+.8*i,1.25+(.1 if i<2 else .5)),(1.5,.55,.5),o.c3,(-8,0,0),.12) for i in range(4)]; coat(h,(0,5.,.3),(1.25,2.3,1.25),o.c,o.tip,'scale','y',5,.8,.9,front=60)
        if hood: cobra(h,o,G)
        t=q('Tail',(0,1.4,-3.4)); t.path([(0,1.,-3.6),(.6,1.2,-4.8),(1.,2.4,-5.6),(.7,3.6,-5.9)],.75,o.c,.2); [t.ball((.72-.02*i,3.7+.5*i,-5.9),.5-.08*i,o.a,(1,.6,1),12) for i in range(3)]; at=(0,7.6,1.3)
    else:   # a caterpillar: rings on little feet
        [b.ball((.35*math.sin(i*1.4),2.2+(.35 if i%2 else 0),1.4-1.9*i),1.75-.1*i,o.c if i%2 else o.c2,(1.1,1,.85),36) for i in range(4)]; [coat(b,(.35*math.sin(i*1.4),2.2+(.35 if i%2 else 0),1.4-1.9*i),((1.75-.1*i)*1.12,(1.75-.1*i)*1.02,(1.75-.1*i)*.88),o.c if i%2 else o.c2,o.tip,'scale','z',3,.85,.95,skip=lambda p,n:p[1]<1.2,span=125) for i in range(4)]; [b.ball((k*1.2,.45,1.4-1.9*i),.6,o.dk,(1,.8,1.2),12,low=0) for k in(1,-1) for i in range(4)]
        [b.lock((.8*S(a),3.4,1.4-1.9*i),(S(a)*.6,1,-.35),(0,.2,-1),1.4,.5,.3,hexc(o.a)*SH[(i+a//30)%5],hexc(o.tip)) for i in range(4) for a in(-50,0,50)]; h.path([(0,2.6,1.2),(0,4.4,2.)],1.45,o.c,1.3,9); t=q('Tail',(0,2.4,-4.6)); t.ball((0,2.3,-5.),1.15,o.c,n=22); t.horn((0,2.8,-5.4),(0,1,-1),1.6,.45,o.a); at=(0,5.6,2.4)
    head(q,hd,at,.95*G,None,None,IV,(0,3.,.6),fur='scale' if kind=='snake' else 'fur',hatup=0)
    if kind!='snake': [h.path([(k*.6,at[1]+1.4,at[2]),(k*1.2,at[1]+2.8,at[2]+.2)],.17,o.dk,.12,5) for k in(1,-1)]; [h.ball((k*1.2,at[1]+3.,at[2]+.2),.42,o.a,n=12) for k in(1,-1)]
    q.spine=[((0,5.6-1.1*i,-1.),(0,.3,-1),.7) for i in range(3)] if kind=='snake' else [((0,3.9,-.5-1.9*i),(0,1,-.2),.75) for i in range(3)]; q.big=((0,4.2,-.9),(0,.2,-1),.8) if kind=='snake' else ((0,4.,-2.4),(0,1,-.1),.9); q.chest=None
def cottage(b,c,o):   # beams, a door, windows with shutters and tiles on the snail's house
    b.box((1.,c[1]+4.35,c[2]-1),(1.1,.3,1.1),o.g,bev=.08)
    wd='#8a5424'; [b.box((x*1.9,c[1]-.05,c[2]+z*1.95),(.42,3.8,.42),wd,bev=.1) for x in(1,-1) for z in(1,-1)]; [b.box((x*1.95,c[1]-1.7,c[2]),(.3,.4,3.9),wd,bev=.08) for x in(1,-1)]; z=c[2]-2.
    [b.box(((i-1.5)*.42,c[1]-.75,z-.05),(.4,2.1,.24),mix(wd,'#d09a50',.3*(i%2)),bev=.07) for i in range(4)]; b.path([(-1.,c[1]-1.8,z-.08),(-1.,c[1]+.35,z-.08),(0,c[1]+.75,z-.08),(1.,c[1]+.35,z-.08),(1.,c[1]-1.8,z-.08)],.17,o.g,n=6); b.ball((.5,c[1]-.8,z-.24),.16,GOLD,n=8)
    [b.box((k*2.03,c[1]+.2,c[2]+zz),(.16,1.3,.3),o.c2,bev=.05) for k in(1,-1) for zz in(1.68,.32,-.32,-1.68)]; [b.box((k*2.08,c[1]+.2,c[2]+zz),(.1,.12,1.),IV,bev=.03) for k in(1,-1) for zz in(1,-1)]
    for k in(1,-1):
        for r_ in range(4):
            for i in range(5): f_=(r_+.25)/4; b.blade((k*(2.5*f_+.1),c[1]+4.05-2.2*f_,c[2]+(i-2+(.5 if r_%2 else 0)*.8)*.98),(k*.66,.75,0),(k*.75,-.66,0),1.05,.95,hexc(o.c2)*SH[(r_*2+i)%5],np.clip(hexc(o.c2)*1.25,0,1),'scale',.12,.12)
    b.rod((0,c[1]+4.05,c[2]-2.4),(0,c[1]+4.05,c[2]+2.4),.26,mix(o.c2,'#ffffff',.25),n=6)
def snail(q,G=1.,hd='none',shell='swirl'):
    o=q.o; q.act='snail'; b=q('Body'); b.ball((0,1.3,-.3),1,o.c,(2.1*G,1.5,4.9),56,low=0); [b.ball((k*1.9*G,.5,3.3-1.6*i),.65,o.c2,(1,.6,1.2),12,low=0) for k in(1,-1) for i in range(5)]
    c=(0,4.6,-1.3); skin(b,'wart',o.c2,lambda p,n:p[1]<.5 or n[1]>.93,30,.75,.8)
    if shell=='swirl':
        b.ball(c,1,o.a,(2.4*G,3.,3.1),70); [b.path([(k*(2.1+.07*i)*G*1.,c[1]+(2.5-.28*i)*S(a),c[2]+(2.5-.28*i)*C(a)) for i,a in ((j/2,40*j) for j in range(16))],.26,o.c2,.2,5) for k in(1,-1)]; coat(b,c,(2.4*G,3.02,3.12),o.a,mix(o.a,'#ffffff',.35),'scale','z',6,1.05,1.05,skip=lambda p,n:abs(n[0])>.62 or n[1]<-.2,span=60)
    elif shell=='cone': [b.rod((0,c[1]-1.6+1.35*i,c[2]-.1*i),(0,c[1]-.2+1.35*i,c[2]-.1*i),2.7-.6*i,o.a if i%2 else o.c2,2.3-.6*i,12) for i in range(4)]; b.horn((0,c[1]+3.6,c[2]-.4),(0,1,-.1),1.5,.4,o.a); [b.horn((2.3*S(a),c[1]-.6,c[2]+2.3*C(a)),(S(a),.4,C(a)),1.1,.4,o.a) for a in range(0,360,60)]
    elif shell=='house': b.box((0,c[1],c[2]),(3.9,3.8,4.),o.a,bev=.3); b.hull([(k*2.5,c[1]+1.8,c[2]+z) for k in(1,-1) for z in(2.5,-2.5)]+[(0,c[1]+4.,c[2]+z) for z in(2.3,-2.3)],o.c2); [b.box((k*1.95,c[1]+.2,c[2]+z),(.2,1.1,1.),'#ffe9a0',neon=True,bev=.05) for k in(1,-1) for z in(1,-1)]; b.box((1.,c[1]+3.4,c[2]-1),(.8,1.8,.8),o.dk); cottage(b,c,o)
    elif shell=='drum': b.rod((-2.2,c[1],c[2]),(2.2,c[1],c[2]),2.8,o.a,2.8,14); [b.ring((k*2.1,c[1],c[2]),2.8,.28,o.g,14,(1,0,0)) for k in(1,-1)]; [b.rod((k*2.2,c[1],c[2]),(k*2.4,c[1],c[2]),2.4,o.c3,2.2,14) for k in(1,-1)]
    h=q('Head',(0,2.2,3.)); h.path([(0,1.4,2.8),(0,3.2,3.7),(0,4.6,4.)],1.35,o.c,1.15,9); head(q,hd,(0,5.2,4.1),.95,None,None,IV,(0,2.2,3.),fur='scale'); [h.path([(k*.7,6.6,4.),(k*1.2,8.2,4.2)],.24,o.c,.2,6) for k in(1,-1)]; [h.ball((k*1.25,8.5,4.25),.55,o.a,n=14) for k in(1,-1)]
    q('Tail',(0,1,-4.)).horn((0,.9,-4.),(0,.05,-1),2.2,1.1,o.c,8); q.hat=((0,6.8,3.9),1.2); q.spine=[]; q.big=None; q.chest=None
def floater(q,kind='jelly',G=1.):
    o=q.o; b=q('Body'); h=q('Head',(0,6,.8)); q.act='ghost'; q.spine=[]; q.big=None; q.chest=None
    if kind=='jelly':
        b.ball((0,6.6,0),1,o.c,(3.3*G,2.9,3.2*G),76,low=5.9,var=.03); b.ring((0,5.95,0),3.1*G,.42,o.a,16); coat(b,(0,6.5,0),(3.32*G,2.95,3.22*G),o.c,o.tip,'scale','y',4,1.05,1.1,front=50); eyes(h,1.1,7.3,2.75,1.1,o.e,o.dk)
        [b.ball((2.2*C(a),5.6,2.2*S(a)),.85,o.c2,n=14) for a in range(0,360,45)]; t=q('Tail',(0,5.6,-.4)); [t.path([(1.5*S(a),5.6,1.4*C(a)),(2.*S(a+20),3.9,1.8*C(a+20)),(1.5*S(a-10),2.3,1.5*C(a-10)),(2.*S(a+15),.9,1.9*C(a+15))],.42,o.a if a%80 else o.c2,.08,6) for a in range(0,360,40)]
        for n,k in(('FL',1),('FR',-1)): q(n,(k*2.6,5.8,.6)).path([(k*2.5,5.7,.6),(k*3.7,4.6,1.4),(k*3.5,3.4,2.6),(k*4.2,3.,3.6)],.62,o.c2,.2)
        q.hat=((0,9.2,0),1.6)
    elif kind=='bat':
        q.act='fly'; b.ball((0,5.4,0),1,o.c,(2.2*G,2.4,2.),54); coat(b,(0,5.4,0),(2.22*G,2.42,2.02),o.c,o.tip,'fur','y',6,.95,1.15,front=0); head(q,'cat',(0,8.,.7),1.05,'big',None,IV,(0,6.8,.2)); wings(q,'bat',1.8,6.2,-.3,1.05*G,o); [q(n,(k*.9,3.6,0)).path([(k*.9,3.6,0),(k*1.,2.4,.3)],.4,o.c2,.3) or [q(n).horn((k*1.+i*.25,2.3,.4),(i*.3,-.6,1),.8,.17,IV) for i in(-1,0,1)] for n,k in(('BL',1),('BR',-1))]
    elif kind=='bee':
        q.act='fly'; [b.ball((0,5.4-.12*i,.9-1.25*i),(1.9,2.15,1.9,1.35)[i]*G,o.c if i%2==0 else o.a,(1,1,.72),40) for i in range(4)]; b.horn((0,5.,-3.6),(0,-.1,-1),1.7,.5,o.dk); coat(b,(0,5.5,1.),(1.95,1.95,1.5),o.c,o.tip,'fur','z',3,.9,1.1); head(q,'none',(0,6.,2.7),.95,None,None,IV,(0,5.8,1.4),fur=None); [h.path([(k*.5,7.5,2.9),(k*1.,8.8,3.4)],.16,o.dk,.12,5) for k in(1,-1)]; [h.ball((k*1.,9.,3.5),.38,o.a,n=12) for k in(1,-1)]; wings(q,'bug',1.1,6.9,.2,1.05,o)
        for n,k in(('FL',1),('FR',-1)): q(n,(k*1.2,4.4,1.4)).path([(k*1.2,4.5,1.4),(k*1.9,3.4,2.1),(k*1.5,2.6,2.7)],.32,o.dk,.12,6)
        for n,k in(('BL',1),('BR',-1)): q(n,(k*1.1,4.,-.6)).path([(k*1.1,4.1,-.6),(k*1.7,2.8,-.9),(k*1.3,2.,-.5)],.32,o.dk,.12,6)
    elif kind=='butterfly':
        q.act='fly'; b.path([(0,7.,1.),(0,5.4,.1),(0,3.6,-.9)],1.15,o.c,.4,9); [b.ring((0,6.2-.9*i,.55-.5*i),1.08-.2*i,.15,o.a,9,(0,1,.5)) for i in range(3)]; coat(b,(0,6.6,.7),(1.35,1.25,1.3),o.c,o.tip,'fur','y',3,.8,1.,front=0); head(q,'none',(0,8.1,1.4),.88,None,None,IV,(0,7.,1.),fur=None); [h.path([(k*.5,9.5,1.4),(k*1.2,11,1.8),(k*1.9,11.2,2.4)],.15,o.dk,.12,5) for k in(1,-1)]
        for n,k in(('WL',1),('WR',-1)):
            m=q(n,(k*.8,6.4,.1))
            eye=lambda v0,c:lambda u,v,f_:(lambda r:o.dk if r<.17 else o.c3 if r<.36 else c if r<.6 else o.dk if abs(u)>.74 or v>.9 else None)(math.hypot(u*.9,(v-v0)*2.1))
            lobe(m,[(k*.7,6.7,.05),(k*2.5,8.1,-.1),(k*4.1,9.4,-.45),(k*5.4,10.1,-1.)],(k*.65,-.75,0),1.9,(.35,.85,1.1,1.05,.5),o.c2,o.c2,o.tip,o.dk,'scale',.3,.14,11,.8,.95,eye(.6,o.a),.5)
            lobe(m,[(k*.7,6.1,0),(k*2.1,5.,-.1),(k*3.2,3.6,-.35),(k*3.7,2.3,-.7)],(k*.75,.65,0),1.35,(.35,.9,1.15,.95,.35),o.a,o.a,o.tip,o.dk,'scale',.28,.14,8,.74,.9,eye(.55,o.c2),.45)
            m.path([(k*.6,6.5,.15),(k*2.4,8.2,.1),(k*4.,9.5,-.25)],.2,o.dk,.08,6)
    elif kind=='eye':
        q.act='fly'; b.ball((0,6,0),2.9*G,'#fff6ee',n=80,var=.02); b.ball((0,6,-.22*G),2.86*G,o.c,n=60); coat(b,(0,6,0),(2.95*G,2.95*G,2.95*G),o.c,o.tip,'scale','z',6,1.1,1.2,skip=lambda p,n:p[2]>.9,span=180); h.rod((0,6,2.4*G),(0,6,2.85*G),1.65,o.e,1.5,14,neon=True); h.box((0,6,2.95*G),(.75,1.9,.35),INKY,bev=.15); h.hull([(k*x,y,z) for k in(1,-1) for x,y,z in((2.6,8.4,1.2),(0,7.3,3.2),(2.4,7.7,2.2),(0,8.4,2.2))],o.dk); wings(q,'bat' if G<1.02 else 'feather',2.4,6.6,-.4,.95,o); t=q('Tail',(0,4,-1.5)); t.path([(0,4.2,-1.4),(0,2.8,-2.6),(.4,1.6,-3.)],.7,o.c,.08); q.hat=((0,8.7,0),1.5)
    elif kind=='fish':   # hangs in the air and swims there
        b.ball((0,5.6,0),1,o.c,(2.3*G,2.8,3.3),66); b.ball((0,5.,.3),1,o.c3,(2.,2.4,3.),40); coat(b,(0,5.6,0),(2.33*G,2.83,3.33),o.c,o.tip,'scale','z',7,1.05,1.1,skip=lambda p,n:p[2]>1.7 or p[1]<4.4,span=130); eyes(h,1.25,6.6,2.5,1.05,o.e,o.dk,24); mouth(h,4.9,3.15,2.2,n=5); fan(b,[((0,8.2-.2,1.3-.5*i),(0,8.2+2.3*(.55-.06*i),1.3-.35-.5*i-.2*i),(0,8.2+2.3*(1-.17*i),1.3-1.-(.5+.28)*i)) for i in range(5)],o.a,o.c2,.16,.1,.16,3,4); tail(q,'fish',5.6,-2.8,o,1.1)
        for n,k in(('FL',1),('FR',-1)): fan(q(n,(k*2.,5.2,.6)),[((k*1.9,5.5-.25*i,.7-.1*i),(k*3.3,6.1-.62*i,-.05),(k*(4.9-.3*i),6.7-1.*i,-.9)) for i in range(4)],o.a,o.c2,.17,.28,.2,3,4)
        q.hat=((0,8.2,1.2),1.3)
    elif kind=='ray':
        q.act='fly'; b.ball((0,5.4,0),1,o.c,(2.6*G,1.15,3.2),54); coat(b,(0,5.4,0),(2.6*G,1.2,3.2),o.c,o.tip,'scale','z',6,1.,1.1,skip=lambda p,n:p[1]<5.4 or p[2]>1.8,span=90); eyes(h,1.1,6.4,2.3,.95,o.e,o.dk); mouth(h,4.95,3.,1.8)
        for n,k in(('WL',1),('WR',-1)): m=q(n,(k*2.2,5.4,0)); lobe(m,[(k*1.4,5.4,-.1),(k*3.6,5.85,-.3),(k*5.4,6.4,-.9),(k*7.3,6.3,-2.2)],(0,0,-k),2.5,(1.,1.02,.85,.55,.1),o.c2,o.c3,o.tip,o.a,'scale',.62,.12,9,1.05,1.2,rl=.6,paint=lambda u,v,f_:(o.a if .2<math.hypot((u-.1)*1.1,(v-.42)*2.)<.42 else o.dk if math.hypot((u-.1)*1.1,(v-.42)*2.)<.2 else None) if not f_ else None,face=(0,-1,0)); [m.horn((k*(2.5+1.*i),6.+.2*i,1.6-.75*i),(k*.2,1,-.2),.75,.24,o.a,5) for i in range(3)]
        t=q('Tail',(0,5.4,-2.8)); t.path([(0,5.4,-2.8),(.2,5.2,-4.6),(-.1,5.6,-6.2),(0,6.2,-7.4)],.5,o.c,.08); t.horn((0,6.2,-7.),(0,1,-.4),1.3,.3,o.a); q.hat=((0,6.5,.6),1.3)
    elif kind=='squid':
        b.ball((0,7.,0),1,o.c,(2.5*G,3.6,2.4),72); coat(b,(0,7.,0),(2.53*G,3.65,2.43),o.c,o.tip,'scale','y',6,1.05,1.1,front=58); [fan(b,[((k*1.9,9.5-.55*i,0),(k*(3.3-.05*i),10.3-.85*i,-.2),(k*(4.9-.35*i),11.2-1.25*i,-.6)) for i in range(4)],o.a,o.c2,.17,.25,.2,3,4) for k in(1,-1)]; eyes(h,1.1,6.2,2.05,1.1,o.e,o.dk); q.act='spider'
        for n,k,s in(('FL',1,1),('FR',-1,1),('BL',1,-1),('BR',-1,-1)):
            m=q(n,(k*1.1,4.2,s*.9)); [m.path([(k*(.7+.7*i),4.4,s*(1.3-.6*i)),(k*(2.+1.*i),2.9,s*(2.2-.7*i)),(k*(2.7+1.2*i),.8,s*(2.8-.6*i)),(k*(3.7+1.2*i),.35,s*(3.5-.8*i)),(k*(4.1+1.2*i),1.3,s*(3.8-.8*i))],.82,o.c2 if i else o.c,.24,8) or [m.ring(A((k*(1.35+.85*i),3.65,s*(1.75-.65*i)))*(1-f)+A((k*(2.7+1.2*i),.8,s*(2.8-.6*i)))*f,.84-.3*f,.13,o.a,9,(k*.45,-1,s*.3)) for f in(.05,.3,.55,.8)] or [m.ball((k*(2.75+1.15*i+.32*j),.95-.12*j,s*(3.1-.62*i+.28*j)),.27,o.a,n=8) for j in(0,1,2)] for i in(0,1)]
        q.hat=((0,10.4,0),1.6); q.J['Head']=(0,6,.8)
def fishwalk(q,hd='shark',G=1.,L=1.):   # a fish on two legs
    o=q.o; q.act='fish'; b=q('Body'); y=5.4; b.ball((0,y,-.3),1,o.c,(2.1*G,2.*G,3.6*L),68); b.ball((0,y-.55,.1),1,o.c3,(1.85*G,1.65*G,3.3*L),40); coat(b,(0,y,-.3),(2.12*G,2.03*G,3.62*L),o.c,o.tip,'scale','z',8,.95,1.,skip=lambda p,n:p[1]<y-.3 or p[2]>1.8*L)
    lobe(b,[(0,y+1.6*G,-.1),(0,y+3.*G,-.6),(0,y+4.3*G,-1.7)],(0,.3,1),1.15*G,(1.1,.85,.55,.12),o.c,o.c,o.tip,o.c2,'scale',.42,0.,6,.62,.85,rl=.42); [b.box((k*2.02*G,y+.1,.7-.5*i),(.14,1.1,.18),o.dk,(0,0,k*8)) for k in(1,-1) for i in range(3)]
    if hd=='shark': h=q('Head',(0,y,1.6*L)); h.hull([(k*1.7*G,y+.9,1.6*L) for k in(1,-1)]+[(k*1.5*G,y-.2,2.*L) for k in(1,-1)]+[(0,y+1.9*G,1.4*L),(k_:=.0,y+.8,5.*L),(.5,y+.4,4.7*L),(-.5,y+.4,4.7*L)],o.c); h.box((0,y-.6,2.9*L),(2.3*G,.9,1.9*L),INKY,(10,0,0),.2); [h.horn(((i-2.5)*.42*G,y-.2,3.95*L-.16*abs(i-2.5)),(0,-1,.05),.68,.22,'#ffffff',4) for i in range(6)]; h.box((0,y-1.25,2.7*L),(2.*G,.45,1.9*L),o.c3,(12,0,0),.15); [h.horn(((i-2)*.4*G,y-1.05,3.6*L),(0,1,.05),.55,.2,'#ffffff',4) for i in range(5)]; eyes(h,1.2*G,y+1.15,3.*L,.9,o.e,o.dk,32); q.hat=((0,y+1.75*G,1.9*L),1.3*G)
    else: head(q,hd,(0,y+.7,2.6*L),1.05*G,None,None,IV,(0,y,1.4*L),fur='scale')
    tail(q,'fish',y,-3.5*L,o,1.15)
    for n,k in(('FL',1),('FR',-1)): lobe(q(n,(k*1.9*G,y-.4,.7)),[(k*1.7*G,y-.3,.6),(k*3.*G,y-.9,.2),(k*4.3*G,y-2.,-.5)],(0,.35,1),.85,(.8,1.,.8,.2),o.c,o.c,o.tip,o.c2,'scale',.4,.2,5,.62,.85,rl=.42)
    [leg(q,n,k*1.15*G,3.6,-.1,.95,'paw',o,1,None) for n,k in(('BL',1),('BR',-1))]; q.spine=[]; q.big=((0,y+1.9*G,-1.9),(0,1,-.2),.7); q.chest=None
def slime(q,kind='blob',G=1.):
    o=q.o; q.act='hop'; b=q('Body'); h=q('Head',(0,3.6,1.5)); f=3.5
    if kind=='blob': b.ball((0,3.6,0),1,o.c,(3.7*G,3.6,3.5*G),76,low=.05); top=7.1
    elif kind=='cube': b.box((0,3.5,0),(6.4*G,6.6,6.2*G),o.c,bev=.8); f=3.15*G; top=6.8; [b.box((x*3.22*G,3.5+y,z),(.16,1.1,1.1),o.c2) for x in(1,-1) for y,z in((1.6,1.5),(-1,0),(1,-1.6),(-1.8,1.8))]; [b.box((x,3.5+y,-3.13*G),(1.1,1.1,.16),o.a) for x,y in((1.6,1.4),(-1.5,.2),(.6,-1.6))]
    elif kind=='drop': b.hull([(3.6*G*C(a)*w,y,3.4*G*S(a)*w) for a in range(0,360,30) for y,w in((.1,.8),(1.3,1.),(2.7,1.),(4.3,.78),(6.,.45))]+[(0,7.9,-.4)],o.c,var=.07); b.path([(0,6.6,-.2),(0,8.2,-.5),(.25,9.3,-1.2),(.2,9.6,-2.1)],1.25*G,o.c,.12,8); [b.lock((1.5*G*S(a),6.4,1.4*G*C(a)-.2),(S(a)*.55,1,C(a)*.4),(S(a),0,C(a)),2.2,.8,.4,hexc(o.a if i%2 else o.c2),hexc(o.tip),-.3) for i,a in enumerate(range(20,360,52))]; f=3.1; top=8.4
    if kind=='drop':
        for i,y0 in enumerate((6.1,5.4,4.7,4.,3.3,2.6,1.9)):
            w=3.55*G*float(np.interp(y0,(1.3,2.7,4.3,6.,8.6),(1.,1.,.78,.45,.0))); m=max(int(w*6.4),7)
            for j in range(m):
                a=(360*(j+.5*(i%2))/m+180)%360-180
                if abs(a)>(50 if y0<4.8 else 20): b.blade((w*S(a),y0,w*.95*C(a)),(S(a),.35,C(a)),(S(a)*.25,-1,C(a)*.25),.92,1.35+.25*((i+j)%2),hexc(o.c)*SH[(i+2*j)%5],hexc(o.tip if (i+j)%3 else o.a),'scale',.14,.26)
    elif kind=='twist': [b.ball((.35*S(i*80),1.+1.55*i,.35*C(i*80)),1,o.c if i%2==0 else o.c2,((1.5+.55*i)*G,1.05,(1.45+.52*i)*G),40) for i in range(5)]; [b.path([(1.04*(1.5+.55*i)*C(a),1.4+1.55*i+a/400,1.04*(1.45+.52*i)*S(a)) for a in range(i*70,i*70+200,40)],.3,o.a,.06) for i in range(5)]; [b.horn((k*2.,8.,0),(k*.5,1,0),1.8,.55,o.a) for k in(1,-1)]; f=2.75; top=8.2
    elif kind=='pile': [b.ball((0,1.6+2.*i,0),1,o.c if i%2==0 else o.c2,((3.9-.75*i)*G,1.35,(3.8-.75*i)*G),44) for i in range(4)]; b.horn((0,8.6,0),(.1,1,0),1.8,.8,o.c); f=3.2; top=9.4
    [b.ball((C(a)*3.4*G,.7,S(a)*3.2*G),.95+.25*S(a*3),o.c2,n=16,low=.02) for a in range(0,360,36)]
    if kind=='blob': [b.gem((x*G,y,z*G),(x,(y-3.6)*.8,z),1.,.42,o.a) if i%2 else b.ball((x*G,y,z*G),.5,o.a,n=12) for i,(x,y,z) in enumerate(((-2.6,5.4,-1.4),(2.7,4.8,-1.6),(.4,4.2,-3.4),(-3.4,3.2,.6),(3.4,2.9,.8),(-1.8,2.6,-3.),(1.9,2.4,-2.9)))]
    if kind=='blob': coat(b,(0,3.6,0),(3.72*G,3.62,3.52*G),o.c,o.tip,'scale','y',5,1.15,1.05,front=62)
    y={'pile':4.,'drop':4.1,'twist':5.4}.get(kind,4.6); kind!='drop' and skin(b,{'cube':'rivet','blob':'wart'}.get(kind,'bump'),o.c2,lambda p,n:p[1]<1.4 or p[2]>.4 and abs(p[0])<2.9 and y-2.8<p[1]<y+1.5,40,.9,1.15); eyes(h,1.15,y,f-.1,1.1,o.e,o.dk); mouth(h,y-1.7,f+{'cube':.05,'drop':.42,'twist':-.15}.get(kind,.15),2.6,n=5); q.hat=((0,top-.1,0),1.7); q.spine=[]; q.big=((0,4.4,-3.3*G),(0,.2,-1),1.); q.chest=None
def golem(q,kind='stone',G=1.):
    o=q.o; q.act='golem'; b=q('Body'); h=q('Head',(0,7.8,.2)); bx=lambda m,at,sz,c,r=(0,0,0),bv=.4:m.box(at,sz,c,r,bv)
    if kind=='log': b.rod((0,3.4,0),(0,8.,0),2.5,o.c,2.3,11); [b.box((2.42*S(a),5.7,2.42*C(a)),(.7,4.2,.4),o.c if a%80 else o.c2,(0,a,0),.1) for a in range(20,360,40)]; b.gem((0,6.2,2.4),(0,.1,1),.9,.7,o.e,True)
    elif kind=='robot': bx(b,(0,5.9,0),(5.,3.9,3.4),o.c); bx(b,(0,6.1,1.75),(3.3,2.3,.3),INKY); [b.box(((i-1)*1.,6.6,1.95),(.62,.62,.2),[o.a,o.e,'#3aff7a'][i],neon=True) for i in range(3)]; [b.box((0,5.7-.45*i,1.95),(2.4,.2,.2),o.a) for i in range(3)]; b.rod((0,3.2,0),(0,4.2,0),1.5,o.dk,1.7,9); [b.ball((x,y,1.72),.22,o.g,n=8) for x in(2.1,-2.1) for y in(7.4,4.5)]
    elif kind=='brick': [bx(b,((j-1)*1.75+(.4 if i%2 else -.4),4.3+1.15*i,0),(1.65,1.05,3.3),o.c if (i+j)%2 else o.c2,bv=.15) for i in range(4) for j in range(3)]; b.gem((0,6.2,1.7),(0,.1,1),.8,.7,o.e,True)
    else: bx(b,(0,6,0),(5.2*G,3.7,3.4),o.c,bv=.6); bx(b,(0,4,0),(3.6*G,1.5,2.7),o.c2); bx(b,(0,6.3,1.6),(3,2.1,.5),o.c3,bv=.25); b.gem((0,5.9,1.8),(0,.1,1),.9,.7,o.e,True)
    if kind=='crystal': [b.gem((x,y,z),(x*.5,1,z*.4-.2),l,.6,o.a) for x,y,z,l in((-1.9,7.5,-.8,2.4),(-.7,7.6,-1.1,3.2),(.8,7.6,-1.,2.8),(2.,7.5,-.7,2.2),(0,6.4,-1.8,2.4))]
    if kind=='log': h.rod((0,7.9,.3),(0,10.,.3),1.75,o.c,1.65,11); h.rod((0,10.,.3),(0,10.15,.3),1.5,o.c3,1.45,11); f=1.95
    else: bx(h,(0,9,.5),(3,2.3,2.7),o.c); bx(h,(0,7.95,1.1),(2.6,.8,2.),o.c2,bv=.2); f=1.9
    eyes(h,.75,9.25,f+.02,.87,o.e,o.dk,8); mouth(h,8.05,f+.2,1.7,n=4,k=.7)
    for n,k in(('FL',1),('FR',-1)):
        m=q(n,(k*3.2,7.1,0)); m.ball((k*3.4,7.1,0),1.45,o.c2,n=26,var=.08); m.rod((k*3.6,6.8,0),(k*4.1,4.4,.3),.95,o.c,.85); bx(m,(k*4.2,3,.5),(2.3,2.6,2.5),o.c2,(0,0,k*4),.45); [bx(m,(k*4.2+i*.72,1.75,1.2),(.62,.9,1.1),o.c,bv=.15) for i in(-1,0,1)]; m.ring((k*4.1,4.5,.3),1.08,.2,o.g,9)
        [(m.gem if kind in('crystal','stone') else m.horn)((k*(3.6+x),7.9+y,z),(k*(.6+x*.4),1,z*.6),l,.45,o.a) for x,y,z,l in((.1,.3,0,1.5),(.7,-.1,.4,1.2),(.6,-.1,-.6,1.1))]
    for n,k in(('BL',1),('BR',-1)): m=q(n,(k*1.35,3.7,0)); m.rod((k*1.3,3.8,0),(k*1.4,1.4,0),.95,o.c,1.05); bx(m,(k*1.45,.75,.3),(2.1,1.5,2.9),o.c2,bv=.35); m.ring((k*1.38,1.8,0),1.08,.16,o.g,9)
    keep=lambda p,n:False; skin(b,'rivet' if kind=='robot' else 'bark' if kind=='log' else 'chip',o.c2 if kind!='brick' else o.c,lambda p,n:p[2]>1. and abs(p[0])<1.9,40,.8,1.05); [skin(q.l[n],'rivet' if kind=='robot' else 'chip',mix(o.c,'#ffffff',.12),lambda p,n_:p[1]<1.,12,.85,.95) for n in('FL','FR','BL','BR')]
    b.path([(2.75*C(a),4.35,1.95*S(a)) for a in range(0,361,30)],.3,o.dk,n=6); b.box((0,4.35,1.98),(1.3,1.05,.35),o.g,bev=.15); b.gem((0,4.35,2.12),(0,0,1),.36,.34,o.a)
    q.hat=((0,10.1,.4),1.45); q.spine=[((0,7.4-1.2*i,-1.7),(0,.5,-1),.8) for i in range(3)]; q.big=((0,6.2,-1.7),(0,.1,-1),1.); q.chest=None
# ---------- things with a face, arms and legs
def behind(b,x,y):   # where the back of a thing is
    T=np.concatenate([t for t,_ in b.L['Body']]); a,e1,e2=T[:,0],T[:,1]-T[:,0],T[:,2]-T[:,0]; d=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; ok=abs(d)>1e-9; a,e1,e2,d=a[ok],e1[ok],e2[ok],d[ok]
    px,py=x-a[:,0],y-a[:,1]; u=(px*e2[:,1]-py*e2[:,0])/d; v=(e1[:,0]*py-e1[:,1]*px)/d; h=(u>=0)&(v>=0)&(u+v<=1); return float((a[:,2]+u*e1[:,2]+v*e2[:,2])[h].min()) if h.any() else 0.
BACKS={}
for _k,_v in {'vents':'arcade tv gamepad joystick oven toaster vending speaker','door':'chest castle gate train','wheel':'shield gearbox','badge':'throne tombstone bag cassette armor pan vinyl fries','spots':'pizza bread','petal':'flower'}.items():
    for _x in _v.split(): BACKS[_x]=_k
def dress_back(b,o,shape,y):
    t=BACKS.get(shape)
    if not t: return
    y={'gamepad':5.6,'joystick':3.4,'vending':5.6,'speaker':5.6,'oven':5.2,'toaster':4.9,'arcade':6.4,'tv':5.6,'chest':3.9,'castle':4.1,'gate':4.6,'shield':6.2,'gearbox':5.4,'throne':6.4,'tombstone':5.4,'cassette':5.2,'bag':4.6,'pan':5.4,'vinyl':5.6,'fries':4.4,'train':5.9}.get(shape,y); z=behind(b,0,y); fr=mix(o.c2,'#ffffff',.12); dk=mix(o.c,'#0c0812',.62)
    if t=='vents':
        w,h=(2.9,1.7) if shape in('gamepad','joystick','toaster','cassette') else (3.5,2.9); b.box((0,y,z-.08),(w,h,.34),fr,bev=.14); b.box((0,y,z-.2),(w-.55,h-.5,.24),dk,bev=.08); n=int((h-.5)/.42)
        for i in range(n): b.box((0,y+(i-(n-1)/2)*.42,z-.36),(w-.85,.2,.24),o.c,(-28,0,0),.06)
        [b.rod((kx*(w/2-.2),y+ky*(h/2-.2),z-.2),(kx*(w/2-.2),y+ky*(h/2-.2),z-.42),.2,o.g,.15,7) for kx in(1,-1) for ky in(1,-1)]
        b.path([(w/2-.4,y-h/2+.1,z-.15),(w/2+.1,y-h/2-.5,z-.55),(w/2-.7,y-h/2-.9,z-.6),(w/2-1.4,y-h/2-.55,z-.4)],.16,INKY,n=6); b.box((w/2-1.5,y-h/2-.5,z-.35),(.55,.45,.4),o.a,bev=.1)
    if t=='door':
        for i in range(5): x=(i-2)*.62; hh=1.5+.9*math.sqrt(max(0,1-(x/1.75)**2)); b.box((x,y-.75+hh/2-.55,z-.14),(.58,hh+.6,.32),mix('#8a5424','#b8783a',.25*(i%3)),bev=.09)
        b.path([(1.75*S(a),y+.1+1.45*C(a),z-.15) for a in range(-90,91,22)],.24,fr,n=6); [b.rod((k*1.75,y+.1,z-.15),(k*1.75,y-1.6,z-.15),.24,fr,n=6) for k in(1,-1)]; [b.box((0,y+e,z-.32),(3.1,.26,.16),IRON,bev=.05) for e in(.5,-.85)]; [b.ball((x,y+e,z-.4),.15,o.g,n=7) for x in(-1.2,-.4,.4,1.2) for e in(.5,-.85)]; b.ring((.85,y-.2,z-.42),.32,.09,o.g,8,(0,0,1))
    if t=='wheel':
        b.ring((0,y,z-.12),1.75,.24,o.g,14,(0,0,1)); b.rod((0,y,z+.1),(0,y,z-.42),.72,o.a,.55,9); [b.rod((0,y,z-.14),(1.75*S(a),y+1.75*C(a),z-.14),.2,fr,.16,6) for a in range(0,360,60)]; [b.ball((1.75*S(a),y+1.75*C(a),z-.24),.26,o.a,n=9) for a in range(0,360,60)]
    if t=='badge':
        b.ring((0,y,z-.12),1.25,.22,o.g,14,(0,0,1)); b.rod((0,y,z+.1),(0,y,z-.2),1.15,dk,1.1,12); b.gem((0,y,z-.15),(0,0,-1),.75,.62,o.a); [b.lock((1.35*S(a),y+1.35*C(a),z-.1),(S(a),C(a),-.12),(0,0,-1),.95,.5,.26,hexc(o.g if a%90 else o.a),hexc(o.tip)) for a in range(0,360,45)]
    if t=='petal':   # green leaves that hold the flower
        for r_,(n,rr,l) in enumerate(((10,1.5,1.7),(7,.75,1.35))): [b.lock((rr*S(a),7.2+rr*C(a),-.42-.12*r_),(S(a),C(a),-.28),(0,0,-1),l,1.15,.35,hexc(o.c2)*SH[i%5],hexc(o.c2)*1.7) for i,a in enumerate(np.arange(0,359,360/n)+18*r_)]
        b.ball((0,7.2,-.6),.75,o.c2,n=18)
    if t=='spots':
        for i,(x,v) in enumerate(((-1.9,7.6),(.2,7.9),(1.8,7.),(-.8,6.3),(.9,5.8),(-.3,4.7),(.3,3.4))):
            z=behind(b,x,v); r=.28+.12*(i%3); b.ball((x,v,z),r*1.25,mix('#d98a2a','#a85a1a',.4*(i%3)),(1,1,.32),11); b.ball((x+.1,v+.1,z-.05),r*.6,'#e8a848',(1,1,.4),8)
def thing(q,shape,G=1.,arm='mit',**k_):
    o=q.o; q.act='thing'; b=q('Body'); f=SHAPES[shape](b,o,G); y,z,ex,ek,mw,ax,ay,lx,ly,top,hr=f   # face height and depth, eyes apart and size, mouth, arms, legs, top, width for a hat
    h=q('Head',(0,y-1.,0)); eyes(h,ex,y,z,ek,o.e,o.dk,8); mouth(h,y-1.55*ek,z+.12,mw,n=4 if mw<2.4 else 5,k=.95)
    kd,cl=GRAIN.get(shape,('chip',.8)); skin(b,kd,hx(np.clip(hexc(o.c2 if V%2 or kd=='rivet' else o.c)*cl+.004,0,1)),lambda p,n:p[2]>.3 and abs(p[0])<ex+1.5 and y-1.55*ek-1.<p[1]<y+1.5 or shape in BACKS and BACKS[shape]!='spots' and p[2]<-.2 and abs(p[0])<2.1 and y-3.<p[1]<y+1.6,46)
    dress_back(b,o,shape,y-.6); dk=mix(o.a,'#1a0f1c',.45)
    for n,k in(('FL',1),('FR',-1)):
        m=q(n,(k*ax,ay,.2)); P=[(k*ax,ay,.2),(k*(ax+1.25),ay-1.,.75),(k*(ax+1.4),ay-1.8,1.9)]; m.ball(P[0],.82,o.c2,n=18); m.path(P[:2],.6,o.c2,.52,9); m.ball(P[1],.66,o.c,n=16); m.rod(P[1],P[2],.52,o.c2,.62,9); d=nz(A(P[2])-A(P[1])); e=A(P[2])+d*.35
        [m.ring(A(P[0])+(A(P[1])-A(P[0]))*f,.62,.12,o.c,9,A(P[1])-A(P[0])) for f in(.35,.62)]
        m.rod(e-d*.95,e-d*.3,1.02,dk,.86,11); m.ring(e-d*.95,1.0,.18,o.g,11,d)   # the cuff
        if arm=='claw': m.ball(e,1.,o.c2,(1,.95,1.05),24); [m.horn((e[0]+i*.42,e[1],e[2]+.7),(i*.25,-.3,1),1.3,.27,IV,6) for i in(-1,0,1)]
        else:
            m.ball(e,1.08,o.a,(1.05,.95,1.05),28); u=nz(np.cross(d,(0,1,0))); v=np.cross(u,d)
            for i in range(4): c=e+u*(i-1.5)*.5+d*.72+v*.12; m.ball(c,.42,mix(o.a,'#ffffff',.12),(.95,1,1),12); m.rod(c,c-v*.62-d*.05,.32,o.a,.27,7)   # a fist: knuckles and fingers
            c=e-u*k*.95+d*.3; m.path([c,c+d*.55-u*-k*.25-v*.2],.36,o.a,.28,7)
    for n,k in(('BL',1),('BR',-1)):
        m=q(n,(k*lx,ly,0)); m.ball((k*lx,ly,0),.78,o.c2,n=16); m.rod((k*lx,ly+.2,0),(k*(lx+.1),.9,.05),.68,o.c2,.6,9); x=k*(lx+.12)
        m.rod((x,.75,.05),(x,1.75,.02),.84,o.a,.92,10); m.ring((x,1.75,.02),.92,.17,o.g,10)
        m.hull([(x+a*.95*w,h_,z_) for a in(1,-1) for h_,z_,w in((.3,-.85,.8),(1.05,-.8,.7),(.3,.9,1.),(.95,.7,.95),(.3,1.75,.72),(.72,1.7,.62),(.3,2.05,.35))],o.a); m.ball((x,.62,1.42),.72,mix(o.a,'#ffffff',.15),(1.12,.62,.95),18,low=.3)   # the boot, its toe
        m.hull([(x+a*1.06*w,h_,z_) for a in(1,-1) for h_ in(0,.32) for z_,w in((-.95,.82),(.9,1.02),(1.8,.78),(2.18,.36))],dk); [m.rod((x-.42,.98+.16*i,.78-.17*i),(x+.42,.98+.16*i,.78-.17*i),.09,WHITE,n=5) for i in range(3)]
    q.hat=((0,top,0),hr); q.spine=[]; q.big=((0,y-.3,-z*.96),(0,.05,-1),.9); q.chest=None
def cyl(b,y0,y1,r0,c,r1=None,n=14,z=0,neon=False): b.rod((0,y0,z),(0,y1,z),r0,c,r1,n,neon)
SHAPES={}
GRAIN={}
for _k,_v in {'rivet .75':'pot pan toaster kettle oven arcade tv gamepad joystick cassette bell chalice minecart lantern anvil robot rocket train drum nutcracker horn trumpet speaker disco harp can furnace toaster globe wateringcan medal','seed 1.45':'pizza coconut pineapple donut bread cupcake muffin cake pancakes cookie burger taco icecream honey croissant pepper popcorn hotdog fries cup','bark .72':'stump log tree barrel broom flower rose','bump 1.25':'brain cloud mitten snowglobe balloon jelly star brainy'}.items():
    for _n in _v.split(): GRAIN[_n]=(_k.split()[0],float(_k.split()[1]))
def shape(f): SHAPES[f.__name__[2:]]=f; return f
def studs(b,c,col,P):   # little balls or gems on the skin
    for p,r in P: b.ball(p,r,col,(1,1,1),12)
R12=range(0,360,30)
@shape
def s_pot(b,o,G): cyl(b,1.7,7.,2.9,o.c,3.1,16); b.ring((0,7.,0),3.1,.32,o.c2,18); b.ball((0,7.2,0),1,o.c2,(2.9,.9,2.9),40); b.ball((0,8.3,0),.55,o.a,n=14); b.ring((0,2.2,0),2.95,.22,o.g,16); return 5.1,3.02,1.15,1.05,2.4,3.,5.6,1.3,1.8,8.6,1.2
@shape
def s_pan(b,o,G): b.rod((0,5.4,-.5),(0,5.4,.6),3.6,o.c,3.8,18); b.ring((0,5.4,.7),3.7,.32,o.c2,20,(0,0,1)); b.ball((0,5.2,.8),1,'#fffdf2',(2.9,2.7,.45),40); b.ball((.9,7.,1.),1.05,'#ffc21a',(1,1,.6),20); b.path([(0,8.9,0),(0,11.2,-.2)],.55,o.dk,.65); return 5.2,1.35,1.1,1.05,2.2,3.7,5.6,1.3,2.2,8.9,1.4
@shape
def s_toaster(b,o,G): b.box((0,4.9,0),(6.,5.2,3.6),o.c,bev=.8); [b.box((k*.0,7.55,z),(4.6,.2,.8),INKY,bev=.05) for k in(1,) for z in(.8,-.8)]; [b.box((0,8.3,z),(3.8,2.2,.55),'#d9964a',bev=.3) for z in(.8,-.8)]; b.box((3.1,5.6,0),(.3,1.4,1.),o.a); b.box((0,2.5,0),(6.2,.4,3.8),o.c2); return 5.2,1.85,1.2,1.1,2.4,3.1,5.4,1.6,2.,9.3,1.5
@shape
def s_kettle(b,o,G): b.ball((0,4.6,0),1,o.c,(3.1,3.,3.),64,low=1.9); b.ball((0,7.6,0),1,o.c2,(1.5,.6,1.5),24); b.ball((0,8.3,0),.45,o.a,n=12); b.path([(2.4,5.,.3),(4.,6.3,.3),(4.7,7.8,.3)],.7,o.c2,.42); b.path([(-1.8,7.2,0),(-1.2,9.4,0),(1.2,9.4,0),(1.8,7.2,0)],.28,o.dk); b.ring((0,2.6,0),2.75,.24,o.g,16); return 5.2,2.85,1.1,1.05,2.2,2.9,4.6,1.2,2.,9.6,1.1
@shape
def s_oven(b,o,G): b.box((0,5.2,0),(5.8,6.4,4.4),o.c,bev=.4); b.box((0,3.6,2.2),(4.4,2.2,.3),INKY); b.box((0,3.5,2.32),(3.6,1.4,.2),'#ff8a2a',neon=True); [b.rod((x,8.3,0),(x,8.75,0),.9,INKY,.9,10) for x in(1.4,-1.4)]; [b.ball((x,7.85,2.2),.32,o.a,n=8) for x in(-1.8,0,1.8)]; return 6.6,2.25,1.15,1.,1.8,3.,5.9,1.6,2.1,8.6,1.6
@shape
def s_pizza(b,o,G): b.hull([(k*x,y,z) for z in(.75,-.75) for k,x,y in((1,3.4,8.2),(-1,3.4,8.2),(1,.25,1.7),(1,1.9,9.),(-1,1.9,9.))],o.c); b.path([(-3.4,8.4,0),(-1.8,9.2,0),(0,9.45,0),(1.8,9.2,0),(3.4,8.4,0)],.85,o.c2); [b.rod((x,y,.7),(x,y,.98),r,'#c8281e',r*.9,10) for x,y,r in((-1.9,7.7,.62),(1.8,7.3,.6),(.1,3.2,.45),(.2,8.1,.5))]; [b.horn((x,y,.2),(0,-1,.15),1.1,.36,'#ffd35a',6) for x,y in((-1.3,4.3),(1.6,5.),(-.5,2.6))]; return 6.1,.95,.95,.95,1.7,2.3,6.,.9,2.6,9.8,1.5
@shape
def s_pepper(b,o,G): b.path([(0,8.,0),(.1,6.,.2),(0,3.9,.2),(-.5,2.3,-.4),(-1.4,1.5,-1.4)],2.5,o.c,.5,11); b.ball((0,7.9,0),1,o.c,(2.6,1.3,2.5),40); [b.lock((0,8.8,0),(S(a),-.15,C(a)),(0,1,0),2.1,.9,.35,hexc(o.c2),hexc(o.a)) for a in range(0,360,60)]; b.path([(0,8.9,0),(.3,10.2,-.3),(1.1,10.8,-.4)],.42,o.c2,.3); return 6.4,2.25,1.,1.05,2.,2.3,6.2,1.1,2.6,9.8,1.1
@shape
def s_cup(b,o,G): cyl(b,1.8,7.6,2.1,o.c,2.9,16); b.ring((0,7.6,0),2.9,.28,o.c2,18); b.ball((0,7.7,0),1,o.c3,(2.7,1.,2.7),36); b.rod((1.,7.8,-.5),(1.9,11.,-1.),.3,o.a); cyl(b,3.,4.1,2.4,o.c2,2.55,16); return 5.8,2.72,1.05,1.05,2.1,2.6,5.4,1.1,1.9,8.9,1.4
@shape
def s_icecream(b,o,G): b.rod((0,1.5,0),(0,5.4,0),.5,'#e0a050',2.6,14); [b.ring((0,2.6+.9*i,0),1.15+.6*i,.13,'#a86a28',12) for i in range(3)]; b.ball((0,6.6,0),1,o.c,(3.,2.5,2.9),56); [b.ball((2.6*C(a),5.3,2.5*S(a)),.8,o.c,n=14) for a in R12]; b.ball((0,8.9,-.2),1.7,o.c2,n=36); b.ball((0,10.6,-.2),.62,'#e8322a',n=14); [b.rod((2.3*C(a),7.8+.3*S(a*3),2.2*S(a)),(2.6*C(a)+.4,8.1,2.4*S(a)),.14,o.a,n=5) for a in(100,160,220,280,340,30)]; return 6.7,2.75,1.1,1.05,2.1,2.7,5.7,1.,2.2,10.4,1.2
@shape
def s_pineapple(b,o,G): b.ball((0,4.9,0),1,o.c,(2.7,3.4,2.7),70); [b.gem((2.62*math.sqrt(1-t*t)*S(a+j*20),4.9+3.35*t,2.62*math.sqrt(1-t*t)*C(a+j*20)),(S(a+j*20),t,C(a+j*20)),.55,.42,o.c2) for j,t in enumerate((-.6,-.25,.1,.72)) for a in range(40 if t<.7 else 0,330,40)]; [b.lock((.5*S(a),8.,.5*C(a)),(S(a)*(.75 if i else .3),1,C(a)*(.75 if i else .3)),(S(a),0,C(a)),2.4 if i else 3.2,.95,.35,hexc(o.a)*SH[(a//60)%5],hexc(o.a)*1.5) for i in(1,0) for a in range(i*30,360+i*30,60)]; return 5.7,2.6,1.,1.,1.9,2.5,5.,1.1,2.1,9.,1.2
@shape
def s_coconut(b,o,G): b.ball((0,4.9,0),1,o.c,(3.1,3.1,3.),70); [b.blade((3.05*q*S(a),4.9+3.05*t,2.95*q*C(a)),(q*S(a),t,q*C(a)),(0,-1,0),.8,1.2,hexc(o.c)*SH[(a//24)%5],hexc(o.c2),'fur') for t,q in((.75,.66),(.4,.92),(0,1.),(-.4,.92)) for a in range(62,300,24)]; b.ring((0,7.1,0),2.1,.3,'#fffaf0',14); b.ball((0,7.3,0),1,'#fffaf0',(2.,.5,2.),24); b.rod((.7,7.4,0),(1.7,10.4,-.4),.25,o.a); return 5.4,2.8,1.1,1.05,2.1,2.9,4.8,1.2,2.2,8.,1.6
@shape
def s_castle(b,o,G): b.box((0,4.4,0),(5.6,5.,4.),o.c,bev=.3); [b.box((x,7.2,z),(1.1,.9,1.),o.c,bev=.12) for x in(-2.1,0,2.1) for z in(1.4,-1.4)]; [cyl(b,1.8,8.4,1.05,o.c2,.95,9,-1.2) if 0 else b.rod((x,1.8,-1.),(x,8.6,-1.),1.1,o.c2,1.,9) for x in(2.7,-2.7)]; [b.rod((x,8.6,-1.),(x,10.6,-1.),1.35,o.a,.08,9) for x in(2.7,-2.7)]; b.rod((0,7.4,0),(0,10.4,0),.14,o.dk); b.hull([(0,10.4,.06),(0,9.2,.06),(1.8,9.8,.06),(0,10.4,-.06),(0,9.2,-.06),(1.8,9.8,-.06)],o.a); studs(b,o,o.a,[((x,y,2.),.3) for x,y in((-2.2,3.),(2.2,3.4),(-1.9,6.4),(1.9,6.2))]); return 5.4,2.05,1.1,1.05,2.1,3.3,5.2,1.4,2.2,7.8,1.4
@shape
def s_ravioli(b,o,G): b.hull([(x*3.3,5.3+y*3.2,z) for x in(1,-1) for y in(1,-1) for z in(.45,-.45)]+[(x*2.,5.3+y*2.,z) for x in(1,-1) for y in(1,-1) for z in(1.7,-1.7)],o.c); [b.hull([(sx*3.2+q*dx*.0,0,0) for q in(0,)] ,o.c) if 0 else b.horn((3.2*x,5.3+3.1*y,0),(x if abs(x)==1 else 0,y if abs(y)==1 else 0,0),.75,.42,o.c2,5) for x,y in [(i/2.,s_) for s_ in(1,-1) for i in(-2,-1,0,1,2)]+[(s_,i/2.) for s_ in(1,-1) for i in(-1,0,1)]]; b.ball((0,5.3,.6),1,o.c3,(2.2,2.1,1.5),36); [b.ball((x,y,1.5),.3,o.a,(1,1,.5),8) for x,y in((-2.2,7.),(2.3,6.9),(-2.3,3.6),(2.2,3.5))]; return 5.9,1.95,1.05,1.05,2.1,3.1,5.4,1.3,2.4,8.6,1.6
@shape
def s_arcade(b,o,G): [b.hull([(k*2.7,y,z) for k in(1,-1) for y,z in P],o.c) for P in(((1.6,1.6),(1.6,-1.9),(4.9,-1.9),(4.9,1.4),(4.5,2.7),(3.6,2.5)),((4.7,-1.9),(4.7,1.4),(7.9,.6),(9.2,-1.9)),((7.8,.6),(7.8,-1.9),(9.4,-1.7),(9.4,1.2),(8.2,1.7)))]; b.box((0,6.4,1.05),(4.4,2.7,.3),INKY,(-14,0,0)); b.box((0,8.75,1.5),(4.6,.95,.35),o.a,neon=True); [b.box((k*2.75,5.4,-.1),(.15,6.8,.35),o.c2) for k in(1,-1)]; b.rod((-1.2,4.7,2.1),(-1.1,5.9,2.4),.17,'#c9ced8'); b.ball((-1.1,6.,2.4),.45,'#ff2a4a',n=14); [b.ball((x,4.85,2.2),.3,c,n=8) for x,c in((.4,o.a),(1.1,'#3aff7a'),(1.8,'#ffd21a'))]; return 6.7,1.3,1.,1.,1.7,2.8,4.8,1.3,2.,9.3,1.6
@shape
def s_tv(b,o,G): b.box((0,5.6,0),(6.4,5.2,3.2),o.c,bev=.6); b.box((-.5,5.7,1.6),(4.4,3.9,.3),INKY,bev=.3); [b.ball((2.35,6.9-1.1*i,1.65),.38,o.a,n=10) for i in(0,1)]; [b.box((2.35,4.6-.35*i,1.65),(.9,.16,.15),o.dk) for i in range(3)]; [b.path([(0,8.1,0),(k*2.1,10.8,-.2)],.15,'#c9ced8',.1,5) for k in(1,-1)]; [b.ball((k*2.1,10.9,-.2),.38,o.a,n=10) for k in(1,-1)]; return 6.1,1.72,1.05,1.1,2.1,3.3,5.6,1.5,3.1,8.3,1.5
@shape
def s_gamepad(b,o,G): b.hull([(k*x,y,z) for k in(1,-1) for x,y in((1.,7.6),(3.4,7.5),(4.2,6.),(3.9,3.2),(2.9,3.),(2.,4.4)) for z in(1.2,-1.2)],o.c); b.box((-2.9,6.,1.25),(1.7,.55,.3),INKY); b.box((-2.9,6.,1.25),(.55,1.7,.3),INKY); [b.ball((2.9+.55*C(a),6.+.55*S(a),1.3),.3,c,n=8) for a,c in((0,'#ff4a4a'),(90,'#3aff7a'),(180,'#4fb8ff'),(270,'#ffd21a'))]; [b.box((k*2.6,7.75,-.3),(1.7,.5,1.2),o.a) for k in(1,-1)]; return 6.1,1.3,.8,.95,1.6,3.8,4.8,1.2,3.4,7.7,1.5
@shape
def s_joystick(b,o,G): b.box((0,3.3,0),(5.8,3.,5.),o.c,bev=.6); b.rod((0,4.8,0),(0,6.4,0),.6,'#c9ced8'); b.ball((0,8.,0),2.1,o.a,n=56); b.rod((0,4.75,0),(0,5.1,0),1.7,INKY,1.3,12); [b.rod((x,4.75,1.7),(x,5.1,1.7),.5,c,.45,9) for x,c in((-1.7,'#3aff7a'),(1.7,'#ffd21a'))]; b.box((0,2.,0),(6.1,.5,5.3),o.c2); return 3.6,2.55,1.1,1.05,2.1,2.9,3.9,1.4,1.9,9.8,1.2
@shape
def s_brain(b,o,G): [b.ball((k*1.45,5.4,0),1,o.c,(1.9,2.9,3.),52) for k in(1,-1)]; [b.path([(k*(1.45+1.85*S(a)*(.9 if i else 1)),5.4+2.85*C(a)*(1-.12*abs(i)),i*1.05+.35*math.sin(a/22)) for a in range(-12,110,20)],.42,o.c2 if i%2 else o.a,n=6) for k in(1,-1) for i in(-2,-1,0,1)]; b.rod((0,2.9,-.4),(0,1.7,-.4),1.,o.c2,.7); return 5.6,2.85,1.15,1.1,2.2,3.1,5.2,1.1,2.4,8.2,1.5
@shape
def s_cassette(b,o,G): b.box((0,5.3,0),(7.2,4.8,1.9),o.c,bev=.35); b.box((0,6.6,.98),(6.,1.5,.15),WHITE); b.box((0,7.,1.07),(5.4,.3,.12),o.a); [b.ring((k*1.7,3.9,1.),.72,.2,WHITE,10,(0,0,1)) for k in(1,-1)]; b.box((0,3.9,.97),(5.,1.7,.12),INKY); b.box((0,2.9,0),(4.6,.6,2.3),o.c2); return 5.7,1.15,1.15,1.1,2.2,3.6,5.,1.5,2.7,7.7,1.5
@shape
def s_flower(b,o,G): b.path([(0,1.6,0),(.2,3.4,0),(0,5.2,-.1)],.75,o.c2,.6,9); [b.lock((k*.5,2.6,0),(k,.55,.2),(0,1,0),2.4,1.2,.35,hexc(o.c2)*1.1,hexc(o.c2)*1.9) for k in(1,-1)]; b.rod((0,7.2,-.45),(0,7.2,.75),2.35,o.a,2.15,16); [b.lock((2.*S(a),7.2+2.*C(a),.1*(i%2)-.1),(S(a),C(a),.05+.1*(i%2)),(0,0,1),2.5 if i%2 else 2.2,1.45,.35,hexc(o.c)*SH[i%5],hexc(o.tip)) for i,a in enumerate(range(0,360,24))]; [b.ball((1.55*S(a),7.2+1.55*C(a),.8),.2,mix(o.a,'#4a2400',.5),n=7) for a in range(0,360,40)]; return 7.4,.85,.85,.92,1.6,.7,4.3,.65,2.2,9.3,1.2
@shape
def s_stump(b,o,G): cyl(b,1.4,6.8,3.1,o.c,2.6,12); [b.box((2.78*S(a),4.4,2.78*C(a)),(.75,4.6,.45),o.c if a%72 else o.c2,(0,a,0),.12) for a in range(36,350,36)]; b.rod((0,6.8,0),(0,7.05,0),2.45,'#e8c48a',2.35,12); [b.ring((0,7.08,0),r,.08,'#b8843e',12) for r in(.8,1.6)]; [b.rod((2.2*S(a),1.6,2.2*C(a)),(3.5*S(a),.2,3.5*C(a)),.8,o.c2,.35,7) for a in range(45,360,54)]; b.path([(2.,6.,-.5),(3.4,7.6,-.6)],.45,o.c,.3); [b.lock((3.4,7.6,-.6),(S(a),.9,C(a)),(0,1,0),1.1,.7,.25,hexc(o.a),hexc(o.a)*1.5) for a in(0,120,240)]; [b.ball((-2.1+.6*i,3.2+.9*i,-2.2),.7,o.a,(1,.6,1),12) for i in(0,1)]; return 5.1,2.72,1.1,1.05,2.2,2.6,4.8,1.2,1.7,7.1,1.6
@shape
def s_hive(b,o,G): [b.ball((0,2.8+1.35*i,0),1,o.c if i%2==0 else o.c2,(r,.95,r*.97),44) for i,r in enumerate((2.5,3.1,3.1,2.6,1.7))]; [b.ball(p,.42,o.a,(1,1,1.5),10) for p in((3.3,6.9,1.),(-3.4,7.6,.4),(2.3,9.4,-.6))]; [b.box((p[0],p[1]+.35,p[2]-.1),(1.,.08,.4),WHITE,bev=.02) for p in((3.3,6.9,1.),(-3.4,7.6,.4),(2.3,9.4,-.6))]; b.horn((1.6,5.3,2.6),(0,-1,.1),1.7,.42,'#ffb01a',7); return 5.6,3.02,1.1,1.05,2.1,3.,4.8,1.2,2.1,9.2,1.2
@shape
def s_burger(b,o,G): b.ball((0,6.,0),1,o.c,(3.6,2.6,3.5),60,low=5.7); b.rod((0,4.8,0),(0,5.6,0),3.6,'#6a2c16',3.6,16); b.rod((0,4.35,0),(0,4.8,0),3.8,'#ffd23a',3.6,8); [b.ball((3.4*C(a),4.2,3.3*S(a)),.75,o.a,(1,.5,1),12) for a in range(0,360,36)]; b.rod((0,2.6,0),(0,4.,0),3.2,o.c,3.5,16); studs(b,o,WHITE,[((3.2*math.sqrt(1-t*t)*C(a),6.+2.55*t,3.1*math.sqrt(1-t*t)*S(a)),.22) for t,a in((.7,0),(.75,72),(.65,150),(.7,220),(.72,290),(.95,30))]); return 6.9,2.95,1.1,1.,2.1,3.4,4.6,1.4,2.6,8.5,1.5
@shape
def s_hotdog(b,o,G): b.path([(0,1.9,.3),(0,4.8,.6),(0,8.4,.4)],1.55,o.c,1.5,11); b.ball((0,8.6,.4),1.5,o.c,n=30); [(b.ball((k*1.55,4.8,-.35),1,'#e0a050',(1.3,3.25,1.75),46),b.ball((k*1.2,4.8,.35),1,'#f6dfae',(1.25,3.,1.45),36),[b.ball((k*(1.55+1.25*S(a)*math.sqrt(1-(h_/3.3)**2)),4.8+h_,-.35-1.7*C(a)*math.sqrt(1-(h_/3.3)**2)),.17,'#fff0c8',(1,1.5,1),8) for a,h_ in((20,2.2),(55,1.2),(15,.4),(65,-.4),(25,-1.4),(60,-2.2))]) for k in(1,-1)]; b.path([(.6*math.sin(i*1.9),3.+.55*i,2.1+(.0 if i<8 else -.3)) for i in range(4)],.25,o.a,n=6); return 7.5,1.75,.75,.9,1.6,2.6,5.6,1.1,2.1,10.,1.1
@shape
def s_fries(b,o,G): b.hull([(k*x,y,z) for k in(1,-1) for x,y,z in((1.9,1.7,1.),(1.9,1.7,-1.),(2.9,6.2,1.5),(2.9,7.,-1.5),(0,5.6,1.6))],o.c); b.ball((0,3.2,1.25),1,o.a,(1.1,.9,.4),20); [b.box((x,8.+h,z),(.7,3.6,.7),'#ffd24a' if i%2 else '#ffc02a',(0,0,r),.1) for i,(x,z,h,r) in enumerate(((-2.1,.4,-.2,8),(-1.2,.6,.4,2),(-.3,.5,-.3,-3),(.6,.6,.6,3),(1.5,.4,.1,-6),(2.2,.2,-.4,-10),(-1.6,-.6,.8,5),(-.5,-.7,1.1,0),(.6,-.7,.9,-3),(1.6,-.6,.6,-7)))]; return 5.3,1.6,1.,1.,1.9,2.6,4.9,1.1,2.,9.6,1.3
@shape
def s_moon(b,o,G): b.ball((0,5.3,0),1,o.c,(3.3,3.3,3.2),80); [b.ring((3.2*S(a)*q,5.3+3.25*t,3.15*C(a)*q),r,.26,o.c2,10,(S(a)*q,t,C(a)*q)) for a,t,q,r in((60,.45,.87,.75),(140,.1,.99,1.),(215,.4,.9,.8),(290,-.2,.97,.9),(20,.85,.5,.6),(180,-.45,.88,.7))]; b.path([(4.4*C(a),4.9-2.3*S(a),4.2*S(a)) for a in range(0,361,24)],.22,o.a,n=5); return 5.9,3.,1.1,1.1,2.2,3.1,4.9,1.2,2.4,8.5,1.5
@shape
def s_ufo(b,o,G): b.ball((0,4.5,0),1,o.c,(4.6,1.35,4.4),64); b.ball((0,5.6,0),1,o.c2,(2.7,2.7,2.6),50,low=5.2); b.ring((0,5.2,0),2.8,.28,o.g,16); [b.ball((4.1*C(a),4.5,3.9*S(a)),.42,o.a,n=10,neon=True) for a in range(15,375,45)]; b.rod((0,8.1,0),(0,9.6,0),.14,'#c9ced8'); b.ball((0,9.8,0),.42,o.a,n=10,neon=True); return 6.7,2.4,.95,1.,1.8,4.3,4.6,1.3,3.7,8.3,1.3
@shape
def s_bag(b,o,G): b.box((0,4.8,0),(5.4,6.,3.4),o.c,bev=.3); [b.path([(-1.3,7.8,z),(-1.1,10.,z),(1.1,10.,z),(1.3,7.8,z)],.22,o.a) for z in(1.1,-1.1)]; b.box((0,2.6,1.72),(5.45,.9,.1),o.c2); [b.box((x,8.4,z),(1.3,1.5,1.1),c,(8,20,r),.2) for x,z,c,r in((-1.4,0,o.a,10),(1.3,.2,o.c2,-12),(0,-.5,WHITE,4))]; return 5.7,1.78,1.05,1.05,2.1,2.7,5.2,1.3,1.9,8.2,1.4
@shape
def s_vending(b,o,G): b.box((0,5.4,0),(5.4,7.4,3.6),o.c,bev=.4); b.box((-.6,7.,1.8),(3.4,2.9,.25),INKY); [b.rod((x,6.+1.5*r,1.95),(x,6.8+1.5*r,1.95),.3,c,.3,8) for r in(0,1) for x,c in((-1.7,'#ff4a4a'),(-.6,'#4fb8ff'),(.5,'#ffd21a'))]; b.box((1.95,7.,1.85),(.9,1.6,.2),o.a); b.box((0,9.2,0),(5.6,.5,3.8),o.a); b.box((0,2.5,1.82),(3.,.8,.2),INKY); return 4.9,1.9,1.1,1.,1.9,2.8,4.9,1.3,1.9,9.4,1.5
@shape
def s_speaker(b,o,G): b.box((0,5.5,0),(5.4,7.2,3.8),o.c,bev=.5); b.rod((0,3.6,1.85),(0,3.6,2.15),1.65,INKY,1.5,14); b.ring((0,3.6,2.1),1.6,.2,o.a,14,(0,0,1)); b.ball((0,3.6,2.1),.75,o.a,(1,1,.6),16); [b.ball((x,y,1.95),.26,o.g,n=8) for x in(2.2,-2.2) for y in(8.5,2.4)]; [b.box((k*2.8,5.5,0),(.4,2.4,1.),o.c2) for k in(1,-1)]; return 7.3,1.98,1.05,1.05,1.4,2.8,5.8,1.3,2.,9.1,1.5
@shape
def s_vinyl(b,o,G): b.rod((0,5.6,-.35),(0,5.6,.35),3.9,INKY,3.9,26); [b.ring((0,5.6,.38),r,.07,'#4a3f5a',22,(0,0,1)) for r in(2.9,3.4)]; b.rod((0,5.6,.3),(0,5.6,.55),2.35,o.c,2.3,20); b.ring((0,5.6,0),3.85,.22,o.a,26,(0,0,1)); b.rod((0,5.6,-.6),(0,5.6,-.3),2.2,o.c2,2.3,20); return 5.9,.72,.95,.98,1.7,3.7,5.2,1.1,2.2,9.4,1.3
@shape
def s_lavalamp(b,o,G): cyl(b,1.6,3.2,2.3,o.c2,1.7,14); cyl(b,3.2,8.4,1.8,o.c,1.5,14); b.ball((0,5.,0),1,o.c,(2.3,2.3,2.2),44); cyl(b,8.4,9.8,1.7,o.c2,.8,14); [b.ball(p,r,o.a,n=16,neon=True) for p,r in(((1.4,6.7,.9),.55),((-1.5,3.9,1.2),.6),((-1.1,7.3,.6),.45),((1.2,3.5,1.2),.4),((.3,7.8,1.2),.35),((-.4,6.,-1.9),.6),((.8,4.4,-1.9),.7))]; return 5.6,2.18,.95,1.,1.8,2.2,5.,1.1,1.9,9.7,.9
@shape
def s_anchor(b,o,G): cyl(b,2.4,8.6,1.05,o.c,.85,9); b.ring((0,9.7,0),1.05,.36,o.c2,12,(0,0,1)); b.box((0,8.,0),(4.6,.9,.95),o.c2,bev=.25); b.path([(3.8*S(a),5.6-3.4*C(a),0) for a in range(-78,79,26)],.8,o.c,.8,8); [b.hull([(k*3.7+k*x,5.1+y,z) for x,y,z in((-1.1,0,0),(1.1,0,0),(0,1.9,0),(0,.1,.6),(0,.1,-.6))],o.a) for k in(1,-1)]; b.ball((0,5.6,.2),1.75,o.c,n=40); return 5.9,1.75,.8,.9,1.6,1.4,6.9,.9,2.3,10.6,.9
@shape
def s_sub(b,o,G): b.ball((0,5.,0),1,o.c,(2.9,2.7,4.2),70); b.rod((0,7.2,-.5),(0,9.,-.5),1.3,o.c2,1.1,12); b.path([(0,9.,-.5),(0,10.6,-.5),(0,10.7,.6)],.28,o.dk); [b.ring((k*2.75,5.2,z),.62,.2,o.g,10,(1,0,0)) for k in(1,-1) for z in(1.2,-1.)]; [b.ball((k*2.72,5.2,z),.5,o.a,(.4,1,1),12,neon=True) for k in(1,-1) for z in(1.2,-1.)]; [b.blade((0,5.,-4.1),(0,0,-1),(S(a),C(a),0),1.,1.9,hexc(o.g),hexc(o.g),'scale',.1,.1) for a in(0,120,240)]; return 5.7,3.6,.95,1.,1.8,2.8,4.4,1.2,2.5,8.9,1.
@shape
def s_star(b,o,G): b.hull([(0,5.3,1.6),(0,5.3,-1.6)]+[(2.*S(a),5.3+2.*C(a),z) for a in range(36,396,72) for z in(.7,-.7)],o.c); [b.hull([(4.6*S(a),5.3+4.4*C(a),0)]+[(2.1*S(a+d),5.3+2.1*C(a+d),z) for d in(36,-36) for z in(.75,-.75)]+[(1.6*S(a),5.3+1.6*C(a),z) for z in(1.3,-1.3)],o.c) for a in range(0,360,72)]; [b.ball((r*S(a),5.3+r*C(a),1.05-.13*(r-2)*2),.34-.05*(r-2),o.a,(1,1,.7),10) for a in range(0,360,72) for r in(2.3,3.3)]; return 5.8,1.55,.85,.95,1.6,2.9,5.9,1.3,2.6,9.6,.7
@shape
def s_mitten(b,o,G): b.ball((0,6.1,0),1,o.c,(2.7,3.1,1.8),60); b.ball((3.,5.2,0),1,o.c,(1.1,1.7,1.1),26); cyl(b,1.9,3.8,2.5,o.c2,2.4,14); [b.box((2.5*S(a),2.8,2.5*C(a)),(.5,1.7,.4),o.a if a%60 else o.c2,(0,a,0),.1) for a in range(0,360,30)]; [b.gem((x,y,1.45),(0,0,1),.3,.4,o.a) for x,y in((0,8.4),(-1.7,7.7),(1.6,7.8),(-2.1,4.6),(1.5,4.2))]; return 6.4,1.72,1.,1.02,1.9,2.6,4.3,1.1,2.1,9.1,1.3
@shape
def s_snowglobe(b,o,G): cyl(b,1.7,3.6,2.9,o.c2,2.6,16); b.ball((0,6.2,0),3.1,o.c,n=84); b.ring((0,3.7,0),2.65,.3,o.g,16); [b.ball((3.1*q*S(a),6.2+3.1*t,3.1*q*C(a)),.32,WHITE,n=8) for a,t,q in((60,.5,.86),(120,.1,.99),(180,.6,.8),(230,0,1.),(300,.4,.91),(15,.85,.52),(150,-.4,.91),(270,-.35,.93))]; return 6.4,2.95,1.1,1.05,2.1,2.7,4.7,1.2,1.9,9.2,1.3
@shape
def s_lantern(b,o,G): b.rod((0,1.8,0),(0,2.8,0),2.7,o.c,2.4,8); b.rod((0,7.6,0),(0,9.2,0),2.8,o.c,1.,8); b.rod((0,2.8,0),(0,7.6,0),2.1,'#ffd98a',2.1,8); [b.rod((2.2*S(a),2.8,2.2*C(a)),(2.2*S(a),7.6,2.2*C(a)),.24,o.c2) for a in range(45,360,45) if a!=360]; b.path([(-1.1,9.,0),(-.9,10.4,0),(.9,10.4,0),(1.1,9.,0)],.24,o.c2); [b.ball((0,4.6,-2.05),.9,o.a,(1,1.4,.4),14,neon=True)]; return 5.7,2.05,.9,.95,1.8,2.3,5.6,1.2,2.,9.9,1.
@shape
def s_minecart(b,o,G): b.hull([(k*x,y,z) for k in(1,-1) for x,y,z in((2.2,2.6,1.7),(2.2,2.6,-1.7),(3.3,6.8,2.4),(3.3,6.8,-2.4))],o.c); b.box((0,6.8,2.4),(7.,.6,.5),o.c2); b.box((0,6.8,-2.4),(7.,.6,.5),o.c2); [b.box((k*3.3,6.8,0),(.5,.6,5.),o.c2) for k in(1,-1)]; [b.gem((x,6.7,z),(x*.25,1,z*.2),l,.75,o.a) for x,z,l in((-2.,.8,2.),(-.6,-.4,2.9),(1.,.6,2.3),(2.2,-.5,1.9),(-1.6,-1.,2.2),(.4,-1.3,2.))]; [b.rod((k*2.6,2.1,z),(k*3.1,2.1,z),.95,o.dk,.95,11) for k in(1,-1) for z in(1.4,-1.4)]; return 5.2,2.12,1.1,1.05,2.1,3.,4.9,1.2,2.7,9.,1.4
@shape
def s_crystal(b,o,G): b.rod((0,1.5,0),(0,6.6,0),1.6,o.c,2.8,7); b.rod((0,6.6,0),(0,10.2,0),2.8,o.c,.1,7); [b.gem((x,y,z),(x,1.6,z),l,.8,o.a) for x,y,z,l in((-2.1,3.6,-.6,2.9),(2.2,3.9,-.5,2.6),(0,3.6,-2.,3.),(-1.2,2.2,1.2,1.4),(1.4,2.,1.,1.3))]; return 6.1,2.5,.95,1.05,1.9,2.4,5.,1.,2.1,9.6,.7
@shape
def s_gift(b,o,G): b.box((0,4.5,0),(5.6,5.2,5.),o.c,bev=.25); b.box((0,7.4,0),(6.2,1.1,5.6),o.c2,bev=.2); [b.box((0,4.8,0),q,o.a,bev=.05) for q in((1.1,6.4,5.75),(5.9,6.4,1.1))]; [b.ball((k*1.2,8.8,0),1,o.a,(1.25,.85,.7),18) for k in(1,-1)]; b.ball((0,8.6,0),.6,o.a,n=12); return 5.2,2.85,1.35,1.05,2.2,2.9,5.,1.4,2.,8.2,1.3
@shape
def s_drum(b,o,G): cyl(b,2.,7.6,3.1,o.c,3.1,18); [b.ring((0,y,0),3.15,.34,o.g,18) for y in(2.3,7.5)]; b.rod((0,7.6,0),(0,7.85,0),2.95,WHITE,2.85,18); [b.path([(3.15*S(a),2.4,3.15*C(a)),(3.15*S(a+20),7.4,3.15*C(a+20))],.13,o.a,n=5) or b.path([(3.15*S(a+40),2.4,3.15*C(a+40)),(3.15*S(a+20),7.4,3.15*C(a+20))],.13,o.a,n=5) for a in range(30,310,40)]; [b.rod((k*.6,8.,.4),(k*2.4,9.8,-1.4),.2,'#e8c48a') or b.ball((k*2.4,9.8,-1.4),.45,o.a,n=10) for k in(1,-1)]; return 5.6,3.05,1.1,1.05,2.2,3.1,5.3,1.3,2.1,8.,1.6
@shape
def s_jackbox(b,o,G): b.box((0,3.6,0),(5.4,4.,5.),o.c,bev=.25); [b.box((k*2.72,3.6,0),(.12,1.7,1.7),o.a,(45,0,0),.05) for k in(1,-1)]; b.box((0,5.9,-2.6),(5.6,3.6,.4),o.c2,(-18,0,0)); b.path([(.7*S(a*1.),5.6+a/360*.85,.7*C(a)) for a in range(0,1080,60)],.18,'#c9ced8',n=5); b.ball((0,9.,0),1.7,o.a,n=40); [b.lock((0,10.,0),(S(a),.75,C(a)*.4),(0,1,0),2.3,1.,.5,hexc(o.c if i%2 else o.c2),hexc(o.g)) for i,a in enumerate((-80,0,80))]; b.ball((0,8.8,1.7),.45,'#ff3a3a',n=12); return 3.9,2.6,1.15,1.,2.,2.8,4.2,1.3,1.8,10.4,1.1
@shape
def s_nutcracker(b,o,G): cyl(b,2.6,6.2,2.,o.c,1.9,12); cyl(b,6.2,9.,1.85,'#ffd9b0',1.8,12); b.rod((0,9.,0),(0,11.6,0),1.9,INKY,2.1,12); b.ring((0,9.1,0),1.95,.24,o.g,12); [b.rod((k*2.,6.2,0),(k*2.6,6.5,0),1.,o.g,.8,10) for k in(1,-1)]; [b.ball((0,5.5-1.*i,1.95),.28,o.g,n=8) for i in range(3)]; b.box((0,2.9,0),(4.1,.6,4.),o.c2); [b.box((k*.75,7.,1.75),(1.4,.45,.4),WHITE,(0,0,-k*14)) for k in(1,-1)]; return 7.9,1.72,.75,.85,1.3,2.1,5.9,.9,2.6,11.4,.9
@shape
def s_train(b,o,G): b.rod((0,4.8,-1.6),(0,4.8,2.6),2.1,o.c,2.1,14); b.ring((0,4.8,2.4),2.1,.25,o.g,16,(0,0,1)); b.box((0,5.9,-2.6),(4.6,5.2,2.8),o.c2,bev=.3); b.box((0,8.7,-2.6),(5.2,.5,3.4),o.a); b.rod((0,6.6,1.3),(0,8.8,1.3),.7,o.dk,1.05,10); b.ball((0,7.,-.3),.75,o.g,n=16); b.hull([(k*x,y,z) for k in(1,-1) for x,y,z in((2.1,1.2,2.6),(1.9,2.8,2.4),(.1,1.2,4.2))],o.a); [b.rod((k*1.9,2.,z),(k*2.4,2.,z),1.1,o.dk,1.1,12) for k in(1,-1) for z in(.9,-1.7)]; return 5.3,2.72,.9,1.,1.8,2.2,4.6,1.1,2.4,9.,1.2
@shape
def s_candy(b,o,G): b.path([(0,1.8,0),(0,7.4,0),(.5,9.2,0),(2.1,9.9,0),(3.5,9.,0),(3.7,7.6,0)],1.35,o.c,1.25,11); [b.ring((0,2.8+1.25*i,0),1.33,.3,o.a,12,(.35,1,0)) for i in range(4)]; [b.ring(p,1.3,.3,o.a,12,d) for p,d in(((.8,9.4,0),(1,.55,0)),((2.8,9.7,0),(1,-.5,0)))]; return 5.8,1.3,.72,.9,1.4,1.3,4.9,.85,2.1,9.6,1.
@shape
def s_coal(b,o,G): b.hull([(3.2*C(a)*w,y,3.*S(a)*w) for y,w,q in((1.8,.7,0),(3.4,1.,15),(5.8,.95,40),(7.6,.55,20)) for a in range(q,360+q,52)],o.c,var=.16); [b.gem((x,y,z),(x,y-4,z),l,.8,o.a) for x,y,z,l in((-1.9,6.4,-1.,1.8),(2.2,5.6,-.9,1.7),(.2,7.2,-.6,1.9),(-2.6,3.4,-.6,1.5),(2.6,3.,.2,1.4),(0,4.6,-2.6,1.7))]; [b.path(P,.16,o.e,n=5,neon=True) for P in([(-2.4,5.4,1.6),(-1.9,4.4,2.2),(-2.3,3.6,2.1)],[(2.3,4.9,1.8),(1.9,4.,2.3),(2.4,3.3,2.)])]; return 5.4,2.75,1.05,1.05,2.,2.8,4.7,1.2,2.2,7.8,1.4
@shape
def s_candle(b,o,G): cyl(b,1.7,7.9,2.4,o.c,2.2,14); [b.path([(2.25*S(a),7.9,2.25*C(a)),(2.45*S(a),7.9-l,2.45*C(a))],.5,o.c3,.4) for a,l in((40,2.),(85,3.4),(130,1.6),(180,3.),(225,2.2),(275,3.6),(320,1.8))]; b.ball((0,7.9,0),1,o.c3,(2.3,.5,2.3),24); b.rod((0,8.,0),(0,8.9,0),.16,INKY); b.gem((0,8.6,0),(0,1,0),2.6,.85,'#ff8a2a',True); b.gem((0,8.7,.3),(0,1,0),1.6,.55,'#ffe14a',True); cyl(b,1.3,2.2,3.2,o.a,2.9,14); return 5.5,2.32,1.,1.02,1.9,2.4,4.9,1.2,1.7,8.6,1.2
@shape
def s_gate(b,o,G): [b.box((k*2.4,5.,0),(1.5,6.8,2.2),o.c,bev=.25) for k in(1,-1)]; b.box((0,8.7,0),(7.2,1.5,2.6),o.c2,bev=.3); b.box((0,5.,-.2),(3.5,6.2,1.2),o.dk,bev=.15); [b.horn((x,9.4,0),(x*.12,1,0),1.7,.5,o.a) for x in(-3.,-1.5,0,1.5,3.)]; [b.rod((x,2.2,.55),(x,7.8,.55),.2,o.g) for x in(-1.2,1.2)]; return 6.1,.75,.95,1.,2.,3.1,5.3,1.6,2.,9.8,1.2
@shape
def s_skull(b,o,G): b.ball((0,6.2,-.2),1,o.c,(3.1,2.9,3.1),76); b.box((0,3.4,.9),(3.6,1.7,3.),o.c,bev=.4); [b.box((x,2.75,2.35),(.55,.8,.35),WHITE,bev=.08) for x in(-1.2,-.4,.4,1.2)]; b.hull([(0,5.4,2.9),(.45,4.5,2.7),(-.45,4.5,2.7),(0,4.8,2.3)],INKY); [b.ball((k*2.55,5.1,1.),.95,o.c,(.7,1,1),18) for k in(1,-1)]; [b.path(P,.12,o.dk,n=5) for P in([(1.2,8.7,1.4),(.8,8.,2.),(1.3,7.4,2.2)],)]; return 6.3,2.65,1.15,1.2,2.3,2.7,3.9,1.2,2.5,8.9,1.5
@shape
def s_chest(b,o,G): b.box((0,3.9,0),(6.2,3.8,4.4),o.c,bev=.2); b.hull([(k*3.1,6.+2.3*S(a),-.5+2.3*C(a)) for k in(1,-1) for a in range(0,181,30)],o.c); b.box((0,5.75,1.95),(5.6,.35,.5),INKY); [b.horn((-2.4+.8*i,5.9,2.1),(0,-1,0),.65,.22,WHITE,4) for i in range(7)]; [b.box((k*2.2,3.9,0),(.7,3.95,4.55),o.g,bev=.08) for k in(1,-1)]; [b.ball((x,5.95,.6),.55,o.g,(1,.5,1),10) for x in(-1.6,-.4,.9,1.9)]; b.box((0,3.,2.3),(1.1,1.3,.3),o.a); return 7.2,1.75,1.15,1.,.8,3.2,4.6,1.4,2.2,8.3,1.5
@shape
def s_jar(b,o,G): b.ball((0,4.8,0),1,o.c,(3.1,3.2,3.),66,low=1.8); b.rod((0,7.4,0),(0,8.6,0),1.7,o.c2,2.1,14); b.ring((0,8.6,0),2.1,.26,o.g,14); [b.ring((0,y,0),r,.2,o.a,18) for y,r in((3.1,2.72),(6.8,2.45))]; [b.path([(k*1.8,8.1,0),(k*3.3,7.8,0),(k*2.9,6.,0)],.3,o.c2) for k in(1,-1)]; return 5.3,2.95,1.1,1.05,2.1,3.,4.4,1.2,2.,8.8,1.4
@shape
def s_tombstone(b,o,G): b.hull([(k*x,y,z) for z in(1.1,-1.1) for k in(1,-1) for x,y in((2.8,1.7),(2.8,6.6),(2.1,8.3),(.8,9.2))],o.c); b.box((0,1.9,0),(6.8,1.,3.4),o.c2); b.gem((0,7.9,1.05),(0,.1,1),.55,.55,o.a); [b.ball((x,2.5,1.5),.6,'#5fae3a',(1,.6,1),10) for x in(-2.7,2.8,-1.9)]; return 5.8,1.2,1.05,1.05,2.1,2.8,5.4,1.4,1.7,9.2,1.3
@shape
def s_anvil(b,o,G): b.hull([(k*x,y,z) for k in(1,-1) for z in(1.9,-1.9) for x,y in((2.9,2.),(2.6,2.9),(1.6,4.))],o.c2); b.box((0,4.6,0),(3.4,1.6,3.),o.c2,bev=.2); b.box((0,6.8,0),(6.4,3.2,3.8),o.c,bev=.35); b.horn((3.1,7.4,0),(1,.12,0),2.7,1.3,o.c,9,tip=o.c2); b.box((-3.6,7.7,0),(1.6,1.3,3.),o.c); [b.path(P,.15,o.e,n=5,neon=True) for P in([(2.2,8.,1.95),(1.8,7.2,1.98),(2.3,6.4,1.95)],[(-2.4,7.8,1.95),(-2.,7.,1.98),(-2.5,6.3,1.95)])]; return 7.,1.98,1.,1.,1.8,3.1,6.2,1.4,2.2,8.4,1.7
@shape
def s_bomb(b,o,G): b.ball((0,4.9,0),3.2,o.c,n=90); b.rod((0,7.7,0),(0,8.8,0),1.1,o.c2,1.,12); b.path([(0,8.7,0),(.4,9.8,0),(1.4,10.3,.1),(2.1,9.9,.2)],.22,'#e8c48a'); [b.gem((2.1,9.9,.2),(S(a),C(a),.2),1.,.3,'#ffb01a',True) for a in range(0,360,72)]; [b.horn((3.1*S(a)*q,4.9+3.1*t,3.1*C(a)*q),(S(a)*q,t,C(a)*q),1.2,.6,o.a) for a,t,q in((75,.1,1.),(-75,.1,1.),(130,.5,.86),(-130,.5,.86),(180,0,1.),(130,-.4,.9),(-130,-.4,.9))]; return 5.5,3.02,1.15,1.1,2.2,3.,4.2,1.2,2.1,8.4,1.2
@shape
def s_shield(b,o,G): b.hull([(k*x,y,z) for k in(1,-1) for x,y,z in((3.1,8.6,.3),(3.2,5.6,.4),(0,1.8,.4),(0,9.1,.8),(1.7,6.6,1.3),(3.,8.4,-.5),(3.1,5.6,-.5),(0,2.,-.5),(0,9.,-.5))],o.c); b.path([(3.1,8.6,.4),(3.25,5.6,.4),(1.9,3.4,.45),(0,1.8,.5),(-1.9,3.4,.45),(-3.25,5.6,.4),(-3.1,8.6,.4),(0,9.2,.6),(3.1,8.6,.4)],.34,o.g,n=7); b.gem((0,8.,1.),(0,.2,1),.8,.6,o.a); [b.ball((k*2.4,7.8,.95),.3,o.g,n=8) for k in(1,-1)]; return 6.2,1.42,1.05,1.05,2.,3.1,5.6,1.,2.6,9.3,1.3
@shape
def s_gearbox(b,o,G): b.rod((0,5.4,-.8),(0,5.4,.8),2.9,o.c,2.9,20); [b.box((3.4*S(a),5.4+3.4*C(a),0),(1.25,1.3,1.5),o.c2,(0,0,-a),.2) for a in range(0,360,45)]; b.rod((0,5.4,.7),(0,5.4,1.05),2.2,o.a,2.1,18); [b.ball((2.5*S(a),5.4+2.5*C(a),.85),.24,o.g,n=8) for a in range(22,382,45)]; return 5.8,1.2,.9,.98,1.7,3.6,5.2,1.1,2.4,9.6,1.1
@shape
def s_throne(b,o,G): b.box((0,3.4,.4),(5.2,2.4,4.2),o.c,bev=.3); b.box((0,6.6,-1.2),(5.2,6.4,1.4),o.c,bev=.35); b.box((0,6.5,-.45),(3.8,4.8,.4),o.a); [b.box((k*2.5,5.,.6),(1.,1.2,3.6),o.c2,bev=.2) for k in(1,-1)]; [b.ball((k*2.5,5.1,2.5),.7,o.g,n=14) for k in(1,-1)]; [b.horn((x,9.6,-1.2),(x*.2,1,0),1.9-.3*abs(x)/2,.5,o.g) for x in(-2.1,0,2.1)]; return 7.1,-.12,1.05,1.05,2.1,3.,4.6,1.5,2.3,9.8,1.3
@shape
def s_crown(b,o,G): cyl(b,2.6,5.6,3.1,o.c,3.3,16); [b.hull([(3.3*S(a+d),5.5,3.3*C(a+d)) for d in(-22,22)]+[(2.8*S(a+d),5.5,2.8*C(a+d)) for d in(-22,22)]+[(3.7*S(a),8.6,3.7*C(a))],o.c) for a in range(0,360,45)]; [b.ball((3.75*S(a),8.8,3.75*C(a)),.46,o.a,n=12) for a in range(0,360,45)]; [b.ring((0,y,0),r,.28,o.c2,18) for y,r in((2.8,3.15),(5.5,3.35))]; [b.gem((3.2*S(a),4.1,3.2*C(a)),(S(a),0,C(a)),.7,.55,o.a) for a in range(60,330,45)]; b.ball((0,5.4,0),1,o.a,(2.9,1.6,2.9),36); return 4.6,3.22,1.15,1.05,2.2,3.2,4.4,1.3,2.7,7.,1.4
@shape
def s_armor(b,o,G): b.hull([(k*x,y,z) for k in(1,-1) for x,y,z in((2.7,7.4,.8),(2.7,7.4,-1.),(1.7,3.,1.),(1.7,3.,-1.),(1.4,6.2,2.),(1.2,4.,1.6))],o.c); [b.ball((k*2.9,7.3,0),1.35,o.c2,(1,.9,1),24) for k in(1,-1)]; [b.horn((k*3.3,8.2,0),(k*.6,1,0),1.3,.4,o.g) for k in(1,-1)]; b.box((0,3.,0),(3.9,1.,2.8),o.a); b.rod((0,7.2,.1),(0,10.4,.1),1.75,o.c,1.5,10); b.ball((0,10.4,.1),1,o.c,(1.5,.8,1.5),24); b.box((0,9.2,1.55),(2.6,1.2,.5),INKY); b.box((0,8.2,1.65),(.5,1.4,.4),o.g); [b.lock((0,11.,-.1-.3*i),(0,1.,-.7-.3*i),(0,0,-1),2.6,.7,.5,hexc(o.a)*SH[i],hexc(o.a)*1.4) for i in range(3)]; return 9.3,1.72,.7,.8,1.1,2.9,6.6,1.,2.9,10.9,.9
@shape
def s_cloud(b,o,G): [b.ball(p,r,o.c if i%3 else o.c3,n=34) for i,(p,r) in enumerate((((0,5.2,0),2.9),((2.3,4.9,-.1),1.9),((-2.3,4.9,-.1),1.9),((1.3,7.1,-.3),1.8),((-1.2,7.2,-.3),1.7),((0,3.4,.1),1.9),((1.8,3.6,.6),1.3),((-1.8,3.6,.6),1.3),((0,6.,-2.),1.9)))]; [b.gem((x,2.6,z),(0,-1,0),.9,.3,o.a) for x,z in((2.7,0),(-2.7,.2),(0,-1.8))]; return 5.5,2.75,1.05,1.05,2.1,3.5,4.6,1.,2.6,8.7,1.4
@shape
def s_balloon(b,o,G): b.ball((0,7.,0),1,o.c,(3.1,3.3,3.),76); [b.path([(3.12*S(a)*q,7.+3.32*t,3.02*C(a)*q) for t,q in((.92,.39),(.5,.87),(0,1.),(-.5,.87),(-.92,.39))],.24,o.a,n=5) for a in range(36,350,72)]; [b.rod((x,4.,z),(x*.8,2.8,z*.8),.12,'#e8c48a') for x in(1.6,-1.6) for z in(1.3,-1.3)]; b.box((0,2.1,0),(3.,1.8,2.6),'#c08a4a',bev=.2); b.box((0,3.,0),(3.3,.35,2.9),o.c2); return 7.4,2.9,1.1,1.05,2.1,2.9,6.,.9,1.7,10.2,1.2
@shape
def s_harp(b,o,G): b.path([(-2.2,2.2,0),(-2.6,6.,0),(-2.1,9.6,0),(-.7,10.4,0),(.8,9.2,0),(2.6,9.4,0)],.75,o.c,.6,9); b.path([(-2.2,2.2,0),(.4,3.4,0),(2.4,6.2,0),(2.8,9.4,0)],1.15,o.c,.6,9); [b.rod((x,3.+1.0*i+.1,0),(x,9.3,0),.07,o.g,n=4) for i,x in enumerate((-1.4,-.7,0,.7,1.4))]; b.ball((-.1,4.7,.2),1.95,o.c2,n=40); b.ball((-.7,10.6,0),.7,o.a,n=14); b.ball((2.8,9.6,0),.6,o.a,n=12); return 5.,2.,.85,.92,1.7,2.1,4.3,1.1,2.5,10.8,.8
@shape
def s_rose(b,o,G): b.path([(0,1.6,0),(-.2,3.2,0),(0,5.,0)],.8,o.c2,.7,9); [b.horn((k*.7,2.4+1.2*i,0),(k,.2,0),.8,.3,o.dk) for k in(1,-1) for i in(0,1)]; b.ball((0,7.,0),1,o.c,(2.6,2.4,2.5),56); [b.lock((2.*S(a)*(1 if i else .7),6.4+i*-1.,2.*C(a)*(1 if i else .7)),(S(a)*(.7 if i else .35),.95,C(a)*(.7 if i else .35)),(S(a),.2,C(a)),2.9,2.,.45,hexc(o.c)*SH[(a//45+i)%5],hexc(o.tip)) for i in(1,0) for a in (range(45,360,45) if i else range(0,360,60))]; [b.lock((k*.6,3.,.2),(k,.5,.2),(0,1,0),2.2,1.2,.35,hexc(o.c2),hexc(o.c2)*1.8) for k in(1,-1)]; return 6.9,2.55,.9,.95,1.6,.8,4.4,.7,2.,9.6,1.2
@shape
def s_wateringcan(b,o,G): cyl(b,1.9,6.8,2.9,o.c,2.5,16); b.ring((0,6.8,0),2.5,.28,o.c2,16); b.path([(2.4,3.2,0),(4.4,5.6,0),(5.2,7.4,0)],.62,o.c2,.5); b.rod((5.1,7.2,0),(5.9,8.6,0),.5,o.a,1.3,11); b.path([(-1.9,6.8,0),(-2.4,8.9,0),(0,9.6,0),(1.9,8.6,0),(1.9,6.8,0)],.32,o.c2); b.ring((0,2.4,0),2.88,.24,o.a,16); [b.ball((1.9*C(a),7.1,1.6*S(a)),.55,c,n=10) for a,c in((40,'#ff7fc0'),(120,'#ffd23a'),(200,'#ffffff'),(280,'#ff7fc0'))]; return 5.1,2.72,1.05,1.03,2.1,2.7,4.8,1.2,2.1,7.4,1.4
@shape
def s_bread(b,o,G): b.box((0,4.6,0),(5.2,5.4,3.4),o.c,bev=.5); b.ball((0,7.2,0),1,o.c2,(3.4,1.9,2.2),44); b.ball((0,2.,0),1,o.c2,(2.8,.5,1.9),20); [b.box((x,8.7-.12*abs(x)*2,0),(.35,.35,2.2),o.c3,(0,24,0),.1) for x in(-1.6,0,1.6)]; b.box((0,4.9,1.72),(4.5,4.5,.15),o.c3,bev=.05); return 5.7,1.9,1.05,1.05,2.1,2.7,5.,1.3,1.9,8.9,1.6
@shape
def s_cupcake(b,o,G): b.rod((0,1.8,0),(0,5.,0),2.2,o.c2,3.,16); [b.box((2.65*S(a),3.4,2.65*C(a)),(.45,3.,.35),o.a,(-14*C(a) if 0 else 0,a,0),.08) for a in range(0,360,30)]; [b.ball((0,5.8+1.45*i,0),1,o.c,(3.2-.85*i,1.2,3.1-.85*i),40) for i in range(3)]; b.ball((0,10.1,0),.8,'#e8322a',n=18); studs(b,o,o.a,[((3.*C(a)*q,y,2.9*S(a)*q),.24) for a,y,q in((20,6.5,.95),(150,6.4,.95),(200,6.6,.9),(260,6.5,.95),(330,6.4,.95),(180,8.,.7),(300,8.,.7))]); return 6.1,3.,1.1,1.02,2.,2.9,4.6,1.2,2.,9.7,1.
@shape
def s_donut(b,o,G): b.ring((0,5.6,0),2.4,1.45,o.c2,16,(0,0,1)); b.ring((0,5.6,.45),2.4,1.25,o.c,16,(0,0,1)); [b.rod((2.4*S(a)+.3*C(a*3),5.6+2.4*C(a),1.6),(2.4*S(a)-.3*C(a*3),5.6+2.4*C(a)+.45*S(a*2),1.66),.15,c,n=5) for a,c in zip(range(0,360,30),['#4fe3ff','#ffd23a','#ff5a7a','#7dff5a','#ffffff','#b48aff']*2)]; b.ball((0,5.6,0),1.5,o.c3,(1,1,.8),30); return 5.9,1.35,.72,.85,1.3,3.6,5.2,1.3,2.5,9.4,1.3
@shape
def s_pancake(b,o,G): [b.rod((.15*(-1)**i,1.9+1.05*i,0),(.15*(-1)**i,2.8+1.05*i,0),3.2-.08*i,o.c if i%2 else o.c2,3.2-.08*i,18) for i in range(5)]; b.ball((0,7.3,0),1,o.a,(2.9,.45,2.8),36); [b.path([(2.6*S(a),7.2,2.6*C(a)),(3.25*S(a),6.4,3.25*C(a)),(3.25*S(a),6.4-l,3.25*C(a))],.42,o.a,.3) for a,l in((60,1.8),(120,2.8),(175,1.5),(230,2.6),(300,2.))]; b.box((.2,7.95,0),(1.8,.8,1.8),'#ffe88a',(0,20,0),.15); return 5.3,3.2,1.1,1.02,2.1,3.1,4.6,1.3,2.,8.2,1.4
@shape
def s_honey(b,o,G): b.ball((0,4.6,0),1,o.c,(3.,3.,2.9),64,low=1.9); b.rod((0,6.9,0),(0,8.1,0),2.1,o.c2,2.1,14); [b.path([(2.2*S(a),7.2,2.2*C(a)),(2.75*S(a),6.2,2.7*C(a)),(3.05*S(a),6.2-l,3.*C(a))],.42,o.a,.34) for a,l in((55,1.2),(110,2.4),(170,1.2),(235,2.2),(300,1.4))]; b.ball((0,8.2,0),1,o.a,(2.1,.5,2.1),24); b.rod((.6,8.2,0),(1.9,11.,-.4),.22,'#b8843e'); [b.ring((.75+.26*i,8.6+.55*i,-.05-.08*i),.6,.17,'#b8843e',9,(.42,1,-.1)) for i in range(3)]; return 5.1,2.88,1.1,1.05,2.1,2.9,4.4,1.2,2.1,8.7,1.3
@shape
def s_cake(b,o,G): cyl(b,1.9,4.6,3.5,o.c,3.4,18); cyl(b,4.6,7.2,2.6,o.c2,2.5,16); [b.ball((3.4*C(a),4.6,3.4*S(a)),.55,o.c3,n=10) for a in range(0,360,30)]; [b.ball((2.5*C(a),7.2,2.5*S(a)),.5,o.a,n=10) for a in range(0,360,40)]; [b.rod((x,7.2,z),(x,8.7,z),.2,WHITE) or b.gem((x,8.7,z),(0,1,0),.8,.25,'#ffb01a',True) for x,z in((0,.3),(1.1,-.6),(-1.1,-.6))]; return 5.9,2.62,.95,.95,1.7,3.2,4.4,1.3,2.,8.6,1.2
@shape
def s_trumpet(b,o,G): b.rod((0,1.8,0),(0,6.4,0),1.1,o.c,1.,12); b.rod((0,6.4,0),(0,9.6,0),1.,o.c,3.3,16); b.ring((0,9.6,0),3.3,.3,o.c2,18); b.rod((0,9.3,0),(0,9.65,0),2.7,INKY,2.9,16); b.path([(1.,3.,0),(2.6,3.4,0),(2.7,5.6,0),(1.,6.,0)],.4,o.c2); [b.rod((-1.6,3.1+1.2*i,.2),(-.8,3.1+1.2*i,.2),.4,o.a,.4,9) for i in range(3)]; b.ball((0,5.3,.2),1.9,o.c,n=40); return 5.6,2.,.85,.92,1.6,1.7,4.5,.9,2.1,10.,1.4
@shape
def s_bell(b,o,G): b.hull([(r*C(a),y,r*S(a)) for y,r in((2.2,3.5),(3.2,3.1),(5.6,2.6),(7.6,1.9),(8.4,.9)) for a in range(0,360,24)],o.c,var=.04); b.ring((0,2.3,0),3.5,.35,o.c2,20); b.ring((0,6.9,0),2.25,.2,o.a,16); b.ring((0,9.1,0),.75,.26,o.c2,10,(0,0,1)); b.ball((0,1.6,0),.9,o.dk,n=18); return 5.3,2.85,1.,1.05,2.,2.8,4.6,1.2,2.2,9.6,1.
@shape
def s_column(b,o,G): cyl(b,2.6,8.,2.1,o.c,1.9,16); [b.rod((2.05*S(a),2.6,2.05*C(a)),(1.9*S(a),8.,1.9*C(a)),.24,o.c3,.24,6) for a in range(45,340,36)]; b.box((0,2.1,0),(5.2,1.1,5.),o.c2,bev=.2); b.box((0,8.9,0),(5.6,.9,5.),o.c2,bev=.2); [b.ring((k*2.4,8.4,1.6),.62,.25,o.g,10,(0,0,1)) for k in(1,-1)]; [b.ball((k*2.4,8.4,1.6),.3,o.a,n=8) for k in(1,-1)]; return 6.,2.05,.9,.98,1.7,2.1,5.2,1.2,1.8,9.4,1.4
@shape
def s_chalice(b,o,G): b.ball((0,6.4,0),1,o.c,(3.1,3.,3.),60); b.ring((0,8.3,0),2.55,.32,o.c2,18); b.ball((0,8.2,0),1,o.a,(2.4,.6,2.4),24); cyl(b,2.4,4.,.8,o.c2,1.,10); cyl(b,1.6,2.4,2.6,o.c,1.2,14); [b.gem((3.05*S(a),6.,2.95*C(a)),(S(a),0,C(a)),.6,.5,o.a) for a in(60,110,180,250,300)]; [b.path([(k*2.4,8.,0),(k*4.,7.8,0),(k*3.8,5.6,0),(k*2.6,5.,0)],.3,o.c2) for k in(1,-1)]; return 6.7,2.9,1.05,1.03,2.,2.8,5.,1.1,2.1,8.8,1.5
@shape
def s_book(b,o,G): b.box((0,5.3,0),(5.4,6.8,2.4),o.c3,bev=.1); [b.box((0,5.3,z),(6.,7.2,.45),o.c,bev=.15) for z in(1.35,-1.35)]; b.box((-3.,5.3,0),(.5,7.2,3.),o.c2,bev=.15); [b.hull([(x*2.9,5.3+y*3.5,1.65),(x*1.6,5.3+y*3.5,1.65),(x*2.9,5.3+y*2.2,1.65),(x*2.9,5.3+y*3.5,1.4),(x*1.6,5.3+y*3.5,1.4),(x*2.9,5.3+y*2.2,1.4)],o.g) for x in(1,-1) for y in(1,-1)]; b.box((1.6,1.6,0),(.8,1.6,.2),o.a); return 6.,1.62,1.05,1.05,2.1,3.,5.2,1.3,2.1,8.8,1.5
@shape
def s_pumpkin(b,o,G): [b.ball((1.6*S(a),4.7,1.5*C(a)),1,o.c if i%2 else o.c2,(1.75,2.9,1.75),34) for i,a in enumerate(range(0,360,45))]; b.path([(0,7.3,0),(.2,8.5,0),(1.1,9.2,0)],.6,o.a,.4); [b.lock((0,7.5,0),(S(a),.15,C(a)),(0,1,0),1.8,1.,.3,hexc(o.a),hexc(o.a)*1.6) for a in(60,180,300)]; return 5.2,3.15,1.15,1.1,2.3,3.1,4.6,1.2,2.1,8.,1.4
@shape
def s_egg(b,o,G): b.ball((0,5.2,0),1,o.c,(2.9,3.7,2.8),76); [b.ring((0,y,0),r,.24,o.a,18) for y,r in((3.3,2.55),(7.3,2.35))]; [b.ball((2.85*q*S(a),5.2+3.7*t,2.75*q*C(a)),.5,o.c2,(1,1,1),12) for a,t,q in((80,.1,.99),(130,.2,.98),(190,0,1.),(240,.25,.97),(290,.05,1.),(60,-.35,.94),(160,-.25,.97),(320,-.35,.94))]; return 5.7,2.72,1.05,1.05,2.,2.7,4.7,1.1,2.1,8.8,1.3
# ---------- hats: h the head's Soup, p the top of the head, r how wide the head is there
HATS={}
def hat(f): HATS[f.__name__[2:]]=f; return f
def rim(h,p,r,R,c,y=0.): h.rod(p+A((0,y-.12,0)),p+A((0,y+.14,0)),R*r,c,R*r*.96,14)
@hat
def h_cap(h,p,r,o): h.ball(p,r,o.a,(1,.85,1),26,low=p[1]-.15); h.box(p+A((0,.05,r*1.15)),(r*1.5,.22,r*1.1),o.c2,(8,0,0),.1); h.ball(p+A((0,r*.85,0)),.2,o.g,n=8)
@hat
def h_tophat(h,p,r,o): rim(h,p,r,1.35,INKY); h.rod(p,p+A((0,2.1,0)),r*.85,INKY,r*.95,12); h.ring(p+A((0,.4,0)),r*.88,.2,o.a,12)
@hat
def h_crown(h,p,r,o): h.rod(p-A((0,.15,0)),p+A((0,.7,0)),r*.95,GOLD,r*1.05,12); [h.horn(p+A((S(a)*r*.95,.6,C(a)*r*.95)),(S(a)*.2,1,C(a)*.2),1.1,.32,GOLD,5) for a in range(0,360,60)]; [h.gem(p+A((S(a)*r*.98,.3,C(a)*r*.98)),(S(a),.1,C(a)),.4,.26,o.a) for a in range(0,360,60)]
@hat
def h_chef(h,p,r,o): h.rod(p-A((0,.1,0)),p+A((0,1.1,0)),r*.85,WHITE,r*.9,12); [h.ball(p+A((S(a)*r*.6,1.6,C(a)*r*.6)),r*.62,WHITE,(1,.85,1),18) for a in range(0,360,72)]; h.ball(p+A((0,2.1,0)),r*.6,WHITE,n=16); h.ring(p+A((0,.2,0)),r*.9,.17,o.a,12)
@hat
def h_cone(h,p,r,o): rim(h,p,r,1.1,o.dk); [h.rod(p+A((0,.75*i,0)),p+A((0,.75*i+.8,0)),r*(.85-.2*i),o.a if i%2==0 else WHITE,r*(.65-.2*i),10) for i in range(4)]
@hat
def h_party(h,p,r,o): h.rod(p-A((0,.1,0)),p+A((0,2.6,0)),r*.8,o.a,.08,10); [h.ball(p+A((S(a)*r*(.75-.2*i),.3+.7*i,C(a)*r*(.75-.2*i))),.24,o.e if i%2 else WHITE,n=8) for i in range(3) for a in(20+50*i,140+50*i,260+50*i)]; h.ball(p+A((0,2.7,0)),.45,WHITE,n=12)
@hat
def h_flower(h,p,r,o): h.rod(p-A((0,.2,0)),p+A((.2,1.1,0)),.17,'#2f9a3c',.14,6); [h.ball(p+A((.2+S(a)*.68,1.5+C(a)*.68,.05)),.46,o.a,(1,1,.55),12) for a in range(0,360,60)]; h.ball(p+A((.2,1.5,.2)),.42,'#ffd23a',(1,1,.7),12); h.lock(p,(1,.5,.2),(0,1,0),1.2,.6,.2,hexc('#2f9a3c'),hexc('#7ade5a'))
@hat
def h_leaf(h,p,r,o): [h.lock(p-A((0,.1,0)),(S(a)*.8,.8,C(a)*.8),(0,1,0),1.7,.85,.25,hexc('#2f9a3c')*SH[i],hexc('#8be04a'),-.15) for i,a in enumerate((10,130,250))]; h.rod(p,p+A((0,.9,0)),.2,'#6a4a22',.14,6)
@hat
def h_shroom(h,p,r,o): h.rod(p-A((0,.1,0)),p+A((0,.8,0)),r*.45,IV,r*.4,9); h.ball(p+A((0,.8,0)),r*1.3,o.a,(1,.8,1),34,low=p[1]+.7); [h.ball(p+A((S(a)*r*.95,1.1+.4*(i%2),C(a)*r*.95)),.3,WHITE,(1,.7,1),9) for i,a in enumerate(range(0,360,60))]
@hat
def h_miner(h,p,r,o): h.ball(p,r*1.05,'#ffb81c',(1,.8,1.05),28,low=p[1]-.1); rim(h,p,r,1.22,'#d98e10'); h.rod(p+A((0,.45,r*.8)),p+A((0,.5,r*1.3)),.45,IRON,.5,9); h.rod(p+A((0,.5,r*1.3)),p+A((0,.5,r*1.38)),.38,'#fff2a0',.36,9,neon=True)
@hat
def h_viking(h,p,r,o): h.ball(p,r*1.02,IRON,(1,.85,1),28,low=p[1]-.1); h.ring(p+A((0,.05,0)),r*1.02,.2,GOLD,12); [h.path([p+A((k*r*.8,.4,0)),p+A((k*(r+.8),.8,0)),p+A((k*(r+1.),1.9,.2))],.38,IV,.06) for k in(1,-1)]
@hat
def h_wizard(h,p,r,o): rim(h,p,r,1.5,o.c2); h.path([p,p+A((0,1.3,0)),p+A((.3,2.4,-.2)),p+A((1.,3.,-.3))],r*.9,o.a,.12,9); h.ring(p+A((0,.3,0)),r*.85,.18,GOLD,12); h.gem(p+A((0,.6,r*.72)),(0,.2,1),.35,.3,'#ffe060')
@hat
def h_halo(h,p,r,o): h.ring(p+A((0,1.1,0)),r*.85,.19,'#ffd84a',16,neon=True); [h.horn(p+A((S(a)*r*.85,1.15,C(a)*r*.85)),(S(a)*.4,1,C(a)*.4),.7,.18,GOLD,5) for a in range(0,360,60)]
@hat
def h_antenna(h,p,r,o): [(h.path([p+A((k*.35,-.1,0)),p+A((k*.7,1.,0)),p+A((k*1.1,1.9,.2))],.14,IRON,.11,5),h.ball(p+A((k*1.1,2.05,.2)),.34,o.a,n=12,neon=True)) for k in(1,-1)]
@hat
def h_propeller(h,p,r,o): h.ball(p,r*.95,o.a,(1,.7,1),24,low=p[1]-.1); h.rod(p+A((0,.6,0)),p+A((0,1.3,0)),.14,IRON,.12,6); [h.hull([p+A((k*x,1.35+k*z*.35+e,z)) for x,z in((.1,.14),(.1,-.14),(1.1,.42),(1.1,-.36),(1.75,.3),(1.8,-.1)) for e in(-.08,.08)],o.c2 if k>0 else WHITE) for k in(1,-1)]; h.ball(p+A((0,1.4,0)),.25,GOLD,n=9)
@hat
def h_phones(h,p,r,o): h.path([p+A((r*1.15*S(a),-1.1+1.35*C(a),0)) for a in range(-90,91,30)],.24,INKY,n=6); [(h.rod(p+A((k*r*1.05,-1.2,0)),p+A((k*r*1.5,-1.2,0)),.8,o.a,.7,11),h.rod(p+A((k*r*1.5,-1.2,0)),p+A((k*r*1.56,-1.2,0)),.4,o.e,.4,9,neon=True)) for k in(1,-1)]
@hat
def h_cowboy(h,p,r,o): h.hull([p+A((S(a)*r*1.7,.25*abs(S(a)),C(a)*r*1.25))+A((0,e,0)) for a in range(0,360,30) for e in(-.1,.12)],o.a); h.ball(p+A((0,.6,0)),r*.8,o.a,(1,1.05,1),24,low=p[1]); h.ring(p+A((0,.3,0)),r*.84,.16,o.g,12)
@hat
def h_beret(h,p,r,o): h.ball(p+A((.3,.15,0)),r*1.2,o.a,(1.1,.42,1),26); h.rod(p+A((.3,.5,0)),p+A((.35,1.,0)),.13,o.a,.1,5)
@hat
def h_fez(h,p,r,o): h.rod(p-A((0,.1,0)),p+A((0,1.4,0)),r*.8,o.a,r*.6,12); h.path([p+A((0,1.45,0)),p+A((r*.75,1.35,0)),p+A((r*.95,.5,0))],.09,GOLD,n=5); h.ball(p+A((r*.95,.35,0)),.24,GOLD,(1,1.6,1),9)
@hat
def h_beanie(h,p,r,o): h.ball(p,r*1.02,o.a,(1,.95,1),30,low=p[1]-.1); h.ring(p,r*1.02,.32,o.c2 if o.c2!=o.a else WHITE,13); h.ball(p+A((0,r*1.05,0)),.5,WHITE,n=16)
@hat
def h_bow(h,p,r,o): [h.hull([p+A((k*x,y,z)) for x,y,z in((0,.3,.25),(0,.7,.25),(1.4,1.15,0),(1.5,-.05,0),(1.3,.5,.45),(1.3,.5,-.35))],o.a) and h.path([p+A((k*.2,.5,.42)),p+A((k*.9,.75,.42)),p+A((k*1.35,.85,.2))],.11,mix(o.a,'#ffffff',.3),.08,5) and h.path([p+A((k*.2,.4,.4)),p+A((k*.9,.3,.42)),p+A((k*1.4,.2,.2))],.1,mix(o.a,'#1a0f1c',.35),.07,5) and h.ring(p+A((k*1.42,.55,0)),.52,.12,mix(o.a,'#ffffff',.3),8,(1,0,0)) for k in(1,-1)]; h.ball(p+A((0,.5,.2)),.4,o.g,n=12)
@hat
def h_candle(h,p,r,o): [(h.rod(p+A((x,-.1,z)),p+A((x,l,z)),.34,IV,.3,8),h.gem(p+A((x,l,z)),(0,1,0),.85,.26,'#ff9a1a',True)) for x,z,l in((0,.1,1.4),(.85,-.2,.9),(-.85,-.2,1.))]
@hat
def h_flame(h,p,r,o): [h.lock(p-A((0,.1,0)),(S(a)*.45,1,C(a)*.35-.1),(0,0,-1),l,.95,.5,hexc('#ff4a10'),hexc('#ffd23a')) for a,l in((0,2.3),(72,1.6),(144,1.9),(216,1.8),(288,1.6))]; h.gem(p,(0,1,0),1.2,.42,'#ffb020',True)
@hat
def h_bucket(h,p,r,o): h.rod(p-A((0,.1,0)),p+A((0,1.7,0)),r*.95,o.a,r*.7,12); h.ring(p,r*.97,.17,IRON,12); h.path([p+A((r*S(a),.2+1.*C(a)*.5,r*.6)) for a in range(-90,91,45)],.1,IRON,n=5)
@hat
def h_pirate(h,p,r,o):   # a dome and a brim that is folded up in front and behind
    h.ball(p,r*1.02,INKY,(1,.95,1),26,low=p[1]-.1); X=(-1.75,-1.2,-.6,0,.6,1.2,1.75); Y=(.15,.95,1.4,1.65,1.4,.95,.15); Z=lambda x:1.12-.3*abs(x)**1.4
    for f in(1,-1):
        B=lambda i,b,t:p+A((X[i]*r*(.92 if b==0 else 1),-.1+(.18*abs(X[i]))+(Y[i]*r*.85 if b else 0),f*(Z(X[i])*r*.85+(.28 if b else .05)+t)))
        [h.hull([B(j,b,t) for j in(i,i+1) for b in(0,1) for t in(0,.2)],mix(INKY,'#5a4a78',.18 if i%2 else .1)) for i in range(6)]; h.path([B(i,1,.1) for i in range(7)],.15,GOLD,n=6); h.path([B(i,0,.18) for i in range(7)],.1,o.a,n=5)
    q=p+A((0,.72*r,1.12*r+.42)); h.ball(q,.5,WHITE,(1,.95,.6),18); h.box(q+A((0,-.42,.05)),(.5,.3,.35),WHITE,bev=.06); [h.ball(q+A((k*.19,.03,.26)),.14,INKY,n=7) for k in(1,-1)]; [h.rod(q+A((-.75,-.55*k,-.05)),q+A((.75,.55*k,-.05)),.11,WHITE,n=6) for k in(1,-1)]; [h.ball(q+A((x*.78,y*.57,-.05)),.17,WHITE,n=8) for x in(1,-1) for y in(1,-1)]
@hat
def h_straw(h,p,r,o): rim(h,p,r,1.8,'#e8c35a'); h.ball(p+A((0,.15,0)),r*.9,'#f2d478',(1,.8,1),24,low=p[1]); h.ring(p+A((0,.25,0)),r*.92,.17,o.a,12)
@hat
def h_jester(h,p,r,o): [(h.path([p+A((0,-.05,0)),p+A((S(a)*.9,1.2,C(a)*.5)),p+A((S(a)*2.,1.,C(a)*1.))],r*.62,o.a if i%2 else o.c2,.16,8),h.ball(p+A((S(a)*2.1,.8,C(a)*1.05)),.34,GOLD,n=12)) for i,a in enumerate((90,180,270))]
@hat
def h_shell(h,p,r,o): h.hull([p+A((S(a)*1.35,1.35*C(a)+.2,z)) for a in range(-100,101,25) for z in(.2,-.2)]+[p+A((0,-.2,z)) for z in(.35,-.35)],o.a); [h.path([p+A((0,-.1,.3)),p+A((S(a)*1.25,1.25*C(a)+.2,.25))],.1,WHITE,n=5) for a in(-70,-35,0,35,70)]
@hat
def h_star(h,p,r,o): h.rod(p-A((0,.2,0)),p+A((0,.7,0)),.14,GOLD,.12,6); [h.gem(p+A((0,1.5,0)),(S(a),C(a),0),1.25,.42,'#ffd23a') for a in range(0,360,72)]
@hat
def h_cherry(h,p,r,o): [(h.path([p+A((0,1.5,0)),p+A((k*.5,1.1,0)),p+A((k*.7,.5,.1))],.1,'#3a8a2a',n=5),h.ball(p+A((k*.75,.3,.1)),.55,'#e8182a',n=18)) for k in(1,-1)]; h.lock(p+A((0,1.5,0)),(1,.3,0),(0,1,0),1.,.5,.15,hexc('#2f9a3c'),hexc('#7ade5a'))
@hat
def h_gear(h,p,r,o): h.rod(p+A((0,1.2,-.2)),p+A((0,1.2,.25)),1.,IRON,1.,14); [h.box(p+A((S(a)*1.1,1.2+C(a)*1.1,0)),(.45,.5,.42),IRON,(0,0,-a),.08) for a in range(0,360,45)]; h.rod(p+A((0,1.2,.25)),p+A((0,1.2,.4)),.4,o.a,.36,9)
@hat
def h_laurel(h,p,r,o): [h.lock(p+A((k*r*S(a),.1,r*C(a))),(k*C(a)*.7,.8,-S(a)*.7),(k*S(a),0,C(a)),.95,.42,.14,hexc(GOLD),hexc('#ffe680')) for k in(1,-1) for a in(18,48,78,108,138)]
@hat
def h_ice(h,p,r,o): [h.gem(p+A((S(a)*d,-.15,C(a)*d)),(S(a)*.3*d,1,C(a)*.3*d),l,.42,'#a8ecff') for a,d,l in((0,0,2.1),(60,.75,1.4),(180,.75,1.5),(300,.75,1.3))]
@hat
def h_egg(h,p,r,o): h.ball(p+A((0,0,0)),r*1.05,'#fffaf0',(1,.9,1),24,low=p[1]-.1); [h.horn(p+A((S(a)*r*.98,-.1,C(a)*r*.98)),(S(a)*.3,-1,C(a)*.3),.5,.35,'#fffaf0',4) for a in range(0,360,45)]
@hat
def h_nest(h,p,r,o): [h.ring(p+A((0,.15*i,0)),r*(.95+.08*i),.22,('#9a6a2a','#c08a3a')[i%2],11) for i in range(3)]; [h.ball(p+A((S(a)*.45,.6,C(a)*.45)),.42,WHITE,(1,1.25,1),14) for a in(0,120,240)]
# ---------- what stands on the back: spine = five places from the neck to the tail, big = one place for one big thing
BACK={}
def back(f): BACK[f.__name__[2:]]=f; return f
def row(q,f):
    for i,(p,d,k) in enumerate(q.spine): f(i,A(p),nz(d),k)
@back
def b_spikes(q,b,o): row(q,lambda i,p,d,k:b.horn(p-d*.2,d,1.9*k,.55*k,o.a,6))
@back
def b_gems(q,b,o): row(q,lambda i,p,d,k:[b.gem(p-d*.2+A((x*.7*k,0,0)),d+A((x*.55,0,0)),(1.7-.5*abs(x))*k,.42*k,o.a) for x in(-1,0,1)])
@back
def b_plates(q,b,o): row(q,lambda i,p,d,k:b.hull([p+A((x*.16,0,0))+d*y*k+A((0,0,z*k)) for x in(1,-1) for y,z in((-.3,.8),(-.3,-.8),(1.,.9),(1.2,-.7),(1.9,0))],o.a if i%2 else o.c2))
@back
def b_shrooms(q,b,o): row(q,lambda i,p,d,k:(b.rod(p-d*.3,p+d*.7*k,.28,IV,.24,7),b.ball(p+d*.75*k,.85*k,o.a,(1,.7,1),20),b.ball(p+d*1.25*k,.22,WHITE,n=7)))
@back
def b_flowers(q,b,o): row(q,lambda i,p,d,k:([b.ball(p+d*.35+A((S(a)*.5,0,C(a)*.5))*k,.36*k,(o.a,o.c3,o.c2)[i%3],(1,.6,1),9) for a in range(0,360,72)],b.ball(p+d*.5,.32*k,'#ffd23a',n=9)))
@back
def b_flames(q,b,o): row(q,lambda i,p,d,k:[b.lock(p-d*.2+A((x*.5,0,0)),d+A((x*.35,0,-.35)),(0,.2,-1),(2.-.5*abs(x))*k,.8*k,.4,hexc('#ff4a10'),hexc('#ffd23a')) for x in(-1,0,1)])
@back
def b_ice(q,b,o): row(q,lambda i,p,d,k:[b.gem(p-d*.2+A((x*.65*k,0,0)),d+A((x*.5,0,0)),(1.9-.7*abs(x))*k,.4*k,'#a8ecff') for x in(-1,0,1)])
@back
def b_candles(q,b,o): row(q,lambda i,p,d,k:(b.rod(p-d*.2,p+d*1.1*k,.34*k,IV,.3*k,8),b.gem(p+d*1.1*k,d,.75*k,.24*k,'#ff9a1a',True)))
@back
def b_coins(q,b,o): row(q,lambda i,p,d,k:b.rod(p+d*.75*k-A((0,0,.14)),p+d*.75*k+A((0,0,.14)),.85*k,GOLD,.85*k,12))
@back
def b_bones(q,b,o): row(q,lambda i,p,d,k:(b.rod(p-d*.2,p+d*1.1*k,.26*k,IV,.2*k,6),[b.ball(p+d*1.2*k+A((x*.24*k,0,0)),.3*k,IV,n=9) for x in(1,-1)]))
@back
def b_drops(q,b,o): row(q,lambda i,p,d,k:[b.ball(p+A((x*.75*k,0,.1*x)),.5*k,(o.a,o.c3,WHITE)[(i+x)%3],(1,.6,1),12) for x in(-1,0,1)])
@back
def b_strands(q,b,o): row(q,lambda i,p,d,k:[b.path([p+A((x*.5,-.1,.4)),p+d*.6+A((x*.9,0,0)),p+A((x*1.6,-.2,-.3)),p+A((x*2.1,-1.1,.1))],.24*k,o.a if x>0 else o.c3,.2*k,6) for x in(-1,1)])
def big(q): p,d,k=q.big; return A(p,float),nz(d),k
@back
def b_shell(q,b,o):
    p,d,k=big(q); b.ball(p,2.1*k,o.a,(1,.85,1),44); [b.ball(p+A(v)*2.*k*A((1,.85,1)),.6*k,o.c2,(1,.7,1),12) for v in map(nz,((0,1,0),(.8,.6,.3),(-.8,.6,.3),(0,.7,-.8),(.6,.2,-.8),(-.6,.2,-.8),(0,.6,.8)))]
@back
def b_barrel(q,b,o): p,d,k=big(q); c=p+d*.9*k; b.rod(c-A((1.7*k,0,0)),c+A((1.7*k,0,0)),1.25*k,'#9a5a22',1.25*k,12); [b.ring(c+A((x*k,0,0)),1.28*k,.16,IRON,12,(1,0,0)) for x in(-1.2,0,1.2)]
@back
def b_chest(q,b,o): p,d,k=big(q); c=p+d*.8*k; b.box(c,(2.7*k,1.5*k,1.8*k),'#9a5a22'); b.rod(c+A((-1.35*k,.7*k,0)),c+A((1.35*k,.7*k,0)),.9*k,'#b8702e',.9*k,10); [b.box(c+A((x*k,.2*k,0)),(.25,2.1*k,1.95*k),GOLD) for x in(-.95,.95)]; b.box(c+A((0,.4*k,.95*k)),(.55*k,.6*k,.2),GOLD)
@back
def b_tank(q,b,o): p,d,k=big(q); [(b.rod(p+d*.7*k+A((x*.75*k,-1.1*k,0)),p+d*.7*k+A((x*.75*k,1.1*k,0)),.62*k,o.a,.62*k,10),b.ball(p+d*.7*k+A((x*.75*k,1.15*k,0)),.6*k,IRON,n=14)) for x in(1,-1)]; b.ring(p+d*.7*k,1.45*k,.14,IRON,12,sq=(1,.55))
@back
def b_rocket(q,b,o): p,d,k=big(q); [(b.rod(p+d*.7*k+A((x*.85*k,0,-1.1*k)),p+d*.7*k+A((x*.85*k,0,1.1*k)),.55*k,WHITE,.55*k,10),b.horn(p+d*.7*k+A((x*.85*k,0,1.1*k)),(0,0,1),1.*k,.55*k,o.a,8),b.gem(p+d*.7*k+A((x*.85*k,0,-1.1*k)),(0,0,-1),1.1*k,.4*k,'#ffa020',True)) for x in(1,-1)]
@back
def b_speaker(q,b,o): p,d,k=big(q); c=p+d*1.*k; b.box(c,(2.7*k,2.2*k,1.5*k),INKY); [(b.rod(c+A((x*.65*k,0,s*.75*k)),c+A((x*.65*k,0,s*.85*k)),.55*k,o.a,.5*k,11),b.rod(c+A((x*.65*k,0,s*.85*k)),c+A((x*.65*k,0,s*.9*k)),.25*k,o.e,.22*k,8,neon=True)) for x in(1,-1) for s in(1,-1)]
@back
def b_cake(q,b,o): p,d,k=big(q); [b.rod(p+d*(.1+.75*i)*k,p+d*(.8+.75*i)*k,(1.6-.4*i)*k,(o.a,WHITE,o.c3)[i],(1.55-.4*i)*k,14) for i in range(3)]; b.ball(p+d*2.6*k,.45*k,'#e8182a',n=14)
@back
def b_umbrella(q,b,o): p,d,k=big(q); b.rod(p,p+d*3.*k,.14,IV,.12,6); t=p+d*3.2*k; [b.hull([t,t+A((0,-.15,0))]+[t+A((S(a+e)*2.2*k,-.8*k,C(a+e)*2.2*k)) for e in(-22.5,22.5)],o.a if i%2 else WHITE) for i,a in enumerate(range(0,360,45))]
@back
def b_house(q,b,o): p,d,k=big(q); c=p+d*.8*k; b.box(c,(1.9*k,1.6*k,1.8*k),IV); b.hull([c+A((x*1.3*k,.75*k,z*1.15*k)) for x in(1,-1) for z in(1,-1)]+[c+A((0,1.9*k,z*1.1*k)) for z in(1,-1)],o.a); b.box(c+A((0,0,.95*k)),(.6*k,.6*k,.12),'#ffe08a',neon=True)
@back
def b_nest(q,b,o): p,d,k=big(q); [b.ring(p+d*(.15+.25*i)*k,(1.2+.12*i)*k,.28,('#9a6a2a','#c08a3a')[i%2],12) for i in range(3)]; [b.ball(p+d*.7*k+A((S(a)*.55,0,C(a)*.55))*k,.5*k,o.a,(1,1.25,1),16) for a in(0,120,240)]
@back
def b_anvil(q,b,o): p,d,k=big(q); b.box(p+d*.35*k,(1.5*k,.8*k,1.1*k),IRON); b.box(p+d*1.1*k,(2.6*k,.75*k,1.4*k),IRON); b.horn(p+d*1.1*k+A((1.2*k,0,0)),(1,.1,0),1.3*k,.45*k,IRON,7)
@back
def b_cannon(q,b,o): p,d,k=big(q); c=p+d*.9*k; b.rod(c-A((0,0,1.3*k)),c+A((0,.3*k,1.7*k)),.8*k,IRON,.6*k,11); b.ring(c+A((0,.3*k,1.7*k)),.62*k,.16,GOLD,11,(0,0,1)); [b.rod(c+A((x*.95*k,-.4*k,-.3*k)),c+A((x*1.2*k,-.4*k,-.3*k)),.8*k,'#9a5a22',.8*k,11) for x in(1,-1)]
@back
def b_cape(q,b,o):   # heavy cloth: it hangs in folds, has a collar of fur and a cut edge
    p,d,k=big(q); p=p+d*.35*k; k*=1.18; X=(-1.,-.6,-.2,.2,.6,1.); fan(b,[(p+A((x*1.25,1.7,.15-.25*(1-x*x)))*k,p+A((x*1.75,.1,-.45-.35*(1-x*x)+.12*(i%2)))*k,p+A((x*2.15,-2.,-1.1-.45*(1-x*x)+.25*(i%2)))*k) for i,x in enumerate(X)],o.a,mix(o.a,'#1a0f1c',.35),.13*k,.28,.13,4,6,fade=.7)
    [b.lock(p+A((x*.27,1.6,.15-.3*(1-(x/5)**2)))*k,(x*.12,-.3,-1),(0,1,0),1.15*k,.62*k,.42*k,hexc(o.c3)*SH[(x+5)%5],hexc('#ffffff')) for x in range(-5,6)]; b.ring(p+A((0,1.75*k,.6*k)),1.15*k,.2,o.g,12)
@back
def b_key(q,b,o): p,d,k=big(q); b.rod(p,p+d*1.4*k,.24,GOLD,.24,7); [b.ring(p+d*1.9*k+A((x*.62*k,0,0)),.62*k,.2,GOLD,10,(0,.3,1) if abs(d[1])>.5 else (1,0,0)) for x in(1,-1)]
@back
def b_books(q,b,o): p,d,k=big(q); up=d if d[1]>.5 else A((0,.9,-.12)); [(b.box(p+(d*(.35+.62*i) if d[1]>.5 else d*.75+up*(i-1)*.66)*k,((2.3-.2*i)*k,.55*k,1.6*k),(o.a,o.c2,o.e)[i],(0,14*i-10,0),.08),b.box(p+(d*(.35+.62*i) if d[1]>.5 else d*.75+up*(i-1)*.66)*k+A((.1,0,.1 if d[1]>.5 else -.1)),((2.3-.2*i)*k,.38*k,1.6*k),IV,(0,14*i-10,0),.04)) for i in range(3)]
@back
def b_harp(q,b,o): p,d,k=big(q); P=[p+A((-1.1*k,0,0)),p+A((-1.4*k,2.*k,0)),p+A((-.4*k,2.9*k,0)),p+A((.6*k,2.2*k,0)),p+A((1.4*k,2.8*k,0))]; b.path(P,.25,GOLD); b.rod(p+A((-1.1*k,0,0)),p+A((1.4*k,2.8*k,0)),.25,GOLD); [b.rod(p+A(((-1.1+x)*k,1.1*x*k,0)),p+A(((-1.1+x)*k,2.3*k,0)),.06,WHITE,n=4) for x in(.4,.8,1.2)]
@back
def b_gift(q,b,o): p,d,k=big(q); c=p+d*.9*k; b.box(c,(2.1*k,1.9*k,2.1*k),o.a); b.box(c,(.45*k,2.*k,2.2*k),WHITE); b.box(c,(2.2*k,2.*k,.45*k),WHITE); [b.ball(c+A((x*.45*k,1.15*k,0)),.48*k,WHITE,(1,.7,.5),12) for x in(1,-1)]
@back
def b_dish(q,b,o): p,d,k=big(q); b.rod(p,p+d*1.*k,.25,IRON); n=nz((.3,.8,.5)); c=p+d*1.2*k; b.rod(c,c+n*.7*k,.35*k,o.a,1.7*k,14); b.rod(c+n*.6*k,c+n*1.7*k,.1,IRON); b.ball(c+n*1.75*k,.3*k,o.e,n=12,neon=True)
# ---------- one line of foes300.py -> layers and joints
def make(body,pal,hat_='',back_=''):
    global V; V=zlib.crc32((body+pal+hat_).encode())%99991; q=Foe(Pal(pal)); eval(body.replace('(','(q,',1),dict(globals(),q=q))
    if hat_ and q.hat: p,r=q.hat; m=q.l['Head'] if 'Head' in q.l else q('Body'); HATS[hat_](m,A(p,float),r,q.o)
    if back_ and (q.big if back_ in('shell','barrel','chest','tank','rocket','speaker','cake','umbrella','house','nest','anvil','cannon','cape','key','books','harp','gift','dish') else q.spine): BACK[back_](q,q('Body'),q.o)
    return q
