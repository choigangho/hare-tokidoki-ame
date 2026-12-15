"""역 동쪽 감귤 가게를 돌아 항구 윗길로 이어지는 공공 통로."""
import numpy as np
from shapely import LineString, Polygon, union_all


def zone(world):
    # 기존 보행 경계 바깥은 도로 윤곽만 열고 가게 옆 하역장과 주택 뒤뜰은 남긴다.
    segments = [
        ((310.77,121.76),(361.83,145.48),7.13),
        ((361.83,145.48),(374.47,151.5),7.06),
        ((361.83,145.48),(374.1,115.65),1.46),
        ((374.1,115.65),(332.33,99.76),4.22)]
    roads = []
    for start,end,half in segments:
        points = next(np.array(a['pts'])[:,:2] for a in world['roads']
                      if np.allclose(a['pts'][0][:2],start) and np.allclose(a['pts'][-1][:2],end))
        roads.append(LineString(points).buffer(half,cap_style='flat'))
    roads.append(LineString([(374.1,115.65),(375.44,116.16)]).buffer(4.22,cap_style='flat'))
    # 돌담 사이로 드나드는 녹나무 쉼터. 보도에서 바로 들어온다.
    center = np.array([371.1,139.1])
    along = np.array([-3.44,-1.75])
    along /= np.linalg.norm(along)
    face = np.array([along[1],-along[0]])
    roads.append(Polygon([center+u*along+d*face for u,d in
                          [(-3.67,1.03),(-3.67,4.05),(3.67,4.05),(3.67,1.03)]]))
    return union_all(roads)
