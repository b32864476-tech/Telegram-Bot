"""python3 gear.py : what a mutation puts on a pet (assets/Props/Gear<Mutation>). Limbs: L, R wings, L2, R2 second pair, H halo, O1..O3 fly around the body.
A wing starts in 0,0,0 and grows to +x (R) or -x (L), about 1 unit long; z is its thickness. The colours are final, the game does not change them."""
import math,random,numpy as np,pack
S,C=math.sin,math.cos
def lin(h): h=h.lstrip('#'); return np.array([(int(h[i:i+2],16)/255)**2.2 for i in(0,2,4)])
def mix(a,b,k): a,b=lin(a)**(1/2.2),lin(b)**(1/2.2); return (a+(b-a)*k)**2.2
class G:
    def __init__(s): s.L={}
    def tri(s,l,a,b,c,mid,col):
        a,b,c,mid=(np.asarray(v,float) for v in(a,b,c,mid)); t=[a,b,c] if np.dot(np.cross(b-a,c-a),(a+b+c)/3-mid)>0 else [a,c,b]
        T,K=s.L.setdefault(l,([],[])); T.append(t); K.append(col if isinstance(col,np.ndarray) else lin(col))
    def fan(s,l,P,top,col,mid): # closed ring of points -> one tip
        for i in range(len(P)): s.tri(l,P[i],P[(i+1)%len(P)],top,mid,col[i%len(col)] if isinstance(col,list) else col)
    def feather(s,l,p,a,n,w,t,col,tip=None,z=0): # flat blade with a ridge on both sides, direction a in the plane of the wing
        d,q=np.array([C(a),S(a),0]),np.array([-S(a),C(a),0]); p=np.array([p[0],p[1],z]); m=p+d*n*.5
        O=[p,p+d*n*.22+q*w*.42,p+d*n*.62+q*w*.5,p+d*n*.88+q*w*.33,p+d*n,p+d*n*.84-q*w*.36,p+d*n*.55-q*w*.5,p+d*n*.2-q*w*.4]
        for z1 in(-t,t):
            R=[p+d*n*.25+[0,0,z1],p+d*n*.72+[0,0,z1]]
            for i in range(8):
                j=(i+1)%8; near=lambda k:0 if k in(0,1,7) else 1; f=1. if i<4 else .86; c=(lin(tip) if tip and i in(3,4) else lin(col))*f; a1,b1=near(i),near(j)
                s.tri(l,O[i],O[j],R[a1 if a1==b1 else 0],m,c)
                if a1!=b1: s.tri(l,O[j] if a1==0 else O[i],R[0],R[1],m,c)
    def gem(s,l,p,d,n,r,cols,k=5,low=.22): # long crystal: a short tip behind, a long one in front
        p,d=np.asarray(p,float),np.asarray(d,float); d=d/np.linalg.norm(d); u=np.cross(d,[0,0,1.]) ; u=u/np.linalg.norm(u); v=np.cross(d,u); m=p+d*n*.4
        a=[p+d*n*low+(u*C(q)+v*S(q)*.7)*r for q in np.arange(k)*2*math.pi/k]; b=[p+d*n*.68+(u*C(q)+v*S(q)*.7)*r*.86 for q in np.arange(k)*2*math.pi/k]; c=[mix(cols[0],cols[1],((i*2)%k)/(k-1)) for i in range(k)]
        s.fan(l,a,p,[x*.7 for x in c],m); s.fan(l,b,p+d*n,[np.minimum(x*1.25,1) for x in c],m)
        for i in range(k): j=(i+1)%k; s.tri(l,a[i],a[j],b[j],m,c[i]); s.tri(l,a[i],b[j],b[i],m,c[i])
    def slab(s,l,P,t,col,z=0,edge=None): # flat outline (any shape) with thickness
        from shapely.geometry import Polygon
        from shapely.ops import triangulate
        import shapely
        g=Polygon(P); D=[x for x in shapely.constrained_delaunay_triangles(g).geoms] if hasattr(shapely,'constrained_delaunay_triangles') else [x for x in triangulate(g) if g.contains(x.representative_point())]
        f=col if callable(col) else (lambda x,y:lin(col))
        for x in D:
            q=[np.array(v) for v in list(x.exterior.coords)[:3]]; c=sum(q)/3
            for z1 in(-t,t): s.tri(l,*[(v[0],v[1],z+z1) for v in q],(c[0],c[1],z),f(*c))
        P=list(g.exterior.coords)[:-1]; ccw=g.exterior.is_ccw
        for i in range(len(P)):
            a,b=np.array(P[i]),np.array(P[(i+1)%len(P)]); n=np.array([(b-a)[1],-(b-a)[0]])*(1 if ccw else -1); m=(a+b)/2-n/max(np.linalg.norm(n),1e-6)*.01; c=lin(edge) if edge else f(*((a+b)/2))*.8
            A,B=[(*a,z-t),(*a,z+t)],[(*b,z-t),(*b,z+t)]; s.tri(l,A[0],B[0],B[1],(*m,z),c); s.tri(l,A[0],B[1],A[1],(*m,z),c)
    def rod(s,l,P,r,col,k=5): # tapered tube through points; r: list
        P=[np.asarray(p,float) for p in P]; R=[]
        for i,p in enumerate(P):
            d=P[min(i+1,len(P)-1)]-P[max(i-1,0)]; d/=np.linalg.norm(d); u=np.cross(d,[0,0,1.]); u=np.array([1.,0,0]) if np.linalg.norm(u)<.01 else u/np.linalg.norm(u); v=np.cross(d,u); R.append([p+(u*C(q)+v*S(q))*r[i] for q in np.arange(k)*2*math.pi/k])
        for i in range(len(P)-1):
            for a in range(k): b=(a+1)%k; m=(P[i]+P[i+1])/2; s.tri(l,R[i][a],R[i][b],R[i+1][b],m,col); s.tri(l,R[i][a],R[i+1][b],R[i+1][a],m,col)
        s.fan(l,R[0],P[0]-(P[1]-P[0])*.02,col,P[1]); s.fan(l,R[-1],P[-1]+(P[-1]-P[-2])*.02,col,P[-2])
    def ring(s,l,c,R,r,col,n=20,k=6,sx=1): # lies flat (axis y)
        c=np.asarray(c,float); p=lambda i,j:c+[C(2*math.pi*i/n)*(R+r*C(2*math.pi*j/k)),r*S(2*math.pi*j/k),S(2*math.pi*i/n)*(R+r*C(2*math.pi*j/k))]
        for i in range(n):
            m=c+[C(2*math.pi*(i+.5)/n)*R,0,S(2*math.pi*(i+.5)/n)*R]
            for j in range(k): s.tri(l,p(i,j),p(i+1,j),p(i+1,j+1),m,col); s.tri(l,p(i,j),p(i+1,j+1),p(i,j+1),m,col)
    def ball(s,l,c,r,col,n=8,k=5,sq=1.):
        c=np.asarray(c,float); p=lambda i,j:c+np.array([S(math.pi*j/k)*C(2*math.pi*i/n),C(math.pi*j/k)*sq,S(math.pi*j/k)*S(2*math.pi*i/n)])*r
        for j in range(k):
            f=col if isinstance(col,np.ndarray) else mix(col[0],col[1],j/(k-1))
            for i in range(n):
                if j<k-1: s.tri(l,p(i,j),p(i+1,j+1),p(i,j+1),c,f)
                if j>0: s.tri(l,p(i,j),p(i+1,j),p(i+1,j+1),c,f)
    def both(s,fr='R',to='L'): # the other wing is the mirror picture
        for l in [x for x in s.L if x.endswith('@'+fr)]:
            T,K=s.L[l]; s.L[l[:-len(fr)]+to]=([[np.array(v)*[-1,1,1] for v in(t[0],t[2],t[1])] for t in T],list(K))
    def save(s,n):
        out=[]
        for l,(T,K) in s.L.items():
            T,K=np.array(T,float),np.array(K,float)
            if l.startswith('Neon'): K[:]=K.max(0)
            out.append((l,T,K))
        print('Gear'+n,*pack.save('Props/Gear'+n,out))
