"""비공식 길(탐험 길) 계획 — 집 사이 틈·남의 마당·석축·낮은 지붕·뛰어내리기.

world.py 가 집을 다 놓은 뒤 부름. 결정적(무작위 없음).
생각:
  - 공식 길(paths)은 누구나 아는 길. 비공식 길은 '안 보이게 숨은' 짧은 길 → 찾으면 보상.
  - 하지만 너무 좋으면 또 고속도로가 됨 → 고른 뒤 '탐험가 그래프'(공식 + 비공식)로 경로 쌍 점유율을 다시 재고,
    한 비공식 길이 SHARE_MAX % 를 넘으면 뺌(또는 내려가기만 되는 길로 남김).
  - 한쪽 통행: 1.8 m 넘게 뛰어내리는 곳은 내려가기만 됨(oneway).

결과(PATHS 에 src="INF", kind="informal"):
  how[]   : 지나는 방식 (隙間·庭先·石垣·屋根伝い·飛び降り·河原·線路脇·藪)
  cue     : 입구를 알아보는 표시(플레이어가 발견하는 단서)
  cost    : 체감 길이(오르기·좁음 벌점 포함) / saves: 공식 길보다 줄어드는 거리
  oneway  : True 면 a → b 로만(뛰어내리기)
"""
import heapq, math, copy
import numpy as np
from matplotlib.path import Path

MAX_COST = 50.0      # 비공식 길 하나 최대 체감 길이
MIN_SAVE = 10.0      # 공식 길보다 이만큼은 줄어야 '지름길'
MIN_RATIO = 1.6      # 공식 / 비공식 비율
N_MAX = 28
SHARE_MAX = 10.0     # 탐험가 그래프에서 한 비공식 길이 지나는 경로 쌍 % 상한
PORT_STEP = 3.0
CLIMB_UP = 1.9       # 한 칸에서 오를 수 있는 높이(손 짚고)
DROP_DOWN = 2.4      # 뛰어내릴 수 있는 높이(walk 飛び降り 2.5 안, 예전 2.8)
FALL_OK = 0.8        # 칸 사이 이보다 높이 떨어지면 飛び降り 길(walk FALL_OK 1.0 — 실제 조성 단은 격자보다 조금 더 높게 나옴)
# 걷기 검사로 찾은 '격자로는 안 보이는 막힘'(실제 조성의 높은 옹벽 + 펜스, 집 기초) — 둘레 r m 는 안 지남(2026-12-11)
#   (x, y, r, 무엇)
INF_BAN = [(148.1, 101.5, 1.6, "SA 마당 RC 옹벽 3.9 m + 펜스"), (149.1, 60.6, 1.6, "학교 뒤 間知石 단 3.1 m + 펜스"),
           (128.7, 166.5, 1.2, "L26 밑 집 계단·모서리 돌"), (125.3, 162.0, 1.2, "집 기초 틈"),
           (188.5, 142.8, 1.2, "T3 서쪽 마당 담 위로 올라탐(3.6 m 낙차)"), (200.5, 164.6, 1.0, "L26 밑 담 갓 위"),
           (241.1, 120.6, 1.2, "역 앞 차양 밑 단(돌계단 머리 막힘)"), (125.1, 175.5, 1.2, "L26 위 間知石 두 겹"), (186.7, 103.2, 1.0, "L6 옆 집 기초"),
           # 2026-12-11 검수: 옹벽 오르는 돌계단(make_meshes _climb_stair)이 아래 골목·차도로 2~3 m 튀어나오던 자리
           (170.1, 96.4, 1.0, "LC 옆 옹벽 2.3 m"), (227.3, 98.2, 1.0, "L5·상점길 옆 옹벽 2.5 m"), (178.7, 172.6, 1.0, "L26 옆 間知石 1.6 m"), (147.7, 158.4, 1.0, "L22 옆 間知石 1.3 m"),
           (118.6, 156.4, 0.9, "T9·H053 사이 1.5 m 틈, T9 처마 밑 1.6 m(방공호 뺀 뒤 새 길)")]
PORT_KINDS_LN = ("lane", "plaza", "shop", "road", "stair")
PORT_KINDS_CN = ("lane", "stair")

CUE = {
    "隙間": "고양이가 드나드는 틈, 벽에 기대 둔 빨래 장대",
    "庭先": "반쯤 열린 나무 쪽문, 빈 개집·화분 줄",
    "石垣": "이끼가 벗겨진 돌 발판 자국, 박힌 쇠말뚝",
    "屋根伝い": "지붕 위 화분·에어컨 실외기 발판",
    "飛び降り": "아래에 쌓인 낡은 매트·빈 상자",
    "河原": "물가로 난 발자국, 버려진 자전거",
    "線路脇": "펜스 밑 흙이 파인 구멍",
    "藪": "풀이 눌린 짐승길, 빨간 리본",
}

def _rdp(pts, eps):
    if len(pts) < 3: return pts
    a, b = np.array(pts[0][:2]), np.array(pts[-1][:2]); ab = b - a; L = np.hypot(*ab) or 1e-9
    d = [abs(ab[0] * (p[1] - a[1]) - ab[1] * (p[0] - a[0])) / L for p in pts[1:-1]]
    i = int(np.argmax(d)) + 1
    if d[i - 1] > eps or abs(pts[i][2] - (pts[0][2] + (pts[-1][2] - pts[0][2]) * i / (len(pts) - 1))) > 0.6:
        return _rdp(pts[:i + 1], eps)[:-1] + _rdp(pts[i:], eps)
    return [pts[0], pts[-1]]

