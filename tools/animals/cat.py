"""동네 고양이 다섯 종류. 뼈대와 동작은 함께 쓰고 체형·얼굴·귀·털·꼬리는 BREEDS 에서 저마다 정한다.

실제 집고양이 치수(어깨 높이 25 cm, 머리에서 엉덩이까지 46 cm, 꼬리 27 cm)를 뼈대로 삼고 그 위에 살과 긴 털을 두껍게 얹는다."""
import sys

import numpy as np
from sculpt import Sculpt, normals, unit, spaced, surface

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
TAILPATH = [(-.190, .232), (-.222, .226), (-.255, .212), (-.288, .196), (-.322, .184), (-.356, .177), (-.390, .175), (-.424, .178), (-.456, .184)]
FORE = [('scapula', 'chest', (.092, .246, .026)), ('arm', 'scapula', (.128, .178, .040)), ('forearm', 'arm', (.076, .134, .041)),
        ('hand', 'forearm', (.094, .040, .037)), ('fingers', 'hand', (.103, .013, .037))]
HIND = [('thigh', 'pelvis', (-.146, .208, .036)), ('shin', 'thigh', (-.098, .132, .048)), ('foot', 'shin', (-.188, .074, .042)),
        ('toes', 'foot', (-.168, .013, .042))]
GAZE = unit([1, .02, .40])
PIVOT = np.array([.186, .296, 0])

