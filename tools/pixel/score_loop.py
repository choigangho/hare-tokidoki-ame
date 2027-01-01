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
KEYS = [("b01", 0, 0, .12, 0, 1.4, .35, .1, 0, 0), ("b01", 6.2, 0, .15, 0, 1.3, .35, .1, 0, 0), ("b01", 12.2, .0, .2, 0, 1., .4, .1, 0, 0), ("b01", 14.2, 0, .5, 0, .16, .08, 0, 0, 0), ("b01", 16.2, 0, .4, 0, .12, .05, 0, 0, 0), ("b01", 17.9, .12, .3, 0, .25, 0, 0, 0, 0),
        ("b02", .9, 1., .3, .3, .25, 0, 0, 0, 0), ("b02", 2.2, .95, .35, .5, .35, 0, 0, 0, .2), ("b02", 3.8, .4, .5, 0, .6, .05, .05, 0, .3), ("b02", 4.05, .4, .5, 0, .6, .05, .05, 0, .3), ("r04", .05, .5, .4, 0, .5, .05, 0, 0, .5), ("r04", 2.85, .6, .35, 0, .4, 0, 0, 0, .6), ("r02", .05, .5, .4, 0, .3, 0, 0, 0, 1.), ("r02", 2.25, .6, .4, 0, .3, 0, 0, 0, 1.), ("r03", .05, .75, .3, 0, .3, 0, 0, 0, .6), ("r03", .6, .75, .3, .1, .25, 0, 0, 0, .6), ("r03", 1.5, .85, .2, 1.0, .15, 0, 0, 0, .5), ("r03", 3.45, .9, .15, 1.3, .1, 0, 0, 0, .4), ("r01", .05, 1.2, .2, .8, .15, 0, 0, 0, .5), ("r01", 2.65, 1.15, .25, .7, .3, 0, 0, 0, .4), ("b22", 4.95, .25, .45, 0, .6, .12, .12, 0, .1),
        ("b02", 6.6, .2, .45, 0, .5, .2, .22, .1, .1), ("b02", 8.4, .1, .35, 0, .35, .4, .5, .3, 0), ("b02", 9.2, 0, .12, 0, .1, .8, .9, .6, 0), ("b02", 12.8, 0, .1, 0, .06, .7, 1.05, 1., 0),
        ("b02", 15., 0, .25, 0, .05, .8, .5, .35, 0), ("b02", 17.8, .05, .4, 0, .08, .6, .15, .05, 0), ("b02", 19.2, .5, .5, 0, .2, .15, 0, 0, .1), ("b02", 20.7, .5, .6, 0, .3, 0, 0, 0, .2), ("b02", 22.4, .1, .85, .2, .1, 0, 0, 0, 0), ("b02", 23.4, .15, .7, .8, .06, 0, 0, 0, 0),
        ("b03", .85, .6, .1, 1.3, .1, 0, 0, 0, .1), ("b03", 2.4, .7, .1, 1.0, .1, 0, 0, 0, .2), ("b03", 5.2, .75, .1, .7, .12, 0, 0, 0, .2), ("b03", 7.2, .75, .1, .5, .1, 0, 0, 0, .2),
        ("b04", .3, .8, .1, .1, .1, 0, 0, 0, .2), ("b04", 1.6, .85, .1, .1, .1, 0, 0, 0, .3, .1), ("b04", 3.6, .5, .05, 0, .04, 0, 0, 0, .5, .9), ("b04", 5.8, .5, 0, 0, .02, 0, 0, 0, .5, 1.1), ("b04", 7.2, 1.0, 0, 0, 0, 0, 0, 0, .5, .8), ("b04", 8.4, .5, 0, 0, 0, 0, 0, 0, .4, .5), ("b04", 9.6, .12, 0, 0, 0, 0, 0, 0, .15, .1), ("b04", 10.5, .06, 0, 0, 0, 0, 0, 0, .05, 0),
        ("b05", .7, 0, .2, 0, .02, 0, 0, 0, 0), ("b05", 3.1, 0, .3, 0, .03, 0, 0, 0, 0), ("b06", .25, 0, .3, 0, .03, 0, 0, 0, 0), ("b06", 6.2, 0, .3, 0, .06, .03, 0, 0, 0), ("b07", 3.4, 0, .2, 0, .25, .3, 0, 0, 0), ("b07", 7.1, 0, .12, 0, 1.4, .35, .1, 0, 0)]

