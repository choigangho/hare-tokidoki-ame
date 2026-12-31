"""길을 오가는 사람. 한 사람을 통째로 찍지 않고 몸, 머리, 팔, 든 것을 따로 찍어 두고 게임에서 깊이대로 겹친다(Passer.gd, passer.gdshader).
색 대신 재료와 밝기의 번호를 남기므로 같은 그림 한 벌이 사람마다 다른 색을 입는다. 몸 열둘 × 머리 스물넷 × 든 것 × 색이라 그림은 몇백 MB 인데 사람은 수천이 나온다.
    python3 tools/pixel/passers.py              모두
    python3 tools/pixel/passers.py b_suit h_01  그것만
한 점은 R 번호(1+재료*7+밝기, 0 은 빈칸), G·B 면의 방향, A 깊이. 몸은 좌우가 같아 아홉 방향만 찍고 나머지는 뒤집어 쓴다."""
import json, math, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
import people, figure
from people import V, S_, noise
from figure import unit

ART = people.ART; S = 2; W, H, FOOT, PPM = 288, 392, 12, 192; DEEP = 1.28; DIRS = 16
MATS = "skin hair top low shoe sole over over2 top2 low2 sock sock2 belt tie trim lace sole2 lip dark brow lash white iris frame scarf hat hat2 bag bag2 wire leaf mask phone glow paper um".split()

# ---- 걸음. 보폭과 무릎, 기울기, 엉덩이와 어깨의 흔들림이 몸마다 다르다
def gait(step=.30, lift=.045, lean=.055, twist=.13, wide=.075, splay=.05, firm=.996, bob=.95, sway=.012):
    """firm: 디딘 다리가 펴진 정도(1 이면 곧게), bob: 엉덩이가 오르내리는 만큼(1 이면 다리 길이 그대로)"""
    def go(t):
        a, b = foot(t), foot(t + .5); s = S_(t, 1, .25)
        return dict(hip=(sway * S_(t), rise()[int(t % 1 * 48 + .5) % 48], 0), lean=lean, twist=-twist * s, feet=((-wide, a[1], a[0]), (wide, b[1], b[0])), toe=(a[2], b[2]), splay=splay, arms={0: (.05 - .33 * s, .3, .10), 1: (.05 + .33 * s, .3, .10)})
        # 엉덩이는 디딘 다리가 펴지는 높이를 따라 오르내린다. 높이를 따로 정해 두면 무릎을 굽힌 채 걷는다
    def rise():
        if not go.high:
            k = go.tall; reach = lambda f: (math.sqrt((.85 * k * firm) ** 2 - f[0] ** 2) + f[1] + .02) / k
            need = [min([reach(foot(i / 48 + h)) for h in (0, .5) if (i / 48 + h) % 1 < .58]) for i in range(48)]; low = min(need); need = [low + (q - low) * bob for q in need]
            go.high = [sum(need[(i + j) % 48] for j in range(-2, 3)) / 5 for i in range(48)]
        return go.high
    heel, push = .018 * step / .3, .085 * step / .3
    def foot(u):
        u %= 1
        if u < .58: q = u / .58; return step - 2 * step * q, .075 + heel * max(0., 1 - q / .16) + push * people.ease((q - .60) / .40), .05 * max(0., 1 - q / .16) if q < .60 else -.07 * (q - .60) / .40      # 뒤꿈치로 딛고 앞꿈치로 민다
        q = (u - .58) / .42; return -step + 2 * step * people.ease(q), .075 + push * (1 - q) ** 1.5 + heel * q + lift * math.sin(math.pi * q), -.07 + .12 * q
    def stand(t):      # 숨만 쉰다
        b = S_(t) * .004; return dict(hip=(.0, (.85 * go.tall * min(firm, .985) + .095) / go.tall + b, 0), lean=lean * .7 + b, feet=((-wide - .012, .075, .015), (wide + .012, .075, -.015)), splay=.10 + splay, arms={0: (.04, .15, .09), 1: (.04, .15, .09)})
    go.high = []; go.tall = 1.; go.step = 2 * step / .58; go.stand = stand; return go


# ---- 옷. X 는 figure.body 가 셈해 둔 자리들
def shell(c, X, o, low, thick=.005, gap=(0, 0), m="over", tag="coat", amp=.006, freq=8, hem=0., drop=.05):
    """몸통을 감싸는 겉옷 한 벌. o 만큼 뜨고 엉덩이에서 low 만큼 내려온다"""
    w, d, b, k = X.w, X.d, X.belly, X.k; lo = X.hip + V(0, -low, 0) + X.swing * min(.9, low * 1.6); H_ = .46 * k + .045 + low; q = lambda y: (y + low) / H_; sp = X.spread * min(1, low / .3)
    c.part(tag); c.loft(lo, X.topy, [(0, w * 1.05 + o + hem, d * 1.12 + o + hem + sp + b * .8), (q(.03), w * 1.04 + o + hem * .6, d * 1.10 + o + hem * .6 + b + sp * .5), (q(.15 * k), w * X.wa * 1.08 + o, d * .97 + o + b), (q(.30 * k), w * 1.06 + o, d * 1.13 + o + b * .35), (q(.41 * k), w * (1.10 - .10 * X.who.get("soft", 0)) + o, d * 1.02 + o), (q((.46 - X.slope * .5) * k), X.sw * .84, d * .88), (1, X.sw * .44, .058)], X.fore, m, up=V(0, 1, 0) if low > .2 else X.spine, thick=thick, gap=gap, amp=amp, freq=freq, seed=X.seed)
    for sx in (-1, 1): c.rod(X.neck + V(0, -.050, -.018), X.chest + X.out(sx * X.sw * .84, -.010 - X.slope, 0), .040, .050 if not X.fem else .041, m, .03)
    if X.fem:
        for sx in (-1, 1): a = X.hip + X.spine * .285 * k + X.out(sx * .052, 0, d * .74 + o * .5); c.rod(a, a + X.spine * .02, .046, .042, m, .04)
    return lo


def ring(c, X, y0, y1, o, m, k=0., tag="coat", dy=0.):
    a = X.hip + X.spine * y0; b = X.hip + X.spine * y1; c.part(tag); w, d = X.w, X.d; c.loft(a, b, [(0, w * 1.02 + o, d * 1.09 + o + X.belly), (.5, w * 1.02 + o + .003, d * 1.09 + o + .003 + X.belly), (1, w * 1.01 + o, d * 1.07 + o + X.belly)], X.fore, m, k, up=X.spine, amp=.002, freq=30, seed=X.seed)


def collar(c, X, r=.070, h=.05, m="over", gap=(.05, .06), up=0.):
    n = X.neck + V(0, -.030 + up, -.004); c.part("collar"); c.loft(n + V(0, -.028, 0), n + V(0, h - .018, -.004), [(0, r + .006, r + .004), (.6, r, r - .002), (1, r + .003, r + .002)], X.fore, m, thick=.0065, gap=gap)


def buttons(c, X, ys, o, m="sole", x=0.):
    for y in ys: c.part("button"); q = X.hip + X.spine * y * X.k + X.out(x, 0, X.d * np.interp(y, [0, .15, .3, .42], [1.12, .98, 1.13, .98]) + o + X.belly * np.interp(y, [0, .2, .35], [1, .9, .2])); c.rod(q, q + X.fore * .003, .0068, .0068, m)


def bag_pockets(c, X, o, y=.05):
    for sx in (-1, 1): c.part("flap"); q = X.hip + X.spine * y + X.out(sx * X.w * .66, 0, X.d * .98 + o + X.belly * .8); c.rod(q + X.out(-sx * .030, .004, .012), q + X.out(sx * .030, -.004, -.014), .012, .012, "over", flat=(unit(X.out(sx * .5, 0, .86)), .35))


def cardigan(c, X):
    shell(c, X, .010, .10, gap=(.010, .090), thick=.0055, amp=.007); ring_ = X.hip + V(0, -.10, 0)
    c.part("hem"); c.loft(ring_ + V(0, -.012, 0) + X.swing * .15, ring_ + V(0, .030, 0) + X.swing * .15, [(0, X.w * 1.05 + .011, X.d * 1.12 + .012 + X.belly * .8), (1, X.w * 1.05 + .013, X.d * 1.12 + .014 + X.belly * .8)], X.fore, "over2", up=V(0, 1, 0), thick=.005, gap=(.010, .012)); buttons(c, X, (-.02, .05, .12, .19), .020, "trim", .016); bag_pockets(c, X, .014, .0)


def puffer(c, X, low=.08, n=5):
    """솜을 넣어 마디마다 부푼 겉옷"""
    top_ = .455 * X.k; ys = np.linspace(-low, top_ - .02, n + 1); w, d = X.w, X.d
    for i in range(n):
        a, b = ys[i], ys[i + 1]; f = lambda y: (w * np.interp(y, [-.3, 0, .15, .30, .41, .46], [1.16, 1.06, X.wa * 1.10, 1.08, 1.08, .92]) + .012, d * np.interp(y, [-.3, 0, .15, .30, .41, .46], [1.35, 1.14, 1.02, 1.16, 1.06, .92]) + .014 + X.belly * np.interp(y, [0, .25, .45], [1, .8, 0]) + X.spread * np.interp(y, [-.3, 0], [.8, .1])); lo, hi = X.hip + X.spine * a + X.swing * max(0, -a) * 1.8, X.hip + X.spine * b + X.swing * max(0, -b) * 1.8
        c.part("puff"); (r0, z0), (r1, z1), (rm, zm) = f(a), f(b), f((a + b) / 2); c.loft(lo, hi, [(0, r0 - .012, z0 - .012), (.16, r0 + .003, z0 + .003), (.5, rm + .013, zm + .013), (.84, r1 + .003, z1 + .003), (1, r1 - .012, z1 - .012)], X.fore, "over", up=X.spine, amp=.005, freq=5, seed=X.seed + i)
    c.part("puff"); c.loft(X.hip + X.spine * (top_ - .03), X.topy, [(0, w * 1.02, d), (.5, X.sw * .8, d * .86), (1, X.sw * .42, .058)], X.fore, "over", up=X.spine)
    for sx in (-1, 1): c.rod(X.neck + V(0, -.050, -.018), X.chest + X.out(sx * X.sw * .84, -.008, 0), .044, .056 if not X.fem else .048, "over", .03)
    collar(c, X, .078, .070, gap=(.012, .03)); a, b = X.hip + X.spine * -low + X.fore * (d * 1.2 + .026 + X.belly), X.hip + X.spine * .40 * X.k + X.fore * (d * 1.04 + .022); c.part("zip"); c.cord([a, X.hip + X.spine * .15 + X.fore * (d * 1.02 + .029 + X.belly), X.hip + X.spine * .3 * X.k + X.fore * (d * 1.16 + .030 + X.belly * .4), b], [.0036] * 4, "over2")


def longpuff(c, X): puffer(c, X, .40, 9)


