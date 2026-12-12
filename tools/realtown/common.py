"""realtown 공통: 받은 자료(fetch.py 결과)를 평면 좌표(m, 동 x·북 y, 원점 = 설정 범위 남서 모서리)로 읽기."""
import json, math, xml.etree.ElementTree as ET
import numpy as np
from pyproj import Transformer
from scipy import ndimage

ROAD = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential", "living_street",
        "motorway_link", "trunk_link", "primary_link", "secondary_link", "tertiary_link"}
LANE = {"footway", "path", "pedestrian", "service", "track", "steps", "cycleway", "corridor"}

class Town:
    def __init__(self, cfg_path, raw):
        self.C = json.load(open(cfg_path)); self.raw = raw
        self.T = Transformer.from_crs(4326, self.C["epsg"], always_xy=True)
        self.Ti = Transformer.from_crs(self.C["epsg"], 4326, always_xy=True)
        bb = self.C["bbox_lonlat"]
        xs, ys = self.T.transform([bb[0], bb[2], bb[0], bb[2]], [bb[1], bb[1], bb[3], bb[3]])
        self.ox, self.oy = min(xs), min(ys)
        self.W, self.H = max(xs) - self.ox, max(ys) - self.oy
        d = np.load(f"{raw}/dem.npz"); self.dm = {k: float(d[k]) for k in ["z", "x0", "y0"]}; self.D = d["H"].astype(np.float64)

    def xy(self, lon, lat):
        x, y = self.T.transform(lon, lat); return np.asarray(x) - self.ox, np.asarray(y) - self.oy

    def lonlat(self, x, y):
        return self.Ti.transform(np.asarray(x) + self.ox, np.asarray(y) + self.oy)

    def merc_px(self, lon, lat, z, x0, y0):
        n = 2 ** z; lon = np.asarray(lon); lat = np.asarray(lat)
        return (lon + 180) / 360 * n * 256 - x0 * 256, (1 - np.arcsinh(np.tan(np.radians(lat))) / np.pi) / 2 * n * 256 - y0 * 256

    def z(self, x, y):
        """평면 좌표 → 땅 높이(국토지리원 5 m DEM 타일, 쌍선형)."""
        lon, lat = self.lonlat(x, y); px, py = self.merc_px(lon, lat, int(self.dm["z"]), self.dm["x0"], self.dm["y0"])
        return ndimage.map_coordinates(self.D, [np.asarray(py) - 0.5, np.asarray(px) - 0.5], order=1, mode="nearest")

    def grid(self, S, x0=0.0, y0=0.0, x1=None, y1=None):
        x1 = self.W if x1 is None else x1; y1 = self.H if y1 is None else y1
        xs = np.arange(x0, x1 + 1e-6, S); ys = np.arange(y0, y1 + 1e-6, S)
        X, Y = np.meshgrid(xs, ys); return xs, ys, self.z(X, Y)

    def buildings(self):
        out = []
        for i, f in enumerate(json.load(open(f"{self.raw}/buildings.geojson"))["features"]):
            ring = f["geometry"]["coordinates"][0]; x, y = self.xy([p[0] for p in ring], [p[1] for p in ring])
            out.append(dict(id=f"B{i}", poly=np.c_[x, y].round(2).tolist(), ft=f["properties"].get("ftCode")))
        return out

    def osm_ways(self):
        r = ET.parse(f"{self.raw}/osm.xml").getroot(); N = {n.get("id"): (float(n.get("lon")), float(n.get("lat"))) for n in r.iter("node")}
        out = []
        for w in r.iter("way"):
            t = {x.get("k"): x.get("v") for x in w.iter("tag")}
            ll = [N[n.get("ref")] for n in w.iter("nd") if n.get("ref") in N]
            if len(ll) < 2: continue
            x, y = self.xy([p[0] for p in ll], [p[1] for p in ll])
            out.append(dict(id="w" + w.get("id"), tags=t, pts=np.c_[x, y]))
        return out

def width_of(t):
    for k in ("width", "est_width"):
        v = t.get(k)
        if v:
            try: return float(v.replace("m", "").strip())
            except ValueError: pass
    return None
