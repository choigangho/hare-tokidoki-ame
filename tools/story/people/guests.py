"""리조트의 손님들. 빚고 그리는 손은 cast.py 의 것을 그대로 쓴다.
    python3 tools/story/people/guests.py [이름 ...]      기본은 모두
수영장 손님은 모두 어른이고, 리조트에서 흔히 보는 긴 반바지와 래시가드 차림이다."""
import sys
from cast import *
import cast

def arms(start, r=(.050, .042, .030)):
    """짧은 소매 아래의 맨팔"""
    return lambda w: make('skin', lambda p: np.maximum(np.maximum(sleeve(p, *r, WRIST), start - .02 - mirror(p)[:, 0]), mirror(p)[:, 0] - WRIST + .04), (-.74, 1.34, -.14), (.74, 1.54, .04), .013, .3)
def shins(high, r=(.062, .050, .037)):
    return lambda w: bare(w, .05, r, high)

def shirt(s, c, skin, cuff=None, v=.0, hem=None):
    """앞이 막힌 웃옷. v 는 목이 파인 깊이"""
    s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .82)
    s.poly([(0, 1.49 - v), (.060, 1.52), (0, 1.60)], skin)
    if cuff: s.both('box', cuff - .035, 1.3, cuff, 1.6, shade(c, .78))
    if hem: s.both('box', 0, hem, .3, hem + .035, shade(c, .78))
def open_shirt(s, c, inner, d=.72):
    s.both('poly', [(0, 1.62), (.92, 1.62), (.92, 0), (0, 0)], c); s.folds(c, .82)
    s.poly([(0, .80), (.045, .80), (.060, 1.50), (0, 1.56)], inner); s.line([(.045, .80), (.060, 1.50)], shade(c, d), w=2)
def flowers(s, colors, seed, low=.82, n=60):
    r = np.random.default_rng(seed)
    for _ in range(n):
        x, y, side, c = r.uniform(-.50, .50), r.uniform(low, 1.52), int(r.integers(2)), colors[int(r.integers(len(colors)))]
        for a in range(5): s.dot(x + .016 * np.cos(a * 1.257), y + .016 * np.sin(a * 1.257), .011, c, side)
        s.dot(x, y, .007, 'e9d27a', side)
def trunks(s, c, y, skin, band=None):
    s.both('box', 0, 0, .3, .98, skin); s.both('box', 0, y, .4, .98, c); s.both('box', 0, y, .4, y + .025, shade(c, .7))
    s.both('line', [(.03, .80), (.10, .70)], shade(c, .75)); s.both('line', [(.13, .72), (.08, .62)], shade(c, .75))
    if band: s.both('box', .13, y, .3, .98, band)
def sandals(s, skin, c, sole='3a2c22'):
    shoe_paint(s, skin, sole); s.both('box', 0, .050, .3, .072, c)
def sneaker(s, c, sole='e6e2d6'): shoe_paint(s, c, sole)

# ---------------------------------------------------------------- 그림
def p_girl(s, w):
    k = w['face']['skin']; c = '7fb0c4'; shirt(s, c, k, .40, .01); s.both('box', 0, .0, .4, 1.00, 'e8e2d2')
    for x in (-.16, -.08, 0, .08, .16): s.both('line', [(x * .8, .98), (x * 1.3, .5)], 'c9c0ac', twin=False)
    for x, y, h in ((-.05, 1.23, .05), (.05, 1.23, .05), (0, 1.20, .055)): s.dot(x, y, h, 'f1ead8')
    s.dot(0, 1.22, .030, 'e8b23a')
    s.both('box', 0, 0, .3, .26, 'f3efe6'); shoe_paint(s, '3f6f8f', 'ece6d8', .08)
def p_village_girl(s, w):
    k = w['face']['skin']; c = 'c9b7c6'; shirt(s, c, k, WRIST, .03); s.line([(0, 1.46), (0, .80)], shade(c, .72), twin=False)
    for y in np.arange(.86, 1.46, .09):
        for x in (.05, .14, .23): s.dot(x + .03 * (int(y * 100) % 2), y, .010, 'a4576a', twin=True); s.dot(x, y + .04, .010, 'a4576a', 1, True)
    slacks(s, c, False, .84); shoe_paint(s, k, k)
