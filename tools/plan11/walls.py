"""v11 옹벽 줄 다듬기: pads.py 가 단 가장자리마다 찍은 옹벽 토막(walls) → 이어진 줄(run).
규칙(W1~W5):
 W1 방향 맞춤: 모든 토막을 "높은 쪽이 왼쪽"이 되게 돌림(그래야 이을 때 앞뒤가 안 뒤집힘).
 W2 잇기: 같은 무리(땅 옹벽 = 골목가·집 사이·맨땅 / 집 밑동 / 맞벽)끼리, 끝과 시작이 GAP 안·꺾임 TURN° 안이면 한 줄.
    틈에 까닭이 있으면(문 자리·골목·사잇길이 지나감) 그대로 열어 둠(openings), 까닭 없는 틈은 벽을 이어 메움(높이는 양끝 사이로).
 W3 자투리: 다 이은 뒤에도 STUB m 안 되고 높이 STUB_H 안 되는 외톨이 땅 옹벽은 벽 대신 흙 비탈(slopes).
 W4 두 단: 땅 옹벽 높이가 TIER_H 넘는 곳은 아래 단(높이 × LOW_FRAC) + 높은 쪽으로 STEP 물린 위 단(일본 擁壁의 小段 = 중간 턱).
    물릴 자리에 집이 있으면 한 단 그대로(tall: 실제로도 높은 벽 하나인 곳).
 W6 한 건물 토막("B2297.1"·".2") 사이 맞벽은 옹벽이 아니라 건물 안 층 단차 → inner_steps 로 따로.
 W5 집 밑동·맞벽은 집 몸의 일부라 잇기만 하고 두 단·자투리 처리 안 함.
python3 walls.py data/pads.json data/lanes.json OUT/walls_v11.json
"""
import sys, json, math
import numpy as np
from shapely.geometry import LineString, Polygon, Point
from shapely.ops import unary_union
from shapely.strtree import STRtree

GAP, TURN, STUB, STUB_H, TIER_H, LOW_FRAC, STEP = 2.0, 40.0, 1.6, 1.0, 4.0, 0.55, 1.0
FAMILY = {"골목가": "땅", "집 사이": "땅", "맨땅": "땅", "집 밑동": "밑동", "맞벽": "맞벽"}


