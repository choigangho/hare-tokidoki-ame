"""도트에 빠진 집의 뼈대를 본편에서 오려 온다. 모형은 본편 것이고 색은 본편이 칠한 벽과 지붕 색이다. 겉을 새로 짓기 전의 밑그림이다.
    bash tools/pixel/bones.sh /tmp/dump ; python3 tools/pixel/frames.py /tmp/dump
나오는 것: game/pixel/art/frames/이름.bin (Frames.gd 가 세운다). 결의 갈래마다 자리·방향·결 자리·창 크기·색과 그늘이 차례로 든다."""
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
}


def fits(k, p):
    """칸 안에서도 버릴 것: 남서쪽은 큰길 위의 것"""
    m = p.mean(1); return m[:, 2] > -3.2 - .13 * (m[:, 0] + 54) if k == "southwest" else np.ones(len(p), bool)


KINDS = ["plain", "plaster", "conc", "wood", "tile", "brick", "awn", "tin", "glass"]      # Frames.gd 의 결 그림과 같은 차례


def kind(r, c, t, g):
    """면마다 무슨 결을 입힐지. 가는 살과 작은 조각은 민무늬"""
    name, sh = r[1].lower(), r[5]; lum = c @ (.3, .55, .15); lo = np.full((g.max() + 1, 3), 1e9); hi = -lo
    for k in range(3): np.minimum.at(lo, g, t[:, k]); np.maximum.at(hi, g, t[:, k])
    size = np.sort(hi - lo, axis=1)[:, ::-1][g]; wide = size[:, 1] > .4; warm = c[:, 0] - c[:, 2]
    if sh in ("Window.gdshader", "NightPane.gdshader"): return np.full(len(c), 8)
    k = np.where(lum > .5, 1, 2); k = np.where((warm > .10) & (lum < .45), 3, k)
    if sh == "Roof.gdshader": k[:] = 4
    elif sh == "WallTile.gdshader": k[:] = 5
    elif "tin" in name or "slat" in name or "shut" in name: k[:] = 7
    elif "steel" in name or "plain" in name: k[:] = 0
    elif "wood" in name: k[:] = 3
    k = np.where((warm > .35) & (lum > .5), 6, k)
    if sh == "": k = np.where((lum < .28) & (warm < .03) & (size[:, 0] > .5) & (size[:, 1] > .45) & (size[:, 2] < .12), 8, k)
    return np.where(wide | (k == 8), k, 0)


def split(t, extra, long=.8):
    """그늘을 꼭짓점에 구우려고 큰 면을 잘게 나눈다"""
    while True:
        e = np.linalg.norm(t[:, [1, 2, 0]] - t, axis=2); m = e.max(1) > long
        if not m.any(): return t, extra
        q, i = t[m], e[m].argmax(1); n = np.arange(len(q)); a, b, c = q[n, i], q[n, (i + 1) % 3], q[n, (i + 2) % 3]; h = (a + b) / 2
        t = np.concatenate([t[~m], np.stack([a, h, c], 1), np.stack([h, b, c], 1)]); extra = np.concatenate([extra[~m], extra[m], extra[m]])


