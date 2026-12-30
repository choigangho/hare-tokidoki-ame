"""상점가 어귀의 청동상(실물은 오노미치 혼도리 어귀의 하야시 후미코 상, 1984). 조리를 신고 쪼그려 앉아 왼손 집게손가락을 왼뺨에 대고,
오른손은 왼 무릎 위에 얹었다. 오른쪽에 고리짝을 비스듬히 세우고 접은 양산을 기대 놓았다.
몸의 앞이 x, 위가 y, 그 사람의 오른쪽이 z. 바닥은 y=0. 치수는 여러 방향의 사진에서 함께 풀어 쟀다(statue_eyes.py).
옷 주름은 사진 위에 그은 줄을 그 사진의 눈에서 겉면으로 쏘아 새긴다(scribe)."""
from pathlib import Path
import numpy as np
from clay import Field, A, join, save, smin, smooth, spin
import statue_face
from statue_hair import Comb
from statue_hand import pose, unit
from statue_eyes import ray, trim

EAR = Path(__file__).parents[1] / "statue_ear.npz"
CLOTH, SKIN, HAIR, WICKER, STRAP = 0, 1, 2, 3, 4


def cast(f, eye, pts):
    """사진의 점들을 겉면으로 쏜다. 빗나간 점은 뺀다"""
    out = []; hi = f.low + f.n * f.step
    for x, y in pts:
        o, d = ray(eye, x, y); lo_t, hi_t = np.sort(np.stack([(f.low - o) / d, (hi - o) / d]), 0); t = max(lo_t.max(), 0) + .002; end = hi_t.min(); hit = None
        while t < end:
            e = float(f.look((o + d * t)[None])[0])
            if e < .0006: hit = o + d * t; break
            t += max(e * .6, .0008)
        if hit is not None and (not out or np.linalg.norm(hit - out[-1]) < .16): out.append(hit)
    return out


def scribe(f, eye, frame, lines, only=None):
    """줄마다 (깊이, 너비, 점들). 깊이가 음수면 솟은 등이다. frame 은 사진 조각의 왼위와 배율"""
    x0, y0, s = frame; todo = [(a, w, cast(f, eye, [(x0 + x / s, y0 + y / s) for x, y in p])) for a, w, p in lines]
    for a, w, p in todo:
        runs = [[]]
        for q in p:      # 살로 넘어간 자리에서 줄을 끊는다
            if only is None or f.kind[tuple(np.clip(np.round((q - f.low) / f.step).astype(int), 0, f.n - 1))] == only: runs[-1].append(tuple(q))
            else: runs.append([])
        for r in runs:
            if len(r) > 1: f.folds(r, None, 1, a * (1 if only else .85), w * (1 if only else .72))


def bent(f, line, z0, z1, thick, k=.01, curl=0.):
    """옆모습의 휜 줄을 z 로 밀어낸 천 한 장. curl 은 가운데보다 양 끝이 앞으로 말린 만큼"""
    p = np.array(line, np.float32); mid, half = (z0 + z1) / 2, (z1 - z0) / 2
    def fn(x, y, z):
        q = (z - mid) / half; x = x - curl * q * q * np.where(q < 0, 2., 1.); best = None
        for a, b in zip(p, p[1:]):
            e = b - a; t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1); d = np.hypot(x - a[0] - e[0] * t, y - a[1] - e[1] * t); best = d if best is None else np.minimum(best, d)
        d = best - thick; w = np.abs(z - mid) - half; return np.minimum(np.maximum(d, w), 0) + np.sqrt(np.maximum(d, 0) ** 2 + np.maximum(w, 0) ** 2)
    f.lay((p[:, 0].min() - abs(curl) - thick, p[:, 1].min() - thick, z0), (p[:, 0].max() + abs(curl) * 2 + thick, p[:, 1].max() + thick, z1), fn, k)


E1, N1, U1, O1 = (230, 90, 2.817), (150, 120, 1.4225), (0, 0, 1.), (450, 0, 1.)      # 줄을 그은 사진 조각들


