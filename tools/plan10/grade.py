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
    def path_set(s, pts, w, pad=0.0, kind=3, owner=-1, blend=True, skip_bld=False, restamp=False):
        pts = np.asarray(pts, float); hw = w / 2 + pad
        best = {}                                    # 칸마다 이 길에서 가장 가까운 토막만 높이를 줌(넓은 길 꺾인 곳에서 다음 토막 끝 높이로 덮이던 것)
        for a, b in zip(pts, pts[1:]):
            sl = s.win(np.minimum(a[:2], b[:2]), np.maximum(a[:2], b[:2]), hw + S)
            px, py = s.GX[sl], s.GY[sl]
            if px.size == 0: continue
            d = b[:2] - a[:2]; L2 = max(float(d @ d), 1e-9)
            t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / L2, 0, 1)
            dist = np.hypot(px - (a[0] + t * d[0]), py - (a[1] + t * d[1]))
            zp = a[2] + t * (b[2] - a[2])
            key = (sl[0].start, sl[0].stop, sl[1].start, sl[1].stop)
            prev = np.full(dist.shape, np.inf)
            for (j0, j1, i0, i1), arr in best.items():   # 앞 토막들과 겹친 칸: 더 가까운 쪽만
                jj0, jj1, ii0, ii1 = max(j0, key[0]), min(j1, key[1]), max(i0, key[2]), min(i1, key[3])
                if jj0 < jj1 and ii0 < ii1:
                    prev[jj0 - key[0]:jj1 - key[0], ii0 - key[2]:ii1 - key[2]] = np.minimum(prev[jj0 - key[0]:jj1 - key[0], ii0 - key[2]:ii1 - key[2]], arr[jj0 - j0:jj1 - j0, ii0 - i0:ii1 - i0])
            closer = dist < prev - 1e-6
            best[key] = np.minimum(best.get(key, np.full(dist.shape, np.inf)), dist)
            # 가장자리 1 m: 높이 차가 작으면(벽이 안 설 곳) 길 높이에서 바깥 땅으로 부드럽게 → 0.5 m 격자 톱니 없앰
            mb = (dist > hw) & (dist <= hw + BLEND) & (s.kind[sl] < 3) & (np.abs(s.H[sl] - zp) < WALL_MIN * 1.6)
            if blend and mb.any():
                f = ((dist - hw) / BLEND)[mb]; f = f * f * (3 - 2 * f)
                s.H[sl][mb] = zp[mb] + (s.H[sl][mb] - zp[mb]) * f
            m = (dist <= hw) & closer
            if restamp:                             # 갈림길 평판이 기운 길 칸을 평평하게 덮은 것 되돌림(그 길이 주인인 칸만)
                m &= (s.owner[sl] == owner) & (np.abs(s.H[sl] - zp) > 0.12); s.H[sl][m] = zp[m]; continue
            if skip_bld: m &= ~s.bmask[sl]          # 지붕 위를 지나는 비공식 길: 집 안 땅은 건드리지 않음
            s.H[sl][m] = zp[m]; s.kind[sl][m] = kind; s.owner[sl][m] = owner
    def disc(s, c, r, z, kind=4):
        sl = s.win((c[0], c[1]), (c[0], c[1]), r + S)
        px, py = s.GX[sl], s.GY[sl]
        m = np.hypot(px - c[0], py - c[1]) <= r
        m &= ~((s.kind[sl] == 3) & (np.abs(s.H[sl] - z) > 0.12))   # 기운 길(계단·비탈) 칸은 그 길 높이 그대로(띠와 땅이 어긋나지 않게)
        s.H[sl][m] = z; s.kind[sl][m] = kind
    def sample(s, X, Y, arr=None):
        """배열 X, Y 위치의 가장 가까운 격자 값(기본 H)."""
        A = s.H if arr is None else arr
        i = np.clip(np.round((np.asarray(X) - s.x0) / S).astype(int), 0, len(s.xs) - 1)
        j = np.clip(np.round((np.asarray(Y) - s.y0) / S).astype(int), 0, len(s.ys) - 1)
        return A[j, i]
    def in_bld(s, x, y):
        return bool(s.sample(x, y, s.bmask))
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
    G.bmask = np.zeros(G.H.shape, bool)          # 건물 바닥(지붕 길 판정·비공식 길 찍기용)
    for b in buildings:
        Pb = np.asarray(b["poly"], float); sl = G.win(Pb.min(0), Pb.max(0))
        px, py = G.GX[sl], G.GY[sl]
        if px.size: G.bmask[sl] |= Path(Pb).contains_points(np.stack([px.ravel(), py.ravel()], 1)).reshape(px.shape)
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
    # 앞마당 띠(apron): 단 앞변 ~ 접근 길 가장자리 사이(길이 휘면 쐐기꼴)를 단 높이로 → 경계 벽은 길 가장자리 곡선 하나만 섬
    #   (직사각형 단 둘레 벽이 휜 골목 옆에 각지게 서는 것 방지 — 실제 필지 경계는 길을 따라 휨)
    PW = {P["id"]: P for P in paths}
    G.aprons = []
    for b in pads_:
        acc = PW.get(b.get("access")); pd = b["pad"]
        if acc is None or not on_ground(acc) or pd.get("path_z") is None or pd["type"] in ("奥",): continue
        E = np.asarray(_expand(b["poly"], PAD_MARGIN)); k = pd.get("front_edge", 0); n = len(E)
        f0, f1 = E[k], E[(k + 1) % n]
        hw = acc["w"] / 2 + 0.15
        q = []
        for f in (f0, f1):
            d, pp = _seg_near(f, acc["pts"])
            if d > 3.5 or d < hw: q = None; break
            v = (f - pp[:2]) / max(d, 1e-6); q.append(pp[:2] + v * hw)
        if not q: continue
        poly = [tuple(f0), tuple(f1), tuple(q[1]), tuple(q[0])]
        G.poly_set(poly, pd["z"], 2); G.aprons.append((b["id"], poly, pd["z"]))
    # 특별 건물(학교·역·사진관 등 landmark/school): 둘레 1.2 m 를 바닥 높이 단으로(엄밀한 기단). 관통·반지하·지붕 길 건물은 설계대로 둠
    G.bld_pads = []
    for b in buildings:
        if b.get("src") != "BLD" or b.get("role") not in ("school", "landmark") or not b.get("play"): continue
        E = _expand(b["poly"], 1.2); G.poly_set(E, float(b["z0"]), 2); G.bld_pads.append((b["id"], E, float(b["z0"])))
    for b in pads_:      # 집 바닥 자체는 이웃 단 둘레(margin)에 안 덮이게 다시 찍음
        if not b["pad"].get("z_back"): G.poly_set(b["poly"], b["pad"]["z"], 2)
    order = sorted([P for P in paths if on_ground(P)], key=lambda P: (P["src"] != "INF", P["w"]))
    G.order = {P["id"]: k for k, P in enumerate(order)}
    for k, P in enumerate(order):
        G.path_set(P["pts"], P["w"], 0.0 if P["src"] == "INF" else 0.15, owner=k, blend=P["kind"] not in STAIRS, skip_bld=P["src"] == "INF")
    # 갈림길 평판: 공식 길 끝점(노드) 둘레를 그 높이로 → 두 길이 같은 판에서 갈라짐
    for P in order:
        if P["src"] == "INF": continue
        for e in (P["pts"][0], P["pts"][-1]):
            G.disc(e, min(P["w"] / 2 + 0.3, 1.6), e[2])
    _soften_edges(G)
    _limit_slope(G)
    for k, P in enumerate(order):
        if P["src"] != "INF" and P["kind"] in STAIRS | {"shop", "lane", "road", "shortcut"}:
            G.path_set(P["pts"], P["w"], 0.15, owner=k, restamp=True)
    # _snap_strips(G)   # 시험: 집 앞 좁은 띠를 길 높이로 → 맨땅은 줄지만 벽 없는 단차가 늘어 꺼 둠(2026-12-09)
    return G


