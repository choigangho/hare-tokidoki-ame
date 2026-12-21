"""역 앞 점포 사이에서 LN000과 LN081을 따라 윗길로 올라가는 공공 계단."""
import json
from functools import lru_cache
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from shapely import Polygon, LineString, union_all
import east_climb


def setback(houses):
    # 지도에서 B2367 뒤 모서리와 B2368 벽이 겹친다. 임시 집 생성용 윤곽만 줄인다.
    house = next(h for h in houses if h['id']=='B2367')
    p = house['poly']
    p[0] = p[-1] = [149.38,61.86]
    p[-2] = [147.42,68.75]
    return p


@lru_cache(maxsize=2)
def courses(path):
    data = json.loads(path.read_text())
    lanes = {l['id']:np.array(l['pts'])[:,:2] for l in data['lanes']}
    lo,up = lanes['LN000'],lanes['LN081']
    # 동쪽 점포 사이 → 집 뒤 굽이 → 돌담 모서리의 평평한 참 → 윗길.
    knots = [
        (151.91,52.34,3.665,0,.79),(150.71,56.,3.68,0,.82),
        (149.32,59.75,3.74,0,.74),(149.96,61.40,3.76,0,.71),
        (150.16,62.65,4.41,4,.75),(149.27,65.56,4.58,0,.78),
        (148.50,68.34,4.76,0,.77),(147.76,69.50,4.90,0,.79),
        (146.4,69.64,5.,0,.80),(*lo[12],5.14,0,.79),(*lo[21],5.32,0,.79),
        (*lo[24],5.42,0,.82),(*lo[30],6.54,7,.86),(*lo[39],9.47,17,.89),
        (*lo[45],11.56,12,.87),(124.70,62.19,13.11,9,.86),
        (123.65,62.37,13.11,0,.86),(122.82,63.18,13.11,0,.86),
        (*up[7],15.03,11,.86),(*up[13],17.24,13,.86),(*up[19],19.46,13,.86),
        (*up[26],22.01,15,.86),(124.19,76.49,23.90,11,.85),
        (123.96,77.96,24.93,6,.84),(122.56,79.82,26.62,10,.84),
        (120.62,81.83,28.49,11,.83),(119.94,82.50,29.15,4,.83),
        (119.02,83.48,29.15,0,.87)]
    return flights(knots)


def flights(knots):
    xy = np.array(knots)[:,:2]
    t = np.r_[0,np.cumsum(np.linalg.norm(np.diff(xy,axis=0),axis=1))]
    spline = CubicSpline(t,xy,bc_type='natural')
    def edge(s):
        d = spline(s,1)
        normal = d[::-1]*[1,-1]/np.linalg.norm(d)
        return spline(s)+np.outer([1,-1],normal)*np.interp(s,t,np.array(knots)[:,4])
    rows = []
    for i,(_,_,z,count,_) in enumerate(knots[1:]):
        n = count or int(np.ceil((t[i+1]-t[i])/.42))
        cuts = [edge(s) for s in np.linspace(t[i],t[i+1],n+1)]
        for j,(a,b) in enumerate(zip(cuts,cuts[1:])):
            h,k = np.linspace(knots[i][2],z,n+1)[j:j+2]
            if not Polygon([*a,*b[::-1]]).is_valid or min(np.linalg.norm(a-b,axis=1))<.07:
                raise ValueError(('역 뒤 굽이 교차',i,j,a,b))
            rows.append((a,b,h,k,bool(count)))
    return rows


@lru_cache(maxsize=2)
def profile(path):
    return sample(courses(path))


def sample(rows):
    points = []
    for a,b,h,k,_ in rows:
        for t in np.linspace(0,1,6):
            edge = a*(1-t)+b*t
            points.append([*edge.mean(0),np.linalg.norm(edge[1]-edge[0])*.5,h*(1-t)+k*t])
    x,y,width,z = np.array(points).T
    return cKDTree(np.c_[x,y]),width,z


