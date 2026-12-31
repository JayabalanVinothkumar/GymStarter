"""Draws fibres.png, the tiling surface of muscle: red and green are the slope, blue the shade of each fibre."""
import os,numpy as np
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/surface/')
N=512;rng=np.random.default_rng(11);fy,fx=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N,indexing='ij')
def noise(across,along): # fibres run up the picture: many changes across, few along
    a=np.fft.fft2(rng.normal(size=(N,N)));r=np.hypot(fx/across,fy/along);a*=np.exp(-r*r)*np.clip(np.hypot(fx/across,fy/along)*2,0,1);n=np.fft.ifft2(a).real;return n/n.std()
warp=noise(3,2)*5+noise(9,3)*1.6
def pull(a): # lets the fibres wander sideways
    y,x=np.mgrid[:N,:N];x=(x+warp)%N;i=np.floor(x).astype(int);t=x-i;return a[y,i%N]*(1-t)+a[y,(i+1)%N]*t
g=pull(noise(15,1.7));bundle=np.sqrt(np.sqrt(np.tanh(g*1.1)**2+.0006)) # rounded bundles with a crease between them
fine=pull(noise(46,2.5));hair=pull(noise(120,5))
h=bundle*1.25+fine*.16+hair*.07
d=lambda a,ax:(np.roll(a,-1,ax)-np.roll(a,1,ax))/2
nx=-d(h,1)*5.5;ny=-d(h,0)*5.5;l=np.sqrt(nx*nx+ny*ny+1)
shade=.52+.20*fine/2+.13*hair/2+.30*(bundle-bundle.mean());white=np.clip(pull(noise(30,2.2))-2.05,0,1)*.6 # a few pale strands of connective tissue
im=np.stack([nx/l*.5+.5,ny/l*.5+.5,np.clip(shade+white,0,1)],-1);Image.fromarray((im*255).round().astype(np.uint8)).save(OUT+'fibres.png',optimize=True);print(os.path.getsize(OUT+'fibres.png'))