# 종류마다 다른 점. 적지 않은 값은 BASE 를 따른다.
BASE = dict(
    girth=1., tall=0., neck=1., limb=1., wide=.008,           # 몸통 굵기, 다리 길이에 더하는 값, 목·다리 굵기, 다리 사이
    head=(1.36, 1.36, 1.36), shift=(-.016, -.002, 0), cheek=0.,   # 머리 배율(앞뒤, 위아래, 좌우), 볼에 더하는 살
    ear=((.196, .3275, .0290), (.200, .3590, .0425), .0235), fold=0.,   # 귀 뿌리, 끝, 너비, 접힌 정도
    eye=(.2350, .3005, .0225), half=.0148, tilt=6., open=.98, heavy=.12,    # 눈 자리, 반너비, 눈꼬리 각도, 눈 높이, 처진 윗눈꺼풀
    tail=1., tail_r=(.0215, .0175),
    fur=.028, coat=.0190, ruff=.0065, tail_fur=.0190, cheek_fur=.0125, leg_fur=.0062, tuft=0.,
    # 성격. 눈꺼풀 기울기(+는 눈꼬리가 처져 순하고 -는 앞머리가 눌려 새침하다), 입꼬리(m), 평소 동공
    slant=0., smile=0., pupil=.80,
    # 몸가짐: 목 숙임, 머리(끄덕임, 돌림, 갸웃), 귀 돌림과 눕힘, 앉을 때 등 세우기, 설 때 꼬리 들기,
    # 두리번거림, 꼬리 까딱임, 귀 움직임, 눈 깜박이는 길이
    neck_down=0., look=(0, 0, 0), ear_turn=0., ear_lay=0., upright=0., tail_up=0., stir=1., flick=1., twitch=1., blink=1.,
)
BREEDS = {
    # 고등어: 통통한 동네 토박이
    # 붙임성 좋고 태평하다. 꼬리를 세우고 고개를 살짝 기울여 반긴다
    'tabby': dict(slant=.10, smile=.0013, pupil=.66, look=(3, 0, 5), tail_up=34., blink=1.5),
    # 삼색: 꼬리가 방울처럼 짧은 일본 고양이. 뚱뚱하고 볼이 통통하며 귀가 크고 눈꼬리가 올라갔다
    'calico': dict(girth=1.16, tall=.004, neck=1.08, limb=1.02, wide=.013, head=(1.33, 1.32, 1.40), shift=(-.014, .000, 0), cheek=.0035,
                   ear=((.196, .3285, .0270), (.199, .3700, .0400), .0240), half=.0148, tilt=7., open=.94, heavy=.10,
                   tail=.30, tail_r=(.0230, .0250), tail_fur=.0260, coat=.0165, cheek_fur=.0095,
                   # 새침하다. 턱을 들고 고개를 옆으로 돌린 채 곁눈으로 본다
                   slant=-.13, smile=-.0008, pupil=.52, neck_down=-5., look=(8, 17, 0), ear_turn=8., upright=5., stir=.6, flick=2., twitch=1.4),
    # 치즈: 목도리 털과 붓 같은 꼬리를 두른 큰 장모
    'ginger': dict(girth=1.06, neck=1.12, limb=1.08, wide=.011, head=(1.36, 1.38, 1.44), cheek=.0035,
                   ear=((.196, .3270, .0300), (.199, .3560, .0425), .0230), half=.0146, tilt=5., open=.92, heavy=.38,
                   tail=1.04, tail_r=(.0240, .0230), fur=.046, coat=.0290, ruff=.0170, tail_fur=.0420, cheek_fur=.0230, leg_fur=.0095, tuft=.012,
                   # 느긋한 대장. 목을 묻고 반쯤 감은 눈으로 거의 움직이지 않는다
                   slant=.16, smile=.0003, pupil=.60, neck_down=11., look=(-3, 0, 0), ear_lay=7., upright=-4., stir=.4, flick=.35, twitch=.4, blink=2.6),
    # 회색: 귀가 접힌 둥근 머리, 짧은 코, 벨벳처럼 빽빽한 털
    'grey': dict(girth=1.02, tall=-.010, neck=1.08, limb=1.10, wide=.010, head=(1.32, 1.42, 1.52), shift=(-.022, -.006, 0), cheek=.0045,
                 ear=((.193, .3355, .0275), (.2240, .3385, .0400), .0215), fold=1., eye=(.2350, .3000, .0232), half=.0150, tilt=3., open=1.02, heavy=.06,
                 tail=.86, tail_r=(.0230, .0205), coat=.0145, ruff=.0020, tail_fur=.0145, cheek_fur=.0095,
                 # 겁이 많고 순하다. 몸을 낮추고 올려다보며 작게 자주 두리번거린다
                 slant=.20, smile=-.0003, pupil=.84, neck_down=13., look=(5, -5, -4), ear_lay=9., upright=-7., tail_up=-10., stir=.7, flick=.5, twitch=1.6),
    # 검정: 날렵한 단모. 다리와 꼬리가 길고 귀가 크다
    'black': dict(girth=.77, tall=.034, neck=.78, limb=.80, wide=.000, head=(1.26, 1.20, 1.14), shift=(-.006, .004, 0),
                  ear=((.196, .3275, .0275), (.199, .3700, .0420), .0275), half=.0146, tilt=10., open=.88, heavy=.12,
                  tail=1.16, tail_r=(.0150, .0110), coat=.0085, ruff=.0010, tail_fur=.0090, cheek_fur=.0060, leg_fur=.0045,
                  # 호기심이 많다. 목을 빼고 고개를 갸웃하며 귀를 앞으로 세운다
                  slant=-.05, smile=.0005, pupil=.42, neck_down=8., look=(9, 0, 13), ear_turn=-8., upright=3., tail_up=12., stir=1.7, flick=1.6, twitch=1.5, blink=.8),
}
FLOOR, HIP = .03, .15                                 # 이 사이가 늘거나 줄어 다리 길이가 달라진다


def lift(p):
    p = np.array(p, float)
    p[..., 1] += C['tall']*np.clip((p[..., 1]-FLOOR)/(HIP-FLOOR), 0, 1)
    return p


def lowered(p):
    p = np.array(p, float)
    p[..., 1] -= C['tall']*np.clip((p[..., 1]-FLOOR)/(HIP+C['tall']-FLOOR), 0, 1)
    return p


# 얼굴은 실제 크기로 빚은 뒤 목 관절을 중심으로 키워 붙인다. 무늬와 셰이더는 키우기 전 자리로 계산한다.
def grown(p):
    return (np.asarray(p, float)-PIVOT)*SIZE+PIVOT+SHIFT


def home(p, share):
    """실제 자리 → 다리 길이와 머리 크기를 되돌린 자리."""
    return lowered(p)*(1-share[:, None])+share[:, None]*((p-PIVOT-SHIFT)/SIZE+PIVOT)


