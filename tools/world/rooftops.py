"""여관 주변의 붉은 기와집. 처마와 용마루를 공유하는 닫힌 지붕을 만든다."""
from collections import defaultdict
import numpy as np
from scipy.spatial import ConvexHull

UP = np.array([0.,1.,0.])


def closed_strips(part):
    # 용마루와 물받이의 긴 방향으로 두 단면을 잇고 양 끝도 막는다.
    name,rgb,p,n,uv,t = part
    if name=='H_gutter':
        # 수직 선홈통과 받침은 유지하고 옆면과 밑면만 있던 물받이를 골라낸다.
        pairs = t.reshape(-1,2,3)
        q = p[pairs[:,0]]
        wall = abs(q[:-1,2,1]-q[:-1,1,1]-.10)<.001
        ids = np.flatnonzero(wall&(np.linalg.norm(q[:-1,1]-q[1:,2],axis=1)<.001))
        if not len(ids):
            yield part
            return
        keep = np.ones(len(pairs),bool)
        keep[ids] = keep[ids+1] = False
        yield name,rgb,p,n,uv,pairs[keep].reshape(-1,3)
        left,right = q[ids,:2],q[ids+1,:2]
        shape = [(0,0),(0,.1),(1,.1),(1,0)]
    else:
        q = p[t.reshape(-1,6,3)]
        left,right = q[:,0,:2],q[:,2,1::-1]
        if name=='H_ridge_kawara':
            shape = [(0,-.038),(0,.086),(.11,.145),(.31,.182),(.5,.195),
                     (.69,.182),(.89,.145),(1,.086),(1,-.038)]
        else:
            shape = [(0,-.025),(0,.062),(.5,.094),(1,.062),(1,-.025)]
    rings = np.stack([left+(right-left)*u+UP*h for u,h in shape],axis=2)
    faces = []
    for i in range(len(shape)):
        j = (i+1)%len(shape)
        faces.extend([[(0,i),(1,i),(1,j)],[(0,i),(1,j),(0,j)]])
    for i in range(1,len(shape)-1):
        faces.extend([[(0,0),(0,i),(0,i+1)],[(1,0),(1,i+1),(1,i)]])
    end,idx = np.moveaxis(np.asarray(faces),-1,0)
    tris = rings[:,end,idx]
    a,b,c = tris.transpose(2,0,1,3)
    normals = np.cross(b-a,c-a)
    flip = ((a-rings.mean((1,2))[:,None])*normals).sum(2)<0
    tris[flip] = tris[flip][:,::-1]
    normals[flip] *= -1
    normals /= np.linalg.norm(normals,axis=2,keepdims=True)
    vertices = tris.reshape(-1,3).astype('f')
    yield name,rgb,vertices,normals.reshape(-1,3).repeat(3,axis=0),vertices[:,[0,2]],np.arange(len(vertices)).reshape(-1,3)


def seat_gable(name,p):
    # LN134에서 내려다보는 B2336. 비스듬한 처마를 뚫는 평지붕과
    # 그 아래 벽을 슬레이트 윗면에서 4 cm 안으로 함께 물린다.
    if name in ('H_wall_mortar_a','H_roof_flat','H_soffit'):
        x,h,z = p.T
        ids = np.flatnonzero((x>126)&(x<128.9)&(z<-143.1)&(z>-147.5)&(h>46.4)&(h<46.56))
        if len(ids):
            depth = (x[ids]-126.066)*.883+(z[ids]+143.305)*.47
            p = p.copy()
            p[ids,1] -= np.maximum(0.,46.55-(46.318+.384*depth))
    # B1989의 두 처마 밑에 남은 평지붕 조각과 나무벽 윗변을 같은 높이로 내린다.
    # 양쪽 끝에서 기와 윗면은 각각 43.604, 43.648 m다.
    if name not in ('H_wall_wood_a','H_roof_flat'):
        return p
    x,h,z = p.T
    corner = (abs(h-43.75)<.002)&(x>162)&(x<167.4)&(z<-215)&(z>-224.1)
    p = p.copy()
    p[corner,1] = 43.56
    return p


