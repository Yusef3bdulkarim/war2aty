import sys
S='C:/Users/Darwish/AppData/Local/Temp/claude/s/654772531788/scratchpad'
src=open('build.py',encoding='utf8').read().split("css=open(")[0].replace("Image.open(ROOT+'docs/design/F46-test-paper.jpg')","Image.open(S+'/work/bill_photo.jpg')")
src=src.replace("'منى'","'يوسف عبد الكريم'").replace('متصلة الآن','متصل الآن')
src=src.replace('شوفلي الورقة دي بتقول إيه','الفاتورة دي عليا كام؟')
sys.argv=['x',S]; exec(src)
F='<link rel=stylesheet href="https://fonts.googleapis.com/css2?family=Noto+Sans+Arabic:wght@400;500;600;700&display=block">'
def page(n,b): open(f'work/{n}.html','w',encoding='utf8').write('<!DOCTYPE html><meta charset=utf-8>'+F+'<style>body{margin:0;background:transparent}svg{display:block}</style>'+b)
sz=lambda s:s.replace('<svg viewBox="0 0 360 800"','<svg width="360" height="800" viewBox="0 0 360 800"',1)
page('chat4',sz(chat)); page('menu4',sz(viewer)); page('viewer4',sz(viewer.split('<rect x="8" y="64"')[0]+'</svg>')); page('sheet4',sz(sheet))
n=f'''<svg width="344" height="84" viewBox="0 0 344 84" font-family="'Noto Sans Arabic',Tahoma,sans-serif"><rect width="344" height="84" rx="22" fill="#fff"/><circle cx="306" cy="42" r="21" fill="#25D366"/><path d="M294.500 53.500l1.700-6.200a12.300 12.300 0 1 1 4.700 4.600z" fill="none" stroke="#fff" stroke-width="2.300" stroke-linejoin="round"/><path d="M302.300 36.500c0 5.500 4.300 9.800 9.800 9.800l1.300-2.700-2.900-1.600-1.300 1.100c-1.500-.7-2.700-1.900-3.400-3.400l1.100-1.300-1.600-2.900z" fill="#fff"/>{T(272,34,16,'يوسف عبد الكريم','#111B21',700)}{T(272,60,15,'بعتلك صورة','#3B4A54')}{T(18,34,12,'واتساب · الآن','#667781',400,'end')}</svg>'''
page('notif4',n)
