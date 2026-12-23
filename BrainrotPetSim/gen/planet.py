"""python3 planet.py <map of world 1 from above.png> [preview.png] : the planet of the meteor film. The big island in the middle is the real map of world 1
(taken with `film.luau top`), the other continents have the same four lands. -> assets/Sheet/Earth_*.txt (whole visible side) and Isle_*.txt (the island, finer).
File = base64(DXT1 blocks, 4 bits a point), cut into pieces of 180000 letters. Client/Planet.luau unpacks them and has the same projection."""
import sys,base64,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G, map_coordinates as MC
SQ=.8; EDGE=np.radians(100); ISLE=np.radians(20); LAND=np.radians(17.5)     # a point r (0..1) of the picture lies asin(r sin(SQ EDGE))/SQ away from the middle
st=lambda x,a,b:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def dirs(n,edge):
    g=(np.arange(n)+.5)/n*2-1; u,v=np.meshgrid(g,-g); r=np.hypot(u,v); th=np.arcsin(np.clip(r*np.sin(SQ*edge),0,1))/SQ; s=np.sin(th)/np.maximum(r,1e-6); return np.stack([u*s,v*s,np.cos(th)],-1).astype('f4'),th,u,v
rs=np.random.RandomState(4); TAB=rs.rand(64,64,64).astype('f4')
def noise(p): return MC(TAB,[(p[...,i]%64) for i in range(3)],order=1,mode='grid-wrap') if 0 else sm(p)
def sm(p):
    i=np.floor(p).astype(int); f=(p-i).astype('f4'); f=f*f*f*(f*(f*6-15)+10); o=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): o=o+TAB[(i[...,0]+a)%64,(i[...,1]+b)%64,(i[...,2]+c)%64]*(f[...,0] if a else 1-f[...,0])*(f[...,1] if b else 1-f[...,1])*(f[...,2] if c else 1-f[...,2])
    return o
def fbm(p,o=6,g=.5):
    a=w=0
    for i in range(o): a=a+sm(p*2.03**i+i*17.3)*g**i; w+=g**i
    return a/w
C=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],'f4')/255
mix=lambda a,b,k:a+(b-a)*k[...,None]
def paint(n,edge,MAP):
    d,th,u,v=dirs(n,edge); warp=np.stack([fbm(d*2.2+k,4) for k in(11,23,37)],-1)-.5; q=d+warp*.55
    h=fbm(q*1.75+5.2,7)+.03; h-=.32*(1-st(th,np.radians(24),np.radians(40))); sea=.528; land=st(h,sea-.004,sea+.004)
    # ---------- water: turquoise near every shore, deep blue far away, long pale currents
    near=np.maximum(st(h,sea-.075,sea),1-st(th,LAND*.95,LAND*1.42)); cur=fbm(q*7+3,4); w=mix(C('0d3f9e'),C('1669cf'),st(cur,.35,.68)); w=mix(w,C('2f9fdd'),st(near,.12,.7)*.95); w=mix(w,C('5fd6e4'),st(near,.62,1)**1.6)
    # ---------- land: the four lands of world 1, mountains with light from the upper left
    z=fbm(q*1.35+40,3); y=fbm(q*1.5+71,3); m=fbm(q*9+9,6); k=lambda a:st(a,-.012,.012)
    grass=mix(C('2f9a34'),C('6fd23c'),st(m,.36,.64)); sand=mix(C('e0a23a'),C('ffdc7c'),st(m,.36,.64)); neon=mix(C('4a2ba8'),C('8a5cf0'),st(m,.36,.64)); lava=mix(C('57201f'),C('9c3a2c'),st(m,.36,.64))
    ridge=1-np.abs(fbm(q*5.5+90,5)-.5)*2; crack=st(1-np.abs(fbm(q*8+31,4)-.5)*2,.955,.985); lava=mix(lava,C('ffa02c'),crack); dots=st(fbm(q*46+5,2),.70,.76); neon=mix(neon,C('6ff4ff'),dots*st(fbm(q*4+50,2),.42,.55))
    L=mix(mix(grass,sand,k(z-.51)),mix(neon,lava,k(z-.49)),k(y-.535)); L=mix(L,C('ffe9a6'),1-st(h,sea,sea+.014))
    top=st(ridge*st(h,sea+.02,sea+.1),.80,.93); L=mix(L,L*.55+.2,top*.7); L=mix(L,C('ffffff'),st(ridge*st(h,sea+.03,sea+.12),.90,.965))
    pole=st(np.abs(d[...,1])+.10*(m-.5),.86,.90); col=mix(w,L,land); col=mix(col,mix(C('dff3ff'),C('ffffff'),st(m,.4,.6)),pole)
    H=np.maximum(h-sea,0)*3.2+np.where(h>sea,ridge*.16*st(h,sea,sea+.1),0); s=n/1024*(1 if edge>1 else .36); gy,gx=np.gradient(G(H,1)); col=col*(1+np.clip((-gx-gy)*-s*9,-.28,.28)*land)[...,None]
    # ---------- the island: the map itself
    R=th/LAND; a=np.arctan2(v,u); mx,my=np.cos(a)*R*.5+.5,.5-np.sin(a)*R*.5; I=np.stack([MC(MAP[...,c],[my*(MAP.shape[0]-1),mx*(MAP.shape[1]-1)],order=1,mode='nearest') for c in range(3)],-1); bg=np.array([75,179,206])/255
    on=st(np.abs(I-bg).sum(-1),.16,.30); I=np.clip(I*1.12+.03,0,1); g=I.mean(-1,keepdims=True); I=np.clip(g+(I-g)*1.04,0,1); I[...,0]+=.12*np.clip(I[...,1]-I[...,0]-.3,0,1); on*=1-st(R,.97,1.0); col=mix(col,I,on)
    sh=G(on,n/1024*(5 if edge>1 else 9)); col=mix(col,C('d6fbff'),np.clip(sh*(1-on)*1.5,0,.75)*(1-land))                       # white surf around it
    # ---------- clouds: torn bands, two cyclones, their shadow on the ground; few of them over the island
    def cloud(e):
        for c,t,r in(((.62,.52,.59),3.4,.34),((-.66,-.42,.62),-3.8,.30),((-.35,.80,.48),3.0,.24)):
            c=np.array(c,'f4'); c/=np.linalg.norm(c); x=np.clip(e@c,-1,1); f=np.exp(-((1-x)/(r*r*.5))); ang=t*f; k=np.cross(np.broadcast_to(c,e.shape),e); e=e*np.cos(ang)[...,None]+k*np.sin(ang)[...,None]+c*(x*(1-np.cos(ang)))[...,None]
        wv=np.stack([fbm(e*3+k,3) for k in(3,13)],-1)-.5; p=e*np.array((1.5,3.1,1.5),'f4'); p=p+np.stack([wv[...,0],wv[...,1]*.6,wv[...,0]],-1)*1.1; b=fbm(p*1.7+60,7,.56); f=fbm(e*2.1+81,3); return st(b+.22*(f-.5),.525,.70)
    cl=cloud(d); e=d+np.array((.012,-.012,0),'f4'); sd=cloud(e/np.linalg.norm(e,axis=-1,keepdims=True)); keep=.16+.84*st(th,LAND*.7,LAND*1.35); cl=cl*keep; col=col*(1-.42*np.clip(sd*keep-cl*.4,0,1))[...,None]
    t=fbm(d*16+7,4); col=mix(col,mix(C('c4d8f2'),C('ffffff'),st(cl+.5*(t-.5),.15,.75)),cl**.85*.97)
    return np.clip(col,0,1)
