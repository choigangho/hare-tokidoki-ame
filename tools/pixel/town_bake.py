"""본편 마을을 도트 뼈대로 옮긴다. 땅과 길은 통째로, 집은 한 채씩 이름이 붙은 덩어리로.
    python3 tools/world/bake.py                                   본편 마을 자료(공유 폴더에 있으면 몇 초)
    godot --headless --path game --script ../tools/pixel/town_dump.gd -- /tmp/dump      5분쯤
    python3 tools/pixel/town_bake.py /tmp/dump                    30초쯤
나오는 것: game/pixel/village.json(집 목록. 손으로 고쳐도 되지만 다시 구우면 덮어쓴다), art/village.bin(땅), art/village_walk.bin(걷는 높이).
좌표는 모두 도트 거리의 것이다: x 동쪽, z 남쪽, y 는 상점가 바닥이 0."""
import json, sys, zlib
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
from shapely import contains_xy, make_valid
from shapely.affinity import rotate
from shapely.geometry import MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union

import town_trim
import town_ways

ROOT = Path(__file__).resolve().parents[2]; DUMP = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/dump"); ART = ROOT / "game/pixel/art"
LIST = json.loads((DUMP / "mesh.json").read_text()); BIN = np.memmap(DUMP / "mesh.bin", np.uint8, "r")
C, D = .9285, .3714; ORIGIN = np.array([278.6, 3.28, -78.0])
X0, Z0, S, W, H = -60., -400., 4, 2000, 1980      # 본편 좌표의 높이 그림. 25 cm 칸
GROUND = {"Ground.gdshader", "Masonry.gdshader", "Blockwork.gdshader", "TrackBed.gdshader", "Stoop.gdshader", "Drain.gdshader", "Quay.gdshader", "Wharf.gdshader", "Court.gdshader"}
GREEN = {"Petals.gdshader", "Flower.gdshader", "Plumage.gdshader", "CatFur.gdshader", "CatSkin.gdshader", "Cable.gdshader", "Carriage.gdshader", "LineMesh.gdshader", "CarriageGlass.gdshader"}
LOOSE = ("Cat", "Bird", "Kite", "Plant", "Glory", "Garden.", "Grove", "Flower", "Local", "StreetProps", "Wire", "PowerLine", "Line.", "Goods", "Props", "Shrub", "Pine", "Scrub", "Curtain", "Town.gd", "Arcade", "Ferry", "Tug", "Vessel", "FlowerBoat", "Afloat", "Pole")
KINDS = ["grass", "tar", "slab", "stone", "conc", "ballast", "step"]      # 땅의 재료. Village.gd 의 COATS 와 차례가 같다

# 도트 상점가가 스스로 짓는 땅(x0, z0, x1, z1). 여기의 본편 땅과 집은 뺀다
FLOOR = [(-34., -10., 57., 16.), (-33., 15.9, -9., 50.4)]
SHOPS = unary_union([box(-29., -15.4, 57.2, 16.2), rotate(box(-26.8, 14., -10.4, 50.4), 8.28, origin=(-18.6, 18.4)), box(-37.2, 4.4, -28., 13.6), box(-22., -43., -6., -27.)])
# 진짜로 지은 집(homes/)이 스스로 까는 터: 원점 x·z, 안쪽 x 가 가리키는 쪽, 그 안의 네모들(x0, z0, x1, z1). 여기의 본편 땅은 뺀다
LOTS = {"B2396": ((-24.39, -52.5), (-.32254, -.94655), [(-5.5, -13.5, 13.4, 3.5)])}
# 짓다 멈춘 집(homes/later/): "B2482": ((-6.58, -73.42), (0., 1.), [(-5.1, -4.6, 6.4, .02), (.3, 0., 2.6, 1.8), (2.6, 0., 3.6, 2.3), (3.6, 0., 6.4, 2.95)])
# 마을 땅을 상점가 바닥(0)에 맞춰 눕히는 자리와 풀어 주는 너비
LEVEL = (-29., -10., 57., 14.); EASE = 5.3


# 걸어 볼 길의 들르는 곳(x, z)
ROUTES = {"up": [(-13.5, -43.), (-125., -249.)], "west": [(-36., -2.), (-150., -20.), (-300., -78.), (-120., -140.)], "east": [(59., 0.), (102., 0.), (45., -30.), (45., -90.), (90., -190.)], "sea": [(-19.8, 32.), (-10., 58.), (-60., 40.), (-40., 0.)]}


