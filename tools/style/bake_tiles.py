# 일본 타일·벽돌 벽 생성기: 크기 × 쌓는 법 × 색 × 표면 × 줄눈 을 조합해 굽는다.
#   python3 tools/style/bake_tiles.py [이름 ...]   → assets/textures/gen/p_tw_<이름>_{Color,NormalGL,ORM}
#   python3 tools/style/bake_tiles.py --keys       → StyleC.PBR 줄(한 장이 덮는 길이 m) 출력
# 조사 요약(치수는 줄눈 포함 모듈, mm):
#   소구치(小口) 108×60 → 120×70 / 니초카케(二丁掛) 227×60 → 235×70 / 산초(三丁掛) 227×90 → 235×100 / 욘초(四丁掛) 227×120 → 235×130
#   보더 227×40, 300×50 / 45니초 45×95 → 50×100 / 50각 45×45 → 50×50 / 25각 / 100각 / 벽돌 210×100×60(앞면 210×60, 마구리 100×60)
#   쌓는 법: 馬目地(반장 엇갈림)·1/3 엇갈림·芋目地(통줄눈)·縦張り(세로)·四半目地(45° 마름모)·矢筈(헤링본)·網代(바구니)
#           イギリス積み(길이 줄/마구리 줄 번갈아)·フランス積み(한 줄 안에서 길이·마구리 번갈아)·長手積み·小口積み·길이 들쭉날쭉
#   줄눈 깊이: 平目地(같은 면)·沈み目地(2 mm 안팎)·深目地(타일 두께 반쯤)·覆輪目地(둥글게 돋움)·眠り目地(줄눈 없이 맞댐)
#   색: 스크래치 타일은 무유약, 붉은 갈색~노란 갈색(철분·굽는 온도로 폭이 큼), 다이쇼 말~쇼와 10년대 유행.
#       쇼와 아파트는 갈색·짙은 갈색·窯変(가마에서 색이 흐트러짐) 섞어 붙이기, 상가는 유약 타일(청록·남색·흰색), 헤이세이는 흰·회색 보더.
import os, sys, math, json, zlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake_proc import N, XX, YY, noise, blur, sat, ss, rgb, save   # noqa: E402

# ------------------------------------------------------------------ 색 묶음(손으로 고름)
PAL = {   # (바탕색, 장마다 밝기 차이 표준편차, 장마다 색조 차이 표준편차) — 실제 사진: 한 벽 = 한 색, 장마다 밝기만 조금
    "akacha":  ((0.55, 0.28, 0.19), 0.05, 0.010),   # 赤茶 세로 타일(사진: 고르게 붉은 갈색)
    "yakiaka": ((0.56, 0.28, 0.19), 0.09, 0.025),   # 焼赤 벽돌(사진: 테라코타 벽, 장마다 짙고 옅음)
    "kogecha": ((0.31, 0.21, 0.16), 0.05, 0.010),   # 焦げ茶(사진: 간판건축 정면)
    "odo":     ((0.66, 0.50, 0.32), 0.06, 0.015),   # 黄褐 스크래치
    "chakasshoku": ((0.52, 0.35, 0.23), 0.06, 0.015),
    "beige":   ((0.80, 0.74, 0.62), 0.03, 0.006),   # 사진: 베이지 아파트, 거의 고름
    "cream":   ((0.89, 0.87, 0.81), 0.02, 0.004),
    "white":   ((0.92, 0.92, 0.90), 0.02, 0.003),
    "grey":    ((0.56, 0.55, 0.53), 0.05, 0.005),
    "black":   ((0.16, 0.15, 0.15), 0.06, 0.005),
    "kahen":   ((0.72, 0.44, 0.24), 0.08, 0.020),   # 窯変 주황 갈색(사진: 쇼와 아파트, 같은 계열 안에서 장마다 차이)
    "brownmix": ((0.40, 0.27, 0.19), 0.07, 0.015),  # 짙은 갈색 窯変
    "ao":      ((0.24, 0.43, 0.41), 0.04, 0.008),   # 청록 유약 한 색
    "kon":     ((0.14, 0.19, 0.33), 0.04, 0.006),   # 남색 유약 한 색
    "azuki":   ((0.45, 0.21, 0.20), 0.05, 0.010),
    "salmon":  ((0.66, 0.41, 0.35), 0.04, 0.010),   # 사진: 분홍 세로 타일
    "greywhite": ((0.80, 0.80, 0.78), 0.04, 0.004),
    "yellowb": ((0.74, 0.58, 0.36), 0.05, 0.012),   # 사진: 노란 벽돌 타일 빌딩
    "moss":    ((0.42, 0.45, 0.33), 0.04, 0.008),
    "ivory":   ((0.86, 0.81, 0.70), 0.03, 0.005),   # 아이보리(카탈로그 흔한 색)
    "chairo":  ((0.62, 0.45, 0.32), 0.05, 0.012),   # 옅은 갈색
    "sumi":    ((0.32, 0.31, 0.30), 0.05, 0.005),   # 짙은 회색
    "ochre":   ((0.70, 0.52, 0.30), 0.05, 0.012),   # 황토
}
JOINT = {"grey": (0.60, 0.59, 0.56), "white": (0.86, 0.85, 0.82), "dark": (0.22, 0.21, 0.20), "brown": (0.42, 0.34, 0.27),
         "lime": (0.78, 0.75, 0.68), "mid": (0.48, 0.47, 0.45)}


