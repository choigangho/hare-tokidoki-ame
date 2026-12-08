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

terr = Mesh()
ny, nx = H.shape
V = np.stack([GX.ravel(), GY.ravel(), H.ravel()], 1)
ii = np.arange(ny * nx).reshape(ny, nx)
a, b, c, d = ii[:-1, :-1], ii[:-1, 1:], ii[1:, 1:], ii[1:, :-1]
# 칸마다 재질: 흙(자연) / 석축 단(채움으로 바뀐 곳) — 블록아웃이라 색만
changed = np.abs(H - H0) > 0.05
cell_chg = changed[:-1, :-1] | changed[:-1, 1:] | changed[1:, 1:] | changed[1:, :-1]
inside = np.zeros_like(cell_chg)
from matplotlib.path import Path as MPath
cp = np.stack([(GX[:-1, :-1] + S / 2).ravel(), (GY[:-1, :-1] + S / 2).ravel()], 1)
inside = MPath(B).contains_points(cp).reshape(cell_chg.shape)
keep = near_play(cp[:, 0], cp[:, 1]).reshape(cell_chg.shape)      # 범위 밖 먼 땅은 버림
# 45° 넘는 칸 = 법면(法面: 모르타르 뿜칠·풀 덮개). 벽 몸통 밑에 숨는 칸도 있지만 보이는 곳은 맨흙이 아니게.
dzc = np.maximum.reduce([np.abs(H[:-1, :-1] - H[1:, 1:]), np.abs(H[:-1, 1:] - H[1:, :-1])]) / (S * 1.414)
steep = (dzc > 1.0) & inside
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
MC = {"asphalt": "#4a4a4a", "asphalt_patch": "#6e6e6e", "asphalt_old": "#8c8577", "color_asphalt": "#b5523b", "conc_ring": "#b9b4a6",
      "conc_plain": "#cfcac0", "conc_stair": "#9fb6c9", "conc_wet": "#5d7b74", "conc_stair_wet": "#5d7b74", "ishidan": "#e0b84f",
      "ishidan_moss": "#7fa05a", "ishidatami": "#d9a441", "interlocking": "#c98d5a", "station_tile": "#2a9d8f", "steel_deck": "#2f6fb0",
      "steel_ladder": "#1d3f6e", "roof_sheet": "#c0392b", "indoor": "#e0306a", "dirt_trail": "#8d5a2b", "dirt_steps": "#5d3a1a"}
PW = {P["id"]: P for P in D["paths"]}
roads = Mesh()

def _dense(pts, step=0.5):
    seg = []
    for p, q in zip(pts, pts[1:]):
        n = max(1, int(np.hypot(*(q[:2] - p[:2])) / step))
        for k in range(n): seg.append(p + (q - p) * k / n)
    seg.append(pts[-1]); return np.asarray(seg)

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
        zl, zr = (hz(*l), hz(*r)) if mode == "drape" else (z, z)
        L.append((l[0], l[1], zl + lift)); R.append((r[0], r[1], zr + lift))
    nk = near_play(seg[:, 0], seg[:, 1])
    for k in range(len(seg) - 1):
        if not (nk[k] or nk[k + 1]): continue          # 범위 밖 토막
        if me is not None:
            mid = (seg[k] + seg[k + 1]) / 2
            if G.owner_at(mid[0], mid[1]) not in (me, -1): continue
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

def stairs(m, mat, pts, w, rise=0.165, me=None):
    """계단 길: 경사로 대신 디딤판(한 단 약 16.5 cm). 디딤판 밑은 경사면 아래까지 채움."""
    pts = np.asarray(pts, float)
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
            if me is not None and G.owner_at(mid[0], mid[1]) not in (me, -1): continue
            top = max(a[2], b[2])      # 디딤판 윗면 = 그 단의 높은 끝
            box_q(m, mat, a, b, w, top + 0.02, min(a[2], b[2]) - 0.25)

