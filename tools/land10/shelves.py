"""집 다시 앉히기 스케치(사용자 12-12 13:58 "집 자리는 과감하게 바뀌어도 됨").
바탕 = land.py LAND_DUMP_BASE(길·건물·큰 판·자리 잡기만 놓은 땅) + access.json 의 길 선.
1) 앞줄: 골목 양옆으로 집을 등고선 따라 줄지어(폭·깊이·물림은 정해진 순서로 돌려 씀 — 같은 모양 반복 피함),
   두세 채마다 1.6 m 틈(같이 쓰는 계단 자리)을 남김.
2) 뒷줄: 앞줄 뒤에 땅이 넉넉하고 높이가 1 m 넘게 다르면 한 단 더. 뒷줄은 단 위 통로(폭 1 m) 를 보고,
   통로는 앞줄 틈의 같이 쓰는 계단으로 골목에 이어짐.
3) 고리: 단 위 통로 끝이 8 m 안 다른 길(계단·골목·다른 통로)에 닿으면 이어 붙임(사용자 13:56 "좋네").
결과 plan.json(houses[id,poly,z,row], paths[id,kind,w,pts]) → LAND_PLAN=plan.json python3 land.py … 로 땅을 지음.
python3 shelves.py /tmp/shelf_base.npz /tmp/landA/access.json /tmp/shelf/plan.json"""
import sys, json, math, os, collections
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union, nearest_points
from scipy import ndimage

base, accf, out = sys.argv[1:4]
B = np.load(base); A = json.load(open(accf))
S = float(B["S"]); x0, y0 = float(B["x0"]), float(B["y0"])
H, Hn = B["H"], B["Hn"]
occ = B["lab"] == 1                                              # 평평하게 놓인 것(길·건물·큰 판 윗면)만 막음 — 비탈면 띠는 집 단이 대신함
bx0, bx1, by0, by1 = A["box"]
_lab, _n = ndimage.label(occ)                                     # 가는 자국(작은 조각: 자리 잡기 선 등)은 무시
_sz = ndimage.sum(np.ones_like(_lab), _lab, index=np.arange(1, _n + 1))
occ = np.isin(_lab, 1 + np.nonzero(_sz >= 40)[0])
free = ~ndimage.binary_dilation(occ, iterations=1)
free_raw = ~occ                                                    # 길·계단은 골목 띠에 바로 붙어도 됨
TREES = [(159.93, 131.14), (172.93, 150.67), (193.86, 160.18)]   # 큰 나무 뿌리(F03·F05·F06) 둘레 3 m 비움
def cells(poly):
    P = Polygon(poly); a, b, c, d = P.bounds
    j0, j1 = int((a - x0) / S), int(math.ceil((c - x0) / S)); i0, i1 = int((b - y0) / S), int(math.ceil((d - y0) / S))
    from matplotlib.path import Path
    gx, gy = np.meshgrid(x0 + np.arange(j0, j1 + 1) * S, y0 + np.arange(i0, i1 + 1) * S)
    m = Path(np.asarray(P.exterior.coords)).contains_points(np.stack([gx.ravel(), gy.ravel()], 1)).reshape(gx.shape)
    return np.arange(i0, i1 + 1)[:, None].repeat(gx.shape[1], 1)[m], np.arange(j0, j1 + 1)[None, :].repeat(gx.shape[0], 0)[m]
def ok_ground(poly, margin=0.0, raw=False):
    P = Polygon(poly)
    a, b, c, d = P.bounds
    if a < bx0 + 1 or c > bx1 - 1 or b < by0 + 1 or d > by1 - 1: return False
    if any(P.distance(Point(t)) < 3.0 for t in TREES): return False
    i, j = cells(P.buffer(margin).exterior.coords if margin else poly)
    if len(i) == 0: return False
    return bool((free_raw if raw else free)[i, j].mean() >= (0.97 if raw else 1.0))
def hn(p):
    j, i = (p[0] - x0) / S, (p[1] - y0) / S
    return float(ndimage.map_coordinates(Hn, [[i], [j]], order=1)[0])

