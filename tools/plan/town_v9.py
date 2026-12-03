"""朝霧町 압축 코어(약 300 m) 설계도 — v9 — 두 開析谷이 자른 舌状台地(尾根道=宿場). D1~D6 유지.
좌표: x 동(+), z 남(+), m. 원점 = 숙장 중심 부근. 북쪽(−z)이 강.
실행: python3 tools/plan/town_v9.py docs/design/plan v9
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
X0, X1, Z0, Z1 = -220.0, 160.0, -200.0, 235.0   # 서쪽 +60m 확장(고속도로 산 터널·신사 확장·산자락), 남쪽은 학교·뒷산까지
RES = 0.5
NX, NZ = int((X1 - X0) / RES), int((Z1 - Z0) / RES)
XS = X0 + (np.arange(NX) + 0.5) * RES
ZS = Z0 + (np.arange(NZ) + 0.5) * RES
GX, GZ = np.meshgrid(XS, ZS)

def S(t):
    t = np.clip(t + 0.5, 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- 1. 지형 (v9: 단구 2단을 開析谷 2개가 남북으로 자름)
# 근거: 山の手·世田谷·町田 — 台地를 작은 하천이 깎은 谷(谷戸)이 엇갈려 坂·계단이 생김. 谷頭에는 湧水, 谷底는 옛 논 → 下町.
def s1(x):  # 단구애 A 위 가장자리 (북, 높이 11m — v9b에서 6.5→11, 谷 깊이 확보)
    x = np.asarray(x, float)
    return -66 + 4 * np.sin((x + 30) / 60) - 8 * np.exp(-((x + 8) / 32) ** 2)   # 舌状台地 끝이 북으로 돌출(寺)
def s2(x):  # 단구애 B 중심 (남, 높이 12m)
    x = np.asarray(x, float)
    return 86 + 6 * np.sin((x - 20) / 70)
W1, W2 = 12.0, 34.0

RIVER = np.array([(-230, -172), (-170, -172), (-80, -168), (0, -170), (80, -174), (170, -170)], float)
RIVER_OLD = np.array([(-170 + 110 * (1 - math.cos(a)) * 0.55, -150 + 48 * math.sin(a)) for a in np.linspace(0, math.pi, 13)], float)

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

# 谷: z(谷頭 → 谷口, 감소) 별 중심 x, 谷底 높이, 谷底 반폭. 옆면 경사 slope(높이/수평).
VALLEYS = {
    "W": dict(z=[78, 60, 35, 10, -20, -50, -78, -96], x=[-62, -72, -86, -74, -90, -84, -96, -98],
              f=[9.0, 7.4, 5.8, 4.6, 3.4, 2.0, 0.8, 0.6], wb=[6, 8, 10, 11, 12, 13, 14, 16], slope=0.55),   # 西の谷(谷戸): 湧水·옛 논
    "E": dict(z=[112, 95, 75, 50, 25, 0, -30, -60, -92], x=[62, 56, 46, 56, 44, 54, 46, 52, 54],
              f=[19.5, 14.5, 10.5, 7.8, 6.4, 5.6, 4.9, 3.4, 1.2], wb=[6, 7, 8, 8, 8, 8, 8, 9, 10], slope=0.6), # 東の谷: 학교 앞. v9g: 바닥 폭 10~12 → 14~20 m(東の谷川 + 川沿いの道)
}
def vcx(V, z): zz = V["z"][::-1]; return float(np.interp(z, zz, V["x"][::-1]))
def vfl(V, z): zz = V["z"][::-1]; return float(np.interp(z, zz, V["f"][::-1]))
def vwb(V, z): zz = V["z"][::-1]; return float(np.interp(z, zz, V["wb"][::-1]))

D_RIV = dist_to_poly(GX, GZ, RIVER)
RIV_HW, HIGH_W = 12.0, 12.0
LEVEE_IN, LEVEE_OUT = RIV_HW + HIGH_W, RIV_HW + HIGH_W + 14
north_of_river = GZ < np.interp(GX, RIVER[:, 0], RIVER[:, 1])
def base_height(x, z):
    return 0.6 + 11.0 * S((z - s1(x)) / W1) + 0.012 * np.clip(z - s1(x), 0, None) \
        + 12.0 * S((z - s2(x)) / W2) + 0.01 * np.clip(z - s2(x), 0, None)
VALLEY_ID = np.zeros(GX.shape, np.int8)
def height():
    h = base_height(GX, GZ)
    for k, (nm, V) in enumerate(VALLEYS.items()):
        zz = np.array(V["z"][::-1], float)
        cx = np.interp(GZ, zz, V["x"][::-1]); fl = np.interp(GZ, zz, V["f"][::-1]); wb = np.interp(GZ, zz, V["wb"][::-1])
        dx = np.maximum(0, np.abs(GX - cx) - wb)
        zh, zm = zz[-1], zz[0]
        dz = np.maximum(0, GZ - zh)                      # 谷頭: 둥근 원형 극장
        d = np.hypot(dx, dz)
        hv = fl + V["slope"] * d
        inside = GZ >= zm
        cut = inside & (hv < h - 0.05)
        VALLEY_ID[cut] = k + 1
        h = np.where(inside, np.minimum(h, hv), h)
    hill = np.clip((-196 - GZ) / 30, 0, None) ** 1.3 * 30
    h = np.where(north_of_river, 1.0 + hill, h)
    h = np.where(D_RIV < LEVEE_IN, -1.2, h)
    h = np.where(D_RIV < RIV_HW, -2.8, h)
    lv = (D_RIV >= LEVEE_IN) & (D_RIV < LEVEE_OUT) & ~north_of_river
    h = np.where(lv, np.maximum(h, 4.5 - np.abs(D_RIV - (LEVEE_IN + LEVEE_OUT) / 2) * 0.55), h)
    # 裏山(朝霧山) — 정상은 지도 남서쪽 바깥에 있는 큰 산자락(신사와 학교 사이를 가름, z>127 & x<20).
    # 기존 마을(z<=127 또는 x>=20)과 학교(x>=22) 지형은 정확히 0.00m 변화 → 기존 477동 좌표 완전 보존!
    def _s01(t):
        t = np.clip(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t)
    mx_sw = _s01((20.0 - GX) / 36.0)
    mz_sw = _s01((GZ - 127.0) / 52.0)
    sw_z = np.clip((GZ - 127.0) / 108.0, 0.0, 1.0)
    sw_x = np.clip((20.0 - GX) / 240.0, 0.0, 1.0)
    ridge_w = 2.0 * np.sin(GX * 0.045 + GZ * 0.03) + 1.2 * np.cos(GX * 0.07 - GZ * 0.05)
    mtn_sw = mx_sw * mz_sw * (9.0 + 21.0 * (sw_z ** 1.15) + 11.0 * (sw_x ** 1.08) + ridge_w)
    # 서쪽 확장 산자락(x < -164, z > 22): 신사 뒤·고속도로 산 터널(x≈-182, z≈60.5)이 파고드는 서쪽 능선
    mw_x = _s01((-164.0 - GX) / 36.0)
    mw_z = _s01((GZ - 22.0) / 42.0)
    mtn_west = mw_x * mw_z * (30.0 + 8.0 * np.clip((GZ - 60.0) / 175.0, 0.0, 1.0))
    # 고속도로 터널 입구 앞(x > -181.5, 터널 축선 폭 ±11m)은 고가 하부 여유 확보를 위해 서쪽 능선을 깎아 둠
    hw_ang = math.radians(60.0)
    hw_tx, hw_tz = -math.sin(hw_ang), math.cos(hw_ang)
    dx_t, dz_t = GX - (-182.0), GZ - 60.5
    s_along = dx_t * (-hw_tx) + dz_t * (-hw_tz)   # + = 마을 쪽(고가 개방부), - = 산 안쪽(터널 내부)
    s_perp = abs(dx_t * hw_tz - dz_t * hw_tx)
    cut_hw = _s01((s_along + 1.5) / 6.0) * _s01((13.5 - s_perp) / 4.0)
    mtn_west = mtn_west * (1.0 - 0.92 * cut_hw)
    # 신사 확장 경내(-147, 97, 북동향 35°) 주변은 경내 마당(y≈26.4)을 침범하지 않게 서쪽 능선을 살짝 비켜 둠
    d_shr = np.hypot((GX - (-147.0)) / 26.0, (GZ - 97.0) / 22.0)
    mtn_west = mtn_west * _s01((d_shr - 0.85) / 0.45)
    h = h + np.maximum(mtn_sw, mtn_west)
    # 보행 가능 2단 자연 동굴 + 내부 콘크리트 방공호 바닥 포켓(x -113..-103, z 164..198, 바닥 y=43.5m — 북쪽 입구 지면과 자연스럽게 평탄 연결!)
    cv_x = _s01((5.5 - np.abs(GX - (-108.0))) / 2.0)
    cv_z = _s01((GZ - 163.0) / 3.5) * _s01((200.5 - GZ) / 3.5)
    cv_m = cv_x * cv_z
    h = np.where(cv_m > 0.01, h * (1.0 - cv_m) + np.minimum(h, 43.5) * cv_m, h)
    return h
H = height()
H_PRE = H.copy()     # 길 切通し 전 지형(단면 점선)
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1))
    return float(H[j, i])
WATER = D_RIV < RIV_HW
RIVERBED = D_RIV < LEVEE_IN
LEVEE = (D_RIV >= LEVEE_IN) & (D_RIV < LEVEE_OUT) & ~north_of_river
SCARP_A = (np.abs(GZ - s1(GX)) < W1 * 0.5) & (VALLEY_ID == 0)
FOREST_N = north_of_river & ~RIVERBED

# ---------------------------------------------------------------- 2. 점유 래스터
BLK = np.zeros((NZ, NX), np.uint8)   # 0 빈 땅, 1 물/하천부지, 2 제방, 3 철도, 4 도로, 5 필지(미건축), 6 건물, 7 예약지, 8 급경사
BLD = np.zeros((NZ, NX), bool)
BLK[RIVERBED] = 1; BLK[LEVEE] = 2; BLK[SCARP_A & ~RIVERBED] = 8; BLK[FOREST_N] = 7
BLK[GX < -160.0] = 7   # 서쪽 확장(+60m) 구역: 산자락·터널·신사 여유지(기존 x>=-160 필지·난수 불변)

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
def road(pts, w, kind, era, name="", over=(0, 5, 7, 8), prof=None, carve=False):
    pts = np.asarray(pts, float)
    hv = None
    if prof is not None:
        hv = [hat(*p) if v is None else float(v) for p, v in zip(pts, prof)]
    if carve and hv is not None:   # 切通し·築堤: 길 띠 안의 지형을 종단 높이로 맞춤
        rp = resample(pts, 1.0)
        cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
        rs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(rp, axis=0), axis=1))]
        rh = np.interp(rs * cs[-1] / max(rs[-1], 1e-9), cs, hv)
        sc, mc = line_mask(pts, w / 2 + 0.8)
        px, pz = GX[sc][mc], GZ[sc][mc]
        k = np.argmin((px[:, None] - rp[None, :, 0]) ** 2 + (pz[:, None] - rp[None, :, 1]) ** 2, axis=1)
        hh = H[sc]; hh[mc] = rh[k]; H[sc] = hh
    s, m = line_mask(pts, w / 2)
    cur = BLK[s]
    sel = m & np.isin(cur, over)
    cur[sel] = 4
    if kind != "bridge": CL.append(resample(pts, 0.5))
    ROADS.append(dict(pts=pts.tolist(), w=w, kind=kind, era=era, name=name, **({"h": [round(v, 2) for v in hv]} if hv is not None else {})))
    rp = resample(pts, 3.0)
    for a, b in zip(rp[:-1], rp[1:]):
        t = (b - a) / (np.linalg.norm(b - a) + 1e-9); SAMPLES.append((*((a + b) / 2), *t))
    return pts

BUILDINGS = []  # dict(poly, era, kind, floors)
WALLS = []      # 옹벽 (pts, era)
ALLEYS = []     # 깃대형 통로 polys
PLAIN = {"machiya", "shop", "house", "mini", "apart", "bar", "slope_house", "hanare", "kura", "annex", "shed", "backhouse", "noka", "naya", "factory"}
CL = []   # v9n: 길 중심선 0.5 m 점 (건물이 길 위에 앉는지 검사용)
def on_road(poly):
    """v9n: 길 중심선이 건물 사각형 안을 지나면 True — 가장자리만 스치는 건 허용."""
    if not CL: return False
    P_ = np.concatenate(CL); poly = np.asarray(poly, float)
    lo, hi = poly.min(0), poly.max(0)
    k = (P_[:, 0] > lo[0]) & (P_[:, 0] < hi[0]) & (P_[:, 1] > lo[1]) & (P_[:, 1] < hi[1])
    return bool(k.any()) and bool(Path(poly).contains_points(P_[k]).any())

def building(poly, era, kind, floors=2):
    poly = np.asarray(poly, float)
    r = sub(poly)
    if not r: return False
    s, m = r
    if (BLK[s][m] == 1).any(): return False   # v9h: 물(개천·강) 위에는 짓지 않음
    if kind in PLAIN and len(poly) == 4 and on_road(poly): return False   # v9n: 보통 집은 길(계단·路地) 위에 짓지 않음 — 길 가장자리 1 m 걸침은 허용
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
import zlib
def _seed(*parts):   # v9w: 위치로 정해지는 난수 씨앗(다른 곳을 고쳐도 안 바뀜)
    return zlib.crc32(repr(tuple(round(float(v), 1) if isinstance(v, (int, float, np.floating)) else v for v in parts)).encode())
def frontage(pts, hw, side, recipe, wr, dr, sb=(0, 0), gap=(0, 0.3), zone=None, s0=0, s1_=None, prob=1.0, min_d=None, era=None):
    _st = rng.getstate(); P0_ = np.asarray(pts, float); rng.seed(_seed("frontage", *P0_[0], *P0_[-1], len(P0_), hw, side, s0))
    try: return _frontage(pts, hw, side, recipe, wr, dr, sb, gap, zone, s0, s1_, prob, min_d, era)
    finally: rng.setstate(_st)
def _frontage(pts, hw, side, recipe, wr, dr, sb, gap, zone, s0, s1_, prob, min_d, era):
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

# ---------------------------------------------------------------- 6. 길 (v9 골격: 尾根道=宿場, 谷道, 縁の道, 切通し 坂, 谷을 건너는 다리)
def rotgrid(ox, oz, ang):
    c, s_ = math.cos(ang), math.sin(ang)
    return lambda u, v: (ox + u * c - v * s_, oz + u * s_ + v * c)
def rect_c(cx, cz, w, d, ang=0.0):
    c, s_ = math.cos(ang), math.sin(ang)
    return np.array([(cx + dx * c - dz * s_, cz + dx * s_ + dz * c) for dx, dz in [(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)]])
RESERVED = []
def reserve(poly, kind, label=""):
    mark(poly, 7); RESERVED.append(dict(poly=np.asarray(poly).round(2).tolist(), kind=kind, label=label))
def wob(a, n):
    k = rng.uniform(0, 6.28); return [a * math.sin(k + 0.5 * i) for i in range(n)]
VW, VE = VALLEYS["W"], VALLEYS["E"]
def vfloor(V, z, side=0.0, k=0.0):   # 谷底 위 점: side=-1/+1 쪽 가장자리, k=0..1 비율
    return (vcx(V, z) + side * vwb(V, z) * k, z)
def vrim(V, z, side, off=1.5):         # 谷 가장자리(단구면 위) 점
    cx, fl, wb = vcx(V, z), vfl(V, z), vwb(V, z)
    for d in np.arange(wb, wb + 40, 0.5):
        x = cx + side * d
        if base_height(x, z) - (fl + V["slope"] * (d - wb)) <= 0.05: return (x + side * off, z)
    return (cx + side * (wb + 10), z)

# 에도 — 가도: 서쪽에서 西の谷을 切通し 坂로 내려가 土橋로 건너고, 舌状台地 위 숙장을 지나 枡形 뒤 東の谷을 또 건넌다
def cutroad(pts, w, kind, era, name, prof):
    return road(pts, w, kind, era, name, prof=prof, carve=True)
def stair(a, b, w, era, name, jog=2.5, rise=3.5, h=None):
    """계단을 줄기(≤ rise m)로 나누고 줄기 사이에 踊り場. jog ≠ 0이면 踊り場에서 옆으로 꺾임(折れ階段), 0이면 곧은 男坂."""
    a = np.asarray(a, float); b = np.asarray(b, float)
    ha, hb = (hat(*a), hat(*b)) if h is None else h
    n = max(1, int(math.ceil(abs(hb - ha) / rise)))
    u = b - a; L = np.linalg.norm(u); u = u / L; nv = np.array([-u[1], u[0]])
    lw = max(1.6, w * 0.8)                   # 踊り場 길이
    run = (L - lw * (n - 1)) / n
    pts, hv, off, s_ = [a.copy()], [ha], 0.0, 0.0
    for k in range(1, n + 1):
        s_ += run; hk = ha + (hb - ha) * k / n
        pts.append(a + u * s_ + nv * off); hv.append(hk)
        if k < n:
            s_ += lw; off = (jog if off == 0 else 0.0) if jog else 0.0
            pts.append(a + u * s_ + nv * off); hv.append(hk)
    if off: pts.append(b.copy()); hv.append(hb)
    return road(pts, w, "stairs", era, name, prof=hv)
xw = vcx(VW, -5)
KAIDO_W = [(-165, -8), (-132, -6), (xw - 11, -5), (xw + 11, -4), (-36, -2)]
cutroad(KAIDO_W, 6.0, "kaido", "edo", "旧街道(西の谷の坂)", [None, None, vfl(VW, -5) + 2.2, vfl(VW, -5) + 2.2, None])
reserve(rect_c(xw, -4.5, 5, 7), "shrine", "土橋")
KAIDO_S = [(-36, -2), (-15, -1), (10, 0), (24, 0)]
road(KAIDO_S, 6.0, "kaido", "edo", "宿場")
MASU = [(24, 0), (24, 12), (30, 12)]
road(MASU, 5.0, "kaido", "edo", "枡形")
xe = vcx(VE, 13)
# v9h: 가도는 縁 높이(hk) 그대로 — 비탈은 築堤, 谷底는 明治 돌다리로 건넘. 바닥 길·개천은 다리 밑으로 지남
hk = round(hat(30, 12), 2)
KW0 = (xe - vwb(VE, 13) - 1.0, 12.8); KE0 = (xe + vwb(VE, 13) + 1.0, 13.8)
cutroad([(30, 12), KW0], 5.0, "kaido", "edo", "旧街道(東の谷の築堤)", [None, hk])
road([KW0, KE0], 5.0, "bridge", "meiji", "旧街道の石橋(明治)", prof=[hk, hk])
KAIDO_E = [KE0, (72, 16), (110, 18), (165, 22)]
cutroad(KAIDO_E, 5.0, "kaido", "edo", "旧街道(東の谷の築堤)", [hk, None, None, None])
FUDA = (-15, -1)
# 참배로: 札の辻 → 북, 舌状台地 끝의 절(台地の突端に寺社)
SANDO = [(-15, -4), (-14, -20), (-19, -28), (-13, -34)]
road(SANDO, 4.5, "sando", "edo", "尾根道(参道)")
# 남쪽 길: 14m 어긋난 T자 → 벼랑 B 아래
TEMPLE_RD = [(-1, 1), (-2, 16), (-8, 28), (-12, 44), (-14, float(s2(-14)) - 22)]
road(TEMPLE_RD, 4.0, "lane", "edo", "尾根道(南)")
# 숙장 뒷길(背割り): 크랭크. 서쪽 끝은 西の谷 縁, 동쪽 끝은 東の谷 縁에서 끊김(막다름 1)
BACK_N = [(-58, -34), (-40, -36), (-34, -31), (-4, -30), (2, -34), (22, -33)]
BACK_S = [(-56, 30), (-30, 31), (-24, 37), (4, 36), (10, 29), (24, 30)]
road(BACK_N, 2.7, "lane", "edo", "北裏道"); road(BACK_S, 2.7, "lane", "edo", "南裏道")
# v9f: 町家 사이로 빠지는 路地(통로) — 宿場에서 南裏道, 南裏道에서 中段の道로
road([(12, 0), (14, 14), (10, 29)], 1.8, "roji", "edo", "町家の抜け路地")
road([(4, 36), (5, 42), (6, 49)], 1.8, "roji", "s30", "裏の抜け路地")
# v9n: 中段이 반듯한 격자라 宿場町다운 복잡함을 더함 — 町家 사이로 들어가 꺾여 막히는 袋小路, 南裏道 ↔ 中段の道를 잇는 鍵の手(크랭크)
FUKURO = road([(-26, 0.5), (-25, 8), (-29.5, 12), (-28.5, 19)], 1.5, "roji", "edo", "宿場裏の袋小路")
KAGI = road([(-20, 36.5), (-20, 41), (-26.5, 42.5), (-26.5, 48)], 1.8, "roji", "s30", "鍵の手の路地")
# 谷道: 西の谷 바닥 — 湧水(谷頭)에서 谷口까지, 물길 따라 휘어짐. 옛 渡し로 가던 길
W_FLOOR = [vfloor(VW, z, 1, 0.35 * math.sin(z / 17)) for z in (76, 60, 45, 30, 15, 0, -15, -30, -45, -60, -76)]
road(W_FLOOR, 3.6, "lane", "edo", "谷の道(西)")
W_FLOOR2 = [vfloor(VW, z, -1, 0.55) for z in (40, 25, 8, -10, -28, -46, -62)]   # v9f: 谷口 쪽으로 연장(목욕탕→강 외길 해소)   # 물길 건너편 골목(1950s)
road(W_FLOOR2, 2.2, "roji", "s30", "谷の路地")
for z_ in (32, -2, -26, -62): road([vfloor(VW, z_, -1, 0.55), vfloor(VW, z_, 1, 0.35 * math.sin(z_ / 17))], 1.8, "roji", "s30", "")
# 縁の道: 谷 가장자리(단구면). 아래 谷底가 내려다보이지만 내려가는 계단은 드묾
W_RIM_E = [vrim(VW, z, 1) for z in (55, 35, 15, -15, -40)]
W_RIM_W = [vrim(VW, z, -1) for z in (50, 25, 0, -25, -48)]
road(W_RIM_E, 3.0, "lane", "meiji", "谷の縁(西谷・東側)"); road(W_RIM_W, 3.0, "lane", "meiji", "谷の縁(西谷・西側)")
for z_, sd in ((40, 1), (-30, 1), (10, -1)):        # 縁 → 谷底 계단 3곳만
    stair(vrim(VW, z_, sd, 0.5), vfloor(VW, z_, sd, 0.9), 1.6, "s30", "谷の階段", jog=-2.2 * sd)
# 東の谷: 바닥 길(통학로, 谷口 → 谷頭 → 정문), 양쪽 縁, 계단, 아케이드 다리 아래 통과
reserve(np.array([(53, 100), (68, 100), (70, 112), (52, 112)]), "plaza", "谷頭の広場(湧水)")   # v9e: 谷頭 막다른 곳 = 통학로 쉼터, 집이 길 끝을 막지 않게
E_FLOOR = [vfloor(VE, z, -1, 0.35) for z in (-58, -45, -30, -15, 0, 25, 50, 75, 95, 106)] + [(64, 111)]   # v9g: 바닥 서쪽(동쪽은 東の谷川)
road(E_FLOOR, 4.0, "street", "s30", "川沿いの道(東の谷)・通学路")
SB0 = vfloor(VE, 24, -1, 0.35)
stair(SB0, (KW0[0] - 4.0, 12.6), 1.8, "meiji", "石橋のたもとの石段", jog=2.0, h=(hat(*SB0), hk))   # v9h: 바닥 길 ↔ 가도
# v9e: 谷頭(바닥 19.6) → 학교 앞 길(26.2) 6.6m는 길로 못 오름(옛 버전 54%). 谷頭 사면을 비스듬히 오르는 꺾인 계단 2줄기
stair((64, 111), (52, 123), 3.0, "s45", "谷頭の石段(通学路)", jog=2.0)
E_RIM_W = [vrim(VE, z, -1) for z in (-48, -20, 5)] ; E_RIM_W2 = [vrim(VE, z, -1) for z in (22, 45, 62)]
E_RIM_E = [vrim(VE, z, 1) for z in (-50, -25, -5)]
road(E_RIM_W, 2.7, "lane", "s30", "谷の縁(東谷・西側)")
road(E_RIM_E, 2.7, "lane", "s30", "谷の縁(東谷・東側)")
for z_, sd in ((-12, -1), (38, -1), (40, 1)):
    stair(vrim(VE, z_, sd, 0.5), vfloor(VE, z_, sd, 0.8), 1.6, "s35", "谷の階段", jog=2.2)
# 谷 옆면(v9c): 사면 중턱 등고선 골목 — 한쪽 끝만 谷底로 계단, 다른 끝은 막다름(縁과는 이어지지 않음).
# 근거: 谷戸 사면의 段々 주택지·崖上/崖下 路地. 아래 집은 掛け造り, 위 집은 擁壁 위.
def vmid(V, z, side, frac=0.5):
    x0 = vcx(V, z) + side * vwb(V, z); x1 = vrim(V, z, side, 0.0)[0]
    return (x0 + (x1 - x0) * frac, z)
SIDE_LANES = []   # v9c: 谷底에서 사면을 거슬러 오르다 중턱에서 막히는 坂路地(평행 줄무늬 방지)
for V, side, z_, era_ in ((VW, 1, 46, "s35"), (VW, 1, 22, "s35"), (VW, 1, -22, "s40"), (VW, 1, -46, "s45"),
                          (VW, -1, 34, "s35"), (VW, -1, 12, "s40"), (VW, -1, -36, "s45"),
                          (VE, -1, 36, "s40"), (VE, -1, -8, "s35"), (VE, 1, 26, "s45"), (VE, 1, -24, "s40")):
    f0 = vfloor(V, z_, side, 0.95 if V is VW else 0.7); m1 = vmid(V, z_ + 3, side, 0.55); m2 = vmid(V, z_ + 7, side, 0.8)
    if V is VW:   # v9l: 西の谷 坂路地는 바닥 길에서 출발하는 계단으로(예전: 바닥 길에서 몇 m 떨어진 60% 경사 골목 → 섬 7개)
        fl = vfloor(VW, z_, 1, 0.35 * math.sin(z_ / 17)) if side > 0 else vfloor(VW, z_, -1, 0.55)
        road([fl, f0], 1.6, "alley", era_, "坂路地(行き止まり)")
    SIDE_LANES.append(stair(f0, m2, 1.6, era_, "坂路地(行き止まり)", jog=2.0 if V is VE else -2.0 * side))
# v9g: 동쪽 사면의 계단·坂路地로 가는 小橋(개천 건넘)
for z_ in (40, 26, -24):
    road([vfloor(VE, z_, -1, 0.35), vfloor(VE, z_, 1, 0.75)], 2.0, "lane", "s35", "小橋")
# 학교 앞: 곧은 石段(걷는 학생, 裏門) + 踊り場 상점 앞을 지나는 급한 坂(자전거는 내려서 밈)
ISHI = [(46, 80), (46, 124)]
stair(ISHI[0], ISHI[1], 2.4, "s30", "心臓破りの石段", jog=0, rise=3.0, h=(hat(46, 80), hat(46, 124)))   # 곧은 축은 유지(학교 정면 시선), 3 m마다 踊り場 — 학교 계단 기준
xl = vcx(VE, 97)
road([(46, 97), (xl - 4, 97)], 2.0, "stairs", "s40", "踊り場の段", prof=[float(np.interp(97, [80, 124], [hat(46, 80), hat(46, 124)])), vfl(VE, 97)])
reserve(rect_c(xl + 9, 97, 9, 10), "plaza", "踊り場(文具・パン)")
# 메이지 — 철도: 단구애 A 발치(지상). 역은 東の台地 아래
def rail_z(x): return -82.0 + 0.012 * x
RAIL = np.array([(x, rail_z(x)) for x in np.arange(-225, 166, 6)], float)
s, m = line_mask(RAIL, 5.0); BLK[s][m & ~np.isin(BLK[s], [1])] = 3
STATION_X = 100
zr = rail_z(STATION_X)
EKI_S = (STATION_X, float(s1(STATION_X)) + 9)
EKI_N = (STATION_X + 6, zr - 17)          # v9i: 北口 = 低地 광장(계단 아래)
EKI_C = (STATION_X, zr - 6)               # v9i: 橋上 콘코스 북쪽 끝(段丘 높이 그대로 선로 위)
# 역앞 거리(1965 아케이드): 南口 → 東の谷을 다리로 건너 숙장으로(谷底 길은 다리 밑을 지남)
xb = vcx(VE, -30); XBE, XBW = vrim(VE, -36, 1, 1.0)[0], vrim(VE, -24, -1, 1.0)[0]   # v9g: 넓어진 谷 縁에 다리 끝을 맞춤
EKIMAE_A = [EKI_S, (82, -46), (XBE, -36)]
road(EKIMAE_A, 7.0, "shotengai", "meiji", "駅前通り(アーケード)")
hb0, hb1 = hat(XBE, -36), hat(XBW, -24)
road([(XBE, -36), (XBW, -24)], 6.0, "bridge", "s40", "谷を渡る橋(1965)", prof=[hb0, hb1])
EKIMAE_B = [(XBW, -24), (16, -16), (10, -4)]
road(EKIMAE_B, 7.0, "shotengai", "meiji", "駅前通り(アーケード)")
for a, b in (((82, -46), (86, -30)), ((24, -20), (20, -34))):
    road([a, b], 2.2, "roji", "s30", "横丁")
road([(86, -30), (96, -24), (100, -8)], 3.0, "lane", "s30", "アーケード裏")
# 東の台地(역 남쪽): 1960s 주택지 길 — 격자 아님, 휘고 막다름
road([(66, -10), (96, -8), (130, -12), (158, -10)], 4.0, "street", "s35", "東の道")
road([(118, -52), (117.5, -45.7)], 3.2, "lane", "s35", "")
# v9z: 로터리 ↔ 旧街道 동쪽: 버스가 다니게 2차로 최소 폭(5.5 m)으로 넓힘(원래 3.2 m 골목) — 노선버스는 가도 → 이 길 → 로터리에서 돌아 나감
road([(117.5, -45.7), (116, -26), (120, 0), (118, 18)], 5.5, "street", "s35", "駅前東通り")
road([(140, -50), (144, -30), (140, -14)], 3.0, "cul", "s45", "位置指定道路(袋路)")
road([(74, 34), (100, 36), (128, 32), (158, 36)], 3.4, "lane", "s40", "")
road([(96, 18), (98, 36), (94, 58)], 2.7, "lane", "s40", "")
road([(140, float(s2(140)) - 20), (156, float(s2(156)) - 8), (128, float(s2(128)) - 2), (154, float(s2(154)) + 8), (132, float(s2(132)) + 22)], 5.0, "street", "s25", "学校坂(九十九折)")
stair((141, float(s2(141)) - 14), (142, float(s2(142)) + 16), 1.8, "s30", "近道の階段", jog=-3.0)
# v9e: 学校坂이 그래프에서 떨어져 있었음 — 아래는 中段 동쪽 길(z≈34)에서 내려오는 길, 위는 学校前の道 끝과 이음
road([(140, 33), (138, 52), (140, float(s2(140)) - 20), (141, float(s2(141)) - 14)], 3.4, "lane", "s35", "坂下の道")
# 제방·둑마루 길(1950s 직강화)
LEVEE_PTS = np.array([(x, float(np.interp(x, RIVER[:, 0], RIVER[:, 1])) + (LEVEE_IN + LEVEE_OUT) / 2) for x in np.arange(-225, 166, 8)])
road(LEVEE_PTS, 4.0, "levee", "s25", "堤防道路", over=(0, 2, 5, 7, 8))
# 西の谷 길 → 谷口 건널목 → 저지대 → 다리(옛 渡し)
def levee_z(x): return float(np.interp(x, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1]))
LV_H = 4.4
# v9j: 渡しへの道는 둑마루까지, 朝霧橋는 둑마루 높이에서 출발(예전: 河川敷 바닥에서 출발해 수면을 따라감)
W_LOW = [W_FLOOR[-1], (-98, -92), (-100, -110), (-100, levee_z(-100))]
cutroad(W_LOW, 4.5, "street", "edo", "渡しへの道", [None, None, None, LV_H])
road([(-100, levee_z(-100)), (-100, -203)], 6.0, "bridge", "s05", "朝霧橋", over=(0, 1, 2, 4, 7), prof=[LV_H, 3.6])
# 저지대: 옛 곡류 길 + 논두렁 격자 → 1960~70s 택지
OLDRD = [tuple(p_) for p_ in resample(RIVER_OLD, 5) if p_[1] > levee_z(p_[0]) + 8]   # v9j: 둑을 넘어 河川敷로 빠지던 양 끝을 자름
road(OLDRD, 3.4, "lane", "s30", "旧河道の道")
def low_zone(x, z):
    return z < rail_z(x) - 7 and z > float(np.interp(x, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])) + 4
RAILSIDE = [(-165, rail_z(-165) - 8), (-100, rail_z(-100) - 8), (-70, rail_z(-70) - 8), (-64, rail_z(-64) - 15), (-10, rail_z(-10) - 15), (-4, rail_z(-4) - 8), (60, rail_z(60) - 8)]
road(RAILSIDE, 3.0, "lane", "meiji", "線路際の道")
road([(-88, rail_z(-88) - 8), (-87, -105), (-87, -118), (-89, -130), (-90, float(np.interp(-90, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])))], 2.0, "roji", "s35", "堤防への路地")   # v9f
gl = rotgrid(-90, -110, -0.06)
for u in (-30, 36, 66, 98, 128):
    vs = np.arange(-30, 40, 6); wb_ = wob(2.0, len(vs))
    pts = [gl(u + wb_[i], v) for i, v in enumerate(vs)]; pts = [p for p in pts if low_zone(*p)]
    if u in (98,): pts = pts[: max(3, len(pts) // 2)]
    if len(pts) > 2:
        top = (pts[-1][0], rail_z(pts[-1][0]) - 8)
        if 1.0 < pts[-1][1] - top[1] < 10 and -4 < pts[-1][0] < 60: pts = pts + [top]   # v9j: 線路際の道까지 이어 끊긴 畦道 해소
        road(pts, 3.2, "lane", "meiji", "畦道→生活道路")
for x0, z0, L in ((-60, -118, 24), (20, -120, 30.5), (140, -118, 22)):   # v9j: 가운데 袋路는 線路際の道까지 이어야 '입구'가 생김
    road([(x0, z0), (x0 + 1, z0 + L)], 4.0, "cul", "s45", "位置指定道路(袋路)")
road([EKI_N, (100, -112), (96, -128)], 5.0, "street", "taisho", "北口通り")
road([(62, -100), (140, -102)], 2.5, "lane", "s30", "駅裏横丁")
# 절 石段 → 건널목(절 앞), 東の谷口 → 계단 → 보행 지하도
stair((-30, -58), (-31, rail_z(-31) + 8), 2.2, "edo", "男坂(寺の石段)", jog=0)
# v9j→k: 女坂 양 끝을 男坂 위(門前)·아래(踏切 앞 길)에 붙임 — 예전엔 5 m씩 떨어져 女坂 전체가 섬이었음
_hw0 = hat(-30, -58)
cutroad([(-30.5, -58.5), (-34, -61), (-54, -64.5), (-36, -68), (-54, -71.5), (-36, -75), (-31, -78)], 2.4, "lane", "meiji", "女坂(つづら折り)",
        [_hw0, _hw0 - 0.2] + list(np.linspace(_hw0 - 2.9, 1.0, 4)) + [0.6])
road([(-31, rail_z(-31) + 8), (-31, rail_z(-31) - 9), (-28, -110)], 3.0, "lane", "meiji", "")
road([(-30, -58), (-20, -44), (-13, -40)], 2.4, "lane", "edo", "")
# v9k: 선로와 벼랑 A 사이 좁은 길(울타리 너머 선로) — 男坂·女坂 아래 ↔ 東の谷口. 중간에 墓地 옆 崖の階段
cutroad([(-31, -78), (-14, -77.6), (10, -77.0), (30, -75.5), (49, -73.0)], 1.8, "lane", "meiji", "線路と崖の間の道", [0.6] * 5)
road([(22, -33), (17, -42), (12, -57.5)], 1.8, "roji", "edo", "墓地の道")
stair((12, -58.5), (18, -76.4), 1.6, "s30", "崖の階段(墓地脇)", jog=1.5, h=(hat(12, -58.5), 0.6))
UNDER_TOP = vfloor(VE, -58)
road([UNDER_TOP, (UNDER_TOP[0], rail_z(52) + 9)], 2.2, "stairs", "s43", "谷口の階段")
UNDER = [(UNDER_TOP[0], rail_z(52) + 9), (UNDER_TOP[0], rail_z(52) - 9)]
road(UNDER, 2.5, "underpass", "s43", "地下道", over=(0, 3, 4, 5, 7, 8))
road([UNDER[1], (54, -118), (57, -131)], 3.0, "lane", "s40", "川沿いの道(低地)")   # v9g: 東の谷川를 따라 제방까지
stair((57, -131), (57, float(np.interp(57, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1]))), 2.0, "s40", "堤防の階段", jog=0)
road([(52.5, -100.5), (62, -100)], 2.5, "lane", "s30", "小橋")
def riv_z(x): return float(np.interp(x, RIVER[:, 0], RIVER[:, 1]))
road([(x_, riv_z(x_) + 19) for x_ in range(-100, 151, 10)], 2.5, "lane", "s50", "河川敷の道", over=(0, 1, 5, 7, 8))
for x_ in (-40, -5, 30, 80, 115):   # v9j: -5·80 추가(집·河川敷 사이 갈래)
    stair((x_, riv_z(x_) + 31), (x_, riv_z(x_) + 21), 2.0, "s40", "堤防の階段", jog=0, h=(hat(x_, riv_z(x_) + 31), -1.2))
for x_ in (-98, -31):
    s, m = line_mask(np.array([(x_, rail_z(x_) - 6), (x_, rail_z(x_) + 6)]), 2.3); BLK[s][m & (BLK[s] == 3)] = 4
# v9i: 자유통로는 段丘(南口) 높이 그대로 선로 위를 건너고, 北口는 계단으로 低地까지 내려감(예전: 37 m에 11 m 오르는 경사로)
HC = hat(*EKI_S)
s, m = line_mask(np.array([EKI_C, EKI_S]), 4.0); BLK[s][m & np.isin(BLK[s], [0, 3, 8])] = 4
ROADS.append(dict(pts=[list(EKI_C), list(EKI_S)], w=4.0, kind="bridge", era="h", name="橋上自由通路", h=[HC, HC]))
stair((EKI_C[0] + 2, EKI_C[1] - 1), (EKI_N[0] + 18, EKI_N[1] - 3), 3.0, "h", "北口の階段", jog=0, h=(HC, hat(*EKI_N)))
road([(EKI_N[0] + 18, EKI_N[1] - 3), EKI_N, (EKI_N[0] - 6, EKI_N[1] - 4)], 5.0, "plaza", "h", "北口広場")
CROSSINGS = [("踏切(谷口)", -98, rail_z(-98)), ("踏切(寺前)", -31, rail_z(-31)), ("地下道", UNDER_TOP[0], rail_z(52)), ("橋上自由通路", STATION_X, zr)]
# 벼랑 B(두 谷 사이 舌状台地 남쪽): 등고선 골목 + 지그재그 계단. 서쪽 끝은 西の谷頭(湧水), 동쪽 끝은 石段
SLOPE_X = (-48, 40)
CONTOUR = []
# v9o: 등고선 골목이 s2+오프셋(평면 곡선)이라 실제로는 35~50% 비탈을 오르내렸음 → 실제 등고선(같은 높이)을 따라감.
#      좌우로 ±1 m 흔들림만 주고 높이는 ±0.3 m 안. 아래 줄 15.5 m, 윗 줄 23.8 m.
def iso_z(x, h, z0, z1):
    zs = np.arange(z0, z1, 0.25); hs = np.array([hat(x, z) for z in zs]); k = int(np.argmax(hs >= h))
    return float(zs[k]) if hs[k] >= h else float(zs[-1])
UPPER_W = lambda x: float(np.interp(x, [-70, -30], [float(s2(-70)) + 22, float(s2(-30)) + 24]))
# v9p: 꺾임 되살림 — 골목을 16~28 m 토막으로 나누고, 토막마다 높이를 0.5~0.8 m 올리거나 내림.
#      토막 사이는 2~3단 계단(踊り場 없는 짧은 段) → 그 자리에서 골목이 1~2 m 옆으로 꺾임. 토막 안은 평평.
#      (v9b~v9n의 꺾임은 평면에서만 3 m 비켜 그어서, 계단 없이 골목 자체가 35~50% 비탈이 됐었음)
CONTOUR_KINKS = []
_RS = rng.getstate()   # 이 블록의 난수가 마을 나머지(필지·통로)를 흔들지 않게: 끝나면 상태를 되돌리고 v9o와 같은 수(2번)만 소비
for hlev, x0_, amp in ((15.5, -44, 0.2), (23.8, -36, 0.2)):   # 서쪽 x −48은 谷頭 우묵한 곳이라 −44에서 시작
    cuts = [float(x0_)]
    while cuts[-1] < 40 - 20: cuts.append(min(40.0, cuts[-1] + R(16, 28)))
    cuts[-1] = 40.0
    lv = [0.0]
    for _ in range(len(cuts) - 3): lv.append(float(np.clip(lv[-1] + rng.choice([-0.8, -0.5, 0.5, 0.8]), -0.8, 0.8)))   # ±0.8 안: 마지막 토막(0)으로 돌아올 때도 한 번에 0.8 m 이하
    lv.append(0.0)   # 양 끝은 hlev — 石段·湧水 쪽 이음이 그대로 맞게
    full = []; prev = None
    for k in range(len(cuts) - 1):
        a_, b_ = cuts[k] + (1.2 if k else 0.0), cuts[k + 1]
        xs_ = np.r_[np.arange(a_, b_, 4.0), b_]; wb_ = wob(amp, len(xs_)); h_ = hlev + lv[k]
        pts = [(float(x), iso_z(x, h_ + wb_[i], float(s2(x)) - 24, float(s2(x)) + 24)) for i, x in enumerate(xs_)]
        road(pts, 1.8, "alley", "s35", "等高線の路地")
        if prev is not None:
            stair(prev[0], pts[0], 1.8, "s35", "等高線の路地(段)", jog=0, h=(prev[1], h_))
            CONTOUR_KINKS.append((pts[0], round(h_ - prev[1], 2)))
        full += pts; prev = (pts[-1], h_)
    CONTOUR.append(np.array(full))   # 집 붙이기(frontage)·양 끝 이음용 전체 줄
rng.setstate(_RS); rng.uniform(0, 1); rng.uniform(0, 1)
# 동쪽 끝 → 心臓破りの石段의 같은 높이 지점. 石段은 곧은 한 줄기라 높이가 직선으로 오름(지형은 S자) →
#   아래 줄은 지형 높이와 거의 같고, 윗 줄은 石段 옆 지형을 2 m 깎아(切通し) 같은 높이에서 만남
H_ISHI = (hat(*ISHI[0]), hat(*ISHI[1]))
for ln, hlev in zip(CONTOUR, (15.5, 23.8)):
    zl = float(np.interp(hlev, H_ISHI, [ISHI[0][1], ISHI[1][1]]))
    cutroad([ln[-1], (ISHI[0][0] - 1.4, zl)], 1.8, "alley", "s35", "等高線の路地", [hlev, hlev])
# 서쪽 끝: 아래 줄은 西の谷頭(湧水)로 내려가는 石段, 윗 줄은 上段の道에 합류
stair(tuple(CONTOUR[0][0]), (W_FLOOR[0][0] + 2.0, W_FLOOR[0][1] + 1.0), 1.6, "edo", "湧水への石段", jog=0)
stair((-42.0, UPPER_W(-42.0)), tuple(CONTOUR[1][0]), 1.8, "s35", "等高線の路地(段)", jog=0)
for x in (-30, 12):
    zb = float(s2(x))
    stair((x, zb - 21), (x - 1, zb + 22), 1.6, "s35", "階段", jog=3.0)
# v9m: 崖下の道 양 끝이 縁에서 谷底로 4 m 만에 3~5 m 떨어지는 55~62% 비탈이었음 → 길은 縁까지, 谷底로는 계단
CF_W, CF_E = (vrim(VW, 61.5, 1, 0.5)[0], 61.3), (vrim(VE, 65.5, -1, 0.5)[0], 65.2)
CLIFF_FOOT = [CF_W, (-44, float(s2(-44)) - 20), (-14, float(s2(-14)) - 22), (20, float(s2(20)) - 21), CF_E]
road(CLIFF_FOOT, 3.0, "lane", "edo", "崖下の道")
stair(CF_W, vfloor(VW, 62), 2.0, "edo", "崖下の道の石段(西)", jog=0)
stair(CF_E, vfloor(VE, 66), 2.0, "edo", "崖下の道の石段(東)", jog=0)
road([(-40, 48), (-10, 50), (28, 49)], 3.0, "lane", "s30", "中段の道")
# 上段: 舌状台地 위 ひな壇과 학교 앞 길
SCH_Z = 124.0
# v9q: 서쪽 끝이 골짜기 머리 움푹한 곳(22 m)으로 내려가 31%였음 → 벼랑 가장자리(26 m)를 따라 돎
UPPER_WEND = (-72.0, 110.0)
UPPER_RD = [UPPER_WEND, (-50, 108.5), (-38, 105.5), (-30, float(s2(-30)) + 24), (20, float(s2(20)) + 26), (46, SCH_Z - 1)]
road(UPPER_RD, 4.5, "street", "s50", "上段の道")
road([(66, SCH_Z - 1), (150, SCH_Z - 1), (150, float(s2(150)) + 22), (132, float(s2(132)) + 22)], 4.5, "street", "s45", "学校前の道")
road([(46, SCH_Z - 1), (66, SCH_Z - 1)], 3.0, "lane", "s45", "")
# 서쪽: 西の谷 서쪽 中段 옛 농가 길
road([vrim(VW, -40, -1), (-130, -30), (-150, -40)], 3.0, "lane", "meiji", "")
road([(-150, 20), (-126, 22), vrim(VW, 25, -1)], 3.0, "lane", "meiji", "")
# 用水路: 西の谷頭 湧水 → 谷底 → 谷口 → 저지대
CHANNEL = [vfloor(VW, z, 1, -0.15) for z in (78, 60, 40, 20, 0, -20, -40, -60, -78)] + [(-104, -96), (-90, -116)]

# ---------------------------------------------------------------- 7. 예약지·시설
reserve(rect_c(STATION_X - 2, zr - 7.0, 80, 3.5), "platform"); reserve(rect_c(STATION_X - 2, zr + 7.0, 80, 3.5), "platform")
building(rect_c(STATION_X, zr, 14, 24), "h", "station", 2)   # 橋上駅舎: 층고 6 m×2 → 지붕 12.6 m, 콘코스(11.7 m)는 2층 안
RESERVED.append(dict(poly=rect_c(STATION_X + 6, float(s1(STATION_X)) + 16, 26, 12).round(2).tolist(), kind="label", label="南口(段丘上)"))
reserve(rect_c(STATION_X + 14, zr - 18, 22, 10), "plaza", "北口(低地)")
reserve(rect_c(40, zr - 14, 40, 12, 0.02), "parking", "旧貨物ヤード→月極駐車場")
reserve(rect_c(134, float(s1(134)) + 18, 20, 12), "parking", "駐輪場")
building(rect_c(28, zr - 15, 14, 8), "meiji", "warehouse", 1)
building(rect_c(130, -118, 24, 12, -0.05), "taisho", "sawmill", 1)
reserve(rect_c(-118, -104, 20, 9, 0.0), "pond", "旧河道の池")
# 절: 舌状台地 끝(벼랑 A 위). 묘지는 절 옆 벼랑 끝
TEMPLE = rect_c(-14, -50, 34, 22, 0.03); reserve(TEMPLE, "temple", "寺(台地の突端)")
building(rect_c(-14, -52, 14, 11, 0.03), "edo", "hondo", 1)
building(rect_c(-13, -40.5, 6, 3, 0.03), "edo", "sanmon", 1)
reserve(rect_c(14, -54, 18, 12), "cemetery", "墓地(崖際)")
# 西の谷頭: 湧水·水神, 벼랑 B 서쪽 斜面林·鎮守
reserve(rect_c(vcx(VW, 74) + 6, 74, 10, 8), "shrine", "湧水・水神")
SLOPE_W = np.array([(-220, float(s2(-220)) - 14), (-82, float(s2(-82)) - 14), (-82, float(s2(-82)) + 16), (-220, float(s2(-220)) + 16)])
reserve(SLOPE_W, "forest", "斜面林・竹林")
reserve(rect_c(-147, 97, 44, 28, -0.61), "shrine", "鎮守の杜(朝霧神社·북동향 확장)")
# 북동향 넓은 돌계단(hero_shrine.py) 입구(-122.9, 62.6)로 연결되는 참배 진입로
road([W_RIM_W[0], (-112, 56), (-123, 62.5)], 3.2, "lane", "edo", "鎮守への道")
reserve(rect_c(30, 6, 4, 4), "shrine", "祠(枡形)")
for x_ in (-56, 18, 36, 76, 128):
    if abs(x_ - 14) < 10: continue
    building(rect_c(x_, float(s1(x_)) + 2.5, 6, 5), rng.choice(["s40", "s50"]), "kakedashi", 2)
reserve(rect_c(-40, 4.5, 20, 6), "plaza", "本陣跡(門・前庭)")
building(rect_c(-40, 18, 18, 14), "edo", "honjin", 2); building(rect_c(-40, 7.6, 5, 2.4), "edo", "gate", 1)
reserve(rect_c(-20, -9, 4, 2.5), "shrine", "高札場跡")
reserve(rect_c(-9, 4.5, 1.6, 1.6), "shrine", "道標")
reserve(rect_c(19, -5, 1.6, 1.6), "shrine", "常夜灯")
reserve(rect_c(-6, -8, 2.5, 2.5), "shrine", "地蔵")
# v9j: 堤防の坂(坂路)는 둑 비탈을 따라 비스듬히(길이 36 m, 약 11%) — 예전 13 m 직선은 28%였음
for xf, xt in ((-122, -158), (5, 33), (70, 106)):   # 畦道 끝에서 출발, 다른 畦道 끝과 겹치지 않는 방향으로
    cutroad([(xf, levee_z(xf) + 8.5), (xt, levee_z(xt) + 2.0)], 3.0, "lane", "s30", "堤防の坂", [0.6, LV_H])
# 짧은 堤防の階段(저지대 → 둑마루): 나머지 畦道 끝
for xf in (-57, -24, 38):
    stair((xf, levee_z(xf) + 8.5), (xf, levee_z(xf) + 2.0), 1.8, "s40", "堤防の階段", jog=0, rise=4.0, h=(0.6, LV_H))
# 朝霧橋 옆: 둑마루 → 河川敷
stair((-90, levee_z(-90) + 1.0), (-90, riv_z(-90) + 20.5), 2.0, "s40", "堤防の階段", jog=0, h=(LV_H, -1.2))
reserve(rect_c(-86, float(np.interp(-86, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])) + 2, 5, 8), "shrine", "樋門")
# v9i: 南口 ロータリー(1970s, 버스 1대·택시 2대 크기 타원) — 역 계단 · 駅前通り · 東の台地 골목을 묶음
RC = (STATION_X + 8, float(s1(STATION_X)) + 17)
ROT = [(RC[0] + 9.5 * math.cos(a), RC[1] + 5.5 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 25)]
road(ROT, 4.5, "street", "s45", "駅前ロータリー")
road([EKI_S, (RC[0] - 7, RC[1] - 4)], 4.0, "plaza", "s45", "南口広場")
road([(RC[0] + 9.5, RC[1]), (117.5, RC[1])], 5.5, "street", "s45", "駅前ロータリー")
reserve(rect_c(RC[0], RC[1], 7, 3), "forest", "植え込み・時計")
reserve(rect_c(RC[0], RC[1] + 9, 8, 2.5), "shrine", "バス停・タクシー")
building(rect_c(127.2, -40, 13, 11, 0.05), "taisho", "ryokan", 2); RESERVED.append(dict(poly=rect_c(127.2, -40, 13, 11).tolist(), kind="label", label="駅前旅館"))
reserve(rect_c(-2, 44, 4, 4), "shrine", "火の見櫓")
reserve(rect_c(22, 42, 5, 5), "pool", "防火水槽")
building(rect_c(vcx(VW, -40) + 4, -40, 13, 11, 0.02), "s30", "sento", 1); RESERVED.append(dict(poly=rect_c(vcx(VW, -40) + 4, -40, 13, 11).tolist(), kind="label", label="銭湯"))
reserve(rect_c(8, 56, 18, 12, 0.03), "parking", "公民館・消防団")
building(rect_c(12, 57.5, 11, 7, 0.03), "s40", "kominkan", 2); building(rect_c(1, 57, 5, 6, 0.03), "s40", "store", 1)   # v9m: 예약지만 있고 건물이 없었음(공민관 + 소방 펌프 창고)
building(rect_c(86, 4, 12, 9, 0.08), "taisho", "post", 2); RESERVED.append(dict(poly=rect_c(86, 4, 12, 9).tolist(), kind="label", label="郵便局(洋館)"))
# ---- 朝霧高校 v9e-3: 汐見台小 配置図(p.13)를 180° 돌려 이식. 운동장은 북쪽(学校前の道 쪽), 校舎는 남쪽 테라스 위.
# PDF 좌표 (u, v) → 우리 (x = 149 - u, z = 233 - v). 높이: 운동장 26.3 / 1F·테라스 27.0 / 안뜰·뒤뜰·2F 30.8 (FH 3.8)
SCH_LG, SCH_L0 = 26.3, 27.0; SCH_FH = 3.8; SCH_L1 = SCH_L0 + SCH_FH
def sch_rect(u0, u1, v0, v1): return np.array([(149 - u1, 233 - v1), (149 - u0, 233 - v1), (149 - u0, 233 - v0), (149 - u1, 233 - v0)])
reserve(np.array([(22, SCH_Z + 1), (158, SCH_Z + 1), (158, Z1), (22, Z1)]), "school", "")
for xa, xb in ((22, 88), (94, 147), (153, 158)):
    road([(xa, SCH_Z + 1.5), (xb, SCH_Z + 1.5)], 0.4, "fence", "s45", "学校の柵")
SCH_BLDG = [  # (kind, label, u0, u1, v0, v1, floors)
    ("gym", "체육관", 0, 40, 20, 47, 2),
    ("school_a", "A동(특별교실)", 0, 33, 56, 71, 3),
    ("corridor", "연결복도", 40, 45, 20, 43, 3),
    ("school_admin", "관리동", 45, 80, 12.5, 23.5, 3),
    ("school_main", "본관(일반교실)", 45, 80, 43, 65, 3),
    ("school_hall", "큰계단 홀", 81, 93, 16, 58.5, 3),
    ("school_b", "B동(일반교실)", 93, 127, 38, 61, 3),
    ("school_canteen", "식당·부실", 94, 126, 0, 28, 1)]
for k_, lb_, u0, u1, v0, v1, fl_ in SCH_BLDG:
    building(sch_rect(u0, u1, v0, v1), "s45", k_, fl_)
reserve(sch_rect(-10, 14, 80, 106), "ground", "운동장①")
reserve(sch_rect(63, 127, 82, 106), "ground", "운동장②")
reserve(sch_rect(14, 38, 80, 103), "forest", "숲·원형계단")
reserve(sch_rect(45, 80, 24, 42), "plaza", "안뜰(2F)")
reserve(sch_rect(0, 127, 71, 80), "plaza", "")          # 테라스(1F 앞)
reserve(sch_rect(9, 33, 48, 55), "plaza", "")           # 드라이 에어리어
reserve(sch_rect(93, 127, 28, 37), "plaza", "")         # 녹색 안뜰
# 구름다리: A동 2F ↔ 본관 2F (12 m, 실내) + 3F 옥상 통로(지붕 없음, 난간 1.3 m)
SCH_BRIDGE = [(116.5, 172.0), (103.5, 172.0)]
ROADS.append(dict(pts=[list(p_) for p_ in SCH_BRIDGE], w=4.0, kind="bridge", era="s45", name="구름다리(2F 실내)", h=[SCH_L1, SCH_L1]))
ROADS.append(dict(pts=[list(p_) for p_ in SCH_BRIDGE], w=4.0, kind="bridge", era="s45", name="구름다리(3F 옥상)", h=[SCH_L1 + SCH_FH] * 2))
SCHOOL_GATE = (91, SCH_Z + 1); BACK_GATE = (150, SCH_Z + 1)
road([SCHOOL_GATE, (91, 153)], 5.0, "street", "s45", "正門の園路")          # 정문 → 운동장 사이 園路 → 테라스
road([(22, 157.5), (149, 157.5)], 3.0, "lane", "s45", "テラス")               # 1F 앞 테라스 길
road([(62, 157.5), (62, 175)], 4.0, "lane", "s45", "大階段ホール入口")
road([(110, 162), (110, 186)], 2.5, "lane", "s45", "구름다리 밑 골목")
road([BACK_GATE, (150, 157.5)], 3.0, "lane", "s45", "東門")
# 舌状台地 위 ひな壇(1975): 2단, RC L형 擁壁, 막다른 길
for row, zc in enumerate((SCH_Z - 6, SCH_Z + 10)):
    for k in range(6 if row == 0 else 5):
        xc = -46 + k * 13 + row * 4
        building(rect_c(xc, zc, 8.5, 8.5), rng.choice(["s50", "s50", "s55", "h"]), "house", 2)
    WALLS.append(([(-52, zc - 6), (28 if row == 0 else 20, zc - 6)], "rc"))
road([(30, float(np.interp(30, [20, 46], [float(s2(20)) + 26, SCH_Z - 1]))), (20, SCH_Z + 2), (-52, SCH_Z + 2)], 4.5, "cul", "s50", "ひな壇の道(袋路)")   # v9e: 上段の道에서 들어감
# v9f: 袋路를 풀어 고리로 — 앞줄 집 사이 路地 2개(上段の道로), 서쪽 끝은 畑 가장자리를 돌아 계단으로 내려감
for x_ in (-39.5, -13.5):
    road([(x_, SCH_Z + 2), (x_, float(np.interp(x_, [-38, -30, 20], [105.5, float(s2(-30)) + 24, float(s2(20)) + 26])))], 1.8, "roji", "s50", "ひな壇の路地")
road([(-52, SCH_Z + 2), (-62, SCH_Z), (-64, 109.4)], 2.0, "roji", "s50", "畑沿いの路地")
# v9q: 예전 계단은 큰길의 움푹한 끝으로 내려갔음 → 벼랑 가장자리에서 골짜기 머리 샘까지 내려가는 돌계단으로
stair((-64, 108.2), (-63.2, 79.0), 1.6, "edo", "谷頭の石段", jog=1.5)
reserve(np.array([(-220, 127.0), (20.0, 127.0), (20.0, Z1), (-220, Z1)]), "forest", "朝霧山(裏山)")
road([UPPER_WEND, (-74, 125)], 3.0, "lane", "meiji", "農道")

# ---------------------------------------------------------------- 7b. 東の谷川 (v9g)
# 谷頭 湧水 → 谷底 동쪽 → 谷口 → 철길 밑 暗渠 → 저지대 대각선 → 樋門(제방 밑) → 本川. 길보다 0.6~1.8 m 낮은 수직 호안
STREAM_E = [vfloor(VE, z, 1, k) for z, k in ((101, 0.25), (95, 0.4), (75, 0.35), (50, 0.35), (25, 0.35), (0, 0.35), (-30, 0.35), (-55, 0.5), (-80, 0.5))] \
    + [(60, -92), (61, -106), (62, -120), (63.5, -132), (64, -146), (64, -159)]
def carve_stream(pts, w0, w1, d0, d1):
    rp = resample(np.asarray(pts, float), 1.0); n = len(rp); t = np.linspace(0, 1, n)
    surf = np.array([hat(*q) for q in rp]); dep = d0 + (d1 - d0) * np.clip(t * 4, 0, 1)
    bot = np.minimum.accumulate(surf - dep)              # 하류로 갈수록 낮아지기만
    hw = (w0 + (w1 - w0) * t) / 2
    s_, m_ = line_mask(rp, hw.max())
    px, pz = GX[s_][m_], GZ[s_][m_]
    k = np.argmin((px[:, None] - rp[None, :, 0]) ** 2 + (pz[:, None] - rp[None, :, 1]) ** 2, axis=1)
    inside = np.hypot(px - rp[k, 0], pz - rp[k, 1]) < hw[k]
    skip = np.zeros((NZ, NX), bool)                       # 땅 높이로 건너는 길(小橋·暗渠)·철도·제방(樋門)
    bb0, bb1 = rp.min(0) - 10, rp.max(0) + 10
    for rd in ROADS:
        if rd["kind"] in ("bridge", "underpass", "fence"): continue
        q = np.asarray(rd["pts"], float)
        if (q.max(0) < bb0).any() or (q.min(0) > bb1).any(): continue
        sr, mr = line_mask(q, rd["w"] / 2); skip[sr] |= mr
    skip |= np.isin(BLK, [2, 3])
    jj, ii = np.nonzero(m_); jj = jj + s_[0].start; ii = ii + s_[1].start
    sel = inside & ~skip[jj, ii]
    jj, ii, kk = jj[sel], ii[sel], k[sel]
    H[jj, ii] = np.minimum(H[jj, ii], bot[kk]); BLK[jj, ii] = 1
    return rp, bot, hw
STREAM_RP, STREAM_BOT, STREAM_HW = carve_stream(STREAM_E, 2.6, 4.5, 0.6, 1.8)
reserve(rect_c(64, float(np.interp(64, LEVEE_PTS[:, 0], LEVEE_PTS[:, 1])), 6, 3), "shrine", "樋門(東の谷川)")
reserve(rect_c(vcx(VE, 60) + 3, 60, 5, 3), "shrine", "階段護岸(물가 계단)")
RESERVED.append(dict(poly=rect_c(0, riv_z(0) + 27, 40, 6).tolist(), kind="label", label="土手(잔디 비탈)·河川敷"))
RESERVED.append(dict(poly=rect_c(72, -110, 8, 8).tolist(), kind="label", label="주인공 집(후보)"))

# ---------------------------------------------------------------- 8. 특수 필지
def _at(M, x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1)); return M[j, i]
def in_valley(x, z): return _at(VALLEY_ID, x, z) > 0
def zone_tani(x, z): return in_valley(x, z) and float(s1(x)) + 2 < z < float(s2(x)) - 14
def zone_shuku(x, z): return -64 < x < 36 and -44 < z < 34 and not in_valley(x, z)
def zone_eki(x, z): return x >= 58 and float(s1(x)) + 3 < z < 10 and not in_valley(x, z)
def zone_low(x, z): return low_zone(x, z)
def zone_slope(x, z): return (-50 < x < 44 and abs(z - float(s2(x))) < 18) or (40 < x < 84 and float(s2(x)) - 16 < z < SCH_Z - 2)
def zone_mid(x, z): return float(s1(x)) + 4 < z < float(s2(x)) - 18 and not in_valley(x, z)
def zone_school_front(x, z): return 28 < x < 86 and 60 < z < SCH_Z + 2
for side in (-1, 1):
    frontage(KAIDO_S, 3.0, side, r_machiya, (3.6, 11), (30, 38), zone=zone_shuku, gap=(0, 0.25))
    frontage(KAIDO_W[3:], 3.0, side, r_machiya, (3.6, 9), (24, 32), zone=zone_shuku, gap=(0, 0.25))
    frontage(EKIMAE_A, 3.5, side, r_shop, (4, 8), (14, 20), zone=zone_eki, gap=(0, 0.1))
    frontage(EKIMAE_B, 3.5, side, r_shop, (4, 8), (14, 20), zone=zone_shuku, gap=(0, 0.1))
    frontage([(62, -100), (140, -102)], 1.25, side, lambda F, w, D: r_bar(F, w, D, rng.choice(["s30", "s35", "s40"])), (3.6, 5.5), (8, 10), zone=low_zone, gap=(0, 0.2))
    frontage(W_FLOOR[2:9], 1.8, side, lambda F, w, D: r_mini(F, w, D, rng.choice(["s30", "s35", "s40", "s45"])), (4.5, 7.5), (8, 11), zone=zone_tani, gap=(0.3, 0.8))
    frontage(E_FLOOR[0:6], 2.0, side, lambda F, w, D: r_mini(F, w, D, rng.choice(["s35", "s40", "s45", "s55"])), (4.5, 7), (7, 10), zone=zone_tani, gap=(0.2, 0.6))
    frontage(W_FLOOR2, 1.1, side, lambda F, w, D: r_mini(F, w, D, rng.choice(["s30", "s35", "s40"])), (4, 6.5), (7, 9), zone=zone_tani, gap=(0.2, 0.5))
    for ln in SIDE_LANES:
        frontage(ln, 0.9, side, lambda F, w, D: r_slope(F, w, D, rng.choice(["s35", "s40", "s45", "s50"])), (5.5, 8), (7, 10), zone=zone_tani, gap=(0.4, 1.2))
    frontage(E_FLOOR[6:9], 2.0, side, lambda F, w, D: r_shop(F, w, D, rng.choice(["s35", "s45", "s55"])), (4.5, 7), (8, 11), zone=zone_slope, gap=(0.2, 0.6))
_RS2 = rng.getstate(); rng.seed(5005)   # v9p: 벼랑 B 집 붙이기는 자기 난수 — 여기 길 모양이 바뀌어도 뒤따르는 마을 전체 배치가 흔들리지 않게
for ln in CONTOUR:
    for side in (-1, 1):
        frontage(ln, 0.9, side, lambda F, w, D: r_slope(F, w, D, rng.choice(["s30", "s35", "s40", "s45"])), (7, 10), (8, 11), zone=zone_slope, gap=(0.5, 1.5))
    WALLS.append((np.asarray(ln).tolist(), "mixed"))
rng.setstate(_RS2)
def alley_houses(pts, hw, eras, wr=(4.5, 6.5), dr=(6, 8), kind="house"):
    """v9n: 골목 양쪽에 작은 집을 바짝 붙임. 깊은 町家 필지(BLK 5) 안이라도 빈 데면 짓는다 — 길·건물·물만 피함."""
    P_ = Poly(pts); n_ = 0
    for side in (-1, 1):
        s = R(1.8, 2.4)   # 양 끝 2 m는 비움(이어지는 길 폭)
        while s < P_.L - 2.0:
            w = R(*wr); w = min(w, P_.L - 2.0 - s)
            if w < 3: break
            p, t = P_.at(s + w / 2); nn = perp(t) * side
            F = Frame(p - t * w / 2 + nn * (hw + R(0.2, 0.5)), t, nn)
            d = R(*dr)
            while d >= 3.5:   # 뒤쪽이 다른 길·집에 닿으면 얕게 줄여 봄
                q_ = F.rect(0.15, w - 0.15, 0.15, d); r_ = sub(q_)
                if r_ and not hits(q_, {1, 2, 3, 6, 7}) and (BLK[r_[0]][r_[1]] == 4).mean() < 0.06: break   # 길 가장자리 걸침(6% 미만)은 허용, 중심선은 building()이 막음
                d -= 0.5
            if d >= 3.5 and building(F.rect(0, w, 0, d), rng.choice(eras), kind, 2): n_ += 1
            s += w + R(0.2, 0.6)
    return n_
NFK = alley_houses(FUKURO, 0.75, ["meiji", "taisho", "s30"]); NKG = alley_houses(KAGI, 0.9, ["s30", "s35", "s40"])
print("v9n 골목 집:", NFK, NKG)
ALLEYS = ALLEYS
SAMP = np.array(SAMPLES)
def nearest_road(x, z):
    d = np.hypot(SAMP[:, 0] - x, SAMP[:, 1] - z); i = int(np.argmin(d)); return SAMP[i], d[i]
ZONES = [("宿場", zone_shuku, 0.72), ("駅前", zone_eki, 0.74), ("低地", zone_low, 0.58), ("谷", zone_tani, 0.62),
         ("中段", lambda x, z: zone_mid(x, z) and not zone_shuku(x, z) and not zone_eki(x, z) and not zone_slope(x, z), 0.50),
         ("斜面", zone_slope, 0.40)]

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
ZRULE = {"谷": ((4.5, 7), 10, 8, 0.2, 0.3, (6.5, 8.5), 0.04),
         "宿場": ((5.5, 9), 16, 12, 0.0, 0.0, (10, 14), 0.06),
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
    rid_jit = np.array([np.random.default_rng(_seed("road", *np.asarray(rd["pts"], float)[0], *np.asarray(rd["pts"], float)[-1], rd["name"])).uniform(0, 50) for rd in ROADS])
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
        LOTS.append(dict(zone=nm, band=b, area=round(area, 1), x=float(GX[jj_, ii_].mean()), z=float(GZ[jj_, ii_].mean()), key=int(key)))
        rr = np.random.default_rng(_seed("lot", nm, b, round(LOTS[-1]["x"]), round(LOTS[-1]["z"])))   # v9w: 필지마다 자기 난수
        d = DIST[jj_, ii_]
        if b == 2 or rr.random() < vac or area < (16 if nm == "谷" else 35):   # 谷底 下町: 작은 長屋·小屋 허용
            BLK[jj_, ii_] = 5; LOTS[-1]["use"] = "vacant" if b < 2 else "field"; continue
        d0 = d.min()
        lo = d0 + (sb if b == 0 else rr.uniform(0.8, 2.0)); hi = lo + rr.uniform(*dep) * (1.0 if b == 0 else 0.9)
        gcell = int(round(gap / RES)) if b == 0 else max(1, int(round(gap / RES)))
        inn = INT[min(gcell, 2)][jj_, ii_]
        sel = (d >= lo) & (d <= hi) & inn
        BLK[jj_, ii_] = 5
        if sel.sum() * RES * RES < (12 if nm == "谷" else 22): LOTS[-1]["use"] = "vacant"; continue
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
        kinds = {"谷": "mini", "宿場": "machiya", "駅前": "shop", "低地": "mini", "中段": "house", "斜面": "slope_house"}
        era = {"谷": ["s30", "s35", "s40", "s45", "s55"], "宿場": ["s30", "s40", "s50", "h"], "駅前": ["taisho", "s30", "s40", "s55"], "低地": ["s40", "s45", "s50", "s55", "h"],
               "中段": ["meiji", "s30", "s35", "s40", "s55", "h"], "斜面": ["s35", "s40", "s45"]}[nm]
        LOTS[-1]["use"] = "built"; LOTS[-1]["era"] = e_ = rr.choice(era) if b == 0 else rr.choice(era[-3:])
        kd = kinds[nm] if b == 0 else "backhouse"
        if nm == "低地" and rr.random() < 0.12: kd = "apart"
        if nm == "中段" and b == 0 and rr.random() < 0.08: kd = "apart"
        poly = rect_of(sel)
        if poly is None: LOTS[-1]["use"] = "vacant"; continue
        if not building(poly, e_, kd, 3 if kd == "machiya" and rr.random() < 0.1 else 2): LOTS[-1]["use"] = "vacant"; continue   # v9n: 길 위로 넘친 필지는 빈터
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
        rr = np.random.default_rng(_seed("alley", round(cx), round(cz)))
        # 필지 가장자리 쪽으로 옮긴 길 위 점에서 필지 중심까지
        off = rr.choice([-1, 1]) * rr.uniform(2, 4)
        a = np.array([x + tx * off, z + tz * off]); bpt = np.array([cx, cz])
        ja, ia = int((a[1] - Z0) / RES), int((a[0] - X0) / RES)
        if not (0 <= ja < NZ and 0 <= ia < NX and BLK[ja, ia] == 4): a = np.array([x, z])   # v9q: 굽은 길 끝에서 옆으로 옮긴 점이 길 밖이면 길 위 점 그대로(섬 방지)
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
# v9z: 버스 길(駅前東通り·로터리 연결)은 꺾인 곳에서 맞춘 네모 필지가 길 위로 1 m 넘게 나옴 → 길 쪽 변만 길 가장자리 + 0.1 m 로 물림
def _trim_to_road(names, pad=0.1):
    rds = [np.asarray(r["pts"], float) for r in ROADS if r["name"] in names and r["w"] >= 5]
    ws = [r["w"] for r in ROADS if r["name"] in names and r["w"] >= 5]
    def dd(q):
        best = 1e9
        for P_, w_ in zip(rds, ws):
            for a, b in zip(P_[:-1], P_[1:]):
                e = b - a; t = np.clip(np.dot(q - a, e) / max(np.dot(e, e), 1e-9), 0, 1); best = min(best, np.linalg.norm(a + e * t - q) - w_ / 2)
        return best
    n_ = 0
    for b in BUILDINGS:
        if b["kind"] not in PLAIN or len(b["poly"]) != 4: continue
        Q = np.asarray(b["poly"], float)
        for _ in range(3):
            pen = [-dd(Q[k] + (Q[(k + 1) % 4] - Q[k]) * t) + pad for k in range(4) for t in np.linspace(0, 1, 9)]
            if max(pen) <= 0.02: break
            k = int(np.argmax(pen)) // 9                                  # 가장 많이 나온 변의 두 꼭짓점을 맞은편 변 쪽으로
            i0, i1 = k, (k + 1) % 4; j0, j1 = (k + 3) % 4, (k + 2) % 4
            u = Q[j0] - Q[i0]; L = np.linalg.norm(u); u /= L
            mv = min(max(pen) + 0.02, L - 4.0)
            if mv <= 0: break
            Q[i0] += u * mv; Q[i1] += u * mv; n_ += 1
        b["poly"] = Q.round(2).tolist()
    return n_
print("버스 길 필지 물림", _trim_to_road(("駅前東通り", "駅前ロータリー")))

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
H_NAT = H_PRE.copy()
# 학교 부지 조성(v9e-3): 운동장 26.3 / 테라스·1F 27.0 / 안뜰·뒤뜰·2F 30.8. 경계는 擁壁·法面·건물 자체
SCHOOL_TERR = []
for (za, zb, lv, lab_) in ((SCH_Z + 1, 152.5, SCH_LG, "운동장단"), (152.5, 209.0, SCH_L0, "1F·테라스단"), (209.0, Z1, SCH_L1, "뒤뜰·2F단")):
    r_ = sub(np.array([(22, za), (158, za), (158, zb), (22, zb)]), 0)
    if r_:
        sl_, m_ = r_; vol = float((lv - H[sl_][m_]).sum() * RES * RES)
        hh_ = H[sl_]; hh_[m_] = lv; H[sl_] = hh_; SCHOOL_TERR.append((lab_, lv, round(vol)))
r_ = sub(sch_rect(45, 80, 24, 42), 0)            # 안뜰도 2F 높이
if r_: sl_, m_ = r_; hh_ = H[sl_]; hh_[m_] = SCH_L1; H[sl_] = hh_
print("school terraces (이름, 높이, 흙 m3 +메움/-깎음):", SCHOOL_TERR)
# ひな壇(1975): 행마다 평탄 패드, 행 사이 RC L형 擁壁
for row, zc in enumerate((SCH_Z - 6, SCH_Z + 10)):
    xe_ = 30 if row == 0 else 21
    poly_ = np.array([(-52, zc - 5), (xe_, zc - 5), (xe_, zc + 6), (-52, zc + 6)]); r_ = sub(poly_, 0)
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
        if r2: sl2, m2 = r2; m2 = m2 & ~np.isin(BLK[sl2], [1, 4]); hh2 = H[sl2]; hh2[m2] = pad; H[sl2] = hh2   # v9e: 마당이 길 면을 덮지 않게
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
# ---------------------------------------------------------------- 9c. 동쪽 고가도로 (v9r)
# 마을은 더 큰 도시의 한 조각: 도시 고속도로가 강을 건너 마을 동쪽 끝 위를 지나 지도 밖(동)으로 나감. 나들목·출입 없음(걸어서 못 올라감).
# 아래 단: 北口通り를 강 건너로 잇는 낮은 다리(차도+인도). 평면에서 고가와 겹치지 않고 약 35 m 떨어져 나란히 → 강가에서 두 단 다리로 보임.
# 건물·필지 배치가 끝난 뒤에 얹으므로 난수 흐름은 바뀌지 않음(기둥 자리 집만 빠짐).
# v9s: 서쪽으로 거울 반전(강을 아래에 두고 보면 오른쪽). 아래 단 다리는 기존 朝霧橋(x=-100)가 맡음 → 北口橋는 동쪽 안일 때만.
HW_SIDE = -1
if HW_SIDE > 0:
    road([(96, -128), (96, levee_z(96)), (96, -203)], 8.0, "bridge", "s40", "北口橋", over=(0, 1, 2, 4, 5, 7), prof=[None, LV_H, 3.6])
HW_W, HW_DECK, HW_CLR, HW_G = 17.0, 2.4, 8.0, 0.04      # 폭(왕복 4차로), 상판 두께, 아래 최소 높이, 최대 기울기
_t = np.linspace(0, 1, 400)[:, None]
_B0, _B1, _B2 = np.array([126.0 * HW_SIDE, -235.0]), np.array([124.0 * HW_SIDE, 30.0]), np.array([215.0 * HW_SIDE, 90.0])
HW_P = (1 - _t) ** 2 * _B0 + 2 * (1 - _t) * _t * _B1 + _t ** 2 * _B2
# v9t: 비탈 구간 늘리기 — 강은 곧게 건너고, 벼랑 A를 오른 뒤 西の谷 서쪽 벽(남북 비탈)을 따라 남쪽으로 타다가 서쪽으로 꺾여 나감
HW_CTRL = [(-72, -235), (-72, -150), (-78, -105), (-100, -65), (-110, -20), (-110, 25), (-124, 55), (-175, 72)]   # v9u: 朝霧橋(x=-100) 동쪽 28 m에서 강을 건너 다리 쪽으로 휘어 넘어감
def _chaikin(P, n=4):
    P = np.asarray(P, float)
    for _ in range(n):
        Q = [P[0]]
        for a, b in zip(P[:-1], P[1:]): Q += [0.75 * a + 0.25 * b, 0.25 * a + 0.75 * b]
        Q.append(P[-1]); P = np.array(Q)
    return P
# v9v: 실제 도로처럼 '직선 → 원호 하나 → 직선'(울퉁불퉁한 S자 금지). 도시 고속도로 설계속도 60 km/h 최소 반지름 150 m 이상.
HW_GEOM = dict(x0=-72.0, z_turn=-130.0, R=220.0)
def _arc_route(x0, z_turn, R, ds=1.0):
    pts = [(x0, z) for z in np.arange(-235.0, z_turn, ds)]
    cx = x0 - R   # 서쪽(−x)으로 휘는 원의 중심
    th = 0.0
    while True:
        x_, z_ = cx + R * math.cos(th), z_turn + R * math.sin(th)
        pts.append((x_, z_))
        if x_ < -190.0 or th > math.pi / 2: break
        th += ds / R
    return np.array(pts)
if HW_GEOM: HW_P = _arc_route(**HW_GEOM)
elif HW_CTRL: HW_P = _chaikin(HW_CTRL)
HW_P = resample(HW_P[(HW_P[:, 0] * HW_SIDE <= X1 + 25)], 4.0)
_cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(HW_P, axis=0), axis=1))]
_need = []
for p_ in HW_P:   # 상판 폭 안 지면(+건물 지붕 6 m)의 가장 높은 곳 + 아래 높이 + 상판 (터널 산자락 x<-162는 고가 높이 유지!)
    if p_[0] < -162.0:
        _need.append(_need[-1] if _need else 21.4)
        continue
    g_ = [hat(*(p_ + np.array([dx, dz]))) for dx in np.arange(-10, 11, 2.5) for dz in np.arange(-10, 11, 2.5)
          if X0 <= p_[0] + dx < X1 and Z0 <= p_[1] + dz < Z1]
    _need.append((max(g_) if g_ else 0.0) + HW_CLR + HW_DECK)
HW_H = np.array(_need)
for _ in range(2):   # 기울기 4% 이하가 되도록 위로만 메움(앞뒤로)
    for k_ in range(1, len(HW_H)): HW_H[k_] = max(HW_H[k_], HW_H[k_ - 1] - HW_G * (_cs[k_] - _cs[k_ - 1]))
    for k_ in range(len(HW_H) - 2, -1, -1): HW_H[k_] = max(HW_H[k_], HW_H[k_ + 1] - HW_G * (_cs[k_ + 1] - _cs[k_]))
for _w in (15, 15):   # 종단 곡선: 60 m 폭으로 두 번 고르게 한 뒤 다시 최소 높이 이상으로, 4% 기울기 다시 맞춤
    HW_H = np.convolve(np.r_[[HW_H[0]] * (_w // 2), HW_H, [HW_H[-1]] * (_w // 2)], np.ones(_w) / _w, "valid")
    HW_H = np.maximum(HW_H, np.array(_need))
HW_PIERS, _hw_removed = [], 0
def _hw_at(s2_): return np.array([np.interp(s2_, _cs, HW_P[:, 0]), np.interp(s2_, _cs, HW_P[:, 1])])
def _hw_n(s2_):
    k_ = int(np.clip(np.searchsorted(_cs, s2_), 1, len(HW_P) - 1)); d_ = HW_P[k_] - HW_P[k_ - 1]; d_ = d_ / np.linalg.norm(d_)
    return np.array([-d_[1], d_[0]])
def _hw_free(c_, sz):
    r_ = sub(rect_c(c_[0], c_[1], sz, sz))
    if not r_ or np.isin(BLK[r_[0]][r_[1]], [2, 3, 4, 7]).any(): return False
    return not [b for b in BUILDINGS if b["kind"] not in PLAIN and Path(b["poly"]).contains_points([c_], radius=-3).any()]
def _hw_place(s2_, c_, legs=None):
    global _hw_removed
    n_ = _hw_n(s2_); ang = math.atan2(n_[0], -n_[1])
    top = float(np.interp(s2_, _cs, HW_H))
    feet = legs if legs is not None else [c_]
    gs_ = [hat(f_[0] + dx, f_[1] + dz) for f_ in feet for dx in (-4, 0, 4) for dz in (-4, 0, 4)]; gnd = min(gs_)
    r_ = sub(rect_c(c_[0], c_[1], 3, 3))
    on_ = "문형" if legs is not None else ("물" if r_ and (BLK[r_[0]][r_[1]] == 1).any() else ("비탈" if max(gs_) - gnd > 2.0 else "평지"))
    pr_ = dict(s=round(float(s2_), 1), x=round(float(c_[0]), 2), z=round(float(c_[1]), 2), ang=round(ang, 3), base=round(gnd, 2), top=round(top - HW_DECK, 2), on=on_, slope=round(max(gs_) - gnd, 1))
    if legs is not None: pr_["legs"] = [dict(x=round(float(l_[0]), 2), z=round(float(l_[1]), 2), base=round(hat(*l_), 2)) for l_ in legs]
    HW_PIERS.append(pr_)
    for f_ in feet:
        foot = rect_c(f_[0], f_[1], 3.0, 3.0); keep = []
        for b in BUILDINGS:   # 기둥과 겹치는 보통 집은 뺌(용지 매수)
            if b["kind"] in PLAIN and Path(b["poly"]).intersects_path(Path(np.r_[foot, foot[:1]]), filled=True):
                _hw_removed += 1; continue
            keep.append(b)
        BUILDINGS[:] = keep
        mark(foot, 6)
_SPAN = 30.0
for s_ in np.arange(_SPAN / 2, _cs[-1], _SPAN):
    best = None
    for ds in (0, 3, -3, 6, -6, 9, -9, 12, -12, 15, -15):   # 길·제방·학교·역을 피해 앞뒤로 옮김
        s2_ = s_ + ds
        if not (0 < s2_ < _cs[-1]): continue
        c_ = np.array([np.interp(s2_, _cs, HW_P[:, 0]), np.interp(s2_, _cs, HW_P[:, 1])])
        if not (-168.0 < c_[0] < X1 - 2 and Z0 + 2 < c_[1] < Z1 - 2): continue
        r_ = sub(rect_c(c_[0], c_[1], 3.6, 3.6))
        if not r_: continue
        v_ = BLK[r_[0]][r_[1]]
        if np.isin(v_, [2, 3, 4, 7]).any(): continue
        bad_ = [b for b in BUILDINGS if b["kind"] not in PLAIN and Path(b["poly"]).contains_points([c_], radius=-3).any()]
        if bad_: continue
        gs0_ = [hat(c_[0] + dx, c_[1] + dz) for dx in (-4, 0, 4) for dz in (-4, 0, 4)]
        if best is None: best = (s2_, c_)
        if max(gs0_) - min(gs0_) > 2.0 and abs(ds) <= 9: best = (s2_, c_); break   # 비탈 자리가 가까이 있으면 그쪽을 고름
    if best is None: continue
    _hw_place(*best)
# 기둥 사이가 45 m 넘게 벌어진 곳: 길을 양다리로 걸터앉는 문 모양 기둥(다리 2개 + 가로보)
_ss = sorted(p["s"] for p in HW_PIERS)
for a_, b_ in zip(_ss[:-1], _ss[1:]):
    if b_ - a_ <= 45: continue
    for ds in (0, 4, -4, 8, -8, 12, -12):
        s2_ = (a_ + b_) / 2 + ds; c_ = _hw_at(s2_); n_ = _hw_n(s2_)
        legs_ = [c_ + n_ * sd * (HW_W / 2 + 1.5) for sd in (-1, 1)]
        if all(_hw_free(l_, 2.6) for l_ in legs_): _hw_place(s2_, c_, legs_); break
# 상판 밑에 든 건물: 지붕이 상판 아래 1 m 안으로 들어오면 층수를 줄임
_hw_cut = 0
_HWL = resample(HW_P, 1.0); _HWLH = np.interp(np.r_[0, np.cumsum(np.linalg.norm(np.diff(_HWL, axis=0), axis=1))] * _cs[-1] / max(1e-9, np.linalg.norm(np.diff(_HWL, axis=0), axis=1).sum()), _cs, HW_H)
for b in BUILDINGS:
    c_ = np.array(b["poly"]).mean(0); d_ = np.hypot(*(_HWL - c_).T); k_ = int(np.argmin(d_))
    if d_[k_] > HW_W / 2 + 3: continue
    base_ = b.get("base", min(hat(*q) for q in b["poly"])); under_ = _HWLH[k_] - HW_DECK - 1.0
    while b["floors"] > 1 and base_ + 3.0 * b["floors"] > under_: b["floors"] -= 1; _hw_cut += 1
HIGHWAY = dict(name="東の高架(都市高速)", w=HW_W, deck=HW_DECK, pts=HW_P.round(2).tolist(), h=HW_H.round(2).tolist(), piers=HW_PIERS)
_clr = [float(h_ - HW_DECK - hat(*p_)) for p_, h_ in zip(HW_P, HW_H) if X0 <= p_[0] < X1 and Z0 <= p_[1] < Z1]
print([(p["x"], p["z"], p["on"], p["slope"], round(p["top"] - p["base"], 1)) for p in HW_PIERS]); print(f"고가: 길이 {_cs[-1]:.0f} m, 상판 높이 {HW_H.min():.1f}~{HW_H.max():.1f} m, 밑 여유 {min(_clr):.1f}~{max(_clr):.1f} m, 기둥 {len(HW_PIERS)}개, 뺀 집 {_hw_removed}, 층 줄임 {_hw_cut}")
# ---------------------------------------------------------------- 9d. 빈터 재기 (v9w)
def _lot_cells(key):
    m_ = LOT_KEY_G[0] == key
    return m_
_bm = np.zeros((NZ, NX), bool)
for b in BUILDINGS:
    r_ = sub(np.array(b["poly"]), 0)
    if r_: _bm[r_[0]] |= r_[1]
_hwm = np.zeros((NZ, NX), bool)
if "HIGHWAY" in globals():
    sl_, m_ = line_mask(np.array(HIGHWAY["pts"]), HW_W / 2 + 1.0); _hwm[sl_] = m_
VAC = []
for L_ in LOTS:
    m_ = _lot_cells(L_["key"]); n_ = int(m_.sum())
    if n_ == 0: continue
    built_ = (m_ & _bm).sum() / n_
    if built_ > 0.12: continue
    under_ = (m_ & _hwm).sum() / n_
    VAC.append(dict(key=L_["key"], zone=L_["zone"], band=L_["band"], area=round(n_ * RES * RES, 1), x=L_["x"], z=L_["z"], use=L_.get("use"), under_hw=under_ > 0.4))
from collections import Counter as _C3
print("빈터(건물 없는 필지):", len(VAC), "앞줄", sum(v["band"] == 0 for v in VAC), "고가 밑", sum(v["under_hw"] for v in VAC))
print("  구역·줄별:", sorted(_C3((v["zone"], v["band"]) for v in VAC).items()))
print("  앞줄 면적 중앙값", np.median([v["area"] for v in VAC if v["band"] == 0]).round(), "m²"); print("  면적 구간", [(lo, hi, sum(lo <= v["area"] < hi for v in VAC)) for lo, hi in ((0, 20), (20, 35), (35, 60), (60, 100), (100, 200), (200, 9999))]); print("  35m²↑ 구역별", sorted(_C3(v["zone"] for v in VAC if v["area"] >= 35).items()))
# ---------------------------------------------------------------- 9e. 빈터 보강 (v9w)
# 35 m² 미만 틈은 그대로(집 사이 틈·자전거 두는 곳). 그보다 큰 빈 필지와 고가 밑만 채움.
# 채움: 집 다시 짓기 / 월정 주차장 / 텃밭 / 풀밭 / 헛간+텃밭 / 고가 밑 자갈땅(철망)
FILLS = []   # dict(poly, kind, zone)
def _obb(m_, pad=0.3):   # 칸 묶음 → 방향 맞춘 네모
    px, pz = GX[m_], GZ[m_]; P_ = np.c_[px, pz]; c_ = P_.mean(0)
    ev, evec = np.linalg.eigh(np.cov((P_ - c_).T)); t_ = evec[:, 1]; n_ = np.array([-t_[1], t_[0]])
    u_ = (P_ - c_) @ t_; v_ = (P_ - c_) @ n_
    u0, u1 = np.percentile(u_, [2, 98]); v0, v1 = np.percentile(v_, [2, 98])
    u0 += pad; u1 -= pad; v0 += pad; v1 -= pad
    if u1 - u0 < 2 or v1 - v0 < 2: return None, None
    return np.array([c_ + t_ * a + n_ * b for a, b in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]), (c_, t_, n_, u0, u1, v0, v1)
def _near_road_side(fr):   # 네모의 네 변 중 길에 가장 가까운 변(집을 길 쪽에 붙임)
    c_, t_, n_, u0, u1, v0, v1 = fr
    mids = {"v0": c_ + n_ * v0 + t_ * (u0 + u1) / 2, "v1": c_ + n_ * v1 + t_ * (u0 + u1) / 2, "u0": c_ + t_ * u0 + n_ * (v0 + v1) / 2, "u1": c_ + t_ * u1 + n_ * (v0 + v1) / 2}
    dd = {k: float(LOT_DIST[int(np.clip((p[1] - Z0) / RES, 0, NZ - 1)), int(np.clip((p[0] - X0) / RES, 0, NX - 1))]) for k, p in mids.items()}
    return min(dd, key=dd.get)
def _house_in(fr, w=7.0, d=8.0, pos=0.5, back=0.8):
    c_, t_, n_, u0, u1, v0, v1 = fr; sd = _near_road_side(fr)
    if sd in ("u0", "u1"): t_, n_, u0, u1, v0, v1 = n_, t_, v0, v1, u0, u1; sd = "v0" if sd == "u0" else "v1"
    lim = min(4.5, w, d) - 0.01; w = min(w, u1 - u0); d = min(d, v1 - v0)
    if w < lim or d < lim: return None   # v9x: 예전엔 3×3 헛간도 4.5 m 미만이라 늘 실패했음
    a0 = u0 + (u1 - u0 - w) * pos
    b0 = v0 + back if sd == "v0" else v1 - back - d   # 길에서 back m 물러남
    return np.array([c_ + t_ * a + n_ * b for a, b in ((a0, b0), (a0 + w, b0), (a0 + w, b0 + d), (a0, b0 + d))])
_ERA_Z = {"谷": ["s40", "s50", "s55", "h"], "宿場": ["s50", "h"], "駅前": ["s55", "h"], "低地": ["s50", "s55", "h"], "中段": ["s50", "s55", "h"], "斜面": ["s50", "s55"]}
_KIND_Z = {"谷": "mini", "宿場": "machiya", "駅前": "shop", "低地": "house", "中段": "house", "斜面": "slope_house"}
_cnt = _C3()
for v in VAC:
    if v["area"] < 35 and not v["under_hw"]: continue
    m_ = _lot_cells(v["key"]) & ~_bm & np.isin(BLK, [0, 5])
    if m_.sum() * RES * RES < 20: continue
    poly_, fr = _obb(m_)
    if poly_ is None: continue
    r3 = np.random.default_rng(_seed("fill", v["zone"], round(v["x"]), round(v["z"]))); u = r3.random()
    town_ = v["zone"] in ("低地", "駅前", "宿場")
    if v["under_hw"]:
        kd = "parking" if (v["area"] >= 60 and town_) else "gravel"
    elif v["area"] >= 60 and u < (0.55 if v["zone"] != "宿場" else 0.7):
        hp = _house_in(fr)
        if hp is not None and not hits(hp, {1, 2, 3, 4, 6, 7, 8}) and building(hp, str(r3.choice(_ERA_Z[v["zone"]])), _KIND_Z[v["zone"]], 2):
            _cnt["집 다시 짓기"] += 1; mark(poly_, 5)
            continue
        kd = "parking" if town_ else "small"
    elif town_:
        kd = "parking" if u < 0.55 else ("garden" if u < 0.65 else ("small" if u < 0.82 else "grass"))
    else:   # v9x: 화단이 너무 흔했음(55) → 작은 집·창고를 먼저
        kd = "small" if u < 0.35 else ("shed" if u < 0.62 else ("garden" if u < 0.8 else "grass"))
    if kd == "small":   # 작은 집(단층~2층, 5×5.5)을 길 쪽에. 안 들어가면 창고로
        _ok = False
        for (w_, d_), pos_, back_ in [(sz, p_, b_) for sz in ((5.0, 5.5), (4.0, 4.5)) for b_ in (0.8, 1.8) for p_ in (0.5, 0.0, 1.0)]:   # 크기·자리·물림을 바꿔 가며
            hp = _house_in(fr, w_, d_, pos_, back_)
            if hp is not None and not hits(hp, {1, 2, 3, 4, 6, 7, 8}) and building(hp, str(r3.choice(_ERA_Z[v["zone"]])), "mini", int(r3.integers(1, 3))):
                _ok = True; break
        if _ok: _cnt["작은 집"] += 1; mark(poly_, 5); continue
        kd = "shed"
    if kd == "shed":   # 헛간 하나 + 나머지는 텃밭
        hp = _house_in(fr, 3.5, 4.0)
        if hp is not None and not hits(hp, {1, 2, 3, 4, 6, 7, 8}) and building(hp, "s55", "shed", 1): _cnt["헛간"] += 1
        kd = "garden" if r3.random() < 0.5 else "grass"
    FILLS.append(dict(poly=poly_.round(2).tolist(), kind=kd, zone=v["zone"])); _cnt[kd] += 1
print("빈터 보강:", dict(_cnt))
# ---------------------------------------------------------------- 9f. 비탈 골목 겹친 구조 (v9x)
# 사진 7·10·18 + 자체 안: 비탈 골목 양옆 집이 골목과 높이로 엇갈리는 자리에 작은 구조를 붙임.
#  축대(wall)    : 골목보다 1.5 m↑ 높은 집 앞 — 돌·콘크리트 옹벽. 거의 늘 있음
#  갈래 계단(branch): 축대 위 집으로 오르는 1 m 폭 사유 계단 (길 그래프엔 안 넣음)
#  걸친 데크(deck) : 위 집의 마루·발코니가 골목 위로 0.9~1.3 m 내밂. 밑 여유 2.4 m 이상
#  현관 다리(entry): 골목보다 1.8 m↓ 낮은 집 — 골목 높이에서 윗층으로 건너는 짧은 다리
#  골목 위 방(over): 골목 양쪽 2층집 사이 2층 방이 골목을 덮음(밑은 터널처럼 지나감). 드물게
# 골목마다 일부는 비워 둠(확률 + 같은 골목 연속 금지).
LAYERS = []   # dict(k, p(평면 다각형), y0, y1) — 3D는 그대로 밀어올림
_LAYER_ROADS = {"等高線の路地", "等高線の路地(段)", "坂路地(行き止まり)", "谷の階段", "心臓破りの石段", "踊り場の段", "ひな壇の路地", "谷の路地", "谷頭の石段(通学路)"}
_FH9 = {"kura": 3.5, "warehouse": 4.5}
def _bbase(b): return b["base"] if "base" in b else min(hat(x, z) for x, z in b["poly"])
def _bmean(b): return float(np.mean([hat(x, z) for x, z in b["poly"]]))
def _btop(b): return _bbase(b) + _FH9.get(b["kind"], 3.0) * max(1, int(b.get("floors", 2)))
def _rect(c, t, n, a0, a1, b0, b1): return [(c + t * a + n * b_).round(2).tolist() for a, b_ in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
_bc = np.array([np.mean(b["poly"], 0) for b in BUILDINGS])
_used = set(); _lc = _C3()
for rd in ROADS:
    if rd["name"] not in _LAYER_ROADS: continue
    rp = resample(np.array(rd["pts"]), 1.0)
    if len(rp) < 4: continue
    hw = rd["w"] / 2
    seg = np.diff(rp, axis=0); tv = seg / (np.linalg.norm(seg, axis=1, keepdims=True) + 1e-9)
    near = np.where(np.min(np.linalg.norm(_bc[:, None, :] - rp[None, :, :], axis=2), axis=1) < 12)[0]
    cand = []   # (s, side, bi, dh, gap)
    for bi in near:
        b = BUILDINGS[bi]
        if b["kind"] not in PLAIN or b["kind"] in ("shed", "kura", "factory", "naya"): continue
        P_ = np.array(b["poly"]); d_ = np.linalg.norm(P_[:, None, :] - rp[None, :, :], axis=2)
        k = int(np.argmin(d_.min(0))); k = min(k, len(tv) - 1); t_ = tv[k]; n_ = np.array([-t_[1], t_[0]])
        off = (P_ - rp[k]) @ n_; side = 1 if np.mean(off) > 0 else -1
        gap = float(np.min(np.abs(off))) - hw
        if gap > 2.2 or gap < -0.6: continue
        ha_ = hat(*rp[k]); up_ = _bmean(b) - ha_   # 위 집은 축대 위(평균 높이)에 올림 — 3D가 최저 모서리에 앉히면 골목 높이에 묻혀 보였음
        cand.append((k, side, int(bi), up_ if up_ >= 1.5 else _bbase(b) - ha_, gap))
    cand.sort()
    last = -99
    for k, side, bi, dh, gap in cand:
        if bi in _used: continue
        b = BUILDINGS[bi]; r3 = np.random.default_rng(_seed("layer", rd["name"], *np.round(rp[k], 0)))
        t_ = tv[min(k, len(tv) - 1)]; n_ = np.array([-t_[1], t_[0]]) * side; c_ = rp[k]; ha = hat(*c_)
        P_ = np.array(b["poly"]); along = (P_ - c_) @ t_; a0, a1 = float(along.min()), float(along.max())
        if a1 - a0 < 2.5: continue
        edge = hw + max(gap, 0.0)   # 골목 중심 → 집 앞면
        if dh >= 1.5:   # 위 집: 축대는 거의 늘
            y_lo = min(hat(x, z) for x, z in b["poly"]) - 0.3
            b["base"] = round(ha + dh, 2)
            LAYERS.append(dict(k="wall", p=np.round(P_, 2).tolist(), y0=round(min(y_lo, ha - 0.3), 2), y1=round(ha + dh, 2))); _lc["축대"] += 1
            u = r3.random()
            if u < 0.4 and k - last > 6:   # 데크가 골목 위로
                yb = _bbase(b) if dh >= 2.4 else _bbase(b) + _FH9.get(b["kind"], 3.0)
                if yb - ha >= 2.4 and yb + 0.3 <= _btop(b):
                    ov = float(np.clip(rd["w"] * 0.55, 0.9, 1.3)); m_ = (a0 + a1) / 2; ln = min(a1 - a0 - 0.6, 4.5)
                    LAYERS.append(dict(k="deck", p=_rect(c_, t_, n_, m_ - ln / 2, m_ + ln / 2, edge - ov, edge + 0.2), y0=round(yb, 2), y1=round(yb + 0.25, 2), ha=round(ha, 2)))
                    for a_ in (m_ - ln / 2 + 0.2, m_ + ln / 2 - 0.2):   # 받침 기둥은 축대 위(골목은 막지 않음)
                        LAYERS.append(dict(k="post", p=_rect(c_, t_, n_, a_ - 0.08, a_ + 0.08, edge + 0.0, edge + 0.16), y0=round(ha + dh, 2), y1=round(yb, 2)))
                    _lc["걸친 데크"] += 1; _used.add(bi); last = k; continue
            if u < 0.75 and dh <= 4.5:   # 갈래 계단: 골목 가장자리 → 집 앞(축대를 뚫고 오름)
                nst = int(math.ceil(dh / 0.2)); run = max(edge - hw, 0.25 * nst * 0.0 + 0.3); a_ = a0 + 0.4 if r3.random() < 0.5 else a1 - 1.4
                depth = min(max(edge - hw, 0.3) + 1.2, 0.25 * nst)   # 축대 안쪽으로 파고 들어감
                for j in range(nst):
                    LAYERS.append(dict(k="step", p=_rect(c_, t_, n_, a_, a_ + 1.0, hw + depth * j / nst, hw + depth * (j + 1) / nst + 0.02), y0=round(ha - 0.2, 2), y1=round(ha + dh * (j + 1) / nst, 2)))
                _lc["갈래 계단"] += 1; _used.add(bi); last = k; continue
        elif dh <= -1.8 and r3.random() < 0.6:   # 아래 집: 골목 높이에서 윗층으로 건너는 다리
            if _btop(b) >= ha - 0.5:
                a_ = (a0 + a1) / 2 - 0.6
                LAYERS.append(dict(k="entry", p=_rect(c_, t_, n_, a_, a_ + 1.2, hw - 0.05, edge + 0.6), y0=round(ha - 0.25, 2), y1=round(ha, 2)))
                LAYERS.append(dict(k="rail", p=_rect(c_, t_, n_, a_ - 0.05, a_ + 0.03, hw, edge + 0.6), y0=round(ha, 2), y1=round(ha + 1.0, 2)))
                LAYERS.append(dict(k="rail", p=_rect(c_, t_, n_, a_ + 1.17, a_ + 1.25, hw, edge + 0.6), y0=round(ha, 2), y1=round(ha + 1.0, 2)))
                _lc["현관 다리"] += 1; _used.add(bi); last = k; continue
    # 골목 위 방: 같은 높이(±1.5) 2층집이 양쪽에 마주 볼 때
    for i, (k, side, bi, dh, gap) in enumerate(cand):
        if bi in _used or side != 1 or abs(dh) > 1.5 or BUILDINGS[bi].get("floors", 2) < 2: continue
        for k2, side2, bj, dh2, gap2 in cand:
            if bj in _used or side2 != -1 or abs(k2 - k) > 3 or abs(dh2) > 1.5 or BUILDINGS[bj].get("floors", 2) < 2: continue
            r3 = np.random.default_rng(_seed("over", rd["name"], bi, bj))
            if r3.random() > 0.45: break
            c_ = rp[k]; t_ = tv[min(k, len(tv) - 1)]; n_ = np.array([-t_[1], t_[0]]); ha = hat(*c_)
            y0 = max(min(_bbase(BUILDINGS[bi]), _bbase(BUILDINGS[bj])) + 3.0, ha + 2.5); y1 = y0 + 2.7
            if y1 > min(_btop(BUILDINGS[bi]), _btop(BUILDINGS[bj])) + 0.5: break
            LAYERS.append(dict(k="over", p=_rect(c_, t_, n_, -1.6, 1.6, -(hw + max(gap2, 0) + 0.3), hw + max(gap, 0) + 0.3), y0=round(y0, 2), y1=round(y1, 2), ha=round(ha, 2)))
            _used.update((bi, bj)); _lc["골목 위 방"] += 1; break
print("비탈 골목 겹친 구조:", dict(_lc))
# ---------------------------------------------------------------- 9g. 비 피하는 덮개 (v9y)
# 사용자 사진 19·20: 상점 앞 보도 위 지붕(기둥이 길 가장자리에 줄지어 섬) + 윗층이 보도 위로 나오고 1층이 들어간 집.
#  arcade  : 駅前通り 전체 지붕(1965). 길 폭 + 1 m, 높이 6.5 m, 양쪽 기둥 6 m 간격
#  canopy  : 쇼와 상점 앞 보도 덮개. 깊이 ≤ 2.2 m, 높이 3.1 m, 바깥 끝에 기둥 ≤ 4 m 간격
#  overhang: 1980년대 이후 상점·연립 — 윗층(3 m 위 전부)이 보도 위로 1.8 m 나오고 1층은 들어감(기둥 1~2개)
#  eave    : 에도~다이쇼 상가 — 깊은 처마 1.1 m(기둥 없음)
COVERS = []   # dict(k, p, y0, y1)
_COVER_ROADS = ("kaido", "street", "shotengai", "plaza", "lane", "cul", "roji", "sando")   # 좁은 길(폭 < 4 m)은 기둥 없이
# v9z: 가게가 성긴 아케이드 토막(서쪽, 옛 상점길 쪽)은 지붕 대신 깊은 처마 길로(아래 9g 끝에서)
_SHOPK0 = {"shop", "bar", "store", "machiya", "apart", "honjin", "ryokan", "post", "kominkan"}
_SC0 = np.array([np.mean(b["poly"], 0) for b in BUILDINGS if b["kind"] in _SHOPK0])
def _arc_dense(rd):
    rp_ = resample(np.array(rd["pts"]), 2.0)
    return float(np.mean([(np.hypot(_SC0[:, 0] - x, _SC0[:, 1] - z) < 30).sum() for x, z in rp_])) >= 4
# 역에서 떨어진 토막 = 옛 상점길 쪽 → 처마 길(가게 수가 아니라 '역 앞이냐'로 가름: 역 앞만 상점가 조합 아케이드)
_STA = np.array([100.0, -54.0])
EAVE_ST = [rd for rd in ROADS if rd["kind"] == "shotengai" and np.linalg.norm(np.array(rd["pts"], float) - _STA, axis=1).min() > 40]
for rd in ROADS:
    if rd["kind"] != "shotengai" or any(rd is e for e in EAVE_ST): continue
    rp = resample(np.array(rd["pts"]), 3.0); hw = rd["w"] / 2 + 0.5
    for i in range(len(rp) - 1):
        a, b = rp[i], rp[i + 1]; t_ = (b - a) / (np.linalg.norm(b - a) + 1e-9); n_ = np.array([-t_[1], t_[0]]); L_ = float(np.linalg.norm(b - a))
        y_ = max(hat(*a), hat(*b)) + 6.5
        COVERS.append(dict(k="arcade", p=_rect(a, t_, n_, -0.05, L_ + 0.05, -hw, hw), y0=round(y_, 2), y1=round(y_ + 0.35, 2)))
        if i % 2 == 0:
            for sd in (-1, 1):
                COVERS.append(dict(k="post", p=_rect(a, t_, n_, -0.15, 0.15, sd * hw - 0.15, sd * hw + 0.15), y0=round(hat(*a) - 0.2, 2), y1=round(y_, 2)))
_ck = _C3(); _cov_b = set()
_SHOPLIKE = {"shop", "bar", "store", "machiya", "apart", "honjin", "ryokan", "post", "kominkan"}
_FRONTLIKE = _SHOPLIKE | {"house", "mini", "annex", "slope_house"}
def _fronts(rd, rp, kinds):
    hw = rd["w"] / 2; near = np.where(np.min(np.linalg.norm(_bc[:, None, :] - rp[None, :, :], axis=2), axis=1) < 14)[0]; out = []
    for bi in near:
        b = BUILDINGS[bi]
        if b["kind"] not in kinds: continue
        P_ = np.array(b["poly"]); dd = np.linalg.norm(P_[:, None, :] - rp[None, :, :], axis=2).min() - hw
        if -0.8 <= dd <= 2.5: out.append(int(bi))
    return out
# v9z: 기둥 달린 보도 덮개는 '상점가 구역' 안에서만, 구역 전체에 그물처럼(조사: 아케이드는 상점가 조합이 구역 단위로 짓고
#  50 m 넘게 이어짐; 나라 기준은 억제 쪽). 구역 = 상점이 모인 곳(반경 30 m 안 상점 4채 이상)이면서 아케이드 길에서 90 m 안.
#  구역 안: 넓은 길(≥ 4.5 m)은 양쪽 앞집에 기둥 덮개, 좁은 옆골목(2.5~4.5 m)은 골목 전체 지붕(높이 4.5 m) → 큰길에서 갈라지는 모양.
#  구역 밖: 가게만 작은 차양(기둥 없음), 옛집 처마·윗층 돌출은 그대로. 쉬는 곳은 버스 정류장 지붕으로 띄엄띄엄.
_SHOPC = _bc[[i for i, b in enumerate(BUILDINGS) if b["kind"] in _SHOPLIKE]]
_ARC = np.vstack([resample(np.array(rd["pts"]), 2.0) for rd in ROADS if rd["kind"] == "shotengai" and not any(rd is e for e in EAVE_ST)])
def cover_zone(x, z):
    if np.hypot(_ARC[:, 0] - x, _ARC[:, 1] - z).min() > 90: return False
    return int((np.hypot(_SHOPC[:, 0] - x, _SHOPC[:, 1] - z) < 30).sum()) >= 4
ZONE_ROADS = []
for rd in ROADS:
    if rd["kind"] not in _COVER_ROADS or rd["kind"] == "shotengai": continue
    rp = resample(np.array(rd["pts"]), 1.0)
    if len(rp) < 3: continue
    inz = np.array([cover_zone(*p) for p in rp])
    hw = rd["w"] / 2
    if inz.sum() >= 6 and 2.5 <= rd["w"] < 4.5 and rd["kind"] in ("lane", "roji", "cul", "street", "alley"):
        # 옆골목 지붕: 구역 안 구간을 3 m 칸으로(길 높이 + 4.5 m), 기둥은 양쪽 6 m 간격
        near_arc = np.array([np.hypot(_ARC[:, 0] - x, _ARC[:, 1] - z).min() <= 45 and (np.hypot(_SHOPC[:, 0] - x, _SHOPC[:, 1] - z) < 22).sum() >= 6 for x, z in rp])   # 큰 아케이드에서 갈라지고 가게가 빽빽한 골목만
        idx = np.where(inz & near_arc)[0]; runs = np.split(idx, np.where(np.diff(idx) > 1)[0] + 1)
        for run in runs:
            if len(run) < 10: continue   # 10 m 안 되는 조각 지붕은 안 만듦
            q = rp[run[0]:run[-1] + 1][::3]
            for i in range(len(q) - 1):
                a_, b_ = q[i], q[i + 1]; t_ = (b_ - a_) / (np.linalg.norm(b_ - a_) + 1e-9); n_ = np.array([-t_[1], t_[0]]); L_ = float(np.linalg.norm(b_ - a_))
                y_ = max(hat(*a_), hat(*b_)) + 4.5
                COVERS.append(dict(k="arcade", p=_rect(a_, t_, n_, -0.05, L_ + 0.05, -hw - 0.3, hw + 0.3), y0=round(y_, 2), y1=round(y_ + 0.25, 2)))
                if i % 2 == 0:
                    for sd in (-1, 1):
                        COVERS.append(dict(k="post", p=_rect(a_, t_, n_, -0.1, 0.1, sd * (hw + 0.2) - 0.1, sd * (hw + 0.2) + 0.1), y0=round(hat(*a_) - 0.2, 2), y1=round(y_, 2)))
            _ck["옆골목 지붕(m)"] += 3 * (len(q) - 1)
        continue
    if inz.sum() >= 3: ZONE_ROADS.append(id(rd))
print("덮개 구역 길:", sorted({rd["name"] or rd["kind"] for rd in ROADS if id(rd) in ZONE_ROADS}))
# 깊은 처마 길: 앞집마다 1.5 m 처마(높이 base + 2.6), 기둥 없음. 집 사이 틈은 처마끼리 0.3 m 겹쳐 이어 보이게
for rd in EAVE_ST:
    rp = resample(np.array(rd["pts"]), 1.0); hw = rd["w"] / 2; seg = np.diff(rp, axis=0); tv = seg / (np.linalg.norm(seg, axis=1, keepdims=True) + 1e-9)
    for bi in _fronts(rd, rp, _FRONTLIKE | {"kura"}):
        if bi in _cov_b: continue
        b = BUILDINGS[bi]; P_ = np.array(b["poly"]); k = int(np.argmin(np.linalg.norm(P_[:, None, :] - rp[None, :, :], axis=2).min(0))); k = min(k, len(tv) - 1)
        t_ = tv[k]; n_ = np.array([-t_[1], t_[0]]); c_ = rp[k]; off = (P_ - c_) @ n_; side = 1 if off.mean() > 0 else -1; n_ = n_ * side; off = off * side
        face = float(off.min()); along = (P_ - c_) @ t_; a0, a1 = float(along.min()), float(along.max())
        if a1 - a0 < 2.0: continue
        dep = min(1.5, max(face - hw, 0) + hw * 0.4); yb = max(_bbase(b), hat(*c_))
        COVERS.append(dict(k="eave", p=_rect(c_, t_, n_, a0 - 0.3, a1 + 0.3, face - dep, face + 0.05), y0=round(yb + 2.6, 2), y1=round(yb + 2.8, 2)))
        _cov_b.add(bi); _ck["깊은 처마 길"] += 1
print("깊은 처마 길로 바꾼 아케이드 토막:", [rd["name"] for rd in EAVE_ST])
for rd in ROADS:
    if rd["kind"] not in _COVER_ROADS or rd["kind"] == "shotengai": continue
    rp = resample(np.array(rd["pts"]), 1.0)
    if len(rp) < 3: continue
    hw = rd["w"] / 2; seg = np.diff(rp, axis=0); tv = seg / (np.linalg.norm(seg, axis=1, keepdims=True) + 1e-9)
    zr = id(rd) in ZONE_ROADS
    near = np.where(np.min(np.linalg.norm(_bc[:, None, :] - rp[None, :, :], axis=2), axis=1) < 14)[0]
    for bi in near:
        b = BUILDINGS[bi]
        if bi in _cov_b or b["kind"] not in _FRONTLIKE: continue
        P_ = np.array(b["poly"]); k = int(np.argmin(np.linalg.norm(P_[:, None, :] - rp[None, :, :], axis=2).min(0))); k = min(k, len(tv) - 1)
        t_ = tv[k]; n_ = np.array([-t_[1], t_[0]]); c_ = rp[k]; off = (P_ - c_) @ n_; side = 1 if off.mean() > 0 else -1; n_ = n_ * side; off = off * side
        face = float(off.min()); gap = face - hw
        if gap > 2.5 or gap < -0.8: continue
        along = (P_ - c_) @ t_; a0, a1 = float(along.min()) + 0.1, float(along.max()) - 0.1
        if a1 - a0 < 2.5: continue
        r3 = np.random.default_rng(_seed("cover", rd["name"], bi)); era = b["era"]
        yb = max(_bbase(b), hat(*c_)); top = _btop(b)
        room = max(gap, 0) + hw * 0.35   # 길 가운데 65%는 비워 둠(차·자전거)
        inzone = zr and cover_zone(*np.mean(P_, 0))
        shop_ = b["kind"] in _SHOPLIKE
        if era in ("edo", "meiji", "taisho") or b["kind"] in ("machiya", "honjin", "ryokan"):
            if not (shop_ or inzone): continue
            dep = min(1.1, room); kd = "eave"; y0 = yb + 2.7
            if dep < 0.5: continue
            COVERS.append(dict(k=kd, p=_rect(c_, t_, n_, a0 - 0.1, a1 + 0.1, face - dep, face + 0.05), y0=round(y0, 2), y1=round(y0 + 0.18, 2)))
        elif era in ("s55", "s60", "h") and b.get("floors", 2) >= 2 and r3.random() < 0.6 and top - yb > 5 and (shop_ or inzone):
            dep = min(1.8, room); kd = "overhang"
            if dep < 0.8: continue
            COVERS.append(dict(k=kd, p=_rect(c_, t_, n_, a0, a1, face - dep, face + 0.05), y0=round(yb + 3.0, 2), y1=round(top, 2)))
            COVERS.append(dict(k="post", p=_rect(c_, t_, n_, a0 + 0.1, a0 + 0.4, face - dep + 0.05, face - dep + 0.35), y0=round(yb - 0.2, 2), y1=round(yb + 3.0, 2)))
        elif inzone and r3.random() < 0.95:
            dep = min(2.2, room); kd = "canopy"; y0 = yb + 3.1
            if dep < 0.8: continue
            COVERS.append(dict(k=kd, p=_rect(c_, t_, n_, a0 - 0.1, a1 + 0.1, face - dep, face + 0.05), y0=round(y0, 2), y1=round(y0 + 0.22, 2)))
            npost = max(1, int((a1 - a0) // 4.0))
            for j in range(npost + 1 if rd["w"] >= 4.0 else 0):
                a_ = a0 + (a1 - a0) * j / npost
                COVERS.append(dict(k="post", p=_rect(c_, t_, n_, a_ - 0.08, a_ + 0.08, face - dep + 0.08, face - dep + 0.24), y0=round(hat(*(c_ + t_ * a_ + n_ * (face - dep))) - 0.2, 2), y1=round(y0, 2)))
        elif shop_ and r3.random() < 0.55:   # 구역 밖 가게: 작은 차양(천막), 기둥 없음
            dep = min(0.9, room); kd = "awning"; y0 = yb + 2.5
            if dep < 0.5: continue
            COVERS.append(dict(k=kd, p=_rect(c_, t_, n_, a0 + 0.2, a1 - 0.2, face - dep, face + 0.05), y0=round(y0, 2), y1=round(y0 + 0.12, 2)))
        else:
            continue
        _cov_b.add(bi); _ck[kd] += 1
# 버스 정류장 지붕: 구역 밖 큰길(kaido·street, 폭 ≥ 4 m) 한쪽에 약 160 m마다. 지붕 3.6×1.6 m, 높이 2.5 m, 기둥 2 + 뒷벽
_stops = []
for rd in ROADS:
    if rd["kind"] not in ("kaido", "street") or rd["w"] < 4.0: continue
    rp = resample(np.array(rd["pts"]), 2.0)
    if len(rp) < 10: continue
    cs_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(rp, axis=0), axis=1))]
    for s0 in np.arange(40.0, cs_[-1] - 10, 160.0):
        for ds in (0, 12, -12, 24, -24):
            i = int(np.clip(np.searchsorted(cs_, s0 + ds), 1, len(rp) - 2)); c_ = rp[i]
            if cover_zone(*c_) or any(np.hypot(*(c_ - q)) < 90 for q in _stops): break
            t_ = rp[i + 1] - rp[i - 1]; t_ /= np.linalg.norm(t_) + 1e-9
            done = False
            for sd in (1, -1):
                n_ = np.array([-t_[1], t_[0]]) * sd; b0 = rd["w"] / 2 + 0.2
                pad = _rect(c_, t_, n_, -2.0, 2.0, b0, b0 + 1.8)
                if hits(pad, {1, 2, 3, 4, 6, 7, 8}): continue
                y_ = hat(*c_)
                COVERS.append(dict(k="shelter", p=_rect(c_, t_, n_, -1.8, 1.8, b0, b0 + 1.6), y0=round(y_ + 2.4, 2), y1=round(y_ + 2.52, 2)))
                COVERS.append(dict(k="shelter_wall", p=_rect(c_, t_, n_, -1.7, 1.7, b0 + 1.45, b0 + 1.55), y0=round(y_ + 0.3, 2), y1=round(y_ + 2.4, 2)))
                for a_ in (-1.6, 1.6):
                    COVERS.append(dict(k="post", p=_rect(c_, t_, n_, a_ - 0.05, a_ + 0.05, b0 + 0.15, b0 + 0.25), y0=round(y_ - 0.2, 2), y1=round(y_ + 2.4, 2)))
                _stops.append(c_); _ck["버스 정류장"] += 1; done = True; break
            if done: break
_ck["arcade(칸)"] = sum(c["k"] == "arcade" for c in COVERS)
print("비 피하는 덮개:", dict(_ck))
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
_ml, MAZE = maze_metrics(ROADS, ALLEYS, H, BLD, BLK, (X0, Z0, RES, NX, NZ), hat, [(n, ZM[n]) for n, _, _ in ZONES] + [("学校前", zone_mask(zone_school_front)), ("전체", _ALL)])
lines += _ml
# 계단 점검: 꼭짓점 = 踊り場. 한 줄기(踊り場 사이) 오름이 4 m를 넘으면 '한 번에 오르는 계단'(건축기준법 시행령 24조의 4 m마다 踊り場 관행).
def stair_flights(rd):
    P = np.asarray(rd["pts"], float)
    hv = rd.get("h") or [hat(*q) for q in P]
    return [(abs(hv[k + 1] - hv[k]), float(np.linalg.norm(P[k + 1] - P[k]))) for k in range(len(P) - 1)], abs(hv[-1] - hv[0])
lines += ["", "계단 점검 (이름 | 총 오름 | 가장 긴 한 줄기 오름 | 줄기 수) — 4 m 초과 줄기 표시"]
for rd in ROADS:
    if rd["kind"] != "stairs": continue
    fl, tot = stair_flights(rd); mx = max(f[0] for f in fl)
    lines.append(f"{rd['name'] or '-'} | {tot:.1f} m | {mx:.1f} m | {len(fl)}{'  ← 4 m 초과' if mx > 4.0 else ''}")
_FL = np.zeros((NZ, NX), bool)
for k_, V_ in enumerate(VALLEYS.values()):
    _FL |= (VALLEY_ID == k_ + 1) & (H_PRE < np.interp(GZ, np.array(V_["z"][::-1], float), np.array(V_["f"][::-1], float)) + 1.0)
for nm_, m_ in (("谷底", ZM["谷"] & _FL), ("谷 옆면", ZM["谷"] & ~_FL)):
    g_, n_ = coverage(m_); lines.append(f"{nm_} 건폐율 총 {g_:.0%} / 순 {n_:.0%} (면적 {m_.sum() * RES * RES:.0f} m²)")
from collections import Counter
lines += ["", "시대별 건물 수: " + ", ".join(f"{k}:{v}" for k, v in sorted(Counter(b['era'] for b in BUILDINGS).items())),
          "유형별: " + ", ".join(f"{k}:{v}" for k, v in Counter(b['kind'] for b in BUILDINGS).most_common())]
open(f"{OUT}/metrics_{VER}.txt", "w").write("\n".join(lines)); print("\n".join(lines))

json.dump(dict(version=VER, bounds=[X0, X1, Z0, Z1], roads=ROADS, buildings=BUILDINGS, reserved=RESERVED,
               walls=[dict(pts=np.asarray(p).tolist(), kind=k) for p, k in WALLS], alleys=ALLEYS,
               crossings=CROSSINGS, highway=HIGHWAY, fills=FILLS, layers=LAYERS, covers=COVERS, rail=RAIL.tolist(), river=RIVER.tolist(), river_old=RIVER_OLD.tolist(),
               streams=[dict(name="東の谷川", pts=STREAM_RP.round(2).tolist(), bottom=STREAM_BOT.round(2).tolist(), hw=STREAM_HW.round(2).tolist())]),
          open(f"{OUT}/plan_{VER}.json", "w"), ensure_ascii=False, default=float)
np.savez_compressed(f"{OUT}/terrain_{VER}.npz", H=H.astype(np.float32), H_PRE=H_PRE.astype(np.float32), X0=X0, Z0=Z0, RES=RES,
                    EKI_S=np.array(EKI_S), SCHOOL_GATE=np.array(SCHOOL_GATE))   # 통학로·3D 뷰어용 지형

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
    base = base - np.clip(np.hypot(gx, gz) - 0.15, 0, 0.6) * 0.32   # 谷 옆면·벼랑을 어둡게(경사가 읽히도록)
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
    ax.plot(STREAM_RP[:, 0], STREAM_RP[:, 1], color="#4a90c8", lw=2.2, zorder=6)   # 東の谷川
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
    if "SCH_Z" in globals():
        ax.add_patch(plt.Circle((72, 172), 2.5, fc="white", ec="#000", lw=0.8, zorder=9))   # 천체 돔(A안: 본관 옥상 동쪽)
    # 빈터 보강(v9w): 주차장·텃밭·풀밭·고가 밑 자갈땅
    FILL_STYLE = {"parking": ("#b4b6be", "////"), "garden": ("#c2ad72", "...."), "grass": ("#aecb90", None), "gravel": ("#d3cec3", "xx")}
    for f_ in globals().get("FILLS", []):
        fc_, ht_ = FILL_STYLE[f_["kind"]]
        ax.add_patch(MPoly(f_["poly"], closed=True, fc=fc_, ec="#555" if f_["kind"] in ("parking", "gravel") else "none", lw=0.5, hatch=ht_, zorder=6.6))
    # 건물
    for b in BUILDINGS:
        fc = ERA_COL.get(b["era"], "#555") if colored else ("#3a3936" if b["floors"] <= 2 else "#1d1c1a")
        ax.add_patch(MPoly(b["poly"], closed=True, fc=fc, ec="#111" if colored else "none", lw=0.3, zorder=7))
    # 비탈 골목 겹친 구조(v9x): 골목 위 방 = 빨간 빗금, 데크 = 갈색, 현관 다리·갈래 계단 = 진회색
    for L_ in globals().get("LAYERS", []):
        st_ = {"over": ("#d04a2a", "////", 0.7), "deck": ("#8a5a2c", None, 0.9), "entry": ("#444", None, 0.9), "step": ("#666", None, 0.9)}.get(L_["k"])
        if st_: ax.add_patch(MPoly(L_["p"], closed=True, fc="none" if st_[1] else st_[0], ec=st_[0], hatch=st_[1], lw=0.8, alpha=st_[2], zorder=7.5))
    # 옹벽
    for p, k in WALLS:
        p = np.array(p); ax.plot(p[:, 0], p[:, 1] + 1.2, color="#000", lw=0.9, zorder=8)
    def lab(x, z, s, size=11, w="normal", c="#222"):
        ax.text(x, z, s, fontsize=size, ha="center", va="center", color=c, weight=w, zorder=10,
                bbox=dict(fc="white", ec="none", alpha=0.65, pad=0.6))
    lab(60, -178, "朝霧川", 14, "bold"); lab(-112, -196, "朝霧橋", 9)
    lab(-40, -13, "宿場(旧街道)", 13, "bold"); lab(-19, 26, "尾根道", 10, "bold"); lab(-15, 4, "札の辻", 9); lab(31, 17, "枡形", 9)
    lab(vcx(VW, 20) - 2, 20, "西の谷(谷戸・下町)", 11, "bold"); lab(vcx(VE, 60) + 1, 60, "東の谷", 11, "bold")
    lab(86, -36, "駅前通り", 10, "bold"); lab(STATION_X, zr, "朝霧駅", 11, "bold")
    lab(100, -95, "駅裏横丁", 8); lab(-20, -122, "低地(1960~70s 宅地化)", 11, "bold")
    for nm_, x_, z_ in CROSSINGS: lab(x_, z_ + 4, nm_, 7)
    for r_ in RESERVED:
        if r_["label"]:
            c_ = np.array(r_["poly"]).mean(0); lab(c_[0], c_[1], r_["label"], 7)
    lab(-5, float(s2(-5)) + 3, "斜面住宅(段丘崖B)", 10, "bold")
    lab(-145, float(s1(-145)) + 2, "段丘崖A 11m", 8, c="#555"); lab(-145, float(s2(-145)) + 10, "段丘崖B 12m", 8, c="#555")
    lab(-10, SCH_Z + 18, "ひな壇(1975)", 8)
    for k_, lb_, u0, u1, v0, v1, fl_ in SCH_BLDG:
        c_ = sch_rect(u0, u1, v0, v1).mean(0); lab(c_[0], c_[1], lb_, 7)
    lab(110, 168, "구름다리", 6); lab(122, 140, "아사기리 고교", 10, "bold")
    lab(SCHOOL_GATE[0] + 6, SCHOOL_GATE[1] - 4, "정문", 7); lab(BACK_GATE[0], BACK_GATE[1] - 4, "동문", 7)
    if "HIGHWAY" in globals():   # 동쪽 고가: 반투명 띠(밑의 집이 보이게) + 기둥
        hp_ = np.array(HIGHWAY["pts"]); nn_ = np.gradient(hp_, axis=0); nn_ = np.c_[-nn_[:, 1], nn_[:, 0]] / np.linalg.norm(nn_, axis=1)[:, None]
        band_ = np.r_[hp_ + nn_ * HW_W / 2, (hp_ - nn_ * HW_W / 2)[::-1]]
        ax.add_patch(MPoly(band_, closed=True, fc="#8a8f99", ec="#333", lw=0.9, alpha=0.45, zorder=9.2))
        for pr_ in HIGHWAY["piers"]:
            ax.add_patch(MPoly(rect_c(pr_["x"], pr_["z"], 3, 3), closed=True, fc="#222", ec="none", zorder=9.3))
        lab(-58, -112, "고속도로 고가\n(출입 없음)", 8, "bold")
    ax.plot([100, 150], [229, 229], color="#222", lw=2); lab(125, 225, "50 m", 9)
    if colored:
        for k, (e, nm) in enumerate(ERA_NAME):
            ax.add_patch(MPoly(rect_c(-152, -196 + k * 6, 4, 4), closed=True, fc=ERA_COL[e], ec="#111", lw=0.3, zorder=11))
            ax.text(-148, -196 + k * 6, nm, fontsize=9, va="center", zorder=11)
    for k, (kd_, nm_) in enumerate((("parking", "월정 주차장"), ("garden", "텃밭"), ("grass", "풀밭"), ("gravel", "고가 밑 자갈땅"))):
        if "FILLS" not in globals(): break
        fc_, ht_ = FILL_STYLE[kd_]; y_ = -196 + (len(ERA_NAME) + 1 + k) * 6
        ax.add_patch(MPoly(rect_c(-152, y_, 4, 4), closed=True, fc=fc_, ec="#555", lw=0.3, hatch=ht_, zorder=11))
        ax.text(-148, y_, nm_, fontsize=9, va="center", zorder=11)
    fig.savefig(path); plt.close(fig)


# ---------------------------------------------------------------- 12. 단면(남북) — 경사·건물 관계 점검
SECTION_X = [-120, -80, -12, 10, 48, 62, 110]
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
                    if rd.get("h"):
                        V_ = np.array(rd["pts"]); cs_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(V_, axis=0), axis=1))]
                        k_ = int(np.nonzero((V_[:-1, 0] == a[0]) & (V_[:-1, 1] == a[1]))[0][0]); f_ = (xc - a[0]) / (c[0] - a[0])
                        hy = float(np.interp(cs_[k_] + f_ * (cs_[k_ + 1] - cs_[k_]), cs_, rd["h"]))
                    else: hy = hat(xc, zc_)
                    ax.plot([zc_ - rd["w"] / 2, zc_ + rd["w"] / 2], [hy] * 2, color="#c33" if rd["kind"] == "bridge" else "#2a6", lw=3)
        ax.plot([xc, xc], [0, 0], alpha=0)
        ax.set_xlim(Z0, Z1); ax.set_ylim(-4, 40); ax.set_aspect("equal")
        ax.set_title(f"x = {xc} m 남북 단면 (왼쪽 북·강 → 오른쪽 남). 검은 세로선 = 擁壁, 회색 = 내리막 대지 하층, 점선 = 원지형, 빨간 빗금 = 남은 받침, 초록 = 길", fontsize=9, loc="left")
        ax.tick_params(labelsize=7)
    fig.tight_layout(); fig.savefig(path); plt.close(fig)
WALLS_SEC = {}
draw_sections(f"{OUT}/sections_{VER}.png")

def draw_ew(path, zs=(-20, 20, 60, 100)):   # 동서 단면: 두 谷과 舌状台地가 보이도록
    fig, axs = plt.subplots(len(zs), 1, figsize=(16.5, 2.6 * len(zs)), dpi=100)
    for ax, zc in zip(axs, zs):
        j = int((zc - Z0) / RES); hh = H[j, :]
        ax.fill_between(XS, -4, hh, color="#d9d6cc"); ax.plot(XS, hh, color="#555", lw=0.8); ax.plot(XS, H0[j, :], color="#999", lw=0.6, ls=(0, (2, 2)))
        for b in BUILDINGS:
            pp = np.array(b["poly"])
            if not (pp[:, 1].min() <= zc <= pp[:, 1].max()): continue
            xa, xb = pp[:, 0].min(), pp[:, 0].max(); base = b.get("base", float(H[j, int((xa - X0) / RES)]))
            ax.add_patch(plt.Rectangle((xa, base), xb - xa, 3.0 * b["floors"], fc="#3a3936", ec="none"))
        for rd in ROADS:
            P = np.array(rd["pts"])
            for a_, c_ in zip(P[:-1], P[1:]):
                if (a_[1] - zc) * (c_[1] - zc) <= 0 and a_[1] != c_[1]:
                    xc_ = a_[0] + (zc - a_[1]) / (c_[1] - a_[1]) * (c_[0] - a_[0])
                    ax.plot([xc_ - rd["w"] / 2, xc_ + rd["w"] / 2], [hat(xc_, zc)] * 2, color="#2a6", lw=3)
        ax.set_xlim(X0, X1); ax.set_ylim(-4, 34); ax.set_aspect("equal"); ax.tick_params(labelsize=7)
        ax.set_title(f"z = {zc} m 동서 단면 (왼쪽 서 → 오른쪽 동). 西の谷 x≈-80, 東の谷 x≈50", fontsize=9, loc="left")
    fig.tight_layout(); fig.savefig(path); plt.close(fig)
draw_ew(f"{OUT}/sections_ew_{VER}.png")
draw(False, f"{OUT}/plan_{VER}.png")
draw(True, f"{OUT}/era_{VER}.png")
print("ok")
