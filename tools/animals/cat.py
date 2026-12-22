"""동네 고양이. 실제 집고양이 치수(어깨 높이 25 cm, 머리에서 엉덩이까지 46 cm, 꼬리 27 cm)를 뼈대로 삼고 그 위에 살과 긴 털을 두껍게 얹는다."""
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
WIDE = .008                                           # 몸이 굵은 만큼 다리 사이를 벌린다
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
        BONES.append((name+side, parent if parent in ('chest', 'pelvis') else parent+side, (x, y, (z+WIDE)*s)))
NAMES = [b[0] for b in BONES]
REST = {b[0]: np.array(b[2], float) for b in BONES}

EYE = np.array([.2350, .3005, .0225])
EYE_R = .0142
BIG = EYE_R/.0112                                    # 눈 둘레 치수의 배율
GAZE = unit([1, .02, .40])
FUR = .028                                           # 가장 긴 털. CatFur.gdshader 의 tall 과 같다
# 얼굴은 실제 크기로 빚은 뒤 목 관절을 중심으로 키워 붙인다. 무늬와 셰이더는 키우기 전 자리로 계산한다.
PIVOT, SIZE, SHIFT = np.array([.186, .296, 0]), 1.36, np.array([-.016, -.002, 0])


def grown(p):
    return (np.asarray(p, float)-PIVOT)*SIZE+PIVOT+SHIFT


def shrunk(p, share):
    return p+share[:, None]*((p-PIVOT-SHIFT)/SIZE+PIVOT-p)


