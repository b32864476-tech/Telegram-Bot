rm -f ../out/s?.png
timeout 280 python3 low.py s1 Capy Gatt Gela & timeout 280 python3 low.py s2 Krab Polp Avoc & wait
timeout 280 python3 low.py s3 Lava Lama Guf & timeout 280 python3 low.py s4 Drag Ufo Form & wait
python3 -c "
from PIL import Image
im=Image.new('RGB',(1500,2880))
for i in range(4):
    try: im.paste(Image.open(f'../out/s{i+1}.png').convert('RGB'),(0,720*i))
    except Exception as e: print(e)
im.save('../out/sheet.jpg',quality=88)"
