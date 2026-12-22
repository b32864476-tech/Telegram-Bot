"""python3 vfx.py [preview.png] : film quality particle sheets (assets/Vfx). Smoke is real density in a box of noise, lit from above with its own shadow,
4 x 4 frames that melt into each other. File = base64(u8 grid, u8 -, u16 size, alpha bytes, light bytes); the game draws them twice as large and smooth."""
import sys,os,base64,struct,math,numpy as np
from scipy.ndimage import gaussian_filter as G, map_coordinates as MC, zoom
OUT='../game/assets/Vfx'; F=64; rs=np.random.RandomState
def noise(shape,cell,seed,wrap=True):
    """smooth noise 0..1"""
    n=[max(2,int(round(s/cell))) for s in shape]; g=rs(seed).rand(*n); c=np.meshgrid(*[np.arange(s)*k/s for s,k in zip(shape,n)],indexing='ij'); return MC(g,c,order=3,mode='grid-wrap')
def fbm(shape,cell,seed,o=4):
    a=0;w=0
    for i in range(o): a=a+noise(shape,max(cell/2**i,2),seed+i)*.5**i; w+=.5**i
    a=a/w; return (a-a.min())/(a.max()-a.min())
st=lambda x,a,b:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def smoke(seed=3,burst=True):
    n=F; g=np.linspace(-1,1,n); z,y,x=np.meshgrid(g,g,g,indexing='ij'); N=fbm((n,)*3,26,seed,5); W=[fbm((n,)*3,30,seed+20+i,3)-.5 for i in range(3)]; D=fbm((n,)*3,13,seed+50,4); out=[]
    q=rs(seed); balls=[(np.array(v)/np.linalg.norm(v)*r,s) for v,r,s in((q.normal(size=3),q.uniform(.12,.5),q.uniform(.26,.44)) for _ in range(15))]
    for f in range(16):
        t=f/15; e=1-(1-t)**2.4; w=.34+.5*e; X,Y,Z=[c+W[i]*w for i,c in enumerate((x,y+.12*t,z))]
        s=.42+.55*e; d=np.max([r*s-np.sqrt((X-p[0]*s*1.25)**2+(Y-p[1]*s*1.25)**2+(Z-p[2]*s*1.25)**2) for p,r in balls],0)
        dens=st(d+ (N-.5)*.42*(.5+e),-.02,.2); dens*=st(D,t**1.5*.98-.2,t**1.5*.98+.12); dens*=st(1-np.sqrt(x*x+y*y+z*z),0,.16)
        k=dens*(9*(1-t)**1.1+1.1)*2/n
        up=np.cumsum(k,axis=1); L=np.exp(-2.1*(up-k)); L=.5*L+.5*np.exp(-1.6*np.cumsum(np.roll(k,2,2),axis=2))       # light from above and from the left
        T=np.exp(-np.cumsum(k*3.2,axis=0)); T0=np.concatenate([np.ones((1,n,n)),T[:-1]]); a=1-T[-1]; l=((T0-T)*(.34+.72*L)).sum(0)/np.maximum(a,1e-3); out.append((a,l))
    return out
def flame(seed=7):
    """tongues of energy that lick upwards, bright heart, torn tips"""
    n=F*2; y,x=np.meshgrid(np.linspace(1,-1,n),np.linspace(-1,1,n),indexing='ij'); A=fbm((n*2,n),30,seed,4); B=fbm((n*2,n),60,seed+9,3); out=[]          # y up
    for f in range(16):
        t=f/15; r=np.roll(A,-int(t*n*1.6),0)[:n]; b=np.roll(B,-int(t*n*.9),0)[:n]; h=(y+1)/2
        w=(.62*(1-h)**.75*st(h,-.02,.2)+.03)*(.6+.4*math.sin(math.pi*min(t*1.3+.15,1))); X=x+(b-.5)*1.1*h+.12*np.sin(h*7-t*9)*h
        d=1-np.abs(X)/w; v=d-1.25*h*(1-r)-.5*r*(t**1.4)-.55*t**2; a=st(v,-.05,.42); l=.35+.65*st(v,.1,.8); a*=st(1-np.abs(x),0,.15)*st(1-np.abs(y),0,.1); a=G(a,.8); out.append((zoom(a,.5,order=1),zoom(l,.5,order=1)))
    return out
def shock(seed=5):
    """ring of pressed air: a sharp front, streaks behind it, thins out and tears"""
    n=F*2; g=np.linspace(-1,1,n); y,x=np.meshgrid(g,g,indexing='ij'); r=np.hypot(x,y); a=np.arctan2(y,x); m=fbm((64,1024),26,seed,4); out=[]
    ring=lambda rr,aa:MC(m,[np.clip(rr*60,0,63),(aa+math.pi)/(2*math.pi)*1023],order=1,mode='grid-wrap')
    for f in range(16):
        t=f/15; R=.3+.62*(1-(1-t)**2.2); th=.2*(1-t)+.05; s=ring(np.clip((R-r)/.5,0,1)*.6,a+.5*(R-r)); front=np.exp(-((r-R)/(.018+.02*(1-t)))**2); tail=np.where(r<R,np.exp(-(R-r)/th),0)*st(s,.28+.3*t,.75)
        o=np.clip(front*(1-t)**.8*(.5+.8*st(s,.25*t+.1,.6))+tail*.85*(1-t)**1.2,0,1)*st(1-r,0,.05); out.append((zoom(G(o,.6),.5,order=1),zoom(np.clip(.55+.6*front,0,1),.5,order=1)))
    return out
