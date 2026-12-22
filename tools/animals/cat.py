"""동네 고양이. 실제 집고양이 치수(어깨 높이 25 cm, 몸통 너비 17 cm로 통통하게, 머리에서 엉덩이까지 46 cm, 꼬리 27 cm)를 따른다."""
import numpy as np
from sculpt import Sculpt, frame, unit, spaced, surface

# 이름, 부모, 관절 자리(서 있는 자세)
SPINE = [
    ('root', None, (0, 0, 0)),
    ('pelvis', 'root', (-.155, .222, 0)),
    ('loin', 'pelvis', (-.088, .228, 0)),
    ('back', 'loin', (-.022, .226, 0)),
    ('chest', 'back', (.045, .222, 0)),
    ('neck', 'chest', (.115, .238, 0)),
    ('nape', 'neck', (.152, .268, 0)),
    ('head', 'nape', (.186, .296, 0)),
]
TAIL = [(-.190, .232), (-.222, .226), (-.255, .212), (-.288, .196), (-.322, .184), (-.356, .177), (-.390, .175), (-.424, .178), (-.456, .184)]
FORE = [('scapula', 'chest', (.092, .246, .026)), ('arm', 'scapula', (.128, .178, .040)), ('forearm', 'arm', (.076, .134, .041)),
        ('hand', 'forearm', (.094, .040, .037)), ('fingers', 'hand', (.103, .013, .037))]
HIND = [('thigh', 'pelvis', (-.146, .208, .036)), ('shin', 'thigh', (-.098, .132, .048)), ('foot', 'shin', (-.188, .074, .042)),
        ('toes', 'foot', (-.168, .013, .042))]
BONES = list(SPINE)
for i, (x, y) in enumerate(TAIL[:-1]):
    BONES.append((f'tail{i+1}', f'tail{i}' if i else 'pelvis', (x, y, 0)))
for s, side in ((-1, 'L'), (1, 'R')):
    BONES.append((f'ear{side}', 'head', (.197, .332, .0255*s)))
    for name, parent, (x, y, z) in FORE+HIND:
        BONES.append((name+side, parent if parent in ('chest', 'pelvis') else parent+side, (x, y, z*s)))
NAMES = [b[0] for b in BONES]
REST = {b[0]: np.array(b[2], float) for b in BONES}

EYE = np.array([.2375, .3035, .0195])
EYE_R = .0112
GAZE = unit([1, .02, .40])


