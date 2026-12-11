"""world_v10.json → 언리얼 블록아웃용 glb 묶음(지형·길·집·담·채움).

    python3 tools/ue/make_meshes.py [world.json] [출력 폴더]
기본: docs/design/v10/world_v10.json → ue/Asagiri/Import/

좌표: 설계(x 동, y 북, z 위, m) → glTF(Y 위, 오른손, m): gx = x, gy = z, gz = -y.
언리얼 Interchange 가 glTF 를 (X=gx·100, Y=gz·100, Z=gy·100) 로 읽으므로 결과는 UE X = x·100, Y = -y·100, Z = z·100 (world.py 설명과 같음).
- 지형: geo.ground 를 0.5 m 격자로 뽑고, 채움(fills) 높이 → 걷는 길 높이 순으로 덮어 계단식 단을 만든다.
  지하·실내·다리 길은 지형을 바꾸지 않음(블록아웃 1차: 지하 길은 아직 땅에 묻혀 있음).
- 길: 마감 재질(finish.surfaces) 색으로 지형 위 2 cm 띠. 다리·실내는 두께 0.3 m 판.
- 집: 바닥 다각형을 z0..top 으로 세운 각기둥(학교·특별 건물은 색 다름).
- 담: walls 선을 높이 h, 두께 0.3 m 로.
- 플레이 범위(boundary) + CUT_MARGIN(기본 8 m) 밖의 지형·길·담·배경 건물은 만들지 않음(CUT_MARGIN=-1 이면 전부).
"""
import sys, os, json, math, struct
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "plan10"))
import geo

WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "ue/Asagiri/Import")
os.makedirs(OUT, exist_ok=True)
D = json.load(open(WJ))

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Mesh, write_glb, hexc, COL, UV_TILE


# ------------------------------------------------------------------ 1. 지형
B = np.array(D["boundary"])
X0, Y0 = math.floor(B[:, 0].min()) - 14, math.floor(B[:, 1].min()) - 14
X1, Y1 = math.ceil(B[:, 0].max()) + 14, math.ceil(B[:, 1].max()) + 14
S = 0.5

# 플레이 범위 밖 자르기(2026-12-09 사용자 결정): 경계 + CUT_MARGIN m 밖의 지형·길·담·배경 건물은 만들지 않음.
# 원경(겉껍데기 집·실루엣 산·파노라마)은 나중에 따로 → docs/design/v10/BACKDROP_v10.md. CUT_MARGIN=-1 이면 예전처럼 전부.
CUT = float(os.environ.get("CUT_MARGIN", "8"))
def near_play(px, py):
    """점(배열 가능)이 경계 안이거나 경계에서 CUT m 안이면 True."""
    px = np.asarray(px, float); py = np.asarray(py, float)
    if CUT < 0: return np.ones(np.broadcast(px, py).shape, bool)
    ins = np.zeros(np.broadcast(px, py).shape, bool); d2 = np.full(ins.shape, np.inf)
    for (ax, ay), (bx, by) in zip(B, np.roll(B, -1, 0)):
        cr = (ay > py) != (by > py)
        xi = ax + (py - ay) * (bx - ax) / (by - ay if by != ay else 1e-12)
        ins ^= cr & (px < xi)
        dx, dy = bx - ax, by - ay; L2 = max(dx * dx + dy * dy, 1e-12)
        t = np.clip(((px - ax) * dx + (py - ay) * dy) / L2, 0, 1)
        d2 = np.minimum(d2, (px - ax - t * dx) ** 2 + (py - ay - t * dy) ** 2)
    return ins | (d2 <= CUT * CUT)

# 조성 단계(tools/plan10/grade.py): 자연 → 채움 → 필지 단 → 길 → 갈림길 평판 → 옹벽 높은 쪽 띠 낮추기.
# world.py 와 같은 함수라 world_v10.json 의 retaining·pad 와 딱 맞음.
import grade
G = grade.height_grid(D)
assert (G.x0, G.y0) == (X0, Y0), "grade 격자와 make_meshes 격자 원점이 달라짐"
xs, ys, GX, GY = G.xs, G.ys, G.GX, G.GY
H, H0 = G.H, G.H0
NO_GROUND = grade.NO_GROUND

terr = Mesh(uv="world")           # 매끈한 땅 격자: 예전 월드 투영(정점 공유라 면 맞춤 투영은 휘어짐)
ny, nx = H.shape
V = np.stack([GX.ravel(), GY.ravel(), H.ravel()], 1)
ii = np.arange(ny * nx).reshape(ny, nx)
a, b, c, d = ii[:-1, :-1], ii[:-1, 1:], ii[1:, 1:], ii[1:, :-1]
# 칸마다 재질: 흙(자연) / 석축 단(채움으로 바뀐 곳) — 블록아웃이라 색만
changed = (np.abs(H - H0) > 0.05) & (G.kind >= 1)   # 다듬은 자연 땅(relax_natural)은 흙 그대로
cell_chg = changed[:-1, :-1] | changed[:-1, 1:] | changed[1:, 1:] | changed[1:, :-1]
inside = np.zeros_like(cell_chg)
from matplotlib.path import Path as MPath
cp = np.stack([(GX[:-1, :-1] + S / 2).ravel(), (GY[:-1, :-1] + S / 2).ravel()], 1)
inside = MPath(B).contains_points(cp).reshape(cell_chg.shape)
keep = near_play(cp[:, 0], cp[:, 1]).reshape(cell_chg.shape)      # 범위 밖 먼 땅은 버림
hole = G.holes[:-1, :-1] | G.holes[:-1, 1:] | G.holes[1:, 1:] | G.holes[1:, :-1]   # 굴 입구 안쪽(지형이 굴을 막지 않게)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import interior_geo as IG                                   # 특별 건물 실내(interiors_v10.json): 건물 안으로 들어온 땅 칸은 지움
hole |= IG.terrain_holes(D, G, G.bil)
# 숨은 지하 공간 입구 셋(비밀 지하 스레드 PR 44 secret.json "entrances" 와 같은 자리) — 땅 위 마감은 아래 SECRET_GATES.
# (x, y, 바닥 z, 들어가는 방향, 구멍 폭, 구멍 길이, 굴 천장 높이)
SECRET_ENT = [("②", 86.6, 187.4, 29.2, (0.24, 0.97), 1.3, 2.9, 2.3),      # 무너진 物置 마루 밑 돌계단(石出し口)
              ("①", 130.0, 189.7, 29.4, (0.14, 0.99), 1.5, 3.2, 2.25),    # HID00 우물 옆 法面 철문(大正 배수지 점검구)
              ("④", 96.5, 211.8, 30.9, (0.0, 1.0), 1.2, 1.2, 0.0)]       # 末社 뒤 돌뚜껑(縦坑)
for _nm, _x, _y, _z, _d, _w, _L, _hc in SECRET_ENT:
    _d = np.asarray(_d, float); _d /= np.linalg.norm(_d); _n = np.array([-_d[1], _d[0]])
    _rel = cp - [_x, _y]; _al = _rel @ _d; _ac = _rel @ _n
    _m = (np.abs(_ac) <= _w / 2) & (_al >= (-_L / 2 if _nm == "④" else -0.1)) & (_al <= (_L / 2 if _nm == "④" else _L))
    if _nm == "①":     # 法面 굴: 땅이 굴 천장(+0.4)보다 낮은 칸만(그 뒤는 흙 지붕)
        _idx = np.flatnonzero(_m.reshape(-1)); _zc = np.array([float(G.bil(*cp[i_])) for i_ in _idx]); _flr = _z - 0.41 * np.clip(_al.reshape(-1)[_idx], 0, None)
        _keep = _zc < _flr + _hc + 0.4; _mm = np.zeros(_m.size, bool); _mm[_idx[_keep]] = True; _m = _mm
    hole |= _m.reshape(hole.shape)
inside &= ~hole; keep &= ~hole
# 45° 넘는 칸 = 법면(法面: 모르타르 뿜칠·풀 덮개). 벽 몸통 밑에 숨는 칸도 있지만 보이는 곳은 맨흙이 아니게.
dzc = np.maximum.reduce([np.abs(H[:-1, :-1] - H[1:, 1:]), np.abs(H[:-1, 1:] - H[1:, :-1])]) / (S * 1.414)
steep = (dzc > 1.0) & inside
# 외톨이 칸 솎기(사용자 핀 "혼자 풀"): 흙/석축단 칸이 둘레 8칸 중 같은 것 1칸 이하면 둘레 다수로 바꿈(두 번)
for _ in range(2):
    gr = (inside & ~cell_chg & ~steep).astype(np.int8); tr = (inside & cell_chg & ~steep).astype(np.int8)
    def _n8(m):
        p = np.pad(m, 1); return sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx]
                                     for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx)
    ng, nt = _n8(gr), _n8(tr)
    cell_chg = (cell_chg & ~((tr == 1) & (nt <= 1) & (ng >= 4))) | ((gr == 1) & (ng <= 1) & (nt >= 4))
for name, m in (("T_ground", inside & ~cell_chg & ~steep), ("T_terrace", inside & cell_chg & ~steep), ("T_norimen", steep), ("T_outside", ~inside & keep)):
    q = np.stack([a[m], b[m], c[m], d[m]], 1)
    I = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    terr.grid(name, V, I)
# 쓰지 않는 정점이 재질마다 복사되므로 재질별로 압축
for name, (Vl, Il) in list(terr.parts.items()):
    Iv = np.asarray(Il); u, inv = np.unique(Iv, return_inverse=True)
    terr.parts[name] = (np.asarray(Vl)[u].tolist(), inv.tolist())
write_glb(os.path.join(OUT, "SM_Terrain.glb"), terr,
          {"T_ground": hexc("#7d8b5a"), "T_terrace": hexc("#a39b86"), "T_norimen": hexc("#8f8b80"), "T_outside": hexc("#55603f")})
np.save(os.path.join(OUT, "height.npy"), H.astype(np.float32))
json.dump(dict(x0=X0, y0=Y0, step=S, nx=nx, ny=ny), open(os.path.join(OUT, "height.json"), "w"))

def hz(x, y):
    return G.bil(x, y)

# ------------------------------------------------------------------ 2. 길 띠
FIN = D["finish"]
# 미리보기 색(언리얼에선 ue_dress.py 가 재질 칸 이름으로 바꿔 끼움 → 여기 색은 사진 확인용). 실제와 비슷한 톤으로.
MC = {"asphalt": "#5a5a5c", "asphalt_patch": "#6c6c6c", "asphalt_old": "#7a766e", "color_asphalt": "#8a5a4e", "conc_ring": "#a9a59c",
      "conc_plain": "#b8b4aa", "conc_stair": "#b4b0a6", "conc_wet": "#7d8580", "conc_stair_wet": "#8a8f8a", "ishidan": "#a39a88",
      "ishidan_moss": "#7f8a66", "ishidatami": "#9c9484", "interlocking": "#a88f7c", "station_tile": "#9aa3a6", "steel_deck": "#6f7a84",
      "steel_ladder": "#4e565e", "roof_sheet": "#7f6a5c", "indoor": "#c2b8a8", "dirt_trail": "#8a7a5e", "dirt_steps": "#76674e"}
PW = {P["id"]: P for P in D["paths"]}
_ORDER_INV = {k: PW.get(pid, {}) for pid, k in G.order.items()}
roads = Mesh()

def _dense(pts, step=0.5):
    seg = []
    for p, q in zip(pts, pts[1:]):
        n = max(1, int(np.hypot(*(q[:2] - p[:2])) / step))
        for k in range(n): seg.append(p + (q - p) * k / n)
    seg.append(pts[-1]); return np.asarray(seg)

_NOFLOOR = ("tunnel", "ustair", "indoor", "through")
def _owner_ok(mid, me):
    """이 칸을 다른 길이 차지했으면 안 그림 — 단, 그 길이 땅 띠를 안 그리는 굴·실내 길이면 그림(걷기 검사 2026-12-09: L26 이 T4 위에서 구멍)."""
    o = G.owner_at(mid[0], mid[1])
    if o in (me, -1): return True
    P_ = _ORDER_INV.get(o)
    return P_ is not None and P_.get("kind") in _NOFLOOR
def ribbon(m, mat, pts, w, lift=0.03, thick=0.0, mode="path", me=None):
    """길 띠. mode: path = 길 높이 그대로(조성 격자가 길 밑을 길 높이로 맞춰 둠) / drape = 땅을 따라 덮음(비공식 길) / flat = 다리·역(두께).
    me = 조성 격자에서 이 길의 번호: 다른 길이 덮은 칸(갈림·겹침)에서는 이 띠를 그리지 않음(띠끼리 떠서 겹치지 않게)."""
    pts = np.asarray(pts, float)
    if len(pts) < 2: return
    seg = _dense(pts)
    L, R = [], []
    for k in range(len(seg)):
        p0 = seg[max(k - 1, 0)]; p1 = seg[min(k + 1, len(seg) - 1)]
        t = p1[:2] - p0[:2]; t /= max(np.hypot(*t), 1e-9); n = np.array([-t[1], t[0]])
        z = seg[k][2]
        l = seg[k][:2] + n * w / 2; r = seg[k][:2] - n * w / 2
        # drape: 가운데 땅 높이로 가로는 평평하게(옆 비탈을 가로지르는 샛길은 비탈을 깎아 만든 평평한 발판 — 기운 띠는 50° 넘으면 못 걸음)
        zl = zr = (hz(*seg[k][:2]) if mode == "drape" else z)
        L.append((l[0], l[1], zl + lift)); R.append((r[0], r[1], zr + lift))
    nk = near_play(seg[:, 0], seg[:, 1])
    for k in range(len(seg) - 1):
        if not (nk[k] or nk[k + 1]): continue          # 범위 밖 토막
        if me is not None:
            mid = (seg[k] + seg[k + 1]) / 2
            if not _owner_ok(mid, me): continue
        if IG.ribbon_skip(*((seg[k][:2] + seg[k + 1][:2]) / 2)): continue      # 실내 계단 출구 구멍(광장 귀퉁이 등)
        if mode == "drape":                            # 땅 절벽을 타고 세로로 선 띠(벽처럼 보임) → 그 토막은 안 그림(사다리·손잡이는 climbs 에서)
            run = np.hypot(*(seg[k + 1][:2] - seg[k][:2])); rise = abs((L[k + 1][2] + R[k + 1][2]) - (L[k][2] + R[k][2])) / 2
            if rise > max(run, 1e-6) * 1.0: continue
        m.quad(mat, R[k], R[k + 1], L[k + 1], L[k])
        if thick:
            lo = lambda p: (p[0], p[1], p[2] - thick)
            m.quad(mat, lo(L[k]), lo(L[k + 1]), lo(R[k + 1]), lo(R[k]))
            m.quad(mat, L[k], L[k + 1], lo(L[k + 1]), lo(L[k]))
            m.quad(mat, lo(R[k]), lo(R[k + 1]), R[k + 1], R[k])

def qo(m, mat, a, b, c, d, out):
    """사각형 a b c d 를 out 방향이 앞면이 되게."""
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: a, b, c, d = d, c, b, a
    m.quad(mat, a, b, c, d)

def box_q(m, mat, a, b, w, z_top, z_bot):
    """a→b 방향 길이, 폭 w 인 상자(윗면 z_top). 계단 디딤판·현관 계단."""
    a = np.asarray(a[:2], float); b = np.asarray(b[:2], float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-4: return
    t = d / L; nv = np.array([-t[1], t[0]]); n = nv * w / 2
    A, B_, C, Dd = a + n, b + n, b - n, a - n
    T = lambda p: (float(p[0]), float(p[1]), float(z_top)); Bo = lambda p: (float(p[0]), float(p[1]), float(z_bot))
    t3 = np.array([t[0], t[1], 0.0]); n3 = np.array([nv[0], nv[1], 0.0])
    qo(m, mat, T(A), T(B_), T(C), T(Dd), np.array([0, 0, 1.0]))
    qo(m, mat, Bo(A), Bo(Dd), T(Dd), T(A), -t3)
    qo(m, mat, Bo(B_), Bo(C), T(C), T(B_), t3)
    qo(m, mat, Bo(A), Bo(B_), T(B_), T(A), n3)
    qo(m, mat, Bo(Dd), Bo(C), T(C), T(Dd), -n3)

def stairs(m, mat, pts, w, rise=0.165, me=None, chan=None):
    """계단 길: 경사로 대신 디딤판(한 단 약 16.5 cm). 디딤판 밑은 경사면 아래까지 채움.
    chan = 계단 옆 물길(階段側溝) 선 → 그쪽 디딤판을 STAIR_CUT 만큼 줄여 홈 자리를 비움(drain_geo.stair_channel)."""
    pts = np.asarray(pts, float)
    C = np.asarray(chan, float)[:, :2] if chan is not None and len(chan) else None
    for p, q in zip(pts, pts[1:]):
        dz = q[2] - p[2]; Lh = np.hypot(*(q[:2] - p[:2]))
        if Lh < 1e-3: continue
        if abs(dz) < 0.25:
            ribbon(m, mat, [p, q], w, lift=0.03, me=me); continue
        n = max(1, int(round(abs(dz) / rise)))
        for i in range(n):
            a = p + (q - p) * (i / n); b = p + (q - p) * ((i + 1) / n)
            mid = (a + b) / 2
            if not near_play([mid[0]], [mid[1]])[0]: continue
            if me is not None and not _owner_ok(mid, me): continue
            top = max(a[2], b[2])      # 디딤판 윗면 = 그 단의 높은 끝
            ww, sh = w, np.zeros(2)
            if C is not None:                                   # 물길 쪽으로 STAIR_CUT 줄임
                k_ = int(np.argmin(np.hypot(C[:, 0] - mid[0], C[:, 1] - mid[1])))
                if np.hypot(*(C[k_] - mid[:2])) < w / 2 + 0.3:
                    t_ = (q - p)[:2] / Lh; n_ = np.array([-t_[1], t_[0]])
                    sd = 1.0 if np.dot(C[k_] - mid[:2], n_) > 0 else -1.0
                    ww = w - STAIR_CUT; sh = -n_ * sd * STAIR_CUT / 2
            a_, b_ = a[:2] + sh, b[:2] + sh
            box_q(m, mat, a_, b_, ww, top + 0.02, min(a[2], b[2]) - 0.25)
            if mat in ("R_conc_stair", "R_conc_stair_wet", "R_station_tile") and w >= 1.0:   # 미끄럼 방지 줄(낮은 쪽 끝)
                lo, hi = (a_, b_) if a[2] < b[2] else (b_, a_); d_ = hi - lo; d_ = d_ / (np.linalg.norm(d_) or 1)
                e0 = (lo + hi) / 2 - d_ * (np.linalg.norm(hi - lo) / 2 - 0.05)
                box_q(m, "R_nosing", e0 - d_ * 0.03, e0 + d_ * 0.03, ww - 0.1, top + 0.026, top + 0.02)

STAIR_KINDS = {"stair", "sando"}
STAIR_CUT = 0.31                     # 계단 옆 물길 자리(홈 0.22 + 벽)
CHAN = {}
for _d in D.get("drains", []):
    if _d["type"] == "stair_channel": CHAN.setdefault(_d["path"], []).extend(_d["pts"])
for s in FIN["surfaces"]:
    P = PW.get(s.get("path") or s.get("id")) or {}
    w = P.get("w", 2.0)
    k = P.get("kind")
    if k in ("tunnel", "ustair", "indoor", "through"): continue
    if P.get("host"): ribbon(roads, "R_" + s["mat"], s["pts"], w, lift=0.03, mode="flat"); continue   # 지붕 위·건물에 걸친 길
    me = G.order.get(P.get("id"))
    if k in STAIR_KINDS: stairs(roads, "R_" + s["mat"], s["pts"], w, me=me, chan=CHAN.get(P.get("id"))); continue
    if P.get("id") == "X1": stairs(roads, "R_steel_deck", s["pts"], w, rise=0.19); continue      # 跨線橋: 철 디딤판(아래 X1_bridge 가 뼈대)
    ribbon(roads, "R_" + s["mat"], s["pts"], w, lift=0.03, thick=(0.35 if k in ("bridge", "station") else 0.0),
           mode="flat" if k in ("bridge", "station") else "path", me=me)
# X1 跨線橋 뼈대(2026-12-11): 디딤판·층계참은 위 stairs. 여기선 층계참·상판 밑 철판(두께 0.25) + 보, 각 기둥(H형 대신 0.25 각관)을
# 땅까지 4 m 안팎 간격, 계단 옆판(ささら桁), 선로 위 상판 양옆 가림판(높이 1.8 m, 투석 방지) — 나머지 난간은 finish 의 bridge_rail.
def X1_bridge():
    P = PW.get("X1")
    if not P: return
    pts = np.asarray(P["pts"], float); w = P["w"]; mat = "X_ladder"
    try:
        sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "plan10")); import rail as _rail
        ry = lambda x: float(_rail.y_of(x)[0])
    except Exception:
        ry = lambda x: geo.RAIL_Y(x)
    cols = []
    for p, q in zip(pts, pts[1:]):
        d = q[:2] - p[:2]; Lh = float(np.linalg.norm(d))
        if Lh < 1e-3: continue
        t = d / Lh; n = np.array([-t[1], t[0]])
        if abs(q[2] - p[2]) < 0.25:              # 층계참·상판: 밑판 + 양옆 보
            z = p[2]
            if z < 2.0: continue
            box_q(wm, mat, p[:2] - t * 0.1, q[:2] + t * 0.1, w + 0.1, z - 0.02, z - 0.27)
            for sg in (-1, 1):
                box_q(wm, mat, p[:2] + n * sg * (w / 2 + 0.05) - t * 0.1, q[:2] + n * sg * (w / 2 + 0.05) + t * 0.1, 0.1, z + 0.08, z - 0.45)
            over = [s_ for s_ in np.arange(0, Lh, 0.5) if abs((p[1] + t[1] * s_) - ry(p[0] + t[0] * s_)) < 4.5]
            if over:                              # 선로 위 가림판(양옆, 바닥 + 0.1 ~ 1.9)
                a_ = p[:2] + t * max(0.0, over[0] - 0.5); b_ = p[:2] + t * min(Lh, over[-1] + 0.5)
                for sg in (-1, 1):
                    box_q(wm, mat, a_ + n * sg * (w / 2 + 0.08), b_ + n * sg * (w / 2 + 0.08), 0.04, z + 1.9, z + 0.1)
            s_ = 0.0
            while s_ <= Lh + 1e-6:
                c = p[:2] + t * s_
                if abs(c[1] - ry(c[0])) > 2.2: cols.append((c, z, n, t))      # 기둥(차량 한계 밖만)
                s_ += 4.0 if Lh > 4.0 else Lh
        else:                                     # 계단 옆판(두 장, 디딤판 따라 기움)
            for sg in (-1, 1):
                for f0 in np.arange(0, 1, 0.1):
                    a = p + (q - p) * f0; b = p + (q - p) * (f0 + 0.1)
                    box_q(wm, mat, a[:2] + n * sg * (w / 2 + 0.05), b[:2] + n * sg * (w / 2 + 0.05), 0.08, max(a[2], b[2]) + 0.12, min(a[2], b[2]) - 0.35)
            hi = p if p[2] > q[2] else q
            if hi[2] > 3.0: cols.append((hi[:2], hi[2], n, t))
    seen = []
    for c, z, n, t in cols:
        if any(np.linalg.norm(c - o) < 1.5 for o in seen): continue
        seen.append(c)
        for sg in (-1, 1):
            q = c + n * sg * (w / 2 + 0.12)
            g = hz(*q)
            if g > z - 0.6: continue
            box_q(wm, mat, q - t * 0.12, q + t * 0.12, 0.24, z - 0.27, g - 0.6)              # 각관 기둥
            box_q(wm, "W_portal", q - t * 0.3, q + t * 0.3, 0.6, g + 0.15, g - 0.6)          # 기초
    # 기둥 사이 가새(층계참 밑 X 자 대신 가로 띠 한 줄, 블록아웃)
