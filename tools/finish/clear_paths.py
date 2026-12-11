"""길 위 걸림 치우기(마을 전체): 걷는 길 폭 안, 바닥 위 0.12~1.95 m 에 들어온 것(풀 제외)을 찾아 지움.

    python3 tools/finish/clear_paths.py              # 찾기 + 지우기(game10/data/mesh/*.glb, 마감 구역 glb 는 안 건드림)
    python3 tools/finish/clear_paths.py --dry        # 찾기만(표만 씀)

'길 막음' 규칙(AGENTS.md 9절):
  - 길 = world_v10.json paths 중 걷는 길(lane·stair·sando·shortcut·bridge·shop), 플레이 범위(boundary) 안.
  - 비워 둘 통로 = 길 가운데에서 (폭/2 − 0.25 m) 안, 바닥 + 0.12 m ~ + 1.95 m(계단은 + 0.30 m 부터: 단 높이만큼 위아래).
  - 이 통로에 들어온 삼각형은 지움(그 물건이 반쯤 잘리면 나중에 모델을 다시 만듦 — 사용자 2026-12-09 "치우는 게 먼저").
    작은 조각(대각선 4 m 미만: 기둥·가로대·상자)은 걸리면 통째로 지움(토막 난 채 뜨지 않게), 큰 담 덩어리만 잘린 만큼.
  - 예외: 풀·덩굴(이름에 grass·weed·ivy·vine), 길 자신(SM_Paths 의 R_*), 땅(SM_Terrain), 머리 위(통로 위 끝보다 높은 것).
  - 장면 소품(props_v10.json: 전봇대·반사경·자전거 등)은 지우지 않고 길 가장자리 쪽으로 밀어냄(이야기에 쓰는 물건).
  - 신사(SM_Shrine)·나무(SM_PlayTrees_preview)는 표에만 적음(도리이 기둥은 일부러, 나무는 줄기만 자르면 잎이 뜸).
결과: game10/data/finish/clear_report.json(무엇이 어디서 몇 개), 지운 삼각형은 sync 때마다 원본에서 다시 계산(결정적).
make_finish.py 가 블록아웃 자르기를 끝낸 뒤 이걸 부름(같은 _orig 원본 지킴 방식).
"""
import argparse, json, math, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import kit

WJ = os.path.join(ROOT, "docs/design/v10/world_v10.json")
DATA = os.path.join(ROOT, "game10/data")
WALK = {"lane", "stair", "sando", "shortcut", "bridge", "shop", "tunnel", "ustair"}   # 굴·지하 계단도(굴 안으로 들어온 옹벽 돌 — X4 출구)
STAIRY = {"stair", "sando"}
CELL = 0.1
LO, HI, LO_STAIR = 0.12, 1.95, 0.30
CAVE = {"tunnel", "ustair"}
MARGIN = 0.25           # 가장자리 25 cm 는 담·난간·연석 몫(살짝 기운 것까지 지우면 담이 토막 남)
MESHES = ("SM_Walls", "SM_Houses", "SM_Buildings", "SM_Shrine", "SM_Landmarks", "SM_PlayTrees_preview", "SM_Paths")
# SM_Houses·SM_Buildings·SM_Landmarks·SM_Shrine·SM_PlayTrees_preview 는 make_finish 의 fresh/mark 가 안 지키므로 여기서 지킴
REPORT_ONLY = ("SM_Shrine", "SM_PlayTrees_preview")   # 신사(도리이 기둥·금줄은 일부러 길 위)·나무(줄기만 자르면 잎이 뜸) → 표에만, 자리는 손으로
TUNNEL = ("W_tunnel", "W_portal")       # 굴 입구(동선 U1 등): 길 끝에 일부러 붙은 것 → 표에만(자르면 입구가 없어짐)
KEEP = ("grass", "weed", "ivy", "vine", "moss")


def in_poly(x, y, P):
    ins = False
    for (ax, ay), (bx, by) in zip(P, P[1:] + P[:1]):
        if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay): ins = not ins
    return ins


