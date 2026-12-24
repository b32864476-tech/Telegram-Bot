"""blender -b --python plates.py -- <Name>... : pets built from layers, like big toy bricks.
Every limb is covered with rows of thick plates (fur blades, scales, feathers or bricks) laid along the limb, then mane, armour bands, gems and beads by rarity."""
import sys,os,time,math,faulthandler;faulthandler.enable();sys.path[:0]=[os.getcwd()];sys.path.append(os.environ.get('PYLIB','lib'))
import numpy as np,bpy,low,rig,roster,zoo
from kit import hexc,Sc
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
import hd,anat
tint=zoo.tint;lum=zoo.lum;base=hd.old
ROW={r['id']:r for r in roster.PETS};roster.PETS=[r for r in roster.PETS if r['id'] in sys.argv]   # build only what is asked
FUR='wolf fox dog cat tiger lion bear gorilla mouse horse rabbit goat llama deer hedgehog mole bat'.split();SCALE='dragon lizard croc snake'.split();BIRD='owl chicken eagle flamingo peacock penguin'.split()
SK=dict(fur=dict(w=.46,L=.82,step=.44,lift=.17,h=.10),scale=dict(w=.40,L=.46,step=.29,lift=.10,h=.07),feather=dict(w=.44,L=.62,step=.38,lift=.11,h=.06),brick=dict(w=.46,L=.40,step=.42,lift=.06,h=.0))
GOLD='#f0a818';SIL='#d5dde8'
nz=lambda v:np.asarray(v,float)/(np.linalg.norm(v)+1e-12)
# ---------- even skin: regular quads instead of random triangles
_dec=low.decimate;QF=[0,0];SMOOTH=[False]
def even(V,T,target,sym):
    """voxel skin laid back on the sculpture: small regular quads, both halves equal"""
    if target<50 or not SMOOTH[0]: return _dec(V,T,target,sym)
    import bmesh
    tri=V[T];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1).sum()/2;v0=abs(low.vol(tri));tree=BVHTree.FromPolygons(V.tolist(),T.tolist());h=math.sqrt(area*2/target);P=None
    me=bpy.data.meshes.new('q');me.from_pydata(V.tolist(),[],T.tolist());o=bpy.data.objects.new('q',me);bpy.context.scene.collection.objects.link(o);m=o.modifiers.new('r','REMESH');m.mode='VOXEL';m.adaptivity=0
    for k in(1.,.8):
        m.voxel_size=h*k;bpy.context.view_layer.update();e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();bm=bmesh.new();bm.from_mesh(e)
        if not bm.faces: bm.free();continue
        bmesh.ops.smooth_vert(bm,verts=bm.verts[:],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        for v in bm.verts:
            q=tree.find_nearest(v.co)[0]
            if q is not None: v.co=q
        if sym:
            bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],dist=h*.22,plane_co=(0,0,0),plane_no=(-1,0,0),clear_outer=True)
            for v in bm.verts:
                if abs(v.co.x)<h*.25: v.co.x=0
        bmesh.ops.triangulate(bm,faces=bm.faces[:]);bm.verts.index_update();W=np.array([v.co[:] for v in bm.verts],'f4');F=np.array([[v.index for v in f.verts] for f in bm.faces]);bm.free();P=W[F]
        if sym: P=np.concatenate([P,(P*np.array((-1,1,1),'f4'))[:,::-1]])
        a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);P=P[a>1e-6]
        if np.isfinite(P).all() and abs(abs(low.vol(P))-v0)<.12*v0 and len(P)<target*2.2: break
        P=None
    bpy.data.objects.remove(o);QF[P is None]+=1
    return _dec(V,T,target,sym) if P is None else P
low.decimate=even
# ---------- pieces: (triangles, linear colours)
def solidify(T,C,mid=None):
    """turn every face outwards from the middle of a convex piece"""
    T=np.array(T,float);m=T.reshape(-1,3).mean(0) if mid is None else mid;n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);f=((T.mean(1)-m)*n).sum(1)<0;T[f]=T[f][:,::-1];return T,np.array(C,float)
