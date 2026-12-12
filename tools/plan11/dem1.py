"""v11 땅을 1 m 실측으로: 국토지리원 1 m 레이저 땅 자료(地理院タイル dem1a_png, z17)를 받아 우리 1 m 격자로 옮김.
python3 dem1.py <realtown 설정 json> data/base.json data/base_dem1.npz [타일 넣어 둘 폴더]
base.json 의 격자(x0·y0·shape, 1 m)와 같은 꼴 H. 빈칸(물·자료 없음)은 5 m 땅(base_dem.npz)으로 메움. 출처: 국토지리원.
"""
import sys, os, json, math, urllib.request
import numpy as np
from scipy import ndimage
from PIL import Image
from pyproj import Transformer
cfg, bp, out = sys.argv[1:4]; cache = sys.argv[4] if len(sys.argv) > 4 else "/tmp/dem1a"; os.makedirs(cache, exist_ok=True)
C = json.load(open(cfg)); J = json.load(open(bp)); d = J["dem"]; Z = 17
T = Transformer.from_crs(4326, C["epsg"], always_xy=True); Ti = Transformer.from_crs(C["epsg"], 4326, always_xy=True)
bb = C["bbox_lonlat"]; xs, ys = T.transform([bb[0], bb[2], bb[0], bb[2]], [bb[1], bb[1], bb[3], bb[3]]); ox, oy = min(xs), min(ys)
bx = J["box_src"]; ny, nx = d["shape"]
X, Y = np.meshgrid(d["x0"] + np.arange(nx) * d["S"], d["y0"] + np.arange(ny) * d["S"])
lon, lat = Ti.transform(X + bx[0] + ox, Y + bx[2] + oy); n = 2 ** Z
px = (lon + 180) / 360 * n * 256; py = (1 - np.arcsinh(np.tan(np.radians(lat))) / np.pi) / 2 * n * 256
tx0, tx1, ty0, ty1 = int(px.min() // 256), int(px.max() // 256), int(py.min() // 256), int(py.max() // 256)
M = np.full(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.nan)
for ty in range(ty0, ty1 + 1):
    for tx in range(tx0, tx1 + 1):
        f = f"{cache}/{Z}_{tx}_{ty}.png"
        if not os.path.exists(f):
            try: urllib.request.urlretrieve(f"https://cyberjapandata.gsi.go.jp/xyz/dem1a_png/{Z}/{tx}/{ty}.png", f)
            except Exception as e: print("없음", tx, ty, e); continue
        a = np.array(Image.open(f).convert("RGB")).astype(np.int64); v = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
        h = np.where(v < 8388608, v, v - 16777216) * 0.01; h[v == 8388608] = np.nan
        M[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = h
na = np.isnan(M); Mf = np.where(na, 0, M)
H = ndimage.map_coordinates(Mf, [py - ty0 * 256 - 0.5, px - tx0 * 256 - 0.5], order=1, mode="nearest")
hole = ndimage.map_coordinates(na.astype(float), [py - ty0 * 256 - 0.5, px - tx0 * 256 - 0.5], order=1, mode="nearest") > 0.01
H5 = np.load(bp.replace(".json", "_dem.npz"))["H"]; H[hole] = H5[hole]
np.savez_compressed(out, H=H.astype(np.float32))
print("[plan11] 1 m 땅", out, H.shape, "빈칸 %", round(100 * hole.mean(), 1), "높이", round(float(H.min()), 1), "~", round(float(H.max()), 1), "| 5 m 땅과 차이 가운데", round(float(np.median(np.abs(H - H5))), 2), "· 1 m 넘음 %", round(100 * float((np.abs(H - H5) > 1).mean()), 1))
