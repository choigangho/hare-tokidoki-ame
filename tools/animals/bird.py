"""동네 새 여섯 종류: 참새, 비둘기, 갈매기(괭이갈매기), 동박새, 할미새(백할미새), 제비. 통통한 몸 하나에 접은 날개와 편 날개를 따로 달아 번갈아 보인다.

모두 비둘기만 한 크기로 빚고 게임에서 size 로 줄이거나 키운다. 땅은 y = 0, 몸은 다리뿌리(hip)를 중심으로 기운다."""
import numpy as np
from kite import feather, lin, step
from rig import euler, turn
from sculpt import Sculpt, normals, spaced, surface, unit

BASE = dict(size=1., hip=.062, belly=(.085, .068, .066), mid=(.004, .036), chest=(.045, .030, .054), head=(.086, .088), skull=(.053, .050, .050),
            beak=(.027, .0130, .004), tail=.085, fan=9., pitch=26., span=.18, chord=.080, leg=.0036, eye=.0098, gaze=(.52, .12), tail_wide=.0125, fork=0., bob=7.,
            down=.0085, wing_long=1.12, act='sparrow', beat=.085, stride=.30, flap=52)
BREEDS = {
    # 참새: 공처럼 둥글고 목이 없다
    'sparrow': dict(size=.52, beak=(.026, .0150, .004)),
    # 비둘기: 가슴이 나오고 머리가 작다
    'pigeon': dict(size=1.05, hip=.060, belly=(.112, .066, .064), mid=(-.012, .040), chest=(.058, .046, .058), head=(.112, .132), skull=(.040, .036, .035),
                   beak=(.024, .0078, .0036), tail=.120, fan=8., pitch=14., span=.30, chord=.115, leg=.0044, eye=.0078, gaze=(.44, .16),
                   tail_wide=.0170, down=.0055, wing_long=1.16, act='pigeon', beat=.17, stride=.62, flap=46),
    # 갈매기: 길고 매끈하며 날개 끝이 꼬리 너머로 나온다
    'gull': dict(size=1.35, hip=.074, belly=(.118, .058, .056), mid=(-.012, .036), chest=(.056, .038, .049), head=(.116, .108), skull=(.045, .040, .038),
                 beak=(.040, .0095, .0050), tail=.090, fan=8., pitch=8., span=.46, chord=.092, leg=.0040, eye=.0082, gaze=(.46, .20),
                 tail_wide=.0160, down=.0050, wing_long=1.42, act='gull', beat=.42, stride=.72, flap=30),
    # 동박새: 눈에 흰 테를 두른 작은 연둣빛 새
    'whiteeye': dict(size=.42, belly=(.082, .062, .060), head=(.082, .084), skull=(.049, .047, .047), beak=(.030, .0078, .0024), tail=.080, pitch=22., eye=.0100, down=.0090),
    # 할미새: 날씬하고 긴 꼬리를 쉴 새 없이 까딱인다
    'wagtail': dict(size=.60, hip=.072, belly=(.092, .054, .052), mid=(-.002, .032), chest=(.050, .032, .047), head=(.092, .086), skull=(.043, .040, .040), beak=(.027, .0068, .0024),
                    tail=.150, tail_wide=.0105, fan=4., pitch=12., span=.20, chord=.078, leg=.0030, eye=.0082, bob=26., down=.0065, wing_long=1.12, act='wagtail', beat=.10, stride=.26, flap=50),
    # 제비: 낫처럼 긴 날개와 갈라진 꼬리
    'swallow': dict(size=.54, hip=.044, belly=(.094, .054, .054), mid=(-.006, .032), chest=(.050, .024, .050), head=(.094, .074), skull=(.045, .040, .042), beak=(.022, .0100, .0026),
                    tail=.100, tail_wide=.0105, fan=11., fork=1., pitch=18., span=.27, chord=.070, leg=.0028, eye=.0084, down=.0055, wing_long=1.62, act='sparrow', beat=.13, stride=.30, flap=44),
}
MOVER = 'all'
FPS = 20
LEVELS = [('Skin', 1.), ('Down', 2.1)]             # Down 은 솜털 막의 받침이자 멀리서 보이는 몸
SKIN = dict(reach=.012, rounds=12)
FLIP = False
SHAPES = {}


