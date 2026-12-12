#!/usr/bin/env python3
"""오노미치(尾道) 비탈 동네 참고 모형 — 게임 마을과 별개.

자료(모두 공개, 출처 표기 필요):
  - 땅 높이: 국토지리원(国土地理院) 標高タイル dem5a (5 m, 항공 레이저)
  - 건물 윤곽: 국토지리원 ベクトルタイル experimental_bvmap (基盤地図情報 2500 수준)
  - 항공사진: 국토지리원 シームレス空中写真 seamlessphoto z18 (약 0.5 m)
  - 길·계단·철도: © OpenStreetMap contributors (ODbL)

순서: fetch.py 로 타일·OSM 받기 → 이 파일 → out/ 에 glb·높이·사진·지표.
좌표: 평면직각좌표 III계(EPSG:6671) m, 원점 O(34.4080N,133.1975E) 빼서 x 동+, y 북+.
glb 는 Y 위, X 동, Z = -북 (Godot 와 같음).
"""
import json, math, os, sys, re, struct
import xml.etree.ElementTree as ET
import numpy as np
from PIL import Image, ImageDraw
from pyproj import Transformer
from scipy import ndimage
import mapbox_vector_tile as mvt
from shapely.geometry import Polygon, MultiPolygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import prepared

SRC = sys.argv[1] if len(sys.argv) > 1 else '/tmp/ono'
OUT = sys.argv[2] if len(sys.argv) > 2 else '/tmp/ono/out'
os.makedirs(OUT, exist_ok=True)

# 동네 설정: 셋째 인자로 json {"origin":[lat,lon], "box":[x0,x1,y0,y1], "epsg":6671} 을 주면 덮어씀
CFG = json.load(open(sys.argv[3])) if len(sys.argv) > 3 else {}
LAT0, LON0 = CFG.get('origin', [34.4080, 133.1975])
X0, X1, Y0, Y1 = CFG.get('box', [-560, 760, -500, 600])      # 모형 범위(m)
EPSG = CFG.get('epsg', 6671)
G = 2.0                                     # 땅 그물 간격(m)
R = 1.0                                     # 계산용 높이 격자(m)
rng = np.random.default_rng(7)

T = Transformer.from_crs(4326, EPSG, always_xy=True)
TI = Transformer.from_crs(EPSG, 4326, always_xy=True)
OX, OY = T.transform(LON0, LAT0)

def to_local(lon, lat):
    e, n = T.transform(lon, lat)
    return np.asarray(e) - OX, np.asarray(n) - OY

def to_lonlat(x, y):
    return TI.transform(np.asarray(x) + OX, np.asarray(y) + OY)

def merc_px(lon, lat, z):
    n = 2 ** z * 256
    lat = np.radians(lat)
    return (np.asarray(lon) + 180) / 360 * n, (1 - np.arcsinh(np.tan(lat)) / math.pi) / 2 * n

# ---------------------------------------------------------------- 땅 높이
def load_dem():
    z = 15
    fs = [f for f in os.listdir(f'{SRC}/tiles/dem') if re.match(r'15_\d+_\d+\.png$', f)]
    xs = sorted({int(f.split('_')[1]) for f in fs}); ys = sorted({int(f.split('_')[2][:-4]) for f in fs})
    big = np.full((256 * len(ys), 256 * len(xs)), np.nan)
    for i, tx in enumerate(xs):
        for j, ty in enumerate(ys):
            if not os.path.exists(f'{SRC}/tiles/dem/{z}_{tx}_{ty}.png'):
                continue
            a = np.array(Image.open(f'{SRC}/tiles/dem/{z}_{tx}_{ty}.png').convert('RGB')).astype(np.int64)
            v = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
            h = np.where(v < 2 ** 23, v, v - 2 ** 24) * 0.01
            big[j*256:(j+1)*256, i*256:(i+1)*256] = np.where(v == 2 ** 23, np.nan, h)
    water = np.isnan(big)
    # 큰 물(바다)만 물로: 작은 구멍은 이웃 값으로 메움
    lab, n = ndimage.label(water)
    sizes = ndimage.sum(water, lab, range(1, n + 1))
    sea = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 400])
    idx = ndimage.distance_transform_edt(water, return_distances=False, return_indices=True)
    filled = big[tuple(idx)]
    filled[sea] = -2.0
    return filled, sea, xs[0] * 256, ys[0] * 256, z

def sample(arr, px, py, order=1):
    return ndimage.map_coordinates(arr, [py, px], order=order, mode='nearest')

