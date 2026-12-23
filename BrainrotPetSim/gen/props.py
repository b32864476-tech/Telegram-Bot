"""Map props: chunky low-poly, square studs, neon, black outline. Z up, front looks at -Y, unit = 1 stud. PROPS[name]() -> M"""
import math,random,numpy as np
from scipy.spatial import ConvexHull
S=lambda a:math.sin(math.radians(a)); C=lambda a:math.cos(math.radians(a))
def hexc(h): h=h.lstrip('#'); return np.array([(int(h[i:i+2],16)/255)**2.2 for i in (0,2,4)])
def rot(rx=0,ry=0,rz=0):
    a,b,c=[math.radians(q) for q in (rx,ry,rz)]; X=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); Y=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]); Z=np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]]); return Z@Y@X
INK=.2   # map outline is much thinner than the pets' one
class M:
    """triangle soup in three layers: Body, Neon, Outline"""
    def __init__(s,ink=.28): s.L={'Body':[],'Neon':[],'Outline':[]}; s.ink=ink*INK; s.solid=[]; s.prims=[]; s.tag=None
    def tri(s,k,T,c): s.L[k].append((np.asarray(T,float).reshape(-1,3,3),np.broadcast_to(c,(np.asarray(T).reshape(-1,3,3).shape[0],3)).copy()))
    def hull(s,pts,col,top=None,neon=False,ink=None,var=.05):
        """convex piece with crisp facets and its own outline shell"""
        s.prims.append((s.tag,np.asarray(pts,float),col)); s.tag=None
        P=np.asarray(pts,float); h=ConvexHull(P,qhull_options='QJ Pp' if len(P)>8 and var else 'Qt Pp'); T=P[h.simplices].copy(); N=h.equations[:,:3]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); fl=(n*N).sum(1)<0; T[fl]=T[fl][:,::-1]
        key=np.round(N,2); rnd=random.Random(len(P)*7+int(abs(P.sum())*13)%9973); mp={}; c=np.array([hexc(top) if top and q[2]>.6 else hexc(col) for q in N])
        if not neon: c=c*np.array([mp.setdefault(tuple(q),1+rnd.uniform(-var,var)) for q in key])[:,None]
        s.tri('Neon' if neon else 'Body',T,c); s.solid.append((P.min(0),P.max(0)))
        t=s.ink if ink is None else ink*INK
        if t:
            V={}
            for i in h.vertices:
                U=np.unique(np.round(N[(np.abs(N@P[i]+h.equations[:,3])<1e-4)],3),axis=0); d=np.linalg.lstsq(U,np.ones(len(U)),rcond=None)[0]; l=np.linalg.norm(d); V[i]=P[i]+d*t*min(1,2/max(l,1e-6))
            Q=np.array([[V.get(i,P[i]) for i in q] for q in h.simplices]); Q[fl]=Q[fl][:,::-1]; s.tri('Outline',Q[:,::-1],np.zeros(3))
        return s
    def box(s,c,sz,col,r=(0,0,0),bev=.0,**k):
        x,y,z=[q/2 for q in sz]; b=min(bev,min(sz)*.3); P=[(a*(x-i*b),e*(y-j*b),f*(z-l*b)) for a in(1,-1) for e in(1,-1) for f in(1,-1) for i,j,l in (((0,1,1),(1,0,1),(1,1,0)) if b else ((0,0,0),))]
        s.tag=('box',np.array(c,float),np.array(sz,float),rot(*r)); return s.hull(np.array(P)@rot(*r).T+c,col,**k)
    def cone(s,c,r0,r1,h,col,n=7,r=(0,0,0),jit=0,**k):
        q=random.Random(n*31+int(h*10)); P=[(rr*(1+q.uniform(-jit,jit))*C(360*i/n+15*z),rr*(1+q.uniform(-jit,jit))*S(360*i/n+15*z),z*h) for z,rr in((0,r0),(1,r1)) for i in range(n if rr>.02 else 1)]
        s.tag=('cone',np.array(c,float),np.array(c,float)+rot(*r)@np.array((0,0,h)),r0,r1); return s.hull(np.array(P)@rot(*r).T+c,col,**k)
    def ball(s,c,r,col,sq=(1,1,1),seed=1,n=22,jit=.0,**k):
        g=math.pi*(3-5**.5); q=random.Random(seed); P=[]
        for i in range(n): z=1-2*(i+.5)/n; w=math.sqrt(1-z*z); f=1+q.uniform(-jit,jit); P.append((w*math.cos(g*i)*f*sq[0]*r,w*math.sin(g*i)*f*sq[1]*r,z*f*sq[2]*r))
        s.tag=('ball',np.array(c,float),r,sq); return s.hull(np.array(P)+c,col,**k)
    def rod(s,a,b,r,col,r1=None,n=6,**k):
        a,b=np.array(a,float),np.array(b,float); d=b-a; d/=np.linalg.norm(d); u=np.cross(d,(0,0,1) if abs(d[2])<.9 else (1,0,0)); u/=np.linalg.norm(u); v=np.cross(d,u); r1=r if r1 is None else r1
        s.tag=('cone',a,b,r,r1); return s.hull([p+(u*C(360*i/n)+v*S(360*i/n))*q for p,q in((a,r),(b,max(r1,.02))) for i in range(n)],col,**k)
    def tube(s,P,r,col,n=6,close=False,**k):
        P=list(P)+([P[0]] if close else []); [s.rod(a,b,r,col,n=n,**k) for a,b in zip(P,P[1:])]; return s
    def ring(s,c,R,r,col,n=12,ax='z',**k): return s.tube([np.array(c)+((C(a)*R,S(a)*R,0) if ax=='z' else (C(a)*R,0,S(a)*R)) for a in np.arange(n)*360/n],r,col,close=True,**k)
    def spike(s,p,d,l,r,col,n=4,**k): p=np.array(p,float); d=np.array(d,float); d/=np.linalg.norm(d); return s.rod(p,p+d*l,r,col,.02,n,**k)
    def gem(s,p,d,l,r,col,n=5,**k):
        """crystal: a calm matt body, only thin glints along the edges shine; stars (n=4) glow as a whole"""
        p=np.array(p,float); d=np.array(d,float); d/=np.linalg.norm(d); u=np.cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0)); u/=np.linalg.norm(u); v=np.cross(d,u)
        R=lambda f,q:[p+d*l*f+(u*C(360*i/n)+v*S(360*i/n))*r*q for i in range(n)]; tip=p+d*l; lo,hi=R(0,.7),R(.6,1)
        if n==4: return s.hull([tip]+lo+hi,col,neon=True,**k)
        c=hexc(col); g=c@np.array((.3,.59,.11)); c=(c*.72+g*.28)*.86; H=lambda q:'#%02x%02x%02x'%tuple(int(255*min(max(x,0),1)) for x in q); s.hull([tip]+lo+hi,H(c),neon=False,var=.13,**k)
        w=H(hexc(col)*.45+.55)
        for i in range(0,n,2):
            j=(i+1)%n; o=((u*C(360*(i+.5)/n)+v*S(360*(i+.5)/n)))*.05
            f=lambda a,b,y,x:(a[i]*(1-x)+a[j]*x)*(1-y)+(b[i]*(1-x)+b[j]*x)*y+o
            s.quad([f(lo,hi,.18,.12),f(lo,hi,.18,.2),f(lo,hi,.94,.26),f(lo,hi,.94,.12)],w,o)                                # long glint on the side
            T=[tip]*n; s.quad([f(hi,T,.06,.12),f(hi,T,.06,.27),f(hi,T,.8,.3),f(hi,T,.8,.12)],w,o+d*.05)                       # and on the point
        return s
    def quad(s,q,col,up):
        for t in ((q[0],q[1],q[2]),(q[0],q[2],q[3])):
            t=np.array(t,float); t=t if np.cross(t[1]-t[0],t[2]-t[0])@np.array(up)>0 else t[::-1]; s.tri('Neon',t,hexc(col))
    def sheet(s,quads,col,neon=False,up=(0,-1,0)):
        """flat decals (signs, screens): corner lists, both triangles face `up`"""
        for q in quads:
            for t in ([q[0],q[1],q[2]],[q[0],q[2],q[3]]):
                t=np.array(t,float); t=t if np.cross(t[1]-t[0],t[2]-t[0])@np.array(up)>0 else t[::-1]; s.tri('Neon' if neon else 'Body',t,hexc(col))
        return s
W_='#6b3a1a'; W2='#8a5226'; ST='#59606f'; ST2='#747d90'; GO='#d9981c'; IR='#2b303c'
# ---------- nature
def pine(c1='#0f5a26',c2='#17803a'):
    m=M(.35); m.cone((0,0,0),1.7,1.2,6,W_); [m.cone((0,0,4+i*4.2),6.6-i*1.5,1.6-i*.5 if i<2 else 0,6.2,c1 if i%2 else c2,7,(0,0,i*25),.08) for i in range(3)]; return m
def oak(c='#1f8a34',c2='#156b2a'):
    m=M(.35); m.cone((0,0,0),2.1,1.3,8,W_); m.rod((0,0,6),(4,1,10),.8,W_); m.ball((0,0,13),6.3,c,(1,1,.85),3,jit=.06); m.ball((5,1,11),4,c2,(1,1,.85),5,jit=.06); m.ball((-4.4,-1.6,11),4.2,c2,(1,1,.85),7,jit=.06); return m
def cube_tree(c='#23963d'):
    m=M(.35); m.box((0,0,4),(2.4,2.4,8),W_,bev=.3); m.box((0,0,12),(10,10,8),c,bev=1.2); m.box((0,0,18.4),(6.5,6.5,5),c,(0,0,20),bev=1); return m
def palm():
    m=M(.3); P=[(0,0,0),(.8,0,5),(2.2,0,10),(4.2,0,15)]; [m.rod(P[i],P[i+1],1.35-.2*i,W2 if i%2 else W_,1.2-.2*i,7) for i in range(3)]
    for a in range(0,360,52): t=np.array(P[3],float); d=np.array((C(a),S(a),0)); w=np.array((-S(a),C(a),0)); k=t+d*5+(0,0,1.7); m.hull([t+w*.4,t-w*.4,t+(0,0,.7),k+w*1.7,k-w*1.7,k+(0,0,.7)],'#1a8f3c'); m.hull([k+w*1.7,k-w*1.7,k+(0,0,.7),k+d*4.6-(0,0,3.6)],'#147a30')
    [m.ball((4.2+C(a),S(a),14.2),.85,W_,n=14) for a in (0,120,240)]; return m
