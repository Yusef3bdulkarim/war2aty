import subprocess,json
S='C:/Users/Darwish/AppData/Local/Temp/claude/s/654772531788/scratchpad'
def d(v,k): return float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f'{S}/say/{v}/{k}.m4a']))
K='h1 h2 k1 k2 k3 e1 e2 e3 ec e4 e5 wa w2 d1'.split()
D={k:max(d('female',k),d('male',k)) for k in K}; E={}; A={}
E['open']=1.0; t=1.75; A['h1']=t; t+=D['h1']+.3; A['h2']=t; t+=D['h2']; E['tap_cam']=t+.05; t+=.6
E['cam']=E['tap_cam']+.14; A['k1']=t; t+=D['k1']; E['tap_shut']=t+.15; t+=1.25
A['k2']=t; t+=D['k2']; E['tap_cont']=t+.05; t+=.45
A['k3']=t; t+=D['k3']+.15; E['result']=t; T0=t; t+=.3
seg={}
for k,i in(('e1','explain'),('e2','todo'),('e3','date'),('ec','caution'),('e4','contact'),('e5','place')):
    seg[i]=[t-T0,t-T0+D[k]+.25]; A[k]=t+.1; t+=D[k]+.25
t+=.5; E['notif']=t; A['wa']=t+.35; E['tap_notif']=t+1.75; t+=.35+D['wa']; E['tap_photo']=t-.05
E['tap_dots']=t+.75; t+=1.2; A['w2']=t; E['tap_share']=t+.95; t+=D['w2']; E['tap_app']=t+.05; t+=.55
E['tap_cont2']=t+.45; E['result2']=t+1.55; E['tap_back']=t+2.6; t+=3.1
A['d1']=t; E['pulse']=t+1.5; t+=D['d1']+.1; E['tap_how']=t+.05; t+=.45; E['close']=t; t+=2.1; E['end']=t
json.dump(dict(D=D,A=A,E=E,seg=seg,len1=E['tap_notif']+.6-T0,seg2=[.1,3],len2=E['tap_back']+.5-E['result2'],camLen=E['tap_shut']+.35-E['cam']),open(S+'/f4/sched.json','w'),indent=1)
print({k:round(v,2) for k,v in E.items()}); print({k:round(v,2) for k,v in D.items()})
