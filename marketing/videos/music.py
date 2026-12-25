"""Original backing tracks and sound effects, plus the two DDHANNi packs. Usage: music.py spec.json out.wav"""
import sys,json,os,subprocess,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
SR=44100;ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..')
R=np.random.default_rng(7);PACK=False
def filt(x,f,kind,o=2):return sosfilt(butter(o,f,kind,fs=SR,output='sos'),x,axis=0)
def env(n,a,d):t=np.arange(n)/SR;return np.minimum(1,t/max(a,1e-4))*np.exp(-t/d)
def tt(d):return np.arange(int(d*SR))/SR
def sweep(f0,f1,tau,d):t=tt(d);return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t/tau))/SR)
def noise(d):return R.standard_normal(int(d*SR))
def hz(m):return 440*2**((m-69)/12)
def kick(f=48,d=.3):return sweep(170,f,.028,d)*env(int(d*SR),.001,d*.38)*1.0+filt(noise(d),3000,'high')*env(int(d*SR),.0005,.004)*.12
def clap(d=.22):
    n=filt(noise(d),[900,5200],'band');e=np.zeros(len(n));t=np.arange(len(n))/SR
    for o in(0,.011,.023):e+=(t>=o)*np.exp(-np.maximum(0,t-o)/.007)*.6
    return n*(e+(t>=.03)*np.exp(-np.maximum(0,t-.03)/.055))*.9
def snare(d=.22):return filt(noise(d),[1200,8000],'band')*env(int(d*SR),.001,.06)*.8+sweep(260,185,.02,d)*env(int(d*SR),.001,.05)*.6
def hat(d=.05):return filt(noise(d+.02),8000,'high')*env(int((d+.02)*SR),.0008,d*.5)*.5
def tone(m,d,h=(1,.5,.25,.12),a=.004,dec=.25,det=0):
    t=tt(d);x=sum(v*np.sin(2*np.pi*hz(m)*(i+1)*(1+det*(i%2))*t)*np.exp(-t*i/dec*.7)for i,v in enumerate(h));return x*env(len(t),a,dec)*np.minimum(1,(d-t)/.01)
def epiano(m,d,dec=.9):t=tt(d);f=hz(m);x=np.sin(2*np.pi*f*t+1.6*np.exp(-t/.25)*np.sin(2*np.pi*f*t))+.25*np.sin(2*np.pi*f*2*t+.9*np.exp(-t/.08)*np.sin(2*np.pi*f*14*t));return x*env(len(t),.004,dec)*np.minimum(1,(d-t)/.02)
def saw(m,d,cut,dec=9,a=.005):
    t=tt(d);x=0
    for c in(-.07,0,.07):
        f=hz(m+c);N=min(24,int(9000/f));x=x+sum(np.sin(2*np.pi*f*i*t+c*9*i)/i for i in range(1,N+1))
    return filt(x,cut,'low')*env(len(t),a,dec)*np.minimum(1,(d-t)/.015)*.35
def put(b,i,x,v=1,pan=0):
    i=int(round(i));
    if i<0 or i>=len(b):return
    x=x[:len(b)-i];b[i:i+len(x),0]+=x*v*(1-max(0,pan)*.6);b[i:i+len(x),1]+=x*v*(1+min(0,pan)*.6)
