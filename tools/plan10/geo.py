"""v10 비탈 미로 마을 2D 계획 — 지형·길·덧대어 자란 집(결정적)."""
import math, random, json
import numpy as np

W, H = 320, 240          # x 동(+), y 북(+)
SHRINE_Z = 31.0
SCHOOL_Z = 12.0

def yc(x):               # 개울 중심선
    return 92 + 6 * math.sin(x / 50) - 0.02 * (x - 160)

def _ground0(x, y):      # 매끈한 원래 비탈(수식 한 줄). 아래 shift 로 능선·골짜기를 덧씌움
    c = yc(x)
    if y >= c:           # 북쪽 비탈(신사)
        t = (y - c) / (200 - c)
        if t <= 1: return SHRINE_Z * (1 - (1 - t) ** 1.4)
        return SHRINE_Z + (t - 1) * 60
    t = (c - y) / (c - 42)  # 남쪽 비탈(학교)
    if t <= 1: return SCHOOL_Z * (3 * t * t - 2 * t ** 3)
    return SCHOOL_Z + max(0, (12 - y)) * 0.5

def _y_at0(x, z):
    c = yc(x); t = 1 - (1 - z / SHRINE_Z) ** (1 / 1.4)
    return c + t * (200 - c)

# ---------------------------------------------------------------- 능선(尾根)·골짜기(沢) — 2026-12-09
# 북쪽 비탈의 등고선을 옆으로 밀어(같은 높이의 y 를 shift 만큼 북(+)/남(-)으로) 굴곡을 만든다.
#   골짜기(+): 등고선이 위로 V 자로 파고듦 → 계단 골목·물길이 이 안으로 내려옴
#   능선(-): 등고선이 아래로 둥글게 튀어나옴 → 참배 돌계단·관통 아파트가 그 등을 탐
# 높이 9 m(철도 선반) 아래와 29 m(경내) 위는 그대로 → 개울·광장·역·철도·신사 마당은 안 움직임.
RIDGES = [  # (x 중심, 밀기 m(+골짜기 / -능선), 왼쪽 폭, 오른쪽 폭, 골짜기 머리 높이(이 위로는 사라짐), 이름)
    (97.0, 3.5, 4.0, 7.0, 27.0, "西の沢 (裏参道 아래)"),
    (113.0, -6.0, 9.0, 13.0, 40.0, "参道の尾根 (돌계단이 등을 탐)"),
    (130.0, 6.5, 4.0, 6.5, 24.0, "S1 の沢"),
    (151.0, -3.0, 12.0, 6.0, 40.0, "茶屋の尾根 (넓고 낮음)"),
    (168.5, 7.5, 5.5, 4.0, 27.5, "S4 の沢 (물길, 깊음)"),
    (187.5, 4.0, 3.0, 4.5, 21.0, "S7 の小沢 (짧음)"),
    (200.0, -6.0, 6.0, 10.0, 40.0, "アパートの尾根 (T2·T3, 가파른 코)"),
    (230.0, 5.5, 8.0, 4.0, 25.0, "S3 の沢 (비스듬)"),
    (262.0, -3.5, 14.0, 14.0, 40.0, "駅裏の尾根 (완만)"),
]
BENCHES = [  # (x0, x1, z0, z1, 밀기 m) — 옛 산사태 자리 같은 완만한 선반(등고선이 벌어짐), 그 위는 가팔라짐
    (150.0, 215.0, 18.0, 22.5, 4.5),
    (95.0, 125.0, 11.0, 14.0, 2.5),
]
def _ss(a, b, v):
    t = min(1.0, max(0.0, (v - a) / (b - a))); return t * t * (3 - 2 * t)
def _taper(z):
    return _ss(9.0, 15.0, z) * (1.0 - _ss(26.5, 30.5, z))

def shift(x, z):
    """높이 z 등고선이 x 에서 북(+)/남(-)으로 밀린 양(m). 남쪽 비탈·개울·철도 아래는 0."""
    tp = _taper(z)
    if tp <= 0: return 0.0
    s = 0.0
    for xc, a, sl, sr, zh, _ in RIDGES:
        d = (x - xc) / (sl if x < xc else sr)
        if abs(d) < 4:
            head = 1.0 - _ss(zh - 5.0, zh, z) if a > 0 else 1.0
            s += a * math.exp(-0.5 * d * d) * head
    for x0, x1, z0, z1, a in BENCHES:
        s += a * _ss(z0, z1, z) * _ss(x0 - 8, x0 + 4, x) * (1 - _ss(x1 - 4, x1 + 8, x))
    s += 0.9 * math.sin(x / 13.0 + z * 0.35) + 0.6 * math.sin(x / 5.3 - z * 0.6) + 0.4 * math.sin(x / 2.9 + z * 1.1)   # 잔주름
    return s * tp

