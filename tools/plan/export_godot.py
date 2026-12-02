"""설계도 → Godot 덩어리 마을 자료 (v9y~).
사용: python3 tools/plan/export_godot.py docs/design/plan v9y
출력: world/town9/data/town_<ver>.bin (float32 묶음) + town_<ver>.json (묶음 목록·재질)
- town_3d.py가 만드는 삼각형 자료(길 리본·물·고가·빈터·겹친 구조·덮개)를 그대로 쓰고,
  건물·겹친 구조는 여기서 다각형을 밀어올려 삼각형으로 바꿈. 지형은 1 m 격자 높이.
- Godot 쪽(world/town9/Town9.gd)은 묶음을 읽어 메시·충돌만 만듦 → 계획을 바꾸면 이 스크립트만 다시 돌리면 됨.
"""
import json, os, sys, runpy
import numpy as np

OUT, VER = sys.argv[1], sys.argv[2]
DST = sys.argv[3] if len(sys.argv) > 3 else "world/town9/data"
G = runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town_3d.py"), run_name="town3d_export") if False else None
_argv = sys.argv; sys.argv = ["town_3d.py", OUT, VER]
G = runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town_3d.py"))
sys.argv = _argv
DATA = G["DATA"]; T = np.load(f"{OUT}/terrain_{VER}.npz")
H, X0, Z0, RES = T["H"], float(T["X0"]), float(T["Z0"]), float(T["RES"])
k = int(round(1.0 / RES)); H1 = H[::k, ::k].astype(np.float32)   # 1 m 격자

# 높이가 정해진 길(계단·깎은 길·둑)을 1 m 지형에 새김 → 걷기 충돌은 지형이 맡고, 길 리본은 보이기만 함.
# (리본은 지형 위 0.25 m에 뜬 얇은 판이라 가장자리에 걸리고, 계단 높이와 지형이 최대 2.5 m 어긋나 있었음)
PLAN = json.load(open(f"{OUT}/plan_{VER}.json"))
_best = np.full(H1.shape, 1e9, np.float32); _hv = H1.copy(); carved = 0; RAISED = []; BAND = 1.5
def _dense(rd):   # 길 중심선 0.5 m 간격 점과 높이(높이 없는 길은 원 지형)
    q = np.array(rd["pts"], float); cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    s = np.linspace(0, cs[-1], max(2, int(cs[-1] / 0.5) + 1)); x, z = np.interp(s, cs, q[:, 0]), np.interp(s, cs, q[:, 1])
    h = np.interp(s, cs, rd["h"]) if rd.get("h") else np.array([H1[int(np.clip(round(zz - Z0), 0, H1.shape[0] - 1)), int(np.clip(round(xx - X0), 0, H1.shape[1] - 1))] for xx, zz in zip(x, z)])
    return x, z, h
_OTHER = []; _FIXED = []
for rd in PLAN["roads"]:
    if rd["kind"] in ("bridge", "fence", "underpass", "stairs") or len(rd["pts"]) < 2: continue   # 계단끼리는 서로 맞추지 않음
    x, z, h = _dense(rd); _OTHER.append(dict(id=rd, px=x, pz=z, ph=h, r=rd.get("w", 3.0) / 2, bb=(x.min(), x.max(), z.min(), z.max())))
