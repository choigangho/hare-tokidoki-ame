"""B2256의 아래층 가게와 삼거리를 잇는 돌담길. 길이 s는 서쪽 집 모서리부터 잰다."""
import numpy as np
import east_climb

ORIGIN = np.array([7.06,121.14])
AXIS = np.array([18.39,-13.32])
AXIS /= np.linalg.norm(AXIS)
FRONT = AXIS[::-1]*[1,-1]
BASE,TOP = 28.46,32.17
FOOT,HEAD = 28.08,22.62
LEVELS = np.linspace(BASE,TOP,22)
STATIONS = np.linspace(FOOT,HEAD,22)


def xy(s,d):
    return ORIGIN+AXIS*s+FRONT*d


def point(s,d,h):
    return [*xy(s,d),h]


def edge(s,lo=.26,hi=2.03):
    return np.array([xy(s,lo),xy(s,hi)])


def rows():
    out = [(edge(29.53,.26,2.84),edge(FOOT,.26,2.84),BASE,BASE,False)]
    for a,b,h,k in zip(STATIONS,STATIONS[1:],LEVELS,LEVELS[1:]):
        out.append((edge(a),edge(b),h,k,True))
    walk = np.linspace(HEAD,2,18)
    for a,b in zip(walk,walk[1:]):
        out.append((edge(a,-.013),edge(b,-.013),TOP,TOP,False))
    # 끝은 LN097 오른쪽 난간을 넘지 않게 계단과 평행하게 자른다.
    out.append((edge(2,-.013),np.array([xy(-.22,-.013),xy(1.26,2.03)]),TOP,TOP,False))
    return out


def pads():
    from north_loop import stone_faces
    yield from east_climb.slabs(rows(),depth=4.4)
    # 돌담 앞면과 갓돌은 비탈이 꺾이는 곳부터 디딤판과 같은 경사를 쓴다.
    def section(s,d,h,forward):
        def at(offset,z):
            p = xy(s,d+offset*forward)
            return [p[0],z,-p[1]]
        return [at(.01,27.56),at(.01,h-.106),at(-.157,h-.106),at(-.157,27.56)]
    yield from stone_faces(np.array([section(s,2.09,h,1) for s,h in [(FOOT,BASE+.15),(HEAD,TOP),(1.26,TOP)]]))
    # 계단 안쪽 절토면은 옆집 마당을 받치는 높은 벽으로 닫는다.
    yield from stone_faces(np.array([section(s,.273,h,1) for s,h in
                                    [(29.62,30.71),(27.25,31.74),(HEAD,31.79)]]))
    # 두 계단 사이의 벽은 LN145 바깥쪽 경사를 넘지 않는다.
    strip = []
    for d,top in [(.18,30.55),(.88,30.04),(1.85,29.55),(2.64,28.84)]:
        def side(s,z):
            x,y = xy(s,d)
            return [x,z,-y]
        strip.append([side(29.47,27.6),side(29.47,top),side(29.58+.138*d,top),side(29.58+.138*d,27.6)])
    yield from stone_faces(np.array(strip)[::-1])
    # 서쪽 끝에서 아래쪽 계단으로 내려다보이는 옆면.
    end = []
    for s,d in [(-.22,-.013),(1.26,2.03)]:
        x,y = xy(s,d)
        end.append([[6.63,28.31,-y],[6.63,TOP-.08,-y],[6.89,TOP-.08,-y],[6.89,28.31,-y]])
    yield from stone_faces(np.array(end)[::-1])
    # 앞벽과 잡석 옆벽이 만나는 마구리.
    yield from stone_faces(np.array([section(s,2.09,TOP,1) for s in [1.26,1.04]]))
    # 돌담 아래 갓길은 삼거리부터 서쪽 계단까지 아스팔트 가장자리에 맞춘다.
    s = np.linspace(28.13,1.18,46)
    h = np.interp(s,[1.18,2.51,5.55,8.58,11.61,14.65,17.69,20.73,23.76,26.79,28.13],
                  [29.09,29.11,29.14,29.06,28.89,28.69,28.49,28.36,28.34,28.39,28.43])
    curb = [edge(x,1.96,2.76) for x in s]
    yield from east_climb.slabs([(a,b,z-.036,k-.036,False) for a,b,z,k in
                                zip(curb,curb[1:],h,h[1:])],depth=.54)


def cut(name,v,n,u,t,clip):
    if name not in ('W_ishizumi','W_kiso','W_kenchi','T_terrace','T_ground'):
        return v,n,u,t
    # 보행 띠 안에 남은 축대와 비탈을 가게 방향으로 회전한 좌표에서 자른다.
    local = v.copy()
    basis = np.array([AXIS,-FRONT])
    local[:,::2] = (v[:,::2]*[1,-1]-ORIGIN)@basis.T
    pos,n,u,t = clip(local,n,u,t,[(22.64,29.54,.138,2.71),(1.04,28.1,1.863,3.01)])
    if len(pos)>len(v):
        pos[len(v):,::2] = (pos[len(v):,::2]@basis+ORIGIN)*[1,-1]
    pos[:len(v)] = v
    return pos,n,u,t


def info():
    lips,walk = [],[]
    for a,b,h,k,step in rows():
        if step:
            lips.append([*(a[0]+FRONT*.11),k,*(a[1]-FRONT*.11),k,*(-AXIS)])
        walk.append([*((a+b)*.5).mean(0),k])
    inner = [point(s,.371,h) for s,h in zip(STATIONS,LEVELS)]
    outer = [point(s,1.925,h) for s,h in zip(STATIONS,LEVELS)]
    outer.extend(point(s,1.925,TOP) for s in np.linspace(HEAD,1.31,17)[1:])
    outer.extend([point(.65,1.04,TOP),point(-.045,.08,TOP)])
    return dict(lane='shop_walk',rails=[inner,outer],lips=lips,shop_walk=walk)


def verge(path,terrain,world,scatter):
    import json
    from shapely import LineString,Polygon,unary_union
    trees = json.loads(path.read_text())
    # 옛 절토면의 관목은 계단 안쪽에 뜨므로 제외한다.
    p = np.array([[x,-z] for _,x,_,z,_,_ in trees])-ORIGIN
    s,d = p@AXIS,p@FRONT
    inside = (s>22.6)&(s<29.6)&(d>.12)&(d<2.84)
    trees = [r for r,remove in zip(trees,inside) if not remove]
    bed = Polygon([xy(-7,4.4),xy(28.1,4.45),xy(27,9.1),xy(2,11),xy(-7,9.4)])
    roads = [LineString(np.array(r['pts'])[:,:2]).buffer(r['w']*.5+.23) for r in world['roads']]
    houses = [Polygon(r['poly']).buffer(.4) for r in world['houses']]
    closed = [p for p in roads+houses if bed.intersects(p)]
    patch = bed.difference(unary_union(closed))
    exclude = Polygon([(-25,60),(60,60),(60,140),(-25,140)]).difference(patch)
    pos,t = next((v,t) for k,_,v,_,_,t in terrain if k=='T_ground')
    x,h,z = pos[t].mean(1).T
    q = pos[t[(x>-15)&(x<36)&(z<-88)&(z>-126)&(h>22)]]
    scatter(q,exclude,np.random.default_rng(225621),trees,'가게 아래 녹나무 비탈',.014)
    path.write_text(json.dumps(trees,separators=(',',':')))
