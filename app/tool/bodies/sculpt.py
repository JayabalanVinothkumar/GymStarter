"""Builds one athlete: python3 sculpt.py m|f. Needs body.py's data and anat.pkl from ../build.py."""
import sys,pickle,numpy as np,trimesh,scipy.sparse as sp
from scipy.spatial import cKDTree
from body import *
from subd import subdivide,matrix
sex=sys.argv[1];rng=np.random.default_rng(3)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
unit=lambda a:a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)
toapp=lambda v:np.stack([v[...,2],v[...,1],-v[...,0]],-1) # x forward, y up, the left side at negative z
v0=toapp(shape(sex))
JN={k:joint(v0,'l-'+n) for k,n in dict(hip='upper-leg',knee='knee',ankle='ankle',shoulder='shoulder',elbow='elbow',wrist='hand',f2='finger-3-1',f3='finger-3-2',i='finger-2-1',p='finger-5-1',th='finger-1-2').items()}
floor=v0[np.unique(F[group('body')])][:,1].min()
SOLE=.016 # the shoe under the foot
S=.9288/((np.linalg.norm(JN['hip']-JN['knee'])+np.linalg.norm(JN['knee']-JN['ankle']))+(JN['ankle'][1]-floor)+SOLE)
off=np.array([-(JN['hip'][0]+JN['shoulder'][0])/2,-floor,0])
place=lambda v:(v+off)*S;v0=place(v0);JN={k:place(a) for k,a in JN.items()};jneck=place(joint(toapp(shape(sex)),'neck'))
print(sex,'scale',S,'height',np.ptp(v0[np.unique(F[group('body')])][:,1]))
X,Y,Z_=np.eye(3)
def frame(p,up,front):
    y=unit(up);x=unit(front-y*(front@y));m=np.eye(4);m[:3,0]=x;m[:3,1]=y;m[:3,2]=np.cross(x,y);m[:3,3]=p;return m
BL=['pelvis','chest','neck','head']+[b+s for s in('_l','_r') for b in('clav','uarm','farm','twist','hand','fingers','tips','thigh','shin')]+['foot_l','foot_r'];bi={b:i for i,b in enumerate(BL)}
MIR=[bi[b[:-2]+('_r' if b.endswith('_l') else '_l')] if b[-2:] in('_l','_r') else i for i,b in enumerate(BL)]
def frames(j,neck,head,palm=None):
    R={'pelvis':frame([j['hip'][0],j['hip'][1],0],Y,X),'chest':frame([j['shoulder'][0],j['shoulder'][1],0],Y,X),'neck':frame(neck,Y,X),'head':frame(head,Y,X)}
    ua=j['shoulder']-j['elbow'];fa=j['elbow']-j['wrist'];fo=unit(fa)
    if palm is None: pf=X;turn=lambda k:X;hu=fa;pa=X
    else:
        pf=-fa-unit(ua)*(-fa@unit(ua));p0=unit(pf-fo*(pf@fo));ac=np.cross(p0,fo) # the left side has z=-1
        pq=unit(palm-fo*(palm@fo));r=np.arctan2(pq@ac,pq@p0);r=r if r>-.6 else r+2*np.pi;print('hand turned',np.degrees(r));turn=lambda k:p0*np.cos(r*k)+ac*np.sin(r*k);hu=j['wrist']-j['f2'];pa=palm
    side={'clav':(j['shoulder'],Y,X),'uarm':(j['elbow'],ua,pf),'farm':(j['wrist'],fa,turn(.12)),'twist':(j['wrist'],fa,turn(.62)),'hand':(j['wrist'],hu,pa),'thigh':(j['knee'],j['hip']-j['knee'],X),'shin':(j['ankle'],j['knee']-j['ankle'],X),'foot':(j['ankle'],Y,X)}
    if palm is not None: side['fingers']=(j['f2'],hu,pa);side['tips']=(j['f3'],j['f2']-j['f3'],pa)
    else: side['fingers']=side['tips']=side['hand']
    for k,(p,u,f) in side.items(): u,f=np.array(u,float),np.array(f,float);R[k+'_l']=frame(p,u,f);q=[1,1,-1];R[k+'_r']=frame(np.array(p)*q,u*q,f*q)
    return R
hd=unit(JN['f2']-JN['wrist']);ac_=JN['i']-JN['p'];palm=unit(np.cross(hd,ac_));th=JN['th']-JN['wrist']
palm=palm if palm@(JN['f3']-JN['f2']-hd*((JN['f3']-JN['f2'])@hd))>0 else -palm
print('palm',palm.round(2),'hand',hd.round(2))
bodyv=np.unique(F[group('body')]);top=v0[bodyv][:,1].max()
Rb=frames(JN,jneck,jneck+[.02,.095*S,0],palm)
# ---------- weights: the base mesh's own, on fewer bones ----------
def bone_of(n):
    b,s=(n.split('.')+[''])[:2];s={'L':'_l','R':'_r','':''}[s]
    T={'root':'pelvis','pelvis':'pelvis','spine05':'pelvis','spine04':('pelvis',.62),'spine03':('pelvis',.25),'spine02':'chest','spine01':'chest','breast':'chest','clavicle':('chest',.45),'shoulder01':'clav','upperarm01':'uarm','upperarm02':'uarm','lowerarm01':'farm','lowerarm02':'twist','wrist':'hand','upperleg01':'thigh','upperleg02':'thigh','lowerleg01':'shin','lowerleg02':'shin','foot':'foot','neck01':('chest',.4),'neck02':'neck','neck03':'neck'}
    if b.startswith('metacarpal') or b.startswith('finger1'): t='hand'
    elif b.startswith('finger'): t='fingers' if b.endswith('-1') else 'tips'
    elif b.startswith('toe'): t='foot'
    else: t=T.get(b,'head')
    o={'spine04':'chest','spine03':'chest','clavicle':'clav','neck01':'neck'}
    r=[(t,1.)] if isinstance(t,str) else [(t[0],t[1]),(o[b],1-t[1])]
    return [(bi.get(x+s,bi.get(x)),w) for x,w in r]