# ------------------------------------------------------------------ 쌓는 법: 단위 칸 위의 직사각형 목록(감아 돌기)
def running(Px, Py, tw, th, off):
    """off: 줄마다 밀림(칸). 반장=tw/2, 1/3=tw/3."""
    R = []
    for r in range(0, Py, th):
        o = (r // th * off) % tw
        for x in range(-tw, Px, tw): R.append((x + o, r, tw, th))
    return R

def stack(Px, Py, tw, th): return running(Px, Py, tw, th, 0)

def vertical_run(Px, Py, tw, th, off):    # 세로로 긴 장을 세로 방향으로 엇갈림
    R = []
    for c in range(0, Px, tw):
        o = (c // tw * off) % th
        for y in range(-th, Py, th): R.append((c, y + o, tw, th))
    return R

def random_run(Px, Py, th, lo, hi, seed):
    r = np.random.default_rng(seed); R = []
    for y in range(0, Py, th):
        x = 0; o = int(r.integers(0, hi))
        lens = []
        while x < Px:
            L = int(r.integers(lo, hi + 1)); L = min(L, Px - x)
            if Px - x - L and Px - x - L < lo: L = Px - x
            lens.append(L); x += L
        x = o
        for L in lens: R.append((x, y, L, th)); x += L
    return R

def english(Px, Py):   # 칸 = 1/4장(가로), 줄 높이 1칸. 길이 줄(4칸)·마구리 줄(2칸) 번갈아, 마구리 줄은 1칸 밀림
    R = []
    for y in range(Py):
        if y % 2 == 0:
            for x in range(0, Px, 4): R.append((x, y, 4, 1))
        else:
            for x in range(0, Px, 2): R.append((x + 1, y, 2, 1))
    return R

def flemish(Px, Py):   # 한 줄 안에 길이(4)·마구리(2) 번갈아(주기 6), 다음 줄 3칸 밀림 → 마구리가 길이 장 한가운데
    R = []
    for y in range(Py):
        o = 3 if y % 2 else 0
        for x in range(-6, Px, 6):
            R.append((x + o, y, 4, 1, 0)); R.append((x + o + 4, y, 2, 1, 1))
    return R

def headers(Px, Py):   # 小口積み: 마구리만(2칸), 반장 엇갈림
    return [(x + (y % 2), y, 2, 1) for y in range(Py) for x in range(-2, Px, 2)]

def herring(Px, Py):   # 矢筈: 2×1 가로장 + 1×2 세로장, 격자 (1,1)·(2,-2). Px,Py 는 4의 배수
    R = []
    for a in range(-Px, 2 * Px):
        for b in range(-Px, Px):
            x, y = a + 2 * b, a - 2 * b
            if -3 <= x < Px + 3 and -3 <= y < Py + 3:
                R.append((x, y, 2, 1)); R.append((x, y + 1, 1, 2))
    return R

def basket(Px, Py):    # 網代: 2×2 칸마다 가로 두 장 / 세로 두 장 번갈아
    R = []
    for by in range(0, Py, 2):
        for bx in range(0, Px, 2):
            if (bx // 2 + by // 2) % 2 == 0: R += [(bx, by, 2, 1), (bx, by + 1, 2, 1)]
            else: R += [(bx, by, 1, 2), (bx + 1, by, 1, 2)]
    return R


def raster(rects, Px, Py, gap, chip=0.0, seed=0):
    """직사각형 목록 → 픽셀마다 장 번호·가장자리 거리 E(px)·장 안 U,V·가로 여부·꼬리표."""
    ux, uy = N / Px, N / Py
    cell = np.full((Py, Px), -1, int)
    X0 = np.zeros(len(rects)); Y0 = X0.copy(); W = X0.copy(); H = X0.copy(); TAG = np.zeros(len(rects), int)
    for i, rc in enumerate(rects):
        x, y, w, h = rc[:4]; TAG[i] = rc[4] if len(rc) > 4 else 0
        X0[i], Y0[i], W[i], H[i] = x, y, w, h
        cell[np.ix_(np.arange(y, y + h) % Py, np.arange(x, x + w) % Px)] = i
    assert (cell >= 0).all(), "빈 칸"
    cx = np.minimum((XX // ux).astype(int), Px - 1); cy = np.minimum((YY // uy).astype(int), Py - 1)
    t = cell[cy, cx]
    lx = (XX - X0[t] * ux) % N; ly = (YY - Y0[t] * uy) % N
    w = W[t] * ux; h = H[t] * uy
    E = np.minimum(np.minimum(lx, w - lx), np.minimum(ly, h - ly)) - gap / 2
    if chip > 0: E = E - chip * noise(20, 120, seed + 7, 0.5)            # 이 빠진 가장자리
    return t, E.astype(np.float32), (lx / w).astype(np.float32), (ly / h).astype(np.float32), (W[t] * ux >= H[t] * uy), TAG[t]


def diamond(P_tiles, gap, rot=True):   # 四半目地: 정사각 장을 45° 돌림. P_tiles = 한 변에 걸친 장 수(대각선 기준)
    P = N / P_tiles
    u = (XX + YY) % P; w = (XX - YY) % P
    du = np.minimum(u, P - u) / math.sqrt(2); dw = np.minimum(w, P - w) / math.sqrt(2)
    E = np.minimum(du, dw) - gap / 2
    a = ((XX + YY) // P).astype(int); b = ((XX - YY) // P).astype(int)
    t = a * 1000 + b
    return t, E.astype(np.float32), (u / P).astype(np.float32), (w / P).astype(np.float32), np.ones_like(E, bool), ((a + b) % 2)


# ------------------------------------------------------------------ 한 장 칠하기
def tilewall(name, S, layout, pal, *, weights=None, tone=(1.0, 1.0), surface="matte", joint="grey", jdepth=0.3,
             jmm=8, thick=1.0, kahen=0.0, chip=0.0, seed=0, tagpal=None, effl=0.0, grime=0.25, rough=None, sat_k=0.78):
    """S: 한 장이 덮는 길이(m). layout: (rects_fn, Px, Py) 또는 ('diamond', n). jdepth: 0 平 / 0.3 沈み / 0.6 深 / -1 覆輪 / 'nemuri'."""
    r = np.random.default_rng(seed)
    gap = 1.2 if jmm == 0 else jmm * N / (S * 1000)
    if layout[0] == "diamond": t, E, U, V, horiz, TAG = diamond(layout[1], gap)
    else:
        fn, Px, Py = layout; t, E, U, V, horiz, TAG = raster(fn(Px, Py), Px, Py, gap, chip, seed)
    ids = np.unique(t); lut = {k: i for i, k in enumerate(ids)}; ti = np.vectorize(lut.get)(t) if len(ids) < 60000 else t
    n = len(ids)
    base, lv, hv = PAL[pal]; pm = rgb(base)
    lt = np.exp(r.normal(0, lv, n)).astype(np.float32) * r.uniform(*tone, n).astype(np.float32)
    hu = (1 + r.normal(0, hv, (n, 3))).astype(np.float32)          # 색조는 아주 조금만
    tc = pm[None, :] * lt[:, None] * hu
    col = tc[ti]
    if tagpal:                                                    # 꼬리표 장(마구리 등): 같은 색에서 조금 짙게
        col = np.where((TAG == 1)[..., None], col * tagpal, col)
    if kahen > 0:                                                 # 窯変: 장 안에서 한쪽으로 진해짐 + 얼룩
        ang = r.uniform(0, 2 * math.pi, n); gx = (np.cos(ang)[ti] * (U - 0.5) + np.sin(ang)[ti] * (V - 0.5))
        col = col * (1 - kahen * 0.5 * (gx + 0.5))[..., None] * (1 + kahen * 0.25 * (noise(8, 60, seed + 3, 0.8) - 0.5))[..., None]
    bev = 1.0 + 2.5 * thick
    face = ss(0, bev, E)                                         # 1 = 타일 면, 0 = 줄눈
    # 흙 바탕: 고운 알갱이 + 쇳가루 점 + 넓은 얼룩(모든 표면 공통, 유약은 약하게)
    gk = 0.4 if surface == "glaze" else 1.0
    grain = noise(250, 512, seed + 20, 0.1); mott = noise(6, 50, seed + 21, 1.0)
    spk = blur((np.random.default_rng(seed + 22).random((N, N)) < 0.003).astype(np.float32), 0.8)
    col = col * (1 + gk * (0.07 * (grain - 0.5) + 0.10 * (mott - 0.5)) - gk * 0.5 * sat(spk * 3))[..., None]
    rel = np.zeros_like(E); rgh = 0.8
    if surface == "glaze":
        rel += 0.03 * noise(60, 300, seed + 4, 0.5)
        pool = 1 - ss(bev, bev * 3, E)                            # 가장자리 유약 고임: 살짝 진하고 반들
        col = col * (1 - 0.12 * pool)[..., None]; rgh = 0.18
    elif surface == "matte":
        rel += 0.08 * noise(100, 500, seed + 4, 0.3); rgh = 0.82
    elif surface == "scratch":                                    # 세로로 긁은 홈 여러 줄(무유약)
        per = 1000 * S / 9.5                                      # 홈 간격 약 9.5 mm(한 장에 24줄 안팎)
        warp = noise(2, 12, seed + 5, 1.0, ax=1.0, ay=4.0) * 2 + noise(20, 90, seed + 13, 0.6, ax=1.0, ay=12.0) * 0.5
        ph = (XX / N * per + warp) % 1.0
        depth_n = 0.6 + 0.4 * noise(40, 400, seed + 14, 0.3, ax=1.0, ay=10.0)   # 홈마다 깊이 다름, 세로로 이어짐
        groove = sat(1 - np.abs(ph - 0.5) * 4) * depth_n                         # 1 = 홈 바닥
        rel += 0.35 * (1 - groove) + 0.05 * noise(150, 500, seed + 6, 0.3)
        col = col * (1 - 0.35 * groove)[..., None]; rgh = 0.9
    elif surface == "rustic":                                     # 割肌·ラスティック: 거친 덩어리 면
        g = noise(15, 200, seed + 5, 0.9) * 0.7 + noise(100, 500, seed + 6, 0.3) * 0.3
        rel += 0.5 * g; col = col * (0.82 + 0.3 * g)[..., None]; rgh = 0.92
    elif surface == "convex":                                     # 面状: 가운데가 부푼 면
        rel += 0.35 * np.sin(np.pi * sat(U)) * np.sin(np.pi * sat(V)) + 0.03 * noise(60, 300, seed + 4, 0.5); rgh = 0.35
    elif surface == "brick":                                      # 벽돌: 구운 얼룩 + 작은 구멍 + 모서리 닳음
        g = noise(20, 300, seed + 5, 0.7); pits = blur((np.random.default_rng(seed + 8).random((N, N)) < 0.004).astype(np.float32), 1.0)
        rel += 0.15 * g - 0.6 * sat(pits * 3); col = col * (0.85 + 0.25 * g - 0.25 * sat(pits * 3))[..., None]; rgh = 0.88
    if rough is not None: rgh = rough
    jbase = rgb(JOINT[joint]) * 0.75 + pm * 0.25                 # 줄눈은 타일 색을 조금 먹고, 안으로 들어가 어두움
    jc = jbase * 0.86 * (0.9 + 0.15 * noise(30, 300, seed + 9, 0.5) + 0.06 * (noise(250, 512, seed + 23, 0.1) - 0.5))[..., None]
    # 높이: 타일 면 1(+요철), 줄눈 = 1 - 깊이. 覆輪은 둥글게 돋운 줄눈
    if jdepth == -1:
        jh = 0.75 + 0.2 * np.sqrt(sat(1 - (np.maximum(-E, 0) / (gap / 2 + 1e-6)) ** 2))
    else:
        jh = np.full_like(E, 1 - jdepth)
    h = face * (1 + rel) + (1 - face) * jh
    col = col * face[..., None] + jc * (1 - face[..., None])
    if effl > 0:                                                   # 백화(흰 소금꽃): 줄눈 근처에서 번짐
        ef = sat((noise(4, 40, seed + 10, 1.1) - (1 - effl)) * 4) * (1 - ss(0, gap * 2.5, E) * 0.6)
        col = col * (1 - 0.6 * ef[..., None]) + rgb((0.88, 0.87, 0.82)) * 0.6 * ef[..., None]
    if grime > 0:                                                  # 위에서 흐른 물때(약하게)
        st = noise(30, 200, seed + 11, 0.7, ax=0.05, ay=1.0) * noise(2, 10, seed + 12, 1.2)
        col = col * (1 - grime * 0.35 * sat((st - 0.3) * 2))[..., None]
    # 위에서 오는 빛: 위 장 아랫단이 줄눈에 그늘을 드리우고, 장 윗모서리는 살짝 밝음
    above = np.roll(h, int(2 + 2 * thick), axis=0)
    col = col * (1 - 0.45 * sat((above - h) * 1.5))[..., None] * (1 + 0.10 * sat((h - np.roll(h, 2, axis=0)) * 2))[..., None]
    col = col * (1 - 0.10 * (1 - ss(0, bev * 3, E)) * face)[..., None]      # 모서리에 낀 때
    lum = (col * rgb((0.3, 0.59, 0.11))).sum(-1, keepdims=True)
    col = lum + (col - lum) * sat_k                                         # 채도 낮춤
    rmap = rgh * face + 0.95 * (1 - face)
    save("tw_" + name, col, h, rmap, ns=2.0 + 3.0 * thick, ao_k=1.2 + 1.5 * max(jdepth, 0) * thick)
    return S


def L(fn, S, uw, uh, mult=1, **kw):
    """S(m)·칸 크기(mm)에서 칸 수 계산(필요하면 mult 배수로 맞춤)."""
    px = max(mult, int(round(S * 1000 / uw / mult)) * mult); py = max(mult, int(round(S * 1000 / uh / mult)) * mult)
    if kw: return (lambda a, b: fn(a, b, **kw), px, py)
    return (fn, px, py)


# ------------------------------------------------------------------ 조합 목록(이름: 쓰는 곳)
def V():
    rr = lambda tw, th, off: (lambda a, b: running(a, b, tw, th, off))
    return {
        # --- 쇼와 아파트·작은 빌딩
        "kouguchi_akacha":  dict(S=1.2, layout=L(rr(2, 1, 1), 1.2, 60, 70), pal="akacha", surface="matte", joint="grey", jdepth=0.3, jmm=9),
        "kouguchi_kogecha": dict(S=1.2, layout=L(lambda a, b: stack(a, b, 1, 1), 1.2, 120, 70), pal="kogecha", surface="rustic", joint="dark", jdepth=0.35, jmm=9, chip=3),
        "nichou_kogecha":   dict(S=1.4, layout=L(rr(2, 1, 1), 1.4, 117.5, 70), pal="kogecha", surface="glaze", joint="grey", jdepth=0.3, jmm=8, rough=0.35),
        "nichou_beige":     dict(S=1.4, layout=L(rr(2, 1, 1), 1.4, 117.5, 70), pal="beige", surface="matte", joint="white", jdepth=0.25, jmm=8),
        "nichou_kahen":     dict(S=1.4, layout=L(rr(3, 1, 1), 1.4, 78.3, 70), pal="kahen", surface="glaze", joint="grey", jdepth=0.3, jmm=8, kahen=0.6),
        "sanchou_grey":     dict(S=1.4, layout=L(rr(2, 1, 1), 1.4, 117.5, 100), pal="grey", surface="rustic", joint="mid", jdepth=0.55, jmm=10, thick=1.5, chip=4),
        "yonchou_odo":      dict(S=1.4, layout=L(lambda a, b: stack(a, b, 1, 1), 1.4, 235, 130), pal="odo", surface="matte", joint="lime", jdepth=0.3, jmm=10),
        "border_grey":      dict(S=1.2, layout=L(lambda a, b: random_run(a, b, 1, 3, 6, 21), 1.2, 75, 48), pal="grey", surface="matte", joint="mid", jdepth=0.3, jmm=7),
        "border_brown":     dict(S=1.2, layout=L(rr(3, 1, 1), 1.2, 100, 57), pal="brownmix", surface="glaze", joint="dark", jdepth=0.2, jmm=6, rough=0.3, kahen=0.3),
        "border_white":     dict(S=1.2, layout=L(rr(2, 1, 1), 1.2, 150, 48), pal="greywhite", surface="glaze", joint="white", jdepth=0.15, jmm=5, rough=0.25),
        "n45_greywhite":    dict(S=1.0, layout=L(rr(2, 1, 1), 1.0, 50, 50), pal="greywhite", surface="glaze", joint="grey", jdepth=0.2, jmm=5, thick=0.6),
        "m50_beige":        dict(S=1.0, layout=L(lambda a, b: stack(a, b, 1, 1), 1.0, 50, 50), pal="beige", surface="glaze", joint="white", jdepth=0.2, jmm=5, thick=0.6, rough=0.3),
        "m50_kogecha":      dict(S=1.0, layout=L(lambda a, b: stack(a, b, 1, 1), 1.0, 50, 50), pal="brownmix", surface="matte", joint="grey", jdepth=0.2, jmm=5, thick=0.6),
        "m25_kahen":        dict(S=1.0, layout=L(lambda a, b: stack(a, b, 1, 1), 1.0, 25, 25), pal="kahen", surface="glaze", joint="lime", jdepth=0.15, jmm=3, thick=0.4, kahen=0.4),
        "m25_ao":           dict(S=1.0, layout=L(lambda a, b: stack(a, b, 1, 1), 1.0, 25, 25), pal="ao", surface="glaze", joint="white", jdepth=0.15, jmm=3, thick=0.4),
        "m25_moss":         dict(S=1.0, layout=L(lambda a, b: stack(a, b, 1, 1), 1.0, 25, 25), pal="moss", surface="glaze", joint="lime", jdepth=0.15, jmm=3, thick=0.4, kahen=0.3),
        # --- 상가 정면
        "scratch_brown":    dict(S=1.4, layout=L(rr(2, 1, 1), 1.4, 117.5, 70), pal="chakasshoku", surface="scratch", joint="grey", jdepth=0.55, jmm=9, thick=1.4),
        "scratch_yellow":   dict(S=1.2, layout=L(rr(2, 1, 1), 1.2, 60, 70), pal="odo", surface="scratch", joint="lime", jdepth=0.5, jmm=9, thick=1.4),
        "tate_akacha":      dict(S=1.2, layout=L(lambda a, b: stack(a, b, 1, 1), 1.2, 70, 235), pal="akacha", surface="glaze", joint="grey", jdepth=0.25, jmm=8, rough=0.3),
        "tate_salmon":      dict(S=1.0, layout=L(lambda a, b: vertical_run(a, b, 1, 2, 1), 1.0, 50, 50), pal="salmon", surface="glaze", joint="lime", jdepth=0.2, jmm=5, thick=0.6),
        "tate_azuki":       dict(S=1.0, layout=L(lambda a, b: stack(a, b, 1, 1), 1.0, 50, 100), pal="azuki", surface="glaze", joint="lime", jdepth=0.2, jmm=5, kahen=0.15),
        "shihan_white":     dict(S=1.0, layout=("diamond", 7), pal="cream", surface="glaze", joint="grey", jdepth=0.15, jmm=4, thick=0.6),
        "shihan_kon":       dict(S=1.0, layout=("diamond", 7), pal="kon", surface="glaze", joint="grey", jdepth=0.15, jmm=4, thick=0.6),
        "fukurin_cream":    dict(S=1.2, layout=L(rr(2, 1, 1), 1.2, 60, 70), pal="cream", surface="convex", joint="lime", jdepth=-1, jmm=12, thick=1.2),
        "yahazu_akacha":    dict(S=1.2, layout=L(herring, 1.2, 60, 60, mult=4), pal="akacha", surface="matte", joint="grey", jdepth=0.3, jmm=8),
        "ajiro_beige":      dict(S=1.2, layout=L(basket, 1.2, 60, 60, mult=2), pal="beige", surface="matte", joint="white", jdepth=0.3, jmm=8),
        # --- 메이지·다이쇼 벽돌(창고·관공서·굴뚝)
        "brick_english":    dict(S=2.0, layout=L(english, 2.0, 55, 70, mult=4), pal="yakiaka", surface="brick", joint="lime", jdepth=0.35, jmm=10, thick=1.6, chip=3, effl=0.15),
        "brick_flemish":    dict(S=2.0, layout=L(flemish, 2.0, 55, 70, mult=6), pal="yakiaka", surface="brick", joint="lime", jdepth=0.35, jmm=10, thick=1.6, chip=3, tagpal=0.82),
        "brick_stretcher":  dict(S=2.0, layout=L(rr(4, 1, 2), 2.0, 55, 70, mult=4), pal="yakiaka", surface="brick", joint="grey", jdepth=0.45, jmm=10, thick=1.6, chip=5, effl=0.3, grime=0.5),
        "brick_header":     dict(S=2.0, layout=L(headers, 2.0, 55, 70, mult=2), pal="akacha", surface="brick", joint="lime", jdepth=0.35, jmm=10, thick=1.6, chip=3),
        "kouguchi_yellow":  dict(S=1.2, layout=L(rr(2, 1, 1), 1.2, 60, 70), pal="yellowb", surface="matte", joint="grey", jdepth=0.3, jmm=9),
        "thin_strip_grey":  dict(S=1.2, layout=L(lambda a, b: random_run(a, b, 1, 4, 9, 41), 1.2, 50, 30), pal="grey", surface="rustic", joint="dark", jdepth=0.45, jmm=4, thick=0.8, chip=1),
        # --- 헤이세이
        "nemuri_black":     dict(S=1.4, layout=L(rr(2, 1, 1), 1.4, 117.5, 70), pal="black", surface="matte", joint="dark", jdepth=0.1, jmm=0, thick=0.8, grime=0.1),
        "rustic_split":     dict(S=1.4, layout=L(lambda a, b: random_run(a, b, 1, 2, 4, 33), 1.4, 117.5, 100), pal="beige", surface="rustic", joint="grey", jdepth=0.5, jmm=8, thick=1.6, chip=6),
    }


# 색만 바꾼 판(한 벽 = 한 색): 흔한 모양에 카탈로그 색을 더 붙임. 이름 = 모양_색
COLORWAYS = {
    "kouguchi": (dict(S=1.2, layout=("rr", 2, 1, 1, 60, 70), surface="matte", jdepth=0.3, jmm=9),
                 {"beige": "grey", "ivory": "grey", "chairo": "grey", "sumi": "dark", "ochre": "lime", "salmon": "lime", "white": "grey"}),
    "nichou":   (dict(S=1.4, layout=("rr", 2, 1, 1, 117.5, 70), surface="matte", jdepth=0.3, jmm=8),
                 {"white": "grey", "ivory": "grey", "grey": "mid", "akacha": "grey", "chairo": "grey", "yellowb": "grey", "sumi": "dark", "salmon": "lime"}),
    "border":   (dict(S=1.2, layout=("rr", 3, 1, 1, 100, 57), surface="glaze", jdepth=0.2, jmm=6, rough=0.3),
                 {"beige": "grey", "kogecha": "dark", "black": "dark", "chairo": "grey", "ivory": "white", "akacha": "grey"}),
    "m50":      (dict(S=1.0, layout=("st", 50, 50), surface="glaze", jdepth=0.2, jmm=5, thick=0.6),
                 {"white": "grey", "salmon": "lime", "grey": "mid", "akacha": "grey", "ochre": "lime", "chairo": "grey"}),
    "n45":      (dict(S=1.0, layout=("rr", 2, 1, 1, 50, 50), surface="glaze", jdepth=0.2, jmm=5, thick=0.6),
                 {"beige": "grey", "kogecha": "dark", "akacha": "grey", "ivory": "grey", "chairo": "grey", "ao": "white"}),
}


def VC():
    out = {}
    for shape, (t, cols) in COLORWAYS.items():
        for c, j in cols.items():
            d = dict(t); lay = d.pop("layout")
            if lay[0] == "rr": _, tw_, th_, off, uw, uh = lay; fn = (lambda tw_, th_, off: (lambda a, b: running(a, b, tw_, th_, off)))(tw_, th_, off)
            else: _, uw, uh = lay; fn = lambda a, b: stack(a, b, 1, 1)
            d["layout"] = L(fn, d["S"], uw, uh); d["pal"] = c; d["joint"] = j
            out["%s_%s" % (shape, c)] = d
    return out


if __name__ == "__main__":
    VV = V(); VV.update({k: v for k, v in VC().items() if k not in VV})
    if sys.argv[1:] == ["--keys"]:
        for k, v in VV.items(): print('\t"tw_%s": ["gen:p_tw_%s", Color(1, 1, 1), %s, 1.0, 1.0],' % (k, k, v["S"]))
        sys.exit()
    for k in (sys.argv[1:] or list(VV)):
        v = dict(VV[k]); S = v.pop("S"); lay = v.pop("layout"); pal = v.pop("pal")
        tilewall(k, S, lay, pal, seed=zlib.crc32(k.encode()) % 9973, **v)
