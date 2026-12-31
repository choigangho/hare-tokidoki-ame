"""중간길 동쪽의 서쪽 절반(실험 1구간). 길바닥, 마름모 돌담, 난간, 집 벽의 그림. Midway1.gd 와 homes/ 의 집들이 입힌다. 이름은 모두 mw_ 로 시작한다.
돌담과 길은 되풀이하는 무늬가 아니라 44 m 를 한 장으로 그린다. 고친 자국과 물때가 까닭 있는 자리에 한 번씩만 나오게 하려고."""
import json
import numpy as np
from PIL import Image, ImageDraw
from shapely.geometry import Polygon
from brush import ART, CLEAR, HUSH, STEP
from own.outer import Canvas, grid, noise, ink
from own.office import run, rust, U

PLAN = json.loads((ART.parent / "midway1.json").read_text())
X0, X1 = PLAN["span"]
road = lambda x: np.interp(x, *np.array(PLAN["road"]).T)
SIDE = .30; HALF = SIDE / 2 ** .5      # 마름모 한 변 30cm


def hashed(i, j, k): return (np.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453) % 1.


def corner(i, j): return i * HALF + (hashed(i, j, 1) - .5) * .040, j * HALF + (hashed(i, j, 2) - .5) * .034


def wall(part):
    """담 한 토막. line 은 [x, z, 위 끝]. 그림의 왼쪽 위는 (0, high). 돌마다 바깥선과 튀어나온 정도를 mw_wall_이름.json 에 남긴다"""
    line = np.array(part["line"]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(line[:, :2], axis=0).T))]; long = s[-1]; X = lambda q: np.interp(q, s, line[:, 0])
    q = np.linspace(0, long, 200); low = road(X(q)) - .36; top = np.interp(q, s, line[:, 2]) - .10; high = float(top.max() + .02); base = float(low.min())
    whole = Polygon(np.r_[np.c_[q, low], np.c_[q, top][::-1]]).buffer(0); W, H = long, high - base; c = Canvas(W * U, H * U, "s0", part["seed"]); d = c.d; R = np.random.default_rng(part["seed"])
    P = c.a.shape[1] / W; who = Image.new("I", c.a.shape[::-1], 0); pen = ImageDraw.Draw(who); stones = []; start = line[0, 0]
    i0 = int(np.floor(start / HALF)) - 2      # 돌의 줄은 토막이 끊겨도 이어지게 세계 좌표에 맞춘다
    for i in range(i0, i0 + int(W / HALF) + 6):
        for j in range(int(base / HALF) - 2, int(high / HALF) + 3):
            if (i + j) % 2: continue
            v = np.array([corner(i, j + 1), corner(i + 1, j), corner(i, j - 1), corner(i - 1, j)]) - [start, 0]; m = v.mean(0); g = Polygon(m + (v - m) * .962).intersection(whole)
            if g.is_empty or g.geom_type != "Polygon" or g.area < .004: continue
            o = np.array(g.exterior.coords)[:-1]; n = len(stones) + 1; deep = .012 + .026 * float(hashed(i, j, 3)); stones.append([round(deep, 4), np.round(o, 4).tolist(), i, j]); pen.polygon([(float(a * P), float((high - b) * P)) for a, b in o], fill=n)
    me = np.array(who); y, x = grid(c); x, y = x / U, high - y / U; up = y - road(X(x)); on = me > 0; key = np.array([[0, 0]] + [[t[2], t[3]] for t in stones]); hh = lambda k: hashed(key[:, 0], key[:, 1], k)[me]
    mid = np.array([[0, 0]] + [np.mean(t[1], 0) for t in stones]); dx, dy = x - mid[me, 0], y - mid[me, 1]
    # 시장 옆 축대(fr_rock)와 같은 돌빛. 한 번에 쌓은 담이라 돌마다 색이 갈리지 않고, 한 돌 안에서 갈색과 잿빛이 섞인다
    vein = noise(c, .10, .14, 8) * .7 + noise(c, .5, .5, 10) * .3 + (hh(4) - .5) * .34; ink(c, on, "w3"); ink(c, on & (vein > .52), "s2"); full = (slice(None), slice(None)); c.move(full, 1, on & (hh(8) > .80)); c.move(full, -1, on & (hh(8) < .13))
    rough = noise(c, .42, .30, 5) - .5; fine = noise(c, 1.1, .8, 6) - .5
    lit = rough * 2.4 + fine * 1.5 + (dy * (.6 + hh(5)) - dx * (hh(6) - .3)) / SIDE * 1.5
    c.move((slice(None), slice(None)), 1, on & (lit > .62)); c.move((slice(None), slice(None)), -1, on & (lit < -.62)); c.move((slice(None), slice(None)), -1, on & (lit < -1.3))
    pits = on & (noise(c, .9, .9, 9) > .80) & (hh(7) > .4); c.move((slice(None), slice(None)), -1, pits)      # 정으로 쫀 자국
    ink(c, ~on, "k2"); ink(c, ~on & (fine > .05), "s0"); ink(c, ~on & (fine > .30), "s1")
    # 이끼는 아래 두세 단과 물이 흐르는 자리에만
    wet = np.zeros_like(x)
    for p in part.get("holes", []):
        a = p[0] - start; b = p[1]; w = .05 + .10 * np.clip((b - y) / 1.2, 0, 1); wob = (noise(c, .05, .12, int(p[0] * 7) % 90) - .5) * .12; wet = np.maximum(wet, np.where(y < b, np.clip(1.25 - np.abs(x - a + wob) / w, 0, 1), 0))
    foot = np.clip(1 - up / (.26 + .34 * noise(c, .035, .02, 13)), 0, 1); moss = np.maximum(foot * .66, wet * .72); g = noise(c, .16, .16, 14) * .6 + noise(c, .6, .5, 15) * .4
    c.move((slice(None), slice(None)), -1, (wet > .25) | (up < .10 + .12 * noise(c, .06, .1, 16)))
    m = (moss * .95 + (~on) * .13 * (moss > .05) > g + .12); ink(c, m, "g1"); ink(c, m & (fine > .02), "g2"); ink(c, m & (fine > .24) & (moss > .4), "g3")
    for p in part.get("patches", []):      # 돌이 빠져 시멘트로 메운 자리
        a = np.hypot((x - (p[0] - start)) / p[2], (y - p[1]) / p[3]) + (noise(c, .10, .12, 21) - .5) * .55 < 1; ink(c, a, "s3"); ink(c, a & (rough > .10), "s4"); ink(c, a & (rough < -.16), "s2"); part.setdefault("flat", []).append(p)
    HUSH["mw_wall_" + part["name"]] = (.18, .92, .55); c.save("mw_wall_" + part["name"], .3)
    (ART / f"mw_wall_{part['name']}.json").write_text(json.dumps({"high": high, "s": np.round(s, 4).tolist(), "stones": [t[:2] for t in stones]}))


