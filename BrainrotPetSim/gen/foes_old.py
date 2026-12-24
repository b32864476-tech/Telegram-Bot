"""New wings, claws, shells and tails for the enemies and bosses that came before foelib (24.12): nothing on them is a flat plate any more.
python foes_old.py in_dir out_dir   (once, on the files of foes_hd.py; axes and size of the files, z to the front)"""
import sys,types,struct,json,base64,numpy as np
import foelib as F,pack
from foelib import A,S,C,hexc,mix,hx,Soup,nz
def load(p):
    raw=base64.b64decode(open(p).read()); k=struct.unpack('<I',raw[:4])[0]; H=json.loads(raw[4:4+k]); o=4+k; out=[]
    for x in H:
        v=np.frombuffer(raw,'<u2',x['v']*3,o).reshape(-1,3)/65535*A(x['sz'])+A(x['lo']); o+=x['v']*6; c=np.frombuffer(raw,'u1',x['c']*3,o).reshape(-1,3); o+=x['c']*3
        t=np.frombuffer(raw,'<u2',x['t']*3,o).reshape(-1,3).astype(int); o+=x['t']*6; q=np.frombuffer(raw,'u1',x['t'],o).astype(int); o+=x['t']; n,_,l=x['n'].partition('@'); out.append([n,l,v[t],(c[q]/255.)**2.2])
    return out
def comps(T):   # parts that share corners
    k={}; I=[[k.setdefault(tuple(a),len(k)) for a in np.round(t,3)] for t in T]; par=list(range(len(k)))
    def f(a):
        while par[a]!=a: par[a]=par[par[a]]; a=par[a]
        return a
    for t in I:
        for a in t[1:]: par[f(a)]=f(t[0])
    g={}; [g.setdefault(f(t[0]),[]).append(i) for i,t in enumerate(I)]; return [(ts,T[ts].reshape(-1,3).min(0),T[ts].reshape(-1,3).max(0)) for ts in g.values()]
def drop(L,limb,test,lay='Body'):
    n=0
    for l in L:
        if l[0]==lay and l[1]==limb:
            keep=np.ones(len(l[2]),bool)
            for ts,a,b in comps(l[2]):
                if test(len(ts),a,b): keep[ts]=False; n+=1
            l[2],l[3]=l[2][keep],l[3][keep]
    return n
