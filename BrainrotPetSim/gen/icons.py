"""3D icons for the UI. python icons.py [part of names] -> ../out/icons/<key>.png (transparent) ; the same shapes are exported for ViewportFrames"""
import sys,os,glob,props,clean
from props import *
def ico(f): 
    def g():
        o=props.INK; props.INK=1; clean.on()
        try: m=f()
        finally: props.INK=o; clean.off()
        return clean.outline(m,.34)
    return g
I={}
def icon(f): I[f.__name__]=ico(f); return f
def P2(pts,y,t): return [(x,y+k,z) for x,z in pts for k in(-t,t)]
@icon
def Coin(): m=M(.3); m.cone((0,-.9,0),5,5,1.8,'#ffc21a',14,(-90,0,0),var=.02) if 0 else m.hull([(C(a)*5,y,S(a)*5) for a in range(0,360,24) for y in(-.9,.9)],'#ffb80f',var=.03); m.hull([(C(a)*3.9,y,S(a)*3.9) for a in range(0,360,24) for y in(-1.15,-.9)],'#ffd84a',ink=.12,var=.02); return m.box((0,-1.4,.0),(1.3,.6,4.4),'#c27a08',bev=.1,ink=0).box((0,-1.4,1.7),(3,.6,1.1),'#c27a08',bev=.1,ink=0).box((0,-1.4,-1.7),(3,.6,1.1),'#c27a08',bev=.1,ink=0)
@icon
def Gem(): m=M(.35); return m.hull([(C(a)*5,S(a)*3.4,1.6) for a in range(0,360,45)]+[(C(a+22)*3.3,S(a+22)*2.2,4.2) for a in range(0,360,45)]+[(0,0,-5.4)],'#2fb8ff',top='#bff2ff',var=.22)
@icon
def Backpack(): return M(.35).box((0,0,0),(8,4.6,9),'#c2542a',bev=1).box((0,-2.6,-1.6),(6,1.6,4),'#8a3414',bev=.5).box((0,-3.5,-.4),(1.6,.5,1.4),GO,bev=.15).hull(P2([(-3.6,4),(3.6,4),(2.6,6),(-2.6,6)],0,1.8),'#8a3414').ring((0,0,6.4),1.4,.4,'#5a200a',8,'x').box((-2.6,-2.5,2.4),(1,.7,4),GO,bev=.15).box((2.6,-2.5,2.4),(1,.7,4),GO,bev=.15)
@icon
def Cart(): m=M(.35); m.hull([(x,y,z) for y in(-2.4,2.4) for x,z in((-3.4,-2),(3.6,-2),(4.8,3),(-4.4,3))],'#e23b3b'); [m.box((x,-2.6,.6),(.6,.5,4.2),'#f1e9d8',ink=.1) for x in(-2.4,0,2.4)]; m.rod((-4.2,0,3),(-6.4,0,4.4),.5,ST2); [m.hull([(x+C(a)*1.2,y,-4+S(a)*1.2) for a in range(0,360,40) for y in(-.6+k,.6+k)],IR) for x in(-2.4,2.6) for k in(-1.6,)]; return m.ball((-1,0,4),1.8,'#ffd23a',n=14).ball((2,0,3.8),1.6,'#39ff88',n=14)
@icon
def Book(): m=M(.35); m.box((0,0,0),(8,2.6,9.6),'#5a2bd8',bev=.4).box((.4,-.1,0),(7.6,1.7,8.8),'#f1e9d8',ink=0).box((-3.4,0,0),(1.5,3,9.8),'#3a1a9a',bev=.3); m.ball((.8,-1.5,.6),2,'#ffd23a',(1,.35,1),n=16); return m.box((.8,-1.7,-3),(3.6,.5,.9),'#ffd23a',bev=.1,ink=.15)
@icon
def Ticket(): m=M(.35); m.box((0,0,0),(11,1,6),'#ffb414',(0,-16,0),bev=.5); r=rot(0,-16,0); [m.box(r@np.array((x,-.8,0)),(.5,.4,4.6),'#8a4a08',(0,-16,0),ink=0) for x in(-3.2,)]; [m.box(r@np.array((1.2,-.8,z)),(5.4,.4,.8),'#8a4a08',(0,-16,0),ink=0) for z in(1.4,0,-1.4)]; return m
@icon
def Rebirth(): m=M(.35); [m.hull([(0,-1.4,0),(0,1.4,0),(C(a)*6.2,0,S(a)*6.2),(C(a+36)*2.9,0,S(a+36)*2.9),(C(a-36)*2.9,0,S(a-36)*2.9)],'#c24bff' if 0 else '#b861ff',ink=.35) for a in range(90,450,72)]; return m
@icon
def Gift(): return M(.35).box((0,0,-1.2),(8,8,6.4),'#e23b5a',bev=.3).box((0,0,2.6),(9,9,1.9),'#c21f42',bev=.3).box((0,0,-.4),(1.7,8.6,8),'#ffd23a',bev=.1).box((0,0,-.4),(8.6,1.7,8),'#ffd23a',bev=.1).ball((-1.9,-.4,4.8),1.7,'#ffd23a',(1.2,.6,.8),n=14).ball((1.9,-.4,4.8),1.7,'#ffd23a',(1.2,.6,.8),n=14)
@icon
def Globe(): m=M(.35); m.ball((0,0,.4),4.8,'#1f8ae0',n=40); [m.ball((x,y,z),r,'#2fae4e',(1,.5,.9),k,14,.1,ink=.12) for k,(x,y,z,r) in enumerate(((-1.6,-4,2,2),(2.2,-3.9,-.6,1.8),(-1.4,-4.3,-1.8,1.2)))]; return m.tube([(C(a)*6,0,.4+S(a)*6) for a in range(100,-101,-25)],.45,GO).box((0,0,-6.4),(5,3,1),GO,bev=.2)
@icon
def Gear(): m=M(.35); [m.box((C(a)*4.6,0,S(a)*4.6),(2.4,2.2,2.2),'#8d97a8',(0,-a,0),bev=.2) for a in range(0,360,45)]; m.hull([(C(a)*4.3,y,S(a)*4.3) for a in range(0,360,30) for y in(-1.4,1.4)],'#aab4c2'); return m.hull([(C(a)*1.8,y,S(a)*1.8) for a in range(0,360,40) for y in(-1.7,1)],'#1b2030',ink=.1)
def potion(c): 
    def f(): return M(.35).ball((0,0,-1.6),4.2,c,n=30,var=.12).cone((0,0,1.6),1.5,1.5,3,'#e8f4ff',9).cone((0,0,4.3),1.9,1.9,.9,GO,9).cone((0,0,5.2),1.2,1,1.3,W2,8).ball((-1.4,-3.4,-.4),.8,'#ffffff',(1,.4,1.4),n=12,ink=0)
    return f
