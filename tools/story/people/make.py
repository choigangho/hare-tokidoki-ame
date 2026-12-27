"""새 게임 인물의 뼈대, 손, 신과 GLB 내보내기. 사람은 cast.py 가 만든다. 뼈대는 UAL1_Standard.glb 와 같아서 그 동작을 그대로 쓴다.

색은 넣지 않고 재질 이름만 단다. 무늬와 주름은 game/story/shared/Person.gd 가 처음 자세의 자리(UV, UV2.x)로 그린다."""
from pathlib import Path
import json, struct, sys
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
from sdf import V, ball, egg, rod, join, cut, both, mirror, turned, step, noise, mesh as fine_mesh

# 레트로 화면에 나올 사람은 성기게 빚고 면을 넷에 하나만 남긴다(1이면 가까이 봐도 되는 굵기).
COARSE = 1.
KEEP = 1.
def mesh(f, low, high, cell, keep=.4):
    return fine_mesh(f, low, high, cell * COARSE, keep * KEEP)

ROOT = Path(__file__).resolve().parents[3]
BASE = ROOT / 'game/assets/characters/body/UAL1_Standard.glb'
OUT = ROOT / 'game/assets/characters/story'

# ---------------------------------------------------------------- 뼈대 읽기
raw = BASE.read_bytes()
size = struct.unpack('<I', raw[12:16])[0]
doc = json.loads(raw[20:20 + size])
blob = raw[28 + size:]

def read(i):
    a = doc['accessors'][i]
    view = doc['bufferViews'][a['bufferView']]
    kind = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a['componentType']]
    wide = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
    at = view.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(blob, kind, a['count'] * wide, at).reshape(a['count'], wide)