def use(key):
    """이제부터 만들 고양이 종류를 고른다."""
    global C, SIZE, SHIFT, EYE, FUR, WIDE, TAIL, BONES, NAMES, REST, LOOK, FIT
    C = {**BASE, **BREEDS[key]}
    SIZE = np.array(C['head'])
    SHIFT = np.array(C['shift'])+[0, C['tall'], 0]
    EYE, FUR, WIDE = np.array(C['eye']), C['fur'], C['wide']
    at = np.array(TAILPATH[0])
    TAIL = [tuple(at+(np.array(p)-at)*C['tail']) for p in TAILPATH]
    BONES = list(SPINE)
    for i, (x, y) in enumerate(TAIL[:-1]):
        BONES.append((f'tail{i+1}', f'tail{i}' if i else 'pelvis', (x, y, 0)))
    for s, side in ((-1, 'L'), (1, 'R')):
        for name, parent, (x, y, z) in FORE+HIND:
            BONES.append((name+side, parent if parent in ('chest', 'pelvis') else parent+side, (x, y, (z+WIDE)*s)))
    BONES = [(n, q, tuple(lift(p)) if q else p) for n, q, p in BONES]
    for s, side in ((-1, 'L'), (1, 'R')):
        BONES.append((f'ear{side}', 'head', tuple(grown(np.array(C['ear'][0])*[1, 1, s]))))
    NAMES = [b[0] for b in BONES]
    REST = {b[0]: np.array(b[2], float) for b in BONES}
    LOOK = dict(fur=FUR, eye=EYE.tolist(), half=C['half'], tilt=C['tilt'], open=C['open'], heavy=C['heavy'], slant=C['slant'], smile=C['smile'], pupil=C['pupil'], pace=WALK['speed'])
    FIT = {'sit': (-.108, 36, -14), 'loaf': (-.110, 34, -22), 'curl': (-.082, 6, -14)}
    fit()


def fit():
    """배가 땅에 닿고 앞발이 땅에 닿는 앉은 높이와 기울기, 꼬리가 바닥에 놓이는 각도를 찾는다."""
    import rig
    from sculpt import skin
    me = sys.modules[__name__]
    s = body()
    V, T = surface(s, *grid(3.))
    top, w = skin(s, V, T, NAMES, **SKIN)

    def lows(p, *keys):
        P = rig.placed(me, *rig.solve(me, p))
        A, _ = rig.deform(V, P, NAMES, top, w)
        mine = (w*np.isin(top, [i for i, n in enumerate(NAMES) if n.startswith(keys)])).sum(1) > .9
        return A[mine, 1].min()

    def reach(p):
        _, J = rig.solve(me, p)
        ankle = np.array(p['foreL'][:3])-(REST['fingersL']-REST['handL'])
        return np.linalg.norm(J['armL']-ankle)/(np.linalg.norm(REST['forearmL']-REST['armL'])+np.linalg.norm(REST['handL']-REST['forearmL']))
    for name, fn, pitches in (('sit', sitting, (54, 48, 42, 36, 30, 24)), ('loaf', loafing, (34,)), ('curl', curling, (6,))):
        for pitch in pitches:
            h = 0.
            for _ in range(3):
                FIT[name] = (h, pitch, 30)
                h -= lows(fn(), 'pelvis', 'loin', 'back', 'chest')
            FIT[name] = (h, pitch, 30)
            if name != 'sit' or reach(fn()) < .985:
                break
        for tail in range(40, -64, -6):
            FIT[name] = (h, pitch, tail)
            if name == 'curl' or lows(fn(), 'tail') < .012:
                break
        if name == 'curl':
            FIT[name] = (h, pitch, -14)
    # 털 고를 때 앞발이 가는 자리: 입 앞과 볼
    FIT['lick'] = FIT['wipe'] = np.zeros(3)
    P = rig.placed(me, *rig.solve(me, grooming(.3)))
    R, t = P['head']
    FIT['lick'] = R @ grown([.262, .274, 0])+t+[-.021, -.031, .014]
    FIT['wipe'] = R @ grown([.215, .300, .045])+t+[.010, -.020, -.006]
    print('fit', {k: np.round(v, 3).tolist() for k, v in FIT.items()})