def lane():
    """길바닥 한 장: 가로는 길을 따라, 세로는 산 쪽 담에서 바다 쪽으로 3.8 m"""
    W, H = X1 - X0, 3.8; c = Canvas(W * U, H * U, "s2", 7001); d = c.d; HUSH["mw_road"] = (.42, 1.0, .75); y, x = grid(c); x, y = x / U + X0, y / U
    a = noise(c, .030, .045, 1); b = noise(c, .22, .20, 2); f = noise(c, .9, .9, 3); full = (slice(None), slice(None))
    ink(c, a * .42 + b * .22 + f * .36 > .55, "s3"); mid = np.exp(-((y - 1.75 + .25 * np.sin(x * .31)) / .55) ** 2)      # 사람이 다니는 가운데는 닳아 잔돌이 드러난다
    ink(c, mid * .45 + b * .2 + f * .4 > .74, "s3"); ink(c, (mid * .5 + f * .55 > .86), "s4"); c.move(full, -1, f < .17); c.move(full, -1, (noise(c, 1.6, 1.6, 4) > .86))
    def seam(m, k="s0"): ink(c, m, k)
    for q in np.arange(X0 + 1.7, X1, 3.6): w = q + .012 * np.sin(y * 9); seam(np.abs(x - w) < .009); c.move(full, 1, (x - w > .009) & (x - w < .020) & (f > .4)); c.move(full, -1, (np.abs(x - w) < .10) & (b > .60))
    # 수도관을 묻느라 판 줄: 하숙집 어귀에서 서쪽으로. 새로 부은 시멘트라 매끈하고 어둡다
    t = (y > 1.02 + .02 * np.sin(x * 3)) & (y < 1.52 + .02 * np.sin(x * 2.3 + 1)) & (x > X0) & (x < -90.4); t |= (np.abs(x + 90.6) < .45) & (y > .3) & (y < 1.52)
    ink(c, t, "s2"); c.move(full, -1, t & (b > .52)); c.move(full, 1, t & (f > .80)); e = t ^ (np.roll(t, 4, 0) & np.roll(t, -4, 0) & np.roll(t, 4, 1) & np.roll(t, -4, 1)); ink(c, e & t, "s1"); ink(c, e & t & (f > .62), "k3")
    # 가장 낮은 자리(-72 둘레)에 물이 고였다 마른 흙때
    pool = np.exp(-(((x + 72.2) / 3.2) ** 2 + ((y - 1.0) / .75) ** 2)); ring = pool + (noise(c, .05, .08, 7) - .5) * .5; c.move(full, -1, ring > .55); ink(c, (ring > .50) & (ring < .55) & (f > .3), "w4"); ink(c, (ring > .72) & (b > .55), "w2"); ink(c, (ring > .8) & (f > .72), "g1")
    # 금: 비탈이 꺾이는 데서 갈라졌다
    for sx, sy, n, way in ((-108.4, .5, 150, .5), (-97.6, 1.6, 120, .9), (-88.8, .4, 170, .35), (-83.5, .5, 210, .6), (-79.4, .45, 120, -.5), (-75.6, .5, 160, .7), (-69.6, .5, 140, .45)):
        px, py = (sx - X0) * U, sy * U
        for k in range(n): c.rect(px, py, .34, .34, "k3"); c.rect(px + .34, py + .34, .34, .17, "s3"); px += way * .5 + d.uniform(-.5, .5); py += .34 + d.uniform(-.25, .1)
    # 도랑 가와 바다 쪽 턱 밑에만 낀 이끼와 흙
    edge = np.clip(1 - (y - .38) / (.05 + .16 * noise(c, .05, .05, 8)), 0, 1) * (y > .3); ink(c, edge * .9 > b + .05, "g1"); ink(c, (edge * .9 > b + .15) & (f > .55), "g2")
    far = np.interp(x, *np.array([[p[0], p[1]] for p in PLAN["sea"]]).T) - np.interp(x, *np.array([[p[0], p[1]] for p in PLAN["hill"]]).T); e2 = np.clip(1 - (far - y) / (.06 + .20 * noise(c, .04, .05, 9)), 0, 1); ink(c, e2 * .85 > b, "w2"); ink(c, (e2 * .85 > b + .06) & (f > .5), "g1")
    c.save("mw_road", .45)