def plate(p,n,d,w,L,h,lift,col,tip,kind):
    n=nz(n);d=nz(d-n*(d@n));x=np.cross(n,d);P=lambda a,b,c:p+x*a*w+d*b*L+n*c
    if kind=='brick':
        a,b,t,k=.47,.93,lift,.16;Q=[P(-a,0,-.05),P(a,0,-.05),P(a,b,-.05),P(-a,b,-.05)];U=[P(-a+k*.5,k*.4,t),P(a-k*.5,k*.4,t),P(a-k*.5,b-k*.4,t),P(-a+k*.5,b-k*.4,t)];T=[(U[0],U[1],U[2]),(U[0],U[2],U[3])]
        for i in range(4): j=(i+1)%4;T+=[(Q[i],Q[j],U[j]),(Q[i],U[j],U[i])]
        return solidify(T,[col*1.06]*2+[col*.82]*8,p)
    r0,r1,r2=P(-.42,0,-.04),P(.42,0,-.04),P(0,0,h*.6)
    if kind=='feather':
        m0,m1,r3=P(-.5,.6,lift*.6),P(.5,.6,lift*.6),P(0,.6,lift*.6+h);t0,t1,t=P(-.3,.9,lift),P(.3,.9,lift),P(0,1.06,lift)
        T=[(r0,r2,r3),(r0,r3,m0),(r2,r1,m1),(r2,m1,r3),(m0,r3,t0),(r3,t,t0),(r3,m1,t1),(r3,t1,t),(r0,m0,m1),(r0,m1,r1),(m0,t0,t1),(m0,t1,m1),(t0,t,t1)];C=[col*.94]*2+[col*1.05]*2+[tip*.95]*2+[tip*1.05]*2+[col*.6]*5
    else:
        k=.42 if kind=='fur' else .5;m0,m1,r3=P(-.5,k,lift*.55),P(.5,k,lift*.55),P(0,k,lift*.55+h);t=P(0,1,lift)
        T=[(r0,r2,r3),(r0,r3,m0),(r2,r1,m1),(r2,m1,r3),(m0,r3,t),(r3,m1,t),(r0,m0,m1),(r0,m1,r1),(m0,t,m1)];C=[col*.93]*2+[col*1.06]*2+[tip*.95,tip*1.08]+[col*.6]*3
    return solidify(T,C,p+d*L*.45+n*lift*.4)
def leaf(p,d,up,L,w,th,col,tip,bend=.25,cut=.7):
    """big lock of the mane: a fat blade, its end has another colour and bends up"""
    d=nz(d);x=nz(np.cross(d,up));u=np.cross(x,d);R=[];T=[];C=[]
    for s,k in((-.1,.45),(.35,1),(cut,.78)):
        c=p+d*L*s+u*bend*L*s*s;R.append([c+x*w*k*.5,c+u*th*k*.5,c-x*w*k*.5,c-u*th*k*.5])
    e=p+d*L+u*bend*L
    for a in range(2):
        for i in range(4): j=(i+1)%4;s=(1.08,1.08,.78,.78)[i];T+=[(R[a][i],R[a][j],R[a+1][j]),(R[a][i],R[a+1][j],R[a+1][i])];C+=[col*s]*2
    for i in range(4): T.append((R[2][i],R[2][(i+1)%4],e));C.append(tip*(1.08,1.08,.78,.78)[i])
    return solidify(T,C,p+d*L*.42+u*bend*L*.12)
def gem(p,n,up,w,h,gold,col):
    n=nz(n);up=nz(up-n*(up@n));x=np.cross(up,n);P=lambda a,b,c:p+x*a*w+up*b*h+n*c;D=((0,1),(1,0),(0,-1),(-1,0));T=[];C=[]
    O=[P(a*1.45,b*1.4,-.08) for a,b in D];F=[P(a*1.35,b*1.3,.09) for a,b in D];I=[P(a,b,.09) for a,b in D];J=[P(a*.45,b*.45,.09+w*.55) for a,b in D]
    for i in range(4):
        j=(i+1)%4;s=(1.05,.8,.72,.95)[i];T+=[(O[i],O[j],F[j]),(O[i],F[j],F[i]),(F[i],F[j],I[j]),(F[i],I[j],I[i]),(I[i],I[j],J[j]),(I[i],J[j],J[i])];C+=[gold*.75]*2+[gold]*2+[col*s]*2
    T+=[(J[0],J[1],J[2]),(J[0],J[2],J[3])];C+=[np.clip(col*1.35+.05,0,1)]*2
    return solidify(T,C,p-n*.05)
