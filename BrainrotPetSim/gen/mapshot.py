"""python mapshot.py <view>... renders the map with pets. env PETS=dir with .blend copies (export.py BLEND=dir), SPP, W, H"""
import sys,os,glob,bpy,low,world
from world import *
from mathutils import Vector
def at(x,y,z=0): return (*warp(x,y),z)
VIEW={'over':((-260,-3050,1250),(0,-80,40),30),'hub':((-10,-195,46),(0,30,12),22),'board':((*warp(-18,-6),14),(*warp(-46,-1),12),22),'meadow':(at(-60,-450,130),at(-190,-190,6),26),'beach':(at(60,-500,120),at(205,-230,10),26),'arcade':(at(95,75,120),at(300,270,30),26),'lava':(at(-95,75,120),at(-310,270,34),26),'shop':((*warp(-8,7),13),(*warp(-24,31),13),26),'shop2':((*warp(6,-10),16),(*warp(37,16),13),24),'gate':((*warp(-98,-86),17),(*warp(-150,-142),13),22),'climb':((*warp(-440,-290),90),(*warp(-560,-200),50),24),'cave':((*warp(-428,-354),13),(*warp(-470,-330),10),20),'falls':(at(-70,360,62),at(8,530,50),24),'egg':(at(-190,-250,20),0,24),'egg2':(0,0,24),'isle':(at(40,-900,70),at(180,-760,24),28),'pens':(at(-96,-300,34),at(-128,-370,6),24)}
for k_,i_,d_ in(('egg',0,1),('egg2',3,1)): z_,x_,y_,h_,a_=EGGS[i_]; q_=np.array((S(a_),-C(a_))); w_=np.array((C(a_),S(a_))); VIEW[k_]=((*(np.array((x_,y_))+q_*60-w_*24),17),(x_,y_,13),22)
def vivid(c):  # the same lift as Mesh.luau does in the game
    import colorsys; c=np.atleast_2d(np.asarray(c,float)); u,inv=np.unique(c.round(4),axis=0,return_inverse=True); o=[]
    for q in u:
        h,s,v=colorsys.rgb_to_hsv(*np.clip(q,0,1)**(1/2.2)); o.append(q if v<.1 else np.array(colorsys.hsv_to_rgb(h,min(1,s*1.1+.08) if s>.1 else s,v**.58))**2.2)
    return np.array(o,'f4')[inv.reshape(-1)]
def mesh(name,layers,tile=None):
    out=[]
    for k,L in layers.items():
        if not L: continue
        T=np.concatenate([t for t,_ in L]); c=np.concatenate([np.broadcast_to(c,(len(t),3)) for t,c in L]); c=vivid(c); me=bpy.data.meshes.new(name+'_'+{'Line':'Outline','Lava':'Neon'}.get(k,k)); me.from_pydata(T.reshape(-1,3).tolist(),[],np.arange(len(T)*3).reshape(-1,3).tolist())
        a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); a.data.foreach_set('color',np.concatenate([np.repeat(c,3,0),np.ones((len(T)*3,1))],1).astype('f4').ravel()); n=np.abs(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])); ax=n.argmax(1); sz=8 if k in('Floor','Water') else 3; uv=np.stack([np.where((ax==0)[:,None],T[:,:,1],T[:,:,0]),np.where((ax==2)[:,None],T[:,:,1],T[:,:,2])],-1)/sz; me.uv_layers.new(name='UV').data.foreach_set('uv',uv.astype('f4').ravel())
        m=low.linemat() if k in('Outline','Line') else low.material('glow' if k in('Neon','Lava') else 'gloss') if k!='Water' and k!='Floor' else fmat(k); me.materials.append(m); out.append(me)
    return out
PL=low.linemat
def fmat(k):
    n='LP_'+k
    if n in bpy.data.materials: return bpy.data.materials[n]
    m=low.material('gloss').copy(); m.name=n; next(x for x in m.node_tree.nodes if x.type=='TEX_IMAGE').image=low.floortex(); b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
    if k=='Water': b.inputs['Roughness'].default_value=.25; b.inputs['Specular IOR Level'].default_value=.3
    return m
def add(me,loc=(0,0,0),yaw=0,s=1):
    for x in me: o=bpy.data.objects.new(x.name,x); o.location=loc; o.rotation_euler=(0,0,math.radians(yaw)); o.scale=s if isinstance(s,tuple) else (s,)*3; bpy.context.scene.collection.objects.link(o)
bpy.ops.wm.read_factory_settings(use_empty=True); m,F=ground(); add(mesh('ground',m.L)); add(mesh('flat',F.L)); LIB={}
for n,x,y,z,a,s in PR:
    if n not in LIB: LIB[n]=mesh(n,PROPS[n]().L)
    add(LIB[n],(x,y,z),a,s)
