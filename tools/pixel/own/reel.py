"""X 에 올릴 영상(Reel.gd)에만 나오는 사람: 우산을 손에 쥐고 걷기, 접은 우산을 들고 걷기, 서서 올려다보기. 펴진 우산은 Reel.gd 가 손 자리(HAND)에 세운다."""
import people
from people import walk, S_, V

HAND = (.265, 1.24, .19)
WINDY = (.0, 1.24, .25)      # 나기는 바람이 우산 든 쪽에서 불어와 우산을 그리로 기울인다. 머리가 가려지게 손을 가슴 앞에 둔다(Reel.gd 와 같은 값)
people.THINGS["umr"] = "39435a"; people.THINGS["grip"] = "4a3022"


def tidy(f, ends, face):
    """접어 든 짙은 남색 천우산. 손잡이는 구부러진 나무"""
    h = ends[1][0]; f.limb(h + V(0, .07, 0), h + V(0, .0, 0), .011, .011, "grip"); f.limb(h + V(0, .07, 0), h + V(0, .095, -.03), .011, .011, "grip"); f.limb(h + V(0, .095, -.03), h + V(0, .065, -.055), .011, .010, "grip"); m = h + V(0, -.12, .02)
    f.limb(h, m, .013, .038, "umr", .7, 4); f.limb(m, h + V(0, -.50, .07), .038, .026, "umr", .7, 5); f.limb(h + V(0, -.50, .07), h + V(0, -.62, .09), .007, .005, "steel")


def sway(t, side, big=1.):
    """걷는 팔 하나: 어깨에서 흔들리고 아래팔은 조금 늦게 따라온다. 앞으로 올 때 더 굽고 뒤로 갈 때 거의 펴진다"""
    s = side * S_(t, 1, .25); late = side * S_(t, 1, .20); return (.05 + .33 * big * s, .20 + .15 * big * late, .085)


def under(t):
    p = walk(t, (), .75); p["hands"] = (p["hands"][0], (HAND[0], HAND[1] + .010 * S_(t, 2), HAND[2])); p["nod"] = .02; p["lean"] = .04; p["bends"] = (None, (.10, -1., -.35)); p["grip"] = (1,); p["arms"] = {0: sway(t, -1, .8)}
    return p


def windy(t):
    p = under(t); p["hands"] = (p["hands"][0], (WINDY[0] + .040, WINDY[1] - .035 + .010 * S_(t, 2), WINDY[2] - .035)); p["bends"] = (None, (.12, -1., -.25))      # 손목은 쥔 자리보다 조금 아래 뒤
    p["shaft"] = (.275, .96, -.05)
    return p


def mix(a, b, w): return tuple(i + (j - i) * w for i, j in zip(a, b))
def track(u, *ks):
    """때마다 적은 자리(튜플)를 부드럽게 잇는다"""
    for (t0, a), (t1, b) in zip(ks, ks[1:]):
        if u <= t1: return mix(a, b, people.ease(max(0, min(1, (u - t0) / (t1 - t0)))))
    return ks[-1][1]


def brolly(u):
    """접기의 한 순간. 우산대가 보는 쪽, 접힌 정도, 길이와 굵기의 배(접어 든 우산 tidy 의 크기로), 쥔 자리. Reel.gd 도 이 값(brolly.json)을 쓴다"""
    up = track(u, (0, (0, 1, 0)), (.24, (-.06, .84, .54)), (.56, (-.05, .74, .67)), (.65, (.02, .15, .99)), (.74, (.07, -.95, .30)), (.80, (.03, -.80, .60)), (.86, (.05, -.99, -.06)), (.93, (.02, -.96, .28)), (1, (0, -.99, .144)))
    n = sum(i * i for i in up) ** .5; one = lambda *k: track(u, *[(a, (b,)) for a, b in k])[0]
    return tuple(i / n for i in up), one((0, 0), (.25, 0), (.36, .45), (.54, 1)), one((0, 1), (.30, 1), (.78, .66)), one((0, 1), (.30, 1), (.78, .95)), one((0, 0), (.56, 0), (.76, -.020))


