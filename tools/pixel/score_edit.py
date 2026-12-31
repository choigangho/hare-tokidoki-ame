"""교차 편집판(Reel.gd 의 e01~e13)의 소리. score_drone.py 의 소리를 컷마다 그 카메라 자리에서 듣되, 다음 컷의 소리가 조금 먼저 들어온다.
python3 tools/pixel/score_edit.py 나올.wav      LIST 는 [컷, 처음(초), 길이(초)] 이고 tools 의 그림 잇기도 이 표를 읽는다"""
import re, sys
from pathlib import Path
import numpy as np

LIST = [["e01", 0, 19.2], ["e02", 0, 2.6], ["e03", 0, 6.6], ["e04", .2, 1.8], ["e05", 0, 15.8], ["e06", 0, 3.2], ["e07", 0, 3.8], ["e08", 0, 3.6], ["e09", 0, 5.2], ["e10", 0, 6.8], ["e11", 0, 4.2], ["e12", 0, 3.2], ["e13", 0, 8.4]]
START = np.concatenate([[0], np.cumsum([k[2] for k in LIST])]); LONG = float(START[-1])
LEAD = .35      # 다음 소리가 그림보다 먼저 들어오는 시간


def build(path):
    import score as s
    code = (Path(__file__).resolve().parents[2] / "game/pixel/Reel.gd").read_text(); fix = lambda t: eval(re.sub(r"(\d)\.(?=[,\]])", r"\1.0", t))
    s.LONG = LONG; s.N = N = int(LONG * s.SR); SR, A, B = s.SR, s.A, s.B; load, add, band, level, bed = s.load, s.add, s.band, s.level, s.bed
    T = np.arange(0, LONG, .02); eye = np.zeros((len(T), 3)); yaw = np.zeros(len(T)); cut = np.full(len(T), 12.); who = np.zeros(len(T), int)
    for i, (name, a, long) in enumerate(LIST):
        k = (T >= START[i] - (LEAD if i else 0)) & (T < START[i + 1] - LEAD if i + 1 < len(LIST) else T >= START[i] - LEAD); t = np.maximum(T[k] - START[i], 0) + a; who[k] = i; body = code[code.index('"%s":{' % name):]; body = body[:body.index("\n")]
        if '"fly"' in body:
            w = np.array(fix(re.search(r'"fly":(\[\[.*?\]\])', body)[1]), float); eye[k] = np.stack([np.interp(t, w[:, 0], w[:, j]) for j in (1, 2, 3)], 1); yaw[k] = np.radians(np.interp(t, w[:, 0], w[:, 4]))
            h = np.array(fix(re.search(r'"slice":(\[\[.*?\]\])', body)[1]), float); cut[k] = np.interp(t, h[:, 0], h[:, 1])
        else: eye[k] = np.stack([-37.9 + t * .71, 0 * t + 1.95, 0 * t - 1.7], 1); yaw[k] = 1.1
    ease = lambda g: np.convolve(np.pad(g, 7, "edge"), np.hanning(17)[1:-1] / np.hanning(17).sum(), "valid")      # 컷에서 툭 끊기지 않게 .3초로 넘긴다
    X = np.arange(N) / SR; full = lambda g: np.interp(X, T, ease(g))[:, None]; soft = lambda a, b, x: (lambda u: u * u * (3 - 2 * u))(np.clip((x - a) / (b - a), 0, 1)); x, y, z = eye.T
    under = soft(-31, -28, x); room = np.maximum.reduce([soft(3.9, 4.7, z) * (x < -20) * (y < 7), soft(3.6, 5., z) * (np.abs(x + 14.9) < 2.5), soft(3.6, 5., z) * (np.abs(x - 28.8) < 2.5)]); open_ = soft(11, 6, cut); high = soft(3, 9, y); ramen = room * (x < -20)

    def place(at, near, reach):
        d = np.array(at, float) - eye; far = np.linalg.norm(d, axis=1); side = ease((-np.sin(yaw) * d[:, 0] + np.cos(yaw) * d[:, 2]) / np.maximum(far, 1.)); side = np.interp(X, T, side); return full(near / np.maximum(far, near) * soft(reach, reach * .4, far)) * np.stack([1 - .55 * side, 1 + .55 * side], 1)

    def at_(t, src):
        k = min(len(T) - 1, int(max(t, 0) / .02)); d = np.array(src, float) - eye[k]; far = np.linalg.norm(d); return min(1., 1.6 / max(far, .1)), .7 * (-np.sin(yaw[k]) * d[0] + np.cos(yaw[k]) * d[2]) / max(far, 1.)

    rnd = np.random.default_rng(7); m = np.zeros((N, 2)); talk = bed(B / "bed_diners.ogg", 4)
    m += level(bed(A / "weather/rain_heavy.ogg", 3), -22) * full((1 - under) * (1 - room) * (1 - .8 * open_) + .13 * under * (1 - room) * (1 - open_) + .035 * room + .03)
    m += level(band(bed(A / "weather/roof.ogg", 2), 60, 3000), -25) * full((under * (1 - .55 * room) + .5 * room * (np.abs(x + 14.9) < 2.5)) * (1 - .92 * open_))
    m += level(bed(A / "town10/beds/rain_heavy.ogg", 5), -19) * place((-13, .5, -5.2), 2.6, 13) * full(1 - .8 * open_)
    brolly = np.isin(who, [1]) * 1. + np.isin(who, [7]) * .7; m += level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 250), -17) * full(brolly)
    m += level(bed(A / "weather/trickle.ogg", 1), -28) * full(np.isin(who, [6]) * 1.)      # 동상을 타고 흐르는 물
    m += level(band(talk, 150, 1700), -26) * full((.75 * under + .1) * (1 - .8 * room) * (1 - .35 * high)) + level(talk, -23) * place((-27.6, 1.2, 7.4), 2.6, 15) * full(.35 + .65 * ramen)
    m += level(bed(B / "bed_wok.ogg", 1), -25) * place((-24.4, 1.2, 6.0), 1.7, 13) * full(.3 + .7 * ramen) + level(bed(B / "bed_boil.ogg", 5), -25) * place((-24.7, 1.1, 5.4), 1.5, 9) * full(.25 + .75 * ramen)
    m += level(bed(B / "bed_boil.ogg", 2), -29) * place((30.2, .2, 7.1), 1.5, 6) + level(band(talk, 150, 1300), -31) * place((29.8, .4, 7.4), 1.8, 7)
    steps = {k: [load(p) for p in sorted((A / "town10/steps").glob(k + "_*.ogg"))[:9]] for k in ("concrete", "wet", "wood")}
    for p in range(20):
        px, pz, way, beat, t, i = rnd.uniform(-28, 32), rnd.uniform(-2.4, 3.2), rnd.choice([-1., 1.]) * rnd.uniform(1., 1.25), rnd.uniform(.5, .6), rnd.uniform(0, .6), p
        while t < LONG - .3:
            at = (-28 + (px + 28 + way * t) % 60, .1, pz); g, pan = at_(t, at); k = int(t / .02)
            if g > .12: add(m, steps["wet" if -16 < at[0] < -10 and pz < 1 else "concrete"][i % 9], t, .5 * g * (1 - .75 * room[k]) * (1 - .3 * open_[k]), pan)
            t += beat * rnd.uniform(.97, 1.03); i += 1
    for i in range(5): add(m, steps["wet"][i], START[1] + .1 + i * .53, .4, .1 * (-1) ** i)      # 우산 든 사람
    for i in range(6): add(m, steps["wood"][i], START[4] + 13. + i * .5, .1, -.3 + .1 * i)      # 2층 점원
    for f, c, t, src, g in [("clank_1", 3, .2, (-24.7, 1.2, 5.3), .7), ("sizzle_1", 3, .9, (-24.6, 1.2, 5.9), .5), ("clank_2", 4, 6.4, (-24.7, 1.2, 5.5), .5), ("bowl_1", 4, 4.4, (-26., 1.1, 5.4), .5), ("slurp_1", 4, 5.4, (-26.4, 1.2, 5.6), .5), ("sizzle_2", 4, 8.4, (-24.6, 1.2, 6.2), .5), ("page_1", 4, 9.6, (-25.6, 2., 6.), .5), ("bowl_3", 4, 12.8, (-26.6, 4.4, 7.3), .5), ("slurp_2", 4, 14., (-26.6, 4.5, 7.), .5), ("put_1", 5, .6, (-26.8, 4.4, 5.), .4), ("put_0", 8, 1., (29.4, .2, 6.9), .5), ("clank_0", 8, 2.6, (30.2, .2, 7.1), .25), ("page_2", 9, 5.2, (-13.8, 1., 9.4), .5), ("put_2", 9, 6.3, (-13.8, 1., 9.4), .4)]:
        t += START[c] - LIST[c][1]; gain, pan = at_(t, src); add(m, load(B / f"{f}.ogg"), t, g * gain, pan)
    w = band(rnd.normal(size=(int(1.4 * SR), 2)), 260, 2600); t = np.arange(len(w)) / SR; add(m, level(w * ((.35 + .65 * np.abs(np.sin(2 * np.pi * (2.6 * t + 1.1 * t * t)))) * np.minimum(1, t / .16) * np.exp(-t * 2.1))[:, None], -21), START[4] + 2.1, 1.7)      # 천
    w = band(rnd.normal(size=(int(.12 * SR), 2)), 1200, 6500); t = np.arange(len(w)) / SR; click = w * (np.exp(-t * 260) + .7 * np.exp(-np.clip(t - .055, 0, 1) * 300) * (t > .055))[:, None]
    for t, g in ((START[8] - .06, .5), (START[12] - .06, .34)): add(m, click, t, g)      # 찰칵에서 컷이 넘어간다
    quiet = np.sqrt(np.convolve((m ** 2).mean(1)[::480], np.ones(200) / 200, "same")) + 1e-6; m *= np.interp(np.arange(N), np.arange(len(quiet)) * 480, (np.median(quiet) / quiet) ** .4)[:, None]
    out = s.master(m, .72); s.save(out, path); print("%.1f초" % LONG, " ".join("%s %.0f" % (LIST[i][0], 20 * np.log10(np.sqrt((out[int(START[i] * SR):int(START[i + 1] * SR)] ** 2).mean()))) for i in range(len(LIST))))


if __name__ == "__main__": build(sys.argv[1])
