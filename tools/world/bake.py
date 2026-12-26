"""오노미치 지도 전체 → 본편의 거리별 묶음. 맥에서 ~/hare-cache/py11/bin/python tools/world/bake.py"""
import locale
import os
import subprocess
import sys
# 한국어 윈도우의 파이썬은 파일을 cp949 로 읽는다. 하위 작업까지 모두 UTF-8 로 읽도록 다시 켠다.
if __name__ == '__main__' and locale.getpreferredencoding(False).lower().replace('-','') != 'utf8':
    sys.exit(subprocess.call([sys.executable, *sys.argv], env=dict(os.environ, PYTHONUTF8='1')))
from pathlib import Path
from collections import defaultdict
from itertools import chain
from wall_shade import bake_shade, SHOP_STYLES
from blinds import hang
from finishes import Finishes
from utilities import prepare, clear_heaters
import argparse
import shelf
from concurrent.futures import ThreadPoolExecutor
import market
import descent
import quay
import market_fork
import citrus_lane
import json
import port_steps
import port_road
import port_fork
import big_crossing
import road_grade
import piano_lane
import bay_stairs
import tile_pass
import wall_steps
import ridge_link
import west_descent
import west_loop
import needle_lane
import port_link
import upper_bend
import shutil
import struct
from tempfile import TemporaryDirectory

import numpy as np
import rail_east
import rail_side
import sando
import school_front
import school_pass
import bath_path
import grove

ROOT = Path(__file__).resolve().parents[2]
PLAN = ROOT / 'tools/terrain'
OUT = ROOT / 'game/generated'
# B2404는 해협 계단이 창 앞을 가로질러 아래층 점포로 드나들 수 없다.
RESIDENTIAL = ('B2231','B2243','B2377','B2393','B2404')
NORTH_ROW = {"B2320", "B2321", "B2322", "B2324", "B2400", "B2401", "B2403", "B2406", "B2410", "B2411"}
ALLEY = NORTH_ROW | {'B2385', 'B2386', 'B2388', 'B2390', 'B2392'}
sys.path.insert(0, str(ROOT / 'tools/finish'))
from kit import _glb_out
from plant import rail_cut, plant, banks
from trails import trails
from tread import tread
import occluders
import shop_steps
import car_park
import garage_row
import lot_side
import park_row
import park_corner
import step_corner
import sea_corner
import plaza
import avenue_shops
import avenue_corner
import hill_terrace
import school_yard
import upper_lane
import track_upper
import gable_lane
import gym_lane
import shrine_yard
import shrine_lane
import tea_lane
import gate_lane
import hill_end
# [구역 E01]
# [구역 E02]
# [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
import school_road
# [구역 E11]
import shrine_corner
import corner_east
import shrine_back
# [구역 E14]
import east_street
# [구역 E15]
# [구역 E25]
# [구역 E35]
import shrine_fork
# 서부 W18 N027·N013
import ridge_lane
# 서부 W13 능선
import stone_ridge
import bamboo_turn
import vine_lane
import bank_fork
import hotel_yard
# 서부 W02 N218
import empty_house
# 서부 W02 갈림길
import shade_fork
# [구역 E42]
import shrine_west
# [구역 끝]
import summit
import west_view
import west_lane
import north_ridge
import roof_lane
import lookout_bend
import lookout_fork
import school_turn
import rooftops
import window_view
from thresholds import harbor_wall, slab, SLOPE, abutment, lower, landings, trim, lining, canopy
from stone import closures, uncovered, low_foundations, stair_corner
from borders import borders
from hill import hill
from contact import contact
from coast import coast, blend_border, west_garden
from studio import studio
import shrine
import school
import gym_stairs
import rail_lane
import rail_walk
import grove_steps
import east_steps
import east_climb
import east_spur
import east_ridge
import north_loop
import four_steps
import shrine_rise
import stationery
import east_doors
import camera_lane
import high_street
import lane_shore
import street_line
import hillside
from orchard import orchard
from laundry import laundry
from entries import entries, leaves, mail, hillside_doors, hillside_pads
from parapets import solids
from ground import build_walk, routes as walk_routes


# 따로 띄우는 파이썬도 재료 목록에 없는 파일을 읽으면 멈춘다.
WATCHED = 'import sys, shelf; shelf.watch(); '


def generate(tmp):
    # 생성기의 가게 목록도 임시 폴더로 보내 이전 작업을 덮어쓰지 않는다.
    env = dict(os.environ, V11_ALL='1', PYTHONPATH=os.pathsep.join([str(PLAN),str(ROOT/'tools/world')]))
    # 집은 땅 묶음을 읽지 않으므로 나란히 만든다.
    town = subprocess.Popen([sys.executable, '-c', WATCHED+'import runpy; del sys.argv[0]; runpy.run_path(sys.argv[0],run_name="__main__")',
                             PLAN/'make_world.py', PLAN/'data', tmp], env=env)
    try:
        generate_homes(tmp,env)
    finally:
        if town.wait():
            raise SystemExit('마을 땅을 만들지 못함')


SEPARATE_STEPS = {"B2487", "B2380"}


def generate_homes(tmp,env):
    base = tmp/'home'

    shutil.copytree(PLAN/'data', base/'data')
    # house_roofs.py 는 자기 폴더 옆의 mesh 에서 재질 표를 찾는다.
    (tmp/'mesh').mkdir()
    shutil.copy(ROOT/'tools/mesh/mat_plan.json', tmp/'mesh')
    # 실제 문의 중심은 원래 지도상의 입구와 다르다. 집터와 지붕은 두고 길에 닿는 층만 맞춘다.
    pads = base/'data/pads.json'
    data = json.loads(pads.read_text())
    homes = {h['id']:h for h in data['houses']}
    bay_stairs.setback(data["houses"])
    street_line.houses(data["houses"])
    for key,(origin,_) in SLOPE.items():
        homes[key]['door']['z'] = origin[1]
    # 아래층 길과 평면에서만 닿은 옹벽 위 점포는 만들지 않는다. 지도상의 주택 현관을 쓴다.
    for key in RESIDENTIAL:
        homes[key]['door']['residential'] = True
    homes['B2231']['door']['z'] = 38.59
    homes['B2531']['door']['z'] = 3.36
    for key in SEPARATE_STEPS:
        homes[key]['door']['separate_steps'] = True
    for key,z in {'B2113':21.14,'B2295':12.35,'B2532':4.42}.items():
        homes[key]['door']['shop_floor'] = z
    pads.write_text(json.dumps(data,ensure_ascii=False))
    look = base/'data/house_look.json'
    source = json.loads(look.read_text())
    source['houses'] = street_line.looks([h for h in source['houses'] if h['id'] not in ALLEY])
    look.write_text(json.dumps(source, ensure_ascii=False))
    subprocess.run([sys.executable, '-c',
                    WATCHED+'import house_roofs as h; h.HERE=sys.argv[1]; h.build(h.HERE+"/data",h.HERE,close_storeys=True)',
                    base], env=env, check=True)


CACHE = {}


def read(path, *, street=False, scatter=False):
    """구역마다 자르고 낮춘 땅·길·담·집. 한 번 굽는 동안 마흔 번 넘게 찾으므로 처음 만든 것을 다시 쓴다."""
    key = (path,street,scatter,path.stat().st_mtime_ns)
    if key not in CACHE:
        CACHE[key] = list(carve(path,street=street,scatter=scatter))
    for name,rgb,*arrays in CACHE[key]:
        # 제자리에서 고치는 구역이 있어 고칠 수 있는 배열은 복사해서 준다.
        yield name,rgb,*[array.copy() if array.flags.writeable else array for array in arrays]