def body():
    f = Field((-.42, -.01, -.37), (.38, 1.02, .37), .0066)
    # 엉덩이와 넓적다리: 쪼그려 앉아 무릎이 가슴께로 올라왔다
    f.ball((-.185, .325, -.010), (.148, .155, .188), .03); f.ball((-.100, .43, 0), (.150, .120, .175), .06)
    f.limb([(-.16, .325, .095), (.05, .350, .110), (.232, .358, .115)], [.140, .108, .078], .05); f.limb([(-.16, .325, -.100), (.04, .355, -.085), (.190, .372, -.060)], [.140, .108, .072], .05)
    f.slab([(-.28, .22), (-.18, .172), (.0, .145), (.13, .085), (.20, .085), (.22, .40), (-.20, .40)], -.165, .165, .05, .05)
    # 무릎 앞에서 곧게 떨어지는 치마폭: 오른쪽 모서리가 더 앞에 있다
    def panel(x, y, z):
        u = np.clip((.40 - y) / .33, 0, 1); front = .276 + .040 * np.clip(z / .13, -1.1, 1.3) + .012 * np.sin(u * np.pi) - .022 * np.clip((y - .36) / .06, 0, 1.5) ** 2; back = front - .17 + .07 * u
        zl, zr = -.128 + .004 * u, .180 - .052 * u; q = [np.abs(x - (front + back) / 2) - (front - back) / 2, np.abs(y - .250) - .186, np.abs(z - (zl + zr) / 2) - (zr - zl) / 2]; r = .026; q = [v + r for v in q]
        return np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - r
    f.lay((.05, .07, -.17), (.34, .45, .22), panel, .03)
    f.lay((-.1, .0, -.2), (.36, .10, .2), lambda x, y, z: np.broadcast_to(y - .068, np.broadcast(x, y, z).shape) * 1., .004, cut=True)      # 옷자락 끝은 칼로 자른 듯 곧다
    # 윗몸: 앞으로 숙이고 등이 둥글다
    f.limb([(-.100, .46, 0), (-.075, .58, 0), (-.062, .72, 0), (-.030, .82, 0)], [.128, .128, .134, .100], .05, flat=(1., 1., .84))
    f.ball((-.055, .765, 0), (.128, .110, .165), .05); f.limb([(-.030, .815, .105), (-.030, .815, -.110)], .072, .05); f.ball((.005, .72, 0), (.080, .105, .125), .05)
    # 오른팔: 어깨에서 떨어져 무릎 위로 꺾인다. 소맷부리는 앞으로 벌어지고, 긴 소매 주머니는 넓적다리 옆으로 늘어졌다
    f.limb([(-.030, .800, .135), (-.045, .680, .195), (-.030, .560, .215)], [.078, .080, .074], .045); f.limb([(-.030, .560, .205), (.045, .505, .165), (.105, .480, .100)], [.076, .062, .044], .04)
    f.limb([(.108, .474, .098), (.100, .430, .185), (.086, .404, .240)], [.040, .026, .012], .04); f.slab([(.105, .52), (.100, .395), (.020, .350), (-.080, .255), (-.160, .260), (-.180, .360), (-.120, .600), (-.040, .660)], .150, .282, .030, .04, lambda x, y: .018 * np.clip((.45 - y) / .2, 0, 1))
    f.limb([(-.100, .560, .215), (-.190, .400, .245), (-.232, .315, .235), (-.268, .225, .185)], [.060, .062, .056, .026], .045)
    # 왼팔: 팔꿈치를 무릎에 괴고 손을 뺨으로 올렸다. 소매는 팔꿈치로 흘러내려 바깥으로 뿔처럼 접히고 주머니가 뒤로 늘어진다
    f.limb([(-.030, .800, -.135), (.020, .690, -.200), (.095, .555, -.215)], [.078, .080, .078], .045); f.limb([(.095, .540, -.205), (.130, .600, -.155), (.150, .665, -.120)], [.080, .070, .048], .035)
    f.limb([(.020, .640, -.220), (.045, .622, -.270), (.052, .617, -.298)], [.060, .032, .012], .03); f.slab([(.110, .47), (.010, .345), (-.080, .300), (-.150, .275), (-.165, .420), (-.150, .620), (-.080, .720), (.050, .660), (.130, .560)], -.290, -.165, .035, .04)
    # 앞섶은 브이로 열려 목이 보인다
    f.lay((-.02, .74, -.09), (.20, 1.0, .10), lambda x, y, z: np.maximum(np.abs(z - .010) * .92 - (y - .757) * .42, .004 - x + 0 * y), .003, cut=True)
    # 옷깃: 목덜미에서 들떠 가슴으로 엇갈려 내려온다
    for s in (-1, 1): f.ridge([(-.066, .945, s * .010 - .02), (-.050, .945, s * .050 - .012), (.012, .895, s * .076), (.056, .815, s * .056 + .01), (.080, .720, s * .020 + .030), (.074, .660, -s * .010 + .050)], [.012, .014, .015, .014, .011, .005], .022)
    f.ridge([(-.030, .915, .046), (.040, .860, .044), (.074, .790, .022), (.080, .755, .010)], [.009, .010, .009, .006], .006); f.ridge([(-.030, .915, -.056), (.040, .855, -.040), (.076, .785, -.004), (.080, .755, .012)], [.009, .010, .009, .006], .006)
    # 오비: 위에 구겨진 오비아게, 가운데 판판한 띠, 아래에 끈과 매듭
    f.limb([(-.085, .535, 0), (-.075, .600, 0)], [.134, .134], .008, flat=(1., 1., .86)); ring = lambda y, r, z: [(-.08 + r * np.cos(a) * (1.02 if np.cos(a) > 0 else .92), y + .012 * np.cos(a), z * np.sin(a)) for a in np.linspace(-np.pi, np.pi, 17)]
    f.limb(ring(.614, .140, .164), .020, .006); f.limb(ring(.533, .139, .162), .0100, .004); f.ball((.058, .546, .03), (.014, .014, .024), .006)
    # 등의 매듭: 위로 볼록하게 부풀어 넘어온 두꺼운 띠 한 장, 속의 묶음, 아래로 나온 자락
    f.box((-.225, .600, -.005), (.078, .082, .112), .03, .015, spin(pitch=12)); f.box((-.205, .530, -.005), (.066, .013, .116), .010, .004, spin(pitch=12))
    bent(f, [(-.170, .690), (-.215, .727), (-.262, .722), (-.310, .680), (-.338, .615), (-.348, .550), (-.330, .500), (-.303, .468)], -.152, .182, .0105, .008, curl=.045)
    bent(f, [(-.215, .520), (-.262, .475), (-.305, .425), (-.326, .405)], -.100, .090, .010, .006)
    trim(f)
    # 왼 소맷부리: 세운 팔을 타고 흘러내린 소매가 팔꿈치 위에 주저앉는다. 입은 헐렁하게 벌어져 바깥쪽(-z)과 앞이 처지고, 그 밑으로 천의 무게가 활처럼 늘어진 주름을 만든다
    arm = lambda y: A(.146, y, -.1115 + .247 * (y - .655)); down = unit(A(.45, 0, -.9)); lip = []
    f.limb([(.112, .575, -.178), (.138, .645, -.134), arm(.700)], [.070, .061, .040], .03)
    for u in np.linspace(0, 2 * np.pi, 21): e = A(np.cos(u), 0, np.sin(u)); low = (1 + e @ down) / 2; lip.append(arm(.716) + e * .042 * (1 + .22 * low + .05 * np.sin(3 * u + 1)) - A(0, .046 * low ** 1.5, 0))
    f.limb(lip, .0115, .016); f.limb([arm(.684), arm(.776)], [.031, .039], .005, cut=True)
    f.folds([(.180, .688, -.068), (.198, .650, -.112), (.168, .632, -.176), (.112, .655, -.196)], None, 1, .015, .010); f.folds([(.176, .650, -.080), (.200, .596, -.128), (.170, .572, -.192), (.100, .600, -.232)], None, 1, .019, .013)
    f.folds([(.196, .580, -.104), (.184, .535, -.160), (.140, .510, -.222)], None, 1, .014, .011); f.folds([(.150, .668, -.176), (.118, .632, -.214), (.070, .612, -.246)], None, 1, .012, .010)
    # 주름. 사진에 그은 줄 그대로
    g = .017
    scribe(f, "e", E1, [(.014, .007, [(235, 1036), (320, 1052), (408, 1042)]), (.016, .008, [(222, 992), (320, 968), (398, 985)]), (.014, .008, [(262, 1118), (340, 1130), (420, 1108)]), (.008, .005, [(262, 1000), (330, 1015), (395, 1002)]), (.008, .005, [(300, 985), (330, 1020), (350, 1034)]), (g, .010, [(548, 560), (530, 650), (490, 800)]), (g, .009, [(190, 640), (205, 740), (245, 870)]), (g, .008, [(375, 735), (310, 805), (245, 950)]), (.016, .008, [(235, 575), (270, 660), (318, 745)]),
        (g, .014, [(140, 840), (185, 930), (222, 995)]), (.022, .016, [(30, 890), (150, 955), (230, 1015)]), (.022, .016, [(12, 1095), (130, 1085), (250, 1090)]), (-.012, .014, [(20, 1040), (140, 1040), (240, 1055)]), (.014, .012, [(60, 1185), (170, 1190), (215, 1160)]), (.016, .008, [(210, 1160), (185, 1220), (90, 1280), (20, 1305)]),
        (.030, .015, [(560, 935), (620, 872), (750, 880), (832, 912)]), (-.014, .012, [(590, 910), (640, 905), (740, 900), (835, 905)]), (.014, .016, [(600, 760), (655, 850), (780, 885)]), (.014, .018, [(690, 620), (640, 690), (560, 780), (500, 850)]), (-.010, .012, [(720, 690), (640, 760), (560, 850)]), (.018, .008, [(505, 830), (475, 890), (432, 985)]), (.016, .016, [(640, 990), (690, 1080), (680, 1170)]), (.026, .014, [(560, 1190), (690, 1190), (800, 1100)]),
        (.016, .014, [(600, 1275), (700, 1345), (800, 1240)]), (.014, .012, [(700, 1195), (770, 1225), (830, 1220)]), (.012, .006, [(178, 1330), (190, 1480), (240, 1680), (283, 1880)]), (.010, .010, [(235, 1455), (300, 1570)]), (-.012, .012, [(345, 1530), (430, 1650), (525, 1740), (548, 1850)]), (.016, .012, [(370, 1510), (460, 1620), (540, 1700)]),
        (.024, .013, [(490, 1310), (545, 1430), (618, 1525)]), (.018, .012, [(540, 1450), (590, 1500), (625, 1540)]), (.016, .012, [(480, 1540), (560, 1640), (625, 1570)]), (.012, .012, [(560, 1760), (600, 1700), (622, 1610)]), (-.008, .016, [(60, 1360), (90, 1500), (120, 1700)]), (.008, .014, [(110, 1400), (140, 1600), (170, 1850)])])
    scribe(f, "n", N1, [(.020, .016, [(690, 350), (735, 440), (800, 478)]), (.022, .014, [(580, 462), (635, 492), (668, 470)]), (.018, .016, [(645, 545), (705, 482), (805, 470)]), (.022, .016, [(620, 650), (680, 722), (742, 700)]), (.016, .014, [(700, 600), (755, 660), (808, 640)]), (.010, .012, [(795, 310), (825, 365)]), (.024, .010, [(817, 490), (815, 600), (820, 765)]), (-.010, .012, [(690, 560), (760, 520), (805, 500)]),
        (.016, .016, [(505, 690), (565, 770), (700, 830)]), (.018, .015, [(480, 780), (520, 862), (610, 885)]), (.014, .016, [(565, 720), (650, 795), (770, 822)]), (.012, .016, [(830, 742), (900, 760), (975, 705)]), (.012, .014, [(830, 700), (900, 690), (960, 670)]), (.010, .016, [(640, 860), (720, 850), (840, 840)])])
    scribe(f, "U", U1, [(.026, .013, [(408, 720), (400, 850), (425, 1040)]), (.022, .016, [(500, 720), (560, 820), (650, 868), (770, 880)]), (.012, .014, [(650, 480), (640, 600), (685, 715)]), (.012, .013, [(715, 470), (715, 590), (725, 680)]), (.012, .012, [(785, 520), (765, 610), (735, 690)]), (.014, .012, [(690, 735), (780, 705), (850, 690)]), (.030, .018, [(545, 905), (620, 985), (710, 950)]), (.022, .014, [(500, 890), (570, 960), (610, 1010)]),
        (.016, .007, [(760, 948), (822, 1005), (832, 1130), (832, 1265)]), (.026, .020, [(570, 1118), (650, 1080), (745, 1005)]), (.022, .018, [(600, 1140), (700, 1150), (800, 1090)]), (-.012, .014, [(590, 1095), (680, 1050), (760, 985)]), (.014, .016, [(480, 900), (460, 1010), (540, 1100)]), (.014, .014, [(330, 960), (380, 870), (400, 760)])])
    scribe(f, "o", O1, [(.012, .012, [(610, 500), (590, 520), (575, 570)]), (.014, .012, [(640, 650), (600, 640), (560, 615)]), (.014, .012, [(630, 720), (580, 705), (530, 690)])])
    return f.mesh()


