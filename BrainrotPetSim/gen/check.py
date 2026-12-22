"""geometry QA: python check.py [name parts] -> hovering spikes, z-fighting, clipping, inverted faces"""
import sys; sys.path.insert(0,'.')
import numpy as np, bpy, low, pets3
from kit import Sc
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ALL=pets3.PETS[:3]+low.brain.PETS
def nrm(P): n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
def area(P): return np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)/2
def run(name,fn):
    parts=low.pet(name,fn); root=low.build(name,parts); L=list(low.LAST); sc=[p for p in parts if isinstance(p,Sc) and p.mat!='glass']; f=low.solid(sc); hov=clip=0; inv=0
    for s in parts:
        if isinstance(s,low.Raw) and s.sh and not getattr(s,'free',0):
            for o,e,n,d,l,r in s.sh:
                V=np.array(s.V[o:e]); hov+=f(V[:n]).max()>0; ax=V[:n].mean(0)+d*l*np.linspace(.55,1,6)[:,None]; clip+=(f(ax)<-.03).all()
        if isinstance(s,Sc): inv+=low.vol(low.lowmesh(s)[0])<0
    vs=[(p,w) for s in parts if isinstance(s,low.Veins) for p,w in s.path]; cross=0
    for s in parts:
        if isinstance(s,low.Raw):
            for o,e,n,d,l,r in s.sh:
                V=np.array(s.V[o:e]); ax=V[:n].mean(0)+d*l*np.linspace(0,.6,7)[:,None]; out=ax[f(ax)>-.02][:2]; cross+=any(len(out) and np.linalg.norm(p[:,None]-out[None],axis=2).min()<w+r*.8 for p,w in vs)
    B=[low.bvh(low.lowmesh(q)[0]) for q in sc]; poke=0
    for s in parts:
        if isinstance(s,(low.Slab,low.Veins)) and (s.mat=='glow' or isinstance(s,low.Slab)):
            P=low.lowmesh(s)[0]; M=nrm(P); B=[low.bvh(low.lowmesh(s.sc)[0])]
            for q,m in zip(P.mean(1),M):
                poke+=any((h:=b.ray_cast(Vector((q+m*.004).tolist()),Vector(m.tolist()),.12))[0] is not None  for b in B)
    print('   sticker faces poked through',int(poke),'| spikes standing on neon lines',int(cross))
    S=[(f'{i}{k}',P) for i,(s,k,P,h) in enumerate(L) if len(P)]+[(f'{i}_ink',h) for i,(s,k,P,h) in enumerate(L) if h is not None and len(h)]; T=[BVHTree.FromPolygons(P.reshape(-1,3).tolist(),np.arange(len(P)*3).reshape(-1,3).tolist()) for _,P in S]; N=[nrm(P) for _,P in S]; bad={}
    for i,(a,P) in enumerate(S):
        w=area(P)
        for j,(b,Q) in enumerate(S):
            if i==j or a.split('_')[0]==b.split('_')[0] or ('ink' in a and 'ink' in b): continue  # black on black is invisible
            z=0
            for q,m,ar in zip(P.mean(1),N[i],w):
                h=T[j].find_nearest(Vector(q.tolist()),.012)
                if h[0] is not None and m@N[j][h[2]]>.97: z+=ar   # same facing only: opposite faces are culled
            if z>.004: bad[f'{a}~{b}']=round(float(z),3)
    col=lambda i:'%s:%s'%(type(L[i][0]).__name__,(lambda k:'#%02x%02x%02x'%tuple(int(255*max(0,v)**(1/2.2)) for v in np.asarray(k[0])[:3]))(L[i][0].K) if hasattr(L[i][0],'K') and len(L[i][0].K) else L[i][0].mat)
    for i,(s,k,P,h) in enumerate(L):
        if any(x.split('_')[0]==str(i) for z in bad for x in z.split('~')): print('     ',i,col(i),'at',P.reshape(-1,3).mean(0).round(2) if 0 else P.reshape(-1,3).min(0).round(1),P.reshape(-1,3).max(0).round(1))
    for s in parts:
        if isinstance(s,low.Raw) and s.sh and not getattr(s,'free',0):
            for o,e,n,d,l,r in s.sh:
                V=np.array(s.V[o:e]); h=f(V[:n]).max()
                if h>0: print('      hovering',V[:n].mean(0).round(2),'by',round(float(h),3),'len',round(l,2))
    print(name,'| tris',root['tris'],'| hovering',int(hov),'| spikes swallowed',int(clip),'| inverted',int(inv),'| z-fight area',round(sum(bad.values()),3),dict(sorted(bad.items(),key=lambda x:-x[1])[:6]),flush=True)
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); q=sys.argv[1:]
    for n,fn in ALL:
        if any(k in n for k in q): run(n,fn)