def body():
    s = Sculpt()
    add = s.add
    s.pair = {1: .040, 2: .050, 3: .055, 4: .026}
    # 몸통: 어깨에서 엉덩이까지 굴곡 없이 이어지는 통. 뼈마디는 살 속에 묻는다
    f, n = C['girth'], C['neck']
    ball = lambda *q: tuple(np.array(q)*f)
    add('pelvis', (-.150, .186, 0), (-.110, .182, 0), .078*f, .087*f, k=.04, squash=(1, 1, 1.03))
    add('loin', (-.110, .182, 0), (-.040, .179, 0), .087*f, .092*f, k=.04, squash=(1, 1, 1.05))
    add('back', (-.040, .179, 0), (.030, .181, 0), .092*f, .090*f, k=.04, squash=(1, 1, 1.05))
    add('chest', (.030, .181, 0), (.092, .192, 0), .090*f, .081*f, k=.04, squash=(1, 1, 1.02))
    add('chest', (.116, .196, 0), radii=ball(.052, .066, .068), k=.04)
    add('neck', (.098, .220, 0), (.142, .256, 0), .076*n, .069*n, k=.05)
    add('nape', (.138, .256, 0), (.170, .282, 0), .066*n, .058*n, k=.04)
    add('loin', (-.055, .150+.030*(1-f), 0), radii=ball(.080, .066, .080), k=.04)           # 처진 뱃살
    # 머리: 이마도 볼도 둥글고 주둥이는 짧다
    G = 4
    add('head', (.200, .3035, 0), radii=(.044, .0395, .0480), k=.02, group=G)
    add('head', (.219, .3150, 0), radii=(.029, .0250, .034), k=.018, group=G)
    for z in (-1, 1):
        add('head', (.211, .2850, .0300*z), radii=(.031+C['cheek'], .0290+C['cheek'], .0265+C['cheek']), k=.022, group=G)      # 볼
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
        # 귀: 앞이 파인 작고 통통한 세모 조각
        side = 'R' if z > 0 else 'L'
        base, tip = np.array(C['ear'][0])*[1, 1, z], np.array(C['ear'][1])*[1, 1, z]
        wide = C['ear'][2]
        up = unit(tip-base)
        fwd = np.array([.80, 0, .60*z])
        if C['fold']:
            fwd = np.array([.45, .85, .35*z])            # 접혀 내려온 귀는 등이 위를 본다
        fwd = unit(fwd-up*(fwd@up))
        E = np.stack([fwd, up, np.cross(fwd, up)], 1)
        mid = base+(tip-base)*.50
        flat = dict(axes=E, squash=(.42+.16*C['fold'], 1, 1))
        add('ear'+side, base-up*.006, mid, wide, wide*.60, k=.010, group=G, **flat)
        add('ear'+side, mid, tip, wide*.60, .0050, k=.005, group=G, **flat)
        if not C['fold']:
            # 귓속은 앞쪽 살만 걷어 낸다
            add('ear'+side, base+fwd*.0085+up*.004, mid+fwd*.0066, wide*.79, wide*.46, k=.002, op='cut', **flat)
            add('ear'+side, mid+fwd*.0066, tip+fwd*.0042-up*.006, wide*.46, .0014, k=.002, op='cut', **flat)
    for b in s.blobs:
        if b.bone[:3] in ('hea', 'ear'):
            b.grow(grown, SIZE)
        else:
            b.grow(lift, 1.)
    first = len(s.blobs)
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
    for b in s.blobs[first:]:
        m = C['limb'] if b.bone[:-1] not in ('hand', 'fingers', 'foot', 'toes') else (1+C['limb'])/2
        b.ra, b.rb, b.radii = b.ra*m, b.rb*m, None if b.radii is None else b.radii*m
        b.grow(lift, 1.)
    # 굵은 넓적다리와 윗팔이 걸을 때 뱃살을 끌고 가지 않게 한다
    for b in s.blobs:
        b.shy = {'thigh': .045, 'scapula': .020, 'arm': .020, 'shin': .008}.get(b.bone[:-1], 0)*np.clip((C['girth']-.72)/.28, 0, 1)
    # 꼬리
    n = len(TAIL)-1
    for i in range(n):
        r = lambda j: C['tail_r'][0]+(C['tail_r'][1]-C['tail_r'][0])*j/n
        a, b = TAIL[i], TAIL[i+1]
        add(f'tail{i+1}', lift((*a, 0)), lift((*b, 0)), r(i), r(i+1), k=.0008, group=1)
    add('pelvis', lift((-.185, .214, 0)), lift((-.185-.043*f, .222, 0)), .040*f, r(0), k=.03, group=1)
    return s


