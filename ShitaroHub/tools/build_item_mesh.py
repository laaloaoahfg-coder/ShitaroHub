#!/usr/bin/env python3
"""Build the Roblox v2 mesh from the included GLB.

Requires numpy and fast-simplification. Example:
python3 tools/build_item_mesh.py models/rubber_model_v2.glb models/rubber_item_v1.mesh
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
import fast_simplification

src, dest = map(Path, sys.argv[1:3])
data = src.read_bytes()
size = struct.unpack_from('<I', data, 12)[0]
doc = json.loads(data[20:20 + size])
blob = memoryview(data)[20 + size + 8:]

def accessor(index, dtype, components):
    a = doc['accessors'][index]
    view = doc['bufferViews'][a['bufferView']]
    return np.frombuffer(blob, dtype=dtype, count=a['count'] * components,
                         offset=view.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, components).copy()

primitive = doc['meshes'][0]['primitives'][0]
pos = accessor(primitive['attributes']['POSITION'], '<f4', 3).astype(np.float64)
faces = accessor(primitive['indices'], '<u4', 1).reshape(-1, 3).astype(np.int32)
pos, faces = fast_simplification.simplify(pos, faces, target_count=8000)
# A centred, 2.4-stud model, Y up; the in-game carrier turns it forward.
pos -= (pos.max(axis=0) + pos.min(axis=0)) / 2
pos *= 2.4 / (pos[:, 1].max() - pos[:, 1].min())
tri = pos[faces]
n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
normals = np.zeros_like(pos)
for i in range(3):
    np.add.at(normals, faces[:, i], n)
normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-20)
verts = np.zeros(len(pos), dtype=[('p', '<f4', 3), ('n', '<f4', 3),
    ('uv', '<f4', 2), ('t', 'i1', 4), ('c', 'u1', 4)])
verts['p'], verts['n'], verts['t'], verts['c'] = pos, normals, (0, 0, 127, 127), (255, 255, 255, 255)
output = b'version 2.00\n' + struct.pack('<HBBII', 12, 40, 12, len(pos), len(faces)) + verts.tobytes() + np.asarray(faces, dtype='<u4').tobytes()
dest.write_bytes(output)
print(f'{dest}: {len(pos)} vertices, {len(faces)} faces, {len(output)} bytes')
