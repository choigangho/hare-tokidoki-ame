"""이음새 없는 판(game/pixel/edit.json)의 소리. 음악 없이 그 자리의 소리만. 때는 모두 컷 안의 초로 적는다.
오락기 화면의 도트가 굵을 때는 작은 스피커에서 나는 듯 좁게, 고와지며 넓게. 세상이 느려지고 멎는 동안은 비도 함께 늘어지고 멎는다.      python3 tools/pixel/score_loop.py 나올.wav"""
import sys
import numpy as np
from draft import LIST, START, LONG
import score as s
class Places(dict):      # 컷 안의 0초가 놓이는 자리. b02 는 교차 편집을 사이에 두고 b22 로 이어진다
    def of(self, name, t): return self["b22" if name == "b02" and t > CUT else name] + t
AT = Places({k[0]: START[i] - k[1] for i, k in enumerate(LIST)}); CUT = next(k[2] for k in LIST if k[0] == "b02"); BACK = next(k[1] for k in LIST if k[0] == "b22")
# 바탕의 크기: 비(하늘 밑), 지붕 비, 우산 비, 시장 사람 소리, 가게 안 사람 소리, 웍, 솥, 물 흐름, 청동에 떨어지는 비(안 적으면 0)
KEYS = [("b01", 0, 0, .12, 0, 1.15, .35, .1, 0, 0), ("b01", 6.2, 0, .15, 0, 1.1, .35, .1, 0, 0), ("b01", 12.2, .0, .2, 0, 1., .4, .1, 0, 0), ("b01", 14.2, 0, .5, 0, .16, .08, 0, 0, 0), ("b01", 16.2, 0, .4, 0, .12, .05, 0, 0, 0), ("b01", 17.9, .12, .3, 0, .25, 0, 0, 0, 0),
        ("b02", .9, 1., .3, .3, .25, 0, 0, 0, 0), ("b02", 2.2, .95, .35, .5, .35, 0, 0, 0, .2), ("b02", 3.8, .4, .5, 0, .6, .05, .05, 0, .3), ("b02", 4.05, .4, .5, 0, .6, .05, .05, 0, .3), ("r04", .05, .5, .4, 0, .5, .05, 0, 0, .5), ("r04", 2.85, .6, .35, 0, .4, 0, 0, 0, .6), ("r02", .05, .5, .4, 0, .3, 0, 0, 0, 1.), ("r02", 2.25, .6, .4, 0, .3, 0, 0, 0, 1.), ("r03", .05, .75, .3, 0, .3, 0, 0, 0, .6), ("r03", .6, .75, .3, .1, .25, 0, 0, 0, .6), ("r03", 1.5, .85, .2, 1.0, .15, 0, 0, 0, .5), ("r03", 3.45, .9, .15, 1.3, .1, 0, 0, 0, .4), ("r01", .05, 1.2, .2, .8, .15, 0, 0, 0, .5), ("r01", 2.65, 1.15, .25, .7, .3, 0, 0, 0, .4), ("b22", 4.95, .25, .45, 0, .6, .12, .12, 0, .1),
        ("b02", 6.6, .2, .45, 0, .5, .2, .22, .1, .1), ("b02", 8.4, .1, .35, 0, .35, .4, .5, .3, 0), ("b02", 9.2, 0, .12, 0, .1, .8, .9, .6, 0), ("b02", 12.8, 0, .1, 0, .06, .7, 1.05, 1., 0),
        ("b02", 15., 0, .25, 0, .05, .8, .5, .35, 0), ("b02", 17.8, .05, .4, 0, .08, .6, .15, .05, 0), ("b02", 19.2, .5, .5, 0, .2, .15, 0, 0, .1), ("b02", 20.7, .5, .6, 0, .3, 0, 0, 0, .2), ("b02", 22.4, .1, .85, .2, .1, 0, 0, 0, 0), ("b02", 23.4, .15, .7, .8, .06, 0, 0, 0, 0),
        ("b03", .85, .6, .1, 1.3, .1, 0, 0, 0, .1), ("b03", 2.4, .7, .1, 1.0, .1, 0, 0, 0, .2), ("b03", 5.2, .75, .1, .7, .12, 0, 0, 0, .2), ("b03", 7.2, .75, .1, .5, .1, 0, 0, 0, .2),
        ("b04", .3, .8, .1, .1, .1, 0, 0, 0, .2), ("b04", 1.6, .85, .1, .1, .1, 0, 0, 0, .3, .1), ("b04", 3.6, .5, .05, 0, .04, 0, 0, 0, .5, .9), ("b04", 5.8, .5, 0, 0, .02, 0, 0, 0, .5, 1.1), ("b04", 7.2, 1.0, 0, 0, 0, 0, 0, 0, .5, .8), ("b04", 8.4, .5, 0, 0, 0, 0, 0, 0, .4, .5), ("b04", 9.6, .12, 0, 0, 0, 0, 0, 0, .15, .1), ("b04", 10.5, .06, 0, 0, 0, 0, 0, 0, .05, 0),
        ("b05", .7, 0, .2, 0, .02, 0, 0, 0, 0), ("b05", 3.6, 0, .3, 0, .03, 0, 0, 0, 0), ("b06", .25, 0, .3, 0, .03, 0, 0, 0, 0), ("b06", 6.2, 0, .3, 0, .06, .03, 0, 0, 0), ("b07", 3.4, 0, .2, 0, .25, .3, 0, 0, 0), ("b07", 7.1, 0, .12, 0, 1.15, .35, .1, 0, 0)]


