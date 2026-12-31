"""Writes body_m|f.glb, body_m|f_far.glb, muscles.png and the measurements the app needs."""
import pickle,json,struct,numpy as np,trimesh,fast_simplification as fs
from scipy.spatial import cKDTree
from PIL import Image
import os;OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/body/')
unit=lambda a:a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)
def glb(path,v,f,n,w,c,uv,fr,BL):
    buf=bytearray();views=[];acc=[]
    def add(a,t,ct,target=None,mm=False,norm=False):
        while len(buf)%4:buf.append(0)
        views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,**({'target':target} if target else {})});buf.extend(a.tobytes())
        acc.append({'bufferView':len(views)-1,'componentType':ct,'count':len(a) if t!='SCALAR' else a.size,'type':t,**({'normalized':True} if norm else {}),**({'min':a.min(0).tolist(),'max':a.max(0).tolist()} if mm else {})});return len(acc)-1
    o=np.argsort(-w,1)[:,:4];ww=np.take_along_axis(w,o,1);ww/=ww.sum(1,keepdims=True)
    w8=np.floor(ww*255).astype(int);w8[:,0]+=255-w8.sum(1);o=np.where(w8>0,o,0)
    at={'POSITION':add(v.astype('<f4'),'VEC3',5126,34962,True),'NORMAL':add(unit(n).astype('<f4'),'VEC3',5126,34962),'JOINTS_0':add(o.astype('u1'),'VEC4',5121,34962),'WEIGHTS_0':add(w8.astype('u1'),'VEC4',5121,34962,norm=True),
        'COLOR_0':add( # the square root keeps dark cloth smooth; the shader squares it
            np.round(np.clip(c**[1/2,1/2,1/2,1],0,1)*255).astype('u1'),'VEC4',5121,34962,norm=True)}
    if uv is not None: at['TEXCOORD_0']=add((uv*[1,-1]+[0,1]).astype('<f4'),'VEC2',5126,34962)
    ix=add(f.astype('<u2' if len(v)<65536 else '<u4').ravel(),'SCALAR',5123 if len(v)<65536 else 5125,34963)
    ib=add(np.stack([np.linalg.inv(fr[b]).T for b in BL]).astype('<f4').reshape(-1,16),'MAT4',5126)
    from scipy.spatial.transform import Rotation as Ro
    nodes=[{'name':'body','children':list(range(1,len(BL)+2))}]+[{'name':b,'translation':fr[b][:3,3].tolist(),'rotation':Ro.from_matrix(fr[b][:3,:3]).as_quat().tolist()} for b in BL]+[{'name':'m_body','mesh':0,'skin':0}]
    g=dict(asset={'version':'2.0','generator':'First Rep body build'},scene=0,scenes=[{'nodes':[0]}],nodes=nodes,meshes=[{'name':'body','primitives':[{'attributes':at,'indices':ix,'material':0}]}],materials=[{'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.85}}],skins=[{'joints':list(range(1,len(BL)+1)),'inverseBindMatrices':ib}],accessors=acc,bufferViews=views,buffers=[{'byteLength':0}])
    while len(buf)%4:buf.append(0)
    g['buffers'][0]['byteLength']=len(buf);js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf));print(path,len(v),len(f),len(buf))
for s in 'mf':
    D=pickle.load(open(f'sculpt_{s}.pkl','rb'));v,f,w,c,uv,n,fr,BL,J=(D[k] for k in('v','f','w','c','uv','n','frames','BL','J'))
    a=v[f];k=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1)>1e-10;f=f[k]
    glb(OUT+f'{"man" if s=="m" else "woman"}.glb',v,f,n,w,c,uv,fr,BL)
    p,i=np.unique(np.round(v,5),axis=0,return_inverse=True);g=i.ravel()[f];g=g[(g[:,0]!=g[:,1])&(g[:,1]!=g[:,2])&(g[:,0]!=g[:,2])]
    lv,lf=fs.simplify(p.astype('f4'),g.astype('i4'),target_count=11000,agg=4);m=trimesh.Trimesh(lv,lf,process=False);_,j=cKDTree(v).query(lv);nn=m.vertex_normals;nn=np.where((np.einsum('ij,ij->i',nn,n[j])<0)[:,None],n[j],nn)
    glb(OUT+f'{"man" if s=="m" else "woman"}_far.glb',lv,lf,nn,w[j],c[j],None,fr,BL)
    d=lambda a,b:float(np.linalg.norm(J[a]-J[b]));ch,ne,he,pe=(fr[b][:3,3] for b in('chest','neck','head','pelvis'));u=unit(ch-pe)
    print(s,dict(thigh=d('hip','knee'),shin=d('knee','ankle'),upperArm=d('shoulder','elbow'),foreArm=d('elbow','wrist'),trunk=float(np.linalg.norm(ch-pe)),hip=abs(J['hip'][2]),shoulder=abs(J['shoulder'][2]),neckUp=ne[1]-ch[1],neckFront=ne[0]-ch[0],headUp=he[1]-ne[1],headFront=he[0]-ne[0],palm=d('wrist','f2'),finger=d('f2','f3'),sole=D['sole'],height=v[:,1].max()))