def resample(P, step=0.5):
    P = np.asarray(P, float)
    P = np.asarray(P, float); seg = np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1); s = np.r_[0, np.cumsum(seg)]
    t = np.arange(0, s[-1], step)
    return np.stack([np.interp(t, s, P[:, k]) for k in range(3)], 1), s[-1]

W = [7.5, 6.3, 8.4, 5.7, 9.0, 6.9, 7.8, 6.0]      # 집 폭(골목 따라)
Dp = [8.0, 7.0, 9.0, 7.5, 8.5, 6.5]               # 깊이
SB = [1.3, 1.6, 1.2, 1.9, 1.4]                    # 단 위 통로(0.9 m)가 들어갈 만큼                    # 골목에서 물림(문 앞 판·화분 자리)
GAP = [0.7, 1.0, 0.6, 1.4, 0.8]                   # 이웃 집 사이
houses, paths, placed = [], [], []
slots = []                                        # 같이 쓰는 계단 자리(앞줄 틈): (lane id, side, 점, 방향, 골목 반폭, z)
k = 0
lanes = [p for p in A["paths"] if p["kind"] != "stair" and p["w"] >= 0.9]
LANES = [(q["id"], LineString(np.asarray(q["line"])[:, :2]), q["w"]) for q in A["paths"]]
# 띠 가운데 긴 좁은 골목(사용자 14:25 "좁은 길이 긴 게 없음"): 나란한 두 큰 골목 사이 띠(11~24 m) 한가운데,
# 폭 0.9~1.4 m(토막마다 다르게), 높이는 자연 땅 따라 부드럽게, 양 끝은 계단으로 큰 골목에. 집은 이 골목부터 앉힘.
ALLEYS = []
if not os.environ.get("NO_ALLEY"):
    mains = [p for p in lanes if p["w"] >= 1.5]
    for p in mains:
        R, Lt = resample(p["line"], 1.0)
        for side in (+1, -1):
            pts, cur = [], []
            for i in range(1, len(R) - 1):
                t = R[i + 1, :2] - R[i - 1, :2]; t /= np.linalg.norm(t); n = side * np.array([-t[1], t[0]])
                far, other = None, None
                for qq in np.arange(2.0, 26, 0.5):
                    pt = Point(R[i, :2] + n * qq)
                    hit = [(pid_, w_) for pid_, ls, w_ in LANES if pid_ != p["id"] and ls.distance(pt) < w_ / 2 + 0.2]
                    if hit: far, other = qq, hit[0]; break
                ok = far is not None and 11 <= far <= 24 and next(q for q in A["paths"] if q["id"] == other[0])["kind"] != "stair" and other[1] >= 1.5
                if ok:
                    m = R[i, :2] + n * far / 2
                    jj, ii = (m[0] - x0) / S, (m[1] - y0) / S
                    if not (bx0 + 1 < m[0] < bx1 - 1 and by0 + 1 < m[1] < by1 - 1) or not free[int(round(ii)), int(round(jj))]: ok = False
                if ok and (not cur or np.linalg.norm(m - cur[-1]) < 3.5): cur.append(m)
                else:
                    if len(cur) >= 14: pts.append(cur)
                    cur = [m] if ok else []
            if len(cur) >= 14: pts.append(cur)
            for seg in pts:
                seg = np.asarray(seg)
                # 이미 다른 큰 골목 쪽에서 만든 같은 띠 골목과 겹치면 건너뜀
                if any(LineString(seg).hausdorff_distance(LineString(np.asarray(al["line"])[:, :2])) < 4 for al in ALLEYS): continue
                z = np.array([hn(q) for q in seg]); z = ndimage.uniform_filter1d(z, 5, mode="nearest")
                k_ = len(ALLEYS)
                ALLEYS.append(dict(id=f"A{k_:02d}", kind="lane", w=[1.1, 0.9, 1.3, 1.0][k_ % 4], line=np.c_[seg, z].round(2).tolist(), note="띠 가운데 좁은 골목"))
    for al in ALLEYS:
        Lb = LineString(np.asarray(al["line"])[:, :2]).buffer(al["w"] / 2 + 0.15, cap_style=2)
        i_, j_ = cells(np.asarray(Lb.exterior.coords)[:-1]); occ[i_, j_] = True
    free = ~ndimage.binary_dilation(occ, iterations=1); free_raw = ~occ
    lanes = ALLEYS + lanes
    LANES += [(al["id"], LineString(np.asarray(al["line"])[:, :2]), al["w"]) for al in ALLEYS]