def main():
    pp, lp, out = sys.argv[1:4]
    R = json.load(open(pp)); LJ = json.load(open(lp))
    pads = {h["id"]: Polygon(h["pad"]).buffer(0) for h in R["houses"]}
    bodies = [Polygon(h["poly"]).buffer(0) for h in R["houses"]]; btree = STRtree(bodies)
    walk = unary_union([Polygon(p["ext"], p["holes"]).buffer(0) for k in ("lane", "road", "crossings") for p in LJ.get(k, [])])
    doors = [Point(h["door"][k]) for h in R["houses"] if h["door"] for k in ("at", "lane_at")] + [Point(h["door"]["stair"]["s0"]) for h in R["houses"] if h["door"] and h["door"].get("stair")]
    dtree = STRtree(doors) if doors else None
    W, inner = [], []
    base = lambda i: (i or "").split(".")[0]
    for w in R["walls"]:
        if w.get("other") and base(w["other"]) == base(w["pad"]):      # 한 건물 토막 사이 = 건물 안 층 단차(P8), 옹벽 아님
            inner.append(dict(line=w["line"], top=w["top"], bot=w["bot"], bld=base(w["pad"]))); continue
        L = np.asarray(w["line"], float); top = np.asarray(w["top"], float); bot = np.asarray(w["bot"], float)
        if len(L) < 2 or LineString(L).length < 0.05: continue
        i = len(L) // 2; a, b = L[max(i - 1, 0)], L[min(i, len(L) - 1)] if i else L[1]
        t = (b - a) / max(np.linalg.norm(b - a), 1e-9); n = np.array([-t[1], t[0]]); mid = (a + b) / 2
        left_is_pad = pads.get(w["pad"], Polygon()).contains(Point(mid + 0.3 * n))
        pad_high = w.get("owner") is not None
        if left_is_pad != pad_high:                       # W1: 높은 쪽을 왼쪽으로
            L, top, bot = L[::-1], top[::-1], bot[::-1]
        W.append(dict(L=L, top=top, bot=bot, kind=w["kind"], fam=FAMILY.get(w["kind"], "땅"), owners={w.get("owner") or w["pad"]}))
    n0 = len(W); short0 = np.mean([LineString(w["L"]).length < 3 for w in W])
    # W2 잇기: 끝 → 시작 짝(가까운 것부터, 1:1)
    ends = np.array([w["L"][-1] for w in W]); starts = np.array([w["L"][0] for w in W])
    def ang(w, head):
        L = w["L"]; v = (L[-1] - L[-2]) if head else (L[1] - L[0]); return math.atan2(v[1], v[0])
    cand = []
    for i, e in enumerate(ends):
        d = np.linalg.norm(starts - e, axis=1)
        for j in np.where(d <= GAP)[0]:
            if j == i or W[i]["fam"] != W[j]["fam"]: continue
            da = abs((math.degrees(ang(W[i], True) - ang(W[j], False)) + 180) % 360 - 180)
            if da <= TURN: cand.append((float(d[j]) + da / 90.0, i, int(j)))
    nxt, prv = {}, {}
    for _, i, j in sorted(cand):
        if i in nxt or j in prv: continue
        k = j                                            # 고리 막기
        while k in nxt: k = nxt[k]
        if k == i: continue
        nxt[i] = j; prv[j] = i
    runs = []
    for s in range(len(W)):
        if s in prv: continue
        chain = [s]
        while chain[-1] in nxt: chain.append(nxt[chain[-1]])
        L, top, bot, opens, owners, kinds = [], [], [], [], set(), []
        for c in chain:
            w = W[c]
            if L:
                g = LineString([L[-1], w["L"][0]]); gl = g.length
                if gl > 0.3:
                    gm = g.interpolate(0.5, normalized=True); why = None
                    if dtree is not None and any(doors[int(k)].distance(gm) < 1.5 for k in dtree.query(gm.buffer(1.5))): why = "문"
                    elif walk.intersects(g.buffer(0.2)): why = "길"
                    if why:
                        s0 = LineString(L).length; opens.append(dict(at=[round(s0, 2), round(s0 + gl, 2)], why=why))
            L += [tuple(p) for p in w["L"]]; top += list(w["top"]); bot += list(w["bot"]); owners |= w["owners"]; kinds.append(w["kind"])
        runs.append(dict(L=np.asarray(L), top=np.asarray(top), bot=np.asarray(bot), opens=opens, owners=owners, kind=max(set(kinds), key=kinds.count), fam=W[s]["fam"]))
    # W7 3층은 2층에 비켜 줌(놓기 담당 V1): 걷는 면(골목·찻길·사잇길) 안쪽 0.05 m 넘게 들어간 벽 토막은 잘라 냄(길 가장자리를 따라가는 벽은 그대로)
    walk_in = walk.buffer(-0.05)
    cutr = []
    for r in runs:
        inside = np.array([walk_in.contains(Point(p)) for p in r["L"]])
        if not inside.any(): cutr.append(r); continue
        i = 0; n = len(inside)
        while i < n:
            if inside[i]: i += 1; continue
            j = i
            while j + 1 < n and not inside[j + 1]: j += 1
            if j > i: cutr.append(dict(r, L=r["L"][i:j + 1], top=r["top"][i:j + 1], bot=r["bot"][i:j + 1]))
            i = j + 1
    runs = cutr
    # W1-2 방향 다시 확인(줄 단위): 줄 양옆 0.4 m 의 면 높이(집 단이면 단 높이, 아니면 실측 땅)를 견줘 높은 쪽을 왼쪽으로.
    #   벽 몸·갓(make_world11)은 높은 쪽에 놓이므로 이게 틀리면 갓이 길 위로 나옴(맥 사진 b30·b32 등).
    import os
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from dem import Ground
    GR = Ground(os.path.join(os.path.dirname(os.path.abspath(pp)), "base.json"))
    padz = [(Polygon(h["pad"]).buffer(0), h["z"]) for h in R["houses"]]; ptree = STRtree([g for g, _ in padz])
    def surf(p):
        P = Point(p)
        for j in ptree.query(P):
            g, z = padz[int(j)]
            if g.contains(P): return z
        return float(GR.z(p[0], p[1], smooth=False)[0])
    for r in runs:
        L = r["L"]
        if len(L) < 2: continue
        T = np.gradient(L, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
        k = np.linspace(0, len(L) - 1, min(len(L), 6)).astype(int)
        dl = sum(surf(L[i] + N[i] * 0.4) - surf(L[i] - N[i] * 0.4) for i in k)
        if dl < 0: r["L"], r["top"], r["bot"] = L[::-1].copy(), r["top"][::-1].copy(), r["bot"][::-1].copy()
    # W3 자투리 · W4 두 단
    out_runs, slopes = [], []
    for k, r in enumerate(runs):
        ls = LineString(r["L"]); h = r["top"] - r["bot"]
        if r["fam"] == "땅" and ls.length < STUB and h.max() < STUB_H:
            slopes.append(dict(line=r["L"].round(2).tolist(), top=r["top"].round(2).tolist(), bot=r["bot"].round(2).tolist())); continue
        tiers = None; tall = False
        if r["fam"] == "땅" and h.max() > TIER_H:
            T = np.gradient(r["L"], axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; N = np.c_[-T[:, 1], T[:, 0]]
            up = r["L"] + N * STEP; hit = False
            if len(up) > 1:
                g = LineString(up).buffer(0.4)
                hit = any(bodies[int(j)].intersects(g) for j in btree.query(g)) or g.intersects(walk_in)      # 위 단 물릴 자리에 집·길이 있으면 한 단
            if hit: tall = True
            else:
                cut = np.where(h > TIER_H, r["bot"] + h * LOW_FRAC, r["top"])
                tiers = [dict(line=r["L"].round(2).tolist(), top=cut.round(2).tolist(), bot=r["bot"].round(2).tolist()),
                         dict(line=up.round(2).tolist(), top=r["top"].round(2).tolist(), bot=cut.round(2).tolist(), only=(h > TIER_H).tolist())]
        out_runs.append(dict(id="RW%03d" % len(out_runs), kind=r["kind"], family=r["fam"], line=r["L"].round(2).tolist(), top=r["top"].round(2).tolist(), bot=r["bot"].round(2).tolist(),
                             len=round(ls.length, 2), hmax=round(float(h.max()), 2), openings=r["opens"], owners=sorted(o for o in r["owners"] if o), tiers=tiers, tall=tall))
    Ls = np.array([r["len"] for r in out_runs if r["family"] == "땅"])
    st = dict(pieces=n0, runs=len(out_runs), short_before=round(100 * short0), short_after=round(100 * float(np.mean(Ls < 3))), slopes=len(slopes),
              two_tier=sum(1 for r in out_runs if r["tiers"]), tall=sum(1 for r in out_runs if r["tall"]), openings=sum(len(r["openings"]) for r in out_runs))
    json.dump(dict(params=dict(GAP=GAP, TURN=TURN, STUB=STUB, STUB_H=STUB_H, TIER_H=TIER_H, LOW_FRAC=LOW_FRAC, STEP=STEP), stats=st, runs=out_runs, slopes=slopes, inner_steps=inner), open(out, "w"))
    print("[plan11] 옹벽 줄:", st)


if __name__ == "__main__":
    main()
