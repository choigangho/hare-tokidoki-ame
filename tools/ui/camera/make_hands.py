#!/usr/bin/env python3
"""필름 카메라를 쥔 두 손·팔·소매(1인칭) — FilmCamera.gd 가 카메라 모델 옆에 붙임. UI_v10.md 4-1.

손가락이 있는 손을 거리장(SDF: 뼈마디 캡슐을 부드럽게 합침) → 표면 그물(surface nets)로 만듦. 블렌더 없이 numpy 만.
손가락은 납작한 타원 단면·마디 사이 잘록·손등 쪽 마디뼈 혹·손끝 바닥 살·손톱 판(둥근 상자), 격자 1.3mm(좁은 띠로 잼).
결정적(같은 코드 → 같은 파일). 뼈대 애니메이션 없음 — 움직이는 건 따로 낸 부품을 코드가 돌림:

  SM_Hand_R        오른손(손바닥 + 가운데·약지·새끼, 몸통 오른쪽 끝을 감싸 앞면을 쥠) + 손목·아래팔(소매 속까지)
  SM_Hand_R_Index  오른 검지(셔터 단추 위)          원점 = 검지 뿌리 마디(MCP) — 누름 = 원점 기준 조금 굽힘
  SM_Hand_R_Thumb  오른 엄지(뒤판, 감기 레버 쪽)    원점 = 엄지 뿌리(CMC) — 레버 끝을 바라보게 돌림
  SM_Hand_L        왼손(손바닥으로 렌즈 밑을 받치고 손가락은 오른쪽 옆을, 엄지는 왼쪽 옆을 감쌈 — 초점 링) + 아래팔
  SM_Sleeve_R/L    소매(주름 조금) — 색은 코드가 정함(교복 셔츠 흰색 / 2036 코트 검정)

좌표 = FilmCamera 의 카메라 공간(m): x 오른쪽, y 위, z 뒤(눈 쪽), 렌즈는 -z. 카메라 몸통 바닥 가운데가 원점(make_camera.py 와 같은 치수).
glTF 축이 Godot 와 같아 그대로 씀. 피부색은 정점 색(손톱·마디 붉은 기), 재질은 코드가 덮어씀.

    python3 tools/ui/camera/make_hands.py [출력 폴더=game/assets/camera] [--sheet out.png]
"""
import os, sys, json, struct, math
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
args = [a for a in sys.argv[1:] if not a.startswith("--")]
OUT = args[0] if args else os.path.join(ROOT, "game", "assets", "camera")
SHEET = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else None

# ── 카메라 치수(make_camera.py, 카메라 공간으로 옮김: model (x, y, z) → (-x, z, y)) ──
ZT = 0.062
BW, BD = 0.142, 0.034
LENS_Y, LENS_R, LENS_Z1 = 0.034, 0.031, -0.075


def C(x, y, z):
    return np.array([-x, z, y])


HUB = C(-0.047, 0.002, ZT + 0.0064 + 0.0035)      # 셔터 단추 윗면
LEVER_TIP = C(-0.047 + 0.045 * math.cos(math.radians(18)), 0.002 + 0.045 * math.sin(math.radians(18)), ZT + 0.004)

THUMB_REST = np.array([0.040, 0.054, 0.027])     # 뒤판(z = 0.017) + 엄지 두께
SKIN = np.array([0.80, 0.62, 0.52])
SKIN_DARK = np.array([0.74, 0.52, 0.45])        # 마디·손끝 붉은 기
NAIL = np.array([0.86, 0.64, 0.60])           # 손톱(분홍 기)
NAIL_TIP = np.array([0.95, 0.90, 0.86])       # 손톱 끝 흰 테·반달
CREASE = np.array([0.60, 0.42, 0.37])          # 마디 주름 줄


# ───────────────────────── 거리장 도구 ─────────────────────────
def seg_dist(P, a, b, ra, rb):
    """캡슐(반지름이 a→b 로 바뀜). P: (N,3)."""
    ab = b - a
    t = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-12), 0.0, 1.0)
    q = a + t[:, None] * ab
    return np.linalg.norm(P - q, axis=1) - (ra + (rb - ra) * t)