def use(key):
    global KEY, C, BONES, NAMES, REST, LOOK, MID, HEAD, SHOULDER
    KEY, C = key, {**BASE, **BREEDS[key]}
    h = C['hip']
    MID = np.array([C['mid'][0], h+C['mid'][1], 0])
    HEAD = np.array([C['head'][0], h+C['head'][1], 0])
    r = np.array(C['belly'])
    SHOULDER = MID+[r[0]*.45, r[1]*.48, r[2]*.62]
    neck = MID+[r[0]*.55, r[1]*.45, 0]
    BONES = [('root', None, (0, 0, 0)), ('all', 'root', (0, 0, 0)), ('body', 'all', (0, h, 0)), ('neck', 'body', neck),
             ('head', 'neck', HEAD-[C['skull'][0]*.35, C['skull'][1]*.45, 0]), ('tail', 'body', MID-[r[0]*.86, 0, 0])]
    for s, side in ((-1, 'L'), (1, 'R')):
        BONES += [('wing'+side, 'body', SHOULDER*[1, 1, s]), ('hand'+side, 'wing'+side, SHOULDER*[1, 1, s]+[.012, 0, C['span']*.42*s]),
                  ('leg'+side, 'all', (0, h, .024*s))]
    NAMES = [b[0] for b in BONES]
    REST = {b[0]: np.array(b[2], float) for b in BONES}
    LOOK = dict(size=C['size'], stride=C['stride'], down=C['down'])
    clips()
    reach()


def body():
    s = Sculpt()
    r = np.array(C['belly'])
    s.add('body', MID, radii=r, k=.02)
    c = C['chest']
    s.add('body', MID+[c[0], c[1]*.12, 0], radii=(c[2]*1.06, c[2], c[2]*.98), k=.035)
    s.add('neck', MID+[r[0]*.50, r[1]*.42, 0], HEAD-[C['skull'][0]*.18, C['skull'][1]*.25, 0], c[2]*.80, C['skull'][2]*.86, k=.03)
    s.add('head', HEAD, radii=C['skull'], k=.02)
    s.add('head', HEAD+[C['skull'][0]*.35, -C['skull'][1]*.22, 0], radii=np.array(C['skull'])*[.62, .62, .74], k=.02)     # 볼
    s.add('tail', MID-[r[0]*.70, -.004, 0], MID-[r[0]*1.18, -.004, 0], r[1]*.42, r[1]*.16, k=.03, squash=(1, .7, 1))
    for z in (-1, 1):                                                       # 솜바지 같은 허벅지
        s.add('body', (-.002, C['hip']+.006, .025*z), (.000, C['hip']-.012, .024*z), .019, .0075, k=.018)
    L, a, b = C['beak']
    root = HEAD+[C['skull'][0]*.84, -C['skull'][1]*.16, 0]
    s.pair = {1: .003}
    s.add('head', root, root+[L, -L*.16, 0], a, b*.62, k=.002, group=1, squash=(1, .86, .80))
    return s


def grid(f=1.):
    r, H, K = C['belly'], HEAD, C['skull']
    xs = spaced([(MID[0]-r[0]*1.5, .0050*f), (MID[0]+r[0]*.5, .0046*f), (H[0]-K[0]*.4, .0028*f), (H[0]+K[0]*.8, .0022*f), (H[0]+K[0]+C['beak'][0]+.012, .0022*f)])
    ys = spaced([(C['hip']-.028, .0040*f), (MID[1], .0054*f), (H[1]-K[1], .0032*f), (H[1]+K[1]+.010, .0026*f)])
    zp = spaced([(0, .0026*f), (.03, .0030*f), (max(r[2], C['chest'][2])+.012, .0052*f)])
    return xs, ys, np.concatenate([-zp[:0:-1], zp])-.0004


# ---------------------------------------------------------------- 빛깔
def blend(c, t, k):
    return c+(np.asarray(t)-c)*np.clip(k, 0, 1)[:, None]


def ball(q, at, r, soft=.12):
    return step(r+soft, r-soft, np.linalg.norm(q-np.array(at), axis=1))


def bill_mask(V):
    """부리 덩어리에 속한 정도. 얼굴 살갗은 빼고 튀어나온 부리만 고른다."""
    L, a, b = C['beak']
    root = HEAD+[C['skull'][0]*.84, -C['skull'][1]*.16, 0]
    end = root+[L, -L*.16, 0]
    u = end-root
    t = np.clip((V-root)@u/(u@u), 0, 1)
    d = np.linalg.norm((V-root-t[:, None]*u)*[1, 1.12, 1.2], axis=1)-(a+(b*.62-a)*t)
    k = np.linalg.norm((V-HEAD)/C['skull'], axis=1)
    return step(.0016, .0004, d)*step(1.000, 1.035, k), (V[:, 0]-root[0])/L


