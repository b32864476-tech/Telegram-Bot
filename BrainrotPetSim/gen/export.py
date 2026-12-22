"""python export.py <NamePart>... -> ../models/pets/<Pet>.glb (game scale). BLEND=dir also keeps .blend copies"""
import sys,os,bpy,low,pets3
for n,fn in pets3.PETS[:3]+low.brain.PETS:
    if not any(k in n for k in sys.argv[1:]): continue
    bpy.ops.wm.read_factory_settings(use_empty=True); r=low.build(n,low.pet(n,fn))
    if os.environ.get('BLEND'): bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.environ['BLEND'],n+'.blend'))
    r.scale=(low.GAME_SCALE,)*3
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(f'../models/pets/{n}.glb'),export_format='GLB',export_vertex_color='ACTIVE',export_normals=True,export_yup=True)
    print(n,r['tris'],os.path.getsize(f'../models/pets/{n}.glb')//1024,'KB',flush=True)
