"""마감 키트(tools/finish): 모서리 깎은 돌·블록·관과 glb 읽고 쓰기. make_finish.py 가 씀.

블록아웃(make_meshes.py)은 '각진 상자에 재질'이라 가까이서 보면 칼같은 모서리·뜬 바닥·이음매가 드러남.
여기 조각들은 전부
  - 모서리 깎기(bevel 1~3 cm): 빛이 모서리에 걸려 덩어리가 읽힘
  - 땅에 박기(sink 15~30 cm): 바닥과 만나는 선이 절대 뜨지 않게
  - 정점 색(COLOR_0): rgb = 돌마다 색 흔들림(0.5 = 그대로), a = 땅 가까운 아래쪽 어둡게(흙때·접지 그림자)
좌표는 설계 m (x 동, y, z 위). glb 에 쓸 때 (x, z, −y).
"""
import json, math, struct
import numpy as np
from scipy.spatial import ConvexHull


# ------------------------------------------------------------------ 메시 모음
class FMesh:
    """재질 칸 이름 → 삼각형 목록(정점마다 위치·법선·UV·색). 평평한 음영(삼각형마다 정점 따로)."""

    def __init__(s):
        s.parts = {}

    def add(s, mat, P, T, col=(0.5, 0.5, 0.5, 1.0), ao=None):
        """P (n,3) 점, T (m,3) 삼각형(바깥에서 볼 때 반시계). col = 한 색 또는 (n,4). ao = 점마다 0~1(1 = 그대로)."""
        P = np.asarray(P, float); T = np.asarray(T, int)
        if len(T) == 0: return
        C = np.broadcast_to(np.asarray(col, float), (len(P), 4)).copy()
        if ao is not None: C[:, 3] *= ao
        A, B, Cc = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
        N = np.cross(B - A, Cc - A); L = np.linalg.norm(N, axis=1); ok = L > 1e-12
        N = N[ok] / L[ok, None]; T = T[ok]
        V = P[T].reshape(-1, 3); NN = np.repeat(N, 3, 0); CC = C[T].reshape(-1, 4)
        UV = uv_aligned(V, NN)
        lst = s.parts.setdefault(mat, [[], [], [], []])
        lst[0].append(V); lst[1].append(NN); lst[2].append(UV); lst[3].append(CC)

    def tris(s):
        return sum(sum(len(v) for v in p[0]) // 3 for p in s.parts.values())


def uv_aligned(V, N, tile=2.0):
    """glb.py 와 같은 면 맞춤 투영(2 m 한 장): 평평하면 (x, y), 아니면 (면 안 수평, 면 안 위)."""
    flat = np.abs(N[:, 2]) >= 0.985
    h = np.hypot(N[:, 0], N[:, 1])
    t = np.stack([-N[:, 1], N[:, 0], np.zeros(len(N))], 1) / np.maximum(h, 1e-9)[:, None]
    b = np.cross(N, t); b *= np.where(b[:, 2:3] < 0, -1, 1)
    u = (V * t).sum(1); v = (V * b).sum(1)
    UV = np.where(flat[:, None], V[:, [0, 1]], np.stack([u, v], 1)) * np.array([1.0, -1.0]) / tile
    # 삼각형 덩어리(3개씩)마다 정수만큼 빼서 0 근처로(정밀도)
    off = np.floor(UV.reshape(-1, 3, 2).mean(1))
    return UV - np.repeat(off, 3, 0)


# ------------------------------------------------------------------ 모양
def hull(m, mat, pts, col=(0.5, 0.5, 0.5, 1.0), ground=None, ao_h=0.18, ao_min=0.45):
    """점 구름의 볼록 껍질(돌·블록 한 개). ground(x, y) → 땅 높이 함수를 주면 땅에서 ao_h 안의 점을 어둡게."""
    P = np.asarray(pts, float)
    try:
        H = ConvexHull(P)
    except Exception:
        return
    c = P.mean(0)
    T = []
    for s_, eq in zip(H.simplices, H.equations):
        a, b, d = P[s_[0]], P[s_[1]], P[s_[2]]
        if np.dot(np.cross(b - a, d - a), eq[:3]) < 0: s_ = s_[[0, 2, 1]]
        T.append(s_)
    ao = None
    if ground is not None:
        # 땅 가까운 아래쪽만 어둡게: 조각 윗면(맨 위 2 cm)은 그대로 — 바닥 돌·연석 윗면이 검게 되지 않게
        g = np.array([ground(p[0], p[1]) for p in P])
        ao = np.clip(ao_min + (1 - ao_min) * (P[:, 2] - g) / ao_h, ao_min, 1.0)
        ao = np.where(P[:, 2] > P[:, 2].max() - 0.025, 1.0, ao)
    m.add(mat, P, np.asarray(T), col, ao)


def bevel_pts(c, ax, half, bev, rng=None, jit=0.0, top_jit=0.0):
    """모서리 깎은 상자의 24점. c 가운데, ax = (3,3) 열이 축(u, v, w), half = 반 크기, bev = 깎는 폭.
    jit = 점마다 흔들림(돌), top_jit = 윗면 기울기 흔들림."""
    hx, hy, hz = half
    b = min(bev, hx * 0.45, hy * 0.45, hz * 0.45)
    P = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                P.append((sx * hx, sy * (hy - b), sz * (hz - b)))
                P.append((sx * (hx - b), sy * hy, sz * (hz - b)))
                P.append((sx * (hx - b), sy * (hy - b), sz * hz))
    P = np.asarray(P)
    if rng is not None and jit > 0:
        P = P + rng.uniform(-jit, jit, P.shape) * np.array([1, 1, 0.6])
    if rng is not None and top_jit > 0:
        tx, ty = rng.uniform(-top_jit, top_jit, 2)
        P[:, 2] += (P[:, 2] > 0) * (P[:, 0] * tx + P[:, 1] * ty)
    ax = np.asarray(ax, float)
    return np.asarray(c, float) + P @ ax.T


def bbox(m, mat, c, ax, half, bev=0.015, col=(0.5, 0.5, 0.5, 1.0), ground=None, rng=None, jit=0.0, top_jit=0.0):
    hull(m, mat, bevel_pts(c, ax, half, bev, rng, jit, top_jit), col, ground)


def frame(t2, up=(0, 0, 1.0)):
    """평면 방향 t2 → 축(앞, 옆, 위)."""
    t = np.array([t2[0], t2[1], 0.0]); t /= (np.linalg.norm(t) or 1)
    w = np.asarray(up, float); n = np.cross(w, t)
    return np.stack([t, n, w], 1)


def rubble(c, ax, half, rng, k=14, bev=0.03):
    """막돌(野面石): 둥근 상자를 크게 흔든 점 + 앞면을 조금 부풀림."""
    P = bevel_pts((0, 0, 0), np.eye(3), half, bev)
    P[:, [0, 2]] *= rng.uniform(0.9, 1.0, (len(P), 2))          # 둘레만 흔듦(줄눈 폭이 들쭉날쭉)
    front = P[:, 1] < 0
    P[front, 1] += rng.uniform(-0.006, 0.006, front.sum())
    # 앞면 가운데를 살짝 부풀린 점 둘(쪼갠 돌 면의 완만한 꺾임)
    dome = [(rng.uniform(-0.45, 0.45) * half[0], -half[1] - rng.uniform(0.002, 0.008), rng.uniform(-0.45, 0.45) * half[2]) for _ in range(3)]
    P = np.vstack([P, dome])
    return np.asarray(c, float) + P @ np.asarray(ax, float).T


def pebble(c, r, rng):
    """잔자갈 한 알: 납작한 7점 볼록 껍질(삼각형 10개 안팎)."""
    a = rng.uniform(0, 2 * np.pi, 5)
    P = [(math.cos(t) * r * rng.uniform(0.7, 1.0), math.sin(t) * r * rng.uniform(0.7, 1.0), 0.0) for t in a]
    P += [(0, 0, r * 0.55), (rng.uniform(-0.3, 0.3) * r, rng.uniform(-0.3, 0.3) * r, -r * 0.2)]
    return np.asarray(c, float) + np.asarray(P)


def fieldstone(c, ax, half, rng, n=8, bev=0.014):
    """野面石(막돌) 한 개: 타원 둘레를 반지름 0.78~1.0 으로 흔든 n 각 윤곽 → 앞면(모서리 깎은 고리 둘) + 뒤로 좁아지는 몸통.
    볼록 껍질이라 면이 평평하고 윤곽이 들쭉날쭉 → 돌 사이 틈이 고르지 않게 보임(상자 더미 느낌 없앰)."""
    hx, hy, hz = half
    a0 = rng.uniform(0, 2 * np.pi)
    ang = a0 + np.sort(rng.uniform(0, 2 * np.pi, n))
    rad = rng.uniform(0.8, 1.0, n)
    ox = np.cos(ang) * rad; oz = np.sin(ang) * rad
    sq = np.sign(ox) * np.abs(ox) ** 0.6, np.sign(oz) * np.abs(oz) ** 0.6       # 둥근 사각형 쪽으로(쌓기 좋은 모양)
    ox, oz = sq
    P = []
    for k in range(n):
        P.append((ox[k] * (hx - bev), -hy - rng.uniform(0, 0.006), oz[k] * (hz - bev)))   # 앞면
        P.append((ox[k] * hx, -hy + bev, oz[k] * hz))                                     # 깎은 모서리 바깥 고리
    for bx, bz in ((-0.8, -0.8), (0.8, -0.8), (0.8, 0.8), (-0.8, 0.8)):                     # 뒤(좁아짐, 벽 속이라 4점이면 됨)
        P.append((bx * hx, hy, bz * hz))
    P = np.asarray(P)
    return np.asarray(c, float) + P @ np.asarray(ax, float).T


def tube(m, mat, A, B, r, n=8, col=(0.5, 0.5, 0.5, 1.0), caps=True):
    """A→B 둥근 관(n 각)."""
    A = np.asarray(A, float); B = np.asarray(B, float); d = B - A; L = np.linalg.norm(d)
    if L < 1e-6: return
    d /= L
    a = np.array([0, 0, 1.0]) if abs(d[2]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(d, a); u /= np.linalg.norm(u); v = np.cross(d, u)
    ang = np.linspace(0, 2 * np.pi, n, endpoint=False)
    ring = np.cos(ang)[:, None] * u + np.sin(ang)[:, None] * v
    P = np.concatenate([A + r * ring, B + r * ring, [A, B]])
    T = []
    for i in range(n):
        j = (i + 1) % n
        T += [[i, n + i, n + j], [i, n + j, j]]
        if caps: T += [[2 * n, i, j], [2 * n + 1, n + j, n + i]]
    m.add(mat, P, np.asarray(T)[:, [0, 2, 1]], col)


def strip(m, mat, L, R, col=(0.5, 0.5, 0.5, 1.0), ao=None):
    """왼쪽 점열 L·오른쪽 점열 R 사이 띠(위를 봄)."""
    L = np.asarray(L, float); R = np.asarray(R, float); n = len(L)
    P = np.concatenate([L, R]); T = []
    for k in range(n - 1):
        T += [[k, n + k, n + k + 1], [k, n + k + 1, k + 1]]
    T = np.asarray(T)
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    if np.cross(B - A, C - A)[:, 2].mean() < 0: T = T[:, [0, 2, 1]]
    m.add(mat, P, T, col, ao)


# ------------------------------------------------------------------ 선 따라가기
class Line:
    """꺾은선(설계 m, z 포함) 호 길이 매개변수: at(s) → 점, tan(s) → 평면 방향, nor(s) = 왼쪽 법선."""

    def __init__(s, pts):
        s.P = np.asarray(pts, float)
        d = np.hypot(*np.diff(s.P[:, :2], axis=0).T)
        keep = np.concatenate([[True], d > 1e-6])
        s.P = s.P[keep]
        s.S = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(s.P[:, :2], axis=0).T))])
        s.L = float(s.S[-1])

    def at(s, x):
        x = min(max(x, 0.0), s.L)
        k = min(int(np.searchsorted(s.S, x, side="right")) - 1, len(s.P) - 2)
        f = (x - s.S[k]) / max(s.S[k + 1] - s.S[k], 1e-9)
        return s.P[k] + (s.P[k + 1] - s.P[k]) * f

    def tan(s, x, h=0.6):
        a = s.at(x - h); b = s.at(x + h); t = (b - a)[:2]
        return t / (np.linalg.norm(t) or 1)

    def nor(s, x):
        t = s.tan(x); return np.array([-t[1], t[0]])

    def uv(s, x, off, z=None):
        """길 좌표(s 따라, off 왼쪽 +) → 설계 점."""
        p = s.at(x); q = p[:2] + s.nor(x) * off
        return np.array([q[0], q[1], p[2] if z is None else z])

    def project(s, q):
        """평면 점 → (s, 왼쪽 거리)."""
        best = (1e9, 0, 0)
        for k in range(len(s.P) - 1):
            a = s.P[k, :2]; b = s.P[k + 1, :2]; ab = b - a; L2 = ab @ ab
            t = min(1, max(0, (q - a) @ ab / max(L2, 1e-12))); c = a + ab * t
            d = np.hypot(*(q - c))
            if d < best[0]:
                n = np.array([-ab[1], ab[0]]) / max(np.sqrt(L2), 1e-12)
                best = (d, s.S[k] + t * np.sqrt(L2), float((q - c) @ n))
        return best[1], best[2]