def arc(P,n): # Catmull-Rom
    P=[np.asarray(p,float) for p in P]; P=[2*P[0]-P[1],*P,2*P[-1]-P[-2]]; o=[]
    for i in range(1,len(P)-2):
        for k in range(n): t=k/n; a,b,c,d=P[i-1:i+3]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o+[P[-2]]
def star(R,r,n=5,a=0): return [((R if i%2==0 else r)*S(a+math.pi*i/n),(R if i%2==0 else r)*C(a+math.pi*i/n)) for i in range(2*n)]
def orbit(f):
    for i in(1,2,3): f(i,f'Body@O{i}')

def silver():
    g=G()
    def f(i,l):
        r=.11-.017*i; P=star(r,r*.48)
        for z in(-1,1):
            for k in range(10): g.tri(l,(*P[k],0),(*P[(k+1)%10],0),(0,0,z*r*.42),(0,0,0),['#f6faff','#c3cfe6'][k%2])
    orbit(f); g.save('Silver')
def candy():
    g=G(); H=[(.0,-.13),(.075,-.055),(.13,.02),(.13,.075),(.09,.115),(.045,.11),(0,.07),(-.045,.11),(-.09,.115),(-.13,.075),(-.13,.02),(-.075,-.055)]
    def f(i,l):
        c=[('#ff5fb4','#ff9ad2'),('#5fd4ff','#a8ecff'),('#ffd84f','#fff0a0')][i-1]
        if i==1: g.slab(l,H,.05,c[0],edge=c[1])
        else: # a wrapped sweet: ball and two paper fans
            g.ball(l,(0,0,0),.09,(c[1],c[0]))
            for s in(-1,1): g.fan(l,[(s*.2,.075,0),(s*.2,.0,.05),(s*.2,-.075,0),(s*.2,0,-.05)],(s*.075,0,0),'#ffffff',(s*.15,0,0)); g.fan(l,[(s*.2,.075,0),(s*.2,.0,.05),(s*.2,-.075,0),(s*.2,0,-.05)],(s*.17,0,0),c[0],(s*.4,0,0))
    orbit(f)
    for T,K in g.L.values(): T[:]=[[v*.72 for v in t] for t in T]
    g.save('Candy')