skin = doc['skins'][0]
names = [doc['nodes'][j]['name'] for j in skin['joints']]
bind = read(skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
J = {n: np.linalg.inv(m)[:3, 3] for n, m in zip(names, bind)}
ID = {n: i for i, n in enumerate(names)}
ref_p, ref_j, ref_w = [], [], []
for prim in doc['meshes'][0]['primitives']:
    a = prim['attributes']
    ref_p.append(read(a['POSITION']))
    ref_j.append(read(a['JOINTS_0']))
    w = read(a['WEIGHTS_0'])
    ref_w.append(w / 255. if w.dtype == np.uint8 else w / 65535. if w.dtype == np.uint16 else w)
ref_p, ref_j, ref_w = np.concatenate(ref_p), np.concatenate(ref_j), np.concatenate(ref_w)
dense = np.zeros((len(ref_p), len(names)), np.float32)
for k in range(4):
    dense[np.arange(len(ref_p)), ref_j[:, k]] += ref_w[:, k]
from scipy.spatial import cKDTree
tree = cKDTree(ref_p)

def cloth_weights(v, near=24, spread=.03):
    """있던 몸의 무게를 가까운 자리에서 옮긴다. 로봇 관절의 딱딱한 경계는 넓게 섞어 푼다."""
    d, i = tree.query(v, near)
    w = np.exp(-(d - d[:, :1]) / spread)
    w /= w.sum(1, keepdims=True)
    return np.einsum('nk,nkj->nj', w, dense[i])

def only(v, table):
    """이름표의 무게를 그대로 준다. {뼈: 무게(배열이나 수)}"""
    w = np.zeros((len(v), len(names)), np.float32)
    for n, x in table.items():
        w[:, ID[n]] += x
    return w

# ---------------------------------------------------------------- 몸의 자리
Y = float(J['upperarm_l'][1])
Z = float(J['upperarm_l'][2])
WRIST = float(J['hand_l'][0])
ELBOW = float(J['lowerarm_l'][0])
HEAD = V(0, 1.678, .020)          # 두 귀 사이
HIP, KNEE, FOOT = J['thigh_l'], J['calf_l'], J['foot_l']

def stack(p, rows):
    """높이마다 (y, 반폭, 앞 두께, 뒤 두께, 앞뒤 자리)로 쌓은 몸통. 네모에 가까운 둥근 단면"""
    rows = np.array(rows, np.float32)
    y = p[:, 1]
    a, f, b, z = (np.interp(y, rows[:, 0], rows[:, k]) for k in (1, 2, 3, 4))
    q = p[:, 2] - z
    deep = np.where(q > 0, f, b)
    n = 2.35
    k = (np.abs(p[:, 0] / a) ** n + np.abs(q / deep) ** n) ** (1 / n)
    return (k - 1) * np.minimum(a, deep) * .92

def torso(p, grow=0., belly=0.):
    g = grow
    d = stack(p, [
        (.70, .166 + g, .112 + g, .118 + g, -.012), (.86, .172 + g, .118 + g, .130 + g, -.016),
        (.96, .166 + g, .115 + g + belly * .6, .118 + g, -.010), (1.06, .155 + g, .112 + g + belly, .096 + g, -.006),
        (1.18, .162 + g, .116 + g + belly * .7, .098 + g, -.010), (1.30, .176 + g, .122 + g, .108 + g, -.018),
        (1.38, .172 + g, .110 + g, .110 + g, -.026), (1.45, .130 + g, .082 + g, .094 + g, -.032), (1.52, .078 + g, .066 + g, .078 + g, -.034), (1.60, .05 + g, .05 + g, .05 + g, -.02)])
    return d

def shoulders(p, grow=0.):
    q = mirror(p)
    d = rod(q, (.045, 1.485, -.040), (.168, Y + .004, Z + .004), .050 + grow, .053 + grow)
    d = join(d, egg(q, (.09, 1.33, .038), (.085, .070, .050)) - grow, .04)
    return join(d, egg(q, (.10, 1.36, -.095), (.085, .11, .040)) - grow, .04)

def sleeve(p, top, elbow, end, reach):
    q = mirror(p)
    d = rod(q, (.165, Y, Z), (ELBOW, Y - .004, Z - .006), top, elbow)
    d = join(d, rod(q, (ELBOW, Y - .004, Z - .006), (reach, Y, Z), elbow, end), .02)
    return d

def legs(p, thigh, knee, hem, low):
    q = mirror(p)
    a, b, c = HIP, KNEE, FOOT
    d = rod(q, (a[0] - .004, a[1] - .045, a[2] - .010), (b[0], b[1], b[2] + .004), thigh, knee)
    d = join(d, rod(q, (b[0], b[1], b[2] + .004), (c[0], low, c[2] + .006), knee, hem), .02)
    d = join(d, egg(q, (.075, .885, -.075), (.085, .095, .068)), .05)
    # 두 다리는 가랑이 아래에서 떨어진다.
    return cut(d, np.maximum(q[:, 0] - .0045, p[:, 1] - .81), .012)

# ---------------------------------------------------------------- 손
def hands(who):
    parts = []
    slim = who.get('slim', 0.)
    for s, sign in (('l', 1), ('r', -1)):
        P = {n: J[n] for n in names if n.endswith('_' + s)}
        w = P['hand_' + s]
        tubes = []
        for name, r in (('index', .0088), ('middle', .0091), ('ring', .0085), ('pinky', .0074)):
            c = [P[f'{name}_0{k}_{s}'] for k in (1, 2, 3)] + [P[f'{name}_04_leaf_{s}']]
            r *= 1 - .13 * slim
            tubes += [(name, k, c[k], c[k + 1], r * (1.03 - .07 * k), r * (.99 - .08 * k)) for k in range(3)]
        c = [P[f'thumb_0{k}_{s}'] for k in (1, 2, 3)] + [P[f'thumb_04_leaf_{s}']]
        tubes += [('thumb', 0, c[0], c[1], .0150, .0120), ('thumb', 1, c[1], c[2], .0112, .0102), ('thumb', 2, c[2], c[3], .0104, .0082)]
        knuckle = [P[f'{n}_01_{s}'] for n in ('index', 'middle', 'ring', 'pinky')]

        def f(p):
            d = None
            for name in ('index', 'middle', 'ring', 'pinky', 'thumb'):
                one = None
                for nm, k, a, b, ra, rb in tubes:
                    if nm == name:
                        e = rod(p, a, b, ra, rb)
                        # 마디
                        e = join(e, ball(p, b * .97 + a * .03, rb * 1.05), .003)
                        one = e if one is None else join(one, e, .003)
                d = one if d is None else join(d, one, .0025)
            palm = None
            for i, k in enumerate(knuckle):
                root = w + V(sign * .012, 0, (k - w)[2] * .45)
                e = rod(p, root, k, .0145, .0112)
                palm = e if palm is None else join(palm, e, .012)
            palm = join(palm, rod(p, w + V(sign * .015, -.008, .012), c[1], .016, .012), .012)
            fore = rod(p, (w[0] - sign * .10, Y, Z), (w[0] + sign * .004, Y, Z), .029 - .004 * slim, .0225 - .003 * slim)
            palm = join(palm, fore, .02)
            return join(d, palm, .006)
        far = np.stack([P[n] for n in P if P[n][0] * sign > .72])
        lo, hi = far.min(0) - .03, far.max(0) + .03
        if sign > 0: lo[0] = WRIST - .075
        else: hi[0] = -WRIST + .075
        v, n, t = mesh(f, lo, hi, .0026)
        # 뼈 토막까지의 거리로 무게를 준다.
        segs = [(f'{nm}_0{k + 1}_{s}', a, b, ra) for nm, k, a, b, ra, _ in tubes] + [('hand_' + s, w, k * .9 + w * .1, .012) for k in knuckle] + [('hand_' + s, w, c[0], .014), ('lowerarm_' + s, w - V(sign * .2, 0, 0), w - V(sign * .012, 0, 0), .024)]
        W = np.zeros((len(v), len(names)), np.float32)
        D = np.stack([np.maximum(rod(v, a, b, r), -.004) for _, a, b, r in segs], 1)
        e = np.exp(-(D - D.min(1, keepdims=True)) / .0032)
        for i, (nm, *_r) in enumerate(segs):
            W[:, ID[nm]] = np.maximum(W[:, ID[nm]], e[:, i])
        parts.append(('skin', v, n, t, W / W.sum(1, keepdims=True), None, None))
    return parts

# ---------------------------------------------------------------- 옷
def garment(tag, f, low, high, cell=.0065, tune=None):
    v, n, t = mesh(f, low, high, cell, .28)
    w = cloth_weights(v)
    if tune:
        w = tune(v, w)
    return [(tag, v, n, t, w / w.sum(1, keepdims=True), None, None)]

def hang(v, w, top, much):
    """웃옷 자락은 다리를 조금만 따라간다."""
    k = step(top, top - .06, v[:, 1]) * (np.abs(v[:, 0]) < .3)
    for s in 'lr':
        i = ID['thigh_' + s]
        give = w[:, i] * k * much
        w[:, i] -= give
        w[:, ID['pelvis']] += give
    return w

def shoes(who):
    parts = []
    def outline(q):
        # 위에서 본 발. 뒤꿈치 -.105, 코 .185
        z = q[:, 2]
        half = np.interp(z, [-.105, -.09, -.05, .0, .06, .105, .145, .172, .186], [.004, .026, .034, .034, .041, .045, .038, .022, .003])
        mid = np.interp(z, [-.10, .0, .10, .19], [.089, .092, .097, .090])
        return np.abs(q[:, 0] - mid) - half
    def upper(p):
        q = mirror(p)
        top = np.interp(q[:, 2], [-.11, -.08, -.03, .02, .07, .12, .17, .19], [.076, .088, .092, .086, .066, .048, .037, .026])
        flat = both(outline(q) * .9, q[:, 1] - top, .034)
        d = both(flat, .016 - q[:, 1], .004)
        ankle = rod(q, (FOOT[0], .13, FOOT[2] - .004), (FOOT[0], .05, FOOT[2] - .004), .037)
        d = d - .0012 * np.exp(-((q[:, 2] - .108 + .05 * (q[:, 1] - .04)) / .0025) ** 2)
        return cut(d, ankle, .004) if False else join(d, ankle, .008)
    def sole(p):
        q = mirror(p)
        d = both(outline(q) - .0035, np.abs(q[:, 1] - .0105) - .0095, .003)
        arch = rod(q, (.0, -.004, -.018), (.2, -.004, -.018), .012)
        return cut(d, arch, .004)
    for tag, f in (('shoe', upper), ('sole', sole)):
        v, n, t = mesh(f, (-.16, -.004, -.12), (.16, .135, .20), .0040)
        toe = step(.085, .120, v[:, 2])
        up = step(.085, .115, v[:, 1])
        w = np.zeros((len(v), len(names)), np.float32)
        for s, k in (('l', v[:, 0] > 0), ('r', v[:, 0] <= 0)):
            w[k, ID['ball_' + s]] = toe[k]
            w[k, ID['foot_' + s]] = (1 - toe[k]) * (1 - up[k] * .7)
            w[k, ID['calf_' + s]] = (1 - toe[k]) * up[k] * .7
        parts.append((tag, v, n, t, w, None, None))
    return parts

# ---------------------------------------------------------------- 내보내기
def export(name, parts, new=None, *_):
    """new 는 옮긴 뼈 자리. 점마다 처음 자리(UV, UV2.x)와 앞뒤(UV2.y)를 남긴다. 얼굴(face)만 따로 둔다."""
    new = new or J
    nodes = json.loads(json.dumps(doc['nodes']))
    turn = {n: np.linalg.inv(m)[:3, :3] for n, m in zip(names, bind)}
    up = {j: i for i in range(len(nodes)) for j in nodes[i].get('children', [])}
    joint = {j: n for j, n in zip(skin['joints'], names)}
    for j, n in joint.items():
        if up.get(j) in joint:
            q = joint[up[j]]
            nodes[j]['translation'] = (np.linalg.inv(turn[q]) @ (new[n] - new[q])).tolist()
    out = {'asset': {'version': '2.0', 'generator': 'tools/story/people/cast.py'}, 'scene': 0, 'scenes': doc['scenes'], 'nodes': nodes, 'materials': [], 'accessors': [], 'bufferViews': [], 'buffers': []}
    data = bytearray()

    def put(a, kind, target=None, bounds=False):
        while len(data) % 4: data.append(0)
        view = {'buffer': 0, 'byteOffset': len(data), 'byteLength': a.nbytes}
        if target: view['target'] = target
        out['bufferViews'].append(view)
        data.extend(a.tobytes())
        acc = {'bufferView': len(out['bufferViews']) - 1, 'componentType': {np.dtype('f4'): 5126, np.dtype('u4'): 5125, np.dtype('u1'): 5121, np.dtype('u2'): 5123}[a.dtype], 'count': len(a), 'type': kind}
        if bounds: acc['min'], acc['max'] = a.min(0).tolist(), a.max(0).tolist()
        out['accessors'].append(acc)
        return len(out['accessors']) - 1
    out['meshes'] = []
    total = 0
    for label in ('body', 'face'):
        prims = []
        for tag in dict.fromkeys(p[0] for p in parts):
            if (tag == 'face') != (label == 'face'): continue
            group = [p for p in parts if p[0] == tag]
            base, ts = 0, []
            for g in group:
                ts.append(g[3] + base); base += len(g[1])
            v, n, w, at = (np.concatenate([g[k] for g in group]).astype('f4') for k in (1, 2, 4, 5))
            side = np.concatenate([g[6] for g in group]); t = np.concatenate(ts).astype('u2')
            total += len(t)
            top = np.argsort(-w, 1)[:, :4]
            k = np.take_along_axis(w, top, 1)
            k = np.round(k / k.sum(1, keepdims=True) * 255)
            k[:, 0] += 255 - k.sum(1)
            attr = {'POSITION': put(v, 'VEC3', 34962, True), 'NORMAL': put(n, 'VEC3', 34962), 'TEXCOORD_0': put(at[:, :2].copy(), 'VEC2', 34962), 'TEXCOORD_1': put(np.stack([at[:, 2], side], 1).astype('f4'), 'VEC2', 34962),
                'JOINTS_0': put(top.astype('u1'), 'VEC4', 34962), 'WEIGHTS_0': put(k.astype('u1'), 'VEC4', 34962)}
            out['accessors'][attr['WEIGHTS_0']]['normalized'] = True
            prims.append({'attributes': attr, 'indices': put(t.reshape(-1, 1), 'SCALAR', 34963), 'material': len(out['materials'])})
            out['materials'].append({'name': tag})
        out['meshes'].append({'name': label, 'primitives': prims})
    at = next(i for i, x in enumerate(nodes) if 'mesh' in x)
    nodes[at]['name'] = 'Body'
    nodes.append({**nodes[at], 'name': 'Face', 'mesh': 1})
    for x in nodes:
        if at in x.get('children', []): x['children'].append(len(nodes) - 1)
    s = json.loads(json.dumps(skin))
    back = np.stack([np.linalg.inv(np.block([[turn[n], new[n][:, None]], [np.zeros((1, 3)), np.ones((1, 1))]])) for n in names])
    s['inverseBindMatrices'] = put(back.transpose(0, 2, 1).reshape(-1, 16).astype('f4'), 'MAT4')
    out['skins'] = [s]
    while len(data) % 4: data.append(0)
    out['buffers'] = [{'byteLength': len(data)}]
    text = json.dumps(out, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f'{name}.glb'
    path.write_bytes(struct.pack('<III', 0x46546c67, 2, 28 + len(text) + len(data)) + struct.pack('<II', len(text), 0x4e4f534a) + text + struct.pack('<II', len(data), 0x004e4942) + bytes(data))
    print(f'{path.name}: 면 {total}, {path.stat().st_size / 1e6:.2f} MB')
