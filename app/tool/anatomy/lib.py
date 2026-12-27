"""Reads the unpacked meshes and splits them into loose parts."""
import numpy as np,trimesh,glob,os
def raw(n):
    v=np.fromfile(f'raw/{n}.pos',np.float32).reshape(-1,3).astype(float);f=np.fromfile(f'raw/{n}.idx',np.uint32).reshape(-1,3)
    m=trimesh.Trimesh(v,f,process=False);m.merge_vertices(merge_tex=True,merge_norm=True,digits_vertex=5);return m
def comps(m):
    return trimesh.graph.connected_component_labels(m.face_adjacency,node_count=len(m.faces))