# (X1_bridge() 는 wm 이 생긴 뒤 _secret_gates 옆에서 부름)
# 길바닥 디테일(아스팔트 길): 바깥 흰 선(外側線, 가장자리 0.45 m 안), 넓은 길 가운데 선, 맨홀(약 24 m 마다),
# 보수 자국(땜질 아스팔트 조각), 밟아 닳은 줄눈 대신 실금 메움(검은 줄). 결정적(길 id 로 씨앗).
ASPH = {"asphalt", "asphalt_patch", "asphalt_old", "color_asphalt"}
def _offset(pts, d):
    seg = _dense(np.asarray(pts, float), 0.5); out = []
    for k in range(len(seg)):
        p0 = seg[max(k - 1, 0)]; p1 = seg[min(k + 1, len(seg) - 1)]
        t = p1[:2] - p0[:2]; t /= max(np.hypot(*t), 1e-9); n = np.array([-t[1], t[0]])
        out.append((seg[k][0] + n[0] * d, seg[k][1] + n[1] * d, seg[k][2]))
    return np.asarray(out)
def _sub(pts, a, b):
    """선(pts)의 a..b m 구간."""
    seg = _dense(np.asarray(pts, float), 0.25); L = np.r_[0, np.cumsum(np.hypot(*(np.diff(seg[:, :2], axis=0).T)))]
    k = (L >= a) & (L <= b)
    return seg[k] if k.sum() >= 2 else None
for s in FIN["surfaces"]:
    P = PW.get(s.get("path") or s.get("id")) or {}
    w = P.get("w", 2.0); k = P.get("kind")
    if s["mat"] not in ASPH or k in STAIR_KINDS or k in ("tunnel", "ustair", "indoor", "through", "bridge", "station") or P.get("host"): continue
    me = G.order.get(P.get("id")); pts = np.asarray(s["pts"], float)
    Ltot = float(np.sum(np.hypot(*(np.diff(pts[:, :2], axis=0).T))))
    if Ltot < 3: continue
    rng_ = np.random.default_rng(sum(map(ord, str(P.get("id", s.get("id"))))) * 7 + len(pts))
    if w >= 2.4:                                                      # 좁은 생활도로도 바깥 선은 흔함
        for sd in (1, -1): ribbon(roads, "R_line_white", _offset(pts, sd * (w / 2 - 0.45)), 0.15, lift=0.045, me=me)
    if w >= 5.0:
        for a in np.arange(1.0, Ltot - 3, 8.0):                     # 가운데 점선(5 m 칠 + 3 m 빔)
            q = _sub(pts, a, a + 5.0)
            if q is not None: ribbon(roads, "R_line_white", q, 0.15, lift=0.045, me=me)
    for a in np.arange(rng_.uniform(4, 14), Ltot - 2, 24.0):        # 맨홀
        q = _sub(pts, a, a + 0.6)
        if q is None: continue
        c = q[len(q) // 2]; off = rng_.uniform(-0.25, 0.25) * max(w - 1.6, 0)
        nn = q[-1][:2] - q[0][:2]; nn = np.array([-nn[1], nn[0]]) / max(np.hypot(*nn), 1e-9); cc = c[:2] + nn * off
        if not near_play([cc[0]], [cc[1]])[0]: continue
        if me is not None and G.owner_at(cc[0], cc[1]) not in (me, -1): continue
        ring = [(cc[0] + 0.32 * np.cos(2 * np.pi * i / 12), cc[1] + 0.32 * np.sin(2 * np.pi * i / 12), c[2] + 0.05) for i in range(12)]
        for i in range(1, 11): roads.tri("R_manhole", ring[0], ring[i], ring[i + 1])
    for _ in range(int(Ltot / 14)):                                  # 땜질 자국(길 따라 길쭉한 조각)
        a = rng_.uniform(0, max(Ltot - 4, 0.1)); q = _sub(pts, a, a + rng_.uniform(1.2, 4.0))
        if q is None: continue
        ribbon(roads, "R_asphalt" if s["mat"] != "asphalt" else "R_asphalt_patch", _offset(q, rng_.uniform(-0.3, 0.3) * max(w - 1.5, 0)), rng_.uniform(0.6, min(1.8, w * 0.6)), lift=0.04, me=me)
    for _ in range(int(Ltot / 9)):                                   # 실금 메움(검은 가는 줄, 비스듬히)
        a = rng_.uniform(0, max(Ltot - 3, 0.1)); q = _sub(pts, a, a + rng_.uniform(0.8, 2.5))
        if q is None: continue
        o0, o1 = rng_.uniform(-0.4, 0.4, 2) * w
        line = np.asarray([_offset(q, o0)[0], _offset(q, o1)[-1]])
        ribbon(roads, "R_tar", line, 0.05, lift=0.042, me=me)
for P in D["paths"]:
    if P["src"] == "INF":
        ribbon(roads, "R_informal" if P.get("purpose") != "roji" else "R_roji", P["pts"], max(P["w"], 0.8), lift=0.04 if P.get("purpose") != "roji" else 0.07,   # 路地 포장은 땅이 비집고 나오지 않게 조금 더 띄움
               thick=0.0 if P.get("host") else 0.6, mode="path" if P.get("host") else "drape")          # 지붕 위 자리는 지붕 높이 그대로
    elif P["kind"] in ("bridge",) and P["src"] == "SCH":
        for q in IG.clip_outside(D, P["pts"]):                       # 실내 건물 안 토막은 층 판이 바닥(겹쳐 깜빡이지 않게)
            ribbon(roads, "R_school_bridge", q, P["w"], lift=0.0, thick=0.35, mode="flat")
# 비공식 길 오르막 발판(걷기 검사 2026-12-09): 땅을 덮은 띠가 35°보다 가파른 곳은 게임 캐릭터(오를 수 있는 비탈 50°·턱 0.48 m·
# 턱오르기 1.28 m)로 못 오름 → 일본 뒷산 샛길처럼 枕木·말뚝 흙계단(土留め階段, 한 단 약 22 cm)을 놓고,
# 계단이 설 수 없을 만큼 선 곳(기울기 60° 넘음)은 높이 1.28 m 넘으면 쇠 사다리. 벽 틈의 climbs 가 이미 있으면 건너뜀.
AIDS = dict(steps=0, ladders=0)
CL_AT = [np.asarray(c["at"][:2], float) for c in D.get("climbs", [])]
def _climb_stair(m, top_xy, t, z_lo, h, w=0.8):
    """옹벽·단을 오르는 좁은 돌계단(사다리 대신): 윗단 가장자리(top_xy)에서 아래쪽(−t)으로 단 0.2 m·디딤 0.25 m 만큼 늘려 놓음.
    일본 뒷골목 擁壁 옆 階段 꼴. 맨 윗단은 윗단 땅에 0.35 m 걸침."""
    # 2026-12-11 검수: 단마다 몸통이 0.45 m 만 내려가 옆에서 톱니 띠(쐐기)로 보였음 → 단마다 아래 땅(z_lo − 0.3)까지 채운 덩어리.
    n = max(1, int(np.ceil(h / 0.2))); tread = 0.25
    mat = "W_steps" if m is not roads else "R_dirt_steps"
    t = np.asarray(t, float)
    for i in range(n):
        a = top_xy - t * (tread * (n - i)); b = a + t * tread
        if i == n - 1: b = top_xy + t * 0.35                      # 맨 윗단은 윗단 땅에 걸침
        box_q(m, mat, a, b, w, z_lo + h * (i + 1) / n + 0.02, z_lo - 0.3)
for P in D["paths"]:
    if P["src"] != "INF" or P.get("host"): continue
    seg = _dense(np.asarray(P["pts"], float), 0.25)
    if not near_play(seg[:, 0], seg[:, 1]).any(): continue
    zs = np.array([hz(q[0], q[1]) for q in seg])
    run = np.hypot(*(np.diff(seg[:, :2], axis=0).T)); rise = np.diff(zs)
    steep = np.abs(rise) > np.maximum(run, 1e-6) * 0.7
    k = 0
    while k < len(steep):
        if not steep[k]: k += 1; continue
        k1 = k
        while k1 + 1 < len(steep) and steep[k1 + 1]: k1 += 1
        a, b = seg[k].copy(), seg[k1 + 1].copy(); a[2], b[2] = zs[k], zs[k1 + 1]
        lo, hi = (a, b) if a[2] < b[2] else (b, a)
        H_ = hi[2] - lo[2]; L_ = float(np.hypot(*(hi[:2] - lo[:2])))
        k = k1 + 1
        if H_ < 0.45 or any(np.linalg.norm(cp - (a[:2] + b[:2]) / 2) < 1.5 for cp in CL_AT): continue
        if H_ <= L_ * 1.7:              # 흙계단: 위·아래로 0.3 m 씩 늘려 땅에 묻음
            t = (hi[:2] - lo[:2]) / max(L_, 1e-6)
            lo2 = np.r_[lo[:2] - t * 0.3, lo[2]]; hi2 = np.r_[hi[:2] + t * 0.3, hi[2]]
            # 路地(포장 골목)는 흙·통나무 계단이 어울리지 않음(검수 2026-12-11 ROJI00 "통나무 조각") → 콘크리트 단
            stairs(roads, "R_conc_stair" if P.get("purpose") == "roji" else "R_dirt_steps", [lo2, hi2], max(P["w"], 0.8), rise=0.22); AIDS["steps"] += 1
        elif H_ > 1.28:                 # 거의 선 곳: 사다리 대신(사용자 2026-12-10 주거·공공 사다리 금지) 아래쪽으로 늘린 돌계단
            t = (hi[:2] - lo[:2]) / max(L_, 1e-6) if L_ > 1e-3 else np.array([1.0, 0.0])
            _climb_stair(roads, hi[:2], t, lo[2], H_, max(P["w"], 0.8)); AIDS["steps"] += 1
# 지붕 위 자리(ROOF): 골목에서 처마까지 오르는 발판 — 벽에 붙은 에어컨 실외기·블록 받침(높이 = 오를 높이의 절반, 0.45 m 까지)
BP = {b["id"]: b for b in D["buildings"]}
for P in D["paths"]:
    if P["src"] != "INF" or not P.get("host") or P["host"] not in BP: continue
    a, b = np.asarray(P["pts"][0], float), np.asarray(P["pts"][-1], float)
    if not near_play([a[0]], [a[1]])[0]: continue
    poly = np.asarray(BP[P["host"]]["poly"], float); t = (b[:2] - a[:2]) / max(np.linalg.norm(b[:2] - a[:2]), 1e-6)
    s_ = 0.0
    from matplotlib.path import Path as _MP
    _pp = _MP(poly)
    while s_ < np.linalg.norm(b[:2] - a[:2]) and not _pp.contains_point(tuple(a[:2] + t * s_)): s_ += 0.05
    c = a[:2] + t * (s_ - 0.75)                       # 벽에서 0.75 m 앞(처마 끝 밑)
    h = min(0.45, max(0.2, (b[2] - a[2]) / 2))
    box_q(roads, "X_ac_step", c - t * 0.3, c + t * 0.3, 0.8, a[2] + h, a[2] - 0.1); AIDS["roof_steps"] = AIDS.get("roof_steps", 0) + 1
print("비공식 오르막 발판", AIDS)
rc = {"R_" + k: hexc(v) for k, v in MC.items()}
rc.update({"X_ladder": hexc("#5b6168"), "X_ac_step": hexc("#d6d4cc"), "R_nosing": hexc("#d9b44a"), "R_line_white": hexc("#e8e6df"), "R_manhole": hexc("#3e3f40"), "R_tar": hexc("#1e1e1f"), "R_informal": hexc("#9a8a70"), "R_roji": hexc("#8f877a"), "R_school_bridge": hexc("#b0b8c4")})
write_glb(os.path.join(OUT, "SM_Paths.glb"), roads, rc)

# ------------------------------------------------------------------ 3. 집
bm = Mesh()
IG.setup(Mesh(), hz)
def prism(m, mat, poly, z0, z1):
    P = [tuple(p) for p in poly]
    # 반시계 정렬
    A = sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))
    if A < 0: P = P[::-1]
    for i in range(len(P)):
        p, q = P[i], P[(i + 1) % len(P)]
        m.quad(mat, (*p, z0), (*q, z0), (*q, z1), (*p, z1))
    for i in range(1, len(P) - 1):
        m.tri(mat, (*P[0], z1), (*P[i], z1), (*P[i + 1], z1))
        m.tri(mat, (*P[0], z0), (*P[i + 1], z0), (*P[i], z0))
def bmat(b):
    r = b["role"] or ""
    if b["src"] == "BLD" and r == "school": return "B_school"
    if "roji_screen" in r: return "B_screen"
    if r.startswith("物置") or "pocket" in r: return "B_small"
    if r.startswith("hang"): return "B_hang"
    if b["src"] == "BLD": return "B_special"
    return "B_house"
# 특별 건물(관통·반지하·지붕 길·학교·역·사진관) 블록아웃: 층마다 벽·층 띠·창·지붕 + **길이 닿는 자리마다 문**(관통 건물은 아래 골목 1F 문 + 위 골목 윗층 문)
SPECIAL_STYLE = {   # id → (벽 재질, 지붕: flat/gable/hip, 층 높이)
    "T1": ("B_bath", "gable", 3.2), "T2": ("B_rc", "flat", 2.9), "T3": ("B_wood_old", "gable", 2.8), "T4": ("B_mortar", "gable", 2.8),
    "T7": ("B_rc", "flat", 2.7), "T8": ("B_mortar", "gable", 2.9), "T9": ("B_wood_old", "gable", 2.9), "T10": ("B_wood", "gable", 2.9),
    "T11": ("B_wood", "gable", 2.9), "H_M2": ("B_mortar", "flat", 2.9), "H_HEIGHTS": ("B_mortar", "gable", 2.8), "H_PHOTO": ("B_mortar", "gable", 3.0),
    "STATION": ("B_station", "flat", 4.0), "SCH_GYM": ("B_school", "gable", 6.0)}
SHOPS = {"T7", "T8", "T10", "H_PHOTO"}                # 1층(길 닿는 면)이 가게 앞: 통유리·차양·간판 판
# 관통 アパート(사용자 2026-12-10: 한국 빌라 같은 작은 2~3층 アパート/コーポ): T2 철근 3층, T3 木造 2층(文化住宅), T4 철골 コーポ 2층
APARTS = {"T2", "T3", "T4", "T8", "H_HEIGHTS"}     # T8 = 1층 가게 + 2층 셋집, H_HEIGHTS = 옛 창고 지붕 사다리 자리 ハイツ(1F +17 앞, 2F 옆 階段路地 쪽)
APART_DOORS = []
# 세대 문 자리 표(실내 스레드 2026-12-10, 직사각형 바닥 기준): 이 건물들은 자동 줄 대신 표대로, 가장 가까운 벽 면에 붙임
APART_DOOR_TABLE = {"T3": [],                                     # 2026-12-11 실내 스레드: T3 中廊下·T4 階段室 → 세대 문은 전부 안쪽(겉은 관통 길 문만)
                    "T4": [],
                    "T8": [(216.75, 91.37, 1.8), (216.75, 97.95, 4.63)],
                    "H_HEIGHTS": [(214.06, 134.05, 17.0), (216.14, 135.05, 17.0), (217.7, 145.25, 19.8)]}   # 1F 앞 두 집 + 2F 共用 현관(옆 階段路地 층계참)    # T8 셋방 전용 문(1F 남쪽)·2F 뒷문(横丁), 2026-12-10 계단실 분리                                     # 세대 문 자리(실내 스레드가 세대 칸막이를 맞춤) → apart_doors.json
