"""중간길 동쪽(실험 2구간)의 찻길 돌담과 시멘트 길, 도랑, 길가의 살림. Middle.gd 가 세운다. 이름은 모두 md_ 로 시작한다.
돌담은 되풀이되는 무늬가 아니라 벽 하나를 통째로 그린다. 돌의 자리(md_wall.json)는 그림과 모형이 함께 쓴다. 길은 위에서 내려다본 그림 한 장이고 자리는 세계 좌표 그대로다."""
import json
import numpy as np
from PIL import Image, ImageDraw
from brush import ART, CLEAR, HUSH, STEP, mottle
from own.outer import Canvas, grid, noise, ink
from own.office import run, rust, U
PPM = 192
CUT, END = -68.16, -24.27
# 담의 앞면을 따라가는 점 [x, z, 길 높이, 담 꼭대기]. 본편의 담에서 쟀다
WALLS = {
    "a": [[-68.16, -72.25, 15.50, 17.79], [-67.27, -72.05, 15.50, 18.02], [-66.60, -71.90, 15.48, 18.13], [-65.76, -71.71, 15.45, 18.0], [-64.91, -71.51, 15.38, 17.44], [-64.07, -71.32, 15.33, 16.62], [-63.31, -71.14, 15.27, 16.10], [-61.66, -70.76, 15.10, 16.04], [-60.80, -70.56, 15.03, 16.02]],
    "b": [[-58.95, -70.14, 14.82, 15.97], [-57.71, -69.86, 14.66, 15.95], [-57.05, -69.71, 14.60, 15.94], [-56.50, -69.74, 14.57, 15.94], [-55.19, -69.90, 14.54, 15.96], [-53.15, -70.24, 14.46, 15.94], [-52.0, -70.58, 14.36, 15.75], [-51.02, -70.88, 14.12, 15.36], [-50.0, -71.15, 13.88, 14.99], [-48.0, -71.36, 13.40, 14.28], [-46.0, -71.56, 12.90, 13.66], [-44.52, -71.70, 12.52, 13.20], [-42.5, -71.94, 12.07, 12.76], [-40.5, -72.18, 11.72, 12.36], [-39.0, -72.37, 11.50, 12.32], [-37.2, -72.60, 11.20, 12.48], [-35.6, -72.75, 10.86, 12.42], [-34.0, -73.02, 10.42, 12.15], [-33.94, -73.55, 10.5, 12.2]],
    # 샛골목 건너, 큰 계단을 받치며 이어지는 끝
    "d": [[-30.9, -72.30, 10.12, 11.0], [-29.4, -71.62, 10.10, 11.55], [-27.6, -70.92, 10.10, 11.95], [-26.4, -70.25, 10.05, 11.9], [-25.4, -69.40, 9.85, 11.5], [-24.27, -68.38, 9.55, 11.15]],
    # 난간 밑, 아랫길을 보는 축대
    "s": [[-43.2, -68.88, 9.8, 12.26], [-42.0, -69.02, 9.8, 12.02], [-40.0, -69.27, 9.8, 11.70], [-38.0, -69.52, 9.75, 11.40], [-36.0, -69.72, 9.65, 11.02], [-34.2, -69.98, 9.55, 10.55]],
}
SIDE = .30                # 돌 한 변
HIGH = 3.4                # 그림의 높이. 위 끝이 꼭대기보다 넉넉히 위


def lengths(ps):
    p = np.array(ps, float); return np.r_[0, np.cumsum(np.hypot(*np.diff(p[:, :2], axis=0).T))]


def clip(poly, a, b, c):
    """a*s + b*y <= c 인 쪽만 남긴다"""
    out = []
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]; f, g = a * p[0] + b * p[1] - c, a * q[0] + b * q[1] - c
        if f <= 0: out.append(p)
        if (f < 0) != (g < 0) and f != g: t = f / (f - g); out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def inset(poly, d):
    """볼록한 모양을 d 만큼 안으로"""
    n = len(poly); area = sum(poly[i][0] * poly[(i + 1) % n][1] - poly[(i + 1) % n][0] * poly[i][1] for i in range(n)); w = 1 if area > 0 else -1; out = list(poly)
    for i in range(n):
        p, q = poly[i], poly[(i + 1) % n]; l = np.hypot(q[0] - p[0], q[1] - p[1])
        if l < 1e-4: continue
        a, b = w * (q[1] - p[1]) / l, -w * (q[0] - p[0]) / l; out = clip(out, a, b, a * p[0] + b * p[1] - d)
        if len(out) < 3: return []
    return out


