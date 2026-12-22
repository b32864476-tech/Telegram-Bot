"""SDF sculpting kit: smooth-union sculpture -> dense mesh with painted vertex colours."""
import numpy as np, math
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes
rs=np.random.RandomState(4); _N=rs.rand(32,32,32).astype('f4')
A=lambda *v: np.array(v,'f4')
def hexc(h): h=h.lstrip('#'); return np.array([(int(h[i:i+2],16)/255)**2.2 for i in (0,2,4)],'f4')
CLEAN=True
def noise(p,f,seed=0):
    if CLEAN: return np.zeros(len(p),'f4')
    f=np.broadcast_to(np.array(f,'f4'),(3,)); q=(p*f+seed*7.31).T; return map_coordinates(_N,q,order=1,mode='grid-wrap')*2-1
def fbm(p,f,o=3,seed=0): return sum(noise(p,np.array(f)*2**i,seed+i)*.5**i for i in range(o))
def rot(r):
    a,b,c=[math.radians(x) for x in r]; X=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); Y=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]); Z=np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]]); return (X@Y@Z).astype('f4')
def L(p,c,r=None):
    q=p-A(*c); return q if r is None else q@rot(r)
ln=lambda v: np.sqrt((v*v).sum(-1))
def E(c,r,ro=None):
    r=A(*(r if hasattr(r,'__len__') else (r,)*3))
    def f(p): q=L(p,c,ro); k0=ln(q/r); k1=ln(q/(r*r))+1e-9; return np.where(k0<1e-4,-r.min(),k0*(k0-1)/k1)
    return f
def RB(c,h,rd=.1,ro=None):
    h=A(*h)-rd
    def f(p): q=np.abs(L(p,c,ro))-h; return ln(np.maximum(q,0))+np.minimum(q.max(-1),0)-rd
    return f
def CY(c,R,h,rd=.05,ro=None,R2=None):  # half-height h, axis Y, optional top radius
    def f(p):
        q=L(p,c,ro); rr=np.sqrt(q[:,0]**2+q[:,2]**2); RR=R if R2 is None else R+(R2-R)*np.clip((q[:,1]+h)/(2*h),0,1)
        a=rr-RR+rd; b=np.abs(q[:,1])-h+rd; return np.sqrt(np.maximum(a,0)**2+np.maximum(b,0)**2)+np.minimum(np.maximum(a,b),0)-rd
    return f
def CP(a,b,r1,r2=None):
    a,b=A(*a),A(*b); r2=r1 if r2 is None else r2; ab=b-a; n=(ab*ab).sum()
    def f(p): t=np.clip(((p-a)@ab)/n,0,1); return ln(p-a-t[:,None]*ab)-(r1+(r2-r1)*t)
    return f
def TB(pts,r):  # tube through points; r scalar or list
    rr=r if hasattr(r,'__len__') else [r]*len(pts); cs=[CP(pts[i],pts[i+1],rr[i],rr[i+1]) for i in range(len(pts)-1)]
    return lambda p: np.minimum.reduce([c(p) for c in cs])
def TO(c,R,r,ro=None):
    def f(p): q=L(p,c,ro); return np.sqrt((np.sqrt(q[:,0]**2+q[:,2]**2)-R)**2+q[:,1]**2)-r
    return f
def D(f,g): return lambda p: f(p)+g(p)      # displaced
def I(*fs): return lambda p: np.maximum.reduce([f(p) for f in fs])
def U(*fs): return lambda p: np.minimum.reduce([f(p) for f in fs])
def SH(f,t): return lambda p: np.abs(f(p))-t
def NEG(f): return lambda p: -f(p)
def PL(n,o): n=A(*n); n=n/np.linalg.norm(n); return lambda p: p@n-o
def GR(f,a): return lambda p: f(p)-a
def MX(f): return lambda p: f(np.concatenate([np.abs(p[:,:1]),p[:,1:]],1)) # mirror over X
def smin(a,b,k):
    if k<=0: return np.minimum(a,b)
    h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def fur(amp=.03,f=(15,4,15),s=1): return lambda p: amp*(noise(p,f,s)+.5*noise(p,np.array(f)*2.1,s+3))