I['PotionCoins']=ico(potion('#ffb414')); I['PotionLuck']=ico(potion('#39c85a')); I['PotionDamage']=ico(potion('#e23b3b')); I['PotionSpeed']=ico(potion('#36a2ff'))
@icon
def Clover(): m=M(.35); m.rod((0,0,-1),(1.4,0,-6),.5,'#156b2a'); [m.ball((C(a)*2.7,0,S(a)*2.7+.8),2.5,'#2fae4e',(1,.45,1),n=20) for a in(45,135,225,315)]; return m.ball((0,-.1,.8),1.7,'#2fae4e',(1,.5,1),n=16)
@icon
def Boot(): return M(.35).box((-1,0,2),(4,3.6,6.4),'#1f7fd0',bev=.5).box((.8,0,-2.4),(7.6,3.8,3.2),'#1f7fd0',bev=.8).box((.8,0,-4.2),(8.2,4.2,1),'#f1e9d8',bev=.2).box((-1,0,5),(4.6,4.2,1.2),'#f1e9d8',bev=.3).hull(P2([(-3,1.4),(-7,3.8),(-5.6,1.6),(-6.6,1),(-4.6,-.2),(-3,-.4)],-1.6,.4),'#ffffff')
@icon
def Sword(): m=M(.35); r=rot(0,38,0); q=lambda P:[r@np.array(p) for p in P]; return m.hull(q([(x,y,z) for x,z in((-1.1,-1.6),(1.1,-1.6),(1.1,5.6),(-1.1,5.6)) for y in(-.35,.35)]+[(0,0,7.6)]),'#dfe7f2').hull(q([(x,y,z) for x in(-2.8,2.8) for y in(-.8,.8) for z in(-2.6,-1.5)]),GO).hull(q([(x,y,z) for x in(-.6,.6) for y in(-.6,.6) for z in(-5.6,-2.5)]),W2).ball(r@np.array((0,0,-6)),1,GO,n=14)
@icon
def Magnet(): m=M(.35); [m.hull([(C(a+d)*r_,y,S(a+d)*r_+1) for d in(0,30) for r_ in(2.4,5) for y in(-1.2,1.2)],'#e23b3b',ink=.3) for a in range(180,360,30)]; [m.box((x*3.7,0,3),(2.6,2.4,4),'#e23b3b').box((x*3.7,0,5.2),(2.7,2.6,1.6),'#dfe7f2') for x in(-1,1)]; return m
@icon
def Trophy(): m=M(.35); m.cone((0,0,-.6),1.6,4.2,5.4,'#ffc21a',9).cone((0,0,4.8),4.5,4.5,.8,'#ffd84a',9).cone((0,0,-3.4),1,1,3,'#d9981c',8).box((0,0,-4.6),(5.4,4,2),'#5a200a',bev=.2); [m.tube([(x*4,0,4),(x*6.2,0,3.2),(x*5.6,0,.6),(x*2.8,0,-.2)],.45,'#ffc21a') for x in(-1,1)]; return m
@icon
def Lock(): return M(.35).box((0,0,-1.6),(7.6,4,6.4),'#ffb414',bev=.6).tube([(-2.4,0,1.4),(-2.4,0,3.6),(-1.2,0,5.4),(1.2,0,5.4),(2.4,0,3.6),(2.4,0,1.4)],.7,'#aab4c2').box((0,-2.2,-1.6),(1.4,.5,2.8),'#1b2030',ink=0)
@icon
def Clock(): m=M(.35); m.hull([(C(a)*5,y,S(a)*5) for a in range(0,360,24) for y in(-1,1)],GO).hull([(C(a)*4,y,S(a)*4) for a in range(0,360,24) for y in(-1.3,-1)],'#f4f8ff',ink=.1); return m.box((0,-1.6,1.4),(.7,.4,3.2),'#1b2030',ink=0).box((1.1,-1.6,0),(2.6,.4,.7),'#1b2030',ink=0)
@icon
def Bolt(): return M(.35).hull(P2([(2.0,6.2),(-3.7,-.9),(.9,-.9),(3.0,1.0)] and [(1.9,6.2),(-3.7,-.7),(.6,-.7)],0,1),'#ffd21f',var=0).hull(P2([(-1.9,-6.2),(3.7,.9),(-.6,.9)],0,1),'#ffd21f',var=0)
@icon
def Crown(): m=M(.35); [m.hull([(C(a-24)*4.2,S(a-24)*4.2,-2.4),(C(a+24)*4.2,S(a+24)*4.2,-2.4),(C(a)*5,S(a)*5,4.2),(C(a-24)*4.6,S(a-24)*4.6,0),(C(a+24)*4.6,S(a+24)*4.6,0),(C(a)*3.6,S(a)*3.6,-2.2)],'#ffc21a').ball((C(a)*5,S(a)*5,4.7),.9,'#ff4fc4',n=12) for a in range(30,390,60)]; return m.cone((0,0,-3.4),4.6,4.6,1.5,'#d9981c',12)
@icon
def Heart():   # overlapping slices of equal colour; the outline is one shape
    m=M(.35); top=[(0,2.5),(1.4,4.2),(3.0,4.8),(4.7,3.9),(5.4,2.0),(5.0,.1)]
    for x in(-1,1):
        for q in((0,1,2),(0,2,3),(0,3,4),(0,4,5)): m.hull([(x*top[k][0]*w,y,(top[k][1]+1)*w-1) for k in q for y,w in((-1.1,1),(1.1,1),(-1.9,.78),(1.9,.78))]+[(0,y,z) for y,z in((-1.1,-5.4),(1.1,-5.4),(-1.9,-4.4),(1.9,-4.4))],'#ff3f6a',var=0)
    return m
