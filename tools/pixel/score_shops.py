"""다른 가게 세 편의 소리. 음악 없이 그 자리에서 나는 소리만.   python3 tools/pixel/score_shops.py side|hand|glow 나올.wav
세 편 모두 시장 전경으로 시작하므로 그 대목은 최종본의 소리를 그대로 쓴다: 먼저 python3 tools/pixel/score_loop.py /tmp/market.wav
side 는 소리를 거리의 제자리에 두고 카메라가 지나가며 듣는다(가까우면 크고, 지나가면 반대쪽 귀로). hand 는 손의 때(HIT)에 맞춘다. glow 는 가게마다 작은 소리 하나를 오래 듣는다"""
import json, sys
from pathlib import Path
import numpy as np
import score as s
SR, A, B = s.SR, s.A, s.B; S = A / "story"; T = A / "town10"; MARKET = Path("/tmp/market.wav"); V = json.loads((Path(__file__).resolve().parents[2] / "game/pixel/edit_shops.json").read_text())
rnd = np.random.default_rng(12); one = lambda *g: [p for q in g for p in sorted(q[0].glob(q[1]))]
COOK = one((B, "sizzle_*.ogg")); BOWL = one((B, "bowl_*.ogg")); KNIFE = one((S, "knife_*.ogg")); WOOD = one((S, "wood_knock_*.ogg")); DRIP = one((S, "drip_*.ogg")); PAGE = one((B, "page_*.ogg")); PULL = one((B, "pull_*.ogg")); SHUT = one((B, "shut_*.ogg")); PUT = one((B, "put_*.ogg")); CLANK = one((B, "clank_*.ogg")); TICK = one((B, "tick_*.ogg")); CLOTH = one((S, "cloth_soft_*.ogg")); STEP = one((T / "steps", "concrete_*.ogg")) or one((S, "step_concrete_*.ogg"))


def norm(x, db=-9): return x * 10 ** (db / 20) / (np.percentile(np.abs(x), 99.9) + 1e-6)
def cut_(x, long): n = int(long * SR); return x[:n] * np.minimum(1, np.linspace(long / .06, 0, min(n, len(x))))[:, None]
def ball(f=2150, v=1.):      # 당구공 둘이 부딪는 단단한 한 점
    t = np.arange(int(.09 * SR)) / SR; y = (np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * f * 1.62 * t)) * np.exp(-t * 95) + rnd.normal(size=len(t)) * np.exp(-t * 900) * .7; return np.repeat(y[:, None], 2, 1) * v
def stone():      # 나무판에 놓는 바둑돌
    t = np.arange(int(.16 * SR)) / SR; y = np.sin(2 * np.pi * 1180 * t) * np.exp(-t * 70) + .8 * np.sin(2 * np.pi * 420 * t) * np.exp(-t * 48) + rnd.normal(size=len(t)) * np.exp(-t * 700) * .5; return np.repeat(y[:, None], 2, 1)
def snip():      # 가위: 날이 스치다 닫힌다
    n = int(.13 * SR); t = np.arange(n) / SR; x = rnd.normal(size=(n, 2)); return s.band(x * (np.clip(t / .055, 0, 1) ** 2 * (t < .06) * .5 + (t >= .06) * np.exp(-(t - .06) * 90))[:, None], 2600, 11000)
def press():      # 판이 닫히는 무거운 쇳소리
    t = np.arange(int(.5 * SR)) / SR; y = np.sin(2 * np.pi * 74 * t) * np.exp(-t * 17) * 1.1 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 26) * .5; x = np.repeat(y[:, None], 2, 1) + s.band(rnd.normal(size=(len(t), 2)) * (np.exp(-t * 85) + .35 * np.exp(-np.abs(t - .07) * 160))[:, None], 500, 5200) * .8; return x