def paint(V, N, top, w):
    q = (V-MID)/C['belly']
    k = (V-HEAD)/C['skull']
    k[:, 2] = np.abs(k[:, 2])
    az = np.abs(V[:, 2])
    beak, along = bill_mask(V)
    share = step(-1.35, -.75, k[:, 1])*step(-1.35, -.8, k[:, 0])             # 머리와 목이 닿는 곳
    g = np.array([*C['gaze'], np.sqrt(1-C['gaze'][0]**2-C['gaze'][1]**2)])    # 눈 자리
    one = np.ones(len(V))
    streak = step(.1, .7, np.sin(V[:, 2]*330+np.sin(V[:, 0]*60)*1.2))
    high = step(.40, .62, q[:, 1])
    top_ = step(.22, .52, q[:, 1]+.25*(1-np.clip(az/.06, 0, 1)))*step(-.55, -.85, k[:, 1]*.5+k[:, 0]*.6)     # 등
    crown = lambda y, dip=.06: step(y-.07, y+.07, k[:, 1]+.10*k[:, 0]-dip*np.cos(k[:, 2]*3))
    nape = step(-.50, -.66, k[:, 0]+.35*k[:, 1])*step(-.45, -.2, k[:, 1])
    # 눈에서 부리로 가는 줄
    lore = step(g[0]+.02, g[0]+.12, k[:, 0])*step(.17, .09, np.abs(k[:, 1]-g[1]*(1-step(.5, 1, k[:, 0]))+.10*step(.5, 1, k[:, 0])))
    throat = step(.20, .42, k[:, 0])*step(-.27, -.38, k[:, 1])*step(-1.45, -1.2, k[:, 1])
    if KEY == 'sparrow':
        c = np.tile(lin('ddd2bf'), (len(V), 1))
        c = blend(c, lin('bfa888'), step(-.25, .25, q[:, 1])*step(.95, .4, q[:, 0])*.7)
        c = blend(c, lin('94775a'), top_)
        c = blend(c, lin('45352a'), top_*streak*.75)
        c = blend(c, lin('ebe5d9'), share)                                 # 흰 볼과 목띠
        c = blend(c, lin('7c5440'), (crown(.35)+nape)*share)
        c = blend(c, lin('302722'), ball(k, (-.06, -.30, .92), .24, .06))   # 볼의 까만 점
        c = blend(c, lin('302722'), lore*share)
        c = blend(c, lin('302722'), throat*step(.42, .30, k[:, 2]))
        bill = lin('3f3833')
    elif KEY == 'pigeon':
        c = np.tile(lin('8e96a2'), (len(V), 1))
        c = blend(c, lin('a2a9b3'), step(.2, -.5, q[:, 1])*.7)
        neck = step(.30, .85, q[:, 0]+.35*q[:, 1])*step(.1, .6, q[:, 1]+.5*q[:, 0])*step(-.30, -.95, k[:, 1])
        c = blend(c, lin('66897f'), neck*step(-2.3, -1.2, k[:, 1])*.85)
        c = blend(c, lin('857585'), neck*step(-1.4, -2.3, k[:, 1])*.80)
        c = blend(c, lin('767f8c'), step(-1.0, -.4, k[:, 1])*share)
        c = blend(c, lin('ebe6df'), ball(k, (.99, .06, .13), .17, .05))      # 콧등의 흰 혹
        bill = lin('55504f')
    elif KEY == 'gull':
        c = np.tile(lin('ecebe7'), (len(V), 1))
        c = blend(c, lin('8d959d'), step(.30, .55, q[:, 1])*step(.62, .40, q[:, 0])*step(-1.0, -.8, q[:, 0]))
        c = blend(c, lin('d6dadd'), step(-.4, -.7, k[:, 0])*share*.5)
        bill = lin('dcb24c')
    elif KEY == 'whiteeye':
        c = np.tile(lin('d9d6cc'), (len(V), 1))
        c = blend(c, lin('b9a793'), step(-.1, .2, q[:, 1])*step(.9, .4, q[:, 0])*.8)      # 옆구리
        c = blend(c, lin('8b9850'), np.maximum(np.maximum(top_, high), step(-.30, -.05, k[:, 1])*share))
        c = blend(c, lin('8b9850'), nape*share)
        c = blend(c, lin('d8c45e'), step(-.02, -.22, k[:, 1])*step(-.1, .2, k[:, 0])*step(-1.75, -1.1, k[:, 1]))     # 노란 멱
        c = blend(c, lin('4b4a34'), lore*share*.6)
        c = blend(c, lin('f6f4ec'), ball(k, g, .345, .035))                  # 흰 눈테
        bill = lin('4a4a4a')
    elif KEY == 'wagtail':
        c = np.tile(lin('ebeae6'), (len(V), 1))
        c = blend(c, lin('858b91'), np.maximum(top_, high))
        c = blend(c, lin('26262a'), (crown(.42, .02)+nape)*share*step(.75, .45, k[:, 0]))
        c = blend(c, lin('ebeae6'), share*step(-.95, -.7, k[:, 1])*step(-.75, -.45, k[:, 0]))
        c = blend(c, lin('26262a'), (crown(.42, .02)+nape)*share*step(.75, .45, k[:, 0]))
        c = blend(c, lin('26262a'), step(1.08, .90, np.hypot((k[:, 1]+1.62)/.62, az/.034))*step(.2, .5, q[:, 0]))      # 둥근 가슴받이
        c = blend(c, lin('26262a'), step(g[0]-.10, g[0]-.24, k[:, 0])*step(.11, .05, np.abs(k[:, 1]-g[1]))*share)           # 눈 뒤로 가는 줄
        c = blend(c, lin('26262a'), lore*share*.9)
        bill = lin('2e2c2c')
    else:
        c = np.tile(lin('eee8dc'), (len(V), 1))
        navy = lin('44547a')
        c = blend(c, navy, np.maximum(np.maximum(top_, high), step(.05, .3, q[:, 1])*step(.7, .4, q[:, 0])))
        edge = k[:, 1]+.42*(.95-k[:, 0])                                     # 부리에서 볼 아래로 비스듬히 내려가는 선
        c = blend(c, navy, step(-.24, -.10, edge)*share)
        c = blend(c, navy, nape*share)
        c = blend(c, lin('a65f45'), step(-.10, -.24, edge)*step(.10, .45, k[:, 0]-.25*(k[:, 1]+1))*step(-1.40, -1.1, k[:, 1]))     # 붉은 멱
        c = blend(c, lin('a65f45'), ball(k*[1, 1, .8], (.97, .06, 0), .36, .07))      # 이마까지 이어진 붉은 얼굴
        c = blend(c, navy, step(-1.22, -1.36, k[:, 1])*step(-1.78, -1.62, k[:, 1])*step(.45, .65, q[:, 0]))
        bill = lin('2c2a2c')
    c = blend(c, bill, beak)*.86
    if KEY == 'gull':                                                       # 부리 끝의 검고 붉은 띠
        c = blend(c, lin('302a28'), beak*step(.60, .66, along)*step(.88, .82, along))
        c = blend(c, lin('b8503f'), beak*step(.82, .88, along))
    # 솜털 길이: 가슴과 배는 길고 얼굴은 짧고 부리와 눈 둘레에는 없다
    down = 1-.62*share*step(-.9, -.4, k[:, 1])
    down = down*(1-step(.0045, .0005, np.maximum(0, HEAD[0]+C['skull'][0]*.80-V[:, 0]))*step(.55, .35, np.hypot(k[:, 1]+.18, k[:, 2])))
    down = down*(1-ball(k, g, C['eye']/C['skull'][2]*1.05, .07))
    for sg in (-1, 1):
        down = down*np.clip((folded(sg)[0].at(V)+.001)/.011, .1, 1)
    down = (.12+.88*down)*(1-beak)
    F = unit(np.array([-1., 0, 0])-N*(-N[:, :1]))
    return np.concatenate([np.clip(c, 0, 1), down[:, None]], 1), np.zeros(len(V)), F