def near_eye(start,axis,out,length,heights):
    # 보행면에서 멀거나 머리 위로 높은 처마는 지붕 재질만 쓴다.
    from ground import X0,Y0,SCALE
    along = np.linspace(0,length,int(np.ceil(length*2))+1)
    points = start+along[:,None]*axis
    scan = points[:,None,:]+np.arange(.5,16,.5)[None,:,None]*out
    x,y = np.rint((scan[:,:,[0,2]]*[1,-1]-[X0,Y0])*SCALE).astype(int).transpose(2,0,1)
    valid = (x>=0)&(x<heights.shape[1])&(y>=0)&(y<heights.shape[0])
    eye = heights[y[valid],x[valid]]*.01+1.56
    return np.any((eye>start[1]-1.8)&(eye<start[1]+6))


def tile_ends(groups,p,n,t,color,heights):
    # 처마를 따라 이어지는 끝기와. 그늘과 아랫면은 가까이서만 그리는 기존 묶음에 넣는다.
    faces = p[t]
    normals = n[t[:,0]]
    order = np.argsort(faces[:,:,1],axis=1)
    a,b,c = faces[np.arange(len(t))[:,None],order].transpose(1,0,2)
    outer = (normals[:,1]>.7)&(normals[:,1]<.99)&(b[:,1]-a[:,1]<.001)&(c[:,1]-b[:,1]>.15)
    for start,end,normal in zip(a[outer],b[outer],normals[outer]):
        axis = np.cross(UP,normal)
        axis /= np.linalg.norm(axis)
        out = np.cross(axis,UP)
        lo,hi = sorted((start@axis,end@axis))
        if hi-lo<1. or abs((end-start)@out)>.006:
            continue
        if not near_eye(start+(lo-start@axis)*axis,axis,out,hi-lo,heights):
            continue
        # Roof12의 골 폭과 위상을 맞춰 사면이 나뉜 곳에서도 끝선이 이어진다.
        pitch = .285
        x = np.arange(np.ceil(lo*6/pitch),np.ceil(hi*6/pitch))*pitch/6
        x = np.r_[lo+.012,x[(x>lo+.022)&(x<hi-.022)],hi-.012]
        phase = x*(2*np.pi/pitch)
        edge = start+(x-start@axis)[:,None]*axis
        crest = (.026+.016*np.cos(phase))[:,None]
        lip = edge+out*.054+crest*UP
        low = lip-UP*.052
        back = edge-out*.117+UP*.029
        slope = UP+.31*out+.34*np.sin(phase)[:,None]*axis
        slope /= np.linalg.norm(slope,axis=1,keepdims=True)
        strips = [(low,lip,out,.74),(lip,back,slope,1.),(edge-UP*.053,low,-UP,.53)]
        vertices = []
        for bottom,top,direction,tint in strips:
            for row in (bottom,top):
                vertices.append(np.column_stack((row,np.broadcast_to(direction,row.shape),
                                                  np.zeros((len(x),2)),np.broadcast_to(color*tint,row.shape))))
        w = len(x)
        ids = np.arange(w-1)[:,None]+[0,1,w+1,0,w+1,w]
        index = (ids[None,:,:]+np.arange(3)[:,None,None]*2*w).ravel()
        i,j = np.floor((start+end)[[0,2]]/96).astype(int)
        groups[i,j,'Detail'].append((np.vstack(vertices),index))


