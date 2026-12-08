"""손으로 쓰는 glb(glTF 바이너리) — make_meshes.py·make_houses.py 공용.

설계 좌표(x 동, y 북, z 위, m) → glTF (x, z, -y). 정점 법선은 면 법선 평균, UV 는 월드 기준 상자 투영(UV_TILE m 한 장).
"""
import os, json, struct
import numpy as np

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