dem, sea, PX0, PY0, DZ = load_dem()
nx = int((X1 - X0) / R) + 1; ny = int((Y1 - Y0) / R) + 1
gx = X0 + np.arange(nx) * R; gy = Y1 - np.arange(ny) * R          # 행 = 북 → 남
GX, GY = np.meshgrid(gx, gy)
lon, lat = to_lonlat(GX, GY)
mx, my = merc_px(lon, lat, DZ)
H0 = sample(dem, mx - PX0 - 0.5, my - PY0 - 0.5, order=3)
SEA = sample(sea.astype(float), mx - PX0 - 0.5, my - PY0 - 0.5) > 0.5
H0 = ndimage.gaussian_filter(H0, 1.0)
H0[SEA] = -2.0
print('[ono] 높이', H0.shape, round(float(H0.min()), 1), round(float(H0.max()), 1))

def grid_idx(x, y):
    return (Y1 - y) / R, (x - X0) / R            # (행, 열) 실수

def h_at(H, x, y):
    sc = np.ndim(x) == 0
    r, c = grid_idx(np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(y, float)))
    out = ndimage.map_coordinates(H, [r, c], order=1, mode='nearest')
    return out[0] if sc else out

def raster(polys, shape=(ny, nx)):
    """다각형들을 1 m 격자에 칠함 → 각 칸의 다각형 번호(+1)."""
    img = Image.new('I', (shape[1], shape[0]), 0)
    d = ImageDraw.Draw(img)
    for i, p in enumerate(polys):
        for g in (p.geoms if isinstance(p, MultiPolygon) else [p]):
            pts = [((x - X0) / R, (Y1 - y) / R) for x, y in g.exterior.coords]
            if len(pts) >= 3:
                d.polygon(pts, fill=i + 1)
    return np.array(img)

# ---------------------------------------------------------------- 항공사진
def build_ortho(res=0.5):
    z = 18
    files = [f for f in os.listdir(f'{SRC}/tiles/photo') if f.endswith('.jpg')]
    xs = sorted({int(f.split('_')[1]) for f in files}); ys = sorted({int(f.split('_')[2].split('.')[0]) for f in files})
    W = (xs[-1] - xs[0] + 1) * 256; Hh = (ys[-1] - ys[0] + 1) * 256
    mos = Image.new('RGB', (W, Hh), (90, 90, 90))
    for f in files:
        tx = int(f.split('_')[1]); ty = int(f.split('_')[2].split('.')[0])
        try:
            mos.paste(Image.open(f'{SRC}/tiles/photo/{f}').convert('RGB'), ((tx - xs[0]) * 256, (ty - ys[0]) * 256))
        except Exception:
            pass
    m = np.asarray(mos).astype(np.float32)
    ow = int((X1 - X0) / res); oh = int((Y1 - Y0) / res)
    ox = X0 + (np.arange(ow) + 0.5) * res; oy = Y1 - (np.arange(oh) + 0.5) * res
    OXg, OYg = np.meshgrid(ox, oy)
    lo, la = to_lonlat(OXg, OYg)
    px, py = merc_px(lo, la, z)
    px -= xs[0] * 256 + 0.5; py -= ys[0] * 256 + 0.5
    out = np.stack([ndimage.map_coordinates(m[..., k], [py, px], order=1) for k in range(3)], -1)
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    img.save(f'{OUT}/ortho.jpg', quality=85)
    return img

ortho = build_ortho()
print('[ono] 사진', ortho.size)

# ---------------------------------------------------------------- 건물
def load_buildings():
    z = 16; pieces = []
    for f in sorted(os.listdir(f'{SRC}/tiles/bv')):
        _, tx, ty = f[:-4].split('_'); tx = int(tx); ty = int(ty)
        d = mvt.decode(open(f'{SRC}/tiles/bv/{f}', 'rb').read())
        if 'building' not in d:
            continue
        ext = d['building']['extent']
        for ft in d['building']['features']:
            g = ft['geometry']
            if g['type'] not in ('Polygon', 'MultiPolygon'):
                continue
            polys = [g['coordinates']] if g['type'] == 'Polygon' else g['coordinates']
            for pc in polys:
                ring = np.array(pc[0], float)
                if ring.ndim != 2 or len(ring) < 3:
                    continue
                # 벡터 타일 y 는 아래가 0 (mapbox_vector_tile 기본) → 위로 뒤집힌 값
                fx = tx + ring[:, 0] / ext; fy = ty + 1 - ring[:, 1] / ext
                n = 2 ** z
                lo = fx / n * 360 - 180
                la = np.degrees(np.arctan(np.sinh(math.pi * (1 - 2 * fy / n))))
                x, y = to_local(lo, la)
                p = Polygon(np.c_[x, y]).buffer(0)
                if p.is_empty or p.area < 4:
                    continue
                edge = (ring[:, 0] <= 0.5).any() or (ring[:, 0] >= ext - 0.5).any() or (ring[:, 1] <= 0.5).any() or (ring[:, 1] >= ext - 0.5).any()
                pieces.append((p, ft['properties'].get('ftCode', 3101), edge))
    # 타일 경계에서 잘린 조각만 다시 붙임
    keep = [(p, c) for p, c, e in pieces if not e]
    edge = [(p, c) for p, c, e in pieces if e]
    if edge:
        u = unary_union([p.buffer(0.05) for p, _ in edge])
        for g in (u.geoms if hasattr(u, 'geoms') else [u]):
            g = g.buffer(-0.05)
            if g.area < 4:
                continue
            code = next((c for p, c in edge if p.intersects(g)), 3101)
            for gg in (g.geoms if hasattr(g, 'geoms') else [g]):
                keep.append((gg, code))
    area = box(X0 + 5, Y0 + 5, X1 - 5, Y1 - 5)
    return [(p.simplify(0.15), c) for p, c in keep if area.contains(p.centroid)]

