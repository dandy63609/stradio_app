import json,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt
T=60/190;N=88;P=.028;SRC=18
steps=[]
def alt(a,b,foot):
    for k in range(a,b): steps.append((k,foot)); foot='R' if foot=='L' else 'L'
for i,k in enumerate(range(4,20,2)): steps.append((k,'LR'[i%2]))
alt(20,23,'L'); steps.append((24,'B')); alt(25,40,'L')
for i,k in enumerate(range(40,48)): steps.append((k,'RRLLRRLL'[i]))
alt(48,55,'R'); steps.append((56,'B')); steps.append((64,'B')); alt(65,83,'L'); steps.append((84,'B'))
json.dump(dict(T=T,N=N,steps=steps),open('chart.json','w'))
bg,sr=sf.read('bg.wav');kick,_=sf.read('kick.wav');n=round(N*T*sr)
s0=round((P+SRC*4*T)*sr);m=bg[s0:s0+n].copy()
muf=sosfilt(butter(4,650,'low',fs=sr,output='sos'),m,axis=0)*1.0
# open amount: 0 muffled, 1 full
t=np.arange(n)/sr/T
op=np.interp(t,[0,16,23,23.98,24,55.9,56.3,62,63.98,64,83.9,85,88],[0,0,.22,.22,1,1,0,0,.2,1,1,0,0])[:,None]
g=np.interp(t,[0,56,56.6,61,63.9,64],[1,1,.45,.45,.7,1])[:,None]
out=(m*op+muf*(1-op)*.95)*g*.95
for k,f in steps:
    i=round(k*T*sr);v=1.05 if f=='B' else .85
    seg=kick[:max(0,min(len(kick),n-i))]; out[i:i+len(seg)]+=seg*v
out=np.tanh(out*1.15)/np.tanh(1.15)
sf.write('mix.wav',out,sr);print(n/sr,abs(out).max(),len(steps))