def carve(path, *, street=False, scatter=False):
    """tools/mesh/glb.py가 쓰는 연속 배열만 읽는다."""
    with path.open('rb') as f:
        f.seek(12)
        n, kind = struct.unpack('<II', f.read(8))
        assert kind == 0x4E4F534A
        g = json.loads(f.read(n))
        f.read(8)
        data = f.read()

    def array(index):
        acc = g['accessors'][index]
        view = g['bufferViews'][acc['bufferView']]
        dtype = {5126: '<f4', 5125: '<u4'}[acc['componentType']]
        return np.frombuffer(data, dtype, count=view['byteLength']//4, offset=view['byteOffset'])

    meshes = g['meshes']
    if street:
        # Town12.load_street와 같은 선로 옆 구역만 읽는다.
        meshes = [m for m in meshes if int(m['name'].split('_')[2]) < 6]
    for part in (prim for mesh in meshes for prim in mesh['primitives']):
        m = g['materials'][part['material']]
        pos, normals, uv = [array(part['attributes'][name]).reshape(-1,dim)
                            for name,dim in [('POSITION',3),('NORMAL',3),('TEXCOORD_0',2)]]
        triangles = array(part['indices']).reshape(-1,3)
        if path.name in ('SM_Terrain.glb','SM_Paths.glb','SM_Walls.glb') and not scatter:
            pos,triangles = lookout_fork.grade(m['name'],pos,triangles)
        if path.name in ('SM_Houses.glb','SM_Paths.glb','SM_Walls.glb','SM_Terrain.glb'):
            triangles = lane_shore.trim(m['name'],pos,triangles)
        if path.name in ('SM_Terrain.glb','SM_Paths.glb','SM_Walls.glb') and not street:
            triangles = school_front.trim(m['name'],pos,sando.trim(m['name'],pos,trim(path.name,m['name'],pos,normals,triangles)))
            triangles = gate_lane.curb(m['name'],pos,triangles)
            if not scatter:
                pos = avenue_corner.lower(m['name'],pos)
                pos = school_front.lower(m['name'],sando.lower(m['name'],rail_side.lower(m['name'],lane_shore.lower(m['name'],pos))))
                pos,normals,uv,triangles = school_pass.cut(m['name'],school_pass.lower(m['name'],pos),normals,uv,triangles)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,school_front.HOLE)
                pos,normals,uv,triangles = school_pass.cut(m['name'],upper_lane.lower(m['name'],pos),normals,uv,triangles,upper_lane.AREA)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,upper_lane.RECESS)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,gable_lane.HOLE)
                pos,normals,uv,triangles = school_pass.cut(m['name'],gym_lane.lower(m['name'],pos),normals,uv,triangles,gym_lane.COURT)
                pos,normals,uv,triangles = school_pass.cut(m['name'],shrine_yard.lower(m['name'],pos),normals,uv,triangles,shrine_yard.AREA)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,shrine_yard.EXIT_AREA)
                pos,normals,uv,triangles = school_pass.cut(m['name'],shrine_lane.lower(m['name'],pos),normals,uv,triangles,shrine_lane.AREA)
                for area in (tea_lane.LOT.buffer(.13),tea_lane.STRIP,tea_lane.NORTH,tea_lane.LANE,gate_lane.AREA,gate_lane.SOUTH,hill_end.AREA):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,area)
                if m['name'].startswith(('W_','T_terrace')):
                    pos,normals,uv,triangles = school_pass.trim_walls(pos,normals,uv,triangles,tea_lane.DOORSTEP.union(gate_lane.SOUTH.buffer(.3)).union(shrine_yard.EXIT_AREA.buffer(.3)).union(shrine_yard.FRONT))
                # [구역 E01]
                # [구역 E02]
                # [구역 E06] 땅 낮추기와 자르기. 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
                pos,normals,uv,triangles = school_road.cut(m['name'],pos,normals,uv,triangles)
                # [구역 E11]
                for area in (shrine_corner.AREA,shrine_corner.STAIR,corner_east.AREA,shrine_back.ENDCUT):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,area)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,corner_east.OLD_CROSS if m['name'].startswith('R_') else corner_east.RISE)
                # [구역 E14]
                pos = east_street.lower(m['name'],pos)
                # [구역 E15]
                # [구역 E25]
                # [구역 E35]
                for area in (shrine_fork.AREA,shrine_fork.BANK):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,area)
                triangles = shrine_fork.walls(m['name'],pos,triangles)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,ridge_lane.AREA)
                triangles = ridge_lane.walls(m['name'],pos,triangles)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,stone_ridge.AREA)
                triangles = stone_ridge.walls(m['name'],pos,triangles)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,bamboo_turn.AREA)
                triangles = bamboo_turn.walls(m['name'],pos,triangles)
                if m['name'].startswith(('R_','T_ground')):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,vine_lane.FLOOR)
                triangles = vine_lane.walls(m['name'],pos,triangles)
                if m['name'].startswith(('R_','T_ground')):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,bank_fork.CUT)
                triangles = bank_fork.walls(m['name'],pos,triangles)
                if m['name'].startswith(('R_','T_ground')):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,hotel_yard.CUT)
                triangles = hotel_yard.walls(m['name'],pos,triangles)
                pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,empty_house.AREA)
                triangles = empty_house.walls(m['name'],pos,triangles)
                if m['name'].startswith(('R_','T_ground')):
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,shade_fork.CUT)
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,shade_fork.TIN)
                if m['name']=='T_ground':
                    pos,normals,uv,triangles = school_pass.cut(m['name'],pos,normals,uv,triangles,shade_fork.PIER)
                triangles = shade_fork.walls(m['name'],pos,triangles)
                # [구역 E42]
                # [구역 끝]
            pos = east_climb.grade(path.with_name('world_v11.json'),m['name'],pos)
            if not scatter:
                pos = port_link.grade(path.with_name("world_v11.json"),m["name"],pos)
                triangles = port_road.trim(m['name'],pos,triangles)
                pos,normals,uv,triangles = port_steps.cut(m["name"],pos,normals,uv,triangles,summit._cut_boxes)
                if m['name'] in ('W_rc','W_ishizumi','W_kenchi','W_kiso','T_terrace'):
                    pos,normals,uv,triangles = summit._cut_boxes(pos,normals,uv,triangles,[
                        (148.61,150.35,58.7,61.08),(149.16,150.98,60.98,63.28)])
                pos,triangles = bay_stairs.grade(path.with_name("world_v11.json"),m["name"],pos,triangles)
                pos,triangles = tile_pass.grade(path.with_name("world_v11.json"),m["name"],pos,triangles)
                pos,triangles = wall_steps.grade(m["name"],pos,triangles)
                pos,triangles = west_descent.grade(m["name"],pos,triangles)
                pos = needle_lane.grade(m["name"],pos)
                pos,normals,uv,triangles = road_grade.bath_exit(pos,normals,uv,triangles,summit._cut_boxes)
                pos = ridge_link.grade(m["name"],pos)
                pos,triangles = piano_lane.grade(path.with_name("world_v11.json"),m["name"],pos,triangles)
                pos,triangles = upper_bend.grade(path.with_name("world_v11.json"),m["name"],pos,triangles)
                pos,triangles = shrine_rise.trim(m["name"],pos,triangles)
                pos,triangles = four_steps.trim(m["name"],pos,triangles)
                pos,normals,uv,triangles = north_loop.twin_cut(m["name"],pos,normals,uv,triangles,summit._cut_boxes)
                pos,triangles = north_loop.grade(path.with_name("world_v11.json"),m["name"],pos,triangles)
                triangles = east_ridge.trim(m["name"],pos,triangles)
                pos = east_ridge.grade(path.with_name("world_v11.json"),m["name"],pos)
                pos = east_spur.grade(path.with_name("world_v11.json"),m["name"],pos)
            if m['name']=='R_asphalt':
                pos,normals,uv,triangles = port_fork.fork(pos,normals,uv,triangles)
            if path.name=='SM_Terrain.glb' and m['name']=='W_ishizumi':
                pos = port_fork.corner(pos)
            if path.name=="SM_Terrain.glb":
                pos = rail_walk.grade(path.with_name("world_v11.json"),m["name"],pos,scatter)
            pos = rail_walk.tower_foot(m["name"],pos)
            pos = east_steps.grade(m['name'],lower(m['name'],pos))
            if (path.name,m['name']) in (('SM_Paths.glb','R_asphalt'),('SM_Terrain.glb','W_ishizumi')):
                pos,normals = descent.school_turn(m['name'],pos,normals,triangles)
                wall = m['name']=='W_ishizumi'
                pos,normals = port_fork.coffee_turn(pos,normals,triangles,wall)
                pos,normals = road_grade.port_bend(pos,normals,triangles,wall)
                pos,normals = road_grade.turns(pos,normals,triangles,wall)
            if (path.name,m['name']) in (('SM_Paths.glb','R_asphalt'),('SM_Terrain.glb','T_ground')):
                pos,normals = road_grade.crossing(pos,normals,triangles,terrain=m['name']=='T_ground')
                if m['name']=='R_asphalt':
                    pos,normals = road_grade.rail_ramp(pos,normals,triangles)
            if path.name=='SM_Walls.glb':
                if m['name']=='W_kenchi':
                    triangles = summit.inn_wall(pos,triangles)
                if m['name'] in ('W_kenchi','W_kiso'):
                    pos = road_grade.dye_footing(road_grade.bath_footing(pos))
                    pos,normals,uv,triangles = road_grade.bath_corner(m['name'],pos,normals,uv,triangles)
                pos = west_lane.shop_corner(m['name'],pos)
                triangles = west_lane.trim_cap(m['name'],pos,triangles)
            if not scatter:
                pos = west_loop.grade(m["name"],pos)
            if path.name=='SM_Terrain.glb' and m['name'] in ('T_ground','W_ishizumi'):
                if m['name']=='T_ground':
                    pos = grove_steps.grade(grove.entry(pos))
                    pos,normals = bath_path.junction_bank(pos,normals,triangles)
                else:
                    pos = grove.approach(pos,wall=True)
                pos = bath_path.shoulder(descent.garden_entry(m['name'],pos))
                if not scatter:
                    pos,normals,uv,triangles = summit._cut_boxes(pos,normals,uv,triangles,[bath_path.CUT])
            if not scatter and m['name'] in ('T_ground','W_ishizumi','W_kenchi','R_informal','R_roji'):
                pos,normals,uv,triangles = school.bank_entry(pos,normals,uv,triangles,summit._cut_boxes)
            if not scatter and m['name'] in ('W_ishizumi','W_kenchi','W_kiso','T_terrace','T_ground','R_roji'):
                # 아랫길에서 오르는 15단 폭만큼만 기존 돌담과 흙을 절단한다.
                box = (west_lane.LEFT-.04,west_lane.RIGHT+.04,west_lane.FOOT,west_lane.END)
                pos,normals,uv,triangles = summit._cut_boxes(pos,normals,uv,triangles,[
                    (175.01,176.03,159.31,162.90),
                    *grove_steps.CUT,box,(216.84,217.92,234.21,234.69),
                    # LN113 동쪽에서 흙과 기존 돌담 윗면이 계단 코를 비스듬히 덮던 부분.
                    (219.07,219.94,233.70,234.66),(219.07,219.76,234.65,235.05),
                    (167.55,170.48,190.32,191.51),(167.55,168.50,191.5,192.4),(170.46,171.75,188.0,191.50),
                    (170.59,172.82,186.36,188.04),
                    # LN114 아래 참과 부채꼴 단 위로 옛 화단의 흙과 석축이 남지 않게 한다.
                    (170.81,172.35,185.95,187.30),(172.35,174.31,185.19,187.31),
                    # 곧게 편 주계단 동쪽. 옛 화단의 흙과 석축을 걷는다.
                    (171.75,174.86,187.2,189.2),(174.3,174.8,185.3,187.25),(171.7,172.4,188.0,190.3),
                    (172.33,175.18,182.11,183.18)])
            if not scatter and m['name'] in ('T_ground','W_ishizumi','T_terrace','R_informal'):
                pos,normals,uv,triangles = roof_lane.porch_cut(pos,normals,uv,triangles,summit._cut_boxes,
                                                                  informal=m["name"]=="R_informal")
            if not scatter and m['name'] in ('T_ground','W_ishizumi'):
                # 옛 첫 단 바로 밑에만 남은 쐐기 모양 흙과 돌.
                pos,normals,uv,triangles = summit._cut_boxes(pos,normals,uv,triangles,[(176.025,177.06,159.31,161.06)])
            if path.name=='SM_Paths.glb' and m['name'] in ('R_conc_stair','R_roji','R_conc_plain'):
                pos = gym_stairs.side_lane(m['name'],pos)
                if m['name']=='R_conc_plain':
                    triangles = east_doors.trim(pos,triangles)
            if path.name=='SM_Paths.glb' and m['name'] in ('R_conc_stair','R_roji'):
                # 육교 아래에서 철길로 끊기는 네 짧은 잔여 골목만 걷어낸다.
                # 동쪽 흙길을 받치는 계단과 위쪽 아스팔트는 유지한다.
                center = pos[triangles].mean(1)
                dx,dz = center[:,0]-250.39,center[:,2]+112.81
                forward = dx*.4364+dz*.8998
                side = -dx*.8998+dz*.4364
                old = (forward>1.2)&(forward<5.85)&(side> -1.18)&(side<3.05)&(center[:,1]<8.25)
                if old.any():
                    print('[town12] 육교 밑 옛 계단·골목 제거',m['name'],old.sum())
                    triangles = triangles[~old]
                pos,normals,uv,triangles = roof_lane.cut(m['name'],pos,normals,uv,triangles,summit._cut_boxes)
                pos,normals,uv,triangles = summit.cut(m['name'],pos,normals,uv,triangles)
                if m['name']=='R_conc_stair':
                    triangles = shop_steps.clear_old(pos,triangles)
                    triangles = school.porch_trim(pos,triangles)
                    triangles = east_climb.trim(pos,triangles)
                    triangles = east_steps.trim(pos,triangles)
                    stationery.footing(pos)
                    triangles = grove_steps.cut_old(pos,triangles)
                    pos,normals,uv,triangles = grove_steps.bend(pos,normals,uv,triangles)
                    # 정상 위 기존 일곱 단만 교체한다. 바로 아래 LN058의 마지막 단은 유지한다.
                    q = pos[triangles]
                    triangles = triangles[~(north_ridge.upper_flight(q)&(q[:,:,1].max(1)>100.44))]
            if not scatter and m['name'] in ('R_roji','R_asphalt','T_ground','W_ishizumi'):
                box = (73.75,78.27,north_ridge.SOUTH+.005,north_ridge.NORTH-.005)
                pos,normals,uv,triangles = summit._cut_boxes(pos,normals,uv,triangles,[box])
            if m['name']=='R_roji':
                # LN097 부채꼴 계단 안으로 튀어나온 LN146의 옛 포장 끄트머리.
                pos,normals,uv,triangles = summit._cut_boxes(
                    pos,normals,uv,triangles,[(5.08,6.01,157.02,158.12)])
                pos,normals,uv,triangles = grove_steps.landing(
                    pos,normals,uv,triangles,summit._cut_boxes)
                # LN003의 옛 계단과 닿던 삼각형을 새 층계참 아래로 내린다.
                x,h,z = pos.T
                hit = (x>75.25)&(x<78.6)&(z<-253.15)&(z>-254.12)&(h>100.59)
                pos = pos.copy()
                pos[hit,1] = 100.58
        if path.name in ('SM_Terrain.glb','SM_Walls.glb','SM_Paths.glb') and not street and not scatter:
            pos,normals,uv,triangles = lookout_bend.cut(path.with_name('world_v11.json'),m['name'],pos,normals,uv,triangles,summit._cut_boxes)
        if path.name=='SM_Houses.glb':
            pos = hillside_doors(m['name'],pos,triangles)
            triangles = port_steps.buried_shop(m["name"],pos,triangles)
            pos,triangles = rooftops.port_canopy(m["name"],pos,triangles)
            triangles = track_upper.clear(m['name'],pos,triangles)
        if not scatter:
            pos = market_fork.seat(m['name'],pos)
            if not street:
                pos,normals,uv,triangles = car_park.clear(m['name'],pos,normals,uv,triangles)
                triangles = garage_row.clear(m['name'],pos,triangles)
                triangles = lot_side.clear(m['name'],pos,triangles)
                triangles = park_row.clear(m['name'],pos,triangles)
                triangles = park_corner.clear(m['name'],pos,triangles)
                triangles = step_corner.clear(m['name'],pos,triangles)
                triangles = sea_corner.clear(m['name'],pos,triangles)
                pos,normals,uv,triangles = step_corner.lay(m['name'],pos,normals,uv,triangles,summit._cut_boxes)
                triangles = shade_fork.raze(m['name'],pos,triangles)
                pos,normals,uv,triangles = plaza.clear(m['name'],pos,normals,uv,triangles)
        yield m['name'], m['pbrMetallicRoughness']['baseColorFactor'][:3], pos, normals, uv, triangles

    if path.name=='SM_Paths.glb' and not street:
        yield from landings()
        yield from port_steps.paving()
        yield from car_park.paving()
        yield from plaza.paving()
        yield from school_road.road()
        yield from port_road.paving()
        yield from grove_steps.steps()
        yield from gym_stairs.lane_pads()
        yield from school.porch_steps()
        yield from east_doors.pads()
        yield from hillside_pads()
        yield from east_steps.pads()
        yield from bay_stairs.pads(path.with_name("world_v11.json"))
        yield from tile_pass.pads(path.with_name("world_v11.json"))
        yield from wall_steps.pads()
        yield from ridge_link.pads()
        yield from lookout_bend.pads(path.with_name('world_v11.json'))
        yield from west_descent.pads()
        yield from west_loop.pads()
        yield from needle_lane.pads(path.with_name("world_v11.json"))
        yield from piano_lane.pads(path.with_name("world_v11.json"))
        yield from market_fork.paving()
        yield from upper_bend.pads(path.with_name("world_v11.json"))
        yield from four_steps.pads()
        yield from shrine_rise.pads()
        yield from north_loop.pads(path.with_name("world_v11.json"))
        yield from east_ridge.pads(path.with_name("world_v11.json"))
        yield from east_spur.pads(path.with_name("world_v11.json"))
        yield from east_climb.pads(path.with_name("world_v11.json"))
        world = json.loads(path.with_name("world_v11.json").read_text())
        yield from citrus_lane.paving(world)
        yield rail_east.pavement(world)
    if path.name=='SM_Walls.glb' and not street:
        yield from lookout_bend.walls(path.with_name('world_v11.json'))
        yield abutment()
        yield from harbor_wall()
        yield from port_steps.wall()


