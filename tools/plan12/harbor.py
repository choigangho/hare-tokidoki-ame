"""언덕에서 내려다보는 항구. 건물 자리는 지도에서, 창고와 기중기 의장은 창작."""
import json
import struct
import zlib

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.draw import polygon

UP = np.array([0.,1.,0.])
STEEL = [.26,.34,.37]
RED = [.84,.31,.17]
CREAM = [.94,.88,.70]
GLASS = [.18,.32,.36]


def yards(mesh,origin,u,v):
    # 긴 축 방향은 원본 윤곽에 맞춘다. 데이터가 바뀌면 다른 건물을 덮지 않는다.
    targets = [(-122.3,284.7),(-5.3,211.5),(-34.8,156.7),(-35.7,97.1)]
    chosen = []
    boxes = []
    def block(center,axis,vertical,depth,color):
        boxes.append([center,axis,vertical,depth,color])

    for k,point in enumerate(targets):
        dist = np.linalg.norm(origin[:,::2]-point,axis=1)
        i = np.argmin(dist)
        if dist[i]>.8 or np.linalg.norm(u[i])<20:
            continue
        chosen.append(i)
        w,d = np.linalg.norm(u[i]),np.linalg.norm(v[i])
        ex,ez = u[i]/w,v[i]/d
        # 회전 사각형으로 단순화할 때 옆 건물로 넘어간 두 변을 안으로 물린다.
        if k==0:
            origin[i] += v[i]*.28
            v[i] *= .72
            d *= .72
        if k==2:
            origin[i] -= u[i]*.21
            u[i] *= .79
            w *= .79
        base = origin[i]
        def box(a,h,b,sx,sy,sz,tint):
            block(base+ex*a+UP*h+ez*b,ex*sx,UP*sy,ez*sz,tint)
        high = [10.4,7.8,9.3,10.8][k]
        wall = [[.64,.41,.33],[.81,.74,.59],[.59,.55,.44],[.72,.65,.53]][k]
        roof = [[.33,.41,.45],[.28,.48,.47],[.55,.34,.28],[.37,.44,.44]][k]
        box(0,(high-6)/2,0,2*w,high+6,2*d,wall)
        # 2연 박공지붕과 띠창, 지붕 한쪽에만 비치는 채광창.
        spans = 2 if d>9 else 1
        half = d/spans
        rise = min(3.4,half*.33)
        for j in range(spans):
            mid = -d+half*(2*j+1)
            box(0,high+.15,mid,2*w,.31,2*half,STEEL)
            for sign in [-1,1]:
                slope = ez*(half+.72)-UP*rise*sign
                center = base+ez*(mid+sign*half*.5)+UP*(high+rise*.5+.18)
                block(center,ex*(2*w+1.3),UP*.36,slope,roof)
                if sign<0:
                    for t in np.arange(-w+4,w-2,9+k):
                        block(center+ex*t+UP*.2,ex*3.6,UP*.09,slope*.34,[.55,.66,.66])
                # 박공 벽을 지붕 경사까지 채운다.
                for end in [-1,1]:
                    block(center+ex*(w-.18+sign*.01)*end-UP*rise*.5,
                          ex*.42,UP*rise,slope*.94,wall)
            box(0,high+rise+.36,mid,2*w+1.5,.43,.48,STEEL)
        for side in [-1,1]:
            box(0,high-1.76,side*d,2*w-.5,1.76,.32,GLASS)
            box(0,high-2.75,side*d,2*w+.4,.24,.77,CREAM)
            box(0,high-.18,side*d,2*w+1,.51,1.19,STEEL)
            count = max(3,int(2*w/7.8))
            for bay in range(count):
                a = (bay+.5)*2*w/count-w
                box(a,high*.46,side*d,.48,high*1.04,.64,wall)
                if bay%3==1:
                    box(a+1.34,2.21,side*(d+.15),4.58,4.88,.46,STEEL)
                    box(a+1.34,4.78,side*(d+1.),6.9,.34,2.55,roof)
                elif high>8:
                    box(a+1.7,4.31,side*(d+.15),2.71,1.63,.31,GLASS)
    # 수로 쪽으로 뻗은 옛 부두 기중기. 케이블과 삼각 골조도 같은 원경 메시로 묶는다.
    p = np.array([-48.,1.35,259.])
    ex = np.array([.88,0.,-.475])
    ez = np.cross(ex,UP)
    def beam(a,b,r,color):
        delta = b-a
        axis = np.cross(delta,ez if abs(delta@ez)<.9*np.linalg.norm(delta) else ex)
        axis /= np.linalg.norm(axis)
        block((a+b)*.5,axis*r,delta,np.cross(axis,delta)*r/np.linalg.norm(delta),color)
    block(p-UP*1.1,ex*40,UP*2.5,ez*21,STEEL)
    for sx in [-1,1]:
        for sz in [-1,1]:
            beam(p+sx*ex*5.5+sz*ez*4,p+UP*12+sx*ex*2.1+sz*ez*1.67,1.4,RED)
    for h,w,d,color in [(12,10,7,STEEL),(14,7.6,5.8,RED),(16,6.5,5,CREAM)]:
        block(p+UP*h,ex*w,UP*2,ez*d,color)
    block(p+UP*16-ez*2.48,ex*5.6,UP*.85,ez*.26,GLASS)
    start = p+UP*16
    peak = p+UP*29+ex*3
    end = start-ex*28+ez*3+UP*20
    beam(start+ex*3,peak,1.2,RED)
    beam(peak,end,.26,STEEL)
    beam(peak,start+ex*10,.48,STEEL)
    block(start+ex*7,ex*8,UP*3.65,ez*4.5,RED)
    for j in range(10):
        a,b = start+(end-start)*j/10,start+(end-start)*(j+1)/10
        color = CREAM if j in [3,4,8,9] else RED
        for offset in [0,2.48]:
            beam(a+UP*offset,b+UP*offset,.69,color)
        beam(a+UP*(2.48*(j%2)),b+UP*(2.48*(1-j%2)),.41,color)
    beam(end,end-UP*18,.24,STEEL)
    block(end-UP*18,ex*1.1,UP*1.45,ez*1.1,RED)
    blocks_mesh(mesh,boxes)
    return np.array(chosen,dtype=int)


