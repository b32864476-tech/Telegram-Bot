"""Worlds 2-5: own props, colours, sea and mirrored layout on top of the checked island.  python themes.py 1|2|3|4|5 -> game/data/World<n>.json + game/assets/Ground/W<n>_*.txt"""
import sys,json,math,numpy as np
import props
from props import *
import mapcheck
P_=PROPS; q_=lambda a:(C(a),S(a))
def rocket():
    m=M(.4); m.cone((0,0,3),3.2,3.6,9,'#e8edf5',10).cone((0,0,12),3.6,2.2,5,'#e8edf5',10).cone((0,0,17),2.2,.05,5,'#d6202c',10).cone((0,0,1.2),2.2,3,2,IR,10); [m.hull([(x*2.8,y*2.8,8),(x*2.8,y*2.8,3),(x*6.4,y*6.4,0),(x*6.4,y*6.4,3.4),(x*3-y*.5,y*3+x*.5,5)],'#d6202c') for x,y in(q_(a) for a in(45,135,225,315))]; return m.cone((0,-3.0,12.4),1.5,1.5,.9,'#4fe3ff',9,(90,0,0),neon=True)
def crater(): m=M(.4); [m.ball((x*6,y*6,.6),2.7,'#5b5468',(1.1,1.1,.8),int(a),14,.12) for a in range(0,360,36) for x,y in[q_(a)]]; return m.cone((0,0,-.2),5,5,.7,'#8dff3a',10,neon=True)
def dish(): return M(.35).box((0,0,1),(6,6,2),IR,bev=.4).rod((0,0,1.5),(0,0,8),.9,ST2).cone((0,-.6,8.4),1.2,6.4,3.2,'#dfe7f2',12,(52,0,0)).rod((0,-1.2,9),(0,-5.2,12.2),.3,ST2).ball((0,-5.4,12.4),.8,'#ff3f6a',n=12,neon=True)
def dome(): m=M(.45); m.cone((0,0,0),11,11,3,'#3b4666',12).ball((0,0,3),9.6,'#7fb8e8',(1,1,.78),n=60); m.box((0,-10,3.4),(6,5,6.8),'#e8edf5',bev=.5).box((0,-12.7,2.9),(3.8,.4,5.2),'#4fe3ff',ink=0,neon=True); return m
def alien(c='#a02bff',n='#8dff3a'): m=M(.3); [m.tube([(0,0,0),(x*1.2,y*1.2,h*.5),(x*2.6,y*2.6,h)],.55,c).ball((x*2.7,y*2.7,h+.7),1.25,n,n=14,neon=True) for a,h in((20,9),(140,7),(265,11)) for x,y in[q_(a)]]; return m.cone((0,0,0),2.4,1,1.8,c,7)
def meteor(): m=M(.35); m.ball((0,0,2.6),4.2,'#4a4058',(1.2,1,.9),4,18,.16); [m.gem((x*3.4,y*2.8,3),(x*.6,y*.6,1),3,.8,'#ff8a2a') for x,y in(q_(a) for a in(30,160,280))]; return m
def snowpine(): m=M(.3); m.cone((0,0,0),1.1,.9,3,W_,7); [m.cone((0,0,2.4+3.2*i),4.6-1.1*i,1.1-.35*i,4,'#1f5f6b',8,(0,0,i*17)).cone((0,0,4.6+3.2*i),2.95-.75*i,.8-.26*i,2.2,'#f2f8ff',8,(0,0,i*17)) for i in range(3)]; return m
def icespike(): m=M(.3); [m.hull([(x+C(a)*r,y+S(a)*r,-.4) for a in range(0,360,60)]+[(x+C(a)*r*.7+dx*.6,y+S(a)*r*.7,h*.55) for a in range(0,360,60)]+[(x+dx,y,h)],'#9fdcff',var=.16) for x,y,r,h,dx in((0,0,2.2,13,.5),(2.8,.6,1.5,8,1.2),(-2.6,.4,1.4,6.6,-1.4),(.4,-2.4,1.2,5,.2))]; return m
def snowman(): m=M(.3); m.ball((0,0,2.4),3,'#f2f8ff',(1,1,.9),2,26).ball((0,0,6),2.2,'#f2f8ff',n=24).ball((0,0,8.8),1.6,'#f2f8ff',n=22).cone((0,0,9.9),2,2,.4,IR,9).cone((0,0,10.2),1.3,1.2,1.9,IR,9).spike((0,-1.4,8.8),(0,-1,-.1),1.8,.35,'#ff8a2a'); [m.ball((x,-1.4,9.3),.28,'#4fe3ff',n=8,neon=True) for x in(-.55,.55)]; [m.rod((x*2,0,6.4),(x*4.6,0,8),.25,W_) for x in(-1,1)]; return m
def gear(): m=M(.4); m.hull([(C(a)*6.4,y,S(a)*6.4+8) for a in range(0,360,24) for y in(-1.2,1.2)],'#7f8ba0'); [m.box((C(a)*7.2,0,S(a)*7.2+8),(2.6,2.5,2.4),'#7f8ba0',(0,-a,0),bev=.2) for a in range(0,360,40)]; return m.cone((0,-1.1,8),2.4,2.4,.7,'#39ffb0',9,(90,0,0),neon=True).box((0,0,.8),(11,5,2),IR,bev=.4)
def pipe(): return M(.35).tube([(-6,0,0),(-6,0,8),(-3,0,11),(3,0,11),(6,0,8),(6,0,0)],1.7,'#b8531a',8).cone((-6,0,0),2.5,2.5,1.4,IR,9).cone((6,0,0),2.5,2.5,1.4,IR,9).ring((0,0,11),2.1,.4,GO,10,'x' if 0 else 'z').ball((0,-1.9,11),.9,'#39ffb0',n=12,neon=True)
def igloo(): m=M(.4); m.ball((0,0,0),8,'#d8ecfb',(1,1,.86),n=54).box((0,-7.4,2.2),(6,5,5),'#bfe0f5',bev=.8).box((0,-9.95,1.9),(3.6,.4,3.8),'#ffb414',ink=0,neon=True); return m
def rib(): m=M(.35); [m.tube([(x*2,y,0),(x*5.4,y,5),(x*4.6,y,10),(x*1.2,y,13)],.8,'#e6d6b4',6) for y in(-5,0,5) for x in(-1,1)]; return m.rod((0,-7,13),(0,7,13.4),1.1,'#e6d6b4')
def skullrock(): m=M(.4); m.ball((0,0,5.4),5.6,'#d9c7a2',(1,1,.9),3,34).box((0,-2.4,1.8),(5.4,5,3.6),'#d9c7a2',bev=.7); [m.ball((x,-4.7,5.6),1.5,'#ff3a1a',(1,.5,1),n=14,neon=True) for x in(-2.1,2.1)]; [m.spike((x*3.6,0,8.8),(x,.1,1),6,1.2,'#3a1418',5) for x in(-1,1)]; return m
def spire(): m=M(.35); m.hull([(C(a)*3.4,S(a)*3.4,-.5) for a in range(0,360,51)]+[(C(a)*1.9+.6,S(a)*1.9,9) for a in range(0,360,51)]+[(1.6,0,19)],'#3a1a20',var=.18); return m.gem((2.4,-1.6,3),(.5,-.5,1),4.4,.8,'#ff3a1a').gem((-2.6,.8,1.6),(-.6,.2,1),3.8,.7,'#ff3a1a')
def firetree(): m=M(.3); m.rod((0,0,0),(0,0,8),1.5,'#2a1416',.9).rod((0,0,5),(3,0,9.4),.7,'#2a1416',.4).rod((0,0,6),(-3,.6,10),.7,'#2a1416',.4); [m.gem((x,y,z-.8),(x*.1,y*.1,1),l,1.7,'#ff5a14',6) for x,y,z,l in((0,0,8.4,5.4),(3.2,0,9.4,3.8),(-3.2,.6,10,3.6))]; return m
def chainpost(): m=M(.35); m.box((0,0,1),(5,5,2),IR,bev=.4).box((0,0,8),(2.4,2.4,13),'#4a2226',bev=.3).box((0,-2,14),(2,6,1.6),IR,bev=.3); [m.ring((0,-4.2,12.4-1.5*i),.8,.28,ST2,8,'x' if i%2 else 'z') if 0 else m.box((0,-4.2,12.4-1.4*i),(.7,.7,1.2),ST2,bev=.1) for i in range(4)]; return m.box((0,-4.2,5.8),(3,3,3.4),IR,bev=.3).ball((0,-4.2,5.8),1.7,'#ff3a1a',n=14,neon=True)
def column(): m=M(.35); m.box((0,0,.8),(6.4,6.4,1.6),'#f4ead6',bev=.3).cone((0,0,1.6),2.4,2.1,13,'#fffaf0',10).ring((0,0,2.2),2.4,.45,GO,10).ring((0,0,14.4),2.3,.45,GO,10).box((0,0,15.6),(6,6,1.6),'#f4ead6',bev=.3); return m
def goldtree(c='#ffd86a',c2='#ffe9a8'): m=M(.3); m.cone((0,0,0),1.4,.9,6.4,'#fff4e6',8).ball((0,0,9.6),4.6,c,(1,1,.85),3,24,.08).ball((3,.6,8),2.7,c2,n=18,jit=.08).ball((-2.8,-.6,8.4),2.8,c2,n=18,jit=.08); return m
def cloudrock(): return M(.3).ball((0,0,1.8),3.6,'#f6fbff',(1.2,1,.8),2,24,.04).ball((3.2,.6,1.2),2.4,'#e2effc',n=20).ball((-3,-.4,1.3),2.6,'#e2effc',n=20)
def bigharp(): m=M(.4); m.tube([(-4,0,1),(-5,0,14),(0,0,17),(5.4,0,13)],1.1,GO,7).tube([(-4,0,1),(5.4,0,13)],1.2,GO,7).box((-2,0,.8),(9,5,1.8),'#fff4e6',bev=.4); [m.rod((-3+1.7*i,0,3+2.2*i),(-3+1.7*i,0,15.4-.3*i),.18,'#7df0ff',ink=0,neon=True) for i in range(4)]; return m
def arch(): m=M(.4); [m.cone((x*6.5,0,0),2,1.8,11,'#fffaf0',10).box((x*6.5,0,.8),(5.4,5,1.6),GO,bev=.3) for x in(-1,1)]; m.tube([(C(a)*6.5,0,11+S(a)*6.5) for a in range(0,181,30)],1.3,GO,7); return m.gem((0,0,17.4),(0,0,1),4,1.2,'#ff9be0')
def cherub(): m=M(.35); m.cone((0,0,0),4,4,2,GO,10).cone((0,0,2),3,2.4,3,'#fffaf0',10).ball((0,0,8),3.2,'#fffaf0',(1,.9,1.1),n=26); [m.hull([(x*2.6,.6,9),(x*7.6,1.2,12.6),(x*6.6,1.2,9),(x*4.6,1.0,6.4),(x*2.6,.6,7),(x*4,1.6,9)],'#e2effc') for x in(-1,1)]; m.ring((0,0,13),2.2,.3,'#ffe12e',12,neon=True); return m
P_.update(Rocket=rocket,Crater=crater,Dish=dish,Dome=dome,Alien=alien,AlienB=lambda:alien('#1f8a8a','#ff4fc4'),Meteor=meteor,SnowPine=snowpine,IceSpike=icespike,Snowman=snowman,Gear=gear,Pipe=pipe,Igloo=igloo,Rib=rib,SkullRock=skullrock,Spire=spire,FireTree=firetree,ChainPost=chainpost,Column=column,GoldTree=goldtree,PinkTree=lambda:goldtree('#ff9be0','#ffc4ee'),CloudRock=cloudrock,BigHarp=bigharp,Arch=arch,Cherub=cherub,
 MountMoon=lambda:mountain('#4a4662','#39364e','#8dff3a',4),MountIce=lambda:mountain('#7fa8cf','#6a90ba','#ffffff',7),MountHell=lambda:mountain('#3a1418','#260c10','#ff5a14',8),MountHeaven=lambda:mountain('#ffe9c4','#f4d79c','#ffffff',9),RockMoon=lambda:rock('#5b5468',5),RockIce=lambda:rock('#8fb8dc',6),RockHell=lambda:rock('#3a1a20',7),FlowerWhite=lambda:flower('#ffffff'),FlowerGlow=lambda:flower('#8dff3a'),CrystalGreen=lambda:crystal('#8dff3a'),CrystalRed=lambda:crystal('#ff3a1a'),CrystalMint=lambda:crystal('#39ffb0'),CrystalGold=lambda:crystal('#ffd23a'))