for p in lanes:
    R, Ltot = resample(p["line"])
    if len(R) < 4: continue
    hw = p["w"] / 2 + 0.15
    for side in (+1, -1):
        s, run = 1.0, 0
        while s < Ltot - 5:
            w0, d0, sb = W[k % len(W)], Dp[k % len(Dp)], SB[k % len(SB)]
            hit = None
            # 반대편 골목까지 거리의 절반까지만 깊게(두 골목 사이 띠를 앞뒤로 나눠 씀 → 등 맞댄 두 줄 + 그 사이 긴 옹벽)
            i0_, i1_ = int(s / 0.5), min(int((s + w0) / 0.5), len(R) - 1)
            m_ = (R[i0_, :2] + R[i1_, :2]) / 2; t_ = R[i1_, :2] - R[i0_, :2]; t_ = t_ / (np.linalg.norm(t_) + 1e-9); n_ = side * np.array([-t_[1], t_[0]])
            far = 40.0
            for qq in np.arange(hw + 1, 40, 0.5):
                pt = Point(m_ + n_ * qq)
                if any(ls.distance(pt) < w_ / 2 + 0.3 for pid_, ls, w_ in LANES if pid_ != p["id"]): far = qq; break
            dmax = (far - hw) / 2 - sb - 0.35
            if dmax < 4.5: dmax = far - hw - sb - 1.5            # 띠가 좁으면 한 줄만(먼저 온 골목이 띠 전체를, 뒤는 옹벽)
            if dmax < 3.6: s += 0.5; continue
            d0 = min(d0, dmax)
            for w, d in ((w0, d0), (w0, max(4.0, d0 - 1.5)), (max(5.0, w0 - 1.5), max(5.5, d0 - 1.5)), (5.0, min(4.0, d0)), (4.5, min(3.6, d0))):   # 땅이 좁으면 작은 집
                i0, i1 = int(s / 0.5), min(int((s + w) / 0.5), len(R) - 1)
                a, b = R[i0], R[i1]
                t = b[:2] - a[:2]; L = np.linalg.norm(t)
                if L < w * 0.8: break
                im = (i0 + i1) // 2; u1 = R[im, :2] - a[:2]; u2 = b[:2] - R[im, :2]
                if np.degrees(np.arccos(np.clip(u1 @ u2 / (np.linalg.norm(u1) * np.linalg.norm(u2) + 1e-9), -1, 1))) > 15: continue   # 골목 꺾이는 곳은 비움(모퉁이 = 계단·빈터 자리)
                t /= L; n = side * np.array([-t[1], t[0]])
                q0, q1 = hw + sb, hw + sb + d
                poly = [a[:2] + n * q0, b[:2] + n * q0, b[:2] + n * q1, a[:2] + n * q1]
                Pp = Polygon(poly)
                if ok_ground(poly) and all(Pp.distance(o) >= 0.55 for o in placed): hit = True; break
            if hit:
                zl = float(R[i0:i1 + 1, 2].mean()); dzn = hn(Pp.centroid.coords[0]) - zl
                z = zl if abs(dzn) <= 1.2 else zl + float(np.clip(round(dzn * 0.6 / 0.15) * 0.15, -2.4, 2.4))
                hid = f"N{len(houses):03d}"
                houses.append(dict(id=hid, poly=[list(map(float, v)) for v in poly], z=round(z, 2), row=1, lane=p["id"], side=side,
                                   back=[list(map(float, a[:2] + n * q1)), list(map(float, b[:2] + n * q1))], s=(s, s + w), zl=zl, sb=sb, hw=hw))
                placed.append(Pp); k += 1; run += 1
                g = GAP[k % len(GAP)]
                if run >= 2 + (k % 2):                     # 두세 채마다 계단 틈
                    g = max(g, 1.8); run = 0
                    m_ = min(int((s + w + g / 2) / 0.5), len(R) - 1)
                    slots.append(dict(lane=p["id"], side=side, p=R[m_, :2].copy(), n=n.copy(), hw=hw, z=float(R[m_, 2]), s=s + w + g / 2))
                s += w + g
            else:
                s += 0.5
