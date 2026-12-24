"""참배길 찻집 아래 골목의 굽이(GableLane.gd). N105·N109·N118·N113.
사진 두 장을 함께 풀어 보니 골목은 분홍 박공집에서 5 m쯤 떨어져 있고 그 사이에 헛간과 흰 콘크리트 비탈이 있다.
옛 골목을 동쪽으로 옮기고 박공집 앞을 옛 집터 높이까지 파낸다. 좌표는 동·북, 자리와 높이는 GableLane.gd와 같다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,unary_union

# 골목 동쪽 블록담의 앞면. 찻집 쪽 담 끝에서 굽이까지
EAST = [(315.08,184.75),(315.85,183.55),(316.9,182.1),(318.0,180.6),(318.95,178.95),(319.6,177.2),(320.2,175.2),(320.75,173.4),(321.15,172.35),(321.6,171.75),(322.2,171.5),(322.85,171.6),(323.4,171.85)]
# 골목 서쪽 턱. 찻집 문 앞에서 볼록거울까지
WEST = [(313.62,179.55),(315.6,178.95),(317.0,178.55),(317.35,177.7),(317.85,176.1),(318.35,174.5),(318.8,173.0),(319.15,171.75),(319.2,170.95)]
# 가운데를 따라 잰 북쪽 좌표와 높이
NORTH = [170.6,171.75,172.8,174.24,175.67,177.09,178.52,179.94,181.4,182.86,184.32,185.3]
LEVEL = [16.36,16.42,16.54,16.81,17.12,17.49,17.91,18.19,18.36,18.54,18.72,18.82]
# 박공벽 앞의 파낸 자리와 흰 비탈
WALL = np.array([317.72,167.85]); ALONG = np.array([-.4472,.8944]); OUT = np.array([.8944,.4472])


def spot(s,d):
    return tuple(WALL+s*ALONG+d*OUT)


PIT = Polygon([spot(2.05,-.12),spot(2.05,2.72),*WEST[::-1][1:-1],(313.62,179.0),(313.4,178.3),(309.6,178.15),(309.9,175.35),(312.2,175.45),spot(8.27,-.12)])
LANE = Polygon([*EAST[:-2],(320.4,171.2),(319.2,170.95),*WEST[::-1][1:],(313.45,180.0),(312.75,183.9)])
BACK = LineString(EAST).buffer(.30,cap_style='flat')
# 굽이에서 대문까지 이어지는 석축. 그 앞으로 나온 옛 석축과 풀 턱을 걷는다(LaneEnd.gd WALL_WEST와 같다).
DOWNHILL = LineString([*EAST[-4:],(326.0,172.95),(328.0,174.05),(330.0,175.1),(332.0,176.15),(334.0,177.15),(335.6,177.95)])
VERGE = Polygon([*DOWNHILL.coords,*[(x+.30,y-.62) for x,y in list(DOWNHILL.coords)[::-1]]]).buffer(0).union(DOWNHILL.buffer(.22,cap_style='flat'))
# 굽이 앞에 남던 옛 막돌 담의 끝
CORNER = Polygon([(320.3,170.9),(320.7,172.0),(321.55,171.85),(322.3,171.55),(322.2,170.95)])
DOWN = [322.,326.,330.,334.,338.],[16.32,16.05,15.55,15.15,14.87]
HOLE = unary_union([PIT,LANE,BACK,VERGE,CORNER])


def paving(z,mask,x0,y0,scale):
    left,low = 308,169
    iy,ix = np.indices((18*scale,29*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(unary_union([PIT,BACK]).buffer(.02),x,y)
    mask[iy[shut],ix[shut]] = True
    lane = contains_xy(LANE.buffer(.03),x,y)
    z[iy[lane],ix[lane]] = np.interp(y[lane],NORTH,LEVEL); mask[iy[lane],ix[lane]] = False
    # 굽이 아래 석축 앞은 옛 둔덕 대신 골목 높이로 잇는다.
    strip = contains_xy(VERGE.union(CORNER).difference(LANE).buffer(.05),x,y)
    z[iy[strip],ix[strip]] = np.where(x[strip]<322.,np.interp(y[strip],NORTH,LEVEL),np.interp(x[strip],*DOWN)); mask[iy[strip],ix[strip]] = False
    edge = contains_xy(DOWNHILL.buffer(.16,cap_style='flat'),x,y)
    mask[iy[edge],ix[edge]] = True
    # 담과 난간 옆은 몸이 들어가지 않게 조금 띄운다.
    for line,r in [(EAST,.16),(WEST[2:],.14)]:
        edge = contains_xy(LineString(line).buffer(r,cap_style='flat'),x,y)
        mask[iy[edge],ix[edge]] = True


def plants(path):
    """파낸 자리와 새 골목 위의 풀과 나무를 걷고, 담 너머에 사진의 귤나무를 심는다."""
    rows = json.loads(path.read_text())
    zone = HOLE.buffer(.45)
    # 굽이 위의 잎 큰 덤불은 걷는다. 울타리는 GableGoods.gd가 잔잎으로 세운다.
    corner = Polygon([(319.5,171.),(323.9,171.),(325.6,174.2),(323.6,175.),(319.5,175.)])
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3]) and not (r[0]=='shrub' and contains_xy(corner,r[1],-r[3]))]
    keep.append(['lemon',322.95,18.0,-173.75,1.05,.6])
    print('[town12] 박공집 옆 골목 자리의 나무와 풀',len(rows)-len(keep)+1,'포기 제거')
    path.write_text(json.dumps(keep,separators=(',',':')))
