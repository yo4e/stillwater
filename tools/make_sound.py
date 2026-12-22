"""Generate a seamless woodland lake and four soft bootfalls. No sample inputs.
Python 3.10+, Numpy, SciPy, FFmpeg with libvorbis. Run python make_sound.py.
"""
from pathlib import Path
import numpy as np
import subprocess as sub
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io.wavfile import write
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d

OUT=Path(__file__).resolve().parent
R=44100
D=48
N=R*D
P=np.pi*2
random=np.random.default_rng(80078)
u=random.uniform

def norm(x):
    return x / (np.mean(x*x)**.5+1e-16)
def time(n):return np.arange(n)/R
def noise(n, low, high, slope=2):
    coeff=butter(slope,[low,high],'bandpass',fs=R,output='sos')
    return norm(sosfilt(coeff,random.normal(size=n+9000))[9000:])
def breeze(k):
    v=random.normal(size=k)
    return np.tanh(CubicSpline(np.linspace(0,N,k+1),np.r_[v,v[0]],bc_type='periodic')(np.arange(N)))
def pan(p):
    return np.array([np.cos((1+p)*P/8),np.sin((1+p)*P/8)])
def lay(y,x,t,p=0):
    i=round(t*R)%N; e=min(N-i,len(x))
    sig=pan(p)*x[:,None]
    y[i:i+e]+=sig[:e]
    if e<len(x):y[:len(x)-e]+=sig[e:]
def smoothwrap(x):
    # Stagger a splice in each filtered bed by crossfading the initial and
    # extra tail samples with constant energy. All modulations are periodic.
    k=len(x)-N
    f=np.linspace(0,np.pi/2,k)
    x[:k]=x[:k]*np.sin(f)+x[-k:]*np.cos(f)
    return x[:N]