for rd in PLAN["roads"]:
    if not rd.get("h") or rd["kind"] in ("bridge", "fence"): continue
    q = np.array(rd["pts"], float); seg = np.linalg.norm(np.diff(q, axis=0), axis=1); cs = np.r_[0, np.cumsum(seg)]
    if cs[-1] < 0.5: continue
    s = np.linspace(0, cs[-1], max(2, int(cs[-1] / 0.5) + 1))
    xs, zs, ys = np.interp(s, cs, q[:, 0]), np.interp(s, cs, q[:, 1]), np.interp(s, cs, rd["h"])
    if rd["kind"] == "stairs":   # 다른 길과 만나는 곳은 그 길 높이로 맞춤(깎은 계단이 골목을 끊지 않게)
        anc = [(c, h_) for c, h_ in zip(cs, rd["h"])]; hits = []
        for sv, x, z in zip(s, xs, zs):
            for o in _OTHER:
                if o["id"] is rd or not (o["bb"][0] - o["r"] <= x <= o["bb"][1] + o["r"] and o["bb"][2] - o["r"] <= z <= o["bb"][3] + o["r"]): continue
                dd = np.hypot(o["px"] - x, o["pz"] - z); k = int(np.argmin(dd))
                if dd[k] <= o["r"] and 0.0 < sv < cs[-1]: hits.append((sv, float(o["ph"][k])))
        if hits:
            hs = [hv for hv in hits if abs(hv[1] - np.interp(hv[0], cs, rd["h"])) > 0.5]
            if hs:
                anc = [a_ for a_ in anc if min(abs(a_[0] - hv[0]) for hv in hs) > 2.0] + hs
                anc.sort(); ys = np.interp(s, [a_[0] for a_ in anc], [a_[1] for a_ in anc]); _FIXED.append((rd["name"], len(hs)))
    r = rd.get("w", 3.0) / 2 + 0.6
    g = np.array([H1[int(np.clip(round(z - Z0), 0, H1.shape[0] - 1)), int(np.clip(round(x - X0), 0, H1.shape[1] - 1))] for x, z in zip(xs, zs)])
    hi = (ys - g) > 2.5          # 지형보다 2.5 m 넘게 뜬 구간(고가 계단 등)은 쌓지 않고 보이지 않는 밟는 판으로. 깎는 쪽은 깊어도 새김
    d = np.gradient(np.c_[xs, zs], axis=0); d /= (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9); nv = np.c_[-d[:, 1], d[:, 0]] * rd.get("w", 3.0) / 2
    for a in range(len(xs) - 1):
        if hi[a] or hi[a + 1]:
            L0, R0 = (xs[a] + nv[a, 0], ys[a], zs[a] + nv[a, 1]), (xs[a] - nv[a, 0], ys[a], zs[a] - nv[a, 1])
            L1, R1 = (xs[a + 1] + nv[a + 1, 0], ys[a + 1], zs[a + 1] + nv[a + 1, 1]), (xs[a + 1] - nv[a + 1, 0], ys[a + 1], zs[a + 1] - nv[a + 1, 1])
            for v in (L0, R0, L1, R0, R1, L1): RAISED.extend(v)
    for x, z, y, h_ in zip(xs, zs, ys, hi):
        if h_: continue
        i0, i1 = int(np.floor(x - X0 - r)), int(np.ceil(x - X0 + r)); j0, j1 = int(np.floor(z - Z0 - r)), int(np.ceil(z - Z0 + r))
        i0, j0 = max(i0, 0), max(j0, 0); i1, j1 = min(i1, H1.shape[1] - 1), min(j1, H1.shape[0] - 1)
        if i1 < i0 or j1 < j0: continue
        I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1))
        dd = np.hypot(X0 + I - x, Z0 + J - z); m = (dd <= r + BAND) & (dd - r < _best[J, I])
        _best[J[m], I[m]] = dd[m] - r; _hv[J[m], I[m]] = y
# 층층 비탈 구역(개울 옆 비탈~학교 언덕 아래): 길 옆을 짧게 끊고 석축을 세워 단이 보이게
TERR = (-45.0, 75.0, 30.0, 125.0)   # x0, x1, z0, z1
_I, _J = np.meshgrid(np.arange(H1.shape[1]), np.arange(H1.shape[0]))
_inT = (X0 + _I >= TERR[0]) & (X0 + _I <= TERR[1]) & (Z0 + _J >= TERR[2]) & (Z0 + _J <= TERR[3])
_BANDM = np.where(_inT, 0.6, BAND)
_m = _best < 1e9
_w = np.clip(1.0 - _best[_m] / _BANDM[_m], 0.0, 1.0)          # 길 폭 안은 1, 바깥 BAND m 동안 원래 지형으로 이어짐
_new = H1[_m] + _w * (_hv[_m] - H1[_m]); carved = int(np.sum(np.abs(_new - H1[_m]) > 0.3)); H1[_m] = _new
def _hg1(x, z): return float(H1[int(np.clip(round(z - Z0), 0, H1.shape[0] - 1)), int(np.clip(round(x - X0), 0, H1.shape[1] - 1))])
WALLS = []; _wl = 0
_ALL = []
for rd in PLAN["roads"]:
    if rd["kind"] in ("bridge", "fence", "underpass", "levee") or len(rd["pts"]) < 2: continue
    x, z, h = _dense(rd)
    if not rd.get("h"): h = np.array([_hg1(a, b) for a, b in zip(x, z)])
    _ALL.append(dict(id=rd, px=x, pz=z, ph=h, r=rd.get("w", 3.0) / 2))