def stones(name):
    """맞물린 마름모 돌. 격자의 마디를 조금씩 흩고, 담의 밑과 꼭대기에서 자른다"""
    ps = WALLS[name]; L = lengths(ps); foot = np.array([p[2] for p in ps]); top = np.array([p[3] for p in ps]); r = np.random.default_rng(sum(map(ord, name)) * 7); h = SIDE * np.sqrt(.5)
    base = round(float(foot.min()) / h) * h - .6; knot = {}
    def at(i, j):
        if (i, j) not in knot: knot[i, j] = (i * h + r.normal(0, .020), base + j * h + r.normal(0, .016))
        return knot[i, j]
    out = []
    for j in range(int((top.max() - base) / h) + 3):
        for i in range(-1, int(L[-1] / h) + 2):
            if (i + j) % 2: continue
            q = [at(i, j - 1), at(i + 1, j), at(i, j + 1), at(i - 1, j)]
            q = clip(clip(q, -1, 0, 0), 1, 0, L[-1])
            for k in range(len(L) - 1):      # 담 밑과 꼭대기의 기운 선
                if not q or max(p[0] for p in q) < L[k] or min(p[0] for p in q) > L[k + 1]: continue
                mid = sum(p[0] for p in q) / len(q)
                if not (L[k] <= mid <= L[k + 1]): continue
                m = (top[k + 1] - top[k]) / (L[k + 1] - L[k]); q = clip(q, -m, 1, top[k] - .10 - m * L[k])
                m = (foot[k + 1] - foot[k]) / (L[k + 1] - L[k]); q = clip(q, m, -1, -(foot[k] - .30) + m * L[k])
            q = inset(q, .009) if len(q) > 2 else []
            if len(q) < 3 or (max(p[0] for p in q) - min(p[0] for p in q)) < .05: continue
            out.append({"p": [[round(float(v), 3) for v in p] for p in q], "d": round(float(r.uniform(.012, .028)), 3)})
    return out, L


