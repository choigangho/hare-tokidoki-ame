"""난간·가드레일 모양(make_meshes.py 가 씀). 상자 대신 둥근 관·물결판을 꺾은선 따라 이음매 없이 쓸어 만든다.

- sweep: 단면(옆 s, 위 u)을 꺾은선 따라 쓸기. 단면 틀 = 수평 이음 법선(miter, 최대 2배) + 연직 위 → 비탈에서도 판이 서 있음.
  정점을 공유하는 격자(Mesh.grid)라 둥근 관은 매끈한 음영.
- 기둥은 '호 길이' 간격으로 → 점이 촘촘한 휜 벽(점 0.5 m 간격)에서도 기둥이 몰리지 않음(예전: 토막마다 양끝 기둥).
- 일본 가드레일(ガードレール Gr-C 꼴): 흰 칠 W 물결판(높이 0.35 m·깊이 8 cm, 윗변 높이 h), 둥근 기둥 φ114 mm 4 m 간격,
  기둥-판 사이 받침(ブラケット), 기둥 둥근 마개, 양끝 袖ビーム(길 반대쪽으로 휘어 들어감), 기둥 3개마다 視線誘導標(주황 반사판).
"""
import numpy as np

GUARD_MIN = 4.0     # 가드레일은 물결판 한 장(4 m)보다 짧으면 안 씀 → 파이프 난간(転落防止柵)으로 바꿈
RAIL_MIN = 1.2      # 그 밖의 난간: 기둥 두 개짜리 한 칸도 안 되는 토막(끝 정리로 깎인 조각)은 안 그림(검수 8번: 0.7~1.1 m 10개)


def length(P):
    P = np.asarray(P, float)
    return float(np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1).sum()) if len(P) > 1 else 0.0


def fit_type(typ, P):
    """난간 종류를 길이에 맞게: 짧은 가드레일 → pipe_galv, 너무 짧은 토막 → None(안 그림). typ 은 'X_' 붙어도 됨."""
    L = length(P); x = typ.startswith("X_"); t = typ[2:] if x else typ
    if L < RAIL_MIN: return None
    if t == "guardrail" and L < GUARD_MIN: t = "pipe_galv"
    return ("X_" + t) if x else t


def _miter(P2):
    """꺾은선 점마다 왼쪽 수평 이음 법선(길이 1/cos, 최대 2)."""
    n = len(P2); N = np.zeros((n, 2))
    T = np.diff(P2, axis=0); L = np.linalg.norm(T, axis=1, keepdims=True); T = T / np.maximum(L, 1e-9)
    NL = np.stack([-T[:, 1], T[:, 0]], 1)
    for i in range(n):
        a = NL[max(i - 1, 0)]; b = NL[min(i, n - 2)]
        m = a + b; m /= (np.linalg.norm(m) or 1.0)
        c = max(float(np.dot(m, b)), 0.5)
        N[i] = m / c
    return N


def dedupe(P, eps=0.02):
    P = np.asarray(P, float); out = [P[0]]
    for p in P[1:]:
        if np.linalg.norm(p[:2] - out[-1][:2]) > eps: out.append(p)
    return np.asarray(out)


def sweep(m, mat, P, prof, closed=True, cap=False):
    """P: (n,3) 꺾은선, prof: (k,2) 단면 점(s = 왼쪽, u = 위). closed = 단면이 닫힌 고리."""
    P = dedupe(P)
    if len(P) < 2: return
    N = _miter(P[:, :2]); prof = np.asarray(prof, float); k = len(prof)
    V = (P[:, None, :2] + N[:, None, :] * prof[None, :, 0:1])
    V = np.concatenate([V, (P[:, None, 2] + prof[None, :, 1])[..., None]], 2).reshape(-1, 3)
    I = []
    kk = k if closed else k - 1
    for i in range(len(P) - 1):
        for j in range(kk):
            a = i * k + j; b = i * k + (j + 1) % k; c = (i + 1) * k + (j + 1) % k; d = (i + 1) * k + j
            I += [a, d, c, a, c, b]
    m.grid(mat, V, np.asarray(I).reshape(-1, 3))
    if cap and closed:                                   # 양끝 마개(부채꼴)
        for i, sgn in ((0, 1), (len(P) - 1, -1)):
            ring = [tuple(V[i * k + j]) for j in range(k)]; c = tuple(np.mean(ring, 0))
            for j in range(k):
                a, b = ring[j], ring[(j + 1) % k]
                m.tri(mat, c, a, b) if sgn > 0 else m.tri(mat, c, b, a)


