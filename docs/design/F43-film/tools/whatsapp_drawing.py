import base64,io,sys
from PIL import Image,ImageOps,ImageFilter
S=sys.argv[1]; ROOT='f:/work/war2aty/'
def b64(im,q=80,fmt='JPEG'):
    b=io.BytesIO(); im.save(b,fmt,quality=q) if fmt=='JPEG' else im.save(b,fmt); return f"data:image/{fmt.lower()};base64,"+base64.b64encode(b.getvalue()).decode()
def shot(n): return b64(Image.open(f'{S}/shots/{n}.png').convert('RGB').resize((540,1200),Image.LANCZOS))
photo=Image.open(ROOT+'docs/design/F46-test-paper.jpg').convert('RGB')
PAPER=b64(photo.resize((600,800),Image.LANCZOS),82)
BIG=b64(Image.open(f'{S}/tall.jpg').resize((720,1600),Image.LANCZOS),80)
ICON=b64(Image.open(ROOT+'assets/app_icon.png').convert('RGBA').resize((144,144),Image.LANCZOS),fmt='PNG')
def tap(x,y,c=''): return f'<i class="t {c}" style="left:{x}%;top:{y}%"></i>'
def phone(inner,on,total,full=False):
    seg=''.join(f'<i class="{"on" if i<on else ""}"></i>' for i in range(total))
    return f'<div class="ph vid{" full" if full else ""}"><div class="sc">{inner}</div><div class="seg">{seg}</div><div class="ctl"><svg viewBox="0 0 24 24"><path d="M7 5h3.6v14H7zM13.4 5H17v14h-3.6z"/></svg><svg viewBox="0 0 24 24"><path d="M19 5l-8 7 8 7zM11 5l-8 7 8 7z"/></svg></div></div>'
def art(n,title,say,note='',warn='',pic='',cls=''):
    return f'<article class="{cls}">{pic}<h3><span>{n}</span>{title}</h3><p class="say">«{say}»</p>'+(f'<p>{note}</p>' if note else '')+(f'<p class="warn">{warn}</p>' if warn else '')+'</article>'
img=lambda n:f'<img src="{shot(n)}" alt="">'

G='fill="none" stroke-linecap="round" stroke-linejoin="round"'
def person(x,y,r): return f'<g transform="translate({x} {y})"><circle r="{r}" fill="#DFE5E7"/><clipPath id="p{x}{y}"><circle r="{r}"/></clipPath><g clip-path="url(#p{x}{y})" fill="#fff"><circle cy="{-r*.2}" r="{r*.36}"/><ellipse cy="{r*.78}" rx="{r*.66}" ry="{r*.5}"/></g></g>'
back=lambda x,y,c:f'<path d="M{x-8} {y}h16M{x+1} {y-7}l7 7-7 7" {G} stroke="{c}" stroke-width="2.2"/>'
dots=lambda x,y,c:f'<g fill="{c}"><circle cx="{x}" cy="{y-6.5}" r="2.1"/><circle cx="{x}" cy="{y}" r="2.1"/><circle cx="{x}" cy="{y+6.5}" r="2.1"/></g>'
fwd=lambda x,y,c:f'<path d="M{x-10} {y}l8-7.5v4.4c7 .4 10.500 4.300 11.500 10.600-2.700-3.800-6-5.200-11.500-5.200v5.200z" fill="{c}"/>'
T=lambda x,y,s,t,c='#111B21',w=400,a='start':f'<text x="{x}" y="{y}" font-size="{s}" font-weight="{w}" fill="{c}" text-anchor="{a}" direction="rtl">{t}</text>'

def doodles():
    shapes=['<path d="M0 8a8 8 0 1 1 5 7l-6 2 2-5z"/>','<rect width="15" height="11" rx="2"/><path d="M0 2l7.500 5 7.500-5"/>','<circle cx="7" cy="7" r="7"/><path d="M7 3v4l3 2"/>','<path d="M7 13C-3 6 3-1 7 4c4-5 10 2 0 9z"/>','<path d="M3 14V3l9-2v10"/><circle cx="1.500" cy="14" r="2"/><circle cx="10.500" cy="11" r="2"/>','<path d="M7 0l2 5 5 .4-4 3.300 1.300 5L7 11l-4.300 2.700 1.300-5-4-3.300 5-.4z"/>']
    o=''
    for r in range(17):
        for c in range(9):
            i=(r*4+c*5)%6; o+=f'<g transform="translate({c*44+(r%2)*22-8} {76+r*44+(c%3)*7}) rotate({(r*37+c*53)%50-25}) scale(.95)">{shapes[i]}</g>'
    return f'<g fill="none" stroke="#E6DDD1" stroke-width="1.500">{o}</g>'