def weeds():
    """틈에 난 풀 네 가지. 뿌리가 그림 맨 아래 가운데에 모인다"""
    for n in range(4):
        c = Canvas(.36 * U, .28 * U, None, 7030 + n); H, W = c.a.shape; r = np.random.default_rng(7030 + n)
        for _ in range((14, 22, 9, 30)[n]):
            x0, l, a = (.5 + r.normal(0, .10)) * W, r.uniform(.3, 1.) * H, r.normal(0, .55); k = [["g1", "g2", "g3"], ["g2", "g3", "w4"], ["w3", "w4", "g3"], ["g1", "g2", "g4"]][n][int(r.integers(0, 3))]
            for t in np.linspace(0, 1, int(l * 1.5)):
                q, v = int(x0 + a * l * t * t), int(H - 1 - l * t * (1 - .3 * t * abs(a)))
                if 0 <= q < W - 1 and 0 <= v < H: c.a[v, q:q + (3 if t < .3 else 2 if t < .75 else 1)] = STEP[k]
        c.save(f"mw_weed{n}", .4)


def small():
    # 도랑: 시멘트 옆면과 바닥. 바닥에는 물줄기가 가늘게 흐른다
    c = Canvas(8 * U, .34 * U, "s2", 7010); y, x = grid(c); a, f = noise(c, .10, .3, 1), noise(c, .7, .7, 2); HUSH["mw_side"] = (.25, .9, .8); ink(c, a > .55, "s3"); ink(c, (y / U > .20 - .08 * a) & (f > .35), "g1"); ink(c, (y / U > .25 - .08 * a) & (f > .55), "g2"); ink(c, y / U < .02, "s4"); c.drips(0, 0, 8 * U, 60, 8); c.save("mw_side", .4)
    c = Canvas(8 * U, .32 * U, "s1", 7011); y, x = grid(c); a, f = noise(c, .08, .3, 3), noise(c, .8, .5, 4); HUSH["mw_bed"] = (.15, .95, .9); q = np.abs(y / U - .16 - .05 * np.sin(x / U * 2.3) - .02 * np.sin(x / U * 7)); ink(c, q > .06 + .05 * a, "g0"); ink(c, (q > .08 + .05 * a) & (f > .45), "g1"); ink(c, (q > .10 + .04 * a) & (f > .7), "w2"); w = q < .055 + .03 * a; ink(c, w, "b0"); ink(c, w & (noise(c, .25, 1.4, 5) > .60), "b2"); ink(c, w & (noise(c, .35, 2., 6) > .80), "v4"); c.save("mw_bed", .2)
    c = Canvas(6 * U, .5 * U, "s3", 7012); y, x = grid(c); a, f = noise(c, .06, .10, 5), noise(c, .8, .8, 6); HUSH["mw_cope"] = (.4, .92, .75); ink(c, a * .5 + f * .5 > .60, "s4"); ink(c, f < .2, "s2"); ink(c, (y / U < .015) | (np.abs(y / U - .32) < .008), "s5"); [run(c, c.d.uniform(0, 6 * U), 0, c.d.uniform(.4, 1.2), c.d.uniform(3, 12), c.d, "s2", "s1") for _ in range(26)]; [c.rect(q * U, 0, .34, .5 * U, "k3") for q in (1.9, 3.8, 5.7)]; ink(c, (a < .22) & (f > .66) & (y / U > .10), "g1"); c.save("mw_cope", .4)
    # 난간의 쇠파이프: 바랜 흰 칠. 이음매와 밑동에만 녹
    c = Canvas(4 * U, .32 * U, "s5", 7013); y, x = grid(c); a, f = noise(c, .05, .4, 7), noise(c, .7, .7, 8); HUSH["mw_pipe"] = (.1, .93, .75); ink(c, a > .60, "s4"); ink(c, (a > .74) & (f > .5), "s3"); [c.rect(c.d.uniform(0, 4 * U), c.d.uniform(0, 9), c.d.uniform(.5, 2.4), .34, c.d.choice(["s3", "o1", "w3"])) for _ in range(34)]; c.save("mw_pipe", .3)
    c = Canvas(1 * U, .4 * U, "s4", 7014); y, x = grid(c); a, f = noise(c, .3, .2, 9), noise(c, .8, .8, 10); HUSH["mw_rust"] = (.1, .95, .85); t = np.clip(y / (.4 * U), 0, 1); ink(c, t * .8 + a * .5 > .52, "o1"); ink(c, t * .8 + a * .5 > .66, "r1"); ink(c, (t * .8 + a * .5 > .60) & (f > .66), "o2"); ink(c, (t * .8 + a * .5 > .85) & (f > .4), "o0"); c.save("mw_rust", .4)


