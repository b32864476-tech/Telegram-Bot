"""Takes out the triangles that nobody can see from any side (the insides of locks, scales and joints): a lighter model that looks the same.
Only the limb itself may hide them, so nothing opens when it moves.   blender -b --python unseen.py -- in_dir out_dir Name..."""
import sys,os,math,time;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.path.append(os.environ.get('PYLIB',''))
import numpy as np,pack,base64,struct,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
def load(p):
    raw=base64.b64decode(open(p).read());k=struct.unpack('<I',raw[:4])[0];H=json.loads(raw[4:4+k]);o=4+k;out=[]
    for x in H:
        v=np.frombuffer(raw,'<u2',x['v']*3,o).reshape(-1,3)/65535*np.array(x['sz'])+np.array(x['lo']);o+=x['v']*6;c=np.frombuffer(raw,'u1',x['c']*3,o).reshape(-1,3);o+=x['c']*3
        t=np.frombuffer(raw,'<u2',x['t']*3,o).reshape(-1,3).astype(int);o+=x['t']*6;q=np.frombuffer(raw,'u1',x['t'],o).astype(int);o+=x['t'];out.append([x['n'],v[t],(c[q]/255.)**2.2])
    return out
DIR=[Vector((math.sqrt(1-y*y)*math.cos(i*2.39996),y,math.sqrt(1-y*y)*math.sin(i*2.39996))) for i in range(90) for y in[1-2*(i+.5)/90]]
def trim(L):
    G={}
    for l in L: G.setdefault(l[0].partition('@')[2],[]).append(l)
    a=b=0
    for ls in G.values():
        T=np.concatenate([l[1] for l in ls]);V=T.reshape(-1,3);tree=BVHTree.FromPolygons(V.tolist(),np.arange(len(V)).reshape(-1,3).tolist());N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);ar=np.linalg.norm(N,axis=1)+1e-12;N=N/ar[:,None];keep=np.zeros(len(T),bool);hint=0
        for i in range(len(T)):
            n=Vector(N[i]);p,q,r=(Vector(x) for x in T[i]);D=[DIR[hint]]+[d for d in DIR if d.dot(n)>.08]
            for u,v,w in((1/3,1/3,1/3),(.8,.1,.1),(.1,.8,.1),(.1,.1,.8),(.45,.45,.1),(.1,.45,.45),(.45,.1,.45)):
                o=p*u+q*v+r*w+n*.004
                for d in D:
                    if d.dot(n)>.08 and tree.ray_cast(o,d)[0] is None: keep[i]=True;break
                if keep[i]: break
        k=0
        for l in ls: m=keep[k:k+len(l[1])] if l[0].startswith('Body') else np.ones(len(l[1]),bool);k+=len(l[1]);a+=len(m);b+=int(m.sum());l[1],l[2]=l[1][m],l[2][m]
    return [l for l in L if len(l[1])],a,b
if __name__=='__main__':
    I,O,*N=sys.argv[sys.argv.index('--')+1:]
    for n in N:
        t=time.time();L,a,b=trim(load(f'{I}/{n}.txt'));s,_=pack.enc([tuple(l) for l in L]);assert len(s)<198000,(n,len(s));open(f'{O}/{n}.txt','w').write(s);print('TRIM',n,a,b,len(s),round(time.time()-t,1),flush=True)