for o in _ALL:
    x, z, y = o["px"], o["pz"], o["ph"]
    if not np.any((x >= TERR[0]) & (x <= TERR[1]) & (z >= TERR[2]) & (z <= TERR[3])): continue
    d = np.gradient(np.c_[x, z], axis=0); d /= (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9); nrm = np.c_[-d[:, 1], d[:, 0]]
    for side in (1.0, -1.0):
        e0 = o["r"] + 0.6; K = list(range(0, len(x) - 2, 2)); ok = []; lo = []; hi_ = []
        for a in K:   # 1 m 토막마다: 바깥 땅과 1 m 넘게 차이 나고, 다른 길 통로가 아니면 석축 후보
            b_ = a + 2; xm, zm = (x[a] + x[b_]) / 2, (z[a] + z[b_]) / 2; n = nrm[a] * side; ym = (y[a] + y[b_]) / 2
            go = _hg1(xm + n[0] * (e0 + 1.6), zm + n[1] * (e0 + 1.6)); dy = go - ym
            wx, wz = xm + n[0] * (e0 + 0.2), zm + n[1] * (e0 + 0.2)
            good = (TERR[0] <= xm <= TERR[1] and TERR[2] <= zm <= TERR[3]) and abs(dy) >= 1.0 and not any(
                q is not o and np.min(np.hypot(q["px"] - wx, q["pz"] - wz)) < q["r"] + 0.9 for q in _ALL
                if np.min(np.abs(q["px"] - wx)) < q["r"] + 1 and np.min(np.abs(q["pz"] - wz)) < q["r"] + 1)
            ok.append(good); lo.append(min(go, ym) - 0.6); hi_.append(ym + 0.85 if dy < 0 else go + 0.15)
        ok = np.array(ok, bool)
        for i in range(1, len(ok) - 2):   # 2 m 이하 빈틈 메움
            if not ok[i] and ok[i - 1] and (ok[i + 1] or ok[i + 2]): ok[i] = True
        hi_ = np.array(hi_); lo = np.array(lo); i = 0
        while i < len(ok):
            if not ok[i]: i += 1; continue
            j = i
            while j + 1 < len(ok) and ok[j + 1]: j += 1
            if j - i + 1 >= 4:   # 4 m 넘는 줄만
                top = np.convolve(np.pad(hi_[i:j + 1], 2, mode="edge"), np.ones(5) / 5, mode="valid")   # 윗선 고르게
                top = np.round(top / 0.3) * 0.3                                                          # 단 높이는 30 cm 단위로
                for t in range(i, j + 1):
                    a = K[t]; b_ = a + 2; n0, n1 = nrm[a] * side, nrm[min(b_, len(x) - 1)] * side
                    P = [(x[a] + n0[0] * e0, z[a] + n0[1] * e0), (x[b_] + n1[0] * e0, z[b_] + n1[1] * e0),
                         (x[b_] + n1[0] * (e0 + 0.45), z[b_] + n1[1] * (e0 + 0.45)), (x[a] + n0[0] * (e0 + 0.45), z[a] + n0[1] * (e0 + 0.45))]
                    y0 = float(min(lo[max(t - 1, i):t + 2])); WALLS.append((P, y0, float(top[t - i]) - y0)); _wl += 1
            i = j + 1
print(f"석축(층층 비탈 구역): {_wl} m")
print(f"계단-길 만남 높이 맞춤: {len(_FIXED)}개 계단"); print(f"길 새김: 칸 {int(_m.sum())}, 0.3 m 넘게 바뀐 칸 {carved}")

def ear(poly):   # 단순 다각형 귀 자르기 → 삼각형 색인
    P = [tuple(p) for p in poly]
    if len(P) > 3 and np.allclose(P[0], P[-1]): P = P[:-1]
    area = sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))
    idx = list(range(len(P)));  ccw = area > 0; out = []
    def cross(o, a, b): return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    def inside(p, a, b, c):
        d1, d2, d3 = cross(a, b, p), cross(b, c, p), cross(c, a, p)
        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
    guard = 0
    while len(idx) > 3 and guard < 1000:
        guard += 1
        for i in range(len(idx)):
            a, b, c = idx[i - 1], idx[i], idx[(i + 1) % len(idx)]
            cr = cross(P[a], P[b], P[c])
            if (cr > 0) != ccw or abs(cr) < 1e-9: continue
            if any(inside(P[j], P[a], P[b], P[c]) for j in idx if j not in (a, b, c)): continue
            out.append((a, b, c)); idx.pop(i); break
        else: break
    if len(idx) == 3: out.append(tuple(idx))
    return P, out

