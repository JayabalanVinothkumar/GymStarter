// Unpacks every mesh of anatomy-male.glb into raw/. node dec.mjs <file.glb>
import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import {dequantize} from '@gltf-transform/functions';import {MeshoptDecoder} from 'meshoptimizer';import fs from 'fs';
await MeshoptDecoder.ready;const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const d=await io.read(process.argv[2]);fs.mkdirSync('raw',{recursive:true});
await d.transform(dequantize());
for(const n of d.getRoot().listNodes()){const m=n.getMesh();if(!m)continue;const p=m.listPrimitives()[0],w=n.getWorldMatrix(),a=p.getAttribute('POSITION'),i=p.getIndices();const o=new Float32Array(a.getCount()*3);const v=[];for(let k=0;k<a.getCount();k++){a.getElement(k,v);for(let c=0;c<3;c++)o[k*3+c]=w[c]*v[0]+w[4+c]*v[1]+w[8+c]*v[2]+w[12+c];}
fs.writeFileSync(`raw/${n.getName()}.pos`,Buffer.from(o.buffer));fs.writeFileSync(`raw/${n.getName()}.idx`,Buffer.from(new Uint32Array(i.getArray()).buffer));}
