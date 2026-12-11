"""朝霧線 선로·역 승강장·터널 입구·건널목(A안)·기동차 한 량 glb + 운행 표(rail.json) + 합성 소리.

    python3 tools/rail/make_rail.py [world_v10.json] [출력 폴더(기본 game10/data/rail)]

선로 자리는 tools/plan10/rail.py 하나만 원본(grade.height_grid 가 같은 것으로 땅을 깎음).
설계 좌표(x 동, y 북, z 위, m) → glb.py 가 glTF (x, z, -y) 로.

나오는 것
  SM_Rail.glb        자갈 노반·PC 침목·레일 둘·깎은 곳 콘크리트 옹벽·승강장(+ 지붕·점자 블록)·터널 입구·건널목 판·경보기
  SM_Rail_arm.glb    건널목 차단봉 하나(회전축 = 원점, +x 로 4 m). Rail10 이 둘 세우고 내렸다 올림
  SM_Train_car.glb   기동차 한 량(앞 운전대 = +x, 레일 윗면 = z 0). 두 량은 같은 것을 뒤집어 붙임
  rail.json          중심선(설계 m)·누적 길이·역 정차·건널목·차단봉 자리
  sfx/*.wav          디젤 엔진 고리·바퀴 덜컹·건널목 종·기적(모두 합성, 실존 회사 소리 아님)

가상의 朝霧線 도색: 아이보리 몸 + 짙은 초록 띠(로고·회사 이름 없음). 형식은 일본 지방 비전화 노선의
18~20 m 급 2도어 기동차(양쪽 운전대) 일반형을 참고만 함(특정 형식 복제 아님).
"""
import os, sys, json, math, wave, struct
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "plan10"))
sys.path.insert(0, os.path.join(ROOT, "tools", "ue"))
import rail as R
from glb import Mesh, write_glb, hexc

WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "game10/data/rail")
os.makedirs(os.path.join(OUT, "sfx"), exist_ok=True)

COL = {
    "RL_ballast": hexc("#7b766c"), "RL_sleeper": hexc("#a8a49a"), "RL_rail": hexc("#5b5550"), "RL_railtop": hexc("#b9b6b0"),
    "RL_wall": hexc("#a7a399"), "RL_wallcap": hexc("#b8b4aa"), "RL_platform": hexc("#9c9891"), "RL_edge": hexc("#e8e4da"),
    "RL_tactile": hexc("#d8b43a"), "RL_roof": hexc("#5e6a6e"), "RL_steel": hexc("#4d5a55"), "RL_portal": hexc("#9a968c"),
    "RL_dark": hexc("#111111"), "RL_xpanel": hexc("#3b3a38"), "RL_road": hexc("#4a4a48"), "RL_yellow": hexc("#e2b81c"),
    "RL_black": hexc("#1c1c1c"), "RL_white": hexc("#ecebe6"), "RL_lampA": hexc("#5a1010"), "RL_lampB": hexc("#5a1010"), "RL_fence": hexc("#6f7a72"),
    "TR_body": hexc("#ece5d0"), "TR_band": hexc("#2c5e48"), "TR_roof": hexc("#8b8d8c"), "TR_under": hexc("#2b2b2a"),
    "TR_glass": hexc("#1d2427"), "TR_frame": hexc("#9a9a96"), "TR_door": hexc("#e2dbc5"), "TR_head": hexc("#fff6dc"),
    "TR_tail": hexc("#8a1010"), "TR_sign": hexc("#f2f2ea"), "TR_skirt": hexc("#333332"), "TR_wheel": hexc("#3a3634"),
}


# ------------------------------------------------------------------ 도우미
def frame(P, k):
    """중심선 점 k 의 앞(t)·왼쪽(n, 수평) 단위 벡터."""
    a = P[max(k - 1, 0)]; b = P[min(k + 1, len(P) - 1)]
    t = b[:2] - a[:2]; t = t / np.linalg.norm(t)
    return t, np.array([-t[1], t[0]])


def box(m, mat, c, ax, ay, hx, hy, z0, z1):
    """수평 축 ax(앞)·ay(왼쪽) 기준 상자: 가운데 c(x,y), 반길이 hx·hy, 높이 z0~z1."""
    c = np.asarray(c[:2], float); ax = np.asarray(ax, float); ay = np.asarray(ay, float)
    if ax[0] * ay[1] - ax[1] * ay[0] < 0: ax, ay, hx, hy = ay, ax, hy, hx    # 위에서 반시계가 되게(면이 바깥을 보게)
    q = [c - ax * hx - ay * hy, c + ax * hx - ay * hy, c + ax * hx + ay * hy, c - ax * hx + ay * hy]
    lo = [(*p, z0) for p in q]; hi = [(*p, z1) for p in q]
    m.quad(mat, *hi)
    m.quad(mat, lo[3], lo[2], lo[1], lo[0])
    for i in range(4):
        j = (i + 1) % 4
        m.quad(mat, lo[i], lo[j], hi[j], hi[i])