def panes(t, n):
    """유리마다 (가로, 세로, 너비, 높이, 씨). 한 창틀의 여러 짝은 같은 씨를 쓴다"""
    g = lumps(t); u = np.stack([n[:, 2], np.zeros(len(n)), -n[:, 0]], 1); u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-9); N = g.max() + 1; first = np.zeros(N, int); area = np.zeros(N); s = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) * (abs(n[:, 1]) < .5)
    for i in np.argsort(s): first[g[i]] = i      # 가장 넓은 면의 방향이 창의 방향
    way = u[first][g]; x = (t * way[:, None]).sum(2); y = t[:, :, 1]; lo = np.full((N, 2), 1e9); hi = -lo
    for k in range(3):
        np.minimum.at(lo[:, 0], g, x[:, k]); np.maximum.at(hi[:, 0], g, x[:, k]); np.minimum.at(lo[:, 1], g, y[:, k]); np.maximum.at(hi[:, 1], g, y[:, k])
    c = np.zeros((N, 3)); np.add.at(c, g, t.mean(1)); c /= np.bincount(g)[:, None]; own = np.arange(N); d = n[first]
    for i in range(N):
        near = np.flatnonzero((np.linalg.norm(c - c[i], axis=1) < 3) & (abs(d @ d[i]) > .95) & (abs((c - c[i]) @ d[i]) < .25) & (abs(c[:, 1] - c[i, 1]) < .5) & (lo[:, 0] < hi[i, 0] + .22) & (hi[:, 0] > lo[i, 0] - .22))
        own[np.isin(own, own[near])] = own[near].min()
    for i in np.unique(own): m = own == i; lo[m, 0], hi[m, 0] = lo[m, 0].min(), hi[m, 0].max()
    seed = np.sin(own * 12.9898 + 4.1) * 43758.5453; seed -= np.floor(seed); return np.stack([x - lo[g, None, 0], y - lo[g, None, 1]], 2), (hi - lo)[g], seed[g]


def dim(t, n, folder):
    """꼭짓점마다 처마와 구석의 그늘(0 어두움 ~ 1). 1.6 m 안을 가리는 것만 셈한다"""
    import ctypes, subprocess
    so = folder + "/match.so"; subprocess.run(["g++", "-O3", "-march=native", "-shared", "-fPIC", "-pthread", "-o", so, str(ROOT / "tools/pixel/match.cpp")], check=True); lib = ctypes.CDLL(so); P = np.ctypeslib.ndpointer; F = P(np.float32, flags="C"); lib.build.restype = ctypes.c_void_p; lib.build.argtypes = [F, ctypes.c_int]; lib.shoot.argtypes = [ctypes.c_void_p, F, F, ctypes.c_int, ctypes.c_float, F, P(np.int32, flags="C")]
    f = np.ascontiguousarray(t, np.float32); h = lib.build(f, len(f)); c = t.mean(1); p = (t * .97 + c[:, None] * .03).reshape(-1, 3); m = np.repeat(n, 3, 0); out = np.zeros(len(p)); rng = np.random.default_rng(3); K = 20
    for _ in range(K):
        d = rng.normal(size=3); d /= np.linalg.norm(d); d = m + d * .98; d[:, 1] += .25; d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); w = np.empty(len(p), np.float32); i = np.empty(len(p), np.int32)
        lib.shoot(h, np.ascontiguousarray(p + m * .012, np.float32), np.ascontiguousarray(d, np.float32), len(p), 1.6, w, i); out += np.where(i < 0, 1, w / 1.6)
    return (out / K).reshape(-1, 3)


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
    return np.concatenate([t[whole], np.array(out).reshape(-1, 3, 3)]), np.concatenate([c[whole], np.array(col).reshape(-1, c.shape[1])])