def bed(a,b):return smoothwrap(noise(N+R,a,b))
def band_air():
    wind=(1+.22*breeze(9)+.13*breeze(23)+.035*breeze(79))
    y=np.zeros((N,2))
    swish=(1+.32*breeze(15)+.19*breeze(31)+.06*breeze(83))
    for a,b,mono,v,mod in [(47,193,.83,.45,wind),(116,494,.65,.48,wind),(235,1100,.40,.34,swish),(900,2910,.1,.14,swish),(2100,6300,.1,.057,swish),(5100,10000,.1,.014,wind)]:
        mid=mono*bed(a,b)
        for c in range(2):
            y[:,c]+=v*mod*(1+.13*breeze(28)+.046*breeze(108))*(mid+np.sqrt(1-mono**2)*bed(a,b))
    # Short corrugated whispers of the finest branches rustling in the breeze.
    for j in range(72):
        n=int(R*u(.25,1.2))
        mod=np.hanning(n)**1.4*(.78+.49*np.tanh(1.55*norm(gaussian_filter1d(random.normal(size=(n//64+1)),1.8))).repeat(64)[:n])
        lay(y,u(.015,.055)*noise(n,u(1500,2400),u(4900,8450))*mod,u(0,D),u(-.95,.95))
    return norm(y)
def lap():
    # Shallow waves. A hollow moving body, the crest, then broken chatter
    # of air cavities heard very close to the waterline.
    y=np.zeros((N,2))
    for c in range(2):y[:,c]=(.16*bed(140,600)+.13*bed(390,1610)+.05*bed(1450,4250))*(1+.14*breeze(56))
    for ori in [-.49,.25]:
        t0=u(-2,0)
        while t0<D-1.5:
            t0+=u(1.2,2.85)
            n=int(u(1.02,2.27)*R)
            t=time(n)
            p=ori+u(-.25,.25)
            vol=u(.28,1.2)
            press=t/u(.13,.25)
            env=(press*np.exp(1-press))**1.2
            und=1+.26*np.tanh(norm(gaussian_filter1d(random.normal(size=(n//128+1)),5.2))).repeat(128)[:n]
            arc=np.minimum(1,np.arange(n)[::-1]/(R*.17))
            body=.39*noise(n,105,u(230,385))+.27*noise(n,240,740)
            crest=.21*noise(n,530,1750)+.075*noise(n,1400,3885)+.031*noise(n,3650,7922)
            wave=arc*und*vol*(body*env+crest*env**1.73)
            lay(y,wave,t0,p)
            # Minnaert resonance-like rising chirplets, random trapped air radii.
            for _ in range(int(u(170,410))):
                delay=random.gamma(2.28,.128)
                f=np.clip(random.lognormal(np.log(912),.68),265,4880)
                decay=u(4.1,12.7)/f**.95
                n1=round(R*decay*5.8)
                tt=time(n1)
                ang=P*f*tt*(1+u(.012,.11)*(1-np.exp(-tt/decay)))
                pulse=(np.sin(ang)+u(.07,.28)*np.sin(ang*2.013))*np.exp(-tt/decay)*(1-np.exp(-tt*f*1.6))
                amp=u(.08,1.0)**1.85*(min(1.2,1130/f)**.85)*vol**.72
                lay(y,amp*pulse,t0+delay,np.clip(p+u(-.18,.18),-.95,.95))
    return norm(y)
def birds():
    y=np.zeros((N,2))
    def note(pos,d,h,p,v=1,breath=.09):
        n=int(R*d)
        x=time(n)
        s=x/d
        bend=CubicSpline(np.linspace(0,1,len(h)),h)(s)
        vibr=1+.009*np.sin(P*u(18,37)*x+u(0,P))+.0036*norm(gaussian_filter1d(random.normal(size=n),33))
        phase=P/R*np.cumsum(bend*vibr)
        env=np.sin(np.pi*s)**.72 * (1-.38*s)*(1+.07*np.sin(P*u(21,41)*x))
        a=(np.sin(phase)+.096*np.sin(2*phase+.3)+.018*np.sin(3*phase+1.85))
        a+=breath*noise(n,1000,4850)
        lay(y,v*env*a,pos,p)
    # Distant rippled call, clearing across the lake.
    for pos,p,v in [(3.7,.62,.83),(32.7,.37,.65)]:
        for t,d,h,s in [(0,.148,[2021,2573,2624,2158,1862],1),(.231,.088,[1912,1890,2223,2504],.63),(.32,.13,[2792,2570,2242,1770],.72),(.644,.104,[2422,3136,3530,3233],.57),(.801,.075,[3106,2522,2230],.54),(.893,.068,[2874,2603,2191],.47),(.982,.052,[2824,2450,2338],.28)]:
            note(pos+t,d*u(.96,1.08),np.array(h)*u(.97,1.055),p,s*v)
    # A smaller bird on the opposite shore calls back.
    for pos,p,count,v in [(11.9,-.33,4,.59),(20.3,-.57,3,.37),(41.5,-.48,4,.43)]:
        for j in range(count):
            q=u(.92,1.04)
            note(pos,.074*u(.81,1.1),q*np.array([3050,3670,3320,3080]),p,v*u(.8,1),.14)
            note(pos+.092,u(.085,.111),q*np.array([3650,2940,2760,2150]),p,v*u(.8,1.2),.11)
            pos+=u(.37,.49)
    for pos,p in [(7.55,-.15),(25.3,.57),(26.2,.54),(27.56,.49),(37.93,.06)]:
        note(pos,.107,[2690,2600,2140,1800,1780],p,.3,.15)
    for pos,p,v in [(16.2,.21,.69),(45.2,-.32,.48)]:
        note(pos,.175,[1830,1524,1630,1850,1390],p,v)
        for j in range(6):
            note(pos+.27+j*.073,.058,[1850+74*j,2140+47*j,1645+33*j],p,v*(1-j*.082),.127)
    return y
def air_echo(y,wet=.22):
    out=y.copy()
    for c in range(2):
        ir=np.zeros(int(.85*R))
        x=time(len(ir))
        ir=noise(len(ir),173,4160)*np.exp(-x/.147)*np.minimum(1,x/.05)
        ir[x<.022]=0
        ir/=np.linalg.norm(ir)
        for delay in [.047,.089,.135,.152,.191,.23,.31]:
            ir[int((delay+u(-.005,.005))*R)]+=u(-.25,.28)
        f=fftconvolve(.34*y[:,c]+.66*y[:,1-c],ir)
        out[:,c]+=wet*f[:N]
        out[:len(f)-N,c]+=wet*f[N:]
    return out
def save_wav(path,x):
    write(OUT/path,R,np.round(np.clip(x,-.999,.999)*32766).astype(np.int16))
def boot(i):
    t=time(int(.54*R))
    def hit(d,s,k=1.4):
        a=np.maximum(0,(t-d)/s)
        return (a*np.exp(1-a))**k
    heel=u(.014,.026)
    roll=heel+u(.067,.097)
    toe=roll+u(.045,.069)
    y=np.zeros_like(t)
    for offset,v,dur in [(heel,.91,.028),(roll,.72,.038),(toe,.24,.042)]:
        y+=v*hit(offset,dur*.66,1.46)*noise(len(t),54,146)
        y+=v*.78*hit(offset,dur)*noise(len(t),126,362)
        y+=v*.53*hit(offset,dur*1.14)*noise(len(t),288,830)
        y+=v*.28*hit(offset,dur*1.13,.89)*noise(len(t),824,2400)
        y+=v*.17*hit(offset,dur*1.64,1.19)*noise(len(t),1644,6560)
    for base,count,v in [(heel,51,.95),(roll,74,.75),(toe,33,.56)]:
        for j in range(count):
            pos=base+random.gamma(1.4,.024)
            if pos>.41:continue
            dur=u(.0012,.0083)
            n=round(dur*R*6)
            st=round(pos*R)
            scale=u(.28,1)**2.4*v
            f=u(240,2000)
            z=time(n)/dur
            crack=sosfilt(butter(2,[f,f*u(1.6,4)],btype='bandpass',fs=R,output='sos'),random.normal(size=n))
            grit=norm(crack)*np.exp(-z)*(1-np.exp(-z*9))
            y[st:st+n]+=scale*grit
    y*=np.minimum(1,(t[-1]-t)/.06)
    y=np.tanh(.41*y)
    y/=abs(y).max()
    save_wav('step%d.wav'%i,.37*y)
if __name__=='__main__':
    for i in range(1,5):boot(i)
    wind=band_air()
    shore=lap()
    songs=air_echo(birds(),.42)
    print('RMS and peak',[(np.mean(z*z)**.5,np.max(abs(z))) for z in (wind,shore,songs)])
    y=.76*wind+.69*shore+1.17*songs
    y=np.tanh(.062*norm(y))
    save_wav('_mix.wav',y)
    sub.run(['ffmpeg','-loglevel','error','-y','-i',str(OUT/'_mix.wav'),'-c:a','libvorbis','-q:a','3.3',str(OUT/'lake.ogg')],check=True)
    (OUT/'_mix.wav').unlink()
