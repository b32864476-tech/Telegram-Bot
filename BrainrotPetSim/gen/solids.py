"""Collisions made of the same pieces as the models: boxes and cylinders -> game/data/Solids.json, plus a check with vertical rays.  python solids.py
kind -> [[shape b|c, x,y,z, sx,sy,sz, r00..r22], ...] in Roblox axes, model units (a cylinder lies along its X)"""
import json,glob,sys,itertools,numpy as np
from scipy.spatial import ConvexHull
import props,themes
OWN=('Stairs','Bridge','RopeBridge','Pen','Dock',*[c+n for c in('Cave','CaveSand','CaveNeon','CaveLava') for n in('','2','3','4','5')],'Portal','Arch','Rib','Boat','Trampoline','Treadmill','Oak','Pine','Palm','CubeTree','DeadTree','FireTree','SnowPine','PinkTree','GoldTree','Lamp','LampBlue','ObbyPad','ObbyPadBlue','Windmill','Hoop','Bush','Alien','AlienB','Lily','Waterfall','LavaFall')
SOFT=('#1fa8e8',)                                   # water in basins
kinds=sorted({k for f in glob.glob('../game/data/World*.json') for k in json.load(open(f))['kinds']}|{'Chest'})
Q=np.array([[1,0,0],[0,0,1],[0,-1,0]],float)          # Blender axes -> Roblox axes
def frame(d):
    d=d/np.linalg.norm(d); u=np.cross(d,(0,0,1) if abs(d[2])<.9 else (0,1,0)); u/=np.linalg.norm(u); return np.stack([d,u,np.cross(d,u)],1)
def obb(P):                                            # smallest box with one side on a face of the hull
    best=None; H=ConvexHull(P,qhull_options='QJ'); V=P[H.vertices]
    for n in np.unique(np.round(H.equations[:,:3],2),axis=0):
        R=frame(n); W=V@R; h2=ConvexHull(W[:,1:],qhull_options='QJ'); E=W[:,1:][h2.vertices]
        for a,b in zip(E,np.roll(E,-1,0)):
            t=np.arctan2(*(b-a)[::-1]); c,s=np.cos(t),np.sin(t); r=np.array([[1,0,0],[0,c,-s],[0,s,c]]); A=V@(R@r); lo,hi=A.min(0),A.max(0); v=np.prod(hi-lo)
            if best is None or v<best[0]-1e-9: best=(v,(R@r)@((lo+hi)/2),hi-lo,R@r)
    return best[1:]
def cyl(a,b,r): d=b-a; return ('c',(a+b)/2,np.array([np.linalg.norm(d),2*r,2*r]),frame(d))
def slices(P,n):                                       # flat layers, each one as wide as the piece is there
    H=ConvexHull(P,qhull_options='QJ'); lo,hi=P[:,2].min(),P[:,2].max(); o=[]
    ed={tuple(sorted(e)) for t in H.simplices for e in((t[0],t[1]),(t[1],t[2]),(t[0],t[2]))}
    for i in range(n):
        z=lo+(hi-lo)*(i+.5)/n; X=[P[a][:2]+(P[b][:2]-P[a][:2])*(z-P[a][2])/(P[b][2]-P[a][2]) for a,b in ed if (P[a][2]-z)*(P[b][2]-z)<0]
        if len(X)<3: continue
        X=np.array(X); h=ConvexHull(X,qhull_options='QJ'); E=X[h.vertices]; best=None
        for a,b in zip(E,np.roll(E,-1,0)):
            t=np.arctan2(*(b-a)[::-1]); c,s=np.cos(t),np.sin(t); R=np.array([[c,-s],[s,c]]); W=E@R; l,u=W.min(0),W.max(0); v=np.prod(u-l)
            if best is None or v<best[0]: best=(v,R,l,u)
        v,R,l,u=best; k=np.sqrt(h.volume/v); c=R@((l+u)/2); w=u-l; M3=np.eye(3); M3[:2,:2]=R; d=(hi-lo)/n
        if len(E)>5 and max(w)/min(w)<1.25: o.append(cyl(np.array((*c,z-d/2)),np.array((*c,z+d/2)),np.sqrt(h.volume/np.pi)))
        else: o.append(('b',np.array((*c,z)),np.array((*(w*k),d)),M3))
    return o
def fit(tag,P):
    if tag is None:
        q=obb(P); return [('b',*q)] if ConvexHull(P,qhull_options='QJ').volume/np.prod(q[1])>.74 or min(q[1])<.7 else slices(P,4 if np.ptp(P[:,2])>3 else 2)
    if tag[0]=='box': return [('b',*tag[1:])]
    if tag[0]=='cone':
        _,a,b,r0,r1=tag; R=max(r0,r1,1e-6); n=1 if abs(r0-r1)/R<.3 or R<1.2 else 2 if abs(r0-r1)/R<.6 or R<2.5 else 3 if R<6 else 5
        return [cyl(a+(b-a)*i/n,a+(b-a)*(i+1)/n,max(r0+(r1-r0)*(i+.5)/n,.05)*.97) for i in range(n)]
    return slices(P,3 if tag[2]<3.5 else 5)