def box3(m, mat, lo, hi):
    """축 맞춤 상자(설계 좌표 그대로)."""
    (x0, y0, z0), (x1, y1, z1) = lo, hi
    box(m, mat, ((x0 + x1) / 2, (y0 + y1) / 2), (1, 0), (0, 1), (x1 - x0) / 2, (y1 - y0) / 2, z0, z1)


def sweep(m, mat, P, prof, closed=False):
    """중심선 P(N,3)를 따라 단면 prof[(왼쪽 u, 위 v)...] 를 밀어 띠 면을 만듦(prof 순서 = 바깥이 보이는 쪽으로 돌림)."""
    rings = []
    for k in range(len(P)):
        _, n = frame(P, k)
        rings.append([(P[k, 0] + n[0] * u, P[k, 1] + n[1] * u, P[k, 2] + v) for u, v in prof])
    L = len(prof)
    for k in range(len(P) - 1):
        A, B = rings[k], rings[k + 1]
        for i in range(L - 1 + (1 if closed else 0)):
            j = (i + 1) % L
            m.quad(mat, A[i], B[i], B[j], A[j])


def cyl(m, mat, c, axis, r, h0, h1, n=10):
    """축(단위 벡터 axis, 설계) 원기둥: 가운데 c 에서 axis 방향 h0~h1."""
    c = np.asarray(c, float); a = np.asarray(axis, float); a /= np.linalg.norm(a)
    u = np.cross(a, [0, 0, 1.0] if abs(a[2]) < 0.9 else [1.0, 0, 0]); u /= np.linalg.norm(u); v = np.cross(a, u)
    ring = [u * math.cos(2 * math.pi * i / n) + v * math.sin(2 * math.pi * i / n) for i in range(n)]
    p0 = [tuple(c + a * h0 + r * q) for q in ring]; p1 = [tuple(c + a * h1 + r * q) for q in ring]
    for i in range(n):
        j = (i + 1) % n
        m.quad(mat, p0[i], p0[j], p1[j], p1[i])
        m.tri(mat, tuple(c + a * h1), p1[i], p1[j]); m.tri(mat, tuple(c + a * h0), p0[j], p0[i])


# ------------------------------------------------------------------ 땅 높이(깎은 뒤)
D = json.load(open(WJ))
import grade
G = grade.height_grid(D)          # rail.carve 까지 들어간 최종 땅
def gz(x, y): return float(G.bil(x, y))


P, S = R.line(1.0)
N = len(P)
in_tunnel = P[:, 0] > R.TUNNEL_X + 0.5
vis = ~in_tunnel | (P[:, 0] < R.TUNNEL_X + 40)        # 터널 안 40 m 까지만 그림(입구에서 보이는 만큼)
Pv = P[vis]

m = Mesh()
# ---- 1. 자갈 노반: 윗면 ±1.45(침목 밑), 어깨 ±2.2 → 바깥 1:1.5 비탈로 땅까지(둑) / 깎은 곳은 바닥 판
top = -0.31; form = -R.FORM
prof_bal = [(2.25, form - 0.05), (1.45, top), (-1.45, top), (-2.25, form - 0.05)]
sweep(m, "RL_ballast", Pv, [(u, v) for u, v in prof_bal][::-1])
# 둑 비탈: 땅이 노반보다 낮은 곳만, 어깨에서 바깥으로 1:1.5 내려가 땅 밑 0.3 까지
for side in (1, -1):
    rows = []
    for k in range(len(Pv)):
        t, n = frame(Pv, k)
        x0, y0, z0 = Pv[k, 0] + n[0] * 2.25 * side, Pv[k, 1] + n[1] * 2.25 * side, Pv[k, 2] + form - 0.05
        drop = 0.0
        for dd in np.arange(0.25, 6.01, 0.25):
            zz = z0 - dd / 1.5
            if gz(x0 + n[0] * dd * side, y0 + n[1] * dd * side) >= zz: drop = dd; break
        else: drop = 6.0
        drop = max(drop, 0.4) + 0.3
        rows.append(((x0, y0, z0), (x0 + n[0] * drop * side, y0 + n[1] * drop * side, z0 - drop / 1.5)))
    for k in range(len(rows) - 1):
        a0, a1 = rows[k]; b0, b1 = rows[k + 1]
        if side > 0: m.quad("RL_ballast", a0, a1, b1, b0)
        else: m.quad("RL_ballast", a0, b0, b1, a1)

# ---- 2. PC 침목(0.6 m 간격, 터널 안 40 m 까지)
Ls = S[vis][-1]
for s in np.arange(S[0] + 0.3, Ls, 0.6):
    k = int(np.searchsorted(S, s)); k = min(max(k, 1), N - 2)
    f = (s - S[k - 1]) / max(S[k] - S[k - 1], 1e-6); c = P[k - 1] + (P[k] - P[k - 1]) * f
    t, n = frame(P, k)
    box(m, "RL_sleeper", c, n, t, 1.0, 0.1, c[2] + top - 0.02, c[2] - 0.16)
