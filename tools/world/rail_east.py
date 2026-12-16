"""철길 옆 큰길의 지도 경계. 차도와 선로의 표고는 서로 다르다."""
import numpy as np
from shapely.geometry import LineString

START = np.array([374.47,151.5])
END = np.array([400.74,163.55])
AXIS = (END-START)/np.linalg.norm(END-START)


def street(world):
    return next(np.array(r['pts']) for r in world['roads']
                if np.allclose(r['pts'][0][:2],START) and np.allclose(r['pts'][-1][:2],END))


def zone(world):
    return LineString(np.vstack([START-AXIS*.65,street(world)[:,:2]])).buffer(6.96,cap_style='flat')


def grade(x,y,h,coarse=False):
    # 격자가 성긴 원경은 대각선 삼각형의 세 꼭짓점까지 낮춘다.
    t = (x-START[0])*AXIS[0]+(y-START[1])*AXIS[1]
    d = (y-START[1])*AXIS[0]-(x-START[0])*AXIS[1]
    if coarse:
        use = (t>-16)&(t<136)&(d>-22)&(d<30)
        ceiling = np.interp(t,[-16,20,29,70,108,136],[4.,4.,4.4,6.55,7.14,9.])
    else:
        use = ((t>1)&(t<40)&(d>-7.42)&(d<9.7)) | ((x>=379.99)&(y>=149.99)&(d<24)&(d>-21))
        ceiling = np.interp(t,[1,14,28,40],[4.61,4.56,4.78,5.12])
    return np.where(use,np.minimum(h,ceiling),h)


def pavement(world):
    # 도로 폭 14.39 m. 동쪽 자료가 끝나는 지점부터는 원본 중심선의 다음 두 굽이까지 배경만 잇는다.
    route = street(world)[1:]
    p = np.vstack([route, [436.64,181.41,7.25],[471.95,197.94,8.12],[502.48,213.25,9.25]])
    tangent = np.gradient(p[:,:2],axis=0)
    # 토막 길이가 달라도 경계의 방향은 두 방향의 이등분선.
    unit = np.diff(p[:,:2],axis=0)
    unit /= np.linalg.norm(unit,axis=1,keepdims=True)
    tangent[1:-1] = unit[:-1]+unit[1:]
    normal = tangent[:,::-1]*[-1,1]/np.linalg.norm(tangent,axis=1,keepdims=True)
    d = np.array([-7.195,-4.46,-3.6,0.,3.6,4.46,7.195])
    xy = p[:,None,:2]+normal[:,None]*d[None,:,None]
    level = p[:,2]+.012
    # 첫 8 m는 교차로의 기존 아스팔트보다 1 cm 높여 깜빡임을 없앤다.
    v = np.stack((xy[:,:,0],np.broadcast_to(level[:,None],xy.shape[:2]),-xy[:,:,1]),axis=2)
    strips = [v]
    for i in [0,-1]:
        edge = v[:,i:i+1]
        wall = np.concatenate((edge,edge-[0,4.5,0]),axis=1)
        strips.append(wall if i==-1 else wall[:,::-1])
    pieces = []
    for band in strips:
        a,b,c,e = band[:-1,:-1],band[1:,:-1],band[1:,1:],band[:-1,1:]
        pieces.append(np.stack((a,b,c,a,c,e),axis=2).reshape(-1,3,3))
    triangles = np.concatenate(pieces)
    a,b,c = triangles.transpose(1,0,2)
    n = np.cross(b-a,c-a)
    n /= np.linalg.norm(n,axis=1,keepdims=True)
    xyz = triangles.reshape(-1,3).astype('f')
    uv = np.full((len(xyz),2),-512.,dtype='f')
    uv[:,0] = np.minimum(3.,7.195-abs((xyz[:,[0,2]]*[1,-1]-START)@np.array([-AXIS[1],AXIS[0]]))).clip(0)
    return ('R_roji',[.49,.47,.45],xyz,n.repeat(3,axis=0).astype('f'),uv,np.arange(len(xyz)).reshape(-1,3))