def p_swim_man(s, w):
    k = w['face']['skin']; shirt(s, '2d4f7c', k, .40); s.both('poly', [(.19, 1.52), (.30, 1.52), (.24, .84), (.17, .84)], 'd9dfe2')
    trunks(s, 'd0672f', .52, k, 'e9dfc6'); sandals(s, k, '20242a')
def p_swim_man2(s, w):
    k = w['face']['skin']; open_shirt(s, '3c7d74', 'ece8dc'); flowers(s, ('f0e6d0', 'e2a13a'), 4); s.poly([(0, .80), (.045, .80), (.060, 1.50), (0, 1.56)], 'ece8dc')
    trunks(s, '24364e', .50, k); sandals(s, k, '6b4a30')
def p_swim_woman(s, w):
    k = w['face']['skin']; c = '27394f'; shirt(s, c, k, WRIST); s.line([(0, .84), (0, 1.52)], 'c9d2d6', twin=False, w=2)
    s.both('box', .23, 1.3, .75, 1.6, 'c3574a'); s.both('box', WRIST - .03, 1.3, WRIST, 1.6, c); trunks(s, c, .55, k); sandals(s, k, 'c3574a')
def p_swim_woman2(s, w):
    k = w['face']['skin']; open_shirt(s, 'ebe5d8', '35706a'); trunks(s, '35706a', .60, k); s.both('box', 0, .60, .4, .63, 'ebe5d8'); sandals(s, k, '8b6a3c')
def p_father_swim(s, w):
    k = w['face']['skin']; shirt(s, 'e3dfd2', k, .40); s.both('box', 0, 1.20, .3, 1.27, '2f5d54'); trunks(s, '39566b', .50, k); sandals(s, k, '2a2622')
def p_drunk(s, w):
    k = w['face']['skin']; c = 'dfe3e6'; shirt(s, c, k, .44, .12); s.line([(0, 1.37), (0, .84)], shade(c, .72), twin=False)
    s.poly([(0, 1.36), (.055, 1.52), (.095, 1.46), (.05, 1.36)], 'f4f4f2'); s.poly([(.02, .84), (.16, .84), (.13, .97), (.03, .93)], shade(c, .84), twin=False)
    s.poly([(.06, 1.22), (.11, 1.24), (.10, 1.12), (.07, 1.10)], 'b59a62', twin=False); slacks(s, '33353c', y=.93); s.both('box', 0, .925, .3, .955, '15110e'); shoe_paint(s, '1c1613', '0a0807')
def p_judge(s, w):
    k = w['face']['skin']; suit_paint(s, '4a3a30', 'e9e4d6', open_=1.12); slacks(s, '7d7566'); shoe_paint(s, '39241a', '120b07'); s.box(.105, 1.335, .145, 1.375, 'b0382c', twin=False)
def p_judge2(s, w):
    k = w['face']['skin']; c = '6f7f6a'; shirt(s, c, k, WRIST, .09)
    for y in np.arange(.88, 1.42, .05): s.both('line', [(0, y), (.22, y)], shade(c, .86))
    s.line([(0, 1.40), (0, .84)], shade(c, .6), twin=False, w=2); s.poly([(0, 1.40), (.055, 1.52), (0, 1.56)], 'e8e4da'); slacks(s, '4a4640'); shoe_paint(s, '2b201a', '0d0907')
def p_reporter(s, w):
    k = w['face']['skin']; c = '8c7a55'; shirt(s, 'c7ccd0', k, WRIST, .06); s.both('poly', [(.045, 1.50), (.23, 1.50), (.23, .82), (.035, .82)], c)
    for y in (1.18, .92): s.box(.06, y, .17, y + .13, shade(c, .84)); s.line([(.06, y + .10), (.17, y + .10)], shade(c, .6))
    s.line([(-.20, .90), (.10, 1.52)], '1c1c1e', twin=False, w=3); slacks(s, '3d4754', False); sneaker(s, '55524c')