def blocks_mesh(mesh,boxes):
    corners = np.array([[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],
                        [-1,1,-1],[1,1,-1],[1,1,1],[-1,1,1]])*.5
    faces = [[0,4,5],[0,5,1],[1,5,6],[1,6,2],[2,6,7],[2,7,3],[3,7,4],[3,4,0],[4,7,6],[4,6,5],[0,1,2],[0,2,3]]
    data = np.array(boxes)
    pts = data[:,:1]+corners@data[:,1:4]
    triangles = (np.arange(len(data))[:,None,None]*8+faces).reshape(-1,3)
    mesh(pts.reshape(-1,3),triangles,data[:,4].repeat(8,axis=0),np.tile([3.,0.],(len(data)*8,1)))


def ferry_landing(mesh):
    """서쪽 연락선 대합실과 창고가 공유하는 부두. 잔교 중심 x=56은 열어 둔다."""
    boxes = []
    east,north = np.eye(3)[[0,2]]

    def box(x,y,z,w,h,d,color):
        boxes.append([[x,y,z],east*w,UP*h,north*d,color])

    # 처마 밑 그림자는 육지와 같은 지도를 쓴다. 부두 끝은 잔교 바닥보다 낮게 둔다.
    for outline in [
        [(38,169),(38,205),(80,205),(80,169)],
        [(4,205),(4,255),(39,255),(52,230),(52,205)],
    ]:
        corners = np.array([[x,1.27,z] for x,z in outline])
        triangles = np.array([[0,j,j+1] for j in range(1,len(corners)-1)])
        mesh(corners,triangles,np.tile([.62,.60,.54],(len(corners),1)))

    # 연락선이 드나드는 곳만 갓돌을 끊고, 사무동 앞은 건물 모서리를 따라 꺾는다.
    edge = np.array([(38,205),(38,169),(80,169),(80,205),(59,205),(53,205),
                     (52,205),(52,230),(39,255),(4,255),(4,205),(38,205)])
    for j,(p,q) in enumerate(zip(edge,edge[1:])):
        length = np.linalg.norm(q-p)
        axis = np.array([q[0]-p[0],0.,q[1]-p[1]])/length
        out = np.cross(UP,axis)
        center = np.array([p[0],0.,p[1]])+axis*length*.5
        boxes.append([center-out*.15,-axis*(length+.12),UP*2.54,out*.30,[.37,.38,.36]])
        if j in (0,1,4,9,10):
            continue
        boxes.append([center+UP*1.32,-axis*(length+.18),UP*.32,out*.56,[.77,.75,.67]])
        count = max(1,round(length/5))
        for k in range(count):
            at = center+axis*((k+.5)/count-.5)*length
            boxes.append([at+UP*.58+out*.14,-axis*.69,UP*1.54,out*.47,STEEL])
            if j in (3,6,7,8):
                post = at-out*.68
                box(post[0],1.56,post[2],.43,.65,.43,STEEL)
                box(post[0],1.90,post[2],.72,.13,.54,STEEL)
    # 대합실 앞 그늘막과 벤치, 줄 서는 공간은 지붕만 연결한다.
    for x in [54.,58.]:
        for z in [173.,177.,181.]:
            box(x,2.95,z,.19,3.45,.19,STEEL)
        box(x,4.56,177.,.3,.31,9.7,STEEL)
    box(56.,4.8,177.,5.2,.23,9.95,[.27,.49,.48])
    box(54.36,1.68,177.,.71,.34,6.6,[.55,.35,.21])
    for z in [174.4,177.,179.6]:
        box(54.36,1.4,z,.52,.4,.26,STEEL)
    blocks_mesh(mesh,boxes)


