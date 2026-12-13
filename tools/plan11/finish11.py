"""v11 구역 마감(사용자 12-12 22:20 KST): 예전 v10 에서 길별로 다듬던 마감(tools/finish)을 네모 구역 단위로.
열린 조각 중 finish=True 인 것 안에서 블록아웃을 '가까이서 봐도 되는' 조각으로 바꾸고 생활 흔적을 놓음.
놓기 담당(ledger) 거절은 안 씀(사용자 12-12 22:19 "하네스 풀자") — 다 놓은 뒤 한 번 검사해서 보이는/걸리는 것만 고침.

  python3 finish11.py data OUT    → OUT/SM_Finish_<조각>.glb(정점 색 조각) + OUT/../finish/finish_<조각>.json(데칼·풀) + OUT/props_<조각>.json(소품 자리)

만드는 것(구역 안만):
  - 옹벽: 間知石(2 m 넘음)·野面 막돌·大谷石(v10 Zone._wall 그대로) + 天端 콘크리트 갓 + 물빼기 관 + 벽 밑 흙때·풀.
          위가 걷는 곳이고 0.8 m 넘으면 갓 위 파이프 난간(転落防止). 블록아웃 옹벽은 make_world11 이 안 만듦(chunk finish).
  - 계단: 단 코 미끄럼 홈 3줄 + 코 모서리 깎은 돌띠, 鋼管 손잡이(폭 1.8 m 넘으면 양쪽, 아니면 벽 쪽 한쪽), 문 계단도.
  - 찻길: 가장자리 흰 선(外側線, 골목 입구·건널목에선 끊음), 집·벽 붙은 가장자리는 U자 측구 콘크리트 뚜껑 줄.
  - 건널목: 경보기(X 표지·빨간 등 둘·스피커) + 차단기(세운 막대) 양쪽, 건널목 앞 정지선.
  - 전봇대: 콘크리트 기둥(완목·애자, 몇 개는 변압기) 찻길 가장자리 25~30 m 마다 + 전선 3줄·통신선(처짐) + 집으로 들어가는 인입선.
  - 소품(assets/props_v10 glb, 자리표 json): 자판기·커브 거울·쓰레기 모으는 곳·자전거·우산꽂이·화분 대신 우체통 등, 집 벽에 붙여 길 밖.
"""
import sys, os, json, math, hashlib
import numpy as np
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(ROOT, "tools/finish"))
import kit  # noqa: E402
from kit import FMesh, Line, bbox, hull, tube, strip, bevel_pts, frame  # noqa: E402
import make_finish as MF  # noqa: E402
from layers_common import P_, surface_fns  # noqa: E402

MF.NO_MOSS = True


def rng(*key):
    h = hashlib.md5("|".join(map(str, key)).encode()).digest()
    return np.random.default_rng(int.from_bytes(h[:4], "little"))


def wall_eligible(r):
    if r["family"] == "밑동":                                           # 집 밑 단이 0.6 m 넘게 서면 맨 판 대신 돌로 쌓음(시공자라면 기초 앞을 돌·블록으로)
        return float(np.max(np.asarray(r["top"], float) - np.asarray(r["bot"], float))) > 1.0 and r["kind"] != "집 사이"
    return r["family"] != "맞벽" and r["kind"] != "집 사이"


def foliage(m, q, z0, r, hh, rg, lc, mat="X_paint~v"):
    """풀·화분 잎: 덩어리 하나(볼록 껍질 = 둥근 돌 같음) 대신 작은 잎 뭉치 6~10개를 높이·자리·색을 흩어 겹침."""
    n = int(rg.integers(6, 11))
    for k in range(n):
        a = rg.uniform(0, 6.283); d = r * math.sqrt(rg.uniform(0, 1)) * 0.75
        cz = z0 + hh * rg.uniform(0.35, 1.0) * (1.0 - 0.4 * d / max(r, 1e-3))
        rr = r * rg.uniform(0.3, 0.5); c = (q[0] + math.cos(a) * d, q[1] + math.sin(a) * d)
        pts = [(c[0] + math.cos(b) * rr * rg.uniform(0.6, 1.2), c[1] + math.sin(b) * rr * rg.uniform(0.6, 1.2), cz + rr * rg.uniform(-0.5, 0.7)) for b in np.linspace(0, 6.283, 8)[:-1]]
        pts.append((c[0], c[1], cz + rr * 0.9)); pts.append((c[0], c[1], max(z0, cz - rr)))
        k_ = rg.uniform(0.8, 1.25); top = cz > z0 + hh * 0.7
        col = (min(1, lc[0] * k_ * (1.15 if top else 1)), min(1, lc[1] * k_ * (1.15 if top else 1)), min(1, lc[2] * k_), 1)
        hull(m, mat, np.array(pts), col)
    for k in range(int(rg.integers(2, 5))):                                  # 줄기 몇 가닥
        a = rg.uniform(0, 6.283); d = r * rg.uniform(0.1, 0.5)
        tube(m, mat, [q[0], q[1], z0], [q[0] + math.cos(a) * d, q[1] + math.sin(a) * d, z0 + hh * rg.uniform(0.5, 0.9)], 0.006, 4, (lc[0] * 0.7, lc[1] * 0.8, lc[2] * 0.6, 1))


def oya_id(base, want=True):
    """Zone._wall 은 벽 번호 해시로 大谷石(布積み 블록)을 고름 → 낮은 벽(0.9 m 안)은 大谷石 이 되는 번호를 찾아 씀(막돌 한 줄 = 바위 줄처럼 보였음)."""
    for k in range(200):
        i = base + k * 1000003
        if (int(hashlib.md5(("oya%d" % i).encode()).hexdigest()[:4], 16) % 100 < 35) == want: return i
    return base


def finish_area(D):
    p = os.path.join(D, "chunks.json")
    if not os.path.exists(p): return None, []
    ch = [c for c in json.load(open(p))["chunks"] if c["state"] == "open" and c.get("finish")]
    if not ch: return None, []
    return unary_union([Polygon(c["poly"]).buffer(0) for c in ch]), ch


def wall_in(r, A):
    L = LineString(r["line"]); return A is not None and A.contains(L.interpolate(0.5, normalized=True))