# step patterns on a 16-step bar; prog = chord roots (semitones from key) with quality
Mi,Ma,M7,m7=(0,3,7),(0,4,7),(0,4,7,11),(0,3,7,10)
ST=dict(
 house=dict(K=[0,4,8,12],S=[4,12],H=[2,6,10,14],B=[2,3,6,10,11,14],C=[0,3,6,10,13],prog=[(0,m7),(-4,M7),(3,M7),(-2,Ma)],bass='saw',ch='saw',lead='pluck'),
 garage=dict(K=[0,10],S=[4,12],H=[0,2,3,6,8,10,11,14],B=[0,3,7,10,13],C=[3,6,11],prog=[(0,m7),(5,m7),(-4,M7),(-2,Ma)],bass='sub',ch='ep',lead='bell',sw=.22),
 funk=dict(K=[0,3,8,10],S=[4,12],H=list(range(0,16,2)),B=[0,3,6,7,10,14],C=[2,5,10],prog=[(0,m7),(0,m7),(5,m7),(3,M7)],bass='saw',ch='ep',lead='pluck',sw=.12),
 lofi=dict(K=[0,7,10],S=[4,12],H=[0,2,4,6,8,10,12,14],B=[0,7,10],C=[0,9],prog=[(5,m7),(-2,(0,4,7,10)),(3,M7),(0,m7)],bass='sub',ch='ep',lead='bell',sw=.25),
 synth=dict(K=[0,4,8,12],S=[4,12],H=list(range(2,16,4)),B=list(range(0,16,2)),C=[0],prog=[(0,Mi),(-4,Ma),(3,Ma),(-2,Ma)],bass='saw',ch='pad',lead='pluck'),
 dnb=dict(K=[0,10],S=[4,12],H=list(range(0,16,2)),B=[0,6,10],C=[0,7],prog=[(0,m7),(-4,M7),(5,m7),(-2,Ma)],bass='saw',ch='pad',lead='bell'),
 log=dict(K=[0,4,8,12],S=[],H=list(range(0,16)),B=[3,6,8,11,14],C=[0,6],prog=[(0,m7),(-4,M7),(5,m7),(3,M7)],bass='log',ch='ep',lead='bell',sw=.1),
 jersey=dict(K=[0,4,8,11,14],S=[4,12],H=[2,6,10,14],B=[0,6,8,11,14],C=[0,3,6,11],prog=[(0,m7),(3,M7),(-4,M7),(-2,Ma)],bass='sub',ch='saw',lead='pluck'),
 calm=dict(K=[],S=[],H=[],B=[0],C=[0],prog=[(0,M7),(5,M7),(-3,m7),(5,M7)],bass='sub',ch='pad',lead='bell'))
