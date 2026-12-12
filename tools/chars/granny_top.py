"""할머니(obaachan) 윗옷 다시 칠하기: VRoid 교복 조끼(연보라) → 갈색 니트 조끼, 흰 셔츠 → 수수한 베이지.
앞치마는 조끼 밑단에서 끝나서 두 색 스웨터처럼만 보여 뺌(APRON=0 으로 끔).

    python3 tools/chars/granny_top.py <in.vrm> <out.vrm>

Tops 재질의 텍스처(2048²)에서 조끼는 가운데 위 칸(UV x 0.243~0.757, y 0~0.39), 나머지는 셔츠.
밝기는 그대로 두고 색만 바꿈.
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1:3]
b = open(src, "rb").read()
L = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + L])
bin0 = 20 + L + 8
binbuf = bytearray(b[bin0:])

mi = next(i for i, m in enumerate(j["materials"]) if "Tops" in m["name"])
ti = j["materials"][mi]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
ii = j["textures"][ti]["source"]
bv = j["bufferViews"][j["images"][ii]["bufferView"]]
o = bv.get("byteOffset", 0)
img = Image.open(io.BytesIO(bytes(binbuf[o:o + bv["byteLength"]]))).convert("RGBA")
a = np.asarray(img).astype(np.float32) / 255.0
H, W = a.shape[:2]
lum = (a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11)
lum = lum / max(np.percentile(lum, 98), 1e-3)

yy, xx = np.mgrid[0:H, 0:W]
u, v = xx / W, yy / H
vest = (u > 0.243) & (u < 0.757) & (v < 0.39)
apron = vest & (v > 0.20) & (u > 0.30) & (u < 0.70) & (os.environ.get("APRON") == "1")

BROWN = np.array([0.40, 0.31, 0.24])      # 갈색 니트
BEIGE = np.array([0.86, 0.82, 0.74])      # 셔츠: 바랜 베이지
APRON = np.array([0.55, 0.60, 0.66])      # 앞치마: 바랜 쪽빛 무명
out = a.copy()
for mask, col in ((~vest, BEIGE), (vest & ~apron, BROWN), (apron, APRON)):
    out[..., :3][mask] = np.clip(lum[mask][:, None] * col, 0, 1)
# 앞치마 가장자리 바느질 선
edge = apron & ~((v > 0.205) & (u > 0.305) & (u < 0.695))
out[..., :3][edge] *= 0.75

buf = io.BytesIO()
Image.fromarray((out * 255).astype(np.uint8)).save(buf, "PNG")
new = buf.getvalue()
# 이미지를 버퍼 끝에 새로 붙이고 그 bufferView 를 옮김(다른 데이터는 그대로)
pad = (-len(binbuf)) % 4
binbuf += b"\0" * pad
bv["byteOffset"] = len(binbuf); bv["byteLength"] = len(new)
binbuf += new
binbuf += b"\0" * ((-len(binbuf)) % 4)
j["buffers"][0]["byteLength"] = len(binbuf)
js = json.dumps(j, ensure_ascii=False).encode()
js += b" " * ((-len(js)) % 4)
total = 12 + 8 + len(js) + 8 + len(binbuf)
with open(dst, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, total))
    f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
    f.write(struct.pack("<II", len(binbuf), 0x004E4942)); f.write(binbuf)
print("윗옷 다시 칠함:", j["materials"][mi]["name"], "→", dst)
