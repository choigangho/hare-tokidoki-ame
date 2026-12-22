"""해안도로의 흰 5층 상가와 옆 틈(SeaTower.gd), 그 동쪽 주차장과 벽돌 건물(SeaLot.gd). N374·N378·N364."""
import numpy as np
import quay
from shapely import Polygon,contains_xy

WIDTH,DEPTH = 9.5,6.7
SPAN = np.array([1.,quay.BEND]); SPAN /= np.linalg.norm(SPAN)
OUT = np.array([-SPAN[1],SPAN[0]])
WEST = np.array([14.3,quay.back(14.3)])


def place(s,q):
    return quay.world_xy(*(WEST+s*SPAN+q*OUT))


FOOT = Polygon([place(*p) for p in [(0,0),(WIDTH,0),(WIDTH,-DEPTH),(0,-DEPTH)]])
ALLEY = Polygon([quay.world_xy(u,d) for u,d in [(12.45,-8.6),(14.35,-8.2),(15.0,-15.),(12.45,-15.)]])
# 주차장과 진입로, 벽돌 건물, 뒤쪽 함석집
LOT = Polygon([place(*p) for p in [(9.4,0),(20.6,0),(20.6,-8.6),(9.4,-8.6)]])
BLOCKS = [Polygon([place(*p) for p in ring]) for ring in [[(20.5,0),(28.3,0),(28.3,-11.5),(20.5,-11.5)],
                                                          [(13.7,-9.7),(18.9,-9.7),(18.9,-15.6),(13.7,-15.6)]]]
# 벽돌 건물과 동쪽 골목 사이의 포장한 모서리(N353). 보도에서 골목으로 바로 돌아 들어간다.
CORNER = Polygon([place(*p) for p in [(28.35,-.02),(29.2,-.02),(29.6,3.3),(32.6,3.3),(33.0,1.7),(33.1,-4.4),(28.35,-4.4)]])
PINE = (30.15,-2.5)
# 동쪽 골목 건너편 빈터(SeaLoft.gd). 주차 칸, 기둥 위 나무 집, 크림색 가게.
LOFT = Polygon([place(*p) for p in [(38.75,0),(38.75,-4.35),(55.7,-4.35),(55.7,0)]])
# 떠 있는 집 아래에서 걷는 칸과 주차 칸의 빈 자리(왼쪽, 오른쪽, 안쪽, 바깥쪽)
UNDER = [(43.2,46.35,-1.35,1.7),(46.45,50.0,-.45,1.7),(38.95,41.95,.45,1.7)]


def corner_height(s,q):
    """SeaLot.gd의 corner_top과 같은 식. 보도 끝과 골목 노면의 높이를 잇는다."""
    plane = 2.32+(2.19-.02*q-2.32)*np.clip((s-29.2)/3.6,0,1)
    rim = np.interp(s,[28.6,29.2,29.8,30.4,31.5,32.9],[2.32,2.29,2.22,2.14,2.16,2.19])
    h = plane+(rim-plane)*np.clip((q+1.6)/1.6,0,1)
    # 둥근 보도 끝을 감싸는 부분은 연석보다 낮게 둔다.
    return h+(np.interp(s,[30.2,31.6],[2.11,2.16])-h)*np.clip(q/.3,0,1)*(s<32.)


# 걷는 칸 둘(왼쪽, 오른쪽, 뒤 끝)과 세워 둔 차
YARDS = [(10.0,17.42,-8.0),(17.98,20.05,-8.0)]
VAN = (10.35,12.30,-7.70,-3.85)
# 기둥 층에서 걸을 수 있는 두 칸(왼쪽, 오른쪽, 안쪽 깊이)
PORCH = [(.6,3.15,-2.75),(3.15,8.2,-.70)]


def paving(z,mask,x0,y0,scale):
    left,low = 276,20
    iy,ix = np.indices((44*scale,76*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    delta = np.stack([x,y],axis=-1)-place(0,0)
    e,n = place(1,0)-place(0,0),place(0,1)-place(0,0)
    s,q = delta@e,delta@n
    solid = (s>-.35)&(s<WIDTH+.35)&(q>-DEPTH-.3)&(q<.35)
    porch = np.zeros_like(solid)
    for a,b,deep in PORCH:
        porch |= (s>a)&(s<b)&(q>deep)&(q<.40)
    lane = contains_xy(ALLEY,x,y)&(s<-.35)&(q>-4.3)
    z[iy[lane],ix[lane]] = quay.LEVEL+.01
    z[iy[porch],ix[porch]] = quay.LEVEL+.13
    mask[iy[lane|porch],ix[lane|porch]] = False
    lot = np.zeros_like(solid)
    for a,b,deep in YARDS:
        lot |= (s>a)&(s<b)&(q>deep)&(q<.05)
    lot |= (s>17.4)&(s<18.)&(q>-.05)&(q<.05)
    z[iy[lot],ix[lot]] = quay.LEVEL
    a,b,c,e = VAN
    lot &= ~((s>a)&(s<b)&(q>c)&(q<e))
    mask[iy[lot],ix[lot]] = False
    solid |= (s>=WIDTH+.35)&(s<20.6)&(q>-8.8)&(q<-.02)&~lot
    solid |= (s>=20.05)&(s<28.65)&(q>-11.9)&(q<.35)
    solid |= (s>13.4)&(s<19.2)&(q>-15.9)&(q<-9.4)
    corner = (s>28.8)&(s<33.1)&(q>-4.0)&(q<2.9)&~((s<30.75)&(q>-.06))
    z[iy[corner],ix[corner]] = corner_height(s[corner],q[corner])
    mask[iy[corner],ix[corner]] = False
    solid |= (s>28.3)&(s<32.75)&(q>-4.45)&(q<-3.95)
    solid |= np.hypot(s-PINE[0],q-PINE[1])<.62
    # 동쪽 골목 건너편. 집과 차가 있는 줄은 막고 처마 밑과 보도만 연다.
    line = np.select([s<38.5,s<55.95,s<61.2],[2.82,1.62,3.0],3.0)
    solid |= (s>34.4)&(s<62.6)&(q>-4.7)&(q<line)
    for a,b,deep,near in UNDER:
        under = (s>a)&(s<b)&(q>deep)&(q<near)
        z[iy[under],ix[under]] = quay.LEVEL+.02
        solid &= ~under
        mask[iy[under],ix[under]] = False
    open_ = (s>38.7)&(s<55.7)&(q>=1.62)&(q<4.2)
    mask[iy[open_],ix[open_]] = False
    shut = solid&~porch
    mask[iy[shut],ix[shut]] = True