def p_lady(s, w):
    k = w['face']['skin']; c = 'b9475a'; shirt(s, c, k, .40, .08); s.both('box', 0, 0, .5, 1.02, c); s.both('box', 0, .985, .4, 1.015, '4a1e28')
    for x in (.05, .13, .21): s.both('line', [(x * .7, .98), (x * 1.3, .3)], shade(c, .78))
    s.both('box', 0, 0, .3, .28, k); shoe_paint(s, 'e8dfd0', '3a2c22', .05)
def p_lady2(s, w):
    k = w['face']['skin']; c = '55688a'; shirt(s, c, k, WRIST, .05); s.both('poly', [(.05, 1.50), (.23, 1.50), (.24, .80), (.06, .80)], '8d9a78'); s.both('box', .24, 1.3, .75, 1.6, '8d9a78'); s.both('box', WRIST - .03, 1.3, WRIST, 1.6, shade('8d9a78', .75))
    slacks(s, 'cbbfa6', False); shoe_paint(s, '7c5a40', 'd8cfbd')
def p_lady3(s, w):
    k = w['face']['skin']; c = '20242c'; shirt(s, c, k, WRIST, .10); s.both('box', 0, 0, .5, .98, c); s.line([(.02, 1.42), (.07, 1.34), (0, 1.27)], 'd8d3c8'); s.dot(0, 1.27, .008, 'd8d3c8')
    s.both('box', 0, 0, .3, .44, '3c3436'); shoe_paint(s, '15110f', '080706', .055)
def p_oldman(s, w):
    k = w['face']['skin']; c = 'c9b88c'; shirt(s, c, k, .44, .05); s.line([(0, 1.44), (0, .84)], shade(c, .7), twin=False)
    for x in np.arange(.03, .24, .045): s.both('line', [(x, 1.48), (x, .84)], shade(c, .86))
    s.box(.07, 1.22, .15, 1.32, shade(c, .84), twin=False); slacks(s, '75705f', False); s.both('box', 0, 0, .3, .14, 'd9d4c6'); shoe_paint(s, '4d3a2b', '1c140e')
def p_young(s, w):
    k = w['face']['skin']; shirt(s, '3a4a63', k, .44, .02, .84); s.box(-.10, 1.16, .10, 1.30, 'd9d2c0', twin=False); s.box(-.08, 1.18, .08, 1.28, 'c0553a', twin=False)
    slacks(s, 'a2937a', False); sneaker(s, 'c9c4b8')

# ---------------------------------------------------------------- 머리와 얼굴
SHORT = dict(thick=.009, line=[.066, .062, .052, .040, .018, -.026, .012, .018, -.052, -.072])
MESSY = dict(thick=.013, line=[.050, .048, .044, .036, .018, -.024, .010, .014, -.058, -.078], locks=[((.02, .09, .055), (-.030, .050, .094), .020, .005), ((.03, .09, .05), (.052, .044, .080), .018, .005)])
THIN = dict(thick=.006, line=[.30, .30, .30, .20, .012, -.024, .014, .022, -.045, -.062])
BOB = dict(low=1, thick=.015, line=[.044, .044, .038, .012, -.070, -.084, -.086, -.086, -.086, -.086], blobs=[((.064, -.044, -.010), (.028, .050, .058), 1), ((0, -.040, -.068), (.066, .050, .036))], cuts=[((0, -.045, .085), (.052, .078, .070))])
BUN = dict(thick=.011, line=[.056, .050, .036, .014, -.004, -.034, .008, .012, -.050, -.068], blobs=[((0, .070, -.120), (.040, .038, .036))])
LONG = dict(low=1, thick=.015, line=[.046, .044, .034, .006, -.085, -.12, -.12, -.12, -.12, -.12], blobs=[((0, -.100, -.075), (.080, .120, .034)), ((.070, -.070, -.030), (.022, .085, .040), 1)], cuts=[((0, -.045, .085), (.052, .078, .070))])
def brow(c, a, b, d, w=5): return dict(c=c, **{'in': (14, a), 'mid': (31, b), 'out': (49, d)}, w=w)
def man(**k): return dict(dict(skin='bd8f74', eye=.92, open=5.5, lid=2, mouth=20, brow=brow('1c1512', 21, 26, 19)), **k)
def lady(**k): return dict(dict(skin='cb9d84', eye=1.08, open=7, iris=6.5, lid=2, lip='a8524e', mouth=16, corner=1, socket=.91, blush=(210, 146, 124), brow=brow('33231d', 22, 27, 21, 4)), **k)
TOP = dict(grow=.020, hem=.84, flare=.004, arm=(.074, .064, .056))
TEE = dict(TOP, cuff=.42, arm=(.076, .070, .070))
LEG = dict(r=(.086, .068, .062))
SHORTS = dict(r=(.100, .092, .092), low=.51)
HERO_HAIR = cast.PEOPLE['father']['hair']