def body():
    s = Sculpt()
    add = s.add
    s.pair = {1: .040, 2: .050, 3: .055, 4: .026}
    # 몸통: 어깨에서 엉덩이까지 굴곡 없이 이어지는 통. 뼈마디는 살 속에 묻는다
    add('pelvis', (-.150, .186, 0), (-.110, .182, 0), .078, .087, k=.04, squash=(1, 1, 1.03))
    add('loin', (-.110, .182, 0), (-.040, .179, 0), .087, .092, k=.04, squash=(1, 1, 1.05))
    add('back', (-.040, .179, 0), (.030, .181, 0), .092, .090, k=.04, squash=(1, 1, 1.05))
    add('chest', (.030, .181, 0), (.092, .192, 0), .090, .081, k=.04, squash=(1, 1, 1.02))
    add('chest', (.116, .196, 0), radii=(.052, .066, .068), k=.04)
    add('neck', (.098, .220, 0), (.142, .256, 0), .076, .069, k=.05)
    add('nape', (.138, .256, 0), (.170, .282, 0), .066, .058, k=.04)
    add('loin', (-.055, .150, 0), radii=(.080, .066, .080), k=.04)           # 처진 뱃살
    # 머리: 이마도 볼도 둥글고 주둥이는 짧다
    G = 4
    add('head', (.200, .3035, 0), radii=(.044, .0395, .0480), k=.02, group=G)
    add('head', (.219, .3150, 0), radii=(.029, .0250, .034), k=.018, group=G)
    for z in (-1, 1):
        add('head', (.211, .2850, .0300*z), radii=(.031, .0290, .0265), k=.022, group=G)      # 볼
        add('head', (.2380, .3160, .0195*z), radii=(.0135, .0075, .0150), k=.012, group=G)       # 눈두덩
        add('head', (.2510, .2800, .0092*z), radii=(.0140, .0108, .0128), k=.009, group=G)      # 수염 자리
        add('head', (.2375, .2885, .0205*z), radii=(.013, .0070, .0120), k=.012, group=G)       # 눈 밑
    add('head', (.232, .3165, 0), (.2560, .2935, 0), .0130, .0072, k=.014, group=G)              # 콧등
    add('head', (.2608, .2886, 0), radii=(.0042, .0034, .0052), k=.0035, group=G)                 # 코
    add('head', (.2445, .2696, 0), radii=(.0135, .0085, .0125), k=.009, group=G)                 # 턱
    add('head', (.220, .270, 0), radii=(.027, .0175, .028), k=.018, group=G)
    for z in (-1, 1):
        # 윗입술 가운데 골과 입꼬리
        add('head', (.2673, .2838, 0), (.2628, .2738, 0), .0006, .0006, k=.0030, op='cut')
        for p, q in (((.2640, .2746, 0), (.2615, .2714, .0062*z)), ((.2615, .2714, .0062*z), (.2520, .2748, .0132*z))):
            add('head', p, q, .0004, .0004, k=.0020, op='cut')          # ω 꼴 입
        add('head', (.2666, .2879, .0030*z), (.2648, .2873, .0050*z), .0008, .0006, k=.0012, op='cut')
        # 눈구멍: 눈알이 살짝 묻힌 둥근 아몬드꼴
        R = frame(GAZE*[1, 1, z])
        e = EYE*[1, 1, z]
        tilt = np.deg2rad(8)*z
        cs, sn = np.cos(tilt), np.sin(tilt)
        R = R @ np.array([[1, 0, 0], [0, cs, -sn], [0, sn, cs]]).T
        add('head', e+R[:, 0]*.0085*BIG, radii=(.0165*BIG, .0082*BIG, .0099*BIG), axes=R, k=.0025, op='cut')
        s.blobs[-1].eye = True
        # 귀: 앞이 파인 작고 통통한 세모 조각
        side = 'R' if z > 0 else 'L'
        base, tip = np.array([.196, .3275, .0290*z]), np.array([.200, .3590, .0425*z])
        up = unit(tip-base)
        fwd = np.array([.80, 0, .60*z])
        fwd = unit(fwd-up*(fwd@up))
        E = np.stack([fwd, up, np.cross(fwd, up)], 1)
        mid = base+(tip-base)*.50
        flat = dict(axes=E, squash=(.42, 1, 1))
        add('ear'+side, base-up*.006, mid, .0235, .0142, k=.010, group=G, **flat)
        add('ear'+side, mid, tip, .0142, .0050, k=.005, group=G, **flat)
        # 귓속은 앞쪽 살만 걷어 낸다
        add('ear'+side, base+fwd*.0085+up*.004, mid+fwd*.0066, .0185, .0108, k=.002, op='cut', **flat)
        add('ear'+side, mid+fwd*.0066, tip+fwd*.0042-up*.006, .0108, .0014, k=.002, op='cut', **flat)
    for b in s.blobs:
        if b.bone[:3] in ('hea', 'ear'):
            b.grow(grown, SIZE)
    # 다리: 굵고 짧은 기둥. 위쪽은 몸통 살에 묻힌다
    for z, side in ((-1, 'L'), (1, 'R')):
        P = lambda x, y, w: np.array([x, y, (w+WIDE)*z])
        g = 2
        add('scapula'+side, P(.080, .222, .024), P(.112, .186, .030), .036, .036, k=.03, group=g)
        add('arm'+side, P(.112, .182, .030), P(.084, .142, .035), .0380, .0330, k=.03, group=g)
        add('forearm'+side, P(.082, .138, .036), P(.093, .052, .037), .0325, .0215, k=.016, group=g)
        add('hand'+side, P(.093, .050, .037), P(.098, .022, .037), .0215, .0195, k=.012, group=g)
        add('hand'+side, P(.104, .0165, .037), radii=(.0235, .0165, .0215), k=.012, group=g)
        for i, w in enumerate((-.0140, -.0049, .0049, .0140)):
            f = .1225 if i in (1, 2) else .1160
            add('fingers'+side, P(f-.004, .0125, .037+w*.95), P(f+.0025, .0098, .037+w*1.03), .0084, .0076, k=.0045, group=g)
        g = 3
        add('thigh'+side, P(-.136, .182, .024), P(-.112, .138, .034), .062, .050, k=.04, group=g, squash=(1, 1, .84))
        add('shin'+side, P(-.110, .130, .037), P(-.172, .078, .039), .0440, .0260, k=.03, group=g, squash=(1, 1, .9))
        add('foot'+side, P(-.180, .077, .041), P(-.174, .026, .041), .0225, .0195, k=.016, group=g)
        add('foot'+side, P(-.164, .0160, .041), radii=(.0255, .0155, .0195), k=.012, group=g)
        for i, w in enumerate((-.0128, -.0045, .0045, .0128)):
            f = -.1435 if i in (1, 2) else -.1500
            add('toes'+side, P(f-.004, .0120, .041+w*.95), P(f+.0025, .0094, .041+w*1.03), .0079, .0071, k=.0045, group=g)
    # 굵은 넓적다리와 윗팔이 걸을 때 뱃살을 끌고 가지 않게 한다
    for b in s.blobs:
        b.shy = {'thigh': .030, 'scapula': .020, 'arm': .020, 'shin': .008}.get(b.bone[:-1], 0)
    # 꼬리
    n = len(TAIL)-1
    for i in range(n):
        r = lambda j: .0215-.0040*j/n
        a, b = TAIL[i], TAIL[i+1]
        add(f'tail{i+1}', (*a, 0), (*b, 0), r(i), r(i+1), k=.0008, group=1)
    add('pelvis', (-.185, .214, 0), (-.228, .222, 0), .040, .022, k=.03, group=1)
    return s


