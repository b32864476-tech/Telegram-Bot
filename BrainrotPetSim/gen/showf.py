import sys,os,math;sys.path.insert(0,'/private/tmp/claude-501/s/962044499055/scratchpad');sys.path.append('/private/tmp/claude-501/s/962044499055/scratchpad/bl/lib')
import bpy,numpy as np,pk
a=sys.argv[sys.argv.index('--')+1:];out,yaw,dirs,names=a[0],float(a[1]),a[2].split(','),a[3:]
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
def mat(neon):
    m=bpy.data.materials.new('m');m.use_nodes=True;nt=m.node_tree;b=next(k for k in nt.nodes if k.type=='BSDF_PRINCIPLED');v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='Col';nt.links.new(v.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.6
    if neon: nt.links.new(v.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=1.2
    return m
M=[mat(0),mat(1)]
for i,n in enumerate(names):
    for j,d in enumerate(dirs):
        pk.R=d;H,L=pk.load(n)
        for l in L:
            if l['n'] in('Outline','Line'): continue
            W=l['v'][l['t']].reshape(-1,3)*np.array((-.4,.4,-.4));W=np.stack([W[:,0],-W[:,2],W[:,1]],-1);me=bpy.data.meshes.new('p');me.from_pydata(W.tolist(),[],np.arange(len(W)).reshape(-1,3).tolist())
            c=np.repeat((l['c'][l['p']]/255.)**2.2,3,0);at=me.color_attributes.new('Col','FLOAT_COLOR','CORNER');at.data.foreach_set('color',np.concatenate([c,np.ones((len(c),1))],1).astype('f4').ravel());me.materials.append(M[l['n']=='Neon'])
            o=bpy.data.objects.new('p',me);sc.collection.objects.link(o);o.rotation_euler=(0,0,yaw+math.pi);o.location=((i-(len(names)-1)/2)*5.6,0,-j*5.6)
g=bpy.data.meshes.new('g');g.from_pydata([(-60,6,-60),(60,6,-60),(60,6,60),(-60,6,60)],[],[(0,1,2,3)]);gm=bpy.data.materials.new('g');gm.use_nodes=True;next(k for k in gm.node_tree.nodes if k.type=='BSDF_PRINCIPLED').inputs['Base Color'].default_value=(.25,.45,.7,1);g.materials.append(gm);sc.collection.objects.link(bpy.data.objects.new('g',g))
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;bg=next(k for k in w.node_tree.nodes if k.type=='BACKGROUND');bg.inputs[0].default_value=(.75,.85,1,1);bg.inputs[1].default_value=.75
s=bpy.data.lights.new('s','SUN');s.energy=2.6;s.angle=.05;so=bpy.data.objects.new('s',s);so.rotation_euler=(.75,.1,-.5);sc.collection.objects.link(so)
c=bpy.data.cameras.new('c');c.type='ORTHO';hh=5.6*len(dirs);ww=5.6*len(names);c.ortho_scale=max(ww,hh);co=bpy.data.objects.new('c',c);co.location=(0,-30,2.2-(len(dirs)-1)*2.8+2.6);co.rotation_euler=(math.pi/2-.1,0,0);sc.collection.objects.link(co);sc.camera=co
sc.render.engine='CYCLES';sc.cycles.samples=24;sc.cycles.use_denoising=False;sc.view_settings.view_transform='Standard';k=1500/max(ww,hh);sc.render.resolution_x=int(ww*k);sc.render.resolution_y=int(hh*k);sc.render.filepath=out;bpy.ops.render.render(write_still=True)