STAIR_KINDS = {"stair", "sando"}
for s in FIN["surfaces"]:
    P = PW.get(s.get("path") or s.get("id")) or {}
    w = P.get("w", 2.0)
    k = P.get("kind")
    if k in ("tunnel", "ustair", "indoor", "through"): continue
    if P.get("host"): ribbon(roads, "R_" + s["mat"], s["pts"], w, lift=0.03, mode="flat"); continue   # 지붕 위·건물에 걸친 길
    me = G.order.get(P.get("id"))
    if k in STAIR_KINDS: stairs(roads, "R_" + s["mat"], s["pts"], w, me=me); continue
    ribbon(roads, "R_" + s["mat"], s["pts"], w, lift=0.03, thick=(0.35 if k in ("bridge", "station") else 0.0),
           mode="flat" if k in ("bridge", "station") else "path", me=me)
for P in D["paths"]:
    if P["src"] == "INF":
        ribbon(roads, "R_informal" if P.get("purpose") != "roji" else "R_roji", P["pts"], max(P["w"], 0.8), lift=0.04,
               mode="path" if P.get("host") else "drape")          # 지붕 위 자리는 지붕 높이 그대로
    elif P["kind"] in ("bridge",) and P["src"] == "SCH":
        ribbon(roads, "R_school_bridge", P["pts"], P["w"], lift=0.0, thick=0.35, mode="flat")
rc = {"R_" + k: hexc(v) for k, v in MC.items()}
rc.update({"R_informal": hexc("#c06a2b"), "R_roji": hexc("#8e24aa"), "R_school_bridge": hexc("#b0b8c4")})
write_glb(os.path.join(OUT, "SM_Paths.glb"), roads, rc)

# ------------------------------------------------------------------ 3. 집
bm = Mesh()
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
for b in D["buildings"]:
    if b["src"] == "LOT": continue          # 일반 집은 make_houses.py(SM_Houses)
    if not b["play"] and CUT >= 0: continue   # 범위 밖 배경 건물은 안 지음(원경은 나중에)
    prism(bm, bmat(b) if b["play"] else "B_outside", b["poly"], b["z0"], b["top"])
write_glb(os.path.join(OUT, "SM_Buildings.glb"), bm,
          {"B_house": hexc("#d9d4c7"), "B_small": hexc("#c8b79a"), "B_hang": hexc("#bfc6cf"), "B_special": hexc("#e8a07a"),
           "B_school": hexc("#eef0f2"), "B_screen": hexc("#b39ddb"), "B_outside": hexc("#9a9a9a")})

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
def pipe_rail(m, mat, pts, h=1.1, gap=2.0, r=0.03):
    """파이프 난간: 기둥(gap 간격) + 가로대 2줄. pts = [(x, y, 바닥 z)]. 판자 벽보다 가볍게 보임."""
    pts = [np.asarray(p, float) for p in pts]
    for p, q in zip(pts, pts[1:]):
        L = np.hypot(*(q[:2] - p[:2]))
        if L < 1e-3 or not near_play([p[0], q[0]], [p[1], q[1]]).any(): continue
        for zz in (h * 0.5, h):
            box_q(m, mat, (p[0], p[1]), (q[0], q[1]), r * 2, max(p[2], q[2]) + zz + r, max(p[2], q[2]) + zz - r) if abs(p[2] - q[2]) < 0.05 else \
                _sloped_bar(m, mat, p, q, zz, r)
        n = max(1, int(L / gap))
        for k in range(n + 1):
            c = p + (q - p) * (k / n); t = (q[:2] - p[:2]) / L
            box_q(m, mat, c[:2] - t * r, c[:2] + t * r, r * 2, c[2] + h, c[2] - 0.05)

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
RAILC = {"guardrail": "#ffffff", "bridge_rail": "#1f5fbf", "tamagaki": "#b08d57", "fall_fence": "#d81b60", "handrail": "#ff7043", "wall_handrail": "#ffab91",
         "kawa_rail": "#2e7d32", "rail_fence": "#222222", "culvert_rail": "#6a1b9a", "pipe_rail": "#ef6c00", "mesh_fence": "#5c6bc0"}
