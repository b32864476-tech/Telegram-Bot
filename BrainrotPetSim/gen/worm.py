"""python3 worm.py : the wormhole of the trips between worlds. WormTube = one ring of the tube (radius 20, length 14, turns by 40 degrees, so the rings fit together), WormDisc = the whirl around the black hole.
Neon colours are only marks, the game paints them: red = first, green = second colour of the world, white = light"""
import math, numpy as np, pack
R,L,TW,N,K=20.,14.,math.radians(40),60,5
RED,GRN,WHT=[1,.05,.05],[.05,1,.05],[1,1,1]
P=lambda a,z,r:(math.cos(a)*r,math.sin(a)*r,z)
wave=lambda q:R+1.5*math.cos(6*q)                                     # six ribs
def strip(q0,q1,dr,n):
    """a band between two angles that turns with the tube; faces look to the middle"""
    T=[]
    for i in range(n):
        for j in range(K):
            z=[-L/2-.12+(L+.24)*x/K for x in(j,j+1)]; q=[q0+(q1-q0)*x/n for x in(i,i+1)]; a,b,c,d=[P(q[u]+TW*z[v]/L,z[v],wave(q[u])-dr) for u,v in((0,0),(1,0),(1,1),(0,1))]
            T+=[[a,c,b],[a,d,c]]
    T=np.array(T); n_=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); m=T.mean(1)*(1,1,0); f=(n_*m).sum(1)>0; T[f]=T[f][:,::-1]; return T
wall=strip(0,2*math.pi,0,N); q=np.arctan2(wall.mean(1)[:,1],wall.mean(1)[:,0])-TW*wall.mean(1)[:,2]/L; s=.42+.3*np.cos(6*q)+.1*np.cos(18*q)
tube=[('Body',wall,np.clip(s,.12,1)[:,None]*np.ones(3))]
for k in range(6):
    c=k*math.pi/3; tube+=[('Neon',strip(c-.13,c+.13,.35,4),RED if k%2 else GRN),('Neon',strip(c-.035,c+.035,.6,1),WHT),('Neon',strip(c+.42,c+.47,.3,1),GRN if k%2 else RED)]
def merge(L_):
    o={}
    for n,T,c in L_: o.setdefault((n,None if n=='Body' else tuple(c)),[]).append((T,np.broadcast_to(c,(len(T),3))))
    return [(k[0],np.concatenate([t for t,_ in v]),np.concatenate([c for _,c in v])) for k,v in o.items()]
def arm(a0,w,r0,r1,turn,n=26,z=0):
    T=[]; e=[]
    for i in range(n+1):
        k=i/n; r=r0+(r1-r0)*k; a=a0+turn*k**.8; h=w*(1-k)**.8*(.5+.5*min(k*8,1))+.004; e.append((P(a-h,z,r),P(a+h,z,r)))
    for (a,b),(c,d) in zip(e,e[1:]): T+=[[a,b,d],[a,d,c],[a,d,b],[a,c,d]]
    return np.array(T)
disc=[]
for k in range(12):
    a=k*math.pi/6; disc+=[('Neon',arm(a,.2,5,10.5 if k%3 else 13,-2.1,z=.05*(k%3)),(RED,GRN)[k%2]),('Neon',arm(a+.2,.07,5,8.5,-1.7,z=.2),WHT)]
disc.append(('Neon',np.concatenate([arm(i*math.pi/18,math.pi/34,4.7,5.5,0,2,z=.3) for i in range(36)]),WHT))
if __name__=='__main__':
    for n,l in(('WormTube',tube),('WormDisc',disc)): print(n,pack.save('Props/'+n,merge(l),198000))
