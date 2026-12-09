"""측구(側溝) 모양(make_meshes.py 가 씀). 예전엔 길 위에 납작한 띠 한 장 → U자 측구 본체·뚜껑·그레이팅을 실제 크기로.

일본 동네 측구(JIS A 5372 U形側溝 300 꼴, 실제 제품 치수 기준, 단위 m):
- 본체: 안 폭 w(0.25~0.3), 벽 두께 0.06 → 길 면에는 뚜껑 양옆으로 벽 윗면이 가는 줄로 보임.
- 콘크리트 뚜껑(側溝蓋): 폭 w+0.10, 길이 0.5, 두께 0.06, 길 면보다 1~2 cm 솟음. 이음 틈 1 cm.
  양끝에 손잡이 홈(取手穴) 둘. 10장(5 m)마다 하나는 그레이팅 뚜껑(빗물 들어가는 자리) — 실제 동네가 이렇게 섞음.
- 그레이팅(側溝用グレーチング): 길이 0.995, 폭 w+0.10, 주 막대(ベアリングバー)는 물 흐름에 가로로 30 mm 간격,
  두께 5 mm·높이 25 mm, 가장자리 틀. 밑은 어두운 물길(W_weep)이 비침.
- 계단 옆 물길(階段側溝): 뚜껑 없는 경사 홈. 디딤판을 그 폭만큼 줄이고(make_meshes.stairs), 홈 벽·바닥을 계단 기울기선 따라.
- 집수정(集水桝): 0.5 m 네모 콘크리트 테 + 그레이팅.
재질 칸은 있던 것만: W_ditch_lid(콘크리트), W_grating(쇠), W_ditch_open(홈 바닥), W_weep(어두운 속).
"""
import numpy as np

WALL = 0.06          # 본체 벽 두께
LID_L = 0.5          # 콘크리트 뚜껑 한 장 길이
LID_T = 0.06         # 뚜껑 두께
GAP = 0.01           # 뚜껑 사이 틈
GR_L = 0.995         # 그레이팅 한 장 길이
BAR = 0.04           # 그레이팅 막대 간격(실물 30 mm, 삼각형 아끼려 40)
GR_EVERY = 10        # 콘크리트 뚜껑 몇 장마다 그레이팅 한 장


def _q(m, mat, a, b, c, d, out):
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: a, b, c, d = d, c, b, a
    m.quad(mat, tuple(map(float, a)), tuple(map(float, b)), tuple(map(float, c)), tuple(map(float, d)))


def tbox(m, mat, a, b, w, top, bot, off=0.0, sides=True, ends=True):
    """a→b(3D, 기울기 따라) 상자: 폭 w, 윗면 = 선 높이 + top, 밑 = 선 높이 + bot, 옆으로 off 만큼 비킴(왼쪽 +).
    sides=False → 윗면만, ends=False → 양끝 면 빼고(이어지는 줄·틀 안 막대: 삼각형 아낌)."""
    a = np.asarray(a, float); b = np.asarray(b, float)
    d = b[:2] - a[:2]; L = np.linalg.norm(d)
    if L < 1e-4: return
    t = d / L; n = np.array([-t[1], t[0]])
    ca = a[:2] + n * off; cb = b[:2] + n * off
    P = lambda c, s, z: np.array([c[0] + n[0] * s, c[1] + n[1] * s, z])
    A1, A2 = P(ca, w / 2, a[2] + top), P(ca, -w / 2, a[2] + top)
    B1, B2 = P(cb, w / 2, b[2] + top), P(cb, -w / 2, b[2] + top)
    a1, a2 = P(ca, w / 2, a[2] + bot), P(ca, -w / 2, a[2] + bot)
    b1, b2 = P(cb, w / 2, b[2] + bot), P(cb, -w / 2, b[2] + bot)
    _q(m, mat, A1, A2, B2, B1, (0, 0, 1))
    if not sides: return
    t3 = np.array([t[0], t[1], 0.0]); n3 = np.array([n[0], n[1], 0.0])
    if ends:
        _q(m, mat, a1, a2, A2, A1, -t3)
        _q(m, mat, b1, b2, B2, B1, t3)
    _q(m, mat, a1, b1, B1, A1, n3)
    _q(m, mat, a2, b2, B2, A2, -n3)


def seg_dist(p, a, b):
    d = b - a; t = np.clip(np.dot(p - a, d) / max(np.dot(d, d), 1e-9), 0, 1)
    return float(np.hypot(*(p - (a + d * t))))


def resample(pts, step):
    """꺾은선을 호 길이 step 간격 점으로(3D, z 도 보간). 마지막 토막은 남은 길이."""
    P = np.asarray(pts, float)
    seg = np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)]); L = s[-1]
    if L < 1e-3: return P[:1]
    q = np.arange(0.0, L, step)
    if L - q[-1] > step * 0.3: q = np.append(q, L)
    else: q[-1] = L
    return np.stack([np.interp(q, s, P[:, k]) for k in range(3)], axis=1)


def _lid_concrete(m, a, b, w):
    tbox(m, "W_ditch_lid", a, b, w + 0.10, 0.05, 0.05 - LID_T)     # 끝면은 틈(1 cm) 사이로 보여 둠
    d = b[:2] - a[:2]; L = np.linalg.norm(d); t = d / L
    for f in (0.12, 0.88):                       # 양끝 손잡이 홈(取手穴): 어두운 작은 네모
        c = a + (b - a) * f; h = 0.02
        tbox(m, "W_weep", c - np.r_[t * h, 0], c + np.r_[t * h, 0], 0.06, 0.0505, 0.0, sides=False)