for al in ALLEYS:                                                  # 골목 양 끝 → 가장 가까운 큰 골목으로 계단(또는 평평)
    paths.append(dict(id=al["id"], kind="lane", w=al["w"], pts=al["line"], note=al["note"]))
    C = np.asarray(al["line"])
    for e, tag in ((C[0], "a"), (C[-1], "b")):
        best = None
        for pid_, ls, w_ in LANES:
            if pid_ == al["id"] or pid_.startswith("A"): continue
            dd = ls.distance(Point(e[:2]))
            if dd < 12 and (best is None or dd < best[0]): best = (dd, pid_, ls)
        if best is None: continue
        q = np.asarray(nearest_points(best[2], Point(e[:2]))[0].coords[0])
        arr = np.asarray(next(x for x in A["paths"] if x["id"] == best[1])["line"])
        sj = best[2].project(Point(q)); ss = np.r_[0, np.cumsum(np.linalg.norm(np.diff(arr[:, :2], axis=0), axis=1))]
        zq = float(np.interp(sj, ss, arr[:, 2]))
        ln = LineString([e[:2], q])
        if any(ln.buffer(0.4).intersects(o.buffer(-0.05)) for o in placed): continue
        paths.append(dict(id=f"{al['id']}{tag}", kind="stair" if abs(zq - e[2]) > 0.4 else "lane", w=al["w"], pts=[[*e[:2], float(e[2])], [*q, zq]], note=f"골목 끝 → {best[1]}"))
# 앞줄 단 묶기: 골목보다 높거나 낮게 앉은 이웃 집들(같은 쪽·연달아·높이 0.9 m 안) → 한 단 + 골목 따라 단 위 통로 + 끝에 같이 쓰는 계단
def lane_at(pid, sv, off):
    p = next(q for q in lanes if q["id"] == pid); R, Lt = resample(p["line"])
    i = int(np.clip(sv / 0.5, 0, len(R) - 2)); t = R[i + 1, :2] - R[i, :2]; t /= np.linalg.norm(t)
    return R[i, :2], R[i, 2], t, Lt
fgroups = []
by = collections.defaultdict(list)
for h in houses: by[(h["lane"], h["side"])].append(h)
for key, hs in by.items():
    hs.sort(key=lambda h: h["s"][0]); cur = []
    for h in hs + [None]:
        up = h is not None and abs(h["z"] - h["zl"]) > 0.45
        if up and cur and h["s"][0] - cur[-1]["s"][1] <= 6.0 and np.sign(h["z"] - h["zl"]) == np.sign(cur[-1]["z"] - cur[-1]["zl"]) and abs(h["z"] - np.median([c["z"] for c in cur])) <= 0.9:
            cur.append(h); continue
        if len(cur) >= 2: fgroups.append((key, cur))
        cur = [h] if up else []
nshelf_st, nshelf_loop, shelf_m = 0, 0, 0.0
for gi, ((pid, side), mem) in enumerate(fgroups):
    gz = round(float(np.median([m["z"] for m in mem])) / 0.15) * 0.15
    off = mem[0]["hw"] + 0.65
    s0, s1 = mem[0]["s"][0], mem[-1]["s"][1]
    pts = []
    for sv in np.arange(s0, s1 + 0.01, 1.0):
        c, zc, t, Lt = lane_at(pid, sv, off); n = side * np.array([-t[1], t[0]]); pts.append(c + n * off)
    wl = LineString(pts)
    if not ok_ground(np.asarray(wl.buffer(0.45, cap_style=2).exterior.coords)[:-1], raw=True): continue
    ends = []
    for sv0, dirn in ((s0, -1), (s1, +1)):                      # 단 양 끝에서 골목 따라 내려가는(올라가는) 계단
        c, zc, t, Lt = lane_at(pid, sv0, off)
        run = float(np.clip(abs(gz - zc) / 0.55, 1.5, 6.0))
        c2, zc2, t2, _ = lane_at(pid, sv0 + dirn * run, off)
        n = side * np.array([-t[1], t[0]]); n2 = side * np.array([-t2[1], t2[0]])
        st = LineString([c2 + n2 * off, c + n * off])
        if not (0 <= sv0 + dirn * run <= Lt): continue
        if not ok_ground(np.asarray(st.buffer(0.45, cap_style=2).exterior.coords)[:-1], raw=True): continue
        if any(st.buffer(0.45).intersects(o.buffer(-0.05)) for o in placed): continue
        ends.append(dict(pts=[[*(c2 + n2 * off), zc2], [*(c + n * off), gz]]))
    if not ends: continue
    for m in mem: m["z"] = gz; m["shelf"] = f"F{gi:02d}"
    paths.append(dict(id=f"F{gi:02d}", kind="lane", w=0.9, pts=[[*p_, gz] for p_ in pts], note=f"단 위 통로({len(mem)}채)"))
    shelf_m += wl.length
    for j, e in enumerate(ends):
        paths.append(dict(id=f"F{gi:02d}s{j}", kind="stair", w=0.9, pts=e["pts"], note="같이 쓰는 계단"))
    nshelf_st += len(ends); nshelf_loop += len(ends) >= 2
