"""Block style of the map: trees, bushes, rocks and mountains out of studded slabs, like a big building set. Replaces the round shapes, keeps names and footprints."""
import math,random,numpy as np
from props import M,C,S,hexc,W_,W2,ST,ST2,IR,GO
AX=((1,2),(2,0),(0,1))
def vox(m,cells,s,o=(0,0,0),var=.05,neon=False,seed=1):
    """cells {(i,j,k): colour} -> outer faces only, equal neighbours joined. s = cell size (x,y,z), o = centre of cell 0,0,0"""
    s,o=np.array(s,float),np.array(o,float); rnd=random.Random(seed); mp={}; T=[];K=[]
    for ax in range(3):
        u,v=AX[ax]
        for d in(-1,1):
            L={}
            for p,c in cells.items():
                n=list(p); n[ax]+=d
                if tuple(n) not in cells: L.setdefault(p[ax],{})[(p[u],p[v])]=c
            for w,F in L.items():
                while F:
                    (a,b),c=min(F.items()); a1=a
                    while F.get((a1+1,b))==c: a1+=1
                    b1=b
                    while all(F.get((q,b1+1))==c for q in range(a,a1+1)): b1+=1
                    for q in range(a,a1+1):
                        for r in range(b,b1+1): del F[(q,r)]
                    P=np.zeros((4,3)); P[:,ax]=w+.5*d
                    for i,(x,y) in enumerate(((a-.5,b-.5),(a1+.5,b-.5),(a1+.5,b1+.5),(a-.5,b1+.5))): P[i,u],P[i,v]=x,y
                    P=P*s+o; P=P if d>0 else P[::-1]; T+=[[P[0],P[1],P[2]],[P[0],P[2],P[3]]]
                    k=hexc(c)*(1 if neon else mp.setdefault((c,ax,w),1+rnd.uniform(-var,var)))*(1 if ax==2 and d>0 else .9 if ax==2 else .93); K+=[k,k]
    m.tri('Neon' if neon else 'Body',np.array(T),np.array(K))
    if neon: return m
    left=dict.fromkeys(cells)                              # collisions: the same cells as a few big boxes
    while left:
        a=min(left,key=lambda p:(p[2],p[0],p[1])); b=list(a); full=lambda lo,hi:all((i,j,k) in left for i in range(lo[0],hi[0]+1) for j in range(lo[1],hi[1]+1) for k in range(lo[2],hi[2]+1))
        for q in(0,1,2):
            while True:
                n=list(b); n[q]+=1
                if not full(a,n): break
                b=n
        for i in range(a[0],b[0]+1):
            for j in range(a[1],b[1]+1):
                for k in range(a[2],b[2]+1): del left[(i,j,k)]
        lo,hi=(np.array(a)-.5)*s+o,(np.array(b)+.5)*s+o; m.prims.append((('box',(lo+hi)/2,hi-lo,np.eye(3)),np.array([lo,hi]),'')); m.solid.append((lo,hi))
    return m
def disc(c,x,y,k,r,col,sq=1.,h=1):
    R=int(r+2)
    for i in range(-R,R+1):
        for j in range(-R,R+1):
            if (i/sq)**2+(j*sq)**2<=r*r+.3:
                for q in range(h): c[(x+i,y+j,k+q)]=col
def blob(c,x,y,k,radii,cols): [disc(c,x,y,k+i,r,cols[i%len(cols)]) for i,r in enumerate(radii)]
def branch(c,p,q,w,col):                                   # blocky branch
    p,q=np.array(p,float),np.array(q,float); n=int(np.abs(q-p).max()*2)+1
    for t in np.linspace(0,1,n):
        a=np.round(p+(q-p)*t).astype(int)
        for i in range(w):
            for j in range(w): c[(a[0]+i-(w>1),a[1]+j-(w>1),a[2])]=col