def dxt(img):
    """n x n x 3, 0..1 -> DXT1 blocks"""
    n=len(img); B=(img*255).reshape(n//4,4,n//4,4,3).transpose(0,2,1,3,4).reshape(-1,16,3); m=B.mean(1,keepdims=True); X=B-m; cov=np.einsum('bij,bik->bjk',X,X); v=np.ones((len(B),3))
    for _ in range(8): v=np.einsum('bjk,bk->bj',cov,v)+1e-6; v/=np.linalg.norm(v,axis=1,keepdims=True)
    t=np.einsum('bij,bj->bi',X,v); a=m[:,0]+v*(t.max(1)*.94)[:,None]; b=m[:,0]+v*(t.min(1)*.94)[:,None]; q=lambda c:np.round(np.clip(c,0,255)/255*[31,63,31]).astype(int); A,E=q(a),q(b); wa,we=[(c[:,0]<<11|c[:,1]<<5|c[:,2]) for c in(A,E)]
    s=wa<we; A[s],E[s]=E[s].copy(),A[s].copy(); wa,we=np.maximum(wa,we),np.minimum(wa,we); un=lambda c:c*255/np.array([31,63,31]); P=np.stack([un(A),un(E),(2*un(A)+un(E))/3,(un(A)+2*un(E))/3],1); ix=((B[:,:,None]-P[:,None])**2).sum(-1).argmin(-1); ix[wa==we]=0
    out=np.zeros(len(B),dtype=[('a','<u2'),('b','<u2'),('i','<u4')]); out['a'],out['b'],out['i']=wa,we,(ix.astype('u8')<<(2*np.arange(16,dtype='u8'))).sum(1).astype('u4'); return out.tobytes(),P[np.arange(len(B))[:,None],ix].reshape(n//4,n//4,4,4,3).transpose(0,2,1,3,4).reshape(n,n,3)
if __name__=='__main__':
    M=np.asarray(Image.open(sys.argv[1]).convert('RGB').resize((1500,1500),Image.LANCZOS),'f4')/255; w=len(M); half=int(w*.44); M=M[w//2-half:w//2+half,w//2-half:w//2+half]
    import os; what=os.environ.get('ONLY')
    for name,n,edge in(('Earth',1024,EDGE),('Isle',512,ISLE)):
        if what and what!=name: continue
        img=paint(n,edge,G(M,(1.6,1.6,0)) if name=='Isle' else G(M,(5,5,0))); raw,back=dxt(img); s=base64.b64encode(raw).decode()
        for i in range(0,len(s),180000): open(f'../game/assets/Sheet/{name}_{i//180000+1}.txt','w').write(s[i:i+180000])
        print(name,n,len(s)//1000,'KB'); len(sys.argv)>2 and Image.fromarray(np.uint8(np.clip(back,0,255))).save(sys.argv[2].replace('.png','_'+name+'.png'))