def yard():
    """하숙집 마당 17 x 4 m: 부은 지 오래된 시멘트. 빨래 장대와 문 앞만 닳았다"""
    c = Canvas(8 * U, 4 * U, "s2", 7020); y, x = grid(c); a, f = noise(c, .04, .05, 1), noise(c, .9, .9, 2); HUSH["mw_yard"] = (.42, .97, .75); ink(c, a * .5 + f * .5 > .55, "s3"); ink(c, f < .12, "s1"); [ink(c, np.abs(x - q * U) < .3, "k3") for q in (2, 4, 6)]; ink(c, np.abs(y - 2 * U) < .3, "k3"); ink(c, (noise(c, .12, .12, 3) < .24) & (f > .5), "g1"); c.save("mw_yard", .4)


def lapped(name, w, h, pitch, tones, seed, hush, bare=.0):
    """겹쳐 댄 널벽 한 면. tones 는 [(색, 몫)]: 갈아 댄 널은 색이 다르다. bare 는 칠이 벗겨진 정도"""
    c = Canvas(w * U, h * U, tones[0][0], seed); d = c.d; HUSH[name] = hush; y, x = grid(c); f = noise(c, .10, 1.4, 2); g = noise(c, .06, .16, 3); full = (slice(None), slice(None)); q = pitch * U; row = 0
    while row * q < h * U:
        at = d.uniform(-1.5, 0) * U
        while at < w * U:
            long = d.uniform(1.4, 3.4) * U; k = d.choices([t[0] for t in tones], [t[1] for t in tones])[0]; c.rect(at, row * q, long, q, k); c.rect(at, row * q, .34, q, "k2"); [c.rect(at + e, row * q + q * .72, .34, .34, "k3") for e in (1., long - 1.4)]; at += long
        row += 1
    v = (y % q) / q; c.move(full, 1, f > .74); c.move(full, -1, f < .22)
    if bare: m = noise(c, .05, .5, 4) * .6 + noise(c, .5, 1.2, 5) * .4 + .10 * v > 1 - bare; ink(c, m, "w3"); ink(c, m & (f > .5), "w2")
    c.move(full, 1, v < .05); c.move(full, -1, v > .86); ink(c, v > .945, "k1"); c.move(full, -1, (y > h * U - 14 * noise(c, .1, .1, 6)) & (g > .4)); [run(c, d.uniform(0, w * U), d.uniform(0, h * U * .6), d.uniform(.3, 1), d.uniform(6, 26), d, "s2", "s1") for _ in range(int(w * 2))]; c.save(name, .35)