def corners(q): return q[1]+(np.array(list(itertools.product((-.5,.5),repeat=3)))*q[2])@q[3].T
def inside(q,X):
    L=np.abs((X-q[1])@q[3]); h=q[2]/2+.25
    return (L<=h).all(1) if q[0]=='b' else (L[:,0]<=h[0])&(np.hypot(L[:,1],L[:,2])<=h[1])
def rays(q,XY):                                       # highest point of a solid over every point
    O=np.concatenate([XY,np.full((len(XY),1),500.)],1); D=np.array((0,0,-1.)); o=(O-q[1])@q[3]; d=D@q[3]; h=q[2]/2; t0=np.full(len(XY),-1e9); t1=np.full(len(XY),1e9)
    for i in (range(3) if q[0]=='b' else (0,)):
        if abs(d[i])<1e-9: bad=np.abs(o[:,i])>h[i]; t0[bad]=1e9; continue
        a,b=(-h[i]-o[:,i])/d[i],(h[i]-o[:,i])/d[i]; t0=np.maximum(t0,np.minimum(a,b)); t1=np.minimum(t1,np.maximum(a,b))
    if q[0]=='c':
        A=d[1]**2+d[2]**2; B=2*(o[:,1]*d[1]+o[:,2]*d[2]); C=o[:,1]**2+o[:,2]**2-h[1]**2
        if A<1e-9: t0[C>0]=1e9
        else: D2=B*B-4*A*C; ok=D2>=0; r=np.sqrt(np.maximum(D2,0)); t0=np.where(ok,np.maximum(t0,(-B-r)/2/A),1e9); t1=np.where(ok,np.minimum(t1,(-B+r)/2/A),-1e9)
    return np.where(t0<t1,500-t0,-1e9)
def seen(T,XY):
    out=np.full(len(XY),-1e9)
    for a,b,c in T:
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        u=((b[1]-c[1])*(XY[:,0]-c[0])+(c[0]-b[0])*(XY[:,1]-c[1]))/d; v=((c[1]-a[1])*(XY[:,0]-c[0])+(a[0]-c[0])*(XY[:,1]-c[1]))/d; k=(u>=0)&(v>=0)&(u+v<=1); out[k]=np.maximum(out[k],(u*a[2]+v*b[2]+(1-u-v)*c[2])[k])
    return out
many={}
for f in glob.glob('../game/data/World*.json'):
    d=json.load(open(f)); c={}
    for q in d['props']: c[d['kinds'][q[0]-1]]=c.get(d['kinds'][q[0]-1],0)+1
    for k,n in c.items(): many[k]=max(many.get(k,0),n)
OUT={}; rep=[]
for k in kinds:
    if k in OWN or k.startswith('Flower'): continue
    m=props.PROPS[k]()
    MAX=90 if k.startswith('Arena') else 36 if k.startswith('Mount') else 5 if many.get(k,0)>60 else 60
    if not m.prims: print('no pieces',k); continue
    S=max(np.ptp(np.concatenate([p for _,p,_ in m.prims]),axis=0)); L=[]
    for tag,P,col in m.prims:
        if col in SOFT: continue
        L+=fit(tag,P)
    L=[q for q in L if sorted(q[2])[1]>max(.55,.03*S) and max(q[2])>max(1.1,.06*S)]; L.sort(key=lambda q:-np.prod(q[2])); C=[]
    for q in L:
        X=corners(q)*.98+q[1]*.02
        if len(C)<MAX and not np.any([inside(c,X) for c in C],axis=0).all() if C else True: C.append(q)
    OUT[k]=[[q[0]]+[round(float(v),3) for v in np.concatenate([Q@q[1],q[2],(Q@q[3]).reshape(-1)])] for q in C]
    T=np.concatenate([t for l in('Body','Neon') for t,_ in m.L[l]]); lo,hi=T.reshape(-1,3).min(0),T.reshape(-1,3).max(0); g=np.stack(np.meshgrid(np.linspace(lo[0],hi[0],22),np.linspace(lo[1],hi[1],22)),-1).reshape(-1,2)+.013
    a=seen(T,g); b=np.max([rays(q,g) for q in C],axis=0); va,vb=a>-1e8,b>-1e8; d=b-a
    rep.append((k,len(C),round(100*(va&~vb).mean(),1),round(100*(~va&vb).mean(),1),round(100*(va&vb&(d>1.2)).mean(),1),round(100*(va&vb&(d<-1.2)).mean(),1)))
json.dump(OUT,open('../game/data/Solids.json','w'),separators=(',',':'))
print('kind, pieces, % seen without collision, % collision over nothing, % too high, % too low (more than 1.2)')
for r in sorted(rep,key=lambda r:-max(r[2:])): print(*r)
for f in sorted(glob.glob('../game/data/World*.json')): d=json.load(open(f)); print(f[-11:],sum(len(OUT.get(d['kinds'][q[0]-1],())) for q in d['props']),'collision parts')
