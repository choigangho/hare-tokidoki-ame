"""zone.py 설계 → 언리얼 블록아웃용 평평한 데이터(world_v10.json) + 3D 검사 + 빈 땅 채우기.

내가(에이전트) 블록아웃 때 바로 쓰는 것이 목적. 그림은 draw_zone.py.
    python3 world.py [출력.json]      # 검사 결과를 출력하고 JSON 저장

JSON 구조(모든 좌표 m, x 동 / y 북 / z 위. UE: X = x*100, Y = -y*100, Z = z*100)
  paths[]     : 걷는 길 전부. id·src(LN/CN/XP)·kind·w(폭)·clear(천장 높이, 지하·실내만)·pts[[x,y,z]..]·a/b(이어지는 노드)·spot·host(건물 id)·how(지름길 방식)
  nodes{}     : 그래프 노드 이름 -> [x,y,z]
  edges[]     : [노드a, 노드b, 요소 id] (이어짐 그래프. 경로 찾기·NPC 동선용)
  buildings[] : 집·특별 건물. poly(4점)·z0(바닥)·top(지붕)·floors·role·play(범위 안)·access(면한 길 id)
  walls[]     : 석축·낮은 담(길 가장자리 중 집이 없는 곳). pts·h·kind
  fills[]     : 빈 땅 채움 사각형. kind(yard 마당 / terrace 석축 단 / sando_green 참도 숲 / riverbank 河原 / rail_slope 선로 법면)·rect·z
  spots{}     : 중첩 스팟. 중심·반지름·구성 요소·갖춘 종류·메인 동선 여부
  main_route  : 경유점·요소 id 차례·길이
  ends / blocks: 막다른 길 보상·경계 막는 법
  checks      : 3D 검사 결과(겹침·경사·흙 덮개·빈 땅 비율)
  buildings[].pad : 조성 단(grade.py). z(단 높이 = z0)·type(A 평지/B 석축+오르는 계단/C 차고층/C2/D 내려가는 현관/E/F 매달린 집/奥)·path_z·d·entry_floor·front·z_back
  retaining[] : 옹벽·석축(grade.py). pts(벽면 선)·top/bot(점마다)·hi(높은 쪽: +1 = 선의 왼쪽)·cut(절토)·kind(ishizumi/kenchi/rc)·cap(fence/block/none)·h·drain_holes
  approaches[]: 현관 계단. a(길 가장자리)·b(단 끝)·w·steps·garage(C 유형)
  features[]  : 길이 꺾이는 이유물(reasons.py). id·type(big_tree/kaki/hokora/well/rock)·at[x,y,z]·r(발밑)·h·why·path — 언리얼에선 Fab 나무·바위·사당으로
  checks.clash: 시설물 간섭 검사(clash.py). count·by(종류별)·list
  checks.fit  : 땅·길·집 맞물림 검사(묻힌 집·계단 없는 현관·길 띠 어긋남·빈 가장자리·맨 절벽·단 유형·옹벽 길이)
"""
import sys, math, json
import numpy as np
import grade
from matplotlib.path import Path
import zone as Z
from geo import yc, ground, RAIL_Y, STAIRS_END, seg_dist, obb, in_poly
TORII = Z.TORII

FLOOR = 2.9
R = lambda v: round(float(v), 2)
def RP(p): return [R(v) for v in p]

# ------------------------------------------------------------ 1. 건물 높이
def lot_heights(q):
    zg = min(ground(*p) for p in q["poly"]) - 0.5
    if q["lane"] in ("L12", "L17", "L22", "L26", "L6") and q["side"] == -1:   # 골목 아래로 매달린 집(골목 = 위층 입구)
        z0 = min(zg, q["z"] - FLOOR * 2); top = q["z"] + q["floors"] * FLOOR
    else:
        z0 = zg; top = max(zg + q["floors"] * FLOOR + 0.8, q["z"] + q["floors"] * FLOOR)
    return z0, top
BUILD = []
for b in Z.BLD:
    BUILD.append(dict(id=b["id"], src="BLD", name=b["name"], poly=b["poly"], z0=b["z0"], top=b["top"], floors=b["floors"], role=b["role"],
                      play=Z.inside(b["c"]), access=None, **({"lot": b["lot"]} if b.get("lot") else {}), **({"yards": b["yards"]} if b.get("yards") else {})))

# ------------------------------------------------------------ 2. 길 목록(3D)
PATHS = []
def _sando_pieces():
    """돌계단을 걸을 수 있는 토막(sando)과 보이기만 하는 토막(sando_ruin)으로 나눔."""
    ys = sorted({*[p[1] for p in Z.LN["SANDO"]["pts"]], *[y for ab in Z.SANDO_WALK for y in ab]}, reverse=True)
    out, cur, curk = [], [], None
    for y0, y1 in zip(ys, ys[1:]):
        k = "sando" if Z.sando_walkable(y0, y1) else "sando_ruin"
        if k != curk and cur: out.append((curk, cur)); cur = []
        if not cur: cur = [Z.sando_pt(y0)]
        cur.append(Z.sando_pt(y1)); curk = k
    out.append((curk, cur))
    names = {"sando": "参道 石段 (걸을 수 있음)", "sando_ruin": "参道 石段 (보이기만: 崩れた旧参道 / 修理中)"}
    res, n = [], {"sando": 0, "sando_ruin": 0}
    for k, pts in out:
        pid = "SANDO" if (k == "sando" and max(pts[0][1], pts[-1][1]) >= Z.TORII[1] - 0.1) else (f"SANDO_MID" if k == "sando" else f"SANDO_RUIN{n[k]}")
        n[k] += 1
        res.append(dict(id=pid, src="LN", kind=k, name=names[k], w=3.6, clear=None, pts=pts, play=None, host=None, how=None, spot=None))
    return res
