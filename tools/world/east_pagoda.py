"""동쪽·북동쪽 확장(삼층탑 둘레·케이블카 아래 역·상점가 동쪽 끝)의 뼈대 메시와 보행 격자를 굽는다.

기존 구역(Land.glb, Roads.glb, Homes.glb, walk.bin, trees.json)은 건드리지 않고
새 파일(EastPagoda.glb, east_pagoda_walk.bin, east_pagoda_meta.json)만 생성한다.
"""
from __future__ import annotations

from collections import defaultdict
import heapq
from functools import lru_cache
import json
import math
from pathlib import Path
import struct
import zlib

import numpy as np
from scipy import ndimage
from shapely import contains_xy, prepare
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union

DATA_DIR = Path(__file__).parent / 'data/east_pagoda'
COAST_NPZ = Path(__file__).parent / 'data/coast.npz'

# 확장 영역 외곽선 (게임 좌표 x 동쪽, y 북쪽).
# 서쪽은 기존 정밀 지형(x<=380), SailRow(x<=387), Repairs(x<=403), EastBank/east_spur/east_ridge(x<=428)를 비운다.
EAST_POLY = Polygon([
    (385.0, 105.0),
    (935.0, 105.0),
    (935.0, 645.0),
    (475.0, 645.0),
    (475.0, 345.0),
    (435.0, 345.0),
    (435.0, 165.0),
    (385.0, 165.0),
])
EAST_INNER = EAST_POLY.buffer(-12.0)
EAST_LOTS = EAST_POLY.buffer(2.0)
prepare(EAST_POLY)
prepare(EAST_INNER)
prepare(EAST_LOTS)

# 기존 rail_east.py 배경 도로 중심선 (x=400.74..502.48). 기존 Roads.glb와 겹침 방지 및 이음용.
RAIL_EAST_PTS = np.array([
    [374.47, 151.50, 4.72],
    [400.74, 163.55, 5.22],
    [436.64, 181.41, 7.25],
    [471.95, 197.94, 8.12],
    [502.48, 213.25, 9.25],
], dtype=np.float64)

# 보행 격자(HT12) 사양: 기존 walk.bin과 동일한 12.5 cm (SCALE=8)
WALK_SCALE = 8
WALK_X0 = 382
WALK_Y0 = 108
WALK_W = 558 * WALK_SCALE   # x = 382..940
WALK_H = 540 * WALK_SCALE   # y = 108..648
WALK_VOID = -32768
MAX_STEP_RISE = 0.28

# 동쪽 철도 고가 하부 통과 축 (1m DEM의 고가 상판 10.8m를 도로 높이 ~6.0m로 파낸다)
VIADUCT_ROAD = LineString([(852.2, 619.2), (840.0, 618.0), (825.0, 620.0)])
VIADUCT_Z0, VIADUCT_Z1 = 5.85, 6.35
VIADUCT_DECK_Z = 10.65

# 철길 지하도 (OSM way 679798425, layer=-1)
UNDERPASS_LINE = LineString([(648.0, 312.2), (643.6, 319.3), (639.3, 326.4)])
UNDERPASS_Z = (6.50, 6.10, 8.40)

# 철길 육교 (OSM way 307662540 / 307662547 / 307662531 / 680062757 실측 평면 좌표, 상판 높이 11.5m 추정)
OVERPASS_SPEC = {
    'south_foot': [498.60, 204.63],
    'south_top': [487.38, 198.02],
    'mid_top': [478.67, 208.76],
    'north_top': [473.65, 206.63],
    'north_foot': [470.55, 214.58],
    'deck_z': 11.50,
    'half_width': 1.25,
}

# 건널목 (삼층탑 석단 계단 아래, OSM node 6939231460)
LEVEL_XING_PT = (730.4, 429.7)


def coast_terrain_mask(xx: np.ndarray, yy: np.ndarray) -> np.ndarray:
    """coast.py에서 EastPagoda 1m 지형과 겹치는 내부 10m 원경 삼각형을 제외할 마스크."""
    return contains_xy(EAST_INNER, xx, yy)


