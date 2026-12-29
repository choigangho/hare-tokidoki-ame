"""길을 선으로 새로 긋는 구간(town_bake.py 가 부른다). 본편의 잘게 쪼개진 땅을 걷어 내고 규칙대로 다시 세운다.
차례: 길(선, 폭, 높이) → 계단 → 땅 → 돌담 → 난간. 앞의 것이 바뀌면 뒤의 것은 저절로 따라온다.
길을 고치려면 WAYS 의 점만 옮기고 다시 굽는다. 새 구간은 ZONES 에 테두리를 더하고 그 안의 길을 적는다. 좌표는 도트 거리의 것이다."""
import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import Delaunay
from shapely import contains_xy, get_parts, constrained_delaunay_triangles
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

# 새로 짓는 구간의 테두리. 테두리 밖은 본편에서 옮긴 땅 그대로이고, 땅 높이는 테두리에서 서로 맞는다
ZONES = {"큰 계단에서 학교": [(-52., -104.6), (-44.4, -101.6), (-19.3, -101.2), (-19.9, -95.), (-21., -90.), (-17., -83.), (-12.6, -78.), (-12.6, -71.6), (-14.4, -69.6), (-15.6, -68.9), (-15., -63.0), (-17.0, -61.9), (-25.4, -64.9), (-29.2, -66.6), (-30.3, -70.6), (-34., -70.0), (-43.5, -68.3), (-52., -67.3)]}
# 길: 폭과, 지나는 점(x, z, 높이, 다음 점까지의 갈래). s 는 시멘트 계단, o 는 닳은 돌계단, r 은 비탈이나 평평한 바닥
WAYS = {
    "큰 계단": (4.2, [(-16.1, -65.3, 8.10, "s"), (-21.0, -67.5, 10.62, "r"), (-23.9, -70.3, 11.10, "o"), (-26.0, -74.0, 13.23, "r"), (-26.5, -76.2, 13.23, "o"), (-26.7, -79.2, 14.93, "r"), (-26.7, -80.7, 14.93, "s"), (-26.5, -84.6, 16.05, "r"), (-26.4, -86.2, 16.17, "s"), (-26.0, -89.2, 17.60, "r"), (-25.8, -90.6, 17.60, "s"), (-25.5, -93.3, 19.20, "r"), (-24.6, -95.6, 19.20, "r"), (-21.9, -98.0, 19.50, "r"), (-21.3, -101.3, 19.66, "r")]),
    "학교 아래 찻길": (2.7, [(-32.0, -70.2, 9.86, "r"), (-32.2, -75.0, 10.56, "r"), (-32.3, -83.5, 13.35, "r"), (-32.3, -88.0, 14.00, "r"), (-32.3, -94.0, 14.42, "r"), (-33.4, -96.6, 14.72, "r"), (-36.6, -97.6, 15.30, "r"), (-46.0, -99.7, 17.20, "r"), (-52.1, -102.0, 18.35, "r")]),
    "서쪽 가는 길": (3.0, [(-33.0, -71.4, 10.20, "r"), (-36.0, -71.2, 11.05, "r"), (-43.0, -70.3, 12.17, "r"), (-52.1, -69.4, 14.38, "r")]),
}
# 넓은 바닥: 테두리의 점마다 높이
FLATS = {"계단 옆 빈터": [(-24.6, -77.6, 13.23), (-20.0, -77.6, 12.95), (-12.5, -75.4, 12.70), (-12.5, -71.3, 12.66), (-19.6, -72.9, 12.80), (-23.4, -72.6, 13.10)]}
PAVE = [[(-14.5, -61.), (-17.3, -61.), (-26., -64.), (-32., -67.), (-31., -71.5), (-26., -70.), (-15.5, -69.)]]      # 풀 대신 시멘트를 까는 자리
MIDDLE = [("큰 계단", -80.7, -89.2)]      # 가운데 손잡이를 세우는 계단(길, z 의 두 끝)
FORMED = [[(-53., -106.), (-53., -101.), (-42., -97.4), (-33., -95.2), (-30.6, -95.2), (-30.6, -98.), (-34., -103.)]]      # 돌담 대신 시멘트 옹벽을 세우는 자리
PADS = {"B2379.1": 14.93}      # 집터의 높이. 없으면 그 집의 문 앞 높이
RISE = .18; CHEEK = .22      # 한 단의 높이, 계단 옆막이의 너비
S = 4      # 땅 높이를 셈하는 칸(m 당)


def quad(a, b, c, d): return [[a, b, c], [a, c, d]]


