"""체육관에서 육교까지 내려가는 배수로와 밭 쪽 길 가장자리."""
import numpy as np
from shapely import Polygon, STRtree, polygons


def asphalt(source):
    p,n,t = next((p,n,t) for k,_,p,n,_,t in source if k=='R_asphalt')
    tri = p[t[n[t[:,0],1]>.55]]
    x,_,z = tri.mean(1).T
    return tri[(x>236)&(x<256)&(z< -108)&(z> -154)].astype(float)


def covers(source):
    # 체육관 아래 굽이부터는 쉼터 쪽 포장 가장자리를 따라 돌 포장 광장(plaza.py) 앞까지 잇는다.
    # 각 판을 아스팔트 삼각형으로 잘라 경사와 횡단 기울기가 바뀌어도 판이 뜨지 않는다.
    line = np.array([[242.48,150.05],[242.25,149],[242.25,137.6],[241.49,133.4],
                     [241.49,127.3]])
    part = project(asphalt(source),line)
    # 마지막 한 장이 온전한 쇠살 덮개가 되도록 7장 단위 무늬의 시작 위치를 옮긴다.
    uv = part[4]
    uv[:,1] += 2.5-uv[:,1].max()%3.5
    return part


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
    # 동쪽 끝 차도 삼각형의 단면에서 같은 거리를 물린다. 흙길로 나가는 갈래는 비운다. 육교 옆은 광장이다.
    q = asphalt(source)
    for top,bottom,count in [(139.4,132.6,6)]:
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
    # 호텔 앞마당(hotel_yard.py)에서는 도랑 덮개가 없다. 막아 둔 찻길 쪽만 남긴다.
    line = np.array(road['pts'][-26:-18])[:,:2]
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


def school_covers(tri,world):
    # 학교 서쪽의 창고 앞에서 북쪽 굽이까지. 두 계단의 발치와 전봇대 기초를 돌아간다.
    # 서쪽 교정 입구 반대편으로 돌아 내려간다.
    line=np.array([[196,151.25],[187,151.15],[185.03,151.11],[184.19,150.97],
                   [183.21,150.71],[179.14,149.2],[178.48,148.84],[178,148.82],
                   [177.45,149.05],[176.98,149.64],[176.84,150.15],[176.96,150.72],
                   [177.21,153.2],[177.2,155],[177.06,157.3],[176.58,163.7],
                   [176.04,172.3],[175.84,175.75],[175.48,179.12],[175.415,182.01],
                   # N098 첫 단 끝 x=175.19에서 덮개 안쪽까지 2cm를 남긴다.
                   [175.415,183.26],[174.605,184.04],[174.72,186.56],[174.91,188.1],[175.18,190.02],
                   [175.23,191.95],[175.84,197.4],[176.94,200.12],[179.45,202.05],[180.13,202.78],
                   [180.79,204.12],[186.84,210.07],[196.79,220.06]])
    # 전봇대 이후부터는 도로의 안쪽으로 붙여 큰 나무 앞까지 잇는다.
    pts = school_axis(world)[46:68,:2]
    side = np.gradient(pts,axis=0)[:,::-1]*[-1,1]
    line = np.vstack((line,pts+side*.93/np.linalg.norm(side,axis=1,keepdims=True)))
    x,_,z = tri.mean(1).T
    return project(tri[(x>168)&(x<221)&(z<-147)&(z>-238)].astype(float),line)


def school_axis(world):
    road = next(r for r in world['roads'] if r['pts'][0][:2]==[175.37,182.99] and len(r['pts'])>60)
    return np.array(road['pts'])


def school_edge(world):
    # 북쪽 모퉁이에서 강판을 끝내고 내리막으로 도는 길을 비워 둔다.
    p = school_axis(world)
    dx = np.gradient(p[:,:2],axis=0)
    side = dx[:,::-1]*[1,-1]/np.linalg.norm(dx,axis=1,keepdims=True)
    p[:,:2] += side*1.185
    return p[17:69:2][:,[0,2,1]].round(4).tolist()