def feet():
    """조리와 버선발, 치마 밑으로 보이는 정강이"""
    f = Field((-.26, -.012, -.17), (.16, .26, .20), .0050)
    for z, yaw in ((-.050, 4), (.090, -3)):
        t = spin(yaw=yaw); at = lambda x, y, w=0.: tuple(A(-.055, 0, z) + t @ A(x, y, w))
        f.now = STRAP; f.box(at(0, .012), (.150, .0125, .044), .010, .004, t); f.groove([at(.14, .014, .047), at(-.14, .014, .047)], .003, .002); f.groove([at(.14, .014, -.047), at(-.14, .014, -.047)], .003, .002)
        f.now = CLOTH; f.limb([at(.105, .038), at(.04, .050), at(-.045, .060), at(-.105, .052)], [.026, .034, .038, .034], .02, flat=(1., 1.15, .92)); f.limb([at(-.075, .06), at(-.065, .13), at(-.010, .215)], [.038, .050, .078], .03)
        f.now = STRAP; f.limb([at(.090, .066, .004), at(.045, .078, .026), at(-.020, .040, .046)], .0075, .004); f.limb([at(.090, .066, .004), at(.045, .078, -.026), at(-.020, .040, -.046)], .0075, .004)
    return f.mesh()


FACE = A(.083, 1.014, .018), spin(yaw=-8, pitch=-9)      # 얼굴을 빚는 자리
SEAT, SMALL = A(.035, 1.030, .016), .95      # 다 빚은 머리를 몸에 앉히는 자리와 크기. 목이 앞으로 빠지지 않게 어깨 위로 당긴다


