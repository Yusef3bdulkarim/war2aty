import sys,json,subprocess,math,os,wave,random,struct
from functools import lru_cache
from multiprocessing import Pool
from PIL import Image,ImageDraw,ImageFilter,ImageFont
P=json.load(open('f4/sched.json')); E,A=P['E'],P['A']; CUT=1.25; END=E['tap_how']+.55; FPS=30; W,H=720,1600; K=2
TEAL=(14,124,134); BG=(245,244,239)
cl=lambda x:min(1,max(0,x)); out=lambda x:1-(1-cl(x))**3
def io(x): x=cl(x); return 4*x**3 if x<.5 else 1-(-2*x+2)**3/2
def back(x): x=cl(x); c=1.55; return 1+(c+1)*(x-1)**3+c*(x-1)**2
def rd(p,m='RGB'): return Image.open(p).convert(m)
@lru_cache(40)
def scr(p): return rd(p).crop((0,0,W,H))
@lru_cache(4)
def rgba(p): return rd(p,'RGBA')
@lru_cache(64)
def rr(w,h,r):
    m=Image.new('L',(w*2,h*2),0); ImageDraw.Draw(m).rounded_rectangle((0,0,w*2-1,h*2-1),r*2,fill=255); return m.resize((w,h),Image.LANCZOS)
F=lambda n:scr(f'f4/{n}.png')
WA=lambda n:scr(f'work/{n}.png')
NR=len([f for f in os.listdir('f4') if f.startswith('r_')]); NQ=len([f for f in os.listdir('f4') if f.startswith('q_')])
try: RR=json.load(open('f4/r.json')); QR=json.load(open('f4/q.json'))
except FileNotFoundError: RR=QR=[]
def rr_at(L,i): return L[min(len(L)-1,i)]
def lift(base,rects,i,top=132,bottom=720):
    cur=rr_at(rects,i); a=0
    if cur:
        n=0
        while n<9 and i-n-1>=0 and rr_at(rects,i-n-1) and abs(rr_at(rects,i-n-1)[3]-cur[3])<.5 and abs(rr_at(rects,i-n-1)[1]-cur[1])<60: n+=1
        a=out((n+1)/9)
    dimmed=.42 if cur else 0
    if not cur:
        n=0
        while n<9 and i-n-1>=0 and not rr_at(rects,i-n-1): n+=1
        if n<9 and i-n-1>=0: dimmed=.42*(1-out((n+1)/9))
        elif i<9: dimmed=0
    else:
        k=0
        while k<9 and i-k-1>=0 and rr_at(rects,i-k-1): k+=1
        if k<9: dimmed=.42*out((k+1)/9)
    if dimmed<=0: return base.copy()
    o=base.copy(); box=(0,top*K,W,bottom*K); o.paste(Image.blend(base.crop(box),Image.new('RGB',(W,(bottom-top)*K),BG),dimmed),(0,top*K))
    if cur:
        x,y,w,h=cur; y0=max(top,y); y1=min(bottom,y+h)
        if y1-y0>12:
            c=base.crop((int(x*K),int(y0*K),int((x+w)*K),int(y1*K))); m=rr(c.width,c.height,40)
            if y0>y: m=m.copy(); m.paste(255,(0,0,c.width,44))
            if y1<y+h: m=m.copy(); m.paste(255,(0,c.height-44,c.width,c.height))
            s=1+.034*a; cw,ch=int(c.width*s),int(c.height*s); c=c.resize((cw,ch),Image.BICUBIC); m=m.resize((cw,ch),Image.BICUBIC)
            px=int((x+w/2)*K-cw/2); py=int((y0+y1)/2*K-ch/2-6*a); L=Image.new('RGB',o.size); lay=o.copy()
            sh=Image.new('L',(W,H),0); sh.paste(m,(px,py+14)); yy0=max(0,py-40); yy1=min(H,py+ch+70); shc=sh.crop((0,yy0,W,yy1)).filter(ImageFilter.GaussianBlur(16)).point(lambda v:int(v*.3*a)); lay.paste((10,40,46),(0,yy0),shc)
            lay.paste(c,(px,py),m); o.paste(lay.crop(box),(0,top*K))
    return o