for i, l in Z.LN.items():
    if i == "SANDO":
        PATHS.extend(_sando_pieces()); continue
    a, b = l["play"]
    pts = ([Z.lane_pt(i, a)] + [p for p in l["pts"] if a < p[0] < b] + [Z.lane_pt(i, b)]) if "z" in l else l["pts"]
    PATHS.append(dict(id=i, src="LN", kind=l["kind"], name=l["name"], w=l["w"], clear=None, pts=pts, play=list(l["play"]), host=None, how=None, spot=None))
import school_routes as SR     # 학교 길·역 자유통로 = 복도·계단실 따라 꺾인 실제 걷는 길(없으면 설계 점 그대로)
for c in Z.CN:
    pts = SR.ROUTES.get(c["id"], c["pts"])
    if c["kind"] == "through" and c["id"] not in SR.ROUTES:   # 관통 건물 안: 아랫문 → 계단 → 윗문(표에 있으면 표 길)
        pa, pb = c["pa"], c["pb"]; s = 1 if pb[1] > pa[1] else -1
        pts = [pa, (pa[0], pa[1] + s * 1.5, pa[2]), (pa[0] + 2.0, pa[1] + s * 1.5, pa[2]), (pa[0] + 2.0, pb[1] - s * 1.5, pb[2]), (pb[0], pb[1] - s * 1.5, pb[2]), pb]
    PATHS.append(dict(id=c["id"], src="CN", kind=c["kind"], name=c["name"], w=SR.W.get(c["id"], c["lay"][3] if c.get("lay") and len(c["lay"]) > 3 else c["w"]), pts=pts, host=c["id"] if c["kind"] == "through" else ("STATION" if c["kind"] == "station" else None),
                      clear={"tunnel": 1.9 if c["id"] != "X4" else 1.5, "through": 2.4}.get(c["kind"]), how=None, spot=None, a=c["a"], b=c["b"]))
for x in Z.XP:
    PATHS.append(dict(id=x["id"], src="XP", kind=x["kind"], name=x["name"], w=SR.W.get(x["id"], x["w"]), clear=x["clear"], pts=SR.ROUTES.get(x["id"], x["pts"]), host=x["host"], how=x["how"],
                      spot=x["spot"], a=x["a"], b=x["b"]))
for a, b, k, n in Z.SCH_E:
    sid = f"SCH:{a}-{b}"
    PATHS.append(dict(id=sid, src="SCH", kind="bridge" if k == "bridge" else "indoor", name=n, w=SR.W.get(sid, 2.4), clear=2.6,
                      pts=SR.ROUTES.get(sid, [Z.SCHOOL[a], Z.SCHOOL[b]]), host="SCHOOL", how=None, spot=None))
UNDER = ("tunnel", "ustair")
INNER = ("indoor", "through")

# ------------------------------------------------------------ 3. 3D 검사
def seg_x(p1, p2, q1, q2):
    """2D 선분 교차 -> (t, u) 또는 None."""
    d = (p2[0] - p1[0]) * (q2[1] - q1[1]) - (p2[1] - p1[1]) * (q2[0] - q1[0])
    if abs(d) < 1e-9: return None
    t = ((q1[0] - p1[0]) * (q2[1] - q1[1]) - (q1[1] - p1[1]) * (q2[0] - q1[0])) / d
    u = ((q1[0] - p1[0]) * (p2[1] - p1[1]) - (q1[1] - p1[1]) * (p2[0] - p1[0])) / d
    return (t, u) if 0 <= t <= 1 and 0 <= u <= 1 else None
NODE_XY = []
def check_crossings():
    """다른 길끼리 평면에서 겹치는데 높이 차가 2.4 m 미만이면 문제(이어지는 곳 = 끝점 2.5 m 안은 제외)."""
    segs = []
    for P_ in PATHS:
        if P_["src"] == "SCH": continue
        for a, b in zip(P_["pts"], P_["pts"][1:]):
            segs.append((P_["id"], a, b, (min(a[0], b[0]), max(a[0], b[0]), min(a[1], b[1]), max(a[1], b[1])), P_["pts"][0], P_["pts"][-1]))
    bad, ok = [], []
    for i in range(len(segs)):
        ia, a1, a2, ba, s0, s1 = segs[i]
        for j in range(i + 1, len(segs)):
            ib, b1, b2, bb, t0, t1 = segs[j]
            if ia[:3] in ("INF", "HID", "ROJ") and ib[:3] in ("INF", "HID", "ROJ"): continue   # 비공식끼리 만남 = 갈림목
            if ia == ib or ba[1] < bb[0] or bb[1] < ba[0] or ba[3] < bb[2] or bb[3] < ba[2]: continue
            r = seg_x(a1, a2, b1, b2)
            if not r: continue
            t, u = r; pa = [a1[k] + (a2[k] - a1[k]) * t for k in range(3)]; pb = [b1[k] + (b2[k] - b1[k]) * u for k in range(3)]
            near_end = min(math.dist(pa[:2], e[:2]) for e in (s0, s1, t0, t1)) < 2.5 or any(math.dist(pa[:2], q) < 2.5 for q in NODE_XY)
            if near_end: continue
            dz = abs(pa[2] - pb[2])
            rec = (ia, ib, RP(pa[:2]), R(dz))
            (ok if dz >= 2.4 else bad).append(rec)
    return bad, ok