def prism(arr, poly, y0, h):
    P, tris = ear(poly); y1 = y0 + h; n = len(P)
    for i in range(n):
        (xa, za), (xb, zb) = P[i], P[(i + 1) % n]
        for v in ((xa, y0, za), (xb, y0, zb), (xb, y1, zb), (xa, y0, za), (xb, y1, zb), (xa, y1, za)): arr += v
    for a, b, c in tris:
        for j in (a, b, c): arr += (P[j][0], y1, P[j][1])
        for j in (a, c, b): arr += (P[j][0], y0, P[j][1])

ERA = {"edo": 0x6e5a45, "meiji": 0x7d6a52, "taisho": 0x8c7d6b, "s25": 0x9a9184, "s30": 0xa59c8e, "s35": 0xb0a898, "s40": 0xbab4a6,
       "s45": 0xc4bfb3, "s50": 0xcdc9be, "s55": 0xd5d2c8, "s60": 0xdcdad2, "h": 0xe4e2dc}
blocks = {}   # name → dict(arr, color, collide, alpha, double)
def blk(name, color, collide=True, alpha=1.0, double=True):
    return blocks.setdefault(name, dict(arr=[], color=color, collide=collide, alpha=alpha, double=double))
for b in DATA["B"]:
    col = 0xf1efe8 if b["k"].startswith(("school", "gym", "corridor")) else ERA.get(b["e"], 0xbbbbbb)
    prism(blk("bld_" + (b["e"] if col != 0xf1efe8 else "school"), col)["arr"], b["p"], b["y"], b["h"])
for kd, arr in DATA["LY"].items():
    nocol = kd in ("arcade", "canopy", "overhang", "eave", "over", "deck", "cpost", "post", "awning", "shelter")   # 기둥도 덩어리 단계에선 통과   # 머리 위 구조는 충돌 없이(머리 걸림 방지)
    for L in arr:
        if L["h"] > 0.01: prism(blk("ly_" + kd, DATA["LC"].get(kd, 0x999999), collide=not nocol)["arr"], L["p"], L["y"], L["h"])
for col, arr in DATA["R"].items():   # 다리만 밟는 판, 나머지 길은 새긴 지형 위 그림
    blk("road_" + col.lstrip("#"), int(col.lstrip("#"), 16), collide=col.lower() in ("#8f8a80",))["arr"].extend(arr)
for P, y0, hh in WALLS: prism(blk("seokchuk", 0x8d877b)["arr"], P, y0, hh)
blk("walk_raised", 0x000000, alpha=0.0)["arr"].extend(RAISED)   # 투명, 충돌만
blk("water", 0x4f86a8, collide=False, alpha=0.85)["arr"].extend(DATA["W"])
blk("water_wall", 0xa9a59a)["arr"].extend(DATA["WL"])
blk("hw", 0xb4b2ad)["arr"].extend(DATA["HW"])
blk("hw_wall", 0x9fb3b8, alpha=0.75)["arr"].extend(DATA["HWW"])
for kd, arr in DATA["FL"].items(): blk("fill_" + kd, DATA["FC"][kd], collide=False)["arr"].extend(arr)
blk("fence", 0x6f7a72, alpha=0.45)["arr"].extend(DATA["FN"])

os.makedirs(DST, exist_ok=True)
buf = bytearray(); index = []
def put(name, a, **meta):
    a = np.asarray(a, np.float32).ravel(); index.append(dict(name=name, off=len(buf), n=int(a.size), **meta)); buf.extend(a.tobytes())
put("terrain", H1, x0=X0, z0=Z0, nx=int(H1.shape[1]), nz=int(H1.shape[0]), step=1.0)
for name, b in blocks.items():
    if b["arr"]: put(name, b["arr"], color="#%06x" % b["color"], collide=b["collide"], alpha=b["alpha"], double=b["double"])
routes = [dict(key=r["key"], pts=r["pts"]) for r in G["RT"]]
open(f"{DST}/town_{VER}.bin", "wb").write(buf)
json.dump(dict(ver=VER, blocks=index, routes=routes, spawn=routes[0]["pts"][0] if routes else [0, 0, 0]), open(f"{DST}/town_{VER}.json", "w"), ensure_ascii=False)
print(f"saved {DST}/town_{VER}.bin {len(buf) / 1e6:.1f} MB, blocks {len(index)}, tris {sum(i['n'] for i in index[1:]) // 9}")