def seat(p):
    """얼굴을 빚는 자리의 점을 몸에 앉힌 자리로 옮긴다"""
    return SEAT + (np.asarray(p) - FACE[0]) * SMALL


def even(f):
    """골에 톱니 자국이 남지 않게 겉면을 한 번 고른다"""
    for q in (0, 1, 2) * 2: f.d = (np.roll(f.d, 1, q) + np.roll(f.d, -1, q) + 2 * f.d) / 4


def head():
    f = Field((-.17, .73, -.16), (.27, 1.21, .19), .0019); f.now = f.lit = SKIN; c, t = FACE
    at = lambda x, y, z=0.: tuple(c + t @ A(x, y, z)); ball = lambda p, r, k, cut=False: f.ball(at(*p), r, k, t, cut); inv = lambda p: tuple(t.T @ (A(*p) - c))
    neck(f, .003)
    # 얼굴은 face() 가 따로 촘촘히 빚는다. 여기서는 머리카락 밑을 메울 살만 조금 안쪽에 둔다
    ball((-.010, .030), (.088, .096, .072), .02); f.lay(c - .17, c + .17, statue_face.shape(c, t, .0075), .025)
    # 머리: 얇은 가르마에서 물결치며 옆으로 흘러 귀를 살짝 덮고, 목덜미의 낮은 쪽머리로 모인다. 결은 한 흐름(way)으로만 간다
    f.now = HAIR; m = A(-.017, .030, 0); wide = A(.117, .114, .098); knot = A(-.128, -.008, -.004); b = (knot - m) / np.linalg.norm(knot - m); up = A(0, 1, 0) - b * b[1]; up /= np.linalg.norm(up); side = np.cross(up, b); side *= np.sign(side[2])
    local = lambda x, y, z: np.broadcast_arrays(*[t[0, i] * (x - c[0]) + t[1, i] * (y - c[1]) + t[2, i] * (z - c[2]) for i in range(3)])
    skin = statue_face.shape(c, t)
    def way(p):
        """쪽에서 잰 각 rho 와, 한 올을 따라 바뀌지 않는 값 v, 가르마에서 벗어난 각 w"""
        q = [(p[i] - m[i]) / wide[i] for i in range(3)]; n = np.sqrt(sum(e * e for e in q)) + 1e-6; dot = lambda a: sum(e * k for e, k in zip(q, a)) / n
        rho = np.arccos(np.clip(dot(b), -1, 1)); w = np.arctan2(dot(side), dot(up)) + .26 * np.clip((rho - .8) / 1.2, 0, 1); s = np.where(w < 0, -1., 1.) * np.clip((rho - .8) / .5, 0, 1); v = np.abs(w) + 1.15 * np.clip((rho - .8) / 1.4, 0, 1.4) ** 1.5 + .075 * np.sin(rho * 6.5 + s * .7 + np.abs(w) * 1.2); return n, rho, v, np.abs(w), s
    def lock(v, rho, s):
        """다발의 솟음 -1~1. 굵고 가는 다발이 섞이고 군데군데 갈라진다"""
        g = v * 5.2 + .8 * np.sin(v * 3.1 + s) + .35 * np.sin(rho * 2.6 + v * 4 + s * 2); big = 1 - 2 * np.abs(np.sin(g * np.pi / 2 + .4)) ** 3; a = g * 4 + .5 * np.sin(rho * 3 + g); return .80 * big + .20 * np.sin(a * np.pi) * np.clip(.6 + .4 * np.sin(g * 1.7 + rho * 2), 0, 1)
    def hair(x, y, z):
        p = local(x, y, z); n, rho, v, w, s = way(p); tuft = lock(v, rho, s)
        k1 = np.sqrt(sum(((p[i] - m[i]) / wide[i] ** 2) ** 2 for i in range(3))) + 1e-6; scalp = n * (n - 1) / k1
        puff = (np.sqrt(((p[0] - .002) / .054) ** 2 + ((p[1] + .012) / .052) ** 2 + ((np.abs(p[2]) - .068) / .031) ** 2) - 1) * .031; scalp = smin(scalp, puff, .03)      # 귀를 덮은 볼륨
        # 이마선: 가르마 끝에서 살짝 내려온 뒤 관자놀이로 비스듬히 흐른다. 다발 끝마다 들쭉날쭉하다
        k2 = .020 * np.clip((p[1] - .02) / .08, 0, 1); zz = np.abs(p[2] + k2 * np.clip(1 - np.abs(p[2]) / .076, 0, 1)) / .076; edge = np.hypot(zz, np.maximum(p[1] + .02, 0) / .110) - 1; edge = np.where(p[1] < -.02, zz - 1, edge) * .088 + .0016 * tuft - .0035 * np.exp(-(w / .10) ** 2); edge = np.minimum(edge, .058 + .9 * np.maximum(p[1] + .015, 0) + .35 * np.minimum(p[1] + .015, 0) - p[0] + .0016 * tuft)
        thick = .0036 + .0090 * (1 - np.exp(-np.maximum(edge, 0) / .017)); gap = np.where(skin(x, y, z) > 0, 1e3, 0).astype(np.float32)      # 얼굴 살에서 떨어진 참 거리(칸)
        for q in range(3): gap = np.minimum.reduce([np.roll(gap, e, q) + e * e for e in range(-12, 13)])
        gap = (np.sqrt(np.minimum(gap, 150)) - .5) * f.step
        for q in (0, 1, 2) * 3: gap = (np.roll(gap, 1, q) + np.roll(gap, -1, q) + gap) / 3
        d = smin(scalp, np.maximum(gap - thick, scalp - .021 * np.clip((p[0] - .014) / .050, 0, 1) ** .8), .016)
        d = d - .0036 * tuft * np.clip(.15 + edge / .016, 0, 1) - .0030 * np.sin(rho * 6.5 + s * .7 + w * 1.2) + .0045 * np.exp(-(w / .035) ** 2) * np.clip((rho - 1.1) / .4, 0, 1)
        low = (-.060 + .16 * np.clip(-p[0], 0, .1) + .30 * np.clip(p[0] - .020, 0, .05) - p[1]) + .005 * tuft + .024 * np.exp(-((p[0] - .008) / .024) ** 2); r = .028; d = np.hypot(np.maximum(d + r, 0), np.maximum(low + r, 0)) + np.minimum(np.maximum(d, low) + r, 0) - r
        return np.maximum(d, np.where(p[0] > .0, -edge * .8, -1.))
    f.lay(c - .18, c + .18, hair, .0015)
    def roll(x, y, z):
        """쪽머리: 한 바퀴 감아 넣은 물결"""
        p = local(x, y, z); q = [p[i] - knot[i] for i in range(3)]; o, h, l = [sum(e * k for e, k in zip(q, a)) for a in (b, up, side)]; r = np.hypot(h, l); n = np.sqrt((o / .040) ** 2 + (h / .046) ** 2 + (l / .052) ** 2); g = 2 * np.arctan2(h, l) + r * 150
        return (n - 1) * .043 - .0032 * (1 - 2 * np.abs(np.sin(g / 2)) ** 5) - .0011 * np.sin(g * 4) + .006 * np.exp(-(r / .008) ** 2)
    e = c + t @ knot; f.lay(e - .07, e + .07, roll, .004)
    f.limb([at(-.030, -.020, 0), at(-.085, -.040, 0)], [.060, .040], .02)
    even(f); far = lambda q: np.minimum(f.look(q), skin(q[:, 0], q[:, 1], q[:, 2])); comb = Comb(far, way, FACE, HAIR); dice = comb.dice
    # 이마선: 살에서 돋아 머릿결로 들어가는 가는 올. 시작하는 자리가 조금씩 달라 끝선이 날렵하다
    K = 300; a = np.linspace(-1.42, 1.42, K) + dice.uniform(-.01, .01, K); inner = 1 - dice.uniform(-.02, .075, K); y = -.02 + .110 * np.cos(a) * inner; z = .076 * np.sin(a) * inner; z = z - .020 * np.clip((y - .02) / .08, 0, 1) * np.clip(1 - np.abs(z) / .076, 0, 1)
    def front(y, z):
        x = np.linspace(.135, -.02, 160); e = np.stack([far(c + np.stack([np.full(len(y), u), y, z], 1) @ t.T) for u in x], 1); return c + np.stack([x[np.argmax(e < .001, 1)], y, z], 1) @ t.T
    hairs = [comb.comb(front(y, z), dice.uniform(.035, .095, K), dice.uniform(.0007, .0013, K), .0010, f.look)]
    # 머리 전체를 덮는 긴 올
    K = 260; q = dice.normal(size=(K, 3)); q[:, 0] -= .25; q[:, 1] = np.abs(q[:, 1]) * 1.1 - .25; q /= np.linalg.norm(q, axis=1, keepdims=True); q = c + (m + q * wide * 1.03) @ t.T; q = comb.sit(comb.sit(q, .0003), .0003); q = q[f.kind[tuple(np.clip(np.round((q - comb.out(q) * .003 - f.low) / f.step).astype(int), 0, f.n - 1).T)] == HAIR]; q = q[np.linalg.norm(q - e, axis=1) > .062]
    hairs.append(comb.comb(q, dice.uniform(.05, .12, len(q)), dice.uniform(.0006, .0011, len(q)), .0009, f.look))
    # 귀 앞과 목덜미로 흘러내린 잔머리
    for s in (-1, 1):
        hairs.append(comb.lock([(.040, .012, s * .083), (.047, -.026, s * .0865), (.042, -.058, s * .081), (.037, -.082, s * .073), (.045, -.108, s * .063)], 9, .0012, .0030, (.5, 0, s)))
        hairs.append(comb.lock([(-.014, -.038, s * .084), (-.020, -.062, s * .076), (-.028, -.082, s * .066), (-.024, -.100, s * .060)], 6, .0010, .0028, (.1, 0, s)))
        hairs.append(comb.lock([(-.060, -.036, s * .058), (-.066, -.058, s * .054), (-.060, -.080, s * .050), (-.066, -.098, s * .046)], 6, .0009, .0034, (-.5, 0, s)))
        # 귀 밑을 지나 쪽으로 넘어가는 끝선: 짧은 올이 비스듬히 빠져나온다
        for x in np.linspace(.034, -.048, 8) + dice.uniform(-.004, .004, 8):
            if abs(x - .014) < .019: continue      # 귀는 비워 둔다
            go = dice.uniform(.8, 1.3); q = np.array([(x + .012, -.034, s * .090), (x, -.046, s * .086), (x - .012 * go, -.056 - .003 * go, s * .080), (x - .028 * go, -.060 - .008 * go, s * .074)]); q[:3] = (comb.sit(comb.sit(c + q[:3] @ t.T, .0006), .0006) - c) @ t; q[3, 2] = q[2, 2] - s * .003
            hairs.append(comb.lock([tuple(e) for e in q], 5, .0010, .0020, (0, -.2, s)))
    body = f.mesh(); plain(body); q = (body[0] - c) @ t; over = np.exp(-((q[:, 0] - .008) / .034) ** 2 - ((q[:, 1] + .034) / .017) ** 2) * (np.abs(q[:, 2]) > .05) * (np.round(body[3][:, 2] * 255) == HAIR)
    body[3][:, 1] += (np.minimum(body[3][:, 1], .42) - body[3][:, 1]) * np.minimum(over * 1.5, 1)      # 귀 위로 말려 드는 머리끝은 그늘지게
    at, *rest = join([body, face(f), ear(-1), ear(1)] + hairs); return seat(at).astype(np.float32), *rest


