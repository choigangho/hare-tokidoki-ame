"""朝霧町 도시 설계도 v1 — 지형 → 시대별 길 → 필지 → 건물 순으로 쌓는다.
좌표: x 동(+), z 남(+), 단위 m. 원점 = 札の辻 부근(옛 숙장 중심 동쪽).
출력: docs/design/plan/plan_v1.png (무채색 배치도), era_v1.png (시대 색), plan_v1.json, metrics_v1.txt
근거와 결정: docs/design/01_town_history.md, docs/design/02_town_plan.md
"""
import math, json, random, sys, os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.path import Path
from matplotlib.patches import Polygon as MPoly
from matplotlib import font_manager as fm

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
VER = sys.argv[2] if len(sys.argv) > 2 else "v1"
rng = random.Random(11)
X0, X1, Z0, Z1 = -340.0, 320.0, -300.0, 300.0
RES = 0.5
NX, NZ = int((X1 - X0) / RES), int((Z1 - Z0) / RES)
XS = X0 + (np.arange(NX) + 0.5) * RES
ZS = Z0 + (np.arange(NZ) + 0.5) * RES
GX, GZ = np.meshgrid(XS, ZS)

def S(t):  # smoothstep over t in [-0.5, 0.5]
    t = np.clip(t + 0.5, 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- 1. 지형
# 하안단구 3단: 저지대(범람원, y≈0.5) / 중위 단구(옛 숙장, y 7~10) / 상위 단구(학교·단지, y 20+)
def s1(x):  # 단구애 A 위 가장자리 z. 서쪽은 옛 곡류가 깎아 남쪽으로 만입
    x = np.asarray(x, float)
    return -75 + 10 * np.sin((x + 40) / 95) + 35 * np.exp(-((x + 235) / 62) ** 2)
def s2(x):  # 단구애 B 중심 z
    x = np.asarray(x, float)
    return 160 + 12 * np.sin((x - 30) / 110) - 8 * np.exp(-((x - 140) / 50) ** 2)
W1, W2 = 10.0, 34.0   # 벼랑 폭: A 6.5m 높이/10m(급, 대숲·옹벽), B 12m/34m(약 20°, 계단식 주택 가능)

RIVER = np.array([(-345, -205), (-200, -198), (-60, -190), (80, -192), (190, -182), (240, -158),
                  (266, -110), (276, -30), (274, 120), (270, 305)], float)
RIVER_OLD = np.array([(-345, -205), (-300, -175), (-268, -132), (-225, -112), (-180, -126),
                      (-150, -160), (-120, -192)], float)  # 1950년대 직강화 전 곡류

def resample(pts, step=1.0):
    pts = np.asarray(pts, float); out = [pts[0]]
    for a, b in zip(pts[:-1], pts[1:]):
        n = max(1, int(np.linalg.norm(b - a) / step))
        for k in range(1, n + 1): out.append(a + (b - a) * k / n)
    return np.array(out)

def dist_to_poly(px, pz, pts):
    pts = resample(pts, 4.0); d = np.full(px.shape, 1e9)
    for a, b in zip(pts[:-1], pts[1:]):
        ab = b - a; L2 = ab @ ab
        t = np.clip(((px - a[0]) * ab[0] + (pz - a[1]) * ab[1]) / L2, 0, 1)
        d = np.minimum(d, np.hypot(px - a[0] - t * ab[0], pz - a[1] - t * ab[1]))
    return d

D_RIV = dist_to_poly(GX, GZ, RIVER)
RIV_HW, HIGH_W = 12.0, 18.0          # 저수로 폭 24m, 마을 쪽 고수부지 18m
LEVEE_IN, LEVEE_OUT = RIV_HW + HIGH_W, RIV_HW + HIGH_W + 16   # 제방 바닥 폭 16m, 둑마루 4m
north_of_river = GZ < np.interp(GX, RIVER[:7, 0], RIVER[:7, 1])
river_ns = GX > 255  # 남북 구간: 마을 쪽은 중위 단구 절벽이라 제방 없음

def height():
    h = 0.6 + 6.5 * S((GZ - s1(GX)) / W1) + 0.012 * np.clip(GZ - s1(GX), 0, None) \
        + 12.0 * S((GZ - s2(GX)) / W2) + 0.01 * np.clip(GZ - s2(GX), 0, None)
    # 동쪽 하천 절벽: 중위 단구가 강 쪽으로 끊김
    bluff = np.clip((D_RIV - 40) / 12, 0, 1)
    h = np.where(river_ns & (GZ > -150), 0.6 + (h - 0.6) * S(bluff - 0.5), h)
    # 강 건너 산
    hill = np.clip((-232 - GZ) / 60, 0, None) ** 1.3 * 45
    h = np.where(north_of_river, 1.0 + hill, h)
    h = np.where(D_RIV < LEVEE_IN, -1.2, h)
    h = np.where(D_RIV < RIV_HW, -2.8, h)
    lv = (D_RIV >= LEVEE_IN) & (D_RIV < LEVEE_OUT) & ~river_ns & ~north_of_river
    h = np.where(lv, np.maximum(h, 4.5 - np.abs(D_RIV - (LEVEE_IN + LEVEE_OUT) / 2) * 0.45), h)
    return h
H = height()
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1))
    return float(H[j, i])

# 영역 마스크
WATER = D_RIV < RIV_HW
RIVERBED = D_RIV < LEVEE_IN
LEVEE = (D_RIV >= LEVEE_IN) & (D_RIV < LEVEE_OUT) & ~river_ns & ~north_of_river
SCARP_A = np.abs(GZ - s1(GX)) < W1 * 0.5
FOREST_N = north_of_river & (GZ < -238)

# ---------------------------------------------------------------- 2. 점유 래스터
BLK = np.zeros((NZ, NX), np.uint8)   # 0 빈 땅, 1 물/하천부지, 2 제방, 3 철도, 4 도로, 5 필지(미건축), 6 건물, 7 예약지, 8 급경사
BLD = np.zeros((NZ, NX), bool)
BLK[RIVERBED] = 1; BLK[LEVEE] = 2; BLK[SCARP_A & ~RIVERBED] = 8; BLK[FOREST_N & ~RIVERBED] = 7

def sub(poly, pad=0.0):
    poly = np.asarray(poly, float)
    x0, z0 = poly.min(0) - pad; x1, z1 = poly.max(0) + pad
    i0, i1 = max(0, int((x0 - X0) / RES)), min(NX, int((x1 - X0) / RES) + 1)
    j0, j1 = max(0, int((z0 - Z0) / RES)), min(NZ, int((z1 - Z0) / RES) + 1)
    if i0 >= i1 or j0 >= j1: return None
    pts = np.c_[GX[j0:j1, i0:i1].ravel(), GZ[j0:j1, i0:i1].ravel()]
    inside = Path(poly).contains_points(pts, radius=-2 * pad if pad else 0).reshape(j1 - j0, i1 - i0)
    return (slice(j0, j1), slice(i0, i1)), inside

def mark(poly, val):
    r = sub(poly)
    if r: s, m = r; BLK[s][m] = val
def hits(poly, bad):  # bad: set of codes
    r = sub(poly)
    if not r: return True
    s, m = r
    if not m.any(): return True
    v = BLK[s][m]
    return bool(np.isin(v, list(bad)).any())

def line_mask(pts, hw):
    pts = resample(pts, 2.0)
    x0, z0 = pts.min(0) - hw - 1; x1, z1 = pts.max(0) + hw + 1
    i0, i1 = max(0, int((x0 - X0) / RES)), min(NX, int((x1 - X0) / RES) + 1)
    j0, j1 = max(0, int((z0 - Z0) / RES)), min(NZ, int((z1 - Z0) / RES) + 1)
    d = dist_to_poly(GX[j0:j1, i0:i1], GZ[j0:j1, i0:i1], pts)
    return (slice(j0, j1), slice(i0, i1)), d < hw