# ---- 3. 레일 둘(궤간 1.067): 밑판·몸통·머리(머리 윗면만 밝은 쇠)
for g in (0.5335 + 0.035, -0.5335 - 0.035):
    base = [(g + 0.065, -0.16), (g + 0.065, -0.145), (g + 0.01, -0.13), (g + 0.01, -0.045), (g + 0.032, -0.04), (g + 0.032, 0.0)]
    head = [(g - 0.032, 0.0), (g - 0.032, -0.04), (g - 0.01, -0.045), (g - 0.01, -0.13), (g - 0.065, -0.145), (g - 0.065, -0.16)]
    sweep(m, "RL_rail", Pv, base[::-1])
    sweep(m, "RL_rail", Pv, head[::-1])
    sweep(m, "RL_railtop", Pv, [(g - 0.032, 0.0), (g + 0.032, 0.0)])

# ---- 4. 깎은 곳 콘크리트 옹벽(양옆): 깎기 전 땅이 노반 + 0.35 보다 높으면 벽(노반 − 0.3 ~ 옆 땅 + 0.15)
H0 = grade.build_grid(D["boundary"], D["buildings"], D["paths"], D["fills"])   # 깎기 전(대략) 땅
for side in (1, -1):
    segs = []
    for k in range(0, len(Pv)):
        if Pv[k, 0] > R.TUNNEL_X: break
        t, n = frame(Pv, k)
        u = float(R.cut_w(Pv[k, 0], side)) * side
        x, y = Pv[k, 0] + n[0] * u, Pv[k, 1] + n[1] * u
        zf = Pv[k, 2] + form
        zo = float(H0.bil(x + n[0] * 0.6 * side, y + n[1] * 0.6 * side))
        segs.append((x, y, zf, zo, n * side) if zo > zf + 0.35 else None)
    for k in range(len(segs) - 1):
        a, b = segs[k], segs[k + 1]
        if a is None or b is None: continue
        za, zb = max(a[3], a[2] + 0.6) + 0.15, max(b[3], b[2] + 0.6) + 0.15
        ai = (a[0], a[1], a[2] - 0.3); bi = (b[0], b[1], b[2] - 0.3)
        at = (a[0], a[1], za); bt = (b[0], b[1], zb)
        ao = (a[0] + a[4][0] * 0.3, a[1] + a[4][1] * 0.3); bo = (b[0] + b[4][0] * 0.3, b[1] + b[4][1] * 0.3)
        if side > 0:
            m.quad("RL_wall", ai, bi, bt, at)
            m.quad("RL_wallcap", at, bt, (*bo, zb), (*ao, za))
        else:
            m.quad("RL_wall", ai, at, bt, bi)
            m.quad("RL_wallcap", at, (*ao, za), (*bo, zb), bt)
        # 끝 막음(앞뒤가 비면)
        if k == 0 or segs[k - 1] is None:
            m.quad("RL_wall", ai, at, (*ao, za), (*ao, a[2] - 0.3)) if side < 0 else m.quad("RL_wall", ai, (*ao, a[2] - 0.3), (*ao, za), at)
        if k + 2 >= len(segs) or segs[k + 2] is None:
            m.quad("RL_wall", bi, (*bo, b[2] - 0.3), (*bo, zb), bt) if side < 0 else m.quad("RL_wall", bi, bt, (*bo, zb), (*bo, b[2] - 0.3))

# ---- 5. 승강장(북쪽 1면): 콘크리트 몸 + 흰 끝선 + 노란 점자 블록 + 뒤 울타리 + 지붕(x 250~262)
pf = R.PLATFORM
zr = float(R.z_of(pf["x0"])[0]); zp = zr + pf["h"]
y0 = R.Y_STA + pf["off"]; y1 = y0 + pf["w"]
box3(m, "RL_platform", (pf["x0"], y0, zr - 0.6), (pf["x1"], y1, zp))
box3(m, "RL_edge", (pf["x0"], y0 - 0.02, zp - 0.08), (pf["x1"], y0 + 0.12, zp + 0.005))
box3(m, "RL_tactile", (pf["x0"] + 0.5, y0 + 0.8, zp), (pf["x1"] - 0.5, y0 + 1.1, zp + 0.012))
for x in np.arange(pf["x0"], pf["x1"] + 0.01, 2.0):                  # 뒤 울타리 기둥 + 위아래 가로대
    box3(m, "RL_fence", (x - 0.03, y1 - 0.08, zp), (x + 0.03, y1 - 0.02, zp + 1.2))
for zz in (zp + 0.15, zp + 1.15):
    box3(m, "RL_fence", (pf["x0"], y1 - 0.07, zz - 0.03), (pf["x1"], y1 - 0.03, zz + 0.03))
rx0, rx1 = 256.0, 270.0                                                # 상옥(上屋): 기둥 줄 + 뒤로 기운 지붕
for x in np.arange(rx0, rx1 + 0.01, 3.5):
    box3(m, "RL_steel", (x - 0.08, y1 - 0.9, zp), (x + 0.08, y1 - 0.74, zp + 3.0))
