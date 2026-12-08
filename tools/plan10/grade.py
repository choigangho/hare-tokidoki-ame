"""조성(造成) 단계 — 땅에 맞춰 필지 단(ひな壇)을 만들고, 단 사이·길 옆에 옹벽/석축을 세우고, 최종 지형을 계산.

설계: docs/design/v10/TERRAIN_FIT_v10.md (3절). world.py 가 부름(결정적, 무작위 없음).
  1) pads(BUILD, PATHS)     : 일반 집(LOT)마다 단 높이 pad 를 정하고 z0 = 단 높이로 바꿈 → 집이 비탈에 묻히지 않음.
                               유형 A 평지 / B 석축+오르는 계단 / C 차고·창고층 / C2 높은 옹벽 / D 내려가는 현관 / F 매달린 집.
  2) finish_grade(...)      : 최종 높이 격자(자연 → 채움 → 단 → 길 → 갈림길 평판) + 옹벽 목록 + 현관 계단 목록 + 맞물림 검사.
  height_grid(D)            : world_v10.json 만으로 같은 격자를 다시 계산(make_meshes.py 가 씀).

옹벽(retaining[]) 한 줄 = 벽면 선(pts, 높이 차가 생기는 경계) + 높은 쪽 방향(hi: +1 = 선의 왼쪽) + 위·아래 높이.
  격자는 수직 벽을 못 그리므로, 벽 높은 쪽 0.55 m 안의 격자점은 낮은 높이로 내리고(비탈 삼각형이 벽 몸통 안으로 숨음)
  벽 몸통은 벽면에서 높은 쪽으로 BODY m 두께, 윗면 = 높은 쪽 높이로 만든다(make_meshes.py).
"""
import math
import numpy as np
from matplotlib.path import Path

import geo

STEP = 0.15          # 단 높이 반올림(계단 한 단 감각)
FLOOR = 2.9
SNAP = 0.35          # 길과 이보다 가까우면 길 높이에 붙임(어중간한 턱 없앰)
WALL_MIN = 0.35      # 이보다 큰 높이 차 = 벽
BAND = 0.55          # 벽 높은 쪽에서 낮춰 둘 격자 띠
BODY = 1.1           # 벽 몸통 두께(높은 쪽으로)
S = 0.5              # 격자 간격
PAD_MARGIN = 0.8     # 집 둘레 단(처마 밑·뒤뜰 띠)
STAIRS = {"stair", "sando"}
WALL_MIN_STAIR = 0.2   # 계단 골목 옆은 작은 턱도 석축으로(계단 따라 톱니처럼 내려가는 석축)
BLEND = 1.0          # 길 가장자리 부드럽게 잇는 폭(높이 차가 작을 때만)
NO_GROUND = {"tunnel", "ustair", "indoor", "through", "bridge", "station"}
R = lambda v: round(float(v), 2)


def on_ground(P):
    """땅 위에 놓이는 길(지하·실내·다리·지붕 위 길은 아님)."""
    return P["kind"] not in NO_GROUND and not P.get("host")


def _seg_near(p, pts):
    """점 p 에서 꺾은선 pts 위 가장 가까운 점 (거리, 점 xyz)."""
    best = (1e9, None)
    for a, b in zip(pts, pts[1:]):
        a = np.asarray(a, float); b = np.asarray(b, float)
        d = b[:2] - a[:2]; L2 = float(d @ d) or 1e-9
        t = min(1.0, max(0.0, float((np.asarray(p[:2]) - a[:2]) @ d) / L2))
        q = a + (b - a) * t
        dd = math.hypot(p[0] - q[0], p[1] - q[1])
        if dd < best[0]: best = (dd, q)
    return best