blds = load_buildings()
print('[ono] 건물', len(blds))

# ---------------------------------------------------------------- OSM
def load_osm():
    root = ET.parse(f'{SRC}/src/osm.xml').getroot()
    nodes = {n.get('id'): (float(n.get('lon')), float(n.get('lat'))) for n in root.iter('node')}
    ways = []
    for w in root.iter('way'):
        tags = {t.get('k'): t.get('v') for t in w.iter('tag')}
        ref = [nodes[nd.get('ref')] for nd in w.iter('nd') if nd.get('ref') in nodes]
        if len(ref) < 2:
            continue
        a = np.array(ref); x, y = to_local(a[:, 0], a[:, 1])
        ways.append((tags, np.c_[x, y]))
    return ways

ways = load_osm()
WIDTH = {'trunk': 9, 'primary': 8, 'secondary': 7, 'tertiary': 6, 'tertiary_link': 5, 'unclassified': 4.5,
         'residential': 4, 'service': 3, 'pedestrian': 4, 'living_street': 3.5, 'footway': 1.6, 'path': 1.3,
         'steps': 1.4, 'cycleway': 2, 'corridor': 1.5}
roads = []
for tags, pts in ways:
    hw = tags.get('highway')
    if hw in WIDTH and tags.get('area') != 'yes':
        w = WIDTH[hw]
        try:
            w = float(re.sub('[^0-9.]', '', tags.get('width', '')) or w)
        except ValueError:
            pass
        lvl = tags.get('layer', '0'); br = tags.get('bridge') == 'yes'; tn = tags.get('tunnel') == 'yes'
        roads.append(dict(kind=hw, w=w, pts=pts, bridge=br, tunnel=tn, name=tags.get('name', '')))
rails = [pts for tags, pts in ways if tags.get('railway') in ('rail',) ]
osm_bld = [(Polygon(pts), tags) for tags, pts in ways if 'building' in tags and len(pts) >= 4]
print('[ono] 길', len(roads), '철도', len(rails), 'OSM 건물', len(osm_bld))

# ---------------------------------------------------------------- 단(집 자리) 깎기
H = H0.copy()
blds.sort(key=lambda b: -b[0].area)
lab = raster([p for p, _ in blds])
info = []
for i, (p, code) in enumerate(blds):
    m = lab == i + 1
    if m.sum() == 0:
        r, c = grid_idx(p.centroid.x, p.centroid.y); m = np.zeros_like(lab, bool); m[int(r), int(c)] = True
    vals = H0[m]
    pad = float(np.median(vals))
    gmin = float(vals.min()); gmax = float(vals.max())
    if pad > -1:
        H[m] = pad
    info.append(dict(pad=pad, gmin=gmin, gmax=gmax, cells=int(m.sum())))
BMASK = lab > 0

# 길 띠: 원래 땅 그대로(집 단이 길을 먹지 않게) + 높이표
road_polys = []
for rd in roads:
    if rd['tunnel']:
        continue
    road_polys.append(LineString(rd['pts']).buffer(rd['w'] / 2, cap_style=2))
RL = raster(road_polys) > 0
fix = RL & ~BMASK
H[fix] = H0[fix]
H[SEA] = -2.0

# ---------------------------------------------------------------- 집 높이
def storeys(p, code, tags):
    a = p.area
    if tags and tags.get('building:levels'):
        try:
            return max(1, int(float(tags['building:levels'])))
        except ValueError:
            pass
    if code == 3111:
        return 1
    if code == 3103:
        return 8
    if code == 3102:
        return int(np.clip(round(2 + a / 250 + rng.random()), 3, 7))
    if a < 22:
        return 1
    return 1 if rng.random() < (0.35 if a < 60 else 0.12) else 2

osm_prep = [(prepared.prep(pp), pp, t) for pp, t in osm_bld if pp.is_valid]
WALLS = [(196, 188, 172), (178, 172, 160), (104, 80, 62), (84, 68, 55), (150, 146, 138), (128, 128, 124), (186, 180, 168), (122, 98, 76), (160, 150, 132)]