def ell_dist(P, c, axes, radii):
    """회전된 타원체(대략 거리). axes: 3×3 행 = 축 방향."""
    L = (P - c) @ axes.T / radii
    k = np.linalg.norm(L, axis=1)
    return (k - 1.0) * radii.min()


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def norm(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


# ───────────────────────── 손가락 IK(평면 세 마디) ─────────────────────────
def finger_chain(base, tip, bulge, lens, ratio=(1.0, 1.15, 0.8), lift=0.0):
    """뿌리 base → 손끝 target 에 닿게 세 마디를 같은 평면에서 굽힘. bulge = 손등 쪽(굽은 바깥).
    lens = 마디 길이. ratio = 마디마다 굽힘 비율. 돌려줌: 마디 점 4개."""
    chord = tip - base
    D = np.linalg.norm(chord)
    u = chord / D
    bv = bulge - (bulge @ u) * u
    bv = norm(bv)
    total = sum(lens)
    if D >= total * 0.999:
        pts = [base + u * sum(lens[:i]) for i in range(4)]
        return np.array(pts)

    def solve(s):
        ang = 0.0
        p = np.zeros(2)
        out = [p.copy()]
        for L, r in zip(lens, ratio):
            ang += s * r
            p = p + L * np.array([math.cos(ang), math.sin(ang)])
            out.append(p.copy())
        return np.array(out)

    lo, hi = 0.0, 2.2
    for _ in range(60):
        mid = (lo + hi) / 2
        q = solve(mid)
        if np.linalg.norm(q[-1]) > D: lo = mid
        else: hi = mid
    q = solve((lo + hi) / 2)
    # 평면 좌표(시작 방향 x, 굽는 쪽 y) → 끝이 chord 방향에 오도록 돌림(굽는 쪽 = -bulge)
    end = q[-1]
    a = math.atan2(end[1], end[0])
    R = np.array([[math.cos(-a), -math.sin(-a)], [math.sin(-a), math.cos(-a)]])
    q = q @ R.T
    pts = [base + u * p[0] - bv * p[1] for p in q]
    return np.array(pts)


class Hand:
    """뼈 캡슐 목록 → 거리장. 색 칠 정보(손톱 자리·마디)도 같이 모음."""

    def __init__(s):
        s.caps = []      # (a, b, ra, rb, k)
        s.ells = []
        s.nails = []     # (중심, 손등 방향, 손가락 방향, 옆 방향, 반 크기)
        s.knuck = []     # (마디 점, 손등 방향, 손가락 방향, 반지름)
        s.boxes = []
        s.cut = None     # (점, 법선) — 이 평면 바깥(법선 쪽)은 자름(소매 속 끝)

    def cap(s, a, b, ra, rb=None, k=0.006):
        s.caps.append((np.asarray(a, float), np.asarray(b, float), ra, ra if rb is None else rb, k))

    def box(s, c, ax, half, rr, k=0.0006):
        """둥근 상자(손톱 판). ax: 3×3 행 = (손가락 방향, 옆, 손등)."""
        s.boxes.append((np.asarray(c, float), np.asarray(ax, float), np.asarray(half, float), rr, k))

    def finger(s, base, tip, bulge, lens, radii, k=0.0022, nail=True):
        """마디 셋. 단면은 납작한 타원(옆으로 넓음), 마디 사이는 잘록, 손등 쪽 마디뼈 혹, 손끝 바닥 살, 손톱 판."""
        pts = finger_chain(np.asarray(base, float), np.asarray(tip, float), np.asarray(bulge, float), lens)
        bulge = np.asarray(bulge, float)
        for i in range(3):
            a = pts[i]
            r0, r1 = radii[i], radii[i + 1]
            d = norm(pts[i + 1] - a)
            up = norm(bulge - (bulge @ d) * d)
            sd = np.cross(d, up)
            b = pts[i + 1] if i < 2 else pts[3] - d * r1 * 0.55
            m = a + (b - a) * (0.5 if i < 2 else 0.4)
            rm = min(r0, r1) * (0.86 if i < 2 else 0.94)          # 마디 사이 잘록
            w, e = 0.24, 0.80                                     # 옆으로 벌린 두 캡슐 = 납작 타원
            for sg in (-1.0, 1.0):
                s.cap(a + sd * sg * w * r0, m + sd * sg * w * rm, r0 * e, rm * e, k * 0.6)
                s.cap(m + sd * sg * w * rm, b + sd * sg * w * r1, rm * e, r1 * e, k * 0.6)
            if i > 0:                                             # 손등 쪽 마디(PIP·DIP) 혹
                s.cap(a + up * r0 * 0.30 - d * r0 * 0.15, a + up * r0 * 0.30 + d * r0 * 0.15, r0 * 0.70, r0 * 0.66, 0.0016)
            s.knuck.append((a, up, d, r0))
            if i == 2:
                # 손끝 바닥 살(지문 쪽 볼록)
                s.cap(a + d * lens[2] * 0.35 - up * r1 * 0.22, b - up * r1 * 0.18, r1 * 0.78, r1 * 0.82, 0.002)
                if nail:
                    L = np.linalg.norm(b - a) + r1 * 0.55
                    top = r1 * e                                  # 손등 쪽 겉면 높이
                    c = a + d * L * 0.66 + up * (top - 0.0002)
                    half = (L * 0.27, r1 * 0.60, 0.0008)
                    s.box(c, np.array([d, sd, up]), half, 0.0007, k=0.0009)
                    s.nails.append((c, up, d, sd, half))
        return pts

    def sdf(s, P):
        d = np.full(len(P), 1e3)
        for a, b, ra, rb, k in s.caps:
            d = smin(d, seg_dist(P, a, b, ra, rb), k)
        for c, ax, rr, k in s.ells:
            d = smin(d, ell_dist(P, c, ax, rr), k)
        for c, ax, half, rr, k in s.boxes:
            q = np.abs((P - c) @ ax.T) - (half - rr)
            bd = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - rr
            d = smin(d, bd, k)
        if s.cut is not None:
            p0, n = s.cut
            d = np.maximum(d, (P - p0) @ n)
        return d

    def color(s, P, N):
        col = np.tile(SKIN, (len(P), 1))
        for q, up, d, r in s.knuck:
            rel = P - q
            along = rel @ d
            dors = rel @ up
            # 마디 둘레 붉은 기(넓게) + 손등 쪽 주름 줄 두세 개(좁게)
            w = np.clip(1.0 - np.linalg.norm(rel, axis=1) / (r * 1.4), 0, 1) ** 2
            col = col * (1 - 0.45 * w[:, None]) + SKIN_DARK * 0.45 * w[:, None]
            rad = np.linalg.norm(rel - np.outer(along, d), axis=1)
            band = (np.abs(along) < r * 0.55) & (dors > r * 0.2) & (rad < r * 1.35)
            wr = 0.5 + 0.5 * np.cos(along / (r * 0.55) * math.pi * 2.5)
            ww = np.where(band, wr * np.clip((dors - r * 0.2) / (r * 0.4), 0, 1), 0) * 0.35
            col = col * (1 - ww[:, None]) + CREASE * ww[:, None]
        for c, up, d, sd, half in s.nails:
            rel = P - c
            a = rel @ d; b = rel @ sd; h = rel @ up
            inside = ((np.abs(a) / half[0]) ** 3 + (np.abs(b) / half[1]) ** 3 < 1.0) & (h > -0.0012) & (h < 0.0025) & (N @ up > 0.2)
            t = (a / half[0] + 1) / 2                          # 0 = 뿌리(큐티클), 1 = 끝
            nc = NAIL * (1 - 0.25 * np.clip(1 - t * 6, 0, 1))[:, None] * 1.0
            nc = nc + (NAIL_TIP - nc) * (np.clip((t - 0.88) / 0.08, 0, 1) * 0.8)[:, None]   # 끝 흰 테
            # 반달(뿌리 쪽 희게)
            lun = np.clip(1 - np.hypot((t - 0.05) / 0.15, b / half[1] * 1.3), 0, 1) * 0.35
            nc = nc + (NAIL_TIP - nc) * lun[:, None]
            col[inside] = nc[inside]
            # 큐티클·옆 고랑(손톱 둘레 살짝 진하게)
            ring = (~inside) & (np.abs(a) < half[0] * 1.25) & (np.abs(b) < half[1] * 1.25) & (h > -0.0015) & (h < 0.0025) & (N @ up > 0.1)
            col[ring] = col[ring] * 0.88 + SKIN_DARK * 0.12
        return col


# ───────────────────────── 표면 그물(surface nets) ─────────────────────────
def surface_nets(f, lo, hi, h):
    nx, ny, nz = [int(math.ceil((hi[i] - lo[i]) / h)) + 1 for i in range(3)]
    xs = lo[0] + np.arange(nx) * h
    ys = lo[1] + np.arange(ny) * h
    zs = lo[2] + np.arange(nz) * h
    # 거친 격자(4칸마다)로 먼저 재고, 겉면 가까운 점만 촘촘히 잼(좁은 띠)
    c = 4
    cx, cy, cz = (np.arange(0, n + c - 1, c).clip(max=n - 1) for n in (nx, ny, nz))
    Gc = np.stack(np.meshgrid(xs[cx], ys[cy], zs[cz], indexing="ij"), -1).reshape(-1, 3)
    Fc = np.concatenate([f(Gc[i:i + 400000]) for i in range(0, len(Gc), 400000)]).reshape(len(cx), len(cy), len(cz))
    ix, iy, iz = (np.minimum(np.round(np.arange(n) / c).astype(int), m - 1) for n, m in ((nx, len(cx)), (ny, len(cy)), (nz, len(cz))))
    F = Fc[ix[:, None, None], iy[None, :, None], iz[None, None, :]].astype(np.float64)
    near = np.argwhere(np.abs(F) < c * h * 2.5)
    for i in range(0, len(near), 400000):
        q = near[i:i + 400000]
        F[q[:, 0], q[:, 1], q[:, 2]] = f(np.stack([xs[q[:, 0]], ys[q[:, 1]], zs[q[:, 2]]], 1))
    inside = F < 0
    # 칸(cell)마다 모서리 12개 중 부호 바뀌는 곳의 0 점 평균
    c = [(0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
    edges = [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)]
    V = [F[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k] for i, j, k in c]
    acc = np.zeros((nx - 1, ny - 1, nz - 1, 3))
    cnt = np.zeros((nx - 1, ny - 1, nz - 1))
    for a, b in edges:
        va, vb = V[a], V[b]
        m = (va < 0) != (vb < 0)
        t = np.where(m, va / np.where(m, va - vb, 1.0), 0.0)
        pa = np.array(c[a], float); pb = np.array(c[b], float)
        p = pa + t[..., None] * (pb - pa)
        acc += np.where(m[..., None], p, 0.0)
        cnt += m
    has = cnt > 0
    vid = -np.ones(has.shape, np.int64)
    vid[has] = np.arange(has.sum())
    I, J, K = np.nonzero(has)
    loc = acc[has] / cnt[has][:, None]
    P = lo + (np.stack([I, J, K], 1) + loc) * h
    quads = []
    # x 방향 모서리 (i,j,k)-(i+1,j,k): 둘레 칸 (i, j-1..j, k-1..k)
    for ax in range(3):
        a = inside[:-1, :, :] if ax == 0 else inside[:, :-1, :] if ax == 1 else inside[:, :, :-1]
        b = inside[1:, :, :] if ax == 0 else inside[:, 1:, :] if ax == 1 else inside[:, :, 1:]
        m = a != b
        idx = np.argwhere(m)
        flip = a[m]
        o1, o2 = [(1, 2), (2, 0), (0, 1)][ax]
        ok = (idx[:, o1] >= 1) & (idx[:, o2] >= 1) & (idx[:, o1] < [nx, ny, nz][o1] - 1) & (idx[:, o2] < [nx, ny, nz][o2] - 1)
        idx = idx[ok]; flip = flip[ok]
        def cell(d1, d2):
            q = idx.copy()
            q[:, o1] -= d1; q[:, o2] -= d2
            return vid[q[:, 0], q[:, 1], q[:, 2]]
        v00, v10, v11, v01 = cell(1, 1), cell(0, 1), cell(0, 0), cell(1, 0)
        Q = np.stack([v00, v10, v11, v01], 1)
        Q[flip] = Q[flip][:, ::-1]
        quads.append(Q)
    Q = np.concatenate(quads)
    Q = Q[(Q >= 0).all(1)]
    T = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
    return P, T


def smooth(P, T, f, it=2):
    """라플라스 2번 + 표면으로 다시 붙이기(거리장 기울기)."""
    n = len(P)
    for _ in range(it):
        S = np.zeros_like(P); cnt = np.zeros(n)
        for a, b in ((0, 1), (1, 2), (2, 0)):
            np.add.at(S, T[:, a], P[T[:, b]]); np.add.at(cnt, T[:, a], 1)
            np.add.at(S, T[:, b], P[T[:, a]]); np.add.at(cnt, T[:, b], 1)
        P = 0.5 * P + 0.5 * S / np.maximum(cnt, 1)[:, None]
        d = f(P)
        g = grad(f, P)
        P = P - d[:, None] * g
    return P


def grad(f, P, e=0.0004):
    g = np.stack([f(P + [e, 0, 0]) - f(P - [e, 0, 0]), f(P + [0, e, 0]) - f(P - [0, e, 0]), f(P + [0, 0, e]) - f(P - [0, 0, e])], 1)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


def build(hand_or_f, lo, hi, h, origin=np.zeros(3), colorer=None):
    f = hand_or_f.sdf if isinstance(hand_or_f, Hand) else hand_or_f
    P, T = surface_nets(f, np.asarray(lo, float), np.asarray(hi, float), h)
    P = smooth(P, T, f)
    N = grad(f, P)
    col = (hand_or_f.color(P, N) if isinstance(hand_or_f, Hand) else colorer(P, N)) if (isinstance(hand_or_f, Hand) or colorer) else np.ones((len(P), 3))
    return dict(P=(P - origin).astype(np.float32), N=N.astype(np.float32), C=col.astype(np.float32), T=T.astype(np.uint32))


# ───────────────────────── glb ─────────────────────────
def write_glb(path, m, name, rough=0.6):
    P, N, Cc, T = m["P"], m["N"], m["C"], m["T"]
    # glTF 앞면 = 반시계. 표면 그물 방향을 법선과 맞춤
    t = T.reshape(-1, 3)
    fn = np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]])
    if (np.einsum("ij,ij->i", fn, N[t[:, 0]]) < 0).mean() > 0.5:
        t = t[:, ::-1]
    idx = np.ascontiguousarray(t).astype(np.uint32).ravel()
    C4 = np.concatenate([Cc, np.ones((len(Cc), 1), np.float32)], 1)
    blobs, views, accs = [], [], []
    off = 0
    for data, target in ((P.tobytes(), 34962), (N.tobytes(), 34962), (C4.astype(np.float32).tobytes(), 34962), (idx.tobytes(), 34963)):
        pad = (-len(data)) % 4
        blobs.append(data + b"\0" * pad)
        views.append(dict(buffer=0, byteOffset=off, byteLength=len(data), target=target))
        off += len(data) + pad
    accs = [dict(bufferView=0, componentType=5126, count=len(P), type="VEC3", min=P.min(0).tolist(), max=P.max(0).tolist()),
            dict(bufferView=1, componentType=5126, count=len(P), type="VEC3"),
            dict(bufferView=2, componentType=5126, count=len(P), type="VEC4"),
            dict(bufferView=3, componentType=5125, count=len(idx), type="SCALAR")]
    gj = dict(asset=dict(version="2.0", generator="hare-tokidoki-ame tools/ui/camera/make_hands.py"), scene=0,
              scenes=[dict(nodes=[0])], nodes=[dict(name=name, mesh=0)],
              meshes=[dict(name=name, primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), indices=3, material=0)])],
              materials=[dict(name="M_" + name, pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0.0, roughnessFactor=rough))],
              accessors=accs, bufferViews=views, buffers=[dict(byteLength=off)])
    js = json.dumps(gj).encode(); js += b" " * ((-len(js)) % 4)
    bin_ = b"".join(blobs)
    with open(path, "wb") as fo:
        fo.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
        fo.write(struct.pack("<II", len(js), 0x4E4F534A)); fo.write(js)
        fo.write(struct.pack("<II", len(bin_), 0x004E4942)); fo.write(bin_)
    print(f"wrote {os.path.relpath(path, ROOT)}  verts {len(P)}  tris {len(idx) // 3}")