chat=f'''<svg viewBox="0 0 360 800" font-family="'Noto Sans Arabic',Tahoma,sans-serif" role="img" aria-label="شات واتساب فيه صورة الورقة"><rect width="360" height="800" fill="#F5F1EB"/>{doodles()}
<rect width="360" height="84" fill="#fff"/>{back(338,56,'#111B21')}{person(302,56,18)}{T(274,53,17,'منى','#111B21',600)}{T(274,71,12,'متصلة الآن','#667781')}
{dots(18,56,'#111B21')}<path d="M52 49.500c0 7.500 6.500 14 14 14l2.500-4-4.500-2.500-2 1.600c-2-1-3.500-2.500-4.500-4.500l1.600-2L56.500 47.500z" {G} stroke="#111B21" stroke-width="1.900"/><rect x="92" y="49" width="16" height="14" rx="3.500" {G} stroke="#111B21" stroke-width="1.900"/><path d="M112 54l5-3v10l-5-3z" {G} stroke="#111B21" stroke-width="1.900"/>
<rect x="146" y="102" width="68" height="25" rx="8" fill="#fff"/>{T(180,119,12,'اليوم','#54656F',500,'middle')}
<g filter="url(#sh)"><path d="M348 142h-12v-0H126a9 9 0 0 0-9 9v324a9 9 0 0 0 9 9h203a9 9 0 0 0 9-9V155z" fill="#fff"/></g>
<clipPath id="ci"><rect x="121" y="146" width="213" height="284" rx="7"/></clipPath><image href="{PAPER}" x="121" y="146" width="213" height="284" preserveAspectRatio="xMidYMid slice" clip-path="url(#ci)"/>
{T(328,455,15,'شوفلي الورقة دي بتقول إيه')}{T(125,474,11,'10:24 ص','#667781',400,'end')}
<circle cx="88" cy="288" r="17" fill="#0B141A" opacity=".32"/>{fwd(88,288,'#fff')}
<rect x="62" y="734" width="290" height="50" rx="25" fill="#fff"/><g {G} stroke="#54656F" stroke-width="1.900"><circle cx="328" cy="759" r="10"/><path d="M323.500 762c2.500 3.500 6.500 3.500 9 0M324.500 756v.1M331.500 756v.1"/><path d="M122 765l8-9a4 4 0 0 1 6 5.500l-9 10a6.500 6.500 0 0 1-9.700-8.700l8.500-9.300" transform="translate(-4 -3)"/><rect x="78" y="752" width="20" height="15" rx="3.500"/><circle cx="88" cy="759.500" r="4"/></g>{T(306,765,16,'مراسلة','#667781')}
<circle cx="32" cy="759" r="24" fill="#1DAA61"/><g {G} stroke="#fff" stroke-width="2.100"><rect x="28.500" y="747.500" width="7" height="13" rx="3.500" fill="#fff"/><path d="M24.500 758a7.500 7.500 0 0 0 15 0M32 765.500v4"/></g>
<defs><filter id="sh" x="-5%" y="-5%" width="110%" height="110%"><feDropShadow dx="0" dy="1" stdDeviation=".6" flood-opacity=".18"/></filter></defs></svg>'''

