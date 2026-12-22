"""Splits a pet into limbs with joints, so the game can animate it. Limb names: B body, H head, J jaw, T/T2 tail, A* arms, W* wings, F*/B* front/back legs, G* two-legged legs, Q<n>* many legs, O object, N/N2 trunk; * = L or R, '2' = the part after the elbow/knee"""
import math,numpy as np, low, kit
from kit import Sc,A
from low import Slab,Veins,Raw
V3=lambda *p:tuple(p)
# hand-made pets: part index -> limb code or (upper, lower, test(points)->lower?)
spd=lambda Z,K: (lambda p:'Q%d*'%(1+int(np.argmin([abs(p[2]-(z+k*np.clip((abs(p[0])-.9)/1.4,0,1))) for z,k in zip(Z,K)]))))
below=lambda y:(lambda p:p[:,1]<y)
HERO={
 'CapybarelloTosterino':(dict(enumerate(['B','B','B','H','O'])),{'H':(0,1.7,0),'O':(0,3.9,-.3)},'hop','H'),
 'GattinoCactusini':({0:'B',1:'B',2:('H','A*',lambda p:np.abs(p[:,0])>1.0),3:'H',4:'H'},{'H':(0,1.4,0),'A*':(.95,2.0,0)},'hop','B'),
 'PinguinoGelatoni':({0:'B',1:'B',2:('H','A*',lambda p:(np.abs(p[:,0])>.98)&(p[:,1]<4.2)),3:'H',4:'H',5:'H'},{'H':(0,2.7,0),'A*':(.95,3.9,0)},'hop','B'),
 'ScorpionoEspressono':({0:'B',1:'B',2:'H',3:spd((-.35,.25,.85,1.25),(-.55,.05,.55,1.15)),4:('A*','A*2',lambda p:p[:,2]<-1.95),5:('T','T2',lambda p:p[:,1]>3.4),6:'T2',7:'O',8:'O',9:'B'},{'H':(0,1.4,-.5),'A*':(.75,1.25,-.9),'A*2':(1.6,1.45,-1.95),'T':(0,1.95,1.25),'T2':(0,3.4,2.0),'O':(0,2.2,.1),**{f'Q{i+1}*':(.95,1.1,z) for i,z in enumerate((-.35,.25,.85,1.25))}},'crawl','B'),
 'LupoMotorupo':({0:lambda p:'VF' if p[2]<0 else 'VB',1:lambda p:'VF' if p[2]<0 else 'VB',7:('B','T',lambda p:p[:,2]>1.45),8:'H',9:'H',**{i:'B' for i in(2,3,4,5,6,10,11,12)}},{'H':(0,3.3,-.3),'T':(0,2.3,1.4),'VF':(0,.7,-1.45),'VB':(0,.7,1.45)},'ride','B'),
 'MurenaTrombonena':({0:'B',1:'B',2:('B','H',lambda p:p[:,1]>2.7),3:'H',4:'B',5:'B'},{'H':(0,2.75,.1)},'hop','B'),
 'RagnoLampadagno':({0:'B',1:'H',2:None,3:'B',4:None},{'H':(0,2.1,-.3)},'crawl','B'),
 'RinoceroTamburo':({0:'B',1:'B',2:'H',3:('#*','#*2',below(.85)),4:'B',5:'B',6:'O',7:'B',8:'T'},{'H':(0,2.2,-.6),'F*':(.74,1.35,-.2),'B*':(.74,1.35,1.4),'F*2':(.78,.85,-.2),'B*2':(.78,.85,1.4),'O':(0,3.0,1.35),'T':(0,2.4,1.6)},'walk','B'),
 'MammutoAspirauto':({0:'B',1:('#*','#*2',below(.95)),2:'H',3:('N','N2',below(1.6)),4:'N2',5:'B',6:'B',7:'H',8:'H',9:'T',10:'N2'},{'H':(0,3.2,-.35),'N':(0,3.0,-1.25),'N2':(0,1.6,-1.95),'F*':(.78,1.6,.0),'B*':(.78,1.6,1.5),'F*2':(.8,.95,.0),'B*2':(.8,.95,1.5),'T':(0,2.7,1.95)},'walk','B'),
 'PipistrelloOmbrellello':({0:'B',1:('B','H',lambda p:p[:,1]>3.3),2:'O',3:'O',4:'B'},{'H':(0,3.3,-.1),'O':(0,2.4,0),'W*':(.85,3.0,.1)},'fly','B'),
 'GorilloFrigorillo':({0:'B',1:'B',2:'B',3:'H',4:('A*','A*2',below(2.15)),5:('G*','G*2',below(.8)),6:('A*','A*2',below(2.15))},{'H':(0,3.7,-.05),'A*':(1.15,3.3,.1),'A*2':(1.93,2.15,-.1),'G*':(.62,1.4,.15),'G*2':(.68,.8,.12)},'walk2','B'),
 'ToroMartelloro':({0:('B','T',lambda p:p[:,2]>2.05),1:'H',2:'H',3:('#*','#*2',below(1.12)),4:'H',5:'H',6:'H'},{'H':(0,2.9,-.9),'T':(0,2.7,2.0),'F*':(.7,2.0,-.45),'B*':(.7,2.0,1.4),'F*2':(.8,1.12,-.5),'B*2':(.8,1.12,1.35)},'walk','B')}