# ---------------------------------------------------------------- 그물 만들기
class Mesh:
    def __init__(s): s.v = []; s.n = []; s.uv = []; s.c = []; s.i = []
    def add(s, verts, tris, cols=None, uvs=None, normals=None):
        b = sum(len(x) for x in s.v)
        s.v.append(np.asarray(verts, np.float32)); s.i.append(np.asarray(tris, np.int64) + b)
        if cols is not None: s.c.append(np.asarray(cols, np.float32))
        if uvs is not None: s.uv.append(np.asarray(uvs, np.float32))
        if normals is not None: s.n.append(np.asarray(normals, np.float32))
    def arrays(s):
        V = np.concatenate(s.v); I = np.concatenate(s.i).astype(np.uint32)
        C = np.concatenate(s.c) if s.c else None; UV = np.concatenate(s.uv) if s.uv else None
        N = np.concatenate(s.n) if s.n else None
        return V, I, C, UV, N

def ouv(x, y):   # 사진 UV
    return np.c_[(np.asarray(x) - X0) / (X1 - X0), (Y1 - np.asarray(y)) / (Y1 - Y0)]

def G3(x, y, z):  # 설계 → glb (X 동, Y 위, Z 남)
    return np.c_[x, z, -np.asarray(y)]

def flat_normals(V, I):
    """삼각형마다 따로 정점(각진 그림자)."""
    V2 = V[I.reshape(-1)]
    t = V2.reshape(-1, 3, 3)
    nrm = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
    return V2, np.repeat(nrm, 3, 0)

def orient(tris, P, want):
    """삼각형 앞면이 want 쪽을 보게 뒤집음."""
    out = []
    for a, b, c in tris:
        n = np.cross(P[b] - P[a], P[c] - P[a])
        out.append((a, b, c) if np.dot(n, want) >= 0 else (a, c, b))
    return out

walls = Mesh(); roofs = Mesh(); found = Mesh()
stats_b = []
for i, ((p, code), inf) in enumerate(zip(blds, info)):
    c = p.representative_point()
    tags = next((t for pr, pp, t in osm_prep if pr.contains(c)), None)
    st = storeys(p, code, tags)
    fh = 3.2 if code in (3102, 3103) else 2.85
    base = min(inf['gmin'], inf['pad']) - 0.6
    pad = inf['pad']
    eave = pad + 0.45 + st * fh if code != 3111 else pad + 2.6
    col = np.array(WALLS[int(rng.integers(len(WALLS)))] if code == 3101 else ((176, 174, 168) if code == 3102 else (160, 160, 166)), np.float32) / 255
    col = col * (0.9 + 0.2 * rng.random())
    ring = np.array(p.exterior.coords)[:-1]
    if Polygon(ring).exterior.is_ccw is False:
        ring = ring[::-1]
    n = len(ring)
    # 벽: 기초·옹벽(base→바닥 0.45) + 윗벽(바닥→처마, UV = 둘레 거리·바닥 위 높이 → 창)
    fl = pad + 0.45
    vs = []; ts = []; fv_ = []; ft = []; uvs = []; per = 0.0
    for k in range(n):
        a = ring[k]; b = ring[(k + 1) % n]; L = float(np.linalg.norm(b - a))
        q = len(vs)
        vs += [(a[0], a[1], fl), (b[0], b[1], fl), (b[0], b[1], eave), (a[0], a[1], eave)]
        uvs += [(per, 0), (per + L, 0), (per + L, eave - fl), (per, eave - fl)]
        ts += [(q, q + 1, q + 2), (q, q + 2, q + 3)]
        q = len(fv_)
        fv_ += [(a[0], a[1], base), (b[0], b[1], base), (b[0], b[1], fl), (a[0], a[1], fl)]
        ft += [(q, q + 1, q + 2), (q, q + 2, q + 3)]
        per += L
    vs = np.array(vs); fv_ = np.array(fv_)
    walls.add(G3(vs[:, 0], vs[:, 1], vs[:, 2]), ts, cols=np.tile(np.r_[col, (fl % 2.85) / 2.85], (len(vs), 1)))
    fcol = np.array([0.47, 0.46, 0.43]) * (0.85 + 0.25 * rng.random())
    found.add(G3(fv_[:, 0], fv_[:, 1], fv_[:, 2]), ft, cols=np.tile(fcol, (len(fv_), 1)))
    # 지붕: 거의 네모인 목조는 박공, 나머지 평지붕
    rect = p.minimum_rotated_rectangle
    pitched = code == 3101 and p.area / max(rect.area, 1e-6) > 0.82 and p.area < 400
    if pitched:
        rc = np.array(rect.exterior.coords)[:4]
        L0 = np.linalg.norm(rc[1] - rc[0]); L1 = np.linalg.norm(rc[2] - rc[1])
        if L0 < L1:
            rc = np.roll(rc, -1, 0)
        # rc[0]→rc[1] 이 긴 변(용마루 방향)
        u = rc[1] - rc[0]; v = rc[3] - rc[0]
        ov = 0.45
        ue = u / np.linalg.norm(u); ve = v / np.linalg.norm(v)
        A = rc[0] - ue * ov - ve * ov; Bq = rc[1] + ue * ov - ve * ov
        C = rc[2] + ue * ov + ve * ov; D = rc[3] - ue * ov + ve * ov
        half = (np.linalg.norm(v) / 2 + ov)
        rise = half * math.tan(math.radians(24 + 6 * rng.random()))
        M0 = (A + D) / 2; M1 = (Bq + C) / 2
        ez = eave - ov * math.tan(math.radians(26))
        P = np.array([[*A, ez], [*Bq, ez], [*M1, eave + rise], [*M0, eave + rise], [*D, ez], [*C, ez]])
        tri = orient([(0, 1, 2), (0, 2, 3), (4, 3, 2), (4, 2, 5)], P, np.array([0, 0, 1.0]))
        roofs.add(G3(P[:, 0], P[:, 1], P[:, 2]), tri, uvs=ouv(P[:, 0], P[:, 1]))
        # 박공 삼각 벽
        g = np.array([[*rc[0], eave], [*rc[3], eave], [*((rc[0] + rc[3]) / 2), eave + rise]])
        g2 = np.array([[*rc[2], eave], [*rc[1], eave], [*((rc[1] + rc[2]) / 2), eave + rise]])
        for gg, out in ((g, -ue), (g2, ue)):
            walls.add(G3(gg[:, 0], gg[:, 1], gg[:, 2]), orient([(0, 1, 2)], gg, np.r_[out, 0]), cols=np.tile(np.r_[col, 1.0], (3, 1)))
        roof_top = eave + rise
    else:
        par = 0.0 if code == 3101 else 0.35
        tris = []
        try:
            import shapely
            tri_geoms = shapely.delaunay_triangles(p, only_edges=False)
            pts = []
            for t in tri_geoms.geoms:
                if p.buffer(0.01).contains(t.centroid):
                    cc = np.array(t.exterior.coords)[:3]
                    if (cc[1,0]-cc[0,0])*(cc[2,1]-cc[0,1]) - (cc[1,1]-cc[0,1])*(cc[2,0]-cc[0,0]) < 0:
                        cc = cc[::-1]
                    pts.append(cc)
            pts = np.array(pts).reshape(-1, 2)
            zt = np.full(len(pts), eave + 0.05)
            roofs.add(G3(pts[:, 0], pts[:, 1], zt), np.arange(len(pts)).reshape(-1, 3), uvs=ouv(pts[:, 0], pts[:, 1]))
        except Exception as ex:
            print('지붕 실패', ex)
        roof_top = eave + par
    stats_b.append(dict(area=round(p.area, 1), storeys=st, pad=round(pad, 2), base=round(base, 2), code=code))

