"""v11 의심 목록: 규칙마다 '이상하다' 기준을 붙여 결과(pads·walls·lanes·lane_net·channel)에서 의심 자리를 심한 순으로 자동으로 뽑음.
사용자가 그림에서 찾기 전에 우리가 먼저 찾는 절차(사용자 2026-12-12 "내가 발견 못 한 건 어떡하냐"):
 ① 이 목록을 뽑음 ② 윗줄부터 항공사진에 윤곽을 겹친 조각(--sheet)으로 스스로 대조 ③ 목록이 비거나 남은 것에 까닭(why_ok)을 단 뒤에만 그림을 보여 줌.
까닭은 data/suspects_ok.json {"종류:자리 id": "까닭"} 에 적으면 다음부터 '설명됨'으로 내려감.
python3 suspects.py data/ OUT.json [--sheet OUT.jpg] [--top N]
"""
import sys, os, json, math
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from shapely.strtree import STRtree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dem import Ground  # noqa: E402

PHOTO = "/mnt/project-files/plan11/base/photo_B.jpg"; PHOTO_BOX = (-40.0, 380.0, -40.0, 340.0)


def main():
    D = sys.argv[1]; out = sys.argv[2]
    sheet = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else None
    top = int(sys.argv[sys.argv.index("--top") + 1]) if "--top" in sys.argv else 24
    J = lambda f: json.load(open(os.path.join(D, f)))
    R = J("pads.json"); LJ = J("lanes_l2.json" if os.path.exists(os.path.join(D, "lanes_l2.json")) else "lanes.json"); WV = J("walls_v11.json"); LN = J("lane_net.json")
    ok = J("suspects_ok.json") if os.path.exists(os.path.join(D, "suspects_ok.json")) else {}
    S = []
    def add(kind, sid, at, score, msg):
        S.append(dict(kind=kind, id=sid, at=[round(at[0], 1), round(at[1], 1)], score=round(float(score), 2), msg=msg, why_ok=ok.get(f"{kind}:{sid}")))
    H = R["houses"]; HP = {h["id"]: Polygon(h["poly"]).buffer(0) for h in H}
    attached = LJ.get("attached", {})
    # 1 옹벽·집 밑동이 실측 땅의 턱보다 높음(높은 것 자체는 실제에 흔함 — 1 m 실측에 같은 턱이 있으면 그대로 둠)
    G = Ground(os.path.join(D, "base.json"))
    def real_drop(L, fam_=""):
        L = np.asarray(L, float); ls = LineString(L); best = 0.0
        for t in np.arange(0, ls.length + 1e-6, 0.5):
            a = np.asarray(ls.interpolate(max(t - 1.5, 0)).coords[0]); b = np.asarray(ls.interpolate(min(t + 1.5, ls.length)).coords[0]); v = b - a
            if np.linalg.norm(v) < 1e-6: continue
            v /= np.linalg.norm(v); n = np.array([-v[1], v[0]]); p = np.asarray(ls.interpolate(t).coords[0])
            for d in ((1.0, 2.0, 3.0, 5.0) if fam_ in ("집", "밑동") else (1.0, 2.0, 3.0)):         # 집 사이 벽·집 밑동은 집 바닥(윤곽 안 실측 가운데값 — 집 밑 땅은 레이저가 메운 값) 차이라 조금 넓게
                best = max(best, abs(float(G.z(*(p + n * d), smooth=False)[0] - G.z(*(p - n * d), smooth=False)[0])))
        return best
    def real_drop_far(L):
        L = np.asarray(L, float); ls = LineString(L); best = 0.0
        for t in np.arange(0, ls.length + 1e-6, 0.5):
            a = np.asarray(ls.interpolate(max(t - 1.5, 0)).coords[0]); b = np.asarray(ls.interpolate(min(t + 1.5, ls.length)).coords[0]); v = b - a
            if np.linalg.norm(v) < 1e-6: continue
            v /= np.linalg.norm(v); n = np.array([-v[1], v[0]]); p = np.asarray(ls.interpolate(t).coords[0])
            best = max(best, abs(float(G.z(*(p + n * 6.0), smooth=False)[0] - G.z(*(p - n * 6.0), smooth=False)[0])))
        return best
    explained = []
    Hz = {h["id"]: h["z"] for h in R["houses"]}
    for r in WV["runs"]:
        c = LineString(r["line"]).interpolate(0.5, normalized=True)
        lim = 4.0 if r["family"] == "땅" else (3.0 if r["family"] == "밑동" else None)
        if lim and r["hmax"] > lim and not r["tiers"]:
            rd = real_drop(r["line"], "집" if r["kind"] == "집 사이" else ("밑동" if r["family"] == "밑동" else ""))
            if r["hmax"] - rd > 1.0:
                cliff = real_drop_far(r["line"])
                zs = [Hz[o] for o in r.get("owners", []) if o in Hz]
                if len(zs) >= 2 and r["hmax"] <= max(zs) - min(zs) + 0.5:          # 줄이 두 집 단 사이를 지남: 두 집 바닥(각자 실측 가운데값) 차 = 진짜 높이
                    explained.append(dict(kind="높은 옹벽", id=r["id"], why=f"두 집 바닥 실측 차 {max(zs) - min(zs):.1f} m ≥ 벽 {r['hmax']} − 0.5")); continue
                if r["family"] == "밑동" and r["hmax"] <= 3.5 and rd >= r["hmax"] - 1.5:   # 비탈집 아래쪽 기초가 한 층 안(반지하·창고층) — 집 밑 땅은 레이저가 메운 값이라 1.5 m 까지 봐 줌
                    explained.append(dict(kind="높은 집 밑동", id=r["id"], why=f"비탈집 아래층 한 칸 안: 밑동 {r['hmax']} m, 실측 {rd:.1f} m")); continue
                if cliff >= r["hmax"]:                                     # 벽 앞뒤 6 m 안 실측 낙차가 벽보다 큼 = 실제 벼랑 끝(벽은 그 벼랑 높이 안)
                    explained.append(dict(kind="높은 옹벽", id=r["id"], why=f"실측 벼랑 끝: ±6 m 낙차 {cliff:.1f} m ≥ 벽 {r['hmax']} m")); continue
                add("높은 옹벽" if r["family"] == "땅" else "높은 집 밑동", r["id"], (c.x, c.y), r["hmax"] - rd, f"{r['kind']} {r['hmax']} m, 실측 턱 {rd:.1f} m")
    # 2 문 가는 길: 높이차가 있는데 계단·위층 현관이 없음, 또는 아주 긴 바깥 계단(20단 넘음)
    for h in H:
        dr = h["door"]
        if not dr: continue
        if abs(dr["dz"]) > 0.5 and not dr.get("stair") and dr.get("kind") != "위층 현관":
            add("문 높이차", h["id"], dr["at"], abs(dr["dz"]) - 0.5, f"문 ↔ 길 {dr['dz']:+.1f} m, 계단 없음")
        if dr.get("stair") and dr["stair"]["nst"] > 20:
            add("긴 바깥 계단", h["id"], dr["at"], (dr["stair"]["nst"] - 20) / 8, f"{dr['stair']['nst']}단 {dr['stair']['mode']} (문 ↔ 길 {dr['dz']:+.1f} m)")
    # 3 길 안 닿는 집(한 건물의 토막은 한 토막만 닿으면 됨)
    reached = {h["id"].split(".")[0] for h in H if h["door"]}
    for h in H:
        b = h["id"].split(".")[0]
        if b not in reached and b not in attached and HP[h["id"]].area >= 14:
            c = HP[h["id"]].centroid; add("길 안 닿음", h["id"], (c.x, c.y), 2.0, f"문 없음, 길까지 {h['lane_d']} m")
    # 4 토막: 작은 것·벽과 안 맞는 금
    groups = {}
    for h in H:
        if "." in h["id"]: groups.setdefault(h["id"].split(".")[0], []).append(h["id"])
    for b, ids in groups.items():
        whole = unary_union([HP[i] for i in ids]); R4 = np.asarray(whole.minimum_rotated_rectangle.exterior.coords)[:4]
        axes = [(R4[1] - R4[0]) / np.linalg.norm(R4[1] - R4[0]), (R4[2] - R4[1]) / np.linalg.norm(R4[2] - R4[1])]
        for i in ids:
            if HP[i].area < 25: c = HP[i].centroid; add("작은 토막", i, (c.x, c.y), (25 - HP[i].area) / 15, f"토막 {HP[i].area:.0f} m²")
        for a in range(len(ids)):
            for k in range(a + 1, len(ids)):
                sh = HP[ids[a]].buffer(0.05).intersection(HP[ids[k]].buffer(0.05))
                if sh.is_empty or sh.area < 0.05: continue
                q = np.asarray(sh.minimum_rotated_rectangle.exterior.coords)[:4]; v1, v2 = q[1] - q[0], q[2] - q[1]; v = v1 if np.linalg.norm(v1) > np.linalg.norm(v2) else v2
                v = v / max(np.linalg.norm(v), 1e-9); off = min(math.degrees(math.acos(min(1, abs(float(v @ x))))) for x in axes)
                if off > 10 and max(np.linalg.norm(v1), np.linalg.norm(v2)) > 2: c = sh.centroid; add("비스듬한 금", f"{ids[a]}|{ids[k]}", (c.x, c.y), off / 15, f"토막 금이 벽과 {off:.0f}° 어긋남")
    # 5 좁은 골목·가파른 계단: 폭·기울기는 실측(국토지리원 골목 가장자리·1 m 땅) 그대로라 실제에 있는 값은 두고,
    #   놀이에서 못 지나가는 것만 — 폭 0.5 m 밑(플레이어 몸 지름 0.48 m), 디딤 0.19 m 밑(기울기 43° 넘음)
    for e in LN["edges"]:
        P = np.asarray(e["pts"])
        for sg in e["segs"]:
            if sg["w"] < 0.5 and sg["t"][1] - sg["t"][0] > 3:
                i = int(np.searchsorted(np.cumsum(np.r_[0, np.hypot(*np.diff(P[:, :2], axis=0).T)]), sum(sg["t"]) / 2)); i = min(i, len(P) - 1)
                add("좁은 골목", f"{e['id']}@{sg['t'][0]}", P[i, :2], (0.5 - sg["w"]) * 8, f"폭 {sg['w']} m, {sg['t'][1] - sg['t'][0]:.0f} m")
            if sg["kind"] == "계단" and sg.get("tread", 1) < 0.19:
                i = min(len(P) - 1, int(sum(sg["t"]) / 2 / 0.5)); add("가파른 계단", f"{e['id']}@{sg['t'][0]}", P[i, :2], (0.21 - sg["tread"]) * 20, f"디딤 {sg['tread']} m, {sg['steps']}단")
    # 6 길과 집이 겹침
    walk = [Polygon(p["ext"], p["holes"]).buffer(0) for k in ("lane", "road", "crossings") for p in LJ.get(k, [])]; T = STRtree(walk)
    for hid, g in HP.items():
        a = sum(g.intersection(walk[int(j)]).area for j in T.query(g))
        if a > 0.5: c = g.centroid; add("길이 집을 먹음", hid, (c.x, c.y), min(a, 10) / 2, f"길 면이 집 안으로 {a:.1f} m²")
    # 7 단이 집 밑 땅에서 너무 뜨거나 묻힘
    for h in H:
        lo, hi = h["zr"]
        if h["z"] > hi + 1.5 or h["z"] < lo - 1.5:
            c = HP[h["id"]].centroid; add("단 높이", h["id"], (c.x, c.y), max(h["z"] - hi, lo - h["z"]) - 1, f"단 {h['z']} m, 집 밑 땅 {lo:.1f}~{hi:.1f}")
    import sys as _s; _s.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from roles import PLAY
    PL = Polygon(PLAY).buffer(10); S = [s for s in S if PL.contains(Point(s["at"]))]          # 플레이 범위(+10 m) 밖은 뺌
    S.sort(key=lambda s: (s["why_ok"] is not None, -s["score"]))
    from collections import Counter
    cnt = Counter(s["kind"] for s in S if not s["why_ok"])
    json.dump(dict(note="의심 목록(심한 순). why_ok = 대조 후 붙인 까닭", counts=cnt, items=S, cliffs=explained), open(out, "w"), ensure_ascii=False, indent=0)
    print("[plan11] 의심", sum(cnt.values()), "곳(설명됨", sum(1 for s in S if s["why_ok"]), ") —", dict(cnt.most_common()))
    if sheet: draw(S[:top], R, LJ, WV, sheet)


