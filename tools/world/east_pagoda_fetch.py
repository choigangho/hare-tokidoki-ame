"""동쪽·북동쪽 확장 구역(x 370~945, y 100~660)의 공개 지리 자료를 모아 compact 번들로 저장한다.

출처 및 라이선스:
- 국토지리원(GSI) 지리원 타일: dem1a_png(1m), dem5a_png(5m), experimental_bvmap,
  optimal_bvmap-v1, experimental_rdcl, experimental_railcl (정부표준이용약관 제2.0판 / CC BY 4.0 호환)
- OpenStreetMap (© OpenStreetMap contributors, ODbL 1.0)
- 게임 안에는 실제 절·가게·시설 상호를 넣지 않는다(모든 name 태그 제거).

실행 예:
    python3 tools/world/east_pagoda_fetch.py --cache /tmp/east_cache --osm /tmp/east_osm.xml
"""
from __future__ import annotations

import argparse
import collections
import io
import json
import math
import os
from pathlib import Path
import xml.etree.ElementTree as ET

import mapbox_vector_tile
import numpy as np
from PIL import Image
from pyproj import Transformer
import requests
from scipy import ndimage
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / 'tools/world/data/east_pagoda'

# 기존 coast_dem.py와 동일한 좌표 변환 (EPSG:4326 -> EPSG:6671 평면직각좌표 III계)
# 검증 기준점: (34.405046, 133.193458) -> 게임 (48.515, -18.908)
TR_FWD = Transformer.from_crs(4326, 6671, always_xy=True)
TR_INV = Transformer.from_crs(6671, 4326, always_xy=True)
_XS, _YS = TR_FWD.transform([133.19, 133.209] * 2, [34.402] * 2 + [34.4145] * 2)
OX = float(min(_XS) + 280.0)
OY = float(min(_YS) + 360.0)

# DEM 및 벡터 수집 영역 (기존 마을 동쪽 이음부 x=370~490 + 확장 범위 x=490~930, y=130~640 여유 포함)
X0, X1 = 370, 945
Y0, Y1 = 100, 660

# 기존 수작업 구역(SailRow, Repairs, EastBank, east_spur, east_ridge)의 대략적 제외 영역(건물 중복 방지)
EXISTING_EXCLUSIONS = [
    box(-100, -100, 381.0, 341.0),          # 기존 정밀 지도(Land/Homes)
    box(373.0, 100.0, 388.2, 133.0),        # SailRow.gd
    box(382.5, 141.0, 403.0, 158.0),        # Repairs.gd
    box(373.0, 174.0, 428.0, 296.0),        # EastBank.gd / east_spur / east_ridge
]


def to_game(lon: float, lat: float) -> tuple[float, float]:
    x, y = TR_FWD.transform(lon, lat)
    return float(x - OX), float(y - OY)