def grade(path,name,v,tri):
    # 새 축대의 아래 끝에서 끊긴 옛 샛길과 돌담의 노출 단면을 덜어 낸다.
    if name in ('R_informal','W_ishizumi'):
        x,h,z = v[tri].mean(1).T
        cut = (x>120.65)&(x<122.92)&(z<-60.52)&(z>-63.31)&(h>12.81)&(h<16.2)
        tri = tri[~cut]
    old = name in ('R_roji','R_conc_stair','R_conc_plain')
    if not old and name not in ('W_kiso','W_kenchi','W_ishizumi','W_rc','T_ground','T_terrace','R_asphalt'):
        return v,tri
    tree,width,height = profile(path)
    if old:
        x,_,z = v[tri].mean(1).T
        ids = np.flatnonzero((x>118)&(x<153)&(z<-55)&(z>-84))
        d,i = tree.query(np.c_[x[ids],-z[ids]])
        keep = np.ones(len(tri),bool)
        keep[ids[d<width[i]+.86]] = False
        return v,tri[keep]
    x,h,z = v.T
    ids = np.flatnonzero((x>116)&(x<154)&(z<-52)&(z>-86))
    d,i = tree.query(np.c_[x[ids],-z[ids]])
    radius = .67 if name=='T_ground' else .18
    # 점포 사이의 옛 축대는 계단 옆으로 열려 있어 새 바닥 아래까지 묻는다.
    radius = np.where((x[ids]>146)&(-z[ids]>57)&(-z[ids]<71),1.08,radius)
    if name=='T_ground':
        # 서쪽 축대 앞면에 넓은 지형 삼각형이 튀어나오지 않도록 뒤채움까지 판다.
        xy = tree.data
        direction = xy[np.minimum(i+3,len(xy)-1)]-xy[np.maximum(i-3,0)]
        left = direction[:,0]*(-z[ids]-xy[i,1])-direction[:,1]*(x[ids]-xy[i,0])
        cut = (height[i]>13.48)&(height[i]<22.58)&(left>0.)
        radius = np.where(cut,1.28,radius)
    use = d<width[i]+radius
    if name=='R_asphalt':
        use &= (z[ids]<-54)&(z[ids]>-82.65)
    out = v.copy()
    out[ids[use],1] = np.minimum(h[ids[use]],height[i[use]]-.17)
    return out,tri


def area(path):
    return union_all([Polygon([*a,*b[::-1]]) for a,b,*_ in courses(path)])


def upper_banks():
    """BayLane의 두 석축 밑면. +z는 길에서 바다 쪽이고 지도 y는 북쪽이다."""
    def footprint(origin, direction, corners):
        axis = np.array(direction) / np.linalg.norm(direction)
        return Polygon(origin + np.asarray(corners) @ [axis, [axis[1], -axis[0]]])

    east = footprint([118.54, 84.34], [11.34, 12.75],
                     [(1.05, -.08), (10.65, -.08), (10.65, -1.72), (1.05, -1.72)])
    west = footprint([109.41, 72.95], [9.53, 8.57],
                     [(4.3, -3.68), (5.57, -2.07), (9.18, -2.07), (10.24, -3.55)])
    # 보행면 생성 때 한 칸(12.5 cm)을 더 물려 본편 충돌 반경 29 cm에 맞춘다.
    return east.union(west).buffer(.165)


def info(path):
    data = markers(courses(path))
    data.update(lane='bay_stairs',setback=setback(json.loads(path.read_text())['houses']))
    return data


def markers(rows):
    walk,lips = [],[]
    rails = [[],[]]
    for a,b,h,k,step in rows:
        cross = a[1]-a[0]
        cross /= np.linalg.norm(cross)
        if step:
            lips.append([*(a[0]+cross*.10),k,*(a[1]-cross*.10),k,cross[1],-cross[0]])
        if h>=5.41:
            for side in range(2):
                rails[side].append([*(a[side]+cross*(.10 if not side else -.10)),(h+k)*.5])
        walk.append([*((a+b)*.5).mean(0),k if step else (h+k)*.5])
    for side in range(2):
        rails[side].append([*(b[side]+cross*(.10 if not side else -.10)),k])
    return dict(lips=lips,rails=rails,walk=walk)


