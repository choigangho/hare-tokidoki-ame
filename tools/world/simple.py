"""전체 마을의 기본 면만 구성한다. 장식과 이전 구역별 보정은 읽지 않는다."""
import argparse
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

import numpy as np
from shapely import LineString, Polygon, STRtree, contains_xy, points, prepare
from bake import PLAN, ROOT, raw_parts
import ground
from plant import plant

OUT = ROOT / "game/.layout"
# 지도상 N288 인근 중심선에 맞춘 게임용 정합. 실측 GPS가 아니다.
ORIGIN = (93.55, 71.42, 29.60)
ANGLE = 10.0
C, S = np.cos(np.radians(ANGLE)), np.sin(np.radians(ANGLE))
# 인쇄소 쪽에서 목조집을 거쳐 벽돌담까지. 기존 지도 면을 걷어내는 영역.
CUT = LineString([(-26.2, 14), (-24, 8), (-21, 5), (-16, 1.6), (-9, 0),
                  (0, 0), (9, .2), (17, 2.15)]).buffer(2.7)
prepare(CUT)
WALK = {"R_roji", "R_asphalt", "R_station_tile", "R_conc_stair", "R_informal", "R_conc_plain"}
PALETTE = {
    "T_ground": "98965e", "T_terrace": "b6a99a", "R_roji": "93897d",
    "R_asphalt": "706c68", "R_informal": "99876e", "R_conc_stair": "bcb6a9",
    "W_kenchi": "81786e", "W_rc": "c1b9a9", "W_ishizumi": "968a78",
    "H_wall_wood_a": "965743", "H_wall_tin": "748589", "H_wall_mortar_a": "e7e1d4",
    "H_wall_mortar_b": "cfbd9e", "H_wall_siding_a": "b78e72", "H_wall_siding_b": "b4b8ae",
    "H_found": "aaa190", "H_door": "523d34", "B_rc": "d9d4c6", "BG_river": "63969e",
}


def local(verts):
    east, north = verts[:, 0]-ORIGIN[0], -verts[:, 2]-ORIGIN[1]
    return east*C+north*S, north*C-east*S


def patch(name, key, v, triangles, houses, replaced):
    if key == "BG_river":
        return v, triangles
    x, y = local(v)
    near = (x > -37) & (x < 26) & (y > -19) & (y < 22)
    if not near.any():
        return v, triangles
    if name == "Houses":
        # 벽과 지붕에 같은 집의 판정을 적용해 잘린 벽면을 남기지 않는다.
        centers = v[triangles].mean(axis=1)
        owner = houses.nearest(points(centers[:, 0], -centers[:, 2]))
        return v, triangles[~replaced[owner]]
    # F6의 동쪽 끝과 지도 포장의 단차는 벽돌담 쪽에서 점차 해소한다.
    v = v.copy()
    taper = np.clip((24-x)/7, 0, 1)*np.clip((x-11)/5, 0, 1)
    taper *= np.clip((6-np.abs(y-(2.15+.52*(x-17))))/3, 0, 1)
    v[:, 1] -= 1.86*taper
    if key == "T_ground":
        inside = near & contains_xy(CUT, x, y)
        inside |= (np.abs(x+26.1)<1.6) & (y>=14) & (y<19.4)
        v[inside, 1] = np.minimum(v[inside, 1], ORIGIN[2]-1.95)
        return v, triangles
    ids = np.flatnonzero(near[triangles].any(axis=1))
    t = triangles[ids]
    a, b = x[t].mean(axis=1), y[t].mean(axis=1)
    remove = contains_xy(CUT, a, b) & (a < 17) & (b < 15)
    remove |= (np.abs(a+26.1)<1.3) & (b>14) & (b<19.4)
    if name in ("Walls", "Terrain", "Paths"):
        remove |= (a > -5) & (a < 1) & (b > 0) & (b < 10)
    keep = np.ones(len(triangles), bool)
    keep[ids[remove]] = False
    return v, triangles[keep]


def build(src, dest):
    world = json.loads((src/"world_v11.json").read_text())
    houses = STRtree([Polygon(h["poly"]).buffer(0) for h in world["houses"]])
    replaced = np.array([h["id"].split(".")[0] in {"B2277", "B2284", "B2285"}
                         for h in world["houses"]])
    paths = np.full((ground.H, ground.W), ground.VOID, np.float32)
    yards = np.full_like(paths, ground.VOID)
    barriers = []
    groups = []
    for part in ("Terrain", "Paths", "Walls", "Houses", "Buildings", "Story"):
        for m, pos, normal, _, tri in raw_parts(src/f"SM_{part}.glb"):
            key = m["name"]
            if key == "T_ground":
                plant([(key, None, pos, normal, None, tri)], PLAN/"data", dest/"trees.json")
            v, tri = patch(part, key, pos, tri, houses, replaced)
            if not len(tri):
                continue
            if key in WALK:
                ground.draw(paths, v, tri)
            elif key == "T_terrace":
                ground.draw(yards, v, tri)
            elif part in ("Walls", "Houses", "Story"):
                barriers.append(v[tri])
            color = PALETTE.get(key)
            if not color:
                color = "4b5054" if "roof" in key.lower() else "%02x%02x%02x" % tuple(
                    round(c*255) for c in m["pbrMetallicRoughness"]["baseColorFactor"][:3])
            groups.append((color, v, normal, tri))
    floor = np.where(paths > ground.VOID, paths, yards)
    blocked = np.zeros_like(floor, bool)
    for triangles in barriers:
        ground.wall_mask(blocked, floor, triangles)
    floor[blocked] = ground.VOID
    grid = np.where(floor > ground.VOID, np.rint(floor*100), ground.VOID).astype("<i2")
    with (dest/"town.bin").open("wb") as f:
        f.write(struct.pack("<4s5i4f", b"MAP1", ground.X0, ground.Y0, ground.W, ground.H,
                            ground.SCALE, *ORIGIN, ANGLE))
        f.write(grid.tobytes())
        f.write(struct.pack("<I",len(groups)))
        for color, v, normal, tri in groups:
            f.write(struct.pack("<III", int(color,16),len(v),tri.size))
            f.write(v.astype("<f4",copy=False).tobytes())
            f.write(normal.astype("<f4",copy=False).tobytes())
            f.write(tri[:,::-1].astype("<i4").tobytes())
    print("입력 자료",len(world["houses"]),"건물",len(world["lanes"]),"골목 구간",
          len(world["roads"]),"도로 구간",len(groups),"재질 묶음")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source",type=Path,help="이미 생성한 전체 지형 자료 폴더")
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUT) as scratch:
        tmp = Path(scratch)
        if not args.source:
            subprocess.run([sys.executable, PLAN/"make_world.py", PLAN/"data", tmp],
                           env=dict(os.environ,V11_ALL="1"),check=True)
        build(args.source or tmp, tmp)
        for name in ("trees.json","town.bin"):
            (tmp/name).replace(OUT/name)


if __name__ == "__main__":
    main()