def _soften_edges(G, passes=2, maxd=0.8):
    """0.5 m 격자로 찍은 단·채움 경계가 계단 톱니로 보이는 것 없앰: 경계 한 칸 띠(길·집 바닥 제외)를 3×3 평균으로.
    3×3 안 높이 차가 maxd 넘는 곳(벽이 설 곳)은 그대로."""
    for _ in range(passes):
        Hn = G.H; K = G.kind
        edge = np.zeros(K.shape, bool); acc = np.zeros(Hn.shape); mn = Hn.copy(); mx = Hn.copy()
        for dj in (-1, 0, 1):
            for di in (-1, 0, 1):
                sh = _shift(Hn, dj, di, np.nan); sh = np.where(np.isnan(sh), Hn, sh)
                acc += sh; mn = np.minimum(mn, sh); mx = np.maximum(mx, sh)
                edge |= _shift(K, dj, di, -1) != K
        m = edge & (K < 2) & ((mx - mn) <= maxd)          # 자연·채움 칸만(단·길·집 바닥 높이는 그대로)
        G.H = np.where(m, acc / 9.0, Hn)


def _limit_slope(G, smax=0.9, iters=24):
    """자연·채움 칸 비탈을 법면 기울기(약 42°, 1:1.1) 안으로: 칸마다 이웃 높이 ± smax·거리 범위로 깎거나 채움.
    양쪽 고정 칸(단·길) 사이가 좁아 범위가 안 맞는 곳(벽 자리)은 그대로 → 옹벽이 섬."""
    free = G.kind < 2
    for _ in range(iters):
        lo = np.full(G.H.shape, -np.inf); hi = np.full(G.H.shape, np.inf)
        for dj in (-1, 0, 1):
            for di in (-1, 0, 1):
                if not dj and not di: continue
                d = S * math.hypot(dj, di) * smax
                sh = _shift(G.H, dj, di, np.nan)
                lo = np.where(np.isnan(sh), lo, np.maximum(lo, sh - d))
                hi = np.where(np.isnan(sh), hi, np.minimum(hi, sh + d))
        ok = free & (lo <= hi)
        Hn = np.where(ok, np.clip(G.H, lo, hi), G.H)
        if np.abs(Hn - G.H).max() < 1e-3: G.H = Hn; break
        G.H = Hn


