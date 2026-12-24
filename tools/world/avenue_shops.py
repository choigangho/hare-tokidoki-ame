"""큰길 남쪽 가게 셋(AvenueShops.gd) 자리의 옛 집과, 맞은편 비탈의 큰 나무를 뺀다.
N199·N207·N215·N220 사진에서 선로 북쪽은 흰 담과 덤불뿐이다."""
import json
import numpy as np
from shapely import Polygon,contains_xy
from shapely.ops import unary_union

HOUSES = ('B2494','B2518','B2519')
OLD = [Polygon(p) for p in (
    [(297.91,101.25),(295.09,99.87),(294.21,101.71),(293.6,101.33),(292.46,103.78),(295.77,105.4)],
    [(306.,106.),(301.95,104.12),(300.06,108.03),(304.11,109.91)],
    [(310.82,105.19),(307.51,103.68),(304.48,110.4),(307.79,111.91)])]
# 뒤에 맞붙은 상점가 쪽 집. 이 집들의 벽은 남긴다.
KEEP = unary_union([Polygon(p) for p in (
    [(301.917,91.746),(298.357,90.236),(294.6,99.5),(298.16,100.89)],
    [(310.05,95.98),(306.49,94.59),(302.69,104.12),(306.25,105.51)],
    [(319.02,99.38),(311.04,96.11),(308.,103.32),(311.81,104.95),(310.67,107.64),(314.72,109.4)],
    [(293.23,100.59),(293.72,100.84),(294.73,98.52),(287.99,95.14),(286.09,99.78),(291.97,103.4)])])
ZONE = [p.buffer(1.7) for p in OLD]
# 흰 담과 그 뒤 채움(AvenueShops.gd white_bank)
WALL = Polygon([(258.6,117.2),(264,119.9),(270,122.8),(276,125.9),(279.8,128.3),(278.5,130.8),(274.7,128.4),(268.7,125.3),(262.7,122.4),(257.3,119.7)]).buffer(.45)
AWNING = Polygon([(285.89,99.54),(292.27,103.47),(291.17,105.25),(284.79,101.32)])
BANK = Polygon([(258,119),(300,122),(300,146),(258,146)])


def clear(name,pos,tri):
    # 창·계량기 정리가 끝난 뒤 묶기 직전에 부른다.
    if not len(tri) or not name.startswith('H_'):
        return tri
    q = pos[tri]; x,y = q[...,0],-q[...,2]
    gone = np.zeros(len(tri),bool)
    for zone in ZONE:
        gone |= contains_xy(zone,x,y).all(1)
    gone &= (q[...,1]<13).all(1)
    # 이웃집 벽에 붙은 창틀·홈통·계량기는 벽에서 40 cm까지 나와 있다.
    wall = any(k in name for k in ('wall','roof','soffit','found'))
    gone &= ~contains_xy(KEEP.buffer(.12 if wall else .4),x,y).all(1)
    if name=='H_plant':
        # 창가 화분 상자는 삼각형 열 개가 한 벌이다(entries.leaves). 반쪽만 빼지 않는다.
        width = np.linalg.norm(q[:,1]-q[:,0],axis=1)
        for i in np.flatnonzero((abs(width-.24)<.001)&(abs(q[:,2,1]-q[:,0,1]-.15)<.001)&(abs(q[:,1,1]-q[:,0,1])<.001)):
            gone[i:i+10] = gone[i:i+10].all()
    return tri[~gone]


def trim(groups):
    """흰 3층집(B2493)은 앞으로 63 cm 덮어 세웠다. 그 밖으로 나온 옛 차양과 간판을 뺀다."""
    cut = 0
    for key,rows in groups.items():
        if not 230<=key[0]*48+24<=340 or not -170<=key[1]*48+24<=-50:
            continue
        for i,row in enumerate(rows):
            verts,index = row[:2]
            q = np.asarray(verts)[np.asarray(index).reshape(-1,3)][...,:3]
            gone = contains_xy(AWNING,q[...,0],-q[...,2]).all(1)&(q[...,1]>5.9).all(1)&(q[...,1]<11.2).all(1)
            # 옆으로 길게 나간 2층 처마의 홈통과 받침
            gone |= contains_xy(AWNING.buffer(1.3),q[...,0],-q[...,2]).all(1)&(q[...,1]>9.2).all(1)&(q[...,1]<10.5).all(1)
            if gone.any():
                cut += gone.sum(); rows[i] = (verts,np.asarray(index).reshape(-1,3)[~gone].ravel(),*row[2:])
    print('[town12] 흰 3층집 앞 옛 차양 삼각형',cut,'개 제거')


def weed(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(199)
    # 육교 옆 블록 담 앞은 2025년 사진(N230)에 나무가 없다.
    old = lambda r: r[0] in ('kusu','kaki','sakura') and (contains_xy(BANK,r[1],-r[3]) or 251.5<r[1]<264 and 111<-r[3]<120.5)
    # 아치 앞 덤불도 낮춘 흙 위에 뜨지 않게 뺀다.
    bay = lambda r: r[0]=='shrub' and 252<r[1]<265 and 112<-r[3]<121
    keep = [r for r in rows if not old(r) and not bay(r)]
    print('[town12] 큰길 맞은편 비탈의 큰 나무',len(rows)-len(keep),'그루 제거')
    # 흰 담 아래와 그 동쪽 비탈에 덤불을 모은다. 높이는 풀포기 자리에서 얻는다.
    near = [r for r in keep if r[0]=='sedge' and contains_xy(BANK,r[1],-r[3]) and 4.9<r[2]<9.4 and not contains_xy(WALL,r[1],-r[3])]
    bush = 0
    for i in rng.permutation(len(near)):
        _,x,y,z,_,_ = near[i]
        east = x>279
        if (not east and y>7.4) or rng.random()>(.75 if east or y>6.4 else .3):
            continue
        keep.append(['shrub',x,y,z,round(rng.uniform(.7,1.35),3),round(rng.uniform(-3,3),3)]); bush += 1
        if bush==70: break
    print('[town12] 큰길 맞은편 덤불',bush,'포기')
    path.write_text(json.dumps(keep,separators=(',',':')))