def res(code,p,zm):
    if callable(code): code=code(p)
    return code.replace('#','F' if p[2]<zm else 'B').replace('*','L' if p[0]<0 else 'R')
def limbs(name,parts,meta=None,density=.55):
    """-> {limb:[(layer, triangles, colours)]}, rig rows, kind"""
    if meta: pv,kind,op=meta
    else:
        mp,pv,kind,op=HERO[name]; k=0
        for i,s in enumerate([s for s in parts if isinstance(s,Sc)]): s.limb=mp.get(i)
        if name=='PipistrelloOmbrellello':
            for s in parts:
                if type(s) is Raw and not isinstance(s,(Slab,Veins)) and len(s.V) and np.ptp(np.array(s.V)[:,0])>4: s.limb='W*'
    zm=np.mean([pv[k][2] for k in('F*','B*') if k in pv]) if 'F*' in pv else .4
    if name=='RagnoLampadagno':   # legs by angle
        f=lambda p:'Q%d*'%(1+int(np.clip((math.degrees(math.atan2(abs(p[0]),-(p[2]-.45)))-20)//35,0,3)))
        for s in parts:
            if isinstance(s,Sc) and getattr(s,'limb','')==None and s.mat=='metal': s.limb=f
        pv={**pv,**{f'Q{i+1}*':(.95,2.3,.45-1.0*math.cos(math.radians(a))) for i,a in enumerate((38,72,107,142))}}
    G={}; add=lambda l,k,P,c:len(P) and G.setdefault(l,[]).append((k,P,c)); raw=[(s,)+low.lowmesh(s,density) for s in parts]; sc=[s for s in parts if isinstance(s,Sc)]; tagged=[s for s in sc if getattr(s,'limb',None)]
    allp=np.concatenate([P.reshape(-1,3) for _,P,_ in raw]); y0,H=float(allp[:,1].min()),float(allp[:,1].max())
    near=lambda q: tagged[int(np.argmin([abs(float(s.field(A(*q)[None])[0])) for s in tagged]))]
    for s in sc:
        if not getattr(s,'limb',None): P=low.lowmesh(s)[0]; c=P.reshape(-1,3)[::max(1,len(P)//9)]; s.limb=max(set(m:=[id(near(q)) for q in c]),key=m.count); s.limb=next(t for t in tagged if id(t)==s.limb).limb
    def split(code,P):
        """[(limb, mask)]"""
        q=P.mean(1)
        if isinstance(code,tuple):
            a,b,t=code; up=~t(q); lo=~up; e=np.zeros(len(q),bool)
            for d in((0,.16,0),(0,-.16,0),(.16,0,0),(-.16,0,0),(0,0,.16),(0,0,-.16)): m=t(q+np.array(d)); e|=m!=lo   # overlap ring: no hole when the joint bends
            return split_(a,q,up|e)+split_(b,q,lo|e)
        return split_(code,q,np.ones(len(q),bool))
    def split_(code,q,m):
        L=np.array([res(code,p,zm) for p in q]); return [(l,m&(L==l)) for l in np.unique(L)]
    for s,P,c in raw:
        k={'glow':'Neon','glass':'Glass'}.get(s.mat,'Body'); _,c,uv=low.finish(P,c,s.mat,isinstance(s,Raw)); c=low.grade(P,c,y0,H) if k=='Body' else c; ink=getattr(s,'ink',.8 if k=='Neon' else 1); O=None
        if k!='Glass' and ink:
            if isinstance(s,Veins): O=low.tidy(np.array(s.B),np.zeros(len(s.B),int))[0]
            elif isinstance(s,Raw): O=low.hull(P,low.LINE*ink*getattr(s,'thin',1))
            else: O=low.sdfhull(s,low.LINE*ink*getattr(s,'thin',1)*float(np.clip(np.ptp(P.reshape(-1,3),axis=0).max()/.9,.4,1)))
        plain=isinstance(s,Raw); k='Plain' if plain and k=='Body' else k
        for lay,Q,col in((k,P,c),('Outline',O,None)):
            if Q is None or not len(Q): continue
            col=np.zeros((len(Q),3)) if col is None else col
            if isinstance(s,Sc) or getattr(s,'limb',None): lab=split(s.limb,Q)
            elif isinstance(s,Veins): lab=split(s.sc.limb,Q)
            elif isinstance(s,Slab): lab=split('H' if all(True for _ in[0]) and getattr(s,'eye',0) else s.sc.limb,Q)
            else:   # every spike goes with the part it stands on
                lab=[]; t0=np.array(s.V)[np.array(s.T)]; own=np.zeros(len(s.T),int); T=np.array(s.T)
                for j,(o,e,*_) in enumerate(s.sh): own[(T[:,0]>=o)&(T[:,0]<e)]=j
                code={}
                for j,(o,e,n,d,l,r) in enumerate(s.sh):
                    b=np.array(s.V[o:e])[:n].mean(0); cd=near(b).limb
                    if isinstance(cd,tuple): cd=cd[1] if cd[2](b[None])[0] else cd[0]
                    code[j]=res(cd,b,zm)
                if lay=='Outline':   # hull keeps triangle order
                    pass
                L=np.array([code.get(j,'B') for j in own]); L=L if len(L)==len(Q) else np.resize(L,len(Q)); lab=[(l,L==l) for l in np.unique(L)]
            for l,m in lab: m.any() and add(l,lay,Q[m],col[m])
    # joints
    rows=[]; have=list(G)
    for l in have:
        g=l.replace('Q','q'); side=-1 if g.rstrip('2')[-1]=='L' and l not in('L',) and len(l)>1 else 1; key=l if l in pv else (l[:-1]+'*' if l[-1] in'LR' and len(l)>1 else l[:-2]+'*2' if l[-1]=='2' and l[-2] in 'LR' else l)
        if l!='B' and key not in pv: raise KeyError((name,l,list(pv)))
        p=pv.get(key,(0,0,0)); p=(p[0]*side,p[1],p[2]); par='' if l=='B' else l[:-1] if l[-1]=='2' else 'H' if l in('J','N') else op if l=='O' else 'B'
        rows.append([l,par if par in have or par=='' else 'B',*[round(float(v),3) for v in p]])
    return G,rows,kind