ROADS = []   # dict(pts, w, kind, era, name)
SAMPLES = [] # (x, z, tx, tz) for orientation lookup
def road(pts, w, kind, era, name="", over=(0, 5, 7, 8)):
    pts = np.asarray(pts, float)
    s, m = line_mask(pts, w / 2)
    cur = BLK[s]
    sel = m & np.isin(cur, over)
    cur[sel] = 4
    ROADS.append(dict(pts=pts.tolist(), w=w, kind=kind, era=era, name=name))
    rp = resample(pts, 3.0)
    for a, b in zip(rp[:-1], rp[1:]):
        t = (b - a) / (np.linalg.norm(b - a) + 1e-9); SAMPLES.append((*((a + b) / 2), *t))
    return pts

BUILDINGS = []  # dict(poly, era, kind, floors)
WALLS = []      # 옹벽 (pts, era)
ALLEYS = []     # 깃대형 통로 polys
def building(poly, era, kind, floors=2):
    poly = np.asarray(poly, float)
    r = sub(poly)
    if not r: return False
    s, m = r
    BLK[s][m] = 6; BLD[s][m] = True
    BUILDINGS.append(dict(poly=poly.round(2).tolist(), era=era, kind=kind, floors=floors))
    return True

# ---------------------------------------------------------------- 3. 프레임 도우미
class Poly:
    def __init__(self, pts):
        self.p = resample(pts, 0.5)
        seg = np.linalg.norm(np.diff(self.p, axis=0), axis=1)
        self.s = np.r_[0, np.cumsum(seg)]; self.L = self.s[-1]
    def at(self, s):
        s = np.clip(s, 0, self.L - 1e-6); i = np.searchsorted(self.s, s) - 1; i = max(0, min(i, len(self.p) - 2))
        a, b = self.p[i], self.p[i + 1]; t = (b - a) / (np.linalg.norm(b - a) + 1e-9)
        f = (s - self.s[i]) / max(1e-9, self.s[i + 1] - self.s[i])
        return a + (b - a) * f, t
def perp(t): return np.array([-t[1], t[0]])
class Frame:  # 필지 좌표계: u 길 방향 0..w, v 길에서 안쪽 0..D
    def __init__(self, a, t, n): self.a, self.t, self.n = a, t, n
    def rect(self, u0, u1, v0, v1):
        a, t, n = self.a, self.t, self.n
        return np.array([a + t * u0 + n * v0, a + t * u1 + n * v0, a + t * u1 + n * v1, a + t * u0 + n * v1])
    def pt(self, u, v): return self.a + self.t * u + self.n * v

def R(a, b): return rng.uniform(a, b)

# ---------------------------------------------------------------- 4. 건물 레시피 (필지 안)
def r_machiya(F, w, D, era_main="edo"):
    """숙장 町家: 정면 꽉 채움, 깊은 안쪽에 안뜰·별채·창고. 일부는 시대가 바뀌어 다시 지음."""
    roll = rng.random()
    main_d = R(12, 17)
    era, kind, fl = (era_main if rng.random() < 0.3 else rng.choice(["meiji", "meiji", "taisho"])), "machiya", 2  # 메이지 대화재 뒤 재건이 다수
    if roll > 0.93: return                                         # 철거 → 월정 주차장 공백
    if roll < 0.18: era, kind, fl = "s30", "kanban", 2          # 1950~60s 看板建築로 정면만 개축
    elif roll < 0.30: era, kind, fl = "h", "narrow3", 3          # 1990s 이후 협소 3층
    elif roll < 0.36: era, kind, fl, main_d = "meiji", "ryokan", 2, R(16, 22)
    building(F.rect(0, w, 0, main_d), era, kind, fl)
    v = main_d + R(3, 5.5)
    side = rng.random() < 0.5
    if v + 5 < D and rng.random() < 0.7:
        bw = min(w - 1.2, R(4, 7)); d2 = R(5, 8)
        u0 = 0.4 if side else w - 0.4 - bw
        if rng.random() < 0.16 and D - v > 13 and w > 7.5:   # 1970s 뒤편 셋집 아파트 + 옆 통로
            aw = min(w - 2.2, 6.5)
            building(F.rect(w - aw - 0.3, w - 0.3, v, min(D - 1, v + 13)), "s45", "apart", 2)
            ALLEYS.append(F.rect(0, 1.6, main_d, min(D - 1, v + 13)).tolist())
        else:
            building(F.rect(u0, u0 + bw, v, min(D - 1, v + d2)), era_main, "hanare", 1)
            v += d2 + R(2, 4)
    if v + 6 < D and rng.random() < 0.55:
        kw = min(w - 1.0, R(4.5, 6)); u0 = w - 0.5 - kw if side else 0.5
        building(F.rect(u0, u0 + kw, D - 1 - R(6, 7.5), D - 1), "meiji", "kura", 2)

def r_shop(F, w, D, era="s40"):
    building(F.rect(0, w, 0, min(D - 2, R(10, 16))), era, "shop", rng.choice([2, 2, 3]))
    if rng.random() < 0.4: building(F.rect(0.5, min(w - 0.5, 4), D - 5, D - 1), era, "store", 1)

def r_house(F, w, D, era="s40", sb=(0.8, 2.2), gap=(0.6, 1.2), dep=(7.5, 10)):
    g0, g1 = R(*gap), R(*gap); v0 = R(*sb); d = min(D - 1.5, R(*dep))
    if w - g0 - g1 < 5 or d < 5: return
    building(F.rect(g0, w - g1, v0, v0 + d), era, "house", 2)
    if rng.random() < 0.45 and v0 + d + 4 < D:   # 下屋·증축
        ew = min(w - g0 - g1 - 1, R(3, 5)); u0 = g0 + R(0, max(0.1, w - g0 - g1 - ew))
        building(F.rect(u0, u0 + ew, v0 + d, v0 + d + R(2.5, 3.5)), "s50" if era < "s50" else era, "annex", 1)
    if rng.random() < 0.3 and D - (v0 + d) > 6:
        building(F.rect(w - g1 - 2.2, w - g1, D - 3, D - 1), era, "shed", 1)

def r_mini(F, w, D, era="s45"):
    building(F.rect(0.5, w - 0.5, R(0.6, 1.2), min(D - 0.8, R(7.5, 9.5))), era, "mini", 2)

def r_apart(F, w, D, era="s40"):
    building(F.rect(0.6, w - 0.6, R(1, 2), min(D - 1, R(7, 9))), era, "apart", 2)

def r_bar(F, w, D, era="s30"):
    building(F.rect(0, w, 0, min(D, R(7, 10))), era, "bar", 2)

def r_slope(F, w, D, era="s35"):
    building(F.rect(R(0.6, 1.2), w - R(0.6, 1.2), R(1.2, 2.5), min(D - 1, R(7, 9))), era, "slope_house", 2)

def r_farm(F, w, D, era="meiji"):
    building(F.rect(4, min(w - 4, 4 + R(14, 18)), 8, 8 + R(9, 11)), era, "noka", 2)
    building(F.rect(min(w - 12, 22), min(w - 3, 30), 6, 13), era, "naya", 1)
    if D > 30: building(F.rect(5, 11, D - 10, D - 3), era, "kura", 2)

def r_factory(F, w, D, era="s40"):
    building(F.rect(1, w - 1, 4, min(D - 2, 4 + R(14, 22))), era, "factory", 1)

# ---------------------------------------------------------------- 5. 필지 깔기
def frontage(pts, hw, side, recipe, wr, dr, sb=(0, 0), gap=(0, 0.3), zone=None, s0=0, s1_=None, prob=1.0, min_d=None, era=None):
    P = Poly(pts); s = s0 + R(0, 2); end = P.L if s1_ is None else s1_
    placed = 0
    while s < end - 3:
        w = R(*wr)
        if s + w > end: break
        p, t = P.at(s + w / 2); n = perp(t) * side
        a = p - t * w / 2 + n * (hw + R(*sb))
        ok = None
        Dmax = R(*dr); Dmin = min_d or dr[0] * 0.55
        D = Dmax
        while D >= Dmin:
            F = Frame(a, t if side > 0 else t, n)
            F = Frame(a, t, n)
            lot = F.rect(0, w, 0, D)
            c = lot.mean(0)
            if (zone is None or zone(*c)) and not hits(F.rect(0.15, w - 0.15, 0.15, D), {1, 2, 3, 4, 5, 6, 7, 8}):
                ok = (F, D); break
            D -= 2
        if ok and rng.random() < prob:
            F, D = ok
            mark(F.rect(0, w, 0, D), 5)
            if era: recipe(F, w, D, era)
            else: recipe(F, w, D)
            placed += 1
            s += w + R(*gap)
        else:
            s += 2.0
    return placed