W0=np.zeros((len(v0),len(BL)))
for n,l in json.load(open(HERE+'default_weights.mhw'))['weights'].items():
    if not l: continue
    l=np.array(l);i=l[:,0].astype(int)
    for b,k in bone_of(n): np.add.at(W0,(i,b),l[:,1]*k)
W0/=np.maximum(W0.sum(1,keepdims=True),1e-9)
def take(gr,times=1,faces=None):
    q=F[group(gr)] if faces is None else F[faces];t=FT[group(gr)] if faces is None else FT[faces]
    u,iv=np.unique(q,return_inverse=True);tu,ti=np.unique(t,return_inverse=True)
    v,q2,w=subdivide(v0[u],iv.reshape(q.shape),times,W0[u])
    # texture coordinates are split along seams: subdivide them bilinearly on their own
    uv,t2=UV[tu],ti.reshape(t.shape)
    for _ in range(times):
        m=len(t2);n=len(uv);e=np.stack([t2,np.roll(t2,-1,1)],-1).reshape(-1,2);ue,ei=np.unique(np.sort(e,1),axis=0,return_inverse=True);ei=ei.reshape(m,4);k=len(ue)
        uv=np.concatenate([uv,uv[ue].mean(1),uv[t2].mean(1)]);a=np.arange(m);t2=np.stack([np.stack([t2[:,i],n+ei[:,i],n+k+a,n+ei[:,i-1]],1) for i in range(4)],1).reshape(-1,4)
    return v,q2,w,uv,t2
tri=lambda q:np.concatenate([q[:,:3],q[:,[0,2,3]]])
def normals(v,q):
    f=tri(q);n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);o=np.zeros_like(v)
    for i in range(3): np.add.at(o,f[:,i],n)
    return unit(o)
def lap(n,q):
    e=np.concatenate([q[:,[i,(i+1)%4]] for i in range(4)]);e=np.concatenate([e,e[:,::-1]]);A=sp.csr_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(n,n));A.data[:]=1;return sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
v,q,w,uv,t=take('body');L=lap(len(v),q);nrm=normals(v,q);print('body',len(v),len(q))
# ---------- lay the anatomy inside the man ----------
def anatomy():
    JA=dict(hip=[.0966,.8944,-.024],knee=[.0765,.4495,-.025],ankle=[.0877,.0658,-.0368],shoulder=[.1669,1.3958,-.0212],elbow=[.2106,1.1238,-.0315],wrist=[.2519,.8912,.0137]) # its joints
    JA={k:toapp(np.array(a)) for k,a in JA.items()}
    yn=(1.455,1.545,-.035);Ra=frames(JA,[yn[2],yn[0],0],[yn[2]+.02,yn[1],0])
    ln=lambda j,a,b:np.linalg.norm(j[a]-j[b])
    tr=(JN['shoulder'][1]-JN['hip'][1])/(JA['shoulder'][1]-JA['hip'][1]);wd=JN['shoulder'][2]/JA['shoulder'][2]
    g_=1.07
    SC={'pelvis':(g_,tr,JN['hip'][2]/JA['hip'][2]),'chest':(g_,tr,wd),'neck':(1,1,1),'head':(1,1,1),'clav':(g_,1,1),'uarm':(g_,ln(JN,'shoulder','elbow')/ln(JA,'shoulder','elbow'),g_),'farm':(1,ln(JN,'elbow','wrist')/ln(JA,'elbow','wrist'),1),'thigh':(g_,ln(JN,'hip','knee')/ln(JA,'hip','knee'),g_),'shin':(1,ln(JN,'knee','ankle')/ln(JA,'knee','ankle'),1)}
    SC['twist']=SC['farm'];TM=np.stack([(Rb[b]@np.diag([*SC.get(b.split('_')[0],(1,1,1)),1])@np.linalg.inv(Ra[b])) for b in BL])
    print('fit',{k:np.round(x,2).tolist() for k,x in SC.items()})
    AP=[]
    for r in pickle.load(open('anat.pkl','rb'))['parts']:
        p=toapp(r['m']);wt=np.zeros((len(p),len(BL)));wt[:,:22]=r['w'];M=np.einsum('nb,bij->nij',wt,TM);p=np.einsum('nij,nj->ni',M[:,:3,:3],p)+M[:,:3,3]
        AP.append(dict(g=r['g'],v=p,f=r['faces'],w=wt,uv=r['uv']))
    return AP
