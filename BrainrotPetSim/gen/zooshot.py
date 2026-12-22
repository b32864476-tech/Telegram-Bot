"""python zooshot.py out.jpg <Pet>... quick picture of generated pets; TURN=1 shows the back"""
import sys,os,bpy,low,zoo,time
t=time.time(); zoo.install(); N=low.brain.NEW; low.brain.PETS[:]=[(k,v[0]) for k,v in N.items()]; low.pets3.PETS+=[]
import inspect
names=sys.argv[2:]; low.scene([(n,N[n][0]) for n in names],sys.argv[1],W:=int(os.environ.get('W',1600)),int(os.environ.get('H',560)))
print(len(names),'pets',round(time.time()-t),'s')