def bumps(amp,f,s=2): return lambda p: amp*fbm(p,f,2,s)
class Sc:
    """one sculpted mesh. mat: skin fur gloss matte metal glass glow"""
    def __init__(s,mat='skin',vox=.032,rough=None): s.mat=mat; s.vox=vox; s.rough=rough; s.g=[]; s.pt=[]; s.disp=None; s.shade=.22; s.kc=.02; s.mott=.07
    def add(s,f,c,k=.12): s.g.append((1,f,c,k)); return s
    def two(s,f,c,k=.12): return s.add(MX(f),c,k)
    def cut(s,f,k=.03,c=None):
        s.g.append((-1,f,c,k)); 
        if c: s.pt.append((GR(f,.02),c,.012,0))
        return s
    def paint(s,f,c,soft=.03,wob=0): s.pt.append((f,c,soft,wob)); return s
    def field(s,p):
        d=np.full(len(p),9.,'f4')
        for op,f,c,k in s.g: d=smin(d,f(p),k) if op>0 else -smin(-d,f(p),k)
        return d+s.disp(p) if s.disp else d
    def color(s,p):
        ad=[(f(p),c) for op,f,c,k in s.g if op>0]; ds=np.stack([a for a,_ in ad]); w=np.exp(-np.clip((ds-ds.min(0))/s.kc,0,40)); w/=w.sum(0); C=np.stack([hexc(c) for _,c in ad]); col=w.T@C
        for f,c,so,wob in s.pt:
            d=f(p); d=d+wob*fbm(p,5,2,9) if wob else d; a=np.clip(.5-d/(2*so),0,1); a=a*a*(3-2*a); col=col*(1-a[:,None])+hexc(c)*a[:,None]
        if s.mott and not CLEAN: col=col*(1+s.mott*fbm(p,3.5,3,5)+s.mott*.7*noise(p,(22,6,22) if s.mat=='fur' else 20,8))[:,None]
        return np.clip(col,0,1)
    def mesh(s):
        # coarse bounds
        g=np.linspace(-3.6,3.6,58,dtype='f4'); gy=np.linspace(-.4,7.4,62,dtype='f4'); X=np.stack(np.meshgrid(g,gy,g,indexing='ij'),-1).reshape(-1,3); d=s.field(X); q=X[d<.16]; lo=q.min(0)-.16; hi=q.max(0)+.16
        v=s.vox; n=np.ceil((hi-lo)/v).astype(int)+1; ax=[lo[i]+np.arange(n[i],dtype='f4')*v for i in range(3)]; F=np.empty(n,'f4')
        for i in range(0,n[0],16):
            P=np.stack(np.meshgrid(ax[0][i:i+16],ax[1],ax[2],indexing='ij'),-1); F[i:i+16]=s.field(P.reshape(-1,3)).reshape(P.shape[:3])
        V,T,_,_=marching_cubes(F,0,spacing=(v,)*3); V=(V+lo).astype('f4'); col=s.color(V)
        # painted light: slightly darker / cooler underneath, warmer on top
        y=(V[:,1]-V[:,1].min())/max(1e-3,np.ptp(V[:,1])); 
        if s.shade: col=col*(1-s.shade+s.shade*1.35*np.clip(y,0,1)[:,None])
        return V,T[:,::-1],np.clip(col,0,1)