def grid(fine=1.):
    f = fine
    xs = spaced([(-.475, .0040*f), (-.20, .0036*f), (.05, .0034*f), (.14, .0028*f), (.19, .0018*f), (.315, .0017*f)])
    ys = spaced([(-.006, .0018*f), (.024, .0020*f), (.05, .0034*f), (.22, .0032*f), (.250, .0018*f), (.345, .0017*f), (.405, .0020*f)])
    zp = spaced([(0, .0017*f), (.062, .0019*f), (.080, .0028*f), (.125, .0034*f)])
    return xs, ys, np.concatenate([-zp[:0:-1]-0, zp])-.0003



# ---------------------------------------------------------------- 자세
def stand():
    p = dict(at=(0, 0, 0), pelvis=(0, 0, 0), loin=(0, 0, 0), back=(0, 0, 0), chest=(0, 0, 0), neck=(0, 0, 0), head=(0, 0, 0),
             tail=(0, 0, 0, 0, 0, 0), ears=(0, 0), scapL=0, scapR=0, breath=0, blink=0, sit=0, loaf=0, curl=0)
    for side, z in (('L', -1), ('R', 1)):
        p['fore'+side] = (.103, .013, (.037+WIDE)*z, 0, 0)
        p['hind'+side] = (-.168, .013, (.042+WIDE)*z, 0, 0)
    return p


def pose(**k):
    p = stand()
    p.update(k)
    return p


def sitting(**k):
    return pose(**{**dict(at=(.030, -.108, 0), pelvis=(36, 0, 0), loin=(-2, 0, 0), back=(-12, 0, 0), chest=(-12, 0, 0), neck=(8, 0, 0),
        tail=(-14, 34, 0, 0, 24, 0), sit=1,
        foreL=(.108, .013, -.024, 0, 0), foreR=(.108, .013, .024, 0, 0),
        hindL=(-.022, .021, -.082, 66, 16), hindR=(-.022, .021, .082, 66, -16)), **k})


def loafing(**k):
    return pose(**{**dict(at=(.034, -.110, 0), pelvis=(34, 0, 0), loin=(-12, 0, 0), back=(-22, 0, 0), chest=(-14, 0, 0), neck=(20, 0, 0),
        tail=(-22, 40, 0, 0, 22, 0), loaf=1,
        foreL=(.092, .027, -.022, -112, 10), foreR=(.092, .027, .022, -112, -10),
        hindL=(-.034, .021, -.080, 66, 6), hindR=(-.034, .021, .080, 66, -6)), **k})


def curling(**k):
    return pose(**{**dict(at=(.02, -.082, .03), pelvis=(6, 26, 6), loin=(0, -28, 0), back=(0, -38, 0), chest=(-4, -42, 0), neck=(-34, -48, 0), head=(-20, -186, 16),
        tail=(-14, 26, 0, 1, 26, 0), curl=1, blink=1,
        foreL=(-.005, .014, -.125, -50, -150), foreR=(.045, .014, -.135, -40, -150),
        hindL=(-.070, .021, -.105, 66, -40), hindR=(-.030, .021, -.060, 66, -46)), **k})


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
    p['foreR'] = np.array([x+up*.125-.030*wipe, y+up*(.183+.010*wave(t, 14)*lick+.050*wipe+.018*wave(t, 7)*wipe), z-.012*up+.040*wipe, -70*up-20*wipe, -24*up])
    p['head'] = np.array([-26*up+5*wave(t, 14, .2)*lick, 6*up, 10*up+12*wipe])
    p['neck'] = p['neck']+[-22*up, 0, 0]
    p['at'] = p['at']+[-.004*up, 0, -.008*up]
    p['blink'] = up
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


def mouth(az):
    """입술 선의 높이. CatSkin.gdshader 와 같은 식이다."""
    return .2746-.0032*np.sin(np.pi*np.clip(az/.0125, 0, 1.15))


