"""국토지리원 벡터타일(experimental_bvmap 16, 1:2500 도시계획 기본도)에서 건물 말고 나머지 선을 뽑음:
길 가장자리(2201 도로 가장자리·2203·2221 보도 없는 좁은 길·2223·2411 돌계단), 물(5201·5203 물가선, 5301 한 줄 개울·도랑), 구조물(structurel), 선로.
python3 gsi_lines.py <realtown 설정 json> <받은 원자료 폴더> OUT.json [x0,x1,y0,y1]   → {층: {ftCode: [[ [x,y],… ], …]}} (우리 좌표)
"""
import sys, os, json, glob, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
def lonlat(x, y, z):
    n = 2 ** z; return x / n * 360 - 180, math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * y / n))))
def main():
    import mapbox_vector_tile
    cfg, raw, out = sys.argv[1:4]; box = tuple(float(v) for v in sys.argv[4].split(",")) if len(sys.argv) > 4 else (280.0, 620.0, 360.0, 660.0)
    sys.path.insert(0, os.environ.get("REALTOWN", os.path.join(HERE, "..", "realtown")))
    from common import Town
    T = Town(cfg, raw); x0, x1, y0, y1 = box; M = 40.0; R = {}
    for f in sorted(glob.glob(f"{raw}/bvmap/16_*")):
        b = open(f, "rb").read()
        if not b: continue
        _, tx, ty = os.path.basename(f).split("_"); tx, ty = int(tx), int(ty); d = mapbox_vector_tile.decode(b)
        for ln, L in d.items():
            if ln in ("building", "label", "symbol", "contour", "elevation", "boundary", "searoute", "transp"): continue
            ext = L.get("extent", 4096)
            for ft in L["features"]:
                g = ft["geometry"]; t = g["type"]; c = g["coordinates"]
                lines = [c] if t == "LineString" else c if t == "MultiLineString" else [r for r in c] if t == "Polygon" else [r for P in c for r in P] if t == "MultiPolygon" else []
                for ls in lines:
                    a = np.asarray(ls, float)
                    if a.ndim != 2 or len(a) < 2: continue
                    lo = [lonlat(tx + p[0] / ext, ty + 1 - p[1] / ext, 16) for p in a]
                    X, Y = T.xy([p[0] for p in lo], [p[1] for p in lo]); X = X - x0; Y = Y - y0
                    if X.max() < -M or X.min() > x1 - x0 + M or Y.max() < -M or Y.min() > y1 - y0 + M: continue
                    R.setdefault(ln, {}).setdefault(str(ft["properties"].get("ftCode")), []).append(np.c_[X, Y].round(2).tolist())
    json.dump(R, open(out, "w")); print({k: {c: len(v) for c, v in d.items()} for k, d in R.items()})
if __name__ == "__main__":
    main()
