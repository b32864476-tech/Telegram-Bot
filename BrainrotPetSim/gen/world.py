"""The big map. python world.py layout -> ../out/world.json (Roblox coordinates); python world.py <view> -> ../out/map_<view>.png
Rivers are gaps between land pieces: one water plane shows through. Blender axes: X right, Y north, Z up. Roblox = (x, z, -y)."""
import sys,os,json,math,random,numpy as np
from shapely.geometry import Polygon,LineString,Point,box as rect
from shapely.ops import unary_union
import shapely
from props import *
R=random.Random(7); SEA=.5; LAND=4
ZC={'Meadow':dict(f='#1d8a30',f2='#27a03c',c='#7a4a22',p='#c79a55'),'Beach':dict(f='#d9a93c',f2='#e8bd55',c='#a8743a',p='#8a5226'),'Arcade':dict(f='#3a2a86',f2='#4a38a4',c='#221a4e',p='#1f8fd0'),'Lava':dict(f='#4a2226',f2='#5e2b2c',c='#231417',p='#b8481c'),'Hub':dict(f='#2a9a45',f2='#8d94a6',c='#59606f',p='#b9bfcc'),'Island':dict(f='#d9a93c',f2='#1d8a30',c='#a8743a',p='#8a5226')}
def blob(cx,cy,rx,ry,n=15,j=.12,seed=1): q=random.Random(seed); return Polygon([(cx+C(360*i/n)*rx*q.uniform(1-j,1+j),cy+S(360*i/n)*ry*q.uniform(1-j,1+j)) for i in range(n)]).buffer(0)
def wavy(pts,w,n=9,amp=7,seed=1):
    q=random.Random(seed); L=LineString(pts); return LineString([(p.x+q.uniform(-amp,amp)*(0<i<n),p.y+q.uniform(-amp,amp)*(0<i<n)) for i in range(n+1) for p in [L.interpolate(i/n,normalized=True)]]).buffer(w,join_style=2,cap_style=2)
# --- land, rivers
CONT=blob(0,0,735,660,30,.05,3); HUBR=92; MOAT=Point(0,0).buffer(HUBR+24,quad_segs=5); HUB=Point(0,0).buffer(HUBR,quad_segs=5)
RN=wavy([(0,95),(20,240),(0,500)],15,9,8,1); RS=wavy([(0,-95),(-22,-260),(12,-720)],17,11,9,2); RW=wavy([(-95,0),(-300,18),(-800,-10)],15,11,8,3); RE=wavy([(95,0),(300,-16),(800,12)],15,11,8,4); LAKE=blob(0,475,72,48,12,.08,5); POND=blob(-330,-150,42,30,11,.1,6); OAS=blob(300,-190,46,32,11,.1,7)
WATER=unary_union([MOAT,RN,RS,RW,RE,LAKE,POND,OAS]); LANDP=CONT.difference(WATER)
QUAD={'Lava':rect(-900,0,0,900),'Arcade':rect(0,0,900,900),'Meadow':rect(-900,-900,0,0),'Beach':rect(0,-900,900,0)}
FL=[]   # (zone, polygon, top, bottom, colour key)
def polys(g): return [p for p in getattr(g,'geoms',[g]) if p.geom_type=='Polygon' and p.area>60]
for z,q in QUAD.items(): FL+=[(z,p,LAND,-6,'f') for p in polys(LANDP.intersection(q))]
FL.append(('Hub',HUB,LAND,-6,'f'))
PR=[]   # (prop, x, y, z, yaw, scale)
def put(n,x,y,z=LAND,a=0,s=1): PR.append((n,x,y,z,a%360,s)); return PR[-1]
STA=[]
def level(z,p,top,bot,st,run=1):
    """raised terrace; st = directions (deg) where stairs leave it"""
    ex=[]
    for a in st:
        c=p.centroid; e=p.exterior.intersection(LineString([(c.x,c.y),(c.x+C(a)*900,c.y+S(a)*900)])); e=e if e.geom_type=='Point' else e.geoms[0]; o=np.array((e.x,e.y)); d=np.array((C(a),S(a))); w=np.array((-d[1],d[0])); f=o+d*(5 if run==1 else 1.5); ex.append(Polygon([f+w*17,f-w*17,f-w*17-d*30,f+w*17-d*30])); k=(top-bot)/10; STA.append((*f,bot,a+90,k)); PR.append(('Stairs',f[0],f[1],bot,(a+90)%360,(1 if run==1 else .8,k*run,k)))
    p=max(polys(unary_union([p]+ex).buffer(0).intersection(CONT.buffer(-16)).difference(WATER.buffer(9))),key=lambda g:g.area); FL.append((z,p,top,bot-1,'f')); return p