m.quad("RL_roof", (rx0 - 0.5, y0 + 0.2, zp + 3.15), (rx1 + 0.5, y0 + 0.2, zp + 3.15), (rx1 + 0.5, y1 + 0.2, zp + 2.85), (rx0 - 0.5, y1 + 0.2, zp + 2.85))
m.quad("RL_roof", (rx0 - 0.5, y1 + 0.2, zp + 2.75), (rx1 + 0.5, y1 + 0.2, zp + 2.75), (rx1 + 0.5, y0 + 0.2, zp + 3.05), (rx0 - 0.5, y0 + 0.2, zp + 3.05))
for x in (259.0, 266.0):                                               # 벤치
    box3(m, "RL_steel", (x - 0.9, y1 - 0.7, zp + 0.42), (x + 0.9, y1 - 0.3, zp + 0.46))
    box3(m, "RL_steel", (x - 0.9, y1 - 0.32, zp + 0.46), (x + 0.9, y1 - 0.28, zp + 0.85))
# 승강장 서쪽 끝 비탈(スロープ) 대신 끝 울타리
box3(m, "RL_fence", (pf["x0"] - 0.05, y0 + 0.3, zp), (pf["x0"] + 0.05, y1, zp + 1.1))

# ---- 6. 터널 입구(x 300): 콘크리트 면벽 + 반원 아치 + 안 어둠 판
xt = R.TUNNEL_X
yc, zc = R.Y_STA, R.Z_LO - 0.55
W2, Hs, Ra = 2.3, 3.0, 2.3                     # 반폭·벽 높이·아치 반지름(안 높이 약 5.3)
nA = 14
arch = [(yc + W2, zc)] + [(yc + W2, zc + Hs)] + [(yc + Ra * math.cos(math.pi * i / nA), zc + Hs + Ra * math.sin(math.pi * i / nA)) for i in range(1, nA)] + [(yc - W2, zc + Hs), (yc - W2, zc)]
# 면벽: 양 기둥 + 아치 위(아치 점마다 위로 곧게 올린 띠) + 머리 판
zA = zc + Hs + Ra
box3(m, "RL_portal", (xt - 0.4, yc + W2, zc - 0.5), (xt, yc + 6.0, zA))
box3(m, "RL_portal", (xt - 0.4, yc - 6.0, zc - 0.5), (xt, yc - W2, zA))
box3(m, "RL_portal", (xt - 0.4, yc - 6.0, zA), (xt, yc + 6.0, zc + 8.5))
for (ya, za), (yb, zb) in zip(arch[1:-1], arch[2:-1]):
    m.quad("RL_portal", (xt - 0.4, ya, za), (xt - 0.4, yb, zb), (xt - 0.4, yb, zA), (xt - 0.4, ya, zA))
box3(m, "RL_portal", (xt - 0.4, yc - 6.0, zc + 8.5), (xt, yc + 6.0, zc + 9.0))      # 머리 갓
for sgn in (1, -1):                                                               # 날개벽(옆 땅 막이)
    box3(m, "RL_portal", (xt - 6.0, yc + sgn * 6.0 - 0.2, zc - 0.5), (xt, yc + sgn * 6.0 + 0.2, zc + 6.0))
# 안: 굴 벽(어둠) 40 m
tun = [(W2, 0.0), (W2, Hs)] + [(Ra * math.cos(math.pi * i / nA), Hs + Ra * math.sin(math.pi * i / nA)) for i in range(1, nA)] + [(-W2, Hs), (-W2, 0.0)]
Pt = np.array([[x, yc, zc] for x in np.arange(xt, xt + 40.01, 4.0)])
sweep(m, "RL_dark", Pt, tun)
m.quad("RL_dark", (xt + 40, yc - W2, zc), (xt + 40, yc + W2, zc), (xt + 40, yc + W2, zc + Hs + Ra), (xt + 40, yc - W2, zc + Hs + Ra))

# ---- 7. 건널목 A(x 98): 길(남북) 3.6 m + 레일 사이 판 + 경보기 둘(대각)
kx = int(np.argmin(np.abs(P[:, 0] - R.CROSSING_X)))
cX = P[kx]; tX, nX = frame(P, kx)
road_dir = nX                                                     # 선로에 직각
hw = 1.8
zrail = cX[2]
# 길: 선로 양쪽 14 m, 땅 따라(끝은 땅 높이)
def road_side(sg):
    pts = []
    for d in np.arange(2.0, 16.01, 1.0):
        p = cX[:2] + road_dir * d * sg
        z = zrail if d <= 2.5 else min(max(gz(*p), zrail - (d - 2.5) * 0.12), zrail + (d - 2.5) * 0.12)
        pts.append((p, z + 0.03))
    return pts
for sg in (1, -1):
    pts = [(cX[:2] + road_dir * 2.0 * sg * 0.0, zrail)] + road_side(sg)
    for (pa, za), (pb, zb) in zip(pts, pts[1:]):
        a0, a1 = pa - tX * hw, pa + tX * hw; b0, b1 = pb - tX * hw, pb + tX * hw
        if sg > 0: m.quad("RL_road", (*a0, za), (*a1, za), (*b1, zb), (*b0, zb))
        else: m.quad("RL_road", (*a0, za), (*b0, zb), (*b1, zb), (*a1, za))
# 레일 사이·바깥 고무판(踏切板): 레일 높이로
for u0, u1 in ((-2.0, -0.62), (-0.5, 0.5), (0.62, 2.0)):
    c = cX[:2] + road_dir * (u0 + u1) / 2
    box(m, "RL_xpanel", c, road_dir, tX, (u1 - u0) / 2, hw, zrail - 0.25, zrail - 0.005)