def content(n,s,t):
    if n=='wait':
        f=scr(f'fr/w_{min(95,max(0,int((t-s)*30))):03d}.png').copy(); f.paste(f.getpixel((300,20)),(0,0,120,120)); return f
    if n=='camera': return F(f'c_{min(97,int(max(0,t-s)*30)):04d}')
    if n=='r': i=min(NR-1,int(max(0,t-s)*30)); return lift(F(f'r_{i:04d}'),RR,i)
    if n=='q': i=min(NQ-1,int(max(0,t-s)*30)); return lift(F(f'q_{i:04d}'),QR,i)
    if n=='viewer4':
        if t>=E['tap_share']+.1:
            x=out((t-E['tap_share']-.1)/.38); v=Image.blend(WA('viewer4'),Image.new('RGB',(W,H)),.45*x); y0=720; v.paste(WA('sheet4').crop((0,y0,W,H)),(0,int(y0+(H-y0)*(1-x))),rr(W,H-y0+80,56).crop((0,0,W,H-y0))); return v
        x=out((t-E['tap_dots']-.1)/.2); v=WA('viewer4').copy()
        if x>0:
            c=WA('menu4').crop((16,128,428,796)); w,h=int(c.width*(.6+.4*x)),int(c.height*(.6+.4*x)); m=rr(c.width,c.height,28).resize((w,h)).point(lambda p:int(p*x)); v.paste(c.resize((w,h),Image.BICUBIC),(16,128),m)
        return v
    if n=='chat4': return WA(n)
    return F(n)
TL=[(0,'home_first','cut'),(E['tap_cam']+.14,'camera','fwd'),(E['tap_shut']+.26,'crop','photo'),(E['tap_cont']+.14,'wait','fwd'),(E['result'],'r','fwd'),(E['tap_notif']+.14,'chat4','up'),(E['tap_photo']+.12,'viewer4','hero'),(E['tap_app']+.14,'crop2','up'),(E['tap_cont2']+.14,'wait','fwd'),(E['result2'],'q','fwd'),(E['tap_back']+.14,'home_after','bwd')]
WHITE=(255,255,255); INK=(10,40,46)
PR=[('tap_cam',(124,274,112,112),34,WHITE,.32),('tap_shut',(145,701,70,70),35,INK,.24),('tap_cont',(20,700,320,68),16,WHITE,.28),('tap_photo',(121,146,213,284),7,INK,.2),('tap_dots',(0,36,40,40),20,WHITE,.32),('tap_share',(8,166,206,46),4,INK,.13),('tap_app',(271,535,70,92),16,INK,.2),('tap_cont2',(20,700,320,68),16,WHITE,.28),('tap_back',(296,68,48,48),24,INK,.2),('tap_how',(20,34,130,44),16,INK,.2)]
def press(s,rect,rad,color,peak,t,at):
    d=t-at
    if d<-.06 or d>.5: return
    a=cl((d+.06)/.1)*(1-out((d-.2)/.3)); x,y,w,h=[int(v*K) for v in rect]; p=s.crop((x,y,x+w,y+h)); full=Image.new('RGB',p.size,color); q=Image.blend(p,full,peak*.55*a)
    r=(max(w,h)*.72)*out((d+.06)/.3); m=Image.new('L',(w,h),0); ImageDraw.Draw(m).ellipse((w/2-r,h/2-r,w/2+r,h/2+r),fill=int(255*peak*a)); q.paste(full,(0,0),m.filter(ImageFilter.GaussianBlur(3))); s.paste(q,(x,y),rr(w,h,int(rad*K)))
def grow(img,r0,r1,x): return [r0[i]+(r1[i]-r0[i])*x for i in range(4)]
@lru_cache(4)
def pic(p): return rd(p)
def move(prev,f,kind,d):
    if kind in('fwd','bwd'):
        x=io(d/.46)
        if x>=1: return f
        o=Image.new('RGB',(W,H)); s=1 if kind=='fwd' else -1; px=int(s*x*W); o.paste(prev,(px,0)); o.paste(f,(px-s*W,0)); e=px if s>0 else px+W
        sh=Image.new('L',(40,1)); sh.putdata([int(60*(1-i/40)**2) for i in range(40)]); sh=sh.resize((40,H)); o.paste((0,0,0),(e,0),sh) if s>0 else o.paste((0,0,0),(e-40,0),sh.transpose(Image.FLIP_LEFT_RIGHT)); return o
    if kind=='up':
        x=out(d/.42)
        if x>=1: return f
        o=Image.blend(prev,Image.new('RGB',(W,H)),.4*x); y=int(H*(1-x)); o.paste(f,(0,y),rr(W,H,int(56*(1-x))+1)); return o
    if kind=='hero':
        x=io(d/.4)
        if x>=1: return f
        g=f.copy(); g.paste((11,20,26),(0,336,W,1296)); o=Image.blend(prev,g,cl(x*1.6)); r=grow(None,(121,146,213,284),(0,168,360,480),x); w,h=int(r[2]*K),int(r[3]*K); o.paste(pic('work/bill_photo.jpg').resize((w,h),Image.BILINEAR),(int(r[0]*K),int(r[1]*K)),rr(w,h,int(14*(1-x))+1)); return o
    if kind=='photo':
        x=io(d/.55)
        if x>=1: return f
        o=Image.blend(prev,f,out(d/.25)); o.paste((29,33,36),(0,320,W,1180)) if d>.08 else None
        r=grow(None,(-21.6,177.2,403.2,537.6),(24,168,312,416),x); w,h=int(r[2]*K),int(r[3]*K); s=Image.new('L',(W,H),0); s.paste(140,(int(r[0]*K),int(r[1]*K)+10,int(r[0]*K)+w,int(r[1]*K)+h+10)); s=s.resize((180,400)).filter(ImageFilter.GaussianBlur(5)).resize((W,H)); o.paste((0,0,0),(0,0),s); o.paste(pic('work/letter_photo.jpg').resize((w,h),Image.BILINEAR),(int(r[0]*K),int(r[1]*K))); return o
    return f