def family(name):
    if name in ('H_pot','H_plant','H_fan','H_meter','H_ac','H_plate','H_lpg','H_lamp','H_pole','H_grille','H_sash','H_sill','H_gutter','H_rail_bar'):
        return 'Detail'
    if name in ('T_ground','R_informal'):
        return 'Soil'
    if name == 'Paint':
        return 'Detail'
    if name == 'Drain':
        return 'Drain'
    if name == 'Stoop':
        return 'Stoop'
    if name == 'Court':
        return 'Court'
    if name == 'S_gravel':
        return 'Ballast'
    if name in ('R_asphalt','R_station_tile','R_roji','R_conc_stair','T_terrace'):
        return 'Paving'
    if name == 'W_kenchi':
        return 'Blockwork'
    if name == 'W_ishizumi':
        return 'Masonry'
    if name.startswith('W_') or name == 'H_found':
        return 'Wall'
    if name.startswith('H_roof') or name in ('S_kawara','B_roof'):
        return 'Roof'
    if name.startswith('H_wall') or name=='B_rc':
        return 'Facade'
    return 'Body'


def seat_terraces(path, pos, triangles):
    """집터의 윗면은 유지하고 측면만 인접한 도로와 흙 아래까지 내린다."""
    from scipy.ndimage import minimum_filter
    from ground import draw, H, W, X0, Y0, SCALE, VOID
    base = np.full((H,W),VOID,np.float32)
    for src in (path.with_name('SM_Terrain.glb'),path):
        for key,_,points,_,_,faces in read(src):
            if key in ('T_ground','R_roji','R_asphalt','R_conc_stair','R_conc_plain','R_informal','R_station_tile'):
                draw(base,points,faces)
    base[base==VOID] = np.inf
    # 옆면 한 변은 최대 2 m다. 양 끝에서 중간의 낮은 지면까지 포함한다.
    base = minimum_filter(base,size=2*round(1.25*SCALE)+1)
    heights = pos[triangles,1]
    sides = triangles[np.ptp(heights,axis=1)>.01]
    h = pos[sides,1]
    bottom = np.unique(sides[h<h.max(1,keepdims=True)-.01])
    x,y = np.rint((pos[bottom][:,[0,2]]*[1,-1]-[X0,Y0])*SCALE).astype(int).T
    inside = (x>=0)&(x<W)&(y>=0)&(y<H)
    ids = bottom[inside]
    result = pos.copy()
    result[ids,1] = np.minimum(pos[ids,1],base[y[inside],x[inside]]-.25)
    # B2369 아래채 뒤는 지형 표본이 빠져 있다. 단의 아랫변을 뒤뜰 아래까지 내린다.
    px,py,pz = pos[bottom].T
    back = (px>157)&(px<166)&(pz<-80.8)&(pz>-85.3)&(abs(py-8.95)<.01)
    result[bottom[back],1] = 3.28
    return result