def bolt(seed=11):
    out=[]; n=F*4; y,x=np.meshgrid(np.arange(n),np.arange(n),indexing='ij')
    from PIL import Image,ImageDraw
    for f in range(16):
        q=rs(seed+f); im=Image.new('L',(n,n)); d=ImageDraw.Draw(im)
        def line(p,e,w,dep):
            P=[p,e]
            for i in range(5):
                Q=[P[0]]
                for a,b in zip(P,P[1:]): L=math.dist(a,b); m=((a[0]+b[0])/2+q.normal()*L*.17,(a[1]+b[1])/2+q.normal()*L*.17); Q+=[m,b]
                P=Q
            for i,(a,b) in enumerate(zip(P,P[1:])): d.line([a,b],fill=255,width=max(1,int(w*(1-.55*i/len(P)))))
            if dep:
                for _ in range(q.randint(1,4)): i=q.randint(6,26); a=P[i]; an=math.atan2(e[1]-p[1],e[0]-p[0])+q.uniform(-1,1); l=n*q.uniform(.15,.32); line(a,(a[0]+math.cos(an)*l,a[1]+math.sin(an)*l),w*.55,0)
        line((n*q.uniform(.35,.65),n*.07),(n*q.uniform(.3,.7),n*.93),6,1); c=np.asarray(im)/255.; o=np.clip(G(c,1.2)*1.3+G(c,7)*1.5+G(c,20)*1.1,0,1); m=st(1-np.maximum(abs(x/n*2-1),abs(y/n*2-1)),0,.12); out.append((zoom(o*m,.25,order=1),zoom(np.clip(.45+G(c,2)*1.4,0,1),.25,order=1)))
    return out
def one(f,n=128): g=np.linspace(-1,1,n); y,x=np.meshgrid(g,g,indexing='ij'); a,l=f(x,y,np.hypot(x,y)); return [(np.clip(a,0,1),np.clip(l,0,1))]
def flare(x,y,r):
    a=np.arctan2(y,x); m=fbm((8,512),40,3,3)[4]; ray=np.interp(a,np.linspace(-math.pi,math.pi,512),np.roll(m,0)); e=st(1-r,0,.6); return e*(1.1*np.exp(-(r/.13)**2)+.55*np.exp(-r/.22)+.5*st(ray,.45,.9)*np.exp(-r/.33)),.6+.6*np.exp(-(r/.25)**2)
def streak(x,y,r): # lies: Roblox turns the left-right axis of a picture into the direction of flight (VelocityParallel)
    x,y=y,x; w=.13*np.clip(1-np.abs(y)**1.6,0,1)**.8+.004; e=st(1-np.abs(y),0,.2); return e*(np.exp(-(x/w)**2)+.3*np.exp(-(x/(w*3.2))**2))*st(1-np.abs(x),0,.3),.55+.6*np.exp(-(x/w)**2)
def dot(x,y,r): return st(1-r,0,1)*.35+np.exp(-(r/.26)**2),.7+.3*np.exp(-(r/.3)**2)
def wind(x,y,r):
    """a thin torn arc of air"""
    n=x.shape[0]; a=np.arctan2(y,x); m=fbm((n,n*2),34,8,4); s=MC(m,[np.clip(r*n*.8,0,n-1),(a+math.pi)/(2*math.pi)*(2*n-1)],order=1,mode='wrap'); arc=st(1.9-np.abs(a),0,1.5); o=arc*np.exp(-np.maximum(r-.84,0)/.02)*np.where(r<.84,np.exp(-(.84-r)/.13),1)*st(s,.2,.75); return o*1.2,.7+.3*arc
SH=dict(smoke=smoke(),smoke2=smoke(17),flame=flame(),shock=shock(),bolt=bolt(),flare=one(flare),streak=one(streak),dot=one(dot,64),wind=one(wind))
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); tot=0
    for k,fr in SH.items():
        g=int(math.sqrt(len(fr))); s=fr[0][0].shape[0]; A=np.zeros((2,g*s,g*s))
        for i,(a,l) in enumerate(fr):
            a=a.copy(); a[0]=a[-1]=0; a[:,0]=a[:,-1]=0; A[:,i//g*s:(i//g+1)*s,i%g*s:(i%g+1)*s]=np.stack([a,l])
        b=np.round(np.clip(A,0,1)*255).astype('u1'); t=base64.b64encode(struct.pack('<BBH',g,0,g*s)+b[0].tobytes()+b[1].tobytes()).decode(); assert len(t)<199000,(k,len(t)); open(f'{OUT}/{k}.txt','w').write(t); tot+=len(t); print(k,g,s,len(t))
    print(tot//1024,'KB')
    if len(sys.argv)>1:
        from PIL import Image
        o=Image.new('RGB',(1300,1040),(46,52,84)); X=Y=0
        for k in SH:
            t=base64.b64decode(open(f'{OUT}/{k}.txt').read()); g,_,n=struct.unpack('<BBH',t[:4]); a=np.frombuffer(t[4:4+n*n],'u1').reshape(n,n); l=np.frombuffer(t[4+n*n:],'u1').reshape(n,n); S=512 if g>1 else 200
            im=Image.merge('RGBA',[Image.fromarray(l)]*3+[Image.fromarray(a)]).resize((S,S),Image.BICUBIC)
            if g>1: im=im.resize((420,420)); 
            if X+im.size[0]>1300: X=0; Y+=425
            o.paste(im,(X,Y),im); X+=im.size[0]+8
        o.save(sys.argv[1])
