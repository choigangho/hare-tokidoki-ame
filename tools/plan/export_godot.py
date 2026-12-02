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
os.environ["TOWN_NO_STAIR_RIB"] = "1"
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
# 손 배치 장면(docs/design/plan/hand_<VER>.json): 단을 평평하게 깎고, 계단은 비탈로 새긴 뒤 아래에서 석축·난간·디딤돌·다리를 세움
from matplotlib.path import Path as _Path
HAND = json.load(open(f"{OUT}/hand_{VER}.json")) if os.path.exists(f"{OUT}/hand_{VER}.json") else None
HSTONE, HRAIL, HSTEP, HDECK, HWATER, HDOOR = [], [], [], [], [], []
HPROP = {}; LIGHTS = []   # 숨은 방 소품(색 이름 → 상자들), 불빛
PCOL = {"wood": 0x7a5a3c, "wood_dark": 0x4e3a2a, "pale": 0xd8cfbd, "cloth": 0x8a4b45}
def _seg_pts(P, step):   # 꺾은선 → 일정 간격 점, 접선
    P = np.array(P, float); cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    s = np.linspace(0, cs[-1], max(2, int(cs[-1] / step) + 1)); return s, cs, np.interp(s, cs, P[:, 0]), np.interp(s, cs, P[:, 1])
def _corr(x, z, items, pad):   # (x,z)가 계단·다리 통로 안인가
    for it in items:
        s, cs, px, pz = _seg_pts(it["p"], 0.25)
        if np.min(np.hypot(px - x, pz - z)) < it["w"] / 2 + pad: return True
    return False
if HAND:
    _I, _J = np.meshgrid(np.arange(H1.shape[1]), np.arange(H1.shape[0])); _XY = np.c_[(X0 + _I).ravel(), (Z0 + _J).ravel()]
    for t in HAND["terraces"]:
        m = _Path(np.array(t["poly"])).contains_points(_XY, radius=0.6).reshape(H1.shape); H1[m] = t["y"]
    for st in HAND["stairs"] + HAND["bridges"] + HAND.get("basements", []):
        s, cs, px, pz = _seg_pts(st["p"], 0.25)
        py = np.interp(s, cs, st["y"]) if isinstance(st["y"], list) else np.full_like(s, st["y"])
        if st in HAND["bridges"]: continue   # 다리는 지형을 건드리지 않음
        for x, z, y in zip(px, pz, py):
            r = st["w"] / 2 + 0.4; i0, i1 = int(np.floor(x - X0 - r)), int(np.ceil(x - X0 + r)); j0, j1 = int(np.floor(z - Z0 - r)), int(np.ceil(z - Z0 + r))
            I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1)); dd = np.hypot(X0 + I - x, Z0 + J - z); H1[J[dd <= r], I[dd <= r]] = y
HCH = []   # (x, z, 바닥 높이, 폭) 수로 점
if HAND:
    for c in HAND.get("channels", []):
        sp = [s_ for s_ in PLAN["streams"] if s_["name"] == c["stream"]][0]["pts"]
        q = [p_ for p_ in sp if c["z"][0] <= p_[1] <= c["z"][1]]
        s, cs, px, pz = _seg_pts(q, 0.5)
        bed = np.array([H1[int(round(z - Z0)), int(round(x - X0))] for x, z in zip(px, pz)]) - 1.2
        bed = np.convolve(np.pad(bed, 6, mode="edge"), np.ones(13) / 13, mode="valid")
        if pz[0] < pz[-1]: bed = np.maximum.accumulate(bed)   # 남(위)으로 갈수록 높음
        bed = np.floor(bed / 0.45) * 0.45   # 보(작은 턱) 단위
        for x, z, y in zip(px, pz, bed):
            r = c["w"] / 2; i0, i1 = int(np.floor(x - X0 - r)), int(np.ceil(x - X0 + r)); j0, j1 = int(np.floor(z - Z0 - r)), int(np.ceil(z - Z0 + r))
            I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1)); dd = np.hypot(X0 + I - x, Z0 + J - z); H1[J[dd <= r], I[dd <= r]] = y
            HCH.append((x, z, y, c["w"]))