def body():
    s = Sculpt()
    add = s.add
    s.pair = {1: .030, 2: .030, 3: .022, 4: .016}
    lat = (1, 1, 1.10)
    # 몸통: 가슴은 깊고 허리는 올라붙는다
    add('pelvis', (-.172, .210, 0), (-.120, .205, 0), .046, .056, k=.03, squash=(1, 1, 1.05))
    add('pelvis', (-.150, .222, .018), radii=(.050, .038, .037), k=.03)
    add('pelvis', (-.150, .222, -.018), radii=(.050, .038, .037), k=.03)
    add('loin', (-.110, .197, 0), (-.040, .189, 0), .062, .071, k=.03, squash=lat)
    add('back', (-.040, .189, 0), (.030, .190, 0), .071, .069, k=.03, squash=lat)
    add('chest', (.030, .191, 0), (.098, .199, 0), .068, .058, k=.03, squash=(1, 1, .92))
    add('chest', (.116, .203, 0), radii=(.040, .048, .042), k=.03)
    add('neck', (.106, .222, 0), (.154, .263, 0), .056, .050, k=.035, squash=(1, 1, .94))
    add('nape', (.146, .263, 0), (.188, .291, 0), .048, .041, k=.03)
    add('loin', (-.070, .160, 0), radii=(.062, .034, .046), k=.035)          # 처진 뱃살
    # 머리
    G = 4
    add('head', (.202, .304, 0), radii=(.042, .0365, .0435), k=.02, group=G)
    add('head', (.222, .3150, 0), radii=(.027, .0225, .030), k=.018, group=G)
    for z in (-1, 1):
        add('head', (.211, .2870, .0290*z), radii=(.029, .0265, .0235), k=.018, group=G)      # 볼
        add('head', (.2385, .3155, .0165*z), radii=(.013, .0065, .013), k=.010, group=G)       # 눈두덩
        add('head', (.2535, .2808, .0088*z), radii=(.0140, .0100, .0116), k=.008, group=G)      # 수염 자리
        add('head', (.2395, .2905, .0195*z), radii=(.012, .0065, .0110), k=.010, group=G)       # 눈 밑
    add('head', (.232, .3165, 0), (.2600, .2935, 0), .0130, .0066, k=.012, group=G)              # 콧등
    add('head', (.2640, .2893, 0), radii=(.0042, .0034, .0052), k=.0035, group=G)                 # 코
    add('head', (.2475, .2706, 0), radii=(.0130, .0078, .0112), k=.007, group=G)                 # 턱
    add('head', (.222, .272, 0), radii=(.026, .0155, .024), k=.016, group=G)
    for z in (-1, 1):
        # 윗입술 가운데 골과 입꼬리
        add('head', (.2705, .2845, 0), (.2660, .2745, 0), .0006, .0006, k=.0030, op='cut')
        add('head', (.2665, .2742, .0005*z), (.2455, .2722, .0175*z), .0003, .0002, k=.0022, op='cut')
        add('head', (.2698, .2886, .0030*z), (.2680, .2880, .0050*z), .0008, .0006, k=.0012, op='cut')
        # 눈구멍: 눈알이 살짝 묻힌 아몬드꼴
        R = frame(GAZE*[1, 1, z])
        e = EYE*[1, 1, z]
        tilt = np.deg2rad(13)*z
        c, sn = np.cos(tilt), np.sin(tilt)
        R = R @ np.array([[1, 0, 0], [0, c, -sn], [0, sn, c]]).T
        add('head', e+R[:, 0]*.0085, radii=(.0165, .0064, .0098), axes=R, k=.0025, op='cut')
        s.blobs[-1].eye = True
        # 귀: 앞이 파인 세모 조각
        side = 'R' if z > 0 else 'L'
        base, tip = np.array([.199, .327, .0255*z]), np.array([.204, .3655, .0370*z])
        up = unit(tip-base)
        fwd = np.array([.80, 0, .60*z])
        fwd = unit(fwd-up*(fwd@up))
        E = np.stack([fwd, up, np.cross(fwd, up)], 1)
        mid = base+(tip-base)*.50
        flat = dict(axes=E, squash=(.42, 1, 1))
        add('ear'+side, base-up*.004, mid, .0215, .0125, k=.007, group=G, **flat)
        add('ear'+side, mid, tip, .0125, .0028, k=.004, group=G, **flat)
        # 귓속은 앞쪽 살만 걷어 낸다
        add('ear'+side, base+fwd*.0078+up*.004, mid+fwd*.0058, .0178, .0100, k=.002, op='cut', **flat)
        add('ear'+side, mid+fwd*.0058, tip+fwd*.0030-up*.004, .0100, .0010, k=.002, op='cut', **flat)
    # 다리
    for z, side in ((-1, 'L'), (1, 'R')):
        P = lambda x, y, w: np.array([x, y, w*z])
        g = 2
        add('scapula'+side, P(.088, .232, .024), P(.124, .186, .034), .026, .026, k=.02, group=g, squash=(1, 1, .8))
        add('arm'+side, P(.120, .184, .034), P(.080, .142, .037), .0290, .0240, k=.016, group=g, squash=(1, 1, .85))
        add('forearm'+side, P(.078, .138, .038), P(.093, .052, .037), .0215, .0142, k=.012, group=g)
        add('hand'+side, P(.093, .050, .037), P(.099, .020, .037), .0142, .0142, k=.010, group=g)
        add('hand'+side, P(.106, .0135, .037), radii=(.0185, .0135, .0168), k=.010, group=g)
        for i, w in enumerate((-.0108, -.0038, .0038, .0108)):
            f = .1205 if i in (1, 2) else .1150
            add('fingers'+side, P(f-.004, .0112, .037+w*.95), P(f+.0035, .0082, .037+w*1.06), .0066, .0060, k=.0022, group=g)
        g = 3
        add('thigh'+side, P(-.140, .196, .026), P(-.104, .146, .040), .049, .037, k=.022, group=g, squash=(1, 1, .80))
        add('thigh'+side, P(-.156, .178, .030), P(-.130, .148, .038), .038, .028, k=.022, group=g, squash=(1, 1, .80))
        add('shin'+side, P(-.104, .136, .043), P(-.180, .080, .041), .0280, .0135, k=.018, group=g, squash=(1, 1, .85))
        add('foot'+side, P(-.189, .077, .041), P(-.176, .024, .041), .0128, .0130, k=.010, group=g)
        add('foot'+side, P(-.164, .0135, .041), radii=(.0205, .0118, .0142), k=.010, group=g)
        for i, w in enumerate((-.0102, -.0036, .0036, .0102)):
            f = -.1450 if i in (1, 2) else -.1505
            add('toes'+side, P(f-.004, .0108, .041+w*.95), P(f+.0035, .0080, .041+w*1.06), .0063, .0057, k=.0022, group=g)
    # 꼬리
    n = len(TAIL)-1
    for i in range(n):
        r = lambda j: .0160-.0056*j/n
        a, b = TAIL[i], TAIL[i+1]
        add(f'tail{i+1}', (*a, 0), (*b, 0), r(i), r(i+1), k=.0008, group=1)
    add('pelvis', (-.176, .226, 0), (-.200, .230, 0), .022, .013, k=.02, group=1)
    return s


