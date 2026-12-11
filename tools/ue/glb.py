"""손으로 쓰는 glb(glTF 바이너리) — make_meshes.py·make_houses.py 공용.

설계 좌표(x 동, y 북, z 위, m) → glTF (x, z, -y). 정점 법선은 면 법선 평균.

UV(2026-12-09 고침 — 재질이 늘어나고 깨지던 원인 두 가지):
1) 언리얼은 정적 메시 UV 를 기본으로 16비트(반정밀도)로 저장함(Use Full Precision UVs 꺼짐). 예전 UV 는 월드 좌표 ÷ 2 m 라
   마을 끝에서 140 넘게 커져 0.125 칸(= 25 cm)으로 뭉개짐 → 벽·집 삼각형의 3분의 1이 선으로 쪼그라들어 텍스처가 줄무늬·얼룩으로 깨짐.
   → 붙어 있는 정점 덩어리마다 정수만큼 빼서 UV 를 0 근처로(타일 재질은 정수만큼 옮겨도 모양이 같음).
2) 월드 기준 상자 투영은 집이 비스듬하면 판자·기와 줄이 벽·처마와 안 맞고, 45° 근처 벽은 1.4배 늘어남.
   → 면 맞춤 투영(uv="aligned", 기본): 가로 = 면 안의 수평 방향(벽 따라·처마 따라), 세로 = 면 안의 위쪽(벽은 높이, 지붕은 경사 따라).
   거의 평평한 면(기울기 10° 미만)은 예전처럼 (x, y). 땅(SM_Terrain)처럼 매끈한 격자는 uv="world"(예전 방식)로.
"""
import os, json, struct
import numpy as np

# ------------------------------------------------------------------ glb 쓰기
class Mesh:
    def __init__(s, uv="aligned"): s.parts = {}; s.uv = uv; s.cur = None; s.tags = {}   # 재질 이름 -> (verts list, idx list)
    def obj(s, oid):
        """이름표(검수 페이지·관제실용): 이 뒤로 넣는 삼각형은 물건 oid(예: "H083", "pole_12") 것. None = 이름 없음.
        게임 glb 는 그대로이고, 옆에 <이름>.objs.json(재질별 [삼각형 시작 번호, 이름]) 만 더 씀."""
        s.cur = None if oid is None else str(oid)
    def _tag(s, mat, i):
        t = s.tags.setdefault(mat, [])
        if (t[-1][1] if t else None) != s.cur: t.append([len(i) // 3, s.cur])
    def tri(s, mat, a, b, c):
        v, i = s.parts.setdefault(mat, ([], []))
        if s.cur is not None or mat in s.tags: s._tag(mat, i)
        n = len(v); v.extend([a, b, c]); i.extend([n, n + 1, n + 2])
    def quad(s, mat, a, b, c, d):          # 반시계(위에서 볼 때) a b c d
        s.tri(mat, a, b, c); s.tri(mat, a, c, d)
    def grid(s, mat, V, I):                # 공유 정점 덩어리
        v, i = s.parts.setdefault(mat, ([], []))
        if s.cur is not None or mat in s.tags: s._tag(mat, i)
        n = len(v); v.extend(map(tuple, V)); i.extend((np.asarray(I) + n).ravel().tolist())

COL = {}
UV_TILE = 2.0                          # 메가스캔 표면 한 장 ≈ 2 m(재질마다 실제 크기는 언리얼 재질의 Tiling 으로 맞춤)
FLAT = 0.985                           # 법선 z 가 이보다 크면(기울기 10° 미만) 평평한 면 → (x, y)


def uv_of(P, nd, mode="aligned", shared=None):
    """정점 위치 P(설계, m)·법선 nd → UV(타일 UV_TILE m 한 장). shared = 여러 삼각형이 나눠 쓰는 정점(매끈한 격자)
    → 정점마다 방향이 달라 면 맞춤 투영을 하면 한 삼각형 안에서 UV 가 뒤틀림 → 그 정점은 예전 월드 투영."""
    ax, ay, az = np.abs(nd).T
    W = np.where((az >= 0.6)[:, None], P[:, [0, 1]], np.where((ax > ay)[:, None], P[:, [1, 2]], P[:, [0, 2]]))
    W = W * np.array([1.0, -1.0]) / UV_TILE
    if mode == "world": return W                          # 예전: 월드 기준 상자 투영
    h = np.hypot(nd[:, 0], nd[:, 1])
    t = np.stack([-nd[:, 1], nd[:, 0], np.zeros(len(nd))], 1) / np.maximum(h, 1e-9)[:, None]   # 면 안 수평 방향
    b = np.cross(nd, t)                                                                       # 면 안 위쪽(벽 = z, 지붕 = 경사)
    b *= np.where(b[:, 2:3] < 0, -1, 1)
    u = (P * t).sum(1); v = (P * b).sum(1)
    flat = az >= FLAT
    UV = np.where(flat[:, None], P[:, [0, 1]], np.stack([u, v], 1)) * np.array([1.0, -1.0]) / UV_TILE
    return UV if shared is None else np.where(shared[:, None], W, UV)


def uv_recenter(UV, idx):
    """붙어 있는 정점 덩어리마다 UV 를 정수만큼 옮겨 0 근처로(언리얼 16비트 UV 정밀도 지키기). 타일 재질 모양은 그대로."""
    n = len(UV); lab = np.arange(n)
    T = idx.reshape(-1, 3)
    for _ in range(200):                                  # 최솟값 이웃 퍼뜨리기 + 포인터 점프
        m = lab[T].min(1)
        new = lab.copy()
        for k in range(3): np.minimum.at(new, T[:, k], m)
        new = new[new]
        if np.array_equal(new, lab): break
        lab = new
    _, comp = np.unique(lab, return_inverse=True)
    cnt = np.bincount(comp)
    off = np.stack([np.bincount(comp, UV[:, 0]), np.bincount(comp, UV[:, 1])], 1) / cnt[:, None]
    return UV - np.floor(off)[comp]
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
        shared = np.bincount(idx, minlength=len(P)) > 1                       # grid() 로 넣은 매끈한 면(관·곡면)
        UV = uv_of(P.astype(np.float64), nd, getattr(mesh, "uv", "aligned"), shared)
        UV = uv_recenter(UV, idx).astype(np.float32)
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
    tags = {k: t for k, t in getattr(mesh, "tags", {}).items() if any(x[1] for x in t) and mesh.parts.get(k, ([], []))[1]}
    side = os.path.splitext(path)[0] + ".objs.json"
    if tags:                                   # 관제실이 물건 단위로 고르게(게임은 안 읽음)
        with open(side, "w") as f: json.dump(tags, f, ensure_ascii=False, separators=(",", ":"))
    elif os.path.exists(side): os.remove(side)
    nt = sum(len(i) // 3 for _, i in mesh.parts.values())
    print(f"wrote {path}  tris {nt}  mats {len(mats)}")

def hexc(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
