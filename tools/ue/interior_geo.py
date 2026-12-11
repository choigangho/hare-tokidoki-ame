"""특별 건물 실내(2026-12-09): make_meshes.py 의 special() 이 부름. 표는 tools/ue/interiors_v10.json.

블록아웃 특별 건물은 꽉 찬 각기둥이었음(걷기 검사 막힘 43곳). 표에 있는 건물은
  - 겉벽: 두께 있는 벽(땅에 묻힌 면 0.4 m 옹벽 겸용 RC, 나머지 0.2 m) + 문·창 구멍(special() 이 정한 자리 그대로)
  - 층 판: 층마다(표 levels), 길이 지나가는 머리 위(2.25 m 안)는 구멍 + 구멍 가장자리 난간
  - 계단·층참: 건물에 걸린 길(world paths 의 host·관통 길)과 표의 계단(stairs)을 디딤판(16~17 cm)으로
  - 칸막이 벽(walls)·방(rooms: 바닥 재질·소품 기준틀)·붙박이(fixtures: 카운터·番台·욕조 등 블록아웃 상자)
  - 겉면 재질은 건물 재질(B_*) 그대로 SM_Buildings 에, 안쪽은 I_* 재질로 SM_Interiors.glb 에
  - 지형: 건물 안(안쪽 벽면까지)으로 들어온 땅 칸은 지움(terrain_holes) → 비탈에 묻힌 건물 안이 흙으로 차 있지 않게
결과: SM_Interiors.glb + interiors_out.json(방 자리·소품 기준틀·걷기 검사용 실내 길).
좌표는 설계 m(x 동, y 북, z 위). 결정적(같은 입력 → 같은 출력).
"""
import os, json, math
import numpy as np
from matplotlib.path import Path as MPath

H = os.path.dirname(os.path.abspath(__file__))
SPEC = json.load(open(os.path.join(H, "interiors_v10.json")))
BS = SPEC["buildings"]
IDS = set(BS)
T_THIN, T_EARTH = 0.2, 0.4        # 겉벽 두께(땅에 묻힌 면은 옹벽 겸용)
SLAB = 0.2                        # 층 판 두께
PART = 0.12                       # 칸막이 두께
HEAD = 2.25                       # 머리 위 여유(이보다 낮게 판이 덮이면 구멍)
CELL = 0.25                       # 층 판 칸
DOOR_H = 2.05

OUT = dict(rooms=[], paths=[], doors=[], stats={})
DOORH = {}                        # (건물, 변, u) → 길이 벽을 지나는 높이(계단 중간이면 문 높이를 그만큼 더)


WINH = {}                         # 표에 높이를 적은 문 = 넘어 들어가는 창: (건물, 변, u) -> 높이
def win_h(bid, k, u):
    return WINH.get((bid, k, round(u, 2)))
def door_h(bid, k, u, z):
    if win_h(bid, k, u): return win_h(bid, k, u)
    zc = [v for v in DOORH.get((bid, k, round(u, 2)), [z]) if z - 0.5 < v < z + 1.6] or [z]
    return max(2.05, max(zc) - z + 2.15)
IM = None                         # glb.Mesh (make_meshes 가 넣어 줌)
_hz = None


def setup(mesh, hz):
    global IM, _hz
    IM = mesh; _hz = hz


# ------------------------------------------------------------------ 기본 도형
def _ccw(P):
    A = sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))
    return P if A > 0 else P[::-1]


def quad_out(m, mat, a, b, c, d, out):
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: a, b, c, d = d, c, b, a
    m.quad(mat, tuple(map(float, a)), tuple(map(float, b)), tuple(map(float, c)), tuple(map(float, d)))


def abox(m, mat, x0, y0, x1, y1, z0, z1, faces="all", top=None, bot=None):
    """축 정렬 상자. top/bot = 윗면·밑면 재질(없으면 mat)."""
    if x1 - x0 < 1e-4 or y1 - y0 < 1e-4 or z1 - z0 < 1e-4: return
    c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    if faces == "all" or "t" in faces: quad_out(m, top or mat, *[(x, y, z1) for x, y in c], (0, 0, 1))
    if faces == "all" or "b" in faces: quad_out(m, bot or mat, *[(x, y, z0) for x, y in c], (0, 0, -1))
    sides = [((x0, y0), (x1, y0), (0, -1)), ((x1, y0), (x1, y1), (1, 0)), ((x1, y1), (x0, y1), (0, 1)), ((x0, y1), (x0, y0), (-1, 0))]
    for k, (p, q, n) in enumerate(sides):
        if faces != "all" and "senw"[k] not in faces: continue
        quad_out(m, mat, (*p, z0), (*q, z0), (*q, z1), (*p, z1), (*n, 0))


