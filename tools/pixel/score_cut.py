"""편집판(game/pixel/edit.json)의 소리. 음악 없이 그 자리의 소리만: 컷마다 바탕을 손으로 고르고, 다음 컷의 소리가 그림보다 먼저 들어온다.
찰칵에 세상이 멈추는 컷에서는 비도 함께 늘어져 멎었다가 한꺼번에 쏟아진다.      python3 tools/pixel/score_cut.py 나올.wav"""
import json, sys
from pathlib import Path
import numpy as np

EDIT = json.loads((Path(__file__).resolve().parents[2] / "game/pixel/edit.json").read_text())
LIST = [tuple(k) for k in EDIT["order"]]; START = np.concatenate([[0], np.cumsum([k[2] for k in LIST])]); LONG = float(START[-1]); AT = {k[0]: float(START[i]) for i, k in enumerate(LIST)}
# 바탕의 크기: 비(하늘 밑), 지붕 비, 우산 비, 시장 사람 소리, 가게 안 사람 소리, 웍, 솥, 물 흐름
NAMES = "rain roof brolly crowd room wok boil trickle".split()
BASE = {"a01": (.03, .10, 0, 1.0, .25, .15, 0, 0), "a02": (.55, 0, 1.0, .10, 0, 0, 0, 0), "a03": (0, .10, 0, 0, .25, .3, 1.5, 0), "a04": (0, .22, 0, 0, .05, 0, 0, 0), "a05": (0, .75, 0, .06, 0, 0, 0, 0), "a06": (0, .45, 0, 0, .04, 0, 0, 0),
        "a07": (.55, .35, 0, .55, .12, .12, 0, 0), "a08": (0, .10, 0, .10, .75, .9, .7, 0), "a09": (0, .15, 0, .12, .5, .8, 0, 0), "a10": (0, .15, 0, .3, .15, .25, 0, 0), "a11": (0, .3, 0, .12, 0, 0, 0, 0), "a12": (0, .25, 0, .35, .1, 0, 0, 0), "a13": (0, .4, 0, .06, 0, 0, 0, 0),
        "a14": (0, .45, 0, .06, 0, 0, 0, 0), "a24": (0, .55, 0, .1, 0, 0, 0, .5), "a15": (0, .06, 0, .04, .22, .15, .25, 0), "a16": (0, .3, 0, .05, .7, .45, .3, 0), "a17": (.5, .5, 0, .2, .3, .05, 0, 0), "a18": (.6, 0, .25, .06, 0, 0, 0, .8), "a19": (.45, .1, .5, .2, 0, 0, 0, .2), "a20": (0, .4, 0, .18, .05, 0, 0, 0),
        "a21": (0, .35, 0, .04, .05, 0, 0, 0), "a22": (.9, .3, .4, .35, 0, 0, 0, 0), "a23": (0, .3, 0, .85, .5, .25, .1, 0), "a25": (.02, .2, 0, 1.0, .25, .1, 0, 0)}
LEAD = {"a02": .5, "a04": .12, "a05": .3, "a07": .7, "a08": .3, "a09": .1, "a16": .1, "a17": .4, "a18": .5, "a22": .0, "a23": .4, "a25": .5}      # 소리가 그림보다 먼저 들어오는 시간. 안 적으면 딱 붙여 끊는다