def ground(x, y):
    c = yc(x)
    if y < c: return _ground0(x, y)
    z = _ground0(x, y)
    for _ in range(8):                      # y - shift(x, z) = 원래 등고선 → 고정점 반복(수렴함: |∂shift/∂z| 작음)
        z = _ground0(x, max(c, y - shift(x, z)))
    return z

def ground_np(X, Y):
    """ground 의 배열판(격자 한 번에). 결과는 ground 와 같음."""
    X = np.asarray(X, float); Y = np.asarray(Y, float)
    C = 92 + 6 * np.sin(X / 50) - 0.02 * (X - 160)
    def g0(Yv):
        t = (Yv - C) / (200 - C)
        n = np.where(t <= 1, SHRINE_Z * (1 - np.clip(1 - t, 0, None) ** 1.4), SHRINE_Z + (t - 1) * 60)
        ts = np.clip((C - Yv) / (C - 42), 0, None)
        s_ = np.where(ts <= 1, SCHOOL_Z * (3 * ts * ts - 2 * ts ** 3), SCHOOL_Z + np.maximum(0, 12 - Yv) * 0.5)
        return np.where(Yv >= C, n, s_)
    def sh(Xv, Z):
        tp = _ss_np(9.0, 15.0, Z) * (1 - _ss_np(26.5, 30.5, Z))
        s_ = np.zeros_like(Xv)
        for xc, a, sl, sr, zh, _ in RIDGES:
            d = (Xv - xc) / np.where(Xv < xc, sl, sr)
            head = (1 - _ss_np(zh - 5.0, zh, Z)) if a > 0 else 1.0
            s_ += np.where(np.abs(d) < 4, a * np.exp(-0.5 * d * d), 0.0) * head
        for x0, x1, z0, z1, a in BENCHES:
            s_ += a * _ss_np(z0, z1, Z) * _ss_np(x0 - 8, x0 + 4, Xv) * (1 - _ss_np(x1 - 4, x1 + 8, Xv))
        s_ += 0.9 * np.sin(Xv / 13.0 + Z * 0.35) + 0.6 * np.sin(Xv / 5.3 - Z * 0.6) + 0.4 * np.sin(Xv / 2.9 + Z * 1.1)
        return s_ * tp
    north = Y >= C
    Zg = g0(Y)
    for _ in range(8):
        Zg = np.where(north, g0(np.maximum(C, Y - sh(X, Zg))), Zg)
    return Zg