# 경보기(警報機): 노랑·검정 줄 기둥 3.1 m + X 표지 + 빨간 등 둘(길 쪽) + 종 + 차단기 몸통
ARMS = []
for sg in (1, -1):
    base = cX[:2] + road_dir * 3.2 * sg + tX * (hw + 0.45) * sg
    zb = gz(*base) if abs(gz(*base) - zrail) < 1.0 else zrail
    for i in range(10):
        box(m, "RL_yellow" if i % 2 == 0 else "RL_black", base, tX, road_dir, 0.06, 0.06, zb + 0.3 * i, zb + 0.3 * (i + 1))
    zt = zb + 3.0
    for sgn2 in (1, -1):                                          # X 표지(踏切警標): 길 쪽을 보는 판 두 장(±35°)
        d = np.array([*(tX * 0.55 * math.cos(math.radians(35))), 0.55 * math.sin(math.radians(35)) * sgn2])
        c3 = np.array([*base, zt + 0.15]); w = np.array([0, 0, 0.09])
        wv = np.cross(d / np.linalg.norm(d), [*road_dir, 0.0]) * 0.09
        for f_ in (1, -1):
            off = np.array([*(road_dir * 0.05 * f_), 0.0])
            q = [c3 - d - wv + off, c3 + d - wv + off, c3 + d + wv + off, c3 - d + wv + off]
            if f_ < 0: q = q[::-1]
            m.quad("RL_yellow", *[tuple(v) for v in q])
    # 빨간 등 둘(길 쪽을 봄, 검은 차양판) — 앞뒤 양면
    for sgn2 in (1, -1):
        lc = base + tX * 0.32 * sgn2
        box(m, "RL_black", lc, road_dir, tX, 0.05, 0.2, zt - 1.0, zt - 0.6)
        for face_s in (1, -1):
            cyl(m, "RL_lampA" if sgn2 > 0 else "RL_lampB", (*(lc + road_dir * 0.07 * face_s), zt - 0.8), (*(road_dir * face_s), 0.0), 0.12, 0.0, 0.04, n=10)
    box(m, "RL_black", base, tX, road_dir, 0.33, 0.03, zt - 0.62, zt - 0.58)
    cyl(m, "RL_black", (*base, zt + 0.42), (0, 0, 1), 0.13, 0.0, 0.18, n=10)        # 종(전자 종 상자)
    box(m, "RL_white", base + road_dir * 0.0, tX, road_dir, 0.16, 0.08, zt + 0.6, zt + 0.95)   # 방향 표지판(화살표 자리)
    # 차단기 몸통(기둥 옆 상자) — 차단봉 회전축 높이 1.0
    mb = base + road_dir * 0.35 * sg
    box(m, "RL_yellow", mb, tX, road_dir, 0.18, 0.15, zb, zb + 1.15)
    piv = mb - tX * 0.2 * sg
    ARMS.append(dict(pivot=[float(piv[0]), float(piv[1]), float(zb + 1.0)], dir=[float(-tX[0] * sg), float(-tX[1] * sg)], len=3.9))

write_glb(os.path.join(OUT, "SM_Rail.glb"), m, COL)

# ---- 차단봉(회전축 원점, +x 로 len): 노랑·검정 줄 + 끝 늘어진 술(작은 판)
arm = Mesh()
L = 3.9
for i in range(int(L / 0.39)):
    box3(arm, "RL_yellow" if i % 2 == 0 else "RL_black", (i * 0.39, -0.04, -0.04), ((i + 1) * 0.39, 0.04, 0.04))
box3(arm, "RL_black", (-0.35, -0.06, -0.08), (0.0, 0.06, 0.08))                 # 균형추
for x in np.arange(0.4, L, 0.5):                                                # 늘어진 술(垂れ)
    box3(arm, "RL_yellow", (x - 0.02, -0.005, -0.38), (x + 0.02, 0.005, -0.04))
write_glb(os.path.join(OUT, "SM_Rail_arm.glb"), arm, COL)


# ------------------------------------------------------------------ 기동차 한 량(앞 = +x, 레일 윗면 z 0)
tr = Mesh()
LC = 9.9           # 몸 반길이(19.8 m)
ZB, ZT = 1.12, 3.55
# 단면(왼쪽 반, y≥0): 아래 → 옆 → 지붕 곡선 → 가운데
half = [(1.34, ZB), (1.40, 1.45), (1.40, 2.95), (1.33, 3.22), (1.15, 3.40), (0.8, 3.50), (0.0, ZT)]
prof = [(-y, z) for y, z in half[::-1]][:-1] + half          # 오른쪽 → 왼쪽(지붕 넘어)
def band(mat, ylo, yhi, z0, z1, x0=-LC, x1=LC, out=0.006):
    """옆면 위 색 띠(양쪽)."""
    for sg in (1, -1):
        y = sg * (1.40 + out)
        if sg < 0: tr.quad(mat, (x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1))
        else: tr.quad(mat, (x1, y, z0), (x0, y, z0), (x0, y, z1), (x1, y, z1))
