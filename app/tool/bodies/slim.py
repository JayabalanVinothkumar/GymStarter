"""Keeps of trainer.glb what the single-muscle view needs: muscles, bones, head and hands. No outline copies."""
import json,struct,sys
src,dst=sys.argv[1:];b=open(src,'rb').read();jl=struct.unpack('<I',b[12:16])[0];g=json.loads(b[20:20+jl]);bin_=b[28+jl:]
drop={'m_core','m_neck','m_bone'};old=g['nodes'];keep=[i for i,n in enumerate(old) if not n['name'].startswith('i_') and n['name'] not in drop];mp={o:k for k,o in enumerate(keep)}
nodes=[old[i] for i in keep];meshes=[];A=[];V=[];buf=bytearray();am={}
def acc(i):
    if i in am: return am[i]
    a=dict(g['accessors'][i]);v=dict(g['bufferViews'][a['bufferView']]);d=bin_[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
    while len(buf)%4:buf.append(0)
    v['byteOffset']=len(buf);buf.extend(d);V.append(v);a['bufferView']=len(V)-1;A.append(a);am[i]=len(A)-1;return am[i]
for n in nodes:
    if 'children' in n:n['children']=[mp[c] for c in n['children'] if c in mp]
    if 'mesh' in n:
        m=g['meshes'][n['mesh']];p=m['primitives'][0];p['attributes']={k:acc(i) for k,i in p['attributes'].items() if k!='TEXCOORD_0'};p['indices']=acc(p['indices']);p['material']=0
        t=p.pop('targets')[1:];m.pop('weights',None);m.pop('extras',None)
        if t:p['targets']=[{k:acc(i) for k,i in x.items()} for x in t];m['weights']=[0]*len(t);m['extras']={'targetNames':['swell']}
        n['mesh']=len(meshes);meshes.append(m)
for s in g['skins']:s['inverseBindMatrices']=acc(s['inverseBindMatrices']);s['joints']=[mp[j] for j in s['joints']]
g.update(nodes=nodes,meshes=meshes,accessors=A,bufferViews=V,materials=[{'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.8}}])
while len(buf)%4:buf.append(0)
g['buffers']=[{'byteLength':len(buf)}];js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf));print([n['name'] for n in nodes if 'mesh' in n],len(buf))