def _ss_np(a, b, v):
    t = np.clip((np.asarray(v, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def y_at(x, z):          # 북쪽 비탈에서 높이 z 인 y
    return _y_at0(x, z) + shift(x, z)

def y_at_s(x, z):        # 남쪽 비탈
    c = yc(x); lo, hi = 0.0, 1.0
    for _ in range(30):
        m = (lo + hi) / 2
        if SCHOOL_Z * (3 * m * m - 2 * m ** 3) < z: lo = m
        else: hi = m
    return c - lo * (c - 42)

# ---------------------------------------------------------------- 고정 요소
CREEK = [(x, yc(x)) for x in range(0, W + 1, 4)]
CULVERT = (198, 238)     # 개울이 광장·아케이드 밑으로 덮이는 구간(暗渠)
RAIL_Y = lambda x: y_at(x, 8.5) + 1.5
RAIL = [(x, RAIL_Y(x)) for x in range(0, 306, 6)]
STATION = [(226, RAIL_Y(226) - 9), (292, RAIL_Y(292) - 9), (292, RAIL_Y(292) + 5), (226, RAIL_Y(226) + 5)]
TUNNEL = (300, RAIL_Y(300))
SHRINE_C = (112, 207)
TORII = (126, 186)
EYE = (210, 55)          # 本館 3F 地学室 창
# 참배 돌계단: 도리이에서 학교 창 방향으로 곧게 내려옴(= 시선 통로)
_d = (EYE[0] - TORII[0], EYE[1] - TORII[1]); _n = math.hypot(*_d); SDIR = (_d[0] / _n, _d[1] / _n)
def _stairs_end():
    s = 0
    while True:
        p = (TORII[0] + SDIR[0] * s, TORII[1] + SDIR[1] * s)
        if p[1] <= yc(p[0]) + 6: return p, s
        s += 0.5
STAIRS_END, STAIRS_LEN = _stairs_end()
STAIRS = [TORII, STAIRS_END]

def wob(pts, amp, seed, step=3):
    """손으로 그은 듯 흔들린 길."""
    rnd = random.Random(seed); out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0); n = max(1, int(L / step))
        nx, ny = -(y1 - y0) / L, (x1 - x0) / L
        for i in range(n):
            t = i / n; w = amp * math.sin(t * math.pi * rnd.uniform(1, 3) + rnd.uniform(0, 6))
            out.append((x0 + (x1 - x0) * t + nx * w, y0 + (y1 - y0) * t + ny * w))
    out.append(pts[-1]); return out

LANES = []   # dict(name, kind, w, pts)
def lane(name, kind, w, pts, amp=1.2, seed=0):
    LANES.append(dict(name=name, kind=kind, w=w, pts=wob(pts, amp, seed) if amp else pts))

# 큰 길(옛날부터 있던 것: 물길·참배길·가도)
lane("旧街道", "road", 4.0, [(0, y_at_s(0, 2.2))] + [(x, y_at_s(x, 2.0 + 0.8 * math.sin(x / 40))) for x in range(20, 321, 20)], 0.6, 1)
lane("川沿いの道(北岸)", "lane", 2.6, [(0, y_at(0, 1.5))] + [(x, y_at(x, 1.5)) for x in range(16, 199, 16)], 0.8, 2)
lane("商店街(坂のアーケード)", "arcade", 6.0, [(250, RAIL_Y(250) - 9), (236, yc(236) + 9), (218, yc(218) + 2), (210, yc(210) - 9)], 0.3, 3)
lane("駅前通り", "road", 5.0, [(292, RAIL_Y(292) - 10), (320, RAIL_Y(320) - 13)], 0, 4)
lane("学校坂", "road", 5.0, [(214, 63), (206, 74), (212, 84)], 0.5, 5)
lane("参道 石段", "stairs", 3.6, STAIRS, 0, 6)

# 등고선 골목(비탈을 가로로 감는 길) — 일부러 끊김
CONTOURS = [(5, [(6, 70), (86, 224)]), (12, [(0, 60), (74, 150), (170, 226)]),
            (17, [(10, 56), (64, 120), (134, 214)]), (22, [(30, 102), (140, 220)]), (26, [(60, 104), (128, 190)])]
for z, spans in CONTOURS:
    for i, (a, b) in enumerate(spans):
        pts = [(x, y_at(x, z)) for x in np.linspace(a, b, max(3, int((b - a) / 12)))]
        lane(f"等高線の路地 +{z}m", "lane", 2.0, pts, 1.6, int(z * 10 + i))

# 계단 골목(위아래를 잇는 짧은 계단) — 엇갈리게
rnd = random.Random(42)
zs = [1.5, 5, 12, 17, 22, 26]
for k in range(30):
    i = rnd.randrange(len(zs) - 1); z0, z1 = zs[i], zs[i + 1]
    x = rnd.uniform(8, 215); dx = rnd.uniform(-10, 10)
    if abs(x - (TORII[0] + STAIRS_END[0]) / 2) < 12: continue
    lane(f"階段路地", "stair", 1.4, [(x, y_at(x, z0)), (x + dx, y_at(x + dx, z1))], 0.7, 100 + k)

# 한 줄 길(슬라이스)에 꼭 필요한 연결
lane("横丁(아케이드→+5)", "lane", 2.2, [(236, yc(236) + 9), (224, y_at(224, 5))], 0.6, 401)
lane("階段路地", "stair", 1.4, [(203, RAIL_Y(203) + 6), (204, y_at(204, 12))], 0.4, 402)

# 남쪽 비탈
lane("南斜面の路地 +6m", "lane", 2.0, [(x, y_at_s(x, 6)) for x in np.linspace(20, 170, 12)], 1.4, 301)
lane("竹林の石段", "stair", 1.6, [(168, 48), (160, y_at_s(160, 6)), (150, y_at_s(150, 2.2))], 1.0, 302)
for k, x in enumerate([40, 75, 110]):
    lane("階段路地", "stair", 1.4, [(x, y_at_s(x, 2.2)), (x + 4, y_at_s(x + 4, 6))], 0.5, 310 + k)

# ---------------------------------------------------------------- 지하·관통
UNDER = [  # (이름, 점들, 설명)
    ("U1 暗渠(개울 덮개 밑)", [(196, yc(196) - 1), (218, yc(218)), (240, yc(240) + 1)], "개울 옆 선반 보행로, 형광등, 増水 경고"),
    ("U2 ガード下(철도 밑 낮은 굴)", [(58, RAIL_Y(58) - 6), (60, RAIL_Y(60) + 6)], "높이 1.9m, 몸 숙여 지남"),
    ("U2 ガード下", [(150, RAIL_Y(150) - 6), (152, RAIL_Y(152) + 6)], "벽화·자전거"),
    ("U2 ねずみ穴", [(202, RAIL_Y(202) - 6), (203, RAIL_Y(203) + 6)], "높이 1.5m 수로 겸용"),
    ("U3 防空壕(비탈 속 굴)", [(140, y_at(140, 17)), (141, y_at(141, 19.5)), (146, y_at(146, 22))], "등고선 +17 → +22 관통, 가지굴 끝 天文部 창고"),
    ("U6 防空壕 가지굴", [(141, y_at(141, 19.5)), (130, y_at(130, 19.5))], "막다른 방: 天文部·写真部 창고"),
    ("U4 地下 霧屋", [(226, yc(226) + 4), (232, yc(232) + 10)], "아케이드 밑 반지하 카메라·커피, 暗渠로 내려가는 뒷문"),
    ("U5 学校 地下", [(232, 46), (196, 46), (182, 42)], "보일러실 → 배관통로 → 部室棟 뒤 출구"),
]
THROUGH = [  # 관통 건물: (이름, 아래 출입 높이, 위 출입 높이, x)
    ("朝霧湯(銭湯)", 1.5, 5, 30), ("坂の上アパート 共用階段", 12, 17, 178),
    ("旧旅館 はなれ廊下", 17, 22, 58), ("古書と珈琲 二階", 22, 26, 156), ("写真館 裏階段", 1.5, 5, 172),
]
# 철도 넘는 길: 跨線橋(육교) — 철도가 비탈을 위아래로 가르므로 굴(U2)과 함께 건너는 자리
def _stairs_rail_x():
    s = 0
    while True:
        p = (TORII[0] + SDIR[0] * s, TORII[1] + SDIR[1] * s)
        if p[1] <= RAIL_Y(p[0]): return p[0]
        s += 0.2
OVERPASS = [(112, "跨線橋 (녹슨 철계단)"), (_stairs_rail_x(), "参道 踏切 (돌계단 중간 건널목)"), (36, "跨線橋 (학생 지름길)")]

# ---------------------------------------------------------------- 건물 덧대기
def seg_dist(p, a, b):
    ax, ay = a; bx, by = b; px, py = p
    dx, dy = bx - ax, by - ay; L = dx * dx + dy * dy
    t = 0 if L == 0 else max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / L))
    return math.hypot(px - ax - t * dx, py - ay - t * dy)

