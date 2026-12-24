"""Generates every texture in the game (100% original, procedural)."""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','textures')
rng=np.random.default_rng(2070)
def fbm(n,beta,lo=1,seed=0):
    r=np.random.default_rng(seed); f=np.fft.fft2(r.normal(size=(n,n)))
    k=np.hypot(*np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n)); k[0,0]=1
    a=np.where(k>=lo,k**(-beta/2),0); x=np.real(np.fft.ifft2(f*a))
    x=(x-x.mean())/x.std(); return np.clip(x*0.18+0.5,0,1)
N=1024
low=fbm(N,3.0,2,1); mid=fbm(N,2.2,6,2); grain=fbm(N,0.6,40,3)
# tileable voronoi crack lines
m=512; pts=rng.random((90,2))*m
yy,xx=np.mgrid[0:m,0:m].astype(np.float32)
wx=(fbm(m,2.4,3,5)-.5)*60; wy=(fbm(m,2.4,3,6)-.5)*60
f1=np.full((m,m),1e9,np.float32); f2=f1.copy()
for px,py in pts:
    dx=np.abs((xx+wx-px)%m); dx=np.minimum(dx,m-dx); dy=np.abs((yy+wy-py)%m); dy=np.minimum(dy,m-dy)
    d=np.sqrt(dx*dx+dy*dy); f2=np.minimum(f2,np.maximum(d,f1)); f1=np.minimum(f1,d)
cr=1-np.clip((f2-f1)/3.0,0,1)
cr=np.asarray(Image.fromarray((cr*255).astype(np.uint8)).resize((N,N),Image.BICUBIC))/255.
Image.fromarray((np.dstack([low,grain,cr,mid])*255).astype(np.uint8),'RGBA').save(f'{OUT}/noise.png')
# leaf cluster card
S=512; im=Image.new('RGBA',(S,S),(46,78,28,0))
for i in range(420):
    a=rng.random()*6.283; r=(rng.random()**0.6)*200; x=S/2+np.cos(a)*r; y=S/2+np.sin(a)*r
    L=rng.uniform(26,50); W=L*0.42; t=i/420
    col=tuple(int(c*(0.55+0.6*t)*rng.uniform(.85,1.15)) for c in (74,112,40))+(255,)
    l=Image.new('RGBA',(64,64),col[:3]+(0,)); d=ImageDraw.Draw(l)
    d.ellipse([32-L/2,32-W/2,32+L/2,32+W/2],fill=col); d.line([32-L/2,32,32+L/2,32],fill=tuple(int(c*1.25) for c in col[:3])+(255,))
    l=l.rotate(rng.uniform(0,360),Image.BICUBIC); im.alpha_composite(l,(int(np.clip(x-32,0,S-64)),int(np.clip(y-32,0,S-64))))
def bleed(im):
    a=np.asarray(im).copy(); al=a[...,3]>8; col=a[...,:3][al].mean(0); a[...,:3][~al]=col; return Image.fromarray(a)
bleed(im).save(f'{OUT}/leaf.png')
# palm frond card (stem along +y)
im=Image.new('RGBA',(256,512),(60,92,34,0)); d=ImageDraw.Draw(im)
for i in range(70):
    y=500-i*6.9; w=112*np.sin(np.pi*min(1,(i+6)/74))**0.6
    for s in(-1,1):
        c=(int(58+rng.integers(0,30)),int(98+rng.integers(0,36)),int(32+rng.integers(0,14)),255)
        d.polygon([(128,y),(128+s*w,y-34-rng.integers(0,14)),(128,y-7)],fill=c)
d.line([128,511,128,20],fill=(120,118,60,255),width=5); bleed(im).save(f'{OUT}/palm.png')
# soft dust puff
n=256; yy,xx=np.mgrid[0:n,0:n]; r=np.hypot(xx-n/2,yy-n/2)/(n/2)
a=np.clip(1-r,0,1)**1.4*np.clip(fbm(n,2.6,2,9)*1.7-.25,0,1)
Image.fromarray(np.dstack([np.full((n,n,3),255,np.uint8),(a*255).astype(np.uint8)]),'RGBA').save(f'{OUT}/puff.png')
print('textures ok')
