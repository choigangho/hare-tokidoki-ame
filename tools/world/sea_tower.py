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
# 걷는 칸 둘(왼쪽, 오른쪽, 뒤 끝)과 세워 둔 차
YARDS = [(10.0,17.42,-8.0),(17.98,20.05,-8.0)]
VAN = (10.35,12.30,-7.70,-3.85)
# 기둥 층에서 걸을 수 있는 두 칸(왼쪽, 오른쪽, 안쪽 깊이)
PORCH = [(.6,3.15,-2.75),(3.15,8.2,-.70)]


def paving(z,mask,x0,y0,scale):
    left,low = 276,20
    iy,ix = np.indices((36*scale,44*scale))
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
    shut = solid&~porch
    mask[iy[shut],ix[shut]] = True
