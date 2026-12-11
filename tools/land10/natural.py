"""1층(땅) 1-A: 자연 지형 — 사람이 손대기 전 비탈(결정적, 무작위 없음).

옛 geo.ground() 의 큰 모양(개울 0, 신사 경내 31, 학교 12, 선로 선반 9, 등고선 골목 +6~+26 자리)은 지키고
  - 이유 없는 사인파 잔주름 3개를 뺌
  - 골짜기 머리가 접히던 것(5 m 안에서 급히 사라짐)을 부드럽게
  - 남쪽(학교) 비탈에도 골짜기·능선(지금은 평행 직선 등고선)
  - 신사 뒤 곧은 경사판 → 위로 갈수록 둥글어지는 산 + 뒤 골짜기
  - 개울 바닥(물길)과 골짜기마다 작은 물길(沢筋)을 파고, 물이 고이는 곳을 메워 모든 물이 개울로 빠지게
결과: 0.5 m 격자(grade.Grid 와 같은 원점·간격). 지금 게임에는 아직 안 붙임(그림자 모드).
"""
import math, heapq
import numpy as np

import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "plan10"))
import geo

S = 0.5
SHRINE_Z, SCHOOL_Z = geo.SHRINE_Z, geo.SCHOOL_Z

def ss(a, b, v):
    t = np.clip((np.asarray(v, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- 북쪽 비탈(신사 쪽): 옛 RIDGES·BENCHES 그대로, 잔주름 빼고 머리 부드럽게
RIDGES_N = geo.RIDGES
BENCHES_N = geo.BENCHES
# 신사 뒤(높이 31 위) 산: (x 중심, 밀기 m, 폭, 이름) — 밀기 + = 골짜기(등고선이 위로), − = 능선
BEHIND = [(98.0, 4.0, 9.0, "奥の沢 (本殿 뒤 샘)"), (122.0, -3.0, 12.0, "鎮守の尾根")]
# ---------------------------------------------------------------- 남쪽 비탈(학교 쪽): 학교 터(x 158~286) 밖 서쪽에 골짜기 둘 + 능선 하나,
# 학교 밑엔 옛 골짜기 하나(1-B 에서 학교 조성이 메움 = 盛土 자리)
RIDGES_S = [  # (x 중심, 밀기 m(+ 골짜기 = 등고선이 학교 쪽으로 파고듦), 왼 폭, 오른 폭, 머리 높이, 이름)
    (124.0, 3.0, 4.5, 6.0, 10.5, "西の小沢"),
    (139.0, -2.5, 6.0, 6.0, 13.0, "寺山の尾根"),
    (152.0, 3.0, 4.0, 5.0, 10.0, "S6L の沢"),
    (205.0, 4.0, 9.0, 9.0, 11.5, "学校下の旧沢 (校庭 盛土로 묻힘)"),
    (292.0, 2.5, 4.0, 4.0, 9.0, "トンネル口の沢"),
]

def bend(k, Z, a):
    """골짜기 가운데선의 옆 굽음(m): 골짜기마다 다른 위상·주기, 깊은 골짜기일수록 크게(물이 무른 쪽을 파며 굽음)."""
    amp = 0.8 + 0.2 * abs(a)
    ph = (k * 2.399) % 6.283; per = 11.0 + (k * 3.7) % 7.0
    return amp * (np.sin(Z * 6.283 / per + ph) * 0.75 + np.sin(Z * 6.283 / (per * 2.3) + ph * 1.7) * 0.25)

def _taper_n(z):
    return ss(9.0, 15.0, z) * (1.0 - ss(26.5, 30.5, z))

def shift_n(X, Z):
    tp = _taper_n(Z); s = np.zeros_like(X, dtype=float)
    for k, (xc, a, sl, sr, zh, _) in enumerate(RIDGES_N):
        xc = xc + bend(k, Z, a)                                        # 골짜기·능선 가운데선이 높이 따라 굽음(곧은 홈 금지)
        d = (X - xc) / np.where(X < xc, sl, sr)
        head = (1.0 - ss(zh - 9.0, zh, Z)) if a > 0 else 1.0          # 옛 5 m → 9 m: 골짜기 머리가 천천히 얕아짐(접힘 없음)
        s += np.where(np.abs(d) < 4, a * np.exp(-0.5 * d * d), 0.0) * head
    for x0, x1, z0, z1, a in BENCHES_N:
        s += a * ss(z0, z1, Z) * ss(x0 - 8, x0 + 4, X) * (1 - ss(x1 - 4, x1 + 8, X))
    return s * tp

def shift_s(X, Z):
    tp = ss(2.6, 4.6, Z) * (1.0 - ss(10.0, 12.0, Z)); s = np.zeros_like(X, dtype=float)
    for k, (xc, a, sl, sr, zh, _) in enumerate(RIDGES_S):
        xc = xc + 0.6 * bend(k + 11, Z * 2.2, a)
        d = (X - xc) / np.where(X < xc, sl, sr)
        head = (1.0 - ss(zh - 5.0, zh, Z)) if a > 0 else 1.0
        s += np.where(np.abs(d) < 4, a * np.exp(-0.5 * d * d), 0.0) * head
    return s * tp

def g0_north(X, Y):
    C = geo.yc(0) * 0 + (92 + 6 * np.sin(X / 50) - 0.02 * (X - 160))
    t = (Y - C) / (200 - C)
    lo = SHRINE_Z * (1 - np.clip(1 - t, 0, None) ** 1.4)
    u = np.clip(t - 1, 0, None)
    hi = SHRINE_Z + 24.0 * (1 - np.exp(-u * 2.5))                   # 옛: 31 + 60u 곧은 판 → 처음 기울기 같고 위로 둥글게
    return np.where(t <= 1, lo, hi)

def g0_south(X, Y):
    C = 92 + 6 * np.sin(X / 50) - 0.02 * (X - 160)
    ts = np.clip((C - Y) / (C - 42), 0, None)
    return np.where(ts <= 1, SCHOOL_Z * (3 * ts * ts - 2 * ts ** 3), SCHOOL_Z + np.maximum(0, 12 - Y) * 0.5)

def behind(X, Y, Z):
    """신사 뒤(31 위) 골짜기·능선: 높이가 오를수록 깊어짐."""
    w = ss(SHRINE_Z + 0.5, SHRINE_Z + 6.0, Z); s = np.zeros_like(X, dtype=float)
    for xc, a, sw, _ in BEHIND:
        d = (X - xc) / sw
        s += a * np.exp(-0.5 * d * d)
    return s * w

def ground_smooth(X, Y):
    """해석식 자연 땅(물길 파기 전)."""
    X = np.asarray(X, float); Y = np.asarray(Y, float)
    C = 92 + 6 * np.sin(X / 50) - 0.02 * (X - 160)
    north = Y >= C
    Zn = g0_north(X, Y)
    for _ in range(10):
        Zn = g0_north(X, np.maximum(C, Y - shift_n(X, Zn) - behind(X, Y, Zn)))
    Zs = g0_south(X, Y)
    for _ in range(10):
        Zs = g0_south(X, np.minimum(C, Y + shift_s(X, Zs)))
    return np.where(north, Zn, Zs)

# ---------------------------------------------------------------- 물길
CREEK_BED = lambda x: -0.4 - 0.8 * np.clip(np.asarray(x, float) / 320.0, 0, 1)   # 개울 바닥: 서쪽 −0.4 → 동쪽(굴·역 쪽) −1.2
CREEK_W = 3.0       # 바닥 폭
CREEK_BANK = 5.0    # 둑 경사 폭(양쪽)
RILL_D, RILL_W = 0.7, 1.2   # 골짜기 물길(沢筋) 깊이·반폭

class Land:
    def __init__(s, x0, y0, x1, y1):
        s.x0, s.y0 = x0, y0
        s.xs = np.arange(x0, x1 + S / 2, S); s.ys = np.arange(y0, y1 + S / 2, S)
        s.GX, s.GY = np.meshgrid(s.xs, s.ys)
        s.H = ground_smooth(s.GX, s.GY)
        s.rills = []
        s.filled = None

    def ij(s, x, y):
        return int(round((y - s.y0) / S)), int(round((x - s.x0) / S))

    def carve_creek(s):
        C = 92 + 6 * np.sin(s.GX / 50) - 0.02 * (s.GX - 160)
        d = np.abs(s.GY - C)
        bed = CREEK_BED(s.GX)
        f = np.clip((d - CREEK_W / 2) / CREEK_BANK, 0, 1); f = f * f * (3 - 2 * f)
        cut = (-bed) * (1 - f)                                   # 둑 높이(0) 기준 깊이만큼 부드럽게 파 내림(둘레 비탈은 그대로 따라 내려감)
        s.H = np.where(d < CREEK_W / 2 + CREEK_BANK, np.minimum(s.H, np.maximum(s.H, 0.0) - cut), s.H)
        s.creek = d < CREEK_W / 2 + 0.3

    def trace(s, x, y, maxn=4000):
        """가장 가파른 내리막(8방향)으로 개울까지 — 골짜기 물길 선."""
        j, i = s.ij(x, y); path = [(j, i)]; seen = {(j, i)}
        for _ in range(maxn):
            if s.creek[j, i]: break
            best = None
            for dj in (-1, 0, 1):
                for di in (-1, 0, 1):
                    if not (dj or di): continue
                    jj, ii = j + dj, i + di
                    if not (0 <= jj < s.H.shape[0] and 0 <= ii < s.H.shape[1]) or (jj, ii) in seen: continue
                    g = (s.H[j, i] - s.H[jj, ii]) / math.hypot(dj, di)
                    if best is None or g > best[0]: best = (g, jj, ii)
            if best is None: break
            _, j, i = best; path.append((j, i)); seen.add((j, i))
        return path

    def carve_rills(s, heads):
        for name, x, y in heads:
            j, i = s.ij(x, y)
            if not (2 <= j < s.H.shape[0] - 2 and 2 <= i < s.H.shape[1] - 2): continue   # 격자 밖 머리는 격자 끝에서 시작
            P = s.trace(x, y)
            pts = np.array([(s.xs[i], s.ys[j]) for j, i in P])
            if len(pts) < 4: continue
            # 선을 부드럽게(8방향 톱니 없앰)
            k = 7
            pad = np.vstack([np.repeat(pts[:1], k, 0), pts, np.repeat(pts[-1:], k, 0)])
            sm = np.array([pad[n:n + 2 * k + 1].mean(0) for n in range(len(pts))])
            L = np.r_[0, np.cumsum(np.hypot(*np.diff(sm, axis=0).T))]
            tg = np.gradient(sm, axis=0); tg /= np.maximum(np.linalg.norm(tg, axis=1, keepdims=True), 1e-9)
            nrm = np.stack([-tg[:, 1], tg[:, 0]], 1); r0 = len(s.rills)
            wig = 0.7 * np.sin(L / 9.0 + r0 * 1.3) + 0.35 * np.sin(L / 4.1 + r0 * 2.1)    # 바닥 안 작은 굽이(돌·뿌리 피해 굽는 물길)
            sm = sm + nrm * (wig * ss(0, 6, L))[:, None]
            s.rills.append(dict(name=name, pts=sm, L=L))
            x0, y0 = sm.min(0) - 3; x1, y1 = sm.max(0) + 3
            m = (s.GX > x0) & (s.GX < x1) & (s.GY > y0) & (s.GY < y1)
            px, py = s.GX[m], s.GY[m]
            dmin = np.full(px.shape, 1e9); sat = np.zeros(px.shape)
            for a, b, la in zip(sm, sm[1:], L):
                dv = b - a; L2 = max(float(dv @ dv), 1e-9)
                t = np.clip(((px - a[0]) * dv[0] + (py - a[1]) * dv[1]) / L2, 0, 1)
                dd = np.hypot(px - a[0] - t * dv[0], py - a[1] - t * dv[1])
                better = dd < dmin; dmin[better] = dd[better]; sat[better] = la + t[better] * math.sqrt(L2)
            depth = RILL_D * ss(0, 12, sat)                      # 머리에서 12 m 동안 차차 깊어짐
            f = np.clip(dmin / (RILL_W * 2.2), 0, 1); f = f * f * (3 - 2 * f)
            cut = depth * (1 - f)
            s.H[m] = s.H[m] - cut

    def fill_pits(s, eps=0.002):
        """priority-flood: 모든 칸이 개울(또는 격자 가장자리)로 내리막 경로를 갖게 메움. 메운 양 기록."""
        H = s.H; ny, nx = H.shape
        out = H.copy(); done = np.zeros(H.shape, bool); pq = []
        seed = s.creek.copy(); seed[0, :] = seed[-1, :] = seed[:, 0] = seed[:, -1] = True
        for j, i in zip(*np.where(seed)):
            heapq.heappush(pq, (H[j, i], j, i)); done[j, i] = True
        while pq:
            z, j, i = heapq.heappop(pq)
            for dj in (-1, 0, 1):
                for di in (-1, 0, 1):
                    jj, ii = j + dj, i + di
                    if (dj or di) and 0 <= jj < ny and 0 <= ii < nx and not done[jj, ii]:
                        done[jj, ii] = True
                        nz = max(H[jj, ii], z + eps)
                        out[jj, ii] = nz
                        heapq.heappush(pq, (nz, jj, ii))
        s.filled = out - H
        s.H = out

def heads():
    """골짜기 머리 = 물길 시작점(골짜기 + 쪽 RIDGES 마다)."""
    out = []
    for xc, a, sl, sr, zh, name in RIDGES_N:
        if a > 0:
            z = min(zh - 2.0, 28.0); y = geo._y_at0(xc, z)
            out.append((name, xc, y + a * 0.6))
    for xc, a, sw, name in BEHIND:
        if a > 0:
            C = 92 + 6 * math.sin(xc / 50) - 0.02 * (xc - 160)
            out.append((name, xc, 200 + 0.18 * (200 - C)))
    for xc, a, sl, sr, zh, name in RIDGES_S:
        if a > 0:
            C = 92 + 6 * math.sin(xc / 50) - 0.02 * (xc - 160)
            # 남쪽: 높이 zh-1.5 인 y(되풀이 없이 이분법)
            lo, hi = 0.0, 1.0
            for _ in range(30):
                m = (lo + hi) / 2
                if SCHOOL_Z * (3 * m * m - 2 * m ** 3) < zh - 1.5: lo = m
                else: hi = m
            out.append((name, xc, C - lo * (C - 42) - a * 0.6))
    return out

def build(bbox):
    L = Land(*bbox)
    L.carve_creek()
    L.carve_rills(heads())
    L.fill_pits()
    return L
