"""Turns the BodyParts3D muscles into one skinned figure for the app. See app/tool/anatomy/README.md."""
import sys,numpy as np,trimesh,json,struct
from lib import raw,comps
rng=np.random.default_rng(1)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
J=dict(hip=[.0957,.8944,-.024],knee=[.0753,.4495,-.025],ankle=[.0872,.0658,-.037],shoulder=[.1658,1.395,-.020],elbow=[.2102,1.1238,-.0317],wrist=[.2526,.8912,.0138])
J={k:np.array(v) for k,v in J.items()}
P={}  # group -> list of (mesh, fibre origin or None)
def pieces(n,minf=30):
    m=raw(n);lab=comps(m);out=[]
    for i in np.unique(lab):
        f=np.where(lab==i)[0]
        if len(f)>=minf: out.append(m.submesh([f],append=True,repair=False))
    return out
def put(g,m,fan=None): P.setdefault(g,[]).append((m,fan))
c=lambda m:(m.bounds[0]+m.bounds[1])/2
for m in pieces('chest_muscles_l'): put('chest',m,(.175,1.30))
for m in pieces('deltoid_l'):
    a,b=m.bounds; put('delt_side' if a[0]>.13 else 'delt_rear' if b[2]<-.01 else 'delt_front',m,(.213,1.265))
for m in pieces('trapezius_l'): put('traps',m,(.15,1.41))
for m in pieces('upper_arm_muscles_l'): put('triceps' if c(m)[2]<-.036 else 'biceps',m)
for m in pieces('forearm_muscles_l'): put('forearm',m)
for m in pieces('back_muscles_l',150): put('erector',m)
for m in pieces('shoulder_muscles_l'):
    a,b=m.bounds
    if a[1]<1.1 and b[2]<-.05: continue # a thin deep sheet that the lat covers
    put('serratus' if b[2]>.05 else 'upperback',m)
for m in pieces('rotator_cuff_l'): put('upperback',m)
for m in pieces('gluteal_l'): 
    a,b=m.bounds
    put('abductor' if a[1]<.6 or a[2]>-.02 or (b[1]>.99 and a[1]>.84) else 'glutes',m,(.15,.78) if a[1]>.6 else None)
for m in pieces('adductors_l'): put('adductor',m)
for m in pieces('quadriceps_l'): put('quads',m)
for m in pieces('hamstrings_l'): put('hams',m)
for m in pieces('calf_l'): put('calves',m)
for m in pieces('shin_muscles_l'): put('shins',m)
for m in pieces('neck_muscles_l'): put('neck',m)
for m in pieces('iliopsoas_l'): put('hipflexor',m)
for m in pieces('abdominal_muscles',400):
    if c(m)[0]>.02: put('belly',m) # split in two further down
    elif abs(c(m)[0])<.02: linea=m
bone=trimesh.util.concatenate([raw(n) for n in ['ribs_l','ribs_r','sternum','pelvis','spine_lumbar','patella_l','patella_r']]+[linea])