# ---------------------------------------------------------------- 6. 시대별 길 (오래된 것부터)
# 에도 — 가도·숙장. 숙장 양 끝 枡形(직각 두 번 꺾임)
KAIDO_W = [(-345, -16), (-262, -14), (-262, -2), (-246, -2)]
KAIDO_S = [(-246, -2), (-200, 0), (-150, 0), (-100, 2), (-60, 4), (-32, 4)]
KAIDO_E = [(-32, 4), (-32, 16), (-18, 16), (40, 20), (120, 26), (200, 34), (262, 40)]
road(KAIDO_W, 5.5, "kaido", "edo", "旧街道")
road(KAIDO_S, 7.2, "kaido", "edo", "宿場")
road(KAIDO_E, 5.5, "kaido", "edo", "旧街道")
FUDA = np.array([-140.0, 0.6])   # 札の辻(고찰 게시장, 참배로·절길 분기)
# 참배로: 札の辻에서 북으로, 벼랑 A는 휘어 내려가는 坂(직선 관통 방지)
SANDO = [(-140, -2.5), (-140, -22), (-146, -30), (-147, -55), (-152, s1(-152) + 6), (-162, s1(-162) - 2), (-158, s1(-158) - 14), (-151, -120),
         (-152, -160), (-150, -168)]
road(SANDO, 5.0, "sando", "edo", "参道(坂)")
BRIDGE = [(-150, -168), (-149, -222)]
GATE = [(-149, -222), (-146, -246)]
# 절길: 참배로와 14m 어긋난 T자(喰い違い) — 남북 축이 한 줄로 뚫리지 않게
TEMPLE_RD = [(-126, 3.6), (-127, 22), (-134, 42), (-150, 62), (-156, 86), (-158, s2(-158) - 22)]
road(TEMPLE_RD, 3.6, "lane", "edo", "寺道")
CLIFF_FOOT = [(-330, s2(-330) - 20), (-250, s2(-250) - 20), (-160, s2(-160) - 21), (-60, s2(-60) - 20), (40, s2(40) - 20), (95, s2(95) - 20)]
road(CLIFF_FOOT, 3.0, "lane", "edo", "崖下の道(湧水)")
FERRY_LANE = [(-150, -150), (-110, -152), (-60, -150)]  # 둑 안쪽 옛 나루 마을 길 (둑보다 오래됨)
# 숙장 뒷길(背割り): 북쪽 필지 깊이 38m 뒤, 남쪽 40m 뒤
BACK_N = [(-246, -40), (-200, -39), (-150, -38), (-100, -37), (-50, -34), (-32, -30)]
BACK_S = [(-250, 42), (-200, 41), (-150, 42), (-100, 43), (-60, 44), (-32, 46)]

# 메이지 — 철도(단구애 A 발치, 마을 가장자리). 역은 숙장에서 동쪽으로 250m
def rail_z(x): return float(s1(x)) - 14
RAIL = [(x, rail_z(x)) for x in np.arange(-345, 171, 15)] + [(196, -112), (226, -128), (256, -142), (290, -150), (325, -152)]
RAIL = np.array(RAIL, float)
s, m = line_mask(RAIL, 5.0); BLK[s][m & ~np.isin(BLK[s], [1])] = 3
ST_X0, ST_X1 = 60, 160   # 홈 100m (4량+여유)
STATION_X = 112

# 역앞 거리(→1965 아케이드): 역 남쪽 출구(단구 위)에서 숙장 동쪽 枡形까지
EKI_S = np.array([STATION_X, float(s1(STATION_X)) + 9])
EKIMAE = [tuple(EKI_S), (85, -44), (50, -28), (14, -10), (-18, 6), (-32, 10)]
# 다이쇼 — 역 동쪽 단구 위 길
# 1950s — 하천 직강화 + 제방, 둑마루 길, 학교 고교화, 역동 구획정리
LEVEE_PTS = []
for x in np.arange(-345, 250, 10):
    zc = np.interp(x, RIVER[:7, 0], RIVER[:7, 1]); LEVEE_PTS.append((x, zc + (LEVEE_IN + LEVEE_OUT) / 2))
LEVEE_PTS = np.array(LEVEE_PTS)

def rotgrid(ox, oz, ang, us, vs):
    c, s_ = math.cos(ang), math.sin(ang)
    return lambda u, v: (ox + u * c - v * s_, oz + u * s_ + v * c)

# ---- 길 실제 깔기 순서 (나중 시대가 앞 시대 위에 덮임: 철도는 건널목/굴다리로)
road(EKIMAE, 8.0, "shotengai", "meiji", "駅前通り(アーケード)")
road(LEVEE_PTS, 4.0, "levee", "s25", "堤防道路", over=(0, 2, 5, 7, 8))
OLD_MEANDER_LANE = road(resample(RIVER_OLD[1:], 6)[::1], 3.6, "lane", "s30", "旧河道の道")
FERRY = road(FERRY_LANE, 3.0, "lane", "edo", "渡し場の道")
SCHOOL_RD = [(118, 25), (122, 80), (128, 120), (140, s2(140) - 14), (166, s2(166) + 12), (182, s2(182) + 26)]
road(SCHOOL_RD, 6.0, "street", "s25", "学校坂")
# 역동 구획정리(1955~65): 역 방향으로 기운 격자
g = rotgrid(150, -40, 0.10, 0, 0)
for k in range(4):
    road([g(-10, k * 42), g(112, k * 42)], 6.0 if k == 0 else 4.5, "street", "s30")
for k in range(4):
    road([g(k * 38, -6), g(k * 38, 130)], 4.5, "street", "s30")
# 역 남쪽 광장 → 동쪽 연결
road([tuple(EKI_S), g(-8, 0)], 6.0, "street", "taisho")
# 역 북쪽 출구(저지대) → 북쪽 마을
EKI_N = np.array([STATION_X, rail_z(STATION_X) - 9])
road([tuple(EKI_N), (112, -125), (100, -150)], 5.0, "street", "taisho", "北口通り")
road([(60, -110), (175, -110)], 3.0, "lane", "s30", "駅裏横丁")
road(BACK_N, 3.0, "lane", "edo", "北裏道")
road(BACK_S, 3.0, "lane", "edo", "南裏道")

# 1980s 우회 현도: 옛 결을 사선으로 자름
BYPASS = [(-345, 98), (-150, 88), (0, 78), (150, 66), (262, 58), (325, 54)]
road(BYPASS, 12.0, "bypass", "s60", "県道バイパス", over=(0, 4, 5, 7, 8))

# 저지대 논 격자(메이지 경지정리) → 1960~70s 무계획 택지
LOW_ANG = -0.08
gl = rotgrid(-200, -150, LOW_ANG, 0, 0)
def low_zone(x, z):
    return (z < rail_z(x) - 8) and (z > float(np.interp(x, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])) + 4) and x < 210
col_u = [0]
while col_u[-1] < 400: col_u.append(col_u[-1] + R(28, 36))
LOW_ROADS = []
def wobble(n, amp):  # 부드러운 흔들림(논두렁은 곧지 않다)
    k = rng.uniform(0, 6.28); f = rng.uniform(0.25, 0.6)
    return [amp * math.sin(k + f * i) + rng.uniform(-amp * 0.3, amp * 0.3) for i in range(n)]
