"""Dresses the athlete, bakes soft shadow into the vertex colours and writes sculpt_m|f.pkl (rest mesh, weights, uv, colours)."""
import sys
from sculpt import *
from trimesh.ray.ray_pyembree import RayMeshIntersector as RI
MZ=np.load('muscle.npz');male=sex=='m'
v2,q2,w2,uv2,t2=take('body',2);n2=normals(v2,q2);rel=MZ['rel']*(1.0 if male else .55)
hy=JN['hip'][1];sh=JN['shoulder']
if not male: rel=rel*(1-sm(.12,.06,np.hypot(v2[:,1]-(sh[1]-.13),0*v2[:,1]))*(v2[:,0]>sh[0]+.02))
L2=lap(len(v2),q2);aw=1-np.clip(w2[:,[bi[b+x] for b in('uarm','farm','twist','hand','fingers','tips') for x in('_l','_r')]].sum(1)*2,0,1);z_=abs(v2[:,2])
fx=v2[:,0]>sh[0]+.03
def calm(k,times): # even the surface out where the weight k says so
    global v2,rel
    k=k[:,None]
    for _ in range(times): v2=v2*(1-k)+(L2@v2)*k
    for _ in range(times): rel=rel*(1-k[:,0])+(L2@rel)*k[:,0]
bust=fx*aw*sm(.11,.06,abs(v2[:,1]-(sh[1]-.112)))
if male: calm(sm(.055,.03,abs(v2[:,1]-(sh[1]-.128)))*fx*aw,30)
else:
    calm(bust,60);from scipy.sparse.linalg import spsolve
    # one soft curve over the front, as under a firm top: the depth, evened out over height and width
    from scipy.interpolate import griddata,RegularGridInterpolator;from scipy.ndimage import gaussian_filter
    for _ in range(3):
        n2=normals(v2,q2)
        I=np.where(fx*aw*(v2[:,1]>1.08)*(v2[:,1]<1.46)*(z_<.2)*(n2[:,0]>.15)>.5)[0];gy,gz=np.arange(1.08,1.46,.004),np.arange(-.2,.2,.004);YY,ZZ=np.meshgrid(gy,gz,indexing='ij')
        H=griddata(v2[I][:,1:],v2[I][:,0],(YY,ZZ),'linear');ok=np.isfinite(H);H=np.where(ok,H,0);so=gaussian_filter(H,5.5)/np.maximum(gaussian_filter(ok*1.,5.5),1e-3)
        sx=RegularGridInterpolator((gy,gz),so,bounds_error=False,fill_value=None)(v2[I][:,1:]);k=sm(.088,.045,np.hypot(v2[I][:,1]-1.272,z_[I]-.105))*sm(.15,.55,n2[I,0])*sm(.168,.135,z_[I]);v2[I,0]+=np.clip(sx-v2[I,0],-.03,.003)*k
    calm(fx*aw*sm(.11,.07,abs(v2[:,1]-1.272)),25)
calm(fx*0+sm(.05,.02,np.hypot(z_,v2[:,1]-jneck[1]+.03))*(v2[:,0]>sh[0]),25)
calm(sm(.018,.004,z_)*(v2[:,0]<JN['hip'][0])*(v2[:,1]>hy+.1)*(v2[:,1]<jneck[1]+.05)*.6,8)
n2=normals(v2,q2);s2=v2+n2*rel[:,None];sn=normals(s2,q2)
N=len(v);skin=s2[:N].copy()
KT=cKDTree(s2)
PARTS=[] # v,f(tri),w,color,uv,normals
def clip(v,f,fd,*at):
    """Keeps fd>0 and cuts triangles exactly on the line."""
    v,at=np.asarray(v),[np.asarray(a) for a in at];s=fd>0;c=s[f].sum(1);out=[f[c==3]];nv=[];cache={};add=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in cache: cache[k]=len(v)+len(add);t=fd[a]/(fd[a]-fd[b]);add.append((a,b,t))
        return cache[k]
    for t in f[(c==1)|(c==2)]:
        k=s[t]
        if k.sum()==1:
            t=np.roll(t,-int(np.argmax(k)));nv.append([t[0],mid(t[0],t[1]),mid(t[0],t[2])])
        else:
            t=np.roll(t,-int(np.argmin(k)));a,b=mid(t[1],t[0]),mid(t[2],t[0]);nv+= [[a,t[1],t[2]],[a,t[2],b]]
    if nv: out.append(np.array(nv))
    f=np.concatenate(out)
    if add:
        a,b,t=map(np.array,zip(*add));mx=lambda x:np.concatenate([x,x[a]*(1-t)[:,None]+x[b]*t[:,None]]);v=mx(v);at=[mx(x) for x in at]
    u,i=np.unique(f,return_inverse=True);return (v[u],i.reshape(f.shape),*[x[u] for x in at])