# The dataset has no lat, the big back muscle. Lay one over the muscles below it.
def lat():
    base=trimesh.util.concatenate([m for g in ('erector','belly','serratus','upperback') for m,_ in P[g]]+[raw('ribs_l'),raw('ribs_r')])
    ax=-.012;ray=trimesh.ray.ray_pyembree.RayMeshIntersector(base) if hasattr(trimesh.ray,'ray_pyembree') else base.ray
    ys=np.linspace(.9,1.42,60);th=np.linspace(-.1,2.2,80);Y,T=np.meshgrid(ys,th,indexing='ij')
    d=np.stack([np.sin(T),0*T,-np.cos(T)],-1);o=d*.5+np.stack([0*T,Y,0*T+ax],-1)
    loc,ri,_=ray.intersects_location(o.reshape(-1,3),-d.reshape(-1,3),multiple_hits=False)
    R=np.full(Y.size,np.nan);R[ri]=np.hypot(loc[:,0],loc[:,2]-ax);R=R.reshape(Y.shape)
    from scipy.ndimage import gaussian_filter,maximum_filter
    from scipy.interpolate import RegularGridInterpolator
    w=~np.isnan(R);R=np.where(w,R,0);R=gaussian_filter(R,2)/np.maximum(gaussian_filter(w.astype(float),2),1e-3);R=gaussian_filter(maximum_filter(R,5),1.5)
    f=RegularGridInterpolator((ys,th),R,bounds_error=False,fill_value=None)
    nt,ns=30,44;V=np.zeros((nt,ns,3));V2=V.copy()
    ot=np.interp(np.linspace(0,1,nt),[0,.62,1],[0,1,2])
    for i in range(nt):
        t=i/(nt-1)
        y0=np.interp(t,[0,.62,1],[1.165,.985,.955]);a0=np.interp(t,[0,.62,1],[.02,.10,1.15])
        y1=np.interp(t,[0,1],[1.345,1.30]);a1=np.interp(t,[0,1],[1.42,1.62])
        yc=np.interp(t,[0,.62,1],[1.215,1.10,1.12]);ac=np.interp(t,[0,.62,1],[.95,1.25,1.60])
        s=np.linspace(0,1,ns);y=(1-s)**2*y0+2*s*(1-s)*yc+s*s*y1;a=(1-s)**2*a0+2*s*(1-s)*ac+s*s*a1
        k=np.minimum(sm(0,.25,s)*sm(0,.06,s),1)*np.minimum(sm(-.03,.12,t),1)*(1-sm(.93,1.0,t)*.9)
        th_=.002+k*(.007+.009*t*sm(.25,.6,s)*(1-sm(.85,1,s)*.5))
        r=f(np.stack([y,a],-1));r=np.minimum(r,np.where(a<.32,f(np.stack([y,0*a+.32],-1))*np.cos(.32)/np.cos(a)+.001,9))
        for A,off in((V,th_),(V2,-.006)):
            A[i,:,0]=np.sin(a)*(r+off);A[i,:,1]=y;A[i,:,2]=ax-np.cos(a)*(r+off)
            e=sm(.80,1,s)[:,None];A[i]=A[i]*(1-e)+e*np.array([.172,np.interp(t,[0,1],[1.335,1.30]),-.03+(.004 if A is V else -.004)])
    idx=np.arange(nt*ns).reshape(nt,ns);q=lambda I:np.concatenate([np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:]],-1).reshape(-1,3),np.stack([I[:-1,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,3)])
    m=trimesh.Trimesh(V.reshape(-1,3),q(idx),process=False)
    if (m.face_normals*(m.triangles_center-[0,1.15,ax])).sum(1).mean()<0:m.invert()
    return m
put('lats',lat(),(.17,1.325))

# ---------- keep only what can be seen from outside ----------
skin=max(pieces('skin',2000),key=lambda k:np.prod(np.ptp(k.bounds,axis=0)))
# It is a double wall: keep the outer one. (done below, needs seen())
print('skin',skin.volume,len(skin.faces))
allm=[(g,m) for g,l in P.items() for m,_ in l]
flip=lambda m:(lambda k:(k.apply_scale([-1,1,1]),k)[1])(m.copy())
scene=trimesh.util.concatenate([m for _,m in allm]+[flip(m) for _,m in allm]+[bone])
def sphere(n):
    i=np.arange(n)+.5;p=np.arccos(1-2*i/n);t=np.pi*(1+5**.5)*i;return np.stack([np.cos(t)*np.sin(p),np.cos(p),np.sin(t)*np.sin(p)],-1)
def seen(m,world,n=90):
    ce=m.triangles_center;hit=np.zeros(len(ce),int)
    for d in sphere(n):
        o=ce+d*2e-4;hit+=~world.ray.intersects_any(o,np.broadcast_to(d,o.shape))
    return hit
sk=seen(skin,skin,120)>=2;l=comps(skin.submesh([np.where(sk)[0]],append=True,repair=False));skin=skin.submesh([np.where(sk)[0][l==np.bincount(l).argmax()]],append=True,repair=False);print('outer skin',len(skin.faces))
print('cull');Q={}
def hid(g,c): # tendons that end inside the shoe or the hand
    if g in('calves','shins'): return (c[:,1]<.07)|((c[:,1]<.105)&(c[:,2]>.0))
    if g in('forearm','biceps','triceps'): d=J['wrist']-J['elbow'];return (c-J['elbow'])@d/(d@d)>1.03
    return np.zeros(len(c),bool)
P['bone']=[(bone.submesh([np.where(bone.triangles_center[:,0]>-.004)[0]],append=True,repair=False),None)]

for g,l in P.items():
    for m,fan in l:
        h=seen(m,scene);keep=(h>=4)&~hid(g,m.triangles_center)
        for _ in range(2):  # and a rim around it, so moving parts do not open gaps
            vs=np.zeros(len(m.vertices),bool);vs[m.faces[keep].ravel()]=True;keep=vs[m.faces].any(1)
        if keep.sum()<25: continue
        axis=np.linalg.svd(m.vertices-m.vertices.mean(0),full_matrices=False)[2]
        k=m.submesh([np.where(keep)[0]],append=True,repair=False)
        e=np.median(k.edges_unique_length)
        if g=='belly': k=k.simplify_quadric_decimation(face_count=5000)
        elif g=='lats': pass
        elif e>.0065:
            k.merge_vertices()
            try: k=k.subdivide_loop(1)
            except ValueError:
                k=k.subdivide();trimesh.smoothing.filter_humphrey(k,iterations=3)
        elif len(k.faces)>900 and e<.004: k=k.simplify_quadric_decimation(face_count=int(len(k.faces)*.55))
        Q.setdefault(g,[]).append((k,fan,m.vertices.mean(0),axis))
