"""솔개(トビ). 날개를 편 길이 1.58 m, 부리에서 꼬리 끝까지 60 cm. 깃은 한 장씩 만들어 날개뼈에 꽂는다."""
import numpy as np
from sculpt import Sculpt, spaced, unit
from rig import turn, euler

BONES = [('root', None, (0, 0, 0)), ('body', 'root', (0, 0, 0)), ('neck', 'body', (.105, .012, 0)), ('head', 'neck', (.150, .020, 0)),
         ('tail', 'body', (-.135, .004, 0))]
for s, side in ((-1, 'L'), (1, 'R')):
    BONES += [('arm'+side, 'body', (.045, .026, .040*s)), ('forearm'+side, 'arm'+side, (.040, .034, .185*s)),
              ('hand'+side, 'forearm'+side, (.082, .036, .400*s)), ('finger'+side, 'hand'+side, (.050, .036, .540*s))]
NAMES = [b[0] for b in BONES]
REST = {b[0]: np.array(b[2], float) for b in BONES}
MOVER = 'body'
FPS = 20
LEVELS = [('Skin', 1.7)]
FLIP = False
SHAPES = {}


def body():
    s = Sculpt()
    add = s.add
    s.pair = {1: .020, 2: .004}
    add('body', (.030, -.004, 0), radii=(.105, .050, .050), k=.03)
    add('body', (-.075, .000, 0), radii=(.090, .034, .038), k=.04)
    add('body', (.075, .002, 0), radii=(.055, .043, .043), k=.03)
    add('neck', (.095, .010, 0), (.150, .020, 0), .036, .030, k=.03)
    add('head', (.172, .023, 0), radii=(.037, .0325, .0310), k=.018)
    add('head', (.188, .029, 0), radii=(.021, .0185, .0255), k=.014)
    # 부리: 굽은 등과 갈고리 끝
    add('head', (.200, .019, 0), (.2140, .0165, 0), .0090, .0056, k=.006, group=2, squash=(1, 1, .72))
    add('head', (.2130, .0165, 0), (.2195, .0110, 0), .0056, .0024, k=.003, group=2, squash=(1, 1, .70))
    add('head', (.200, .0125, 0), (.2130, .0105, 0), .0058, .0030, k=.002, group=2, squash=(1, 1, .75))
    add('tail', (-.120, .003, 0), (-.175, .004, 0), .026, .010, k=.03)
    for z, side in ((-1, 'L'), (1, 'R')):
        P = lambda x, y, w: np.array([x, y, w*z])
        flat = dict(squash=(1, .62, 1))
        add('arm'+side, P(.052, .024, .030), P(.052, .034, .185), .034, .021, k=.02, group=1, **flat)
        add('forearm'+side, P(.052, .034, .185), P(.090, .036, .400), .021, .0145, k=.014, group=1, **flat)
        add('hand'+side, P(.090, .036, .400), P(.056, .036, .545), .0145, .0060, k=.010, group=1, **flat)
        # 접어 붙인 발
        add('body', P(-.055, -.028, .018), P(-.105, -.030, .020), .012, .0055, k=.012, group=1)
        for i in (-1, 0, 1):
            add('tail', P(-.106, -.0305, .020), P(-.140, -.0285, .020+.007*i), .0042, .0024, k=.002, group=1)
    return s


def grid(f=1.):
    xs = spaced([(-.19, .0055*f), (.12, .0050*f), (.17, .0024*f), (.23, .0021*f)])
    ys = spaced([(-.062, .0042*f), (.0, .0032*f), (.055, .0028*f)])
    zp = spaced([(0, .0024*f), (.030, .0030*f), (.07, .0060*f), (.56, .0070*f)])
    return xs, ys, np.concatenate([-zp[:0:-1], zp])-.0004


