"""Renders packed pets with the game's own animation code.  python animshot.py still out.png Name...  |  video out.mp4 Name... (env: T0 T1 FPS W H YAW)"""
import sys,os,json,base64,struct,subprocess,math,numpy as np,bpy,low,rend
from mathutils import Matrix,Euler,Vector
SC=os.environ.get('TMPDIR','/tmp'); LUNE=os.environ['LUNE']
def load(n):
    raw=base64.b64decode(open(f'../game/assets/Pets/{n}.txt').read()); h=struct.unpack('<I',raw[:4])[0]; J=json.loads(raw[4:4+h]); o=4+h; L=[]
    for x in J['l']:
        V=np.frombuffer(raw,'<u2',x['v']*3,o).reshape(-1,3)/65535*x['sz']+x['lo']; o+=x['v']*6; K=np.frombuffer(raw,'u1',x['c']*3,o).reshape(-1,3)/255; o+=x['c']*3; T=np.frombuffer(raw,'<u2',x['t']*3,o).reshape(-1,3); o+=x['t']*6; c=np.frombuffer(raw,'u1',x['t'],o); o+=x['t']; L.append((x['n'],V[T].astype('f4'),K[c]**2.2))
    return J,L
def build(n):
    J,L=load(n); root=bpy.data.objects.new(n,None); bpy.context.scene.collection.objects.link(root); O=[]
    for nm,T,c in L:
        lay,limb=nm.split('@'); me=bpy.data.meshes.new(nm); me.from_pydata(T.reshape(-1,3).tolist(),[],np.arange(len(T)*3).reshape(-1,3).tolist()); a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); a.data.foreach_set('color',np.concatenate([np.repeat(c,3,0),np.ones((len(T)*3,1))],1).astype('f4').ravel()); u=me.uv_layers.new(name='UV'); uv=low.finish(T,c,'gloss',lay=='Plain')[2]; u.data.foreach_set('uv',uv.reshape(-1,2).astype('f4').ravel()); me.materials.append(low.linemat() if lay=='Outline' else low.material({'Neon':'glow','Glass':'glass'}.get(lay,'gloss'))); o=bpy.data.objects.new(nm,me); o.parent=root; bpy.context.scene.collection.objects.link(o); O.append((o,limb))
    return root,O,J
AX=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))   # game axes (Y up, face -Z) -> Blender
def pose(rows,F):
    M={}; R=F['R']; g=Matrix.Translation((0,R[0],0))@(Matrix.Rotation(R[2],4,'Y')@Matrix.Rotation(R[1],4,'X')@Matrix.Rotation(R[3],4,'Z')); sq=Matrix.Diagonal((1-.5*(R[4]-1),R[4],1-.5*(R[4]-1),1)); by={r[0]:r for r in rows}
    def get(l):
        if l in M: return M[l]
        _,par,x,y,z=by[l]; p=F['P'][l]; m=Matrix.Translation((x+p[3],y+p[4],z+p[5]))@(Matrix.Rotation(p[1],4,'Y')@Matrix.Rotation(p[0],4,'X')@Matrix.Rotation(p[2],4,'Z'))@Matrix.Translation((-x,-y,-z)); M[l]=(get(par) if par else g@sq)@m; return M[l]
    return {l:AX@get(l) for l in by}
if __name__=='__main__':
    mode,out,*names=sys.argv[1:]; E=os.environ.get; fps=int(E('FPS',20)); T0,T1=float(E('T0',0)),float(E('T1',12)); W,H=int(E('W',1280)),int(E('H',480)); part=int(E('PART',0)); parts=int(E('PARTS',1))
    bpy.ops.wm.read_factory_settings(use_empty=True); tmp=f'{SC}/an{os.getpid()}'; os.makedirs(tmp); B=[build(n) for n in names]
    for n,b in zip(names,B): json.dump(dict(k=b[2]['k'],r=b[2]['r']),open(f'{tmp}/{n}.json','w'))
    subprocess.run([LUNE,'run','tests/anim.luau',f'{tmp}/o.json',str(fps),','.join(names),tmp,str(T1)],cwd='../game',check=True,stdout=subprocess.DEVNULL); D=json.load(open(f'{tmp}/o.json'))
    gap=float(E('GAP',5.6)); rend.studio(W,H,(0,-19,6.0),80,float(E('LENS',47)),int(E('SPP',6)),ground='#14661f')
    for l,e in zip([o.data for o in bpy.data.objects if o.type=='LIGHT'],(4200,1000,700)): l.energy=e; l.specular_factor=0
    bpy.data.objects.remove(bpy.data.objects['g']); low.floor(); low.backdrop(); sc=bpy.context.scene; fl=[o for o in bpy.data.objects if o.type=='MESH' and not o.parent]
    yaw=[float(y) for y in E('YAW','35').split(',')]
    for i,(root,O,J) in enumerate(B): V=np.concatenate([np.array([v.co[:] for v in o.data.vertices]) for o,_ in O]); k=min(1.2,4.6/max(np.ptp(V[:,0]),V[:,1].max())); root.scale=(k,)*3; root.location=((i-(len(B)-1)/2)*gap,0,0); root.rotation_euler=(0,0,math.radians(180+yaw[i%len(yaw)]))
    fr=range(int(T0*fps),int(T1*fps)) if mode=='video' else [int(float(x)*fps) for x in E('AT','1').split(',')]; os.makedirs(out,exist_ok=True)
    for q,f in enumerate(fr):
        if q%parts!=part: continue
        for (root,O,J),n in zip(B,names):
            M=pose(J['r'],D[n][min(f,len(D[n])-1)])
            for o,l in O: o.matrix_local=M[l]
        sc.render.filepath=os.path.abspath(f'{out}/{f:04d}.png'); bpy.ops.render.render(write_still=True)
