"""UI icons as solid sculptures: smooth matte shapes and ONE outline around the whole icon (no lines inside).  python icons2.py [names] -> ../out/icons/*.png + ../game/assets/Icons/*.txt"""
import sys,os,math,numpy as np, low, pack
from kit import *
S=lambda a:math.sin(math.radians(a)); C=lambda a:math.cos(math.radians(a))
def PG(poly,h,r=.12,ro=None,c=(0,0,0)):
    """rounded prism of a 2D polygon (x,y), half thickness h along z"""
    P=np.array(poly,'f4'); Q=np.roll(P,-1,0)
    def f(p):
        q=L(p,c,ro); x=q[:,None,:2]-P[None]; e=(Q-P)[None]; t=np.clip((x*e).sum(2)/((e*e).sum(2)+1e-9),0,1); d=ln(x-e*t[...,None]).min(1); a,b=P[None],Q[None]; y=q[:,None,1]; cr=((a[...,1]>y)!=(b[...,1]>y))&(q[:,None,0]<(b[...,0]-a[...,0])*(y-a[...,1])/(b[...,1]-a[...,1]+1e-12)+a[...,0]); d=np.where(cr.sum(1)%2==1,-d,d)
        u=d+r; v=np.abs(q[:,2])-h+r; return np.sqrt(np.maximum(u,0)**2+np.maximum(v,0)**2)+np.minimum(np.maximum(u,v),0)-r
    return f
Go,Go2,Go3='#ffc21a','#e09a12','#ffdc52'; Br='#8a4a1f'; Br2='#6b3413'; St='#c3ccda'; Dk='#262c3d'; Wh='#f6f8ff'
I={}
def ico(f): I[f.__name__]=f; return f
def one(*L_):
    """[(sdf, colour)...] -> each colour block is its own clean solid"""
    out=[]
    for f,c in L_: s=Sc('gloss',.03); s.add(f,c,0); out.append(s)
    return out
FR=(90,0,0)
star=lambda R,r,n=5,o=0:[((R if i%2==0 else r)*S(180*i/n+o),(R if i%2==0 else r)*C(180*i/n+o)) for i in range(2*n)]
circ=lambda R,n=28,x=0,y=0:[(x+R*S(360*i/n),y+R*C(360*i/n)) for i in range(n)]
heart=lambda k:[(k*16*S(a)**3/16,k*(13*C(a)-5*C(2*a)-2*C(3*a)-C(4*a))/16+.12*k) for a in range(0,360,9)]
@ico
def Heart(): return one((PG(heart(1.5),.42,.34),'#ff3f6a'),(E((-.72,.72,-.36),(.3,.2,.1),(0,0,28)),'#ffb3c6'))
@ico
def Coin(): return one((CY((0,0,0),1.5,.26,.12,FR),Go2),(CY((0,0,-.1),1.2,.26,.08,FR),Go3),(PG(star(.78,.36),.2,.05,c=(0,-.02,-.3)),Go2))
@ico
def Rebirth(): return one((PG(star(1.62,.82),.36,.24),'#8a45ff'),(PG(star(.86,.44),.2,.12,c=(0,0,-.3)),'#e2c2ff'))
@ico
def Bolt(): return one((PG([(.55,1.7),(-1.05,-.2),(-.1,-.2),(-.5,-1.7),(1.1,.38),(.14,.38)],.34,.13),Go))
@ico
def Clover(): return one((U(E((0,0,0),(.4,.4,.26)),*[PG(np.array(heart(.72))@np.array([[C(a),S(a)],[-S(a),C(a)]])+(S(a)*-.78,C(a)*.78),.3,.2) for a in(45,135,225,315)]),'#35b84a'),(TB([(0,-.1,.05),(.12,-1.0,.05),(.42,-1.75,.05)],[.12,.13,.16]),'#1f8a34'),(E((0,0,-.2),(.22,.22,.16)),'#7de88a'))
@ico
def Gear(): return one((lambda p,f=U(CY((0,0,0),1.12,.34,.08,FR),*[RB((S(a)*1.25,C(a)*1.25,0),(.27,.36,.34),.09,(0,0,-a)) for a in range(0,360,45)]),g=CY((0,0,0),.5,.8,.05,FR):np.maximum(f(p),-g(p)),St),(lambda p,f=CY((0,0,-.12),.82,.3,.05,FR),g=CY((0,0,0),.5,.8,.05,FR):np.maximum(f(p),-g(p)),'#8d99b0'))
@ico
def Lock(): return one((TB([(-.62,.2,0),(-.62,.85,0),(-.42,1.28,0),(0,1.46,0),(.42,1.28,0),(.62,.85,0),(.62,.2,0)],.2),St),(RB((0,-.5,0),(1.12,.95,.5),.24),Go),(U(E((0,-.32,-.5),(.24,.24,.12)),RB((0,-.72,-.5),(.11,.34,.1),.05)),Dk))
@ico
def Magnet():
    a=[(S(t)*.95,.0-C(t)*.95,0) for t in range(-90,91,15)]; return one((TB([(-.95,.7,0)]+a+[(.95,.7,0)],.42),'#ee3b45'),(U(CY((-.95,1.0,0),.46,.36,.1),CY((.95,1.0,0),.46,.36,.1)),Wh))
