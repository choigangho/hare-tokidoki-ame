"""새 게임의 인물을 빚어 GLB 로 낸다. 뼈대는 UAL1_Standard.glb 와 같아서 그 동작을 그대로 쓴다.
    python3 tools/story/people/make.py [이름 ...]      기본은 모두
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

def folds(p, spots, seed, depth):
    """당겨지는 자리(가운데, 방향, 퍼짐)를 둘러 접힌 주름. 방향은 주름 골이 눕는 쪽이다."""
    out = 0
    for i, (c, along, far, many) in enumerate(spots):
        c = V(*c)
        q = p.copy()
        if c[0] >= 0:
            side = np.sign(p[:, 0])
            q[:, 0] = np.abs(q[:, 0])
            q[:, 1] += .011 * side
        along = V(*along) / np.linalg.norm(along)
        q = q - c
        w = np.exp(-(q * q).sum(1) / (far * far))
        bend = noise(p, .075, seed + i) * 1.7 + noise(p, .03, seed + 9 + i) * .45
        t = (q @ along) / far * many + bend * 1.3
        ridge = 1 - np.abs(((t / 2) % 1) * 2 - 1)
        out = out + w * (step(0, 1, ridge) - .5) * (.65 + .6 * noise(p, .05, seed + 5 + i))
    return out * depth

ARM_FOLDS = [((ELBOW, Y, Z), (1, .35, .1), .09, 3.2), ((ELBOW + .15, Y, Z), (1, -.5, .2), .08, 2.6), ((.20, Y - .04, Z), (.8, .7, 0), .09, 3.5)]
LEG_FOLDS = [((.09, .53, -.02), (.3, 1, .2), .11, 2.8), ((.09, .13, .0), (.25, 1, .3), .10, 3.6), ((.05, .88, .08), (.8, .7, 0), .09, 3.)]

# ---------------------------------------------------------------- 머리
def head(who):
    wide, long, thin = who.get('wide', 1.), who.get('long', 1.), who.get('thin', 0.)
    child = who.get('child', 0.)

    def f(p, lids=True):
        q = (p - HEAD) / V(wide, long, 1.)
        o = q
        q = mirror(q)
        d = egg(q, (0, .034, -.014), (.0755, .083, .096))
        d = join(d, egg(q, (0, -.022, .024), (.0635, .088, .066)), .03)
        jaw = rod(q, (.046 - .004 * child, -.050, .002), (.011, -.097 + .008 * child, .058), .019, .0175)
        d = join(d, jaw, .032)
        d = join(d, egg(q, (0, -.101 + .010 * child, .068 - .004 * child), (.019, .014, .016)), .018)
        d = join(d, egg(q, (.044, -.019, .057), (.020, .014, .019)), .026)
        d = join(d, rod(q, (.010, .021, .0835), (.046, .023, .063), .0085, .0075), .018)
        # 볼이 꺼진 정도
        d = cut(d, egg(q, (.066, -.056, .050), (.017, .030, .024)) + .006 - .004 * thin, .030)
        # 눈구멍과 눈꺼풀
        d = cut(d, egg(q, (.0315, .001, .097), (.0190, .0115, .024)), .014)
        d = join(d, ball(q, (.0315, .000, .0668), .0142), .007)
        # 코
        nose = rod(q, (0, .012, .084), (0, -.030, .104 - .010 * child), .0070, .0085)
        nose = join(nose, egg(q, (0, -.034, .1045 - .010 * child), (.0105, .0092, .0105)), .008)
        nose = join(nose, egg(q, (.0115, -.0375, .0935 - .006 * child), (.0078, .0072, .0100)), .006)
        d = join(d, nose, .011)
        d = cut(d, egg(q, (.0065, -.0445, .0965 - .006 * child), (.0034, .0035, .0055)), .003)
        # 입
        d = join(d, egg(q, (0, -.066, .072), (.028, .019, .019)), .018)
        d = cut(d, rod(q, (0, -.048, .0985), (0, -.0565, .0985), .0032), .005)
        up = join(egg(q, (.006, -.0632, .0885), (.0125, .0042, .0068)), egg(q, (.015, -.0655, .0845), (.0100, .0034, .0062)), .006)
        d = join(d, up, .004)
        d = join(d, egg(q, (0, -.0722, .0868), (.0185, .0050, .0072)), .005)
        d = cut(d, rod(q, (0, -.0676, .0965), (.0245, -.0686, .0820), .0016, .0014), .0035)
        d = cut(d, egg(q, (0, -.082, .094), (.013, .0040, .0060)), .008)
        # 팔자주름과 이마 주름
        old = who.get('old', 0.)
        if old:
            d = cut(d, rod(q, (.0165, -.040, .0935), (.030, -.066, .0785), .0022), .010 * old + .001)
            line = np.abs(((q[:, 1] - .046 - .004 * np.cos(q[:, 0] * 60)) / .012) % 1 - .5) - .5
            d = d - line * .0011 * old * np.exp(-((q[:, 1] - .052) / .014) ** 2) * (q[:, 2] > .05) * (q[:, 0] < .045)
        # 귀
        e = turned(q, (.074, -.008, -.010), 'y', .45)
        e = turned(e, (.074, -.008, -.010), 'x', -.18)
        ear = egg(e, (.079, -.006, -.012), (.0065, .030, .0175))
        ear = cut(ear, egg(e, (.0845, -.004, -.0085), (.0055, .020, .0105)), .004)
        ear = join(ear, egg(e, (.0785, -.032, -.004), (.0050, .0085, .0070)), .005)
        d = join(d, ear, .006)
        # 목
        neck = rod(o, (0, -.052, -.022), (0, -.190, -.050), .050 - .006 * who.get('slim', 0.), .058 - .008 * who.get('slim', 0.))
        neck = join(neck, rod(q, (.052, -.060, -.012), (.014, -.190, .000), .010, .009), .014)
        if not who.get('slim') and not child:
            neck = join(neck, egg(q, (0, -.135, .012), (.009, .012, .010)), .014)
        d = join(d, neck, .016)
        return np.maximum(d, -(p[:, 1] - 1.448))
    return f

def head_parts(who):
    f = head(who)
    v, n, t = mesh(f, (-.105, 1.44, -.125), (.105, 1.815, .150), .0023, .5)
    y = (v[:, 1] - HEAD[1]) / who.get('long', 1.)
    z = v[:, 2] - HEAD[2]
    # 턱 아래는 목뼈와 등뼈로 풀린다.
    down = step(-.075, -.155, y - .5 * np.clip(z, -.03, .06))
    chest = step(-.165, -.215, y)
    w = only(v, {'Head': 1 - down, 'neck_01': down * (1 - chest), 'spine_03': chest})
    # 입 벌리기: 턱을 귀 앞 축으로 돌린다.
    hinge = HEAD + V(0, -.028, .004)
    low = step(-.0672, -.0695, y + .0008) * step(.020, .062, z) + step(-.075, -.095, y) * (1 - step(.020, .062, z)) * step(-.01, .03, z)
    low = low * step(-.175, -.115, y)
    lip = step(-.0668, -.0690, y) * step(.055, .075, z)
    low = np.clip(np.maximum(low, lip * step(-.175, -.115, y)), 0, 1)
    a = .17
    q = v - hinge
    r = np.stack([q[:, 0], q[:, 1] * np.cos(a) - q[:, 2] * np.sin(a), q[:, 1] * np.sin(a) + q[:, 2] * np.cos(a)], 1)
    talk = (r - q) * low[:, None]
    parts = [('face', v, n, t, w, talk, None)]
    # 눈알, 위아래 눈꺼풀. 눈꺼풀은 눈알을 감싼 껍질이고 감기 모양은 위 껍질을 내린 것이다.
    wide, long = who.get('wide', 1.), who.get('long', 1.)
    for side in (-1, 1):
        c = HEAD + V(.0315 * side * wide, 0, .0685)
        e, en, et = globe(.0136, 28, 20)
        parts.append(('eye', e + c, en, et, only(e, {'Head': 1.}), None, None))
        droop = who.get('droop', 0.)
        for up in (1, -1):
            open_, shut = (.14 - droop, -.36) if up > 0 else (-.34, -.34)
            lid, ln, lt = shell(.0146, open_, up)
            shape = lambda ang: lid_place(lid, ang, side, up)
            at, closed = shape(open_), shape(shut)
            nn = at / np.linalg.norm(at, axis=1, keepdims=True)
            parts.append(('lid', at + c, nn, lt if up * 1 > 0 else lt[:, ::-1], only(at, {'Head': 1.}), None, closed - at))
    return parts

def globe(r, u, k):
    a = np.linspace(0, 2 * np.pi, u, endpoint=False)
    b = np.linspace(0, np.pi, k)
    v = np.array([(r * np.sin(y) * np.cos(x), r * np.sin(y) * np.sin(x), r * np.cos(y)) for y in b for x in a], np.float32)
    t = []
    for i in range(k - 1):
        for j in range(u):
            m, n_ = i * u + j, i * u + (j + 1) % u
            t += [(m, m + u, n_), (n_, m + u, n_ + u)]
    return v, v / r, np.array(t, np.uint32)

ROWS, COLS = 7, 25
def shell(r, ang, up):
    v = np.array([(j / (COLS - 1) * 2 - 1, i / (ROWS - 1), r) for i in range(ROWS) for j in range(COLS)], np.float32)
    t = []
    for i in range(ROWS - 1):
        for j in range(COLS - 1):
            a = i * COLS + j
            t += [(a, a + 1, a + COLS), (a + 1, a + COLS + 1, a + COLS)]
    return v, v, np.array(t, np.uint32)

def lid_place(g, edge, side, up):
    """g=(옆 -1..1, 가장자리 0..1, 반지름). edge 는 가운데 눈꺼풀 끝의 각도"""
    x = g[:, 0] * 1.32
    corner = np.abs(g[:, 0]) ** 2.2
    slant = .05 * g[:, 0] * side
    lim = edge * (1 - corner) + (-.12 + slant) * corner
    far = 1.25 if up > 0 else -1.25
    a = lim + (far - lim) * g[:, 1]
    r = g[:, 2] + .0007 * np.exp(-(g[:, 1] / .12) ** 2)
    return np.stack([r * np.sin(x) * np.cos(a), r * np.sin(a) * np.sqrt(np.clip(1 - .55 * np.sin(x) ** 2, 0, 1)), r * np.cos(x) * np.cos(a)], 1).astype(np.float32)

# ---------------------------------------------------------------- 머리카락과 눈썹
def ribbons(roots, normals, flow, length, width, lift, seed, bones='Head', curl=.35, steps=4):
    """뿌리마다 끝이 뾰족한 머리카락 다발을 하나씩 세운다."""
    rng = np.random.default_rng(seed)
    n = len(roots)
    f = flow - (flow * normals).sum(1, keepdims=True) * normals
    f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-6)
    f = f + rng.normal(0, curl, (n, 3)) * .5
    f -= (f * normals).sum(1, keepdims=True) * normals
    f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-6)
    side = np.cross(normals, f)
    L = length * rng.uniform(.7, 1.15, n)
    W = width * rng.uniform(.6, 1.3, n)
    up = lift * rng.uniform(.4, 1.5, n)
    verts, nors, tris = [], [], []
    centre = HEAD + V(0, .02, -.01)
    at = roots - normals * .001
    direction = f * .9 + normals * up[:, None]
    for s in range(steps + 1):
        k = s / steps
        w = W * (1 - k ** 1.7) * .5 + .0001
        verts += [at - side * w[:, None], at + side * w[:, None]]
        out = at - centre
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        nors += [out - side * .35, out + side * .35]
        direction = direction / np.linalg.norm(direction, axis=1, keepdims=True)
        at = at + direction * (L / steps)[:, None]
        direction = direction - out * (.30 + .25 * k) * .9 + V(0, -.12, 0) + rng.normal(0, curl * .22, (n, 3))
    v = np.stack(verts, 1).reshape(-1, 3)
    nn = np.stack(nors, 1).reshape(-1, 3)
    nn /= np.linalg.norm(nn, axis=1, keepdims=True)
    row = (steps + 1) * 2
    base = np.arange(n)[:, None] * row
    for s in range(steps):
        a = s * 2
        tris += [np.concatenate([base + a, base + a + 1, base + a + 2], 1), np.concatenate([base + a + 1, base + a + 3, base + a + 2], 1)]
    t = np.concatenate(tris).astype(np.uint32)
    return v.astype(np.float32), nn.astype(np.float32), t

def hair(who):
    h = who['hair']
    f = head({**who, 'old': 0})
    v, n, t = mesh(f, (-.105, 1.60, -.125), (.105, 1.825, .150), .004, 1.)
    q = (v - HEAD) / V(who.get('wide', 1.), who.get('long', 1.), 1.)
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    # 머리털이 나는 선: 이마, 관자놀이, 구레나룻, 귀 뒤, 목덜미
    a = np.arctan2(x, z)
    line = np.interp(a, [0, .35, .62, .80, 1.02, 1.32, 1.50, 1.75, 2.1, np.pi], np.array([.071, .073, .066, .042, .022, -.028, .010, .026, -.052, -.066]) + np.array([1, 1.2, 1.2, .5, 0, 0, 0, 0, 0, 0]) * h.get('bald', 0.))
    inside = y - line + noise(v, .012, 3) * .005
    ok = inside > 0
    ear = (x > .0745) & (y < .026) & (y > -.05)
    ok &= ~ear
    parts = []
    # 두피를 덮는 얇은 바탕
    keep = ok[t].all(1)
    used = np.unique(t[keep])
    back = np.full(len(v), -1)
    back[used] = np.arange(len(used))
    cap = v[used] + n[used] * (.0012 + .004 * step(0, .02, inside[used]))[:, None]
    parts.append(('hair', cap, n[used], back[t[keep]].astype(np.uint32), only(cap, {'Head': 1.}), None, None))
    rng = np.random.default_rng(h.get('seed', 1))
    tri = t[keep]
    area = np.linalg.norm(np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]), axis=1)
    pick = rng.choice(len(tri), h['count'], p=area / area.sum())
    b = rng.dirichlet((1, 1, 1), h['count']).astype(np.float32)
    p = np.einsum('nk,nkj->nj', b, v[tri[pick]])
    m = np.einsum('nk,nkj->nj', b, n[tri[pick]])
    m /= np.linalg.norm(m, axis=1, keepdims=True)
    g = (p - HEAD)
    part = h.get('part', .03)
    side = np.where(g[:, 0] > part, 1., -1.)
    crown = V(.0, .10, -.055)
    out = g - crown
    front = step(.0, .05, g[:, 2]) * step(.02, .06, g[:, 1])
    flow = np.stack([side * .9 * front + out[:, 0] * 14 * (1 - front), -.55 - .8 * (1 - front), h.get('sweep', .25) * front + out[:, 2] * 9 * (1 - front)], 1)
    low = step(.03, -.05, g[:, 1])
    length = h['length'] * (1 - low * h.get('taper', .65)) * (1 - .25 * front)
    rv, rn, rt = ribbons(p + m * .003, m, flow.astype(np.float32), length, h.get('width', .0042), h.get('lift', .35) * (1 - .6 * low), h.get('seed', 1), curl=h.get('mess', .35), steps=5 if h['length'] > .1 else 4)
    weight = only(rv, {'Head': 1.})
    if h['length'] > .1:
        lowv = step(-.10, -.20, rv[:, 1] - HEAD[1])
        weight = only(rv, {'Head': 1 - .75 * lowv, 'spine_03': .75 * lowv})
        # 긴 머리는 목과 어깨를 파고들지 않게 밀어낸다.
        c = HEAD + V(0, 0, -.015)
        o = rv - c
        r = np.linalg.norm(o[:, [0, 2]], axis=1)
        want = np.where(rv[:, 1] < HEAD[1] - .05, .078, 0)
        grow = np.maximum(want / np.maximum(r, 1e-4), 1)
        rv[:, 0] = c[0] + o[:, 0] * grow
        # 얼굴 앞으로 흘러든 머리는 뺨 옆으로 넘긴다.
        low = step(.02, -.02, rv[:, 1] - HEAD[1])
        rv[:, 0] += np.where(o[:, 2] > .0, np.sign(o[:, 0]) * np.maximum(.078 - np.abs(rv[:, 0]), 0) * low, 0)
        rv[:, 2] = np.where(rv[:, 1] < 1.50, np.minimum(c[2] + o[:, 2] * grow, -.10), c[2] + o[:, 2] * grow)
    parts.append(('hair', rv, rn, rt, weight, None, None))
    # 눈썹
    brow = []
    for s in (-1, 1):
        k = 90
        u = rng.uniform(0, 1, k)
        bx = (.012 + .036 * u)
        by = .0195 + .0065 * np.sin(u * 2.2) - .003 * u + rng.normal(0, .0018, k) * (1 - .5 * u)
        q = np.stack([bx, by, np.full(k, .10)], 1).astype(np.float32) * V(who.get('wide', 1.), who.get('long', 1.), 1) + HEAD
        for _ in range(12):
            q[:, 2] -= f(q)
        nn = np.stack([bx * 9 * 1, np.full(k, .15), np.ones(k)], 1)
        nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        fl = np.stack([.9 - .1 * u, .55 - 1.0 * u, -.3 * np.ones(k)], 1)
        for arr in (q, nn, fl):
            arr[:, 0] *= s
        brow.append(ribbons(q.astype(np.float32), nn.astype(np.float32), fl.astype(np.float32), .0095, .0015, .10, 5 + s, curl=.15, steps=2))
    for a_, b_, c_ in brow:
        parts.append(('hair', a_, b_, c_, only(a_, {'Head': 1.}), None, None))
    return parts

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

def trousers(who):
    low = .062
    slack = who.get('slack', 0.)
    def f(p):
        d = legs(p, .080 + slack, .059 + slack, .054 + slack, .0)
        d = join(d, np.maximum(both(torso(p, .006), p[:, 1] - 1.01), .815 - p[:, 1]), .035)
        d = d + folds(p, LEG_FOLDS, 20, .013 + .004 * who.get('worn', 0))
        # 앞 주름
        q = mirror(p)
        d = d - .004 * np.exp(-((q[:, 0] - .088) / .006) ** 2) * step(.0, .05, p[:, 2]) * step(.80, .60, p[:, 1]) * (1 - who.get('worn', 0) * .8)
        d = np.maximum(d, p[:, 1] - 1.0)
        inner = rod(mirror(p), (FOOT[0], .16, FOOT[2] + .008), (FOOT[0], .0, FOOT[2] + .008), .047)
        d = np.maximum(d, low - p[:, 1] + .010 * step(0, .08, p[:, 2]) * -1)
        return cut(d, inner, .003)
    return garment('trousers', f, (-.24, .03, -.21), (.24, 1.02, .19), .0070)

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

def chest_opening(q, x, width_top, bottom, top=1.50):
    """앞섶이 벌어진 V. 안쪽이면 음수"""
    half = np.interp(q[:, 1], [bottom, top], [0., width_top])
    return np.maximum(q[:, 0] - half, bottom - q[:, 1])

def suit(who):
    belly = who.get('belly', 0.)
    def body(p, g):
        d = join(torso(p, .016 + g, belly), shoulders(p, .012 + g), .045)
        d = join(d, sleeve(p, .068 + g, .056 + g, .044 + g, WRIST - .012), .05)
        return d
    def jacket(p):
        q = mirror(p)
        d = body(p, .004)
        # 아래로 갈수록 살짝 벌어진 자락
        d = d - .012 * step(1.02, .82, p[:, 1]) * (q[:, 0] < .3)
        d = d + folds(p, ARM_FOLDS + [((.10, 1.10, .10), (.5, 1, 0), .10, 3.), ((.10, 1.05, -.10), (.2, 1, 0), .12, 3.)], 40, .010)
        d = np.maximum(d, .80 - p[:, 1] + .02 * step(.10, .0, q[:, 0]) * (p[:, 2] > 0))
        d = np.maximum(d, q[:, 0] - (WRIST - .022))
        d = np.maximum(d, p[:, 1] - np.where(q[:, 0] < .2, 1.545 - .25 * np.maximum(p[:, 2] + .06, 0), 9))
        shell = np.maximum(d, -(d + .009))
        front = p[:, 2] > -.01
        v = chest_opening(q, 0, .078, 1.085, 1.52)
        gap = np.where(front, np.maximum(v, -(p[:, 2] - .0)), 1.)
        shell = cut(shell, gap, .002)
        # 단추 아래로 갈라진 앞자락과 포갠 섶
        split = np.where(front, np.maximum(np.abs(p[:, 0] - .012) - np.interp(p[:, 1], [.80, .98, 1.08], [.030, .0035, .0012]), p[:, 1] - 1.10), 1.)
        shell = cut(shell, split, .002)
        # 깃: 벌어진 V 를 따라 접힌 두 장
        lap = np.interp(p[:, 1], [1.10, 1.30, 1.40, 1.42, 1.50], [.002, .046, .062, .040, .040])
        edge = q[:, 0] - np.interp(p[:, 1], [1.085, 1.52], [0., .078])
        band = np.maximum(np.maximum(-edge - .002, edge - lap), 1.09 - p[:, 1])
        fold = both(np.abs(d - .0050) - .0046, np.where(front, band, 1.), .002)
        shell = np.minimum(shell, np.where((p[:, 1] < 1.525) & front, fold, 1.))
        # 목 뒤로 넘어가는 깃
        ring = stack(p, [(1.40, .082, .080, .080, -.034), (1.50, .074, .072, .070, -.036), (1.60, .066, .062, .060, -.034)])
        collar = both(np.abs(ring - .006) - .0048, np.abs(p[:, 1] - 1.505 + .35 * (p[:, 2] + .06)) - .026, .003)
        return np.minimum(shell, np.where(p[:, 2] < .012, collar, 1.))
    def shirt(p):
        q = mirror(p)
        d = join(torso(p, .006, belly), shoulders(p, .002), .045)
        d = np.maximum(d, 1.075 - p[:, 1])
        d = np.maximum(d, q[:, 0] - .135)
        d = np.maximum(d, p[:, 1] - 1.49)
        ring = stack(p, [(1.40, .072, .070, .070, -.030), (1.50, .0625, .060, .060, -.028), (1.60, .058, .055, .056, -.022)])
        high = 1.532 - .30 * (p[:, 2] + .03)
        band = both(np.abs(ring - .003) - .0032, np.abs(p[:, 1] - high + .018) - .020, .002)
        wing = both(np.abs(ring - .0085 - .10 * (high - p[:, 1])) - .0032, np.maximum(np.abs(p[:, 1] - high + .020 + .55 * np.maximum(.034 - q[:, 0], 0) * -1) - .021, -(q[:, 0] - .004 - .35 * (high - p[:, 1]))), .002)
        d = np.minimum(d, np.minimum(band, np.where(p[:, 2] > -.05, wing, band)))
        cuff = np.maximum(np.abs(rod(q, (WRIST - .08, Y, Z), (WRIST + .004, Y, Z), .0335) ) - .0018, np.maximum(q[:, 0] - WRIST + .004, WRIST - .06 - q[:, 0]))
        return np.minimum(d, cuff)
    def tie(p):
        front = join(torso(p, .006, belly), shoulders(p, .002), .045)
        half = np.interp(p[:, 1], [1.02, 1.05, 1.42, 1.44], [.002, .040, .019, .016])
        x = p[:, 0] - .006 * np.sin((p[:, 1] - 1.45) * 9)
        d = both(np.abs(front - .004) - .003, np.maximum(np.abs(x) - half, np.maximum(1.02 - p[:, 1], p[:, 1] - 1.448)), .003)
        d = np.where(p[:, 2] > .0, d, 1.)
        half = np.interp(p[:, 1], [1.435, 1.475], [.0085, .0165])
        knot = both(np.maximum(np.abs(p[:, 0]) - half, np.abs(p[:, 1] - 1.455) - .017), np.abs(p[:, 2] - .047 - .2 * (1.455 - p[:, 1])) - .012, .008)
        return np.minimum(d, knot)
    tune = lambda v, w: hang(v, w, .98, .75)
    parts = garment('jacket', jacket, (-.75, .77, -.20), (.75, 1.57, .22), .0062, tune)
    parts += garment('shirt', shirt, (-.75, .99, -.17), (.75, 1.56, .18), .0040)
    parts += garment('tie', tie, (-.06, 1.0, .0), (.06, 1.50, .20), .003)
    return parts

def blouson(who):
    """지퍼를 반쯤 연 낡은 점퍼와 안에 받쳐 입은 셔츠"""
    def body(p, g):
        d = join(torso(p, .024 + g), shoulders(p, .016 + g), .05)
        return join(d, sleeve(p, .074 + g, .062 + g, .052 + g, WRIST - .02), .055)
    def jacket(p):
        q = mirror(p)
        d = body(p, .004)
        loose = step(.93, 1.02, p[:, 1]) * step(1.30, 1.05, p[:, 1])
        d = d - .012 * loose * (q[:, 0] < .3)
        cuff = step(WRIST - .075, WRIST - .055, q[:, 0])
        d = d + cuff * .013
        d = d - .010 * np.exp(-((q[:, 0] - WRIST + .095) / .022) ** 2)
        d = d + folds(p, ARM_FOLDS + [((.12, 1.02, .10), (.4, 1, 0), .11, 4.), ((.10, 1.02, -.12), (.2, 1, 0), .13, 4.), ((.11, 1.30, .09), (1, .6, 0), .10, 2.5)], 60, .015)
        rib = step(.925, .91, p[:, 1])
        d = d + rib * .012 - .0014 * rib * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 150)
        d = np.maximum(d, .865 - p[:, 1])
        d = np.maximum(d, q[:, 0] - (WRIST - .018))
        d = np.maximum(d, p[:, 1] - np.where(q[:, 0] < .2, 1.52 - .30 * np.maximum(p[:, 2] + .06, 0), 9))
        shell = np.maximum(d, -(d + .010))
        front = p[:, 2] > -.01
        gap = np.where(front, chest_opening(q, 0, .070, 1.17, 1.52), 1.)
        shell = cut(shell, gap, .003)
        zipline = np.where(front, np.maximum(np.abs(p[:, 0]) - .0022, p[:, 1] - 1.2), 1.)
        shell = cut(shell, np.maximum(zipline, -(d + .004)), .001)
        ring = stack(p, [(1.40, .096, .094, .092, -.034), (1.50, .086, .082, .080, -.038), (1.60, .088, .080, .080, -.040)])
        high = 1.530 - .42 * (p[:, 2] + .06)
        collar = both(np.abs(ring - .008 - .12 * np.maximum(high - p[:, 1], -.02)) - .0042, np.maximum(np.abs(p[:, 1] - high + .012) - .036, np.where(p[:, 2] > 0, .032 - q[:, 0], -1.)), .004)
        return join(shell, collar, .006)
    def shirt(p):
        q = mirror(p)
        d = join(torso(p, .006), shoulders(p, .002), .045)
        d = np.maximum(np.maximum(d, .93 - p[:, 1]), np.maximum(q[:, 0] - .135, p[:, 1] - 1.485))
        ring = stack(p, [(1.40, .070, .070, .070, -.030), (1.50, .0615, .060, .060, -.028), (1.60, .058, .055, .056, -.022)])
        high = 1.505 - .40 * (p[:, 2] + .03)
        return join(d, both(np.abs(ring - .002) - .0035, np.abs(p[:, 1] - high + .010) - .012, .003), .004)
    parts = garment('jacket', jacket, (-.75, .84, -.21), (.75, 1.60, .22), .0062, lambda v, w: hang(v, w, 1.0, .8))
    return parts + garment('shirt', shirt, (-.20, .91, -.17), (.20, 1.54, .18), .0050)

def cardigan(who):
    def f(p):
        q = mirror(p)
        d = join(torso(p, .002), rod(q, (.045, 1.475, -.040), (.160, Y - .004, Z + .004), .042, .046), .045)
        d = join(d, sleeve(p, .050, .045, .037, WRIST - .02), .045)
        d = d + folds(p, ARM_FOLDS, 80, .009)
        d = np.maximum(np.maximum(d, .86 - p[:, 1]), q[:, 0] - WRIST + .02)
        return np.maximum(d, p[:, 1] - np.where(q[:, 0] < .2, 1.50 - .3 * np.maximum(p[:, 2], 0), 9))
    def skirt(p):
        a = np.arctan2(p[:, 0], p[:, 2])
        flare = np.interp(p[:, 1], [.30, .90, 1.0], [.235, .165, .150])
        r = np.sqrt(p[:, 0] ** 2 + ((p[:, 2] + .01) * 1.15) ** 2)
        d = r - flare - .012 * np.cos(a * 11 + noise(p, .3, 5)) * step(.9, .4, p[:, 1])
        return np.maximum(np.maximum(d * .9, .30 - p[:, 1]), p[:, 1] - 1.0)
    return garment('jacket', f, (-.75, .84, -.19), (.75, 1.52, .19), .007) + garment('trousers', skirt, (-.27, .28, -.27), (.27, 1.02, .27), .008)

def bare_legs(who):
    f = lambda p: np.maximum(legs(p, .070, .048, .032, .06), p[:, 1] - .80)
    return garment('skin', f, (-.2, .05, -.17), (.2, .82, .15), .006)

PEOPLE = {
    # 주차장에서 붙잡는 남자. 쉰 살 안팎, 며칠 못 잔 얼굴
    'stranger': dict(old=1., thin=1., long=1.03, droop=.10, worn=1, slack=.006, dress=[blouson, trousers, shoes],
        hair=dict(count=5200, length=.062, mess=.62, lift=.55, sweep=.45, part=.02, bald=.008, seed=4, taper=.45)),
    # 주인공. 서른다섯 안팎의 회사원
    'husband': dict(old=0., thin=.25, wide=1.01, droop=.02, dress=[suit, trousers, shoes],
        hair=dict(count=5200, length=.046, mess=.24, lift=.32, sweep=.15, part=.035, seed=7, taper=.70)),
    # 사진 속 가족
    'mother': dict(slim=1., coarse=1.1, wide=.95, long=.96, dress=[cardigan, bare_legs, shoes], hair=dict(count=2600, length=.115, mess=.12, lift=.12, sweep=.1, part=.01, seed=9, taper=0., width=.010)),
    'child': dict(slim=1., coarse=1.1, child=1., wide=1.03, long=.93, dress=[lambda w: cardigan(w)[:1], trousers, shoes], hair=dict(count=2100, length=.075, mess=.2, lift=.2, sweep=.5, part=.0, seed=11, taper=.2)),
    # 휴가 차림 주인공. 얼굴은 husband 와 같다.
    'father': dict(old=0., thin=.25, wide=1.01, droop=.02, coarse=1., keep=.45, slack=.010, dress=[blouson, trousers, shoes],
        hair=dict(count=1800, length=.046, mess=.24, lift=.32, sweep=.15, part=.035, seed=7, taper=.70)),
    # 사장. 일흔 안팎, 배가 조금 나온 온화한 얼굴
    'boss': dict(old=1., thin=.55, wide=1.035, long=1.02, droop=.09, belly=.030, coarse=1.1, dress=[suit, trousers, shoes],
        hair=dict(count=1500, length=.040, mess=.14, lift=.20, sweep=-.35, part=.045, bald=.022, seed=21, taper=.75)),
    # 리조트 직원
    'staff': dict(old=0., thin=.1, wide=.98, long=1.01, slim=.6, coarse=1.1, dress=[suit, trousers, shoes],
        hair=dict(count=1500, length=.050, mess=.10, lift=.22, sweep=.05, part=-.03, seed=31, taper=.7)),
    # 동네 경찰. 모자는 Person.gd 가 씌운다.
    'officer': dict(old=.6, thin=.0, wide=1.05, long=.99, droop=.04, coarse=1.1, dress=[blouson, trousers, shoes],
        hair=dict(count=1300, length=.030, mess=.15, lift=.25, sweep=.1, part=.03, seed=41, taper=.8)),
    # 회사 사람들: 과장, 부장, 옆자리 동료
    'kacho': dict(old=.45, thin=.7, wide=.96, long=1.03, droop=.05, coarse=1.1, dress=[suit, trousers, shoes],
        hair=dict(count=3000, length=.050, mess=.05, lift=.10, sweep=.05, part=.045, seed=21, taper=.75)),
    'bucho': dict(old=.9, wide=1.07, droop=.14, belly=.07, slack=.010, coarse=1.1, dress=[suit, trousers, shoes],
        hair=dict(count=2200, length=.034, mess=.10, lift=.12, sweep=.05, part=.03, bald=.030, seed=22, taper=.6)),
    'clerk': dict(slim=1., wide=.97, long=.98, coarse=1.1, dress=[cardigan, bare_legs, shoes],
        hair=dict(count=2600, length=.110, mess=.08, lift=.10, sweep=.2, part=-.01, seed=23, taper=0., width=.009)),
}

# ---------------------------------------------------------------- 내보내기
def export(name, parts):
    nodes = json.loads(json.dumps(doc['nodes']))
    out = {'asset': {'version': '2.0', 'generator': 'tools/story/people/make.py'}, 'scene': 0, 'scenes': doc['scenes'], 'nodes': nodes, 'materials': [], 'accessors': [], 'bufferViews': [], 'buffers': []}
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
    # 얼굴만 표정 모양을 갖는다. 나머지는 가볍게 따로 둔다.
    for label, tags in (('body', [x for x in dict.fromkeys(p[0] for p in parts)]), ('face', ['face', 'lid', 'eye'])):
        prims = []
        for tag in tags:
            if (tag in ('face', 'lid', 'eye')) != (label == 'face'): continue
            group = [p for p in parts if p[0] == tag]
            base, vs, ns, ts, ws, talk, blink = 0, [], [], [], [], [], []
            for _, v, n, t, w, a, b in group:
                vs.append(v); ns.append(n); ts.append(t + base); ws.append(w)
                talk.append(np.zeros_like(v) if a is None else a)
                blink.append(np.zeros_like(v) if b is None else b)
                base += len(v)
            v, n, t, w = np.concatenate(vs).astype('f4'), np.concatenate(ns).astype('f4'), np.concatenate(ts).astype('u4'), np.concatenate(ws)
            total += len(t)
            n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            top = np.argsort(-w, 1)[:, :4]
            k = np.take_along_axis(w, top, 1)
            k = np.round(k / k.sum(1, keepdims=True) * 255)
            k[:, 0] += 255 - k.sum(1)
            attr = {'POSITION': put(v, 'VEC3', 34962, True), 'NORMAL': put(n.astype('f4'), 'VEC3', 34962), 'JOINTS_0': put(top.astype('u1'), 'VEC4', 34962), 'WEIGHTS_0': put(k.astype('u1'), 'VEC4', 34962)}
            out['accessors'][attr['WEIGHTS_0']]['normalized'] = True
            one = {'attributes': attr, 'indices': put(t.reshape(-1, 1), 'SCALAR', 34963), 'material': len(out['materials'])}
            if label == 'face':
                one['targets'] = [{'POSITION': put(np.concatenate(x).astype('f4'), 'VEC3', 34962, True)} for x in (talk, blink)]
            out['materials'].append({'name': tag})
            prims.append(one)
            print(f'  {tag}: 점 {len(v)}, 면 {len(t)}')
        out['meshes'].append({'name': label, 'primitives': prims, **({'weights': [0, 0], 'extras': {'targetNames': ['talk', 'blink']}} if label == 'face' else {})})
    # 몸 노드 옆에 얼굴 노드를 하나 더 단다.
    at = next(i for i, x in enumerate(nodes) if 'mesh' in x)
    nodes[at]['name'] = 'Body'
    nodes.append({**nodes[at], 'name': 'Face', 'mesh': 1})
    for x in nodes:
        if at in x.get('children', []): x['children'].append(len(nodes) - 1)
    s = json.loads(json.dumps(skin))
    s['inverseBindMatrices'] = put(read(skin['inverseBindMatrices']).astype('f4'), 'MAT4')
    out['skins'] = [s]
    while len(data) % 4: data.append(0)
    out['buffers'] = [{'byteLength': len(data)}]
    text = json.dumps(out, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f'{name}.glb'
    path.write_bytes(struct.pack('<III', 0x46546c67, 2, 28 + len(text) + len(data)) + struct.pack('<II', len(text), 0x4e4f534a) + text + struct.pack('<II', len(data), 0x004e4942) + bytes(data))
    print(f'{path.name}: 면 {total}, {path.stat().st_size / 1e6:.1f} MB')

if __name__ == '__main__':
    for name in sys.argv[1:] or PEOPLE:
        who = PEOPLE[name]
        KEEP = who.get('keep', .25) if 'coarse' in who else 1.
        COARSE = 1. + (who.get('coarse', 1.) - 1.) * .4
        parts = head_parts(who) + hair(who) + hands(who)
        COARSE = who.get('coarse', 1.)
        for make in who['dress']:
            parts += make(who)
        export(name, parts)