def pour(long):      # 술이 잔에 차며 소리가 높아진다
    n = int(long * SR); t = np.arange(n) / SR; x = rnd.normal(size=(n, 2)); out = np.zeros((n, 2)); f = 500 + 900 * t / long; bub = np.sin(2 * np.pi * np.cumsum(f * (1 + .25 * np.repeat(rnd.normal(size=n // 400 + 1), 400)[:n])) / SR) * np.repeat(rnd.random(n // 700 + 1) ** 2, 700)[:n]; out = s.band(x, 700, 5200) * .25 + s.band(np.repeat(bub[:, None], 2, 1), 250, 3500); return out * np.clip(np.minimum(t / .12, (long - t) / .2), 0, 1)[:, None]


class Mix:
    def __init__(self, long): s.LONG = self.long = long; s.N = self.n = int(long * SR); self.m = np.zeros((self.n, 2)); self.x = np.arange(self.n) / SR
    def bed(self, p, db, keys, lo=0, hi=2e4, start=0., pan=None):
        x = s.bed(p, start); x = s.band(x, lo, hi) if lo or hi < 2e4 else x; g = np.interp(self.x, *zip(*keys))[:, None]
        if pan is not None: q = np.interp(self.x, *zip(*pan)); g = g * np.stack([np.minimum(1, 1 - q), np.minimum(1, 1 + q)], 1)
        self.m += s.level(x, db) * g
    def crowd(self, db, keys, hi=5200):      # 현지 녹음으로 된 시장의 웅성거림
        g = np.interp(self.x, *zip(*keys))[:, None]; take = lambda n, at: s.bed(B / f"{n}.ogg", at); x = s.level(take("bed_kyoto", 2) * [1, .15] + take("bed_kyoto", 8) * [.15, 1], -25) + s.level(take("bed_nara_1", 9), -25) + s.level(take("bed_ueno", 20), -33); self.m += s.level(s.band(x, 110, hi), db) * g
    def market(self, t0, t1, long, db=-20., lead=.5, tail=.7):
        """최종본의 첫 대목(t0 초부터 long 초)을 t1 초에 놓는다. 앞뒤로 스며들고, 끝을 넘으면 처음으로 이어진다"""
        x = s.load(MARKET); n = int((long + lead + tail) * SR); i = (np.arange(n) + int((t0 - lead) * SR)) % len(x); y = s.level(x[i], db); u = np.arange(n) / SR; y = y * np.minimum(1, np.minimum(u / lead, (long + lead + tail - u) / tail))[:, None] ** .7; np.add.at(self.m, (np.arange(n) + int((t1 - lead) * SR)) % self.n, y)
    def hit(self, x, t, gain, pan=0., lo=0, hi=2e4, long=None):
        x = s.load(x) if isinstance(x, Path) else x; x = cut_(x, long) if long else x; x = s.band(x, lo, hi) if lo or hi < 2e4 else x; t %= self.long; x = norm(x) * gain * np.array([min(1, 1 - pan), min(1, 1 + pan)]); i = int(t * SR); j = np.arange(len(x)) + i; np.add.at(self.m, j % self.n, x)      # 끝을 넘으면 처음으로 이어진다
    def out(self, path, rms=.085, even=.22):
        m = self.m      # 끝과 처음은 시장 전경의 소리가 이어 준다(market)
        q = np.convolve((m ** 2).mean(1)[::480], np.ones(90) / 90, "same") ** .5 + 1e-6; m = m * np.interp(np.arange(len(m)), np.arange(len(q)) * 480, (np.median(q) / q) ** even)[:, None]
        x = m * rms / np.sqrt((m ** 2).mean()); x = np.where(np.abs(x) > .4, np.sign(x) * (.4 + .4 * np.tanh((np.abs(x) - .4) / .4)), x); s.save(x, path); print("%.2f초" % self.long, " ".join("%.0f" % (20 * np.log10(np.sqrt((x[i * SR:(i + 2) * SR] ** 2).mean()) + 1e-9)) for i in range(0, int(self.long) - 1, 2)))


def side(path):
    from shops_cut import PAN_SIDE
    c, b, a = PAN_SIDE / 30, V["shoot"]["sideN4"], V["shoot"]["sideS3"]; M = Mix(a + b + c); F = V["cuts"]; G = lambda n, u, long: np.interp(u, [0, long], [F[n]["fly"][0][1], F[n]["fly"][-1][1]])      # 전경 → 북쪽 줄 → 남쪽 줄
    def near(x, row, t):      # 가게가 화면 가운데서 얼마나 먼가: (크기, 좌우). 남쪽을 볼 때는 동쪽이 왼쪽
        if t < c or (row == "N") != (t < c + b): return 0., 0.
        d = x - (G("sideN4", t - c, b) if row == "N" else G("sideS3", t - c - b, a)); return float(np.exp(-(d / 3.4) ** 2)), float(np.clip((-d if row == "S" else d) / 7, -.75, .75))
    full = [(0, 1), (M.long, 1)]; M.crowd(-26, [(0, 0), (c - .3, 0), (c + .3, 1), (M.long - .5, 1), (M.long, 0)], 3200); M.bed(T / "beds/air.ogg", -40, full); M.market(0, 0, c, -23)
    for t in (c, c + b, M.long): n = int(.5 * SR); u = np.arange(n) / SR; M.hit(s.band(rnd.normal(size=(n, 2)), 250, 2600) * np.exp(-((u - .25) / .09) ** 2)[:, None], t - .25, .12)      # 홱 도는 바람
    ts = np.arange(0, M.long + .01, .25)
    def shop(p, x, row, db, lo=0, hi=2e4, start=0.): g = [near(x, row, min(t, M.long - .01)) for t in ts]; M.bed(p, db, list(zip(ts, [q[0] for q in g])), lo, hi, start, list(zip(ts, [q[1] for q in g])))
    shop(B / "bed_boil.ogg", 6.6, "S", -19); shop(B / "bed_wok.ogg", 17.5, "S", -20, 300); shop(B / "bed_diners.ogg", 17.5, "S", -17, start=9); shop(B / "bed_diners.ogg", -2., "S", -21, start=20); shop(A / "sfx/water_loop.wav", 30., "N", -27, 200, 3000)
    def every(kind, x, row, gap, gain, first=0., **kw):
        t = first; i = 0
        while t < M.long:
            g, p = near(x, row, t)
            if g > .06 and t > c: M.hit(kind[i % len(kind)] if isinstance(kind, list) else kind(), t, gain * g, p, **kw)
            t += gap * (rnd.uniform(.75, 1.3) if gap not in (1., .5) else 1.); i += 1
    every(DRIP, -14, "S", .8, .35); every(CLOTH, -8, "S", 1.3, .3); every(PUT, -8, "S", 1.7, .3); every(BOWL, -2, "S", .9, .32); every(TICK, 2.4, "S", .5, .34, lo=500); every(TICK, 2.4, "S", 1., .3, .22, lo=300); every(BOWL, 6.6, "S", 1.2, .3); every(PULL, 11.9, "S", 1.5, .28, long=.5); every(COOK, 17.5, "S", 1.4, .4, long=1.2); every(CLANK, 17.5, "S", 1.6, .22); every(WOOD, 22.9, "S", .62, .5); every(KNIFE, 22.9, "S", 1.1, .25)
    every(DRIP, 30.5, "N", .55, .35); every(BOWL, 24.7, "N", 1.6, .3); every(PULL, 19.5, "N", 1.3, .25, long=.4); every(PAGE, 14., "N", .9, .45); every(PUT, 14., "N", 1.7, .3); every(snip, 9., "N", .42, .4); every(stone, 9., "N", 1.9, .45); every(PULL, 4., "N", 1.4, .4, long=.6); every(SHUT, 4., "N", 1.9, .35); every(TICK, -1.2, "N", .25, .16, lo=900); every(ball, -7., "N", 1.5, .4); every(TICK, -7., "N", .31, .14, lo=300)
    for w in range(4):      # 길 가는 발소리
        t, pan = c + rnd.uniform(0, 3), rnd.uniform(-.7, .7); i = w; e = rnd.uniform(.57, .65)
        while t < M.long - .6: M.hit(STEP[i % len(STEP)], t, .10 * rnd.uniform(.5, 1.2), pan); t += e * rnd.uniform(.97, 1.03); i += int(rnd.integers(1, 4))
    M.out(path)


# 손의 때: 가게마다 [컷 안의 초, 소리, 크기]. 컷이 되풀이되면 소리도 되풀이된다. 때는 찍은 장을 보고 적었다
LOOP = dict(tai=4, ske=8, but=8, pre=4, sho=6, bar=8, go=8, pha=9, sak=56 / 9, ode=16 / 3, clo=8)
def hits():
    return dict(clo=[(t, TICK[i % 2], .55) for i, t in enumerate(np.arange(0, 8, .5))], pre=[(1.6, press(), 1.), (2.9, CLANK[0], .3), (.35, PAGE[0], .3), (3.5, TICK[1], .4)], tai=[(.35, CLANK[1], .5), (.8, COOK[0], .6), (1.9, CLANK[2], .4), (2.6, COOK[1], .4)],
        sho=[(t, KNIFE[i % len(KNIFE)], .4) for i, t in enumerate((.5, 2., 3.5, 5.))] + [(1.2, WOOD[0], .5), (4.2, WOOD[1], .5)], ske=[(.2, COOK[2], .6), (3., COOK[3], .5), (2.0, CLANK[3], .25), (6., COOK[0], .5)], but=[(1., COOK[1], .5), (2.6, KNIFE[1], .35), (4.2, PAGE[1], .45), (5.2, KNIFE[3], .35), (6.4, COOK[2], .45)],
        go=[(.16, stone(), .9), (4.16, stone(), .9)], pha=[(2.5, PULL[0], .6), (6.2, SHUT[0], .6)], sak=[(3.9, pour(2.3), .45), (1.2, BOWL[1], .3)], ode=[(1., BOWL[0], .35), (3.4, BOWL[2], .3)], bar=[(t, snip(), .5) for t in (.4, .75, 1.1, 2.4, 2.75, 3.1, 4.4, 4.75, 5.1, 6.4, 6.75, 7.1)])
def hand(path):
    import shops_cut as C
    M = Mix(C.END); H = hits(); many = lambda t: len(C.PLAN[max(j for j, q in enumerate(C.PLAN) if q[0] <= t)][1])
    p = [q[0] for q in C.PLAN]; b = C.BALL; z = C.END - C.GROW / C.FPS; M.bed(B / "bed_boil.ogg", -30, [(0, 0), (p[1], 0), (p[1] + .5, 1), (p[2] - .05, 1), (p[2] + .05, 0), (p[4], 0), (p[6], .5), (b - .1, .8), (b, 0), (p[8], .3), (p[9], 1.6), (p[11], 1), (z + .4, .8), (C.END, 0)]); M.bed(B / "bed_wok.ogg", -30, [(0, 0), (p[1], 0), (p[1] + .5, 1), (p[2] + .05, .8), (b - .05, 1.), (b + .05, 0), (p[8], 0), (p[8] + .2, .9), (p[11], 1.1), (z + .4, .8), (C.END, 0)], 250)
    M.market(C.GROW / C.FPS, 0, p[1], -22.5, lead=C.GROW / C.FPS, tail=.7); M.crowd(-31, [(0, 0), (p[1], 0), (p[1] + .6, 1), (p[2], .8), (p[2] + .3, .3), (b - .1, .3), (b, 0), (p[8], .2), (p[11], .8), (C.END, .5)], 2600)
    M.bed(T / "beds/air.ogg", -46, [(0, 1), (C.END, 1)])
    for k, (t0, box) in enumerate(C.PLAN):
        t1 = C.PLAN[k + 1][0] if k + 1 < len(C.PLAN) else C.END
        if not k: continue      # 시장 전경은 최종본의 소리
        for n, r in box.items():
            if n in ("bil", "pan"): continue
            size = r[2] * r[3]; pan = (r[0] + r[2] / 2 - .5) * 1.3; j = int(t0 // LOOP[n])
            while j * LOOP[n] < t1:
                for at, x, g in H[n]:
                    t = j * LOOP[n] + at
                    if t0 <= t < t1: M.hit(x, t, g * min(1., .42 + size) , pan, long=1.6 if x is not None and n in ("tai", "ske", "but") else None)
                j += 1
        if k: fresh = [n for n in box if n not in C.PLAN[k - 1][1]]; [M.hit(WOOD[(k + i) % len(WOOD)], t0 + .1 + .03 * i, .22, 0, hi=1500) for i, _ in enumerate(fresh[:2])]
    for t, g in ((C.BALL + .9, 1.), (C.BALL + .97, .8), (C.BALL + 1.43, .7), (C.BALL + 2.7, .5)): M.hit(ball(2150 if g > .75 else 1900), t, g * .9, .0)      # 치는 순간과 맞는 순간들
    M.out(path, even=.12)


def glow(path):
    import shops_cut as C
    L = {n: V["shoot"][n] - C.SOAK / C.FPS for n in C.GLOW}; at = {}; t = 0.
    for n in C.GLOW: at[n] = t; t += L[n]
    M = Mix(t)
    at = {n: q + (C.PAN_GLOW - C.SOAK) / C.FPS for n, q in at.items()}; M = Mix(t + (C.PAN_GLOW - C.SOAK) / C.FPS); M.market(0, 0, C.PAN_GLOW / C.FPS - 1.2, -25, lead=1., tail=1.3)
    def env(n, v=1.):
        a, z = at[n], at[n] + L[n]; k = [(-1, 0), (a, 0), (a + 1.3, v), (z, v), (z + 1.2, 0), (M.long + 2, 0)]
        return k
    M.bed(T / "beds/air.ogg", -38, [(0, 1), (M.long, 1)]); M.crowd(-26, env("g_sun"), 2600); M.bed(A / "animals/cicada_0.ogg", -34, env("g_sun"), 1500); M.bed(A / "animals/cicada_1.ogg", -36, env("g_tea"), 1500)
    M.bed(T / "beds/birds.ogg", -30, env("g_tea")); M.bed(B / "bed_diners.ogg", -40, env("g_sak"), 120, 900, 12); M.bed(A / "sfx/water_loop.wav", -31, env("g_gol2"), 80, 1500); M.bed(B / "bed_boil.ogg", -34, env("g_tea"), 100, 1400); M.bed(T / "beds/wind.ogg", -38, env("g_cur"), 60, 700)
    def few(n, kind, times, gain, **kw):
        for i, q in enumerate(times): M.hit(kind[i % len(kind)] if isinstance(kind, list) else kind, at[n] + q, gain, rnd.uniform(-.5, .5), **kw)
    few("g_dag2", TICK, (1.2, 2.6), .16, lo=900); few("g_dag2", CLOTH, (.9, 3.1), .2); few("g_sak", pour(2.4), (1.3,), .4); few("g_sak", BOWL, (4.2,), .22); few("g_flo3", DRIP, (.8, 1.7, 2.3, 3.4, 4.1), .32); few("g_gol2", DRIP, (.7, 1.2, 1.9, 2.9, 3.3, 4.3), .2, hi=1800)
    few("g_clo2", TICK, np.arange(.4, 6, .5), .42); few("g_clo2", TICK, np.arange(.55, 6, .4), .14, lo=1500); few("g_clo2", TICK, np.arange(.7, 6, 1.), .26, hi=1600); few("g_tea", BOWL, (2.4,), .2); few("g_tea", WOOD, (3.6,), .16); few("g_cur", one((S, "creak_*.ogg")), (1., 3.6), .2); few("g_cur", CLANK[2], (2.42,), .3, lo=400); few("g_cur", WOOD[0], (2.5,), .3)      # 유리판이 바뀌는 소리
    M.out(path, .06, .1)


if __name__ == "__main__": {"side": side, "hand": hand, "glow": glow}[sys.argv[1]](sys.argv[2])