def even_tone(nrm, tone):
    """살의 밝기 단계(여섯 칸) 한가운데에 머물게 하는 (그늘, 볼록함). 하늘 쪽을 볼수록 밝아지는 몫을 미리 빼서 단계 끝에서 얼룩지지 않는다"""
    want = tone - .10 * nrm[:, 1]; open_ = np.maximum((want + .236) / 1.181, .77); return open_, .5 + (want + .236 - open_ * 1.181) / .76      # 뒤의 수는 clay.gdshader 의 식에 Plaza.gd 의 deep .40, carve .76 을 넣은 값


THROAT = 4 / 6      # 턱 밑과 목은 얼굴보다 한 단계 어둡다. 갈리는 선은 턱선에만 온다


def plain(m):
    """머리카락 밑으로 보이는 살(목덜미, 귀 뒤)을 목과 같은 밝기로 고르게 칠한다"""
    skin = np.round(m[3][:, 2] * 255) == SKIN; m[3][skin, 0], m[3][skin, 1] = even_tone(m[1][skin], THROAT)


def ear(s):
    """귀. 블렌더 재단의 공식 모형(ear_from_blender.py)을 머리카락 밑으로 윗부분만 가려지게 앉힌다. s 는 -1 왼쪽, 1 오른쪽"""
    d = np.load(EAR); at, faces = d["at"].astype(float), d["faces"].astype(int); n = np.zeros_like(at); g = np.cross(at[faces[:, 1]] - at[faces[:, 0]], at[faces[:, 2]] - at[faces[:, 0]])
    for k in range(3): np.add.at(n, faces[:, k], g)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    close = [((at[q, None] - at[None]) ** 2).sum(2) for q in np.array_split(np.arange(len(at)), 12)]; rim = np.concatenate([at[q, 2] - np.where(e < .009 ** 2, at[None, :, 2], 9).min(1) for q, e in zip(np.array_split(np.arange(len(at)), 12), close)])
    deep = np.clip((rim - .0035) / .004, 0, 1) * (n[:, 2] < .2); deep = np.concatenate([(np.exp(-e / .0022 ** 2) * deep).sum(1) / np.exp(-e / .0022 ** 2).sum(1) for e in close]); deep = np.clip((deep - .40) / .10, 0, 1)      # 귓바퀴 안쪽의 우묵한 자리. 자잘한 얼룩 대신 한 덩어리로 모은다
    c, t = FACE; turn = A(1, 1, -s); nrm = (n * turn) @ t.T; col = np.stack([*even_tone(nrm, 5 / 6 - deep / 6), np.full(len(at), SKIN / 255.)], 1)
    return (c + (A(.013, -.046, s * .081) + at * turn) @ t.T).astype(np.float32), nrm.astype(np.float32), faces[:, ::-1] if s < 0 else faces, col.astype(np.float32)