class Way:
    """길 하나. 자리표(station)마다 가운데, 왼쪽 방향, 높이"""
    def __init__(self, wide, pins):
        self.half = wide / 2; p = np.array([q[:2] for q in pins]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; t = np.arange(0, s[-1], .1); line = np.stack([np.interp(t, s, p[:, k]) for k in (0, 1)], 1)
        pad = 25; a, b = line[0] - line[1], line[-1] - line[-2]; more = np.r_[[line[0] + a * k for k in range(pad, 0, -1)], line, [line[-1] + b * k for k in range(1, pad + 1)]]; line = ndi.gaussian_filter1d(more, 8, axis=0)[pad:-pad]; self.t = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]; self.line = line
        near = [self.t[np.hypot(*(line - q).T).argmin()] for q in p]; near[0], near[-1] = 0., self.t[-1]; ys = [q[2] for q in pins]; self.runs = [(near[k], near[k + 1], ys[k], ys[k + 1], pins[k][3]) for k in range(len(pins) - 1)]
        slope = np.interp(self.t, near, ys); flat = ndi.gaussian_filter1d(slope, 6, mode="nearest"); stair = np.zeros(len(self.t), bool)
        for a, b, _, _, k in self.runs: stair |= (k != "r") & (self.t > a - 1.2) & (self.t < b + 1.2)
        self.smooth = np.where(ndi.uniform_filter1d(stair.astype(float), 9) > .01, slope, flat); d = np.gradient(line, axis=0); d /= np.hypot(*d.T)[:, None]; self.side = np.c_[-d[:, 1], d[:, 0]]

    def at(self, t, off=0.):
        t = np.atleast_1d(t); c = np.stack([np.interp(t, self.t, self.line[:, k]) for k in (0, 1)], 1); n = np.stack([np.interp(t, self.t, self.side[:, k]) for k in (0, 1)], 1); return c + n * off

    def y(self, t): return np.interp(t, self.t, self.smooth)

    def treads(self):
        """[(시작, 끝, 높이, 앞 단의 높이)]"""
        out = []
        for a, b, lo, hi, k in self.runs:
            if k == "r": continue
            n = max(1, round(abs(hi - lo) / RISE)); e = np.linspace(a, b, n + 1); y = np.linspace(lo, hi, n + 1)
            if k == "o": r = np.random.default_rng(int(a * 10)); e[1:-1] += r.uniform(-.09, .09, n - 1) * (b - a) / n; y[1:-1] += r.uniform(-.012, .012, n - 1)      # 손으로 놓은 돌은 조금씩 다르다
            out += [(e[i], e[i + 1], y[i + 1], y[i], k) for i in range(n)]
        return out

    def stairs(self, t): return np.any([(t > a - .01) & (t < b + .01) for a, b, _, _, k in self.runs if k != "r"] or [np.zeros(np.shape(t), bool)], 0)

    def shape(self, off=0.):
        t = np.arange(0, self.t[-1] + .2, .25).clip(0, self.t[-1]); return Polygon(np.r_[self.at(t, self.half + off), self.at(t, -self.half - off)[::-1]]).buffer(0)

    def find(self, x, z):
        """점마다 길 위의 자리와 높이. 계단이면 그 단의 높이"""
        from scipy.spatial import cKDTree
        t = self.t[cKDTree(self.line).query(np.c_[x, z])[1]]; y = self.y(t)
        for a, b, hi, _, _ in self.treads(): y = np.where((t >= a) & (t < b), hi, y)
        return y


def plane(ring):
    p = np.array(ring); m = np.linalg.lstsq(np.c_[p[:, 0], p[:, 1], np.ones(len(p))], p[:, 2], rcond=None)[0]; return lambda x, z: m[0] * np.asarray(x) + m[1] * np.asarray(z) + m[2]


