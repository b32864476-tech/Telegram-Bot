"""out/icons_atlas.png -> game/assets/Sheet/{1..n}.txt : palette + run lengths, base64, read by Kit/Art.luau"""
import base64,json,struct,glob,os,numpy as np
from PIL import Image
os.makedirs('game/assets/Sheet',exist_ok=True); [os.remove(f) for f in glob.glob('game/assets/Sheet/*.txt')]
im=np.array(Image.open('out/icons_atlas.png').convert('RGBA')).astype(int); im[im[...,3]<8]=0; H,W=im.shape[:2]
# coarse steps first, then the 256 most used colours, the rest goes to the nearest one
q=im.copy(); q[...,:3]=np.clip(np.round(q[...,:3]/6)*6,0,255); q[...,3]=np.clip(np.round(q[...,3]/17)*17,0,255); q[q[...,3]==0]=0
u,inv,n=np.unique(q.reshape(-1,4),axis=0,return_inverse=True,return_counts=True); inv=inv.reshape(-1); top=np.argsort(-n)[:256]; P=u[top]
d=np.concatenate([((u[i:i+500,None]-P[None])**2*(1,1,1,2)).sum(2).argmin(1) for i in range(0,len(u),500)]); ix=d[inv]
cut=np.flatnonzero(np.diff(ix))+1; st=np.concatenate([[0],cut]); ln=np.diff(np.concatenate([st,[len(ix)]])); b=bytearray()
for s,l in zip(st,ln):
    while l>0:
        k=min(l,32767); b+=bytes([ix[s]])+(bytes([k]) if k<128 else struct.pack('>H',k|32768)); l-=k
head=json.dumps({'w':W,'h':H,'p':len(P),'cols':6,'cell':170,'names':json.load(open('out/icons_atlas.json'))}).encode()
raw=struct.pack('<I',len(head))+head+P.astype('u1').tobytes()+bytes(b); t=base64.b64encode(raw).decode(); N=0
for i in range(0,len(t),180000): N+=1; open(f'game/assets/Sheet/{N}.txt','w').write(t[i:i+180000])
print('colours',len(u),'->',len(P),'text',len(t),'parts',N)
Image.fromarray(P[ix].reshape(H,W,4).astype('u1')).save('out/icons_atlas_game.png')