import collections as _c
# 뒷줄: 앞줄 집 뒤, 같은 골목·같은 쪽 → 단 위 통로 + 같이 쓰는 계단
rows2 = []
front = [h for h in houses if h["row"] == 1]
for h in front:
    p = next(q for q in lanes if q["id"] == h["lane"])
    R, Ltot = resample(p["line"]); s0, s1 = h["s"]
    i0, i1 = int(s0 / 0.5), min(int(s1 / 0.5), len(R) - 1)
    a, b = R[i0], R[i1]; t = b[:2] - a[:2]; t /= np.linalg.norm(t); n = h["side"] * np.array([-t[1], t[0]])
    hw = p["w"] / 2 + 0.15
    off = np.linalg.norm(np.asarray(h["back"][0]) - a[:2])   # 앞줄 뒷변까지
    q0, q1 = off + 1.6, off + 1.6 + Dp[(k + 3) % len(Dp)]      # 통로 1 m + 여유 0.6
    poly = [a[:2] + n * q0, b[:2] + n * q0, b[:2] + n * q1, a[:2] + n * q1]
    Pp = Polygon(poly)
    if not ok_ground(poly) or any(Pp.distance(o) < 0.55 for o in placed): continue
    zb = hn(Pp.centroid.coords[0])
    if abs(zb - h["z"]) < 1.0: continue
    zb = h["z"] + round((zb - h["z"]) * 0.7 / 0.15) * 0.15
    walk = LineString([a[:2] + n * (off + 0.8), b[:2] + n * (off + 0.8)])
    if not ok_ground(np.asarray(walk.buffer(0.5, cap_style=2).exterior.coords)[:-1]) : continue
    hid = f"N{len(houses):03d}"
    houses.append(dict(id=hid, poly=[list(map(float, v)) for v in poly], z=round(zb, 2), row=2, lane=h["lane"], side=h["side"], s=h["s"], front=h["id"]))
    placed.append(Pp); k += 1
    rows2.append(dict(id=hid, lane=h["lane"], side=h["side"], z=round(zb, 2), walk=walk, off=off + 0.8, t=t, n=n))
# 같은 골목·같은 쪽·비슷한 높이(±0.45) 뒷줄끼리 통로 한 줄로 묶음
groups = []
for r in rows2:
    for g in groups:
        if g["lane"] == r["lane"] and g["side"] == r["side"] and abs(g["z"] - r["z"]) <= 0.45 and g["line"].distance(r["walk"]) < 3.0:
            g["line"] = LineString([*g["line"].coords, *r["walk"].coords]); g["mem"].append(r["id"]); break
    else:
        groups.append(dict(lane=r["lane"], side=r["side"], z=r["z"], line=r["walk"], mem=[r["id"]], n=r["n"], off=r["off"]))