@ico
def Paw(): return one((U(E((0,-.55,0),(1.0,.82,.42)),E((-.42,-.8,0),(.55,.5,.4)),E((.42,-.8,0),(.55,.5,.4))),'#ffb57a'),(U(*[E((x,y,0),(.33,.45,.3),(0,0,-x*16)) for x,y in((-1.22,.38),(-.46,.98),(.46,.98),(1.22,.38))]),'#ffb57a'))
@ico
def Sword():
    r=(0,0,-42); q=lambda x,y:(x*C(42)+y*S(42),-x*S(42)+y*C(42)); rp=lambda P:[q(*p) for p in P]; return one((PG(rp([(-.3,-.5),(.3,-.5),(.3,1.45),(0,1.95),(-.3,1.45)]),.16,.07),'#dfe8f5'),(PG(rp([(-.05,-.5),(.05,-.5),(.05,1.4),(-.05,1.4)]),.2,.03),'#a9b6cc'),(PG(rp([(-.85,-.78),(.85,-.78),(.85,-.45),(-.85,-.45)]),.3,.12),Go),(PG(rp([(-.16,-1.6),(.16,-1.6),(.16,-.7),(-.16,-.7)]),.18,.1),Br),(E((*q(0,-1.72),0),(.27,.27,.27)),Go))
@ico
def Trophy(): return one((CY((0,.62,0),.72,.82,.12,None,1.08),Go),(CY((0,1.4,0),1.16,.12,.08),Go3),(U(TB([(.95,1.15,0),(1.55,1.0,0),(1.5,.35,0),(.8,-.0,0)],.14),TB([(-.95,1.15,0),(-1.55,1.0,0),(-1.5,.35,0),(-.8,-.0,0)],.14)),Go2),(CY((0,-.55,0),.22,.5,.05),Go2),(RB((0,-1.3,0),(.82,.3,.62),.12),Br2),(PG(star(.42,.2),.1,.04,c=(0,.62,-.92)),Wh))
@ico
def Gift(): return one((RB((0,-.45,0),(1.12,.95,1.0),.14),'#ee3b6a'),(RB((0,.55,0),(1.28,.3,1.16),.12),'#ff5c88'),(U(RB((0,-.42,0),(.24,.99,1.05),.05),RB((0,.56,0),(.26,.34,1.21),.06),RB((0,-.42,0),(1.17,.99,.24),.05),RB((0,.56,0),(1.33,.34,.26),.06)),Go3),(U(TO((.46,1.14,0),.34,.15,(74,0,38)),TO((-.46,1.14,0),.34,.15,(74,0,-38)),E((0,.95,0),(.24,.2,.24))),Go))
@ico
def Book(): return one((RB((0,0,0),(1.15,1.45,.34),.1),'#18b8a6'),(RB((.12,0,0),(1.12,1.32,.24),.04),Wh),(RB((-1.02,0,0),(.18,1.46,.38),.12),'#0d8577'),(PG(star(.62,.3),.1,.05,c=(.12,.3,-.36)),Go),(RB((.12,-.78,-.34),(.55,.1,.06),.04),Go))
@ico
def Ticket():
    k=lambda p:np.stack([p[:,0]*C(12)+p[:,1]*S(12),-p[:,0]*S(12)+p[:,1]*C(12),p[:,2]],1); b=PG([(-1.55,-.9),(1.55,-.9),(1.55,.9),(-1.55,.9)],.18,.12); cut=U(CY((-1.6,0,0),.34,.6,.02,FR),CY((1.6,0,0),.34,.6,.02,FR)); return one((lambda p:np.maximum(b(k(p)),-cut(k(p))),'#ff3f5e'),(lambda p:PG([(-1.02,-.58),(1.02,-.58),(1.02,.58),(-1.02,.58)],.22,.06)(k(p)),'#fff3d0'),(lambda p:PG(star(.5,.24),.3,.04)(k(p)),Go))
