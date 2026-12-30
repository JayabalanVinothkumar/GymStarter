"""The sculpted athlete: MakeHuman's base mesh (CC0) shaped by its own targets, dressed and refined here."""
import numpy as np,json
import os
HERE=os.environ.get('MH','mh')+'/' # the MakeHuman files, see README.md
Z=np.load(HERE+'targets.npz',allow_pickle=True)
def load():
    v=[];uv=[];f=[];ft=[];g=[];cur=None
    for l in open(HERE+'base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': uv.append([float(x) for x in p[1:3]])
        elif p[0]=='g': cur=p[1]
        elif p[0]=='f':
            q=[x.split('/') for x in p[1:]];
            if len(q)==3:q.append(q[2])
            f.append([int(x[0])-1 for x in q]);ft.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in q]);g.append(cur)
    return np.array(v),np.array(uv),np.array(f),np.array(ft),np.array(g)
V0,UV,F,FT,G=load()
def apply(v,n,k):
    i=Z['targets/'+n+'.index'];v[i]+=Z['targets/'+n+'.vector']*1e-3*k
def shape(sex):
    v=V0.copy();s={'m':'male','f':'female'}[sex]
    for r in('caucasian','asian','african'): apply(v,f'macrodetails/{r}-{s}-young',1/3)
    T={'m':[('macrodetails/universal-male-young-maxmuscle-averageweight',.85),('macrodetails/universal-male-young-averagemuscle-minweight',.15),('macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions',.8),
            ('stomach/stomach-tone-incr',.9),('torso/torso-muscle-pectoral-incr',.35),('torso/torso-muscle-dorsi-incr',.35),('torso/torso-vshape-incr',.3)],
       'f':[('macrodetails/universal-female-young-maxmuscle-averageweight',.5),('macrodetails/universal-female-young-averagemuscle-averageweight',.35),('macrodetails/universal-female-young-averagemuscle-minweight',.15),('macrodetails/proportions/female-young-maxmuscle-averageweight-idealproportions',.7),
            ('stomach/stomach-tone-incr',.55),('breast/female-young-maxmuscle-averageweight-averagecup-maxfirmness',.7)]}[sex]
    for n,k in T: apply(v,n,k)
    for d in 'lr':
        for n,k in ([('upperarm-muscle-incr',.35),('upperarm-shoulder-muscle-incr',.35),('lowerarm-muscle-incr',.3),('upperleg-muscle-incr',.4),('lowerleg-muscle-incr',.4)] if sex=='m' else [('upperarm-muscle-incr',.1),('upperleg-muscle-incr',.25),('lowerleg-muscle-incr',.15)]): apply(v,f'armslegs/{d}-{n}',k)
    return v*.1
def group(n): # faces of a named part
    return np.where(G==n)[0]
def joint(v,n):
    i=np.unique(F[group('joint-'+n)]);return v[i].mean(0)
if __name__=='__main__':
    import trimesh
    for s in 'mf':
        v=shape(s);print(s,'height',np.ptp(v[np.unique(F[group('body')])][:,1]),{n:joint(v,n).round(3).tolist() for n in('l-upper-leg','l-knee','l-ankle','l-shoulder','l-elbow','l-hand','neck')})
        from subd import subdivide
        parts=[]
        for k,g in enumerate(('body','helper-l-eye','helper-r-eye')):
            q=F[group(g)];u,inv=np.unique(q,return_inverse=True);a,b=v[u],inv.reshape(q.shape);a,b=subdivide(a,b);parts.append(trimesh.Trimesh(a,np.concatenate([b[:,:3],b[:,[0,2,3]]]),process=False))
        trimesh.util.concatenate(parts).export(f'{s}.glb')
