"""VRM 자세 고치기: 척추·어깨·목 뼈를 앞뒤로 평행이동(살도 가중치만큼 같이). 원본은 안 건드리고 새 파일로 저장.
python3 tools/chars/posture.py <원본.vrm> <새.vrm> [세기 0~1] [뼈=값,뼈=값]
값(m, + = 뒤로)은 다른 애니 소녀 몸(등이 곧은 모델)의 관절 자리에 시오리 키를 맞춰 잰 것."""
import json, struct, sys
import numpy as np
SHIFT = {"J_Bip_C_Hips": 0.0, "J_Bip_C_Spine": 0.002, "J_Bip_C_Chest": 0.007, "J_Bip_C_UpperChest": -0.006,
         "J_Bip_C_Neck": -0.032, "J_Bip_C_Head": -0.023, "J_Bip_L_Shoulder": -0.013, "J_Bip_R_Shoulder": -0.013,
         "J_Bip_L_UpperLeg": 0.0, "J_Bip_R_UpperLeg": 0.0}   # VRM 0.x 견본은 -z 를 봄: 앞뒤를 뒤집어서 잼
src, dst = sys.argv[1:3]
k = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
if len(sys.argv) > 4: SHIFT.update({"J_Bip_C_" + a if "_" not in a else "J_Bip_" + a: float(b) for a, b in (q.split("=") for q in sys.argv[4].split(","))})   # 예: Spine=0.004,Chest=0.009,L_Shoulder=-0.03
d = bytearray(open(src, "rb").read())
jl = struct.unpack("<I", d[12:16])[0]
J = json.loads(d[20:20 + jl]); BIN = bytearray(d[20 + jl + 8:])
N = J["nodes"]; par = {c: i for i, n in enumerate(N) for c in n.get("children", [])}
def local(n):
    if "matrix" in n: return np.array(n["matrix"], float).reshape(4, 4).T
    x, y, z, w = n.get("rotation", [0, 0, 0, 1]); s = n.get("scale", [1, 1, 1])
    R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    M = np.eye(4); M[:3, :3] = R * s; M[:3, 3] = n.get("translation", [0, 0, 0]); return M
G = {}
def glob(i):
    if i not in G: G[i] = (glob(par[i]) if i in par else np.eye(4)) @ local(N[i])
    return G[i]
def delta(i):                       # 이 뼈가 옮겨갈 앞뒤 거리(모델 좌표 z, 앞이 +)
    while True:
        nm = N[i].get("name", "")
        if nm in SHIFT: return -SHIFT[nm] * k
        if i not in par: return 0.0
        i = par[i]
D = {i: delta(i) for i in range(len(N))}
for i in range(len(N)): glob(i)
for i, n in enumerate(N):           # 뼈 자리
    p = par.get(i); rel = D[i] - (D[p] if p is not None else 0.0)
    if abs(rel) < 1e-9: continue
    R = np.linalg.inv(G[p][:3, :3]) if p is not None else np.eye(3)
    n["translation"] = (np.array(n.get("translation", [0, 0, 0])) + R @ [0, 0, rel]).tolist()
CT = {5121: ("u1", 1), 5123: ("<u2", 2), 5125: ("<u4", 4), 5126: ("<f4", 4)}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
def view(a):
    A = J["accessors"][a]; assert "sparse" not in A
    V = J["bufferViews"][A["bufferView"]]; t, s = CT[A["componentType"]]; c = NC[A["type"]]
    st = V.get("byteStride", s * c)
    off = V.get("byteOffset", 0) + A.get("byteOffset", 0)
    return np.ndarray((A["count"], c), t, BIN, off, (st, s))
done = set()
for n in N:
    if "mesh" not in n or "skin" not in n: continue
    S = J["skins"][n["skin"]]; js = np.array([D[q] for q in S["joints"]])
    for pr in J["meshes"][n["mesh"]]["primitives"]:
        a = pr["attributes"]
        key = (a["POSITION"])
        if key in done: continue
        done.add(key)
        w = view(a["WEIGHTS_0"]).astype(float); w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        P = view(a["POSITION"]); P[:, 2] += (js[view(a["JOINTS_0"]).astype(int)] * w).sum(1).astype("f4")
        A = J["accessors"][key]
        if "min" in A: A["min"] = P.min(0).tolist(); A["max"] = P.max(0).tolist()
ib = set()
for S in J["skins"]:
    if S["inverseBindMatrices"] in ib: continue
    ib.add(S["inverseBindMatrices"]); M = view(S["inverseBindMatrices"])
    for r, q in enumerate(S["joints"]):
        B = M[r].reshape(4, 4).T.astype(float); T = np.eye(4); T[2, 3] = -D[q]
        M[r] = (B @ T).T.reshape(16).astype("f4")
js = json.dumps(J, ensure_ascii=False, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(BIN)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(BIN), 0x004E4942) + BIN
open(dst, "wb").write(out); print("저장", dst, len(out), "세기", k)
