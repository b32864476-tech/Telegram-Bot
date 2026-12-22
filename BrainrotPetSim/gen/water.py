"""python3 water.py : flat cartoon shapes of moving water (assets/Props/Water*) and the places where waves swim (data/Waves.json)"""
import json, math, random
import numpy as np
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union, nearest_points
from shapely import prepare, contains_xy
import pack
def hexc(h): return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
import mapbox_earcut as ec
def sheet(rings, col, up, z0=0., t=.12):
    """flat plate from an outline (with holes); up: 'y' lies on the water, 'z' stands and looks forward (+z)"""
    P=np.array([q for r in rings for q in r],float); I=ec.triangulate_float64(P,np.cumsum([len(r) for r in rings]).astype(np.uint32)).reshape(-1,3)
    f=(lambda p,h:(p[0],h,-p[1])) if up=='y' else (lambda p,h:(p[0],p[1],h)); T=[]
    for a,b,c in I:
        a,b,c=P[a],P[b],P[c]
        if np.cross(np.append(b-a,0),np.append(c-a,0))[2]<0: b,c=c,b
        T+=[[f(a,z0+t),f(b,z0+t),f(c,z0+t)],[f(a,z0),f(c,z0),f(b,z0)]]
    for r in rings:
        r=np.array(r); r=r if (r is rings[0] or 1) else r
        s=np.sum(r[:,0]*np.roll(r[:,1],-1)-np.roll(r[:,0],-1)*r[:,1]); hole=r is not None and any(np.allclose(r[0],q[0]) for q in rings[1:])
        if (s<0)!=hole: r=r[::-1]
        for a,b in zip(r,np.roll(r,-1,0)): T+=[[f(a,z0),f(b,z0),f(b,z0+t)],[f(a,z0),f(b,z0+t),f(a,z0+t)]]
    T=np.array(T); return ('Neon',T,np.broadcast_to(hexc(col),(len(T),3)))