def check_buildings():
    """길이 건물 덩어리를 뚫는지: 주인 건물 안(실내·관통)·지붕 위·바닥 밑이면 통과."""
    bl = [(b["id"], Path(b["poly"]), b["z0"], b["top"], b) for b in BUILD]
    bad = []
    for P_ in PATHS:
        if P_["src"] == "SCH": continue
        hit = {}
        for a, b in zip(P_["pts"], P_["pts"][1:]):
            n = max(1, int(math.dist(a[:2], b[:2]) / 0.75)) if P_["src"] != "INF" else 1   # 비공식: 꼭짓점(빈 부분칸 가운데)만 검사
            for k in range(n + 1):
                t = k / n; p = [a[m] + (b[m] - a[m]) * t for m in range(3)]
                for bid, path, z0, top, B in bl:
                    if not path.contains_point(p[:2]): continue
                    if P_["host"] == bid: continue
                    if bid.startswith("SCH_") and min(math.dist(p[:2], P_["pts"][0][:2]), math.dist(p[:2], P_["pts"][-1][:2])) < 6: continue   # 학교 출입구
                    if p[2] >= top - 0.4: continue
                    clr = P_["clear"] or 2.2
                    if p[2] + clr <= z0 + 0.3: continue
                    hit.setdefault(bid, p)
        for bid, p in hit.items(): bad.append((P_["id"], bid, RP(p)))
    return bad
def check_slopes():
    lim = {"stair": 38, "ustair": 40, "indoor": 42, "through": 42, "sando": 36, "tunnel": 38, "lane": 14, "plaza": 6, "shop": 14, "road": 12, "bridge": 38, "station": 40}
    bad = []
    for P_ in PATHS:
        if P_["kind"] in ("shortcut", "informal") or P_["src"] == "SCH": continue
        for a, b in zip(P_["pts"], P_["pts"][1:]):
            h = math.dist(a[:2], b[:2]); dz = abs(b[2] - a[2])
            if h < 0.05 and dz < 0.05: continue
            deg = math.degrees(math.atan2(dz, h))
            if deg > lim.get(P_["kind"], 40) + 0.5: bad.append((P_["id"], RP(a), RP(b), round(deg, 1)))
    return bad
def check_cover():
    """지하 길 위 흙 두께(땅 - 천장). 음수 = 땅 위로 튀어나옴 → 덮개·반지하 처리 필요."""
    out = {}
    for P_ in PATHS:
        if P_["kind"] not in UNDER: continue
        clr = P_["clear"] or 2.0; m = 99
        e0, e1 = P_["pts"][0], P_["pts"][-1]
        for a, b in zip(P_["pts"], P_["pts"][1:]):
            for k in range(6):
                t = k / 5; p = [a[j] + (b[j] - a[j]) * t for j in range(3)]
                if min(math.dist(p[:2], e0[:2]), math.dist(p[:2], e1[:2])) < 3.0: continue
                if P_["host"] and any(B["id"] == P_["host"] and in_poly(p[:2], B["poly"]) for B in BUILD): continue
                m = min(m, ground(p[0], p[1]) - (p[2] + clr))
        out[P_["id"]] = R(m)
    return out

# ------------------------------------------------------------ 4. 빈 땅 → 작은 집(포켓) → 채움
X0, X1 = min(p[0] for p in Z.P) - 2, max(p[0] for p in Z.P) + 2
Y0, Y1 = min(p[1] for p in Z.P) - 2, max(p[1] for p in Z.P) + 2
gx = np.arange(X0, X1, 1.0) + 0.5; gy = np.arange(Y0, Y1, 1.0) + 0.5
GX, GY = np.meshgrid(gx, gy); PTS = np.c_[GX.ravel(), GY.ravel()]
def poly_mask(poly): return Path(poly).contains_points(PTS).reshape(GX.shape)
INSIDE = poly_mask(Z.P)
def dist_to_paths(paths):
    D = np.full(GX.shape, 1e9)
    for pts, hw in paths:
        for a, b in zip(pts, pts[1:]):
            ax, ay = a[0], a[1]; bx, by = b[0], b[1]; vx, vy = bx - ax, by - ay; L2 = vx * vx + vy * vy or 1e-9
            t = np.clip(((GX - ax) * vx + (GY - ay) * vy) / L2, 0, 1)
            d = np.hypot(GX - (ax + t * vx), GY - (ay + t * vy)) - hw
            np.minimum(D, d, out=D)
    return D
SURF2 = [(pts, hw) for _, pts, hw in Z.SURF]
DPATH = dist_to_paths(SURF2)
DSANDO = dist_to_paths([([TORII, Z.SANDO_L26], 0)])
YC = np.vectorize(yc)(GX); RY = np.vectorize(RAIL_Y)(GX)
STATIC = (np.abs(GY - YC) < 3.0) | (np.abs(GY - RY) < 3.0)
for bx in Z.SCHOOL_BOXES + [Z.SHRINE_BOX, Z.STATION_BOX]: STATIC |= poly_mask(bx)
def occ_mask():
    M = STATIC | (DPATH < 0.3)
    for b in BUILD: M |= poly_mask(b.get("lot", b["poly"]))   # 직사각형 アパート 는 필지(앞·뒤 마당 포함)로
    return M