b=Q.pop('belly')[0];tc=b[0].triangles_center;r=(tc[:,0]<.066)&(tc[:,2]>0)
Q['abs']=[(b[0].submesh([np.where(r)[0]],append=True,repair=False),None,b[2],b[3])];Q['obliques']=[(b[0].submesh([np.where(~r)[0]],append=True,repair=False),(.0,.95),b[2],b[3])]
CAP=dict(forearm=7400,erector=3600,neck=4200,calves=6000,quads=8200,upperback=3200,traps=3400,serratus=2600,hipflexor=900,bone=2800,hams=5200,shins=4600,abductor=3400,adductor=3200,biceps=4600,triceps=3600,glutes=4400,chest=4400)
for g,l in Q.items():
    n=sum(len(k[0].faces) for k in l)
    if n>CAP.get(g,1e9):
        Q[g]=[(k.simplify_quadric_decimation(face_count=max(24,int(len(k.faces)*CAP[g]/n))),a,b_,c_) for k,a,b_,c_ in l]
print({g:sum(len(k[0].faces) for k in l) for g,l in Q.items()})
Q={g:[(k.simplify_quadric_decimation(face_count=max(24,int(len(k.faces)*(.72 if 'parts' in sys.argv else 1)))) if len(k.faces)>200 else k,a,b_,c_) for k,a,b_,c_ in l] for g,l in Q.items()}

# ---------- skin parts: head, hands and what lies underneath ----------
def cut(m,o,n): return trimesh.intersections.slice_mesh_plane(m,n,o,cap=False)
head=cut(skin,[0,1.487,0],[0,1,.10])
arm=(J['wrist']-J['elbow']);arm/=np.linalg.norm(arm)
hand=cut(skin,J['wrist']+arm*-.012,arm)
hand=hand.submesh([np.where(hand.triangles_center[:,0]>.19)[0]],append=True,repair=False)
under=cut(cut(skin,[0,1.505,0],[0,-1,-.1]),[0,.05,0],[0,1,0])
under=under.simplify_quadric_decimation(face_count=4200)
mus=trimesh.util.concatenate([k[0] for g,l in Q.items() for k in l]+[flip(k[0]) for g,l in Q.items() for k in l])
v=under.vertices.copy();N_=np.array(under.vertex_normals);loc,ri,_=mus.ray.intersects_location(v+N_*.004,-N_,multiple_hits=False)
off=np.full(len(v),.012);dh=np.linalg.norm(loc-(v[ri]+N_[ri]*.004),axis=1)-.004;ok=dh<.045;off[ri[ok]]=np.clip(dh[ok]+.007,.012,.045)
for _ in range(3):
    nb=np.array([off[list(n_)].max() if len(n_) else 0 for n_ in under.vertex_neighbors]);off=np.maximum(off,nb*.93)
off+=.020*((v[:,1]>.80)&(v[:,1]<.99)&(v[:,2]<-.05)&(np.abs(v[:,0])<.12))
v-=N_*off[:,None]
g=(np.abs(v[:,0])<.06)&(v[:,1]>.72)&(v[:,1]<.93);zmax=np.interp(v[:,1],[.72,.80,.86,.93],[.0,.02,.05,.075]);v[g,2]=np.minimum(v[g,2],zmax[g]);under.vertices=v
for k in(head,hand,under): k.merge_vertices()
for k,n in((head,1),(hand,1)): trimesh.smoothing.filter_taubin(k,iterations=2)
LOW='low' in sys.argv
def tuck(k,o,n,c_,far,by): # pulls the cut edge in, under the muscles
    d=(k.vertices-o)@(np.array(n)/np.linalg.norm(n));q=k.vertices-c_(k.vertices);l=np.linalg.norm(q,axis=1,keepdims=True)
    k.vertices=k.vertices-q/l*(by*(1-sm(0,far,d)))[:,None]
tuck(head,[0,1.487,0],[0,1,.10],lambda v:np.stack([0*v[:,0],v[:,1],0*v[:,0]-.02],-1),.03,.013)
tuck(hand,J['wrist']+arm*-.012,arm,lambda v:J['wrist']+((v-J['wrist'])@arm)[:,None]*arm,.03,.006)
t=under.triangles_center;core=under.submesh([np.where(~((np.abs(t[:,0])>.2)&(t[:,1]<.90))&(t[:,1]>.09)&~((np.abs(t[:,0])<.06)&(t[:,1]>.70)&(t[:,1]<.87)&(t[:,2]>-.05)))[0]],append=True,repair=False)

