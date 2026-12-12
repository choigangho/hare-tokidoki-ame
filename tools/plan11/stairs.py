"""v11 골목 가운데선·계단 토막: 골목 면(lanes.json 의 lane, 사잇길 포함)을 0.25 m 격자로 찍어 가운데 뼈(skeleton)를 뽑고
뼈마다 땅 높이·폭·기울기를 읽어 토막을 가름. OSM 가운데선이 없는 골목(참배 돌계단 등)도 빠짐없이 잡힘.
가름(S1~S4):
 S1 높이 = 가운데 뼈를 따라 읽은 땅(σ 2.5 m 고른 땅, pads.py P1 과 같은 값) → 선 따라 σ 1.5 m 한 번 더.
 S2 기울기(3 m 창) < 12 % = 비탈길, 12~25 % = 段々坂(디딤이 기운 계단 섞인 비탈: 1.5~2 m 마다 낮은 턱), ≥ 25 % = 계단.
    1.5 m 안 되는 토막은 이웃에 녹이고, 같은 종류 사이 2 m 안 틈은 이음.
 S3 계단: 단 높이 ≤ RISE_MAX(0.17)로 단 수, 디딤 = 길이 / 단 수. 3 m 오를 때마다 층계참(1.0 m 평평). 디딤이 0.22 m 밑이면 steep(가파름 표시).
 S4 폭 ≥ 1.8 m 계단은 난간 양쪽, 그 밑은 한쪽(벽 쪽은 벽 손잡이) — 모양은 마감 층에서.
python3 stairs.py data/base.json data/lanes.json OUT/lane_net.json
"""
import sys, json, math
import numpy as np
from scipy import ndimage
from shapely.geometry import Polygon, LineString
from shapely.ops import unary_union
from skimage.draw import polygon as rpoly
from skimage.morphology import skeletonize

C = 0.25
SLOPE_A, SLOPE_B, MIN_SEG, JOIN, RISE_MAX, LAND_EVERY, LAND_LEN = 0.12, 0.25, 1.5, 2.0, 0.17, 3.0, 1.0


def trace(sk):
    """뼈 화소 → 선(화소 목록). 끝점·갈림 = 이웃 수 ≠ 2."""
    ys, xs = np.nonzero(sk); S = set(zip(ys.tolist(), xs.tolist()))
    nb = lambda p: [(p[0] + dy, p[1] + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy or dx) and (p[0] + dy, p[1] + dx) in S]
    deg = {p: len(nb(p)) for p in S}; nodes = {p for p in S if deg[p] != 2}
    seen, out = set(), []
    for n in nodes:
        for q in nb(n):
            if (n, q) in seen: continue
            path = [n, q]; seen.add((n, q)); prev, cur = n, q
            while cur not in nodes:
                nx = [r for r in nb(cur) if r != prev and r not in path[-3:]]
                if not nx: break
                prev, cur = cur, nx[0]; path.append(cur)
            seen.add((cur, prev)); out.append(path)
    rest = S - {p for l in out for p in l}                     # 갈림 없는 고리
    while rest:
        p = rest.pop(); path = [p]; cur = p
        while True:
            nx = [r for r in nb(cur) if r in rest]
            if not nx: break
            cur = nx[0]; rest.discard(cur); path.append(cur)
        if len(path) > 4: out.append(path + [path[0]])
    return out


def classify(s, g):
    k = np.where(g >= SLOPE_B, 2, np.where(g >= SLOPE_A, 1, 0))
    segs = []
    for i, v in enumerate(k):
        if segs and segs[-1][2] == v: segs[-1][1] = i
        else: segs.append([i, i, int(v)])
    changed = True
    while changed and len(segs) > 1:                       # 짧은 토막은 이웃(더 긴 쪽)에 녹임
        changed = False
        for j, (a, b, v) in enumerate(segs):
            if s[b] - s[a] < MIN_SEG:
                nbr = [x for x in (j - 1, j + 1) if 0 <= x < len(segs)]
                t = max(nbr, key=lambda x: s[segs[x][1]] - s[segs[x][0]])
                segs[t][0] = min(segs[t][0], a); segs[t][1] = max(segs[t][1], b); del segs[j]; changed = True; break
        m = []
        for sg in segs:
            if m and m[-1][2] == sg[2]: m[-1][1] = sg[1]
            else: m.append(sg)
        segs = m
    return segs


def step_edges(s, zz, t0, t1, z0, z1, n, tmin=0.24):
    """단 끝 자리(가운데선 거리 t, n+1 개): 땅 모양(가운데선 높이)이 단 높이마다 닿는 곳, 디딤 최소 tmin.
    make_world11 이 이 자리로 단을 놓고, 1층 면 높이(layers_common.cl_fn)도 같은 자리를 지나게 가운데선 높이를 고침 → 벽·문·검사가 실제 단과 같은 면을 봄."""
    dz = (z1 - z0) / n
    if len(ss := s) < 2: return np.linspace(t0, t1, n + 1)
    zm = np.maximum.accumulate(zz) if dz > 0 else np.minimum.accumulate(zz)
    lv = z0 + dz * np.arange(n + 1)
    e = np.interp(lv, zm, ss) if dz > 0 else np.interp(lv[::-1], zm[::-1], ss[::-1])[::-1]
    e[0], e[-1] = t0, t1
    mt = min(tmin, (t1 - t0) / n)
    for k in range(1, n + 1): e[k] = max(e[k], e[k - 1] + mt)
    if e[-1] > t1 + 1e-6:
        for k in range(n - 1, -1, -1): e[k] = min(e[k], e[k + 1] - mt)
    return e