GUESTS = {
    # 끝에 새로 온 집의 딸. 두 갈래로 묶은 머리, 달걀 그림 웃옷
    'guest_girl': dict(LIMBS=dict(leg=.80, arm=.80, wide=.82, torso=.92), head=dict(kid=1., wide=1.03, long=.95, jaw=.039, cheek=.006, nose=.099, nosew=.010, neck=.035), fine=1.9, slim=1., top=dict(TEE, grow=.024, hem=.90), skirt=dict(low=.52, wide=.235), paint=p_girl,
        hair=dict(thick=.013, line=[.034, .032, .030, .014, -.004, -.030, .000, .006, -.060, -.075], locks=[((.070, .030, -.050), (.125, -.075, -.055), .030, .010, 1)]), parts=[arms(.42, (.054, .046, .034)), shins(.60, (.066, .054, .042))],
        face=dict(skin='d3a58a', eye=1.25, open=8, iris=8, lid=2, socket=.95, blush=(222, 148, 122), mouth=14, corner=2, brow=brow('2c1d17', 26, 30, 25, 4))),
    # 5년 전 아랫마을의 아이. 잠옷과 단발
    'village_girl': dict(LIMBS=dict(leg=.80, arm=.80, wide=.82, torso=.92), head=dict(kid=1., wide=1.03, long=.95, jaw=.039, cheek=.006, nose=.099, nosew=.010, neck=.035), fine=1.9, slim=1., top=dict(TOP, grow=.026, hem=.80, arm=(.074, .066, .060)), legs=dict(r=(.090, .076, .070)), paint=p_village_girl,
        hair=dict(BOB, thick=.014, line=[.012, .014, .020, .004, -.050, -.066, -.070, -.070, -.070, -.070]), parts=[], face=dict(skin='cfa084', eye=1.25, open=8, iris=8, lid=2, socket=.94, blush=(216, 142, 116), mouth=13, corner=-1, brow=brow('241813', 26, 29, 25, 4))),
    'guest_swim_man': dict(LIMBS=dict(wide=1.04, leg=.98), head=dict(wide=1.03, jaw=.050, neck=.056), fine=1.8, top=TEE, legs=SHORTS, paint=p_swim_man, hair=SHORT, parts=[arms(.42), shins(.62)], face=man(skin='ad7a5c', beard=(136, 98, 78))),
    'guest_swim_man2': dict(LIMBS=dict(wide=1.02, leg=.93), head=dict(wide=1.07, jaw=.052, jowl=.012, neck=.058), fine=1.8, top=dict(TOP, belly=.060, cuff=.42, arm=(.080, .076, .076), hem=.80, flare=.02), legs=SHORTS, paint=p_swim_man2, hair=THIN, parts=[arms(.42), shins(.62), lambda w: glasses('2a2420', 1.02)], face=man(skin='c58f73', old=.5, blush=(208, 130, 106))),
    'guest_swim_woman': dict(LIMBS=dict(leg=.96, arm=.94, wide=.90), head=dict(wide=.97, jaw=.040, nose=.101, nosew=.010, neck=.039), fine=1.8, slim=1., top=dict(TOP, arm=(.062, .054, .046), hem=.86), legs=dict(r=(.098, .088, .086), low=.56), paint=p_swim_woman, hair=BUN, parts=[shins(.66, (.060, .048, .035))], face=lady(tilt=1)),
    'guest_swim_woman2': dict(LIMBS=dict(leg=.92, arm=.93, wide=.93), head=dict(wide=1.0, jaw=.042, cheek=.004, nose=.101, nosew=.011, neck=.041), fine=1.8, slim=1., top=dict(TOP, arm=(.074, .072, .072), hem=.74, flare=.026, cuff=.46), legs=dict(r=(.102, .094, .092), low=.60), paint=p_swim_woman2, hair=BOB, parts=[arms(.46, (.050, .042, .030)), shins(.70, (.064, .050, .037)), lambda w: hat('d8c79c', '5c4632')], face=lady(skin='c2927a', old=.4)),
    'father_swim': dict(cast.HERO, top=TEE, legs=SHORTS, paint=p_father_swim, parts=[arms(.42), shins(.62)]),
    # 넥타이를 이마에 두른 아저씨
    'guest_drunk': dict(LIMBS=dict(leg=.92, wide=1.04), head=dict(wide=1.09, jaw=.053, cheek=.008, jowl=.014, neck=.060, nosew=.016), fine=1.7, top=dict(TOP, belly=.070, cuff=.46, puff=.010, hem=.86), legs=dict(r=(.092, .072, .064), belly=.05), tie='8a2f3a', paint=p_drunk, hair=SHORT, parts=[arms(.46), lambda w: headband('8a2f3a')],
        face=man(skin='cb8a70', eye=.85, open=4, bags=.80, nose=(216, 118, 94), blush=(218, 116, 92), mouth=26, corner=5, old=.4, brow=brow('1c1512', 26, 33, 20, 7))),
    'guest_judge': dict(LIMBS=dict(leg=.95, wide=1.03), head=dict(wide=1.05, long=1.02, jaw=.052, jowl=.012, neck=.058), fine=1.7, top=dict(TOP, belly=.050, hem=.79), legs=LEG, tie='c08a2e', paint=p_judge, hair=dict(SHORT, thick=.014), parts=[lambda w: tie(w, 1.12)], face=man(old=.7, mouth=24, corner=-2, brow=brow('6a655e', 21, 28, 16, 8))),
    'guest_judge2': dict(LIMBS=dict(leg=.98, wide=.92), head=dict(wide=.94, long=1.06, jaw=.043, neck=.045), fine=1.7, top=TOP, legs=LEG, paint=p_judge2, hair=THIN, parts=[lambda w: glasses('50483c', .95, .8)], face=man(old=.9, gaunt=1, eye=.82, mouth=17, corner=-1, brow=brow('4c4740', 24, 27, 20, 5))),
    'guest_reporter': dict(LIMBS=dict(leg=1.03, arm=1.02, wide=.95), head=dict(wide=.97, long=1.03, jaw=.045, neck=.047), fine=1.7, top=dict(TOP, grow=.024), legs=LEG, paint=p_reporter, hair=MESSY, parts=[lambda w: box('17181b', (.0, 1.09, .165), (.062, .042, .030), 'spine_02', .006, .010), lambda w: box('2b2d31', (.0, 1.09, .212), (.026, .026, .022), 'spine_02', .006, .008)], face=man(eye=1.0, open=6.5, beard=(160, 122, 100), corner=2)),
    'guest_lady': dict(LIMBS=dict(leg=.97, arm=.94, wide=.89), head=dict(wide=.96, jaw=.039, nose=.101, nosew=.010, neck=.038), fine=1.8, slim=1., top=dict(TEE, grow=.014, arm=(.064, .062, .064)), skirt=dict(low=.36, wide=.250), paint=p_lady, hair=LONG, parts=[arms(.42, (.048, .040, .029)), shins(.50, (.060, .046, .033))], face=lady(tilt=2, lip='b8434a')),
    'guest_lady2': dict(LIMBS=dict(leg=.90, arm=.92, wide=.96), head=dict(wide=1.03, jaw=.044, cheek=.007, nose=.101, nosew=.012, neck=.043), fine=1.8, slim=1., top=dict(TOP, hem=.79, flare=.018, belly=.020), legs=dict(r=(.090, .074, .072)), paint=p_lady2, hair=dict(thick=.024, line=[.052, .046, .036, .020, .000, -.040, -.004, .000, -.055, -.075]), parts=[], face=lady(skin='c4937b', old=.7, open=6)),
    'guest_lady3': dict(LIMBS=dict(leg=1.02, arm=.97, wide=.87), head=dict(wide=.94, long=1.04, jaw=.038, nose=.105, nosew=.010, neck=.037), fine=1.8, slim=1., top=dict(TOP, grow=.012, arm=(.058, .050, .044)), skirt=dict(low=.48, wide=.185, pleat=0.), paint=p_lady3, hair=dict(BOB, thick=.012), parts=[shins(.58, (.060, .046, .033))], face=lady(skin='d2ab94', tilt=3, corner=-1, lip='96303a', blush=None)),
    'guest_oldman': dict(LIMBS=dict(leg=.88, arm=.96, wide=.95), head=dict(wide=1.0, jaw=.047, ear=1.35, nosew=.016, neck=.045), fine=1.7, top=dict(TOP, cuff=.46, arm=(.076, .070, .068), hem=.82), legs=dict(r=(.090, .074, .070)), paint=p_oldman, hair=THIN, parts=[arms(.46, (.044, .036, .028)), lambda w: hat('b8a47a', '4a3a2a', .120)], face=man(skin='b98a6c', old=1., eye=.8, open=4.5, bags=.8, corner=3, brow=brow('d0cbc0', 21, 27, 14, 7))),
    'guest_young': dict(LIMBS=dict(leg=1.02, wide=.94), head=dict(wide=.97, jaw=.044, neck=.047), fine=1.7, top=dict(TEE, cuff=.46), legs=LEG, paint=p_young, hair=MESSY, parts=[arms(.46)], face=man(skin='c2957a', eye=1.0, open=6.5, corner=2)),
}