def grid(fine=1.):
    f = fine
    xs = spaced([(-.475, .0040*f), (-.20, .0036*f), (.05, .0034*f), (.14, .0028*f), (.20, .0014*f), (.285, .0013*f)])
    ys = spaced([(-.006, .0016*f), (.022, .0018*f), (.05, .0032*f), (.24, .0030*f), (.262, .0014*f), (.34, .0014*f), (.386, .0018*f)])
    zp = spaced([(0, .0014*f), (.050, .0016*f), (.064, .0026*f), (.108, .0032*f)])
    return xs, ys, np.concatenate([-zp[:0:-1]-0, zp])-.0003



# ---------------------------------------------------------------- 자세
def stand():
    p = dict(at=(0, 0, 0), pelvis=(0, 0, 0), loin=(0, 0, 0), back=(0, 0, 0), chest=(0, 0, 0), neck=(0, 0, 0), head=(0, 0, 0),
             tail=(0, 0, 0, 0, 0, 0), ears=(0, 0), scapL=0, scapR=0, breath=0, blink=0, sit=0, loaf=0, curl=0)
    for side, z in (('L', -1), ('R', 1)):
        p['fore'+side] = (.103, .013, .037*z, 0, 0)
        p['hind'+side] = (-.168, .013, .042*z, 0, 0)
    return p


def pose(**k):
    p = stand()
    p.update(k)
    return p


def sitting(**k):
    return pose(**{**dict(at=(.030, -.156, 0), pelvis=(50, 0, 0), loin=(-2, 0, 0), back=(-12, 0, 0), chest=(-12, 0, 0), neck=(8, 0, 0),
        tail=(34, 34, 0, 0, 24, 0), sit=1,
        foreL=(.108, .013, -.024, 0, 0), foreR=(.108, .013, .024, 0, 0),
        hindL=(-.022, .012, -.070, 66, 16), hindR=(-.022, .012, .070, 66, -16)), **k})


def loafing(**k):
    return pose(**{**dict(at=(.034, -.146, 0), pelvis=(34, 0, 0), loin=(-12, 0, 0), back=(-22, 0, 0), chest=(-14, 0, 0), neck=(20, 0, 0),
        tail=(8, 40, 0, 0, 22, 0), loaf=1,
        foreL=(.092, .020, -.022, -112, 10), foreR=(.092, .020, .022, -112, -10),
        hindL=(-.034, .012, -.066, 66, 6), hindR=(-.034, .012, .066, 66, -6)), **k})


def curling(**k):
    return pose(**{**dict(at=(.02, -.122, .03), pelvis=(6, 26, 6), loin=(0, -28, 0), back=(0, -38, 0), chest=(-4, -42, 0), neck=(-34, -48, 0), head=(-20, -186, 16),
        tail=(-14, 26, 0, 1, 26, 0), curl=1, blink=1,
        foreL=(-.005, .014, -.125, -50, -150), foreR=(.045, .014, -.135, -40, -150),
        hindL=(-.070, .012, -.105, 66, -40), hindR=(-.030, .012, -.060, 66, -46)), **k})