def grid(fine=1.):
    f = fine
    end = TAIL[-1][0]-.03
    front, crown = grown([.272, 0, 0])[0]+.012, max(grown(C['ear'][1])[1], grown([0, .345, 0])[1])+.014
    chin, cheek = grown([0, .258, 0])[1], max(grown([0, 0, .070])[2], .115*C['girth']+.012)
    up = C['tall']
    xs = spaced([(end, .0042*f), (-.20, .0040*f), (.05, .0036*f), (.14, .0030*f), (.19, .0018*f), (front, .0016*f)])
    ys = spaced([(-.006, .0018*f), (.024, .0020*f), (.05, .0036*f), (.21+up, .0034*f), (chin, .0018*f), (.345+up, .0017*f), (crown, .0020*f)])
    zp = spaced([(0, .0017*f), (.060, .0019*f), (.080, .0028*f), (cheek+.012, .0036*f)])
    return xs, ys, np.concatenate([-zp[:0:-1]-0, zp])-.0003



# ---------------------------------------------------------------- 자세
def stand():
    p = dict(at=(0, 0, 0), pelvis=(0, 0, 0), loin=(0, 0, 0), back=(0, 0, 0), chest=(0, 0, 0), neck=(0, 0, 0), head=(0, 0, 0),
             tail=(0, 0, 0, 0, 0, 0), ears=(0, 0), lay=0, scapL=0, scapR=0, breath=0, blink=0, sit=0, loaf=0, curl=0)
    for side, z in (('L', -1), ('R', 1)):
        p['fore'+side] = (.103, .013, (.037+WIDE)*z, 0, 0)
        p['hind'+side] = (-.168, .013, (.042+WIDE)*z, 0, 0)
    return p


def pose(**k):
    p = stand()
    p.update(k)
    return p


def waiting():
    p = stand()
    p['tail'] = (C['tail_up'], 0, 0, 0, 0, 0)
    return p


def sitting(**k):
    return pose(**{**dict(at=(.030, FIT['sit'][0], 0), pelvis=(FIT['sit'][1], 0, 0), loin=(-2, 0, 0), back=(-12+C['upright']*.5, 0, 0), chest=(-12+C['upright']*.5, 0, 0), neck=(8, 0, 0),
        tail=(FIT['sit'][2], 34, 0, 0, 24, 0), sit=1,
        foreL=(.108, .013, -.024, 0, 0), foreR=(.108, .013, .024, 0, 0),
        hindL=(-.022+1.6*max(0, C['tall']), .021, -.082, 66, 16), hindR=(-.022+1.6*max(0, C['tall']), .021, .082, 66, -16)), **k})


def loafing(**k):
    return pose(**{**dict(at=(.034, FIT['loaf'][0], 0), pelvis=(FIT['loaf'][1], 0, 0), loin=(-12, 0, 0), back=(-22, 0, 0), chest=(-14, 0, 0), neck=(20, 0, 0),
        tail=(FIT['loaf'][2], 40, 0, 0, 22, 0), loaf=1,
        foreL=(.092, .027, -.022, -112, 10), foreR=(.092, .027, .022, -112, -10),
        hindL=(-.034+1.6*max(0, C['tall']), .021, -.080, 66, 6), hindR=(-.034+1.6*max(0, C['tall']), .021, .080, 66, -6)), **k})