def toxic():
    g=G(); P=[(-.42,0),(.42,0)]
    def f(i,l):
        r=[.115,.085,.1][i-1]; g.ball(l,(0,0,0),r,('#dcff6a','#3cc82a'),9,6); g.fan(l,[(C(q)*r*.62,r*.72,S(q)*r*.62) for q in np.arange(7)*2*math.pi/7],(0,r*1.9,0),'#c8ff4a',(0,0,0)) # a drop
        g.ball('Neon@O%d'%i,(r*.45,r*.35,-r*.72),r*.2,lin('#f4ffc0'),6,4)
    orbit(f); g.save('Toxic')
def crystals(n,a,b,arm,spec):
    g=G(); g.rod('Body@R',[(-.06,-.04,0),(.16,.12,0),(.36,.22,0)],[.07,.06,.035],arm)
    for p,q,l,r in spec: q=math.radians(q); g.gem('Body@R',(*p,0),(C(q),S(q),.0),l,r,(a,b))
    g.both(); return g
def frozen():
    g=crystals('Frozen','#c8f4ff','#2f9dff','#1f78e8',[((.02,.02),86,.52,.075),((.12,.1),64,.78,.085),((.22,.16),42,.86,.085),((.3,.18),18,.72,.075),((.3,.14),-8,.5,.065),((.2,.06),-34,.34,.055)])
    g.save('Frozen')
def ruby():
    g=crystals('Ruby','#ff5f96','#d00a44','#8a0a30',[((.0,.02),98,.4,.08),((.1,.1),72,.66,.105),((.2,.17),46,.9,.12),((.3,.2),20,.8,.105),((.28,.12),-6,.56,.085)])
    for p,q,l in(((.13,.13,-.05),60,.3),((.24,.2,-.05),34,.36),((.3,.2,-.04),8,.3)): q=math.radians(q); g.gem('Body@R',p,(C(q),S(q),-.12),l,.06,('#ffd0e0','#ff8fb4'))
    g.both(); g.save('Ruby')