def hoodie(c, X):
    shell(c, X, .013, .07, thick=0, amp=.009, freq=6); a = X.hip + V(0, -.07, 0); c.part("hem"); c.loft(a + V(0, -.020, 0), a + V(0, .022, 0), [(0, X.w * 1.02 + .008, X.d * 1.09 + .010 + X.belly), (1, X.w * 1.04 + .012, X.d * 1.11 + .014 + X.belly)], X.fore, "over2", up=X.spine)
    c.part("pocket"); y = X.hip + X.spine * .06; c.loft(y - X.spine * .055, y + X.spine * .055, [(0, X.w * 1.03 + .018, X.d * 1.08 + .023 + X.belly), (1, X.w * .98 + .016, X.d * 1.01 + .022 + X.belly)], X.fore, "over", up=X.spine, thick=.004); c.add(0, y + X.out(-.4, 0, -.115), y + X.out(.4, 0, -.115), "over", .003, ra=.20, rb=.20, cut=1)
    n = X.neck + V(0, -.018, -.010); c.part("hood"); pts = [n + X.out(math.sin(q) * .082, -.030 + .040 * (1 - math.cos(q)) / 2, math.cos(q) * .074 + .004) for q in np.linspace(-2.9 + math.pi, 2.9 + math.pi, 11)]
    pts = [n + X.out(math.sin(q) * .080, -.034 + .036 * (1 - math.cos(q)) / 2, math.cos(q) * .076) for q in np.linspace(.18, math.tau - .18, 13)]; c.cord(pts, [.014 + .012 * math.sin(i / 12 * math.pi) for i in range(13)], "over", .01); c.rod(n + X.out(0, -.02, -.088), n + X.out(0, -.115, -.108), .052, .026, "over", .035, flat=(X.fore, .62))      # 등에 늘어진 모자
    for sx in (-1, 1): c.part("lace"); a = n + X.out(sx * .022, -.052, .078); c.cord([a, a + V(0, -.05, .010), a + V(sx * .004, -.105, .012)], [.0030, .0030, .0036], "trim")


def gakuran(c, X): shell(c, X, .012, .13, thick=0, amp=.004); collar(c, X, .062, .046, gap=(.004, .006), up=.004); buttons(c, X, (-.07, .03, .13, .23, .33), .016, "wire")
def blouson(c, X):
    shell(c, X, .018, .03, thick=0, amp=.010, freq=6); a = X.hip + V(0, -.03, 0); c.part("hem"); c.loft(a + V(0, -.026, 0), a + V(0, .018, 0), [(0, X.w * 1.0 + .010, X.d * 1.07 + .012 + X.belly), (1, X.w * 1.03 + .013, X.d * 1.10 + .015 + X.belly)], X.fore, "over2", up=X.spine); collar(c, X, .070, .058, gap=(.018, .045)); d = X.d
    c.part("zip"); c.cord([X.hip + X.spine * y * X.k + X.fore * (d * q + .020 + X.belly * b) for y, q, b in ((-.05, 1.10, 1), (.15, .97, 1), (.30, 1.13, .35), (.41, 1.0, 0))], [.0042] * 4, "wire")
def towel(c, X):      # 목에 두른 수건
    n = X.neck + V(0, -.020, .0); c.part("scarf"); c.cord([n + X.out(math.sin(q) * .078, .022 * -math.cos(q) - .012, math.cos(q) * .072) for q in np.linspace(.35, math.tau - .35, 9)], [.020] * 9, "scarf", .012, amp=.003, freq=40)
    for sx in (-1, 1): a = n + X.out(sx * .030, -.030, .072); c.cord([a, X.hip + X.spine * .34 * X.k + X.out(sx * .046, 0, X.d * 1.1 + .034 + X.belly * .5), X.hip + X.spine * .22 * X.k + X.out(sx * .050, 0, X.d * 1.08 + .040 + X.belly * .95)], [.018, .024, .024], "scarf", .01, flat=(X.fore, .4))
def muffler(c, X):
    n = X.neck + V(0, -.004, .006); c.part("scarf"); c.loft(n + V(0, -.050, 0), n + V(0, .034, -.002), [(0, .082, .078), (.3, .096, .094), (.7, .091, .090), (1, .068, .068)], X.fore, "scarf", amp=.010, freq=10, seed=X.seed); a = n + X.out(.034, -.03, .080); c.part("scarf"); b = X.hip + X.spine * .27 * X.k + X.out(.046, 0, X.d * 1.12 + .050); c.cord([a, b, b - X.spine * .10], [.022, .030, .032], "scarf", .012, flat=(X.fore, .42), amp=.004, freq=26)
def ribbon(c, X):
    a = X.neck + X.out(0, -.050, .058); c.part("tie"); c.rod(a, a + X.fore * .004, .009, .009, "tie")
    for sx in (-1, 1): c.part("tie"); c.cord([a, a + X.out(sx * .034, .006, .004)], [.005, .013], "tie", flat=(X.fore, .5)); c.cord([a, a + X.out(sx * .014, -.055, .010)], [.005, .009], "tie", flat=(X.fore, .5))
def longskirt(c, X, end=.13, wide=.175, pleat=1.0):
    low = X.hip[1] - end; c.part("skirt"); c.loft(X.hip + V(0, -low, 0) + X.swing * 1.15, X.hip + V(0, .06, 0), [(0, wide, wide * .84 + X.spread * 1.75), (.35, wide * .95, wide * .78 + X.spread * 1.15), (.7, .154 + .02 * (X.fat - 1), .132 + X.spread * .45), (.88, X.w * 1.08 + .010, X.d * 1.20 + .012 + X.belly * .6), (1, X.w * .98 + .004, X.d * 1.04 + .006 + X.belly)], X.fore, "low", up=V(0, 1, 0), amp=.004, freq=9, seed=X.seed, pleat=pleat)
def boots(c, X, h=.24, m="shoe", r=.050):
    for kn, ft in zip(X.knees, X.feet): u = unit(kn - ft); c.part("boot"); c.rod(ft + V(0, -.01, -.002), ft + u * h, r * .92, r, m); c.part("boot"); c.rod(ft + u * (h - .012), ft + u * h, r + .003, r + .003, m)
def belly_apron(c, X):      # 허리 아래로 두른 앞치마
    shell(c, X, .012, .02, thick=0, m="top", tag="torso"); w, d = X.w, X.d; q = X.hip + X.spine * .10; c.part("apron"); c.loft(X.hip + V(0, -.44, 0) + X.swing * .85, q, [(0, w * 1.12 + .024, d * 1.3 + .026 + X.spread), (.6, w * 1.08 + .020, d * 1.22 + .024 + X.belly + X.spread * .35), (1, w * X.wa + .026, d * .98 + .028 + X.belly)], X.fore, "over", up=V(0, 1, 0), thick=.005, gap=(-.10, -.10), amp=.008, freq=11, seed=X.seed, pleat=.9)
    c.part("belt"); c.loft(q - X.spine * .020, q + X.spine * .014, [(0, w * X.wa + .028, d * .98 + .032 + X.belly), (1, w * X.wa + .026, d * .98 + .030 + X.belly)], X.fore, "over2", up=X.spine)


# 여름과 장마 옷
def loose(low=.06, o=.010, hem=.004, m="top", **k): return lambda c, X: shell(c, X, o, low, thick=0, m=m, tag="torso", hem=hem, **k)      # 바지 위로 내어 입은 윗옷
def seat(c, X, o=.012, y0=-.10, y1=.030): c.part("skirt"); w, d = X.w, X.d; c.loft(X.hip + V(0, y0, 0) + X.swing * .12, X.hip + X.spine * y1, [(0, w * .90, d * .86), (.45, w * 1.02 + o * .4, d * 1.10 + o * .4 + X.belly * .5), (.75, w * 1.04 + o * .8, d * 1.13 + o * .8 + X.belly * .8), (1, w * 1.02 + o * .6, d * 1.08 + o * .6 + X.belly)], X.fore, "low", up=V(0, 1, 0), amp=.003, freq=6, seed=X.seed)      # 엉덩이를 덮는 아래옷의 윗부분
def tucked(c, X): seat(c, X); ring(c, X, .012, .046, .010, "belt", tag="belt"); c.part("belt"); q = X.hip + X.spine * .029 + X.fore * (X.d * 1.09 + .012 + X.belly); c.rod(q + X.out(-.012, 0, 0), q + X.out(.012, 0, 0), .011, .011, "wire", flat=(X.fore, .4))
def necktie(c, X): a = X.neck + X.out(0, -.046, .056); d = X.d; c.part("tie"); c.rod(a, a + V(0, -.014, .004), .011, .009, "tie"); c.cord([a + V(0, -.014, .002), X.hip + X.spine * .31 * X.k + X.fore * (d * 1.10 + .010 + X.belly * .3), X.hip + X.spine * .13 * X.k + X.fore * (d * 1.0 + .010 + X.belly)], [.008, .016, .021], "tie", .004, flat=(X.fore, .35))
def shorts(c, X, end=.10):
    for sx, kn, ft in zip((-1, 1), X.knees, X.feet): h = X.hip + V(sx * .082 * X.fat, -.02, 0); u = unit(kn - h); c.part("shorts"); r = X.rr; c.loft(kn + u * (end - .12), h, [(0, r * 1.22, r * 1.24), (.5, r * 1.14, r * 1.16), (1, r * 1.04, r * 1.10)], X.fore, "low", amp=.006, freq=6, seed=X.seed + sx)
    c.part("shorts"); c.loft(X.hip + V(0, -.10, 0), X.hip + V(0, .04, 0), [(0, X.w * .98, X.d * 1.10), (1, X.w * 1.02, X.d * 1.08 + X.belly)], X.fore, "low")
def vest(c, X): shell(c, X, .010, .05, gap=(.020, .080), thick=.0055); buttons(c, X, (.0, .07, .14), .019, "trim", .020); bag_pockets(c, X, .014, .03)
def raincoat(c, X):      # 품이 넓고 아래로 퍼지는 비옷
    shell(c, X, .026, .50, thick=0, hem=.036, amp=.004, freq=3); collar(c, X, .074, .052, gap=(.02, .05)); d = X.d; c.part("zip"); c.cord([X.hip + V(0, -.46, 0) + X.swing * .85 + X.fore * (d * 1.12 + .072 + X.spread), X.hip + X.fore * (d * 1.12 + .030 + X.belly), X.hip + X.spine * .3 * X.k + X.fore * (d * 1.13 + .028), X.hip + X.spine * .41 * X.k + X.fore * (d * 1.02 + .028)], [.0042] * 4, "over2")
def smock(c, X):      # 소매 달린 흰 앞치마
    shell(c, X, .022, .30, thick=0, hem=.022, amp=.004, freq=4); c.rod(X.hip + V(-.062, -.045, -.026), X.hip + V(.062, -.045, -.026), .108, .108, "over", .09); c.part("lace"); a = X.hip + X.spine * .13 - X.fore * (X.d + .030); [c.cord([a, a + X.out(s * .040, .012, -.012), a + X.out(s * .046, -.024, -.008), a], [.006, .010, .009, .006], "over2", .004) for s in (-1, 1)]; [c.cord([a, a + X.out(s * .022, -.13, -.010)], [.007, .009], "over2") for s in (-1, 1)]; ring(c, X, .115, .140, .018, "over2", tag="belt")
def hooded(c, X):      # 등 뒤로 젖힌 얇은 모자
    n = X.neck + V(0, -.018, -.010); c.part("hood"); c.cord([n + X.out(math.sin(q) * .076, -.036 + .034 * (1 - math.cos(q)) / 2, math.cos(q) * .072) for q in np.linspace(.18, math.tau - .18, 13)], [.010 + .011 * math.sin(i / 12 * math.pi) for i in range(13)], "over", .01); c.rod(n + X.out(0, -.02, -.080), n + X.out(0, -.095, -.098), .046, .022, "over", .035, flat=(X.fore, .55))
