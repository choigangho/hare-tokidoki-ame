"""시장을 두루 보여 주는 영상(Reel.gd 의 d01~d09, 90초)의 소리. 악기와 도구는 score.py 의 것을 쓴다.
python3 tools/pixel/score_town.py 나올.wav
음악이 처음부터 이끌고, 골목과 우산에서는 비가, 라멘집에서는 가게 소리가 앞에 나온다. 드론이 날 때 다시 넓어지고 비가 그치며 맺는다."""
import sys
import numpy as np
import score as s

s.LONG = 90.; s.N = int(s.LONG * s.SR); A, B, SR = s.A, s.B, s.SR; load, add, band, level, bed = s.load, s.add, s.band, s.level, s.bed; R = s.ramp
# 0 시장 / 10.5 골목 / 18 우산 / 25.5 남쪽 가게 / 36 북쪽 가게 / 46.5 라멘집 / 57 주방 / 62.25 계단 / 66 2층 / 72.6 창밖 / 76 낮게 / 83.2 떠오름 / 90
CLIMB, TREAD = 62.25 + 1.3, .52      # Reel.gd 의 TURN_IN, TREAD
OTHER = ((0, 1.8, 81, .34), (2, .9, 79, .32), (3, .9, 76, .34), (4, 1.4, 74, .36), (5.5, .45, 76, .30), (6, 1.8, 73, .34), (8, 2.2, 72, .36), (10.5, .45, 74, .32), (11, .9, 77, .38), (12, 1.4, 76, .38), (13.5, .45, 74, .32), (14, 2., 72, .36))


def music():
    m = np.zeros((s.N + SR * 9, 2))
    for at, q in ((0, s.tune_(False, False)), (12, s.tune_(False, False, OTHER)), (24, s.tune_(False, False)), (36, s.tune_(False, False, OTHER)), (48, s.tune_(False, False, ())), (60, s.tune_(True, False)), (72, s.tune_(False, False, OTHER)), (84, s.tune_(False, True))): add(m, q, at)
    m = m[:s.N]; m *= 10 ** (-20 / 20) / np.sqrt((m ** 2).mean()); radio = np.repeat(band(m, 380, 2900).mean(1, keepdims=True), 2, 1) * 2.4
    shop = R((0, 0), (46.2, 0), (47, 1), (71.1, 1), (73.9, 0), (90, 0))      # 라멘집 안에서는 가게 라디오처럼 좁아진다
    return m * (1 - shop) * R((0, .95), (10, .95), (11, .72), (25, .72), (26, .9), (90, 1.05)) + radio * shop


def noises():
    m = np.zeros((s.N, 2)); out = level(bed(A / "weather/rain_heavy.ogg", 3), -23); um = level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 300), -25); roof = level(band(bed(A / "weather/roof.ogg", 2), 60, 2600), -28)
    m += out * R((0, .10), (10.3, .12), (10.7, .7), (14, .95), (17.9, 1), (18.1, .8), (25.4, .8), (25.7, .10), (46.4, .10), (46.6, .03), (70.5, .03), (72.6, .35), (76, .16), (79, .12), (85, 0), (90, 0))
    m += um * R((0, 0), (17.9, 0), (18.1, 1.1), (25.4, 1.1), (25.6, 0), (90, 0)) + roof * R((0, .7), (10.4, .7), (10.7, .3), (25.4, .1), (25.7, .8), (46.4, .8), (46.6, .15), (66, .3), (71.4, .35), (73.3, .9), (78, .8), (86, 0), (90, 0))
    diners, wok, boil = level(bed(B / "bed_diners.ogg", 4), -29), level(bed(B / "bed_wok.ogg", 1), -31), level(bed(B / "bed_boil.ogg", 5), -34)
    m += band(diners, 120, 1500) * R((0, .45), (10, .4), (11, .1), (25, .1), (26, .5), (46, .5), (46.6, 0), (72.8, 0), (75.4, .4), (84, .45), (90, .3))      # 거리의 두런거림
    m += diners * R((0, 0), (46.4, 0), (46.6, 1), (56.4, 1), (57.1, .6), (62.1, .7), (64.3, .5), (66.1, 1.1), (71.1, .9), (72.9, 0), (90, 0)) + (wok + boil) * R((0, 0), (46.4, 0), (46.6, .8), (56.9, 1), (57.1, 1.8), (62.1, 1.8), (62.4, .6), (65.3, .1), (70.5, 0), (90, 0))
    dry = [load(A / f"town10/steps/concrete_{i}.ogg") for i in range(8)]; wet = [load(A / f"town10/steps/wet_{i}.ogg") for i in range(8)]; wood = [load(A / f"story/step_wood_{i}.ogg") for i in range(9)]; creak = [load(A / f"story/creak_{i}.ogg") for i in (0, 1, 2, 4, 5, 6)]
    rnd = np.random.default_rng(5)
    for a, b in ((.3, 10.2), (25.8, 46.2), (75.4, 88)):      # 오가는 사람 둘의 걸음
        for who in range(2):
            t = a + rnd.uniform(0, .5); pan = rnd.uniform(-.5, .5); i = 0; pace = rnd.uniform(.52, .58)
            while t < b: add(m, dry[(i * 3 + who) % 8], t, .13 + .03 * np.sin(t * .6 + who * 2), pan); t += pace; i += 1
    for i, t in enumerate(np.arange(18.3, 25.3, .555)): add(m, wet[(i * 3) % 8], t, .42, .05 * (-1) ** i)
    for i in range(5):
        add(m, wood[(i * 4) % 9], CLIMB + TREAD * i, 2.5 if i % 2 else 2.1, .07 * (-1) ** i)
        if i == 3: add(m, creak[1], CLIMB + TREAD * i + .06, .42)
    for f, t, g, p in (("clank_1", 47.6, .16, -.3), ("bowl_1", 49.4, .22, -.3), ("bowl_1", 52.6, .2, .2), ("sizzle_1", 54.6, .2, -.2), ("sizzle_1", 57.2, .32, .1), ("clank_1", 58.1, .22, -.2), ("clank_1", 59.6, .2, .2), ("bowl_1", 61.1, .3, .3), ("bowl_1", 67.1, .16, -.3), ("bowl_1", 69.4, .15, .3)): add(m, load(B / f"{f}.ogg"), t, g, p)
    for t in (80.2, 81.1, 82.5, 83.3, 84.9, 86.2, 87.9):      # 비가 그친 뒤 처마에서 듣는 물방울
        n = int(.16 * SR); k = np.arange(n) / SR; f = rnd.uniform(900, 1500); add(m, np.repeat((np.sin(2 * np.pi * (f * k + 1800 * k * k)) * np.exp(-k * 38))[:, None], 2, 1), t, .03, rnd.uniform(-.5, .5))
    return m


if __name__ == "__main__":
    a, b = music(), noises(); s.save(s.master(a + b, .75), sys.argv[1])
    for i in range(0, 90, 5): q = slice(i * SR, i * SR + 5 * SR); print(i, "음악 %.0f dB 소리 %.0f dB" % tuple(20 * np.log10(np.sqrt((x[q] ** 2).mean()) + 1e-9) for x in (a, b)))
