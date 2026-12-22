"""python gameshot.py <world 1-5> <view> : renders exactly what is stored in the game files (World<n>.json + packed meshes), so it also checks packing and mirroring"""
import sys,json,glob,base64,struct
W=int(sys.argv[1]); V_=sys.argv[2]; sys.argv=['mapshot.py']
src=open('mapshot.py').read(); a=src.index("bpy.ops.wm.read_factory_settings"); pre=src[:a]; b=src.index("import rend; sc="); c=src.index("sunme="); exec(pre)
import themes; from themes import T
def dec(f):
    b=base64.b64decode(open(f).read()); n=struct.unpack('<I',b[:4])[0]; H=json.loads(b[4:4+n]); o=4+n; L=[]
    for h in H:
        v=np.frombuffer(b,'<u2',h['v']*3,o).reshape(-1,3)/65535*h['sz']+h['lo']; o+=h['v']*6; k=np.frombuffer(b,'u1',h['c']*3,o).reshape(-1,3); o+=h['c']*3; t=np.frombuffer(b,'<u2',h['t']*3,o).reshape(-1,3); o+=h['t']*6; ci=np.frombuffer(b,'u1',h['t'],o); o+=h['t']; q=v[t]; L.append((h['n'],np.stack([q[...,0],-q[...,2],q[...,1]],-1),(k[ci]/255)**2.2))
    return L
def meshes(f,name): D={}; [D.setdefault(k,[]).append((t,c)) for k,t,c in dec(f)]; return mesh(name,D)
J=json.load(open(f'../game/data/World{W}.json')); mx,my=(1,1) if W==1 else T[W][0]; bpy.ops.wm.read_factory_settings(use_empty=True); LIB={}
for f in glob.glob(f'../game/assets/Ground/W{W}_*.txt'): add(meshes(f,'g'))
def lib(n): LIB[n]=LIB.get(n) or meshes(f'../game/assets/{n}.txt',n.split('/')[1]); return LIB[n]
for k,x,y,z,a,sx,sy,sz in J['props']: add(lib('Props/'+J['kinds'][k-1]),(x,-z,y),a,(sx,sz,sy))
for n,x,y,z,a,zi,s in J['br']: add(lib('Props/'+n),(x,-z,y),a,s)
D=json.load(open('../game/data/Data.json')); E=[e for e in D['eggs'] if e['world']==W]
ex=lambda n: (lambda V:(np.ptp(V[:,2]),V[:,2].min()))(np.concatenate([t.reshape(-1,3) for _,t,_ in dec(f'../game/assets/{n}.txt')]))
for z,x,y,zz,a in J['eggs']: n=f'Icons/egg_W{W}E{z}'; h,lo=ex(n); s=9.5/h; add(lib(n),(x,-zz,y-lo*s),a,s)
for z,i,x,y,zz,a in J['show']: n='Pets/'+E[z-1]['pets'][i-1]['id']; h,lo=ex(n); s=5.4/h; add(lib(n),(x,-zz,y+.15-lo*s),a+180,s)
S1=16000; F=themes.hexc(J['seaColor'])
if J['sea'] not in('void',): add(mesh('sea',{'Water':[(np.array([[(-S1,-S1,J['seaY']),(S1,-S1,J['seaY']),(S1,S1,J['seaY'])],[(-S1,-S1,J['seaY']),(S1,S1,J['seaY']),(-S1,S1,J['seaY'])]],float),np.array([F,F]))]}))
exec(src[b:c].replace("5a7","5a7"))
SKY={2:((.02,.01,.08),(.16,.06,.34)),4:((.10,.01,.01),(.62,.12,.03)),5:((.35,.55,.98),(1,.86,.78)),3:((.16,.34,.66),(.72,.86,.98))}
if W in SKY: r_=next(n for n in sc.world.node_tree.nodes if n.type=='VALTORGB').color_ramp.elements; r_[0].color=(*SKY[W][1],1); r_[-1].color=(*SKY[W][0],1); [setattr(e,'color',(*SKY[W][0],1)) for e in list(r_)[1:]]
cc,t,lens=VIEW[V_]; cam=sc.camera; f=lambda p:Vector((p[0]*mx,p[1]*my,p[2])); cam.location=f(cc); cam.rotation_euler=(f(t)-f(cc)).to_track_quat('-Z','Y').to_euler(); cam.data.lens=lens
low.shoot(f'../out/w{W}_{V_}.png',.75)
