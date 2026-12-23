"""The meteors of the welcome film, one for the secret pet of every world, whole and split into two hollow halves with a glowing heart.
python3 meteor.py [1..5] -> ../game/assets/Props/Comet<w>.txt and Comet<w>_open.txt (limbs Top / Bot = right and left half). Middle at (0, 2.4, 0), radius about 2."""
import sys,math,numpy as np,low,pack,bpy,eggs
from kit import *
S=lambda a:math.sin(math.radians(a)); C=lambda a:math.cos(math.radians(a)); MID=A(0,2.4,0)
#     plates     deep       glow      extra
PAL={1:('#6f5a48','#2c2119','#9dff3a','#1d8a30'),2:('#2c2150','#120c26','#c04dff','#ff4fc4'),3:('#c9d6e4','#2b303c','#39ffb0','#6f7c90'),4:('#33201f','#120a0b','#ff6a1a','#d9981c'),5:('#fff4e0','#b99a5a','#7dffd8','#ffc84a')}
def setup(w):
    rs=np.random.RandomState(20+w); hole=[]
    for i in range(7): v=rs.normal(size=3); v/=np.linalg.norm(v); hole.append((v,rs.uniform(.45,.85)))
    bump=[(lambda v:v/np.linalg.norm(v))(rs.normal(size=3)) for _ in range(6)]
    def body(d=0):
        def f(p):
            q=(p-MID)*A(1,1.04,.96); r=ln(q); u=q/np.maximum(r,1e-6)[:,None]; R=np.full(len(p),1.92,'f4')
            for v in bump: R=R+.17*np.clip(u@v,0,1)**3
            for v,s in hole: x=np.sqrt(np.maximum(2-2*(u@v),0))*1.9/s; R=R-.26*np.clip(1-x*x,0,1)*(s+.3)+.07*np.exp(-((x-1.08)/.2)**2)
            return (r-R)*.9-d
        return f
    P=[]
    for i in range(30): y=1-2*(i+.5)/30; a=i*2.39996+rs.uniform(-.3,.3); k=math.sqrt(1-y*y); P.append(MID+A(k*math.cos(a),y,k*math.sin(a))*1.95)
    Q=np.array(P)
    def cr(p): d=np.sort(np.linalg.norm(p[:,None]-Q[None],axis=2),1); return d[:,1]-d[:,0]
    def cut(p): t=(p[:,1]-MID[1])*1.55; z=np.abs((t%1)-.5)*2; k=np.floor(t)%3; s=(p[:,2])*1.3; y=np.abs((s%1)-.5)*2; return p[:,0]*1.0+(z-.5)*(.42+.13*k)+(y-.5)*.3
    eggs.shell=body; eggs.crack=cut; g=np.linspace(-2.7,2.7,40); eggs.PTS=np.stack(np.meshgrid(g,np.linspace(-.3,5.1,40),g,indexing='ij'),-1).reshape(-1,3).astype('f4'); return body,cr,rs