# ---------------------------------------------------------------- 자세와 동작
def solve(p):
    par = {b[0]: b[1] for b in BONES}
    R, J = {'root': np.eye(3)}, {'root': np.zeros(3)}

    def put(b, r, own=False):
        q = par[b]
        J[b] = J[q]+R[q]@(REST[b]-REST[q])
        R[b] = r if own else R[q]@r
    put('all', np.eye(3))
    J['all'] = np.array(p['at'], float)
    put('body', euler(p['body']))
    H = euler(p['head'])
    put('neck', R['body'] @ euler((p['neck'], 0, 0)), True)
    put('head', H, True)                                                    # 머리는 몸이 기울어도 스스로 수평을 지킨다
    put('tail', euler((-p['tail'], 0, 0)))
    for sg, side, i in ((-1, 'L', 0), (1, 'R', 1)):
        for b in ('wing', 'hand'):
            up, sweep, twist = p[b]
            put(b+side, turn((1, 0, 0), -up*sg) @ turn((0, 1, 0), -sweep*sg) @ turn((0, 0, 1), twist))
        put('leg'+side, turn((0, 0, 1), p['leg'][i]))
    return R, J


def stand(**k):
    return {**dict(at=(0, 0, 0), body=(C['pitch'], 0, 0), neck=-C['pitch']*.4, head=(0, 0, 0), tail=-4., wing=(0, 0, 0), hand=(0, 0, 0), leg=(0, 0)), **k}


def ease(t):
    t = np.clip(t, 0, 1)
    return t*t*(3-2*t)


def darting(t, marks):
    """새는 고개를 휙 돌리고 멈춘다. marks 는 (때, 값)."""
    out = np.array(marks[-1][1], float)
    last = out
    for at, v in marks:
        out = last+(np.array(v, float)-last)*ease((t-at)/.018) if t >= at else out
        if t >= at:
            last = np.array(v, float)
            out = out if t < at+.018 else last
    return out