def curling(**k):
    return pose(**{**dict(at=(.02, FIT['curl'][0], .03), pelvis=(FIT['curl'][1], 26, 6), loin=(0, -28, 0), back=(0, -38, 0), chest=(-4, -42, 0), neck=(-34, -48, 0), head=(-20, -186, 16),
        tail=(FIT['curl'][2], 26, 0, 1, 26, 0), curl=1, blink=1,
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


# 굵고 짧은 다리에 맞춘 잰걸음. 디딘 쪽으로 몸이 실리며 뒤뚱거린다
WALK = dict(seconds=.62, reach=.150, duty=.60)
WALK['speed'] = WALK['reach']/(WALK['duty']*WALK['seconds'])


def walking(t):
    p = stand()
    duty, reach = WALK['duty'], WALK['reach']
    for limb, side, at in (('hind', 'L', 0), ('fore', 'L', .22), ('hind', 'R', .5), ('fore', 'R', .72)):
        x, y, z, _, _ = p[limb+side]
        f = (t-at) % 1
        fore = limb == 'fore'
        x += -.006 if fore else .010
        z *= .90
        if f < duty:
            u = f/duty
            dx, rise = reach*(.5-u), 0
            heel = max(0, (u-.60)/.40)
            tilt = (-26 if fore else -34)*heel**1.6
            toe = tilt*.15
            y += .009*heel**2
        else:
            u = (f-duty)/(1-duty)
            # 뗄 때 뒤로 조금 끌리고 디디기 직전에 살짝 되돌아와 발이 미끄러지지 않는다
            dx = reach*(-.5+ease(u)+.05*np.sin(np.pi*u)*(2*u-1))
            rise = np.sin(np.pi*u**.80)*(.036 if fore else .026)
            tilt = -26*(1-u)**2-58*np.sin(np.pi*u)*(1-u*.5) if fore else -34*(1-u)**2+8*np.sin(np.pi*u)
            toe = tilt*.6
            y += .009*(1-u)**4
        p[limb+side] = (x+dx, y+rise, z, tilt, 0)
        p['toe_'+limb+side] = toe
        if fore:
            p['scap'+side] = 9*dx/(reach*.5)
    # 왼뒷발이 딛고 있는 때(0~.6)의 가운데에서 몸이 왼쪽으로 가장 실린다
    p['at'] = (.002*wave(t, 2, .30), -.004+.0050*wave(t, 2, .05), -.0075*wave(t, 1, -.05))
    p['pelvis'] = (1.2*wave(t, 2, .2), 5*wave(t, 1, .02), -4.5*wave(t, 1, -.02))
    p['loin'] = (0, -4*wave(t, 1, .04), 2.*wave(t, 1, -.02))
    p['back'] = (0, -3.5*wave(t, 1, .08), 2.*wave(t, 1, -.02))
    p['chest'] = (-1.4*wave(t, 2, .15), 1.5*wave(t, 1, .1), 2.5*wave(t, 1, .28))
    p['neck'] = (-10+1.5*wave(t, 2, .25), 1*wave(t, 1, .3), 0)
    p['head'] = (-3+1.8*wave(t, 2, .02), 1.2*wave(t, 1, .1), 1.2*wave(t, 1, .2))
    p['tail'] = (16+2*wave(t, 2, .3), 8*wave(t, 1, .1), 0, 5+.6*wave(t, 2, .1), 3*wave(t, 1, .80), 0)
    p['breath'] = .5+.5*wave(t, 2, .45)
    p['tail'] = np.array(p['tail'], float)+[C['tail_up'], 0, 0, 0, 0, 0]
    carry(p, .45)
    return p


def living(base, t, breaths=2, tail=1., head=1., poise=1.):
    """숨쉬고 두리번거리는 몸짓에 종류마다 다른 몸가짐을 얹는다. 잘 때는 얹지 않는다."""
    p = {k: np.array(v, float) for k, v in base.items()}
    p['breath'] = .5+.5*wave(t, breaths)
    p['neck'] = p['neck']+[.6*wave(t, breaths, .1), 0, 0]
    p['ears'] = np.array([16*bump(t, .33, .035)+5*wave(t), -14*bump(t, .71, .03)+4*wave(t, 1, .3)])*head*C['twitch']
    p['head'] = p['head']+np.array([1.6*wave(t, 1, .2), 5*wave(t, 1, .55), 1.5*wave(t, 1, .8)])*head*C['stir']
    p['tail'] = p['tail']+np.array([0, 2*wave(t, 1), 0, .6*wave(t, 2, .2), 1.4*wave(t, 1, .3), (9*bump(t, .5, .16)-7*bump(t, .62, .12))*C['flick']])*tail
    if base['blink'] == 0:
        p['blink'] = max(bump(t, .21, .018*C['blink']), bump(t, .80, .02*C['blink']))
        carry(p, poise)
    return p


def carry(p, k=1.):
    """종류마다 다른 머리·목·귀의 몸가짐."""
    p['neck'] = np.array(p['neck'], float)+[-C['neck_down']*k, 0, 0]
    p['head'] = np.array(p['head'], float)+np.array(C['look'], float)*k
    p['ears'] = np.array(p['ears'], float)+C['ear_turn']*k
    p['lay'] = C['ear_lay']*k


def grooming(t):
    """앞발을 들어 핥고 귀 뒤를 두 번 문지른다."""
    base = sitting()
    up = ease(min(1, t/.14))*ease(min(1, (1-t)/.14))
    p = living(base, t, 3, 1, 0, 1-up)
    held = p['head']*(1-up)
    lick = bump(t, .30, .16)
    wipe = bump(t, .66, .20)
    x, y, z, _, _ = base['foreR']
    way = min(1, 1.6*wipe)
    aim = FIT['lick']*(1-way)+FIT['wipe']*way+[0, .010*wave(t, 14)*lick+.018*wave(t, 7)*wipe, 0]
    p['foreR'] = np.concatenate([np.array([x, y, z])*(1-up)+aim*up, [-70*up-20*wipe, -24*up]])
    p['head'] = held+np.array([-26*up+5*wave(t, 14, .2)*lick, 6*up, 10*up+12*wipe])
    p['neck'] = p['neck']+[-22*up, 0, 0]
    p['at'] = p['at']+[-.004*up, 0, -.008*up]
    p['blink'] = up
    p['ears'] = p['ears']+[4.*up, 18*wipe]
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
    'idle': (6., True, lambda t: living(waiting(), t)),
    'walk': (WALK['seconds'], True, walking),
    'sit_down': (1.3, False, lambda t: between(living(waiting(), 0), living(sitting(), 0), t, DOWN)),
    'sit': (8., True, lambda t: living(sitting(), t, 3)),
    'stand_up': (1.1, False, lambda t: between(living(waiting(), 0), living(sitting(), 0), 1-t, DOWN)),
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


def eyeplane(A):
    """얼굴 위의 자리 → 눈 한가운데에서 잰 (눈꼬리 쪽, 위쪽). 반너비가 1. CatLids.gdshaderinc 와 같은 식이다."""
    out = unit(np.cross(GAZE, [0, 1, 0]))
    up = np.cross(out, GAZE)
    a, b = (A-EYE)@out/C['half'], (A-EYE)@up/C['half']
    s, k = np.sin(np.deg2rad(C['tilt'])), np.cos(np.deg2rad(C['tilt']))
    return a*k+b*s, b*k-a*s


def mouth(az):
    """입술 선의 높이. CatSkin.gdshader 와 같은 식이다."""
    return .2746-.0032*np.sin(np.pi*np.clip(az/.0125, 0, 1.15))+C['smile']*(az/.0125)**2


def paint(V, N, top, w):
    """정점마다 (줄무늬, 흰 털, 맨살, 털 길이), 눈가, 털이 눕는 방향."""
    face = (w*np.isin(top, [i for i, n in enumerate(NAMES) if n[:3] in ('hea', 'ear')])).sum(1)
    V = home(V, face)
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
    glow = np.maximum(step(.0055, .0025, near(A*[1, 1.5, 1], (EYE[0]+.0035, (EYE[1]+.0180)*1.5, EYE[2]-.0035), .0070)), step(.006, .002, near(A*[1, 1.4, 1], (EYE[0]+.0045, (EYE[1]-.0115)*1.4, EYE[2]-.0005), .0078)))*head
    white = np.clip(np.maximum.reduce([glow*.62, muzzle, bib*(1-leg*.6), belly, socks, chin]), 0, 1)
    # 맨살: 코, 귓속, 발바닥
    ex, ey = eyeplane(A)
    socket = np.hypot(ex, ey/.85)
    nose = step(.0008, -.0008, near(A*[1, 1.25+0*x[0], .80]+np.stack([0*x, 0*x, np.maximum(0, .2886-y)*.55], 1), (.2636, .2893*1.25, 0), .0041))
    # 귓속: 귀 앞면의 가장자리를 남긴 세모
    foot, tip = np.array(C['ear'][0]), np.array(C['ear'][1])
    up = unit(tip-foot)
    fr = unit(np.array([.80, 0, .60])-up*(np.array([.80, 0, .60])@up))
    r, tall = A-foot, np.linalg.norm(tip-foot)
    t = r@up/tall
    inner = np.clip(ear*1.6-.2, 0, 1)*step(.05, .40, (N*[1, 1, 1]*np.stack([fr[0]+0*x, fr[1]+0*x, fr[2]*np.sign(z)], 1)).sum(1))
    inner *= step(.0, .0035, .73*C['ear'][2]*(1-t)-.0012-np.abs(r@np.cross(fr, up)))*step(.02, .16, t)
    inner *= 1-C['fold']
    pads = step(-.80, -.93, N[:, 1])*step(.006, .003, y)
    bare = np.clip(np.maximum.reduce([nose, inner*.60, pads]), 0, 1)
    rim = 0*x
    ruff = part('neck', 'nape')+part('chest')*step(.03, .10, x)
    length = trunk*C['coat']+leg*(C['leg_fur']+(C['coat']-C['leg_fur'])*.65*step(.06, .12, y))+tail*C['tail_fur']+head*C['cheek_fur']+ear*.0022
    length += C['ruff']*np.clip(ruff, 0, 1)*trunk+.20*C['coat']*belly
    length = np.where(y < .04, length*(.45+.55*step(.012, .04, y)), length)
    # 볼은 북실북실하고 콧등과 눈 앞은 짧다
    length *= 1-(1-.0026/C['cheek_fur'])*head*step(.212, .243, x)*step(.038, .024, az)
    length *= 1-.80*step(1.42, 1.05, socket)*step(.215, .222, x)*head
    lip = np.abs(y-mouth(az))
    length *= 1-step(.0024, .0010, lip)*step(.0150, .0135, az)*step(.244, .249, x)*head
    length *= 1-np.clip(nose+pads+inner*.85, 0, 1)
    length += inner*step(.42, .10, t)*(.0030+C['tuft'])
    length += ear*C['tuft']*.8*step(.72, .95, t)                     # 귀 끝에 선 털
    length = np.minimum(length, FUR)
    # 털이 눕는 방향
    F = trunk[:, None]*np.array([-1, -.30, 0])+leg[:, None]*np.array([-.15, -1, 0])+tail[:, None]*np.array([-1, -.25, 0])
    F += head[:, None]*unit(V-np.array([.285, .292, 0]))+ear[:, None]*np.array([-.1, 1, 0])
    F -= N*(F*N).sum(1)[:, None]
    return np.stack([np.clip(stripe, 0, 1), white, bare, length/FUR], 1), rim, unit(F+N*1e-4), V


# ---------------------------------------------------------------- 만들기 도구에 넘기는 것
LEVELS = [('Skin', 1.9), ('Fur', 2.4), ('Shade', 4.6)]         # Shade 는 그림자만 드리우는 성긴 몸
SKIN = dict(reach=.012, rounds=30)                    # 살이 두꺼워 관절 둘레를 넓게 나눠 갖는다
FLIP = False
FPS = 15
MOVER = 'pelvis'


def extra_shapes(s, V, N, top, w):
    """숨쉬기."""
    swell = step(.020, -.03, near(V*[.55, 1, 1], (-.01*.55, .180+C['tall'], 0), .090*C['girth']))
    return {'breath': N*swell[:, None]*.0022}


MORPHS = {'Eyes': ['blink']}                         # 모양은 그대로이고 셰이더가 읽을 값만 싣는다


def extras(s):
    """눈알과 수염."""
    P, N, T, U, U2, base = [], [], [], [], [], 0
    k = np.linspace(-1.45, 1.45, 31)
    a, b = (m.ravel() for m in np.meshgrid(k, k, indexing='ij'))
    s0, c0 = np.sin(np.deg2rad(C['tilt'])), np.cos(np.deg2rad(C['tilt']))
    i = np.arange(31*31).reshape(31, 31)[:-1, :-1].ravel()
    for sg in (-1, 1):
        # 얼굴 살갗에 붙은 볼록한 막. 눈매는 셰이더가 이 막 위에 오려 낸다
        ahead = unit(GAZE*[1, 1, sg])
        out = unit(np.cross(GAZE, [0, 1, 0]))
        up = np.cross(out, GAZE)
        flat = EYE+((a*c0-b*s0)[:, None]*out+(b*c0+a*s0)[:, None]*up)*C['half']
        p = grown(flat*[1, 1, sg])+ahead*.03
        for _ in range(30):
            p = p-ahead*s.at(p)[:, None]*.8
        p = p+ahead*(.0007+.0046*np.maximum(0, 1-(a*a+b*b)/1.7)[:, None])
        t = np.concatenate([np.stack([i, i+31, i+32], 1), np.stack([i, i+32, i+1], 1)])
        n = normals(p, t)
        if (n@ahead).mean() < 0:
            n, t = -n, t[:, ::-1]
        P.append(p)
        N.append(n)
        T.append(t+base)
        U.append(np.stack([a, b], 1))
        U2.append(np.tile([sg, 0.], (len(p), 1)))
        base += len(p)
    V, T, N = np.concatenate(P), np.concatenate(T), np.concatenate(N)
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