def coast_lot_mask(x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """coast.py에서 EastPagoda 실제 건물 윤곽으로 대체되는 원경 건물 마스크(난수 순서 보존)."""
    return contains_xy(EAST_LOTS, x, y)


def _srgb_to_lin(rgb) -> np.ndarray:
    return np.power(np.asarray(rgb, dtype=np.float32), 2.2)


def _pack_cell(groups: dict, kind: str, verts: np.ndarray, tris: np.ndarray) -> None:
    """verts: (N, 11) [x,y,z, nx,ny,nz, u,v, r,g,b] (linear color), tris: (M, 3) int."""
    if len(tris) == 0:
        return
    mid = verts[tris, :3].mean(axis=1)
    key = np.floor(mid[:, [0, 2]] / 48.0).astype(int)
    codes = key[:, 0] * 1024 + key[:, 1]
    order = np.argsort(codes, kind='stable')
    splits = np.flatnonzero(np.diff(codes[order])) + 1
    for idx in np.split(order, splits):
        rows = tris[idx]
        used, local = np.unique(rows.ravel(), return_inverse=True)
        groups[(*key[idx[0]], kind)].append((verts[used].astype('f'), local.astype(np.int32)))


def _add_mesh(groups: dict, kind: str, pts: np.ndarray, tris: np.ndarray, rgb, uv: np.ndarray | None = None,
              flat_normals: bool = True) -> None:
    """pts: (N, 3) Godot coords (gx, gz, -gy), tris: (M, 3), rgb: (3,) or (N, 3) sRGB."""
    if len(tris) == 0:
        return
    pts = np.asarray(pts, dtype=np.float32)
    tris = np.asarray(tris, dtype=np.int32)
    col = _srgb_to_lin(rgb)
    if flat_normals:
        tri_pts = pts[tris]
        norm = np.cross(tri_pts[:, 1] - tri_pts[:, 0], tri_pts[:, 2] - tri_pts[:, 0])
        nlen = np.linalg.norm(norm, axis=1, keepdims=True)
        valid = nlen[:, 0] > 1e-8
        if not valid.any():
            return
        tri_pts = tri_pts[valid]
        norm = norm[valid] / nlen[valid]
        tris_v = tris[valid]
        p_out = tri_pts.reshape(-1, 3)
        n_out = np.repeat(norm, 3, axis=0)
        if uv is None:
            an = np.abs(n_out)
            use_zy = (an[:, 1] < 0.5) & (an[:, 0] >= an[:, 2])
            use_xy = (an[:, 1] < 0.5) & (an[:, 0] < an[:, 2])
            u_c = np.where(use_zy, p_out[:, 2], p_out[:, 0])
            v_c = np.where(use_zy | use_xy, p_out[:, 1], p_out[:, 2])
            uv_out = np.column_stack([u_c, v_c]) * 0.25
        else:
            uv_out = np.asarray(uv, dtype=np.float32)[tris_v].reshape(-1, 2)
        if col.ndim == 1:
            c_out = np.broadcast_to(col, (len(p_out), 3))
        else:
            c_out = col[tris_v].reshape(-1, 3)
        verts = np.column_stack([p_out, n_out, uv_out, c_out])
        faces = np.arange(len(p_out), dtype=np.int32).reshape(-1, 3)
        _pack_cell(groups, kind, verts, faces)
    else:
        tri_pts = pts[tris]
        fn = np.cross(tri_pts[:, 1] - tri_pts[:, 0], tri_pts[:, 2] - tri_pts[:, 0])
        vn = np.zeros_like(pts)
        for k in range(3):
            np.add.at(vn, tris[:, k], fn)
        vn /= np.maximum(1e-8, np.linalg.norm(vn, axis=1, keepdims=True))
        uv_out = np.column_stack([pts[:, 0], pts[:, 2]]) * 0.25 if uv is None else np.asarray(uv, dtype=np.float32)
        c_out = np.broadcast_to(col, (len(pts), 3)) if col.ndim == 1 else col
        verts = np.column_stack([pts, vn, uv_out, c_out])
        _pack_cell(groups, kind, verts, tris)


def _rasterize_walk(zgrid: np.ndarray, pts_godot: np.ndarray, tris: np.ndarray, max_slope: float = 1.6) -> None:
    """Godot 메시 삼각형의 윗면을 HT12 보행 격자에 찍는다(tools/world/ground.py draw()와 동일)."""
    if len(tris) == 0:
        return
    p = pts_godot[:, [0, 2, 1]].astype(np.float64)
    p[:, :2] = (p[:, :2] * [1.0, -1.0] - [WALK_X0, WALK_Y0]) * WALK_SCALE
    for first in range(0, len(tris), 4096):
        tri = p[tris[first:first + 4096]]
        a, b, c = tri.transpose(1, 0, 2)
        u = b - a
        v = c - a
        normal = np.cross(u, v)
        valid = normal[:, 2] > np.hypot(normal[:, 0], normal[:, 1]) * WALK_SCALE / max_slope
        if not valid.any():
            continue
        lo = np.maximum(0, np.ceil(tri[:, :, :2].min(1) - 1e-5).astype(int))
        hi = np.minimum([WALK_W - 1, WALK_H - 1], np.floor(tri[:, :, :2].max(1) + 1e-5).astype(int))
        nx, ny = np.maximum(hi - lo + 1, 0).T
        counts = nx * ny * valid
        rep = np.repeat(np.arange(len(a)), counts)
        if not len(rep):
            continue
        offsets = np.arange(len(rep)) - (np.cumsum(counts) - counts)[rep]
        x = lo[rep, 0] + offsets % nx[rep]
        y = lo[rep, 1] + offsets // nx[rep]
        dx, dy = x - a[rep, 0], y - a[rep, 1]
        s = (dx * v[rep, 1] - dy * v[rep, 0]) / normal[rep, 2]
        t = (dy * u[rep, 0] - dx * u[rep, 1]) / normal[rep, 2]
        ok = (s >= -1e-5) & (t >= -1e-5) & (s + t <= 1.00001)
        heights = a[rep, 2] + s * u[rep, 2] + t * v[rep, 2]
        np.maximum.at(zgrid, (y[ok], x[ok]), heights[ok])


def _rail_east_height(x: np.ndarray, y: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """기존 rail_east.py 도로 중심선과의 거리 및 높이를 반환한다."""
    best_d = np.full_like(x, 1e9, dtype=np.float64)
    best_z = np.zeros_like(x, dtype=np.float64)
    for i in range(len(RAIL_EAST_PTS) - 1):
        a = RAIL_EAST_PTS[i]
        b = RAIL_EAST_PTS[i + 1]
        vx, vy = b[0] - a[0], b[1] - a[1]
        L2 = vx * vx + vy * vy
        t = np.clip(((x - a[0]) * vx + (y - a[1]) * vy) / L2, 0.0, 1.0)
        px, py = a[0] + t * vx, a[1] + t * vy
        d = np.hypot(x - px, y - py)
        closer = d < best_d
        best_d[closer] = d[closer]
        best_z[closer] = a[2] + t[closer] * (b[2] - a[2])
    return best_d, best_z


def _resample_line(pts: list[list[float]], max_step: float = 2.0) -> np.ndarray:
    arr = np.asarray(pts, dtype=np.float64)
    out = [arr[0]]
    for i in range(len(arr) - 1):
        d = float(np.linalg.norm(arr[i + 1] - arr[i]))
        n = max(1, int(math.ceil(d / max_step)))
        for k in range(1, n + 1):
            out.append(arr[i] + (arr[i + 1] - arr[i]) * (k / n))
    return np.asarray(out, dtype=np.float64)


def _polygon_earclip_tris(coords_2d: np.ndarray) -> np.ndarray:
    """Shapely constrained_delaunay_triangles / simple fan fallback으로 오목 다각형 윗면을 삼각분할한다."""
    from shapely.ops import triangulate
    poly = Polygon(coords_2d)
    if not poly.is_valid:
        poly = poly.buffer(0)
    if poly.geom_type == 'MultiPolygon':
        poly = max(poly.geoms, key=lambda g: g.area)
    ring = np.asarray(poly.exterior.coords)[:-1]
    # 4~8각 볼록에 가까우면 간단한 Ear-clipping
    # Shapely 2.1+ constrained_delaunay_triangles 사용
    try:
        from shapely import constrained_delaunay_triangles
        gc = constrained_delaunay_triangles(poly)
        tris = []
        for g in gc.geoms:
            if g.geom_type == 'Polygon' and g.area > 1e-6:
                c = np.asarray(g.exterior.coords)[:3]
                # CCW 보장
                cross = (c[1, 0] - c[0, 0]) * (c[2, 1] - c[0, 1]) - (c[1, 1] - c[0, 1]) * (c[2, 0] - c[0, 0])
                if cross < 0:
                    c = c[[0, 2, 1]]
                tris.append(c)
        if tris:
            return np.asarray(tris, dtype=np.float64)
    except Exception:
        pass
    # Fallback: centroid fan (for convex)
    c = ring.mean(axis=0)
    out = []
    for i in range(len(ring)):
        p0, p1 = ring[i], ring[(i + 1) % len(ring)]
        cross = (p0[0] - c[0]) * (p1[1] - c[1]) - (p0[1] - c[1]) * (p1[0] - c[0])
        out.append([c, p0, p1] if cross >= 0 else [c, p1, p0])
    return np.asarray(out, dtype=np.float64)


def _emit_prism(groups: dict, poly: Polygon, z_bot: float, z_top: float,
                wall_kind: str, wall_rgb, roof_kind: str, roof_rgb,
                roof_rise: float = 0.0, floors: int = 2) -> None:
    """실제 건물 윤곽(2D Polygon)을 단순 덩어리 프리즘(벽 + 평지붕/낮은 모임지붕)으로 생성한다.
    창과 기와는 원경 셰이더(Coast.gdshader)가 그린다. 벽의 U는 -1에서 칸 수만큼 줄고, V는 층수 × 32 + 처마에서 내려온 거리다."""
    if poly.is_empty or poly.area < 4.0:
        return
    if poly.geom_type == 'MultiPolygon':
        for sub in poly.geoms:
            _emit_prism(groups, sub, z_bot, z_top, wall_kind, wall_rgb, roof_kind, roof_rgb, roof_rise, floors)
        return
    ring = np.asarray(poly.exterior.coords)[:-1]
    if len(ring) < 3:
        return
    # CCW 정렬 (game x, y) -> 외곽 법선이 바깥을 향하도록
    area2 = np.sum(ring[:, 0] * np.roll(ring[:, 1], -1) - np.roll(ring[:, 0], -1) * ring[:, 1])
    if area2 < 0:
        ring = ring[::-1]

    # 벽면 (quad 2 triangles per edge)
    n = len(ring)
    w_pts = []
    w_uv = []
    w_tris = []
    for i in range(n):
        x0, y0 = ring[i]
        x1, y1 = ring[(i + 1) % n]
        if math.hypot(x1 - x0, y1 - y0) < 0.05:
            continue
        base = len(w_pts)
        # Godot (x, z, -y): CCW in (x, y) means edge (x0,y0)->(x1,y1) has outward normal (+dy, 0, +dx) in Godot!
        # Let's check: a=(x0,z0,-y0), b=(x1,z0,-y1), c=(x1,z1,-y1), d=(x0,z1,-y0)
        # (b-a) = (dx, 0, -dy), (c-a) = (dx, h, -dy)
        # cross(b-a, c-a) = (0* -dy - (-dy)*h, (-dy)*dx - dx*(-dy), dx*h - 0) = (+h*dy, 0, +h*dx) -> OUTWARD!
        w_pts.extend([
            [x0, z_bot, -y0],
            [x1, z_bot, -y1],
            [x1, z_top, -y1],
            [x0, z_top, -y0],
        ])
        w_tris.extend([[base, base + 1, base + 2], [base, base + 2, base + 3]])
        bays = max(1, round(math.hypot(x1 - x0, y1 - y0) / 2.86))
        foot = floors * 32.0 + z_top - z_bot
        w_uv.extend([[-1.0, foot], [-1.0 - bays, foot], [-1.0 - bays, floors * 32.0], [-1.0, floors * 32.0]])
    if w_tris:
        _add_mesh(groups, wall_kind, np.asarray(w_pts, dtype=np.float32), np.asarray(w_tris, dtype=np.int32), wall_rgb,
                  uv=np.asarray(w_uv, dtype=np.float32))

    # 지붕 윗면
    cap_tris_2d = _polygon_earclip_tris(ring)
    if len(cap_tris_2d):
        # cap_tris_2d: (M, 3, 2) CCW in (x, y) -> in Godot (x, z_top, -y), cross((x1-x0,0,-(y1-y0)), (x2-x0,0,-(y2-y0)))
        # = (0, (x1-x0)*(y2-y0) - (y1-y0)*(x2-x0), 0) -> Y > 0 (UP!)
        if roof_rise > 0.05 and len(ring) <= 6 and poly.convex_hull.area / max(poly.area, 1e-6) < 1.15:
            cx, cy = poly.centroid.x, poly.centroid.y
            r_pts = []
            r_tris = []
            for i in range(n):
                x0, y0 = ring[i]
                x1, y1 = ring[(i + 1) % n]
                base = len(r_pts)
                r_pts.extend([[x0, z_top, -y0], [x1, z_top, -y1], [cx, z_top + roof_rise, -cy]])
                r_tris.append([base, base + 1, base + 2])
            _add_mesh(groups, roof_kind, np.asarray(r_pts, dtype=np.float32), np.asarray(r_tris, dtype=np.int32), roof_rgb,
                      uv=np.asarray([[2.25, z_top - q[1]] for q in r_pts], dtype=np.float32))
        else:
            r_pts = np.empty((len(cap_tris_2d) * 3, 3), dtype=np.float32)
            flat2d = cap_tris_2d.reshape(-1, 2)
            r_pts[:, 0] = flat2d[:, 0]
            r_pts[:, 1] = z_top
            r_pts[:, 2] = -flat2d[:, 1]
            r_tris = np.arange(len(r_pts), dtype=np.int32).reshape(-1, 3)
            _add_mesh(groups, roof_kind, r_pts, r_tris, roof_rgb, uv=np.tile(np.float32([2.0, 0.0]), (len(r_pts), 1)))


def _emit_box_oriented(groups: dict, center_xy: tuple[float, float], z_bot: float, z_top: float,
                       sx: float, sy: float, angle_rad: float, kind: str, rgb,
                       top_sx: float | None = None, top_sy: float | None = None) -> None:
    """중심·크기·방위로 회전한 직육면체 또는 사각뿔대(삼층탑 덩어리용)를 만든다."""
    cx, cy = center_xy
    ca, sa = math.cos(angle_rad), math.sin(angle_rad)
    ux, uy = ca, sa
    vx, vy = -sa, ca
    tsx = sx if top_sx is None else top_sx
    tsy = sy if top_sy is None else top_sy

    def ring_pts(w, d, z):
        hw, hd = w * 0.5, d * 0.5
        # CCW in (x, y)
        local = [(-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)]
        return [[cx + lx * ux + ly * vx, z, -(cy + lx * uy + ly * vy)] for lx, ly in local]

    b = ring_pts(sx, sy, z_bot)
    t = ring_pts(tsx, tsy, z_top)
    pts = np.asarray(b + t, dtype=np.float32)
    tris = []
    # 4 sides (outward)
    for i in range(4):
        j = (i + 1) % 4
        tris.append([i, j, j + 4])
        tris.append([i, j + 4, i + 4])
    # top cap (upward)
    if tsx > 0.01 and tsy > 0.01:
        tris.append([4, 5, 6])
        tris.append([4, 6, 7])
    # bottom cap (downward, for overhanging eaves!)
    tris.append([0, 2, 1])
    tris.append([0, 3, 2])
    _add_mesh(groups, kind, pts, np.asarray(tris, dtype=np.int32), rgb)


def _emit_pagoda(groups: dict, pagoda: dict, hz_fn) -> Polygon:
    """삼층탑 단순 덩어리(기단 + 3층 체감 몸체 + 3단 모임지붕 + 상륜 기둥).
    위치·바닥높이·방향·밑면 크기는 OSM/GSI/1m DEM 기준, 층별 비례·높이는 추정."""
    cx, cy = pagoda['center']
    gz = float(pagoda['ground_z'])
    ang = math.radians(float(pagoda['angle_deg']))
    # 1m DEM 최저 바닥 아래 2.5m까지 석축 기단 매립
    z_min = float(pagoda['ground_z_range'][0])
    plinth_top = gz + 0.45

    # 석축 기단 (밑면 약 11.4 x 10.8m)
    sx0, sy0 = pagoda['footprint_size']
    base_s = min(sx0, sy0)
    _emit_box_oriented(groups, (cx, cy), z_min - 2.5, plinth_top,
                       sx0 + 0.4, sy0 + 0.4, ang, 'Masonry', [0.54, 0.52, 0.48])

    # 3층 단순 덩어리 (전체 높이 20m는 공개 관광 안내의 값, 층별 나눔은 어림)
    timber = [0.26, 0.22, 0.19]      # 공개 사진(위키미디어 공용, CC)의 검게 바랜 나무. OSM의 붉은색 표기는 실제와 다르다
    roof_dark = [0.27, 0.28, 0.30]   # 기와지붕 암회색
    spire_col = [0.36, 0.34, 0.30]

    tiers = [
        # (body_w, body_h, roof_base_w, roof_top_w, roof_h) — 추정 비례
        (base_s * 0.58, 3.5, base_s * 1.02, base_s * 0.54, 2.0),
        (base_s * 0.50, 2.4, base_s * 0.98, base_s * 0.46, 1.9),
        (base_s * 0.42, 2.2, base_s * 0.94, 0.55, 2.05),
    ]
    z = plinth_top
    for bw, bh, rbw, rtw, rh in tiers:
        _emit_box_oriented(groups, (cx, cy), z, z + bh, bw, bw, ang, 'Pagoda', timber)
        z += bh
        _emit_box_oriented(groups, (cx, cy), z - 0.15, z + rh, rbw, rbw, ang, 'Roof', roof_dark,
                           top_sx=rtw, top_sy=rtw)
        z += rh
    # 상륜 단순 기둥 (추정 높이 5.5m)
    _emit_box_oriented(groups, (cx, cy), z - 0.2, z + 5.5, 0.36, 0.36, ang, 'Pagoda', spire_col,
                       top_sx=0.14, top_sy=0.14)

    return Polygon(pagoda['poly']).buffer(0.45)


def _emit_ribbon(groups: dict, walk_tris: list, pts_3d: np.ndarray, half_w: float,
                 kind: str, rgb, skirt_kind: str = 'Masonry', skirt_rgb=None,
                 skirt_depth: float = 2.6, walkable: bool = True) -> None:
    """연속 3D 중심선(gx, gy, gz)을 따라 포장 리본과 양옆 옹벽 스커트를 만든다."""
    if len(pts_3d) < 2:
        return
    xy = pts_3d[:, :2]
    dxy = np.diff(xy, axis=0)
    lens = np.linalg.norm(dxy, axis=1)
    keep = np.concatenate([[True], lens > 0.05])
    pts_3d = pts_3d[keep]
    if len(pts_3d) < 2:
        return
    xy = pts_3d[:, :2]
    dxy = np.diff(xy, axis=0)
    unit = dxy / np.linalg.norm(dxy, axis=1, keepdims=True)
    tan = np.zeros_like(xy)
    tan[0] = unit[0]
    tan[-1] = unit[-1]
    if len(xy) > 2:
        tan[1:-1] = unit[:-1] + unit[1:]
        tlen = np.linalg.norm(tan[1:-1], axis=1, keepdims=True)
        bad = tlen[:, 0] < 1e-4
        tan[1:-1] = np.where(bad[:, None], unit[:-1], tan[1:-1] / np.maximum(tlen, 1e-4))
    # 좌측 법선 (-ty, tx) in game (x, y)
    left = np.column_stack([-tan[:, 1], tan[:, 0]])
    # 급격한 코너 마이터 폭 제한
    dot_m = np.sum(left * np.column_stack([-np.vstack([unit, unit[-1:]])[:, 1], np.vstack([unit, unit[-1:]])[:, 0]]), axis=1)
    miter = 1.0 / np.clip(dot_m, 0.65, 1.0)
    off = left * (half_w * miter)[:, None]

    L_xy = xy + off
    R_xy = xy - off
    z = pts_3d[:, 2]

    # Godot vertices: [L_i, R_i]
    n = len(pts_3d)
    top_pts = np.empty((2 * n, 3), dtype=np.float32)
    top_pts[0::2, 0] = L_xy[:, 0]
    top_pts[0::2, 1] = z
    top_pts[0::2, 2] = -L_xy[:, 1]
    top_pts[1::2, 0] = R_xy[:, 0]
    top_pts[1::2, 1] = z
    top_pts[1::2, 2] = -R_xy[:, 1]

    # Check winding: for segment i -> i+1 going along +x (y=0), L=(0,+w)->Godot(0,z,-w), R=(0,-w)->Godot(0,z,+w)
    # R0=(0,z,+w), R1=(1,z,+w), L1=(1,z,-w), L0=(0,z,-w)
    # cross(R1-R0, L1-R0) = (1,0,0) x (1,0,-2w) = (0, +2w, 0) -> UP!
    idx = np.arange(n - 1, dtype=np.int32)
    r0, r1, l0, l1 = 2 * idx + 1, 2 * idx + 3, 2 * idx, 2 * idx + 2
    top_tris = np.column_stack([r0, r1, l1, r0, l1, l0]).reshape(-1, 3)
    _add_mesh(groups, kind, top_pts, top_tris, rgb)
    if walkable:
        walk_tris.append((top_pts, top_tris))

    # 양옆 스커트(비탈 공백 방지)
    if skirt_depth > 0.0:
        s_rgb = [0.50, 0.48, 0.44] if skirt_rgb is None else skirt_rgb
        # Left outer side: top L_i -> L_{i+1}, bottom L_i - depth -> outward normal is left
        for side_pts, flip in [(top_pts[0::2], False), (top_pts[1::2], True)]:
            bot = side_pts.copy()
            bot[:, 1] -= skirt_depth
            s_pts = np.vstack([side_pts, bot])
            s_idx = np.arange(n - 1, dtype=np.int32)
            a, b, c, d = s_idx, s_idx + 1, s_idx + n + 1, s_idx + n
            if flip:
                s_tris = np.column_stack([a, b, c, a, c, d]).reshape(-1, 3)
            else:
                s_tris = np.column_stack([a, c, b, a, d, c]).reshape(-1, 3)
            _add_mesh(groups, skirt_kind, s_pts, s_tris, s_rgb)


def _emit_stairs(groups: dict, walk_tris: list, pts_3d: np.ndarray, half_w: float,
                 max_riser: float = 0.175, skirt_depth: float = 2.6, walkable: bool = True) -> int:
    """3D 구간을 실제 디딤판(수평) + 챌판(수직) 계단으로 분할해 생성한다. 반환값은 생성된 단 수."""
    tread_pts, tread_tris = [], []
    riser_pts, riser_tris = [], []
    skirt_pts, skirt_tris = [], []
    step_count = 0

    for i in range(len(pts_3d) - 1):
        p0, p1 = pts_3d[i], pts_3d[i + 1]
        dx, dy, dz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        seg_len = math.hypot(dx, dy)
        if seg_len < 0.08:
            continue
        ux, uy = dx / seg_len, dy / seg_len
        lx, ly = -uy * half_w, ux * half_w

        # 단 수 결정: 단높이 <= max_riser, 디딤폭 >= 0.25m (최소 1단)
        n_by_rise = max(1, int(math.ceil(abs(dz) / max_riser)))
        n_by_run = max(1, int(math.floor(seg_len / 0.26)))
        n_steps = min(n_by_rise, max(1, n_by_run)) if abs(dz) > 0.05 else 1
        # 만약 경사가 매우 급해 단높이가 여전히 > 0.24m이면 디딤 0.18m까지 허용해 보행 제한(0.30m) 준수
        if abs(dz) / n_steps > 0.24:
            n_steps = max(n_steps, int(math.ceil(abs(dz) / 0.22)))

        for k in range(n_steps):
            t0 = k / n_steps
            t1 = (k + 1) / n_steps
            ax, ay = p0[0] + dx * t0, p0[1] + dy * t0
            bx, by = p0[0] + dx * t1, p0[1] + dy * t1
            z_prev = p0[2] + dz * t0
            z_curr = p0[2] + dz * t1
            # 오르막이면 앞쪽에서 올라가고, 내리막이면 앞쪽 높이를 유지하다 끝에서 내려간다
            z_tread = z_curr if dz >= 0 else z_prev

            # 디딤판 (수평 윗면, Godot UP winding: R0->R1->L1, R0->L1->L0)
            tb = len(tread_pts)
            r0 = [ax - lx, z_tread, -(ay - ly)]
            r1 = [bx - lx, z_tread, -(by - ly)]
            l1 = [bx + lx, z_tread, -(by + ly)]
            l0 = [ax + lx, z_tread, -(ay + ly)]
            tread_pts.extend([r0, r1, l1, l0])
            tread_tris.extend([[tb, tb + 1, tb + 2], [tb, tb + 2, tb + 3]])

            # 챌판 (수직면)
            if abs(z_curr - z_prev) > 0.015:
                rb = len(riser_pts)
                if dz > 0:
                    # 앞쪽(a)에서 z_prev -> z_curr 수직면 (진행 반대 방향을 향함)
                    p_rb = [ax - lx, z_prev - 0.04, -(ay - ly)]
                    p_lb = [ax + lx, z_prev - 0.04, -(ay + ly)]
                    p_lt = [ax + lx, z_curr, -(ay + ly)]
                    p_rt = [ax - lx, z_curr, -(ay - ly)]
                    riser_pts.extend([p_lb, p_rb, p_rt, p_lt])
                    riser_tris.extend([[rb, rb + 1, rb + 2], [rb, rb + 2, rb + 3]])
                else:
                    # 뒤쪽(b)에서 z_curr -> z_prev 수직면 (진행 방향을 향함)
                    p_rb = [bx - lx, z_curr - 0.04, -(by - ly)]
                    p_lb = [bx + lx, z_curr - 0.04, -(by + ly)]
                    p_lt = [bx + lx, z_prev, -(by + ly)]
                    p_rt = [bx - lx, z_prev, -(by - ly)]
                    riser_pts.extend([p_rb, p_lb, p_lt, p_rt])
                    riser_tris.extend([[rb, rb + 1, rb + 2], [rb, rb + 2, rb + 3]])

            # 양옆 스커트
            if skirt_depth > 0.0:
                zb = min(z_prev, z_curr) - skirt_depth
                # Left side
                sb = len(skirt_pts)
                skirt_pts.extend([l0, l1, [l1[0], zb, l1[2]], [l0[0], zb, l0[2]]])
                skirt_tris.extend([[sb, sb + 2, sb + 1], [sb, sb + 3, sb + 2]])
                # Right side
                sb = len(skirt_pts)
                skirt_pts.extend([r0, r1, [r1[0], zb, r1[2]], [r0[0], zb, r0[2]]])
                skirt_tris.extend([[sb, sb + 1, sb + 2], [sb, sb + 2, sb + 3]])
            step_count += 1

    if tread_tris:
        tp = np.asarray(tread_pts, dtype=np.float32)
        tt = np.asarray(tread_tris, dtype=np.int32)
        _add_mesh(groups, 'Stair', tp, tt, [0.65, 0.63, 0.59])
        if walkable:
            walk_tris.append((tp, tt))
    if riser_tris:
        _add_mesh(groups, 'Stair', np.asarray(riser_pts, dtype=np.float32),
                  np.asarray(riser_tris, dtype=np.int32), [0.45, 0.44, 0.41])
    if skirt_tris:
        _add_mesh(groups, 'Masonry', np.asarray(skirt_pts, dtype=np.float32),
                  np.asarray(skirt_tris, dtype=np.int32), [0.51, 0.49, 0.45])
    return step_count


def _emit_flat_pad(groups: dict, walk_tris: list, poly: Polygon, z_top: float,
                   kind: str, rgb, skirt_depth: float = 2.5, walkable: bool = True) -> None:
    """광장·탑 앞 마당·로프웨이 역 앞 포장 평면과 측면 석축을 만든다."""
    if poly.is_empty or poly.area < 1.0:
        return
    if poly.geom_type == 'MultiPolygon':
        for sub in poly.geoms:
            _emit_flat_pad(groups, sub, z_top, kind, rgb, skirt_depth, walkable)
        return
    ring = np.asarray(poly.exterior.coords)[:-1]
    area2 = np.sum(ring[:, 0] * np.roll(ring[:, 1], -1) - np.roll(ring[:, 0], -1) * ring[:, 1])
    if area2 < 0:
        ring = ring[::-1]
    cap = _polygon_earclip_tris(ring)
    if len(cap):
        pts = np.empty((len(cap) * 3, 3), dtype=np.float32)
        f2 = cap.reshape(-1, 2)
        pts[:, 0] = f2[:, 0]
        pts[:, 1] = z_top
        pts[:, 2] = -f2[:, 1]
        tris = np.arange(len(pts), dtype=np.int32).reshape(-1, 3)
        _add_mesh(groups, kind, pts, tris, rgb)
        if walkable:
            walk_tris.append((pts, tris))
    if skirt_depth > 0.0:
        w_pts, w_tris = [], []
        n = len(ring)
        for i in range(n):
            x0, y0 = ring[i]
            x1, y1 = ring[(i + 1) % n]
            b = len(w_pts)
            w_pts.extend([[x0, z_top - skirt_depth, -y0], [x1, z_top - skirt_depth, -y1],
                          [x1, z_top, -y1], [x0, z_top, -y0]])
            w_tris.extend([[b, b + 1, b + 2], [b, b + 2, b + 3]])
        _add_mesh(groups, 'Masonry', np.asarray(w_pts, dtype=np.float32),
                  np.asarray(w_tris, dtype=np.int32), [0.51, 0.49, 0.45])


def _build_walk_graph(z_cm: np.ndarray, max_rise_cm: int = 28):
    """유효 보행 셀만 추려 C 속도의 scipy.sparse 보행 그래프(4방향 인접 |Δz|<=max_rise_cm)를 만든다."""
    from scipy.sparse import csr_matrix
    h, w = z_cm.shape
    flat = z_cm.ravel()
    valid_2d = z_cm > WALK_VOID
    # 경계(VOID)뿐 아니라 28cm를 넘는 계단 옆 단차도 장애물 경계로 보아 길 한가운데로 경로를 유도한다.
    cliff = ~valid_2d
    z32 = z_cm.astype(np.int32)
    dx_bad = valid_2d[:, :-1] & valid_2d[:, 1:] & (np.abs(z32[:, :-1] - z32[:, 1:]) > max_rise_cm)
    dy_bad = valid_2d[:-1, :] & valid_2d[1:, :] & (np.abs(z32[:-1, :] - z32[1:, :]) > max_rise_cm)
    cliff[:, :-1] |= dx_bad
    cliff[:, 1:] |= dx_bad
    cliff[:-1, :] |= dy_bad
    cliff[1:, :] |= dy_bad
    clearance = ndimage.distance_transform_edt(~cliff).astype(np.float32).ravel()

    cells = np.flatnonzero(flat > WALK_VOID)
    inv = np.full(flat.size, -1, dtype=np.int32)
    inv[cells] = np.arange(len(cells), dtype=np.int32)
    cx = cells % w
    cy = cells // w

    rows, cols, weights = [], [], []
    for step, ok_bound in ((1, cx < w - 1), (w, cy < h - 1)):
        c0 = cells[ok_bound]
        c1 = c0 + step
        u = inv[c0]
        v = inv[c1]
        ok = (v >= 0) & (np.abs(flat[c0].astype(np.int32) - flat[c1].astype(np.int32)) <= max_rise_cm)
        u, v = u[ok], v[ok]
        c0_ok, c1_ok = c0[ok], c1[ok]
        clr = np.minimum(clearance[c0_ok], clearance[c1_ok])
        wt = np.where(clr >= 4.0, 1.0, 1.0 + (4.0 - clr) * 2.2).astype(np.float32)
        rows.extend([u, v])
        cols.extend([v, u])
        weights.extend([wt, wt])

    i = np.concatenate(rows)
    j = np.concatenate(cols)
    d = np.concatenate(weights)
    graph = csr_matrix((d, (i, j)), shape=(len(cells), len(cells)))
    return graph, cells, inv, clearance.reshape(h, w)


def _snap_cell(z_cm: np.ndarray, clearance: np.ndarray, inv: np.ndarray, xy: tuple[float, float]) -> int | None:
    h, w = z_cm.shape
    cx0 = int(round((xy[0] - WALK_X0) * WALK_SCALE))
    cy0 = int(round((xy[1] - WALK_Y0) * WALK_SCALE))
    best = None
    best_score = -1.0
    for r in range(0, 64):
        for dy in range(-r, r + 1):
            xs = (-r, r) if abs(dy) < r else range(-r, r + 1)
            for dx in xs:
                nx, ny = cx0 + dx, cy0 + dy
                if 0 <= nx < w and 0 <= ny < h:
                    idx = int(inv[ny * w + nx])
                    if idx >= 0:
                        clr = float(clearance[ny, nx])
                        if clr >= 3.0:
                            return idx
                        if clr > best_score:
                            best_score = clr
                            best = idx
        if best is not None and r >= 6:
            return best
    return best


def _extract_path(z_cm: np.ndarray, cells: np.ndarray, pred_row: np.ndarray,
                  s_idx: int, g_idx: int) -> list[list[float]] | None:
    if g_idx != s_idx and pred_row[g_idx] < 0:
        return None
    w = z_cm.shape[1]
    chain = []
    cur = g_idx
    while cur != s_idx:
        if cur < 0:
            return None
        chain.append(int(cells[cur]))
        cur = int(pred_row[cur])
    chain.append(int(cells[s_idx]))
    chain.reverse()
    pts = [[round(WALK_X0 + (c % w) / WALK_SCALE, 2),
            round(WALK_Y0 + (c // w) / WALK_SCALE, 2),
            round(int(z_cm.flat[c]) * 0.01, 2)] for c in chain]
    # 꺾이는 모서리(0.14m 편차)를 보존하면서 최대 1.4m 간격으로 간추린다.
    line = LineString([(p[0], p[1]) for p in pts]).simplify(0.14, preserve_topology=False)
    coords = list(line.coords)
    out = []
    for i in range(len(coords)):
        x, y = coords[i]
        if out:
            px, py = out[-1][0], out[-1][1]
            d = math.hypot(x - px, y - py)
            n = max(1, int(math.ceil(d / 1.4)))
            for k in range(1, n + 1):
                mx = px + (x - px) * (k / n)
                my = py + (y - py) * (k / n)
                cx = min(w - 1, max(0, int(round((mx - WALK_X0) * WALK_SCALE))))
                cy = min(z_cm.shape[0] - 1, max(0, int(round((my - WALK_Y0) * WALK_SCALE))))
                out.append([round(mx, 2), round(my, 2), round(int(z_cm[cy, cx]) * 0.01, 2)])
        else:
            cx = min(w - 1, max(0, int(round((x - WALK_X0) * WALK_SCALE))))
            cy = min(z_cm.shape[0] - 1, max(0, int(round((y - WALK_Y0) * WALK_SCALE))))
            out.append([round(x, 2), round(y, 2), round(int(z_cm[cy, cx]) * 0.01, 2)])
    return out


@lru_cache(maxsize=1)
def _surface() -> dict:
    """길·계단·철길과 그 높이에 맞춰 깎은 흙까지 만든다. coast.py가 원경 땅을 낮출 때와 bake()가 함께 쓴다."""
    dem_npz = np.load(DATA_DIR / 'dem.npz')
    x0 = int(dem_npz['x0'])
    y0 = int(dem_npz['y0'])
    h_raw = dem_npz['h'].astype(np.float64) * 0.01
    ny, nx = h_raw.shape
    feat = json.loads((DATA_DIR / 'features.json').read_text(encoding='utf-8'))

    gx = np.arange(x0, x0 + nx, dtype=np.float64)
    gy = np.arange(y0, y0 + ny, dtype=np.float64)
    xx, yy = np.meshgrid(gx, gy)

    # 1. 지형 높이 보정 (1m DEM 기반 + 고가 하부/지하도 굴착 + 기존 경계 정합)
    h_mod = h_raw.copy()

    # 1a. 동쪽 철도 고가 하부 (x=824..856, y=602..632): 1m DEM의 고가 상판(10.8m)을 도로 높이(5.85~6.35m)로 굴착
    v_a = np.array([852.2, 619.2])
    v_b = np.array([825.0, 620.0])
    v_dir = v_b - v_a
    v_len2 = float(np.dot(v_dir, v_dir))
    sub_v = (xx >= 818) & (xx <= 862) & (yy >= 600) & (yy <= 638)
    vt = np.clip(((xx[sub_v] - v_a[0]) * v_dir[0] + (yy[sub_v] - v_a[1]) * v_dir[1]) / v_len2, 0.0, 1.0)
    vpx, vpy = v_a[0] + vt * v_dir[0], v_a[1] + vt * v_dir[1]
    vd = np.hypot(xx[sub_v] - vpx, yy[sub_v] - vpy)
    v_target = VIADUCT_Z0 + vt * (VIADUCT_Z1 - VIADUCT_Z0)
    # 9m 이내는 완전 도로 높이, 9~15m는 부드럽게 원지형으로 복귀
    vw = np.clip((15.0 - vd) / 6.0, 0.0, 1.0)
    # 고가 아래 구간의 높은 값만 낮춘다(주변 낮은 지반은 건드리지 않음)
    h_mod[sub_v] = np.where(vw > 0, h_mod[sub_v] * (1.0 - vw) + np.minimum(h_mod[sub_v], v_target) * vw, h_mod[sub_v])

    # 1b. 철길 지하도 (648.0, 312.2) -> (643.6, 319.3) -> (639.3, 326.4)
    u_a = np.array([648.0, 312.2])
    u_b = np.array([639.3, 326.4])
    u_dir = u_b - u_a
    u_len2 = float(np.dot(u_dir, u_dir))
    sub_u = (xx >= 633) & (xx <= 654) & (yy >= 306) & (yy <= 333)
    ut = np.clip(((xx[sub_u] - u_a[0]) * u_dir[0] + (yy[sub_u] - u_a[1]) * u_dir[1]) / u_len2, 0.0, 1.0)
    upx, upy = u_a[0] + ut * u_dir[0], u_a[1] + ut * u_dir[1]
    ud = np.hypot(xx[sub_u] - upx, yy[sub_u] - upy)
    # 남쪽 6.5m -> 중앙 6.1m -> 북쪽 8.4m
    u_target = np.where(ut < 0.5, 6.50 + (6.10 - 6.50) * (ut * 2.0), 6.10 + (8.40 - 6.10) * ((ut - 0.5) * 2.0))
    uw = np.clip((4.5 - ud) / 2.2, 0.0, 1.0) * (ut > 0.02) * (ut < 0.98)
    h_mod[sub_u] = np.where(uw > 0, h_mod[sub_u] * (1.0 - uw) + np.minimum(h_mod[sub_u], u_target) * uw, h_mod[sub_u])

    # 1c. 기존 rail_east.py 겹침 구간(x=385..504): 기존 Roads.glb 아스팔트와 z-fighting 방지
    re_dist, re_z = _rail_east_height(xx, yy)
    re_mask = (xx <= 504.0) & (re_dist < 8.0)
    h_mod[re_mask] = np.minimum(h_mod[re_mask], re_z[re_mask] - 0.16)

    # 1d. 외곽 동쪽/북쪽 10m 이음부를 coast.npz 높이에 맞춰 자연스럽게 잇기
    if COAST_NPZ.exists():
        cgrid = np.load(COAST_NPZ)
        cx0, cy0 = float(cgrid['x'][0]), float(cgrid['y'][0])
        ch = cgrid['h'].astype(np.float64) * 0.1
        c_sample = ndimage.map_coordinates(ch, [(yy - cy0) / 10.0, (xx - cx0) / 10.0], order=1, mode='nearest')
        rim = np.maximum(np.clip((xx - 923.0) / 12.0, 0.0, 1.0), np.clip((yy - 633.0) / 12.0, 0.0, 1.0))
        land = h_raw > 0.35
        h_mod[land] = h_mod[land] * (1.0 - rim[land]) + (c_sample[land] - 0.20) * rim[land]

    def hz_mod(x: float, y: float) -> float:
        return float(ndimage.map_coordinates(h_mod, [[y - y0], [x - x0]], order=1, mode='nearest')[0])

    groups: dict = defaultdict(list)
    walk_tris: list[tuple[np.ndarray, np.ndarray]] = []
    # 지형 아래로 살짝 눌러 z-fighting을 막을 도로 영역 수집
    road_footprints: list[Polygon] = []
    stair_count_total = 0
    promoted_stair_segments = 0

    # 2. 도로·골목·계단·상점가 생성
    # 기존 rail_east.py(x<=502.5)와 겹치는 차도는 시각 중복을 피하고, x=502.5 이후부터 새 포장 생성
    rail_east_strip = LineString(RAIL_EAST_PTS[:, :2]).buffer(7.4)

    # 삼층탑 앞 평탄 마당·진입로 및 로프웨이 역 광장 먼저 정의
    pagoda_info = feat['pagoda']
    pcx, pcy = pagoda_info['center']
    pgz = float(pagoda_info['ground_z'])
    pagoda_ang = math.radians(float(pagoda_info['angle_deg']))

    # 탑 앞·서쪽·동쪽을 감싸는 단순 마당(높이 pgz=42.25m, OSM way 665815456 / 683812575 / 403817509와 계단 연결)
    pagoda_plinth_poly = _emit_pagoda(groups, pagoda_info, hz_mod)
    pagoda_terrace_outer = Polygon(pagoda_info['poly']).buffer(4.6, join_style='mitre')
    _emit_flat_pad(groups, walk_tris, pagoda_terrace_outer, pgz + 0.02, 'Paving', [0.58, 0.56, 0.52], skirt_depth=3.5)
    road_footprints.append(pagoda_terrace_outer)

    # 탑 앞 마당과 주변 실측 길(way 683812575, way 665815456, way 403817509)을 끊김 없이 잇는 짧은 계단/경사로
    # 탑 남서쪽 (618.5, 536.0) -> way 665815456 (605.8, 538.0) & (614.7, 555.5)
    # 탑 남동쪽 (635.5, 539.0) -> way 403817509 / 683812575 (646.7, 547.3) & (650.9, 536.7)
    pagoda_links = [
        [(622.0, 549.5, pgz + 0.02), (621.0, 556.3, hz_mod(621.0, 556.3) + 0.05)],
        [(620.0, 543.0, pgz + 0.02), (614.7, 555.5, hz_mod(614.7, 555.5) + 0.05)],
        [(619.0, 538.5, pgz + 0.02), (605.8, 538.0, hz_mod(605.8, 538.0) + 0.05)],
        [(635.0, 543.0, pgz + 0.02), (646.7, 547.3, hz_mod(646.7, 547.3) + 0.05)],
        [(635.0, 537.5, pgz + 0.02), (649.4, 533.8, hz_mod(649.4, 533.8) + 0.05)],
        [(635.5, 540.0, pgz + 0.02), (650.9, 536.7, hz_mod(650.9, 536.7) + 0.05)],
    ]
    for link in pagoda_links:
        p3 = np.asarray(link, dtype=np.float64)
        p3_sub = _resample_line(p3[:, :2].tolist(), 1.5)
        t_u = np.linspace(0.0, 1.0, len(p3_sub))
        z_u = p3[0, 2] * (1.0 - t_u) + p3[-1, 2] * t_u
        seg3 = np.column_stack([p3_sub, z_u])
        seg_len = float(np.linalg.norm(p3[-1, :2] - p3[0, :2]))
        if abs(p3[-1, 2] - p3[0, 2]) / max(seg_len, 0.1) > 0.18:
            stair_count_total += _emit_stairs(groups, walk_tris, seg3, 1.25)
        else:
            _emit_ribbon(groups, walk_tris, seg3, 1.25, 'Paving', [0.56, 0.54, 0.50])
        road_footprints.append(LineString(p3[:, :2]).buffer(1.5))

    # 로프웨이 하부역 (EPL_ROPEWAY_LOWER) 및 앞 광장
    rw_info = feat['ropeway_station']
    rw_poly = Polygon(rw_info['poly'])
    rw_gz = float(rw_info['ground_z'])
    _emit_prism(groups, rw_poly, min(rw_info['ground_z_range']) - 1.5, rw_gz + float(rw_info['estimated_height_m']),
                'House', [0.80, 0.79, 0.76], 'House', [0.44, 0.45, 0.46])
    # 로프웨이 역 동쪽/남쪽 진입 광장 (OSM way 599997417/454313736/599997418과 연결)
    rw_plaza = Polygon([
        (778.0, 601.0), (812.0, 601.0), (816.0, 620.0), (790.0, 620.0), (778.0, 610.0)
    ]).difference(rw_poly.buffer(0.15))
    _emit_flat_pad(groups, walk_tris, rw_plaza, rw_gz - 0.15, 'Paving', [0.55, 0.54, 0.51], skirt_depth=2.0)
    road_footprints.append(rw_plaza)
    # 로프웨이 역 앞(808, 615) -> 동쪽 철도 고가 서쪽(825, 620) 직접 연결 보행로
    rw_to_viaduct = np.array([
        [803.5, 615.5, rw_gz - 0.15],
        [814.0, 617.8, 6.55],
        [825.0, 620.0, VIADUCT_Z1 + 0.05],
    ], dtype=np.float64)
    _emit_ribbon(groups, walk_tris, rw_to_viaduct, 3.0, 'Paving', [0.46, 0.46, 0.45])
    road_footprints.append(LineString(rw_to_viaduct[:, :2]).buffer(3.2))

    # 기존 상점가 동쪽 끝(382.6, 119.5 ~ 388.8, 117.8, z=3.96m) 이음 패드
    arcade_seam = np.array([
        [384.0, 118.5, 3.96],
        [388.5, 118.2, 3.96],
        [395.0, 121.0, hz_mod(395.0, 121.0) + 0.04],
    ], dtype=np.float64)
    _emit_ribbon(groups, walk_tris, arcade_seam, 3.2, 'Paving', [0.58, 0.56, 0.52], skirt_depth=1.5)
    road_footprints.append(LineString(arcade_seam[:, :2]).buffer(3.4))

    # 기존 rail_east.py 동쪽 끝(398..502.5) 보행 격자 전용 이음 + (502.5, 213.25, 9.25m) -> (542, 234, 5.5m) 경사 연결
    re_walk_src = np.vstack([[398.0, 162.2, 5.18], RAIL_EAST_PTS[1:]])
    re_walk_pts = _resample_line(re_walk_src[:, :2].tolist(), 2.0)
    # 선형 보간 높이
    re_s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(re_walk_src[:, :2], axis=0), axis=1))])
    rw_s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(re_walk_pts, axis=0), axis=1))])
    re_walk_z = np.interp(rw_s, re_s, re_walk_src[:, 2]) + 0.015
    re_walk_3d = np.column_stack([re_walk_pts, re_walk_z])
    # 시각 메시는 Roads.glb에 이미 있으므로 walk_tris에만 넣기 위해 임시 빈 groups에 생성
    _tmp_g: dict = defaultdict(list)
    _emit_ribbon(_tmp_g, walk_tris, re_walk_3d, 6.6, 'Paving', [0.3, 0.3, 0.3], skirt_depth=0.0, walkable=True)
    # 502.5 이후 실지형(1m DEM)으로 부드럽게 내려오는 연결 경사로(추정 이음 구간)
    re_ramp_xy = _resample_line([[502.48, 213.25], [522.0, 223.5], [542.0, 234.0]], 2.0)
    re_ramp_t = np.linspace(0.0, 1.0, len(re_ramp_xy))
    re_ramp_z = 9.26 * (1.0 - re_ramp_t) + (hz_mod(542.0, 234.0) + 0.05) * re_ramp_t
    _emit_ribbon(groups, walk_tris, np.column_stack([re_ramp_xy, re_ramp_z]), 4.5, 'Paving', [0.27, 0.28, 0.30], skirt_depth=3.0)
    road_footprints.append(LineString(re_ramp_xy).buffer(4.8))

    # 모든 OSM + GSI 도로/골목/계단 생성
    for r in feat['roads']:
        if r.get('overpass'):
            # 육교는 아래 전용 2층 구조체에서 따로 생성한다
            continue
        pts_raw = r['pts']
        ls = LineString(pts_raw)
        if not ls.intersects(EAST_POLY):
            continue
        # EAST_POLY와 교차하는 부분만 유지 (끝점 연결성 유지를 위해 3m 여유)
        clipped = ls.intersection(EAST_POLY.buffer(3.0))
        if clipped.is_empty:
            continue
        sub_lines = list(clipped.geoms) if clipped.geom_type == 'MultiLineString' else ([clipped] if clipped.geom_type == 'LineString' else [])

        kind = r['kind']
        width = float(r['width'])
        half_w = max(0.85, min(width * 0.5, 6.0))
        if kind == 'arcade':
            half_w = max(2.4, min(half_w, 3.4))
        elif kind == 'steps':
            half_w = max(0.95, min(half_w, 1.8))
        elif kind == 'footway':
            half_w = max(0.90, min(half_w, 1.6))

        for sub in sub_lines:
            if sub.length < 0.4:
                continue
            # 기존 rail_east 구간(x<=503) 위에 완전히 덮이는 차도는 중복 방지
            if kind == 'road' and sub.covered_by(rail_east_strip):
                continue

            xy = _resample_line(list(sub.coords), max_step=1.8)
            zs = np.array([hz_mod(p[0], p[1]) for p in xy], dtype=np.float64)

            # 특수 구간 높이 보정
            if r.get('underpass'):
                # 철길 지하도: 남쪽(648,312.2)=6.50 -> 중앙 6.10 -> 북쪽(639.3,326.4)=8.40
                u_a = np.array([648.0, 312.2])
                u_b = np.array([639.3, 326.4])
                uv = u_b - u_a
                ut = np.clip(((xy[:, 0] - u_a[0]) * uv[0] + (xy[:, 1] - u_a[1]) * uv[1]) / float(np.dot(uv, uv)), 0.0, 1.0)
                zs = np.where(ut < 0.5, 6.50 - 0.80 * ut, 6.10 + 4.60 * (ut - 0.5))
            elif r.get('under_viaduct'):
                # 동쪽 철도 고가 하부: 5.85~6.35m 선형 보간
                for k_i, (px, py) in enumerate(xy):
                    if 820 <= px <= 858 and 605 <= py <= 632:
                        vt = float(np.clip(((px - v_a[0]) * v_dir[0] + (py - v_a[1]) * v_dir[1]) / v_len2, 0.0, 1.0))
                        zs[k_i] = min(zs[k_i], VIADUCT_Z0 + vt * (VIADUCT_Z1 - VIADUCT_Z0))

            # 기존 상점가 서쪽 끝(x<393, y<125)은 walk.bin(3.96m)에 부드럽게 맞춤
            if kind == 'arcade':
                seam_m = (xy[:, 0] < 395.0) & (xy[:, 1] < 126.0)
                if seam_m.any():
                    w_seam = np.clip((395.0 - xy[seam_m, 0]) / 10.0, 0.0, 1.0)
                    zs[seam_m] = zs[seam_m] * (1.0 - w_seam) + 3.96 * w_seam

            # 경미한 1D 스무딩(양 끝점은 유지해 교차로 단차 0 유지)
            if len(zs) >= 5 and kind != 'steps' and not r.get('underpass'):
                zs_s = zs.copy()
                zs_s[1:-1] = 0.25 * zs[:-2] + 0.50 * zs[1:-1] + 0.25 * zs[2:]
                zs = zs_s

            pts_3d = np.column_stack([xy, zs + 0.05])
            road_footprints.append(sub.buffer(half_w + 0.25))

            # 계단 vs 비탈 구분
            # 1) OSM highway=steps 또는 GSI 石段 또는 지하도 북쪽 경사 -> 계단
            # 2) 일반 골목/보행로라도 구간 경사 |Δz/ds| > 0.22 (약 12.4도)인 구간만 자동으로 계단 승격!
            explicit_stair = (kind == 'steps') or bool(r.get('gsi_stone_steps'))
            if explicit_stair:
                stair_count_total += _emit_stairs(groups, walk_tris, pts_3d, half_w)
            elif kind == 'arcade':
                _emit_ribbon(groups, walk_tris, pts_3d, half_w, 'Paving', [0.59, 0.57, 0.53], skirt_depth=1.8)
            elif kind == 'road':
                _emit_ribbon(groups, walk_tris, pts_3d, half_w, 'Paving', [0.25, 0.26, 0.28], skirt_depth=2.4)
            else:
                # 비탈 vs 급경사 계단 구간별 분리
                seg_d = np.linalg.norm(np.diff(xy, axis=0), axis=1)
                seg_dz = np.abs(np.diff(zs))
                seg_grade = seg_dz / np.maximum(seg_d, 0.05)
                is_steep = seg_grade > 0.22
                if not is_steep.any():
                    _emit_ribbon(groups, walk_tris, pts_3d, half_w, 'Paving', [0.51, 0.50, 0.48], skirt_depth=2.4)
                elif is_steep.all():
                    promoted_stair_segments += 1
                    stair_count_total += _emit_stairs(groups, walk_tris, pts_3d, half_w)
                else:
                    # 연속된 급경사/완경사 덩어리별로 나눠서 계단/비탈 생성
                    run_start = 0
                    for k_i in range(1, len(is_steep) + 1):
                        if k_i == len(is_steep) or is_steep[k_i] != is_steep[run_start]:
                            chunk = pts_3d[run_start:k_i + 1]
                            if is_steep[run_start]:
                                promoted_stair_segments += 1
                                stair_count_total += _emit_stairs(groups, walk_tris, chunk, half_w)
                            else:
                                _emit_ribbon(groups, walk_tris, chunk, half_w, 'Paving', [0.51, 0.50, 0.48], skirt_depth=2.4)
                            run_start = k_i

    # 3. 보행 육교 (x=470..499, y=198..215, 2층 구조체: OSM 실측 평면 좌표, 상판 높이 11.5m 추정)
    op = OVERPASS_SPEC
    sf_z = hz_mod(*op['south_foot']) + 0.05
    nf_z = hz_mod(*op['north_foot']) + 0.05
    dk_z = float(op['deck_z'])
    hw_op = float(op['half_width'])
    op_s_stairs = np.array([[*op['south_foot'], sf_z], [*op['south_top'], dk_z]], dtype=np.float64)
    op_deck = np.array([[*op['south_top'], dk_z], [*op['mid_top'], dk_z], [*op['north_top'], dk_z]], dtype=np.float64)
    op_n_stairs = np.array([[*op['north_top'], dk_z], [*op['north_foot'], nf_z]], dtype=np.float64)
    # 육교는 2층 구조체이므로 walk_tris(1층 격자)에 넣지 않고 EastPagodaWalk.gd가 floor_for()로 처리!
    stair_count_total += _emit_stairs(groups, walk_tris, op_s_stairs, hw_op, max_riser=0.18, skirt_depth=0.4, walkable=False)
    _emit_ribbon(groups, walk_tris, op_deck, hw_op, 'Wall', [0.64, 0.65, 0.66], skirt_kind='Wall', skirt_depth=0.55, walkable=False)
    stair_count_total += _emit_stairs(groups, walk_tris, op_n_stairs, hw_op, max_riser=0.18, skirt_depth=0.4, walkable=False)
    # 육교 교각 3개 (단순 사각 기둥)
    for px, py in (op['south_top'], op['mid_top'], op['north_top']):
        _emit_box_oriented(groups, (px, py), hz_mod(px, py) - 1.5, dk_z - 0.4, 0.85, 0.85, 0.0, 'Wall', [0.58, 0.58, 0.57])

    # 4. JR 산요 본선 철도 도상(Ballast) 및 고가교/지하도 상판
    rail_polys_ground = []
    xing_circle = Point(*LEVEL_XING_PT).buffer(6.5)
    underpass_box = UNDERPASS_LINE.buffer(4.5)
    viaduct_box = VIADUCT_ROAD.buffer(9.0)
    for rl in feat['railways']:
        ls = LineString(rl['pts']).intersection(EAST_POLY.buffer(5.0))
        if ls.is_empty:
            continue
        subs = list(ls.geoms) if ls.geom_type == 'MultiLineString' else ([ls] if ls.geom_type == 'LineString' else [])
        for sub in subs:
            if sub.length < 1.0:
                continue
            xy = _resample_line(list(sub.coords), 2.5)
            if rl.get('elevated'):
                # 동쪽 철도 고가교 상판 (z=10.65m, 두께 0.95m, 아래로 도로 통과!)
                zs = np.full(len(xy), VIADUCT_DECK_Z, dtype=np.float64)
                _emit_ribbon(groups, walk_tris, np.column_stack([xy, zs]), 3.6, 'Ballast', [0.46, 0.44, 0.41],
                             skirt_kind='Wall', skirt_rgb=[0.56, 0.56, 0.55], skirt_depth=0.95, walkable=False)
                # 양쪽 교대 (고가 시작·끝 지점)
                for ex, ey in (xy[0], xy[-1]):
                    _emit_box_oriented(groups, (ex, ey), hz_mod(ex, ey) - 1.5, VIADUCT_DECK_Z - 0.2,
                                       2.5, 7.6, math.radians(-30.0), 'Wall', [0.55, 0.55, 0.54])
            else:
                # 지상 철길 도상 (건널목·고가 구간은 비움)
                zs = np.array([hz_mod(p[0], p[1]) + 0.14 for p in xy], dtype=np.float64)
                # 지하도 상부에서는 z>=9.15m 교량 상판 유지
                for k_i, (px, py) in enumerate(xy):
                    if underpass_box.contains(Point(px, py)):
                        zs[k_i] = max(zs[k_i], 9.20)
                # 건널목은 선로 차단에서 제외, 도상도 건널목 위는 살짝 낮춤
                for k_i, (px, py) in enumerate(xy):
                    if xing_circle.contains(Point(px, py)):
                        zs[k_i] -= 0.18
                _emit_ribbon(groups, walk_tris, np.column_stack([xy, zs]), 2.6, 'Ballast', [0.45, 0.43, 0.40],
                             skirt_kind='Wall', skirt_rgb=[0.50, 0.48, 0.45], skirt_depth=1.4, walkable=False)
                rail_polys_ground.append(sub.buffer(2.2))

    # 5. 지형(Soil) 메시 생성 (도로 아래 살짝 6cm 눌러 z-fighting 방지)
    road_union = unary_union(road_footprints) if road_footprints else Polygon()
    prepare(road_union)
    h_soil = h_mod.copy()
    on_road = contains_xy(road_union, xx, yy)
    h_soil[on_road] -= 0.08

    # 길 위로 흙이 올라오지 않게, 보행면에서 1m 삼각형 하나 거리(1.45m) 안의 꼭짓점을 그 길보다 낮춘다.
    # 길 중심선 높이로 만든 포장은 옆비탈에서 산 쪽 가장자리가 흙에 묻히므로 주변 땅을 깎아 턱을 낸다.
    z_walk = np.full((WALK_H, WALK_W), float(WALK_VOID), dtype=np.float32)
    for pts_g, tris_g in walk_tris:
        _rasterize_walk(z_walk, pts_g, tris_g, max_slope=2.2)
    floor = np.where(z_walk > WALK_VOID, z_walk, np.inf)
    reach = int(math.ceil(1.45 * WALK_SCALE))
    disk = np.hypot(*np.mgrid[-reach:reach + 1, -reach:reach + 1]) <= reach
    rows = np.flatnonzero((gy >= WALK_Y0 - 1) & (gy <= WALK_Y0 + WALK_H / WALK_SCALE + 1))
    cols = np.flatnonzero((gx >= WALK_X0 - 1) & (gx <= WALK_X0 + WALK_W / WALK_SCALE + 1))
    near = np.full((len(rows), len(cols)), np.inf)
    ri = ((gy[rows] - WALK_Y0) * WALK_SCALE).astype(int)
    ci = ((gx[cols] - WALK_X0) * WALK_SCALE).astype(int)
    for dy, dx in np.argwhere(disk) - reach:
        r_at, c_at = ri + dy, ci + dx
        ok_r, ok_c = (r_at >= 0) & (r_at < WALK_H), (c_at >= 0) & (c_at < WALK_W)
        part = near[np.ix_(ok_r, ok_c)]
        near[np.ix_(ok_r, ok_c)] = np.minimum(part, floor[np.ix_(r_at[ok_r], c_at[ok_c])])
    sub = np.ix_(rows, cols)
    h_soil[sub] = np.minimum(h_soil[sub], near - 0.06)

    # 1m DEM 삼각형 생성 (EAST_POLY 내부 + 육지)
    in_zone = contains_xy(EAST_POLY, xx, yy)
    land_mask = (h_raw > 0.25) | on_road
    p_soil = np.stack([xx, h_soil, -yy], axis=-1).reshape(-1, 3).astype(np.float32)

    # 이웃한 원경 땅(coast.py)과 같은 색을 써서 구역 경계가 멀리서 띠로 드러나지 않게 한다.
    hill_t = np.clip((h_mod - 6.0) / 18.0, 0.0, 1.0)[..., None]
    soil_rgb = np.array([0.57, 0.539, 0.46]) * (1.0 - hill_t) + np.array([0.225, 0.352, 0.265]) * hill_t

    idx_grid = np.arange(nx * ny, dtype=np.int32).reshape(ny, nx)[:-1, :-1].ravel()
    soil_tris = np.column_stack([
        idx_grid, idx_grid + 1, idx_grid + nx + 1,
        idx_grid, idx_grid + nx + 1, idx_grid + nx,
    ]).reshape(-1, 3)
    v_in = in_zone.ravel()[soil_tris].any(axis=1)
    v_land = land_mask.ravel()[soil_tris].max(axis=1)
    soil_tris = soil_tris[v_in & v_land]
    _add_mesh(groups, 'Soil', p_soil, soil_tris, soil_rgb.reshape(-1, 3), uv=np.zeros((nx * ny, 2)), flat_normals=False)

    # 깎은 뒤에도 묻힌 길이 있으면 굽기를 멈춘다. 보행 검사는 발 높이만 보므로 이것을 잡지 못한다.
    wy, wx = np.nonzero(z_walk > WALK_VOID)
    fx, fy = WALK_X0 + wx / WALK_SCALE - x0, WALK_Y0 + wy / WALK_SCALE - y0
    inside = (fx >= 0) & (fy >= 0) & (fx < nx - 1) & (fy < ny - 1)
    buried = _grid_height(h_soil, fx[inside], fy[inside]) - z_walk[wy[inside], wx[inside]]
    if buried.max() > 0.02:
        raise RuntimeError(f'[east_pagoda] 길이 흙에 묻힘: 최대 {buried.max():.2f}m')

    # 구역 가장자리의 흙은 얇은 면이라 옆에서 밑이 들여다보인다. 테두리에서 아래로 벽을 내린다.
    edges = np.vstack([soil_tris[:, [0, 1]], soil_tris[:, [1, 2]], soil_tris[:, [2, 0]]])
    _, first, count = np.unique(np.sort(edges, axis=1), axis=0, return_index=True, return_counts=True)
    rim_edges = edges[first[count == 1]]
    p_a, p_b = p_soil[rim_edges[:, 0]], p_soil[rim_edges[:, 1]]
    drop = np.array([0.0, 4.0, 0.0], dtype=np.float32)
    n_rim = len(rim_edges)
    ids = np.arange(n_rim, dtype=np.int32)
    _add_mesh(groups, 'Soil', np.vstack([p_a, p_b, p_b - drop, p_a - drop]),
              np.vstack([np.column_stack([ids, ids + 3 * n_rim, ids + 2 * n_rim]),
                         np.column_stack([ids, ids + 2 * n_rim, ids + n_rim])]),
              np.tile(soil_rgb.reshape(-1, 3)[rim_edges[:, 0]], (4, 1)), uv=np.zeros((4 * n_rim, 2)))

    return dict(feat=feat, groups=groups, hz_mod=hz_mod, h_soil=h_soil, land=in_zone & land_mask, x0=x0, y0=y0,
                z_walk=z_walk, stairs=stair_count_total, promoted=promoted_stair_segments, op=op, sf_z=sf_z, nf_z=nf_z,
                dk_z=dk_z, hw_op=hw_op, pcx=pcx, pcy=pcy, pgz=pgz, rw_info=rw_info, rw_poly=rw_poly, rw_gz=rw_gz,
                rw_plaza=rw_plaza, rail_east_strip=rail_east_strip, pagoda_terrace_outer=pagoda_terrace_outer,
                pagoda_plinth_poly=pagoda_plinth_poly, rail_polys_ground=rail_polys_ground, xing_circle=xing_circle,
                underpass_box=underpass_box, viaduct_box=viaduct_box)