def street(p):
    q = p - ORIGIN; return np.stack([q[..., 0] * C - q[..., 2] * D, q[..., 1], q[..., 0] * D + q[..., 2] * C], -1)


def back(x, z): return x * C + z * D + ORIGIN[0], -x * D + z * C + ORIGIN[2]


def near(x, z):
    dx = np.maximum(np.maximum(LEVEL[0] - x, x - LEVEL[2]), 0); dz = np.maximum(np.maximum(LEVEL[1] - z, z - LEVEL[3]), 0); t = np.clip(1 - np.hypot(dx, dz) / EASE, 0, 1); return t * t * (3 - 2 * t)


def settle(p):
    """상점가 둘레의 땅만 바닥 높이로 눕힌다. 높은 물건(3 m 위)은 그대로"""
    k = near(p[..., 0], p[..., 2]) * (abs(p[..., 1]) < 3); p = p.copy(); p[..., 1] -= p[..., 1] * k; return p


def built(x, z):
    """진짜로 지은 집의 터 안인가"""
    on = np.zeros(np.shape(x), bool)
    for (ox, oz), (a, b), rects in LOTS.values():
        u, v = (x - ox) * a + (z - oz) * b, -(x - ox) * b + (z - oz) * a
        for x0, z0, x1, z1 in rects: on |= (u > x0) & (u < x1) & (v > z0) & (v < z1)
    return on