class Corridor:
    """길 통로를 0.1 m 격자에 그려 둠: 칸 → [(z 아래, z 위, 길 id)]."""

    def __init__(s, W, skip_paths=(), only=None):
        s.cells = {}
        s._paths = {P["id"]: P for P in W["paths"]}
        bnd = [tuple(p[:2]) for p in W["boundary"]]
        for P in W["paths"]:
            if P["kind"] not in WALK or P["id"] in skip_paths or P.get("host"): continue
            if only is not None and P["kind"] not in only: continue
            pts = np.asarray(P["pts"], float)
            if len(pts) < 2: continue
            hw = s._hw(P)
            if hw <= 0.1: continue
            lo = LO_STAIR if P["kind"] in STAIRY else LO
            hi = min(HI, float(P.get("clear") or HI)) if P["kind"] in CAVE else HI
            seg = kit.smooth(pts, 1) if P["kind"] not in STAIRY and len(pts) > 2 else pts
            for a, b in zip(seg, seg[1:]):
                L = float(np.hypot(*(b[:2] - a[:2])))
                if L < 1e-3: continue
                t = (b[:2] - a[:2]) / L; n = np.array([-t[1], t[0]])
                for u in np.arange(0, L + 1e-6, CELL / 2):
                    c = a + (b - a) * (u / L)
                    if not in_poly(c[0], c[1], bnd): continue
                    for v in np.arange(-hw, hw + 1e-6, CELL / 2):
                        q = c[:2] + n * v
                        k = (int(math.floor(q[0] / CELL)), int(math.floor(q[1] / CELL)))
                        band = (c[2] + lo, c[2] + hi, P["id"])
                        L_ = s.cells.setdefault(k, [])
                        for i, (z0, z1, pid) in enumerate(L_):
                            if pid == P["id"] or abs(z0 - band[0]) < 0.5:
                                L_[i] = (min(z0, band[0]), max(z1, band[1]), pid); break
                        else: L_.append(band)

    def line(s, pid):
        if not hasattr(s, "_lines"): s._lines = {}
        if pid not in s._lines:
            P = s._paths[pid]; pts = np.asarray(P["pts"], float)
            s._lines[pid] = kit.Line(kit.smooth(pts, 1) if P["kind"] not in STAIRY and len(pts) > 2 else pts)
        return s._lines[pid]

    @staticmethod
    def _hw(P):
        # 굴·지하 계단: 굴 벽 안쪽 전부(가장자리 몫 없음 — 굴 벽은 TUNNEL 재질이라 안 지움). 높이는 굴 천장(clear)까지
        return P["w"] / 2 + 0.02 if P["kind"] in CAVE else P["w"] / 2 - MARGIN

    def hw(s, pid):
        return s._hw(s._paths[pid])

    def _pack(s):
        """칸 사전 → 정렬된 열쇠 배열 + 띠 2개까지(빠른 찾기)."""
        ks = sorted(s.cells)
        s.K = np.array([i * 1000003 + j for i, j in ks], np.int64)
        s.B = np.full((len(ks), 2, 2), np.nan); s.Pid = np.full((len(ks), 2), "", object)
        for n, k in enumerate(ks):
            for m, (z0, z1, pid) in enumerate(s.cells[k][:2]): s.B[n, m] = (z0, z1); s.Pid[n, m] = pid

    def hit(s, X):
        """X (N,3) 설계 좌표 → 통로 안이면 길 id, 아니면 None 배열."""
        if not hasattr(s, "K"): s._pack()
        out = np.full(len(X), None, object)
        key = np.floor(X[:, 0] / CELL).astype(np.int64) * 1000003 + np.floor(X[:, 1] / CELL).astype(np.int64)
        i = np.clip(np.searchsorted(s.K, key), 0, len(s.K) - 1)
        ok = s.K[i] == key
        for m in (1, 0):
            z0 = s.B[i, m, 0]; z1 = s.B[i, m, 1]
            h = ok & (X[:, 2] > z0) & (X[:, 2] < z1)
            out[h] = s.Pid[i[h], m]
        return out