# pets: in pens and beside the eggs
D=os.environ.get('PETS'); SPOT={'CapybarelloTosterino':[(-172,-196),(-66,-390),(14,-58)],'GattinoCactusini':[(-222,-120),(-128,-330)],'PinguinoGelatoni':[(-128,-385)],'MurenaTrombonena':[(-70,-180)],'ScorpionoEspressono':[(-190,-420)],'LupoMotorupo':[(-30,-34.0)],'RinoceroTamburo':[(-64,-330)],'GorilloFrigorillo':[(30,-34)],'ToroMartelloro':[(0,-40)]}
for f in sorted(glob.glob(D+'/*.blend')) if D else []:
    n=os.path.basename(f)[:-6]
    with bpy.data.libraries.load(f) as (src,dst): dst.meshes=[q for q in src.meshes if q.startswith(n)]
    for x,y in SPOT.get(n,[]): u=(x,y) in((-30,-34.0),(30,-34),(0,-40)); x,y=warp(x,y); t=top(x,y); add(dst.meshes,(x,y,(t[0] if t else LAND)+.1+u*3.9),192 if x<0 else 168,1.6)
    for k,x,y,z,a in world.SHOW:
        if k==n: add(dst.meshes,(x,y,z+.1),a+180,1.35)
FONT=bpy.data.fonts.load(os.path.abspath('fonts/FredokaOne-Regular.ttf')); TX={}
def text(n):
    if n in TX: return TX[n]
    out=[]
    for t,x,y,z,h,c,_ in SIGNS.get(n,[]):
        for dy,off,col in((0,.012*h,c),(.06,.11*h,'#07070b')):
            cu=bpy.data.curves.new('t','FONT'); cu.body=t; cu.font=FONT; cu.size=h; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.offset=off; o=bpy.data.objects.new('t',cu); bpy.context.scene.collection.objects.link(o); me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); m_=bpy.data.materials.new('txt'); m_.use_nodes=True; nt=m_.node_tree; b=next(k for k in nt.nodes if k.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Specular IOR Level'].default_value=0; b.inputs['Emission Color'].default_value=(*hexc(col),1); b.inputs['Emission Strength'].default_value=1; me.materials.clear(); me.materials.append(m_); me.name='Text_Body'
            from mathutils import Matrix; me.transform(Matrix.Translation((x,y-.1+dy,z))@Matrix.Rotation(math.pi/2,4,'X')); out.append(me)
    TX[n]=out; return out
for n,x,y,z,a,s in PR: n in SIGNS and add(text(n),(x,y,z),a,s)
PLR=mesh('Player',PROPS['Player']().L)
for x,y,a in[(*warp(a,b),c) for a,b,c in((-20.4,24.6,30),(20,24,-30),(36,9,-62),(-38,2,84),(-4,-52,170),(8,-50,200),(-60,-60,40),(-165,-275,150),(-136,-352,30),(-190,180,30),(170,160,0),(176,-215,190),(-20,300,0))]+[(-14,-190,175)]: add(PLR,(x,y,(top(x,y) or (LAND,))[0]+.15),a)
import rend; sc=bpy.context.scene; W_px,H_px=int(os.environ.get('W',1500)),int(os.environ.get('H',844)); rend.studio(W_px,H_px,(0,0,0),60,30,int(os.environ.get('SPP',6)))
for o in list(bpy.data.objects):
    if o.type=='LIGHT' or o.name=='g': bpy.data.objects.remove(o)
l=bpy.data.lights.new('sun','SUN'); l.energy=4.6; l.angle=.01; l.color=(1,.9,.72); o=bpy.data.objects.new('sun',l); o.rotation_euler=(math.radians(48),0,math.radians(-38)); sc.collection.objects.link(o); l.specular_factor=0; cam=sc.camera; cam.data.clip_end=30000
bg=next(k for k in sc.world.node_tree.nodes if k.type=='BACKGROUND'); [sc.world.node_tree.links.remove(q) for q in list(bg.inputs[0].links)]; nt=sc.world.node_tree; tc=nt.nodes.new('ShaderNodeTexCoord'); sx=nt.nodes.new('ShaderNodeSeparateXYZ'); rp=nt.nodes.new('ShaderNodeValToRGB'); lp=nt.nodes.new('ShaderNodeLightPath'); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; ci=[q for q in mx.inputs if q.type=='RGBA']; rp.color_ramp.elements[0].position=0; rp.color_ramp.elements[0].color=(.62,.92,1.25,1); rp.color_ramp.elements[1].position=.42; rp.color_ramp.elements[1].color=(.06,.28,.95,1); nt.links.new(tc.outputs['Generated'],sx.inputs[0]); nt.links.new(sx.outputs[2],rp.inputs[0]); nt.links.new(lp.outputs['Is Camera Ray'],mx.inputs[0]); ci[0].default_value=(.3,.5,.85,1); nt.links.new(rp.outputs[0],ci[1]); nt.links.new([q for q in mx.outputs if q.type=='RGBA'][0],bg.inputs[0]); bg.inputs[1].default_value=.9; sc.cycles.max_bounces=3; keep=[o for o in bpy.data.objects]; world_=sc.world
sunme=mesh('Sun',PROPS['Sun']().L)
for v in sys.argv[1:]:
    c,t,lens=VIEW[v]; cam.location=c; d=Vector(t)-Vector(c); cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); cam.data.lens=lens
    q=Vector((d.x,d.y,0)).normalized(); side=Vector((q.y,-q.x,0)); 
    if v=='over': p=Vector(c)+q*7000-side*2300+Vector((0,0,330)); k=9
    else: p=Vector(c)+q*3600-side*1300+Vector((0,0,820)); k=5
    add(sunme,p,math.degrees(math.atan2(q.y,q.x))-90,k)
    low.shoot(f'../out/map_{v}.png',.75); print(v,flush=True); break