# ───────────────────────── 손 자세 ─────────────────────────
FL = dict(index=(0.040, 0.025, 0.019), middle=(0.044, 0.028, 0.020), ring=(0.041, 0.026, 0.019), little=(0.033, 0.019, 0.017))
FR = dict(index=(0.0072, 0.0064, 0.0056, 0.0050), middle=(0.0074, 0.0066, 0.0058, 0.0052),
          ring=(0.0070, 0.0062, 0.0054, 0.0048), little=(0.0062, 0.0055, 0.0048, 0.0043))
TL = (0.040, 0.032, 0.027)
TR = (0.0102, 0.0080, 0.0068, 0.0060)
H = 0.0013          # 손 격자(m) — 손톱·마디가 보이게 촘촘히(좁은 띠로 잼)


def palm(hd, wrist, mcps, cmc, back, side, w_wrist=0.021, r_meta=0.0092):
    """손바닥: 손목 쪽 → 손가락 뿌리마다 손허리뼈 캡슐 + 손목 덩어리 + 엄지 두덩."""
    wrist = np.asarray(wrist, float)
    for i, m in enumerate(mcps):
        f = (i - 1.5) / 1.5
        a = wrist + side * f * w_wrist * 0.55 + back * 0.002
        hd.cap(a, m, r_meta + 0.001, r_meta, k=0.011)
    hd.cap(wrist - side * 0.008, wrist + side * 0.010, 0.017, 0.016, k=0.010)       # 손목
    mid = (np.asarray(mcps[0]) + np.asarray(mcps[1])) / 2
    th = wrist + (mid - wrist) * 0.35 + side * 0.022 - back * 0.004                  # 엄지 두덩
    hd.cap(np.asarray(cmc, float), th, 0.0125, 0.012, k=0.012)