MOT=[[(0,0),(3,2),(6,3),(10,2),(12,4)],[(0,4),(3,3),(6,2),(8,0),(14,2)],[(0,0),(2,2),(4,3),(8,4),(11,3)],[(2,3),(6,4),(8,2),(12,0)]]
PEN=[0,3,5,7,10,12]
def style_track(sp,n):
    s=ST[sp['style']];T=60/sp['bpm'];st=T/4*SR;key=sp.get('key',57);bars=int(np.ceil(sp['beats']/4))+1
    dr,ba,ch,le=(np.zeros((n+SR,2))for _ in range(4));hits=[]
    pos=lambda b,i:(b*16+i+(s.get('sw',0)if i%2 else 0))*st
    K,S2,HT,C2=kick(),snare(),hat(),clap();lead={}
    for b in range(bars):
        root,q=s['prog'][b%4];
        for i in s['K']:put(dr,pos(b,i),K,.85);hits.append(pos(b,i))
        for i in s['S']:put(dr,pos(b,i),C2 if sp['style']in('house','jersey')else S2,.78)
        for i in s['H']:put(dr,pos(b,i),HT,.62 if i%4==2 else .4,.3)
        r=key+root-24
        while r<31:r+=12
        for j,i in enumerate(s['B']):
            nx=(s['B']+[16])[j+1];d=max(.09,(nx-i)*T/4*.92);m=r+(12 if i%8==6 else 0);mo=s['bass']
            x=saw(m,d,650,.5)*1.5 if mo=='saw'else(sweep(hz(m)*1.9,hz(m),.03,max(d,.25))*env(int(max(d,.25)*SR),.002,.22)*.9 if mo=='log'else tone(m,min(d,1.6),(1,.35,.12),.006,.7)*.8)
            put(ba,pos(b,i),x,.5)
        for j,i in enumerate(s['C']):
            nx=(s['C']+[16])[j+1];pad=s['ch']=='pad'
            for v,a in enumerate(q):
                m=key+root+a;m=m-12 if m>key+9 else m
                x=saw(m,(nx-i)*T/4,1400,9,.12)if pad else(saw(m,.22,2600,.12)*1.2 if s['ch']=='saw'else epiano(m,max(.3,(nx-i)*T/4),.6)*.6)
                put(ch,pos(b,i),x,.25,(-.5,.5,-.2,.3)[v])
        for i,d in MOT[(b+sp.get('mot',0))%4]:
            m=key+12+PEN[d]+(0 if sp['style']!='calm' else -PEN[d]+[0,4,7,9,12][min(d,4)])
            if m not in lead:lead[m]=tone(m,.5,(1,.6,.35,.2,.1),.003,.16)if s['lead']=='pluck'else tone(m,.9,(1,.05,.4,.02,.15),.002,.35)
            put(le,pos(b,i),lead[m],.27,.25 if i%4 else -.25)
    ir=R.standard_normal((int(1.1*SR),2))*np.exp(-np.arange(int(1.1*SR))/SR/.28)[:,None];ir=filt(ir,[300,6000],'band');ir/=np.sqrt((ir**2).sum(0))
    wet=lambda x,a:x+np.stack([fftconvolve(x[:,c],ir[:,c])[:len(x)]for c in(0,1)],1)*a
    duck=np.ones(n+SR);rel=int(.2*SR);curve=1-.55*np.exp(-np.arange(rel)/SR/.07)
    for h in hits:
        h=int(h);
        if h<len(duck):duck[h:h+rel]=np.minimum(duck[h:h+rel],curve[:len(duck[h:h+rel])])
    d=duck[:,None];return dict(dr=dr[:n],ba=(ba*d)[:n],ch=(wet(ch,.35)*d)[:n],le=wet(le,.45)[:n])
def load(p,ss=0,d=None):
    c=['ffmpeg','-v','error','-ss',str(ss),'-i',os.path.join(ROOT,p)]+(['-t',str(d)]if d else[])+['-ac','2','-ar',str(SR),'-f','f32le','-']
    return np.frombuffer(subprocess.run(c,capture_output=True,check=True).stdout,np.float32).reshape(-1,2).astype(float)
def fit(x,n):return np.concatenate([x,np.zeros((max(0,n-len(x)),2))])[:n]
def pack_track(sp,n):
    if sp['style']=='breakbeat':# 95 BPM; start bar is in 190-BPM bars
        x=fit(load('assets/audio/breakbeat_fvnky/Full Fade.MP3',.028+sp.get('src',24)*240/190,n/SR+.1),n);return dict(dr=x*0,ba=x*0,ch=x*.9,le=x*0)
    a=fit(load('assets/audio/lari_ngacir/lari_ngacir_layer1_walk.ogg',sp.get('src',8)*240/140,n/SR+.1),n);b=fit(load('assets/audio/lari_ngacir/lari_ngacir_layer2_jog.ogg',sp.get('src',8)*240/140,n/SR+.1),n);return dict(dr=b*.9,ba=a*0,ch=a*.9,le=a*0)
