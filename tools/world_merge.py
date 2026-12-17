"""Merge every mesh node of a GLB into a single mesh with baked world transforms.
Usage: python world_merge.py <in.glb> <out.glb>
Only keeps POSITION, NORMAL, TEXCOORD_0, TEXCOORD_1, COLOR_0 and indices.
"""
import json, struct, sys, numpy as np

CT = {5120: ('b', 1), 5121: ('B', 1), 5122: ('h', 2), 5123: ('H', 2), 5125: ('I', 4), 5126: ('f', 4)}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT2': 4, 'MAT3': 9, 'MAT4': 16}


def read_glb(path):
    data = open(path, 'rb').read()
    magic, ver, length = struct.unpack('<4sII', data[:12])
    off = 12
    j = None; binc = b''
    while off < length:
        clen, ctype = struct.unpack('<II', data[off:off+8])
        chunk = data[off+8:off+8+clen]
        if ctype == 0x4E4F534A: j = json.loads(chunk)
        elif ctype == 0x004E4942: binc = chunk
        off += 8 + clen
    return j, binc


def acc_array(j, binc, idx):
    a = j['accessors'][idx]
    bv = j['bufferViews'][a['bufferView']]
    fmt, size = CT[a['componentType']]
    n = NC[a['type']]
    count = a['count']
    stride = bv.get('byteStride', size * n)
    base = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    if stride == size * n:
        arr = np.frombuffer(binc, dtype=np.dtype('<' + fmt), count=count * n, offset=base).reshape(count, n).astype(np.float64 if fmt == 'f' else np.int64)
    else:
        rows = []
        for i in range(count):
            rows.append(struct.unpack_from('<' + fmt * n, binc, base + i * stride))
        arr = np.array(rows, dtype=np.float64 if fmt == 'f' else np.int64)
    return arr, fmt


def node_matrix(n):
    if 'matrix' in n:
        return np.array(n['matrix'], dtype=np.float64).reshape(4, 4).T
    m = np.eye(4)
    if 'scale' in n:
        s = n['scale']; m = np.diag([s[0], s[1], s[2], 1.0]) @ m
    if 'rotation' in n:
        x, y, z, w = n['rotation']
        r = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w), 0],
                      [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w), 0],
                      [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y), 0],
                      [0, 0, 0, 1]], dtype=np.float64)
        m = r @ m
    if 'translation' in n:
        t = n['translation']
        tm = np.eye(4); tm[:3, 3] = t
        m = tm @ m
    return m