@icon
def Paw(): m=M(.35); m.ball((0,0,-1.6),3.2,'#ffb87a',(1.15,.5,.9),n=24); [m.ball((x,0,z),1.45,'#ffb87a',(.85,.6,1.15),n=16) for x,z in((-4,1.6),(-1.5,4),(1.5,4),(4,1.6))]; return m
@icon
def GemPile(): m=M(.3); [m.hull([(x+C(a)*2.6,y+S(a)*2,z+.8) for a in range(0,360,60)]+[(x+C(a)*1.7,y+S(a)*1.2,z+2) for a in range(0,360,60)]+[(x,y,z-2.8)],c,var=.2) for x,y,z,c in((-3.2,0,-1.6,'#2fb8ff'),(3.2,0,-1.6,'#2fb8ff'),(0,-1.6,-2,'#5fd0ff'),(0,.4,2.4,'#2fb8ff'))]; return m
@icon
def GemChest(): return props.chest('#5a2bd8',GO,'#4fe3ff').hull([(C(a)*2+2.4,-3.8+S(a),1.6) for a in range(0,360,60)]+[(2.4,-3.8,-.4),(2.4,-3.8,2.4)],'#2fb8ff',var=.2)
I['Shop']=I['Cart']; I['Wheel']=ico(wheel); I['Chest']=ico(chest)
for w,(a,b,c) in enumerate((('#1f8a34','#ffd23a','#c7ff2e'),('#5a2bd8','#ff8a2a','#4fe3ff'),('#bfeaff','#2f7bd6','#39ffb0'),('#5a1418','#1b1620','#ff3a1a'),('#fff4e0','#ffc84a','#ff9be0')),1):
    for z,q in enumerate(((1,1,1),(1.15,.9,.8),(.8,.85,1.25),(1.2,.8,.9)),1):
        h=lambda h_,q=q: '#%02x%02x%02x'%tuple(min(255,int(int(h_[1+2*i:3+2*i],16)*q[i])) for i in range(3)); I[f'egg_W{w}E{z}']=ico(lambda a=h(a),b=b,c=c: egg(a,b,c))