def near_lane(p, pad):
    for l in LANES:
        P = l["pts"]
        for a, b in zip(P, P[1:]):
            if seg_dist(p, a, b) < l["w"] / 2 + pad: return True
    return False

def obb(c, u, w, d):
    ux, uy = u; vx, vy = -uy, ux; hw, hd = w / 2, d / 2
    return [(c[0] + ux * a * hw + vx * b * hd, c[1] + uy * a * hw + vy * b * hd) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]

def sat(A, B):
    for P in (A, B):
        for i in range(4):
            x0, y0 = P[i]; x1, y1 = P[(i + 1) % 4]; nx, ny = y0 - y1, x1 - x0
            pa = [nx * x + ny * y for x, y in A]; pb = [nx * x + ny * y for x, y in B]
            if max(pa) < min(pb) or max(pb) < min(pa): return False
    return True

def in_poly(p, poly):
    x, y = p; c = False
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0: c = not c
    return c

SCHOOL_BOX = [(150, 12), (305, 12), (305, 72), (150, 72)]
SHRINE_BOX = [(88, 190), (140, 190), (142, 228), (84, 228)]
KEEP_OUT = [SCHOOL_BOX, SHRINE_BOX, STATION]

def blocked(poly):
    for p in poly + [((poly[0][0] + poly[2][0]) / 2, (poly[0][1] + poly[2][1]) / 2)]:
        x, y = p
        if not (1 < x < W - 1 and 1 < y < H - 1): return True
        if abs(y - yc(x)) < 5.5 and not (CULVERT[0] < x < CULVERT[1]): return True
        if any(in_poly(p, k) for k in KEEP_OUT): return True
        if abs(y - RAIL_Y(x)) < 5 and x < 306: return True
        if ground(x, y) > 28 and y > 180: return True
        # 시선 통로(참배 돌계단 양옆 5m) 비움
        if seg_dist(p, TORII, STAIRS_END) < 5.5: return True
        if near_lane(p, 0.4): return True
        for n_, z0, z1, xx in THROUGH:
            if abs(x - xx) < 7 and y_at(xx, z0) - 1 < y < y_at(xx, z1) + 1: return True
        for xx, n_ in OVERPASS:
            if abs(x - xx) < 4 and abs(y - RAIL_Y(xx)) < 9: return True
    return False

