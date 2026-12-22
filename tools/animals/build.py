"""동물 모형을 게임이 읽는 glb 로 만든다.   python3 tools/animals/build.py [cat bird kite goldfish insect | tabby calico … | sparrow pigeon gull]

한 파일에 살갗, 털 받침(성긴 살갗), 눈, 수염, 뼈대, 동작을 넣는다. 앞은 Godot 규칙대로 -Z.
"""
import importlib
import json
import os
import struct
import sys
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import rig
import sculpt as sc

OUT = HERE.parents[1]/'game/assets/animals'
B = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float)      # 만드는 좌표 → Godot


def quat(R):
    """회전 → (x, y, z, w)."""
    K = np.array([[R[0, 0]-R[1, 1]-R[2, 2], 0, 0, 0], [R[0, 1]+R[1, 0], R[1, 1]-R[0, 0]-R[2, 2], 0, 0],
                  [R[0, 2]+R[2, 0], R[1, 2]+R[2, 1], R[2, 2]-R[0, 0]-R[1, 1], 0],
                  [R[2, 1]-R[1, 2], R[0, 2]-R[2, 0], R[1, 0]-R[0, 1], np.trace(R)]])/3
    return np.linalg.eigh(K)[1][:, -1]


class Glb:
    def __init__(s):
        s.j = dict(asset=dict(version='2.0', generator='tools/animals/build.py'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[],
                   materials=[], skins=[], animations=[], accessors=[], bufferViews=[], buffers=[])
        s.b = b''

    def acc(s, a, kind, target=None, norm=False, bounds=False):
        a = np.ascontiguousarray(a)
        code = {'f': 5126, 'I': 5125, 'H': 5123, 'B': 5121, 'b': 5120, 'h': 5122}[a.dtype.char]
        s.b += b'\0'*(-len(s.b) % 4)
        v = dict(buffer=0, byteOffset=len(s.b), byteLength=a.nbytes)
        if target:
            v['target'] = target
        s.b += a.tobytes()
        s.j['bufferViews'].append(v)
        d = dict(bufferView=len(s.j['bufferViews'])-1, componentType=code, count=len(a), type=kind)
        if norm:
            d['normalized'] = True
        if bounds:
            f = a.reshape(len(a), -1)
            d['min'], d['max'] = f.min(0).tolist(), f.max(0).tolist()
        s.j['accessors'].append(d)
        return len(s.j['accessors'])-1

    def save(s, path):
        s.j = {k: v for k, v in s.j.items() if v != []}
        s.j['buffers'] = [dict(byteLength=len(s.b))]
        js = json.dumps(s.j, ensure_ascii=False, separators=(',', ':')).encode()
        js += b' '*(-len(js) % 4)
        s.b += b'\0'*(-len(s.b) % 4)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(struct.pack('<III', 0x46546C67, 2, 28+len(js)+len(s.b))+struct.pack('<II', len(js), 0x4E4F534A)+js
                         + struct.pack('<II', len(s.b), 0x004E4942)+s.b)
        print(path, round(path.stat().st_size/1e6, 2), 'MB')


def g3(a):
    return (np.asarray(a, float) @ B.T).astype('f')


def attributes(g, V, N, top, w, tangent=None, color=None, uv=None, uv2=None):
    a = dict(POSITION=g.acc(g3(V), 'VEC3', 34962, bounds=True), NORMAL=g.acc(g3(N), 'VEC3', 34962))
    if tangent is not None:
        a['TANGENT'] = g.acc(np.concatenate([g3(tangent), np.ones((len(V), 1), 'f')], 1), 'VEC4', 34962)
    if color is not None:
        a['COLOR_0'] = g.acc(np.round(color*65535).astype('H'), 'VEC4', 34962, norm=True)
    if uv is not None:
        a['TEXCOORD_0'] = g.acc(uv.astype('f'), 'VEC2', 34962)
    if uv2 is not None:
        a['TEXCOORD_1'] = g.acc(uv2.astype('f'), 'VEC2', 34962)
    a['JOINTS_0'] = g.acc(top.astype('B'), 'VEC4', 34962)
    q = np.floor(w*255).astype(int)
    q[np.arange(len(q)), w.argmax(1)] += 255-q.sum(1)
    a['WEIGHTS_0'] = g.acc(q.astype('B'), 'VEC4', 34962, norm=True)
    return a


def solve(animal, p):
    return animal.solve(p) if hasattr(animal, 'solve') else rig.solve(animal, p)


def correctives(animal, s, V, T, N, top, w):
    """크게 접힌 자세에서 살이 꺾이지 않도록, 그 자세로 다시 빚은 살갗과의 차이를 처음 자세로 되돌려 적는다."""
    E = sc.edges_of(T)
    out = {}
    for name, fn in animal.SHAPES.items():
        P = rig.placed(animal, *solve(animal, fn()))
        A, M = rig.deform(V, P, animal.NAMES, top, w)
        d = sc.smooth(sc.settle(s, A, P, steps=12)-A, E, 14)
        d = np.linalg.solve(M+np.eye(3)*1e-3, d[..., None])[..., 0]
        d *= np.minimum(1, .035/np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9))
        out[name] = d
    out.update(animal.extra_shapes(s, V, N, top, w))
    return out