def tri_points(V, T):
    """삼각형마다 꼭짓점 3 + 무게중심 + 변 가운데 3 (큰 삼각형은 더 촘촘히) → (점들, 삼각형 번호)."""
    A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    pts = [A, B, C, (A + B + C) / 3, (A + B) / 2, (B + C) / 2, (C + A) / 2]
    idx = [np.arange(len(T))] * 7
    Lmax = np.maximum.reduce([np.linalg.norm(B - A, axis=1), np.linalg.norm(C - B, axis=1), np.linalg.norm(A - C, axis=1)])
    M = np.minimum(40, (Lmax / 0.15).astype(int))
    for m in np.unique(M[M >= 3]):                          # 큰 삼각형: 15 cm 간격 무게 격자(같은 m 끼리 한꺼번에)
        ks = np.where(M == m)[0]
        Wb = np.array([(i, j, m - i - j) for i in range(m + 1) for j in range(m + 1 - i)], float) / m
        Pm = np.einsum("wk,nkd->nwd", Wb, np.stack([A[ks], B[ks], C[ks]], 1)).reshape(-1, 3)
        pts.append(Pm); idx.append(np.repeat(ks, len(Wb)))
    return np.vstack(pts), np.concatenate(idx)


class Solid:
    """소품을 옮길 자리가 담·집·건물 속이 아닌지: 그 메시 표면 점을 0.1 m 칸 × 0.25 m 높이 칸에 찍어 둠 + 건물 바닥 윤곽(속 빈 집 안쪽)."""

    def __init__(s, W, names=("SM_Walls", "SM_Houses", "SM_Buildings")):
        import struct
        keys = []
        for nm in names:
            p = os.path.join(DATA, "mesh", nm + ".glb")
            if not os.path.exists(p): continue
            def grab(V, T, mname=""):
                if not mname.startswith(("R_", "T_")):
                    X, _ = tri_points(V, T)
                    keys.append(s._key(X))
                return np.zeros(len(T), bool)
            kit.cut_glb(p, grab, tri=True, dry=True)
        s.K = np.unique(np.concatenate(keys)) if keys else np.zeros(0, np.int64)
        s.polys = [np.asarray(b["poly"], float) for b in W.get("buildings", []) if b.get("poly")]

    @staticmethod
    def _key(X):
        i = np.floor(X[:, 0] / CELL).astype(np.int64); j = np.floor(X[:, 1] / CELL).astype(np.int64); k = np.floor(X[:, 2] / 0.25).astype(np.int64)
        return (i * 1000003 + j) * 4096 + (k + 2048)

    def hit(s, X):
        if len(s.K):
            q = s._key(X); i = np.clip(np.searchsorted(s.K, q), 0, len(s.K) - 1)
            if (s.K[i] == q).any(): return True
        for P in s.polys:
            x0, y0 = P.min(0) - 0.15; x1, y1 = P.max(0) + 0.15
            m = (X[:, 0] > x0) & (X[:, 0] < x1) & (X[:, 1] > y0) & (X[:, 1] < y1)
            if m.any() and any(in_poly(x, y, [tuple(v) for v in P]) for x, y in X[m][:, :2]): return True
        return False