DOORS = []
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
            good = (TERR[0] <= xm <= TERR[1] and TERR[2] <= zm <= TERR[3]) and not (HAND and HAND["box"][0] <= xm <= HAND["box"][1] and HAND["box"][2] <= zm <= HAND["box"][3]) and abs(dy) >= 1.0 and not any(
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
if HAND:
    def _box(a, b, half, y0, y1, out):   # a→b 방향, 폭 2*half 상자
        d = np.array(b, float) - np.array(a, float); L = np.linalg.norm(d)
        if L < 1e-6 or y1 - y0 < 0.01: return
        n = np.array([-d[1], d[0]]) / L * half
        out.append(([(a[0] + n[0], a[1] + n[1]), (b[0] + n[0], b[1] + n[1]), (b[0] - n[0], b[1] - n[1]), (a[0] - n[0], a[1] - n[1])], y0, y1 - y0))
    TP = [(_Path(np.array(t["poly"])), t["y"]) for t in HAND["terraces"]]
    def _tery(x, z):
        for pth, y in TP:
            if pth.contains_point((x, z)): return y
        return None
    hw = 0
    for t in HAND["terraces"]:   # 단 가장자리 1 m마다: 아래쪽이면 석축+난간, 위가 맨땅이면 흙막이 석축
        P = np.array(t["poly"] + [t["poly"][0]], float); y = t["y"]
        cx, cz = np.mean(P[:-1], 0)
        for k in range(len(P) - 1):
            a, b = P[k], P[k + 1]; L = np.linalg.norm(b - a); n = np.array([-(b - a)[1], (b - a)[0]]) / L
            if np.dot(n, (a + b) / 2 - [cx, cz]) < 0: n = -n   # 바깥 쪽
            for u in np.arange(0, L - 1e-6, 1.0):
                p0 = a + (b - a) * u / L; p1 = a + (b - a) * min(u + 1.0, L) / L; pm = (p0 + p1) / 2
                if _corr(pm[0] + n[0] * 0.3, pm[1] + n[1] * 0.3, HAND["stairs"] + HAND["bridges"] + HAND.get("cuts", []), 0.15): continue
                ox, oz = pm + n * 1.3; ty = _tery(ox, oz); go = ty if ty is not None else _hg1(ox, oz)
                if go < y - 0.5:
                    _box(tuple(p0 + n * 0.25), tuple(p1 + n * 0.25), 0.25, go - 0.6, y + 0.15, HSTONE); hw += 1
                    for q in (p0,): _box(tuple(q + n * 0.12 - (b - a) / L * 0.04), tuple(q + n * 0.12 + (b - a) / L * 0.04), 0.04, y + 0.15, y + 1.05, HRAIL)
                    _box(tuple(p0 + n * 0.12), tuple(p1 + n * 0.12), 0.03, y + 0.98, y + 1.06, HRAIL)
                elif go > y + 0.5 and ty is None:
                    _box(tuple(p0 + n * 0.25), tuple(p1 + n * 0.25), 0.25, y - 0.3, go + 0.1, HSTONE); hw += 1
    for st in HAND["stairs"] + HAND.get("basements", []) + HAND.get("cuts", []):   # 디딤돌(17 cm 단) + 양옆 돌 볼
        s, cs, px, pz = _seg_pts(st["p"], 0.05); py = np.interp(s, cs, st["y"])
        rise = st["y"][-1] - st["y"][0]; nstep = max(1, int(np.ceil(abs(rise) / 0.17)))
        lev = np.round((py - st["y"][0]) / (rise / nstep)) * (rise / nstep) + st["y"][0] if rise else py
        k0 = 0
        for k in range(1, len(s)):
            if lev[k] != lev[k0] or k == len(s) - 1:
                _box((px[k0], pz[k0]), (px[k], pz[k]), st["w"] / 2, min(lev[k0], lev[k]) - 0.6, lev[k0] + 0.02, HSTEP); k0 = k
        if st in HAND.get("basements", []):   # 땅 밑으로: 양옆·끝 벽은 바닥부터 땅 위 0.9 m(난간 턱)까지, 끝벽에 어두운 문
            a, b = np.array(st["p"][0], float), np.array(st["p"][-1], float); dv = (b - a) / np.linalg.norm(b - a); nv = np.array([-dv[1], dv[0]])
            gtop = st["y"][0] + 0.9; bot = st["y"][-1] - 0.3
            dr = st.get("door"); L_ = float(np.linalg.norm(b - a))
            for side in (1, -1):
                o = nv * side * (st["w"] / 2 + 0.15)
                if dr and dr["side"] == side:   # 옆벽에 진짜 문(문 장치) 자리를 비우고 위에 상인방
                    u = abs(dr["x"] - a[0]) / max(abs(dv[0]), 1e-6); g0, g1 = u - 0.5, u + 0.5
                    _box(tuple(a + o), tuple(a + dv * g0 + o), 0.15, bot, gtop, HSTONE); _box(tuple(a + dv * g1 + o), tuple(b + dv * 0.3 + o), 0.15, bot, gtop, HSTONE)
                    _box(tuple(a + dv * g0 + o), tuple(a + dv * g1 + o), 0.15, st["y"][-1] + 2.05, gtop, HSTONE)
                    hp = a + dv * (u - dr["w"] / 2) + nv * side * (st["w"] / 2 + 0.05)
                    DOORS.append(dict(id=dr["id"], pos=[float(hp[0]), float(st["y"][-1]), float(hp[1])], yaw=float(np.arctan2(-dv[1], dv[0])), w=dr["w"], h=2.0, swing=dr.get("swing", 1)))
                else: _box(tuple(a + o), tuple(b + dv * 0.3 + o), 0.15, bot, gtop, HSTONE)
                _box(tuple(a + o * 1.0 + nv * side * 0.0), tuple(b + dv * 0.3 + o), 0.03, gtop, gtop + 0.15, HRAIL)
            _box(tuple(b + dv * 0.3 - nv * (st["w"] / 2 + 0.3)), tuple(b + dv * 0.3 + nv * (st["w"] / 2 + 0.3)), 0.15, bot, gtop, HSTONE)
            _box(tuple(b + dv * 0.12 - nv * 0.45), tuple(b + dv * 0.12 + nv * 0.45), 0.04, st["y"][-1], st["y"][-1] + 2.0, HDOOR)
            continue
        if st in HAND.get("cuts", []):   # 둑을 파고 낸 계단: 양옆 돌벽 윗선은 옆 땅 높이(30 cm 단위)
            for side in (1, -1):
                K_ = list(range(0, len(s) - 20, 20)); NN = []; TT = []
                for k in K_:
                    d = np.array([px[k + 20] - px[k], pz[k + 20] - pz[k]]); n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9) * side; NN.append(n)
                    TT.append(max(_hg1(px[k] + n[0] * 1.6, pz[k] + n[1] * 1.6), _hg1(px[k + 20] + n[0] * 1.6, pz[k + 20] + n[1] * 1.6), max(py[k], py[k + 20]) + 0.6))
                TT = np.convolve(np.pad(np.array(TT), 2, mode="edge"), np.ones(5) / 5, mode="valid")   # 윗선 고르게
                for t_, k in enumerate(K_):
                    top = np.ceil(max(TT[t_], max(py[k], py[k + 20]) + 0.6) / 0.3) * 0.3; o = NN[t_] * (st["w"] / 2 + 0.15)
                    _box((px[k] + o[0], pz[k] + o[1]), (px[k + 20] + o[0], pz[k + 20] + o[1]), 0.15, min(py[k], py[k + 20]) - 0.5, top, HSTONE)
            continue
        for side in (1, -1):
            for k in range(0, len(s) - 20, 20):
                d = np.array([px[k + 20] - px[k], pz[k + 20] - pz[k]]); n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-9) * side * (st["w"] / 2 + 0.15)
                top = max(py[k], py[k + 20]) + 0.35; low = min(_hg1(px[k] + n[0] * 2, pz[k] + n[1] * 2), py[k]) - 0.5
                if not (_tery(px[k] + n[0] * 2.2, pz[k] + n[1] * 2.2) or 0) > top: _box((px[k] + n[0], pz[k] + n[1]), (px[k + 20] + n[0], pz[k + 20] + n[1]), 0.15, low, top, HSTONE)
    for tn in HAND.get("tunnels", []):   # 굴: 17 cm 단 바닥(충돌), 양옆 벽, 천장. 꺾이는 곳은 바깥쪽 벽만 늘려 모서리를 막음
        P = np.array(tn["p"], float); hw_ = tn["w"] / 2; s, cs, px, pz = _seg_pts(tn["p"], 0.05); py = np.interp(s, cs, tn["y"])
        rise = tn["y"][-1] - tn["y"][0]; nst = max(1, int(np.ceil(abs(rise) / 0.17))); lev = np.round((py - tn["y"][0]) / (rise / nst)) * (rise / nst) + tn["y"][0] if abs(rise) > 1e-6 else py
        k0 = 0
        for k in range(1, len(s)):
            if lev[k] != lev[k0] or k == len(s) - 1:
                _box((px[k0], pz[k0]), (px[k], pz[k]), hw_ + 0.01, lev[k0] - 0.4, lev[k0], HSTONE); k0 = k
        top = max(tn["y"]) + tn["h"]
        for i in range(len(P) - 1):
            a, b = P[i], P[i + 1]; d = (b - a) / np.linalg.norm(b - a); n = np.array([-d[1], d[0]])
            ylo = min(tn["y"][i], tn["y"][i + 1]) - 0.4
            for side in (1, -1):
                e0 = e1 = 0.0
                if i > 0: e0 = (hw_ + 0.3) * (1 if np.dot(n * side, P[i] - P[i - 1]) > 0 else -1)
                if i < len(P) - 2: e1 = (hw_ + 0.3) * (1 if np.dot(n * side, P[i + 2] - P[i + 1]) < 0 else -1)
                o = n * side * (hw_ + 0.15); L_ = float(np.linalg.norm(b - a)); cut_ = []
                for dr in tn.get("doors", []):
                    if dr["seg"] == i and dr["side"] == side:
                        u = (dr["x"] - a[0]) / d[0]; cut_.append((u - 0.5, u + 0.5))
                        fy = float(np.interp(u, [0, L_], [tn["y"][i], tn["y"][i + 1]]))
                        _box(tuple(a + d * (u - 0.5) + o), tuple(a + d * (u + 0.5) + o), 0.15, min(fy + 1.9, top), top + 0.15, HSTONE)   # 상인방
                        hp = a + d * (u - dr["w"] / 2) + n * side * (hw_ + 0.05)
                        DOORS.append(dict(id=dr["id"], pos=[float(hp[0]), fy - 0.15, float(hp[1])], yaw=float(np.arctan2(-d[1], d[0])), w=dr["w"], h=1.85, swing=dr.get("swing", 1)))
                u0 = -e0
                for g0, g1 in sorted(cut_) + [(L_ + e1, None)]:
                    _box(tuple(a + d * u0 + o), tuple(a + d * g0 + o), 0.15, ylo, top + 0.15, HSTONE)
                    if g1 is not None: u0 = g1
    for rm in HAND.get("rooms", []):   # 숨은 방: 바닥(충돌)·벽(열린 쪽 제외)·창 구멍·소품·불빛. 덮개는 아래 지형 손질에서
        x0, x1, z0, z1 = rm["rect"]; y = rm["y"]; top = y + rm["h"]; win = rm.get("window")
        _box((x0 - 0.3, (z0 + z1) / 2), (x1 + 0.3, (z0 + z1) / 2), (z1 - z0) / 2 + 0.3, y - 0.4, y, HSTONE)
        W_ = {"n": ((x0 - 0.3, z0 - 0.15), (x1 + 0.3, z0 - 0.15)), "s": ((x0 - 0.3, z1 + 0.15), (x1 + 0.3, z1 + 0.15)),
              "w": ((x0 - 0.15, z0), (x0 - 0.15, z1)), "e": ((x1 + 0.15, z0), (x1 + 0.15, z1))}
        for k_, (a, b) in W_.items():
            if k_ == rm.get("open"): continue
            if win and win["wall"] == k_:   # 창: 벽을 창 양옆·아래·위로 나눔
                ax_ = 1 if k_ in "ew" else 0; c_ = win["z"] if ax_ else win["x"]; lo_, hi_ = c_ - win["w"] / 2, c_ + win["w"] / 2
                pm0 = list(a); pm0[ax_] = lo_; pm1 = list(a); pm1[ax_] = hi_
                _box(tuple(a), tuple(pm0), 0.15, y - 0.4, top + 0.15, HSTONE); _box(tuple(pm1), tuple(b), 0.15, y - 0.4, top + 0.15, HSTONE)
                _box(tuple(pm0), tuple(pm1), 0.15, y - 0.4, win["y"][0], HSTONE); _box(tuple(pm0), tuple(pm1), 0.15, win["y"][1], top + 0.15, HSTONE)
            else: _box(a, b, 0.15, y - 0.4, top + 0.15, HSTONE)
        for pr in rm.get("props", []):
            a0, a1, b0, b1 = pr["rect"]; HPROP.setdefault(pr["c"], []).append(([(a0, b0), (a1, b0), (a1, b1), (a0, b1)], pr["y0"], pr["h"]))
        if rm.get("light"): LIGHTS.append(rm["light"])
    for sn in HAND.get("stones", []):   # 물 위 디딤돌
        for q in sn["p"]: _box((q[0] - sn["s"] / 2, q[1]), (q[0] + sn["s"] / 2, q[1]), sn["s"] / 2, sn["y"] - 1.0, sn["y"], HSTONE)
    for br in HAND["bridges"]:
        a, b = br["p"]; y = br["y"]; _box(tuple(a), tuple(b), br["w"] / 2, y - 0.35, y, HDECK)
        d = np.array(b) - np.array(a); n = np.array([-d[1], d[0]]) / np.linalg.norm(d) * (br["w"] / 2 - 0.1)
        for side in (1, -1): _box(tuple(np.array(a) + n * side), tuple(np.array(b) + n * side), 0.1, y, y + 0.55, HSTONE)
    for hs in HAND["houses"]:
        DATA["B"].append(dict(p=hs["poly"], y=hs["y"], h=3.0 * hs["floors"], e=hs["era"], k="hand_house"))
    for b in DATA["B"]:   # 단 위 기존 집은 단 높이에
        c = np.mean(b["p"], 0); ty = _tery(*c)
        if ty is not None: b["y"] = ty
    if HCH:
        HW_ = []
        C = np.array([(a, b, c_) for a, b, c_, _ in HCH]); w = HCH[0][3]
        D = np.gradient(C[:, :2], axis=0); D /= (np.linalg.norm(D, axis=1, keepdims=True) + 1e-9); N = np.c_[-D[:, 1], D[:, 0]]
        for k in range(len(C) - 1):
            a, b = C[k, :2], C[k + 1, :2]; y0, y1 = C[k, 2], C[k + 1, 2]
            _box(tuple(a), tuple(b), w / 2, min(y0, y1) - 0.05, min(y0, y1) + 0.25, HW_)   # 물
            if y1 != y0: _box(tuple(a), tuple(a + (b - a) * 0.3), w / 2, min(y0, y1) - 0.3, max(y0, y1) + 0.05, HSTONE)   # 보
        for side in (1, -1):   # 양쪽 돌 벽: 윗선은 둑 높이를 고르게 해서 30 cm 단위
            bank = np.array([_hg1(*(C[k, :2] + N[k] * side * (w / 2 + 1.8))) for k in range(len(C))])
            top = np.clip(np.convolve(np.pad(bank, 8, mode="edge"), np.ones(17) / 17, mode="valid"), C[:, 2] + 1.0, C[:, 2] + 2.4)
            top = np.maximum.accumulate(np.round(top / 0.3) * 0.3) if C[0, 1] < C[-1, 1] else np.round(top / 0.3) * 0.3
            for k in range(len(C)):   # 벽 뒤 1.4 m는 벽 윗선 높이로 평평하게(지형 삼각형이 벽 사이로 솟지 않게)
                for t_ in np.arange(w / 2 - 0.2, w / 2 + 1.6, 0.25):
                    gx, gz = C[k, :2] + N[k] * side * t_; ii, jj = int(round(gx - X0)), int(round(gz - Z0))
                    H1[jj, ii] = top[k] if t_ > w / 2 + 0.45 else min(H1[jj, ii], C[k, 2])
            for k in range(len(C) - 1):
                o0, o1 = N[k] * side * (w / 2 + 0.2), N[k + 1] * side * (w / 2 + 0.2); mx, mz = (C[k, :2] + C[k + 1, :2]) / 2 + (o0 + o1) / 2
                y0w = min(C[k, 2], C[k + 1, 2]) - 0.4
                if _corr(mx, mz, HAND.get("cuts", []), 0.05): continue   # 둑 계단 입구는 벽을 틔움
                tn_ = [t for t in HAND.get("tunnels", []) if _corr(mx, mz, [t], 0.05)]
                if tn_: y0w = max(tn_[0]["y"]) + tn_[0]["h"]   # 굴 입구 위는 상인방만
                wn_ = [r_["window"] for r_ in HAND.get("rooms", []) if r_.get("window") and r_["window"]["wall"] == "e" and abs(mz - r_["window"]["z"]) < 0.6 and 0 < mx - r_["rect"][1] < 2.0]
                if wn_:   # 숨은 방 창이 수로 쪽으로 뚫림
                    _box(tuple(C[k, :2] + o0), tuple(C[k + 1, :2] + o1), 0.2, y0w, wn_[0]["y"][0], HSTONE)
                    if float(top[k]) > wn_[0]["y"][1]: _box(tuple(C[k, :2] + o0), tuple(C[k + 1, :2] + o1), 0.2, wn_[0]["y"][1], float(top[k]), HSTONE)
                    continue
                _box(tuple(C[k, :2] + o0), tuple(C[k + 1, :2] + o1), 0.2, y0w, max(float(top[k]), y0w + 0.3), HSTONE)
        HWATER.extend(HW_)
        for key in ("W", "WL"):   # 원래 개울 물·둑 삼각형은 이 구간에서 뺌
            DATA[key] = [v for t in np.array(DATA[key], float).reshape(-1, 9).tolist()
                         if np.min(np.hypot(C[:, 0] - (t[0] + t[3] + t[6]) / 3, C[:, 1] - (t[2] + t[5] + t[8]) / 3)) > w / 2 + 2.5 for v in t]
    if True:   # 비밀 통로(수로 평탄화 다음): 둑 계단은 다시 새기고, 굴 칸은 바닥 높이로 파서(높이 격자가 굴 안을 막지 않게) 위를 원래 땅 높이 덮개로 덮음
        for st in HAND.get("cuts", []):
            s_, cs, px, pz = _seg_pts(st["p"], 0.25); py = np.interp(s_, cs, st["y"])
            for x, z, y in zip(px, pz, py):
                r = st["w"] / 2 + 0.4; i0, i1 = int(np.floor(x - X0 - r)), int(np.ceil(x - X0 + r)); j0, j1 = int(np.floor(z - Z0 - r)), int(np.ceil(z - Z0 + r))
                I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1)); dd = np.hypot(X0 + I - x, Z0 + J - z); H1[J[dd <= r], I[dd <= r]] = y
        for tn in HAND.get("tunnels", []):
            s_, cs, px, pz = _seg_pts(tn["p"], 0.5); py = np.interp(s_, cs, tn["y"]); G0 = H1.copy()
            for x, z, y in zip(px, pz, py):
                r = tn["w"] / 2 + 0.3; i0, i1 = int(np.floor(x - X0 - r)), int(np.ceil(x - X0 + r)); j0, j1 = int(np.floor(z - Z0 - r)), int(np.ceil(z - Z0 + r))
                I, J = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1)); m = np.hypot(X0 + I - x, Z0 + J - z) <= r; H1[J[m], I[m]] = np.minimum(H1[J[m], I[m]], y - 0.05)
            top = max(tn["y"]) + tn["h"]
            for k in range(len(px) - 1):   # 덮개: 폭 넓게, 윗면은 원래 땅(길) 높이
                g = max(float(G0[int(round(pz[q] - Z0)), int(round(px[q] - X0))]) for q in (k, k + 1))
                _box((px[k], pz[k]), (px[k + 1], pz[k + 1]), tn["w"] / 2 + 1.0, top, max(top + 0.15, g), HSTONE)
        for rm in HAND.get("rooms", []):   # 방 칸은 바닥 높이로, 위는 원래 땅 높이 덮개. 창 앞(수로 쪽) 땅도 창 아래로
            x0, x1, z0, z1 = rm["rect"]; y = rm["y"]; top = y + rm["h"]; G1 = H1.copy()
            j0, j1, i0, i1 = int(np.floor(z0 - 0.3 - Z0)), int(np.ceil(z1 + 0.3 - Z0)), int(np.floor(x0 - 0.3 - X0)), int(np.ceil(x1 + 0.3 - X0))
            g = float(G1[j0:j1 + 1, i0:i1 + 1].max()); H1[j0:j1 + 1, i0:i1 + 1] = np.minimum(H1[j0:j1 + 1, i0:i1 + 1], y - 0.05)
            for gz in range(j0 - 1, j1 + 2):   # 덮개는 1 m 칸마다 원래 땅 높이(길이 끊기지 않게)
                for gx in range(i0 - 1, i1 + 2):
                    cx_, cz_ = X0 + gx, Z0 + gz
                    if _corr(cx_, cz_, HAND.get("tunnels", []), 0.5): continue   # 굴 위는 굴 덮개가 맡음
                    if not (j0 <= gz <= j1 and i0 <= gx <= i1) and G1[gz, gx] < top: continue   # 바깥 테두리는 땅이 천장보다 높을 때만(수로 위로 내밀지 않게)
                    _box((cx_ - 0.5, cz_), (cx_ + 0.5, cz_), 0.5, top, max(top + 0.15, float(G1[gz, gx])), HSTONE)
            wn = rm.get("window")
            if wn and wn["wall"] == "e":
                for gx in range(int(np.floor(x1 - X0)), int(np.ceil(x1 + 2.0 - X0)) + 1):
                    for gz in range(int(np.floor(wn["z"] - 0.8 - Z0)), int(np.ceil(wn["z"] + 0.8 - Z0)) + 1): H1[gz, gx] = min(H1[gz, gx], wn["y"][0] - 0.1)
    print(f"방 {len(HAND.get('rooms', []))}, 불빛 {len(LIGHTS)}")
    print(f"비밀 통로: 굴 {len(HAND.get('tunnels', []))}, 둑 계단 {len(HAND.get('cuts', []))}, 문 {len(DOORS)}"); print(f"손 배치 장면: 단 {len(HAND['terraces'])}, 계단 {len(HAND['stairs'])}, 다리 {len(HAND['bridges'])}, 석축 {hw} m")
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
for P, y0, hh in HSTONE: prism(blk("hand_stone", 0x8a8378)["arr"], P, y0, hh)
for P, y0, hh in HRAIL: prism(blk("hand_rail", 0x3f4a44, collide=False)["arr"], P, y0, hh)
for P, y0, hh in HSTEP: prism(blk("hand_step", 0x9c968a, collide=False)["arr"], P, y0, hh)
for P, y0, hh in HWATER: prism(blk("hand_water", 0x4f86a8, collide=False, alpha=0.85)["arr"], P, y0, hh)
for P, y0, hh in HDOOR: prism(blk("hand_door", 0x2b2a2e, collide=False)["arr"], P, y0, hh)
for c_, L_ in HPROP.items():
    for P, y0, hh in L_: prism(blk("prop_" + c_, PCOL[c_])["arr"], P, y0, hh)