def inlet(mesh,x,y,z):
    """좁은 내항에 정박한 작은 배. 부잔교 끝에서 시작하고 항로 가운데를 비운다."""
    rng = np.random.default_rng(709)
    boxes = []
    hulls = []
    tones = []
    for base,side,start,count in [(555.,1,163.,8),(579.,-1,224.,8)]:
        axis = np.array([side,0.,0.])
        across = np.cross(axis,UP)
        def box(at,w,h,d,color):
            boxes.append([at,axis*w,UP*h,across*d,color])
        center = np.array([base,.72,start+count*3.2])
        box(center,1.9,.61,count*6.4,STEEL)
        for dz in (-count*3.2+2,0,count*3.2-2):
            end = center+np.array([0.,0.,dz])
            reach = 6.8 if side>0 else 9.8
            ramp = axis*reach-UP*.91
            boxes.append([end-axis*reach*.5+UP*.63,ramp,(UP+axis*(.91/reach))*.32,
                          across*1.52,[.58,.52,.43]])
            box(end+UP*.26,.38,3.1,.38,STEEL)
        for i in range(count):
            if i in (3,7):
                continue
            length = rng.uniform(7.1,10.6)
            at = np.array([base+side*(1.45+length*.5),0.,start+3.2+i*6.4])
            # 뱃머리 쪽 두 모서리를 좁히고 물에 잠기는 쪽도 안으로 물린다.
            edge = np.array([[-.5,-1.42],[.27,-1.49],[.52,-.39],[.52,.39],[.27,1.49],[-.5,1.42]])
            ring = edge[:,:1]*length*axis+edge[:,1:]*across
            if map_coordinates(z,[(-(at+ring)[:,2]-y[0])/10,((at+ring)[:,0]-x[0])/10],order=1).max()>.1:
                continue
            hulls.append(np.vstack([at+.8*ring-UP*.54,at+ring+UP*1.11]))
            paint = [CREAM,[.23,.45,.53],[.82,.87,.82]][i%3]
            tones.extend([STEEL]*6+[paint]*6)
            cabin = at+axis*.62
            box(cabin+UP*1.65,2.38,1.11,2.22,CREAM)
            box(cabin+UP*2.45,2.35,.68,2.18,GLASS)
            box(cabin+UP*2.88,2.82,.23,2.56,paint)
            box(cabin+UP*3.7,.116,2.1,.116,STEEL)
            box(at-axis*length*.31+UP*1.39,1.48,.6,2.,RED if i%4==0 else STEEL)
    blocks_mesh(mesh,boxes)
    if not hulls:
        return
    faces = [[6,6+i+1,6+i] for i in range(1,5)]
    for j in range(6):
        k = (j+1)%6
        faces.extend([[j,j+6,k],[k,j+6,k+6]])
    tri = (np.arange(len(hulls))[:,None,None]*12+faces).reshape(-1,3)
    mesh(np.vstack(hulls),tri,np.array(tones),np.tile([3.,0.],(len(tones),1)))
    print('[town12] 내항 정박',len(hulls),'척')