CUR_BLD = [None]
SIGNS = []                                                 # 간판 판 자리(글씨는 언리얼에서 그림으로 붙임: tools/ue/live/signs.py)
def fbox(m, mat, p_, t, nrm, u0, u1, o0, o1, z0, z1):
    """벽면 기준 상자: 가로 u0..u1, 바깥으로 o0..o1, 높이 z0..z1."""
    if mat == "B_sign":
        cc = p_ + t * (u0 + u1) / 2 + nrm * o1
        SIGNS.append({"bld": CUR_BLD[0], "c": [round(float(cc[0]), 3), round(float(cc[1]), 3), round((z0 + z1) / 2, 3)],
                      "n": [round(float(nrm[0]), 4), round(float(nrm[1]), 4)], "w": round(u1 - u0, 3), "h": round(z1 - z0, 3)})
    o = (o0 + o1) / 2
    box_q(m, mat, p_ + t * u0 + nrm * o, p_ + t * u1 + nrm * o, o1 - o0, z1, z0)
def window(m, p_, t, nrm, u, ww, wz0, wz1, mull=True):
    """창: 유리(조금 들어감) + 틀 4변(튀어나옴) + 창턱 + 가운데 세로살."""
    facepanel(m, "B_glass", p_, p_ + t, nrm, u - ww / 2, u + ww / 2, wz0, wz1, 0.005)
    f = 0.06
    fbox(m, "B_frame", p_, t, nrm, u - ww / 2 - f, u + ww / 2 + f, 0, 0.07, wz1, wz1 + f)
    fbox(m, "B_frame", p_, t, nrm, u - ww / 2 - f, u - ww / 2, 0, 0.07, wz0, wz1)
    fbox(m, "B_frame", p_, t, nrm, u + ww / 2, u + ww / 2 + f, 0, 0.07, wz0, wz1)
    fbox(m, "B_band", p_, t, nrm, u - ww / 2 - 0.1, u + ww / 2 + 0.1, 0, 0.14, wz0 - 0.07, wz0)
    if mull and ww > 0.9: fbox(m, "B_frame", p_, t, nrm, u - 0.02, u + 0.02, 0, 0.04, wz0, wz1)
def _ccw(P):
    A = sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))
    return P if A > 0 else P[::-1]
def facepanel(m, mat, p, q, nrm, u0, u1, z0, z1, off):
    t = (q - p) / (np.linalg.norm(q - p) or 1)
    a = p + t * u0 + nrm * off; b = p + t * u1 + nrm * off
    qo(m, mat, (a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1), np.array([nrm[0], nrm[1], 0.0]))
def _gaps(a, b, cuts):
    """a..b 구간에서 cuts(u0,u1) 를 뺀 조각들."""
    out = [(a, b)]
    for c0, c1 in sorted(cuts):
        nxt = []
        for x0, x1 in out:
            if c1 <= x0 or c0 >= x1: nxt.append((x0, x1)); continue
            if c0 > x0: nxt.append((x0, c0))
            if c1 < x1: nxt.append((c1, x1))
        out = nxt
    return out
