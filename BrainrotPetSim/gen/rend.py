import bpy,sys,os,math,importlib,time
import numpy as np
from mathutils import Vector
sys.path.insert(0,'.'); from kit import *
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
P=dict(skin=(.5,0,.05),fur=(.6,0,.02),gloss=(.38,0,0),matte=(.72,0,.04),metal=(.18,1,0),glass=(.03,0,0),glow=(.4,0,0),eye=(.04,0,0))
def mat(kind,rough=None):
    n=f'{kind}_{rough}'; 
    if n in bpy.data.materials: return bpy.data.materials[n]
    r,me,ss=P[kind]; m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=next(k for k in nt.nodes if k.type=='BSDF_PRINCIPLED'); a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'
    nt.links.new(a.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough or r; b.inputs['Metallic'].default_value=me
    if ss: b.inputs['Subsurface Weight'].default_value=ss; b.inputs['Subsurface Radius'].default_value=(.35,.12,.06); b.inputs['Subsurface Scale'].default_value=.4
    if kind in('gloss','eye'): b.inputs['Coat Weight'].default_value=.25; b.inputs['Coat Roughness'].default_value=.05
    if kind=='fur': b.inputs['Sheen Weight'].default_value=.0; b.inputs['Sheen Roughness'].default_value=.4
    if kind=='glass': b.inputs['Transmission Weight'].default_value=1; b.inputs['IOR'].default_value=1.12
    if kind=='glow': nt.links.new(a.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=2.2
    return m
def build(name,parts,col=None):
    col=col or bpy.context.scene.collection; root=bpy.data.objects.new(name,None); col.objects.link(root); root['h']=0
    for i,s in enumerate(parts):
        V,T,c=s.mesh(); W=np.stack([V[:,0],-V[:,2],V[:,1]],1); root['h']=max(root['h'],float(V[:,1].max()))
        me=bpy.data.meshes.new(f'{name}_{i}_{s.mat}'); me.from_pydata(W.tolist(),[],T.tolist()); a=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.concatenate([c,np.ones((len(c),1))],1).astype('f4').ravel()); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.materials.append(mat(s.mat,getattr(s,'rough',None))); me.update()
        o=bpy.data.objects.new(me.name,me); o.parent=root; col.objects.link(o)
    return root
def studio(w,h,cam,rx,lens,samples=48,ground='#3f8a34'):
    sc=bpy.context.scene; W=bpy.data.worlds.new('w'); sc.world=W; W.use_nodes=True; nt=W.node_tree; bg=next(k for k in nt.nodes if k.type=='BACKGROUND')
    tc=nt.nodes.new('ShaderNodeTexCoord'); sp=nt.nodes.new('ShaderNodeSeparateXYZ'); cr=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(tc.outputs['Generated'],sp.inputs[0]); nt.links.new(sp.outputs[2],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0]); cr.color_ramp.elements[0].color=(.6,.72,.85,1); cr.color_ramp.elements[1].color=(.10,.36,.9,1); cr.color_ramp.elements[1].position=.7; bg.inputs[1].default_value=.5
    def area(loc,e,s,col):
        l=bpy.data.lights.new('a','AREA'); l.energy=e; l.size=s; l.color=col; o=bpy.data.objects.new('a',l); o.location=loc; o.rotation_euler=(Vector((0,0,2))-Vector(loc)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
    area((-9,-12,13),3600,5,(1,.93,.82)); area((12,-9,6),1100,8,(.75,.87,1)); area((3,13,11),3200,5,(1,.85,.7))
    c=bpy.data.cameras.new('c'); c.lens=lens; o=bpy.data.objects.new('c',c); o.location=cam; o.rotation_euler=(math.radians(rx),0,0); sc.collection.objects.link(o); sc.camera=o
    m=bpy.data.materials.new('g'); m.use_nodes=True; b=next(k for k in m.node_tree.nodes if k.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(*hexc(ground),1); b.inputs['Roughness'].default_value=.35
    import bmesh; from mathutils import Matrix; bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=80)
    for x in range(-14,15):
        for y in range(-6,14):
            t=bmesh.ops.create_cone(bm,cap_ends=True,segments=28,radius1=.36,radius2=.34,depth=.16,matrix=Matrix.Translation((x*1.2,y*1.2,.05)))
    me=bpy.data.meshes.new('g'); bm.to_mesh(me); bm.free(); me.materials.append(m); g=bpy.data.objects.new('g',me); bv=g.modifiers.new('b','BEVEL'); bv.width=.03; bv.segments=2; bv.limit_method='ANGLE'; sc.collection.objects.link(g)
    sc.render.engine='CYCLES'; sc.cycles.samples=samples; sc.cycles.use_denoising=True; sc.cycles.max_bounces=7; sc.cycles.use_adaptive_sampling=True; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Punchy'; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.view_settings.exposure=.45
if __name__=='__main__':
    names=sys.argv[2:]; L_=[]
    for a in sys.argv[1].split(','): L_+=importlib.import_module(a).PETS
    if names: L_=[x for x in L_ if any(q in x[0] for q in names[1:])]
    reset(); n=len(L_); t=time.time(); out=names[0] if names else 'x'; R=(n+2)//3 if n>3 else 1; per=math.ceil(n/R)
    for i,(k,f) in enumerate(L_):
        r=build(k,f()); r.location=((i%per-(per-1)/2)*5.4,(i//per)*0,-(i//per)*0); r.location.y=(R-1-i//per)*7.5-0; r.location.x+=(i//per%2)*0; r.rotation_euler=(0,0,math.radians(180+[20,0,-14][i%3])); print(k,round(time.time()-t,1),round(r['h'],2),flush=True)
    if R==1: studio(1500,720,(0,-19,5.4),82,40,32)
    else: studio(1500,1300,(0,-25,18),58,38,28)
    s=bpy.context.scene; s.render.filepath=os.path.abspath(f'../out/{out}.png'); bpy.ops.render.render(write_still=True)