def west_slopes(mesh,origin,u,v,clear,offset,z,x,y,dest,duplicate):
    """서쪽 집터의 석축과 마당, 도로선 밖 비탈에만 놓는 작은 수관."""
    from coast import DATA
    from scipy.ndimage import distance_transform_edt, binary_closing
    from skimage.morphology import disk
    roads = np.load(DATA/'coast_roads.npz')['roads']
    # 두 도로 경계선 사이를 포장한다. 지도 가장자리에서는 기존 지형색으로 돌아간다.
    paved = binary_closing(roads>90,structure=disk(6))
    gap = distance_transform_edt(~paved)*.5
    row,col = np.indices(roads.shape)
    dist = map_coordinates(clear,[row*.5+offset[1]-384,col*.5],order=1)
    yard = np.clip((5.-dist)/3.,0,1)*.55
    mask = np.maximum(yard,gaussian_filter(paved.astype(float),.86))
    mask *= np.clip(np.minimum.reduce([row,col,len(row)-1-row])/28.,0,1)
    raw = np.rint(mask*255).astype('u1')
    dest.with_name('west.bin').write_bytes(struct.pack('<4sII',b'WR12',*raw.shape[::-1])+zlib.compress(raw.tobytes()))

    rng = np.random.default_rng(7321)
    boxes = []
    for i in np.flatnonzero((origin[:,0]<-40)&(origin[:,0]>-185)&(origin[:,2]<-90)&(origin[:,2]>-366)&~duplicate):
        w,d = np.linalg.norm(u[i]),np.linalg.norm(v[i])
        if w>13 or d>9:
            continue
        a,b = u[i]/w,v[i]/d
        # 기초 아래로 비탈이 떨어져도 창이 있는 층 바로 밑에서 집을 받친다.
        pad = origin[i]-.24*UP
        span,depth = a*(2*w+.92),b*(2*d+.92)
        boxes.append([pad-5*UP,span,UP*10,depth,[.36,.345,.299]])
        boxes.append([pad,span+.13*a,UP*.15,depth+.13*b,[.62,.59,.53]])
    blocks_mesh(mesh,boxes)
    # 걷는 지형과 맞닿는 가장자리부터 골짜기까지, 도로와 집을 비운 자리에 군락을 만든다.
    xx,zz = np.meshgrid(np.arange(-230,-44,5.),np.arange(-362,-86,5.))
    pts = np.stack([xx.ravel(),zz.ravel()],axis=1)+rng.uniform(-1.9,1.9,(xx.size,2))
    coords = (pts+[512,384]).T[::-1]*2
    height = map_coordinates(z,[(-pts[:,1]-y[0])/10,(pts[:,0]-x[0])/10],order=1)
    keep = (height>10)&(map_coordinates(gap,coords,order=1)>3.1)
    keep &= map_coordinates(dist,coords,order=1)>3.4
    keep &= rng.random(len(pts))<np.where(pts[:,0]>-95,.73,.31)
    return np.column_stack([pts[:,0],height-.55,pts[:,1]])[keep]