class F11:
    def __init__(s, D, name, A):
        s.D, s.name, s.A = D, name, A
        rd = lambda f: json.load(open(os.path.join(D, f)))
        s.LJ = rd("lanes_l2.json"); s.R = rd("pads.json"); s.LN = rd("lane_net.json"); s.WV = rd("walls_v11.json")
        s.LK = {h["id"]: h for h in rd("house_look.json")["houses"]}
        from dem import Ground
        s.GR = Ground(os.path.join(D, "base.json")); s.f = surface_fns(D, s.LJ)
        s.lane = unary_union([P_(p) for p in s.LJ["lane"] if p.get("kind") != "side"])
        s.side = unary_union([P_(p) for p in s.LJ["lane"] if p.get("kind") == "side"])
        s.road = unary_union([P_(p) for p in s.LJ["road"]]); s.rail = unary_union([P_(p) for p in s.LJ["rail"]])
        s.cross = unary_union([P_(p) for p in s.LJ.get("crossings", [])])
        import passages as PSG
        s.passages = PSG.apply({h["id"]: h for h in s.R["houses"]})          # 집 사이 좁은 틈 → 통로(house_roofs 와 같은 깎기)
        import c1edits; c1edits.apply({h["id"]: h for h in s.R["houses"]})   # C1 골목 동선 v2(house_roofs 와 같은 집 손보기)
        s.pass_poly = unary_union([p["poly"] for p in s.passages]) if s.passages else Polygon()
        s.walk = unary_union([s.lane, s.side, s.road, s.cross, s.pass_poly])
        try:                                                                 # 가게 앞면(house_roofs 가 씀): 앞 1.4 m 띠엔 화분·소품 안 둠(문·셔터 앞을 막았음)
            s.shopfront = unary_union([LineString([q["a"], q["b"]]).buffer(1.4, cap_style=2) for q in json.load(open(os.path.join(HERE, "data", "shops.json")))])
        except Exception: s.shopfront = Polygon()
        s.houses = [h for h in s.R["houses"] if len(h["poly"]) > 2]
        s.hpoly = {h["id"]: Polygon(h["poly"]).buffer(0) for h in s.houses}
        s.HU = unary_union(list(s.hpoly.values()))
        s.m = FMesh(); s.decals, s.weeds, s.props, s.log, s.trees = [], [], [], {}, []
        # v10 Zone 을 빌려 씀(옹벽 돌 쌓기·난간): 가짜 W
        s.Wfake = dict(paths=[], retaining=[], finish=dict(surfaces=[], edges=[]), drains=[], buildings=[])
        s.Z = MF.Zone(name, dict(poly=[tuple(p) for p in A.exterior.coords][:-1], paths={}), s.Wfake, s.g)
        s.Z.m = s.m; s.Z.decals = s.decals; s.Z.weeds = MF.Weeds(7); s.weeds_z = s.Z.weeds

    # 걷는 면 높이(없으면 실측 땅)
    def g(s, x, y):
        v = s.f(x, y)
        return float(v) if v is not None else s.gz(x, y)

    def gz(s, x, y):
        return float(np.ravel(s.GR.z(np.array([x], float), np.array([y], float)))[0])

    def walkz(s, x, y):
        v = s.f(x, y); return None if v is None else float(v)

    # ---------------------------------------------------------- 옹벽
    def walls(s):
        R = s.WV["runs"]
        DSTAIR = [Polygon(h["door"]["stair"]["poly"]).buffer(0) for h in s.houses if h["door"] and h["door"].get("stair")]
        DOPEN = unary_union(DSTAIR + [Polygon(h["door"]["bridge"]).buffer(0) for h in s.houses if h["door"] and h["door"].get("bridge")]).buffer(0.15)
        s.Wfake["retaining"] = [dict(pts=r["line"]) for r in R if r["family"] != "밑동"]
        n = rails = 0
        for i, r in enumerate(R):
            if not wall_eligible(r) or not wall_in(r, s.A): continue
            tiers = r["tiers"] or [dict(line=r["line"], top=r["top"], bot=r["bot"])]
            for t in tiers:
                Lt = np.asarray(t["line"], float); top = np.asarray(t["top"], float); bot = np.asarray(t["bot"], float)
                keep = np.array([not DOPEN.contains(Point(p)) for p in Lt])
                a = 0
                while a < len(Lt):
                    if not keep[a]: a += 1; continue
                    b = a
                    while b + 1 < len(Lt) and keep[b + 1]: b += 1
                    if b > a:
                        P = Lt[a:b + 1]; T = top[a:b + 1]; B = bot[a:b + 1]; h = float(np.max(T - B))
                        # 높은 쪽(왼쪽) 0.5 m 가 걷는 곳이고 0.8 m 넘게 떨어지면 갓 위 파이프 난간
                        Ln = Line(np.c_[P, T]); mid = Ln.uv(Ln.L / 2, 0.5)
                        need = h > 0.8 and s.walk.contains(Point(mid[0], mid[1]))
                        w = dict(pts=[[float(x), float(y), float(z)] for (x, y), z in zip(P, T)], top=list(map(float, T)), bot=list(map(float, B)),
                                 hi=1, kind="rc" if h > 2.0 else "ishizumi", path=None, curved=len(P) > 3,
                                 cap="fence" if need else None, rail="pipe" if need else None, drain_holes=int(Ln.L / 2.0) if h > 1.0 else 0)
                        s.Z._wall(oya_id(i * 10 + a) if h < 0.9 else i * 10 + a, w); n += 1; rails += need
                    a = b + 1
        s.log["옹벽"] = n; s.log["난간 옹벽"] = rails

    # ---------------------------------------------------------- 계단
    def _rail_line(s, pts, mat="X_handrail~v", h=0.85, gap=1.4):
        """pts = (n,3) 디딤 코를 잇는 선(설계). 기둥은 코 선 위, 손잡이 = 코 선 + h, 양 끝은 아래로 꺾음."""
        P = np.asarray(pts, float)
        if len(P) < 2: return
        Ln = Line(P); L = Ln.L
        if L < 0.8: return
        xs = np.linspace(0.1, L - 0.1, max(2, int(math.ceil(L / gap)) + 1))
        col = (0.5, 0.5, 0.5, 1)
        tops = [Ln.at(x) + np.array([0, 0, h]) for x in xs]
        for x, t in zip(xs, tops):
            b = Ln.at(x); tube(s.m, mat, b - np.array([0, 0, 0.12]), t, 0.022, 8, col)
            bbox(s.m, mat, b + np.array([0, 0, 0.004]), np.eye(3), (0.05, 0.05, 0.006), 0.003, col)
        for a, b in zip(tops, tops[1:]): tube(s.m, mat, a, b, 0.024, 8, col)
        for e, d in ((tops[0], Ln.tan(0.0)), (tops[-1], -Ln.tan(L))):     # 끝 꺾음(옷 걸림 막는 曲げ)
            q = e - np.array([d[0], d[1], 0]) * 0.12 - np.array([0, 0, 0.1]); tube(s.m, mat, e, q, 0.024, 8, col)

    def _nosings(s, a, b, z, n_dir, w):
        """디딤 코 한 줄: a→b(코 선, 길이 = 계단 폭), n_dir = 위로 오르는 쪽 평면 방향. 모서리 깎은 코 돌띠 + 미끄럼 홈 3줄."""
        a = np.asarray(a, float); b = np.asarray(b, float); t = b - a; L = np.linalg.norm(t)
        if L < 0.3: return
        t /= L; u = np.array([n_dir[0], n_dir[1], 0.0]); u /= np.linalg.norm(u) or 1
        ax = np.stack([np.r_[t, 0], u, np.array([0, 0, 1.0])], 1)
        c = (a + b) / 2; c = np.r_[c, z]
        bbox(s.m, "F_kerb~v", c + u * 0.035 + np.array([0, 0, -0.03]), ax, (L / 2 - 0.02, 0.035, 0.032), 0.01, (0.53, 0.53, 0.52, 1))
        for k in range(3):
            q = c + u * (0.09 + 0.035 * k) + np.array([0, 0, 0.002])
            bbox(s.m, "F_joint~v", q, ax, (L / 2 - 0.06, 0.006, 0.003), 0.001, (0.3, 0.3, 0.3, 1))

    def stairs(s):
        nst = nr = 0
        s.joins_rail = unary_union([s.pass_poly, s.side]).buffer(0.7)
        walls_l = [LineString(r["line"]) for r in s.WV["runs"] if r["family"] != "밑동"]
        for e in s.LN["edges"]:
            if e["id"] in getattr(s, "net_skip_edges", ()): continue
            A = np.asarray(e["pts"], float); ls = LineString(A[:, :2]); S = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
            for sg in e["segs"]:
                if sg["kind"] != "계단" or not sg.get("edges_t"): continue
                t0, t1 = sg["t"]
                if not s.A.contains(ls.interpolate((t0 + t1) / 2)): continue
                et = np.asarray(sg["edges_t"]); n = sg["steps"]; z0, z1 = sg["z"]; dz = (z1 - z0) / n
                lv = z0 + dz * np.arange(n + 1)
                w = max(0.9, min(sg["w"], 3.0))
                local = s.lane.intersection(ls.buffer(w / 2 + 1.0, cap_style=2))
                # 디딤 코: 단 끝 자리마다(오르는 쪽 기준) — 골목 계단은 lanes10 이 화강석 단으로 지어서 코 띠는 안 붙임
                for k in (range(1, n) if s.road.buffer(0.3).contains(ls.interpolate((t0 + t1) / 2)) else ()):
                    tk = et[k]; p = np.array(ls.interpolate(tk).coords[0])
                    q0, q1 = ls.interpolate(max(tk - 0.3, 0)), ls.interpolate(min(tk + 0.3, ls.length))
                    tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= np.linalg.norm(tv) or 1; nv = np.array([-tv[1], tv[0]])
                    cut = LineString([p - nv * 3, p + nv * 3]).intersection(local)
                    if cut.is_empty: continue
                    seg = max(getattr(cut, "geoms", [cut]), key=lambda g: g.length)
                    c = np.asarray(seg.coords)
                    up = tv if dz > 0 else -tv
                    zk = lv[k]                                         # 코 = 낮은 단 윗면 높이에서 다음 단으로 오르는 선
                    ztop = max(lv[k - 1], lv[k]) if dz > 0 else max(lv[k], lv[k + 1] if k + 1 <= n else lv[k])
                    self_z = z0 + dz * k if dz > 0 else z0 + dz * k
                    s._nosings(c[0], c[-1], self_z, -up if dz > 0 else up, seg.length)
                    nst += 1
                # 손잡이: 코 선(단 끝 자리, 단 높이) 위 0.85, 계단 가장자리에서 0.12 안
                ts = np.linspace(t0, t1, max(3, int((t1 - t0) / 0.3) + 1)); zs = np.interp(ts, et, lv)
                sides = []
                for sd in (1, -1):
                    mid = np.array(ls.interpolate((t0 + t1) / 2).coords[0]); q0, q1 = ls.interpolate((t0 + t1) / 2 - 0.3), ls.interpolate((t0 + t1) / 2 + 0.3)
                    tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= np.linalg.norm(tv) or 1; nv = np.array([-tv[1], tv[0]]) * sd
                    hit = LineString([mid, mid + nv * 3]).intersection(local.boundary)
                    dd = mid.__class__(mid) if False else None
                    near_wall = any(wl.distance(Point(*(mid + nv * (w / 2 + 0.2)))) < 0.8 for wl in walls_l)
                    sides.append((sd, near_wall))
                use = [sd for sd, nw in sides] if w >= 1.8 else [max(sides, key=lambda x: x[1])[0]]
                for sd in use:
                    pts = []
                    for t, zz in zip(ts, zs):
                        p = np.array(ls.interpolate(t).coords[0]); q0, q1 = ls.interpolate(max(t - 0.3, 0)), ls.interpolate(min(t + 0.3, ls.length))
                        tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= np.linalg.norm(tv) or 1; nv = np.array([-tv[1], tv[0]]) * sd
                        cut = LineString([p, p + nv * 3]).intersection(local)
                        hw = (max(getattr(cut, "geoms", [cut]), key=lambda g: g.length).length if not cut.is_empty else w / 2)
                        hw = min(hw, w / 2 + 0.4)
                        q = p + nv * max(0.3, hw - 0.12); pts.append([q[0], q[1], zz + 0.02])
                    # 옆에서 붙는 길(통로·사잇길) 자리는 손잡이를 끊음(사용자 핀 "길막") — 끊긴 끝은 _rail_line 이 아래로 꺾어 마감
                    J = s.joins_rail
                    run = []
                    for q in pts:
                        if J.contains(Point(q[0], q[1])):
                            if len(run) > 1: s._rail_line(run); nr += 1
                            run = []
                        else: run.append(q)
                    if len(run) > 1: s._rail_line(run); nr += 1
        # 문 계단(pads P9 의 곧은 계단): 단 코 + 한쪽 손잡이(벽 반대쪽 = 트인 쪽)
        for h in s.houses:
            d = h["door"]
            if not d or not d.get("stair"): continue
            st = d["stair"]
            if not s.A.contains(Polygon(st["poly"]).centroid): continue
            s0 = np.asarray(st["s0"]); up = np.asarray(st["up"]); sd = np.asarray(st["side"]); n = st["nst"]; za, zb = st["z0"], st["z1"]
            tr = st.get("tread", 0.26); wd = st.get("w", 1.0); dz_ = (zb - za) / n
            for k in range(1, n):
                p = s0 + up * tr * k
                s._nosings(p - sd * (wd / 2 - 0.03), p + sd * (wd / 2 - 0.03), za + dz_ * k, -up, wd); nst += 1
            open_side = 1 if not s.HU.buffer(0.1).contains(Point(*(s0 + sd * (wd / 2 + 0.4) + up * tr * n / 2))) else -1
            pts = [list(s0 + up * tr * k + sd * open_side * (wd / 2 - 0.1)) + [za + dz_ * k + 0.02] for k in range(0, n + 1)]
            s._rail_line(pts); nr += 1
        s.log["계단 코"] = nst; s.log["손잡이"] = nr

    # ---------------------------------------------------------- 골목 바닥(v10 마감 L26_sando 방식 그대로: 石畳·화강석 돌계단·袖石)
    def _hw_at(s, ls, t, local, w):
        p = np.array(ls.interpolate(t).coords[0]); q0, q1 = ls.interpolate(max(t - 0.3, 0)), ls.interpolate(min(t + 0.3, ls.length))
        tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= np.linalg.norm(tv) or 1; nv = np.array([-tv[1], tv[0]])
        out = []
        for sd in (1, -1):
            cut = LineString([p, p + nv * sd * 4]).intersection(local)
            g_ = [g for g in getattr(cut, "geoms", [cut]) if not g.is_empty and g.distance(Point(*p)) < 0.05]
            hw = min(g_[0].length, 2.5) if g_ else w / 2
            # 집 벽까지 1.3 m 안 남은 띠(낮은 맨땅 → 골목 가운데만 돌판이 '단'처럼 솟아 보이던 것)는 벽까지 채움 — 실제 골목은 벽에서 벽까지 포장
            hit = LineString([p, p + nv * sd * (hw + 1.35)]).intersection(s.HU)
            if not hit.is_empty:
                dh = hit.distance(Point(*p))
                if hw + 0.05 < dh < hw + 1.3 and not s.road.intersects(LineString([p + nv * sd * hw, p + nv * sd * dh]).buffer(0.05)):
                    hw = dh - 0.01
            out.append(hw)
        return out          # (왼쪽, 오른쪽) 반폭

    def _side_stair(s, e, ls, local, rg):
        """샛길 가파른 구간 → 화강석 계단 한 줄. 돌려줌 [(시작 t, 끝 t, 단 수)]."""
        L = ls.length
        if L < 1.0: return []
        ts = np.arange(0, L + 1e-6, 0.1); P = np.array([ls.interpolate(t).coords[0] for t in ts])
        z = np.array([s.g(*p) for p in P])
        k = 5; zs = np.convolve(np.r_[[z[0]] * k, z, [z[-1]] * k], np.ones(2 * k + 1) / (2 * k + 1), "valid")
        gr = np.abs(np.gradient(zs, ts))
        steep = gr > 0.15
        out = []; i = 0
        while i < len(ts):
            if not steep[i]: i += 1; continue
            j = i
            while j + 1 < len(ts) and steep[j + 1]: j += 1
            a, b = i, j
            while True:                                                 # 디딤 0.25 m 이상 되게 앞뒤로 늘림
                rise = abs(zs[b] - zs[a]); n = max(1, int(math.ceil(rise / 0.18)))
                if (ts[b] - ts[a]) / n >= 0.25 or (a == 0 and b == len(ts) - 1): break
                if a > 0: a -= 1
                if b < len(ts) - 1: b += 1
            rise = zs[b] - zs[a]; n = max(1, int(math.ceil(abs(rise) / 0.18)))
            if abs(rise) > 0.25 and s.A.buffer(-0.3).contains(Point(*P[(a + b) // 2])):
                ta, tb = ts[a], ts[b]; tr = (tb - ta) / n
                w = 1.0
                for q in range(n):
                    xa, xb = ta + q * tr, ta + (q + 1) * tr
                    zt = zs[a] + rise * (q + 0.5) / n + abs(rise) / (2 * n)          # 오름: 끝 쪽 높이, 내림: 시작 쪽 높이
                    pa = np.array(ls.interpolate(xa).coords[0]); pb = np.array(ls.interpolate(xb).coords[0])
                    hl, hr = s._hw_at(ls, (xa + xb) / 2, local, w); hw = max(0.45, min((hl + hr) / 2, 0.7))
                    Ln = Line(np.c_[[pa, pb], [zt, zt]])
                    if Ln.L < 0.05: continue
                    gz = min(s.gz(*Ln.at(Ln.L / 2)[:2]), zt - 0.3) - 0.3
                    c = Ln.uv(Ln.L / 2, (hl - hr) / 2 if abs(hl - hr) < 0.4 else 0.0, (zt + gz) / 2)
                    bbox(s.m, "F_granite~v", c, frame(Ln.tan(Ln.L / 2)), (Ln.L / 2 + 0.06, hw - 0.02, (zt - gz) / 2), 0.02, MF.tint(rg, 1.0, 0.05), s.g, rg, 0.002, 0.004)
                s.side_clamp.append((ls, ta, tb, zs[a], zs[b], 0.75))
                out.append((ta, tb, n))
            i = j + 1
        return out

    def clamp_side(s):
        """샛길 계단 띠(폭/2 + 0.25) 안 땅·옛 길 정점을 계단 선 − 0.08 아래로(계단 위로 땅이 솟아 막지 않게, 정점을 옮기므로 구멍 없음)."""
        if not s.side_clamp: return
        from shapely import contains_xy
        import shapely
        items = [(ls, ta, tb, za, zb, LineString([ls.interpolate(t).coords[0] for t in np.linspace(ta, tb, 12)]).buffer(hw, cap_style=2)) for ls, ta, tb, za, zb, hw in s.side_clamp]
        def fn(D):
            out = np.full(len(D), np.nan)
            for ls, ta, tb, za, zb, G in items:
                m = contains_xy(G, D[:, 0], D[:, 1])
                if not m.any(): continue
                t = shapely.line_locate_point(ls, shapely.points(D[m, :2])); f = np.clip((t - ta) / max(tb - ta, 1e-6), 0, 1)
                zl = za + (zb - za) * f - 0.08
                out[m] = np.fmin(out[m], zl)
            return out
        n = 0
        for fn_ in ("SM_Terrain.glb", "SM_Paths.glb"):
            n += kit.clamp_glb(os.path.join(s.mesh_dir, fn_), fn)
        s.log["샛길 계단 밑 땅 누름"] = n

    def lanes10(s):
        """조각 안 골목(찻길 아닌 lane_net 토막): 평평·비탈 = 石畳(화강석 판·줄눈), 계단 = 단마다 화강석 한 덩이 + 양옆 袖石.
        v10 make_finish.Zone._ishidatami 를 그대로 부르되 폭은 골목마다·자리마다(실측 골목 가장자리) 따라감."""
        ns = nst = 0
        sides = [dict(id="SP%d" % i, pts=[[*q[:2], 0.0] for q in sp["pts"]], segs=[dict(kind="비탈", t=[0.0, LineString([q[:2] for q in sp["pts"]]).length], w=1.0)])
                 for i, sp in enumerate(s.LJ.get("side_paths", [])) if len(sp["pts"]) > 1 and sp.get("house") not in getattr(s, "net_skip_side", ())]
        for e in s.LN["edges"] + sides:
            if e["id"] in getattr(s, "net_skip_edges", ()): continue          # 동선 v2(c1net)가 새로 지음
            A = np.asarray(e["pts"], float); ls = LineString(A[:, :2])
            if not s.A.contains(ls.interpolate(0.5, normalized=True)) or s.road.buffer(0.3).contains(ls.interpolate(0.5, normalized=True)): continue
            S = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
            local = s.lane.union(s.side).intersection(ls.buffer(3.0, cap_style=2))
            rg = s.Z.rng("lane11", e["id"])
            for sg in e["segs"]:
                t0, t1 = sg["t"]; w = sg.get("w", 1.2)
                if sg["kind"] == "계단" and sg.get("edges_t"):
                    et = np.asarray(sg["edges_t"]); n = sg["steps"]; z0, z1 = sg["z"]; up = z1 > z0
                    lv = z0 + (z1 - z0) * np.arange(n + 1) / n
                    for k in range(n):
                        a, b = et[k], et[k + 1]
                        zt = lv[k + 1] if up else lv[k]                 # 오르는 쪽 단 윗면(k 단 = et[k]..et[k+1])
                        xm = (a + b) / 2; hl, hr = s._hw_at(ls, xm, local, w)
                        Ln = Line(np.c_[[ls.interpolate(a).coords[0], ls.interpolate(b).coords[0]], [zt, zt]])
                        if Ln.L < 0.05: continue
                        gz = min(s.gz(*Ln.at(Ln.L / 2)[:2]), z0, z1) - MF.SINK
                        ext = 0.1                                       # 다음 단 밑으로 물림
                        c = Ln.uv(Ln.L / 2, (hl - hr) / 2, (zt + 0.01 + gz) / 2)
                        bbox(s.m, "F_granite~v", c, frame(Ln.tan(Ln.L / 2)), (Ln.L / 2 + ext, (hl + hr) / 2 - 0.02, (zt + 0.01 - gz) / 2), 0.02,
                             MF.tint(rg, 1.0, 0.05), s.g, rg, 0.002, 0.004)
                        nst += 1
                    # 경사 袖壁(양옆): 코 선(단 끝 높이를 잇는 선) + 12 cm 를 따라 기운 윗면, 밑은 땅 − 0.6(옆 땅 구멍까지 막음). 단마다 한 덩이(톱니 없음)
                    for sd in (-1, 1):
                        for k in range(n):
                            a_, b_ = et[k], et[k + 1]
                            if b_ - a_ < 0.05: continue
                            pts = []
                            for t_ in (a_ - 0.01, b_ + 0.01):
                                p_ = np.array(ls.interpolate(t_).coords[0]); q0, q1 = ls.interpolate(max(t_ - 0.3, 0)), ls.interpolate(min(t_ + 0.3, ls.length))
                                tv = np.array([q1.x - q0.x, q1.y - q0.y]); tv /= np.linalg.norm(tv) or 1; nv = np.array([-tv[1], tv[0]])
                                hl, hr = s._hw_at(ls, t_, local, w); hw_ = hl if sd > 0 else hr
                                zt = float(np.interp(t_, et[:-1], lv[1:]) if up else np.interp(t_, et[1:], lv[:-1])) + 0.12      # 코 선(단 앞 끝 = 그 단 윗면) + 12 cm
                                for oo in (hw_ - 0.02, hw_ + 0.16):
                                    q = p_ + nv * sd * oo
                                    pts += [(q[0], q[1], zt), (q[0], q[1], min(s.gz(*q), z0, z1) - 0.6)]
                            hull(s.m, "F_granite~v", np.array(pts), MF.tint(rg, 0.92, 0.04), s.g)
                    continue
                # 집 옆 샛길(SP) 가파른 토막: 1 m 토막마다 쪼개면 디딤이 몇 cm 짜리 비탈이 됨(사용자 핀 "왜 못 지나감") →
                # 가파른 구간 전체를 한 계단으로(단 ≤0.18 m, 디딤 ≥0.25 m, 모자라면 구간을 앞뒤로 늘림), 계단 띠 밑 땅은 나중에 눌러 냄(side_clamp)
                steep_rng = s._side_stair(e, ls, local, rg) if e["id"].startswith("SP") else []
                nst += sum(k_ for _, _, k_ in steep_rng)
                # 평평·비탈·段々坂: 1 m 토막마다 그 자리 폭으로 石畳
                ts = np.arange(t0, t1, 1.0)
                for a in ts:
                    b = min(a + 1.0, t1)
                    if b - a < 0.15: continue
                    if any(a < sb_ and b > sa_ for sa_, sb_, _ in steep_rng): continue
                    xs = np.linspace(a, b, 3)
                    P3 = [[*ls.interpolate(x).coords[0], s.g(*ls.interpolate(x).coords[0])] for x in xs]
                    Ln = Line(np.asarray(P3)); hl, hr = s._hw_at(ls, (a + b) / 2, local, w)
                    off = (hl - hr) / 2; hw = (hl + hr) / 2 - 0.02
                    if hw < 0.3: continue
                    # 가운데가 off 만큼 치우친 선으로 옮겨 _ishidatami(대칭 폭)
                    if abs(P3[-1][2] - P3[0][2]) / max(b - a, 1e-3) > 0.15:          # 가파른 비탈(집 옆 샛길 등) → 화강석 단(높이 ≤0.18, 윗면 = 그 단 비탈 가장 높은 곳)
                        nk = max(1, int(math.ceil(abs(P3[-1][2] - P3[0][2]) / 0.17)))
                        for k in range(nk):
                            xa, xb = a + (b - a) * k / nk, a + (b - a) * (k + 1) / nk
                            za_, zb_ = s.g(*ls.interpolate(xa).coords[0]), s.g(*ls.interpolate(xb).coords[0])
                            zt = max(za_, zb_) + 0.01
                            pa, pb = ls.interpolate(xa).coords[0], ls.interpolate(xb).coords[0]
                            Lk = Line(np.array([[*pa, zt], [*pb, zt]]))
                            if Lk.L < 0.05: continue
                            gz = min(za_, zb_) - MF.SINK
                            c = Lk.uv(Lk.L / 2, off, (zt + gz) / 2)
                            bbox(s.m, "F_granite~v", c, frame(Lk.tan(Lk.L / 2)), (Lk.L / 2 + 0.01, hw, (zt - gz) / 2), 0.02, MF.tint(rg, 1.0, 0.05), s.g, rg, 0.002, 0.004)
                            nst += 1
                        continue
                    nv = Ln.nor(Ln.L / 2)
                    Q = np.asarray(P3); Q[:, :2] += nv[:2] * off
                    Lo = Line(Q)
                    top = (lambda L_: (lambda x: float(L_.at(x)[2]) + 0.005))(Lo)
                    s.Z._ishidatami(Lo, 0.0, Lo.L, hw, 0.0, top, rg); ns += 1
        s.log["石畳 토막"] = ns; s.log["돌계단 단"] = nst

    def lane_drops(s):
        """골목 끝이 찻길보다 0.25 m 넘게 높으면(LN144 입구 0.55 m) 찻길 쪽으로 화강석 단(0.3 m 디딤)을 내려 잇고,
        골목 옆이 0.25 m 넘게 낮은 곳은 맨 판 옆면 대신 화강석 막이돌(옆면 + 갓)로 마감 — 골목 가운데 '단'처럼 떠 보이던 것."""
        rg = rng("drops", s.name); nstep = nedge = 0
        for e in s.LN["edges"]:
            P = np.asarray(e["pts"], float)
            if len(P) < 2 or e["id"] in getattr(s, "net_skip_edges", ()): continue
            for end, nx in ((P[0], P[1]), (P[-1], P[-2])):
                if not s.A.contains(Point(*end[:2])) or not s.road.buffer(0.6).contains(Point(*end[:2])): continue
                v = end[:2] - nx[:2]; v /= np.linalg.norm(v) or 1
                zr = float(s.g(*(end[:2] + v * 1.2))); dz = float(end[2]) - zr
                if dz < 0.25: continue
                n = int(math.ceil(dz / 0.18)); hw = 0.65
                for k in range(n):                                     # k=0 = 맨 아래 단(찻길 쪽)
                    c2 = end[:2] + v * (0.3 * (n - k) - 0.15)
                    zt = zr + dz * (k + 1) / n
                    zt = min(zt, float(end[2]) - 0.005)
                    gz = zr - MF.SINK
                    bbox(s.m, "F_granite~v", np.array([c2[0], c2[1], (zt + gz) / 2]), frame(np.array([v[0], v[1], 0.0])), (0.17, hw, (zt - gz) / 2), 0.02,
                         MF.tint(rg, 1.0, 0.05), s.g, rg, 0.002, 0.004)
                    nstep += 1
        # 골목 옆 낙차 막이돌
        for g in getattr(s.lane, "geoms", [s.lane]):
            ring = g.exterior
            for t in np.arange(0, ring.length - 0.5, 0.5):
                a = np.array(ring.interpolate(t).coords[0]); b = np.array(ring.interpolate(t + 0.5).coords[0])
                m_ = (a + b) / 2
                if not s.A.buffer(-0.3).contains(Point(*m_)): continue
                tv = b - a; L = np.linalg.norm(tv)
                if L < 0.2: continue
                tv /= L; nv = np.array([tv[1], -tv[0]]) if ring.is_ccw else np.array([-tv[1], tv[0]])   # 바깥
                zin = float(s.g(*(m_ - nv * 0.25))); zout = float(s.gz(*(m_ + nv * 0.35)))
                if s.HU.buffer(0.1).contains(Point(*(m_ + nv * 0.2))): continue
                if zin - zout < 0.25 or zin - zout > 2.0: continue
                c2 = m_ + nv * 0.06
                bbox(s.m, "F_granite~v", np.array([c2[0], c2[1], (zin + 0.02 + zout - MF.SINK) / 2]), frame(np.array([tv[0], tv[1], 0.0])), (L / 2 + 0.01, 0.1, (zin + 0.02 - zout + MF.SINK) / 2), 0.015,
                     MF.tint(rg, 0.95, 0.05), s.g, rg, 0.002, 0.004)
                nedge += 1
        s.log["골목 끝 단"] = nstep; s.log["골목 옆 막이돌"] = nedge

    def pad_walls(s):
        """집 단(pads) 옆면을 다시 지음(2026-12-13 지적 105개 중 '마감 혼돈'): 블록아웃의 톱니 단 옆면(T_terrace)·땅 속 막돌 면(W_ishizumi)·
        가파른 땅 조각을 C1 안에서 지우고(cut_blockout), 단 윤곽을 매끈하게 펴서(닫기 0.3 + 단순화) 그 선을 따라 한 가지 방식으로 세움:
        낮으면(0.9 m 안) 콘크리트 판 벽 + 갓, 높으면 돌 옹벽(大谷石·막돌·間知石). 단 윗면 빈 곳은 판으로 메우고, 벽 밑은 땅 띠로 덮어 구멍이 없게."""
        s.pad_lines = []                                            # cut_blockout 이 이 선 둘레 가파른 블록아웃을 지움
        n_lo = n_hi = 0
        pads = [h for h in s.R["houses"] if h.get("pad") and Polygon(h["pad"]).buffer(0).intersects(s.A)]
        PG = {h["id"]: Polygon(h["pad"]).buffer(0) for h in pads}
        NC = getattr(s, "net_clear", None)
        if NC is not None:                                          # 동선 v2 길 자리는 단에서 뺌(단 윗면 메움이 길 위에 판으로 뜨던 것)
            for k_, g_ in list(PG.items()):
                q_ = g_.difference(NC.buffer(0.02))
                if q_.geom_type != "Polygon": q_ = max(getattr(q_, "geoms", [q_]), key=lambda q: q.area) if not q_.is_empty else q_
                if not q_.is_empty: PG[k_] = q_
        TOP = {h["id"]: float(np.mean(h.get("zr") or [h["z"], h["z"]])) for h in pads}
        for k, h in enumerate(sorted(pads, key=lambda h: h["id"])):
            G = PG[h["id"]]; zt = TOP[h["id"]]
            S = G.buffer(0.3, join_style=2).buffer(-0.25, join_style=2).simplify(0.12)
            if S.geom_type != "Polygon": S = max(getattr(S, "geoms", [S]), key=lambda q: q.area)
            # 윗면 메움(닫기로 넓어진 곳)
            fill = S.difference(G.buffer(-0.02))
            for q in getattr(fill, "geoms", [fill]):
                if q.geom_type != "Polygon" or q.area < 0.02 or not s.A.intersects(q): continue
                ring = np.asarray(q.exterior.coords)[:-1]
                if len(ring) < 3: continue
                hull(s.m, "T_terrace", [np.r_[p_, zt + 0.005] for p_ in ring] + [np.r_[p_, zt - 0.4] for p_ in ring], (0.5, 0.5, 0.5, 1)) if q.convex_hull.area < q.area * 1.15 else None
            ring = LineString(S.exterior.coords)
            ccw = Polygon(S.exterior.coords).exterior.is_ccw
            L = ring.length; xs = np.arange(0, L, 0.35)
            run = []
            def flush(run):
                nonlocal n_lo, n_hi
                if len(run) < 2: return
                P = np.array([r[0] for r in run]); Zo = np.array([r[1] for r in run]); NV = np.array([r[2] for r in run])
                hgt = zt - Zo
                s.pad_lines.append(LineString(P))
                if hgt.max() < 0.9:                                      # 콘크리트 판 벽(기초처럼) + 갓
                    rg_ = rng("padw", h["id"], len(s.pad_lines))
                    col = MF.tint(rg_, 0.62, 0.03)
                    for j in range(len(P) - 1):
                        a_, b_ = P[j], P[j + 1]; L_ = float(np.linalg.norm(b_ - a_))
                        if L_ < 0.02: continue
                        tv = (b_ - a_) / L_; nv = (NV[j] + NV[j + 1]) / 2; nv /= np.linalg.norm(nv) or 1
                        zb_ = min(Zo[j], Zo[j + 1]) - 0.3
                        ax = frame(np.array([tv[0], tv[1], 0.0]))
                        c_ = (a_ + b_) / 2 - nv * 0.06
                        bbox(s.m, "W_kiso~v", np.array([c_[0], c_[1], (zt + zb_) / 2]), ax, (L_ / 2 + 0.012, 0.075, (zt - zb_) / 2), 0.0, col)
                        cc = (a_ + b_) / 2 - nv * 0.05
                        bbox(s.m, "W_kiso~v", np.array([cc[0], cc[1], zt + 0.015]), ax, (L_ / 2 + 0.012, 0.09, 0.02), 0.006, MF.tint(rg_, 0.66, 0.02))   # 갓
                    n_lo += 1
                else:
                    kind = "rc" if hgt.max() > 2.0 else "ishizumi"
                    bat = 0.08 if kind == "kenchi" else 0.12
                    nv = NV.mean(0); nv /= np.linalg.norm(nv) or 1
                    Pw = P + nv[None, :] * 0.0
                    Ln = Line(np.c_[Pw, np.full(len(Pw), zt)]); hi = 1 if np.dot(-Ln.nor(Ln.L / 2), nv) > 0 else -1
                    w = dict(pts=[[float(x), float(y), zt] for x, y in Pw], top=[zt + 0.02] * len(Pw), bot=list(map(float, Zo - 0.05)),
                             hi=hi, kind=kind, path=None, curved=len(Pw) > 3, cap=None, rail=None, drain_holes=int(Ln.L / 2.0) if hgt.max() > 1.0 else 0)
                    try:
                        s.Z._wall(oya_id(800000 + k * 50 + len(s.pad_lines)) if hgt.max() < 1.6 else 800000 + k * 50 + len(s.pad_lines), w); n_hi += 1
                    except Exception as ex:
                        print("[finish11] 단 옹벽 건너뜀", h["id"], ex)
                # 벽 밑 땅 띠(옛 비탈을 지운 자리 덮개): 바깥 1.0 m, 걷는 길 위는 안 깖
                for j in range(len(P) - 1):
                    a_, b_ = P[j], P[j + 1]; nv = (NV[j] + NV[j + 1]) / 2; nv /= np.linalg.norm(nv) or 1
                    quad = Polygon([a_, b_, b_ + nv * 1.0, a_ + nv * 1.0])
                    if s.walk.buffer(0.05).intersects(quad) or s.HU.intersects(quad): continue
                    za, zb2 = Zo[j], Zo[j + 1]
                    strip(s.m, "T_ground", [np.r_[a_, za + 0.01], np.r_[b_, zb2 + 0.01]], [np.r_[a_ + nv * 1.0, s.gz(*(a_ + nv * 1.0))], np.r_[b_ + nv * 1.0, s.gz(*(b_ + nv * 1.0))]], (0.5, 0.5, 0.5, 1))
                    strip(s.m, "T_ground", [np.r_[a_ + nv * 1.0, s.gz(*(a_ + nv * 1.0))], np.r_[b_ + nv * 1.0, s.gz(*(b_ + nv * 1.0))]], [np.r_[a_, za + 0.01], np.r_[b_, zb2 + 0.01]], (0.5, 0.5, 0.5, 1))
            for x in xs:
                p = np.array(ring.interpolate(x).coords[0]); p2 = np.array(ring.interpolate(min(x + 0.1, L)).coords[0])
                t = p2 - p; tl = np.linalg.norm(t)
                if tl < 1e-6: continue
                t /= tl; nout = np.array([t[1], -t[0]]) if ccw else np.array([-t[1], t[0]])
                if not s.A.buffer(-0.3).contains(Point(*p)): flush(run); run = []; continue
                if s.HU.buffer(0.35).contains(Point(*p)): flush(run); run = []; continue       # 집 벽 밑 = 기초(집 몫)
                if NC is not None and NC.buffer(0.7).contains(Point(*p)): flush(run); run = []; continue   # 동선 v2 길 옆은 c1net 옹벽이 맡음
                zo = None; higher = False
                for dd in (0.4, 0.8, 1.2):
                    q = Point(*(p + nout * dd))
                    other = [hid for hid, g2 in PG.items() if hid != h["id"] and g2.contains(q)]
                    if other:
                        z2 = TOP[other[0]]
                        if z2 >= zt - 0.25: higher = True; break
                        zo = z2 if zo is None else min(zo, z2); break
                    zw = s.walkz(*q.coords[0]) if s.walk.contains(q) else None
                    zz = zw if zw is not None else s.gz(*q.coords[0])
                    zo = zz if zo is None else min(zo, zz)
                if higher or zo is None or zt - zo < 0.25: flush(run); run = []; continue
                run.append((p, zo, nout))
            flush(run)
        s.log["단 콘크리트 벽"] = n_lo; s.log["단 돌 옹벽"] = n_hi

    def cliff_walls(s):
        """땅 속 막돌 판(W_ishizumi = 땅 높이 차의 선 면, 사용자: "이 재질 진짜 싫음")을 C1 안에서 전부 걷어 내고 그 선 따라 진짜 옹벽으로:
        낮으면(0.9 m 안) 콘크리트 판 벽 + 갓, 높으면 돌 옹벽(大谷石·막돌·間知石). 선 면은 cut_blockout 이 지움(pad_lines 에 더함)."""
        import trimesh
        from shapely.ops import linemerge
        from walk_net import hits
        orig = os.path.join(HERE, "data", "blockout_orig", "SM_Terrain.glb")
        sc = trimesh.load(orig if os.path.exists(orig) else os.path.join(s.mesh_dir, "SM_Terrain.glb"), force="scene")
        steep, flat = [], []
        x0, y0, x1, y1 = s.A.bounds
        for node in sc.graph.nodes_geometry:
            T, gk = sc.graph[node]; m = sc.geometry[gk]; nm = getattr(m.visual.material, "name", "")
            v = trimesh.transform_points(m.vertices, T); P3 = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)[m.faces]
            c = P3.mean(1); P3 = P3[(c[:, 0] > x0 - 2) & (c[:, 0] < x1 + 2) & (c[:, 1] > y0 - 2) & (c[:, 1] < y1 + 2)]
            if len(P3) == 0: continue
            n = np.cross(P3[:, 1] - P3[:, 0], P3[:, 2] - P3[:, 0]); nz = np.abs(n[:, 2]) / (np.linalg.norm(n, axis=1) + 1e-9)
            if nm == "W_ishizumi": steep.append(P3[nz < 0.55])
            flat.append(P3[nz >= 0.55])
        steep = np.concatenate(steep) if steep else np.zeros((0, 3, 3)); flat = np.concatenate(flat)
        if len(steep) == 0: return
        segs = []
        for t3 in steep:                                               # 선 면 삼각형 → 위에서 본 선분(가장 먼 두 점)
            P2 = t3[:, :2]; d = [(np.hypot(*(P2[i] - P2[j])), i, j) for i, j in ((0, 1), (1, 2), (0, 2))]
            L_, i, j = max(d)
            if L_ > 0.02: segs.append(LineString([tuple(np.round(P2[i], 2)), tuple(np.round(P2[j], 2))]))
        lines = linemerge(unary_union(segs))
        lines = [l for l in getattr(lines, "geoms", [lines]) if l.length > 0.6]
        C = steep.mean(1)[:, :2]; ZT = steep[:, :, 2].max(1); ZB = steep[:, :, 2].min(1)
        from scipy.spatial import cKDTree
        KT = cKDTree(C)
        def topz(P):
            H = hits(flat, P[:, 0], P[:, 1]); return np.array([z.max() if len(z) else np.nan for z, _ in H])
        nw = 0; s.cliff_n = 0
        for k, ln in enumerate(sorted(lines, key=lambda l: (round(l.centroid.x, 1), round(l.centroid.y, 1)))):
            L = ln.length; xs = np.arange(0, L + 1e-6, 0.35)
            P = np.array([ln.interpolate(x).coords[0] for x in xs])
            if len(P) < 2: continue
            t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
            nrm = np.c_[-t[:, 1], t[:, 0]]
            za = topz(P + nrm * 0.35); zb_ = topz(P - nrm * 0.35)
            zt = np.empty(len(P)); zl = np.empty(len(P))
            for i, p in enumerate(P):
                ii = KT.query_ball_point(p, 0.45)
                zt[i] = ZT[ii].max() if ii else np.nan; zl[i] = ZB[ii].min() if ii else np.nan
            hiA = np.nanmean(za) > np.nanmean(zb_) if not (np.all(np.isnan(za)) or np.all(np.isnan(zb_))) else True
            nv_low = -nrm if hiA else nrm                              # 벽 앞(낮은 쪽)
            run = []
            def flush(run, k=k):
                nonlocal nw
                NC = getattr(s, "net_clear", None)
                if NC is not None: run = [i for i in run if not NC.buffer(0.7).contains(Point(*P[i]))]   # 동선 v2 길·길 옆 0.7 m 는 c1net 옹벽이 맡음
                if len(run) < 2: return
                Pr = P[run]; Zt = zt[run]; Zb = zl[run]; NV = nv_low[run]
                hgt = Zt - Zb
                if np.nanmax(hgt) < 0.25: return
                s.pad_lines.append(LineString(Pr))
                if np.nanmax(hgt) < 0.9:
                    rg_ = rng("cliffw", k, len(s.pad_lines)); col = MF.tint(rg_, 0.62, 0.03)
                    for j in range(len(Pr) - 1):
                        a_, b_ = Pr[j], Pr[j + 1]; L_ = float(np.linalg.norm(b_ - a_))
                        if L_ < 0.02: continue
                        tv = (b_ - a_) / L_; nv = (NV[j] + NV[j + 1]) / 2; nv /= np.linalg.norm(nv) or 1
                        zt_ = max(Zt[j], Zt[j + 1]); zbb = min(Zb[j], Zb[j + 1]) - 0.3
                        ax = frame(np.array([tv[0], tv[1], 0.0])); c_ = (a_ + b_) / 2 - nv * 0.06
                        bbox(s.m, "W_kiso~v", np.array([c_[0], c_[1], (zt_ + zbb) / 2]), ax, (L_ / 2 + 0.012, 0.075, (zt_ - zbb) / 2), 0.0, col)
                        bbox(s.m, "W_kiso~v", np.array([c_[0], c_[1], zt_ + 0.015]), ax, (L_ / 2 + 0.012, 0.09, 0.02), 0.006, MF.tint(rg_, 0.66, 0.02))
                else:
                    kind = "rc" if np.nanmax(hgt) > 2.0 else "ishizumi"
                    nv = NV.mean(0); nv /= np.linalg.norm(nv) or 1
                    Ln = Line(np.c_[Pr, Zt]); hi = 1 if np.dot(-Ln.nor(Ln.L / 2), nv) > 0 else -1
                    w = dict(pts=[[float(x), float(y), float(z)] for (x, y), z in zip(Pr, Zt)], top=list(map(float, Zt + 0.02)), bot=list(map(float, Zb - 0.05)),
                             hi=hi, kind=kind, path=None, curved=len(Pr) > 3, cap=None, rail=None, drain_holes=int(Ln.L / 2.0) if np.nanmax(hgt) > 1.0 else 0)
                    wid = 850000 + k * 20 + len(s.pad_lines)
                    try: s.Z._wall(oya_id(wid) if np.nanmax(hgt) < 1.6 else wid, w)
                    except Exception as ex: print("[finish11] 비탈 옹벽 건너뜀", k, ex)
                nw += 1
            for i in range(len(P)):
                ok = not np.isnan(zt[i]) and not s.HU.buffer(0.25).contains(Point(*P[i])) and s.A.buffer(-0.3).contains(Point(*P[i]))
                if ok: run.append(i)
                else: flush(run); run = []
            flush(run)
        s.cliff_n = len(lines)
        s.log["비탈 선"] = len(lines); s.log["비탈 옹벽"] = nw

    def cut_blockout(s):
        """C1 안 옛 블록아웃 정리: 단 벽(pad_lines) 1.3 m 안의 가파른 T_terrace(단 옆 톱니)·W_ishizumi(땅 속 막돌 면)·가파른 T_ground 를 지움.
        원본은 mesh/_orig/ 에 한 번 보관하고 매번 원본에서 다시 자름(되풀이해도 같은 결과)."""
        import shutil
        lines = unary_union(getattr(s, "pad_lines", []))
        if lines.is_empty: return
        zone = lines.buffer(1.3).union(getattr(s, "net_clear", Polygon())).intersection(s.A.buffer(-0.1))
        from shapely import prepared
        Z = prepared.prep(zone)
        tot = 0
        for fn, mats in (("SM_Paths.glb", ("T_terrace",)), ("SM_Terrain.glb", ("W_ishizumi", "T_ground"))):
            path = os.path.join(s.mesh_dir, fn); orig = os.path.join(HERE, "data", "blockout_orig", fn)   # 원본(저장소에 보관, .gdignore)
            os.makedirs(os.path.dirname(orig), exist_ok=True)
            if not os.path.exists(orig): shutil.copy2(path, orig)
            shutil.copy2(orig, path)
            def drop(V, idx, mname, mats=mats):
                if mname not in mats: return np.zeros(len(idx), bool)
                T3 = V[idx]; n = np.cross(T3[:, 1] - T3[:, 0], T3[:, 2] - T3[:, 0]); nz = np.abs(n[:, 2]) / (np.linalg.norm(n, axis=1) + 1e-9)
                c = T3.mean(1)
                steep = nz < (0.55 if mname != "T_ground" else 0.45)
                out = np.zeros(len(idx), bool)
                for i in np.where(steep)[0]:
                    out[i] = Z.contains(Point(c[i, 0], c[i, 1]))
                return out
            tot += kit.cut_glb(path, drop, tri=True)
        s.log["지운 블록아웃 삼각형"] = tot

    def pad_faces(s):
        """3차-1: 블록아웃에 '판 + 재질'로 남은 선 면(집 단 옆면 T_terrace, 땅 속 W_ishizumi)을 찾아 돌 하나하나 옹벽(v10 Zone._wall)으로 덮음.
        집 벽 바로 밑(기초)·이미 마감된 옹벽 줄 0.3 m 안·0.3 m 안 되는 낮은 면은 뺌. 돌은 法勾配 만큼 앞으로 내 놓아 뒤 판이 안 비침."""
        import trimesh
        from shapely.ops import linemerge
        segs = []
        mesh_dir = s.mesh_dir
        for fn, mats in (("SM_Paths.glb", ("T_terrace",)), ("SM_Terrain.glb", ("W_ishizumi",))):
            sc = trimesh.load(os.path.join(mesh_dir, fn), force="scene")
            for node in sc.graph.nodes_geometry:
                T, gk = sc.graph[node]; m = sc.geometry[gk]
                if getattr(m.visual.material, "name", "") not in mats: continue
                v = trimesh.transform_points(m.vertices, T); P3 = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)[m.faces]
                n = np.cross(P3[:, 1] - P3[:, 0], P3[:, 2] - P3[:, 0]); nl = np.linalg.norm(n, axis=1) + 1e-9
                vert = np.abs(n[:, 2]) / nl < 0.3
                for tri, nn in zip(P3[vert], n[vert]):
                    c = tri.mean(0)
                    if not s.A.buffer(-0.2).contains(Point(c[0], c[1])): continue
                    nxy = nn[:2] / (np.linalg.norm(nn[:2]) or 1)
                    t = np.array([-nxy[1], nxy[0]]); u = tri[:, :2] @ t
                    a = tri[int(np.argmin(u)), :2]; b = tri[int(np.argmax(u)), :2]
                    if np.linalg.norm(b - a) < 0.02: continue
                    segs.append((a, b, float(tri[:, 2].max()), float(tri[:, 2].min()), nxy))
        if not segs: s.log["판 옹벽"] = 0; return
        # 5 cm 로 붙여 이어진 줄로
        q = lambda p: (round(p[0] / 0.05) * 0.05, round(p[1] / 0.05) * 0.05)
        lines = [LineString([q(a), q(b)]) for a, b, *_ in segs if q(a) != q(b)]
        merged = linemerge(unary_union(lines))
        from shapely.strtree import STRtree
        mids = [Point(*((a + b) / 2)) for a, b, *_ in segs]; tree = STRtree(mids)
        done_lines = unary_union([LineString(r["line"]) for r in s.WV["runs"] if wall_eligible(r) and len(r["line"]) > 1]) if s.WV["runs"] else None
        HUi = s.HU.buffer(-0.05)
        n_ok = 0
        for k, ml in enumerate(getattr(merged, "geoms", [merged])):
            if ml.length < 0.6: continue
            ml = ml.simplify(0.04)
            xs = np.arange(0, ml.length + 1e-6, 0.4) if ml.length > 0.8 else np.array([0, ml.length])
            if xs[-1] < ml.length - 0.05: xs = np.r_[xs, ml.length]
            pts, tops, bots, nors = [], [], [], []
            for x in xs:
                p = ml.interpolate(x); idx = tree.query(p.buffer(0.35))
                if len(idx) == 0: continue
                near = [segs[int(i)] for i in idx]
                zt = max(sg[2] for sg in near); zb = min(sg[3] for sg in near)
                nv = np.mean([sg[4] for sg in near], axis=0); nv /= np.linalg.norm(nv) or 1
                pts.append((p.x, p.y)); tops.append(zt); bots.append(zb); nors.append(nv)
            if len(pts) < 2: continue
            P = np.asarray(pts); T_ = np.asarray(tops); B_ = np.asarray(bots); h = float(np.max(T_ - B_))
            if h < 0.3: continue
            mid = P[len(P) // 2]; nv = np.mean(nors, axis=0); nv /= np.linalg.norm(nv) or 1
            if HUi.contains(Point(*(mid - nv * 0.3))) and HUi.distance(Point(*mid)) < 0.25: continue      # 집 벽 바로 밑 = 기초(집 몫)
            if done_lines is not None and np.mean([done_lines.distance(Point(*p_)) < 0.3 for p_ in P]) > 0.6: continue      # 이미 돌로 쌓은 옹벽 줄
            if h < 0.8:                                                     # 낮은 단 = 콘크리트 기초·블록 띠(막돌을 한 줄로 늘어놓으면 바위 줄처럼 보였음)
                rg_ = rng("padlow", k)
                for j in range(len(P) - 1):
                    a_, b_ = P[j], P[j + 1]; L_ = float(np.linalg.norm(b_ - a_))
                    if L_ < 0.05: continue
                    tv = (b_ - a_) / L_; zt_ = max(T_[j], T_[j + 1]) + 0.02; zb_ = min(B_[j], B_[j + 1]) - 0.25
                    c_ = (a_ + b_) / 2 + nv * 0.07
                    bbox(s.m, "W_kiso", np.array([c_[0], c_[1], (zt_ + zb_) / 2]), frame(np.array([tv[0], tv[1], 0.0])), (L_ / 2 + 0.005, 0.07, (zt_ - zb_) / 2), 0.012,
                         MF.tint(rg_, 0.95, 0.04), s.g, rg_, 0.0, 0.0)
                n_ok += 1; continue
            kind = "rc" if h > 2.0 else "ishizumi"
            bat = 0.08 if kind == "kenchi" else 0.12
            P = P + nv * (bat * h + 0.04)                                  # 기운 돌 윗단이 뒤 판보다 앞에 오게
            Ln = Line(np.c_[P, T_]); hi = 1 if np.dot(-Ln.nor(Ln.L / 2), nv) > 0 else -1
            w = dict(pts=[[float(x), float(y), float(z)] for (x, y), z in zip(P, T_)], top=list(map(float, T_ + 0.02)), bot=list(map(float, B_)),
                     hi=hi, kind=kind, path=None, curved=len(P) > 3, cap=None, rail=None, drain_holes=int(Ln.L / 2.0) if h > 1.0 else 0)
            try:
                s.Z._wall(oya_id(900000 + k) if h < 1.2 else 900000 + k, w); n_ok += 1
            except Exception as ex:
                print("[finish11] 판 옹벽 건너뜀", k, ex)
        s.log["판 옹벽"] = n_ok

    # ---------------------------------------------------------- 손 디자인 층(구역마다 눈으로 보고 정한 것 + 빈자리 채우기)
    def design(s):
        """선로 옆 헌 레일 울타리, 큰 녹나무·벚나무·감나무·관목(빈 땅 넓이 보고), 집 문 옆 화분 무리, 집 밑 물통·호스."""
        rg = s.Z.rng("design", s.name)
        busy = unary_union([s.walk, s.rail.buffer(0.6), s.HU.buffer(0.15)])
        free = s.A.buffer(-0.3).difference(busy)
        # 1) 선로 울타리(廃レール柵): 선로 띠 가장자리 안쪽 0.35 m, 건널목·찻길 2 m 안은 비움. 기둥 2.4 m 마다, 가로 관 둘.
        nf = 0
        edge = s.rail.buffer(-0.35).boundary.intersection(s.A) if not getattr(s, "fence_more", False) else LineString()
        gap = s.cross.buffer(2.0).union(s.road.buffer(0.4))
        for L_ in getattr(edge, "geoms", [edge]):
            if L_.is_empty or L_.length < 3: continue
            seg = L_.difference(gap)
            for q in getattr(seg, "geoms", [seg]):
                if q.is_empty or q.length < 2.4: continue
                xs = np.linspace(0, q.length, max(2, int(q.length / 2.4) + 1))
                P = [np.array(q.interpolate(x).coords[0]) for x in xs]
                Z = [s.gz(*p) for p in P]
                col = (0.32, 0.2, 0.13, 1)
                for p, z in zip(P, Z):
                    bbox(s.m, "X_paint~v", np.array([p[0], p[1], z + 0.45]), np.eye(3), (0.035, 0.035, 0.75), 0.005, col)   # 헌 레일 기둥(땅 속 0.3)
                for hh in (0.5, 1.05):
                    for (p, z), (p2, z2) in zip(zip(P, Z), list(zip(P, Z))[1:]):
                        tube(s.m, "X_paint~v", [p[0], p[1], z + hh], [p2[0], p2[1], z2 + hh], 0.024, 8, (0.36, 0.24, 0.15, 1))
                nf += 1
        # 2) 나무: 빈 땅 안에서 둘레까지 거리(여유)로 고름
        cand = []
        x0, y0, x1, y1 = s.A.bounds
        for x in np.arange(x0, x1, 0.8):
            for y in np.arange(y0, y1, 0.8):
                P = Point(x, y)
                if free.contains(P): cand.append((x, y, free.boundary.distance(P)))
        trees = []
        def far(p, d): return all(np.hypot(p[0] - t["x"], p[1] - t["y"]) > d for t in trees)
        cand.sort(key=lambda c: -c[2])
        for x, y, r in cand:                                    # 큰 녹나무 하나(여유 5 m 넘는 가장 넓은 곳)
            if r > 3.0: trees.append(dict(id="C_kusu", kind="sp:kusu", x=x, y=y, h=12.0)); break
        for x, y, r in cand:                                    # 선로 둑 벚나무(선로에서 2~5 m, 서로 7 m)
            d = s.rail.distance(Point(x, y))
            if 1.2 < d < 5 and r > 1.6 and far((x, y), 7.0): trees.append(dict(id="C_sakura%d" % len(trees), kind="sp:sakura", x=x, y=y, h=7.0))
        for x, y, r in cand:                                    # 집 마당 감나무(집에서 3 m 안, 여유 1.8)
            if s.HU.distance(Point(x, y)) < 3 and r > 1.8 and far((x, y), 9.0): trees.append(dict(id="C_kaki%d" % len(trees), kind="sp:kaki", x=x, y=y, h=5.0))
        for x, y, r in cand:                                    # 관목: 집 밑·담 밑 좁은 빈 땅
            if 0.7 < r < 1.6 and s.HU.distance(Point(x, y)) < 1.6 and far((x, y), 2.2): trees.append(dict(id="C_shrub%d" % len(trees), kind="sp:shrub", x=x, y=y, h=1.6))
        for t in trees: t["z"] = s.gz(t["x"], t["y"])
        s.trees = trees
        # 3) 화분 무리: 문이 길 쪽(평평·0.3 m 안)인 집 문 옆, 벽에 붙여 3~6개
        npot = 0
        for h in s.houses:
            d = h.get("door")
            if not d or not s.A.contains(Point(*d["at"])) or d.get("steps", 0) or abs(d.get("dz", 0)) > 0.3: continue
            at = np.array(d["at"]); out = np.array(d["lane_at"]) - at; out /= np.linalg.norm(out) or 1
            side = np.array([-out[1], out[0]]) * rg.choice([-1, 1])
            for k in range(int(rg.integers(3, 7))):
                q = at + side * (0.75 + 0.32 * k + rg.uniform(-0.05, 0.05)) + out * (0.18 + rg.uniform(0, 0.2) * (k % 2))
                if s.walk.buffer(-0.45).contains(Point(*q)) or not s.HU.buffer(0.7).contains(Point(*q)) or s.HU.contains(Point(*q)) or s.shopfront.contains(Point(*q)): continue
                z = s.g(*q); r = rg.uniform(0.11, 0.2); hh = r * rg.uniform(1.0, 1.5)
                tc = [(0.55, 0.3, 0.2, 1), (0.25, 0.25, 0.27, 1), (0.6, 0.55, 0.5, 1), (0.3, 0.38, 0.5, 1)][int(rg.integers(0, 4))]
                tube(s.m, "X_paint~v", [q[0], q[1], z], [q[0], q[1], z + hh], r, 10, tc)
                lc = (0.2 + rg.uniform(0, .1), 0.35 + rg.uniform(0, .15), 0.15, 1)
                tube(s.m, "X_paint~v", [q[0], q[1], z + hh - 0.03], [q[0], q[1], z + hh + 0.015], r * 1.08, 10, tc)   # 화분 테(입술)
                bbox(s.m, "F_joint~v", np.array([q[0], q[1], z + hh - 0.02]), np.eye(3), (r * 0.7, r * 0.7, 0.01), 0.0, (0.22, 0.17, 0.12, 1))   # 흙
                foliage(s.m, q, z + hh - 0.02, r * 1.3, r * rg.uniform(1.4, 2.6), rg, lc); npot += 1
        # 4) 집 밑 틈 막기(基礎 치마벽): 집 바닥(z)보다 바깥 땅이 0.15 m 넘게 낮은 변은 콘크리트 벽을 땅 − 0.3 까지(하늘이 비치는 틈 없게)
        nsk = 0
        for h in s.houses:
            P = s.hpoly[h["id"]]
            if not s.A.intersects(P) or P.geom_type != "Polygon": continue
            z = float(h["z"]); C = np.asarray(P.exterior.coords)
            for a, b in zip(C[:-1], C[1:]):
                L = np.hypot(*(b - a))
                if L < 0.2: continue
                t = (b - a) / L; nrm = np.array([t[1], -t[0]])
                if P.contains(Point(*((a + b) / 2 + nrm * 0.1))): nrm = -nrm          # 바깥쪽
                for k in range(int(math.ceil(L / 1.0))):
                    u0, u1 = k * L / math.ceil(L / 1.0), (k + 1) * L / math.ceil(L / 1.0)
                    q0, q1 = a + t * u0, a + t * u1
                    gzs = [s.g(*(q + nrm * 0.25)) for q in (q0, q1, (q0 + q1) / 2)]
                    if z - min(gzs) < 0.15: continue
                    lo = min(gzs) - 0.3
                    pts = []
                    for q in (q0, q1):
                        for oo in (-0.15, 0.03):
                            r = q + nrm * oo; pts += [(r[0], r[1], z + 0.02), (r[0], r[1], lo)]
                    hull(s.m, "F_kerb~v", np.array(pts), (0.55, 0.55, 0.53, 1), s.g); nsk += 1
        s.log["집 밑 치마"] = nsk
        s.log["울타리 줄"] = nf; s.log["나무"] = len(trees); s.log["화분"] = npot

    # ---------------------------------------------------------- 찻길: 흰 가장자리 선·측구 뚜껑
    def road_edges(s):
        rd = s.road.intersection(s.A.buffer(-0.05))
        nline = nlid = 0
        other = unary_union([s.lane, s.side, s.cross, s.rail]).buffer(0.6)
        for poly in getattr(rd, "geoms", [rd]):
            if poly.geom_type != "Polygon": continue
            for ring in [poly.exterior]:
                ring = LineString(ring.coords)
                Q = MF.kit.smooth(np.asarray([ring.interpolate(t).coords[0] for t in np.arange(0, ring.length, 0.5)]), 1)
                if len(Q) < 4: continue
                ccw = Polygon(Q).exterior.is_ccw
                runs, cur = [], []
                for i in range(len(Q)):
                    a = Q[i]; b = Q[(i + 1) % len(Q)]; t = b - a; L = np.linalg.norm(t)
                    if L < 1e-6: continue
                    t /= L; nin = np.array([-t[1], t[0]]) if ccw else np.array([t[1], -t[0]])          # 안쪽(길 쪽)
                    outp = Point(*(a - nin * 0.5))
                    on_edge = s.A.buffer(-0.3).contains(Point(*a)) and not other.contains(outp) and not other.contains(Point(*(a + nin * 0.4)))
                    if on_edge: cur.append((a, nin))
                    elif cur: runs.append(cur); cur = []
                if cur: runs.append(cur)
                for run in runs:
                    if len(run) < 4: continue
                    # 집·벽에 붙은 가장자리 = 측구 뚜껑(폭 0.3, 0.5 m 마다), 아니면 흰 선만
                    walled = np.mean([s.HU.buffer(1.2).contains(Point(*(a - n_ * 0.6))) for a, n_ in run]) > 0.5
                    off_line = 0.45                                           # 바깥 선은 측구 안쪽
                    Lp, Rp = [], []
                    for a, n_ in run:
                        p = a + n_ * off_line; z = s.g(*p) + 0.006
                        Lp.append([*(p - n_ * 0.075), z]); Rp.append([*(p + n_ * 0.075), z])
                    strip(s.m, "F_line_white~v", Lp, Rp, (0.92, 0.92, 0.9, 1)); nline += 1
                    if not walled:                                              # L자 측구(L形側溝): 길 가장자리 0.3 m 콘크리트 판(가장자리로 1.5 cm 기욺) + 바깥 턱 0.1 m, 0.5 m 마다 이음
                        for k in range(0, len(run) - 1):
                            a, n_ = run[k]; b, _ = run[k + 1]
                            t = b - a; L = np.linalg.norm(t)
                            if L < 0.2: continue
                            t /= L; m_ = (a + b) / 2
                            ax = np.stack([np.r_[t, 0], np.r_[n_, 0], np.array([0, 0, 1.0])], 1)
                            zr = s.g(*(m_ + n_ * 0.35)); zo = s.gz(*(m_ - n_ * 0.3))
                            col = MF.tint(rng("lg", nlid), 0.6, 0.03)
                            if k % 30 == 15: s._grate(np.r_[m_ + n_ * 0.17, zr], ax, L / 2 - 0.004, 0.15)          # 빗물받이(集水桝): 판 대신 구멍 + 쇠 격자
                            else: bbox(s.m, "W_kiso~v", np.r_[m_ + n_ * 0.17, zr - 0.1], ax, (L / 2 - 0.004, 0.15, 0.1), 0.0, col)        # 판(윗면 = 길 높이)
                            bbox(s.m, "W_kiso~v", np.r_[m_ - n_ * 0.04, max(zr, zo) - 0.08], ax, (L / 2 - 0.004, 0.06, 0.08 + max(0.0, 0.1 - max(0.0, zo - zr) * 0) ), 0.008, col)   # 바깥 턱
                            nlid += 1
                    if walled:
                        for k in range(0, len(run) - 1):
                            a, n_ = run[k]; b, _ = run[k + 1]
                            c = (a + b) / 2 + n_ * 0.17; t = b - a; L = np.linalg.norm(t)
                            if L < 0.2: continue
                            t /= L; z = s.g(*c) + 0.012
                            ax = np.stack([np.r_[t, 0], np.r_[n_, 0], np.array([0, 0, 1.0])], 1)
                            if k % 9 == 4: s._grate(np.r_[c, z - 0.01], ax, L / 2 - 0.006, 0.16)                 # 측구 뚜껑 사이 쇠 격자 뚜껑(グレーチング)
                            else: bbox(s.m, "F_kerb~v", np.r_[c, z - 0.04], ax, (L / 2 - 0.006, 0.16, 0.05), 0.008, (0.5, 0.5, 0.49, 1))
                            nlid += 1
        s.log["흰 선 토막"] = nline; s.log["측구 뚜껑"] = nlid

    def _grate(s, top, ax, hl, hw):
        """쇠 격자 뚜껑(グレーチング, 사용자 핀 "하수구면 좀 더 디테일"): 어두운 구멍(물 고인 바닥) + 테두리 앵글 + 바닥 받침 + 가로 날 0.03 m 간격(진짜 틈)."""
        top = np.asarray(top, float); u = ax[:, 0]; v = ax[:, 1]; Z = np.array([0, 0, 1.0])
        dk = (0.09, 0.09, 0.09, 1); st = (0.24, 0.23, 0.22, 1)
        bbox(s.m, "F_hole~v", top - Z * 0.32, ax, (hl, hw, 0.01), 0.0, dk)                              # 구멍 바닥
        for sg in (-1, 1):                                                                              # 구멍 벽(콘크리트)
            bbox(s.m, "W_kiso~v", top + v * sg * (hw - 0.02) - Z * 0.17, ax, (hl, 0.02, 0.16), 0.0, (0.35, 0.35, 0.34, 1))
            bbox(s.m, "W_kiso~v", top + u * sg * (hl - 0.02) - Z * 0.17, ax, (0.02, hw, 0.16), 0.0, (0.35, 0.35, 0.34, 1))
            bbox(s.m, "X_steel~v", top + v * sg * (hw - 0.012) - Z * 0.012, ax, (hl, 0.012, 0.012), 0.002, st)   # 테두리
            bbox(s.m, "X_steel~v", top + u * sg * (hl - 0.012) - Z * 0.012, ax, (0.012, hw, 0.012), 0.002, st)
        for x in np.arange(-hl + 0.035, hl - 0.03, 0.032):                                              # 날(길 방향에 가로)
            bbox(s.m, "X_steel~v", top + u * x - Z * 0.018, ax, (0.0045, hw - 0.02, 0.018), 0.0, st)
        for y in (-hw * 0.5, hw * 0.5):                                                                 # 날 묶는 가는 봉
            bbox(s.m, "X_steel~v", top + v * y - Z * 0.03, ax, (hl - 0.02, 0.004, 0.004), 0.0, st)

    # ---------------------------------------------------------- 건널목
    def _crossbuck(s, base, face, rg):
        """경보기 한 대: 기둥(흰·검 띠) + X 표지(노랑·검) + 빨간 등 둘(검은 차양) + 방향 표지 + 스피커."""
        f = np.array([face[0], face[1], 0.0]); f /= np.linalg.norm(f) or 1; side = np.array([-f[1], f[0], 0.0])
        z0 = base[2]; B = np.asarray(base, float)
        if not hasattr(s, "cb_bases"): s.cb_bases = []
        s.cb_bases.append((B.copy(), f.copy()))                                # 이름판 붙일 자리(finish11_more)
        for k in range(6):                                                      # 기둥 아래 1.2 m 노랑·검 띠, 위는 흰색
            col = (0.95, 0.8, 0.1, 1) if k % 2 == 0 else (0.08, 0.08, 0.08, 1)
            tube(s.m, "X_paint~v", B + np.array([0, 0, -0.3 + k * 0.25 if k else -0.3]), B + np.array([0, 0, (k + 1) * 0.25]), 0.06, 10, col)
        tube(s.m, "X_paint~v", B + np.array([0, 0, 1.5]), B + np.array([0, 0, 3.4]), 0.055, 10, (0.9, 0.9, 0.88, 1))
        tube(s.m, "X_paint~v", B + np.array([0, 0, 3.38]), B + np.array([0, 0, 3.46]), 0.075, 10, (0.15, 0.15, 0.15, 1))
        c = B + np.array([0, 0, 3.0]) + f * 0.07
        for ang in (35, -35):                                                   # X 표지
            a = math.radians(ang); d = side * math.cos(a) + np.array([0, 0, 1.0]) * math.sin(a)
            ax = np.stack([d, f, np.cross(d, f)], 1)
            bbox(s.m, "X_paint~v", c, ax, (0.6, 0.012, 0.085), 0.006, (0.95, 0.8, 0.1, 1))
            for j in (-0.4, 0.0, 0.4):
                bbox(s.m, "X_paint~v", c + d * j + f * 0.004, ax, (0.1, 0.012, 0.087), 0.004, (0.08, 0.08, 0.08, 1))
        arm = B + np.array([0, 0, 2.35])
        bbox(s.m, "X_paint~v", arm, np.stack([side, f, [0, 0, 1.0]], 1), (0.45, 0.03, 0.03), 0.01, (0.1, 0.1, 0.1, 1))
        for sx in (-1, 1):                                                      # 빨간 등 둘 + 둥근 검은 판 + 차양
            q = arm + side * sx * 0.38 + f * 0.05
            tube(s.m, "X_paint~v", q - f * 0.02, q + f * 0.02, 0.17, 16, (0.08, 0.08, 0.08, 1))
            tube(s.m, "X_lamp_red~v", q + f * 0.02, q + f * 0.06, 0.1, 14, (0.85, 0.1, 0.08, 1))
            tube(s.m, "X_paint~v", q + f * 0.06 + np.array([0, 0, 0.07]), q + f * 0.2 + np.array([0, 0, 0.1]), 0.04, 6, (0.08, 0.08, 0.08, 1))
        bbox(s.m, "X_paint~v", B + np.array([0, 0, 2.75]) - f * 0.12, np.stack([side, f, [0, 0, 1.0]], 1), (0.13, 0.1, 0.1), 0.02, (0.3, 0.3, 0.3, 1))   # 스피커
        tube(s.m, "X_paint~v", B + np.array([0, 0, 1.75]) + f * 0.08, B + np.array([0, 0, 2.0]) + f * 0.08, 0.13, 3, (0.2, 0.2, 0.2, 1))    # 방향 등(세모)

    def _gate(s, base, face, along):
        """차단기: 밑 상자(노랑) + 세운 막대(노랑·검 띠, 3.4 m, 막대 위쪽 반만 빛). 열린 상태."""
        f = np.array([face[0], face[1], 0.0]); f /= np.linalg.norm(f) or 1; side = np.array([-f[1], f[0], 0.0])
        B = np.asarray(base, float)
        bbox(s.m, "X_paint~v", B + np.array([0, 0, 0.5]), np.stack([side, f, [0, 0, 1.0]], 1), (0.18, 0.15, 0.55), 0.02, (0.95, 0.8, 0.1, 1))
        bbox(s.m, "X_paint~v", B + np.array([0, 0, 0.03]), np.stack([side, f, [0, 0, 1.0]], 1), (0.24, 0.2, 0.05), 0.01, (0.45, 0.45, 0.45, 1))
        p = B + np.array([0, 0, 0.95]) + f * 0.18
        for k in range(10):
            col = (0.95, 0.8, 0.1, 1) if k % 2 == 0 else (0.08, 0.08, 0.08, 1)
            tube(s.m, "X_paint~v", p + np.array([0, 0, k * 0.34]), p + np.array([0, 0, (k + 1) * 0.34]), 0.04, 10, col, caps=(k in (0, 9)))

    def crossing(s):
        n = 0
        cr = s.cross.intersection(s.A)
        if cr.is_empty: return
        rails = [np.asarray(c["pts"], float) for c in s.LJ["rail_cl"]]
        for poly in getattr(cr, "geoms", [cr]):
            if poly.area < 5: continue
            c = np.array(poly.centroid.coords[0])
            # 선로 방향 = 가장 가까운 선로 가운데선
            best = min(rails, key=lambda A: LineString(A[:, :2]).distance(Point(*c)))
            Ln = Line(best); sx, _ = Ln.project(c); tr = Ln.tan(sx); nr = np.array([-tr[1], tr[0]])       # nr = 선로에 수직(길 방향)
            # 건널목 다각형을 길 방향으로 잴 때 양 끝(선로 바깥)
            ext = [poly.exterior.distance(Point(*c))]
            for sd in (1, -1):
                # 길 방향으로 나가며 건널목 끝 + 0.4
                L_ = LineString([c, c + nr * sd * 15]).intersection(poly)
                dd = L_.length if not L_.is_empty else 4.0
                # 가로(선로 방향) 길 폭: 건널목 끝에서 선로 방향 양쪽 걷는 면 끝
                edge = c + nr * sd * (dd + 0.4)
                for sx2 in (1, -1):
                    g_ = LineString([edge, edge + tr * sx2 * 12]).intersection(s.walk)
                    hw = 0.0
                    for gg in getattr(g_, "geoms", [g_]):
                        if not gg.is_empty and Point(*edge).distance(gg) < 0.2: hw = max(hw, gg.length)
                    hw = max(hw, 2.0)
                    # 들어오는 차의 왼쪽(일본 좌측통행) = 경보기 + 차단기, 반대편은 경보기만
                    q = edge + tr * sx2 * (hw + 0.45)
                    if s.HU.buffer(0.3).contains(Point(*q)): q = edge + tr * sx2 * (hw + 0.1)
                    z = s.g(*q)
                    s._crossbuck([q[0], q[1], z], nr * sd, rng("cb", n))
                    if sx2 == (1 if sd > 0 else -1):
                        qq = q - nr * sd * 0.9; s._gate([qq[0], qq[1], s.g(*qq)], -tr * sx2, nr)
                    n += 1
                # 정지선(건널목 앞 1.5 m, 흰 선 폭 0.3)
                a = edge + nr * sd * 1.6
                g_ = LineString([a - tr * 6, a + tr * 6]).intersection(s.walk)
                for gg in getattr(g_, "geoms", [g_]):
                    if gg.is_empty or gg.length < 1.5 or gg.distance(Point(*a)) > 0.2: continue
                    P = np.asarray(gg.coords)
                    Lp = [[*(p - nr * sd * 0.15), s.g(*p) + 0.006] for p in P]; Rp = [[*(p + nr * sd * 0.15), s.g(*p) + 0.006] for p in P]
                    strip(s.m, "F_line_white~v", Lp, Rp, (0.92, 0.92, 0.9, 1))
            # 건널목 바닥 전체 포장(全面舗装, 사용자 핀 "회색 판이 한쪽만 튀어나옴·자갈 틈"): 레일 둘레 고무 판(track 몫) 밖 건널목 자리를
            # 1 m 폭 콘크리트 판(줄눈 1 cm)으로 빈틈없이 — 옛 블록아웃 판·자갈이 보이지 않게
            rub = unary_union([LineString(np.asarray(c_["pts"])[:, :2]).buffer(1.067 / 2 + 0.92, cap_style=2) for c_ in s.LJ["rail_cl"]])
            fill = poly.difference(rub)
            o = c; big = 30.0
            for k in range(-30, 31):
                band = Polygon([o + nr * (k - 0.5) + tr * big, o + nr * (k + 0.5) + tr * big, o + nr * (k + 0.5) - tr * big, o + nr * (k - 0.5) - tr * big]).buffer(-0.005)
                part = fill.intersection(band)
                for q in getattr(part, "geoms", [part]):
                    if q.geom_type != "Polygon" or q.area < 0.03: continue
                    ring = np.asarray(q.convex_hull.exterior.coords)[:-1]
                    rgp = rng("crp", n, k)
                    top = [np.r_[p_, s.g(*p_) + 0.012] for p_ in ring]; bot = [np.r_[p_, s.g(*p_) - 0.2] for p_ in ring]
                    hull(s.m, "W_kiso~v", top + bot, MF.tint(rgp, 0.6, 0.02))
        s.log["경보기"] = n

    # ---------------------------------------------------------- 선로(침목·레일)
    def track(s, G=1.067):
        """조각 안 선로: PC 침목(0.6 m 간격) + 레일(머리·몸·발) + 건널목 안은 고무 판 사이 홈."""
        ns = nr_ = 0
        for c in s.LJ["rail_cl"]:
            Ln = Line(np.asarray(c["pts"], float))
            if Ln.L < 1: continue
            for k_, x in enumerate(np.arange(0.3, Ln.L, 0.6)):
                p = Ln.at(x)
                if not s.A.contains(Point(*p[:2])): continue
                t = Ln.tan(x); t = np.array([t[0], t[1], 0.0]); t /= np.linalg.norm(t) or 1; n = np.array([-t[1], t[0], 0.0])
                ax = np.stack([n, t, [0, 0, 1.0]], 1); z = p[2] + 0.25
                inx = s.cross.buffer(0.2).contains(Point(*p[:2]))
                if not inx:
                    bbox(s.m, "X_conc_pole~v", np.array([p[0], p[1], z - 0.06]), ax, (1.0, 0.1, 0.08), 0.015, (0.55, 0.54, 0.52, 1)); ns += 1
                for sd in (-G / 2, G / 2) if k_ % 2 == 0 else ():
                    q = np.array([p[0], p[1], z]) + n * sd
                    h = 0.0 if inx else 0.16
                    if not inx:
                        bbox(s.m, "H_rail", q + [0, 0, 0.01], ax, (0.065, 0.605, 0.01), 0.0, (0.3, 0.26, 0.22, 1))      # 발
                        bbox(s.m, "H_rail", q + [0, 0, 0.08], ax, (0.009, 0.605, 0.06), 0.0, (0.3, 0.26, 0.22, 1))     # 몸
                    bbox(s.m, "H_rail", q + [0, 0, h - 0.018 + (0.01 if inx else 0)], ax, (0.033, 0.605, 0.018), 0.0, (0.55, 0.55, 0.56, 1))  # 머리(닳아 반짝)
                    nr_ += 1
                if not inx:                                                     # 체결(타이 판 + 클립 둘 + 볼트 둘), 자갈 알(침목 사이)
                    rgs = rng("trk", c.get("id", ""), k_)
                    for sd in (-G / 2, G / 2):
                        q = np.array([p[0], p[1], z + 0.02]) + n * sd
                        bbox(s.m, "X_steel~v", q, ax, (0.17, 0.08, 0.008), 0.003, (0.3, 0.28, 0.26, 1))
                        for e_ in (-1, 1):
                            cq = q + n * e_ * 0.085
                            prev = None
                            for j in range(5):                                       # e자 클립(굽은 쇠, 레일 발을 누름)
                                a_ = math.pi * j / 4
                                pt = cq + n * e_ * (0.03 * math.cos(a_)) + t * (0.035 * math.sin(a_) - 0.0) + np.array([0, 0, 0.012 + 0.02 * math.sin(a_)])
                                if prev is not None: tube(s.m, "X_steel~v", prev, pt, 0.007, 4, (0.25, 0.25, 0.27, 1), caps=False)
                                prev = pt
                            b_ = q + n * e_ * 0.13 + t * 0.05
                            tube(s.m, "X_steel~v", b_, b_ + np.array([0, 0, 0.03]), 0.018, 6, (0.28, 0.26, 0.24, 1))   # 볼트 머리
                    for j in range(int(rgs.integers(12, 18))):                    # 침목 사이·어깨 자갈 알(모난 깬돌, 반쯤 묻힘)
                        off = rgs.uniform(-1.5, 1.5); al = rgs.uniform(0.12, 0.48)
                        cc_ = np.array([p[0], p[1], p[2] + 0.215]) + n * off + t * al
                        r_ = rgs.uniform(0.035, 0.065)
                        pts_ = [cc_ + np.array([math.cos(a_) * r_ * rgs.uniform(0.6, 1.3), math.sin(a_) * r_ * rgs.uniform(0.6, 1.3), rgs.uniform(-0.01, 0.03)]) for a_ in np.linspace(0, 6.283, 5, endpoint=False)]
                        pts_.append(cc_ + np.array([rgs.uniform(-0.01, 0.01), rgs.uniform(-0.01, 0.01), r_ * 0.8])); pts_.append(cc_ - np.array([0, 0, 0.03]))
                        hull(s.m, "F_ballast~v", pts_, MF.tint(rgs, 0.58, 0.08))
                if inx:                                                         # 건널목 판(레일 사이·바깥, 검은 고무)
                    for off, hw in ((0.0, G / 2 - 0.06), (G / 2 + 0.5, 0.42), (-G / 2 - 0.5, 0.42)):
                        bbox(s.m, "X_paint~v", np.array([p[0], p[1], z - 0.02]) + n * off, ax, (hw, 0.3, 0.03), 0.008, (0.14, 0.14, 0.14, 1))
        # 케이블 홈(トラフ): 본선 한쪽(찻길 쪽) 도상 발끝 밖 0.35 m 에 1 m 짜리 콘크리트 홈 + 뚜껑, 이음 틈 1 cm, 땅에 반쯤 묻힘
        ntr = 0
        if s.LJ["rail_cl"]:
            c = max(s.LJ["rail_cl"], key=lambda c_: LineString(np.asarray(c_["pts"])[:, :2]).intersection(s.A).length)
            Ln = Line(np.asarray(c["pts"], float))
            mid = Ln.at(Ln.L / 2); nm = Ln.nor(Ln.L / 2)
            sg = 1.0 if s.road.distance(Point(*(mid[:2] + nm * 4))) < s.road.distance(Point(*(mid[:2] - nm * 4))) else -1.0
            for x in np.arange(0.5, Ln.L, 1.0):
                p = Ln.at(x); t2 = Ln.tan(x); nn = Ln.nor(x) * sg
                q = p[:2] + nn * 2.55
                if not s.A.buffer(-0.5).contains(Point(*q)) or s.cross.buffer(1.5).contains(Point(*q)) or s.walk.buffer(0.2).contains(Point(*q)): continue
                zg = s.gz(*q); ax = np.stack([np.r_[t2, 0] / (np.linalg.norm(t2) or 1), np.r_[nn, 0], [0, 0, 1.0]], 1)
                bbox(s.m, "W_kiso~v", np.r_[q, zg - 0.08], ax, (0.495, 0.16, 0.14), 0.01, MF.tint(rng("trf", x), 0.58, 0.03))       # 몸통
                bbox(s.m, "W_kiso~v", np.r_[q, zg + 0.075], ax, (0.49, 0.15, 0.02), 0.008, MF.tint(rng("trl", x), 0.62, 0.04))      # 뚜껑
                for e_ in (-0.3, 0.3): bbox(s.m, "W_kiso~v", np.r_[q + t2 / (np.linalg.norm(t2) or 1) * e_, zg + 0.097], ax, (0.03, 0.06, 0.004), 0.002, (0.45, 0.45, 0.43, 1))   # 손잡이 홈
                ntr += 1
        s.log["침목"] = ns; s.log["레일 토막"] = nr_; s.log["케이블 홈"] = ntr

    # ---------------------------------------------------------- 전봇대·전선
    def _pole(s, B, face, rg, trans=False):
        """콘크리트 전봇대(v10 make_props.denchu 를 부품으로 옮김): 밑동 지름 0.38 → 끝 0.24, 땅 위 10 m.
        노랑·검 보호 띠(0.15~1.8 m), 번호판 둘(소유자 아래·통신 위, 글은 지어냄), 발판 볼트 엇갈림, 길 쪽으로만 내민 片腕金(9.3 m) + 버팀 둘 + 애자 셋,
        저압선 걸이(7.6 m, 줄 방향) + 애자 둘, CATV(6 m)·통신(5 m) 걸이, 케이블 내림 덮개. trans = 주상 변압기 둘(8 m)."""
        B = np.asarray(B, float); f = np.array([face[0], face[1], 0.0]); f /= np.linalg.norm(f) or 1; sd = np.array([-f[1], f[0], 0.0])
        up = np.array([0, 0, 1.0])
        if not hasattr(s, "pole_bases"): s.pole_bases = []
        s.pole_bases.append((B.copy(), f.copy()))                               # 방범등 자리(finish11_more)
        s.log.setdefault("전봇대 자리", []).append([round(float(B[0]), 1), round(float(B[1]), 1), round(float(f[0]), 2), round(float(f[1]), 2)])
        H = 10.0; rr = lambda z_: 0.19 - 0.07 * max(z_, 0) / H
        for k in range(8):
            z0_ = -0.6 + (H + 0.6) * k / 8; z1_ = -0.6 + (H + 0.6) * (k + 1) / 8
            tube(s.m, "X_conc_pole~v", B + up * z0_, B + up * z1_, (rr(z0_) + rr(z1_)) / 2, 12, MF.tint(rg, 1.0, 0.02), caps=(k == 7))
        tube(s.m, "X_conc_pole~v", B + up * H, B + up * (H + 0.04), 0.1, 12, (0.5, 0.5, 0.48, 1))   # 머리 덮개
        for k in range(11):                                                     # 보호 띠(노랑·검, 비스듬한 대신 좁은 고리)
            z0_ = 0.15 + k * 0.15; col = (0.95, 0.78, 0.1, 1) if k % 2 == 0 else (0.07, 0.07, 0.07, 1)
            tube(s.m, "X_paint~v", B + up * z0_, B + up * (z0_ + 0.15), rr(z0_) + 0.008, 12, col, caps=False)
        ax = np.stack([f, sd, up], 1)
        signs = getattr(s, "signs", None)
        if signs is None: s.signs = signs = []
        no = int(rg.integers(1, 60))
        for zc, hz, txt in ((2.1, 0.15, ("あさぎり幹", str(no))), (2.42, 0.1, ("通信", str(int(rg.integers(1, 30)))))):
            pc = B + up * zc + sd * -(rr(zc) + 0.008)
            bbox(s.m, "X_plate~v", pc, np.stack([f, -sd, up], 1), (0.07, 0.006, hz), 0.003, (0.94, 0.93, 0.9, 1))
            for j, t_ in enumerate(txt):
                signs.append(dict(text=t_, at=[float(pc[0] - sd[0] * 0.008), float(pc[1] - sd[1] * 0.008), float(B[2] + zc + hz * (0.35 if j == 0 else -0.35))],
                                  n=[float(-sd[0]), float(-sd[1]), 0.0], px=0.00024 if j == 0 else 0.0005, size=110, col="#1a1a1a", outline=0))
        for k, z in enumerate(np.arange(2.6, 8.6, 0.45)):                     # 발판 볼트
            d = sd if k % 2 else -sd
            tube(s.m, "X_steel~v", B + up * z + d * rr(z) * 0.9, B + up * z + d * (rr(z) + 0.18), 0.012, 6, (0.35, 0.35, 0.35, 1))
        st = (0.42, 0.43, 0.45, 1)
        arm = B + up * 9.35
        bbox(s.m, "X_steel~v", arm + f * 0.5, ax, (0.85, 0.05, 0.05), 0.01, st)                       # 片腕金(길 쪽 −0.35 ~ +1.35)
        tube(s.m, "X_steel~v", arm + f * 0.95 - up * 0.05, B + up * 8.85 + f * rr(8.85), 0.03, 6, st)   # 버팀
        tube(s.m, "X_steel~v", arm - f * 0.25 - up * 0.05, B + up * 9.05 - f * rr(9.05), 0.026, 6, st)
        tops = []
        for x in (-0.2, 0.5, 1.2):                                                  # 애자(층층 갓)
            q = arm + f * x + up * 0.05
            for (z0_, z1_, r_) in ((0.0, 0.04, 0.04), (0.04, 0.06, 0.055), (0.06, 0.09, 0.036), (0.09, 0.11, 0.048), (0.11, 0.15, 0.022)):
                tube(s.m, "X_porcelain~v", q + up * z0_, q + up * z1_, r_, 10, (0.93, 0.92, 0.88, 1))
            tops.append(q + up * 0.15)
        lv = B + up * 7.6                                                           # 저압선 걸이(줄 방향)
        bbox(s.m, "X_steel~v", lv, np.stack([sd, f, up], 1), (0.42, 0.04, 0.04), 0.006, st)
        for y in (-0.3, 0.3):
            q = lv + sd * y + f * 0.12 + up * 0.04
            for (z0_, z1_, r_) in ((0.0, 0.03, 0.028), (0.03, 0.05, 0.036), (0.05, 0.08, 0.02)):
                tube(s.m, "X_porcelain~v", q + up * z0_, q + up * z1_, r_, 8, (0.93, 0.92, 0.88, 1))
        for z in (6.0, 5.0):                                                        # CATV·통신 걸이
            bbox(s.m, "X_steel~v", B + up * z + f * (rr(z) + 0.1), ax, (0.1, 0.04, 0.05), 0.006, st)
        bbox(s.m, "X_paint~v", B + up * 4.8 - f * (rr(4.8) + 0.02), np.stack([sd, f, up], 1), (0.02, 0.02, 0.2), 0.004, (0.15, 0.16, 0.16, 1))   # 케이블 내림 덮개(집 쪽 면)
        tube(s.m, "X_cable~v", B + up * 5.0 - f * (rr(5.0) + 0.02), B + up * 2.8 - f * (rr(2.8) + 0.02), 0.012, 5, (0.1, 0.1, 0.1, 1))
        tel = B + up * 5.05 + f * (rr(5.0) + 0.2)
        if trans:
            bbox(s.m, "X_steel~v", B + up * 8.0 + sd * 0.45, np.stack([sd, f, up], 1), (0.32, 0.04, 0.04), 0.006, st)
            for x in (-0.25, 0.25):
                c = B + up * 8.05 + sd * 0.48 + f * x
                tube(s.m, "X_transformer~v", c, c + up * 0.7, 0.2, 14, (0.6, 0.62, 0.62, 1))
                tube(s.m, "X_transformer~v", c + up * 0.7, c + up * 0.77, 0.15, 14, (0.55, 0.57, 0.57, 1))
                for j in range(4):                                                  # 방열 주름
                    tube(s.m, "X_transformer~v", c + up * (0.15 + 0.12 * j), c + up * (0.17 + 0.12 * j), 0.212, 14, (0.56, 0.58, 0.58, 1), caps=False)
                s._sag(c + up * 0.8, tops[0 if x < 0 else 1] - up * 0.02, r=0.006, sag=0.05, n=4)      # 고압 → 변압기
                s._sag(c + up * 0.1 - sd * 0.18, lv + sd * 0.3 * np.sign(x) + f * 0.12 + up * 0.08, r=0.008, sag=0.04, n=4)
        return tops, tel

    def _sag(s, a, b, r=0.009, sag=None, n=10, mat="X_wire~v"):
        a = np.asarray(a, float); b = np.asarray(b, float); L = np.linalg.norm((b - a)[:2])
        sag = sag if sag is not None else 0.012 * L + 0.05
        P = [a + (b - a) * t - np.array([0, 0, 4 * sag * t * (1 - t)]) for t in np.linspace(0, 1, n + 1)]
        for p, q in zip(P, P[1:]): tube(s.m, mat, p, q, r, 5, (0.12, 0.12, 0.12, 1), caps=False)
        return P

    def poles(s):
        """찻길 가운데선을 따라 집 쪽 가장자리 바깥 0.3 m 에 25~30 m 마다. 구역 밖 이웃 기둥까지 선을 이어 끊김 없이(구역 밖 메시는 잘림)."""
        out = []
        for c in s.LJ["road_cl"]:
            A = np.asarray(c["pts"], float); ls = LineString(A[:, :2])
            if not ls.intersects(s.A): continue
            Ln = Line(A); L = Ln.L; x = 6.0
            prev = None
            while x < L - 3:
                p = Ln.at(x)
                for sd in (1, -1):                                    # 집이 많은 쪽 가장자리
                    nv = Ln.nor(x) * sd
                    ray = LineString([p[:2], p[:2] + nv * 12]).intersection(s.road)
                    hw = max((g.length for g in getattr(ray, "geoms", [ray]) if not g.is_empty and g.distance(Point(*p[:2])) < 0.2), default=2.0)
                    q = p[:2] + nv * (hw + 0.35)
                    if s.walk.buffer(0.15).contains(Point(*q)) or s.HU.buffer(0.35).contains(Point(*q)) or s.rail.buffer(1.0).contains(Point(*q)):
                        continue
                    if not s.A.buffer(-0.5).contains(Point(*q)): break
                    out.append((q, -nv, x)); break
                x += 27.0
        rg = rng("poles", s.name); P = []
        for k, (q, face, _) in enumerate(out):
            z = s.gz(*q)
            tops, tel = s._pole([q[0], q[1], z], face, rg, trans=(k % 2 == 0))
            P.append((q, z, tops, tel))
        for (q0, z0, t0, l0), (q1, z1, t1, l1) in zip(P, P[1:]):
            if np.linalg.norm(q1 - q0) > 40: continue
            for a, b in zip(t0, t1): s._sag(a, b)
            s._sag(l0, l1, r=0.014, mat="X_cable~v")
        # 인입선: 기둥에서 12 m 안 집 2~3 채의 처마 밑 고리로
        nd = 0
        for q, z, tops, tel in P:
            cand = sorted([(Polygon(h["poly"]).distance(Point(*q)), h) for h in s.houses if s.A.contains(Polygon(h["poly"]).centroid)], key=lambda x: x[0])[:3]
            for d, h in cand:
                if d > 12: continue
                g = s.hpoly[h["id"]]; near = np.array(g.exterior.interpolate(g.exterior.project(Point(*q))).coords[0])
                fl = s.LK.get(h["id"], {}).get("floors", 2)
                hz = h["z"] + 0.45 + 2.8 * fl - 0.35
                hook = np.r_[near + (near - q) / (np.linalg.norm(near - q) or 1) * -0.05, hz]
                tube(s.m, "X_steel~v", hook, hook + np.r_[(q - near) / (np.linalg.norm(q - near) or 1) * 0.12, 0], 0.012, 6, (0.3, 0.3, 0.3, 1))
                a = np.asarray(tops[1]) - np.array([0, 0, 0.9]); s._sag(a, hook + np.r_[(q - near) / (np.linalg.norm(q - near) or 1) * 0.12, 0], r=0.008, sag=0.25)
                nd += 1
        s.log["전봇대"] = len(P); s.log["인입선"] = nd

    # ---------------------------------------------------------- 소품(assets/props_v10)
    def _wallbuf(s):
        """새로 세운 옹벽·단 벽 선(돌이 앞으로 튀어나옴) 둘레 0.35 m — 소품이 돌을 뚫지 않게(사용자 핀 "돌을 통과한 우체통")."""
        if getattr(s, "_wb", None) is None:
            ls = list(getattr(s, "pad_lines", [])) + [LineString(r["line"]) for r in s.WV["runs"] if r["family"] != "밑동" and len(r["line"]) > 1]
            s._wb = unary_union(ls).buffer(0.35) if ls else Polygon()
        return s._wb

    def _against_wall(s, h, kind, depth, width, rg, prefer_road=True):
        """집 h 의 벽 바깥(길 쪽) 자리: 벽 앞 depth/2 + 0.05, 걷는 길 통로(길 가장자리 안 0.25)와 다른 집을 피함. → (점, 앞 방향)"""
        g = s.hpoly[h["id"]]; ring = g.exterior; best = None
        for t in np.linspace(0, ring.length, int(ring.length / 0.4)):
            a = np.array(ring.interpolate(t).coords[0]); b = np.array(ring.interpolate(min(t + 0.3, ring.length)).coords[0])
            tv = b - a
            if np.linalg.norm(tv) < 1e-6: continue
            tv /= np.linalg.norm(tv); nv = np.array([tv[1], -tv[0]]) if ring.is_ccw else np.array([-tv[1], tv[0]])   # 바깥
            c = a + nv * (depth / 2 + 0.06)
            foot = Polygon([c - tv * width / 2 - nv * depth / 2, c + tv * width / 2 - nv * depth / 2, c + tv * width / 2 + nv * depth / 2, c - tv * width / 2 + nv * depth / 2])
            if not s.A.buffer(-0.3).contains(foot) or s.HU.intersects(foot.buffer(-0.03)) or s.shopfront.intersects(foot) or s.pass_poly.buffer(0.6).intersects(foot) or s._wallbuf().intersects(foot): continue   # 통로 입구·안은 비움(사용자: 지나가게 해줘)
            # 길 통로: 길이면 가장자리 0.6 m 띠 안에만(통로 가운데 막지 않게), 땅이면 경사 0.3 안
            on_walk = s.walk.intersection(foot).area / foot.area
            if on_walk > 0.01:
                if s.walk.buffer(-0.7).intersects(foot): continue
            z = [s.g(*p) for p in foot.exterior.coords]
            if max(z) - min(z) > 0.25: continue
            front = Point(*(c + nv * (depth / 2 + 0.6)))
            if s.HU.buffer(0.1).contains(front) or not s.walk.buffer(1.0).contains(front): continue   # 앞이 다른 집(틈 속)이면 안 보임 → 버림
            if abs(s.g(*np.asarray(front.coords[0])) - min(s.g(*p) for p in foot.exterior.coords)) > 0.35: continue   # 앞이 턱·낭떠러지면(옹벽 위) 버림
            score = (2.0 if s.walk.contains(front) else 0.0) + rg.uniform(0, 1)
            if best is None or score > best[0]: best = (score, c, nv, float(min(z)))
        return best

    def vending(s, c, nv, z, key):
        """자판기(飲料自販機)를 부품으로: 받침·몸통·앞문 틀·진열 칸(캔 3줄 × 8 + 선반·버튼 줄)·머리 띠·동전/지폐 투입구·꺼내는 곳·뒤 전선.
        블렌더 소품 대신(사용자 2026-12-13 '돌담 만들던 방식으로')."""
        rg = rng("vend", key); s.log["자판기"] = [round(float(c[0]), 1), round(float(c[1]), 1), round(float(nv[0]), 2), round(float(nv[1]), 2)]
        tv = np.array([nv[1], -nv[0]]); F = frame(np.array([tv[0], tv[1], 0.0]))
        body = [(0.62, 0.1, 0.1), (0.12, 0.25, 0.55), (0.5, 0.5, 0.5), (0.15, 0.4, 0.2)][int(rg.integers(0, 4))]
        def box(u, o, z0, z1, hu, ho, mat, col, bev=0.008):
            q = np.asarray(c, float) + tv * u + np.asarray(nv, float) * o
            bbox(s.m, mat, np.array([q[0], q[1], z + (z0 + z1) / 2]), F, (hu, ho, (z1 - z0) / 2), bev, col, None, None, 0.0, 0.0)
        g = (0.25, 0.25, 0.25, 1.0); wh = (0.55, 0.55, 0.55, 1.0); dk = (0.08, 0.08, 0.09, 1.0)
        box(0, 0, -0.05, 0.06, 0.47, 0.34, "H_sf_shutter~v", g)                         # 받침
        box(0, -0.02, 0.06, 1.83, 0.48, 0.33, "H_sf_sign~v", body + (1.0,), 0.015)       # 몸통
        box(0, 0.31, 0.08, 1.80, 0.46, 0.02, "H_sf_sign~v", wh, 0.01)                     # 앞문 판
        box(0, 0.33, 0.93, 1.64, 0.43, 0.012, "H_door~v", dk, 0.004)                      # 진열 칸 안(어둠)
        pal = [(0.7, 0.12, 0.1), (0.1, 0.25, 0.6), (0.95, 0.8, 0.2), (0.2, 0.55, 0.25), (0.9, 0.9, 0.85), (0.15, 0.15, 0.15), (0.85, 0.45, 0.1), (0.5, 0.75, 0.9)]
        for r in range(3):
            zr = 0.98 + r * 0.22
            box(0, 0.35, zr - 0.02, zr, 0.43, 0.03, "H_frame~v", wh, 0.003)               # 선반
            for k in range(8):
                u = -0.37 + k * 0.106
                cc = pal[int(rg.integers(0, len(pal)))]
                box(u, 0.355, zr, zr + 0.12, 0.032, 0.032, "H_sf_sign~v", tuple(min(1.0, v * 0.6) for v in cc) + (1.0,), 0.01)   # 캔(모서리 깎은 작은 기둥)
                box(u, 0.365, zr - 0.06, zr - 0.035, 0.018, 0.008, "H_sf_sign~v", (0.45, 0.6, 0.45, 1.0) if rg.random() < 0.8 else (0.6, 0.2, 0.2, 1.0), 0.002)  # 버튼
        box(0, 0.335, 1.64, 1.79, 0.46, 0.02, "H_sf_sign~v", tuple(min(1.0, v * 1.1) for v in body) + (1.0,), 0.006)   # 머리 띠
        box(-0.15, 0.345, 1.68, 1.75, 0.2, 0.01, "H_sf_sign~v", wh, 0.004)                # 머리 띠 글자 판(글 없음)
        box(0.33, 0.33, 0.55, 0.9, 0.1, 0.02, "H_frame~v", (0.35, 0.35, 0.36, 1.0), 0.005)   # 돈 넣는 판
        box(0.33, 0.35, 0.82, 0.86, 0.025, 0.008, "H_door~v", dk, 0.002)                  # 동전 구멍
        box(0.33, 0.35, 0.7, 0.73, 0.06, 0.008, "H_door~v", dk, 0.002)                    # 지폐 구멍
        box(0.33, 0.35, 0.58, 0.63, 0.04, 0.012, "H_frame~v", wh, 0.003)                  # 거스름 레버
        box(-0.05, 0.33, 0.12, 0.38, 0.36, 0.02, "H_frame~v", (0.3, 0.3, 0.31, 1.0), 0.006)  # 꺼내는 곳 테
        box(-0.05, 0.345, 0.15, 0.35, 0.32, 0.01, "H_door~v", dk, 0.003)                  # 꺼내는 곳 덮개
        box(0, -0.34, 0.08, 1.7, 0.4, 0.01, "H_fan~v", dk, 0.002)                         # 뒤 판
        box(0.38, -0.36, 0.0, 1.2, 0.012, 0.012, "H_frame~v", dk, 0.003)                  # 전선
        box(0.0, 0.0, 1.83, 1.86, 0.49, 0.35, "H_frame~v", g, 0.008)                      # 지붕 테

    def curve_mirror(s, cc, face, key):
        """커브 거울(カーブミラー): 주황 기둥 + 받침 묻힘 + 팔 쇠 + 둥근 거울(주황 테·뒤 덮개·살짝 숙임) + 기둥 노란 띠 + 아래 작은 판."""
        rg = rng("cmir", key)
        z = float(s.gz(*cc)); org = (1.0, 0.5, 0.12, 1.0); ylw = (1.0, 0.9, 0.25, 1.0)
        f = np.asarray(face, float); f = f / (np.linalg.norm(f) or 1)
        tube(s.m, "X_paint~v", [cc[0], cc[1], z - 0.4], [cc[0], cc[1], z + 2.9], 0.038, 10, org)
        tube(s.m, "X_paint~v", [cc[0], cc[1], z + 2.9], [cc[0], cc[1], z + 2.93], 0.045, 10, (0.3, 0.3, 0.3, 1))   # 기둥 마개
        for zz in (0.45, 0.9):
            tube(s.m, "X_paint~v", [cc[0], cc[1], z + zz], [cc[0], cc[1], z + zz + 0.12], 0.041, 10, ylw)          # 반사 띠
        mc = np.array([cc[0] + f[0] * 0.22, cc[1] + f[1] * 0.22, z + 2.55])
        tube(s.m, "X_paint~v", [cc[0], cc[1], z + 2.55], mc.tolist(), 0.02, 6, (0.35, 0.35, 0.36, 1))                 # 팔 쇠
        d = np.array([f[0], f[1], -0.18]); d /= np.linalg.norm(d)
        tube(s.m, "X_paint~v", (mc - d * 0.05).tolist(), (mc + d * 0.02).tolist(), 0.33, 20, org)                   # 테
        tube(s.m, "X_paint~v", (mc - d * 0.1).tolist(), (mc - d * 0.04).tolist(), 0.29, 20, (0.55, 0.25, 0.08, 1))  # 뒤 덮개
        tube(s.m, "H_glass~v", (mc + d * 0.02).tolist(), (mc + d * 0.035).tolist(), 0.3, 20, (0.62, 0.66, 0.7, 1))  # 거울 면
        pc = np.array([cc[0] + f[0] * 0.05, cc[1] + f[1] * 0.05])
        tv = np.array([f[1], -f[0], 0.0])
        bbox(s.m, "X_paint~v", np.array([pc[0], pc[1], z + 2.1]), frame(tv), (0.16, 0.012, 0.1), 0.004, (0.9, 0.88, 0.8, 1))   # 아래 작은 판(글 없음)

    def bicycle(s, c, nv, z, key):
        """ママチャリ(동네 자전거): 바퀴 둘(테·바퀴살 대신 어두운 원판 + 타이어 고리 + 허브), 낮은 U자 몸통, 안장·안장대, 핸들(뒤로 굽음)·앞 바구니(철망 칸)·
        뒤 짐받이, 흙받이 둘, 체인 덮개, 받침대(스탠드). 벽과 나란히(길이 방향 = 벽 방향)."""
        rg = rng("bike", key); s.log.setdefault("자전거", []).append([round(float(c[0]), 1), round(float(c[1]), 1), round(float(nv[0]), 2), round(float(nv[1]), 2), round(float(z), 2)])
        nvv = np.asarray(nv, float); tv = np.array([nvv[1], -nvv[0]])
        col = [(0.85, 0.85, 0.82, 1), (0.6, 0.1, 0.1, 1), (0.15, 0.2, 0.4, 1), (0.25, 0.4, 0.3, 1), (0.1, 0.1, 0.1, 1)][int(rg.integers(0, 5))]
        dk = (0.07, 0.07, 0.07, 1); mt = (0.6, 0.6, 0.62, 1)
        o = np.asarray(c, float) + nvv * 0.05
        P = lambda u, h, side=0.0: [float(o[0] + tv[0] * u + nvv[0] * side), float(o[1] + tv[1] * u + nvv[1] * side), float(z + h)]
        R = 0.33
        for uw in (-0.53, 0.53):                                              # 바퀴
            n_ = 24
            for k in range(n_):
                a0, a1 = 2 * math.pi * k / n_, 2 * math.pi * (k + 1) / n_
                tube(s.m, "X_paint~v", P(uw + math.cos(a0) * R, R + math.sin(a0) * R), P(uw + math.cos(a1) * R, R + math.sin(a1) * R), 0.022, 5, dk)
            for k in range(8):                                                # 바퀴살(가는 선)
                a = math.pi * k / 8
                tube(s.m, "X_paint~v", P(uw + math.cos(a) * R * 0.95, R + math.sin(a) * R * 0.95), P(uw - math.cos(a) * R * 0.95, R - math.sin(a) * R * 0.95), 0.003, 3, mt)
            tube(s.m, "X_paint~v", P(uw, R, -0.05), P(uw, R, 0.05), 0.03, 6, mt)   # 허브
            fa = (math.radians(15), math.radians(150)) if uw > 0 else (math.radians(30), math.radians(185))   # 흙받이: 바퀴 위 얇은 호
            for k in range(8):
                a0 = fa[0] + (fa[1] - fa[0]) * k / 8; a1 = fa[0] + (fa[1] - fa[0]) * (k + 1) / 8
                for sd in (-0.025, 0.025):
                    tube(s.m, "X_paint~v", P(uw + math.cos(a0) * (R + 0.035), R + math.sin(a0) * (R + 0.035), sd), P(uw + math.cos(a1) * (R + 0.035), R + math.sin(a1) * (R + 0.035), sd), 0.012, 4, col)
        tube(s.m, "X_paint~v", P(-0.53, R), P(-0.05, 0.3), 0.017, 6, col)        # 뒤 아래 갈래
        tube(s.m, "X_paint~v", P(-0.05, 0.3), P(0.38, 0.8), 0.022, 6, col)       # 낮은 U자 몸통(앞으로 오름)
        tube(s.m, "X_paint~v", P(-0.05, 0.3), P(-0.17, 0.78), 0.02, 6, col)      # 안장 기둥 관
        tube(s.m, "X_paint~v", P(-0.53, R), P(-0.17, 0.74), 0.014, 6, col)      # 뒤 위 갈래
        tube(s.m, "X_paint~v", P(0.38, 0.8), P(0.53, R), 0.016, 6, col)          # 앞 포크
        tube(s.m, "X_paint~v", P(0.38, 0.8), P(0.36, 0.98), 0.016, 6, mt)        # 핸들 기둥
        tube(s.m, "X_paint~v", P(0.36, 0.98, -0.28), P(0.36, 0.98, 0.28), 0.012, 6, mt)   # 핸들
        for sd in (-0.28, 0.28):
            tube(s.m, "X_paint~v", P(0.36, 0.98, sd), P(0.22, 0.97, sd * 1.05), 0.016, 6, dk)   # 손잡이(뒤로 굽음)
        bbox(s.m, "X_paint~v", np.array(P(-0.19, 0.84)), frame(np.array([tv[0], tv[1], 0.0])), (0.13, 0.08, 0.035), 0.02, dk)   # 안장
        tube(s.m, "X_paint~v", P(-0.17, 0.78), P(-0.19, 0.82), 0.012, 5, mt)
        bbox(s.m, "X_paint~v", np.array(P(-0.5, 0.72)), frame(np.array([tv[0], tv[1], 0.0])), (0.18, 0.08, 0.01), 0.004, mt)   # 뒤 짐받이
        bbox(s.m, "X_paint~v", np.array(P(-0.15, 0.3, 0.06)), frame(np.array([tv[0], tv[1], 0.0])), (0.18, 0.01, 0.07), 0.01, col)   # 체인 덮개
        # 앞 바구니(철망): 테 + 세로살
        bc = 0.55; bz0, bz1 = 0.7, 0.9
        for hh_ in (bz0, bz1):
            for (u0, s0), (u1, s1) in (((bc - 0.15, -0.17), (bc + 0.15, -0.17)), ((bc + 0.15, -0.17), (bc + 0.15, 0.17)), ((bc + 0.15, 0.17), (bc - 0.15, 0.17)), ((bc - 0.15, 0.17), (bc - 0.15, -0.17))):
                tube(s.m, "X_paint~v", P(u0, hh_, s0), P(u1, hh_, s1), 0.006, 4, mt)
        for k in range(6):
            sd = -0.17 + 0.34 * k / 5
            for uu in (bc - 0.15, bc + 0.15):
                tube(s.m, "X_paint~v", P(uu, bz0, sd), P(uu, bz1, sd), 0.004, 3, mt)
        bbox(s.m, "X_paint~v", np.array(P(bc, bz0, 0)), frame(np.array([tv[0], tv[1], 0.0])), (0.15, 0.17, 0.004), 0.0, mt)   # 바닥
        tube(s.m, "X_paint~v", P(-0.45, 0.25), P(-0.42, 0.0, 0.12), 0.01, 4, mt)    # 받침대
        for sd in (-0.1, 0.1):                                                # 바구니 받침 쇠(앞 바퀴 축 → 바구니 밑)
            tube(s.m, "X_paint~v", P(0.53, R, sd * 0.5), P(bc + 0.1, bz0, sd), 0.006, 4, mt)
        tube(s.m, "X_paint~v", P(0.37, 0.9), P(bc - 0.15, bz1 - 0.05), 0.008, 4, mt)   # 바구니 뒤 → 핸들 기둥

    def passages_dress(s):
        """집 사이 통로(passages.py): 바닥 = 다진 자갈 + 가운데 디딤돌(飛び石) 줄 + 한쪽 벽 밑 U자 도랑(뚜껑 격자 몇 칸),
        벽 따라 살림: 실외기·파란 물통·화분 줄·양동이·호스 감개, 머리 위 빨래 장대(받침 둘 + 옷 몇 장). 몸통은 땅 밑까지(틈 없이)."""
        npass = nst = nit = 0
        for P in s.passages:
            g = P["poly"]; z = P["z"]; t = np.asarray(P["t"], float); n = np.asarray(P["n"], float)
            if g.is_empty or g.area < 2: continue
            rg = rng("pass", P["a"], P["b"]); npass += 1
            o = np.asarray(g.centroid.coords[0])
            C_ = np.asarray(g.exterior.coords) - o
            u0, u1 = (C_ @ t).min(), (C_ @ t).max(); v0, v1 = (C_ @ n).min(), (C_ @ n).max()   # v0 = 이웃(B) 쪽, v1 = 깎인 집(A) 쪽
            Q = lambda u, v, h: np.array([o[0] + t[0] * u + n[0] * v, o[1] + t[1] * u + n[1] * v, z + h])
            F = frame(np.array([t[0], t[1], 0.0]))
            # 바닥: 다진 자갈 판(땅 밑 0.35 까지) — 다각형 그대로 세로 기둥 판으로
            for q in (g if g.geom_type == "Polygon" else max(g.geoms, key=lambda x: x.area)),:
                ring = np.asarray(q.buffer(0.03).exterior.coords)[:-1]
                top = [np.r_[p_, z + 0.015] for p_ in ring]; bot = [np.r_[p_, z - 0.35] for p_ in ring]
                hull(s.m, "F_ballast~v", top + bot, (0.42, 0.4, 0.37, 1))
            # 자갈 알(겉에 몇 줌)
            for k in range(int(g.area * 6)):
                pt = Q(rg.uniform(u0, u1), rg.uniform(v0, v1), 0.0)
                if not g.buffer(-0.05).contains(Point(*pt[:2])): continue
                r_ = rg.uniform(0.015, 0.035)
                hull(s.m, "F_pebble~v", [pt + np.array([math.cos(a_) * r_ * rg.uniform(0.7, 1.2), math.sin(a_) * r_ * rg.uniform(0.7, 1.2), rg.uniform(0.01, 0.03)]) for a_ in np.linspace(0, 6.28, 7)[:-1]] + [pt + np.array([0, 0, 0.012])],
                     MF.tint(rg, 0.5, 0.08))
            # 도랑(이웃 벽 밑, 폭 0.24): 양 옆 턱 + 어두운 바닥 + 격자 뚜껑 몇 칸
            gv = v0 + 0.16
            for uu in np.arange(u0 + 0.3, u1 - 0.3, 0.6):
                if not g.buffer(-0.02).contains(Point(*Q(uu, gv, 0)[:2])): continue
                for vv in (gv - 0.12, gv + 0.12):
                    bbox(s.m, "W_kiso~v", Q(uu, vv, -0.1), F, (0.3, 0.025, 0.13), 0.008, (0.55, 0.54, 0.5, 1))
                bbox(s.m, "W_kiso~v", Q(uu, gv, -0.2), F, (0.3, 0.1, 0.02), 0.0, (0.22, 0.22, 0.21, 1))
                if int(uu * 10) % 3 == 0:
                    for j in range(5): bbox(s.m, "X_steel~v", Q(uu - 0.2 + j * 0.1, gv, 0.012), F, (0.012, 0.1, 0.01), 0.0, (0.25, 0.24, 0.23, 1))
                else:
                    bbox(s.m, "W_kiso~v", Q(uu, gv, 0.0), F, (0.29, 0.1, 0.025), 0.006, MF.tint(rg, 0.52, 0.03))
            # 디딤돌(가운데 줄, 걸음 0.55): 평평한 막돌
            vm = (gv + 0.2 + v1) / 2
            for uu in np.arange(u0 + 0.35, u1 - 0.2, 0.55):
                c_ = Q(uu + rg.uniform(-0.05, 0.05), vm + rg.uniform(-0.08, 0.08), 0.0)
                if not g.buffer(-0.12).contains(Point(*c_[:2])): continue
                r_ = rg.uniform(0.17, 0.23); pts = []
                for a_ in np.linspace(0, 2 * math.pi, int(rg.integers(7, 10)), endpoint=False):
                    rr = r_ * rg.uniform(0.8, 1.1); d_ = np.array([math.cos(a_) * rr, math.sin(a_) * rr * 0.8])
                    for hh in (0.04 + rg.uniform(-0.005, 0.005), -0.2): pts.append(c_ + np.array([d_[0], d_[1], hh]))
                hull(s.m, "F_stone~v", pts, MF.tint(rg, 0.62, 0.05)); nst += 1
            # 살림(깎인 집 A 쪽 벽 = v1 쪽, 통로 길이 따라 칸마다 하나)
            items = ["ac", "drum", "pots", "bucket", "hose", "pots", "ac"]
            rg.shuffle(items)
            for k, uu in enumerate(np.arange(u0 + 0.8, u1 - 0.6, 1.5)):
                it = items[k % len(items)]; vw = v1 - 0.02
                if not g.buffer(0.05).contains(Point(*Q(uu, vw - 0.3, 0)[:2])): continue
                nit += 1
                if it == "ac":                                                   # 실외기(받침 + 몸통 + 둥근 팬 격자 + 관)
                    bbox(s.m, "W_kiso~v", Q(uu, vw - 0.17, 0.04), F, (0.38, 0.14, 0.04), 0.006, (0.5, 0.5, 0.48, 1))
                    bbox(s.m, "H_ac~v" if False else "X_paint~v", Q(uu, vw - 0.17, 0.36), F, (0.38, 0.13, 0.28), 0.015, (0.82, 0.82, 0.78, 1))
                    tube(s.m, "X_paint~v", Q(uu - 0.08, vw - 0.31, 0.36), Q(uu - 0.08, vw - 0.32, 0.36), 0.2, 16, (0.2, 0.2, 0.2, 1))
                    for j in range(5): bbox(s.m, "X_paint~v", Q(uu - 0.08, vw - 0.325, 0.2 + j * 0.08), F, (0.2, 0.004, 0.004), 0.0, (0.75, 0.75, 0.72, 1))
                    tube(s.m, "X_paint~v", Q(uu + 0.3, vw - 0.05, 0.5), Q(uu + 0.3, vw - 0.05, 1.6), 0.035, 6, (0.85, 0.84, 0.8, 1))   # 배관 덮개
                elif it == "drum":                                               # 파란 플라스틱 물통 + 뚜껑
                    c_ = Q(uu, vw - 0.3, 0.0)
                    tube(s.m, "X_paint~v", c_, c_ + np.array([0, 0, 0.85]), 0.27, 16, (0.12, 0.3, 0.6, 1))
                    for hh in (0.25, 0.55): tube(s.m, "X_paint~v", c_ + np.array([0, 0, hh]), c_ + np.array([0, 0, hh + 0.03]), 0.285, 16, (0.1, 0.26, 0.52, 1))
                    tube(s.m, "X_paint~v", c_ + np.array([0, 0, 0.85]), c_ + np.array([0, 0, 0.9]), 0.25, 16, (0.1, 0.26, 0.52, 1))
                elif it == "pots":                                               # 화분 줄(3~4, 잎)
                    for j in range(int(rg.integers(3, 5))):
                        c_ = Q(uu - 0.5 + j * 0.33, vw - 0.18, 0.0); r_ = rg.uniform(0.1, 0.14)
                        tube(s.m, "X_paint~v", c_, c_ + np.array([0, 0, r_ * 1.6]), r_, 10, [(0.55, 0.3, 0.2, 1), (0.3, 0.3, 0.3, 1), (0.75, 0.72, 0.66, 1)][j % 3])
                        foliage(s.m, c_[:2], c_[2] + r_ * 1.6, r_ * 1.3, rg.uniform(0.2, 0.4), rg, (0.25, 0.42, 0.2))
                elif it == "bucket":                                             # 양동이 + 솔
                    c_ = Q(uu, vw - 0.25, 0.0)
                    tube(s.m, "X_paint~v", c_, c_ + np.array([0, 0, 0.3]), 0.14, 12, (0.85, 0.6, 0.15, 1))
                    tube(s.m, "X_paint~v", c_ + np.array([0, 0, 0.3]), c_ + np.array([0, 0, 0.32]), 0.16, 12, (0.8, 0.55, 0.12, 1))
                    tube(s.m, "X_paint~v", c_ + np.array([0.05, 0, 0.2]), c_ + np.array([0.12, 0.05, 0.75]), 0.012, 5, (0.55, 0.42, 0.28, 1))
                elif it == "hose":                                               # 호스 감개(바퀴 둘 + 감긴 호스 + 손잡이) — 벽에 수도꼭지
                    c_ = Q(uu, vw - 0.2, 0.0)
                    for sd in (-0.18, 0.18):
                        tube(s.m, "X_paint~v", c_ + np.r_[t * sd, 0.18], c_ + np.r_[t * (sd + 0.02 * np.sign(sd)), 0.18], 0.18, 14, (0.85, 0.75, 0.1, 1))
                    tube(s.m, "X_paint~v", c_ + np.r_[-t * 0.16, 0.18], c_ + np.r_[t * 0.16, 0.18], 0.13, 14, (0.2, 0.5, 0.25, 1))
                    tube(s.m, "X_steel~v", Q(uu + 0.4, vw, 0.6), Q(uu + 0.4, vw - 0.08, 0.6), 0.015, 6, (0.6, 0.6, 0.6, 1))
            # 빨래 장대(통로 길이 4 m 넘으면): 양 끝 벽 쇠붙이 + 장대 + 옷 몇 장
            if u1 - u0 > 4.0:
                hz = 2.15; vp = v1 - 0.28; a_ = Q(u0 + 0.6, vp, hz); b_ = Q(u1 - 0.6, vp, hz)   # 깎인 집 벽 곁(걷는 줄 밖)
                for uu_ in (u0 + 0.6, u1 - 0.6):
                    tube(s.m, "X_steel~v", Q(uu_, v1, hz + 0.1), Q(uu_, vp, hz), 0.012, 6, (0.6, 0.6, 0.6, 1))
                tube(s.m, "X_paint~v", a_, b_, 0.016, 8, (0.75, 0.75, 0.72, 1))
                L_ = np.linalg.norm(b_ - a_)
                for j in range(int(rg.integers(2, 5))):
                    x_ = rg.uniform(0.4, L_ - 0.4); p_ = a_ + (b_ - a_) / L_ * x_
                    col = [(0.9, 0.9, 0.88, 1), (0.55, 0.65, 0.8, 1), (0.85, 0.75, 0.6, 1), (0.4, 0.45, 0.4, 1)][int(rg.integers(0, 4))]
                    w_ = rg.uniform(0.18, 0.3); h_ = rg.uniform(0.45, 0.7)
                    bbox(s.m, "X_paint~v", p_ - np.array([0, 0, h_ / 2 + 0.03]), F, (w_, 0.01, h_ / 2), 0.004, col)
                    tube(s.m, "X_paint~v", p_ - np.array([0, 0, 0.03]), p_ + np.array([0, 0, 0.02]), 0.006, 4, (0.3, 0.3, 0.3, 1))
        s.log["통로"] = npass; s.log["통로 디딤돌"] = nst; s.log["통로 살림"] = nit

    def umbrella(s, tip, top, col, rg):
        """접은 우산: 끝 쇠 + 대 + 접힌 천(가운데 불룩한 방추형, 주름 8) + 묶음 띠 + J자 손잡이."""
        tip = np.asarray(tip, float); top = np.asarray(top, float); d = top - tip; L = np.linalg.norm(d); d /= L
        a = np.array([0, 0, 1.0]) if abs(d[2]) < 0.9 else np.array([1.0, 0, 0]); u = np.cross(d, a); u /= np.linalg.norm(u); v = np.cross(d, u)
        tube(s.m, "X_paint~v", tip, tip + d * 0.08, 0.004, 4, (0.6, 0.6, 0.6, 1))
        pts = []
        for t_, r_ in ((0.08, 0.008), (0.2, 0.032), (0.42, 0.048), (0.62, 0.035), (0.72, 0.012)):
            for k in range(8):
                ang = 2 * math.pi * k / 8 + t_ * 3.0
                rr = r_ * (1.0 if k % 2 == 0 else 0.72)                    # 주름
                pts.append(tip + d * L * t_ + (u * math.cos(ang) + v * math.sin(ang)) * rr)
        hull(s.m, "X_paint~v", pts, col)
        tube(s.m, "X_paint~v", tip + d * L * 0.4, tip + d * L * 0.43, 0.05, 8, tuple(c_ * 0.7 for c_ in col[:3]) + (1,))   # 묶음 띠
        tube(s.m, "X_paint~v", tip + d * L * 0.72, top, 0.007, 5, (0.5, 0.5, 0.5, 1))
        hd = (0.2, 0.15, 0.1, 1) if rg.random() < 0.5 else (0.85, 0.85, 0.82, 1)
        side = u * (1 if rg.random() < 0.5 else -1)
        p0 = top
        for k in range(1, 6):                                                  # J 손잡이(반 바퀴)
            ang = math.pi * k / 5
            p1 = top + d * (0.035 * math.sin(ang) + 0.0) + side * (0.035 - 0.035 * math.cos(ang))
            tube(s.m, "X_paint~v", p0, p1, 0.011, 5, hd); p0 = p1
        tube(s.m, "X_paint~v", top - d * 0.1, top, 0.012, 6, hd)

    def small_prop(s, name, c, nv, z, key):
        ok = s._small_prop(name, c, nv, z, key)
        if ok: s.log.setdefault("코드 소품", []).append([name, round(float(c[0]), 1), round(float(c[1]), 1), round(float(nv[0]), 2), round(float(nv[1]), 2)])
        return ok

    def _small_prop(s, name, c, nv, z, key):
        """블렌더 소품 대신 부품으로 짓는 작은 살림(쓰레기 모으는 곳·우산꽂이·기댄 우산·종이 상자·나무 상자·물置·둥근 우체통). 지었으면 True."""
        rg = rng("sp" + name, key)
        c = np.asarray(c, float); nv = np.asarray(nv, float); tv = np.array([nv[1], -nv[0]])
        F = frame(np.array([tv[0], tv[1], 0.0]))
        Q = lambda u, o, h: np.array([c[0] + tv[0] * u + nv[0] * o, c[1] + tv[1] * u + nv[1] * o, z + h])
        def box(u, o, z0, z1, hu, ho, mat, col, bev=0.006, ax=None):
            bbox(s.m, mat, Q(u, o, (z0 + z1) / 2), F if ax is None else ax, (hu, ho, (z1 - z0) / 2), bev, col, None, None, 0.0, 0.0)
        gry = (0.45, 0.45, 0.44, 1)
        if name == "gomi_station":
            # 쓰레기 모으는 곳(ゴミ集積所): 봉투 4~7(반투명 흰·노랑) + 그 위 초록 그물(까마귀 막이) + 그물 끝 쇠사슬 추 + 벽에 흰 안내판(글 없음)
            bags = []
            for k in range(int(rg.integers(4, 8))):
                bu = rg.uniform(-0.65, 0.65); bo = rg.uniform(-0.35, 0.3); r_ = rg.uniform(0.2, 0.27); hh = rg.uniform(0.35, 0.5)
                col = (0.82, 0.83, 0.8, 1) if rg.random() < 0.7 else (0.85, 0.8, 0.45, 1)
                pts = []
                for j in range(14):
                    a_ = 2 * math.pi * j / 14
                    for t_, rr in ((0.0, 0.8), (0.25, 1.0), (0.6, 0.95), (0.85, 0.7), (0.97, 0.35)):
                        q = Q(bu + math.cos(a_) * r_ * rr * rg.uniform(0.85, 1.1), bo + math.sin(a_) * r_ * rr * 0.8, hh * t_ + rg.uniform(-0.02, 0.02))
                        pts.append(q)
                for j in range(5):                                                         # 묶은 꼭지(작은 귀 둘)
                    pts.append(Q(bu + rg.uniform(-0.05, 0.05), bo + rg.uniform(-0.04, 0.04), hh + 0.05))
                hull(s.m, "X_paint~v", pts, col); bags.append((bu, bo, r_, hh))
            ng = (0.1, 0.4, 0.18, 1)                                                        # 그물(까마귀 막이): 봉투마다 성긴 그물 줄(세로 8 + 가로 2) — 봉투 색이 비침
            for bu, bo, r_, hh in bags:
                for j in range(8):
                    a_ = 2 * math.pi * j / 8; prev = None
                    for t_, rr in ((0.05, 1.04), (0.35, 1.08), (0.65, 1.03), (0.88, 0.78), (1.02, 0.3)):
                        q = Q(bu + math.cos(a_) * r_ * rr, bo + math.sin(a_) * r_ * rr * 0.8, hh * t_ + 0.02)
                        if prev is not None: tube(s.m, "X_paint~v", prev, q, 0.006, 3, ng, caps=False)
                        prev = q
                for t_, rr in ((0.35, 1.08), (0.7, 0.93)):
                    for j in range(12):
                        a0, a1 = 2 * math.pi * j / 12, 2 * math.pi * (j + 1) / 12
                        tube(s.m, "X_paint~v", Q(bu + math.cos(a0) * r_ * rr, bo + math.sin(a0) * r_ * rr * 0.8, hh * t_ + 0.02),
                             Q(bu + math.cos(a1) * r_ * rr, bo + math.sin(a1) * r_ * rr * 0.8, hh * t_ + 0.02), 0.006, 3, ng, caps=False)
            for oo in (-0.5, 0.44):                                                          # 그물 가장자리(땅에 늘어진 자락)
                La = [Q(u_, oo - 0.06, 0.012) for u_ in np.linspace(-0.88, 0.88, 6)]; Ra = [Q(u_, oo + 0.06, 0.012) for u_ in np.linspace(-0.88, 0.88, 6)]
                strip(s.m, "X_paint~v", La, Ra, ng); strip(s.m, "X_paint~v", Ra, La, ng)     # 어느 쪽이 위든 보이게
            for oo in (-0.5, 0.44):
                tube(s.m, "X_paint~v", Q(-0.88, oo, 0.03), Q(0.88, oo, 0.03), 0.018, 5, (0.25, 0.25, 0.25, 1))   # 쇠사슬 추
            box(0.0, -0.6, 0.9, 1.25, 0.28, 0.008, "H_sf_sign~v", (0.9, 0.9, 0.86, 1), 0.003)   # 안내판
            box(0.0, -0.595, 1.17, 1.24, 0.28, 0.008, "H_sf_sign~v", (0.15, 0.45, 0.25, 1), 0.002)
            return True
        if name == "umbrella_stand_lost":
            # 우산꽂이(傘立て): 회색 통 + 위 테 + 우산 2~4
            tube(s.m, "X_paint~v", Q(0, 0, 0.0), Q(0, 0, 0.42), 0.12, 14, (0.5, 0.52, 0.5, 1))
            tube(s.m, "X_paint~v", Q(0, 0, 0.42), Q(0, 0, 0.45), 0.13, 14, (0.35, 0.36, 0.35, 1))
            pal = [(0.9, 0.9, 0.9, 1), (0.1, 0.1, 0.12, 1), (0.15, 0.2, 0.45, 1), (0.5, 0.1, 0.15, 1), (0.7, 0.75, 0.8, 1)]
            for k in range(int(rg.integers(2, 5))):
                a_ = rg.uniform(0, 2 * math.pi); r_ = rg.uniform(0.02, 0.07)
                tip = Q(math.cos(a_) * r_, math.sin(a_) * r_, 0.03)
                top = tip + np.array([*(tv * math.cos(a_) + nv * math.sin(a_)) * 0.12 - nv * 0.05, 0.88])
                s.umbrella(tip, top, pal[int(rg.integers(0, len(pal)))], rg)
            return True
        if name in ("umbrella_vinyl_lean", "umbrella_black_closed"):
            col = (0.85, 0.88, 0.9, 1) if name == "umbrella_vinyl_lean" else (0.08, 0.08, 0.1, 1)
            tip = Q(rg.uniform(-0.05, 0.05), 0.1, 0.0); top = Q(rg.uniform(-0.1, 0.1), -0.12, 0.86)
            s.umbrella(tip, top, col, rg)
            return True
        if name == "cardboard_stack":
            # 접어 묶은 종이 상자(段ボール) 3~5장, 벽에 기대 + 끈
            n_ = int(rg.integers(3, 6)); lean = 0.18
            up = np.array([*(nv * math.sin(lean)), math.cos(lean)])
            ax = frame(np.array([tv[0], tv[1], 0.0]), up)
            for k in range(n_):
                w_ = rg.uniform(0.22, 0.32); h_ = rg.uniform(0.28, 0.38)
                cc = Q(rg.uniform(-0.04, 0.04), -0.12 + k * 0.025 + h_ * math.sin(lean), 0.0) + up * h_
                bbox(s.m, "X_paint~v", cc, ax, (w_, 0.008, h_), 0.003, (0.62, 0.48, 0.3, 1))
            cc = Q(0, -0.12 + n_ * 0.0125 + 0.3 * math.sin(lean), 0.0) + up * 0.3
            bbox(s.m, "X_paint~v", cc, ax, (0.006, n_ * 0.0125 + 0.008, 0.3), 0.0, (0.9, 0.9, 0.88, 1))   # 비닐 끈
            return True
        if name == "wooden_crate":
            # 나무 상자(木箱): 옆 판 3장씩 + 귀퉁이 각재 + 안 바닥, 가끔 두 개 쌓음
            wd = (0.55, 0.42, 0.28, 1)
            for lv in range(1 if rg.random() < 0.6 else 2):
                z0 = lv * 0.3; du = rg.uniform(-0.04, 0.04)
                box(du, 0, z0 + 0.01, z0 + 0.03, 0.3, 0.2, "X_paint~v", tuple(v_ * 0.8 for v_ in wd[:3]) + (1,), 0.003)
                for j in range(3):
                    zz = z0 + 0.04 + j * 0.085
                    for oo in (-0.2, 0.2): box(du, oo, zz, zz + 0.07, 0.3, 0.008, "X_paint~v", wd, 0.004)
                    for uu in (-0.3, 0.3): box(du + uu, 0, zz, zz + 0.07, 0.008, 0.2, "X_paint~v", wd, 0.004)
                for uu in (-0.29, 0.29):
                    for oo in (-0.19, 0.19): box(du + uu, oo, z0 + 0.01, z0 + 0.29, 0.018, 0.018, "X_paint~v", tuple(v_ * 0.85 for v_ in wd[:3]) + (1,), 0.003)
            return True
        if name == "storage_shed":
            # 쇠 물置(スチール物置): 받침 블록 + 몸통 + 미닫이 문 두 짝(세로 골·손잡이) + 앞으로 내민 기운 지붕
            body = [(0.78, 0.76, 0.68, 1), (0.55, 0.62, 0.55, 1), (0.7, 0.7, 0.7, 1)][int(rg.integers(0, 3))]
            for uu in (-1.0, 0.0, 1.0):
                for oo in (-0.4, 0.4): box(uu, oo, -0.05, 0.1, 0.1, 0.1, "W_kiso~v", gry, 0.01)
            box(0, 0, 0.1, 1.75, 1.08, 0.5, "X_paint~v", body, 0.01)
            for k, uu in enumerate((-0.53, 0.53)):
                oo = 0.51 + 0.012 * k
                box(uu, oo, 0.14, 1.62, 0.54, 0.008, "X_paint~v", tuple(min(1, v_ * 1.03) for v_ in body[:3]) + (1,), 0.003)
                for g_ in np.linspace(-0.45, 0.45, 7): box(uu + g_, oo + 0.008, 0.18, 1.58, 0.006, 0.004, "X_paint~v", tuple(v_ * 0.85 for v_ in body[:3]) + (1,), 0.001)
                box(uu + (0.45 if k == 0 else -0.45), oo + 0.015, 0.85, 1.0, 0.015, 0.01, "X_paint~v", (0.2, 0.2, 0.2, 1), 0.003)
            box(0, 0.5, 0.1, 0.14, 1.08, 0.03, "X_paint~v", (0.3, 0.3, 0.3, 1), 0.003)          # 아래 레일
            box(0, 0.5, 1.62, 1.75, 1.08, 0.03, "X_paint~v", tuple(v_ * 0.9 for v_ in body[:3]) + (1,), 0.003)   # 위 틀
            up = np.array([*(nv * math.sin(0.08)), math.cos(0.08)])
            bbox(s.m, "X_paint~v", Q(0, 0.06, 1.8), frame(np.array([tv[0], tv[1], 0.0]), up), (1.15, 0.62, 0.025), 0.008, tuple(v_ * 0.8 for v_ in body[:3]) + (1,))
            return True
        if name == "postbox_round":
            # 둥근 우체통(丸型ポスト, 글·표지 없음): 받침 + 빨간 원통 + 둥근 머리(층층) + 넣는 구멍 둘 + 앞 흰 판
            red = (0.75, 0.08, 0.06, 1)
            tube(s.m, "X_paint~v", Q(0, 0, -0.1), Q(0, 0, 0.12), 0.21, 18, (0.3, 0.3, 0.3, 1))
            tube(s.m, "X_paint~v", Q(0, 0, 0.12), Q(0, 0, 1.0), 0.2, 18, red)
            for k, (hh, rr) in enumerate(((1.0, 0.21), (1.04, 0.2), (1.08, 0.18), (1.12, 0.14), (1.15, 0.08))):
                tube(s.m, "X_paint~v", Q(0, 0, hh), Q(0, 0, hh + 0.04), rr, 18, red)
            for uu in (-0.08, 0.08): box(uu, 0.19, 0.86, 0.89, 0.06, 0.02, "H_door~v", (0.05, 0.05, 0.05, 1), 0.003)
            box(0, 0.2, 0.45, 0.7, 0.09, 0.01, "H_sf_sign~v", (0.9, 0.9, 0.88, 1), 0.003)
            box(0, 0.2, 0.3, 0.36, 0.05, 0.015, "H_frame~v", (0.25, 0.25, 0.25, 1), 0.003)    # 꺼내는 문 손잡이
            return True
        return False

    def place_props(s):
        rg = rng("props", s.name)
        hs = [h for h in s.houses if s.A.contains(s.hpoly[h["id"]].centroid)]
        rg.shuffle(hs)
        plan = [("vending_machine", 0.8, 1.05), ("gomi_station", 1.3, 1.9), ("bicycle", 0.7, 1.9), ("umbrella_stand_lost", 0.4, 0.4),
                ("storage_shed", 1.1, 2.3), ("bicycle", 0.7, 1.9), ("postbox_round", 0.55, 0.55), ("wooden_crate", 0.5, 0.7),
                # 3차: 사는 흔적 더(골목 집 앞마다 하나쯤) — 자전거·우산꽂이·상자·접은 우산
                ("bicycle", 0.7, 1.9), ("umbrella_vinyl_lean", 0.3, 0.3), ("cardboard_stack", 0.6, 0.8), ("wooden_crate", 0.5, 0.7),
                ("bicycle", 0.7, 1.9), ("umbrella_black_closed", 0.3, 0.3), ("umbrella_stand_lost", 0.4, 0.4), ("cardboard_stack", 0.6, 0.8)]
        used = set()
        for name, dep, wid in plan:
            for h in hs:
                if h["id"] in used: continue
                r = s._against_wall(h, name, dep, wid, rg)
                if not r: continue
                _, c, nv, z = r
                if name == "postbox_round" and not s.road.buffer(1.5).contains(Point(*c)): continue
                yaw = math.atan2(nv[0], -nv[1])                     # 앞면(+Z 글 tf) = 설계 nv 쪽
                if name == "bicycle": yaw += math.pi / 2             # 자전거는 벽과 나란히
                if name == "bicycle":                                  # 자전거도 부품으로(블렌더 소품 대신)
                    s.bicycle(c, np.asarray(nv, float) * 0 + np.asarray(nv, float), z, h["id"] + str(len(used))); used.add(h["id"]); break
                if name == "vending_machine":                         # 자판기는 부품으로 직접 짓고 블렌더 소품은 안 씀
                    s.vending(c, np.asarray(nv, float), z, h["id"]); used.add(h["id"]); break
                if s.small_prop(name, c, nv, z, h["id"]): used.add(h["id"]); break
                s.props.append(dict(asset=name, at=[float(c[0]), float(c[1]), z], yaw=yaw, house=h["id"])); used.add(h["id"]); break
        s.code_houses = set(used)                                   # finish11_more 가 같은 벽에 또 놓지 않게
        # 커브 거울: 골목이 찻길에 닿는 입구 — 입구끼리 15 m 안이면 하나로, 조각마다 많아야 2개, 입구 한쪽에만
        mouths = []
        for e in s.LN["edges"]:
            A = np.asarray(e["pts"], float)
            for end, nxt in ((A[0], A[min(1, len(A) - 1)]), (A[-1], A[max(-2, -len(A))])):
                P = Point(*end[:2])
                if not s.A.buffer(-3).contains(P) or not s.road.buffer(1.0).contains(P) or s.cross.buffer(8).contains(P): continue
                if s.road.buffer(-0.5).contains(Point(*nxt[:2])): continue            # 찻길 안쪽으로 이어지는 토막 = 입구 아님
                if any(np.hypot(*(end[:2] - m[0][:2])) < 15 for m in mouths): continue
                mouths.append((end, e["id"]))
        for end, eid in mouths[:2]:
            ring = s.road.boundary
            q = np.array(ring.interpolate(ring.project(Point(*end[:2]))).coords[0])
            v = q - end[:2]; v = v / (np.linalg.norm(v) or 1)
            tv = np.array([-v[1], v[0]])
            done = False
            for sgn, along, rad in [(sg_, al_, r_) for r_ in (0.4, 0.25) for al_ in (1.6, 1.0, 2.4) for sg_ in (1, -1)]:   # 좁은 입구: 집 벽에 붙여서라도(기둥 하나)
                if done: break
                p2 = np.array(ring.interpolate(ring.project(Point(*(q + tv * sgn * along)))).coords[0])
                for k in range(8):
                    dd = np.array([math.cos(k * math.pi / 4), math.sin(k * math.pi / 4)])
                    cc = p2 + dd * rad
                    if not s.walk.buffer(0.03).contains(Point(*cc)) and not s.HU.buffer(0.08).contains(Point(*cc)) and s.A.contains(Point(*cc)):
                        face = -v
                        s.curve_mirror(cc, face, eid)
                        done = True; break
        # 맨홀(찻길 가운데선 위 20 m 마다)
        for c in s.LJ["road_cl"]:
            Ln = Line(np.asarray(c["pts"], float))
            for x in np.arange(8.0, Ln.L, 21.0):
                p = Ln.at(x)
                if s.A.buffer(-1).contains(Point(*p[:2])) and not s.cross.buffer(2).contains(Point(*p[:2])):
                    s.props.append(dict(asset="manhole_hero", at=[float(p[0]), float(p[1]), s.g(*p[:2]) + 0.005], yaw=float(rg.uniform(0, 6.28))))
        s.log["소품"] = len(s.props)

    # ---------------------------------------------------------- 집 밑동·길 가장자리 풀·흙때
    def place_weeds(s):
        n = 0
        for h in s.houses:
            g = s.hpoly[h["id"]]
            if not s.A.contains(g.centroid): continue
            ring = g.exterior; rg = rng("hw", h["id"])
            for t in np.arange(rg.uniform(0, 1), ring.length, rg.uniform(0.35, 0.8)):
                a = np.array(ring.interpolate(t).coords[0]); b = np.array(ring.interpolate(min(t + 0.2, ring.length)).coords[0]); tv = b - a
                if np.linalg.norm(tv) < 1e-6: continue
                tv /= np.linalg.norm(tv); nv = np.array([tv[1], -tv[0]]) if ring.is_ccw else np.array([-tv[1], tv[0]])
                q = a + nv * rg.uniform(0.05, 0.18)
                if s.walk.buffer(-0.35).contains(Point(*q)): continue
                if rg.random() < 0.8:
                    s.weeds_z.append(dict(at=[float(q[0]), float(q[1]), s.g(*q)], k=str(rg.choice(["grass", "grass", "fern"])), s=float(rg.uniform(0.5, 1.1)))); n += 1
            # 벽 밑 흙때 띠 데칼
            for t in np.arange(0, ring.length - 0.5, 2.0):
                a = np.array(ring.interpolate(t).coords[0]); b = np.array(ring.interpolate(min(t + 2.0, ring.length)).coords[0]); tv = b - a
                L = np.linalg.norm(tv)
                if L < 0.4: continue
                tv /= L; nv = np.array([tv[1], -tv[0]]) if ring.is_ccw else np.array([-tv[1], tv[0]])
                c = (a + b) / 2 + nv * 0.02; z = s.g(*((a + b) / 2 + nv * 0.3))
                s.decals.append(dict(k="dirt_edge", at=[float(c[0]), float(c[1]), z + 0.2], up=[float(nv[0]), float(nv[1]), 0], along=[float(tv[0]), float(tv[1]), 0], size=[L + 0.1, 0.4, 0.5]))
        # 골목 가장자리(벽·옹벽 밑 틈): 길 띠 둘레 따라 풀 포기, 찻길·건널목 쪽은 뺌
        rg = rng("lw", s.name)
        for g in getattr(s.walk, "geoms", [s.walk]):
            for ring in [g.exterior] + list(g.interiors):
                for t in np.arange(rg.uniform(0, 0.5), ring.length, 0.45):
                    q = np.array(ring.interpolate(t).coords[0])
                    if not s.A.buffer(-0.5).contains(Point(*q)) or s.road.buffer(0.6).contains(Point(*q)) or s.cross.buffer(2).contains(Point(*q)): continue
                    if rg.random() < 0.45: continue
                    s.weeds_z.append(dict(at=[float(q[0]), float(q[1]), s.g(*q)], k=str(rg.choice(["grass", "grass", "grass", "fern"])), s=float(rg.uniform(0.35, 0.8)))); n += 1
        s.log["풀"] = n + len(s.weeds_z)

    def tuft(s, q, z, rg, size=1.0, kind="grass"):
        """풀 포기(코드): 잎 5~14장, 잎마다 밑동 → 꺾임 → 끝(세 삼각형, 양면). 길이·기울기·색이 제각각(짧은 잔디 ~ 긴 잡초). 종이 판 대신."""
        nb = int(rg.integers(5, 15)); P = []; T = []; C = []
        long_ = kind == "fern" or rg.random() < 0.35
        for b in range(nb):
            a = rg.uniform(0, 2 * math.pi); r0 = rg.uniform(0, 0.04 * size)
            base = np.array([q[0] + math.cos(a) * r0, q[1] + math.sin(a) * r0, z - 0.01])
            Lb = (rg.uniform(0.18, 0.55) if long_ else rg.uniform(0.05, 0.16)) * size
            lean = rg.uniform(0.15, 0.6) * (1.4 if long_ else 1.0)
            d = np.array([math.cos(a + rg.uniform(-0.6, 0.6)), math.sin(a + rg.uniform(-0.6, 0.6))])
            side = np.array([-d[1], d[0]]); w = rg.uniform(0.006, 0.014) * (1.3 if long_ else 1.0)
            mid = base + np.r_[d * Lb * lean * 0.35, Lb * 0.55]
            tip = base + np.r_[d * Lb * lean, Lb * (0.95 - 0.35 * lean)]
            k = len(P)
            P += [base + np.r_[side * w, 0], base - np.r_[side * w, 0], mid + np.r_[side * w * 0.6, 0], mid - np.r_[side * w * 0.6, 0], tip]
            T += [[k, k + 1, k + 2], [k + 1, k + 3, k + 2], [k + 2, k + 3, k + 4], [k, k + 2, k + 1], [k + 1, k + 2, k + 3], [k + 2, k + 4, k + 3]]
            g_ = rg.uniform(0.75, 1.15); yl = rg.random() < 0.2
            cb = (0.16 * g_, 0.26 * g_, 0.1 * g_, 1.0); ct = ((0.42 if yl else 0.3) * g_, (0.44 if yl else 0.46) * g_, (0.16 if yl else 0.17) * g_, 1.0)
            C += [cb, cb, ct, ct, ct]
        s.m.add("X_grass~v", np.array(P), np.array(T), np.array(C))

    def grass3d(s):
        """종이 판 풀(weeds) 전부 → 코드 풀 포기로 바꾸고, 땅(T_ground) 평평한 풀밭에도 길이 제각각인 포기를 흩뿌림(길·집·계단 위 제외)."""
        n = 0
        for w in s.weeds_z:
            at = w["at"]; rg = rng("tuft", round(at[0], 2), round(at[1], 2))
            s.tuft(at[:2], at[2], rg, size=float(w.get("s", 1.0)) * 1.1, kind=w.get("k", "grass")); n += 1
        del s.weeds_z[:]
        rg = rng("field", s.name)
        free = s.A.buffer(-0.4).difference(s.walk.buffer(0.15)).difference(s.HU.buffer(0.3)).difference(s.rail.buffer(2.3))
        for hh in s.R["houses"]:
            if hh.get("pad"): free = free.difference(Polygon(hh["pad"]).buffer(0))
        from shapely import prepared
        Fp = prepared.prep(free)
        x0, y0, x1, y1 = free.bounds
        for x in np.arange(x0, x1, 0.8):
            for y in np.arange(y0, y1, 0.8):
                q = np.array([x + rg.uniform(-0.38, 0.38), y + rg.uniform(-0.38, 0.38)])
                if not Fp.contains(Point(*q)) or rg.random() < 0.25: continue
                s.tuft(q, s.g(*q), rg, size=rg.uniform(0.7, 1.3)); n += 1
        s.log["코드 풀 포기"] = n

    def table(s):
        return dict(zone=s.name, poly=[list(p) for p in s.A.exterior.coords], decals=s.decals, weeds=list(s.weeds_z), cuts=[], signs=getattr(s, "signs", []))


def main():
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data"); OUT = sys.argv[-1]
    A, ch = finish_area(D)
    if A is None: print("[finish11] 마감할 조각 없음"); return
    fdir = os.path.join(OUT, "finish"); os.makedirs(fdir, exist_ok=True)
    for c in ch:
        Ac = Polygon(c["poly"]).buffer(0)
        F = F11(D, c["id"], Ac)
        F.fence_more = True                                             # 울타리는 finish11_more 가(둑 발끝 + 1.6 m)
        F.mesh_dir = sys.argv[-1]; import c1net; c1net.prepare(F); F.walls(); F.passages_dress(); F.pad_walls(); F.cliff_walls(); F.cut_blockout(); F.side_clamp = []; F.lanes10(); F.clamp_side(); c1net.build(F); F.lane_drops(); F.stairs(); F.road_edges(); F.crossing(); F.track(); F.poles(); F.place_props(); F.design(); F.place_weeds(); F.grass3d()
        import finish11_more; finish11_more.run(F)                      # C1 다듬기 3차: 도상·전차선·사진관 앞면·길 생활·간판
        kit.write_glb(os.path.join(fdir, "SM_Finish_%s.glb" % c["id"]), F.m)
        json.dump(F.table(), open(os.path.join(fdir, "finish_%s.json" % c["id"]), "w"), ensure_ascii=False)
        json.dump(dict(chunk=c["id"], props=F.props, trees=F.trees), open(os.path.join(fdir, "props_%s.json" % c["id"]), "w"), ensure_ascii=False, indent=0)
        tj = os.path.join(OUT, "..", "trees", "trees.json")             # 나무 자리 → game10/data/v11/trees/trees.json 의 extra(Trees10 이 심음)
        if os.path.exists(tj):
            man = json.load(open(tj, encoding="utf-8"))
            man["extra"] = [e for e in man.get("extra", []) if e.get("chunk") != c["id"]] + [dict(id=t["id"], kind=t["kind"], x=round(t["x"], 2), y=round(t["y"], 2), z=round(t["z"], 2), h=t["h"], chunk=c["id"]) for t in F.trees]
            json.dump(man, open(tj, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
        print("[finish11] %s: 삼각형 %d, 재질 %d, %s" % (c["id"], F.m.tris(), len(F.m.parts), F.log))


if __name__ == "__main__":
    main()
