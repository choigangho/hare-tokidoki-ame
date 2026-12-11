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
    for b in buildings:  # 직사각형 アパート 앞·뒤 마당 단(zone yards, 2026-12-10)
        for ypoly, yz in b.get("yards", []):
            G.poly_set(ypoly, float(yz), 2); G.bld_pads.append((b["id"] + ":yard", ypoly, float(yz)))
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
    G.tunnels = _tunnels(G, paths, buildings)
    for k, P in enumerate(order):
        if P["src"] != "INF" and P["kind"] in STAIRS | {"shop", "lane", "road", "shortcut"}:
            G.path_set(P["pts"], P["w"], 0.15, owner=k, restamp=True)
    # _snap_strips(G)   # 시험: 집 앞 좁은 띠를 길 높이로 → 맨땅은 줄지만 벽 없는 단차가 늘어 꺼 둠(2026-12-09)
    return G


TUNNEL_KINDS = ("tunnel", "ustair")
COVER_MIN = 0.6      # 굴 천장 위 흙 최소 두께(이보다 얇으면 흙을 덮어 둔덕, 덮을 수 없으면 콘크리트 상자가 드러남)


def _tunnels(G, paths, buildings=()):
    """지하 길(굴·흙 속 계단) 구조: 콘크리트 상자(벽·천장·바닥) + 입구 면벽(坑門) + 입구 앞 파낸 길(切通し).
    격자: 입구 앞(땅이 천장보다 낮은 열린 구간)은 길 높이로 파고, 덮인 구간 위 흙이 얇으면 빈 땅(자연·채움)만 둔덕으로 덮음.
    G.holes: 굴 입구에서 지형 삼각형이 굴 안을 막는 칸 → make_meshes 가 지형에서 뺌.
    돌려줌: [{path, w, clear, pts(점마다 x,y,z,covered), portals[{at, dir, z, top}], exposed_m(덮지 못해 상자가 드러난 길이)}]"""
    out = []
    G.holes = np.zeros(G.H.shape, bool)
    # 굴끼리 만나는 끝(갈림방)은 땅 속 → 입구 아님
    ends = {}
    for P in paths:
        if P["kind"] in TUNNEL_KINDS or P["kind"] in ("indoor", "through"):
            for e in (P["pts"][0], P["pts"][-1]): ends[(round(e[0], 1), round(e[1], 1))] = ends.get((round(e[0], 1), round(e[1], 1)), 0) + 1
    ground = [Q for Q in paths if on_ground(Q) and Q["src"] != "INF"]
    BP = [b["poly"] for b in buildings if b.get("play", True)]
    for P in paths:
        if P["kind"] not in TUNNEL_KINDS: continue
        w = float(P["w"]); clear = float(P.get("clear") or 2.0); hw = w / 2 + 0.3
        pts = np.asarray(P["pts"], float)
        samp = []
        for a, b in zip(pts, pts[1:]):
            L = float(np.linalg.norm(b[:2] - a[:2])); n = max(1, int(L / 0.5))
            for k in range(n): samp.append(a + (b - a) * (k / n))
        samp.append(pts[-1]); samp = np.asarray(samp)
        cov = []
        for q in samp:
            crown = q[2] + clear + 0.3                      # 천장 판 두께 0.3
            cov.append(G.at(q[0], q[1]) >= crown + 0.05)
        cov = np.asarray(cov)
        # 설계상 지하 길: 끝(입구) 2.5 m 밖은 땅이 낮아도 '덮인 곳'(둔덕을 덮거나 상자가 드러남) — 통째로 파서 열린 길이 되지 않게
        arc = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(samp[:, :2], axis=0).T))])
        def is_open(e):      # 땅 위 길에 닿는 끝만 입구(갈림방·막다른 방·건물 안 뚜껑문은 아님)
            if ends.get((round(e[0], 1), round(e[1], 1)), 0) > 1: return False
            if any(Path(bp).contains_point(e[:2]) for bp in BP): return False   # 건물 안 끝(뚜껑문·지하실 계단) — 바깥 땅을 파서 열린 도랑을 만들지 않게(SD_cellar)
            for Q in ground:
                d, q = _seg_near(e, Q["pts"])
                if d <= Q["w"] / 2 + 1.5 and abs(q[2] - e[2]) < 1.0: return True
            return False
        open_a, open_b = is_open(P["pts"][0]), is_open(P["pts"][-1])
        cov = cov | (((arc > 2.5) | ~open_a) & ((arc < arc[-1] - 2.5) | ~open_b))
        # 붙는 땅 위 길 폭 + 0.3 m 안은 늘 열림(입구 면벽이 길 위에 서지 않게 — 예: U1 이 K 길 한가운데서 시작).
        # 굴 바닥이 그 길과 같은 높이(±0.15 m)인 곳만 — 비탈로 내려가는 굴(X2·X4)은 그대로(길 띠를 파 내려 낙차가 생김)
        for k, q in enumerate(samp):
            if not ((open_a and arc[k] < 6.0) or (open_b and arc[k] > arc[-1] - 6.0)): continue
            for Q in ground:
                d, qq = _seg_near(q, Q["pts"])
                if d <= Q["w"] / 2 + 0.3 and abs(qq[2] - q[2]) < 0.15: cov[k] = False; break
        exposed = 0.0
        for k, q in enumerate(samp):
            crown = q[2] + clear + 0.3
            t = samp[min(k + 1, len(samp) - 1)][:2] - samp[max(k - 1, 0)][:2]; t = t / (np.linalg.norm(t) or 1); nrm = np.array([-t[1], t[0]])
            sl = G.win(q[:2], q[:2], hw + 1.6); px, py = G.GX[sl], G.GY[sl]
            if px.size == 0: continue
            dist = np.abs((px - q[0]) * nrm[0] + (py - q[1]) * nrm[1]); along = np.abs((px - q[0]) * t[0] + (py - q[1]) * t[1])
            near = along <= 0.3
            if not cov[k]:
                # 열린 구간: 길 높이로 파냄(양옆은 옹벽/residual 이 세움)
                m = near & (dist <= hw) & (G.H[sl] > q[2])
                G.H[sl][m] = q[2]; G.kind[sl][m] = 3
            else:
                # 덮인 구간: 위 흙이 얇으면 빈 땅만 둔덕으로(천장 + COVER_MIN)
                want = crown + COVER_MIN
                m = near & (dist <= hw + 1.0) & (G.kind[sl] < 2) & (G.H[sl] < want)
                G.H[sl][m] = want
                # 단·법면(kind ≥ 2)은 높이를 못 바꿈 → 굴 안(바닥 ~ 천장)을 지나는 칸은 지형에서 뺌(X4·SC_ust 안에 法面이 튀어나왔음)
                m2 = (np.hypot(px - q[0], py - q[1]) <= hw + 0.2) & (G.H[sl] > q[2] + 0.15) & (G.H[sl] < crown + 1.2)   # 칸 꼭짓점 하나가 천장 위여도 칸은 굴을 지남. 원판(0.5 m 마다)이라 꺾이는 곳 바깥도 덮음(SD_cellar 187.5,65.5)
                G.holes[sl] |= m2
                if G.at(q[0], q[1]) < want - 0.05: exposed += 0.5
        # 입구(열림 → 덮임 바뀌는 곳). 열린 끝인데 처음부터 덮였으면 끝 자체가 입구
        portals = []
        if open_a and cov[0]: cov[0] = False
        if open_b and cov[-1]: cov[-1] = False
        for k in range(len(samp) - 1):
            if cov[k] != cov[k + 1]:
                inside_k = k + 1 if cov[k + 1] else k; out_k = k if cov[k + 1] else k + 1
                q = samp[inside_k]; d = samp[inside_k][:2] - samp[out_k][:2]; d = d / (np.linalg.norm(d) or 1)
                portals.append(dict(at=[R(q[0]), R(q[1])], dir=[R(d[0]), R(d[1])], z=R(q[2]), top=R(q[2] + clear + 0.3 + 0.5)))
                # 입구 바로 안쪽 2 m: 지형 칸이 굴 안을 막지 않게 구멍
                for k2 in range(inside_k, min(len(samp), inside_k + 5)) if cov[k + 1] else range(max(0, inside_k - 4), inside_k + 1):
                    qq = samp[k2]
                    sl = G.win(qq[:2], qq[:2], hw); px, py = G.GX[sl], G.GY[sl]
                    m = np.hypot(px - qq[0], py - qq[1]) <= hw
                    G.holes[sl] |= m
        dd = []
        for p_ in portals:
            if all(math.dist(p_["at"], q_["at"]) > 3.0 for q_ in dd): dd.append(p_)
        portals = dd
        out.append(dict(path=P["id"], kind=P["kind"], w=w, clear=clear, pts=[[R(q[0]), R(q[1]), R(q[2]), bool(c)] for q, c in zip(samp[::2], cov[::2])],
                        portals=portals, exposed_m=R(exposed)))
    return out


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


_PW = {}
RAIL_TYPES = {   # 난간 종류(고증): 높이·모양 — make_meshes 가 모양을 다르게 그림
    "guardrail": "도로용 흰 波形 가드레일(넓은 길·찻길 옆)",
    "pipe_galv": "아연도금 단관 2단(골목 표준, 은회색)", "pipe_green": "녹색 칠 파이프 2단(쇼와 골목)", "pipe_cream": "크림색 칠 파이프 2단",
    "alu_lattice": "알루미늄 세로 격자(새 집 단 위)", "wood_rail": "통나무·대나무 울(옛 동네·산 쪽)",
    "ishi_saku": "돌기둥 울타리(石柵, 신사 참도 근처)", "mesh_fence": "철망 펜스(선로·학교 옆)", "kawa_rail": "녹색 하천 난간(개울가)",
    "handrail": "계단 한쪽 손잡이 파이프",
}