POCKET_SIZES = ((10, 7, "倉庫·町工場"), (9, 6, "長屋"), (7, 6, "pocket"), (6, 5, "pocket"), (5, 4, "pocket"), (4, 5, "pocket"), (4, 4, "物置·離れ"),
                (6, 3, "物置·離れ"), (3, 6, "物置·離れ"), (3, 3, "物置·離れ"))
def place_pockets():
    """빈 땅을 집·작은 건물로 빽빽하게: 큰 것(창고·長屋)부터 작은 것(物置)까지. 건물 사이는 1 m 이상(= 비공식 틈길).
    길에서 4 m 넘게 떨어진 것은 '奥の家'(안쪽 집: 비공식 길·사유 통로로만 닿음)."""
    occ = occ_mask(); added = 0
    for lane, xg, side, gw, dep in Z.ROJI_GAPS:   # 일부러 둔 路地口 뒤로 깊이 + 3 m 는 비워 둠(꺾일 자리)
        yg = Z.lane_y(lane, xg)
        occ |= (np.abs(GX - xg) < gw / 2 + 1.5) & ((GY - yg) * side > 0) & ((GY - yg) * side < Z.LN[lane]["w"] / 2 + dep + 3.0)
    for (w, d, role) in POCKET_SIZES:
        H_, W_ = occ.shape
        for j in range(0, H_ - d):
            for i in range(0, W_ - w):
                if not INSIDE[j:j + d, i:i + w].all(): continue
                if occ[max(0, j - 1):j + d + 1, max(0, i - 1):i + w + 1].any(): continue
                if DSANDO[j:j + d, i:i + w].min() < 3.2: continue
                dmin = DPATH[j:j + d, i:i + w].min()
                if dmin > 14.0: continue
                x0, y0 = gx[i] - 0.5, gy[j] - 0.5
                poly = [(x0, y0), (x0 + w, y0), (x0 + w, y0 + d), (x0, y0 + d)]
                c = (x0 + w / 2, y0 + d / 2)
                acc = min(Z.SURF, key=lambda s: min(seg_dist(c, a, b) for a, b in zip(s[1], s[1][1:])))[0]
                zg = min(ground(*p) for p in poly) - 0.5
                fl = 1 if role in ("物置·離れ", "倉庫·町工場") else 2
                BUILD.append(dict(id=f"P{added:03d}", src="LOT", name=None, poly=poly, z0=R(zg), top=R(zg + fl * FLOOR + 0.8), floors=fl,
                                  role=role if dmin <= 4.0 else role + "+奥の家", play=True, access=acc if dmin <= 4.0 else None))
                occ[j:j + d, i:i + w] = True; added += 1
    return added

# ------------------------------------------------------------ 4b. 학교 창 → 도리이 시선
EYE3 = (Z.SCHOOL["特屋上"][0], Z.SCHOOL["特屋上"][1], Z.SCHOOL["特屋上"][2] + 1.6)   # 特別棟 옥상 철망 앞 눈높이 (교실 창은 가려도 됨 → 옥상에 갈 이유)
TGT3 = (TORII[0], TORII[1], Z.SANDO_TOP[2] + 3.0)                                                   # 도리이 가운데(높이 3 m)
EYE_WIN = (208.5, 62.4, 17.3)   # 3층 지학실 창가 눈높이(tools/ue/interiors.json jigaku) — 창에서도 도리이 윗부분은 보이게(캡슐 그림 시점, 2026-12-09)
def ray_samples(eye=EYE3, step=1.0):
    L = math.dist(eye[:2], TGT3[:2]); n = int(L / step)
    return [tuple(eye[k] + (TGT3[k] - eye[k]) * i / n for k in range(3)) for i in range(n + 1)]
RAY = ray_samples() + ray_samples(EYE_WIN)[4:]
def ray_cap(poly):
    """건물 평면 위를 지나는 시선의 가장 낮은 높이(없으면 None)."""
    pth = Path(poly); zs = [p[2] for p in RAY if pth.contains_point(p[:2])]
    if not zs:   # 1 m 옆을 스치는 것도 잡음
        zs = [p[2] for p in RAY if min(seg_dist(p[:2], a, b) for a, b in zip(poly, poly[1:] + poly[:1])) < 1.0]
    return min(zs) if zs else None
def apply_sightline_cap():
    """시선 밑 집은 지붕을 시선 - 0.6 m 아래로(층수 줄임). 1층도 안 되면 집을 빼고 마당으로."""
    capped, dropped = [], []
    for b in list(BUILD):
        if b["id"] == "SCH_TOKU": continue   # 창이 있는 건물 자신
        cap = ray_cap(b["poly"])
        if cap is None or b["top"] <= cap - 0.6: continue
        if b["src"] != "LOT": capped.append((b["id"], "특별 건물 — 손으로 고칠 것", R(b["top"]), R(cap))); continue
        lim = cap - 0.6; fl = b["floors"]
        while fl > 1 and b["z0"] + fl * FLOOR + 0.8 > lim: fl -= 1
        if b["z0"] + fl * FLOOR + 0.8 > lim:
            if lim - b["z0"] >= 2.4: b["top"] = R(lim); b["floors"] = 1; b["role"] += "+flatroof"; capped.append((b["id"], 1, R(lim), R(cap)))
            else: BUILD.remove(b); dropped.append(b["id"])
        else:
            b["floors"] = fl; b["top"] = R(b["z0"] + fl * FLOOR + 0.8); capped.append((b["id"], fl, b["top"], R(cap)))
    return capped, dropped