def _proj_s(pts, p):
    """2D 꺾은선 위 투영 위치(호 길이)."""
    best, s0 = (1e9, 0.0), 0.0
    for a, b in zip(pts, pts[1:]):
        vx, vy = b[0] - a[0], b[1] - a[1]; L2 = vx * vx + vy * vy or 1e-9; L = math.sqrt(L2)
        t = max(0.0, min(1.0, ((p[0] - a[0]) * vx + (p[1] - a[1]) * vy) / L2))
        d = math.hypot(a[0] + vx * t - p[0], a[1] + vy * t - p[1])
        if d < best[0]: best = (d, s0 + t * L)
        s0 += L
    return best[1]

CLR = 0.45        # 비공식 길 가운데 선 ↔ 집 벽 최소 거리(걷기 검사 2026-12-09: 몸 0.19~0.3 + 기초·물받이 0.15)
CLR_MIN = 0.32    # 두 집 사이 틈이 이보다 좁으면(틈 < 0.64 m) 옆걸음으로도 못 지나감 → 보고


def _poly_near(p, P):
    """점 p 에서 다각형 P 둘레의 가장 가까운 점, 부호 있는 거리(안 = 음수)."""
    best = (1e9, None)
    for k in range(len(P)):
        a, b = P[k], P[(k + 1) % len(P)]; ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab + 1e-12), 0, 1); q = a + ab * t
        d = float(np.hypot(*(p - q)))
        if d < best[0]: best = (d, q)
    inside = Path(P).contains_point(tuple(p))
    return (-best[0] if inside else best[0]), best[1]


def clear_houses(paths, BUILD):
    """비공식 길(1 m 격자에서 찾은 선)이 집 벽에 0.1 m 로 붙어 지나가던 것을 벽에서 CLR 만큼 띄움.
    두 집 사이 틈이면 틈 가운데로. 끝점(공식 길 위 항구)은 집 안이 아니면 그대로."""
    polys = [(b["id"], np.asarray(b["poly"], float)) for b in BUILD]
    boxes = [(bid, P, P.min(0) - 2, P.max(0) + 2) for bid, P in polys]
    tight = []
    for inf in paths:
        host = inf.get("host") if inf.get("purpose") == "roof" else None
        pts = [np.asarray(p, float) for p in inf["pts"]]
        dense = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(math.dist(a[:2], b[:2]) / 0.4))
            dense += [a + (b - a) * t / n for t in range(1, n + 1)]
        out = []; worst = 9.0
        last = len(dense) - 1
        for k, p in enumerate(dense):
            xy = p[:2].copy()
            if host is not None and k == last: out.append(p); continue
            for _ in range(6):
                near = []
                for bid, P, lo, hi in boxes:
                    if bid == host or not (lo[0] <= xy[0] <= hi[0] and lo[1] <= xy[1] <= hi[1]): continue
                    d, q = _poly_near(xy, P)
                    if d < CLR: near.append((d, q, bid))
                if not near: break
                near.sort(key=lambda t: t[0])
                d, q, bid = near[0]
                v = xy - q; L = float(np.hypot(*v))
                nrm = (v / L if L > 1e-6 else np.zeros(2)) * (1 if d >= 0 else -1)
                if L < 1e-6:   # 정확히 벽 위: 다각형 가운데 반대쪽으로
                    P = dict((i, P) for i, P in polys)[bid]; c = P.mean(0); nrm = (xy - c) / (np.hypot(*(xy - c)) + 1e-9)
                other = [t for t in near[1:] if t[2] != bid]
                if other:   # 두 집 사이: 두 벽의 가운데
                    d2, q2, _ = other[0]
                    xy = (q + q2) / 2; worst = min(worst, float(np.hypot(*(q - q2))) / 2); break
                xy = q + nrm * CLR
            if (k == 0 or k == last) and host is None:
                inb = any(Path(P).contains_point(tuple(p[:2])) for _, P in polys)
                if not inb: xy = p[:2]
            out.append(np.array([xy[0], xy[1], p[2]]))
        def ok_line(a, b):
            n = max(1, int(math.dist(a[:2], b[:2]) / 0.1))
            for t in range(n + 1):
                x = a[:2] + (b[:2] - a[:2]) * t / n
                for bid, P, lo, hi in boxes:
                    if bid == host or not (lo[0] <= x[0] <= hi[0] and lo[1] <= x[1] <= hi[1]): continue
                    if _poly_near(x, P)[0] < min(CLR, worst) - 0.06: return False
            return True
        def push(xy):
            for _ in range(6):
                near = []
                for bid, P, lo, hi in boxes:
                    if bid == host or not (lo[0] <= xy[0] <= hi[0] and lo[1] <= xy[1] <= hi[1]): continue
                    d, q = _poly_near(xy, P)
                    if d < CLR: near.append((d, q, bid))
                if not near: return xy
                near.sort(key=lambda t: t[0]); d, q, bid = near[0]
                if len(near) > 1 and near[1][2] != bid: return (q + near[1][1]) / 2
                v = xy - q; L = float(np.hypot(*v))
                if L < 1e-6: return xy
                xy = q + v / L * (1 if d >= 0 else -1) * CLR
            return xy
        # 모퉁이 돌기: 두 점 사이 선이 집 모서리를 자르면 가운데 점을 밀어 넣음
        for _ in range(5):
            new = [out[0]]; ch = False
            for a, b in zip(out, out[1:]):
                if not ok_line(a, b) and math.dist(a[:2], b[:2]) > 0.1:
                    m = (a + b) / 2; m[:2] = push(m[:2].copy()); new.append(m); ch = True
                new.append(b)
            out = new
            if not ch: break
        # 다시 줄이기(벽 거리 지키며)
        simp = [out[0]]; i = 0
        while i < len(out) - 1:
            j = len(out) - 1
            while j > i + 1 and not (ok_line(out[i], out[j]) and _flat(out, i, j)): j -= 1
            simp.append(out[j]); i = j
        inf["pts"] = [tuple(round(float(v), 2) for v in p) for p in simp]
        if worst < CLR: inf["min_clear"] = round(worst, 2)
        if worst < CLR_MIN: tight.append((inf["id"], round(worst * 2, 2)))
    return dict(dist=CLR, too_tight=tight)


