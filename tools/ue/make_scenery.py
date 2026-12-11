"""v10 경치(景色) — 플레이 범위 밖 먼 땅·산 능선·겉껍데기 집·숲, 신사 경내, 랜드마크, 마을 나무 자리(결정적).

    python3 tools/ue/make_scenery.py [world.json] [출력 폴더]
    (먼저 make_meshes.py 를 같은 출력 폴더로 돌려 height.npy 가 있어야 함)

목표: 지학실 창·참배 돌계단·육교·신사에서 보는 경치가 그림이 되게(docs/design/v10/SCENERY_v10.md).
만드는 것(모두 블록아웃 색 재질 — 이름 앞 BG_/S_/LM_ 은 맥에서 ue_dress 로 Fab 재질 연결):
  SM_FarLand.glb   범위 밖 땅(경계 밖 → 반지름 약 1.6 km). 논·밭·숲 조각(삼나무 조림지/잡목/대숲), 숲은 우툴두툴한 수관.
                   + 먼 산 능선 2겹(2.2 km, 3.4 km) — 안개에 묻혀 푸르게.
  SM_BgShells.glb  play:false 집 181채 → 창·문 없는 겉껍데기(벽+박공/우진각/외쪽 지붕, 층 띠·창 줄만 어둡게).
  SM_BgTrees.glb   범위 밖 나무(鎮守の森 뒷산·골짜기 끝 숲·배경 마을 뜰 나무) — 가벼운 덩어리 나무.
  SM_Shrine.glb    朝霧神社: 拝殿·本殿·玉垣·手水舎·社務所·神楽殿·末社·도리이 둘·석등·狛犬·석축·돌계단·자갈 마당·御神木 금줄.
  SM_Landmarks.glb 火の見櫓(마을 가운데), 給水塔(동쪽 언덕), 송전 철탑 3기 + 전선(북쪽 능선).
  scenery.json     나무 자리 전부(UE cm, 종류·높이·수관 반지름, zone=play/bg) + 랜드마크 자리.
                   범위 안 나무(play)는 맥에서 카드 나무(live/megatree.py)·Fab 식물로 세움. 미리보기용 덩어리는 SM_PlayTrees_preview.glb.
좌표·재질 규칙은 make_meshes.py 와 같음(glb.py).
"""
import sys, os, json, math, zlib
import numpy as np
from matplotlib.path import Path as MPath

H_ = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(H_))
sys.path.insert(0, H_); sys.path.insert(0, os.path.join(ROOT, "tools", "plan10"))
import geo, shrine
from glb import Mesh, write_glb, hexc

WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "ue/Asagiri/Import")
D = json.load(open(WJ))
B = np.array(D["boundary"], float)
BPATH = MPath(B)

# ------------------------------------------------------------------ 높이
_hm = json.load(open(os.path.join(OUT, "height.json")))
HN = np.load(os.path.join(OUT, "height.npy"))
HX0, HY0, HS = _hm["x0"], _hm["y0"], _hm["step"]
HX1, HY1 = HX0 + (HN.shape[1] - 1) * HS, HY0 + (HN.shape[0] - 1) * HS


def hnear(x, y):
    """make_meshes 의 최종 격자(조성 반영) 쌍선형. 격자 밖은 nan."""
    x = np.asarray(x, float); y = np.asarray(y, float)
    fx = (x - HX0) / HS; fy = (y - HY0) / HS
    ok = (fx >= 0) & (fy >= 0) & (fx <= HN.shape[1] - 1.001) & (fy <= HN.shape[0] - 1.001)
    i = np.clip(fx.astype(int), 0, HN.shape[1] - 2); j = np.clip(fy.astype(int), 0, HN.shape[0] - 2)
    tx = np.clip(fx - i, 0, 1); ty = np.clip(fy - j, 0, 1)
    z = (HN[j, i] * (1 - tx) * (1 - ty) + HN[j, i + 1] * tx * (1 - ty) + HN[j + 1, i] * (1 - tx) * ty + HN[j + 1, i + 1] * tx * ty)
    return np.where(ok, z, np.nan)


def _smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def farz_nat(x, y):
    """범위 밖 자연 땅: geo.ground 를 그대로 늘리되 북·남 능선에서 둥글게 꺾고, 멀어질수록 산줄기 굴곡을 더함."""
    x = np.asarray(x, float); y = np.asarray(y, float)
    z = geo.ground_np(x, y)
    # 북쪽 능선(鎮守の森 뒷산): 마루 y_r, 높이 h_r — 지붕선이 일직선이 되지 않게 봉우리·안부
    # 마루는 신사 뒤 100~130 m 앞에서 둥글게(앙각을 낮춰 하늘·먼 능선 겹이 보이게), 안부(鞍部)로 갈라짐
    y_r = 300 + 30 * np.sin(x / 190 + 0.7) + 15 * np.sin(x / 67 + 2.0)
    h_r = 76 + 18 * np.sin(x / 150 + 2.0) + 9 * np.sin(x / 53) + 5 * np.sin(x / 23 + 1)
    zn = h_r - 0.25 * np.maximum(0, y - y_r) - 0.002 * np.maximum(0, y_r - y) ** 2 * 0
    z = np.where(y > 200, _smin(z, zn, 22.0), z)
    # 남쪽 구릉(학교 뒤): 낮고 부드럽게, 남동(불꽃 방향)은 더 낮게
    y_s = -165 + 35 * np.sin(x / 170 + 1.3)
    h_s = 92 + 22 * np.sin(x / 120 + 1.0) + 10 * np.sin(x / 41) - 40 * np.exp(-((x - 420) / 260) ** 2)
    zs = h_s - 0.3 * np.maximum(0, y_s - y)
    z = np.where(y < 12, _smin(z, zs, 20.0), z)
    # 산줄기 굴곡(尾根·沢): 범위에서 멀수록 세게
    far = np.clip((np.hypot(x - 187, (y - 120) * 1.3) - 170) / 140, 0, 1)
    slope_w = np.clip((z - 4) / 25, 0, 1)
    z = z + far * slope_w * (7 * np.sin(x / 41 + y / 63) + 5 * np.sin(x / 19 - y / 37 + 1) + 3 * np.sin(x / 9 + y / 13))
    # 골짜기 끝: 동·서 멀리서는 골짜기 바닥이 넓어지며 논(바닥 0~2 m)
    vf = np.clip((np.abs(x - 187) - 260) / 500, 0, 1)
    z = np.where((z < 18) & (vf > 0), z * (1 - 0.6 * vf), z)
    return z


def farz(x, y):
    """최종 높이: 조성 격자 안이면 그것(가장자리 25 m 는 자연 땅과 섞음), 밖이면 farz_nat."""
    x = np.asarray(x, float); y = np.asarray(y, float)
    zn = farz_nat(x, y)
    zg = hnear(x, y)
    edge = np.minimum.reduce([x - HX0, HX1 - x, y - HY0, HY1 - y])
    w = np.clip(edge / 25.0, 0, 1)
    return np.where(np.isnan(zg), zn, zg * w + zn * (1 - w))


def bdist(px, py):
    """경계 고리까지 거리(안 = 음수)."""
    px = np.asarray(px, float); py = np.asarray(py, float)
    d2 = np.full(px.shape, np.inf)
    for (ax, ay), (bx, by) in zip(B, np.roll(B, -1, 0)):
        dx, dy = bx - ax, by - ay; L2 = dx * dx + dy * dy
        t = np.clip(((px - ax) * dx + (py - ay) * dy) / L2, 0, 1)
        d2 = np.minimum(d2, (px - ax - t * dx) ** 2 + (py - ay - t * dy) ** 2)
    ins = BPATH.contains_points(np.stack([px.ravel(), py.ravel()], 1)).reshape(px.shape)
    return np.where(ins, -1, 1) * np.sqrt(d2)


def hsh(*a):
    return zlib.crc32(repr(a).encode()) / 0xFFFFFFFF


def rng_for(*a):
    return np.random.default_rng(zlib.crc32(repr(a).encode()))


COLORS = {
    # 먼 땅
    "BG_paddy_a": "#7d8f56", "BG_paddy_b": "#8d9a6c", "BG_paddy_w": "#8f9b94", "BG_field": "#8a7a5c", "BG_grass": "#7b8650",
    "BG_ground": "#867d66", "BG_sugi": "#27331f", "BG_broad_a": "#3d5230", "BG_broad_b": "#4b5f35", "BG_bamboo": "#6c7d44",
    "BG_range_1": "#4d5d58", "BG_range_2": "#6f8088", "BG_road": "#77736b", "BG_ishigaki": "#8a8577", "BG_river": "#5d6b66",
    # 겉껍데기 집
    "BG_wall_a": "#d6d0c2", "BG_wall_b": "#c3b9a6", "BG_wall_c": "#a8a296", "BG_wall_d": "#6e5a48", "BG_wall_e": "#8c8f8c",
    "BG_roof_kawara": "#454b52", "BG_roof_gin": "#6b7077", "BG_roof_brown": "#5e4537", "BG_roof_blue": "#3e5670",
    "BG_roof_red": "#7d3b2e", "BG_roof_green": "#4d6155", "BG_win": "#2b3034", "BG_band": "#8a857b",
    # 나무
    "T_trunk": "#4a3f35", "T_trunk_sugi": "#5a4031", "T_sugi": "#2a3a26", "T_hinoki": "#33452b", "T_kusu": "#4a6533",
    "T_keyaki": "#5b7238", "T_sakura": "#53703a", "T_kaki": "#5e7a35", "T_momiji": "#6a7a33", "T_matsu": "#3a4b2e",
    "T_bamboo": "#6e8440", "T_trunk_bamboo": "#8f9a5c", "T_yanagi": "#7d9150", "T_shrub": "#4f6a36", "T_ume": "#5a7040",
    # 신사
    "S_shu": "#b2412a", "S_black": "#2a2624", "S_wood": "#8b6a4a", "S_wood_old": "#6e5641", "S_white": "#e7e2d6",
    "S_copper": "#5f8a78", "S_kawara": "#3e434a", "S_stone": "#a29d91", "S_stone_dark": "#7d796f", "S_ishigaki": "#8d877a",
    "S_gravel": "#bdb7a8", "S_pave": "#a8a398", "S_rope": "#d8c98f", "S_paper": "#f3f0e6", "S_gold": "#b89a52",
    # 랜드마크
    "LM_steel_red": "#a5442f", "LM_steel_white": "#d9d6cf", "LM_steel": "#6d7072", "LM_concrete": "#b5b0a5", "LM_wire": "#2a2a2a",
    "LM_bell": "#6b5a3a", "LM_roof": "#4a4d50",
}
CC = {k: hexc(v) for k, v in COLORS.items()}

