"""X 에 올릴 영상(Reel.gd)에만 나오는 사람: 우산을 손에 쥐고 걷기, 접은 우산을 들고 걷기, 서서 올려다보기. 펴진 우산은 Reel.gd 가 손 자리(HAND)에 세운다."""
import people
from people import walk, S_, V

HAND = (.265, 1.24, .19)
WINDY = (.09, 1.24, .25)      # 나기는 바람이 우산 든 쪽에서 불어와 우산을 그리로 16도 기울인다. 머리가 가려지게 손을 가슴 앞에 둔다(Reel.gd 와 같은 값)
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
CAST = {"nagi": dict(colors=people.C("e9ac8c", "38292a", "2b6468", "45454d", "cfc8bc", trim="d9d2c0"), top="camp", low="pants", hair="curly", sleeve="short", glare=1, nagi=1, tall=1.03, head=1.12, lip="c98570", seed=21)}
CLIPS = {**{f"{who}_under": (who, under, 32, 30, 16) for who in ("girl",)}, "nagi_under": ("nagi", windy, 32, 30, 24), "nagi_folded": ("nagi", folded, 32, 30, 24), "nagi_stop": ("nagi", stop, 17, 30, 24), "nagi_gaze": ("nagi", gaze, 32, 12, 24), "girl_folded": ("girl", folded, 32, 30, 16)}


def draw():
    """어디에나 있는 천우산의 겉과 속. 잿빛으로 그려 두고 Reel.gd 가 빛깔을 입힌다. 가로가 한 바퀴, 세로가 꼭지에서 끝까지"""
    import numpy as np
    from PIL import Image
    from brush import ART
    rnd = np.random.default_rng(5); W, H = 384, 60; x, y = np.meshgrid(np.arange(W), np.arange(H)); u = (x % 48) / 48; weave = rnd.normal(size=(H, W)) * 3 + ((x + y) % 2) * 3
    for inner in (0, 1):
        g = 122 + 14 * np.sin(np.pi * u) - 10 * (y / H) + weave - (26 if inner else 0); g = np.round(g / 9) * 9
        if inner: g[np.minimum(u, 1 - u) < .03] = 188      # 우산살
        else: g[np.minimum(u, 1 - u) < .025] -= 26          # 박음질한 이음매
        g[-2:] -= 24; g[-4, ::3] += 14
        Image.fromarray(np.dstack([np.clip(g, 0, 255)] * 3 + [np.full((H, W), 255)]).astype(np.uint8)).save(ART / ("re_umi.png" if inner else "re_um.png"))
