"""X 에 올릴 영상(Reel.gd)에만 나오는 사람: 우산을 손에 쥐고 걷는 동작. 우산은 Reel.gd 가 손 자리(HAND)에 세운다."""
from people import walk, S_

HAND = (.13, 1.20, .20)


def under(t):
    p = walk(t, (), .75); p["hands"] = (p["hands"][0], (HAND[0], HAND[1] + .010 * S_(t, 2), HAND[2])); p["nod"] = .10; p["lean"] = .04
    return p


CLIPS = {f"{who}_under": (who, under, 14, 13, 16) for who in ("coat", "girl", "suit", "aunt")}


def draw(): pass