def idle(t):
    look = darting(t, [(.0, (0, 0, 0)), (.12, (4, 38, 8)), (.27, (2, -10, 0)), (.40, (-8, -44, -10)), (.52, (6, -20, 14)), (.68, (0, 24, 0)), (.80, (-14, 12, 0)), (.92, (0, 0, 0))])
    b = np.sin(2*np.pi*t*4)
    return stand(head=look, body=(C['pitch']+.8*b, 2.*np.sin(2*np.pi*t), 0), tail=-4+C['bob']*max(0, np.sin(2*np.pi*(t*(3 if C['bob'] < 20 else 7)+.2)))**(8 if C['bob'] < 20 else 2), at=(0, .0006*b, 0))


def reach():
    """쪼을 때 부리 끝이 땅에 닿는 몸 기울기를 찾는다."""
    global DEEP
    tip = HEAD+[C['skull'][0]*.84+C['beak'][0], -C['skull'][1]*.16-C['beak'][0]*.16, 0]
    lo, hi = 0., 100.
    for _ in range(24):
        DEEP = (lo+hi)/2
        R, J = solve(peck(.1425))
        lo, hi = (DEEP, hi) if (J['head']+R['head']@(tip-REST['head']))[1] > .001 else (lo, DEEP)


def peck(t):
    """두 번 쪼고 고개를 들어 둘레를 살핀다."""
    down = ease(t/.10)*ease((.62-t)/.10)
    tap = np.maximum(0, np.sin(2*np.pi*(t-.10)/.17))*float(.10 < t < .56)
    look = darting(t, [(0., (0, 0, 0)), (.72, (0, -30, 6)), (.86, (0, 22, 0)), (.97, (0, 0, 0))])
    return stand(body=(C['pitch']-(DEEP-5*(1-tap))*down, 0, 0), neck=-C['pitch']*.4-(14+8*tap)*down, head=look+np.array([-(56+10*tap)*down, 0, 0]), tail=-4+10*down)


def move(t):
    if C['act'] == 'sparrow':                                               # 참새는 두 발로 콩콩 뛴다
        air = np.sin(np.pi*np.clip((t-.12)/.62, 0, 1))
        push = np.exp(-((t-.06)/.07)**2)+np.exp(-((t-.82)/.08)**2)
        return stand(at=(0, .034*air-.004*push, 0), body=(C['pitch']-6*air+5*push, 0, 0), head=(3*air-3*push, 0, 0), leg=(-26*air+10*push,)*2, tail=-4-8*air)
    s = np.sin(2*np.pi*t)
    nod = ((t*2) % 1)
    hold = nod-.5 if nod < .72 else (.22-(nod-.72)/.28*.72)                   # 머리를 남겼다가 앞으로 툭 내민다
    big = {'pigeon': 1., 'gull': .25, 'wagtail': .7}[C['act']]
    return stand(at=(0, .0022*abs(np.cos(2*np.pi*t)), 0), body=(C['pitch']+1.2*np.sin(4*np.pi*t), 3*s, 4*s), neck=-C['pitch']*.4+16*hold*big,
                 head=(-2, 0, 0), leg=(27*s, -27*s))


def fly(t):
    a = 2*np.pi*t
    up, lag = np.cos(a), np.cos(a-1.)
    fold = np.clip(np.sin(a-np.pi), 0, 1)
    wide = C['flap']
    return stand(at=(0, -.010*np.cos(a-.3), 0), body=(2+2*np.sin(a), 0, 0), neck=-24., head=(-2, 0, 0), tail=0.,
                 wing=(6+wide*up, 6*fold, 8*np.sin(a)), hand=(-4+wide*.45*lag-22*fold, 8+30*fold, -10*np.sin(a-.3)), leg=(-84, -84))


def glide(t):
    s = lambda n, a=0.: np.sin(2*np.pi*(n*t+a))
    return stand(body=(1, 0, 0), neck=-24., head=(-5+4*s(1), 14*s(1, .3), 0), tail=0., wing=(9+1.4*s(1), 1.5, 1*s(2)), hand=(-13+2*s(2, .2), 9, 0), leg=(-84, -84))


CLIPS = {}


def clips():
    global CLIPS
    CLIPS = {'idle': (7., True, idle), 'peck': (2.6, True, peck), 'move': (C['stride'], True, move), 'fly': (C['beat']*4, True, lambda t: fly(t*4 % 1)), 'glide': (6., True, glide)}


# ---------------------------------------------------------------- 날개, 꼬리, 다리, 눈
def tube(points, radii, n=6):
    P = np.array(points, float)
    d = unit(np.gradient(P, axis=0))
    a = unit(np.cross(d, [.13, .21, 1.]))
    b = np.cross(d, a)
    th = np.arange(n)*2*np.pi/n
    N = np.cos(th)[None, :, None]*a[:, None]+np.sin(th)[None, :, None]*b[:, None]
    V = P[:, None]+N*np.array(radii)[:, None, None]
    i = np.arange(len(P)-1)[:, None]*n
    j = np.arange(n)[None]
    j2 = (j+1) % n
    q = [(i+j).ravel(), (i+j2).ravel(), (i+n+j2).ravel(), (i+n+j).ravel()]
    return V.reshape(-1, 3), N.reshape(-1, 3), np.concatenate([np.stack([q[0], q[1], q[2]], 1), np.stack([q[0], q[2], q[3]], 1)])


