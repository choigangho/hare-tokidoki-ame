"""잠자리와 나비. 몸은 마디마다 굵기가 다른 관, 날개는 얇은 판이고 날갯짓은 셰이더(Insect.gdshader)가 한다.

COLOR 는 빛깔, UV 는 날개 위 자리(뿌리 0 → 끝 1, 앞전 0 → 뒷전 1), UV2 = (날개 번호, 관절까지의 거리). 번호 0 은 몸이다."""
import numpy as np
from bird import join, orb, tube
from kite import lin
from sculpt import normals, unit

BREEDS = {
    # 고추좀잠자리: 붉은 가을 잠자리
    'reddragon': dict(kind='dragon', body='b04a34', chest='8a5a3c', eye='7a3a2c', wing='e9dfce', spot='a8503a', size=1.),
    # 밀잠자리: 푸른 잿빛 몸
    'bluedragon': dict(kind='dragon', body='8fa3b5', chest='6d7a80', eye='3f5a5c', wing='dfe6e8', spot='33302c', size=1.2, tip='2b2b30'),
    # 배추흰나비, 남방부전나비, 호랑나비
    'whitefly': dict(kind='butter', size=1., look='white'),
    'bluefly': dict(kind='butter', size=.62, look='blue'),
    'swallowfly': dict(kind='butter', size=1.7, look='tail'),
}


def use(key):
    global KEY, C, LOOK
    KEY, C = key, BREEDS[key]
    LOOK = dict(size=C['size'], kind=C['kind'])


def plate(outline, root, number, tilt, rows=14, cols=9):
    """앞전과 뒷전 곡선 사이를 채운 날개. outline(t) → (앞전 x, 뒷전 x, 옆으로 간 거리)."""
    t = np.linspace(0, 1, rows)
    f, b, z = outline(t)
    s = np.linspace(0, 1, cols)
    side = 1 if number % 2 else -1
    x = f[:, None]+(b-f)[:, None]*s
    y = tilt*z[:, None]+.0012*np.sin(s*np.pi*3)[None]*np.sin(t*np.pi)[:, None]
    V = np.stack([x, np.broadcast_to(y, x.shape), np.broadcast_to(z[:, None], x.shape)*side], -1).reshape(-1, 3)+np.array(root)*[1, 1, side]
    i = (np.arange(rows-1)[:, None]*cols+np.arange(cols-1)).ravel()
    T = np.concatenate([np.stack([i, i+1, i+cols+1], 1), np.stack([i, i+cols+1, i+cols], 1)])
    U = np.stack(np.meshgrid(t, s, indexing='ij'), -1).reshape(-1, 2)
    N = normals(V, T)
    N = np.where(N[:, 1:2] < 0, -N, N)
    return V, N, T, U, np.stack([np.full(len(V), float(number)), np.abs(V[:, 2])], 1)


def curve(points):
    P = np.array(points, float)
    k = np.linspace(0, 1, len(P))
    def f(t):
        # 매끈한 곡선(Catmull-Rom)
        u = np.clip(t, 0, 1)*(len(P)-1)
        i = np.minimum(u.astype(int), len(P)-2)
        w = u-i
        q = [P[np.clip(i+d, 0, len(P)-1)] for d in (-1, 0, 1, 2)]
        return .5*(2*q[1]+(q[2]-q[0])*w+(2*q[0]-5*q[1]+4*q[2]-q[3])*w**2+(3*q[1]-q[0]-3*q[2]+q[3])*w**3)
    return f


def painted(part, hue):
    V, N, T = part
    c = hue(V) if callable(hue) else np.tile(lin(hue), (len(V), 1))
    return V, N, T, np.concatenate([np.clip(c, 0, 1), np.ones((len(V), 1))], 1)