M1=level('Meadow',blob(-330,-330,120,84,14,.1,11).difference(POND.buffer(12)),14,LAND,(60,)); M2=level('Meadow',blob(-370,-350,62,44,11,.1,12),24,14,(30,))
B1=level('Beach',blob(340,-330,96,66,13,.1,13),12,LAND,(130,))
A1=level('Arcade',blob(300,215,190,120,16,.08,14),14,LAND,(215,300)); A2=level('Arcade',blob(350,245,105,68,13,.08,15),26,14,(200,)); 
L1=level('Lava',blob(-300,220,195,125,16,.08,16),16,LAND,(325,240)); L2=level('Lava',blob(-345,250,120,78,13,.08,17),30,16,(320,)); L3=level('Lava',blob(-385,275,60,44,11,.08,18),44,30,(290,))
NP=blob(0,585,135,62,14,.08,19); FL.append(('Hub',NP,40,LAND-8,'f')); NP2=blob(0,606,92,34,11,.08,23); FL.append(('Hub',NP2,66,39,'f'))
# climbs: a mountain you walk up in every zone, stairs turn around it
def climb(z,cx,cy,r0,n,h,a0,seed,turn=62):
    b=LAND
    for i in range(n): P_=level(z,blob(cx,cy,r0*(1-.235*i),r0*(1-.235*i)*.93,13,.03,seed),b+h,b,(a0+turn*i,),.5); b+=h
    return P_,b
T1,H1=climb('Meadow',-560,-200,112,4,12,20,51); T2,H2=climb('Beach',545,-250,100,4,12,150,61); T3,H3=climb('Arcade',560,210,104,4,12,20,71); T4,H4=climb('Lava',-560,190,104,4,12,160,81)
ISL=[]
for i,(cx,cy,r) in enumerate(((170,-800,64),(285,-770,26),(-200,-790,38))): FL.append(('Island',blob(cx,cy,r*1.2,r*.8,12,.1,30+i),LAND,-6,'f')); FL.append(('Island',blob(cx+4,cy+2,r*.75,r*.5,10,.12,40+i),LAND+3,LAND-1,'f2'))
POOL0=0
# lava lakes on the plateaus
LAVA=[(blob(-255,185,42,26,11,.12,21),16),(blob(-320,275,34,20,10,.12,22),30)]
DECO=[]  # flat patches (zone colour key, polygon, z)
def road(z,pts,w,h=LAND,seed=1,k='p'): DECO.append((z,wavy(pts,w,max(2,int(LineString(pts).length/40)),2.5,seed),h))
DECO.append(('Hub',Point(0,0).buffer(74,quad_segs=5).difference(Point(0,0).buffer(20,quad_segs=5)),LAND))
for z,s_ in (('Meadow',(-1,-1)),('Beach',(1,-1)),('Arcade',(1,1)),('Lava',(-1,1))): road(z,[(s_[0]*83,s_[1]*83),(s_[0]*150,s_[1]*140)],9,seed=3)
road('Meadow',[(-150,-140),(-250,-235)],9); road('Meadow',[(-150,-140),(-98,-230),(-96,-430)],7,seed=2); road('Beach',[(150,-140),(262,-262)],9); road('Beach',[(150,-140),(110,-300),(130,-450)],8,seed=2); road('Arcade',[(150,140),(170,135)],9); road('Lava',[(-150,140),(-165,140)],9)
RING=[(Point(0,0).buffer(58,quad_segs=5).difference(Point(0,0).buffer(54,quad_segs=5)),LAND)]+[(LineString([(C(a)*26,S(a)*26),(C(a)*54,S(a)*54)]).buffer(2,cap_style=2),LAND) for a in range(0,360,45)]
_d={}; [_d.setdefault((z,h),[]).append(p) for z,p,h in DECO]; DECO=[(z,unary_union(v),h) for (z,h),v in _d.items()]
# --- props
for a in (45,135,225,315): put('Bridge',C(a)*(HUBR+12),S(a)*(HUBR+12),LAND-.6,a,(.86,1.15,1))
put('Fountain',0,0); put('Shop',-24,31,LAND,30); put('EggShop',24,31,LAND,-30); put('UpgradeShop',42,12,LAND,-62); put('Altar',0,46,LAND,0); put('Board',-45,3,LAND,84); put('Board',-42,17,LAND,66); put('Board',-46,-11,LAND,102); put('Board',-41,-25,LAND,122); put('Wheel',44,-10,LAND,-100); put('Chest',34,-32,LAND,-40,1.4); [put('Portal',x,-60,LAND,160,.8) for x in(-14,)]; put('Portal',14,-60,LAND,200,.8)
[put('Lamp',C(a)*78,S(a)*78) for a in(20,70,110,160,200,250,290,340)]; [put('CubeTree',C(a)*84,S(a)*84,LAND,a,.8) for a in(0,90,180,270)]; [put(R.choice(('FlowerPink','FlowerYellow','FlowerBlue','Bush')),C(a)*(80+R.uniform(-2,6)),S(a)*(80+R.uniform(-2,6)),LAND,a,1.3) for a in range(8,360,13) if min(abs((a-b+180)%360-180) for b in(45,135,225,315))>11]
for n,x,y in(('GateMeadow',-128,-124),('GateBeach',128,-124),('GateArcade',128,124),('GateLava',-128,124)): put(n,x,y,LAND,{'GateMeadow':135,'GateBeach':225,'GateArcade':315,'GateLava':45}[n])
put('RopeBridge',-300,16,LAND,90,1); put('Bridge',300,-13,LAND-.6,90,(.95,1,1)); put('RopeBridge',-16,-250,LAND,0,1.1); put('Bridge',14,225,LAND-.6,0,(.95,1,1)); put('Bridge',-640,-2,LAND-.6,90,(.95,1,1)); put('RopeBridge',640,4,LAND,90)
CAVES=[]
# egg plazas: big pedestal with a spinning egg, three small ones with the pets inside
EGGP={'Meadow':('CapybarelloTosterino','GattinoCactusini','PinguinoGelatoni'),'Beach':('ScorpionoEspressono','LupoMotorupo','MurenaTrombonena'),'Arcade':('RagnoLampadagno','RinoceroTamburo','MammutoAspirauto'),'Lava':('PipistrelloOmbrellello','GorilloFrigorillo','ToroMartelloro')}; EGGS=[]; SHOW=[]
def plaza(z,x,y,a):
    f=lambda u,w: (x+u*C(a)-w*S(a),y+u*S(a)+w*C(a)); put('Pedestal'+z,x,y,LAND,a); put('Egg'+z,x,y,LAND+9.4,a); EGGS.append((z,x,y,LAND+9.4,a)); DECO.append((z,Point(x,y).buffer(26,quad_segs=4),LAND))
    for u,w,n in zip((-15,0,15),(-7,-15,-7),EGGP[z]): p=f(u,w); put('Stand'+z,*p,LAND,a); SHOW.append((n,*p,LAND+3.3,a))