for e in FIN["edges"]:
    if e["cls"] == "rail":
        h = FIN["rail_types"][e["type"]]["h"]
        pts = [(p[0], p[1], (p[2] if len(p) > 2 else hz(p[0], p[1]))) for p in e["pts"]]
        if e["type"] in ("pipe_rail", "fall_fence", "handrail", "wall_handrail", "kawa_rail", "guardrail"):
            pipe_rail(wm, "X_" + e["type"], pts, h)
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

def retaining_wall(m, w):
    """옹벽: 벽면(낮은 쪽을 봄)·갓돌 윗면·양 끝 마구리를 이음매 없는 띠로. 휜 벽(curved)은 grade.smooth_line 으로 이미 곡선."""
    P = np.asarray(w["pts"], float); top = np.asarray(w["top"], float); botv = np.asarray(w["bot"], float) - 0.3
    if len(P) < 2 or not near_play(P[:, 0], P[:, 1]).any(): return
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
        pipe_rail(m, "X_pipe_rail", [(p[0], p[1], t_) for p, t_ in zip(P, top)], 1.1)
    elif w["cap"] == "block":
        wall(m, "W_block_wall", [(p[0], p[1], t_) for p, t_ in zip(P, top)], 0.4, t=0.15, base=None)
for w in D.get("retaining", []):
    retaining_wall(wm, w)
# 기초 치마벽(foundations): 집·건물 바닥(z0)과 그보다 낮은 바깥 땅 사이(떠 보이는 집 없앰). 바깥을 보는 면 + 두께 0.25 m.
for f in D.get("foundations", []):
    P = np.asarray(f["pts"], float); o2 = np.asarray(f["out"], float); mat = "W_" + f["kind"]
    if len(P) < 2 or not near_play(P[:, 0], P[:, 1]).any(): continue
    a, b = P[0] - (P[1] - P[0]) / max(np.linalg.norm(P[1] - P[0]), 1e-6) * 0.25, P[-1] + (P[-1] - P[-2]) / max(np.linalg.norm(P[-1] - P[-2]), 1e-6) * 0.25
    bot = min(f["bot"]) - 0.3
    box_q(wm, mat, a - o2 * 0.11, b - o2 * 0.11, 0.25, f["top"] + 0.05, bot)
# 측구(drains): 길 가장자리(좁은 골목은 가운데) 덮개 띠 + 낮은 끝 집수정(桝) 뚜껑
for dr in D.get("drains", []):
    mat = {"grating": "W_grating", "concrete": "W_ditch_lid", "open": "W_ditch_open"}[dr["lid"]]
    ribbon(wm, mat, dr["pts"], dr["w"], lift=0.045, mode="path")
for o in D.get("outfalls", []):
    p = np.asarray(o["at"], float)
    if near_play([p[0]], [p[1]])[0]: box_q(wm, "W_grating", p[:2] - [0.25, 0], p[:2] + [0.25, 0], 0.5, p[2] + 0.05, p[2] - 0.6)
# 벽도 집도 없는 단차(guards): 떨어지는 쪽 転落防止 파이프 난간 / 솟는 쪽 土留め 블록
for g in D.get("guards", []):
    if g["kind"] == "rail": pipe_rail(wm, "X_pipe_rail", g["pts"], 1.1)
    else: wall(wm, "W_block_wall", g["pts"], min(g["h"], 0.8), t=0.15, base=None)
# 현관 계단(approaches): 길 가장자리 → 단 끝. F(매달린 집)는 길 높이 판 하나.
for ap in D.get("approaches", []):
    a, b = np.asarray(ap["a"], float), np.asarray(ap["b"], float)
    if not near_play([a[0]], [a[1]])[0]: continue
    if ap["steps"] == 0:
        box_q(wm, "W_steps", a, b, ap["w"], a[2] + 0.05, a[2] - 0.25); continue
    n = ap["steps"]
    for i in range(n):
        p = a + (b - a) * (i / n); q = a + (b - a) * ((i + 1) / n)
        top = max(p[2], q[2]) if b[2] > a[2] else min(p[2], q[2]) + (abs(b[2] - a[2]) / n)
        box_q(wm, "W_steps", p, q, ap["w"], top, min(a[2], b[2]) - 0.3)