def sfx(name,m,key):
    t=lambda d:tt(d);k=key+12+(m or 0)
    if name=='step':return load('assets/audio/breakbeat_fvnky/drums_1_step.wav')[:,0]*.9
    if name=='kick':return kick(45,.34)*1.0
    if name=='clap':return clap()*1.1
    if name=='snap':return filt(noise(.09),[1800,4200],'band')*env(int(.09*SR),.0005,.014)*2
    if name=='tick':return(sweep(1500,900,.008,.06)*env(int(.06*SR),.0005,.012)+filt(noise(.06),4000,'high')*env(int(.06*SR),.0005,.005)*.5)*.7
    if name=='wood':return sweep(620,410,.012,.12)*env(int(.12*SR),.0006,.028)*.9
    if name=='pop':return sweep(hz(k)*.55,hz(k),.02,.16)*env(int(.16*SR),.002,.05)*.8
    if name=='note':return tone(k,.6,(1,.5,.3,.15,.08),.003,.22)*.55
    if name=='bell':return tone(k+12,1.2,(1,.05,.45,.02,.2),.002,.4)*.45
    if name=='hum':return None
    if name=='boing':d=.32;x=t(d);f=hz(k)*(1+.5*np.exp(-x/.05)+.09*np.sin(2*np.pi*22*x));return np.sin(2*np.pi*np.cumsum(f)/SR)*env(len(x),.002,.1)*.6
    if name in('whoosh','rise'):
        d=.38 if name=='whoosh'else 1.4;x=noise(d);n=len(x);o=np.zeros(n);u=np.arange(n)/n
        for i in range(12):
            w=np.clip(1-abs(u*11-i),0,1);f=(500*6**(i/11)if name=='rise'else 700+2600*np.sin(np.pi*i/11));o+=filt(x,[f*.75,f*1.35],'band')*w
        return o*(u**2 if name=='rise'else np.sin(np.pi*u)**1.5)*(.8 if name=='rise'else .9)
    if name=='thump':return sweep(210,85,.02,.16)*env(int(.16*SR),.001,.045)*1.1+filt(noise(.16),[700,2600],'band')*env(int(.16*SR),.0005,.01)*.5
    if name=='whistle':x=t(.42);return np.sin(2*np.pi*np.cumsum(2300+130*np.sign(np.sin(2*np.pi*34*x)))/SR)*np.minimum(1,x/.02)*np.minimum(1,(.42-x)/.05)*.28
    if name=='net':return filt(noise(.3),[1500,6000],'band')*env(int(.3*SR),.02,.07)*.8
    if name=='wrong':return(tone(k-14,.3,(1,.7,.5,.4,.3),.004,.2)+tone(k-13,.3,(1,.7,.5,.4,.3),.004,.2))*.3
    if name=='win':
        o=np.zeros(int(1.3*SR))
        for i,a in enumerate((0,7,12,19)if PACK else(3,7,10,15)):
            x=tone(k+a,.8,(1,.4,.3,.1),.003,.3)*.45;j=int(i*.075*SR);o[j:j+len(x)]+=x
        return o
    if name=='cheer':x=noise(1.6);u=np.arange(len(x))/len(x);return filt(x,[600,2600],'band')*np.sin(np.pi*u**.5)**2*(1+.3*np.sin(u*90))*.35
    if name=='snow':
        o=np.zeros(int(.3*SR))
        for i in range(26):
            j=int((.004+.2*R.random())*SR);x=filt(noise(.012),[1100,3600],'band')*env(int(.012*SR),.001,.004);o[j:j+len(x)]+=x*R.random()*1.6
        return o+filt(noise(.3),[500,1600],'band')*env(len(o),.03,.07)*.5
    if name=='gravel':
        o=np.zeros(int(.28*SR))
        for i in range(40):
            j=int(.2*R.random()**1.6*SR);f=2200+R.random()*3800;x=np.sin(2*np.pi*f*t(.01))*env(int(.01*SR),.0004,.0022);o[j:j+len(x)]+=x*R.random()*.8
        return o+filt(noise(.28),[1800,7000],'band')*env(len(o),.002,.05)*.55
    if name=='puddle':
        o=filt(noise(.45),[900,5000],'band')*env(int(.45*SR),.006,.07)*.8
        for i in range(9):
            j=int((.05+.3*R.random())*SR);f=600+900*R.random();x=t(.05);z=np.sin(2*np.pi*(f*x+f*9*x*x))*env(len(x),.002,.014)*.5
            z=z[:len(o)-j];o[j:j+len(z)]+=z
        return o
    raise KeyError(name)