def _grid_height(grid: np.ndarray, fx: np.ndarray, fy: np.ndarray) -> np.ndarray:
    """격자 한 칸을 (0,0)-(1,1) 대각선으로 나눈 삼각형 면의 높이. 흙과 원경 땅 메시가 모두 이렇게 나뉜다."""
    i, j = np.floor(fy).astype(int), np.floor(fx).astype(int)
    v, u = fy - i, fx - j
    a, b, c, d = grid[i, j], grid[i, j + 1], grid[i + 1, j + 1], grid[i + 1, j]
    return np.where(u >= v, a + (b - a) * u + (c - b) * v, a + (c - d) * u + (d - a) * v)


def on_path(origin: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
    """새 길 위에 바닥이 걸치는 원경 집. origin은 중심, u·v는 반변 벡터(Godot 좌표)다."""
    wy, wx = np.nonzero(_surface()['z_walk'][::4, ::4] > WALK_VOID)
    p = np.column_stack([WALK_X0 + wx * 4 / WALK_SCALE, -(WALK_Y0 + wy * 4 / WALK_SCALE)])
    out = np.zeros(len(origin), bool)
    box_lo, box_hi = p.min(0) - 60.0, p.max(0) + 60.0
    for i in np.flatnonzero(((origin[:, [0, 2]] > box_lo) & (origin[:, [0, 2]] < box_hi)).all(1)):
        d = p - origin[i, [0, 2]]
        a, b = u[i, [0, 2]], v[i, [0, 2]]
        out[i] = ((np.abs(d @ a) <= a @ a) & (np.abs(d @ b) <= b @ b)).any()
    return out


def lower_coast(x: np.ndarray, y: np.ndarray, z: np.ndarray) -> np.ndarray:
    """10m 원경 땅이 새 길과 흙을 덮는 칸만 그 아래로 낮춘다. 덮지 않는 칸의 높이는 그대로 둔다."""
    s = _surface()
    step = float(x[1] - x[0])
    low = z.astype(np.float64).copy()
    wy, wx = np.nonzero(s['z_walk'] > WALK_VOID)
    sy, sx = np.nonzero(s['land'])
    for px, py, top, only_inside in (
            (s['x0'] + sx, s['y0'] + sy, s['h_soil'][sy, sx] - 0.12, True),
            (WALK_X0 + wx / WALK_SCALE, WALK_Y0 + wy / WALK_SCALE, s['z_walk'][wy, wx] - 0.12, False)):
        fx, fy = (px - x[0]) / step, (py - y[0]) / step
        i, j = np.floor(fy).astype(int), np.floor(fx).astype(int)
        upper = fx - j < fy - i
        hidden = _grid_height(z, fx, fy) > top
        i, j, upper, top = i[hidden], j[hidden], upper[hidden], top[hidden]
        for di, dj in ((0, 0), (1, 1), (None, None)):
            vi = i + (upper if di is None else di)
            vj = j + (~upper if dj is None else dj)
            keep = contains_xy(EAST_POLY, x[vj], y[vi]) if only_inside else np.ones(len(vi), bool)
            np.minimum.at(low, (vi[keep], vj[keep]), top[keep])
    fx, fy = (WALK_X0 + wx / WALK_SCALE - x[0]) / step, (WALK_Y0 + wy / WALK_SCALE - y[0]) / step
    over = _grid_height(low, fx, fy) - s['z_walk'][wy, wx]
    if over.max() > 0.02:
        raise RuntimeError(f'[east_pagoda] 원경 땅이 길을 덮음: 최대 {over.max():.2f}m')
    return low


def bake(build_glb, tmp: Path) -> list[str]:
    """EastPagoda.glb, east_pagoda_walk.bin, east_pagoda_meta.json 을 tmp에 생성한다."""
    s = _surface()
    feat, groups, hz_mod, h_soil, x0, y0 = (s[k] for k in ('feat', 'groups', 'hz_mod', 'h_soil', 'x0', 'y0'))
    stair_count_total, promoted_stair_segments = s['stairs'], s['promoted']
    op, sf_z, nf_z, dk_z, hw_op = (s[k] for k in ('op', 'sf_z', 'nf_z', 'dk_z', 'hw_op'))
    pcx, pcy, pgz, rw_info, rw_poly, rw_gz = (s[k] for k in ('pcx', 'pcy', 'pgz', 'rw_info', 'rw_poly', 'rw_gz'))
    z_walk = s['z_walk'].copy()

    # 6. 건물 덩어리 생성 (실제 건물 윤곽 기반 단순 프리즘, 도로 침범 부분 절삭)
    walk_corridor_clear = unary_union([
        LineString(r['pts']).buffer(max(0.8, min(float(r['width']) * 0.45, 3.2)))
        for r in feat['roads'] if not r.get('overpass')
    ]).union(s['pagoda_terrace_outer']).union(s['rw_plaza']).union(s['rail_east_strip'])

    # 차분한 무채·황토 계열 팔레트 (세부 재질 없이 뼈대 구분)
    rng = np.random.default_rng(628544)
    wall_pal = np.array([
        [0.80, 0.77, 0.71],
        [0.74, 0.73, 0.69],
        [0.68, 0.64, 0.59],
        [0.77, 0.74, 0.66],
        [0.64, 0.63, 0.61],
    ])
    roof_pal = np.array([
        [0.34, 0.36, 0.38],
        [0.40, 0.41, 0.42],
        [0.39, 0.34, 0.31],
        [0.46, 0.45, 0.43],
    ])

    arcade_front = unary_union([LineString(r['pts']).buffer(6.0) for r in feat['roads'] if r['kind'] == 'arcade'])
    prepare(arcade_front)

    built_polys: list[Polygon] = [s['pagoda_plinth_poly'], rw_poly.buffer(0.20)]
    built_count = 0
    osm_height_count = 0
    for b in feat['buildings']:
        poly = Polygon(b['poly']).buffer(0)
        if poly.is_empty or poly.area < 6.0:
            continue
        # 도로·계단·광장을 침범한 건물 모서리는 깔끔히 걷어 보행 막힘 방지
        if poly.intersects(walk_corridor_clear):
            poly = poly.difference(walk_corridor_clear)
            if poly.is_empty:
                continue
            if poly.geom_type == 'MultiPolygon':
                poly = max(poly.geoms, key=lambda g: g.area)
            if poly.geom_type != 'Polygon' or poly.area < 6.0:
                continue
        c = poly.centroid
        if not EAST_POLY.contains(c):
            continue
        coords = list(poly.exterior.coords)[:-1]
        zs = [hz_mod(p[0], p[1]) for p in coords]
        z_min, z_max = min(zs), max(zs)
        # 옆길을 내느라 깎인 땅에서도 집 밑이 뜨지 않게 한다.
        z_foot = min(z_min, *(float(h_soil[int(round(q[1])) - y0, int(round(q[0])) - x0]) for q in coords))
        if z_max < 0.5:
            continue
        lvl = b.get('levels')
        ft = int(b.get('ft_code', 3101))
        if lvl is not None and lvl > 0:
            height = float(lvl) * 3.0 + 0.5
            osm_height_count += 1
        elif arcade_front.intersects(poly):
            # 상점가에 맞닿은 집은 2층으로 어림한다(위의 층수 식과 같은 3.0m × 2 + 0.5m).
            height = 9.5 if ft == 3102 and poly.area > 120.0 else 6.5
        elif ft == 3102:
            height = 9.5 if poly.area > 120.0 else 6.8
        else:
            height = 5.8 if poly.area > 45.0 else 3.4
        w_rgb = wall_pal[int(rng.integers(0, len(wall_pal)))]
        r_rgb = roof_pal[int(rng.integers(0, len(roof_pal)))]
        roof_rise = 0.0 if (ft == 3102 or (lvl is not None and lvl >= 3)) else min(1.4, math.sqrt(poly.area) * 0.14)
        vis_poly = poly.buffer(-0.04, join_style='mitre', mitre_limit=2.0)
        if vis_poly.is_empty or vis_poly.area < 4.0:
            vis_poly = poly
        _emit_prism(groups, vis_poly, z_foot - 1.8, z_max + height, 'House', w_rgb, 'House', r_rgb, roof_rise=roof_rise,
                     floors=max(1, round((height - 0.3) / 2.85)))
        built_polys.append(poly.buffer(0.14))
        built_count += 1

    # 7. GLB 저장 (48m 셀 묶음)
    build_glb(tmp / 'EastPagoda.glb', groups)

    # 8. 보행 격자(east_pagoda_walk.bin, HT12) 구축 및 건물·선로 차단
    # 1칸짜리 미세 틈(계단 코·이음) 메우기: 인접 4셀 중 유효 셀의 중간값으로 구멍만 채움
    valid = z_walk > WALK_VOID
    closed = ndimage.binary_closing(valid, iterations=1)
    fill_hole = closed & ~valid
    if fill_hole.any():
        # 최대 인접 높이로 보수적 채움 (계단 단차 연속성 유지)
        z_dil = ndimage.maximum_filter(z_walk, size=3)
        z_walk[fill_hole] = z_dil[fill_hole]

    # 건물 실내와 지상 철길(건널목·지하도·고가 하부 제외) 차단
    bldg_block = unary_union(built_polys)
    rail_block = unary_union(s['rail_polys_ground']).difference(s['xing_circle']).difference(s['underpass_box']).difference(s['viaduct_box']) if s['rail_polys_ground'] else Polygon()
    blocker = bldg_block.union(rail_block)
    prepare(blocker)
    for row0 in range(0, WALK_H, 256):
        row1 = min(WALK_H, row0 + 256)
        ys_i, xs_i = np.nonzero(z_walk[row0:row1] > WALK_VOID)
        if not len(xs_i):
            continue
        ys_i = ys_i + row0
        hit = contains_xy(blocker, WALK_X0 + xs_i / WALK_SCALE, WALK_Y0 + ys_i / WALK_SCALE)
        z_walk[ys_i[hit], xs_i[hit]] = float(WALK_VOID)

    # cm 정수 배열로 변환
    z_cm = np.where(z_walk > WALK_VOID, np.rint(z_walk * 100.0), WALK_VOID).astype(np.int16)
    walk_bytes = struct.pack('<4siiIII', b'HT12', WALK_X0, WALK_Y0, WALK_W, WALK_H, WALK_SCALE) + zlib.compress(z_cm.tobytes(), 6)
    (tmp / 'east_pagoda_walk.bin').write_bytes(walk_bytes)

    # 9. 한 바퀴 보행 루프 자동 탐색 및 연결성 검증 (지금 마을 -> 탑 -> 케이블카 아래 역 -> 상점가 동쪽 끝 -> 지금 마을)
    from scipy.sparse.csgraph import dijkstra
    w_graph, w_cells, w_inv, w_clr = _build_walk_graph(z_cm, max_rise_cm=28)

    milestones = [
        ('arcade_seam', (388.5, 118.2)),
        ('arcade_mid', (560.0, 205.0)),
        ('level_xing', (730.4, 429.7)),
        ('pagoda_front', (635.5, 540.0)),
        ('pagoda_west', (620.0, 543.0)),
        ('ropeway_lower', (803.5, 615.5)),
        ('viaduct_under', (840.0, 618.0)),
        ('arcade_east_end', (895.4, 563.2)),
        ('arcade_return', (388.5, 118.2)),
    ]
    extra_pairs = [
        ('op_south', (388.5, 118.2), tuple(op['south_foot'])),
        ('op_north', tuple(op['north_foot']), (620.0, 543.0)),
        ('underpass', (648.0, 312.2), (639.3, 326.4)),
        ('rail_seam', (401.5, 163.5), (542.0, 234.0)),
    ]

    # 모든 출발점을 한 번의 C-속도 dijkstra 호출로 동시 탐색
    snapped: dict[tuple[float, float], int] = {}
    all_pts = [p for _, p in milestones] + [a for _, a, _ in extra_pairs] + [b for _, _, b in extra_pairs]
    for pt in all_pts:
        if pt not in snapped:
            idx = _snap_cell(z_cm, w_clr, w_inv, pt)
            if idx is None:
                raise RuntimeError(f'[east_pagoda] 보행 격자 스냅 실패: {pt}')
            snapped[pt] = idx

    src_list = list(dict.fromkeys([snapped[p] for _, p in milestones[:-1]] + [snapped[a] for _, a, _ in extra_pairs]))
    _, preds = dijkstra(w_graph, directed=False, indices=src_list, return_predecessors=True)
    src_row = {s: i for i, s in enumerate(src_list)}

    loop_pts: list[list[float]] = []
    leg_stats = []
    for (n0, p0), (n1, p1) in zip(milestones[:-1], milestones[1:]):
        s_i, g_i = snapped[p0], snapped[p1]
        seg = _extract_path(z_cm, w_cells, preds[src_row[s_i]], s_i, g_i)
        if seg is None:
            raise RuntimeError(f'[east_pagoda] 보행 루프 단절: {n0} {p0} -> {n1} {p1}')
        length = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(seg[:-1], seg[1:]))
        leg_stats.append({'from': n0, 'to': n1, 'points': len(seg), 'length_m': round(length, 1)})
        if loop_pts:
            loop_pts.extend(seg[1:])
        else:
            loop_pts.extend(seg)

    extra_routes = {}
    for label, p0, p1 in extra_pairs:
        s_i, g_i = snapped[p0], snapped[p1]
        seg = _extract_path(z_cm, w_cells, preds[src_row[s_i]], s_i, g_i)
        if seg is None:
            raise RuntimeError(f'[east_pagoda] 보조 경로 단절: {label} {p0} -> {p1}')
        extra_routes[label] = seg
    alt_south = extra_routes['op_south']
    alt_north = extra_routes['op_north']
    alt_under = extra_routes['underpass']
    alt_rail = extra_routes['rail_seam']

    meta = {
        'overpass': {
            'south_foot': [op['south_foot'][0], op['south_foot'][1], round(sf_z, 3)],
            'south_top': [op['south_top'][0], op['south_top'][1], round(dk_z, 3)],
            'mid_top': [op['mid_top'][0], op['mid_top'][1], round(dk_z, 3)],
            'north_top': [op['north_top'][0], op['north_top'][1], round(dk_z, 3)],
            'north_foot': [op['north_foot'][0], op['north_foot'][1], round(nf_z, 3)],
            'half_width': hw_op,
        },
        'landmarks': {
            'pagoda': {'x': pcx, 'y': pcy, 'z': pgz},
            'ropeway_station': {'x': rw_info['center'][0], 'y': rw_info['center'][1], 'z': rw_gz},
            'arcade_east_end': {'x': 895.4, 'y': 563.2, 'z': round(hz_mod(895.4, 563.2), 2)},
            'viaduct_under': {'x': 840.0, 'y': 618.0, 'z': round((VIADUCT_Z0 + VIADUCT_Z1) * 0.5, 2), 'deck_z': VIADUCT_DECK_Z},
        },
        'loop_route': loop_pts,
        'overpass_route_south': alt_south,
        'overpass_route_north': alt_north,
        'underpass_route': alt_under,
        'rail_seam_route': alt_rail,
        'stats': {
            'buildings': built_count,
            'buildings_with_osm_levels': osm_height_count,
            'stair_steps': stair_count_total,
            'auto_promoted_steep_segments': promoted_stair_segments,
            'walk_cells': int((z_cm > WALK_VOID).sum()),
            'legs': leg_stats,
        },
    }
    (tmp / 'east_pagoda_meta.json').write_text(json.dumps(meta, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print(f'[east_pagoda] buildings={built_count} (osm_levels={osm_height_count}), steps={stair_count_total} (auto_steep={promoted_stair_segments}), walk_cells={meta["stats"]["walk_cells"]:,}')
    for leg in leg_stats:
        print(f'  loop leg {leg["from"]} -> {leg["to"]}: {leg["length_m"]}m ({leg["points"]} pts)')
    return ['EastPagoda.glb', 'east_pagoda_walk.bin', 'east_pagoda_meta.json']


if __name__ == '__main__':
    from bake import build_glb, OUT
    bake(build_glb, OUT)