def turned(start, pole, tall=1.):
    """걸으며 우산 접기: 앞으로 내리고, 오른손으로 대를 훑어 오므리고, 아래로 돌려 한 번 턴 뒤 옆에 든다. u 0 이 편 우산, 1 이 접어 든 우산. phase 는 걸음의 때"""
    def f(u, phase):
        p = walk(phase, (), .75 + .25 * u); up, shut, long_, thin, s0 = brolly(u); one = lambda *k: track(u, *[(a, (b,)) for a, b in k])[0]
        h = track(u, (0, (start[0], start[1] + .010 * S_(phase, 2), start[2])), (.24, (.17, 1.05 * tall, .15)), (.56, (.18, 1.02 * tall, .17)), (.66, (.21, 1.02 * tall, .24)), (.76, (.25, .93 * tall, .20)), (.82, (.25, .87 * tall, .26)), (.88, (.25, .90 * tall, .16)), (1, (.25, .88 * tall, .10)))
        grip = tuple(i + j for i, j in zip(h, (-.035, .035, .035))); run = .56 - .40 * shut; r = tuple(g + d * run * (1 if long_ == 1 else long_) + o for g, d, o in zip(grip, up, (-.035, -.045, -.050)))
        left, right = one((0, 1), (.74, 1), (1, 0)), one((0, 0), (.22, 1), (.57, 1), (.80, 0))
        p["arms"] = {0: sway(phase, -1, .8), 1: sway(phase, 1, .32)}; p["reach"] = {1: (left, h, mix(pole, (.5, -.7, -.5), min(1, u * 3)), (-1, .1, .25), up if u < .62 else (0, .3, 1)), 0: (right, r, (-.55, -.8, -.1), (1, .1, .2), up)}
        look = one((0, 0), (.22, 1), (.55, 1), (.80, .6), (1, 0)); p["nod"] = .02 + .20 * look; p["look"] = .10 * look; p["lean"] = .04 + .03 * look; return p
    return f


def shut_(f, t):      # 1.6초 = 한 걸음 반. 앞뒤 동작과 발이 이어지게 걸음의 절반에서 시작해 처음에서 끝난다
    return f(t, (.5 + 1.5 * t) % 1)
def open_(f, t):
    """펴기: 접기를 거꾸로, 털지 않고, 우산은 밀어 올리다 끝에서 탁 펴진다"""
    return f(unfurl(t), (.5 + 1.5 * t) % 1)
def unfurl(t): return track(t, (0, (1,)), (.10, (.93,)), (.34, (.64,)), (.46, (.545,)), (.62, (.30,)), (.68, (.24,)), (1, (0,)))[0]


def folded(t): p = walk(t, (tidy,)); p["arms"] = {0: sway(t, -1), 1: sway(t, 1, .32)}; return p


def gaze(t):
    """가게 앞에 멈춰 간판을 올려다본다. 숨과 무게만 천천히 옮긴다"""
    b = S_(t) * .005; return dict(hip=(.016 + .006 * S_(t), .938 + b, 0), side=.02, lean=-.01, nod=-.16, look=.10 * S_(t), feet=((-.09, .075, .0), (.12, .075, -.03)), arms={0: (.03 + .012 * S_(t), .17, .10), 1: (.03 + .010 * S_(t), .19, .10)}, hold=[tidy], blink=.62 < t < .66)


def stop(t):
    """마지막 한 걸음. 앞발은 땅에 두고 몸이 그 위로 와서 서고, 뒷발을 끌어다 나란히 놓는다. 몸이 가는 거리 .30(1-(1-t)^2) 은 Reel.gd 의 길과 같다"""
    a, b = folded(0.), gaze(0.); e = people.ease(t); mix = lambda x, y: x + (y - x) * e; many = lambda x, y: tuple(mix(i, j) for i, j in zip(x, y))
    p = {k: mix(a.get(k, 0.), b.get(k, 0.)) for k in ("lean", "nod", "twist", "side", "look", "splay")}; back = a["feet"][1]
    p.update(hip=many(a["hip"], b["hip"]), feet=((mix(a["feet"][0][0], -.09), .075, .30 * (1 - t) ** 2), (mix(back[0], .12), mix(back[1], .075) + .035 * people.math.sin(people.math.pi * t), mix(back[2], -.03))), toe=many(a.get("toe", (0, 0)), (0, 0)),
             arms={i: many(a["arms"][i], b["arms"][i]) for i in (0, 1)}, hold=[tidy])
    return p


