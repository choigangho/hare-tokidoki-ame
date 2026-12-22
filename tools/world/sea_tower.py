"""해안도로의 흰 5층 상가(N374·N378·N364)와 생선 가게 사이 좁은 틈. 모습은 SeaTower.gd가 그린다."""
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
# 기둥 층에서 걸을 수 있는 두 칸(왼쪽, 오른쪽, 안쪽 깊이)
PORCH = [(.6,3.15,-2.75),(3.15,8.2,-.70)]


def paving(z,mask,x0,y0,scale):
    left,low = 278,20
    iy,ix = np.indices((26*scale,26*scale))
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
    shut = solid&~porch
    mask[iy[shut],ix[shut]] = True
