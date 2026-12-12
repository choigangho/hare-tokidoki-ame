"""블렌더로 만든 셔츠(tools/chars/blender/shirt_hq.py 결과 glb)를 VRM 몸에 끼움: 옛 ShirtCloth·ShirtButton 면을 빼고 새 것을 넣음.

    python3 tools/chars/put_shirt.py <몸.vrm> <셔츠.glb> <새.vrm>

뼈는 이름으로 맞춤(셔츠 glb 의 skin joints → VRM Body 의 skin joints). 재질은 이름(ShirtCloth·ShirtButton)으로 찾음.
"""
import json, struct, sys
import numpy as np

src, shirt_glb, dst = sys.argv[1:4]
CT = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(p):
    raw = open(p, "rb").read(); jl = struct.unpack("<I", raw[12:16])[0]
    J = json.loads(raw[20:20 + jl]); bl = struct.unpack("<I", raw[20 + jl:24 + jl])[0]
    return J, bytearray(raw[28 + jl:28 + jl + bl])


def acc(J, B, i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; c = NC[a["type"]]
    x = np.frombuffer(bytes(B), CT[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0))
    x = x.reshape(a["count"], c)
    if a.get("normalized") and a["componentType"] in (5121, 5123):
        x = x.astype(np.float32) / (255.0 if a["componentType"] == 5121 else 65535.0)
    return x


J, BIN = load(src)
S, SB = load(shirt_glb)   # 바지도 같은 방식: SHIRT_MAT=SlacksCloth (tools/chars/blender/pants_hq.py 결과)


def put(x, ct, ty, target, mm=False):
    while len(BIN) % 4: BIN.append(0)
    x = np.ascontiguousarray(x, CT[ct])
    J["bufferViews"].append({"buffer": 0, "byteOffset": len(BIN), "byteLength": x.nbytes, "target": target}); BIN.extend(x.tobytes())
    a = {"bufferView": len(J["bufferViews"]) - 1, "componentType": ct, "count": len(x), "type": ty}
    if mm: a["min"] = x.min(0).tolist(); a["max"] = x.max(0).tolist()
    J["accessors"].append(a); return len(J["accessors"]) - 1


# VRM 쪽: Body 메시와 그 skin
bi = next(i for i, m in enumerate(J["meshes"]) if m["name"].startswith("Body"))
body = J["meshes"][bi]
bnode = next(n for n in J["nodes"] if n.get("mesh") == bi)
vjoints = J["skins"][bnode["skin"]]["joints"]
vname = {J["nodes"][j]["name"]: k for k, j in enumerate(vjoints)}
mat_of = {m["name"]: i for i, m in enumerate(J["materials"])}
import os
SHIRT_MAT = os.environ.get("SHIRT_MAT", "ShirtCloth")              # 시오리: Tops
shirt_mi = next(i for i, m in enumerate(J["materials"]) if SHIRT_MAT in m["name"])
if "ShirtButton" not in mat_of:                                      # 단추 재질이 없는 몸(VRoid 기본 셔츠): 셔츠 재질을 베껴 이름만 바꿈(게임에서 단추색으로 칠함)
    import copy; nm = copy.deepcopy(J["materials"][shirt_mi]); nm["name"] = "ShirtButton"; J["materials"].append(nm); mat_of["ShirtButton"] = len(J["materials"]) - 1
new_btn = any("Button" in S["materials"][q["material"]]["name"] for m in S["meshes"] for q in m["primitives"] if "material" in q)   # 바지(SHIRT_MAT=SlacksCloth)엔 단추 없음 → 셔츠 단추는 그대로
NEW_MAT = os.environ.get("NEW_MAT", "")                              # 덧붙이기만: 옛 면은 두고, SHIRT_MAT 재질을 베낀 새 재질(이 이름)로 넣음(시오리 JK 리본)
if NEW_MAT:
    import copy; nm = copy.deepcopy(J["materials"][shirt_mi]); nm["name"] = NEW_MAT; J["materials"].append(nm); shirt_mi = len(J["materials"]) - 1
old = [] if NEW_MAT else [q for q in body["primitives"] if SHIRT_MAT in J["materials"][q["material"]]["name"] or (new_btn and J["materials"][q["material"]]["name"] == "ShirtButton")]
for q in old: body["primitives"].remove(q)
print("옛 셔츠 면 뺌:", len(old))

# 셔츠 glb 쪽
for ni, n in enumerate(S["nodes"]):
    if "mesh" not in n or "skin" not in n: continue
    sj = S["skins"][n["skin"]]["joints"]
    remap = np.array([vname.get(S["nodes"][j]["name"], -1) for j in sj])
    if (remap < 0).any():
        miss = [S["nodes"][j]["name"] for j, r in zip(sj, remap) if r < 0]
        print("  VRM 에 없는 뼈(무게 0 으로):", miss[:5]); remap[remap < 0] = 0
    for q in S["meshes"][n["mesh"]]["primitives"]:
        mname = S["materials"][q["material"]]["name"] if "material" in q else "ShirtCloth"
        A = q["attributes"]
        pos = acc(S, SB, A["POSITION"]).astype(np.float32); nor = acc(S, SB, A["NORMAL"]).astype(np.float32)
        uv = acc(S, SB, A["TEXCOORD_0"]).astype(np.float32) if "TEXCOORD_0" in A else np.zeros((len(pos), 2), np.float32)
        jt = remap[acc(S, SB, A["JOINTS_0"]).astype(int)].astype(np.uint16)
        wt = acc(S, SB, A["WEIGHTS_0"]).astype(np.float32); wt /= np.maximum(wt.sum(1, keepdims=True), 1e-9)
        idx = acc(S, SB, q["indices"]).reshape(-1).astype(np.uint32)
        prim = {"attributes": {"POSITION": put(pos, 5126, "VEC3", 34962, True), "NORMAL": put(nor, 5126, "VEC3", 34962),
                               "TEXCOORD_0": put(uv, 5126, "VEC2", 34962), "JOINTS_0": put(jt, 5123, "VEC4", 34962),
                               "WEIGHTS_0": put(wt, 5126, "VEC4", 34962)},
                "indices": put(idx.reshape(-1, 1), 5125, "SCALAR", 34963), "material": mat_of["ShirtButton"] if "Button" in mname else shirt_mi, "mode": 4}
        nt = len(body["primitives"][0].get("targets", [])) if body["primitives"] else 0
        if nt:                                                      # 같은 메시의 다른 면에 모양 키가 있으면 0 으로 맞춰 둠
            z = put(np.zeros_like(pos), 5126, "VEC3", 34962, True)
            prim["targets"] = [{"POSITION": z} for _ in range(nt)]
        body["primitives"].append(prim)
        print("  새 면:", mname, len(pos), "점", len(idx) // 3, "삼각형")

J["buffers"][0]["byteLength"] = len(BIN)
while len(BIN) % 4: BIN.append(0)
J["buffers"][0]["byteLength"] = len(BIN)
js = json.dumps(J, ensure_ascii=False, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
open(dst, "wb").write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(js) + len(BIN), len(js), 0x4E4F534A) + js + struct.pack("<II", len(BIN), 0x004E4942) + BIN)
print("→", dst)
