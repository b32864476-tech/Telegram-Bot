"""Plates, fur, manes, bands and gems on the enemies and bosses that already exist: reads game/assets/Props/<Name>.txt, keeps every old part and adds to it.
blender -b --python foes_hd.py -- out_dir in_dir Name..."""
import sys,os;sys.path[:0]=[os.getcwd(),'/private/tmp/claude-501/s/962044499055/scratchpad'];sys.path.append(os.environ.get('PYLIB',''))
import plates as pl;from plates import *
import pack,pk,json
AR=sys.argv[sys.argv.index('--')+1:];OUTD,IND,NAMES=AR[0],AR[1],AR[2:]
K=.5   # the enemies are twice as big as the pets, front is +z
FJ=json.load(open('../game/data/Foes.json'))['kinds']
J2=dict(SLIME=dict(Head=[0,3.6,1.5]),BIRD=dict(Head=[0,6.6,1.2],Tail=[0,4.9,-2.5],WL=[2,5.7,0],WR=[-2,5.7,0],BL=[1.15,2.9,0],BR=[-1.15,2.9,0]),SPIDER=dict(Head=[0,4,1.8],FL=[1.3,4.1,1.2],FR=[-1.3,4.1,1.2],BL=[1.3,4.1,-.7],BR=[-1.3,4.1,-.7]),GHOST=dict(Head=[0,6,.8],Tail=[0,4.4,-1],FL=[2.3,6,.4],FR=[-2.3,6,.4]),GOLEM=dict(Head=[0,7.7,.2],FL=[3.1,7.1,0],FR=[-3.1,7.1,0],BL=[1.3,3.7,0],BR=[-1.3,3.7,0]),SHROOM=dict(Head=[0,5,0],FL=[1.9,3.4,.4],FR=[-1.9,3.4,.4],BL=[.9,1.7,0],BR=[-.9,1.7,0]))
STY=dict(CrabPasta='scale',RatArcade='fur',BullLava='fur',GoatMoon='fur',TurtleMeteor='scale',LizardDisco='scale',CrabVoid='scale',BoarSnow='fur',GoatIce='fur',RatGift='fur',WolfAurora='fur',BoarAsh='fur',HoundBone='fur',BullForge='fur',DrakeFire='scale',SheepCloud=None,TurtleGarden='scale',BearBakery='fur',RamHalo=None,BossBull='fur',BossCrab='scale',BossWolf='fur',BossDrake='scale',BossRam=None,PiggyBank=None)
def style(n):
    if n in STY: return STY[n]
    return 'feather' if n[:4]=='Bird' else 'fur' if n[:6]=='Spider' else 'fur' if n[:5]=='Ghost' else None
def joints(n):
    if n in FJ: return FJ[n]['j']
    return next(J2[k.upper()] for k in('Slime','Bird','Spider','Ghost','Golem','Shroom') if n.startswith(k))