def tendon(g,k,mean,axis):
    """How much of each point is tendon, 0 to 1: where a muscle runs thin, and the broad sheets of the trunk."""
    p=np.array(k.vertices);x,y,z=p.T;ax=np.abs(x)
    if g in('erector',): return sm(1.16,1.02,y)*.85
    if g=='lats': return np.maximum(sm(.105,.055,ax)*sm(1.24,1.10,y),sm(1.02,.965,y)*.8)
    if g=='abs':
        b=np.zeros(len(p))
        for h in(1.215,1.150,1.083): b=np.maximum(b,sm(.0085,.003,np.abs(y-h-.006*np.cos(x*60)))*.85)
        return np.maximum(np.maximum(b,sm(.0095,.004,ax)),np.maximum(sm(.058,.066,ax)*.9,sm(.93,.90,y)))
    if g=='obliques': return np.maximum(sm(.094,.074,ax)*(z>0),sm(.955,.93,y))
    if g=='traps': return np.maximum(sm(.022,.010,ax)*.8,np.maximum(sm(.05,.0,np.hypot(ax,(y-1.425)*.7))*.9,0))
    if g=='chest': return np.maximum(sm(.020,.012,ax)*.8,sm(.158,.172,x))
    if g=='serratus' or g=='upperback': return np.zeros(len(p))
    l=(p-mean)@axis[0];o=np.argsort(l);q=p-mean;n=26;e=np.linspace(l.min(),l.max()+1e-9,n+1);r=np.zeros(n)
    for i in range(n):
        s_=(l>=e[max(i-1,0)])&(l<=e[min(i+2,n)]);h=q[s_]
        if len(h)>3: h=h-h.mean(0);h=h-np.outer(h@axis[0],axis[0]);w_=np.linalg.eigvalsh(h.T@h/len(h));r[i]=np.sqrt(max(w_[2]*max(w_[1],1e-9),1e-12))**.5
    r/=max(np.percentile(r,90),1e-9);c_=(e[1:]+e[:-1])/2;t=np.interp(l,c_,sm(.62,.34,r))
    u=(l-l.min())/max(np.ptp(l),1e-6);end=np.maximum(sm(.10,.0,u),sm(.90,1.0,u))
    return np.clip(np.maximum(t,end*.9),0,1)
print('head',len(head.faces),'hand',len(hand.faces),'under',len(under.faces))

# ---------- bones and weights (person's left side; the right side is a mirror) ----------
BL=['pelvis','chest','neck','head']+[b+s for s in('_l','_r') for b in('clav','uarm','farm','twist','hand','fingers','tips','thigh','shin')]
bi={b:i for i,b in enumerate(BL)}
def along(p,a,b): d=b-a;return ((p-a)@d)/(d@d)
def mix(n,**k):
    w=np.zeros((n,len(BL)))
    for b,x in k.items(): w[:,bi[b if b in bi else b+'_l']]+=x
    return w
def torso(p):
    k=sm(.93,1.14,p[:,1]);return mix(len(p),pelvis=1-k,chest=k)
def leg(p,top):  # top: 0 at the pelvis, 1 on the thigh
    k=sm(.505,.40,p[:,1]) if 0 else 1-sm(.405,.495,p[:,1]);return mix(len(p),pelvis=(1-top)*(1-k),thigh=top*(1-k),shin=k)
def armw(p,top):
    e=along(p,J['shoulder'],J['elbow']);f=along(p,J['elbow'],J['wrist'])
    k=sm(.86,1.12,e);tw=sm(.30,.62,f);h=sm(.93,1.06,f)
    return mix(len(p),clav=(1-top)*(1-k),uarm=top*(1-k),farm=k*(1-tw),twist=k*tw*(1-h),hand=k*tw*h)