def on(v,o=0): v=A(*v); v=v/np.linalg.norm(v); return MID+v*(1.98+o)
def comet(w):
    a,dk,g,x=PAL[w]; body,cr,rs=setup(w); B=Sc('gloss',.05); B.add(body(-.03),dk); N=Sc('glow',.045); D=Sc('gloss',.045); R=low.Raw(); X=low.Raw('glow'); wide=.10 if w in(3,5) else .13
    D.add(lambda p,s=body(.12):np.maximum(s(p),wide-cr(p)*.5),a); N.add(lambda p,s=body(.03):np.maximum(s(p),cr(p)*.5-wide-.03),g); out=[]
    fan=lambda n,k=0:[(math.sqrt(max(0,1-y*y))*math.cos(i*2.39996+k),y,math.sqrt(max(0,1-y*y))*math.sin(i*2.39996+k)) for i,y in((i,1-2*(i+.5)/n) for i in range(n))]
    if w==1:   # blocks of the game are baked into the stone
        pass
    if w==2:   # crystals of dark light
        for i,v in enumerate(fan(17,1.1)): (X if i%3==0 else R).shard(on(v,-.25),A(*v)+rs.normal(size=3)*.22,.9+.5*(i%3),.24,g if i%3==0 else('#7a3cff','#ff4fc4','#4a2ab0')[i%3],5,waist=.35 if i%2 else 0)
    if w==3:   # riveted plates and fuel rods
        for i,v in enumerate(fan(16,.7)): D.add(E(on(v,.12),.13),x,0)
        for i,v in enumerate(fan(6,2.1)): D.add(TB([tuple(on(v,-.2)),tuple(on(v,.42))],.26),x,0); N.add(E(on(v,.46),.2),g,0)
    if w==4:   # horns of the underworld
        for i,v in enumerate(fan(14,.2)): R.shard(on(v,-.2),A(*v)+A(0,.35,0),1.15+.45*(i%2),.3,x if i%2 else '#5a1512',5)
    if w==5:   # golden rays and rings of a clock
        for r_ in((90,0,24),(20,0,-60)): D.add(TO(tuple(MID),2.16,.13,r_),x,0)
        for i,v in enumerate(fan(14,.9)): R.shard(on(v,-.1),A(*v),1.0 if i%2 else .62,.2,x if i%2 else '#ffffff',4)
    return [q for q in(B,D,N) if q.g]+[q for q in(R,X) if q.sh]
def blocks(tag):
    """crisp cubes with studs, whole on one side of the cut"""
    rs=np.random.RandomState(3); T=[];K=[]; k={'All':0,'Top':1,'Bot':-1}[tag]; F=[((0,1,3,2),0),((4,6,7,5),0),((0,4,5,1),0),((2,3,7,6),0),((0,2,6,4),0),((1,5,7,3),0)]
    for i in range(13):
        y=1-2*(i+.5)/13; q=math.sqrt(1-y*y); v=(q*math.cos(i*2.39996+.4),y,q*math.sin(i*2.39996+.4)); c=on(v,-.02); s=.40+.13*(i%3); n=rs.normal(size=(3,3)); r=np.linalg.qr(n)[0]; r=r*np.sign(np.linalg.det(r)); col=low_c(('#d63b2f','#ffe12e','#1d8a30','#1e88ff')[i%4])
        if k and (eggs.crack(c[None])[0]>0)!=(k>0): continue
        P=np.array([[x_,y_,z_] for x_ in(-s,s) for y_ in(-s,s) for z_ in(-s,s)])@r.T+c
        for f,_ in F:
            for t in((f[0],f[1],f[2]),(f[0],f[2],f[3])):
                Q=P[list(t)]; Q=Q if np.cross(Q[1]-Q[0],Q[2]-Q[0])@(Q.mean(0)-c)>0 else Q[::-1]; T.append(Q); K.append(col)
    return [('Body@'+tag,np.array(T),np.array(K))]
low_c=lambda h:np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])**2.2
if __name__=='__main__':
    import re; src=open('eggs.py').read()
    for w in map(int,sys.argv[1:] or '12345'):
        bpy.ops.wm.read_factory_settings(use_empty=True); eggs.INNER=PAL[w][2]; ps=comet(w); body=eggs.shell
        def heart(tag):   # the glowing lining of a half
            k=1 if tag=='Top' else -1; h=Sc('glow',.06); h.add(lambda p:np.maximum.reduce([body(-.50)(p),-body(-.66)(p),-k*eggs.crack(p)*.62+.05]),PAL[w][2]); P,c=low.lowmesh(h,.5); return [(n+'@'+tag,T,q) for n,T,q in pack.neon(P,c)]
        drop=lambda L:[q for q in L if not q[0].startswith('Outline')]
        n=f'Props/Comet{w}'; own=(lambda *a:sum((blocks(q) for q in a),[])) if w==1 else (lambda *a:[]); print(n,*pack.save(n,drop(eggs.shape(ps,n,None))+own('All')),*pack.save(n+'_open',drop(eggs.shape(ps,n,1)+eggs.shape(ps,n,-1))+heart('Top')+heart('Bot')+own('Top','Bot')),flush=True)