Z=['Meadow','Beach','Arcade','Lava']; TREE=('Pine','Oak','CubeTree','Palm','DeadTree','Mushroom','NeonTower'); ROCK=('Rock','RockRed','RockDark','RockSand'); FLW=('Bush','FlowerPink','FlowerYellow','FlowerBlue'); CRY=('CrystalBlue','CrystalPink','CrystalOrange'); MNT=('MountA','MountB','MountSand','MountNeon','MountLava','MountDark')
def mp(trees,rock_,flw,cry,mnt,big): d={}; [d.update({k:v[i%len(v)] for i,k in enumerate(K)}) for K,v in((TREE,trees),(ROCK,rock_),(FLW,flw),(CRY,cry),(MNT,mnt))]; d.update(big); return d
BIG=('Windmill','SandCastle','Joystick','Oven','Fork','Fusilli','ArcadeA','ArcadeB','Umbrella','Pot','Lighthouse')
B=lambda *v: dict(zip(BIG,v))
pal=lambda f,f2,c,p:dict(f=f,f2=f2,c=c,p=p)
#   mirror, prop map, zone colours (4 zones + hub + island), sea, water shades
T={2:((-1,1),mp(('Alien','AlienB','Meteor','Alien','AlienB','Alien','Dish'),('RockMoon','Meteor'),('FlowerGlow','CrystalGreen','FlowerGlow'),('CrystalGreen','CrystalPink','CrystalOrange'),('MountMoon',),B('Dish','Dome','Rocket','Dome','Rocket','Crater','Dish','Dish','AlienB','Crater','Rocket')),[pal('#6a6480','#7c7694','#3a354c','#a8a2c0'),pal('#a0522a','#b4633a','#55290f','#d9a05a'),pal('#2a5a86','#3a6c9a','#16304e','#4fb0e0'),pal('#4a2a86','#5c38a0','#241446','#b06aff')],pal('#4b5478','#8d94a6','#2b303c','#aab4d0'),'void',('#1b1440','#2a1c66','#5a3ad0','#b89aff','#5a3ad0','#b89aff')),
 3:((1,-1),mp(('SnowPine','SnowPine','IceSpike'),('RockIce',),('FlowerBlue','CrystalMint','FlowerWhite'),('CrystalMint','CrystalBlue'),('MountIce',),B('Gear','Igloo','Pipe','Pipe','Gear','IceSpike','Snowman','Gear','Snowman','Pot','Gear')),[pal('#c4dcf0','#d6e8f8','#5f86ac','#8fb0d0'),pal('#7fb8d8','#93c6e2','#3f6f94','#cfe6f4'),pal('#6a7f9c','#7a90ae','#3a4a64','#b8531a'),pal('#8a94c8','#9ca6d8','#4a5288','#e0e8ff')],pal('#b4d0e8','#d0e2f2','#5f86ac','#8fa4bc'),'ice',('#8fd0f0','#a8dcf6','#c8ecfc','#ffffff','#7cc8f0','#e8f8ff')),
 4:((-1,-1),mp(('FireTree','Spire','DeadTree'),('RockHell','RockRed'),('CrystalRed','RockHell'),('CrystalRed','CrystalOrange'),('MountHell','MountLava'),B('Spire','SkullRock','SkullRock','Oven','ChainPost','Rib','ChainPost','ChainPost','Spire','Pot','Spire')),[pal('#5a1c20','#6c262a','#5a2422','#a03a1c'),pal('#3f2a30','#503640','#46282c','#8a4a3a'),pal('#7a2a14','#8e361c','#64281a','#d9661c'),pal('#38102a','#4a1838','#46142e','#c2243a')],pal('#46262c','#5a3038','#1f0f14','#7a3a34'),'lava',('#ff5a0a','#ff7a14','#ffa01e','#ffe07a','#ff6a10','#ffc84a')),
 5:((1,1),mp(('GoldTree','PinkTree','CloudRock','GoldTree','PinkTree'),('CloudRock',),('FlowerWhite','FlowerPink','FlowerYellow'),('CrystalGold','CrystalPink','CrystalBlue'),('MountHeaven',),B('Column','Arch','BigHarp','Cherub','Column','CloudRock','Column','Cherub','PinkTree','Fountain','Column')),[pal('#fff0d0','#fff8e4','#e0b870','#ffd98a'),pal('#d8f0ff','#e8f8ff','#90bcdc','#ffe6a8'),pal('#ffdcf2','#ffe9f8','#d898c0','#fff4e0'),pal('#fff8e0','#ffffff','#e6c25a','#ffe08a')],pal('#fff4dc','#ffffff','#e0b870','#f4d79c'),'cloud',('#dceeff','#eaf5ff','#f6fbff','#ffffff','#7dd8ff','#ffffff'))}