kd=(J['wrist']-J['elbow']);
def weights(g,p):
    n=len(p);x,y,z=p.T;e=along(p,J['shoulder'],J['elbow'])
    if g.startswith('skel_'):
        b=g[5:];return torso(p) if b=='torso' else mix(n,**{b:np.ones(n)})
    if g in('abs','erector','bone'):
        w=torso(p)
        if g=='bone': k=(y<.56)[:,None];w=w*(1-k)+mix(n,thigh=np.full(n,.6),shin=np.full(n,.4))*k
        if g=='erector': k=sm(1.40,1.50,y)[:,None];w=w*(1-k)+mix(n,neck=np.ones(n))*k
        return w
    if g in('obliques','serratus','hipflexor'):
        if g=='hipflexor':return leg(p,1-sm(.84,.93,y))
        return torso(p)
    if g=='chest': k=sm(.115,.178,x);c_=sm(1.33,1.40,y)*(1-k)*sm(.02,.1,x);return mix(n,chest=1-k-c_,clav=c_,uarm=k)
    if g=='lats': k=sm(.128,.172,x)*sm(1.20,1.31,y);w=torso(p);return w*(1-k)[:,None]+mix(n,uarm=k)
    if g=='bone' and 0: pass
    if g=='traps': c_=sm(.05,.13,x)*sm(1.30,1.39,y);k=sm(1.43,1.54,y)*(1-c_);return mix(n,chest=1-c_-k,clav=c_,neck=k)
    if g=='upperback': k=sm(.13,.18,x);c_=sm(.05,.11,x)*(1-k)*.6;return mix(n,chest=1-c_-k,clav=c_,uarm=k)
    if g.startswith('delt'): return armw(p,sm(-.10,.30,e+(x-.166)*2.2))
    if g in('biceps','triceps','forearm'): return armw(p,sm(-.12,.16,e+(x-.166)*2))
    if g=='neck': k=sm(1.50,1.57,y);c_=(1-sm(1.40,1.45,y));return mix(n,chest=c_,neck=(1-c_)*(1-k),head=(1-c_)*k)
    if g=='eyes': return mix(n,head=np.ones(n))
    if g=='head': k=sm(1.49,1.54,y);return mix(n,neck=1-k,head=k)
    if g=='glutes': return leg(p,1-sm(.80,.97,y))
    if g=='abductor': return leg(p,1-sm(.84,.97,y))
    if g=='quads': return leg(p,1-sm(.86,.96,y))
    if g=='hams': return leg(p,1-sm(.79,.87,y))
    if g=='adductor': return leg(p,1-sm(.76,.90,y)*1.0)
    if g in('calves','shins'): return leg(p,np.ones(n))
    if g=='hand':
        d=(p-J['wrist'])@arm;k1=sm(.078,.094,d);k2=sm(.118,.134,d);thumb=TH(p);k1=k1*(1-thumb);k2=k2*(1-thumb)
        return mix(n,hand=1-k1,fingers=k1*(1-k2),tips=k1*k2)
    if g=='core':
        ax=np.abs(x);q=p.copy();q[:,0]=ax;l=leg(q,1-sm(.80,.95,y));t=torso(q);e=along(q,J['shoulder'],J['elbow'])
        far=np.linalg.norm(q-(J['shoulder']+np.clip(e,0,2)[:,None]*(J['elbow']-J['shoulder'])),axis=1)
        a=armw(q,sm(-.10,.30,e+(ax-.166)*2.2));ka=(sm(.15,.185,ax+.10*np.clip(1.38-y,0,.6)*0)*(y>1.0)*(ax>.13)).astype(float);ka=np.maximum(ka,(ax>.175)*1.0)
        nk=sm(1.42,1.50,y);t=t*(1-nk)[:,None]+mix(n,neck=nk)
        kl=sm(.97,.90,y) if 0 else 1-sm(.90,.99,y);w=t*(1-kl)[:,None]+l*kl[:,None];return w*(1-ka)[:,None]+a*ka[:,None]
    raise Exception(g)
hd=np.cross(arm,[0,0,1]);hd/=np.linalg.norm(hd)
def TH(p):
    d=(p-J['wrist'])@arm;q=p-J['wrist']-d[:,None]*arm;s=q@np.array(HS);return sm(TH0,TH0+.01,s)
# across the palm: the thumb side
hv=hand.vertices-J['wrist'];hv=hv-(hv@arm)[:,None]*arm;pc=np.linalg.svd(hv-hv.mean(0),full_matrices=False)[2];HS=pc[0]
dd=(hand.vertices-J['wrist'])@arm;s=hv@HS
tipside=s[(dd>.06)&(dd<.10)];HS=HS*(1 if abs(tipside.max())>abs(tipside.min()) else -1);s=hv@HS
fs=s[dd>.135];TH0=fs.max()+.002;PALM=pc[1]
print('hand across',HS,'palm n',PALM,'thumb from',TH0,s.max(),'len',dd.max())