def _shift(A, dj, di, fill):
    out = np.full_like(A, fill)
    H, W = A.shape
    out[max(dj, 0):H + min(dj, 0), max(di, 0):W + min(di, 0)] = A[max(-dj, 0):H + min(-dj, 0), max(-di, 0):W + min(-di, 0)]
    return out


def _snap_strips(G, r=2):
    """집 벽과 길 사이 0.75 m 안 좁은 띠(단 둘레·채움 조각)는 길 높이로 → 길에서 집 기초가 바로 서는 꼴(감천마을 골목).
    그 띠를 단 높이로 두면 0.5 m 격자에 45° 넘는 맨흙 비탈 줄이 생김."""
    path = (G.kind >= 3) & ~G.bmask
    zp = np.where(path, G.H, np.nan)
    near_p = np.zeros_like(path); near_b = np.zeros_like(path); zbest = np.full(G.H.shape, np.nan)
    for dj in range(-r, r + 1):
        for di in range(-r, r + 1):
            if dj * dj + di * di > r * r + 1: continue
            sp = _shift(path, dj, di, False); near_p |= sp
            near_b |= _shift(G.bmask, dj, di, False)
            z = _shift(zp, dj, di, np.nan)
            zbest = np.where(np.isnan(zbest), z, np.where(np.isnan(z), zbest, np.fmax(zbest, z)))
    m = near_p & near_b & ~G.bmask & (G.kind > 0) & (G.kind < 3) & ~np.isnan(zbest) & (G.H - zbest >= WALL_MIN)   # 길이 낮을 때만(높으면 집을 묻음)
    G.H[m] = zbest[m]; G.kind[m] = 3
    G.snapped = int(m.sum())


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
                    on = abs(dz) >= wmin and inside(e) and not in_bld(q[:2] + nrm * (hw + 0.2)) and ok3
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
    for bid, poly, z in getattr(G, "bld_pads", []):
        regions.append(("pad", bid, poly, z))
    for bid, poly, z in getattr(G, "aprons", []):
        regions.append(("pad", bid, poly, z))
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
    walls = tidy(G, walls)
    return _wall_attrs(G, walls)