def red_tiles(p,triangles):
    # 원본 우진각 두 곳의 짧은 사면은 별개 높이에서 끝난다. 가장 높은 마루 하나에 붙인다.
    faces = p[triangles]
    levels = faces[:,:,1].min(1)
    pieces = defaultdict(list)
    colors = {'H_roof_kawara_red':[.486,.308,.252],'Clay12':[.355,.217,.17],
              'Eaves12':[.29,.214,.158],'Gable12':[.647,.59,.49]}

    def emit(name,tri,out):
        a,b,c = tri
        pieces[name].append([a,b,c] if np.cross(b-a,c-a)@out>0 else [a,c,b])

    def strip(name,a,b,c,d,out):
        emit(name,[a,b,c],out)
        emit(name,[a,c,d],out)

    def cap(a,b,r):
        # 마루기와는 양 끝을 닫고 이음 부분만 조금 더 두껍게 올린다.
        along = (b-a)/np.linalg.norm(b-a)
        across = np.cross(along,UP)
        across /= np.linalg.norm(across)
        angles = np.linspace(0,2*np.pi,11)
        arc = np.cos(angles[:,None])*across+np.sin(angles[:,None])*np.cross(across,along)
        lengths = np.arange(.28,np.linalg.norm(b-a)-.04,.31)
        rings = [(a,b,r)]
        if r>.08:
            rings.extend((a+along*d,a+along*(d+.026),r+.009) for d in lengths)
        for start,end,radius in rings:
            for u,v in zip(arc,arc[1:]):
                strip('Clay12',start+radius*u,end+radius*u,end+radius*v,start+radius*v,u+v)
                if radius==r:
                    emit('Clay12',[start,start+radius*u,start+radius*v],-along)
                    emit('Clay12',[end,end+radius*u,end+radius*v],along)

    for level in np.unique(levels):
        verts = np.unique(faces[levels==level].reshape(-1,3),axis=0).astype(float)
        base = verts[verts[:,1]==level]
        ridge = verts[verts[:,1]==verts[:,1].max()]
        if len(base)!=4 or len(ridge)!=2:
            raise ValueError('여관 처마 또는 마루 끝 확인 필요')
        points = np.vstack([base,ridge])
        hull = ConvexHull(points)
        adjacent = defaultdict(list)
        for ids,plane in zip(hull.simplices,hull.equations):
            n = plane[:3]
            if n[1]<-.9:
                emit('Eaves12',points[ids]-.135*UP,-UP)
                continue
            name = 'Gable12' if abs(n[1])<.01 else 'H_roof_kawara_red'
            emit(name,points[ids],n)
            for i,j in zip(ids,np.roll(ids,1)):
                adjacent[tuple(sorted([i,j]))].append(n)
        for (i,j),normals in adjacent.items():
            a,b = points[[i,j]]
            if len(normals)==1:
                out = (a+b)*.5-base.mean(0)
                strip('Eaves12',a,b,b-.135*UP,a-.135*UP,out)
                if normals[0][1]>.1:
                    cap(a,b,.055)
            elif normals[0]@normals[1]<.999:
                cap(a,b,.124 if i>=4 else .084)
        if sum(len(n)==1 for n in adjacent.values())!=4:
            raise ValueError('기와 지붕 외곽 열림')
    yield from mesh_parts(pieces,colors)


def mesh_parts(pieces,colors):
    for name,raw in pieces.items():
        q = np.array(raw)
        n = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
        n /= np.linalg.norm(n,axis=1,keepdims=True)
        pos = q.reshape(-1,3).astype('f')
        yield name,colors[name],pos,n.repeat(3,axis=0).astype('f'),pos[:,::2],np.arange(len(pos)).reshape(-1,3)


def port_shed():
    # B2297.1 북서쪽. 두 평지붕 사이의 틈과 층고 차를 한 장의 경사 철판으로 덮는다.
    # 좁은 길 쪽 사선은 외벽을 따르고, 아래쪽 두 변은 이웃 B2295의 난간 안쪽에서 끝낸다.
    rim = np.array([[15.42,-57.65],[18.63,-61.49],[19.86,-60.32],[24.19,-60.49],
                    [26.04,-60.42],[25.45,-54.28],[21.57,-54.58],[18.49,-54.69],
                    [18.53,-55.31],[17.72,-55.91]])
    center = np.array([20.35,-57.7])
    yield from shed(rim,center,lambda points: 17.52+.095*(points[:,1]+61.49),17.17)

    # B2297.2의 좁은 지붕은 골목 반대편을 높이고 기와가 시작되는 선까지 내린다.
    rim = np.array([[-.08,.04],[-.21,-1.91],[3.69,-1.74],[6.50,-1.78],[6.95,.04]])
    def fall(points):
        return 21.76-.159*((points-ANNEX[::2])@FRONT[::2])
    yield from shed(rim@FRAME+ANNEX[::2],np.array([3.4,-.81])@FRAME+ANNEX[::2],fall,21.38)