def _expand(poly, m):
    """볼록 사각형을 바깥으로 m 만큼(꼭짓점을 중심에서 멀리)."""
    P = np.asarray(poly, float); c = P.mean(0); out = []
    n = len(P)
    for i in range(n):
        a, b, cc = P[i - 1], P[i], P[(i + 1) % n]
        e1 = b - a; e2 = cc - b
        n1 = np.array([e1[1], -e1[0]]); n2 = np.array([e2[1], -e2[0]])
        n1 /= np.linalg.norm(n1) or 1; n2 /= np.linalg.norm(n2) or 1
        if (b - c) @ n1 < 0: n1 = -n1
        if (b - c) @ n2 < 0: n2 = -n2
        bis = n1 + n2; bis /= np.linalg.norm(bis) or 1
        k = m / max(0.3, float(bis @ n1))
        out.append(b + bis * k)
    return [tuple(map(float, q)) for q in out]


# ---------------------------------------------------------------- 1. 필지 단
def classify(d, hang):
    if hang: return "F"
    if abs(d) < SNAP: return "A"
    if d > 0: return "B" if d <= 1.8 else ("C" if d <= 3.2 else "C2")
    return "D" if d >= -2.5 else "E"


def pads(BUILD, PATHS):
    """일반 집(LOT)의 단 높이. b['pad'] 를 달고 z0/top 을 단 기준으로 고침."""
    PW = {p["id"]: p for p in PATHS}
    for b in BUILD:
        if b["src"] != "LOT": continue
        P = np.asarray(b["poly"], float); c = P.mean(0)
        role = b.get("role") or ""
        hang = role.startswith("hang")
        acc = PW.get(b.get("access"))
        # 앞면 = 접근 길에 가장 가까운 변
        if acc is not None:
            pts = acc["pts"]
            k = min(range(len(P)), key=lambda i: _seg_near((P[i] + P[(i + 1) % len(P)]) / 2, pts)[0])
            fm = (P[k] + P[(k + 1) % len(P)]) / 2
            dist, q = _seg_near(fm, pts); pz = float(q[2])
        else:
            k = 0; fm = (P[0] + P[1]) / 2; dist, pz = 99.0, None
        bm = 2 * c - fm
        g_mid, g_front, g_back = geo.ground(*c), geo.ground(*fm), geo.ground(*bm)
        if hang:
            z = float(b["z0"]); typ = "F"
            entry = max(1, int(round((pz - z) / FLOOR)) + 1) if pz is not None else 1
            b["pad"] = dict(z=R(z), type=typ, path_z=R(pz) if pz is not None else None, d=R(z - pz) if pz is not None else None,
                            entry_floor=entry, front=[R(v) for v in fm], z_back=None)
            continue
        z = round(g_mid / STEP) * STEP
        if pz is not None and dist < 4.0 and abs(z - pz) < SNAP: z = pz + STEP if g_mid > pz else pz
        z_back = None
        if g_back - g_front > 1.5 and b["floors"] >= 2:   # 앞뒤 차가 크면 단 둘(段違い)
            z_back = round(min(z + 2.4, (g_back + g_mid) / 2) / STEP) * STEP
            if z_back - z < 0.6: z_back = None
        d = (z - pz) if pz is not None else 0.0
        typ = classify(d, False) if pz is not None and dist < 4.0 else "奥"
        b["pad"] = dict(z=R(z), type=typ, path_z=R(pz) if pz is not None else None, d=R(d), entry_floor=1,
                        front=[R(v) for v in fm], front_edge=k, z_back=R(z_back) if z_back else None)
        b["z0"] = R(z)
        b["top"] = R(max(z, z_back or z) + b["floors"] * FLOOR + 0.8)
    # 같은 길가 이웃 단이 0.15 m 안이면 같게(쓸데없는 턱 없앰)
    by = {}
    for b in BUILD:
        if b["src"] == "LOT" and "pad" in b and b["pad"]["type"] not in ("F",): by.setdefault(b.get("access"), []).append(b)
    for lst in by.values():
        lst.sort(key=lambda b: (np.mean([p[0] for p in b["poly"]]), np.mean([p[1] for p in b["poly"]])))
        for a, b in zip(lst, lst[1:]):
            if 0 < abs(a["pad"]["z"] - b["pad"]["z"]) <= STEP + 1e-6:
                b["pad"]["z"] = a["pad"]["z"]; b["z0"] = a["z0"]; b["top"] = R(b["z0"] + b["floors"] * FLOOR + 0.8)


