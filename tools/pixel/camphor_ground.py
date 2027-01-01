"""녹나무 쉼터 밑의 큰길과 푸른 섬(QuietCamphor.gd)이 밟을 땅의 높이를 구운 땅(art/village.bin)에서 재어 camphor.json 에 적는다.
  python3 tools/pixel/camphor_ground.py      # shapely, numpy"""
import array, json, struct, zlib
from pathlib import Path
import numpy as np
from shapely.geometry import Point, Polygon
ROOT = Path(__file__).resolve().parents[2] / "game/pixel"
# 포장한 길의 가장자리와, 길 둘 사이의 푸른 섬(x, z). 높이는 학교 밑 축대의 아랫길(QuietBank.gd)까지 잰다
ROAD = [(-17.95, -48.6), (-22.2, -61.2), (-23.65, -60.75), (-25.05, -64.95), (-24.05, -65.0), (-24.05, -66.6), (-22.9, -65.95), (-21.2, -64.95), (-19.6, -64.3), (-17.9, -63.35), (-15.35, -66.9), (-15.35, -68.7), (-13.45, -68.8), (-13.2, -69.7), (-10.9, -69.7), (-10.75, -67.25), (-9.2, -66.98), (-7.4, -66.98), (-6, -67.55), (-5.4, -66.4), (-4, -66.2), (-4, -62.3), (-7, -62.0), (-9.2, -61.9), (-14.3, -61.6), (-16.2, -60.2), (-16.35, -58.6), (-13.6, -50.4), (-13.2, -48.3)]
ISLE = [(-13.5, -50.9), (-16.1, -58.7), (-15.95, -59.95), (-14.2, -61.3), (-9.3, -61.6), (-8.95, -59.2), (-9.0, -56.0), (-10.2, -53.0), (-12.5, -50.6)]
X, Z, STEP, W, H = -26., -70., .5, 91, 49


def main():
    raw = (ROOT / "art/village.bin").read_bytes(); w = zlib.decompress(raw[4:], 31) if raw[4:6] == b"\x1f\x8b" else None
    for bits in (15, -15):
        if w is None:
            try: w = zlib.decompress(raw[4:], bits)
            except zlib.error: pass
    n = struct.unpack("<I", w[:4])[0]; at = 4 + n; tris = []
    for k in json.loads(w[4:at]):
        v = np.array(array.array("f", w[at:at + int(k[1]) * 12])).reshape(-1, 3); at += int(k[1]) * 12
        ix = np.array(array.array("i", w[at:at + int(k[2]) * 4])).reshape(-1, 3); at += int(k[2]) * 4
        if k[0] in (0, 1, 2) and len(ix): t = v[ix]; tris.append(t[(t[:, :, 0].max(1) > X - 1) & (t[:, :, 0].min(1) < X + W * STEP + 1) & (t[:, :, 2].max(1) > Z - 1) & (t[:, :, 2].min(1) < Z + H * STEP + 1)])
    t = np.concatenate(tris); a, b, c = t[:, 0], t[:, 1], t[:, 2]; D = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2]); D[np.abs(D) < 1e-9] = np.nan
    inside = Polygon(ROAD).buffer(.1).union(Polygon(ISLE)).union(Polygon([(-9.2, -61.8), (-5.8, -61.2), (-5.8, -55.5), (-9.2, -55.5)])).union(Polygon([(-10.5, -58.6), (18.9, -58.6), (18.9, -46.), (-10.5, -46.)])); g = np.full((H, W), np.nan)
    for j in range(H):
        for i in range(W):
            x, z = X + i * STEP, Z + j * STEP
            if not inside.contains(Point(x, z)) or (x < -13.6 and z < -66.9) or (x > -10.6 and z < -66.6): continue      # 뒤의 둘은 옛 비탈이 솟은 자리
            p = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / D; q = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / D
            on = (p > -1e-6) & (q > -1e-6) & (p + q < 1 + 1e-6)
            if on.any(): g[j, i] = (p * a[:, 1] + q * b[:, 1] + (1 - p - q) * c[:, 1])[on].max()
    while np.isnan(g).any():      # 밖은 이웃의 높이로 이어 둔다
        pad = np.pad(g, 1, constant_values=np.nan); near = np.stack([pad[1 + dj:H + 1 + dj, 1 + di:W + 1 + di] for dj in (-1, 0, 1) for di in (-1, 0, 1)]); mean = np.where((~np.isnan(near)).any(0), np.nansum(near, 0) / np.maximum((~np.isnan(near)).sum(0), 1), np.nan); g = np.where(np.isnan(g), mean, g)
    for _ in range(3):      # 옛 땅의 모난 턱을 고른다
        pad = np.pad(g, 1, mode="edge"); g = sum(pad[1 + dj:H + 1 + dj, 1 + di:W + 1 + di] * (2 - abs(dj)) * (2 - abs(di)) for dj in (-1, 0, 1) for di in (-1, 0, 1)) / 16
    (ROOT / "camphor.json").write_text(json.dumps({"at": [X, Z], "step": STEP, "wide": W, "high": np.round(g.ravel(), 2).tolist(), "road": ROAD, "isle": ISLE}))
    print(g.min(), g.max())


main()