# ---------------------------------------------------------------- 계단(OSM steps + 20 % 넘는 좁은 길)
stairs = Mesh()
paths = Mesh()
CONC = np.array([0.50, 0.49, 0.46], np.float32); ASP = np.array([0.33, 0.33, 0.34], np.float32)
stair_len = 0.0
def strip(pts, w, col, lift=0.06):
    """길 띠를 땅에 붙여 그림(1 m 마다)."""
    ls = LineString(pts)
    if ls.length < 0.5: return
    ds = np.arange(0, ls.length + 1e-6, 1.0)
    if ds[-1] < ls.length: ds = np.r_[ds, ls.length]
    P = np.array([ls.interpolate(d).coords[0] for d in ds])
    tng = np.gradient(P, axis=0); tng /= np.linalg.norm(tng, axis=1, keepdims=True) + 1e-9
    nrm = np.c_[-tng[:, 1], tng[:, 0]]
    L = P + nrm * w / 2; Rr = P - nrm * w / 2
    zl = h_at(H, L[:, 0], L[:, 1]); zr = h_at(H, Rr[:, 0], Rr[:, 1]); zc = h_at(H, P[:, 0], P[:, 1])
    zl = np.maximum(zl, zc) + lift; zr = np.maximum(zr, zc) + lift
    V = np.r_[np.c_[L, zl], np.c_[Rr, zr]]; k = len(P)
    T = [(a, a + 1, k + a) for a in range(k - 1)] + [(a + 1, k + a + 1, k + a) for a in range(k - 1)]
    paths.add(G3(V[:, 0], V[:, 1], V[:, 2]), T, cols=np.tile(col, (len(V), 1)))