# ---------------------------------------------------------------- 2. 격자
class Grid:
    def __init__(s, x0, y0, x1, y1):
        s.x0, s.y0 = x0, y0
        s.xs = np.arange(x0, x1 + S / 2, S); s.ys = np.arange(y0, y1 + S / 2, S)
        s.GX, s.GY = np.meshgrid(s.xs, s.ys)
        s.H0 = geo.ground_np(s.GX, s.GY)
        s.H = s.H0.copy()
        s.kind = np.zeros(s.H.shape, np.int8)     # 0 자연 1 채움 2 단 3 길 4 평판
        s.owner = np.full(s.H.shape, -1, np.int32)  # 그 칸을 마지막으로 덮은 길 번호(길끼리 겹친 곳은 위에 찍힌 길이 주인)
    def win(s, lo, hi, pad=0.0):
        i0 = max(0, int(np.floor((lo[0] - pad - s.x0) / S))); i1 = min(len(s.xs), int(np.ceil((hi[0] + pad - s.x0) / S)) + 1)
        j0 = max(0, int(np.floor((lo[1] - pad - s.y0) / S))); j1 = min(len(s.ys), int(np.ceil((hi[1] + pad - s.y0) / S)) + 1)
        return slice(j0, j1), slice(i0, i1)
    def poly_set(s, poly, z, kind):
        P = np.asarray(poly, float); sl = s.win(P.min(0), P.max(0))
        gx, gy = s.GX[sl], s.GY[sl]
        if gx.size == 0: return
        m = Path(P).contains_points(np.stack([gx.ravel(), gy.ravel()], 1)).reshape(gx.shape)
        s.H[sl][m] = z; s.kind[sl][m] = kind
    def path_set(s, pts, w, pad=0.0, kind=3, owner=-1, blend=True):
        pts = np.asarray(pts, float); hw = w / 2 + pad
        for a, b in zip(pts, pts[1:]):
            sl = s.win(np.minimum(a[:2], b[:2]), np.maximum(a[:2], b[:2]), hw + S)
            px, py = s.GX[sl], s.GY[sl]
            if px.size == 0: continue
            d = b[:2] - a[:2]; L2 = max(float(d @ d), 1e-9)
            t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / L2, 0, 1)
            dist = np.hypot(px - (a[0] + t * d[0]), py - (a[1] + t * d[1]))
            zp = a[2] + t * (b[2] - a[2])
            # 가장자리 1 m: 높이 차가 작으면(벽이 안 설 곳) 길 높이에서 바깥 땅으로 부드럽게 → 0.5 m 격자 톱니 없앰
            mb = (dist > hw) & (dist <= hw + BLEND) & (s.kind[sl] < 3) & (np.abs(s.H[sl] - zp) < WALL_MIN * 1.6)
            if blend and mb.any():
                f = ((dist - hw) / BLEND)[mb]; f = f * f * (3 - 2 * f)
                s.H[sl][mb] = zp[mb] + (s.H[sl][mb] - zp[mb]) * f
            m = dist <= hw
            s.H[sl][m] = zp[m]; s.kind[sl][m] = kind; s.owner[sl][m] = owner
    def disc(s, c, r, z, kind=4):
        sl = s.win((c[0], c[1]), (c[0], c[1]), r + S)
        px, py = s.GX[sl], s.GY[sl]
        m = np.hypot(px - c[0], py - c[1]) <= r
        s.H[sl][m] = z; s.kind[sl][m] = kind
    def at(s, x, y):
        i = int(round((x - s.x0) / S)); j = int(round((y - s.y0) / S))
        i = min(max(i, 0), len(s.xs) - 1); j = min(max(j, 0), len(s.ys) - 1)
        return float(s.H[j, i])
    def owner_at(s, x, y):
        i = min(max(int(round((x - s.x0) / S)), 0), len(s.xs) - 1); j = min(max(int(round((y - s.y0) / S)), 0), len(s.ys) - 1)
        return int(s.owner[j, i])
    def kind_at(s, x, y):
        i = min(max(int(round((x - s.x0) / S)), 0), len(s.xs) - 1); j = min(max(int(round((y - s.y0) / S)), 0), len(s.ys) - 1)
        return int(s.kind[j, i])
    def bil(s, x, y, pre=False):
        fx = (x - s.x0) / S; fy = (y - s.y0) / S; i = int(np.clip(fx, 0, len(s.xs) - 2)); j = int(np.clip(fy, 0, len(s.ys) - 2))
        u, v = fx - i, fy - j; H = s.Hpre if pre and hasattr(s, "Hpre") else s.H
        return float(H[j, i] * (1 - u) * (1 - v) + H[j, i + 1] * u * (1 - v) + H[j + 1, i] * (1 - u) * v + H[j + 1, i + 1] * u * v)