def build(path):
    import score as s
    s.LONG = LONG; s.N = N = int(LONG * s.SR); SR, A, B, load, add, band, level, bed = s.SR, s.A, s.B, s.load, s.add, s.band, s.level, s.bed
    X = np.arange(N) / SR; T = np.arange(0, LONG, .01); g = np.zeros((len(T), 8)); rnd = np.random.default_rng(5); S = A / "story"
    for i, (name, _, _) in enumerate(LIST): g[(T >= START[i] - LEAD.get(name, 0.)) if i else T >= 0] = BASE[name]
    soft = np.zeros_like(g)
    for i, (name, _, _) in enumerate(LIST):      # 먼저 들어오는 컷은 천천히, 붙여 끊는 컷은 .03초에
        a = START[i] - LEAD.get(name, 0.) if i else 0; w = max(LEAD.get(name, 0.) * 1.3, .03); u = np.clip((T - a) / w, 0, 1); u = (u * u * (3 - 2 * u))[:, None]; soft = soft * (1 - u) + np.array(BASE[name]) * u
    t = T - AT["a01"]; k = t < LIST[0][2]; close = np.interp(t, [0, 3.6, 5.0, 6.4, 8.6], [0, 0, .25, 1, 1])      # 첫 컷: 지붕이 닫히며 사람 소리가 멀어지고 비가 열린다
    soft[k, 0] = np.interp(close, [0, .4, 1], [.03, .1, .95])[k]; soft[k, 1] = (.1 + .4 * np.sin(np.pi * close))[k]; soft[k, 3] = (1 - .82 * close)[k]; soft[k, 4] *= (1 - close)[k]; soft[k, 5] *= (1 - close)[k]
    t = T - AT["a08"]; k = (t >= 0) & (t < 6.8); near = np.interp(t, [0, 1.1, 1.9, 3.4], [.25, .45, .9, 1.]); soft[k, 4:7] *= near[k, None]; soft[k, 3] = (.5 * (1 - near) + .06)[k]      # 천을 지나면 주방
    t = T - AT["a17"]; k = (t >= 0) & (t < 3.4); out = np.interp(t, [1.1, 2.2], [0, 1]); soft[k, 0] = (.1 + .8 * out)[k]; soft[k, 4] = (.45 * (1 - out) + .05)[k]
    t = T - AT["a25"]; k = t >= 0; up = np.interp(t, [0, 3.6], [0, 1]); soft[k, 1] = (.35 * (1 - up) + .1)[k]; soft[k, 3] = (.55 + .5 * up)[k]
    t = T - AT["a23"]; k = t >= 0; inn = np.interp(t, [6.6, 8.6], [0, 1]); k &= t < 12.6; soft[k, 1] = (.3 + .25 * inn)[k]; soft[k, 3] = (.85 * (1 - inn) + .05)[k]; soft[k, 4:6] *= (1 - inn)[k, None]      # 길에서 장난감 가게 2층으로
    talk = bed(B / "bed_diners.ogg", 4)
    src = [level(bed(A / "weather/rain_heavy.ogg", 3), -21), level(band(bed(A / "weather/roof.ogg", 2), 60, 3000), -25), level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 250), -18), level(band(talk, 150, 2200), -23), level(talk, -22), level(bed(B / "bed_wok.ogg", 1), -24), level(bed(B / "bed_boil.ogg", 5), -24), level(bed(A / "weather/trickle.ogg", 1), -26)]
    m = sum(x * np.interp(X, T, soft[:, i])[:, None] for i, x in enumerate(src))

    # 느려지고 멎는 동안: 같은 빗소리를 그만큼 늘여 낮게 듣는다
    def slow(name, keys, floor=0.):
        a, long = AT[name], [k[2] for k in LIST if k[0] == name][0]; i, n = int(a * SR), int(long * SR); u = np.arange(n) / SR; v = np.interp(u, *zip(*keys)); p = np.cumsum(np.maximum(v, .02)); x = m[i:i + n].copy(); q = np.minimum(p, len(m) - i - 2); lo = q.astype(int); f = (q - lo)[:, None]; y = m[i + lo] * (1 - f) + m[i + lo + 1] * f
        near = np.clip(v, 0, 1)[:, None]; dull = band(y, 30, 700); m[i:i + n] = np.where(near > .98, x, y * near ** .5 + dull * (1 - near) * floor)
    slow("a18", [(0, 1), (.4, 1), (1.1, .3), (3.8, .3)], .8)
    slow("a22", [(0, .02), (4.25, .02), (4.65, 1.), (5.6, 1)], .5)

    def hit(p, name, t, gain, pan=0., lo=0, hi=2e4, long=None, db=-7):
        x = load(p)
        if long: x = x[:int(long * SR)] * np.minimum(1, np.linspace(long / .05, 0, min(len(x), int(long * SR))))[:, None]
        if lo or hi < 2e4: x = band(x, lo, hi)
        add(m, x * 10 ** (db / 20) / (np.percentile(np.abs(x), 99.9) + 1e-6), AT[name] + t, gain, pan)
    # 사람 발소리: 단면과 가게 줄
    con = sorted((A / "town10/steps").glob("concrete_*.ogg"))[:12]; wet = sorted((A / "town10/steps").glob("wet_*.ogg"))[:8] or con; wood = sorted((A / "town10/steps").glob("wood_*.ogg"))[:8] or con
    for name, a, b, much, set_ in (("a01", 0, 4.6, .20, con), ("a07", .2, 6.2, .18, wet), ("a23", 0, 7.4, .22, con), ("a25", 0, 5.4, .2, con), ("a16", 3.4, 5.8, .12, wood)):
        for w in range(4 if name != "a16" else 1):
            t, i, pan, beat = a + rnd.uniform(0, .5), w, rnd.uniform(-.6, .6), rnd.uniform(.5, .62)
            while t < b: hit(set_[i % len(set_)], name, t, much * rnd.uniform(.5, 1.), pan); t += beat * rnd.uniform(.96, 1.04); i += 1
    for i in range(3): hit(wet[i], "a02", .1 + i * .55, .3)
    # 둥근 것들: 면 터는 물, 바늘의 잡음, 종이에 실, 렌즈
    hit(B / "flick_1.ogg", "a03", .12, .8); hit(B / "clank_2.ogg", "a03", .62, .5)
    n = int(1.25 * SR); dust = np.zeros((n, 2)); at = rnd.integers(0, n - 60, 46); dust[at] = (rnd.random((46, 1)) ** 3 + .1) * np.sign(rnd.normal(size=(46, 1))); dust = band(dust, 700, 7000) * 5 + band(rnd.normal(size=(n, 2)), 400, 5000) * .006; add(m, dust * np.minimum(1, np.linspace(9, 0, n))[:, None], AT["a04"] - .12, .5)
    hit(S / "cloth_soft_2.ogg", "a05", .15, .35, lo=300); hit(S / "cloth_soft_5.ogg", "a05", .72, .3, lo=300); hit(B / "tick_0.ogg", "a06", .95, .5)
    # 주방
    hit(B / "clank_1.ogg", "a08", 2.6, .5, .3); hit(B / "sizzle_1.ogg", "a08", 3.4, .55, .2); hit(B / "flick_2.ogg", "a08", 4.6, .55); hit(B / "slurp_1.ogg", "a08", 5.6, .4, -.4)
    # 일하는 손: 소리마다 그림이 하나씩 넘어간다. 두드리는 박자가 되지 않게 재료가 다 다른 소리를 쓴다
    hit(B / "sizzle_0.ogg", "a09", -.05, 1.0, long=.95); hit(B / "clank_3.ogg", "a10", 0., .7, .1); hit(B / "shut_1.ogg", "a11", 0., 1.0, hi=3500); hit(S / "knife_2.ogg", "a12", 0., .8); hit(B / "page_1.ogg", "a13", -.03, .75, long=.5); hit(S / "wood_knock_2.ogg", "a14", 0.02, .5); hit(S / "cloth_soft_4.ogg", "a24", .0, .6, lo=300); hit(S / "drip_5.ogg", "a24", .3, .5); hit(B / "bowl_3.ogg", "a15", .06, .9)
    # 2층으로, 창밖
    hit(B / "sizzle_2.ogg", "a16", .5, .35, .3); hit(B / "page_1.ogg", "a16", 1.7, .3); hit(B / "slurp_2.ogg", "a16", 4.3, .45, .3); hit(B / "bowl_1.ogg", "a16", 5.0, .3, -.3); hit(B / "put_1.ogg", "a17", .5, .3, .3)
    # 찰칵
    w = band(rnd.normal(size=(int(.14 * SR), 2)), 900, 6500); t = np.arange(len(w)) / SR; click = level(w * (np.exp(-t * 240) + .8 * np.exp(-np.clip(t - .06, 0, 1) * 260) * (t > .06))[:, None], -20)
    add(m, click, AT["a20"] - .07, .8); flash = AT["a21"] + 1.1; add(m, click, flash - .03, 1.2)
    w = band(rnd.normal(size=(int(.5 * SR), 2)), 60, 900); t = np.arange(len(w)) / SR; add(m, level(w * np.exp(-t * 16)[:, None], -22), flash, 1.)      # 번쩍: 플래시가 터지는 낮은 숨
    for i in range(3): hit(S / f"drip_{i + 1}.ogg", "a22", [.9, 2.2, 3.3][i], .16, [-.3, .4, 0][i])      # 멈춘 동안 들리는 물방울 셋
    # 장난감 마을: 작은 바퀴
    for i in range(12): hit(B / f"tick_{i % 2}.ogg", "a23", 9. + i * .29 + (i % 2) * .05, .10, -.5 + i * .09, lo=500)
    out = m.copy(); quiet = np.convolve((m ** 2).mean(1)[::480], np.ones(60) / 60, "same") ** .5 + 1e-6; keep = np.interp(np.arange(N), np.arange(len(quiet)) * 480, (np.median(quiet) / quiet) ** .28); out *= keep[:, None]
    x = out * s.ramp((0, 0), (.12, 1), (LONG - .5, 1), (LONG, .3)); loud = np.sqrt((x ** 2).mean()); x *= .13 / loud; out = np.where(np.abs(x) > .5, np.sign(x) * (.5 + .35 * np.tanh((np.abs(x) - .5) / .35)), x); s.save(out, path); print("%.1f초" % LONG, " ".join("%s %.0f" % (k[0], 20 * np.log10(np.sqrt((out[int(START[i] * SR):int(START[i + 1] * SR)] ** 2).mean()))) for i, k in enumerate(LIST)))


if __name__ == "__main__": build(sys.argv[1])
