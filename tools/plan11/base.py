"""v11 바탕: 실제 동네 한 구간(오노미치 역 뒤 비탈)의 땅·길·집·선로를 그대로 뽑아 우리 좌표로 옮김.
python3 base.py <realtown 설정 json> <받은 원자료 폴더> OUT/base.json [x0,x1,y0,y1]
우리 좌표: 구간 남서 모서리 = (0, 0), x 동, y 북, z 위(m, 바다 0). 땅 = 국토지리원 5 m DEM 을 1 m 격자로 부드럽게 다시 뽑음.
길 = OSM(steps → stair, 차도 → road, 나머지 lane), 집 = 국토지리원 건물 윤곽. 원자료는 tools/realtown/fetch.py 로 받음.
출처 표기: 국토지리원(地理院タイル), © OpenStreetMap contributors (ODbL).
"""
import sys, os, json
import numpy as np
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__))
BOX_B = (280.0, 620.0, 360.0, 660.0)

def main():
    cfg, raw, out = sys.argv[1:4]
    box = tuple(float(v) for v in sys.argv[4].split(",")) if len(sys.argv) > 4 else BOX_B
    sys.path.insert(0, os.environ.get("REALTOWN", os.path.join(HERE, "..", "realtown")))
    from common import Town, ROAD, LANE, width_of
    T = Town(cfg, raw); x0, x1, y0, y1 = box; M = 40.0            # 둘레 40 m 는 배경용으로 같이 뽑음
    xs, ys, H5 = T.grid(5.0, x0 - M, y0 - M, x1 + M, y1 + M)
    H = ndimage.zoom(H5, 5, order=3, mode="nearest")[: (len(ys) - 1) * 5 + 1, : (len(xs) - 1) * 5 + 1]
    H = ndimage.gaussian_filter(H, 1.2)
    def L(p): return [[round(float(a - x0), 2), round(float(b - y0), 2)] for a, b in p]
    def inside(p): return p[:, 0].max() > x0 - M and p[:, 0].min() < x1 + M and p[:, 1].max() > y0 - M and p[:, 1].min() < y1 + M
    B = []
    for b in T.buildings():
        p = np.asarray(b["poly"])
        if inside(p): B.append(dict(id=b["id"], poly=L(p), ft=b.get("ft")))
    P = []; R = []; O = []
    for w in T.osm_ways():
        t = w["tags"]; p = w["pts"]
        if not inside(p): continue
        h = t.get("highway")
        if t.get("railway") == "rail": R.append(dict(id=w["id"], pts=L(p), tags=t))
        elif h and (h in ROAD or h in LANE):
            P.append(dict(id=w["id"], kind="stair" if h == "steps" else "road" if h in ROAD else "lane", highway=h, pts=L(p), w=width_of(t),
                          bridge=t.get("bridge"), tunnel=t.get("tunnel"), covered=t.get("covered"), name=t.get("name")))
        elif any(k in t for k in ("landuse", "leisure", "amenity", "natural", "waterway", "barrier", "man_made", "historic")) and "building" not in t:
            O.append(dict(id=w["id"], pts=L(p), tags=t))
    J = dict(name=T.C["title"], box_src=list(box), margin=M, size=[x1 - x0, y1 - y0],
             dem=dict(x0=-M, y0=-M, S=1.0, shape=list(H.shape)), paths=P, rails=R, buildings=B, others=O,
             source="국토지리원 DEM5m·건물 벡터타일(地理院タイル), © OpenStreetMap contributors (ODbL)")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    json.dump(J, open(out, "w"), ensure_ascii=False); np.savez_compressed(out.replace(".json", "_dem.npz"), H=H.astype(np.float32))
    print("[plan11] 바탕", out, "집", len(B), "길", len(P), "선로", len(R), "높이", round(float(H.min()), 1), "~", round(float(H.max()), 1))

if __name__ == "__main__":
    main()