# ---------- fibre direction as texture coordinates, in metres ----------
ROUND=dict(quads=('hip','knee'),hams=('hip','knee'),adductor=('hip','knee'),calves=('knee','ankle'),shins=('knee','ankle'),biceps=('shoulder','elbow'),triceps=('shoulder','elbow'),forearm=('elbow','wrist'))
def uvs(k,fan,mean,axis,g=''):
    p=k.vertices
    if g=='abs': return np.stack([p[:,0],p[:,1]],-1)
    if g in ROUND: # lines run along the limb
        a,b=(J[x] for x in ROUND[g]);d=(b-a)/np.linalg.norm(b-a);q=p-a;h=q@d;q=q-h[:,None]*d;e=np.cross(d,[0,0,1.]);e/=np.linalg.norm(e)
        t=np.arctan2(q@e,q@np.cross(d,e));m0=np.angle(np.exp(1j*t).mean());return np.stack([np.angle(np.exp(1j*(t-m0)))*.055,h],-1)
    if fan is not None:
        q=np.array(fan);dx=np.hypot(p[:,0]-q[0],(p[:,2]-mean[2])*.6)*np.sign(p[:,0]-q[0]);a=np.arctan2(p[:,0]-q[0]+(p[:,2]+.02)*.35,p[:,1]-q[1])
        # keep the seam away from the muscle
        m0=np.angle(np.exp(1j*a).mean());a=np.angle(np.exp(1j*(a-m0)));r=np.hypot(p[:,0]-q[0],p[:,1]-q[1]);return np.stack([a*.11,r],-1)
    l=p-mean;return np.stack([l@axis[1]+.6*(l@axis[2]),l@axis[0]],-1)

parts=[]  # group,verts,faces,uv,weights
for g,l in Q.items():
    for k,fan,mean,axis in l:
        if LOW and len(k.faces)>60: k=k.simplify_quadric_decimation(face_count=max(40,int(len(k.faces)*.2)))
        k.merge_vertices();parts.append([g,k,uvs(k,fan,mean,axis,g),tendon(g,k,mean,axis)])
if LOW: head,hand,core=[k.simplify_quadric_decimation(face_count=n) for k,n in((head,900),(hand,500),(core,1200))]
if LOW: LK=[('head',head,0,0,1),('hand',hand,0,0,1)]
else:
    import face # the plain head and hands become ones without skin
    eyes=[raw(n) for n in('eye_l','eye_r')];mid=np.mean([(k.vertices[k.vertices[:,2]>.045]).mean(0) for k in eyes],0);print('eyes',mid,(eyes[0].vertices[eyes[0].vertices[:,2]>.045]).mean(0))
    LK=[('head',*face.head(np.array([0,mid[1],.0545]))),('hand',*face.hand(hand,J['wrist'],arm,HS,PALM))]
if not LOW:
    ball=[face.eyeball(np.array([x*.0303,mid[1],.0535]),.01265,np.array([x*.02,-.02,1]),np.array([0,1.,0])) for x in(1,-1)]
    ek=trimesh.util.concatenate([b[0] for b in ball]);LK.append(('eyes',ek,np.concatenate([b[1] for b in ball])/25,0,1))
core_t=lambda p:sm(.034,.022,np.abs(p[:,0]))*(p[:,2]>0)*sm(.90,.94,p[:,1])*sm(1.44,1.41,p[:,1])
SHADE={}
for g,k,u,t,s_ in LK: n=len(k.vertices);parts.append([g,k,np.zeros((n,2))+u,np.zeros(n)+t]);SHADE[g]=np.zeros(n)+s_
parts.append(['core',core,np.stack([core.vertices[:,0],core.vertices[:,1]],1),core_t(np.array(core.vertices))])
# The skeleton, shown when one muscle is looked at alone. Only the left half of the middle bones, the mirror adds the rest.
if not LOW:
    half=lambda m:m.submesh([np.where(m.triangles_center[:,0]>-.0005)[0]],append=True,repair=False)
    def bones(names,n,mid=False):
        m=trimesh.util.concatenate([raw(x) for x in names]);m=half(m) if mid else m;h=seen(m,m,60);m=m.submesh([np.where(h>=2)[0]],append=True,repair=False);m.merge_vertices()
        return m.simplify_quadric_decimation(face_count=n) if len(m.faces)>n else m
    SK=[('torso',bones(['ribs_l'],3600)),('torso',bones(['sternum'],300,True)),('torso',bones(['spine_lumbar','spine_thoracic'],2600,True)),('neck',bones(['spine_cervical'],500,True)),('pelvis',bones(['pelvis'],1700,True)),
        ('clav',bones(['scapula_l','clavicle_l'],1300)),('uarm',bones(['humerus_l'],700)),('farm',bones(['forearm_l'],900)),('thigh',bones(['femur_l','patella_l'],1000)),('shin',bones(['lower_leg_l'],900))]
    for b,k in SK: parts.append(['skel_'+b,k,np.zeros((len(k.vertices),2)),np.zeros(len(k.vertices))])
