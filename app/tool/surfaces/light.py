"""Shrinks a studio panorama to what the reflections need: python3 light.py in.hdr out.hdr [width]"""
import sys,numpy as np
def read(p):
    b=open(p,'rb').read();i=b.index(b'\n\n')+2;j=b.index(b'\n',i);_,h,_,w=b[i:j].split();h,w=int(h),int(w);d=np.frombuffer(b,np.uint8,offset=j+1);out=np.zeros((h,w,4),np.uint8);k=0
    for y in range(h):
        k+=4
        for c in range(4):
            x=0
            while x<w:
                n=int(d[k]);k+=1
                if n>128: out[y,x:x+n-128,c]=d[k];k+=1;x+=n-128
                else: out[y,x:x+n,c]=d[k:k+n];k+=n;x+=n
    e=out[...,3:].astype(int);return np.where(e>0,out[...,:3]*np.exp2(e-136.),0)
def write(p,a):
    h,w,_=a.shape;m=a.max(2);e=np.where(m>1e-9,np.floor(np.log2(np.maximum(m,1e-9)))+1,0).astype(int);q=np.clip(a*np.exp2(8.-e)[...,None],0,255)*(m>1e-9)[...,None];o=np.concatenate([q,(e+128)[...,None]*(m>1e-9)[...,None]],2).astype(np.uint8)
    with open(p,'wb') as f:
        f.write(b'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n'%(h,w))
        for r in o:
            f.write(bytes([2,2,w>>8,w&255]))
            for c in range(4):
                v=r[:,c];x=0;lit=bytearray()
                def flush():
                    while lit: n=min(128,len(lit));f.write(bytes([n])+bytes(lit[:n]));del lit[:n]
                while x<w:
                    n=1
                    while x+n<w and n<127 and v[x+n]==v[x]:n+=1
                    if n>3: flush();f.write(bytes([128+n,v[x]]));x+=n
                    else: lit.append(v[x]);x+=1
                flush()
if __name__=='__main__':
    a=read(sys.argv[1]);W=int(sys.argv[3]) if len(sys.argv)>3 else 512;k=a.shape[1]//W;h,w,_=a.shape;a=a.reshape(h//k,k,w//k,k,3).mean((1,3))
    lum=a@[.2126,.7152,.0722];st=np.sin((np.arange(len(a))+.5)/len(a)*np.pi)[:,None];a/=(lum*st).sum()/(st.sum()*a.shape[1]);a=np.minimum(a,60) # an average brightness of one
    write(sys.argv[2],a);print(a.shape,a.max())