def whole_parts(V, T, out, small=4.0):
    """잘린 삼각형이 속한 '조각'(꼭짓점을 1 mm 로 공유하는 삼각형 덩어리: 기둥 하나·가로대 하나·상자 하나)이
    대각선 small m 보다 작으면 통째로 지움 — 가로대·기둥이 칼로 자른 듯 토막 나 떠 있지 않게. 큰 담 덩어리는 잘린 만큼만."""
    q = np.round(V * 1000).astype(np.int64)
    _, vid = np.unique(q, axis=0, return_inverse=True); vid = vid.ravel()
    par = np.arange(vid.max() + 1)
    def find(a):
        r = a
        while par[r] != r: r = par[r]
        while par[a] != r: par[a], a = r, par[a]
        return r
    tv = vid[T]
    for a, b, c in tv:
        ra, rb, rc = find(a), find(b), find(c)
        par[rb] = ra; par[find(rc)] = ra
    root = np.array([find(v) for v in tv[:, 0]])
    hit_roots = np.unique(root[out])
    res = out.copy(); big = np.zeros(len(T), bool)
    for r in hit_roots:
        k = root == r
        P = V[T[k]].reshape(-1, 3)
        if np.linalg.norm(P.max(0) - P.min(0)) < small: res |= k
        else: big |= (k & out)
    return res, big


def push_out(cor, V, T, sel):
    """sel 삼각형의 정점 중 통로 안에 든 것을 길과 직각으로 통로 가장자리 밖(+1 cm)으로 옮김.
    같은 자리 정점(이웃 삼각형과 공유)은 같이 옮겨 틈이 안 생김. 벽면이 길 쪽으로 기울어 있던 것이 통로 끝선에 맞춰 섬."""
    Vn = V.copy()
    vi = np.unique(T[sel].ravel())
    h = cor.hit(V[vi])
    q = np.round(V * 1000).astype(np.int64)
    for v, pid in zip(vi, h):
        if pid is None: continue
        Ln = cor.line(pid)
        sx, off = Ln.project(V[v, :2]); n = Ln.nor(sx)[:2]
        lim = cor.hw(pid)
        d = (lim + 0.01) - abs(off)
        if d <= 0: continue
        sh = n * (1 if off >= 0 else -1) * d
        same = np.all(q[:, :2] == q[v, :2], axis=1)         # 같은 평면 자리(위아래 전부): 벽 밑 정점도 같이 옮겨 벽이 기울지 않게(벽 밑 삼각 틈 — 사용자 2차 지적)
        Vn[same, 0] = V[v, 0] + sh[0]; Vn[same, 1] = V[v, 1] + sh[1]
    return Vn