def tris(r):
    at, nv, ni = r[2], r[3], r[4]; v = BIN[at:at + nv * 12].view("<f4").reshape(-1, 3).astype(float)
    return v[BIN[at + nv * 12:at + nv * 12 + ni * 4].view("<i4").reshape(-1, 3)] if ni else v[:nv // 3 * 3].reshape(-1, 3, 3)


def raster(z, p, x0=X0, z0=Z0, s=S):
    h_, w_ = z.shape; p = p.copy(); p[..., 0] = (p[..., 0] - x0) * s; p[..., 2] = (p[..., 2] - z0) * s
    p = p[(p[..., 0].max(1) > 0) & (p[..., 0].min(1) < w_) & (p[..., 2].max(1) > 0) & (p[..., 2].min(1) < h_)]
    for f in range(0, len(p), 20000):
        q = p[f:f + 20000]; a, b, c = q.transpose(1, 0, 2); u, v = b - a, c - a; d = u[:, 0] * v[:, 2] - u[:, 2] * v[:, 0]
        lo = np.ceil(q[:, :, [0, 2]].min(1)).astype(int).clip(0); hi = np.minimum(np.floor(q[:, :, [0, 2]].max(1)).astype(int), [w_ - 1, h_ - 1]); n = (hi - lo + 1).clip(0)
        cnt = n[:, 0] * n[:, 1] * (abs(d) > 1e-6); r = np.repeat(np.arange(len(a)), cnt)
        if not len(r): continue
        o = np.arange(len(r)) - (np.cumsum(cnt) - cnt)[r]; x = lo[r, 0] + o % n[r, 0]; y = lo[r, 1] + o // n[r, 0]; dx, dy = x - a[r, 0], y - a[r, 2]
        g = (dx * v[r, 2] - dy * v[r, 0]) / d[r]; t = (dy * u[r, 0] - dx * u[r, 2]) / d[r]; k = (g >= -1e-6) & (t >= -1e-6) & (g + t <= 1 + 1e-6)
        np.maximum.at(z, (y[k], x[k]), (a[r, 1] + g * u[r, 1] + t * v[r, 1])[k])


def sort_out():
    """본편의 모양을 땅, 집, 먼 바깥으로 가른다"""
    land, tall, far = [], np.full((H, W), -99.), []; low = np.full((H, W), -99.)
    for r in LIST:
        h, n, sh = r[0], r[1], r[7]; kind = n.split("_")[0]; own = h == "Districts.gd"
        if sh in GREEN: continue
        if own and (kind == "Coast" or n.startswith("EP")): far.append((r, sh)); continue
        if own and kind in ("Detail", "Entry", "Laundry", "Appliance", "Sea", "SeaFar"): continue
        if sh in GROUND or own and kind in ("Wall", "Shrine"):
            if any(k in h for k in LOOSE): continue
            t = tris(r); raster(low, t); land.append((sh or "Wall", t)); continue
        if any(k in h for k in LOOSE): continue
        raster(tall, tris(r))
    return land, low, tall, far


def rect(p):
    """둘레를 감싼 가장 작은 네모. 긴 쪽이 u"""
    q = np.array(p.minimum_rotated_rectangle.exterior.coords)[:4]; a, b = q[1] - q[0], q[2] - q[1]
    if np.hypot(*a) < np.hypot(*b): q = np.roll(q, -1, 0); a, b = b, q[2] - q[1]
    return q.mean(0), a / np.hypot(*a), np.hypot(*a), np.hypot(*b)


def roof(p, top, base, hint):
    """높이 그림에서 처마와 용마루를 읽는다. 돌려주는 것: [가운데 x, z, 방향, 길이, 너비, 처마, 용마루, 모양]"""
    m, u, L, B = rect(p); v = np.array([-u[1], u[0]]); s = np.linspace(-.47, .47, 25); a, b = np.meshgrid(s, s); x = m[0] + u[0] * a * L + v[0] * b * B; z = m[1] + u[1] * a * L + v[1] * b * B
    bx, bz = back(x, z); i, j = ((bz - Z0) * S).round().astype(int), ((bx - X0) * S).round().astype(int); ok = (i >= 0) & (j >= 0) & (i < H) & (j < W); h = np.where(ok, top[i.clip(0, H - 1), j.clip(0, W - 1)], -99) - ORIGIN[1]
    ok = h > base + 1.8
    if ok.mean() < .35: return None
    peak = float(np.percentile(h[ok], 93)); edge = ok & (np.maximum(abs(a), abs(b)) > .40); eave = float(np.percentile(h[edge if edge.sum() > 20 else ok], 25)); eave = max(eave, base + 2.2)
    angle = float(np.arctan2(u[1], u[0])); shape = "flat"
    if peak - eave > .55 and peak - base < 14:
        d = np.where(ok, h, np.nan)
        with np.errstate(all="ignore"): across = np.nanmean(d[10:15]) - np.nanmean(np.r_[d[:4], d[-4:]]); along = np.nanmean(d[:, 10:15]) - np.nanmean(np.c_[d[:, :4], d[:, -4:]])
        shape = "hip" if hint == "hip" and min(across, along) > .25 else "gable"
        if along > across + .15 and shape == "gable": angle += np.pi / 2; L, B = B, L      # 용마루가 짧은 쪽으로 간 집
        peak = min(max(peak, eave + .8), eave + B * .42)
    else: peak = eave = float(np.median(h[ok])) if peak - base < 14 else peak
    return [round(float(q), 3) for q in (m[0], m[1], angle, L, B, eave, peak)] + [shape]


def homes(low, tall, walk):
    data = ROOT / "tools/terrain/data"; pads = json.loads((data / "pads.json").read_text())["houses"]; looks = {h["id"]: h for h in json.loads((data / "house_look.json").read_text())["houses"]}; shops = {s["id"]: s for s in json.loads((data / "shops.json").read_text())}
    flat = lambda q: (lambda a: make_valid(Polygon(a[:, [0, 2]])))(street(np.array([[x, 0., -y] for x, y in q])))
    fill = np.where(low > -90, low, np.nan); blank = np.isnan(fill) & np.isfinite(walk); fill[blank] = walk[blank]
    idx = ndi.distance_transform_edt(np.isnan(fill), return_distances=False, return_indices=True); base_map = ndi.percentile_filter(fill[tuple(idx)][::2, ::2], 20, 9)      # 둘레의 낮은 땅
    out, done = [], []

    def ground(p):
        q = np.array(p.exterior.coords); bx, bz = back(q[:, 0], q[:, 1]); i, j = ((bz - Z0) * S / 2).astype(int).clip(0, H // 2 - 1), ((bx - X0) * S / 2).astype(int).clip(0, W // 2 - 1); h = base_map[i, j] - ORIGIN[1]; return float(h.min()), float(np.median(h))

    def add(name, poly, pieces, hint, near_shop, front=None):
        blocks = []; foot = 1e9
        for p in pieces:
            for q in (p.geoms if hasattr(p, "geoms") else [p]):
                if q.geom_type != "Polygon" or q.area < (12 if near_shop else 3): continue
                q = q.buffer(-.02).simplify(.12)
                if q.geom_type != "Polygon" or q.is_empty or min(rect(q)[2:]) < 1.3: continue
                lo, mid = ground(q); r = roof(q, tall, mid, hint)
                if not r: continue
                full = q.area / max(r[3] * r[4], .1)      # 네모에 가까운 것만 기울어진 지붕을 얹고, 아니면 윤곽대로 세운다
                if full < .80: r[7] = "flat"; r[5] = r[6] = (r[5] + r[6]) / 2
                foot = min(foot, lo); blocks.append({"box": r[:5], "eave": round(r[5], 2), "ridge": round(r[6], 2), "roof": r[7], **({"line": [[round(a, 2), round(b, 2)] for a, b in q.exterior.coords[:-1]]} if full < .80 else {})})
        if not blocks: return
        one = {"id": name, "foot": round(foot - .3, 2), "floor": round(ground(poly if poly.geom_type == "Polygon" else max(poly.geoms, key=lambda g: g.area))[1], 2), "blocks": blocks}
        if front: one["front"] = front
        out.append(one)

    for h in pads:
        poly = flat(h["poly"]); done.append(poly.buffer(.9)); cut = poly.intersects(SHOPS); hid = looks.get(h["id"], {}); pieces = [flat(q["poly"]) for q in hid.get("pieces", [])] or [poly]
        if cut and poly.difference(SHOPS).area < .985 * poly.area: pieces = [p.difference(SHOPS.buffer(.3)) for p in pieces]
        else: cut = False
        s = shops.get(h["id"]); front = None
        if s and not cut: a = street(np.array([[s["a"][0], 0., -s["a"][1]], [s["b"][0], 0., -s["b"][1]]])); front = [round(float(q), 2) for q in (*a[0, [0, 2]], *a[1, [0, 2]])]
        add(h["id"], poly, pieces, hid.get("shape", "gable"), cut, front)
    # 지도에는 없고 본편에서 따로 지은 집
    d = tall - fill[tuple(idx)]; m = (tall > -90) & (d > 2.3) & ~np.isfinite(walk); m = ndi.binary_opening(m, np.ones((6, 6))); ii, jj = np.mgrid[0:H, 0:W]; q = street(np.stack([X0 + jj / S, 0 * jj, Z0 + ii / S], -1)); mine = unary_union(done + [SHOPS]); m &= ~contains_xy(mine, q[..., 0], q[..., 2]); m = ndi.binary_opening(m, np.ones((6, 6))); tag, n = ndi.label(m)
    for k, sl in enumerate(ndi.find_objects(tag), 1):
        i, j = np.nonzero(tag[sl] == k)
        if len(i) < 8 * S * S or len(i) > 700 * S * S: continue
        i, j = i + sl[0].start, j + sl[1].start; cells = unary_union([box(a - .5, b - .5, a + .5, b + .5) for b, a in zip(i[(i % 2 == 0) & (j % 2 == 0)] / 2, j[(i % 2 == 0) & (j % 2 == 0)] / 2)]).buffer(.2)
        cells = max(cells.geoms, key=lambda g: g.area) if cells.geom_type == "MultiPolygon" else cells
        c = np.array(cells.exterior.coords) / 2; poly = Polygon(street(np.stack([X0 + c[:, 0], 0 * c[:, 0], Z0 + c[:, 1]], -1))[:, [0, 2]]).simplify(.4); at = poly.centroid
        add(f"X{round(at.x):+04d}{round(at.y):+04d}", poly, [poly], "gable", False)
    return out


def patches(low, walk8):
    """본편이 따로 만든 길바닥과 계단. 걷는 높이에서 되살린다(12.5 cm 칸)"""
    h, w = walk8.shape; g = np.full((h, w), np.nan); up = np.repeat(np.repeat(low, 2, 0), 2, 1)[:h, :w]; n = min(h, up.shape[0]), min(w, up.shape[1]); g[:n[0], :n[1]] = np.where(up[:n[0], :n[1]] > -90, up[:n[0], :n[1]], np.nan)
    lack = np.isfinite(walk8) & ~(abs(walk8 - g) < .10); lack = ndi.binary_opening(lack, np.ones((3, 3))); lack = ndi.binary_dilation(lack, np.ones((3, 3)), 2) & np.isfinite(walk8)
    y = np.where(lack, walk8, np.nan); out = []; i, j = np.nonzero(lack[:-1, :-1]); q = np.stack([y[i, j], y[i, j + 1], y[i + 1, j + 1], y[i + 1, j]], 1); ok = np.isfinite(q).all(1); i, j, q = i[ok], j[ok], q[ok]
    print("덧댄 바닥", len(i) / 64, "m2")
    soft = np.ptp(q, 1) < .11; x, z = X0 + j * .125, Z0 + i * .125; quad = lambda x, z, y: np.stack([np.stack([x, y[:, 0], z], -1), np.stack([x + .125, y[:, 1], z], -1), np.stack([x + .125, y[:, 2], z + .125], -1), np.stack([x, y[:, 3], z + .125], -1)], 1)
    a = quad(x, z, q)[soft]; out.append(a)
    # 단이 진 칸: 가운데를 갈라 낮은 쪽과 높은 쪽을 평평하게, 그 사이를 세운다
    s = ~soft; x, z, q, i, j = x[s], z[s], q[s], i[s], j[s]; steep_x = abs(q[:, 0] + q[:, 3] - q[:, 1] - q[:, 2]) > abs(q[:, 0] + q[:, 1] - q[:, 2] - q[:, 3])
    for way in (True, False):
        k = steep_x == way; X, Z, Q = x[k], z[k], q[k]; o = np.zeros(len(X))
        lo, hi = ((Q[:, 0] + Q[:, 3]) / 2, (Q[:, 1] + Q[:, 2]) / 2) if way else ((Q[:, 0] + Q[:, 1]) / 2, (Q[:, 2] + Q[:, 3]) / 2); e = .0625
        p = lambda dx, y, dz: np.stack([X + dx, y, Z + dz], -1)
        if way: out += [np.stack([p(0, lo, 0), p(e, lo, 0), p(e, lo, .125), p(0, lo, .125)], 1), np.stack([p(e, hi, 0), p(.125, hi, 0), p(.125, hi, .125), p(e, hi, .125)], 1), np.stack([p(e, lo, 0), p(e, hi, 0), p(e, hi, .125), p(e, lo, .125)], 1)]
        else: out += [np.stack([p(0, lo, 0), p(.125, lo, 0), p(.125, lo, e), p(0, lo, e)], 1), np.stack([p(0, hi, e), p(.125, hi, e), p(.125, hi, .125), p(0, hi, .125)], 1), np.stack([p(0, lo, e), p(.125, lo, e), p(.125, hi, e), p(0, hi, e)], 1)]
    q = np.concatenate(out); return np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])