def forearm(hd, wrist, elbow, r0=0.0205, r1=0.034, cut_at=0.16):
    wrist = np.asarray(wrist, float); elbow = np.asarray(elbow, float)
    d = norm(elbow - wrist)
    hd.cap(wrist, wrist + d * 0.05, 0.0175, 0.0205, k=0.012)
    hd.cap(wrist + d * 0.05, elbow, r0, r1, k=0.012)
    hd.cut = (wrist + d * cut_at, d)


def sleeve_sdf(wrist, elbow, start=0.075, r0=0.036, r1=0.050, folds=0.0024):
    wrist = np.asarray(wrist, float); elbow = np.asarray(elbow, float)
    d = norm(elbow - wrist)
    a = wrist + d * start
    b = elbow + d * 0.03
    L = np.linalg.norm(b - a)
    u = norm(np.cross(d, [0.3, 1, 0.2])); v = np.cross(d, u)

    def f(P):
        rel = P - a
        t = rel @ d
        tt = np.clip(t / L, 0, 1)
        q = rel - np.outer(t, d)
        ang = np.arctan2(q @ v, q @ u)
        # 주름: 소매 끝 쪽 둥근 고리 몇 개 + 비스듬한 접힘
        wob = folds * (np.sin(t * 190.0 + ang * 2.0) * np.exp(-tt * 2.0) + 0.6 * np.sin(ang * 3.0 + t * 60.0))
        r = r0 + (r1 - r0) * tt + wob
        dd = np.linalg.norm(q, axis=1) - r
        cap0 = -t                    # 소매 끝(손목 쪽) 평평
        cap1 = t - L
        return np.maximum(dd, np.maximum(cap0, cap1)) - 0.0
    return f, a, b