# ---------------------------------------------------------------- 동작. 한 바퀴를 0~1 로 적는다
def ease(t):
    return t*t*(3-2*t)


def wave(t, n=1, at=0.):
    return np.sin(2*np.pi*(n*t+at))


def bump(t, at, wide):
    d = abs((t-at+.5) % 1-.5)/wide
    return float(np.cos(min(d, 1)*np.pi)*.5+.5)


WALK = dict(seconds=.80, reach=.205, duty=.62)
WALK['speed'] = WALK['reach']/(WALK['duty']*WALK['seconds'])


def walking(t):
    p = stand()
    duty, reach = WALK['duty'], WALK['reach']
    for limb, side, at in (('hind', 'L', 0), ('fore', 'L', .24), ('hind', 'R', .5), ('fore', 'R', .74)):
        x, y, z, _, _ = p[limb+side]
        f = (t-at) % 1
        fore = limb == 'fore'
        x += -.004 if fore else .004
        z *= .72                                     # 거의 한 줄로 딛는다
        if f < duty:
            u = f/duty
            dx, lift = reach*(.5-u), 0
            heel = max(0, (u-.55)/.45)
            tilt = (-34 if fore else -30)*heel**1.5+(6 if not fore else 0)*(1-u)
            toe = tilt*.15
            y += .010*heel**2
        else:
            u = (f-duty)/(1-duty)
            dx = reach*(-.5+ease(u))
            lift = np.sin(np.pi*u**.85)*(.034 if fore else .024)
            tilt = (-34*(1-u)**2-62*np.sin(np.pi*u)*(1-u*.4)) if fore else (-30*(1-u)**2+6*u+10*np.sin(np.pi*u))
            toe = tilt*.6
            y += .010*(1-u)**4
        p[limb+side] = (x+dx, y+lift, z, tilt, 0)
        p['toe_'+limb+side] = toe
        if fore:
            p['scap'+side] = 11*dx/(reach*.5)
    p['at'] = (0, -.006+.0035*wave(t, 2, .08), .004*wave(t, 1, .30))
    p['pelvis'] = (.8*wave(t, 2, .2), 4*wave(t, 1, .02), 3*wave(t, 1, .27))
    p['loin'] = (0, -3*wave(t, 1, .04), -1.5*wave(t, 1, .27))
    p['back'] = (0, -3*wave(t, 1, .08), -1.5*wave(t, 1, .27))
    p['chest'] = (-.8*wave(t, 2, .2), -1*wave(t, 1, .1), 0)
    p['neck'] = (-14, 1.5*wave(t, 1, .3), 0)
    p['head'] = (-3+1.2*wave(t, 2, .1), 0, 0)
    p['tail'] = (16, 5*wave(t, 1, .1), 0, 5, 2.2*wave(t, 1, .85), 0)
    return p


def living(base, t, breaths=2, tail=1., head=1.):
    p = {k: np.array(v, float) for k, v in base.items()}
    p['breath'] = .5+.5*wave(t, breaths)
    p['neck'] = p['neck']+[.6*wave(t, breaths, .1), 0, 0]
    p['ears'] = np.array([16*bump(t, .33, .035)+5*wave(t), -14*bump(t, .71, .03)+4*wave(t, 1, .3)])*head
    p['head'] = p['head']+np.array([1.6*wave(t, 1, .2), 5*wave(t, 1, .55), 1.5*wave(t, 1, .8)])*head
    p['tail'] = p['tail']+np.array([0, 2*wave(t, 1), 0, .6*wave(t, 2, .2), 1.4*wave(t, 1, .3), 9*bump(t, .5, .16)-7*bump(t, .62, .12)])*tail
    if base['blink'] == 0:
        p['blink'] = max(bump(t, .21, .018), bump(t, .80, .02))
    return p


