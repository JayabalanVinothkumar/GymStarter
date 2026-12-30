"""Muscle map and muscle relief, worked out once on the male body and carried to both (same mesh)."""
import sys;sys.argv=['x','m']
from sculpt import *
from trimesh.ray.ray_pyembree import RayMeshIntersector as RI
v2,q2,w2,uv2,t2=take('body',2);n2=normals(v2,q2);L2=lap(len(v2),q2)
_,mir=cKDTree(v2).query(v2*[1,1,-1]);print('mirror error',np.abs(v2[mir]-v2*[1,1,-1]).max())
GR=['chest','delt_front','delt_side','delt_rear','biceps','triceps','forearm','traps','upperback','lats','erector','abs','obliques','serratus','hipflexor','glutes','abductor','quads','hams','adductor','calves','shins','neck']
MU=['chest','front','side','rear','biceps','triceps','forearms','upperback','lats','lowerback','abs','obliques','hipflexors','glutes','quads','hams','adductors','calves','shins']
TO=dict(zip(GR,['chest','front','side','rear','biceps','triceps','forearms','upperback','upperback','lats','lowerback','abs','obliques','obliques','hipflexors','glutes','glutes','quads','hams','adductors','calves','shins',None]))
AP=anatomy();ms=[];own=[];comp=[];k=0
for a in AP:
    if a['g'] in('neck',): lab=-1
    elif a['g'] in TO: lab=MU.index(TO[a['g']])
    else: lab=-1
    m=trimesh.Trimesh(a['v'],a['f'],process=False);ms.append(m);own+= [lab]*len(m.faces);comp+=[k]*len(m.faces);k+=1
    if abs(a['v'][:,2]).min()<.05: # the other side closes the middle line
        o=trimesh.Trimesh(a['v']*[1,1,-1],a['f'],process=False);ms.append(o);own+=[lab]*len(o.faces);comp+=[k-1]*len(o.faces)
M=trimesh.util.concatenate(ms);own=np.array(own);comp=np.array(comp);R=RI(M)
left=np.where(v2[:,2]<=1e-6)[0];nl=L2@(L2@(L2@n2));nl=unit(nl)[left];OUT=np.where((v2[left,0]>.0)&(v2[left,1]>JN["hip"][1]+.05)&(-v2[left,2]<.17)&(w2[left][:,bi["pelvis"]]+w2[left][:,bi["chest"]]>.6),.06,.03)[:,None]
o=v2[left]+nl*OUT;loc,ri,ti=R.intersects_location(o,-nl,multiple_hits=False)
d=np.full(len(v2),np.nan);lab=np.full(len(v2),-1);cm=np.full(len(v2),-1)
dist=np.linalg.norm(loc-o[ri],axis=1)-OUT[ri,0];ok=dist<.05;i=left[ri[ok]];d[i]=dist[ok];lab[i]=own[ti[ok]];cm[i]=comp[ti[ok]]
hy=JN['hip'][1];y=v2[:,1];zz=-v2[:,2];K=len(MU);ix=MU.index
G_=np.array([a['g'] for a in AP]);cg=np.where(cm>=0,G_[cm],'')
lab[(cg=='abductor')&(y<JN['hip'][1]-.06)]=ix('quads')
lab[(lab==ix('upperback'))&(y>jneck[1]+.045)]=-1;lab[(lab==ix('lowerback'))&(y>jneck[1]-.05)]=-1
back=(v2[:,0]<JN['hip'][0])&(zz>=-1e-6)
lab[back&(zz<.058*(1-.5*sm(hy+.2,hy+.34,y)))&(y>hy+.09)&(y<hy+.33)]=ix('lowerback')
trunk=w2[:,bi['pelvis']]+w2[:,bi['chest']]
lab[(np.isin(lab,[ix('shins'),ix('calves')]))&(y<JN['ankle'][1]+.03)]=-1
lab[(lab==ix('shins'))&(v2[:,0]<JN['ankle'][0]+.005)&(y<JN['knee'][1]-.12)]=ix('calves')
lab[(lab<0)&(zz<.03)&(v2[:,0]>JN['hip'][0])&(y>hy+.02)&(y<JN['shoulder'][1]-.2)]=ix('abs')
lab[(lab==ix('forearms'))&(w2[:,bi['hand_l']]>.4)]=-1
# groin: the hip flexors run under the crease between belly and thigh
gx=JN['hip'];lab[(lab<0)&(v2[:,0]>gx[0]+.02)&(zz>.055)&(abs(y-gx[1]+.0)<.09)&(zz<.2)]=ix('hipflexors')
# soft edges: one weight per muscle, evened out over the skin
P=np.zeros((len(v2),K+1));i=np.where(zz>=-1e-6)[0];P[i,lab[i]]=1;P[mir[i]]=P[i]
free=P[:,K]>0
for _ in range(14): P=L2@P
P[:,K]*=.72 # close small gaps
lab2=P.argmax(1)
P=np.eye(K+1)[lab2]
for _ in range(5): P=L2@P
lab2=P.argmax(1)
# relief: how far the muscles under the skin stand out against their surroundings
d[i]=np.where(np.isfinite(d[i]),d[i],np.nan);d[mir[i]]=d[i];m_=np.isfinite(d)*1.;dd=np.where(m_>0,np.clip(np.nan_to_num(d),-.05,.04),0)
def blur(k,x,m):
    for _ in range(k): x,m=L2@x,L2@m
    return x/np.maximum(m,1e-6),m
a,ma=blur(3,dd,m_);b,_=blur(40,dd,m_);c,_=blur(220,dd,m_)
rel=-(a-b)*1.*np.clip(ma*1.3-.3,0,1)-(b-c)*.45
part=np.where(cm>=0,cm,-1);part[mir[i]]=part[i];co=q2.repeat(4,0).ravel()
edge=np.zeros(len(v2))
for s in range(4):
    A,B=q2[:,s],q2[:,(s+1)%4];x=(part[A]!=part[B])&(part[A]>=0)&(part[B]>=0);edge[A[x]]=1;edge[B[x]]=1
for _ in range(3): edge=L2@edge
rel=np.clip(rel,-.007,.007)-edge*.0018
fade=1-np.clip(w2[:,[bi[b] for b in('head','neck','hand_l','hand_r','fingers_l','fingers_r','tips_l','tips_r','foot_l','foot_r')]].sum(1)*1.4,0,1)
for _ in range(3): rel=L2@rel;
g=1-.45*w2[:,[bi[b+x] for b in('farm','twist','shin') for x in('_l','_r')]].sum(1);rel*=fade*g;R2=rel.copy()
for _ in range(6): R2=L2@R2
k=sm(.045,.03,abs(y-(JN['shoulder'][1]-.155)))*(v2[:,0]>JN['shoulder'][0]+.03)*trunk;rel=rel*(1-k)+R2*k;print('relief mm',np.percentile(rel*1000,[1,10,50,90,99]).round(2))
np.savez('muscle.npz',P=P.astype(np.float32),lab=lab2,rel=rel,mir=mir,MU=MU)
