"""朝霧線 선로 자리(2026-12-11, 스레드 「마을에 로컬선 기차 넣기」) — 선로 중심선·레일 높이의 단 하나의 원본.

설계 좌표(x 동, y 북, z 위, m). 단선 비전화(디젤 기동차 2량).
- 평면: geo.RAIL_Y(옛 +8.5 선반 + 1.5 m) 를 따르다가 x 200~215 에서 y 111.5 으로 곧게(남口 홀 북벽 109.5·북쪽 집 113.5 사이 한가운데)(역 1면 1선).
- 높이(레일 윗면): x ≤ 160 = 9.0 → 24‰ 내리막 → x ≥ 230 = 7.3(역·터널). 꺾이는 곳은 종곡선(10 m).
  역 2층 자유통로 +12(바닥 밑 11.7)까지 4.4 m → 전차선 없음(디젤). ねずみ穴(X4, 천장 6.5) 위 레일 약 7.95.
- 승강장: 북쪽 1면, 높이 레일 + 0.92, x 240~288, 폭 2.8.
- 건널목(踏切): A안 = 범위 바로 밖 서쪽 x 98(사용자 2026-12-11 "사진처럼").
- carve(G): grade.height_grid 끝에서 선로 띠(중심 ±CUT_W)의 땅을 노반(레일 − 0.55) 높이로 깎음(땅이 높을 때만).
  깎인 옆면은 make_rail 의 콘크리트 옹벽(L형)이 막음.
"""
import math
import numpy as np

X_WEST, X_EAST = 40.0, 335.0          # 선로 그리는 범위(동쪽 300 부터 터널 안)
TUNNEL_X = 300.0                      # 朝霧トンネル 서쪽 입구
Y_STA = 111.5                         # 역 구간 중심선 y
Z_HI, Z_LO = 9.0, 7.3                 # 레일 윗면
X_DOWN0, X_DOWN1 = 160.0, 230.0       # 내리막 구간(24‰)
VC = 10.0                             # 종곡선 반길이
FORM = 0.55                           # 레일 윗면 → 노반 윗면(레일 0.16 + 침목 0.15 + 자갈 0.24)
CUT_W = 3.0                           # 깎는 띠 반폭(노반 반폭 2.6 + 0.4)
PLATFORM = dict(x0=240.0, x1=288.0, off=1.6, w=2.8, h=0.92)   # 중심선에서 북쪽으로 off(가장자리), 폭 w
CROSSING_X = 98.0                     # 건널목 A안
STATION_STOP_X = 262.0                # 2량(40 m) 가운데가 서는 자리


def _smooth(t):
    t = np.clip(t, 0.0, 1.0); return t * t * (3 - 2 * t)


def y_of(x):
    from geo import RAIL_Y
    x = np.atleast_1d(np.asarray(x, float))
    ry = np.array([RAIL_Y(float(min(v, 306.0))) for v in x])
    t = _smooth((x - 200.0) / 15.0)
    return (1 - t) * ry + t * Y_STA


def z_of(x):
    """레일 윗면 높이(종곡선 포함)."""
    x = np.atleast_1d(np.asarray(x, float))
    g = (Z_HI - Z_LO) / (X_DOWN1 - X_DOWN0)
    lin = np.clip(Z_HI - (x - X_DOWN0) * g, Z_LO, Z_HI)
    # 종곡선: 꺾이는 두 곳 ±VC 를 2차식으로
    out = lin.copy()
    for xc, s in ((X_DOWN0, -1), (X_DOWN1, 1)):
        d = x - xc; m = np.abs(d) < VC
        # 접선 두 개(0, -g)를 잇는 2차: z = zc + a(d+VC)^2 형태
        zc = Z_HI if s < 0 else Z_LO
        if s < 0:   # 수평 → 내리막
            out[m] = zc - g * (d[m] + VC) ** 2 / (4 * VC)
        else:       # 내리막 → 수평
            out[m] = zc + g * (VC - d[m]) ** 2 / (4 * VC)
    return out


def line(step=1.0):
    """중심선 점 (N,3) 과 누적 길이 s."""
    xs = np.arange(X_WEST, X_EAST + 1e-6, step)
    P = np.stack([xs, y_of(xs), z_of(xs)], 1)
    s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1))])
    return P, s


def cut_w(x, side):
    """깎는 띠 반폭(side +1 = 북쪽/왼쪽, −1 = 남쪽). 북쪽 집(P035·P045, 남벽 y 113.5, x 228~236)은 벽을 붙여 1.9,
    승강장(x 240~288)은 승강장 뒤(중심 + 4.6)까지."""
    x = np.asarray(x, float); w = np.full(x.shape, CUT_W)
    if side > 0:
        w = np.where((x > 224) & (x < 239.5), 1.9, w)
        w = np.where((x >= 239.5) & (x <= PLATFORM["x1"] + 0.5), PLATFORM["off"] + PLATFORM["w"] + 0.2, w)
    return w


def carve(G):
    """선로 띠 땅을 노반 높이까지 깎음(높을 때만). 터널 동쪽(x > 300)은 건드리지 않음."""
    P, _ = line(0.5)
    sl = G.win((X_WEST, float(P[:, 1].min()) - CUT_W - 1), (TUNNEL_X, float(P[:, 1].max()) + CUT_W + 1))
    px, py = G.GX[sl], G.GY[sl]
    k = np.clip(np.round((px - X_WEST) / 0.5).astype(int), 0, len(P) - 1)
    dy = py - P[k, 1]
    zt = P[k, 2] - FORM
    wn, ws = cut_w(P[k, 0], 1), cut_w(P[k, 0], -1)
    m = (dy <= wn) & (dy >= -ws) & (px <= TUNNEL_X) & (G.H[sl] > zt)
    H = G.H[sl]; H[m] = zt[m]
    G.kind[sl][m] = 4
    G.rail_cut = int(m.sum())