def step(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def wing_weights(z, tail=None):
    az, out = np.abs(z), np.zeros((len(z), len(NAMES)))
    c = [step(.030, .070, az), step(.150, .225, az), step(.360, .450, az), step(.50, .60, az)]
    for sg, side in ((-1, 'L'), (1, 'R')):
        m = np.sign(z) == sg
        for i, b in enumerate(('arm', 'forearm', 'hand', 'finger')):
            out[m, NAMES.index(b+side)] = (c[i]*(1-c[i+1]) if i < 3 else c[3])[m]
    out[:, NAMES.index('body')] = 1-out.sum(1)
    top = np.argsort(-out, 1)[:, :4]
    w = np.take_along_axis(out, top, 1)
    return top, w/w.sum(1, keepdims=True)


# 깃 빛깔(색은 선형 값으로 칠한다)
def lin(h):
    c = np.array([int(h[i:i+2], 16)/255 for i in (0, 2, 4)])
    return np.where(c < .04045, c/12.92, ((c+.055)/1.055)**2.4)


UMBER, TAWNY, BUFF, SOOT, SMOKE = map(lin, ('8a7258', 'b3946f', 'dcc49c', '5a4636', 'ece2cf'))


def paint(V, N, top, w):
    x, y, z = V.T
    c = np.tile(UMBER*1.15, (len(V), 1))
    mix = lambda t, k: c+(t-c)*np.clip(k, 0, 1)[:, None]
    c = mix(TAWNY, step(.02, -.03, y)*.55)
    c = mix(BUFF*.95, step(.105, .165, x)*.80)
    c = mix(SOOT, step(.020, .010, np.linalg.norm((V-[.158, .019, 0])*[.55, 1.1, 0], axis=1)+.2*np.maximum(0, .014-np.abs(z)))*.30)   # 귀깃
    near = np.hypot(y-.0155, z)                                         # 부리 한가운데 줄에서 떨어진 거리
    bill = step(.2055, .2085, x)*step(.013, .010, near)
    c = mix(lin('d8b45c'), step(.200, .204, x)*step(.013, .010, near))
    c = mix(SOOT, bill)                                 # 콧등 막
    foot = step(-.024, -.030, y)*step(-.080, -.095, x)
    c = mix(lin('b99a45'), foot)
    F = unit(np.array([-1, 0, 0])-N*(-N[:, :1]))
    kind = np.where(((x > .200) & (near < .012)) | (foot > .5), 0., 1.)
    return np.concatenate([c, kind[:, None]], 1), np.zeros(len(V)), F


def extra_shapes(*a):
    return {}


def solve(p):
    par = {b[0]: b[1] for b in BONES}
    R, J = {'root': np.eye(3)}, {'root': np.zeros(3)}

    def put(b, r):
        q = par[b]
        J[b] = J[q]+R[q]@(REST[b]-REST[q])
        R[b] = R[q]@r
    put('body', euler(p['body']))
    J['body'] = np.array(p['at'], float)
    put('neck', euler(p['neck']))
    put('head', euler(p['head']))
    put('tail', euler((-p['tail'][0], p['tail'][1], p['tail'][2])))
    for sg, side, k in ((-1, 'L', 0), (1, 'R', 1)):
        for b in ('arm', 'forearm', 'hand', 'finger'):
            up, sweep, twist = p[b][k] if np.ndim(p[b]) > 1 else p[b]
            # 들기(+ 위), 뒤로 접기(+), 비틀기(+ 앞전이 위)
            put(b+side, turn((1, 0, 0), -up*sg) @ turn((0, 1, 0), -sweep*sg) @ turn((0, 0, 1), twist))
    return R, J


GLIDE = dict(at=(0, 0, 0), body=(0, 0, 0), neck=(-3, 0, 0), head=(-6, 0, 0), tail=(0, 0, 0),
             arm=(7, 0, 0), forearm=(-2, 2, 0), hand=(-7, 6, 0), finger=(5, 0, 0))


def gliding(t):
    s = lambda n, a=0.: np.sin(2*np.pi*(n*t+a))
    p = dict(GLIDE)
    p['arm'] = [(7+.9*s(1)+.5*s(3, .2), 1.5*s(1, .4), 1.*s(2)), (7+.9*s(1, .1)-.5*s(3, .1), -1.5*s(1, .4), -1.*s(2))]
    p['hand'] = [(-7+1.4*s(2, .1), 6+3*s(1, .4), 1.5*s(2, .1)), (-7+1.4*s(2, .2), 6-3*s(1, .4), -1.5*s(2, .1))]
    p['finger'] = [(6+2.2*s(5), 0, 0), (6+2.2*s(5, .3), 0, 0)]
    p['tail'] = (1.5*s(1, .2), 0, 13*s(1, .1)+4*s(2, .3))           # 꼬리를 비틀어 방향을 잡는다
    p['head'] = (-10+5*s(1, .6), 16*s(1, .7)+6*s(2, .1), 0)
    return p


def flapping(t):
    a = 2*np.pi*t
    p = dict(GLIDE)
    # 내려칠 때는 쭉 펴고, 올릴 때는 손목을 접어 늦게 따라오게 한다
    up = np.cos(a)
    lag = np.cos(a-.95)
    fold = np.clip(np.sin(a-np.pi*.98), 0, 1)
    p['arm'] = (9+27*up, 3*fold, 5*np.sin(a))
    p['forearm'] = (-2+10*lag-9*fold, 6+7*fold, 5*np.sin(a))
    p['hand'] = (-5+15*lag-20*fold, 8+20*fold, -13*np.sin(a-.3))
    p['finger'] = (6+13*np.cos(a-1.45), 0, -8*np.sin(a-.3))
    p['at'] = (0, -.022*np.cos(a-.2), 0)
    p['body'] = (2.5*np.sin(a), 0, 0)
    p['head'] = (-6-2.5*np.sin(a), 0, 0)
    p['tail'] = (3*np.sin(a-.6), 0, 0)
    return p


CLIPS = {'glide': (7., True, gliding), 'flap': (.46, True, flapping)}


def feather(root, tip, wide, lift, tint, ends, seed, side, notch=0., droop=.0, rows=9):
    """깃 한 장. 깃대에서 양쪽으로 얇게 휘고 끝은 둥글다. notch 는 첫째날개깃 바깥쪽의 잘록한 정도."""
    root, tip = np.array(root, float), np.array(tip, float)
    t = np.linspace(0, 1, rows)
    axis = tip-root
    L = np.linalg.norm(axis)
    u = axis/L
    up = np.array([0, 1., 0])
    across = unit(np.cross(up, u))
    w = wide*np.minimum(1, (t/.10+.35))*np.sqrt(np.clip(1-((t-.80)/.2005).clip(0)**2, 0, 1))
    w = w*(1-notch*step(.45, .62, t))
    V, U = [], []
    for c in (-1., -.45, 0., .45, 1.):
        lead = .62 if c < 0 else 1.                       # 바깥 깃판이 더 좁다
        p = root+np.outer(t*L, u)+np.outer(w*c*lead, across)*side
        p += np.outer(lift+.018*L*np.sin(t*np.pi*.9)-droop*t*t-.10*w*abs(c)**2, up)
        V.append(p)
        U.append(np.stack([np.full(rows, c), t], 1))
    V, U = np.concatenate(V), np.concatenate(U)
    i = (np.arange(4)[:, None]*rows+np.arange(rows-1)).ravel()
    T = np.concatenate([np.stack([i, i+1, i+rows+1], 1), np.stack([i, i+rows+1, i+rows], 1)])
    tt = np.tile(t, 5)[:, None]
    C = np.asarray(tint)*(1-tt)+np.asarray(ends)*tt
    return V, T, U, C, np.tile([seed, L], (len(V), 1)), np.full(len(V), root[2])


def extras(s):
    rng = np.random.default_rng(8)
    F, tailF = [], []
    for sg in (-1, 1):
        at = lambda x, y, z: (x, y, z*sg)
        # 첫째날개깃 열 장: 안쪽은 뒤로, 바깥쪽은 옆으로 펼친 손가락
        for i in range(10):
            f = i/9
            r = (.074-.030*f, .036, .405+.140*f)
            ang = np.deg2rad(8+70*f**.92)
            L = [.196, .212, .232, .256, .282, .302, .312, .306, .284, .238][i]
            t = (r[0]-L*np.cos(ang), .036, r[2]+L*np.sin(ang))
            pale = SMOKE*.85 if i < 6 else UMBER
            F.append(feather(at(*r), at(*t), .0225-.0045*f, .0010*i-.004, pale, SOOT, rng.random(), sg, .42*step(.3, .6, f), -.016*f))
        # 둘째날개깃과 셋째깃
        for i in range(15):
            f = i/14
            z = .060+.338*f
            x = np.interp(z, [.06, .185, .40], [.030, .036, .072])
            L = .170+.030*np.sin(f*np.pi)-.008*f
            F.append(feather(at(x, .034, z), at(x-L, .030, z+.006+.020*f), .0205, .0009*(i % 3)-.006, UMBER*.9, SOOT*1.25, rng.random(), sg))
        # 덮깃: 위 석 줄, 아래 두 줄
        for row, (n, L, dx, y0, a, b, under) in enumerate([(17, .105, .004, .0025, UMBER*1.1, TAWNY, 0), (19, .070, .018, .0065, TAWNY, BUFF*.8, 0),
                                                           (21, .045, .030, .0100, UMBER*1.2, TAWNY*1.1, 0),
                                                           (17, .100, .006, -.0095, TAWNY*.8, UMBER, 1), (19, .060, .022, -.0125, TAWNY*1.1, UMBER*1.2, 1)]):
            for i in range(n):
                f = i/(n-1)
                z = .050+.470*f
                x = np.interp(z, [.05, .185, .40, .52], [.030, .036, .072, .048])+dx
                sweep = .004+.42*L*step(.72, 1, f)
                F.append(feather(at(x, .034, z), at(x-L*(1-.35*step(.8, 1, f)), .031, z+sweep), .0170-.002*row*(not under), y0+.0004*(i % 2), a, b, rng.random(), sg, rows=6))
        # 작은날개깃
        for i in range(3):
            F.append(feather(at(.094-.006*i, .038, .400), at(.050-.012*i, .038, .478+.010*i), .0085, .006-.001*i, UMBER, SOOT, rng.random(), sg, rows=6))
    for i in range(12):
        f = (i-5.5)/5.5
        a = np.deg2rad(15*f)
        L = .238+.030*abs(f)**1.5                         # 가운데가 얕게 팬 제비꼴
        r = np.array([-.135, .004, .014*f])
        tailF.append(feather(r, r+np.array([-L*np.cos(a), 0, L*np.sin(a)]), .0165, .0010*(5.5-abs(i-5.5))-.004, UMBER*1.15, TAWNY*.8, rng.random(), 1 if f > 0 else -1))
    for i in range(9):
        f = (i-4)/4
        for y0 in (.010, -.012):
            r = np.array([-.118, .004, .018*f])
            tailF.append(feather(r, r+np.array([-.085, 0, .014*f]), .013, y0-.002*abs(f), UMBER*1.2, TAWNY, rng.random(), 1, rows=6))

    def pack(L):
        base, out = 0, [[], [], [], [], [], []]
        for V, T, U, C, S, z in L:
            for o, a in zip(out, (V, T+base, U, C, S, z)):
                o.append(a)
            base += len(V)
        return [np.concatenate(o) for o in out]
    from sculpt import normals
    V, T, U, C, S, z = pack(F)
    n = len(V)
    V2, T2, U2, C2, S2, _ = pack(tailF)
    top, w = wing_weights(z)
    t2 = np.zeros((len(V2), 4), int)
    t2[:, 0] = NAMES.index('tail')
    V, T, U, C, S = np.concatenate([V, V2]), np.concatenate([T, T2+n]), np.concatenate([U, U2]), np.concatenate([C, C2]), np.concatenate([S, S2])
    N = normals(V, T)
    N = np.where(N[:, 1:2] < 0, -N, N)
    fl = np.cross(V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]])[:, 1] < 0
    T[fl] = T[fl][:, ::-1]
    yield 'Feathers', V, N, T, U, S, (np.concatenate([top, t2]), np.concatenate([w, np.tile([1., 0, 0, 0], (len(t2), 1))])), np.concatenate([np.clip(C, 0, 1), np.ones((len(C), 1))], 1)
    P, N, T, U, base = [], [], [], [], 0
    for sg in (-1, 1):
        th, ph = np.meshgrid(np.linspace(0, np.pi, 9), np.linspace(0, 2*np.pi, 13), indexing='ij')
        d = np.stack([np.sin(th)*np.cos(ph), np.cos(th), np.sin(th)*np.sin(ph)], -1).reshape(-1, 3)
        P.append(np.array([.1870, .0270, .0262*sg])+d*.0088)
        N.append(d)
        ax = unit([.35, 0, sg])
        U.append(np.stack([.5+.5*np.linalg.norm(d-ax*(d@ax)[:, None], axis=1), d@ax*.5+.5], 1))
        i = np.arange(8*13).reshape(8, 13)[:, :-1].ravel()
        T.append(np.concatenate([np.stack([i, i+14, i+13], 1), np.stack([i, i+1, i+14], 1)])+base)
        base += len(d)
    V, N, T = np.concatenate(P), np.concatenate(N), np.concatenate(T)
    if (np.cross(V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]])*N[T[:, 0]]).sum() < 0:
        T = T[:, ::-1]
    yield 'Eyes', V, N, T, np.concatenate(U), None, 'head'