def merge(inp, outp):
    j, binc = read_glb(inp)
    nodes = j.get('nodes', [])
    scene = j['scenes'][j.get('scene', 0)]
    out_prims = []
    out_bv = []   # list of bytes blobs
    out_acc = []
    out_bvs = []

    def add_accessor(arr, fmt, typ, minmax=False):
        raw = arr.astype('<' + fmt).tobytes()
        # pad to 4 bytes
        pad = (-len(raw)) % 4
        if pad: raw += b'\x00' * pad
        out_bvs.append({'buffer': 0, 'byteOffset': 0, 'byteLength': len(arr.astype('<' + fmt).tobytes())})
        out_bv.append(raw)
        acc = {'bufferView': len(out_bvs) - 1, 'componentType': {v[0]: k for k, v in CT.items()}[fmt], 'count': int(arr.shape[0]), 'type': typ}
        if minmax:
            if arr.ndim == 1:
                acc['min'] = [float(arr.min())]; acc['max'] = [float(arr.max())]
            else:
                acc['min'] = [float(x) for x in arr.min(axis=0)]; acc['max'] = [float(x) for x in arr.max(axis=0)]
        out_acc.append(acc)
        return len(out_acc) - 1

    def visit(ni, parent):
        n = nodes[ni]
        world = parent @ node_matrix(n)
        if 'mesh' in n:
            mesh = j['meshes'][n['mesh']]
            for p in mesh['primitives']:
                pos, _ = acc_array(j, binc, p['attributes']['POSITION'])
                pos_h = np.concatenate([pos, np.ones((pos.shape[0], 1))], axis=1)
                pos_w = (world @ pos_h.T).T[:, :3]
                attrs = {}
                attrs['POSITION'] = add_accessor(pos_w.astype(np.float32), 'f', 'VEC3', True)
                if 'NORMAL' in p['attributes']:
                    nor, _ = acc_array(j, binc, p['attributes']['NORMAL'])
                    nm = np.linalg.inv(world[:3, :3]).T
                    nw = (nm @ nor.T).T
                    ln = np.linalg.norm(nw, axis=1, keepdims=True); ln[ln < 1e-9] = 1.0
                    attrs['NORMAL'] = add_accessor((nw / ln).astype(np.float32), 'f', 'VEC3')
                for key in ('TEXCOORD_0', 'TEXCOORD_1'):
                    if key in p['attributes']:
                        uv, _ = acc_array(j, binc, p['attributes'][key])
                        attrs[key] = add_accessor(uv.astype(np.float32), 'f', 'VEC2')
                if 'COLOR_0' in p['attributes']:
                    col, fmt0 = acc_array(j, binc, p['attributes']['COLOR_0'])
                    if col.shape[1] == 3:
                        col = np.concatenate([col, np.ones((col.shape[0], 1))], axis=1)
                    # normalize floats 0..1
                    if fmt0 == 'f':
                        attrs['COLOR_0'] = add_accessor(col.astype(np.float32), 'f', 'VEC4')
                    else:
                        cmax = 65535.0 if fmt0 == 'H' else 255.0
                        attrs['COLOR_0'] = add_accessor((col / cmax).astype(np.float32), 'f', 'VEC4')
                prim = {'attributes': attrs}
                if 'indices' in p:
                    ind, _ = acc_array(j, binc, p['indices'])
                    prim['indices'] = add_accessor(ind.reshape(-1).astype(np.uint32), 'I', 'SCALAR')
                if 'material' in p:
                    prim['material'] = p['material']
                if 'mode' in p:
                    prim['mode'] = p['mode']
                out_prims.append(prim)
        for c in n.get('children', []):
            visit(c, world)

    for r in scene.get('nodes', []):
        visit(r, np.eye(4))

    # copy images (bufferViews) into new buffer
    images = j.get('images', [])
    new_images = []
    out_json = {k: v for k, v in j.items() if k not in ('meshes', 'nodes', 'scenes', 'scene', 'buffers', 'bufferViews', 'accessors')}
    for im in images:
        if 'bufferView' in im:
            bv = j['bufferViews'][im['bufferView']]
            raw = binc[bv.get('byteOffset', 0): bv.get('byteOffset', 0) + bv['byteLength']]
            pad = (-len(raw)) % 4
            out_bvs.append({'buffer': 0, 'byteOffset': 0, 'byteLength': len(raw)})
            out_bv.append(raw + b'\x00' * pad)
            ni = dict(im)
            ni['bufferView'] = len(out_bvs) - 1
            new_images.append(ni)
        else:
            new_images.append(im)
    # reorder: bufferViews for accessors first, then images is fine since ids already assigned in order
    # fix byteOffsets
    off = 0
    for i, bv in enumerate(out_bvs):
        bv['byteOffset'] = off
        off += len(out_bv[i])
    binout = b''.join(out_bv)
    out_json['accessors'] = out_acc
    out_json['bufferViews'] = out_bvs
    out_json['buffers'] = [{'byteLength': len(binout)}]
    out_json['meshes'] = [{'name': 'merged', 'primitives': out_prims}]
    out_json['nodes'] = [{'name': 'merged', 'mesh': 0}]
    out_json['scenes'] = [{'nodes': [0]}]
    out_json['scene'] = 0
    if new_images:
        out_json['images'] = new_images
    js = json.dumps(out_json, separators=(',', ':')).encode('utf-8')
    js += b' ' * ((-len(js)) % 4)
    binout += b'\x00' * ((-len(binout)) % 4)
    total = 12 + 8 + len(js) + 8 + len(binout)
    with open(outp, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, total))
        f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II', len(binout), 0x004E4942)); f.write(binout)
    print(outp.split('/')[-1].split('\\')[-1], 'prims', len(out_prims))


if __name__ == '__main__':
    merge(sys.argv[1], sys.argv[2])