def draw(items, R, LJ, WV, path):
    import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt, matplotlib.font_manager as fm
    font = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game10/ui/fonts/PretendardJP-Regular.otf"); fm.fontManager.addfont(font); plt.rcParams["font.family"] = fm.FontProperties(fname=font).get_name()
    im = plt.imread(PHOTO); x0, x1, y0, y1 = PHOTO_BOX
    n = len(items); cols = 4; rows = max(1, math.ceil(n / cols))
    fig, axs = plt.subplots(rows, cols, figsize=(cols * 5, rows * 5.3)); axs = np.atleast_1d(axs).ravel()
    for ax, s in zip(axs, items):
        ax.imshow(im, extent=(x0, x1, y0, y1))
        for h in R["houses"]:
            q = np.asarray(h["poly"]); ax.plot(q[:, 0], q[:, 1], color="#ff0" if s["id"].split("|")[0].split(".")[0] == h["id"].split(".")[0] else "#fff", lw=1.2 if "." in h["id"] else .6)
        for k, c in (("lane", "#f80"), ("road", "#aaa")):
            for p in LJ[k]:
                q = np.asarray(p["ext"]); ax.plot(q[:, 0], q[:, 1], color=c, lw=.6)
        for r in WV["runs"]:
            q = np.asarray(r["line"]); ax.plot(q[:, 0], q[:, 1], color="#f0f" if r["hmax"] > 4 else "#0f0", lw=1)
        a = s["at"]; ax.plot(*a, "o", mfc="none", mec="r", ms=26, mew=2)
        ax.set_xlim(a[0] - 18, a[0] + 18); ax.set_ylim(a[1] - 18, a[1] + 18); ax.set_xticks([]); ax.set_yticks([])
        ax.set_title(f"{s['kind']} {s['id']}\n{s['msg']}" + (f"\n✓ {s['why_ok']}" if s["why_ok"] else ""), fontsize=9)
    for ax in axs[n:]: ax.axis("off")
    fig.tight_layout(); fig.savefig(path, dpi=70)


if __name__ == "__main__":
    main()