def wall(name):
    list_, L = stones(name); ps = WALLS[name]; foot = np.array([p[2] for p in ps]); top = np.array([p[3] for p in ps]); up = float(top.max()) + .05; low = float(foot.min()) - .4
    w, h = L[-1] * U, (up - low) * U; c = Canvas(w, h, "s2", 9100 + ord(name)); H, W = c.a.shape; r = np.random.default_rng(9200 + ord(name)); title = "md_wall_" + name
    HUSH[title] = (.18, .92, .55)      # 시장 둘레의 막돌(fr_rock)과 같은 눌림
    rough, fine, big = mottle(H, W, .22, .16, 5) - .5, mottle(H, W, .55, .45, 6) - .5, mottle(H, W, .012, .012, 7) - .5
    c.a[fine < -.05] = STEP["k3"]
    X = lambda s: s * PPM; Y = lambda y: (up - y) * PPM
    tones = ["w3", "w3", "w3", "w4", "w3", "s3", "w3", "w2"]
    for q in list_:
        p = [(X(a), Y(b)) for a, b in q["p"]]; x0, x1 = int(max(0, min(v[0] for v in p))), int(min(W, max(v[0] for v in p) + 2)); y0, y1 = int(max(0, min(v[1] for v in p))), int(min(H, max(v[1] for v in p) + 2))
        if x1 - x0 < 3 or y1 - y0 < 3: continue
        yy, xx = np.mgrid[y0:y1, x0:x1] + .5; gap = np.full(yy.shape, 1e9); ex = np.zeros(yy.shape); ey = np.zeros(yy.shape); n = len(p); cx, cy = np.mean(p, 0)
        for i in range(n):
            a, b = p[i], p[(i + 1) % n]; l = np.hypot(b[0] - a[0], b[1] - a[1])
            if l < .5: continue
            u, v = (b[1] - a[1]) / l, -(b[0] - a[0]) / l
            if (cx - a[0]) * u + (cy - a[1]) * v > 0: u, v = -u, -v
            g = -((xx - a[0]) * u + (yy - a[1]) * v); near = g < gap; gap = np.where(near, g, gap); ex = np.where(near, u, ex); ey = np.where(near, v, ey)
        S = slice(y0, y1), slice(x0, x1); gap = gap + rough[S] * 7      # 닳은 가장자리
        round_ = np.hypot(np.abs(xx - cx) / max(x1 - x0, 1) * 2, np.abs(yy - cy) / max(y1 - y0, 1) * 2) + rough[S] * .10
        on = (gap > 1.2) & (round_ < .985); lit = rough[S] * 2.2 + fine[S] * 1.7 + big[S] * 1.2 + (-ex * .45 - ey) * np.clip(1.3 - gap / 7., 0, 1.3) * .8 + r.normal(0, .22) - ((xx - cx) * r.normal(0, .3) + (yy - cy) * r.normal(.12, .3)) / 40
        a = c.a[S]; g = np.full(yy.shape, STEP[tones[int(r.integers(0, len(tones)))]], np.uint8); 
        from brush import UP, DOWN
        g = np.where(lit > .55, UP[g], g); g = np.where(lit < -.55, DOWN[g], g); g = np.where(lit < -1.2, DOWN[g], g)
        for _ in range(int(r.integers(0, 4))):      # 정 자국
            u, v = r.uniform(x0 + 12, max(x0 + 13, x1 - 14)), r.uniform(y0 + 10, max(y0 + 11, y1 - 12)); m = (np.abs((xx - u) * .7 + (yy - v) * .7) < 1.) & (np.abs(xx - u) < 5); g = np.where(m, DOWN[g], g)
        a[on] = g[on]
    # 밑 두세 단의 이끼. 도랑의 물기가 올라온 데까지만
    s = (np.arange(W) + .5) / PPM; f = np.interp(s, L, foot)[None]; y = up - (np.arange(H)[:, None] + .5) / PPM; t = y - f
    damp = np.clip(1 - t / (.42 + .30 * mottle(1, W, .02, .012, 9)), 0, 1); m = mottle(H, W, .10, .13, 10) * .6 + mottle(H, W, .45, .5, 11) * .4
    ink(c, m < damp * .62 - .08, "g2"); ink(c, m < damp * .50 - .16, "g1"); ink(c, (m < damp * .60 - .10) & (fine > .22), "g3")
    # 물이 흐르는 자리: 물구멍 밑과 낮아진 갓돌 밑
    for q in PIPES[name]:
        k = np.exp(-((s[None] - q[0]) / (.05 + .05 * np.clip(q[1] - y, 0, 2))) ** 2) * (y < q[1]) * (.55 + .6 * mottle(H, W, .3, .03, 12)); c.move((slice(None), slice(None)), -1, k > .42); c.move((slice(None), slice(None)), -1, k > .78); ink(c, (k > .5) & (m < .42), "g2")
    # 갓돌에서 내린 물때
    for _ in range(int(L[-1] * 5)):
        x = r.uniform(0, w); j = float(np.interp(x / U, L, top)); run_ = r.uniform(5, 20); c.shift(x, (up - j) * U + 3, r.uniform(.3, 1.1), run_, -1)
    c.save(title, .5)
    return {"stones": list_, "pipes": PIPES[name], "up": up, "low": low, "points": ps, "len": [round(float(v), 4) for v in L]}


PIPES = {"a": [[1.6, 16.35], [4.3, 16.3], [7.0, 15.75]], "b": [[1.5, 15.42], [3.9, 15.30], [6.2, 15.22], [8.4, 14.62], [10.9, 14.0], [20.8, 11.82], [23.4, 11.6]], "d": [[2.6, 10.9]], "s": [[2.2, 10.9], [6.4, 10.4]], }


