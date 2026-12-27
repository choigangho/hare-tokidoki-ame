"""GLB helper for the tightly packed accessors of the village rigs."""
import json, struct, numpy as np
from scipy.spatial.transform import Rotation as R
from pathlib import Path
BASE = Path(__file__).resolve().parent
ASSETS = BASE.parents[1] / 'game/assets/animals'
DT = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
SZ = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def pad(b, c=b'\x00'):
    return b + c * (-len(b) % 4)

def chunk(b, k):
    return struct.pack('<I', len(b)) + k + b

def rot(x=0, y=0, z=0):
    return R.from_euler('xyz', [x, y, z], degrees=True).as_quat()

def mul(a, b):
    return (R.from_quat(a) * R.from_quat(b)).as_quat()

class GLB:

    def __init__(self, path=None):
        if path:
            b = Path(path).read_bytes()
            n = struct.unpack_from('<I', b, 12)[0]
            self.d = json.loads(b[20:20 + n])
            self.bin = bytearray(b[28 + n:])
        else:
            self.d = dict(asset={'version': '2.0'}, nodes=[], meshes=[], materials=[], bufferViews=[], accessors=[], scenes=[{'nodes': [0]}], scene=0)
            self.bin = bytearray()
        self.nodes = self.d['nodes']
        self.ids = {v['name']: i for i, v in enumerate(self.nodes)}
        self.original = {a['name']: a for a in self.d.get('animations', [])}
        self.d['animations'] = []
        self.cache = {}
        for mat in self.d['materials']:
            mat.setdefault('pbrMetallicRoughness', {}).update(metallicFactor=0, roughnessFactor=0.76)
            mat['doubleSided'] = True

    def node(self, name, parent=None, pos=(0, 0, 0), **kw):
        n = len(self.nodes)
        self.ids[name] = n
        self.nodes.append(dict(name=name, translation=list(pos), **kw))
        if parent is not None:
            self.nodes[self.ids[parent]].setdefault('children', []).append(n)
        return n

    def read(self, i):
        if i not in self.cache:
            a = self.d['accessors'][i]
            v = self.d['bufferViews'][a['bufferView']]
            k = SZ[a['type']]
            z = np.frombuffer(self.bin, DT[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k).copy()
            if a.get('normalized'):
                z = z.astype('f') / np.iinfo(z.dtype).max
            self.cache[i] = z
        return self.cache[i]

    def add(self, v, typ, ct=5126, limits=False):
        a = np.ascontiguousarray(v, dtype=DT[ct]).reshape(-1, SZ[typ])
        i = len(self.d['bufferViews'])
        self.d['bufferViews'].append(dict(buffer=0, byteOffset=len(self.bin), byteLength=a.nbytes))
        self.bin.extend(pad(a.tobytes()))
        ac = dict(bufferView=i, componentType=ct, count=len(a), type=typ)
        if limits:
            ac.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        self.d['accessors'].append(ac)
        return len(self.d['accessors']) - 1

    def sample(self, clip, t):
        tracks = {}
        for c in clip['channels']:
            s = clip['samplers'][c['sampler']]
            times = self.read(s['input']).ravel()
            val = self.read(s['output']).reshape(len(times), -1)
            u = t * times[-1]
            j = min(len(times) - 1, np.searchsorted(times, u))
            a, b = (val[max(j - 1, 0)], val[j])
            if c['target']['path'] == 'rotation' and a @ b < 0:
                b = -b
            w = (u - times[j - 1]) / (times[j] - times[j - 1]) if j else 0
            v = a + (b - a) * w
            if c['target']['path'] == 'rotation':
                v = v / np.linalg.norm(v)
            tracks[self.nodes[c['target']['node']]['name'], c['target']['path']] = v
        return tracks

    def bake(self, name, fn, duration=2.4, fps=30):
        times = np.linspace(0, duration, round(duration * fps) + 1)
        frames = [fn(t / duration) for t in times]
        tid = self.add(times, 'SCALAR', limits=True)
        clip = dict(name=name, channels=[], samplers=[])
        for k in sorted(set.union(*(set(f) for f in frames))):
            nm, p = k
            default = self.nodes[self.ids[nm]].get(p, [0, 0, 0, 1] if p == 'rotation' else [0, 0, 0])
            vals = np.array([f.get(k, default) for f in frames])
            if p == 'rotation':
                for j in range(1, len(vals)):
                    if vals[j - 1] @ vals[j] < 0:
                        vals[j] *= -1
            oid = self.add(vals, 'SCALAR' if p == 'weights' else 'VEC4' if p == 'rotation' else 'VEC3')
            clip['channels'].append(dict(sampler=len(clip['samplers']), target=dict(node=self.ids[nm], path=p)))
            clip['samplers'].append(dict(input=tid, output=oid))
        self.d['animations'].append(clip)

    def save(self, path):
        self.d['buffers'] = [dict(byteLength=len(self.bin))]
        b = chunk(pad(json.dumps(self.d, separators=(',', ':')).encode(), b' '), b'JSON') + chunk(self.bin, b'BIN\x00')
        Path(path).write_bytes(b'glTF' + struct.pack('<II', 2, len(b) + 12) + b)
