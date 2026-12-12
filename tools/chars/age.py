"""나이 들어 보이게: 얼굴 살 그림에 주름(팔자·눈밑·눈가·이마·입가)을 그리고, 눈을 조금 감김.
python3 tools/chars/age.py <원본.vrm> <새.vrm> <주름 0~1> [눈 감김 0~1]
VRoid 얼굴 메시에서 눈·입 자리를 재서 UV 로 옮겨 그림(사람마다 자리 맞음)."""
import sys, json, struct, io, numpy as np
from PIL import Image, ImageDraw, ImageFilter
src, dst, K = sys.argv[1], sys.argv[2], float(sys.argv[3]); BL = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0; GREY = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0   # 흰머리 0~1
d = open(src, "rb").read(); jl = struct.unpack("<I", d[12:16])[0]; J = json.loads(d[20:20 + jl]); BIN = bytearray(d[20 + jl + 8:])
CT = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
def acc(i):
    A = J["accessors"][i]; bv = J["bufferViews"][A["bufferView"]]; o = bv.get("byteOffset", 0) + A.get("byteOffset", 0); c = NC[A["type"]]
    return np.frombuffer(bytes(BIN), CT[A["componentType"]], A["count"] * c, o).reshape(-1, c)
mat = lambda q: J["materials"][q["material"]]["name"]
face = None
for mi, m in enumerate(J["meshes"]):
    for q in m["primitives"]:
        if "Face_00_SKIN" in mat(q): face = (mi, m, q)
mi, M, FQ = face
P = acc(FQ["attributes"]["POSITION"]).astype(float); UV = acc(FQ["attributes"]["TEXCOORD_0"]).astype(float)
def verts(key):
    q = next(q for q in M["primitives"] if key in mat(q)); return np.unique(acc(q["indices"]).ravel())
ew = P[verts("EyeWhite")]; ew = ew[ew[:, 0] > 0]; ex, ey = ew[:, 0].mean(), ew[:, 1].mean(); eh = np.ptp(ew[:, 0]) / 2
mo = P[verts("FaceMouth")]; my = np.median(mo[:, 1]); mw = np.percentile(np.abs(mo[:, 0]), 97)
ny = my + (ey - my) * 0.42
T = acc(FQ["indices"]).reshape(-1, 3).astype(int); tri = P[T]
nz = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])[:, 2]; T = T[nz > 0]; tri = P[T]
def uv_at(x, y):          # 앞에서 본 (x, y) 자리의 얼굴 겉 UV(가장 앞쪽 삼각형)
    a, b, c = tri[:, 0, :2], tri[:, 1, :2], tri[:, 2, :2]; v0, v1, v2 = b - a, c - a, np.array([x, y]) - a
    den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]; den[den == 0] = 1e-12
    s = (v2[:, 0] * v1[:, 1] - v1[:, 0] * v2[:, 1]) / den; t = (v0[:, 0] * v2[:, 1] - v2[:, 0] * v0[:, 1]) / den
    ok = (s >= 0) & (t >= 0) & (s + t <= 1)
    if not ok.any(): return None
    z = tri[:, 0, 2] + s * (tri[:, 1, 2] - tri[:, 0, 2]) + t * (tri[:, 2, 2] - tri[:, 0, 2]); z[~ok] = -9; k = z.argmax()
    u = UV[T[k]]; return (1 - s[k] - t[k]) * u[0] + s[k] * u[1] + t[k] * u[2]
def curve(p0, p1, sag, n=24):
    p0, p1 = np.array(p0), np.array(p1); m = (p0 + p1) / 2 + np.array([0, sag])
    return [tuple((1 - t) ** 2 * p0 + 2 * (1 - t) * t * m + t * t * p1) for t in np.linspace(0, 1, n)]
S = []        # (점들, 굵기 비율, 진하기)
for sx in (1, -1):
    f = lambda pts: [(sx * x, y) for x, y in pts]
    S += [(f(curve((mw * 0.8, ny - 0.003), (mw * 1.12, my - 0.003), 0.0, 30)), 1.4, 0.55)]                  # 팔자(짧고 흐리게)
    S += [(f(curve((ex - eh * 0.7, ey - eh * 0.75), (ex + eh * 0.8, ey - eh * 0.7), -eh * 0.35)), 0.7, 0.8)]   # 눈밑
    for a in (-0.35, 0.0, 0.35):                                                                      # 눈가
        S += [(f([(ex + eh * 1.15, ey + a * eh * 0.4), (ex + eh * 1.6, ey + a * eh * 1.1)]), 0.5, 0.6)]
    S += [(f(curve((mw * 1.0, my - 0.004), (mw * 1.15, my - 0.020), 0.0)), 0.7, 0.6)]                 # 입가
for h in (2.4, 3.1):                                                                                  # 이마
    S += [(curve((-ex * 1.1, ey + eh * h), (ex * 1.1, ey + eh * h), eh * 0.15, 40), 0.6, 0.5)]
