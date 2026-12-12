"""실제 동네 공개 자료 받기(동네 설정 json 하나로).
python3 tools/realtown/fetch.py tools/realtown/<동네>/config.json OUT
받는 것(국토지리원 타일·OSM, 출처는 OUT/SOURCES.md):
  dem/  dem5a_png 15 (없으면 dem5b·dem5c·dem 10 m) → dem.npz (위경도 격자 그대로)
  bld/  experimental_bvmap 16 의 building 층 → buildings.geojson (타일 경계 조각 이어 붙임)
  photo/ seamlessphoto 18 → photo.jpg + photo.json(위경도 범위)
  osm.xml  api.openstreetmap.org map
"""
import sys, os, json, math, urllib.request, io, time
import numpy as np
from PIL import Image

UA = {"User-Agent": "realtown-reference/0.1"}

def get(url, fn):
    if os.path.exists(fn): return open(fn, "rb").read()
    for k in range(4):
        try:
            r = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60); b = r.read(); break
        except urllib.error.HTTPError as e:
            if e.code == 404: b = b""; break
            time.sleep(2 ** k)
        except Exception:
            time.sleep(2 ** k)
    else:
        raise RuntimeError(url)
    os.makedirs(os.path.dirname(fn), exist_ok=True); open(fn, "wb").write(b); return b

def tile(lon, lat, z):
    n = 2 ** z; return (lon + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n

def lonlat(x, y, z):
    n = 2 ** z; return x / n * 360 - 180, math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * y / n))))

def trange(bb, z, pad=0):
    x0, y1 = tile(bb[0], bb[1], z); x1, y0 = tile(bb[2], bb[3], z)
    return range(int(x0) - pad, int(x1) + 1 + pad), range(int(y0) - pad, int(y1) + 1 + pad)

def mosaic(bb, z, kind, out, pad=0):
    xs, ys = trange(bb, z, pad); im = None
    for i, x in enumerate(xs):
        for j, y in enumerate(ys):
            b = get(f"https://cyberjapandata.gsi.go.jp/xyz/{kind}/{z}/{x}/{y}.{'jpg' if 'photo' in kind else 'png'}", f"{out}/{kind}/{z}_{x}_{y}")
            if im is None: im = Image.new("RGB", (256 * len(xs), 256 * len(ys)), (0, 0, 0) if "png" in kind else (90, 90, 90))
            if b: im.paste(Image.open(io.BytesIO(b)).convert("RGB"), (256 * i, 256 * j))
    lo0, la1 = lonlat(xs.start, ys.start, z); lo1, la0 = lonlat(xs.stop, ys.stop, z)
    return im, dict(z=z, x0=xs.start, y0=ys.start, lon0=lo0, lon1=lo1, lat0=la0, lat1=la1, w=im.width, h=im.height)

def dem(bb, out):
    best = None
    for kind in ["dem5a_png", "dem5b_png", "dem5c_png"]:
        im, m = mosaic(bb, 15, kind, out, pad=1)
        a = np.asarray(im).astype(np.int64); v = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
        h = np.where(v == 2 ** 23, np.nan, np.where(v > 2 ** 23, (v - 2 ** 24) * 0.01, v * 0.01))
        if best is None: best = h
        else: best = np.where(np.isnan(best), h, best)
    print("[realtown] DEM 빈칸 %", round(100 * np.isnan(best).mean(), 2))
    np.savez_compressed(f"{out}/dem.npz", H=best.astype(np.float32), **{k: v for k, v in m.items()})