def obox(m, mat, a, b, w, z0, z1, top=None):
    """a→b 방향 길이, 폭 w 인 상자(기운 방향 가능)."""
    a = np.asarray(a[:2], float); b = np.asarray(b[:2], float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-4 or z1 - z0 < 1e-4: return
    t = d / L; n = np.array([-t[1], t[0]]) * w / 2
    A, B, C, Dd = a + n, b + n, b - n, a - n
    T = lambda p: (p[0], p[1], z1); Bo = lambda p: (p[0], p[1], z0)
    quad_out(m, top or mat, T(A), T(B), T(C), T(Dd), (0, 0, 1))
    quad_out(m, mat, Bo(A), Bo(Dd), Bo(C), Bo(B), (0, 0, -1))
    for p, q in ((A, B), (B, C), (C, Dd), (Dd, A)):
        mid = (p + q) / 2 - (a + b) / 2
        quad_out(m, mat, Bo(p), Bo(q), T(q), T(p), (mid[0], mid[1], 0))


def _inside(P, pts, r=0.0):
    return MPath(np.asarray(P)).contains_points(np.atleast_2d(pts), radius=r)


def _inset(P, th):
    """볼록 다각형 P(반시계)를 변마다 th[k] 만큼 안으로."""
    n = len(P); L = []
    for k in range(n):
        p, q = np.asarray(P[k], float), np.asarray(P[(k + 1) % n], float)
        t = (q - p) / np.linalg.norm(q - p); nin = np.array([-t[1], t[0]])   # 반시계 → 왼쪽이 안
        L.append((p + nin * th[k], t))
    out = []
    for k in range(n):
        (p1, t1), (p2, t2) = L[k - 1], L[k]
        A = np.array([t1, -t2]).T
        s = np.linalg.solve(A, p2 - p1) if abs(np.linalg.det(A)) > 1e-9 else np.zeros(2)
        out.append(p1 + t1 * s[0])
    return np.asarray(out)


def _dense(pts, step=0.1):
    pts = np.asarray(pts, float); seg = []
    for p, q in zip(pts, pts[1:]):
        n = max(1, int(np.hypot(*(q[:2] - p[:2])) / step) + int(abs(q[2] - p[2]) / step))
        for k in range(n): seg.append(p + (q - p) * k / n)
    seg.append(pts[-1]); return np.asarray(seg)


# ------------------------------------------------------------------ 표 읽기
def spec(bid): return BS.get(bid, {})


def top_of(b):
    """표의 raise(지붕 높이 고침)."""
    s = spec(b["id"])
    return float(s.get("top", b["top"]))


def levels(b, z0, zr, fh):
    s = spec(b["id"])
    if "levels" in s: return [float(v) for v in s["levels"]]
    nf = max(1, int((zr - z0) / fh))
    return [z0 + f * fh for f in range(nf)]


def roof_z(b, zr):
    return float(spec(b["id"]).get("roof_z", zr))


def host_paths(b, D):
    """이 건물에 걸린 길(실내 계단을 놓을 길): host = 건물, 또는 관통 길. 학교 SCH 길(노드 잇는 직선)은 빼고 표의 stairs 를 씀."""
    s = spec(b["id"]); out = []
    skip = set(s.get("skip_paths", []))
    tn = {t["path"] for t in D.get("tunnels", [])}
    for P in D["paths"]:
        if P["id"] in skip or P["src"] == "SCH": continue
        if P.get("host") == b["id"] and P["kind"] in ("indoor", "through", "station", "ustair"):
            out.append(dict(id=P["id"], pts=np.asarray(P["pts"], float), w=P["w"], draw=P["id"] not in tn, kind=P["kind"],
                            rail=P["id"] in s.get("rail_paths", [])))      # 共用 계단은 손잡이(표 rail_paths)
    pp = MPath(np.asarray(b["poly"], float))
    for P in D["paths"]:                                    # 다른 건물에서 온 지하 계단·굴이 이 건물 안에서 올라오는 자리(뚜껑문)
        if P.get("host") == b["id"] or P["kind"] not in ("ustair", "tunnel") or P["id"] in skip: continue
        q = np.asarray(P["pts"], float)
        if pp.contains_points(q[:, :2]).any():
            out.append(dict(id=P["id"], pts=q, w=P["w"], draw=False, kind="ustair"))
    for i, st in enumerate(s.get("stairs", [])):
        out.append(dict(id=f"{b['id']}:st{i}", pts=np.asarray(st["pts"], float), w=st.get("w", 1.2), draw=True,
                        kind="stair", mat=st.get("mat"), rail=st.get("rail", True)))
    return out


def crossings(b, P, D, z0, zr):
    """길이 겉벽을 지나는 자리 → 문 (변 k, 변 따라 u, 문턱 높이 z, 폭). host 길 + 굴·지하 길 + 표의 doors."""
    s = spec(b["id"]); n = len(P); out = []
    paths = [Q for Q in D["paths"] if Q["kind"] in ("indoor", "through", "station", "tunnel", "ustair", "bridge", "shortcut")
             and Q["src"] != "INF" and Q["id"] not in s.get("skip_paths", [])]
    for Q in paths:
        pts = np.asarray(Q["pts"], float)
        for a, c in zip(pts, pts[1:]):
            for k in range(n):
                p_, q_ = P[k], P[(k + 1) % n]; d = q_ - p_; e = c[:2] - a[:2]
                A = np.array([d, -e]).T
                if abs(np.linalg.det(A)) < 1e-9: continue
                u, v = np.linalg.solve(A, a[:2] - p_)
                if not (0 <= u <= 1 and 0 <= v <= 1): continue
                z = a[2] + (c[2] - a[2]) * v
                if not (z0 - 1.0 <= z <= zr - 0.5): continue
                L = float(np.linalg.norm(d))
                out.append(dict(k=k, u=float(np.clip(u * L, 0.7, L - 0.7)), z=float(z), w=float(Q["w"]), path=Q["id"]))
                DOORH.setdefault((b["id"], k, round(out[-1]["u"], 2)), []).append(float(z))
    for Q in paths:                                        # 길 끝이 벽 0.6 m 안에서 끝나면(벽을 안 지나도) 문
        if Q.get("host") != b["id"]: continue
        for e in (Q["pts"][0], Q["pts"][-1]):
            e = np.asarray(e, float)
            for k in range(n):
                p_, q_ = P[k], P[(k + 1) % n]; d = q_ - p_; L = float(np.linalg.norm(d))
                u = float(np.clip((e[:2] - p_) @ d / (L * L), 0.0, 1.0))
                if np.linalg.norm(p_ + d * u - e[:2]) < 0.6 and z0 - 1.0 <= e[2] <= zr - 0.5:
                    out.append(dict(k=k, u=float(np.clip(u * L, 0.7, L - 0.7)), z=float(e[2]), w=float(Q["w"]), path=Q["id"]))
    for dd in s.get("doors", []):                          # 표의 문: [x, y, z, 폭(, 높이 = 창)]
        x, y, z, w = dd[:4]
        best = None
        for k in range(n):
            p_, q_ = P[k], P[(k + 1) % n]; d = q_ - p_; L = float(np.linalg.norm(d))
            u = float(np.clip((np.array([x, y]) - p_) @ d / (L * L), 0, 1)); dist = float(np.linalg.norm(p_ + d * u - [x, y]))
            if best is None or dist < best[0]: best = (dist, k, u * L)
        out.append(dict(k=best[1], u=best[2], z=float(z), w=float(w), path="spec"))
        if len(dd) > 4: WINH[(b["id"], best[1], round(best[2], 2))] = float(dd[4])
    # 같은 자리(1.2 m·1 m 안) 하나로
    keep = []
    for d in sorted(out, key=lambda d: d["path"] != "spec"):   # 표에 손으로 적은 문이 먼저(길이 만든 문과 겹치면 표 쪽을 남김)
        if any(d["k"] == e["k"] and abs(d["u"] - e["u"]) < 1.2 and abs(d["z"] - e["z"]) < 1.0 for e in keep): continue
        keep.append(d)
    lv = None
    return keep


def portals(b, P):
    """표 portals = [[x0, y0, x1, y1, z0, z1], ...] → 그 상자를 지나는 겉벽 변마다 (변 k, u0, u1, z0, z1) 큰 구멍(역 1F 선로 등)."""
    out = []; n = len(P)
    for x0, y0, x1, y1, za, zb in spec(b["id"]).get("portals", []):
        for k in range(n):
            p_, q_ = np.asarray(P[k], float), np.asarray(P[(k + 1) % n], float); d = q_ - p_; L = float(np.linalg.norm(d))
            ts = [t for t in np.linspace(0, 1, 401) if x0 <= p_[0] + d[0] * t <= x1 and y0 <= p_[1] + d[1] * t <= y1]
            if ts: out.append((k, float(min(ts) * L), float(max(ts) * L), float(za), float(zb)))
    return out


def snap_door_z(b, z, lvls):
    """문턱 높이: 가까운 층 높이(0.45 m 안)로 맞춤."""
    for L in lvls:
        if L - 0.9 < z < L + 0.45: return L
    return z


# ------------------------------------------------------------------ 땅 파내기
def _edge_thick(b, P, z0):
    s = spec(b["id"]); th = []
    n = len(P)
    for k in range(n):
        p, q = P[k], P[(k + 1) % n]; t = (q - p) / np.linalg.norm(q - p); nout = np.array([t[1], -t[0]])
        gz = max(_hz(*(p + (q - p) * f + nout * 0.6)) for f in np.linspace(0.05, 0.95, 9))
        th.append(T_EARTH if gz > z0 + 0.3 else T_THIN)
    if "thick" in s: th = [float(v) for v in s["thick"]]
    return th


def terrain_holes(D, G, hz):
    """지형 칸(가운데 점)이 실내 건물의 안쪽 벽면 + 0.25 m 안이면 True → 그 칸 땅을 안 그림."""
    global _hz
    _hz = hz
    xs = G.GX[:-1, :-1] + 0.25; ys = G.GY[:-1, :-1] + 0.25
    cp = np.stack([xs.ravel(), ys.ravel()], 1)
    mask = np.zeros(xs.size, bool)
    for b in D["buildings"]:
        if b["id"] not in IDS or not b.get("play"): continue
        P = [np.asarray(v, float) for v in _ccw([tuple(v) for v in b["poly"]])]
        th = _edge_thick(b, P, float(b["z0"]))
        inner = _inset(P, [t - 0.2 for t in th])
        bb = (cp[:, 0] > inner[:, 0].min() - 1) & (cp[:, 0] < inner[:, 0].max() + 1) & (cp[:, 1] > inner[:, 1].min() - 1) & (cp[:, 1] < inner[:, 1].max() + 1)
        idx = np.where(bb)[0]
        mask[idx[_inside(inner, cp[idx])]] = True
    for c in SPEC.get("cut_terrain", []):                    # 표: 땅을 더 파낼 자리(광장 귀퉁이 계단 구멍 등) [x0,y0,x1,y1]
        x0, y0, x1, y1 = c
        mask |= (cp[:, 0] > x0) & (cp[:, 0] < x1) & (cp[:, 1] > y0) & (cp[:, 1] < y1)
    return mask.reshape(xs.shape)


def ribbon_skip(x, y):
    """길 띠를 그리지 않을 자리(광장 귀퉁이 구멍 출구 등)."""
    for x0, y0, x1, y1 in SPEC.get("cut_ribbons", []):
        if x0 < x < x1 and y0 < y < y1: return True
    return False


_POLYS = None
def _polys(D):
    global _POLYS
    if _POLYS is None:
        _POLYS = []
        for b in D["buildings"]:
            if b["id"] in IDS:
                lv = spec(b["id"]).get("levels")
                l0 = float(lv[0]) if lv else float(b["z0"])
                _POLYS.append((MPath(np.asarray(b["poly"], float)), l0 - SLAB, b["id"]))
    return _POLYS


def tn_cap(D, x, y):
    """굴 천장·옆벽 위 끝: 실내 건물 안이면 1층 판 밑(그 위는 건물 안이라 굴 상자를 안 그림)."""
    for pp, cap, _ in _polys(D):
        if pp.contains_point((x, y)): return cap
    return 1e9


def tn_open(xy, z):
    """굴 옆벽에 낼 문(표 tunnel_doors: [x, y, z, 반폭])."""
    for x, y, zz, r in SPEC.get("tunnel_doors", []):
        if abs(xy[0] - x) < r and abs(xy[1] - y) < r + 0.6 and abs(z - zz) < 1.5: return True
    return False


# ------------------------------------------------------------------ 벽(구멍 뚫린 판)
def wall_holes(mo, mi, mat_out, mat_in, p, q, nin, t, zb, zt, holes, reveal="I_reveal", glass=None):
    """p→q 변 위 벽: 바깥면(mo, mat_out) + 안쪽면(mi, mat_in) + 구멍 둘레 면(reveal). nin = 안쪽 법선, t = 두께.
    holes = [(u0, u1, z0, z1, kind)]  kind: door / window / shop.  glass = 창 안쪽 유리 재질."""
    p = np.asarray(p, float); q = np.asarray(q, float); L = float(np.linalg.norm(q - p)); tv = (q - p) / L
    H_ = [(max(0.0, h[0]), min(L, h[1]), max(zb, h[2]), min(zt, h[3]), h[4]) for h in holes if h[1] > 0 and h[0] < L and h[3] > zb and h[2] < zt]
    us = sorted({0.0, L, *[h[0] for h in H_], *[h[1] for h in H_]}); zs = sorted({zb, zt, *[h[2] for h in H_], *[h[3] for h in H_]})
    def hole_at(u, z):
        for h in H_:
            if h[0] <= u <= h[1] and h[2] <= z <= h[3]: return h
        return None
    X = lambda u, o, z: (*(p + tv * u + nin * o), z)
    out3 = np.array([-nin[0], -nin[1], 0.0]); in3 = np.array([nin[0], nin[1], 0.0])
    for j in range(len(zs) - 1):
        za, zb_ = zs[j], zs[j + 1]
        if zb_ - za < 1e-4: continue
        zm = (za + zb_) / 2
        i = 0
        while i < len(us) - 1:
            if hole_at((us[i] + us[i + 1]) / 2, zm): i += 1; continue
            k = i
            while k + 1 < len(us) - 1 and not hole_at((us[k + 1] + us[k + 2]) / 2, zm): k += 1
            ua, ub = us[i], us[k + 1]
            quad_out(mo, mat_out, X(ua, 0, za), X(ub, 0, za), X(ub, 0, zb_), X(ua, 0, zb_), out3)
            quad_out(mi, mat_in, X(ua, t, za), X(ub, t, za), X(ub, t, zb_), X(ua, t, zb_), in3)
            for uu, sgn in ((ua, -1), (ub, 1)):                 # 구멍 옆 면(문설주·창 옆)
                if 0 < uu < L and hole_at(uu + sgn * 1e-3, zm):
                    quad_out(mi, reveal, X(uu, 0, za), X(uu, t, za), X(uu, t, zb_), X(uu, 0, zb_), (*(tv * sgn), 0))
            i = k + 1
    for h in H_:                                                # 구멍 위·아래 면(상인방·창턱)
        u0, u1, z0, z1, kind = h
        if z1 < zt - 1e-3: quad_out(mi, reveal, X(u0, 0, z1), X(u1, 0, z1), X(u1, t, z1), X(u0, t, z1), (0, 0, -1))
        if z0 > zb + 1e-3: quad_out(mi, "I_sill" if kind == "window" else reveal, X(u0, 0, z0), X(u1, 0, z0), X(u1, t, z0), X(u0, t, z0), (0, 0, 1))
        if kind in ("window", "shop") and glass:                # 안에서 보이는 유리(바깥 유리는 special 이 바깥쪽으로만 그림)
            cuts = sorted((d[0], d[1]) for d in H_ if d[4] == "door" and d[2] < z1 and d[3] > z0)   # 열린 창(문 구멍)과 겹친 칸은 유리 없음
            a_ = u0
            for c0, c1 in cuts + [(u1, u1)]:
                b_ = min(max(c0, a_), u1)
                if b_ - a_ > 0.05: quad_out(mi, glass, X(a_, 0.02, z0), X(b_, 0.02, z0), X(b_, 0.02, z1), X(a_, 0.02, z1), in3)
                a_ = max(a_, c1)


def partition(m, a, b, z0, z1, doors, mat, mat2=None, t=PART):
    """칸막이: a→b, 문 = [(가운데 u, 폭, 높이)]. 양면 mat(뒷면 mat2)."""
    a = np.asarray(a, float); b = np.asarray(b, float); L = float(np.linalg.norm(b - a)); tv = (b - a) / L
    n = np.array([-tv[1], tv[0]])
    holes = [(u - w / 2, u + w / 2, z0, z0 + min(h, z1 - z0 - 0.05), "door") for u, w, h in doors]
    p = a - n * t / 2
    wall_holes(m, m, mat2 or mat, mat, p, p + tv * L, n, t, z0, z1, holes, reveal=mat)
    # 끝 면
    for e, sg in ((a, -1), (b, 1)):
        quad_out(m, mat, (*(e - n * t / 2), z0), (*(e + n * t / 2), z0), (*(e + n * t / 2), z1), (*(e - n * t / 2), z1), (*(tv * sg), 0))


# ------------------------------------------------------------------ 계단
def stair_geo(m, pts, w, mat, floors_below, inside, mat_out="R_conc_stair", rail=False):
    """길 선 → 디딤판(한 단 16.5 cm 안팎, 밑은 아래층 판까지 채움) + 평평한 곳은 층참 판."""
    pts = np.asarray(pts, float); n_steps = 0
    flat = [abs(q[2] - p[2]) < 0.25 for p, q in zip(pts, pts[1:])]
    lead = next((i for i, f in enumerate(flat) if not f), len(flat))             # 처음 기운 토막 앞 = 머리
    tail = len(flat) - next((i for i, f in enumerate(reversed(flat)) if not f), len(flat))
    mid_in = lambda i: 0 <= i < len(flat) and inside(((pts[i] + pts[i + 1]) / 2)[:2])
    if not mid_in(lead): lead = 0                    # 머리 다음 계단이 바깥 계단이면 그 앞 판(층참)은 둠
    if not mid_in(tail - 1): tail = len(flat)
    for k, (p, q) in enumerate(zip(pts, pts[1:])):
        dz = q[2] - p[2]; Lh = float(np.hypot(*(q[:2] - p[:2])))
        if Lh < 1e-3: continue
        mid = (p + q) / 2
        mt = mat if inside(mid[:2]) else mat_out
        if abs(dz) < 0.25:
            zz = max(p[2], q[2])
            fb = floors_below(mid[:2], zz)
            if fb is not None and abs(fb - zz) < 0.06: continue        # 층 판 위 → 판이 바닥
            if not inside(mid[:2]) and (k < lead or k >= tail): continue  # 길 머리·꼬리의 건물 밖 평평한 토막은 골목·마당 몫(밖으로 튀어나온 판 금지)
            obox(m, mt, p, q, w, (fb if (fb is not None and zz - fb < 1.0) else zz - 0.3), zz + 0.01)
            continue
        nst = max(1, int(round(abs(dz) / 0.165)))
        for i in range(nst):
            a = p + (q - p) * (i / nst); c = p + (q - p) * ((i + 1) / nst)
            top = max(a[2], c[2])
            lo_ = min(a[2], c[2]) - 0.01
            fb = floors_below(((a + c) / 2)[:2], lo_)
            bot = fb if (fb is not None and lo_ - fb < 1.0) else lo_ - 0.3     # 층 판 가까운 아래쪽만 채우고 위는 떠 있는 계단(접이 계단 머리 위 여유)
            lo, hi = (a, c) if a[2] < c[2] else (c, a)
            # 디딤판은 높은 쪽 끝까지 덮게(챌판 면이 낮은 쪽)
            obox(m, mt, lo, hi, w, bot, top + 0.005, top=mt)
            n_steps += 1
        # 떠 있는 계단(아래층 바닥에서 1 m 넘게 뜬 단)의 밑면이 톱니로 보이던 것(2026-12-11 검수) → 기운 밑판(段裏) + 양옆 側板
        rise = abs(dz) / nst; nvv = np.array([-(q[1] - p[1]), q[0] - p[0]]) / Lh; ns = nst * 2; S_ = []
        for j in range(ns + 1):
            f_ = j / ns; xy = p[:2] + (q[:2] - p[:2]) * f_; zl = p[2] + dz * f_
            fb = floors_below(xy, min(p[2], q[2]) - 0.01) if inside(xy) else None
            S_.append((xy, zl, zl - 0.31 - rise, fb))
        for (xa, la, sa, fa), (xb, lb, sb, fbb) in zip(S_, S_[1:]):
            if fa is None or fbb is None or sa < fa + 0.05 or sb < fbb + 0.05: continue    # 바닥에 붙은 곳(밑을 채운 단)·건물 밖은 건너뜀
            A_, B_, C_, D_ = xa + nvv * w / 2, xb + nvv * w / 2, xb - nvv * w / 2, xa - nvv * w / 2
            quad_out(m, mt, (*A_, sa), (*B_, sb), (*C_, sb), (*D_, sa), (0, 0, -1))
            for sd in (1, -1):
                o_ = nvv * sd * (w / 2 + 0.015); P1, P2 = xa + o_, xb + o_
                for ou in (1, -1): quad_out(m, mt, (*P1, sa), (*P2, sb), (*P2, lb + 0.05), (*P1, la + 0.05), (*(nvv * sd * ou), 0))
        if rail and abs(dz) > 0.6:                                      # 손잡이(한쪽)
            t = (q[:2] - p[:2]) / Lh; nv = np.array([-t[1], t[0]])
            for sd in (1,):
                a3 = np.r_[p[:2] + nv * sd * (w / 2 - 0.05), p[2] + 0.85]; b3 = np.r_[q[:2] + nv * sd * (w / 2 - 0.05), q[2] + 0.85]
                _bar(m, "I_rail", a3, b3, 0.025)
    return n_steps


def _bar(m, mat, a, b, r):
    a = np.asarray(a, float); b = np.asarray(b, float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-3: return
    t = d / L; up = np.array([0, 0, 1.0]) if abs(t[2]) < 0.95 else np.array([1.0, 0, 0])
    u = np.cross(t, up); u /= np.linalg.norm(u); v = np.cross(t, u)
    c = [u * r + v * r, -u * r + v * r, -u * r - v * r, u * r - v * r]
    for i in range(4):
        p0, p1 = c[i], c[(i + 1) % 4]
        quad_out(m, mat, a + p0, a + p1, b + p1, b + p0, (p0 + p1))


# ------------------------------------------------------------------ 층 판
def slabs(m, b, inner, lvls, roof_top, paths, voids, rooms, holes_extra=()):
    """층마다 판(윗면 = 층 높이). 길 머리 위 HEAD 안은 구멍, 구멍 가장자리 난간. 맨 위 roof_top 은 지붕 판(밑면만 천장)."""
    x0, y0 = inner[:, 0].min(), inner[:, 1].min(); x1, y1 = inner[:, 0].max(), inner[:, 1].max()
    nx = int(math.ceil((x1 - x0) / CELL)); ny = int(math.ceil((y1 - y0) / CELL))
    gx = x0 + (np.arange(nx) + 0.5) * CELL; gy = y0 + (np.arange(ny) + 0.5) * CELL
    GX, GY = np.meshgrid(gx, gy, indexing="ij")
    C = np.stack([GX.ravel(), GY.ravel()], 1)
    ins = _inside(inner, C).reshape(nx, ny)
    samp = [(_dense(P["pts"]), P["w"], P.get("kind") == "ustair") for P in paths]
    res = {}
    allz = list(lvls) + [roof_top]
    def dmin(Q):
        if not len(Q): return np.full(len(C), 1e9)
        out = np.full(len(C), 1e9)
        for i in range(0, len(Q), 1500):
            q = Q[i:i + 1500]
            out = np.minimum(out, np.min(np.hypot(C[:, None, 0] - q[None, :, 0], C[:, None, 1] - q[None, :, 1]), 1))
        return out
    LIDS = []
    for li, L in enumerate(allz):
        cut = np.zeros(nx * ny, bool); keep_open = np.zeros(nx * ny, bool); lid = np.zeros(nx * ny, bool)
        dk = np.full(len(C), 1e9)
        for S, w, _ in samp:                                     # 이 층 높이로 걷는 자리
            Q = S[np.abs(S[:, 2] - L) < 0.2][:, :2]
            dk = np.minimum(dk, dmin(Q) - w / 2)
            Q2 = S[np.abs(S[:, 2] - L) < 0.35][:, :2]
            if len(Q2): keep_open |= dmin(Q2) < w / 2 + 0.35
        for S, w, is_lid in samp:
            Q = S[(S[:, 2] > L - HEAD) & (S[:, 2] < L - 0.12)][:, :2]
            if not len(Q): continue
            dc = dmin(Q) - w / 2
            c_ = dc < 0.12
            if is_lid: lid |= c_ & ~(dk < dc - 0.05) | (c_ & (dk < 0.3))
            else: cut |= c_ & ~(dk < dc - 0.05)
        cut |= lid
        LIDS.append(lid)
        for v in voids:                                             # 표: 뚫린 곳(2층 높이 홀·계단실) {"lv": i, "rect": [...]}
            if v.get("lv") == li or (v.get("lv") is None and li > 0 and li < len(allz)):
                vx0, vy0, vx1, vy1 = v["rect"]
                cut |= (C[:, 0] > vx0) & (C[:, 0] < vx1) & (C[:, 1] > vy0) & (C[:, 1] < vy1)
        for (hx0, hy0, hx1, hy1, hl) in holes_extra:
            if hl == li: cut |= (C[:, 0] > hx0) & (C[:, 0] < hx1) & (C[:, 1] > hy0) & (C[:, 1] < hy1)
        cut = cut.reshape(nx, ny); solid = ins & ~cut
        res[li] = (solid, cut & ins)
        is_roof = li == len(allz) - 1
        # 칸 → 줄 단위 상자(재질은 방 바닥)
        for i in range(nx):
            j = 0
            while j < ny:
                if not solid[i, j]: j += 1; continue
                k = j
                fm = _floor_mat(b, li, gx[i], gy[j], rooms)
                while k + 1 < ny and solid[i, k + 1] and _floor_mat(b, li, gx[i], gy[k + 1], rooms) == fm: k += 1
                xa, xb = gx[i] - CELL / 2, gx[i] + CELL / 2; ya, yb = gy[j] - CELL / 2, gy[k] + CELL / 2
                if li == 0:
                    abox(m, fm, xa, ya, xb, yb, L - 0.6, L, faces="t")
                elif is_roof:
                    abox(m, "I_ceil", xa, ya, xb, yb, L - SLAB, L, faces="b")
                else:
                    abox(m, fm, xa, ya, xb, yb, L - SLAB, L, faces="tb", bot="I_ceil")
                j = k + 1
        lidm = (LIDS[li].reshape(nx, ny) & ins)
        for i in range(nx):                                      # 뚜껑문(지하 계단 위): 닫힌 판(I_hatch) — 엔진에서 여닫는 물체로
            for j in range(ny):
                if lidm[i, j]: abox(m, "I_hatch", gx[i] - CELL / 2, gy[j] - CELL / 2, gx[i] + CELL / 2, gy[j] + CELL / 2, L - 0.04, L + 0.005, faces="tb")
        if lidm.any():
            ii, jj = np.where(lidm); OUT.setdefault("hatches", []).append(dict(bld=b["id"], lv=li, z=L, rect=[round(gx[ii].min() - CELL / 2, 2), round(gy[jj].min() - CELL / 2, 2), round(gx[ii].max() + CELL / 2, 2), round(gy[jj].max() + CELL / 2, 2)]))
        # 구멍 가장자리 면 + 난간
        o3 = keep_open.reshape(nx, ny)
        for i in range(nx):
            for j in range(ny):
                if not solid[i, j]: continue
                for di, dj, nn in ((1, 0, (1, 0)), (-1, 0, (-1, 0)), (0, 1, (0, 1)), (0, -1, (0, -1))):
                    ii, jj = i + di, j + dj
                    if not (0 <= ii < nx and 0 <= jj < ny) or not res[li][1][ii, jj] or lidm[ii, jj]: continue
                    cx, cy = gx[i] + nn[0] * CELL / 2, gy[j] + nn[1] * CELL / 2
                    ex = np.array([-nn[1], nn[0]]) * CELL / 2
                    a, c = np.array([cx, cy]) + ex, np.array([cx, cy]) - ex
                    zb_ = L - (0.6 if li == 0 else SLAB)
                    quad_out(m, "I_slab_edge", (*a, zb_), (*c, zb_), (*c, L), (*a, L), (*nn, 0))
                    if li > 0 and not is_roof and not o3[i, j]:                       # 난간(구멍 가장자리, 걸어 내려가는 자리 빼고)
                        # 2026-12-11 검수: 가는 기둥 + 5 cm 띠만 있어 멀리서 기둥만 보였음 → 계단 구멍 둘레 腰壁(1.0 m, 두께 8 cm) + 위 손잡이
                        p0 = np.array([cx, cy]) - np.array(nn) * 0.08                 # 판은 바닥 쪽(구멍 밖)으로 8 cm
                        lo_ = np.minimum(np.minimum(a, c), np.minimum(p0 + ex, p0 - ex))
                        hi_ = np.maximum(np.maximum(a, c), np.maximum(p0 + ex, p0 - ex))
                        abox(m, "I_wall_plaster", lo_[0], lo_[1], hi_[0], hi_[1], L, L + 1.0)
                        abox(m, "I_rail", lo_[0] - 0.02, lo_[1] - 0.02, hi_[0] + 0.02, hi_[1] + 0.02, L + 1.0, L + 1.05)
    return res


def _floor_mat(b, li, x, y, rooms):
    for r in rooms:
        if r.get("lv") != li or "rect" not in r: continue
        x0, y0, x1, y1 = r["rect"]
        if x0 - 0.15 <= x <= x1 + 0.15 and y0 - 0.15 <= y <= y1 + 0.15: return r.get("floor", "I_floor_wood")
    return spec(b["id"]).get("floor", "I_floor_wood")


# ------------------------------------------------------------------ 건물 하나
def build(b, P, bm, mat_out, zr, roof, openings, D, z0, fh):
    """special() 이 부름. P = 반시계 꼭짓점, openings = {k: [(u0, u1, z0, z1, kind)]}(special 이 정한 문·창·가게 유리)."""
    s = spec(b["id"]); n = len(P)
    lv = levels(b, z0, zr, fh)
    rz = roof_z(b, zr) if roof == "flat" else zr
    th = _edge_thick(b, P, z0)
    inner = _inset(P, th)
    inner_mat = s.get("inner", "I_wall_plaster")
    # 겉벽
    zb = lv[0] - 0.6
    for k in range(n):
        p, q = P[k], P[(k + 1) % n]; t = (q - p) / np.linalg.norm(q - p); nin = np.array([-t[1], t[0]])
        L = float(np.linalg.norm(q - p))
        gz = min(_hz(*(p + (q - p) * f - nin * 0.6)) for f in np.linspace(0.05, 0.95, 9))
        wm = [(r["inner"], r["rect"]) for r in s.get("rooms", []) if r.get("inner")]
        wall_holes(bm, IM, mat_out, inner_mat, p, q, nin, th[k], min(zb, gz - 0.3), zr, openings.get(k, []), glass="I_glass")
        # 꼭짓점 이음(두께 다른 벽이 만나는 모서리 안쪽 채움)
    for k in range(n):                                                  # 안쪽 모서리 기둥(벽 끝 틈 가림)
        c = inner[k]
        abox(IM, inner_mat, c[0] - 0.06, c[1] - 0.06, c[0] + 0.06, c[1] + 0.06, zb, zr)
    paths = host_paths(b, D)
    voids = s.get("voids", [])
    rooms = s.get("rooms", [])
    hx = [tuple(h["rect"]) + (h["lv"],) for h in s.get("hatches", [])]
    allz = list(lv) + [rz]
    res = slabs(IM, b, inner, lv, rz, paths, voids, rooms, holes_extra=hx)
    ipath = MPath(inner)
    def floors_below(xy, z):
        if not ipath.contains_point(tuple(xy)): return None
        c = [L for L in allz if L <= z + 0.02]
        return max(c) if c else None
    nst = 0
    for Pp in paths:
        if not Pp["draw"]: continue
        nst += stair_geo(IM, Pp["pts"], Pp["w"], Pp.get("mat") or s.get("stair", "I_stair_wood"), floors_below,
                         lambda xy: ipath.contains_point(tuple(xy)), rail=Pp.get("rail", False))
        OUT["paths"].append(dict(id=Pp["id"], bld=b["id"], w=Pp["w"], pts=np.round(Pp["pts"], 3).tolist()))
    for wspec in s.get("walls", []):                                    # 칸막이
        li = wspec["lv"]; Lz = allz[li]; top = allz[li + 1] - SLAB if li + 1 < len(allz) else zr
        if "h" in wspec: top = Lz + wspec["h"]
        if "a" in wspec: a = np.asarray(wspec["a"], float); c = np.asarray(wspec["b"], float)
        else: a, c = _span(inner, wspec)
        L = float(np.linalg.norm(c - a)); tv = (c - a) / L
        doors = []
        for d in wspec.get("doors", []):
            u = float((np.asarray(d[:2]) - a) @ tv); doors.append((u, d[2] if len(d) > 2 else 0.9, d[3] if len(d) > 3 else DOOR_H))
        partition(IM, a, c, Lz, top, doors, wspec.get("mat", inner_mat), wspec.get("mat2"), wspec.get("t", PART))
        for u, w, h in doors:                                              # 문틀(위·옆 얇은 띠)
            pc = a + tv * u; nn = np.array([-tv[1], tv[0]])
            for sg in (-1, 1):
                obox(IM, "I_door_frame", pc + tv * sg * (w / 2 + 0.025) - nn * 0.08, pc + tv * sg * (w / 2 + 0.025) + nn * 0.08, 0.05, Lz, Lz + min(h, top - Lz - 0.05))
        if wspec.get("closed"):                                            # 닫힌 문 판(들어갈 수 없는 방)
            for u, w, h in doors:
                pc = a + tv * u
                obox(IM, "I_door", pc - tv * w / 2, pc + tv * w / 2, 0.04, Lz, Lz + min(h, top - Lz - 0.05))
    for f in s.get("fixtures", []):                                     # 붙박이(블록아웃 상자 → 엔진에서 퀵셀·소품으로)
        li = f["lv"]; Lz = allz[li]
        x0, y0, x1, y1 = f["box"][:4]; h0, h1 = f["box"][4], f["box"][5]
        abox(IM, f.get("mat", "I_fixture"), x0, y0, x1, y1, Lz + h0, Lz + h1)
    for r in rooms:                                                     # 방 기록(소품·조명 기준)
        rr = dict(bld=b["id"], name=r["name"], lv=r["lv"], z=allz[r["lv"]], rect=r.get("rect"), floor=r.get("floor"),
                  quixel=r.get("quixel"), props=r.get("props"), light=r.get("light"), note=r.get("note"))
        if r.get("frame"): rr["frame"] = r["frame"]
        OUT["rooms"].append(rr)
    for e in s.get("extras", []):                                       # 겉 덧붙임(계단 출구 난간·처마 밑 채움 등)
        if e["type"] == "rail_box":
            x0, y0, x1, y1, zz = e["rect"]
            for (ax, ay), (bx, by) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
                if e.get("open") and [round(ax, 2), round(ay, 2), round(bx, 2), round(by, 2)] in [[round(v, 2) for v in o] for o in e["open"]]: continue
                _bar(IM, "I_rail", (ax, ay, zz + 1.0), (bx, by, zz + 1.0), 0.025)
                for f_ in np.linspace(0, 1, max(2, int(np.hypot(bx - ax, by - ay) / 0.6) + 1)):
                    px, py = ax + (bx - ax) * f_, ay + (by - ay) * f_
                    _bar(IM, "I_rail", (px, py, zz), (px, py, zz + 1.0), 0.02)
        elif e["type"] == "tower":                                       # 옥상 계단탑(塔屋): 벽·지붕·문
            x0, y0, x1, y1 = e["rect"]; za = e["z"]; zt = za + e.get("h", 2.7)
            dx, dy, dw = e["door"]
            for (ax, ay), (bx, by) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
                pa = np.array([ax, ay]); pb = np.array([bx, by]); L = float(np.linalg.norm(pb - pa)); tv = (pb - pa) / L
                nin = np.array([-tv[1], tv[0]]) * (1 if (bx - ax) * (y1 - y0) >= 0 or True else -1)
                holes = []
                u = float((np.array([dx, dy]) - pa) @ tv); off = abs(float((np.array([dx, dy]) - pa) @ np.array([-tv[1], tv[0]])))
                if off < 0.3 and 0 < u < L: holes.append((u - dw / 2, u + dw / 2, za, za + DOOR_H, "door"))
                wall_holes(bm, IM, "B_parapet", "I_wall_conc", pa, pb, np.array([-tv[1], tv[0]]), 0.2, za - 0.05, zt, holes, glass=None)
            abox(bm, "B_parapet", x0 - 0.1, y0 - 0.1, x1 + 0.1, y1 + 0.1, zt, zt + 0.2, bot="I_ceil")
        elif e["type"] == "walkway":                                     # 渡り廊下: 지붕(roof)·옆 낮은 벽+유리(glass)·철망(fence)
            walkway(bm, e)
        elif e["type"] == "box":
            x0, y0, x1, y1, za, zb_ = e["box"]
            abox(bm if e.get("outside") else IM, e.get("mat", "I_fixture"), x0, y0, x1, y1, za, zb_)
    OUT["stats"][b["id"]] = dict(levels=lv, roof=rz, steps=nst, thick=th)
    return lv


def write(OUT_DIR, write_glb, hexc):
    underground(None)
    for wp in SPEC.get("walk", []): OUT["paths"].append(dict(id=wp["id"], bld=wp.get("bld", "-"), w=wp.get("w", 1.2), pts=wp["pts"], **({"replaces": wp["replaces"]} if wp.get("replaces") else {})))
    cols = {"I_wall_plaster": "#e6e1d6", "I_wall_school": "#e9e7df", "I_wall_wood": "#9a7652", "I_wall_tile": "#dfe6e4", "I_wall_conc": "#9a9894",
            "I_wall_dark": "#1a1a1c", "I_wall_shop": "#d8cbb4", "I_floor_wood": "#9b7550", "I_floor_school": "#b9b2a0", "I_floor_tatami": "#b8b07a",
            "I_floor_tile": "#c9d3d1", "I_floor_conc": "#8f8d88", "I_floor_terrazzo": "#bdb8ae", "I_floor_dark": "#2a2a2a", "I_ceil": "#efede6",
            "I_stair_wood": "#7a5a3c", "I_stair_conc": "#a7a49c", "I_stair_school": "#b3b0a4", "I_reveal": "#dcd6ca", "I_sill": "#cfc9bb",
            "I_rail": "#5c6166", "I_door": "#6b5238", "I_door_frame": "#4a4a4a", "I_glass": "#9fb7c4", "I_fixture": "#a08868",
            "I_counter": "#7d5f40", "I_bath": "#8fb5c0", "I_boiler": "#5a524a", "I_slab_edge": "#c8c3b8", "I_board": "#1f3a2c",
            "I_locker": "#8d9aa3", "I_hatch": "#6e5a44", "R_conc_stair": "#b4b0a6", "I_shelf": "#6e5a44", "I_stage": "#a8865c",
            "I_desk": "#b89668", "I_metal": "#7a8086", "I_sunoko": "#a8895f", "I_porcelain": "#ecebe6", "I_toilet_part": "#c9b79a",
            "I_toilet_door": "#b9a588", "I_cork": "#a87a4e", "I_kyodan": "#8a6a48", "I_bed": "#e4e8ea", "I_curtain": "#dfe8ec", "I_piano": "#151515",
            "I_chair": "#3d4a5a", "I_sofa": "#5a3a32", "I_frame": "#3a2e22", "I_machine": "#9ea3a6",
            "I_mural": "#6f9fc4", "I_noren_m": "#2a3f6a", "I_noren_f": "#8a2b2b", "I_stool": "#d9d3c4", "I_basin": "#e0b83a",
            "I_phone": "#e48aa0", "I_fusuma": "#e8dcc0", "I_futon": "#8a3d3a"}
    write_glb(os.path.join(OUT_DIR, "SM_Interiors.glb"), IM, {k: hexc(v) for k, v in cols.items()})
    json.dump(OUT, open(os.path.join(OUT_DIR, "interiors_out.json"), "w"), ensure_ascii=False, indent=1)
    print("interiors", {k: (len(v[1]) // 3) for k, v in IM.parts.items()} if False else sum(len(v[1]) for v in IM.parts.values()) // 3, "tris |",
          {k: v["steps"] for k, v in OUT["stats"].items()})


def _span(inner, w):
    """칸막이 표 {"x": 값} 또는 {"y": 값}(+ from/to) → 안쪽 다각형을 가로지르는 선분."""
    key = "x" if "x" in w else "y"; v = float(w[key]); hits = []
    n = len(inner)
    for k in range(n):
        p, q = inner[k], inner[(k + 1) % n]
        i0 = 0 if key == "x" else 1
        if (p[i0] - v) * (q[i0] - v) > 0 or abs(q[i0] - p[i0]) < 1e-9: continue
        t = (v - p[i0]) / (q[i0] - p[i0]); hits.append(p + (q - p) * t)
    hits = sorted(hits, key=lambda h: h[1 - (0 if key == "x" else 1)])
    a, c = hits[0].copy(), hits[-1].copy()
    j = 1 if key == "x" else 0
    if "from" in w: a[j] = max(a[j], float(w["from"]))
    if "to" in w: c[j] = min(c[j], float(w["to"]))
    return a, c


def walkway(bm, e):
    """pts(3D) 따라: roof = 지붕 높이(바닥에서), sides = glass(허리벽 1.0 + 유리 + 기둥) / fence(철망 난간) / posts(기둥만), floor = 바닥 판 그림."""
    pts = np.asarray(e["pts"], float); w = e.get("w", 2.4); h = e.get("roof", 2.6)
    # 옆선(기둥·난간·허리벽)은 꺾이는 곳에서 맞물리게(miter) — 토막마다 따로 그으면 안쪽 난간이 다음 토막 길을 가로지름
    NV = []
    for a, b in zip(pts, pts[1:]):
        d = b[:2] - a[:2]; L = float(np.linalg.norm(d)) or 1.0; NV.append(np.array([-d[1], d[0]]) / L)
    MIT = []
    for k in range(len(pts)):
        if k == 0: m_ = NV[0]
        elif k == len(pts) - 1: m_ = NV[-1]
        else:
            s_ = NV[k - 1] + NV[k]; s_ = s_ / (np.linalg.norm(s_) or 1.0); m_ = s_ / max(0.5, float(s_ @ NV[k]))
        MIT.append(m_)
    side = lambda k, sd: pts[k][:2] + MIT[k] * sd * (w / 2 + 0.05)
    for ki, (a, b) in enumerate(zip(pts, pts[1:])):
        d = b[:2] - a[:2]; L = float(np.linalg.norm(d))
        if L < 1e-3: continue
        t = d / L; nv = np.array([-t[1], t[0]])
        if e.get("floor"):
            n_ = max(1, int(abs(b[2] - a[2]) / 0.165)) if abs(b[2] - a[2]) > 0.25 else 1
            for i in range(n_):
                p0 = a + (b - a) * i / n_; p1 = a + (b - a) * (i + 1) / n_
                obox(bm, e.get("floor_mat", "R_school_bridge"), p0, p1, w, min(p0[2], p1[2]) - 0.3, max(p0[2], p1[2]))
        zt0, zt1 = a[2] + h, b[2] + h
        if e.get("sides") in ("glass", "posts") or e.get("roof_on", True):
            for sd in (1, -1):                                       # 기둥(2.4 m 마다)
                for f in np.arange(0, 1.0001, min(1.0, 2.4 / L)):
                    c = a + (b - a) * f; cc = side(ki, sd) + (side(ki + 1, sd) - side(ki, sd)) * f
                    if e.get("sides") != "fence": abox(bm, "B_frame", cc[0] - 0.06, cc[1] - 0.06, cc[0] + 0.06, cc[1] + 0.06, c[2], c[2] + h)
            if e.get("sides") != "fence":                             # 지붕 판(기운 판)
                qa = a[:2] + nv * (w / 2 + 0.3); qb = b[:2] + nv * (w / 2 + 0.3); qc = b[:2] - nv * (w / 2 + 0.3); qd = a[:2] - nv * (w / 2 + 0.3)
                quad_out(bm, "B_canopy", (*qa, zt0 + 0.15), (*qb, zt1 + 0.15), (*qc, zt1 + 0.15), (*qd, zt0 + 0.15), (0, 0, 1))
                quad_out(bm, "I_ceil", (*qa, zt0), (*qb, zt1), (*qc, zt1), (*qd, zt0), (0, 0, -1))
        for sd in (1, -1):
            pa = side(ki, sd); pb = side(ki + 1, sd)
            if e.get("sides") == "glass":
                n_ = max(1, int(L / 0.5))
                for i in range(n_):
                    f0, f1 = i / n_, (i + 1) / n_
                    p0 = pa + (pb - pa) * f0; p1 = pa + (pb - pa) * f1; z0_ = a[2] + (b[2] - a[2]) * f0; z1_ = a[2] + (b[2] - a[2]) * f1
                    obox(bm, "B_school", p0, p1, 0.12, min(z0_, z1_) - 0.3, max(z0_, z1_) + 1.0)
                    quad_out(bm, "B_glass", (*p0, z0_ + 1.0), (*p1, z1_ + 1.0), (*p1, z1_ + h - 0.1), (*p0, z0_ + h - 0.1), (*(nv * sd), 0))
                    quad_out(IM, "I_glass", (*p0, z0_ + 1.0), (*p1, z1_ + 1.0), (*p1, z1_ + h - 0.1), (*p0, z0_ + h - 0.1), (*(-nv * sd), 0))
            elif e.get("sides") == "fence":
                _bar(bm, "I_rail", (*pa, a[2] + 1.8), (*pb, b[2] + 1.8), 0.03)
                _bar(bm, "I_rail", (*pa, a[2] + 0.9), (*pb, b[2] + 0.9), 0.025)
                for f in np.arange(0, 1.0001, min(1.0, 0.15 / L)):
                    c = pa + (pb - pa) * f; zc = a[2] + (b[2] - a[2]) * f
                    _bar(bm, "I_rail", (*c, zc), (*c, zc + 1.8), 0.006)
            else:
                _bar(bm, "I_rail", (*pa, a[2] + 0.9), (*pb, b[2] + 0.9), 0.025)


def underground(D):
    """표 underground: 땅속 방(방공호 창고 등) — 바닥·벽(콘크리트)·천장·문 구멍."""
    for r in SPEC.get("underground", []):
        x0, y0, x1, y1 = r["rect"]; z = r["z"]; h = r["h"]; t = 0.25
        abox(IM, r.get("floor", "I_floor_conc"), x0 - t, y0 - t, x1 + t, y1 + t, z - 0.3, z, faces="t")
        abox(IM, "I_wall_conc", x0 - t, y0 - t, x1 + t, y1 + t, z + h, z + h + 0.3, faces="b")
        dx, dy, dw = r["door"]
        for (ax, ay), (bx, by) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
            pa = np.array([ax, ay]); pb = np.array([bx, by]); L = float(np.linalg.norm(pb - pa)); tv = (pb - pa) / L
            nin = np.array([-tv[1], tv[0]])                         # 반시계 → 왼쪽 = 안
            u = float((np.array([dx, dy]) - pa) @ tv); off = abs(float((np.array([dx, dy]) - pa) @ nin))
            holes = [(u - dw / 2, u + dw / 2, z, z + min(2.0, h - 0.1), "door")] if off < 0.4 and 0 < u < L else []
            tt = r.get("door_depth", 0.3) if holes else t
            wall_holes(IM, IM, "I_wall_conc", r.get("wall", "I_wall_conc"), pa - nin * tt, pb - nin * tt, nin, tt, z - 0.3, z + h, holes)
        OUT["rooms"].append(dict(bld="underground", name=r["name"], lv=0, z=z, rect=r["rect"], floor=r.get("floor"), quixel=r.get("quixel"),
                                 props=r.get("props"), light=r.get("light"), frame=r.get("frame"), note=r.get("note")))
        for wp in r.get("walk", []): OUT["paths"].append(dict(id=r["name"], bld="underground", w=0.9, pts=wp))


def clip_outside(D, pts):
    """선(pts)에서 실내 건물 안 토막을 뺀 조각들."""
    pts = np.asarray(pts, float); seg = _dense(pts, 0.25); out = []; cur = []
    for q in seg:
        if any(pp.contains_point(tuple(q[:2])) for pp, _, _ in _polys(D)):
            if len(cur) > 1: out.append(np.asarray(cur))
            cur = []
        else: cur.append(q)
    if len(cur) > 1: out.append(np.asarray(cur))
    return out
