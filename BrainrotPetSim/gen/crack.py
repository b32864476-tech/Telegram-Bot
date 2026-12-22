"""python3 crack.py : ten black cracks that run out from one point, each one is its own limb C1..C10 (assets/Props/Crack, 26 studs long). Flat like paint, the points end in nothing."""
import math,random,numpy as np,pack
from shapely.geometry import Polygon
from shapely.ops import unary_union
from water import sheet
q=random.Random(41)
def limb(p,a,w,l,dep):
    """a jagged wedge; returns polygons"""
    P=[p];n=max(4,int(l/1.7)); s=l/n; A=a
    for i in range(n): A=a+(A-a)*.35+q.uniform(-.75,.75); P.append((P[-1][0]+math.cos(A)*s*q.uniform(.7,1.3),P[-1][1]+math.sin(A)*s*q.uniform(.7,1.3)))
    W=[w*(1-i/n)**.8*q.uniform(.75,1.2) for i in range(n+1)]; L,R=[],[]
    for i,(x,y) in enumerate(P):
        b,c=P[max(i-1,0)],P[min(i+1,n)]; d=math.atan2(c[1]-b[1],c[0]-b[0]); j=q.uniform(-.12,.12)*W[i]; L.append((x-math.sin(d)*W[i]/2,y+math.cos(d)*W[i]/2)); R.append((x+math.sin(d)*(W[i]/2+j),y-math.cos(d)*(W[i]/2+j)))
    o=[Polygon(L[:-1]+[P[-1]]+R[:-1][::-1]).buffer(0)]
    if dep:
        for i in range(1,n-1):
            if q.random()<.62: o+=limb(P[i],a+q.choice((-1,1))*q.uniform(.5,1.15),W[i]*.6,l*q.uniform(.2,.42)*(1-.4*i/n),dep-1)
    return o
L=[]
for k in range(10):
    g=unary_union(limb((0,0),k*math.pi/5+q.uniform(-.2,.2),q.uniform(1.5,2.3),q.uniform(17,26),2)).buffer(0); T=[]
    for u in getattr(g,'geoms',[g]):
        if u.area>.02: u=u.simplify(.03); T.append(sheet([list(r.coords)[:-1] for r in [u.exterior,*u.interiors]],'#000000','y',0,.02)[1])
    T=np.concatenate(T); L.append((f'Neon@C{k+1}',T,np.zeros((len(T),3))+.0004))
if __name__=='__main__':
    print(pack.save('Props/Crack',L))
    # cubes for everything that breaks out of the ground: square studs on every side (one, or 2 x 2)
    for n,h in (('Cube1',1.),('Cube2',2.)):
        T=[]
        for a in range(3):
            for s in (-1,1):
                u,v=np.eye(3)[(a+1)%3]*h,np.eye(3)[(a+2)%3]*h; c=np.eye(3)[a]*s*h; q=[c-u-v,c+u-v,c+u+v,c-u+v]; q=q if s>0 else q[::-1]; T+=[[q[0],q[1],q[2]],[q[0],q[2],q[3]]]
        T=np.array(T)+h; print(pack.save('Props/'+n,[('Body',T,np.ones((len(T),3)))]))