# LN113과 LN125가 큰 나무 아래 LN032와 만나는 곳. 동쪽 샛길에서 들어오는 한 단도 남긴다.
LOW = [(233.62+i*.265,26.68+i*.17) for i in range(5)]
TURN = [(217.76-i*.30,27.53+i*.17) for i in range(4)]


def bend(slab):
    def block(a,b,c,d,z):
        return slab([0,0,0],[0,0,1],a,b,-d,-c,z,z-25.68)
    for y,z in LOW[:-1]:
        yield block(217.76,219.13,y,y+.29,z)
    yield block(217.76,219.13,LOW[-1][0],236.18,LOW[-1][1])
    yield block(219.12,219.48,234.67,236.17,27.18)
    yield block(219.47,219.77,234.67,236.16,27.04)
    for x,z in TURN[:-1]:
        yield block(x-.33,x,234.67,236.11,z)
    yield block(215.31,TURN[-1][0],234.21,236.08,TURN[-1][1])
    # 옹벽의 틈과 대각선으로 놓인 옛 첫 단의 밑면을 가린다.
    yield block(215.31,217.82,234.21,236.53,27.23)
    # 사선으로 돌출된 LN032 첫 디딤판 뒤를 받쳐 정면에서 기초 아래가 비지 않게 한다.
    yield block(216.77,217.40,236.03,237.13,27.92)
    yield block(217.34,218.33,236.26,237.14,27.95)
    yield block(217.68,218.78,236.15,237.19,27.35)
    yield block(218.71,219.61,236.07,236.88,27.16)
    yield block(219.05,219.94,234.29,236.19,26.95)
    yield block(219.12,219.95,233.99,234.32,26.76)
    yield block(219.12,219.95,233.69,234.02,26.58)
    # 도로 쪽에 드러나는 옆면은 각 단의 코를 따라 계단 벽으로 마감한다.
    for x,z in TURN[:-1]:
        yield block(x-.32,x,234.42,234.71,z+.064)


def bend_details():
    lips = [[217.80,y+.014,z,219.09,y+.014,z,0,1] for y,z in LOW]
    lips.extend([x-.014,234.71,z,x-.014,236.04,z,-1,0] for x,z in TURN)
    lips.extend([219.16,y+.014,z,219.90,y+.014,z,0,1]
                for y,z in [(233.69,26.58),(233.99,26.76),(234.29,26.95)])
    rail = [[217.87,y+.036,z] for y,z in LOW]
    rail.extend([x-.043,234.78,z] for x,z in TURN)
    rail.extend([[216.48,234.34,28.04],[215.47,234.34,28.04]])
    return dict(lane='LN113',rails=[rail],lips=lips)


def school_turn(kind, pos, normals, tris):
    """교정 서쪽 굽이에서 서로 다른 길에 속한 정점과 석축의 윗변을 같은 높이로 잇는다."""
    def ramp(t):
        t = np.clip(t,0.,1.)
        return t*t*(3.-2.*t)

    x,h,z = pos.T
    hit = (x>177.5)&(x<183)&(z< -149.9)&(z> -155.7)
    if not hit.any():
        return pos,normals
    # 차도 옆면은 윗변과 같은 양만큼 옮긴다. 돌담의 아래쪽은 흙 높이를 유지한다.
    xy,inv = np.unique(pos[hit][:,[0,2]],axis=0,return_inverse=True)
    inv = inv.ravel()
    top = np.full(len(xy),-np.inf)
    np.maximum.at(top,inv,h[hit])
    x,y = xy[:,0],-xy[:,1]
    upper = 24.56+.119*(y-150.)
    lower = 24.115-.195*(x-180.)-.07*(y-152.)
    # 오르막에서 내려다본 안쪽은 더 늦게 꺾고, 반대편은 기존 길에서 자연스럽게 이어진다.
    blend = ramp((x-177.15-.24*(y-151.))/4.65)
    target = upper*(1.-blend)+lower*blend
    mix = ramp((x-177.5)/.83)*ramp((183.-x)/1.55)*ramp((y-149.9)/1.21)*ramp((155.7-y)/2.62)
    delta = ((target-top)*mix)[inv]
    if kind=='W_ishizumi':
        delta[h[hit]<top[inv]-.002] = 0
    moved = pos.copy()
    moved[hit,1] += delta
    # 1차 생성기의 급경사 삼각형도 새 기울기로 보행면과 배수로 투영에 포함한다.
    affected = tris[hit[tris].any(1)]
    a,b,c = moved[affected].transpose(1,0,2).astype(float)
    n = np.cross(b-a,c-a)
    n *= np.sign(n[:,1:2])
    keep = (n[:,1]>1.e-9)&(normals[affected,1].mean(1)>0)
    normals = normals.copy()
    normals[affected[keep]] = (n[keep]/np.linalg.norm(n[keep],axis=1,keepdims=True))[:,None,:]
    return moved,normals


