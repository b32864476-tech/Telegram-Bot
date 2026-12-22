"""Map QA on final coordinates. audit(PR, FL, WATER, scatter_from) -> (bad list, indexes of scattered props to drop)"""
import math,numpy as np
from shapely.geometry import Point,Polygon
from shapely.affinity import rotate,translate
from shapely.strtree import STRtree
import props
_R={}
def shape(n):
    """footprint near the ground, full footprint, height - measured on the real mesh"""
    if n not in _R:
        m=props.PROPS[n](); V=np.concatenate([t.reshape(-1,3) for k in('Body','Neon') for t,_ in m.L[k]]); h=V[:,2].max(); low=V[V[:,2]<max(1.5,.12*h)]; low=low if len(low)>2 else V
        from shapely.geometry import MultiPoint
        _R[n]=(MultiPoint(low[:,:2]).convex_hull,MultiPoint(V[:,:2]).convex_hull,h)
    return _R[n]
def place(g,x,y,a,s):
    from shapely.affinity import scale; return translate(rotate(scale(g,s[0],s[1],origin=(0,0)),a,origin=(0,0)),x,y)
SKIP={'Cloud','Sun','Lily','Waterfall','LavaFall','Boat','Dock','Bridge','RopeBridge','Hoop','ObbyPad','ObbyPadBlue'}   # float, hang or cross water on purpose
MOUNT=lambda n:n.startswith('Mount')
def audit(PR,FL,WATER,first):
    from shapely.ops import unary_union
    WATER=WATER.difference(unary_union([f[1] for f in FL])); bad=[];drop=set();who=set(); F=[(p,t,z) for z,p,t,_,_ in FL]; T=STRtree([p for p,_,_ in F])
    def floor(x,y): i=[k for k in T.query(Point(x,y)) if F[k][0].covers(Point(x,y))]; return max((F[k][1] for k in i),default=None)
    G=[]
    for i,(n,x,y,z,a,s) in enumerate(PR):
        lo,full,h=shape(n); s=s if isinstance(s,tuple) else (s,)*3; G.append((n,place(lo,x,y,a,s),place(full,x,y,a,s),z,z+h*s[2]))
    def say(i,why):
        if i>=first: drop.add(i)
        else: who.add(i); bad.append(f'{PR[i][0]} at {PR[i][1]:.0f},{PR[i][2]:.0f},{PR[i][3]:.0f}: {why}')
    corr=[]
    for i,(n,x,y,z,a,s) in enumerate(PR):
        _,lo,full,z0,z1=G[i]; R=lambda u,w:(x+u*math.cos(math.radians(a))-w*math.sin(math.radians(a)),y+u*math.sin(math.radians(a))+w*math.cos(math.radians(a)))
        if n=='Stairs':
            run=20*s[1]; top=z+10*s[2]
            for u in(-11*s[0],0,11*s[0]):
                f=floor(*R(u,-run-1)); (f is None or abs(f-z)>.3) and bad.append(f'Stairs {x:.0f},{y:.0f}: foot over {f}, needs {z:.1f}')
                f=floor(*R(u,1.0)); (f is None or abs(f-top)>.3) and bad.append(f'Stairs {x:.0f},{y:.0f}: top at {f}, needs {top:.1f}')
            corr.append((i,Polygon([R(-12*s[0],8),R(12*s[0],8),R(12*s[0],-run-12),R(-12*s[0],-run-12)]),z,top+8)); continue
        if n in SKIP: continue
        if not MOUNT(n) and n not in('Player',) and not(n[:3]=='Egg' and n!='EggShop'):
            pts=list(lo.exterior.coords)[::2]+[(x,y)]; hs=[floor(*p) for p in pts]
            stand=[h for h in hs if h is not None and abs(h-z)<.8]
            if len(stand)<len(pts)*(.999 if not n.startswith('Cave') else .8) and not any(j!=i and G[j][0][:5] in('Stand','Pedes') and G[j][1].covers(Point(x,y)) for j in range(len(G))): say(i,f'stands partly over nothing ({sum(h is None or h<z-.8 for h in hs)} of {len(pts)} points)')
        for k in T.query(full):   # walls: a higher floor block that the body cuts into
            p,t,zn=F[k]
            if t>z0+1 and p.intersection(full).area>.6 and not MOUNT(n): say(i,f'inside the wall of {zn} level {t:.0f}'); break
        if WATER.intersects(lo) and not MOUNT(n) and n!='WaterWheel': say(i,'stands in water')
    for q,poly,a,b in corr:
        for i,g in enumerate(G):
            if i!=q and g[0] not in SKIP and g[2].intersects(poly) and g[3]<b and g[4]>a+.5 and g[0]!='Stairs': say(i,'blocks stairs')
    TT=STRtree([g[2] for g in G])
    for i,g in enumerate(G):
        if g[0] in SKIP or MOUNT(g[0]) or g[0]=='Stairs': continue
        for j in TT.query(g[2]):
            o=G[j]
            if j>=i or j in drop or i in drop or o[0] in SKIP and o[0] not in('Bridge','RopeBridge','Dock'): continue
            if o[3]<g[4]-.2 and g[3]<o[4]-.2 and o[2].intersection(g[2]).area>.35*min(o[2].area,g[2].area,60)*.2:
                inside={o[0][:4],g[0][:4]}
                if g[0][:3]=='Egg' and o[0][:5]=='Pedes' or o[0][:3]=='Egg' and g[0][:5]=='Pedes': continue
                if 'Cave' in inside and 'Ches' in inside: continue
                if o[1].intersects(g[1]) or MOUNT(o[0]) or o[2].intersection(g[2]).area>.18*min(o[2].area,g[2].area): say(max(i,j),f'collides with {(o if j<i else g)[0]}')
    return bad,drop,who

def settle(PR,FL,WATER,first,rounds=4):
    """hand-placed props that break a rule are moved to the nearest free flat spot; the rest of the audit then runs again"""
    moved=[]
    for _ in range(rounds):
        bad,drop,who=audit(PR,FL,WATER,first)
        if not who: break
        for i in who:
            n,x,y,z,a,s=PR[i]; best=None; near=[p for j,p in enumerate(PR) if j!=i and math.hypot(p[1]-x,p[2]-y)<330 and j not in drop]
            for r in range(6,150,7):
                for q in range(0,360,24):
                    u,v=x+r*math.cos(math.radians(q)),y+r*math.sin(math.radians(q)); hs=[t for zn,p,t,_,_ in FL if p.contains(Point(u,v))]
                    if not hs: continue
                    c=(n,u,v,max(hs)+(z-round(z) if n.startswith('Cave') else 0),a,s); b,_,w=audit(near+[c],FL,WATER,10**9)
                    if len(near) not in w: best=c; break
                if best: break
            if best: moved.append((n,round(math.hypot(best[1]-x,best[2]-y)))); PR[i]=best
    return moved