world=trimesh.util.concatenate([k for g,k,*_ in parts if g[:4]!='skel']+[flip(k) for g,k,*_ in parts if g not in('head','core','eyes') and g[:4]!='skel'])
bony=trimesh.util.concatenate([k for g,k,*_ in parts if g[:4]=='skel']) if not LOW else world
D=sphere(160)
def ao(v,n,world=world):
    o=v+n*.0012;acc=np.zeros(len(v));tot=np.zeros(len(v))
    for d in D:
        cs=n@d;f=cs>.05
        if not f.any():continue
        loc,ri,_=world.ray.intersects_location(o[f],np.broadcast_to(d,(f.sum(),3)),multiple_hits=False)
        vis=np.ones(f.sum());dist=np.linalg.norm(loc-o[f][ri],axis=1);vis[ri]=np.clip(dist/.09,0,1)**.6
        acc[f]+=cs[f]*vis;tot[f]+=cs[f]
    return acc/np.maximum(tot,1e-6)
if 'parts' in sys.argv: # for tool/bodies: every muscle and bone with its weights, before it is put together
    import pickle
    R_=[dict(g=g,m=np.array(k.vertices),faces=np.array(k.faces),uv=uv,w=weights(g,np.array(k.vertices))) for g,k,uv,_ in parts if g not in('head','hand','core')]
    pickle.dump(dict(parts=R_,BL=BL),open('anat.pkl','wb'));sys.exit()
out={};S=1.045
MIR=[bi[b[:-2]+'_r'] if b.endswith('_l') else bi[b[:-2]+'_l'] if b.endswith('_r') else i for i,b in enumerate(BL)]
FLAT=('traps','lats','abs','obliques','serratus','upperback','erector')
def swell(g,v,n): # how a muscle thickens when it contracts: most in the middle, not at all at its ends
    if g in('head','hand','core','bone','eyes') or g[:4]=='skel': return np.zeros_like(v)
    a=np.linalg.svd(v-v.mean(0),full_matrices=False)[2][0];l=v@a;L=np.ptp(l);u=(l-l.min())/max(L,1e-6)
    return n*(np.sin(np.pi*np.clip(u,0,1))**1.6*min(.006 if g in FLAT else .013,L*.055))[:,None]
def toapp(v): return np.stack([v[:,2],v[:,1],-v[:,0]],-1)
for g,k,uv,td in parts:
    v=np.array(k.vertices);n=np.array(k.vertex_normals);n=np.nan_to_num(n);w=weights(g,v);col=ao(v,n,bony if g[:4]=='skel' else world);sw=swell(g,v,n);col=col*SHADE.get(g,1);g='skel' if g[:4]=='skel' else g
    if g=='core':
        r=v[:,0]<0;w[r]=w[r][:,MIR]
    f=np.array(k.faces)
    def add(v,n,w,f,sw):
        o=out.setdefault(g,dict(v=[],n=[],w=[],s=[],f=[],uv=[],c=[],k=0));o['v'].append(toapp(v)*S);o['n'].append(toapp(n));o['w'].append(w);o['s'].append(toapp(sw)*S);o['f'].append(f+o['k']);o['uv'].append(uv);o['c'].append(np.stack([col,td],1));o['k']+=len(v)
    add(v,n,w,f,sw)
    if g not in('head','core','eyes'): add(v*[-1,1,1],n*[-1,1,1],w[:,MIR],f[:,::-1],sw*[-1,1,1])

# ---------- write the file ----------
A=lambda *k:toapp(np.array([J[x] if isinstance(x,str) else x for x in k]))*S
def frame(p,up,front):
    y=up/np.linalg.norm(up);x=front-y*(front@y);x/=np.linalg.norm(x);z=np.cross(x,y);m=np.eye(4);m[:3,0]=x;m[:3,1]=y;m[:3,2]=z;m[:3,3]=p;return m
X=np.array([1.,0,0]);Y=np.array([0,1.,0]);R={}
j={k:A(k)[0] for k in J};handv=toapp(arm[None])[0];palm=toapp(PALM[None])[0]
if palm@np.array([1,0,0])<0:palm=-palm
mid=lambda a,b:(a+b)/2
R['pelvis']=frame(np.array([j['hip'][0],j['hip'][1],0]),Y,X);R['chest']=frame(np.array([j['shoulder'][0],j['shoulder'][1],0]),Y,X)
R['neck']=frame(np.array([-.035,1.455,0])*S,Y,X);R['head']=frame(np.array([-.01,1.545,0])*S,Y,X)
def side(k,p,up,fr): R[k+'_l']=frame(p,up,fr);q=p*[1,1,-1];R[k+'_r']=frame(q,up*[1,1,-1],fr*[1,1,-1])
side('clav',j['shoulder'],Y,X);side('uarm',j['elbow'],j['shoulder']-j['elbow'],X);side('farm',j['wrist'],j['elbow']-j['wrist'],X);side('twist',j['wrist'],j['elbow']-j['wrist'],X)
side('hand',j['wrist'],-handv,palm);side('fingers',j['wrist']+handv*.086*S,-handv,palm);side('tips',j['wrist']+handv*.126*S,-handv,palm)
side('thigh',j['knee'],j['hip']-j['knee'],X);side('shin',j['ankle'],j['knee']-j['ankle'],X)
buf=bytearray();views=[];acc=[]
def addv(a,t,ct,target=None,mm=False,norm=False):
    while len(buf)%4:buf.append(0)
    views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,**({'target':target} if target else {})});buf.extend(a.tobytes())
    q={'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':t}
    if norm:q['normalized']=True
    if mm:q['min']=a.min(0).tolist();q['max']=a.max(0).tolist()
    acc.append(q);return len(acc)-1
