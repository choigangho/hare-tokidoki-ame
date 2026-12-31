"""도트에 빠진 집의 뼈대를 본편에서 오려 온다. 모형은 본편 것이고 색은 본편이 칠한 벽과 지붕 색이다. 겉을 새로 짓기 전의 밑그림이다.
    bash tools/pixel/bones.sh /tmp/dump ; python3 tools/pixel/frames.py /tmp/dump
나오는 것: game/pixel/art/frames/이름.bin (Frames.gd 가 세운다). 면마다 꼭짓점 셋(f4 아홉)과 색(rgba), 앞에 면의 수."""
import json, struct, sys, zlib
import numpy as np
from shapely import contains_xy, union_all
from bones import ROOT, houses, lumps, street

NOT = {"Ground.gdshader", "StreetSlab.gdshader", "Avenue.gdshader", "WalkSlab.gdshader", "WalkTar.gdshader", "TrackBed.gdshader", "SurfaceMark.gdshader", "RoadPatch.gdshader", "Drain.gdshader", "Flagstone.gdshader", "PlazaTile.gdshader", "LineMesh.gdshader", "Petals.gdshader", "Flower.gdshader", "Canopy.gdshader", "BrushLeaf.gdshader", "Leaf.gdshader", "Sprig.gdshader", "Cable.gdshader", "Laundry.gdshader", "TubeHalo.gdshader", "WornLetters.gdshader", "Carriage.gdshader"}
NOBODY = ("StreetProps", "Bridge", "Avenue.gd", "WestRoad", "EastAvenue", "Marks", "StationRoad", "StationWalks", "HouseOdds", "Sow", "Cat", "Bird", "Glory", "Flower", "Wire", "Rain", "Local", "Arcade", "StairFront", "Tracks", "Trackside", "Crossing", "Kiriya", "MarketFork", "MarketPass", "BankPlants", "Scrub", "StreetMouth", "AvenueWear", "AvenueCorner")
# 이름: 칸마다 [x0, x1, z0, z1]. 시장 북쪽은 도트 가게의 뒷벽부터 큰길까지
PLOTS = {
    "north": ([[-8.7, -7.3, -24, -10.95], [-7.3, 11.4, -24, -10.3], [11.4, 16.7, -24, -15.6], [16.7, 22.5, -24, -11.8], [22.5, 27.1, -24, -12.55], [30, 45.2, -24, -10.3], [48.5, 57, -24, -10.3]], ["B2493", "B2518", "B2519", "B2522"]),
    "southwest": ([[-125, -53.8, -8, 32]], ["B2430", "B2431"]),
    # 도트의 마당은 본편보다 7 m 깊게 지어 두었다. 마당을 살리고 본편 큰 집의 앞면만 마당 끝 벽으로 옮긴다
    "yard": ([[30.4, 45.3, 7.55, 8.75]], []),
}
SHIFT = {"yard": np.array([0, 0, 7.75])}


def fits(k, p):
    """칸 안에서도 버릴 것: 남서쪽은 큰길 위의 것, 마당은 땅에 붙은 것"""
    m = p.mean(1); return m[:, 2] > -3.2 - .13 * (m[:, 0] + 54) if k == "southwest" else p[:, :, 1].max(1) > 1.2 if k == "yard" else np.ones(len(p), bool)


def block(ts):
    """걷는 자리표에서 막을 칸. 발끝부터 가슴까지의 높이에 벽이 지나는 칸"""
    raw = (ROOT / "game/pixel/art/village_walk.bin").read_bytes(); n = struct.unpack("<I", raw[:4])[0]; raw = zlib.decompress(raw[4:]); x0, z0, w, h = struct.unpack("<4i", raw[:16]); g = np.frombuffer(raw[16:16 + w * h * 2], "<i2").reshape(h, w); out = []
    for t in ts:
        a, b, c = t[:, 0], t[:, 1], t[:, 2]; k = np.ceil(np.maximum.reduce([np.linalg.norm(b - a, axis=1), np.linalg.norm(c - a, axis=1), np.linalg.norm(c - b, axis=1)]) / .1).astype(int).clip(1, 400)
        for n in np.unique(k):
            i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1)); m = i + j <= n; u, v = i[m] / n, j[m] / n; q = k == n; p = (a[q, None] + (b - a)[q, None] * u[None, :, None] + (c - a)[q, None] * v[None, :, None]).reshape(-1, 3)
            x, z = np.floor(p[:, 0] / .125).astype(int) - x0, np.floor(p[:, 2] / .125).astype(int) - z0; m = (x >= 0) & (x < w) & (z >= 0) & (z < h); x, z, y = x[m], z[m], p[m, 1]; f = g[z, x]; m = (f != -32768) & (y > f / 100 + .4) & (y < f / 100 + 1.6); out.append(np.unique(z[m] * w + x[m]))
    return np.unique(np.concatenate(out)).astype("<i4")