def rock(c=ST,s=3): return M(.3).ball((0,0,2),4,c,(1.2,1,.8),s,16,.14).ball((4,-1.5,1),2.2,c,(1,1,.8),s+1,14,.14)
def mountain(c='#4b5a55',c2='#3a4743',cap='#e8eef7',seed=1):
    """low border mountain: sharp facets, snow cap follows the facets"""
    q=random.Random(seed); m=M(.7)
    for x,y,h,r in ((0,0,46,30),(-27,4,30,22),(26,-3,34,23)):
        h*=q.uniform(.88,1.1); n=8; R=lambda f:[r*f*q.uniform(.86,1.1) for _ in range(n)]; a0=q.uniform(0,45); A=[a0+360*i/n for i in range(n)]
        ls=[(z,R(f)) for z,f in((-6,1.12),(h*.38,.7),(h*.7,.34))]; rg=[[np.array((x+C(a+k*14)*v,y+S(a+k*14)*v,z*q.uniform(.96,1.04))) for a,v in zip(A,rr)] for k,(z,rr) in enumerate(ls)]; tip=np.array((x+q.uniform(-2,2),y,h)); T=[];K=[]
        for k in range(2):
            for i in range(n): j=(i+1)%n; a,b,c_,d=rg[k][i],rg[k][j],rg[k+1][i],rg[k+1][j]; T+=[[a,b,c_],[b,d,c_]]; K+=[c2 if k==0 else c,c]
        for i in range(n): T.append([rg[2][i],rg[2][(i+1)%n],tip]); K.append(cap)
        T=np.array(T); f=np.array([q.uniform(.84,1.12) for _ in K]); m.tri('Body',T,np.array([hexc(k) for k in K])*f[:,None]); V=np.concatenate(rg+[[tip]]); ce=np.array((x,y,h*.25)); O=T+(T-ce)/np.linalg.norm(T-ce,axis=2,keepdims=True)*m.ink*1.6; m.tri('Outline',O[:,::-1],np.zeros(3)); m.solid.append((V.min(0),V.max(0)))
    return m
def crystal(c='#4fe3ff'): m=M(.25); [m.gem((x,y,-.5),(x*.12,y*.12,1),l,r,c) for x,y,l,r in((0,0,10,1.9),(2.6,.6,6.5,1.4),(-2.3,.8,7.2,1.4),(.6,-2.4,4.8,1.1))]; return m.ball((0,0,0),3.4,IR,(1.2,1,.4),2,14,.1)
def mushroom(c='#c02bff'): return M(.3).cone((0,0,0),1.5,1.1,7,'#d8cdf0',7).cone((0,0,6.4),5.4,3.8,2,c,8,ink=.35).cone((0,0,8.4),3.8,1,2.6,c,8).ball((2.4,-2.6,8.4),.8,'#7dffb0',n=12,neon=True,ink=.15).ball((-2.6,-2,8.6),.65,'#7dffb0',n=12,neon=True,ink=.15).ball((0,-.6,10.6),.8,'#7dffb0',n=12,neon=True,ink=.15)
def bush(c='#1d7f33'): return M(.28).ball((0,0,1.5),2.6,c,(1.2,1,.9),1,16,.08).ball((2.6,.4,1.2),1.9,c,(1,1,.9),2,14,.08)
def flower(c='#ff4f8a'): m=M(.14); m.rod((0,0,0),(0,0,2.6),.18,'#1d7f33'); [m.ball((C(a)*.75,S(a)*.75,2.8),.55,c,(1,1,.5),n=10) for a in range(0,360,72)]; return m.ball((0,0,3),.5,'#ffd23a',n=10,neon=True,ink=.1)
def lily(): return M(.15).cone((0,0,0),2.6,2.4,.4,'#1a8f3c',9).ball((.6,.3,.8),.8,'#ff7ac0',n=12)
def cloud(): return M(0).ball((0,0,0),13,'#f4f8ff',(1.5,1,.5),3,20,.05).ball((14,2,-1),9,'#e6eefc',(1.3,1,.5),4,18,.05).ball((-14,0,-1.5),9,'#e6eefc',(1.3,1,.5),5,18,.05)
def sun(): m=M(0); m.ball((0,0,0),34,'#ffc21a',n=42,neon=True); [m.hull([(C(a)*42+w*S(a),y,S(a)*42-w*C(a)) for w in(-6,6) for y in(-3,3)]+[(C(a)*l,0,S(a)*l)],'#ff9a14',neon=True) for a,l in ((i*30,66 if i%2 else 58) for i in range(12))]; return m
# ---------- plaza and travel
def bridge(c=ST,c2=ST2,g=GO):
    """arched bridge along X, 44 long, 16 wide"""
    m=M(.35); X=np.linspace(-22,22,9); Z=[4.6*math.cos(x/22*math.pi/2) for x in X]
    for i in range(8): m.hull([(x,y,z+d) for x,z in((X[i],Z[i]),(X[i+1],Z[i+1])) for y in(-8,8) for d in(-1.6,.3)],c2 if i%2 else c,ink=.25)
    for y in(-7.6,7.6):
        [m.box((x,y,z+1.6),(1.5,1.5,4.4),g if i%2==0 else c,bev=.2) for i,(x,z) in enumerate(zip(X[::2],Z[::2]))]; m.tube([(x,y,z+3.3) for x,z in zip(X,Z)],.45,g)
    return m
def ropebridge():
    m=M(.25); X=np.linspace(-22,22,15); Z=[-2.2*math.cos(x/22*math.pi/2)+.4 for x in X]
    for i,(x,z) in enumerate(zip(X,Z)): m.box((x,0,z),(2.5,9,.7),W2 if i%2 else W_,(0,0,(i%3-1)*3))
    for y in(-4.6,4.6): m.tube([(x,y,z+3.4) for x,z in zip(X,Z)],.24,'#c9a56a'); [m.box((x,y,2.4),(1.5,1.5,7),W_,bev=.2) for x in(-23,23)]; [m.rod((x,y,z),(x,y,z+3.4),.14,'#c9a56a',ink=.1) for x,z in list(zip(X,Z))[1:-1:2]]
    return m
def stairs(c=ST,c2=ST2):
    """10 high, 20 run towards -Y, 22 wide"""
    m=M(.3); [m.box((0,-1-2*i,(10-i)/2-.0),(22,2.06,10-i),c2 if i%2 else c,ink=.22) for i in range(10)]
    for x in(-12,12): m.hull([(x+a,y,z) for a in(-1.1,1.1) for y,z in((.2,0),(.2,12),(-20.4,0),(-20.4,2.4))],IR); m.box((x,-21,2.2),(3,3,4.4),GO,bev=.3); m.gem((x,-21,4.6),(0,0,1),2.6,.8,'#4fe3ff')
    return m
def lamp(c='#ffd23a'): return M(.22).cone((0,0,0),1.5,1,1.2,IR,8).rod((0,0,1),(0,0,10),.45,IR).box((0,0,10.4),(2.6,2.6,.6),GO).box((0,0,12),(1.8,1.8,2.6),c,neon=True,bev=.2).cone((0,0,13.3),1.9,.1,1.8,GO,4,(0,0,45))
def fountain():
    m=M(.4); m.cone((0,0,0),17,17,2.6,ST,12).cone((0,0,2.6),17.8,17.8,1,ST2,12); m.cone((0,0,3.61),15.6,15.6,.35,'#1fa8e8',12,ink=0); m.cone((0,0,2),4,3,7,ST,8).cone((0,0,9),7.6,8.4,1.4,ST2,10).cone((0,0,10.41),7.2,7.2,.3,'#1fa8e8',10,ink=0)
    for y,s_ in((-1,1),(1,-1)): pass
    for x in(-1,1):   # giant pink brain, two lobes with folds
        m.ball((x*2.5,0,16),4.4,'#ff6fae',(.78,1.15,.9),4 if x>0 else 9,24,.05)
        for k,(y,z,r) in enumerate(((-4.2,16.6,1.5),(-3,18.8,1.5),(0,20,1.6),(3,18.8,1.5),(4.4,16,1.5),(-3.6,14,1.4),(3.4,13.6,1.4))): m.ball((x*2.9,y,z),r,'#e0508f' if k%2 else '#ff86bd',(1.3,1,.9),k+2,14,.05)
    m.box((-2.2,-5.5,16.8),(2.6,.5,.9),'#ffe12e',(0,-16,0),neon=True,ink=.25).box((2.2,-5.5,16.8),(2.6,.5,.9),'#ffe12e',(0,16,0),neon=True,ink=.25); [m.gem((C(a)*16.8,S(a)*16.8,3.5),(0,0,1),3.4,1,'#4fe3ff') for a in range(0,360,45)]; return m
def sign(m,c,w,h,b='#1b2030',g=GO,n='#ffe12e',bulbs=True):
    """framed board facing -Y; the words are drawn by SIGNS"""
    x,y,z=c; m.box(c,(w,1.2,h),b,bev=.3); [m.box((x,y-.2,z+k*(h/2+.1)),(w+1.4,1.7,.8),g,bev=.25) for k in(-1,1)]; [m.box((x+k*(w/2+.1),y-.2,z),(.8,1.7,h+1.4),g,bev=.25) for k in(-1,1)]
    if bulbs:
        n_=max(3,int(w/2.2)); [m.ball((x-w/2+w*q/n_,y-1.2,z+k*(h/2+.1)),.32,n,n=10,neon=True,ink=.3) for q in range(n_+1) for k in(-1,1)]
    return m