def _wall_attrs(G, walls):
    # 높은 쪽 방향(법선)과 종류
    for w in walls:
        P = np.asarray(w["pts"], float)
        # 높은 쪽 = 변마다 높은 쪽(+1 왼쪽)의 길이 가중 다수결(휜·꺾인 벽도 맞게)
        vote = sum(_hi_side(G, P[k], P[k + 1]) * float(np.linalg.norm(P[k + 1] - P[k])) for k in range(len(P) - 1))
        w["hi"] = 1 if vote >= 0 else -1
        km = max(range(len(P) - 1), key=lambda k: float(np.linalg.norm(P[k + 1] - P[k])))
        mid = (P[km] + P[km + 1]) / 2; d = P[km + 1] - P[km]; nl = np.array([-d[1], d[0]]) / (np.linalg.norm(d) or 1)
        hk = G.kind_at(*(mid + nl * w["hi"] * 0.9))           # 벽 위(높은 쪽)에 무엇이 있나: 0 자연 1 채움 2 단 3 길 4 평판
        w["cut"] = hk in (0, 1)                                # 위가 흙 = 흙막이(절토). 위가 길·단 = 사람이 서는 곳(성토)
        w["h"] = R(max(t - b_ for t, b_ in zip(w["top"], w["bot"])))
        hint = "sando" if str(w.get("path", "")).startswith("SANDO") else ("new" if w["src"] == "pad" and w["h"] > 1.8 else "")
        w["kind"] = _era(mid[0], mid[1], hint)
        # 위에 서는 곳: 길이면 파이프 난간(0.6 m↑), 집 단이면 블록 담 한 켜(경계), 흙이면 없음
        w["cap"] = "fence" if (hk >= 3 and w["h"] >= 0.6) else ("block" if hk == 2 else "none")
        w["drain_holes"] = int(sum(np.linalg.norm(P[k + 1] - P[k]) for k in range(len(P) - 1)) * w["h"] / 3.0) if w["h"] >= 1.0 else 0
    return walls


def _hi_side(G, a, b):
    """선분 a→b 의 높은 쪽: +1 = 왼쪽."""
    d = np.asarray(b, float) - np.asarray(a, float); L = np.linalg.norm(d)
    if L < 1e-6: return 0
    nl = np.array([-d[1], d[0]]) / L; m = (np.asarray(a, float) + np.asarray(b, float)) / 2
    return 1 if G.at(*(m + nl * 0.9)) >= G.at(*(m - nl * 0.9)) else -1


def smooth_line(pts, top, bot, keep_deg=50.0, it=2):
    """휜 골목을 따라가는 벽 선: 1 m 표본 꺾은선 → 부드러운 곡선(Chaikin 2번). 50° 넘게 꺾인 진짜 모서리는 그대로 둠.
    돌려줌: (pts, top, bot, curved) — curved = 휜 곳이 있음(언리얼에서 스플라인으로 세울 후보)."""
    P = [np.array(p[:2], float) for p in pts]; T = list(map(float, top)); B = list(map(float, bot))
    if len(P) < 3: return [[R(v) for v in p] for p in P], [R(v) for v in T], [R(v) for v in B], False
    def ang(a, b, c):
        u, v = b - a, c - b; nu, nv = np.linalg.norm(u), np.linalg.norm(v)
        if nu < 1e-6 or nv < 1e-6: return 0.0
        return math.degrees(math.acos(max(-1.0, min(1.0, float(u @ v) / (nu * nv)))))
    curved = any(5.0 < ang(P[i - 1], P[i], P[i + 1]) < keep_deg for i in range(1, len(P) - 1))
    if not curved: return [[R(v) for v in p] for p in P], [R(v) for v in T], [R(v) for v in B], False
    for _ in range(it):
        nP, nT, nB = [P[0]], [T[0]], [B[0]]
        for i in range(len(P) - 1):
            a, b = P[i], P[i + 1]
            sharp_a = 0 < i and ang(P[i - 1], P[i], P[i + 1]) >= keep_deg
            sharp_b = i + 1 < len(P) - 1 and ang(P[i], P[i + 1], P[i + 2]) >= keep_deg
            for f, sharp in ((0.25, sharp_a), (0.75, sharp_b)):
                if sharp: continue
                nP.append(a + (b - a) * f); nT.append(T[i] + (T[i + 1] - T[i]) * f); nB.append(B[i] + (B[i + 1] - B[i]) * f)
            if sharp_b: nP.append(b); nT.append(T[i + 1]); nB.append(B[i + 1])
        nP.append(P[-1]); nT.append(T[-1]); nB.append(B[-1])
        P, T, B = nP, nT, nB
    # 0.4 m 안으로 붙은 점은 하나로
    out = [0]
    for i in range(1, len(P)):
        if np.linalg.norm(P[i] - P[out[-1]]) >= 0.4 or i == len(P) - 1: out.append(i)
    return [[R(P[i][0]), R(P[i][1])] for i in out], [R(T[i]) for i in out], [R(B[i]) for i in out], True