def smooth(pts, it=2):
    """꺾은선 모서리 깎기(Chaikin) — 휜 골목·벽이 1 m 토막 각으로 안 보이게."""
    P = np.asarray(pts, float)
    for _ in range(it):
        if len(P) < 3: break
        Q = [P[0]]
        for a, b in zip(P[:-1], P[1:]):
            Q += [a * 0.75 + b * 0.25, a * 0.25 + b * 0.75]
        Q.append(P[-1]); P = np.asarray(Q)
    return P


# ------------------------------------------------------------------ glb 쓰기(정점 색 포함)
def write_glb(path, m, colors=None, chunk=12.0):
    """FMesh → glb. chunk m 칸(설계 x·y, 삼각형 무게중심)마다 노드를 나눔 → 엔진이 칸별로 시야 밖을 버림(구역이 길어도 가벼움)."""
    bufs, views, accs, mats, meshes, nodes = [], [], [], [], [], []
    off = 0

    def add(data, target):
        nonlocal off
        pad = (-len(data)) % 4
        bufs.append(data + b"\0" * pad)
        views.append(dict(buffer=0, byteOffset=off, byteLength=len(data), target=target))
        off += len(data) + pad
        return len(views) - 1

    cells = {}                                   # (i, j) → [(재질 번호, V, N, UV, C)]
    for mname, (Vs, Ns, UVs, Cs) in m.parts.items():
        if not Vs: continue
        V = np.concatenate(Vs); N = np.concatenate(Ns); UV = np.concatenate(UVs); C = np.concatenate(Cs)
        col = (colors or {}).get(mname, (0.6, 0.6, 0.6))
        mats.append(dict(name=mname, pbrMetallicRoughness=dict(baseColorFactor=[*col, 1.0], metallicFactor=0.0, roughnessFactor=0.9)))
        mi = len(mats) - 1
        cen = V.reshape(-1, 3, 3).mean(1)
        key = np.floor(cen[:, :2] / chunk).astype(int)
        for k in {tuple(r) for r in key}:
            sel = np.repeat(np.all(key == k, axis=1), 3)
            cells.setdefault(k, []).append((mi, V[sel], N[sel], UV[sel], C[sel]))
    for k in sorted(cells):
        prims = []
        for mi, V, N, UV, C in cells[k]:
            G = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1).astype(np.float32)
            GN = np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1).astype(np.float32)
            idx = np.arange(len(G), dtype=np.uint32)
            a = []
            for arr, typ, tgt, extra in ((G, "VEC3", 34962, dict(min=G.min(0).tolist(), max=G.max(0).tolist())),
                                         (GN, "VEC3", 34962, {}), (UV.astype(np.float32), "VEC2", 34962, {}),
                                         (np.clip(C, 0, 1).astype(np.float32), "VEC4", 34962, {})):
                v = add(arr.tobytes(), tgt)
                accs.append(dict(bufferView=v, componentType=5126, count=len(arr), type=typ, **extra)); a.append(len(accs) - 1)
            v = add(idx.tobytes(), 34963)
            accs.append(dict(bufferView=v, componentType=5125, count=len(idx), type="SCALAR"))
            prims.append(dict(attributes=dict(POSITION=a[0], NORMAL=a[1], TEXCOORD_0=a[2], COLOR_0=a[3]), indices=len(accs) - 1, material=mi))
        meshes.append(dict(primitives=prims, name="Finish_%d_%d" % k))
        nodes.append(dict(mesh=len(meshes) - 1, name="Finish_%d_%d" % k))
    js = dict(asset=dict(version="2.0", generator="tools/finish/kit.py"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))],
              nodes=nodes, meshes=meshes, materials=mats, accessors=accs, bufferViews=views, buffers=[dict(byteLength=off)])
    _glb_out(path, js, b"".join(bufs))