def scan(cor, path, report, dry):
    """glb 하나: 통로 안 삼각형 찾고(dry 가 아니면) 지움."""
    name = os.path.basename(path)[:-4]

    def tri_drop(V, T, mname=""):
        if name == "SM_Paths" and mname.startswith("R_"): return np.zeros(len(T), bool)
        if any(k in mname.lower() for k in KEEP): return np.zeros(len(T), bool)
        tun = mname.startswith(TUNNEL)
        X, I = tri_points(V, T)
        h = cor.hit(X)
        m = h != None
        out = np.zeros(len(T), bool); out[I[m]] = True
        Vn = None
        if out.any():
            out, big = whole_parts(V, T, out)
            if big.any():                                   # 큰 덩어리(담·집 벽): 자르면 톱니가 남음 → 걸린 정점을 통로 밖으로 밀어냄
                Vn = push_out(cor, V, T, big)
                out &= ~big
        for t, pid in zip(I[m], h[m]):
            if not out[t]: continue
            out_c = V[T[t]].mean(0)
            key = (name, mname, str(pid), int(out_c[0] // 3), int(out_c[1] // 3))
            r = report.setdefault(key, dict(mesh=name, mat=mname, path=str(pid), at=[0.0, 0.0, 0.0], n=0, _seen=set()))
            if t in r["_seen"]: continue
            r["_seen"].add(t); r["n"] += 1; r["at"] = [r["at"][i] + float(out_c[i]) for i in range(3)]
        if tun: return np.zeros(len(T), bool)
        return (out, Vn) if Vn is not None else out
    return kit.cut_glb(path, tri_drop, tri=True, dry=dry)


def props_move(W, cor, dry):
    """장면 소품이 통로에 들어오면 지우지 않고 가장 가까운 길 가장자리 쪽으로 밀어냄(길과 직각, 통로 밖까지).
    game10/data/props_v10.json(sync 결과)을 고쳐 씀 — 원본은 make_props.py 몫이라 안 건드림. 높이는 땅 높이 차만큼 따라감."""
    fp = os.path.join(DATA, "props_v10.json")
    if not os.path.exists(fp): return []
    import make_finish as mf
    if not dry: mf.fresh(fp)                             # 이미 밀어 둔 판이면 원본으로 되돌린 뒤 다시(여러 번 돌려도 같음)
    pj = json.load(open(fp, encoding="utf-8"))
    sizes = {k: v.get("size_m") for k, v in (pj["props"].items() if isinstance(pj["props"], dict) else pj["props"])}
    paths = {P["id"]: P for P in W["paths"]}
    H = np.load(os.path.join(DATA, "height.npy")); hj = json.load(open(os.path.join(DATA, "height.json")))
    g = lambda x, y: float(H[int(np.clip(round((y - hj["y0"]) / hj["step"]), 0, H.shape[0] - 1)), int(np.clip(round((x - hj["x0"]) / hj["step"]), 0, H.shape[1] - 1))])

    def foot(x, y, z, sz, yaw):
        X = []
        for a in np.linspace(-0.5, 0.5, 5):
            for b in np.linspace(-0.5, 0.5, 5):
                for c in (0.15, 0.5, 0.9):
                    dx, dy = a * sz[0], b * sz[1]
                    X.append([x + dx * math.cos(yaw) - dy * math.sin(yaw), y + dx * math.sin(yaw) + dy * math.cos(yaw), z + c * min(sz[2], 1.9)])
        return np.asarray(X)
    moved = []
    solid = Solid(W)                                   # 담·집 속으로 밀어 넣지 않게(자르고 난 뒤 메시로)
    # 샛길·숨은 길(informal, 지붕 위 자리 빼고)도 밀어 넣을 자리에서 뺌 — 2026-12-11 검수: L12 전봇대·開閉器가 ROJI00 입구 한가운데로 밀려 있었음
    INF = [(np.asarray(P["pts"], float), P["w"] / 2 + 0.15) for P in W["paths"] if P["kind"] == "informal" and not P.get("host")]
    def on_informal(F):
        for Q, r in INF:
            for a, b in zip(Q, Q[1:]):
                d = b[:2] - a[:2]; L2 = float(d @ d) or 1e-9
                t = np.clip(((F[:, :2] - a[:2]) @ d) / L2, 0, 1)
                near = np.hypot(*(F[:, :2] - (a[:2] + t[:, None] * d)).T) < r
                zq = a[2] + t * (b[2] - a[2])
                if (near & (np.abs(F[:, 2] - zq) < 2.0)).any(): return True
        return False
    for pl in pj["place"]:
        x, y, z = pl["xyz_m"]
        sz = sizes.get(pl["prop"]) or [0.5, 0.5, 1.0]
        if sz[2] < 0.15: continue                         # 바닥에 붙은 것(배수 덮개 등)은 걸림 아님
        yaw = math.radians(pl.get("yaw_ue", 0.0))
        h = cor.hit(foot(x, y, z, sz, yaw))
        if not (h != None).any(): continue
        pid = str(h[h != None][0])
        best = None                                       # 가까운 빈자리: 0.2 m 간격 고리(최대 3 m) × 24 방향, 가장 덜 옮기는 곳
        for rad in np.r_[np.arange(0.2, 3.01, 0.2), np.arange(3.4, 6.01, 0.4)]:      # 3 m 안이 막히면 6 m 까지
            for k in range(24):
                ang = 2 * math.pi * k / 24
                nx, ny = x + rad * math.cos(ang), y + rad * math.sin(ang)
                nz = z + (g(nx, ny) - g(x, y))
                gs = [g(nx + dx, ny + dy) for dx in (-0.6, 0.0, 0.6) for dy in (-0.6, 0.0, 0.6)]
                if max(gs) - min(gs) > 0.35: continue      # 벼랑·옹벽 끝은 안 됨(전봇대가 돌담 위에 떠 있었음, 사용자 2026-12-10 竹林)
                F = foot(nx, ny, nz, sz, yaw)
                if not (cor.hit(F) != None).any() and not solid.hit(F[F[:, 2] > nz + 0.25]) and not on_informal(F): best = (nx, ny, nz, rad); break
            if best: break
        rec = dict(prop=pl["prop"], scene=pl.get("scene"), path=pid, frm=[round(x, 2), round(y, 2)])
        if best is None:
            rec["still"] = True                           # 3 m 안에 빈자리 없음(길 폭보다 큰 것) → 맥에서 손으로
        else:
            nx, ny, nz, step = best
            rec.update(to=[round(nx, 2), round(ny, 2)], moved_m=round(float(step), 2))
            if not dry:
                pl["xyz_m"] = [round(nx, 3), round(ny, 3), round(nz, 3)]
                pl["ue_cm"] = [round(nx * 100, 1), round(-ny * 100, 1), round(nz * 100, 1)]
                pl["note"] = (pl.get("note") or "") + " [clear_paths: 길 통로 밖으로 %.1f m]" % step
        moved.append(rec)
    if not dry:
        json.dump(pj, open(fp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        mf.mark(fp)
    return moved


def main(dry=False, skip_paths=()):
    W = json.load(open(WJ, encoding="utf-8"))
    cor = Corridor(W, skip_paths)
    report, props = {}, []
    st = {}
    import make_finish as mf
    for nm in MESHES:
        p = os.path.join(DATA, "mesh", nm + ".glb")
        if nm not in ("SM_Terrain", "SM_Paths", "SM_Walls") and not dry and nm not in REPORT_ONLY: mf.fresh(p)
        if os.path.exists(p): st[nm] = scan(cor, p, report, dry or nm in REPORT_ONLY)
    # 마감 조각도 굴 안만(골목 마감 길판이 굴 출구 계단 위로 덮이는 것 — X4 → L12). 마감 glb 는 make_finish 가 매번 새로 씀
    cave = Corridor(W, skip_paths, only=CAVE)
    import glob
    for p in sorted(glob.glob(os.path.join(DATA, "finish", "SM_Finish_*.glb"))):
        r_ = scan(cave, p, report, dry)
        if r_: st[os.path.basename(p)[:-4]] = r_
    props = props_move(W, cor, dry)
    items = []
    for r in report.values():
        r.pop("_seen"); r["at"] = [round(v / r["n"], 2) for v in r["at"]]; items.append(r)
    items.sort(key=lambda r: -r["n"])
    by = {}
    for r in items: by[(r["mesh"], r["mat"])] = by.get((r["mesh"], r["mat"]), 0) + r["n"]
    out = dict(rule="길 폭/2−%.2f m 안, 바닥+%.2f(계단 %.2f)~%.2f m" % (MARGIN, LO, LO_STAIR, HI), dry=dry,
               by_material=[dict(mesh=k[0], mat=k[1], tris=v) for k, v in sorted(by.items(), key=lambda kv: -kv[1])],
               spots=items, props_moved=props, removed=st)
    if not dry:
        for nm in MESHES:
            if nm not in ("SM_Terrain", "SM_Paths", "SM_Walls") and nm not in REPORT_ONLY: mf.mark(os.path.join(DATA, "mesh", nm + ".glb"))
    os.makedirs(os.path.join(DATA, "finish"), exist_ok=True)
    json.dump(out, open(os.path.join(DATA, "finish", "clear_report.json"), "w"), ensure_ascii=False, indent=1)
    print("[clear] 통로 칸 %d, 걸린 곳 %d(삼각형 %d), 옮길 소품 %d, %s" % (len(cor.cells), len(items), sum(r["n"] for r in items), len(props),
                                                         "찾기만" if dry else "지움 %s(신사·나무는 표에만)" % {k: v for k, v in st.items() if k not in REPORT_ONLY}))
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    main(a.dry)
