import bpy,bmesh,math,sys,os
from mathutils import Matrix,Vector,Euler
sys.path.insert(0,'.'); import defs
OUT='../out'; os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
models=[('Pets',defs.pets()),('Eggs',defs.eggs()),('Breakables',defs.breakables()),('Icons',defs.icons())]
cols=sorted({p['c'] for _,g in models for m in g for p in m.p}); N=16; assert len(cols)<=N*N
idx={c:i for i,c in enumerate(cols)}; px=N*8
img=bpy.data.images.new('BrainrotPalette',px,px); buf=[0.0]*(px*px*4)
for y in range(px):
    for x in range(px):
        i=(y//8)*N+x//8; c=defs.rgb(cols[i]) if i<len(cols) else (255,)*3
        buf[(y*px+x)*4:(y*px+x)*4+4]=[c[0]/255,c[1]/255,c[2]/255,1]
img.pixels=buf; img.filepath_raw=os.path.abspath(OUT+'/BrainrotPalette.png'); img.file_format='PNG'; img.save(); img.pack()
def mat(n,alpha=1,emit=0,rough=.32):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=next(k for k in nt.nodes if k.type=='BSDF_PRINCIPLED'); t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; t.interpolation='Closest'
    nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Alpha'].default_value=alpha
    if emit: nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=emit
    return m
MAT={'p':mat('Plastic'),'n':mat('Neon',1,1.0),'g':mat('Glass',.2,0,.05)}
SUF={'p':'','n':'_Neon','g':'_Glass'}
def prim(bm,p,uvl):
    sx,sy,sz=p['s']; t=bmesh.new(); k=p['k']; big=max(p['s'])
    if k=='s': bmesh.ops.create_uvsphere(t,u_segments=24 if big>1.2 else 14,v_segments=14 if big>1.2 else 8,radius=.5)
    elif k=='c': bmesh.ops.create_cone(t,cap_ends=True,segments=28 if sx>1.2 else 14,radius1=.5,radius2=.5,depth=1)
    elif k=='b': bmesh.ops.create_cube(t,size=1)
    else:
        v=[t.verts.new(c) for c in ((-.5,.5,-.5),(.5,.5,-.5),(.5,-.5,-.5),(-.5,-.5,-.5),(-.5,-.5,.5),(.5,-.5,.5))]
        for f in ((0,1,2,3),(3,2,5,4),(0,4,5,1),(0,3,4),(1,5,2)): t.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(t,faces=t.faces)
    # blender local: x, -z, y  -> size (sx,sz,sy)
    bmesh.ops.scale(t,vec=(sx,sz,sy),verts=t.verts)
    if k!='s':
        w=min(.11,min(p['s'])*.24)
        ed=[e for e in t.edges if k!='c' or any(len(f.verts)>4 for f in e.link_faces)]
        bmesh.ops.bevel(t,geom=ed,offset=w,segments=2 if big>.5 else 1,affect='EDGES',profile=.5,clamp_overlap=True)
    R=Euler([math.radians(a) for a in p['r']][::1],'XYZ')
    # Roblox / three order = Rx*Ry*Rz ; mathutils XYZ euler = Rz*Ry*Rx, so compose by hand
    rx,ry,rz=[math.radians(a) for a in p['r']]
    A=Matrix.Rotation(rx,3,'X')@Matrix.Rotation(ry,3,'Y')@Matrix.Rotation(rz,3,'Z')
    C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
    T=(C@A@C.transposed()).to_4x4(); T.translation=C@Vector(p['p']); bmesh.ops.transform(t,matrix=T,verts=t.verts)
    i=idx[p['c']]; u=((i%N)+.5)/N; v=((i//N)+.5)/N; m={}
    for x in t.verts: m[x]=bm.verts.new(x.co)
    for f in t.faces:
        n=bm.faces.new([m[x] for x in f.verts]); n.smooth=True
        for l in n.loops: l[uvl].uv=(u,v)
    t.free()
info={}
for gi,(gname,g) in enumerate(models):
    col=bpy.data.collections.new(gname); bpy.context.scene.collection.children.link(col)
    for mi,m in enumerate(g):
        root=bpy.data.objects.new(m.name,None); col.objects.link(root); tri=0
        for k in 'png':
            ps=[p for p in m.p if p['m']==k]
            if not ps: continue
            bm=bmesh.new(); uvl=bm.loops.layers.uv.new('UV')
            for p in ps: prim(bm,p,uvl)
            me=bpy.data.meshes.new(m.name+SUF[k]); bm.to_mesh(me); tri+=sum(len(f.verts)-2 for f in bm.faces); bm.free()
            me.materials.append(MAT[k]); o=bpy.data.objects.new(m.name+(SUF[k] or '_Body'),me); o.parent=root; col.objects.link(o)
            w=o.modifiers.new('wn','WEIGHTED_NORMAL'); w.keep_sharp=True; w.weight=80
        info[m.name]=tri
print(info,sum(info.values()))
def export(path,groups):
    for o in bpy.data.objects: o.select_set(False)
    for g in groups:
        for o in bpy.data.collections[g].objects: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_apply=True,export_yup=True,export_format='GLB')
bpy.context.view_layer.update()
export(OUT+'/BrainrotPets_Blender.glb',['Pets']); export(OUT+'/all.glb',['Pets','Eggs','Breakables','Icons'])
# --- presentation scene
sc=bpy.context.scene
for gi,(gname,g) in enumerate(models):
    for mi,m in enumerate(g):
        o=bpy.data.objects[m.name]
        if gname=='Pets': o.location=((mi%6-2.5)*5.2+(1.0 if mi>5 else 0),(6.5 if mi>5 else 0),3.2 if mi>5 else 0); o.rotation_euler=(0,0,math.radians(168))
        else: o.location=((mi-4)*6,-60-gi*8,0)
fl=bpy.data.materials.new('Floor'); fl.use_nodes=True; fb=next(k for k in fl.node_tree.nodes if k.type=='BSDF_PRINCIPLED'); fb.inputs['Base Color'].default_value=(.12,.55,.07,1); fb.inputs['Roughness'].default_value=.45
bm=bmesh.new()
for x in range(-21,22):
    for y in range(-6,12):
        up=3.2 if y>=4 else 0
        bmesh.ops.create_cone(bm,cap_ends=True,segments=16,radius1=.5,radius2=.47,depth=.3,matrix=Matrix.Translation((x*1.7,y*1.4-1,up-.05)))
bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Translation((0,0,-1.1))@Matrix.Diagonal((200,140,2,1)))
bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Translation((0,3.6+20,1.1))@Matrix.Diagonal((200,40,4,1)))
me=bpy.data.meshes.new('floor'); bm.to_mesh(me); bm.free(); me.materials.append(fl); fo=bpy.data.objects.new('floor',me); sc.collection.objects.link(fo)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=next(k for k in w.node_tree.nodes if k.type=='BACKGROUND'); bg.inputs[0].default_value=(.35,.68,1,1); bg.inputs[1].default_value=.55
s=bpy.data.lights.new('sun','SUN'); s.energy=3.0; s.angle=.08; so=bpy.data.objects.new('sun',s); so.rotation_euler=(math.radians(50),math.radians(14),math.radians(-28)); sc.collection.objects.link(so)
c=bpy.data.cameras.new('cam'); c.lens=41; co=bpy.data.objects.new('cam',c); co.location=(0,-34,13.5); co.rotation_euler=(math.radians(74.5),0,0); sc.collection.objects.link(co); sc.camera=co
sc.render.engine='CYCLES'; sc.cycles.samples=40; sc.cycles.use_denoising=True; sc.cycles.max_bounces=5; sc.view_settings.view_transform='Standard'
sc.render.resolution_x=1600; sc.render.resolution_y=900; sc.render.filepath=os.path.abspath(OUT+'/pets_render.png')
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(OUT+'/BrainrotPets.blend'))
bpy.ops.render.render(write_still=True)