def _bbox(boundary, m=14):
    B = np.asarray(boundary, float)
    return math.floor(B[:, 0].min()) - m, math.floor(B[:, 1].min()) - m, math.ceil(B[:, 0].max()) + m, math.ceil(B[:, 1].max()) + m


def build_grid(boundary, buildings, paths, fills):
    """자연 → 채움 → 단 → 길 → 갈림길 평판 순으로 덮어쓴 높이 격자(벽 띠 낮추기 전)."""
    G = Grid(*_bbox(boundary))
    G.fill_z = []
    pads_ = [b for b in buildings if b.get("pad") and b["pad"]["type"] != "F"]
    cents = np.array([np.mean(b["poly"], 0) for b in pads_]) if pads_ else np.zeros((0, 2))
    for f in fills:
        if f["kind"] in ("rail_slope", "riverbank", "sando_green"): continue   # 선로 법면·河原·참도 숲 = 자연 비탈 그대로(풀·나무)
        x0, y0, x1, y1 = f["rect"]; z = f["z"]
        if f["kind"] == "yard" and len(cents):       # 마당 = 가장 가까운 집의 단 높이(집과 한 판)
            c = ((x0 + x1) / 2, (y0 + y1) / 2); d = np.hypot(cents[:, 0] - c[0], cents[:, 1] - c[1]); k = int(np.argmin(d))
            if d[k] < 7.0: z = pads_[k]["pad"]["z"]
        G.fill_z.append((f, z))
        G.poly_set([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z, 1)
    for b in pads_:
        pz = b["pad"]["z"]; zb = b["pad"].get("z_back")
        E = _expand(b["poly"], PAD_MARGIN)
        G.poly_set(E, pz, 2)
        if zb:     # 뒤 절반은 한 단 위
            P = np.asarray(E); k = b["pad"].get("front_edge", 0); n = len(P)
            f0, f1 = P[k], P[(k + 1) % n]; b0, b1 = P[(k + 2) % n], P[(k + 3) % n]
            m0, m1 = (f1 + b0) / 2, (b1 + f0) / 2
            G.poly_set([tuple(m1), tuple(m0), tuple(b0), tuple(b1)], zb, 2)
    for b in pads_:      # 집 바닥 자체는 이웃 단 둘레(margin)에 안 덮이게 다시 찍음
        if not b["pad"].get("z_back"): G.poly_set(b["poly"], b["pad"]["z"], 2)
    order = sorted([P for P in paths if on_ground(P)], key=lambda P: (P["src"] != "INF", P["w"]))
    G.order = {P["id"]: k for k, P in enumerate(order)}
    for k, P in enumerate(order):
        G.path_set(P["pts"], P["w"], 0.0 if P["src"] == "INF" else 0.15, owner=k, blend=P["kind"] not in STAIRS)
    # 갈림길 평판: 공식 길 끝점(노드) 둘레를 그 높이로 → 두 길이 같은 판에서 갈라짐
    for P in order:
        if P["src"] == "INF": continue
        for e in (P["pts"][0], P["pts"][-1]):
            G.disc(e, min(P["w"] / 2 + 0.3, 1.6), e[2])
    return G


# ---------------------------------------------------------------- 3. 옹벽
def _era(x, y, kind_hint):
    """옹벽 종류: 옛 동네(서쪽·신사 쪽·높은 단) = 石積み, 쇼와 = 間知ブロック, 새 집 묶음 = RC. 결정적."""
    h = math.sin(x * 0.37 + y * 0.21) * 0.5 + 0.5
    if kind_hint == "sando" or y > 160 or x < 125: return "ishizumi" if h < 0.75 else "kenchi"
    if kind_hint == "new": return "rc"
    return "kenchi" if h < 0.6 else ("ishizumi" if h < 0.85 else "rc")


def _runs(samples, key):
    """연속 표본을 꺾은선으로 묶음. samples = [(on, data)], 끊기면 새 줄."""
    out, cur = [], []
    for on, dat in samples:
        if on and (not cur or key(cur[-1], dat)): cur.append(dat)
        else:
            if len(cur) >= 2: out.append(cur)
            cur = [dat] if on else []
    if len(cur) >= 2: out.append(cur)
    return out


def retaining(G, buildings, paths, inside):
    """길 가장자리 + 단 둘레에서 높이 차 WALL_MIN 넘는 곳 = 벽. 집 벽이 바로 붙은 곳은 빼고(집 기초가 막음)."""
    bpaths = [Path(_expand(b["poly"], 0.15)) for b in buildings if b.get("src") in ("LOT", "BLD")]
    def in_bld(p): return any(bp.contains_point(p) for bp in bpaths)
    walls = []
    # (a) 길 가장자리
    for P in paths:
        if not on_ground(P) or P["src"] == "INF": continue
        pts = np.asarray(P["pts"], float); hw = P["w"] / 2 + 0.15
        wmin = WALL_MIN_STAIR if P["kind"] in STAIRS else WALL_MIN
        for side in (+1, -1):
            sm = []
            for a, b in zip(pts, pts[1:]):
                L = math.hypot(*(b[:2] - a[:2]))
                if L < 1e-3: continue
                t = (b[:2] - a[:2]) / L; nrm = np.array([-t[1], t[0]]) * side
                n = max(1, int(round(L / 1.0)))
                for k in range(n + (1 if b is pts[-1] else 0)):
                    q = a + (b - a) * (k / n); e = q[:2] + nrm * hw
                    out = G.at(*(q[:2] + nrm * (hw + 0.9))); dz = out - q[2]
                    ok3 = G.kind_at(*(e + nrm * 0.9)) != 3 or dz > 0        # 옆이 다른 길이면 낮은 길 쪽이 벽을 만듦(중복 없음)
                    on = abs(dz) >= wmin and inside(e) and not in_bld(q[:2] + nrm * (hw + 0.6)) and ok3
                    sm.append((on, (float(e[0]), float(e[1]), float(q[2]), float(out), side, P["id"])))
            for run in _runs(sm, lambda u, v: math.hypot(u[0] - v[0], u[1] - v[1]) < 1.6 and (u[3] > u[2]) == (v[3] > v[2])):
                up = run[0][3] > run[0][2]           # 바깥이 높음 = 절토(산쪽) 옹벽, 낮음 = 성토(골짜기쪽) 석축
                walls.append(dict(src="path", path=run[0][5], pts=[[R(p[0]), R(p[1])] for p in run],
                                  top=[R(max(p[2], p[3])) for p in run], bot=[R(min(p[2], p[3])) for p in run],
                                  hi=None, cut=bool(up)))
    # (b) 단·채움 둘레(자기 높이가 바깥보다 높을 때 = 성토 석축, 바깥 자연 땅이 높을 때 = 절토 옹벽)
    regions = []
    for b in buildings:
        pd = b.get("pad")
        if pd and pd["type"] != "F" and b.get("play"): regions.append(("pad", b["id"], _expand(b["poly"], PAD_MARGIN), pd["z"]))
    for f, z in getattr(G, "fill_z", []):
        x0, y0, x1, y1 = f["rect"]
        if (x1 - x0) * (y1 - y0) < 0.5: continue
        regions.append((f["kind"], None, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z))
    for src, bid, poly, zin in regions:
        E = np.asarray(poly, float); n = len(E); c = E.mean(0)
        for i in range(n):
            a, bb = E[i], E[(i + 1) % n]; L = math.hypot(*(bb - a))
            if L < 0.3: continue
            t = (bb - a) / L; nrm = np.array([-t[1], t[0]])
            if (a - c) @ nrm < 0: nrm = -nrm            # 바깥 방향
            sm = []
            for k in range(int(L / 1.0) + 1):
                q = a + (bb - a) * min(1.0, k / max(L, 1e-6))
                op = q + nrm * 0.9; out = G.at(*op)
                okind = G.kind_at(*op)
                if G.at(*(q - nrm * 0.3)) != zin and src != "pad": sm.append((False, None)); continue   # 이 자리는 다른 것이 덮음
                dz = out - zin
                own = (dz <= -WALL_MIN) or (dz >= WALL_MIN and okind == 0)   # 위쪽 이웃 단·채움·길이 높으면 그쪽이 만듦
                on = own and okind != 3 and inside(q) and not in_bld(op)
                sm.append((on, (float(q[0]), float(q[1]), zin, out)))
            for run in _runs(sm, lambda u, v: (u[3] > u[2]) == (v[3] > v[2])):
                up = run[0][3] > run[0][2]
                walls.append(dict(src=src, bld=bid, pts=[[R(p[0]), R(p[1])] for p in run],
                                  top=[R(max(p[2], p[3])) for p in run], bot=[R(min(p[2], p[3])) for p in run],
                                  hi=None, cut=bool(up)))
    # 높은 쪽 방향(법선)과 종류
    for w in walls:
        P = np.asarray(w["pts"], float); d = P[-1] - P[0]; L = np.linalg.norm(d) or 1
        nl = np.array([-d[1], d[0]]) / L                       # 선의 왼쪽
        mid = P[len(P) // 2]
        hl, hr = G.at(*(mid + nl * 0.9)), G.at(*(mid - nl * 0.9))
        w["hi"] = 1 if hl >= hr else -1
        w["h"] = R(max(t - b_ for t, b_ in zip(w["top"], w["bot"])))
        hint = "sando" if str(w.get("path", "")).startswith("SANDO") else ("new" if w["src"] == "pad" and w["h"] > 1.8 else "")
        w["kind"] = _era(mid[0], mid[1], hint)
        w["cap"] = "fence" if (not w["cut"] and w["h"] >= 1.0) else ("block" if w["h"] < 1.0 else "none")
        w["drain_holes"] = int(sum(np.linalg.norm(P[k + 1] - P[k]) for k in range(len(P) - 1)) * w["h"] / 3.0) if w["h"] >= 1.0 else 0
    return walls


def carve(G, walls):
    """벽 높은 쪽 BAND 안 격자점을 낮은 높이로 → 비탈 삼각형이 벽 몸통 안으로 숨음."""
    for w in walls:
        P = np.asarray(w["pts"], float)
        for k in range(len(P) - 1):
            a, b = P[k], P[k + 1]; d = b - a; L = np.linalg.norm(d)
            if L < 1e-6: continue
            nl = np.array([-d[1], d[0]]) / L * w["hi"]
            lo = min(w["bot"][k], w["bot"][k + 1])
            sl = G.win(np.minimum(a, b), np.maximum(a, b), BAND + S)
            px, py = G.GX[sl], G.GY[sl]
            if px.size == 0: continue
            t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / (L * L), 0, 1)
            qx, qy = a[0] + t * d[0], a[1] + t * d[1]
            side = (px - qx) * nl[0] + (py - qy) * nl[1]
            dist = np.hypot(px - qx, py - qy)
            m = (side >= -0.05) & (dist <= BAND)          # 길 칸도 포함(길 띠는 길 높이로 따로 그려지고, 벽 몸통 윗면이 그 밑을 덮음)
            G.H[sl][m] = np.minimum(G.H[sl][m], lo)


# ---------------------------------------------------------------- 4. 현관 계단(아프로치)
def approaches(buildings, paths):
    """단과 길 높이가 다른 집: 길 가장자리 → 단 끝을 잇는 계단 하나(폭 1.0). C 는 옹벽 속 차고·창고 문 자리도."""
    PW = {p["id"]: p for p in paths}
    out = []
    for b in buildings:
        pd = b.get("pad")
        if not pd or not b.get("play") or pd["path_z"] is None or pd["type"] in ("A", "奥"): continue
        acc = PW.get(b.get("access"))
        if acc is None: continue
        fm = np.asarray(pd["front"], float)
        dist, q = _seg_near(fm, acc["pts"])
        if dist > 4.5: continue
        v = fm - q[:2]; L = np.linalg.norm(v)
        if L < 1e-3: continue
        v /= L
        start = q[:2] + v * (acc["w"] / 2)
        if pd["type"] == "F":
            # 길 높이 층 현관 = 길에서 바로(다리 판 하나)
            out.append(dict(bld=b["id"], type="F", a=[R(start[0]), R(start[1]), R(q[2])], b=[R(fm[0]), R(fm[1]), R(q[2])], w=1.2, steps=0,
                            entry_floor=pd["entry_floor"]))
            continue
        end = fm + v * 0.2
        dz = pd["z"] - q[2]; n = max(1, int(round(abs(dz) / 0.17)))
        run = max(np.linalg.norm(end - start), n * 0.28)
        e = start + v * run
        out.append(dict(bld=b["id"], type=pd["type"], a=[R(start[0]), R(start[1]), R(q[2])], b=[R(e[0]), R(e[1]), R(pd["z"])],
                        w=1.0, steps=n, garage=pd["type"] in ("C", "C2")))
    return out


# ---------------------------------------------------------------- 5. 검사
def fit_checks(G, buildings, paths, walls, apps, inside):
    PW = {p["id"]: p for p in paths}
    buried = 0; door_bad = 0; ndoor = 0
    has_app = {a["bld"] for a in apps}
    for b in buildings:
        if not b.get("play") or b["src"] != "LOT": continue
        P = np.asarray(b["poly"], float)
        zf = b["z0"] + 0.45
        mx = -1e9
        for u in np.linspace(0.1, 0.9, 5):
            for v in np.linspace(0.1, 0.9, 5):
                a = P[0] + (P[1] - P[0]) * u; d = P[3] + (P[2] - P[3]) * u; q = a + (d - a) * v
                mx = max(mx, G.at(*q))
        zb = (b.get("pad") or {}).get("z_back")
        if (b.get("pad") or {}).get("type") == "F": continue       # 매달린 집: 길 쪽 아래층은 일부러 땅에 박힌 RC 벽
        if mx - (max(zf, (zb or 0) + 0.45)) > 0.5: buried += 1
        pd = b.get("pad")
        if pd and pd["path_z"] is not None and pd["type"] not in ("奥",):
            ndoor += 1
            entry = pd["z"] if pd["type"] != "F" else pd["path_z"]
            if abs(entry - pd["path_z"]) > 0.6 and b["id"] not in has_app: door_bad += 1
    # 길 띠 ↔ 지형 어긋남
    mis = 0; tot = 0
    for P in paths:
        if not on_ground(P) or P["src"] == "INF": continue          # 비공식 길은 땅을 따라 덮음(make_meshes)
        me = G.order[P["id"]]
        pts = np.asarray(P["pts"], float)
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(np.hypot(*(b[:2] - a[:2])) / 0.5))
            for k in range(n):
                q = a + (b - a) * (k + 0.5) / n
                if G.owner_at(q[0], q[1]) not in (me, -1): continue      # 다른 길이 덮은 곳(갈림·겹침)은 그 길 띠가 보임
                tot += 1
                if abs(G.bil(q[0], q[1], pre=True) - q[2]) > 0.15: mis += 1
    # 길 옆 떨어짐/솟음 0.6 m 넘는데 벽·집 없음
    wl = [np.asarray(w["pts"], float) for w in walls]
    bpaths = [Path(_expand(b["poly"], 0.3)) for b in buildings]
    def near_wall(p):
        for P in wl:
            for a, b in zip(P, P[1:]):
                d = b - a; L2 = float(d @ d) or 1e-9; t = min(1, max(0, float((p - a) @ d) / L2))
                if np.hypot(*(p - (a + d * t))) < 1.0: return True
        return False
    open_m = 0.0; G.open_pts = []
    for P in paths:
        if not on_ground(P) or P["src"] == "INF": continue
        pts = np.asarray(P["pts"], float); hw = P["w"] / 2 + 0.15
        for a, b in zip(pts, pts[1:]):
            L = math.hypot(*(b[:2] - a[:2]))
            if L < 1e-3: continue
            t = (b[:2] - a[:2]) / L; nrm = np.array([-t[1], t[0]])
            for k in range(max(1, int(L))):
                q = a + (b - a) * (k + 0.5) / max(1, int(L))
                for sd in (1, -1):
                    e = q[:2] + nrm * sd * (hw + 0.9)
                    if not inside(e): continue
                    if abs(G.at(*e) - q[2]) < 0.6: continue
                    if near_wall(q[:2] + nrm * sd * hw) or any(bp.contains_point(q[:2] + nrm * sd * (hw + 0.5)) for bp in bpaths): continue
                    open_m += L / max(1, int(L)); G.open_pts.append((float(q[0]), float(q[1])))
    # 45° 넘는 맨땅(벽 몸통·건물 밑 제외)
    gy, gx = np.gradient(G.H, S)
    steep = np.degrees(np.arctan(np.hypot(gx, gy))) > 45
    ins = Path(np.asarray(G.boundary)).contains_points(np.stack([G.GX.ravel(), G.GY.ravel()], 1)).reshape(G.H.shape)
    cover = np.zeros_like(steep)
    for w in walls:
        P = np.asarray(w["pts"], float)
        for k in range(len(P) - 1):
            a, b = P[k], P[k + 1]; d = b - a; L = np.linalg.norm(d)
            if L < 1e-6: continue
            sl = G.win(np.minimum(a, b), np.maximum(a, b), BODY + S)
            px, py = G.GX[sl], G.GY[sl]
            t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / (L * L), 0, 1)
            dist = np.hypot(px - (a[0] + t * d[0]), py - (a[1] + t * d[1]))
            cover[sl] |= dist <= BODY + 0.3
    for b in buildings:
        Pp = np.asarray(b["poly"], float); sl = G.win(Pp.min(0), Pp.max(0), 0.6)
        px, py = G.GX[sl], G.GY[sl]
        if px.size: cover[sl] |= Path(_expand(b["poly"], 0.5)).contains_points(np.stack([px.ravel(), py.ravel()], 1)).reshape(px.shape)
    bare = steep & ins & ~cover
    G.bare = bare
    types = {}
    for b in buildings:
        pd = b.get("pad")
        if pd and b.get("play"): types[pd["type"]] = types.get(pd["type"], 0) + 1
    wlen = {}
    for w in walls:
        P = np.asarray(w["pts"], float); L = float(sum(np.linalg.norm(P[k + 1] - P[k]) for k in range(len(P) - 1)))
        wlen[w["kind"]] = R(wlen.get(w["kind"], 0) + L)
    return dict(buried=buried, door_no_approach=door_bad, doors=ndoor, ribbon_mismatch=mis, ribbon_samples=tot,
                open_edge_m=R(open_m), bare_steep_m2=R(bare.sum() * S * S), pad_types=types, wall_len=wlen,
                wall_count=len(walls), approaches=len(apps))


def finish_grade(boundary, buildings, paths, fills, inside):
    G = build_grid(boundary, buildings, paths, fills)
    G.boundary = boundary
    walls = retaining(G, buildings, paths, inside)
    G.Hpre = G.H.copy()          # 벽 띠 낮추기 전(길 밑 높이 검사용)
    carve(G, walls)
    apps = approaches(buildings, paths)
    fit = fit_checks(G, buildings, paths, walls, apps, inside)
    return G, walls, apps, fit


def height_grid(D):
    """world_v10.json(D) → 최종 높이 격자(Grid). make_meshes.py 용. world.py 가 쓴 retaining 을 그대로 써서 벽 띠를 낮춤."""
    G = build_grid(D["boundary"], D["buildings"], D["paths"], D["fills"])
    G.boundary = D["boundary"]
    G.Hpre = G.H.copy()
    carve(G, D.get("retaining", []))
    return G