def school_corner(source):
    # 흙길 입구를 비우고 안쪽 석축을 따라 강판을 잇는다. 높이는 굽이 보정 후 포장면에서 읽는다.
    posts = [(182.36,152.97),(181.42,152.77),(180.51,152.59),(179.96,152.74),
             (179.64,152.98),(179.44,153.26),(179.34,153.68),(179.23,155.15)]
    posts.extend((178.39+.056*(170-y),y) for y in range(156,170,2))
    return road_heights(source,posts)


def lemon_edge(source):
    posts = [(178.54,148.61),(179.32,149.),(180.62,149.49),(181.92,149.98),
             (183.23,150.47),(184.21,150.74),(185.04,150.86),(186.38,150.91),
             (187.7,150.92),(189.02,150.94),(190.34,150.96)]
    rail = [[x,y,h] for x,h,y in road_heights(source,posts)]
    return dict(lane='lemon_edge',rails=[rail],lips=[])


def road_heights(source,posts,bounds=(175,193,147,171)):
    from shapely import Point
    _,_,p,n,_,t = next(part for part in source if part[0]=='R_asphalt')
    x,_,z = p[t].mean(1).T
    left,right,south,north = bounds
    tri = p[t[(x>left)&(x<right)&(z<-south)&(z>-north)&(n[t[:,0],1]>.55)]].astype(float)
    tree = STRtree(polygons(tri[:,:,[0,2]]*[1,-1]))
    out = []
    for x,y in posts:
        hit = tree.query(Point(x,y),predicate='intersects')
        if not len(hit):
            raise ValueError(f'도로 부재가 포장 밖에 있음 {x} {y}')
        a,b,c = tri[hit[0]]
        normal = np.cross(b-a,c-a)
        h = a[1]-np.dot([x-a[0],-y-a[2]],normal[::2])/normal[1]
        out.append([round(x,4),round(h,4),y])
    return out


def garden_entry(kind,pos):
    """흙길 초입은 아스팔트 끝선과 흙, 그 사이를 메운 돌담을 함께 맞춘다."""
    x,h,z = pos.T
    hit = (x>182.43)&(x<185.63)&(z< -153.2)&(z> -155.)
    if not hit.any():
        return pos
    x,y = x[hit],-z[hit]
    # 옹벽의 작은 분할점도 도로의 실제 변에 투영한다.
    nodes = [182.43,183.,183.48,183.5,184.,184.51,184.52,185.,185.62]
    rim = np.interp(x,nodes,[153.2,153.352,153.48,153.48,153.579,153.68,153.69,153.786,153.91])
    road = np.interp(x,nodes,[23.566,23.453,23.35,23.35,23.254,23.15,23.148,23.05,22.95])
    weight = np.clip(np.minimum(x-182.43,185.63-x)/.62,0.,1.)
    weight *= np.clip(1.-(y-rim)/1.06,0.,1.)
    moved = pos.copy()
    if kind=='W_ishizumi':
        # 도로 쪽 끝은 고정하고 흙과 맞닿던 쪽만 옮긴다.
        weight *= np.abs(h[hit]-road)>.008
    moved[hit,1] += (road-h[hit])*weight*.97
    return moved