PIECES=[((0,56,720,120),.1),((40,958,640,132),.24),((40,1114,640,224),.36),((0,1422,720,178),.18)]
@lru_cache(1)
def logo(): return rgba('f:/work/war2aty/assets/images/3.0x/brand_mark.png').resize((400,400),Image.LANCZOS)
def opening(t):
    home=F('home_first'); d=t-E['open']
    if d>=1.05: return home.copy()
    o=home.copy()
    for (x,y,w,h),dl in PIECES:
        c=home.crop((x,y,x+w,y+h)); q=out((d-dl)/.5); o.paste(BG,(x,y,x+w,y+h)); 
        if q>0: z=o.crop((0,y,W,H)); z.paste(c,(x,int(70*(1-q)))); o.paste(Image.blend(o.crop((0,y,W,H)),z,q),(0,y))
    x=io(d/.6)
    if x<1:
        r=grow(None,(0,0,360,800),(124,274,112,112),x); w,h=int(r[2]*K),int(r[3]*K); T=Image.new('RGB',(w,h),TEAL); l=logo(); z=1-.62*x; lw=int(400*z); la=l.resize((lw,lw),Image.BILINEAR); al=la.split()[3].point(lambda v:int(v*(1-cl((x-.55)/.4)))); T.paste(la,((w-lw)//2,(h-lw)//2),al); o.paste(T,(int(r[0]*K),int(r[1]*K)),rr(w,h,int(68*x)+1) if x>0 else None)
    return o
def closing(f,t):
    for n in (0,1):
        d=(t-E['pulse']-n*.75)/.6
        if 0<d<1:
            s=1+.1*math.sin(math.pi*d); x,y,w,h=40,68,260,88; c=f.crop((x,y,x+w,y+h)); m=rr(w,h,32); f.paste(BG,(x-2,y-2,x+w+2,y+h+2)); cw,ch=int(w*s),int(h*s); f.paste(c.resize((cw,ch),Image.BICUBIC),(x+(w-cw)//2,y+(h-ch)//2),m.resize((cw,ch),Image.BICUBIC))
    d=-1
    if d>0:
        r=int(1750*io(d/.7))+1; m=Image.new('L',(W,H),0); ImageDraw.Draw(m).ellipse((170-r,112-r,170+r,112+r),fill=255); f.paste(TEAL,(0,0),m)
        q=cl((d-.45)/.45)
        if q>0: s=int(400*(.82+.18*back(q))); l=logo().resize((s,s),Image.BICUBIC); f.paste(l,((W-s)//2,(H-s)//2),l.split()[3].point(lambda v:int(v*out(q))))
    return f
@lru_cache(1)
def notif(): return rgba('work/notif4.png').crop((0,0,688,168))
@lru_cache(4)
def bar(dark):
    k=3; o=Image.new('RGBA',(W*k,56*k),(0,0,0,0)); d=ImageDraw.Draw(o); c=(255,255,255,235) if dark else (29,43,48,235)
    d.text((40*k,28*k),'10:24',font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',24*k),fill=c,anchor='lm')
    d.rounded_rectangle((646*k,18*k,682*k,38*k),5*k,outline=c,width=2*k); d.rounded_rectangle((650*k,22*k,672*k,34*k),2*k,fill=c); d.rectangle((684*k,24*k,687*k,32*k),fill=c)
    for n in range(4): d.rounded_rectangle(((602+n*9)*k,(33-n*5)*k,(608+n*9)*k,38*k),1*k,fill=c)
    d.pieslice((558*k,16*k,592*k,54*k),225,315,fill=c); return o.resize((W,56),Image.LANCZOS)
def dressed(i,t,tp):
    s0,n,_=TL[i]; f=content(n,s0,t); f=f.copy(); nx=TL[i+1][0] if i+1<len(TL) else 1e9
    for key,rect,rad,c,pk in PR:
        if s0<=E[key]<nx: press(f,rect,rad,c,pk,tp,E[key])
    return f
def frame(t):
    i=max(j for j,x in enumerate(TL) if t>=x[0]); s0,n,kind=TL[i]
    f=dressed(i,t,t)
    if i and t-s0<.6: f=move(dressed(i-1,s0-1e-3,t),f,kind,t-s0).copy()
    d=t-E['tap_shut']-.08
    if 0<=d<.24: f=Image.blend(f,Image.new('RGB',f.size,WHITE),.8*math.sin(math.pi*d/.24))
    if E['notif']<=t<E['tap_notif']+.5:
        y=-190+back((t-E['notif'])/.6)*262; m=notif().copy(); q=t-E['tap_notif']
        if q>-.06: a_=m.split()[3]; m.paste(Image.blend(m.convert('RGB'),Image.new('RGB',m.size,INK),.12*cl((q+.06)/.1)),(0,0)); m.putalpha(a_)
        if q>.14: y-=out((q-.14)/.3)*290
        sh=Image.new('L',(W,340),0); sh.paste(m.split()[3],(16,int(y)+10)); f.paste((0,0,0),(0,0),sh.filter(ImageFilter.GaussianBlur(14)).point(lambda v:int(v*.32))); f.paste(m,(16,int(y)),m)
    if t>E['pulse']: f=closing(f,t)
    b=bar(sum(f.getpixel((330,10)))<380); f.paste(b,(0,0),b)
    if True: k=rgba('work/skip.png').crop((0,0,176,56)); f.paste(k,(272,2),k)
    return f
def sounds():
    R=24000; n=int(E['end']*R)+R; x=[0.0]*n; rnd=random.Random(3)
    def add(t,dur,fn):
        a=int(t*R)
        for i in range(int(dur*R)):
            if a+i<n: x[a+i]+=fn(i/R)
    for k in E:
        if k.startswith('tap_') and k!='tap_shut': add(E[k],.05,lambda s:.16*math.sin(2*math.pi*(900-5000*s)*s)*math.exp(-s*95))
    def click(s): return .34*rnd.uniform(-1,1)*math.exp(-s*110)+.12*math.sin(2*math.pi*1700*s)*math.exp(-s*130)
    add(E['tap_shut']+.06,.06,click); add(E['tap_shut']+.15,.07,lambda s:.8*click(s))
    for dt,fr in((.12,784),(.24,1175)): add(E['notif']+dt,.6,lambda s,fr=fr:.13*(math.sin(2*math.pi*fr*s)+.3*math.sin(4*math.pi*fr*s))*math.exp(-s*8)*min(1,s*200))
    with wave.open('work/fx.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,v))*32767)) for v in x))
N=round((END-CUT)*FPS); PARTS=12
def render(j):
    a,b=N*j//PARTS,N*(j+1)//PARTS
    p=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-threads','2','-preset','veryfast','-crf','20','-pix_fmt','yuv420p',f'work/m{j}.mp4'],stdin=subprocess.PIPE)
    for n in range(a,b): p.stdin.write(frame(CUT+n/FPS).tobytes())
    p.stdin.close(); return p.wait()
if __name__=='__main__':
    if sys.argv[1]=='sheet':
        T=[float(x) if x[0].isdigit() else E[x.split('+')[0]]+float(x.split('+')[1]) for x in sys.argv[2:]]
        s=Image.new('RGB',(9*226,((len(T)+8)//9)*500),'white')
        for n,t in enumerate(T): s.paste(frame(t).resize((220,489)),((n%9)*226,n//9*500))
        s.save('film.png'); sys.exit()
    sounds()
    with Pool(6) as p: print(p.map(render,range(PARTS),chunksize=1))
    open('work/l.txt','w').write(''.join(f"file 'm{i}.mp4'\n" for i in range(PARTS)))
    for v in ('female','male'):
        a=[]; fl=''
        for i,(k,s) in enumerate(A.items()): a+=['-i',f'say/{v}/{k}.m4a']; fl+=f'[{i+1}:a]adelay={int((s-CUT)*1000)}:all=1[a{i}];'
        a+=['-i','work/fx.wav']; q=len(A)+1
        fl+=f'[{q}:a]atrim=start={CUT},asetpts=PTS-STARTPTS[fx];'+''.join(f'[a{i}]' for i in range(len(A)))+f'[fx]amix=inputs={q}:normalize=0,alimiter=limit=0.97,apad=whole_dur={END-CUT}[o]'
        subprocess.run(['ffmpeg','-loglevel','error','-y','-f','concat','-i','work/l.txt',*a,'-filter_complex',fl,'-map','0:v','-map','[o]','-c:v','copy','-c:a','aac','-b:a','96k','-shortest','-movflags','+faststart',f'approved-{v}.mp4'],check=True)
    print('done')
