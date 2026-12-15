"""육교 서쪽 쉼터의 흙길과 도로 접합부."""
import json
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
from shapely import box,Point,LineString,union_all


def approach(p,wall=False):
    # 육교 난간 끝부터 수도대 입구까지. 차도 동쪽 가장자리의 단면을 따라
    # 잔디 끝을 포장과 잇고 80 cm 안쪽에서 원래 높이로 돌아간다.
    x,h,z = p.T
    near = (x>241)&(x<252)&(z< -114)&(z> -128)&(h>9.5)&(h<11.1)
    if not near.any():
        return p
    dx,dn = x[near]-249.33,-z[near]-112.91
    station = (-dx*.61+dn*.81)/(.61**2+.81**2)
    offset = (dx*.81+dn*.61)/np.hypot(.61,.81)
    edge = np.interp(station,[4,9,13,14,14.4],[2.578,2.628,2.658,2.77,3.02])
    road = np.interp(station,np.arange(3,16),
                     [9.68,9.73,9.79,9.89,9.98,10.08,10.19,10.30,10.42,10.52,10.62,10.71,10.79])
    weight = np.clip(1-(offset-edge-.035)/.8,0,1)
    weight *= np.clip(np.minimum(station-2.5,15.1-station),0,1)
    hit = (offset>edge-.075)&(abs(h[near]-road)<.14)
    result = p.copy()
    # 잔디를 받치는 짧은 돌 옆면도 함께 낮춘다. 아래쪽 꼭짓점이 위로 뒤집히지 않게 한다.
    target = road-.006
    if wall:
        target += np.minimum(h[near]-road,.0)+np.maximum(h[near]-road,.0)*.08
    result[near,1] += np.where(hit,(target-h[near])*weight,0)
    return result


def entry(p):
    p = approach(p)
    # 아스팔트 끝에 닿는 흙을 1 cm 낮게 붙이고 벤치 쪽으로 완만히 내린다.
    x,h,z = p.T
    use = (x>241.9)&(x<243.84)&(z<-127.22)&(z>-131.6)
    if not use.any():
        return p
    x,y = x[use],-z[use]
    offset = np.interp(y,[127.22,127.72,128.03,129,130.19,131.06,131.6],
                       [242.58,242.42,242.37,242.57,242.78,242.67,242.48])
    road = np.interp(y,[127.22,127.72,128.03,129,130.19,131.06,131.6],
                     [10.85,11.074,11.081,11.115,11.20,11.271,11.31])
    weight = np.clip((243.84-x)/(243.84-offset),0,1)*np.clip((131.6-y)/1.6,0,1)
    result = p.copy()
    result[use,1] += np.maximum(road-h[use]-.01,0)*weight
    return result


def wear(field,SCALE,ORIGIN):
    # 육교 옆 녹나무 쉼터. 벤치 앞에서 갈라져 수도와 기존 숲길에 닿는다.
    patch = field[184:264,490:560]
    y,x = np.indices(patch.shape)
    xy = np.column_stack([x.ravel()+490,y.ravel()+184])/SCALE+ORIGIN
    for line,width in [
        ([(241.8,128.6),(243.5,129.15),(244.68,130.65),(245.78,130.81),
          (246.26,129.30),(246.32,127.35),(247.15,125.93)],.63),
        ([(243.64,129.2),(244.35,128.14),(244.69,127.04),(245.66,126.28)],.44),
        ([(243.97,131.03),(245.77,130.75)],.73),
        ([(247.50,129.03),(247.76,128.15)],.91)]:
        lane = LineString(line)
        curve = np.array([lane.interpolate(d).coords[0] for d in np.arange(0,lane.length,.0625)])
        d,idx = cKDTree(gaussian_filter1d(curve,5.,axis=0,mode='nearest')).query(xy)
        wear = np.clip((width+.11+.057*np.sin(idx*.3)-d)/.61,0,1)
        np.maximum(patch,.85*wear.reshape(patch.shape),out=patch)



def clear(path):
    plants = json.loads(path.read_text())
    # 쉼터가 놓인 자리와 벤치 발밑의 기존 풀만 걷어낸다.
    park = union_all([box(243.51,130.34,246.25,132.39),
                      Point(244.06,126.66).buffer(.89),Point(247.65,128.65).buffer(1.08),
                      LineString([(241.8,128.6),(243.5,129.15),(244.68,130.65),
                                  (245.78,130.81),(246.32,127.35),(247.15,125.93)]).buffer(.43)])
    plants = [a for a in plants if not (a[0] in ('sedge','ajisai') and 241<a[1]<249
              and 125<-a[3]<133 and park.contains(Point(a[1],-a[3])))]
    path.write_text(json.dumps(plants,separators=(',',':')))