def _rdp_idx(P, eps):
    if len(P) < 3: return list(range(len(P)))
    a, b = P[0], P[-1]; ab = b - a; L = np.linalg.norm(ab) or 1e-9
    d = np.abs(ab[0] * (P[1:-1, 1] - a[1]) - ab[1] * (P[1:-1, 0] - a[0])) / L
    k = int(np.argmax(d)) + 1
    if d[k - 1] <= eps: return [0, len(P) - 1]
    l = _rdp_idx(P[:k + 1], eps); r = _rdp_idx(P[k:], eps)
    return l[:-1] + [k + i for i in r]


def tidy(G, walls, JOIN=1.2, MIN_KEEP=1.5, simplify=0.0):
    """옹벽 토막 정리: 끝이 맞닿고(JOIN m 안) 같은 쪽이 높은 토막끼리 한 줄로 잇고, 1 m 안 되는 낮은 토막은 이웃에 흡수.
    (채움 사각형·단 둘레가 잘게 쪼개 만든 1~2 m 토막이 줄지어 생기는 것 → 실제 동네처럼 길게 이어진 석축)"""
    W = [dict(w, pts=[list(p) for p in w["pts"]], top=list(w["top"]), bot=list(w["bot"])) for w in walls]
    def side_ok(pts):
        s0 = None
        for a, b in zip(pts, pts[1:]):
            h = _hi_side(G, a, b)
            if h == 0: continue
            if s0 is None: s0 = h
            elif h != s0: return False
        return True
    def cat(A, B):
        # A 끝에 B 를 이음(B 는 이미 방향 맞춤). 겹친 점은 하나로
        if math.dist(A["pts"][-1], B["pts"][0]) < 0.25:
            return A["pts"] + B["pts"][1:], A["top"] + B["top"][1:], A["bot"] + B["bot"][1:]
        return A["pts"] + B["pts"], A["top"] + B["top"], A["bot"] + B["bot"]
    def rev(w): return dict(w, pts=w["pts"][::-1], top=w["top"][::-1], bot=w["bot"][::-1])
    changed = True
    while changed:
        changed = False
        ends = {}
        for k, w in enumerate(W):
            for e in (0, -1):
                key = (round(w["pts"][e][0] / JOIN), round(w["pts"][e][1] / JOIN))
                ends.setdefault(key, []).append(k)
        dead = set()
        for k, A in enumerate(W):
            if k in dead: continue
            for tries in range(2):
                tail = A["pts"][-1]
                best = None
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        for j in ends.get((round(tail[0] / JOIN) + dx, round(tail[1] / JOIN) + dy), []):
                            if j == k or j in dead: continue
                            B = W[j]
                            for Bo in (B, rev(B)):
                                d = math.dist(tail, Bo["pts"][0])
                                if d > JOIN: continue
                                # 꺾임이 너무 크면(되돌아감) 안 이음
                                if len(A["pts"]) >= 2 and len(Bo["pts"]) >= 2:
                                    u = np.subtract(A["pts"][-1], A["pts"][-2]); v = np.subtract(Bo["pts"][1], Bo["pts"][0])
                                    if np.dot(u, v) < -0.2 * np.linalg.norm(u) * np.linalg.norm(v): continue
                                pts, top, bot = cat(A, Bo)
                                if not side_ok(pts): continue
                                if best is None or d < best[0]: best = (d, j, pts, top, bot)
                if best is None:
                    A = rev(A); W[k] = A
                    continue
                _, j, pts, top, bot = best
                A = dict(A, pts=pts, top=top, bot=bot, cut=bool(sum(t > b for t, b in zip(top, bot)) and A["cut"] or W[j]["cut"])); W[k] = A; dead.add(j); changed = True
        W = [w for k, w in enumerate(W) if k not in dead]
    out = []
    for w in W:
        if simplify and len(w["pts"]) > 2:     # 격자 경계로 만든 계단꼴(ㄱㄴ) 선 → 대각·곡선으로
            ix = _rdp_idx(np.asarray(w["pts"], float), simplify)
            w["pts"] = [w["pts"][i] for i in ix]; w["top"] = [max(w["top"][i:j + 1]) for i, j in zip(ix, ix[1:] + [ix[-1]])]
            w["bot"] = [min(w["bot"][i:j + 1]) for i, j in zip(ix, ix[1:] + [ix[-1]])]
        w["pts"], w["top"], w["bot"], w["curved"] = smooth_line(w["pts"], w["top"], w["bot"])
        P = np.asarray(w["pts"], float); L = float(np.sum(np.hypot(*np.diff(P, axis=0).T))) if len(P) > 1 else 0.0
        h = max(t - b for t, b in zip(w["top"], w["bot"]))
        if L < MIN_KEEP and h < 0.6: continue          # 1 m 안 되는 낮은 토막 = 법면(비탈)로 둠
        out.append(w)
    return out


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
    open_m = 0.0; G.open_pts = []; G.open_info = []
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
                    ee = q[:2] + nrm * sd * hw
                    G.open_info.append(dict(path=P["id"], x=float(ee[0]), y=float(ee[1]), z=float(q[2]), dz=float(G.at(*e) - q[2]), n=(float(nrm[0] * sd), float(nrm[1] * sd))))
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