BARK=('#7a4426','#6b3a1f')
def trunk(c,h,w=2,cols=BARK,foot=True):
    for k in range(h):
        for i in range(w):
            for j in range(w): c[(i-w//2,j-w//2,k)]=cols[k//2%2]
    if foot:
        for i,j in((-w//2-1,0),(w-w//2,-1),(0,w-w//2),(-1,-w//2-1)): c[(i,j,0)]=cols[1]
def oak(a='#35b53a',b='#2a9d33',bark=BARK,scale=1.):
    m=M(); c={}; trunk(c,7,2,bark); branch(c,(1,0,5),(4,1,8),1,bark[0]); branch(c,(-1,-1,5),(-4,-2,8),1,bark[0]); L={}
    blob(L,0,0,9,(4.3,5.4,5.4,4.3,2.6),(b,a)); blob(L,4,1,8,(2.3,3.3,3.2,2),(a,b)); blob(L,-4,-2,8,(2.5,3.3,3.1,2),(a,b)); vox(m,{p:v for p,v in c.items() if p not in L},(1.15,1.15,1.15),(.5,.5,.55)); return vox(m,L,(1.15,1.15,1.15),(.5,.5,.55),seed=3)
def pine(a='#1f9440',b='#187a38',tip=None,lights=None,star=None):
    m=M(); c={}; trunk(c,3); L={}; k=3
    for r in(5.4,4.3,3.2,2.):
        for q in range(3): disc(L,0,0,k,max(r-q*.95,.5),(tip if tip and q>0 else a if (k+q)%2 else b)); k+=1
    L[(0,0,k)]=tip or a; vox(m,{p:v for p,v in c.items() if p not in L},(1.1,1.1,1.25),(.5,.5,.6)); vox(m,L,(1.1,1.1,1.25),(.0,.0,.6),seed=5)
    if lights:
        q=0
        for i,r in enumerate((5.6,4.5,3.4)):
            for a_ in range(i*20,360+i*20,60 if i<2 else 90): m.box((C(a_)*r*1.12,S(a_)*r*1.12,4.4+i*3.75),(.62,.62,.62),lights[q%len(lights)],(0,0,a_),neon=True,ink=0); m.prims.pop(); q+=1
    if star: m.gem((0,0,k*1.25+.6),(0,0,1),2.6,1.1,star,4); m.gem((0,0,k*1.25+1.6),(1,0,0),1.7,.6,star,4); m.gem((0,0,k*1.25+1.6),(-1,0,0),1.7,.6,star,4)
    return m
def round_tree(a,b,bark=('#e9dcc8','#d6c4a8'),dots=None):   # tall crown, straight trunk
    m=M(); c={}; trunk(c,5,2,bark); L={}; blob(L,0,0,5,(2.6,3.9,4.6,4.6,4.6,3.9,2.7,1.5),(a,b)); vox(m,{p:v for p,v in c.items() if p not in L},(1.15,1.15,1.2),(.5,.5,.6)); vox(m,L,(1.15,1.15,1.2),(.0,.0,.6),seed=2)
    if dots:
        for i,a_ in enumerate(range(0,360,51)): z=(7.4,10,12.2)[i%3]; r=(5.1,5.3,4.5)[i%3]; m.box((C(a_)*r,S(a_)*r,z),(.8,.8,.8),dots,(0,0,a_),neon=True,ink=0); m.prims.pop()
    return m
def cube_tree(): return round_tree('#b8409c','#9c3288',BARK)
def palm():
    m=M(); c={}; x=0
    for k in range(13):
        x=int((k/12)**1.7*3.4)
        for i in(0,1):
            for j in(0,1): c[(x+i,j,k)]=('#a8743a','#8f5f2c')[k//2%2]
    L={}; X=x; g=('#35b53a','#2a9d33')
    for n,(dx,dy) in enumerate(((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,1),(1,-1),(-1,-1))):
        l=6 if dx*dy==0 else 4
        for t in range(l+1):
            z=13+(1 if 0<t<l*.55 else 0)-(1 if t>l*.75 else 0)-(1 if t>=l else 0)
            for w in((0,1) if t<l else (0,)): L[(X+dx*t+(w if dx==0 else 0),dy*t+(w if dy==0 else 0),z)]=g[n%2]; dx*dy and L.__setitem__((X+dx*t+w,dy*t,z),g[n%2])
    for i in(0,1):
        for j in(0,1): L[(X+i,j,13)]=g[0]
    vox(m,c,(1.15,1.15,1.15),(-.5,-.5,.57)); vox(m,{p:v for p,v in L.items() if p not in c},(1.15,1.15,1.15),(-.5,-.5,.57)); [m.box((X*1.15+a,b,14),(1.1,1.1,1.1),'#6b3a1a',bev=.1) for a,b in((1.3,.1),(-1.2,.1),(0,1.4))]; return m
def dead(bark=('#4a3030','#3a2426'),glow='#ff6a14',leaf=None):
    m=M(); c={}; trunk(c,8,2,bark); branch(c,(0,0,6),(3,1,10),1,bark[0]); branch(c,(-1,0,5),(-4,1,9),1,bark[1]); branch(c,(3,1,10),(3,3,12),1,bark[0]); branch(c,(0,0,8),(0,-1,11),1,bark[1]); branch(c,(-4,1,9),(-5,0,11),1,bark[1]); vox(m,c,(1.1,1.1,1.1),(.5,.5,.55))
    if leaf:
        L={}; blob(L,0,-1,11,(2.6,3.2,2.4,1.2),leaf); blob(L,4,2,10,(1.6,2.3,1.5),leaf); blob(L,-4,1,10,(1.8,2.3,1.4),leaf); vox(m,{p:v for p,v in L.items() if p not in c},(1.1,1.1,1.1),(.5,.5,.55))
    for x,y,z in((3,3,13),(-5,0,12)) if not leaf else (): m.box((x*1.1+.5,y*1.1+.5,z*1.1+.55),(1,1,1),glow,neon=True,ink=0)
    return m
def mushroom():
    m=M(); c={}; trunk(c,6,2,('#efe4d2','#dccdb4'),False); L={}; blob(L,0,0,6,(4.4,4.4,3.3,2),('#c33ad8','#aa2cc0')); vox(m,c,(1.15,1.15,1.15),(.5,.5,.57)); vox(m,L,(1.15,1.15,1.15),(0,0,.57)); [m.box((C(a)*r,S(a)*r,z),(1.3,1.3,.7),'#fff4ff',(0,0,0),ink=0) for a,r,z in((20,3.6,9.4),(140,3.9,9.4),(260,3.6,9.4),(80,1.2,11.7))]; return m
def bush(a='#35b53a',b='#2a9d33',berry='#ff5a5a'):
    m=M(); L={}; blob(L,0,0,0,(2.4,2.8,1.9),(b,a)); blob(L,3,0,0,(1.6,1.5),(a,b)); vox(m,L,(1,1,.95),(0,0,.47)); [m.box((x,y,z),(.55,.55,.55),berry,ink=0) for x,y,z in((.6,-1,2.95),(-1.2,.4,2.95),(3.2,0,2),(1.2,1.2,2.95))]; return m
def flower(c='#ff4f8a'):
    m=M(); m.box((0,0,1.2),(.36,.36,2.4),'#2a9d33',ink=0).box((.5,0,.9),(.8,.4,.25),'#35b53a',ink=0); L={(i,j,0):c for i,j in((1,0),(-1,0),(0,1),(0,-1))}; vox(m,L,(.72,.72,.5),(0,0,2.6)); return m.box((0,0,2.72),(.74,.74,.62),'#ffd23a',neon=True,ink=0)
def rock(c=ST,seed=3,c2=None):
    q=random.Random(seed); m=M(); L={}; h=hexc(c); d='#%02x%02x%02x'%tuple(int(255*min(1,v*.8)**(1/2.2)) for v in h); blob(L,0,0,0,(3.7,3.4,2.5,1.2),(d,c)); blob(L,3,-2,0,(1.9,1.4),(c,d)); blob(L,-2,2,0,(1.7,1.6,1.),(d,c))
    for p in [p for p in L if (p[0]+1,p[1],p[2]) not in L and q.random()<.25 and (p[0],p[1],p[2]+1) not in L]: del L[p]
    return vox(m,L,(1.2,1.2,1.15),(0,0,.4))
def meteor(): m=rock('#5a4e70',5); [m.box((x,y,z),(.9,.9,.9),'#ff8a2a',neon=True,ink=0) for x,y,z in((3.9,1.2,1.2),(-1.2,-4.2,1.2),(.6,0,4.9),(-2.4,3,3.6))]; return m
def cloudrock():
    m=M(); L={}; blob(L,0,0,0,(3.6,4.2,3.4,2),('#ffffff','#eef6ff')); blob(L,4,0,0,(2,2.4,1.6),('#eef6ff','#ffffff')); blob(L,-4,0,0,(2.2,2.4,1.4),('#eef6ff','#ffffff')); return vox(m,L,(1.1,1.1,1.05),(0,0,.4))
def spikes(P,cols,glow=None):                               # stepped towers: ice, lava rock
    m=M(); L={}
    for x,y,r,h in P:
        for k in range(h): disc(L,x,y,k,r*(1-k/h)**.8+.35,cols[k//2%2])
    vox(m,L,(1.1,1.1,1.4),(0,0,.5)); [m.box(p,(.9,.9,.9),glow,neon=True,ink=0) for p in(((3,-1.6,2.2),(-2.6,1.8,3.6),(.4,-2.8,5)) if glow else ())]; return m
def alien(c='#8a35e0',d='#7428c4',n='#8dff3a'):
    m=M(); L={}; blob(L,0,0,0,(2.3,1.6),(d,c)); E=[]
    for (x,y),h in(((3,1),8),((-3,2),6),((-1,-3),10)): branch(L,(0,0,1),(x*.6,y*.6,h*.55),1,c); branch(L,(x*.6,y*.6,h*.55),(x,y,h),1,d); E.append((x,y,h))
    vox(m,L,(1,1,1),(0,0,.5)); [m.box((x,y,h+1.5),(2,2,2),n,neon=True,ink=0) for x,y,h in E]; return m
def mountain(c,c2,cap,seed=1,drip=None,crater=None):
    """stepped mountain: terraces, the cap runs down the edges in steps"""
    q=random.Random(seed); s=(4.6,4.6,3.9); H={}; P=[(0,0,47,31),(-27,4,31,23),(26,-3,35,24)]; J={}
    W={(a,b):q.uniform(.82,1.08) for a in range(-7,8) for b in range(-5,6)}
    for i in range(-13,14):
        for j in range(-8,9):
            f=W[(i//3,j//3)]; h=max(hh*(1-(math.hypot(i*s[0]-x,j*s[1]-y)/r)**1.35) if math.hypot(i*s[0]-x,j*s[1]-y)<r else -9 for x,y,hh,r in P)
            if h>0: H[(i,j)]=max(1,round(h*f/s[2]/2)*2)                  # wide terraces, two blocks high
            if crater and math.hypot(i*s[0],j*s[1])<7: H[(i,j)]=8
    L={}
    for (i,j),h in H.items():
        d=1+(q.random()<.4)
        for k in range(-2,h): L[(i,j,k)]=cap if k>=h-d and (drip or h*s[2]>21) else (c2 if k<3 else c)
    m=M(); vox(m,L,s,(0,0,s[2]/2),.06)
    if crater: m.box((0,0,31.8),(12.5,12.5,1.2),crater,neon=True,ink=0); [m.box((x,y,z),(3.4,.8,h),crater,neon=True,ink=0) for x,y,z,h in((2.3,-16.4,14,9),(-6.8,-20.9,8,8))]
    return m
def install(P):
    G=('#35b53a','#2a9d33')
    P.update(Oak=oak,Pine=pine,CubeTree=cube_tree,Palm=palm,DeadTree=dead,Mushroom=mushroom,Bush=bush,FlowerPink=flower,FlowerYellow=lambda:flower('#ffb414'),FlowerBlue=lambda:flower('#3f8cff'),FlowerWhite=lambda:flower('#ffffff'),FlowerGlow=lambda:flower('#8dff3a'),
     Rock=lambda:rock('#8d98ab'),RockRed=lambda:rock('#7a4444',5),RockSand=lambda:rock('#d0a860',8),RockDark=lambda:rock('#5a5088',11),RockMoon=lambda:rock('#857da0',5),RockIce=lambda:rock('#a8d4f2',6),RockHell=lambda:rock('#5a2a30',7),CloudRock=cloudrock,Meteor=meteor,
     SnowPine=lambda:pine('#2a8a78','#1f7568','#ffffff'),IceSpike=lambda:spikes(((0,0,2.3,9),(3,1,1.5,6),(-3,0,1.4,5)),('#a8e0ff','#8cccf6')),Spire=lambda:spikes(((0,0,3,13),(2,2,1.6,7)),('#5a2a32','#46202a'),'#ff4a1a'),FireTree=lambda:dead(('#3a2022','#2c181c'),leaf=('#ff7a1a','#ff5a10','#ffa82a')),
     GoldTree=lambda:round_tree('#ffd860','#ffc83a',('#fff4e6','#ecd9b8'),'#fff6c8'),PinkTree=lambda:round_tree('#ffa4e2','#ff8ad4',('#fff4e6','#ecd9b8')),Alien=alien,AlienB=lambda:alien('#25a8a0','#1c8c88','#ff4fc4'),
     MountA=lambda:mountain('#8a5a3c','#75492f','#3cc042',1,True),MountB=lambda:mountain('#8a5a3c','#75492f','#35b53a',2,True),MountSand=lambda:mountain('#cf9f58','#b38445','#f6dfa0',3,True),MountNeon=lambda:mountain('#5a4aa8','#463a8a','#c98bff',5,True),MountLava=lambda:mountain('#5a343a','#46282e','#7a464a',6,True,'#ff7a14'),MountDark=lambda:mountain('#5a343a','#46282e','#8a4a40',7,True),
     MountMoon=lambda:mountain('#6a6288','#544d70','#a8a0c8',4,True),MountIce=lambda:mountain('#8ab8e0','#6f9fcb','#ffffff',7,True),MountHell=lambda:mountain('#4a1c22','#38141a','#c2401a',8,True),MountHeaven=lambda:mountain('#ffe3b0','#f2cf90','#ffffff',9,True))