def orb(at, r, rows=8, cols=12):
    th, ph = np.meshgrid(np.linspace(0, np.pi, rows+1), np.linspace(0, 2*np.pi, cols+1), indexing='ij')
    d = np.stack([np.sin(th)*np.cos(ph), np.cos(th), np.sin(th)*np.sin(ph)], -1).reshape(-1, 3)
    i = np.arange((rows+1)*(cols+1)).reshape(rows+1, cols+1)[:-1, :-1].ravel()
    return np.array(at)+d*r, d, np.concatenate([np.stack([i, i+cols+2, i+cols+1], 1), np.stack([i, i+1, i+cols+2], 1)])


def join(parts):
    base, out = 0, [[] for _ in parts[0]]
    for part in parts:
        for k, a in enumerate(part):
            out[k].append(a+base if k == 2 else a)
        base += len(part[0])
    out = [np.concatenate(o) for o in out]
    V, N, T = out[:3]
    wrong = (np.cross(V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]])*N[T].sum(1)).sum(1) < 0
    T[wrong] = T[wrong][:, ::-1]
    return out


def folded(sg):
    r = np.array(C['belly'])
    s = Sculpt()
    long = C['wing_long']
    a = MID+[r[0]*.30, r[1]*.16, r[2]*.66*sg]
    b = MID+[-r[0]*.55, r[1]*.16, r[2]*.62*sg]
    c = MID+[-r[0]*long, r[1]*.10, r[2]*.14*sg]
    s.add('body', (a+b)/2+[.006, 0, .004*sg], radii=(r[0]*.66, r[1]*.52, r[2]*.40), k=.02)
    s.add('body', b, c, r[1]*.40, r[1]*.10, k=.03, squash=(1, 1, .56))
    return s, a, b, c


def shut(sg):
    """옆구리에 붙은 접은 날개."""
    r = np.array(C['belly'])
    s, a, b, c = folded(sg)
    lo, hi = np.minimum(np.minimum(a, b), c)-r[1]*.62, np.maximum(np.maximum(a, b), c)+r[1]*.62
    V, T = surface(s, *[np.arange(lo[i], hi[i], .0036) for i in range(3)])
    N = unit(s.grad(V))
    u = (a[0]+r[1]*.40-V[:, 0])/(a[0]+r[1]*.40-c[0])                         # 앞 0 → 날개 끝 1
    v = (V[:, 1]-(MID[1]+r[1]*.18))/(r[1]*.50)                              # 아래 -1 → 등 1
    barb = step(.2, .8, np.sin((v*2.6+u*1.2)*np.pi*2))
    if KEY == 'sparrow':
        k = blend(np.tile(lin('86604a'), (len(V), 1)), lin('43342a'), barb*step(.28, .42, u)*.85)
        k = blend(k, lin('ab8a68'), step(.45, .2, np.abs((v*2.6+u*1.2) % 1-.5)*2)*step(.36, .5, u)*.6)
        for at in (.33, .47):
            k = blend(k, lin('efe6d6'), step(.030, .016, np.abs(u-at-.07*v)))
    elif KEY == 'pigeon':
        k = np.tile(lin('a9b1bc'), (len(V), 1))
        for at, wide in ((.50, .036), (.66, .042)):
            k = blend(k, lin('34363f'), step(wide+.012, wide-.008, np.abs(u-at-.13*v))*step(1.1, .7, v))
        k = blend(k, lin('5b616c'), step(.78, .86, u))
    elif KEY == 'whiteeye':
        k = blend(np.tile(lin('838f4e'), (len(V), 1)), lin('56603a'), barb*step(.45, .6, u)*.7)
        k = blend(k, lin('4b5136'), step(.75, .9, u)*.7)
    elif KEY == 'wagtail':
        k = np.tile(lin('33343a'), (len(V), 1))
        k = blend(k, lin('858b91'), step(.26, .16, u))
        k = blend(k, lin('ebeae6'), step(.26, .32, u)*step(.62, .5, u)*step(.35, -.05, np.abs((v*2.2+u*1.4) % 1-.5)-.16))
    elif KEY == 'swallow':
        k = blend(np.tile(lin('44547a'), (len(V), 1)), lin('26262c'), step(.42, .62, u))
    else:
        k = np.tile(lin('8a929a'), (len(V), 1))
        k = blend(k, lin('f3f2ee'), step(.035, .02, np.abs(u-.64-.05*v))*step(.6, .1, v))
        k = blend(k, lin('26272b'), step(.68, .72, u))
        for at in (.79, .89):
            k = blend(k, lin('f3f2ee'), step(.018, .010, np.abs(u-at)))
    return V, N, T, np.concatenate([np.clip(k, 0, 1), .3*np.ones((len(V), 1))], 1)


