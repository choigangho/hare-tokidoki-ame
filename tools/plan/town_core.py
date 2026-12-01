"""朝霧町 압축 코어(약 300 m) 설계도 — v5~. D4(시야 기준)·D5(300 m 코어) 반영.
좌표: x 동(+), z 남(+), m. 원점 = 숙장 중심 부근. 북쪽(−z)이 강.
실행: python3 tools/plan/town_core.py docs/design/plan v5
근거: docs/design/01_town_history.md, docs/design/02_town_plan.md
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
VER = sys.argv[2] if len(sys.argv) > 2 else "v5"
rng = random.Random(11)
X0, X1, Z0, Z1 = -160.0, 160.0, -200.0, 235.0   # 남쪽은 상위 단구의 학교·운동장까지
RES = 0.5
NX, NZ = int((X1 - X0) / RES), int((Z1 - Z0) / RES)
XS = X0 + (np.arange(NX) + 0.5) * RES
ZS = Z0 + (np.arange(NZ) + 0.5) * RES
GX, GZ = np.meshgrid(XS, ZS)

def S(t):
    t = np.clip(t + 0.5, 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- 1. 지형 (압축: 저지대 40m / 중위 단구 130m / 상위는 가장자리)
def s1(x):  # 단구애 A 위 가장자리. 서쪽은 옛 곡류가 깎은 작은 만입
    x = np.asarray(x, float)
    return -66 + 4 * np.sin((x + 30) / 60) + 14 * np.exp(-((x + 118) / 34) ** 2)
def s2(x):  # 단구애 B 중심
    x = np.asarray(x, float)
    return 86 + 6 * np.sin((x - 20) / 70)
W1, W2 = 10.0, 34.0   # A 6.5m/10m, B 12m/34m

RIVER = np.array([(-170, -172), (-80, -168), (0, -170), (80, -174), (170, -170)], float)
RIVER_OLD = np.array([(-170 + 110 * (1 - math.cos(a)) * 0.55, -150 + 48 * math.sin(a)) for a in np.linspace(0, math.pi, 13)], float)  # 직강화 전 곡류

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
RIV_HW, HIGH_W = 12.0, 12.0
LEVEE_IN, LEVEE_OUT = RIV_HW + HIGH_W, RIV_HW + HIGH_W + 14
north_of_river = GZ < np.interp(GX, RIVER[:, 0], RIVER[:, 1])
def height():
    h = 0.6 + 6.5 * S((GZ - s1(GX)) / W1) + 0.012 * np.clip(GZ - s1(GX), 0, None) \
        + 12.0 * S((GZ - s2(GX)) / W2) + 0.01 * np.clip(GZ - s2(GX), 0, None)
    hill = np.clip((-196 - GZ) / 30, 0, None) ** 1.3 * 30
    h = np.where(north_of_river, 1.0 + hill, h)
    h = np.where(D_RIV < LEVEE_IN, -1.2, h)
    h = np.where(D_RIV < RIV_HW, -2.8, h)
    lv = (D_RIV >= LEVEE_IN) & (D_RIV < LEVEE_OUT) & ~north_of_river
    h = np.where(lv, np.maximum(h, 4.5 - np.abs(D_RIV - (LEVEE_IN + LEVEE_OUT) / 2) * 0.55), h)
    return h
H = height()
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1))
    return float(H[j, i])
WATER = D_RIV < RIV_HW
RIVERBED = D_RIV < LEVEE_IN
LEVEE = (D_RIV >= LEVEE_IN) & (D_RIV < LEVEE_OUT) & ~north_of_river
SCARP_A = np.abs(GZ - s1(GX)) < W1 * 0.5
FOREST_N = north_of_river & ~RIVERBED
# ---------------------------------------------------------------- 2. 점유 래스터
BLK = np.zeros((NZ, NX), np.uint8)   # 0 빈 땅, 1 물/하천부지, 2 제방, 3 철도, 4 도로, 5 필지(미건축), 6 건물, 7 예약지, 8 급경사
BLD = np.zeros((NZ, NX), bool)
BLK[RIVERBED] = 1; BLK[LEVEE] = 2; BLK[SCARP_A & ~RIVERBED] = 8; BLK[FOREST_N] = 7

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

# ---------------------------------------------------------------- 6. 길 (오래된 것부터)
def rotgrid(ox, oz, ang):
    c, s_ = math.cos(ang), math.sin(ang)
    return lambda u, v: (ox + u * c - v * s_, oz + u * s_ + v * c)
def rect_c(cx, cz, w, d, ang=0.0):
    c, s_ = math.cos(ang), math.sin(ang)
    return np.array([(cx + dx * c - dz * s_, cz + dx * s_ + dz * c) for dx, dz in [(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)]])
RESERVED = []
def reserve(poly, kind, label=""):
    mark(poly, 7); RESERVED.append(dict(poly=np.asarray(poly).round(2).tolist(), kind=kind, label=label))

# 에도 — 가도·숙장. 완만한 꺾임 3곳(가도는 곧지 않다). 서쪽은 지도 밖으로, 동쪽 끝 枡形
KAIDO_S = [(-165, -9), (-118, -6), (-78, -7), (-40, -4), (-2, -2), (30, 0), (48, 0)]
MASU = [(48, 0), (48, 13), (62, 13)]
KAIDO_E = [(62, 13), (100, 16), (165, 22)]
road(KAIDO_S, 6.0, "kaido", "edo", "宿場")
road(MASU, 5.0, "kaido", "edo", "枡形")
road(KAIDO_E, 5.0, "kaido", "edo", "旧街道")
FUDA = (-40, -4)
# 참배로: 札の辻 → 북. 벼랑 A는 휘어 내려가는 坂, 철도는 건널목, 제방 넘어 다리
SANDO = [(-40, -7), (-40, -24), (-47, -31), (-48, -50), (-56, float(s1(-56)) + 4), (-72, float(s1(-72)) + 1),
         (-88, float(s1(-88)) - 2), (-98, float(s1(-98)) - 6), (-100, -90), (-102, -108), (-104, -128), (-104, -150)]
road(SANDO, 4.5, "sando", "edo", "参道(坂)")
# 절길: 14m 어긋난 T자(喰い違い) → 벼랑 B 아래 절·湧水
TEMPLE_RD = [(-26, -2), (-27, 16), (-33, 32), (-44, 44), (-50, float(s2(-50)) - 36)]
road(TEMPLE_RD, 3.6, "lane", "edo", "寺道")
# 벼랑 아랫길: 절 경내를 돌아 휘고(경내 앞에서 꺾임), 동쪽은 계단마다 살짝 꺾임
CLIFF_FOOT = [(-165, float(s2(-165)) - 21), (-100, float(s2(-100)) - 20), (-80, float(s2(-80)) - 22),
              (-74, float(s2(-74)) - 36), (-30, float(s2(-30)) - 36), (-24, float(s2(-24)) - 21), (30, float(s2(30)) - 22), (60, float(s2(60)) - 18), (95, float(s2(95)) - 21), (165, float(s2(165)) - 19)]
road(CLIFF_FOOT, 3.0, "lane", "edo", "崖下の道(湧水)")
# 背割り 뒷길: 필지 깊이 30m 뒤 (북쪽은 벼랑 A까지 여유가 적어 28m)
# 뒷길은 한 줄로 이어지지 않는다: 필지 깊이가 집집마다 달라 6~9m씩 어긋나며(クランク) 이어짐
BACK_N = [(-96, -44), (-70, -46), (-64, -41), (-20, -40), (-14, -36), (4, -35)]
BACK_S = [(-165, 27), (-104, 26), (-98, 34), (-62, 35), (-56, 27), (-8, 28), (-2, 36), (38, 37)]
road(BACK_N, 2.7, "lane", "edo", "北裏道")
road(BACK_S, 2.7, "lane", "edo", "南裏道")

# 메이지 — 철도: 단구애 A 발치(지상). 역은 동쪽, 숙장에서 약 130m
def rail_z(x): return -82.0 + 0.012 * x   # 메이지 지방선: 반경 300m 이상 → 코어 안에서는 거의 직선
RAIL = np.array([(x, rail_z(x)) for x in np.arange(-165, 166, 6)], float)
s, m = line_mask(RAIL, 5.0); BLK[s][m & ~np.isin(BLK[s], [1])] = 3
STATION_X = 98
zr = rail_z(STATION_X)
EKI_S = (STATION_X, float(s1(STATION_X)) + 9)
EKI_N = (STATION_X, zr - 10)
# 역앞 거리(1965 아케이드): 남쪽 출구 → 숙장 동쪽. 간구 4~8m 혼재, 横丁 2곳
EKIMAE = [EKI_S, (74, -44), (44, -28), (16, -16), (10, -4)]
road(EKIMAE, 7.0, "shotengai", "meiji", "駅前通り(アーケード)")
for a, b in (((60, -36), (72, -20)), ((30, -22), (24, -38))):
    road([a, b], 2.2, "roji", "s30", "横丁")
road([(72, -20), (86, -24), (92, -8)], 3.0, "lane", "s30", "アーケード裏")
# 제방·둑마루 길(1950s 직강화)
LEVEE_PTS = np.array([(x, float(np.interp(x, RIVER[:, 0], RIVER[:, 1])) + (LEVEE_IN + LEVEE_OUT) / 2) for x in np.arange(-165, 166, 8)])
road(LEVEE_PTS, 4.0, "levee", "s25", "堤防道路", over=(0, 2, 5, 7, 8))
road([(-104, -150), (-104, -205)], 6.0, "bridge", "s05", "朝霧橋", over=(0, 1, 2, 4, 7))
# 저지대: 옛 곡류 길 + 논두렁 격자 → 1960~70s 택지
road(resample(RIVER_OLD, 5), 3.4, "lane", "s30", "旧河道の道")
def low_zone(x, z):
    return z < rail_z(x) - 7 and z > float(np.interp(x, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])) + 4
RAILSIDE = [(-165, rail_z(-165) - 8), (-100, rail_z(-100) - 8), (-70, rail_z(-70) - 8), (-64, rail_z(-64) - 15), (-10, rail_z(-10) - 15), (-4, rail_z(-4) - 8), (60, rail_z(60) - 8)]
road(RAILSIDE, 3.0, "lane", "meiji", "線路際の道")
def wob(a, n):
    k = rng.uniform(0, 6.28); return [a * math.sin(k + 0.5 * i) for i in range(n)]
gl = rotgrid(-90, -110, -0.06)
for u in (-30, 2, 36, 66, 98, 128):
    vs = np.arange(-30, 40, 6); wb = wob(2.0, len(vs))
    pts = [gl(u + wb[i], v) for i, v in enumerate(vs)]; pts = [p for p in pts if low_zone(*p)]
    if u in (2, 98): pts = pts[: max(3, len(pts) // 2)]        # 막다른 논두렁
    if len(pts) > 2: road(pts, 3.2, "lane", "meiji", "畦道→生活道路")
for x0, z0, L in ((-100, -118, 26), (20, -120, 24), (140, -118, 22)):
    road([(x0, z0), (x0 + 1, z0 + L)], 4.0, "cul", "s45", "位置指定道路(袋路)")
# 역 북쪽(저지대): 북구 거리·역 뒤 술집 골목·옛 화물 야드
road([EKI_N, (100, -112), (96, -128)], 5.0, "street", "taisho", "北口通り")
road([(62, -100), (140, -102)], 2.5, "lane", "s30", "駅裏横丁")
# 단구애 A 연결: 서쪽 만입 계단, 보행 지하도(1968)
road([(-118, float(s1(-118)) + 10), (-114, float(s1(-118)) - 9)], 1.8, "stairs", "meiji", "崖の階段")
UNDER = [(10, float(s1(10)) + 6), (10, rail_z(10) - 9)]
road([(10, -31), UNDER[0]], 2.4, "lane", "s40")
road(UNDER, 2.5, "underpass", "s43", "地下道", over=(0, 3, 4, 5, 7, 8))
road([UNDER[1], (12, -118)], 3.0, "lane", "s40")
s, m = line_mask(np.array(SANDO), 2.3); BLK[s][m & (BLK[s] == 3)] = 4
s, m = line_mask(np.array([EKI_N, EKI_S]), 4.0); BLK[s][m & np.isin(BLK[s], [0, 3, 8])] = 4
ROADS.append(dict(pts=[list(EKI_N), list(EKI_S)], w=4.0, kind="bridge", era="h", name="橋上自由通路"))
CROSSINGS = [("踏切", -100, rail_z(-100)), ("地下道", 10, rail_z(10)), ("橋上自由通路", STATION_X, zr)]
# 단구애 B: 경사 주거 등고선 골목(휘어짐) + 지그재그 계단, 학교 비탈길
SLOPE_X = (-20, 125)
CONTOUR = []
for off, amp in ((-7, 1.5), (7, 2.0)):
    xs_ = np.arange(SLOPE_X[0], SLOPE_X[1] + 1, 5); wb = wob(amp, len(xs_))
    kink = [((x - SLOPE_X[0]) // 35) % 2 * 3.0 for x in xs_]   # 35m마다 3m 어긋남(옹벽 돌출)
    pts = [(x, float(s2(x)) + off + wb[i] + kink[i]) for i, x in enumerate(xs_)] + [(140, float(s2(140)) + off * 0.4)]
    CONTOUR.append(road(pts, 1.8, "alley", "s35", "等高線の路地"))
for x in (-5, 52, 108):
    zb = float(s2(x))
    road([(x, zb - 21), (x + 3, zb - 7), (x - 2, zb - 6), (x + 2, zb + 7), (x - 1, zb + 22)], 1.6, "stairs", "s35", "階段")
road([(-128, float(s2(-128)) - 20), (-130, float(s2(-130)) + 6)], 2.4, "stairs", "edo", "鎮守の石段")
road([(140, float(s2(140)) - 20), (150, float(s2(150)) + 2), (132, float(s2(132)) + 22)], 5.0, "street", "s25", "学校坂")
UPPER_RD = [(-165, float(s2(-165)) + 24), (-60, float(s2(-60)) + 23), (40, float(s2(40)) + 24), (165, float(s2(165)) + 24)]
road(UPPER_RD, 4.5, "street", "s50", "上段の道")
# 用水路: 湧水 → 절길 옆 → 가도 측구(서쪽) → 만입으로 내려가 저지대
CHANNEL = [(-56, float(s2(-56)) - 6), (-48, float(s2(-48)) - 30), (-43, 44), (-30, 30), (-24, 2), (-80, -2.5), (-130, -4), (-150, -12),
           (-128, float(s1(-128)) + 6), (-124, float(s1(-124)) - 12), (-112, -104), (-90, -116)]

# ---------------------------------------------------------------- 7. 예약지·시설 (시선 끝 アイストップ)
reserve(rect_c(STATION_X - 2, zr - 7.0, 80, 3.5), "platform"); reserve(rect_c(STATION_X - 2, zr + 7.0, 80, 3.5), "platform")
building(rect_c(STATION_X, zr, 14, 24), "h", "station", 2)       # 1990s 橋上駅舎
reserve(rect_c(STATION_X + 6, float(s1(STATION_X)) + 16, 28, 14), "plaza", "南口(段丘上)")
reserve(rect_c(STATION_X + 14, zr - 18, 22, 10), "plaza", "北口(低地)")
reserve(rect_c(40, zr - 14, 40, 12, 0.02), "parking", "旧貨物ヤード→月極駐車場")
reserve(rect_c(130, float(s1(130)) + 20, 22, 14), "parking", "駐輪場")
building(rect_c(28, zr - 15, 14, 8), "meiji", "warehouse", 1)
building(rect_c(130, -118, 24, 12, -0.05), "taisho", "sawmill", 1)
reserve(rect_c(-110, -104, 20, 9, 0.0), "pond", "旧河道の池")
TEMPLE = rect_c(-52, float(s2(-52)) - 18, 40, 30, 0.04); reserve(TEMPLE, "temple", "寺・湧水")
building(rect_c(-52, float(s2(-52)) - 12, 15, 12, 0.04), "edo", "hondo", 1)
building(rect_c(-50, float(s2(-50)) - 32, 6, 3, 0.04), "edo", "sanmon", 1)
reserve(rect_c(-52, float(s2(-52)) + 8, 36, 16, 0.04), "cemetery", "墓地(寺の裏斜面)")
reserve(rect_c(54, 7, 4, 4), "shrine", "祠(枡形)")
for x_ in (-140, -118, -60, -28, 26):
    building(rect_c(x_, float(s1(x_)) + 2.5, 6, 5), rng.choice(["s40", "s50"]), "kakedashi", 2)
RESERVED.append(dict(poly=rect_c(-60, float(s1(-60)) - 4, 30, 4).tolist(), kind="label", label="懸け出し(崖A)"))
# 宿場 시설: 本陣(가도에서 6m 물러선 門, 간구 20m) · 高札場 · 道標 · 常夜灯
reserve(rect_c(-72, 4.5, 20, 6), "plaza", "本陣跡(門・前庭)")
building(rect_c(-72, 18, 18, 14), "edo", "honjin", 2); building(rect_c(-72, 7.6, 5, 2.4), "edo", "gate", 1)
reserve(rect_c(-46, -10, 4, 2.5), "shrine", "高札場跡")
reserve(rect_c(-33, 4.5, 1.6, 1.6), "shrine", "道標")
reserve(rect_c(44, -5, 1.6, 1.6), "shrine", "常夜灯")
# 제방: 둑에서 저지대로 내려가는 坂 2곳, 用水 끝 樋門, 둑 아래 側道
for x_ in (-20, 70):
    zt = float(np.interp(x_, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1]))
    road([(x_, zt), (x_ + 10, zt + 9)], 3.0, "lane", "s30", "堤防の坂")
reserve(rect_c(-86, float(np.interp(-86, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])) + 2, 5, 8), "shrine", "樋門")
# 역 남구: 버스·택시, 역앞 旅館
reserve(rect_c(STATION_X - 14, float(s1(STATION_X)) + 14, 8, 5), "shrine", "バス停・タクシー")
building(rect_c(124, -40, 14, 11, 0.05), "taisho", "ryokan", 2); RESERVED.append(dict(poly=rect_c(124, -40, 14, 11).tolist(), kind="label", label="駅前旅館"))
# 공민관 옆 防火水槽·火の見櫓, 벼랑 B 서쪽 斜面林(竹林)과 小径
reserve(rect_c(-4, 44, 4, 4), "shrine", "火の見櫓")
reserve(rect_c(22, 40, 5, 5), "pool", "防火水槽")
SLOPE_W = np.array([(-160, float(s2(-160)) - 14), (-25, float(s2(-25)) - 14), (-25, float(s2(-25)) + 16), (-160, float(s2(-160)) + 16)])
reserve(SLOPE_W, "forest", "斜面林・竹林")
road([(-150, float(s2(-150)) - 20), (-140, float(s2(-140)) - 4), (-152, float(s2(-152)) + 8), (-144, float(s2(-144)) + 23)], 1.2, "path", "edo", "竹林の小径")
reserve(rect_c(-36, -9, 2.5, 2.5), "shrine", "地蔵")
reserve(rect_c(-130, float(s2(-130)) + 2, 26, 18), "shrine", "鎮守の杜(斜面)")
building(rect_c(-86, -46, 13, 11, 0.02), "s30", "sento", 1); RESERVED.append(dict(poly=rect_c(-86, -46, 13, 11).tolist(), kind="label", label="銭湯"))
reserve(rect_c(10, 48, 20, 16, 0.03), "parking", "公民館・消防団(火の見櫓)")
building(rect_c(80, 4, 12, 9, 0.08), "taisho", "post", 2); RESERVED.append(dict(poly=rect_c(80, 4, 12, 9).tolist(), kind="label", label="郵便局(洋館)"))
# ---- 朝霧高校 (상위 단구, 1952 신제고 → 1972 RC 개축 → 1988 특별교실동). 학년 6학급×3 = 18학급, 약 650명
# 근거: 普通教室 약 8×8m(64m²) + 북쪽 편복도 2.7m → 동 깊이 약 11m. 남향 교실, 복도 창은 마을(북) 쪽.
SCH_Z = float(s2(70)) + 22          # 단구 가장자리에서 약 5m 안쪽
reserve(np.array([(-14, SCH_Z - 6), (160, SCH_Z - 6), (160, 233), (-14, 233)]), "school", "")
road([(-14, SCH_Z - 6), (160, SCH_Z - 6)], 0.4, "fence", "s45", "学校の柵")
building(rect_c(66, SCH_Z + 8, 88, 11), "s45", "school_main", 4)                 # 管理・普通教室棟(1972 RC 4F)
building(rect_c(16, SCH_Z + 10, 10, 15), "s45", "school_stair", 5)              # 서쪽 계단실+옥탑
building(rect_c(58, SCH_Z + 44, 72, 12), "s60", "school_special", 3)            # 特別教室棟(1988 3F): 서쪽 끝 3F 地学室
building(rect_c(28, SCH_Z + 44, 9, 9), "s60", "observatory", 4)                 # 地学室 옥상 天体ドーム(지름 5m)
for x_ in (30, 92):                                                              # 渡り廊下 2개 → 中庭
    building(rect_c(x_, SCH_Z + 26, 4, 24), "s45", "corridor", 2)
reserve(rect_c(61, SCH_Z + 26, 56, 20), "plaza", "中庭")
building(rect_c(138, SCH_Z + 30, 36, 46), "s45", "gym", 2)                       # 体育館(1974) 높이 약 12m
building(rect_c(138, SCH_Z + 62, 30, 12), "s55", "budojo", 1)                   # 武道場
reserve(rect_c(4, SCH_Z + 30, 30, 18), "pool", "プール(25m)")
building(rect_c(4, SCH_Z + 45, 30, 6), "s50", "clubhouse", 2)                    # 部室棟
building(rect_c(122, SCH_Z + 2, 28, 6), "h", "bikeshed", 1); building(rect_c(96, SCH_Z + 2, 20, 5), "s55", "bikeshed", 1)
building(rect_c(66, SCH_Z + 16, 12, 5), "s45", "shokoguchi", 1)   # 昇降口(下足箱), 中庭 쪽 돌출
for x_ in (24, 108): building(rect_c(x_, SCH_Z + 8, 5, 13), "s45", "school_stair", 5)   # 양 끝 계단실
RESERVED.append(dict(poly=rect_c(66, SCH_Z + 18, 12, 4).tolist(), kind="label", label="昇降口"))
RESERVED.append(dict(poly=rect_c(74, SCH_Z + 58, 140, 6).tolist(), kind="label", label="土手(観覧席)・防球ネット"))                      # 自転車置き場(지붕)
reserve(rect_c(148, SCH_Z + 4, 18, 14), "parking", "職員駐車場")
reserve(rect_c(74, SCH_Z + 92, 140, 72), "ground", "")   # 200m 트랙(직선 50m+반원)이 들어가는 최소 크기
building(rect_c(-6, SCH_Z + 62, 8, 6), "s50", "storage", 1)                      # 体育倉庫
SCHOOL_GATE = (150, SCH_Z - 6); BACK_GATE = (52, SCH_Z - 6)
road([(52, float(s2(52)) + 22), BACK_GATE, (52, SCH_Z + 1)], 2.0, "lane", "s45", "裏門")
road([(132, float(s2(132)) + 22), SCHOOL_GATE, (150, SCH_Z + 2)], 5.0, "street", "s45", "正門")
# 서쪽 상위 단구: ひな壇 뒤는 밭·옛 뽕밭(드문 열린 땅 = 보상 전망)
reserve(np.array([(-160, float(s2(-150)) + 66), (-20, float(s2(-20)) + 66), (-20, 233), (-160, 233)]), "field", "畑(旧桑畑)")
building(rect_c(-60, 205, 16, 10), "meiji", "noka", 2); building(rect_c(-40, 201, 8, 6), "meiji", "naya", 1)
reserve(rect_c(-62, 222, 34, 10), "forest", "屋敷林")
for k in range(3): building(rect_c(-120 + k * 9, 190, 6, 24), "h", "greenhouse", 1)
RESERVED.append(dict(poly=rect_c(-111, 205, 20, 4).tolist(), kind="label", label="ビニールハウス"))
building(rect_c(-130, 222, 12, 9), "s30", "noka", 2); building(rect_c(-116, 224, 6, 5), "s30", "naya", 1)
road([(-60, float(s2(-60)) + 23), (-58, 190), (-54, 233)], 3.0, "lane", "meiji", "農道")
# 上段 ひな壇(1975): 12×15m 획지 2단, 단 사이 RC L형 옹벽 2.5m, 단마다 막다른 4.5m 길
for row, dz in enumerate((34, 50)):
    for k in range(7):
        xc = -150 + k * 13 + row * 4
        building(rect_c(xc, float(s2(xc)) + dz, 8.5, 8.5), rng.choice(["s50", "s50", "s55", "h"]), "house", 2)
    WALLS.append(([(-157, float(s2(-150)) + dz - 6), (-60 + row * 4, float(s2(-60)) + dz - 6)], "rc"))
road([(-60, float(s2(-60)) + 42), (-157, float(s2(-157)) + 42)], 4.5, "cul", "s50", "ひな壇の道(袋路)")

# ---------------------------------------------------------------- 8. 특수 필지
def zone_shuku(x, z): return x < 46 and -44 < z < 34
def zone_eki(x, z): return x >= 46 and z < 10 and z > float(s1(x)) + 3
def zone_mid(x, z): return float(s1(x)) + 4 < z < float(s2(x)) - 18
def zone_low(x, z): return low_zone(x, z)
def zone_slope(x, z): return SLOPE_X[0] - 4 < x < SLOPE_X[1] + 4 and abs(z - float(s2(x))) < 18
for side in (-1, 1):
    frontage(KAIDO_S, 3.0, side, r_machiya, (3.6, 11), (30, 38), zone=zone_shuku, gap=(0, 0.25))
    frontage(EKIMAE, 3.5, side, r_shop, (4, 8), (14, 20), zone=lambda x, z: zone_eki(x, z) or zone_mid(x, z), gap=(0, 0.1))
    frontage([(62, -100), (140, -102)], 1.25, side, lambda F, w, D: r_bar(F, w, D, rng.choice(["s30", "s35", "s40"])), (3.6, 5.5), (8, 10), zone=low_zone, gap=(0, 0.2))
for ln in CONTOUR:
    for side in (-1, 1):
        frontage(ln, 0.9, side, lambda F, w, D: r_slope(F, w, D, rng.choice(["s30", "s35", "s40", "s45"])), (7, 10), (8, 11), zone=zone_slope, gap=(0.5, 1.5))
    WALLS.append((np.asarray(ln).tolist(), "mixed"))
ALLEYS = ALLEYS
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
LOT_KEY_G = [None]
def partition():
    t0 = __import__("time").time()
    # 접도 후보: 차·사람이 다니는 길 (계단·다리·제방길 제외)
    seeds = []   # (x, z, tx, tz, s, rid, hw)
    for rid, rd in enumerate(ROADS):
        if rd["kind"] in ("bridge", "stairs", "levee", "bypass_ramp", "fence"): continue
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
    LOT_KEY_G[0] = lot_key
    return SID, DIST, band
LOTS = []
LOT_SID, LOT_DIST, LOT_BAND = partition()
LOTKEY = LOT_KEY_G[0]

# ---------------------------------------------------------------- 9b. 경사 대지 조성(D3 지반층)
# 규칙(실제 경사지 주택의 해결법):
#  - 길이 집보다 낮음(오르막 대지): 대지를 평평히 깎고 길 쪽 가장자리에 擁壁. 높이 > 2.4m이고 1965년 이후면 掘込車庫.
#    진입은 擁壁 안 계단(蹴上げ 18~20cm). 擁壁 재료는 시대별: 메이지~1950s 間知石/空石積, 1960s 블록·増し積み, 1970s~ RC L형.
#  - 길이 집보다 높음(내리막 대지): 1층 바닥 = 길 높이(다리처럼 들어감). 아래로 떨어지는 쪽은 RC 기초벽 + 하층(물치·방).
#  - 그 밖(차이 < 0.6m): 평지 기초.
WALL_TYPE = {"edo": "空石積", "meiji": "間知石", "taisho": "間知石", "s25": "間知石", "s30": "間知石", "s35": "ブロック",
             "s40": "ブロック増し積み", "s41": "ブロック", "s43": "ブロック", "s45": "RC L型", "s50": "RC L型", "s55": "RC L型", "s60": "RC L型", "h": "RC L型"}
SITE = []   # dict(poly, kind, wall_h, wall_type, garage)
ROAD_SAMPLES = []
for rd in ROADS:
    if rd["kind"] in ("bridge", "fence"): continue
    for p_ in resample(np.array(rd["pts"]), 1.0): ROAD_SAMPLES.append((p_[0], p_[1], hat(p_[0], p_[1])))
RSAMP = np.array(ROAD_SAMPLES)
H_NAT = H.copy()
# 학교 부지 조성: 상위 단구의 완경사(약 2%)를 2단으로 깎고 메움 — 校舎단(정문 높이) / グラウンド단(+1.5m, 間知石 擁壁·法面)
SCHOOL_TERR = []
for (za, zb, dh, lab_) in ((SCH_Z - 6, SCH_Z + 66, 0.0, "校舎段"), (SCH_Z + 66, 233, 1.5, "グラウンド段")):
    poly_ = np.array([(-14, za), (160, za), (160, zb), (-14, zb)]); r_ = sub(poly_, 0)
    if r_:
        sl_, m_ = r_; lv = float(np.round(H[sl_][m_].mean() * 2) / 2) + dh
        hh_ = H[sl_]; hh_[m_] = lv; H[sl_] = hh_; SCHOOL_TERR.append((lab_, lv))
print("school terraces:", SCHOOL_TERR)
# ひな壇(1975): 행마다 평탄 패드, 행 사이 RC L형 擁壁
for dz in (34, 50):
    zc = float(s2(-110)) + dz
    poly_ = np.array([(-158, zc - 6), (-58, zc - 6), (-58, zc + 8), (-158, zc + 8)]); r_ = sub(poly_, 0)
    if r_:
        sl_, m_ = r_; hh_ = H[sl_]; hh_[m_] = float(np.round(hh_[m_].mean() * 2) / 2); H[sl_] = hh_
H0 = H.copy()
for b in BUILDINGS:
    pp = np.array(b["poly"]); c_ = pp.mean(0)
    r = sub(pp, 0)
    if not r: continue
    sl_, m_ = r; g = H0[sl_][m_]
    if g.size == 0 or g.max() - g.min() < 0.6: b["base"] = float(g.max()) if g.size else 0.0; b["site"] = "flat"; continue
    d = np.hypot(RSAMP[:, 0] - c_[0], RSAMP[:, 1] - c_[1]); k = int(np.argmin(d)); hr = RSAMP[k, 2]
    if hr < g.mean() - 0.6:          # 오르막 대지: 擁壁 위 평탄지
        pad = float(np.round(g.mean() * 2) / 2)
        b["base"] = pad; b["site"] = "yoheki"; wh = pad - hr
        # 대지 = 건물 + 길 쪽으로 이어지는 앞마당(길까지)
        front = RSAMP[k, :2]; v = front - c_; L = np.linalg.norm(v) + 1e-6; v /= L
        yard = np.vstack([pp, pp + v * (max(0.0, L - 2.5) if L < 12 else 1.5)])
        hull = yard[np.argsort(np.arctan2(yard[:, 1] - yard[:, 1].mean(), yard[:, 0] - yard[:, 0].mean()))]
        r2 = sub(hull, 0)
        if r2: sl2, m2 = r2; H[sl2][m2] = pad
        garage = wh > 2.0 and b["era"] in ("s40", "s45", "s50", "s55", "s60", "h")
        SITE.append(dict(poly=hull.round(2).tolist(), kind="yoheki", wall_h=round(wh, 1), wall_type=WALL_TYPE.get(b["era"], "RC L型"),
                         garage=garage, entry="stairs" if wh > 0.6 else "flat", road=[float(front[0]), float(front[1])]))
    else:                            # 내리막 대지: 길 높이로 들어가고 아래층이 생김
        b["base"] = float(max(hr, g.min())); b["site"] = "kakezukuri" if hr - g.min() > 2.0 else "high_base"
        b["under"] = float(g.min())
        SITE.append(dict(poly=pp.round(2).tolist(), kind=b["site"], wall_h=round(hr - float(g.min()), 1), wall_type="RC基礎", garage=False, entry="bridge" if hr - g.min() > 1.2 else "flat"))
from collections import Counter as _C2
print("site:", _C2(x["kind"] for x in SITE), "garage", sum(x["garage"] for x in SITE))
H0 = H_NAT   # 단면의 점선 = 조성 전 원지형

# ---------------------------------------------------------------- 10. 측정
def sightlines(mask_name):
    m = ZM[mask_name]; out = []
    for rd in ROADS:
        if rd["kind"] in ("bypass", "levee", "bridge", "fence"): continue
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
    ok_ = "통과" if np.median(sl) <= 40 and np.percentile(sl, 90) <= 80 else "미달"
    lines.append(f"{name} | {target:.0%} | {g_:.0%} | {n_:.0%} | {np.median(sl):.0f} m | {np.percentile(sl, 90):.0f} m | D4 {ok_}")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maze_metrics import maze_metrics
_ALL = np.zeros((NZ, NX), bool); _ALL[(GZ > -160) & (GZ < float(s2(0)) + 30)] = True
_ml, MAZE = maze_metrics(ROADS, ALLEYS, H, BLD, BLK, (X0, Z0, RES, NX, NZ), hat, [(n, ZM[n]) for n, _, _ in ZONES] + [("전체", _ALL)])
lines += _ml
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
    fig = plt.figure(figsize=(16.5, 16.5 * (Z1 - Z0) / (X1 - X0)), dpi=110)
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
              "school": "#efeee9", "danchi_site": "#f1f0ec", "orchard": "#e9eae4", "field": "#e9eae4", "pond": "#cfd3d6", "shrine": "#d9d7cf", "gas": "#e0ded6", "label": "none", "pool": "#cdd5da", "ground": "#e8e4d8", "forest": "#dcdfd6"}.get(r_["kind"], "#eee")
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
        if rd["kind"] == "fence":
            ax.plot(p[:, 0], p[:, 1], color="#444", lw=0.8, ls=(0, (3, 1.5)), zorder=8); continue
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
    # 필지 경계(ブロック塀·生垣 1.2~1.8m): 서로 다른 필지가 맞닿는 선
    K = LOTKEY; edge = np.zeros_like(K, bool)
    for dj, di in ((0, 1), (1, 0)):
        k2 = np.roll(np.roll(K, dj, 0), di, 1); edge |= (K >= 0) & (k2 >= 0) & (K != k2)
    ov = np.zeros((*K.shape, 4)); ov[edge] = [0.45, 0.44, 0.42, 0.45]
    ax.imshow(ov, extent=(X0, X1, Z1, Z0), interpolation="nearest", zorder=6)
    # 경사 대지: 擁壁(굵기 = 높이), 掘込車庫, 내리막 대지 하층
    for st in SITE:
        pp = np.array(st["poly"])
        if st["kind"] == "yoheki":
            ax.add_patch(MPoly(pp, closed=True, fc="none", ec="#000", lw=0.4 + 0.35 * st["wall_h"], zorder=7.5))
            if st["garage"]:
                f_ = np.array(st["road"]); ax.add_patch(MPoly(rect_c(f_[0], f_[1], 2.6, 2.6), closed=True, fc="white", ec="#000", lw=0.8, zorder=9))
        else:
            ax.add_patch(MPoly(pp, closed=True, fc="none", ec="#000", lw=0.6, ls=(0, (1, 1)), zorder=7.5))
    # 운동장 트랙
    if "SCH_Z" in globals():
        cx, cz = 74, SCH_Z + 92; tt = np.linspace(0, 2 * np.pi, 120)
        for rr_ in (0, 8):
            a_, b_ = 50 + rr_, 19 + rr_
            ax.plot(cx + np.clip(np.cos(tt) * 1.6, -1, 1) * a_, cz + np.sin(tt) * b_, color="#9a948a", lw=0.8)
        ax.add_patch(plt.Circle((28, SCH_Z + 44), 2.5, fc="white", ec="#000", lw=0.8, zorder=9))
    # 건물
    for b in BUILDINGS:
        fc = ERA_COL.get(b["era"], "#555") if colored else ("#3a3936" if b["floors"] <= 2 else "#1d1c1a")
        ax.add_patch(MPoly(b["poly"], closed=True, fc=fc, ec="#111" if colored else "none", lw=0.3, zorder=7))
    # 옹벽
    for p, k in WALLS:
        p = np.array(p); ax.plot(p[:, 0], p[:, 1] + 1.2, color="#000", lw=0.9, zorder=8)
    def lab(x, z, s, size=11, w="normal", c="#222"):
        ax.text(x, z, s, fontsize=size, ha="center", va="center", color=c, weight=w, zorder=10,
                bbox=dict(fc="white", ec="none", alpha=0.65, pad=0.6))
    lab(60, -178, "朝霧川", 14, "bold"); lab(-104, -192, "朝霧橋 → 神社(対岸, 眺め)", 9)
    lab(-95, 4, "宿場(旧街道)", 13, "bold"); lab(-40, 6, "札の辻", 9); lab(48, 20, "枡形", 9)
    lab(48, -38, "駅前通り", 10, "bold"); lab(STATION_X, zr, "朝霧駅", 11, "bold")
    lab(100, -95, "駅裏横丁", 8); lab(-20, -110, "低地(1960~70s 宅地化)", 11, "bold")
    lab(-92, rail_z(-100) + 3, "踏切", 8); lab(18, rail_z(10) + 4, "地下道", 8)
    for r_ in RESERVED:
        if r_["label"]:
            c_ = np.array(r_["poly"]).mean(0); lab(c_[0], c_[1], r_["label"], 7)
    lab(50, float(s2(50)) + 2, "斜面住宅(段丘崖B)", 10, "bold")
    lab(-145, float(s1(-145)) + 2, "段丘崖A 6.5m", 8, c="#555"); lab(-145, float(s2(-145)) + 10, "段丘崖B 12m", 8, c="#555")
    lab(-110, float(s2(-110)) + 40, "ひな壇(1975)", 8)
    lab(66, SCH_Z + 8, "管理・普通教室棟(1972, 4F)", 7); lab(58, SCH_Z + 44, "特別教室棟(1988, 3F)", 7)
    lab(28, SCH_Z + 50, "地学室・天体ドーム", 7); lab(138, SCH_Z + 30, "体育館", 8); lab(74, SCH_Z + 92, "朝霧高校 グラウンド", 10, "bold")
    lab(SCHOOL_GATE[0], SCHOOL_GATE[1] - 4, "正門", 7); lab(BACK_GATE[0] + 6, BACK_GATE[1] - 3, "裏門", 7)
    ax.plot([100, 150], [268, 268], color="#222", lw=2); lab(125, 263, "50 m", 9)
    if colored:
        for k, (e, nm) in enumerate(ERA_NAME):
            ax.add_patch(MPoly(rect_c(-152, -196 + k * 6, 4, 4), closed=True, fc=ERA_COL[e], ec="#111", lw=0.3, zorder=11))
            ax.text(-148, -196 + k * 6, nm, fontsize=9, va="center", zorder=11)
    fig.savefig(path); plt.close(fig)


# ---------------------------------------------------------------- 12. 단면(남북) — 경사·건물 관계 점검
SECTION_X = [-120, -50, 10, 30, 60, 85, 110]
def draw_sections(path):
    fig, axs = plt.subplots(len(SECTION_X), 1, figsize=(16.5, 3.0 * len(SECTION_X)), dpi=100)
    for ax, xc in zip(axs, SECTION_X):
        i = int((xc - X0) / RES); zz = ZS; hh = H[:, i]
        ax.fill_between(zz, -4, hh, color="#d9d6cc"); ax.plot(zz, hh, color="#555", lw=0.8)
        ax.plot(zz, H0[:, i], color="#999", lw=0.6, ls=(0, (2, 2)))
        chg = np.abs(H[:, i] - H0[:, i]) > 0.05
        jump = np.nonzero((np.abs(np.diff(hh)) > 0.45) & (chg[:-1] | chg[1:]))[0]
        for j_ in jump: ax.plot([zz[j_], zz[j_]], [hh[j_], hh[j_ + 1]], color="#000", lw=2.2)
        for b in BUILDINGS:
            pp = np.array(b["poly"])
            if not (pp[:, 0].min() <= xc <= pp[:, 0].max()): continue
            # 단면선과 다각형의 교차 z 범위
            zs_ = []
            for a, c in zip(pp, np.roll(pp, -1, 0)):
                if (a[0] - xc) * (c[0] - xc) <= 0 and a[0] != c[0]:
                    t = (xc - a[0]) / (c[0] - a[0]); zs_.append(a[1] + t * (c[1] - a[1]))
            if len(zs_) < 2: continue
            za, zb = min(zs_), max(zs_)
            j0, j1 = int((za - Z0) / RES), int((zb - Z0) / RES) + 1
            g = H[j0:j1, i]
            if not len(g): continue
            base = b.get("base", float(H0[j0:j1, i].max()))
            top = base + 3.0 * b["floors"]
            ax.add_patch(plt.Rectangle((za, base), zb - za, top - base, fc="#3a3936", ec="none"))
            if "under" in b and base - b["under"] > 0.4:
                ax.add_patch(plt.Rectangle((za, b["under"]), zb - za, base - b["under"], fc="#8a8780", ec="none"))
                continue
            if base - g.min() > 0.4:   # 받침(지반 보정) 높이
                ax.add_patch(plt.Rectangle((za, g.min()), zb - za, base - g.min(), fc="none", ec="#b03a2e", hatch="////", lw=0.6))
        for w_ in WALLS_SEC.get(xc, []):
            ax.plot([w_[0], w_[0]], [w_[1], w_[2]], color="#000", lw=2)
        for rd in ROADS:
            P = np.array(rd["pts"])
            for a, c in zip(P[:-1], P[1:]):
                if (a[0] - xc) * (c[0] - xc) <= 0 and a[0] != c[0]:
                    zc_ = a[1] + (xc - a[0]) / (c[0] - a[0]) * (c[1] - a[1])
                    ax.plot([zc_ - rd["w"] / 2, zc_ + rd["w"] / 2], [hat(xc, zc_)] * 2, color="#2a6", lw=3)
        ax.plot([xc, xc], [0, 0], alpha=0)
        ax.set_xlim(Z0, Z1); ax.set_ylim(-4, 40); ax.set_aspect("equal")
        ax.set_title(f"x = {xc} m 남북 단면 (왼쪽 북·강 → 오른쪽 남). 검은 세로선 = 擁壁, 회색 = 내리막 대지 하층, 점선 = 원지형, 빨간 빗금 = 남은 받침, 초록 = 길", fontsize=9, loc="left")
        ax.tick_params(labelsize=7)
    fig.tight_layout(); fig.savefig(path); plt.close(fig)
WALLS_SEC = {}
draw_sections(f"{OUT}/sections_{VER}.png")

draw(False, f"{OUT}/plan_{VER}.png")
draw(True, f"{OUT}/era_{VER}.png")
print("ok")