# waterfalls
def edge(p,a): c=p.centroid; e=p.exterior.intersection(LineString([(c.x,c.y),(c.x+C(a)*900,c.y+S(a)*900)])); e=e if e.geom_type=='Point' else e.geoms[0]; return e.x,e.y
def falls(p,a,top,bot,w,n='Waterfall',pool=True):
    x,y=edge(p,a); x-=C(a)*0; q=Point(x,y); e=p.exterior; t=e.project(q); u,v_=e.interpolate(t-4),e.interpolate(t+4); nx,ny=v_.y-u.y,-(v_.x-u.x); l=math.hypot(nx,ny); nx/=l; ny/=l
    if p.contains(Point(x+nx,y+ny)): nx,ny=-nx,-ny
    x+=nx*1.6; y+=ny*1.6; put(n,x,y,bot,math.degrees(math.atan2(ny,nx))+90,(w,1.1,(top-bot+.2)/30.3))
    if pool: (POOLS if n=='Waterfall' else LAVA).append((blob(x+nx*11,y+ny*11,w*13,14,10,.1,int(abs(x))),bot))
POOLS=[]; falls(NP,270,40,SEA,2.6,pool=False); falls(NP,232,40,SEA,1.2,pool=False); falls(NP,308,40,SEA,1.2,pool=False); falls(NP2,270,66,40,1.7); falls(NP2,205,66,40,.8); falls(NP2,335,66,40,.8)
falls(M2,75,24,14,1.1); falls(M1,120,14,LAND,1.0); falls(B1,175,12,LAND,1.0); falls(A1,190,14,LAND,1.0); falls(A2,255,26,14,1.1)
[put(n,x,y,40,a,k) for n,x,y,a,k in(('Pine',-104,565,0,1.2),('Pine',102,568,40,1.2),('Oak',-112,595,0,1),('Oak',110,600,80,1.1),('CubeTree',-76,552,0,.8),('CubeTree',74,550,0,.8))]; [put('Pine',x,y,66,x,1) for x,y in((-58,612),(56,614),(-30,622),(30,624))]
if 0: x,y=edge(M1,48+60); put('Waterfall',x,y,SEA+3.4,108+90,(.9,1,.36)); falls(L2,262,30,16,1.2,'LavaFall'); falls(L1,285,16,LAND,1.2,'LavaFall'); falls(L3,215,44,30,1.1,'LavaFall')
if 0: x,y=edge(L2,262); put('LavaFall',x,y,16,352,(1.3,1,.5)); x,y=edge(L1,285); put('LavaFall',x,y,LAND,15,(1.3,1,.42)); x,y=edge(L3,215); put('LavaFall',x,y,30,305,(1.2,1,.5))
# meadow: pens, farm, play yard
PENS=[(-172,-196,LAND,0),(-222,-120,LAND,0),(-128,-330,LAND,0),(-128,-385,LAND,0),(-190,-420,LAND,0),(-70,-180,LAND,0),(-64,-330,LAND,0),(-66,-390,LAND,0)]
for x,y,z,a in PENS: put('Pen',x,y,z,a)
put('Windmill',-385,-355,24,40); plaza('Meadow',-190,-250,150); put('Trampoline',-270,-62); put('Trampoline',-250,-50,LAND,0,.7); put('WaterWheel',-345,-24,LAND,0); put('Dock',-330,-116,LAND,0,.7); put('Treadmill',-205,-62,LAND,160); put('Treadmill',-194,-60,LAND,160); put('Treadmill',-183,-58,LAND,160); put('JumpPad',-262,-222,LAND,45); put('Chest',-350,-325,24,50)
# beach
plaza('Beach',190,-172,215); put('SandCastle',215,-95,LAND,-30,1.2); put('Fork',345,-330,12,-30,1.4); put('Fusilli',395,-110,LAND,0,1.3); put('Fusilli',160,-330,LAND,0,1.1); [put('Umbrella',x,y,LAND,a) for x,y,a in((70,-420,20),(110,-440,-10),(170,-425,30),(210,-400,0),(80,-180,40),(250,-60,0))]; put('Dock',70,-626,LAND-.5,0,1.2); put('Boat',98,-676,SEA,20); put('Cannon',135,-600,LAND,180-180); put('PiggyBank',236,-300,LAND,-60,2); put('Boat',330,-190,SEA,60,.7); put('Trampoline',205,-255,LAND,0,.8); put('Chest',330,-300,12,-40)
# arcade
plaza('Arcade',175,95,0); [put('ArcadeA' if i%2 else 'ArcadeB',205+i*15,248-i*3,14,8,1.3) for i in range(5)]; put('Joystick',255,165,14,-20,1.1); [put('NeonTower',x,y,z,0,s) for x,y,z,s in((420,280,26,1.5),(390,300,26,1.1),(450,250,26,1),(140,290,LAND,.9),(80,170,LAND,.7))]; [put('ObbyPad' if i%2 else 'ObbyPadBlue',300+C(i*32)*42,235+S(i*32)*30 if 0 else 250+S(i*32)*28,32+i*4.4,i*20) for i in range(10)]; [put('Hoop',400,130+i*22,LAND+14+i*7,80) for i in range(4)]; put('JumpPad',380,110,LAND,0,1.4); put('Treadmill',215,190,14,30); put('Treadmill',228,184,14,30); put('Chest',350,265,26,-20,1.3)
# lava
plaza('Lava',-178,80,0); put('Oven',-235,265,16,20,1.4); put('Pot',-200,225,16,0,1.1); put('Pot',-300,235,30,0,.9); put('MountLava',-400,295,40,0,(.9,.8,1)); [put('ObbyPad',-255+x,185+y,19+z,20*x) for x,y,z in((-26,-6,0),(-10,2,1.5),(8,-3,3),(25,3,1))]; put('Chest',-345,232,30,20,1.4); [put('CrystalOrange',x,y,z,0,s) for x,y,z,s in((-140,240,LAND,1.4),(-420,150,LAND,1.6),(-360,215,30,1),(-215,155,16,1.2),(-80,190,LAND,1),(-280,300,16,1.3))]; put('Cannon',-190,60,LAND,60)
# summits, caves and far corners
put('Chest',-560,-200,H1,30,1.6); put('Banner',-545,-215,H1); put('Windmill',-500,-420,LAND,30,.9); put('Fork',545,-250,H2,0,1.2); put('Chest',560,-240,H2,-40,1.6); put('Joystick',560,210,H3,20,.8); put('Chest',575,190,H3,-20,1.5); put('Chest',-545,172,H4,20,1.5)
for n,x,y,a in(('Cave',-470,-330,60),('Cave',-250,-520,20),('CaveSand',420,-440,-40),('CaveSand',480,-90,-100),('CaveNeon',470,400,200),('CaveNeon',200,440,170),('CaveLava',-430,410,160),('CaveLava',-180,420,190)): put(n,x,y,LAND-.4,a,.8); CAVES.append((x,y)); put('ChestSecret' if n in('CaveNeon','CaveLava') else 'Chest',x-S(a)*14,y+C(a)*14,LAND,a,1.2)
road('Meadow',[(-250,-235),(-400,-300),(-470,-285)],7,seed=5); road('Beach',[(262,-262),(400,-300),(430,-400)],7,seed=6); road('Arcade',[(150,140),(110,300),(190,410)],7,seed=7); road('Lava',[(-150,140),(-110,300),(-175,390)],7,seed=8)
# islands
put('Lighthouse',185,-792,LAND+3,0,1.2); put('ChestSecret',152,-800,LAND+3,0,1.5); put('Palm',135,-790,LAND,40,1.2); put('Palm',215,-815,LAND,200,1.1); put('Palm',290,-772,LAND,100); put('ChestSecret',-198,-788,LAND+3,20,1.3); put('Palm',-180,-800,LAND,0); put('Palm',-224,-784,LAND,160,1.1); [put('ObbyPad' if i%2 else 'ObbyPadBlue',-120-i*12,-655-i*18,LAND+2+2*math.sin(i),i*15) for i in range(6)]; put('Dock',170,-752,LAND-.5,180,.5)
# borders: low mountains along the coast, open at rivers and at the southern bays
Lr=CONT.buffer(-30).exterior; N=int(Lr.length/50)
for i in range(N):
    p=Lr.interpolate(i*Lr.length/N); a=math.degrees(math.atan2(p.y,p.x))
    if WATER.distance(p)<36 or (p.y<-300 and -75<a+0<-28 and False) or (p.y<-430 and 20<p.x<390) or (p.y<-540 and p.x>-150): continue
    k=('MountLava' if i%4==0 else 'MountNeon') if False else None; n={(-1,-1):('MountA','MountB'),(1,-1):('MountSand','MountSand'),(1,1):('MountNeon','MountNeon'),(-1,1):('MountLava','MountDark')}[(1 if p.x>0 else -1,1 if p.y>0 else -1)][i%2]; put(n,p.x,p.y,LAND-1,a+90+R.uniform(-14,14),R.uniform(.85,1.2))
