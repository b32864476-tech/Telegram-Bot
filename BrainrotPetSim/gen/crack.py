"""python3 crack.py : cubes that break out of the ground, coin, gem and star (assets/Props/Cube*)"""
import math,random,numpy as np,pack
if __name__=='__main__':
    # cubes for everything that breaks out of the ground: square studs on every side (one, or 2 x 2)
    for n,h in (('Cube1',1.),('Cube2',2.)):
        T=[]
        for a in range(3):
            for s in (-1,1):
                u,v=np.eye(3)[(a+1)%3]*h,np.eye(3)[(a+2)%3]*h; c=np.eye(3)[a]*s*h; q=[c-u-v,c+u-v,c+u+v,c-u+v]; q=q if s>0 else q[::-1]; T+=[[q[0],q[1],q[2]],[q[0],q[2],q[3]]]
        T=np.array(T)+h; print(pack.save('Props/'+n,[('Body',T,np.ones((len(T),3)))]))
    # coin and gem that fly out of enemies, chests and bosses: three square studs over the face. Painted by the game; x is the axis of the coin
    P=lambda x,r,n=14:[np.array([x,r*math.sin(2*math.pi*(i+.5)/n),r*math.cos(2*math.pi*(i+.5)/n)]) for i in range(n)]
    def tri(T,K,a,b,c,k):
        a,b,c=map(np.asarray,(a,b,c)); T.append([a,b,c] if np.dot(np.cross(b-a,c-a),(a+b+c)/3)>0 else [a,c,b]); K.append([k]*3)
    def band(T,K,A,B,k):
        for i in range(len(A)): j=(i+1)%len(A); tri(T,K,A[i],A[j],B[j],k); tri(T,K,A[i],B[j],B[i],k)
    T,K=[],[]
    band(T,K,P(-.7,3),P(.7,3),.62)
    for s in (-1,1):
        band(T,K,P(.7*s,3),P(.7*s,2.45),1.); band(T,K,P(.7*s,2.45),P(.45*s,2.3),.5); f=P(.45*s,2.3)
        for i in range(14): tri(T,K,f[i],f[(i+1)%14],(.45*s,0,0),.86)
    print(pack.save('Props/CubeCoin',[('Body',np.array(T)+3,np.array(K))]))
    T,K=[],[]; star=lambda x,z=1.:[np.array([x,(3 if i%2==0 else 1.45)*z*math.cos(math.pi*i/5),(3 if i%2==0 else 1.45)*z*math.sin(math.pi*i/5)]) for i in range(10)]
    band(T,K,star(-.45),star(.45),.7)
    for s in (-1,1):
        for i in range(10): tri(T,K,star(.45*s)[i],star(.45*s)[(i+1)%10],(.95*s,0,0),1. if i%2 else .86)
    print(pack.save('Props/CubeStar',[('Body',np.array(T)+3,np.array(K))]))
    T,K=[],[]; ring=lambda y,r:[np.array([r*math.cos(2*math.pi*(i+.5)/8),y,r*math.sin(2*math.pi*(i+.5)/8)]) for i in range(8)]; a,b,low=ring(1.9,1.9),ring(.8,3),(0,-3.1,0)
    for i in range(8): tri(T,K,a[i],a[(i+1)%8],(0,1.9,0),1.); tri(T,K,b[i],b[(i+1)%8],low,.62 if i%2 else .8)
    for i in range(8): j=(i+1)%8; k=.95 if i%2 else .74; tri(T,K,a[i],a[j],b[j],k); tri(T,K,a[i],b[j],b[i],k)
    print(pack.save('Props/CubeGem',[('Body',np.array(T)+3,np.array(K))]))
