"""실제 동네 → 땅 층 비교용 town.json(tools/land10/metrics.py 꼴).
python3 tools/realtown/town_json.py tools/realtown/<동네>/config.json RAW OUTDIR
설정 json 의 "zones": {"이름": [x0, x1, y0, y1]} (m, 평면 좌표 원점 = 범위 남서, 북 y+) 마다 town_<동네>_<이름>.json.
DEM 은 5 m 격자로 다시 뽑음(구역 둘레 10 m 여유), 길 = OSM highway(steps → stair, 차도 → road, 나머지 lane), 폭 = width 태그.
"""
import sys, os, json
import numpy as np
from common import Town, ROAD, LANE, width_of

def main():
    cfg, raw, out = sys.argv[1:4]; T = Town(cfg, raw); os.makedirs(out, exist_ok=True)
    B = T.buildings(); Wy = T.osm_ways(); short = T.C.get("short", T.C["name"])
    for zn, (x0, x1, y0, y1) in T.C["zones"].items():
        m = 10.0; xs, ys, H = T.grid(5.0, x0 - m, y0 - m, x1 + m, y1 + m)
        paths = []
        for w in Wy:
            h = w["tags"].get("highway")
            if not h or (h not in ROAD and h not in LANE): continue
            p = w["pts"]
            if p[:, 0].max() < x0 - 5 or p[:, 0].min() > x1 + 5 or p[:, 1].max() < y0 - 5 or p[:, 1].min() > y1 + 5: continue
            z = T.z(p[:, 0], p[:, 1])
            paths.append(dict(id=w["id"], kind="stair" if h == "steps" else "road" if h in ROAD else "lane",
                              pts=np.c_[p, z].round(2).tolist(), w=width_of(w["tags"]), highway=h))
        bl = []
        for b in B:
            p = np.asarray(b["poly"])
            if p[:, 0].max() < x0 - 5 or p[:, 0].min() > x1 + 5 or p[:, 1].max() < y0 - 5 or p[:, 1].min() > y1 + 5: continue
            bl.append(dict(id=b["id"], poly=b["poly"]))
        J = dict(name=f"{T.C['title']} · {zn}", box=[x0, x1, y0, y1], crs=f"EPSG:{T.C['epsg']} 원점({T.ox:.2f},{T.oy:.2f}) 북 y+",
                 dem=dict(x0=float(xs[0]), y0=float(ys[0]), S=5.0, H=H.round(2).tolist()), paths=paths, buildings=bl,
                 source="국토지리원 DEM5m·건물 벡터타일, © OpenStreetMap contributors (ODbL)")
        fn = f"{out}/town_{short}_{zn}.json"; json.dump(J, open(fn, "w"), ensure_ascii=False)
        print("[realtown]", fn, "길", len(paths), "집", len(bl), "높이", round(H.min(), 1), "~", round(H.max(), 1))

if __name__ == "__main__":
    main()