PROPS['MountDark']=lambda:mountain('#3a2226','#26161a','#6a2a22',6)
# scatter with rejection
OCC=[(x,y,{'Pen':31,'Bridge':26,'RopeBridge':26,'Stairs':26,'Shop':20,'EggShop':20,'UpgradeShop':20,'Fountain':20,'Oven':24,'Windmill':16,'Joystick':18,'SandCastle':18,'Pot':16,'Altar':17,'Dock':22,'Waterfall':34,'LavaFall':24,'WaterWheel':18,'NeonTower':13,'Portal':12,'Wheel':12,'PedestalMeadow':34,'PedestalBeach':34,'PedestalArcade':34,'PedestalLava':34}.get(n,40 if n.startswith('Mount') else 32 if n.startswith('Cave') else 11)) for n,x,y,*_ in PR]; _d={}; [_d.setdefault((z,h),[]).append(p) for z,p,h in DECO]; DECO=[(z,unary_union(v),h) for (z,h),v in _d.items()]; ROADS=unary_union([p for _,p,_ in DECO]); LV=unary_union([p for p,_ in LAVA+POOLS])
def top(x,y):
    q=Point(x,y); b=[(t,z,p) for z,p,t,_,_ in FL if p.contains(q)]; return max(b,key=lambda k:k[0]) if b else None