def bead(p,n,d,r,col):
    n=nz(n);d=nz(d-n*(d@n));x=np.cross(n,d);T=[];C=[];A=[p+(x*math.cos(a)+d*math.sin(a))*r for a in np.arange(6)*math.pi/3];B=[p+n*r*.75+(x*math.cos(a)+d*math.sin(a))*r*.6 for a in np.arange(6)*math.pi/3]
    for i in range(6): j=(i+1)%6;T+=[(A[i],A[j],B[j]),(A[i],B[j],B[i])];C+=[col*.85]*2
    for i in range(1,5): T.append((B[0],B[i],B[i+1]));C.append(col*1.05)
    return solidify(T,C,p-n*r*.2)
# ---------- the dress
class Dress:
    def __init__(s,G,rows,name):
        s.G=G;s.piv={r[0]:np.array(r[2:5],float) for r in rows};s.par={r[0]:r[1] for r in rows};s.R=4.;s.b={};s.c={};s.out={};s.soft={}
        for l,x in G.items():
            q=[(P,c) for k,P,c in x if k=='Body']
            if q:
                P=np.concatenate([a for a,_ in q]).astype(float);cc=np.concatenate([b for _,b in q]);ok=np.isfinite(P).all((1,2))&(np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)>1e-6)
                if (~ok).any(): print('bad triangles',l,int((~ok).sum()),int((~np.isfinite(P)).sum()),flush=True)
                P=P[ok];s.c[l]=cc[ok]
                if len(P)<8: s.c.pop(l);continue
                s.b[l]=BVHTree.FromPolygons(P.reshape(-1,3).tolist(),[(3*i,3*i+1,3*i+2) for i in range(len(P))])
            q=[P.reshape(-1,3) for k,P,c in x if k in('Plain','Neon')]
            if q:
                Q=np.concatenate(q).astype(float);Q=np.concatenate([Q,Q.reshape(-1,3,3).mean(1)]);t=KDTree(len(Q));[t.insert(Vector(v),i) for i,v in enumerate(Q)];t.balance();s.soft[l]=t
    def cast(s,l,c,d,R=None):
        R=R or s.R
        h=s.b[l].ray_cast(Vector(c+d*R),Vector(-d),R)
        return None if h[0] is None else (np.array(h[0]),np.array(h[1]),s.c[l][h[2]])
    def hidden(s,l,p):
        for m,b in s.b.items():
            if m==l or m=='O': continue
            q,n,_,e=b.find_nearest(Vector(p))
            if q is not None and e<1.2 and (Vector(p)-q).dot(n)<-.02:
                k=0;o=Vector(p);d=Vector((.137,.93,.342)).normalized()
                for _ in range(24):
                    h=b.ray_cast(o,d,20)
                    if h[0] is None: break
                    k+=1;o=h[0]+d*1e-3
                if k%2: return True
        return False
    def put(s,l,q): s.out.setdefault(l,[]).append(q)
    def rows(s,l,a,b,up,sk,pick,keep=lambda p,n:True,k0=0,size=lambda t:1.,clear=.2,start=0.):
        """rows of plates across the axis a->b, every row overlaps the next one"""
        a,b,up=[np.asarray(v,float) for v in(a,b,up)];Ln=np.linalg.norm(b-a);t=(b-a)/Ln;up=nz(up-t*(up@t));x=np.cross(up,t);q=SK[sk];pos=start;i=k0
        while pos<Ln:
            z=size(pos/Ln);c=a+t*pos;r=[np.linalg.norm(h[0]-c) for g in range(8) if (h:=s.cast(l,c,up*math.cos(g*.785)+x*math.sin(g*.785)))]
            if r:
                n=max(6,2*round(math.pi*np.mean(r)/(q['w']*.86*z)))
                for j in range(n):
                    g=(j+.5*(i%2))*2*math.pi/n;d=up*math.cos(g)+x*math.sin(g);h=s.cast(l,c,d)
                    if not h: continue
                    p,m,col=h;m=nz(m*.55+d*.45)
                    if not keep(p,m) or (l in s.soft and s.soft[l].find(Vector(p))[2]<clear) or s.hidden(l,p+m*.06): continue
                    f=t-m*(t@m)
                    if np.linalg.norm(f)<.25: f=np.array((0,-1.,0))-m*-m[1]
                    if np.linalg.norm(f)<.1: continue
                    y=pick(col,i,min(j,n-j-(i%2)),p,m)
                    if y is None: continue
                    k_,cc,tp=y;qq=SK[k_];v=1+.05*math.sin(i*7.3+min(j,n-j-(i%2))*4.1)
                    s.put(l,plate(p,m,f,qq['w']*z,qq['L']*z*v,qq['h']*z,qq['lift']*z,cc,tp,k_))
            pos+=q['step']*z;i+=1
    def band(s,l,a,b,at,h,col,inner,gemc=None,front=(0,0,-1),n=10):
        if l[0] in 'FBG':
            P=np.concatenate([P for k,P,c in s.G[l] if k=='Body']).reshape(-1,3);y=.78 if l[0]!='G' else .62;Q=P[np.abs(P[:,1]-y)<.3]
            if len(Q)<4: return
            m=(Q.min(0)+Q.max(0))/2;a=np.array((m[0],y+.0,m[2]));b=a+np.array((0,-1.,0));at=0
        a,b=np.asarray(a,float),np.asarray(b,float);t=nz(b-a);c=a+t*at;f=np.asarray(front,float);f=nz(f-t*(f@t));x=np.cross(f,t);R=[]
        for g in range(n):
            d=f*math.cos(g*6.2832/n)+x*math.sin(g*6.2832/n);r=0
            for o in(0,h*.5,h):
                q=s.cast(l,c+t*o,d,2.2)
                if q: r=max(r,np.linalg.norm(q[0]-c-t*o))
            R.append((d,r))
        rr=[r for _,r in R if r>0]
        if len(rr)<n*.6: return
        m=np.percentile(rr,40);R=[(d,float(np.clip(r or m,m*.9,m*1.12))) for d,r in R];pr=[(0,.0),(0,.13),(.26*h,.13),(.26*h,.07),(.74*h,.07),(.74*h,.13),(h,.13),(h,.0)]
        T=[];C=[]
        for e in range(len(pr)-1):
            (y0,o0),(y1,o1)=pr[e:e+2];cc=inner if e==3 else col*(.72 if e in(0,2,4,6) else 1)
            for g in range(n):
                (d,r),(d2,r2)=R[g],R[(g+1)%n];A_,B_,C_,D_=c+t*y0+d*(r+o0),c+t*y0+d2*(r2+o0),c+t*y1+d2*(r2+o1),c+t*y1+d*(r+o1);T+=[(A_,B_,C_),(A_,C_,D_)];C+=[cc]*2
        T=np.array(T);M=[np.asarray(q) for q in T[0]]
        if np.cross(T[2*n][1]-T[2*n][0],T[2*n][2]-T[2*n][0])@R[0][0]<0: T=T[:,::-1]
        s.put(l,(T,np.array(C)))
        if gemc is not None: s.put(l,gem(c+t*h*.5+R[0][0]*(R[0][1]+.1),R[0][0],-t,.13,.2,col,gemc))
