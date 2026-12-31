"""돌담 한 토막을 빚는다. 돌마다 크기·면·튀어나온 정도가 다른 덩어리를 쌓고, 그 굴곡을 점마다의 색과 방향으로 옮긴다.
    python3 tools/pixel/stone.py [이름] [--look=field|plate|flat] [--seed=수]
game/pixel/art/ 에 이름.png(색) 이름.norm.png(면의 방향, A 는 틈의 그늘) 이름.mesh(모양) 이름.green(덩굴·고사리·풀) 을 남긴다."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parents[2] / "game/pixel/art"
PPM = 96
# 담이 서는 줄. line 은 꼭대기를 따라 왼쪽부터 [x, z, 땅, 꼭대기](바깥은 가는 쪽의 오른손 편, +x 로 가면 +z 를 본다), lean 은 뒤로 눕는 정도,
# pipes 는 물 빠지는 관(줄을 따라 m, 맨 꼭대기에서 아래로 m), vines 는 쏟아지는 덩굴(줄을 따라 m, 퍼진 너비, 양), thin 은 가는 줄기
LINES = {
    "st_wall": dict(lean=.13, line=[[-2.97, -1.63, 0, 2.55], [-2.97, -.33, 0, 2.55], [2.97, -.33, 0, 2.55], [2.97, -1.63, 0, 2.55]], pipes=[(2.35, .98), (4.32, 1.10), (6.85, 1.22)],
        vines=[(6.18, .62, 1.)], thin=[1.85], hangs=[2.55, 2.72, 4.2]),
    # 시장 어귀 건너편 B2391 집 앞 축대(homes/B2391.gd 의 bank). 계단이 가 와 나 사이로 오른다
    "st_bank_a": dict(lean=.09, tight=True, line=[[-76.0, -35.6, 1.3, 5.36], [-76.0, -32.95, 1.3, 5.36], [-71.3, -32.3, 1.6, 5.36], [-70.7, -32.24, 1.7, 5.36], [-67.45, -31.9, 2.1, 2.98]],
        pipes=[(3.9, 2.3), (6.3, 2.2), (8.6, 2.6)], vines=[(3.3, .55, .8)], thin=[5.6], hangs=[5.2, 6.5, 6.7]),
    "st_bank_b": dict(lean=.09, tight=True, line=[[-71.25, -33.2, 2.4, 5.36], [-66.6, -32.85, 2.1, 5.36], [-66.5, -32.42, 2.1, 5.36], [-65.2, -32.5, 2.3, 5.30], [-62.5, -32.62, 2.4, 5.18], [-61.95, -32.9, 2.4, 5.14], [-61.95, -36.4, 2.6, 5.30]],
        pipes=[(5.9, 1.9), (7.6, 1.75), (9.2, 1.95)], vines=[(8.3, .75, 1.2)], thin=[5.5], hangs=[2.2, 5.6, 6.3, 11.]),
}
opts = dict(a[2:].split("=") for a in sys.argv[1:] if a.startswith("--") and "=" in a)
NAME = next((a for a in sys.argv[1:] if not a.startswith("--")), "st_wall")
TIGHT = LINES.get(NAME, {}).get("tight", False)      # 큰 축대: 색은 한 가지로 모으고, 큰 돌은 밑에, 이끼는 덩굴 둘레와 발치에만
SPOT = LINES.get(NAME, LINES["st_wall"]); LINE = np.array(SPOT["line"], float); LEAN = SPOT["lean"]
RUN = np.r_[0, np.hypot(*np.diff(LINE[:, :2], axis=0).T).cumsum()]      # 꺾이는 곳까지의 길이
WIDE = 9.2 if SPOT is LINES["st_wall"] else float(RUN[-1]); TOP = float(LINE[:, 3].max()); LOW = float(LINE[:, 2].min()); HIGH = TOP - LOW + (.1 if LOW else 0)
brow = lambda u: TOP - np.interp(np.asarray(u) * RUN[-1] / WIDE, RUN, LINE[:, 3])      # 그 자리의 꼭대기와 땅(맨 꼭대기에서 아래로)
foot = lambda u: TOP - np.interp(np.asarray(u) * RUN[-1] / WIDE, RUN, LINE[:, 2])
LOFT = .45                              # 꼭대기 위로 비워 둔 자리
BEND = .16                              # 모서리의 둥글기
W, H = round(WIDE * PPM), round((HIGH + LOFT) * PPM)
CALM = 0.
hexes = lambda s: np.array([[int(h[j:j + 2], 16) for j in (0, 2, 4)] for h in s.split()], np.float32)
# 돌의 색. 그늘은 남보라로 식고 볕은 살구빛으로 데워진다. 돌 하나는 이 가운데 한 줄만 쓴다
ROCK = [hexes(s) for s in (      # 한 산에서 캔 화강암. 갈래는 넷이어도 서로 가깝다
    "17171f 2b2a30 47433f 6a6354 8f8468 b5a783 d8caa4",      # 누른 화강암
    "17191f 2a2d33 434646 646559 88866f afa98a d3caa8",      # 잿빛
    "19171e 2e292e 4b413d 6f5e50 957e65 baa180 dac5a0",      # 녹물 든 돌
    "15191c 262c2c 3f4539 5d634b 80835f a7a57b cdc69b",      # 이끼 물 든 돌
)]
MOSS = [hexes(s) for s in (
    "10181a 1a2a24 2a402b 42582f 607239 848c47 b0ae62",
    "0f1a1d 172b29 244034 385a3b 557444 7a8d50 a8ad6a")]
LICHEN = hexes("6f7c74 98a694 c3cbb0 e2e2c6")
RUST = hexes("6a4a38 8a6242 ad8a58")


def noise(rng, h, w, cell, octaves=1):
    """부드럽게 이어지는 얼룩(-1~1). cell 은 점 수"""
    out = np.zeros((h, w), np.float32); amp = tot = 1.; tot = 0.
    for _ in range(octaves):
        gh, gw = int(h / cell) + 3, int(w / cell) + 3; g = rng.random((gh, gw)).astype(np.float32) * 2 - 1
        y, x = np.arange(h) / cell, np.arange(w) / cell; j, i = y.astype(int), x.astype(int); b, a = (y - j)[:, None], (x - i)[None]
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); r = lambda p, q: g[(j + p)[:, None], (i + q)[None]]
        out += amp * ((r(0, 0) * (1 - a) + r(0, 1) * a) * (1 - b) + (r(1, 0) * (1 - a) + r(1, 1) * a) * b); tot += amp; amp *= .5; cell = max(cell / 2, 1.)
    return out / tot


def far(mask, reach):
    """mask 밖까지의 거리(점). reach 까지만 잰다"""
    d = np.zeros(mask.shape, np.float32); m = mask.copy()
    for k in range(reach):
        d += m; p = np.pad(m, 1, constant_values=True)
        m = p[1:-1, 1:-1] & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
        if k % 2: m &= p[:-2, :-2] & p[:-2, 2:] & p[2:, :-2] & p[2:, 2:]
    return d


def blur(a, r):
    for ax in (0, 1):
        p = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in (0, 1)], mode="edge").cumsum(ax, dtype=np.float64); n = a.shape[ax]
        a = ((np.take(p, range(2 * r + 1, n + 2 * r + 1), ax) - np.take(p, range(n), ax)) / (2 * r + 1)).astype(np.float32)
    return a


def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Wall:
    def __init__(self, look="field", seed=7):
        self.look, self.rng = look, np.random.default_rng(seed)
        self.v, self.u = np.mgrid[0:H, 0:W].astype(np.float32); self.u = (self.u + .5) / PPM; self.v = (self.v + .5) / PPM - LOFT; self.d = self.v - brow(self.u[0])[None].astype(np.float32); self.f = foot(self.u[0])[None].astype(np.float32) - self.v      # 꼭대기에서 아래로, 땅에서 위로
        self.slant = np.abs(np.gradient(brow(self.u[0]), 1 / PPM))[None] > .3      # 계단 옆처럼 꼭대기가 기운 데: 시멘트 마감 밑으로 돌을 맞추고 이끼를 덜 둔다
        self.many = WIDE * HIGH / 23.46
        self.stack(); self.carve(); self.moss(); self.light(); self.paint(); self.save_mesh()

    pipes = SPOT["pipes"]

    # ── 돌 놓기: 큰 돌부터, 밑으로 갈수록 크게. 남은 틈에는 쐐기돌을 끼운다
    def stack(self):
        r = self.rng; self.stones = []
        for size, tries in (((.44, 90), (.32, 160), (.235, 700), (.14, 1800)) if TIGHT else ((.36, 60), (.275, 260), (.20, 900), (.13, 1800))):
            for _ in range(round(tries * self.many)):
                y = r.uniform(-.02, HIGH); x = r.uniform(-.1, WIDE + .1)
                if y < brow(x) - .02 or size > SPOT.get("big", 1) or size > .32 and foot(x) - y > 1.479 or size > .25 and y - brow(x) < .22: continue
                if TIGHT and size > .3 and foot(x) - y > (.75 if size > .4 else 1.5) + .5 * np.sin(x * .9): continue      # 큰 돌이 밑을 받친다
                s = size * r.uniform(.85, 1.12); wide = r.uniform(1.05, 1.75)
                if all(np.hypot((x - o["x"]) / 1.28, y - o["y"]) > (s + o["r"]) * .76 for o in self.stones): self.add(x, y, s, wide)
        for turn in range(5):      # 서로 밀며 자리를 잡는다
            best, _, _ = self.claim(.2)
            for i, o in enumerate(self.stones):
                m = best == i
                if m.any(): o["x"] += (self.u[m].mean() - o["x"]) * .7; o["y"] += (self.v[m].mean() - o["y"]) * .7
        for turn in range(2):      # 쐐기돌
            best, g, gap = self.claim(.05); room = far((g > 1.24) & (self.d > .02), 14)
            for _ in range(round(70 * self.many)):
                k = int(room.argmax())
                if room.flat[k] < 3.4: break
                y, x = divmod(k, W); d = room[y, x] / PPM; self.add((x + .5) / PPM, (y + .5) / PPM - LOFT, d * 1.35, r.uniform(1., 1.4)); self.stones[-1]["wedge"] = True
                room[max(0, y - int(d * PPM * 2.2)):y + int(d * PPM * 2.2) + 1, max(0, x - int(d * PPM * 2.2)):x + int(d * PPM * 2.2) + 1] = 0
        self.best, self.g, self.gap = self.claim(.05)

    def add(self, x, y, s, wide):
        r = self.rng; n = int(r.choice([4, 4, 4, 5] if TIGHT else [4, 4, 5, 5, 6])); a = (np.arange(n) + r.uniform(-.24, .24, n)) * 2 * np.pi / n + r.uniform(0, 6.3)
        self.stones.append(dict(x=x, y=y, r=s, wide=wide, ang=a, rho=r.uniform(.80, 1.12, n), turn=r.normal(0, .22), wedge=False))

    def claim(self, soft):
        """점마다 어느 돌 것인지, 그 돌의 테두리까지 얼마나 찼는지(1 이면 테두리), 둘째 돌과의 차이"""
        first = np.full((H, W), 9., np.float32); second = first.copy(); best = np.zeros((H, W), np.int32); r = np.random.default_rng(5)
        px, py = self.u + noise(r, H, W, 16, 2) * .013, self.v + noise(r, H, W, 16, 2) * .013
        for i, o in enumerate(self.stones):
            R = o["r"] * 2.3; x0, x1 = (int(np.clip((o["x"] + k * R * o["wide"]) * PPM, 0, W)) for k in (-1, 1)); y0, y1 = (int(np.clip((o["y"] + LOFT + k * R) * PPM, 0, H)) for k in (-1, 1))
            if x1 <= x0 or y1 <= y0: continue
            s = np.s_[y0:y1, x0:x1]; dx, dy = px[s] - o["x"], py[s] - o["y"]; c, t = np.cos(o["turn"]), np.sin(o["turn"]); a, b = (dx * c + dy * t) / o["wide"], -dx * t + dy * c
            poly = np.max([(a * np.cos(k) + b * np.sin(k)) / q for k, q in zip(o["ang"], o["rho"])], 0); g = (poly * (1 - soft) + np.hypot(a, b) * soft) / o["r"]
            f, q, w = first[s], second[s], best[s]; m = g < f
            q[:] = np.where(m, f, np.minimum(q, g)); w[m] = i; f[m] = g[m]
        size = np.array([o["r"] for o in self.stones], np.float32)[best]
        return best, first, (second - first) * size

    # ── 돌의 굴곡. 면 몇 장을 깎아 낸 덩어리가 저마다 다른 만큼 튀어나온다
    def carve(self):
        r = self.rng; best = self.best; edge = best != np.roll(best, 1, 1); edge |= best != np.roll(best, 1, 0); self.sky_ = np.zeros((H, W), bool)
        thin = noise(r, H, W, 30, 2) * .006
        solid = ~edge & (self.gap > .0055 + thin * .7) & (self.g < 1.5)
        self.sky_ = ~np.maximum.accumulate((self.g < 1.03) & (self.d > np.where(self.slant, .0, -.34)), 0)      # 맨 윗돌 위는 하늘이다
        solid &= ~self.sky_
        self.e = far(solid, 12) / PPM; self.solid = self.e > 0
        body = np.zeros((H, W), np.float32); lump = noise(r, H, W, 26, 3); self.face = np.zeros((H, W), np.int32)
        self.hue = np.zeros((H, W), np.int32); self.tone0 = np.zeros((H, W), np.float32); self.own = best
        for i, o in enumerate(self.stones):
            m = best == i
            if not m.any(): continue
            dx, dy = self.u[m] - o["x"], self.v[m] - o["y"]; n = 3 if o["wedge"] else int(r.integers(4, 8)); big = o["r"]
            out = r.uniform(-.045, .0) if o["wedge"] else np.clip(r.normal(.035, .03), -.015, .10) * (.6 + big * 1.6)
            hs = [out + dx * r.normal(0, .07) + dy * r.normal(-.02, .08)]      # 앞면
            for k in range(n):
                a = 6.283 * (k + r.uniform(-.3, .3)) / n; slope = r.uniform(.18, .60); reach_ = big * r.uniform(.42, .95)
                hs.append(out + slope * (reach_ - (dx * np.cos(a) / o["wide"] + dy * np.sin(a))))
            hs = np.array(hs); body[m] = hs.min(0); self.face[m] = hs.argmin(0)
            t = self.v[m].mean() / HIGH
            self.hue[m] = r.choice(4, p=[.72, .28, 0, 0] if TIGHT else [.46, .34, .10, .10]); self.tone0[m] = r.normal(-.02, .06) - (.13 if r.random() < .14 else 0) - .04 * t
        body += lump * .012
        R = .058 if TIGHT else .072; round_ = np.sqrt(1 - (1 - np.clip(self.e / R, 0, 1)) ** 2); floor_ = -.080 + noise(r, H, W, 12, 2) * .012
        self.h = floor_ + (np.maximum(body, -.06) - floor_) * np.where(self.solid, .22 + .78 * round_, 0)
        # 깨진 금: 큰 돌 몇에만 한 줄씩
        for o in self.stones:
            if o["r"] > .2 and r.random() < .45:
                a = r.uniform(0, 3.14); d = (self.u - o["x"]) * np.sin(a) - (self.v - o["y"]) * np.cos(a) + noise(np.random.default_rng(int(o["x"] * 99)), H, W, 9, 1) * .012 + r.uniform(-.3, .3) * o["r"]
                along = (self.u - o["x"]) * np.cos(a) + (self.v - o["y"]) * np.sin(a)
                self.h -= .014 * ((np.abs(d) < .006) & (along > r.uniform(-.4, .1) * o["r"]) & (best == self.stones.index(o)))

    # ── 이끼: 틈에서 자라 돌 어깨로 번지는 도톰한 방석. 색점이 아니라 덩어리다
    def moss(self):
        r = self.rng; self.green = np.zeros((H, W), np.float32); self.kind = np.zeros((H, W), np.int32); self.tip = np.zeros((H, W), np.float32)
        if self.look == "flat": return
        gy = np.gradient(blur(self.h, 1), 1 / PPM, axis=0)      # 양이면 아래로 갈수록 튀어나옴 = 위를 보는 면
        damp = noise(r, H, W, 120, 2) * 1.7 + .42 * smooth(.5, 0., self.f) + .34 * smooth(.6, 0., self.d) - .44
        want = damp + .26 * smooth(.03, 0., self.e) + .42 * np.clip(gy, -.6, 1.2) - .20 * smooth(.02, .09, self.e) + .16 * noise(r, H, W, 9, 2)
        for x, y in self.pipes: want += .55 * smooth(.16, .03, np.abs(self.u - x)) * (self.v > y + .05) * smooth(1.1, .1, self.v - y)
        if TIGHT:
            near = np.max([np.exp(-((self.u - m) / (s * 1.5)) ** 2) for m, s, _ in SPOT["vines"]], 0); want += -.62 + .75 * near + .35 * smooth(.45, 0., self.f)
        want -= .6 * self.slant * smooth(.9, .2, self.d); want[(self.d < .0) & ~self.solid] = -9; self.want = want
        base = self.h.copy(); ys, xs = np.nonzero(want > .30); pick = r.permutation(len(ys))[:int(len(ys) * .16)]
        for k in pick:
            y, x = ys[k], xs[k]; rad = r.uniform(1.3, 2.7) + 3.4 * r.random() ** 2 * np.clip(want[y, x] - .35, 0, 1.); n = int(rad + 1)
            y0, y1, x0, x1 = max(0, y - n), min(H, y + n + 1), max(0, x - n), min(W, x + n + 1); yy, xx = np.mgrid[y0:y1, x0:x1]; q = 1 - ((yy - y) ** 2 + (xx - x) ** 2) / rad ** 2
            dome = np.sqrt(np.clip(q, 0, 1)) * rad / PPM * .72; top = base[y, x] + dome; s = np.s_[y0:y1, x0:x1]; m = (q > 0) & (top > self.h[s])
            self.h[s][m] = top[m]; self.green[s][m] = 1; self.kind[s][m] = (x // 60 + y // 80 + int(rad)) % 2; self.tip[s][m] = np.sqrt(np.clip(q, 0, 1))[m] + r.uniform(-.15, .15)

    # ── 틈의 그늘: 점마다 하늘이 얼마나 보이나
    def light(self):
        h = self.h; sky = np.zeros((H, W), np.float32); tot = 0.
        for k in range(12):
            a = 6.283 * k / 12; dx, dy = np.cos(a), np.sin(a); rise = np.zeros((H, W), np.float32)
            for s in (1, 2, 3, 5, 7, 10, 14): rise = np.maximum(rise, (np.roll(h, (-round(dy * s), -round(dx * s)), (0, 1)) - h) * PPM / s)
            w = 1.25 - dy; sky += w * (1 - rise / np.sqrt(1 + rise ** 2)); tot += w      # 위(dy<0)에서 오는 빛이 더 세다
        self.sky = sky / tot
        g = np.where((self.green == 0) & (self.e < .05), blur(h, 1), h); gy, gx = np.gradient(g, 1 / PPM); n = np.stack([-gx, gy, np.ones_like(g)], -1); self.n = n / np.linalg.norm(n, axis=-1, keepdims=True)

    # ── 색: 돌 하나에 한 묶음, 단 몇 단으로. 큰 면은 쉬게 두고 모서리와 틈만 촘촘하게
    def paint(self):
        r = self.rng; up = self.n[..., 1]; left = self.n[..., 0]
        plane = np.zeros((H, W), np.float32); wash = noise(r, H, W, 34, 2); fleck = r.random((H, W)).astype(np.float32); grit = noise(r, H, W, 5, 2)
        c = min(CALM, 1.); more = max(CALM - 1., 0.); t = .56 + .03 * c + self.tone0 * (1 - .35 * c) + (.30 - .07 * c) * np.clip(blur(up, 1), -.7, .7) + .55 * (1 - .5 * c) * (np.clip(self.sky, 0, 1) - .80) + .09 * wash
        t += .10 * ((self.e > 0) & (self.e < .024) & (up > .25) & (grit > -.15))      # 닳아 밝은 윗모서리
        t -= .10 * ((grit > .52) & (wash < .15)); t += .07 * (grit < -.60)
        t = np.where(self.e < .035, blur(t, 1), t)
        t = np.where(self.solid, t, .10 + .30 * self.sky + .15 * c)
        # 빗물이 흘러내린 자리
        streak = smooth(.35, .8, noise(r, 1, W, 13, 2)[0])[None] * smooth(1.5, .1, self.d); t -= .09 * streak * self.solid
        # 거뭇한 세월: 위에서 배어 내려오고 넓게 얼룩진다. 관 밑에는 짙은 물자국이 곧게 흐른다
        age = noise(r, H, W, 80, 3) * .9 + .45 * smooth(1.0, 0., self.d) + .35 * (noise(r, 1, W, 20, 2)[0][None] * smooth(2.2, .2, self.d)) + grit * .10; self.age = age
        t -= (.085 * (age > .22) + .085 * (1 - .6 * c) * (age > .50)) * self.solid
        drip = np.zeros((H, W), np.float32)
        for x, y in self.pipes:
            d = np.abs(self.u - x - noise(r, H, 1, 30, 2) * .035) / (.045 + .05 * np.clip(self.v - y, 0, 9)); drip = np.maximum(drip, (d < 1 + grit * .5) * (self.v > y) * (1.2 - .45 * (self.v - y)))
        t -= .26 * (1 - .35 * c) * np.clip(drip, 0, 1) * self.solid; self.drip = drip
        t = np.where(self.solid, .60 + (t - .56) * (1 - .42 * more) if more else t, t)      # 더 순하게: 어두운 돌과 가장자리를 끌어올린다
        lv = np.clip(np.floor(t * 7), 0, 6).astype(int); rgb = np.stack(ROCK)[self.hue, lv]
        # 지의류: 둥글게 번진 허연 얼룩
        spots = np.zeros((H, W), np.float32)
        for _ in range(round(26 * self.many)):
            x, y, q = r.uniform(0, WIDE), r.uniform(.1, HIGH * .8), r.uniform(.02, .085); d = np.hypot(self.u - x, self.v - y) / q + grit * .75 + wash * .3; spots = np.maximum(spots, np.where(d < 1, 1 - .55 * (d < .55) * (fleck > .3), 0))
        m = (spots > 0) & self.solid & (self.e > .012); k = np.clip(np.floor(t * 4 + spots * .9 - .7), 0, 3).astype(int); rgb[m] = LICHEN[k[m]] * .82 + rgb[m] * .18
        q = self.solid & (noise(r, H, W, 48, 3) > .50) & (fleck > .72) & (self.d < 1.4); rgb[q] = RUST[np.clip((t[q] * 3).astype(int), 0, 2)]
        g = self.green > 0; tm = .30 + .30 * self.tip + .30 * np.clip(up, -.6, .8) + .55 * (self.sky - .8) + .10 * wash + .07 * (fleck > .8) - .06 * (fleck < .15)
        lv = np.clip(np.floor(tm * 7), 0, 6).astype(int); rgb[g] = np.stack(MOSS)[self.kind[g], lv[g]]
        # 틈은 먹색이 아니라 그늘진 흙빛이다
        soil = ~self.solid & ~g; rgb[soil] += ((np.array([74, 60, 52], np.float32) + more * np.array([52, 44, 36], np.float32)) * (.55 + .6 * self.sky[soil][:, None]) - rgb[soil]) * .75 * c
        self.rgb = rgb; self.t = t
        a = np.where(self.sky_ & ~g & ~self.solid, 0, 255)
        Image.fromarray(np.dstack([rgb, a]).clip(0, 255).astype(np.uint8)).save(ART / f"{NAME}.png")
        Image.fromarray((np.dstack([self.n * .5 + .5, np.clip(self.sky, .02, 1)]) * 255).astype(np.uint8)).save(ART / f"{NAME}.norm.png")

    # ── 모양: 앞면에서 옆으로 돌아가는 띠에 굴곡을 얹는다
    def place(self, u, v, h):
        """그림의 자리(m)와 튀어나온 정도 → 놓일 자리와 벽의 방향"""
        u, v, h = np.broadcast_arrays(*map(np.asarray, (u, v, h))); at, run, push, out = self.path(); s = np.clip(u / WIDE, 0, 1) * RUN[-1]; k = np.clip(np.searchsorted(run, s, "right") - 1, 0, len(run) - 2); t = ((s - run[k]) / (run[k + 1] - run[k]))[..., None]
        p = at[k] * (1 - t) + at[k + 1] * t + (push[k] * (1 - t) + push[k + 1] * t) * (h + LEAN * v)[..., None]; n = out[k] * (1 - t) + out[k + 1] * t; n = n / np.linalg.norm(n, axis=-1, keepdims=True)
        return np.stack([p[..., 0], TOP - v, p[..., 1]], -1), np.stack([n[..., 0], np.zeros_like(s), n[..., 1]], -1)

    def path(self):
        """꺾인 줄. 튀어나온 모서리는 둥글리고, 들어간 모서리는 두 면이 맞닿게 둔다. 점마다 밖으로 미는 쪽(모서리에서는 두 면이 만나게 더 민다)과 면의 방향"""
        if hasattr(self, "way"): return self.way
        q = LINE[:, :2]; at = [q[0]]; run = [0.]
        for i in range(1, len(q) - 1):
            a, b = q[i] - q[i - 1], q[i + 1] - q[i]; la, lb = np.hypot(*a), np.hypot(*b); a, b = a / la, b / lb; turn = a[0] * b[1] - a[1] * b[0]
            if turn > -.2: at.append(q[i]); run.append(RUN[i]); continue
            c = min(BEND, la * .4, lb * .4)
            for t in np.linspace(0, 1, 6): at.append((q[i] - a * c) * (1 - t) ** 2 + q[i] * 2 * t * (1 - t) + (q[i] + b * c) * t * t); run.append(RUN[i] - c + 2 * c * t)
        at = np.array(at + [q[-1]]); run = np.array(run + [RUN[-1]]); d = np.diff(at, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); o = np.stack([-d[:, 1], d[:, 0]], 1); a, b = np.r_[o[:1], o], np.r_[o, o[-1:]]
        m = a + b; m /= np.linalg.norm(m, axis=1, keepdims=True); self.way = at, run, m / np.maximum((m * b).sum(1, keepdims=True), .5), m
        return self.way

    def save_mesh(self):
        step = 2; b = self.h[:H // step * step, :W // step * step].reshape(H // step, step, W // step, step).mean((1, 3)); y, x = np.mgrid[0:H // step + 1, 0:W // step + 1]
        p = np.pad(b, 1, mode="edge"); hv = (p[:-1, :-1] + p[1:, :-1] + p[:-1, 1:] + p[1:, 1:]) / 4
        if self.look == "flat": hv = hv * 0
        u, v = x * step / PPM, y * step / PPM - LOFT; pos, out = self.place(u, v, hv); i = np.arange(pos.shape[0] * pos.shape[1]).reshape(pos.shape[:2])
        a, bb, c, d = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]; keep = ~(self.sky_ & ~self.solid & (self.green == 0)); keep = keep[:H // step * step, :W // step * step].reshape(H // step, step, W // step, step).any((1, 3))
        idx = np.stack([a, bb, c, a, c, d], -1)[keep].ravel(); uv = np.stack([x * step / W, y * step / H], -1)
        put(NAME + ".mesh", pos, out, uv, np.stack([hv, hv * 0, hv * 0, hv * 0], -1), idx); self.hv = hv; self.pos = pos


def ground(name, seed=4):
    """담 앞의 길: 오래 밟힌 시멘트 바닥과 담 밑의 낮은 물길. 담보다 조용해야 한다"""
    r = np.random.default_rng(seed); w, h = round(12 * PPM), round(4.2 * PPM); v, u = np.mgrid[0:h, 0:w] / PPM
    ramp = hexes("17181f 26272e 38383d 4c4a4b 625e59 7a746a"); a = noise(r, h, w, 150, 3); b = noise(r, h, w, 16, 2); c = r.random((h, w)); near = v
    t = 2.5 + a * .5 + (b > .5) * .5 - (b < -.55) * .5 + (c > .985) * 1. - (c < .012) * 1.; edge = near + b * .012
    crack = np.abs(noise(r, h, w, 70, 3)) < .008; t -= 1.1 * (crack & (a > .0)); t += np.where((edge > .30) & (edge < .44), .75, 0) - np.where((edge > .10) & (edge < .30), 1.0, 0) - np.where(np.abs(edge - .30) < .012, .9, 0) + np.where(np.abs(edge - .315) < .01, .8, 0); joint = (np.abs((u + 40) % .9 - .45) < .007) & (edge > .30) & (edge < .44); t -= joint * 1.2
    rgb = ramp[np.clip(np.floor(t), 0, 5).astype(int)]; damp = noise(r, h, w, 60, 2) + smooth(.55, .0, near) * 1.1 + .35 * smooth(.05, 0, np.abs(edge - .3)); m = (damp > .62) & (b + c * .8 > -.1); g = np.clip(np.floor(1.6 + b * 1.6 + (c > .7)), 0, 4).astype(int); rgb[m] = MOSS[0][g[m]]
    hh = b * .004 + m * .008; gy, gx = np.gradient(hh, 1 / PPM); n = np.stack([-gx, gy, np.ones_like(hh)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); sky = np.clip(.45 + near * 1.1, 0, 1)
    Image.fromarray(np.dstack([rgb, np.full((h, w), 255)]).astype(np.uint8)).save(ART / f"{name}.png"); Image.fromarray((np.dstack([n * .5 + .5, sky]) * 255).astype(np.uint8)).save(ART / f"{name}.norm.png")


def put(name, pos, nrm, uv, more, idx):
    pos, nrm, uv = (np.asarray(k, np.float32).reshape(-1, n) for k, n in ((pos, 3), (nrm, 3), (uv, 2))); more = np.zeros((len(pos), 4), np.float32) if more is None else np.asarray(more, np.float32).reshape(-1, 4)
    with open(ART / name, "wb") as f:
        np.array([len(pos), len(idx)], np.int32).tofile(f)
        for k in (pos, nrm, uv, more): k.tofile(f)
        np.asarray(idx, np.int32).tofile(f)


CALM = float(opts.get("calm", 2.))
if __name__ == "__main__":
    ART.mkdir(exist_ok=True, parents=True); w = Wall(opts.get("look", "field"), int(opts.get("seed", 7)))
    ground("st_ground")
    if "--green" in sys.argv:
        import stone_green; stone_green.grow(w, NAME)
