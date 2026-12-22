"""python3 plazas.py : the egg plazas of zones 3 and 4 move from the border into the zone (data/World*.json); what stood there changes places with them.
The painted circles come from world.py plaza(), rebuild them with: for n in 1..5: python3 themes.py n ground"""
import json,math
NEW={3:(180.,440.,60.),4:(-172.,452.,302.)}; OLD={3:(357.25,193.93,0.),4:(-364.6,163.86,0.)}   # x, y, yaw of the first world
SIGN={1:(1,1),2:(-1,1),3:(1,-1),4:(-1,-1),5:(1,1)}; NAME={3:'Arcade',4:'Lava'}
C=lambda a:math.cos(math.radians(a)); S=lambda a:math.sin(math.radians(a))
def border(x,y): x,y=abs(x),abs(y); return min(x-1.2,y-1.2,(x+y-535)/math.sqrt(2))
for n,(mx,my) in SIGN.items():
    f=f'../game/data/World{n}.json'; J=json.load(open(f)); xy=lambda q,i:(q[i]*mx,-q[i+2]*my); turn=1 if mx*my>0 else -1
    for z in(3,4):
        e=next(e for e in J['eggs'] if e[0]==z); ox,oy=xy(e,1); nx,ny,na=NEW[z]
        if math.dist((ox,oy),(nx,ny))<1: print(n,z,'already moved'); continue
        assert math.dist((ox,oy),OLD[z][:2])<3,(n,z,ox,oy)
        def go(q,i,yaw=None):
            x,y=xy(q,i); x-=ox; y-=oy; q[i]=round((nx+x*C(na)-y*S(na))*mx,2); q[i+2]=round(-(ny+x*S(na)+y*C(na))*my,2)
            if yaw is not None: q[yaw]=round((q[yaw]+turn*na)%360,1)
        near=lambda q,i,r:math.dist(xy(q,i),(ox,oy))<r
        mine=[p for p in J['props'] if J['kinds'][p[0]-1] in('Pedestal'+NAME[z],'Stand'+NAME[z]) and near(p,1,60)]; assert len(mine)==4
        away=[p for p in J['props'] if p not in mine and math.dist(xy(p,1),(nx,ny))<56 and J['kinds'][p[0]-1]!='Cloud']; brs=[b for b in J['br'] if math.dist(xy(b,1),(nx,ny))<56]
        front=J['zones'][z-1]; fx=[q for q in J['fx'] if q[0]=='Sparkle' and near(q,1,3)]
        for p in mine: go(p,1,4)
        for q in J['show']:
            if q[0]==z: go(q,2,5)
        go(e,1,4); go(front,0); [go(q,1) for q in fx]
        lost=0
        for p in away+brs:
            x,y=xy(p,1); x,y=x-nx+ox,y-ny+oy
            if p in brs and border(x,y)<12: J['br'].remove(p); lost+=1; continue
            if border(x,y)<5 and border(x,y)>-5: x,y=x+math.copysign(8,x)*.7,y+math.copysign(8,y)*.7
            p[1]=round(x*mx,2); p[3]=round(-y*my,2)
        print(n,z,'swapped',[J['kinds'][p[0]-1] for p in away],len(brs),'breakables, lost',lost,'border',round(min(border(*xy(p,1)) for p in mine)),'fx',len(fx))
    json.dump(J,open(f,'w'),separators=(',',':'))