LEAD = .28
SPACE = [(0, 13., "street"), (13., 18.4, "small"), (18.4, 31., "street"), (35.6, 50., "small"), (50., 53., "street"), (70.1, 79.6, "small"), (79.6, 999, "small")]      # 시각마다의 울림. 비 내리는 한데는 없음
ROOMS = dict(street=(2.1, 3800, .34), small=(.55, 5200, .3))      # 울림의 길이, 높은 소리의 끝, 섞는 양


def crowd(tape, wide, band, level, B):
    """웅성거림 세 겹: 가까운 사람들(교토 시장과 나라의 식당), 멀리 부르는 소리(우에노 어시장, 오사카 거리), 가게 안 손님(나라의 식당)"""
    n1, n2 = B / "bed_nara_1.ogg", B / "bed_nara_2.ogg"; kyoto = wide(tape(B / "bed_kyoto.ogg", .5), tape(B / "bed_kyoto.ogg", 7.3), .9)
    near = level(level(kyoto, -25) + level(tape(n1, 6, 120, 5200), -25) + level(tape(B / "bed_osaka.ogg", 20), -33), -23); far = level(level(tape(B / "bed_ueno.ogg", 9, 200, 2000), -31) + level(tape(n2, 30, 160, 1800), -26) + level(band(kyoto, 150, 1600), -28), -24)
    return near, far, level(tape(n2, 2) + tape(n1, 31) * [.5, .5], -22)


def shutter(s, rnd):
    """거울이 올라가고 막이 열렸다 닫히는 두 번의 쇳소리와 몸통의 울림"""
    SR = s.SR; n = int(.32 * SR); t = np.arange(n) / SR; out = np.zeros((n, 2))
    for at, v, f in ((0, 1., 1900), (.016, .5, 3300), (.082, .85, 1500), (.097, .45, 2700)):
        u = np.clip(t - at, 0, 1); on = t >= at; out += (rnd.normal(size=(n, 2)) * np.exp(-u * 320)[:, None] + (np.sin(2 * np.pi * f * u) * np.exp(-u * 210) * .7 + np.sin(2 * np.pi * 210 * u) * np.exp(-u * 60) * .55)[:, None]) * on[:, None] * v
    return s.level(s.band(out, 110, 8500), -19)