def _grating(m, a, b, w, top=0.05):
    """그레이팅 한 장: 테두리 + 가로 막대 + 밑 어두운 물길."""
    a = np.asarray(a, float); b = np.asarray(b, float)
    W = w + 0.10
    tbox(m, "W_weep", a, b, w, top - 0.03, top - 0.031, sides=False)                  # 밑 물길(어둡게)
    for s in (1, -1):                                                                  # 긴 테두리
        tbox(m, "W_grating", a, b, 0.02, top, top - 0.03, off=s * (W / 2 - 0.01))
    d = b[:2] - a[:2]; L = np.linalg.norm(d); t = np.r_[d / L, 0]
    for e in (a, b):                                                                   # 짧은 테두리
        c = e + (b - a) / L * (0.01 if e is a else -0.01)
        tbox(m, "W_grating", c - t * 0.01, c + t * 0.01, W - 0.04, top, top - 0.03)
    n = int((L - 0.04) / BAR)
    for i in range(1, n + 1):                                                          # 막대(흐름에 가로)
        c = a + (b - a) * (0.02 + i * BAR - BAR / 2) / L
        tbox(m, "W_grating", c - t * 0.0025, c + t * 0.0025, W - 0.04, top - 0.002, top - 0.03, ends=False)


def _on_bridge(c, bridges):
    return any(np.hypot(*(np.asarray(c[:2]) - b[:2])) < r for b, r in bridges)


def ditch(m, pts, w, lid, keep=None, seed=0, bridges=()):
    """길 가장자리·가운데 U자 측구. lid = concrete(콘크리트 뚜껑, 10장마다 그레이팅) / grating(전부 그레이팅).
    keep(x, y) → False 면 그 토막은 안 그림(플레이 범위 밖).
    bridges = [(점, 반경)] 집 현관·차고 진입이 측구를 건너는 자리 → 그 뚜껑은 그레이팅(일본 동네: 乗り入れ部 = 차도용 그레이팅)."""
    bridges = [(np.asarray(b, float), r) for b, r in bridges]
    pitch = GR_L + GAP if lid == "grating" else LID_L + GAP
    Q = resample(pts, pitch)
    if len(Q) < 2: return 0
    S = resample(pts, 2.0)                                         # 본체 벽 윗면(뚜껑 양옆 가는 줄, 1 cm 솟음)
    for k in range(len(S) - 1):
        if keep is not None and not keep(*((S[k][:2] + S[k + 1][:2]) / 2)): continue
        for s in (1, -1):
            tbox(m, "W_ditch_lid", S[k], S[k + 1], WALL, 0.04, 0.02, off=s * (w / 2 + 0.05 + WALL / 2 - 0.01), ends=False)
    cnt = 0
    for k in range(len(Q) - 1):
        a, b = Q[k], Q[k + 1]
        if keep is not None and not keep(*((a[:2] + b[:2]) / 2)): continue
        d = b - a; L = np.linalg.norm(d[:2]); u = d / L
        a2, b2 = a + u * (GAP / 2), b - u * (GAP / 2)                  # 이음 틈
        if lid == "grating" or (k + seed) % GR_EVERY == GR_EVERY - 1 and L > 0.3 or _on_bridge((a + b) / 2, bridges):
            _grating(m, a2, b2, w)
        else:
            _lid_concrete(m, a2, b2, w)
        cnt += 1
    return cnt


def stair_channel(m, pts, w, keep=None, bridges=()):
    """계단 옆 뚜껑 없는 물길: 양쪽 벽(계단 기울기선 위로 0.12) + 바닥. 디딤판은 이 폭만큼 줄여 둠.
    bridges 자리(옆집 현관이 계단 쪽으로 나는 곳)는 홈 위에 그레이팅을 덮음."""
    bridges = [(np.asarray(b, float), r) for b, r in bridges]
    Q = resample(pts, 1.0)
    for k in range(len(Q) - 1):
        a, b = Q[k], Q[k + 1]
        if keep is not None and not keep(*((a[:2] + b[:2]) / 2)): continue
        if _on_bridge((a + b) / 2, bridges):
            _grating(m, a, b, w - 0.10, top=0.13)
        tbox(m, "W_ditch_open", a, b, w, 0.01, -0.05, sides=False)                 # 홈 바닥
        for s in (1, -1):
            tbox(m, "W_ditch_lid", a, b, WALL, 0.13, -0.05, off=s * (w / 2 + WALL / 2), ends=False)


def masu(m, p, top=0.05):
    """집수정(集水桝): 0.5 m 네모 콘크리트 테(폭 0.07) + 그 안 그레이팅."""
    p = np.asarray(p, float); x = np.array([1.0, 0, 0]); y = np.array([0, 1.0, 0])
    for s in (1, -1):
        tbox(m, "W_ditch_lid", p + y * s * 0.215 - x * 0.25, p + y * s * 0.215 + x * 0.25, 0.07, top, -0.6)
        tbox(m, "W_ditch_lid", p + x * s * 0.215 - y * 0.18, p + x * s * 0.215 + y * 0.18, 0.07, top, -0.6)
    _grating(m, p - x * 0.18, p + x * 0.18, 0.26, top=top - 0.005)