def fn(v,f):
    n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);o=np.zeros_like(v)
    for i in range(3): np.add.at(o,f[:,i],n)
    return unit(o)
def rim(v,f,w,depth,lip=.0015):
    """Turns the open edges inwards, so cloth has a visible thickness."""
    e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);k=np.sort(e,1);u,i,c=np.unique(k,axis=0,return_inverse=True,return_counts=True);b=e[c[i.ravel()]==1]
    n=fn(v,f);bv=np.unique(b);m={a:len(v)+j for j,a in enumerate(bv)}
    a=np.array([[m[x] for x in r] for r in b]);B=len(bv);out=v[bv]-n[bv]*depth*.35;nv=np.concatenate([v,v[bv],v[bv]-n[bv]*depth]);nf=np.concatenate([f,np.stack([a[:,1],a[:,0],a[:,0]+B],1),np.stack([a[:,1],a[:,0]+B,a[:,1]+B],1)])
    return nv,nf,np.concatenate([w,w[bv],w[bv]]),bv
def cloth(field,gap,smooth,color,rimd=.006,fold=None,loose=None,own=False):
    c,qc,wc,_,_=take('body' if own else 'helper-tights',1);
    if own: c=v2[:len(c)].copy();x_=(qc[:,:,None]>=0).all((1,2))&(wc[qc][:,:,bi['head']].max(1)<.3)&(c[qc][:,:,1].min(1)>.3);u_,i_=np.unique(qc[x_],return_inverse=True);qc=i_.reshape(-1,4);c=c[u_];wc=wc[u_]
    smooth=max(3,smooth//4);LC=lap(len(c),qc);keep=field(c)>-.05
    for _ in range(smooth): c=np.where(keep[:,None],LC@c,c)
    wc=w2[KT.query(c,k=8)[1]].mean(1) # cloth bends exactly like the skin below it
    n=normals(c,qc);g=gap+(loose(c) if loose else 0);c=c+n*np.reshape(g,(-1,1))
    if fold is not None: c=c+n*fold(c)[:,None]
    for r in range(4): # never let the skin through
        d,i=KT.query(c,k=6);s=((c[:,None]-s2[i])*sn[i]).sum(2).min(1);push=np.clip(gap*.7-s,0,.03)*(d[:,0]<.05)
        for _ in range(2): push=np.maximum(push,LC@push)
        c=c+n*push[:,None]
        for _ in range(3 if r<3 else 1): c=np.where(keep[:,None],.5*c+.5*(LC@c),c)
    a,f,wa=clip(c,tri(qc),field(c),wc);nf0=len(f);nrm0=fn(a,f)
    a,f,wa,bv=rim(a,f,wa,rimd);nn=np.concatenate([nrm0,nrm0[bv],nrm0[bv]]);PARTS.append([a,f,wa,np.tile(color,(len(a),1)).astype(float),'cloth',nn]);return a,f
legt=lambda p:((p*[1,1,1]-JN['hip']*np.where(p[:,2:]<0,1,[1,1,-1]))*unit((JN['knee']-JN['hip'])*np.where(p[:,2:]<0,1,[1,1,-1]))).sum(1)
TL=np.linalg.norm(JN['knee']-JN['hip'])
# colours in linear light: skin, shorts or leggings, shirt, hair
SK=np.array([.44,.225,.140]) if male else np.array([.50,.270,.175]);CL=np.array([.030,.032,.037]);TOP=np.array([.20,.215,.235]) if male else np.array([.12,.20,.25]);HR=np.array([.032,.020,.013]) if male else np.array([.060,.030,.016]);WHITE=np.array([.68,.68,.66])
KIND=[] # what each part is made of, kept in the alpha of its colour: 1 skin, .8 cloth, .6 shoe, .4 hair, .2 eye
def made(k): KIND.extend([k]*(len(PARTS)-len(KIND)))
side=lambda p:.27-abs(p[:,2])
if male:
    waist,hem=hy+.075,.60*TL
    fsh=lambda p:np.minimum(np.minimum(waist+.02*(p[:,0]<0)*0-p[:,1],hem-legt(p)),side(p))
    fo=lambda p:(sm(.05,.3,legt(p))*(.0035*np.sin(np.arctan2(p[:,0]-.0,abs(p[:,2])-JN['hip'][2])*5+p[:,1]*9))+.0016*np.sin(p[:,1]*70+4*np.sin(p[:,2]*22))*sm(.16,.0,abs(legt(p)-.03)))
    cloth(fsh,.005,60,CL,.009,fo,lambda p:.013*sm(.0,.25,legt(p)))
    band=lambda p:np.minimum(np.minimum(waist+.004-p[:,1],p[:,1]-(waist-.034)),side(p));cloth(band,.0125,60,CL*1.45,.014)
else:
    waist,hem=hy+.125,None
    fsh=lambda p:np.minimum(np.minimum(waist-p[:,1],p[:,1]-JN['ankle'][1]-.075),side(p));cloth(fsh,.0028,14,CL,.005)
    band=lambda p:np.minimum(np.minimum(waist+.002-p[:,1],p[:,1]-(waist-.045)),side(p));cloth(band,.0068,16,CL*1.25,.008)
yb=waist-.02 # the shirt is tucked in
def ftop(p):
    z=abs(p[:,2]);fr=sm(-.02,.02,p[:,0]-sh[0]);r=.092*fr+.085*(1-fr);cy=sh[1]+.035*fr+.045*(1-fr)
    dy=np.where(p[:,1]>cy,0,(p[:,1]-cy)*(1.3*fr+1.5*(1-fr)));neck=np.hypot(z,dy)-r;arm=np.hypot((z-sh[2]*-1-.012)*1.,(p[:,1]-sh[1]+.0)*.62)-(.050 if male else .062)
    return np.minimum(np.minimum(p[:,1]-yb,neck),np.minimum(arm,(.23 if male else .19)-z))
cloth(ftop,.0036,40,TOP,.005,own=True);made(.8)
# ---------- socks and trainers ----------
AK=JN['ankle'];sock=lambda p:np.minimum(AK[1]+.06-p[:,1],p[:,1]-AK[1]+.014);cloth(sock,.0022,8,WHITE*.9,.004);made(.8)
p_=PARTS[-1];a_=p_[0];lf=a_[:,2]<0;ax_=np.where(lf[:,None],AK,AK*[1,1,-1]);k_=np.minimum(1,np.interp(a_[:,1],[AK[1]-.014,AK[1],AK[1]+.02,AK[1]+.04],[.020,.032,.043,.09])/np.maximum(np.hypot(a_[:,0]-ax_[:,0],a_[:,2]-ax_[:,2]),1e-6))[:,None];p_[0]=np.concatenate([ax_[:,:1]+(a_[:,:1]-ax_[:,:1])*k_,a_[:,1:2],ax_[:,2:]+(a_[:,2:]-ax_[:,2:])*k_],1)
def toshin(w_): # the ankle turns inside the shoe, so the sock stays round
    for x in('_l','_r'): w_[:,bi['shin'+x]]+=w_[:,bi['foot'+x]];w_[:,bi['foot'+x]]=0
toshin(p_[2])
feet=s2[(s2[:,2]<0)&(s2[:,1]<AK[1]+.02)];low=feet[feet[:,1]<.05];LOW=low
toe=low[low[:,0]>np.percentile(low[:,0],92)].mean(0);heel=low[low[:,0]<np.percentile(low[:,0],8)].mean(0);fd=unit((toe-heel)*[1,0,1]);yaw=np.degrees(np.arctan2(-fd[2],fd[0]));print('toe out',yaw.round(1))
lt=np.cross(fd,Y) # fd x up
P=np.stack([(low-AK)@fd,low[:,1],(low-AK)@lt],1);u0,u1=P[:,0].min()-.017,P[:,0].max()+.012;NS,NR=34,28
su=u0+(u1-u0)*(1-np.cos(np.linspace(.0,np.pi,NS)))/2;Q=np.stack([(feet-AK)@fd,feet[:,1],(feet-AK)@lt],1)
from scipy.ndimage import gaussian_filter1d as gf
mu=np.linspace(P[:,0].min()+.004,P[:,0].max()-.004,40);lo,hi,tp=[],[],[]
for x in mu:
    k=abs(P[:,0]-x)<.009;a_=P[k,2];k=abs(Q[:,0]-x)<.009;b_=Q[k,2] if x<.055 else a_;lo.append(min(a_.min(),b_.min()));hi.append(max(a_.max(),b_.max()));tp.append(min(Q[k,1].max(),AK[1]+.018))
lo,hi,tp=(gf(np.array(a),2.2,mode='nearest') for a in(lo,hi,tp))
tp=np.maximum(tp,.036);tp=gf(np.maximum.accumulate(tp[::-1])[::-1],1.5,mode='nearest');tp[mu<.0]=np.maximum(tp[mu<.0],AK[1]+.016);end=lambda x:np.sqrt(np.clip(1-np.clip((np.abs((x-(u0+u1)/2)/((u1-u0)/2))-.72)/.28,0,1)**2.3,0,1))
def loft(inf,yb,yt,pw,col,drop=0):
    V=[];C=[]
    for x in su:
        e=end(np.array([x]))[0];a,b,t=np.interp(x,mu,lo)-inf,np.interp(x,mu,hi)+inf,(np.interp(x,mu,tp)+.007 if yt is None else yt);c=(a+b)/2;r=(b-a)/2*max(e,.001)
        xn=(x-u0)/(u1-u0);spring=.012*np.clip((xn-.62)/.38,0,1)**2;h=(t-yb)*((.30+.70*e) if xn>.5 else (.80+.20*e)) if yt is None else t-yb
        for j in range(NR):
            th=2*np.pi*j/NR;cs,sn_=np.cos(th),np.sin(th);V.append([x,yb+spring+h*(.5+.5*np.sign(sn_)*abs(sn_)**pw) if yt is not None else yb+spring+max(0,h*np.sign(sn_)*abs(sn_)**(.82-.32*np.clip((.45-xn)/.2,0,1))),c+r*np.sign(cs)*abs(cs)**(.55 if yt is None else .35)])
    V=np.array(V);
    if yt is None: V[:,0]+=.016*sm(u0+.07,u0,V[:,0])*np.clip((V[:,1]-yb)/.09,0,1)
    f=[]
    for i in range(NS-1):
        for j in range(NR):
            a,b,c_,d=i*NR+j,i*NR+(j+1)%NR,(i+1)*NR+(j+1)%NR,(i+1)*NR+j;f+=[[a,b,c_],[a,c_,d]]
    for i,s in((0,1),(NS-1,-1)): f+=[[i*NR,i*NR+j+(1 if s<0 else 0) ,i*NR+j+(0 if s<0 else 1)] for j in range(1,NR-1)]
    return V,np.array(f),np.tile(np.array(col),(len(V),1)).astype(float)
def rigid(V,f,c,b,local=True,nn=None):
    if local: V=AK*[1,0,1]+V[:,:1]*fd+V[:,1:2]*Y+V[:,2:]*lt
    m=trimesh.Trimesh(V,f,process=False)
    if m.volume<0:f=f[:,::-1]
    wt=np.zeros((len(V),len(BL)));wt[:,bi[b]]=1;PARTS.append([V,f,wt,c,None,fn(V,f)])
    if b.endswith('_l'):
        wt=np.zeros((len(V),len(BL)));wt[:,bi[b[:-2]+'_r']]=1;M=V*[1,1,-1];PARTS.append([M,f[:,::-1],wt,c.copy(),None,fn(M,f[:,::-1])])
SHO=WHITE*.85 if male else WHITE;bot=-SOLE*S
V,f,c=loft(.004,.004+bot,None,1,SHO)
# a darker heel counter, toe cap line and collar
xx=(V[:,0]-u0)/(u1-u0);c*=(1-.18*(abs(xx-.80)<.012))[:,None];rigid(V,f,c,'foot_l')
V,f,c=loft(.0075,bot,bot+.023,.45,WHITE);rigid(V,f,c,'foot_l');V,f,c=loft(.0078,bot-.0,bot+.007,.4,CL);rigid(V,f,c,'foot_l')
def tube(pts,r,col,n=8):
    pts=np.array(pts);V=[];f=[];T=unit(np.gradient(pts,axis=0))
    for i,(p,t) in enumerate(zip(pts,T)):
        a=unit(np.cross(t,[.3,1,.2]));b=np.cross(t,a);rr=r[i] if np.ndim(r) else r
        V+=[p+rr*(a*np.cos(k*2*np.pi/n)+b*np.sin(k*2*np.pi/n)) for k in range(n)]
    for i in range(len(pts)-1):
        for k in range(n): a,b,c_,d=i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k;f+=[[a,b,c_],[a,c_,d]]
    for i in(0,len(pts)-1): f+=[[i*n,i*n+k,i*n+k+1] if i==0 else [i*n,i*n+k+1,i*n+k] for k in range(1,n-1)]
    return np.array(V),np.array(f),np.tile(col,(len(V),1)).astype(float)
for x in(.46,.525,.59,.655):
    x=u0+(u1-u0)*x;a,b,t=np.interp(x,mu,lo),np.interp(x,mu,hi),np.interp(x,mu,tp)+.007;pp=[]
    for th in np.linspace(.29,.71,9)*np.pi: pp.append([x,.004+bot+(t-.004)*np.sin(th)**.82+.0035,(a+b)/2+(b-a+.008)/2*np.sign(np.cos(th))*abs(np.cos(th))**.55])
    V,f,c=tube(pp,.0032,CL*1.1);rigid(V,f,c,'foot_l')
made(.6)
# ---------- head: eyes, brows, hair ----------
eye=[]
for g in('helper-l-eye','helper-r-eye'):
    a,b,wa,*_=take(g,1);ce=(a.min(0)+a.max(0))/2;eye.append(ce);n=normals(a,b);r=np.linalg.norm(a-ce,axis=1).max();look=unit(np.array([1,-.05,0]));ang=np.degrees(np.arccos(np.clip(unit(a-ce)@look,-1,1)))
    iris,pupil=sm(28,25,ang)[:,None],sm(13,11,ang)[:,None];c=np.array([.62,.60,.58])*(1-iris)+np.array([.10,.045,.02])*iris*(1-pupil)+.006*pupil;wt=np.zeros((len(a),len(BL)));wt[:,bi['head']]=1;PARTS.append([a,tri(b),wt,c,None,n])
made(.2);E_=np.mean(eye,0);ez=abs(eye[0][2]);print('eye',E_,ez)
col=np.ones((len(v2),1))*SK
hm=w2[:,bi['head']]
zz=abs(v2[:,2]);bt=(zz-.014)/(.052-.014);by=E_[1]+(.0175 if male else .0205)+.0055*np.sin(np.clip(bt,0,1)*np.pi*.8)-.0045*np.clip(bt,0,1);bw=(.0046 if male else .0036)*(1-.55*np.clip(bt,0,1));brow=sm(1.25,.55,abs(v2[:,1]-by)/bw)*sm(-.06,.06,bt)*sm(1.06,.9,bt)*(v2[:,0]>E_[0]-.01)*(hm>.5)
s2=s2+n2*(brow*(.0016 if male else .0008))[:,None];col=col*(1-brow[:,None])+HR*brow[:,None]
my=E_[1]-.071;lips=sm(1.15,.7,np.hypot(zz/.026,(v2[:,1]-my)/.0085))*(v2[:,0]>E_[0]-.005)*(hm>.5)
blush=sm(.03,.008,np.hypot(zz-.036,v2[:,1]-E_[1]+.036))*(v2[:,0]>E_[0]-.03)*(hm>.5);col=col*(1-(lips[:,None]*[.10,.42,.40]+blush[:,None]*[0,.12,.10]))
skull=np.array([E_[0]-.075,E_[1]+.035,0])
def hair():
    hf=np.where((w2[q2][:,:,bi['head']]+w2[q2][:,:,bi['neck']]).min(1)>.9)[0];u,i=np.unique(q2[hf],return_inverse=True);a=v2[u].copy();qh=i.reshape(-1,4);wh=w2[u];LH=lap(len(a),qh);a0=a.copy()
    ear=(abs(a[:,2])>.067*(1 if male else .97))&(a[:,1]<E_[1]+.03)
    for _ in range(26): a=LH@a
    n=normals(a,qh);k=~ear;KS=cKDTree(a0[k]);s0=normals(v2,q2)[u][k]
    for _ in range(3):
        d,j=KS.query(a,k=5);s=((a[:,None]-a0[k][j])*s0[j]).sum(2).min(1);p=np.clip(.0015-s,0,.02)
        for _ in range(3):p=LH@p
        a=a+n*p[:,None]
    r=a-skull;ph=np.degrees(np.arctan2(abs(r[:,2]),r[:,0]+.02))
    from scipy.interpolate import PchipInterpolator as PI
    K=([0,20,38,54,68,78,86,93,102,112,122,135,150,180],[.079,.077,.066,.046,.026,.010,.007,.016,.021,.013,-.014,-.040,-.050,-.055]) if male else ([0,20,38,54,68,78,86,93,102,112,122,135,150,180],[.080,.077,.066,.044,.022,.008,.006,.016,.021,.015,-.010,-.032,-.042,-.046])
    yb=E_[1]+PI(*K)(ph);fdh=a[:,1]-yb
    grow=sm(0,.022,fdh);up=unit(r)
    top=sm(.25,.85,up[:,1])
    if male:
        ax=np.arctan2(a[:,2]+.012,a[:,1]-skull[1]+.02);th=.0045+.0205*top+.008*top*sm(.0,.7,up[:,0]);g=np.sin(ax*17+4*np.sin(a[:,0]*21)+a[:,0]*20)+.45*np.sin(ax*29+a[:,0]*-30+2*np.sin(a[:,0]*30));amp=.0004+.0024*top
    else:
        B=unit(np.array([-.72,.62,0]));e1=unit(np.cross(B,[0,0,1]));e2=np.cross(B,e1);ax=np.arctan2(r@e1,r@e2);dl=np.arccos(np.clip(up@B,-1,1));th=.0055+.004*top;g=np.sin(ax*20+1.2*np.sin(dl*3))+.35*np.sin(ax*31+dl*2);amp=.0010*sm(.15,.5,dl)
    fdh=np.where((np.linalg.norm(a0-a,axis=1)>.0075)&(abs(a0[:,2])>.068)&(a[:,1]<E_[1]+.035),-.01,fdh)
    a=a+n*(th*grow+amp*g*grow)[:,None];cc=HR*(1+.10*g*grow)[:,None]
    hu=np.stack([ax*1.1,(a[:,0] if male else dl*.1)*2.2],1);a,f,wh,cc,hu=clip(a,tri(qh),fdh,wh,cc,hu);nn=fn(a,f)
    # the hairline fades into the skin instead of ending in a step
    PARTS.append([a,f,wh,cc,hu,nn])
    if not male:
        c0=skull+B*.118;V=[];nu,nv=26,40
        for i in range(nu+1):
            la=np.pi*i/nu
            for j in range(nv):
                lo_=2*np.pi*j/nv;g=np.sin(3*lo_+la*5);rr=.0365*(1+.055*g)*(1-.0*la);V.append(c0+rr*(B*np.cos(la)*.80+(e1*np.cos(lo_)+e2*np.sin(lo_))*np.sin(la)))
        f=[]
        for i in range(nu):
            for j in range(nv):a,b,c_,d=i*nv+j,i*nv+(j+1)%nv,(i+1)*nv+(j+1)%nv,(i+1)*nv+j;f+=[[a,b,c_],[a,c_,d]]
        V=np.array(V);gg=np.array([np.sin(3*2*np.pi*(k%nv)/nv+np.pi*(k//nv)/nu*5) for k in range(len(V))]);rigid(V,np.array(f),HR*(1+.1*gg)[:,None],'head',False)
        t=np.linspace(0,2*np.pi,33);V,f,c=tube([c0-B*.024+.0215*(e1*np.cos(x)+e2*np.sin(x)) for x in t],.0055,CL*1.2);rigid(V,f,c,'head',False)
hair();made(.4)
# ---------- the skin itself: as fine as the relief needs, hidden parts left out ----------
hid=np.maximum(fsh(v2),-1)>.010
hid|=(ftop(v2)>.009)
hid|=v2[:,1]<AK[1]+.03
LV=1;vv,qq,ww,uu,tt=take('body',LV);n_=len(vv);sk=s2[:n_];skn=normals(s2,q2)[:n_]
kf=~hid[:n_][qq].all(1);qq,tt=qq[kf],tt[kf]
key=np.stack([qq.ravel(),tt.ravel()],1);uk,ki=np.unique(key,axis=0,return_inverse=True);ki=ki.reshape(-1,4)
toshin(ww);SKIN=[sk[uk[:,0]],tri(ki),ww[uk[:,0]],col[:n_][uk[:,0]],uu[uk[:,1]],skn[uk[:,0]]]
# cloth glows with the muscle below it: it borrows the skin's texture coordinates, triangle by triangle
v1,q1,_,uv1,t1=take('body',1);v1=s2[:len(v1)];T1=tri(q1);TT=tri(t1);BM=trimesh.Trimesh(v1,T1,process=False);tc=cKDTree(v1[T1].mean(1))
EMPTY=np.array([.998,.002])
for p in PARTS:
    a,f,wa,c,kind,nn=p
    if isinstance(kind,np.ndarray): continue
    if kind!='cloth': p[4]=np.tile(EMPTY,(len(a),1));continue
    cen=a[f].mean(1);_,cand=tc.query(cen);t=v1[T1[cand]];e1,e2=t[:,1]-t[:,0],t[:,2]-t[:,0];uvt=uv1[TT[cand]];U=[]
    for k in range(3):
        r=a[f[:,k]]-t[:,0];d11,d12,d22=(e1*e1).sum(1),(e1*e2).sum(1),(e2*e2).sum(1);r1,r2=(r*e1).sum(1),(r*e2).sum(1);de=d11*d22-d12**2;b1,b2=(d22*r1-d12*r2)/de,(d11*r2-d12*r1)/de;U.append(uvt[:,0]+b1[:,None]*(uvt[:,1]-uvt[:,0])+b2[:,None]*(uvt[:,2]-uvt[:,0]))
    U=np.stack(U,1).reshape(-1,2);ff=f.ravel();k=np.concatenate([ff[:,None],np.round(U*120)],1);_,ui,inv=np.unique(k,axis=0,return_index=True,return_inverse=True);s=ff[ui]
    p[:]=[a[s],inv.reshape(-1,3),wa[s],c[s],U[ui],nn[s]]
ALL=[SKIN]+PARTS
for p,k in zip(ALL,[1]+KIND): p[3]=np.concatenate([p[3],np.full((len(p[3]),1),float(k))],1)
o=np.cumsum([0]+[len(p[0]) for p in ALL]);AV=np.concatenate([p[0] for p in ALL]);AF=np.concatenate([p[1]+k for p,k in zip(ALL,o)]);AW=np.concatenate([p[2] for p in ALL]);AC=np.concatenate([p[3] for p in ALL]);AU=np.concatenate([p[4] for p in ALL]);AN_=np.concatenate([p[5] for p in ALL])
# soft shadow: how much open sky each point sees
RM=RI(trimesh.Trimesh(AV,AF,process=False));NRY=72;ds=unit(rng.normal(size=(NRY,3)));ao=np.zeros(len(AV));tot=np.zeros(len(AV))
for d_ in ds:
    cz=AN_@d_;k=cz>.05;D=np.where(k[:,None],d_,AN_);loc,ri,_=RM.intersects_location(AV+AN_*.0012,D,multiple_hits=False);h=np.full(len(AV),9.);h[ri]=np.linalg.norm(loc-AV[ri],axis=1);ao+=np.where(k,cz*np.clip(h/.16,0,1)**.6,0);tot+=np.where(k,cz,0)
ao=ao/np.maximum(tot,1e-6)
hd_=np.arange(len(AV))<len(SKIN[0]);deep=hd_&(AW[:,bi['head']]>.8)&(ao<.10);kf=~deep[AF].all(1);uk,AF=np.unique(AF[kf],return_inverse=True);AF=AF.reshape(-1,3);nsk=int((uk<len(SKIN[0])).sum());AV,AW,AC,AU,AN_,ao=(x[uk] for x in(AV,AW,AC,AU,AN_,ao));print('left out',int((~kf).sum()))
e=np.concatenate([AF[:,[0,1]],AF[:,[1,2]],AF[:,[2,0]]]);e=np.concatenate([e,e[:,::-1]]);A=sp.csr_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(AV),)*2);A.data[:]=1;
_,wi=np.unique(np.round(np.concatenate([AV*2e4,AN_*4],1)),axis=0,return_inverse=True);wi=wi.ravel();WD=sp.csr_matrix((np.ones(len(wi)),(wi,np.arange(len(wi))))) # points split by the texture count as one
WN=sp.diags(1/np.asarray(WD.sum(1)).ravel())@WD;A=WD@A@WD.T;LA=WD.T@(sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A@WN);ao=WD.T@(WN@ao)
ao=.5*ao+.5*(LA@ao)
# hollows between muscles a little deeper, crests a little lighter
cv=((LA@AV-AV)*AN_).sum(1);cv=LA@(LA@cv);cv=np.clip(cv/.00045,-1,1);cv[nsk:]=0
sh_=(.24+.76*ao**1.35)*(1-.30*np.clip(cv,0,1)+.05*np.clip(-cv,0,1));CC=np.clip(np.concatenate([AC[:,:3]*sh_[:,None],AC[:,3:]],1),0,1)
print('all',len(AV),len(AF),'skin',len(SKIN[0]),[len(p[0]) for p in PARTS])
Rb['foot_l']=frame(AK,Y,fd);Rb['foot_r']=frame(AK*[1,1,-1],Y,fd*[1,1,-1])
pickle.dump(dict(v=AV,f=AF,w=AW,c=CC,uv=AU,n=AN_,frames=Rb,BL=BL,J=JN,neck=jneck,sole=AK[1]-bot),open(f'sculpt_{sex}.pkl','wb'))
m=trimesh.Trimesh(AV,AF,process=False);m.visual.vertex_colors=(CC[:,:3]**(1/2.2)*255).astype(np.uint8);m.vertex_normals=AN_;open(f'd{sex}.glb','wb').write(trimesh.exchange.gltf.export_glb(m,include_normals=True))