nodes=[{'name':'figure','children':[]}];meshes=[];mats=[];total=0
for i,b in enumerate(BL):
    nodes.append({'name':b,'matrix':R[b].T.ravel().tolist()});nodes[0]['children'].append(len(nodes)-1)
ib=addv(np.array([np.linalg.inv(R[b]).T for b in BL],np.float32).reshape(-1,16),'MAT4',5126)
stats={}
for g,o in out.items():
    v,n,w,uv,cc,f,sw=[np.concatenate(o[x]) for x in('v','n','w','uv','c','f','s')]
    ix=np.argsort(-w,1)[:,:4];ww=np.take_along_axis(w,ix,1);ww/=ww.sum(1,keepdims=True)
    wb=np.floor(ww*255+.5).astype(int);wb[:,0]+=255-wb.sum(1);ix=np.where(wb==0,0,ix)
    col=np.full((len(v),4),255,np.uint8);col[:,0]=np.round(255*np.clip(cc[:,0],0,1));col[:,1]=np.round(255*np.clip(cc[:,1],0,1));col[:,2]=0
    nn=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    at={'POSITION':addv(v.astype(np.float32),'VEC3',5126,34962,True),'NORMAL':addv(nn.astype(np.float32),'VEC3',5126,34962),'TEXCOORD_0':addv((uv*25).astype(np.float32),'VEC2',5126,34962),'COLOR_0':addv(col,'VEC4',5121,34962,norm=True),'JOINTS_0':addv(ix.astype(np.uint8),'VEC4',5121,34962),'WEIGHTS_0':addv(wb.astype(np.uint8),'VEC4',5121,34962,norm=True)}
    big=len(v)>65535
    fi=addv(f.astype(np.uint32 if big else np.uint16).ravel(),'SCALAR',5125 if big else 5123,34963)
    mats.append({'name':g,'pbrMetallicRoughness':{'baseColorFactor':[.42,.30,.28,1] if g=='core' else [.8,.76,.74,1],'metallicFactor':0,'roughnessFactor':.55},'doubleSided':g not in('head','hand','core')})
    # Two shapes to blend in: 'ink' grows the part by 1 mm for the drawn outline, 'swell' contracts the muscle.
    tg=[{'POSITION':addv((nn*.001).astype(np.float32),'VEC3',5126,34962,True)}];tn=['ink']
    if np.abs(sw).max()>1e-5: tg.append({'POSITION':addv(sw.astype(np.float32),'VEC3',5126,34962,True)});tn.append('swell')
    back=addv(f[:,::-1].astype(np.uint32 if big else np.uint16).ravel(),'SCALAR',5125 if big else 5123,34963) # inside out, so only the rim shows
    for pre,ind in(('m_',fi),('i_',back)):
        if pre=='i_' and LOW and g in('neck','hipflexor','bone'): continue
        meshes.append({'name':pre+g,'primitives':[{'attributes':at,'indices':ind,'material':len(mats)-1,'targets':tg}],'weights':[0]*len(tg),'extras':{'targetNames':tn}})
        nodes.append({'name':pre+g,'mesh':len(meshes)-1,'skin':0});nodes[0]['children'].append(len(nodes)-1);total+=len(f);stats[g]=(len(v),len(f))
g=dict(asset={'version':'2.0','generator':'First Rep anatomy build','copyright':'Muscles: BodyParts3D, (c) The Database Center for Life Science, CC BY 4.0; adapted by open-anatomy-3d and First Rep, CC BY 4.0'},scene=0,scenes=[{'nodes':[0]}],nodes=nodes,meshes=meshes,materials=mats,skins=[{'joints':list(range(1,len(BL)+1)),'inverseBindMatrices':ib}],accessors=acc,bufferViews=views,buffers=[{'byteLength':0}])
while len(buf)%4:buf.append(0)
g['buffers'][0]['byteLength']=len(buf);js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
open('trainer_far.glb' if LOW else 'trainer.glb','wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf))
print(stats,'faces',total,'bytes',len(buf))
print({k:np.round(x,4).tolist() for k,x in j.items()})