def check_sightline():
    bad = []
    for p in RAY[3:-3]:
        if ground(p[0], p[1]) > p[2] - 0.3: bad.append(("땅", RP(p)))
        for b in BUILD:
            if b["id"] == "SCH_TOKU": continue
            if b["top"] > p[2] - 0.3 and Path(b["poly"]).contains_point(p[:2]): bad.append((b["id"], RP(p)))
    return sorted(set((a, tuple(q)) for a, q in bad))
def detours():
    """직선(3D) 대비 실제 걸어야 하는 길 비율. 1에 가까우면 '시원하게 뚫린 길'."""
    out = []
    for s, t in (("正門", "KEI"), ("K@205", "KEI"), ("PLAZA@220", "KEI"), ("K@146", "L26@160"), ("LC@130", "L22@186"), ("PLAZA@235", "L26@116")):
        if s not in Z.G or t not in Z.G: out.append((s, t, None)); continue
        D, _ = Z.dijkstra(s); ps, pt = NODES_ALL[s], NODES_ALL[t]
        out.append((s, t, round(D[t] / math.dist(ps, pt), 2), round(D[t])))
    return out
NODES_ALL = {}

def rects(mask):
    """참인 칸을 사각형으로 덮기(가로 줄 → 세로로 합침)."""
    m = mask.copy(); out = []
    H_, W_ = m.shape
    for j in range(H_):
        i = 0
        while i < W_:
            if not m[j, i]: i += 1; continue
            k = i
            while k < W_ and m[j, k]: k += 1
            jj = j + 1
            while jj < H_ and m[jj, i:k].all() and (k == W_ or not m[jj, k] or True): jj += 1
            m[j:jj, i:k] = False
            out.append((gx[i] - 0.5, gy[j] - 0.5, gx[k - 1] + 0.5, gy[jj - 1] + 0.5)); i = k
    return out
def make_fills():
    free = INSIDE & ~occ_mask()
    kind = np.full(GX.shape, "", dtype=object)
    kind[free & (DPATH <= 3.5)] = "yard"
    kind[free & (DPATH > 3.5)] = "terrace"
    kind[free & (np.abs(GY - RY) < 7.5)] = "rail_slope"
    kind[free & (np.abs(GY - YC) < 6.5)] = "riverbank"
    kind[free & (DSANDO < 6.0)] = "sando_green"
    out = []
    for k in ("yard", "terrace", "rail_slope", "riverbank", "sando_green"):
        for r in rects(kind == k):
            cx, cy = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
            out.append(dict(kind=k, rect=[R(v) for v in r], z=R(ground(cx, cy))))
    return out, int(free.sum()), int(INSIDE.sum())

def make_walls():
    """등고선 골목 가장자리 중 집이 안 붙은 곳 = 위쪽 석축(높이 = 땅 차) / 아래쪽 낮은 담·난간."""
    bl = [Path(b["poly"]) for b in BUILD]
    out = []
    for lid in ("L12", "L17", "L22", "L26", "L6", "LC"):
        l = Z.LN[lid]; a, b = l["play"]; z = l["z"]
        for side, kind in ((+1, "ishigaki"), (-1, "low_wall")):
            run = []
            for x in np.arange(a, b + 0.01, 1.5):
                y = Z.lane_y(lid, x) + side * (l["w"] / 2 + 0.2)
                free = not any(p.contains_point((x, y + side * 0.6)) for p in bl) and Z.inside((x, y))
                if side > 0:
                    h = ground(x, y + 2.0) - z
                    free = free and h > 0.6; h = min(max(h, 0.6), 4.5)
                else:
                    h = 1.0 if z - ground(x, y - 2.0) > 1.0 else 0.6
                if free: run.append((x, y, z, h))
                if (not free or x + 1.5 > b) and len(run) >= 2:
                    out.append(dict(lane=lid, kind=kind, pts=[RP(p[:3]) for p in run], h=R(max(p[3] for p in run)))); run = []
                elif not free: run = []
    return out

# ------------------------------------------------------------ 4c. 복합 스팟 시선 열기
def _spot_samples(sid):
    s = Z.SPOTS[sid]; c = np.asarray(s["c"]); out = []
    PWm = {p["id"]: p for p in PATHS}
    for m in dict.fromkeys(s["members"] + [p["id"] for p in PATHS if p.get("spot") == sid]):
        P_ = PWm.get(m)
        if not P_ or P_["kind"] in ("tunnel", "ustair", "indoor", "through"): continue
        for a, b in zip(P_["pts"], P_["pts"][1:]):
            a = np.asarray(a, float); b = np.asarray(b, float); n = max(1, int(np.hypot(*(b[:2] - a[:2])) / 2.0))
            for k in range(n):
                q = a + (b - a) * k / n
                if np.hypot(*(q[:2] - c)) <= s["r"]: out.append((m, q))
    return out


def _blockers(samples, eye=1.5):
    """다른 층 길끼리(2.5 m 넘게 높이 차, 14 m 안) 서로 보이는 쌍과 3D 로 가리는 집."""
    from collections import Counter
    vis, tot, who = 0, 0, Counter()
    polys = [(b, Path(b["poly"])) for b in BUILD]
    for i, (m, q) in enumerate(samples):
        for m2, q2 in samples[i + 1:]:
            if m2 == m or abs(q2[2] - q[2]) < 2.5 or math.dist(q[:2], q2[:2]) > 14: continue
            tot += 1; hit = []
            n = int(math.dist(q[:2], q2[:2]) / 0.5) + 1
            for t in range(1, n):
                x = q + (q2 - q) * t / n; zl = x[2] + eye
                for b, pb in polys:
                    if b["top"] > zl and pb.contains_point(x[:2]) and b not in hit: hit.append(b)
            if not hit: vis += 1
            elif len(hit) == 1: who[hit[0]["id"]] += 1
    return vis, tot, who