def sash(c, X): ring(c, X, .125, .150, .004 - X.w * .16, "belt", tag="belt")
def bust(c, X): [c.rod(X.hip + X.spine * .285 * X.k + X.out(s * .046, 0, X.d * .74), X.hip + X.spine * .30 * X.k + X.out(s * .046, 0, X.d * .74), .048, .042, "top", .045) for s in (-1, 1)]


def wear(*fs):
    def go(c, X):
        for f in fs: f(c, X)
    return go


# ---- 무늬. 다른 재료로 적어 두어, 색을 같게 주면 무지, 다르게 주면 무늬가 된다
def prints(kind_over="", kind_top="", kind_low=""):
    def go(X):
        def mark(name, kind):
            k = X.is_(name)
            if not k.any() or not kind: return
            u, v, n2 = X.round_, X.along, name + "2"
            if kind == "stripe": q = (X.by / .046) % 1 < .42
            elif kind == "pin": q = np.abs((X.bx / .030) % 1 - .5) < .09
            elif kind == "check": a, b = (X.bx / .062) % 1 < .32, (X.by / .062) % 1 < .32; q = a ^ b
            elif kind == "lines": q = ((X.bx / .070) % 1 < .10) | ((X.by / .070) % 1 < .10)
            elif kind == "band": q = (X.by > .20) & (X.by < .275)
            elif kind == "dots": q = np.hypot((X.bx / .034 + .5 * (np.floor(X.by / .034) % 2)) % 1 - .5, (X.by / .034) % 1 - .5) < .24
            elif kind == "yoke": q = X.by > .315
            elif kind == "leaf": q = noise(X.bx * 34 + 60, X.by * 34 + X.bz * 9 + 60) > .64
            else: q = np.zeros_like(k)
            X.put(k & q, n2)
        for a, b in (("over", kind_over), ("top", kind_top), ("low", kind_low)): mark(a, b)
        for name in ("over", "over2", "low", "low2", "scarf", "hat", "bag"):      # 결: figure.paint 이 모르는 옷
            k = X.is_(name)
            if k.any() and not (name in ("over", "over2") and X.who.get("over") in ("coat", "jacket")): X.L[k] += (.09 * X.ns(X.along * 200, X.round_ * 200) + .10 * X.ns(X.bx * 30 + 5, X.by * 26))[k]
        rib = X.is_("over2") & (X.tag == "hem"); X.L[rib] += .10 * np.sign(np.sin(X.bx[rib] * 2 * np.pi / .012))
        z = X.tag == "coat"; X.L[z & (np.abs(X.bx) < X.px * .7) & X.back] -= .06
    return go


C0 = dict(skin="d9a27e", hair="2a2228", top="8a8f9a", low="33384e", shoe="3a2a2c")
def who(**k): return dict(colors=dict(C0), **{**dict(soft=1, crease=.3, top="tee", low="pants", hair="short", over=None), **k})
M, F_ = dict(tall=1.), dict(tall=.94, fem=True)
W_ = wear
# 겨울 묶음. 지금 시장은 장마철이라 찍지 않고 둔다: passers.py --winter
WINTER = {
    # 이름: (사람, 걸음, 어울리는 팔)
    "suit": (who(**M, top="shirt", over="jacket", seed=1, print=prints("pin")), gait(.31, lean=.05, twist=.12), "coat"),
    "trench": (who(**M, top="knit", over="coat", belt=1, seed=2), gait(.33, lean=.03, twist=.09), "coat"),
    "gakuran": (who(**M, seed=3, fat=.92, wear=W_(gakuran), sleeves=1, print=prints()), gait(.30, lean=.02, twist=.15, sway=.020), "coat"),
    "hoodie": (who(**M, seed=4, fat=1.0, baggy=1.22, flare=1.20, wear=W_(hoodie), sleeves=1, print=prints("band")), gait(.28, lean=.10, twist=.18, wide=.095, splay=.16, sway=.026), "coat"),
    "blouson": (who(**M, seed=5, fat=1.14, belly=.035, wear=W_(blouson, towel), sleeves=1, print=prints("yoke")), gait(.27, lean=.0, twist=.10, wide=.105, splay=.24, sway=.030), "coat"),
    "elder": (who(**M, seed=6, fat=1.03, belly=.015, wear=W_(cardigan), sleeves=1, top="shirt", print=prints("lines")) | {"tall": .95}, gait(.175, .020, lean=.15, twist=.06, wide=.080, splay=.20, firm=.988, bob=.9), "coat"),
    "downcoat": (who(**F_, seed=7, wear=W_(longpuff, muffler, boots), sleeves=1, print=prints()), gait(.27, lean=.06, twist=.12, wide=.058, sway=.016), "puff"),
    "duffel": (who(**F_, seed=8, over="coat", top="knit", low="skirt", wear=W_(muffler), print=prints("lines")), gait(.27, lean=.04, twist=.12, wide=.055, sway=.018), "coatf"),
    "sailor": (who(**F_, seed=9, over="jacket", top="shirt", low="skirt", wear=W_(ribbon), print=prints("", "", "lines"), fat=.95) | {"tall": .92}, gait(.27, .05, lean=.03, twist=.17, wide=.055, sway=.018), "coatf"),
    "longskirt": (who(**F_, seed=10, wear=W_(longskirt, cardigan), sleeves=1, top="knit", print=prints("", "stripe", "dots")), gait(.26, lean=.03, twist=.12, wide=.055, sway=.018), "knitf"),
    "mama": (who(**F_, seed=11, fat=1.12, belly=.022, flare=1.35, baggy=1.15, wear=W_(puffer), sleeves=1, print=prints("")), gait(.25, lean=.05, twist=.13, wide=.075, splay=.10, sway=.022), "puff"),
    "granny": (who(**F_, seed=12, fat=1.10, belly=.02, wear=W_(lambda c, X: longskirt(c, X, .24, .165, .8), cardigan), sleeves=1, top="knit", print=prints("check", "", "")) | {"tall": .88}, gait(.14, .015, lean=.30, twist=.04, wide=.072, splay=.16, firm=.986, bob=.9), "knitf"),
    "keeper": (who(**M, seed=13, fat=1.08, belly=.03, wear=W_(belly_apron), sleeve="roll", print=prints("", "stripe")), gait(.28, lean=.05, twist=.12, wide=.09, splay=.15), "roll"),
}
# 장마철의 몸. 어깨 너비(shoulder)와 처진 정도(slope), 목(neck), 앞으로 뺀 고개(poke), 배(belly), 등(걸음의 lean)이 저마다 다르다
BODIES = {
    "office": (who(tall=1., seed=1, top="shirt", sleeve="short", shoulder=.92, slope=.029, neck=-.014, fat=1.04, belly=.012, wear=W_(tucked, necktie), print=prints("", "pin")), gait(.29, lean=.04, twist=.10), "short"),
    "tee": (who(tall=1.02, seed=2, top="tee", sleeve="short", shoulder=.86, slope=.032, neck=-.010, fat=.94, baggy=1.25, flare=1.25, poke=.014, wear=W_(loose(.10, .018, .010)), print=prints("", "band")), gait(.27, lean=.09, twist=.17, wide=.090, splay=.16, sway=.024), "short"),
    "camp": (who(tall=.98, seed=3, top="camp", low="bare", sleeve="short", shoulder=.95, slope=.027, neck=-.018, fat=1.02, wear=W_(shorts), print=prints("", "leaf")), gait(.27, lean=.0, twist=.14, wide=.095, splay=.20, sway=.026), "short"),
    "belly": (who(tall=.96, seed=4, top="shirt", sleeve="short", shoulder=.88, slope=.034, neck=-.030, fat=1.30, belly=.080, wear=W_(loose(.05, .008, .0), towel), print=prints("", "stripe")), gait(.23, lean=-.04, twist=.09, wide=.115, splay=.30, sway=.034), "shortb"),
    "student": (who(tall=.97, seed=5, top="shirt", sleeve="short", shoulder=.84, slope=.030, neck=-.006, fat=.86, wear=W_(tucked), print=prints()), gait(.30, .05, lean=.02, twist=.15, sway=.018), "short"),
    "elder": (who(tall=.93, seed=6, top="shirt", sleeve="short", shoulder=.86, slope=.037, neck=-.022, poke=.030, fat=.98, belly=.022, wear=W_(loose(.03, .003, .0), vest), print=prints("lines")), gait(.165, .020, lean=.17, twist=.06, wide=.080, splay=.20, firm=.988, bob=.9), "short"),
    "keeper": (who(tall=1., seed=7, top="tee", sleeve="short", shoulder=1.04, slope=.024, neck=-.026, fat=1.12, belly=.030, wear=W_(belly_apron), print=prints("", "stripe")), gait(.28, lean=.05, twist=.12, wide=.09, splay=.15), "shortb"),
    "parka": (who(tall=1.03, seed=8, shoulder=.90, slope=.031, neck=-.016, fat=.98, wear=W_(blouson, hooded), sleeves=1, print=prints("yoke")), gait(.31, lean=.07, twist=.12, wide=.08, splay=.10), "coat"),
    "raincoat": (who(tall=.92, fem=True, seed=9, shoulder=.86, slope=.035, neck=-.014, low="bare", wear=W_(raincoat, boots), sleeves=1, print=prints()), gait(.24, .05, lean=.05, twist=.10, wide=.062, sway=.016), "coatf"),
    "dress": (who(tall=.94, fem=True, seed=10, top="tee", low="bare", sleeve="short", shoulder=.92, slope=.028, neck=-.006, fat=.95, wear=W_(lambda c, X: longskirt(c, X, .34, .190, .9), bust, sash), print=prints("", "dots", "dots")), gait(.26, lean=.02, twist=.13, wide=.052, sway=.018), "shortf"),
    "blouse": (who(tall=.97, fem=True, seed=11, top="shirt", sleeve="short", shoulder=.88, slope=.030, neck=-.010, fat=.98, baggy=1.45, flare=1.75, wear=W_(bust, tucked), print=prints("", "stripe")), gait(.29, lean=.03, twist=.12, wide=.060, sway=.018), "shortf"),
    "schoolf": (who(tall=.91, fem=True, seed=12, top="shirt", low="bare", sleeve="short", shoulder=.90, slope=.029, neck=-.008, fat=.94, wear=W_(ribbon, lambda c, X: longskirt(c, X, .455, .176, 1.0), lambda c, X: boots(c, X, .30, "sock2", .043)), print=prints("", "", "lines")), gait(.27, .05, lean=.02, twist=.17, wide=.055, sway=.018), "shortf"),
    "skirt": (who(tall=.93, fem=True, seed=13, top="tee", low="bare", sleeve="short", shoulder=.94, slope=.033, neck=-.016, fat=1.08, belly=.012, wear=W_(longskirt, bust, loose(.10, .024, .010)), print=prints("", "stripe", "lines")), gait(.25, lean=.05, twist=.11, wide=.055, sway=.020), "shortf"),
    "mama": (who(tall=.92, fem=True, seed=14, top="tee", sleeve="short", shoulder=.90, slope=.036, neck=-.028, fat=1.28, belly=.050, baggy=.95, flare=.92, wear=W_(loose(.17, .012, .022), bust), print=prints("", "leaf")), gait(.22, lean=.02, twist=.11, wide=.085, splay=.16, sway=.030), "shortfb"),
    "granny": (who(tall=.86, fem=True, seed=15, shoulder=.86, slope=.038, neck=-.024, poke=.030, fat=1.10, belly=.020, baggy=1.2, flare=.85, wear=W_(smock), sleeves=1, print=prints()), gait(.135, .015, lean=.33, twist=.04, wide=.072, splay=.16, firm=.986, bob=.9), "coatf"),
}


