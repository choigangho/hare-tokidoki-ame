"""마을 뼈대의 마무리(town_bake.py 가 부른다).
paint: 땅 재료의 지도 art/village_map.png(25 cm 칸, 빨강 선 면이 담인 정도·초록 아스팔트·파랑 시멘트·투명도 큰길, 나머지는 풀). 세모의 모양과 상관없이 길 가장자리가 매끈하다.
steps: 낮은 턱과 계단의 세모를 골라 디딤돌 재료(6)로 옮긴다.
gear: 낭떠러지 곁의 난간, 길가의 전봇대와 전선."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, minimum_spanning_tree
from shapely import contains_xy
from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union
from skimage.measure import find_contours

X, Z, W, H = -330., -300., 2000, 1850      # 거리 좌표, 25 cm 칸


def lean(t): n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)


def steps(pile):
    moved = 0; spots = []
    for key in [k for k in pile if k[2] in (2, 3, 4)]:
        t = np.concatenate(pile[key]); n = lean(t); steep = np.nonzero(abs(n[:, 1]) < .4)[0]
        if not len(steep): continue
        q = (t[steep] * 200).round().astype(np.int64); _, v = np.unique(q.reshape(-1, 3), axis=0, return_inverse=True); v = v.reshape(-1, 3); m = len(steep)
        e = np.sort(np.concatenate([v[:, [0, 1]], v[:, [1, 2]], v[:, [2, 0]]]), 1); who = np.tile(np.arange(m), 3); o = np.lexsort((e[:, 1], e[:, 0])); e, who = e[o], who[o]
        same = (e[1:] == e[:-1]).all(1); a, b = who[:-1][same], who[1:][same]; ok = abs((n[steep[a]] * n[steep[b]]).sum(1)) > .9; a, b = a[ok], b[ok]
        tag = connected_components(coo_matrix((np.ones(len(a)), (a, b)), (m, m)), False)[1]; y = t[steep][:, :, 1]; c = tag.max() + 1; lo = np.full(c, 1e9); hi = np.full(c, -1e9); np.minimum.at(lo, tag, y.min(1)); np.maximum.at(hi, tag, y.max(1))
        low = ((hi - lo) < .42)[tag]; pick = np.zeros(len(t), bool); pick[steep[low]] = True
        if not pick.any(): continue
        spots.append(t[pick].mean(1))
        if key[2] == 3:      # 돌로 쌓은 계단은 디디는 면까지
            edge = {tuple(p) for p in (t[pick].reshape(-1, 3) * 200).round().astype(np.int64)}; flat = np.nonzero(abs(n[:, 1]) > .8)[0]; near = [sum(tuple(p) in edge for p in (t[i] * 200).round().astype(np.int64)) > 1 for i in flat]; pick[flat[np.array(near, bool)]] = True
        pile[key] = [t[~pick]]; pile.setdefault((key[0], key[1], 6), []).append(t[pick]); moved += pick.sum()
    print("계단과 턱", moved, "세모"); return np.concatenate(spots)


def shave(pile):
    """담 앞으로 삐져나온 비탈의 세모를 깎는다. 거친 비탈과 곧은 담이 엇갈려 톱니로 보이던 자리다"""
    up = np.full((H, W), -99.); down = np.full((H, W), 99.)
    for (_, _, k), ts in pile.items():
        if k not in (3, 4): continue
        t = np.concatenate(ts); t = t[abs(lean(t)[:, 1]) < .2]; n = np.ceil(np.linalg.norm(t[:, [1, 2, 0]] - t, axis=2).max(1) / .2).astype(int).clip(1, 60)
        for m in np.unique(n):
            u, v = np.meshgrid(np.linspace(0, 1, m + 1), np.linspace(0, 1, m + 1)); o = u + v <= 1.001; u, v = u[o], v[o]; q = t[n == m]; p = (q[:, None, 0] * (1 - u - v)[None, :, None] + q[:, None, 1] * u[None, :, None] + q[:, None, 2] * v[None, :, None]).reshape(-1, 3); i, j = ((p[:, 2] - Z) * 4).astype(int), ((p[:, 0] - X) * 4).astype(int); ok = (i >= 0) & (j >= 0) & (i < H) & (j < W); np.maximum.at(up, (i[ok], j[ok]), p[ok, 1]); np.minimum.at(down, (i[ok], j[ok]), p[ok, 1])
    tall = up - down > 1.2; up = np.where(tall, up, -99); down = np.where(tall, down, 99); up = ndi.maximum_filter(up, 7); down = ndi.minimum_filter(down, 7); cut = 0
    for key in [k for k in pile if k[2] == 0]:
        t = np.concatenate(pile[key]); m = t.mean(1); i, j = ((m[:, 2] - Z) * 4).astype(int).clip(0, H - 1), ((m[:, 0] - X) * 4).astype(int).clip(0, W - 1); bad = (abs(lean(t)[:, 1]) < .72) & (m[:, 1] < up[i, j] - .1) & (m[:, 1] > down[i, j] + .15) & (np.ptp(t[:, :, 1], 1) > .5); pile[key] = [t[~bad]]; cut += bad.sum()
    print("깎은 비탈", cut, "세모")


def sweep(pile, grid):
    """걷는 바닥 위로 비죽 솟은 땅 조각을 걷어 낸다"""
    g = np.where(grid > -32768, grid / 100., np.nan)[::2, ::2]; inner = ndi.binary_erosion(np.isfinite(g), np.ones((3, 3))); up = ndi.maximum_filter(np.nan_to_num(g, nan=-99), 3); cut = 0
    for key in [k for k in pile if k[2] < 3]:
        t = np.concatenate(pile[key]); m = t.mean(1); i, j = ((m[:, 2] - Z) * 4).round().astype(int).clip(0, H - 1), ((m[:, 0] - X) * 4).round().astype(int).clip(0, W - 1); bad = inner[i, j] & (t[:, :, 1].max(1) > up[i, j] + .10) & (m[:, 1] < up[i, j] + 1.6) & (np.linalg.norm(t[:, 0] - t[:, 1], axis=1) < 2.5); pile[key] = [t[~bad]]; cut += bad.sum()
    print("걷어 낸 조각", cut)


def paint(pile, grid, spots, art, raster):
    """재료의 지도와, 맨 위 땅의 높이를 돌려준다"""
    top = np.full((7, H, W), -99.)
    for (_, _, k), ts in pile.items():
        if k == 100: continue
        t = np.concatenate(ts); t = t[abs(lean(t)[:, 1]) > .5]
        if len(t): raster(top[k], t, X, Z, 4)
    rank = top + np.array([0, .10, .10, 0, 0, 0, 0])[:, None, None]; kind = rank.argmax(0); high = top.max(0); none = (high < -90) | (kind > 2)
    g = np.where(grid > -32768, grid / 100., np.nan)[::2, ::2]; room = ndi.distance_transform_edt(np.isfinite(g)) / 4; wide = ndi.gaussian_filter((ndi.distance_transform_edt(~(room > 2.2)) / 4 < 2.4).astype(float), 6)
    near = np.zeros((H, W), bool); i, j = ((spots[:, 2] - Z) * 4).astype(int), ((spots[:, 0] - X) * 4).astype(int); ok = (i >= 0) & (j >= 0) & (i < H) & (j < W); near[i[ok], j[ok]] = True
    many = ndi.uniform_filter(near.astype(float), 9) > .16; near = ndi.binary_dilation(near & many & ~(high < 3), np.ones((3, 3)), 2)      # 턱이 여럿 모인 데만 계단으로 본다
    kind[(kind == 2) & (wide > .5) & ~near] = 1; kind[near & np.isfinite(g)] = 2; none = (none & ~near) | (kind > 2)
    ix = ndi.distance_transform_edt(none, return_distances=False, return_indices=True); kind = kind[tuple(ix)]
    disk = np.hypot(*np.mgrid[-5:6, -5:6]) < 5.2; tar = ndi.binary_opening(kind == 1, disk); tag, n = ndi.label(tar); tar &= np.bincount(tag.ravel())[tag] > 1100      # 톱니와 손바닥만 한 아스팔트를 걷는다
    lane = ndi.binary_dilation(np.isfinite(g), np.ones((3, 3))); kind[(kind == 1) & ~tar] = 0; kind[(kind == 0) & lane & ~tar & (ndi.distance_transform_edt(~np.isfinite(g)) > 1.5)] = 2; kind = np.where(ndi.binary_closing(kind == 2, disk[2:9, 2:9]) & (kind == 0) & lane, 2, kind)
    small = kind.copy()      # 부스러기를 지운다
    for k in (0, 1, 2):
        tag, n = ndi.label(small == k); area = np.bincount(tag.ravel()); kind[(area[tag] < 90) & (tag > 0)] = 9
    ix = ndi.distance_transform_edt(kind == 9, return_distances=False, return_indices=True); kind = kind[tuple(ix)]
    away = ndi.binary_dilation(kind == 1, np.ones((3, 3)), 1)      # 큰길 속의 섬을 메운다
    for k in (0, 2):
        tag, n = ndi.label(kind == k); area = np.bincount(tag.ravel()); rim = ndi.binary_dilation(kind == 2 - k, np.ones((3, 3))); touch = np.bincount(tag.ravel(), rim.ravel()); low = np.bincount(tag.ravel(), np.nan_to_num(high).ravel()) / np.maximum(area, 1); isle = (area < 1800) & (touch == 0) & (low < 6.5); isle[0] = False; kind[isle[tag] & ~near] = 1
    # 선 면이 담인지 언덕인지: 곧추선 면과 비스듬한 면의 넓이를 견준다
    cliff = np.zeros((2, H, W))
    for (_, _, k), ts in pile.items():
        if k: continue
        t = np.concatenate(ts); a = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1); m = t.mean(1); q = abs(lean(t)[:, 1]); i, j = ((m[:, 2] - Z) * 4).astype(int), ((m[:, 0] - X) * 4).astype(int); ok = (i >= 0) & (j >= 0) & (i < H) & (j < W) & (q < .6)
        np.add.at(cliff, ((q[ok] > .13).astype(int), i[ok], j[ok]), a[ok])
    up, slant = (ndi.gaussian_filter(c, 7.) for c in cliff); stone = np.where(up + slant > 1e-5, up / (up + slant + 1e-9), .5)
    w = np.stack([stone] + [ndi.gaussian_filter((kind == k).astype(float), 2.) for k in (1, 2)] + [wide.clip(0, 1)], -1); Image.fromarray((w * 255).round().astype(np.uint8), "RGBA").save(art / "village_map.png"); print("재료 지도", W, H)
    return high, kind, wide, g


def shape(b): cx, cz, a, L, B = b["box"]; u, v = np.array([np.cos(a), np.sin(a)]) * L / 2, np.array([-np.sin(a), np.cos(a)]) * B / 2; m = np.array([cx, cz]); return Polygon(b["line"]) if "line" in b else Polygon([m - u - v, m + u - v, m + u + v, m - u + v])


def mend(pile, grid, high, kind, wide, g, houses):
    """큰길 바닥에 뚫린 웅덩이를 둘레 높이로 메운다. 걷는 자리도 함께 잇는다"""
    solid = unary_union([shape(b) for h in houses for b in h["blocks"]]).buffer(.3); hole = ~np.isfinite(g) & (kind == 1); tag, n = ndi.label(hole); done = 0
    for k, sl in enumerate(ndi.find_objects(tag), 1):
        sl = tuple(slice(max(0, a.start - 3), a.stop + 3) for a in sl); m = tag[sl] == k; area = m.sum()
        if area < 4 or area > 4000: continue
        rim = ndi.binary_dilation(m, np.ones((3, 3)), 2) & np.isfinite(g[sl])
        if rim.sum() < .5 * (ndi.binary_dilation(m, np.ones((3, 3)), 2) & ~m).sum(): continue
        y = g[sl][rim]
        if np.percentile(y, 95) - np.percentile(y, 5) > .6: continue
        f = np.where(rim, g[sl], np.nan); ix = ndi.distance_transform_edt(~rim, return_distances=False, return_indices=True); f = ndi.gaussian_filter(np.where(rim, g[sl], np.median(y) * .5 + f[tuple(ix)] * .5), 1.5); i, j = np.nonzero(ndi.binary_dilation(m, np.ones((3, 3)))[:-1, :-1]); x, z = X + (j + sl[1].start) / 4, Z + (i + sl[0].start) / 4
        if high[sl][m].max() > np.median(y) + .5: continue      # 무언가 서 있는 자리
        free = ~contains_xy(solid, x + .12, z + .12); i, j, x, z = i[free], j[free], x[free], z[free]
        if not len(i): continue
        q = np.stack([np.stack([x + a * .25, f[i + c, j + a] + .01, z + c * .25], -1) for a, c in ((0, 0), (1, 0), (1, 1), (0, 1))], 1); pile.setdefault((int(x.mean() // 48), int(z.mean() // 48), 1), []).append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])); done += len(i)
        for a in (0, 1):
            for b in (0, 1): r, c = (i + sl[0].start) * 2 + a, (j + sl[1].start) * 2 + b; ok = grid[r, c] == -32768; grid[r[ok], c[ok]] = (f[i, j][ok] * 100).round().astype(int)
        g[sl][m] = f[m]
    # 큰길 속의 좁고 꺼진 자리(본편이 따로 덮어 두던 곳)는 둘레 높이로 고른다
    f = g.copy(); lack = ~np.isfinite(f); ix = ndi.distance_transform_edt(lack, return_distances=False, return_indices=True); f = f[tuple(ix)]; disk = np.hypot(*np.mgrid[-14:15, -14:15]) < 14.3; road = (kind == 1) & (wide > .6) & np.isfinite(g) & (g < 3)
    up = ndi.gaussian_filter(ndi.grey_closing(np.where(f < 4, f, 4), footprint=disk), 2.5); raise_ = road & (up - g > .06) & (up - g < .9); raise_ = ndi.binary_opening(raise_, np.ones((3, 3))); i, j = np.nonzero(raise_[:-1, :-1]); y = np.maximum(up, f) + .012; x, z = X + j / 4, Z + i / 4; free = ~contains_xy(solid, x + .12, z + .12); i, j, x, z = i[free], j[free], x[free], z[free]
    q = np.stack([np.stack([x + a * .25, y[i + c, j + a], z + c * .25], -1) for a, c in ((0, 0), (1, 0), (1, 1), (0, 1))], 1); cell = np.c_[x // 48, z // 48].astype(int)
    for c in np.unique(cell, axis=0): t = q[(cell == c).all(1)]; pile.setdefault((int(c[0]), int(c[1]), 1), []).append(np.concatenate([t[:, [0, 1, 2]], t[:, [0, 2, 3]]]))
    for a in (0, 1):
        for b in (0, 1): grid[i * 2 + a, j * 2 + b] = (y[i, j] * 100).round().astype(int)
    g[i, j] = y[i, j]; print("메운 웅덩이", done / 16, "고른 바닥", len(i) / 16, "m2")


def gear(high, kind, wide, g, houses, keep_out):
    solid = unary_union([shape(b) for h in houses for b in h["blocks"]] + [keep_out]); at = lambda a, p: a[((p[:, 1] - Z) * 4).round().astype(int).clip(0, H - 1), ((p[:, 0] - X) * 4).round().astype(int).clip(0, W - 1)]
    deep = np.where(np.isfinite(g), g, np.where(high > -90, high, np.nan)); f = np.nan_to_num(g, nan=99); fall = np.isfinite(g) & (g - ndi.minimum_filter(f, 3) > .45); ok = np.isfinite(g) & ~fall; tag, n = ndi.label(ok); area = np.bincount(tag.ravel()); ok &= area[tag] > 160
    gy, gx = np.gradient(ndi.gaussian_filter(ok.astype(float), 1.5)); rails = []; near = solid.buffer(.35)
    for c in find_contours(np.pad(ok, 1).astype(float), .5):
        if len(c) < 12: continue
        p = np.c_[X + (c[:, 1] - 1) / 4, Z + (c[:, 0] - 1) / 4]; n = np.c_[at(gx, p), at(gy, p)]; n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9; y = np.nanmax(np.stack([at(g, p + n * d) for d in (.2, .4)]), 0) if len(p) else 0; out = np.nanmin(np.stack([np.nan_to_num(at(deep, p - n * d), nan=99) for d in (.55, .85)]), 0)
        on = np.isfinite(y) & (y - out > .95) & (out > -1.2) & ~contains_xy(near, p[:, 0], p[:, 1]); on = ndi.binary_opening(ndi.binary_closing(on, np.ones(7)), np.ones(9)) & np.isfinite(y); cut = np.nonzero(np.diff(np.r_[0, on.astype(int), 0]))[0].reshape(-1, 2)
        for a, b in cut:
            if b - a < 12: continue
            q = np.c_[p[a:b] + n[a:b] * .10, ndi.uniform_filter1d(y[a:b], 5, mode="nearest")]; q[:, :2] = ndi.uniform_filter1d(q[:, :2], 7, axis=0, mode="nearest"); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q[:, :2], axis=0).T))]
            if s[-1] < 2.4: continue
            line = np.interp(np.linspace(0, s[-1], max(2, round(s[-1] / 1.5) + 1)), s, np.arange(len(s))); line = np.stack([np.interp(line, np.arange(len(s)), q[:, k]) for k in (0, 1, 2)], 1)
            if abs(np.diff(line[:, 2])).max() < 1.3: rails.append([[round(float(v), 2) for v in (r[0], r[2], r[1])] for r in line])
    # 전봇대: 큰길 가장자리부터, 그다음 골목
    room = ndi.distance_transform_edt(np.isfinite(g)) / 4; poles = []; close = solid.buffer(.45); flat = ndi.maximum_filter(np.nan_to_num(g, nan=-99), 5) - ndi.minimum_filter(np.nan_to_num(g, nan=99), 5) < .5
    for mask, gap in (((room > .45) & (wide > .5) & (kind == 1), 27.), ((room > .32) & (wide < .4) & np.isfinite(g), 23.)):
        for c in sorted(find_contours(np.pad(mask, 1).astype(float), .5), key=len, reverse=True):
            if len(c) < 60: continue
            for k in range(0, len(c), 8):
                p = np.array([X + (c[k, 1] - 1) / 4, Z + (c[k, 0] - 1) / 4]); i, j = int(round((p[1] - Z) * 4)), int(round((p[0] - X) * 4))
                if not (0 <= i < H and 0 <= j < W) or not np.isfinite(g[i, j]) or not flat[i, j] or contains_xy(close, *p) or p[1] < -262: continue
                if g[i, j] < .6 and p[1] > 20: continue
                if poles and min(np.hypot(q[0] - p[0], q[2] - p[1]) for q in poles) < gap: continue
                poles.append([round(float(p[0]), 2), round(float(g[i, j]), 2), round(float(p[1]), 2)])
    q = np.array(poles); d = np.hypot(q[:, None, 0] - q[None, :, 0], q[:, None, 2] - q[None, :, 2]); tallest = [(shape(b), b["ridge"]) for h in houses for b in h["blocks"]]; d[(d > 48) | (abs(q[:, None, 1] - q[None, :, 1]) > 9)] = 0
    for i, j in zip(*np.nonzero(np.triu(d))):
        line = LineString([q[i, ::2], q[j, ::2]]); y = min(q[i, 1], q[j, 1]) + 7.2
        if any(r > y and s.intersects(line) for s, r in tallest): d[i, j] = d[j, i] = 0
    tree = minimum_spanning_tree(d).tocoo(); wires = [[int(a), int(b)] for a, b in zip(tree.row, tree.col)]; print("난간", len(rails), "줄", round(sum(len(r) - 1 for r in rails) * 1.5), "m, 전봇대", len(poles), "전선", len(wires)); return {"rails": rails, "poles": poles, "wires": wires}