def streets(mesh,origin,u,v,floors,depots,z,x,y,dest,duplicate):
    """해안의 건물 발치와 비탈을 향해 드리운 그림자. 수목은 건물 사이 빈 땅에만 심는다."""
    from scipy.ndimage import distance_transform_edt
    from skimage.draw import disk
    from shapely.geometry import MultiPoint
    # 서쪽 시가지와 산기슭까지 늘리고 항구 쪽 끝은 그대로 둔다.
    offset = np.array([512,512])
    occupied = np.zeros((1216,1152),bool)
    shadow = np.zeros_like(occupied)
    base = origin[:,::2]+offset
    corners = np.stack([-u-v,u-v,u+v,-u+v],axis=1)[:,:,::2]
    height = floors*2.85+.32
    height[depots] = 10.
    for i in np.flatnonzero((base[:,0]>-65)&(base[:,0]<occupied.shape[1]+65)&(base[:,1]>-65)&(base[:,1]<occupied.shape[0]+65)):
        if duplicate[i]:
            continue
        poly = corners[i]+base[i]
        occupied[polygon(*poly.T[::-1],shape=occupied.shape)] = True
        far = poly-height[i]*np.array([.408,.767])
        outline = MultiPoint(np.vstack([poly,far])).convex_hull
        shadow[polygon(*outline.exterior.xy[::-1],shape=shadow.shape)] = True

    from shipyard import WORKS
    for cx,cz,w,d,base_y,eave,_ in WORKS:
        outline = np.array([[-w,-d],[w,-d],[w,d],[-w,d]])*.5+[cx,cz]+offset
        occupied[polygon(*outline.T[::-1],shape=occupied.shape)] = True
        far = outline-(eave-base_y)*np.array([.408,.767])
        cast = MultiPoint(np.vstack([outline,far])).convex_hull
        shadow[polygon(*cast.exterior.xy[::-1],shape=shadow.shape)] = True

    # 부두 앞과 창고 옆 나무는 지붕선 아래에 작은 군락으로 모은다.
    rng = np.random.default_rng(1242)
    clear = distance_transform_edt(~occupied)
    pts = []
    for i in depots:
        axis = u[i]/np.linalg.norm(u[i])
        outward = v[i]/np.linalg.norm(v[i])
        for side in [-1,1]:
            for d in np.arange(-np.linalg.norm(u[i]),np.linalg.norm(u[i])+1,6.9):
                q = origin[i]+axis*d+side*(v[i]+outward*5.6)
                if rng.random()>.77 or q[2]>245:
                    continue
                pts.append(q[::2])
    for i in range(82):
        a,b = rng.uniform([-255,64],[104,252])
        for j in range(rng.integers(2,6)):
            pts.append([a+5.6*j,b-2.9*j])
    # 서쪽 공터와 주택 사이에 낮은 나무줄을 띄엄띄엄 심는다.
    west = np.random.default_rng(461)
    for a,b in west.uniform([-480,-421],[-77,-22],(156,2)):
        gap = west.uniform(5.8,8.6)
        for j in range(west.integers(2,7)):
            pts.append([a+j*gap,b-j*gap*.28])
    pts = np.array(pts)
    h = map_coordinates(z,[(-pts[:,1]-y[0])/10,(pts[:,0]-x[0])/10],order=1)
    keep = (h>1.2)&(map_coordinates(clear,(pts+offset).T[::-1],order=1)>4.)
    pts,h = pts[keep],h[keep]
    # 한 그루에 크기가 다른 수관 세 덩이를 겹쳐 먼 곳에서도 꼭대기가 고르게 잘리지 않게 한다.
    roots = np.column_stack([pts[:,0],h,pts[:,1]])
    # 대합실 양옆의 나무도 부두 포장 위에 그림자를 드리운다.
    row = np.array([[44.,175.],[49.,175.],[63.,175.],[69.,175.],[75.,175.],[76.,182.]])
    roots = np.vstack([roots,np.column_stack([row[:,0],np.full(len(row),1.27),row[:,1]])])
    pts = np.vstack([pts,row])
    street_crowns(mesh,roots[:len(h)],rng)
    street_crowns(mesh,roots[len(h):],np.random.default_rng(163))
    grove = west_slopes(mesh,origin,u,v,clear,offset,z,x,y,dest,duplicate)
    # 가까운 비탈은 잎 사이로 지붕이 보이도록 골목과 같은 나무를 거리별로 그린다.
    garden = np.random.default_rng(820)
    trees = []
    for px,py,pz in grove:
        kind = garden.choice(['kaki','kusu','sakura'],p=[.48,.32,.2])
        scale = garden.uniform(.52,.84) if kind=='kusu' else garden.uniform(.75,1.16)
        trees.append([kind,*np.round([px,py,pz,scale,garden.uniform(-3.14,3.14)],3)])
    dest.with_name('west_trees.json').write_text(json.dumps(trees,separators=(',',':')))
    pts = np.vstack([pts,grove[:,::2]])
    print('[town12] 서쪽 비탈 정원',len(grove),'곳')
    # 그늘막과 매표소의 지붕은 실행 시 따로 그리는 잔교와 같은 위치를 쓴다.
    shadow[172+offset[1]-3:190+offset[1]-2,52+offset[0]:58+offset[0]] = True
    for px,pz in pts:
        shadow[disk((pz+offset[1]-3,px+offset[0]-2),3.8,shape=shadow.shape)] = True
    light = (1-.58*gaussian_filter(shadow.astype(float),.85))*(1-.44*gaussian_filter(occupied.astype(float),2.6))
    light[[0,-1],:] = 1
    light[:,[0,-1]] = 1
    raw = np.rint(light*255).astype('u1')
    dest.with_name('harbor.bin').write_bytes(struct.pack('<4sII',b'HB12',*raw.shape[::-1])+zlib.compress(raw.tobytes()))
    print('[town12] 항구 창고',len(depots),'동, 가로수',len(roots),'그루')