allpaths = [(q["id"], LineString(np.asarray(q["line"])[:, :2]), np.asarray(q["line"])) for q in A["paths"]]
nloop, nstair, deadend = 0, 0, 0
for gi, g in enumerate(groups):
    C = np.asarray(g["line"].coords); u = C[-1] - C[0]; u /= np.linalg.norm(u)
    proj = (C - C[0]) @ u; e0, e1 = C[0] + u * proj.min(), C[0] + u * proj.max()
    wid = f"W{gi:02d}"
    paths.append(dict(id=wid, kind="lane", w=1.0, pts=[[*e0, g["z"]], [*e1, g["z"]]], note=f"단 위 통로({len(g['mem'])}채)"))
    # 같이 쓰는 계단: 이 통로 범위 안 앞줄 틈
    cand = [sl for sl in slots if sl["lane"] == g["lane"] and sl["side"] == g["side"]]
    best, bd = None, 9e9
    for sl in cand:
        tpt = sl["p"] + sl["n"] * g["off"]
        dd = LineString([e0, e1]).distance(Point(tpt))
        if dd < bd: best, bd = sl, dd
    exits = 0
    if best is not None and bd < 2.0:
        lo = best["p"] + best["n"] * best["hw"]; hi = best["p"] + best["n"] * g["off"]
        ln = LineString([lo, hi])
        if ok_ground(np.asarray(ln.buffer(0.55, cap_style=2).exterior.coords)[:-1]):
            paths.append(dict(id=f"{wid}s", kind="stair", w=1.1, pts=[[*lo, best["z"]], [*hi, g["z"]]], note="같이 쓰는 계단"))
            exits += 1; nstair += 1
    # 고리: 통로 양 끝에서 8 m 안 다른 길
    for e in (e0, e1):
        bestq, bdq = None, 8.0
        for pid, ls, arr in allpaths + [(q["id"], LineString(np.asarray(q["pts"])[:, :2]), np.asarray(q["pts"])) for q in paths if q["id"].startswith("W") and q["id"] != wid and q["kind"] == "lane"]:
            if pid == g["lane"]: continue
            dd = ls.distance(Point(e))
            if dd < bdq:
                bestq, bdq = (pid, ls, arr), dd
        if bestq is None or bdq < 0.3: continue
        pid, ls, arr = bestq
        qn = np.asarray(nearest_points(ls, Point(e))[0].coords[0])
        sj = ls.project(Point(qn)); ss = np.r_[0, np.cumsum(np.linalg.norm(np.diff(arr[:, :2], axis=0), axis=1))]
        zq = float(np.interp(sj, ss, arr[:, 2]))
        ln = LineString([e, qn])
        if not ok_ground(np.asarray(ln.buffer(0.45, cap_style=2).exterior.coords)[:-1], 0): continue
        dz = abs(zq - g["z"])
        if dz / max(ln.length, 0.1) > 0.9: continue
        paths.append(dict(id=f"{wid}{'a' if e is e0 else 'b'}", kind="stair" if dz > 0.4 else "lane", w=0.9,
                          pts=[[*e, g["z"]], [*qn, zq]], note=f"고리 → {pid}"))
        exits += 1; nloop += 1
    if exits == 0: deadend += 1
    g["exits"] = exits
# 통로 못 받은 뒷줄 집은 뺌(닿을 길 없음)
reach = {m for g in groups if g["exits"] > 0 for m in g["mem"]}
houses = [h for h in houses if h["row"] == 1 or h["id"] in reach]
keepW = {f"W{gi:02d}" for gi, g in enumerate(groups) if g["exits"] > 0}
paths = [q for q in paths if not q["id"].startswith("W") or q["id"][:3] in keepW]
for h in houses:
    for k_ in ("back", "s", "zl", "sb", "hw"): h.pop(k_, None)
os.makedirs(os.path.dirname(out), exist_ok=True)
json.dump(dict(houses=houses, paths=paths), open(out, "w"), ensure_ascii=False, indent=0)
st = dict(단_묶음=len([g for g in fgroups if g[1][0].get('shelf')]), 단_묶음_집=sum(1 for h in houses if h.get('shelf')), 단_위_통로_m=round(shelf_m, 1), 단_계단=nshelf_st, 양끝_계단_고리=nshelf_loop, 집=len(houses), 앞줄=sum(h["row"] == 1 for h in houses), 뒷줄=sum(h["row"] == 2 for h in houses),
          단_위_통로=len(keepW), 같이_쓰는_계단=nstair, 고리_이음=nloop, 버린_막힌_통로=deadend)
print(json.dumps(st, ensure_ascii=False))