# 그림 바꾸기
ti = J["materials"][FQ["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]; ii = J["textures"][ti]["source"]
bv = J["bufferViews"][J["images"][ii]["bufferView"]]; o = bv.get("byteOffset", 0)
im = Image.open(io.BytesIO(bytes(BIN[o:o + bv["byteLength"]]))).convert("RGBA"); W, H = im.size
lay = Image.new("L", im.size, 0); dr = ImageDraw.Draw(lay); n = 0
for pts, w, a in S:
    q = [uv_at(x, y) for x, y in pts]; q = [(u * W, v * H) for u, v in (p for p in q if p is not None)]
    if len(q) > 1: dr.line(q, fill=int(255 * a), width=max(2, int(W / 512 * 3 * w)), joint="curve"); n += 1
lay = lay.filter(ImageFilter.GaussianBlur(W / 1024 * 5))
arr = np.asarray(im).astype(float); al = np.asarray(lay)[..., None] / 255 * K * 0.55
dark = arr[..., :3] * np.array([0.72, 0.62, 0.58]); arr[..., :3] = arr[..., :3] * (1 - al) + dark * al
out = io.BytesIO(); Image.fromarray(arr.clip(0, 255).astype(np.uint8)).save(out, "PNG"); png = out.getvalue()
while len(BIN) % 4: BIN.append(0)
J["bufferViews"].append({"buffer": 0, "byteOffset": len(BIN), "byteLength": len(png)}); BIN += png
J["images"][ii] = {"bufferView": len(J["bufferViews"]) - 1, "mimeType": "image/png", "name": J["images"][ii].get("name", "face") + "_aged"}
if GREY > 0:                                # 머리카락 그림을 회색·흰색 쪽으로
    done = set()
    for m in J["materials"]:
        if "HAIR" not in m["name"]: continue
        pb = m["pbrMetallicRoughness"]; pb["baseColorFactor"] = [1, 1, 1, pb.get("baseColorFactor", [1, 1, 1, 1])[3]]
        hi = J["textures"][pb["baseColorTexture"]["index"]]["source"]
        if hi in done: continue
        done.add(hi); bvh = J["bufferViews"][J["images"][hi]["bufferView"]]; oh = bvh.get("byteOffset", 0)
        h = np.asarray(Image.open(io.BytesIO(bytes(BIN[oh:oh + bvh["byteLength"]]))).convert("RGBA")).astype(float)
        L = h[..., :3].mean(-1, keepdims=True); g = 150 + L * 0.45
        h[..., :3] = h[..., :3] * (1 - GREY) + np.concatenate([g, g * 0.985, g * 0.97], -1) * GREY
        b2 = io.BytesIO(); Image.fromarray(h.clip(0, 255).astype(np.uint8)).save(b2, "PNG"); b2 = b2.getvalue()
        while len(BIN) % 4: BIN.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(BIN), "byteLength": len(b2)}); BIN += b2
        J["images"][hi] = {"bufferView": len(J["bufferViews"]) - 1, "mimeType": "image/png", "name": "hair_grey"}
if BL > 0:                                  # 눈 조금 감김: blink 모프를 기본 모양에 구워 넣음(새 POSITION)
    for e in J["extensions"]["VRMC_vrm"]["expressions"]["preset"]["blink"]["morphTargetBinds"]:
        m = J["meshes"][J["nodes"][e["node"]]["mesh"]]; done = {}
        for q in m["primitives"]:
            pa = q["attributes"]["POSITION"]
            if pa not in done:
                base = acc(pa).astype(np.float32) + acc(q["targets"][e["index"]]["POSITION"]).astype(np.float32) * BL * e.get("weight", 1)
                while len(BIN) % 4: BIN.append(0)
                J["bufferViews"].append({"buffer": 0, "byteOffset": len(BIN), "byteLength": base.nbytes, "target": 34962}); BIN += base.tobytes()
                A = dict(J["accessors"][pa]); A["bufferView"] = len(J["bufferViews"]) - 1; A.pop("byteOffset", None); A["min"] = base.min(0).tolist(); A["max"] = base.max(0).tolist()
                J["accessors"].append(A); done[pa] = len(J["accessors"]) - 1
            q["attributes"]["POSITION"] = done[pa]
while len(BIN) % 4: BIN.append(0)
J["buffers"][0]["byteLength"] = len(BIN)
js = json.dumps(J, ensure_ascii=False, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
open(dst, "wb").write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(BIN)) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(BIN)) + b"BIN\x00" + bytes(BIN))
print("주름 %d 줄, 세기 %.2f, 눈 감김 %.2f, 그림 %dx%d" % (n, K, BL, W, H), "눈", round(ex, 3), round(ey, 3), "입", round(mw, 3), round(my, 3))