ROOF_RAILS = []
def special(m, b):
    CUR_BLD[0] = b["id"]
    P = [np.asarray(v, float) for v in _ccw([tuple(v) for v in b["poly"]])]; n = len(P); c = np.mean(P, 0)
    mat, roof, fh = SPECIAL_STYLE.get(b["id"], ("B_school", "flat", 3.4) if b["role"] == "school" else ("B_special", "flat", 3.0))
    hollow = b["id"] in IG.IDS                              # 실내가 있는 건물(interior_geo): 속 빈 벽 + 층 판 + 계단
    FH0 = None
    z0, top = float(b["z0"]), (IG.top_of(b) if hollow else float(b["top"]))
    zr = top - (0.0 if roof == "flat" else 1.6)            # 벽 꼭대기(박공·우진각은 지붕이 그 위)
    OPN = {}                                               # 겉벽 구멍(실내 건물): 변 k → [(u0, u1, z0, z1, 종류)]
    LV = IG.levels(b, z0, zr, fh) if hollow else [z0 + f * fh for f in range(max(1, int((zr - z0) / fh)))]
    if not hollow: prism(m, mat, [tuple(v) for v in P], z0 - 0.6, zr)
    # 문: 이 건물에 닿는 길 끝점
    doors = []
    for Q in ([] if hollow else D["paths"]):
        if Q["kind"] in ("tunnel", "ustair") and Q.get("host") != b["id"]: continue
        for e in (Q["pts"][0], Q["pts"][-1]):
            e = np.asarray(e, float)
            if not (z0 - 0.6 <= e[2] <= zr): continue
            for k in range(n):
                p_, q_ = P[k], P[(k + 1) % n]; d = q_ - p_; L = np.linalg.norm(d)
                u = float(np.clip((e[:2] - p_) @ d / (L * L), 0.05, 0.95)); fp = p_ + d * u
                if np.linalg.norm(fp - e[:2]) < 1.3: doors.append((k, u * L, float(e[2]), Q["w"])); break
    if hollow:                                             # 실내 건물: 길이 겉벽을 지나는 자리마다 문(층 높이에 맞춤)
        doors = [(d["k"], d["u"], IG.snap_door_z(b, d["z"], LV), d["w"]) for d in IG.crossings(b, P, D, LV[0], zr)]
        for k_, u0_, u1_, za_, zb_ in IG.portals(b, P): OPN.setdefault(k_, []).append((u0_, u1_, za_, zb_, "door"))   # 표 portals(역 1F 선로 구멍 등): 벽 구멍, 띠·창 안 붙임
    doorz = {}
    for k, u, z, w in doors:
        if any(k == k2 and abs(u - u2) < 1.2 and abs(z - z2) < 1.0 for k2, u2, z2, _ in doorz.get("l", [])): continue
        doorz.setdefault("l", []).append((k, u, z, w))
    for k in range(n):
        p_, q_ = P[k], P[(k + 1) % n]; d = q_ - p_; L = float(np.linalg.norm(d))
        if L < 1.0: continue
        t = d / L; nrm = np.array([t[1], -t[0]])
        if (c - (p_ + q_) / 2) @ nrm > 0: nrm = -nrm
        mydoors = [(u, z, w) for kk, u, z, w in doorz.get("l", []) if kk == k]
        for u, z, w in mydoors:                                    # 문 + 차양
            dw = 1.6 if b["id"] in ("T1", "T3", "T10", "T11") else min(1.2, max(0.9, w * 0.7))
            dh = min(2.05, zr - z - 0.12)
            if hollow:
                dh = min(IG.door_h(b["id"], k, u, z), zr - z - 0.12)
                win = IG.win_h(b["id"], k, u)                      # 넘어 들어가는 창(표에 높이를 적은 문): 창 구멍만, 문틀·차양 없음
                if win:
                    OPN.setdefault(k, []).append((u - w / 2, u + w / 2, z, z + win, "door"))
                    continue
                if dh < 1.5: dh = zr - z + 0.3                    # 지붕(파라펫) 높이 문: 위까지 틈
                                             # 열린 문(구멍) — 땅에 묻힌 쪽(굴로 이어짐)은 겉 문틀·차양 없음
                dw = max(dw, min(w + 0.2, 2.6)) if b["role"] in ("school", "landmark") else max(dw, min(w, 1.6))
                OPN.setdefault(k, []).append((u - dw / 2, u + dw / 2, z, z + dh, "door"))
                if hz(*(p_ + t * u + nrm * 0.6)) > z + 1.2: continue
            else:
                facepanel(m, "B_door", p_, q_, nrm, u - dw / 2, u + dw / 2, z, z + 2.05, 0.03)
            if z + dh < zr: facepanel(m, "B_frame", p_, q_, nrm, u - dw / 2 - 0.08, u + dw / 2 + 0.08, z + dh, z + dh + 0.1, 0.05)
            # 문 차양: 벽 모서리 밖으로 안 나가게 자르고(모서리에 판만 떠 보이던 것, 사용자 2026-12-10 09_L26),
            #   앞 물끊기 턱 + 양 끝 받침판(삼각 받침 대신 얇은 판 두 장)
            cu0, cu1 = max(0.08, u - dw / 2 - 0.3), min(L - 0.08, u + dw / 2 + 0.3)
            if cu1 - cu0 > 0.5 and cu0 == u - dw / 2 - 0.3 and cu1 == u + dw / 2 + 0.3 and z + 2.47 < zr - 0.3:   # 처마 바로 밑 문(T4 윗길 문)은 처마가 차양 몫   # 모서리에 걸려 잘리는 차양은 아예 안 둠(판 끝만 보여 '만들다 만' 것 같음)
                fbox(m, "B_canopy", p_, t, nrm, cu0, cu1, 0.0, 0.9, z + 2.38, z + 2.45)
                fbox(m, "B_frame", p_, t, nrm, cu0, cu1, 0.87, 0.93, z + 2.33, z + 2.47)
                for ub in (cu0 + 0.03, cu1 - 0.07):
                    fbox(m, "B_frame", p_, t, nrm, ub, ub + 0.04, 0.0, 0.55, z + 2.12, z + 2.38)
        nf = max(1, int((zr - z0) / fh))
        school = b["role"] == "school"
        gz = max(hz(*(p_ + nrm * 0.5)), hz(*(q_ + nrm * 0.5)))     # 이 면 앞 땅 높이(기초가 드러나는 만큼 굽도리)
        kcut = [(o[0], o[1]) for o in OPN.get(k, []) if o[4] == "door" and abs(o[2] - z0) < 0.5] if hollow else []   # 1층 문(다리 입구 등) 문턱엔 굽도리 없음
        for g0, g1 in _gaps(-0.03, L + 0.03, kcut):
            if g1 - g0 > 0.05: fbox(m, "B_kiso", p_, t, nrm, g0, g1, 0, 0.05, min(gz, z0) - 0.3, z0 + 0.35)
        shopfront = b["id"] in SHOPS and any(abs(z - z0) < 1.0 for _, z, _ in mydoors) and L > 3.0
        if shopfront:                                              # 가게 앞: 통유리 + 차양 + 간판 판 + 셔터 통
            sz = z0 + 0.35
            for u0_, u1_ in _gaps(0.4, L - 0.4, [(u - 0.7, u + 0.7) for u, z, _ in mydoors if abs(z - z0) < 1.0]):
                if u1_ - u0_ < 0.8: continue
                facepanel(m, "B_glass", p_, q_, nrm, u0_, u1_, sz, z0 + 2.3, 0.005)
                if hollow: OPN.setdefault(k, []).append((u0_, u1_, sz, z0 + 2.3, "shop"))
                for k_ in range(int((u1_ - u0_) / 1.2) + 1):
                    uu = u0_ + min(u1_ - u0_, k_ * 1.2); fbox(m, "B_frame", p_, t, nrm, uu - 0.025, uu + 0.025, 0, 0.06, sz, z0 + 2.3)
                fbox(m, "B_frame", p_, t, nrm, u0_, u1_, 0, 0.06, z0 + 2.3, z0 + 2.36)
            # 셔터 통·차양·간판은 벽 꼭대기(zr) 안에서만: 낮은 반지하 가게(霧屋 등)는 간판이 지붕 위(광장 바닥)로 튀어나와 토막처럼 보였음
            if z0 + 2.7 <= zr + 0.02:
                fbox(m, "B_shutter", p_, t, nrm, 0.2, L - 0.2, 0, 0.25, z0 + 2.4, z0 + 2.65)
                fbox(m, "B_canopy", p_, t, nrm, 0.1, L - 0.1, 0.25, 1.1, z0 + 2.62, z0 + 2.7)
            if z0 + 3.35 <= zr + 0.02:
                fbox(m, "B_sign", p_, t, nrm, 0.5, L - 0.5, 0, 0.08, z0 + 2.75, z0 + 3.35)
        if hollow: nf = len(LV)
        for f in range(nf):                                        # 층 띠 + 창
            TDOORS = []
            zf = LV[f] if hollow else z0 + f * fh
            if hollow:
                FH0 = fh if FH0 is None else FH0
                fh = (LV[f + 1] if f + 1 < len(LV) else (IG.roof_z(b, zr) if roof == "flat" else zr)) - zf
            if f:                                                  # 층 띠: 그 층 문(다리 입구 등) 문턱 자리는 끊음
                dcut = [(o[0], o[1]) for o in OPN.get(k, []) if o[4] == "door" and (abs(o[2] - zf) < 0.5 or o[2] < zf - 0.1 < o[3] + 0.3)] if hollow else []   # 관통 문 위로 지나는 띠도 비움(머리 막힘)
                for g0, g1 in _gaps(-0.03, L + 0.03, dcut):
                    if g1 - g0 > 0.05: fbox(m, "B_band", p_, t, nrm, g0, g1, 0, 0.08, zf - 0.08, zf + 0.06)
            if f == 0 and shopfront: continue
            if school:                                             # 학교: 띠창(가로로 이어진 창 + 1.8 m 세로살 + 아래 허리벽)
                if L < 4 or f == 0 and any(abs(z - zf) < 1.0 for _, z, _ in mydoors) and L < 12: continue
                wz0, wz1 = zf + 0.95, zf + fh - 0.45
                if hz(*(p_ + t * L / 2 + nrm * 0.5)) > wz0 - 0.2: continue
                wins = [(o[0], o[1]) for o in OPN.get(k, []) if o[4] == "door" and o[2] < wz1 and o[3] > wz0 - 0.1] if hollow else []   # 문·열린 창과 겹친 칸은 띠창을 끊음
                for g0, g1 in _gaps(0.6, L - 0.6, wins):           # 열린 창(넘어 들어가는 칸)은 유리 없음
                    if g1 - g0 > 0.05: facepanel(m, "B_glass", p_, q_, nrm, g0, g1, wz0, wz1, 0.005)
                if hollow:
                    for g0, g1 in _gaps(0.6, L - 0.6, wins):
                        if g1 - g0 > 0.05: OPN.setdefault(k, []).append((g0, g1, wz0, wz1, "window"))
                for k_ in range(int((L - 1.2) / 1.8) + 1):
                    uu = 0.6 + min(L - 1.2, k_ * 1.8)
                    if any(a_ < uu < b_ for a_, b_ in wins): continue
                    fbox(m, "B_frame", p_, t, nrm, uu - 0.04, uu + 0.04, 0, 0.08, wz0, wz1)
                fbox(m, "B_frame", p_, t, nrm, 0.6, L - 0.6, 0, 0.08, wz1, wz1 + 0.06)
                for g0, g1 in _gaps(0.5, L - 0.5, wins):
                    if g1 - g0 > 0.05: fbox(m, "B_band", p_, t, nrm, g0, g1, 0, 0.2, wz0 - 0.08, wz0)       # 창턱(물끊기)
                continue
            if b["id"] in APARTS and b["id"] != "T2" and L > 5.0:
                gzf = hz(*(p_ + t * L / 2 + nrm * 0.8))
                tab = APART_DOOR_TABLE.get(b["id"])
                if tab is not None:
                    tdoors = []
                    for (tx, ty, tz) in tab:
                        if abs(tz - zf) > 0.3: continue
                        q = np.array([tx, ty]); best = None
                        for kk in range(n):
                            a_, c_ = P[kk], P[(kk + 1) % n]; ab = c_ - a_; tt_ = float(np.clip((q - a_) @ ab / (ab @ ab), 0, 1))
                            dd = float(np.linalg.norm(q - (a_ + tt_ * ab)))
                            if best is None or dd < best[0]: best = (dd, kk, tt_ * float(np.linalg.norm(ab)))
                        if best[1] == k: tdoors.append(min(max(best[2], 0.6), L - 0.6))
                    for ud in tdoors:
                        facepanel(m, "B_door", p_, q_, nrm, ud - 0.42, ud + 0.42, zf + 0.02, zf + 1.97, 0.03)
                        fbox(m, "B_frame", p_, t, nrm, ud - 0.48, ud + 0.48, 0, 0.06, zf + 1.97, zf + 2.04)
                        fbox(m, "B_frame", p_, t, nrm, ud + 0.5, ud + 0.62, 0, 0.03, zf + 1.45, zf + 1.55)
                        fbox(m, "B_pipe", p_, t, nrm, ud + 0.5, ud + 0.8, 0, 0.12, zf + 0.95, zf + 1.25)
                        fbox(m, "B_canopy", p_, t, nrm, ud - 0.55, ud + 0.55, 0, 0.6, zf + 2.2, zf + 2.26)
                        APART_DOORS.append(dict(bld=b["id"], at=[round(float(v), 2) for v in (p_ + t * ud)] + [round(zf, 2)],
                                                out=[round(float(nrm[0]), 3), round(float(nrm[1]), 3)], w=0.84, h=1.95))
                    TDOORS = [(k, f, ud) for ud in tdoors]
                elif abs(gzf - zf) < 0.7 and f < int(b.get("floors", 9)):   # 층 수 넘는 판(T3 22.0 = 복도 계단 끝)엔 세대 문 없음(실내 스레드)
                    # 땅 높이에 닿는 층 = 세대 현관 줄(3 m 칸마다 문 + 높은 젖빛 작은 창 + 문패·우편함). 비탈 アパート:
                    #   1층은 아랫길에서, 2층은 윗길에서 들어감(사용자 2026-12-10 겹친 길: 빌라 같은 작은 アパート)
                    nb = max(1, int((L - 0.6) / 3.0))
                    for i in range(nb):
                        u = 0.3 + (L - 0.6) * (i + 0.5) / nb
                        if any(abs(u - du) < 1.6 and abs(dz - zf) < 1.0 for du, dz, _ in mydoors): continue
                        ud = u - 0.45
                        facepanel(m, "B_door", p_, q_, nrm, ud - 0.42, ud + 0.42, zf + 0.02, zf + 1.97, 0.03)
                        fbox(m, "B_frame", p_, t, nrm, ud - 0.48, ud + 0.48, 0, 0.06, zf + 1.97, zf + 2.04)
                        fbox(m, "B_frame", p_, t, nrm, ud + 0.5, ud + 0.62, 0, 0.03, zf + 1.45, zf + 1.55)       # 문패
                        fbox(m, "B_pipe", p_, t, nrm, ud + 0.5, ud + 0.8, 0, 0.12, zf + 0.95, zf + 1.25)        # 우편함
                        fbox(m, "B_canopy", p_, t, nrm, ud - 0.55, ud + 0.55, 0, 0.6, zf + 2.2, zf + 2.26)      # 작은 차양
                        window(m, p_, t, nrm, u + 0.85, 0.6, zf + 1.25, zf + 1.9, mull=False)
                        if hollow: OPN.setdefault(k, []).append((u + 0.55, u + 1.15, zf + 1.25, zf + 1.9, "window"))
                        APART_DOORS.append(dict(bld=b["id"], at=[round(float(v), 2) for v in (p_ + t * ud)] + [round(zf, 2)],
                                                out=[round(float(nrm[0]), 3), round(float(nrm[1]), 3)], w=0.84, h=1.95))
                    continue
                if f and gzf < zf - 1.5 and L > 6.0:
                    # 땅에서 뜬 윗층: 창마다 얕은 ベランダ(판 + 낮은 난간 판 + 윗대) — 빨래 너는 アパート 얼굴
                    nb = max(1, int((L - 0.8) / 2.4))
                    for i in range(nb):
                        u = (i + 0.5) * L / nb
                        if any(abs(u - du) < 1.4 and -0.5 < dz - zf < fh - 0.3 for du, dz, _ in mydoors): continue
                        fbox(m, "B_rc", p_, t, nrm, u - 1.0, u + 1.0, 0, 0.8, zf - 0.12, zf + 0.02)
                        fbox(m, "B_frame", p_, t, nrm, u - 1.0, u + 1.0, 0.76, 0.8, zf + 0.15, zf + 0.95)
                        fbox(m, "B_pipe", p_, t, nrm, u - 1.0, u + 1.0, 0.74, 0.82, zf + 0.95, zf + 1.0)
                        for sg in (-1, 1): fbox(m, "B_frame", p_, t, nrm, u + sg * 1.0 - 0.02, u + sg * 1.0 + 0.02, 0, 0.8, zf + 0.02, zf + 1.0)
                        fbox(m, "B_pipe", p_, t, nrm, u - 0.9, u + 0.9, 0.6, 0.63, zf + 1.65, zf + 1.68)       # 빨래 장대
            tdoors_here = [ud for (kk_, ff_, ud) in TDOORS if kk_ == k and ff_ == f] if b["id"] in APART_DOOR_TABLE else []
            ww = 1.1; gap = 2.4
            nw = max(1, int((L - 0.8) / gap))
            for i in range(nw):
                u = (i + 0.5) * L / nw
                wz0, wz1 = zf + 0.9, zf + min(fh - 0.5, 2.1)
                if hollow and any(abs(u - du) < 1.4 and -0.5 < dz - zf < fh - 0.3 for du, dz, _ in mydoors): continue
                if b["id"] in APART_DOOR_TABLE and any(abs(u - ud) < 1.2 for ud in tdoors_here): continue
                if not hollow and any(abs(u - du) < 1.4 and abs(zf - (dz - (dz - z0) % fh)) < 0.5 for du, dz, _ in mydoors): continue
                wp = p_ + t * u + nrm * 0.5
                if hz(*wp) > wz0 - 0.2: continue                   # 땅에 묻힌 창 없음
                window(m, p_, t, nrm, u, ww, wz0, wz1)
                if hollow: OPN.setdefault(k, []).append((u - ww / 2, u + ww / 2, wz0, wz1, "window"))
        if not school and L > 3.0 and k % 2 == 0 and roof == "flat":   # 모서리 빗물 홈통(평지붕만 — 박공·우진각은 물받이 끝에서 내림)
            fbox(m, "B_pipe", p_, t, nrm, 0.12, 0.22, 0.04, 0.14, min(gz, z0), zr)
    if hollow and FH0 is not None: fh = FH0
    # 지붕
    if roof == "flat" and hollow:                                  # 실내 건물: 지붕 판은 interior_geo(구멍 낼 수 있게), 여기는 파라펫 고리만
        for i in range(n):
            p_, q_ = P[i], P[(i + 1) % n]; d = q_ - p_; L = float(np.linalg.norm(d)); t = d / L; nin = np.array([-t[1], t[0]])
            for g0, g1 in _gaps(0.0, L, [(h[0], h[1]) for h in OPN.get(i, []) if h[4] == "door" and h[3] >= zr - 0.01]):   # 옥상 문 자리는 비움
                box_q(m, "B_parapet", p_ + t * g0 + nin * 0.1, p_ + t * g1 + nin * 0.1, 0.2, zr + 0.25, zr - 0.01)
    elif roof == "flat":
        prism(m, "B_parapet", [tuple(v) for v in P], zr, zr + 0.25)
        for i in range(n):                                         # 파라펫 갓(笠木)
            p_, q_ = P[i], P[(i + 1) % n]; d = q_ - p_; L = float(np.linalg.norm(d))
            if L < 0.5: continue
            box_q(m, "B_frame", p_, q_, 0.2, zr + 0.33, zr + 0.25)
        area = 0.5 * abs(sum(P[i][0] * P[(i + 1) % n][1] - P[(i + 1) % n][0] * P[i][1] for i in range(n)))
        rng_ = np.random.default_rng(abs(hash(b["id"])) % 2**32)
        if hollow: zr = IG.roof_z(b, zr)                           # 옥상 물건은 지붕 판 위(학교는 파라펫이 높음)
        if area > 40 and b["id"] != "H_M2":                        # 옥상: 물탱크(다리 위)·실외기·계단 탑
            k = max(range(n), key=lambda i: np.linalg.norm(P[(i + 1) % n] - P[i])); a_, b_ = P[k], P[(k + 1) % n]
            t = (b_ - a_) / np.linalg.norm(b_ - a_); nv = np.array([-t[1], t[0]])
            if (c - a_) @ nv < 0: nv = -nv
            tk = c + t * 1.5
            for dx, dy in ((-0.7, -0.7), (0.7, -0.7), (-0.7, 0.7), (0.7, 0.7)):
                box_q(m, "B_pipe", tk + [dx, dy] - [0.06, 0], tk + [dx, dy] + [0.06, 0], 0.12, zr + 1.2, zr)
            box_q(m, "B_tank", tk - t * 1.0, tk + t * 1.0, 1.8, zr + 2.6, zr + 1.2)
            for j in range(2 if area < 200 else 6):
                ac = a_ + t * (1.5 + j * 2.2) + nv * 1.2
                box_q(m, "B_ac", ac - t * 0.4, ac + t * 0.4, 0.3, zr + 0.65, zr + 0.05)
            if (b["role"] == "school" or b["id"] in ("T2", "STATION")) and not (hollow and IG.spec(b["id"]).get("tower") is not None):
                sh = c - t * 3.0; box_q(m, "B_parapet", sh - t * 1.6, sh + t * 1.6, 2.6, zr + 2.7, zr)
                if b["role"] == "school":
                    pts = [(*P[i], zr + 0.33) for i in range(n)] + [(*P[0], zr + 0.33)]
                    ROOF_RAILS.append(pts)
    else:
        k = max(range(n), key=lambda i: np.linalg.norm(P[(i + 1) % n] - P[i]))
        a_, b_ = P[k], P[(k + 1) % n]; t = (b_ - a_) / np.linalg.norm(b_ - a_); nrm = np.array([-t[1], t[0]])
        proj = [(v - a_) @ nrm for v in P]; w0, w1 = min(proj), max(proj); lo = [(v - a_) @ t for v in P]; l0, l1 = min(lo), max(lo)
        e = 0.5; l0 -= e; l1 += e; w0 -= e; w1 += e; mid = (w0 + w1) / 2
        X = lambda l, w, z: (*(a_ + t * l + nrm * w), z)
        ridge = top
        ins = 0.0 if roof == "gable" else (w1 - w0) / 2
        qo(m, "B_roof", X(l0, w0, zr), X(l1, w0, zr), X(l1 - ins, mid, ridge), X(l0 + ins, mid, ridge), np.array([*(-nrm), 1.0]))
        qo(m, "B_roof", X(l1, w1, zr), X(l0, w1, zr), X(l0 + ins, mid, ridge), X(l1 - ins, mid, ridge), np.array([*nrm, 1.0]))
        RT = 0.14                                                   # 지붕 두께(처마 밑에서 하늘이 비치지 않게 밑면 + 처마 끝 판)
        qo(m, "B_band", X(l0, w0, zr - RT), X(l1, w0, zr - RT), X(l1 - ins, mid, ridge - RT), X(l0 + ins, mid, ridge - RT), np.array([*nrm, -1.0]))
        qo(m, "B_band", X(l1, w1, zr - RT), X(l0, w1, zr - RT), X(l0 + ins, mid, ridge - RT), X(l1 - ins, mid, ridge - RT), np.array([*(-nrm), -1.0]))
        for ww_, sg_ in ((w0, -1), (w1, 1)):                        # 처마 끝 鼻隠し(높이 22 cm) + 물받이(12 cm 상자)
            qo(m, "B_frame", X(l0, ww_, zr - RT - 0.08), X(l1, ww_, zr - RT - 0.08), X(l1, ww_, zr + 0.02), X(l0, ww_, zr + 0.02), np.array([*(nrm * sg_), 0.0]))
            box_q(m, "B_pipe", np.array(X(l0, ww_ + sg_ * 0.07, 0)[:2]), np.array(X(l1, ww_ + sg_ * 0.07, 0)[:2]), 0.12, zr - RT - 0.02, zr - RT - 0.14)
            # 선홈통: 물받이 한쪽 끝(긴 건물은 양 끝) → 꺾인 관으로 벽까지 → 벽 따라 땅까지
            wall_w = ww_ - sg_ * e
            for l_ in ((l0 + e + 0.25, l1 - e - 0.25) if l1 - l0 > 12 else ((l0 + e + 0.25) if sg_ < 0 else (l1 - e - 0.25),)):
                g_ = np.array(X(l_, ww_ + sg_ * 0.07, 0)[:2]); wpt = np.array(X(l_, wall_w + sg_ * 0.09, 0)[:2])
                zk = zr - RT - 0.45
                box_q(m, "B_pipe", g_ - t * 0.04, g_ + t * 0.04, 0.08, zr - RT - 0.1, zk)
                box_q(m, "B_pipe", g_, wpt, 0.08, zk + 0.04, zk - 0.04)
                box_q(m, "B_pipe", wpt - t * 0.04, wpt + t * 0.04, 0.08, zk, min(hz(*(wpt + nrm * sg_ * 0.3)), z0) - 0.05)
        if roof == "gable":
            for l, wl in ((l0, l0 + e), (l1, l1 - e)):             # 박공 벽(벽 재질, 벽 면에) + 파풍판(지붕 끝을 따라)
                m.tri(mat, X(wl, w0 + e, zr), X(wl, w1 - e, zr), X(wl, mid, ridge - RT))
                m.tri(mat, X(wl, w1 - e, zr), X(wl, w0 + e, zr), X(wl, mid, ridge - RT))
                for ww_ in (w0, w1):
                    qo(m, "B_frame", X(l, ww_, zr - RT - 0.08), X(l, mid, ridge - RT - 0.08), X(l, mid, ridge + 0.02), X(l, ww_, zr + 0.02), np.array([*(t * (1 if l == l1 else -1)), 0.0]))
                    qo(m, "B_frame", X(l, mid, ridge + 0.02), X(l, mid, ridge - RT - 0.08), X(l, ww_, zr - RT - 0.08), X(l, ww_, zr + 0.02), np.array([*(-t * (1 if l == l1 else -1)), 0.0]))
        else:
            m.tri("B_roof", X(l0, w1, zr), X(l0, w0, zr), X(l0 + ins, mid, ridge)); m.tri("B_roof", X(l1, w0, zr), X(l1, w1, zr), X(l1 - ins, mid, ridge))
            m.tri("B_band", X(l0, w0, zr - RT), X(l0, w1, zr - RT), X(l0 + ins, mid, ridge - RT)); m.tri("B_band", X(l1, w1, zr - RT), X(l1, w0, zr - RT), X(l1 - ins, mid, ridge - RT))
        box_q(m, "B_frame", np.array(X(l0 + ins, mid, 0)[:2]), np.array(X(l1 - ins, mid, 0)[:2]), 0.22, ridge + 0.12, ridge - 0.02)   # 용마루(棟)
    if b["id"] == "T1":                                            # 銭湯 굴뚝 16 m
        cc = c + (P[1] - P[0]) / np.linalg.norm(P[1] - P[0]) * 1.5
        box_q(m, "B_chimney", cc - [0.6, 0], cc + [0.6, 0], 1.2, z0 + 16.0, zr)
    if b["id"] == "T1":                                            # 銭湯: 현관 위 작은 박공(唐破風 흉내) + 굴뚝 띠
        for kk, u, z, w in doorz.get("l", [])[:1]:
            p_, q_ = P[kk], P[(kk + 1) % n]; t = (q_ - p_) / np.linalg.norm(q_ - p_); nrm = np.array([t[1], -t[0]])
            if (c - (p_ + q_) / 2) @ nrm > 0: nrm = -nrm
            X = lambda uu, o, zz: (*(p_ + t * uu + nrm * o), zz)
            qo(m, "B_roof", X(u - 1.7, 0, z + 2.9), X(u, 0, z + 3.6), X(u, 1.5, z + 3.6), X(u - 1.7, 1.5, z + 2.9), np.array([0, 0, 1.0]))
            qo(m, "B_roof", X(u, 0, z + 3.6), X(u + 1.7, 0, z + 2.9), X(u + 1.7, 1.5, z + 2.9), X(u, 1.5, z + 3.6), np.array([0, 0, 1.0]))
            for uu in (u - 1.5, u + 1.5): fbox(m, "B_wood", p_, t, nrm, uu - 0.1, uu + 0.1, 1.3, 1.5, z, z + 3.0)
        for hh in (6, 10, 14): box_q(m, "B_frame", cc - [0.65, 0], cc + [0.65, 0], 1.3, z0 + hh + 0.15, z0 + hh)
    if b["id"] == "T2" and False:                                  # (끔 2026-12-10: T2 = 실내 階段室型, 바깥 共用廊下·철골 계단 없음 — 실내 스레드) アパート: 긴 면에 共用廊下 + 끝에 바깥 계단
        k = max(range(n), key=lambda i: np.linalg.norm(P[(i + 1) % n] - P[i])); p_, q_ = P[k], P[(k + 1) % n]
        L = float(np.linalg.norm(q_ - p_)); t = (q_ - p_) / L; nrm = np.array([t[1], -t[0]])
        if (c - (p_ + q_) / 2) @ nrm > 0: nrm = -nrm
        nfl = max(1, int((zr - z0) / fh))
        for f in range(1, nfl):
            zf = z0 + f * fh
            fbox(m, "B_rc", p_, t, nrm, 0, L, 0, 1.2, zf - 0.15, zf)
            fbox(m, "B_rc", p_, t, nrm, 0, L, 1.1, 1.2, zf, zf + 1.0)             # 콘크리트 허리벽 난간
            for i in range(max(1, int(L / 2.6))):                                   # 집집 현관문
                fbox(m, "B_door", p_, t, nrm, 1.0 + i * 2.6, 1.85 + i * 2.6, 0, 0.04, zf, zf + 1.95)
        for f in range(nfl - 1):                                                    # 끝 바깥 계단(철골)
            zf = z0 + f * fh
            for s_ in range(16):
                zz = zf + fh * (s_ + 1) / 16; o = 1.2 - s_ * 0.07 if f % 2 else 0.1 + s_ * 0.07   # 층마다 오가는 접이 계단
                fbox(m, "B_pipe", p_, t, nrm, L + 0.1, L + 1.1, o, o + 0.07, zz - 0.04, zz)
    if b["id"] == "STATION":                                       # 역: 입구마다 큰 차양 + 위층 유리 벽
        for kk, u, z, w in doorz.get("l", []):
            p_, q_ = P[kk], P[(kk + 1) % n]; t = (q_ - p_) / np.linalg.norm(q_ - p_); nrm = np.array([t[1], -t[0]])
            if (c - (p_ + q_) / 2) @ nrm > 0: nrm = -nrm
            fbox(m, "B_canopy", p_, t, nrm, u - 3.0, u + 3.0, 0, 2.5, z + 3.0, z + 3.25)
            fbox(m, "B_sign", p_, t, nrm, u - 2.5, u + 2.5, 0, 0.1, z + 3.4, z + 4.1)
    if b["id"] == "SCH_HON":                                       # 본관: 가운데 시계탑 면
        k = max(range(n), key=lambda i: np.linalg.norm(P[(i + 1) % n] - P[i])); p_, q_ = P[k], P[(k + 1) % n]
        L = float(np.linalg.norm(q_ - p_)); t = (q_ - p_) / L; nrm = np.array([t[1], -t[0]])
        if (c - (p_ + q_) / 2) @ nrm > 0: nrm = -nrm
        fbox(m, "B_parapet", p_, t, nrm, L / 2 - 2.0, L / 2 + 2.0, -0.2, 0.3, zr - 1.0, zr + 2.2)
        fbox(m, "B_clock", p_, t, nrm, L / 2 - 0.7, L / 2 + 0.7, 0.3, 0.36, zr + 0.2, zr + 1.6)
    if b["id"] == "H_M2":                                          # 物干し台(지붕 = 골목 높이)
        ROOF_RAILS.append([(*P[i], zr + 0.25) for i in range(n)] + [(*P[0], zr + 0.25)])   # SM_Walls 에서 그림
    if hollow:
        zr_w = top - (0.0 if roof == "flat" else 1.6)
        IG.build(b, P, m, mat, zr_w, roof, OPN, D, z0, SPECIAL_STYLE.get(b["id"], ("", "", 3.4 if b["role"] == "school" else 3.0))[2])
for b in D["buildings"]:
    if b["src"] == "LOT": continue          # 일반 집은 make_houses.py(SM_Houses)
    if not b["play"] and CUT >= 0: continue   # 범위 밖 배경 건물은 안 지음(원경은 나중에)
    if b["play"] and b["role"] != "school_x": special(bm, b); continue
    prism(bm, bmat(b) if b["play"] else "B_outside", b["poly"], b["z0"], b["top"])
IG.write(OUT, write_glb, hexc)
write_glb(os.path.join(OUT, "SM_Buildings.glb"), bm,
          {"B_house": hexc("#d9d4c7"), "B_small": hexc("#c8b79a"), "B_hang": hexc("#bfc6cf"), "B_special": hexc("#e8a07a"),
           "B_school": hexc("#eef0f2"), "B_screen": hexc("#b39ddb"), "B_outside": hexc("#9a9a9a"),
           "B_bath": hexc("#c9b89c"), "B_rc": hexc("#bdbab3"), "B_wood": hexc("#8a6a4a"), "B_wood_old": hexc("#6e5640"),
           "B_mortar": hexc("#d6cfc0"), "B_station": hexc("#c4c8cc"), "B_door": hexc("#5a4632"), "B_frame": hexc("#3a3a3a"),
           "B_canopy": hexc("#6f7378"), "B_band": hexc("#a49e92"), "B_glass": hexc("#5d7487"), "B_parapet": hexc("#a8a59e"),
           "B_roof": hexc("#4d5560"), "B_chimney": hexc("#9a5b44"), "B_kiso": hexc("#8f8c86"), "B_sign": hexc("#e9e4d6"),
           "B_shutter": hexc("#9da3a8"), "B_pipe": hexc("#8a8f94"), "B_tank": hexc("#d8d8d2"), "B_ac": hexc("#e6e6e0"), "B_clock": hexc("#f2f0ea")})

# ------------------------------------------------------------------ 4. 담·석축·난간
wm = Mesh()
def wall(m, mat, pts, h, t=0.3, base=None):
    for p, q in zip(pts, pts[1:]):
        p = np.asarray(p, float); q = np.asarray(q, float)
        d = q[:2] - p[:2]; L = np.hypot(*d)
        if L < 1e-3: continue
        if not near_play([p[0], q[0]], [p[1], q[1]]).any(): continue   # 범위 밖 토막
        n = np.array([-d[1], d[0]]) / L * t / 2
        zp = p[2] if len(p) > 2 else hz(*p[:2]); zq = q[2] if len(q) > 2 else hz(*q[:2])
        bp = min(zp, hz(*p[:2])) - 0.3 if base is None else base; bq = min(zq, hz(*q[:2])) - 0.3 if base is None else base
        poly = [p[:2] + n, q[:2] + n, q[:2] - n, p[:2] - n]
        z0 = min(bp, bq); z1 = max(zp, zq) + h
        prism(m, mat, poly, z0, z1)