def window_data(pos, triangles):
    """원본의 창 한 장은 두 삼각형. 뒤틀림 없이 창마다 천 좌표와 고정된 변형값을 만든다."""
    ids = triangles.reshape(-1,6)
    q = pos[ids]
    if not (np.array_equal(q[:,0],q[:,3]) and np.array_equal(q[:,2],q[:,4])):
        raise ValueError("창 사각형 정점 순서 변경")
    width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
    height = q[:,2,1]-q[:,0,1]
    center = (q[:,0]+q[:,2])*.5
    seed = np.rint(center*100).astype(np.int64) @ [73856093,19349663,83492791]
    uv = np.empty((len(pos),2),'f')
    uv[ids] = [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]
    params = np.empty((len(pos),3),'f')
    params[ids] = np.column_stack([(seed%997)/997,width/6,np.maximum(0,height)/4])[:,None,:]
    return uv,params


def surfaces(path,parts=None):
    if path.name=='SM_Paths.glb':
        yield from bath_path.junction_wall()
        yield from port_road.abutments()
        yield port_fork.wall()
        yield bath_path.bath_cap(read(path.with_name("SM_Terrain.glb")))
        yield from low_foundations(json.loads(path.with_name('world_v11.json').read_text()))
    if path.name=='SM_Houses.glb':
        yield from lining()
        yield from rooftops.port_shed()
        yield from stair_corner()
        yield west_lane.apron()
        parts = market.replace(parts if parts is not None else list(read(path)))
    if path.name=="SM_Story.glb":
        for name,rgb,p,n,uv,t in studio(path, school.replace(shrine.roofs(read(path)))):
            if name=='B_glass':
                # 장면 건물 자료에 섞여 있는 가정집 미닫이창. 교사와 상점의 띠창은 그대로 둔다.
                pairs = t.reshape(-1,6)
                q = p[pairs]
                home = (abs(np.linalg.norm(q[:,1]-q[:,0],axis=1)-1.65)<.002)&(abs(q[:,2,1]-q[:,0,1]-1.2)<.002)
                if home.any():
                    yield 'Window',rgb,p,n,uv,pairs[home].reshape(-1,3)
                t = pairs[~home].reshape(-1,3)
            if len(t):
                yield name,rgb,p,n,uv,t
        return
    joints = {}
    if path.name=='SM_Walls.glb':
        # 같은 꼭짓점에서 만나는 옹벽과 덮개를 함께 이동한다.
        for name, _, pos, normal, _, _ in read(path):
            if name not in ('W_kenchi','W_ishizumi'):
                continue
            pts, index = np.unique(pos,axis=0,return_inverse=True)
            directions = np.zeros_like(pts)
            np.add.at(directions,index.ravel(),normal)
            directions[:,1] = 0
            directions *= .018/np.maximum(np.linalg.norm(directions,axis=1,keepdims=True),1.)
            # 막돌 옹벽도 집터의 수직 마감보다 앞으로 낸다. 맞닿는 모서리는 기존 마름돌 기준.
            for p,d in zip(pts,directions):
                if name=='W_kenchi' or tuple(p) not in joints:
                    joints[tuple(p)] = d
    for part in (read(path) if parts is None else parts):
        # 도랑은 마을 전체 도로망에만 놓는다. 주차장과 광장 바닥(car_park·plaza)은 뺀다.
        if path.name=='SM_Paths.glb' and part[0]=='R_asphalt' and np.ptp(part[2][:,0])>100:
            name,rgb,pos,normals,uv,tris = part
            road = pos[tris[normals[tris[:,0],1]>.55]]
            world = json.loads(path.with_name('world_v11.json').read_text())
            yield rail_lane.track_drain(road,world)
            yield descent.school_covers(road,world)
            yield bath_path.bath_drain(road)
            yield descent.ridge_covers(road,world)
            yield port_road.drain(road,world)
            yield port_fork.gutter(road,world)
            # 포장의 수직 단면은 수평 투영에서 한 줄로 늘어나므로 돌담 쪽 재질로 넘긴다.
            x,h,z = pos[tris].mean(1).T
            side = (abs(normals[tris,1])<.05).all(1)&(x>30)&(x<69)&(z<-75)&(z>-101)&(h>21)
            yield 'W_ishizumi',[.54,.51,.48],pos,normals,uv,tris[side]
            part = name,rgb,pos,normals,descent.asphalt_uv(road,pos),tris[~side]
        if path.name=='SM_Terrain.glb' and part[0]=='T_ground':
            # 창고 뒤 층계참을 관통하는 흙만 누른다. 위쪽 돌담을 받치는 비탈은 남긴다.
            name,rgb,pos,normals,uv,tris = part
            x,y,z = pos.T
            under = (x>=83.97)&(x<85.08)&(z< -201.31)&(z> -201.83)&(y>76.2)
            pos = pos.copy()
            pos[under,1] = 76.17
            part = name,rgb,pos,normals,uv,tris
        if path.name=='SM_Buildings.glb' and part[0]=='B_canopy':
            # B1945의 공중에 남은 차양만 제외한다. 계단 옆 기둥과 지붕은 TinGarden12에서 함께 놓는다.
            name,rgb,pos,normals,uv,tris = part
            # B2325 위판과 처마를 같은 높이만큼 올린다. 밑면과 보 위치는 StationPlatform에서 맞춘다.
            x, y, z = pos.T
            platform = (x>8)&(x<114)&(abs(z+(x-100)*.52+8.5)<8)&(y>5.87)&(y<6.15)
            pos = pos.copy()
            pos[platform,1] += 7.94-6.134
            low = [83.08,79.07,-201.72]
            high = [86.18,79.34,-198.75]
            old = ((pos>=low)&(pos<=high)).all(1)
            # 신사 手水舎(B2089)는 ShrineEast.gd에서 기둥과 지붕을 갖춰 짓는다.
            old |= ((pos>=[287.2,28.,-213.1])&(pos<=[294.1,28.4,-205.4])).all(1)
            # 서쪽 지도 밖 집은 원경으로 교체돼 차양만 허공에 남는다.
            old |= ((pos>=[-44.,5.30,0.1])&(pos<=[-26.45,5.76,33.3])).all(1)
            # B2426은 상점 차양과 떨어져 차도 위로 길게 뜬 지도 윤곽이다.
            # 집에 고정된 개별 차양은 SM_Houses에서 유지한다.
            old |= ((pos>=[162.68,5.79,-56.86])&(pos<=[229.84,6.05,5.57])).all(1)
            part = name,rgb,pos,normals,uv,tris[~old[tris].all(1)]
        if path.name=='SM_Buildings.glb' and part[0]=='W_ditch_lid':
            # 기본 수로의 덮개가 도로를 비스듬히 가로지르던 상점길은 실제 도로에 맞춰 다시 얹는다.
            for part in quay.drain(read(path.with_name('SM_Paths.glb')),json.loads(path.with_name('world_v11.json').read_text())):
                # 도로 페인트는 덮개가 아니므로 자르지 않는다.
                yield part if part[0]=='Paint' else (*part[:5],lane_shore.trim('W_ditch_lid',part[2],part[5]))
            continue
        if path.name=='SM_Buildings.glb' and part[0]=='steel_deck':
            yield descent.covers(read(path.with_name('SM_Paths.glb')))
            continue
        if joints and part[0] in ('W_kenchi','W_kiso','W_rc','W_ishizumi'):
            name, rgb, pos, normals, uv, tris = part
            zero = np.zeros(3,dtype='f')
            pos = pos + np.array([joints.get(tuple(p),zero) for p in pos])
            part = name, rgb, pos, normals, uv, tris
        if path.name=='SM_Walls.glb' and part[0] in ('W_ishizumi','W_kiso'):
            name, rgb, pos, normals, uv, tris = part
            # 돌담 윗면에는 평면 좌표를 사용하고 집터와 겹치는 곳은 8 mm 낮춘다.
            cap = (normals[tris,1]>.3).all(1)
            if name=='W_kiso' and cap.any():
                # LN136 두 굽이의 옛 덮개만 걷는다. 아래 흙면과 TileGarden12의
                # 화단·돌담이 이어지고, 가운데 집터의 수평 포장은 그대로 남긴다.
                x,h,z = pos[tris[cap]].mean(1).T
                edge = (x-z>224.5)&(x-z<225.7)
                beds = (x>104.6)&(x<106.7)&(h>40.7)&(h<43.)
                lower = (x>111.6)&(x<114.)&(h>36.)&(h<38.5)
                remove = np.flatnonzero(cap)[edge & (beds | lower)]
                if len(remove):
                    tris = np.delete(tris,remove,axis=0)
                    cap = np.delete(cap,remove)
            if cap.any():
                top = pos.copy()
                top[:,1] -= .008
                if name=="W_ishizumi":
                    yield from school.porch_wall(top,tris[cap])
                # 옹벽 보정은 W_kiso와 같이 하고 묶을 때만 마당 재질로 보낸다.
                yield 'W_kiso', [.57,.55,.51], top, normals, np.full((len(top),2),-128.,dtype='f'), tris[cap]
            if (~cap).any():
                yield name, rgb, pos, normals, uv, tris[~cap]
            continue
        if part[0] in ('T_ground','R_informal'):
            name, rgb, pos, normals, uv, tris = part
            if name=='R_informal':
                sod,tris = rail_side.sod(pos,normals,uv,tris)
                yield sod
            if name=='T_ground':
                yield from four_steps.terraces()
                yield from four_steps.terraces(shrine_rise.beds())
                yield from bay_stairs.bank(path.with_name("world_v11.json"))
                yield from piano_lane.bank(path.with_name("world_v11.json"))
                yield from north_loop.wall(path.with_name("world_v11.json"))
                yield east_ridge.bank(rgb)
                pos,tris = blend_border(pos,tris)
                yield from shade_fork.brink(empty_house.brink(hotel_yard.brink(bank_fork.brink(vine_lane.brink(bamboo_turn.brink(stone_ridge.brink(closures(pos,normals,tris))))))))
            # 기존 짧은 수직 흙띠가 높아진 옹벽 한가운데 네모로 끼지 않도록 잇는다.
            vertical = (normals[tris,1]==0).all(1)
            upright = vertical & (pos[tris,1].min(1)>15)
            for key,use in [('W_kiso',vertical & ~upright),('W_ishizumi',upright)]:
                sides = tris[use]
                if name=='T_ground':
                    sides = uncovered(read,path,pos,sides)
                yield key, [.57,.55,.51], pos, normals, uv, sides
            # 경계 메우기가 재질만 달라지는 모서리에 수직 면을 만들지 않도록 마지막에 나눈다.
            tris = tris[~vertical]
            if name=='T_ground':
                wall,tris = port_fork.retaining_banks(pos,tris)
                yield wall
            yield name, rgb, pos, normals, uv, tris
            continue
        if path.name=='SM_Houses.glb':
            if part[0] in ('H_ridge_kawara','H_ridge','H_gutter'):
                yield from rooftops.closed_strips(part)
                continue
            if part[0]=='H_parapet':
                yield from solids(part[2],part[5])
                continue
            if part[0]=='H_parapet_cap':
                continue
        yield part


