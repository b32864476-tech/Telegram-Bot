"""python3 rbx.py out.rbxmx dir name... : pet texts -> one model file for Studio (File, Insert from file)"""
import sys
o,d,*n=sys.argv[1:]
open(o,'w').write('<roblox version="4"><Item class="Folder" referent="F"><Properties><string name="Name">NEWPETS</string></Properties>'+''.join(f'<Item class="StringValue" referent="P{i}"><Properties><string name="Name">{x}</string><string name="Value">{open(d+"/"+x+".txt").read().strip()}</string></Properties></Item>' for i,x in enumerate(n))+'</Item></roblox>')