def right_hand():
    hd = Hand()
    wrist = np.array([0.098, -0.040, 0.034])
    elbow = np.array([0.175, -0.265, 0.205])
    side = norm([0.0, -0.25, 1.0])          # 엄지 쪽(뒤)
    back = norm([1.0, 0.0, 0.1])            # 손등 쪽(카메라 밖)
    mcps = [np.array([0.092, 0.045, -0.012]), np.array([0.085, 0.036, -0.020]),
            np.array([0.086, 0.022, -0.022]), np.array([0.087, 0.009, -0.018])]
    cmc = np.array([0.094, -0.016, 0.040])
    palm(hd, wrist, mcps, cmc, back, side)
    bulge = norm([1.0, 0.0, -0.9])
    hd.finger(mcps[1], [0.046, 0.041, -0.0255], bulge, FL["middle"], FR["middle"])
    hd.finger(mcps[2], [0.048, 0.025, -0.0252], bulge, FL["ring"], FR["ring"])
    hd.finger(mcps[3], [0.055, 0.009, -0.0248], bulge, FL["little"], FR["little"])
    forearm(hd, wrist, elbow)
    # 검지(따로): 뿌리 = mcps[0], 끝 = 셔터 단추 위
    ix = Hand()
    ix.finger(mcps[0], HUB + np.array([0.005, 0.004, 0.0]), norm([0.35, 0.45, -1.0]), FL["index"], FR["index"])
    ix.cap(mcps[0] - norm(mcps[0] - wrist) * 0.012, mcps[0], 0.0082, 0.0080, k=0.005)   # 뿌리 마디 덮개(손바닥과 겹침)
    # 엄지(따로): 뿌리 = cmc, 쉴 때 끝 = 뒤판 오른쪽 위(레버 밑). 감을 땐 코드가 레버 끝 쪽으로 돌림
    th = Hand()
    tip = THUMB_REST
    th.finger(cmc, tip, norm([0.6, 0.2, 1.0]), TL, TR, k=0.003)
    return hd, ix, th, wrist, elbow, mcps[0], cmc, tip