def scatter(z,names,n,s=(.8,1.3),r=7,seed=1):
    q=random.Random(seed); X={'Lava':(-720,-20,20,640),'Arcade':(20,720,20,640),'Meadow':(-720,-20,-640,-20),'Beach':(20,720,-640,-20)}[z]; k=0
    for _ in range(n*40):
        if k>=n: break
        x,y=q.uniform(*X[:2]),q.uniform(*X[2:]); t=top(x,y)
        if not t or t[1]!=z or t[2].exterior.distance(Point(x,y))<6 or WATER.distance(Point(x,y))<5 or ROADS.distance(Point(x,y))<r*.6 or LV.distance(Point(x,y))<6 or any((x-a)**2+(y-b)**2<(c+r)**2 for a,b,c in OCC): continue
        put(q.choice(names),x,y,t[0],q.uniform(0,360),q.uniform(*s)); OCC.append((x,y,r*.7)); k+=1
FIRST=len(PR)
scatter('Meadow',('Pine','Oak','CubeTree','Pine','Oak'),230); scatter('Meadow',('Bush','FlowerPink','FlowerYellow','FlowerBlue','Rock'),320,(.9,1.6),3,2); scatter('Meadow',('Coins','Crate','Coins','PiggyBank'),55,(1,1.3),5,3)
scatter('Beach',('Palm',),160,(.9,1.35)); scatter('Beach',('RockSand','Bush','Fusilli'),100,(.5,.9),5,2); scatter('Beach',('Coins','Crate','Coins','PiggyBank'),55,(1,1.3),5,3)
scatter('Arcade',('Mushroom','CrystalBlue','CrystalPink','NeonTower'),125,(.7,1.3)); scatter('Arcade',('RockDark','LampBlue','CrystalPink'),120,(.6,1),4,2); scatter('Arcade',('Coins','Crate','PiggyBank'),55,(1,1.3),5,3)
scatter('Lava',('DeadTree','CrystalOrange','RockRed','DeadTree'),165,(.8,1.5)); scatter('Lava',('RockRed',),40,(.4,.9),4,2); scatter('Lava',('Coins','Crate','PiggyBank'),55,(1,1.3),5,3)
for p,n in((POND,7),(LAKE,8),(OAS,5)):
    q=random.Random(n)
    for _ in range(n): x0,y0,x1,y1=p.bounds; x,y=q.uniform(x0+12,x1-12),q.uniform(y0+12,y1-12); p.buffer(-8).contains(Point(x,y)) and y<500 and put('Lily',x,y,SEA+.1,q.uniform(0,360),1.3)