def mortar(name, w, h, k, dirt, marks, seed, hush):
    """바른 벽 한 면. marks 는 창 밑처럼 물이 흐르는 [왼쪽, 위, 너비] (m, 위에서부터)"""
    c = Canvas(w * U, h * U, k, seed); d = c.d; HUSH[name] = hush; y, x = grid(c); a, f = noise(c, .035, .05, 1), noise(c, .8, .8, 2); full = (slice(None), slice(None)); c.move(full, -1, a * .55 + f * .45 > .64); c.move(full, 1, f > .86)
    for q, t, l in marks: [run(c, (q + d.random() * l) * U, t * U, d.uniform(.4, 1.6), d.uniform(10, 40), d, dirt, dirt) for _ in range(int(l * 5))]; [rust(c, (q + e) * U, t * U, d.uniform(8, 18), d) for e in (.03, l - .03)]
    for _ in range(int(w * 2.4)): run(c, d.uniform(0, w * U), 0, d.uniform(.4, 1.4), d.uniform(8, 34), d, dirt, dirt)
    for _ in range(3):
        px, py = d.uniform(.1, .9) * w * U, d.uniform(.1, .5) * h * U; way = d.choice([-1, 1])
        for _ in range(150): c.rect(px, py, .34, .34, dirt); px += way * .16 + d.uniform(-.4, .4); py += d.uniform(0, .4)
    m = (h * U - y) / (16 * noise(c, .06, .06, 5) + 6) < 1; ink(c, m & (f > .45), dirt); ink(c, m & (f > .74), "s3"); c.save(name, .35)