# 편 날개(뿌리, 끝, 덮깃, 아랫면)와 꼬리(뿌리, 끝)
HUES = {'sparrow': ('86604a', '43342a', 'ab8a68', 'c9bba6'), 'pigeon': ('a2a9b3', '555963', 'aab0b8', 'c6cad0'), 'gull': ('8d959d', '9aa2aa', '8d959d', 'ecebe7'),
        'whiteeye': ('838f4e', '4b5136', '8b9850', 'c9c8b8'), 'wagtail': ('45464c', '2a2a2e', '858b91', 'dcdcd8'), 'swallow': ('44547a', '26262c', '3a4768', 'cfc6b8')}
TAILS = {'sparrow': ('75594a', '4d3c30'), 'pigeon': ('8e96a2', '3d4048'), 'gull': ('ecebe7', '2e2e32'), 'whiteeye': ('6f7a45', '4b5136'), 'wagtail': ('2a2a2e', '26262a'), 'swallow': ('44547a', '26262c')}


def extras(s):
    rng = np.random.default_rng(3)
    sheets = []
    for sg in (-1, 1):
        V, N, T, col = shut(sg)
        sheets.append((V, N, T, col))
    V, N, T, col = join(sheets)
    yield 'Folded', V, N, T, V[:, :2], np.stack([V[:, 2], 0*V[:, 0]], 1), 'body', col
    # 편 날개
    base, end, cover, under = map(lin, HUES[KEY])
    span, chord = C['span'], C['chord']
    F = []
    slim = KEY in ('gull', 'swallow')
    white = KEY == 'gull'
    for sg in (-1, 1):
        at = lambda x, y, z: SHOULDER*[1, 1, sg]+[x, y, z*sg]
        edge = lambda z: np.interp(z/span, [0, .42, 1.], [0., .014, -.030 if slim else -.018])
        for i in range(9):                                                  # 첫째날개깃
            f = i/8
            z = span*(.42+.20*f)
            L = chord*(1.0+(1.35 if slim else .62)*f-.12*f**4)
            ang = np.deg2rad(10+(66 if slim else 60)*f)
            tip = end if not white else (lin('26272b') if i > 3 else end)
            root = base if not white or i < 6 else lin('4a4e55')
            F.append(feather(at(edge(z), 0, z), at(edge(z)-L*np.cos(ang), 0, z+L*np.sin(ang)), chord*.135, .0007*i, root, tip, rng.random(), sg, rows=6))
        for i in range(9):                                                  # 둘째날개깃
            f = i/8
            z = span*(-.02+.44*f)
            F.append(feather(at(edge(z), -.001, z), at(edge(z)-chord*(.96+.05*np.sin(f*3)), -.003, z+.010*f), chord*.17, .0006*(i % 2), base, end if not white else lin('ecebe7'), rng.random(), sg, rows=6))
        for n, L, y, a, b in ((11, .62, .0040, cover, base), (12, .38, .0065, base, cover), (12, .28, .0085, cover, base), (11, .62, -.0050, under, under), (12, .36, -.0075, under, under)):
            for i in range(n):
                f = i/(n-1)
                z = span*(-.03+.66*f)
                F.append(feather(at(edge(z)+.006, 0, z), at(edge(z)+.006-chord*L*(1-.3*f), 0, z+chord*L*.5*step(.6, 1., f)), chord*.15, y, a, b, rng.random(), sg, rows=5))
    base2, out = 0, [[] for _ in range(6)]
    for f in F:
        for k, a in enumerate(f):
            out[k].append(a+base2 if k == 1 else a)
        base2 += len(f[0])
    V, T, U, col, S, z = [np.concatenate(o) for o in out]
    N = normals(V, T)
    N = np.where(N[:, 1:2] < 0, -N, N)
    out = step(.34, .50, (np.abs(z)-SHOULDER[2])/span)
    top = np.zeros((len(V), 4), int)
    for sg, side in ((-1, 'L'), (1, 'R')):
        m = np.sign(z) == sg
        top[m, 0], top[m, 1] = NAMES.index('wing'+side), NAMES.index('hand'+side)
    w = np.stack([1-out, out, 0*out, 0*out], 1)
    yield 'Wings', V, N, T, U, S, (top, w), np.concatenate([np.clip(col, 0, 1), np.ones((len(col), 1))], 1)
    # 꼬리
    F, a, b = [], *map(lin, TAILS[KEY])
    r = C['belly']
    for i in range(9):
        f = (i-4)/4
        g = np.deg2rad(C['fan']*f)
        p = MID+[-r[0]*.80, .004, .010*f]
        L = (C['tail']+r[0]*.15)*(1+C['fork']*(1.1*abs(f)**3-.25))
        side = KEY == 'wagtail' and abs(f) > .7                             # 할미새 꼬리는 양 가장자리가 희다
        a, b = map(lin, ('ebeae6', 'ebeae6') if side else TAILS[KEY])
        F.append(feather(p, p+np.array([-L*np.cos(g), 0, L*np.sin(g)]), C['tail_wide'], .0010*(4-abs(i-4)), a, b, rng.random(), 1 if f > 0 else -1, rows=11))
        F.append(feather(p, p+np.array([-L*.55*np.cos(g), 0, L*.55*np.sin(g)]), .0135*C['tail_wide']/.0125, .0050-.001*abs(f), a, a, rng.random(), 1, rows=5))
        F.append(feather(p, p+np.array([-L*.60*np.cos(g), 0, L*.60*np.sin(g)]), .0135*C['tail_wide']/.0125, -.0060+.001*abs(f), under, under, rng.random(), 1, rows=5))
    base2, out = 0, [[] for _ in range(6)]
    for f in F:
        for k, x in enumerate(f):
            out[k].append(x+base2 if k == 1 else x)
        base2 += len(f[0])
    V, T, U, col, S, _ = [np.concatenate(o) for o in out]
    N = normals(V, T)
    N = np.where(N[:, 1:2] < 0, -N, N)
    yield 'Tail', V, N, T, U, S, 'tail', np.concatenate([np.clip(col, 0, 1), np.ones((len(col), 1))], 1)
    # 다리와 발가락
    P, h, g = [], C['hip'], C['leg']
    hue = {'sparrow': 'b0907c', 'pigeon': 'b8766a', 'gull': 'd2ad58', 'whiteeye': '7d7f80', 'wagtail': '3a3838', 'swallow': '4a403c'}[KEY]
    for sg, side in ((-1, 'L'), (1, 'R')):
        z = .024*sg
        bits = [tube([(0, h, z), (-.004, h*.55, z), (0, .006, z)], [g*1.3, g, g])]
        for a in (-26, 0, 26):
            q = np.deg2rad(a)
            d = np.array([np.cos(q), 0, np.sin(q)])
            o = np.array([0, g, z])
            bits.append(tube([o, o+d*.013+[0, .001, 0], o+d*.027-[0, g*.5, 0]], [g*.95, g*.85, g*.35]))
        bits.append(tube([(0, g, z), (-.009, g, z), (-.016, g*.6, z)], [g*.9, g*.8, g*.35]))
        if KEY == 'gull':                                                   # 물갈퀴
            f = np.array([[0, g*.9, z]]+[[.024*np.cos(np.deg2rad(a)), g*.6, z+.024*np.sin(np.deg2rad(a))] for a in (-26, -13, 0, 13, 26)])
            bits.append((f, np.tile([0., 1, 0], (6, 1)), np.array([[0, i, i+1] for i in range(1, 5)])))
        for v, n, t in bits:
            P.append((v, n, t, np.full((len(v), 4), NAMES.index('leg'+side))))
    V, N, T, bone = join(P)
    yield 'Legs', V, N, T, V[:, :2], None, (bone, np.tile([1., 0, 0, 0], (len(V), 1))), np.tile(np.append(lin(hue), 1.), (len(V), 1))
    # 눈: 까만 구슬에 큰 빛과 작은 빛
    P, e = [], C['eye']
    K = np.array(C['skull'])
    for sg in (-1, 1):
        d = np.array([C['gaze'][0], C['gaze'][1], np.sqrt(1-C['gaze'][0]**2-C['gaze'][1]**2)*sg])
        p = HEAD+K*d
        n = unit(s.grad(p[None]))[0]
        for _ in range(8):
            p = p-n*s.at(p[None])[0]
        ring = {'sparrow': '6b5244', 'pigeon': 'b8763e', 'gull': '8a5a48', 'whiteeye': '4a3a2c', 'wagtail': '1a1411', 'swallow': '1a1411'}[KEY]
        for off, size, hue in ((-.40, 1.07, ring), (-.24, .97, '0d0a09')):
            v, m, t = orb(p+n*e*off, e*size)
            P.append((v, m, t, np.tile(np.append(lin(hue), 1.), (len(v), 1))))
        side = unit(np.cross(n, [0, 1, 0]))*sg
        for a, b, size in ((.30, .40, .27), (-.26, -.30, .13)):
            c = unit(n+side*a*-1+np.array([0, b, 0]))
            v, m, t = orb(p-n*e*.24+c*e*.87, e*size, 5, 8)
            P.append((v, m, t, np.ones((len(v), 4))))
    V, N, T, col = join(P)
    yield 'Eyes', V, N, T, V[:, :2], None, 'head', col


def extra_shapes(*a):
    return {}