def paint(V, N, top, w):
    """정점마다 (줄무늬, 흰 털, 맨살, 털 길이), 눈가, 털이 눕는 방향."""
    face = (w*np.isin(top, [i for i, n in enumerate(NAMES) if n[:3] in ('hea', 'ear')])).sum(1)
    V = shrunk(V, face)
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
    bars = np.sin((x+warp+(y-.2)*.30)*2*np.pi/.034+.4*np.sin(x*23))
    bars = step(.0, .95, bars+.45*np.sin(y*70+x*31))*step(.105, .165, y)
    spine = .66*step(.018, .004, az)*step(.215, .240, y)
    tr = np.maximum(bars*(1-.35*step(.05, .02, az)), spine)
    along = np.where(fore > hind, y, y*.8-x*.6)
    rings = step(.35, .80, np.sin((along+.002*np.sin(z*200))*2*np.pi/.030))*step(.028, .055, y)
    rt = np.maximum(step(.10, .55, np.sin(x*2*np.pi/.040)), step(-.425, -.440, x))
    # 이마의 M, 눈꼬리에서 볼로 가는 줄
    q = A-EYE
    m = np.maximum.reduce([step(.0030, .0012, np.abs(az-c-.10*(x-.225)))*step(.2475, .2405, x)*step(.311, .317, y)*step(.175, .190, x) for c in (.0012, .0085, .0165)])
    m = np.maximum(m, step(.0032, .0012, np.abs(q[:, 1]-.30*q[:, 0]*-1-.002))*step(-.008, -.012, q[:, 0]))
    m = np.maximum(m, step(.0032, .0012, np.abs(q[:, 1]+.016-.25*q[:, 0]))*step(-.004, -.010, q[:, 0])*step(-.05, -.04, q[:, 0]))

    low = leg*step(.175, .135, y)
    stripe = (trunk+leg-low)*tr+low*rings+tail*rt+head*m*.72+ear*.35
    # 흰 자리: 주둥이, 턱, 가슴, 배, 발
    muzzle = step(.004, -.004, near(A, (.251, .277, .0085), .0165))
    bib = step(.265, .235, y)*step(.095, .135, x)*step(.060, .030, az)*(1-head*.0)
    belly = step(.128, .104, y)*step(.075, .045, az)*trunk*(1-.8*part('thigh'))
    socks = step(.050, .030, y)*leg
    chin = step(.274, .268, y)*step(.205, .225, x)*head
    glow = np.maximum(step(.0055, .0025, near(A*[1, 1.5, 1], (.2385, .3185*1.5, .0190), .0070)), step(.006, .002, near(A*[1, 1.4, 1], (.2395, .2895*1.4, .0220), .0075)))*head
    white = np.clip(np.maximum.reduce([glow*.47, muzzle, bib*(1-leg*.6), belly, socks, chin]), 0, 1)
    # 맨살: 코, 귓속, 발바닥
    nose = step(.0008, -.0008, near(A*[1, 1.25+0*x[0], .80]+np.stack([0*x, 0*x, np.maximum(0, .2886-y)*.55], 1), (.2636, .2893*1.25, 0), .0041))
    # 귓속: 귀 앞면의 가장자리를 남긴 세모
    foot, tip = np.array([.196, .3275, .0290]), np.array([.200, .3590, .0425])
    up = unit(tip-foot)
    fr = unit(np.array([.80, 0, .60])-up*(np.array([.80, 0, .60])@up))
    r, tall = A-foot, np.linalg.norm(tip-foot)
    t = r@up/tall
    inner = np.clip(ear*1.6-.2, 0, 1)*step(.05, .40, (N*[1, 1, 1]*np.stack([fr[0]+0*x, fr[1]+0*x, fr[2]*np.sign(z)], 1)).sum(1))
    inner *= step(.0, .0035, .0172*(1-t)-.0012-np.abs(r@np.cross(fr, up)))*step(.02, .16, t)
    pads = step(-.80, -.93, N[:, 1])*step(.006, .003, y)
    bare = np.clip(np.maximum.reduce([nose, inner*.60, pads]), 0, 1)
    rimd = np.linalg.norm((q-GAZE*(q@GAZE)[:, None])*[1, 1.08, 1]/BIG, axis=1)
    front = step(.028, .020, np.linalg.norm(q, axis=1))
    rim = step(.0109, .0100, rimd)*front
    ruff = part('neck', 'nape')+part('chest')*step(.03, .10, x)
    length = trunk*.0190+leg*(.0062+.0080*step(.06, .12, y))+tail*.0190+head*.0125+ear*.0022
    length += .0065*np.clip(ruff, 0, 1)*trunk+.0040*belly
    length = np.where(y < .04, length*(.45+.55*step(.012, .04, y)), length)
    # 볼은 북실북실하고 콧등과 눈 앞은 짧다
    length *= 1-.80*head*step(.214, .243, x)*step(.036, .024, az)
    length *= 1-step(.0150, .0119, rimd)*front
    length *= 1-.74*step(.006, -.003, near(A, (.253, .279, .009), .0145))
    lip = np.abs(y-mouth(az))
    length *= 1-step(.0024, .0010, lip)*step(.0150, .0135, az)*step(.244, .249, x)*head
    length *= 1-np.clip(nose+pads+inner*.85, 0, 1)
    length += inner*step(.42, .10, t)*.0030
    length = np.minimum(length, FUR)
    # 털이 눕는 방향
    F = trunk[:, None]*np.array([-1, -.30, 0])+leg[:, None]*np.array([-.15, -1, 0])+tail[:, None]*np.array([-1, -.25, 0])
    F += head[:, None]*unit(V-np.array([.285, .292, 0]))+ear[:, None]*np.array([-.1, 1, 0])
    F -= N*(F*N).sum(1)[:, None]
    return np.stack([np.clip(stripe, 0, 1), white, bare, length/FUR], 1), rim, unit(F+N*1e-4), V