# ------------------------------------------------------------------ 기본 도형
def box(m, mat, c, sx, sy, sz, yaw=0.0, z0=None):
    """가운데 c(x, y), 바닥 z0(없으면 c[2]) 의 상자. yaw 는 반시계 라디안."""
    cx, cy = c[0], c[1]; zb = c[2] if z0 is None else z0
    u = np.array([math.cos(yaw), math.sin(yaw)]); v = np.array([-u[1], u[0]])
    P = [np.array([cx, cy]) + u * a * sx / 2 + v * b * sy / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    zt = zb + sz
    for i in range(4):
        p, q = P[i], P[(i + 1) % 4]
        m.quad(mat, (*p, zb), (*q, zb), (*q, zt), (*p, zt))
    m.quad(mat, (*P[0], zt), (*P[1], zt), (*P[2], zt), (*P[3], zt))
    m.quad(mat, (*P[0], zb), (*P[3], zb), (*P[2], zb), (*P[1], zb))


def beam(m, mat, a, b, w, h=None):
    """a→b (3D) 가로 w, 세로 h 각재."""
    a = np.asarray(a, float); b = np.asarray(b, float); h = w if h is None else h
    d = b - a; L = np.linalg.norm(d)
    if L < 1e-6: return
    d /= L
    up = np.array([0, 0, 1.0]) if abs(d[2]) < 0.95 else np.array([1.0, 0, 0])
    s = np.cross(d, up); s /= np.linalg.norm(s); t = np.cross(s, d)
    C = [s * w / 2 + t * h / 2, -s * w / 2 + t * h / 2, -s * w / 2 - t * h / 2, s * w / 2 - t * h / 2]
    for i in range(4):
        p, q = C[i], C[(i + 1) % 4]
        m.quad(mat, tuple(a + p), tuple(a + q), tuple(b + q), tuple(b + p))
    m.quad(mat, *[tuple(b + c) for c in C]); m.quad(mat, *[tuple(a + c) for c in C[::-1]])


def cyl(m, mat, c, r, z0, z1, n=8, r1=None, cap=True):
    r1 = r if r1 is None else r1
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p0 = (c[0] + r * math.cos(a0), c[1] + r * math.sin(a0), z0); p1 = (c[0] + r * math.cos(a1), c[1] + r * math.sin(a1), z0)
        q0 = (c[0] + r1 * math.cos(a0), c[1] + r1 * math.sin(a0), z1); q1 = (c[0] + r1 * math.cos(a1), c[1] + r1 * math.sin(a1), z1)
        m.quad(mat, p0, p1, q1, q0)
        if cap and r1 > 0: m.tri(mat, (c[0], c[1], z1), q0, q1)


_ICO = None
def ico(sub=1):
    """단위 정이십면체(sub 번 쪼갬) 정점·면."""
    t = (1 + 5 ** 0.5) / 2
    V = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    V = [np.array(v, float) / np.linalg.norm(v) for v in V]
    for _ in range(sub):
        mid = {}; F2 = []
        def mp(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid:
                p = V[a] + V[b]; V.append(p / np.linalg.norm(p)); mid[k] = len(V) - 1
            return mid[k]
        for a, b, c in F:
            ab, bc, ca = mp(a, b), mp(b, c), mp(c, a)
            F2 += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        F = F2
    return np.array(V), np.array(F)
ICO = {0: ico(0), 1: ico(1)}


def blob(m, mat, c, rx, ry, rz, sub=1, jit=0.12, seed=0, flat_bottom=0.35):
    """수관 덩어리(정점 공유 → 매끈한 음영). 아래는 조금 납작."""
    V, F = ICO[sub]
    r = np.random.default_rng(seed)
    k = 1 + r.uniform(-jit, jit, len(V))
    P = V * k[:, None]
    P[:, 2] = np.where(P[:, 2] < 0, P[:, 2] * (1 - flat_bottom), P[:, 2])
    P = P * np.array([rx, ry, rz]) + np.asarray(c, float)
    m.grid(mat, P, F)                        # 설계 → glTF 는 회전이라 감기 방향 그대로(바깥 = 앞면)


def cone(m, mat, c, r, z0, z1, n=7, seed=0):
    """원뿔(삼나무 층) — 정점 공유."""
    rr = np.random.default_rng(seed)
    V = [(c[0], c[1], z1)]
    for i in range(n):
        a = 2 * math.pi * i / n + rr.uniform(-0.2, 0.2); k = r * rr.uniform(0.85, 1.12)
        V.append((c[0] + k * math.cos(a), c[1] + k * math.sin(a), z0 + rr.uniform(-0.2, 0.3)))
    V.append((c[0], c[1], z0 + (z1 - z0) * 0.12))
    I = []
    for i in range(n):
        a, b = 1 + i, 1 + (i + 1) % n
        I.append((0, a, b)); I.append((n + 1, b, a))
    m.grid(mat, np.array(V), np.array(I))


# ------------------------------------------------------------------ 나무
TREE_KINDS = {   # 종류 → (잎 재질 후보, 높이 범위 m, 수관 반지름/높이)
    "sugi": (["T_sugi"], (16, 26), 0.16), "hinoki": (["T_hinoki"], (12, 20), 0.2),
    "kusu": (["T_kusu"], (12, 18), 0.42), "keyaki": (["T_keyaki"], (12, 18), 0.45), "zouki": (["T_broad"], (6, 12), 0.4),
    "sakura": (["T_sakura"], (6, 9), 0.55), "kaki": (["T_kaki"], (4, 6.5), 0.45), "ume": (["T_ume"], (3, 4.5), 0.5),
    "momiji": (["T_momiji"], (4, 7), 0.5), "matsu": (["T_matsu"], (4, 8), 0.45), "bamboo": (["T_bamboo"], (7, 12), 0.25),
    "yanagi": (["T_yanagi"], (6, 9), 0.45), "shrub": (["T_shrub"], (1.2, 2.5), 0.6),
    "goshinboku": (["T_chinju"], (24, 28), 0.46),
}
COLORS.update({"T_broad": "#42592f", "T_chinju": "#2f4426", "T_sugi_old": "#223020"})
CC.update({k: hexc(COLORS[k]) for k in ("T_broad", "T_chinju", "T_sugi_old")})


def tree(m, kind, x, y, z, h, seed, lod=1, leafmat=None):
    """나무 한 그루(블록아웃). lod 0 = 먼 숲용(삼각형 최소)."""
    r = np.random.default_rng(seed)
    leaf = leafmat or TREE_KINDS[kind][0][0]
    sub = 1 if lod else 0
    if kind in ("sugi", "hinoki"):
        cyl(m, "T_trunk_sugi", (x, y), 0.22 * h / 20, z - 0.3, z + h * 0.45, n=5 if lod else 4, cap=False)
        n = 4 if lod else 2
        for k in range(n):
            t0 = 0.28 + 0.62 * k / n; t1 = t0 + 0.62 / n + 0.18
            rad = h * TREE_KINDS[kind][2] * (1 - 0.55 * k / n)
            cone(m, leaf, (x + r.normal(0, 0.15), y + r.normal(0, 0.15)), rad, z + h * t0, z + h * min(t1, 1.0), n=7 if lod else 5, seed=seed + k)
        return
    if kind == "bamboo":       # 대숲 한 무더기: 바깥으로 휘어 늘어진 잎 덩어리(위가 둥글고 넓게), 줄기 몇 대
        n = 6 if lod else 3
        for k in range(n):
            a = 2 * math.pi * k / n + r.uniform(0, 0.8); rr = r.uniform(0.8, 1.8)
            hh = h * r.uniform(0.7, 1.0)
            cx, cy = x + math.cos(a) * rr, y + math.sin(a) * rr
            blob(m, "T_bamboo", (cx, cy, z + hh * 0.72), 1.9, 1.9, hh * 0.24, sub=sub, seed=seed + k, jit=0.3)
            if lod:
                for j in range(2):
                    bx, by = x + r.normal(0, 0.7), y + r.normal(0, 0.7)
                    beam(m, "T_trunk_bamboo", (bx, by, z), (cx + (cx - x) * 0.2, cy + (cy - y) * 0.2, z + hh * 0.7), 0.08)
        blob(m, "T_bamboo", (x, y, z + h * 0.88), 2.2, 2.2, h * 0.18, sub=sub, seed=seed + 9, jit=0.3)
        return
    if kind == "shrub":
        blob(m, leaf, (x, y, z + h * 0.45), h * 0.65, h * 0.6, h * 0.5, sub=sub, seed=seed); return
    # 활엽수: 줄기 + 덩어리 여럿
    crown_r = h * TREE_KINDS[kind][2]
    tz = h * (0.35 if kind not in ("sakura", "matsu", "yanagi", "ume") else 0.3)
    cyl(m, "T_trunk", (x, y), max(0.12, h * 0.025), z - 0.3, z + tz + crown_r * 0.4, n=5 if lod else 4, r1=max(0.08, h * 0.015), cap=False)
    if kind == "matsu":      # 소나무: 비스듬한 줄기 + 납작한 구름 층
        lx, ly = r.normal(0, 0.25, 2) * h
        beam(m, "T_trunk", (x, y, z + tz), (x + lx, y + ly, z + h * 0.8), max(0.12, h * 0.025))
        for k in range(3 if lod else 2):
            t = 0.55 + 0.2 * k; cx, cy = x + lx * t + r.normal(0, 0.6), y + ly * t + r.normal(0, 0.6)
            blob(m, leaf, (cx, cy, z + h * t), crown_r * (1 - 0.25 * k), crown_r * (0.9 - 0.2 * k), crown_r * 0.32, sub=sub, seed=seed + k)
        return
    if kind == "goshinboku":   # 御神木: 굵은 줄기 + 갈라진 큰 가지 + 넓은 수관 덩어리 8개
        cyl(m, "T_trunk", (x, y), 1.1, z - 0.5, z + 6, n=10, r1=0.8, cap=False)
        for k in range(5):
            a = 2 * math.pi * k / 5 + 0.4
            beam(m, "T_trunk", (x, y, z + 5), (x + math.cos(a) * crown_r * 0.6, y + math.sin(a) * crown_r * 0.6, z + h * 0.62), 0.5)
        for k in range(8):
            a = 2 * math.pi * k / 8 + r.uniform(0, 0.6); rr = crown_r * r.uniform(0.45, 0.7)
            blob(m, leaf, (x + math.cos(a) * rr, y + math.sin(a) * rr, z + h * r.uniform(0.6, 0.8)), crown_r * 0.55, crown_r * 0.55, crown_r * 0.38, sub=1, seed=seed + k)
        blob(m, leaf, (x, y, z + h * 0.86), crown_r * 0.6, crown_r * 0.6, crown_r * 0.35, sub=1, seed=seed + 20)
        return
    nb = (5 if kind in ("kusu", "keyaki") else 3) if lod else 1
    if nb == 1:
        blob(m, leaf, (x, y, z + tz + crown_r * 0.85), crown_r, crown_r, crown_r * 0.85, sub=sub, seed=seed); return
    for k in range(nb):
        a = 2 * math.pi * k / nb + r.uniform(0, 1)
        rr = crown_r * r.uniform(0.3, 0.55)
        cz = z + tz + crown_r * r.uniform(0.55, 1.1)
        if kind == "yanagi": cz = z + tz + crown_r * r.uniform(0.3, 0.8)
        blob(m, leaf, (x + math.cos(a) * rr, y + math.sin(a) * rr, cz), crown_r * r.uniform(0.6, 0.8), crown_r * r.uniform(0.6, 0.8),
             crown_r * r.uniform(0.5, 0.7) * (1.3 if kind == "yanagi" else 1), sub=sub, seed=seed + k)
    blob(m, leaf, (x, y, z + tz + crown_r * 1.25), crown_r * 0.65, crown_r * 0.65, crown_r * 0.55, sub=sub, seed=seed + 9)


# ------------------------------------------------------------------ 막힌 곳(나무가 피할 것)
PATHS = [(np.asarray(p["pts"], float), p.get("w", 2.0)) for p in D["paths"]]
BLD_POLYS = [np.asarray(b["poly"], float) for b in D["buildings"] if b.get("play")]   # 배경(play:false) 집은 make_scenery 가 다시 뿌림
BLD_PATHS = [MPath(p) for p in BLD_POLYS]
BLD_BB = np.array([[p[:, 0].min(), p[:, 1].min(), p[:, 0].max(), p[:, 1].max()] for p in BLD_POLYS])


def path_clear(x, y):
    """(x, y) 에서 가장 가까운 길 가장자리까지(m). 길 안이면 음수."""
    best = 1e9
    for P, w in PATHS:
        if np.abs(P[:, 0] - x).min() > 30 and np.abs(P[:, 1] - y).min() > 30: continue
        for a, b in zip(P, P[1:]):
            d = b[:2] - a[:2]; L2 = float(d @ d)
            t = 0 if L2 < 1e-9 else min(1, max(0, ((x - a[0]) * d[0] + (y - a[1]) * d[1]) / L2))
            best = min(best, math.hypot(x - a[0] - t * d[0], y - a[1] - t * d[1]) - w / 2)
    return best


def bld_clear(x, y, pad):
    """건물 바닥에서 pad m 안이면 False."""
    m = (BLD_BB[:, 0] - pad < x) & (BLD_BB[:, 2] + pad > x) & (BLD_BB[:, 1] - pad < y) & (BLD_BB[:, 3] + pad > y)
    for i in np.nonzero(m)[0]:
        P = BLD_POLYS[i]
        if BLD_PATHS[i].contains_point((x, y)): return False
        for a, b in zip(P, np.roll(P, -1, 0)):
            d = b - a; L2 = float(d @ d); t = min(1, max(0, ((x - a[0]) * d[0] + (y - a[1]) * d[1]) / L2))
            if math.hypot(x - a[0] - t * d[0], y - a[1] - t * d[1]) < pad: return False
    return True


def shrine_flat(x, y, pad=0.0):
    return any(shrine._rect_d(np.array([x]), np.array([y]), *t[1:5])[0] <= pad for t in shrine.TERR)


TREES = []           # dict(id, kind, x, y, z, h, zone)
# 학교 → 二の鳥居 시선 축(옥상·3층 창, world.py 와 같은 눈): 이 축을 가리는 나무는 안 심음
SIGHT = [((200.0, 56.0, 20.8), (113.0, 187.0, 32.39)), ((208.5, 62.4, 17.3), (113.0, 187.0, 32.39))]
def blocks_sight(x, y, z, h, cr):
    for e, t in SIGHT:
        d = np.array(t[:2]) - np.array(e[:2]); L2 = float(d @ d)
        s_ = min(1, max(0, ((x - e[0]) * d[0] + (y - e[1]) * d[1]) / L2))
        if s_ > 0.97: continue
        if math.hypot(x - e[0] - s_ * d[0], y - e[1] - s_ * d[1]) < cr + 1.5 and z + h > e[2] + s_ * (t[2] - e[2]) - 0.5: return True
    return False
def add_tree(kind, x, y, h=None, zone="bg", tag=""):
    r = rng_for("tree", round(x, 1), round(y, 1))
    lo, hi = TREE_KINDS[kind][1]
    h = h or float(r.uniform(lo, hi))
    z = float(farz(np.array([x]), np.array([y]))[0])
    if tag != "御神木" and blocks_sight(x, y, z, h, h * TREE_KINDS[kind][2]): return
    TREES.append(dict(id="TR%04d" % len(TREES), kind=kind, x=round(x, 2), y=round(y, 2), z=round(z, 2), h=round(h, 2), zone=zone, tag=tag))


# 배경 집 자리: world_v10 의 play:false 집(옛 계획의 반듯한 줄 배치)은 쓰지 않고, 범위 밖 땅의 등고선 골목을 따라 다시 뿌림.
#   일본 비탈 동네처럼 등고선 길 양옆에 집이 붙고(위쪽 집은 석축 단 위), 군데군데 빈 터·밭. 범위에서 멀수록 성기게(250 m 밖은 없음 → 먼 땅만).
def contour_y(x, z, south=False):
    """x 에서 높이 z 인 y(북쪽 비탈은 개울에서 위로, 남쪽은 아래로 찾음). 없으면 None."""
    c = geo.yc(x)
    ys_ = np.arange(c, c + 200, 0.5) if not south else np.arange(c, c - 160, -0.5)
    zz = farz_nat(np.full(ys_.shape, x), ys_)
    k = np.nonzero(zz >= z)[0]
    return float(ys_[k[0]]) if len(k) else None

BG_HOUSES = []        # (cx, cy, u(앞면 방향), w, d, z0, zmin, lane_z)
BG_LANES = []         # 배경 골목 띠(점 목록)
def _poly(cx, cy, u, w, d):
    v = np.array([-u[1], u[0]])
    return np.array([np.array([cx, cy]) + u * a * w / 2 + v * b_ * d / 2 for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
def _free(P, pad=1.0):
    c = P.mean(0)
    for (hx, hy, *_r) in BG_HOUSES:
        if math.hypot(hx - c[0], hy - c[1]) < 6.5: return False
    return bld_clear(c[0], c[1], 4.5) and all(bld_clear(q[0], q[1], pad) for q in P)
rs = np.random.default_rng(2026)
LEVELS = [(z, False) for z in (2.5, 6.0, 9.5, 13.0, 16.5, 20.0, 23.5, 27.0)] + [(z, True) for z in (2.5, 5.5, 8.5)]
for zl, south in LEVELS:
    pts = []
    for x in np.arange(-120, 470, 3.0):
        y = contour_y(x, zl, south)
        if y is None: pts.append(None); continue
        pts.append((x, y))
    # 골목 조각: 범위 밖에서만, 끊김 있음(막다른 길)
    run = []
    for i, q in enumerate(pts):
        ok = q is not None and bdist(np.array([q[0]]), np.array([q[1]]))[0] > 6 and abs(q[1] - geo.yc(q[0])) > 7
        if south and q is not None and 140 < q[0] < 310: ok = False                  # 학교·운동장
        if ok and run and math.hypot(q[0] - run[-1][0], q[1] - run[-1][1]) > 6: ok = False
        if ok: run.append(q)
        if (not ok or i == len(pts) - 1) and len(run) >= 4:
            BG_LANES.append((zl, south, run)); run = []
        elif not ok: run = []
for zl, south, run in BG_LANES:
    P = np.array(run)
    for i in range(1, len(P) - 1, 2):
        x, y = P[i]
        dist_b = bdist(np.array([x]), np.array([y]))[0]
        dens = 0.42 if dist_b < 60 else (0.22 if dist_b < 150 else (0.07 if dist_b < 250 else 0.0))
        clus = hsh("hamlet", int((x + 0.5 * y) // 38), int(zl)) * 1.8          # 작은 마을(集落) 덩어리 ↔ 밭·숲 빈터
        dens *= 0 if clus < 0.45 else clus
        t = P[i + 1] - P[i - 1]; u = t / np.linalg.norm(t)
        n_up = np.array([-u[1], u[0]]) * (-1 if south else 1)
        if n_up[1] * (-1 if south else 1) < 0: n_up = -n_up
        for side in (1, -1):                                 # 길 위쪽(석축 단)·아래쪽
            if rs.uniform() > dens: continue
            w, d = rs.uniform(6.5, 11.0), rs.uniform(5.0, 8.0)
            off = 1.4 + d / 2 + rs.uniform(0, 1.2)
            c = np.array([x, y]) + n_up * side * off + u * rs.uniform(-1.5, 1.5)
            ang = rs.normal(0, 0.12); uu = np.array([u[0] * math.cos(ang) - u[1] * math.sin(ang), u[0] * math.sin(ang) + u[1] * math.cos(ang)])
            if rs.uniform() < 0.2: uu = np.array([-uu[1], uu[0]]); w, d = d + 1.0, w - 1.0     # 길에 박공 쪽을 내민 집
            Pq = _poly(c[0], c[1], uu, w, d)
            if bdist(Pq[:, 0], Pq[:, 1]).min() < 3.0: continue
            if np.abs(Pq[:, 1] - np.array([geo.yc(q) for q in Pq[:, 0]])).min() < 6: continue
            if not _free(Pq): continue
            zc = farz(Pq[:, 0], Pq[:, 1])
            if zc.max() - zc.min() > 4.5: continue                                # 절벽 위는 안 지음
            z0 = float(zl + (0.6 if side > 0 else 0.0)) if side > 0 else float(min(zl - 0.2, zc.max()))
            if side < 0: z0 = float(max(zc.min() + 0.3, zl - 3.0))
            BG_HOUSES.append((float(c[0]), float(c[1]), uu, w, d, z0, float(zc.min()), zl))
# 새 배경 집을 막힌 곳에 넣음(나무가 피하게) — 옛 play:false 집은 처음부터 뺌
for (cx, cy, u, w, d, *_r) in BG_HOUSES:
    P = _poly(cx, cy, u, w + 1.0, d + 1.0)
    BLD_POLYS.append(P); BLD_PATHS.append(MPath(P))
BLD_BB = np.array([[p[:, 0].min(), p[:, 1].min(), p[:, 0].max(), p[:, 1].max()] for p in BLD_POLYS])
HC = np.array([[h[0], h[1]] for h in BG_HOUSES]) if BG_HOUSES else np.zeros((0, 2))
print("bg houses", len(BG_HOUSES), "lanes", len(BG_LANES))


# ------------------------------------------------------------------ 1. 먼 땅
def axis(lo_f, hi_f, lo, hi, step=4.0, grow=1.1):
    a = list(np.arange(lo_f, hi_f + 1e-6, step))
    s = step
    while a[-1] < hi: s *= grow; a.append(a[-1] + s)
    b = [lo_f]; s = step
    while b[-1] > lo: s *= grow; b.append(b[-1] - s)
    return np.array(sorted(set(b[1:] + a)))

xs = axis(-20.0, 380.0, -2300, 2700)
ys = axis(-30.0, 270.0, -2100, 2300)
GX, GY = np.meshgrid(xs, ys)
GZ = farz(GX, GY)
BD = bdist(GX, GY)
# 경계 + 8 m 안은 SM_Terrain 이 덮음 → 그 아래로 숨김(틈 안 생기게 조금 겹침)
GZ = np.where(BD < 8.5, GZ - 0.8, GZ)
# 땅 덮개 분류(정점마다)
slope = np.zeros_like(GZ)
gy_, gx_ = np.gradient(GZ, ys, xs)
slope = np.hypot(gx_, gy_)
cls = np.full(GZ.shape, "", object)
def _near_houses(X, Y, r=16.0):
    out = np.zeros(X.shape, bool)
    for hx, hy in HC: out |= (np.abs(X - hx) < r) & (np.abs(Y - hy) < r)
    return out
village = _near_houses(GX, GY) & (BD > 0)                                     # 배경 집 둘레(숲 수관을 올리지 않음)
paddy = (GZ < 4.5) & (slope < 0.12) & ~village
def patch(x, y, sx, sy, salt):
    return np.vectorize(lambda a, b: hsh(salt, int(math.floor(a / sx)), int(math.floor(b / sy))))(x, y)
P1 = patch(GX + 0.3 * GY, GY - 0.2 * GX, 70, 45, "forest")
P2 = patch(GX, GY, 28, 18, "paddy")
forest = ~paddy & ~village & ((GZ > 9) | (slope > 0.3))
cls[:] = "BG_grass"
vil_core = _near_houses(GX, GY, 7.0) & (BD > 0)
cls[village] = np.where(P2[village] < 0.35, "BG_field", np.where(P2[village] < 0.6, "BG_grass", np.where(P2[village] < 0.8, "BG_paddy_b", "BG_grass")))
cls[vil_core] = "BG_ground"
cls[paddy] = np.where(P2[paddy] < 0.5, "BG_paddy_a", np.where(P2[paddy] < 0.8, "BG_paddy_b", "BG_paddy_w"))
cls[~paddy & ~forest & ~village & (P2 > 0.75)] = "BG_field"
fz = np.where(P1 < 0.38, "BG_sugi", np.where(P1 < 0.7, "BG_broad_a", np.where(P1 < 0.9, "BG_broad_b", "BG_bamboo")))
fz = np.where((fz == "BG_bamboo") & (GZ > 45), "BG_broad_a", fz)
cls[forest] = fz[forest]
# 숲 수관: 우툴두툴(잎 덩어리 높이 6~12 m) — 경계 가까이는 낮게(개별 나무 SM_BgTrees 가 맡음)
nz = (np.sin(GX / 7.3 + GY / 5.1) * np.sin(GX / 4.1 - GY / 6.7) + 0.5 * np.sin(GX / 2.3 + GY / 3.1)) * 0.5 + 0.5
canopy = np.where(np.isin(cls, ["BG_sugi", "BG_broad_a", "BG_broad_b", "BG_bamboo"]), 6 + 6 * nz, 0) * np.clip((BD - 40) / 60, 0, 1)
canopy = np.where(cls == "BG_sugi", canopy * 1.4, canopy)
GZ = GZ + canopy
far = Mesh()
ny, nx = GZ.shape
Vall = np.stack([GX.ravel(), GY.ravel(), GZ.ravel()], 1)
ii = np.arange(ny * nx).reshape(ny, nx)
a, b, c, d = ii[:-1, :-1].ravel(), ii[:-1, 1:].ravel(), ii[1:, 1:].ravel(), ii[1:, :-1].ravel()
inner = (BD[:-1, :-1] < -3) & (BD[:-1, 1:] < -3) & (BD[1:, 1:] < -3) & (BD[1:, :-1] < -3)     # 경계 안쪽 칸: 버림
keep = ~inner.ravel()
ccl = cls[:-1, :-1].ravel()
for mat in sorted(set(ccl[keep])):
    sel = keep & (ccl == mat)
    T = np.concatenate([np.stack([a[sel], b[sel], c[sel]], 1), np.stack([a[sel], c[sel], d[sel]], 1)])
    used, inv = np.unique(T.ravel(), return_inverse=True)
    far.grid(mat, Vall[used], inv.reshape(-1, 3))
# 개울·논 물길(골짜기 바닥 따라 동·서로 길게) — 지형 위 0.15 m 띠
def river_strip(m, x0, x1, step=8.0, w=6.0):
    xs_ = np.arange(x0, x1 + 1, step) if x1 > x0 else np.arange(x0, x1 - 1, -step)
    for xa, xb in zip(xs_, xs_[1:]):
        ya, yb = geo.yc(xa), geo.yc(xb)
        if bdist(np.array([xa]), np.array([ya]))[0] < 10: continue
        za = float(farz(np.array([xa]), np.array([ya]))[0]) + 0.15; zb = float(farz(np.array([xb]), np.array([yb]))[0]) + 0.15
        m.quad("BG_river", (xa, ya - w / 2, za), (xb, yb - w / 2, zb), (xb, yb + w / 2, zb), (xa, ya + w / 2, za))
river_strip(far, 60, -1500); river_strip(far, 300, 1900)
# 먼 산 능선 2겹(맵 가운데 O 를 둘러싼 띠). 남동(불꽃 방향)·동서 골짜기 입구는 낮게.
O = np.array([187.0, 122.0])
def ridge_ring(m, mat, R, base_h, amp, seed):
    n = 240
    th = np.linspace(0, 2 * np.pi, n + 1)
    r = np.random.default_rng(seed)
    ph = r.uniform(0, 6.28, 6)
    hh = base_h + amp * (0.5 * np.sin(3 * th + ph[0]) + 0.3 * np.sin(7 * th + ph[1]) + 0.15 * np.sin(17 * th + ph[2]) + 0.08 * np.sin(41 * th + ph[3]))
    az = (90 - np.degrees(th)) % 360                            # 북 = 0, 시계
    def gap(a0, w, k): return 1 - k * np.exp(-(((az - a0 + 180) % 360 - 180) / w) ** 2)
    hh = hh * gap(90, 18, 0.45) * gap(270, 18, 0.35) * gap(135, 22, 0.5)
    for i in range(n):
        p0 = O + R * np.array([math.cos(th[i]), math.sin(th[i])]); p1 = O + R * np.array([math.cos(th[i + 1]), math.sin(th[i + 1])])
        q0 = O + (R + 300) * np.array([math.cos(th[i]), math.sin(th[i])]); q1 = O + (R + 300) * np.array([math.cos(th[i + 1]), math.sin(th[i + 1])])
        s0 = O + (R - 500) * np.array([math.cos(th[i]), math.sin(th[i])]); s1 = O + (R - 500) * np.array([math.cos(th[i + 1]), math.sin(th[i + 1])])
        m.quad(mat, (*s0, -60), (*s1, -60), (*p1, hh[i + 1] * 0.55), (*p0, hh[i] * 0.55))           # 앞 비탈(먼 땅 끝과의 틈 덮음)
        m.quad(mat, (*p0, hh[i] * 0.55), (*p1, hh[i + 1] * 0.55), (*q1, hh[i + 1]), (*q0, hh[i]))   # 마루까지
ridge_ring(far, "BG_range_1", 1700, 330, 150, 3)
ridge_ring(far, "BG_range_2", 3400, 760, 330, 8)
write_glb(os.path.join(OUT, "SM_FarLand.glb"), far, CC)


# ------------------------------------------------------------------ 2. 겉껍데기 집
shell = Mesh()
WALLS = ["BG_wall_a", "BG_wall_a", "BG_wall_b", "BG_wall_b", "BG_wall_c", "BG_wall_d", "BG_wall_e"]
ROOFS = ["BG_roof_kawara", "BG_roof_kawara", "BG_roof_kawara", "BG_roof_gin", "BG_roof_gin", "BG_roof_brown", "BG_roof_blue", "BG_roof_red", "BG_roof_green"]
def _oriented(P):
    """사각형 바닥 → 가운데, 긴 축 단위벡터, 긴 변, 짧은 변."""
    c = P.mean(0)
    e = [P[(i + 1) % len(P)] - P[i] for i in range(len(P))]
    L = [np.linalg.norm(v) for v in e]
    k = int(np.argmax(L)); u = e[k] / L[k]; v = np.array([-u[1], u[0]])
    pu = (P - c) @ u; pv = (P - c) @ v
    return c, u, v, pu.max() - pu.min(), pv.max() - pv.min()
# 골목 띠(흙·아스팔트 섞인 좁은 길) — 집이 붙은 곳만
for zl, south, run in BG_LANES:
    P = np.array(run)
    for p0, p1 in zip(P, P[1:]):
        t = p1 - p0; L = np.linalg.norm(t)
        if L < 1e-6: continue
        n = np.array([-t[1], t[0]]) / L * 1.2
        z0_, z1_ = float(farz(np.array([p0[0]]), np.array([p0[1]]))[0]) + 0.12, float(farz(np.array([p1[0]]), np.array([p1[1]]))[0]) + 0.12
        shell.quad("BG_road", (*(p0 - n), z0_), (*(p1 - n), z1_), (*(p1 + n), z1_), (*(p0 + n), z0_))
n_shell = 0
for i_h, (cx, cy, u, Lu, Lv, z0, zmin, zl) in enumerate(BG_HOUSES):
    c = np.array([cx, cy]); v = np.array([-u[1], u[0]])
    r = rng_for("shell", i_h)
    fl = 1 if r.uniform() < 0.25 else (3 if r.uniform() < 0.08 else 2)
    eave = z0 + 0.45 + fl * 2.8
    wall = WALLS[int(r.uniform() * len(WALLS))]; roof = ROOFS[int(r.uniform() * len(ROOFS))]
    if zl < 10 and r.uniform() < 0.5: roof = r.choice(["BG_roof_kawara", "BG_roof_red", "BG_roof_gin"])      # 아래 동네 = 옛 기와·함석
    yaw = math.atan2(u[1], u[0])
    sx, sy = Lu, Lv
    if z0 - zmin > 0.6:                                         # 비탈 집: 석축·콘크리트 기초 단
        box(shell, "BG_ishigaki", (cx, cy), sx + 1.2, sy + 1.2, z0 - zmin + 0.4, yaw, z0=zmin - 0.4)
    box(shell, wall, (cx, cy), sx, sy, eave - (z0 - 0.3), yaw, z0=z0 - 0.3)
    for k in range(fl):                                     # 층마다 창 줄(어두운 띠)·층 띠
        zz = z0 + 0.45 + k * 2.8
        for side in (-1, 1):
            q = np.array(c) + v * side * (sy / 2 + 0.02)
            a_ = q - u * sx * 0.38; b_ = q + u * sx * 0.38
            n_ = v * side * 0.02
            shell.quad("BG_win", (*(a_ + n_), zz + 0.9), (*(b_ + n_), zz + 0.9), (*(b_ + n_), zz + 2.0), (*(a_ + n_), zz + 2.0)) if side > 0 else \
                shell.quad("BG_win", (*(b_ + n_), zz + 0.9), (*(a_ + n_), zz + 0.9), (*(a_ + n_), zz + 2.0), (*(b_ + n_), zz + 2.0))
        if k: box(shell, "BG_band", (c[0], c[1]), sx + 0.08, sy + 0.08, 0.18, yaw, z0=zz - 0.05)
    kind = r.choice(["gable", "gable", "gable", "hip", "shed", "flat"] if fl < 3 else ["flat", "gable", "hip"])
    ov = 0.55
    hx, hy = sx / 2 + ov, sy / 2 + ov
    def W(a, b, z): p = np.array(c) + u * a + v * b; return (p[0], p[1], z)
    if kind == "flat":
        box(shell, "BG_band", (c[0], c[1]), sx + 0.1, sy + 0.1, 0.5, yaw, z0=eave)
    elif kind == "shed":
        rise = sy * 0.2
        shell.quad(roof, W(-hx, -hy, eave), W(hx, -hy, eave), W(hx, hy, eave + rise), W(-hx, hy, eave + rise))
        shell.quad(roof, W(-hx, hy, eave + rise - 0.1), W(hx, hy, eave + rise - 0.1), W(hx, -hy, eave - 0.1), W(-hx, -hy, eave - 0.1))
        shell.quad(wall, W(-sx / 2, sy / 2, eave), W(-sx / 2, -sy / 2, eave), W(-sx / 2, -sy / 2, eave), W(-sx / 2, sy / 2, eave + rise))
        shell.tri(wall, W(-sx / 2, -sy / 2, eave), W(-sx / 2, sy / 2, eave), W(-sx / 2, sy / 2, eave + rise))
        shell.tri(wall, W(sx / 2, sy / 2, eave), W(sx / 2, -sy / 2, eave), W(sx / 2, sy / 2, eave + rise))
    else:
        rise = sy / 2 * (0.5 if roof in ("BG_roof_kawara", "BG_roof_gin") else 0.4)
        top = eave + rise * hy / (sy / 2)
        rx = hx if kind == "gable" else hx - hy * 0.9
        shell.quad(roof, W(-hx, -hy, eave - 0.05), W(hx, -hy, eave - 0.05), W(rx, 0, top), W(-rx, 0, top))
        shell.quad(roof, W(hx, hy, eave - 0.05), W(-hx, hy, eave - 0.05), W(-rx, 0, top), W(rx, 0, top))
        if kind == "gable":
            shell.tri(wall, W(-sx / 2, -sy / 2, eave), W(-sx / 2, sy / 2, eave), W(-sx / 2, 0, top - 0.1))
            shell.tri(wall, W(sx / 2, sy / 2, eave), W(sx / 2, -sy / 2, eave), W(sx / 2, 0, top - 0.1))
            shell.tri(roof, W(-hx, hy, eave - 0.05), W(-hx, -hy, eave - 0.05), W(-hx, 0, top))   # 박공 끝 지붕 두께 대신 닫기
            shell.tri(roof, W(hx, -hy, eave - 0.05), W(hx, hy, eave - 0.05), W(hx, 0, top))
        else:
            shell.tri(roof, W(-hx, hy, eave - 0.05), W(-hx, -hy, eave - 0.05), W(-rx, 0, top))
            shell.tri(roof, W(hx, -hy, eave - 0.05), W(hx, hy, eave - 0.05), W(rx, 0, top))
    n_shell += 1
write_glb(os.path.join(OUT, "SM_BgShells.glb"), shell, CC)
print("shells", n_shell)


# ------------------------------------------------------------------ 3. 신사(SM_Shrine)
sh = Mesh()
def gable_roof(m, mat, c, yaw, Lx, Ly, z_eave, rise, ov=1.2, ovx=1.0, hip=False, under="S_wood"):
    """yaw 방향(용마루)으로 긴 맞배/우진각 지붕(두께 0.25)."""
    u = np.array([math.cos(yaw), math.sin(yaw)]); v = np.array([-u[1], u[0]])
    def W(a, b, z): p = np.asarray(c[:2]) + u * a + v * b; return (p[0], p[1], z)
    hx, hy = Lx / 2 + ovx, Ly / 2 + ov
    top = z_eave + rise
    rx = hx if not hip else max(0.3, hx - hy)
    for t, mm in ((0.0, mat), (-0.25, under)):
        if t == 0:
            m.quad(mm, W(-hx, -hy, z_eave), W(hx, -hy, z_eave), W(rx, 0, top), W(-rx, 0, top))
            m.quad(mm, W(hx, hy, z_eave), W(-hx, hy, z_eave), W(-rx, 0, top), W(rx, 0, top))
            if hip:
                m.tri(mm, W(-hx, hy, z_eave), W(-hx, -hy, z_eave), W(-rx, 0, top)); m.tri(mm, W(hx, -hy, z_eave), W(hx, hy, z_eave), W(rx, 0, top))
        else:
            m.quad(mm, W(-rx, 0, top + t), W(rx, 0, top + t), W(hx, -hy, z_eave + t), W(-hx, -hy, z_eave + t))
            m.quad(mm, W(rx, 0, top + t), W(-rx, 0, top + t), W(-hx, hy, z_eave + t), W(hx, hy, z_eave + t))
    # 처마 끝 두께
    m.quad(mat, W(-hx, -hy, z_eave - 0.25), W(hx, -hy, z_eave - 0.25), W(hx, -hy, z_eave), W(-hx, -hy, z_eave))
    m.quad(mat, W(hx, hy, z_eave - 0.25), W(-hx, hy, z_eave - 0.25), W(-hx, hy, z_eave), W(hx, hy, z_eave))
    beam(m, mat, W(-rx - 0.2, 0, top + 0.12), W(rx + 0.2, 0, top + 0.12), 0.45, 0.4)      # 용마루(棟)
    return W

def raised_hall(m, c, w, d, z, floor_h, wall_h, roof_mat, roof_rise, wall_mat="S_wood", hip=False, ov=1.4, open_front=False):
    """기둥 위 마루 + 벽 + 지붕(일본 신사 건물 기본). 앞 = -y."""
    x, y = c
    box(m, "S_stone", (x, y), w + 0.8, d + 0.8, 0.35, 0, z0=z - 0.1)                # 기단(基壇)
    for px in np.linspace(-w / 2, w / 2, max(2, int(w / 2.2) + 1)):
        for py in (-d / 2, d / 2):
            cyl(m, "S_wood_old", (x + px, y + py), 0.14, z + 0.25, z + floor_h, n=6)
    box(m, "S_wood_old", (x, y), w + 0.9, d + 0.9, 0.16, 0, z0=z + floor_h)        # 마루·쪽마루(縁)
    zf = z + floor_h + 0.16
    if open_front:
        for px in np.linspace(-w / 2, w / 2, max(2, int(w / 2.2) + 1)):
            for py in (-d / 2, d / 2):
                cyl(m, "S_wood", (x + px, y + py), 0.13, zf, zf + wall_h, n=6)
        box(m, "S_wood", (x, y + d / 2 - 0.1), w, 0.2, wall_h, 0, z0=zf)
    else:
        box(m, wall_mat, (x, y), w, d, wall_h, 0, z0=zf)
        for px in np.linspace(-w / 2, w / 2, max(2, int(w / 2.2) + 1)):           # 기둥 드러남
            for py in (-d / 2 - 0.02, d / 2 + 0.02):
                box(m, "S_wood_old", (x + px, y + py), 0.26, 0.08, wall_h, 0, z0=zf)
        box(m, "S_white", (x, y - d / 2 - 0.03), w * 0.9, 0.06, wall_h * 0.28, 0, z0=zf + wall_h * 0.66)   # 위쪽 흰 회벽 띠
    box(m, "S_wood_old", (x, y), w + 0.3, d + 0.3, 0.35, 0, z0=zf + wall_h)        # 도리
    W = gable_roof(m, roof_mat, (x, y), 0.0, w, d, zf + wall_h + 0.35, roof_rise, ov=ov, ovx=ov * 0.8, hip=hip)
    return zf

def torii(m, x, y, z, span, h, kind):
    col = "S_shu" if kind == "ni" else "S_stone"
    top = "S_black" if kind == "ni" else "S_stone"
    r0 = 0.24 if kind == "ni" else 0.22
    for s in (-1, 1):
        cyl(m, col, (x + s * span / 2, y), r0 * 1.08, z, z + h * 0.97, n=10, r1=r0 * 0.92)
        cyl(m, "S_black" if kind == "ni" else "S_stone_dark", (x + s * span / 2, y), r0 * 1.25, z, z + 0.45, n=10)   # 根巻
    beam(m, col, (x - span / 2 - 0.55, y, z + h * 0.78), (x + span / 2 + 0.55, y, z + h * 0.78), 0.2, 0.3)       # 貫
    beam(m, col, (x - span / 2 - 1.0, y, z + h * 0.95), (x + span / 2 + 1.0, y, z + h * 0.95), 0.34, 0.28)       # 島木
    n = 8                                                                                                        # 笠木: 끝이 휘어 오름(反り)
    for i in range(n):
        t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        xa, xb = x + t0 * (span / 2 + 1.45), x + t1 * (span / 2 + 1.45)
        za, zb = z + h * 0.95 + 0.28 + 0.28 * t0 ** 4, z + h * 0.95 + 0.28 + 0.28 * t1 ** 4
        beam(m, top, (xa, y, za + 0.17), (xb, y, zb + 0.17), 0.46, 0.34)
    box(m, col, (x, y), 0.3, 0.22, h * 0.95 - h * 0.78, 0, z0=z + h * 0.78)                                      # 額束
    box(m, "S_black", (x, y - 0.14), 0.7, 0.06, 0.95, 0, z0=z + h * 0.8)                                       # 扁額
    box(m, "S_gold", (x, y - 0.18), 0.5, 0.02, 0.75, 0, z0=z + h * 0.81)

def lantern(m, x, y, z, s=1.0):
    # 비탈·계단 모서리에 걸치지 않게: 받침 네 귀퉁이 중 가장 높은 땅에 앉히고, 가장 낮은 땅 밑까지 기단석(基壇)을 채움(2026-12-09 사용자)
    cx = np.array([x - 0.4 * s, x + 0.4 * s, x - 0.4 * s, x + 0.4 * s, x]); cy = np.array([y - 0.4 * s, y - 0.4 * s, y + 0.4 * s, y + 0.4 * s, y])
    hz = hnear(cx, cy)
    if np.isfinite(hz).any():
        lo, hi = float(np.nanmin(hz)), float(np.nanmax(hz))
        if hi > z: z = hi
        if z - lo > 0.03: box(m, "S_stone", (x, y), 0.86 * s, 0.86 * s, z - lo + 0.25, 0, z0=lo - 0.25)
    box(m, "S_stone", (x, y), 0.7 * s, 0.7 * s, 0.25 * s, 0, z0=z)
    cyl(m, "S_stone", (x, y), 0.13 * s, z + 0.25 * s, z + 1.1 * s, n=8)
    box(m, "S_stone", (x, y), 0.55 * s, 0.55 * s, 0.16 * s, 0, z0=z + 1.1 * s)
    box(m, "S_stone_dark", (x, y), 0.38 * s, 0.38 * s, 0.42 * s, 0, z0=z + 1.26 * s)
    cyl(m, "S_stone", (x, y), 0.5 * s, z + 1.68 * s, z + 2.02 * s, n=6, r1=0.08 * s)
    blob(m, "S_stone", (x, y, z + 2.1 * s), 0.1 * s, 0.1 * s, 0.12 * s, sub=0)

def komainu(m, x, y, z, face):
    box(m, "S_stone", (x, y), 0.9, 0.9, 1.0, 0, z0=z)
    blob(m, "S_stone_dark", (x, y, z + 1.4), 0.32, 0.45, 0.42, sub=1, seed=int(x * 10))
    blob(m, "S_stone_dark", (x, y - 0.25 * face, z + 1.85), 0.26, 0.26, 0.26, sub=1, seed=int(x * 10) + 1)

SZ = {k: v for k, v in [(t[0], t[5]) for t in shrine.TERR]}
# 자갈 마당(玉砂利)·참도 포석
for name, x0, x1, y0, y1, h in shrine.TERR:
    sh.quad("S_gravel", (x0 + 1.5, y0 + 0.8, h + 0.03), (x1 - 1.5, y0 + 0.8, h + 0.03), (x1 - 1.5, y1 - 0.6, h + 0.03), (x0 + 1.5, y1 - 0.6, h + 0.03))
for ya, yb in ((187.4, 192.5), (192.5, 205.0)):
    za = float(hnear(np.array([113.0]), np.array([ya]))[0]); zb = float(hnear(np.array([113.0]), np.array([yb]))[0])
    sh.quad("S_pave", (111.6, ya, za + 0.06), (114.4, ya, za + 0.06), (114.4, yb, max(zb, 31.0) + 0.06), (111.6, yb, max(za, 31.0 if ya > 192 else za) + 0.06))
# 上の段 석축 + 가운데 돌계단
for x0, x1, yw, zlo, zhi in shrine.STONE_WALL:
    for s, (xa, xb) in enumerate(((x0, 111.6), (114.4, x1))):
        p = [(xa, yw - 0.6, zlo - 0.3), (xb, yw - 0.6, zlo - 0.3), (xb, yw + 0.5, zhi), (xa, yw + 0.5, zhi)]
        sh.quad("S_ishigaki", *p)
        sh.quad("S_stone", (xa, yw + 0.5, zhi), (xb, yw + 0.5, zhi), (xb, yw + 0.9, zhi + 0.05), (xa, yw + 0.9, zhi + 0.05))
    n = 20
    for i in range(n):
        t0 = i / n
        box(sh, "S_stone", (113.0, yw - 0.9 + 1.6 * t0 + 0.06), 2.8, 0.22, zlo + (zhi - zlo) * (i + 1) / n - (zlo - 0.3), 0, z0=zlo - 0.3)
    for s in (-1, 1):
        beam(sh, "S_stone_dark", (113 + s * 1.5, yw - 1.1, zlo + 0.6), (113 + s * 1.5, yw + 0.8, zhi + 0.6), 0.25, 0.3)
# 건물
for kind, x, y, w, d, z in shrine.BLD:
    if kind == "haiden":
        zf = raised_hall(sh, (x, y), w, d, z, 0.9, 3.4, "S_copper", 3.2, hip=True, ov=1.6)
        # 向拝(앞 차양) + 계단 + 방울·줄
        gable_roof(sh, "S_copper", (x, y - d / 2 - 1.3), math.pi / 2, 2.6, 4.0, zf + 3.0, 0.9, ov=0.4, ovx=0.2)
        for s in (-1, 1): cyl(sh, "S_wood", (x + s * 1.9, y - d / 2 - 2.4), 0.13, z, zf + 3.0, n=6)
        for i in range(5): box(sh, "S_wood_old", (x, y - d / 2 - 0.3 - 0.3 * i), 3.6, 0.32, zf - (zf - z) * i / 5 - z, 0, z0=z)
        box(sh, "S_wood_old", (x, y - d / 2 - 0.4), 2.2, 0.7, 0.8, 0, z0=z)   # 賽銭箱
        cyl(sh, "S_gold", (x, y - d / 2 - 0.6), 0.18, zf + 2.3, zf + 2.6, n=8)
        beam(sh, "S_rope", (x - 1.6, y - d / 2 - 0.3, zf + 2.9), (x + 1.6, y - d / 2 - 0.3, zf + 2.9), 0.18)      # 注連縄
    elif kind == "honden":
        zf = raised_hall(sh, (x, y), w, d, z, 1.3, 2.6, "S_copper", 2.4, ov=1.1)
        for i in range(8):                                    # 千木·鰹木 대신 용마루 위 鰹木 몇 개
            box(sh, "S_gold" if i % 2 else "S_black", (x - 1.8 + i * 0.5, y), 0.22, 0.4, 0.25, 0, z0=zf + 2.6 + 0.35 + 2.4 + 0.25)
        for (xa, ya), (xb, yb) in (((x - 4.5, y - 4), (x + 4.5, y - 4)), ((x + 4.5, y - 4), (x + 4.5, y + 3.5)), ((x + 4.5, y + 3.5), (x - 4.5, y + 3.5)), ((x - 4.5, y + 3.5), (x - 4.5, y - 4))):
            beam(sh, "S_shu", (xa, ya, z + 1.2), (xb, yb, z + 1.2), 0.12, 0.14)          # 玉垣(주홍 낮은 울)
            beam(sh, "S_shu", (xa, ya, z + 0.5), (xb, yb, z + 0.5), 0.1, 0.1)
            for t in np.linspace(0, 1, int(math.hypot(xb - xa, yb - ya) / 0.9) + 1):
                box(sh, "S_shu", (xa + (xb - xa) * t, ya + (yb - ya) * t), 0.12, 0.12, 1.35, 0, z0=z)
    elif kind == "chozuya":
        for sx in (-1, 1):
            for sy in (-1, 1): cyl(sh, "S_wood", (x + sx * w / 2, y + sy * d / 2), 0.11, z, z + 2.6, n=6)
        gable_roof(sh, "S_copper", (x, y), 0.0, w, d, z + 2.6, 1.0, ov=0.6, ovx=0.5)
        box(sh, "S_stone", (x, y), 1.8, 0.8, 0.75, 0, z0=z); box(sh, "BG_river", (x, y), 1.5, 0.55, 0.02, 0, z0=z + 0.74)
    elif kind == "shamusho":
        box(sh, "S_stone", (x, y), w + 0.4, d + 0.4, 0.45, 0, z0=z - 0.1)
        box(sh, "S_white", (x, y), w, d, 2.8, 0, z0=z + 0.35)
        box(sh, "S_wood_old", (x, y - d / 2 - 0.02), w, 0.05, 1.0, 0, z0=z + 0.35)
        box(sh, "BG_win", (x - 1.2, y - d / 2 - 0.04), 3.0, 0.04, 1.2, 0, z0=z + 1.0)   # 授与所 창구
        gable_roof(sh, "S_kawara", (x, y), 0.0, w, d, z + 3.15, 1.4, ov=0.9, ovx=0.6)
    elif kind == "kagura":
        raised_hall(sh, (x, y), w, d, z, 1.0, 2.6, "S_copper", 1.6, ov=0.9, open_front=True)
    elif kind == "massha":
        box(sh, "S_stone", (x, y), w + 0.4, d + 0.4, 0.5, 0, z0=z)
        box(sh, "S_wood", (x, y), w * 0.6, d * 0.6, 0.8, 0, z0=z + 0.5)
        gable_roof(sh, "S_copper", (x, y), 0.0, w * 0.6, d * 0.6, z + 1.3, 0.45, ov=0.3, ovx=0.25)
        torii(sh, x, y - d / 2 - 1.0, z, 1.0, 1.6, "ni")
for (x, y, z, span, h, kind) in shrine.TORII:
    torii(sh, x, y, z, span, h, kind)
for (x, y) in shrine.LANTERN:
    lantern(sh, x, y, float(np.nanmax([31.0 if y > 192.5 else hnear(np.array([x]), np.array([y]))[0]])))
for (x, y), f in zip(shrine.KOMAINU, (1, 1)):
    komainu(sh, x, y, 31.0, f)
# 참도 양옆 돌계단 석등(돌계단 위 쪽 몇 쌍)
for yy in (172.0, 177.0, 182.0):
    for s in (-1, 1):
        zz = float(hnear(np.array([113 + s * 2.6]), np.array([yy]))[0])
        if not np.isnan(zz): lantern(sh, 113 + s * 2.6, yy, zz, 0.75)
# 御神木 금줄·울
gx, gy = shrine.GOSHINBOKU
for i in range(12):
    a0, a1 = 2 * math.pi * i / 12, 2 * math.pi * (i + 1) / 12
    beam(sh, "S_rope", (gx + 1.25 * math.cos(a0), gy + 1.25 * math.sin(a0), 33.0), (gx + 1.25 * math.cos(a1), gy + 1.25 * math.sin(a1), 33.0), 0.14)
    box(sh, "S_paper", (gx + 1.32 * math.cos(a0), gy + 1.32 * math.sin(a0)), 0.12, 0.12, 0.45, a0, z0=32.4)     # 紙垂
    beam(sh, "S_stone", (gx + 2.4 * math.cos(a0), gy + 2.4 * math.sin(a0), 31.5), (gx + 2.4 * math.cos(a1), gy + 2.4 * math.sin(a1), 31.5), 0.12)
    box(sh, "S_stone", (gx + 2.4 * math.cos(a0), gy + 2.4 * math.sin(a0)), 0.18, 0.18, 0.6, 0, z0=31.0)
write_glb(os.path.join(OUT, "SM_Shrine.glb"), sh, CC)


# ------------------------------------------------------------------ 4. 랜드마크
lm = Mesh()
LANDMARKS = []
def lattice_tower(m, mat, x, y, z, h, base, top, levels, arms=None, white_top=False):
    """4다리 철골 탑(火の見櫓·철탑). base/top = 다리 간격."""
    zs = np.linspace(z, z + h, levels + 1)
    ws = np.interp(zs, [z, z + h], [base, top])
    C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for k in range(levels):
        mm = mat if not (white_top and k % 2) else "LM_steel_white"
        for i in range(4):
            a, b = C[i], C[(i + 1) % 4]
            p0 = (x + a[0] * ws[k] / 2, y + a[1] * ws[k] / 2, zs[k]); p1 = (x + a[0] * ws[k + 1] / 2, y + a[1] * ws[k + 1] / 2, zs[k + 1])
            q0 = (x + b[0] * ws[k] / 2, y + b[1] * ws[k] / 2, zs[k]); q1 = (x + b[0] * ws[k + 1] / 2, y + b[1] * ws[k + 1] / 2, zs[k + 1])
            beam(m, mm, p0, p1, 0.12 + 0.06 * (h > 30)); beam(m, mm, p0, q1, 0.06 + 0.04 * (h > 30)); beam(m, mm, q0, p1, 0.06 + 0.04 * (h > 30))
            beam(m, mm, p1, q1, 0.07 + 0.04 * (h > 30))
    return zs, ws

# 火の見櫓: 마을 가운데 비탈(L12·L6 사이 빈 마당) — 학교·신사 어디서나 보이는 키 13 m
def pick_spot(region, need=3.2, prefer=None):
    best = None
    for f in D["fills"]:
        x0, y0, x1, y1 = f["rect"]
        if f["kind"] not in ("yard", "terrace"): continue
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        if not (region[0] < cx < region[2] and region[1] < cy < region[3]): continue
        if min(x1 - x0, y1 - y0) < need * 0.6: continue
        pc = path_clear(cx, cy)
        if pc < 0.6 or not bld_clear(cx, cy, need / 2 + 0.2): continue
        score = (x1 - x0) * (y1 - y0) - (abs(cx - prefer[0]) + abs(cy - prefer[1])) * 0.3 if prefer else (x1 - x0) * (y1 - y0)
        if best is None or score > best[0]: best = (score, cx, cy, f["z"])
    return best
sp = pick_spot((150, 100, 190, 130), prefer=(168, 112))
if sp:
    _, fx, fy, fz = sp
    fz = float(hnear(np.array([fx]), np.array([fy]))[0])
    zs, ws = lattice_tower(lm, "LM_steel_red", fx, fy, fz, 11.0, 2.2, 0.9, 6)
    box(lm, "LM_steel", (fx, fy), 2.0, 2.0, 0.1, 0, z0=fz + 10.2)                        # 망대 발판
    for s in (-1, 1):
        beam(lm, "LM_steel_red", (fx - 1, fy + s, fz + 11.1), (fx + 1, fy + s, fz + 11.1), 0.05)
        beam(lm, "LM_steel_red", (fx + s, fy - 1, fz + 11.1), (fx + s, fy + 1, fz + 11.1), 0.05)
    for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        beam(lm, "LM_steel_red", (fx + a_ * 0.9, fy + b_ * 0.9, fz + 10.3), (fx + a_ * 0.9, fy + b_ * 0.9, fz + 12.4), 0.06)
    cyl(lm, "LM_roof", (fx, fy), 1.45, fz + 12.4, fz + 13.6, n=6, r1=0.05)                 # 고깔 지붕
    cyl(lm, "LM_steel", (fx, fy), 0.04, fz + 13.6, fz + 14.6, n=4)
    cyl(lm, "LM_bell", (fx, fy), 0.28, fz + 11.4, fz + 12.0, n=8, r1=0.18)                 # 半鐘
    for k in range(14): beam(lm, "LM_steel", (fx + 1.15, fy - 0.2, fz + k * 0.75), (fx + 1.15, fy + 0.2, fz + k * 0.75), 0.03)   # 사다리
    beam(lm, "LM_steel", (fx + 1.15, fy - 0.2, fz), (fx + 0.5, fy - 0.2, fz + 10.2), 0.04); beam(lm, "LM_steel", (fx + 1.15, fy + 0.2, fz), (fx + 0.5, fy + 0.2, fz + 10.2), 0.04)
    box(lm, "BG_wall_e", (fx - 2.6, fy), 2.4, 3.2, 2.4, 0, z0=fz)                            # 消防団 창고(작은 상자)
    LANDMARKS.append(dict(id="hinomi", what="火の見櫓(半鐘·고깔 지붕) + 消防団 창고", at=[round(fx, 2), round(fy, 2), round(fz, 2)], h=14.6))
# 給水塔: 동쪽 언덕 위(범위 밖) — 철도 터널 위 하늘선에 걸리는 둥근 물탱크
wx, wy = 300.0, 178.0
wz = float(farz(np.array([wx]), np.array([wy]))[0])
for a in range(6):
    ang = 2 * math.pi * a / 6
    beam(lm, "LM_concrete", (wx + 3.2 * math.cos(ang), wy + 3.2 * math.sin(ang), wz - 1), (wx + 2.6 * math.cos(ang), wy + 2.6 * math.sin(ang), wz + 12), 0.5)
cyl(lm, "LM_concrete", (wx, wy), 1.0, wz, wz + 12.5, n=8)
cyl(lm, "LM_concrete", (wx, wy), 3.8, wz + 12, wz + 18.5, n=16)
cyl(lm, "LM_concrete", (wx, wy), 3.8, wz + 18.5, wz + 20.0, n=16, r1=1.0)
LANDMARKS.append(dict(id="kyusui", what="給水塔(동쪽 언덕, 범위 밖 하늘선)", at=[wx, wy, round(wz, 2)], h=20))
# 송전 철탑: 북쪽 능선을 넘어가는 선(3기) — 하늘선의 일본 산골 표지
TOWERS = [(-140.0, 300.0), (120.0, 395.0), (400.0, 360.0), (640.0, 430.0)]
tops = []
for i, (tx, ty) in enumerate(TOWERS):
    tz = float(farz(np.array([tx]), np.array([ty]))[0]) - 2
    h = 46.0
    lattice_tower(lm, "LM_steel_red" if i % 2 == 0 else "LM_steel_white", tx, ty, tz, h, 9.0, 2.2, 7, white_top=True)
    for k, (zz, L) in enumerate(((tz + h * 0.72, 7.0), (tz + h * 0.86, 6.0))):
        beam(lm, "LM_steel_white", (tx - L, ty, zz), (tx + L, ty, zz), 0.4, 0.5)
    tops.append((tx, ty, tz, h))
    LANDMARKS.append(dict(id="tower%d" % i, what="송전 철탑 46 m(紅白)", at=[tx, ty, round(tz, 2)], h=h))
for (ax, ay, az, ah), (bx, by, bz, bh) in zip(tops, tops[1:]):
    for zz, L in ((0.72, 7.0), (0.86, 6.0)):
        for s in (-1, 1):
            pa = np.array([ax + s * L, ay, az + ah * zz]); pb = np.array([bx + s * L, by, bz + bh * zz])
            n = 12
            for k in range(n):
                t0, t1 = k / n, (k + 1) / n
                sag0 = 4 * 8.0 * t0 * (1 - t0); sag1 = 4 * 8.0 * t1 * (1 - t1)
                beam(lm, "LM_wire", pa + (pb - pa) * t0 - [0, 0, sag0], pa + (pb - pa) * t1 - [0, 0, sag1], 0.12)
write_glb(os.path.join(OUT, "SM_Landmarks.glb"), lm, CC)


# ------------------------------------------------------------------ 5. 나무 자리
# 5a. 鎮守の森: 경내 둘레·뒷산(삼나무·녹나무·참나무류 섞음), 단 안·길·도리이 시선은 비움
add_tree("goshinboku", shrine.GOSHINBOKU[0], shrine.GOSHINBOKU[1], h=27.0, zone="play", tag="御神木")
r = np.random.default_rng(77)
for gx_ in np.arange(70, 160, 5.5):
    for gy_ in np.arange(186, 300, 5.5):
        x, y = gx_ + r.uniform(-2, 2), gy_ + r.uniform(-2, 2)
        if math.hypot(x - 113, (y - 250) * 0.9) > 62: continue
        if shrine_flat(x, y, 1.5) or abs(x - 113) < 3.2 and y < 214: continue
        if math.hypot(x - shrine.GOSHINBOKU[0], y - shrine.GOSHINBOKU[1]) < 8: continue
        if y < 198 and r.uniform() < 0.55: continue                       # 경내 앞(남쪽)은 성기게 → 도리이·拝殿이 보임
        ins = BPATH.contains_point((x, y))
        if ins and (path_clear(x, y) < 1.2 or not bld_clear(x, y, 2.5)): continue
        k = str(r.choice(["sugi", "sugi", "sugi", "hinoki", "kusu", "kusu", "kusu", "zouki"]))
        hh = None
        if k == "sugi": hh = float(r.uniform(24, 34))
        if k == "kusu": hh = float(r.uniform(15, 22))
        add_tree(k, x, y, h=hh, zone="play" if ins else "bg", tag="chinju")
# 5a'. 경내 法面(깎은 비탈)·뒷언덕: 맨땅이 안 보이게 관목(조릿대·아오키)·작은 나무를 촘촘히 — 단 가장자리 1 m 는 비움
for gx_ in np.arange(84, 144, 3.0):
    for gy_ in np.arange(196, 246, 3.0):
        x, y = gx_ + r.uniform(-1.2, 1.2), gy_ + r.uniform(-1.2, 1.2)
        d = min(shrine._rect_d(np.array([x]), np.array([y]), *t[1:5])[0] for t in shrine.TERR)
        if d < 1.0 or d > 16: continue
        if math.hypot(x - shrine.GOSHINBOKU[0], y - shrine.GOSHINBOKU[1]) < 5: continue
        if not BPATH.contains_point((x, y)) or path_clear(x, y) < 0.8 or not bld_clear(x, y, 1.5): continue
        add_tree("shrub" if r.uniform() < 0.7 else str(r.choice(["zouki", "hinoki", "momiji"])), x, y, zone="play", tag="norimen")
# 5b. 북쪽 뒷산(범위 밖, 경계~150 m): 조림 삼나무 띠 + 잡목, 마을 쪽 가장자리는 대숲
for gx_ in np.arange(-10, 340, 7.0):
    for gy_ in np.arange(150, 320, 7.0):
        x, y = gx_ + r.uniform(-2.5, 2.5), gy_ + r.uniform(-2.5, 2.5)
        bd = bdist(np.array([x]), np.array([y]))[0]
        if bd < 4 or bd > 130: continue
        z = float(farz_nat(np.array([x]), np.array([y]))[0])
        if z < 24: continue                                               # 배경 집 띠는 5d 에서
        if math.hypot(x - 113, (y - 250) * 0.9) <= 62: continue
        if not bld_clear(x, y, 2.0): continue
        pz = hsh("plant", int((x + 0.4 * y) // 45), int((y - 0.3 * x) // 35))
        k = "sugi" if pz < 0.45 else ("bamboo" if (z < 34 and pz > 0.85) else r.choice(["zouki", "zouki", "kusu", "keyaki", "hinoki"]))
        add_tree(str(k), x, y, zone="bg", tag="urayama")
# 5c. 남쪽 학교 뒤 구릉·동서 골짜기 끝 숲 가장자리(듬성)
for gx_ in np.arange(-10, 340, 9.0):
    for gy_ in np.arange(-40, 40, 9.0):
        x, y = gx_ + r.uniform(-3, 3), gy_ + r.uniform(-3, 3)
        bd = bdist(np.array([x]), np.array([y]))[0]
        if bd < 6 or bd > 120 or not bld_clear(x, y, 2.0): continue
        if y > 12 and 140 < x < 310: continue                              # 학교 운동장 쪽
        add_tree(r.choice(["zouki", "zouki", "keyaki", "sugi", "kusu"]), x, y, zone="bg", tag="minami")
# 5d. 배경 마을(겉껍데기 집 사이) 뜰 나무·밭 가 나무
for gx_ in np.arange(-120, 470, 6.0):
    for gy_ in np.arange(-10, 200, 6.0):
        x, y = gx_ + r.uniform(-2.5, 2.5), gy_ + r.uniform(-2.5, 2.5)
        bd = bdist(np.array([x]), np.array([y]))[0]
        if bd < 4 or r.uniform() > 0.45: continue
        if not len(HC) or np.hypot(HC[:, 0] - x, HC[:, 1] - y).min() > 14: continue   # 집 둘레 뜰만
        if abs(y - geo.yc(x)) < 5: k = "yanagi" if r.uniform() < 0.5 else "bamboo"
        elif not bld_clear(x, y, 1.6): continue
        else: k = r.choice(["kaki", "kaki", "ume", "matsu", "zouki", "sakura", "momiji", "shrub", "shrub", "bamboo"])
        add_tree(k, x, y, zone="bg", tag="bgvillage")
# 5e. 범위 안 마을 나무: 뜰(yard)·단(terrace)·돌계단 녹지(sando_green)·개울 둑·철도 비탈. 길·집에서 띄움.
used = []
def far_from_used(x, y, d):
    return all(math.hypot(x - a, y - b) >= d for a, b in used)
for f in D["fills"]:
    x0, y0, x1, y1 = f["rect"]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    area = (x1 - x0) * (y1 - y0)
    rr = rng_for("fill", round(cx, 1), round(cy, 1))
    kind = f["kind"]
    if not BPATH.contains_point((cx, cy)) or shrine_flat(cx, cy, 2.0): continue
    if kind == "sando_green":
        cand = ["sakura"]; p = 0.9; need, gap = 1.2, 5.0
    elif kind == "riverbank":
        cand = ["yanagi", "sakura", "shrub", "bamboo", "zouki"]; p = 0.55; need, gap = 0.9, 4.5
    elif kind == "rail_slope":
        cand = ["bamboo", "shrub", "zouki", "shrub", "bamboo"]; p = 0.7; need, gap = 0.8, 3.5
    elif kind == "terrace":
        cand = ["shrub", "kaki", "ume", "momiji", "matsu", "zouki"]; p = 0.5; need, gap = 1.1, 3.5
    else:
        cand = ["kaki", "ume", "matsu", "momiji", "shrub", "shrub", "zouki", "zouki", "sakura", "keyaki"]; p = 0.7; need, gap = 1.0, 3.5
    if area < 2.0 or rr.uniform() > p: continue
    k = str(rr.choice(cand))
    if k in ("keyaki", "zouki") and area < 12: k = "kaki"
    lo, hi = TREE_KINDS[k][1]
    h = float(rr.uniform(lo, hi))
    if k == "sakura" and kind != "sando_green": h = float(rr.uniform(6, 8.5))
    cr = h * TREE_KINDS[k][2]
    best = None
    for _ in range(6):                                   # 뜰 안에서 길·집과 가장 먼 자리
        x, y = cx + rr.uniform(-0.4, 0.4) * (x1 - x0), cy + rr.uniform(-0.4, 0.4) * (y1 - y0)
        pc = path_clear(x, y)
        if pc < need or not far_from_used(x, y, gap): continue
        if not bld_clear(x, y, max(need, 0.55 * cr)):
            if k in ("shrub",) or not bld_clear(x, y, need): continue
            k, h = "shrub", float(rr.uniform(1.2, 2.4)); cr = h * 0.6     # 집에 바짝 붙은 뜰은 생울타리·관목으로
        if best is None or pc > best[0]: best = (pc, x, y, k, h)
    if best is None: continue
    _, x, y, k, h = best
    used.append((x, y)); add_tree(k, x, y, h=h, zone="play", tag=kind)

# 길 막음 금지(AGENTS.md 9절): 범위 안 나무가 걷는 길 통로(폭/2−25 cm, 바닥+12 cm~+1.95 m)에 줄기·가지를 내밀면
# 3 m 안에서 길과 집을 피하는 가장 가까운 자리로 옮기고, 없으면 키를 줄여 보고(관목), 그래도 걸리면 뺌.
sys.path.insert(0, os.path.join(ROOT, "tools/finish"))
import clear_paths as _cp
_COR = _cp.Corridor(json.load(open(WJ, encoding="utf-8")))
sys.path.insert(0, os.path.join(ROOT, "tools/trees"))
import make_trees as _MT                      # 진짜 나무(Trees10) 수관 크기 — 종 후보 중 가장 넓고 낮은 것으로 검사


def _crown_of(kind):
    """마을 나무 종류 → (수관 반지름/키, 수관 밑/키, 줄기 반지름/키) 중 가장 나쁜 값."""
    R, base, tr = 0.0, 1.0, 0.0
    for c in ([kind[3:]] if kind.startswith("sp:") else _MT.KIND_MAP.get(kind, ["shrub"])):
        sp = _MT.SPECIES[c.split(":")[0]]
        if sp.get("bamboo"): r_, b_ = 0.18 + 1.6 / 10, 0.45
        elif sp.get("shrub"): r_, b_ = 0.62, 0.0
        else: r_, b_ = sp["R"], sp["base"]
        R = max(R, r_); base = min(base, b_); tr = max(tr, sp.get("r0", 0.05) / np.mean(sp["H"]))
    return R, base, tr


def _tree_pts(kind, x, y, z, h):
    """줄기 원기둥 + 수관 아래쪽(늘어진 잎 0.5 m 포함) 점들 — 설계 좌표."""
    R, base, tr = _crown_of(kind)
    R = R * h * 1.1; yb = max(0.3, base * h - 0.5)
    cr = _MT.Crown(dict(R=R / h, base=yb / h, crown="dome" if kind != "sakura" else "spread"), h, np.random.default_rng(0)); cr.harm = []
    P = []
    rt = max(0.06, tr * h) * 1.6
    for zz in np.arange(0.1, yb + 0.01, 0.3):
        for a in np.linspace(0, 2 * math.pi, 8, endpoint=False): P.append((x + math.cos(a) * rt, y + math.sin(a) * rt, z + zz))
    for u in np.linspace(0, 0.5, 7):
        rr = float(cr.env(u)) * R
        for f in (0.35, 0.7, 1.0):
            for a in np.linspace(0, 2 * math.pi, 20, endpoint=False):
                P.append((x + math.cos(a) * rr * f, y + math.sin(a) * rr * f, z + yb + u * (h - yb)))
    return np.array(P)


def _tree_hits(kind, x, y, z, h, seed=0):
    return bool((_COR.hit(_tree_pts(kind, x, y, z, h)) != None).any()) or _house_hits(kind, x, y, z, h)


# 집 덩어리(바닥 다각형 + 처마 0.45 m, 기초 밑 ~ 용마루): 나무 줄기·큰 가지가 뚫으면 안 됨(잎 끝이 지붕에 닿는 건 괜찮음)
def _grow(P, d):
    c = P.mean(0); return c + (P - c) * (1 + d / max(1e-3, float(np.linalg.norm(P - c, axis=1).min())))
HOUSE_VOL = []
for b in D["buildings"]:
    if not b.get("play"): continue            # play:false 는 make_meshes 가 안 지음(CUT_MARGIN) — 범위 밖은 아래 배경 집으로
    P = np.asarray(b["poly"], float); w_ = min(np.ptp(P[:, 0]), np.ptp(P[:, 1]))
    top = float(b.get("top", b.get("z0", 0) + 2.8 * b.get("floors", 1)))
    HOUSE_VOL.append((MPath(_grow(P, 0.45)), float(b.get("z0", 0)) - 1.0, top + min(3.5, 0.3 * w_)))
for (cx, cy, u, w, d, z0, *_r) in BG_HOUSES:
    HOUSE_VOL.append((MPath(_poly(cx, cy, u, w + 0.9, d + 0.9)), z0 - 1.0, z0 + 5.6 + min(3.5, 0.3 * min(w, d))))
HV_BB = np.array([[*hp.vertices.min(0), *hp.vertices.max(0)] for hp, _a, _b in HOUSE_VOL])


def _solid_pts(kind, x, y, z, h):
    """줄기 + 큰 가지 자리(수관 안쪽 55 %) 점들 — 잎 끝은 뺌."""
    R, base, tr = _crown_of(kind)
    R = R * h; yb = max(0.3, base * h)
    cr = _MT.Crown(dict(R=R / h, base=yb / h, crown="dome"), h, np.random.default_rng(0)); cr.harm = []
    rt = max(0.05, tr * h)
    P = [(x + math.cos(a) * rt, y + math.sin(a) * rt, z + zz) for zz in np.arange(0.2, yb + 0.01, 0.4) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)]
    for u in np.linspace(0.05, 0.8, 6):
        rr = float(cr.env(u)) * R * 0.55
        for a in np.linspace(0, 2 * math.pi, 12, endpoint=False):
            P.append((x + math.cos(a) * rr, y + math.sin(a) * rr, z + yb + u * (h - yb)))
    return np.array(P)


def _house_hits(kind, x, y, z, h):
    if kind == "shrub": h = min(h, 2.5)
    P = _solid_pts(kind, x, y, z, h)
    m = (HV_BB[:, 0] < P[:, 0].max()) & (HV_BB[:, 2] > P[:, 0].min()) & (HV_BB[:, 1] < P[:, 1].max()) & (HV_BB[:, 3] > P[:, 1].min())
    for i in np.nonzero(m)[0]:
        hp, zlo, zhi = HOUSE_VOL[i]
        q = P[(P[:, 2] > zlo) & (P[:, 2] < zhi)]
        if len(q) and hp.contains_points(q[:, :2]).any(): return True
    return False


_bgh = [t for t in TREES if t["zone"] == "bg" and _house_hits(t["kind"], t["x"], t["y"], t["z"], t["h"])]   # 배경 나무가 집을 뚫으면 그냥 뺌
for t in _bgh: TREES.remove(t)
print("[scenery] 집을 뚫어 뺀 배경 나무", len(_bgh))
_HB = [t["id"] for t in TREES if t["zone"] == "play" and t["tag"] != "御神木" and _house_hits(t["kind"], t["x"], t["y"], t["z"], t["h"])]
print("[scenery] 집을 뚫는 나무(고치기 전)", len(_HB), _HB[:10])


TREE_MOVES = []
for t in list(TREES):
    if t["zone"] != "play" or t["tag"] == "御神木": continue
    seed = zlib.crc32(t["id"].encode())
    if not _tree_hits(t["kind"], t["x"], t["y"], t["z"], t["h"], seed): continue
    best = None
    for rad in np.arange(0.4, 4.51, 0.3):
        for k in range(16):
            a = 2 * math.pi * k / 16
            nx, ny = t["x"] + rad * math.cos(a), t["y"] + rad * math.sin(a)
            if not bld_clear(nx, ny, 0.6): continue
            nz = float(farz(np.array([nx]), np.array([ny]))[0])
            if not _tree_hits(t["kind"], nx, ny, nz, t["h"], seed): best = (nx, ny, nz); break
        if best: break
    if best is None and t["kind"] != "shrub":
        h2 = min(t["h"], 2.2)
        if not _tree_hits("shrub", t["x"], t["y"], t["z"], h2, seed): t.update(kind="shrub", h=h2); TREE_MOVES.append((t["id"], "관목으로")); continue
    if best is None: TREES.remove(t); TREE_MOVES.append((t["id"], "뺌")); continue
    TREE_MOVES.append((t["id"], "%.1f m" % math.hypot(best[0] - t["x"], best[1] - t["y"])))
    t.update(x=round(best[0], 2), y=round(best[1], 2), z=round(best[2], 2))
print("[scenery] 길 통로·집에 걸린 나무", len(TREE_MOVES), TREE_MOVES[:12])
_HB = [t["id"] for t in TREES if t["zone"] == "play" and t["tag"] != "御神木" and _house_hits(t["kind"], t["x"], t["y"], t["z"], t["h"])]
print("[scenery] 집을 뚫는 나무(고친 뒤)", len(_HB), _HB)
# 이유물 큰 나무(features) 줄기 바로 옆에 뿌려진 플레이 나무는 뺌 — 두 줄기가 한 수관 속에 겹쳐 보이던 것(F_SB_kusu 0.7 m 옆 소나무 등)
_FT = [(f["at"][0], f["at"][1], float(f.get("h", 11.0 if f["type"] == "big_tree" else 5.5)) * (1.4 if "kusu" in f["id"].lower() else 1.0))
       for f in D.get("features", []) if f["type"] in ("big_tree", "kaki")]
_crowd = []
for t in list(TREES):
    if t["zone"] != "play" or t["tag"] == "御神木": continue
    for fx, fy, fh in _FT:
        d = math.hypot(t["x"] - fx, t["y"] - fy)
        if d < (1.2 if t["kind"] == "shrub" else max(1.5, 0.25 * (fh + t["h"]))):
            TREES.remove(t); _crowd.append(t["id"]); break
print("[scenery] 이유물 나무 옆이라 뺀 나무", _crowd)
# 이유물 큰 나무(features: 길이 돌아가는 까닭, 옮기면 안 됨) — 수관이 길 눈높이로 내려오면 키를 키워 수관 밑을 올림(枝打ち한 듯), 1.45 배까지
FEATURE_TREES = []
_FT_BAD = []
# 이유물 나무 자리 고침(검수 스레드와 정함, 2026-12-11) — world 의 F 번호는 가지마다 달라 원래 좌표로 찾음(1 m 안)
FEATURE_MOVE = [((230.07, 136.43), (231.5, 141.5))]      # L17 35° 꺾임 큰 나무: 길보다 2 m 낮던 자리 → 꺾임 바깥 둔덕(+18.4)
for f in D.get("features", []):
    if f["type"] not in ("big_tree", "kaki"): continue
    k = "old_kusu" if "kusu" in f["id"].lower() else f["type"]
    x, y, z = f["at"]; moved = None
    for (ox, oy), (nx, ny) in FEATURE_MOVE:
        if math.hypot(x - ox, y - oy) < 1.0:
            x, y = nx, ny; z = float(farz(np.array([x]), np.array([y]))[0]); moved = [round(x * 100, 1), round(-y * 100, 1), round(z * 100, 1)]
    h0 = float(f.get("h", 11.0 if f["type"] == "big_tree" else 5.5))
    # 종 후보를 좁은 수관부터: 길 통로에 걸리면 키를 올리고(1.45 배까지), 집을 뚫으면 다음 종 — 다 안 되면 가장 좁은 종으로 두고 알림
    cands = list(dict.fromkeys(c.split(":")[0] for c in _MT.KIND_MAP.get(k, [k])))
    rot = zlib.crc32(f["id"].encode()) % len(cands); cands = cands[rot:] + cands[:rot]          # 이유물마다 다른 종부터(여러 종 섞이게)
    pick = None
    for c in cands:
        h = h0
        while h < h0 * 1.45 and _tree_hits("sp:" + c, x, y, z, h): h += h0 * 0.05
        if not _tree_hits("sp:" + c, x, y, z, h): pick = (c, h); break
    if pick is None:
        c = min(cands, key=lambda c: _MT.SPECIES[c]["R"])
        pick = (c, h0 * 1.45 if _tree_hits("sp:" + c, x, y, z, h0) else h0); _FT_BAD.append(f["id"])
    FEATURE_TREES.append(dict(id=f["id"], h_cm=round(pick[1] * 100), lifted=round(pick[1] / h0, 2), sp=pick[0] if len(cands) > 1 else None, at_cm=moved))
print("[scenery] 이유물 나무(종·키·옮김)", [(t["id"], t["sp"], t["lifted"], t["at_cm"]) for t in FEATURE_TREES if t["lifted"] > 1 or t["sp"] or t["at_cm"]])
print("[scenery] 집·길에 여전히 걸리는 이유물 나무(지도 쪽에서 옮겨야)", _FT_BAD)

# 범위 경계에서 REAL_NEAR m 안 배경 나무는 tools/trees 진짜 나무(Trees10, 가벼운 lod2)로 — 덩어리 옆에서 티 나지 않게. 0 이면 끔.
REAL_NEAR = float(os.environ.get("TREES_REAL_NEAR", "35"))
bgt, pvt = Mesh(), Mesh()
for t in TREES:
    seed = zlib.crc32(t["id"].encode())
    lm_ = None
    if t["tag"] == "chinju": lm_ = {"sugi": "T_sugi_old", "kusu": "T_chinju", "hinoki": "T_sugi_old"}.get(t["kind"])
    if t["zone"] == "bg" and REAL_NEAR and bdist(np.array([t["x"]]), np.array([t["y"]]))[0] <= REAL_NEAR:
        t["zone"] = "bg_near"; continue      # 경계 가까운 배경 나무 = Godot Trees10 가 진짜 나무(lod2)로, 덩어리는 안 그림
    if t["zone"] == "bg":
        far_ = bdist(np.array([t["x"]]), np.array([t["y"]]))[0] > 22 and t["tag"] != "chinju"
        tree(bgt, t["kind"], t["x"], t["y"], t["z"], t["h"], seed, lod=0 if far_ else 1, leafmat=lm_)
    else:
        tree(pvt, t["kind"], t["x"], t["y"], t["z"], t["h"], seed, lod=1, leafmat=lm_)
write_glb(os.path.join(OUT, "SM_BgTrees.glb"), bgt, CC)
write_glb(os.path.join(OUT, "SM_PlayTrees_preview.glb"), pvt, CC)

import collections
cnt = collections.Counter((t["zone"], t["kind"]) for t in TREES)
print("trees", len(TREES), dict(cnt))
json.dump(dict(
    _="make_scenery.py 결과. 좌표 UE cm(X = x*100, Y = -y*100, Z = z*100). zone=play 는 Trees10 진짜 나무(lod0/1), bg_near(경계 35 m 안 배경)는 Trees10 lod2, bg 는 SM_BgTrees 덩어리.",
    trees=[dict(id=t["id"], kind=t["kind"], at_cm=[round(t["x"] * 100, 1), round(-t["y"] * 100, 1), round(t["z"] * 100, 1)], h_cm=round(t["h"] * 100),
                r_cm=round(t["h"] * TREE_KINDS[t["kind"]][2] * 100), zone=t["zone"], tag=t["tag"]) for t in TREES],
    feature_trees=FEATURE_TREES,
    landmarks=[dict(l, at_cm=[round(l["at"][0] * 100, 1), round(-l["at"][1] * 100, 1), round(l["at"][2] * 100, 1)]) for l in LANDMARKS],
    shrine=dict(terraces=[dict(name=t[0], rect=t[1:5], z=t[5]) for t in shrine.TERR], buildings=[dict(kind=b[0], c=b[1:3], size=b[3:5], z=b[5]) for b in shrine.BLD]),
), open(os.path.join(OUT, "scenery.json"), "w"), ensure_ascii=False, indent=0)
print("landmarks", [l["id"] for l in LANDMARKS])