def hat(color, band, wide=.165):
    """챙이 도는 모자"""
    t = V(0, 1.745, .0)
    def crown(p):
        q = turned(p, t, 'x', .06); r = np.sqrt((q[:, 0] / .96) ** 2 + ((q[:, 2] + .012) / 1.12) ** 2)
        return np.maximum(r - np.interp(q[:, 1], [1.735, 1.80, 1.835], [.098, .088, .066]), np.maximum(1.735 - q[:, 1], q[:, 1] - 1.835))
    def brim(p):
        q = turned(p, t, 'x', .06) - t; r = np.sqrt(q[:, 0] ** 2 + (q[:, 2] + .012) ** 2)
        return np.maximum(r - wide, np.abs(q[:, 1] + .008 + .15 * np.maximum(r - .09, 0)) - .006)
    def ribbon(p):
        q = turned(p, t, 'x', .06); r = np.sqrt((q[:, 0] / .96) ** 2 + ((q[:, 2] + .012) / 1.12) ** 2)
        return np.maximum(np.abs(r - .100) - .006, np.abs(q[:, 1] - 1.754) - .011)
    far = wide + .02
    return make('c_' + color, crown, (-.13, 1.71, -.16), (.13, 1.86, .14), .0095, .4, on('Head')) + make('c_' + color, brim, (-far, 1.69, -far - .02), (far, 1.78, far), .0095, .4, on('Head')) + make('c_' + band, ribbon, (-.13, 1.72, -.15), (.13, 1.79, .13), .0085, .4, on('Head'))

def headband(color):
    def f(p):
        o = p - HEAD; shell = np.abs(egg(o / V(1.09, 1., 1.), (0, .034, -.015), (.0765, .084, .096)) - .013) - .005
        band_ = np.maximum(shell, np.abs(o[:, 1] - .050 + .12 * o[:, 2]) - .013)
        tail = np.minimum(slab(turned(o, V(.086, .02, -.03), 'z', .25), (.098, -.030, -.030), (.005, .075, .018), .002), ball(o, (.092, .050, -.030), .016))
        return np.minimum(band_, tail)
    return make('c_' + color, f, (-.13, 1.52, -.15), (.15, 1.78, .14), .0075, .4, on('Head'))

if __name__ == '__main__':
    cast.PEOPLE.update(GUESTS)
    for name in sys.argv[1:] or GUESTS: build(name)