# ---- 머리
def swept(c, X, knot=(.84, -.128), tail=0, top_only=False):
    """이마를 드러내고 뒤로 넘겨 묶은 머리. knot 은 묶은 높이와 뒤로 나온 자리, tail 은 꼬리 길이"""
    f, hw = X.face, X.hw; F = X.fwd; m = "hair"; rnd = np.random.default_rng(X.seed); c.part("hair"); P = lambda a, y, o=0.: f(math.sin(a) * (hw * np.interp(y, [.2, .5, .8, .95, 1.02], [.94, 1.02, .94, .66, .12]) + o), y, math.cos(a) * (np.interp(y, [.2, .5, .8, .95, 1.02], [.090, .102, .094, .066, .01]) + o) - .008)
    c.loft(f(0, .60, -.020), f(0, 1.03, -.010), [(0, hw + .006, .088, -.014), (.4, hw + .008, .096, -.008), (.75, hw * .88 + .005, .084, -.004), (1, .02, .02)], F, m); c.loft(f(0, .22, -.046), f(0, .64, -.034), [(0, .044, .040), (.4, hw * .92, .066), (1, hw + .007, .078)], F, m, .02); k_ = f(0, *knot)
    for sx in (-1, 1):      # 가르마에서 관자놀이로 넘긴 앞머리와 귀 앞에 흘러내린 가닥
        for q in range(4): c.cord([f(.010, 1.0, .030 - .012 * q), P(sx * (.34 + .16 * q), .87 - .02 * q, .010), P(sx * (.80 + .16 * q), .74 - .05 * q, .010), P(sx * (1.15 + .12 * q), .60 - .05 * q, .006)], [.009, .014, .013, .007], m, .008)
        c.cord([P(sx * 1.12, .66, .008), P(sx * 1.24, .46, .010), P(sx * 1.20, .24, .010)], [.009, .007, .0025], m, .005)
    for i in range(29): a = math.radians(np.interp(i, [0, 28], [-128, 128])); y = .765 + .05 * math.cos(a) - .20 * (abs(a) > 1.35) - .16 * (abs(a) > 1.9); c.cord([P(a, y, .004), P(a * 1.15, min(.97, y + .12), .012) if abs(a) < 1.3 else P(a * 1.12, y + .02, .010), k_], [.007, .013, .010], m, .010)
    if tail: s = X.sway; c.part("hair"); c.rod(k_ - F * .006, k_ - F * .010, .019, .019, "tie"); c.part("hair"); c.cord([k_, k_ - F * .034 + V(0, .006, 0), k_ - F * .052 + V(0, -.08 * tail, 0) + s * .3, k_ - F * .040 + V(0, -.19 * tail, 0) + s * .8, k_ - F * .026 + V(0, -.27 * tail, 0) + s], [.016, .024, .028, .021, .005], m, .008, amp=.004, freq=40)
    else: c.part("hair"); c.rod(k_ - F * .004, k_ - F * .016 + V(0, .004, 0), .037, .033, m, .01, amp=.005, freq=70)


def perm(c, X, big=.020, low=.16, full=.012):
    """동네 어머니들의 짧은 볶은 머리"""
    f, hw = X.face, X.hw; c.part("hair"); c.loft(f(0, .50, -.024), f(0, 1.03, -.012), [(0, hw + .004, .084, -.012), (.5, hw + .008, .096, -.004), (1, .03, .03)], X.fwd, "hair"); c.loft(f(0, low, -.052), f(0, .6, -.036), [(0, .05, .042), (1, hw + .008, .076)], X.fwd, "hair", .02)
    for i in range(120):
        y = 1 - 1.55 * (i + .5) / 120; e = math.sqrt(max(0, 1 - y * y)); a = i * 2.39996; n = V(math.sin(a) * e, y, math.cos(a) * e)
        if n[2] > .30 and n[1] < .52 - .08 * math.sin(i * 1.7): continue
        if n[2] > -.05 and n[1] < -.02: continue
        o = f(n[0] * (hw + full), .56 + n[1] * .50, n[2] * (.100 + full) - .012); c.rod(o, o + V(0, .001, 0), *(big * (.82 + .36 * ((i * .618) % 1)),) * 2, "hair", .004, amp=.002, freq=90)


def horseshoe(c, X):
    """정수리가 벗어지고 옆과 뒤만 남은 머리"""
    f, hw = X.face, X.hw; c.part("hair"); c.loft(f(0, .24, -.044), f(0, .72, -.030), [(0, .046, .044), (.4, hw * .95, .070), (.8, hw + .008, .080), (1, hw + .001, .072)], X.fwd, "hair", amp=.004, freq=20)
    for sx in (-1, 1): c.rod(f(sx * (hw + .001), .66, .010), f(sx * (hw + .001), .46, .012), .013, .008, "hair", .008)


def slick(c, X, high=.80):
    """기름을 발라 뒤로 빗어 넘긴 머리"""
    f, hw = X.face, X.hw; c.part("hair"); c.loft(f(0, .58, -.020), f(0, 1.04, -.010), [(0, hw + .007, .088, -.014), (.4, hw + .010, .097, -.008), (.75, hw * .90 + .007, .086, -.002), (1, .02, .02)], X.fwd, "hair"); c.loft(f(0, .20, -.050), f(0, .64, -.036), [(0, .046, .040), (.4, hw * .92, .066), (1, hw + .008, .078)], X.fwd, "hair", .02)
    for i in range(21): x = (i - 10) / 10; e = f(x * hw * .92, high - .10 * x * x, .078 * math.sqrt(max(.05, 1 - x * x * .8))); c.cord([e, f(x * hw * .88, 1.0 - .13 * x * x, .040), f(x * hw * .80, 1.03 - .16 * x * x, -.03), f(x * hw * .7, .72, -.108), f(x * hw * .55, .34, -.098)], [.008, .015, .014, .013, .006], "hair", .010)


def twoblock(c, X):
    """옆은 바짝 깎고 위는 길게 덮은 머리"""
    figure.tress(c, "buzz", X.face, X.hw, X.p, X.sway, X.who); f, hw = X.face, X.hw; rnd = np.random.default_rng(X.seed); c.part("hair"); cr = f(.0, 1.05, -.025)
    for i in range(26): a = i / 26 * math.tau; e = .66 + .05 * math.cos(a * 2) - .10 * (abs(a - math.pi) < .7) + rnd.uniform(-.03, .03); q = lambda y, o: f(math.sin(a) * (hw * np.interp(y, [.5, .8, .95], [1.02, .97, .72]) + o), y, math.cos(a) * (np.interp(y, [.5, .8, .95], [.102, .096, .07]) + o) - .008); c.cord([cr, q(.95, .012), q(.80, .018), q(e, .010)], [.014, .019, .017, .005], "hair", .006)


def tresses(style): return lambda c, X: figure.tress(c, style, X.face, X.hw, X.p, X.sway, X.who)


def cover(kind):
    """쓴 것"""
    def go(c, X):
        f, hw, F = X.face, X.hw, X.fwd; up = X.upn; c.part("cap")
        if kind == "beanie": c.loft(f(0, .66, -.012), f(0, 1.17, -.018), [(0, hw + .017, .113), (.3, hw + .019, .115), (.31, hw + .014, .110), (.65, hw * .92 + .010, .095), (.9, hw * .5, .055), (1, .015, .015)], F, "hat", amp=.003, freq=30); c.part("cap"); c.loft(f(0, .65, -.012), f(0, .79, -.013), [(0, hw + .021, .117), (.5, hw + .025, .121), (1, hw + .021, .117)], F, "hat2", amp=.003, freq=30)
        if kind == "pom": go2 = cover("beanie"); go2(c, X); c.part("cap"); c.rod(f(0, 1.20, -.02), f(0, 1.21, -.02), .030, .030, "hat2", amp=.008, freq=60)
        if kind == "bucket": c.loft(f(0, .74, -.010), f(0, 1.10, -.012), [(0, hw + .021, .114), (.7, hw + .008, .098), (.95, hw * .85, .078), (1, .03, .03)], F, "hat"); c.part("cap"); c.loft(f(0, .60, -.006), f(0, .775, -.010), [(0, hw + .064, .160), (1, hw + .022, .116)], F, "hat", thick=.004, amp=.004, freq=6); c.part("cap"); c.loft(f(0, .76, -.010), f(0, .80, -.010), [(0, hw + .024, .117), (1, hw + .023, .116)], F, "hat2")
        if kind == "beret": c.loft(f(0, .78, -.014), f(0, .87, -.016), [(0, hw + .013, .106), (1, hw + .014, .107)], F, "hat"); c.rod(f(-.012, .99, -.022), f(.022, 1.02, -.030), .100, .094, "hat", .02, flat=(unit(up + F * -.12 + X.right * .22), .40)); c.rod(f(.006, 1.16, -.026), f(.006, 1.20, -.026), .005, .004, "hat", .003)
        if kind == "hunting": c.rod(f(0, .92, -.040), f(0, .87, .045), .104, .094, "hat", flat=(unit(up + F * .16), .48)); c.loft(f(0, .72, -.014), f(0, .84, -.014), [(0, hw + .014, .108), (1, hw + .018, .112)], F, "hat", .01); c.part("cap"); c.rod(f(-.022, .775, .110), f(.022, .775, .110), .046, .046, "hat", flat=(unit(up + F * .35), .16))
        if kind == "wrap":      # 머리에 두른 수건
            c.loft(f(0, .68, -.012), f(0, 1.09, -.014), [(0, hw + .014, .109), (.4, hw + .014, .108), (.8, hw * .80, .080), (1, .02, .02)], F, "hat", amp=.006, freq=9); c.part("cap"); c.loft(f(0, .67, -.012), f(0, .78, -.012), [(0, hw + .017, .113), (1, hw + .018, .114)], F, "hat2", amp=.004, freq=14); c.part("cap"); k = f(.0, .72, -.130)
            for sx in (-1, 1): c.cord([k, k + X.right * sx * .03 - F * .02 + V(0, -.05, 0)], [.012, .017], "hat", flat=(F, .5))
        if kind == "phones":
            c.part("wire"); c.cord([f(math.sin(q) * (hw + .022), .50 + .60 * math.cos(q), -.006) for q in np.linspace(-1.45, 1.45, 11)], [.0065] * 11, "hat2")
            for sx in (-1, 1): c.part("wire"); c.rod(f(sx * (hw + .012), .45, -.004), f(sx * (hw + .028), .45, -.004), .029, .026, "hat", flat=(X.right, .7))
        if kind == "mask":
            c.part("mask"); c.loft(f(0, .035, .010), f(0, .400, .006), [(0, .040, .070), (.25, hw * .80, .092), (.6, hw * .97, .110), (.85, hw * .96, .117), (1, hw * .80, .109)], F, "mask", thick=.0022); c.add(0, f(-.3, .22, -.084), f(.3, .22, -.084), "mask", .002, ra=.125, rb=.125, cut=1)
            for sx in (-1, 1): c.part("lace"); c.cord([f(sx * hw * .98, .36, .042), f(sx * (hw + .014), .52, -.004)], [.0018] * 2, "mask"); c.cord([f(sx * hw * .92, .14, .040), f(sx * (hw + .012), .36, -.006)], [.0018] * 2, "mask")
        if kind == "visor":      # 챙만 있는 햇빛 가리개
            c.loft(f(0, .70, -.012), f(0, .80, -.012), [(0, hw + .020, .116), (1, hw + .018, .114)], F, "hat"); c.part("cap"); c.rod(f(-.040, .73, .105), f(.040, .73, .105), .066, .066, "hat", flat=(unit(up + F * .30), .10))
        if kind == "straw": c.loft(f(0, .76, -.010), f(0, 1.12, -.012), [(0, hw + .018, .112), (.75, hw + .010, .100), (1, hw * .8, .075)], F, "hat"); c.part("cap"); c.loft(f(0, .706, -.008), f(0, .780, -.010), [(0, hw + .094, .186), (.35, hw + .072, .164), (1, hw + .012, .108)], F, "hat", thick=.012, amp=.002, freq=5); c.part("cap"); c.loft(f(0, .77, -.010), f(0, .86, -.010), [(0, hw + .022, .116), (1, hw + .019, .112)], F, "hat2")
        if kind == "hood":      # 뒤집어쓴 비옷 모자
            c.part("hood"); c.loft(f(0, -.06, -.030), f(0, 1.12, -.022), [(0, .066, .066), (.22, hw + .012, .090), (.55, hw + .024, .118), (.82, hw + .008, .104), (1, .025, .03)], F, "over", amp=.005, freq=5); c.add(0, f(0, .10, .150), f(0, .62, .160), "over", .010, ra=.074, rb=.082, cut=1); c.part("hood"); c.cord([f(math.sin(q) * (hw + .003), .46 + .52 * math.cos(q), .070 - .012 * abs(math.sin(q))) for q in np.linspace(-2.5, 2.5, 15)], [.0085] * 15, "over", .004)
        if kind == "tache":
            c.part("hair")
            for sx in (-1, 1): c.cord([f(sx * .002, .290, .106), f(sx * .018, .268, .100), f(sx * .032, .225, .088)], [.0075, .0080, .003], "hair", .004)
        if kind == "goatee": c.part("hair"); c.rod(f(0, .10, .082), f(0, -.02, .078), .018, .007, "hair", amp=.003, freq=60)
    return go


