"""끊지 않는 드론 컷(Reel.gd 의 one)의 소리. 음악도 효과음도 없이 그 자리에서 날 소리만(2026-12-31 19:30 사용자).
python3 tools/pixel/score_drone.py 나올.wav   카메라 길을 Reel.gd 에서 읽어, 소리마다 놓인 자리에 가까울수록 크게 하고 좌우로 옮긴다."""
import re, sys
from pathlib import Path
import numpy as np
import score as s

code = (Path(__file__).resolve().parents[2] / "game/pixel/Reel.gd").read_text(); code = code[code.index('"one":{'):]; code = code[:code.index("\n\t#")]
num = lambda key: eval(re.sub(r"(\d)\.(?=[,\]])", r"\1.0", re.search(r'"%s":(\[\[.*?\]\s*\])' % key, code, re.S)[1])); PACE = float(re.search(r'"pace":([\d.]+)', code)[1])
WAY = np.array(num("fly"), float); SLICE = np.array(num("slice"), float); WAY[:, 0] *= PACE; SLICE[:, 0] *= PACE
s.LONG = WAY[-1, 0]; s.N = int(s.LONG * s.SR); A, B, SR, N = s.A, s.B, s.SR, s.N; load, add, band, level, bed = s.load, s.add, s.band, s.level, s.bed
T = np.arange(0, s.LONG, .05); EYE = np.stack([np.interp(T, WAY[:, 0], WAY[:, i]) for i in (1, 2, 3)], 1); YAW = np.radians(np.interp(T, WAY[:, 0], np.degrees(np.unwrap(np.radians(WAY[:, 4]))))); CUT = np.interp(T, SLICE[:, 0], SLICE[:, 1])
full = lambda g: np.interp(np.arange(N) / SR, T, g)[:, None]
soft = lambda a, b, x: (lambda u: u * u * (3 - 2 * u))(np.clip((x - a) / (b - a), 0, 1))
x, y, z = EYE.T
when = lambda at: at * PACE      # fly 표의 때를 초로
UNDER = soft(-31, -28, x)                                   # 지붕 밑
ROOM = np.maximum.reduce([soft(3.9, 4.7, z) * (x < -20) * (y < 7), soft(3.6, 5., z) * (np.abs(x + 14.9) < 2.5), soft(3.6, 5., z) * (np.abs(x - 28.8) < 2.5)])      # 가게 안
OPEN = soft(11, 6, CUT)                                     # 지붕이 걷혀 있는 동안
HIGH = soft(3, 9, y)


def place(at, near, reach):
    """at 에 놓인 소리의 크기와 좌우: near(m) 안에서 1, reach 쯤에서 거의 안 들림"""
    d = np.array(at, float) - EYE; far = np.linalg.norm(d, axis=1); g = near / np.maximum(far, near) * soft(reach, reach * .4, far)
    side = (-np.sin(YAW) * d[:, 0] + np.cos(YAW) * d[:, 2]) / np.maximum(far, 1.)      # 오른쪽이 +
    return full(g) * np.stack([1 - .55 * np.interp(np.arange(N) / SR, T, side), 1 + .55 * np.interp(np.arange(N) / SR, T, side)], 1)


def at_(t, src):      # 한 번 나는 소리의 크기와 좌우
    k = min(len(T) - 1, int(t / .05)); d = np.array(src, float) - EYE[k]; far = np.linalg.norm(d); return min(1., 1.6 / max(far, .1)), .7 * (-np.sin(YAW[k]) * d[0] + np.cos(YAW[k]) * d[2]) / max(far, 1.)


def cloth(rnd):
    """천이 스치며 갈라지는 소리"""
    n = int(1.1 * SR); t = np.arange(n) / SR; w = band(rnd.normal(size=(n, 2)), 260, 2600); flap = (.35 + .65 * np.abs(np.sin(2 * np.pi * (3.1 * t + 1.3 * t * t)))) * np.minimum(1, t / .09) * np.exp(-t * 2.6); return level(w * flap[:, None], -22)


def shutter(rnd):
    n = int(.12 * SR); t = np.arange(n) / SR; w = band(rnd.normal(size=(n, 2)), 1200, 6500); return w * (np.exp(-t * 260) + .7 * np.exp(-np.clip(t - .055, 0, 1) * 300) * (t > .055))[:, None]