WAT=('#1484d8','#2aa4ea','#63c8f5','#e8f8ff','#1f9be6','#a9e4fb')
# every world has its own four caves: the same rooms in the colours of the zones (stone, dark stone, crystals)
CAVES={2:(('#6a6480','#3f3a54','#8dff3a'),('#9a5230','#5f3016','#ffb02e'),('#2f6494','#1a385a','#4fe3ff'),('#4f3090','#2a1850','#ff6ae0')),
 3:(('#9fc0de','#6a90b4','#4fe3ff'),('#7fb8d8','#477a9e','#7dffe0'),('#6a7f9c','#40526e','#ff8a2e'),('#8a94c8','#525a92','#c9a2ff')),
 4:(('#642a28','#3e1719','#ff5a14'),('#58404a','#33242b','#ff3a1a'),('#70301e','#421a12','#ffc02e'),('#541a38','#300e22','#ff3a6a')),
 5:(('#fbe6bc','#e2bf84','#ffe12e'),('#d4eafa','#9fc6e0','#7df0ff'),('#ffd6ef','#dda6cf','#ff7ad2'),('#fff2cc','#e6c25a','#7df0ff'))}
for _w,_c in CAVES.items():
    for _k,_q in zip(('Cave','CaveSand','CaveNeon','CaveLava'),_c): P_[_k+str(_w)]=lambda q=_q:props.cave(*q); T[_w][1][_k]=_k+str(_w)