def old_border(name,tri):
    # SchoolLine12와 같은 예전 화단 받침과 뒷담. 건널목 쪽 부품은 유지한다.
    x,h,z = tri.mean(1).T
    if name=='W_kiso~v':
        return ((x>151)&(x<152)&(z<-52.3)&(z>-53.3))|((x>150.4)&(x<151.09)&(z<-61)&(z>-63.7))
    return (x>148)&(x<150.85)&(z<-61.5)&(z>-66)


def pads(path):
    rows = courses(path)
    yield from east_climb.slabs(rows,depth=5.2)
    # 집과 길 사이의 틈은 길보다 낮은 좁은 기초로 메운다. 보행 지도에는 넣지 않는다.
    for side in (0,1):
        def section(edge):
            center = edge[side]
            out = center-edge[1-side]
            out /= np.linalg.norm(out)
            width = .18 if 147.2<center[0]<149.5 and center[1]>68.2 else .42
            if 123<center[0]<125 and center[1]<64:
                width = .15
            return center+np.outer([width,-.045] if side==0 else [-.045,width],out)
        for a,b,h,k,step in rows:
            if 5.41<h<12.9 or 14.<h<23.:
                continue
            f,g = section(a),section(b)
            if not Polygon([*f,*g[::-1]]).is_valid:
                continue
            yield from east_climb.slabs([(f,g,h-.088,k-.088,step)],depth=2.4)


def bank(path):
    from piano_lane import soil
    from north_loop import stone_faces
    tree,width,height = profile(path)
    x,y = np.meshgrid(np.arange(115.,154.,.18),np.arange(52.,84.,.18))
    d,i = tree.query(np.c_[x.ravel(),y.ravel()])
    gap = np.maximum(0.,d-width[i])
    z = height[i]-.33-.84*gap-1.5*np.maximum(0.,gap-1.65)
    z = z.reshape(x.shape)
    z = np.minimum(z,np.interp(y,[52,60,66,72,82],[3.34,3.43,5.1,5.2,5.2])+np.maximum(0.,137.-x)*1.48)
    z = np.maximum(z,2.95-np.maximum.reduce([143.-x,x-152.,55.-y,y-72.,np.zeros_like(x)]))
    yield soil(x,y,z)
    rows = courses(path)
    for side in (0,1):
        wall = []
        for a,_,h,k,step in rows:
            if h<4.38:
                continue
            normal = a[side]-a[1-side]
            normal /= np.linalg.norm(normal)
            def point(offset,level):
                x,y = a[side]+normal*offset
                return [x,level,-y]
            wall.append([point(-.06,h-5.45),point(-.06,h-.055),point(.075,h-.055),point(.1,h-5.45)])
        yield from stone_faces(np.array(wall)[::1 if side==0 else -1])


def garden(path,terrain,world,scatter):
    from shapely import box
    rows = courses(path.with_name("world_v11.json"))
    line = LineString([a.mean(0) for a,b,h,k,_ in rows if 6.<h<24.5])
    beds = line.buffer(6.9).difference(line.buffer(1.21))
    # 절개면 뒤 가파른 삼각형에는 풀을 심지 않는다. 축대 위 식물은 갓돌 높이에 맞춘다.
    west = LineString([a.mean(0) for a,b,h,k,_ in rows if 13.35<h<22.8])
    beds = beds.difference(west.buffer(2.58,single_sided=True))
    closed = [Polygon(h['poly']).buffer(.55) for h in world['houses'] if beds.intersects(Polygon(h['poly']))]
    beds = beds.difference(union_all(closed))
    pos,tri = next((p,t) for k,_,p,_,_,t in terrain if k=='T_ground')
    x,_,z = pos[tri].mean(1).T
    q = pos[tri[(x>113)&(x<143)&(z<-54)&(z>-83)]]
    trees = json.loads(path.read_text())
    scatter(q,box(100,40,160,100).difference(beds),np.random.default_rng(811),trees,'역 뒤 해협 계단',.045)
    path.write_text(json.dumps(trees,separators=(',',':')))