def dragon():
    """몸길이 4 cm 남짓. 가슴이 두툼하고 배는 가늘고 길다."""
    body = []
    x = np.array([.0120, .0095, .0050, .0000, -.0045, -.0075])
    body.append(painted(tube(np.stack([x, .0010-.10*np.abs(x-.003), 0*x], 1), [.0012, .0034, .0044, .0042, .0032, .0016], 14), lambda V: lin(C['chest'])*(1-.35*(np.abs(np.sin(V[:, :1]*620+V[:, 1:2]*300)) < .22))))
    x = np.linspace(-.006, -.0375, 46)
    u = np.linspace(0, 1, 46)
    r = np.interp(u, [0, .08, .25, .6, .85, 1], [.0014, .0021, .0014, .0017, .0014, .0007])*(1+.07*np.abs(np.sin(u*np.pi*8)))
    end = lin(C.get('tip', C['body']))
    def tail(V):
        k = np.clip((-.006-V[:, 0:1])/.0315, 0, 1)
        c = lin(C['body'])*(1-.40*(np.abs(np.sin(k*np.pi*8)) < .16))
        return np.where(k > .80, end, c)*np.where(np.abs(V[:, 2:3]) < .0003, .7, 1)
    body.append(painted(tube(np.stack([x, .0004-.0016*u**2, 0*x], 1), r, 12), tail))
    body.append(painted(orb((.0140, .0010, 0), .0026), C['chest']))
    for sg in (-1, 1):
        body.append(painted(orb((.0145, .0018, .0020*sg), .0029, 12, 16), lambda V: lin(C['eye'])*(.65+.7*np.clip((V[:, 1:2]-.0005)/.004, 0, 1))))
        for i, a in enumerate((.6, .0, -.7)):                               # 앞으로 모은 다리
            p = np.array([.0085-.003*i, -.0026, .0014*sg])
            knee = p+[.0030*a+.0015, -.0022, .0034*sg]
            body.append(painted(tube([p, knee, knee+[.0032*a, -.0038, -.0004*sg]], [.00035, .00028, .00016], 5), '2b2522'))
    wings = []
    fore = dict(f=curve([0, .0010, .0016, .0008, -.0022]), b=curve([-.0014, -.0042, -.0066, -.0074, -.0040]), L=.0300)
    hind = dict(f=curve([0, .0004, .0004, -.0010, -.0040]), b=curve([-.0050, -.0098, -.0100, -.0092, -.0058]), L=.0275)
    for k, (w, at) in enumerate(((fore, (.0072, .0040, .0016)), (hind, (.0022, .0042, .0016)))):
        def outline(t, w=w):
            return w['f'](t), w['b'](t), w['L']*np.sin(t*np.pi/2)**.92
        for side in (0, 1):
            wings.append(plate(outline, at, 1+2*k+side, .05, 22, 7))
    hue = [np.tile(np.append(lin(C['wing']), 1.), (len(w[0]), 1)) for w in wings]
    return body, wings, hue


