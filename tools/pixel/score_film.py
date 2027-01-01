"""가게별 영상의 소리. 음악 없이: 거리의 웅성거림에서 문을 지나 가게 안 소리로.   python3 tools/pixel/score_film.py 컷이름 나올.wav
DOOR 는 문을 지나는 때(초). 가게 안 소리는 INSIDE 에 가게마다 적는다"""
import sys
from score_shops import *
DOOR = dict(f_ram=5.6); LONG = dict(f_ram=12.)
def f_ram(M, d):
    grow = [(0, .12), (d - 1.6, .25), (d + .5, 1), (M.long, 1)]
    M.bed(B / "bed_boil.ogg", -23, grow); M.bed(B / "bed_wok.ogg", -25, grow, 300); M.bed(B / "bed_diners.ogg", -24, grow, 120, 6000, 9)
    for t, g in ((d + .7, .25), (d + 2.1, .3), (d + 3.9, .25), (d + 5.2, .3)): M.hit(BOWL[int(t * 7) % len(BOWL)], t, g, .2)
    for t in (d + 1.5, d + 4.6): M.hit(COOK[int(t * 3) % len(COOK)], t, .35, -.4, long=1.3)
    M.hit(CLOTH[0], d - .05, .4); M.hit(CLANK[1], d + 3.1, .2, -.35)
if __name__ == "__main__":
    n, out = sys.argv[1:]; d = DOOR[n]; M = Mix(LONG[n]); M.crowd(-23, [(0, 1), (d - .5, .9), (d + .6, .22), (M.long, .16)], 4200); M.bed(T / "beds/air.ogg", -40, [(0, 1), (M.long, 1)])
    t, i = 1.9, 0
    while t < M.long - 1.6: M.hit(STEP[i % len(STEP)], t, .16 if t < d else .12, .08 * (-1) ** i); t += rnd.uniform(.56, .64) * (1 if t < d + .4 else 1.35); i += 1      # 걷는 발소리
    globals()[n](M, d); k = np.clip(np.minimum(M.x / .25, (M.long - M.x) / .5), 0, 1)[:, None]; M.m *= k; M.out(out, .08, .1)