def cut(pile, zone):
    """구간 안의 본편 땅을 걷어 낸다. 테두리에 걸친 세모는 잘라서 바깥만 남긴다"""
    gone = 0; x0, z0, x1, z1 = zone.bounds
    for key in [k for k in pile if k[2] < 7]:
        t = np.concatenate(pile[key]); lo, hi = t.min(1), t.max(1); near = np.nonzero((lo[:, 0] < x1) & (hi[:, 0] > x0) & (lo[:, 2] < z1) & (hi[:, 2] > z0))[0]
        if not len(near): continue
        q = t[near]; on = contains_xy(zone, q[..., 0], q[..., 2]); allin = on.all(1); part = on.any(1) & ~allin; drop = np.zeros(len(t), bool); drop[near[on.any(1)]] = True; more = []
        for tri in q[part]:
            n = np.cross(tri[1] - tri[0], tri[2] - tri[0])
            if abs(n[1]) < 1e-3 * np.linalg.norm(n) + 1e-9:      # 곧추선 면은 가운데로 가린다
                if not contains_xy(zone, *tri.mean(0)[[0, 2]]): more.append(tri)
                continue
            rest = Polygon(tri[:, [0, 2]]).difference(zone)
            for part_ in get_parts(rest):
                if part_.geom_type != "Polygon" or part_.area < 1e-4: continue
                for s in get_parts(constrained_delaunay_triangles(part_)):
                    p = np.array(s.exterior.coords)[:3]; y = tri[0, 1] - (n[0] * (p[:, 0] - tri[0, 0]) + n[2] * (p[:, 1] - tri[0, 2])) / n[1]; more.append(np.c_[p[:, 0], y, p[:, 1]])
        gone += drop.sum(); pile[key] = [t[~drop]] + ([np.array(more)] if more else [])
    return gone


def relax(free, h, rounds=2600):
    """정해진 칸 사이를 매끈하게 잇는다"""
    ix = ndi.distance_transform_edt(free, return_distances=False, return_indices=True); h = h[tuple(ix)]; kernel = np.array([[0, 1, 0], [1, 0, 1], [0, 1, 0]]) / 4.
    for _ in range(rounds): h = np.where(free, ndi.convolve(h, kernel, mode="nearest"), h)
    return h


