"""Enough places for the enemies: every zone gets at least NEED of them (15 new kinds and 2 old ones), on free level ground. Run after themes.py; safe to run again"""
import json,math,sys,numpy as np
NEED=220
C=lambda a:math.cos(math.radians(a)); S=lambda a:math.sin(math.radians(a))
for w in map(int,sys.argv[1:] or range(1,6)):   # herd.py 1 & herd.py 2 & ...: every world by itself
    f=f'../game/data/World{w}.json'; W=json.load(open(f)); n0=lambda k:k.startswith(('Flower','Lily'))
    P=np.array([(p[1],p[3],3.5*max(p[5],p[7]) if len(p)>7 else 4) for p in W['props'] if not n0(W['kinds'][p[0]-1])]); E=np.array([(e[1],e[3]) for e in W['eggs']]+[(e[2],e[4]) for e in W['eggs']]); sp=W['spawn']
    T=np.concatenate([np.array(q[3]).reshape(-1,3,2) for q in W['floors']]); H=np.concatenate([[q[1]]*(len(q[3])//6) for q in W['floors']]); Z=np.concatenate([[q[0]]*(len(q[3])//6) for q in W['floors']])
    def at(x,y):
        a,b,c=T[:,0],T[:,1],T[:,2]; d=(b[:,1]-c[:,1])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,1]-c[:,1]); d=np.where(abs(d)<1e-9,1e-9,d); u=((b[:,1]-c[:,1])*(x-c[:,0])+(c[:,0]-b[:,0])*(y-c[:,1]))/d; v=((c[:,1]-a[:,1])*(x-c[:,0])+(a[:,0]-c[:,0])*(y-c[:,1]))/d; k=(u>=0)&(v>=0)&(u+v<=1)
        if not k.any(): return None
        i=np.where(k)[0][np.argmax(H[k])]; return H[i],Z[i]
    for z in range(1,5):
        have=[b for b in W['br'] if b[0]=='PiggyBank' and b[5]==z]; base=[b for b in W['br'] if b[5]==z]; m=np.array([(b[1],b[3]) for b in base]); lo,hi=m.min(0),m.max(0); size=np.mean([b[6] for b in have]); c=[]
        for x in np.arange(lo[0],hi[0],11):
            for y in np.arange(lo[1],hi[1],11):
                h=at(x,y)
                if not h or np.hypot(*(m-(x,y)).T).min()>70 or math.hypot(x-sp[0],y-sp[2])<60: continue
                B=np.array([(b[1],b[3]) for b in W['br']]); r=min((np.hypot(P[:,0]-x,P[:,1]-y)-P[:,2]).min(),np.hypot(B[:,0]-x,B[:,1]-y).min()-5,np.hypot(E[:,0]-x,E[:,1]-y).min()-14)
                if r<7: continue
                if any((lambda g:g is None or abs(g[0]-h[0])>.4)(at(x+C(a)*q,y+S(a)*q)) for a in range(0,360,45) for q in(7,14)): continue
                c.append((x,h[0],y))
        got=[(b[1],b[3]) for b in have]; new=0
        c=np.array(c); far=np.min([np.hypot(c[:,0]-g[0],c[:,2]-g[1]) for g in got],0)
        while len(got)<NEED:   # the place that is farthest from all the others
            i=int(far.argmax()); x,h,y=map(float,c[i])
            if far[i]<17: break
            far=np.minimum(far,np.hypot(c[:,0]-x,c[:,2]-y))
            W['br'].append(['PiggyBank',round(float(x),2),round(float(h),2),round(float(y),2),int((x*7+y*3)%360),z,round(float(size),3)]); got.append((x,y)); new+=1
        print('world',w,'zone',z,len(have),'+',new,'=',len(got),'free',len(c))
    json.dump(W,open(f,'w'),separators=(',',':'))