AKICHI = []
def open_spot_views(per_spot=2):
    """복합 스팟: 서로 다른 층 길이 서로 보여야 '겹침'이 읽힘(위 골목에서 아래 굴 입구·관통 건물 뒷문이 보이고, 아래에서 위 난간이 보임).
    혼자서 시선을 가장 많이 막는 일반 집을 ① 단층(平屋)으로 낮춰 보고, 모자라면 ② 헐린 빈집 자리 空き地(텃밭·빨래터·평상)로.
    효과(보이는 쌍 +2 이상)가 없으면 되돌림. 스팟마다 최대 per_spot 채."""
    BW = {b["id"]: b for b in BUILD}; log = {}
    for sid in Z.SPOTS:
        S_ = _spot_samples(sid)
        v0, t0, who = _blockers(S_)
        done = []; vcur = v0
        for bid, cnt in who.most_common(4):
            b = BW.get(bid)
            if b is None or len(done) >= per_spot or cnt < 3: continue
            if b["src"] != "LOT" or (b.get("role") or "").startswith("hang") or b not in BUILD: continue
            keep = dict(floors=b["floors"], top=b["top"])
            if b["floors"] > 1:
                b["floors"] = 1; b["top"] = R(b["z0"] + 2.9 + 0.8)
                v1, _, _ = _blockers(S_)
                if v1 - vcur >= 2: b["spot_view"] = f"平屋로 낮춤({sid})"; done.append((bid, v1 - vcur, "平屋")); vcur = v1; continue
                b.update(keep)
            BUILD.remove(b)
            v1, _, _ = _blockers(S_)
            if v1 - vcur >= 2:
                AKICHI.append(dict(id=bid, spot=sid, poly=[RP(p) for p in b["poly"]], z=R(b["z0"]),
                                   what=("텃밭과 빨래 장대", "평상과 화분", "헐린 집 기초만 남은 빈터")[len(AKICHI) % 3]))
                done.append((bid, v1 - vcur, "空き地")); vcur = v1
            else:
                BUILD.append(b)
        log[sid] = dict(views_before=f"{v0}/{t0}", views_after=f"{vcur}/{t0}", changed=done)
    return log