def master(y):
    """Even loudness, then a look-ahead limiter so peaks never clip."""
    from scipy.ndimage import maximum_filter1d,uniform_filter1d
    k=filt(y,120,'high').mean(1);w=int(.4*SR);p=uniform_filter1d(k**2,w);loud=np.sqrt(p[p>np.percentile(p,40)].mean());y=y*(.145/loud)
    c=.84;pk=maximum_filter1d(abs(y).max(1),int(.006*SR));g=np.minimum(1,c/np.maximum(pk,1e-9));g=-maximum_filter1d(-g,int(.003*SR));g=uniform_filter1d(g,int(.003*SR));return np.clip(y*g[:,None],-c,c)
def main(sp,out):
    half=sp.get('half')# made at double tempo, then stretched, so 2x playback sounds normal
    if half:sp=dict(sp,bpm=sp['bpm']*2)
    global PACK;PACK=sp['style']in('breakbeat','lari')# the packs' chords are unknown, so effects use open fifths
    T=60/sp['bpm'];n=round(sp['beats']*T*SR);tr=(pack_track if sp['style']in('breakbeat','lari')else style_track)(sp,n)
    b=np.arange(n)/SR/T;full=tr['dr']+tr['ba']+tr['ch']+tr['le'];light=tr['ch']+tr['le']+(tr['dr']*.0);muf=filt(full,500,'low',4)
    # levels: 0 silent, 1 muffled, 2 no drums or bass, 3 everything
    g=[np.zeros(n)for _ in range(4)];L=sp['levels']
    for i,(a,l)in enumerate(L):
        e=L[i+1][0]if i+1<len(L)else sp['beats'];g[l][(b>=a)&(b<e)]=1
    w=int(.012*SR);g=[np.convolve(x,np.ones(w)/w,'same')[:,None]for x in g]
    mix=(muf*g[1]*.9+light*g[2]*1.5+full*g[3])*sp.get('mv',1)
    rms=np.sqrt((full**2).mean())+1e-9;mix*=.17/rms
    cache={};fxb=np.zeros((n,2))
    for c in sp['cues']:
        if not c.get('s'):continue
        for nm in c['s'].split('+'):
            q=(nm,c.get('m',0))
            if q not in cache:cache[q]=sfx(nm,c.get('m',0),sp.get('key',57))
            put(fxb,c['b']*T*SR,cache[q],c.get('v',1)*.62,c.get('p',0))
    for(a,e,m)in sp.get('hum',[]):# sung-style glide line
        x=tt((e-a)*T);f=hz(sp.get('key',57)+m);v=np.sin(2*np.pi*np.cumsum(f*(1+.006*np.sin(2*np.pi*5*x)*np.minimum(1,x/.3)))/SR);v=v+.35*np.sin(2*np.pi*f*2*x)+.12*np.sin(2*np.pi*f*3*x);put(fxb,a*T*SR,v*np.minimum(1,x/.04)*np.minimum(1,(x[-1]-x)/.06),.24)
    y=master(mix+fxb);f=int(.004*SR);y[:f]*=np.linspace(0,1,f)[:,None];y[-f:]*=np.linspace(1,0,f)[:,None]
    pk=abs(y).max();import wave
    with wave.open(out,'wb')as w:w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((y/pk*.84*32767).astype('<i2').tobytes())
    if half:
        subprocess.run(['ffmpeg','-v','error','-y','-i',out,'-af','aformat=sample_fmts=flt,volume=-9dB,rubberband=tempo=0.5:transients=smooth,volume=9dB,alimiter=limit=0.7:attack=4:release=60:level=false','-ar',str(SR),out+'.s.wav'],check=True);os.replace(out+'.s.wav',out)
if __name__=='__main__':main(json.load(open(sys.argv[1])),sys.argv[2])