def grooming(t):
    """앞발을 들어 핥고 귀 뒤를 두 번 문지른다."""
    base = sitting()
    p = living(base, t, 3, 1, 0)
    up = ease(min(1, t/.14))*ease(min(1, (1-t)/.14))
    lick = bump(t, .30, .16)
    wipe = bump(t, .66, .20)
    x, y, z, _, _ = base['foreR']
    p['foreR'] = np.array([x+up*.062, y+up*(.215+.012*wave(t, 14)*lick+.05*wipe+.020*wave(t, 7)*wipe), z-.014*up+.010*wipe, -100*up-30*wipe, -30*up])
    p['head'] = np.array([-26*up+5*wave(t, 14, .2)*lick, 6*up, 10*up+12*wipe])
    p['neck'] = p['neck']+[-22*up, 0, 0]
    p['at'] = p['at']+[-.004*up, 0, -.008*up]
    p['blink'] = up*.8
    p['ears'] = np.array([4., 18*wipe])
    return p


def between(a, b, t, lift=()):
    from rig import blend
    p = blend(a, b, ease(t))
    for limb, at, wide, h in lift:                   # 발을 하나씩 옮겨 딛는다
        u = np.clip((t-at)/wide, 0, 1)
        q = np.array(a[limb])+(np.array(b[limb])-np.array(a[limb]))*ease(u)
        q[1] += h*np.sin(np.pi*u)
        p[limb] = q
    return p


DOWN = [('hindL', .10, .45, .018), ('hindR', .30, .45, .018), ('foreL', .45, .3, .012), ('foreR', .62, .3, .012)]
FOLD = [('hindL', .1, .5, .004), ('hindR', .2, .5, .004), ('foreL', .30, .45, .022), ('foreR', .50, .45, .022)]
ROLL = [('hindL', .1, .6, .010), ('hindR', .1, .6, .010), ('foreL', .15, .6, .014), ('foreR', .2, .6, .014)]

# 이름: (길이 초, 반복, 함수)
CLIPS = {
    'idle': (6., True, lambda t: living(stand(), t)),
    'walk': (WALK['seconds'], True, walking),
    'sit_down': (1.3, False, lambda t: between(living(stand(), 0), living(sitting(), 0), t, DOWN)),
    'sit': (8., True, lambda t: living(sitting(), t, 3)),
    'stand_up': (1.1, False, lambda t: between(living(stand(), 0), living(sitting(), 0), 1-t, DOWN)),
    'groom': (7., True, grooming),
    'lie_down': (1.6, False, lambda t: between(living(sitting(), 0), living(loafing(), 0), t, FOLD)),
    'loaf': (9., True, lambda t: living(loafing(), t, 3, .5, .8)),
    'rise': (1.4, False, lambda t: between(living(sitting(), 0), living(loafing(), 0), 1-t, FOLD)),
    'curl_up': (2.4, False, lambda t: between(living(loafing(), 0), living(curling(), 0), t, ROLL)),
    'sleep': (8., True, lambda t: living(curling(), t, 2, .3, .15)),
    'wake': (2.4, False, lambda t: between(living(loafing(), 0), living(curling(), 0), 1-t, ROLL)),
}
SHAPES = {'sit': sitting, 'loaf': loafing, 'curl': curling}