items=['كل الوسائط','العرض في الدردشة','مشاركة','تعيين كـ…','العرض في المعرض','تدوير','حذف']
menu=''.join(T(194,104+i*46,16,t) for i,t in enumerate(items))
viewer=f'''<svg viewBox="0 0 360 800" font-family="'Noto Sans Arabic',Tahoma,sans-serif" role="img" aria-label="الصورة مفتوحة في واتساب والقايمة ظاهرة"><rect width="360" height="800" fill="#0B141A"/><image href="{PAPER}" x="0" y="168" width="360" height="480" preserveAspectRatio="xMidYMid slice"/>
{back(338,56,'#fff')}{T(312,53,17,'منى','#fff',600)}{T(312,71,12,'اليوم، 10:24 ص','#D1D7DB')}
{dots(18,56,'#fff')}{fwd(60,55,'#fff')}<path d="M102 46l3 6.300 6.900.9-5 4.800 1.200 6.800-6.100-3.300-6.100 3.300 1.200-6.800-5-4.800 6.900-.9z" {G} stroke="#fff" stroke-width="1.900"/>
<rect x="14" y="734" width="332" height="48" rx="24" fill="#1F2C34"/>{T(326,764,16,'الرد','#D1D7DB')}
<rect x="8" y="64" width="206" height="334" rx="14" fill="#fff"/>{menu}</svg>'''

def app(x,y,c,g,n): return f'<g transform="translate({x} {y})"><circle r="28" fill="{c}"/><g {G} stroke="#fff" stroke-width="2.400">{g}</g></g>{T(x,y+48,12.5,n,"#1F1F1F",500,"middle")}'
sheet=f'''<svg viewBox="0 0 360 800" font-family="'Noto Sans Arabic',Tahoma,sans-serif" role="img" aria-label="قايمة المشاركة وفيها ورقتي"><rect width="360" height="800" fill="#0B141A"/><image href="{PAPER}" x="0" y="168" width="360" height="480" preserveAspectRatio="xMidYMid slice"/><rect width="360" height="800" opacity=".45"/>
<path d="M0 388a28 28 0 0 1 28-28h304a28 28 0 0 1 28 28v412H0z" fill="#F6F7F9"/><rect x="164" y="372" width="32" height="4" rx="2" fill="#B9BDC1"/>{T(180,406,17,'مشاركة صورة','#1F1F1F',600,'middle')}
<clipPath id="th"><rect x="282" y="426" width="54" height="72" rx="8"/></clipPath><image href="{PAPER}" x="282" y="426" width="54" height="72" preserveAspectRatio="xMidYMid slice" clip-path="url(#th)"/>{T(268,468,14,'صورة واحدة','#44474A')}<path d="M24 518h312" stroke="#DDE0E3"/>
<image href="{ICON}" x="277" y="541" width="58" height="58"/>{T(306,618,14,'ورقتي','#1F1F1F',700,'middle')}
{app(222,570,'#1A73E8','<path d="M-11-8h22v15H-2l-6 5V7h-3z"/>','الرسائل')}{app(138,570,'#0B57D0','<path d="M-7-7L7 6 0 12v-24l7 6L-7 7"/>','بلوتوث')}{app(54,570,'#D93025','<rect x="-11" y="-8" width="22" height="16" rx="2"/><path d="M-11-6L0 2l11-8"/>','البريد')}
{app(306,680,'#188038','<path d="M-11-7h7l3 3h12V9h-22z"/>','الملفات')}{app(222,680,'#F29900','<path d="M0-11l3.200 7 7.800.8-5.800 5.200L6.800 10 0 6l-6.800 4 1.600-8L-11-3.200l7.800-.8z"/>','المفضلة')}{app(138,680,'#5F6368','<rect x="-9" y="-9" width="13" height="13" rx="2"/><path d="M-4 8a2 2 0 0 0 2 2H7a2 2 0 0 0 2-2v-9a2 2 0 0 0-2-2"/>','نسخ')}</svg>'''

