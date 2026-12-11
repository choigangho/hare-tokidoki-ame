"""world_v10.json 의 일반 집(LOT) → 일본 주택 메시 SM_Houses.glb (부품 조합, 결정적).

    python3 tools/ue/make_houses.py [world.json] [출력 폴더]

한 채 = 집 자리 사각형(poly) + 층수(floors) + 접근 길(access) 로부터:
  기초(콘크리트) → 층마다 벽(2.8 m) → 층 띠 → 지붕(박공·우진각·외쪽·평지붕+난간)
  길 쪽(앞면): 현관문 + 차양(庇), 2층 이상은 절반쯤 베란다 + 큰 창
  창: 알루미늄 틀 + 유리, 옛 집은 덧문 집(戸袋). 옆면 일부에 실외기.
같은 id → 같은 모양(id 해시로 씨앗). 재질 이름(H_*)은 ue_dress.py 가 Fab 재질로 바꿈.
좌표: 집 로컬 (u 앞면 따라, v 안쪽, z 위) → 설계 (x, y, z).
"""
import sys, os, json, math, zlib, random
import numpy as np

H = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(H))
sys.path.insert(0, H)
from glb import Mesh, write_glb, hexc

WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "ue/Asagiri/Import")
D = json.load(open(WJ))
PATHS = {p["id"]: np.asarray(p["pts"], float)[:, :2] for p in D["paths"]}
PATH3 = [(np.asarray(p["pts"], float)[:, :3], p["w"]) for p in D["paths"] if p["kind"] not in ("indoor", "tunnel", "ustair") and len(p["pts"]) > 1]


def _path_hits(q, zlo, zhi, extra=0.3):
    """설계 점 q 가 걷는 길 통로(폭/2 + extra) 안이고 그 길 높이가 zlo~zhi 사이면 True(베란다·실외기가 길로 튀어나오는지)."""
    for A, w in PATH3:
        d = A[1:, :2] - A[:-1, :2]; L2 = np.maximum((d * d).sum(1), 1e-9)
        t = np.clip(((q[:2] - A[:-1, :2]) * d).sum(1) / L2, 0, 1)
        P = A[:-1] + (A[1:] - A[:-1]) * t[:, None]
        k = np.hypot(*(P[:, :2] - q[:2]).T)
        j = int(np.argmin(k))
        if k[j] < w / 2 + extra and zlo < P[j, 2] < zhi: return True
    return False
ALLPTS = np.concatenate(list(PATHS.values()))
APPR = {a["bld"]: a for a in D.get("approaches", []) if a.get("door")}      # 조성 단계가 정한 현관 자리(TERRAIN_FIT 0-4)

FLOOR_H = 2.8          # 층 높이
BASE_H = 0.45          # 기초 위 1층 바닥
EAVE = 0.6             # 처마 내밀기(일본 주택은 깊음)
GABLE_OV = 0.4         # 박공 쪽 내밀기
ROOF_T = 0.12          # 지붕 두께
FLASH_MIN = 0.15       # 처마가 이보다 짧아지면 처마 없이 벽에 물막이(雨押え)로 끝냄

# 벽·지붕 재질 칸(ue_dress.py 가 칸마다 다른 Fab 재질을 입힘). 묶음(建売) 단위로 고름.
WALLS_NEW = ["H_wall_siding_a", "H_wall_siding_b", "H_wall_siding_c", "H_wall_siding_d", "H_wall_mortar_a", "H_wall_mortar_b", "H_wall_tile"]
WALLS_OLD = ["H_wall_mortar_a", "H_wall_mortar_b", "H_wall_mortar_c"]           # 옛 집 2층(1층은 나무)
WOOD_OLD = ["H_wall_wood_a", "H_wall_wood_b"]
WALLS_SMALL = ["H_wall_wood_a", "H_wall_wood_b", "H_wall_wood_c", "H_wall_tin"]
# 벽 비율(MATERIAL_PLAN_v10 6절): 고르게 뽑으면 미색·베이지 모르타르가 반을 넘어 창에서 내려다볼 때 다 비슷함
# → 새 집은 흰·옅은 회색 サイディング을 많이, 짙은 회색은 가끔. 옛 집은 4채 중 1채쯤 위아래 다 판자·トタン(짙은 집).
WALLS_NEW_W = {"H_wall_siding_c": 3.5, "H_wall_siding_a": 2.0, "H_wall_siding_b": 1.8, "H_wall_siding_d": 0.8,
               "H_wall_mortar_a": 1.5, "H_wall_tile": 1.0, "H_wall_mortar_b": 0.7}
WALLS_OLD_W = {"H_wall_mortar_a": 2.0, "H_wall_mortar_c": 1.5, "H_wall_mortar_b": 1.0, "H_wall_wood_b": 1.2, "H_wall_wood_c": 0.6, "H_wall_tin": 0.7}


def wchoice(r, table, ban=None):
    """가중치 표에서 하나(ban 은 빼고). r = random.Random."""
    items = [(k, w) for k, w in table.items() if k != ban]
    x = r.random() * sum(w for _, w in items)
    for k, w in items:
        x -= w
        if x <= 0: return k
    return items[-1][0]
ROOFS_NEW = ["H_roof_metal_brown", "H_roof_metal_blue", "H_roof_slate_a", "H_roof_slate_b", "H_roof_kawara_b"]
ROOFS_OLD = ["H_roof_kawara_a", "H_roof_kawara_b"]
ROOFS_SMALL = ["H_roof_tin", "H_roof_metal_brown"]
COLORS = {
    "H_wall_mortar_a": "#d8d2c4", "H_wall_mortar_b": "#c9c0ae", "H_wall_mortar_c": "#bdb7aa",
    "H_wall_siding_a": "#b9bcb8", "H_wall_siding_b": "#cbb99a", "H_wall_siding_c": "#e2ded4", "H_wall_siding_d": "#8e8a80",
    "H_wall_tile": "#b7a58a", "H_wall_wood_a": "#6a5440", "H_wall_wood_b": "#3c342e", "H_wall_wood_c": "#7a4a38", "H_wall_tin": "#7f8486",
    "H_found": "#8f8c86", "H_trim": "#5d5a55", "H_roof_kawara_a": "#4a5058", "H_roof_kawara_b": "#5c5a55", "H_roof_metal_brown": "#6b4a3a",
    "H_roof_metal_blue": "#3f5a6e", "H_roof_slate_a": "#3b3d40", "H_roof_slate_b": "#4d4640", "H_roof_tin": "#7a6a5a", "H_soffit": "#cfc8b8", "H_glass": "#2a3238",
    "H_frame": "#a7a9a8", "H_door": "#5b4636", "H_canopy": "#8a8d8f", "H_shutter": "#7d7b72", "H_rail": "#9da1a3",
    "H_ac": "#e4e2dc", "H_parapet": "#9c9890", "H_gutter": "#b8b4a8", "H_fascia": "#4a4340", "H_grille": "#8c8f90",
    "H_meter": "#c9c6bc", "H_pole": "#c0c3c4", "H_lamp": "#f1ead2", "H_plate": "#d8d2c4",
    "H_sill": "#9a9c9a", "H_pot": "#9a5a3c", "H_plant": "#4f6a34", "H_sash": "#8f918f", "H_glass_frost": "#b9bfbd", "H_ridge": "#3a3b3d", "H_rafter": "#5a4a3c",
    "H_fan": "#2b2d2e", "H_lpg": "#cfccc2", "H_copper": "#8a5a3a", "H_rail_bar": "#7f8386",
}
GUT = {"z0": None, "rng": None}                  # build_house 가 집마다: 선홈통이 내려갈 땅 높이(None = 홈통 없음)·난수
ROOFOPT = {"rafters": False, "kawara": False}   # build_house 가 집마다 정함(옛 집 = 서까래 드러남, 기와 = 용마루 기와)


class Frame:
    """집 로컬 좌표: 원점 = 앞면 시작 모서리, u = 앞면 방향, v = 안쪽(깊이), z = 절대 높이."""
    def __init__(s, o, u, v): s.o, s.u, s.v = np.asarray(o, float), np.asarray(u, float), np.asarray(v, float)
    def P(s, u, v, z): x, y = s.o + u * s.u + v * s.v; return (float(x), float(y), float(z))
    def dirw(s, du, dv, dz):        # 로컬 방향 → 설계 방향
        x, y = du * s.u + dv * s.v; return np.array([x, y, dz])


def quad_out(m, mat, a, b, c, d, out):
    """a b c d 사각형을 out 방향이 앞면이 되게 넣음."""
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: a, b, c, d = d, c, b, a
    m.quad(mat, a, b, c, d)

def tri_out(m, mat, a, b, c, out):
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: b, c = c, b
    m.tri(mat, a, b, c)

