"""체육관에서 육교까지 내려가는 배수로와 밭 쪽 길 가장자리."""
import numpy as np
from shapely import Polygon, STRtree, polygons


def asphalt(source):
    p,n,t = next((p,n,t) for k,_,p,n,_,t in source if k=='R_asphalt')
    tri = p[t[n[t[:,0],1]>.55]]
    x,_,z = tri.mean(1).T
    return tri[(x>236)&(x<256)&(z< -108)&(z> -154)].astype(float)


def covers(source):
    # 원래 수로의 굽이를 따르되 차도 밖으로 나간 곳만 안으로 물린다.
    # 각 판을 아스팔트 삼각형으로 잘라 경사와 횡단 기울기가 바뀌어도 판이 뜨지 않는다.
    line = np.array([[242.48,150.05],[242.25,149],[242.25,137.6],[241.49,133.4],
                     [241.49,126.7],[242.18,123.25],[243.25,120.55],[249.8,113.61]])
    return project(asphalt(source),line)


def project(tri,line,half=.205,material="Drain",rgb=(.5,.5,.5)):
    axis = np.diff(line,axis=0)
    length = np.linalg.norm(axis,axis=1)
    station = np.r_[0,length.cumsum()]
    normal = axis[:,::-1]*[-1,1]/length[:,None]
    miter = (normal[1:]+normal[:-1])/(1+(normal[1:]*normal[:-1]).sum(1))[:,None]
    side = np.vstack([normal[0],miter,normal[-1]])*half
    faces = polygons(tri[:,:,[0,2]]*[1,-1])
    tree = STRtree(faces)
    points, uv, normals, ids = [], [], [], []
    for i in range(len(length)):
        a,b = line[i:i+2]
        u,v = side[i:i+2]
        strip = Polygon([a-u,b-v,b+v,a+u])
        area = 0.
        for j in tree.query(strip):
            cut = strip.intersection(faces[j])
            if cut.area<1e-8:
                continue
            area += cut.area
            xy = np.asarray(cut.exterior.coords)[:-1]
            if not cut.exterior.is_ccw:
                xy = xy[::-1]
            first = len(points)
            p,q,r = tri[j]
            n = np.cross(q-p,r-p)
            n /= np.linalg.norm(n)
            height = p[1]+.009-((xy*[1,-1]-p[::2])@n[::2])/n[1]
            points.extend(np.column_stack([xy[:,0],height,-xy[:,1]]))
            normals.extend([n]*len(xy))
            lateral = (xy-a)@normal[i]
            start = (xy-a-lateral[:,None]*u/half)@axis[i]
            end = (b-xy+lateral[:,None]*v/half)@axis[i]
            uv.extend(np.column_stack([lateral,station[i]+length[i]*start/(start+end)]))
            ids.extend([first,k,k+1] for k in range(first+1,len(points)-1))
        if abs(strip.area-area)>.003:
            raise ValueError(f'{material} {i}구간 도로 밖 면적 {strip.area-area:.3f} m²')
    return material,rgb,np.array(points,'f'),np.array(normals,'f'),np.array(uv,'f'),np.array(ids)


def fences(source):
    # 동쪽 끝 차도 삼각형의 단면에서 같은 거리를 물린다. 흙길로 나가는 두 갈래는 비운다.
    q = asphalt(source)
    for top,bottom,count in [(139.4,132.6,6),(118.05,114.4,4)]:
        rail = []
        for y in np.linspace(top,bottom,count+1):
            a = q[(q[:,:,2].min(1)<-y)&(q[:,:,2].max(1)>=-y)]
            b = np.roll(a,1,axis=1)
            take = (a[:,:,2]<-y)&(b[:,:,2]>=-y)
            a,b = a[take],b[take]
            section = a+(b-a)*((-y-a[:,2])/(b-a)[:,2])[:,None]
            x,h,_ = section[section[:,0].argmax()]
            rail.append([x-.157,y,h])
        yield dict(lane='gym_bank',lips=[],rails=[np.round(rail,4).tolist()])


def ridge_covers(tri,world):
    road = next(r for r in world['roads'] if r['pts'][-1][:2]==[79.81,255.67])
    line = np.array(road['pts'][-26:])[:,:2]
    axis = np.gradient(line,axis=0)
    normal = axis[:,::-1]*[-1,1]/np.linalg.norm(axis,axis=1)[:,None]
    return project(tri[tri[:,0,1]>99].astype(float),line+normal*(road['w']/2-.39))


def asphalt_uv(tri,pos):
    # 포장면을 한 번만 지나는 변까지의 거리. 교차로 한복판에는 갓길 자국을 남기지 않는다.
    from shapely import linestrings, points
    xy = tri[:,:,[0,2]].round(3)
    pts,ids = np.unique(xy.reshape(-1,2),axis=0,return_inverse=True)
    ids = ids.reshape(-1,3)
    edges = np.stack([ids,np.roll(ids,1,axis=1)],axis=2).reshape(-1,2)
    edges,count = np.unique(np.sort(edges,axis=1),axis=0,return_counts=True)
    border = STRtree(linestrings(pts[edges[(count==1)&(edges[:,0]!=edges[:,1])]]))
    # 일반 포장과 같은 묶음에서 UV.y 표식으로 재질을 고른다.
    uv = np.full((len(pos),2),-512.,dtype='f')
    uv[:,0] = 3.
    pair,d = border.query_nearest(points(pos[:,[0,2]]),max_distance=3.,return_distance=True,all_matches=False)
    uv[pair[0],0] = d
    return uv


def school_covers(tri):
    # 학교 서쪽의 창고 앞에서 북쪽 굽이까지. 두 계단의 발치와 전봇대 기초를 돌아간다.
    line=np.array([[177.21,153.2],[177.2,155],[177.06,157.3],[176.58,163.7],
                   [176.04,172.3],[175.84,175.75],[175.48,179.12],[175.54,182.01],
                   [175.54,183.17],[174.72,184.05],[174.72,186.56],[174.91,188.1],[175.18,190.02],
                   [175.23,191.95],[175.84,197.4],[176.94,200.12],[179.45,202.05],[180.13,202.78],
                   [180.79,204.12],[186.84,210.07],[196.79,220.06]])
    x,_,z = tri.mean(1).T
    return project(tri[(x>168)&(x<204)&(z<-149)&(z>-225)].astype(float),line)