def build(name, breed=None):
    t0 = time.time()
    animal = importlib.import_module(name)
    g = Glb()
    if breed:
        animal.use(breed)
        g.j['asset']['extras'] = animal.LOOK         # 셰이더와 게임이 함께 읽는 값
        name = f'{name}_{breed}'
    if hasattr(animal, 'make'):                      # 뼈대 없이 모양만 있는 것
        return animal.make(g, OUT/f'{name}.glb')
    s = animal.body()
    nodes = g.j['nodes']
    # 뼈
    for b, parent, at in animal.BONES:
        d = np.array(at, float)-(animal.REST[parent] if parent else 0)
        nodes.append(dict(name=b, translation=g3(d).tolist(), children=[]))
        if parent:
            nodes[animal.NAMES.index(parent)]['children'].append(len(nodes)-1)
    for n in nodes:
        if not n['children']:
            del n['children']
    inv = np.tile(np.eye(4), (len(animal.BONES), 1, 1))
    for i, b in enumerate(animal.NAMES):
        inv[i, :3, 3] = -g3(animal.REST[b])
    g.j['skins'].append(dict(joints=list(range(len(nodes))), skeleton=0, inverseBindMatrices=g.acc(inv.transpose(0, 2, 1).astype('f'), 'MAT4')))
    morphed = []

    def mesh(label, prims, targets=None):
        m = dict(name=label, primitives=prims)
        if targets:
            m['weights'] = [0]*len(targets)
            m['extras'] = dict(targetNames=targets)
            morphed.append((len(nodes), targets))
        g.j['meshes'].append(m)
        nodes.append(dict(name=label, mesh=len(g.j['meshes'])-1, skin=0))

    def material(label):
        g.j['materials'].append(dict(name=label))
        return len(g.j['materials'])-1
    shapes = []
    for label, fine in animal.LEVELS:
        V, T = sc.surface(s, *animal.grid(fine))
        N = sc.unit(s.grad(V))
        top, w = sc.skin(s, V, T, animal.NAMES, **getattr(animal, "SKIN", {}))
        color, rim, lay, *home = animal.paint(V, N, top, w)
        home = home[0] if home else V                # 무늬를 계산하는 자리
        a = attributes(g, V, N, top, w, lay, color, home[:, :2], np.stack([home[:, 2], rim], 1))
        d = correctives(animal, s, V, T, N, top, w)
        shapes = list(d)
        targets = [dict(POSITION=g.acc(g3(x), 'VEC3', 34962, bounds=True)) for x in d.values()]
        idx = g.acc(T[:, [0, 2, 1]].astype('I').ravel() if animal.FLIP else T.astype('I').ravel(), 'SCALAR', 34963)
        mesh(label, [dict(attributes=a, indices=idx, material=material(label), targets=targets)], shapes)
        print(label, len(V), 'points', len(T), 'faces', round(time.time()-t0, 1), 's')
    for label, V, N, T, uv, uv2, bone, *tint in animal.extras(s):
        if isinstance(bone, str):                    # 뼈 하나에 통째로 붙은 것
            top = np.zeros((len(V), 4), int)
            top[:, 0] = animal.NAMES.index(bone)
            w = np.tile([1., 0, 0, 0], (len(V), 1))
        else:
            top, w = bone
        a = attributes(g, V, N, top, w, uv=uv, uv2=uv2, color=tint[0] if tint else None)
        prim = dict(attributes=a, indices=g.acc(T.astype('I').ravel(), 'SCALAR', 34963), material=material(label))
        extra = getattr(animal, 'MORPHS', {}).get(label)
        if extra:
            prim['targets'] = [dict(POSITION=g.acc(np.zeros((len(V), 3), 'f'), 'VEC3', 34962, bounds=True)) for _ in extra]
        mesh(label, [prim], extra)
    # 동작
    par = {b[0]: b[1] for b in animal.BONES}
    for clip, (seconds, loop, fn) in animal.CLIPS.items():
        n = max(2, int(round(seconds*animal.FPS))+1)
        ts = np.linspace(0, 1, n)
        rot = np.zeros((n, len(animal.NAMES), 4))
        move = np.zeros((n, 3))
        shape = {x: np.zeros(n) for _, names in morphed for x in names}
        for k, t in enumerate(ts):
            p = fn(t % 1 if loop else t)
            R, J = solve(animal, p)
            for i, b in enumerate(animal.NAMES):
                L = R[par[b]].T @ R[b] if par[b] else R[b]
                q = quat(B @ L @ B.T)
                if k and q @ rot[k-1, i] < 0:
                    q = -q
                rot[k, i] = q
            move[k] = J[animal.MOVER]
            for x in shape:
                shape[x][k] = float(p[x])
        time_acc = g.acc((ts*seconds).astype('f'), 'SCALAR', bounds=True)
        an = dict(name=clip, channels=[], samplers=[])

        def track(node, path, data, kind):
            an['samplers'].append(dict(input=time_acc, output=g.acc(data, kind), interpolation='LINEAR'))
            an['channels'].append(dict(sampler=len(an['samplers'])-1, target=dict(node=node, path=path)))
        for i, b in enumerate(animal.NAMES):
            if b != 'root':
                track(i, 'rotation', rot[:, i].astype('f'), 'VEC4')
        track(animal.NAMES.index(animal.MOVER), 'translation', g3(move), 'VEC3')
        for node, names in morphed:
            track(node, 'weights', np.stack([shape[x] for x in names], 1).astype('f').ravel(), 'SCALAR')
        g.j['animations'].append(an)
    holder = [0]+list(range(len(animal.BONES), len(nodes)))
    nodes.append(dict(name=name, children=holder))
    g.j['scenes'][0]['nodes'] = [len(nodes)-1]
    g.save(OUT/f'{name}.glb')
    print(round(time.time()-t0, 1), 's')


if __name__ == '__main__':
    want = []
    kinds = {b: m for m in ('cat', 'bird', 'insect') for b in importlib.import_module(m).BREEDS}
    for n in sys.argv[1:] or ['cat', 'bird', 'kite', 'goldfish', 'insect']:
        family = [(m, b) for b, m in kinds.items() if m == n]
        want += family or [(kinds.get(n, n), n if n in kinds else None)]
    if len(want) > 1:
        with ProcessPoolExecutor(min(len(want), os.cpu_count() or 1)) as pool:
            for job in [pool.submit(build, *x) for x in want]:
                job.result()
    else:
        build(*want[0])