# 몸: 옆·지붕 띠를 x 방향으로(앞뒤 끝은 따로)
ringA = [(-LC + 0.35, y, z) for y, z in prof]; ringB = [(LC - 0.35, y, z) for y, z in prof]
for i in range(len(prof) - 1):
    mat = "TR_roof" if min(prof[i][1], prof[i + 1][1]) > 3.0 else "TR_body"
    tr.quad(mat, ringA[i], ringA[i + 1], ringB[i + 1], ringB[i])
box3(tr, "TR_under", (-LC + 0.3, -1.32, ZB - 0.02), (LC - 0.3, 1.32, ZB + 0.02))
# 앞뒤 끝: 운전대 면(살짝 기운 판, 끝 0.35 m 안쪽으로 둥글림)
for sx in (1, -1):
    xe = sx * LC; xi = sx * (LC - 0.35)
    ring_i = [(xi, y, z) for y, z in prof]
    ring_e = [(xe - sx * (0.12 if z > 2.0 else 0.0) - sx * (0.06 * (abs(y) / 1.4) ** 2), y * 0.97, z) for y, z in prof]
    for i in range(len(prof) - 1):
        a, b, c, d = ring_i[i], ring_i[i + 1], ring_e[i + 1], ring_e[i]
        mat = "TR_roof" if min(prof[i][1], prof[i + 1][1]) > 3.0 else "TR_body"
        if sx > 0: tr.quad(mat, a, b, c, d)
        else: tr.quad(mat, a, d, c, b)
    # 앞면: 테두리 점들을 가운데로 부채꼴
    cen = (xe - sx * 0.08, 0.0, (ZB + ZT) / 2)
    for i in range(len(prof) - 1):
        if sx > 0: tr.tri("TR_body", ring_e[i], ring_e[i + 1], cen)
        else: tr.tri("TR_body", ring_e[i + 1], ring_e[i], cen)
    tr.tri("TR_body", ring_e[-1], ring_e[0], cen) if sx > 0 else tr.tri("TR_body", ring_e[0], ring_e[-1], cen)
    fx = xe + sx * 0.012
    def fq(mat, y0_, y1_, z0_, z1_, dx=0.0):
        x = fx + sx * dx - sx * (0.12 if z0_ > 2.0 else 0.0)
        if sx > 0: tr.quad(mat, (x, y0_, z0_), (x, y1_, z0_), (x, y1_, z1_), (x, y0_, z1_))
        else: tr.quad(mat, (x, y1_, z0_), (x, y0_, z0_), (x, y0_, z1_), (x, y1_, z1_))
    fq("TR_glass", -1.15, -0.45, 2.15, 3.0)             # 앞창 셋(가운데 = 관통문 창)
    fq("TR_glass", -0.33, 0.33, 2.15, 3.0)
    fq("TR_glass", 0.45, 1.15, 2.15, 3.0)
    fq("TR_sign", -0.5, 0.5, 3.08, 3.32)                # 행선 표시(흰 빛)
    fq("TR_band", -1.36, 1.36, 1.35, 1.7, dx=0.004)     # 초록 띠가 앞까지
    fq("TR_head", -1.05, -0.75, 1.82, 2.02, dx=0.006)   # 앞등
    fq("TR_head", 0.75, 1.05, 1.82, 2.02, dx=0.006)
    fq("TR_tail", -1.25, -1.08, 1.82, 2.02, dx=0.006)   # 꼬리등(뒤로 갈 때 켬)
    fq("TR_tail", 1.08, 1.25, 1.82, 2.02, dx=0.006)
    fq("TR_door", -0.33, 0.33, ZB + 0.05, 2.12, dx=0.003)   # 관통문 아래
    # 앞 스커트(排障器) + 연결기
    box3(tr, "TR_skirt", (sx * (LC - 0.05) - 0.1, -1.1, 0.25), (sx * (LC - 0.05) + 0.1, 1.1, ZB))
    box3(tr, "TR_under", (sx * LC - 0.3 if sx > 0 else -LC - 0.1, -0.12, 0.72), (sx * LC + 0.1 if sx > 0 else -LC + 0.3, 0.12, 0.92))