def _glb_out(path, js, binb):
    jb = json.dumps(js, separators=(",", ":")).encode()
    jb += b" " * ((-len(jb)) % 4); binb += b"\0" * ((-len(binb)) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(jb) + 8 + len(binb)))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A)); f.write(jb)
        f.write(struct.pack("<II", len(binb), 0x004E4942)); f.write(binb)


# ------------------------------------------------------------------ 블록아웃 glb 자르기(구역 안 삼각형 빼기)
_CT = {5126: ("f", 4), 5125: ("I", 4), 5123: ("H", 2), 5121: ("B", 1)}
_NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def cut_glb(path, drop, tri=False, dry=False):
    """glb.py 가 쓴 glb 에서 drop(중심점 (k,3) 설계 m, 재질 이름 → bool) 이 참인 삼각형을 지우고 다시 씀. 지운 수를 돌려줌.
    tri=True 면 drop(정점 (n,3) 설계 m, 삼각형 (k,3), 재질 이름) 으로 삼각형 전체를 보고 판정. dry=True 면 세기만 하고 안 씀."""
    raw = open(path, "rb").read()
    jl, _ = struct.unpack("<II", raw[12:20]); js = json.loads(raw[20:20 + jl])
    bo = 20 + jl + 8; binb = raw[bo:]

    def read(ai):
        a = js["accessors"][ai]; v = js["bufferViews"][a["bufferView"]]
        ch, sz = _CT[a["componentType"]]; n = _NC[a["type"]]
        st = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        arr = np.frombuffer(binb, dtype=np.dtype("<" + ch), count=a["count"] * n, offset=st)
        return arr.reshape(a["count"], n) if n > 1 else arr

    removed = 0
    newb, views, accs = [], [], []
    off = 0

    def add(data, target):
        nonlocal off
        pad = (-len(data)) % 4
        newb.append(data + b"\0" * pad)
        views.append(dict(buffer=0, byteOffset=off, byteLength=len(data), target=target))
        off += len(data) + pad
        return len(views) - 1

    for me in js["meshes"]:
        keep_pr = []
        for pr in me["primitives"]:
            at = pr["attributes"]
            arrs = {k: np.array(read(i)) for k, i in at.items()}
            idx = np.array(read(pr["indices"])).astype(np.uint32).reshape(-1, 3)
            G = arrs["POSITION"]
            cen = G[idx].mean(1)                              # glTF → 설계
            D = np.stack([cen[:, 0], -cen[:, 2], cen[:, 1]], 1)
            T3 = G[idx]
            area = np.linalg.norm(np.cross(T3[:, 1] - T3[:, 0], T3[:, 2] - T3[:, 0]), axis=1)
            mname = js["materials"][pr["material"]]["name"] if "material" in pr else ""
            if tri:
                Vd = np.stack([G[:, 0], -G[:, 2], G[:, 1]], 1).astype(float)
                r_ = drop(Vd, idx, mname)
                if isinstance(r_, tuple):                       # (지울 삼각형, 옮긴 정점) — 정점을 밀어낸 경우
                    r_, Vn = r_
                    arrs["POSITION"] = np.stack([Vn[:, 0], Vn[:, 2], -Vn[:, 1]], 1).astype(np.float32)
                keep = ~r_ & (area > 1e-7)
            else:
                keep = ~drop(D, mname) & (area > 1e-7)
            removed += int((~keep).sum())
            idx = idx[keep]
            if len(idx) == 0: continue                         # 다 지워진 재질 칸은 통째로 뺌
            na = {}
            for k, arr in arrs.items():
                arr = arr.astype(np.float32)
                v = add(arr.tobytes(), 34962)
                ac = dict(bufferView=v, componentType=5126, count=len(arr), type={1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4"}[arr.shape[1]])
                if k == "POSITION": ac.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
                accs.append(ac); na[k] = len(accs) - 1
            v = add(idx.astype(np.uint32).tobytes(), 34963)
            accs.append(dict(bufferView=v, componentType=5125, count=int(idx.size), type="SCALAR"))
            pr["attributes"] = na; pr["indices"] = len(accs) - 1
            keep_pr.append(pr)
        me["primitives"] = keep_pr
    js["accessors"] = accs; js["bufferViews"] = views; js["buffers"] = [dict(byteLength=off)]
    if not dry: _glb_out(path, js, b"".join(newb))
    return removed


def lift_glb(path, fn):
    """clamp_glb 의 반대: fn 이 준 높이가 정점보다 높을 때만 올림(길 띠 밑 땅이 꺼져 띠가 떠 보이는 곳)."""
    return clamp_glb(path, fn, up=True)


def clamp_glb(path, fn, up=False):
    """glb 정점 높이 고치기: fn(설계 점 (n,3)) → 새 높이(n,), 바꾸지 않을 곳은 nan. 바꾼 정점 수를 돌려줌.
    (땅 격자를 길 밑으로 눌러 마감 돌이 땅에 덮이지 않게 — 정점을 옮기므로 구멍·틈이 안 생김)"""
    raw = bytearray(open(path, "rb").read())
    jl, _ = struct.unpack("<II", raw[12:20]); js = json.loads(raw[20:20 + jl])
    bo = 20 + jl + 8
    n = 0
    for me in js["meshes"]:
        for pr in me["primitives"]:
            a = js["accessors"][pr["attributes"]["POSITION"]]; v = js["bufferViews"][a["bufferView"]]
            st = bo + v.get("byteOffset", 0) + a.get("byteOffset", 0)
            G = np.frombuffer(bytes(raw[st:st + a["count"] * 12]), "<f4").reshape(-1, 3).copy()
            D = np.stack([G[:, 0], -G[:, 2], G[:, 1]], 1)
            z = fn(D)
            ok = ~np.isnan(z) & ((z > D[:, 2]) if up else (z < D[:, 2]))
            if ok.any():
                G[ok, 1] = z[ok]; n += int(ok.sum())
                raw[st:st + a["count"] * 12] = G.astype("<f4").tobytes()
                a["min"] = G.min(0).tolist(); a["max"] = G.max(0).tolist()
    jb = json.dumps(js, separators=(",", ":")).encode(); jb += b" " * ((-len(jb)) % 4)
    _glb_out(path, js, bytes(raw[bo:]))
    return n