def shingles(m,x0,x1,y0,z0,y1,z1,c,c2,rows=5,cols=7):
    """roof slope of overlapping tiles, eave (y0,z0) to ridge (y1,z1)"""
    d=np.array((y1-y0,z1-z0)); L=np.linalg.norm(d); d/=L; n0=len(m.prims); nn=np.array((-d[1],d[0])); nn=nn if nn[1]>0 else -nn
    for r in range(rows):
        a=np.array((y0,z0))+d*L*r/rows; b=a+d*L/rows*1.12; o=.5*(r%2)
        for q in range(cols+(r%2)):
            u,w=max(x0,x0+(x1-x0)*(q-o)/cols),min(x1,x0+(x1-x0)*(q+1-o)/cols)
            if w-u<.4: continue
            m.hull([(x,*(t+nn*k)) for x in(u+.06,w-.06) for t,k in((a,.75),(a,.05),(b,.35),(b,0))],c if (q+r)%2 else c2,ink=.5)
    del m.prims[n0:]; m.prims.append((None,np.array([(x,*(np.array(t)+nn*k)) for x in(x0,x1) for t in((y0,z0),(y1,z1)) for k in(0,.6)]),c))   # one slab is enough to stand on
def shop(c='#c22431',c2='#f1e9d8',kind='shop',wall='#8a5226',roof='#3a2a78',roof2='#4b389a',n='#ffe12e'):
    """detailed market house 34x26"""
    m=M(.4); m.box((0,0,.7),(36,28,1.4),'#454c5b',bev=.4); [m.box((x,y,1.7),(6.6,5.4,.7),(ST,ST2,'#666e80')[int(x*3+y)%3],bev=.2,ink=.4) for x in np.linspace(-14,14,5) for y in np.linspace(-11.2,11.2,5)]
    m.box((0,4,9),(27,14,14),wall,bev=.3); [m.box((0,-3.05,3.2+2.3*i),(26.6,.3,2),W2 if i%2 else wall,bev=.1,ink=.3) for i in range(6)]; [m.box((x*13.6,y,9),(1.5,1.5,15),W_,bev=.25) for x in(-1,1) for y in(-3,11)]; [m.box((x*13.6,4,z),(.7,13,.9),W_,ink=.4) for x in(-1,1) for z in(4,9,14)]
    for x in(-1,1):   # side windows
        m.box((x*13.7,4,10),(.8,5.4,5),GO,bev=.2).box((x*14,4,10),(.6,4.2,3.8),'#ffd98a',neon=True,ink=.2).box((x*14.3,4,10),(.3,.4,3.8),W_,ink=0).box((x*14.3,4,10),(.3,4.2,.4),W_,ink=0).box((x*14.4,4,6.9),(1.6,5.6,1.2),W2,bev=.2); [m.ball((x*14.7,4+q,7.9),.55,k,n=10,ink=.4) for q,k in((-1.8,'#ff4f8a'),(-.6,'#ffd23a'),(.6,'#ff4f8a'),(1.8,'#3f8cff'))]
    shingles(m,-16,16,-7,15.6,4,24,roof,roof2); shingles(m,16,-16,15,15.6,4,24,roof,roof2) if 0 else shingles(m,-16,16,15,15.6,4,24,roof2,roof); m.box((0,4,24.4),(33,1.6,1.4),GO,bev=.3); [m.hull([(x*13,y,z) for y,z in((-3,15.6),(11,15.6),(4,22.6))]+[(x*13.5,y,z) for y,z in((-3,15.6),(11,15.6),(4,22.6))],wall) for x in(-1,1)]; [m.gem((x*16,4,25),(0,0,1),2.6,.8,n) for x in(-1,1)]
    m.box((9,8,24),(3.4,3.4,7),'#7a3b32',bev=.2).box((9,8,27.8),(4.2,4.2,1),ST2,bev=.2)
    [m.box((x*15,-10.6,7.4),(1.3,1.3,12),W_,bev=.25).box((x*15,-10.6,2.4),(2.2,2.2,1.6),ST2,bev=.2) for x in(-1,1)]
    for i in range(9):   # striped awning with scallops
        x=-14.2+3.55*i; k=c if i%2==0 else c2; m.hull([(x+a,y,z) for a in(-1.76,1.76) for y,z in((-12,12.4),(-12,13),(-3.4,15.4),(-3.4,16))],k,ink=.4); m.hull([(x+a,y,z) for y in(-12.3,-11.9) for a,z in((-1.7,13),(1.7,13),(-1.7,11.9),(1.7,11.9),(0,10.6))],k,ink=.4)
    m.box((0,-7.6,2.3),(23,3.6,3.6),W2,bev=.3); [m.box((x,-9.5,2.4),(3.4,.4,2.6),W_ if i%2 else wall,bev=.1,ink=.4) for i,x in enumerate(np.linspace(-9.2,9.2,6))]; m.box((0,-7.8,4.4),(24.4,4.8,.7),GO,bev=.2); m.box((0,-2.7,8.4),(23,.4,6.4),'#2a1a12',ink=0); [m.box((0,-3.4,z),(21,1.6,.4),W2,ink=.4) for z in(7.2,9.6)]; [m.box((x,-3.5,z+.9),(1.2,1.1,1.4),k,bev=.2,ink=.4) for z in(7.2,9.6) for x,k in zip(np.linspace(-9,9,9),('#e23b3b','#ffd23a','#2fae4e','#4fe3ff','#c02bff','#ff8a2a','#f1e9d8','#ff4f8a','#2f7bd6'))]
    [m.rod((x,-11.4,12),(x,-11.4,10.2),.12,IR,ink=.3).box((x,-11.4,9.4),(1.2,1.2,1.6),n,neon=True,bev=.15,ink=.4).cone((x,-11.4,10.1),1.1,.2,.8,GO,4,(0,0,45),ink=.4) for x in(-10.6,10.6)]
    # goods around the stall
    m.cone((-17,-9,2),1.7,1.9,1.6,W2,9).cone((-17,-9,3.6),1.9,1.6,1.6,W2,9).ring((-17,-9,2.8),1.92,.16,ST2,10).ring((-17,-9,4.3),1.86,.16,ST2,10); m.box((16.8,-9,3),(3.2,3.2,3),W2,bev=.2).box((16.8,-9,4.6),(3.6,3.6,.5),W_,ink=.4); [m.ball((16.2+.9*(q%2),-9.6+1.1*(q//2),5.1),.75,('#ff4f8a','#39ff88','#ffd23a','#4fe3ff')[q],n=12,ink=.4) for q in range(4)]
    sign(m,(0,-5.6,21.2),24,6,n=n); [m.rod((x,-4.8,17),(x,-4.8,19),.5,IR) for x in(-9,9)]
    if kind=='shop':
        [m.cone((x,-7.8,4.8),.8,.55,1.6,k,8,ink=.4,neon=True).cone((x,-7.8,6.4),.35,.35,.7,'#efe6d6',6,ink=.4) for x,k in((-9,'#ff4fc4'),(-7,'#39ff88'),(-5,'#4fe3ff'))]; [m.cone((3.4,-7.8,4.8+.4*q),1.2,1.2,.38,'#ffc21a',9,ink=.4) for q in range(4)]; m.gem((7,-7.8,4.8),(0,0,1),2.6,.9,'#4fe3ff').box((0,-7.8,5.8),(2.4,2.2,2),'#c22431',bev=.2,ink=.4).box((0,-7.8,5.8),(.6,2.4,2.1),GO,ink=.3)
    elif kind=='fuse':
        for x in(-8,8): m.cone((x,-7.8,4.8),1.8,1.8,.6,GO,10).cone((x,-7.8,5.4),1.4,1.4,3,'#7dffb0' if x<0 else '#ff4fc4',10,neon=True,ink=.3).cone((x,-7.8,8.4),1.8,1.2,.7,GO,10)
        m.ball((0,-7.8,6.4),1.7,'#b861ff',n=20,neon=True,ink=.4).ring((0,-7.8,6.4),2.4,.22,GO,14); [m.tube([(x*8,-6.4,6.2),(x*5,-5.4,7.6),(x*2,-6.6,6.6)],.3,ST2) for x in(-1,1)]; m.cone((-10,5,15),1.3,1.3,12.4,ST2,7).cone((-10,5,27),1.9,1.9,.8,GO,7).cone((-10,5,27.5),1.1,1.1,.5,'#7dffb0',7,neon=True,ink=.2)
    else:
        m.box((-6,-7.8,5.6),(3.2,1.8,1.6),ST2,bev=.2).rod((-3,-7.8,5.2),(-1.2,-7.8,8.6),.25,W_).box((-1.1,-7.8,8.8),(2.4,1.2,1.2),ST2,bev=.2); [m.box((3+1.9*q,-7.8,5.2+.6*q),(1.5,1.5,1.2+1.2*q),'#39ff88',neon=True,ink=.4,bev=.15) for q in range(4)]
    return m
def altar():
    m=M(.4); [m.cone((0,0,1.4*i),15-3*i,14.2-3*i,1.4,IR if i%2 else ST,8) for i in range(3)]; [m.box((C(a)*10.5,S(a)*10.5,8),(2.4,2.4,13),'#3a2a6a',(0,0,a),bev=.3).gem((C(a)*10.5,S(a)*10.5,14.6),(0,0,1),4,1.1,'#ff4fc4') for a in(45,135,225,315)]; m.gem((0,0,6.5),(0,0,1),10,2.8,'#b861ff',6).ring((0,0,10.5),5.2,.45,GO,10).ring((0,0,10.5),7,.3,GO,12,'x'); m.box((-9,-13,5.5),(1,1,8),W_,bev=.2).box((9,-13,5.5),(1,1,8),W_,bev=.2); return sign(m,(0,-13,10.4),19,4.4,n='#ff4fc4')
def portal(c='#4fe3ff'):
    m=M(.35); m.box((0,0,1),(18,8,2),ST,bev=.4); n=14; P=[(C(a)*7.4,0,10+S(a)*7.4) for a in np.arange(n)*360/n]; [m.rod(P[i],P[(i+1)%n],1.3,IR if i%2 else ST2,n=6) for i in range(n)]; m.hull([(C(a)*6.6,y,10+S(a)*6.6) for a in np.arange(12)*30 for y in(-.3,.3)],c,neon=True,ink=0); [m.gem((C(a)*8.4,0,10+S(a)*8.4),(C(a),0,S(a)),2.8,.8,c) for a in(20,160)]; return sign(m,(0,-1,20.6),15,3.6,n=c)
def board():
    m=M(.35); m.box((0,1,.8),(26,6,1.6),ST,bev=.4); [m.box((x,0,9),(2,2,16),W_,bev=.25).box((x,0,2.4),(3,3,2),ST2,bev=.3).gem((x,0,17.4),(0,0,1),3,.9,'#ffd23a') for x in(-11.6,11.6)]; m.box((0,0,10),(21.4,1.4,14.4),'#141824',bev=.3)
    [m.box((0,-.75,14.6-2.05*i),(20,.4,1.75),('#b8860b','#7d8798','#8a5226','#2b3346','#232a3b','#2b3346')[i],bev=.1,ink=.3) for i in range(6)]; m.cone((0,-.4,22.4),1,2.2,2.2,GO,8).cone((0,-.4,21),1.2,.6,1.4,GO,8); return sign(m,(0,-.6,19),22,3.6)
def wheel():
    m=M(.35); m.box((0,1.5,1),(14,8,2),ST,bev=.4); [m.rod((x,2.4,1),(0,2.4,12),.8,W_) for x in(-5,5)]; K=('#d63b2f','#2f7bd6','#ffb414','#2fae4e','#c02bff','#e9e2d2','#ff6a14','#1bb8a8')
    [m.hull([(0,y,12)]+[(C(a+d)*8,y,12+S(a+d)*8) for d in(0,22.5,45)]+[(0,y+1.4,12)]+[(C(a+d)*8,y+1.4,12+S(a+d)*8) for d in(0,22.5,45)],K[i],ink=.2) if 0 else m.hull([p for y in(0,1.4) for p in [(0,y,12)]+[(C(i*45+d)*8,y,12+S(i*45+d)*8) for d in(0,22.5,45)]],K[i],ink=.2) for i,(a,y) in enumerate(((0,0),)*8)]
    m.ring((0,.7,12),8.4,.7,GO,16,'x').ball((0,-.4,12),1.5,GO,n=14); m.hull([(-1.2,-.6,22.4),(1.2,-.6,22.4),(0,-.6,19.2),(-1.2,.6,22.4),(1.2,.6,22.4),(0,.6,19.2)],'#ff2a2a',neon=True); [m.ball((C(q)*8.4,-.2,12+S(q)*8.4),.42,'#ffe12e',n=10,neon=True,ink=.3) for q in range(0,360,30)]; [m.box((x*8.4,1.6,12),(1.2,1.2,24),W_,bev=.2) for x in(-1.35,1.35)]; return sign(m,(0,1,26),22,4.4)
def chest(c='#8a2f12',g=GO,dk='#3c1408'):
    """body with a heap of gold and a lid on a hinge at the back (0,3,4.8), see game/src/client/Chest.luau"""
    w=Limbs(); m=w.add('Body',M(.3)); t=w.add('Lid',M(.3)); q=random.Random(5)
    m.box((0,0,2.4),(9,6,4.8),c,bev=.3); [m.box((x,0,2.4),(1,6.5,5),g,bev=.15) for x in(-3.4,3.4)]; m.box((0,0,.45),(9.4,6.4,.9),g,bev=.15).box((0,0,4.78),(8,5,.12),dk,ink=0)
    m.ball((0,0,4.5),2.3,'#ffc21a',(1.5,.88,.62),n=24); [m.cone((q.uniform(-2.7,2.7),q.uniform(-1.5,1.5),5.05+q.uniform(0,.45)),.72,.72,.24,('#ffd84a','#ffb81a')[i%2],9,(q.uniform(-50,50),q.uniform(-50,50),0)) for i in range(13)]
    m.gem((-1.7,-.8,5.3),(-.3,-.2,1),1.5,.5,'#ff4fb0').gem((1.5,.3,5.4),(.3,.1,1),1.5,.5,'#3fd0ff')
    t.hull([(x,C(a)*3.1,4.86+S(a)*2.8) for x in(-4.6,4.6) for a in range(0,181,30)],c); [t.hull([(x+d,C(a)*3.4,4.9+S(a)*3.05) for d in(-.5,.5) for a in range(0,181,30)],g) for x in(-3.4,3.4)]
    t.box((0,-3.15,5.15),(9.3,.34,.6),g,bev=.1).box((0,-3.45,4.7),(2,.7,2.2),g,bev=.2).box((0,-3.84,4.65),(.42,.12,.9),dk,ink=0); return w
def pedestal(st=GO,n='#c7ff2e',b=IR):
    """round stepped stage with claws; the egg spins above it at z=9.4"""
    m=M(.35); m.cone((0,0,0),11,10,1.6,b,8).cone((0,0,1.6),8.6,8,1.4,ST,8).cone((0,0,3),5,3.6,3.6,b,8).cone((0,0,6.6),4,6,1.6,st,8).cone((0,0,8.21),3.2,3.2,.25,n,8,neon=True,ink=0)
    for a in range(0,360,90): m.rod((C(a+45)*7.6,S(a+45)*7.6,2.4),(C(a+45)*8.6,S(a+45)*8.6,9),.9,b,.7).spike((C(a+45)*8.6,S(a+45)*8.6,8.8),(-C(a+45)*.5,-S(a+45)*.5,1),5,.8,st)
    [m.box((C(a)*9.6,S(a)*9.6,1.7),(1.2,2.6,1.2),n,(0,0,a),neon=True,ink=.15) for a in range(0,360,90)]; m.box((0,-11.6,3.2),(11,1.2,4.6),b,(-18,0,0),bev=.3).box((0,-12.25,3.3),(9.4,.3,3.2),'#141824',(-18,0,0),ink=0); return m
def stand(st=GO,n='#c7ff2e',b=IR): return M(.3).cone((0,0,0),6.6,6,1.3,b,8).cone((0,0,1.3),5.4,5,1.1,st,8).cone((0,0,2.4),5.6,5.6,.8,b,8).cone((0,0,3.21),4.7,4.7,.1,'#3b4356',8,ink=0).ring((0,0,3.25),4.9,.16,n,16,neon=True,ink=0)
def egg(c='#1f8a34',c2='#ffd23a',n='#c7ff2e',st=GO):
    m=M(.35); m.hull([(C(a)*r,S(a)*r,z) for z,r in((0,2.2),(2,4),(4.6,4.8),(7.6,4.3),(10.4,2.9),(12.4,1.2)) for a in np.arange(9)*40+z*7],c,var=.08)
    for z,r in((4.4,4.95),(8.6,3.95)): P=[(C(a)*r,S(a)*r,z+(.8 if i%2 else -.8)) for i,a in enumerate(np.arange(16)*22.5)]; m.tube(P,.24,n,n=4,close=True,neon=True,ink=.16) if z<6 else m.tube(P,.42,c2,n=4,close=True,ink=.18)
    [m.spike((C(a)*3.2,S(a)*3.2,1.4),(C(a),S(a),-.2),2.6,.7,st) for a in range(0,360,60)]; [m.spike((C(a)*1.4,S(a)*1.4,11.4),(C(a)*.6,S(a)*.6,1),2.4,.55,st) for a in range(0,360,90)]; return m
# ---------- interactive
SIGNS={}
def pen(c=W2,g=GO,s='#c7ff2e'):
    """pet pen 46x36: fence, gate to -Y, hay, trough, nest, sign"""
    m=M(.3)
    def fence(a,b):
        a,b=np.array(a,float),np.array(b,float); n=max(1,round(np.linalg.norm(b-a)/7.5)); [m.box((*(a+(b-a)*i/n),2.6),(1.2,1.2,5.6),W_,bev=.2).cone((*(a+(b-a)*i/n),5.3),.95,.05,1.2,g,4,(0,0,45)) for i in range(n+1)]; [m.rod((*a,z),(*b,z),.42,c,n=4) for z in(2,4)]
    fence((-23,-18),(-7,-18)); fence((7,-18),(23,-18)); fence((23,-18),(23,18)); fence((23,18),(-23,18)); fence((-23,18),(-23,-18))
    [m.box((x,-18,6),(2,2,12),W_,bev=.3) for x in(-7,7)]; m.box((0,-18,12.4),(19,1.8,4),IR,bev=.4).box((0,-19.1,12.4),(15,.4,2),s,neon=True,ink=.15); [m.gem((x,-18,12.6),(0,0,1),3.4,.9,s) for x in(-7,7)]
    m.box((-14,12,1.2),(11,4,2.4),W_,bev=.3).box((-14,12,2.3),(9.6,2.8,.8),'#e0a92e',bev=.2,ink=0); m.ring((15,10,1),4.4,1,'#b8893a',9).ball((15,10,1.8),2,'#efe6d6',(1,1,1.2),n=16); m.hull([(x,y,z) for x in(16,21.4) for y in(-14,-9) for z in(0,4)],'#d8a63a'); m.hull([(x,y,z) for x in(16.6,20.6) for y in(-13.6,-10) for z in(4.02,7)],'#c99524'); return m
def arena(a='#c7ff2e',b='#e2382c',st=ST,st2=ST2,floor='#c98a4a',wood=W_):
    """pet arena 78x61: round ring with ropes, steps, two stands for the crowd, a gate with the name, gongs and torches"""
    m=M(.35); n=16; P=lambda r,z,k:(C(k*360/n+11.25)*r,S(k*360/n+11.25)*r,z)
    m.cone((0,0,0),25,24.4,1.1,st,16).cone((0,0,1.1),23.2,22.8,1.1,st2,16).cone((0,0,2.2),21.4,21.4,.22,floor,16,ink=.2)
    for r in(19.4,8.2):                                                                    # painted rings
        for k in range(24): p=[(C(q)*w,S(q)*w,z) for q in(k*15,k*15+15.02) for w in(r,r-.7) for z in(2.3,2.5)]; m.hull(p,a if r>10 else '#fff4dc',neon=r>10,ink=0,var=0)
    for q in(0,90,180,270):                                                                # a paw in the middle
        pass
    m.hull([(C(q)*2.5*1.15,S(q)*2-1.2,z) for q in range(0,360,30) for z in(2.3,2.52)],'#fff4dc',ink=0,var=0); [m.hull([(x+C(q)*r,y+S(q)*r*1.2,z) for q in range(0,360,36) for z in(2.3,2.52)],'#fff4dc',ink=0,var=0) for x,y,r in((-3.1,1.4,.95),(-1.1,2.9,1.05),(1.1,2.9,1.05),(3.1,1.4,.95))]
    gap=(11,12)                                                                            # the way in, to -Y
    for k in range(n):
        x,y,_=P(22,0,k); m.cone((x,y,1.1),1.25,1,1.2,IR,8,ink=.2).cone((x,y,2.2),.72,.6,6.4,b if k%2 else '#f4efe4',8).cone((x,y,8.5),.95,.95,.5,GO,8,ink=.2).ball((x,y,9.3),.7,a,n=12,neon=True,ink=.2)
        if k in(11,): continue
        q=P(22,0,(k+1)%n); [m.rod((x,y,z),(q[0],q[1],z),.24,'#f4efe4' if z<6 else b,n=6,ink=.14) for z in(4.6,7)]
    [m.box((0,-25.2-1.5*i,.95-.36*i),(11,1.7,1.9-.72*i),st2 if i%2 else st,bev=.12,ink=.25) for i in range(3)] if 0 else [m.box((0,-24.4-1.7*i,(1.65-.55*i)/2),(11,1.9,1.65-.55*i),st2 if i%2 else st,bev=.12,ink=.25) for i in range(3)]
    for s_ in(-1,1):                                                                       # stands for the crowd
        for i in range(3): m.box((s_*(28.6+3.1*i),2,(2.2+2*i)/2),(3.2,30,2.2+2*i),wood if i%2 else W2,bev=.2); [m.box((s_*(28.6+3.1*i),2+y,2.3+2*i),(2.6,8.4,.35),b if (i+j)%2 else '#f4efe4',bev=.1,ink=.2) for j,y in enumerate((-10,0,10))]
        m.box((s_*36.9,2,5.4),(.8,31,10.8),IR,bev=.2); m.box((s_*36.9,2,11),(1.5,32,.9),GO,bev=.2)
        for y in(-13.5,17.5): m.rod((s_*36.9,y,10.8),(s_*36.9,y,16.4),.3,IR); m.hull([(s_*36.9+d,y+(1 if y<0 else -1)*u,z) for d in(-.12,.12) for u,z in((.2,16.2),(5,14.8),(.2,13))],b,ink=.2,var=0)
        g=s_*15.5                                                                          # torches by the steps
        m.box((g,-26.6,1.1),(2.8,2.8,2.2),st,bev=.3).cone((g,-26.6,2.2),.7,.55,5,IR,8).cone((g,-26.6,7),.8,1.7,1.3,GO,8); [m.gem((g+x,-26.6+y,8),(x*.3,y*.3,1),l,.62,'#ff8a2a' if l<3 else '#ffd23a',5) for x,y,l in((0,0,3.6),(.6,.2,2.4),(-.55,.25,2.3),(0,-.6,2.2))]
    for x in(-15,15):                                                                      # gate behind the ring
        m.box((x,27,1),(4.6,4.6,2),st2,bev=.3).box((x,27,10),(2.8,2.8,17),IR,bev=.3).box((x,27,18.9),(4,4,1.4),GO,bev=.25).gem((x,27,19.4),(0,0,1),4,1.2,a)
        m.box((x,25.45,10),(1,.4,12),a,neon=True,ink=.15)
    m.box((0,27,15.8),(27.4,1.8,1.6),IR,bev=.2).box((0,27,8.6),(27.4,1.2,.9),IR,bev=.15)
    m.ring((0,26.6,11.7),2.8,.45,GO,14,'x',ink=.2); m.rod((0,26.3,11.7),(0,26.9,11.7),2.6,'#e0a92e',n=14,ink=.2).rod((0,26.05,11.7),(0,26.4,11.7),.8,'#fff0b0',n=10,ink=.12); [m.rod((x,26.6,14),(x,26.6,15.4),.14,'#f4efe4',ink=.1) for x in(-1.4,1.4)]     # gong
    return sign(m,(0,26.6,20.2),25,5,n=a)
def trampoline(c='#ff4fc4'):
    m=M(.3); [m.rod((C(a)*7,S(a)*7,0),(C(a)*6.6,S(a)*6.6,3),.5,IR) for a in range(0,360,60)]; return m.ring((0,0,3.1),7,.75,c,12).cone((0,0,2.9),6.4,6.4,.3,'#1b2030',12,ink=0).cone((0,0,3.21),3,3,.12,c,3,neon=True,ink=0)
def jump(c='#39ff88'): m=M(.25); m.cone((0,0,0),4.6,4,1.2,IR,8); [m.hull([(x*k,y+o,z) for x,y in((-2.4,-.9),(0,1.1),(2.4,-.9),(0,-.1)) for z in(1.2,1.6) for k in(1,)],c,neon=True,ink=0) if 0 else m.hull([(-2,-1+o,z) for z in(1.21,1.5)]+[(2,-1+o,z) for z in(1.21,1.5)]+[(0,.7+o,z) for z in(1.21,1.5)],c,neon=True,ink=.1) for o in(-1,1.2)]; return m
def cannon():
    m=M(.35); [m.hull([(x+d,C(a)*3,3+S(a)*3) for d in(-.6,.6) for a in range(0,360,36)],W2) for x in(-3.2,3.2)]; m.box((0,1,3.4),(5,8,2),W_,bev=.3); d=np.array((0,-.77,.64)); p=np.array((0,1.6,3.6)); m.rod(p,p+d*13,2.5,IR,2.9,10).rod(p+d*12,p+d*14,3.3,GO,3.3,10).rod(p+d*13.9,p+d*14.1,2.3,'#ff6a14',2.3,10,neon=True,ink=0).rod(p+d*3,p+d*4,2.9,GO,2.9,10); return m
def boat():
    m=M(.35); m.hull([(x,y,z) for x,y,z in((-5,-9,3),(5,-9,3),(-5,9,3),(5,9,3),(0,-15,4.4),(-3,-7,-1),(3,-7,-1),(-3,8,-1),(3,8,-1))],W_); m.box((0,0,3.2),(8.6,17,.7),W2).rod((0,1,3),(0,1,21),.6,W_); m.hull([(-7,.6,8),(7,.6,8),(-5.6,.6,18),(5.6,.6,18),(0,-2.6,13)],'#b3202e'); return m.hull([(0,1,21),(0,1,18.4),(0,6,19.6),(.3,1,21),(.3,1,18.4)],'#ffd23a')
def dock():
    m=M(.28); [m.box((0,-1.5-3*i,1.4),(11,2.8,.9),W2 if i%2 else W_,(0,0,(i%3-1)*1.4)) for i in range(11)]; [m.rod((x,y,-7),(x,y,3.6),.75,W_).ring((x,y,2.6),.95,.2,'#c9a56a',8) for x in(-5.6,5.6) for y in(-3,-17,-31)]; return m
def lighthouse():
    m=M(.45); [m.cone((0,0,8*i),7-i*1.05,6-i*1.05,8,'#e9e2d2' if i%2 else '#b3202e',9) for i in range(4)]; m.cone((0,0,32),5,5,1,IR,9).cone((0,0,33),2.6,2.6,5,'#ffe12e',8,neon=True); [m.rod((C(a)*3.4,S(a)*3.4,33),(C(a)*3.4,S(a)*3.4,38),.3,IR) for a in range(0,360,60)]; return m.cone((0,0,38),4.6,.2,4.6,'#b3202e',9).box((0,-6.4,3),(3.4,1.6,6),W_,bev=.3)
def windmill():
    m=M(.4); m.cone((0,0,0),8,5,22,'#e9e2d2',8).cone((0,0,22),6.4,.3,8,'#b3202e',8).box((0,-7.2,4),(4,1.6,8),W_,bev=.3).ball((0,-7,21),1.6,GO,n=14)
    for a in(20,110,200,290): r=rot(0,a,0); m.hull(np.array([(x,y,z) for x in(-.4,.4) for y in(-.4,.4) for z in(0,16)])@r.T+(0,-7.6,21),W_); m.hull(np.array([(x,y,z) for x in(.4,4) for y in(-.15,.15) for z in(4,15.6)])@r.T+(0,-7.6,21),'#d9e3f2')
    return m
def waterwheel():
    m=M(.35); m.box((0,7,8),(14,8,16),'#7a4a22',bev=.4).hull([(x,y,z) for x in(-8.4,8.4) for y,z in((1.6,16),(12.4,16),(7,22))],'#b3202e'); m.ring((0,0,8),8,.6,W_,12,'x').ring((0,2.4,8),8,.6,W_,12,'x').rod((0,-1,8),(0,4,8),1,GO); [m.rod((0,1.2,8),(C(a)*8,1.2,8+S(a)*8),.4,W_).box((C(a)*8.6,1.2,8+S(a)*8.6),(2.4,3.4,.5),W2,(0,-a,0)) for a in range(0,360,45)]; return m
def obby(c='#ff4fc4'): return M(.35).box((0,0,0),(10,10,2),'#3a2a6a',bev=.5).box((0,0,1.15),(8,8,.3),c,neon=True,ink=0).cone((0,0,-7),.4,4,6,ST,6)
def hoop(c='#ffe12e'): m=M(.25); m.ring((0,0,0),6,.7,c,14,'x',neon=True); return m
def treadmill(): return M(.28).box((0,0,1),(7,12,2),IR,bev=.4).box((0,-.4,2.1),(5.4,10.4,.3),'#4b5468',ink=0).rod((-3,5,2),(-3,5.6,8),.45,GO).rod((3,5,2),(3,5.6,8),.45,GO).box((0,5.8,8.4),(7.4,1,3),'#2f7bd6',bev=.3).box((0,5.2,8.4),(5.4,.4,1.7),'#39ff88',neon=True,ink=0)
def gate(c='#4fe3ff',b=IR):
    m=M(.45); [m.box((x,0,10),(5,5,20),b,bev=.6).box((x,0,21),(7,7,2.4),GO,bev=.5).gem((x,0,22),(0,0,1),7,2,c).box((x,-2.7,10),(1.2,.5,13),c,neon=True,ink=.2) for x in(-16,16)]; m.hull([(x,y,z) for y in(-2,2) for x,z in((-14,17),(-14,22),(14,17),(14,22),(0,25),(0,20))],b); [m.box((x,-2.6,z),(3,.4,.7),GO,ink=.4) for x in(-16,16) for z in(2.6,17.6)]; [m.rod((x,-1,17),(x,-1,18.4),.3,IR) for x in(-8,8)]; return sign(m,(0,-1.8,21),24,5.2,b,n=c)
def coins(): m=M(.2); [m.cone((x,y,z),1.7,1.7,.7,'#ffc21a',9,(0,0,k*13)) for k,(x,y,z) in enumerate([(0,0,.75*i) for i in range(4)]+[(3.2,.6,.75*i) for i in range(2)]+[(-2.6,1.4,.75*i) for i in range(3)]+[(.8,-3,0)])]; return m
def crate(): m=M(.28); m.box((0,0,3),(6,6,6),W2,bev=.3); [m.box((x,y,3),(1,1,6.4),W_) for x in(-2.8,2.8) for y in(-2.8,2.8)]; return m.box((0,-3.1,3),(5,.4,1),'#ffd23a',(0,40,0))
class Limbs(M):
    """a model of several moving pieces: limbs[name] is its own M, the game turns every piece around its joint"""
    def __init__(s): s.limbs={}; s.ink=.2*INK
    L=property(lambda s:{k:[q for m in s.limbs.values() for q in m.L[k]] for k in('Body','Neon','Outline')})
    solid=property(lambda s:[q for m in s.limbs.values() for q in m.solid])
    prims=property(lambda s:[q for n,m in s.limbs.items() if n!='Cloth' for q in m.prims])
    def add(s,name,m): s.limbs[name]=m; return m
def pig():
    """angry iron-bound piggy bank. joints of the pieces are in game/src/client/Mob.luau"""
    P,P2,P3,DK='#e85f96','#f58ab4','#ffb3cf','#a8336a'; HF='#33202c'; IV='#f3e6c4'; w=Limbs()
    b=w.add('Body',M(.26)); b.ball((0,.7,5),3.7,P,(1,1.24,.96),n=64,var=.035)
    b.ball((0,.5,3.75),2.9,P3,(.92,1.3,.86),n=36,var=.03)                                        # pale belly
    def hoop(y,r,h,t,c,ink=None): b.cone((0,y+h/2,5),r,r,h,c,16,(90,0,0),ink=ink)
    hoop(1.7,3.84,1.15,.2,IR); hoop(1.7,3.9,.35,.2,GO,0)                                           # iron belt with a golden line
    [b.cone((C(a)*3.84,1.7,5+S(a)*3.84),.42,.2,.4,GO,6,(0,90-a,0),ink=.12) for a in(20,160,55,125,-20,200)]
    b.box((0,-.75,8.5),(1.5,3.3,.7),GO,bev=.2); b.box((0,-.75,8.88),(.62,2.5,.12),'#120c14',ink=0)     # slot
    b.cone((-.17,-.75,9.35),1.25,1.25,.34,'#ffc21a',12,(0,90,0),ink=.14)                            # coin stuck in the slot
    for y,z,l in((3.05,8.0,1.7),(4.35,6.9,1.5),(5.1,5.6,1.1)): b.spike((0,y,z-.3),(0,.62,1),l+.5,.75,DK,5,ink=.16)
    for x in(-1,1): b.spike((x*1.5,3.1,7.6),(x*.5,.5,1),1.5,.55,DK,5,ink=.14)
    h=w.add('Head',M(.24)); h.ball((0,-4.1,6),2.75,P,(1.06,.94,.95),n=54,var=.035)
    h.ball((0,-5.3,4.5),1.75,P2,(1.02,1,.62),n=26,var=.03)                                       # jaw
    [h.ball((x*1.85,-4.9,5.15),1.2,P2,(1,1,.95),n=22,var=.03) for x in(-1,1)]
    h.cone((0,-5.9,5.6),1.55,1.3,1.35,P2,12,(90,0,0)); h.cone((0,-7.1,5.6),1.52,1.42,.6,P3,12,(90,0,0))      # snout
    [h.ball((x*.56,-7.68,5.62),.36,'#4a1530',(.8,.35,1.25),n=14,ink=0,var=0) for x in(-1,1)]
    for x in(-1,1):
        h.box((x*1.18,-6.2,6.98),(1.35,.7,.95),'#1a0d16',(18,-x*12,-x*20),bev=.15,ink=.08)                  # eye socket
        h.box((x*1.12,-6.52,6.9),(.95,.3,.5),'#ffd21a',(18,-x*16,-x*20),neon=True,ink=0)
        h.box((x*1.2,-6.35,7.62),(1.75,.85,.5),DK,(18,-x*22,-x*20),bev=.12,ink=.14)                          # heavy brow
        h.spike((x*1.15,-6.5,4.75),(x*.42,-.55,1),1.75,.36,IV,5,ink=.13)                                 # tusk
        e=np.array([(0,0,0),(1.7,0,.2),(1.5,-.2,1.9),(2.2,-.95,2.5),(.35,-.2,1.6),(.2,.55,.1),(1.5,.55,.3),(1.2,.4,1.7)]); q=e*(x,1,1)+(x*1.05,-3.6,7.7)
        h.hull(q,P2,var=.03,ink=.2); i=np.array([(.45,-.34,.5),(1.35,-.36,.6),(1.3,-.5,1.65),(1.9,-1.05,2.15),(.6,-.44,1.45)])*(x,1,1)+(x*1.05,-3.62,7.7)
        h.hull(np.concatenate([i,i+(0,.25,0)]),DK,var=0,ink=0)
    h.ring((2.75,-4.35,8.3),.55,.13,GO,8,'x',ink=.08)                                                    # ear ring
    def leg(x,y,hind):
        m=M(.22); r=1.75 if hind else 1.5; m.ball((x*2.15,y,3.7),r,P,(.8,1.05,1.12),n=30,var=.03)
        k=.35 if hind else -.1; m.rod((x*2.3,y,3),(x*2.35,y+k,1),1.12,P2,.86,9)
        m.cone((x*2.35,y+k,.75),1.0,.98,.42,GO,9,ink=.12)
        [m.hull([(x*2.35+o*s_,y+k+q,z) for o,q,z in((.06,-1.2,0),(.95,-1.0,0),(1.0,.75,0),(.06,.85,0),(.06,-.85,.85),(.75,-.75,.85),(.8,.6,.85),(.06,.65,.85))],HF,var=.03,ink=.14) for s_ in(-1,1)]; return m
    for n,x,y,hd in(('FL',1,-2.1,0),('FR',-1,-2.1,0),('BL',1,3.3,1),('BR',-1,3.3,1)): w.add(n,leg(x,y,hd))
    t=w.add('Tail',M(.16)); T=[(0,5.1,5.4)]+[(math.sin(a*.9)*.62,5.5+a*.17,5.6+(1-math.cos(a*.9))*.62) for a in np.arange(0,8.2,.8)]
    [t.rod(a,c,.32-.016*i,DK,.31-.018*i,6,ink=.13) for i,(a,c) in enumerate(zip(T,T[1:]))]
    return w
# ---------- arrows of the guide: golden, thick, with a dark outline
def _arrow(m,P,d,c,**k): return m.hull([(x*q,y,z*q+(1-q)*.1) for x,z in P for y,q in((-d,.88),(-d*.6,1),(d*.6,1),(d,.9))],c,**k)
def guide():
    m=M(.42); m.box((0,0,4.9),(2.3,1.7,3.4),'#ffb81a',bev=.3); _arrow(m,[(-3.1,3.9),(3.1,3.9),(3.1,3.3),(.35,0),(-.35,0),(-3.1,3.3)],.95,'#ffc926',var=.03)
    m.box((0,0,6.1),(2.4,1.8,.5),'#ff8a14',ink=0,bev=.1)
    for y in(-1,1): m.box((-.62,y*.8,4.9),(.42,.16,2.4),'#fff3b0',ink=0)
    return m
def mark():
    m=M(.24)
    for x in(-1,1): m.hull([(x*a,b,z) for a,b in((0,-1.5),(0,-.3),(1.9,.5),(1.9,1.45)) for z in(0,.4)],'#ffc926',var=.02)
    return m
def target():
    m=M(.0); R0=[(C(a),S(a)) for a in range(0,360,15)]
    for i in range(24):
        if i%6<4: a,b=R0[i],R0[(i+1)%24]; m.hull([(p[0]*r,p[1]*r,z) for p in(a,b) for r in(4.5,5.3) for z in(0,.22)],'#ffc926',neon=True,ink=0)
    return m
# ---------- zones
def fusilli():
    m=M(.4); [m.box((C(i*28)*1.6,S(i*28)*1.6,1.6+i*1.5),(9,2.6,2),'#e0a92e' if i%2 else '#f2c14a',(0,0,i*28),bev=.4) for i in range(16)]; return m
def fork(): m=M(.4); m.rod((0,0,0),(0,0,26),1.1,ST2,1.4,8).box((0,0,28),(9,2,5),ST2,bev=.6); [m.box((x,0,34),(1.3,1.5,9),ST2,bev=.3) for x in(-3.6,-1.2,1.2,3.6)]; [m.ring((0,0,z),3+.3*i,1,'#f2c14a',10) for i,z in enumerate((20,22,24))]; return m
def umbrella(c='#b3202e',c2='#e9e2d2'): m=M(.3); m.rod((0,0,0),(0,0,11),.4,W_); [m.hull([(0,0,13.4),(C(a)*8,S(a)*8,10),(C(a+45)*8,S(a+45)*8,10),(0,0,11.6)],c if i%2 else c2,ink=.2) for i,a in enumerate(range(0,360,45))]; return m.box((7,-2,.8),(4.4,9,1),'#2f7bd6',bev=.3).box((7,3.4,2.4),(4.4,1,4.6),'#2f7bd6',(-30,0,0),bev=.3)
def castle(): m=M(.4); c='#d9a441'; m.box((0,0,4),(18,18,8),c,bev=.5); [m.cone((x,y,0),3.6,3,13,c,8).cone((x,y,13),3.8,.2,5,'#2f7bd6',8) for x in(-9,9) for y in(-9,9)]; return m.cone((0,0,8),5,4,8,c,8).cone((0,0,16),5,.2,7,'#b3202e',8).box((0,-9.2,3),(5,.8,6),W_,bev=.4)
def arcade(c='#c02bff',n='#4fe3ff'):
    m=M(.35); m.hull([(x,y,z) for x in(-4.4,4.4) for y,z in((-4,0),(4,0),(4,17),(-1.4,17),(-4,13.6),(-4,12.6),(-.8,8.4),(-4.6,7),(-4.6,5.6))] if 0 else [(x,y,z) for x in(-4.4,4.4) for y,z in((-3,0),(4,0),(4,17),(-1.6,17),(-3,14))],c); m.hull([(x,y,z) for x in(-4.4,4.4) for y,z in((-3,5.4),(-3,7.6),(-5.6,5.6),(-5.6,6.6))],IR); m.box((0,-3.1,10.6),(7,.4,4.6),n,neon=True,ink=.2).box((0,-3,15.4),(7.6,.9,2),'#ffe12e',neon=True,ink=.2).rod((-2,-4.6,6.8),(-2,-4.8,8.6),.25,IR).ball((-2,-4.8,8.9),.7,'#ff2a2a',n=12,neon=True,ink=.12); [m.ball((x,-4.6,7),.5,k,n=10,neon=True,ink=.1) for x,k in((.8,'#39ff88'),(2.2,'#ff4fc4'))]; return m
def joystick(): return M(.45).box((0,0,3),(20,20,6),IR,bev=1).box((0,0,6.2),(17,17,.4),'#4fe3ff',ink=0,neon=True).box((0,0,6.8),(15,15,1.2),'#3a2a6a',bev=.3).rod((0,0,7),(3,0,22),1.4,ST2).ball((3.4,0,24),4.6,'#ff2a4a',n=30)
def tower(c='#ff4fc4'): m=M(.4); [m.box((0,0,5+10*i),(12-2*i,12-2*i,10),'#1c1838' if i%2 else '#2b2458',(0,0,0),bev=.4).box((0,0,10+10*i),(12.4-2*i,12.4-2*i,.8),c if i%2 else '#4fe3ff',neon=True,ink=.15) for i in range(4)]; return m.gem((0,0,40),(0,0,1),9,2,c)
def volcano():
    m=mountain('#3a2226','#26161a','#ff5a14',4); m.ink=.6; [m.gem((x,y,z),(x*.02,y*.02,1),8,2,'#ff6a14') for x,y,z in((12,-24,6),(-18,-20,4))]; return m
def pot(): m=M(.45); m.cone((0,0,3),8,10,11,IR,10).ring((0,0,14),10,.9,ST2,12).cone((0,0,13.2),9.4,9.4,.5,'#ff6a14',10,neon=True,ink=0); [m.cone((x,y,0),1.2,1.4,4,IR,6) for x,y in((5,5),(-5,5),(0,-6))]; [m.ring((x,0,11),2,.6,ST2,8) for x in(-11.6,11.6)]; [m.ball((x,y,14),r,'#ffc21a',n=12,neon=True,ink=.2) for x,y,r in((3,2,1.6),(-3,-2,1.2),(-1,4,.9))]; return m
def oven(): m=M(.45); m.box((0,0,9),(24,16,18),'#7a1f1a',bev=.8).box((0,-8.2,7.4),(15,1,9),IR,bev=.4).box((0,-8.8,7.4),(12,.4,6),'#ff8a1e',neon=True,ink=.2).box((0,-1,19.6),(26,17,2),ST2,bev=.4); [m.cone((x,-8.6,15),1.2,1.2,1,GO,8,(90,0,0)) for x in(-8,-3,3,8)]; return m.cone((6,3,20),3,2.4,14,IR,8).cone((6,3,34),3.4,3.4,2,GO,8).cone((6,3,36.01),2,2,.3,'#ff6a14',8,neon=True,ink=0)
def deadtree(): m=M(.3); m.rod((0,0,0),(0,0,9),1.6,'#2a1a1c',1,6).rod((0,0,8),(3.4,0,14),.9,'#2a1a1c',.3).rod((0,0,7),(-3,1,12.6),.8,'#2a1a1c',.2).rod((1.6,0,11),(1,2.6,15),.5,'#2a1a1c',.1); return m.ball((3.4,0,14.2),.8,'#ff6a14',n=12,neon=True,ink=.15)
def cave(c=ST,c2='#454c5b',g='#4fe3ff'):
    """walk-in cave: tunnel of boulders along Y, mouth to -Y, crystals and a chest niche inside. 40 wide, 60 deep, 20 high inside"""
    m=M(.4); q=random.Random(4)
    for k in range(6):
        y=-26+k*10.5; w=15.5-(k==5)*2
        for i,a in enumerate((0,30,62,90,118,150,180)): m.ball((C(a)*(w+4.5),y+q.uniform(-1.5,1.5),S(a)*(15+3)),q.uniform(6.6,7.8),(c,c2)[(i+k)%2],(1,1.05,1),k*7+i,18,.1)
    [m.ball((x,30,z),9,c2,(1.1,.8,1),i+50,18,.1) for i,(x,z) in enumerate(((-9,5),(9,5),(0,14),(0,4)))]; [m.ball((x*24,y,2),q.uniform(7,10),(c,c2)[i%2],(1,1,.9),i+70,18,.12) for i,(x,y) in enumerate(((-1,-16),(1,-16),(-1,8),(1,8),(-1,24),(1,24)))]
    [m.gem((x,y,z),(-x*.06,-.1,d),l,1.1,g) for x,y,z,d,l in((-12,-8,.5,1,5),(-12.4,-5,.5,.8,3.4),(12,4,.5,1,5.4),(12.6,8,.5,.7,3.6),(-10,18,.5,1,6),(4,-14,15.5,-1,4),(-5,2,15.5,-1,5),(3,14,15.5,-1,4.4))]; [m.spike((x,y,16),(0,0,-1),4.4,1.1,c2,5) for x,y in((-2,-20),(6,-4),(-7,10),(1,6))]; return m
def fall(c=('#2a8fdc','#3aa2ea','#4db3f0'),foam='#e6f7ff',w=22,h=30):
    """waterfall: flat bright sheet and a foam roll; the running jets come from client/Water.luau. origin = water level, water comes from +Y"""
    m=M(.4); q=random.Random(3)
    for i in range(7): x=-w/2+w/7*(i+.5); d=q.uniform(-.6,.6); m.hull([(x+a*w/14.2,y+d*(z<h),z) for a in(-1,1) for y,z in((-2,-2),(1.5,-2),(-1.2,h*.6),(.2,h),(3.5,h+.6),(3.5,h-1))],c[i%3],ink=0,neon=True)
    [m.ball((x,-3.2+q.uniform(-1,1),.6),q.uniform(2,3.2),foam,(1,1,.7),i+1,14,.08,ink=0,neon=True) for i,x in enumerate(np.linspace(-w/2,w/2,7))]; return m
def lavafall(): return fall(('#d63a0a','#ef6a12','#ff8a1e'),'#ffb01e')
def bench():
    m=M(.25); [m.box((0,y,1.85),(8,.72,.4),W2,bev=.1,ink=.16) for y in(-.85,0,.85)]
    for x in(-3,3):
        m.box((x,-.7,.85),(.6,.6,1.7),IR,bev=.08).box((x,.8,.85),(.6,.6,1.7),IR,bev=.08).box((x,0,1.5),(.55,2.2,.4),IR,ink=.12)
        m.box((x,1.42,2.9),(.55,.4,3.0),IR,(-9,0,0),bev=.08)                                   # posts that hold the back
    [m.box((0,1.12+.16*k,3.0+.95*k),(8,.32,.75),W2,(-9,0,0),bev=.1,ink=.16) for k in(0,1)]; return m
def planter():
    m=M(.25); m.box((0,0,1),(9,4,2),ST,bev=.3).box((0,0,2),(9.5,4.5,.5),ST2,bev=.15,ink=.16).box((0,0,2.2),(8,3.1,.3),'#3a2414',ink=0)
    [m.ball((x,y,2.5),.8,'#1d7f33',(1.25,1,.7),n=14,ink=.14) for x,y in((-3,.3),(-1,-.5),(1.1,.4),(3,-.3))]
    for x,y,h,k in((-3.1,.3,4.1,'#ff4f8a'),(-1.6,-.6,3.7,'#ffd23a'),(0,.5,4.3,'#3f8cff'),(1.6,-.5,3.8,'#ff4f8a'),(3.1,.2,4.1,'#ffd23a')):
        m.rod((x,y,2.2),(x,y,h),.13,'#1d7f33',ink=.1); [m.ball((x+C(a)*.52,y+S(a)*.52,h),.4,k,(1,1,.5),n=10,ink=.12) for a in range(0,360,72)]; m.ball((x,y,h+.12),.34,'#fff3b0' if k!='#ffd23a' else '#8a4a12',(1,1,.7),n=10,ink=0)
    return m
def banner(c='#b3202e',c2='#7a1420'):
    """street flag: the cloth hangs on an arm beside the pole, so both sides are free; only the cloth moves in the wind"""
    w=Limbs(); m=w.add('Body',M(.22)); m.cone((0,0,0),1.5,1.2,.7,ST,8).cone((0,0,.7),1.1,.7,.8,ST2,8).rod((0,0,1),(0,0,17.2),.36,IR,n=8).ball((0,0,17.8),.75,GO,n=14)
    m.cone((0,0,15.5),.62,.62,1,GO,8,ink=.12).rod((-.9,0,16),(5.9,0,16),.24,GO,n=8,ink=.14).ball((6,0,16),.42,GO,n=10,ink=.12).rod((0,0,13.2),(2.6,0,15.9),.17,IR,ink=.12)
    k=w.add('Cloth',M(.16)); x0,x1,xm=.95,5.45,3.2
    k.hull([(x,y,z) for y in(-.14,.14) for x,z in((x0,15.7),(x1,15.7),(x1,8.4),(x0,8.4))],c,var=0)
    [k.hull([(x,y,z) for y in(-.14,.14) for x,z in((a,8.4),(xm,8.4),(a,6.6))],c,var=0) for a in(x0,x1)]                   # two tails
    k.box((xm,0,15.35),(4.7,.42,.5),c2,ink=.08); [k.box((xm+q*1.95,0,11.8),(.22,.36,6.6),GO,ink=0) for q in(-1,1)]
    k.hull([(xm+x,y,11.9+z) for y in(-.26,.26) for x,z in((0,1.7),(1.2,0),(0,-1.7),(-1.2,0))],'#ffd23a',ink=.08,var=0).hull([(xm+x,y,11.9+z) for y in(-.32,.32) for x,z in((0,.8),(.56,0),(0,-.8),(-.56,0))],c2,ink=0,var=0)
    return w
def cart(c='#2fae4e'):
    m=M(.26); m.box((0,0,3.3),(9,5,1.7),W2,bev=.25); [m.box((0,y*2.55,4.35),(9.4,.4,.5),W_,ink=.12) for y in(-1,1)]; [m.box((x*4.55,0,4.35),(.4,5.3,.5),W_,ink=.12) for x in(-1,1)]
    for x in(-2.75,2.75):
        m.rod((x,-3.2,1.75),(x,3.2,1.75),.26,IR,ink=.1); m.box((x,0,2.3),(.9,4.4,.6),W_,ink=.1)
        for y in(-1,1):
            q=y*3.02; m.ring((x,q,1.75),1.42,.3,W_,14,'x',ink=.12); [m.rod((x+C(a)*.2,q,1.75+S(a)*.2),(x+C(a)*1.35,q,1.75+S(a)*1.35),.15,W2,ink=.07) for a in range(0,360,45)]      # real wheels: rim, spokes, hub
            m.rod((x,q-.36,1.75),(x,q+.36,1.75),.44,GO,n=8,ink=.1)
    [m.rod((x,y,4),(x,y,10),.25,W_) for x in(-4.1,4.1) for y in(-2.1,2.1)]; [m.hull([(-5+2*i+a,y,z) for a in(0,2) for y,z in((-3.4,9.4),(3.4,9.4),(0,11.6))],c if i%2 else '#f1e9d8',ink=.35) for i in range(5)]
    [m.hull([(-5+2*i+a,y*3.4+b,z) for a in(.05,1.95) for b in(-.12,.12) for z in(9.5,8.7)]+[(-4+2*i,y*3.4+b,8.2) for b in(-.12,.12)],c if i%2 else '#f1e9d8',ink=.14) for i in range(5) for y in(-1,1)]
    m.box((0,0,4.2),(8.6,4.6,.3),'#3a2414',ink=0); [m.ball((-3.2+1.6*(i%5),(-1.1,1.1)[i//5]+.2*(-1)**i,4.75),.82,('#e23b3b','#ffb414','#7dd84a')[i%3],n=16,ink=.13) for i in range(10)]; return m
def player():
    m=M(.2); [m.box((x*.52,0,1),(1,1,2),'#2f5fd0',bev=.08) for x in(-1,1)]; m.box((0,0,3),(2,1,2),'#e23b3b',bev=.08); [m.box((x*1.5,0,3),(.96,1,2),'#f2c14a',bev=.08) for x in(-1,1)]; return m.box((0,0,4.65),(1.25,1.25,1.25),'#f2c14a',bev=.25)
Z=dict(m='#1f8a34',b='#e0a92e',a='#c02bff',l='#ff6a14')
PROPS={'Player':player,'Pine':pine,'Oak':oak,'CubeTree':cube_tree,'Palm':palm,'Rock':rock,'RockRed':lambda:rock('#4a2a2c',5),'RockSand':lambda:rock('#a8854a',8),'RockDark':lambda:rock('#3a3358',11),
'MountA':lambda:mountain(seed=1),'MountB':lambda:mountain(seed=2),'MountSand':lambda:mountain('#b08a48','#8c6a34','#f0dfae',3),'MountNeon':lambda:mountain('#3d3470','#2a2450','#c98bff',5),'MountLava':volcano,
'CrystalBlue':crystal,'CrystalPink':lambda:crystal('#ff4fc4'),'CrystalOrange':lambda:crystal('#ff6a14'),'Mushroom':mushroom,'Bush':bush,'FlowerPink':flower,'FlowerYellow':lambda:flower('#ffb414'),'FlowerBlue':lambda:flower('#3f8cff'),'Lily':lily,'Cloud':cloud,'Sun':sun,
'Bridge':bridge,'RopeBridge':ropebridge,'Stairs':stairs,'Lamp':lamp,'LampBlue':lambda:lamp('#4fe3ff'),'Fountain':fountain,'Shop':shop,'EggShop':lambda:shop('#6a2bc8','#f1e9d8','fuse','#5b4a86','#1f5f6b','#2a7c86','#7dffb0'),'UpgradeShop':lambda:shop('#1f7fd0','#f1e9d8','up','#6b4a3a','#7a2430','#97303c','#4fe3ff'),'Altar':altar,'Portal':portal,'Board':board,'Wheel':wheel,
'Chest':chest,'ChestSecret':lambda:chest('#5a2fa8',GO,'#1c0d3a'),'EggMeadow':egg,'EggBeach':lambda:egg('#d99a2a','#b3202e','#4fe3ff'),'EggArcade':lambda:egg('#3a2a8a','#ff4fc4','#4fe3ff'),'EggLava':lambda:egg('#5a1418','#ffc21a','#ff6a14'),
'PedestalMeadow':pedestal,'PedestalBeach':lambda:pedestal(GO,'#4fe3ff','#7a4a22'),'PedestalArcade':lambda:pedestal('#c02bff','#4fe3ff','#2b2458'),'PedestalLava':lambda:pedestal(GO,'#ff6a14','#2a1a1c'),'StandMeadow':stand,'StandBeach':lambda:stand(GO,'#4fe3ff','#7a4a22'),'StandArcade':lambda:stand('#c02bff','#4fe3ff','#2b2458'),'StandLava':lambda:stand(GO,'#ff6a14','#2a1a1c'),'Bench':bench,'Planter':planter,'Banner':banner,'BannerBlue':lambda:banner('#1f56c8','#12337e'),'StallGreen':cart,'StallRed':lambda:cart('#c22431'),'Cave':cave,'CaveSand':lambda:cave('#a8854a','#8c6a34','#ffd23a'),'CaveNeon':lambda:cave('#3d3470','#2a2450','#ff4fc4'),'CaveLava':lambda:cave('#4a2a2c','#2a1a1c','#ff6a14'),'Pen':pen,'Trampoline':trampoline,'JumpPad':jump,'Cannon':cannon,'Boat':boat,'Dock':dock,'Lighthouse':lighthouse,'Windmill':windmill,'WaterWheel':waterwheel,'ObbyPad':obby,'ObbyPadBlue':lambda:obby('#4fe3ff'),'Hoop':hoop,'Treadmill':treadmill,
'GateMeadow':lambda:gate('#c7ff2e'),'GateBeach':lambda:gate('#ffd23a','#7a4a22'),'GateArcade':lambda:gate('#ff4fc4','#2b2458'),'GateLava':lambda:gate('#ff6a14','#2a1a1c'),'Coins':coins,'Crate':crate,'PiggyBank':pig,'GuideArrow':guide,'GuideMark':mark,'GuideRing':target,
'Fusilli':fusilli,'Fork':fork,'Umbrella':umbrella,'SandCastle':castle,'ArcadeA':arcade,'ArcadeB':lambda:arcade('#1f56c8','#39ff88'),'Joystick':joystick,'NeonTower':tower,'Pot':pot,'Oven':oven,'DeadTree':deadtree,'Waterfall':fall,'LavaFall':lavafall,'VoidFall':lambda:fall(('#4a2ce0','#6a3cff','#8450ff'),'#a8f4ff'),'GoldFall':lambda:fall(('#ffc85a','#ffd67e','#ffe2a0'),'#fffaf0')}
# words on boards: prop -> [(text, x, y, z, font size, colour, max width)]; sizes are measured so that nothing touches the frame
def tw(t):
    """width of the words for font size 1"""
    from PIL import ImageFont; import os
    return ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)),'fonts/FredokaOne-Regular.ttf'),200).getlength(t)/200
def words(t,s,c,w,h,col='#ffe12e'):
    """title and optional small line inside sign(m,c,w,h): cap height is .7 of the font size, the outline takes .1 around"""
    x,y,z=c; W,H=w-2,h-.9; y-=.68; fit=lambda q,e: round(min(e,W/(tw(q)+.2)),3)
    if not s: return [(t,x,y,z,fit(t,H/.95),col,W)]
    a,b=fit(t,H*.6/.85),fit(s,H*.31/.85); gap=H*.07; T=.8*a+gap+.8*b; top=z+T/2
    return [(t,x,y,top-.4*a,a,col,W),(s,x,y,top-.8*a-gap-.4*b,b,'#ffffff',W)]
_g=lambda t,c:words(t,'0 COINS',(0,-1.8,21),24,5.2,c)
[PROPS.__setitem__('Arena%d'%i,(lambda q:lambda:arena(*q))(q)) for i,q in enumerate((('#c7ff2e','#e2382c'),('#4fe3ff','#c02bff','#4a4662','#5b5678','#6a5ea0','#3b3360'),('#7dfcff','#2f7bd6','#7fa3c4','#9fc0dc','#dff0fb','#5a6f86'),('#ff8a2a','#b3202e','#3a1c20','#4a262a','#7a3a24','#2a1416'),('#ffe12e','#ff9be0','#d9c9a4','#f4ead6','#fff6e2','#b98a4a')),1)]
SIGNS.update({**{'Arena%d'%i:words('PET ARENA','STEP IN AND TRAIN',(0,26.6,20.2),25,5,c) for i,c in enumerate(('#c7ff2e','#4fe3ff','#7dfcff','#ffb03a','#ffe12e'),1)},'Shop':words('SHOP','BOOSTS - GEMS - PETS',(0,-5.6,21.2),24,6),'EggShop':words('FUSION LAB','ANY 5 PETS = 1 NEW PET',(0,-5.6,21.2),24,6,'#7dffb0'),'UpgradeShop':words('UPGRADES','POWER - LUCK - SLOTS',(0,-5.6,21.2),24,6,'#4fe3ff'),'Altar':words('REBIRTH','+50% COINS FOREVER',(0,-13,10.4),19,4.4,'#ff9be0'),'Portal':words('TELEPORT',None,(0,-1,20.6),15,3.6,'#4fe3ff'),'Board':words('TOP PLAYERS',None,(0,-.6,19),22,3.6),'Wheel':words('LUCKY WHEEL','FREE SPIN EVERY HOUR',(0,1,26),22,4.4),
'GateMeadow':_g('STUD MEADOW','#c7ff2e'),'GateBeach':_g('PASTA BEACH','#ffd23a'),'GateArcade':_g('BRAIN ARCADE','#ff9be0'),'GateLava':_g('LAVA KITCHEN','#ff9a4a')})
if __name__=='__main__':
    n=0
    for k,f in PROPS.items(): m=f(); t=sum(len(T) for l in m.L.values() for T,_ in l); n+=t; print(k,t,end=' | ')
    print('\ntotal',n,len(PROPS))