def left_hand():
    hd = Hand()
    wrist = np.array([-0.040, -0.040, 0.026])
    elbow = np.array([-0.140, -0.270, 0.205])
    side = norm([-1.0, 0.1, 0.0])           # 엄지 쪽(왼쪽)
    back = norm([0.2, -1.0, 0.0])           # 손등 = 아래
    mcps = [np.array([0.004, -0.010, -0.068]), np.array([0.014, -0.012, -0.053]),
            np.array([0.019, -0.014, -0.038]), np.array([0.020, -0.018, -0.024])]
    cmc = np.array([-0.032, -0.028, 0.004])
    palm(hd, wrist, mcps, cmc, back, side)
    bulge = norm([0.9, -1.0, 0.0])
    tips = [[0.040, 0.040, -0.071], [0.043, 0.032, -0.057], [0.042, 0.022, -0.043], [0.037, 0.011, -0.030]]
    for n, m, t in zip(("index", "middle", "ring", "little"), mcps, tips):
        hd.finger(m, t, bulge, FL[n], FR[n])
    # 엄지: 초점 링 왼쪽 옆
    hd.finger(cmc, [-0.040, 0.030, -0.050], norm([-1.0, -0.6, 0.0]), TL, TR, k=0.003)
    forearm(hd, wrist, elbow)
    return hd, wrist, elbow