def pal(c,c2,a,**k): o=F.Pal(f'{c} {c2} {a} ffffff'); [setattr(o,x,y) for x,y in k.items()]; return o
math_sqrt=lambda v:float(np.sqrt(max(v,0)))
def build(n,src,out):
    L=load(f'{src}/{n}.txt'); F.V=sum(map(ord,n)); q=types.SimpleNamespace(l={}); m=lambda l:q.l.setdefault(l,Soup()); every=lambda t,a,b:True
    class Q:
        o=None
        def __call__(s,l,j=None): return m(l)
    Q=Q()
    if n in('BossDrake','DrakeFire'):
        big=n=='BossDrake'; [drop(L,w,every) for w in('WL','WR')]; Q.o=pal(*(('41242a','6a3a3a','fd4a14') if big else ('8b1a18','b83020','fe7a2a')),arm='scale'); F.wings(Q,'bat',1.7,6.9,-.2,1.75 if big else 1.2,Q.o)
    if n in('BossRam','RamHalo'):
        big=n=='BossRam'; [drop(L,w,every) for w in('WL','WR')]; Q.o=pal('fffdf4','ffe9a8','fed96a',tip='#ffffff'); F.wings(Q,'feather',1.6,7.,-1.2,1.5 if big else 1.05,Q.o)
    if 'Crab' in n:
        big=n=='BossCrab'; o=pal(*{'BossCrab':('3a2090','5b39c2','da991c'),'CrabPasta':('fe6a2a','fe8f4a','ffe08a'),'CrabVoid':('4a2ab0','6b46d2','ff8af0')}[n])
        for l,k in(('FL',1),('FR',-1)):
            print(n,l,'claw parts out',drop(L,l,lambda t,a,b:b[2]>5.5 and t in(68,10,8) or b[2]>6.2)); F.pincer(m(l),(k*4.6,5.1,4.9),k,o,1.32 if big else 1.12)
        for l,k in(('BL',1),('BR',-1)):
            for i,z in enumerate((.55,-1.4,-3.35)):
                j=(k*(5.65+.2*i),5.35-.2*i,z); e=(k*(6.5+.22*i),.9,z-.05*i); s_=m(l); s_.horn(A(j)+A((0,.3,0)),(k*.5,1,0),1.1,.3,o.a,6); [s_.ring(A(j)*(1-f)+A(e)*f,.52-.2*f,.12,o.a,8,A(e)-A(j)) for f in(.28,.6)]
                F.sleeve(s_,[(k*3.4,4.1,z),j],(.48,.46),o.c2,o.tip,'scale',4,.55,.8); F.sleeve(s_,[j,A(j)*.45+A(e)*.55],(.46,.36),o.c,o.tip,'scale',4,.5,.75)
    if n=='LizardDisco':
        F.coat(m('Head'),(0,7.5,5.4),(2.32,2.12,2.34),'#fe4fc4','#ff9ae4','scale','z',6,.8,.95,skip=lambda p,nn:p[2]>5.9 or p[1]<6.4,span=112); F.coat(m('Body'),(0,5.6,2.),(2.55,2.42,2.52),'#fe53cb','#ff9ae4','scale','z',6,.9,1.05,skip=lambda p,nn:p[1]<4.6 or p[2]<-.4,span=118)
        [m('Head').horn((0,9.55-.12*i,5.6-.75*i),(0,1,-.6),1.1-.1*i,.3,'#40e0e8',5) for i in range(4)]
    if 'Turtle' in n: F.shell(m('Body'),(0,5.8,-.7),(3.32,3.35,4.05),*(('#6d5a78','#3a2c40') if n=='TurtleMeteor' else ('#4aa84e','#2a5a2c')),38)
    if n[:6]=='Spider': c={'SpiderBone':('#e5d8bd','#fffaf0'),'SpiderIce':('#4a9ade','#b8ecff'),'SpiderMeteor':('#4c4054','#8a7898')}[n]; F.coat(m('Body'),(0,4.9,-2.6),(2.78,2.62,3.12),*c,'fur','z',7,.95,1.2,skip=lambda p,nn:p[2]>-4.0,span=180)
    if n in('BoarAsh','BossBull'):   # a tuft that burns instead of a ball
        print(n,'tail ball out',drop(L,'Tail',lambda t,a,b:t==32,'Neon')); g=(('#ff5a1f','#ffb03a') if n=='BoarAsh' else ('#ff6a14','#ffd23a')); t=m('Tail')
        for i,a in enumerate(range(0,360,51)): t.lock((0,4.9,-6.8),(.55*S(a),-.75+.45*C(a),-.8),(0,1,0),1.9+.3*(i%2),.62,.4,hexc(g[0])*(.8+.1*(i%3)),hexc(g[1]))
        t.gem((0,4.9,-6.9),(0,-.6,-1),1.7,.42,g[1],True)
    if n=='GolemAnvil':
        h=m('Head'); [h.rod((x,11.25,z),(x,11.42,z),.2,'#8a94a8',.13,7) for x in(-2.6,-1.3,0,1.3,2.6) for z in(-.3,1.3)]; h.box((-.1,9.95,.5),(3.4,.5,1.7),'#565e70',bev=.15); h.path([(-3.1,10.7,1.72),(0,10.7,1.76),(3.2,10.7,1.62)],.1,'#ffc22a',n=5); h.horn((3.4,10.75,.5),(1,.12,0),2.1,.62,'#8a94a8',8)
    if n=='PiggyBank':
        b=m('Body')
        for k in(1,-1):   # a flower of gold studs on each side
            for a,r_ in [(x,.95) for x in range(0,360,60)]+[(0,0)]:
                y,z=5.7+r_*S(a),-1.7+r_*C(a); x=3.3*math_sqrt(1-((y-5.5)/3.2)**2-((z+.3)/4.4)**2); b.gem((k*x,y,z),(k,.15,-.1),.35 if r_ else .5,.3 if r_ else .42,'#ffd23a' if r_ else '#ff5a8a')
    for l,s_ in q.l.items():
        for lay in('Body','Neon'):
            if s_.L[lay]: L.append([lay,l,np.concatenate([t for t,_ in s_.L[lay]]),np.concatenate([c for _,c in s_.L[lay]])])
    G={}; [G.setdefault((l[0],l[1]),[]).append(l) for l in L if len(l[2])]; R=[]
    for (lay,l),x in G.items():
        T,c=np.concatenate([y[2] for y in x]),np.concatenate([y[3] for y in x]); R+=[(f'Neon@{l}',a,b) for _,a,b in pack.neon(T,c)] if lay=='Neon' else [(f'{lay}@{l}',T,c)]
    s,t=pack.enc(R); open(f'{out}/{n}.txt','w').write(s); print(n,t,len(s))
if __name__=='__main__':
    for n in sys.argv[3:] or 'BossDrake DrakeFire BossRam RamHalo BossCrab CrabPasta CrabVoid LizardDisco TurtleMeteor TurtleGarden SpiderBone SpiderIce SpiderMeteor BoarAsh BossBull GolemAnvil PiggyBank'.split(): build(n,sys.argv[1],sys.argv[2])