CL=random.Random(5); [put('Cloud',C(a)*CL.uniform(560,800),S(a)*CL.uniform(520,760)+80,CL.uniform(120,210),CL.uniform(-20,20),CL.uniform(1.2,2.2)) for a in range(0,180,16)]
# hub life: more trees, benches of flowers, top-3 podium
[put(n,C(a)*q,S(a)*q,LAND,a,k) for a,q,n,k in((12,66,'Oak',.7),(168,66,'Oak',.7),(192,70,'CubeTree',.7),(-12,70,'CubeTree',.7),(75,72,'Pine',.8),(105,72,'Pine',.8),(-75,72,'Pine',.7),(-105,72,'Pine',.7))]; [put('Lamp',C(a)*36,S(a)*36) for a in range(22,382,45)]; [put('StandLava',x,36,LAND,0,k) for x,k in((-11,.9),(0,1.15),(11,.8))]
[put('StandMeadow',x,y,LAND,a) for x,y,a in((-30,-34,20),(0,-40,0),(30,-34,-20))]
[put('Bench',C(a)*25,S(a)*25,LAND,a-90+180) for a in range(0,360,45) if a%180!=90]; [put('Planter',C(a)*q,S(a)*q,LAND,a+90) for q in(52,) for a in range(22,360,45)]; [put('Planter',C(a)*70,S(a)*70,LAND,a+90) for a in range(30,390,30)]; [put('Banner' if i%2 else 'BannerBlue',C(a)*62,S(a)*62,LAND,a+90) for i,a in enumerate(range(15,375,30))]; [put(n,x,y,LAND,a) for n,x,y,a in(('StallRed',-58,34,60),('StallGreen',58,34,-60),('StallGreen',-60,-38,125),('StallRed',60,-38,-125),('StallRed',-22,-52,160),('StallGreen',24,-52,200))]
# --- the world is stretched: bigger hub (D), then everything times G. Small things stay close to player size
D,G=40,1.7; K={'Lamp':.5,'LampBlue':.5,'Coins':.5,'Crate':.45,'PiggyBank':.48,'FlowerPink':.55,'FlowerYellow':.55,'FlowerBlue':.55,'Bush':.65,'Chest':.5,'ChestSecret':.5,'Treadmill':.48,'Trampoline':.55,'JumpPad':.5,'Rock':.7,'RockRed':.7,'RockDark':.7,'RockSand':.7,'Umbrella':.55,'Lily':.8,'Hoop':.7,'Cannon':.55,'Mushroom':.8,'Shop':.46,'EggShop':.46,'UpgradeShop':.46,'Altar':.55,'Board':.5,'Wheel':.46,'Portal':.6,'ArcadeA':.42,'ArcadeB':.42,'Fountain':.8,'Bench':.42,'Planter':.5,'Banner':.6,'BannerBlue':.6,'StallGreen':.48,'StallRed':.48,'GateMeadow':.75,'GateBeach':.75,'GateArcade':.75,'GateLava':.75,'WaterWheel':.8,'Windmill':.9,'SandCastle':.7,'Pen':(1,1,.42),'Bridge':(1.12,.85,.8),'RopeBridge':(1.12,.8,.65)}; K.update({a+z:.7 for a in('Pedestal','Egg','Stand') for z in('Meadow','Beach','Arcade','Lava')})
def warp(x,y): q=math.hypot(x,y); k=((q+D)/q if q>HUBR else (HUBR+D)/HUBR)*G; return x*k,y*k
def wg(g,seg=22): return shapely.transform(shapely.segmentize(g,seg),lambda A:np.array([warp(*a) for a in A])).buffer(0)
def mul(s,k): s=s if isinstance(s,tuple) else (s,)*3; k=k if isinstance(k,tuple) else (k,)*3; return tuple(a*b*G for a,b in zip(s,k))
_c=PR[:]; PR.clear(); [PR.append((n,*warp(x,y),(z-(9.4*.3 if n[:3]=='Egg' and n!='EggShop' else 0))*G,a,mul(s,K.get(n,1)))) for n,x,y,z,a,s in _c]
FL=[(z,wg(q),t*G,b*G,k) for z,q,t,b,k in FL]; DECO=[(z,wg(q),h*G) for z,q,h in DECO]; LAVA=[(wg(q),h*G) for q,h in LAVA]; POOLS=[(wg(q),h*G) for q,h in POOLS]; RING=[(wg(q),h*G) for q,h in RING]; PENS=[(*warp(x,y),z*G,a) for x,y,z,a in PENS]; EGGS=[(z,*warp(x,y),(q-9.4*.3)*G,a) for z,x,y,q,a in EGGS]; SHOW=[(n,*warp(x,y),(q-3.3*.3)*G,a) for n,x,y,q,a in SHOW]; RN,RS,RW,RE,MOAT,WATER,LAKE=[wg(q) for q in(RN,RS,RW,RE,MOAT,WATER,LAKE)]; NPc=warp(0,NP.bounds[1]-10); SEA*=G; LAND*=G
import mapcheck
if sys.argv[1:]==['layout']:
    MOVED=mapcheck.settle(PR,FL,WATER,FIRST); json.dump(PR,open('../out/placed.json','w'))
