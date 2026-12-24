"""python3 climb.py : the four floating plates of zone 4 (data/World*.json) are a way up the rock beside the stairs. world.py puts them where the rock and the stairs are,
two of them were shut in the stone and one cut the railing. Run it after themes.py; running it again changes nothing."""
import json,math
M={1:(1,1),2:(-1,1),3:(1,-1),4:(-1,-1),5:(1,1)}
TOP,DIR,STEP=(-462,-382),220,24          # the last plate, the way up in degrees, studs from plate to plate
Y=(30.8,35.4,40,44.6)                    # the ground is at 27.2, the rock at 51
for n,(mx,mz) in M.items():
    f=f'../game/data/World{n}.json'; d=json.load(open(f)); K=d['kinds']; q=[p for p in d['props'] if K[p[0]-1]=='ObbyPad' and abs(p[1]*mx+480)<90 and abs(p[3]*mz+350)<60]
    assert len(q)==4,(n,len(q)); a=-DIR%360; a=a if mx*mz>0 else -a%360; a=a if mz>0 else (180+a)%360
    for k,p in enumerate(q):
        r=(3-k)*STEP; x,z=TOP[0]-r*math.cos(math.radians(DIR)),TOP[1]-r*math.sin(math.radians(DIR)); p[1:5]=[round(x*mx,2),Y[k],round(z*mz,2),a]
    c=d['props'][1188]; assert K[c[0]-1].startswith('Crystal'); c[1],c[3]=346.5*mx,-212.6*mz   # it stood half in the rock beside the stairs of zone 3
    json.dump(d,open(f,'w'),separators=(',',':')); print(n,[p[1:5] for p in q])