def main():
    bp, lp, out = sys.argv[1:4]
    J = json.load(open(bp)); LJ = json.load(open(lp)); d = J["dem"]
    from dem import Ground
    GR = Ground(bp); Hs = GR.Hs
    lane = unary_union([Polygon(p["ext"], p["holes"]).buffer(0) for p in LJ["lane"]] + [Polygon(p["ext"], p["holes"]).buffer(0) for p in LJ.get("crossings", [])])
    x0, y0, x1, y1 = lane.bounds; x0 -= 1; y0 -= 1; nx, ny = int((x1 - x0) / C) + 3, int((y1 - y0) / C) + 3
    M = np.zeros((ny, nx), bool)
    for p in getattr(lane, "geoms", [lane]):
        q = np.asarray(p.exterior.coords); r, c = rpoly((q[:, 1] - y0) / C, (q[:, 0] - x0) / C, (ny, nx)); M[r, c] = True
        for h in p.interiors:
            q = np.asarray(h.coords); r, c = rpoly((q[:, 1] - y0) / C, (q[:, 0] - x0) / C, (ny, nx)); M[r, c] = False
    M = ndimage.binary_closing(M, iterations=2)
    DT = ndimage.distance_transform_edt(M) * C
    sk = skeletonize(M)
    E = []
    for path in trace(sk):
        P = np.array([(c * C + x0, r * C + y0) for r, c in path])
        if len(P) < 4: continue
        ls = LineString(P).simplify(0.3)
        if ls.length < 1.2: continue
        if 2 * float(np.median(ndimage.map_coordinates(DT, [(P[:, 1] - y0) / C, (P[:, 0] - x0) / C], order=1))) < 0.6: continue   # 길 면 가장자리 자투리 뼈
        n = max(2, int(ls.length / 0.5) + 1); Q = np.array([ls.interpolate(t).coords[0] for t in np.linspace(0, ls.length, n)])
        s = np.linspace(0, ls.length, n)
        z = ndimage.map_coordinates(Hs, [Q[:, 1] - d["y0"], Q[:, 0] - d["x0"]], order=1, mode="nearest")
        z = ndimage.gaussian_filter1d(z, 1.5 if GR.real else 3, mode="nearest")
        w = 2 * ndimage.map_coordinates(DT, [(Q[:, 1] - y0) / C, (Q[:, 0] - x0) / C], order=1, mode="nearest")
        # 3 m 창 기울기
        g = np.abs(np.gradient(z, s)); g = ndimage.uniform_filter1d(g, max(1, int(3.0 / 0.5)), mode="nearest")
        segs = []
        for a, b, v in classify(s, g):
            L = s[b] - s[a]; dz = z[b] - z[a]
            sg = dict(t=[round(float(s[a]), 2), round(float(s[b]), 2)], kind=("비탈", "段々坂", "계단")[v], slope=round(float(abs(dz) / max(L, 1e-6)), 3),
                      z=[round(float(z[a]), 2), round(float(z[b]), 2)], w=round(float(np.median(w[a:b + 1])), 2))
            if v == 2:
                nland = int(abs(dz) // LAND_EVERY) if L > LAND_LEN * (abs(dz) // LAND_EVERY) + 1.0 else 0
                run = L - nland * LAND_LEN; nst = max(1, int(math.ceil(abs(dz) / RISE_MAX)))
                sg.update(steps=nst, rise=round(abs(dz) / nst, 3), tread=round(run / nst, 3), landings=nland, steep=bool(run / nst < 0.22),
                          rails="양쪽" if sg["w"] >= 1.8 else "한쪽")
            elif v == 1:
                sg.update(kicks=max(1, int(L / 1.8)))
            segs.append(sg)
        for sg in segs:                                       # 계단 토막: 가운데선 높이를 실제 단 코(끝) 자리를 지나는 선으로
            if sg["kind"] != "계단": continue
            t0, t1 = sg["t"]; m_ = (s >= t0 - 1e-6) & (s <= t1 + 1e-6)
            if m_.sum() < 2: continue
            et = step_edges(s[m_], z[m_].copy(), t0, t1, sg["z"][0], sg["z"][1], sg["steps"])
            lv = sg["z"][0] + (sg["z"][1] - sg["z"][0]) / sg["steps"] * np.arange(sg["steps"] + 1)
            z[m_] = np.interp(s[m_], et, lv); sg["edges_t"] = [round(float(v), 3) for v in et]
        E.append(dict(id="LN%03d" % len(E), pts=[[round(float(a), 2), round(float(b), 2), round(float(c), 2)] for (a, b), c in zip(Q, z)],
                      len=round(float(ls.length), 2), w_med=round(float(np.median(w)), 2), segs=segs))
    tot = lambda k: sum(sg["t"][1] - sg["t"][0] for e in E for sg in e["segs"] if sg["kind"] == k)
    L = sum(e["len"] for e in E)
    st = dict(edges=len(E), length=round(L), flat=round(100 * tot("비탈") / L), dandan=round(100 * tot("段々坂") / L), stair=round(100 * tot("계단") / L),
              stair_runs=sum(1 for e in E for sg in e["segs"] if sg["kind"] == "계단"), steps=sum(sg.get("steps", 0) for e in E for sg in e["segs"]),
              steep=sum(1 for e in E for sg in e["segs"] if sg.get("steep")))
    json.dump(dict(ground=GR.name, params=dict(SLOPE_A=SLOPE_A, SLOPE_B=SLOPE_B, RISE_MAX=RISE_MAX, LAND_EVERY=LAND_EVERY), stats=st, edges=E), open(out, "w"))
    print("[plan11] 골목 뼈·계단:", st)


if __name__ == "__main__":
    main()
