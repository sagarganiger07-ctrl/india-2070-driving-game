"""Synthesises every sound in the game (100% original)."""
import numpy as np, wave, os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio'); R=32000
rng=np.random.default_rng(7)
def save(n,x,peak=.8):
    x=x/np.abs(x).max()*peak
    with wave.open(f'{OUT}/{n}.wav','wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32767).astype('<i2').tobytes())
def t(s): return np.arange(int(R*s))/R
def noise(s,lo,hi,seed=None):   # band noise, seamless loop because it is built in the frequency domain
    n=int(R*s); r=np.random.default_rng(seed); f=np.fft.rfft(r.normal(size=n)); k=np.fft.rfftfreq(n,1/R)
    f*=1/(1+(lo/np.maximum(k,1))**4)/(1+(k/hi)**4); x=np.fft.irfft(f,n); return x/np.abs(x).max()
T=t(2)
# petrol engine loop: 4-stroke harmonics, integer Hz -> seamless
e=sum(a*np.sin(2*np.pi*f*T+p) for f,a,p in[(27,.5,0),(54,1,.4),(81,.45,1),(108,.7,2),(162,.35,.3),(216,.3,1.2),(270,.16,2),(324,.14,.1),(432,.08,.6)])
save('engine',np.tanh(e*1.1)+noise(2,80,900,1)*.25*(1+.6*np.sin(2*np.pi*54*T)))
save('ev',sum(a*np.sin(2*np.pi*f*T+1.5*np.sin(2*np.pi*2*T)*.15) for f,a in[(110,.5),(220,.8),(331,.35),(442,.4),(660,.2),(1320,.06)]),.6)
save('hover',noise(2,60,520,2)*.8+.35*np.sin(2*np.pi*92*T)+.25*np.sin(2*np.pi*94*T)+.12*np.sin(2*np.pi*740*T)*(1+.5*np.sin(2*np.pi*6*T)))
save('wind',noise(3,200,1500,3),.6)
save('skid',noise(1,900,3200,4)*.5+.5*np.sign(np.sin(2*np.pi*760*t(1)+2*np.sin(2*np.pi*31*t(1))))*.4)
save('rain',noise(3,900,9000,5),.6)
def env(x,a,d): k=np.arange(len(x))/R; return x*np.minimum(k/a,1)*np.exp(-k/d)
sq=lambda f,T:np.tanh(3*np.sin(2*np.pi*f*T))
save('horn',(sq(410,T[:R//2])+sq(515,T[:R//2]))*np.minimum(1,np.minimum(np.arange(R//2)/300,(R//2-np.arange(R//2))/900)))
q=t(.32);save('horn_auto',sq(620+40*np.sin(2*np.pi*22*q),q)*np.minimum(1,(len(q)-np.arange(len(q)))/600))
q=t(.9); m=np.array([523,659,784,659,1046,784])  # truck musical horn
save('horn_truck',np.concatenate([sq(f,t(.13))*np.minimum(1,(int(R*.13)-np.arange(int(R*.13)))/500) for f in m]))
save('crash',env(noise(.9,60,5000,6),.002,.16)+env(sum(np.sin(2*np.pi*f*t(.9)) for f in(183,421,777,1290))*.12,.002,.25))
save('thud',env(np.sin(2*np.pi*(70-60*t(.4))*t(.4)),.002,.09)+env(noise(.4,60,900,8),.001,.05)*.7)
save('splash',env(noise(.7,500,7000,9),.02,.18))
save('click',env(np.sin(2*np.pi*1400*t(.08))+.5*np.sin(2*np.pi*2100*t(.08)),.001,.015),.5)
bell=lambda f,s:env(np.sin(2*np.pi*f*t(s))+.4*np.sin(2*np.pi*2.76*f*t(s))*np.exp(-t(s)*9),.003,s/3.5)
save('checkpoint',np.concatenate([bell(784,.12),bell(1175,.7)]),.7)
save('coin',np.concatenate([bell(1318,.07),bell(1760,.4)]),.55)
save('fail',np.concatenate([bell(392,.25),bell(311,.25),bell(233,.9)]),.7)
# success: Mohanam pentatonic run
out=np.zeros(int(R*2.6))
for i,f in enumerate([392,440,494,587,659,784,988]):
    b=bell(f,1.4); s=int(i*.13*R); out[s:s+len(b)]+=b[:len(out)-s]
save('success',out)
# city ambience, 12 s loop with distant horns
A=noise(12,60,700,10)*.5+noise(12,300,2500,11)*.12
for k in range(9):
    f=rng.uniform(380,640); h=sq(f,t(rng.uniform(.12,.4)))*rng.uniform(.015,.05); s=rng.integers(0,len(A)-len(h)); A[s:s+len(h)]+=np.convolve(h,np.ones(12)/12,'same')
save('city',A,.55)
save('birds',sum(np.pad(env(np.sin(2*np.pi*(rng.uniform(2600,3800)+500*np.sin(2*np.pi*rng.uniform(9,16)*t(.16)))*t(.16)),.02,.06),(o,int(R*8)-o-int(R*.16))) for o in rng.integers(0,int(R*7.7),26)),.35)
L=noise(2,30,240,12); save('jcb',np.tanh(2*sum(np.sin(2*np.pi*f*T) for f in(33,66,99,132)))*.5+L*.5)
print('audio ok')