def stair(pts, w):
    """계단: 0.25 m 마다 디딤판, 단 높이 0.16 m, 땅보다 늘 위(옆 치마로 틈 막음)."""
    global stair_len
    ls = LineString(pts)
    if ls.length < 1: return
    ds = np.arange(0, ls.length + 1e-6, 0.25)
    if ds[-1] < ls.length - 0.05: ds = np.r_[ds, ls.length]
    P = np.array([ls.interpolate(d).coords[0] for d in ds])
    tg = np.gradient(P, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True) + 1e-9
    nn_ = np.c_[-tg[:, 1], tg[:, 0]] * (w / 2)
    zc = np.maximum.reduce([h_at(H, P[:, 0], P[:, 1]), h_at(H, *(P + nn_).T), h_at(H, *(P - nn_).T)])
    up = zc[-1] >= zc[0]
    # 오르는 방향으로 단조(되돌아 내려가지 않게) 후 0.16 m 로 끊음
    zm = np.maximum.accumulate(zc) if up else np.maximum.accumulate(zc[::-1])[::-1]
    zq = np.ceil((zm - zm.min()) / 0.16) * 0.16 + zm.min() + 0.04
    stair_len += ls.length
    tops = zq[1:] if up else zq[:-1]
    k = 0
    while k < len(P) - 1:
        j = k
        while j + 1 < len(P) - 1 and abs(tops[j + 1] - tops[k]) < 1e-3 and np.dot(tg[j + 1], tg[k]) > 0.97:
            j += 1
        a, b = P[k], P[j + 1]; topz = tops[k]
        nn = (nn_[k] + nn_[j]) / 2
        gl = min(h_at(H, *(a + nn)), h_at(H, *(b + nn)), h_at(H, *(a - nn)), h_at(H, *(b - nn))) - 0.3
        cs = [a + nn, b + nn, b - nn, a - nn]
        V = np.array([(*c_, topz) for c_ in cs] + [(*c_, gl) for c_ in cs])
        F = [(0, 2, 1), (0, 3, 2), (0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7)]
        stairs.add(G3(V[:, 0], V[:, 1], V[:, 2]), orient_box(F, V), cols=np.tile(CONC, (8, 1)))
        k = j + 1

def orient_box(F, V):
    c = V.mean(0); out = []
    for a, b, c2 in F:
        n = np.cross(V[b] - V[a], V[c2] - V[a]); m = (V[a] + V[b] + V[c2]) / 3 - c
        out.append((a, b, c2) if np.dot(n, m) >= 0 else (a, c2, b))
    return out

for rd in roads:
    if rd['tunnel'] or rd['bridge']:
        continue
    pts = rd['pts']
    if rd['kind'] in ('steps',):
        stair(pts, rd['w']); continue
    if rd['kind'] in ('footway', 'path', 'pedestrian', 'corridor'):
        # 가파른 토막(20 % 넘음)은 계단으로
        ls = LineString(pts)
        segs = []; cur = [pts[0]]
        for a, b in zip(pts[:-1], pts[1:]):
            L = np.linalg.norm(b - a); dz = abs(float(h_at(H0, b[0], b[1]) - h_at(H0, a[0], a[1])))
            steep = L > 0 and dz / L > 0.20
            segs.append((a, b, steep))
        for a, b, steep in segs:
            if steep:
                stair(np.array([a, b]), rd['w'])
            else:
                strip(np.array([a, b]), rd['w'], CONC * 0.95)
    else:
        strip(pts, rd['w'], ASP)
print('[ono] 계단 길이', round(stair_len), 'm')

# 철도: 자갈 띠 + 레일 두 줄
for pts in rails:
    strip(pts, 3.2, np.array([0.42, 0.38, 0.34], np.float32), 0.15)
    ls = LineString(pts)
    for off in (-0.53, 0.53):
        o = ls.parallel_offset(abs(off), 'left' if off > 0 else 'right')
        for g in (o.geoms if hasattr(o, 'geoms') else [o]):
            if g.length > 1:
                strip(np.array(g.coords), 0.12, np.array([0.25, 0.22, 0.2], np.float32), 0.32)

