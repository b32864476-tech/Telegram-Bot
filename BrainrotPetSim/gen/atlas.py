"""out/icons_atlas{1..n}.png -> game/assets/Sheet/<sheet>_<part>.txt : own palette of 256 colours + run lengths, base64, read by client/Art.luau"""
import base64,json,struct,glob,os,numpy as np
from PIL import Image
def write(S,im,extra):
    im[im[...,3]<8]=0; H,W=im.shape[:2]
    # fine steps first, then the 256 most used colours, the rest goes to the nearest one
    q=im.copy(); q[...,:3]=np.clip(np.round(q[...,:3]/4)*4,0,255); q[...,3]=np.clip(np.round(q[...,3]/17)*17,0,255); q[q[...,3]==0]=0
    u,inv,n=np.unique(q.reshape(-1,4),axis=0,return_inverse=True,return_counts=True); inv=inv.reshape(-1); top=np.argsort(-n)[:256]; P=u[top]
    d=np.concatenate([((u[i:i+500,None]-P[None])**2*(1,1,1,2)).sum(2).argmin(1) for i in range(0,len(u),500)]); ix=d[inv]
    cut=np.flatnonzero(np.diff(ix))+1; st=np.concatenate([[0],cut]); ln=np.diff(np.concatenate([st,[len(ix)]])); b=bytearray()
    for s,l in zip(st,ln):
        while l>0:
            k=min(l,32767); b+=bytes([ix[s]])+(bytes([k]) if k<128 else struct.pack('>H',k|32768)); l-=k
    head=json.dumps({'w':W,'h':H,'p':len(P),**extra}).encode()
    t=base64.b64encode(struct.pack('<I',len(head))+head+P.astype('u1').tobytes()+bytes(b)).decode(); N=0
    for i in range(0,len(t),180000): N+=1; open(f'game/assets/Sheet/{S}_{N}.txt','w').write(t[i:i+180000])
    print('sheet',S,'colours',len(u),'->',len(P),'text',len(t),'parts',N,'mean error',round(float(np.abs(P[ix].reshape(H,W,4)-im)[im[...,3]>0].mean()),2))
if __name__=='__main__':
    os.makedirs('game/assets/Sheet',exist_ok=True); [os.remove(f) for f in glob.glob('game/assets/Sheet/[0-9]*.txt')]; names=json.load(open('out/icons_atlas.json'))
    for S in range(1,1+len(glob.glob('out/icons_atlas[0-9]*.png'))): write(S,np.array(Image.open(f'out/icons_atlas{S}.png').convert('RGBA')).astype(int),{'names':names})
