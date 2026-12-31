W=$(cd "$(dirname "$0")" && pwd); bash $W/shoot.sh full.html full.png 7560 1920; python - $(cygpath -m $W) <<'P'
import sys
from PIL import Image
W=sys.argv[1]; s=Image.open(W+"/full.png").convert("RGB"); print(s.size)
s.resize((2100,533),Image.LANCZOS).save(W+"/full_s.png")
for i in range(7): s.crop(((6-i)*1080,0,(7-i)*1080,1920)).save(f"{W}/p{i+1}.png")
c=Image.new("RGB",(2000,1210),"white"); k=(648,1152)
for j,i in enumerate((5,4,3)): c.paste(Image.open(f"{W}/p{i}.png").resize(k,Image.LANCZOS),(14+j*662,28))
c.save(W+"/m1.png"); c=Image.new("RGB",(1340,1210),"white")
for j,i in enumerate((7,6)): c.paste(Image.open(f"{W}/p{i}.png").resize(k,Image.LANCZOS),(14+j*662,28))
c.save(W+"/m2.png")
P
