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
    p = return_lane(world)
    roads.append(LineString(p[:,:2]).buffer(1.29,cap_style='flat'))
    roads.append(LineString([(374.1,115.65),(387.66,120.81)]).buffer(3.91,cap_style='flat'))
    roads.append(LineString([(361.83,145.48),(374.47,151.5)]).buffer(2.4))
    return union_all(roads)


def return_lane(world):
    return next(np.array(r['pts']) for r in world['roads']
                if np.allclose(r['pts'][0][:2],[386.25,120.93])
                and np.allclose(r['pts'][-1][:2],[374.47,151.5]))


def paving(world):
    """범포점 동쪽에서 철길 쪽으로 꺾어 오르는 포장. 같은 메시를 보행면에도 쓴다."""
    from thresholds import slab
    start = np.array([374.1,115.65])
    u = np.array([41.77,15.89])
    u /= np.linalg.norm(u)
    v = u[::-1]*[1,-1]

    def section(a,b,h0,h1):
        part = slab(np.zeros(3),np.array([0.,0.,1.]),0,np.linalg.norm(a[1]-a[0]),
                    0,np.linalg.norm((b-a).mean(0)),0,.64)
        xyz,n = part[2:4]
        s,t = xyz[:,0:1]/xyz[:,0].max(),xyz[:,2:3]/xyz[:,2].max()
        xy = (1-t)*(a[0]+s*(a[1]-a[0]))+t*(b[0]+s*(b[1]-b[0]))
        xyz[:,[0,2]] = xy*[1,-1]
        xyz[:,1] += (h0+(h1-h0)*t).ravel()
        p,q,r = xyz.reshape(-1,3,3).transpose(1,0,2)
        normals = np.cross(q-p,r-p)
        n[:] = np.repeat(normals/np.linalg.norm(normals,axis=1,keepdims=True),3,axis=0)
        return ('R_roji',[.51,.49,.45],*part[2:])

    # 기존 아스팔트에 물리는 시작부와 북쪽 골목에 맞닿는 교차로.
    for x,y,h,k in [(3.8,8.,3.69,3.835),(8.,11.92,3.835,3.965),(11.92,14.85,3.965,3.965)]:
        edge = start+np.outer([4.37,-4.32],v)
        yield section(edge+x*u,edge+y*u,h,k)
    p = return_lane(world)
    axes = np.gradient(p[:,:2],axis=0)
    across = axes[:,::-1]*[1,-1]/np.linalg.norm(axes,axis=1,keepdims=True)
    a = start+np.outer([11.92,14.85],u)-4.32*v
    height = 3.965
    for i in range(5,26):
        b = p[i,:2]+np.outer([-1.41,1.41],across[i])
        h = p[i,2]+.21*min(1.,(25-i)/3.)+.012
        yield section(a[::-1],b[::-1],height,h)
        a,height = b,h