# ---------------------------------------------------------------- 나무(사진이 초록이고 집·길이 아닌 곳)
trees = Mesh()
oa = np.asarray(ortho).astype(np.float32)
step = 7.0
tx = np.arange(X0 + 3, X1 - 3, step); ty = np.arange(Y0 + 3, Y1 - 3, step)
TX, TY = np.meshgrid(tx, ty)
TX = TX + rng.uniform(-2.5, 2.5, TX.shape); TY = TY + rng.uniform(-2.5, 2.5, TY.shape)
pc = ((TX - X0) / 0.5).astype(int).clip(0, oa.shape[1] - 1); pr = ((Y1 - TY) / 0.5).astype(int).clip(0, oa.shape[0] - 1)
rgb = oa[pr, pc]
green = (rgb[..., 1] > rgb[..., 0] * 1.05) & (rgb[..., 1] > rgb[..., 2] * 1.05) & (rgb.sum(-1) < 420)
ri, ci = grid_idx(TX, TY)
ri = ri.astype(int).clip(0, ny - 1); ci = ci.astype(int).clip(0, nx - 1)
ok = green & ~BMASK[ri, ci] & ~RL[ri, ci] & ~SEA[ri, ci]
ntree = 0
for x, y in zip(TX[ok], TY[ok]):
    z = float(h_at(H, x, y)); hgt = 5 + 5 * rng.random(); r = 2.2 + 1.8 * rng.random()
    k = 6; ang = np.linspace(0, 2 * math.pi, k, endpoint=False) + rng.random()
    zc = z + hgt * 0.6; rz = hgt * 0.42
    lo_ = np.c_[x + r * 0.75 * np.cos(ang), y + r * 0.75 * np.sin(ang), np.full(k, zc - rz * 0.55)]
    mid = np.c_[x + r * np.cos(ang + 0.5), y + r * np.sin(ang + 0.5), np.full(k, zc + rz * 0.05)]
    hi_ = np.c_[x + r * 0.6 * np.cos(ang), y + r * 0.6 * np.sin(ang), np.full(k, zc + rz * 0.6)]
    V = np.r_[lo_, mid, hi_, [[x, y, zc + rz], [x, y, zc - rz]]]
    T = []
    for a in range(k):
        b = (a + 1) % k
        T += [(a, b, k + a), (b, k + b, k + a), (k + a, k + b, 2 * k + a), (k + b, 2 * k + b, 2 * k + a),
              (2 * k + a, 2 * k + b, 3 * k), (b, a, 3 * k + 1)]
    gcol = np.array([0.15, 0.22, 0.11]) * (0.75 + 0.5 * rng.random()) + np.array([0.03, 0.0, 0.0]) * rng.random()
    cols = np.tile(gcol, (len(V), 1)); cols[2 * k:3 * k + 1] *= 1.25
    trees.add(G3(V[:, 0], V[:, 1], V[:, 2]), T, cols=cols)
    tr = np.array([[x - 0.18, y, z - 0.5], [x + 0.18, y, z - 0.5], [x, y, zc - rz * 0.4], [x, y - 0.18, z - 0.5], [x, y + 0.18, z - 0.5]])
    trees.add(G3(tr[:, 0], tr[:, 1], tr[:, 2]), [(0, 1, 2), (1, 0, 2), (3, 4, 2), (4, 3, 2)], cols=np.tile([0.22, 0.17, 0.12], (5, 1)))
    ntree += 1
print('[ono] 나무', ntree)

# ---------------------------------------------------------------- 땅 그물(2 m)
st = int(G / R)
Hs = H[::st, ::st]; xs_ = gx[::st]; ys_ = gy[::st]
TXg, TYg = np.meshgrid(xs_, ys_)
Vt = G3(TXg.ravel(), TYg.ravel(), Hs.ravel())
UVt = ouv(TXg.ravel(), TYg.ravel())
h_, w_ = Hs.shape
idx = np.arange(h_ * w_).reshape(h_, w_)
a = idx[:-1, :-1].ravel(); b = idx[:-1, 1:].ravel(); c = idx[1:, :-1].ravel(); d = idx[1:, 1:].ravel()
It = np.c_[a, c, b, b, c, d].reshape(-1, 3)
# 매끈한 법선
dzdx = np.gradient(Hs, G, axis=1); dzdy = -np.gradient(Hs, G, axis=0)
Nt = np.c_[-dzdx.ravel(), np.ones(h_ * w_), dzdy.ravel()]
Nt /= np.linalg.norm(Nt, axis=1, keepdims=True)