flip=lambda P:(np.asarray(P,float)*np.array((-1,1,-1.)))
def build(n):
    pk.R=IND.rstrip('/')+'/';H,L=pk.load(n);G={};sk=style(n);boss=n.startswith('Boss')
    for l in L:
        if l['n'] in('Outline','Line'): continue
        if n=='BullForge' and l['l']=='Head' and l['n']=='Body':   # the old helmet: a bar over the eyes, a bar on the nose and two studs
            kill=[ts for ts,_,a,b in pk.comps(l) if (len(ts)==44 and a[1]>7 and (b[0]-a[0]>3 or abs(a[0]+b[0])<.1 and b[0]<.4)) or (len(ts)==12 and a[1]>8.7)];print('helmet parts out',len(kill));k_=np.ones(len(l['t']),bool);k_[np.concatenate(kill)]=False;l['t']=l['t'][k_];l['p']=l['p'][k_]
        T=flip(l['v'][l['t']])*K;G.setdefault(l['l'],[]).append((l['n'],T,(l['c'][l['p']]/255.)**2.2))
    B0=np.concatenate([P for k,P,c in G['Body'] if k=='Body']);v_=float(np.einsum('ij,ij->i',B0[:,0]-B0.mean((0,1)),np.cross(B0[:,1]-B0.mean((0,1)),B0[:,2]-B0.mean((0,1)))).sum());a_=np.linalg.norm(np.cross(B0[:,1]-B0[:,0],B0[:,2]-B0[:,0]),axis=1);ym=float((B0.mean(1)[:,1]*a_).sum()/a_.sum());zm=B0.reshape(-1,3)
    Jn={k:flip(v)*K for k,v in joints(n).items()};rows=[['Body','',0,0,0]]+[[k,'Body',*v] for k,v in Jn.items() if k in G];pl.SK={k:{**v} for k,v in pl.SK.items()};D=Dress(G,rows,n);piv=D.piv
    base={l:[(k,P,c) for k,P,c in x] for l,x in G.items()};sh=(.86,1.,1.16,.93,1.08);added=0
    FIX={'BullForge':'#a83c2a','HoundBone':'#704a48','TurtleMeteor':None,'TurtleGarden':None}
    def family(l):
        if l=='Body' and FIX.get(n): return hexc(FIX[n])**(1/2.2)
        if l=='Body':   # what is seen from the sides and from above, not the belly
            z=zm[:,2];V=[]
            for zz in np.linspace(np.percentile(z,25),np.percentile(z,80),7):
                for g in(-2,-1.4,-.8,-.3,.3,.8,1.4,2):
                    h=D.cast('Body',np.array((0,ym,zz)),np.array((math.sin(g),math.cos(g),0)))
                    if h: V.append(h[2]**(1/2.2))
            V=np.array(V);return V[np.argmax([(np.abs(V-v).max(1)<.1).sum() for v in V])]
        P=np.concatenate([P for k,P,c in G[l] if k=='Body']);c=np.concatenate([c for k,P,c in G[l] if k=='Body']);a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);s=c**(1/2.2);best=None
        for m in s[np.argsort(-a)[:12]]:
            w=a[np.abs(s-m).max(1)<.13].sum()
            if best is None or w>best[0]: best=(w,m)
        return best[1]
    if os.environ.get('DB2'):
        m=family('Body');print('LINE fam',m)
        for g in range(8):
            d=np.array((math.sin(g*.785),math.cos(g*.785),0));h=D.cast('Body',np.array((0,ym,.6)),d);print('LINE',g,None if h is None else (h[0].round(2),h[1].round(2),(h[2]**(1/2.2)).round(2),D.hidden('Body',h[0]+h[1]*.06)))
    def pick(l,tone=1.,tip=None,part=None):
        m=family(l)
        def f(col,i,j,p,nn):
            s=np.asarray(col)**(1/2.2)
            if np.abs(s-m).max()>.15 or (part and not part(p,nn)): return None
            v=sh[(i*3+j*2)%5];c=np.asarray(col)*v*tone;return sk,c,np.clip(c*1.28+.012 if tip is None else tip*v,0,1)
        return f
    gold=hexc(GOLD if n not in('BossRam','RamHalo') else SIL);glow=hexc(FJ[n]['light']) if n in FJ else gold;mc=family('Body')**2.2;light=np.clip(mc*1.9+.05,0,1) if mc.max()<.45 else np.clip(mc*.72,0,1)
    B=np.concatenate([P for k,P,c in G['Body'] if k=='Body']).reshape(-1,3);lo,hi=B.min(0),B.max(0);q4=[l for l in('FL','FR','BL','BR') if l in D.b]
    crab='Crab' in n;up=(0,1,0)
    if sk:
        if n[:4] in('Bird','Ghos'): D.rows('Body',(0,hi[1]-.15,0),(0,lo[1]+.15,0),(0,0,-1),sk,pick('Body'))
        else:
            y=ym
            shell='Turtle' in n
            if not shell: D.rows('Body',(0,y,lo[2]+.15),(0,y,hi[2]-.12),up,sk,pick('Body',part=(lambda p,nn:p[1]<4.15) if n=='GoatMoon' else None),size=lambda t:1.15-.2*t)
        if 'Head' in D.b and not crab and n[:5]!='Golem':
            P=np.concatenate([P for k,P,c in G['Head'] if k=='Body']).reshape(-1,3);N=[P for k,P,c in G['Head'] if k=='Neon'];ez=np.concatenate(N).reshape(-1,3)[:,2].min()+.5 if N else piv['Head'][2];y=piv['Head'][1]+.15
            D.rows('Head',(0,y,ez+.1),(0,y,P[:,2].max()-.05),up,sk,pick('Head'),size=lambda t:.85)
        for l in q4+(['Tail'] if 'Tail' in D.b else [])+[w for w in('WL','WR') if 0]:
            if crab or n[:6]=='Spider' : continue
            P=np.concatenate([P for k,P,c in G[l] if k=='Body']).reshape(-1,3);p0=piv[l]
            if n[:5]=='Golem' : continue
            e=np.array((P[:,0].mean(),max(P[:,1].min()+(.75 if boss else .55),0.1),P[:,2].mean())) if l not in('Tail','WL','WR') else P[np.linalg.norm(P-p0,axis=1).argmax()];d=e-p0
            if np.linalg.norm(d)<.3: continue
            D.rows(l,p0-nz(d)*.1,e,(0,0,-1) if abs(nz(d)[2])<.8 else up,sk,pick(l),k0=len(l),size=lambda t:.8)
    # mane of the bosses and of wolves, bulls, bears: two rows of big locks behind the face
    H_=piv.get('Head')
    if 'Head' in D.b and H_ is not None and not crab and (boss or n in('WolfAurora','DrakeFire','BearBakery','BullForge','BullLava')):
        P=np.concatenate([P for k,P,c in G['Head'] if k=='Body']).reshape(-1,3);rx=float(np.percentile(np.abs(P[:,0]),80))*.9;y=float(np.median(P[:,1]))-.05;z=float(np.percentile(P[:,2],70));big=1.25 if boss else .95
        for ring,(m,Ln,w,zz,sp,off) in enumerate(((13,1.2*big,.58,.32,140,0),(12,.9*big,.48,.05,128,.5))):
            for j in range(m):
                a=(j-(m-1)/2)*2*sp/(m-1)*math.pi/180;o=np.array((math.sin(a)*rx*.8,y+math.cos(a)*rx*.8,z+zz));d=np.array((math.sin(a),math.cos(a)*(1. if math.cos(a)>0 else .8),.8-.2*ring));v=sh[min(j,m-1-j)%5];c=(mc*.85 if ring==0 else light*.9)*v;tp=(glow if ring==0 else np.clip(light*1.3+.02,0,1))*v
                D.put('Head',leaf(o,d,np.array((0,.25,1.)) if abs(math.cos(a))>.3 else np.array((0,0,1.)),Ln*(1.12 if abs(a)<.2 else 1-.04*abs(a)),w,.2,np.clip(c,0,1),np.clip(tp,0,1)))
    if boss or n in('PiggyBank','SheepCloud','RamHalo'):
        for l in q4:
            if crab: continue
            P=np.concatenate([P for k,P,c in G[l] if k=='Body']).reshape(-1,3);yb=P[:,1].min()+.8;Q=P[np.abs(P[:,1]-yb)<.45]
            if len(Q)<4: continue
            m=(Q.min(0)+Q.max(0))/2;a=np.array((m[0],yb,m[2]));D.band(l,a,a+np.array((0,-1.,0)),0,.36,gold,np.clip(mc*.5,0,1),glow)
        # chain of gold beads with a gem on the chest
        L_=[];top=(H_[1] if H_ is not None else hi[1])-.25;src='Body'
        for q in np.linspace(-1,1,13):
            h=D.b[src].ray_cast(Vector((q*1.0*(1.25 if crab else 1),top-(1-q*q)*.85-(.35 if crab else 0),-9)),Vector((0,0,1)),12)
            if h[0] is not None: L_.append((np.array(h[0]),nz(np.array(h[1])+np.array((0,0,-.5))),q))
        for p,nn,q in L_:
            D.put(src,gem(p+nn*.16,nn,np.array((0,1.,0)),.36,.5,gold,glow) if abs(q)<.05 else bead(p+nn*.1,nn,np.array((1.,0,0)),.18,gold if round(abs(q)*6)%2 else gold*.7))
    def scatter(l,m,f,ymin=-.2,seed=0):
        P=np.concatenate([P for k,P,c in G[l] if k=='Body']).reshape(-1,3);c0=(P.min(0)+P.max(0))/2
        for i in range(m):
            y=1-(1-ymin)*(i+.5)/m;r=math.sqrt(max(0,1-y*y));a=i*2.39996+seed;h=D.cast(l,c0,np.array((r*math.sin(a),y,r*math.cos(a))))
            if h is None: continue
            s_=h[2]**(1/2.2)
            if np.abs(s_-family(l)).max()>.16 or D.hidden(l,h[0]+h[1]*.06): continue
            if h[0][2]<c0[2]+.35*(P[:,2].min()-c0[2]) and abs(h[0][0])<.72*P[:,0].max() and l==('Head' if n[:6]!='Shroom' else 'Body') : continue   # not on the face
            if n[:5]=='Slime' and np.linalg.norm(NE-h[0],axis=1).min()<.55: continue
            f(i,l,h[0],h[1],h[2])
    NE=np.concatenate([P.reshape(-1,3) for x in G.values() for k,P,c in x if k=='Neon']+[np.array([[0,99.,0]])]);sc0=scatter
    side=lambda nn:nz(np.cross(nn,(.31,.9,.2)))
    if n[:5]=='Slime':
        cr=dict(SlimeBurger='#fff0c0',SlimeMeatball=None,SlimeCloud='#cfe0ff',SlimeGift='#ffd23a')[n];big=.13 if n=='SlimeBurger' else .24
        for l in('Body','Head'):
            if l in D.b: scatter(l,46 if n!='SlimeGift' else 30,lambda i,l,p,nn,c:D.put(l,bead(p+nn*.02,nn,side(nn),big*(1+.5*((i*7)%4)/3),(hexc(cr) if cr else c*(1.75 if i%3 else .5))*sh[i%5])),-.05)
    if n[:6]=='Shroom':
        P=np.concatenate([P for k,P,c in G['Head'] if k=='Body']).reshape(-1,3);R=np.hypot(P[:,0],P[:,2]).max();rim=P[np.hypot(P[:,0],P[:,2])>R*.9][:,1].mean();hc=family('Head')**2.2
        for ring,(m,Ln,rr,yy) in enumerate(((22,.62,.93,-.02),(18,.5,.99,.16))):   # a frill round the edge of the cap
            for j in range(m):
                a=(j+.5*ring)*2*math.pi/m;o=np.array((math.sin(a)*R*rr,rim+yy,math.cos(a)*R*rr));d=np.array((math.sin(a)*.55,-.8,math.cos(a)*.55));v=sh[j%5];c=np.clip(hc*(.7 if ring==0 else 1.05)*v,0,1);D.put('Head',leaf(o,d,np.array((math.sin(a),.3,math.cos(a))),Ln,.4,.12,c,np.clip(c*1.5+.03,0,1)))
        scatter('Head',34,lambda i,l,p,nn,c:D.put(l,bead(p,nn,side(nn),.1+.05*(i%3),np.clip(c*.55,0,1))),.05,.7)
    if n[:5]=='Golem':
        for l in('FL','FR'):
            P=np.concatenate([P for k,P,c in G[l] if k=='Body']).reshape(-1,3);t=P[P[:,1]>P[:,1].max()-1.1];c0=(t.min(0)+t.max(0))/2;sx=1 if c0[0]>0 else -1;ac=family(l)**2.2
            for i,(dx,dy,dz,Ln) in enumerate(((.55,.8,0,1.15),(.95,.35,0,.95),(.5,.6,.65,.8),(.5,.6,-.65,.8),(.1,1.,.3,.7),(.1,1.,-.35,.7))):   # shards on the shoulders
                d=nz(np.array((dx*sx,dy,dz)));h=D.cast(l,c0,d)
                if h: c=np.clip(ac*(1.5 if i%2 else 1.15)+.01,0,1);D.put(l,leaf(h[0]-d*.12,d,side(d),Ln,.42,.3,c,glow*.9 if i<2 else np.clip(c*1.4,0,1)))
            m=(P.min(0)+P.max(0))/2;yb=P[:,1].min()+1.05;D.band(l,np.array((m[0],yb,m[2])),np.array((m[0],yb-1,m[2])),0,.3,gold,np.clip(ac*.5,0,1),glow)
        scatter('Body',40,lambda i,l,p,nn,c:D.put(l,bead(p,nn,side(nn),.1+.06*(i%3==0),np.clip(c*(1.7 if i%2 else .55)+.01,0,1))),-.7)
    for l,x in D.out.items():
        for T,c in x:
            if len(T): G[l].append(('Body',T,np.clip(c,0,1)));added+=len(T)
    L=[]
    for l,x in G.items():
        for lay in('Body','Neon','Glass','Water','Plain'):
            q=[(flip(P)/K,c) for k,P,c in x if k==lay]
            if not q: continue
            P=np.concatenate([a for a,_ in q]);c=np.concatenate([b for _,b in q]);L+=[(f'Neon@{l}',a,b) for _,a,b in pack.neon(P,c)] if lay=='Neon' else [(f'{lay}@{l}',P,c)]
    s,t=pack.enc(L);assert len(s)<198000;open(OUTD.rstrip('/')+f'/{n}.txt','w').write(s);print('FOE',n,'vol',round(v_,1),'y',round(ym,2),len(s),t,added,flush=True)
if os.environ.get('DBG'):
    pk.R=IND.rstrip('/')+'/';H,L=pk.load(NAMES[0]);G={}
    for l in L:
        if l['n']!='Outline': G.setdefault(l['l'],[]).append((l['n'],flip(l['v'][l['t']])*K,(l['c'][l['p']]/255.)**2.2))
    P=np.concatenate([P for k,P,c in G['Body'] if k=='Body']);c=np.concatenate([c for k,P,c in G['Body'] if k=='Body'])**(1/2.2);a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);u,i=np.unique(np.round(c,2),axis=0,return_inverse=True);w=np.bincount(i.ravel(),a)
    for j in np.argsort(-w)[:14]: print('LINE',u[j],round(w[j],1),flush=True)
    raise SystemExit
if __name__=='__main__':
    os.makedirs(OUTD,exist_ok=True)
    for n in NAMES:
        try: build(n)
        except Exception as e:
            import traceback;traceback.print_exc();print('FAILED',n,repr(e),flush=True)
