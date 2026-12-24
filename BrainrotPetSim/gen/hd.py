"""blender -b --python hd.py -- <Name>... : pets in high quality. No outline inside (the game does not show it), twice the facets, soft shadows of the shape in the colours"""
import sys,os,time,math;sys.path[:0]=[os.getcwd()];sys.path.append('/private/tmp/claude-501/s/962044499055/scratchpad/bl/lib')
import numpy as np,bpy,low,rig
from mathutils import Vector
from mathutils.bvhtree import BVHTree
low.LINE=.065
old=rig.limbs
rng=np.random.RandomState(3);D=rng.normal(size=(40,3));D/=np.linalg.norm(D,axis=1,keepdims=True)
def ao(G):
    A=[(l,i,P) for l,x in G.items() for i,(k,P,c) in enumerate(x) if k in('Body','Plain')]
    T=np.concatenate([P for _,_,P in A]).astype(float);V=T.reshape(-1,3).tolist();b=BVHTree.FromPolygons(V,[(3*i,3*i+1,3*i+2) for i in range(len(T))])
    H=np.ptp(T.reshape(-1,3),axis=0).max();y0=T[...,1].min()
    for l,i,P in A:
        n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;m=P.mean(1);s=np.empty(len(P))
        for j in range(len(P)):
            h=w=0;o=Vector(m[j]+n[j]*.02)
            for d in D:
                k=float(d@n[j]);d=d if k>0 else -d;k=abs(k)
                w+=k;q=b.ray_cast(o,Vector(d),1.1)
                if q[0] is not None: h+=k*(1-q[3]/1.1)
                elif d[1]<-.05 and (o.y-y0)/-d[1]<1.0: h+=k*.4
            s[j]=1-h/w
        k,_,c=G[l][i];f=.62+.44*np.clip(s,0,1)**1.1+.05*n[:,1];l_=c.mean(1,keepdims=True)
        c=np.clip(l_+(c-l_)*(1.0+.25*(1-s[:,None])),0,1)            # shadows stay colourful
        G[l][i]=(k,P,np.clip(c*f[:,None]**1.7,0,1))
def limbs(*a,**k):
    G,r,kind=old(*a,**k);G={l:[q for q in x if q[0]!='Outline'] for l,x in G.items()};G={l:x for l,x in G.items() if x};ao(G);return G,[q for q in r if q[0] in G or q[0]=='B'],kind
rig.limbs=limbs
rig.low.sdfhull=lambda s,t:None
_h=rig.low.hull
if __name__=='__main__' and 'hd.py' in ' '.join(sys.argv):
    for n in sys.argv[sys.argv.index('--')+1:]:
        t=time.time();bpy.ops.wm.read_factory_settings(use_empty=True)
        try: r=rig.pack(n,float(os.environ.get('DENS',1.25)));print('HD',n,*r[:4],round(time.time()-t,1),'s',flush=True)
        except Exception as e:
            import traceback;traceback.print_exc();print('FAILED',n,repr(e),flush=True)