figure.FACES.update(
    gaunt=dict(jaw=.84, full=.88, dy=-.02, tip=.028, nose=1.12, short=-.012, tilt=.02, eye=.80), broad=dict(jaw=1.04, full=1.04, dy=.02, tip=.044, nose=1.25, short=.005, tilt=.14, eye=.78),
    calm=dict(jaw=.84, full=.95, dy=.03, tip=.026, nose=.92, short=.008, tilt=-.02, eye=.82), sharp=dict(jaw=.77, full=.91, dy=.00, tip=.023, nose=.95, short=.0, tilt=.12, eye=.86), kind=dict(jaw=.94, full=1.01, dy=.04, tip=.034, nose=1.08, short=.008, tilt=-.14, eye=.72))
def hd(face, *mane, fem=False, seed=1, **k): return dict(face=face, mane=wear(*mane), fem=fem, seed=seed, **k)
T, K = tresses, cover
HEADS = {      # 나이대 y 젊은이, m 중년, o 노인 / 남 m 여 f
    "ym_side": hd("oval", T("side"), seed=1), "ym_block": hd("sharp", twoblock, seed=2), "ym_mess": hd("soft", T("mess"), seed=3), "ym_cap": hd("calm", T("short"), seed=6, hat="cap"), "ym_glass": hd("calm", T("mess"), seed=7, glasses=1), "ym_short": hd("round", T("short"), seed=5),
    "mm_slick": hd("square", slick, seed=8), "mm_part": hd("long", T("side"), seed=9, glasses=1), "mm_buzz": hd("broad", T("buzz"), K("goatee"), seed=10), "mm_wrap": hd("broad", K("wrap"), seed=11), "mm_mask": hd("oval", T("short"), K("mask"), seed=12), "mm_tache": hd("gaunt", slick, K("tache"), seed=13), "mm_beard": hd("square", T("short"), seed=14, beard=1), "mm_plain": hd("plump", T("short"), seed=18, glasses=1),
    "om_bald": hd("gaunt", horseshoe, seed=15, old=1, glasses=1), "om_hunt": hd("kind", T("short"), K("hunting"), seed=16, old=1, hat="h"), "om_bucket": hd("long", T("short"), K("bucket"), K("tache"), seed=17, old=1, hat="b"), "om_straw": hd("square", T("short"), K("straw"), seed=19, old=1, hat="b"),
    "yf_long": hd("oval", T("long"), fem=True, seed=20), "yf_bob": hd("heart", T("bob"), fem=True, seed=21), "yf_pony": hd("soft", lambda c, X: swept(c, X, (.80, -.122), 1.), fem=True, seed=22), "yf_bun": hd("calm", lambda c, X: swept(c, X, (1.02, -.085)), fem=True, seed=23), "yf_mask": hd("oval", T("long"), K("mask"), fem=True, seed=26), "yf_short": hd("sharp", T("short"), fem=True, seed=27, glasses=1), "yf_hood": hd("heart", T("short"), K("hood"), fem=True, seed=24, hat="b"),
    "mf_low": hd("calm", lambda c, X: swept(c, X, (.42, -.112)), fem=True, seed=28), "mf_bob": hd("long", T("bob"), fem=True, seed=29, glasses=1), "mf_perm": hd("plump", perm, fem=True, seed=30), "mf_tail": hd("kind", lambda c, X: swept(c, X, (.46, -.110), .75), fem=True, seed=31), "mf_visor": hd("round", lambda c, X: perm(c, X, .018, .18, .006), K("visor"), fem=True, seed=35),
    "of_perm": hd("kind", lambda c, X: perm(c, X, .017, .20, .004), fem=True, seed=32, old=1), "of_bun": hd("gaunt", lambda c, X: swept(c, X, (.62, -.124)), fem=True, seed=33, old=1), "of_bucket": hd("round", lambda c, X: perm(c, X, .015, .20, .0), K("bucket"), fem=True, seed=34, old=1, glasses=1, hat="b"), "of_wrap": hd("kind", K("wrap"), fem=True, seed=36, old=1),
}
WINTER_HEADS = {"ym_beanie": hd("long", T("short"), K("beanie"), seed=4, hat="b"), "ym_phones": hd("round", T("short"), K("phones"), seed=5), "yf_beret": hd("round", T("bob"), K("beret"), fem=True, seed=24, hat="b"), "yf_pom": hd("heart", T("long"), K("pom"), fem=True, seed=25, hat="b")}

