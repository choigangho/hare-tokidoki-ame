"""집 앞 빈 땅에만 낮은 잎과 여름꽃을 심는다. 보행 지도에서 접지와 여유 폭을 확인한다."""
import json, zlib
import numpy as np
from shapely.geometry import Polygon, LineString, box
from shapely.ops import unary_union
from shapely import contains_xy, prepare
from ground import X0,Y0,SCALE,VOID


def borders(world, plan, heights, trees):
    lanes = json.loads((plan/'lanes_l2.json').read_text())
    bans = [box(178,70,190,86)]
    for key in ('lane','road','rail','crossings'):
        for p in lanes[key]:
            bans.append(Polygon(p['ext'],p.get('holes',[])).buffer(.30))
    for h in world['houses']:
        bans.append(Polygon(h['poly']).buffer(.36))
        door = h.get('door') or {}
        if door.get('at'):
            bans.append(LineString([door['at'],door.get('lane_at') or door['at']]).buffer(1.08))
        if door.get('stair'):
            bans.append(Polygon(door['stair']['poly']).buffer(.4))
    blocked = unary_union(bans)
    prepare(blocked)
    plants = [p for p in json.loads(trees.read_text()) if p[0] not in ('sedge','bloom')]
    count = len(plants)
    pads = unary_union([Polygon(h["pad"]).buffer(.04) for h in world["houses"] if len(h.get("pad") or [])>=3])
    prepare(pads)
    pots = []
    beds = set()
    for h in world['houses']:
        rng = np.random.default_rng(zlib.crc32(h['id'].encode()))
        ring = Polygon(h['poly'])
        if ring.is_empty:
            continue
        corners = np.array(h['poly'])
        for a,b in zip(corners,corners[1:]):
            length = np.linalg.norm(b-a)
            if length<2.5:
                continue
            along = (b-a)/length
            side = along[::-1]*[1,-1]
            if not ring.exterior.is_ccw:
                side *= -1
            for midpoint in np.arange(rng.uniform(.8,2.0),length-.55,rng.uniform(2.8,5.4)):
                if rng.random()<.26:
                    continue
                big = rng.random()<.33
                for k in range(rng.integers(3,8)):
                    t = midpoint+rng.normal(0,.51)
                    if not .30<t<length-.30:
                        continue
                    x,y = a+along*t+side*rng.uniform(.49,.76)
                    if contains_xy(blocked,x,y):
                        continue
                    ix,iy = round((x-X0)*SCALE),round((y-Y0)*SCALE)
                    if ix<3 or iy<3 or ix+3>=heights.shape[1] or iy+3>=heights.shape[0]:
                        continue
                    z = int(heights[iy,ix])
                    if z==VOID or abs(z/100-h['z'])>.14:
                        continue
                    band = heights[iy-1:iy+2,ix-1:ix+2].astype(int)
                    if np.any(abs(band-z)>5):
                        continue
                    # 바깥쪽에 사람이 지날 폭이 없으면 키 큰 포기는 피한다.
                    dx,dy = np.rint(side*SCALE*.95).astype(int)
                    flower = big and k<2 and 0<=iy+dy<heights.shape[0] and 0<=ix+dx<heights.shape[1] and abs(int(heights[iy+dy,ix+dx])-z)<10
                    if flower:
                        if any((x-px)**2+(y-py)**2<.45**2 for px,py in pots):
                            continue
                        pots.append((x,y))
                    elif contains_xy(pads,x,y):
                        # 콘크리트 가장자리 너머에 실제 흙 지면이 있을 때만 옮긴다.
                        for step in range(1,9):
                            tx,ty = np.array([x,y])+side*step*.125
                            if contains_xy(pads,tx,ty):
                                continue
                            if contains_xy(blocked,tx,ty):
                                break
                            col,row = round((tx-X0)*SCALE),round((ty-Y0)*SCALE)
                            if not (1<=col<heights.shape[1]-1 and 1<=row<heights.shape[0]-1):
                                break
                            level = int(heights[row,col])
                            if abs(level-z)<14 and np.all(abs(heights[row-1:row+2,col-1:col+2].astype(int)-level)<6):
                                x,y,z = tx,ty,level
                            break
                        if contains_xy(pads,x,y):
                            continue
                    loc = (round(x*4),round(y*4))
                    if loc in beds:
                        continue
                    beds.add(loc)
                    plants.append(['bloom' if flower else 'sedge',round(x,3),round(z/100-.026,3),round(-y,3),
                                   round(rng.uniform(.68,1.14),3),round(rng.uniform(-3.14,3.14),3)])
    print('[town12] 집 앞 식물',len(plants)-count,'포기, 꽃',sum(p[0]=='bloom' for p in plants))
    trees.write_text(json.dumps(plants,separators=(',',':')))