def sounds():
    rnd = np.random.default_rng(7); m = np.zeros((N, 2))
    m += level(bed(A / "weather/rain_heavy.ogg", 3), -22) * full((1 - UNDER) * (1 - ROOM) * (1 - .8 * OPEN) + .13 * UNDER * (1 - ROOM) * (1 - OPEN) + .035 * ROOM + .03)      # 바깥 비
    m += level(band(bed(A / "weather/roof.ogg", 2), 60, 3000), -25) * full((UNDER * (1 - .55 * ROOM) + .5 * ROOM * (np.abs(x + 14.9) < 2.5)) * (1 - .92 * OPEN))      # 유리 지붕
    m += level(bed(A / "town10/beds/rain_heavy.ogg", 5), -19) * place((-13, .5, -5.2), 2.6, 13) * full(1 - .8 * OPEN)      # 골목으로 새는 비
    m += level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 250), -20) * place((-38.4, 1.8, -1.3), 2.4, 9) * full(1 - .9 * OPEN)      # 동상 앞 두 사람의 우산
    talk = bed(B / "bed_diners.ogg", 4); street = level(band(talk, 150, 1700), -27)
    m += street * full((.75 * UNDER + .1) * (1 - .8 * ROOM) * (1 - .35 * HIGH))      # 거리의 웅성거림
    inside = np.maximum(ROOM * (x < -20), 0)
    m += level(talk, -23) * place((-27.6, 1.2, 7.4), 2.6, 15) * full(.35 + .65 * inside) * (1 + .15 * np.sin(np.arange(N) / SR * .7))[:, None]
    m += level(bed(B / "bed_wok.ogg", 1), -25) * place((-24.4, 1.2, 6.0), 1.7, 13) * full(.3 + .7 * inside) + level(bed(B / "bed_boil.ogg", 5), -25) * place((-24.7, 1.1, 5.4), 1.5, 9) * full(.25 + .75 * inside)
    m += level(bed(B / "bed_boil.ogg", 2), -33) * place((30.2, .2, 7.1), 1.5, 6) + level(band(talk, 150, 1300), -33) * place((29.8, .4, 7.4), 1.8, 7)      # 커피 내리는 소리
    steps = {k: [load(p) for p in sorted((A / "town10/steps").glob(k + "_*.ogg"))[:9]] for k in ("concrete", "wet", "wood")}
    for who in range(16):      # 지나가는 사람들. 저마다 제 길을 제 걸음으로
        px = rnd.uniform(-28, 36); pz = rnd.uniform(-2.4, 3.2); way = rnd.choice([-1., 1.]) * rnd.uniform(1., 1.25); beat = rnd.uniform(.5, .6); t = rnd.uniform(0, .6); i = who
        while t < s.LONG - .3:
            at = (-28 + (px + 28 + way * t) % 64, .1, pz); g, pan = at_(t, at); k = int(t / .05)
            if g > .12: add(m, steps["wet" if -16 < at[0] < -10 and pz < 1 else "concrete"][i % 9], t, .5 * g * (1 - .75 * ROOM[k]) * (1 - .3 * OPEN[k]), pan)
            t += beat * rnd.uniform(.97, 1.03); i += 1
    for f, t, src, g in [("clank_1", 47.6, (-24.6, 1.2, 5.6), .5), ("sizzle_1", 49.6, (-24.6, 1.2, 5.9), .5), ("clank_2", 52.2, (-24.7, 1.2, 5.5), .4), ("bowl_1", 54.2, (-25.4, 1.1, 5.2), .5), ("slurp_1", 57.6, (-26., 1.2, 6.), .5), ("bowl_3", 59.4, (-27.8, 1., 7.5), .4), ("slurp_2", 61., (-28.2, 1., 7.4), .4),
            ("bowl_2", 72.4, (-27.3, 4.4, 8.), .5), ("put_1", 74.6, (-27., 4.4, 7.6), .4), ("slurp_0", 76., (-26.4, 4.5, 6.6), .4), ("put_0", 113.6, (-13.8, 1., 9.4), .5), ("page_1", 114.8, (-13.8, 1., 9.6), .5), ("put_2", 144., (29.8, .2, 6.9), .4), ("clank_0", 145.4, (30.2, .2, 7.1), .22)]:
        gain, pan = at_(when(t), src); add(m, load(B / f"{f}.ogg"), when(t), g * gain, pan)
    for i in range(11): add(m, steps["wood"][i % 9], when(66.9) + i * when(3.) / 11, .16 + .03 * (i % 2), .08 * (-1) ** i)      # 계단을 오르내리는 발
    cut_through = float(np.interp(4.2, WAY[(WAY[:, 0] > when(40)) & (WAY[:, 0] < when(50)), 3], WAY[(WAY[:, 0] > when(40)) & (WAY[:, 0] < when(50)), 0]))
    add(m, cloth(rnd), cut_through - .45, 1.5, 0); print("천을 지나는 때 %.2f초" % cut_through)
    for t, src in ((93.4, (-39., 1.4, -.35)), (95.6, (-39., 1.4, -.35)), (132.6, (17., 1.4, -1.6)), (149.4, (29.2, 1., 5.6))): g, pan = at_(when(t), src); add(m, shutter(rnd), when(t), .5 * max(g, .3), pan)
    return m


if __name__ == "__main__":
    m = sounds(); quiet = np.sqrt(np.convolve((m ** 2).mean(1)[::480], np.ones(200) / 200, "same")) + 1e-6      # 2초 안의 크기를 재서 조용한 곳을 조금 올린다
    m *= np.interp(np.arange(N), np.arange(len(quiet)) * 480, (np.median(quiet) / quiet) ** .4)[:, None]; s.save(s.master(m, .72), sys.argv[1])
    for i in range(0, int(s.LONG), 8): q = m[i * SR:(i + 8) * SR]; print(i, "%.0f dB" % (20 * np.log10(np.sqrt((q ** 2).mean()) + 1e-9)), end="  ")
