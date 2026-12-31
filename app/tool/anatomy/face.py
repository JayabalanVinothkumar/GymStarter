"""The head and the hands without skin. The face is MakeHuman's (CC0), its muscles are painted on by hand here:
each has a place, a direction for its fibres, and fades into pale tissue at its edge."""
import os,sys,numpy as np,trimesh,fast_simplification as fs
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def makehuman(): # sculpt.py reads its files when it is imported
    here=os.getcwd();keep=sys.argv;sys.path.insert(0,os.environ.get('BODIES',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../bodies')));sys.argv=['x','m']
    import sculpt;sys.argv=keep;os.chdir(here);return sculpt
def head(eye,scale=1.07):
    """eye: where the middle between the eyes goes. Returns the head, its fibres, how much of it is tendon and its shade."""
    S=makehuman();v,q,w,_,_=S.take('body',1);e=.0286;E=np.array([.1182,1.5813,0])
    x,y=v[:,0],v[:,1]
    k=(y>1.462+.10*np.clip(.055-x,0,.1)+.55*np.clip(.0-x,-.1,.0)*0)&(w[:,S.bi['head']]+w[:,S.bi['neck']]>.5);k&=y>1.462+.55*np.clip(.10-x,0,.055)*.9
    f=S.tri(q[k[q].all(1)]);m=trimesh.Trimesh(v,f,process=False);m.update_faces(np.ones(len(f),bool));m.remove_unreferenced_vertices()
    # leave out the inside of the mouth and nose
    d=np.array([[1,0,0],[.8,.0,.6],[.8,0,-.6],[.8,.6,0],[.8,-.6,0],[0,0,1],[0,0,-1],[0,1,0],[-1,0,0],[.5,-.86,0],[.6,-.5,.6],[.6,-.5,-.6]],float);c=m.triangles_center+m.face_normals*1e-4;s=np.zeros(len(c),int)
    for a in d: a=a/np.linalg.norm(a);g=m.face_normals@a>.05;s[g]+=~m.ray.intersects_any(c[g],np.broadcast_to(a,(g.sum(),3)))
    m.update_faces(s>0);m.remove_unreferenced_vertices();a,b=fs.simplify(m.vertices.astype('f4'),m.faces.astype('i4'),target_count=17000,agg=3);m=trimesh.Trimesh(a,b,process=False);m.merge_vertices()
    v=np.array(m.vertices);x,y,z=v.T;a=np.abs(z)/e;b=(y-E[1])/e;N=len(v);side=sm(1.25,1.75,a)
    M=[] # mask, across, along (metres)
    def band(p,q,r0,r1,k=1.):
        p,q=np.array(p,float),np.array(q,float);l=np.linalg.norm(q-p);t=(q-p)/l;u=(a-p[0])*t[0]+(b-p[1])*t[1];o=(a-p[0])*-t[1]+(b-p[1])*t[0];r=r0+(r1-r0)*np.clip(u/l,0,1)
        M.append((sm(r,r*.55,np.abs(o))*sm(-.12,.1,u)*sm(l+.15,l-.05,u)*k*(x>.06),o*e,u*e))
    def ring(ca,cb,ra,rb,i0,i1,o0,o1): r=np.hypot((a-ca)/ra,(b-cb)/rb);th=np.arctan2((b-cb)/rb,(a-ca)/ra);M.append((sm(i0,i1,r)*sm(o1,o0,r)*(x>.07),r*e*ra,th*e*.8))
    M.append((sm(.55,.95,b)*sm(2.75,2.35,b)*sm(2.05,1.7,a)*sm(.03,.12,a)*(x>.05),a*e,b*e)) # forehead
    ring(1.0,-.02,1.0,.86,.40,.52,.95,1.08) # around the eye
    ring(0,-2.5,1.0,.80,.42,.52,.92,1.10) # around the mouth
    band((.40,.25),(.42,-1.65),.17,.13);band((1.02,-.80),(.62,-2.0),.30,.18);band((1.75,-.95),(.82,-2.15),.13,.11);band((2.15,-1.15),(.98,-2.42),.17,.13)
    band((1.0,-2.62),(1.12,-3.75),.14,.30);band((.45,-3.0),(.62,-3.85),.22,.26);band((.13,-3.15),(.2,-3.75),.12,.12)
    M.append((sm(.42,.30,np.abs(b+.95))*sm(.62,.5,a)*sm(.02,.10,a)*.85*(x>.1),b*e,a*e)) # across the nose
    # side of the head, seen in x and y
    px,py=.070,1.553;r=np.hypot(x-px,y-py);th=np.arctan2(x-px,y-py);M.append((side*sm(.008,.018,y-1.560)*sm(.083,.074,r)*sm(1.12,.98,th)*sm(-1.55,-1.4,th),th*.055,r)) # temple
    t=(y-1.4905)/(1.552-1.4905);xc=.064+.030*t;M.append((sm(1.2,1.5,a)*sm(.0,.10,t)*sm(1.0,.90,t)*sm(.0215,.0165,np.abs(x-xc)),x-xc,y)) # jaw
    M.append((sm(-.022,-.036,x)*sm(1.545,1.558,y)*sm(1.612,1.598,y),z,y));M.append((sm(1.474,1.468,y)+sm(.0,-.02,x)*sm(1.545,1.53,y),z,x)) # back of the head, under the jaw
    W=np.stack([k[0] for k in M]);i=W.argmax(0);o=np.arange(N);g=np.clip(W[i,o],0,1);U=np.stack([np.stack([k[1],k[2]],1) for k in M])[i,o]
    ear=sm(.0700,.0735,np.abs(z))*(x<.066)*(x>.004)*(y<1.627)*(y>1.53);g=g*(1-ear)
    cheek=sm(2.2,1.6,a)*sm(.6,.9,a)*sm(-.9,-1.4,b)*sm(-3.4,-2.9,b)*(x>.07)*(g<.35)
    shade=1-.55*np.exp(-((g-.45)/.22)**2)-.45*cheek;red=np.maximum(g,cheek*.95)
    lips=sm(.50,.40,np.hypot(a/1.0,(b+2.5)/.80))*(x>.12);red=np.maximum(red,lips*.75)
    v=v+np.array(m.vertex_normals)*(.0014*g)[:,None]
    # x forward, y up becomes the anatomy's own axes: the left side at +x, forward +z
    o=(v-E)*scale;p=np.stack([-o[:,2],o[:,1],o[:,0]],1)+eye;m=trimesh.Trimesh(p,m.faces,process=False)
    return m,U*scale,1-red,shade
def hand(m,wrist,arm,across,palm):
    """Colours a hand: tendons run from the wrist to the fingers, with red between them and on both balls of the palm."""
    m=m.subdivide_loop(1);v=np.array(m.vertices);d=(v-wrist)@arm;h=v-wrist-d[:,None]*arm;s=h@across;n=np.array(m.vertex_normals);inside=sm(-.2,.3,n@palm)
    row=s[(d>.118)&(d<.128)];c=np.quantile(row,[.1,.37,.63,.9])
    for _ in range(20): j=np.abs(row[:,None]-c).argmin(1);c=np.array([row[j==k].mean() for k in range(4)])
    t=np.clip((d-.0)/.095,0,1);root=c.mean()+(c-c.mean())*.38;line=root[None]+(c-root)[None]*t[:,None];gap=np.abs(s[:,None]-line).min(1)
    back=sm(.0045,.0022,gap);palmar=sm(.018,.010,np.abs(s-c.mean()))*sm(.0,.03,d)
    ten=back*(1-inside)+palmar*inside;ten=np.maximum(ten,sm(.078,.098,d)*.88);thumb=sm(.034,.044,s);ten=np.where(d<.098,np.maximum(ten*(1-thumb),thumb*sm(.050,.078,d)*.9),ten)
    ten=np.maximum(ten,sm(.012,-.004,d)*.9)
    uv=np.stack([s-line[np.arange(len(v)),np.abs(s[:,None]-line).argmin(1)],d],1)
    # pale knuckles and nails
    return m,uv,ten,1-.35*np.exp(-((ten-.5)/.25)**2)
def eyeball(centre,r,look,up,n=20):
    """A ball whose picture is the iris in the middle, 1 at 72 degrees from the look."""
    look=look/np.linalg.norm(look);s=np.cross(up,look);s/=np.linalg.norm(s);u=np.cross(look,s);V=[];U=[];F=[]
    T=np.radians(np.concatenate([np.linspace(0,34,8),np.linspace(40,115,9)]))
    for i,t in enumerate(T):
        for j in range(n+1):
            p=2*np.pi*j/n;k=t/np.radians(72)*.5;bulge=1+.035*np.clip(1-(t/np.radians(32))**2,0,1)
            V.append(centre+r*bulge*(look*np.cos(t)+(s*np.cos(p)+u*np.sin(p))*np.sin(t)));U.append([.5+k*np.cos(p),.5-k*np.sin(p)])
    for i in range(len(T)-1):
        for j in range(n): a,b,c,d=i*(n+1)+j,i*(n+1)+j+1,(i+1)*(n+1)+j+1,(i+1)*(n+1)+j;F+=[[a,d,c],[a,c,b]]
    return trimesh.Trimesh(np.array(V),np.array(F),process=False),np.array(U)