# ---------------------------------------------------------------- 무늬와 털결
def step(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def near(p, q, r):
    return np.linalg.norm(p-np.array(q), axis=1)-r


def paint(V, N, top, w):
    """정점마다 (줄무늬, 흰 털, 맨살, 털 길이), 눈가, 털이 눕는 방향."""
    x, y, z = V.T
    az = np.abs(z)
    A = np.stack([x, y, az], 1)

    def part(*keys):
        return sum((w*np.isin(top, [i for i, n in enumerate(NAMES) if n.startswith(k)])).sum(1) for k in keys)
    head, ear, tail = part('head'), part('ear'), part('tail')
    fore, hind = part('arm', 'forearm', 'hand', 'fingers'), part('shin', 'foot', 'toes')
    leg = np.clip(fore+hind, 0, 1)
    trunk = np.clip(1-head-ear-tail-leg, 0, 1)
    warp = .0055*np.sin(y*61+x*17)+.0035*np.sin(y*133+1.3+z*40)
    # 고등어 무늬: 등줄기에서 갈비 쪽으로 흐르며 끊기는 띠
    bars = np.sin((x+warp+(y-.2)*.30)*2*np.pi/.0235+.9*np.sin(x*23))
    bars = step(.05, .60, bars+.35*np.sin(y*95+x*31))*step(.150, .185, y)
    spine = .66*step(.018, .004, az)*step(.225, .245, y)
    tr = np.maximum(bars*(1-.35*step(.05, .02, az)), spine)
    along = np.where(fore > hind, y, y*.8-x*.6)
    rings = step(.35, .80, np.sin((along+.002*np.sin(z*200))*2*np.pi/.024))*step(.028, .055, y)
    rt = np.maximum(step(.10, .55, np.sin(x*2*np.pi/.030)), step(-.425, -.440, x))
    # 이마의 M, 눈꼬리에서 볼로 가는 줄
    q = A-EYE
    m = np.maximum.reduce([step(.0030, .0012, np.abs(az-c-.10*(x-.225)))*step(.2475, .2405, x)*step(.311, .317, y)*step(.175, .190, x) for c in (.0012, .0085, .0165)])
    m = np.maximum(m, step(.0032, .0012, np.abs(q[:, 1]-.30*q[:, 0]*-1-.002))*step(-.008, -.012, q[:, 0]))
    m = np.maximum(m, step(.0032, .0012, np.abs(q[:, 1]+.016-.25*q[:, 0]))*step(-.004, -.010, q[:, 0])*step(-.05, -.04, q[:, 0]))

    stripe = trunk*tr+leg*rings+tail*rt+head*m+ear*.35
    # 흰 자리: 주둥이, 턱, 가슴, 배, 발
    muzzle = step(.004, -.004, near(A, (.254, .278, .008), .0155))
    bib = step(.265, .235, y)*step(.090, .118, x)*step(.040, .020, az)*(1-head*.0)
    belly = step(.172, .158, y)*step(.040, .026, az)*trunk*(1-.8*part('thigh'))
    socks = step(.050, .030, y)*leg
    chin = step(.274, .268, y)*step(.205, .225, x)*head
    glow = np.maximum(step(.0055, .0025, near(A*[1, 1.5, 1], (.2400, .3170*1.5, .0175), .0065)), step(.006, .002, near(A*[1, 1.4, 1], (.2420, .2925*1.4, .0205), .0070)))*head
    white = np.clip(np.maximum.reduce([glow*.47, muzzle, bib*(1-leg*.6), belly, socks, chin]), 0, 1)
    # 맨살: 코, 귓속, 발바닥
    nose = step(.0008, -.0008, near(A*[1, 1.25+0*x[0], .80]+np.stack([0*x, 0*x, np.maximum(0, .2893-y)*.55], 1), (.2668, .2900*1.25, 0), .0041))
    fr = unit(np.stack([np.full(len(V), .80), np.zeros(len(V)), .60*np.sign(z)], 1))
    inner = np.clip(ear*1.4-.2, 0, 1)*step(.25, .65, (N*fr).sum(1))*step(.330, .337, y)
    pads = step(-.80, -.93, N[:, 1])*step(.006, .003, y)
    bare = np.clip(np.maximum.reduce([nose, inner*.62, pads]), 0, 1)
    rimd = np.linalg.norm((q-GAZE*(q@GAZE)[:, None])*[1, 1.25, 1], axis=1)
    front = step(.026, .018, np.linalg.norm(q, axis=1))
    rim = step(.0118, .0100, rimd)*front
    length = trunk*.0088+leg*.0042+tail*.0082+head*.0052+ear*.0012
    length = np.where(y < .03, length*(.35+.65*step(.008, .03, y)), length)
    length *= 1-.72*head*step(.225, .245, x)
    length *= 1-.85*step(.0150, .0112, rimd)*front
    length += .0035*part('neck', 'nape')*step(.27, .24, y)+.003*belly
    length *= 1-np.clip(nose+pads+inner*.75, 0, 1)
    length += inner*step(.372, .334, y)*.0022
    # 털이 눕는 방향
    F = trunk[:, None]*np.array([-1, -.30, 0])+leg[:, None]*np.array([-.15, -1, 0])+tail[:, None]*np.array([-1, -.25, 0])
    F += head[:, None]*unit(V-np.array([.285, .292, 0]))+ear[:, None]*np.array([-.1, 1, 0])
    F -= N*(F*N).sum(1)[:, None]
    return np.stack([np.clip(stripe, 0, 1), white, bare, length/.014], 1), rim, unit(F+N*1e-4)


# ---------------------------------------------------------------- 만들기 도구에 넘기는 것
LEVELS = [('Skin', 1.5), ('Fur', 2.3)]
FLIP = False
FPS = 15
MOVER = 'pelvis'


def extra_shapes(s, V, N, top, w):
    """숨쉬기와 눈 감기."""
    x, y, z = V.T
    swell = step(.020, -.03, near(V*[.55, 1, 1], (-.01*.55, .205, 0), .055))
    out = {'breath': N*swell[:, None]*.0022}
    lids = Sculpt()
    lids.pair = s.pair
    lids.blobs = [b for b in s.blobs if not getattr(b, 'eye', False)]
    d = np.zeros_like(V)
    for sg in (-1, 1):
        e, gz = EYE*[1, 1, sg], GAZE*[1, 1, sg]
        q = V-e
        off = q-(q@gz)[:, None]*gz
        i = np.where((np.linalg.norm(off, axis=1) < .0145) & (np.linalg.norm(q, axis=1) < .022))[0]
        p = e+off[i]+gz*.03
        for _ in range(24):
            p = p-gz*lids.at(p)[:, None]*.8
        d[i] = p+gz*.0006-V[i]
    out['blink'] = d
    return out


def extras(s):
    """눈알과 수염."""
    P, N, T, U, U2, base = [], [], [], [], [], 0
    for sg in (-1, 1):
        R = frame(GAZE*[1, 1, sg])
        th, ph = np.meshgrid(np.linspace(0, np.pi*.62, 15), np.linspace(0, 2*np.pi, 25), indexing='ij')
        d = np.stack([np.cos(th), np.sin(th)*np.sin(ph), np.sin(th)*np.cos(ph)], -1).reshape(-1, 3)
        bulge = 1+.05*np.maximum(0, d[:, :1]-.72)/.28       # 각막이 살짝 볼록하다
        P.append(EYE*[1, 1, sg]+(d*bulge@R.T)*EYE_R)
        N.append(d@R.T)
        U.append(d[:, [2, 1]]*.5+.5)
        U2.append(np.tile([sg, 0.], (len(d), 1)))
        i = np.arange(14*25).reshape(14, 25)[:, :-1].ravel()
        T.append(np.concatenate([np.stack([i, i+25, i+26], 1), np.stack([i, i+26, i+1], 1)])+base)
        base += len(d)
    V, T = np.concatenate(P), np.concatenate(T)
    N = np.concatenate(N)
    if (np.cross(V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]])*N[T[:, 0]]).sum() < 0:
        T = T[:, ::-1]
    yield 'Eyes', V, N, T, np.concatenate(U), np.concatenate(U2), 'head'
    rng = np.random.default_rng(4)
    P, N, T, U, base = [], [], [], [], 0
    hairs = []
    for sg in (-1, 1):
        for r in range(3):
            for c in range(4):
                at = np.array([.2590-.0036*c, .2832-.0030*r+.0004*c, (.0135+.0018*c)*sg])
                out = unit([-.10-.22*c+rng.normal()*.05, .24-.26*r+rng.normal()*.05, 1.*sg])
                hairs.append((at, out, .034+.0085*c+rng.uniform(-.004, .004), .00036))
        for c in range(3):
            hairs.append((np.array([.2395-.002*c, .3185, (.0150+.003*c)*sg]), unit([.35-.2*c, 1, .35*sg]), .026-.004*c, .00026))
    for at, out, L, wide in hairs:
        t = np.linspace(0, 1, 9)[:, None]
        line = at+out*L*t+np.array([-.010, -.012, 0])*t*t*(L/.05)
        for side in (np.array([0, 1., 0]), unit(np.cross(out, [0, 1., 0]))):
            q = np.concatenate([line-side*wide*(1-t*.9), line+side*wide*(1-t*.9)])
            i = np.arange(8)
            P.append(q)
            N.append(np.tile([0., 1, 0], (18, 1)))
            U.append(np.concatenate([t, t], 0)*[1, 0]+0.)
            T.append(np.concatenate([np.stack([i, i+1, i+10], 1), np.stack([i, i+10, i+9], 1)])+base)
            base += 18
    yield 'Whiskers', np.concatenate(P), np.concatenate(N), np.concatenate(T), np.concatenate(U), None, 'head'