BLD = []
def accrete(seed=7):
    rnd = random.Random(seed)
    for l in LANES:
        if l["kind"] in ("stairs",): continue
        P = l["pts"]
        acc = 0
        for a, b in zip(P, P[1:]):
            L = math.hypot(b[0] - a[0], b[1] - a[1]); u = ((b[0] - a[0]) / L, (b[1] - a[1]) / L)
            acc += L
            while acc > 0:
                acc -= rnd.uniform(3.5, 6)
                t = rnd.random(); base = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                for side in (-1, 1):
                    if rnd.random() < 0.18: continue
                    w = rnd.uniform(5, 8.5); d = rnd.uniform(5.5, 9.5) if l["kind"] != "stair" else rnd.uniform(4.5, 7)
                    off = l["w"] / 2 + 0.6 + d / 2 + rnd.uniform(0, 1.2)
                    n = (-u[1] * side, u[0] * side)
                    ang = rnd.uniform(-0.12, 0.12); uu = (u[0] * math.cos(ang) - u[1] * math.sin(ang), u[0] * math.sin(ang) + u[1] * math.cos(ang))
                    c = (base[0] + n[0] * off, base[1] + n[1] * off)
                    poly = obb(c, uu, w, d)
                    if blocked(poly): continue
                    if any(sat(poly, q["poly"]) for q in BLD): continue
                    z = ground(*c)
                    fl = 2 if l["kind"] in ("arcade", "road") else rnd.choice([1, 2, 2, 2, 3])
                    if z > 4 and rnd.random() < 0.25: fl += 1  # 비탈 쪽은 아래로 한 층 더(벼랑 집)
                    BLD.append(dict(poly=poly, c=c, z=z, floors=fl, lane=l["name"]))
def nearest_lane(p):
    best=(1e9,None,None)
    for l in LANES:
        P=l["pts"]
        for a,b in zip(P,P[1:]):
            d=seg_dist(p,a,b)
            if d<best[0]: best=(d,l,(a,b))
    return best

def infill(n_try=40000, target=240, seed=11):
    """뒷집 채우기: 길에서 조금 떨어진 자리에 덧대어 지은 집(좁은 틈으로만 닿음)."""
    rnd = random.Random(seed)
    for _ in range(n_try):
        if len(BLD) >= target: break
        p = (rnd.uniform(2, W - 2), rnd.uniform(2, H - 2))
        d, l, (a, b) = nearest_lane(p)
        if d > 13 or l["kind"] == "stairs": continue
        L = math.hypot(b[0]-a[0], b[1]-a[1]) or 1; u = ((b[0]-a[0])/L, (b[1]-a[1])/L)
        ang = rnd.uniform(-0.25, 0.25); u = (u[0]*math.cos(ang)-u[1]*math.sin(ang), u[0]*math.sin(ang)+u[1]*math.cos(ang))
        w = rnd.uniform(4.5, 8); dd = rnd.uniform(5, 8.5)
        poly = obb(p, u, w, dd)
        if blocked(poly) or any(sat(poly, q["poly"]) for q in BLD): continue
        # 이웃과 0.9~2.5m 틈을 남겨 골목이 되게: 너무 붙으면(0.9 미만) 버림
        grown = obb(p, u, w + 1.6, dd + 1.6)
        if any(sat(grown, q["poly"]) for q in BLD) and rnd.random() < 0.7: continue
        z = ground(*p)
        fl = rnd.choice([1, 2, 2, 2, 3]) + (1 if z > 4 and rnd.random() < 0.3 else 0)
        BLD.append(dict(poly=poly, c=p, z=z, floors=fl, lane=l["name"], back=True))
def build():
    if not BLD:
        accrete(); infill()

def export(path):
    json.dump(dict(W=W, H=H, lanes=LANES, buildings=[dict(poly=b["poly"], z=round(b["z"], 2), floors=b["floors"]) for b in BLD],
                   creek=CREEK, culvert=CULVERT, rail=RAIL, station=STATION, shrine=SHRINE_C, torii=TORII, eye=EYE,
                   under=[dict(name=n, pts=p, note=t) for n, p, t in UNDER],
                   through=[dict(name=n, z0=a, z1=b, x=x) for n, a, b, x in THROUGH]), open(path, "w"), ensure_ascii=False, indent=0)

if __name__ == "__main__":
    build()
    print("lanes", len(LANES), "bld", len(BLD), "stairs len", round(STAIRS_LEN, 1), "end", STAIRS_END)
