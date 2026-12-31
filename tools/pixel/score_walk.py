"""X 에 올릴 걷는 영상(Reel.gd 의 b01~b10, 39.75초)의 소리. 악기와 도구는 score.py 의 것을 쓴다.
python3 tools/pixel/score_walk.py 나올.wav
비가 먼저다. 음악은 가게 라디오처럼 문 밖으로 새어 나오다가, 계단을 오르며 넓어지고, 비가 그치는 자리에서 맺는다."""
import sys
import numpy as np
import score as s

LATE = 3.75; s.LONG = 36. + LATE; s.N = int(s.LONG * s.SR); A, B, SR = s.A, s.B, s.SR; load, add_, band, level, bed = s.load, s.add, s.band, s.level, s.bed
# 아래의 때는 첫 컷이 3초이던 콘티의 것이다. 첫 컷이 6.75초로 늘어(사진 찍는 두 사람과 전철) 그 뒤를 모두 LATE 만큼 민다
late = lambda t: t + LATE * min(1, max(0, t - .5) / 2.)
def add(m, x, t, gain=1., pan=0.): add_(m, x, late(t), gain, pan)
def R(*pts): return s.ramp(*((late(t), v) for t, v in pts))
CUTS = dict(b01=0, b02=3, b03=6, b04=9, b05=10.5, b06=13.5, b07=15.75, b08=26.25, b09=28.5, b10=32.25)
CLIMB, TREAD = CUTS["b07"] + 1.3, .52      # Reel.gd 의 TURN_IN, TREAD


def music():
    m = np.zeros((s.N + SR * 9, 2))
    for at, q in ((6, s.tune_(True, False)), (18, s.tune_(False, False)), (30, s.tune_(False, True))): add(m, q, at)
    m = m[:s.N]; m *= 10 ** (-21 / 20) / np.sqrt((m[16 * SR:] ** 2).mean()); radio = np.repeat(band(m, 380, 2900).mean(1, keepdims=True), 2, 1) * 1.5
    wide = R((0, 0), (17, 0), (25.5, 1), (36, 1))
    return radio * (1 - wide) * R((0, 0), (6.5, 0), (8.6, .10), (9, .5), (10.4, .5), (10.6, .28), (11.6, .75), (36, .75)) + m * wide * R((0, .8), (32, .9), (34, 1.1), (36, 1.1))


def click():
    """전화기의 찰칵: 짧은 두 번의 딱"""
    n = int(.12 * SR); t = np.arange(n) / SR; x = np.random.default_rng(5).normal(size=(n, 2)); return band(x * (np.exp(-t * 260) + .7 * np.exp(-np.abs(t - .055) * 300))[:, None], 1800, 9000)


def train(m, at):
    """뒤로 지나가는 전철: 낮게 구르는 소리와 이음매를 넘는 두 번씩의 덜컹. at 에 머리가 가운데를 지난다(m3puqo 의 call_at)"""
    n = int(8 * SR); t = np.arange(n) / SR; t0 = max(0, at - 2.6); rnd = np.random.default_rng(6); x = rnd.normal(size=(n, 2)); near = np.interp(t, (0, 2.2, 4.6, 7, 8), (0, .8, 1, .25, 0))[:, None]
    roll = band(x, 50, 420) * 2.2 + band(x, 700, 2400) * .35; roll *= near * .055; pan = np.interp(t, (0, 7), (-.5, .5)); y = roll * np.stack([1 - pan, 1 + pan], 1)
    for k in np.arange(.9, 6.8, .86):
        for d in (0, .13):
            i = int((k + d) * SR); u = np.arange(int(.22 * SR)) / SR; h = (np.sin(2 * np.pi * 88 * u) * np.exp(-u * 26) + .5 * rnd.normal(size=len(u)) * np.exp(-u * 60)) * .15 * near[i]; y[i:i + len(u)] += h[:, None]
    add_(m, s.hall(y, 1.2, .2), t0)


