"""Geometry -> compact text files that the game turns into meshes itself (EditableMesh).  python pack.py pets <Name>... | props | icons | ground
file = base64( u32 header length, json header, layers ). layer = vertices u16x3 inside the box, colours u8x3, triangles u16x3, colour index u8"""
import sys,os,json,base64,struct,numpy as np
OUT='../game/assets'
def lin2s(c): return np.clip(np.asarray(c,float),0,1)**(1/2.2)
def enc(layers):
    """layers: [(name, triangles Nx3x3 in Roblox axes, face colours Nx3 linear)] -> text"""
    H=[];blob=b''
    for n,T,c in layers:
        a=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1); T,c=T[a>1e-7],c[a>1e-7]
        for i in range(0,len(T),19000):
            t=T[i:i+19000]; lo=t.reshape(-1,3).min(0); sz=np.maximum(np.ptp(t.reshape(-1,3),axis=0),1e-3); q=np.round((t.reshape(-1,3)-lo)/sz*65535).astype('<u2'); V,ix=np.unique(q,axis=0,return_inverse=True); ix=ix.reshape(-1,3)
            k=(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,0]!=ix[:,2]); ix=ix[k]; cc=lin2s(c[i:i+19000][k]); step=12
            while True:
                K,ci=np.unique(np.round(cc*255/step).astype(int),axis=0,return_inverse=True)
                if len(K)<=255: break
                step*=1.4
            K=np.array([cc[ci.ravel()==j].mean(0) for j in range(len(K))]); assert len(V)<65536
            H.append(dict(n=n,v=len(V),t=len(ix),c=len(K),lo=[round(float(x),4) for x in lo],sz=[round(float(x),4) for x in sz])); blob+=V.astype('<u2').tobytes()+np.round(K*255).astype('u1').tobytes()+ix.astype('<u2').tobytes()+ci.astype('u1').tobytes()
    h=json.dumps(H,separators=(',',':')).encode(); return base64.b64encode(struct.pack('<I',len(h))+h+blob).decode(),sum(x['t'] for x in H)
def neon(T,c):
    """neon parts have one colour each: split by hue"""
    c=np.asarray(c); u=c/(c.max(1,keepdims=True)+1e-6); left=np.arange(len(T)); out=[]
    while len(left): k=np.abs(u[left]-u[left[0]]).max(1)<.22; q=left[k]; out.append(('Neon',T[q],np.broadcast_to(c[q].max(0),(len(q),3)))); left=left[~k]
    return out
def save(path,layers,limit=198000):
    s,t=enc(layers); os.makedirs(os.path.dirname(f'{OUT}/{path}'),exist_ok=True); assert len(s)<limit,(path,len(s)); open(f'{OUT}/{path}.txt','w').write(s); return len(s),t
def fromM(L):
    out=[]
    for k in('Body','Outline','Neon'):
        if not L.get(k): continue
        T=np.concatenate([t for t,_ in L[k]]); c=np.concatenate([np.broadcast_to(c,(len(t),3)) for t,c in L[k]]); T=np.stack([T[...,0],T[...,2],-T[...,1]],-1); out+=neon(T,c) if k=='Neon' else [(k,T,c)]
    return out
if __name__=='__main__':
    what,a=sys.argv[1],sys.argv[2:]
    if what=='pets':
        import bpy,low,zoo,time; zoo.install(); N=low.brain.NEW; three=dict(low.pets3.PETS[:3])
        for n in a:
            t0=time.time()
            for dens in(float(os.environ.get('DENS',.55)),.42,.33,.25):
                bpy.ops.wm.read_factory_settings(use_empty=True); r=low.build(n,low.pet(n,three.get(n) or N[n][0]),density=dens); L=[]
                for o in r.children:
                    me=o.data; V=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',V); T=V.reshape(-1,3,3); c=np.zeros(len(me.loops)*4); me.color_attributes['Col'].data.foreach_get('color',c); c=c.reshape(-1,3,4)[:,0,:3]; T=np.stack([T[...,0],T[...,2],-T[...,1]],-1); k=o.name.split('_')[-1].split('.')[0]; L+=neon(T,c) if k=='Neon' else [(k,T,c)]
                try: res=save('Pets/'+n,L); break
                except AssertionError: pass
            os.environ.get('BLEND') and bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.environ['BLEND'],n+'.blend')); print(n,*res,dens,round(time.time()-t0,1),'s',flush=True)
    if what in('props','icons'):
        import world as w,themes; tot=0
        if what=='icons': import icons; D={k:f for k,f in icons.I.items()}
        else: D=w.PROPS
        for k,f in D.items():
            if a and k not in a: continue
            m=f(); L=[(q+'@'+n,T,c) for n,o in m.limbs.items() for q,T,c in fromM(o.L)] if hasattr(m,'limbs') else fromM(m.L); s,t=save(('Icons/' if what=='icons' else 'Props/')+k,L); tot+=s; print(k,s,t)
        print(len(D),what,tot//1024,'KB')