def rail_type(x, y, path=None, on="path"):
    """자리·길에 맞는 난간 종류(결정적). 같은 25 m 동네 칸은 같은 칠 → 이웃끼리 어울리고 동네마다 다름."""
    P = _PW.get(path) if path else None
    if P is not None and P["kind"] in ("stair",): return "handrail"                 # 계단엔 가드레일 말고 손잡이 난간
    if P is not None and P["kind"] in ("plaza", "shop"): return "pipe_cream"        # 광장·상점길 = 보행자 방호책(크림색 파이프), 차도 가드레일 아님
    if P is not None and P["kind"] in ("road",) or (P is not None and P["w"] >= 4.0): return "guardrail"
    if abs(y - geo.RAIL_Y(x)) < 9: return "mesh_fence"
    if abs(y - geo.yc(x)) < 9: return "kawa_rail"
    if (P is not None and str(P["id"]).startswith("SANDO")) or (abs(x - 113) < 14 and y > 165): return "ishi_saku"
    if y < 80 and x > 150: return "mesh_fence"                                    # 학교 둘레
    if P is not None and P["kind"] in ("stair",): return "handrail"
    cell = (int(x // 25) * 7 + int(y // 25) * 13) % 5
    if on == "pad": return "alu_lattice" if cell in (0, 3) and x >= 125 else "wood_rail" if (x < 125 or y > 160) else "pipe_galv"
    if x < 125 or y > 165: return ("wood_rail", "pipe_green", "pipe_galv")[cell % 3]
    return ("pipe_galv", "pipe_green", "pipe_cream", "pipe_galv", "pipe_green")[cell]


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
        # (검수 2026-12-09) 길 쪽 난간은 떨어지는 높이 1 m 넘을 때만 — 그 아래(0.6~1 m)는 블록 한 켜(縁石·腰壁)로. 광장·상점길에 난간이 겹겹이 서던 것
        w["cap"] = "fence" if (hk >= 3 and w["h"] >= 1.0) else ("block" if hk == 2 or (hk >= 3 and w["h"] >= 0.6) else "none")
        if w["cap"] == "fence": w["rail"] = rail_type(mid[0], mid[1], w.get("path"), "path")
        elif w["cap"] == "block" and w["h"] >= 1.5 and not w["cut"]: w["cap"] = "fence"; w["rail"] = rail_type(mid[0], mid[1], None, "pad")   # 높은 단 끝 = 집 울타리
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


# 잔여·마당 옹벽 선 바로잡기(2026-12-09, 사용자: "이유 없이 혼자 구불구불하지 않게, 이유를 만들어 줘라")
# 실제 동네의 석축은 필지 경계·길·집 벽과 나란히 곧게 선다 → 격자 단차를 따라 그은 선을 근처 '이유'(길 방향·집 벽 방향)로 돌려 곧게.
_REFS = []     # [(a(2), b(2))] 길 토막 + 집 변. finish_grade 가 채움


def set_refs(buildings, paths):
    _REFS.clear()
    for P in paths:
        if P.get("kind") in ("indoor", "tunnel", "ustair", "through"): continue
        q = [np.asarray(p[:2], float) for p in P["pts"]]
        _REFS.extend(zip(q, q[1:]))
    for b in buildings:
        q = [np.asarray(p, float) for p in b["poly"]]
        _REFS.extend(zip(q, q[1:] + q[:1]))


def _ref_angles(m, r=6.0):
    """점 m 근처(r m) 길·집 변의 방향(0~π), 가까운 순."""
    out = []
    for a, b in _REFS:
        d = b - a; L2 = float(d @ d)
        if L2 < 0.25: continue
        t = min(1.0, max(0.0, float((m - a) @ d) / L2)); dist = float(np.linalg.norm(m - a - d * t))
        if dist <= r: out.append((dist, math.atan2(d[1], d[0]) % math.pi))
    out.sort(); return [a for _, a in out[:6]]


def _regularize(P, T, B, tol=math.radians(24), move=1.0):
    """꺾은선 P 의 토막마다 근처 길·집 변과 24° 안이면 그 방향으로 돌림 → 이웃 토막 선끼리 교점으로 다시 이음.
    거의 같은 방향인 이웃 토막은 하나로. 점이 move m 넘게 움직이면 원래 점. 돌려줌 (P, T, B)."""
    P = [np.asarray(p, float) for p in P]
    if len(P) < 2 or not _REFS: return P, T, B
    lines = []
    for a, b in zip(P, P[1:]):
        d = b - a; L = np.linalg.norm(d)
        if L < 1e-6: lines.append(None); continue
        th = math.atan2(d[1], d[0]); m = (a + b) / 2
        for ra in _ref_angles(m):
            dd = (th - ra + math.pi / 2) % math.pi - math.pi / 2
            if abs(dd) < tol: th = th - dd; break
        lines.append((m, np.array([math.cos(th), math.sin(th)])))
    # 같은 방향 이웃 합치기
    keep = [0]
    for i in range(1, len(P) - 1):
        l0, l1 = lines[i - 1], lines[i]
        if l0 is None or l1 is None: keep.append(i); continue
        c = abs(float(l0[1] @ l1[1]))
        if c > math.cos(math.radians(8)): continue      # 거의 일직선 → 꼭짓점 없앰
        keep.append(i)
    keep.append(len(P) - 1)
    # 남은 꼭짓점: 앞뒤 선의 교점
    def line_of(i0, i1):
        cand = [lines[k] for k in range(i0, i1) if lines[k] is not None]
        if not cand: return None
        L = [np.linalg.norm(P[k + 1] - P[k]) for k in range(i0, i1) if lines[k] is not None]
        k = int(np.argmax(L)); dirv = cand[k][1]
        mid = sum(P[i0:i1 + 1]) / (i1 - i0 + 1)
        return mid, dirv
    segl = [line_of(a, b) for a, b in zip(keep, keep[1:])]
    Q = []
    for n, i in enumerate(keep):
        p = P[i]
        if n == 0 or n == len(keep) - 1:
            l = segl[0] if n == 0 else segl[-1]
            q = l[0] + l[1] * float((p - l[0]) @ l[1]) if l else p
        else:
            l0, l1 = segl[n - 1], segl[n]
            A = np.array([l0[1], -l1[1]]).T
            if l0 is None or l1 is None or abs(np.linalg.det(A)) < 1e-3: q = p
            else:
                t = np.linalg.solve(A, l1[0] - l0[0]); q = l0[0] + l0[1] * t[0]
        Q.append(q if np.linalg.norm(q - p) <= move else p)
    return Q, [T[i] for i in keep], [B[i] for i in keep]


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
        if w.get("src") in ("residual", "yard") and _REFS:
            # 이유 없는 꿈틀거림 없앰: RDP 0.6 m → 근처 길·집 변 방향으로 곧게 → 곡선 다듬기 안 함(진짜 모서리만 남김)
            if len(w["pts"]) > 2:
                ix = _rdp_idx(np.asarray(w["pts"], float), 0.6)
                w["top"] = [max(w["top"][i:j + 1]) for i, j in zip(ix, ix[1:] + [ix[-1]])]
                w["bot"] = [min(w["bot"][i:j + 1]) for i, j in zip(ix, ix[1:] + [ix[-1]])]
                w["pts"] = [w["pts"][i] for i in ix]
            Q, w["top"], w["bot"] = _regularize(w["pts"], w["top"], w["bot"])
            w["pts"] = [[R(q[0]), R(q[1])] for q in Q]; w["curved"] = False
        else:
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
RISE, TREAD = 0.17, 0.28     # 계단 한 단(일본 옥외 계단 보통 15~18 cm / 26~30 cm)
BASE_H = 0.45                # 집 기초 위 1층 바닥(make_houses 와 같음)


def _door_u(bid, A):
    """현관 자리(앞변 위 비율). 결정적: 집 id 해시로 왼쪽/오른쪽 1/4. 좁은 집은 가운데."""
    if A <= 3.2: return 0.5
    return 0.25 if (sum(map(ord, bid)) % 2 == 0) else 0.75


def _kirikomi(E, v, tl, side, run, nst, zp, zpad, P0):
    """切り込み階段(길과 나란히, 옹벽 안쪽 0.55 m): 문에서 먼 쪽에서 시작해 '문 쪽으로' 올라옴 →
    문 바로 밑 층계참(1.1 m) → 포치. (2026-12-09 사용자: 문을 지나쳐 올라갔다 되돌아오는 Z 꺾임은 '의미 없이 삥 돎')"""
    T0 = E + v * 0.55                                       # 문 축 위, 옹벽 안쪽 선
    S1 = T0 - tl * side * 0.55; S0 = S1 - tl * side * run    # 위 끝은 문 축 0.55 m 앞에서 멈춤
    L1 = T0 + tl * side * 0.55
    return [dict(kind="stairs", a=[R(S0[0]), R(S0[1]), R(zp)], b=[R(S1[0]), R(S1[1]), R(zpad)], w=0.9, steps=nst, along_wall=True),
            dict(kind="landing", a=[R(S1[0]), R(S1[1]), R(zpad)], b=[R(L1[0]), R(L1[1]), R(zpad)], w=1.1, steps=0),
            dict(kind="walk", a=[R(T0[0]), R(T0[1]), R(zpad)], b=[R(P0[0]), R(P0[1]), R(zpad)], w=1.0, steps=0)]


def approaches(buildings, paths):
    """현관 접근(アプローチ) 고증. 집마다:
      door  = 앞변 위 현관 자리(make_houses 가 이 자리를 읽어 문을 둘 것) · porch = 문 앞 포치 판(한 단 아래)
      segs  = 길 가장자리 → 포치까지 조각들: walk(土間コン)·stairs(계단)·landing(층계참)·bridge(F: 길에서 윗층 문으로 건너는 판)
              단이 높아 곧은 계단이 앞마당에 안 들어가면 → 길과 나란히 옹벽 안쪽으로 파 넣은 계단(切り込み階段) + 층계참에서 꺾음.
              오름 2.0 m 넘으면 중간 층계참.
      gate  = 길 가장자리 門柱 한 쌍(작은 창고·나가야 제외) + 우편함 쪽
      garage= C/C2 단: 옹벽 속 掘込車庫(길 폭 2.5 m 이상) 또는 掘込物置(좁은 골목 — 차가 못 들어옴)
      handrail = 오름 0.6 m 넘으면 열린 쪽 손잡이
    a, b, w, steps 는 첫 계단 조각(옛 형식 호환)."""
    PW = {p["id"]: p for p in paths}
    out = []
    BP = [Path(_expand(bb["poly"], 0.1)) for bb in buildings]
    # 간섭 검사용(2026-12-09): 길 띠(실내·굴·지붕 위 제외)와 먼저 놓은 현관 조각
    RIB = []
    for p_ in paths:
        if p_["kind"] in ("indoor", "tunnel", "ustair", "through") or p_.get("host"): continue
        q_ = np.asarray([x[:2] for x in p_["pts"]], float)
        RIB.append((p_["id"], q_, p_["w"] / 2))
    PLACED = []      # [(bld, a, b, hw)]
    def on_path(p_, skip=None, tol=0.0):
        for pid, q_, hw_ in RIB:
            if pid == skip: continue
            if np.abs(q_ - p_).max(1).min() > hw_ + 20: continue
            d_, _ = _seg_near(p_, q_)
            if d_ < hw_ - tol: return pid
        return None
    def on_placed(p_, pad_=0.15):
        for _, a_, b_, hw_ in PLACED:
            d_ = b_ - a_; L2 = float(d_ @ d_) or 1e-9; t_ = min(1, max(0, float((p_ - a_) @ d_) / L2))
            if np.linalg.norm(p_ - a_ - d_ * t_) < hw_ + pad_: return True
        return False
    CUR = {}
    def clear(segs):
        for sg in segs:
            A_, B_ = np.asarray(sg["a"][:2]), np.asarray(sg["b"][:2])
            hw_ = sg["w"] / 2
            d_ = B_ - A_; L_ = float(np.linalg.norm(d_)) or 1e-6; nn = np.array([-d_[1], d_[0]]) / L_
            for tt in np.linspace(0.05, 0.95, max(3, int(L_ / 0.3))):
                for o in (-hw_, 0.0, hw_):
                    p_ = A_ + d_ * tt + nn * o
                    if any(bp.contains_point(p_) for bp in BP): return False
                    if on_placed(p_): return False
                    if sg["kind"] == "stairs" and on_path(p_, skip=None if tt * L_ > 0.6 else CUR.get("acc"), tol=0.05): return False
        return True
    for b in buildings:
        pd = b.get("pad")
        if not pd or not b.get("play") or pd["path_z"] is None or pd["type"] == "奥": continue
        acc = PW.get(b.get("access"))
        if acc is None: continue
        P = np.asarray(b["poly"], float); n = len(P); c = P.mean(0)
        k = pd.get("front_edge", 0)
        f0, f1 = P[k], P[(k + 1) % n]; A = float(np.linalg.norm(f1 - f0)); t = (f1 - f0) / (A or 1)
        nO = np.array([t[1], -t[0]])
        if (c - (f0 + f1) / 2) @ nO > 0: nO = -nO          # 바깥(길 쪽)
        du = _door_u(b["id"], A); D = f0 + t * A * du
        dist, q = _seg_near(D, acc["pts"])
        if dist > 6.0: continue
        hw = acc["w"] / 2; CUR["acc"] = acc["id"]
        v = D - q[:2]; Lv = float(np.linalg.norm(v)) or 1e-6; v /= Lv
        E = q[:2] + v * hw                                    # 길 가장자리(대문 자리)
        zp = float(q[2]); small = (b.get("role") or "").startswith(("物置", "倉庫"))
        typ = pd["type"]
        if typ == "F":
            zf = zp                                           # 길 높이 = 윗층 현관
            segs = [dict(kind="bridge", a=[R(E[0]), R(E[1]), R(zp)], b=[R(D[0]), R(D[1]), R(zp)], w=1.1, steps=0)]
            out.append(dict(bld=b["id"], type="F", door=[R(D[0]), R(D[1]), R(zf)], door_face=[R(nO[0]), R(nO[1])], entry_floor=pd["entry_floor"],
                            porch=None, segs=segs, gate=None, garage=None, handrail=True,
                            a=segs[0]["a"], b=segs[0]["b"], w=1.1, steps=0))
            continue
        zpad = float(pd["z"]); zporch = zpad + 0.15
        porch = dict(c=[R((D + nO * 0.5)[0]), R((D + nO * 0.5)[1])], dir=[R(-nO[0]), R(-nO[1])], w=1.5 if not small else 1.1, d=1.0, z=R(zporch))
        P0 = D + nO * 1.0                                      # 포치 앞 끝
        dz = zpad - zp; nst = int(round(abs(dz) / RISE))
        avail = float(np.linalg.norm(P0 - E))
        segs = []; inner = 0
        if nst <= 1:
            segs.append(dict(kind="walk", a=[R(E[0]), R(E[1]), R(zp)], b=[R(P0[0]), R(P0[1]), R(zpad)], w=1.0, steps=nst))
        else:
            run = nst * TREAD; land = 1.0 if abs(dz) > 2.0 else 0.0
            straight = None
            if run + land <= avail - 0.2:
                # 곧은 계단(길 → 앞마당), 오름 2 m 넘으면 가운데 층계참
                dvec = (P0 - E) / avail
                if land:
                    h1 = nst // 2; m1 = E + dvec * h1 * TREAD; m2 = m1 + dvec * land; zm = zp + np.sign(dz) * h1 * RISE
                    segs += [dict(kind="stairs", a=[R(E[0]), R(E[1]), R(zp)], b=[R(m1[0]), R(m1[1]), R(zm)], w=1.0, steps=h1),
                             dict(kind="landing", a=[R(m1[0]), R(m1[1]), R(zm)], b=[R(m2[0]), R(m2[1]), R(zm)], w=1.0, steps=0)]
                    e2 = m2 + dvec * (nst - h1) * TREAD
                    segs.append(dict(kind="stairs", a=[R(m2[0]), R(m2[1]), R(zm)], b=[R(e2[0]), R(e2[1]), R(zpad)], w=1.0, steps=nst - h1))
                else:
                    e2 = E + dvec * run
                    segs.append(dict(kind="stairs", a=[R(E[0]), R(E[1]), R(zp)], b=[R(e2[0]), R(e2[1]), R(zpad)], w=1.0, steps=nst))
                segs.append(dict(kind="walk", a=segs[-1]["b"], b=[R(P0[0]), R(P0[1]), R(zpad)], w=1.0, steps=0))
            else:
                # 切り込み階段: 길과 나란히(옹벽 안쪽 0.55 m), 문 쪽에서 멀어지는 방향으로 올라 → 층계참 → 포치로
                tl = np.array([-v[1], v[0]])
                side = 1.0 if (D - E) @ tl < 0 else -1.0
                segs += _kirikomi(E, v, tl, side, run, nst, zp, zpad, P0)
        if nst > 1 and not clear(segs[:-1] if segs and segs[-1]["kind"] == "walk" else segs):
            # 다른 쪽으로 꺾어 봄
            alt = None
            if any(sg.get("along_wall") for sg in segs):
                tl = np.array([-v[1], v[0]]); side = -1.0 if (D - E) @ tl < 0 else 1.0
                alt = _kirikomi(E, v, tl, side, nst * TREAD, nst, zp, zpad, P0)
            if alt and clear(alt[:2]): segs = alt
            else:
                # 밖에 계단 놓을 자리가 없음 = 길 높이 현관(土間) → 집 안 계단(감천·오노미치 비탈 집에 흔함). 문은 기초 벽에 남.
                inner = nst; zporch = zp
                Dg = D + nO * 0.02
                segs = [dict(kind="walk", a=[R(E[0]), R(E[1]), R(zp)], b=[R(Dg[0]), R(Dg[1]), R(zp)], w=1.0, steps=0)]
                porch = None
        gate = None
        if not small and (b.get("role") or "") not in ("長屋",) and not inner and not any(sg.get("along_wall") for sg in segs):   # 切り込み階段은 門柱 없음(옹벽 속)
            for back in (0.0, 0.25, 0.5, 0.75, 1.0):      # 문기둥이 길 띠·남의 계단·집 위에 서면 집 쪽으로 물림(안 되면 문기둥 없음)
                Eg = E + v * back
                g0 = Eg - np.array([-v[1], v[0]]) * 0.65; g1 = Eg + np.array([-v[1], v[0]]) * 0.65
                if all(on_path(g, tol=-0.2) is None and not on_placed(g, 0.2) and not any(bp.contains_point(g) for bp in BP) for g in (g0, g1)):
                    gate = dict(a=[R(g0[0]), R(g0[1]), R(zp)], b=[R(g1[0]), R(g1[1]), R(zp)], h=1.2, mailbox=True); break
        garage = None
        if typ in ("C", "C2"):
            tl = np.array([-v[1], v[0]]); wide = acc["w"] >= 2.5
            gw = 2.6 if wide else 1.6; gd = 5.0 if wide else 2.0
            off = 0.5 + 0.3 + gw / 2
            for sgn in (1, -1):
                gc = E + tl * sgn * off
                if segs and not all(math.dist(gc, sg["a"][:2]) > gw / 2 + 0.6 for sg in segs if sg["kind"] == "stairs"): continue
                # 차고 몸(입구 → 안쪽 gd)이 길 띠·남의 집·먼저 놓은 계단에 안 걸려야 함
                pts_ = [gc + v * dd + tl * ww for dd in np.linspace(0.3, gd, 6) for ww in (-gw / 2 + 0.1, 0, gw / 2 - 0.1)]
                if any(on_path(p_) or on_placed(p_, 0.1) or any(bp.contains_point(p_) for bi, bp in enumerate(BP) if buildings[bi]["id"] != b["id"]) for p_ in pts_): continue
                garage = dict(kind="garage" if wide else "storage", c=[R(gc[0]), R(gc[1])], dir=[R(v[0]), R(v[1])], w=gw, d=gd, h=2.3 if wide else 1.9, z=R(zp))
                break
        for sg in segs: PLACED.append((b["id"], np.asarray(sg["a"][:2], float), np.asarray(sg["b"][:2], float), sg["w"] / 2))
        if garage:
            gc_ = np.asarray(garage["c"]); PLACED.append((b["id"], gc_, gc_ + np.asarray(garage["dir"]) * garage["d"], garage["w"] / 2))
        first = next((sg for sg in segs if sg["kind"] == "stairs"), segs[0])
        out.append(dict(bld=b["id"], type=typ, door=[R(D[0]), R(D[1]), R(zp if inner else zpad + BASE_H)], door_u=du, door_face=[R(nO[0]), R(nO[1])],
                        inner_steps=inner, porch=porch, segs=segs, gate=gate, garage=garage, handrail=abs(dz) > 0.6 and not inner,
                        a=first["a"], b=first["b"], w=first["w"], steps=sum(sg["steps"] for sg in segs if sg["kind"] == "stairs")))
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
                g = min(float(G.sample(*(q + nrm * 0.35), G.Hpre)), float(G.bil(*(q + nrm * 0.35))))   # 벽 띠 낮춘 뒤가 더 낮으면 그 높이까지(검수: 뜬 집)
                hs.append(g - z0)
                run.append((float(q[0]), float(q[1]), g))
            hs = np.asarray(hs); seg = L / m
            res.append(dict(e=k, lo=R(hs.min()), hi=R(hs.max()), earth=R(float((hs > 0.3).sum()) * seg), skirt=R(float((hs < -0.15).sum()) * seg),
                            buried_to=R(z0 + max(0.0, float(hs.max())))))
            # 치마벽: 땅이 바닥보다 0.15 m 넘게 낮은 곳이 한 군데라도 있으면 그 변 전체(일본 집 기초는 둘레가 한 줄로 이어짐 —
            # 토막으로 끊으면 사이가 떠 보임: 검수 H013). 땅이 높은 자리는 기초가 땅에 묻힘.
            if any(it[2] < z0 - 0.15 for it in run):
                ext = [(float(a[0]), float(a[1]), run[0][2])] + run + [(float(bb[0]), float(bb[1]), run[-1][2])]
                run = [(x, y, min(g, z0 - 0.16)) for x, y, g in ext]
            cur = []
            for it in run + [None]:
                if it is not None and it[2] < z0 - 0.15: cur.append(it); continue
                if len(cur) == 1:                                       # 한 점짜리도 0.5 m 띠로
                    cur = [(cur[0][0] - d[0] / L * 0.25, cur[0][1] - d[1] / L * 0.25, cur[0][2]), (cur[0][0] + d[0] / L * 0.25, cur[0][1] + d[1] / L * 0.25, cur[0][2])]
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
            out.append(dict(path=pid, kind="rail" if drop else "dodome", rail=rail_type(pts[0][0], pts[0][1], pid, "path") if drop else None,
                            pts=pts, out=[R(v) for v in r[0]["n"]],
                            h=R(max(abs(o["dz"]) for o in r))))
    return out


def _finish_tops(walls):
    """갓돌(천端) 정리 + 짧은 토막 성격.
    - 길 가장자리 벽: 윗높이를 길 기울기 따라 매끈하게(이동 평균) → 점마다 들쭉날쭉한 비스듬한 윗면 없앰.
    - 단·마당·남은 단차 벽: 윗높이를 0.15 m 단위 계단식(한 단 최소 1.5 m) → 평평한 단을 받치는 벽답게.
    - 1.5 m 안 되는 외톨이 토막: 野面積み 돌무더기(ishizumi, 갓 없음) — 콘크리트 토막 대신 모서리 돌쌓기로 읽힘."""
    for w in walls:
        P = np.asarray(w["pts"], float); n = len(P)
        L = float(np.sum(np.hypot(*np.diff(P, axis=0).T))) if n > 1 else 0.0
        T = np.asarray(w["top"], float); B = np.asarray(w["bot"], float)
        if w["src"] == "path" and n >= 3:
            Tk = np.convolve(np.pad(T, 2, mode="edge"), np.ones(5) / 5, mode="valid")
            T = np.maximum(Tk, B + 0.3)
        elif n >= 2:
            arc = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
            out = []; cur = None; s0 = -9
            for k in range(n):
                q = round(float(T[k]) / STEP) * STEP
                if cur is None or (abs(q - cur) >= STEP - 1e-6 and arc[k] - s0 >= 1.5): cur, s0 = q, arc[k]
                out.append(max(cur, float(B[k]) + 0.3))
            T = np.asarray(out)
        w["top"] = [R(v) for v in T]
        w["h"] = R(max(t - b for t, b in zip(w["top"], w["bot"])))
        if L < 1.5:
            w["kind"] = "ishizumi"; w["cap"] = "none"; w["note"] = "野面積み 모서리 돌(짧은 토막)"
    return walls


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


CLIMB_HOW = {"climb_wall", "ladder_down", "drainpipe_balcony", "roof_walk"}
NO_CUT_KINDS = {"tunnel", "ustair", "indoor", "through", "bridge", "station"}


def _xseg(p1, p2, q1, q2):
    d = (p2[0] - p1[0]) * (q2[1] - q1[1]) - (p2[1] - p1[1]) * (q2[0] - q1[0])
    if abs(d) < 1e-9: return None
    t = ((q1[0] - p1[0]) * (q2[1] - q1[1]) - (q1[1] - p1[1]) * (q2[0] - q1[0])) / d
    u = ((q1[0] - p1[0]) * (p2[1] - p1[1]) - (q1[1] - p1[1]) * (p2[0] - p1[0])) / d
    return (t, u) if 0 <= t <= 1 and 0 <= u <= 1 else None


def _len2(P):
    P = np.asarray([p[:2] for p in P], float)
    return float(np.linalg.norm(np.diff(P, axis=0), axis=1).sum()) if len(P) > 1 else 0.0


def _rail_min(walls):
    """옹벽 위 난간 최소 길이(일본 마감): 1.5 m 안 되는 자투리 난간은 없앰(벽만 남김), 가드레일은 보 한 장 4 m 안 되면 파이프 난간으로."""
    for w in walls:
        if w.get("cap") != "fence": continue
        L = _len2(w["pts"])
        if L < 1.5: w["cap"] = "none"; w.pop("rail", None)
        elif w.get("rail") == "guardrail" and L < 4.0: w["rail"] = "pipe_galv"
    return walls


def _seg_box(a, b, lo, hi):
    """토막 a-b 가 상자(lo, hi)와 대충 겹치나(양 끝 상자의 겹침)."""
    return not ((max(a[0], b[0]) < lo[0]) or (min(a[0], b[0]) > hi[0]) or (max(a[1], b[1]) < lo[1]) or (min(a[1], b[1]) > hi[1]))


def openings(items, paths, apps, ztop, extra=(), cut_kinds=(), mark=None, edge=0.15):
    """벽·난간이 걷는 길(공식·비공식·현관 계단)을 가로막는 곳 = 그 길 폭 + 0.2 m 만큼 잘라 틈(입구)을 냄.
    단 기어오르기·사다리 지름길(climb)과 비공식 石垣·飛び降り 는 벽을 남기고 climb 표시(손잡이 쇠말뚝·발판 자리).
    items: [{pts(2D/3D), ...}], ztop(item, k, u) = 그 자리 벽 윗높이. 돌려줌: (잘린 items, climbs[], 자른 수)."""
    lines = []
    for P in paths:
        if P["kind"] == "indoor" and P.get("host") and len(P["pts"]) >= 2:
            # 관통 건물 문 → 바깥 골목: 문 앞 끝 토막만 길 쪽으로 1 m 늘려 그 폭만큼 옹벽·난간을 틈(茶屋 뒷문 SC_tea3 앞 L22 난간, 걷기 검사 2026-12-11)
            for a_, b_ in ((P["pts"][1], P["pts"][0]), (P["pts"][-2], P["pts"][-1])):
                A_, B_ = np.asarray(a_[:2], float), np.asarray(b_[:2], float); d_ = B_ - A_; L_ = float(np.linalg.norm(d_))
                if L_ < 0.3: continue
                E_ = B_ + d_ / L_ * 1.0; zb_ = b_[2] if len(b_) > 2 else 0.0
                lines.append(("door:" + P["id"], [[*B_, zb_], [*E_, zb_]], P["w"], False))
        if (P["kind"] in NO_CUT_KINDS and P["kind"] not in cut_kinds) or P.get("host"): continue
        climb = P.get("how") in CLIMB_HOW or (P["src"] == "INF" and any(h in ("石垣", "飛び降り") for h in P.get("hows", P.get("how", "").split("·"))))
        lines.append((P["id"], P["pts"], P["w"], climb))
    for a in apps:
        for i_, sg in enumerate(a.get("segs") or [dict(a=a["a"], b=a["b"], w=a["w"])]):
            # 첫 조각(길 가장자리)은 門柱 한 쌍까지 들어가게 1.7 m 로 틈
            lines.append(("app:" + a["bld"], [sg["a"], sg["b"]], max(sg["w"], 1.7) if (i_ == 0 and a.get("gate")) else sg["w"], False))
            if sg.get("along_wall"):   # 切り込み階段: 벽과 나란히 달림 → 계단 길이만큼 벽에 홈(가로 짧은 선을 0.5 m 마다 그어 자름)
                A_, B_ = np.asarray(sg["a"][:2], float), np.asarray(sg["b"][:2], float); d_ = B_ - A_; L_ = float(np.linalg.norm(d_)) or 1e-6
                nn = np.array([-d_[1], d_[0]]) / L_
                for tt in np.arange(0.25, L_, 0.5) / L_:
                    c_ = A_ + d_ * tt
                    zs_ = sg["a"][2] + (sg["b"][2] - sg["a"][2]) * tt
                    lines.append(("app_along:" + a["bld"], [[*(c_ - nn * 1.2), zs_], [*(c_ + nn * 1.2), zs_]], 0.6, False))
        g = a.get("garage")
        if g:      # 차고·물치 입구 = 옹벽을 그 폭만큼 뚫음
            c_ = np.asarray(g["c"]); d_ = np.asarray(g["dir"])
            lines.append(("garage:" + a["bld"], [[*(c_ - d_ * 0.8), g["z"]], [*(c_ + d_ * 1.5), g["z"]]], g["w"], False))
    for pid, pts, w in extra:
        lines.append((pid, pts, w, False))
    out, climbs, ncut = [], [], 0
    for it in items:
        P = [np.asarray(p[:2], float) for p in it["pts"]]
        if len(P) < 2: out.append(it); continue
        arc = [0.0]
        for a, b in zip(P, P[1:]): arc.append(arc[-1] + float(np.linalg.norm(b - a)))
        cuts = []
        for pid, pts, w, climb in lines:
            for a, b in zip(pts, pts[1:]):
                for k in range(len(P) - 1):
                    r = _xseg(a[:2], b[:2], P[k], P[k + 1])
                    if not r: continue
                    zp = a[2] + (b[2] - a[2]) * r[0]
                    if ztop(it, k, r[1]) <= zp + 0.25: continue          # 벽이 길보다 낮음(밟고 넘음)
                    s_ = arc[k] + (arc[k + 1] - arc[k]) * r[1]
                    if climb:
                        q = P[k] + (P[k + 1] - P[k]) * r[1]
                        climbs.append(dict(path=pid, at=[R(q[0]), R(q[1]), R(zp)], h=R(ztop(it, k, r[1]) - zp)))
                    else:
                        cuts.append((s_ - w / 2 - 0.1, s_ + w / 2 + 0.1))
        # 길 띠 안쪽으로 들어온 벽·난간(가운데 선과 안 만나도: 길과 나란히 띠 안에 들어온 토막, 띠 안에서 끝나는 토막)
        # = 걷는 높이를 막으면 그만큼 잘라 냄(2026-12-09 검수: 상점길 입구·T2 계단·다리 입구 등)
        own = str(it.get("path") or it.get("lane") or "")
        for pid, pts, w, climb in lines:
            if pid.startswith(("app", "garage", "portal:")) or pid == own: continue
            inf_climb = climb and pid.startswith(("INF", "HID", "ROJI"))
            if climb and not inf_climb: continue
            # 비공식 石垣·飛び降り 길: 가로지르는 벽은 남기고(기어오름), 길 띠로 끝이 삐져 들어온 벽 끝 토막만 자름(걷기 검사 2026-12-09)
            Q = np.asarray([q[:3] for q in pts], float); hw = w / 2
            if pid.startswith("portalin:"): hw += 0.4     # 굴 입구 안쪽(덮인 쪽)에 바짝 붙은 옹벽 = 돌 경사가 입구 안으로 기울어 머리에 걸림 → 자름
            if inf_climb:
                ends = (P[0], P[-1])
                crossk = {k for k in range(len(P) - 1) for j in range(len(Q) - 1) if _xseg(Q[j, :2], Q[j + 1, :2], P[k], P[k + 1])}
            lo_, hi_ = Q[:, :2].min(0) - hw - 1, Q[:, :2].max(0) + hw + 1
            if not any((lo_ <= p_).all() and (p_ <= hi_).all() for p_ in P): 
                if not any(_seg_box(P[k], P[k + 1], lo_, hi_) for k in range(len(P) - 1)): continue
            for k in range(len(P) - 1):
                Lk = arc[k + 1] - arc[k]; n_ = max(1, int(Lk / 0.2))
                for u in (np.arange(n_) + 0.5) / n_:
                    c_ = P[k] + (P[k + 1] - P[k]) * u
                    best = (1e9, 0.0)
                    for j in range(len(Q) - 1):
                        d_ = Q[j + 1, :2] - Q[j, :2]; L2 = float(d_ @ d_) or 1e-9
                        t_ = min(1, max(0, float((c_ - Q[j, :2]) @ d_) / L2)); dd = float(np.linalg.norm(c_ - Q[j, :2] - d_ * t_))
                        if dd < best[0]: best = (dd, Q[j, 2] + (Q[j + 1, 2] - Q[j, 2]) * t_)
                    if inf_climb and (k in crossk or min(np.linalg.norm(c_ - e_) for e_ in ends) > 0.8): continue
                    if best[0] < hw - edge and ztop(it, k, u) > best[1] + 0.25:
                        s_ = arc[k] + Lk * u
                        cuts.append((s_ - 0.2, s_ + 0.2))
        if not cuts: out.append(it); continue
        ncut += len(cuts)
        cuts.sort(); keep = []; cur = 0.0
        for c0, c1 in cuts:
            if c0 > cur: keep.append((cur, c0))
            cur = max(cur, c1)
        if cur < arc[-1]: keep.append((cur, arc[-1]))
        if mark:            # 자르지 않고 막는 구간만 mark(조각) 로 바꿈(예: 옹벽 몸은 두고 위 난간만 끊기)
            merged = []
            for c0, c1 in sorted(cuts):
                c0, c1 = max(0.0, c0), min(arc[-1], c1)
                if merged and c0 <= merged[-1][1]: merged[-1][1] = max(merged[-1][1], c1)
                else: merged.append([c0, c1])
            pos = 0.0
            for c0, c1 in merged:
                if c0 - pos >= 0.05: out.append(_sub_line(it, arc, pos, c0))
                if c1 - c0 >= 0.05: out.append(mark(_sub_line(it, arc, c0, c1)))
                pos = c1
            if arc[-1] - pos >= 0.05: out.append(_sub_line(it, arc, pos, arc[-1]))
            continue
        for s0, s1 in keep:
            if s1 - s0 < 0.4: continue
            out.append(_sub_line(it, arc, s0, s1))
    return out, climbs, ncut


def _sub_line(it, arc, s0, s1):
    """꺾은선 item 의 호 길이 s0..s1 부분(점별 배열 top/bot 등도 같이 자름)."""
    n = len(it["pts"]); keys = [k for k, v in it.items() if isinstance(v, list) and len(v) == n and k != "pts"]
    def at(s):
        k = max(0, min(n - 2, int(np.searchsorted(arc, s, side="right")) - 1)); L = (arc[k + 1] - arc[k]) or 1e-9; f = (s - arc[k]) / L
        p = [it["pts"][k][j] + (it["pts"][k + 1][j] - it["pts"][k][j]) * f for j in range(len(it["pts"][k]))]
        vals = {kk: (it[kk][k] + (it[kk][k + 1] - it[kk][k]) * f) if isinstance(it[kk][k], (int, float)) else it[kk][k] for kk in keys}
        return [R(v) for v in p], vals
    pts = []; vals = {kk: [] for kk in keys}
    p, v = at(s0); pts.append(p); [vals[kk].append(v[kk]) for kk in keys]
    for k in range(n):
        if s0 < arc[k] < s1:
            pts.append(list(it["pts"][k])); [vals[kk].append(it[kk][k]) for kk in keys]
    p, v = at(s1); pts.append(p); [vals[kk].append(v[kk]) for kk in keys]
    o = dict(it); o["pts"] = pts; o.update(vals); return o


def finish_grade(boundary, buildings, paths, fills, inside):
    _PW.clear(); _PW.update({p["id"]: p for p in paths})
    G = build_grid(boundary, buildings, paths, fills)
    G.boundary = boundary
    set_refs(buildings, paths)
    walls = retaining(G, buildings, paths, inside)
    G.Hpre = G.H.copy()          # 벽 띠 낮추기 전(길 밑 높이 검사용)
    carve(G, walls)
    apps = approaches(buildings, paths)
    fit = fit_checks(G, buildings, paths, walls, apps, inside)
    # 남은 45° 넘는 맨땅(벽이 안 선 단차) → 그 단차를 따라 벽을 하나 더(residual) 세우고 다시 낮춤
    extra = residual_walls(G, inside)
    if extra:
        carve(G, extra)
        walls = _wall_attrs(G, tidy(G, walls + extra, JOIN=1.4, MIN_KEEP=0.0))   # 남은 벽 토막을 원래 벽 끝과 이음
        fit = fit_checks(G, buildings, paths, walls, apps, inside)
        fit["residual_walls"] = len(extra)
    walls = _finish_tops(walls)
    # 걷는 길을 가로막는 벽·난간에 틈(입구) — 계단·지름길·현관 계단 자리
    # 굴 입구 앞을 가로막는 옹벽도 자름(입구 폭 + 0.4 m, 입구 앞뒤 1.5 m)
    portal_lines = [("portal:" + t["path"], [[*(np.asarray(p_["at"]) - np.asarray(p_["dir"]) * 1.5), p_["z"]], [*(np.asarray(p_["at"]) + np.asarray(p_["dir"]) * 3.0), p_["z"]]], t["w"] + 0.4)
                    for t in G.tunnels for p_ in t["portals"]]
    portal_lines += [("portalin:" + t["path"], [[*(np.asarray(p_["at"]) - np.asarray(p_["dir"]) * 0.3), p_["z"]], [*(np.asarray(p_["at"]) + np.asarray(p_["dir"]) * 3.0), p_["z"]]], t["w"] + 0.4)
                     for t in G.tunnels for p_ in t["portals"]]
    walls, cl1, n1 = openings(walls, paths, apps, lambda it, k, u: it["top"][k] + (it["top"][k + 1] - it["top"][k]) * u, extra=portal_lines, cut_kinds=("bridge",))
    # 옹벽 몸은 길 높이 밑이라 남지만, 그 위 난간(cap=fence)이 길·다리 입구를 막는 곳 → 그 구간만 난간 끊기(끝 기둥 마감은 메시 쪽)
    def _nocap(it): it = dict(it); it["cap"] = "none"; it.pop("rail", None); it["note"] = "길·다리 입구라 난간 끊음"; return it
    _cw = [w for w in walls if w.get("cap") == "fence"]; _ow = [w for w in walls if w.get("cap") != "fence"]
    # 비공식 石垣 자리: 옹벽 몸은 남기고(앞에 돌계단, make_meshes _climb_stair) 그 위 난간·펜스는 끊음 — 계단 끝이 난간에 막히지 않게
    _pnc = [dict(P_, how="", hows=[]) if P_.get("src") == "INF" else P_ for P_ in paths]
    _cw, _, n1b = openings(_cw, _pnc, apps, lambda it, k, u: it["top"][k] + (it["top"][k + 1] - it["top"][k]) * u + 1.1, cut_kinds=("bridge",), mark=_nocap)
    walls = _ow + _cw
    walls = _rail_min(walls)
    G.climbs = cl1; fit["wall_openings"] = n1
    fit["walls_after_openings"] = len(walls)
    G.foundations = contacts(G, buildings, inside)
    walls, fit["walls_yield_house"] = yield_to_houses(walls, buildings, G.foundations)
    walls, fit["walls_dedup"] = dedup_walls(walls)
    walls, fit["walls_joined"] = join_ends(walls, paths)
    walls, fit["walls_free_end_trim"] = trim_free_ends(G, walls)
    fit["tunnel_portals"] = sum(len(t["portals"]) for t in G.tunnels); fit["tunnel_exposed_m"] = R(sum(t["exposed_m"] for t in G.tunnels))
    G.drains, G.outfalls = drains(G, paths, inside, walls)
    G.guards = guards(G.open_info)
    G.guards, cl2, n2 = openings(G.guards, _pnc, apps, lambda it, k, u: (it["pts"][k][2] + (it["pts"][k + 1][2] - it["pts"][k][2]) * u) + (1.1 if it["kind"] == "rail" else min(it["h"], 0.8)), cut_kinds=("bridge",))
    G.guards = [g for g in G.guards if _len2(g["pts"]) >= 1.5]          # 틈 내고 남은 1.5 m 안 되는 난간 자투리는 지움
    G.climbs += cl2; fit["guard_openings"] = n2; fit["climb_points"] = len(G.climbs)
    fit["guard_m"] = R(sum(math.dist(g["pts"][0][:2], g["pts"][-1][:2]) + 1.0 for g in G.guards))
    fit["drain_m"] = R(sum(d["len"] for d in G.drains)); fit["masu"] = len(G.outfalls)
    fit["foundation_m"] = R(sum(math.dist(f["pts"][0], f["pts"][-1]) for f in G.foundations))
    fit["earth_faces"] = sum(1 for b in buildings for e in b.get("contact", []) if e["earth"] > 0.5)
    return G, walls, apps, fit


def yield_to_houses(walls, buildings, fnd, near=0.8, min_keep=1.2, snap=1.5):
    """집 앞 옹벽 정리(검수 2026-12-11 L22 H053~H055: "담이 끊기다 있다·지진남?").
    집 기초(RC 띠·돌 기초, 높이 0.6 m 넘음)가 이미 길 쪽 단차를 막는 자리 앞 0.8 m 안에 길 옹벽·잔여 벽이 또 서면
    집 앞에 겹벽·비스듬한 끝·자투리 벽이 생김 → 그 점은 지움(집 기초가 옹벽 노릇). 남은 토막 끝이 집 모서리 1.5 m 안이면
    그 집 벽선까지 늘려 붙임(집과 담 사이 틈 없음). 1.2 m 안 되는 자투리는 지움. 단 벽(pad)·자기 집 벽은 그대로."""
    F = [(np.asarray(f["pts"], float), f["bld"]) for f in fnd if f.get("h", 0) >= 0.6 and len(f["pts"]) >= 2]
    polys = [np.asarray(b["poly"], float) for b in buildings if b.get("play") and b.get("src") in ("LOT", "BLD")]
    def dseg(q, A):
        best = 1e9
        for a, b in zip(A, A[1:]):
            d = b - a; L2 = float(d @ d) or 1e-9; t = max(0.0, min(1.0, float((q - a) @ d) / L2))
            best = min(best, float(np.linalg.norm(a + d * t - q)))
        return best
    def near_poly(q):
        best = (1e9, None)
        for P in polys:
            if abs(P[:, 0].mean() - q[0]) > 20 or abs(P[:, 1].mean() - q[1]) > 20: continue
            C = np.vstack([P, P[:1]])
            for a, b in zip(C, C[1:]):
                d = b - a; L2 = float(d @ d) or 1e-9; t = max(0.0, min(1.0, float((q - a) @ d) / L2)); c = a + d * t
                dd = float(np.linalg.norm(c - q))
                if dd < best[0]: best = (dd, c)
        return best
    out = []; n_drop = 0
    for w in walls:
        if w.get("src") not in ("path", "residual"): out.append(w); continue
        w0 = w; P = np.asarray(w["pts"], float)
        if len(P) >= 2:      # 0.5 m 마다 나눠 봄(점 사이가 길면 집 안 토막을 놓침)
            T_ = np.asarray(w["top"], float); B_ = np.asarray(w["bot"], float); Pn, Tn, Bn = [], [], []
            for k in range(len(P) - 1):
                n_ = max(1, int(math.ceil(float(np.linalg.norm(P[k + 1] - P[k])) / 0.5)))
                for j in range(n_): u = j / n_; Pn.append(P[k] + (P[k + 1] - P[k]) * u); Tn.append(T_[k] + (T_[k + 1] - T_[k]) * u); Bn.append(B_[k] + (B_[k + 1] - B_[k]) * u)
            Pn.append(P[-1]); Tn.append(T_[-1]); Bn.append(B_[-1])
            if len(Pn) != len(P):
                w = dict(w); w["pts"] = [[R(float(q[0])), R(float(q[1]))] for q in Pn]; w["top"] = [R(float(t)) for t in Tn]; w["bot"] = [R(float(b)) for b in Bn]
                P = np.asarray(w["pts"], float)
        cov = [any(abs(A[:, 0].mean() - q[0]) < 15 and abs(A[:, 1].mean() - q[1]) < 15 and dseg(q, A) < near for A, _ in F)
               or any(abs(Pp[:, 0].mean() - q[0]) < 15 and abs(Pp[:, 1].mean() - q[1]) < 15 and Path(Pp).contains_point(q) for Pp in polys) for q in P]   # 집 몸 안으로 들어간 벽(H207·H078)
        if not any(cov): out.append(w0); continue
        n_drop += 1
        runs = []; cur = []
        for k, c in enumerate(cov):
            if not c: cur.append(k)
            elif cur: runs.append(cur); cur = []
        if cur: runs.append(cur)
        for ks in runs:
            if len(ks) < 2: continue
            nw = dict(w); nw["pts"] = [list(w["pts"][k]) for k in ks]
            for key in ("top", "bot"):
                if isinstance(w.get(key), list): nw[key] = [w[key][k] for k in ks]
            for end, k_in in ((0, 1), (-1, -2)):
                q = np.asarray(nw["pts"][end], float); dd, c = near_poly(q)
                if c is not None and 0.05 < dd < snap:
                    nw["pts"][end] = [R(float(c[0])), R(float(c[1]))]
            Q = np.asarray(nw["pts"], float)
            if float(np.sum(np.hypot(*np.diff(Q, axis=0).T))) < min_keep: continue
            nw["note"] = (w.get("note", "") + " 집 기초 앞은 비움").strip()
            out.append(nw)
    return out, n_drop


def dedup_walls(walls, near=0.45, step=0.5, min_keep=1.2):
    """겹친 벽 정리(검수 2026-12-11 URA·ROJI00·INF01: 두 벽이 같은 자리에 겹쳐 서서 쐐기·뾰족이·관통으로 보임).
    벽 A 를 0.5 m 마다 나눠, 더 긴 벽 B 의 선에서 0.45 m 안인 점은 지움(B 가 이미 그 단차를 막음).
    남은 토막 끝이 지운 쪽이면 B 선 위 가장 가까운 점까지 늘려 붙임(T자로 만남, 틈 없음). 1.2 m 안 되는 자투리는 지움."""
    def plen(P): return float(np.sum(np.hypot(*np.diff(P, axis=0).T))) if len(P) > 1 else 0.0
    W = [(w, np.asarray(w["pts"], float)) for w in walls]
    order = sorted(range(len(W)), key=lambda i: -plen(W[i][1]))
    def closest(q, A):
        best = (1e9, None)
        for a, b in zip(A, A[1:]):
            d = b - a; L2 = float(d @ d) or 1e-9; t = max(0.0, min(1.0, float((q - a) @ d) / L2)); c = a + d * t
            dd = float(np.linalg.norm(c - q))
            if dd < best[0]: best = (dd, c)
        return best
    kept = []; res = {}; n_fix = 0
    for i in order:
        w, P = W[i]
        if len(P) < 2: kept.append((w, P)); res[i] = [w]; continue
        lo, hi = P.min(0) - 1, P.max(0) + 1
        others = [Q for _, Q in kept if len(Q) >= 2 and (Q.max(0) >= lo).all() and (Q.min(0) <= hi).all()]
        if not others: kept.append((w, P)); res[i] = [w]; continue
        # 0.5 m 마다 나눔(top·bot 도 보간)
        T = np.asarray(w["top"], float); B = np.asarray(w["bot"], float)
        S = []
        for k in range(len(P) - 1):
            L = float(np.linalg.norm(P[k + 1] - P[k])); n = max(1, int(math.ceil(L / step)))
            for j in range(n): u = j / n; S.append((P[k] + (P[k + 1] - P[k]) * u, T[k] + (T[k + 1] - T[k]) * u, B[k] + (B[k + 1] - B[k]) * u))
        S.append((P[-1], T[-1], B[-1]))
        cov = []
        for q, _, _ in S:
            c = None
            for Q in others:
                dd, cc = closest(q, Q)
                if dd < near: c = cc; break
            cov.append(c)
        if all(c is None for c in cov): kept.append((w, P)); res[i] = [w]; continue
        n_fix += 1; res[i] = []
        runs = []; cur = []
        for k, c in enumerate(cov):
            if c is None: cur.append(k)
            elif cur: runs.append(cur); cur = []
        if cur: runs.append(cur)
        for ks in runs:
            pts = [S[k][0].copy() for k in ks]; tops = [S[k][1] for k in ks]; bots = [S[k][2] for k in ks]
            if ks[0] > 0 and cov[ks[0] - 1] is not None: pts.insert(0, cov[ks[0] - 1]); tops.insert(0, tops[0]); bots.insert(0, bots[0])
            if ks[-1] < len(S) - 1 and cov[ks[-1] + 1] is not None: pts.append(cov[ks[-1] + 1]); tops.append(tops[-1]); bots.append(bots[-1])
            Pn = np.asarray(pts, float)
            if len(Pn) < 2 or plen(Pn) < min_keep: continue
            # 곧은 토막은 점을 줄임(가운데 점이 선에서 3 cm 안이면 뺌)
            keep = [0]
            for k in range(1, len(Pn) - 1):
                a, b = Pn[keep[-1]], Pn[k + 1]; d = b - a; L = float(np.linalg.norm(d)) or 1e-9
                if abs((Pn[k][0] - a[0]) * d[1] - (Pn[k][1] - a[1]) * d[0]) / L > 0.03 or abs(tops[k] - tops[keep[-1]]) > 0.05 or abs(bots[k] - bots[keep[-1]]) > 0.05: keep.append(k)
            keep.append(len(Pn) - 1)
            nw = dict(w); nw["pts"] = [[R(float(Pn[k][0])), R(float(Pn[k][1]))] for k in keep]
            nw["top"] = [R(float(tops[k])) for k in keep]; nw["bot"] = [R(float(bots[k])) for k in keep]
            nw["h"] = R(max(t - b for t, b in zip(nw["top"], nw["bot"])))
            nw["note"] = (w.get("note", "") + " 겹친 벽 자리 비움").strip()
            kept.append((nw, np.asarray(nw["pts"], float))); res[i].append(nw)
    return [nw for i in range(len(W)) for nw in res.get(i, [])], n_fix


def trim_free_ends(G, walls, over=0.6, step=0.25, min_keep=1.2):
    """벽 끝이 막을 흙 없이 허공에 선 토막 자르기(검수 2026-12-11 URA 93.5,179: 옹벽 끝이 높은 쪽 땅보다 1 m 넘게 솟아 어두운 판처럼 보임).
    끝에서 안쪽으로 0.25 m 마다 높은 쪽(몸통 뒤 BODY + 0.4 m) 땅을 재서, 벽 윗면이 그 땅보다 0.6 m 넘게 높은 동안은 잘라 냄.
    벽 전체가 그러면(일부러 깎은 자리) 손대지 않음. 남는 길이가 1.2 m 안 되면 그대로."""
    out, n = [], 0
    for w in walls:
        P = np.asarray([p[:2] for p in w["pts"]], float)
        if len(P) < 2 or not isinstance(w.get("top"), list): out.append(w); continue
        arc = [0.0]
        for a, b in zip(P, P[1:]): arc.append(arc[-1] + float(np.linalg.norm(b - a)))
        L = arc[-1]
        if L < min_keep + step: out.append(w); continue
        def free(s_):
            k = max(0, min(len(P) - 2, int(np.searchsorted(arc, s_, side="right")) - 1)); f = (s_ - arc[k]) / max(arc[k + 1] - arc[k], 1e-9)
            d = P[k + 1] - P[k]; d = d / (np.linalg.norm(d) or 1); nh = np.array([-d[1], d[0]]) * w["hi"]
            q = P[k] + (P[k + 1] - P[k]) * f; top = w["top"][k] + (w["top"][k + 1] - w["top"][k]) * f
            return top - float(G.bil(*(q + nh * (BODY + 0.4)))) > over
        ss = np.arange(0.0, L + 1e-6, step)
        fr = [free(min(s_, L)) for s_ in ss]
        if all(fr) or not (fr[0] or fr[-1]): out.append(w); continue
        i0 = 0
        while i0 < len(fr) and fr[i0]: i0 += 1
        i1 = len(fr) - 1
        while i1 >= 0 and fr[i1]: i1 -= 1
        s0 = max(0.0, ss[i0] - step / 2) if i0 > 0 else 0.0
        s1 = min(L, ss[i1] + step / 2) if i1 < len(fr) - 1 else L
        if s1 - s0 < min_keep: out.append(w); continue
        o = _sub_line(w, arc, s0, s1); o["note"] = (w.get("note") or "") + " 끝 허공 토막 자름"
        out.append(o); n += 1
    return out, n


def join_ends(walls, paths, gap=2.2, dtop=0.5):
    """끝이 2.2 m 안에서 마주 보는 두 벽(윗높이 차 0.5 m 안)을 이음(검수 2026-12-11 URA: 마당 담과 길 옹벽 사이 1.7 m 틈에 흙 뾰족이).
    잇는 선이 걷는 길 띠(폭/2 + 0.1)에 들어가면 안 이음(길을 막지 않게). 한 끝은 한 번만."""
    ends = []
    for i, w in enumerate(walls):
        if len(w["pts"]) < 2: continue
        ends.append((i, 0)); ends.append((i, -1))
    PL = [(np.asarray([q[:2] for q in P["pts"]], float), P["w"] / 2 + 0.3) for P in paths if len(P["pts"]) >= 2 and P["kind"] not in ("tunnel", "ustair")]   # 관통·실내 길 문 앞도(SA_yu 옆문·T2)
    def blocked(a, b):
        for t in np.linspace(0, 1, 9):
            q = a + (b - a) * t
            for A, hw in PL:
                if (A[:, 0].min() - hw - 1 > q[0]) or (A[:, 0].max() + hw + 1 < q[0]) or (A[:, 1].min() - hw - 1 > q[1]) or (A[:, 1].max() + hw + 1 < q[1]): continue
                for u, v in zip(A, A[1:]):
                    d = v - u; L2 = float(d @ d) or 1e-9; tt = max(0.0, min(1.0, float((q - u) @ d) / L2))
                    if float(np.linalg.norm(u + d * tt - q)) < hw: return True
        return False
    def near_other(i, e):
        q = np.asarray(walls[i]["pts"][e], float)
        for j, w in enumerate(walls):
            if j == i or len(w["pts"]) < 2: continue
            A = np.asarray(w["pts"], float)
            for u, v in zip(A, A[1:]):
                d = v - u; L2 = float(d @ d) or 1e-9; tt = max(0.0, min(1.0, float((q - u) @ d) / L2))
                if float(np.linalg.norm(u + d * tt - q)) < 0.4: return True
        return False
    used = set(); n = 0
    for (i, ei) in ends:
        if (i, ei) in used or near_other(i, ei): continue
        a = np.asarray(walls[i]["pts"][ei], float); ta = walls[i]["top"][ei]
        best = None
        for (j, ej) in ends:
            if j == i or (j, ej) in used: continue
            b = np.asarray(walls[j]["pts"][ej], float); d = float(np.linalg.norm(b - a))
            if not (0.3 < d <= gap) or abs(walls[j]["top"][ej] - ta) > dtop: continue
            if best is None or d < best[0]: best = (d, j, ej, b)
        if best is None or blocked(a, best[3]): continue
        d, j, ej, b = best
        w = walls[i]; tb, bb = walls[j]["top"][ej], walls[j]["bot"][ej]
        if ei == 0:
            w["pts"].insert(0, [R(float(b[0])), R(float(b[1]))]); w["top"].insert(0, R(tb)); w["bot"].insert(0, R(bb))
        else:
            w["pts"].append([R(float(b[0])), R(float(b[1]))]); w["top"].append(R(tb)); w["bot"].append(R(bb))
        w["note"] = (w.get("note", "") + " 이웃 벽 끝과 이음").strip()
        used.add((i, ei)); used.add((j, ej)); n += 1
    return walls, n


def _dpl(q, A):
    best = 1e9
    for k in range(len(A) - 1):
        ab = A[k + 1] - A[k]; t = float(np.clip((q - A[k]) @ ab / max(ab @ ab, 1e-9), 0, 1))
        best = min(best, float(np.linalg.norm(A[k] + ab * t - q)))
    return best


def _crossed(D, pid, p0, p1, pad=0.3):
    """p0–p1 선분(벽 틈)을 가로지르는 다른 길·현관 진입로·오르기 자리 → 막으면 안 되는 구간 [(u0, u1)](0~1, 선분 위)."""
    m = (p0 + p1) / 2; L = float(np.linalg.norm(p1 - p0))
    us = np.linspace(0, 1, max(3, int(L / 0.1) + 1))
    Q = p0[None, :] + (p1 - p0)[None, :] * us[:, None]
    block = np.zeros(len(us), bool)
    def mark(B, r):
        B = np.asarray(B, float)[:, :2]
        if len(B) == 1:
            block[:] |= np.hypot(*(Q - B[0]).T) < r; return
        for k in range(len(B) - 1):
            ab = B[k + 1] - B[k]; t = np.clip(((Q - B[k]) @ ab) / max(ab @ ab, 1e-9), 0, 1)
            block[:] |= np.hypot(*(Q - (B[k] + t[:, None] * ab)).T) < r
    for P in D["paths"]:
        if P["id"] == pid or P["id"].split("#")[0] == pid or len(P["pts"]) < 1: continue
        if np.min(np.hypot(*(np.asarray(P["pts"], float)[:, :2] - m).T)) > L + 30: continue
        mark(P["pts"], P.get("w", 1.0) / 2 + pad)
    for ap in D.get("approaches", []):
        for sg in ap.get("segs") or [dict(a=ap["a"], b=ap["b"])]:
            if sg.get("a"): mark([sg["a"], sg["b"]], 0.8)
    for c in D.get("climbs", []):
        q = c.get("at")
        if q is not None: mark([q], 1.0)
    out, cur = [], None
    for u, b in zip(us, block):
        if b and cur is None: cur = u
        if not b and cur is not None: out.append((cur, u)); cur = None
    if cur is not None: out.append((cur, 1.0))
    return out


def bridge_walls(D, G=None, gap_max=6.0, bank_min=0.3):
    """같은 길 같은 쪽 옹벽(src=path) 토막 사이 6 m 안 빈틈을 벽으로 이음(world 는 안 바뀜, make_meshes·make_finish 가 같은 결과).
    돌담이 있다가 뚝 끊기고 비탈이 이어지던 것(사용자 2026-12-10 L26 "있다가 말면 부자연"). 한 번만(표시 _bridged)."""
    R = D.get("retaining", [])
    if D.get("_bridged") is not None: return D["_bridged"]
    PW = {P["id"]: P for P in D["paths"]}
    groups = {}
    def _side(pid, q):
        """길 진행 방향의 왼(+1)·오른(−1) 쪽. hi 는 벽 선 방향 기준이라 길 양쪽 벽이 같은 값일 수 있음(검수 2026-12-11: L22 양쪽 벽을 길 건너 대각선으로 이음)."""
        A_ = np.asarray(PW[pid]["pts"], float)[:, :2]; best = (1e9, 1)
        for k in range(len(A_) - 1):
            ab = A_[k + 1] - A_[k]; t = float(np.clip((q - A_[k]) @ ab / max(ab @ ab, 1e-9), 0, 1)); c = A_[k] + ab * t
            d = float(np.linalg.norm(q - c))
            if d < best[0]: best = (d, 1 if ab[0] * (q - c)[1] - ab[1] * (q - c)[0] >= 0 else -1)
        return best[1]
    for i, w in enumerate(R):
        if w.get("src") == "path" and w.get("path") in PW and PW[w["path"]]["kind"] in ("lane", "road", "shop") and len(w["pts"]) >= 2:
            Pm = np.asarray(w["pts"], float)[:, :2]
            groups.setdefault((w["path"], w.get("hi", 1), _side(w["path"], Pm[len(Pm) // 2])), []).append(i)
    extra = []
    for (pid, hi, _sd), idx in groups.items():
        A = np.asarray(PW[pid]["pts"], float)[:, :2]
        if len(A) < 2: continue
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(A, axis=0), axis=1))]
        def proj(q):
            best = (1e9, 0.0)
            for k in range(len(A) - 1):
                ab = A[k + 1] - A[k]; t = float(np.clip((q - A[k]) @ ab / max(ab @ ab, 1e-9), 0, 1))
                d = float(np.linalg.norm(A[k] + ab * t - q))
                if d < best[0]: best = (d, L[k] + t * float(np.linalg.norm(ab)))
            return best[1]
        segs = []
        for i in idx:
            w = R[i]; P = np.asarray(w["pts"], float)[:, :2]
            s0, s1 = proj(P[0]), proj(P[-1])
            if s0 <= s1: segs.append((s0, s1, P[0], P[-1], w["top"][0], w["top"][-1], w["bot"][0], w["bot"][-1], w))
            else: segs.append((s1, s0, P[-1], P[0], w["top"][-1], w["top"][0], w["bot"][-1], w["bot"][0], w))
        segs.sort(key=lambda t: t[0])
        for a, b in zip(segs, segs[1:]):
            gap = b[0] - a[1]
            if not (0.3 < gap <= gap_max): continue
            p0, p1 = a[3], b[2]
            if np.linalg.norm(p1 - p0) > gap_max + 0.5: continue
            t0, t1, b0, b1 = a[5], b[4], a[7], b[6]
            if min(t0 - b0, t1 - b1) < bank_min: continue
            if abs(_dpl(p0, A) - _dpl(p1, A)) > 0.6: continue                      # 길과 나란한 틈만
            holes = _crossed(D, pid, p0, p1)       # 계단·옆길·현관이 들어오는 입구는 그 폭만 비우고 나머지를 이음
            Lg = float(np.linalg.norm(p1 - p0)); spans, u = [], 0.0
            for h0, h1 in holes: spans.append((u, h0)); u = h1
            spans.append((u, 1.0))
            for ua, ub in spans:
                if (ub - ua) * Lg < 0.4: continue
                n = max(2, int((ub - ua) * Lg / 0.5) + 1)
                us = np.linspace(ua, ub, n)
                extra.append(dict(src="bridge", path=pid, hi=hi, pts=[[round(float(x), 2) for x in p0 + (p1 - p0) * u_] for u_ in us],
                                  top=[round(float(t0 + (t1 - t0) * u_), 2) for u_ in us], bot=[round(float(b0 + (b1 - b0) * u_), 2) for u_ in us],
                                  h=round(float(max(t0 - b0, t1 - b1)), 2), kind=a[8]["kind"], cap="none", cut=a[8].get("cut", False),
                                  curved=False, drain_holes=0, note="빈틈 이음(grade.bridge_walls)"))
    R.extend(extra)
    D["_bridged"] = len(extra)
    return len(extra)


def stub_walls(D):
    """혼자 덩그러니 선 짧은 벽 → 비탈로 풂(make_meshes·make_finish 둘 다 안 쌓음). 사용자 2026-12-10:
    ① 1.6 m 안 되는 잔여 모서리 돌(H083 "덩그러니") ② 길가 낮은(0.9 m 안) 6 m 안 되는 외톨이 돌담(L26 "시공자라면 저렇게 조금만 안 쌓음").
    외톨이 = 양 끝 1 m 안에 다른 옹벽 끝이 없음."""
    R = D.get("retaining", [])
    ends = [(np.asarray(w["pts"], float)[0, :2], np.asarray(w["pts"], float)[-1, :2]) for w in R]
    out = set()
    for i, w in enumerate(R):
        P_ = np.asarray(w["pts"], float)[:, :2]
        if len(P_) < 2: continue
        L = float(np.linalg.norm(np.diff(P_, axis=0), axis=1).sum())
        if w.get("src") == "residual" and L < 1.6: out.add(i); continue
        if w.get("src") == "path" and L < 6.0 and float(w.get("h", 9)) < 0.9:
            lone = True
            for j, (a, b) in enumerate(ends):
                if j == i: continue
                if min(np.linalg.norm(q - e) for q in (P_[0], P_[-1]) for e in (a, b)) < 1.0: lone = False; break
            if lone: out.add(i)
    return out


def height_grid(D):
    """world_v10.json(D) → 최종 높이 격자(Grid). make_meshes.py 용. world.py 가 쓴 retaining 을 그대로 써서 벽 띠를 낮춤."""
    bridge_walls(D)
    G = build_grid(D["boundary"], D["buildings"], D["paths"], D["fills"])
    G.boundary = D["boundary"]
    G.Hpre = G.H.copy()
    G.dissolved = {i for i, w in enumerate(D.get("retaining", [])) if dissolve_wall(G, w)}
    G.dissolved |= stub_walls(D)
    kept = [w for i, w in enumerate(D.get("retaining", [])) if i not in G.dissolved]
    carve(G, kept)
    relax_natural(G, D, kept)
    import shrine                                  # 朝霧神社 경내 단 2개 깎기(shrine.py) — 집·길 없는 곳이라 다른 것 안 바뀜
    shrine.carve(G)
    G.dissolved |= shrine.walls_inside(D)          # 깎은 단 안에 남은 길 옆 옹벽은 지움
    import rail                                    # 朝霧線 선로 띠 깎기(rail.py, make_rail 이 옹벽·자갈을 덮음)
    rail.carve(G)
    dejag_pads(G, D, kept)
    despike(G)
    return G


def despike(G, dz=0.5, passes=3):
    """홀로 솟은 땅 정점(둘레 8칸보다 0.5 m 넘게 높음) → 둘레 가장 높은 값으로(검수 2026-12-11 ROJI00·URA: 길과 담 사이 좁은 틈에
    흰 뾰족이 法面). 집 바닥 칸(bmask)은 그대로. make_meshes 땅만(world 는 안 바뀜)."""
    n = 0
    for _ in range(passes):
        H = G.H; mx = np.full(H.shape, -np.inf)
        for dj in (-1, 0, 1):
            for di in (-1, 0, 1):
                if dj == 0 and di == 0: continue
                mx = np.fmax(mx, _shift(H, dj, di, -np.inf))
        m = (H - mx > dz) & np.isfinite(mx) & ~G.bmask
        H[m] = mx[m]; n += int(m.sum())
        # 한 칸 폭 능선(양옆 두 이웃이 모두 0.5 m 넘게 낮음): 지운 벽 자리에 남은 윗단 줄(URA 29.15 줄·ROJI00 14.36) → 양옆 높은 쪽으로
        for (a1, b1) in (((0, 1), (0, -1)), ((1, 0), (-1, 0))):
            A = _shift(H, a1[0], a1[1], np.nan); B = _shift(H, b1[0], b1[1], np.nan)
            hi2 = np.fmax(A, B)
            r = (H - A > dz) & (H - B > dz) & ~G.bmask & (G.kind < 3) & np.isfinite(hi2)
            H[r] = hi2[r]; n += int(r.sum())
    G.despiked = n
    return n


def dejag_pads(G, D, walls, r=0.75, wall_keep=0.7):
    """비스듬한 집 단(pad) 가장자리 톱니 없애기(make_meshes 땅만, world 는 안 바뀜).
    단은 0.5 m 격자로 찍혀서 기운 변(단 둘레·옆 길 가장자리·현관 진입로)을 따라 단차가 계단 톱니(法面 삼각형이 삐죽삐죽)로 보임
    (2026-12-10 H083 현관 옆). 옹벽이 없는 곳에서 단 안쪽 r m 띠 정점을 '낮은 쪽 높이 → 단 높이' 로 경계선까지 거리에 비례해
    기울임 → 단차 선이 실제 변을 따라 곧은 비탈. 집 몸통·길·평판 칸, 옹벽 wall_keep m 안은 그대로."""
    from shapely.geometry import Polygon, Point, LineString
    from shapely.ops import unary_union
    segs = []
    for w in walls:
        P = np.asarray(w["pts"], float)[:, :2]; segs += [(a, b) for a, b in zip(P, P[1:])]
    aprons = {}
    for bid, poly, z in getattr(G, "aprons", []): aprons.setdefault(bid, []).append(poly)
    lows = []          # 단을 깎고 들어오는 낮은 띠: 땅 위 길(찍힌 폭) + 현관 진입로
    for P in D["paths"]:
        if not on_ground(P) or len(P["pts"]) < 2: continue
        hw = P["w"] / 2 + (0.0 if P["src"] == "INF" else 0.15)
        lows.append(LineString([q[:2] for q in P["pts"]]).buffer(hw, cap_style=2))
    for ap in D.get("approaches", []):
        for sg in ap.get("segs", []):
            if math.dist(sg["a"][:2], sg["b"][:2]) > 0.05:
                lows.append(LineString([sg["a"][:2], sg["b"][:2]]).buffer(sg["w"] / 2, cap_style=2))
    n = 0
    items = []
    for b in D["buildings"]:
        pd = b.get("pad")
        if b.get("src") != "LOT" or not pd or pd["type"] == "F" or pd.get("z_back"): continue
        items.append((float(pd["z"]), unary_union([Polygon(_expand(b["poly"], PAD_MARGIN)).buffer(0)] + [Polygon(q).buffer(0) for q in aprons.get(b["id"], [])])))
    for b in D["buildings"]:      # 직사각형 アパート 마당 단(zone yards): 단마다 따로(건물 몸통 포함 — 몸통 칸은 bmask 로 안 건드림)
        for ypoly, yz in b.get("yards", []):
            items.append((float(yz), Polygon(ypoly).buffer(0)))
    for pz, U in items:
        if U.is_empty: continue
        near = [L for L in lows if L.distance(U) < 0.1]
        if near: U = U.difference(unary_union(near))
        if U.is_empty: continue
        edge = U.boundary
        x0, y0, x1, y1 = U.bounds
        sl = G.win((x0, y0), (x1, y1), 2 * S)
        px, py = G.GX[sl], G.GY[sl]
        if px.size == 0: continue
        Hs, Ks, Bs = G.H[sl], G.kind[sl], G.bmask[sl]
        high = (Ks == 2) & ~Bs & (np.abs(Hs - pz) < 0.05)
        new = Hs.copy()
        for j, i in zip(*np.where(high)):
            q = (float(px[j, i]), float(py[j, i])); Q = Point(q)
            if not U.covers(Q): continue
            d_in = edge.distance(Q)
            if d_in >= r: continue
            qa = np.array(q)
            if any(_d_seg(qa, a, c) < wall_keep for a, c in segs if abs(a[0] - q[0]) < 6 and abs(a[1] - q[1]) < 6): continue
            ring = [Hs[jj, ii] for jj in range(j - 2, j + 3) for ii in range(i - 2, i + 3)
                    if 0 <= jj < px.shape[0] and 0 <= ii < px.shape[1] and not high[jj, ii] and not Bs[jj, ii]]
            if not ring: continue
            lo = float(np.median(ring))
            if abs(pz - lo) < 0.3: continue
            new[j, i] = lo + (pz - lo) * (d_in / r)
            n += 1
        G.H[sl] = new
    # 집 몸통 바로 안쪽 정점: 바깥 땅이 낮으면 기초 치마벽 밑(z0 + contact lo)까지 내림 → 집 앞 法面 삼각형이 기초 벽을 뚫고
    # 톱니로 삐져나오지 않음(안쪽은 기초 벽에 가려 안 보임)
    for b in D["buildings"]:
        C = b.get("contact"); P = np.asarray(b["poly"], float)
        if not C or len(P) < 3: continue
        z0 = float(b["z0"]); sl = G.win(P.min(0), P.max(0), S)
        px, py = G.GX[sl], G.GY[sl]
        if px.size == 0: continue
        Hs = G.H[sl]
        inb = Path(P).contains_points(np.stack([px.ravel(), py.ravel()], 1)).reshape(px.shape)
        new = Hs.copy()
        for j, i in zip(*np.where(inb)):
            q = np.array([px[j, i], py[j, i]])
            dd = [_d_seg(q, P[k], P[(k + 1) % len(P)]) for k in range(len(P))]
            k = int(np.argmin(dd))
            if dd[k] >= r: continue
            ce = next((c for c in C if c["e"] == k), None)
            if ce is None: continue
            ring = [Hs[jj, ii] for jj in range(j - 1, j + 2) for ii in range(i - 1, i + 2)
                    if 0 <= jj < px.shape[0] and 0 <= ii < px.shape[1] and not inb[jj, ii]]
            if not ring: continue
            z = max(min(ring), z0 + float(ce["lo"]))
            if z < Hs[j, i] - 0.05: new[j, i] = z; n += 1
        G.H[sl] = new
    G.dejag_n = n
    return n


def _d_seg(q, a, b):
    d = b - a; L2 = float(d @ d)
    t = 0.0 if L2 < 1e-12 else min(1.0, max(0.0, float((q - a) @ d) / L2))
    return float(np.hypot(*(q - a - t * d)))


def dissolve_wall(G, w, off=0.9):
    """짧은 잔여·마당 옹벽 토막(3 m 미만, 2.5 m 미만 높이)인데 낮은 쪽이 자연·채움 땅이면 벽 대신 비탈(法面)로 풂.
    작은 돌 상자가 여기저기 박혀 보이던 것(옹벽 561개 중 259개가 3 m 미만) 정리. 길·필지 단을 받치는 벽은 그대로."""
    if w.get("src") not in ("residual", "yard", "terrace") or w["h"] >= 2.5: return False
    P = np.asarray(w["pts"], float)[:, :2]
    if np.linalg.norm(np.diff(P, axis=0), axis=1).sum() >= 3.0: return False
    lo = []
    for a, b in zip(P, P[1:]):
        d = b - a; L = np.linalg.norm(d)
        if L < 1e-6: continue
        n = np.array([-d[1], d[0]]) / L * w["hi"]
        for t in (0.25, 0.5, 0.75):
            lo.append(G.kind_at(*(a + d * t - n * off)))
    return bool(lo) and max(lo) < 2


def relax_natural(G, D, walls, it=40, keep=1.2):
    """보이는 땅 다듬기: 자연·채움 칸(kind<2)만 이웃 평균으로 풀어 0.5 m 격자 계단 자국(들쭉날쭉 절벽)을 비탈(法面)로.
    단·길·평판(kind>=2), 옹벽에서 keep m 안, 굴 구멍은 그대로 둠 → 걷는 길·벽 맞물림은 안 바뀜."""
    free = (G.kind < 2) & ~G.holes
    lines = [(np.asarray(w["pts"], float)[:, :2], keep) for w in walls]
    lines += [(np.asarray([q[:2] for q in t["pts"]], float), t.get("w", 2.0) / 2 + 2.0) for t in D.get("tunnels", [])]   # 굴 덮개 유지
    for P, keep in lines:
        for a, b in zip(P, P[1:]):
            d = b - a; L = np.linalg.norm(d)
            if L < 1e-6: continue
            sl = G.win(np.minimum(a, b), np.maximum(a, b), keep + S)
            px, py = G.GX[sl], G.GY[sl]
            if px.size == 0: continue
            t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / (L * L), 0, 1)
            near = np.hypot(px - a[0] - t * d[0], py - a[1] - t * d[1]) <= keep
            free[sl] &= ~near
    for b in D["buildings"]:                       # 집 밑 + 둘레 1 m 땅도 고정(기초 치마벽 높이와 맞물림 — 검수 2026-12-09 뜬 집)
        P = np.asarray(_expand(b["poly"], 1.0), float); sl = G.win(P.min(0), P.max(0), S)
        px, py = G.GX[sl], G.GY[sl]
        if px.size == 0: continue
        m = Path(P).contains_points(np.stack([px.ravel(), py.ravel()], 1)).reshape(px.shape)
        free[sl] &= ~m
    free[0, :] = free[-1, :] = False; free[:, 0] = free[:, -1] = False
    H = G.H
    for _ in range(it):
        avg = (H[:-2, 1:-1] + H[2:, 1:-1] + H[1:-1, :-2] + H[1:-1, 2:]) / 4
        inner = H[1:-1, 1:-1]
        f = free[1:-1, 1:-1]
        inner[f] = avg[f]
    G.relaxed = free