def pack(paths, dest, extra=(), *, heights=None, panes=None):
    # 48 m 칸별로 시야 밖 메시를 가리고 같은 재질의 색 차이는 정점에 담는다.
    groups = defaultdict(list)
    for path in paths:
        if path.name=="SM_Story.glb":
            shrine.build(groups)
            shrine.wings(groups,path,read(path))
            school.build(groups,read(path))
            rail_lane.build(groups)
            camera_lane.build(groups)
            quay.build(groups,json.loads(path.with_name("world_v11.json").read_text()))
        parts = None
        if path.name=="SM_Houses.glb":
            canopy(groups)
            parts = list(read(path))
            shrine_lane.raze(parts)
            corner_east.raze(parts)
            shrine_fork.raze(parts)
            ridge_lane.raze(parts)
            empty_house.raze(parts)
            clear_heaters(parts)
            hillside.check_walls(parts)
            hillside.check_glazing(chain(parts,lining()))
            hillside.frontage(groups,path)
            prepare(groups,parts)
            hang(groups,parts)
            finishes = Finishes(path)
            wall_uv = bake_shade(parts,dest.with_name("shade.bin"))
        for name, rgb, pos, normal, uv, triangles in chain(surfaces(path,parts),extra if path.name=="SM_Paths.glb" else ()):
            if path.name=='SM_Houses.glb':
                pos = rooftops.seat_gable(name,pos)
                triangles = high_street.clear(name,pos,triangles)
                triangles = upper_lane.clear(name,pos,hill_terrace.clear(name,pos,avenue_corner.clear(name,pos,avenue_shops.clear(name,pos,triangles))))
                triangles = gate_lane.clear(name,pos,tea_lane.clear(name,pos,school_front.clear(name,pos,sando.clear(name,pos,triangles))))
                # [구역 E01]
                # [구역 E02]
                # [구역 E06] 옛 집 걷어 내기. 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
                # [구역 E11]
                pos,normal,uv,triangles = corner_east.fell(name,pos,normal,uv,triangles)
                pos = corner_east.seat_shop(name,pos,triangles)
                # [구역 E14]
                pos,normal,uv,triangles = east_street.clear(name,pos,normal,uv,triangles)
                # [구역 E15]
                # [구역 E25]
                # [구역 E35]
                # [구역 E42]
                # [구역 끝]
                pos = high_street.tuck(name,high_street.lower_roof(name,pos))
            elif path.name=='SM_Story.glb':
                triangles = high_street.open_shed(pos,triangles)
                triangles = tea_lane.raze(pos,triangles)
                # [구역 E01]
                # [구역 E02]
                # [구역 E06] 이야기 건물 걷어 내기. 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
                # [구역 E11]
                # [구역 E14]
                # [구역 E15]
                # [구역 E25]
                # [구역 E35]
                # [구역 E42]
                # [구역 끝]
            # E11은 모든 묶음의 옛 옹벽을 걷으므로 위 갈래 밖에 둔다.
            triangles = shrine_back.clear(name,pos,corner_east.clear(name,pos,shrine_corner.clear(name,pos,triangles)))
            if path.name=='SM_Paths.glb' and name.startswith('R_'):
                # 층계로 따로 짓는 옛 단(pads)도 새 오르막 자리에서는 걷는다.
                pos,normal,uv,triangles = corner_east.sweep(name,pos,normal,uv,triangles)
            pos = high_street.cut_bank(name,rail_lane.lower(name,pos))
            pos = camera_lane.lower(name,pos)
            pos = shop_steps.seat_b2380(name,pos)
            pos = stationery.seat(name,pos)
            pos = quay.lower(name,pos)
            if name == 'BG_river' or (path.name=='SM_Paths.glb' and name=='H_rail'):
                continue
            if name=='T_terrace' and path.name=='SM_Paths.glb':
                pos = seat_terraces(path,pos,triangles)
                # 공동 계단이 덮는 두 집터 끝은 보행 높이 아래로 묻는다.
                north_loop.seat_twin(pos)
                # 역 북쪽의 옛 집터 단차를 셔터 앞과 빈터에서만 도로 아래로 낮춘다.
                dx, dz = pos[:,0]-102.1, pos[:,2]+29.6
                u = dx*np.cos(.25)-dz*np.sin(.25)
                v = dx*np.sin(.25)+dz*np.cos(.25)
                apron = (u>-11.5)&(u<15.9)&(v<-2.3)&(v>-10.4)&(pos[:,1]<3.92)
                pos[apron,1] = np.minimum(pos[apron,1],3.23+.006*u[apron])
                uv = np.full((len(pos),2),-128.,dtype='f')
            if name=='S_gravel':
                # 평판 레일 자리에 침목·강재를 그리므로 드러날 침목 높이만큼 도상을 낮춘다.
                pos = pos.copy()
                px, py = pos[:,0], -pos[:,2]
                if path.name != "SM_Story.glb":  # 신사 마당 자갈은 원래 높이를 유지
                    pos[(px<150)|(px>200)|(py<40)|(py>90),1] -= .12
                else:
                    name = "Court"
                    uv = pos[:,[0,2]]*.52
                rgb = [.57,.54,.51]
            if path.name=='SM_Terrain.glb' and name in ('T_ground','W_ishizumi'):
                pos,normal,uv,triangles = port_steps.recessed_door(pos,normal,uv,triangles,summit._cut_boxes)
            mid = pos[triangles].mean(1)
            x, y = mid[:,0], -mid[:,2]
            # LN144의 지면은 굽은 계단과 화단 아래로 낮춘다. 기존 지면의 구멍은 만들지 않는다.
            if name in ('T_ground','T_terrace','W_ishizumi'):
                pos = pos.copy()
                px, py = pos[:,0], -pos[:,2]
                pocket = (px>178.9)&(px<188.6)&(py>74.2)&(py<85.15)
                # B2385와 B2390 사이. 이전 단의 윗점까지 내려야 새 돌담 앞에 삼각형이 남지 않는다.
                pocket |= (px>181.)&(px<186.85)&(py>=85.15)&(py<86.34)
                pos[pocket,1] = np.minimum(pos[pocket,1],4.28)
            if name in ('R_roji','R_conc_stair','R_conc_plain','R_informal','W_kiso','W_kenchi','W_rc','W_ishizumi'):
                keep = ~((x>178.85)&(x<189)&(y>74.15)&(y<85.4))
                keep &= ~((x>181.)&(x<186.85)&(y>=85.4)&(y<86.34))
                triangles, mid = triangles[keep], mid[keep]
            if not len(triangles):
                continue
            # glb 1차 생성기의 색은 0~1 sRGB. 정점색은 선형으로 전달한다.
            color = np.power(np.asarray(rgb),2.2).astype('f')
            if name=='H_plant' and path.name=='SM_Houses.glb':
                caps = leaves(groups,pos,normal,triangles,parts)
                triangles, mid = triangles[~caps],mid[~caps]
                if not len(triangles):
                    continue
            if name=='H_meter' and path.name=='SM_Houses.glb':
                panes = np.concatenate([v[t] for key,_,v,_,_,t in read(path) if key in ('H_glass','H_glass_frost')])
                removed = mail(groups,pos,normal,triangles,panes)
                triangles, mid = triangles[~removed],mid[~removed]
            if name=='H_door' and path.name=='SM_Houses.glb':
                entries(groups,pos,normal,triangles)
            if name=='H_pole' and path.name=='SM_Houses.glb':
                laundry(groups,pos,normal,triangles)
            frost = name=='H_glass_frost' and path.name=='SM_Houses.glb'
            glass = name=='Window' or frost or (name=='H_glass' and path.name=='SM_Houses.glb')
            if name=='R_conc_stair':
                # 계단은 월드 좌표로 골재를 잇는다. UV.x에 옆면 위에서부터의 깊이를 둔다.
                uv = np.full((len(pos),2),-256.,dtype='f')
                uv[:,0] = 0
                depth = pos[triangles,1].max(axis=1)[:,None]-pos[triangles,1]
                np.maximum.at(uv[:,0],triangles,depth)
            if family(name)=='Roof':
                uv = np.zeros_like(uv)
                if 'kawara' in name:
                    uv[:,0] = 1
                    if path.name=='SM_Houses.glb' and heights is not None:
                        rooftops.tile_ends(groups,pos,normal,triangles,color,heights)
                elif 'metal' in name or 'tin' in name:
                    uv[:,0] = 2
                elif 'slate' in name:
                    uv[:,0] = 3
            shutter = name=='H_shutter' and path.name=='SM_Houses.glb'
            if family(name)=='Facade' or shutter:
                # 가로 줄눈이 모서리에서 이어지도록 높이는 월드 좌표로 계산한다.
                uv = np.zeros_like(uv)
                for slot, prefix in enumerate(('H_wall_siding','H_wall_wood','H_wall_tile','H_wall_tin','B_rc'),1):
                    if name.startswith(prefix):
                        uv[:,0] = slot
                        break
            if path.name=="SM_Houses.glb" and name.startswith("H_wall") and len(pos)>4:
                uv += wall_uv[name]
            shop_face = None
            if path.name=="SM_Houses.glb" and name in SHOP_STYLES:
                # 같은 메시의 작은 부속과 뒷면은 기존 색을 유지한다.
                panel = wall_uv[name]
                shop_face = panel[triangles[:,0],1]>0
                uv = panel+[SHOP_STYLES[name],0]
            params = None
            if glass:
                uv, params = window_data(pos, triangles)
                if frost:
                    uv[:,0] += 4
                elif panes is not None:
                    window_view.mark(pos,normal,triangles,uv,panes)
            elif path.name=="SM_Houses.glb":
                finish = finishes.paint(name,pos,triangles,uv)
                if finish is not None:
                    ids,paint,mix = finish
                    params = np.broadcast_to(color,(len(pos),3)).copy()
                    params[ids] = (color*(1-mix)+paint*mix)[:,None,:]
            if path.name=="SM_Houses.glb" and name in ("H_sf_sign","H_sf_stripe"):
                pos,normal,params = market.orchard_awnings(name,pos,normal,triangles,color)
            key = np.floor(mid[:,[0,2]] / 48).astype(int)
            codes = key[:,0]*1024+key[:,1]
            if shop_face is not None:
                codes = codes*2+shop_face
            # 지형 보정이 끝난 뒤에만 집터 옆면과 높은 기초를 돌 마감으로 분리한다.
            stone = None
            if name in ('H_found','T_terrace'):
                rise = np.ptp(pos[triangles,1],axis=1)
                stone = (abs(normal[triangles,1])<.08).all(1) & (rise>(2.8 if name=='H_found' else .01))
                codes = codes*2+stone
            cap = name=='W_kiso' and uv[0,1]==-128.
            order = np.argsort(codes, kind='stable')
            for idx in np.split(order, np.flatnonzero(np.diff(codes[order]))+1):
                rows = triangles[idx]
                used, local = np.unique(rows.ravel(),return_inverse=True)
                verts = np.column_stack([pos[used],normal[used],uv[used],params[used] if params is not None else np.broadcast_to(color,(len(used),3))])
                kind = 'Window' if glass else ('Facade' if shutter else family(name))
                if cap:
                    kind = 'Paving'
                if shop_face is not None and shop_face[idx[0]]:
                    kind = 'Facade'
                if stone is not None and stone[idx[0]]:
                    kind = 'Blockwork'
                groups[(*key[idx[0]],kind)].append((verts,local))
    build_glb(dest, groups)