def road():
    """위에서 내려다본 시멘트 길. x CUT~END, z Z0~Z1"""
    x0, x1, z0, z1 = CUT, -24.2, -74.0, -66.0; w, h = (x1 - x0) * U, (z1 - z0) * U; c = Canvas(w, h, "s3", 9301); d = c.d; H, W = c.a.shape; HUSH["md_road"] = (.38, .80, .62); r = np.random.default_rng(9302)
    X = lambda x: (x - x0) * U; Z = lambda z: (z - z0) * U
    big, mid, fine = noise(c, .012, .014, 1), noise(c, .06, .07, 2), noise(c, .7, .7, 3)
    v = big * 1.6 + mid * .7 + fine * .7; ink(c, (v < 1.30) & (fine < .45), "s2"); ink(c, (v > 1.75) & (fine > .5), "s4")
    k = r.random((H // 3 + 1, W // 3 + 1)); k = np.kron(k, np.ones((3, 3)))[:H, :W]; c.a[k > .985] = STEP["s4"]; c.a[k < .012] = STEP["k3"]; c.a[(k > .972) & (k <= .985)] = STEP["w4"]      # 드러난 잔돌
    # 바퀴와 발이 지나 닳은 가운데
    y, x = grid(c)
    mid_z = np.interp(x[0] / U + x0, ROAD_X, ROAD_M); q = np.abs(y / U + z0 - mid_z[None]); wear = np.exp(-(q / .55) ** 2) * (.6 + .5 * mid); c.move((slice(None), slice(None)), 1, (wear > .62) & (fine > .30))
    edge = np.interp(x[0] / U + x0, ROAD_X, ROAD_N)[None]; off = y / U + z0 - edge; c.move((slice(None), slice(None)), -1, (off < .55 * mid + .12)); ink(c, (off < .34 * mid + .02) & (fine > .42), "g1"); ink(c, (off < .30 * mid) & (fine > .66), "g2")
    # 부어 놓은 마디의 금. 4 m 안팎
    for j, q in enumerate(JOINTS):
        zz = np.linspace(-74, -66, 60); xx = q + (zz + 70) * .10
        for a, b in zip(zz[:-1], zz[1:]): e = d.uniform(-.012, .012); c.line(X(q + (a + 70) * .1 + e), Z(a), X(q + (b + 70) * .1 + e), Z(b), "k3", None, .5); c.line(X(q + (a + 70) * .1 + e) + .5, Z(a), X(q + (b + 70) * .1 + e) + .5, Z(b), "s4", None, .17)
        for _ in range(16): u = d.uniform(-73, -67); c.rect(X(q + (u + 70) * .1) - .4, Z(u), d.uniform(.5, 1.4), d.uniform(1, 4), d.choice(["g1", "g2", "g2", "k3"]))
    # 실금
    for sx, sz, n, way in ((-66.4, -70.4, 60, .3), (-63.0, -68.6, 44, -.4), (-57.4, -68.9, 70, .15), (-53.2, -69.0, 46, .9), (-46.8, -70.4, 54, .2), (-40.6, -70.6, 60, -.1), (-37.2, -71.4, 40, .5)):
        px, pz, a = X(sx), Z(sz), way
        for i in range(n):
            a += d.uniform(-.55, .55); a = a * .8 + way * .2; nx, nz = px + np.cos(a) * 2.2, pz + np.sin(a) * 2.2; c.line(px, pz, nx, nz, "k3", None, .34)
            if i % 17 == 9: b = a + d.choice([-1, 1]); c.line(nx, nz, nx + np.cos(b) * d.uniform(4, 9), nz + np.sin(b) * d.uniform(4, 9), "k3", None, .17)
            px, pz = nx, nz
    # 비탈이 급한 데의 미끄럼 막이 고리 자국. 시멘트가 굳기 전에 눌렀다
    for i in range(int((50.4 - 34.6) / .20)):
        for j in range(40):
            px, pz = -50.4 + i * .20 + (.10 if j % 2 else 0), -73.6 + j * .17
            a, b = np.interp(px, ROAD_X, ROAD_N) + .28, np.interp(px, ROAD_X, ROAD_S) - .22
            if not a < pz < b or any(abs(px - q - (pz + 70) * .1) < .12 for q in JOINTS): continue
            m = float(np.exp(-((pz - np.interp(px, ROAD_X, ROAD_M)) / .5) ** 2)); 
            if d.random() < .10 + .35 * m: continue
            ring(c, X(px), Z(pz), 1.9, "k3" if m < .5 else "s2", "s4")
    # 땜질: 수도관을 묻고 새로 부은 띠(집으로 들어간다)와 네모 땜
    patch(c, X(-54.6), Z(-70.1), 1.15 * U, 3.4 * U, "s4", 31); patch(c, X(-62.6), Z(-70.0), 1.5 * U, 1.1 * U, "s2", 32); patch(c, X(-44.9), Z(-70.9), .8 * U, .75 * U, "s4", 33)
    # 수도 밸브 뚜껑 둘, 맨홀 하나
    lid(c, X(-54.05), Z(-68.35), 3.4, "b2"); lid(c, X(-59.8), Z(-68.7), 10, "s2"); lid(c, X(-38.2), Z(-70.9), 3.4, "b2")
    # 계단에서 흘러나온 흙물
    for sx, n in ((-59.5, 26), (-47.2, 12), (-41.6, 20)):
        for _ in range(n): u = d.uniform(-.9, .9); a = np.interp(sx + u, ROAD_X, ROAD_N); c.shift(X(sx + u), Z(a) + 8, d.uniform(.5, 2.4), d.uniform(8, 38), -1)
    c.save("md_road", .5)


def ring(c, x, y, r, dark, light):
    s = c.s; R = int((r + 1) * s); X, Y = round(x * s), round(y * s); H, W = c.a.shape
    if X - R < 0 or Y - R < 0 or X + R >= W or Y + R >= H: return
    yy, xx = np.mgrid[-R:R, -R:R] + .5; q = np.hypot(xx, yy) / s; a = c.a[Y - R:Y + R, X - R:X + R]; a[np.abs(q - r + .3) < .28] = STEP[dark]; a[(np.abs(q - r - .22) < .16) & (yy > -xx)] = STEP[light]


def patch(c, x, y, w, h, k, seed):
    s = c.box(x, y, w, h); H, W = c.a[s].shape; n = mottle(H, W, .05, .05, seed) + .5 * mottle(H, W, .5, .5, seed + 1); a = np.full((H, W), STEP[k], np.uint8); from brush import UP, DOWN
    a = np.where(n < .62, DOWN[a], a); a = np.where(n > 1.02, UP[a], a); edge = np.zeros((H, W), bool); e = 2; edge[:e] = edge[-e:] = True; edge[:, :e] = edge[:, -e:] = True; a[edge] = STEP["k3"]; c.a[s] = a
    for i in range(int(h / 1.3)): c.shift(x + .5, y + i * 1.3, w - 1, .17, -1)      # 흙손 자국


def lid(c, x, y, r, k):
    c.ring(x, y, r, "k2", k, None, .7); c.ring(x, y, r * .72, "k3", None, None, .34)
    if r > 6:
        for i in range(-5, 6):
            for j in range(-5, 6):
                if np.hypot(i, j) * 1.25 < r * .62: c.rect(x + i * 1.25 - .35, y + j * 1.25 - .35, .7, .7, "s3" if (i + j) % 2 else "k3")
    else: c.rect(x - .2, y - r * .5, .4, r, "k3")


# 길: x 자리마다 산 쪽 끝(도랑 바깥), 바다 쪽 끝, 가운데
ROAD_X = [-68.16, -66.6, -64.9, -63.3, -61.66, -60.8, -58.95, -57.7, -57.05, -56.0, -54, -52.01, -51.99, -50, -48, -46, -44, -42, -40, -38, -36, -34.0, -30.9, -29.4, -27.6, -26.4, -25.4, -24.27]
ROAD_N = [-72.25, -71.9, -71.51, -71.14, -70.76, -70.56, -70.14, -69.86, -69.71, -69.79, -70.05, -70.57, -70.59, -71.15, -71.36, -71.56, -71.76, -72.0, -72.24, -72.5, -72.71, -73.02, -72.30, -71.62, -70.92, -70.25, -69.40, -68.38]
ROAD_S = [-69.45, -68.8, -68.2, -67.6, -67.0, -66.7, -66.6, -66.8, -66.9, -66.9, -67.25, -67.5, -67.5, -67.8, -68.1, -68.4, -68.7, -69.0, -69.25, -69.5, -69.7, -70.0, -69.2, -68.7, -68.1, -67.6, -67.1, -66.5]
ROAD_M = [(a + b) / 2 for a, b in zip(ROAD_N, ROAD_S)]
JOINTS = [-65.2, -61.3, -56.6, -52.6, -48.9, -45.1, -41.3, -37.4, -34.2, -29.8]


def bits():
    # 갓돌과 도랑의 시멘트. 4 x 1 m
    c = Canvas(128, 32, "s3", 9401); d = c.d; HUSH["md_cope"] = (.2, .90, .6); f, g = noise(c, .5, .5, 2), noise(c, .05, .08, 3); ink(c, g < .40, "s2"); ink(c, g > .66, "s4"); ink(c, f > .80, "s4"); ink(c, f < .16, "k3")
    for _ in range(26): x = d.uniform(0, 126); c.shift(x, d.uniform(0, 24), d.uniform(.3, .9), d.uniform(3, 12), -1)
    ink(c, (noise(c, .16, .18, 5) > .72) & (f > .4), "g1"); ink(c, (noise(c, .16, .18, 5) > .80) & (f > .5), "g2"); [c.rect(q, 0, .34, 32, "k3") for q in (31.8, 95.5)]; c.save("md_cope", .5)
    # 도랑 바닥: 젖은 시멘트와 가랑잎
    c = Canvas(128, 16, "s1", 9402); d = c.d; HUSH["md_drain"] = (.15, .85, .7); f = noise(c, .4, .5, 2); g = noise(c, .06, .2, 3); ink(c, g > .55, "k3"); ink(c, (g > .62) & (f > .7), "b2"); ink(c, (f > .72) & (g < .45), "g1")
    for _ in range(30): c.rect(d.uniform(0, 126), d.uniform(0, 15), d.uniform(.5, 1.6), d.uniform(.34, .9), d.choice(["w2", "w3", "o1", "g2"]))
    c.save("md_drain", .5)
    # 바랜 흰 쇠파이프. 이음매와 밑동의 녹은 따로(md_rust)
    c = Canvas(128, 8, "s5", 9403); d = c.d; HUSH["md_pipe"] = (.1, .95, .7); f = noise(c, .10, .5, 2); ink(c, f > .60, "s6"); ink(c, f < .28, "s4"); c.rect(0, 5.6, 128, 2.4, "s4")
    for _ in range(26): x, y = d.uniform(0, 126), d.uniform(0, 7); c.rect(x, y, d.uniform(.5, 2.4), d.uniform(.34, .8), "w3"); c.rect(x + .3, y + .34, d.uniform(.3, .9), .34, "o1")
    c.save("md_pipe", .3)
    c = Canvas(32, 8, "o1", 9404); HUSH["md_rust"] = (.15, .85, .8); f = noise(c, .5, .6, 2); ink(c, f > .55, "w3"); ink(c, f < .32, "w1"); ink(c, f > .74, "s5"); c.save("md_rust", .4)


def bath():
    # 목욕탕 입구의 천과 불 켜는 간판. 상호 없이 흔한 글자 하나만
    c = Canvas(54, 17, "b1", 9501); d = c.d; f = noise(c, .06, .3, 2); ink(c, f > .56, "b2"); ink(c, noise(c, .5, .7, 3) < .20, "b0"); c.text("ゆ", 27, 8.6, 15, "s5", None, "min", bold=1)
    for q in (10.8, 21.6, 32.4, 43.2): c.rect(q - .1, 3.4, .5, 13.6, "k2"); c.rect(q + .4, 3.4, .34, 13.6, "b3")
    for _ in range(40): c.shift(d.uniform(0, 53), 0, d.uniform(.3, 1.2), d.uniform(6, 17), d.choice([-1, 1]))
    c.rect(0, 0, 54, 1.1, "b0"); c.rect(0, 16.3, 54, .7, "b3"); c.save("md_noren", .5)
    c = Canvas(18, 24, "s6", 9502); c.g[:] = 150; f = noise(c, .06, .06, 2); ink(c, f < .35, "w5"); c.text("ゆ", 9, 11.5, 15, "r2", 60, "min", bold=1)
    for x, y, w, h in ((0, 0, 18, 1), (0, 23, 18, 1), (0, 0, 1, 24), (17, 0, 1, 24)): c.rect(x, y, w, h, "t1"); c.g[c.box(x, y, w, h)] = 0
    for _ in range(9): c.rect(d.uniform(1, 16), 22.2, d.uniform(.4, 1.4), .7, "o1")
    c.save("md_yu", .4)


def draw():
    bath()
    out = {k: wall(k) for k in WALLS}
    (ART / "md_wall.json").write_text(json.dumps(out))
    road(); bits()
    (ART / "md_road.json").write_text(json.dumps({"x": ROAD_X, "n": ROAD_N, "s": ROAD_S, "rect": [CUT, -24.2, -74.0, -66.0]}))