# ---------------------------------------------------------------- 만들기 도구에 넘기는 것
LEVELS = [('Skin', 1.5), ('Fur', 2.3)]
SKIN = dict(reach=.012, rounds=30)                    # 살이 두꺼워 관절 둘레를 넓게 나눠 갖는다
FLIP = False
FPS = 15
MOVER = 'pelvis'


def extra_shapes(s, V, N, top, w):
    """숨쉬기와 눈 감기."""
    x, y, z = V.T
    swell = step(.020, -.03, near(V*[.55, 1, 1], (-.01*.55, .180, 0), .090))
    out = {'breath': N*swell[:, None]*.0022}
    lids = Sculpt()
    lids.pair = s.pair
    lids.blobs = [b for b in s.blobs if not getattr(b, 'eye', False)]
    d = np.zeros_like(V)
    for sg in (-1, 1):
        e, gz = grown(EYE*[1, 1, sg]), GAZE*[1, 1, sg]
        q = V-e
        off = q-(q@gz)[:, None]*gz
        i = np.where((np.linalg.norm(off, axis=1) < .0145*BIG*SIZE) & (np.linalg.norm(q, axis=1) < .022*BIG*SIZE))[0]
        p = e+off[i]+gz*.04
        for _ in range(24):
            p = p-gz*lids.at(p)[:, None]*.8
        # 눈꺼풀이 볼록한 눈알 앞을 지나게 한다
        ball = EYE_R*SIZE*1.10
        ahead = np.sqrt(np.maximum(ball**2-(off[i]**2).sum(1), 0))
        depth = np.maximum((p-e)@gz+.0006, ahead)
        d[i] = e+off[i]+gz*depth[:, None]-V[i]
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
        P.append(grown(EYE*[1, 1, sg]+(d*bulge@R.T)*EYE_R))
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
                at = np.array([.2560-.0036*c, .2828-.0030*r+.0004*c, (.0135+.0018*c)*sg])
                out = unit([-.10-.22*c+rng.normal()*.05, .24-.26*r+rng.normal()*.05, 1.*sg])
                hairs.append((at, out, .034+.0085*c+rng.uniform(-.004, .004), .00036))
        for c in range(3):
            hairs.append((np.array([.2375-.002*c, .3195, (.0165+.003*c)*sg]), unit([.35-.2*c, 1, .35*sg]), .026-.004*c, .00026))
    for at, out, L, wide in hairs:
        t = np.linspace(0, 1, 9)[:, None]
        line = at+out*L*t+np.array([-.010, -.012, 0])*t*t*(L/.05)
        for side in (np.array([0, 1., 0]), unit(np.cross(out, [0, 1., 0]))):
            q = np.concatenate([line-side*wide*(1-t*.9), line+side*wide*(1-t*.9)])
            i = np.arange(8)
            P.append(grown(q))
            N.append(np.tile([0., 1, 0], (18, 1)))
            U.append(np.concatenate([t, t], 0)*[1, 0]+0.)
            T.append(np.concatenate([np.stack([i, i+1, i+10], 1), np.stack([i, i+10, i+9], 1)])+base)
            base += 18
    yield 'Whiskers', np.concatenate(P), np.concatenate(N), np.concatenate(T), np.concatenate(U), None, 'head'