def beam(m, mat, A, B, side, w, h, up=(0, 0, 1.0), ends=False):
    """A→B 각재(서까래·용마루): 폭 w(side 방향), 높이 h(up 방향, A·B 가 윗면 가운데). 아래·옆·위 4면(+ 끝)."""
    A = np.asarray(A, float); B = np.asarray(B, float)
    sd = np.asarray(side, float); sd = sd / max(np.linalg.norm(sd), 1e-9) * w / 2
    u = np.asarray(up, float); u = u / max(np.linalg.norm(u), 1e-9) * h
    c = lambda P, ss, uu: tuple(P + sd * ss - u * uu)
    quad_out(m, mat, c(A, -1, 0), c(B, -1, 0), c(B, 1, 0), c(A, 1, 0), u)            # 위
    quad_out(m, mat, c(A, -1, 1), c(B, -1, 1), c(B, 1, 1), c(A, 1, 1), -u)           # 아래
    quad_out(m, mat, c(A, -1, 0), c(B, -1, 0), c(B, -1, 1), c(A, -1, 1), -sd)
    quad_out(m, mat, c(A, 1, 0), c(B, 1, 0), c(B, 1, 1), c(A, 1, 1), sd)
    if ends:
        d = B - A
        quad_out(m, mat, c(A, -1, 0), c(A, 1, 0), c(A, 1, 1), c(A, -1, 1), -d)
        quad_out(m, mat, c(B, -1, 0), c(B, 1, 0), c(B, 1, 1), c(B, -1, 1), d)


def lbox(m, F, mat, u0, u1, v0, v1, z0, z1, faces="all"):
    """로컬 축 정렬 상자. faces 로 안 보이는 면 생략 가능(예: 벽에 붙은 뒷면)."""
    P = F.P
    sides = {
        "-v": ([P(u0, v0, z0), P(u1, v0, z0), P(u1, v0, z1), P(u0, v0, z1)], F.dirw(0, -1, 0)),
        "+v": ([P(u0, v1, z0), P(u1, v1, z0), P(u1, v1, z1), P(u0, v1, z1)], F.dirw(0, 1, 0)),
        "-u": ([P(u0, v0, z0), P(u0, v1, z0), P(u0, v1, z1), P(u0, v0, z1)], F.dirw(-1, 0, 0)),
        "+u": ([P(u1, v0, z0), P(u1, v1, z0), P(u1, v1, z1), P(u1, v0, z1)], F.dirw(1, 0, 0)),
        "+z": ([P(u0, v0, z1), P(u1, v0, z1), P(u1, v1, z1), P(u0, v1, z1)], np.array([0, 0, 1.0])),
        "-z": ([P(u0, v0, z0), P(u1, v0, z0), P(u1, v1, z0), P(u0, v1, z0)], np.array([0, 0, -1.0])),
    }
    for k, (q, out) in sides.items():
        if faces != "all" and k not in faces: continue
        quad_out(m, mat, *q, out)