def tile_xy(lon: float, lat: float, z: int) -> tuple[float, float]:
    n = 2 ** z
    tx = (lon + 180.0) / 360.0 * n
    ty = (1.0 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2.0 * n
    return tx, ty


def tile_lonlat(x: float, y: float, z: int) -> tuple[float, float]:
    n = 2 ** z
    lon = x / n * 360.0 - 180.0
    lat = math.degrees(math.atan(math.sinh(math.pi * (1.0 - 2.0 * y / n))))
    return lon, lat


def fetch_cached(session: requests.Session, cache: Path, url: str, fname: str) -> bytes:
    path = cache / fname
    if path.exists():
        return path.read_bytes()
    r = session.get(url, timeout=30)
    if r.status_code == 404:
        path.write_bytes(b'')
        return b''
    r.raise_for_status()
    path.write_bytes(r.content)
    return r.content


def build_dem(session: requests.Session, cache: Path) -> tuple[np.ndarray, np.ndarray, dict]:
    nx, ny = X1 - X0 + 1, Y1 - Y0 + 1
    gx, gy = np.meshgrid(np.arange(X0, X1 + 1, 1.0), np.arange(Y0, Y1 + 1, 1.0))
    lon, lat = TR_INV.transform(gx + OX, gy + OY)

    def sample_gsi(kind: str, z: int) -> np.ndarray:
        n = 2 ** z
        px = (lon + 180.0) / 360.0 * n * 256.0
        py = (1.0 - np.arcsinh(np.tan(np.radians(lat))) / math.pi) / 2.0 * n * 256.0
        tx0, tx1 = int(px.min() // 256), int(px.max() // 256)
        ty0, ty1 = int(py.min() // 256), int(py.max() // 256)
        mosaic = np.full(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.nan, dtype=np.float64)
        for ty in range(ty0, ty1 + 1):
            for tx in range(tx0, tx1 + 1):
                url = f'https://cyberjapandata.gsi.go.jp/xyz/{kind}/{z}/{tx}/{ty}.png'
                raw = fetch_cached(session, cache, url, f'{kind}_{z}_{tx}_{ty}.png')
                if not raw:
                    continue
                arr = np.asarray(Image.open(io.BytesIO(raw)).convert('RGB'), dtype=np.int64)
                val = arr[..., 0] * 65536 + arr[..., 1] * 256 + arr[..., 2]
                h = np.where(val < 8388608, val, val - 16777216) * 0.01
                h[val == 8388608] = np.nan
                mosaic[(ty - ty0) * 256:(ty - ty0 + 1) * 256,
                       (tx - tx0) * 256:(tx - tx0 + 1) * 256] = h
        na = np.isnan(mosaic)
        filled = np.where(na, 0.0, mosaic)
        out = ndimage.map_coordinates(filled, [py - ty0 * 256 - 0.5, px - tx0 * 256 - 0.5], order=1, mode='nearest')
        hole = ndimage.map_coordinates(na.astype(float), [py - ty0 * 256 - 0.5, px - tx0 * 256 - 0.5], order=1, mode='nearest') > 0.01
        out[hole] = np.nan
        return out

    h1 = sample_gsi('dem1a_png', 17)
    h5a = sample_gsi('dem5a_png', 15)
    h5b = sample_gsi('dem5b_png', 15)
    h5c = sample_gsi('dem5c_png', 15)

    h = h1.copy()
    src = np.where(~np.isnan(h1), 1, 0).astype(np.uint8)
    for code, fallback in [(5, h5a), (6, h5b), (7, h5c)]:
        mask = np.isnan(h) & ~np.isnan(fallback)
        h[mask] = fallback[mask]
        src[mask] = code
    void = np.isnan(h)
    h[void] = 0.0

    stats = {
        'x0': X0, 'y0': Y0, 'nx': nx, 'ny': ny, 'step': 1.0,
        'pct_dem1a': round(float((src == 1).mean() * 100.0), 2),
        'pct_dem5': round(float((src >= 5).mean() * 100.0), 2),
        'pct_sea_void': round(float(void.mean() * 100.0), 2),
        'min_m': round(float(h.min()), 2),
        'max_m': round(float(h.max()), 2),
    }

    # 기존 base_dem1.npz 와 겹치는 x=370..380, y=100..340 일치 확인
    base_path = ROOT / 'tools/terrain/data/base_dem1.npz'
    if base_path.exists():
        old = np.load(base_path)['H']
        ov_old = old[100 + 40:340 + 40 + 1, 370 + 40:380 + 40 + 1]
        ov_new = h[0:241, 0:11]
        diff = np.abs(ov_old - ov_new)
        stats['overlap_max_diff_m'] = round(float(diff.max()), 4)
        stats['overlap_median_diff_m'] = round(float(np.median(diff)), 4)

    return h, src, stats


def parse_gsi_width(prop: dict) -> tuple[float | None, str]:
    rnk = prop.get('rnkWidth') or prop.get('vt_rnkwidth') or ''
    mapping = {
        '3m未満': 2.2,
        '3m-5.5m未満': 4.2,
        '5.5m-13m未満': 8.2,
        '13m-19.5m未満': 13.5,
        '19.5m以上': 17.5,
    }
    if rnk in mapping:
        return mapping[rnk], 'gsi'
    return None, 'estimated'


def default_width(hw: str, covered: bool) -> float:
    if hw == 'pedestrian' or covered:
        return 5.4
    return {
        'steps': 2.0,
        'footway': 1.9,
        'path': 1.8,
        'cycleway': 2.2,
        'service': 3.2,
        'residential': 4.4,
        'unclassified': 4.8,
        'tertiary': 8.0,
        'secondary': 9.0,
        'trunk': 11.5,
    }.get(hw, 2.4)


def round_pts(pts, ndigits: int = 2) -> list[list[float]]:
    return [[round(float(p[0]), ndigits), round(float(p[1]), ndigits)] for p in pts]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cache', type=Path, default=Path('/tmp/east_cache'))
    parser.add_argument('--osm', type=Path, default=Path('/tmp/east_osm.xml'))
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    session = requests.Session()
    session.headers.update({'User-Agent': 'hare-tokidoki-ame/1.0'})

    # 1. DEM 구축
    h_grid, src_grid, dem_stats = build_dem(session, args.cache)
    print('[east_fetch] DEM:', dem_stats)

    def hz(x: float, y: float) -> float:
        return float(ndimage.map_coordinates(h_grid, [[y - Y0], [x - X0]], order=1, mode='nearest')[0])

    # 2. 타일 범위 (z16)
    lons, lats = TR_INV.transform([X0 + OX, X1 + OX, X0 + OX, X1 + OX], [Y0 + OY, Y0 + OY, Y1 + OY, Y1 + OY])
    lon0, lon1, lat0, lat1 = min(lons), max(lons), min(lats), max(lats)
    tx0, ty1 = map(int, tile_xy(lon0, lat0, 16))
    tx1, ty0 = map(int, tile_xy(lon1, lat1, 16))

    # 3. OSM XML 확보
    if not args.osm.exists() or args.osm.stat().st_size == 0:
        url = f'https://api.openstreetmap.org/api/0.6/map?bbox={lon0:.5f},{lat0:.5f},{lon1:.5f},{lat1:.5f}'
        print('[east_fetch] fetching OSM:', url)
        r = session.get(url, timeout=60)
        r.raise_for_status()
        args.osm.write_bytes(r.content)

    # 4. GSI 벡터 타일 수집
    clip_box = box(X0 - 5, Y0 - 5, X1 + 5, Y1 + 5)
    gsi_rdcl = []
    gsi_stone_lines = []
    gsi_rail = []
    gsi_ropeway = []
    gsi_bldgs_by_ft: dict[int, list[Polygon]] = collections.defaultdict(list)
    opt_rdcl = []

    for ty in range(ty0, ty1 + 1):
        for tx in range(tx0, tx1 + 1):
            # experimental_rdcl
            raw = fetch_cached(session, args.cache,
                               f'https://cyberjapandata.gsi.go.jp/xyz/experimental_rdcl/16/{tx}/{ty}.geojson',
                               f'rdcl_16_{tx}_{ty}.geojson')
            if raw:
                for feat in json.loads(raw)['features']:
                    g = feat['geometry']
                    if g['type'] == 'LineString':
                        pts = [to_game(c[0], c[1]) for c in g['coordinates']]
                        ls = LineString(pts)
                        if ls.intersects(clip_box):
                            prop = feat['properties']
                            gsi_rdcl.append((ls, pts, prop))
                            if prop.get('type') == '石段':
                                gsi_stone_lines.append(ls)

            # experimental_railcl
            raw = fetch_cached(session, args.cache,
                               f'https://cyberjapandata.gsi.go.jp/xyz/experimental_railcl/16/{tx}/{ty}.geojson',
                               f'railcl_16_{tx}_{ty}.geojson')
            if raw:
                for feat in json.loads(raw)['features']:
                    g = feat['geometry']
                    if g['type'] == 'LineString':
                        pts = [to_game(c[0], c[1]) for c in g['coordinates']]
                        ls = LineString(pts)
                        if ls.intersects(clip_box):
                            prop = feat['properties']
                            if prop.get('type') == '索道':
                                gsi_ropeway.append((pts, prop))
                            else:
                                gsi_rail.append((ls, pts, prop))

            # experimental_bvmap (건물)
            raw = fetch_cached(session, args.cache,
                               f'https://cyberjapandata.gsi.go.jp/xyz/experimental_bvmap/16/{tx}/{ty}.pbf',
                               f'bv16_{tx}_{ty}.pbf')
            if raw:
                dec = mapbox_vector_tile.decode(raw)
                if 'building' in dec:
                    ext = dec['building']['extent']
                    for feat in dec['building']['features']:
                        g = feat['geometry']
                        polys = [g['coordinates']] if g['type'] == 'Polygon' else (g['coordinates'] if g['type'] == 'MultiPolygon' else [])
                        ft = int(feat['properties'].get('ftCode', 3101))
                        for rings in polys:
                            outer = [to_game(*tile_lonlat(tx + px / ext, ty + 1.0 - py / ext, 16)) for px, py in rings[0]]
                            if len(outer) < 3:
                                continue
                            poly = Polygon(outer).buffer(0)
                            if not poly.is_empty and poly.area >= 4.0 and poly.intersects(clip_box):
                                if poly.geom_type == 'MultiPolygon':
                                    for sub in poly.geoms:
                                        if sub.area >= 4.0:
                                            gsi_bldgs_by_ft[ft].append(sub)
                                else:
                                    gsi_bldgs_by_ft[ft].append(poly)

            # optimal_bvmap-v1 (RdCL 폭 정보)
            raw = fetch_cached(session, args.cache,
                               f'https://cyberjapandata.gsi.go.jp/xyz/optimal_bvmap-v1/16/{tx}/{ty}.pbf',
                               f'opt16_{tx}_{ty}.pbf')
            if raw:
                dec = mapbox_vector_tile.decode(raw)
                if 'RdCL' in dec:
                    ext = dec['RdCL']['extent']
                    for feat in dec['RdCL']['features']:
                        g = feat['geometry']
                        lines = [g['coordinates']] if g['type'] == 'LineString' else (g['coordinates'] if g['type'] == 'MultiLineString' else [])
                        for L in lines:
                            pts = [to_game(*tile_lonlat(tx + px / ext, ty + 1.0 - py / ext, 16)) for px, py in L]
                            if len(pts) >= 2:
                                ls = LineString(pts)
                                if ls.intersects(clip_box):
                                    opt_rdcl.append((ls, feat['properties']))

    # 타일 경계에서 쪼개진 GSI 건물만 이어 붙인다(작은 버퍼 0.08m 후 -0.08m로 타일 심만 봉합, 이웃 집은 합치지 않음)
    tile_seams = []
    for tx in range(tx0 + 1, tx1 + 1):
        p0 = to_game(*tile_lonlat(tx, ty0, 16))
        p1 = to_game(*tile_lonlat(tx, ty1 + 1, 16))
        tile_seams.append(LineString([p0, p1]).buffer(0.6))
    for ty in range(ty0 + 1, ty1 + 1):
        p0 = to_game(*tile_lonlat(tx0, ty, 16))
        p1 = to_game(*tile_lonlat(tx1 + 1, ty, 16))
        tile_seams.append(LineString([p0, p1]).buffer(0.6))
    seam_union = unary_union(tile_seams) if tile_seams else Polygon()

    gsi_bldgs: list[tuple[Polygon, int]] = []
    for ft, plist in gsi_bldgs_by_ft.items():
        on_seam = [p for p in plist if p.intersects(seam_union)]
        off_seam = [p for p in plist if not p.intersects(seam_union)]
        for p in off_seam:
            gsi_bldgs.append((p, ft))
        if on_seam:
            merged = unary_union([p.buffer(0.05) for p in on_seam]).buffer(-0.05)
            parts = list(merged.geoms) if merged.geom_type == 'MultiPolygon' else ([merged] if not merged.is_empty else [])
            for p in parts:
                if p.area >= 4.0:
                    gsi_bldgs.append((p, ft))

    # 5. OSM 파싱 (실제 상호·사찰명 제거)
    osm_root = ET.parse(args.osm).getroot()
    osm_nodes = {n.attrib['id']: to_game(float(n.attrib['lon']), float(n.attrib['lat'])) for n in osm_root.findall('node')}

    osm_bldgs = []
    osm_pagoda = None
    osm_ropeway_stn = None
    osm_roads = []
    osm_rails = []

    viaduct_lines = [ls for ls, _, prop in gsi_rail if prop.get('railState') == '橋・高架']
    viaduct_zone = unary_union([ls.buffer(11.0) for ls in viaduct_lines]) if viaduct_lines else Polygon()
    stone_zone = unary_union([ls.buffer(4.5) for ls in gsi_stone_lines]) if gsi_stone_lines else Polygon()

    for w in osm_root.findall('way'):
        wid = w.attrib['id']
        tags = {t.attrib['k']: t.attrib['v'] for t in w.findall('tag')}
        nds = [nd.attrib['ref'] for nd in w.findall('nd') if nd.attrib['ref'] in osm_nodes]
        if len(nds) < 2:
            continue
        pts = [osm_nodes[nid] for nid in nds]

        # 건물
        if 'building' in tags and len(pts) >= 4 and nds[0] == nds[-1]:
            poly = Polygon(pts).buffer(0)
            if not poly.is_empty and poly.area >= 4.0 and poly.intersects(clip_box):
                lvl = None
                if 'building:levels' in tags:
                    try:
                        lvl = int(round(float(tags['building:levels'])))
                    except ValueError:
                        lvl = None
                rec = {'osm_id': wid, 'poly': poly, 'levels': lvl, 'btype': tags.get('building', 'yes')}
                if wid == '680068764' or tags.get('building') == 'pagoda':
                    osm_pagoda = rec
                elif wid == '307858870':
                    osm_ropeway_stn = rec
                else:
                    osm_bldgs.append(rec)

        # 도로/길/계단
        hw = tags.get('highway')
        if hw:
            if tags.get('access') == 'private' or tags.get('foot') == 'no':
                continue
            ls = LineString(pts)
            if not ls.intersects(clip_box):
                continue
            # 해안 부두 위 보행로(수면 z <= 0.35m) 및 서북쪽 산 정상(x<455, y>400) 제외
            sample_zs = [hz(p[0], p[1]) for p in pts]
            if max(sample_zs) < 0.45:
                continue
            if all(p[0] < 455.0 and p[1] > 380.0 for p in pts):
                continue
            # 영역으로 자르기 (연결 노드 보존을 위해 X0-5..X1+5 범위)
            # 폭 추정: OSM width -> 매칭 GSI opt_rdcl -> 기본값
            width = None
            w_src = 'estimated'
            if 'width' in tags:
                try:
                    w_val = float(tags['width'].split()[0].replace('m', ''))
                    if 0.6 <= w_val <= 30.0:
                        width = w_val
                        w_src = 'osm'
                except ValueError:
                    pass
            if width is None and hw not in ('footway', 'path', 'steps', 'pedestrian', 'cycleway'):
                mid = ls.interpolate(0.5, normalized=True)
                best_d = 4.5
                for ols, oprop in opt_rdcl:
                    d = ols.distance(mid)
                    if d < best_d:
                        gw, gs = parse_gsi_width(oprop)
                        if gw is not None:
                            best_d = d
                            width = gw
                            w_src = gs
            covered = tags.get('covered') == 'yes'
            if width is None:
                width = default_width(hw, covered)
                w_src = 'estimated'

            bridge = tags.get('bridge') == 'yes' or tags.get('layer') in ('1', '2')
            tunnel = tags.get('layer') == '-1' or tags.get('tunnel') in ('yes', 'building_passage')
            # 육교 구간(x=468..490, y=195..218)
            overpass = bridge and (465 < ls.centroid.x < 495 and 192 < ls.centroid.y < 222)
            # 지하도 구간(x=635..655, y=308..330)
            underpass = tunnel and (630 < ls.centroid.x < 660 and 305 < ls.centroid.y < 335)
            # 동쪽 철도 고가 하부 통과 도로
            under_viaduct = (not bridge) and ls.intersects(viaduct_zone) and (ls.centroid.x > 815 and ls.centroid.y > 580)
            # GSI 석단 매칭
            is_stone = (not bridge) and ls.intersects(stone_zone) and hw in ('steps', 'path', 'footway')

            if overpass:
                kind = 'overpass'
            elif underpass:
                kind = 'underpass'
            elif hw == 'pedestrian' or (covered and hw in ('pedestrian', 'footway') and ls.centroid.y < 590):
                kind = 'arcade'
            elif hw == 'steps' or is_stone:
                kind = 'steps'
            elif hw in ('footway', 'path', 'cycleway'):
                kind = 'footway'
            else:
                kind = 'road'

            osm_roads.append({
                'id': f'osm_{wid}',
                'pts': round_pts(pts),
                'kind': kind,
                'osm_hw': hw,
                'width': round(width, 2),
                'width_source': w_src,
                'covered': bool(covered),
                'bridge': bool(bridge),
                'tunnel': bool(tunnel),
                'overpass': bool(overpass),
                'underpass': bool(underpass),
                'under_viaduct': bool(under_viaduct),
                'gsi_stone_steps': bool(is_stone),
            })

        # 철도
        if tags.get('railway') == 'rail':
            ls = LineString(pts)
            if ls.intersects(clip_box):
                osm_rails.append({
                    'id': f'osm_rail_{wid}',
                    'pts': round_pts(pts),
                    'bridge': tags.get('bridge') == 'yes',
                })

    # GSI experimental_rdcl 중 석단 및 OSM에 없는 골목 보완
    osm_union = unary_union([LineString(r['pts']).buffer(5.5) for r in osm_roads])
    gsi_extra_roads = []
    for idx, (ls, pts, prop) in enumerate(gsi_rdcl):
        if ls.length < 2.0:
            continue
        c = ls.centroid
        if not (450 <= c.x <= 935 and 125 <= c.y <= 645):
            continue
        if hz(c.x, c.y) < 0.5:
            continue
        is_stone = prop.get('type') == '石段'
        if not is_stone and ls.covered_by(osm_union):
            continue
        # 석단은 이미 OSM steps와 겹치는 경우 중복 방지하되, 빠진 구간만 추가
        if is_stone and ls.covered_by(osm_union):
            continue
        gw, gs = parse_gsi_width(prop)
        width = gw if gw is not None else (2.0 if is_stone else 2.2)
        gsi_extra_roads.append({
            'id': f'gsi_rdcl_{idx}',
            'pts': round_pts(pts),
            'kind': 'steps' if is_stone else ('footway' if width <= 2.5 else 'road'),
            'osm_hw': 'gsi_rdcl',
            'width': round(width, 2),
            'width_source': gs,
            'covered': False,
            'bridge': prop.get('state') == '橋・高架',
            'tunnel': prop.get('state') == 'トンネル',
            'overpass': False,
            'underpass': False,
            'under_viaduct': ls.intersects(viaduct_zone) and (c.x > 815 and c.y > 580),
            'gsi_stone_steps': bool(is_stone),
        })

    all_roads = osm_roads + gsi_extra_roads
    print(f'[east_fetch] Roads: osm={len(osm_roads)}, gsi_extra={len(gsi_extra_roads)}, total={len(all_roads)}')
    print('  by kind:', dict(collections.Counter(r['kind'] for r in all_roads)))

    # 6. 건물 목록 정리 (기존 구역 제외, OSM 층수 결합, 삼층탑·로프웨이 역 분리)
    excl_union = unary_union(EXISTING_EXCLUSIONS)
    pagoda_poly = osm_pagoda['poly'] if osm_pagoda else Polygon([(624.48, 551.19), (634.81, 548.7), (632.09, 537.5), (621.76, 539.99)])
    ropeway_poly = osm_ropeway_stn['poly'] if osm_ropeway_stn else box(771.2, 605.8, 803.5, 617.2)

    # 기존 확장 구역 외곽선 (x 382..935, y 108..645; 서북쪽은 기존 마을/산 경계에 맞춤)
    # x<440에서는 철길 남쪽(상점가 연결부 y<=165)만, x>=440에서는 북쪽 비탈(y<=645)까지 포함
    def in_east_scope(cx: float, cy: float) -> bool:
        if cx > 936.0 or cy < 105.0 or cy > 646.0:
            return False
        if cx < 386.0:
            return False
        if cx < 440.0 and cy > 165.0:
            return False
        if cx < 485.0 and cy > 345.0:
            return False
        return True

    buildings = []
    used_osm_bldg = set()
    b_idx = 0
    for poly, ft in gsi_bldgs:
        c = poly.centroid
        if not in_east_scope(c.x, c.y):
            continue
        if poly.intersects(excl_union):
            continue
        if hz(c.x, c.y) < 0.6:
            continue
        # 삼층탑과 로프웨이 하부역은 전용 랜드마크로 배치하므로 일반 건물에서 제외
        if poly.intersects(pagoda_poly.buffer(1.0)):
            continue
        if poly.intersects(ropeway_poly.buffer(1.0)):
            continue
        # OSM 건물과 매칭해 층수(building:levels) 확보
        levels = None
        for ob in osm_bldgs:
            if ob['poly'].intersects(poly):
                inter = ob['poly'].intersection(poly).area
                if inter > 0.35 * min(poly.area, ob['poly'].area):
                    used_osm_bldg.add(ob['osm_id'])
                    if ob['levels'] is not None:
                        levels = ob['levels']
                    break
        simp = poly.simplify(0.08, preserve_topology=True)
        if simp.is_empty or simp.area < 6.0:
            continue
        if simp.geom_type == 'MultiPolygon':
            simp = max(simp.geoms, key=lambda g: g.area)
        coords = list(simp.exterior.coords)[:-1]
        if len(coords) < 3:
            continue
        b_idx += 1
        buildings.append({
            'id': f'EPB_{b_idx:04d}',
            'poly': round_pts(coords),
            'ft_code': ft,
            'levels': levels,
            'role': 'building',
        })

    # GSI에 누락된 OSM 건물 보충
    gsi_bldg_union = unary_union([Polygon(b['poly']) for b in buildings]) if buildings else Polygon()
    for ob in osm_bldgs:
        if ob['osm_id'] in used_osm_bldg:
            continue
        poly = ob['poly']
        c = poly.centroid
        if not in_east_scope(c.x, c.y) or poly.intersects(excl_union) or hz(c.x, c.y) < 0.6:
            continue
        if poly.intersects(pagoda_poly.buffer(1.0)) or poly.intersects(ropeway_poly.buffer(1.0)):
            continue
        if poly.intersects(gsi_bldg_union) and poly.intersection(gsi_bldg_union).area > 0.3 * poly.area:
            continue
        simp = poly.simplify(0.08, preserve_topology=True)
        if simp.is_empty or simp.area < 6.0:
            continue
        if simp.geom_type == 'MultiPolygon':
            simp = max(simp.geoms, key=lambda g: g.area)
        coords = list(simp.exterior.coords)[:-1]
        if len(coords) < 3:
            continue
        b_idx += 1
        buildings.append({
            'id': f'EPB_{b_idx:04d}',
            'poly': round_pts(coords),
            'ft_code': 0,
            'levels': ob['levels'],
            'role': 'building',
        })

    # 삼층탑·로프웨이 역 랜드마크 정보
    p_coords = list(pagoda_poly.exterior.coords)[:-1]
    p_mrr = np.asarray(pagoda_poly.minimum_rotated_rectangle.exterior.coords)[:4]
    p_e0, p_e1 = p_mrr[1] - p_mrr[0], p_mrr[2] - p_mrr[1]
    p_ang = math.degrees(math.atan2(p_e0[1], p_e0[0]))
    p_zs = [hz(p[0], p[1]) for p in p_coords]
    pagoda_info = {
        'id': 'EPL_PAGODA',
        'center': [round(pagoda_poly.centroid.x, 2), round(pagoda_poly.centroid.y, 2)],
        'ground_z': round(hz(pagoda_poly.centroid.x, pagoda_poly.centroid.y), 2),
        'ground_z_range': [round(min(p_zs), 2), round(max(p_zs), 2)],
        'angle_deg': round(p_ang, 2),
        'footprint_size': [round(float(np.linalg.norm(p_e0)), 2), round(float(np.linalg.norm(p_e1)), 2)],
        'poly': round_pts(p_coords),
        'levels': 3,
        'estimated_total_height_m': 20.0,
        'notes': '위치·바닥높이·윤곽·방향은 OSM way 680068764, GSI BldA 및 1m DEM 기준. 각 층 체감비·지붕 높이·상륜 비례는 추정.',
    }

    r_coords = list(ropeway_poly.exterior.coords)[:-1]
    r_zs = [hz(p[0], p[1]) for p in r_coords]
    ropeway_info = {
        'id': 'EPL_ROPEWAY_LOWER',
        'center': [round(ropeway_poly.centroid.x, 2), round(ropeway_poly.centroid.y, 2)],
        'ground_z': round(hz(ropeway_poly.centroid.x, ropeway_poly.centroid.y), 2),
        'ground_z_range': [round(min(r_zs), 2), round(max(r_zs), 2)],
        'poly': round_pts(r_coords),
        'levels': osm_ropeway_stn['levels'] if osm_ropeway_stn and osm_ropeway_stn['levels'] else 2,
        'estimated_height_m': 8.2,
        'notes': '윤곽·층수(2층)·바닥높이는 OSM way 307858870 및 GSI 1m DEM 기준. 층고·지붕 형태는 추정.',
    }

    railways = []
    for idx, (ls, pts, prop) in enumerate(gsi_rail):
        railways.append({
            'id': f'gsi_rail_{idx}',
            'pts': round_pts(pts),
            'elevated': prop.get('railState') == '橋・高架',
            'state': prop.get('railState', ''),
            'track_type': prop.get('snglDbl', ''),
        })
    ropeway_lines = [{'id': f'gsi_rope_{i}', 'pts': round_pts(pts)} for i, (pts, _) in enumerate(gsi_ropeway)]

    # 기준점 변환 검증 기록
    ref_gx, ref_gy = to_game(133.193458, 34.405046)
    features = {
        'meta': {
            'crs': 'EPSG:4326 -> EPSG:6671 (JGD2011 / Japan Plane Rectangular CS III)',
            'ox': OX,
            'oy': OY,
            'reference_check': {
                'lat': 34.405046,
                'lon': 133.193458,
                'game_x': round(ref_gx, 3),
                'game_y': round(ref_gy, 3),
            },
            'dem': dem_stats,
            'sources': [
                {'name': 'GSI dem1a_png (z17) / dem5a_png (z15)', 'license': '정부표준이용약관 제2.0판 (CC BY 4.0 호환)'},
                {'name': 'GSI experimental_bvmap / optimal_bvmap-v1 / experimental_rdcl / experimental_railcl (z16)', 'license': '정부표준이용약관 제2.0판 (CC BY 4.0 호환)'},
                {'name': 'OpenStreetMap API 0.6', 'license': '© OpenStreetMap contributors, ODbL 1.0'},
            ],
        },
        'pagoda': pagoda_info,
        'ropeway_station': ropeway_info,
        'railways': railways,
        'ropeway_lines': ropeway_lines,
        'roads': all_roads,
        'buildings': buildings,
    }

    # 저장
    dem_path = OUT_DIR / 'dem.npz'
    np.savez_compressed(
        dem_path,
        x0=np.int32(X0),
        y0=np.int32(Y0),
        step=np.float32(1.0),
        h=np.rint(h_grid * 100.0).astype(np.int16),
        src=src_grid.astype(np.uint8),
    )
    feat_path = OUT_DIR / 'features.json'
    feat_path.write_text(json.dumps(features, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print(f'[east_fetch] Saved {dem_path} ({dem_path.stat().st_size/1024:.1f} KB)')
    print(f'[east_fetch] Saved {feat_path} ({feat_path.stat().st_size/1024:.1f} KB)')
    print(f'[east_fetch] Buildings={len(buildings)}, with OSM levels={sum(1 for b in buildings if b["levels"] is not None)}')
    print(f'[east_fetch] Pagoda: {pagoda_info["center"]} z={pagoda_info["ground_z"]}m size={pagoda_info["footprint_size"]} ang={pagoda_info["angle_deg"]}deg')
    print(f'[east_fetch] Ropeway: {ropeway_info["center"]} z={ropeway_info["ground_z"]}m levels={ropeway_info["levels"]}')


if __name__ == '__main__':
    main()