def noises():
    m = np.zeros((s.N, 2)); out = level(bed(A / "weather/rain_heavy.ogg", 3), -23); um = level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 300), -26); roof = level(band(bed(A / "weather/roof.ogg", 2), 60, 2600), -29)
    m += out * R((0, 1), (3, 1), (4.2, .7), (5.5, .35), (9, .2), (9.1, .06), (10.4, .06), (10.6, .18), (11.6, .06), (16, .02), (28.4, .04), (30.2, .22), (31.4, .16), (33.2, .03), (34, 0), (36, 0))
    m += um * R((0, .35), (2.9, .4), (3, 1), (3.9, 1), (4.7, 0), (36, 0)) + roof * R((0, 0), (3.8, 0), (5, .9), (9, .8), (9.1, .3), (10.4, .3), (10.6, .8), (12, .3), (17, .15), (24, .45), (30, .5), (32.5, .1), (34, 0), (36, 0))
    diners, wok, boil = level(bed(B / "bed_diners.ogg", 4), -29), level(bed(B / "bed_wok.ogg", 1), -31), level(bed(B / "bed_boil.ogg", 5), -34)
    m += band(diners + wok, 80, 700) * R((0, 0), (6.5, 0), (8.9, .7), (9, 0), (10.4, 0), (10.6, .8), (11.7, 0), (19, 0), (21, .5), (25, .1), (36, 0))
    m += diners * R((0, 0), (8.95, 0), (9.05, .8), (10.4, .8), (10.55, .05), (11.7, 1), (18, .8), (21, .35), (24, .7), (26, 1.2), (31, .8), (32.2, .5), (32.3, .12), (36, .06)) + (wok + boil) * R((0, 0), (8.95, 0), (9.05, .7), (10.4, .7), (10.55, 0), (11.7, .8), (13.4, .8), (13.6, 1.7), (15.7, 1.7), (15.9, .7), (19, .3), (22, 0), (36, 0))
    wet = [load(A / f"town10/steps/wet_{i}.ogg") for i in range(8)]; dry = [load(A / f"town10/steps/concrete_{i}.ogg") for i in range(8)]; wood = [load(A / f"story/step_wood_{i}.ogg") for i in range(9)]; creak = [load(A / f"story/creak_{i}.ogg") for i in (0, 1, 2, 4, 5, 6)]
    for i, t in enumerate(np.arange(.3, 6.6, 7 / 13)): add_(m, wet[(i * 3) % 8], t, .14 + .26 * min(1, t / 5), -.3 + .1 * t)      # 다가오는 나기
    train(m, 3.0)
    for t in (2.2, 4.9): add_(m, click(), t, .10, -.15)      # 사진 찍는 소리
    for i, t in enumerate(np.arange(3., 15.6, 7 / 13)):
        kind, g = (wet, .48) if t < 3.6 else (dry, .34) if t < 9 else (dry, .16) if t < 10.5 else (dry, .34) if t < 11.4 else (wood, 1.6) if t < 13.5 else (wood, .8)
        add(m, kind[(i * 3) % len(kind)], t, g, .06 * (-1) ** i)
    for t in (16., 16.53): add(m, wood[int(t * 7) % 9], t, 1.8)
    for i in range(16):
        add(m, wood[(i * 4) % 9], CLIMB + TREAD * i, 2.6 if i % 2 else 2.2, .07 * (-1) ** i)
        if i in (3, 6, 8, 11, 14): add(m, creak[i % 6], CLIMB + TREAD * i + .06, .42, .05 * (-1) ** i)
    for i, t in enumerate((25.4, 25.95, 26.5, 27.05, 27.6, 28.15, 28.75, 29.3, 29.85, 30.4)): add(m, wood[(i * 2 + 1) % 9], t, 1.1 if 26.25 <= t < 28.5 else 1.7, .05 * (-1) ** i)
    c = [load(A / f"story/cloth_{i}.ogg") for i in range(2)]; add(m, c[1], 3.75, .22); add(m, c[0], 4.4, .45); add(m, c[1], 4.95, .32); add(m, load(B / "shut_0.ogg"), 5.3, .28)      # 우산을 접음
    add(m, load(sorted((A / "story").glob("cloth_soft*.ogg"))[0]), 11.35, .8); add(m, c[0], 11.5, .26, .2)      # 포렴
    for f, t, g, p in (("clank_1", 9.6, .16, -.3), ("bowl_1", 12.4, .22, -.3), ("sizzle_1", 13.6, .30, .1), ("clank_1", 14.25, .22, -.2), ("clank_1", 15., .2, .2), ("bowl_1", 15.5, .3, .3), ("bowl_1", 26.6, .16, -.3), ("bowl_1", 27.9, .14, .3)): add(m, load(B / f"{f}.ogg"), t, g, p)
    rnd = np.random.default_rng(3)
    for t in (32.7, 33.15, 33.9, 34.4, 35.3):      # 비가 그친 뒤 처마에서 듣는 물방울
        n = int(.16 * SR); k = np.arange(n) / SR; f = rnd.uniform(900, 1500); add(m, np.repeat((np.sin(2 * np.pi * (f * k + 1800 * k * k)) * np.exp(-k * 38))[:, None], 2, 1), t, .035, rnd.uniform(-.5, .5))
    return m


if __name__ == "__main__":
    a, b = music(), noises(); s.save(s.master(a + b), sys.argv[1])
    for i in range(0, 38, 2): q = slice(i * SR, i * SR + 2 * SR); print(i, "음악 %.0f dB 소리 %.0f dB" % tuple(20 * np.log10(np.sqrt((x[q] ** 2).mean()) + 1e-9) for x in (a, b)))
