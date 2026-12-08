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

# ------------------------------------------------------------------ glb 쓰기
class Mesh:
    def __init__(s): s.parts = {}          # 재질 이름 -> (verts list, idx list)
    def tri(s, mat, a, b, c):
        v, i = s.parts.setdefault(mat, ([], []))
        n = len(v); v.extend([a, b, c]); i.extend([n, n + 1, n + 2])
    def quad(s, mat, a, b, c, d):          # 반시계(위에서 볼 때) a b c d
        s.tri(mat, a, b, c); s.tri(mat, a, c, d)
    def grid(s, mat, V, I):                # 공유 정점 덩어리
        v, i = s.parts.setdefault(mat, ([], []))
        n = len(v); v.extend(map(tuple, V)); i.extend((np.asarray(I) + n).ravel().tolist())

COL = {}
UV_TILE = 2.0                          # 메가스캔 표면 한 장 ≈ 2 m
def write_glb(path, mesh, colors):
    bufs, views, accs, prims, mats = [], [], [], [], []
    off = 0
    def add(data, target):
        nonlocal off
        pad = (-len(data)) % 4
        bufs.append(data + b"\0" * pad)
        views.append(dict(buffer=0, byteOffset=off, byteLength=len(data), target=target))
        off += len(data) + pad
        return len(views) - 1
    for mname, (V, I) in mesh.parts.items():
        if not I: continue
        P = np.asarray(V, np.float32)
        G = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1).astype(np.float32)      # 설계 → glTF
        idx = np.asarray(I, np.uint32)
        # 면 법선(평평한 음영): 정점을 공유하지 않는 삼각형은 그대로, 공유 격자는 평균
        N = np.zeros_like(G)
        t = idx.reshape(-1, 3)
        fn = np.cross(G[t[:, 1]] - G[t[:, 0]], G[t[:, 2]] - G[t[:, 0]])
        for k in range(3): np.add.at(N, t[:, k], fn)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        # 월드 기준 상자 투영 UV(타일 UV_TILE m 한 장): 위를 보면 (x, y), 벽은 (가로 방향, z)
        nd = np.stack([N[:, 0], -N[:, 2], N[:, 1]], 1)                     # glTF 법선 → 설계 좌표
        ax, ay, az = np.abs(nd).T
        UV = np.where((az >= 0.6)[:, None], P[:, [0, 1]],
                      np.where((ax > ay)[:, None], P[:, [1, 2]], P[:, [0, 2]]))
        UV = (UV * np.array([1.0, -1.0]) / UV_TILE).astype(np.float32)
        vp = add(G.tobytes(), 34962); vn = add(N.astype(np.float32).tobytes(), 34962); vt = add(UV.tobytes(), 34962); vi = add(idx.tobytes(), 34963)
        accs.append(dict(bufferView=vp, componentType=5126, count=len(G), type="VEC3", min=G.min(0).tolist(), max=G.max(0).tolist()))
        accs.append(dict(bufferView=vn, componentType=5126, count=len(G), type="VEC3"))
        accs.append(dict(bufferView=vt, componentType=5126, count=len(G), type="VEC2"))
        accs.append(dict(bufferView=vi, componentType=5125, count=len(idx), type="SCALAR"))
        c = colors.get(mname, (0.6, 0.6, 0.6))
        mats.append(dict(name=mname, pbrMetallicRoughness=dict(baseColorFactor=[*c, 1.0], metallicFactor=0.0, roughnessFactor=0.9)))
        prims.append(dict(attributes=dict(POSITION=len(accs) - 4, NORMAL=len(accs) - 3, TEXCOORD_0=len(accs) - 2), indices=len(accs) - 1, material=len(mats) - 1))
    name = os.path.splitext(os.path.basename(path))[0]
    gj = dict(asset=dict(version="2.0", generator="hare-tokidoki-ame tools/ue/make_meshes.py"), scene=0, scenes=[dict(nodes=[0])],
              nodes=[dict(name=name, mesh=0)], meshes=[dict(name=name, primitives=prims)], materials=mats,
              accessors=accs, bufferViews=views, buffers=[dict(byteLength=off)])
    js = json.dumps(gj, ensure_ascii=False).encode("utf8"); js += b" " * ((-len(js)) % 4)
    bin_ = b"".join(bufs)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(bin_), 0x004E4942)); f.write(bin_)
    nt = sum(len(i) // 3 for _, i in mesh.parts.values())
    print(f"wrote {path}  tris {nt}  mats {len(mats)}")

def hexc(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

# ------------------------------------------------------------------ 1. 지형
B = np.array(D["boundary"])
X0, Y0 = math.floor(B[:, 0].min()) - 14, math.floor(B[:, 1].min()) - 14
X1, Y1 = math.ceil(B[:, 0].max()) + 14, math.ceil(B[:, 1].max()) + 14
S = 0.5
xs = np.arange(X0, X1 + S / 2, S); ys = np.arange(Y0, Y1 + S / 2, S)
GX, GY = np.meshgrid(xs, ys)               # [iy, ix]
H = np.vectorize(geo.ground)(GX, GY).astype(np.float64)
H0 = H.copy()

def rect_set(x0, y0, x1, y1, z):
    i0, i1 = np.searchsorted(xs, min(x0, x1) - 1e-6), np.searchsorted(xs, max(x0, x1) + 1e-6)
    j0, j1 = np.searchsorted(ys, min(y0, y1) - 1e-6), np.searchsorted(ys, max(y0, y1) + 1e-6)
    H[j0:j1, i0:i1] = z

for f in D["fills"]:
    rect_set(*f["rect"], f["z"])

NO_GROUND = {"tunnel", "ustair", "indoor", "through", "bridge", "station"}
def raster_path(P, pad):
    pts = np.asarray(P["pts"], float)
    hw = P["w"] / 2 + pad
    for a, b in zip(pts, pts[1:]):
        lo = np.minimum(a[:2], b[:2]) - hw; hi = np.maximum(a[:2], b[:2]) + hw
        i0, i1 = np.searchsorted(xs, lo[0]), np.searchsorted(xs, hi[0])
        j0, j1 = np.searchsorted(ys, lo[1]), np.searchsorted(ys, hi[1])
        if i1 <= i0 or j1 <= j0: continue
        px, py = GX[j0:j1, i0:i1], GY[j0:j1, i0:i1]
        d = b[:2] - a[:2]; L2 = max(d @ d, 1e-9)
        t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / L2, 0, 1)
        dist = np.hypot(px - (a[0] + t * d[0]), py - (a[1] + t * d[1]))
        m = dist <= hw
        H[j0:j1, i0:i1][m] = (a[2] + t * (b[2] - a[2]))[m]

# 넓은 길 먼저, 좁은 길(비공식) 나중 → 같은 칸이면 마지막 것이 이김. 공식 길이 이기도록 공식을 나중에.
order = sorted([P for P in D["paths"] if P["kind"] not in NO_GROUND], key=lambda P: (P["src"] != "INF", P["w"]))
for P in order:
    raster_path(P, 0.25 if P["src"] != "INF" else 0.0)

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
for name, m in (("T_ground", inside & ~cell_chg), ("T_terrace", inside & cell_chg), ("T_outside", ~inside)):
    q = np.stack([a[m], b[m], c[m], d[m]], 1)
    I = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    terr.grid(name, V, I)
# 쓰지 않는 정점이 재질마다 복사되므로 재질별로 압축
for name, (Vl, Il) in list(terr.parts.items()):
    Iv = np.asarray(Il); u, inv = np.unique(Iv, return_inverse=True)
    terr.parts[name] = (np.asarray(Vl)[u].tolist(), inv.tolist())
write_glb(os.path.join(OUT, "SM_Terrain.glb"), terr,
          {"T_ground": hexc("#7d8b5a"), "T_terrace": hexc("#a39b86"), "T_outside": hexc("#55603f")})
np.save(os.path.join(OUT, "height.npy"), H.astype(np.float32))
json.dump(dict(x0=X0, y0=Y0, step=S, nx=nx, ny=ny), open(os.path.join(OUT, "height.json"), "w"))

def hz(x, y):
    i = int(round((x - X0) / S)); j = int(round((y - Y0) / S))
    return float(H[min(max(j, 0), ny - 1), min(max(i, 0), nx - 1)])

# ------------------------------------------------------------------ 2. 길 띠
FIN = D["finish"]
MC = {"asphalt": "#4a4a4a", "asphalt_patch": "#6e6e6e", "asphalt_old": "#8c8577", "color_asphalt": "#b5523b", "conc_ring": "#b9b4a6",
      "conc_plain": "#cfcac0", "conc_stair": "#9fb6c9", "conc_wet": "#5d7b74", "conc_stair_wet": "#5d7b74", "ishidan": "#e0b84f",
      "ishidan_moss": "#7fa05a", "ishidatami": "#d9a441", "interlocking": "#c98d5a", "station_tile": "#2a9d8f", "steel_deck": "#2f6fb0",
      "steel_ladder": "#1d3f6e", "roof_sheet": "#c0392b", "indoor": "#e0306a", "dirt_trail": "#8d5a2b", "dirt_steps": "#5d3a1a"}
PW = {P["id"]: P for P in D["paths"]}
roads = Mesh()

def ribbon(m, mat, pts, w, lift=0.03, thick=0.0, follow=True):
    pts = np.asarray(pts, float)
    if len(pts) < 2: return
    # 0.5 m 로 촘촘히(지형 따라감)
    seg = []
    for p, q in zip(pts, pts[1:]):
        n = max(1, int(np.hypot(*(q[:2] - p[:2])) / 0.5))
        for k in range(n): seg.append(p + (q - p) * k / n)
    seg.append(pts[-1]); seg = np.asarray(seg)
    L, R = [], []
    for k in range(len(seg)):
        p0 = seg[max(k - 1, 0)]; p1 = seg[min(k + 1, len(seg) - 1)]
        t = p1[:2] - p0[:2]; t /= max(np.hypot(*t), 1e-9); n = np.array([-t[1], t[0]])
        z = seg[k][2]
        l = seg[k][:2] + n * w / 2; r = seg[k][:2] - n * w / 2
        zl = (max(z, hz(*l)) if follow else z) + lift; zr = (max(z, hz(*r)) if follow else z) + lift
        L.append((l[0], l[1], zl)); R.append((r[0], r[1], zr))
    for k in range(len(seg) - 1):
        m.quad(mat, R[k], R[k + 1], L[k + 1], L[k])
        if thick:
            lo = lambda p: (p[0], p[1], p[2] - thick)
            m.quad(mat, lo(L[k]), lo(L[k + 1]), lo(R[k + 1]), lo(R[k]))
            m.quad(mat, L[k], L[k + 1], lo(L[k + 1]), lo(L[k]))
            m.quad(mat, lo(R[k]), lo(R[k + 1]), R[k + 1], R[k])

for s in FIN["surfaces"]:
    P = PW.get(s.get("path") or s.get("id")) or {}
    w = P.get("w", 2.0)
    k = P.get("kind")
    if k in ("tunnel", "ustair", "indoor", "through"): continue
    ribbon(roads, "R_" + s["mat"], s["pts"], w, lift=0.03, thick=(0.35 if k in ("bridge", "station") else 0.0), follow=k not in ("bridge", "station"))
for P in D["paths"]:
    if P["src"] == "INF":
        ribbon(roads, "R_informal" if P.get("purpose") != "roji" else "R_roji", P["pts"], max(P["w"], 0.8), lift=0.04)
    elif P["kind"] in ("bridge",) and P["src"] == "SCH":
        ribbon(roads, "R_school_bridge", P["pts"], P["w"], lift=0.0, thick=0.35, follow=False)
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
        n = np.array([-d[1], d[0]]) / L * t / 2
        zp = p[2] if len(p) > 2 else hz(*p[:2]); zq = q[2] if len(q) > 2 else hz(*q[:2])
        bp = min(zp, hz(*p[:2])) - 0.3 if base is None else base; bq = min(zq, hz(*q[:2])) - 0.3 if base is None else base
        poly = [p[:2] + n, q[:2] + n, q[:2] - n, p[:2] - n]
        z0 = min(bp, bq); z1 = max(zp, zq) + h
        prism(m, mat, poly, z0, z1)
for w in D["walls"]:
    wall(wm, "W_" + w["kind"], w["pts"], w["h"], t=0.4 if w["kind"] == "ishigaki" else 0.15)
RAILC = {"guardrail": "#ffffff", "bridge_rail": "#1f5fbf", "tamagaki": "#b08d57", "fall_fence": "#d81b60", "handrail": "#ff7043", "wall_handrail": "#ffab91",
         "kawa_rail": "#2e7d32", "rail_fence": "#222222", "culvert_rail": "#6a1b9a", "pipe_rail": "#ef6c00", "mesh_fence": "#5c6bc0"}
for e in FIN["edges"]:
    if e["cls"] == "rail":
        h = FIN["rail_types"][e["type"]]["h"]
        pts = [(p[0], p[1], (p[2] if len(p) > 2 else hz(p[0], p[1]))) for p in e["pts"]]
        wall(wm, "X_" + e["type"], pts, h, t=0.06, base=None)
    elif e["cls"] == "block":
        pts = [(p[0], p[1], (p[2] if len(p) > 2 else hz(p[0], p[1]))) for p in e["pts"]]
        wall(wm, "W_plant_box", pts, 0.6, t=0.5)
wc = {"W_ishigaki": hexc("#8a8170"), "W_block_wall": hexc("#b5b5ad"), "W_low_wall": hexc("#a7a79a"), "W_itabei": hexc("#5b4433"), "W_plant_box": hexc("#6f9a4a")}
wc.update({"X_" + k: hexc(v) for k, v in RAILC.items()})
write_glb(os.path.join(OUT, "SM_Walls.glb"), wm, wc)

# ------------------------------------------------------------------ 5. 표식(노드·스팟) → 언리얼 쪽에서 쓰는 점 목록
marks = dict(nodes=D["nodes"], spots={k: dict(c=v.get("c") or v.get("center"), r=v.get("r")) for k, v in D["spots"].items()},
             main_route=D["main_route"]["waypoints"], sightline=D["meta"]["sightline"])
json.dump(marks, open(os.path.join(OUT, "marks.json"), "w"), ensure_ascii=False)
print("terrain grid", nx, "x", ny, "bbox", (X0, Y0, X1, Y1))
