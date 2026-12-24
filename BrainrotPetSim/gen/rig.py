"""Splits a pet into limbs with joints, so the game can animate it. Limb names: B body, H head, J jaw, T/T2 tail, A* arms, W* wings, F*/B* front/back legs, G* two-legged legs, Q<n>* many legs, O object, N/N2 trunk; * = L or R, '2' = the part after the elbow/knee"""
import math,numpy as np, low, kit
from kit import Sc,A
from low import Slab,Veins,Raw
V3=lambda *p:tuple(p)
def nearest(U,Q):
    from mathutils.kdtree import KDTree   # the scipy tree crashes inside Blender 5.3
    t=KDTree(len(U)); [t.insert(u,i) for i,u in enumerate(U.tolist())]; t.balance(); return np.array([t.find(q)[1] for q in Q.tolist()])
# hand-made pets: part index -> limb code or (upper, lower, test(points)->lower?)
spd=lambda Z,K: (lambda p:'Q%d*'%(1+int(np.argmin([abs(p[2]-(z+k*np.clip((abs(p[0])-.9)/1.4,0,1))) for z,k in zip(Z,K)]))))
below=lambda y:(lambda p:p[:,1]<y)
HERO={
 'CapybarelloTosterino':(dict(enumerate(['B','B','B','H','O'])),{'H':(0,1.7,0),'O':(0,3.9,-.3)},'hop','H'),
 'GattinoCactusini':({0:'B',1:'B',2:('H','A*',lambda p:np.abs(p[:,0])>1.0),3:'H',4:'H'},{'H':(0,1.4,0),'A*':(.95,2.0,0)},'hop','B'),
 'PinguinoGelatoni':({0:'B',1:'B',2:('H','A*',lambda p:(np.abs(p[:,0])>.98)&(p[:,1]<4.2)),3:'H',4:'B',5:'B'},{'H':(0,2.7,0),'A*':(.95,3.9,0)},'hop','B'),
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
    flat=lambda s: s.limb if isinstance(s,Sc) and isinstance(s.limb,str) else None
    def seen(s,P):   # triangles buried in other parts of the same limb are never visible
        o=[q for q in sc if q is not s and flat(s) and flat(q)==flat(s) and q.mat!='glass']
        if not o or not len(P): return np.ones(len(P),bool)
        p=np.concatenate([P,P.mean(1,keepdims=True)],1).astype('f4').reshape(-1,3); return ~np.logical_or.reduce([(q.field(p).reshape(-1,4)<-.05).all(1) for q in o])
    for s,P,c in raw:
        k={'glow':'Neon','glass':'Glass'}.get(s.mat,'Body'); _,c,uv=low.finish(P,c,s.mat,isinstance(s,Raw)); c=low.grade(P,c,y0,H) if k=='Body' else c; ink=getattr(s,'ink',.8 if k=='Neon' else 1); O=None
        if k!='Glass' and ink:
            if isinstance(s,Veins): O=low.tidy(np.array(s.B),np.zeros(len(s.B),int))[0]
            elif isinstance(s,Raw): O=low.hull(P,low.LINE*ink*getattr(s,'thin',1))
            elif flat(s): pass      # one common shell for the whole limb, below
            else: O=low.sdfhull(s,low.LINE*ink*getattr(s,'thin',1)*float(np.clip(np.ptp(P.reshape(-1,3),axis=0).max()/.9,.4,1)))
        if isinstance(s,Sc): m=seen(s,P); P,c=P[m],c[m]; O=O if O is None else O[seen(s,O)]
        plain=isinstance(s,Raw); k='Plain' if plain and k=='Body' else k
        for lay,Q,col in((k,P,c),('Outline',O,None)):
            if Q is None or not len(Q): continue
            col=np.zeros((len(Q),3)) if col is None else col
            if isinstance(s,Sc) or getattr(s,'limb',None): lab=split(s.limb,Q)
            elif isinstance(s,Veins): lab=split(s.sc.limb,Q)
            elif isinstance(s,Slab):   # one sticker sheet lies on several parts: every piece moves with the part under it
                U=np.array(s.V)[np.array(s.T)].reshape(-1,3); ids={id(x):x for x in s.own}; key=np.repeat([list(ids).index(id(x)) for x in s.own],3); k=key[nearest(U,Q.reshape(-1,3)).reshape(-1,3)]; k=np.where(k[:,1]==k[:,2],k[:,1],k[:,0]); lab=[]
                for i,o in enumerate(ids.values()): lab+=[(l,(k==i)&m) for l,m in split(o.limb,Q)]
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
    grp={}
    for s,P,c in raw:
        if flat(s) and s.mat!='glass' and len(P): grp.setdefault(s.limb,[]).append((s,P,c))
    for l,ps in grp.items():      # ONE smooth shell around everything that moves together: no lines crossing each other
        T=[low.LINE*getattr(s,'ink',.85 if s.mat=='glow' else 1)*float(np.clip(np.ptp(P.reshape(-1,3),axis=0).max()/.9,.45,1)) for s,P,_ in ps]
        h=Sc('glow',.045); h.shade=0; h.g=ps[0][0].g; F=[s.field for s,_,_ in ps]; h.field=lambda p,F=F,T=T:np.minimum.reduce([f(p)-t for f,t in zip(F,T)]); V,I,_=h.mesh(); sym=all(getattr(s,'sym',False) for s,_,_ in ps)
        q=low.decimate(V,I,int(np.clip(sum(len(P) for _,P,_ in ps)*1.0,160,2200)),sym); q=q if low.vol(q)<0 else q[:,::-1]
        for k,m in split_(l,q.mean(1),np.ones(len(q),bool)): m.any() and add(k,'Outline',q[m],np.zeros((m.sum(),3)))
        # thin ink where two different materials or colours touch
        for i in range(len(ps)):
            for j in range(i+1,len(ps)):
                a,b=ps[i],ps[j]
                if a[0].mat=='glow' or b[0].mat=='glow' or np.abs(a[2].mean(0)**.45-b[2].mean(0)**.45).max()<.16: continue
                q=low.seams([(a[1],False),(b[1],False)],.022)
                if len(q): [m.any() and add(k,'Outline',q[m],np.zeros((m.sum(),3))) for k,m in split_(l,q.mean(1),np.ones(len(q),bool))]
    # joints
    rows=[]; have=list(G)
    for l in have:
        side=-1 if len(l)>1 and l.rstrip('2')[-1]=='L' else 1; key=l if l in pv else (l[:-1]+'*' if l[-1] in'LR' and len(l)>1 else l[:-2]+'*2' if l[-1]=='2' and l[-2] in 'LR' else l)
        if l!='B' and key not in pv: raise KeyError((name,l,list(pv)))
        p=pv.get(key,(0,0,0)); p=(p[0]*side,p[1],p[2]); par='' if l=='B' else l[:-1] if l[-1]=='2' and l[0]!='Q' or l[0]=='Q' and len(l)==4 else 'H' if l in('J','N') else op if l=='O' else 'B'
        rows.append([l,par if par in have or par=='' else 'B',*[round(float(v),3) for v in p]])
    return G,rows,kind

MAT={'Plain':0,'Outline':0}
def pack(name,density=.55,limit=190000):
    """assets/Pets/<name>.txt: per limb one mesh (body+spikes+outline) and its neon; header = rig"""
    import pack as pk,base64,struct,json,zoo
    if not getattr(zoo,'_in',0): zoo.install(); zoo._in=1
    N=low.brain.NEW; three=dict(low.pets3.PETS[:3]); f=three.get(name) or N[name][0]; pk.FN=f
    for d in(density,.42,.32,.24,.18):
        G,rows,kind=limbs(name,low.pet(name,f),getattr(f,'rig',None),d); L=[]
        for l,x in G.items():
            for lay in('Body','Plain','Outline','Neon','Glass'):
                q=[(P,c) for k,P,c in x if k==lay]
                if not q: continue
                P=np.concatenate([a for a,_ in q]); c=np.concatenate([b for _,b in q]); L+=[(f'Neon@{l}',a,b) for _,a,b in pk.neon(P,c)] if lay=='Neon' else [(f'{lay}@{l}',P,c)]
        t,n=pk.enc(L); raw=base64.b64decode(t); h=struct.unpack('<I',raw[:4])[0]; J=json.dumps(dict(l=json.loads(raw[4:4+h]),r=rows,k=kind),separators=(',',':')).encode(); t=base64.b64encode(struct.pack('<I',len(J))+J+raw[4+h:]).decode()
        if len(t)<limit: break
    open(f'{pk.OUT}/Pets/{name}.txt','w').write(t); return len(t),n,d,kind,[r[0] for r in rows]
if __name__=='__main__':
    import sys,time,bpy
    for n in sys.argv[1:]:
        t=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True)
        try: r=pack(n); print(n,*r[:4],'limbs',len(r[4]),round(time.time()-t,1),'s',flush=True)
        except Exception as e:
            import traceback; traceback.print_exc(); print('FAILED',n,repr(e),flush=True)