def buildings(bb, out):
    import mapbox_vector_tile
    xs, ys = trange(bb, 16, pad=1); feats = []
    for x in xs:
        for y in ys:
            b = get(f"https://cyberjapandata.gsi.go.jp/xyz/experimental_bvmap/16/{x}/{y}.pbf", f"{out}/bvmap/16_{x}_{y}")
            if not b: continue
            d = mapbox_vector_tile.decode(b)
            L = d.get("building")
            if not L: continue
            ext = L.get("extent", 4096)
            for f in L["features"]:
                g = f["geometry"]
                polys = [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"] if g["type"] == "MultiPolygon" else []
                for P in polys:
                    rings = []
                    for ring in P:
                        # mapbox_vector_tile 은 y 를 아래가 0 으로 뒤집어 줌(y_coord_down 기본 False)
                        rings.append([list(lonlat(x + px / ext, y + 1 - py / ext, 16)) for px, py in ring])
                    feats.append(dict(type="Feature", properties=dict(f.get("properties", {}), tile=f"{x}_{y}"), geometry=dict(type="Polygon", coordinates=rings)))
    # 타일 경계에서 잘린 조각 이어 붙이기: 조각마다 제 타일 네모로 자른 뒤(버퍼 겹침 없앰),
    # 이웃 타일 조각과 경계선을 0.2 m 넘게 같이 쓰면 하나로 합침(붙어 있는 다른 집은 안 합침)
    from shapely.geometry import shape, mapping, box as sbox
    from shapely.strtree import STRtree
    G = []; TB = []
    for f in feats:
        x, y = map(int, f["properties"]["tile"].split("_")); lo0, la1 = lonlat(x, y, 16); lo1, la0 = lonlat(x + 1, y + 1, 16)
        tb = sbox(lo0, la0, lo1, la1); G.append(shape(f["geometry"]).buffer(0).intersection(tb)); TB.append(tb)
    par = list(range(len(G)))
    def root(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    tree = STRtree(G); nm = 0
    for i, g in enumerate(G):
        if g.is_empty: continue
        for j in tree.query(g.buffer(1e-7)):
            if j <= i or feats[j]["properties"]["tile"] == feats[i]["properties"]["tile"] or G[j].is_empty: continue
            line = TB[i].boundary.intersection(TB[j].boundary)
            sh = g.buffer(1e-7).intersection(G[j].buffer(1e-7)).intersection(line.buffer(1e-7))
            if sh.length * 111000 > 0.4 or (not sh.is_empty and sh.area > 0 and math.sqrt(sh.area) * 111000 > 0.05):
                par[root(j)] = root(i); nm += 1
    groups = {}
    for i in range(len(G)):
        if not G[i].is_empty: groups.setdefault(root(i), []).append(i)
    from shapely.ops import unary_union
    out_f = []
    for r, ids in groups.items():
        g = unary_union([G[i].buffer(1e-7) for i in ids]).buffer(-1e-7) if len(ids) > 1 else G[ids[0]]
        for gg in getattr(g, "geoms", [g]):
            if gg.area > 0: out_f.append(dict(type="Feature", properties=dict(feats[ids[0]]["properties"], parts=len(ids)), geometry=mapping(gg)))
    E = [1] * nm; merged = groups
    # 범위 안만
    from shapely.geometry import box
    B = box(bb[0] - 0.001, bb[1] - 0.001, bb[2] + 0.001, bb[3] + 0.001)
    out_f = [f for f in out_f if shape(f["geometry"]).intersects(B)]
    json.dump(dict(type="FeatureCollection", features=out_f), open(f"{out}/buildings.geojson", "w"))
    print("[realtown] 건물", len(out_f), "(타일 경계 이음", len(E), ")")

def main():
    C = json.load(open(sys.argv[1])); out = sys.argv[2]; os.makedirs(out, exist_ok=True); bb = C["bbox_lonlat"]
    dem(bb, out)
    buildings(bb, out)
    im, m = mosaic(bb, 18, "seamlessphoto", out)
    im.save(f"{out}/photo.jpg", quality=90); json.dump(m, open(f"{out}/photo.json", "w")); print("[realtown] 사진", im.size)
    p = 0.0007
    get(f"https://api.openstreetmap.org/api/0.6/map?bbox={bb[0]-p},{bb[1]-p},{bb[2]+p},{bb[3]+p}", f"{out}/osm.xml")
    open(f"{out}/SOURCES.md", "w").write(SOURCES)
    print("[realtown] 끝", out)

SOURCES = """# 출처
- 땅 높이: 国土地理院 基盤地図情報 数値標高モデル 5 m(dem5a/5b/5c 타일) — 「出典：国土地理院」 https://maps.gsi.go.jp/development/ichiran.html
- 건물 윤곽: 国土地理院 ベクトルタイル提供実験(experimental_bvmap) building 층 — 「出典：国土地理院ベクトルタイル」
- 항공사진: 国土地理院 シームレス空中写真(seamlessphoto) — 「出典：国土地理院」
- 길·계단: © OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright
국토지리원 타일은 국토지리원 콘텐츠 이용 규약(CC BY 4.0 호환)에 따라 출처 표시. 참고용(게임 데이터에 그대로 넣지 않음).
"""

if __name__ == "__main__":
    main()
