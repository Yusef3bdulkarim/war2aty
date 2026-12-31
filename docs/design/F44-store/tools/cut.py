import sys,re
from PIL import Image
W=sys.argv[1]; t=open(W+"/cap.txt",encoding="utf-8",errors="ignore").read()+open(W+"/cap2.txt",encoding="utf-8",errors="ignore").read()
R={m[0]:[float(x)*3 for x in m[1:]] for m in re.findall(r"RECT (\S+) ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)",t)}
def cut(src,rect,out,dy=0):
    x,y,w,h=R[rect]; im=Image.open(f"{W}/{src}.png").convert("RGB"); im.crop((round(x),round(y+dy),round(x+w),round(y+dy+h))).save(f"{W}/{out}.png")
def find(src,rect,out,near):
    # rects are measured before the page scrolls: find the lit card's top edge
    x,y,w,h=R[rect]; im=Image.open(f"{W}/{src}.png").convert("RGB"); teal=(14,124,134)
    ys=[j for j in range(400,2100) if all(abs(a-b)<14 for a,b in zip(im.getpixel((540,j)),teal))]
    top=ys[0]; im.crop((48,top,1032,top+round(h))).save(f"{W}/{out}.png"); print(out,top,round(h))
cut("bill_explain","bill_explain","card")
Image.open(W+"/bill_explain.png").convert("RGB").crop((0,2163,1080,2400)).save(W+"/player.png")
find("bill_todo","bill_todo","todo",0); find("bill_date","bill_date","date",0); find("bill_caution","bill_caution","caution_lit",0)
im=Image.open(W+"/bill_date.png").convert("RGB")
ys=[j for j in range(1100,2100) if im.getpixel((540,j))[2]<235 and im.getpixel((540,j))[0]>235]; im.crop((48,ys[0],1032,ys[0]+357)).save(W+"/caution.png")
for n in("contact","place"): 
    x,y,w,h=R["letter_all_"+n]; other="letter_all_explain"
    Image.open(f"{W}/{other}.png").convert("RGB").crop((48,round(y),1032,round(y+h))).save(f"{W}/{n}.png")
cut("papers","paper_0","listcard")