def shutter(s, rnd):
    """거울이 올라가고 막이 열렸다 닫히는 두 번의 쇳소리와 몸통의 울림"""
    SR = s.SR; n = int(.32 * SR); t = np.arange(n) / SR; out = np.zeros((n, 2))
    for at, v, f in ((0, 1., 1900), (.016, .5, 3300), (.082, .85, 1500), (.097, .45, 2700)):
        u = np.clip(t - at, 0, 1); on = t >= at; out += (rnd.normal(size=(n, 2)) * np.exp(-u * 320)[:, None] + (np.sin(2 * np.pi * f * u) * np.exp(-u * 210) * .7 + np.sin(2 * np.pi * 210 * u) * np.exp(-u * 60) * .55)[:, None]) * on[:, None] * v
    return s.level(s.band(out, 110, 8500), -19)


def build(path):
    s.LONG = LONG; s.N = N = int(LONG * s.SR); SR, A, B, load, add, band, level, bed = s.SR, s.A, s.B, s.load, s.add, s.band, s.level, s.bed
    X = np.arange(N) / SR; rnd = np.random.default_rng(5); S = A / "story"; at = [AT.of(k[0], k[1]) for k in KEYS]; assert at == sorted(at), at
    talk = bed(B / "bed_diners.ogg", 4)
    src = [level(bed(A / "weather/rain_heavy.ogg", 3), -21), level(band(bed(A / "weather/roof.ogg", 2), 60, 3000), -25), level(band(bed(A / "town10/beds/rain_umbrella.ogg", 6), 250), -18), level(band(talk, 150, 2200), -23), level(talk, -22), level(bed(B / "bed_wok.ogg", 1), -24), level(bed(B / "bed_boil.ogg", 5), -24), level(bed(A / "weather/trickle.ogg", 1), -26), level(band(bed(A / "weather/tin.ogg", 2), 180, 5200), -23)]
    m = sum(x * np.interp(X, at, [k[i + 2] if len(k) > i + 2 else 0 for k in KEYS])[:, None] for i, x in enumerate(src))

    def hit(p, name, t, gain, pan=0., lo=0, hi=2e4, long=None, db=-7):
        if name == "b02" and CUT < t < BACK: return      # 교차 편집이 들어간 자리
        x = load(p)
        if long: x = x[:int(long * SR)] * np.minimum(1, np.linspace(long / .05, 0, min(len(x), int(long * SR))))[:, None]
        if lo or hi < 2e4: x = band(x, lo, hi)
        add(m, x * 10 ** (db / 20) / (np.percentile(np.abs(x), 99.9) + 1e-6), AT.of(name, t), gain, pan)
    con = sorted((A / "town10/steps").glob("concrete_*.ogg"))[:12]; wet = sorted((A / "town10/steps").glob("wet_*.ogg"))[:8] or con; metal = sorted((A / "story").glob("step_metal_*.ogg")) or con; wood = sorted((A / "town10/steps").glob("wood_*.ogg"))[:8] or con
    for name, a, b, much, set_, many in (("b01", 0, 12.6, .24, con, 5), ("b02", 1.2, 8., .2, wet, 4), ("b02", 15.6, 18.4, .12, wood, 1), ("r04", 0, 2.9, .34, con, 2), ("r02", 0, 2.3, .4, wet, 1), ("r03", 0, 1.9, .32, wet, 1), ("r03", 1.95, 3.5, .34, metal, 1), ("r01", 0, 2.7, .3, metal, 1), ("r01", 0, 2.7, .1, con, 2), ("b03", .2, 5.2, .12, wet, 1)):
        for w in range(many):
            t, i, pan, beat = a + rnd.uniform(0, .5), w, rnd.uniform(-.6, .6), rnd.uniform(.5, .62)
            while t < b: hit(set_[i % len(set_)], name, t, much * rnd.uniform(.5, 1.), pan); t += beat * rnd.uniform(.94, 1.06); i += 1
    # 가게 줄을 지나며: 이발소, 책방의 책장
    hit(B / "page_1.ogg", "b01", 8.8, .3, .3); hit(B / "put_1.ogg", "b01", 10.8, .25, -.3)
    # 주방에서 2층으로
    for f, t, v, p in (("clank_1", 9.4, .45, .3), ("sizzle_1", 10.2, .5, .2), ("slurp_1", 11.1, .35, -.4), ("flick_2", 12.1, .5, 0), ("sizzle_2", 13.4, .4, .3), ("bowl_1", 15.4, .35, -.3), ("slurp_2", 16.8, .4, .3), ("put_1", 17.4, .3, .2), ("bowl_3", 18.1, .25, -.2)): hit(B / f"{f}.ogg", "b02", t, v, p)
    # 우산을 펴는 소리: 천이 한 번 펄럭이고 살이 걸린다
    hit(A / "story/cloth_9.ogg", "r03", .45, .55, .1); hit(A / "story/cloth_5.ogg", "r03", .85, .8, .1, lo=120); hit(B / "tick_0.ogg", "r03", 1.18, .5, .1, lo=500)
    hit(A / "story/cloth_soft_3.ogg", "b03", 3.2, .3, -.2)      # 폰을 드는 옷깃
    click = shutter(s, rnd)
    # 찰칵에 모든 소리가 뚝 끊기고, 사진 속에서 멀리부터 먹먹하게 돌아와 열린다
    a, z = AT["b03"] + 5.3, AT["b04"] + .9; g = np.interp(X, [0, a - .01, a + .02, z - .1, z + .9, LONG], [1, 1, 0, 0, 1, 1])[:, None]; far = np.interp(X, [0, z - .1, z, z + 1.8, z + 2.8, LONG], [0, 0, 1, 1, 0, 0])[:, None]
    lo, hi = int((z - .2) * SR), int((z + 3) * SR); dull = np.zeros_like(m); dull[lo:hi] = band(m[lo:hi], 60, 620) * 1.5; m = (m * (1 - far) + dull * far) * g
    add(m, s.hall(np.concatenate([click, np.zeros((int(1.4 * SR), 2))]), 1.1, .5, 2600), a, 1.); hit(B / "tick_1.ogg", "b03", 6.15, .16, 0, lo=900)      # 화면이 켜지는 작은 소리
    # 느린 비 속 동상: 가까운 물방울은 하나씩 들리고 낮게 늘어진다
    lo, hi = int((AT["b04"] + 3.2) * SR), int((AT["b04"] + 10.6) * SR); x = m[lo:hi].copy(); w = np.clip(np.minimum(np.linspace(0, 6, len(x)), np.linspace(8, 0, len(x))), 0, 1)[:, None]; i = np.arange(len(x)) * .62; j = i.astype(int); f = (i - j)[:, None]; slow = x[j] * (1 - f) + x[np.minimum(j + 1, len(x) - 1)] * f; m[lo:hi] = x * (1 - w * .55) + slow * w * .75
    drops = sorted((A / "story").glob("drip_*.ogg")); t = 3.4
    while t < 9.4: k = rnd.integers(0, len(drops)); hit(drops[k], "b04", t, rnd.uniform(.12, .34), rnd.uniform(-.7, .7), lo=300); t += rnd.uniform(.14, .42)
    n = int(1.6 * SR); gust = band(rnd.normal(size=(n, 2)), 90, 1100) * np.hanning(n)[:, None]; add(m, level(gust, -27), AT["b04"] + 6.4, .6, .3)      # 등 뒤로 몰아치는 바람
    # 한 방울이 떨어지고, 같은 찰칵으로 사진관
    flash = AT["b05"] + .6; m *= np.interp(X, [0, flash - .75, flash - .12, flash, flash + .6, LONG], [1, 1, .15, .3, 1, 1])[:, None]
    hit(drops[0], "b04", 10.42, .9, 0); add(m, click, flash, 1.25)
    w = band(rnd.normal(size=(int(.5 * SR), 2)), 60, 900); t = np.arange(len(w)) / SR; add(m, level(w * np.exp(-t * 16)[:, None], -22), flash, 1.1)      # 플래시가 터지는 낮은 숨
    n = int(1.7 * SR); t = np.arange(n) / SR; whine = np.sin(2 * np.pi * np.cumsum(2600 + 2400 * (1 - np.exp(-t * 1.6))) / SR) * np.minimum(1, t / .2) * np.clip((1.7 - t) / .5, 0, 1); add(m, level(np.stack([whine, whine], 1), -46), flash + .7, 1.)      # 다시 차오르는 플래시
    hit(A / "story/laugh_3.ogg", "b05", 1.7, .22, -.2, lo=250, hi=4000)
    # 줄에 걸린 사진: 다가가는 사진의 소리가 커졌다 작아진다
    hit(B / "sizzle_0.ogg", "b06", 1., .5, -.5, long=1.4); hit(S / "knife_2.ogg", "b06", 2.0, .4, .2); n = int(2.2 * SR); dust = np.zeros((n, 2)); k = rnd.integers(0, n - 60, 60); dust[k] = (rnd.random((60, 1)) ** 3 + .1) * np.sign(rnd.normal(size=(60, 1))); add(m, (band(dust, 700, 7000) * 5 + band(rnd.normal(size=(n, 2)), 400, 5000) * .006) * np.hanning(n)[:, None], AT["b06"] + 2.3, .5)
    hit(S / "wood_knock_2.ogg", "b06", 3.9, .35, .1); hit(S / "wood_knock_2.ogg", "b06", 4.5, .28, .1)
    for t in (3.3, 3.52, 4.1, 4.34, 4.46, 5.1): hit(B / f"tick_{int(t * 100) % 2}.ogg", "b07", t, .22, .1, lo=300)      # 손잡이를 꺾는 소리
    # 화면 속 작은 스피커에서 나던 소리가 화면으로 들어가며 열린다
    thin = band(m, 380, 2600) * 1.5; k = np.interp(X, [0, LONG - 2.3, LONG - 1.4, LONG - .35, LONG], [0, 0, 1, .7, 0])[:, None]; m = m * (1 - k) + thin * k
    quiet = np.convolve((m ** 2).mean(1)[::480], np.ones(60) / 60, "same") ** .5 + 1e-6; m *= np.interp(np.arange(N), np.arange(len(quiet)) * 480, (np.median(quiet) / quiet) ** .28)[:, None]
    x = m * s.ramp((0, .6), (.08, 1), (LONG - .08, 1), (LONG, .6)); x *= .1 / np.sqrt((x ** 2).mean()); out = np.where(np.abs(x) > .35, np.sign(x) * (.35 + .3 * np.tanh((np.abs(x) - .35) / .3)), x); s.save(out, path)
    print("%.1f초" % LONG, " ".join("%d:%.0f" % (t, 20 * np.log10(np.sqrt((out[t * SR:(t + 2) * SR] ** 2).mean()) + 1e-9)) for t in range(0, int(LONG) - 1, 2)))


if __name__ == "__main__": build(sys.argv[1])
