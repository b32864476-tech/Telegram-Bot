"""python3 stands.py : the round stands of the spawn (data/World*.json) leave the paths and stand mirrored; three tables of leaders are left.
Run it after themes.py and plazas.py. 'leaders' says who stands where, client/Stars.luau puts them there."""
import json
S={1:(1,1),2:(-1,1),3:(1,-1),4:(-1,-1),5:(1,1)}; WHO={(-1,1):'Donated',(1,1):'Coins',(-1,-1):'Rebirths',(1,-1):'Secret'}
for w,(mx,my) in S.items():
    f=f'../game/data/World{w}.json'; d=json.load(open(f)); K=d['kinds']; P=[]; lead=[]; b=0; drop=sum(K[q[0]-1]=='Board' for q in d['props'])-3
    for q in d['props']:
        k=K[q[0]-1]; x,z=q[1]*mx,q[3]*my
        if k=='Board':
            b+=1
            if b<=drop: continue                                   # the table of the strongest team stood across the path
        if k in('StandLava','StandMeadow') and abs(x)<80 and abs(z)<100:
            if k=='StandLava' and abs(x)<1: continue               # the fifth one stood in the way to the altar
            if k=='StandLava': x,z,q[5]=(-22 if x<0 else 22),-98,1.19
            else: x,z=(-63.5 if x<-1 else 63.5),87.4
            q[1],q[3]=round(x*mx,2),round(z*my,2); lead.append([WHO[1 if x>0 else -1,1 if z>0 else -1],q[1],round(q[2]+3.93,2),q[3]])
        P.append(q)
    assert len(lead)==4 and b-max(drop,0)==3; d['props']=P; d['leaders']=lead; json.dump(d,open(f,'w'),separators=(',',':')); print(w,len(P),lead)