# ---------------------------------------------------------------- glb 쓰기
def write_glb(path, parts, image_bytes):
    """parts: [(name, V, I, N, UV, C, material_index)] — 재질 0 = 사진, 1 = 정점 색."""
    bin_ = bytearray(); views = []; accs = []; meshes = []; nodes = []; mats = []
    def push(arr, target=None, comp=5126, typ='VEC3', minmax=False):
        nonlocal bin_
        while len(bin_) % 4: bin_.append(0)
        off = len(bin_); raw = arr.tobytes(); bin_ += raw
        views.append(dict(buffer=0, byteOffset=off, byteLength=len(raw), **({'target': target} if target else {})))
        acc = dict(bufferView=len(views) - 1, componentType=comp, count=int(arr.shape[0]), type=typ)
        if minmax:
            acc['min'] = arr.min(0).tolist(); acc['max'] = arr.max(0).tolist()
        accs.append(acc); return len(accs) - 1
    for name, V, I, N, UV, C, mat in parts:
        attrs = {'POSITION': push(V.astype(np.float32), 34962, minmax=True)}
        if N is not None: attrs['NORMAL'] = push(N.astype(np.float32), 34962)
        if UV is not None: attrs['TEXCOORD_0'] = push(UV.astype(np.float32), 34962, typ='VEC2')
        if C is not None: attrs['COLOR_0'] = push(C.astype(np.float32), 34962, typ='VEC4' if C.shape[1] == 4 else 'VEC3')
        ii = push(I.astype(np.uint32).reshape(-1), 34963, comp=5125, typ='SCALAR')
        mats.append(dict(name=name, pbrMetallicRoughness=(dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=0.95) if mat == 0 else dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0, roughnessFactor=0.9))))
        meshes.append(dict(name=name, primitives=[dict(attributes=attrs, indices=ii, material=len(mats) - 1)]))
        nodes.append(dict(name=name, mesh=len(meshes) - 1))
    while len(bin_) % 4: bin_.append(0)
    img_off = len(bin_); bin_ += image_bytes
    views.append(dict(buffer=0, byteOffset=img_off, byteLength=len(image_bytes)))
    while len(bin_) % 4: bin_.append(0)
    gl = dict(asset=dict(version='2.0', generator='hare onomichi build.py',
                         copyright='国土地理院(標高・建物・空中写真) / © OpenStreetMap contributors (ODbL)'),
              scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes,
              accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(bin_))],
              images=[dict(bufferView=len(views) - 1, mimeType='image/jpeg')],
              samplers=[dict(magFilter=9729, minFilter=9987, wrapS=33071, wrapT=33071)],
              textures=[dict(source=0, sampler=0)],
              materials=mats)
    js = json.dumps(gl, ensure_ascii=False).encode('utf8')
    while len(js) % 4: js += b' '
    with open(path, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
        f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II', len(bin_), 0x004E4942)); f.write(bin_)

parts = [('terrain', Vt, It, Nt, UVt, None, 0)]
for name, m, mat in (('roofs', roofs, 0), ('walls', walls, 1), ('found', found, 1), ('stairs', stairs, 1), ('paths', paths, 1), ('trees', trees, 1)):
    V, I, C, UV, _ = m.arrays()
    if name in ('trees', 'paths'):
        # 부드러운 법선, 정점 공유(가볍게)
        tri = V[I.reshape(-1, 3)]
        fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        Nv = np.zeros_like(V)
        for k in range(3):
            np.add.at(Nv, I.reshape(-1, 3)[:, k], fn)
        Nv /= np.linalg.norm(Nv, axis=1, keepdims=True) + 1e-9
        parts.append((name, V, I.reshape(-1), Nv, UV if UV is not None and len(UV) else None, C, mat))
        continue
    V2 = V[I]; N2 = np.cross(V2[:, 1] - V2[:, 0], V2[:, 2] - V2[:, 0]); N2 /= np.linalg.norm(N2, axis=1, keepdims=True) + 1e-9
    Vf = V2.reshape(-1, 3); Nf = np.repeat(N2, 3, 0)
    UVf = UV[I].reshape(-1, 2) if UV is not None and len(UV) else None
    Cf = C[I].reshape(-1, C.shape[1]) if C is not None and len(C) else None
    parts.append((name, Vf, np.arange(len(Vf)), Nf, UVf, Cf, mat))
# 바다
sea_z = 0.3
Vs = G3(np.array([X0, X1, X1, X0]), np.array([Y1, Y1, Y0, Y0]), np.full(4, sea_z))
parts.append(('sea', Vs, np.array([[0, 3, 1], [1, 3, 2]]), np.tile([0, 1, 0], (4, 1)), None, np.tile([0.12, 0.24, 0.30], (4, 1)), 1))

import io
buf = io.BytesIO(); ortho.save(buf, 'JPEG', quality=82)
write_glb(f'{OUT}/onomichi.glb', parts, buf.getvalue())

# 걷기용 높이·막힘(1 m): 땅 + 계단 + 집 칸 막힘
np.save(f'{OUT}/H_1m.npy', H.astype(np.float32)); np.save(f'{OUT}/H0_1m.npy', H0.astype(np.float32))
np.save(f'{OUT}/bmask_1m.npy', BMASK)
json.dump(dict(X0=X0, X1=X1, Y0=Y0, Y1=Y1, R=R, G=G, origin=[LAT0, LON0], buildings=len(blds),
               trees=ntree, stair_m=round(stair_len), stats=stats_b), open(f'{OUT}/meta.json', 'w'), ensure_ascii=False)
pickle_path = f'{OUT}/scene.pkl'
import pickle
pickle.dump(dict(blds=[(p.wkt, c) for p, c in blds], info=info, roads=[dict(r, pts=r['pts'].tolist()) for r in roads],
                 rails=[r.tolist() for r in rails]), open(pickle_path, 'wb'))
print('[ono] 끝', os.path.getsize(f'{OUT}/onomichi.glb') // 1024, 'KB')