def ribbon(line, w):
    L=np.array(line); d=np.gradient(L,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; n=np.stack([-d[:,1],d[:,0]],1); w=np.array(w)[:,None]; return [list(map(tuple,L+n*w))+list(map(tuple,(L-n*w)[::-1]))]
X=np.linspace(-1,1,25); W,B='#e9f8ff','#a6dcf6'
body=lambda k:np.maximum((1-np.abs(X)**2.6),0)**.7*k+.02
S={
 'WaterArc':[sheet(ribbon([(x*4.4,1.15*math.cos(x*math.pi*1.5)*(1-.3*abs(x))) for x in X],body(.42)),W,'y')],                      # two crests across the river
 'WaterFlow':[sheet(ribbon([(.7*math.sin(x*2.2),x*6.4) for x in X],body(.46)),W,'y')],                                  # long line along the river
 'WaterShore':[sheet(ribbon([(x*6.6,.4*math.sin(x*5)) for x in X],body(.6)),W,'y')],                                     # foam that rolls to the bank
 'WaterRing':[sheet([[(math.cos(a)*r*(1+.05*math.sin(a*6)),math.sin(a)*r*(1+.05*math.sin(a*6))) for a in np.linspace(0,2*math.pi,37)[:-1]] for r in(1,.8)],W,'y')],
 'WaterJet':[sheet(ribbon([(.12*math.sin(x*4),x*4) for x in X],np.maximum(1-np.abs(X)**3,0)**.6*(.46+.2*-X)+.02),W,'z')], # falling water, thick end below
 'WaterDrop':[sheet([[(math.sin(a)*.5*(1 if math.cos(a)<0 else (1-math.cos(a))**.55 if math.cos(a)<.999 else 0),(-.15+.5*math.cos(a)) if math.cos(a)<0 else -.15+.95*math.cos(a)**1.2) for a in np.linspace(0,2*math.pi,25)[:-1]]],'#7fd0f8','z'),
              sheet([[(-.18+.1*math.cos(a),-.2+.16*math.sin(a)) for a in np.linspace(0,2*math.pi,11)[:-1]]],W,'z',.1)]}
puff=unary_union([Point(x,y).buffer(r,quad_segs=5) for x,y,r in((0,0,.62),(-.62,-.12,.44),(.64,-.1,.46),(-.3,.38,.44),(.36,.36,.42),(0,-.34,.5))]); sh=unary_union([Point(x,y).buffer(r,quad_segs=4) for x,y,r in((-.42,-.3,.3),(.1,-.44,.3),(.56,-.26,.26))]).intersection(puff.buffer(-.1))
S['WaterPuff']=[sheet([list(puff.exterior.coords)[:-1]],W,'z')]+[sheet([list(g.exterior.coords)[:-1]],B,'z',.1) for g in getattr(sh,'geoms',[sh])]
# wind like in a cartoon: strokes of a brush, thick near the front, a long sharp tail, thin hairs beside them (limits of each: 1.2 wide, 10 high)
def brush(P,w,f=.36,n=34):
    """P: points of the way, w: greatest half width, f: where it is thickest"""
    P=np.array(P,float); u=np.linspace(0,1,len(P)); v=np.linspace(0,1,n); c=np.stack([np.interp(v,u,P[:,0]),np.interp(v,u,P[:,1])],1)
    for _ in range(12): c[1:-1]=(c[:-2]+2*c[1:-1]+c[2:])/4
    k=np.where(v<f,np.sin(v/f*math.pi/2)**1.25,np.maximum(np.cos((v-f)/(1-f)*math.pi/2),0)**1.35)*(1+.1*np.sin(v*17))
    return sheet(ribbon([tuple(q) for q in c],np.maximum(k,0)*w+.004),W,'z',t=.05)
S['GustA']=[brush([(-.35,5),(.12,2.6),(.3,0),(.05,-2.4),(-.3,-5)],.42),brush([(.62,3.4),(.86,1.4),(.8,-1),(.55,-3)],.11,.5),brush([(-.42,2.2),(-.3,.2),(-.42,-1.9)],.075,.5)]
S['GustB']=[brush([(.2,5),(-.25,3),(-.4,.6),(-.05,-2),(.45,-5)],.31,.45),brush([(.32,1.8),(.2,-.4),(.5,-3.2)],.1,.4)]
S['GustC']=[brush([(0,5),(.2,3.4),(.12,1.6),(-.05,.4)],.24,.4),brush([(-.12,.1),(-.3,-1.6),(-.22,-3.4),(.05,-5)],.34,.4),brush([(.5,1.2),(.42,-.6),(.52,-2.2)],.08,.5)]
import sys
def rivers():
    """void and cloud worlds have no sea: plates of water between the lands and the places where the rivers fall over the edge (first world, Roblox x,z)"""
    sys.argv=['world.py','x']; import world as w
    from shapely.affinity import scale
    from shapely.geometry import box
    C=scale(w.wg(w.CONT),1,-1,origin=(0,0)); W0=scale(w.WATER,1,-1,origin=(0,0)); W=W0.intersection(C).buffer(0); In=C.buffer(-.6); L=W.buffer(3); prepare(In); prepare(L); R=[]
    def cut(x,z,s):
        b=box(x,z,x+s,z+s)
        if not L.intersects(b): return
        if In.contains(b) and (s<=64): R.append([x,z,s,s]); return
        if s<=4: return
        for i in(0,1):
            for j in(0,1): cut(x+i*s/2,z+j*s/2,s/2)
    cut(-2048,-2048,4096)
    for k in(0,1):                                                                                # neighbours of one height become one plate
        o=1-k; R.sort(key=lambda r:(r[o],r[2+o],r[k])); out=[]
        for r in R:
            if out and out[-1][o]==r[o] and out[-1][2+o]==r[2+o] and out[-1][k]+out[-1][2+k]==r[k] and out[-1][2+k]<256: out[-1][2+k]+=r[2+k]
            else: out.append(r[:])
        R=out
    from shapely.ops import unary_union as U; print('rivers covered',round(W.intersection(U([box(x,z,x+a,z+b) for x,z,a,b in R])).area/W.area,3),'plates',len(R),'beyond the coast',round(U([box(x,z,x+a,z+b) for x,z,a,b in R]).difference(C).area,1))
    M=[]; e=C.exterior.intersection(W0.buffer(-1)); from shapely.ops import linemerge
    e=linemerge(e) if e.geom_type!='LineString' else e
    for g in getattr(e,'geoms',[e]):
        if g.length<20: continue
        a,b=g.coords[0],g.coords[-1]; x,z=(a[0]+b[0])/2,(a[1]+b[1])/2; l=math.dist(a,b); nx,nz=(b[1]-a[1])/l,-(b[0]-a[0])/l
        if nx*x+nz*z<0: nx,nz=-nx,-nz
        M.append([round(x,1),round(z,1),nx,nz,round(l,1)])
    return R,M
def spots(n):
    d=json.load(open(f'../game/data/World{n}.json')); edge_world=d['sea'] in('void','cloud'); mx,mz={1:(1,1),2:(-1,1),3:(1,-1),4:(-1,-1),5:(1,1)}[n]
    land=unary_union([Polygon([(v[i],v[i+1]),(v[i+2],v[i+3]),(v[i+4],v[i+5])]).buffer(.05) for _,_,_,v in d['floors'] for i in range(0,len(v),6)]).buffer(0); prepare(land)
    q=random.Random(n); flow,shore=[],[]; edge=land.boundary; prepare(edge); b=land.bounds; wet=None; o={}
    if edge_world:
        R,E=RIV; R=[[x if mx>0 else -x-w,z if mz>0 else -z-h,w,h] for x,z,w,h in R]; from shapely.geometry import box
        wet=unary_union([box(x,z,x+w,z+h) for x,z,w,h in R]); prepare(wet); o=dict(plates=R,ends=[[x*mx,z*mz,round(math.degrees(math.atan2(nx*mx,nz*mz)),1),l] for x,z,nx,nz,l in E])
    for x in np.arange(b[0]-60,b[2]+60,19):
        for z in np.arange(b[1]-60,b[3]+60,19):
            p=Point(x+q.uniform(-6,6),z+q.uniform(-6,6))
            if land.contains(p) or wet is not None and not wet.contains(p.buffer(10)): continue
            r=p.distance(edge)
            if r<10.5 or r>90: continue
            e=nearest_points(edge,p)[0]; nx,nz=(p.x-e.x)/r,(p.y-e.y)/r; tx,tz=-nz,nx            # along the nearest bank
            if tx*p.x+tz*p.y<0: tx,tz=-tx,-tz                                                       # away from the hub, to the sea
            if abs(tx*p.x+tz*p.y)<.35*math.hypot(p.x,p.y): tx,tz=(-p.y/math.hypot(p.x,p.y),p.x/math.hypot(p.x,p.y)) if (-p.y*tx+p.x*tz)>0 else (tx,tz)
            if all(not land.intersects(Point(p.x+tx*k,p.y+tz*k).buffer(9.3)) for k in(-9,-4.5,0,4.5,9)): flow.append([round(p.x,1),round(p.y,1),round(math.degrees(math.atan2(tx,tz)))])
    for g in getattr(edge,'geoms',[edge]):
        k=0
        while k<g.length:
            a,c=g.interpolate(k-3),g.interpolate(k+3); m=g.interpolate(k); k+=17+q.uniform(-3,3); tx,tz=c.x-a.x,c.y-a.y; l=math.hypot(tx,tz)
            if l<5.6: continue
            for s in(1,-1):
                nx,nz=-tz/l*s,tx/l*s
                if wet is not None and not wet.contains(Point(m.x+nx*9,m.y+nz*9).buffer(8)): continue
                if all(not land.intersects(Point(m.x+nx*r+tx/l*w,m.y+nz*r+tz/l*w).buffer(1.2)) for r,w in((9,0),(9,6),(9,-6),(2.6,5),(2.6,-5),(2.6,0))): shore.append([round(m.x,1),round(m.y,1),round(math.degrees(math.atan2(-nx,-nz)))])   # looks at the bank
    return dict(flow=flow,shore=shore,**o)
if __name__=='__main__':
    for k,v in S.items(): print(k,pack.save('Props/'+k,v,198000))
    RIV=rivers(); J={str(n):r for n in range(1,6) if (r:=spots(n))}; json.dump(J,open('../game/data/Waves.json','w'),separators=(',',':'))
    print({k:{a:len(b) for a,b in v.items()} for k,v in J.items()})