def pack(land, far, walk, low):
    """땅의 세모를 48 m 칸과 재료로 나눠 적는다"""
    # 차가 다닐 만한 큰길: 너비 4 m 넘는 데를 이어 매끈하게 고른 자리
    room = ndi.distance_transform_edt(np.isfinite(walk)) / S; wide = ndi.gaussian_filter((ndi.distance_transform_edt(~(room > 2.)) / S < 2.4).astype(float), 6) > .5; pile = {}

    def put(kind, t):
        t = settle(street(t)); m = t.mean(1); keep = np.ones(len(t), bool)
        for a, b, c, d in FLOOR: keep &= ~((m[:, 0] > a) & (m[:, 0] < c) & (m[:, 2] > b) & (m[:, 2] < d) & (m[:, 1] < 3))
        keep &= ~built(m[:, 0], m[:, 2])
        t, m = t[keep], m[keep]; kind = np.broadcast_to(kind, len(keep))[keep] if np.ndim(kind) else np.full(len(t), kind); key = np.floor(m[:, [0, 2]] / 48).astype(int)
        for c in np.unique(np.c_[key, kind], axis=0): pile.setdefault(tuple(int(v) for v in c), []).append(t[(key == c[:2]).all(1) & (kind == c[2])])

    for sh, t in land:
        m = t.mean(1); i, j = ((m[:, 2] - Z0) * S).astype(int).clip(0, H - 1), ((m[:, 0] - X0) * S).astype(int).clip(0, W - 1)
        if sh == "Ground.gdshader": n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); on = np.isfinite(walk[i, j]) & (abs(walk[i, j] - m[:, 1]) < .3); put(np.where(on, np.where(wide[i, j] | (m[:, 1] < 6.5), 1, 2), 0), t)
        else: put({"Masonry.gdshader": 3, "TrackBed.gdshader": 5}.get(sh, 4), t)
    w8 = np.fromfile(DUMP / "walk.f32", "<f4").reshape(3960, 4000).astype(float); w8[~np.isfinite(w8)] = np.nan
    put(2, patches(low, w8))
    # 본편이 따로 지은 바닥이 있던 구멍은 둘레의 높이를 이어 흙으로 메운다(1 m 칸)
    g = np.where(low > -90, low, np.nan); b = np.isnan(g) & np.isfinite(walk); g[b] = walk[b] - .12; hole = ndi.binary_dilation(np.isnan(g), np.ones((3, 3)), 2); box_ = np.isfinite(g); box_ = ndi.binary_fill_holes(ndi.binary_closing(np.pad(box_[::4, ::4], 12), np.ones((21, 21))))[12:-12, 12:-12]
    d, ix = ndi.distance_transform_edt(np.isnan(g), return_indices=True); f = f0 = g[tuple(ix)]; soft = ndi.gaussian_filter(f, 5); f = np.where(np.isnan(g), soft + (f - soft) * np.exp(-d / 5), f)[::4, ::4] - .06; hole = ndi.maximum_filter(hole, 5)[::4, ::4] & box_
    i, j = np.nonzero(hole[:-1, :-1] & hole[1:, :-1] & hole[:-1, 1:] & hole[1:, 1:]); x, z = X0 + j * 1., Z0 + i * 1.; q = np.stack([np.stack([x + a, f[i + c, j + a], z + c], -1) for a, c in ((0, 0), (1, 0), (1, 1), (0, 1))], 1); print("메운 구멍", len(i), "m2"); put(0, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    # 담과 땅 사이 틈으로 바다가 비치지 않게 온 땅 밑에 한 겹을 더 깐다(2 m 칸)
    deep = ndi.minimum_filter(np.where(np.isnan(g), f0, g), 13)[::8, ::8] - .35; on = box_[::2, ::2]; i, j = np.nonzero(on[:-1, :-1] & on[1:, :-1] & on[:-1, 1:] & on[1:, 1:]); x, z = X0 + j * 2., Z0 + i * 2.
    q = np.stack([np.stack([x + a * 2, deep[i + c, j + a], z + c * 2], -1) for a, c in ((0, 0), (1, 0), (1, 1), (0, 1))], 1); put(0, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    # 바깥 산과 섬, 동쪽 산자락: 20 m 칸
    g = np.full((190, 240), -99.); x0, z0 = -2200., -1500.
    for r, sh in far:
        if sh in ("Coast.gdshader", "Masonry.gdshader"): raster(g, tris(r), x0, z0, .05)
    i, j = np.mgrid[0:189, 0:239]; i, j = i.ravel(), j.ravel(); y = np.stack([g[i, j], g[i, j + 1], g[i + 1, j + 1], g[i + 1, j]], 1); x, z = x0 + j * 20., z0 + i * 20.
    ok = (y > -90).all(1) & ~((x > -58) & (x + 20 < 422) & (z > -358) & (z + 20 < 55)) & (y.max(1) > -1); x, z, y = x[ok], z[ok], y[ok] - .5
    q = np.stack([np.stack([x, y[:, 0], z], -1), np.stack([x + 20, y[:, 1], z], -1), np.stack([x + 20, y[:, 2], z + 20], -1), np.stack([x, y[:, 3], z + 20], -1)], 1); t = street(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    pile[(0, 0, 100)] = [t]
    return pile, town_trim.steps(pile)


def write(pile):
    blob = b""; notes = []; total = 0
    for (cx, cz, kind), ts in sorted(pile.items()):
        t = np.concatenate(ts); t = t[np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) > 2e-5]
        if not len(t): continue
        u, ix = np.unique((t.reshape(-1, 3) * 500).round().astype(np.int32), axis=0, return_inverse=True); ix = ix.reshape(-1, 3); ix = ix[(ix[:, 0] != ix[:, 1]) & (ix[:, 1] != ix[:, 2]) & (ix[:, 0] != ix[:, 2])]
        notes.append([kind, len(u), ix.size]); blob += (u / 500).astype("<f4").tobytes() + ix.astype("<i4").tobytes(); total += len(ix)
    head = json.dumps(notes).encode(); raw = len(head).to_bytes(4, "little") + head + blob; (ART / "village.bin").write_bytes(len(raw).to_bytes(4, "little") + zlib.compress(raw, 6)); print("땅", total, "세모", len(notes), "칸", (ART / "village.bin").stat().st_size >> 20, "MB")


def feet(w8, houses, road=.125):
    """걷는 높이를 거리 좌표의 12.5 cm 칸으로 옮긴다. 1 cm 정수, 못 걷는 곳은 -32768"""
    x0, z0, w, h = -330., -300., 4000, 3700; x, z = np.meshgrid(x0 + np.arange(w) * road, z0 + np.arange(h) * road); bx, bz = back(x, z); i, j = ((bz + 400) * 8).round().astype(int), ((bx + 60) * 8).round().astype(int)
    ok = (i >= 0) & (j >= 0) & (i < w8.shape[0]) & (j < w8.shape[1]); y = np.where(ok, w8[i.clip(0, w8.shape[0] - 1), j.clip(0, w8.shape[1] - 1)], np.nan) - ORIGIN[1]
    y = settle(np.stack([x, np.nan_to_num(y, nan=-300.), z], -1))[..., 1]; y[(y < -200) | built(x, z)] = np.nan
    for a in houses:      # 덩어리로 세우며 조금 넓어진 집 속은 걷지 못하게
        for b in a["blocks"]:
            cx, cz, an, L, B = b["box"]; r = np.hypot(L, B) / 2 + 1; sl = slice(max(0, int((cz - r - z0) / road)), int((cz + r - z0) / road)), slice(max(0, int((cx - r - x0) / road)), int((cx + r - x0) / road)); dx, dz = x[sl] - cx, z[sl] - cz; u, v = dx * np.cos(an) + dz * np.sin(an), -dx * np.sin(an) + dz * np.cos(an)
            inside = (abs(u) < L / 2 - .1) & (abs(v) < B / 2 - .1) if "line" not in b else contains_xy(Polygon(b["line"]), x[sl], z[sl]); y[sl] = np.where(inside & (y[sl] < b["eave"] - 1.9), np.nan, y[sl])
    grid = np.where(np.isfinite(y), (np.nan_to_num(y) * 100).round(), -32768).astype("<i2"); return grid


def save_walk(grid):
    h, w = grid.shape; raw = np.array([-2640, -2400, w, h], "<i4").tobytes() + grid.tobytes(); (ART / "village_walk.bin").write_bytes(len(raw).to_bytes(4, "little") + zlib.compress(raw, 6))


def routes(grid):
    """걸어 보는 길(shoot.py walk village). 넓은 데로 다니는 가장 짧은 길을 셈해 2 m 마다 점을 둔다"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components, dijkstra
    g = np.where(grid > -32768, grid / 100., np.nan)[::2, ::2]; h, w = g.shape; ix = np.arange(h * w).reshape(h, w); e = [(ix[a][k], ix[b][k]) for a, b in ((np.s_[:, :-1], np.s_[:, 1:]), (np.s_[:-1], np.s_[1:])) for k in [abs(g[a] - g[b]) < .33]]
    i, j = (np.concatenate(v) for v in zip(*e)); drop = np.isfinite(g) & ((ndi.maximum_filter(np.nan_to_num(g, nan=-99), 3) - g > .45) | (g - ndi.minimum_filter(np.nan_to_num(g, nan=99), 3) > .45)); room = ndi.distance_transform_edt(np.isfinite(g) & ~drop).ravel() / 4      # 계단 옆의 낭떠러지에서도 떨어져 걷는다
    m = coo_matrix((1 + 3 / (np.minimum(room[i], room[j]) + .05), (i, j)), (h * w,) * 2).tocsr(); tag = connected_components(m, False)[1]; main_ = np.bincount(tag[np.isfinite(g.ravel())]).argmax(); ok = np.nonzero((tag == main_) & (room > .4))[0]; oy, ox = np.unravel_index(ok, (h, w)); oy, ox = oy / 4 - 300, ox / 4 - 330
    at = lambda x, z: ok[np.argmin(np.hypot(ox - x, oy - z))]; out = {}; print("이어진 길", round(100 * (tag == main_).sum() / np.isfinite(g).sum(), 1), "%")
    for name, stops in ROUTES.items():
        way = []
        for p, q in zip(stops[:-1], stops[1:]):
            a, b = at(*p), at(*q); prev = dijkstra(m, False, a, return_predecessors=True)[1]; one = []
            while b != a: one.append(b); b = prev[b]
            way += [a] + one[::-1]
        y, x = np.unravel_index(way, (h, w)); keep = np.r_[np.arange(0, len(y), 6), len(y) - 1]; out[name] = [[round(float(x[k] / 4 - 330), 2), round(float(y[k] / 4 - 300), 2), round(float(g[y[k], x[k]]), 2)] for k in keep]; print(" ", name, len(y) / 4, "m, 오르는 높이", round(float(np.ptp(g[y, x])), 1))
    return out


def woods(low, walk, houses):
    """비탈의 나무. 길과 집에서 떨어진 가파른 땅에 빽빽하게, 길가에는 덤불을 드문드문. [갈래, x, y, z, 키]"""
    r = np.random.default_rng(12); away = ndi.distance_transform_edt(~np.isfinite(walk)) / S; built = np.zeros((H, W), bool); out = []
    solid = unary_union([Point(b["box"][0], b["box"][1]).buffer(1) if 0 else Polygon([(b["box"][0] + a * np.cos(b["box"][2]) * b["box"][3] / 2 - c * np.sin(b["box"][2]) * b["box"][4] / 2, b["box"][1] + a * np.sin(b["box"][2]) * b["box"][3] / 2 + c * np.cos(b["box"][2]) * b["box"][4] / 2) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for h in houses for b in h["blocks"]] + [SHOPS]).buffer(.8)
    g = np.where(low > -90, low, np.nan); gy, gx = np.gradient(ndi.uniform_filter(np.nan_to_num(g, nan=0.), 9), 1 / S); slope = np.hypot(gx, gy)
    for step, kind in ((3.4, 0), (1.7, 1)):
        x, z = np.meshgrid(np.arange(X0, X0 + W / S, step), np.arange(Z0, 60, step)); x = x + r.uniform(-.48, .48, x.shape) * step; z = z + r.uniform(-.48, .48, z.shape) * step; x, z = x.ravel(), z.ravel(); i, j = ((z - Z0) * S).astype(int).clip(0, H - 1), ((x - X0) * S).astype(int).clip(0, W - 1); y = g[i, j]; q = street(np.stack([x, np.nan_to_num(y), z], -1)); free = np.isfinite(y) & (y > 4.5) & ~contains_xy(solid, q[:, 0], q[:, 2]) & (slope[i, j] < 2.2); d = away[i, j]
        if kind == 0: k = free & (d > 2.4) & (r.random(len(x)) < np.clip((d - 2) / 7, .10, 1) * np.clip(slope[i, j] * 2.5, .25, 1)); size = np.clip(r.normal(5.6, 1.2, len(x)), 3, 9) * np.clip(.5 + d / 14, .6, 1.25); what = r.choice([0, 0, 1, 1, 3], len(x))
        else: k = free & (d > .7) & (d < 9) & (r.random(len(x)) < .22 * np.clip(slope[i, j] * 2.5, .3, 1)); size = r.uniform(.7, 1.6, len(x)); what = np.full(len(x), 2)
        out += [[int(a), round(b, 2), round(c - .1, 2), round(e, 2), round(f, 2)] for a, (b, c, e), f in zip(what[k], q[k].tolist(), size[k].tolist())]
    return out


def main():
    land, low, tall, far = sort_out(); w8 = np.fromfile(DUMP / "walk.f32", "<f4").reshape(3960, 4000).astype(float); w8[~np.isfinite(w8)] = np.nan; walk = w8[::2, ::2]
    houses = homes(low, tall, walk); pile, spots = pack(land, far, walk, low); grid = feet(w8, houses); spots = np.concatenate([spots, town_trim.treads(pile, grid)]); town_trim.shave(pile); town_trim.sweep(pile, grid)
    lots = [Polygon([(ox + u * a - v * b, oz + u * b + v * a) for u, v in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]).buffer(.8) for (ox, oz), (a, b), rects in LOTS.values() for x0, z0, x1, z1 in rects]
    rails, lands = town_ways.lay(pile, grid, houses, raster, unary_union(lots).buffer(-.8))      # 선으로 새로 그은 구간
    seen = town_trim.paint(pile, grid, spots, ART, raster); town_trim.mend(pile, grid, *seen, houses); write(pile); gear = town_trim.gear(*seen, houses, unary_union([SHOPS] + [box(*f) for f in FLOOR] + lots))
    for x, y, z in gear["poles"]: i, j = round((z + 300) * 8), round((x + 330) * 8); grid[i - 1:i + 2, j - 1:j + 2] = -32768      # 전봇대는 비켜 걷는다
    for x, z, r in [(a, b, .25) for a, b, c in town_trim.YARD_TREES]: grid[round((z - r + 300) * 8):round((z + r + 300) * 8) + 1, round((x - r + 330) * 8):round((x + r + 330) * 8) + 1] = -32768
    for a, b, c, d in town_trim.YARD_BLOCKS: grid[round((b + 300) * 8):round((d + 300) * 8) + 1, round((a + 330) * 8):round((c + 330) * 8) + 1] = -32768
    trees = town_ways.tidy(gear, woods(low, walk, houses), rails, lands); save_walk(grid); (ROOT / "game/pixel/village_gear.json").write_text(json.dumps(gear, separators=(",", ":")) + "\n"); trees = trees + [[k % 2, x, 19.9, z, h] for k, (x, z, h) in enumerate(town_trim.YARD_TREES)]
    text = '{"houses":[\n' + ",\n".join(json.dumps(h, ensure_ascii=False, separators=(",", ":")) for h in houses) + '\n],\n"routes":' + json.dumps(routes(grid), separators=(",", ":")) + "}\n"; (ROOT / "game/pixel/village.json").write_text(text); (ART / "village_trees.json").write_text(json.dumps(trees, separators=(",", ":"))); print("집", len(houses), "나무", len(trees), "걷는 칸", (grid > -32768).sum() / 64, "m2")


if __name__ == "__main__": main()