def build_glb(dest, groups):
    views, accessors, nodes, meshes, materials = [], [], [], [], []
    blob = bytearray()
    def put(arr, typ, component=5126, **extras):
        views.append(dict(buffer=0,byteOffset=len(blob),byteLength=arr.nbytes,
                          target=34963 if typ=='SCALAR' else 34962))
        blob.extend(arr.tobytes())
        accessors.append(dict(bufferView=len(views)-1,componentType=component,count=len(arr),type=typ,**extras))
        return len(accessors)-1

    slots = {}
    count = 0
    avenue_shops.trim(groups)
    avenue_corner.trim(groups)
    tea_lane.trim(groups)
    hill_terrace.trim(groups)
    school_yard.trim(groups,dest.stem)
    upper_lane.trim(groups)
    east_street.trim(groups)
    big_crossing.trim(groups)
    lookout_fork.trim(groups)
    if dest.stem in ('Land','Roads'):
        shrine_corner.yard(groups)
    if dest.stem=='Homes':
        shrine_corner.set_back(groups)
        shrine_corner.annex(groups)
        shrine_corner.clear_behind(groups)
        shrine_corner.shrink(groups)
        shrine_corner.retreat(groups)
    # 다른 다듬기가 모두 끝난 뒤에 옮긴다.
    if dest.stem in ('Land','Roads','Homes'):
        school_turn.pack(groups,dest.stem=='Homes')
    for (i,j,kind), parts in sorted(groups.items()):
        if kind not in slots:
            slots[kind] = len(materials)
            materials.append(dict(name=kind,pbrMetallicRoughness=dict(roughnessFactor=0.89,metallicFactor=0)))
        verts = np.concatenate([v for v,_ in parts],dtype='f')
        offsets = np.cumsum([0]+[len(v) for v,_ in parts[:-1]])
        index = np.concatenate([loc+offset for offset,(_,loc) in zip(offsets,parts)])
        if (i,j)==(1,-2) and kind in ('Blockwork','Masonry','Paving','Soil','Wall') and dest.stem in ('Land','Roads'):
            verts,index = port_steps.terrace_pass(verts,index,summit._cut_boxes)
        # 역 지하도 양쪽 계단실만 굴착한다. 터널 위의 선로와 도상은 남긴다.
        if i in (1,2) and j in (-1,0) and kind in ('Soil','Wall','Paving','Ballast'):
            xyz,normal,paint,tri = summit._cut_boxes(
                verts[:,:3],verts[:,3:6],verts[:,6:],index.reshape(-1,3),
                [(87.62,94.34,19.87,21.83),(87.62,95.54,-21.33,-19.37)])
            if not len(tri):
                continue
            verts = np.column_stack((xyz,normal,paint))
            index = tri.ravel()
        # 같은 삼각형 모서리에서 좌표·법선·UV·색이 같은 정점은 공유한다.
        raw = np.ascontiguousarray(verts).view('V44').ravel()
        _, first, remap = np.unique(raw,return_index=True,return_inverse=True)
        v = verts[first]
        pts = v[:,:3]
        attrs = dict(POSITION=put(pts,'VEC3',min=pts.min(0).tolist(),max=pts.max(0).tolist()),
                     NORMAL=put(v[:,3:6],'VEC3'), TEXCOORD_0=put(v[:,6:8],'VEC2'),
                     COLOR_0=put(v[:,8:11],'VEC3'))
        indices = put(remap[index].astype('<u4'),'SCALAR',5125)
        count += len(index)//3
        label = f'{kind}_{i}_{j}'
        nodes.append(dict(name=label,mesh=len(meshes)))
        meshes.append(dict(name=label,primitives=[dict(material=slots[kind],attributes=attrs,indices=indices)]))
    g = dict(asset=dict(version='2.0',generator='tools/world/bake.py'),scene=0,
             scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes,meshes=meshes,
             materials=materials,accessors=accessors,bufferViews=views,buffers=[dict(byteLength=len(blob))])
    _glb_out(str(dest), g, bytes(blob))
    print(f'[town12] {dest.name} {count:,} 삼각형, 묶음 {len(nodes)}, {len(blob)/1e6:.1f} MB')


