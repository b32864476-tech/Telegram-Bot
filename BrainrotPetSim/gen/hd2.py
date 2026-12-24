"""second look: stronger proportions (big head, big hands and feet) and chunky tufts of fur that follow the surface"""
import sys,os;sys.path[:0]=[os.getcwd()]
import hd,rig,sys,os,time,bpy,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
base=hd.old
def cone(p,d,L,r,c,side,flat=.55):
    """a bent flat tuft: 4 sides, two segments, the tip is lighter"""
    d=d/np.linalg.norm(d);u=np.cross(d,side);u/=np.linalg.norm(u)+1e-9;w=np.cross(d,u);q=[]
    A=[p-d*.12*L+(u*x+w*y*flat)*r for x,y in((1,0),(0,1),(-1,0),(0,-1))];m=p+d*L*.5+w*0-np.array((0,.10*L,0));B=[m+(u*x+w*y*flat)*r*.68 for x,y in((1,0),(0,1),(-1,0),(0,-1))];t=p+d*L-np.array((0,.30*L,0));T=[];C=[]
    for i in range(4):
        j=(i+1)%4;T+=[(A[i],A[j],B[j]),(A[i],B[j],B[i]),(B[i],B[j],t)];C+=[c*.92,c*.92,np.clip(c*1.45+.012,0,1)]
    T=np.array(T)
    if hd.low.vol(np.concatenate([T,[(A[0],A[2],A[1]),(A[0],A[3],A[2])]]))<0: T=T[:,::-1]
    return T,np.array(C)
def main_colour(x):
    P=np.concatenate([P for k,P,c in x if k=='Body']);c=np.concatenate([c for k,P,c in x if k=='Body']);a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);K,i=np.unique(np.round(c/(c.sum(1,keepdims=True)+1e-6),1),axis=0,return_inverse=True);i=i.ravel();b=np.bincount(i,a).argmax();return np.average(c[i==b],axis=0,weights=a[i==b])
def tufts(G,l,spots):
    x=G.get(l)
    if not x or not any(k=='Body' for k,_,_ in x): return
    B=[(P,c) for k,P,c in x if k=='Body'];T=np.concatenate([P for P,_ in B]).astype(float);b=BVHTree.FromPolygons(T.reshape(-1,3).tolist(),[(3*i,3*i+1,3*i+2) for i in range(len(T))])
    lo,hi=T.reshape(-1,3).min(0),T.reshape(-1,3).max(0);C=(lo+hi)/2;R=(hi-lo)/2;col=main_colour(x)
    for frm,dr,L,r in spots:
        o=C+R*np.array(frm)*3.0;hit=b.ray_cast(Vector(o),Vector(C+R*np.array(frm)*.15-o))
        if hit[0] is None: continue
        P,c=cone(np.array(hit[0]),np.array(dr,float),L,r,col,np.array((0,1,.3)));x.append(('Plain',P,c))
def limbs(name,parts,meta=None,density=.55):
    G,rows,kind=base(name,parts,meta,density);G={l:[q for q in x if q[0]!='Outline'] for l,x in G.items()};G={l:x for l,x in G.items() if x};rows=[r for r in rows if r[0] in G or r[0]=='B'];piv={r[0]:np.array(r[2:5],float) for r in rows};par={r[0]:r[1] for r in rows}
    fur=kind.startswith('walk') and len(G)>5
    if fur:
        for k in(-1,1):
            tufts(G,'H',[((k*1.0,-.25,.25),(k*.9,-.35,.75),.62,.24),((k*.95,-.6,.15),(k*.75,-.75,.6),.52,.21),((k*.9,.12,.35),(k*.8,.15,.9),.5,.2)])
            for l in('AL','AR','FL','FR'):
                if l in G and (piv[l][0]<0)==(k<0): tufts(G,l,[((k*.7,-.15,.9),(k*.5,-.15,1),.62,.23),((k*.5,-.5,.9),(k*.35,-.4,1),.5,.19)])
            for l in('BL','BR'):
                if l in G and (piv[l][0]<0)==(k<0): tufts(G,l,[((k*.6,-.35,.9),(k*.4,-.2,1),.46,.18)])
        tufts(G,'H',[((0,1,.0),(0,.75,.8),.62,.24),((.32,.95,.15),(.45,.6,.9),.46,.18),((-.32,.95,.15),(-.45,.6,.9),.46,.18)] if 'O' in G and par.get('O')!='H' else [])
    def scale(ls,p,k):
        for l in ls:
            if l in G: G[l]=[(q,(P-p)*k+p,c) for q,P,c in G[l]]
            for r in rows:
                if r[0]==l and l not in top: r[2:5]=[round(float(v),3) for v in (np.array(r[2:5])-p)*k+p]
    kids=lambda l:[l]+[m for q in par if par[q]==l for m in kids(q)]
    top=()
    if 'H' in piv and kind in('walk','walk2','fly'): top=('H',);scale(kids('H'),piv['H'],1.2 if kind!='fly' else 1.15)
    for l in list(piv):
        if len(l)==3 and l[-1]=='2' and l[0] in 'AFBG': top=(l,);scale(kids(l),piv[l],np.array((1.2,1.0,1.2)) if l[0]!='A' else 1.16)
    hd.ao(G);return G,rows,kind
rig.limbs=limbs
if __name__=='__main__':
    for n in sys.argv[sys.argv.index('--')+1:]:
        t=time.time();bpy.ops.wm.read_factory_settings(use_empty=True)
        try: r=rig.pack(n,1.1);print('HD',n,*r,round(time.time()-t,1),'s',flush=True)
        except Exception as e:
            import traceback;traceback.print_exc();print('FAILED',n,repr(e),flush=True)