def contacts(G, buildings, inside):
    """집·건물 벽과 땅이 만나는 모양(면마다). make_houses 가 창·문을 뺄 면, make_meshes 가 기초 치마벽을 그릴 곳.
    b['contact'] = [{e: 변 번호, lo/hi: 바깥 땅 높이 - z0 (최소·최대), earth: 땅이 바닥 위 0.3 m 넘게 덮은 길이,
                      skirt: 땅이 z0 아래로 0.15 m 넘게 떨어진 길이, buried_to: 그 면에서 땅이 덮은 최고 높이(절대)}]
    돌려줌: 기초 치마벽(foundation) 목록 = 건물 바닥(z0)과 낮은 바깥 땅 사이를 막는 콘크리트 띠(떠 보이는 집 없앰)."""
    fnd = []
    for b in buildings:
        P = np.asarray(b["poly"], float); n = len(P); c = P.mean(0)
        if not b.get("play") and not inside(tuple(c)): continue
        z0 = float(b["z0"]); res = []
        for k in range(n):
            a, bb = P[k], P[(k + 1) % n]; d = bb - a; L = float(np.linalg.norm(d))
            if L < 0.2: continue
            nrm = np.array([d[1], -d[0]]) / L
            if (a - c) @ nrm < 0: nrm = -nrm
            m = max(2, int(L / 0.5) + 1)
            hs = []; run = []
            for t in np.linspace(0.02, 0.98, m):
                q = a + d * t
                g = float(G.sample(*(q + nrm * 0.35), G.Hpre))         # 벽 띠 낮추기 전(벽 몸통 윗면 = 이 높이)
                hs.append(g - z0)
                run.append((float(q[0]), float(q[1]), g))
            hs = np.asarray(hs); seg = L / m
            res.append(dict(e=k, lo=R(hs.min()), hi=R(hs.max()), earth=R(float((hs > 0.3).sum()) * seg), skirt=R(float((hs < -0.15).sum()) * seg),
                            buried_to=R(z0 + max(0.0, float(hs.max())))))
            # 치마벽: 땅이 바닥보다 0.15 m 넘게 낮은 연속 구간
            cur = []
            for it in run + [None]:
                if it is not None and it[2] < z0 - 0.15: cur.append(it); continue
                if len(cur) >= 2:
                    hh = z0 - min(p[2] for p in cur); mx, my = cur[len(cur) // 2][:2]
                    fnd.append(dict(bld=b["id"], pts=[[R(p[0]), R(p[1])] for p in cur], top=R(z0), bot=[R(p[2] - 0.15) for p in cur],
                                    out=[R(nrm[0]), R(nrm[1])], h=R(hh),
                                    kind="kiso" if hh < 0.9 else _era(mx, my, "new" if b["src"] == "LOT" and hh > 1.8 else "")))
                cur = []
        b["contact"] = res
    return fnd


DRAIN_KINDS = {"lane", "stair", "plaza", "shop", "road", "sando", "shortcut"}


def drains(G, paths, inside, walls):
    """배수(側溝): 공식 길마다 한쪽(산 쪽 = 바깥 땅이 높은 쪽, 절토 옹벽 밑) 가장자리에 U자 측구.
    폭 1.8 m 안 좁은 골목은 가운데 덮개 배수로(センター側溝), 계단 길은 옆 물길(階段側溝, 디딤판 옆 경사 홈).
    물은 길 따라 내려가 낮은 끝에서 다음 길 측구나 개울(朝霧川)로 → outfalls.
    돌려줌: (drains[], outfalls[])"""
    out, falls = [], []
    for P in paths:
        if not on_ground(P) or P["src"] == "INF" or P["kind"] not in DRAIN_KINDS: continue
        pts = np.asarray(P["pts"], float)
        if len(pts) < 2: continue
        L = float(np.sum(np.hypot(*np.diff(pts[:, :2], axis=0).T)))
        if L < 3.0: continue
        hw = P["w"] / 2
        # 어느 쪽이 높은가(길이 전체 평균)
        score = 0.0
        for a, b in zip(pts, pts[1:]):
            d = b[:2] - a[:2]; Ls = np.linalg.norm(d)
            if Ls < 1e-3: continue
            nl = np.array([-d[1], d[0]]) / Ls
            for t in np.linspace(0.1, 0.9, max(2, int(Ls / 2))):
                q = a[:2] + d * t
                score += (G.at(*(q + nl * (hw + 1.0))) - G.at(*(q - nl * (hw + 1.0))))
        side = 1 if score >= 0 else -1
        if P["kind"] in ("stair", "sando"): typ, w, off = "stair_channel", 0.22, hw - 0.14
        elif P["w"] <= 1.8: typ, w, off = "center_lid", 0.25, 0.0
        elif P["kind"] in ("plaza",): typ, w, off = "grating", 0.3, hw - 0.25
        else: typ, w, off = "u_ditch", 0.3, hw - 0.2
        line = []
        for a, b in zip(pts, pts[1:]):
            d = b[:2] - a[:2]; Ls = np.linalg.norm(d)
            if Ls < 1e-3: continue
            nl = np.array([-d[1], d[0]]) / Ls * side
            for t in np.linspace(0, 1, max(2, int(Ls / 1.0) + 1)):
                q = a + (b - a) * t
                e = q[:2] + nl * off
                line.append((float(e[0]), float(e[1]), float(q[2])))
        line = [p for k, p in enumerate(line) if k == 0 or math.dist(p[:2], line[k - 1][:2]) > 0.3]
        line = [p for p in line if inside(p[:2])]
        if len(line) < 2: continue
        lo = min((line[0], line[-1]), key=lambda p: p[2])
        out.append(dict(path=P["id"], type=typ, w=w, side=side, pts=[[R(v) for v in p] for p in line],
                        lid="grating" if typ in ("grating",) or P["kind"] == "shop" else ("concrete" if typ != "stair_channel" else "open"),
                        down=[R(v) for v in lo], len=R(L)))
    # 물이 빠지는 곳: 측구 낮은 끝이 다른 측구 위가 아니면 집수정(桝) → 개울 쪽 관로
    ends = [(d["down"], d["path"]) for d in out]
    allp = [(np.asarray(d["pts"], float), d["path"]) for d in out]
    for (p, pid) in ends:
        best = 9.0
        for A, qid in allp:
            if qid == pid: continue
            best = min(best, float(np.min(np.hypot(A[:, 0] - p[0], A[:, 1] - p[1]))))
        river = abs(p[1] - geo.yc(p[0])) < 12.0
        falls.append(dict(at=p, path=pid, to="river" if river else ("ditch" if best < 2.5 else "pipe"), masu=True))
    return out, falls


def guards(info):
    """벽도 집도 없는데 길 옆이 0.6 m 넘게 떨어지거나 솟은 곳(벽을 세우기엔 짧거나 다른 길·문과 겹치는 자리).
    떨어지는 쪽 = 転落防止 파이프 난간, 솟는 쪽 = 낮은 흙막이(土留め) 블록 두 켜 + 법면. 같은 길에서 1.5 m 안 이웃 점끼리 한 줄."""
    out = []
    by = {}
    for o in info: by.setdefault((o["path"], o["n"][0] > 0, o["n"][1] > 0, o["dz"] < 0), []).append(o)
    for (pid, _, _, drop), lst in by.items():
        lst.sort(key=lambda o: (o["x"], o["y"]))
        runs, cur = [], []
        for o in lst:
            if cur and math.hypot(o["x"] - cur[-1]["x"], o["y"] - cur[-1]["y"]) > 1.6: runs.append(cur); cur = []
            cur.append(o)
        if cur: runs.append(cur)
        for r in runs:
            pts = [[R(o["x"]), R(o["y"]), R(o["z"])] for o in r]
            if len(pts) == 1:          # 점 하나 = 길이 1 m 짜리 토막
                n = r[0]["n"]; t = (-n[1], n[0])
                pts = [[R(r[0]["x"] - t[0] * 0.5), R(r[0]["y"] - t[1] * 0.5), R(r[0]["z"])], [R(r[0]["x"] + t[0] * 0.5), R(r[0]["y"] + t[1] * 0.5), R(r[0]["z"])]]
            out.append(dict(path=pid, kind="rail" if drop else "dodome", pts=pts, out=[R(v) for v in r[0]["n"]],
                            h=R(max(abs(o["dz"]) for o in r))))
    return out


def residual_walls(G, inside, dzmin=0.6):
    """조성 뒤에도 45° 넘는 맨땅으로 남은 단차(벽 규칙이 놓친 곳: 단 모서리·채움 조각·길끼리 붙은 곳).
    맨땅 칸 둘레 격자 칸 쌍 중 높이 차 dzmin 넘는 경계에 0.5 m 벽 토막 → tidy 로 잇고 곡선화."""
    bare = G.bare.copy()
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1): bare = bare | _shift(G.bare, dj, di, False)
    Hp = G.Hpre; segs = []
    ny, nx = Hp.shape
    for axis in (0, 1):
        if axis == 1: a, b = Hp[:, :-1], Hp[:, 1:]; ma = bare[:, :-1] | bare[:, 1:]; bm = G.bmask[:, :-1] | G.bmask[:, 1:]
        else: a, b = Hp[:-1, :], Hp[1:, :]; ma = bare[:-1, :] | bare[1:, :]; bm = G.bmask[:-1, :] | G.bmask[1:, :]
        m = ma & ~bm & (np.abs(a - b) >= dzmin)
        for j, i in zip(*np.nonzero(m)):
            if axis == 1:
                x = G.xs[i] + S / 2; y = G.ys[j]; p0, p1 = (x, y - S / 2), (x, y + S / 2)
            else:
                x = G.xs[i]; y = G.ys[j] + S / 2; p0, p1 = (x - S / 2, y), (x + S / 2, y)
            if not inside((x, y)): continue
            hi_, lo_ = float(max(a[j, i], b[j, i])), float(min(a[j, i], b[j, i]))
            segs.append(dict(src="residual", bld=None, pts=[[R(p0[0]), R(p0[1])], [R(p1[0]), R(p1[1])]], top=[R(hi_)] * 2, bot=[R(lo_)] * 2, hi=None, cut=False))
    if not segs: return []
    W = tidy(G, segs, JOIN=0.3, MIN_KEEP=1.0, simplify=0.45)
    return _wall_attrs(G, W)