# 일상복 입은 나기: 둥근 뽀글머리, 하얗게 비치는 무테 안경, 청록 반소매 셔츠
CAST = {"nagi": dict(colors=people.C("e9ac8c", "38292a", "2b6468", "45454d", "cfc8bc", trim="d9d2c0"), top="camp", inner="1e1f27", low="pants", hair="curly", sleeve="short", glare=1, nagi=1, tall=1.03, head=1.12, lip="c98570", seed=21),
    # 장마철의 여자: 소매 긴 얇은 셔츠, 무릎 치마, 장화. 우산은 바랜 갈색
    "miss": dict(colors=people.C("eab896", "5a3428", "c3ccd6", "3d4a63", "56664f", sock="e0ac8c", umr="7a6a52", sole2="6f8066"), top="shirt", low="skirt", hair="bob", fem=True, boots=1, tall=.92, seed=5)}
NAGI, GIRL = turned((WINDY[0] + .040, WINDY[1] - .035, WINDY[2] - .035), (.12, -1., -.25), 1.03), turned(HAND, (.10, -1., -.35), .95)
def nagi_shut(t): return shut_(NAGI, t)
def nagi_open(t): return open_(NAGI, t)
def girl_shut(t): return shut_(GIRL, t)
def girl_open(t): return open_(GIRL, t)


CLIPS = {"nagi_shut": ("nagi", nagi_shut, 48, 30, 24), "nagi_open": ("nagi", nagi_open, 48, 30, 24), "girl_open": ("miss", girl_open, 48, 30, 16), "girl_shut": ("miss", girl_shut, 48, 30, 16), **{f"{who}_under": ("miss", under, 32, 30, 16) for who in ("girl",)}, "nagi_under": ("nagi", windy, 32, 30, 24), "nagi_folded": ("nagi", folded, 32, 30, 24), "nagi_stop": ("nagi", stop, 17, 30, 24), "nagi_gaze": ("nagi", gaze, 32, 12, 24), "girl_folded": ("miss", folded, 32, 30, 16)}


def table():
    """장마다 우산이 설 자리: 쥔 손(그림에서 잰 값), 우산대가 보는 쪽, 접힌 정도, 길이와 굵기의 배, 쥔 자리. Reel.gd 가 읽는다. 동작을 고치면 draw.py reel 로 다시 쓴다"""
    import json, figure, numpy as np
    from pathlib import Path
    cast = {**people.CAST, **CAST}; kept = people.W, people.H, people.FOOT, people.PPM; people.W, people.H, people.FOOT, people.PPM = 24, 24, 1, 10; out = {}
    try:
        for name in ("nagi_shut", "nagi_open", "girl_shut", "girl_open", "nagi_under", "girl_under"):
            who, pose, n, *_ = CLIPS[name]; rows = []
            for i in range(n):
                t = i / n; got = []; figure.body(0., t, cast[who], lambda q: {**pose(q), "brolly": lambda at: got.append(at) or (at, V(0, 1, 0), 0, 1, 1, 0)}); u = 0. if name.endswith("under") else unfurl(t) if name.endswith("open") else t
                up, shut, long_, thin, s0 = brolly(u); rows.append([round(float(v), 4) for v in (got[0][0] + .022 * shut, *got[0][1:], *up, shut, long_, thin, s0)])
            out[name] = rows
    finally: people.W, people.H, people.FOOT, people.PPM = kept
    (Path(__file__).parents[3] / "game/pixel/brolly.json").write_text(json.dumps(out, separators=(",", ":")))


def draw():
    """어디에나 있는 천우산의 겉과 속. 잿빛으로 그려 두고 Reel.gd 가 빛깔을 입힌다. 가로가 한 바퀴, 세로가 꼭지에서 끝까지"""
    import numpy as np
    from PIL import Image
    from brush import ART
    table()
    rnd = np.random.default_rng(5); W, H = 384, 60; x, y = np.meshgrid(np.arange(W), np.arange(H)); u = (x % 48) / 48; weave = rnd.normal(size=(H, W)) * 3 + ((x + y) % 2) * 3
    for inner in (0, 1):
        g = 122 + 14 * np.sin(np.pi * u) - 10 * (y / H) + weave - (26 if inner else 0); g = np.round(g / 9) * 9
        if inner: g[np.minimum(u, 1 - u) < .03] = 188      # 우산살
        else: g[np.minimum(u, 1 - u) < .025] -= 26          # 박음질한 이음매
        g[-2:] -= 24; g[-4, ::3] += 14
        Image.fromarray(np.dstack([np.clip(g, 0, 255)] * 3 + [np.full((H, W), 255)]).astype(np.uint8)).save(ART / ("re_umi.png" if inner else "re_um.png"))
