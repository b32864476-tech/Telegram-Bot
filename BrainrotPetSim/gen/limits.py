"""How far every limb of every pet may turn before it sinks into the rest of the body -> game/data/Limits.json.  python limits.py [name parts]
limb -> [rx-, rx+, ry-, ry+, rz-, rz+, resting offset of rz]   (radians, the animation is squeezed softly into these borders)"""
import sys,os,glob,json,base64,struct,numpy as np
from multiprocessing import Pool
def read(p):
    b=base64.b64decode(open(p).read()); n=struct.unpack('<I',b[:4])[0]; h=json.loads(b[4:4+n]); o=4+n; L=[]
    for q in h['l'] if 'l' in h else h['L']:
        V=np.frombuffer(b,'<u2',q['v']*3,o).reshape(-1,3)/65535*np.array(q['sz'])+np.array(q['lo']); o+=q['v']*6+q['c']*3
        I=np.frombuffer(b,'<u2',q['t']*3,o).reshape(-1,3); o+=q['t']*6+q['t']; a,_,l=q['n'].partition('@'); L.append((a,l,V,I))
    return h,L
def rot(x,y,z):                       # CFrame.fromOrientation: Y, then X, then Z
    c,s=np.cos,np.sin; X=np.array([[1,0,0],[0,c(x),-s(x)],[0,s(x),c(x)]]); Y=np.array([[c(y),0,s(y)],[0,1,0],[-s(y),0,c(y)]]); Z=np.array([[c(z),-s(z),0],[s(z),c(z),0],[0,0,1]]); return Y@X@Z
def ray(P,T,u,v,w):                   # signed crossings of a ray along w, 2D tests in u,v
    a,b,c=T[:,0],T[:,1],T[:,2]; e=lambda p,q:(q[:,u]-p[:,u])[None]*(P[:,v,None]-p[:,v][None])-(q[:,v]-p[:,v])[None]*(P[:,u,None]-p[:,u][None])
    x,y,z=e(b,c),e(c,a),e(a,b); S=x+y+z; k=((x>0)&(y>0)&(z>0))|((x<0)&(y<0)&(z<0)); S=np.where(k,S,1)
    h=(x*a[:,w]+y*b[:,w]+z*c[:,w])/S; return np.where(k&(h>P[:,w,None]),np.sign(S),0).sum(1)!=0
def inside(P,T,lo,hi):                # two of three rays agree
    out=np.zeros(len(P),bool); k=((P>lo)&(P<hi)).all(1)
    if k.any(): Q=(P[k]+1.3e-4).astype('f4'); out[k]=ray(Q,T,0,1,2).astype(int)+ray(Q,T,1,2,0)+ray(Q,T,2,0,1)>1
    return out
def one(p):
    name=os.path.basename(p)[:-4]; h,L=read(p); rows=h.get('r') or []; up={r[0]:r[1] for r in rows}; piv={r[0]:np.array(r[2:5],float) for r in rows}; rng=np.random.default_rng(1)
    V={};T={}
    for a,l,v,i in L:
        if a=='Outline' or a=='Neon': continue
        V.setdefault(l,[]).append(v); T.setdefault(l,[]).append(v[i])
    T={l:np.concatenate(t) for l,t in T.items()}; V={l:np.concatenate(v) for l,v in V.items()}
    kids=lambda l:[l]+[k for q in up if up[q]==l for k in kids(q)]; out={}; rest=[]
    for l in up:
        if up[l]=='' or l[0] in 'VJ' : continue
        C=[k for k in kids(l) if k in V]
        if not C: continue
        P=np.concatenate([V[k] for k in C]); R=np.linalg.norm(P-piv[l],axis=1); P=P[R>.34*R.max()]
        if len(P)<8: continue
        P=P[rng.permutation(len(P))[:48]]; O=[T[k] for k in T if k not in C]
        if not O: continue
        O=np.concatenate(O).astype('f4'); lo,hi=O.reshape(-1,3).min(0),O.reshape(-1,3).max(0)
        f=lambda x,y,z:inside((P-piv[l])@rot(x,y,z).T+piv[l],O,lo,hi)
        base=f(0,0,0); sd=-1 if (l[1:2]=='L' or l[-1]=='L') else 1; off=0.; b0=base.mean()
        if b0>.1 and l[0] in 'AGFBWQ' and len(l)>1:       # sunk into the body already: spread it a little
            best=b0
            for z in(.08,.16,.24,.32):
                b=f(0,0,sd*z).mean()
                if b<best-.03: best,off=b,sd*z
            base=f(0,0,off)
        rest.append((l,round(b0,2),round(base.mean(),2),round(off,2))); r=[]
        for ax in range(3):
            for s in(-1,1):
                m=1.4
                for a in (.12,.24,.36,.5,.65,.8,1.,1.2,1.4):
                    q=[0,0,off]; q[ax]+=s*a
                    if (f(*q)&~base).mean()>.07: m=max(a*.72,.05); break
                r.append(round(float(m),2))
        out[l]=r+[round(off,2)]
    return name,h.get('k'),out,rest
if __name__=='__main__':
    F=[p for p in sorted(glob.glob('../game/assets/Pets/*.txt')) if not sys.argv[1:] or any(a in p for a in sys.argv[1:])]
    with Pool(4) as pool: R=pool.map(one,F,chunksize=2)
    for n,k,o,r in R: print(n,k,' '.join(f'{l}:{a}>{b}' for l,a,b,_ in r if a>.1),'| tight',' '.join(l for l,q in o.items() if min(q[:6])<.25))
    for n,_,o,_ in R:                 # left and right are twins
        for l in o:
            q=(l[0]+l[1:].replace('L','R')) if 'L' in l[1:] else None
            if q in o: a,b=o[l],o[q]; x=[min(a[0],b[0]),min(a[1],b[1]),min(a[2],b[3]),min(a[3],b[2]),min(a[4],b[5]),min(a[5],b[4]),-max(-a[6],b[6])]; o[l]=x; o[q]=[x[0],x[1],x[3],x[2],x[5],x[4],-x[6]]
    if not sys.argv[1:]: json.dump({n:o for n,_,o,_ in R},open('../game/data/Limits.json','w'),separators=(',',':'))