ANNEX = np.array([32.68,18.65,-75.81])
ALONG = np.array([-5.12,0.,6.27])
ALONG /= np.linalg.norm(ALONG)
FRONT = np.cross(ALONG,UP)
FRAME = np.array([ALONG[::2],FRONT[::2]])


def shed(rim,center,height,floor):
    # 벽체를 처마보다 안으로 들이고 끝의 접힌 물끊기는 어둡게 마감한다.
    inner = rim+(center-rim)*.029
    def ring(points,h):
        return np.column_stack([points[:,0],np.broadcast_to(h,len(points)),points[:,1]])

    top = ring(rim,height(rim))
    eave = top-.115*UP
    inset = ring(inner,height(inner)-.115)
    base = ring(inner,floor)
    pieces = defaultdict(list)
    apex = ring(center[None],height(center[None]))[0]
    bottom = ring(center[None],floor)[0]
    # 위에서 보아 시계 방향. 모든 변이 중심에서 보이는 윤곽이다.
    for j in range(len(rim)):
        i = j-1
        a,b = rim[i]-center,rim[j]-center
        if a[0]*b[1]-a[1]*b[0]<=0:
            raise ValueError('항구 목조집 지붕 윤곽 확인 필요')
        pieces['H_roof_metal'].append([top[j],top[i],apex])
        pieces['Eaves12'].append([base[i],base[j],bottom])
        for key,upper,lower in [('Fold12',top,eave),('Eaves12',eave,inset),('Gable12',inset,base)]:
            pieces[key].extend([[upper[i],upper[j],lower[j]],[upper[i],lower[j],lower[i]]])
    colors = {'H_roof_metal':[.335,.414,.421],'Fold12':[.215,.274,.283],
              'Eaves12':[.239,.19,.151],'Gable12':[.396,.31,.25]}
    yield from mesh_parts(pieces,colors)


def port_canopy(name,p,t):
    if name in ('H_parapet','H_pot','H_plant'):
        x,h,d = ((p-ANNEX)@np.array([ALONG,UP,FRONT]).T).T
        if name=='H_parapet':
            old = (x>-.1)&(x<7.41)&(h>2.74)&(h<3.14)&(d>-2.06)&(d<.01)
        else:
            old = (x>2.58)&(x<3.18)&(h>3.13)&(h<3.7)&(d>-.01)&(d<.3)
        t = t[~old[t].all(1)]
    if name=='H_parapet':
        # B2297.1 새 처마를 뚫는 17 cm짜리 옛 난간 끝.
        x,h,z = p.T
        tip = (x>24.06)&(x<24.15)&(z< -60.29)&(z> -60.48)&(h>17.19)&(h<17.59)
        return p,t[~tip[t].all(1)]
    # B2297.3 비탈 위쪽은 문턱보다 길이 1 m 높다. 기와와 앞판을 문 쪽 두 칸에만 둔다.
    if name not in ('H_frame','H_roof_kawara_a','H_sf_wood'):
        return p,t
    along = np.array([-6.7,0.,8.21])
    along /= np.linalg.norm(along)
    x,h,d = ((p-[39.38,23.9,-84.02])@np.array([along,UP,np.cross(along,UP)]).T).T
    if name=='H_sf_wood':
        # 옛 진열대는 오르막 중간에 가슴 높이로 튀어나온다.
        shelf = (x>.24)&(x<3.42)&(h>1.94)&(h<2.03)&(d>-.01)&(d<.33)
        return p,t[~shelf[t].all(1)]
    edge = (abs(x+.05)<.002)&(h>2.33)&(h<2.57)&(d>-.01)&(d<.77)
    p = p.copy()
    p[edge] += (2.99-x[edge,None])*along
    return p,t