else: PR[:]=[tuple(tuple(q) if isinstance(q,list) else q for q in p) for p in json.load(open('../out/placed.json'))]
CHECK,_drop,_=mapcheck.audit(PR,FL,WATER,FIRST); PR[:]=[p for i,p in enumerate(PR) if i not in _drop]
# --- where effects, music and pets live (read by the game scripts)
BUBBLES=[('Mist',*NPc,SEA+4)]+[('CaveGlow',*warp(x,y),LAND+6) for x,y in CAVES]+[('Splash',x,y,z+1) for n,x,y,z,*_ in PR if n=='Waterfall']+[('LavaSplash',x,y,z+1) for n,x,y,z,*_ in PR if n=='LavaFall']+[('Embers',p.centroid.x,p.centroid.y,h+1) for p,h in LAVA]+[('Steam',x,y,z+15) for n,x,y,z,*_ in PR if n=='Pot']+[('Confetti',x,y,z+12) for n,x,y,z,*_ in PR if n=='Wheel']+[('Sparkle',x,y,z+8) for n,x,y,z,*_ in PR if n[:3]=='Egg' or n[:5]=='Chest' or n=='Portal']+[('Leaves',x,y,z+16*k[2]) for i,(n,x,y,z,a,k) in enumerate(PR) if n in('Oak','CubeTree') and i%4==0]+[('Petals',x,y,16) for x,y in[warp(*q) for q in((-200,-160),(-330,-250),(-100,-260))]]+[('Fireflies',x,y,14) for x,y in[warp(*q) for q in((180,120),(330,160),(250,330))]]+[('Foam',x,y,SEA+.6) for x,y in[warp(*q) for q in((0,-140),(-22,-330),(12,-560),(-200,8),(-500,4),(200,-6),(500,-4),(12,170),(18,370))]]
MUSIC={'Hub':0,'Meadow':1,'Beach':2,'Arcade':3,'Lava':4}
def tris(p):
    import mapbox_earcut as E
    p=shapely.set_precision(p,.01); out=[]
    for g in polys(p):
        r=[np.array(g.exterior.coords)[:-1]]+[np.array(i.coords)[:-1] for i in g.interiors]; V=np.concatenate(r); T=E.triangulate_float64(V,np.cumsum([len(a) for a in r]).astype('u4')).reshape(-1,3); t=V[T]; f=((t[:,1]-t[:,0])[:,0]*(t[:,2]-t[:,0])[:,1]-(t[:,1]-t[:,0])[:,1]*(t[:,2]-t[:,0])[:,0])<0; t[f]=t[f][:,::-1]; out.append(t)
    return np.concatenate(out) if out else np.zeros((0,3,2))
def flat(p,z): t=tris(p); return np.concatenate([t,np.full((*t.shape[:2],1),z)],2)
def cliff(m,p,top,bot,col,lip,seed=1):
    """faceted rock wall under a floor edge + coloured lip + black edge line"""
    q=random.Random(seed)
    for g in polys(p):
        for r in [g.exterior]+list(g.interiors):
            c=np.array(r.coords)[:-1]; A=[]
            for a,b in zip(c,np.roll(c,-1,0)): n=max(1,round(np.linalg.norm(b-a)/13)); A+=[a+(b-a)*i/n for i in range(n)]
            A=np.array(A); n=len(A); s=1 if r.is_ccw else -1; t=np.roll(A,-1,0)-np.roll(A,1,0); N=np.stack([t[:,1],-t[:,0]],1)*s*(1 if r is g.exterior else 1); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
            if not g.buffer(.01).contains(Point(A[0]-N[0]*.5)): N=-N
            h=top-bot; J=np.array([q.uniform(0,1) for _ in A]); K=np.array([q.uniform(-.12,.12) for _ in A]); v=lambda o,z: np.column_stack([A+N*np.asarray(o).reshape(-1,1),np.broadcast_to(z,n)]); L=[v(np.full(n,1.),top-0),v(np.full(n,1.),top-1.7),v(np.full(n,.0),top-1.7),v(.4+J*2.2,top-1.7-(h-1.7)*(.45+K)),v(1.2+J[::-1]*2.4,bot)]
            for i,(u,w) in enumerate(zip(L,L[1:])):
                for k in range(n):
                    j=(k+1)%n; T=[[u[k],w[k],w[j]],[u[k],w[j],u[j]]] if (k+i)%2 else [[u[k],w[k],u[j]],[u[j],w[k],w[j]]]
                    for t_ in T: t_=np.array(t_); cr=np.cross(t_[1]-t_[0],t_[2]-t_[0]); o=np.append(N[k]+N[j],0) if i!=1 else np.array((0,0,-1)); t_=t_ if cr@o>0 else t_[::-1]; m.tri('Body',t_,(hexc(lip)*.8 if i<2 else hexc(col)*q.uniform(.8,1.15)))
            top_=np.array([[A[k],A[(k+1)%n],(A+N)[(k+1)%n],(A+N)[k]] for k in range(n)]); T=np.concatenate([top_[:,[0,1,2]],top_[:,[0,2,3]]]); T=np.concatenate([T,np.full((*T.shape[:2],1),top)],2); f=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])[:,2]<0; T[f]=T[f][:,::-1]; m.tri('Body',T,hexc(lip)*.8)
            E1=v(np.full(n,1.25),top+.05); E2=v(np.full(n,1.25),top-.14); E0=v(np.full(n,1.08),top+.05); E3=v(np.full(n,1.3),top-1.56); E4=v(np.full(n,1.3),top-1.76); E5=v(np.full(n,.2),top-1.76)
            for u,w in((E0,E1),(E1,E2),(E3,E4),(E4,E5)):
                for k in range(n):
                    j=(k+1)%n
                    for t_ in([u[k],w[k],w[j]],[u[k],w[j],u[j]]): t_=np.array(t_); o=np.append((N[k]+N[j])*.5,.6 if u is E0 else -.6 if u is E4 else 0); m.tri('Line',t_ if np.cross(t_[1]-t_[0],t_[2]-t_[0])@o>0 else t_[::-1],np.zeros(3))