def lids(sc,x,y,z,r,top=.42,bot=.75,tilt=.0,c='#000000',k=.12,fat=1.13):
    """eyelid shells sculpted into the head around both eyes"""
    def cutf(p):
        q=np.concatenate([np.abs(p[:,:1]),p[:,1:]],1)-A(x,y,z); return np.maximum.reduce([ln(q)-r*1.32,q[:,1]+tilt*(q[:,0]-x*0)+.45*q[:,0]**2/r+.25*q[:,2]-(top-.25)*r,-q[:,1]+.35*q[:,0]**2/r-bot*r,q[:,2]-.12*r])
    sc.two(E((x,y,z),r*fat),c,k); sc.g.append((-1,cutf,None,.035)); return sc
class Eye:
    """painted glossy eyeball pair"""
    def __init__(s,x,y,z,r,iris='#6b3a16',look=(0,-.03),pup=.42,iri=.74,flare=.0,slit=None,scl=None,x0=0): s.a=(x,y,z,r,iris,look,pup,iri,flare); s.mat='eye'; s.slit=slit; s.scl=scl; s.x0=x0
    def mesh(s):
        x,y,z,r,iris,look,pup,iri,fl=s.a; Vs=[];Ts=[];Cs=[]; o=0
        for q in (1,-1):
            nu,nv=96,64; u=np.linspace(0,2*math.pi,nu,endpoint=False); v=np.linspace(0,math.pi,nv); U_,V_=np.meshgrid(u,v); D_=np.stack([np.sin(V_)*np.cos(U_),np.sin(V_)*np.sin(U_),-np.cos(V_)],-1).reshape(-1,3).astype('f4')
            f=A(q*fl+look[0],look[1],-1); f/=np.linalg.norm(f); a=np.arccos(np.clip(D_@f,-1,1)); up=D_[:,1]
            ss=lambda e0,e1,t: (lambda m:m*m*(3-2*m))(np.clip((t-e0)/(e1-e0),0,1)); I0=hexc(iris); ang=np.arctan2(D_[:,1],D_[:,0]-f[0])
            col=np.ones((len(D_),3),'f4')*(A(.93,.93,.95) if s.scl is None else hexc(s.scl)); col=col*(1-.22*ss(.9,1.6,a)[:,None]*A(.3,1,1))
            ir=(I0[None]*(.55+1.5*ss(.35,-.6,up-f[1])[:,None]+.14*np.sin(ang*38)[:,None])); ir=ir*(1-.75*ss(iri-.14,iri,a)[:,None]); m=1-ss(iri-.02,iri+.03,a); col=col*(1-m[:,None])+np.clip(ir,0,1)*m[:,None]
            
            if s.slit:
                rt=np.cross(A(0,1,0),f); rt/=np.linalg.norm(rt); uu=np.cross(f,rt); px=D_@rt; py=D_@uu; pa=np.sqrt((px/(.22 if s.slit=='v' else 1))**2+(py/(.24 if s.slit=='h' else 1))**2)+np.where(D_@f<0,9,0)
            else: pa=a
            m=1-ss(pup-.02,pup+.03,pa); col=col*(1-m[:,None])+A(.008,.008,.012)*m[:,None]
            for dx,dy,rr in (((.30,.36,.2),(-.27,-.25,.09)) if s.scl is None else ((.25,.42,.13),)): h=f+A(dx,dy,0); h/=np.linalg.norm(h); m=1-ss(rr-.03,rr+.015,np.arccos(np.clip(D_@h,-1,1))); col=col*(1-m[:,None])+m[:,None]
            T=[]; idx=np.arange(nu*nv).reshape(nv,nu); a0=idx[:-1];a1=idx[1:]; b0=np.roll(a0,-1,1); b1=np.roll(a1,-1,1); T=np.concatenate([np.stack([a0,b0,b1],-1).reshape(-1,3),np.stack([a0,b1,a1],-1).reshape(-1,3)])
            Vs.append(D_*r+A(q*x+s.x0,y,z)); Ts.append(T+o); Cs.append(col); o+=len(D_)
        return np.concatenate(Vs),np.concatenate(Ts),np.clip(np.concatenate(Cs),0,1)