def _flat(out, i, j):
    """i~j 를 한 줄로 줄여도 높이(오르기·뛰어내리기 자리)가 0.3 m 넘게 안 바뀌나 + 0.3 m 넘게 안 벗어나나."""
    a, b = out[i], out[j]; L = max(math.dist(a[:2], b[:2]), 1e-6)
    for k in range(i + 1, j):
        p = out[k]; t = np.clip(((p[:2] - a[:2]) @ (b[:2] - a[:2])) / (L * L), 0, 1)
        if abs(p[2] - (a[2] + (b[2] - a[2]) * t)) > 0.3: return False
        if np.hypot(*(p[:2] - (a[:2] + (b[:2] - a[:2]) * t))) > 0.3: return False
    return True


def run(Wm, Z):
    GX, GY, gx, gy = Wm.GX, Wm.GY, Wm.gx, Wm.gy
    H_, W_ = GX.shape
    ground0 = np.vectorize(Wm.ground)(GX, GY)
    # 빈 땅은 매끈한 비탈이 아니라 석축으로 쌓은 단(段). 단 높이는 곳마다 다름: 보통 1.5 m(손 짚고 오름), 군데군데 2.4 m(못 오름 → 뛰어내리기만).
    STEPH = np.where(np.sin(GX / 11.0 + GY / 7.0) > 0.55, 2.4, 1.5)
    ground = np.round(ground0 / STEPH) * STEPH
    PG = getattr(Wm, "PREG", None)
    if PG is not None:                      # 조성 미리보기: 단(pad)·길 칸은 실제 조성 높이
        gk = PG.sample(GX, GY, PG.kind); gz = PG.sample(GX, GY)
        ground = np.where(gk >= 2, gz, ground)

    # ---- 1. 건물: 4 부분칸으로 막힘 정도 / 낮은 지붕(걸을 수 있음)
    roof_ok = {}
    for b in Wm.BUILD:
        if b["src"] != "LOT" or b["floors"] > 2: continue
        zmax = max(Wm.ground(*p) for p in b["poly"])
        if PG is not None:
            # 지붕에 오를 수 있나 = 집 둘레 0.6~2.5 m 안 단·길(걸을 수 있는 조성면) 중 가장 높은 곳에서 1.6 m 안
            # (비탈 아래 집 지붕이 위 골목 높이와 비슷해지는 감천마을 꼴)
            from matplotlib.path import Path as _P
            import grade as _g
            Pin, Pout = _P(_g._expand(b["poly"], 0.6)), _P(_g._expand(b["poly"], 2.5))
            P0 = np.asarray(b["poly"], float); lo, hi = P0.min(0) - 2.6, P0.max(0) + 2.6
            m = (PG.GX >= lo[0]) & (PG.GX <= hi[0]) & (PG.GY >= lo[1]) & (PG.GY <= hi[1])
            js, is_ = np.nonzero(m)
            pts = np.c_[PG.GX[js, is_], PG.GY[js, is_]]
            ring = Pout.contains_points(pts) & ~Pin.contains_points(pts) & (PG.kind[js, is_] >= 2) & ~PG.bmask[js, is_]
            if ring.any(): zmax = max(zmax, float(PG.H[js, is_][ring].max()))
        if b["top"] <= zmax + 1.9: roof_ok[b["id"]] = b["top"]          # 손 짚고 오를 수 있는 높이(CLIMB_UP)
    nblk = np.zeros(GX.shape, int); fx = np.zeros(GX.shape); fy = np.zeros(GX.shape)
    roofz = np.full(GX.shape, np.nan)
    for ox, oy in ((-0.25, -0.25), (0.25, -0.25), (-0.25, 0.25), (0.25, 0.25)):
        for b in Wm.BUILD:
            xs = [p[0] for p in b["poly"]]; ys = [p[1] for p in b["poly"]]
            i0 = max(0, int(min(xs) - gx[0]) - 1); i1 = min(W_, int(max(xs) - gx[0]) + 2)
            j0 = max(0, int(min(ys) - gy[0]) - 1); j1 = min(H_, int(max(ys) - gy[0]) + 2)
            if i1 <= i0 or j1 <= j0: continue
            sx, sy = GX[j0:j1, i0:i1] + ox, GY[j0:j1, i0:i1] + oy
            m = Path(b["poly"]).contains_points(np.c_[sx.ravel(), sy.ravel()]).reshape(sx.shape)
            if b["id"] in roof_ok:
                r = roofz[j0:j1, i0:i1]; r[m] = roof_ok[b["id"]]
            else:
                nblk[j0:j1, i0:i1] += m
    SUBS = ((-0.25, -0.25), (0.25, -0.25), (-0.25, 0.25), (0.25, 0.25))
    tight = (nblk > 0) & (nblk < 4)
    # 좁은 칸은 비어 있는 부분칸 가운데를 지나게(벽에 붙지 않게)
    off = {}
    allp = [Path(b["poly"]) for b in Wm.BUILD if b["id"] not in roof_ok]
    for j, i in np.argwhere(tight):
        fr = [(ox, oy) for ox, oy in SUBS if not any(p.contains_point((gx[i] + ox, gy[j] + oy)) for p in allp)]
        if fr: off[(j, i)] = (sum(o[0] for o in fr) / len(fr), sum(o[1] for o in fr) / len(fr))
    onroof = ~np.isnan(roofz) & (nblk == 0)
    Z_ = np.where(onroof, roofz, ground)
    passable = Wm.INSIDE & ~Wm.STATIC & (nblk < 4) & (Wm.DPATH >= 0.3)
    # 시선·경내 쪽 참도 숲 옆으로는 안 감(돌계단 자체가 지름길 되지 않게)
    passable &= Wm.DSANDO >= 2.6
    # 굴·지하 계단 입구(portal) 둘레는 안 지남: 입구 벽(W_portal)·옹벽이 가로막음(걷기 검사 INF04·INF05, 2026-12-11)
    for bx_, by_, br_, _w in INF_BAN: passable &= np.hypot(GX - bx_, GY - by_) > br_
    if PG is not None:
        import grade as _gr
        for t_ in _gr._tunnels(PG, Wm.PATHS, Wm.BUILD):
            for p_ in t_["portals"]:       # 미리보기 입구는 실제보다 바깥에 잡힘(실제 조성에서 1.5 m 쯤 안으로) → 입구 뒤 2.5 m 까지 캡슐로 비움
                ax_, ay_ = p_["at"]; dx_, dy_ = p_["dir"]
                tt_ = np.clip((GX - ax_) * -dx_ + (GY - ay_) * -dy_, -0.5, 2.5)
                passable &= np.hypot(GX - (ax_ - dx_ * tt_), GY - (ay_ - dy_ * tt_)) > t_["w"] / 2 + 1.5
    rail_near = np.abs(GY - Wm.RY) < 7.5; river_near = np.abs(GY - Wm.YC) < 6.5
    far_path = Wm.DPATH > 3.5

    # ---- 2. 항구(공식 길 옆 칸) — 어느 길의 어디(호 길이)인지
    elems = {}
    for i, l in Z.LN.items():
        if i == "SANDO" or l["kind"] not in PORT_KINDS_LN: continue
        a, b = l["play"]
        pts = [Z.lane_pt(i, a)] + [p for p in l["pts"] if a < p[0] < b] + [Z.lane_pt(i, b)] if "z" in l else l["pts"]
        nodes = [(_proj_s(pts, Z.lane_pt(i, x)), Z.node(i, x)) for x in sorted(Z.JX.get(i, ())) if a - 0.01 <= x <= b + 0.01]
        elems[i] = (pts, l["w"] / 2, nodes)
    for c in Z.CN:
        if c["kind"] not in PORT_KINDS_CN or c["oneway"] or c["id"] in ("SK", "UK", "UL"): continue   # 경내 문·裏参道 쪽문 주변은 항구 아님
        pts = c["pts"]; L = _proj_s(pts, pts[-1])
        elems[c["id"]] = (pts, c["w"] / 2, [(0.0, Z.ept(c["a"])[0]), (L, Z.ept(c["b"])[0])])
    port = {}   # (j,i) -> (elem, s, z)
    best = np.full(GX.shape, 9.0)
    for e, (pts, hw, nodes) in elems.items():
        if not nodes: continue
        D = Wm.dist_to_paths([(pts, hw)])
        cand = np.argwhere((D >= 0.3) & (D < 1.4) & passable & (D < best) & (nblk == 0))
        for j, i in cand:
            p = (gx[i], gy[j]); s = _proj_s(pts, p)
            # 길 높이와 칸 높이가 맞아야(다리·굴 옆은 항구 아님)
            k = min(range(len(pts) - 1), key=lambda k: Z.seg_dist(p, pts[k][:2], pts[k + 1][:2]))
            pz = pts[k][2] if len(pts[k]) > 2 else ground[j, i]
            if abs(Z_[j, i] - pz) > 1.3: continue
            port[(j, i)] = (e, s, pz); best[j, i] = D[j, i]

    # ---- 3. 공식 거리: 노드 간 전쌍 최단
    NODES = sorted({n for _, _, ns in elems.values() for _, n in ns})
    DG = {n: Z.dijkstra(n)[0] for n in NODES}
    def offi(pa, pb):
        ea, sa, _ = pa; eb, sb, _ = pb
        best_ = abs(sa - sb) if ea == eb else 1e9
        for su, u in elems[ea][2]:
            du = abs(sa - su); Du = DG[u]
            for sv, v in elems[eb][2]:
                if v in Du: best_ = min(best_, du + Du[v] + abs(sb - sv))
        return best_

    # ---- 4. 비공식 찾기(방향 있는 다익스트라, 칸 사이 높이차로 오르기/뛰어내리기)
    NB = [(-1, 0, 1.0), (1, 0, 1.0), (0, -1, 1.0), (0, 1, 1.0), (-1, -1, 1.414), (-1, 1, 1.414), (1, -1, 1.414), (1, 1, 1.414)]
    def step_cost(j, i, jj, ii, d):
        dz = Z_[jj, ii] - Z_[j, i]
        if dz > CLIMB_UP or -dz > DROP_DOWN: return None
        c = d + 1.6 * max(dz, 0) + 0.3 * max(-dz, 0)
        if tight[jj, ii]: c += 0.8
        if onroof[jj, ii] != onroof[j, i]: c += 2.5
        if dz > 1.0: c += 2.0
        return c
    def search(src):
        D = {src: 0.0}; prev = {}; q = [(0.0, src)]; hits = {}
        se = port[src][0]
        while q:
            d, (j, i) = heapq.heappop(q)
            if d > D[(j, i)] or d > MAX_COST: continue
            pp = port.get((j, i))
            if pp and pp[0] != se and d > 0:
                if pp[0] not in hits or d < hits[pp[0]][0]: hits[pp[0]] = (d, (j, i))
                continue   # 다른 길에 닿으면 거기서 멈춤
            for dj, di, dd in NB:
                jj, ii = j + dj, i + di
                if not (0 <= jj < H_ and 0 <= ii < W_) or not passable[jj, ii]: continue
                if dj and di and not (passable[j + dj, i] or passable[j, i + di]): continue
                c = step_cost(j, i, jj, ii, dd)
                if c is None: continue
                nd = d + c
                if nd < D.get((jj, ii), 1e18): D[(jj, ii)] = nd; prev[(jj, ii)] = (j, i); heapq.heappush(q, (nd, (jj, ii)))
        return hits, prev
    # 항구 표본: 같은 길에서 PORT_STEP m 마다 하나
    seen = set(); srcs = []
    for (j, i), (e, s, z) in sorted(port.items(), key=lambda kv: (kv[1][0], kv[1][1], kv[0])):
        side = 1 if gy[j] > np.interp(gx[i], [p[0] for p in elems[e][0]], [p[1] for p in elems[e][0]]) else -1
        key = (e, int(s // PORT_STEP), side)
        if key in seen: continue
        seen.add(key); srcs.append((j, i))
    cands = []
    for src in srcs:
        hits, prev = search(src)
        for e2, (cost, dst) in hits.items():
            o = offi(port[src], port[dst])
            if o - cost < MIN_SAVE or o < MIN_RATIO * cost: continue
            cells = [dst]
            while cells[-1] in prev: cells.append(prev[cells[-1]])
            cells = cells[::-1]
            if len(cells) < 4: continue
            cands.append(dict(src=src, dst=dst, cost=cost, offi=o, cells=cells))
    roof_cands = sum(1 for c in cands if any(onroof[j, i] for j, i in c["cells"]))
    # 오르는 쪽과 내려가는 쪽 둘 다 같은 길이면 하나로(가역성은 아래에서)
    # 지붕 타기는 이 동네(비탈 골목)의 얼굴이라 먼저(절약 거리 +14 m 로 셈)
    cands.sort(key=lambda c: (-(c["offi"] - c["cost"] + (14.0 if any(onroof[j, i] for j, i in c["cells"]) else 0.0)), c["cost"], c["src"]))

    # ---- 5. 고르기: 서로 겹치지 않게, 같은 (길, 길) 쌍은 하나
    # ---- 4b. 路地奥の山道 (zone.ROJI: 손설계) — 입구에서 꺾인 뒤가 안 보이는지 검사
    allb = [Path(b.get("lot", b["poly"])) for b in Wm.BUILD]   # 직사각형 アパート 마당은 필지로(틈길이 마당을 가로지르지 않게)
    fences = [(p[:2], q[:2]) for fz in Z.ROJI_FENCES for p, q in zip(fz["pts"], fz["pts"][1:])]
    def _x(p1, p2, q1, q2):
        d = (p2[0] - p1[0]) * (q2[1] - q1[1]) - (p2[1] - p1[1]) * (q2[0] - q1[0])
        if abs(d) < 1e-9: return False
        t = ((q1[0] - p1[0]) * (q2[1] - q1[1]) - (q1[1] - p1[1]) * (q2[0] - q1[0])) / d
        u = ((q1[0] - p1[0]) * (p2[1] - p1[1]) - (q1[1] - p1[1]) * (p2[0] - p1[0])) / d
        return 0 < t < 1 and 0 <= u <= 1
    def los_xy(a, b):
        if any(_x(a, b, q1, q2) for q1, q2 in fences): return False
        n = int(math.dist(a, b) / 0.3) + 1
        for t in range(1, n):
            p = (a[0] + (b[0] - a[0]) * t / n, a[1] + (b[1] - a[1]) * t / n)
            if any(pb.contains_point(p) for pb in allb): return False
        return True
    roji_inf, roji_gaps = [], []
    roji_used = np.zeros(GX.shape, bool)
    for r in Z.ROJI:
        pts = r["pts"]; M = pts[0]
        eye = (M[0], M[1] - 1.2)   # 아래 골목 가운데쯤 선 사람 눈
        samp = []
        for p, q in zip(pts[2:], pts[3:]):   # 꺾인 뒤(B 이후)
            n = max(1, int(math.dist(p[:2], q[:2]) / 0.5))
            samp += [(p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n) for k in range(n)]
        hidden = 1 - sum(los_xy(eye, s_) for s_ in samp) / max(1, len(samp))
        # 위 출구에서 내려다볼 때도
        E = pts[-1]; eye2 = (E[0], E[1] + 1.2)
        samp2 = []
        for p, q in zip(pts[:3], pts[1:4]):
            n = max(1, int(math.dist(p[:2], q[:2]) / 0.5))
            samp2 += [(p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n) for k in range(n)]
        hidden2 = 1 - sum(los_xy(eye2, s_) for s_ in samp2) / max(1, len(samp2))
        el, eh = elems[r["lo"]], elems[r["hi"]]
        sa, sb = _proj_s(el[0], M), _proj_s(eh[0], E)
        L_ = sum(math.dist(p, q) for p, q in zip(pts, pts[1:])); cost = L_ * 1.35 + 2.0
        o = offi((r["lo"], sa, M[2]), (r["hi"], sb, E[2]))
        for p in pts:
            j = int(round(p[1] - gy[0])); i = int(round(p[0] - gx[0]))
            if 0 <= j < H_ and 0 <= i < W_: roji_used[max(0, j - 1):j + 2, max(0, i - 1):i + 2] = True
        roji_gaps.append(dict(id=r["id"], lane=r["lo"], x=r["x_lo"], status="산길로 이어짐", trail=r["id"], hidden=round(hidden, 2), hidden_from_top=round(hidden2, 2)))
        roji_inf.append(dict(id=r["id"], src="INF", kind="informal", name="路地口 → 꺾인 숨은 산길 (" + r["lo"] + " → " + r["hi"] + ")", w=1.1, clear=None,
                             pts=[tuple(p) for p in pts], host=None, how=r["how"], hows=r["how"].split("·"), spot=None, a=r["id"] + ":a", b=r["id"] + ":b",
                             oneway=False, on_a=[r["lo"], round(float(sa), 1)], on_b=[r["hi"], round(float(sb), 1)], cost=round(cost, 1), offi=round(o, 1),
                             saves=round(o - cost, 1), purpose="roji", turn_at=list(pts[2][:2]), turn_depth=round(pts[1][1] - pts[0][1], 1) * (1 if pts[1][1] > pts[0][1] else -1),
                             hidden=round(hidden, 2), hidden_from_top=round(hidden2, 2),
                             cue="입구 = 집 사이 1.6 m 틈(화분·자전거로 막다른 길처럼 보임). 5 m 안 모퉁이에서 꺾이면 흙 계단·枕木·밧줄 손잡이. 위 출구도 엇갈린 틈",
                             min_gap=True))
    chosen, used_cells, pairs = [], roji_used.copy(), {}
    for c in cands:
        ea, eb = port[c["src"]][0], port[c["dst"]][0]
        cs = c["cells"]
        mid = cs[len(cs) // 2]
        if any(math.hypot(mid[0] - m[0], mid[1] - m[1]) < 22 for m in pairs.get(frozenset((ea, eb)), [])): continue
        ov = sum(used_cells[max(0, j - 2):j + 3, max(0, i - 2):i + 3].any() for j, i in cs[2:-2])
        if ov > 0.3 * len(cs): continue
        chosen.append(c); pairs.setdefault(frozenset((ea, eb)), []).append(mid)
        for j, i in cs: used_cells[j, i] = True
        if len(chosen) >= N_MAX * 2: break

    def describe(c, k):
        cs = c["cells"]; how = []
        zs = [Z_[j, i] for j, i in cs]
        oneway = False
        for (j, i), (jj, ii) in zip(cs, cs[1:]):
            dz = Z_[jj, ii] - Z_[j, i]
            if -dz > CLIMB_UP: oneway = True          # 되돌아 못 오름
        def add(h):
            if h not in how: how.append(h)
        for n, (j, i) in enumerate(cs):
            if tight[j, i]: add("隙間")
            if onroof[j, i]: add("屋根伝い")
            if river_near[j, i]: add("河原")
            if rail_near[j, i]: add("線路脇")
        for (j, i), (jj, ii) in zip(cs, cs[1:]):
            dz = Z_[jj, ii] - Z_[j, i]
            if dz > 1.0: add("石垣")
            if -dz > FALL_OK: add("飛び降り")
        for (j, i), (jj, ii) in zip(cs, cs[2:]):          # 두 칸에 걸쳐 떨어지는 단(격자 1 m 가 단 가장자리를 둘로 나눔, HID 河原 1.2 m)
            if Z_[j, i] - Z_[jj, ii] > 1.0: add("飛び降り")
        pa_, pb_ = port.get(c["src"]), port.get(c["dst"])     # 길 높이(항구) ↔ 첫·끝 칸 높이 사이 단도(HID 河原: 길 2.0 → 칸 0.8)
        if (pa_ and len(cs) > 1 and pa_[2] - Z_[cs[1]] > FALL_OK) or (pb_ and len(cs) > 1 and Z_[cs[-2]] - pb_[2] > FALL_OK): add("飛び降り")
        near_house = sum(1 for j, i in cs if 0 < Wm.DPATH[j, i] <= 3.5 and (nblk[max(0, j - 2):j + 3, max(0, i - 2):i + 3] > 0).any())
        if near_house > 0.3 * len(cs): add("庭先")
        if sum(far_path[j, i] for j, i in cs) > 0.5 * len(cs) and not any(nblk[max(0, j - 2):j + 3, max(0, i - 2):i + 3].any() for j, i in cs[len(cs) // 3: 2 * len(cs) // 3]): add("藪")
        if not how: how.append("庭先")
        pts = [(float(gx[i] + off.get((j, i), (0, 0))[0]), float(gy[j] + off.get((j, i), (0, 0))[1]), float(Z_[j, i])) for j, i in cs]
        pa, pb = port[c["src"]], port[c["dst"]]
        pts = [(pts[0][0], pts[0][1], pa[2])] + pts[1:-1] + [(pts[-1][0], pts[-1][1], pb[2])]
        raw = pts; pts = _rdp(pts, 0.3)
        def clear_line(pts):
            for a, b in zip(pts, pts[1:]):
                n = max(1, int(math.dist(a[:2], b[:2]) / 0.25))
                for t in range(n + 1):
                    x = a[0] + (b[0] - a[0]) * t / n; y = a[1] + (b[1] - a[1]) * t / n
                    if any(p.contains_point((x, y)) for p in allp): return False
            return True
        if not clear_line(pts): pts = raw
        na, nb = f"INF{k:02d}:a", f"INF{k:02d}:b"
        return dict(id=f"INF{k:02d}", src="INF", kind="informal", name="비공식: " + "·".join(how), w=0.8, clear=None, pts=[tuple(round(v, 2) for v in p) for p in pts],
                    host=None, how="·".join(how), hows=how, spot=None, a=na, b=nb, oneway=oneway,
                    on_a=[pa[0], round(float(pa[1]), 1)], on_b=[pb[0], round(float(pb[1]), 1)], cost=round(c["cost"], 1), offi=round(c["offi"], 1),
                    saves=round(c["offi"] - c["cost"], 1), purpose="shortcut", cue=" / ".join(CUE[h] for h in how[:2]), min_gap=bool(tight[tuple(zip(*cs))].any()))

    infs = [describe(c, k) for k, c in enumerate(chosen)]

    # ---- 5b. 숨은 공터(秘密の空き地): 길이 안 닿는 빈 땅 덩어리 → 비공식 길로만 들어가는 막다른 보상
    REWARD = {  # 주변에 맞는 보상(순서대로 하나씩 꺼냄)
        "線路脇": ["빨랫줄 공터 — 발밑으로 기차가 지나감", "선로 법면 위 버려진 비닐 온실", "건널목 소리가 울리는 옛 신호소 자리"],
        "河原": ["감나무 아래 평상 (개울 소리)", "버려진 자전거 더미·물가 돌 징검", "개울가 작은 洗い場 돌계단"],
        "屋根伝い": ["창고 지붕 위 — 학교 옥상이 정면", "기와지붕 사이 고양이 일광욕 자리"],
        "藪": ["옛 우물(뚜껑 덮임)", "작은 稲荷 祠·빨간 도리이 하나", "防空壕 환기구 (밑에서 바람 소리)"],
        "": ["秘密の空き地: 낡은 벤치·고양이 밥그릇", "깨진 화분 계단 끝 작은 연못", "텃밭 원두막 — 비 오는 날 숨는 곳", "빈집 툇마루(縁側)",
             "녹슨 그네 하나 남은 옛 놀이터", "빨간 우체통이 서 있는 막다른 마당", "풍경(風鈴) 달린 처마 밑 의자"],
    }
    used = np.zeros(GX.shape, bool)
    for c in chosen:
        for j, i in c["cells"]: used[j, i] = True
    hollow = passable & (Wm.DPATH > 4.0) & ~used
    seen_c = np.zeros(GX.shape, bool); comps_ = []
    for j0, i0 in np.argwhere(hollow):
        if seen_c[j0, i0]: continue
        st = [(j0, i0)]; seen_c[j0, i0] = True; cells = []
        while st:
            j, i = st.pop(); cells.append((j, i))
            for dj, di, _ in NB[:4]:
                jj, ii = j + dj, i + di
                if 0 <= jj < H_ and 0 <= ii < W_ and hollow[jj, ii] and not seen_c[jj, ii]: seen_c[jj, ii] = True; st.append((jj, ii))
        if len(cells) >= 30: comps_.append(cells)
    comps_.sort(key=lambda c: (-len(c), c[0]))
    hide = []
    for cells in comps_:
        ctr = max(cells, key=lambda c: (Wm.DPATH[c], -c[0], -c[1]))
        if any(math.hypot(ctr[0] - h["ctr"][0], ctr[1] - h["ctr"][1]) < 15 for h in hide): continue
        # 공터 가운데에서 거꾸로 찾아 가장 가까운 항구까지
        D = {ctr: 0.0}; prev = {}; q = [(0.0, ctr)]; hit = None
        while q:
            d, (j, i) = heapq.heappop(q)
            if d > D[(j, i)] or d > MAX_COST: continue
            if (j, i) in port: hit = (j, i); break
            for dj, di, dd in NB:
                jj, ii = j + dj, i + di
                if not (0 <= jj < H_ and 0 <= ii < W_) or not passable[jj, ii]: continue
                c_ = step_cost(jj, ii, j, i, dd)   # 실제로는 항구 → 공터 방향으로 걷는 값
                if c_ is None: continue
                if d + c_ < D.get((jj, ii), 1e18): D[(jj, ii)] = d + c_; prev[(jj, ii)] = (j, i); heapq.heappush(q, (d + c_, (jj, ii)))
        if not hit: continue
        path = [hit]
        while path[-1] in prev: path.append(prev[path[-1]])
        hide.append(dict(ctr=ctr, cells=path, cost=D[hit], area=len(cells)))
        if len(hide) >= 10: break
    hides = []
    for k, h in enumerate(hide):
        fake = dict(src=h["cells"][0], dst=h["cells"][-1], cost=h["cost"], offi=0.0, cells=h["cells"])
        port[h["cells"][-1]] = (None, 0.0, float(Z_[h["cells"][-1]]))
        d = describe(fake, 90 + k)
        del port[h["cells"][-1]]
        key = next((h for h in ("線路脇", "河原", "屋根伝い", "藪") if h in d["hows"] and REWARD[h]), "")
        pool = REWARD[key] or REWARD[""] or ["빈 공터 — 바람 부는 평상"]
        rw = pool.pop(0) if len(pool) > 1 or pool is not REWARD[""] else pool[0]
        d.update(id=f"HID{k:02d}", a=f"HID{k:02d}:a", b=f"HID{k:02d}:b", name="비공식 막다른 길 → " + rw, purpose="hideout", reward=rw,
                 area_m2=h["area"], on_b=None, offi=None, saves=None, share=0.0)
        hides.append(d)

    # ---- 5c. 지붕 위 자리(屋根の上): 골목에서 손 짚고 오를 수 있는 낮은 지붕(roof_ok) → 짧은 막다른 길(지붕 = 보상 자리)
    #   감천마을처럼 위 골목 높이에 아래 집 지붕이 붙은 곳. 지름길이 못 된 지붕도 '올라가 보는 곳'으로 씀.
    ROOF_RW = ["지붕 위 물건 말리는 대(物干し台) — 바다 쪽 지붕들이 내려다보임", "기와 사이 고양이 일광욕 자리", "실외기 위 작은 화분 정원",
               "지붕 위 TV 안테나 옆 — 기차가 보이는 자리", "옥상 물탱크 그늘", "함석지붕 위 떨어진 배드민턴 공"]
    roofs_used = []
    bpoly = {b["id"]: b for b in Wm.BUILD}
    for bid, top in sorted(roof_ok.items()):
        b = bpoly[bid]; P0 = np.asarray(b["poly"], float); c = P0.mean(0)
        if any(math.dist(c, r) < 14 for r in roofs_used): continue
        best = None
        for (j, i), (e, s_, pz) in port.items():
            if e is None: continue
            p = (gx[i], gy[j]); d = min(Z.seg_dist(p, P0[k], P0[(k + 1) % len(P0)]) for k in range(len(P0)))
            if d > 2.2 or not (-0.3 <= top - pz <= CLIMB_UP): continue
            if best is None or d < best[0]: best = (d, (j, i), e, s_, pz)
        if best is None: continue
        d, (j, i), e, s_, pz = best
        k = len(roofs_used); rw = ROOF_RW[k % len(ROOF_RW)]
        a3 = (float(gx[i]), float(gy[j]), float(pz)); b3 = (float(c[0]), float(c[1]), float(top))
        hides.append(dict(id=f"ROOF{k:02d}", src="INF", kind="informal", name="지붕 위 자리 → " + rw, w=0.8, clear=None, pts=[a3, b3], host=bid,
                          how="屋根伝い", hows=["屋根伝い"], spot=None, a=f"ROOF{k:02d}:a", b=f"ROOF{k:02d}:b", oneway=False,
                          on_a=[e, round(float(s_), 1)], on_b=None, cost=round(math.dist(a3, b3) + 2.5 * abs(top - pz), 1), offi=None, saves=None,
                          purpose="roof", reward=rw, share=0.0, cue=CUE["屋根伝い"], min_gap=False, climb=round(top - pz, 2)))
        roofs_used.append(c)
        if len(roofs_used) >= 8: break

    # ---- 6. 탐험가 그래프: 공식 + 비공식. 한 비공식 길이 너무 많이 쓰이면 뺌(고속도로 방지)
    G0 = copy.deepcopy(Z.G)
    def build_graph(sel):
        Z.G.clear(); Z.G.update(copy.deepcopy(G0))
        for inf in sel:
            for end, on in (("a", inf["on_a"]), ("b", inf["on_b"])):
                e, s = on; nodes = elems[e][2]; nm = inf[end]
                left = [(s - su, u) for su, u in nodes if su <= s + 1e-6]; right = [(su - s, u) for su, u in nodes if su >= s - 1e-6]
                for dn in ([min(left)] if left else []) + ([min(right)] if right else []):
                    Z.add_e(nm, dn[1], max(dn[0], 0.5), "lane", "항구", e)
            w = inf["cost"]
            if inf["oneway"]:
                Z.G.setdefault(inf["a"], []).append((inf["b"], w, "informal", inf["name"], inf["id"]))
            else:
                Z.add_e(inf["a"], inf["b"], w, "informal", inf["name"], inf["id"])
    def share(sel):
        build_graph(sel)
        targets = [n for n in Z.G if ("@" in n or n in Z.SCHOOL or n in Z.VNODE) and not n.startswith("INF")]
        from collections import Counter
        cnt = Counter(); npair = 0
        for s in targets:
            D, prev = Z.dijkstra(s)
            for t in targets:
                if t == s or t not in D: continue
                npair += 1; used = set(); u = t
                while u in prev: p, k_, n_, e = prev[u]; used.add(e); u = p
                cnt.update(used)
        return {e: 100 * c / max(npair, 1) for e, c in cnt.items()}, npair
    # 이득 큰 순으로 하나씩 넣으며, 넣었을 때 어떤 비공식 길이든 SHARE_MAX 넘으면 그 길 빼기
    sel = []
    dropped = []
    for inf in roji_inf + sorted(infs, key=lambda x: -x["saves"]):
        if len(sel) >= N_MAX + len(roji_inf): break
        sh, _ = share(sel + [inf])
        over = [x["id"] for x in sel + [inf] if sh.get(x["id"], 0) > SHARE_MAX]
        if over: dropped.append((inf["id"], round(sh.get(inf["id"], 0), 1), over)); continue
        sel.append(inf)
    sh, npair = share(sel)
    top = sorted(sh.items(), key=lambda kv: -kv[1])[:10]
    for inf in sel: inf["share"] = round(sh.get(inf["id"], 0), 1)
    # 탐험가 그래프 기준 우회 비율(사람이 다 알아도 얼마나 빨라지나)
    det = []
    build_graph(sel)
    NODES_ALL = dict(Wm.NODES_ALL)
    for s, t in (("正門", "KEI"), ("K@205", "KEI"), ("PLAZA@220", "KEI"), ("K@146", "L26@160"), ("LC@130", "L22@186"), ("PLAZA@235", "L26@116")):
        if s in Z.G and t in Z.G and s in NODES_ALL and t in NODES_ALL:
            D, _ = Z.dijkstra(s); det.append((s, t, round(float(D[t]) / math.dist(NODES_ALL[s], NODES_ALL[t]), 2), round(float(D[t]))))
    # 그래프 원래대로
    Z.G.clear(); Z.G.update(G0)
    # 번호 다시 매김: 고른 것만 INF00.. 으로 다시
    ren = {}
    for k, inf in enumerate(sorted([x for x in sel if x["purpose"] == "shortcut"], key=lambda x: (x["pts"][0][0], x["pts"][0][1]))):
        old = inf["id"]; new = f"INF{k:02d}"; ren[old] = new
        inf["id"] = new; inf["a"] = f"{new}:a"; inf["b"] = f"{new}:b"
    sel = sel + hides
    clr_stats = clear_houses(sel, Wm.BUILD)
    nodes = {}
    for inf in sel:
        nodes[inf["a"]] = list(inf["pts"][0]); nodes[inf["b"]] = list(inf["pts"][-1])
    kept_roji = {x["id"] for x in sel if x["purpose"] == "roji"}
    for g in roji_gaps:
        if g.get("trail") and g["trail"] not in kept_roji: g["status"] = "막다른 틈(보상 자리) — 산길이 고속도로가 돼서 뺌"; g.pop("trail")
    stats = dict(roji_gaps=roji_gaps, roji_kept=len(kept_roji), candidates=len(cands), picked=len(chosen), kept=len(sel) - len(hides), hideouts=len(hides), dropped_highway=[(ren.get(a, a), s) for a, s, _ in dropped],
                 explorer_share_top=[(ren.get(e, e), round(v, 1)) for e, v in top], explorer_pairs=npair, explorer_detour=det,
                 roof_walkable=len(roof_ok), roof_cands=roof_cands, house_clear=clr_stats)
    return sel, nodes, stats