for i, u in enumerate(col_u):
    if i % 2 == 0:
        vs = np.arange(-10, 130, 8); wb = wobble(len(vs), 2.5)
        pts = [gl(u + wb[k], v) for k, v in enumerate(vs)]
        pts = [p for p in pts if low_zone(*p)]
        if rng.random() < 0.3 and len(pts) > 6: pts = pts[: rng.randint(4, len(pts) - 2)]   # 막다른 길
        if len(pts) > 2: LOW_ROADS.append(road(pts, R(3.6, 4.2), "lane", "meiji", "畦道→生活道路"))
for v in [8, 58, 108]:
    us = np.arange(-20, 420, 10); wb = wobble(len(us), 3.0)
    pts = [gl(u, v + wb[k]) for k, u in enumerate(us)]
    pts = [p for p in pts if low_zone(*p)]
    if len(pts) > 2: LOW_ROADS.append(road(pts, R(2.7, 3.6), "lane", "meiji", "畦道→生活道路"))
# 미니 개발(1960~70s): 논 한 필지에 폭 4m 막다른 길(位置指定道路, 막다른 길이 35m 이하)을 내고 양쪽에 작은 집
CULS = []
for rd in list(ROADS):
    if rd["name"] != "畦道→生活道路": continue
    P = Poly(rd["pts"]); s = R(10, 30)
    while s < P.L - 10:
        p, t = P.at(s); n = perp(t) * rng.choice([-1, 1])
        L = R(22, 34); q = p + n * L
        if low_zone(*q) and low_zone(*(p + n * 6)) and rng.random() < 0.55:
            pts = [p + n * (rd["w"] / 2), q]
            if not hits(np.array([pts[0] - t * 2 + n * 1, pts[0] + t * 2 + n * 1, q + t * 2, q - t * 2]), {1, 2, 3, 4, 7, 8}):
                CULS.append(road(pts, 4.0, "cul", "s45", "位置指定道路(袋路)"))
        s += R(38, 60)

# 단구애 B 경사 주거: 등고선 골목 + 계단 3곳
SLOPE_X = (-115, 45)
CONTOUR = []
for off in (-8, 6):
    pts = [(x, float(s2(x)) + off) for x in np.arange(SLOPE_X[0], SLOPE_X[1] + 1, 6)]
    CONTOUR.append(road(pts, 1.8, "alley", "s35", "等高線の路地"))
STAIRS = []
for x in (-100, -42, 22):
    pts = [(x, float(s2(x)) - 21), (x + 2, float(s2(x)) + 22)]
    STAIRS.append(pts); road(pts, 1.8, "stairs", "s35", "階段")
# 단구애 A: 계단 + 철도 밑 보행 지하도(1968)
for x, era in ((-228, "meiji"), (20, "s45")):   # 벼랑 A 계단 추가(서쪽 만입·역 서쪽)
    road([(x, float(s1(x)) + 12), (x + 3, float(s1(x)) - 10)], 1.8, "stairs", era, "崖の階段")
for x in (-262, -196):                         # 벼랑 B 서쪽 계단
    road([(x, float(s2(x)) - 21), (x - 3, float(s2(x)) + 22)], 1.8, "stairs", "s30", "階段")
STAIR_A = [(-60, -30), (-60, float(s1(-60)) + 7), (-61, float(s1(-60)) - 8)]
road(STAIR_A, 2.0, "stairs", "s40", "崖の階段")
UNDERPASS = [(-61, float(s1(-60)) - 8), (-62, rail_z(-62) - 9)]
road(UNDERPASS, 2.5, "underpass", "s43", "地下道", over=(0, 3, 4, 5, 7, 8))
road([(-62, rail_z(-62) - 9), (-64, -140)], 3.0, "lane", "s40")
# 철도 건널목
CROSSINGS = [("踏切", -151, rail_z(-151)), ("踏切(農道)", -290, rail_z(-290)), ("地下道", -62, rail_z(-62)),
             ("橋上自由通路", STATION_X, rail_z(STATION_X)), ("ガード(築堤)", 214, -121)]
road([(214, -100), (214, -150)], 4.0, "lane", "s25", "ガード下の道", over=(0, 3, 4, 5, 7, 8))
road([(-290, rail_z(-290) + 30), (-290, rail_z(-290) - 30)], 3.0, "lane", "meiji", "農道", over=(0, 3, 4, 5, 7, 8))
# 철도가 참배로를 끊는 건널목: 참배로는 철도보다 오래됨 → 지상 건널목
s, m = line_mask(np.array(SANDO), 2.5); sel = m & (BLK[s] == 3); BLK[s][sel] = 4
s, m = line_mask(np.array([tuple(EKI_N), tuple(EKI_S)]), 5.0); BLK[s][m & np.isin(BLK[s], [0, 3, 8])] = 4

# ---------------------------------------------------------------- 7. 예약지 (큰 시설)
def rect_c(cx, cz, w, d, ang=0.0):
    c, s_ = math.cos(ang), math.sin(ang)
    return np.array([(cx + dx * c - dz * s_, cz + dx * s_ + dz * c) for dx, dz in [(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)]])
RESERVED = []
def reserve(poly, kind, label=""):
    mark(poly, 7); RESERVED.append(dict(poly=np.asarray(poly).round(2).tolist(), kind=kind, label=label))

# 用水路: 벼랑 B 아래 湧水 → 절길 옆 → 숙장 가도 측구(서쪽으로) → 서쪽 만입으로 내려가 저지대 논으로
CHANNEL = [(-160, float(s2(-160)) - 21), (-153, 62), (-136, 42), (-129, 6), (-200, 5.5), (-244, 5), (-258, -8),
           (-262, float(s1(-262)) + 8), (-255, float(s1(-255)) - 12), (-230, -150), (-190, -160)]
# 생활 시설(시선 끝 アイストップ 겸) — 필지보다 먼저 자리 잡음
reserve(rect_c(-256, 10, 5, 5), "shrine", "祠(枡形)")
reserve(rect_c(-134, -6, 3, 3), "shrine", "地蔵")
reserve(rect_c(-36, 30, 4, 4), "shrine", "庚申塔")
building(rect_c(-96, -50, 14, 12, 0.02), "s30", "sento", 1); RESERVED.append(dict(poly=rect_c(-96, -50, 14, 12).tolist(), kind="label", label="銭湯"))
reserve(rect_c(-305, 60, 26, 30), "shrine", "鎮守の杜")
reserve(rect_c(60, 92, 26, 20, -0.07), "gas", "ガソリンスタンド")
reserve(rect_c(-40, 100, 22, 26, -0.07), "parking", "コンビニ")
reserve(rect_c(-118, 120, 30, 18, 0.05), "parking", "公民館・消防団")
# 역: 홈 2면(상대식) + 구 화물 야드(→월정 주차장)
zr = rail_z(STATION_X)
reserve(rect_c(110, zr - 7.5, 100, 4), "platform"); reserve(rect_c(110, zr + 7.5, 100, 4), "platform")
building(rect_c(STATION_X, zr, 16, 26), "h", "station", 2)         # 1990s 橋上駅舎
reserve(rect_c(STATION_X, float(s1(STATION_X)) + 16, 34, 18), "plaza", "駅南口広場")
reserve(rect_c(STATION_X - 4, zr - 18, 26, 12), "plaza", "北口")
reserve(rect_c(40, zr - 14, 52, 16, 0.02), "parking", "旧貨物ヤード→月極駐車場")
building(rect_c(34, zr - 16, 16, 9), "meiji", "warehouse", 1)
# 절(단구애 B 발치, 용수)
TEMPLE = rect_c(-160, float(s2(-160)) - 30, 50, 34, 0.05)
reserve(TEMPLE, "temple", "寺")
building(rect_c(-160, float(s2(-160)) - 33, 17, 15, 0.05), "edo", "hondo", 1)
building(rect_c(-160, float(s2(-160)) - 12, 7, 4, 0.05), "edo", "sanmon", 1)
reserve(rect_c(-195, float(s2(-195)) - 2, 30, 34, 0.05), "cemetery", "墓地")
# 학교(상위 단구) — 매스만, 상세는 별도 설계
SCH = dict(x=200, z=250)
reserve(rect_c(205, 252, 150, 100), "school", "朝霧高校(別途設計)")
building(rect_c(190, 216, 74, 12), "s40", "school", 4)
building(rect_c(160, 248, 12, 44), "s50", "school", 3)
building(rect_c(255, 222, 34, 40), "s45", "gym", 1)
# 단지(1966) — 남향 판상 5층, 동 간격 30m(높이 15m의 2배, 일조)
for k in range(4):
    building(rect_c(-245, 205 + k * 26, 50, 10), "s41", "danchi", 5)