import style; style.install(P_)
import trees; trees.install(P_)
def arenas(J):
    """the old pens became arenas: the same places, one model for every world"""
    n=J['id']; k='Arena%d'%n
    if 'Pen' in J['kinds']:
        i=J['kinds'].index('Pen'); J['kinds'][i]=k
        for p in J['props']:
            if p[0]==i+1: p[5:8]=[1,1,1]
    J['signs']={**{q:v for q,v in J['signs'].items() if q!='Pen' and not q.startswith('Arena')},k:[dict(t=t,p=[x,z,-y],h=h,c=c,w=q) for t,x,y,z,h,c,q in props.SIGNS[k]]}; return J
GROUND='ground' in sys.argv
def main(n):
    sys.argv=['world.py','x']; import world as w, pack; assert n in(1,2,3,4,5); mx=my=1; mapn={}; sea='water'; wc=None
    if n>1:
        (mx,my),mapn,zc,hub,sea,wc=T[n]
        for k,v in zip(Z,zc): w.ZC[k]=v
        w.ZC['Hub']=hub; w.ZC['Island']=zc[1]
    base=[{'n':k} for k in ()]; kinds=[]; P=[]; Br=[]; swap=0; pl=set()
    for name,x,y,z,a,s in w.PR:
        s=s if isinstance(s,tuple) else (s,)*3; t=w.top(x,y); zn=t[1] if t else 'Hub'; m=mapn.get(name,name)
        if m!=name:   # keep the checked footprint: scale the new prop to the old one's circle
            r=lambda q:max(math.hypot(*c) for c in mapcheck.shape(q)[1].exterior.coords); k=min(1.0*r(name)/r(m),1.25*mapcheck.shape(name)[2]/mapcheck.shape(m)[2]); s=tuple(v*k for v in s); swap+=1
        zi={'Meadow':1,'Beach':2,'Arcade':3,'Lava':4,'Island':2}.get(zn,0); yaw=math.degrees(math.atan2(S(a)*my*1.0,C(a)*mx)) if 0 else (a if (mx,my)==(1,1) else -a if mx*my<0 and mx<0 else 180-a if mx*my<0 else a+180)
        if name.startswith('Egg') and name!='EggShop' or name in('Cloud','Sun'): continue
        r=[round(x*mx,2),round(z,2),round(-y*my,2),round(yaw%360,1)]
        if name in('Coins','Crate','PiggyBank','ChestSecret') or name=='Chest' and zi: Br.append([name,*r,zi,round(s[0],3)]); continue
        if m not in kinds: kinds.append(m)
        P.append([kinds.index(m)+1,*r,round(s[0],3),round(s[2],3),round(s[1],3)])
    ry=lambda a:(a if (mx,my)==(1,1) else -a if mx<0<my else 180-a if my<0<mx else a+180)%360; pt=lambda x,y,z:[round(float(v),2) for v in(x*mx,z,-y*my)]
    order={'Meadow':1,'Beach':2,'Arcade':3,'Lava':4}
    J=dict(id=n,sea=sea,seaY=float(w.SEA),seaColor=(wc or WAT)[0],kinds=kinds,props=P,br=Br,fx=[[k,*pt(x,y,z)] for k,x,y,z in w.BUBBLES],eggs=[[order[z],*pt(x,y,q),ry(a)] for z,x,y,q,a in w.EGGS],show=[[1+i//3,1+i%3*2,*pt(x,y,q),ry(a)] for i,(_,x,y,q,a) in enumerate(w.SHOW)],pens=[pt(x,y,z) for x,y,z,a in w.PENS],spawn=pt(0,-43*1.7,w.LAND*1.0+4),lava=[[round(float(h),2),*[round(float(v),1) for v in(p.centroid.x*mx,-p.centroid.y*my,math.sqrt(p.area/math.pi)*.86)]] for p,h in w.LAVA],signs={k:[dict(t=t,p=[x,z,-y],h=h,c=c,w=q) for t,x,y,z,h,c,q in L] for k,L in props.SIGNS.items()})
    for k in order: # arrival point of a zone = in front of its egg
        z,x,y,q,a=next(e for e in w.EGGS if e[0]==k); d=34; J.setdefault('zones',[]).append(pt(x+S(a)*d,y-C(a)*d,q-9+4))
    fl=[]
    for z,p,t,b,_ in w.FL:
        T_=w.tris(p.simplify(.4)); fl.append([order.get(z,2 if z=='Island' else 0),round(float(t),2),round(float(b),2),[round(float(v),1) for tr in T_ for q in tr for v in(q[0]*mx,-q[1]*my)]])
    J['floors']=fl; arenas(J); (len(sys.argv)>2 or GROUND) or json.dump(J,open(f'../game/data/World{n}.json','w'),separators=(',',':'))
    m,F=w.ground(); L={'Body':m.L['Body'],'Line':m.L['Line'],'Floor':F.L['Floor'],'Water':[(t,c) for t,c in F.L['Water'] if len(t) and np.ptp(t)<9000],'Lava':F.L['Lava']}; out=[]
    if wc:
        W=np.array([hexc(h) for h in WAT]); N=np.array([hexc(h) for h in wc]); L['Water']=[(t,N[np.argmin(np.abs(W[None]-np.asarray(c).reshape(-1,3)[:1,None]).sum(2),1)]) for t,c in L['Water']]
        if sea in('void','cloud'): L['Water']=[(t,c) for t,c in L['Water'] if len(t) and t[...,2].min()>w.SEA+1.5]
    import glob,os
    for f in glob.glob(f'{pack.OUT}/Ground/W{n}_*.txt'): os.remove(f)
    G=330; cells={}
    for k,v in L.items():
        if not v: continue
        A=np.concatenate([t for t,_ in v]); c=np.concatenate([np.broadcast_to(c,(len(t),3)) for t,c in v]); A=np.stack([A[...,0]*mx,A[...,2],-A[...,1]*my],-1); A=A[:,::-1] if mx*my<0 else A; g=np.floor(A.mean(1)[:,[0,2]]/G).astype(int)
        for u in np.unique(g,axis=0): i=(g==u).all(1); cells.setdefault(tuple(int(q) for q in u),[]).append((k,A[i],c[i]))
    tot=0
    for (i,j),v in cells.items(): s,t=pack.save(f'Ground/W{n}_{i}_{j}'.replace('-','m'),v,400000); tot+=s; big=s>190000; big and print('big',i,j,s)
    print('world',n,len(P),'props',len(kinds),'kinds',len(Br),'breakables',len(cells),'ground cells',tot//1024,'KB ground',os.path.getsize(f'../game/data/World{n}.json')//1024,'KB json, replaced',swap)
if __name__=='__main__': main(int(sys.argv[1]))