def circle(r, n=8, cu=0.0):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return np.stack([np.cos(a) * r, np.sin(a) * r + cu], 1)


def cylinder(m, mat, x, y, z0, z1, r, n=10, dome=False):
    """세운 둥근 기둥(옆면 매끈, 위 마개 평평 또는 낮은 돔)."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); cx, cy = np.cos(a) * r, np.sin(a) * r
    V = [(x + cx[j], y + cy[j], z) for z in (z0, z1) for j in range(n)]
    I = [[j, (j + 1) % n, n + (j + 1) % n] for j in range(n)] + [[j, n + (j + 1) % n, n + j] for j in range(n)]
    m.grid(mat, np.asarray(V), np.asarray(I))
    top = (x, y, z1 + (r * 0.6 if dome else 0.0))
    for j in range(n):
        m.tri(mat, (x + cx[j], y + cy[j], z1), (x + cx[(j + 1) % n], y + cy[(j + 1) % n], z1), top)


def stations(P, gap, ends=True):
    """꺾은선 위 호 길이 gap 간격 점(양끝 포함, 고르게 나눔) → [(점 xyz, 왼쪽 수평 법선 xy)]."""
    P = dedupe(P)
    if len(P) < 2: return []
    seg = np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1); s = np.concatenate([[0], np.cumsum(seg)]); L = s[-1]
    n = max(1, int(round(L / gap)))
    out = []
    for t in np.linspace(0, L, n + 1):
        i = min(np.searchsorted(s, t, side="right") - 1, len(seg) - 1)
        f = (t - s[i]) / max(seg[i], 1e-9); p = P[i] + (P[i + 1] - P[i]) * f
        d = (P[i + 1] - P[i])[:2] / max(seg[i], 1e-9)
        out.append((p, np.array([-d[1], d[0]])))
    return out if ends else out[1:-1]


def runs(P, keep):
    """keep(점별 bool) 가 참인 이어진 토막들로 나눔(플레이 범위 밖 자르기)."""
    P = np.asarray(P, float); out, cur = [], []
    for p, k in zip(P, keep):
        if k: cur.append(p)
        elif cur:
            if len(cur) > 1: out.append(np.asarray(cur))
            cur = []
    if len(cur) > 1: out.append(np.asarray(cur))
    return out


# ------------------------------------------------------------------ 파이프 난간(転落防止柵·手すり)
def pipe_rail(m, mat, P, h=1.1, gap=2.0, r=0.03):
    """기둥(호 길이 gap 간격, 둥근 마개·바닥판) + 가로 관 2줄(h/2, h). 관은 이음매 없이 꺾은선 따라."""
    P = np.asarray(P, float)
    sweep(m, mat, P + [0, 0, h], circle(r, 8), cap=True)
    sweep(m, mat, P + [0, 0, h * 0.5], circle(r * 0.85, 8), cap=True)
    for p, _ in stations(P, gap):
        cylinder(m, mat, p[0], p[1], p[2] - 0.05, p[2] + h + r, r * 1.15, 8, dome=True)
        cylinder(m, mat, p[0], p[1], p[2], p[2] + 0.012, r * 2.6, 8)          # 바닥 고정판


# ------------------------------------------------------------------ 가드레일
def _wbeam(depth=0.083, H=0.35, t=0.006, k=17):
    """W 물결판 단면(닫힌 얇은 고리): s = 길 쪽(+) 돌출, u = 판 아래에서 위로. 위아래 끝은 살짝 접힌 테."""
    u = np.linspace(0, H, k)
    s = depth * (0.5 - 0.5 * np.cos(4 * np.pi * u / H)) * 0.92 + depth * 0.08    # 산 두 개, 가운데 골
    s[0] = s[-1] = depth * 0.22                                                    # 위아래 테(길 쪽으로 접힘)
    front = np.stack([s, u], 1); back = np.stack([s - t, u], 1)[::-1]
    return np.concatenate([front, back])


def guardrail(m, mat, P, road, h=0.8, gap=4.0, setback=0.3, mat_ref=None):
    """P: 난간 바닥 선(n,3). road: 길 쪽 부호(+1 = 꺾은선 왼쪽). 기둥은 선에서 길 쪽으로 setback, 판은 기둥 앞(길 쪽)."""
    P = dedupe(P)
    if len(P) < 2: return
    N = _miter(P[:, :2]) * road
    post = P.copy(); post[:, :2] += N * setback
    beam_off = 0.057 + 0.07                                   # 기둥 반지름 + 받침
    B = post.copy(); B[:, :2] += N * beam_off
    # 양끝 袖ビーム: 0.45 m 더 나가며 길 반대쪽으로 18 cm 휘어 들어감
    def flare(i, j):
        d = B[i, :2] - B[j, :2]; d /= (np.linalg.norm(d) or 1); nn = N[i] / (np.linalg.norm(N[i]) or 1)
        return [np.r_[B[i, :2] + d * a - nn * b, B[i, 2]] for a, b in ((0.18, 0.02), (0.33, 0.07), (0.45, 0.16))]
    Bx = np.asarray(flare(0, 1)[::-1] + list(B) + flare(-1, -2))
    # 판 단면은 길 쪽이 +s → 꺾은선 왼쪽이 +s 이므로 road 가 -1 이면 s 뒤집기
    prof = _wbeam(); prof[:, 0] *= road
    sweep(m, mat, Bx + [0, 0, h - 0.35], prof, closed=True)
    for idx, (p, nl) in enumerate(stations(post, gap)):
        cylinder(m, mat, p[0], p[1], p[2] - 0.1, p[2] + h - 0.03, 0.057, 12, dome=True)
        nn = nl * road; zc = p[2] + h - 0.175
        c0 = p[:2] + nn * 0.05; c1 = p[:2] + nn * beam_off
        _bar(m, mat, c0, c1, 0.07, zc + 0.08, zc - 0.08)    # 받침(ブラケット)
        if mat_ref and idx % 3 == 1:                         # 視線誘導標: 기둥 위 주황 반사판(길 쪽)
            q = p[:2] + nn * 0.06
            t = np.array([-nn[1], nn[0]])
            _bar(m, mat, p[:2], q, 0.02, p[2] + h + 0.02, p[2] + h - 0.04)
            _bar(m, mat_ref, q - t * 0.05 + nn * 0.0, q + t * 0.05, 0.012, p[2] + h + 0.07, p[2] + h - 0.03, along=False)


def _bar(m, mat, a, b, w, z1, z0, along=True):
    """a→b 수평 상자(폭 w). along=False 면 a→b 가 판의 가로(두께 w 는 그 수직)."""
    a = np.asarray(a, float); b = np.asarray(b, float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-4: return
    t = d / L; n = np.array([-t[1], t[0]]) * w / 2
    C = [a + n, b + n, b - n, a - n]
    T = [(c[0], c[1], z1) for c in C]; Bo = [(c[0], c[1], z0) for c in C]
    m.quad(mat, *T)                                       # 위
    m.quad(mat, Bo[3], Bo[2], Bo[1], Bo[0])               # 아래
    for i in range(4):
        j = (i + 1) % 4
        m.quad(mat, Bo[i], Bo[j], T[j], T[i])