def bake(tmp):
    files = {'Land':['Terrain','Walls','Buildings','Story'], 'Roads':['Paths'], 'Homes':['Houses']}
    OUT.mkdir(exist_ok=True)
    street_line.world(tmp/"world_v11.json")
    lookout_fork.world(tmp/"world_v11.json")
    # 묘목 배치 순서는 굴착 전 지형을 기준으로 유지한다.
    plant(read(tmp/"SM_Terrain.glb",scatter=True), PLAN/"data", tmp/"trees.json")
    steps = []
    heights = build_walk(read,tmp,PLAN/"data",tmp/"walk.bin",steps)
    # LN012 난간 너머 옹벽 윗면은 집터와 맞닿아 있어 보행면에서 제외한다.
    steps.append(summit.corner_cap(slab))
    panes = []
    for name, sources in files.items():
        base = tmp/'home' if name == 'Homes' else tmp
        pack([base/f'SM_{key}.glb' for key in sources],tmp/f'{name}.glb',steps,heights=heights,panes=panes)
    window_view.bake(panes,read,tmp)
    coast(build_glb,tmp/"Coast.glb")
    world = json.loads((tmp/"world_v11.json").read_text())
    borders(world,PLAN/"data",heights,tmp/"trees.json")
    banks(read(tmp/"SM_Terrain.glb"),world,tmp/"trees.json")
    trails(tmp/"routes.json",heights,tmp/"trees.json",tmp/"trail.bin",read(tmp/"SM_Paths.glb"))
    hillside.verges(read(tmp/"SM_Terrain.glb"),world,tmp/"trees.json")
    quay.edges(read(tmp/"SM_Terrain.glb"),world,tmp/"trees.json")
    banks(read(tmp/"SM_Terrain.glb"),world,tmp/"trees.json",ridge=True)
    rails = hill(world,read,tmp/"SM_Paths.glb",tmp/"routes.json",tmp/"hill.json")
    walk_routes(heights,world,tmp/"routes.json",json.loads((tmp/"routes.json").read_text())["stoops"],rails)
    orchard(read(tmp/"SM_Terrain.glb"),world,heights,tmp)
    rail_lane.garden(tmp/"trees.json")
    grove_steps.garden(tmp/"trees.json",read(tmp/"SM_Terrain.glb"))
    banks(read(tmp/"SM_Terrain.glb"),world,tmp/"trees.json",ridge=True,north=True)
    trees = tmp/"trees.json"
    garden = list(west_view.garden(read(tmp/"SM_Terrain.glb")))
    trees.write_text(json.dumps(json.loads(trees.read_text())+garden,separators=(',',':')))
    hillside.sea_bend(read(tmp/"SM_Terrain.glb"),world,trees)
    car_park.weed(trees)
    plaza.weed(trees)
    park_corner.weed(trees)
    step_corner.weed(trees)
    lane_shore.weed(trees)
    avenue_shops.weed(trees)
    avenue_corner.weed(trees)
    bath_path.plant(read(tmp/'SM_Terrain.glb'),world,tmp,hillside.scatter)
    rail_cut(read(tmp/"SM_Terrain.glb"),world,tmp/"trees.json")
    rail_side.shrubs(trees,world)
    sando.plants(trees)
    school_front.plants(trees)
    school_pass.plants(trees)
    grove.clear(tmp/'trees.json')
    gym_stairs.clear_buried(tmp/'trees.json')
    east_doors.garden(tmp/"trees.json",read)
    east_steps.garden(tmp/"trees.json",read)
    east_climb.garden(tmp/"trees.json",read)
    east_spur.garden(tmp/"trees.json",read)
    east_ridge.garden(tmp/"trees.json",read)
    north_loop.garden(tmp/"trees.json",read)
    four_steps.garden(tmp/"trees.json")
    shrine_rise.garden(trees)
    piano_lane.garden(trees,read(tmp/"SM_Terrain.glb"),world)
    bay_stairs.garden(trees,read(tmp/"SM_Terrain.glb"),world,hillside.scatter)
    upper_bend.garden(trees,read(tmp/"SM_Terrain.glb"),world,hillside.scatter)
    empty_house.verge(trees,read(tmp/"SM_Terrain.glb"),world,hillside.scatter)
    shrine.garden(tmp/"trees.json")
    hill_terrace.plants(trees)
    school_yard.plants(trees)
    upper_lane.plants(trees)
    gable_lane.plants(trees)
    gym_lane.plants(trees)
    shrine_yard.plants(trees,read(tmp/"SM_Terrain.glb"))
    shrine_lane.plants(trees)
    tea_lane.plants(trees)
    gate_lane.plants(trees)
    hill_end.plants(trees)
    # [구역 E01]
    # [구역 E02]
    # [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
    school_road.plants(trees)
    # [구역 E11]
    shrine_corner.plants(trees)
    corner_east.plants(trees)
    shrine_back.plants(trees)
    # [구역 E14]
    east_street.plants(trees)
    # [구역 E15]
    # [구역 E25]
    # [구역 E35]
    shrine_fork.plants(trees,read(tmp/"SM_Terrain.glb"))
    ridge_lane.plants(trees)
    stone_ridge.plants(trees)
    bamboo_turn.plants(trees,read(tmp/"SM_Terrain.glb"))
    empty_house.plants(trees)
    # [구역 E42]
    shrine_west.plants(trees)
    # [구역 끝]
    roof_lane.verge(tmp/"trees.json",read(tmp/"SM_Terrain.glb"))
    # 북쪽 비탈 세 채는 외관을 엔진에서 짓고 접지 그림자만 지도 윤곽에서 굽는다.
    shaded = dict(world,houses=[h for h in world['houses'] if h['id'] not in ('B2490','B2396','B2256',*shade_fork.HOMES)]+north_loop.home_sites())
    bank = list(west_view.ridge_bank(read(tmp/"SM_Terrain.glb"),hillside.scatter))
    bank.extend(port_fork.banks(read(tmp/"SM_Terrain.glb"),world,hillside.scatter))
    bank.extend(port_road.garden(read(tmp/"SM_Terrain.glb"),world,hillside.scatter))
    bank.extend(rail_lane.embankment(read(tmp/"SM_Terrain.glb"),world))
    bank.extend(hillside.tile_bank(read(tmp/"SM_Terrain.glb")))
    bank.extend(stone_ridge.clear(hillside.ridge_bank(read(tmp/"SM_Terrain.glb"),world)))
    bank.extend(ridge_lane.clear(shrine_fork.clear(hillside.school_pass_garden(read(tmp/"SM_Terrain.glb"),world))))
    bank.extend(hillside.school_west_garden(read(tmp/"SM_Terrain.glb")))
    bank.extend(roof_lane.lookout_garden(read(tmp/"SM_Terrain.glb"),world,hillside.scatter))
    bank.extend(port_steps.garden(read(tmp/"SM_Terrain.glb"),hillside.scatter))
    trees.write_text(json.dumps(port_link.clear(high_street.clear_plants(high_street.seat_plants(json.loads(trees.read_text())+bank)+high_street.bank_grass()),tmp/"world_v11.json"),separators=(",",":")))
    lookout_bend.garden(trees,tmp/'world_v11.json')
    market_fork.verge(trees)
    ridge_link.clear_verge(trees)
    trees.write_text(json.dumps(rail_walk.clear_plants(tmp/'world_v11.json',json.loads(trees.read_text())),separators=(',',':')))
    west_descent.garden(trees,read(tmp/"SM_Terrain.glb"),world,hillside.scatter)
    trees.write_text(json.dumps(shade_fork.clear(bank_fork.clear(vine_lane.clear(bamboo_turn.clear(json.loads(trees.read_text())),read(tmp/"SM_Terrain.glb")))),separators=(',',':')))
    ridge = vine_lane.grounds(read(tmp/"SM_Terrain.glb"),(58,96,250,292))
    trees.write_text(json.dumps(hotel_yard.plants(json.loads(trees.read_text()),ridge),separators=(',',':')))
    contact(shaded,tmp/"trees.json",tmp/"contact.bin",steps,read(tmp/"SM_Paths.glb"))
    west_garden(tmp/"trees.json")
    school_turn.after(tmp)
    tread(tmp/"walk.bin",tmp/"tread.bin")
    occluders.bake(tmp,tmp/"occluders.bin")
    import east_pagoda
    east_pagoda.bake(build_glb,tmp)
    extras = ("trail.bin","channel.bin","relief.bin","harbor.bin","west.bin","west_trees.json","shade.bin","window_view.bin","trees.json","walk.bin","tread.bin","occluders.bin","routes.json","hill.json","contact.bin","stoops.json","east_pagoda_walk.bin","east_pagoda_meta.json")
    for extra in extras:
        shutil.copyfile(tmp/extra,OUT/extra)
    for name in [*files,"Coast","EastPagoda"]:
        shutil.copyfile(tmp/f'{name}.glb',OUT/f'{name}.tmp')
        (OUT/f'{name}.tmp').replace(OUT/f'{name}.glb')
    return [*extras,*[f'{name}.glb' for name in [*files,"Coast","EastPagoda"]]]