def main(x):
    P=np.concatenate([P for k,P,c in x if k=='Body']);c=np.concatenate([c for k,P,c in x if k=='Body']);a=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);K,i=np.unique(np.round(c,3),axis=0,return_inverse=True);return K[np.bincount(i.ravel(),a).argmax()]
HERO_AS=dict(CapybarelloTosterino='bear',GattinoCactusini='cat',PinguinoGelatoni='penguin',ScorpionoEspressono='crab',LupoMotorupo='wolf',MurenaTrombonena='snake',RagnoLampadagno='spider',RinoceroTamburo='rhino',MammutoAspirauto='elephant',PipistrelloOmbrellello='bat',GorilloFrigorillo='gorilla',ToroMartelloro='cow')
def limbs(name,parts,meta=None,density=.55):
    r=ROW[name];an=HERO_AS.get(name,r['animal']);ca,cb,cg=r['c'];rank=['Common','Uncommon','Rare','Epic','Legendary','Secret','Mythic'].index(r['rarity'])
    # raw colours: light is painted at the very end, over the plates too
    fin,gr=low.finish,low.grade;low.finish=lambda P,c,k,p=False:(None,c,None);low.grade=lambda P,c,y,H:c
    try:
        for q in parts:
            if isinstance(q,Sc) and not getattr(q,'fixed',False):
                if not hasattr(q,'_vox'): q._vox=q.vox
                q.vox=q._vox/1.5 if q._vox>.036 else q._vox;SMOOTH[0]=getattr(q,'limb','')!='O' and q.mat!='glow';q._low=low.lowmesh_(q,density*(1.5 if getattr(q,'limb','') in('H','J') else 1.2 if getattr(q,'limb','')=='O' else .62));q.vox=q._vox
        G,rows,kind=base(name,parts,meta,density)
    finally: low.finish,low.grade=fin,gr
    G={l:[q for q in x if q[0]!='Outline'] for l,x in G.items()};G={l:x for l,x in G.items() if x};rows=[q for q in rows if q[0] in G or q[0]=='B']
    piv={q[0]:np.array(q[2:5],float) for q in rows};par={q[0]:q[1] for q in rows};kids=lambda l:[l]+[m for q in par if par[q]==l for m in kids(q)]
    def scale(l,k):
        ls=kids(l);p=piv[l]
        for m in ls:
            if m in G: G[m]=[(q,(P-p)*k+p,c) for q,P,c in G[m]]
            for q in rows:
                if q[0]==m and m!=l: q[2:5]=[round(float(v),3) for v in (np.array(q[2:5])-p)*k+p]
    clean=False;hero=name in HERO_AS;skin=not hero or name in('ToroMartelloro','RinoceroTamburo','MammutoAspirauto')
    if not hero and 'H' in piv and kind in('walk','walk2','fly','wadd','hop2'): scale('H',1.18)
    for l in list(piv):
        if not hero and len(l)==3 and l[-1]=='2' and l[0] in 'AFBG': scale(l,np.array((1.22,1.,1.22)) if l[0]!='A' else 1.15)
    piv={q[0]:np.array(q[2:5],float) for q in rows}
    for l,x in G.items():
        if not clean and l.endswith('2') and l[0] in 'FBGA':
            for i,(k,P,c) in enumerate(x):
                if k=='Plain' and len(P)%4==0 and an not in('cow','elephant','rhino') and name not in HERO_AS and max(len(np.unique(np.round(q.reshape(-1,3),3),axis=0)) for q in P.reshape(-1,4,3,3))<=5:
                    Q=P.reshape(-1,4,3,3).astype(float).copy()
                    for q in Q:
                        u,n=np.unique(np.round(q.reshape(-1,3),4),axis=0,return_counts=True);tip=u[n.argmax()];b0=u[n<n.max()].mean(0) if (n<n.max()).any() else u.mean(0);L=nz(tip-b0);q[...]=b0+(q-b0)*1.45+((q-b0)@L)[...,None]*L*.25
                    x[i]=(k,Q.reshape(-1,3,3),c)
    D=Dress(G,rows,name);A_,B_,g_=hexc(ca),hexc(cb),hexc(cg);bel=hexc(tint(ca,1.55) if lum(ca)<.6 else '#fff6e4' if lum(ca)<.85 else tint(ca,.9))
    dark=lum(ca)<.5;mant=(np.clip(A_/A_.max()*.42+.03,0,1) if an in SCALE else hexc(tint(ca,1.7))) if dark else B_;acc=B_ if np.abs(B_-A_).max()>.12 else g_;gold=hexc(SIL if ca.lower()[1:3]>'d0' and cb.lower()[1:3]>'d0' and lum(ca)<.75 else GOLD)
    sk='fur' if an in FUR or an in('cow','horse','deer','goat','pig','rabbit','mouse','hedgehog','mole','llama','sheep') or 'Mammut' in name else 'feather' if an in BIRD else 'scale';FIN=an in('shark','whale','seal')
    sh=(.84,1.,1.16,.92,1.08);near=lambda a,b:np.abs(np.asarray(a)-b).max()<.012
    def pick(l,tone=None,tip=None):
        mc=main(G[l])
        def f(col,i,j,p,m):
            v=sh[(i*3+j*2)%5]
            if near(col,mc) and not(an in BIRD and l[:1]=='G' and l.endswith('2')) or near(col,A_): c=(mc if tone is None else tone)*v;return sk,c,(c*1.25+.01 if tip is None else tip*v)
            if near(col,bel): return (None if an!='gorilla' else ('brick',col*v,col*v*1.1)) if sk!='fur' and sk!='feather' or an=='gorilla' else (sk,col*v,col*v*1.1)
            return None
        return f
    if clean and 'H' in piv: scale('H',getattr(sys.modules['pack'].FN,'big',1))
    if clean: return finish(G,rows,kind,name,0)
    # torso
    if 'B' in D.b and skin:
        P=np.concatenate([P for k,P,c in G['B'] if k=='Body']).reshape(-1,3);lo,hi=P.min(0),P.max(0);mid=(lo+hi)/2
        f0=pick('B')
        def torso(col,i,j,p,m):   # the back is lighter: a mantle
            y=f0(col,i,j,p,m)
            if an in('elephant','rhino') and sk=='scale' and m[1]<.05: return None
            if y and y[0]==sk and rank>=2 and m[1]>.35 and dark: v=sh[(i*3+j*2)%5];return y[0],(A_*.45+mant*.55)*v,mant*v*1.1
            return y
        if kind.startswith('walk') and any(l.startswith('F') for l in piv) or kind=='swim': yb=piv['FL'][1] if 'FL' in piv else mid[1];D.rows('B',(0,yb,lo[2]+.12),(0,yb,hi[2]-.1),(0,1,0),sk,torso,size=lambda t:1.12-.2*t)
        elif kind=='slither':
            if name not in HERO_AS:
                D.R=.62;S_=lambda t:math.sin(math.radians(t));C_=lambda t:math.cos(math.radians(t));Q=[np.array((C_(t)*1.25*(1-.12*i/22),.38+.42*i/22*(i/22),.45+S_(t)*1.1)) for i,t in enumerate(np.linspace(-80,300,22))]
                for i in range(2,20,1): D.rows('B',Q[i],Q[i]+(Q[i+1]-Q[i])*.98,(0,1,0),sk,f0,k0=i,keep=lambda p,n:p[1]>.12)
                D.R=.75;D.rows('B',(Q[-1]*np.array((.5,0,.5))+np.array((0,1.1,0))),(0,2.4,.1),(0,0,-1),sk,f0);D.R=4.
        else: D.rows('B',(0,hi[1]-.15,mid[2]),(0,lo[1]+.15,mid[2]),(0,0,-1),sk,torso)
    # head: behind the face only
    ez=None;eyes=None
    if 'H' in D.b:
        N=[P for k,P,c in G['H'] if k in('Neon','Plain')];ez=np.concatenate(N).reshape(-1,3)[:,2].min()+.15 if N else piv['H'][2]
        P=np.concatenate([P for k,P,c in G['H'] if k=='Body']).reshape(-1,3);hc=np.array((0,piv['H'][1]+.35*1.18,0));eyes=np.concatenate([P for k,P,c in G['H'] if k=='Neon']).reshape(-1,3) if any(k=='Neon' for k,_,_ in G['H']) else None
        if eyes is not None: hc[1]=eyes[:,1].mean();ez=eyes[:,2].min()
        z1=P[:,2].max();hp=pick('H',None if rank<2 or not dark else A_*.6+mant*.4)
        if kind=='walk': D.rows('H',(0,hc[1],ez+.42),(0,hc[1],z1-.05),(0,1,0),sk,hp,size=lambda t:.86)
        else:
            t_=P[:,1].max() if an!='rabbit' else hc[1]+.7;cz=(ez+z1)/2+.15;D.rows('H',(0,t_-.06,cz),(0,P[:,1].min()+.1,cz),(0,0,1),sk,hp,keep=lambda p,n:p[2]>ez+.55+.35*(p[1]<hc[1]),size=lambda t:.86)
    # legs, arms, tail, wings
    for l in list(D.b):
        if not skin and not(name=='GorilloFrigorillo' and l[0]=='A') or l[0]=='Q' and an!='octopus': continue
        if name=='MammutoAspirauto' and l[0]=='N' or FIN and l!='T' or an in('elephant','rhino') and sk=='scale' or l in('B','H','J','O') or l[0] in 'WVN' and sk!='feather' and l[0]!='N': continue
        ch=[m for m in par if par[m]==l and m!='O'];P=np.concatenate([P for k,P,c in G[l] if k=='Body']).reshape(-1,3);p0=piv[l]
        if ch: e=piv[ch[0]]
        else: far=P[np.linalg.norm(P-p0,axis=1).argmax()];e=far if l[0] in 'TWNAQ' else np.array((p0[0]+(P[:,0].mean()-p0[0])*.5,.62,P[:,2].mean()+.12))
        if l[0]=='A' and not ch and an!='penguin': e=p0+(far-p0)*.62
        d=e-p0;full=e;worn=rank>=2 and l[0] in 'FBGA' and l.endswith('2') and an!='penguin' and sk!='feather'
        if np.linalg.norm(d)<.25: continue
        if worn: e=p0+d*.42
        up=(0,0,-1) if abs(nz(d)[2])<.8 else (0,1,0);D.rows(l,p0-nz(d)*.12,e,up,sk,pick(l,None,acc if l[0]=='T' and l.endswith('2') else None),k0=len(l),size=lambda t,l=l:(.72 if l.endswith('2') and l[0] in 'FBG' else .9) if l[0] in 'FBGA' else .85)
        if l[0]=='W' and l.endswith('2') and an in BIRD and an!='penguin':
            q=1 if p0[0]>0 else -1
            for i in range(6): D.put(l,leaf(p0+np.array((q*(.05+.05*i),-.05-.12*i,.12+.12*i)),np.array((q*.38,-.75+.22*i,.55+.2*i)),np.array((q*1.,.2,0)),1.25-.07*i,.36,.12,A_*.62*sh[i%5],acc*sh[i%5],.12,.6))
        if rank>=3 and l[0] in 'FBGA' and l.endswith('2') and an!='penguin' and sk!='feather': n_=np.linalg.norm(d);D.band(l,p0,full,n_*(.74 if l[0]!='A' else .8),.34,gold,A_*.45 if not dark else acc,g_ if rank>=4 or l[0] in 'FA' else None)
        elif rank==2 and l[0] in 'FA' and l.endswith('2') and an!='penguin' and sk!='feather': D.band(l,p0,full,np.linalg.norm(d)*.78,.24,gold,gold*.8)
    # mane
    if 'H' in D.b and an in('wolf','lion','dragon','fox','bear','gorilla','eagle','horse','llama','tiger') and (rank>=2 or an in('wolf','lion','gorilla','eagle')):
        z=piv['H'][2]+.12;y=hc[1]-.12;rx=max(.6,P_head(G)*.95);big=.95+.09*rank
        for ring,(n,L,w,zz,sp,off) in enumerate(((13,1.15*big,.56,.30,150,0),(12,.86*big,.46,.05,140,.5))):
            for j in range(n):
                a=(j-(n-1)/2)*2*sp/(n-1)*math.pi/180
                if an in('gorilla','eagle') and abs(a)>.95: continue
                o=np.array((math.sin(a)*rx*.72,y+math.cos(a)*rx*.72,z+zz));d=np.array((math.sin(a),math.cos(a)*(1. if math.cos(a)>0 else .8),.75-.2*ring));v=sh[(j if j<n/2 else n-1-j)%5]
                if ring==0: c,tp=(A_*.8 if an!='eagle' else bel*.8)*v,acc*v
                else: c,tp=mant*.8*v+.0,(mant*1.25+.03)*v if dark else acc*v
                s_=1.12 if abs(a)<.2 else 1-.1*abs(a)/2.6;D.put('H',leaf(o,d,np.array((0,.25,1.)) if abs(math.cos(a))>.3 else np.array((0,0,1.)),L*s_,w,.2,np.clip(c,0,1),np.clip(tp,0,1)))
    # chest: tuft, beads and a gem
    if 'B' in D.b and rank>=3 and skin and kind[:4] in('walk','fly'):
        top=piv['H'][1]-.15 if kind=='walk' else piv['H'][1]-.35;zc=0.;L_=[]
        for q in np.linspace(-1,1,11):
            hx=q*.78*(1 if kind=='walk' else 1.15);hy=top-(1-q*q)*.72-.08;h=D.b['B'].ray_cast(Vector((hx,hy,-5)),Vector((0,0,1)),6)
            if h[0] is not None: L_.append((np.array(h[0]),nz(np.array(h[1])+np.array((0,0,-.4))),q))
        for p,n,q in L_:
            if abs(q)<.05: D.put('B',gem(p+n*.14,n,np.array((0,1.,0)),.27,.38,gold,g_))
            else: D.put('B',bead(p+n*.08,n,np.array((1.,0,0)),.15,gold if round(abs(q)*5)%2 else gold*.7))
    if 'B' in D.b and skin and sk=='fur' and kind=='walk' and an not in('horse','deer','mouse'):
        y0=piv['H'][1]-.25
        for i,(x,y,L) in enumerate(((0,-.62,.95),(.3,-.5,.85),(-.3,-.5,.85),(.58,-.3,.7),(-.58,-.3,.7),(.17,-.18,.8),(-.17,-.18,.8),(.42,-.02,.7),(-.42,-.02,.7))):
            h=D.b['B'].ray_cast(Vector((x,y0+y,-5)),Vector((0,0,1)),6)
            if h[0] is None: continue
            v=sh[(i+1)//2%5];c=(mant if dark else bel) if y<-.4 else A_*1.1;D.put('B',leaf(np.array(h[0])+np.array((0,.12,.06)),np.array((x*.6,-1,-.5)),np.array((0,.3,-1.)),L,.46,.2,np.clip(c*v,0,1),np.clip((mant*1.25+.03 if dark else acc)*v,0,1),-.05))
    # crown gem on the forehead
    if rank>=4 and eyes is not None and r['object'] not in('crown','helmet') and par.get('O')!='H':
        h=D.b['H'].ray_cast(Vector((0,eyes[:,1].max()+.22,-6)),Vector((0,0,1)),8)
        if h[0] is not None: n=nz(np.array(h[1])+np.array((0,.2,-.3)));D.put('H',gem(np.array(h[0])+n*.08,n,np.array((0,1.,0)),.17,.28,gold,g_))
    for l,L in D.out.items():
        for T,c in L:
            if len(T): G[l].append(('Body',T,np.clip(c,0,1)))
    return finish(G,rows,kind,name,sum(len(v) for v in D.out.values()))
def finish(G,rows,kind,name,np_):
    # light
    y0=min(P[...,1].min() for x in G.values() for _,P,_ in x);H=max(P[...,1].max() for x in G.values() for _,P,_ in x)
    for l,x in G.items():
        for i,(k,P,c) in enumerate(x):
            if k in('Body','Plain'): n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;c=np.clip(c*(1+.12*n[:,1:2]),0,1);c=c if l=='O' else low.grade(P,c,y0-.9,H*.8);x[i]=(k,P,c)
    hd.ao(G);STAT[name]=(np_,sum(len(P) for x in G.values() for _,P,_ in x));return G,rows,kind
def P_head(G):
    P=np.concatenate([P for k,P,c in G['H'] if k=='Body']).reshape(-1,3);return float(np.percentile(np.abs(P[:,0]),92))
STAT={};rig.limbs=limbs
if __name__=='__main__':
    for n in sys.argv[sys.argv.index('--')+1:]:
        t=time.time();bpy.ops.wm.read_factory_settings(use_empty=True)
        try: r=rig.pack(n,float(os.environ.get('DENS',.9)));print('HD',n,*r[:4],STAT[n],'even/old',QF,round(time.time()-t,1),'s',flush=True)
        except Exception as e:
            import traceback;traceback.print_exc();print('FAILED',n,repr(e),flush=True)
