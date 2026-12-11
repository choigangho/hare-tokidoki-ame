"""관통 건물: 길을 걸으며 눈에 들어오는 곳 지도(2026-12-10, 사용자: "지나가면서 보게 될 것들의 내부 기반만").
    python3 tools/ue/sightlines.py ue/Asagiri/Import out_dir [T2 T8 ...]
길(관통·실내) 위 0.5 m 마다 눈(바닥 + 1.55 m)에서 사방·위아래로 광선을 쏴 실내·건물 메시에 맞은 점을 모음.
→ 층마다 위에서 본 그림(맞은 점 = 보이는 곳, 진할수록 오래·자주 보임) + 방마다 보이는 정도 표(sight_*.json).
보이는 방·벽만 소품을 채우고, 안 보이는 방은 닫힌 문 뒤 빈 방으로 둠."""
import json, math, os, sys
import numpy as np
import trimesh
from matplotlib.path import Path as MPath

EYE = 1.55
STEP = 0.5


def load(imp, bbox):
    tris = []
    for f in ("SM_Interiors.glb", "SM_Buildings.glb"):
        sc = trimesh.load(os.path.join(imp, f), force="scene")
        for g in sc.dump():
            v = g.vertices; v = np.c_[v[:, 0], -v[:, 2], v[:, 1]]          # glb(y 위) → 설계(x, y 북, z 위)
            t = v[g.faces]
            c = t.mean(1)
            m = (c[:, 0] > bbox[0]) & (c[:, 0] < bbox[2]) & (c[:, 1] > bbox[1]) & (c[:, 1] < bbox[3])
            if m.any(): tris.append(t[m])
    t = np.concatenate(tris)
    return trimesh.Trimesh(vertices=t.reshape(-1, 3), faces=np.arange(len(t) * 3).reshape(-1, 3), process=False)


def eyes(paths, poly):
    pp = MPath(poly); out = []
    for P in paths:
        q = np.asarray(P["pts"], float)
        for a, b in zip(q, q[1:]):
            L = float(np.linalg.norm(b[:2] - a[:2])); n = max(1, int(L / STEP))
            for i in range(n + 1):
                p = a + (b - a) * i / n
                if pp.contains_point(p[:2], radius=0.3): out.append((P["id"], p + [0, 0, EYE]))
    return out


def main():
    imp, outd = sys.argv[1], sys.argv[2]
    ids = sys.argv[3:] or ["T2", "T3", "T4", "T7", "T8", "T9", "T10", "T11"]
    D = json.load(open("docs/design/v10/world_v10.json"))
    os.makedirs(outd, exist_ok=True)
    import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
    plt.rcParams["font.family"] = ["WenQuanYi Zen Hei"]
    B = {b["id"]: b for b in D["buildings"]}
    allrep = {}
    for bid in ids:
        b = B[bid]; poly = np.asarray(b["poly"], float)
        bb = [poly[:, 0].min() - 1, poly[:, 1].min() - 1, poly[:, 0].max() + 1, poly[:, 1].max() + 1]
        mesh = load(imp, bb)
        paths = [P for P in D["paths"] if P.get("host") == bid and P["kind"] in ("indoor", "through")]
        E = eyes(paths, poly)
        dirs = []
        for yaw in range(0, 360, 4):
            for pit in (-40, -25, -12, 0, 12, 25):
                y, p = math.radians(yaw), math.radians(pit)
                dirs.append((math.cos(p) * math.cos(y), math.cos(p) * math.sin(y), math.sin(p)))
        dirs = np.asarray(dirs)
        O = np.repeat(np.asarray([e for _, e in E]), len(dirs), 0); Dd = np.tile(dirs, (len(E), 1))
        loc, ri, ti = mesh.ray.intersects_location(O, Dd, multiple_hits=False)
        dist = np.linalg.norm(loc - O[ri], axis=1)
        keep = dist < 12.0
        loc, ri = loc[keep], ri[keep]
        sb = json.load(open("tools/ue/interiors_v10.json"))["buildings"][bid]
        rooms = sb["rooms"]
        lz = sb["levels"]
        rep = []
        for r in rooms:
            x0, y0, x1, y1 = r["rect"]; z0 = lz[r["lv"]]; z1 = (lz[r["lv"] + 1] if r["lv"] + 1 < len(lz) else z0 + 3.0)
            m = (loc[:, 0] > x0 + 0.08) & (loc[:, 0] < x1 - 0.08) & (loc[:, 1] > y0 + 0.08) & (loc[:, 1] < y1 - 0.08) & (loc[:, 2] > z0 - 0.05) & (loc[:, 2] < z1 - 0.1)
            n = int(m.sum()); eyes_ = len({int(i) // len(dirs) for i in ri[m]})
            rep.append(dict(name=r["name"], lv=r["lv"], hits=n, seen_from=eyes_, share=round(eyes_ / max(1, len(E)), 2)))
        allrep[bid] = dict(eyes=len(E), rooms=rep)
        nl = len(lz)
        fig, axs = plt.subplots(1, nl, figsize=(6.5 * nl, 6.5))
        axs = np.atleast_1d(axs)
        for i, ax in enumerate(axs):
            z0 = lz[i]; z1 = lz[i + 1] if i + 1 < nl else z0 + 3.0
            ax.add_patch(plt.Polygon(poly, fill=False, ec="k", lw=2))
            for r in rooms:
                if r["lv"] != i: continue
                x0, y0, x1, y1 = r["rect"]
                rr = next(q for q in rep if q["name"] == r["name"] and q["lv"] == i)
                ax.add_patch(plt.Rectangle((x0, y0), x1 - x0, y1 - y0, fill=False, ec="#888", lw=0.8))
                ax.text((x0 + x1) / 2, (y0 + y1) / 2, f'{r["name"]}\n보임 {int(rr["share"] * 100)}%', ha="center", va="center", fontsize=7)
            m = (loc[:, 2] > z0 - 0.05) & (loc[:, 2] < z1 - 0.05)
            ax.scatter(loc[m, 0], loc[m, 1], s=1, c=loc[m, 2] - z0, cmap="viridis", alpha=0.25, vmin=0, vmax=3)
            for _, e in E:
                if z0 - 0.3 <= e[2] - EYE <= z1 - 0.3: ax.plot(e[0], e[1], "r.", ms=3)
            ax.set_aspect("equal"); ax.set_xlim(bb[0], bb[2]); ax.set_ylim(bb[1], bb[3])
            ax.set_title(f"{bid} {i + 1}F (z {z0}) — 점 = 길에서 보이는 면(색 = 높이)", fontsize=9)
        plt.tight_layout(); plt.savefig(os.path.join(outd, f"sight_{bid}.png"), dpi=90); plt.close()
        print(bid, "eyes", len(E), "hits", len(loc), [(q["name"], q["share"]) for q in rep])
    json.dump(allrep, open(os.path.join(outd, "sight.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