@ico
def Globe(): return one((E((0,.22,0),(1.12,1.12,1.12)),'#8fe6ff'),(U(E((-.45,.62,-.78),(.42,.36,.36)),E((.4,.0,-.9),(.36,.46,.3)),E((-.35,-.32,-.86),(.24,.2,.24)),E((.62,.85,-.45),(.26,.2,.3))),'#35b84a'),(TB([(S(t)*1.42,.22+C(t)*1.42,0) for t in range(-5,186,16)],.11),Go),(U(CY((0,-1.4,0),.16,.24,.03),CY((0,-1.6,0),.75,.14,.08)),Go2))
@ico
def Backpack(): return one((RB((0,-.15,0),(1.08,1.28,.6),.42),'#2f7fe6'),(TB([(-.36,1.0,0),(-.3,1.45,0),(.3,1.45,0),(.36,1.0,0)],.12),'#1f5cb0'),(RB((0,.5,-.18),(.98,.56,.54),.3),'#4fa0ff'),(RB((0,-.72,-.5),(.74,.46,.3),.18),'#4fa0ff'),(RB((0,-.02,-.72),(.2,.24,.1),.07),Go),(U(RB((-1.12,-.6,0),(.24,.5,.36),.14),RB((1.12,-.6,0),(.24,.5,.36),.14)),'#2468c8'))
@ico
def Cart(): return one((PG([(-1.2,.55),(1.3,.55),(1.0,-.55),(-.92,-.55)],.62,.1),'#ffc21a'),(U(*[PG([(x-.09,.38),(x+.09,.38),(x*.88+.09,-.4),(x*.88-.09,-.4)],.66,.03) for x in(-.7,-.1,.5)]),Wh),(TB([(-1.15,.5,0),(-1.4,.95,0),(-1.75,1.0,0)],.12),St),(U(CY((-.62,-1.0,0),.3,.5,.06,FR),CY((.72,-1.0,0),.3,.5,.06,FR)),Dk),(TB([(-.9,-.62,0),(.95,-.62,0)],.1),St),(E((-.35,.8,0),(.46,.46,.46)),'#ff5ca0'),(E((.5,.76,0),(.42,.42,.42)),'#3fbf52'))
@ico
def Boot(): return one((U(RB((-.35,.5,0),(.52,.9,.5),.18),RB((.2,-.62,0),(1.08,.5,.54),.26)),'#2f8bea'),(RB((.2,-1.15,0),(1.16,.17,.6),.08),Wh),(RB((-.35,1.36,0),(.62,.2,.6),.12),Wh),(PG([(-.6,.5),(-1.0,.62),(-1.75,1.25),(-1.7,.75),(-1.55,.6),(-1.6,.25),(-1.35,.15),(-1.3,-.12),(-.6,-.1)],.12,.07,c=(0,0,-.3)),'#dfeaff'),(RB((.75,-.5,-.02),(.3,.1,.57),.05),'#7cc0ff'))
@ico
def Clock(): return one((CY((0,0,0),1.5,.32,.12,FR),Go),(CY((0,0,-.1),1.2,.3,.05,FR),Wh),(TB([(0,0,-.42),(0,.75,-.42)],.09),Dk),(TB([(0,0,-.42),(.5,-.2,-.42)],.09),Dk),(E((0,0,-.45),(.16,.16,.1)),'#ee3b45'))
@ico
def Crown(): return one((PG([(-1.35,-.6),(1.35,-.6),(1.55,1.0),(.75,.2),(0,1.35),(-.75,.2),(-1.55,1.0)],.42,.12),Go),(RB((0,-.82,0),(1.42,.24,.5),.1),Go2),(U(E((-1.55,1.08,0),(.24,.24,.24)),E((0,1.45,0),(.27,.27,.27)),E((1.55,1.08,0),(.24,.24,.24))),'#ff4f8a'),(E((0,-.12,-.42),(.26,.3,.14)),'#ee3b45'),(U(E((-.8,-.22,-.42),(.17,.2,.12)),E((.8,-.22,-.42),(.17,.2,.12))),'#2f9bf0'))
def potion(c,c2): return one((E((0,-.42,0),(1.12,1.08,1.0)),c),(E((-.42,-.02,-.74),(.22,.3,.16),(0,0,24)),c2),(CY((0,.72,0),.38,.36,.05),'#d5e4f7'),(CY((0,.98,0),.5,.13,.07),Go),(CY((0,1.32,0),.32,.26,.08,None,.36),Br))
I.update(PotionCoins=lambda:potion('#ffb81a','#ffe9a0'),PotionLuck=lambda:potion('#35b84a','#aaf5b4'),PotionDamage=lambda:potion('#ee3b45','#ffb0b0'),PotionSpeed=lambda:potion('#2f9bf0','#b0dcff'))
def chest(c,c2,n): 
    lid=lambda p:np.maximum(CY((0,.18,0),.98,1.42,.12,(0,0,90))(p),-(p[:,1]-.2)); return one((RB((0,-.55,0),(1.42,.72,.95),.1),c),(lid,c2),(U(*[lambda p,x=x:np.minimum(RB((x,-.55,0),(.17,.76,1.0),.05)(p),np.maximum(CY((x,.18,0),1.05,.17,.05,(0,0,90))(p),-(p[:,1]-.16))) for x in(-1.0,1.0)]),Go),(RB((0,.16,-.0),(1.46,.1,1.0),.05),n),(RB((0,.08,-1.02),(.28,.34,.12),.07),Go3),(U(E((0,.14,-1.14),(.09,.09,.06)),RB((0,-.02,-1.14),(.04,.12,.05),.03)),Dk))