def forest():
    """신사 뒤 숲(Grove.gd)의 그림과 모형"""
    shutil.rmtree(OUT/'forest',ignore_errors=True)
    grow = lambda part: subprocess.Popen([sys.executable,str(ROOT/f'tools/trees/{part}.py'),str(OUT/'forest')])
    # 줄기의 굴곡은 floor.py 가 그린 껍질을 읽는다
    if grow('floor').wait() or any([job.wait() for job in [grow('twigs'),grow('forest')]]):
        raise SystemExit('숲을 만들지 못함')
    return sorted(f'forest/{path.name}' for path in (OUT/'forest').iterdir())


def town():
    with TemporaryDirectory() as scratch:
        generate(Path(scratch))
        return bake(Path(scratch))


def renew(kind,make,again):
    want = shelf.key(kind)
    if not again and shelf.ready(kind,want):
        return
    shelf.stamp(kind).unlink(missing_ok=True)
    names = make()
    if shelf.key(kind)!=want:
        # 굽는 사이에 재료가 바뀌었으면 어느 쪽 결과인지 알 수 없다.
        print(f'[bake] 굽는 동안 {kind} 재료가 바뀜. 다시 구워야 함')
        return
    shelf.seal(kind,want,names)
    shelf.share(kind,want)


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--again',action='store_true',help='재료가 그대로여도 새로 굽는다')
    again = cli.parse_args().again
    shelf.watch()
    # 숲은 마을 자료를 읽지 않아 나란히 만든다.
    with ThreadPoolExecutor(1) as side:
        trees = side.submit(renew,'forest',forest,again)
        renew('town',town,again)
        trees.result()
    # 먼 나무 그림은 게임을 켜서 찍으므로 여기서는 받기만 한다. 없으면 가벼운 모형이 대신 선다.
    if not shelf.ready('cards',shelf.key('cards')):
        print('[bake] 먼 나무 그림이 없음. python3 tools/cards/cards.py 로 찍는다')
    shelf.pictures()
    shelf.meshes()
    shelf.borrow_light()
