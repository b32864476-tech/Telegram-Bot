"""python3 gen/logo.py (from the project root): the word BRAINROT letter by letter with square studs on the faces, in the blue and violet of the loading screen.
Every letter has two pictures: B1..B8 = rim and deep side, F1..F8 = face. out/logo.png, out/icons/Logo*.png (previews), game/assets/Sheet/Logo_<part>.txt (read by client/Art.luau)"""
import sys,json,numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import distance_transform_edt as edt
sys.path.insert(0,'gen'); import atlas
WORD='BRAINROT'; E=168; Q=4; e=E*Q; W=dict(B=.769,R=.74,A=.786,I=.339,N=.806,O=.846,T=.635); GAP=.05; PAD=.15; STUD=.165
font=ImageFont.truetype('gen/fonts/Montserrat-ExtraBold.woff2',e); H=int((1.0+2*PAD)*E); DEEP=.075; RIM=.09
def ramp(y,K): return np.stack([np.interp(y,[k[0] for k in K],[k[1][c] for k in K]) for c in range(3)],-1)
def over(a,rgb,al): # straight alpha
    al=np.broadcast_to(np.asarray(al,float),a.shape[:2]); A=al+a[...,3]*(1-al); a[...,:3]=(np.asarray(rgb,float)*al[...,None]+a[...,:3]*(a[...,3]*(1-al))[...,None])/np.maximum(A,1e-6)[...,None]; a[...,3]=A
def studs(X,Y):
    """dark (-) and light (+) of one square stud per tile, the same drawing as on the plates"""
    u,v=(X/STUD%1)*64,(Y/STUD%1)*64; o=np.zeros_like(u); i=(u>=12)&(u<52)&(v>=12)&(v<52); o[i]=.10; o[i&((u>=48)|(v<16))]=.34; d=i&((u<18)|(v>=46)); o[d]=-.24; o[i&(u<18)&(v>=46)]=-.31
    s=((u>=7)&(u<12)&(v>=18)&(v<57))|((v>=52)&(v<57)&(u>=7)&(u<46)); o[s]=-.11; return o
cells=[];x0=0.
for ch in WORD: cells.append((ch,x0,W[ch]+GAP)); x0+=W[ch]+GAP
out=[];rect={}
for row in 'BF':
    x=0; line=[]
    for i,(ch,ox,w) in enumerate(cells):
        cw=int(round((w+2*PAD)*E)); S=(H*Q,cw*Q); m=Image.new('L',(S[1],S[0])); d=ImageDraw.Draw(m); b=d.textbbox((0,0),ch,font=font,anchor='ls'); d.text((S[1]/2-(b[0]+b[2])/2,(PAD+.5+.352)*e),ch,font=font,fill=255,anchor='ls')
        M=np.asarray(m)>127; Y,X=np.mgrid[:S[0],:S[1]]/e; Y-=PAD; X=X-PAD+ox; a=np.zeros((*S,4)); inside=edt(M)/e; dy=int(DEEP*e); low=np.zeros_like(M); low[dy:]=M[:-dy]
        if row=='B':
            body=M.copy()
            for k in range(1,dy+1,2): body[k:]|=M[:-k]
            over(a,(16,8,46),np.clip((RIM-edt(~body)/e)*e/Q+.5,0,1)); over(a,ramp(Y,[(.7,(78,34,206)),(.95,(46,14,132))]),body)
        else:
            over(a,ramp(Y,[(.14,(196,244,255)),(.36,(92,200,255)),(.56,(70,126,255)),(.84,(158,74,255))]),M)
            g=studs(X,Y-.15); over(a,(255,255,255),np.where(g>0,g,0)*M); over(a,(20,0,70),np.where(g<0,-g,0)*M)
            over(a,(255,255,255),M*np.clip(.62-Y*.62,0,1)*np.clip((.022-inside)*e/Q+.5,0,1)*.95)   # light edge that fades downwards
        p=np.dstack([a[...,:3]*a[...,3:],a[...,3]]).reshape(H,Q,cw,Q,4).mean((1,3)); p[...,:3]/=np.maximum(p[...,3:],1e-6); p[...,3]*=255; p=np.clip(np.round(p),0,255).astype('u1'); line.append(p); rect[f'{row}{i+1}']=[x,(i//4+(row=='F')*2)*H,cw,H]; x=0 if i==3 else x+cw
        Image.fromarray(p).save(f'out/icons/Logo{row}{i+1}.png')
    out+=[np.concatenate(line[:4],1),np.concatenate(line[4:],1)]
w=max(o.shape[1] for o in out); im=np.concatenate([np.pad(o,((0,0),(0,w-o.shape[1]),(0,0))) for o in out],0); Image.fromarray(im).save('out/logo.png'); assert max(im.shape[:2])<=1024,im.shape
atlas.write('Logo',im.astype(int),{'rect':rect,'pad':PAD,'em':E})