I['Chest']=lambda:chest('#a34a1c','#bf5a24','#ffe12e')
def gem(x,y,z,k):
    r=low.Raw(); n=8; T=[(.62*C(360*i/n+22.5),.95,.62*S(360*i/n+22.5)) for i in range(n)]; M_=[(1.4*C(360*i/n+22.5),.42,1.05*S(360*i/n+22.5)) for i in range(n)]; T=[(1.25*a,b,1.1*c) for a,b,c in T]; V=[np.array(p)*k+(x,y,z) for p in T+M_+[(0,-1.45,0),(0,.95,0)]]; b=np.array((.18,.62,1.))
    def tri(i,j,l,s): a=[V[i],V[j],V[l]]; c=np.mean(a,0)-(x,y+.1*k,z); a=a if np.cross(a[1]-a[0],a[2]-a[0])@c>0 else a[::-1]; o=len(r.V); r.V+=a; r.T.append((o,o+1,o+2)); r.K.append(np.clip(b*s+.1*(s>1.1),0,1)**2.0)
    for i in range(n):
        j=(i+1)%n; s=(1.0,.82,1.12,.92)[i%4]; tri(i,j,17,1.3); tri(n+i,n+j,i,s*1.12); tri(n+j,j,i,s*1.2); tri(n+i,n+j,16,s*.86)
    return r