# 옆면: 띠·창·문(양쪽, 2도어 = 양 끝 가까이)
band("TR_band", 0, 0, 1.35, 1.7)
band("TR_band", 0, 0, 2.95, 3.02)
for sg in (1, -1):
    y = sg * (1.40 + 0.008)
    def sq(mat, x0, x1, z0, z1, yy=y):
        if sg < 0: tr.quad(mat, (x0, yy, z0), (x1, yy, z0), (x1, yy, z1), (x0, yy, z1))
        else: tr.quad(mat, (x1, yy, z0), (x0, yy, z0), (x0, yy, z1), (x1, yy, z1))
    # 문 둘(1.0 m 폭, 끝에서 2 m 안쪽)
    doors = [-LC + 2.3, LC - 2.3]
    for dc in doors:
        sq("TR_door", dc - 0.55, dc + 0.55, ZB - 0.25, 2.88)
        sq("TR_glass", dc - 0.42, dc - 0.04, 1.95, 2.7, sg * 1.416)
        sq("TR_glass", dc + 0.04, dc + 0.42, 1.95, 2.7, sg * 1.416)
        box3(tr, "TR_frame", (dc - 0.6, -1.36, ZB - 0.27), (dc + 0.6, 1.36, ZB - 0.2))          # 디딤 판
    # 운전석 옆창(앞쪽 끝)
    for sx in (1, -1):
        sq("TR_glass", sx * (LC - 0.95) - 0.35, sx * (LC - 0.95) + 0.35, 2.0, 2.75)
    # 손님창: 문 사이 6장(1.25 m), 위 열림 유리 테두리
    xs_ = np.linspace(doors[0] + 1.25, doors[1] - 1.25, 7)
    for a, b in zip(xs_, xs_[1:]):
        sq("TR_frame", a + 0.06, b - 0.06, 1.88, 2.82)
        sq("TR_glass", a + 0.1, b - 0.1, 1.92, 2.78, sg * 1.416)
# 지붕: 냉방기 둘 + 배기관(디젤) + 환기 덮개
for xc in (-3.5, 3.5):
    box3(tr, "TR_roof", (xc - 1.3, -0.75, ZT - 0.05), (xc + 1.3, 0.75, ZT + 0.32))
for xc in (-6.6, 6.6):
    box3(tr, "TR_frame", (xc - 0.4, -0.25, ZT - 0.05), (xc + 0.4, 0.25, ZT + 0.12))
cyl(tr, "TR_under", (0.8, 0.95, 3.0), (0, 0, 1), 0.06, 0.0, 0.8, n=6)
# 바닥 밑: 엔진·연료 탱크·라디에이터(검은 상자) + 대차 둘(옆틀 + 바퀴 넷)
box3(tr, "TR_under", (-2.5, -0.95, 0.55), (2.5, 0.95, ZB))
box3(tr, "TR_under", (3.2, -1.1, 0.6), (5.0, -0.2, ZB))
box3(tr, "TR_under", (-5.2, 0.2, 0.65), (-3.4, 1.15, ZB))
for bx in (-7.0, 7.0):
    box3(tr, "TR_under", (bx - 1.3, -1.1, 0.35), (bx + 1.3, -0.95, 0.8))
    box3(tr, "TR_under", (bx - 1.3, 0.95, 0.35), (bx + 1.3, 1.1, 0.8))
    box3(tr, "TR_under", (bx - 0.25, -1.0, 0.7), (bx + 0.25, 1.0, 0.95))
    for wx in (bx - 1.05, bx + 1.05):
        for wy in (-0.56, 0.56):
            cyl(tr, "TR_wheel", (wx, wy, 0.43), (0, 1, 0), 0.43, -0.07, 0.07, n=12)
        cyl(tr, "TR_wheel", (wx, 0.0, 0.43), (0, 1, 0), 0.07, -0.6, 0.6, n=6)
write_glb(os.path.join(OUT, "SM_Train_car.glb"), tr, COL)


# ------------------------------------------------------------------ 운행 표
k_sta = int(np.argmin(np.abs(P[:, 0] - R.STATION_STOP_X)))
info = dict(
    note="朝霧線(가상). 설계 좌표 m(x 동, y 북, z 위) — Godot 는 (x, z, -y). make_rail.py 가 만듦.",
    pts=[[round(float(a), 3) for a in p] for p in P[::2]],
    s=[round(float(v), 3) for v in S[::2]],
    car_len=19.8, gap=0.9, cars=2,
    tunnel_x=R.TUNNEL_X, west_end_x=float(P[0, 0]),
    station=dict(s=round(float(S[k_sta]), 2), x=R.STATION_STOP_X, dwell=25.0),
    crossing=dict(s=round(float(S[kx]), 2), at=[float(cX[0]), float(cX[1]), float(cX[2])], arms=ARMS,
                  warn_before=28.0, open_after=4.0),
    # 운행(게임 시간 줄임): 2026 = 두 방향이 번갈아 약 4분마다, 2036 = 약 8분마다. 장면이 부르면(fx train) 바로 지나감
    period={"2026": 240.0, "2036": 480.0},
    speed=dict(line=13.0, station_in=6.0),
)
json.dump(info, open(os.path.join(OUT, "rail.json"), "w"), ensure_ascii=False)
print("rail.json", len(info["pts"]), "점, 길이 %.1f m, 역 s %.1f, 건널목 s %.1f" % (S[-1], S[k_sta], S[kx]))


# ------------------------------------------------------------------ 소리(합성, 44.1 kHz 모노 16비트)
SR = 44100
rng = np.random.default_rng(7)
def save(name, y, peak=0.8):
    y = np.asarray(y, float); y = y / max(np.abs(y).max(), 1e-9) * peak
    with wave.open(os.path.join(OUT, "sfx", name), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((y * 32767).astype("<i2").tobytes())
def lp(x, fc):
    a = math.exp(-2 * math.pi * fc / SR); y = np.empty_like(x); s = 0.0
    for i in range(len(x)): s = (1 - a) * x[i] + a * s; y[i] = s
    return y
def lp_fast(x, fc, n=2):
    # 한 극 저역 n 번(신호가 길어 numpy 로): 지수 이동 평균을 FFT 로
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    H = 1 / (1 + 1j * f / fc) ** n
    return np.fft.irfft(X * H, len(x))
def hp_fast(x, fc):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * (1j * f / fc) / (1 + 1j * f / fc), len(x))
def bp_fast(x, f0, q):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    H = 1 / (1 + 1j * q * (f / f0 - f0 / f))
    return np.fft.irfft(X * H, len(x))