reserve(rect_c(-245, 243, 74, 112), "danchi_site", "県営団地")
# 히나단 택지(1975): 상위 단구, RC 옹벽으로 계단식
HINA = []
for r_ in range(3):
    zc = 206 + r_ * 22
    for c_ in range(8):
        xc = -150 + c_ * 15 + (r_ % 2) * 4
        if hat(xc, zc) > 17:
            HINA.append((xc, zc))
            building(rect_c(xc, zc, 8.5, 9), "s50", "house", 2)
    WALLS.append(([(-158, zc + 8.5), (-150 + 7 * 15 + 10, zc + 8.5)], "rc"))
road([(-160, 196), (-30, 196)], 4.5, "street", "s50", "ひな壇の道")
road([(-160, 218), (-30, 218)], 4.5, "street", "s50")
road([(-160, 240), (-30, 240)], 4.5, "street", "s50")
# 과수원·밭(상위 단구 나머지) → 예약
reserve(rect_c(40, 262, 90, 70), "orchard", "果樹園(旧桑畑)")
reserve(rect_c(-300, 160, 60, 40), "field", "畑")
# 옛 곡류 흔적 연못(공원)
reserve(rect_c(-232, -118, 22, 14, 0.4), "pond", "旧河道の池")
# 신사 쪽(강 북안): 문전 거리
road(BRIDGE, 6.0, "bridge", "s05", "朝霧橋", over=(0, 1, 2, 4, 7))
road(GATE, 4.5, "monzen", "edo", "門前", over=(0, 7))
s, m = line_mask(np.array([(-146, -246), (-140, -295)]), 2.0); BLK[s][m] = 4
ROADS.append(dict(pts=[(-146, -246), (-140, -295)], w=3.0, kind="stairs", era="edo", name="石段"))
road([(255, 58), (290, 56)], 12.0, "bridge", "s60", "バイパス橋", over=(0, 1, 2, 4, 7))
road([(262, 40), (285, 40)], 4.5, "bridge", "meiji", "旧橋", over=(0, 1, 2, 4, 7))

# ---------------------------------------------------------------- 8. 필지와 건물
def zone_shuku(x, z): return -248 < x < -30 and -42 < z < 46
def zone_eki(x, z): return -30 < x < 115 and -60 < z < 30
def zone_mid(x, z): return float(s1(x)) + 4 < z < float(s2(x)) - 18 and not RIVERBED[int((z - Z0) / RES), int((x - X0) / RES)]
def zone_low(x, z): return low_zone(x, z)
def zone_slope(x, z): return SLOPE_X[0] - 5 < x < SLOPE_X[1] + 5 and abs(z - float(s2(x))) < 20
def zone_upper(x, z): return z > float(s2(x)) + 18

# 숙장: 단책형(폭 5.5~11m = 3~6칸, 깊이 30~40m)
for side, back in ((-1, BACK_N), (1, BACK_S)):
    frontage(KAIDO_S, 3.6, side, r_machiya, (5.5, 11), (32, 40), zone=zone_shuku, gap=(0, 0.25))
frontage(KAIDO_W, 2.75, -1, r_machiya, (6, 11), (26, 34), zone=zone_mid, gap=(0, 0.6))
frontage(KAIDO_W, 2.75, 1, r_machiya, (6, 11), (26, 34), zone=zone_mid, gap=(0, 0.6))
# 숙장 통과 골목(뒷길로 빠지는 路地) — 필지 사이 1.6m
for x in (-226, -188, -121, -76, -48):
    for zz in ((-3.6, -38), (3.6, 42)):
        p = [(x, zz[0]), (x + R(-2, 2), zz[1])]
        s, m = line_mask(np.array(p), 0.8); sel = m & np.isin(BLK[s], [5, 6, 0]); BLK[s][sel] = 4; BLD[s][sel] = False
        ROADS.append(dict(pts=p, w=1.6, kind="roji", era="edo", name="通り抜け路地"))
# 뒷길 바깥쪽
pass  # → 블록 분할 
pass  # → 블록 분할 
# 역앞 상점가: 폭 4.5~9, 깊이 18~25, 틈 없음
for side in (-1, 1):
    frontage(EKIMAE, 4.0, side, r_shop, (4.5, 9), (18, 25), zone=lambda x, z: zone_eki(x, z) or zone_mid(x, z), gap=(0, 0.1))
# 가도 동쪽(숙장 밖): 혼재
for side in (-1, 1):
    pass  # → 블록 분할 
# 역동 격자
for rd in ROADS:
    if rd["era"] == "s30" and rd["kind"] == "street":
        for side in (-1, 1):
            pass  # → 블록 분할 
# 역동 공공시설
building(rect_c(205, -8, 30, 16, 0.10), "s35", "yakuba", 3)
building(rect_c(170, 30, 14, 12, 0.10), "s40", "post", 2)
building(rect_c(240, 70, 26, 18, 0.10), "s40", "nokyo", 2)
# 절길·벼랑 아래 길·학교길·바이패스
pass  # → 블록 분할 
pass  # → 블록 분할 
frontage(CLIFF_FOOT, 1.5, -1, lambda F, w, D: (r_farm(F, w, D, "edo") if w > 30 else r_house(F, w, D, "meiji")), (10, 14), (14, 22), zone=zone_mid, prob=0.85)
for side in (-1, 1):
    pass  # → 블록 분할 
    pass  # → 블록 분할 
# 경사 주거: 등고선 골목 위쪽, 옹벽은 시대별
for k, ln in enumerate(CONTOUR):
    for side in (-1, 1):
        frontage(ln, 0.9, side, lambda F, w, D: r_slope(F, w, D, rng.choice(["s30", "s35", "s40", "s45"])), (7, 11), (9, 12), zone=zone_slope, gap=(0.5, 2))
    WALLS.append((np.asarray(ln).tolist(), "mixed"))