import rail_geo
def pipe_rail(m, mat, pts, h=1.1, gap=2.0, r=0.03):
    """파이프 난간: 둥근 관 2줄(이음매 없이 꺾은선 따라) + 호 길이 gap 간격 둥근 기둥(rail_geo). 플레이 범위 밖 토막은 뺌."""
    P = np.asarray([p if len(p) > 2 else (p[0], p[1], hz(p[0], p[1])) for p in pts], float)
    if len(P) < 2: return
    for run in rail_geo.runs(P, near_play(P[:, 0], P[:, 1])):
        rail_geo.pipe_rail(m, mat, run, h, gap, r)

def _sloped_bar(m, mat, p, q, zz, r):
    t = (q[:2] - p[:2]); t = t / (np.linalg.norm(t) or 1); n = np.array([-t[1], t[0]]) * r
    A = (p[0] + n[0], p[1] + n[1], p[2] + zz); B_ = (q[0] + n[0], q[1] + n[1], q[2] + zz)
    C = (q[0] - n[0], q[1] - n[1], q[2] + zz); Dd = (p[0] - n[0], p[1] - n[1], p[2] + zz)
    up = lambda v: (v[0], v[1], v[2] + 2 * r)
    qo(m, mat, up(A), up(B_), up(C), up(Dd), np.array([0, 0, 1.0]))
    qo(m, mat, A, B_, up(B_), up(A), np.array([n[0], n[1], 0.0]))
    qo(m, mat, Dd, C, up(C), up(Dd), np.array([-n[0], -n[1], 0.0]))

for w in D["walls"]:
    wall(wm, "W_" + w["kind"], w["pts"], w["h"], t=0.4 if w["kind"] == "ishigaki" else 0.15)
RAILC = {"pipe_galv": "#b8bcc0", "pipe_green": "#4f7a52", "pipe_cream": "#e8dcc0", "alu_lattice": "#d6d6d2", "wood_rail": "#7a5a3a", "ishi_saku": "#a49c8e",
         "guardrail": "#ffffff", "bridge_rail": "#6c7680", "tamagaki": "#b08d57", "fall_fence": "#7d8a7a", "handrail": "#8f979e", "wall_handrail": "#a3a7ab",
         "kawa_rail": "#2e7d32", "rail_fence": "#3c3f42", "culvert_rail": "#6a6f73", "pipe_rail": "#8d949a", "mesh_fence": "#7c8a8f"}
def posts(m, mat, pts, gap, h, size):
    """선을 따라 gap 간격 기둥(정사각 size)."""
    pts = [np.asarray(p, float) for p in pts]
    acc = 0.0
    for p, q in zip(pts, pts[1:]):
        L = np.hypot(*(q[:2] - p[:2]))
        if L < 1e-3 or not near_play([p[0], q[0]], [p[1], q[1]]).any(): acc += L; continue
        t = (q[:2] - p[:2]) / L
        s0 = (gap - acc % gap) % gap
        sx = s0
        while sx <= L:
            c = p + (q - p) * (sx / L)
            box_q(m, mat, c[:2] - t * size / 2, c[:2] + t * size / 2, size, c[2] + h, c[2] - 0.2)
            sx += gap
        acc += L

LATTICE = ("mesh_fence", "rail_fence", "culvert_rail", "bridge_rail")
def lattice(m, mat, pts, h, post_gap=2.0, wire_gap=0.3):
    """철망·선로 울타리 등 '비쳐 보이는' 난간: 기둥 + 위아래 가로대 + 가는 세로 살. 판 하나로 막지 않음
    (언리얼에선 이 자리에 Fab 철망 모듈 Spline Mesh 또는 마스크 재질 판)."""
    posts(m, mat, pts, post_gap, h, 0.06)
    pts = [np.asarray(p, float) for p in pts]
    for p, q in zip(pts, pts[1:]):
        if not near_play([p[0], q[0]], [p[1], q[1]]).any(): continue
        for zz in (0.1, h - 0.03): _sloped_bar(m, mat, p, q, zz, 0.025)
        L = np.hypot(*(q[:2] - p[:2]))
        for t in np.arange(wire_gap / 2, L, wire_gap) / max(L, 1e-6):
            c = p + (q - p) * t
            box_q(m, mat, c[:2] - (q[:2] - p[:2]) / L * 0.006, c[:2] + (q[:2] - p[:2]) / L * 0.006, 0.012, c[2] + h, c[2] + 0.1)
def draw_rail(m, typ, pts, road=1):
    """난간 종류별 모양(블록아웃): 파이프 2단 / 가드레일 판 / 철망 / 격자 판 / 통나무 / 돌기둥 / 손잡이."""
    mat = "X_" + typ
    if typ in ("pipe_galv", "pipe_green", "pipe_cream", "kawa_rail"):
        pipe_rail(m, mat, pts, 1.1 if typ != "kawa_rail" else 1.2, gap=2.0)
    elif typ == "handrail":
        pipe_rail(m, mat, pts, 0.85, gap=1.5, r=0.025)
    elif typ == "guardrail":         # 흰 W 물결판·둥근 기둥 4 m·받침·袖ビーム·視線誘導標(rail_geo.guardrail)
        P = np.asarray(pts, float)
        for run in rail_geo.runs(P, near_play(P[:, 0], P[:, 1])):
            rail_geo.guardrail(m, mat, run, road, h=0.8, mat_ref="X_reflector")
    elif typ == "mesh_fence":
        lattice(m, mat, pts, 1.8)
    elif typ == "alu_lattice":
        h = 1.0
        posts(m, mat, pts, 2.0 if typ == "mesh_fence" else 1.8, h, 0.06)
        for p, q in zip(pts, pts[1:]):
            p = np.asarray(p, float); q = np.asarray(q, float)
            if not near_play([p[0], q[0]], [p[1], q[1]]).any(): continue
            box_q(m, mat, p, q, 0.03, max(p[2], q[2]) + h, min(p[2], q[2]) + 0.05)
    elif typ == "wood_rail":
        posts(m, mat, pts, 1.8, 0.9, 0.12)
        for zz in (0.45, 0.85): 
            for p, q in zip(pts, pts[1:]):
                p = np.asarray(p, float); q = np.asarray(q, float)
                if near_play([p[0], q[0]], [p[1], q[1]]).any(): _sloped_bar(m, mat, p, q, zz, 0.05)
    elif typ == "ishi_saku":
        posts(m, mat, pts, 1.2, 0.9, 0.2)
        for p, q in zip(pts, pts[1:]):
            p = np.asarray(p, float); q = np.asarray(q, float)
            if near_play([p[0], q[0]], [p[1], q[1]]).any(): _sloped_bar(m, mat, p, q, 0.75, 0.09)
    else:
        pipe_rail(m, "X_pipe_rail", pts, 1.1)

RAILQ = []          # 난간은 모아 두었다가 끝 정리(4c) 뒤에 그림: [그리는 법, 종류, 점들, 높이]
for e in FIN["edges"]:
    if e["cls"] == "rail":
        h = FIN["rail_types"][e["type"]]["h"]
        pts = [(p[0], p[1], (p[2] if len(p) > 2 else hz(p[0], p[1]))) for p in e["pts"]]
        if e["type"] in ("pipe_rail", "fall_fence", "handrail", "wall_handrail", "kawa_rail", "guardrail"):
            RAILQ.append(["pipe", "X_" + e["type"], pts, h])
        elif e["type"] in LATTICE:
            RAILQ.append(["lattice", "X_" + e["type"], pts, h])
        else:
            wall(wm, "X_" + e["type"], pts, h, t=0.06, base=None)
    elif e["cls"] == "block":
        pts = [(p[0], p[1], (p[2] if len(p) > 2 else hz(p[0], p[1]))) for p in e["pts"]]
        wall(wm, "W_plant_box", pts, 0.6, t=0.5)
# 조성 옹벽(world_v10.json retaining): 벽면 선에서 높은 쪽으로 BODY 두께, 윗면 = 높은 쪽 높이(격자 비탈 삼각형을 덮음).
def miter_offsets(P, side=1.0):
    """꺾은선 점마다 이음 법선(양 옆 변 법선의 평균, 1/cos 로 늘림, 최대 2배) → 휜 벽이 끊김·겹침 없이 한 덩어리."""
    n = len(P); out = np.zeros((n, 2))
    segn = []
    for k in range(n - 1):
        d = P[k + 1] - P[k]; L = np.linalg.norm(d) or 1e-9
        segn.append(np.array([-d[1], d[0]]) / L * side)
    for k in range(n):
        if k == 0: v = segn[0]
        elif k == n - 1: v = segn[-1]
        else:
            v = segn[k - 1] + segn[k]; nv = np.linalg.norm(v)
            if nv < 1e-6: v = segn[k]
            else:
                v = v / nv; c = float(v @ segn[k]); v = v / max(c, 0.5)
        out[k] = v
    return out

_TUNQ = [(np.asarray([q[:3] for q in t["pts"]], float), t["w"] / 2 + 0.2, t["clear"]) for t in D.get("tunnels", [])]
def _tun_ceiling(xy):
    """xy 가 굴 띠 안이면 그 자리 굴 천장 윗면 높이, 아니면 None."""
    for Q, hw, clr in _TUNQ:
        for a, b in zip(Q, Q[1:]):
            ab = b[:2] - a[:2]; L2 = float(ab @ ab)
            t = 0.0 if L2 < 1e-9 else min(1.0, max(0.0, float((xy - a[:2]) @ ab) / L2))
            c = a + (b - a) * t
            if np.hypot(*(xy - c[:2])) < hw: return max(a[2], b[2]) + clr + 0.3
    return None
def _wall_over_tunnels(P, top, botv):
    """굴이 옹벽을 뚫고 지나가는 자리(걷기 검사 2026-12-09: X4 출구에서 옹벽 몸통이 굴 안을 막았음):
    벽 밑을 굴 천장 위로 올려 벽면에 坑口 구멍이 나게(벽은 굴 위로 이어짐)."""
    if not _TUNQ: return P, top, botv
    lo, hi = P.min(0) - 3, P.max(0) + 3
    if not any(((Q[:, :2] >= lo) & (Q[:, :2] <= hi)).all(1).any() for Q, _, _ in _TUNQ): return P, top, botv
    Pn, Tn, Bn = [P[0]], [top[0]], [botv[0]]
    for k in range(len(P) - 1):
        n = max(1, int(np.linalg.norm(P[k + 1] - P[k]) / 0.25))
        for i in range(1, n + 1):
            f = i / n; Pn.append(P[k] + (P[k + 1] - P[k]) * f); Tn.append(top[k] + (top[k + 1] - top[k]) * f); Bn.append(botv[k] + (botv[k + 1] - botv[k]) * f)
    Pn, Tn, Bn = np.asarray(Pn), np.asarray(Tn), np.asarray(Bn)
    hit = False; Bo = Bn.copy()
    for i in range(len(Pn)):
        c = _tun_ceiling(Pn[i])
        if c is not None and c > Bn[i]:
            Bn[i] = min(c, Tn[i] - 0.05); hit = True
    if hit: _PORTAL_RUNS.append((Pn, Tn, Bo, Bn))
    return (Pn, Tn, Bn) if hit else (P, top, botv)
_PORTAL_RUNS = []
def _wall_portals(m, hi):
    """옹벽에 낸 굴 구멍 테두리(坑門): 양옆 기둥 + 위 상인방(콘크리트, 벽면에서 15 cm 나옴)."""
    while _PORTAL_RUNS:
        Pn, Tn, Bo, Bn = _PORTAL_RUNS.pop()
        raised = Bn > Bo + 0.05
        i = 0
        while i < len(Pn):
            if not raised[i]: i += 1; continue
            j = i
            while j + 1 < len(Pn) and raised[j + 1]: j += 1
            a, b = Pn[max(i - 1, 0)], Pn[min(j + 1, len(Pn) - 1)]
            d = b - a; L = float(np.linalg.norm(d)) or 1e-6; t = d / L; o = np.array([t[1], -t[0]]) * hi * 0.15   # 낮은 쪽(벽면 앞)
            ceil = float(Bn[i:j + 1].min()); floor_ = float(Bo[i:j + 1].min()) + 0.3
            mid = (a + b) / 2
            if any(np.hypot(*(np.asarray(pt["at"], float) - mid)) < 2.5 for tn in D.get("tunnels", []) for pt in tn["portals"]):
                i = j + 1; continue    # 굴 자체 坑門(grade 의 portals)이 이미 있음
            td = None; bd = 1e9
            for Q, _, _ in _TUNQ:
                for qa, qb in zip(Q, Q[1:]):
                    q = _cp(mid, qa[:2], qb[:2]); dd = float(np.hypot(*(mid - q)))
                    if dd < bd: bd = dd; td = (qb[:2] - qa[:2]) / (np.linalg.norm(qb[:2] - qa[:2]) or 1)
            if td is None or abs(float(td @ t)) > 0.6:
                i = j + 1; continue    # 벽이 굴과 나란히 달림 = 벽면 구멍이 아님 → 테두리 없음
            for e, sg in ((a, -1), (b, 1)):          # 기둥(구멍 바깥쪽으로 0.2 m 물림)
                box_q(m, "W_portal", e + t * sg * 0.0 + o, e + t * sg * 0.4 + o, 0.3, ceil + 0.35, floor_ - 0.2)
            box_q(m, "W_portal", a - t * 0.2 + o, b + t * 0.2 + o, 0.3, ceil + 0.35, ceil - 0.05)   # 상인방
            i = j + 1
def _fence_pieces(P, top, half=0.45):
    """옹벽 위 난간을 기어오르는 자리(climbs) ±half 에서 끊은 조각들(3D)."""
    pts = [(float(p[0]), float(p[1]), float(t_)) for p, t_ in zip(P, top)]
    cuts = [c for c in CL_AT if min(float(np.hypot(*(c - _cp(c, P[k], P[k + 1])))) for k in range(len(P) - 1)) < 0.6]
    if not cuts: return [pts]
    Pp = np.asarray(pts, float); arc = [0.0]
    for a, b in zip(Pp, Pp[1:]): arc.append(arc[-1] + float(np.hypot(*(b[:2] - a[:2]))))
    def proj(c):
        best = (1e9, 0.0)
        for k in range(len(Pp) - 1):
            q = _cp(c, Pp[k, :2], Pp[k + 1, :2]); d = float(np.hypot(*(c - q)))
            if d < best[0]: best = (d, arc[k] + float(np.hypot(*(q - Pp[k, :2]))))
        return best[1]
    def at(s_):
        k = max(0, min(len(Pp) - 2, int(np.searchsorted(arc, s_)) - 1)); f = (s_ - arc[k]) / max(arc[k + 1] - arc[k], 1e-9)
        return tuple(float(v) for v in Pp[k] + (Pp[k + 1] - Pp[k]) * min(1.0, max(0.0, f)))
    gaps = sorted((proj(c) - half, proj(c) + half) for c in cuts)
    out, cur = [], 0.0
    for g0, g1 in gaps + [(arc[-1], arc[-1])]:
        if g0 > cur + 0.6:
            out.append([at(cur)] + [tuple(Pp[k]) for k in range(len(Pp)) if cur < arc[k] < g0] + [at(g0)])
        cur = max(cur, g1)
    return out
def _cp(c, a, b):
    ab = b - a; L2 = float(ab @ ab) or 1e-9; t = min(1.0, max(0.0, float((c - a) @ ab) / L2)); return a + ab * t
def retaining_wall(m, w):
    """옹벽: 벽면(낮은 쪽을 봄)·갓돌 윗면·양 끝 마구리를 이음매 없는 띠로. 휜 벽(curved)은 grade.smooth_line 으로 이미 곡선."""
    P = np.asarray(w["pts"], float); top = np.asarray(w["top"], float); botv = np.asarray(w["bot"], float) - 0.3
    if len(P) < 2 or not near_play(P[:, 0], P[:, 1]).any(): return
    P, top, botv = _wall_over_tunnels(P, top, botv)
    _wall_portals(m, w["hi"])
    mat = "W_" + w["kind"]
    O = miter_offsets(P, w["hi"])                      # 높은 쪽(몸통 쪽)
    t0 = (P[1] - P[0]) / (np.linalg.norm(P[1] - P[0]) or 1); t1 = (P[-1] - P[-2]) / (np.linalg.norm(P[-1] - P[-2]) or 1)
    F = P.copy(); F[0] -= t0 * 0.05; F[-1] += t1 * 0.05   # 이웃 벽과 틈 없게 양끝 5 cm
    Bk = F + O * grade.BODY
    Q = lambda p, z: (float(p[0]), float(p[1]), float(z))
    up = np.array([0, 0, 1.0])
    for k in range(len(P) - 1):
        d = F[k + 1] - F[k]; o = np.array([-d[1], d[0], 0.0]) * -w["hi"]
        qo(m, mat, Q(F[k], botv[k]), Q(F[k + 1], botv[k + 1]), Q(F[k + 1], top[k + 1]), Q(F[k], top[k]), o)   # 벽면
        qo(m, mat, Q(F[k], top[k]), Q(F[k + 1], top[k + 1]), Q(Bk[k + 1], top[k + 1]), Q(Bk[k], top[k]), up)  # 갓돌
    for k, tt in ((0, -t0), (len(P) - 1, t1)):                                                                 # 마구리
        qo(m, mat, Q(F[k], botv[k]), Q(Bk[k], botv[k]), Q(Bk[k], top[k]), Q(F[k], top[k]), np.array([tt[0], tt[1], 0.0]))
    # 벽 위: 떨어지는 쪽(성토)·1 m 넘으면 난간, 낮으면 블록 한 켜
    if w["cap"] == "fence":
        # 기어오르는 자리(climbs: 사다리·디딤돌)는 난간을 0.9 m 끊음 — 사다리가 난간을 뚫고 올라가지 않게
        for piece in _fence_pieces(P, top):
            RAILQ.append(["draw", w.get("rail") or "pipe_galv", piece, None, w["hi"]])
    # 물빼기 구멍(水抜き穴): 벽면 아래쪽에 고르게, 구멍 밑으로 물때 자국
    nh = int(w.get("drain_holes") or 0)
    if nh > 0:
        segL = [float(np.linalg.norm(P[k + 1] - P[k])) for k in range(len(P) - 1)]; tot = sum(segL)
        for j in range(nh):
            s_ = tot * (j + 0.5) / nh; k = 0
            while k < len(segL) - 1 and s_ > segL[k]: s_ -= segL[k]; k += 1
            f_ = s_ / max(segL[k], 1e-6); c = P[k] + (P[k + 1] - P[k]) * f_
            t = (P[k + 1] - P[k]) / max(segL[k], 1e-6); o = np.array([t[1], -t[0]]) * w["hi"]     # 낮은 쪽(벽면 앞)
            zb = botv[k] + (botv[k + 1] - botv[k]) * f_ + 0.3; zt = top[k] + (top[k + 1] - top[k]) * f_
            zh = min(zb + 0.45, zt - 0.25)
            if zh < zb + 0.15: continue
            box_q(m, "W_weep", c - t * 0.045 - o * 0.02, c + t * 0.045 - o * 0.02, 0.09, zh + 0.045, zh - 0.045)       # 관 끝(조금 나옴)
            box_q(m, "W_stain", c - t * 0.07 - o * 0.004, c + t * 0.07 - o * 0.004, 0.006, zh - 0.04, zb)            # 물때
    elif w["cap"] == "block":
        for piece in _fence_pieces(P, top):        # 기어오르는 자리는 블록 한 켜도 끊음
            wall(m, "W_block_wall", piece, 0.4, t=0.15, base=None)
for rr in ROOF_RAILS: pipe_rail(wm, "X_pipe_galv", rr, 1.0, gap=1.5)
for i, w in enumerate(D.get("retaining", [])):
    if i in G.dissolved: continue          # 짧은 잔여 토막 → 비탈로 풂(grade.dissolve_wall)
    retaining_wall(wm, w)