@ico
def Gem(): return [gem(0,.15,0,1.2)]
@ico
def GemPile(): return [gem(0,.85,.4,.72),gem(-1.05,-.45,0,.72),gem(1.05,-.45,0,.72),gem(0,-.75,-.6,.72)]
I['GemChest']=lambda:chest('#5a2bd8','#7440f5','#4fe3ff')+[gem(1.0,-1.0,-1.35,.42),gem(-.95,-1.02,-1.3,.36)]
@ico
def Wheel():
    cols=('#ee3b45','#2f9bf0',Go,'#35b84a','#a95cff','#ff8a2a','#ff5ca0','#1cbaac'); return one((CY((0,.15,0),1.5,.26,.1,FR),Go2),*[(PG([(0,0)]+[(1.26*S(45*i+t),1.26*C(45*i+t)) for t in(0,15,30,45)],.2,.03,c=(0,.15,-.16)),c) for i,c in enumerate(cols)],(CY((0,.15,-.3),.32,.16,.06,FR),Go3),(PG([(-.26,1.95),(.26,1.95),(0,1.3)],.2,.08,c=(0,0,-.3)),Wh),(U(RB((0,-1.62,.1),(.9,.17,.4),.08),TB([(-.55,-1.5,.1),(-.3,-1.1,.2)],.14),TB([(.55,-1.5,.1),(.3,-1.1,.2)],.14)),Br))
I['Shop']=I['Cart']
EGG={1:('#1f8a34','#ffd23a','#c7ff2e'),2:('#5a2bd8','#ff8a2a','#4fe3ff'),3:('#bfeaff','#2f7bd6','#39ffb0'),4:('#7a1c20','#ffb01e','#ff3a1a'),5:('#fff4e0','#ffc84a','#ff9be0')}
UP=3
def clean(Q):
    """drop slivers left by the decimation: they shade as dark specks"""
    import bmesh
    v,ix=np.unique(np.round(Q.reshape(-1,3),4),axis=0,return_inverse=True); bm=bmesh.new(); vs=[bm.verts.new(x) for x in v.tolist()]
    for t in ix.reshape(-1,3).tolist():
        try: len(set(t))==3 and bm.faces.new([vs[i] for i in t])
        except ValueError: pass
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.05); bm.normal_update(); bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(2),use_dissolve_boundaries=False,verts=bm.verts[:],edges=bm.edges[:]); bmesh.ops.triangulate(bm,faces=bm.faces[:],ngon_method='BEAUTY'); R=np.array([[x.co[:] for x in f.verts] for f in bm.faces],'f4'); bm.free(); return R
def smin(D,k=.3):
    """soft union: the shell of the outline has no folds where two parts meet, so no black lines inside the icon"""
    a=D[0]
    for b in D[1:]: h=np.maximum(k-np.abs(a-b),0)/k; a=np.minimum(a,b)-h*h*k*.25
    return a
def build(n):
    ps=I[n](); sc=[p for p in ps if isinstance(p,Sc)]; out=[]; raws=[p for p in ps if not isinstance(p,Sc)]
    for s in sc:
        s.shade=0; s.vox=.036; s.field=lambda p,s=s:Sc.field(s,p-A(0,UP,0)); V,T,_=s.mesh(); V=V-A(0,UP,0); a=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1).sum()/2; Q=low.decimate(V,T,int(np.clip(a*110,160,1500)),False); Q=clean(Q if low.vol(Q)>0 else Q[:,::-1]); n_=np.cross(Q[:,1]-Q[:,0],Q[:,2]-Q[:,0]); n_/=np.linalg.norm(n_,axis=1,keepdims=True); out.append(('Smooth' if a>1.2 else 'Plain',Q,np.tile(low.hexc(s.g[0][2]),(len(Q),1))))
    for r in raws: Q=np.array(r.V)[np.array(r.T)]; out.append(('Plain',Q,np.array(r.K)))
    if sc: 
        u=Sc('glow',.05); u.g=[g for s in sc for g in s.g]; u.shade=0; f=[g[1] for g in u.g]; u.field=lambda p:smin([q(p-A(0,UP,0)) for q in f])-.11; V,T,_=u.mesh(); V=V-A(0,UP,0); Q=low.decimate(V,T,2000,False); Q=Q if low.vol(Q)<0 else Q[:,::-1]
        # triangles turned over by the decimation would show as black cracks on the front: keep only those that look inside
        m=Q.mean(1); h=.02; F=lambda p:smin([q(p) for q in f]); g=np.stack([F((m+np.eye(3)[k]*h).astype('f4'))-F((m-np.eye(3)[k]*h).astype('f4')) for k in range(3)],1); w=np.cross(Q[:,1]-Q[:,0],Q[:,2]-Q[:,0]); ok=(w*g).sum(1)<-.25*np.linalg.norm(w,axis=1)*(np.linalg.norm(g,axis=1)+1e-9); Q=Q[ok]; out.append(("Outline",Q,np.zeros((len(Q),3))))
    for r in raws: Q=low.hull(np.array(r.V)[np.array(r.T)],.12); out.append(('Outline',Q,np.zeros((len(Q),3))))
    fl=lambda T:(T*A(1,1,-1))[:,::-1]; return [(k,fl(T),c) for k,T,c in out]   # front towards +Z like every packed model