def butter():
    body = []
    x = np.array([.0085, .0070, .0040, .0005, -.0010, -.0050, -.0110, -.0150])
    r = np.array([.0010, .0018, .0022, .0019, .0014, .0017, .0014, .0005])
    fuzz = {'white': 'b7b2a8', 'blue': '8d8f98', 'tail': '4a4236'}[C['look']]
    body.append(painted(tube(np.stack([x, 0*x-.002*np.clip(-x/.015, 0, 1)**2, 0*x], 1), r, 10), fuzz))
    for sg in (-1, 1):
        body.append(painted(orb((.0082, .0004, .0011*sg), .0010, 6, 8), '1c1817'))
        a = np.array([.0088, .0010, .0005*sg])
        body.append(painted(tube([a, a+[.0050, .0034, .0030*sg], a+[.0088, .0050, .0052*sg]], [.00014, .00012, .00012], 5), '2b2522'))
        body.append(painted(orb(a+[.0092, .0052, .0054*sg], .00038, 5, 6), '2b2522'))
    wings, hue = [], []
    tail = C['look'] == 'tail'
    fore = dict(f=curve([.0010, .0050, .0088, .0108, .0098] if tail else [.0010, .0046, .0076, .0084, .0062]), b=curve([-.0020, -.0052, -.0060, -.0040, .0010]), L=.0235 if tail else .0215)
    hind = dict(f=curve([.0000, .0016, .0010, -.0020, -.0070]), b=curve([-.0070, -.0150, -.0178, -.0168, -.0120]), L=.0160 if tail else .0170)
    for k, (w, at) in enumerate(((fore, (.0036, .0014, .0010)), (hind, (.0010, .0010, .0010)))):
        def outline(t, w=w, k=k):
            f, b = w['f'](t), w['b'](t)
            if tail and k == 1:
                b = b-.0095*np.exp(-((t-.60)/.075)**2)                       # 뒷날개의 꼬리돌기
            return f, b, w['L']*np.sin(t*np.pi/2)
        for side in (0, 1):
            p = plate(outline, at, 1+2*k+side, .10, 40, 22)
            wings.append(p)
            t, s = p[3].T
            if C['look'] == 'white':
                c = np.tile(lin('ece9dc'), (len(t), 1))
                c = np.where((k == 0) & ((t+.25*(1-s) > 1.02))[:, None], lin('55524f'), c)
                for q in ((.62, .45), (.60, .82)) if k == 0 else ((.55, .12),):
                    c = np.where((np.hypot((t-q[0])*1.3, s-q[1]) < .085)[:, None], lin('55524f'), c)
            elif C['look'] == 'blue':
                c = lin('8d9cc4')*(1-.25*s[:, None])
                c = np.where((np.maximum(t, s*.96) > .90)[:, None], lin('4b4a55'), c)
                c = np.where((np.maximum(t, s) > .985)[:, None], lin('e6e3da'), c)
            else:
                rib = np.abs(((t*.55+.45)*np.arctan2(s+.12, t+.25)*4.6) % 1-.5)
                c = np.where((rib > .40)[:, None], lin('2a2622'), lin('e6d79c'))
                c = np.where(((t > .80) & (np.abs(t-.90) > .028))[:, None], lin('2a2622'), c)
                if k == 0:
                    c = np.where(((s < .62) & (t < .80) & ((t*5.2) % 1 < .42))[:, None], lin('2a2622'), c)
                else:
                    c = np.where(((s > .70) & (np.abs(s-.92) > .035))[:, None], lin('2a2622'), c)
                    c = np.where(((s > .74) & (s < .86) & ((t*6) % 1 > .35))[:, None], lin('5f7fa8'), c)
                    c = np.where((np.hypot(t-.12, s-.90) < .10)[:, None], lin('c8663a'), c)
            hue.append(np.concatenate([c, np.ones((len(t), 1))], 1))
    return body, wings, hue


def make(g, out):
    from build import g3
    body, wings, hue = dragon() if C['kind'] == 'dragon' else butter()
    V, N, T, col = join(body)
    zero = np.zeros((len(V), 2))
    meshes = [('Body', V, N, T, col, zero, zero)]
    base, P = 0, [[] for _ in range(6)]
    for (v, n, t, u, u2), c in zip(wings, hue):
        for o, a in zip(P, (v, n, t+base, c, u, u2)):
            o.append(a)
        base += len(v)
    meshes.append(('Wings', *[np.concatenate(o) for o in P]))
    for label, V, N, T, col, u, u2 in meshes:
        a = dict(POSITION=g.acc(g3(V), 'VEC3', 34962, bounds=True), NORMAL=g.acc(g3(N), 'VEC3', 34962), COLOR_0=g.acc(np.round(col*65535).astype('H'), 'VEC4', 34962, norm=True),
                 TEXCOORD_0=g.acc(u.astype('f'), 'VEC2', 34962), TEXCOORD_1=g.acc(u2.astype('f'), 'VEC2', 34962))
        g.j['materials'].append(dict(name=label))
        g.j['meshes'].append(dict(name=label, primitives=[dict(attributes=a, indices=g.acc(T.astype('I').ravel(), 'SCALAR', 34963), material=len(g.j['materials'])-1)]))
        g.j['nodes'].append(dict(name=label, mesh=len(g.j['meshes'])-1))
        print(label, len(V), 'points')
    n = len(g.j['nodes'])
    g.j['nodes'].append(dict(name=KEY, children=list(range(n))))
    g.j['scenes'][0]['nodes'] = [n]
    g.save(out)