def neck(f, thin=0.):
    """목: 가늘고 둥근 목이 옷깃에서 비스듬히 올라와 귀 밑으로 들어간다. 앞은 쇄골 사이로 내려가 가슴으로 이어지고, 귀 뒤에서 쇄골로 힘줄이 옅게 선다. 점은 몸에 앉힌 자리로 적는다"""
    put = lambda pts, r, k: f.limb([FACE[0] + (A(*p) - SEAT) / SMALL for p in pts], [(e - thin) / SMALL for e in r], k)
    put([(-.048, .825, .0), (-.012, .885, .006), (.026, .950, .013)], [.056, .049, .050], .02)
    put([(.022, .870, .010), (.018, .820, .010), (.030, .755, .010)], [.030, .034, .036], .022)
    for s in (-1, 1): put([(.036, .945, .013 + s * .046), (.026, .880, .011 + s * .031), (.042, .815, .010 + s * .011)], [.010, .007, .006], .020)
    c, t = FACE
    for s in (-1, 1): f.limb([c + t @ A(.002, -.030, s * .062), c + t @ A(-.004, -.074, s * .048)], [.014 - thin, .011 - thin], .018)      # 귀 뒤의 뼈. 턱과 목 사이가 비지 않게 메운다


def face(hair):
    """얼굴 앞면. 눈꺼풀과 입술이 살도록 머리카락보다 촘촘한 칸으로 빚는다. 그늘은 머리카락까지 든 hair 에서 읽는다"""
    c, t = FACE; f = Field(c + A(-.17, -.270, -.112), c + A(.165, .108, .112), .0017); f.now = f.lit = SKIN; neck(f); f.lay(f.low, f.low + f.n * f.step, statue_face.shape(c, t), .016)
    at, nrm, faces, col = f.mesh(); p = (at - c) @ t; y, z = p[:, 1], p[:, 2]
    high = hair.low + (hair.n - 2) * hair.step; shade = sum(np.where(((at + nrm * q) > high).any(1), 1, np.clip((hair.look(at + nrm * q) + .0075) / q * 1.12, 0, 1)) for q in (.022, .040, .062)) / 3; ink = statue_face.read(statue_face.INK, y, z)
    # 그늘은 3mm 칸으로 모아 부드럽게 편다. 그대로 쓰면 뺨에 잔금이 간다
    a, b = np.clip(((y + .160) / .003).astype(int), 0, 99), np.clip(((z + .12) / .003).astype(int), 0, 79); total, count = np.zeros((100, 80)), np.zeros((100, 80)); front = ((nrm @ t)[:, 0] > .15) + 1e-6; np.add.at(total, (a, b), shade * front); np.add.at(count, (a, b), front)
    total, count = statue_face.soft(total, 11), statue_face.soft(count, 11); shade = (total / np.maximum(count, 1e-6))[a, b]
    throat = Field(f.low, f.low + f.n * f.step, .004); neck(throat); under = np.clip((statue_face.shape(c, t)(at[:, 0], at[:, 1], at[:, 2]) - throat.look(at)) / .003 + .5, 0, 1); side = np.clip((.080 - p[:, 0]) / .030, 0, 1)
    # 볼에 얼룩이 지지 않게 얼굴은 고르게 밝히고, 볼 뒤쪽과 목은 한 단계에 머물게 한다
    bump = statue_face.read(statue_face.BUMP, y, z); light = np.maximum(.28 + .62 * shade, .86); (o1, b1), (o2, b2) = even_tone(nrm, 5 / 6), even_tone(nrm, THROAT); mix = lambda u, v, k: u * (1 - k) + v * k
    col[:, 0] = mix(mix(light, o1, side), o2, under) * (1 - ink * (1 - under)); col[:, 1] = mix(mix(bump, b1, side), b2, under)
    return at, nrm, faces, col


