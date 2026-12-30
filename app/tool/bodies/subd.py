"""Catmull-Clark subdivision for a quad mesh, with any per-vertex values carried along."""
import numpy as np,scipy.sparse as sp
def matrix(n,q):
    m=len(q);fp=sp.csr_matrix((np.full(m*4,.25),(np.repeat(np.arange(m),4),q.ravel())),shape=(m,n))
    e=np.stack([q,np.roll(q,-1,1)],-1).reshape(-1,2);es=np.sort(e,1);u,inv,cnt=np.unique(es,axis=0,return_inverse=True,return_counts=True);inv=inv.ravel();k=len(u);fi=np.repeat(np.arange(m),4)
    mid=sp.csr_matrix((np.full(k*2,.5),(np.repeat(np.arange(k),2),u.ravel())),shape=(k,n))
    ef=sp.csr_matrix((1/cnt[inv],(inv,fi)),shape=(k,m));bd=cnt==1
    A=sp.diags((~bd)*.5)@(mid+ef@fp)+sp.diags(bd*1.)@mid
    val=np.bincount(u.ravel(),minlength=n).astype(float);vf=np.bincount(q.ravel(),minlength=n).astype(float)
    Fv=sp.csr_matrix((np.ones(m*4),(q.ravel(),np.repeat(np.arange(m),4))),shape=(n,m));Ev=sp.csr_matrix((np.ones(k*2),(u.ravel(),np.repeat(np.arange(k),2))),shape=(n,k))
    iv=1/np.maximum(val,1);ifv=1/np.maximum(vf,1)
    P=sp.diags(iv*ifv)@Fv@fp+sp.diags(2*iv*iv)@Ev@mid+sp.diags((val-3)*iv)
    bv=np.zeros(n,bool);bv[u[bd].ravel()]=True;Eb=Ev@sp.diags(bd*1.);B=sp.diags(np.full(n,.75))+sp.diags(np.full(n,.125))@(sp.csr_matrix((np.ones(bd.sum()*2),(u[bd].ravel(),u[bd][:,::-1].ravel())),shape=(n,n)))
    P=sp.diags((~bv)*1.)@P+sp.diags(bv*1.)@B
    ei=inv.reshape(m,4);a=np.arange(m);nf=np.stack([np.stack([q[:,i],n+ei[:,i],n+k+a,n+ei[:,i-1]],1) for i in range(4)],1).reshape(-1,4)
    return sp.vstack([P,A,fp]).tocsr(),nf
def subdivide(v,q,times=1,*more):
    more=list(more)
    for _ in range(times):
        M,q=matrix(len(v),q);v=M@v;more=[M@x for x in more]
    return (v,q,*more) if more else (v,q)