# ---- 옷장. 몸마다 어울리는 옷 색 묶음이다. 아무 색이나 뽑으면 다 비슷하게 탁해져서, 사람을 떠올리며 하나씩 골랐다
def _(over="", over2="", top="", top2="", low="", low2="", shoe="", **k): return {q: v for q, v in dict(over=over, over2=over2 or over, top=top, top2=top2 or top, low=low, low2=low2 or low, shoe=shoe, **k).items() if v}
WINTER_CLOSET = {
    "suit": [_("3b4258", "4a526c", "e4e4e2", "", "343a4e", "", "2a2022", tie="7a2a30"), _("5c5650", "", "d9dfe6", "", "4e4944", "", "3a2a22", tie="38506a"), _("6d5a44", "7d6a52", "ece4d2", "", "45484e", "", "4a3020", tie="4f5a38"), _("2b2c32", "", "ced6de", "", "2a2b31", "", "1e1c20", tie="8a7438"), _("747a80", "82888e", "f0ece4", "", "5e646a", "", "2e2624", tie="5a3450")],
    "trench": [_("b39468", "", "3a3a44", "", "33343c", "", "3a2a24", belt="94774e"), _("3e4238", "", "b9a888", "", "4a443c", "", "4a3426", belt="33362e"), _("2c3040", "", "a9a49c", "", "3c3c42", "", "221c20", belt="242836"), _("7d7468", "", "5a2e2e", "", "2e2e36", "", "33241e", belt="6a6156")],
    "gakuran": [_("22232c", "", "e8e6e0", "", "22232c", "", "26211f", wire="c2a85c"), _("262a3c", "", "e8e6e0", "", "262a3c", "", "d8d6d0", wire="b0b2b8")],
    "hoodie": [_("7e8288", "7e8288", "", "", "3a4560", "", "d6d2c8"), _("5b3038", "5b3038", "", "", "2c2c32", "", "2a2a2e"), _("3f5a50", "c9bfa6", "", "", "8a7a5e", "", "e0dcd0"), _("c39a4a", "3a3c44", "", "", "33343a", "", "7a3a34"), _("2c2e36", "2c2e36", "", "", "55606e", "", "b84a3a")],
    "blouson": [_("4a5a6c", "39485a", "", "", "4e5a68", "", "3a322c", scarf="e4e0d6"), _("8a7a56", "6e6044", "", "", "5a5244", "", "4a3a2e", scarf="c8d4d8"), _("3a4a3c", "2c382e", "", "", "3c3e42", "", "2e2a28", scarf="d8b8a0"), _("7a3e34", "3a3436", "", "", "3e424c", "", "38302c", scarf="e8e2d0")],
    "elder": [_("6a6048", "544c3a", "d8d2c4", "", "4c4844", "", "4a3a30"), _("5a4a5a", "6e5c6e", "c9d0d4", "", "55524e", "", "3a2e2a"), _("7c4a38", "643a2c", "e2dac8", "", "3e4048", "", "4a3428"), _("4a5c5c", "3a4a4a", "e0d8c0", "", "6a604e", "", "3c3430"), _("9a8a6c", "80725a", "b8c0c4", "", "44464e", "", "54402e")],
    "downcoat": [_("37424a", "a8acb0", "", "", "2c2c34", "", "3a2c28", scarf="b89a78"), _("8c6a5c", "5a4238", "", "", "3a3438", "", "4a322a", scarf="e6ddcc"), _("cfc4ae", "9a8e78", "", "", "4a4a54", "", "5a3e30", scarf="5a6a7a"), _("4a2e3a", "8a7478", "", "", "26262e", "", "241e22", scarf="8a8a90")],
    "duffel": [_("8a5a34", "6e4626", "e4dac4", "", "3a4038", "", "4a2e22", sock="2c2a30", scarf="3c5a4a", belt="8a5a34"), _("39465e", "2c374c", "d8ccb4", "", "6a5a4a", "", "3a2824", sock="26262e", scarf="c08a3c", belt="39465e"), _("a8a29a", "8c867e", "5c3a44", "", "3a3a44", "", "2c2426", sock="4a3a42", scarf="7a3a44", belt="a8a29a"), _("7a3038", "642630", "e8e0d0", "", "2c2e38", "", "2e2224", sock="222228", scarf="d8d0c0", belt="7a3038")],
    "sailor": [_("2f3852", "", "e8e8e6", "", "4c5670", "323a54", "3a2622", sock="26283a", tie="8a2f38"), _("6a5844", "", "ece6d8", "", "6e4a44", "4a302e", "3a2824", sock="e0dcd2", tie="3a5a4a"), _("3a4a44", "", "e8e4da", "", "5a6a5e", "34443c", "2c2220", sock="2a2e2c", tie="b8963e")],
    "longskirt": [_("8a7a94", "", "ece4d4", "", "3f4a44", "", "5a3e30", trim="d8ccb0"), _("d2c09c", "", "7a4a3a", "d8c8a8", "54606e", "c8ccd0", "6a4a36", trim="8a6a44"), _("4c6070", "", "e8dcc4", "7a5a4a", "8a5c44", "", "3a2a26", trim="e4dcc8"), _("a85a48", "", "e8e0d0", "", "3c3a44", "d0b8a0", "4a3028", trim="e8d8b8"), _("5c6a4c", "", "e0d4bc", "", "a08a6a", "e8dcc4", "5a4030", trim="c8b890")],
    "mama": [_("5a6c80", "c8ccd0", "", "", "4a4640", "", "8a8478"), _("a8505a", "e0d8cc", "", "", "3a3c48", "", "5a4038"), _("8a8458", "4a4632", "", "", "5e6876", "", "d8d0c0"), _("463e58", "b8a8c0", "", "", "2e2e36", "", "3a3034")],
    "granny": [_("8c6a7a", "6e5060", "d8ccc0", "", "4e4450", "", "5a4a44", trim="c8b4a0"), _("6a7a6a", "88968a", "e0d8c8", "", "5a4e46", "", "4a3e3a", trim="d8d0b8"), _("a88468", "8a6a52", "e4dcd0", "", "3e4450", "", "4c3c36", trim="6a4a3a"), _("5a6480", "76809a", "ddd2c6", "", "6a5a5e", "", "4a4040", trim="d4ccc0")],
    "keeper": [_("2e4260", "e8e0cc", "d8d4c8", "", "3c3e46", "", "e4e0d6"), _("3c3430", "6a4a34", "8a3a32", "", "34343c", "", "2a2628"), _("5a6a4c", "3e4a34", "e0d6c0", "8a9aa4", "4a4640", "", "3a322e"), _("7a2e2c", "e0d4b8", "2c2c34", "", "3a3a42", "", "26242a")],
}
CLOSET = {
    "office": [_("", "", "e6e8ea", "", "3a3f4e", "", "2a2022", tie="4a5a78", belt="2a2426"), _("", "", "c4d2de", "b4c4d4", "4a4640", "", "3a2a22", tie="7a3038", belt="3a2a22"), _("", "", "efe6d2", "", "585c62", "", "33241e", tie="5a6a48", belt="33241e"), _("", "", "d8ccd4", "c8b8c4", "2e3038", "", "1e1c20", tie="3a3a4c", belt="1e1c20")],
    "tee": [_("", "", "d9d5ca", "3f6a78", "6a6656", "", "d6d2c8"), _("", "", "3a4048", "", "8a8270", "", "2a2a2e"), _("", "", "b8644a", "e4d8bc", "3a4258", "", "e0dcd0"), _("", "", "5e7a68", "", "2e2e36", "", "b84a3a"), _("", "", "c9a24c", "33343c", "50586a", "", "44403c")],
    "camp": [_("", "", "3a6066", "b8c4a8", "b0a078", "", "6a4a34", trim="d8d0b8"), _("", "", "c8745a", "eed8b4", "3e4454", "", "4a3a30", trim="efe4cc"), _("", "", "e4dcc4", "6a8a94", "4a5a4c", "", "7a5a40", trim="8a7a60"), _("", "", "4a4668", "a08ab0", "8c8474", "", "38302c", trim="cfc6d4")],
    "belly": [_("", "", "7a9ab0", "e0e2dc", "4e4a44", "", "3a322c", scarf="ece8de", belt="33241e"), _("", "", "d4c096", "", "3a3e4a", "", "2e2a28", scarf="b8ccd2", belt="33241e"), _("", "", "5a6e54", "8a9a78", "5c5648", "", "4a3a2e", scarf="e8dcc4", belt="33241e"), _("", "", "a8544a", "", "44464e", "", "38302c", scarf="e4e4e0", belt="33241e")],
    "student": [_("", "", "eceae4", "", "26262e", "", "e0dedA".lower(), belt="1e1c20"), _("", "", "e2e8ee", "", "343c54", "", "26211f", belt="26211f")],
    "elder": [_("8a7a54", "6e6040", "dcd6c6", "", "55504a", "", "4a3a30"), _("5a6470", "76808c", "e2dccc", "", "6a604e", "", "3a2e2a"), _("6e4a3a", "8a6450", "c4d0d2", "", "44464c", "", "4a3428"), _("a89c7c", "8c8064", "8c9ca4", "", "4a4a42", "", "54402e")],
    "keeper": [_("2e4a6a", "e8e0cc", "d8d4c8", "", "3c3e46", "", "e4e0d6"), _("3c3430", "6a4a34", "8a3a32", "", "34343c", "", "2a2628"), _("5a6a4c", "3e4a34", "e0d6c0", "8a9aa4", "4a4640", "", "3a322e"), _("7a2e2c", "e0d4b8", "2c2c34", "", "3a3a42", "", "26242a")],
    "parka": [_("4a7080", "3a5866", "", "", "4a463e", "", "c8c2b4"), _("8a8a5a", "6a6a42", "", "", "33363e", "", "3a322c"), _("b8b4a8", "4a5a6a", "", "", "2e3240", "", "5a4030"), _("a8503a", "33343c", "", "", "5a5a50", "", "2c2a2c")],
    "raincoat": [_("d8b440", "b89430", "", "", "", "", "3a5a4a"), _("8ab0b8", "6a929c", "", "", "", "", "e0d8c4"), _("c86a5a", "a8503f", "", "", "", "", "2e3440"), _("6a7a5a", "505e44", "", "", "", "", "6a4a34"), _("cfc4b0", "ac9f8a", "", "", "", "", "7a3a3a")],
    "dress": [_("", "", "4a6a86", "dfe4e2", "4a6a86", "dfe4e2", "e0d4c0", belt="3a546c"), _("", "", "e6dcc6", "", "e6dcc6", "", "7a4a34", belt="8a5a3c"), _("", "", "a84a48", "", "a84a48", "", "3a2826", belt="7a3032"), _("", "", "6e8a6a", "e8e4cc", "6e8a6a", "e8e4cc", "5a4030", belt="50684e"), _("", "", "3a3a4a", "b8a8b8", "3a3a4a", "b8a8b8", "2a2428", belt="26262e")],
    "blouse": [_("", "", "ece4d4", "", "6a5a48", "", "4a3426", belt="4a3426"), _("", "", "b8ccd4", "e8ecec", "d8ccb0", "", "6a4a36", belt="8a6a4a"), _("", "", "d8a08a", "", "3a4050", "", "2e2426", belt="2e2426"), _("", "", "8a9a6c", "", "e0d8c4", "", "7a5a40", belt="6a5038")],
    "schoolf": [_("", "", "eceae6", "", "3a4664", "2a344e", "3a2622", sock2="26283a", tie="8a2f38"), _("", "", "e8ecf0", "", "6a6a70", "505058", "2c2220", sock2="e4e0d8", tie="3a5a7a")],
    "skirt": [_("", "", "e8dcc4", "7a5a4a", "5a7078", "", "6a4a36"), _("", "", "7a3a44", "", "c8b48c", "a89468", "4a3028"), _("", "", "dfe2de", "", "8a5c44", "", "3a2a26"), _("", "", "4c6478", "dcd8cc", "e0d4bc", "", "7a5a40"), _("", "", "c49a4c", "", "3c4a44", "566660", "4a3a30")],
    "mama": [_("", "", "a86a80", "e0b8b8", "3a3c48", "", "8a8478"), _("", "", "5a8a88", "c8d8c4", "4a4640", "", "5a4038"), _("", "", "e0d0b0", "b89a70", "54506a", "", "7a5a48"), _("", "", "5c5a84", "a8a0c8", "2e2e36", "", "3a3034")],
    "granny": [_("ece8de", "ece8de", "", "", "5a4a5c", "", "5a4a44"), _("dfe4e4", "dfe4e4", "", "", "3e4a5a", "", "4a3e3a"), _("a8b0a0", "8c9684", "", "", "5e5044", "", "4c3c36"), _("c0a0a4", "a48488", "", "", "44464e", "", "4a4040")],
}
HAIR = {"y": ["221c22", "2c2226", "4a3226", "6a4630", "33262a", "7a5a3e"], "m": ["2a2428", "342a2a", "4a3a32", "5a4a44", "3a2e2c"], "o": ["b8b4ae", "8e8a88", "d4d0c8", "7a7472", "a49c92"]}
SKIN = ["dca684", "e4b290", "cf9a76", "c48c66", "ebbc9c", "d49c80"]
GEAR = {"hat": ["4a4c56", "7a3e34", "8c7a5a", "3a4e4a", "c0b49a", "2e2e36", "a07a3a", "5a4a62"], "bag": ["6a4632", "3a3e4a", "8c7450", "5a3038", "44563f", "26262c", "b09a78", "7a5a6a"], "paper": ["e6ddc6", "dfe4e6", "e4cfc4"], "um": ["39435a", "2e2e34", "5a3a3e", "4a5a4e", "6a5a48", "7a8290"]}

HEAD_POSE = lambda i: dict(hip=(0, .90, 0), lean=.05, nod=(.03, .03, .36, .03)[i], blink=i == 1, mouth=(0, 0, 0, 1)[i], arms={0: (.05, .2, .09), 1: (.05, .2, .09)})

# ---- 팔. +x 쪽 하나만 찍고 반대쪽은 뒤집는다. (어깨 각, 팔꿈치 굽힘, 벌림)
HANG, UP = (.05, .15, .10), (.42, 1.95, .02)
mixed = lambda a, b, t: tuple(x + (y - x) * people.ease(t) for x, y in zip(a, b))
STILL = [HANG, *(mixed(HANG, UP, i / 5) for i in range(1, 6)), (.10, 1.62, .05), (.42, 1.72, -.14), (.06, 2.42, .10), (.95, .55, .02), (.30, .62, .03), (.30, 2.02, .02), (.44, 1.88, .02), (1.02, 1.62, -.24), (.55, 2.25, .34), (.55, 2.05, .62), (.62, .20, -.10), (-.25, .95, .16)]      # 11·12 부채질, 13 사진 찍기, 14·15 손 흔들기, 16 앞으로 늘어뜨림(신발 끈), 17 허리에 손, 0 늘어뜨림, 1~5 우산 들기, 6 팔에 가방 걸기, 7 전화, 8 어깨끈 잡기, 9 손 뻗기, 10 수레 밀기
ARMS = {"short": who(tall=.98, top="shirt", sleeve="short", fat=.92, slope=.02, shoulder=.9, seed=2), "shortb": who(tall=.98, top="tee", sleeve="short", fat=1.30, seed=3), "shortf": who(tall=.93, fem=True, top="tee", sleeve="short", fat=.98, seed=4), "shortfb": who(tall=.91, fem=True, top="tee", sleeve="short", fat=1.40, seed=5), "coat": who(tall=1.02, sleeves=1, arm=1.20, seed=6), "coatf": who(tall=.90, fem=True, sleeves=1, arm=1.32, seed=7)}
# 덧붙인 팔(k_*). a_* 를 다시 찍지 않아도 되게 따로 둔다. 0 무릎에 얹기, 1 바가지로 물 뜨기, 2~5 뒤로 젖혔다가 앞으로 뿌리기
MORE = [(.50, .80, -.10), (.46, .30, -.04), (-.42, .55, .14), (.12, .42, .04), (.86, .22, .02), (1.12, .34, -.16)]
def swing(t): s = S_(t, 1, .25); late = S_(t, 1, .20); return .05 + .33 * s, .24 + .16 * late, .105