for P, y0, hh in HDECK: prism(blk("hand_deck", 0x8f8a80)["arr"], P, y0, hh)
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
json.dump(dict(ver=VER, blocks=index, routes=routes, doors=DOORS, lights=LIGHTS, spawn=routes[0]["pts"][0] if routes else [0, 0, 0]), open(f"{DST}/town_{VER}.json", "w"), ensure_ascii=False)
print(f"saved {DST}/town_{VER}.bin {len(buf) / 1e6:.1f} MB, blocks {len(index)}, tris {sum(i['n'] for i in index[1:]) // 9}")

# 겉모습(디테일) 층 원자료: Blender 쪽(tools/style/build_town9_detail.py)이 읽어 집·석축·계단 등을 자세히 만듦.
def _f(v): return float(round(float(v), 3))
def _boxes(L): return [dict(p=[[_f(a), _f(b)] for a, b in P], y=_f(y0), h=_f(hh)) for P, y0, hh in L]
DET = dict(ver=VER, x0=X0, z0=Z0, nx=int(H1.shape[1]), nz=int(H1.shape[0]),
           B=[dict(p=[[_f(a), _f(b)] for a, b in (bb["p"][:-1] if np.allclose(bb["p"][0], bb["p"][-1]) else bb["p"])], y=_f(bb["y"]), h=_f(bb["h"]), e=bb["e"], k=bb["k"]) for bb in DATA["B"]],
           walls=_boxes(WALLS), hstone=_boxes(HSTONE), hstep=_boxes(HSTEP), hrail=_boxes(HRAIL), hdeck=_boxes(HDECK),
           hand=HAND, hch=[[_f(a), _f(b), _f(c), _f(d)] for a, b, c, d in HCH],
           roads=[dict(name=r_.get("name", ""), kind=r_["kind"], w=r_.get("w", 3.0), pts=r_["pts"], h=r_.get("h")) for r_ in PLAN["roads"]],
           streams=PLAN.get("streams", []))
json.dump(DET, open(f"{DST}/detail_{VER}.json", "w"), ensure_ascii=False)
np.save(f"{DST}/height_{VER}.npy", H1)
print(f"detail: 집 {len(DET['B'])}, 석축 {len(WALLS)}, 손 돌 {len(HSTONE)}")
