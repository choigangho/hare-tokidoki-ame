"""학교 앞 큰 계단 밑의 찻길(SchoolRoad.gd). N172, 옆으로 N169·N179·N180·N189.
계단을 받치는 석축을 바깥으로 세우고 그 앞까지 차도를 넓힌다. 남쪽은 흰 집 밑의 낮은 옹벽과 검은 난간이다.
점은 (x, 북쪽 y). 석축 밑변과 낮은 옹벽 앞면은 사진 방위로 잡은 추정이다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

# 석축 밑변. 서쪽 끝은 x<230 구역의 석축(SchoolLaneBank.gd) 끝과 만난다.
STONE = [(227.95,130.80),(229.5,130.42),(231.6,129.98),(233.5,129.80),(236.4,129.76),(238.95,129.74)]
# 흰 집 밑 낮은 옹벽의 앞면
LOW = [(234.04,125.99),(231.9,125.85),(229.4,126.45),(227.4,126.75)]
ROAD_X = [227.2,228.,228.8,229.6,230.4,231.2,232.,232.8,233.6,234.4,235.2,236.,236.8,238.4,239.2,240.5]
ROAD_Z = [12.45,12.34,12.22,12.08,11.96,11.81,11.69,11.58,11.44,11.32,11.22,11.14,11.09,11.09,11.05,11.08]
BANK = Polygon([(227.95,130.2),(231.4,129.),(234.6,128.4),(239.4,128.4),(239.4,130.16),(233.5,130.16),(231.75,130.45),(229.6,130.86),(227.95,131.2)])
# 학교 옆 타일 길(N129) 양쪽의 새 석축 자리. 뒤로 누운 돌면 앞에 남는 옛 돌담과 흙을 걷는다.
LANE = Polygon([(238.55,155.3),(238.55,158.),(238.6,161.),(238.75,164.),(239.0,167.),(239.3,170.),(243.6,169.7),(243.65,168.5),(243.8,163.),(243.8,157.),(243.1,156.6),(242.4,155.6),(242.5,154.4),(243.1,153.55),(243.5,153.2),(243.5,150.8),(242.95,150.3),(244.75,138.9),(243.6,138.35),(242.1,138.35),(240.6,138.4),(240.7,143.),(240.2,147.),(239.9,150.),(239.2,153.4),(239.1,155.25)])
MOUTH = LineString([(243.2,153.65),(242.5,154.4),(242.25,155.6),(242.15,157.2)])
# 흰 집 북쪽 끝이 서 있던 자리. 새 낮은 옹벽 앞뒤에 남은 옛 기초와 단을 걷는다.
YARD = Polygon([(226.9,126.9),(227.4,127.35),(229.5,127.3),(232.,126.7),(234.1,126.4),(234.1,125.0),(229.6,125.0),(227.2,125.9)])
STUB = Polygon([(227.9,127.),(228.6,127.),(228.6,127.7),(227.9,127.7)])
FACE = LineString(STONE)
FOOT = LineString(LOW)


def level(x,y):
    return np.interp(x,ROAD_X,ROAD_Z)+.045*(np.asarray(y)-129.)


def cut(name,pos,normal,uv,tri):
    """옛 낮은 돌담과 풀 비탈을 걷어 낸다. 찻길 면은 그대로 둔다."""
    import school_pass
    if name.startswith(('T_','W_','R_')):
        pos,normal,uv,tri = school_pass.cut(name,pos,normal,uv,tri,LANE)
    if name not in ('T_ground','T_terrace','W_ishizumi','W_kiso','W_rc','W_kenchi'):
        return pos,normal,uv,tri
    pos,normal,uv,tri = school_pass.cut(name,pos,normal,uv,tri,BANK)
    pos,normal,uv,tri = school_pass.cut(name,pos,normal,uv,tri,YARD)
    # 찻길 가운데로 튀어나온 옛 돌 조각.
    return school_pass.cut(name,pos,normal,uv,tri,STUB) if name.startswith('W_') else (pos,normal,uv,tri)


def surface(rows):
    p = np.array(rows,float); n = p.shape[1]; q = p.reshape(-1,3)
    i = (np.arange(p.shape[0]-1)[:,None]*n+np.arange(n-1)).ravel()
    tri = np.concatenate([np.stack([i,i+n,i+1],1),np.stack([i+1,i+n,i+n+1],1)])
    a,b,c = q[tri].transpose(1,0,2); up = np.cross(b-a,c-a)[:,1]
    tri[up<0] = tri[up<0][:,::-1]
    return q,tri


def road():
    """옛 찻길 가장자리와 새 석축·낮은 옹벽 사이의 아스팔트."""
    for line,near,far in ((FACE,-1.75,.12),(FOOT,.95,.38)):
        rows = []
        for t in np.linspace(0,line.length,int(line.length/.4)+1):
            x,y = line.interpolate(t).coords[0]
            row = []
            # 광장의 돌 포장과 만나는 동쪽 끝에서는 석축 발치만 덮는다.
            edge = near+max(0,x-236.4)*.55 if near<0 else near
            for off in np.linspace(edge,far,7):
                v = y+off; h = level(x,v)+.008
                # 안쪽 끝은 원래 길 밑으로 숨긴다.
                h -= .05*np.clip(1-abs(off-edge)/.3,0,1)
                row.append((x,h,-v))
            rows.append(row)
        p,tri = surface(rows)
        gap = np.array([line.distance(__import__('shapely').Point(a,-c)) for a,_,c in p])
        # UV.y -512는 차도 재질 표식이다(descent.asphalt_uv).
        yield 'R_asphalt',[.47,.46,.445],p.astype('f'),np.tile([0,1,0],(len(p),1)).astype('f'),np.column_stack([np.clip(gap+.35,.1,3.),np.full(len(p),-512.)]).astype('f'),tri.astype('<u4')


def paving(z,mask,x0,y0,scale):
    left,low = 226,124
    iy,ix = np.indices((8*scale,15*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    north = np.interp(x,*np.array(STONE).T); south = np.interp(x,*np.array(LOW)[::-1].T)
    span = (x>=227.95)&(x<=238.95)
    open_ = span&(y<north-.10)&(y>128.8)
    open_ |= (x>227.6)&(x<234.0)&(y>south+.42)&(y<127.4)
    z[iy[open_],ix[open_]] = level(x[open_],y[open_]); mask[iy[open_],ix[open_]] = False
    shut = span&(y>=north-.10)&(y<130.16+np.clip((233.5-x)*.17,0,.75))
    shut |= contains_xy(FOOT.buffer(.40),x,y)
    mask[iy[shut],ix[shut]] = True
    # 학교 옆길 어귀의 새 돌면
    left,low = 241,153
    iy,ix = np.indices((5*scale,3*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    shut = contains_xy(MOUTH.buffer(.16),ix/scale+x0,iy/scale+y0); mask[iy[shut],ix[shut]] = True


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(172)
    zone = BANK.buffer(.25).union(FOOT.buffer(1.2))
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    # 석축 위 좁은 화단
    for t in np.arange(.5,3.7,.42):
        x,y = np.array(FACE.interpolate(t).coords[0])+rng.normal(0,.05,2)+[.02,.62]
        keep.append([['sedge','fern'][int(rng.integers(2))],*np.round([x,14.12,-y,rng.uniform(.3,.5),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 큰 계단 밑 찻길의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