# 기초 치마벽(foundations): 집·건물 바닥(z0)과 그보다 낮은 바깥 땅 사이(떠 보이는 집 없앰). 바깥을 보는 면 + 두께 0.25 m.
for f in D.get("foundations", []):
    P = np.asarray(f["pts"], float); o2 = np.asarray(f["out"], float); mat = "W_" + f["kind"]
    if len(P) < 2 or not near_play(P[:, 0], P[:, 1]).any(): continue
    a, b = P[0] - (P[1] - P[0]) / max(np.linalg.norm(P[1] - P[0]), 1e-6) * 0.25, P[-1] + (P[-1] - P[-2]) / max(np.linalg.norm(P[-1] - P[-2]), 1e-6) * 0.25
    bot = min(f["bot"]) - 0.3
    box_q(wm, mat, a - o2 * 0.11, b - o2 * 0.11, 0.25, f["top"] + 0.05, bot)
# 굴(tunnels): 콘크리트 상자(옆벽·천장·바닥) + 입구 면벽(坑門: 기둥 둘 + 상인방)
_TN_PATHS = [(np.asarray([q[:3] for q in P["pts"]], float), P["w"] / 2 + 0.1, P["id"]) for P in D["paths"]
             if P["kind"] in ("tunnel", "ustair", "indoor", "through") and len(P["pts"]) > 1]
def _tn_open(xy, z, tn):
    """옆벽 조각 자리가 (이 굴이 아닌) 다른 지하 길 띠 안이고 높이가 맞으면 True."""
    for Q, hw, pid in _TN_PATHS:
        if pid == tn.get("path") or pid == tn.get("id"): continue
        for p_, q_ in zip(Q, Q[1:]):
            ab = q_[:2] - p_[:2]; L2 = float(ab @ ab)
            t_ = 0.0 if L2 < 1e-9 else min(1.0, max(0.0, float((xy - p_[:2]) @ ab) / L2))
            c_ = p_ + (q_ - p_) * t_
            if np.hypot(*(xy - c_[:2])) < hw and abs(c_[2] - z) < 1.6: return True
    return False
for tn in D.get("tunnels", []):
    Q = np.asarray([p[:3] for p in tn["pts"]], float); w, clr = tn["w"], tn["clear"]
    cv = [int(p[3]) if len(p) > 3 else 1 for p in tn["pts"]]                           # 4번째 = 덮임(1)·열림(0, 바깥 길 위)
    if 1 in cv:                                                                          # 바깥 길 위(열린 토막)에는 굴 상자를 만들지 않음(굴이 길을 침범 — 사용자)
        k0 = max(0, cv.index(1) - 1); k1 = min(len(cv), len(cv) - cv[::-1].index(1) + 1)
        Q = Q[k0:k1]
    Qf = Q.copy()                                                                        # 바닥은 입구 밖 한 점까지(바깥 길과 이음), 벽·천장만 입구에서 자름
    if len(Q) >= 2 and tn.get("portals"):                                                # 입구(portal) 밖으로는 굴 상자 없음: 입구 자리에서 자름(X4 출구 상자가 L12 를 막았음)
        S_ = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(Q[:, :2], axis=0), axis=1))]
        def _proj(c):
            best = (1e9, 0.0)
            for i in range(len(Q) - 1):
                ab = Q[i + 1, :2] - Q[i, :2]; L2 = float(ab @ ab)
                t_ = 0.0 if L2 < 1e-9 else min(1.0, max(0.0, float((c - Q[i, :2]) @ ab) / L2))
                d_ = float(np.hypot(*(Q[i, :2] + ab * t_ - c)))
                if d_ < best[0]: best = (d_, S_[i] + t_ * (S_[i + 1] - S_[i]))
            return best
        sp = [_proj(np.asarray(pt["at"], float)) for pt in tn["portals"]]
        sp = sorted(s_ for d_, s_ in sp if d_ < 1.0)
        lo, hi = 0.0, S_[-1]
        if len(sp) >= 2: lo, hi = sp[0], sp[-1]
        elif len(sp) == 1:
            if sp[0] < S_[-1] / 2: lo = sp[0]
            else: hi = sp[0]
        def _at(s_):
            i = int(np.clip(np.searchsorted(S_, s_) - 1, 0, len(Q) - 2)); f_ = (s_ - S_[i]) / max(S_[i + 1] - S_[i], 1e-9)
            return Q[i] + (Q[i + 1] - Q[i]) * f_
        if hi - lo > 0.5:
            Q = np.array([_at(lo)] + [Q[i] for i in range(len(Q)) if lo + 0.05 < S_[i] < hi - 0.05] + [_at(hi)])
    if len(Q) < 2 or not near_play(Q[:, 0], Q[:, 1]).any(): continue
    def _dir(i):
        if i < 0 or i >= len(Q) - 1: return None
        d_ = Q[i + 1][:2] - Q[i][:2]; L_ = np.linalg.norm(d_)
        return d_ / L_ if L_ > 1e-3 else None
    for ka, (a, b) in enumerate(zip(Q, Q[1:])):
        d = b[:2] - a[:2]; L = np.linalg.norm(d)
        if L < 1e-3: continue
        t = d / L; n = np.array([-t[1], t[0]])
        z0, z1 = min(a[2], b[2]), max(a[2], b[2])
        tp, tq = _dir(ka - 1), _dir(ka + 1)                                                    # 앞·뒤 토막 방향(꺾임 안쪽 판정)
        turn_a = 0.0 if tp is None else float(tp[0] * t[1] - tp[1] * t[0])                    # +: 왼쪽으로 꺾임
        turn_b = 0.0 if tq is None else float(t[0] * tq[1] - t[1] * tq[0])
        for sd in (1, -1):
            o = n * sd * (w / 2 + 0.15)
            # 옆벽은 0.5 m 조각으로: 다른 굴·지하 계단·실내 길이 옆으로 들어오는 자리(갈림)는 비움(걷기 검사: 굴끼리 만나는 곳을 벽이 막았음)
            nseg = max(1, int(L / 0.5))
            for i_ in range(nseg):
                p0 = a + (b - a) * i_ / nseg; p1 = a + (b - a) * (i_ + 1) / nseg; mid = (p0 + p1) / 2
                for end_, sg_ in ((0, -1), (nseg - 1, 1)):                                        # 꺾이는 곳 바깥 모서리 틈 막기(2026-12-09 사용자: 굴 안 빛 새는 틈)
                    if i_ != end_: continue
                    if (sg_ < 0 and np.allclose(a, Q[0])) or (sg_ > 0 and np.allclose(b, Q[-1])): continue   # 굴 양 끝(입구)은 그대로
                    if sd * (turn_a if sg_ < 0 else turn_b) > 0.02: continue                    # 꺾임 안쪽 벽은 늘리지 않음(늘리면 다음 토막 통로를 막음 — 걷기 검사 X4)
                    pe = (p0 if sg_ < 0 else p1) + np.r_[t, 0] * sg_ * 0.3
                    if _tn_open(pe[:2] + o, pe[2], tn) or IG.tn_open(pe[:2] + o, pe[2]): continue   # 갈림(옆 굴 입구) 쪽으로는 늘리지 않음
                    if sg_ < 0: p0 = pe
                    else: p1 = pe
                if _tn_open(mid[:2] + o, mid[2], tn) or IG.tn_open(mid[:2] + o, mid[2]): continue
                cap = IG.tn_cap(D, *(mid[:2] + o))                                            # 실내 건물 안: 1층 판 밑까지만
                if min(z1 + clr, cap) - (z0 - 0.2) < 0.3: continue
                box_q(wm, "W_tunnel", p0[:2] + o, p1[:2] + o, 0.3, min(z1 + clr, cap), z0 - 0.2)          # 천장 판(z1+clr)까지 틈 없이
        if z1 + clr + 0.3 < min(IG.tn_cap(D, *a[:2]), IG.tn_cap(D, *b[:2])) + 0.01:
            ext = w / 2 + 0.3                                                                   # 천장 판을 꺾이는 곳 쪽으로 늘려 쐐기 틈을 덮음(입구 쪽은 그대로)
            ea_ = 0.0 if np.allclose(a, Q[0]) else ext; eb_ = 0.0 if np.allclose(b, Q[-1]) else ext
            if ka > 0 and Q[ka - 1][2] > z1 + 0.05: ea_ = 0.0                                   # 이웃 토막이 더 높으면 그쪽으로 안 늘림(오르막 굴에서 낮은 천장이 다음 토막 머리를 막았음)
            if ka + 2 < len(Q) and Q[ka + 2][2] > z1 + 0.05: eb_ = 0.0
            thick = 0.3 + (0.6 if z1 - z0 > 0.05 else 0.0)                                    # 비탈 토막 천장은 두껍게: 토막마다 한 단씩 내려가는 천장 사이 틈(하늘이 보임)을 막음
            box_q(wm, "W_tunnel", a[:2] - t * ea_, b[:2] + t * eb_, w + 0.6, z1 + clr + thick, z1 + clr)             # 천장 판
    for a, b in zip(Qf, Qf[1:]):
        d = b[:2] - a[:2]; L = np.linalg.norm(d)
        if L < 1e-3: continue
        t = d / L; z0, z1 = min(a[2], b[2]), max(a[2], b[2])
        # 바닥: 기울면 계단(한 단 16.5 cm)·완만하면 경사판. (걷기 검사 2026-12-09: 높은 끝 높이의 평판이라 낮은 쪽에 0.7 m 턱이 생겼음)
        if z1 - z0 < 0.25:
            ea = np.r_[a[:2] - t * w / 2, a[2]]; eb = np.r_[b[:2] + t * w / 2, b[2]]                # 꺾이는 곳 바닥 틈(맵 밑이 보이던 곳) 덮기
            ribbon(wm, "W_tunnel_floor", [ea, eb], w, lift=0.02, thick=0.2)
        else:
            stairs(wm, "W_tunnel_floor", [a, b], w)
            for e_, sg in ((a, -1), (b, 1)):                                                   # 계단 양 끝 바닥 판(평판과 계단 사이 틈)
                q = np.r_[e_[:2] + t * sg * 0.35, e_[2]]
                ribbon(wm, "W_tunnel_floor", [np.r_[e_[:2], e_[2]], q], w, lift=0.02, thick=0.4)
    for pt in tn["portals"]:
        c = np.asarray(pt["at"], float); dv = np.asarray(pt["dir"], float); n = np.array([-dv[1], dv[0]])
        z = pt["z"]; top = pt["top"]; half = w / 2 + 1.2
        for sd in (1, -1):
            p0 = c + n * sd * (w / 2 + 0.6)
            box_q(wm, "W_portal", p0 - dv * 0.3, p0 + dv * 0.3, 1.2, top, z - 1.2)           # 기둥(밑은 땅 속 깊이: 둘레 땅이 낮아도 뜨지 않게)
        box_q(wm, "W_portal", c - dv * 0.3, c + dv * 0.3, 2 * half, top, z + clr)             # 상인방
# 측구(drains): 길 가장자리(좁은 골목은 가운데) 덮개 띠 + 낮은 끝 집수정(桝) 뚜껑
# drain_geo: U자 본체 벽 윗면 + 콘크리트 뚜껑(0.5 m, 손잡이 홈, 10장마다 그레이팅) / 전부 그레이팅 / 계단 옆 열린 홈 / 집수정
import drain_geo
_keep = lambda x, y: bool(near_play([x], [y])[0])
DRAIN_STAT = dict(lids=0, chan_m=0.0, masu=0, bridges=0)
def _bridges(dr):
    """집 진입(approaches 의 a·segs 끝)이 이 측구 위(폭+0.1 m 안)에 걸친 자리 → (점, 반경 = 진입 폭/2 + 0.25)."""
    P = np.asarray(dr["pts"], float)[:, :2]; out = []
    for ap in D.get("approaches", []):
        pts = [ap["a"], ap["b"]] + [q for sg in (ap.get("segs") or []) for q in (sg["a"], sg["b"])]
        for q in pts:
            if q is None: continue
            q = np.asarray(q[:2], float)
            d_ = min(drain_geo.seg_dist(q, P[k], P[k + 1]) for k in range(len(P) - 1))
            if d_ < dr["w"] / 2 + 0.11:
                out.append((q, max(ap.get("w") or 1.0, 1.0) / 2 + 0.25)); break
    return out
for i_, dr in enumerate(D.get("drains", [])):
    br = _bridges(dr); DRAIN_STAT["bridges"] += len(br)
    if dr["type"] == "stair_channel":
        drain_geo.stair_channel(wm, dr["pts"], dr["w"], keep=_keep, bridges=br); DRAIN_STAT["chan_m"] += dr["len"]
    else:
        DRAIN_STAT["lids"] += drain_geo.ditch(wm, dr["pts"], dr["w"], dr["lid"], keep=_keep, seed=i_ * 3, bridges=br)
for o in D.get("outfalls", []):
    p = np.asarray(o["at"], float)
    if near_play([p[0]], [p[1]])[0]: drain_geo.masu(wm, p); DRAIN_STAT["masu"] += 1
print("drains:", DRAIN_STAT)
# 벽도 집도 없는 단차(guards): 떨어지는 쪽 転落防止 파이프 난간 / 솟는 쪽 土留め 블록
for g in D.get("guards", []):
    if g["kind"] == "rail":
        P_ = np.asarray(g["pts"], float); d_ = P_[-1, :2] - P_[0, :2]; o_ = np.asarray(g.get("out", (0, 0)), float)
        RAILQ.append(["draw", g.get("rail") or "pipe_galv", g["pts"], None, -1 if (-d_[1] * o_[0] + d_[0] * o_[1]) > 0 else 1])   # 길 = 떨어지는 쪽(out) 반대
    else: wall(wm, "W_block_wall", g["pts"], min(g["h"], 0.8), t=0.15, base=None)
# ------------------------------------------------------------------ 4c. 만나는 곳 마감(docs/design/v10/FINISH_v10.md)
# 일본 주택가 관례: 난간은 벽·다른 난간에 박지 않고 몇 cm 앞에서 끝 기둥으로 멈춤(관리 주체가 달라 서로 안 이음),
# 높이가 다르면 낮은 쪽이 물러남. 곁길이 큰길에 닿는 입구엔 가로 그레이팅(横断グレーチング).
def _pt_seg(p, a, b):
    ab = b - a; L2 = float(ab @ ab)
    t = 0.0 if L2 < 1e-12 else min(1.0, max(0.0, float((p - a) @ ab) / L2))
    return float(np.linalg.norm(p - (a + ab * t)))