def hands():
    """손 모형을 뼈로 굽혀 앉힌다. 왼손은 집게손가락을 왼뺨에, 엄지를 턱 밑에 가볍게 대고, 오른손은 왼 무릎 위에 얹었다"""
    left = pose("Left", .87, seat((.1982, .8159, -.0683)), (-.053, .998, -.013), (.072, -.010, -.997), [(0, 0, 0, 0), (0, 42, 52, 30), (-2, 50, 56, 30), (-6, 55, 52, 28)], {"Index": seat((.1533, .9734, -.0473))}, seat((.1506, .9044, -.008)), (.146, .655, -.112))
    right = pose("Right", .87, (.152, .475, .002), (.36, .03, -.93), (.42, .90, .20), [(-3, 36, 26, 14), (0, 31, 28, 16), (4, 23, 25, 15), (9, 14, 20, 11)], {}, (-.062, -.034, -.121), (.060, .492, .150))
    return join([left.mesh(SKIN), right.mesh(SKIN)])


def touch(m, hand, wide=.0065):
    """손이 닿거나 스치는 자리에 옅은 그늘을 넣어 손가락이 무릎에서 떨어져 보이게 한다"""
    at, col = m[0], m[3]; hand = hand[::4]; pick = np.flatnonzero(((at > hand.min(0) - wide) & (at < hand.max(0) + wide)).all(1) & (col[:, 0] > .45))
    for q in np.array_split(pick, max(len(pick) // 2000, 1)): d = np.sqrt(((at[q, None] - hand[None]) ** 2).sum(2).min(1)); col[q, 0] -= .13 * np.clip(1 - d / wide, 0, 1) * np.clip((col[q, 0] - .5) / .3, 0, 1)


def luggage():
    f = Field((-.25, -.03, .30), (.37, .62, 1.21), .0068); t = spin(yaw=-28.5); c = A(.043, .163, .556); at = lambda x, y, z: tuple(c + t @ A(x, y, z)); f.now = WICKER
    # 고리짝: 긴 쪽 .50, 높이 .35, 두께 .155. 굵은 날대 사이로 가로 댓살이 물결치며 지나간다. 두 짝이 맞물린 금이 옆과 위를 한 바퀴 돈다
    def weave(x, y, z):
        q = np.sign(np.sin((x + z) * 2 * np.pi / .052)); r = .0036 * np.sin(y * 2 * np.pi / .0165 + q * .8); return x + np.sign(x) * r, y + np.sign(y) * .0030 * np.sin(x * 2 * np.pi / .0165), z + np.sign(z) * r
    f.box(at(0, 0, 0), (.252, .174, .078), .013, 0, t, bend=weave)
    for y in (-.172, .172): f.limb([at(-.247, y, .074), at(.247, y, .074), at(.247, y, -.074), at(-.247, y, -.074), at(-.247, y, .074)], .0085, .006)
    for x in (-.247, .247):
        for z in (-.074, .074): f.limb([at(x, -.17, z), at(x, .17, z)], .0085, .006)
    ring = [at(.258, -.17, .012), at(.258, .180, .012), at(-.258, .180, .012), at(-.258, -.17, .012)]; f.groove(ring[:2], .0060, .003); f.groove(ring[1:3], .0060, .003); f.groove(ring[2:], .0060, .003)
    f.now = STRAP
    for z, h in ((-.030, .070), (.034, .050)):      # 손잡이 둘: 앞짝 것은 서고 뒤짝 것은 뉘었다
        f.limb([at(-.052, .176, z), at(-.050, .176 + h * .55, z * 1.05), at(-.030, .176 + h, z * 1.1), at(.030, .176 + h, z * 1.1), at(.050, .176 + h * .55, z * 1.05), at(.052, .176, z)], .0082, .004)
    for x in (-.150, .150): f.box(at(x, .182, .006), (.024, .008, .030), .005, .003, t)
    # 접은 양산: 고리짝 위로 비스듬히 기대 손잡이가 그 사람 쪽으로 솟고, 끝은 바깥 바닥에 닿았다
    f.now = CLOTH; a, b = A(.100, .492, .498), A(.108, -.020, 1.158); m = A(.120, .352, .665); q = lambda s: tuple(m + (b - m) * s); d = (b - m) / np.linalg.norm(b - m); e1 = np.cross(d, A(0, 1, 0)); e1 /= np.linalg.norm(e1); e2 = np.cross(d, e1)
    f.limb([q(-.02), q(.10), q(.40), q(.74), q(.80)], [.018, .036, .031, .014, .011], .006)
    for k in range(7):
        w = lambda s, r: tuple(A(*q(s)) + (e1 * np.cos(k * .898 + s * 1.6) + e2 * np.sin(k * .898 + s * 1.6)) * r); f.groove([w(.02, .024), w(.22, .038), w(.46, .032), w(.72, .017)], .0068, .006)
    f.now = STRAP; f.limb([tuple(a), tuple(m)], .0105, .004); f.limb([q(.80), q(.84), q(1.)], [.012, .0095, .0065], .003); f.limb([q(.795), q(.815)], .0135, .003)
    f.limb([tuple(a), tuple(a + A(.004, .018, -.008)), (.120, .517, .506), (.162, .530, .528)], [.0110, .0125, .0140, .0160], .006)
    return f.mesh()


# 대좌의 네 모서리(거리 좌표 x, z): 안쪽 앞, 큰길 앞, 큰길 뒤, 안쪽 뒤. 앞은 상점가 쪽(동쪽)이다. Mouth.gd 의 PLINTH 와 같다
PLINTH = [(-35.25, -1.73), (-35.13, -4.39), (-38.52, -3.66), (-38.32, -1.51)]; MID = (-36.8, -2.85)
WAVE, STONE = 0, 1


def shore():
    """두 단으로 놓은 화강암. 안쪽 절반에는 밀려오는 물결을 새겼고, 큰길 쪽은 둥글게 솟은 물가다. 밑면이 y=0"""
    f = Field((-1.85, -.02, -1.65), (1.85, .46, 1.45), .0165); P = [np.array(p) - MID for p in PLINTH]; lerp = lambda s, t: (P[0] * (1 - s) + P[1] * s) * (1 - t) + (P[3] * (1 - s) + P[2] * s) * t
    ring = [lerp(*q) for q in ((.11, .065), (.88, .065), (.88, .95), (.11, .95))]; dice = np.random.default_rng(296); N = dice.random((64, 64))
    def puff(x, y):
        i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); g = lambda a, b: N[(j + b) % 64, (i + a) % 64]
        return ((g(0, 0) * (1 - u) + g(1, 0) * u) * (1 - v) + (g(0, 1) * (1 - u) + g(1, 1) * u) * v) * 2 - 1
    def edge(x, z, inset):
        d = np.full(np.broadcast(x, z).shape, -9., np.float32)
        for a, b in zip(ring, ring[1:] + ring[:1]): e = b - a; n = np.array([e[1], -e[0]]) / np.hypot(*e); n = n if (a - np.mean(ring, 0)) @ n > 0 else -n; d = np.maximum(d, (x - a[0]) * n[0] + (z - a[1]) * n[1] + inset)
        return d
    def where(x, z):      # 대좌 안의 자리: s 는 안쪽 0 에서 큰길 1, t 는 앞 0 에서 뒤 1
        s = np.clip((P[0][1] - z) / 2.6, 0, 1); t = np.clip((P[0][0] - x) / 3.2, 0, 1); return np.clip((s - .11) / .77, 0, 1), np.clip((t - .065) / .885, 0, 1)
    def rise(x, z):
        s, t = where(x, z); gap = .40 + .13 * t + .035 * np.sin(t * 7 + .6) + .012 * np.sin(t * 23) - s; far = np.clip(-gap / .58, 0, 1)
        land = .165 + .13 * np.sin(np.pi * far ** .72 * .86) - .03 * abs(t - .45) + .004 * puff(s * 60, t * 60)
        swell = np.sin((gap * 2.1 + .16 * puff(s * 5, t * 5)) * 2 * np.pi * 2.6); sea = .110 + .085 * np.exp(-((gap - .05) / .040) ** 2) + .026 * np.sign(swell) * abs(swell) ** .8 * np.clip((gap - .02) / .1, 0, 1) + .026 * puff(s * 13, t * 9) + .018 * puff(s * 31, t * 22)
        return np.where(gap < 0, land, sea), gap
    def fn(x, y, z):
        h, gap = rise(x, z); lower = np.maximum(edge(x, z, 0.), y - .134); upper = np.maximum(edge(x, z, .014), (y - .14 - h) * .8); return np.maximum(np.minimum(lower, upper), -y)
    f.lay((-1.8, 0, -1.6), (1.8, .45, 1.4), fn); m = f.mesh(); h, gap = rise(m[0][:, 0], m[0][:, 2]); m[3][:, 2] = np.where((gap > 0) & (m[0][:, 1] > .2), WAVE, STONE) / 255.; return m


def draw():
    h, rest = hands(), [body(), feet(), head(), luggage()]
    touch(rest[0], h[0])
    save("st_traveler", join([*rest, h])); save("st_shore", shore())