# 저지대: 논 필지 단위로 운명 결정
FATES = {}
def low_recipe(F, w, D):
    c = F.pt(w / 2, D / 2); key = (int((c[0] + 400) // 32), int((c[1] + 400) // 50))
    f = FATES.setdefault(key, rng.choices(["mini", "house", "apart", "factory", "farm", "field"], [0.34, 0.26, 0.14, 0.09, 0.05, 0.12])[0])
    if f == "mini": r_mini(F, w, D, rng.choice(["s40", "s45", "s50"]))
    elif f == "house": r_house(F, w, D, rng.choice(["s35", "s40", "s45", "s55", "h"]), sb=(0.5, 2))
    elif f == "apart": r_apart(F, w, D, rng.choice(["s40", "s45"]))
    elif f == "factory": r_factory(F, w, D, "s40")
    elif f == "farm": r_house(F, w, D, "meiji", sb=(4, 6), dep=(9, 12))
for c in CULS:
    for side in (-1, 1):
        pass  # → 블록 분할 
for rd in list(ROADS):
    if rd["name"] in ("畦道→生活道路", "旧河道の道", "渡し場の道", "ガード下の道") or rd["kind"] == "lane" and rd["era"] == "s40":
        for side in (-1, 1):
            pass  # → 블록 분할 
# 역 뒤 술집 골목 + 제재소
for side in (-1, 1):
    frontage([(60, -110), (175, -110)], 1.5, side, lambda F, w, D: r_bar(F, w, D, rng.choice(["s30", "s35", "s40"])), (3.6, 5.5), (8, 10), zone=zone_low, gap=(0, 0.2))
building(rect_c(170, -132, 30, 14, -0.1), "taisho", "sawmill", 1)
building(rect_c(150, -142, 18, 10, -0.1), "taisho", "warehouse", 1)
frontage(EKI_N.tolist() and [tuple(EKI_N), (112, -125), (100, -150)], 2.5, -1, r_shop, (5, 8), (12, 16), zone=zone_low)
# 문전(강 북안)
for side in (-1, 1):
    frontage(GATE, 2.25, side, lambda F, w, D: r_machiya(F, w, D, "edo"), (6, 9), (14, 18), zone=lambda x, z: z < -200, gap=(0, 0.5))
# 히나단 외 상위: 단지 주변 몇 채
# ---------------------------------------------------------------- 9. 뒷땅 채우기(깃대형·골목 안 집)
SAMP = np.array(SAMPLES)
def nearest_road(x, z):
    d = np.hypot(SAMP[:, 0] - x, SAMP[:, 1] - z); i = int(np.argmin(d)); return SAMP[i], d[i]
ZONES = [("宿場", zone_shuku, 0.72), ("駅前", zone_eki, 0.74), ("低地", zone_low, 0.58), ("中段", lambda x, z: zone_mid(x, z) and not zone_shuku(x, z) and not zone_eki(x, z) and not zone_slope(x, z), 0.50), ("斜面", zone_slope, 0.40)]
def zone_mask(fn):
    m = np.zeros((NZ, NX), bool)
    sub_ = 4
    for j in range(0, NZ, sub_):
        for i in range(0, NX, sub_):
            if fn(XS[i], ZS[j]): m[j:j + sub_, i:i + sub_] = True
    return m
ZM = {name: zone_mask(fn) for name, fn, _ in ZONES}
def coverage(mask):
    land = mask & ~np.isin(BLK, [1, 2, 3, 7, 8])
    net = land & (BLK != 4)
    return BLD[mask].sum() / max(1, land.sum()), BLD[mask].sum() / max(1, net.sum())

# 블록 분할: 길로 둘러싸인 땅 전체를 가장 가까운 길(접도)에 따라 필지로 나눈다.
# 실제 지적처럼 ① 길 쪽 첫 켜(표필지), ② 깊은 블록은 안쪽 켜(깃대형·路地 안 셋집), ③ 더 깊으면 남은 밭.
# 구역 규칙: (간구 폭 범위, 첫 켜 깊이, 안 켜 깊이, 앞 물림, 옆 틈, 건물 깊이, 빈 필지율)
ZRULE = {"宿場": ((5.5, 9), 16, 12, 0.0, 0.0, (10, 14), 0.06),
         "駅前": ((4.5, 8), 15, 11, 0.0, 0.0, (9, 13), 0.08),
         "低地": ((6.5, 9), 12, 11, 0.8, 0.5, (7, 9.5), 0.18),
         "中段": ((7.5, 11), 14, 12, 1.2, 0.75, (7.5, 10), 0.15),
         "斜面": ((7, 10), 10, 9, 1.0, 0.75, (7, 8.5), 0.10)}
def partition():
    t0 = __import__("time").time()
    # 접도 후보: 차·사람이 다니는 길 (계단·다리·제방길 제외)
    seeds = []   # (x, z, tx, tz, s, rid, hw)
    for rid, rd in enumerate(ROADS):
        if rd["kind"] in ("bridge", "stairs", "levee", "bypass_ramp"): continue
        P = Poly(rd["pts"])
        for s_ in np.arange(0, P.L, 0.5):
            pnt, t = P.at(s_); seeds.append((pnt[0], pnt[1], t[0], t[1], s_, rid, rd["w"] / 2))
    SD = np.array(seeds)
    SID = np.full((NZ, NX), -1, np.int32)
    ii = ((SD[:, 0] - X0) / RES).astype(int); jj = ((SD[:, 1] - Z0) / RES).astype(int)
    ok = (ii >= 0) & (ii < NX) & (jj >= 0) & (jj < NZ)
    SID[jj[ok], ii[ok]] = np.nonzero(ok)[0]
    passable = np.isin(BLK, [0, 4, 5])
    # BFS(팔방) — 가장 가까운 길 샘플 번호를 퍼뜨림
    for step in range(110):
        grew = False
        for dj, di in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            src = np.roll(np.roll(SID, dj, 0), di, 1)
            new = (SID < 0) & (src >= 0) & passable
            if new.any(): SID[new] = src[new]; grew = True
        if not grew: break
    has = SID >= 0
    q = SD[np.clip(SID, 0, None)]
    dx, dz = GX - q[..., 0], GZ - q[..., 1]
    DIST = np.hypot(dx, dz) - q[..., 6]
    SIDE = np.sign(q[..., 2] * dz - q[..., 3] * dx)
    RID = q[..., 5].astype(int)
    SS = q[..., 4]
    zone_id = np.full((NZ, NX), -1, np.int8)
    names = list(ZRULE)
    for k, nm in enumerate(names):
        zone_id[ZM[nm] & (zone_id < 0)] = k
    free = has & (BLK == 0) & (zone_id >= 0) & (DIST > 0)
    # 필지 열쇠: (길, 쪽, 간구 번호, 켜)
    rr = np.random.default_rng(7)
    lot_key = np.full((NZ, NX), -1, np.int64)
    rid_jit = rr.uniform(0, 50, len(ROADS))
    band = np.zeros((NZ, NX), np.int8)
    for k, nm in enumerate(names):
        wr, D0, D1, *_ = ZRULE[nm]
        zm = free & (zone_id == k)
        wmid = (wr[0] + wr[1]) / 2
        # 간구가 일정하지 않도록 s를 휘게(분할·합필 흔적)
        sw = SS + (wr[1] - wr[0]) * 0.6 * np.sin(SS / 6.1 + rid_jit[RID]) + rid_jit[RID]
        b = np.where(DIST < D0, 0, np.where(DIST < D0 + D1, 1, 2))
        band[zm] = b[zm]
        col = np.floor(sw / np.where(b == 0, wmid, wmid * 1.6)).astype(np.int64)
        key = ((RID.astype(np.int64) * 3 + (SIDE > 0)) * 100000 + col) * 4 + b
        key = key * 8 + k
        lot_key[zm] = key[zm]
    # 필지별 건물
    flat = lot_key.ravel(); idx = np.nonzero(flat >= 0)[0]
    order = np.argsort(flat[idx], kind="stable"); idx = idx[order]; keys = flat[idx]
    cuts = np.nonzero(np.diff(keys))[0] + 1
    groups = np.split(idx, cuts)
    # 경계 침식용: 같은 필지끼리만 이웃
    def interior(g):  # 옆 틈 g칸
        m = lot_key >= 0; out = m.copy()
        for dj, di in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            for kk in range(1, g + 1):
                out &= np.roll(np.roll(lot_key, dj * kk, 0), di * kk, 1) == lot_key
        return out
    INT = {0: np.ones((NZ, NX), bool), 1: interior(1), 2: interior(2)}
    nlot = nb = 0; LOTS.clear(); stat = {}
    for g in groups:
        if len(g) < 40: continue          # 10m² 미만 자투리
        key = flat[g[0]]; k = int(key % 8); b = int((key // 8) % 4); nm = names[k]
        wr, D0, D1, sb, gap, dep, vac = ZRULE[nm]
        jj_, ii_ = np.divmod(g, NX)
        area = len(g) * RES * RES; nlot += 1
        LOTS.append(dict(zone=nm, band=b, area=round(area, 1), x=float(GX[jj_, ii_].mean()), z=float(GZ[jj_, ii_].mean())))
        d = DIST[jj_, ii_]
        if b == 2 or rr.random() < vac or area < 35:
            BLK[jj_, ii_] = 5; LOTS[-1]["use"] = "vacant" if b < 2 else "field"; continue
        d0 = d.min()
        lo = d0 + (sb if b == 0 else rr.uniform(0.8, 2.0)); hi = lo + rr.uniform(*dep) * (1.0 if b == 0 else 0.9)
        gcell = int(round(gap / RES)) if b == 0 else max(1, int(round(gap / RES)))
        inn = INT[min(gcell, 2)][jj_, ii_]
        sel = (d >= lo) & (d <= hi) & inn
        BLK[jj_, ii_] = 5
        if sel.sum() * RES * RES < 22: LOTS[-1]["use"] = "vacant"; continue
        sid0 = SID[jj_[sel][0], ii_[sel][0]]; t = SD[sid0, 2:4]; n = perp(t)
        def rect_of(m_):
            px, pz = GX[jj_[m_], ii_[m_]], GZ[jj_[m_], ii_[m_]]
            u = px * t[0] + pz * t[1]; v = px * n[0] + pz * n[1]
            u0, u1 = np.percentile(u, [1, 99]); v0, v1 = np.percentile(v, [1, 99])
            if u1 - u0 < 3 or v1 - v0 < 3: return None
            umax = wr[1] * (1.25 if b == 0 else 1.1)   # 큰 필지라도 집 한 채 폭을 넘지 않게
            if u1 - u0 > umax: c_ = rr.uniform(u0 + umax / 2, u1 - umax / 2); u0, u1 = c_ - umax / 2, c_ + umax / 2
            v1 = min(v1, v0 + dep[1] * 1.2)
            return np.array([t * a_ + n * b_ for a_, b_ in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))])
        kinds = {"宿場": "machiya", "駅前": "shop", "低地": "mini", "中段": "house", "斜面": "slope_house"}
        era = {"宿場": ["s30", "s40", "s50", "h"], "駅前": ["taisho", "s30", "s40", "s55"], "低地": ["s40", "s45", "s50", "s55", "h"],
               "中段": ["meiji", "s30", "s35", "s40", "s55", "h"], "斜面": ["s35", "s40", "s45"]}[nm]
        LOTS[-1]["use"] = "built"; LOTS[-1]["era"] = e_ = rr.choice(era) if b == 0 else rr.choice(era[-3:])
        kd = kinds[nm] if b == 0 else "backhouse"
        if nm == "低地" and rr.random() < 0.12: kd = "apart"
        if nm == "中段" and b == 0 and rr.random() < 0.08: kd = "apart"
        poly = rect_of(sel)
        if poly is None: LOTS[-1]["use"] = "vacant"; continue
        building(poly, e_, kd, 3 if kd == "machiya" and rr.random() < 0.1 else 2)
        if rr.random() < 0.35:   # 뒤쪽 下屋·물치·증축
            sel2 = (d > hi + 1.0) & (d < hi + 1.0 + rr.uniform(2.5, 4)) & inn
            if sel2.sum() > 12:
                p2 = rect_of(sel2)
                if p2 is not None: building(p2, "s50" if e_ < "s50" else e_, "annex", 1)
        nb += 1; stat[nm] = stat.get(nm, 0) + 1
    # 안 켜 필지 접근: 첫 켜 필지 경계를 따라 폭 1.6m 路地를 낸다
    nal = 0
    for g in groups:
        if len(g) < 40: continue
        key = flat[g[0]]
        if int((key // 8) % 4) != 1: continue
        jj_, ii_ = np.divmod(g, NX)
        cx, cz = GX[jj_, ii_].mean(), GZ[jj_, ii_].mean()
        sid = SID[int((cz - Z0) / RES), int((cx - X0) / RES)]
        if sid < 0: continue
        x, z, tx, tz, s_, rid, hw = SD[sid]
        # 필지 가장자리 쪽으로 옮긴 길 위 점에서 필지 중심까지
        off = rr.choice([-1, 1]) * rr.uniform(2, 4)
        a = np.array([x + tx * off, z + tz * off]); bpt = np.array([cx, cz])
        s2_, mm = line_mask(np.array([a, bpt]), 0.8)
        sel = mm & np.isin(BLK[s2_], [0, 5, 6])
        BLK[s2_][sel] = 4; BLD[s2_][sel] = False
        ALLEYS.append([a.tolist(), bpt.tolist()]); nal += 1
    from collections import Counter as _C
    print(_C((l["zone"], l["band"], l.get("use")) for l in LOTS).most_common(30))
    ar = np.array([l["area"] for l in LOTS]); print("area pct", np.percentile(ar, [10, 50, 90]).round())
    print(f"partition: lots {nlot}, built {nb} {stat}, alleys {nal}, {__import__('time').time() - t0:.0f}s")
    return SID, DIST, band
LOTS = []
LOT_SID, LOT_DIST, LOT_BAND = partition()

# ---------------------------------------------------------------- 10. 측정
def sightlines(mask_name):
    m = ZM[mask_name]; out = []
    for rd in ROADS:
        if rd["kind"] in ("bypass", "levee", "bridge"): continue
        P = Poly(rd["pts"])
        for s in np.arange(2, P.L - 2, 6):
            p, t = P.at(s)
            i, j = int((p[0] - X0) / RES), int((p[1] - Z0) / RES)
            if not (0 <= i < NX and 0 <= j < NZ) or not m[j, i]: continue
            for dirv in (t, -t):
                for ang in (0.0,):
                    q = p.copy(); L = 0
                    while L < 400:
                        q = q + dirv * 1.0; L += 1
                        ii, jj = int((q[0] - X0) / RES), int((q[1] - Z0) / RES)
                        if not (0 <= ii < NX and 0 <= jj < NZ): break
                        if BLK[jj, ii] in (5, 6, 8): break   # 건물·벼랑·필지 경계(블록 담 1.2~1.8m ≥ 눈높이 근처)
                    out.append(L)
    return np.array(out) if out else np.array([0])

lines = [f"朝霧町 설계도 {VER} 측정", f"건물 {len(BUILDINGS)}동, 길 {len(ROADS)}개", "",
         "구역 | 목표(순) | 건폐율 총(길 포함) | 순(길 제외) | 직선 시야 중앙값 | 90%"]
for name, fn, target in ZONES:
    g_, n_ = coverage(ZM[name]); sl = sightlines(name)
    lines.append(f"{name} | {target:.0%} | {g_:.0%} | {n_:.0%} | {np.median(sl):.0f} m | {np.percentile(sl, 90):.0f} m")
from collections import Counter
lines += ["", "시대별 건물 수: " + ", ".join(f"{k}:{v}" for k, v in sorted(Counter(b['era'] for b in BUILDINGS).items())),
          "유형별: " + ", ".join(f"{k}:{v}" for k, v in Counter(b['kind'] for b in BUILDINGS).most_common())]
open(f"{OUT}/metrics_{VER}.txt", "w").write("\n".join(lines)); print("\n".join(lines))

json.dump(dict(version=VER, bounds=[X0, X1, Z0, Z1], roads=ROADS, buildings=BUILDINGS, reserved=RESERVED,
               walls=[dict(pts=np.asarray(p).tolist(), kind=k) for p, k in WALLS], alleys=ALLEYS,
               crossings=CROSSINGS, rail=RAIL.tolist(), river=RIVER.tolist(), river_old=RIVER_OLD.tolist()),
          open(f"{OUT}/plan_{VER}.json", "w"), ensure_ascii=False, default=float)

# ---------------------------------------------------------------- 11. 그리기
for fpath in ["/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc", "/System/Library/Fonts/AppleSDGothicNeo.ttc"]:
    try: fm.fontManager.addfont(fpath)
    except Exception: pass
plt.rcParams["font.family"] = ["Hiragino Sans", "Apple SD Gothic Neo"]
ERA_COL = {"edo": "#7a3b2e", "meiji": "#b5651d", "taisho": "#c99a2e", "s05": "#c99a2e", "s25": "#5b8c3a", "s30": "#5b8c3a",
           "s35": "#3f7f8c", "s40": "#3f6fb5", "s41": "#3f6fb5", "s43": "#3f6fb5", "s45": "#6a4fb5", "s50": "#9b4fb5",
           "s55": "#b54f8a", "s60": "#888888", "h": "#bbbbbb"}
ERA_NAME = [("edo", "에도"), ("meiji", "메이지"), ("taisho", "다이쇼~쇼와 초"), ("s30", "1950s"), ("s35", "1960 전후"),
            ("s40", "1960s 중반"), ("s45", "1970 전후"), ("s50", "1970s"), ("s55", "1980 전후"), ("s60", "1980s"), ("h", "1990s~")]

def draw(colored, path):
    fig = plt.figure(figsize=(16.5, 15), dpi=110)
    ax = fig.add_axes([0, 0, 1, 1]); ax.set_xlim(X0, X1); ax.set_ylim(Z1, Z0); ax.set_aspect("equal"); ax.axis("off")
    # 음영 기복
    gz, gx = np.gradient(H, RES)
    shade = np.clip(0.5 + (-gx * 0.7 - gz * 0.7) * 0.25, 0, 1)
    base = 0.93 + 0.06 * (shade - 0.5)
    img = np.dstack([base] * 3)
    img[RIVERBED] = [0.86, 0.86, 0.86]; img[WATER] = [0.78, 0.80, 0.82] if not colored else [0.70, 0.82, 0.92]
    img[FOREST_N & ~RIVERBED] = [0.87, 0.88, 0.86]
    ax.imshow(img, extent=(X0, X1, Z1, Z0), interpolation="bilinear")
    ax.contour(GX[::4, ::4], GZ[::4, ::4], H[::4, ::4], levels=np.arange(-2, 60, 2), colors="#b8b6ae", linewidths=0.35)
    ax.contour(GX[::4, ::4], GZ[::4, ::4], H[::4, ::4], levels=np.arange(0, 60, 10), colors="#8e8c84", linewidths=0.7)
    # 벼랑 표시(급경사 해칭)
    ax.contourf(GX[::2, ::2], GZ[::2, ::2], SCARP_A[::2, ::2].astype(float), levels=[0.5, 1.5], colors="none", hatches=["||||"], alpha=0)
    for r_ in RESERVED:
        fc = {"platform": "#d8d6cf", "plaza": "#f4f3ef", "parking": "#e6e4dd", "temple": "#ecebe6", "cemetery": "#e2e1dc",
              "school": "#efeee9", "danchi_site": "#f1f0ec", "orchard": "#e9eae4", "field": "#e9eae4", "pond": "#cfd3d6", "shrine": "#d9d7cf", "gas": "#e0ded6", "label": "none"}.get(r_["kind"], "#eee")
        ax.add_patch(MPoly(r_["poly"], closed=True, fc=fc, ec="#9c9a92", lw=0.5, ls=(0, (2, 2))))
    # 길
    for rd in ROADS:
        p = np.array(rd["pts"])
        lw = rd["w"] / (X1 - X0) * 16.5 * 72 * 1.0
        col = "white"
        if colored: col = ERA_COL.get(rd["era"], "#999")
        if rd["kind"] == "stairs":
            ax.plot(p[:, 0], p[:, 1], color="#555", lw=lw + 0.6, solid_capstyle="butt")
            ax.plot(p[:, 0], p[:, 1], color="white", lw=lw, ls=(0, (0.6, 0.6)), solid_capstyle="butt")
            continue
        if rd["kind"] == "underpass":
            ax.plot(p[:, 0], p[:, 1], color="#333", lw=lw + 0.6, ls=(0, (2, 1)))
            continue
        ax.plot(p[:, 0], p[:, 1], color="#8f8d86", lw=lw + 0.9, solid_capstyle="round", zorder=2)
        ax.plot(p[:, 0], p[:, 1], color=col if colored else "white", lw=lw, solid_capstyle="round", zorder=3, alpha=0.9 if colored else 1)
    for al in ALLEYS:
        p = np.array(al)
        if p.shape[0] == 2:
            ax.plot(p[:, 0], p[:, 1], color="white", lw=1.6 / (X1 - X0) * 16.5 * 72, zorder=3)
        else:
            ax.add_patch(MPoly(p, closed=True, fc="white", ec="none", zorder=3))
    # 옛 물길(점선)
    ax.plot(RIVER_OLD[:, 0], RIVER_OLD[:, 1], color="#7f8a92", lw=1.0, ls=(0, (4, 3)), zorder=4)
    ch = np.array(CHANNEL); ax.plot(ch[:, 0], ch[:, 1], color="#6f8090", lw=1.3, ls=(0, (1.5, 1.2)), zorder=6)
    # 철도
    ax.plot(RAIL[:, 0], RAIL[:, 1], color="#222", lw=4.2, zorder=5)
    ax.plot(RAIL[:, 0], RAIL[:, 1], color="white", lw=1.6, ls=(0, (5, 5)), zorder=6)
    # 건물
    for b in BUILDINGS:
        fc = ERA_COL.get(b["era"], "#555") if colored else ("#3a3936" if b["floors"] <= 2 else "#1d1c1a")
        ax.add_patch(MPoly(b["poly"], closed=True, fc=fc, ec="#111" if colored else "none", lw=0.3, zorder=7))
    # 옹벽
    for p, k in WALLS:
        p = np.array(p); ax.plot(p[:, 0], p[:, 1] + 1.2, color="#000", lw=0.9, zorder=8)
    # 라벨
    def lab(x, z, s, size=11, w="normal", c="#222"):
        ax.text(x, z, s, fontsize=size, ha="center", va="center", color=c, weight=w, zorder=10,
                bbox=dict(fc="white", ec="none", alpha=0.65, pad=0.6))
    lab(-60, -212, "朝霧川", 14, "bold")
    lab(-150, -268, "朝霧神社 ↑ 石段", 11)
    lab(-139, -232, "門前", 9)
    lab(-150, -194, "朝霧橋", 9)
    lab(-140, 18, "宿場(旧街道)", 13, "bold")
    lab(-140, -10, "札の辻", 9)
    lab(-262, 8, "枡形", 9); lab(-25, 25, "枡形", 9)
    lab(40, -2, "駅前通り(アーケード)", 11, "bold")
    lab(STATION_X, zr + 1, "朝霧駅", 11, "bold")
    lab(STATION_X, float(s1(STATION_X)) + 16, "南口(段丘上)", 8)
    lab(STATION_X - 4, zr - 20, "北口(低地)", 8)
    lab(118, -116, "駅裏横丁", 8)
    lab(40, zr - 30, "旧貨物ヤード", 8)
    lab(-60, -135, "低地(1960~70s 宅地化)", 12, "bold")
    lab(-232, -98, "旧河道の池", 8)
    for r_ in RESERVED:
        if r_["label"] and r_["kind"] in ("shrine", "gas", "label", "parking"):
            c_ = np.array(r_["poly"]).mean(0); lab(c_[0] + 6, c_[1] - 5, r_["label"], 6.5)
    lab(-160, float(s2(-160)) - 50, "寺・湧水", 9)
    lab(-35, 160, "斜面住宅(段丘崖B)", 11, "bold")
    lab(-90, 250, "ひな壇住宅地(1975)", 10)
    lab(-245, 296 - 10, "県営団地(1966)", 10)
    lab(205, 300 - 12, "朝霧高校(別途設計)", 10)
    lab(40, 262, "果樹園(旧桑畑)", 9)
    lab(200, -20, "役場", 9); lab(240, 92, "農協", 9)
    lab(10, 86, "県道バイパス(1980s)", 10)
    lab(-60, -60, "地下道↓", 8)
    lab(-151, rail_z(-151) - 1, "踏切", 8)
    lab(214, -133, "ガード", 8)
    lab(-300, -64, "段丘崖A(6.5m)", 9, c="#555")
    lab(-300, s2(-300) + 2, "段丘崖B(12m)", 9, c="#555")
    lab(150, 50, "駅東(区画整理1960)", 9)
    # 축척
    ax.plot([200, 300], [285, 285], color="#222", lw=2); lab(250, 278, "100 m", 9)
    if colored:
        for k, (e, nm) in enumerate(ERA_NAME):
            ax.add_patch(MPoly(rect_c(-325, -285 + k * 9, 6, 6), closed=True, fc=ERA_COL[e], ec="#111", lw=0.3, zorder=11))
            ax.text(-319, -285 + k * 9, nm, fontsize=9, va="center", zorder=11)
    fig.savefig(path); plt.close(fig)

draw(False, f"{OUT}/plan_{VER}.png")
draw(True, f"{OUT}/era_{VER}.png")
print("ok")
