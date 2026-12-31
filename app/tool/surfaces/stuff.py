"""Draws the tiling surfaces of the equipment. Each picture is 12.5 cm wide in the app.
*_n.png is the slope, *_r.png holds roughness in green and metal in blue."""
import os,numpy as np
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/surface/')
N=256;rng=np.random.default_rng(7);fy,fx=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N,indexing='ij')
def noise(a,b=None):
    b=b or a;n=np.fft.ifft2(np.fft.fft2(rng.normal(size=(N,N)))*np.exp(-(fx/a)**2-(fy/b)**2)*(np.hypot(fx,fy)>0)).real;return n/n.std()
def save(n,h,k,rough):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k;l=np.sqrt(dx*dx+dy*dy+1)
    p=lambda a,s:Image.fromarray((np.clip(a,0,1)*255).round().astype(np.uint8)).save(OUT+n+s,optimize=True)
    p(np.stack([-dx/l*.5+.5,-dy/l*.5+.5,1/l*.5+.5],-1),'_n.png');p(np.stack([np.ones((N,N)),rough,np.ones((N,N))],-1),'_r.png')
# leather: small rounded cells with creases between them
c=rng.random((620,2))*N;y,x=np.mgrid[:N,:N];d1=np.full((N,N),1e9);d2=d1.copy();x=x+noise(14)*1.2;y=y+noise(14)*1.2
for a,b in c:
    d=np.hypot((x-a+N/2)%N-N/2,(y-b+N/2)%N-N/2);d2=np.where(d<d1,d1,np.minimum(d2,d));d1=np.minimum(d1,d)
h=np.clip((d2-d1)/4.5,0,1);h=h*(2-h)+noise(40)*.03;save('leather',h,1.0,.78+.2*(1-h)+noise(5)*.03)
# powder coat: like the skin of an orange
h=noise(26);save('coat',h,.10,.82+.07*noise(20)+.04*noise(4))
# rubber: matt, grainy, with rubbed spots
h=noise(60);save('rubber',h,.13,.86+.06*noise(60)+.05*noise(3))
# steel: turned or drawn, so it has fine lines along one way and a few scuffs
h=noise(90,2);save('steel',h,.05,.72+.14*h/2+.10*noise(3))
# cloth: threads over and under
u,v=[(a*32/N)%1 for a in np.mgrid[:N,:N]];o=((np.floor(np.mgrid[:N,:N][0]*32/N)+np.floor(np.mgrid[:N,:N][1]*32/N))%2)>0
h=np.where(o,np.sin(np.pi*u)*(.6+.4*np.sin(np.pi*v)),np.sin(np.pi*v)*(.6+.4*np.sin(np.pi*u)))+noise(80)*.05;save('cloth',h,.9,.9+.05*noise(9))
# gym floor: rubber with coloured crumbs
im=np.ones((N,N,3))*[.085,.09,.095]+(noise(70)*.012)[...,None];y,x=np.mgrid[:N,:N]
for _ in range(330):
    a,b=rng.random(2)*N;r=rng.uniform(.6,2.1);t=rng.random()*3;e=rng.uniform(.5,1);dx=(x-a+N/2)%N-N/2;dy=(y-b+N/2)%N-N/2;k=np.hypot(dx*np.cos(t)+dy*np.sin(t),(dy*np.cos(t)-dx*np.sin(t))/e)<r
    im[k]=[[.42,.44,.46],[.30,.32,.34],[.62,.62,.60],[.55,.20,.10]][rng.integers(4)]
Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(OUT+'floor.png',optimize=True)
for f in sorted(os.listdir(OUT)): print(f,os.path.getsize(OUT+f))