def ground():
    m=M(); m.L['Line']=[]; F=M(); F.L={'Floor':[],'Water':[],'Lava':[]}
    for i,(z,p,t,b,k) in enumerate(FL): F.tri('Floor',flat(p,t),hexc(ZC[z][k])); cliff(m,p,t,b,ZC[z]['c'],ZC[z][k],i+1)
    for i,(z,p,t) in enumerate(DECO): 
        own=[q for zz,q,tt,_,_ in FL if tt==t]; hi=[q for _,q,tt,bb,_ in FL if tt>t]; p=p.intersection(unary_union(own).buffer(-1.2)).difference(unary_union(hi).buffer(1)); F.tri('Floor',flat(p,t+.12),hexc(ZC[z]['p'])); F.tri('Floor',flat(p.buffer(.2,join_style=2),t+.06),hexc('#0a0a10'))
    F.tri('Water',flat(rect(-14000,-7000,14000,16000),SEA),hexc('#1484d8')); allp=unary_union([p for _,p,t,b,_ in FL if b<0]); W=0; near=[(20,'#2aa4ea',.08),(8,'#63c8f5',.16),(4,'#e8f8ff',.24)]
    for r,c,d in near: F.tri('Water',flat(allp.buffer(r+2,join_style=2).difference(allp),SEA+d),hexc(c))
    for p,h in LAVA: F.tri('Lava',flat(p,h+.3),hexc('#ff5a0a')); F.tri('Lava',flat(p.buffer(-5),h+.36),hexc('#ffa01e')); r=p.buffer(2.2,join_style=2).difference(p); F.tri('Floor',flat(r,h+.5),hexc('#1a0e10'))
    for p,h in RING: F.tri('Floor',flat(p,h+.2),hexc('#5a6275'))
    for p,h in POOLS: F.tri('Water',flat(p,h+.3),hexc('#1f9be6')); F.tri('Water',flat(p.difference(p.buffer(-2.4)),h+.36),hexc('#a9e4fb')); F.tri('Floor',flat(p.buffer(2.4,join_style=2).difference(p),h+.55),hexc('#59606f')); F.tri('Floor',flat(p.buffer(3,join_style=2).difference(p.buffer(2.3)),h+.5),hexc('#0a0a10'))
    q=random.Random(9)   # drifting foam strokes on rivers
    for w in(RN,RS,RW,RE,MOAT):
        for _ in range(60): x0,y0,x1,y1=w.bounds; x,y=q.uniform(x0,x1),q.uniform(y0,y1); e=LineString([(x-8,y),(x+8,y+1)]) if w in(RW,RE) else LineString([(x,y-8),(x+1,y+8)]); (WATER.buffer(-7).contains(e) or 0) and F.tri('Water',flat(e.buffer(.7,cap_style=2),SEA+.1),hexc('#a9e4fb'))
    return m,F
def rbx(x,y,z): return [round(float(v),2) for v in(x,z,-y)]
def layout():
    J=dict(props=[dict(n=n,p=rbx(x,y,z),yaw=round(a,1),s=[s]*3 if not isinstance(s,tuple) else [s[0],s[2],s[1]]) for n,x,y,z,a,s in PR],signs={k:[dict(t=t,p=[x,z,-y],h=h,c=c,w=q) for t,x,y,z,h,c,q in L] for k,L in SIGNS.items()},fx=[dict(kind=k,p=rbx(x,y,z)) for k,x,y,z in BUBBLES],eggs=[dict(zone=z,p=rbx(x,y,q),yaw=a) for z,x,y,q,a in EGGS],show=[dict(pet=n,p=rbx(x,y,q),yaw=a) for n,x,y,q,a in SHOW],pens=[rbx(x,y,z) for x,y,z,_ in PENS],floors=[dict(zone=z,top=t,bottom=b,tris=[[round(float(v),2) for q in T for v in(q[0],-q[1])] for T in tris(p)]) for z,p,t,b,_ in FL],water=SEA,zones={k:rbx(*warp(*v),LAND+4) for k,v in dict(Hub=(0,-30),Meadow=(-145,-142),Beach=(145,-142),Arcade=(145,142),Lava=(-145,142),Island=(160,-785)).items()})
    json.dump(J,open('../out/world.json','w'),separators=(',',':')); return J
if __name__=='__main__' and sys.argv[1]=='layout':
    J=layout(); print('moved',MOVED); print('removed scattered',len(_drop)); print(*CHECK,sep='\n'); print('PROBLEMS',len(CHECK)); print(len(J['props']),'props',len({p['n'] for p in J['props']}),'kinds',sum(len(f['tris']) for f in J['floors']),'floor triangles',len(J['fx']),'effects',os.path.getsize('../out/world.json')//1024,'KB')