def rmesh(name,layers):
    import bpy; o=[]
    for i,(k,T,c) in enumerate(layers):
        T=np.stack([T[...,0],-T[...,2],T[...,1]],-1); v,ix=np.unique(np.round(T.reshape(-1,3),4),axis=0,return_inverse=True); me=bpy.data.meshes.new(f'{name}_{k}{i}'); me.from_pydata(v.tolist(),[],ix.reshape(-1,3).tolist()); a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); a.data.foreach_set('color',np.concatenate([np.repeat(c,3,0),np.ones((len(T)*3,1))],1).astype('f4').ravel())
        if k=='Outline': m=low.linemat()
        else:
            m=low.material('gloss')
        me.materials.append(m); u=me.uv_layers.new(name='UV'); u.data.foreach_set('uv',(low.finish(layers[i][1],c,'gloss')[2] if k=='Smooth' else np.full((len(T),3,2),.5)).reshape(-1,2).astype('f4').ravel())
        if k=='Smooth': [setattr(p,'use_smooth',True) for p in me.polygons]
        ob=bpy.data.objects.new(me.name,me); bpy.context.scene.collection.objects.link(ob); o.append(ob)
    return o
def stage(px=256):
    import bpy,rend; from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True); rend.studio(px,px,(0,-30,7),75,62,24); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type=='LIGHT' or o.name=='g']; sc=bpy.context.scene; sc.render.film_transparent=True; sc.render.image_settings.color_mode='RGBA'; sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'; sc.view_settings.exposure=0
    for e,rx,rz in((3.2,48,-32),(1.1,60,70)): l=bpy.data.lights.new('s','SUN'); l.energy=e; o=bpy.data.objects.new('s',l); o.rotation_euler=(math.radians(rx),0,math.radians(rz)); sc.collection.objects.link(o)
    bg=next(k for k in sc.world.node_tree.nodes if k.type=='BACKGROUND'); [sc.world.node_tree.links.remove(l) for l in list(bg.inputs[0].links)]; bg.inputs[0].default_value=(.8,.85,1,1); bg.inputs[1].default_value=.75; sc.camera.data.type='ORTHO'; return sc
def snap(sc,obs,out,yaw=-20,pad=1.05):
    import bpy; from mathutils import Vector
    for o in obs: o.rotation_euler=(0,0,math.radians(yaw))
    cam=sc.camera; bpy.context.view_layer.update(); V=np.concatenate([np.array([o.matrix_world@v.co for v in o.data.vertices]) for o in obs]); R3=cam.rotation_euler.to_matrix(); r=np.array(R3.transposed()); U_=V@r.T; mid=(U_.min(0)+U_.max(0))/2; cam.location=Vector(r.T@mid)+R3@Vector((0,0,80)); cam.data.ortho_scale=np.ptp(U_,axis=0)[:2].max()*pad; cam.data.clip_end=400; sc.render.filepath=os.path.abspath(out); bpy.ops.render.render(write_still=True); [bpy.data.objects.remove(o) for o in obs]
if __name__=='__main__':
    q=sys.argv[1:]; names=[n for n in I if not q or n in q]; sc=stage()
    for n in names:
        L_=build(n); print(n,*pack.save('Icons/'+n,L_),flush=True); snap(sc,rmesh(n,L_),f'../out/icons/{n}.png',yaw=-16)