# ---- 우산을 접고 펴는 두 팔(own/reel.py 의 나기 동작). 스물네 장이 편 우산(0)에서 접어 든 우산(23)까지다.
# 팔이 걸음과 이어지게, 접기는 걸음의 절반(phase .5)에서 시작해 1.6초 뒤 처음에서 끝나고, 펴기는 걸음의 처음에서 시작해 unfurl(t) 장을 거슬러 1.6초 뒤 절반에서 끝난다
FOLDING = 24
def folding(key, i):
    """(동작, 우산 자리를 적는 법). l 은 우산을 쥔 +x 쪽 손, r 은 대를 훑어 내리는 손"""
    from own import reel
    arm, side = key.rsplit("_", 1); k = ARMS[arm]["tall"] / .98; u = i / (FOLDING - 1); phase = (.5 + 1.5 * u) % 1; x, y, z = reel.HAND; go = reel.turned((x, y * k, z), (.10, -1., -.35), k)(u, phase)
    pose = dict(hip=(0, .90, 0), lean=.05, arms={0: swing(phase + .5), 1: swing(phase)}, reach=go["reach"]); up, shut, long_, thin, s0 = reel.brolly(u)
    def note(a): h = a["hand"]; return {**a, "grip": (h[0] + .022 * shut, h[1], h[2]), "up": up, "um": (shut, long_, thin, s0)} if side == "l" else {**a, "on": (go["reach"][0][0],)}
    return arm, "arm" if side == "l" else "arm0", pose, note


# ---- 든 것. 손(또는 어깨)을 원점으로 그린다
def props():
    def paper(c, o=V(0, 0, 0)): sack(c, o, .30, .115, .055, "bag", .10)
    def sack(c, o, h, wx, wz, m, neck=.1, k=0.):
        c.part("sack"); c.loft(o + V(0, -neck - h, 0), o + V(0, -neck, 0), [(0, wz, wx), (.1, wz + .004, wx + .003), (.9, wz * .9, wx + .002), (1, wz * .8, wx)], V(0, 0, 1), m, amp=.004 + k, freq=5, seed=3)
        for s in (-1, 1): c.part("lace"); c.cord([o + V(s * wz * .7, -neck, -wx * .5), o + V(s * .006, -.012, -.012), o + V(s * .006, -.012, .012), o + V(s * wz * .7, -neck, wx * .5)], [.0032] * 4, "bag2")
    def leek(c):      # 대파가 삐져나온 장바구니
        sack(c, V(0, 0, 0), .27, .15, .075, "bag", .13, .006)
        for i in range(3): a = V(.012 * (i - 1), -.17, .05 + .016 * i); b = V(.02 * (i - 1), .02, .13 + .035 * i); c.part("leaf"); c.cord([a, b], [.010, .010], "paper"); c.cord([b, b + V(.01 * i, .10, .06), b + V(.02 * (i - 1), .19, .06 + .03 * i)], [.010, .011, .004], "leaf", flat=(V(1, 0, 0), .5))
        c.part("fruit"); c.rod(V(0, -.135, -.06), V(0, -.13, -.055), .040, .038, "tie"); c.rod(V(.02, -.135, .005), V(.02, -.13, .005), .036, .036, "tie")
    def plastic(c): c.part("sack"); c.cord([V(0, -.012, 0), V(0, -.09, 0), V(0, -.20, .0), V(0, -.30, 0)], [.012, .030, .082, .070], "paper", .03, amp=.012, freq=20, flat=(V(1, 0, 0), .72))
    def brief(c): c.part("sack"); c.loft(V(0, -.33, 0), V(0, -.07, 0), [(0, .042, .19), (.06, .046, .195), (.94, .046, .195), (1, .040, .19)], V(0, 0, 1), "bag"); c.part("sack"); c.loft(V(0, -.20, 0), V(0, -.068, 0), [(0, .049, .197), (1, .049, .197)], V(0, 0, 1), "bag2"); c.part("lace"); c.cord([V(0, -.07, -.06), V(0, -.012, -.045), V(0, -.012, .045), V(0, -.07, .06)], [.007] * 4, "bag2"); [(c.part("w"), c.rod(V(.046, -.19, s * .1), V(.054, -.19, s * .1), .010, .010, "wire")) for s in (-1, 1)]
    def furled(c): c.part("um"); c.cord([V(0, .10, -.045), V(0, .125, -.02), V(0, .10, 0), V(0, -.03, 0)], [.010, .011, .011, .010], "bag2"); c.part("um"); c.cord([V(0, -.03, 0), V(0, -.12, .01), V(0, -.50, .055), V(0, -.60, .068)], [.012, .032, .023, .009], "um", amp=.005, freq=12); c.part("um"); c.rod(V(0, -.60, .068), V(0, -.68, .078), .005, .004, "wire")
    def purse(c, y=0.): c.part("sack"); c.loft(V(0, -.30 + y, .0), V(0, -.12 + y, 0), [(0, .050, .125), (.15, .058, .135), (.8, .046, .115), (1, .030, .10)], V(0, 0, 1), "bag"); c.part("lace"); c.cord([V(0, -.12 + y, -.07), V(0, -.005, -.030), V(0, .006, .0), V(0, -.005, .030), V(0, -.12 + y, .07)], [.006] * 5, "bag2"); c.part("w"); c.rod(V(.050, -.15 + y, 0), V(.058, -.15 + y, 0), .012, .012, "wire")
    def phone(c): c.part("p"); c.loft(V(-.012, -.02, .030), V(-.012, .118, -.010), [(0, .036, .006), (1, .036, .006)], V(0, .25, 1), "phone"); c.part("p"); c.rod(V(-.012, .035, .006), V(-.012, .065, -.004), .026, .026, "glow", flat=(unit(V(0, .28, .96)), .12))
    def fan(c): c.part("f"); c.cord([V(0, -.05, 0), V(0, .05, 0)], [.008, .007], "bag2"); c.part("f"); c.rod(V(0, .150, 0), V(0, .165, 0), .105, .108, "paper", flat=(V(1, 0, 0), .06)); c.part("f"); c.rod(V(0, .150, 0), V(0, .165, 0), .050, .052, "tie", flat=(V(1, 0, 0), .16))
    def cart(c):      # 끌고 다니는 장바구니 수레(손잡이가 원점)
        c.part("h"); c.cord([V(-.22, 0, 0), V(0, 0, 0)], [.011] * 2, "bag2"); [(c.part("h"), c.cord([V(x, 0, 0), V(x, -.40, .10), V(x, -.74, .16)], [.008] * 3, "wire")) for x in (-.20, -.02)]
        c.part("sack"); c.loft(V(-.11, -.70, .20), V(-.11, -.24, .17), [(0, .135, .10), (.1, .145, .11), (.9, .145, .115), (1, .13, .10)], V(0, 0, 1), "bag", amp=.006, freq=6); c.part("sack"); c.loft(V(-.11, -.30, .17), V(-.11, -.22, .165), [(0, .150, .120), (1, .140, .11)], V(0, 0, 1), "bag2"); [(c.part("w"), c.rod(V(x, -.745, z), V(x + .02, -.745, z), .050, .050, "phone")) for x in (-.24, .02) for z in (.10, .30)]
    def boxc(c): c.part("b"); c.loft(V(0, -.25, 0), V(0, -.10, 0), [(0, .115, .085), (1, .115, .085)], V(0, 0, 1), "paper"); c.part("b"); c.loft(V(0, -.255, 0), V(0, -.098, 0), [(0, .014, .088), (1, .014, .088)], V(0, 0, 1), "tie"); [(c.part("l"), c.cord([V(s * .05, -.10, 0), V(0, -.012, 0)], [.003] * 2, "tie")) for s in (-1, 1)]
    def flowers(c):
        c.part("b"); c.cord([V(0, -.14, -.02), V(0, .02, .02), V(0, .15, .07)], [.016, .034, .070], "paper", .01, amp=.006, freq=9); r = np.random.default_rng(4)
        for i in range(16): a = V(*(r.uniform(-.065, .065), .19 + r.uniform(-.03, .05), .085 + r.uniform(-.06, .05))); c.part("f"); c.rod(a, a + V(0, .004, 0), .020, .020, ("tie", "trim", "leaf", "tie")[i % 4], amp=.006, freq=90)
    def pail(c):      # 나무 물통
        c.part("b"); c.loft(V(0, -.46, 0), V(0, -.22, 0), [(0, .105, .105), (1, .130, .130)], V(0, 0, 1), "trim", thick=.010); c.part("b"); c.rod(V(0, -.262, 0), V(0, -.255, 0), .118, .118, "phone", flat=(V(0, 1, 0), .10))
        for y in (-.42, -.29): c.part("b"); c.loft(V(0, y, 0), V(0, y + .020, 0), [(0, .112 + (y + .46) * .11, .112 + (y + .46) * .11), (1, .114 + (y + .46) * .11, .114 + (y + .46) * .11)], V(0, 0, 1), "wire")
        c.part("l"); c.cord([V(0, -.24, -.128), V(0, -.08, -.10), V(0, -.010, -.03), V(0, -.010, .03), V(0, -.08, .10), V(0, -.24, .128)], [.006] * 6, "wire")
    def ladle(c): c.part("h"); c.cord([V(0, -.02, -.10), V(0, .0, .12), V(0, .015, .36)], [.009] * 3, "trim"); c.part("b"); c.loft(V(0, -.045, .41), V(0, .045, .41), [(0, .050, .050), (1, .054, .054)], V(0, 0, 1), "trim", thick=.006)
    # 몸에 멘 것: 원점은 가슴(chest)
    def pack(c, big=1.): z = -.105; c.part("sack"); c.loft(V(0, -.36 * big, z - .085), V(0, .035, z - .055), [(0, .125, .070), (.12, .145, .085), (.7, .140, .080), (.95, .10, .055), (1, .05, .03)], V(0, 0, 1), "bag", up=V(0, 1, 0), amp=.004, freq=7); c.part("sack"); c.loft(V(0, -.33 * big, z - .155), V(0, -.15, z - .15), [(0, .095, .030), (.9, .098, .034), (1, .08, .02)], V(0, 0, 1), "bag2", up=V(0, 1, 0)); [(c.part("strap"), c.cord([V(s * .085, .02, -.13), V(s * .105, .048, -.02), V(s * .098, -.02, .105), V(s * .105, -.16, .125), V(s * .135, -.26, .02), V(s * .12, -.29, -.12)], [.013, .016, .016, .013, .010, .009], "bag2", flat=(V(0, .3, 1), .55))) for s in (-1, 1)]
    def cross(c):      # 어깨에서 비스듬히 멘 가방
        z = .128; c.part("strap"); c.cord([V(-.085, .045, .0), V(-.055, -.03, z - .02), V(.05, -.22, z + .01), V(.155, -.40, .06)], [.010] * 4, "bag2"); c.cord([V(-.085, .045, .0), V(-.05, -.05, -z), V(.06, -.24, -z - .01), V(.155, -.40, -.03)], [.010] * 4, "bag2"); c.part("sack"); c.loft(V(.205, -.62, .01), V(.195, -.39, .015), [(0, .040, .125), (.1, .048, .135), (.9, .045, .135), (1, .035, .12)], V(0, 0, 1), "bag"); c.part("sack"); c.loft(V(.210, -.52, .01), V(.202, -.385, .015), [(0, .048, .138), (1, .046, .137)], V(0, 0, 1), "bag2")
    def tote(c): c.part("lace"); [c.cord([V(.150, .035, s * .025), V(.185, -.18, s * .07)], [.008] * 2, "bag2") for s in (-1, 1)]; c.part("sack"); c.loft(V(.205, -.52, 0), V(.195, -.18, 0), [(0, .045, .15), (.1, .055, .16), (.9, .045, .165), (1, .035, .165)], V(0, 0, 1), "bag", amp=.006, freq=6)
    return {"paper": paper, "leek": leek, "plastic": plastic, "brief": brief, "furled": furled, "purse": purse, "phone": phone, "fan": fan, "cart": cart, "box": boxc, "flowers": flowers, "pack": pack, "cross": cross, "tote": tote, "pail": pail, "ladle": ladle}