class Wall:
    """집의 한 벽면: 로컬 프레임 안에서 시작점 (u, v), 방향 t, 길이 L, 바깥 법선 n. 벽 위 좌표 (s, z, 바깥 o)."""
    def __init__(s, F, p0, t, L, n): s.F, s.p0, s.t, s.L, s.n = F, np.asarray(p0, float), np.asarray(t, float), L, np.asarray(n, float)
    def at(s, w, z, o):
        q = s.p0 + w * s.t + o * s.n; return s.F.P(q[0], q[1], z)
    def out(s): return s.F.dirw(s.n[0], s.n[1], 0)
    def panel(s, m, mat, w0, w1, z0, z1, o0, o1, back=False):
        """벽에 붙은 상자: 앞면·옆면·위아래(뒷면은 back=True 일 때만)."""
        A = lambda w, z, o: s.at(w, z, o)
        n_out, t_dir = s.out(), s.F.dirw(s.t[0], s.t[1], 0)
        quad_out(m, mat, A(w0, z0, o1), A(w1, z0, o1), A(w1, z1, o1), A(w0, z1, o1), n_out)
        quad_out(m, mat, A(w0, z0, o0), A(w0, z0, o1), A(w0, z1, o1), A(w0, z1, o0), -t_dir)
        quad_out(m, mat, A(w1, z0, o0), A(w1, z0, o1), A(w1, z1, o1), A(w1, z1, o0), t_dir)
        quad_out(m, mat, A(w0, z1, o0), A(w1, z1, o0), A(w1, z1, o1), A(w0, z1, o1), np.array([0, 0, 1.0]))
        quad_out(m, mat, A(w0, z0, o0), A(w1, z0, o0), A(w1, z0, o1), A(w0, z0, o1), np.array([0, 0, -1.0]))
        if back: quad_out(m, mat, A(w0, z0, o0), A(w1, z0, o0), A(w1, z1, o0), A(w0, z1, o0), -n_out)

    def window(s, m, wc, z_sill, w, h, rng, shutter=False, hood=False, grille=False):
        f, d = 0.05, 0.065
        if hood:      # 霧除け庇: 창 위 작은 차양
            s.panel(m, "H_canopy", wc - w / 2 - 0.15, wc + w / 2 + 0.15, z_sill + h + 0.15, z_sill + h + 0.2, 0.0, 0.35, back=True)
        if grille:    # 面格子: 세로 살 + 가로 띠
            n = max(3, int(w / 0.12))
            for k in range(n + 1):
                x = wc - w / 2 + k * w / n
                s.panel(m, "H_grille", x - 0.012, x + 0.012, z_sill - 0.02, z_sill + h + 0.02, 0.06, 0.085)
            for zz in (z_sill - 0.02, z_sill + h - 0.01):
                s.panel(m, "H_grille", wc - w / 2 - 0.03, wc + w / 2 + 0.03, zz, zz + 0.03, 0.05, 0.09)
        # 유리(작은 창은 반쯤 磨りガラス — 욕실·화장실 창) + 바깥 새시 틀 + 창턱 물끊기(水切り)
        frost = w < 0.9 and rng.random() < 0.6
        s.panel(m, "H_glass_frost" if frost else "H_glass", wc - w / 2, wc + w / 2, z_sill, z_sill + h, 0.0, 0.012)
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z_sill - f, z_sill, 0.0, d)          # 아래
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z_sill + h, z_sill + h + f, 0.0, d)  # 위
        s.panel(m, "H_frame", wc - w / 2 - f, wc - w / 2, z_sill, z_sill + h, 0.0, d)
        s.panel(m, "H_frame", wc + w / 2, wc + w / 2 + f, z_sill, z_sill + h, 0.0, d)
        s.panel(m, "H_sill", wc - w / 2 - f - 0.04, wc + w / 2 + f + 0.04, z_sill - f - 0.025, z_sill - f, 0.0, d + 0.045)
        # 미닫이 두 짝(引き違い): 안짝·바깥짝이 깊이가 달라 가운데서 겹침 — 세로 틀만(위·아래는 바깥 틀이 가림)
        if w >= 0.9:
            for (a, b), (o0, o1) in (((wc - w / 2, wc + 0.02), (0.012, 0.03)), ((wc - 0.02, wc + w / 2), (0.03, 0.048))):
                s.panel(m, "H_sash", a, a + 0.035, z_sill, z_sill + h, o0, o1)
                s.panel(m, "H_sash", b - 0.035, b, z_sill, z_sill + h, o0, o1)
        else:
            s.panel(m, "H_sash", wc - 0.015, wc + 0.015, z_sill, z_sill + h, 0.012, 0.03) if rng.random() < 0.5 else None
        if shutter:   # 덧문 레일 상자(위) + 덧문 집(옆, 戸袋)
            s.panel(m, "H_shutter", wc - w / 2 - f, wc + w / 2 + f, z_sill + h + f, z_sill + h + f + 0.12, 0.0, 0.14)
            side = 1 if rng.random() < 0.5 else -1
            x0 = wc + side * (w / 2 + f)
            if 0.2 < x0 + side * (w * 0.55) < s.L - 0.2:
                a, b = sorted((x0, x0 + side * w * 0.55))
                s.panel(m, "H_shutter", a, b, z_sill - f, z_sill + h + f, 0.0, 0.16)

    def door(s, m, wc, z0, w=0.9, h=2.0, canopy=True, old=False, rng=None):
        """현관(2026-12-10 집 겉 3차): 옛 집 = 알루미늄 미닫이(引き戸) 두 짝 + 젖빛 유리 + 가로살,
        새 집 = 여닫이(開き戸) + 세로 손잡이 + 옆 좁은 젖빛 유리(袖). 차양(庇)은 앞으로 기운 판 + 받침 두 개."""
        f = 0.06
        if old:
            w = max(w, 1.5); h = min(h, 1.95)
            s.panel(m, "H_door", wc - w / 2, wc + w / 2, z0, z0 + h, 0.0, 0.015)                    # 뒤판(어두운 土間)
            for k_, (a, b, o0) in enumerate(((wc - w / 2, wc + 0.02, 0.03), (wc - 0.02, wc + w / 2, 0.06))):
                s.panel(m, "H_glass_frost", a + 0.05, b - 0.05, z0 + 0.35, z0 + h - 0.08, o0 - 0.01, o0)
                for zz0, zz1 in ((z0, z0 + 0.35), (z0 + h - 0.08, z0 + h)):
                    s.panel(m, "H_sash", a, b, zz0, zz1, o0 - 0.02, o0 + 0.01)
                for xx in (a, b - 0.05): s.panel(m, "H_sash", xx, xx + 0.05, z0, z0 + h, o0 - 0.02, o0 + 0.01)
                for zz in np.linspace(z0 + 0.35, z0 + h - 0.08, 5)[1:-1]:                          # 가로살(格子)
                    s.panel(m, "H_sash", a + 0.05, b - 0.05, zz - 0.012, zz + 0.012, o0, o0 + 0.012)
            s.panel(m, "H_sill", wc - w / 2 - 0.02, wc + w / 2 + 0.02, z0 - 0.005, z0 + 0.012, 0.0, 0.1)   # 레일 문턱
        else:
            s.panel(m, "H_door", wc - w / 2, wc + w / 2, z0, z0 + h, 0.0, 0.03)
            hx = wc + (w / 2 - 0.12) * (1 if (rng.random() < 0.5 if rng else True) else -1)
            s.panel(m, "H_sash", hx - 0.015, hx + 0.015, z0 + 0.75, z0 + 1.35, 0.03, 0.075)       # 세로 손잡이
            s.panel(m, "H_frame", wc - w / 2 + 0.08, wc + w / 2 - 0.08, z0 + 0.12, z0 + 0.15, 0.03, 0.036)   # 아래 줄 장식
            sx = wc - w / 2 - f - 0.3 if hx > wc else wc + w / 2 + f                               # 袖 유리(손잡이 반대쪽)
            if 0.1 < sx and sx + 0.3 < s.L - 0.1:
                s.panel(m, "H_glass_frost", sx, sx + 0.3, z0 + 0.1, z0 + h, 0.0, 0.012)
                s.panel(m, "H_frame", sx - 0.03, sx, z0, z0 + h + f, 0.0, 0.08) if hx > wc else s.panel(m, "H_frame", sx + 0.3, sx + 0.33, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc - w / 2 - f, wc - w / 2, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc + w / 2, wc + w / 2 + f, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z0 + h, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_found", wc - w / 2 - 0.25, wc + w / 2 + 0.25, z0 - BASE_H, z0 - 0.02, 0.0, 0.7)   # 현관 계단
        if canopy:                                                  # 庇: 벽 쪽 높고 앞으로 6 cm 내려간 판(두께 5 cm) + 받침 두 개
            zc = z0 + h + 0.3; a, b = wc - w / 2 - 0.35, wc + w / 2 + 0.35
            P_ = lambda u, z, o: s.at(u, z, o)
            dn = np.array([0, 0, -1.0]); n_out = s.out()
            for zz, sgn in ((zc, 1), (zc - 0.05, -1)):
                quad_out(m, "H_canopy", P_(a, zz, 0.0), P_(b, zz, 0.0), P_(b, zz - 0.06, 0.9), P_(a, zz - 0.06, 0.9), -dn * sgn)
            quad_out(m, "H_canopy", P_(a, zc - 0.11, 0.9), P_(b, zc - 0.11, 0.9), P_(b, zc - 0.06, 0.9), P_(a, zc - 0.06, 0.9), n_out)
            for u in (a, b):
                quad_out(m, "H_canopy", P_(u, zc - 0.05, 0.0), P_(u, zc - 0.11, 0.9), P_(u, zc - 0.06, 0.9), P_(u, zc, 0.0), s.F.dirw(s.t[0], s.t[1], 0) * (1 if u == b else -1))
            for u in (a + 0.12, b - 0.12):                         # 받침(方杖): 벽에서 비스듬히
                for o_ in (0.0,):
                    tri_out(m, "H_frame", P_(u, zc - 0.05, o_), P_(u, zc - 0.08, 0.55), P_(u, zc - 0.45, o_), s.F.dirw(s.t[0], s.t[1], 0))
                    tri_out(m, "H_frame", P_(u + 0.03, zc - 0.05, o_), P_(u + 0.03, zc - 0.08, 0.55), P_(u + 0.03, zc - 0.45, o_), -s.F.dirw(s.t[0], s.t[1], 0))

    def stoop(s, m, wc, zg, w, rng):
        """zg = 문 앞 땅 높이. 문 앞 화분 2~4 개(둥근 테라코타·네모 플라스틱) + 비 오는 마을이라 우산꽂이(가끔). 계단 옆 벽에 붙임."""
        side = 1 if rng.random() < 0.5 else -1
        u = wc + side * (w / 2 + 0.45)
        for k in range(rng.randint(2, 4)):
            if not (0.25 < u < s.L - 0.25): break
            r = rng.uniform(0.11, 0.17); hh = rng.uniform(0.18, 0.3); o = r + 0.04 + rng.uniform(0, 0.05)
            sq = rng.random() < 0.35; ph = rng.uniform(0.1, 0.2)
            for j in range(8 if not sq else 4):                     # 화분: 8각(둥근) 또는 4각, 위가 넓음
                a0 = 2 * math.pi * j / (8 if not sq else 4) + (math.pi / 4 if sq else 0); a1 = a0 + 2 * math.pi / (8 if not sq else 4)
                p = lambda a, rr, z: s.at(u + math.cos(a) * rr, z, o + math.sin(a) * rr)
                quad_out(m, "H_pot" if not sq else "H_meter", p(a0, r * 0.8, zg), p(a1, r * 0.8, zg), p(a1, r, zg + hh), p(a0, r, zg + hh),
                         s.F.dirw(math.cos((a0 + a1) / 2) * s.t[0] + math.sin((a0 + a1) / 2) * s.n[0], math.cos((a0 + a1) / 2) * s.t[1] + math.sin((a0 + a1) / 2) * s.n[1], 0))
                tri_out(m, "H_plant", p(a0, r * 1.15, zg + hh + 0.03), p(a1, r * 1.15, zg + hh + 0.03), s.at(u, zg + hh + ph, o), np.array([0, 0, 1.0]))   # 둥근 풀 덩이(낮은 고깔)
            u += side * (2 * r + 0.06)
        if rng.random() < 0.45:                                     # 우산꽂이(傘立て): 문 반대쪽
            uu = wc - side * (w / 2 + 0.3)
            if 0.2 < uu < s.L - 0.2:
                s.panel(m, "H_frame", uu - 0.1, uu + 0.1, zg, zg + 0.45, 0.02, 0.2)
                for k in range(rng.randint(1, 3)):                  # 꽂힌 우산(접힌 막대)
                    du = rng.uniform(-0.05, 0.05)
                    s.panel(m, "H_lamp" if k == 0 else "H_door", uu + du - 0.015, uu + du + 0.015, zg + 0.3, zg + 0.85, 0.08, 0.11)


    def disc(s, m, mat, wc, zc, r, o, n=10):
        """벽과 나란한 납작한 원판(바깥 o m 자리, n각)."""
        c = s.at(wc, zc, o)
        for j in range(n):
            a0, a1 = 2 * math.pi * j / n, 2 * math.pi * (j + 1) / n
            tri_out(m, mat, c, s.at(wc + math.cos(a0) * r, zc + math.sin(a0) * r, o), s.at(wc + math.cos(a1) * r, zc + math.sin(a1) * r, o), s.out())

    def ac_unit(s, m, wc, zg, rng, sleeve_z, stand=True, back=False):
        """에어컨 실외기(室外機): 몸통 + 둥근 팬 구멍(어두운 원판 + 가로살 2) + 받침 + 배관 커버(配管化粧カバー)를 벽 따라 슬리브까지.
        zg = 놓이는 바닥 높이, sleeve_z = 배관이 벽으로 들어가는 높이(방 안 실내기 자리)."""
        W, H, D = 0.8, 0.6, 0.28
        z0 = zg + (0.12 if stand else 0.0)
        if stand:                                                     # 플라스틱 받침(두 다리)
            for du in (-W / 2 + 0.06, W / 2 - 0.12):
                s.panel(m, "H_meter", wc + du, wc + du + 0.06, zg, z0, 0.04, D + 0.06)
        s.panel(m, "H_ac", wc - W / 2, wc + W / 2, z0, z0 + H, 0.06, 0.06 + D, back=back)
        fc = wc - 0.08
        s.disc(m, "H_fan", fc, z0 + H / 2, 0.22, 0.06 + D + 0.004)
        for dz in (-0.07, 0.07):
            s.panel(m, "H_grille", fc - 0.23, fc + 0.23, z0 + H / 2 + dz - 0.006, z0 + H / 2 + dz + 0.006, 0.06 + D, 0.06 + D + 0.012)
        s.panel(m, "H_grille", wc + 0.2, wc + 0.36, z0 + 0.12, z0 + H - 0.08, 0.06 + D, 0.06 + D + 0.008)   # 옆 열교환기 살
        # 배관 커버: 실외기 옆(벽 쪽 모서리)에서 벽에 붙어 슬리브 높이까지, 끝은 벽으로 꺾여 들어감(캡)
        pu = wc + W / 2 + 0.08 if wc + W / 2 + 0.2 < s.L else wc - W / 2 - 0.08
        if not (0.1 < pu < s.L - 0.1): return
        s.panel(m, "H_ac", min(pu, wc + W / 2) if pu > wc else pu - 0.04, max(pu, wc - W / 2) if pu < wc else pu + 0.04,
                z0 + 0.25, z0 + 0.33, 0.0, 0.1)                       # 실외기에서 벽 쪽으로
        if sleeve_z > z0 + 0.5:
            s.panel(m, "H_ac", pu - 0.04, pu + 0.04, z0 + 0.25, sleeve_z + 0.04, 0.0, 0.08)
            s.panel(m, "H_ac", pu - 0.06, pu + 0.06, sleeve_z - 0.02, sleeve_z + 0.1, 0.0, 0.1)     # 벽 슬리브 캡

    def lpg(s, m, wc, zg, rng):
        """プロパンガス 통 두 개(옛 동네): 8각 몸통 + 어깨 + 위 보호캡, 벽에 쇠사슬(띠), 조정기 상자 + 구리관."""
        for k, du in enumerate((-0.2, 0.2)):
            c = wc + du; r = 0.17; h = 1.2; o = r + 0.05
            P_ = lambda a, rr, z: s.at(c + math.cos(a) * rr, z, o + math.sin(a) * rr)
            for j in range(8):
                a0, a1 = 2 * math.pi * j / 8, 2 * math.pi * (j + 1) / 8
                nrm = s.F.dirw(math.cos((a0 + a1) / 2) * s.t[0] + math.sin((a0 + a1) / 2) * s.n[0], math.cos((a0 + a1) / 2) * s.t[1] + math.sin((a0 + a1) / 2) * s.n[1], 0)
                quad_out(m, "H_lpg", P_(a0, r, zg), P_(a1, r, zg), P_(a1, r, zg + h), P_(a0, r, zg + h), nrm)
                quad_out(m, "H_lpg", P_(a0, r, zg + h), P_(a1, r, zg + h), P_(a1, r * 0.55, zg + h + 0.1), P_(a0, r * 0.55, zg + h + 0.1), nrm + np.array([0, 0, 0.8]))
                quad_out(m, "H_frame", P_(a0, r * 0.6, zg + h + 0.1), P_(a1, r * 0.6, zg + h + 0.1), P_(a1, r * 0.6, zg + h + 0.22), P_(a0, r * 0.6, zg + h + 0.22), nrm)
                tri_out(m, "H_frame", P_(a0, r * 0.6, zg + h + 0.22), P_(a1, r * 0.6, zg + h + 0.22), s.at(c, zg + h + 0.22, o), np.array([0, 0, 1.0]))
            s.panel(m, "H_pole", c - r - 0.01, c + r + 0.01, zg + 0.86, zg + 0.88, 0.0, 2 * r + 0.07)   # 쇠사슬(벽 고리에 걸침)
        s.panel(m, "H_meter", wc - 0.12, wc + 0.12, zg + 1.55, zg + 1.75, 0.0, 0.1)                     # 조정기·계량기
        s.panel(m, "H_copper", wc - 0.012, wc + 0.012, zg + 1.75, zg + 2.3, 0.03, 0.054)                 # 구리관 → 벽 안


def _flash(m, pts, out):
    """물막이(雨押え): 지붕이 이웃 벽에 닿는 선을 따라 얇은 판(높이 12 cm, 벽 쪽 2 cm 밖)."""
    o = np.asarray(out, float); o = o / max(np.linalg.norm(o), 1e-9) * 0.02
    for p, q in zip(pts[:-1], pts[1:]):
        p0 = (p[0] + o[0], p[1] + o[1], p[2] - 0.02); q0 = (q[0] + o[0], q[1] + o[1], q[2] - 0.02)
        quad_out(m, "H_fascia", p0, q0, (q0[0], q0[1], q0[2] + 0.14), (p0[0], p0[1], p0[2] + 0.14), out)


def roof_gable(m, F, A, B, along_u, z, pitch, mat, hip=False, E=None):
    """사각 A(u 길이) × B(v 길이). along_u=True 면 용마루가 u 방향. 처마는 변마다 E[변]=(길이, 물막이) (없으면 EAVE),
    박공 내밀기는 GABLE_OV 와 그 변 처마 중 작은 것."""
    E = E or {k: (EAVE, False) for k in ("v0", "v1", "u0", "u1")}
    if along_u: L, W = A, B; kb0, kb1, ka0, ka1 = "v0", "v1", "u0", "u1"
    else: L, W = B, A; kb0, kb1, ka0, ka1 = "u0", "u1", "v0", "v1"
    eb = {-1: E[kb0][0], 1: E[kb1][0]}
    # 용마루 축 좌표계 (a 용마루 방향, b 가로) → 로컬 (u, v)
    def Q(a, b, zz):
        return F.P(a, b, zz) if along_u else F.P(b, a, zz)
    half = W / 2
    zr = z + half * pitch                         # 용마루 높이(처마 길이와 무관)
    ze = {k: z - e * pitch for k, e in eb.items()}  # 변마다 처마 끝 높이
    bE = {-1: -eb[-1], 1: W + eb[1]}
    if hip: a0, a1 = -E[ka0][0], L + E[ka1][0]
    else: a0, a1 = -min(GABLE_OV, E[ka0][0]), L + min(GABLE_OV, E[ka1][0])
    up = np.array([0, 0, 1.0])
    if hip:
        r0, r1 = min(half + EAVE, (L + 2 * EAVE) / 2) - EAVE, L - (min(half + EAVE, (L + 2 * EAVE) / 2) - EAVE)
        for bs in (-1, 1):   # 긴 두 면(사다리꼴)
            be = bE[bs]
            quad_out(m, mat, Q(a0, be, ze[bs]), Q(a1, be, ze[bs]), Q(r1, half, zr), Q(r0, half, zr), up)
            quad_out(m, "H_soffit", Q(a0, be, ze[bs] - ROOF_T), Q(a1, be, ze[bs] - ROOF_T), Q(r1, half, zr - ROOF_T), Q(r0, half, zr - ROOF_T), -up)
        for ae, rr in ((a0, r0), (a1, r1)):   # 끝 삼각면
            tri_out(m, mat, Q(ae, bE[-1], ze[-1]), Q(ae, bE[1], ze[1]), Q(rr, half, zr), up)
            tri_out(m, "H_soffit", Q(ae, bE[-1], ze[-1] - ROOF_T), Q(ae, bE[1], ze[1] - ROOF_T), Q(rr, half, zr - ROOF_T), -up)
        gutters(m, Q, a0, a1, bE, ze, W, wa=(0.0, L))
        eave_detail(m, Q, a0 + EAVE * 0.8, a1 - EAVE * 0.8, bE, ze, W, half, zr, 0.0, L, ridge=(r0, r1))
    else:
        for bs in (-1, 1):
            be = bE[bs]
            quad_out(m, mat, Q(a0, be, ze[bs]), Q(a1, be, ze[bs]), Q(a1, half, zr), Q(a0, half, zr), up)
            quad_out(m, "H_soffit", Q(a0, be, ze[bs] - ROOF_T), Q(a1, be, ze[bs] - ROOF_T), Q(a1, half, zr - ROOF_T), Q(a0, half, zr - ROOF_T), -up)
            # 처마 끝 두께
            quad_out(m, mat, Q(a0, be, ze[bs] - ROOF_T), Q(a1, be, ze[bs] - ROOF_T), Q(a1, be, ze[bs]), Q(a0, be, ze[bs]), (Q(0, be, 0)[0] - Q(0, half, 0)[0], Q(0, be, 0)[1] - Q(0, half, 0)[1], 0))
        gutters(m, Q, a0, a1, bE, ze, W, wa=(0.0, L))
        eave_detail(m, Q, a0, a1, bE, ze, W, half, zr, 0.0, L)
        # 박공 벽(삼각) + 박공 끝 지붕 두께 + 파풍판(破風板)
        for ae, sgn in ((0.0, -1), (L, 1)):
            outv = np.subtract(Q(ae + sgn, half, 0), Q(ae, half, 0))
            tri_out(m, WALLMAT[0], Q(ae, 0, z), Q(ae, W, z), Q(ae, half, zr - ROOF_T), outv)
            aa = a0 if sgn < 0 else a1
            for bs in (-1, 1):
                be = bE[bs]
                quad_out(m, mat, Q(aa, be, ze[bs] - ROOF_T), Q(aa, half, zr - ROOF_T), Q(aa, half, zr), Q(aa, be, ze[bs]), outv)
                # 파풍판: 지붕 끝을 따라 내려오는 두꺼운 판(바깥 3 cm, 높이 22 cm)
                ao = aa + sgn * 0.03
                quad_out(m, "H_fascia", Q(ao, be, ze[bs] - 0.22), Q(ao, half, zr - 0.22), Q(ao, half, zr + 0.02), Q(ao, be, ze[bs] + 0.02), outv)
                quad_out(m, "H_fascia", Q(aa, be, ze[bs] - 0.22), Q(aa, half, zr - 0.22), Q(ao, half, zr - 0.22), Q(ao, be, ze[bs] - 0.22), (0, 0, -1))
    # 물막이: 처마를 없앤 변(이웃 벽에 닿음)
    for bs, k in ((-1, kb0), (1, kb1)):
        if E[k][1]:
            outv = np.subtract(Q(0, bE[bs] + bs, 0), Q(0, bE[bs], 0))
            _flash(m, [Q(a0, bE[bs], ze[bs]), Q(a1, bE[bs], ze[bs])], outv)
    for ae, sgn, k in ((a0, -1, ka0), (a1, 1, ka1)):
        if E[k][1]:
            outv = np.subtract(Q(ae + sgn, half, 0), Q(ae, half, 0))
            _flash(m, [Q(ae, bE[-1], ze[-1]), Q(ae, half, zr), Q(ae, bE[1], ze[1])], outv)
    return zr


def eave_detail(m, Q, a0, a1, bE, ze, W, half, zr, wa0, wa1, ridge=None):
    """처마 끝 鼻隠し(처마 끝을 덮는 판, 높이 16 cm) + 옛 집은 처마 밑 서까래(垂木, 45 cm 간격) + 용마루(棟).
    Q(a, b, z) = 지붕 축 좌표 → 설계 점. b: 0 ~ W 가 벽, bE[±1] 이 처마 끝."""
    for sg in (-1, 1):
        be = bE[sg]; wall_b = 0.0 if sg < 0 else W
        if abs(be - wall_b) < 0.2: continue                       # 처마 없는 변(이웃 벽에 붙음)
        outv = np.subtract(Q(0, be + sg, 0), Q(0, be, 0))
        bo = be + sg * 0.025
        quad_out(m, "H_fascia", Q(a0, bo, ze[sg] - ROOF_T - 0.06), Q(a1, bo, ze[sg] - ROOF_T - 0.06), Q(a1, bo, ze[sg] + 0.03), Q(a0, bo, ze[sg] + 0.03), outv)
        quad_out(m, "H_fascia", Q(a0, be, ze[sg] - ROOF_T - 0.06), Q(a1, be, ze[sg] - ROOF_T - 0.06), Q(a1, bo, ze[sg] - ROOF_T - 0.06), Q(a0, bo, ze[sg] - ROOF_T - 0.06), (0, 0, -1))
        if ROOFOPT["rafters"]:
            # 처마 밑면(soffit) 높이: 벽 위(b = wall_b) ~ 처마 끝(be) 사이 직선
            zs = lambda b: (ze[sg] - ROOF_T) + (zr - ze[sg]) * (abs(b - be) / max(abs(half - be), 1e-6))
            a = wa0 + 0.2
            while a < wa1 - 0.1:
                P0 = Q(a, wall_b, zs(wall_b)); P1 = Q(a, be + sg * 0.01, zs(be) )
                side = np.subtract(Q(a + 1, 0, 0), Q(a, 0, 0))
                beam(m, "H_rafter", P0, P1, side, 0.045, 0.055)
                a += 0.45
    if True:                                                       # 용마루: 기와 = 굵은 棟瓦, 금속 = 얇은 棟包み
        r0, r1 = ridge if ridge is not None else (a0, a1)
        if r1 - r0 > 0.2:
            sidev = np.subtract(Q(0, 1, 0), Q(0, 0, 0))
            hh = 0.16 if ROOFOPT["kawara"] else 0.07; ww = 0.24 if ROOFOPT["kawara"] else 0.16
            beam(m, "H_ridge", Q(r0, half, zr + hh - 0.02), Q(r1, half, zr + hh - 0.02), sidev, ww, hh, ends=True)


def pipe(m, mat, A, B, r, ends=True):
    """A→B 네모 관(반폭 r). 축이 어느 쪽이든 됨."""
    A = np.asarray(A, float); B = np.asarray(B, float); d = B - A
    d /= max(np.linalg.norm(d), 1e-9)
    e1 = np.cross(d, (0, 0, 1.0)) if abs(d[2]) < 0.9 else np.cross(d, (1.0, 0, 0))
    e1 /= np.linalg.norm(e1); e2 = np.cross(d, e1)
    C = [(e1 * sa + e2 * sb) * r for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for k in range(4):
        c0, c1 = C[k], C[(k + 1) % 4]
        quad_out(m, mat, tuple(A + c0), tuple(B + c0), tuple(B + c1), tuple(A + c1), c0 + c1)
    if ends:
        quad_out(m, mat, *[tuple(A + c) for c in C], -d)
        quad_out(m, mat, *[tuple(B + c) for c in C], d)


def downpipe(m, Q, a, sg, be, wall_b, ztop):
    """물받이 끝 → 鮟鱇(깔때기) → 꺾인 관(呼び樋)으로 벽까지 → 벽 따라 땅까지 선홈통(縦樋), 받침쇠 1.5 m 마다."""
    z0 = GUT["z0"]
    if z0 is None or ztop - z0 < 1.5: return
    bo = be - sg * 0.055                                  # 물받이 가운데
    bw = wall_b + sg * 0.06                               # 벽에서 6 cm 바깥
    pipe(m, "H_gutter", Q(a, bo, ztop - 0.02), Q(a, bo, ztop - 0.14), 0.045)          # 깔때기
    zk = ztop - 0.14 - 0.12
    pipe(m, "H_gutter", Q(a, bo, ztop - 0.14), Q(a, bo, zk), 0.03, ends=False)
    zw = zk - max(0.15, abs(bo - bw) * 0.7)
    pipe(m, "H_gutter", Q(a, bo, zk), Q(a, bw, zw), 0.03)                              # 呼び樋(비스듬히 벽 쪽)
    pipe(m, "H_gutter", Q(a, bw, zw + 0.02), Q(a, bw, z0 + 0.12), 0.03, ends=False)    # 선홈통
    pipe(m, "H_gutter", Q(a, bw, z0 + 0.12), Q(a, bw + sg * 0.1, z0 + 0.04), 0.03)     # 아래 끝 꺾임(엘보)
    zz = z0 + 0.8
    while zz < zw - 0.3:                                                               # 받침쇠(벽까지)
        pipe(m, "H_frame", Q(a, wall_b, zz), Q(a, bw + sg * 0.035, zz), 0.012)
        zz += 1.5


def gutters(m, Q, a0, a1, bE, ze, W, wa=None):
    """처마 끝 물받이(半丸 대신 각진 상자 10 cm). 처마가 짧은(20 cm 미만) 변은 물받이 없음.
    wa = (벽 시작, 끝) 지붕 축 범위 → 물받이 한쪽(긴 집은 양쪽) 끝 모서리에 선홈통."""
    for sg in (-1, 1):
        be = bE[sg]
        if (-be if sg < 0 else be - W) < 0.2: continue
        b0, b1 = sorted((be, be + sg * 0.11))
        zz0, zz1 = ze[sg] - ROOF_T - 0.1, ze[sg] - ROOF_T + 0.02
        P = lambda a, b, z: Q(a, b, z)
        quad_out(m, "H_gutter", P(a0, b1 if sg > 0 else b0, zz0), P(a1, b1 if sg > 0 else b0, zz0), P(a1, b1 if sg > 0 else b0, zz1), P(a0, b1 if sg > 0 else b0, zz1),
                 np.subtract(P(0, be + sg, 0), P(0, be, 0)))
        quad_out(m, "H_gutter", P(a0, b0, zz0), P(a1, b0, zz0), P(a1, b1, zz0), P(a0, b1, zz0), (0, 0, -1))
        if wa is not None and GUT["rng"] is not None:
            wall_b = 0.0 if sg < 0 else W
            ends = (wa[0] + 0.15, wa[1] - 0.15)
            pick = ends if wa[1] - wa[0] > 9.0 else (ends[GUT["rng"].random() < 0.5],)
            for a in pick: downpipe(m, Q, a, sg, be + sg * 0.11, wall_b, zz0)


def roof_shed(m, F, A, B, z, pitch, mat, E=None):
    """외쪽(片流れ): 앞(v=0)이 높고 뒤로 내려감. 처마는 변마다 E[변]."""
    E = E or {k: (EAVE, False) for k in ("v0", "v1", "u0", "u1")}
    up = np.array([0, 0, 1.0])
    zf = z + (B + EAVE) * pitch * 0.5
    zpl = lambda v: zf - (v + EAVE) * pitch                # 지붕 면 높이(처마 길이와 무관)
    ua, ub = -min(GABLE_OV, E["u0"][0]), A + min(GABLE_OV, E["u1"][0])
    va, vb = -E["v0"][0], B + E["v1"][0]
    q = [F.P(ua, va, zpl(va)), F.P(ub, va, zpl(va)), F.P(ub, vb, zpl(vb)), F.P(ua, vb, zpl(vb))]
    quad_out(m, mat, *q, up)
    quad_out(m, "H_soffit", *[(x, y, zz - ROOF_T) for x, y, zz in q], -up)
    for u, sg in ((0.0, -1), (A, 1)):   # 옆 삼각 벽
        zfa, zba = zpl(0.0), zpl(B)
        quad_out(m, WALLMAT[0], F.P(u, 0, z), F.P(u, B, z), F.P(u, B, max(z, zba - ROOF_T)), F.P(u, 0, zfa - ROOF_T), F.dirw(sg, 0, 0))
    for k, pts, out in (("v0", [F.P(ua, va, zpl(va)), F.P(ub, va, zpl(va))], F.dirw(0, -1, 0)),
                        ("v1", [F.P(ua, vb, zpl(vb)), F.P(ub, vb, zpl(vb))], F.dirw(0, 1, 0)),
                        ("u0", [F.P(ua, va, zpl(va)), F.P(ua, vb, zpl(vb))], F.dirw(-1, 0, 0)),
                        ("u1", [F.P(ub, va, zpl(va)), F.P(ub, vb, zpl(vb))], F.dirw(1, 0, 0))):
        if E[k][1]: _flash(m, pts, out)
    return zpl(va)


def flat_parapet(m, F, A, B, z):
    lbox(m, F, "H_parapet", -0.05, A + 0.05, -0.05, B + 0.05, z, z + 0.15)
    for (u0, u1, v0, v1) in ((-0.05, A + 0.05, -0.05, 0.15), (-0.05, A + 0.05, B - 0.15, B + 0.05), (-0.05, 0.15, -0.05, B + 0.05), (A - 0.15, A + 0.05, -0.05, B + 0.05)):
        lbox(m, F, "H_parapet", u0, u1, v0, v1, z + 0.15, z + 0.75)
    return z + 0.75


# ------------------------------------------------------------------ 이웃과의 처마(검수 v10 10번)
# 일본 주택가: 집은 경계에서 띄우고 처마도 자기 땅 안(민법 234조 50 cm 관례). 이웃 벽이 가까우면 그쪽 처마만 줄이고,
# 거의 붙은 집이면 처마 없이 지붕 끝을 이웃 벽에 대고 물막이(雨押え) 판으로 마감. 이웃이 처마 높이보다 낮으면 그대로.
NB_ALL = [(b["id"], np.asarray(b["poly"], float), float(b["z0"]), float(b["top"]), b["src"] == "LOT")
          for b in D["buildings"] if b.get("poly") and b.get("top") is not None and b.get("z0") is not None]
NB_TOP = {}            # 실제 지붕 꼭대기(main 이 한 번 미리 지어 채움). world 의 top 은 용마루보다 낮을 수 있음


def _ray_poly(o, d, Q):
    """o 에서 d 방향 반직선이 다각형 Q 변과 처음 만나는 거리(없으면 inf)."""
    best = np.inf
    for k in range(len(Q)):
        a, b = Q[k], Q[(k + 1) % len(Q)]; e = b - a
        den = d[0] * (-e[1]) + d[1] * e[0]
        if abs(den) < 1e-9: continue
        w = a - o
        t = (w[0] * (-e[1]) + w[1] * e[0]) / den; s_ = (d[0] * w[1] - d[1] * w[0]) / den
        if t >= -0.02 and 0 <= s_ <= 1: best = min(best, max(t, 0.0))
    return best


def side_eaves(bid, F, A, B, ze_guess):
    """집 로컬 네 변(v0 앞, v1 뒤, u0 왼, u1 오른)마다 내밀 수 있는 처마 길이와, 처마를 없애고 물막이할지."""
    sides = {"v0": ((0, 0), (A, 0), (0, -1)), "v1": ((0, B), (A, B), (0, 1)),
             "u0": ((0, 0), (0, B), (-1, 0)), "u1": ((A, 0), (A, B), (1, 0))}
    c = F.o + (A / 2) * F.u + (B / 2) * F.v
    near = [n for n in NB_ALL if n[0] != bid and np.min(np.hypot(*(n[1] - c).T)) < max(A, B) + 3]
    out = {}
    for k, ((u0, v0), (u1, v1), (du, dv)) in sides.items():
        a = F.o + u0 * F.u + v0 * F.v; b = F.o + u1 * F.u + v1 * F.v
        d = du * F.u + dv * F.v; L = float(np.linalg.norm(b - a))
        lim, flash = EAVE + 1.0, False
        for nid, Q, nz0, ntop, nlot in near:
            ntop = max(ntop, NB_TOP.get(nid, ntop))
            if ntop < ze_guess - 0.25 or nz0 > ze_guess + 0.6: continue       # 이웃이 처마보다 낮거나 높이 안 겹침
            g = min(_ray_poly(a + (b - a) * t, d, Q) for t in np.linspace(0.04, 0.96, max(3, int(L / 0.3))))
            if not np.isfinite(g) or g > 2 * EAVE + 0.2: continue
            # 같은 높이 이웃 집이면 틈을 반씩, 아니면(이웃이 더 높은 벽) 틈에서 5 cm 남기고
            ok = g / 2 - 0.03 if (nlot and abs(ntop - ze_guess) < 3.5) else g - 0.05
            if ok < lim: lim, flash = ok, (g < 0.35 and ntop > ze_guess + 0.3)
        e = float(min(EAVE, max(0.0, lim)))
        if e < FLASH_MIN: e = 0.0
        out[k] = (e, flash and e == 0.0)
    return out


WALLMAT = ["H_wall_mortar"]

def build_house(m, b, stats, design):
    rng = random.Random(zlib.crc32(b["id"].encode()))
    drng = random.Random(design["seed"])          # 묶음(建売)이 같은 모양을 갖게 하는 난수
    P = np.asarray(b["poly"], float)
    c = P.mean(0)
    # 앞면 = 접근 길에 가장 가까운 변
    pts = PATHS.get(b["access"], ALLPTS)
    best = None
    for i in range(4):
        mid = (P[i] + P[(i + 1) % 4]) / 2
        d = np.min(np.hypot(*(pts - mid).T))
        if best is None or d < best[0]: best = (d, i)
    i = best[1]
    p0, p1 = P[i], P[(i + 1) % 4]
    u = (p1 - p0) / np.linalg.norm(p1 - p0); A = float(np.linalg.norm(p1 - p0))
    v = c - (p0 + p1) / 2; v = v - np.dot(v, u) * u; B = float(np.linalg.norm(v)) * 2; v /= np.linalg.norm(v)
    F = Frame(p0, u, v)

    floors = max(1, int(b["floors"]))
    small = min(A, B) < 3.2 or (b["role"] or "").startswith("物置")
    if small: floors = 1
    z0 = float(b["z0"])
    zf = z0 + BASE_H
    zt = zf + floors * FLOOR_H - (0.3 if small else 0.0)
    old = design["old"]
    WALLMAT[0] = design["small_wall"] if small else design["wall"]
    stats[WALLMAT[0]] = stats.get(WALLMAT[0], 0) + 1

    # 기초 + 벽 몸통
    lbox(m, F, "H_found", -0.03, A + 0.03, -0.03, B + 0.03, z0 - 1.2, zf, faces=("-v", "+v", "-u", "+u", "+z"))
    for f in range(floors):
        mat = WALLMAT[0]
        if old and f == 0 and not small: mat = design["wood"]      # 옛 집: 1층 판벽 + 2층 회벽
        za, zb = zf + f * FLOOR_H, min(zt, zf + (f + 1) * FLOOR_H)
        lbox(m, F, mat, 0, A, 0, B, za, zb, faces=("-v", "+v", "-u", "+u"))
        if f > 0: lbox(m, F, "H_trim", -0.04, A + 0.04, -0.04, B + 0.04, za - 0.06, za + 0.06, faces=("-v", "+v", "-u", "+u", "+z", "-z"))

    walls = [Wall(F, (0, 0), (1, 0), A, (0, -1)),        # 앞
             Wall(F, (A, B), (-1, 0), A, (0, 1)),        # 뒤
             Wall(F, (A, 0), (0, 1), B, (1, 0)),         # 오른쪽
             Wall(F, (0, B), (0, -1), B, (-1, 0))]       # 왼쪽

    # 땅에 묻힌 면(grade.contacts: earth > 0.5 m) → 그 면은 창 없음, buried_to 까지 RC 벽(흙막이 겸)
    edge_of = [i, (i + 2) % 4, (i + 1) % 4, (i + 3) % 4]        # walls 순서(앞·뒤·오른쪽·왼쪽) → poly 변 번호
    CT = {ct["e"]: ct for ct in b.get("contact") or []}
    buried = [CT.get(edge_of[k], {}).get("earth", 0) > 0.5 for k in range(4)]
    for k in range(4):
        bt = CT.get(edge_of[k], {}).get("buried_to", 0)
        if bt and bt > 0.3: walls[k].panel(m, "H_found", -0.03, walls[k].L + 0.03, zf, min(zt, zf + bt), 0.0, 0.04)

    # 현관: 조성 단계 approaches[].door 가 있으면 그 자리(가장 가까운 벽·높이), 없으면 묶음 난수
    door_w = 0.9 if not small else 0.8
    if old and not small: door_w = 1.5                          # 옛 집 = 미닫이 두 짝
    door_wi, door_z = 0, zf
    ap = APPR.get(b["id"])
    if ap and not small:
        dp = np.asarray(ap["door"][:2], float)
        best = None
        for k, W_ in enumerate(walls):
            o = F.o + W_.p0[0] * F.u + W_.p0[1] * F.v; tt = W_.t[0] * F.u + W_.t[1] * F.v
            uu = float(np.clip((dp - o) @ tt, 0, W_.L)); dd = float(np.linalg.norm(o + tt * uu - dp))
            if best is None or dd < best[0]: best = (dd, k, uu)
        if best[0] < 2.0:
            door_wi, door_c = best[1], best[2]
            door_z = zf if ap["door"][2] > zf - 0.5 else float(ap["door"][2])   # 길 높이 현관(土間) + 집 안 계단 — 단 밑 RC 기초 면에 문(검수 2026-12-11: 예전엔 z0 로 올라가 길에서 2 m 뜬 문)
        else: ap = None
    if not (ap and not small):
        door_c = A * (0.25 if drng.random() < 0.5 else 0.75) if A > 3.0 else A / 2
    front = walls[door_wi]
    door_c = min(max(door_c, door_w / 2 + 0.3), front.L - door_w / 2 - 0.3)
    front.door(m, door_c, door_z, w=door_w, canopy=not small, old=bool(old) and not small, rng=rng)
    sunk = bool(ap) and float(ap["door"][2]) < door_z - 0.3      # 길이 문턱보다 30 cm 넘게 낮음 = 문 앞에 땅이 없을 수 있음 → 화분 안 둠(H083 뜬 화분)
    if not small and not sunk: front.stoop(m, door_c, door_z - BASE_H if door_z >= zf - 0.01 else door_z, door_w, rng)
    if not small:                                               # 현관등·문패·초인종
        side = 1 if door_c < front.L / 2 else -1
        lc = door_c + side * (door_w / 2 + 0.25)
        front.panel(m, "H_lamp", lc - 0.08, lc + 0.08, door_z + 1.85, door_z + 2.1, 0.0, 0.12)
        front.panel(m, "H_plate", lc - 0.1, lc + 0.1, door_z + 1.35, door_z + 1.5, 0.0, 0.025)
        front.panel(m, "H_frame", lc - 0.04, lc + 0.04, door_z + 1.15, door_z + 1.25, 0.0, 0.03)
    # 土台水切り(기초 위 금속 띠) + 床下換気口(기초 환기구, 2.7 m 마다) — 눈높이에서 보이는 집 밑동
    for k in range(4):
        if buried[k]: continue
        W_ = walls[k]
        W_.panel(m, "H_sill", -0.03, W_.L + 0.03, zf - 0.005, zf + 0.03, 0.0, 0.05)
        if small or zf - z0 < 0.3: continue
        nv = int(W_.L // 2.7)
        for j in range(nv):
            vc = (j + 0.5) * W_.L / nv
            if k == door_wi and abs(vc - door_c) < door_w / 2 + 0.5: continue
            W_.panel(m, "H_grille", vc - 0.15, vc + 0.15, zf - 0.24, zf - 0.12, 0.03, 0.042)
    walls_front = walls[0]
    front = walls_front

    # 베란다(2층, 앞면)
    balcony = floors >= 2 and A > 4.5 and drng.random() < 0.55
    if balcony:   # 길보다 낮은 집: 2층 베란다가 길 높이로 튀어나와 길을 침범(사용자 2026-12-10 T11) → 앞 1 m 안 길이 베란다 바닥 − 2.3 m 보다 높으면 뺌
        zb_ = zf + FLOOR_H
        if any(_path_hits(np.array(F.P(u_, -0.9, 0)[:2]), zb_ - 2.3, zb_ + 3.0) for u_ in np.linspace(0.5, A - 0.5, 6)): balcony = False
    bw0 = bw1 = None
    if balcony:
        bw = min(A - 0.8, 3.6 + rng.random() * 1.2)
        bw0 = (A - bw) / 2 if rng.random() < 0.5 else A - bw - 0.3
        bw1 = bw0 + bw
        zb = zf + FLOOR_H
        front.panel(m, "H_found", bw0, bw1, zb - 0.15, zb, 0.0, 0.9, back=True)
        front.panel(m, "H_rail", bw0, bw1, zb + 0.95, zb + 1.0, 0.82, 0.92, back=True)          # 손스침(笠木)
        front.panel(m, "H_rail", bw0, bw1, zb, zb + 0.08, 0.84, 0.9, back=True)                  # 아래 막대
        for x0_, x1_ in ((bw0, bw0 + 0.05), (bw1 - 0.05, bw1)):
            front.panel(m, "H_rail", x0_, x1_, zb, zb + 1.0, 0.0, 0.92)                           # 양 끝 기둥(벽까지)
        if old:                                                                                   # 옛 집: 세로 살(간격 11 cm)
            nb = int((bw1 - bw0 - 0.1) / 0.11)
            for k_ in range(1, nb):
                x_ = bw0 + 0.05 + k_ * (bw1 - bw0 - 0.1) / nb
                front.panel(m, "H_rail_bar", x_ - 0.012, x_ + 0.012, zb + 0.08, zb + 0.95, 0.855, 0.885)
        else:                                                                                     # 새 집: 젖빛 판(ポリカ) + 가운데 기둥
            front.panel(m, "H_glass_frost", bw0 + 0.05, bw1 - 0.05, zb + 0.1, zb + 0.9, 0.865, 0.875, back=True)
            nm = max(1, int((bw1 - bw0) / 1.8))
            for k_ in range(1, nm):
                x_ = bw0 + k_ * (bw1 - bw0) / nm
                front.panel(m, "H_rail", x_ - 0.02, x_ + 0.02, zb + 0.08, zb + 0.95, 0.84, 0.9)
        front.panel(m, "H_glass", (bw0 + bw1) / 2 - 0.9, (bw0 + bw1) / 2 + 0.9, zb + 0.05, zb + 2.0, 0.0, 0.015)
        front.panel(m, "H_frame", (bw0 + bw1) / 2 - 0.96, (bw0 + bw1) / 2 + 0.96, zb + 2.0, zb + 2.06, 0.0, 0.07)
        front.panel(m, "H_frame", (bw0 + bw1) / 2 - 0.025, (bw0 + bw1) / 2 + 0.025, zb + 0.05, zb + 2.0, 0.0, 0.05)
        if rng.random() < 0.6:   # 베란다 위 실외기(배관은 방 안으로 바로)
            front.ac_unit(m, bw1 - 0.6, zb, rng, sleeve_z=zb + 0.5, stand=False, back=True)

    # 지붕 종류는 창보다 먼저 정함(평지붕 집은 창 차양 없음)
    if small: kind_pre = "shed"
    elif floors >= 3 and drng.random() < 0.7: kind_pre = "flat"
    else: kind_pre = "hip" if drng.random() < 0.25 else "gable"

    # 창
    nwin = 0
    for wi, W_ in enumerate(walls):
        for f in range(floors):
            zs = zf + f * FLOOR_H + 0.9
            big = (wi == 0) and not small
            ww, wh = (1.6, 1.1) if big else ((0.6, 0.9) if rng.random() < 0.35 else (1.2, 1.0))
            if small: ww, wh = 0.8, 0.7; zs = zf + 1.1
            n = int((W_.L - 0.8) // (ww + 1.0))
            if n <= 0: continue
            if wi > 0 and rng.random() < 0.3: n = max(1, n - 1)
            slots = [(k + 0.5) * W_.L / n for k in range(n)]
            for wc in slots:
                if buried[wi] and f == 0: continue                                  # 흙에 묻힌 면 1층
                if wi == door_wi and f == 0 and abs(wc - door_c) < (door_w + ww) / 2 + 0.3: continue
                if wi == 0 and f == 1 and balcony and bw0 - ww / 2 - 0.2 < wc < bw1 + ww / 2 + 0.2: continue
                if zs + wh > zt - 0.25: continue
                if rng.random() < 0.15: continue
                W_.window(m, wc, zs, ww, wh, rng, shutter=old and f >= 0 and ww >= 1.2 and rng.random() < 0.7,
                          hood=(old or design["hood"]) and not (kind_pre == "flat"),
                          grille=(f == 0 and ww < 1.0 and not small and rng.random() < 0.8))
                nwin += 1
    stats["windows"] = stats.get("windows", 0) + nwin

    # 선홈통(縦樋): 평지붕(물받이 없음)만 앞면 양 끝. 박공·우진각은 gutters() 가 물받이 끝에서 내림
    if not small and kind_pre == "flat":
        for wcp in (0.12, A - 0.12):
            front.panel(m, "H_gutter", wcp - 0.04, wcp + 0.04, z0, zt + 0.2, 0.02, 0.1)
    # 계량기 상자·우편함(현관 옆)
    if not small:
        DW = walls[door_wi]
        mside = door_c - (door_w / 2 + 0.45) * (1 if door_c < DW.L / 2 else -1)
        if 0.3 < mside < DW.L - 0.3:
            DW.panel(m, "H_meter", mside - 0.15, mside + 0.15, door_z + 0.9, door_z + 1.35, 0.0, 0.12)        # 전기 계량기
            DW.panel(m, "H_frame", mside - 0.17, mside + 0.17, door_z + 0.25, door_z + 0.6, 0.0, 0.18)       # 우편함
        # 가스 급탕기(給湯器) + 배관: 옆벽 1층
        W_ = walls[2] if walls[2].L > 2.0 else walls[3]
        if W_.L > 2.0 and rng.random() < 0.75:
            wc = W_.L * (0.25 + 0.5 * rng.random())
            W_.panel(m, "H_ac", wc - 0.25, wc + 0.25, zf + 0.9, zf + 1.6, 0.0, 0.22)
            for dx in (-0.12, 0.0, 0.12): W_.panel(m, "H_gutter", wc + dx - 0.015, wc + dx + 0.015, zf + 0.1, zf + 0.9, 0.05, 0.08)
    # プロパン 통(옛 집 절반): 옆벽이나 뒷벽, 흙에 안 묻힌 면
    if old and not small and rng.random() < 0.55:
        cand = [k for k in (2, 3, 1) if not buried[k] and walls[k].L > 1.6]
        if cand:
            W_ = walls[cand[0]]; wc = min(max(W_.L * (0.2 + 0.2 * rng.random()), 0.5), W_.L - 0.5)
            W_.lpg(m, wc, z0, rng)
    # 환기 후드(옆벽 2층·1층 하나씩)
    for W_ in walls[2:]:
        if W_.L > 2.5 and rng.random() < 0.6:
            wc = W_.L * (0.2 + 0.6 * rng.random()); zz = zf + (FLOOR_H if floors >= 2 and rng.random() < 0.5 else 0) + 2.1
            W_.panel(m, "H_frame", wc - 0.1, wc + 0.1, zz, zz + 0.18, 0.0, 0.14)
    # 베란다 빨래 장대(物干し竿)
    if balcony and rng.random() < 0.7:
        zb = zf + FLOOR_H
        for x in (bw0 + 0.2, bw1 - 0.2):
            front.panel(m, "H_pole", x - 0.02, x + 0.02, zb + 1.0, zb + 1.5, 0.75, 0.79)
        front.panel(m, "H_pole", bw0 + 0.15, bw1 - 0.15, zb + 1.45, zb + 1.49, 0.6, 0.64, back=True)

    # 옆면 실외기(1층)
    if not small and rng.random() < 0.5:
        W_ = walls[2 if rng.random() < 0.5 else 3]
        if W_.L > 2.0:
            wc = W_.L * (0.3 + 0.4 * rng.random())
            W_.ac_unit(m, wc, z0, rng, sleeve_z=zf + (FLOOR_H if floors >= 2 and rng.random() < 0.4 else 0.0) + 2.15, back=True)

    # 지붕
    kind = kind_pre
    roofmat = design["roof"]
    ROOFOPT["rafters"] = bool(old) and "kawara" in roofmat
    ROOFOPT["kawara"] = "kawara" in roofmat
    GUT["z0"] = None if small else z0; GUT["rng"] = random.Random(zlib.crc32((b["id"] + "gut").encode()))
    pitch = 0.45 if "kawara" in roofmat else 0.35
    E = side_eaves(b["id"], F, A, B, zt) if kind != "flat" else None
    if E:
        for k_, (e_, fl_) in E.items():
            if e_ < EAVE - 1e-6: stats["eave_cut"] = stats.get("eave_cut", 0) + 1
            if fl_: stats["eave_flash"] = stats.get("eave_flash", 0) + 1
    if kind == "flat":
        top = flat_parapet(m, F, A, B, zt)
    elif kind == "shed":
        top = roof_shed(m, F, A, B, zt, 0.2, design["small_roof"], E)
    else:
        along_u = A >= B
        if drng.random() < 0.2: along_u = not along_u     # 가끔 박공이 길 쪽(妻入り)
        top = roof_gable(m, F, A, B, along_u, zt, pitch, roofmat, hip=(kind == "hip"), E=E)
    stats["roof_" + kind] = stats.get("roof_" + kind, 0) + 1
    # TV 안테나(八木): 지붕 위 기둥 + 가로대 3, 집 60 % (옛 동네일수록 많음)
    if not small and rng.random() < (0.8 if old else 0.55):
        ax, ay = A * (0.3 + 0.4 * rng.random()), B * 0.5
        za = top if isinstance(top, (int, float)) else zt + 1.5
        lbox(m, F, "H_pole", ax - 0.025, ax + 0.025, ay - 0.025, ay + 0.025, za - 0.3, za + 1.9)
        for k_, hh in enumerate((1.3, 1.6, 1.85)):
            ln = 0.9 - k_ * 0.2
            lbox(m, F, "H_pole", ax - ln / 2, ax + ln / 2, ay - 0.01, ay + 0.01, za + hh, za + hh + 0.02)
            for e in np.linspace(-ln / 2, ln / 2, 5): lbox(m, F, "H_pole", ax + e - 0.008, ax + e + 0.008, ay - 0.2, ay + 0.2, za + hh, za + hh + 0.015)
    return top


def make_groups(houses):
    """같은 길가에 붙어 있고 크기·층수가 비슷한 집 3~5채를 묶음(建売住宅)으로. 나머지는 한 채씩.
    묶음마다 재질·지붕·현관 쪽 등 '디자인'을 하나 정하고, 길을 따라 바로 앞 묶음과 벽 재질이 겹치지 않게 함."""
    by_path = {}
    for b in houses:
        by_path.setdefault(b["access"], []).append(b)
    design, ngroup, sizes = {}, 0, []
    for pid in sorted(by_path, key=str):
        hs = by_path[pid]
        pts = PATHS.get(pid, ALLPTS)
        def along(b):
            c = np.asarray(b["poly"], float).mean(0)
            k = int(np.argmin(np.hypot(*(pts - c).T))); return k
        hs.sort(key=along)
        rng = random.Random(zlib.crc32(str(pid).encode()))
        i, prev_wall = 0, None
        while i < len(hs):
            g = [hs[i]]
            if rng.random() < 0.6 and not (hs[i]["role"] or "").startswith("物置"):          # 묶음 시작 시도
                want = rng.randint(3, 5)
                def area(b):
                    q = np.asarray(b["poly"], float); a_, c_ = q[1] - q[0], q[3] - q[0]; return abs(a_[0] * c_[1] - a_[1] * c_[0]) or 1
                while len(g) < want and i + len(g) < len(hs):
                    nb, last = hs[i + len(g)], g[-1]
                    cl = np.asarray(last["poly"], float).mean(0); cn = np.asarray(nb["poly"], float).mean(0)
                    if ((nb["role"] or "").startswith("物置") or abs(nb["floors"] - g[0]["floors"]) > 1
                            or max(area(nb), area(g[0])) / min(area(nb), area(g[0])) > 2.0 or np.hypot(*(cl - cn)) > 16): break
                    g.append(nb)
            gr = random.Random(zlib.crc32((g[0]["id"] + "grp").encode()))
            old = gr.random() < (0.15 if len(g) >= 3 else 0.4)      # 建売은 대부분 새 집
            d = dict(seed=zlib.crc32(g[0]["id"].encode()), old=old, wall=wchoice(gr, WALLS_OLD_W if old else WALLS_NEW_W, prev_wall), wood=gr.choice(WOOD_OLD),
                     roof=gr.choice(ROOFS_OLD if old else ROOFS_NEW), hood=gr.random() < 0.4, small_wall=gr.choice(WALLS_SMALL), small_roof=gr.choice(ROOFS_SMALL), group=ngroup)
            prev_wall = d["wall"]
            for b in g: design[b["id"]] = d
            ngroup += 1; sizes.append(len(g)); i += len(g)
    return design, sizes


def main():
    m = Mesh(); stats = {}; tops = {}
    houses = [b for b in D["buildings"] if b["src"] == "LOT" and b["play"]]     # 플레이 범위(ZONE_v10 경계) 밖은 안 지음
    design, sizes = make_groups(houses)
    for b in houses:                       # 1차: 이웃 처마 판단에 쓸 실제 지붕 높이
        top_ = build_house(Mesh(), b, {}, design[b["id"]])
        if isinstance(top_, (int, float)): NB_TOP[b["id"]] = float(top_)
    for b in houses:
        tops[b["id"]] = round(build_house(m, b, stats, design[b["id"]]), 2)
    write_glb(os.path.join(OUT, "SM_Houses.glb"), m, {k: hexc(v) for k, v in COLORS.items()})
    import collections
    print("houses", len(tops), "groups", len(sizes), "group sizes", dict(collections.Counter(sizes)))
    print({k: stats[k] for k in sorted(stats)})

if __name__ == "__main__":
    main()
