"""X 에 올릴 영상(Reel.gd)에만 나오는 사람: 우산을 손에 쥐고 걷기, 접은 빨간 우산을 들고 걷기, 서서 올려다보기. 펴진 우산은 Reel.gd 가 손 자리(HAND)에 세운다."""
import people
from people import walk, S_, V

HAND = (.25, 1.19, .17)
people.THINGS["umr"] = "a8322a"


def red(f, ends, face):
    """접어 든 빨간 종이우산"""
    h = ends[1][0]; f.limb(h + V(0, .13, 0), h + V(0, .02, 0), .012, .012, "stick"); m = h + V(0, -.12, .02)
    f.limb(h, m, .013, .038, "umr", .7, 4); f.limb(m, h + V(0, -.50, .07), .038, .026, "umr", .7, 5); f.limb(h + V(0, -.50, .07), h + V(0, -.62, .09), .012, .010, "stick")


def under(t):
    p = walk(t, (), .75); p["hands"] = (p["hands"][0], (HAND[0], HAND[1] + .010 * S_(t, 2), HAND[2])); p["nod"] = .02; p["lean"] = .04
    return p


def folded(t): p = walk(t, (red,)); h = p["hands"]; p["hands"] = (h[0], (.25, .86, .05 + .08 * S_(t, 1, .25))); return p


def gaze(t):
    """가게 앞에 멈춰 간판을 올려다본다. 숨과 무게만 천천히 옮긴다"""
    b = S_(t) * .005; return dict(hip=(.016 + .006 * S_(t), .938 + b, 0), side=.02, lean=-.01, nod=-.16, look=.10 * S_(t), feet=((-.09, .075, .0), (.12, .075, -.03)), hands=((-.23, .80 + b, .04), (.25, .85 + b, .05)), hold=[red], blink=.62 < t < .66)


# 일상복 입은 나기: 둥근 뽀글머리, 하얗게 비치는 무테 안경, 청록 반소매 셔츠
CAST = {"nagi": dict(colors=people.C("cd9470", "4c382e", "2b6468", "45454d", "cfc8bc", trim="d9d2c0"), top="camp", low="pants", hair="curly", sleeve="short", glare=1, tall=1.03, head=1.07, lip="cd9470", seed=21)}
CLIPS = {**{f"{who}_under": (who, under, 14, 13, 16) for who in ("nagi", "girl")}, "nagi_folded": ("nagi", folded, 14, 13, 16), "nagi_gaze": ("nagi", gaze, 16, 6, 16), "girl_folded": ("girl", folded, 14, 13, 16)}


def draw(): pass