PROPS = props(); WORN = ("pack", "cross", "tote")


# ---- 찍기
def coded(f):
    """재료와 밝기의 번호. people.Figure.finish 의 셈에서 테두리만 뺐다(겹친 뒤에 셰이더가 두른다)"""
    on = f.m >= 0; lum = np.clip((f.n * SUN).sum(-1), -1, 1) * .5 + .5
    for dx, dy, k in ((1, 2, .16), (2, 4, .12), (0, 1, .08), (-1, 3, .06)): dx, dy = dx * 2, dy * 2; s = np.full_like(f.z, -9.); s[dy:, max(dx, 0):W + min(dx, 0)] = f.z[:H - dy, max(-dx, 0):W - max(dx, 0)]; lum -= k * ((s > f.z + .022) & on)
    lum += f.f - .12 * (f.n[..., 2] < .34)
    if getattr(f, "soft", None) is not None: q, k = f.soft; lum[q] = np.where(lum[q] < .66, .66 - (.66 - lum[q]) * k, lum[q])
    else: q = np.zeros_like(on)
    lum -= .10 * np.clip((np.arange(H)[:, None] - H * .62) / (H * .4), 0, 1); g = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 15. - .5; g = np.tile(g, (H // 4 + 1, W // 4 + 1))[:H, :W]; lum += np.where(q, g * .35, g) * .45 / 6.6
    step = np.clip(np.round(lum * 6.6 - .5), 0, 6).astype(int); table = np.array([MATS.index(n) for n in f.mats] + [0]); out = np.zeros((H, W, 4), np.uint8)
    out[on, 0] = (1 + table[f.m] * 7 + step)[on]; out[on, 1:3] = np.clip(f.n[on][:, :2] * 127 + 128, 0, 255); out[on, 3] = np.clip((f.z[on] / DEEP + .5) * 254 + 1, 1, 255); return out


SUN = V(-.30, .76, .58); SUN /= np.linalg.norm(SUN)
for _b in (*BODIES.values(), *WINTER.values()): _b[1].tall = _b[0].get("tall", 1.)
def ready(): people.W, people.H, people.FOOT, people.PPM, people.SUN = W, H, FOOT, PPM, SUN; people.body = figure.body
def bare(who_, layer, **k): return {**who_, "layer": layer, **k}


STOOP = 5
def stoop(p, i):
    """0~2 꾸벅 숙이기, 3·4 한쪽 무릎을 세우고 쪼그려 앉기"""
    if i < 3: a = (.28, .56, .84)[i]; h = p["hip"]; return {**p, "hip": (h[0], h[1] - .012 * i, -.05 * (i + 1)), "lean": max(p["lean"] + .12, a)}
    low = (.60, .41)[i - 3]; return {**p, "hip": (0, low, -.10), "lean": .50 + .12 * (i - 3), "feet": ((-.10, .075, .17), (.11, .150, -.25)), "toe": (0, -.05)}


SITS = ("elder", "granny", "office", "belly")
def settle(p, i):
    """0 벤치에 앉기, 1·2 앉은 채 꾸벅 졸기. 엉덩이 높이는 벤치(.42)에 맞춘다"""
    return {**p, "hip": (0, .505, -.10), "lean": (.10, .27, .42)[i], "feet": ((-.105, .075, .30), (.110, .075, .24)), "toe": (0, 0)}


def piece(job):
    """그림 하나의 한 칸: (이름, 줄, 칸)"""
    ready(); name, d, i, n = job; kind, key = name.split("_", 1); yaw = math.tau * d / DIRS
    if kind in "bs": who_, go, _ = BODIES[key]; pose = go if kind == "b" else go.stand; f, a = figure.body(yaw, i / n, bare(who_, "body", tall=who_["tall"]), pose); return coded(f), a
    if kind == "x": who_, go, _ = BODIES[key]; f, a = figure.body(yaw, 0., bare(who_, "body", tall=who_["tall"]), lambda t: stoop(go.stand(0.), i)); return coded(f), a
    if kind == "c": who_, go, _ = BODIES[key]; f, a = figure.body(yaw, 0., bare(who_, "body", tall=1.), lambda t: settle(go.stand(0.), i)); return coded(f), a
    if kind == "h":
        h = HEADS[key]; base = who(top="tee", tall=.94 if h["fem"] else 1.); base["colors"] = {**C0}; f, a = figure.body(yaw, 0., {**bare(base, "head"), **{k: v for k, v in h.items() if k != "glasses"}, **({"glasses": "30303c"} if h.get("glasses") else {})}, lambda t: HEAD_POSE(i)); return coded(f), a
    if kind == "u": arm, layer, pose, mark = folding(key, i); f, a = figure.body(yaw, 0., bare(ARMS[arm], layer), lambda t: pose); return coded(f), mark(a)
    if kind in "awk": arm = STILL[i] if kind == "a" else MORE[i] if kind == "k" else swing(i / n); f, a = figure.body(yaw, 0., bare(ARMS[key], "arm"), lambda t: dict(hip=(0, .90, 0), lean=.05, arms={0: (.05, .2, .3), 1: arm}, grip=(1,) if kind == "a" and i != 9 or kind == "k" and i else ())); return coded(f), a
    c = figure.Clay(); PROPS[key](c); o = V(0, 1.0, 0); P = np.array(c.p, float); P[:, [9, 12, 36]] += 1.0; import ctypes      # 든 것은 1 m 높이에 원점을 두고 찍는다
    z = np.zeros((H, W)); nn = np.zeros((H, W, 3)); m = np.zeros((H, W), np.int32); sh = np.zeros((H, W)); dp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_double)); Q = np.array(c.prof or [(0,) * 4], float)
    figure.lib().shoot(dp(P), len(P), dp(Q), ctypes.c_double(yaw), W, H, FOOT, ctypes.c_double(PPM), dp(SUN.copy()), dp(z), dp(nn), m.ctypes.data_as(ctypes.POINTER(ctypes.c_int32)), dp(sh)); f = people.Figure(yaw); f.z, f.n, f.f = z, nn, sh + .04; f.m = np.full((H, W), -1)
    for q, r in enumerate(c.mats): f.m[(m >= 0) & (np.array([int(p[3]) for p in c.p])[np.maximum(m, 0)] == q)] = f.mat(r)
    x_, y_ = np.meshgrid(np.arange(W) / PPM, np.arange(H) / PPM); f.f += .12 * (noise(x_ * 40, y_ * 40) - .5) + .08 * (noise(x_ * 170, y_ * 170) - .5); return coded(f), dict(at=o)


def shape(name):
    """한 그림의 (장수, 방향 줄 수)"""
    k = name[0]; return {"b": (12, 9), "s": (4, 9), "h": (4, 16), "w": (12, 16), "a": (len(STILL), 16), "p": (1, 16), "u": (FOLDING, 16), "x": (STOOP, 9), "k": (len(MORE), 16), "c": (3, 9)}[k]


def names(): return [f"{k}_{n}" for k, t in (("b", BODIES), ("s", BODIES), ("x", BODIES), ("c", SITS), ("k", ARMS), ("h", HEADS), ("w", ARMS), ("a", ARMS), ("p", PROPS)) for n in t] + [f"u_{n}_{s}" for n in ARMS for s in "lr"]


def main(want):
    if "--winter" in want: BODIES.update(WINTER); HEADS.update(WINTER_HEADS); CLOSET.update(WINTER_CLOSET); want = [n for n in want if n != "--winter"]
    ready(); figure.lib(); path = ART / "passers.json"; note = json.loads(path.read_text()) if path.exists() else {"sheets": {}}; todo = want or names()
    with Pool() as pool:
        for name in todo:
            n, rows = shape(name); got = pool.map(piece, [(name, d, i, n) for d in range(rows) for i in range(n)], max(1, n * rows // 32)); on = np.any([g[0][..., 0] > 0 for g in got], 0); ys, xs = np.where(on.any(1))[0], np.where(on.any(0))[0]
            x0, y0 = max(0, xs[0] - 1), max(0, ys[0] - 1); w = min(-(-(xs[-1] + 2 - x0) // 8) * 8, W); h = -(-(ys[-1] + 2 - y0) // 8) * 8; x0 = min(x0, W - w); y0 = min(y0, H - h) if h <= H else 0; h = min(h, H); A = np.zeros((rows * h, n * w, 4), np.uint8)
            for q, (im, _) in enumerate(got): d, i = divmod(q, n); A[d * h:d * h + h, i * w:i * w + w] = im[y0:y0 + h, x0:x0 + w]
            Image.fromarray(A).save(ART / f"w_{name}.png"); Image.fromarray(A[1::2, 1::2]).save(ART / f"w_{name}.half.png")      # 멀리 있는 사람은 절반 그림만 읽는다
            spots = [{k: [round(float(e), 4) for e in v] for k, v in got[i][1].items()} for i in range(n)]
            note["sheets"][name] = dict(n=n, rows=rows, cell=[int(x0), int(y0), int(w), int(h)], at=spots); print(name, A.shape, flush=True)
    note.update(canvas=[W, H], foot=FOOT, ppm=PPM, deep=DEEP, mats=MATS, bodies={k: dict(arm=b[2], step=round(b[1].step, 3), fem=bool(b[0].get("fem"))) for k, b in BODIES.items()}, heads=list(HEADS), props=list(PROPS), worn=WORN, closet=CLOSET, hair=HAIR, skin=SKIN, gear=GEAR); path.write_text(json.dumps(note))


if __name__ == "__main__": main(sys.argv[1:])