# ------------------------------------------------------------ 5. 모으기
def build_all():
    for q in Z.LOTS:
        z0, top = lot_heights(q)
        BUILD.append(dict(id=None, src="LOT", name=None, poly=q["poly"], z0=R(z0), top=R(top), floors=q["floors"], role=q["tag"],
                          play=q["play"], access=q["lane"], front=RP(q["front"])))
    for k, b in enumerate(B for B in BUILD if B["id"] is None): b["id"] = f"H{k:03d}"
    n_pocket = place_pockets()
    grade.pads(BUILD, PATHS)             # 조성: 필지 단 높이(집이 비탈에 묻히지 않게) — TERRAIN_FIT_v10.md
    capped, dropped = apply_sightline_cap()
    spot_open = open_spot_views()
    for n, p in [*Z.VNODE.items(), *Z.SCHOOL.items()]: NODES_ALL[n] = RP(p)
    for lane, xs in Z.JX.items():
        for x in xs: NODES_ALL[Z.node(lane, x)] = RP(Z.lane_pt(lane, x))
    import informal
    global PREG
    PREG = grade.build_grid(Z.P, BUILD, PATHS, [])   # 조성 미리보기(단·길 높이) → 비공식 길·지붕 길이 실제 조성 높이를 봄
    infs, inf_nodes, inf_stats = informal.run(sys.modules[__name__], Z)
    PATHS.extend(infs)
    # 모양을 바꾼 길(zone lay): 집 배치·샛길 찾기는 옛 선으로 끝났으니 이제 실제 모양으로(X1 跨線橋·X2 굴, 2026-12-11)
    for c in Z.CN:
        if c.get("real_pts"):
            for P_ in PATHS:
                if P_["id"] == c["id"]: P_["pts"] = [tuple(p) for p in c["real_pts"]]; P_["w"] = c["w"]; P_["a"], P_["b"] = c["a"], c["b"]
    fills, free_after, inside_n = make_fills()
    walls = []                           # 골목 가장자리 석축·담은 grade.retaining 이 땅 높이 차로 만듦(옛 make_walls 대신)
    # 路地 가림 담이 다른 길(골목·샛길) 띠로 나오면 그만큼 잘라 냄(검수 2026-12-09: wall_blocks_path 9건)
    _fz = [dict(fz, pts=[list(p) for p in fz["pts"]], path=fz["roji"]) for fz in Z.ROJI_FENCES]
    # 路地 자기 산길이 담을 가로지르는 자리도 자름(石垣 표시 때문에 '기어오름'으로 남던 것 — 걷기 검사 2026-12-09)
    _rp = [dict(P_, how="", hows=[]) if P_["id"].startswith("ROJI") else P_ for P_ in PATHS]
    _fz, _, _ = grade.openings(_fz, _rp, [], lambda it, k, u: it["pts"][k][2] + (it["pts"][k + 1][2] - it["pts"][k][2]) * u + it["h"], edge=-0.15)   # 담은 길 띠 0.15 m 밖에서 멈춤(필지 경계)
    Z.ROJI_FENCES[:] = [fz for fz in _fz if grade._len2(fz["pts"]) >= 0.8]
    for fz in Z.ROJI_FENCES:
        walls.append(dict(lane=fz["roji"], kind=fz["kind"], pts=[RP(p) for p in fz["pts"]], h=fz["h"],
                          note="路地 입구 옆 가림 판자 담(꺾인 뒤가 안 보이게)" if fz["kind"] == "itabei" else "路地 양옆·정면 블록 담(입구에선 막다른 골목처럼)"))
    rep = Z.report()
    import finish
    FIN = finish.run(sys.modules[__name__], Z)
    GR, RET, APP, FIT = grade.finish_grade(Z.P, BUILD, PATHS, fills, Z.inside)
    # 길 난간(finish)이 현관 길·계단을 막는 곳 = 그 폭만큼 틈(2026-12-09 간섭 정리)
    _rails = [e for e in FIN["edges"] if e["cls"] == "rail" and len(e["pts"]) >= 2 and all(len(p) > 2 for p in e["pts"])]
    _cut, _, _nr = grade.openings(_rails, PATHS, APP, lambda it, k, u: it["pts"][k][2] + (it["pts"][k + 1][2] - it["pts"][k][2]) * u + 1.1, cut_kinds=("bridge",))
    _cut = [e for e in _cut if grade._len2(e["pts"]) >= 1.5]      # 자투리 난간 지움
    for e in _cut:
        if e.get("type") == "guardrail" and grade._len2(e["pts"]) < 4.0: e["type"] = "pipe_rail"   # 가드레일 보 한 장(4 m) 안 되면 파이프
    FIN["edges"] = [e for e in FIN["edges"] if not any(e is r for r in _rails)] + _cut
    FIT["rail_openings_for_approaches"] = _nr
    NODE_XY[:] = [p[:2] for p in [*inf_nodes.values(), *Z.VNODE.values(), *[Z.lane_pt(l, x) for l, xs in Z.JX.items() for x in xs], *[Z.sando_pt(y) for y in Z.SANDO_YS]]]
    cb, cok = check_crossings(); bb = check_buildings(); sl = check_slopes(); cov = check_cover()
    nodes = {}
    for n, p in Z.VNODE.items(): nodes[n] = RP(p)
    for n, p in Z.SCHOOL.items(): nodes[n] = RP(p)
    for lane, xs in Z.JX.items():
        for x in xs: nodes[Z.node(lane, x)] = RP(Z.lane_pt(lane, x))
    for y in Z.SANDO_YS: nodes[Z.sando_node(y)] = RP(Z.sando_pt(y))
    nodes.update({k: RP(v) for k, v in inf_nodes.items()})
    edges = sorted({(min(a, v), max(a, v), e) for a, lst in Z.G.items() for v, w, k, n, e in lst})
    spots = {}
    used = {e for *_, e in rep["main_path"]}
    for sid, s in Z.SPOTS.items():
        r = rep["spots"][sid]
        own = [p["id"] for p in PATHS if p.get("spot") == sid]
        spots[sid] = dict(name=s["name"], c=list(s["c"]), r=s["r"], members=s["members"], own=own, cats=r["cats"], missing=r["missing"],
                          main=s["main"], main_uses=list(dict.fromkeys(m for m in s["members"] + own if m not in Z.LN and m in used)))
    share, npair = Z.route_share(8)
    NODES_ALL.update(nodes)
    sight = check_sightline(); det = detours()
    checks = dict(informal=inf_stats, sightline_blockers=sight, sightline_capped=capped, sightline_dropped=dropped, detour=det, route_share_top=share, route_pairs=npair, V=rep["V"], E=rep["E"], comps=rep["comps"], loops=rep["loops"], uncovered_ends=rep["uncovered"],
                  cross_conflicts=cb, cross_ok_overpass=len(cok), building_conflicts=bb, slope_flags=sl, under_cover=cov,
                  inside_m2=inside_n, free_m2_before_fill=free_after, pockets_added=n_pocket,
                  fit=FIT, spot_views=spot_open, houses_play=sum(1 for b in BUILD if b["play"] and b["src"] == "LOT"), houses_back=sum(1 for b in BUILD if not b["play"]))
    def path_out(P_):
        d = {k: v for k, v in P_.items() if k not in ("pts",)}
        d["pts"] = [RP(p) for p in P_["pts"]]
        for k in ("a", "b"):
            if k in d and P_["src"] != "INF": d[k] = Z.ept(d[k])[0]
        d.pop("hows", None)
        return d
    W_ = dict(
        meta=dict(units="m", axes="x 동, y 북, z 위", ue="X = x*100, Y = -y*100, Z = z*100 (cm, 왼손 좌표)", gen="tools/plan10/world.py", date="2026-12-08",
                  walk_rule="걸을 수 있는 곳은 paths 뿐(공식 + src=INF 비공식). fills 는 못 걷는 땅(담·생울타리·석축·난간), 건물 벽 = 막힘. 비공식 길은 그 선만 몸이 지나갈 틈(0.6~1 m)·발판을 만들고 나머지는 막음. oneway 는 뛰어내리기(a→b 만).",
                  sightline=dict(eye=RP(EYE3), target=RP(TGT3))),
        boundary=[RP(p) for p in Z.P], nodes=nodes, edges=[list(e) for e in edges],
        informal_edges=[[p["a"], p["b"], p["id"], "a→b" if p["oneway"] else "both"] for p in PATHS if p["src"] == "INF"],
        paths=[path_out(p) for p in PATHS],
        buildings=[dict(id=b["id"], src=b["src"], name=b["name"], poly=[RP(p) for p in b["poly"]], z0=R(b["z0"]), top=R(b["top"]), floors=b["floors"],
                        role=b["role"], play=bool(b["play"]), access=b.get("access"), **({"pad": b["pad"]} if b.get("pad") else {}),
                        **({"contact": b["contact"]} if b.get("contact") else {}),
                        **({"yards": [[[RP(p) for p in yp], R(yz)] for yp, yz in b["yards"]]} if b.get("yards") else {})) for b in BUILD],
        walls=walls, fills=fills, akichi=AKICHI, retaining=RET, approaches=APP, foundations=GR.foundations, drains=GR.drains, outfalls=GR.outfalls, guards=GR.guards, tunnels=GR.tunnels, climbs=GR.climbs, spots=spots,
        main_route=dict(waypoints=Z.MAIN_WAY, steps=[[u, v, e] for u, v, k, n, e in rep["main_path"]], length_m=rep["main_len"]),
        ends={f"{a}:{b}": v for (a, b), v in Z.ENDS.items()}, blocks=[dict(at=list(p), what=w) for p, w in Z.EXTRA_BLOCK],
        finish=FIN, checks=checks)
    import reasons            # 길이 꺾이는 이유물(큰 나무·사당·우물·바위·감나무) — 조성 땅 높이에 세움
    W_["features"] = reasons.place(W_, lambda x, y: GR.bil(x, y))
    # 뺀 방공호 자리의 큰 楠(2026-12-11, zone.SB_KUSU): 길 꺾임 이유물과 같은 표에(나무 스레드 glb 로 바꿔 낌)
    if getattr(Z, "SB_KUSU", None):
        kx, ky = Z.SB_KUSU
        W_["features"].append(dict(id="F_SB_kusu", type="big_tree", at=[R(kx), R(ky), R(float(GR.bil(kx, ky)))], r=0.7, h=14.0,
                                   why="옛 방공호 자리를 메운 집 사이 묵은 楠 — S9 돌계단 층계참 그늘", path="S9"))
    import clash
    W_["checks"]["clash"] = clash.check(W_)
    return W_

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "../../docs/design/v10/world_v10.json"
    W_ = build_all(); c = W_["checks"]
    json.dump(W_, open(out, "w"), ensure_ascii=False, separators=(",", ":"))
    print("wrote", out)
    for k in ("V", "E", "comps", "loops", "houses_play", "houses_back", "pockets_added", "inside_m2", "free_m2_before_fill", "cross_ok_overpass"):
        print(k, c[k])
    print("uncovered_ends", c["uncovered_ends"])
    print("route share", c["route_share_top"])
    print("detour", c["detour"])
    print("sightline blockers", c["sightline_blockers"][:12], "capped", len(c["sightline_capped"]), "dropped", c["sightline_dropped"])
    print("  special over cap", [x for x in c["sightline_capped"] if x[1] == "특별 건물 — 손으로 고칠 것"])
    print("CROSS conflicts", len(c["cross_conflicts"])); [print("  ", x) for x in c["cross_conflicts"]]
    print("BUILDING conflicts", len(c["building_conflicts"])); [print("  ", x) for x in c["building_conflicts"]]
    print("SLOPE flags", len(c["slope_flags"])); [print("  ", x) for x in c["slope_flags"]]
    print("under cover", c["under_cover"])
    I = c["informal"]
    print("INFORMAL cand", I["candidates"], "picked", I["picked"], "kept", I["kept"], "hideouts", I["hideouts"], "roofs", I["roof_walkable"])
    print("INF clear", I.get("house_clear"))
    print("  dropped(highway)", I["dropped_highway"])
    print("  ROJI kept", I["roji_kept"], "of", len(I["roji_gaps"]))
    for g in I["roji_gaps"]: print("    ", g["id"], g["lane"], g["x"], g["status"], "숨김(아래에서)", g.get("hidden"), "(위에서)", g.get("hidden_from_top"))
    print("  explorer share", I["explorer_share_top"])
    print("  explorer detour", I["explorer_detour"])
    for p in W_["paths"]:
        if p["src"] == "INF": print("  ", p["id"], p["on_a"], "→", p["on_b"] or p.get("reward"), p["how"], "cost", p["cost"], "offi", p["offi"], "share", p["share"], "oneway" if p["oneway"] else "")
    F = W_["finish"]["stats"]
    print("FINISH surface m", {k: v for k, v in F["surface_len"].items() if v})
    print("  rails m", {k: v for k, v in F["rail_len"].items() if v})
    print("  edges", F["edge_cls"], "transitions", F["transitions"], "node 3+ mats", F["node_mix_warn"], "joins", F["joins"])
    print("  CONFLICTS", F["conflicts"])
    print("  GAPS", F["gaps"])
    for k, v in W_["finish"]["conflicts"].items():
        for x in v[:20]: print("    ", k, x)
    from collections import Counter
    print("fills", Counter(f["kind"] for f in W_["fills"]), "walls", len(W_["walls"]))
    print("FIT", c["fit"])
    print("CLASH", c["clash"]["count"], c["clash"]["by"])
    print("FEATURES", len(W_["features"]), [(f["id"], f["type"], f["path"]) for f in W_["features"]])
    for sid, s in W_["spots"].items(): print(sid, s["cats"], "main" if s["main"] else "side", "main_uses", s["main_uses"])