def build(path):
    s.LONG = LONG; s.N = N = int(LONG * s.SR); SR, A, B, load, add, band, level, bed = s.SR, s.A, s.B, s.load, s.add, s.band, s.level, s.bed
    X = np.arange(N) / SR; rnd = np.random.default_rng(5); S = A / "story"; at = [AT.of(k[0], k[1]) for k in KEYS]; assert at == sorted(at), at
    def ring(x, lap=1.2):      # 끝이 처음과 이어지게 겹친 바탕(x 는 lap 만큼 더 길다)
        k = int(lap * SR); w = np.linspace(0, 1, k)[:, None]; y = x[:N].copy(); y[:k] = x[:k] * w ** .5 + x[N:N + k] * (1 - w) ** .5; return y
    def tape(p, start, lo=0, hi=2e4, mono=False, lap=1.2):      # 녹음 한 벌. 짧으면 겹쳐 이어 붙여 되풀이되는 이음새를 숨긴다
        x = load(p); x = x[:, :1].repeat(2, 1) if mono else x; k = int(1.5 * SR); need = N + int(lap * SR); w = np.linspace(0, 1, k)[:, None]; out = np.zeros((need + len(x), 2)); i = 0; j = int(start * SR) % max(1, len(x) - 3 * k)
        while i < need:
            y = x[j:].copy(); y[:k] *= w ** .5 if i else 1; y[-k:] *= (1 - w) ** .5; out[i:i + len(y)] += y; i += len(y) - k; j = 0
        x = ring(out[:need], lap); return band(x, lo, hi) if lo or hi < 2e4 else x
    def wide(a, b, by=.82): return a * [1, 1 - by] + b * [1 - by, 1]      # 서로 다른 대목을 왼쪽과 오른쪽에 벌려 놓는다
    def room(x, long, hi, seed):      # 울림만. 끝의 꼬리는 처음으로 돌아간다
        n = int(long * SR); t = np.arange(n) / SR; ir = np.random.default_rng(seed).normal(size=(n, 2)) * np.exp(-t * 6.9 / long)[:, None] * np.minimum(1, t / .009)[:, None]; ir = band(ir, 160, hi); ir /= np.sqrt((ir ** 2).sum(0)); return np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(ir, N, axis=0), N, axis=0)
    near, far, inside = crowd(tape, wide, band, level, B); far = level(room(far, 2.6, 2400, 3) + far * .25, -23)
    talk = level(near * .8 + level(far, -24), -23)
    roof = level(band(tape(A / "weather/roof.ogg", 2), 60, 3000), -26) + level(band(wide(tape(A / "weather/canopy.ogg", 1), tape(A / "weather/canopy.ogg", 9)), 90, 5200), -30) + level(tape(A / "weather/drops.ogg", 3, 200, 7000), -36)      # 지붕 전체의 낮은 울림, 가까운 천막, 굵은 방울
    sky = level(tape(A / "weather/rain_heavy.ogg", 3), -21.5) + level(wide(tape(A / "weather/leaves.ogg", 2), tape(A / "weather/tile.ogg", 4)), -31)
    src = [sky, roof, level(band(tape(A / "town10/beds/rain_umbrella.ogg", 6), 250), -18), talk, inside, level(wide(tape(B / "bed_wok.ogg", 1), tape(B / "bed_wok.ogg", 7), .5), -24), level(wide(tape(B / "bed_boil.ogg", 5), tape(B / "bed_boil.ogg", 11), .5), -24), level(tape(A / "weather/trickle.ogg", 1), -26) + level(tape(A / "weather/spout.ogg", 2, 120, 6000), -31), level(band(tape(A / "weather/tin.ogg", 2), 180, 5200), -23)]
    # 소리가 그림보다 조금 먼저 바뀐다(LEAD). 우산 비만은 우산이 펴지는 때를 지킨다
    m = sum(x * np.interp(X + (0 if i == 2 else LEAD), at, [k[i + 2] if len(k) > i + 2 else 0 for k in KEYS])[:, None] for i, x in enumerate(src))
    bus = {k: np.zeros((N, 2)) for k in ROOMS}
    def put(x, t, gain, pan=0., where=None):      # 절대 시각(초)에 놓고, 그 자리의 울림으로도 보낸다
        i = np.arange(len(x)) + int(t * SR); y = x * gain * np.array([min(1, 1 - pan), min(1, 1 + pan)]); np.add.at(m, i % N, y)
        where = where or next((q[2] for q in SPACE if q[0] <= t < q[1]), None)
        if where: np.add.at(bus[where], i % N, y)
    def peak(x, db=-7): return x * 10 ** (db / 20) / (np.percentile(np.abs(x), 99.9) + 1e-6)

    def hit(p, name, t, gain, pan=0., lo=0, hi=2e4, long=None, db=-7):
        if name == "b02" and CUT < t < BACK: return      # 교차 편집이 들어간 자리
        x = load(p)
        if long: x = x[:int(long * SR)] * np.minimum(1, np.linspace(long / .05, 0, min(len(x), int(long * SR))))[:, None]
        if lo or hi < 2e4: x = band(x, lo, hi)
        put(peak(x, db), AT.of(name, t), gain, pan)
    con = sorted((A / "town10/steps").glob("concrete_*.ogg"))[:12]; wet = sorted((A / "town10/steps").glob("wet_*.ogg"))[:8] or con; metal = sorted((A / "story").glob("step_metal_*.ogg")) or con; wood = sorted((A / "town10/steps").glob("wood_*.ogg"))[:8] or con
    # 발소리: 한 걸음 0.56~0.66초. 한 사람은 제 걸음을 지키고, 걷는 쪽으로 좌우가 옮겨 가며, 멀수록 작고 둔하다
    for name, a, b, much, set_, many, beat in (("b01", 0, 12.4, .30, con, 3, 0), ("b02", 1.2, 8., .22, wet, 2, 0), ("b02", 15.6, 18.4, .12, wood, 1, .6), ("r04", 0, 2.9, .34, con, 2, 0), ("r02", 0, 2.3, .4, wet, 1, .6), ("r03", 0, 1.9, .32, wet, 1, .58), ("r03", 2.0, 3.5, .32, metal, 1, .62), ("r01", 0, 2.7, .28, metal, 1, .62), ("b03", .2, 5.2, .12, wet, 1, .64)):
        for w in range(many):
            e = (beat or (.57, .645, .605)[w % 3]); t = a + (w + .35) * e / many; p0 = (-.55, .6, .1)[w % 3]; p1 = -p0 if many > 1 else .1; i = int(rnd.integers(len(set_))); air = (1., .6, .4)[w % 3]
            while t < b: k = (t - a) / (b - a); i = (i + int(rnd.integers(1, len(set_)))) % len(set_); hit(set_[i], name, t, much * air * rnd.uniform(.75, 1.), p0 + (p1 - p0) * k if many > 1 else p0 * .2, 0, (2e4, 4200, 2600)[w % 3]); t += e * rnd.uniform(.975, 1.025)
    # 가게 줄을 지난다: 벽이 걷히는 가게가 왼쪽에서 다가와 가운데서 가장 크고 오른쪽으로 물러난다. mid 는 화면 가운데에 오는 때
    def passing(mid, half, times, gain, where="small", **kw):
        for t, p in times:
            d = (t - mid) / half
            if abs(d) < 1.6: x = load(p) if hasattr(p, "suffix") else p(); x = band(x, kw.get("lo", 0), kw.get("hi", 2e4)); x = x[:int(kw["long"] * SR)] * np.linspace(1, 0, min(len(x), int(kw["long"] * SR)))[:, None] ** .5 if "long" in kw else x; put(peak(x), t, gain * np.exp(-d * d * 1.3), float(np.clip(d * .7, -.8, .8)), where)
    import score_shops as shop
    hiss = np.zeros((int(3. * SR), 2)); k = rnd.integers(0, len(hiss) - 60, 90); hiss[k] = (rnd.random((90, 1)) ** 3 + .1) * np.sign(rnd.normal(size=(90, 1))); hiss = band(hiss, 700, 7000) * 5 + band(rnd.normal(size=hiss.shape), 300, 5000) * .008; hiss *= np.hanning(len(hiss))[:, None]      # 레코드 바늘
    put(peak(hiss, -15), 5.9, .8, .15, "small")
    passing(8.6, 1.2, [(7.7, B / "page_1.ogg"), (8.35, B / "pull_0.ogg"), (8.75, B / "page_3.ogg"), (9.3, B / "shut_1.ogg")], .5)
    passing(9.9, 1.1, [(9.0, shop.snip), (9.32, shop.snip), (9.64, shop.snip), (10.25, shop.snip), (10.55, shop.snip), (10.85, shop.snip)], .5); passing(9.9, 1.3, [(9.85, shop.stone), (10.95, shop.stone)], .75, hi=5000)
    passing(11.1, 1.2, [(10.5, B / "pull_1.ogg"), (11.3, B / "pull_2.ogg"), (11.75, S / "wood_knock_1.ogg")], .7, long=.6)
    passing(12.8, 1.5, [(12.15, B / "put_1.ogg"), (12.95, B / "put_0.ogg"), (13.6, S / "creak_0.ogg")], .55)
    # 장난감 가게 2층: 조용한 다락. 전구가 낮게 울고, 아래 시장은 마룻바닥 너머로 먹먹하고, 모형 속에서 진짜 비가 자라난다
    rise = lambda *q: np.interp(X, *zip(*q))[:, None]
    m += level(band(far, 60, 420), -27) * rise((0, 0), (12.6, 0), (14, 1), (17, .9), (18.6, 0)) + level(tape(S / "bed_room.ogg", 2, 90), -36) * rise((0, 0), (12.6, 0), (13.6, 1), (17.4, 1), (18.6, 0))
    hum = (np.sin(2 * np.pi * 120 * X) + .4 * np.sin(2 * np.pi * 240 * X) + .15 * np.sin(2 * np.pi * 360 * X))[:, None].repeat(2, 1); m += level(hum, -43) * rise((0, 0), (13, 0), (14.4, 1), (16.6, .8), (18, 0))
    put(peak(load(S / "creak_2.ogg")), 14.9, .2, .5, "small"); put(peak(shop.stone()), 15.7, .16, .35, "small")
    m += level(band(sky, 900, 9000), -31) * rise((0, 0), (15.4, 0), (17.2, .8), (18.4, 1), (19.2, 0))
    # 새는 비: 육교 밑의 굵은 물방울과 물줄기
    wetdrop = sorted((A / "story").glob("drip_*.ogg")); t = AT["r04"] - .35
    while t < AT["r02"] + 2.2: put(peak(load(wetdrop[int(rnd.integers(len(wetdrop)))])), t, rnd.uniform(.14, .34), rnd.uniform(-.25, .6), "street"); t += rnd.uniform(.16, .4)
    # 주방에서 2층으로
    for f, t, v, p in (("clank_1", 9.4, .45, .3), ("sizzle_1", 10.2, .5, .2), ("slurp_1", 11.1, .35, -.4), ("flick_2", 12.1, .5, 0), ("sizzle_2", 13.4, .4, .3), ("bowl_1", 15.4, .35, -.3), ("slurp_2", 16.8, .4, .3), ("put_1", 17.4, .3, .2), ("bowl_3", 18.1, .25, -.2)): hit(B / f"{f}.ogg", "b02", t, v, p)
    # 우산을 펴는 소리: 천이 한 번 펄럭이고 살이 걸린다
    hit(A / "story/cloth_9.ogg", "r03", .45, .55, .1); hit(A / "story/cloth_5.ogg", "r03", .85, .8, .1, lo=120); hit(B / "tick_0.ogg", "r03", 1.18, .5, .1, lo=500)
    hit(A / "story/cloth_soft_3.ogg", "b03", 3.2, .3, -.2)      # 폰을 드는 옷깃
    click = shutter(s, rnd)
    # 찰칵에 모든 소리가 뚝 끊기고, 사진 속에서 멀리부터 먹먹하게 돌아와 열린다
    a, z = AT["b03"] + 5.3, AT["b04"] + .9; g = np.interp(X, [0, a - .01, a + .02, z - .1, z + .9, LONG], [1, 1, 0, 0, 1, 1])[:, None]; away = np.interp(X, [0, z - .1, z, z + 1.8, z + 2.8, LONG], [0, 0, 1, 1, 0, 0])[:, None]
    lo, hi = int((z - .2) * SR), int((z + 3) * SR); dull = np.zeros_like(m); dull[lo:hi] = band(m[lo:hi], 60, 620) * 1.5; m = (m * (1 - away) + dull * away) * g; mute = g
    add(m, s.hall(np.concatenate([click, np.zeros((int(1.4 * SR), 2))]), 1.1, .5, 2600), a, 1.); hit(B / "tick_1.ogg", "b03", 6.15, .16, 0, lo=900)      # 화면이 켜지는 작은 소리
    # 느린 비 속 동상: 가까운 물방울은 하나씩 들리고 낮게 늘어진다
    lo, hi = int((AT["b04"] + 3.2) * SR), int((AT["b04"] + 10.6) * SR); x = m[lo:hi].copy(); w = np.clip(np.minimum(np.linspace(0, 6, len(x)), np.linspace(8, 0, len(x))), 0, 1)[:, None]; i = np.arange(len(x)) * .62; j = i.astype(int); f = (i - j)[:, None]; slow = x[j] * (1 - f) + x[np.minimum(j + 1, len(x) - 1)] * f; m[lo:hi] = x * (1 - w * .55) + slow * w * .75
    drops = sorted((A / "story").glob("drip_*.ogg")); t = 3.4
    while t < 9.4: k = rnd.integers(0, len(drops)); hit(drops[k], "b04", t, rnd.uniform(.12, .34), rnd.uniform(-.7, .7), lo=300); t += rnd.uniform(.14, .42)
    n = int(1.6 * SR); gust = band(rnd.normal(size=(n, 2)), 90, 1100) * np.hanning(n)[:, None]; add(m, level(gust, -27), AT["b04"] + 6.4, .6, .3)      # 등 뒤로 몰아치는 바람
    # 빗소리가 잦아들고, 같은 찰칵으로 사진관
    flash = AT["b05"] + .6; m *= np.interp(X, [0, flash - .75, flash - .12, flash, flash + .6, LONG], [1, 1, .15, .3, 1, 1])[:, None]
    add(m, click, flash, 1.25)
    w = band(rnd.normal(size=(int(.5 * SR), 2)), 60, 900); t = np.arange(len(w)) / SR; add(m, level(w * np.exp(-t * 16)[:, None], -22), flash, 1.1)      # 플래시가 터지는 낮은 숨
    n = int(1.7 * SR); t = np.arange(n) / SR; whine = np.sin(2 * np.pi * np.cumsum(2600 + 2400 * (1 - np.exp(-t * 1.6))) / SR) * np.minimum(1, t / .2) * np.clip((1.7 - t) / .5, 0, 1); add(m, level(np.stack([whine, whine], 1), -46), flash + .7, 1.)      # 다시 차오르는 플래시
    # 줄에 걸린 사진: 다가가는 사진의 소리가 커졌다 작아진다
    def photo(x, mid, half, db):      # 사진 한 장이 왼쪽으로 지나가는 동안만 그 안의 소리가 열린다
        d = (X - mid) / half; p = np.clip(-d * .6, -.8, .8); return level(x, db) * (np.exp(-d * d * 1.6) * (abs(d) < 2.4))[:, None] * np.stack([np.minimum(1, 1 - p), np.minimum(1, 1 + p)], 1)
    m += photo(sky + src[2], 74.5, .85, -24) + photo(inside + src[5] + src[6] * .7, 76.0, .8, -23) + photo(level(src[5], -28) + band(near, 300, 2400), 78.9, .7, -27); m += level(tape(S / "bed_room.ogg", 4, 90), -38) * rise((0, 0), (70.3, 0), (70.8, 1), (79.2, 1), (79.9, 0))
    put(peak(load(B / "sizzle_0.ogg")[:int(1.3 * SR)]), 75.7, .5, .1, "small"); put(peak(load(B / "bowl_1.ogg")), 76.35, .3, -.1, "small"); put(peak(hiss, -13), 75.9, .9, 0, "small")
    for t, q in ((73.1, .22), (74.9, .2), (76.7, .2), (78.3, .2)): put(peak(load(A / "story/cloth_soft_1.ogg")), t, q, .2, "small")
    put(peak(load(S / "wood_knock_2.ogg")), 78.3, .24, .2, "small"); put(peak(load(B / "tick_0.ogg")), 78.75, .24, .1, "small")
    for t in (3.3, 3.52, 4.1, 4.34, 4.46, 5.1): hit(B / f"tick_{int(t * 100) % 2}.ogg", "b07", t, .22, .1, lo=300)      # 손잡이를 꺾는 소리
    for k, (long, hi, wet) in ROOMS.items(): m += room(bus[k], long, hi, len(k)) * wet * mute
    # 화면 속 작은 스피커에서 나던 소리가 화면으로 들어가며 열린다
    thin = band(m, 380, 2600) * 1.5; k = np.interp(X, [0, LONG - 2.3, LONG - 1.4, LONG - .45, LONG], [0, 0, 1, .7, 0])[:, None]; m = m * (1 - k) + thin * k
    quiet = np.convolve((m ** 2).mean(1)[::480], np.ones(60) / 60, "same") ** .5 + 1e-6; m *= np.interp(np.arange(N), np.arange(len(quiet)) * 480, (np.median(quiet) / quiet) ** .28)[:, None]
    x = m; x *= .1 / np.sqrt((x ** 2).mean()); out = np.where(np.abs(x) > .35, np.sign(x) * (.35 + .3 * np.tanh((np.abs(x) - .35) / .3)), x); s.save(out, path)
    print("%.1f초" % LONG, " ".join("%d:%.0f" % (t, 20 * np.log10(np.sqrt((out[t * SR:(t + 2) * SR] ** 2).mean()) + 1e-9)) for t in range(0, int(LONG) - 1, 2)))


if __name__ == "__main__": build(sys.argv[1])