def street_crowns(mesh,roots,rng):
    offsets = rng.uniform(-1.36,1.36,(len(roots),3,3))
    offsets[:,:,1] = 0
    roots = (roots[:,None]+offsets).reshape(-1,3)
    n = len(roots)
    a = np.arange(6)*np.pi/3+rng.uniform(0,6.28,(n,1))
    r = rng.uniform(1.48,2.46,(n,1))
    ring = np.stack([r*np.cos(a),np.zeros_like(a),r*np.sin(a)],axis=2)
    top = rng.uniform(4.1,6.9,(n,1,1))
    crown = np.concatenate([ring*.11-UP*1.8,ring*.17+UP*1.65,
                            ring+UP*top*.60,ring*.74+UP*top*.9,
                            UP*top],axis=1)
    faces = []
    for j in range(6):
        k = (j+1)%6
        for s in [0,6,12]:
            faces.extend([[s+j,s+j+6,s+k],[s+k,s+j+6,s+k+6]])
        faces.append([j+18,24,k+18])
    tri = (np.arange(n)[:,None,None]*25+faces).reshape(-1,3)
    color = rng.uniform([.21,.32,.17],[.39,.51,.27],(n,1,3))
    colors = color*np.repeat([.49,.58,.96,1.08,1.2],[6,6,6,6,1])[None,:,None]
    mesh((roots[:,None]+crown).reshape(-1,3),tri,colors.reshape(-1,3),np.tile([3.,0.],(n*25,1)))