css=open(f'{S}/style.css',encoding='utf8').read()
zoom=f'<img class="zoom" src="{BIG}" alt="ورقة مطبوعة على ترابيزة">'
first=[
 art(1,'ورقة حقيقية، والكاميرا بتقرّب منها','معاك ورقة ومش عارف فيها إيه؟','الكلام اللي في الورقة واضح طول المشهد.',pic=phone(zoom,1,8,True)),
 art(2,'الرئيسية، والعلامة بتدوس على كارت التصوير','دوس على الكاميرا الكبيرة.',pic=phone(img('home_first')+tap(50,41),2,8)),
 art(3,'الموبايل فوق الورقة، والصورة بتتاخد','حط الورقة قدامك وصوّرها.',pic=phone(img('camera')+tap(50,92),3,8)),
 art(4,'شاشة القص، والعلامة بتدوس على الزرار الكبير','الورقة جاهزة. دوس على الزرار الكبير اللي تحت.','الجملة دي متسجّلة في التطبيق أصلًا.',pic=phone(img('crop')+tap(50,91.8),4,8)),
 art(5,'شاشة الانتظار','استنى شوية، أنا بقرا الورقة.','متسجّلة في التطبيق أصلًا.',pic=phone(img('waiting'),5,8)),
 art(6,'الشرح، والكروت بتنوّر واحد ورا التاني','هتسمعني بشرحلك الورقة. ولو عايز تسمع حتة تاني، دوس عليها.',pic=phone(img('result_explain')+tap(50,59),6,8)),
]
def step(n,inner,cap): return f'<div>{phone(inner,7,8)}<p class="cap"><b>{n}</b> {cap}</p></div>'
share='<article class="wide"><h3><span>7</span>ورقة جاية على واتساب</h3><p class="say">«ولو الورقة جاتلك على الواتساب، افتحها، وابعتهالي كده.»</p><div class="steps">'+step('أ',chat+tap(63.2,36),'الورقة وصلت في شات. بيفتحها.')+step('ب',viewer+tap(5,7,'q')+tap(46,24.2,),'التلات نقط، وبعدها «مشاركة».')+step('ج',sheet+tap(85,71.2),'بيختار «ورقتي».')+step('د',img('crop')+tap(50,91.8),'الورقة بتفتح على شاشة القص على طول.')+'</div><p>الصوت مابيقولش أسامي الزراير، والعلامة هي اللي بتوري المكان.</p><p class="warn">خطوة «ب» محتاجة تأكيدك: راجعها على واتساب عندك.</p></article>'
last=art(8,'الرئيسية، والعلامة على كارت «شوف إزاي»','ولو نسيت حاجة، شغّل الفيديو من هنا.','آخر مشهد، وبعده الرئيسية بتفتح. بعد أول ورقة الكارت ده بيبقى زرار صغير فوق.',pic=phone(img('home_first')+tap(75,76.3),8,8))
rest=[
 art(9,'المشغّل: وقّف، وبعدها السرعة','تقدر توقفني، أو تخليني أتكلم أبطأ.',pic=phone(img('result_todo')+tap(87.8,95)+tap(11.7,95),8,9)),
 art(10,'مستنداتي، وكارت ورقة بيتشغّل','كل ورقة صوّرتها بتتحفظ هنا، وتقدر تسمعها تاني في أي وقت.',pic=phone(img('papers')+tap(87.5,25.6),9,9)),
]
html=f'''<!DOCTYPE html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ستوري بورد فيديو ورقتي</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Cairo:wght@500;700;800&family=Noto+Sans+Arabic:wght@400;500;600;700&display=swap">
<style>{css}</style></head><body><main>
<h1>ستوري بورد فيديو ورقتي</h1><p class="in">كل الورق والأسامي مخترعة. شاشات التطبيق طالعة من الكود الحالي، وشاشات واتساب مرسومة. الدايرة البرتقاني هي علامة اللمس. الشاشة معروضة أصغر جوّه إطار غامق، علشان اللي بيتفرّج مايفتكرش الفيديو هو التطبيق ويدوس عليه. وتحتها زرارين بس: وقّف، وعدّي.</p>
<h2>أول فتح للتطبيق: 8 مشاهد</h2><p class="in">بيشتغل لوحده مرة واحدة بعد السبلاش، وكمان مرة واحدة للي بيحدّث من النسخة القديمة.</p><div class="g">{''.join(first)}{share}{last}</div>
<h2>الفيديو الكامل: زيادة عليه مشهدين</h2><p class="in">بيشتغل من «شوف إزاي»: المشاهد من 1 لـ 7، وبعدها دول. المشهد 8 مش فيه، لأن اللي بيتفرّج داس على الزرار ده أصلًا.</p><div class="g">{''.join(rest)}</div>
<h2>زرار «؟»</h2><p class="in">في شاشة القص بيشغّل المشهد 4، وفي شاشة الشرح بيشغّل المشهدين 6 و9.</p>
</main></body></html>'''
open(ROOT+'docs/design/F43-storyboard.html','w',encoding='utf8',newline='\n').write(html); print(len(html)//1024,'KB')