# 1) 디젤 엔진 고리(4초, 이음매 없이): 6기통 4행정 1400 rpm 쯤 → 점화 70 Hz + 반 차수 35 Hz, 배기 거친 숨
T = 4.0; t = np.arange(int(SR * T)) / SR
f_fire = 70.0                                  # 4초에 정수 번(280) → 고리 이음매 없음
ph = 2 * math.pi * f_fire * t
pulse = np.maximum(np.sin(ph), 0) ** 6
eng = pulse + 0.5 * np.maximum(np.sin(ph / 2), 0) ** 4
noise = rng.standard_normal(len(t))
eng = eng * (0.7 + 0.3 * lp_fast(noise, 8) / 0.05 * 0.02)
rumble = lp_fast(eng, 260, 2) + 0.25 * bp_fast(noise, 140, 2) * (0.5 + pulse) + 0.08 * bp_fast(noise, 900, 1.5) * pulse
rumble = hp_fast(rumble, 28)
save("train_diesel_loop.wav", rumble, 0.7)

# 2) 바퀴 덜컹(レール継ぎ目 ガタンゴトン): 대차 둘 × 바퀴 둘이 이음매를 지나는 네 번 + 굴림 소리 바탕, 한 번 = 2.4초
def thump(n, f, d):
    tt = np.arange(n) / SR
    return (np.sin(2 * math.pi * f * tt) * np.exp(-tt / d) + 0.6 * bp_fast(rng.standard_normal(n), f * 3.2, 1.2) * np.exp(-tt / (d * 0.6)))
T = 2.4; n = int(SR * T)
clack = 0.12 * lp_fast(rng.standard_normal(n), 400, 2)              # 굴림
v = 13.0
for k, off in enumerate((0.0, 2.1 / v, 14.0 / v, (14.0 + 2.1) / v)):
    i = int((0.25 + off) * SR); s = thump(int(0.35 * SR), 62 + 8 * (k % 2), 0.06)
    clack[i:i + len(s)] += s[: max(0, min(len(s), n - i))]
save("train_clack.wav", clack, 0.8)

# 3) 건널목 종(電子警報音): 두 음(약 720·880 Hz 대, 맥놀이 섞음)을 번갈아, 1초에 약 2.4번 — 고리 5초
T = 5.0; n = int(SR * T); bell = np.zeros(n)
rate = 2.4; nb = int(T * rate)
for k in range(nb):
    i = int(k / rate * SR); L_ = int(0.40 * SR); tt = np.arange(L_) / SR
    f0 = 720.0 if k % 2 == 0 else 880.0
    tone = sum(a * np.sin(2 * math.pi * f0 * h * tt + 0.3 * h) for h, a in ((1, 1.0), (2.76, 0.35), (5.4, 0.12)))
    env = np.exp(-tt / 0.13) * (1 - np.exp(-tt / 0.002))
    seg = tone * env; e = min(n, i + L_); bell[i:e] += seg[: e - i]
bell = lp_fast(bell, 5000, 1)
save("crossing_bell_loop.wav", bell, 0.75)

# 4) 기적(警笛, 짧게 두 번): 두 음 화음 + 거친 숨
T = 1.6; t = np.arange(int(SR * T)) / SR
env = np.zeros_like(t)
for a, b in ((0.05, 0.55), (0.75, 1.45)):
    m_ = (t >= a) & (t <= b); env[m_] = np.minimum(1, (t[m_] - a) / 0.04) * np.minimum(1, (b - t[m_]) / 0.08)
horn = sum(np.sign(np.sin(2 * math.pi * f * t)) * 0.5 + np.sin(2 * math.pi * f * t) for f in (311.0, 370.0))
horn = lp_fast(horn, 1800, 2) * env + 0.05 * bp_fast(rng.standard_normal(len(t)), 600, 1) * env
save("train_horn.wav", horn, 0.6)

# 5) 브레이크 끽(역에 설 때, 2초)
T = 2.0; t = np.arange(int(SR * T)) / SR
sq = np.sin(2 * math.pi * (2900 + 60 * np.sin(2 * math.pi * 3 * t)) * t) * 0.25 + bp_fast(rng.standard_normal(len(t)), 3000, 6) * 0.6
env = np.minimum(1, t / 0.4) * np.clip((T - t) / 0.6, 0, 1) * (0.6 + 0.4 * np.sin(2 * math.pi * 0.9 * t) ** 2)
save("train_brake.wav", sq * env + 0.3 * lp_fast(rng.standard_normal(len(t)), 300, 2) * env, 0.5)
print("소리 5개 →", os.path.join(OUT, "sfx"))