def finish_grade(boundary, buildings, paths, fills, inside):
    G = build_grid(boundary, buildings, paths, fills)
    G.boundary = boundary
    walls = retaining(G, buildings, paths, inside)
    G.Hpre = G.H.copy()          # 벽 띠 낮추기 전(길 밑 높이 검사용)
    carve(G, walls)
    apps = approaches(buildings, paths)
    fit = fit_checks(G, buildings, paths, walls, apps, inside)
    # 남은 45° 넘는 맨땅(벽이 안 선 단차) → 그 단차를 따라 벽을 하나 더(residual) 세우고 다시 낮춤
    extra = residual_walls(G, inside)
    if extra:
        carve(G, extra)
        walls = _wall_attrs(G, tidy(G, walls + extra, JOIN=0.8, MIN_KEEP=0.0))   # 남은 벽 토막을 원래 벽 끝과 이음
        fit = fit_checks(G, buildings, paths, walls, apps, inside)
        fit["residual_walls"] = len(extra)
    G.foundations = contacts(G, buildings, inside)
    G.drains, G.outfalls = drains(G, paths, inside, walls)
    G.guards = guards(G.open_info)
    fit["guard_m"] = R(sum(math.dist(g["pts"][0][:2], g["pts"][-1][:2]) + 1.0 for g in G.guards))
    fit["drain_m"] = R(sum(d["len"] for d in G.drains)); fit["masu"] = len(G.outfalls)
    fit["foundation_m"] = R(sum(math.dist(f["pts"][0], f["pts"][-1]) for f in G.foundations))
    fit["earth_faces"] = sum(1 for b in buildings for e in b.get("contact", []) if e["earth"] > 0.5)
    return G, walls, apps, fit


def height_grid(D):
    """world_v10.json(D) → 최종 높이 격자(Grid). make_meshes.py 용. world.py 가 쓴 retaining 을 그대로 써서 벽 띠를 낮춤."""
    G = build_grid(D["boundary"], D["buildings"], D["paths"], D["fills"])
    G.boundary = D["boundary"]
    G.Hpre = G.H.copy()
    carve(G, D.get("retaining", []))
    return G