def bounds(hd, pad=0.014):
    pts = []
    for a, b, ra, rb, k in hd.caps:
        pts += [a, b]
    pts = np.array(pts)
    lo, hi = pts.min(0) - pad, pts.max(0) + pad
    if hd.cut is not None:
        pass
    return lo, hi


def sleeve_color(P, N):
    return np.ones((len(P), 3))


def main():
    os.makedirs(OUT, exist_ok=True)
    hd, ix, th, wr, el, ixo, tho, ttip = right_hand()
    lo, hi = bounds(hd)
    meshes = {}
    meshes["SM_Hand_R"] = build(hd, lo, hi, H)
    lo, hi = bounds(ix); meshes["SM_Hand_R_Index"] = build(ix, lo, hi, H * 0.7, origin=ixo)
    lo, hi = bounds(th); meshes["SM_Hand_R_Thumb"] = build(th, lo, hi, H * 0.7, origin=tho)
    f, a, b = sleeve_sdf(wr, el)
    lo = np.minimum(a, b) - 0.07; hi = np.maximum(a, b) + 0.07
    meshes["SM_Sleeve_R"] = build(f, lo, hi, 0.0042, colorer=sleeve_color)
    hl, wl, ell = left_hand()
    lo, hi = bounds(hl); meshes["SM_Hand_L"] = build(hl, lo, hi, H)
    f, a, b = sleeve_sdf(wl, ell)
    lo = np.minimum(a, b) - 0.07; hi = np.maximum(a, b) + 0.07
    meshes["SM_Sleeve_L"] = build(f, lo, hi, 0.0042, colorer=sleeve_color)
    for n, m in meshes.items():
        write_glb(os.path.join(OUT, n + ".glb"), m, n, rough=0.85 if "Sleeve" in n else 0.55)
    js = dict(note="make_hands.py — 카메라 공간(m). 부품 원점", index_pivot=ixo.tolist(), thumb_pivot=tho.tolist(),
              thumb_rest_tip=ttip.tolist(), lever_tip=LEVER_TIP.tolist(), hub=HUB.tolist())
    with open(os.path.join(OUT, "hands.json"), "w") as fo:
        json.dump(js, fo, indent=1)
    if SHEET:
        sheet(meshes, SHEET)