# ---------- which muscle lies under each point of the skin ----------
import sys;sys.argv=['x','m']
from sculpt import take
M=np.load('muscle.npz');P=M['P'];lab=M['lab'];_,_,_,uv,t=take('body',2);_,q,*_=take('body',2);K=P.shape[1]-1;N=1024
im=np.zeros((N,N,3),np.uint8);lay=np.zeros((N,N,K+1),np.float32)
PM=P.copy()
for A,B in((0,1),):
    for tr in((0,1,2),(0,2,3)):
        U=uv[t[:,tr]]*[1,-1]+[0,1];U=U*N-.5;pp=PM[q[:,tr]]
        for a,pr in zip(U,pp):
            x0,y0=np.floor(a.min(0)-.6).astype(int);x1,y1=np.ceil(a.max(0)+.6).astype(int)
            if x1-x0>60 or y1-y0>60: continue
            X,Y=np.meshgrid(np.arange(max(x0,0),min(x1+1,N)),np.arange(max(y0,0),min(y1+1,N)))
            (ax,ay),(bx,by),(cx,cy)=a;de=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
            if abs(de)<1e-9: continue
            l0=((by-cy)*(X-cx)+(cx-bx)*(Y-cy))/de;l1=((cy-ay)*(X-cx)+(ax-cx)*(Y-cy))/de;l2=1-l0-l1
            k=(l0>-.35)&(l1>-.35)&(l2>-.35)
            if not k.any(): continue
            z=l0[k][:,None]*pr[0]+l1[k][:,None]*pr[1]+l2[k][:,None]*pr[2];lay[Y[k],X[k]]=z
from scipy.ndimage import gaussian_filter
ok=(lay.sum(2)>0).astype(np.float32);den=np.maximum(gaussian_filter(ok,2.2),1e-4) # even out the borders
for c in range(K+1): lay[...,c]=gaussian_filter(lay[...,c],2.2)/den
idm=np.where(ok>0,lay[...,:K].argmax(2),-1);wm=np.where(ok>0,lay[...,:K].sum(2),0);wm=np.clip((wm-.3)/.4,0,1);im[...,0]=np.where(idm>=0,idm+1,0);im[...,1]=(wm*255).astype(np.uint8)
from scipy.ndimage import distance_transform_edt as edt
no=idm<0;ii=edt(no,return_distances=True,return_indices=True);near=no&(ii[0]<4);im[near]=im[ii[1][0][near],ii[1][1][near]]
im[-8:,-8:]=0;Image.fromarray(im).save(OUT+'muscles.png',optimize=True);print([str(x) for x in M['MU']])