wc = {"W_kiso": hexc("#b9b5ab"), "W_grating": hexc("#3a3a3a"), "W_ditch_lid": hexc("#a9a59b"), "W_ditch_open": hexc("#6d6a62"), "W_ishizumi": hexc("#7a6a58"), "W_kenchi": hexc("#9aa0a2"), "W_rc": hexc("#c4c2bc"), "W_steps": hexc("#d8d2c4"),
      "W_ishigaki": hexc("#8a8170"), "W_block_wall": hexc("#b5b5ad"), "W_low_wall": hexc("#a7a79a"), "W_itabei": hexc("#5b4433"), "W_plant_box": hexc("#6f9a4a")}
wc.update({"X_" + k: hexc(v) for k, v in RAILC.items()})
write_glb(os.path.join(OUT, "SM_Walls.glb"), wm, wc)

# ------------------------------------------------------------------ 4b. 언리얼 스플라인용 곡선(splines.json)
# 휜 벽·난간·측구를 언리얼에서 Fab 모듈(돌담 조각·난간 토막·U자 측구 토막)로 바꿔 깔 때 쓰는 선.
# 좌표는 언리얼 cm(X = x·100, Y = -y·100, Z = z·100). 직선 토막 메시(지금 glb)는 블록아웃용 대체물.
def ue(p, z): return [round(p[0] * 100, 1), round(-p[1] * 100, 1), round(z * 100, 1)]
SPL = []
for w in D.get("retaining", []):
    P = w["pts"]
    if not near_play([q[0] for q in P], [q[1] for q in P]).any(): continue
    SPL.append(dict(kind="wall_" + w["kind"], curved=bool(w.get("curved")), face_hi=w["hi"], h_cm=round(w["h"] * 100),
                    pts=[ue(q, b_) for q, b_ in zip(P, w["bot"])], top=[round(t * 100, 1) for t in w["top"]]))
    if w["cap"] == "fence": SPL.append(dict(kind="rail_pipe", curved=bool(w.get("curved")), pts=[ue(q, t) for q, t in zip(P, w["top"])]))
    elif w["cap"] == "block": SPL.append(dict(kind="block_fence", curved=bool(w.get("curved")), pts=[ue(q, t) for q, t in zip(P, w["top"])]))
for g in D.get("guards", []):
    SPL.append(dict(kind="rail_pipe" if g["kind"] == "rail" else "dodome_block", curved=False, pts=[ue(q, q[2]) for q in g["pts"]]))
for dr in D.get("drains", []):
    SPL.append(dict(kind="drain_" + dr["type"], lid=dr["lid"], w_cm=round(dr["w"] * 100), curved=True, pts=[ue(q, q[2]) for q in dr["pts"]]))
json.dump(dict(note="UE cm. wall_*: pts = 벽면 아래 선(bot), top = 점마다 윗높이 cm, face_hi = 높은 쪽(+1 선 왼쪽, 설계 좌표 기준). rail/fence/drain: pts = 바닥 선.",
               curves=SPL), open(os.path.join(OUT, "splines.json"), "w"), ensure_ascii=False)
print("splines", len(SPL), "curved", sum(c["curved"] for c in SPL))

# ------------------------------------------------------------------ 5. 표식(노드·스팟) → 언리얼 쪽에서 쓰는 점 목록
marks = dict(nodes=D["nodes"], spots={k: dict(c=v.get("c") or v.get("center"), r=v.get("r")) for k, v in D["spots"].items()},
             main_route=D["main_route"]["waypoints"], sightline=D["meta"]["sightline"])
json.dump(marks, open(os.path.join(OUT, "marks.json"), "w"), ensure_ascii=False)
print("terrain grid", nx, "x", ny, "bbox", (X0, Y0, X1, Y1))