def sheet(meshes, path):
    """빠른 확인 그림(matplotlib 삼각형, 세 방향)."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from mpl_toolkits.mplot3d.art3d import Poly3DCollection
    off = dict(SM_Hand_R_Index="index_pivot", SM_Hand_R_Thumb="thumb_pivot")
    piv = json.load(open(os.path.join(OUT, "hands.json")))
    fig = plt.figure(figsize=(15, 5), dpi=110)
    views = [(15, -60), (70, -90), (5, 0)]
    for vi, (el, az) in enumerate(views):
        ax = fig.add_subplot(1, 3, vi + 1, projection="3d")
        for n, m in meshes.items():
            P = m["P"] + (np.array(piv[off[n]]) if n in off else 0)
            T = m["T"].reshape(-1, 3)[::3]
            L = np.clip(m["N"] @ norm([0.3, 0.8, 0.5]), 0.15, 1)
            col = m["C"] * L[:, None]
            pc = Poly3DCollection(P[:, [0, 2, 1]][T], facecolors=col[T[:, 0]], edgecolor="none")
            ax.add_collection3d(pc)
        # 카메라 몸통 상자
        bx = np.array([[-BW / 2, 0, -BD / 2], [BW / 2, ZT, BD / 2]])
        for x in bx[:, 0]:
            for y in bx[:, 1]:
                ax.plot([x, x], [bx[0, 2], bx[1, 2]], [y, y], "k-", lw=0.6)
        ax.set_xlim(-0.12, 0.2); ax.set_ylim(-0.12, 0.2); ax.set_zlim(-0.1, 0.22)
        ax.view_init(el, az); ax.set_box_aspect((1, 1, 1))
    plt.tight_layout(); plt.savefig(path)


if __name__ == "__main__":
    main()