def magma():
    g=G(); W=(.42,.42); tips=[(1.04,.62),(1.0,.12),(.72,-.2),(.4,-.26)]; root=(0,-.12)
    for i in range(4): # skin between the fingers, hollow at the lower edge, darker near the bones
        a=np.array(tips[i]); b=np.array(tips[i+1]) if i<3 else np.array(root); w=np.array(W) if i<3 else np.array((.1,.12)); m=(a+b)/2+(np.array((.36,.2))-(a+b)/2)*.3
        E=[a*(1-t)**2+m*2*t*(1-t)+b*t*t for t in np.linspace(0,1,5)]
        for k in range(4):
            t=(k+.5)/4; f=lambda q:mix('#ff8a1a','#c81e0c',min(1,q)); o=np.array(W); e0,e1=E[k],E[k+1]; h0,h1=o+(e0-o)*.5,o+(e1-o)*.5
            for z in(-1,1):
                M=lambda v,d=.012:(v[0],v[1],z*d)
                for A,q in(((o,h0,h1),.95),((h0,e0,e1),.12),((h0,e1,h1),.3)): g.tri('Body@R',*[M(v) for v in A],((A[0]+A[1]+A[2])[0]/3,(A[0]+A[1]+A[2])[1]/3,0),f(q+.18*(k%2)))
    g.slab('Body@R',[root,(.0,.05),W,(.4,-.26)],.012,'#c81e0c')
    g.rod('Body@R',[(-.05,-.05,0),(.2,.26,0),(*W,0)],[.06,.05,.045],'#4a1612'); g.gem('Body@R',(.4,.4,0),(-.15,1,0),.26,.045,('#ffd24a','#ff9a1a'),4)
    for x,y in tips: g.rod('Body@R',[(*W,0),((W[0]+x)/2,(W[1]+y)/2+.04,0),(x,y,0)],[.036,.026,.008],'#5a1a14')
    for (x,y),k in zip(tips,(.55,.55,.5,.5)): g.rod('Neon@R',[(W[0]+(x-W[0])*.12,W[1]+(y-W[1])*.12+.012,-.034),(W[0]+(x-W[0])*k,W[1]+(y-W[1])*k+.035,-.026)],[.012,.006],lin('#ffb020'),4)
    g.both(); g.save('Magma')
def electric():
    g=G()
    def bolt(l,p,a,n,w,col,z,t):
        a=math.radians(a); P=[(0,-.35),(.42,-.5),(.36,-.12),(.72,-.3),(.66,-.02),(1,.05),(.52,.36),(.58,.08),(.2,.3),(.26,.12),(0,.35)]; P=[(p[0]+C(a)*x*n-S(a)*y*w,p[1]+S(a)*x*n+C(a)*y*w) for x,y in P]; g.slab(l,P,t,col,z,'#ff9d0a' if col=='#ffe22e' else None)
    for p,a,n,w in(((.0,.04),84,.6,.17),((.08,.1),56,.95,.21),((.14,.08),28,1.02,.21),((.14,.02),0,.78,.18),((.08,-.04),-28,.5,.15)): bolt('Body@R',p,a,n,w,'#ffe22e',0,.03); bolt('Neon@R',(p[0]+.06*C(math.radians(a)),p[1]+.06*S(math.radians(a))),a,n*.78,w*.42,'#7fe4ff',0,.036)
    g.both(); g.save('Electric')