def _in_poly(p, P):
    x, y = p; ins = False; n = len(P)
    for i in range(n):
        x1, y1 = P[i]; x2, y2 = P[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / ((y2 - y1) or 1e-12) + x1: ins = not ins
    return ins
def _poly_d(p, P):
    return min(_pt_seg(p, np.asarray(P[i], float), np.asarray(P[(i + 1) % len(P)], float)) for i in range(len(P)))
def _rail_h(r):
    if r[3] is not None: return r[3]
    return FIN["rail_types"].get(r[1], {}).get("h", 1.1)
def _trim(pts, at_end, amt):
    """선 한쪽 끝에서 amt m 잘라냄."""
    P = [np.asarray(p, float) for p in (pts[::-1] if at_end else pts)]
    while len(P) >= 2 and amt > 1e-6:
        L = float(np.linalg.norm(P[1][:2] - P[0][:2]))
        if L <= amt + 0.05: amt -= L; P.pop(0); continue
        P[0] = P[0] + (P[1] - P[0]) * (amt / L); amt = 0
    return (P[::-1] if at_end else P) if len(P) >= 2 else None
BPOLY = [(b["src"], [tuple(v) for v in b["poly"]]) for b in D["buildings"] if b.get("play")]
FIN_STAT = {"rail_wall": 0, "rail_rail": 0, "endpost": 0, "mouth": 0, "weep": sum(int(w.get("drain_holes") or 0) for w in D.get("retaining", []))}
RAILQ = [[r[0], r[1], [np.asarray(p, float) if len(p) > 2 else np.array([p[0], p[1], hz(p[0], p[1])]) for p in r[2]], r[3], r[4] if len(r) > 4 else 1] for r in RAILQ]
def _end_fix(ri, at_end):
    r = RAILQ[ri]; P = r[2]
    if P is None or len(P) < 2: return
    e = P[-1] if at_end else P[0]
    # 건물: 특수 건물은 0.07 m 앞에서, 집(필지)은 안으로 파고든 것만
    for src, poly in BPOLY:
        inside = _in_poly(e[:2], poly)
        if src == "LOT" and not inside: continue
        d = _poly_d(e[:2], poly)
        if inside or d < 0.07:
            for k in range(1, 60):
                Q = _trim(P, at_end, 0.02 * k)
                if Q is None: break
                ee = Q[-1] if at_end else Q[0]
                if not _in_poly(ee[:2], poly) and _poly_d(ee[:2], poly) >= 0.07:
                    r[2] = P = Q; FIN_STAT["rail_wall"] += 1; break
            e = P[-1] if at_end else P[0]
    # 다른 난간: 낮은 쪽(같으면 나중 것)이 8 cm 떨어져 끝남. 같은 종류로 이어지는 끝은 그대로.
    hi = _rail_h(r)
    for rj, o in enumerate(RAILQ):
        if rj == ri or o[2] is None: continue
        Op = o[2]
        if o[1] == r[1] and min(np.linalg.norm(Op[0][:2] - e[:2]), np.linalg.norm(Op[-1][:2] - e[:2])) < 0.15: continue
        d = min(_pt_seg(e[:2], Op[k][:2], Op[k + 1][:2]) for k in range(len(Op) - 1))
        if d >= 0.08: continue
        ho = _rail_h(o)
        if hi > ho + 0.05 or (abs(hi - ho) <= 0.05 and ri < rj): continue
        for k in range(1, 75):
            Q = _trim(P, at_end, 0.02 * k)
            if Q is None: break
            ee = Q[-1] if at_end else Q[0]
            if min(_pt_seg(ee[:2], Op[m][:2], Op[m + 1][:2]) for m in range(len(Op) - 1)) >= 0.08:
                r[2] = P = Q; FIN_STAT["rail_rail"] += 1; break
        e = P[-1] if at_end else P[0]
for ri in range(len(RAILQ)):
    if not near_play([p[0] for p in RAILQ[ri][2]], [p[1] for p in RAILQ[ri][2]]).any(): continue
    _end_fix(ri, False); _end_fix(ri, True)
RAIL_FIT = {"short": 0, "to_pipe": 0}
RAIL_ENDS = []          # 그려진 난간 끝(샛길이 난간을 끊은 자리에 쪽문 달기 — 아래 _gap_gates)
for how, typ, pts, h, road in RAILQ:
    if pts is None or len(pts) < 2: continue
    t2 = rail_geo.fit_type(typ, pts)                       # 1.2 m 안 되는 토막은 빼고, 4 m 안 되는 가드레일은 파이프 난간으로
    if t2 is None: RAIL_FIT["short"] += 1; continue
    if t2 != typ: RAIL_FIT["to_pipe"] += 1; typ = t2
    if typ != "guardrail":
        hh_ = h if h is not None else FIN["rail_types"].get(typ, {}).get("h", 1.1)
        for e_, nb_ in ((pts[0], pts[1]), (pts[-1], pts[-2])):
            tt_ = np.asarray(e_[:2], float) - np.asarray(nb_[:2], float); tt_ = tt_ / (np.linalg.norm(tt_) or 1)
            RAIL_ENDS.append((np.asarray(e_, float), tt_, typ, min(hh_, 1.2)))
    if how == "pipe": pipe_rail(wm, typ, pts, h)
    elif how == "lattice": lattice(wm, typ, pts, h)
    else: draw_rail(wm, typ, pts, road=road)
    # 둥근 관 난간·가드레일은 rail_geo 가 양끝 기둥·袖ビーム을 이미 그림 → 끝 기둥은 격자·철망 쪽만
    if how == "pipe" or (how == "draw" and typ in ("pipe_galv", "pipe_green", "pipe_cream", "kawa_rail", "handrail", "guardrail")): continue
    if not near_play([pts[0][0], pts[-1][0]], [pts[0][1], pts[-1][1]]).any(): continue
    hh = h if h is not None else FIN["rail_types"].get(typ, {}).get("h", 1.1)
    mat = typ if typ.startswith("X_") else "X_" + typ
    for e, nb in ((pts[0], pts[1]), (pts[-1], pts[-2])):                       # 끝 기둥(조금 굵게) + 마개
        t = (e[:2] - nb[:2]); t = t / (np.linalg.norm(t) or 1)
        box_q(wm, mat, e[:2] - t * 0.04, e[:2] + t * 0.04, 0.08, e[2] + hh + 0.03, e[2] - 0.05)
        box_q(wm, mat, e[:2] - t * 0.055, e[:2] + t * 0.055, 0.11, e[2] + hh + 0.05, e[2] + hh + 0.03)
        FIN_STAT["endpost"] += 1
# 샛길이 끊은 난간 틈 = 쪽문(검수 2026-12-11 INF01: "난간 끊고 통로 열렸으니 끝? 성의 없음").
# 일본 뒷골목 転落防止柵 에 흔한 管理用 片開き門扉 꼴: 틈 양쪽에 각기둥 + 한쪽 경첩에 매단 문짝(테 + 세로살)을
# 높은 땅 쪽으로 150° 열어 난간 옆에 붙여 둠(늘 열려 있는 문 = 동네 사람이 지나다니는 틈이라는 표시), 반대 기둥엔 걸쇠 + 열린 자물쇠.
GATES = 0; GATE_AT = []
def _gap_gates():
    global GATES
    used = set()
    for P in D["paths"]:
        if P["src"] != "INF" or P.get("host") or len(P["pts"]) < 2: continue
        Q = np.asarray([q[:2] for q in P["pts"]], float)
        if not near_play(Q[:, 0], Q[:, 1]).any(): continue
        def dline(q):
            best = (1e9, 0.0)
            for a, b in zip(Q, Q[1:]):
                d = b - a; L2 = float(d @ d) or 1e-9; t = max(0.0, min(1.0, float((q - a) @ d) / L2)); c = a + d * t
                cr = float(d[0] * (q[1] - a[1]) - d[1] * (q[0] - a[0]))
                if np.linalg.norm(q - c) < best[0]: best = (float(np.linalg.norm(q - c)), cr)
            return best
        near = [(i, e) for i, e in enumerate(RAIL_ENDS) if i not in used and dline(e[0][:2])[0] < P["w"] / 2 + 0.9]
        for ii, (i, (ea, ta, typ, hh)) in enumerate(near):
            for j, (eb, tb, typ2, hh2) in near[ii + 1:]:
                if i in used or j in used: continue
                g = eb[:2] - ea[:2]; L = float(np.linalg.norm(g))
                if not (0.5 < L < P["w"] + 1.6): continue
                u = g / L
                if float(ta @ u) < 0.6 or float(tb @ -u) < 0.6: continue        # 두 끝이 서로를 봄(같은 난간 선의 틈)
                if dline(ea[:2])[1] * dline(eb[:2])[1] > 0: continue           # 샛길 선 양쪽에 하나씩
                used.update((i, j))
                mat = typ if typ.startswith("X_") else "X_" + typ
                n = np.array([-u[1], u[0]])
                side = 1.0 if hz(*((ea[:2] + eb[:2]) / 2 + n * 0.9)) >= hz(*((ea[:2] + eb[:2]) / 2 - n * 0.9)) else -1.0
                for e in (ea, eb):                                              # 門柱(각 7 cm) + 마개
                    box_q(wm, mat, e[:2] - u * 0.035, e[:2] + u * 0.035, 0.07, e[2] + hh + 0.06, e[2] - 0.25)
                    box_q(wm, mat, e[:2] - u * 0.045, e[:2] + u * 0.045, 0.09, e[2] + hh + 0.08, e[2] + hh + 0.06)
                W = L - 0.1; ang = math.radians(150.0) * side
                v = np.array([u[0] * math.cos(ang) - u[1] * math.sin(ang), u[0] * math.sin(ang) + u[1] * math.cos(ang)])
                h0 = ea[:2] + u * 0.05; h1 = h0 + v * W
                zb = ea[2] + 0.1; zt = ea[2] + min(hh, 1.0)
                box_q(wm, mat, h0, h1, 0.03, zt, zt - 0.03)                       # 위 테
                box_q(wm, mat, h0, h1, 0.03, zb + 0.03, zb)                       # 아래 테
                for f in np.arange(0.0, W + 1e-3, 0.12):                          # 세로살(양끝은 테 기둥)
                    q = h0 + v * f; r = 0.015 if 0 < f < W - 0.05 else 0.025
                    box_q(wm, mat, q - v * r, q + v * r, r * 2, zt, zb)
                for zz in (zb + 0.15, zt - 0.15):                                 # 경첩
                    box_q(wm, mat, h0 - u * 0.04, h0 + u * 0.01, 0.05, zz + 0.04, zz - 0.04)
                c = eb[:2] - u * 0.05                                             # 걸쇠 받이 + 열린 자물쇠
                box_q(wm, mat, c - u * 0.06, c, 0.04, eb[2] + hh * 0.75 + 0.03, eb[2] + hh * 0.75 - 0.03)
                box_q(wm, "X_ladder", c - u * 0.05 - n * 0.02, c - u * 0.01 - n * 0.02, 0.025, eb[2] + hh * 0.75 - 0.04, eb[2] + hh * 0.75 - 0.1)
                GATES += 1; GATE_AT.append((P["id"], round(float(ea[0]), 1), round(float(ea[1]), 1)))
        # 짝 없는 끝: 난간 선을 그대로 늘려 w + 1.6 m 안에 집 벽이 있으면 그 벽에 기둥을 붙이고 문짝(庭先 쪽문 — INF01 H 모서리)
        for i, (ea, ta, typ, hh) in near:
            if i in used: continue
            best = None
            for src, poly in BPOLY:
                if src not in ("LOT", "BLD"): continue
                Pp = np.asarray(poly, float)
                for k in range(len(Pp)):
                    a_, b_ = Pp[k], Pp[(k + 1) % len(Pp)]; d_ = b_ - a_
                    den = ta[0] * d_[1] - ta[1] * d_[0]
                    if abs(den) < 1e-6: continue
                    w_ = a_ - ea[:2]; s_ = (w_[0] * d_[1] - w_[1] * d_[0]) / den; r_ = (w_[0] * ta[1] - w_[1] * ta[0]) / den
                    if 0 <= r_ <= 1 and 0.5 < s_ < P["w"] + 1.6 and (best is None or s_ < best): best = s_
            if best is None: continue
            hit = ea[:2] + ta * (best - 0.05)
            if dline(ea[:2])[1] * dline(hit)[1] > 0: continue                   # 샛길이 그 사이를 지나야
            used.add(i)
            eb = np.array([hit[0], hit[1], hz(*hit)])
            mat = typ if typ.startswith("X_") else "X_" + typ
            u = ta; L = best - 0.05; n = np.array([-u[1], u[0]])
            side = 1.0 if hz(*((ea[:2] + eb[:2]) / 2 + n * 0.9)) >= hz(*((ea[:2] + eb[:2]) / 2 - n * 0.9)) else -1.0
            box_q(wm, mat, ea[:2] - u * 0.035, ea[:2] + u * 0.035, 0.07, ea[2] + hh + 0.06, ea[2] - 0.25)
            box_q(wm, mat, ea[:2] - u * 0.045, ea[:2] + u * 0.045, 0.09, ea[2] + hh + 0.08, ea[2] + hh + 0.06)
            box_q(wm, mat, eb[:2] - u * 0.06, eb[:2], 0.06, ea[2] + hh * 0.75 + 0.05, ea[2] + hh * 0.75 - 0.05)   # 벽에 박은 걸쇠 받이
            W = L - 0.1; ang = math.radians(150.0) * side
            v = np.array([u[0] * math.cos(ang) - u[1] * math.sin(ang), u[0] * math.sin(ang) + u[1] * math.cos(ang)])
            h0 = ea[:2] + u * 0.05; h1 = h0 + v * W
            zb = ea[2] + 0.1; zt = ea[2] + min(hh, 1.0)
            box_q(wm, mat, h0, h1, 0.03, zt, zt - 0.03); box_q(wm, mat, h0, h1, 0.03, zb + 0.03, zb)
            for f in np.arange(0.0, W + 1e-3, 0.12):
                q = h0 + v * f; r = 0.015 if 0 < f < W - 0.05 else 0.025
                box_q(wm, mat, q - v * r, q + v * r, r * 2, zt, zb)
            GATES += 1; GATE_AT.append((P["id"] + "/벽", round(float(ea[0]), 1), round(float(ea[1]), 1)))
_gap_gates()
print("샛길 쪽문", GATE_AT)
# 아무 길도 안 지나는 난간 틈은 메움(검수 2026-12-11 INF01 옆 L26: "끊겼으면 뭔가 있어야", L22 "끊기다 있다") — 두 끝이 한 줄로 마주 보고
# 높이 차 0.4 m 안, 틈 0.3~3 m, 그 틈을 길(공식·샛길)·현관 계단·차고 입구가 안 지나면 같은 종류 난간으로 이어 그림.
_GAPL = [(np.asarray([q[:2] for q in P["pts"]], float), np.asarray([q[2] if len(q) > 2 else 0.0 for q in P["pts"]], float), P["w"] / 2 + 0.3)
         for P in D["paths"] if len(P["pts"]) >= 2 and P["kind"] not in ("tunnel", "ustair")]
for a_ in D.get("approaches", []):
    for sg in (a_.get("segs") or [dict(a=a_["a"], b=a_["b"], w=a_["w"])]):
        _GAPL.append((np.asarray([sg["a"][:2], sg["b"][:2]], float), np.asarray([sg["a"][2], sg["b"][2]], float), max(sg["w"], 1.7) / 2 + 0.3))
    if a_.get("garage"):
        g_ = a_["garage"]; c_ = np.asarray(g_["c"], float); d_ = np.asarray(g_["dir"], float)
        _GAPL.append((np.asarray([c_ - d_ * 0.8, c_ + d_ * 1.5]), np.array([g_["z"], g_["z"]]), g_["w"] / 2 + 0.3))
def _crossed(a, b, za):
    for Q, Z, hw in _GAPL:
        for k in range(len(Q) - 1):
            for t in np.linspace(0, 1, 7):
                q = a + (b - a) * t; p0, p1 = Q[k], Q[k + 1]; d = p1 - p0; L2 = float(d @ d) or 1e-9
                f = max(0.0, min(1.0, float((q - p0) @ d) / L2))
                if np.linalg.norm(p0 + d * f - q) <= hw and abs(Z[k] + (Z[k + 1] - Z[k]) * f - za) < 2.5: return True
    return False
FILLED = 0; _usedf = set()
for i, (ea, ta, typ, hh) in enumerate(RAIL_ENDS):
    if i in _usedf: continue
    best = None
    for j, (eb, tb, typ2, hh2) in enumerate(RAIL_ENDS):
        if j <= i or j in _usedf or abs(eb[2] - ea[2]) > 0.4: continue
        g = eb[:2] - ea[:2]; L = float(np.linalg.norm(g))
        if not (0.3 < L < 3.0): continue
        u = g / L
        if float(ta @ u) < 0.8 or float(tb @ -u) < 0.8: continue
        if best is None or L < best[0]: best = (L, j)
    if best is None: continue
    j = best[1]; eb = RAIL_ENDS[j][0]
    if _crossed(ea[:2], eb[:2], ea[2]) or not near_play([ea[0]], [ea[1]])[0]: continue
    _usedf.update((i, j))
    if typ.startswith("X_"): pipe_rail(wm, typ, [ea, eb], hh)
    else: draw_rail(wm, typ, [ea, eb])
    FILLED += 1
FIN_STAT["rail_gap_filled"] = FILLED
FIN_STAT["gap_gates"] = GATES
# 숨은 지하 입구 땅 위 마감(비밀 지하 스레드 부탁 2026-12-11): 밖에서 봐선 그냥 동네 구석.
def _secret_gates():
    for nm, x, y, z, d, w, L, hc in SECRET_ENT:
        d = np.asarray(d, float); d /= np.linalg.norm(d); n = np.array([-d[1], d[0]]); c = np.array([x, y])
        if nm == "②":
            # 무너진 物置(2.6 × 3.6 m, 판자벽): 들어가는 쪽(동 = −n) 판자문 하나 떨어져 기댐, 지붕 トタン 가운데가 꺼져 V 자,
            # 마루(지면 + 0.12)는 계단 구멍 둘레만 깨져 판 두 장이 구멍 쪽으로 기움, 안쪽 벽에 짐(상자·통)이 쌓여 밖에서 구멍이 안 보임.
            o = c + d * 1.2; A, B = 3.6, 2.6; zg = z
            cor = [o - d * A / 2 - n * B / 2, o + d * A / 2 - n * B / 2, o + d * A / 2 + n * B / 2, o - d * A / 2 + n * B / 2]
            for k in range(4):
                a, b = cor[k], cor[(k + 1) % 4]
                if k == 0:       # 동쪽 벽(−n 쪽) = 문 0.9 m 틈(가운데보다 앞쪽)
                    g0 = 0.6; g1 = 1.5
                    u = (b - a) / np.linalg.norm(b - a)
                    box_q(wm, "W_itabei", a, a + u * g0, 0.04, zg + 2.0, zg - 0.1)
                    box_q(wm, "W_itabei", a + u * g1, b, 0.04, zg + 2.05, zg - 0.1)
                    box_q(wm, "W_itabei", a + u * g0, a + u * g1, 0.04, zg + 2.0, zg + 1.85)       # 문틀 위
                    q = a + u * (g1 + 0.15) - n * 0.3                                            # 떨어진 문짝: 벽에 기댐(기울기 15°)
                    for j in range(6):
                        h0 = zg + 0.0 + j * 0.3
                        box_q(wm, "W_itabei", q - u * 0.45 - n * (0.06 * j), q + u * 0.45 - n * (0.06 * j), 0.03, h0 + 0.3, h0)
                else:
                    box_q(wm, "W_itabei", a, b, 0.04, zg + (2.2 if k == 2 else 2.0), zg - 0.1)
            # 기둥 넷
            for q in cor: box_q(wm, "W_itabei", q - d * 0.05, q + d * 0.05, 0.1, zg + 2.15, zg - 0.2)
            # 꺼진 トタン 지붕: 앞·뒤 끝 2.15 → 가운데 1.35 (두 장, 가운데에서 꺾임)
            m0, m1 = o - d * A / 2, o + d * A / 2
            for (p0, z0_), (p1, z1_) in (((m0, 2.15), (o, 1.35)), ((o, 1.35), (m1, 2.2))):
                L_ = float(np.linalg.norm(p1 - p0)); u = (p1 - p0) / L_
                for t0 in np.arange(0, L_, 0.3):
                    t1 = min(L_, t0 + 0.3); za = z0_ + (z1_ - z0_) * t0 / L_; zb = z0_ + (z1_ - z0_) * t1 / L_
                    box_q(wm, "X_ladder", p0 + u * t0, p0 + u * t1, B + 0.3, zg + max(za, zb) + 0.02, zg + min(za, zb))
            # 마루: 구멍(c ~ c + d·2.9, 폭 1.3) 밖만 판, 구멍 가장자리 판 두 장은 구멍 쪽으로 기움
            for t0 in np.arange(-A / 2, A / 2, 0.3):
                for s0 in np.arange(-B / 2 + 0.05, B / 2 - 0.05, 0.3):
                    q = o + d * (t0 + 0.15) + n * (s0 + 0.15); al = float((q - c) @ d); ac = float((q - c) @ n)
                    if -0.2 < al < 2.9 and abs(ac) < 0.8: continue
                    box_q(wm, "W_itabei", q - d * 0.15, q + d * 0.15, 0.29, zg + 0.12, zg + 0.08)
            for sg in (-1, 1):
                q = c + d * 0.9 + n * sg * 0.75
                box_q(wm, "W_itabei", q - d * 0.6, q + d * 0.6, 0.25, zg + 0.1, zg - 0.25)
            # 짐: 서쪽(+n) 벽 따라 상자·통 — 문에서 구멍을 가림
            for j, (al, h_) in enumerate(((0.4, 0.9), (1.2, 1.3), (2.0, 0.7), (2.7, 1.1))):
                q = c + d * al + n * 1.0
                box_q(wm, "W_itabei" if j % 2 else "W_steps", q - d * 0.3, q + d * 0.3, 0.5, zg + 0.12 + h_, zg + 0.12)
            q = c - d * 0.5 - n * 0.2
            box_q(wm, "W_steps", q - n * 0.35, q + n * 0.35, 0.5, zg + 0.12 + 1.0, zg + 0.12)            # 문 들어서면 앞을 막는 짐(옆으로 비켜 들어감)
        elif nm == "①":
            # 大正 배수지 점검구: 法面에 박은 콘크리트 坑門(면벽 2.5 × 3.0, 두께 0.35) + 1.3 × 2.25 구멍 + 녹슨 철문(안쪽 경첩, 바깥으로 35° 열림)
            fw, fh = w + 1.0, hc + 0.8
            for sg in (-1, 1):
                q0 = c + n * sg * (w / 2 - 0.1); q1 = c + n * sg * (fw / 2)
                box_q(wm, "W_portal", (q0 + q1) / 2 - d * 0.1, (q0 + q1) / 2 + d * 0.25, float(np.linalg.norm(q1 - q0)) + 0.2, z + fh, z - 0.4)
            box_q(wm, "W_portal", c - n * fw / 2 - d * 0.1, c + n * fw / 2 - d * 0.1, 0.35, z + fh, z + hc)            # 상인방(면벽 위)
            box_q(wm, "W_portal", c - n * fw / 2 - d * 0.1, c + n * fw / 2 - d * 0.1, 0.45, z + fh + 0.08, z + fh)     # 갓
            for sg in (-1, 1):                                                                                          # 날개벽(法面 따라 뒤로)
                q = c + n * sg * (fw / 2 + 0.1)
                box_q(wm, "W_portal", q - d * 0.1, q + d * 2.2, 0.25, z + fh, z - 0.4)
            hinge = c - n * (w / 2 - 0.05) - d * 0.05; ang = math.radians(-35.0)
            v = np.array([n[0] * math.cos(ang) - n[1] * math.sin(ang), n[0] * math.sin(ang) + n[1] * math.cos(ang)])
            if float(v @ d) > 0: v = np.array([n[0] * math.cos(-ang) - n[1] * math.sin(-ang), n[0] * math.sin(-ang) + n[1] * math.cos(-ang)])
            box_q(wm, "X_ladder", hinge, hinge + v * (w - 0.1), 0.05, z + hc - 0.05, z + 0.05)                            # 문짝(바깥 = −d 쪽으로 열림)
            for zz in (z + 0.4, z + hc - 0.4): box_q(wm, "X_ladder", hinge - v * 0.02, hinge + v * 0.08, 0.09, zz + 0.06, zz - 0.06)
            box_q(wm, "X_ladder", c - d * 0.1 - n * 0.01, c - d * 0.1 + n * 0.01, 0.02, z + hc + 0.35, z + hc + 0.12)    # 상인방 녹 자국 대신 작은 표찰 자리
        else:
            # 末社 뒤 돌뚜껑: 1.3 m 네모 화강석 판(두께 0.15, 땅 + 3 cm), 손가락 걸 홈 둘 — 밖에서는 그냥 돌판(안에서만 열림)
            box_q(wm, "W_ishigaki", c - d * 0.65, c + d * 0.65, 1.3, z + 0.03, z - 0.12)
            for sg in (-1, 1):
                q = c + n * sg * 0.45
                box_q(wm, "W_portal", q - d * 0.08, q + d * 0.08, 0.06, z + 0.035, z + 0.0)
_secret_gates()
X1_bridge()
# 곁길 입구 가로 그레이팅: 길이 셋 이상 만나는 점에서 가장 넓은 길보다 0.8 m 넘게 좁은 골목 쪽
OUTK = ("lane", "shortcut", "shop", "sando", "plaza")
adj = {}
for a, b, pid in D["edges"]:
    if pid in PW and PW[pid]["kind"] in OUTK:
        adj.setdefault(a, []).append((pid, b)); adj.setdefault(b, []).append((pid, a))
for nd, lst in adj.items():
    if nd not in D["nodes"] or len({p for p, _ in lst}) < 2: continue
    c = np.asarray(D["nodes"][nd][:3], float)
    if not near_play([c[0]], [c[1]])[0]: continue
    wide = max(PW[p]["w"] for p, _ in lst)
    for pid, other in lst:
        w_ = PW[pid]["w"]
        if w_ > wide - 0.8 or other not in D["nodes"]: continue
        o = np.asarray(D["nodes"][other][:2], float); u = o - c[:2]; L = np.linalg.norm(u)
        dd = wide / 2 + 0.35
        if L < dd + 0.6: continue
        u = u / L; n = np.array([-u[1], u[0]])
        Pp = np.asarray([q[:3] for q in PW[pid]["pts"]], float)
        cc = c[:2] + u * dd; z = float(Pp[np.argmin(np.linalg.norm(Pp[:, :2] - cc, axis=1)), 2]) if len(Pp[0]) > 2 else hz(*cc)
        box_q(wm, "W_grating", cc - n * (w_ / 2 - 0.05), cc + n * (w_ / 2 - 0.05), 0.25, z + 0.05, z - 0.12)
        FIN_STAT["mouth"] += 1
print("마감", FIN_STAT)
# 현관 접근(approaches): 계단·층계참·土間コン 길·F 다리판 + 포치 + 門柱·우편함 + 掘込車庫/物置 + 손잡이
def flight(m, mat, a, b, w, n):
    a, b = np.asarray(a, float), np.asarray(b, float)
    for i in range(n):
        p = a + (b - a) * (i / n); q = a + (b - a) * ((i + 1) / n)
        top = max(p[2], q[2]) if b[2] > a[2] else min(p[2], q[2]) + abs(b[2] - a[2]) / n
        box_q(m, mat, p, q, w, top, min(a[2], b[2]) - 0.3)
for ap in D.get("approaches", []):
    a0 = np.asarray(ap["a"], float)
    if not near_play([a0[0]], [a0[1]])[0]: continue
    for sg in ap.get("segs") or [dict(kind="stairs", a=ap["a"], b=ap["b"], w=ap["w"], steps=ap["steps"])]:
        A_, B_ = np.asarray(sg["a"], float), np.asarray(sg["b"], float)
        if sg["kind"] == "stairs" and sg["steps"] > 0:
            flight(wm, "W_steps", A_, B_, sg["w"], sg["steps"])
            if ap.get("handrail"):
                d = B_[:2] - A_[:2]; L = np.linalg.norm(d) or 1; nn = np.array([-d[1], d[0]]) / L * (sg["w"] / 2 + 0.05)
                pipe_rail(wm, "X_handrail", [(A_[0] + nn[0], A_[1] + nn[1], A_[2]), (B_[0] + nn[0], B_[1] + nn[1], B_[2])], 0.85, gap=1.5)
        elif sg["kind"] == "bridge":
            box_q(wm, "W_bridge_plank", A_, B_, sg["w"], A_[2] + 0.05, A_[2] - 0.2)
            d = B_[:2] - A_[:2]; L = np.linalg.norm(d) or 1; nn = np.array([-d[1], d[0]]) / L * (sg["w"] / 2)
            for sd in (1, -1): pipe_rail(wm, "X_handrail", [(A_[0] + nn[0] * sd, A_[1] + nn[1] * sd, A_[2]), (B_[0] + nn[0] * sd, B_[1] + nn[1] * sd, B_[2])], 1.0, gap=1.2)
        else:   # walk / landing: 土間コン 판
            z = max(A_[2], B_[2]) if sg["kind"] == "landing" else None
            if z is None:
                ribbon(wm, "W_doma", [A_, B_], sg["w"], lift=0.04, mode="path")
            else:
                box_q(wm, "W_steps", A_, B_ + (B_ - A_) * 0.0, sg["w"], z + 0.02, z - 0.3)
    po = ap.get("porch")
    if po:
        c = np.asarray(po["c"], float); dv = np.asarray(po["dir"], float)
        box_q(wm, "W_porch", c - dv * po["d"] / 2, c + dv * po["d"] / 2, po["w"], po["z"], po["z"] - 0.4)
    g = ap.get("gate")
    if g:
        for k_, pnt in enumerate((g["a"], g["b"])):
            pnt = np.asarray(pnt, float); dv = np.asarray(ap["door_face"], float)
            box_q(wm, "W_gatepost", pnt[:2] - dv * 0.12, pnt[:2] + dv * 0.12, 0.25, pnt[2] + g["h"], pnt[2] - 0.1)
            box_q(wm, "W_steps", pnt[:2] - dv * 0.16, pnt[:2] + dv * 0.16, 0.33, pnt[2] + g["h"] + 0.06, pnt[2] + g["h"])   # 갓돌
            if k_ == 0:
                box_q(wm, "W_plate", pnt[:2] - dv * 0.13, pnt[:2] - dv * 0.15, 0.18, pnt[2] + g["h"] - 0.25, pnt[2] + g["h"] - 0.5)  # 문패
                box_q(wm, "W_frame", pnt[:2] - dv * 0.13, pnt[:2] - dv * 0.16, 0.09, pnt[2] + g["h"] - 0.62, pnt[2] + g["h"] - 0.78) # 인터폰
            else:
                box_q(wm, "W_lamp", pnt[:2] - dv * 0.09, pnt[:2] + dv * 0.09, 0.18, pnt[2] + g["h"] + 0.3, pnt[2] + g["h"] + 0.06)  # 문등
            if k_ == 0 and g.get("mailbox"):                       # 집 우편함(빨간 우체통 아님): 짙은 쇠 상자 + 넣는 구멍 덮개
                box_q(wm, "W_mailbox", pnt[:2] - dv * 0.13, pnt[:2] - dv * 0.30, 0.32, pnt[2] + 1.05, pnt[2] + 0.75)
                box_q(wm, "W_frame", pnt[:2] - dv * 0.30, pnt[:2] - dv * 0.31, 0.22, pnt[2] + 1.0, pnt[2] + 0.95)
    gr = ap.get("garage")
    if gr:
        c = np.asarray(gr["c"], float); dv = np.asarray(gr["dir"], float); nn = np.array([-dv[1], dv[0]])
        z, w, d_, h = gr["z"], gr["w"], gr["d"], gr["h"]
        back = c + dv * d_
        for sd in (1, -1):                       # 옆벽
            o = nn * sd * (w / 2 + 0.1)
            box_q(wm, "W_garage", c + o, back + o, 0.2, z + h + 0.2, z - 0.2)
        box_q(wm, "W_garage", back - dv * 0.1, back + dv * 0.1, w + 0.4, z + h + 0.2, z - 0.2)   # 뒷벽
        box_q(wm, "W_garage", c, back, w + 0.4, z + h + 0.25, z + h)                              # 천장(위 = 앞마당)
        box_q(wm, "W_shutter", c - dv * 0.02, c + dv * 0.1, w, z + h, z)                           # 셔터·물치 문
        for zz in np.arange(z + 0.2, z + h - 0.05, 0.22):                                          # 셔터 골(가로 줄)
            box_q(wm, "W_frame", c - dv * 0.035, c - dv * 0.02, w - 0.04, zz + 0.012, zz)
        box_q(wm, "W_shutter", c - dv * 0.05, c + dv * 0.2, w + 0.1, z + h + 0.2, z + h - 0.05)     # 셔터 통
        box_q(wm, "W_garage", c - dv * 0.15, c + dv * 0.15, w + 0.4, z + h + 0.25, z + h)          # 상인방

wc = {"W_doma": hexc("#c9c5bb"), "W_porch": hexc("#b7a99a"), "W_gatepost": hexc("#8c8379"), "W_mailbox": hexc("#5e5a54"), "W_plate": hexc("#d8d0bc"), "W_frame": hexc("#3a3c3e"), "W_lamp": hexc("#efe6c8"),
      "W_garage": hexc("#bdbab2"), "W_shutter": hexc("#8f969c"), "W_bridge_plank": hexc("#6d5a46"),
      "W_tunnel": hexc("#8d8a83"), "W_tunnel_floor": hexc("#5f5c56"), "W_portal": hexc("#a8a196"), "W_kiso": hexc("#b9b5ab"), "W_grating": hexc("#3a3a3a"), "W_weep": hexc("#2b2a27"), "W_stain": hexc("#55534c"), "W_ditch_lid": hexc("#a9a59b"), "W_ditch_open": hexc("#6d6a62"), "W_ishizumi": hexc("#7a6a58"), "W_kenchi": hexc("#9aa0a2"), "W_rc": hexc("#c4c2bc"), "W_steps": hexc("#d8d2c4"),
      "W_ishigaki": hexc("#8a8170"), "W_block_wall": hexc("#b5b5ad"), "W_low_wall": hexc("#a7a79a"), "W_itabei": hexc("#5b4433"), "W_plant_box": hexc("#6f9a4a")}
wc.update({"X_" + k: hexc(v) for k, v in RAILC.items()})
wc["X_reflector"] = hexc("#f08a1c")          # 가드레일 視線誘導標(주황 반사판)
# 기어오르는 곳(climbs): 높이 1 m 넘으면 쇠 사다리(두 기둥 + 30 cm 가로대), 낮으면 디딤돌 두 개.
def _merge_climbs(cls):
    """같은 길에서 1.5 m 안에 겹친 climbs(grade 가 한 벽을 두세 번 찍음)는 하나로: 가장 높은 윗끝, 가장 낮은 아랫끝.
    2026-12-11 검수: INF05·INF14 에서 돌계단 두세 개가 겹쳐 쐐기 덩어리로 보였음."""
    out = []
    for c in cls:
        x, y, z = c["at"]; top = z + c["h"]
        for o in out:
            if o["path"] == c["path"] and np.hypot(o["at"][0] - x, o["at"][1] - y) < 1.5:
                if top > o["at"][2] + o["h"]: o["at"][0], o["at"][1] = x, y
                lo = min(o["at"][2], z); o["h"] = max(o["at"][2] + o["h"], top) - lo; o["at"][2] = lo
                break
        else:
            out.append(dict(path=c["path"], at=[x, y, z], h=c["h"]))
    return out
for cl in _merge_climbs(D.get("climbs", [])):
    x, y, z = cl["at"]; h = cl["h"]
    PP = next((np.asarray([q[:2] for q in P["pts"]], float) for P in D["paths"] if P["id"] == cl["path"]), None)
    t = np.array([1.0, 0.0])
    if PP is not None and len(PP) > 1:
        k = int(np.argmin(np.linalg.norm(PP - [x, y], axis=1))); a, b = PP[max(k - 1, 0)], PP[min(k + 1, len(PP) - 1)]
        if np.linalg.norm(b - a) > 1e-6: t = (b - a) / np.linalg.norm(b - a)
    n = np.array([-t[1], t[0]]); c = np.array([x, y])
    if h >= 1.0:   # 사다리 대신 벽 앞 좁은 돌계단(사용자 2026-12-10: 주거·공공 공간 사다리 금지): 낮은 쪽에서 벽으로 오름
        if hz(*(c + t * 1.0)) < hz(*(c - t * 1.0)): t = -t
        _climb_stair(wm, c, t, z, h, 0.8)
    else:
        for k2, f in enumerate((0.35, 0.7)):
            q = c - t * (0.6 - 0.3 * k2)
            box_q(wm, "W_steps", q - t * 0.18, q + t * 0.18, 0.6, z + h * f, z - 0.2)
wc["X_ladder"] = hexc("#5b6168")
# 이유물(features, tools/plan10/reasons.py): 길이 꺾이는 까닭. 블록아웃 모양만 — 언리얼에선 Fab 나무·바위·사당으로 바꿔 낌.
def _ngon(c, r, n=8, rot=0.0, jit=None):
    return [(c[0] + r * (jit[k] if jit else 1) * math.cos(rot + 2 * math.pi * k / n), c[1] + r * (jit[k] if jit else 1) * math.sin(rot + 2 * math.pi * k / n)) for k in range(n)]
for f in D.get("features", []):
    c = f["at"][:2]; z = f["at"][2]; t = f["type"]
    if not near_play([c[0]], [c[1]]).any(): continue
    if t in ("big_tree", "kaki"):
        # 언리얼에선 live/features.py 가 카드 나무(megatree.py)로 세움 → 블록아웃 나무는 BLOCKOUT_TREES=1 일 때만
        if not os.environ.get("BLOCKOUT_TREES"): continue
        big = t == "big_tree"
        prism(wm, "F_trunk", _ngon(c, 0.45 if big else 0.18), z - 0.3, z + (4.5 if big else 2.2))
        R0 = 4.2 if big else 2.0; z1 = z + (4.0 if big else 2.0); z2 = z + f["h"]
        prism(wm, "F_crown", _ngon(c, R0 * 0.75, 10, 0.3), z1, z1 + (z2 - z1) * 0.3)
        prism(wm, "F_crown", _ngon(c, R0, 10), z1 + (z2 - z1) * 0.3, z1 + (z2 - z1) * 0.75)
        prism(wm, "F_crown", _ngon(c, R0 * 0.6, 10, 0.2), z1 + (z2 - z1) * 0.75, z2)
    elif t == "hokora":
        prism(wm, "F_stone", _ngon(c, 0.7, 4, math.pi / 4), z - 0.2, z + 0.5)
        prism(wm, "F_hokora", _ngon(c, 0.42, 4, math.pi / 4), z + 0.5, z + 1.15)
        prism(wm, "F_roof", _ngon(c, 0.62, 4, math.pi / 4), z + 1.15, z + 1.3)
        prism(wm, "F_roof", _ngon(c, 0.35, 4, math.pi / 4), z + 1.3, z + 1.55)
    elif t == "well":
        prism(wm, "F_stone", _ngon(c, 0.75, 10), z - 0.2, z + 0.75)
        prism(wm, "W_grating", _ngon(c, 0.6, 10), z + 0.75, z + 0.78)
    elif t == "rock":
        jit = [1.0, 0.8, 1.1, 0.7, 0.95, 1.05, 0.75]
        prism(wm, "F_rock", _ngon(c, 0.9, 7, 0.4, jit), z - 0.3, z + 0.8)
        prism(wm, "F_rock", _ngon(c, 0.6, 7, 0.9, jit), z + 0.8, z + 1.4)
wc.update({"F_trunk": hexc("#5a4636"), "F_crown": hexc("#4f6b3a"), "F_stone": hexc("#9a958a"), "F_hokora": hexc("#8a5a3a"),
           "F_roof": hexc("#4a4a4a"), "F_rock": hexc("#7f7a70")})
write_glb(os.path.join(OUT, "SM_Walls.glb"), wm, wc)
json.dump(SIGNS, open(os.path.join(OUT, "signs.json"), "w"), ensure_ascii=False, indent=1)
json.dump(APART_DOORS, open(os.path.join(OUT, "apart_doors.json"), "w"), ensure_ascii=False, indent=1)

# ------------------------------------------------------------------ 4b. 언리얼 스플라인용 곡선(splines.json)
# 휜 벽·난간·측구를 언리얼에서 Fab 모듈(돌담 조각·난간 토막·U자 측구 토막)로 바꿔 깔 때 쓰는 선.
# 좌표는 언리얼 cm(X = x·100, Y = -y·100, Z = z·100). 직선 토막 메시(지금 glb)는 블록아웃용 대체물.
json.dump([dict(id=f["id"], type=f["type"], at_cm=[round(f["at"][0] * 100, 1), round(-f["at"][1] * 100, 1), round(f["at"][2] * 100, 1)], r_cm=round(f["r"] * 100), h_cm=round(f["h"] * 100), why=f["why"])
           for f in D.get("features", [])], open(os.path.join(OUT, "features.json"), "w"), ensure_ascii=False, indent=1)
def ue(p, z): return [round(p[0] * 100, 1), round(-p[1] * 100, 1), round(z * 100, 1)]
SPL = []
for i, w in enumerate(D.get("retaining", [])):
    P = w["pts"]
    if i in G.dissolved: continue
    if not near_play([q[0] for q in P], [q[1] for q in P]).any(): continue
    SPL.append(dict(kind="wall_" + w["kind"], curved=bool(w.get("curved")), face_hi=w["hi"], h_cm=round(w["h"] * 100),
                    pts=[ue(q, b_) for q, b_ in zip(P, w["bot"])], top=[round(t * 100, 1) for t in w["top"]]))
    if w["cap"] == "fence":
        _rt = rail_geo.fit_type(w.get("rail") or "pipe_galv", P)
        if _rt:
            for piece in _fence_pieces(np.asarray(P, float), np.asarray(w["top"], float)):
                SPL.append(dict(kind="rail_" + _rt, curved=bool(w.get("curved")), pts=[ue(q, q[2]) for q in piece]))
    elif w["cap"] == "block": SPL.append(dict(kind="block_fence", curved=bool(w.get("curved")), pts=[ue(q, t) for q, t in zip(P, w["top"])]))
for g in D.get("guards", []):
    rt = rail_geo.fit_type(g.get("rail") or "pipe_galv", g["pts"]) if g["kind"] == "rail" else "dodome"
    if rt is None: continue
    SPL.append(dict(kind="rail_" + rt if g["kind"] == "rail" else "dodome_block", curved=False, pts=[ue(q, q[2]) for q in g["pts"]]))
for dr in D.get("drains", []):
    SPL.append(dict(kind="drain_" + dr["type"], lid=dr["lid"], w_cm=round(dr["w"] * 100), curved=True, pts=[ue(q, q[2]) for q in dr["pts"]]))
json.dump(dict(note="UE cm. wall_*: pts = 벽면 아래 선(bot), top = 점마다 윗높이 cm, face_hi = 높은 쪽(+1 선 왼쪽, 설계 좌표 기준). rail/fence/drain: pts = 바닥 선.",
               curves=SPL), open(os.path.join(OUT, "splines.json"), "w"), ensure_ascii=False)
print("rails fit", RAIL_FIT)
print("splines", len(SPL), "curved", sum(c["curved"] for c in SPL))

# ------------------------------------------------------------------ 5. 표식(노드·스팟) → 언리얼 쪽에서 쓰는 점 목록
marks = dict(nodes=D["nodes"], spots={k: dict(c=v.get("c") or v.get("center"), r=v.get("r")) for k, v in D["spots"].items()},
             main_route=D["main_route"]["waypoints"], sightline=D["meta"]["sightline"])
json.dump(marks, open(os.path.join(OUT, "marks.json"), "w"), ensure_ascii=False)
print("terrain grid", nx, "x", ny, "bbox", (X0, Y0, X1, Y1))