def cut(t, c, box):
    """세모를 칸 안쪽만 남기고 자른다"""
    out, col = [], []
    x0, x1, z0, z1 = box; lo, hi = t.min(1), t.max(1); k = (hi[:, 0] > x0) & (lo[:, 0] < x1) & (hi[:, 2] > z0) & (lo[:, 2] < z1); t, c = t[k], c[k]; lo, hi = lo[k], hi[k]
    whole = (lo[:, 0] >= x0) & (hi[:, 0] <= x1) & (lo[:, 2] >= z0) & (hi[:, 2] <= z1)
    for p, q in zip(t[~whole], c[~whole]):
        for a, s, at in ((0, 1, x0), (0, -1, x1), (2, 1, z0), (2, -1, z1)):
            d = (p[:, a] - at) * s; new = []
            for i in range(len(p)):
                j = (i + 1) % len(p)
                if d[i] >= 0: new.append(p[i])
                if (d[i] >= 0) != (d[j] >= 0): new.append(p[i] + (p[j] - p[i]) * d[i] / (d[i] - d[j]))
            p = np.array(new)
            if len(p) < 3: break
        for i in range(1, len(p) - 1): out.append([p[0], p[i], p[i + 1]]); col.append(q)
    return np.concatenate([t[whole], np.array(out).reshape(-1, 3, 3)]), np.concatenate([c[whole], np.array(col).reshape(-1, 3)])


def main(folder):
    L = json.loads(open(folder + "/bones.json").read()); b = np.memmap(folder + "/bones.bin", np.uint8, "r"); all_ = houses(); out = ROOT / "game/pixel/art/frames"; out.mkdir(parents=True, exist_ok=True); got = {k: ([], []) for k in PLOTS}
    mask = {k: union_all([p for i in ids for p in all_[i][0]]).buffer(.5) for k, (_, ids) in PLOTS.items()}
    for r in L:
        if r[5] in NOT or any(k in r[0] or k in r[1] for k in NOBODY): continue
        at, nv, ni = r[2:5]; v = street(np.frombuffer(b[at:at + nv * 12].tobytes(), "<f4").reshape(-1, 3).astype(float))
        hit = [k for k, (boxes, _) in PLOTS.items() if any(v[:, 0].max() > x0 and v[:, 0].min() < x1 and v[:, 2].max() > z0 and v[:, 2].min() < z1 for x0, x1, z0, z1 in boxes)]
        hit = [k for k in hit if k != "yard" or r[0] in ("Districts.gd", "EastSouth.gd")]
        if not hit: continue
        f = np.frombuffer(b[at + nv * 12:at + nv * 12 + ni * 4].tobytes(), "<i4").reshape(-1, 3) if ni else np.arange(nv // 3 * 3).reshape(-1, 3)
        tone = np.array(r[6][:3]) if r[6] else np.array([1., 1, 1]); c = np.tile(tone, (len(f), 1))
        if r[8] >= 0 and (not r[6] or min(tone) > .99):      # 꼭짓점의 색은 빛의 양이라 화면 색으로 바꾼다
            if r[5] == "ShopSkin.gdshader": q = np.frombuffer(b[r[8]:r[8] + nv * 8].tobytes(), "<f2").reshape(-1, 4)[:, :3].astype(float)
            else: q = np.frombuffer(b[r[8]:r[8] + nv * 4].tobytes(), np.uint8).reshape(-1, 4)[:, :3] / 255
            if r[1].startswith("@Multi"): continue      # 여러 벌 놓은 잔 물건은 색 자리에 다른 값이 들어 있다
            q = np.clip(np.nan_to_num(q), 0, 1); c = np.where(q <= .0031308, q * 12.92, 1.055 * q ** (1 / 2.4) - .055)[f].mean(1)
        if r[5] in ("Window.gdshader", "NightPane.gdshader"): c[:] = (.20, .22, .25)
        t = v[f]; g = lumps(t); lo = np.full((g.max() + 1, 3), 1e9); hi = -lo
        for k in range(3): np.minimum.at(lo, g, t[:, k]); np.maximum.at(hi, g, t[:, k])
        ar = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2; size = (hi - lo).max(1); thin = np.bincount(g, ar) / size < .13; flat = (np.ptp(t[:, :, 1], axis=1) < .12) & (t[:, :, 1].max(1) < .5)      # 전선과 땅바닥은 버린다
        keep = ((size >= .5) & ~thin)[g] & ~flat & (c[:, 1] <= np.maximum(c[:, 0], c[:, 2]) + .06)      # 잔 조각과 풀빛은 버린다
        for k in hit:
            m = keep.copy()
            if r[0] == "Districts.gd": q = t.mean(1); m &= ~contains_xy(mask[k], q[:, 0], q[:, 2])
            for box in PLOTS[k][0]:
                if m.any():
                    p, q = cut(t[m], c[m], box)
                    if len(p): got[k][0].append(p); got[k][1].append(q)
    walls = []
    for k, (t, c) in got.items():
        t, c = np.concatenate(t), np.concatenate(c); m = fits(k, t); t, c = t[m] + SHIFT.get(k, 0), c[m]; a = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1); t, c = t[a > 2e-4], c[a > 2e-4]; walls.append(t)
        raw = t.astype("<f4").tobytes() + (np.c_[c, np.ones(len(c))] * 255).round().clip(0, 255).astype(np.uint8).tobytes(); (out / f"{k}.bin").write_bytes(struct.pack("<II", len(t), len(raw)) + zlib.compress(raw, 9))
        print(k, "면", len(t), "넓이", round(float(a.sum() / 2)), "KB", (out / f"{k}.bin").stat().st_size // 1024, "범위", t.reshape(-1, 3).min(0).round(1), t.reshape(-1, 3).max(0).round(1))

    raw = block(walls).tobytes(); (out / "walls.bin").write_bytes(struct.pack("<II", len(raw) // 4, len(raw)) + zlib.compress(raw, 9)); print("막은 칸", len(raw) // 4)


if __name__ == "__main__": main(sys.argv[1])