def main(folder):
    L = json.loads(open(folder + "/bones.json").read()); b = np.memmap(folder + "/bones.bin", np.uint8, "r"); all_ = houses(); out = ROOT / "game/pixel/art/frames"; out.mkdir(parents=True, exist_ok=True); got = {k: ([], []) for k in PLOTS}
    mask = {k: union_all([p for i in ids for p in all_[i][0]]).buffer(.5) for k, (_, ids) in PLOTS.items()}
    for r in L:
        if r[5] in NOT or any(k in r[0] or k in r[1] for k in NOBODY): continue
        at, nv, ni = r[2:5]; v = street(np.frombuffer(b[at:at + nv * 12].tobytes(), "<f4").reshape(-1, 3).astype(float))
        hit = [k for k, (boxes, _) in PLOTS.items() if any(v[:, 0].max() > x0 and v[:, 0].min() < x1 and v[:, 2].max() > z0 and v[:, 2].min() < z1 for x0, x1, z0, z1 in boxes)]
        if not hit: continue
        f = np.frombuffer(b[at + nv * 12:at + nv * 12 + ni * 4].tobytes(), "<i4").reshape(-1, 3) if ni else np.arange(nv // 3 * 3).reshape(-1, 3)
        tone = np.array(r[6][:3]) if r[6] else np.array([1., 1, 1]); c = np.tile(tone, (len(f), 1))
        if r[8] >= 0 and (not r[6] or min(tone) > .99):      # 꼭짓점의 색은 빛의 양이라 화면 색으로 바꾼다
            if r[5] == "ShopSkin.gdshader": q = np.frombuffer(b[r[8]:r[8] + nv * 8].tobytes(), "<f2").reshape(-1, 4)[:, :3].astype(float)
            else: q = np.frombuffer(b[r[8]:r[8] + nv * 4].tobytes(), np.uint8).reshape(-1, 4)[:, :3] / 255
            if r[1].startswith("@Multi"): continue      # 여러 벌 놓은 잔 물건은 색 자리에 다른 값이 들어 있다
            q = np.clip(np.nan_to_num(q), 0, 1); c = np.where(q <= .0031308, q * 12.92, 1.055 * q ** (1 / 2.4) - .055)[f].mean(1)
        if r[5] in ("Window.gdshader", "NightPane.gdshader"): c[:] = (.20, .22, .25)
        t = v[f]; g = lumps(t); c = np.c_[c, kind(r, c, t, g)]; lo = np.full((g.max() + 1, 3), 1e9); hi = -lo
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
        t, c = np.concatenate(t), np.concatenate(c); m = fits(k, t); t, c = t[m], c[m]; a = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1); t, c = t[a > 2e-4], c[a > 2e-4]; walls.append(t)
        # 겉과 속이 뒤집힌 면이 섞여 있어, 바깥(집 덩어리 밖)으로 트인 쪽을 앞으로 삼는다
        t, c = split(t, c); n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); up, dn = dim(t, n, folder), dim(t, -n, folder); m = dn.mean(1) > up.mean(1) + .02; n[m] *= -1; up[m] = dn[m]; t[m] = t[m][:, ::-1]; up[m] = up[m][:, ::-1]
        u = np.stack([n[:, 2], np.zeros(len(n)), -n[:, 0]], 1); q = np.linalg.norm(u, axis=1) < .05; u[q] = (1, 0, 0); u /= np.linalg.norm(u, axis=1, keepdims=True); v = np.cross(n, u); v[v[:, 1] < 0] *= -1; uv = np.stack([(t * u[:, None]).sum(2), (t * v[:, None]).sum(2)], 2); more = np.zeros((len(t), 3, 2)); g = c[:, 3] == 8
        if g.any(): uv[g], wh, seed = panes(t[g], n[g]); more[g] = np.stack([wh[:, 0] + np.floor(seed * 64) * 64, wh[:, 1]], 1)[:, None]
        more[~g, :, 1] = t[~g, :, 1]; raw = b""; head = []
        for i in range(len(KINDS)):
            m = c[:, 3] == i; head.append(int(m.sum())); rgba = np.concatenate([np.repeat(c[m, None, :3], 3, 1), up[m][:, :, None]], 2); raw += t[m].astype("<f4").tobytes() + np.repeat(n[m, None], 3, 1).astype("<f4").tobytes() + uv[m].astype("<f4").tobytes() + more[m].astype("<f4").tobytes() + rgba.astype("<f4").tobytes()
        (out / f"{k}.bin").write_bytes(struct.pack("<I%di" % len(KINDS), len(raw), *head) + zlib.compress(raw, 9)); print(k, dict(zip(KINDS, head)), "MB", round((out / f"{k}.bin").stat().st_size / 1e6, 1))
    raw = block(walls).tobytes(); (out / "walls.bin").write_bytes(struct.pack("<II", len(raw) // 4, len(raw)) + zlib.compress(raw, 9)); print("막은 칸", len(raw) // 4)


if __name__ == "__main__": main(sys.argv[1])