def galaxy():
    """a small spiral galaxy that turns above the head (limb H) and a ringed planet, a comet and a moon that travel around the body"""
    g=G(); q=random.Random(7); n=15
    def arm(l,a0,r0,r1,turn,w,h,c0,c1,n=n): # a bent blade: thick near the core, sharp at its end, with a ridge
        P=[]
        for i in range(n+1):
            k=i/n; a=a0+turn*k; r=r0+(r1-r0)*k**.85; b=w*(1-k)**.75*(.55+.9*k**.4)+.002; P.append((np.array([C(a)*(r+b),0,S(a)*(r+b)]),np.array([C(a)*max(r-b,.01),0,S(a)*max(r-b,.01)]),np.array([C(a)*r,h*(1-k)**.7+.004,S(a)*r]),k))
        for i in range(n):
            A,B=P[i],P[i+1]; m=(A[2]+B[2])*[.5,0,.5]
            for s in(1,-1):
                f=np.array([1,s,1])
                for e,z in((0,1.),(1,.86)):
                    c=mix(c0,c1,A[3])*z; g.tri(l,A[e],B[e],B[2]*f,m,c); g.tri(l,A[e],B[2]*f,A[2]*f,m,c)
    for i in range(2): arm('Body@H',i*math.pi,.06,.56,3.5,.12,.07,'#ffc2f8','#b478ff',20)
    for i in range(2): arm('Neon@H',i*math.pi+1.25,.1,.45,2.7,.034,.03,'#e4fbff','#e4fbff',16)
    g.ball('Neon@H',(0,0,0),.115,lin('#fff3c4'),10,6,.8)
    for k in range(12): # stars rest above the arms
        a=q.uniform(0,6.28); r=q.uniform(.24,.56); s=q.choice((.03,.04,.055)); P=star(s,s*.36,4,q.random()); y0=q.choice((-1,1))*q.uniform(.06,.1); o=np.array([C(a)*r,y0,S(a)*r])
        for y in(-1,1):
            for i in range(8): u,v=P[i],P[(i+1)%8]; g.tri('Neon@H',o+[u[0],0,u[1]],o+[v[0],0,v[1]],o+[0,y*s*.45,0],o,'#e4fbff')
    # a planet with bands and a ring
    g.ball('Body@O1',(0,0,0),.125,('#9af0ff','#2a6cff'),12,8)
    for r,w,c in((.19,.022,'#ffd0f8'),(.235,.014,'#c08cff')):
        g.ring('Body@O1',(0,0,0),r,w,c,20,4)
    # a comet: a bright head, five sharp tails
    g.ball('Neon@O2',(0,0,.02),.07,lin('#dffaff'),9,6)
    for x,y,l,r,c in((0,0,.42,.062,'#7ad8ff'),(.03,.028,.3,.034,'#c79bff'),(-.034,.02,.32,.034,'#ff9af0'),(.012,-.036,.27,.032,'#8a7cff')):
        g.fan('Body@O2',[(x+C(a)*r,y+S(a)*r,0) for a in np.arange(6)*math.pi/3],(x*1.7,y*1.7,-l),[c,c],(x,y,-l*.3)); g.fan('Body@O2',[(x+C(a)*r,y+S(a)*r,0) for a in np.arange(6)*math.pi/3],(x,y,.03),c,(x,y,-.1))
    # a moon with craters
    g.ball('Body@O3',(0,0,0),.1,('#ffe6a0','#ff8a4a'),10,7)
    for a,b in((.4,.5),(2.3,-.3),(4.2,.2),(5.3,-.7)): d=np.array([C(a)*C(b),S(b),S(a)*C(b)]); u=np.cross(d,[0,1,0]); u/=np.linalg.norm(u); v=np.cross(d,u); g.fan('Body@O3',[d*.094+(u*C(k)+v*S(k))*.034 for k in np.arange(7)*2*math.pi/7],d*.106,'#e06a34',(0,0,0))
    orbit(lambda i,l:None); g.save('Galaxy')
def divine():
    g=G(); A=arc([(-.05,-.06,0),(.12,.2,0),(.4,.4,0),(.72,.42,0)],5); at=lambda k:A[min(int(k*(len(A)-1)+.5),len(A)-1)]
    n=9
    for i in range(n): k=i/(n-1); p=at(.12+.88*k); g.feather('Body@R',p,math.radians(-78+118*k**1.15),(.42+.36*k**.8),.17,.022,'#ffffff','#ffc93a',z=.012*(i%2)) # long feathers
    for i in range(8): k=i/7; p=at(.08+.86*k); g.feather('Body@R',p,math.radians(-74+104*k**1.15),.24+.2*k,.14,.03,'#fff8e2','#ffdc78',z=-.03 if i%2 else -.022)
    for i in range(7): k=i/6; p=at(.05+.85*k); g.feather('Body@R',p,math.radians(-70+96*k),.15+.1*k,.12,.034,'#ffffff',z=-.05)
    g.rod('Body@R',[(*a[:2],-.035) for a in A[::2]]+[(.78,.43,-.035)],[.05]*3+[.045]*3+[.036]*3 if 0 else [.055-.004*i for i in range(len(A[::2])+1)],'#ffcf4a',6)
    g.both()
    for a,b in(('R','R2'),('L','L2')): T,K=g.L['Body@'+a]; g.L['Body@'+b]=([[np.array(v)*.62 for v in t] for t in T],list(K))
    g.ring('Body@H',(0,0,0),.34,.045,'#ffcf3a',22,6); g.ring('Neon@H',(0,0,0),.34,.026,lin('#fff0b0'),22,4) if 0 else None
    for q in range(8): a=q*math.pi/4; d=np.array([C(a),0,S(a)]); g.gem('Body@H',d*.375,(C(a),.12,S(a)),.17 if q%2==0 else .11,.03,('#fff2b4','#ffc62e'),4)
    g.ring('Neon@H',(0,.035,0),.33,.02,lin('#fff6d2'),22,4)
    g.save('Divine')
if __name__=='__main__':
    for f in(silver,candy,toxic,frozen,ruby,magma,electric,galaxy,divine): f()
