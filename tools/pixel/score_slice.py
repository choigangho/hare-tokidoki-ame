"""단면으로 시작하고 끝나는 영상(Reel.gd 의 stack, land, d02, d03, d06, d10, 78초)의 소리. 악기와 도구는 score.py 의 것을 쓴다.
python3 tools/pixel/score_slice.py 나올.wav
층이 솟을 때마다 나무를 쌓는 소리가 음악의 박에 맞고, 땅으로 내려오면 거리 소리가 열린다."""
import sys
import numpy as np
import score as s
from score_town import OTHER

s.LONG = 78.; s.N = int(s.LONG * s.SR); A, B, SR = s.A, s.B, s.SR; load, add, band, level, bed = s.load, s.add, s.band, s.level, s.bed; R = s.ramp
# 0 라멘집이 쌓임(솟음 .15~1.7, 3.3~4.8, 6.9~8.3) / 9 거리가 솟음(9.3~12.2), 단면 / 19.6 지붕이 닫히며 내려옴 / 23 걷는 거리 / 30 골목 비 / 36 우산 / 41.25 라멘집 1층 / 49.5 2층 / 56.5 창밖 / 64 거리가 잘림(64.1~68.1) / 78
RISES = ((.15, 1.7), (3.3, 4.8), (6.9, 8.3), (9.3, 12.2), (19.6, 24.), (64.1, 68.1))


def music():
    m = np.zeros((s.N + SR * 9, 2))
    for at, q in ((0, s.tune_(False, False)), (12, s.tune_(False, False, OTHER)), (24, s.tune_(False, False)), (36, s.tune_(False, False, ())), (48, s.tune_(False, False, OTHER)), (60, s.tune_(False, False)), (72, s.tune_(False, True))): add(m, q, at)
    m = m[:s.N]; m *= 10 ** (-20 / 20) / np.sqrt((m ** 2).mean()); radio = np.repeat(band(m, 380, 2900).mean(1, keepdims=True), 2, 1) * 2.4
    shop = R((0, 0), (41., 0), (41.8, 1), (54.6, 1), (57.4, 0), (78, 0))
    return m * (1 - shop) * R((0, 1.05), (29.6, .98), (30.6, .72), (41, .72), (42, .9), (78, 1.08)) + radio * shop


def rise(m, a, b, rnd):
    """점들이 차곡차곡 쌓이는 소리: 짧은 나무 소리가 잦아지다가 층이 다 서면 묵직하게 한 번."""
    t = a; k = 0; n = int(.05 * SR); x = np.arange(n) / SR
    while t < b - .05:
        u = (t - a) / (b - a); f = 420 + 700 * u + rnd.uniform(-60, 60)
        add(m, np.repeat((np.sin(2 * np.pi * f * x) * np.exp(-x * 120) + .3 * rnd.normal(size=n) * np.exp(-x * 320))[:, None], 2, 1), t, .085 * np.sin(np.pi * min(1, .15 + u)) + .02, rnd.uniform(-.6, .6)); t += .075 if b - a < 2 else .11; k += 1
    n = int(.5 * SR); x = np.arange(n) / SR; add(m, np.repeat((np.sin(2 * np.pi * (62 * x + 9 * (1 - np.exp(-x * 30)) / 30 * 6)) * np.exp(-x * 11))[:, None], 2, 1), b - .12, .42, 0)


def noises():
    m = np.zeros((s.N, 2)); out = level(bed(A / "weather/rain_heavy.ogg", 3), -23); um = level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 300), -25); roof = level(band(bed(A / "weather/roof.ogg", 2), 60, 2600), -28)
    m += out * R((0, .05), (19, .05), (23, .12), (29.8, .12), (30.2, .75), (34, .95), (35.9, 1), (36.1, .8), (41.1, .8), (41.4, .03), (54.6, .03), (57, .3), (60, .14), (66, .06), (78, 0))
    m += um * R((0, 0), (35.9, 0), (36.1, 1.1), (41.1, 1.1), (41.3, 0), (78, 0)) + roof * R((0, 0), (20, 0), (24, .8), (29.9, .8), (30.2, .3), (41.1, .1), (41.4, .15), (49.5, .3), (56, .4), (58, .8), (64, .7), (67, 0), (78, 0))
    diners, wok, boil = level(bed(B / "bed_diners.ogg", 4), -29), level(bed(B / "bed_wok.ogg", 1), -31), level(bed(B / "bed_boil.ogg", 5), -34)
    m += band(diners, 120, 1500) * R((0, 0), (9, .2), (12, .55), (19, .55), (23, .45), (29.8, .4), (30.2, .1), (41, .1), (41.4, 0), (56.5, 0), (59, .4), (68, .6), (78, .3))
    m += diners * R((0, .1), (1.7, .8), (6.9, .9), (8.5, .1), (9.2, 0), (41.1, 0), (41.3, 1), (49.4, 1), (49.7, 1), (55, .9), (57, 0), (78, 0)) + (wok + boil) * R((0, 0), (1.7, .8), (3.3, .8), (5, .2), (8.5, 0), (41.1, 0), (41.3, .9), (49.4, 1), (49.7, .1), (56, 0), (78, 0))
    dry = [load(A / f"town10/steps/concrete_{i}.ogg") for i in range(8)]; wet = [load(A / f"town10/steps/wet_{i}.ogg") for i in range(8)]; rnd = np.random.default_rng(5)
    for a, b in ((22.5, 29.8), (59, 66)):
        for who in range(2):
            t = a + rnd.uniform(0, .5); pan = rnd.uniform(-.5, .5); i = 0; pace = rnd.uniform(.52, .58)
            while t < b: add(m, dry[(i * 3 + who) % 8], t, .13 + .03 * np.sin(t * .6 + who * 2), pan); t += pace; i += 1
    for i, t in enumerate(np.arange(36.3, 41., .555)): add(m, wet[(i * 3) % 8], t, .42, .05 * (-1) ** i)
    for f, t, g, p in (("clank_1", 2.2, .16, -.3), ("bowl_1", 2.9, .2, .2), ("bowl_1", 5.6, .16, .2), ("clank_1", 42.3, .16, -.3), ("bowl_1", 43.9, .22, -.3), ("bowl_1", 46.6, .2, .2), ("sizzle_1", 48., .2, -.2), ("bowl_1", 51.1, .16, -.3), ("bowl_1", 53.4, .15, .3)): add(m, load(B / f"{f}.ogg"), t, g, p)
    for a, b in RISES: rise(m, a, b, rnd)
    return m


if __name__ == "__main__":
    a, b = music(), noises(); s.save(s.master(a + b, .75), sys.argv[1])
    for i in range(0, 78, 6): q = slice(i * SR, i * SR + 6 * SR); print(i, "음악 %.0f dB 소리 %.0f dB" % tuple(20 * np.log10(np.sqrt((x[q] ** 2).mean()) + 1e-9) for x in (a, b)))