def tiles(name, tones, seed, hush):
    """물결 기와 4.32 x 4 m. 기와마다 둥근 등과 골이 있고, 아랫단에 윗단의 그늘이 진다"""
    A, B = .27, .25; c = Canvas(16 * A * U, 16 * B * U, tones[0], seed); HUSH[name] = hush; y, x = grid(c); i, j = (x / U / A).astype(int), (y / U / B).astype(int); u, v = x / U / A % 1, y / U / B % 1; h = hashed(i, j, seed); f = noise(c, .6, .6, 1); full = (slice(None), slice(None))
    ink(c, h > .62, tones[1]); ink(c, h > .90, tones[2]); wave = np.sin(u * 2 * np.pi * 1. + .5); c.move(full, 1, (wave > .55) & (f > .2)); c.move(full, 1, (wave > .93) & (f > .4)); c.move(full, -1, wave < -.35); c.move(full, -1, wave < -.85)
    e = .90 + .07 * np.sin(u * 2 * np.pi + 2.2); ink(c, v > e, "k1"); c.move(full, 1, (v < e) & (v > e - .07)); c.move(full, -1, v < .10); ink(c, (u < .035), "k1"); ink(c, (noise(c, .09, .09, 4) * .6 + f * .4 > .70) & (v > .5), "g1"); c.save(name, .4)


def tin(name, w, h, seed):
    c = Canvas(w * U, h * U, "b2", seed); d = c.d; HUSH[name] = (.12, .95, .7); y, x = grid(c); full = (slice(None), slice(None)); v = np.sin(x / U / .076 * 2 * np.pi); f = noise(c, .7, .5, 1); a = noise(c, .05, .07, 2); sheet = (x / U / .72).astype(int) + 7 * (y / U / 1.8).astype(int); k = hashed(sheet, sheet * 0, seed)
    ink(c, k > .55, "s2"); ink(c, k > .86, "g2"); r = (a * .55 + f * .25 + .3 * np.clip((y / U % 1.8) / 1.8, 0, 1) + (k - .5) * .2) ; ink(c, r > .70, "o0"); ink(c, r > .76, "o1"); ink(c, (r > .82) & (f > .5), "r1"); c.move(full, 1, v > .55); c.move(full, -1, v < -.35); c.move(full, -1, v < -.88)
    ink(c, y / U % 1.8 < .012, "k1"); ink(c, (y / U % .9 < .016) & (np.abs(x / U % .152 - .02) < .008), "k1"); c.save(name, .35)


def homes():
    lapped("mw_ship", 9.6, 3.3, .20, [("b3", 9), ("b2", 3), ("s4", 1.2), ("t3", .9), ("r2", .35), ("w3", .8)], 7201, (.14, .95, .62), .30)      # 배 목수: 남은 배 칠로 덧칠한 널
    lapped("mw_shipe", 6.2, 5.0, .20, [("b3", 9), ("b2", 4), ("w3", 1.)], 7202, (.14, .90, .60), .33)
    mortar("mw_cream", 7.2, 6.2, "s5", "s4", [(.75, 2.0, 1.65), (4.4, 2.0, 1.65), (4.1, 5.0, 1.65)], 7203, (.40, .97, .85))      # 꽃 할머니
    mortar("mw_creams", 10.6, 7.6, "s5", "s4", [], 7204, (.40, .90, .85))
    lapped("mw_char", 9.6, 3.1, .155, [("w1", 6), ("k3", 3), ("w2", 1.4)], 7205, (.16, 1.05, .8), .12)      # 하숙집 아래층: 그을린 널
    mortar("mw_moss", 9.6, 3.2, "t4", "t3", [], 7206, (.40, .97, .55))      # 하숙집 위층: 빛바랜 옥빛 회벽
    tin("mw_tin", 6.9, 8.2, 7207)      # 라디오 집
    tiles("mw_tile", ("b1", "s0", "b2"), 7208, (.18, 1.05, .6)); tiles("mw_tileb", ("w2", "r1", "w3"), 7209, (.18, .95, .7))


def draw():
    homes()
    yard()
    for part in PLAN["walls"]: wall(part)
    lane(); small(); weeds()