def lay(pile, grid, houses, raster, keep_out):
    """구간마다 땅을 걷고 다시 세운다. 난간 줄과, 새 땅의 높이를 돌려준다"""
    rails = []; lands = []
    for name, ring in ZONES.items():
        zone = Polygon(ring).buffer(0).difference(keep_out); ways = {k: Way(*v) for k, v in WAYS.items() if zone.intersects(LineString([p[:2] for p in v[1]]))}; flats = {k: (Polygon([p[:2] for p in v]), plane(v)) for k, v in FLATS.items() if Polygon([p[:2] for p in v]).intersects(zone)}
        x0, z0, x1, z1 = zone.bounds; x0, z0 = np.floor(x0) - 2, np.floor(z0) - 2; w, h = int((x1 + 2 - x0) * S), int((z1 + 2 - z0) * S); gx, gz = np.meshgrid(x0 + (np.arange(w)) / S, z0 + (np.arange(h)) / S); old = np.full((h, w), -99.)
        for (_, _, k), ts in pile.items():
            if k < 7: raster(old, np.concatenate(ts), x0, z0, S)
        gone = cut(pile, zone); inside = contains_xy(zone, gx, gz); paved = [(k, v.shape(), v.find) for k, v in ways.items()] + [(k, p, f) for k, (p, f) in flats.items()]
        for i in range(len(paved)): paved[i] = (paved[i][0], paved[i][1].intersection(zone).difference(unary_union([p for _, p, _ in paved[:i]] or [Point(0, 0)])), paved[i][2])
        road = unary_union([p for _, p, _ in paved]); base = np.full((h, w), np.nan); onroad = np.zeros((h, w), bool)
        for _, p, f in paved: m = contains_xy(p, gx, gz); onroad |= m; base[m] = f(gx[m], gz[m])
        roads = base.copy(); fixed = np.where(~inside & (old > -90), old, np.nan)
        for a in houses:
            for b in a["blocks"]:
                cx, cz, an, L, B = b["box"]; u, v = np.array([np.cos(an), np.sin(an)]) * L / 2, np.array([-np.sin(an), np.cos(an)]) * B / 2; c = np.array([cx, cz]); foot = Polygon(b["line"]) if "line" in b else Polygon([c - u - v, c + u - v, c + u + v, c - u + v])
                if not foot.intersects(zone): continue
                m = contains_xy(foot.buffer(.7), gx, gz) & inside & ~onroad; fixed[m] = PADS.get(a["id"], a["floor"]) - .05
        first = relax(np.isnan(fixed), fixed); rim = ndi.binary_dilation(~onroad, np.ones((3, 3))) & onroad; step = np.zeros((h, w), bool)
        for v in ways.values():
            for a, b, *_ in v.treads(): p = v.at((a + b) / 2)[0]; step |= np.hypot(gx - p[0], gz - p[1]) < v.half + .3
        rim &= ~step; level = np.where(rim & (abs(roads - first) < .75), roads, fixed); soil = relax(np.isnan(level), level); soil = np.where(onroad, np.nan, soil)
        ix = ndi.distance_transform_edt(np.isnan(soil), return_distances=False, return_indices=True); soil = soil[tuple(ix)]; put = lambda k, tris: pile.setdefault((int(np.floor(np.mean([x0, x1]) / 48)), int(np.floor(np.mean([z0, z1]) / 48)), k), []).append(np.array(tris, float)) if len(tris) else None
        soil_at = lambda p: ndi.map_coordinates(soil, [(p[:, 1] - z0) * S, (p[:, 0] - x0) * S], order=1, mode="nearest")

        def beyond(p):
            """길 밖의 높이와, 그곳이 또 다른 길바닥인지"""
            y = soil_at(p); on = np.zeros(len(p), bool)
            for _, q, f in paved: m = contains_xy(q, p[:, 0], p[:, 1]); y[m] = np.atleast_1d(f(p[m, 0], p[m, 1])); on |= m
            out = ~contains_xy(zone, p[:, 0], p[:, 1]); i, j = ((p[:, 1] - z0) * S).round().astype(int).clip(0, h - 1), ((p[:, 0] - x0) * S).round().astype(int).clip(0, w - 1); y[out & (old[i, j] > -90)] = old[i, j][out & (old[i, j] > -90)]; g = grid[((p[:, 1] + 300) * 8).round().astype(int), ((p[:, 0] + 330) * 8).round().astype(int)]; return y, on | (out & (g > -32768))
        # 길바닥과 계단
        edges = []
        for k, way in ways.items():
            top = []; steps = way.treads(); lone = lambda p: contains_xy(zone, p[0], p[1])
            v3 = lambda p, y: (p[0], y, p[1])
            for a, b, hi, lo, kind in steps:
                l0, r0, l1, r1 = (way.at(t, o)[0] for t, o in ((a, way.half), (a, -way.half), (b, way.half), (b, -way.half))); put(101 if kind == "o" else 2, quad(v3(l0, hi), v3(r0, hi), v3(r1, hi), v3(l1, hi))); put(101 if kind == "o" else 6, quad(v3(l0, lo - .02), v3(r0, lo - .02), v3(r0, hi), v3(l0, hi)))
            for a, b, _, _, kind in way.runs:
                if kind != "r": continue
                e = np.linspace(a, b, max(2, int((b - a) / .4) + 1)); l, r, y = way.at(e, way.half), way.at(e, -way.half), way.y(e)
                for i in range(len(e) - 1):
                    if lone(way.at((e[i] + e[i + 1]) / 2)[0]): top += quad(v3(l[i], y[i]), v3(r[i], y[i]), v3(r[i + 1], y[i + 1]), v3(l[i + 1], y[i + 1]))
            put(2, top); n = max(2, int(way.t[-1] / .4) + 1); e = np.linspace(0, way.t[-1], n)
            for sgn in (1, -1): p = way.at(e, sgn * way.half); out = way.at(e, sgn * (way.half + .30)) - p; edges.append((p, way.y(e), out / .30, way.stairs(e), k))
        for k, (poly, f) in flats.items():
            put(2, [[(x, float(f(x, z)), z) for x, z in np.array(s.exterior.coords)[:3]] for part in get_parts(poly.intersection(zone)) for s in get_parts(constrained_delaunay_triangles(part))])
            c = np.array(poly.exterior.coords); c = c if poly.exterior.is_ccw else c[::-1]
            for a, b in zip(c[:-1], c[1:]): n = max(2, int(np.hypot(*(b - a)) / .4) + 1); p = a + (b - a) * np.linspace(0, 1, n)[:, None]; d = (b - a) / np.hypot(*(b - a)); edges.append((p, f(p[:, 0], p[:, 1]), np.tile([d[1], -d[0]], (n, 1)), np.zeros(n, bool), k))
        # 가장자리: 옆 땅이 높으면 돌담, 낮으면 아래로 내린 돌담과 난간
        stone, cap = [], []; rim_pts, rim_y = [], []
        for p, y, out, stair, who in edges:
            q = p + out * .30; other, on = beyond(q); live = contains_xy(zone.buffer(.05), p[:, 0], p[:, 1]); own = np.array([any(k != who and contains_xy(s.buffer(-.02), *a) for k, s, _ in paved) for a in p]); live &= ~own; soft = np.where(on, other, ndi.gaussian_filter1d(other, 1.6, mode="nearest")); meet = abs(soft - y) < .75; soft = np.where(~on & meet & (abs(soft - y) < .4) & ~stair, y, soft); rim_pts.append(p[live & ~on]); rim_y.append(soft[live & ~on]); drop = y - soft; rail = live & (drop > .85)
            v3 = lambda a, b: (a[0], b, a[1])
            for i in range(len(p) - 1):
                if not (live[i] and live[i + 1]): continue
                j = i + 1; a, b = p[i], p[j]
                if max(soft[i] - y[i], soft[j] - y[j]) > .05:      # 옆이 높다
                    u, v = max(soft[i], y[i]), max(soft[j], y[j]); stone += quad(v3(a, y[i] - .25), v3(b, y[j] - .25), v3(b, v), v3(a, u))
                    if min(soft[i] - y[i], soft[j] - y[j]) > .45 and not (on[i] or on[j]):      # 담 위의 갓돌
                        ia, ib, oa, ob = a - out[i] * .05, b - out[j] * .05, a + out[i] * .30, b + out[j] * .30; cap += quad(v3(ia, u + .08), v3(ib, v + .08), v3(ob, v + .08), v3(oa, u + .08)) + quad(v3(ia, u - .06), v3(ib, v - .06), v3(ib, v + .08), v3(ia, u + .08)) + quad(v3(oa, u - .06), v3(ob, v - .06), v3(ob, v + .08), v3(oa, u + .08))
                if max(drop[i], drop[j]) > .05: stone += quad(v3(a, min(soft[i], y[i]) - .35), v3(b, min(soft[j], y[j]) - .35), v3(b, y[j]), v3(a, y[i]))
                through = (on[i] and abs(drop[i]) < .45) or (on[j] and abs(drop[j]) < .45)
                if not through and (stair[i] or stair[j] or max(drop[i], drop[j]) > .5):      # 계단 옆막이와 길가의 턱
                    lift = [.24 if stair[k] else .16 for k in (i, j)]; ia, ib = a - out[i] * CHEEK, b - out[j] * CHEEK; ya, yb = y[i] + lift[0], y[j] + lift[1]
                    cap += quad(v3(a, ya), v3(b, yb), v3(ib, yb), v3(ia, ya)) + quad(v3(ia, y[i] - .3), v3(ib, y[j] - .3), v3(ib, yb), v3(ia, ya)) + quad(v3(a, y[i] - .3), v3(b, y[j] - .3), v3(b, yb), v3(a, ya))
                    for k, e in ((i, -1), (j, 1)):
                        far = k + e; end = far < 0 or far >= len(p) or not live[far] or (on[far] and abs(drop[far]) < .45)
                        if end: f = [v3(p[k], y[k] - .3), v3(p[k] - out[k] * CHEEK, y[k] - .3), v3(p[k] - out[k] * CHEEK, y[k] + lift[k - i]), v3(p[k], y[k] + lift[k - i])]; cap += quad(*f)
            rail = ndi.binary_closing(np.pad(rail, 4), np.ones(5))[4:-4] & live & ~(on & (abs(drop) < .45)); span = np.nonzero(np.diff(np.r_[0, rail.astype(int), 0]))[0].reshape(-1, 2)
            for a, b in span:
                if (b - a) * .4 < 1.8: continue
                s = np.r_[0, np.cumsum(np.hypot(*np.diff(p[a:b], axis=0).T))]; t = np.linspace(0, s[-1], max(2, round(s[-1] / 1.5) + 1)); base_ = p[a:b] - out[a:b] * CHEEK / 2; rails.append([[round(float(v), 2) for v in (np.interp(k, s, base_[:, 0]), np.interp(k, s, y[a:b]) + .18, np.interp(k, s, base_[:, 1]))] for k in t])
        for who, za, zb in MIDDLE:
            if who in ways: way = ways[who]; e = np.linspace(*(way.t[abs(way.line[:, 1] - z).argmin()] for z in (za, zb)), 8); c = way.at(e); rails.append([[round(float(v), 2) for v in (a[0], y + .02, a[1])] for a, y in zip(c, way.y(e))])
        stone = np.array(stone); m = stone.mean(1); form = np.any([contains_xy(Polygon(r), m[:, 0], m[:, 2]) for r in FORMED], 0); put(3, stone[~form]); put(102, stone[form]); put(4, cap)
        # 길 사이의 땅
        for v in ways.values():      # 길의 두 끝도 땅과 맞물린다
            for t in (0., v.t[-1]):
                p = np.concatenate([v.at(t, o) for o in np.linspace(-v.half, v.half, 9)]); p = p[contains_xy(zone, p[:, 0], p[:, 1])]
                if len(p): rim_pts.append(p); rim_y.append(np.full(len(p), float(v.y(t))) - .01)
        land = zone.difference(road); rim_pts, rim_y = np.concatenate(rim_pts), np.concatenate(rim_y); border = np.concatenate([np.array([q.exterior.interpolate(d).coords[0] for d in np.arange(0, q.exterior.length, .5)]) for q in get_parts(zone)]); border = border[~contains_xy(road.buffer(.05), border[:, 0], border[:, 1])]
        core = land.buffer(-.45); mx, mz = np.meshgrid(np.arange(x0, x1 + 2, .8), np.arange(z0, z1 + 2, .8)); m = contains_xy(core, mx, mz); inner = np.c_[mx[m], mz[m]]; q = np.r_[rim_pts, border, inner]; y = np.r_[rim_y, soil_at(np.r_[border, inner])]; tri = Delaunay(q).simplices; c = q[tri].mean(1); ok = contains_xy(land.buffer(.02), c[:, 0], c[:, 1]); tri = tri[ok]; c = c[ok]; t = np.stack([q[tri][..., 0], y[tri], q[tri][..., 1]], -1); hard = np.any([contains_xy(Polygon(r), c[:, 0], c[:, 1]) for r in PAVE], 0); put(0, t[~hard]); put(2, t[hard])
        skirt = []
        for part in get_parts(zone):
            r = np.array([part.exterior.interpolate(d).coords[0] for d in np.arange(0, part.exterior.length + .5, .5)]); yy = soil_at(r); m = contains_xy(road.buffer(.1), r[:, 0], r[:, 1]); yy[m] = [grid_y(grid, *a, b) for a, b in zip(r[m], yy[m])]
            for i in range(len(r) - 1): skirt += quad((r[i, 0], yy[i] - 1.6, r[i, 1]), (r[i + 1, 0], yy[i + 1] - 1.6, r[i + 1, 1]), (r[i + 1, 0], yy[i + 1] - .03, r[i + 1, 1]), (r[i, 0], yy[i] - .03, r[i, 1]))
        put(3, skirt)
        # 걷는 자리
        a, b, c_, d = int((z0 + 300) * 8), int((z1 + 2 + 300) * 8), int((x0 + 330) * 8), int((x1 + 2 + 330) * 8); fx, fz = np.meshgrid(-330 + np.arange(c_, d) / 8, -300 + np.arange(a, b) / 8); g = grid[a:b, c_:d]; was = contains_xy(zone, fx, fz); g[was] = -32768
        lawn = np.any([contains_xy(Polygon(r), fx, fz) for r in PAVE], 0) & contains_xy(land, fx, fz) & was; g[lawn] = (soil_at(np.c_[fx[lawn], fz[lawn]]) * 100).round()
        for k, p, f in paved: m = contains_xy(p, fx, fz) & was; g[m] = (np.asarray(f(fx[m], fz[m])) * 100).round()
        guard = [LineString(np.array(r)[:, [0, 2]]).buffer(.16) for r in rails]; g[was & contains_xy(unary_union(guard), fx, fz)] = -32768
        lands.append((zone, land.buffer(-.5), soil_at)); print("새로 그은 구간", name, "걷은 세모", gone, "세운 세모", sum(len(v) for v in (stone, cap, t, skirt)), "담", round(sum(np.linalg.norm(np.cross(np.subtract(t[1], t[0]), np.subtract(t[2], t[0]))) / 2 for t in stone)), "m2, 난간", len(rails), "줄")
    return rails, lands


def grid_y(grid, x, z, other): v = grid[round((z + 300) * 8), round((x + 330) * 8)]; return v / 100 if v > -32768 else other


def tidy(gear, trees, rails, lands):
    """구간 안의 난간은 새 것으로 바꾸고, 나무는 새 땅에 다시 앉힌다"""
    for zone, land, soil in lands:
        gear["rails"] = [r for r in gear["rails"] if not zone.buffer(.3).contains(Point(*np.mean(r, 0)[[0, 2]]))]; keep = []
        for t in trees:
            if contains_xy(zone, t[1], t[3]):
                if not contains_xy(land, t[1], t[3]): continue
                t = [t[0], t[1], round(float(soil(np.array([[t[1], t[3]]]))[0]) - .1, 2), t[3], t[4]]
            keep.append(t)
        trees = keep
    gear["rails"] += rails; return trees