I.update({'egg_W1E1':ico(egg),'egg_W1E2':ico(PROPS['EggBeach']),'egg_W1E3':ico(PROPS['EggArcade']),'egg_W1E4':ico(PROPS['EggLava'])})
if __name__=='__main__':
    import bpy,low; from mathutils import Vector; q=sys.argv[1:]; os.makedirs('../out/icons',exist_ok=True); D=os.environ.get('PETS'); items=[(k,None) for k in I if any(x in k for x in q)]+[('pet_'+os.path.basename(f)[:-6],f) for f in sorted(glob.glob(D+'/*.blend')) if D and any(x in 'pet_'+f for x in q)]
    bpy.ops.wm.read_factory_settings(use_empty=True); import rend
    src=open('mapshot.py').read(); i=src.index('def mesh('); j=src.index('def fmat'); exec(src[i:j].replace("PL=low.linemat",""),globals())
    rend.studio(256,256,(0,-30,8),75,62,24); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type=='LIGHT' or o.name=='g']; sc=bpy.context.scene; sc.render.film_transparent=True; sc.render.image_settings.color_mode='RGBA'; sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'; sc.view_settings.exposure=0
    for e,rx,rz in((3.6,50,-35),(1.2,60,70)): l=bpy.data.lights.new('s','SUN'); l.energy=e; o=bpy.data.objects.new('s',l); o.rotation_euler=(math.radians(rx),0,math.radians(rz)); sc.collection.objects.link(o)
    bg=next(k for k in sc.world.node_tree.nodes if k.type=='BACKGROUND'); [sc.world.node_tree.links.remove(l) for l in list(bg.inputs[0].links)]; bg.inputs[0].default_value=(.8,.85,1,1); bg.inputs[1].default_value=.6; cam=sc.camera; cam.data.type='ORTHO'
    for k,f in items:
        if f:
            with bpy.data.libraries.load(f) as (a,b): b.meshes=[x for x in a.meshes if x.startswith(k[4:])]
            ms=b.meshes; yaw=180+24
        else: ms=mesh(k,I[k]().L); yaw=-24
        obs=[]
        for m_ in ms: o=bpy.data.objects.new(m_.name,m_); o.rotation_euler=(0,0,math.radians(yaw)); sc.collection.objects.link(o); obs.append(o)
        bpy.context.view_layer.update(); V=np.array([o.matrix_world@v.co for o in obs for v in o.data.vertices]); c=(V.min(0)+V.max(0))/2; R3=cam.rotation_euler.to_matrix(); r=np.array(R3.transposed()); U=(V-c)@r.T; mid=(U.min(0)+U.max(0))/2; sp=np.ptp(U,axis=0)[:2].max(); cc=c+r.T@mid; cam.location=Vector(cc)+R3@Vector((0,0,80)); cam.data.ortho_scale=sp*1.06; cam.data.clip_end=400
        sc.render.filepath=os.path.abspath(f'../out/icons/{k}.png'); bpy.ops.render.render(write_still=True); [bpy.data.objects.remove(o) for o in obs]
    print('icons',len(items))
