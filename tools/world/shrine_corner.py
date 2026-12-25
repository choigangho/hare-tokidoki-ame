"""신사 북동쪽 모퉁이와 동쪽 골목(ShrineCorner.gd). N036·N035·N034.
GateLane.gd의 낮춘 길을 그대로 이어 모퉁이를 돌고, 북쪽 윗길(LN004)은 열다섯 단으로 오른다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy,distance,points

NORTH = [(304.80,246.85),(306.0,247.72),(306.85,248.00),(308.35,248.20),(309.75,248.40),(311.25,248.80),(312.65,249.20),(314.15,249.60),(315.55,250.00),(317.05,250.50),(318.45,250.90),(319.95,251.30),(321.35,251.70)]
SOUTH = [(304.95,243.90),(305.88,245.22),(313.57,247.06),(314.65,248.00),(316.05,248.65),(317.55,249.15),(318.95,249.60),(320.45,250.00),(321.85,250.40)]
AREA = Polygon([(302.6,244.1),(302.7,245.3),(303.2,246.2),*NORTH,*SOUTH[::-1]])
LEVEL_X,LEVEL_Z = [304.,306.,314.,318.,321.8],[23.05,23.08,23.20,23.42,23.60]
FOOT = np.array([304.236,246.509]); UP = np.array([-.42,.9075]); SIDE = np.array([.9075,.42])
COUNT,RUN,LOW,TOP = 12,.275,23.06,25.93
HALF,END = .55,COUNT*RUN
STAIR = Polygon([FOOT+a*SIDE+b*UP for a,b in [(-.98,-.12),(.98,-.12),(.98,END+.02),(-.98,END+.02)]])

# 새 석축 자리에 겹쳐 삐져나오는 옛 옹벽 조각을 걷을 범위
OLD = LineString([(301.95,239.5),(302.0,241.2),(302.2,243.2),(302.6,245.3),(303.1,246.1),(301.75,249.2)]).buffer(.62).union(LineString(NORTH).buffer(1.3)).union(STAIR.buffer(.5))


def clear(name,pos,tri):
    if not (name.startswith('W_') or name=='T_terrace') or not len(tri):
        return tri
    q = pos[tri]; m = q.mean(1)
    old = contains_xy(OLD,m[:,0],-m[:,2])&(m[:,1]>21.)&(m[:,1]<28.)
    if name=='T_terrace':   # 집터는 옆면만
        old &= np.ptp(q[...,1],1)>.2
    return tri[~old]


# 텃밭 위 긴 집(B2099). 항공사진에는 앞벽이 석축에서 2.5m쯤 물러나 있고, 골목 사진(N034~N036)에는 울타리 너머로 보이지 않는다.
LONG = Polygon([(334.66,258.62),(331.22,257.48),(331.47,256.99),(327.17,255.6),(326.92,256.21),(322.37,254.69),(322.75,253.59),(315.26,251.18),(314.88,252.16),(311.93,251.15),(312.18,250.54),(306.28,248.64),(303.08,259.77),(331.35,268.9)])
LONG_BACK,LONG_DEEP = 1.6,11.2


def set_back(groups):
    """긴 집을 앞벽부터 1.6m 물리고 키를 낮춘다. 뒷벽은 제자리다. 화분·우편함 모양 검사가 끝난 뒤 한꺼번에 옮긴다."""
    zone = LONG.buffer(.95,join_style=2); v = np.array([-.332,.943]); count = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            x,high,y = verts[:,0],verts[:,1],-verts[:,2]
            ours = contains_xy(zone,x,y)&(high>24.9)
            if not ours.any():
                continue
            d = (np.stack([x,y],1)-[306.28,248.64])@v
            move = np.where(d>0,LONG_BACK*(1-np.clip(d/LONG_DEEP,0,1)),LONG_BACK)
            tall = np.where(high<26,high,np.where(high<28.74,26+(high-26)*.80,28.192+(high-28.74)*.60))
            verts = verts.copy(); count += int(ours.sum())
            verts[ours,0] += (move*v[0])[ours]; verts[ours,2] -= (move*v[1])[ours]; verts[ours,1] = tall[ours]
            parts[k] = verts,index
    print('[town12] 텃밭 위 긴 집을 물리고 낮춤',count,'점')


# 긴 집의 서쪽 끝채. 사진(N037)에는 높은 이층이 아니라 붉은 함석을 인 낮은 흰 회벽집이다. CornerEast.gd의 rust_house가 새로 짓는다.
ANNEX_LONG,ANNEX_DEEP = 6.5,14.2


def annex(groups):
    """긴 집을 물리고 낮춘 뒤에, 서쪽 끝채에 온전히 든 면을 걷는다."""
    u,v = np.array([.943,.332]),np.array([-.332,.943]); count = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            e = np.stack([verts[:,0],-verts[:,2]],1)-[306.28,248.64]; a,b = e@u,e@v
            ours = (a>-1.4)&(a<ANNEX_LONG)&(b>-1.2)&(b<ANNEX_DEEP)&(verts[:,1]>24.4)
            tri = np.asarray(index).reshape(-1,3); gone = ours[tri].all(1)
            if gone.any():
                count += int(gone.sum()); parts[k] = verts,tri[~gone].ravel()
    print('[town12] 긴 집의 서쪽 끝채를 걷음',count,'면')


# 긴 집 뒤의 시멘트집. 사진(N037)에서는 긴 집 용마루 위로 뒷산 나무만 보이므로 맨 위층을 던다.
BEHIND = Polygon([(304.2,262.1),(315.7,265.4),(313.3,273.6),(306.,271.6),(307.1,267.8),(304.1,267.),(304.5,265.7),(303.3,265.3)])
FLOOR_LOW,FLOOR_HIGH = 32.8,35.3


def drop_floor(groups):
    """뒷집의 맨 위층을 덜고 처마와 지붕을 한 층 내린다."""
    zone = BEHIND.buffer(1.0,join_style=2); count = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            high = verts[:,1]; ours = contains_xy(zone,verts[:,0],-verts[:,2])&(high>FLOOR_LOW+.05)
            if not ours.any():
                continue
            tri = np.asarray(index).reshape(-1,3); gone = (ours&(high<FLOOR_HIGH))[tri].all(1)
            verts = verts.copy(); count += int(gone.sum())
            verts[ours,1] = np.where(high<FLOOR_HIGH,FLOOR_LOW,high-2.8)[ours]
            parts[k] = verts,tri[~gone].ravel()
    print('[town12] 긴 집 뒤 시멘트집의 맨 위층을 덞',count,'면')


# 길모퉁이 붉은 집과 널집(B2107). 사진(N036·N037)에는 앞벽이 길에서 2m쯤 물러난 낮은 단층이다. 지붕은 ShrineCorner.gd와 GateLane.gd가 새로 얹는다.
SHED = Polygon([(315.12,240.13),(305.89,238.08),(305.12,241.51),(306.6,241.89),(305.82,245.19),(313.57,246.99)])
SHED_NEXT = Polygon([(317.94,229.36),(313.15,228.21),(313.28,227.47),(307.99,226.31),(305.28,237.95),(315.49,240.26)])
SHED_BACK,SHED_DEEP,SHED_EAVE = 1.97,9.3,26.3


def pieces(verts,index,zone):
    """이어진 덩어리마다 번호를 매기고, 덩어리가 통째로 zone 안인지와 옆집보다 붉은 집에 가까운 정도(음수면 붉은 집)를 돌려준다."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    x,y = verts[:,0],-verts[:,2]
    _,weld = np.unique(verts[:,:3].round(3),axis=0,return_inverse=True); weld = weld.ravel()
    tri = weld[np.asarray(index).reshape(-1,3)]
    a,b = tri[:,[0,1]].ravel(),tri[:,[1,2]].ravel()
    label = connected_components(coo_matrix((np.ones(len(a)),(a,b)),shape=(weld.max()+1,)*2),directed=False)[1][weld]
    total = np.bincount(label); p = points(x,y)
    return label,np.bincount(label,contains_xy(zone,x,y),len(total))>=total,np.bincount(label,distance(SHED,p)-distance(SHED_NEXT,p))


def shrink(groups):
    """붉은 집을 물리고 이층을 눌러 없앤다. 옆집(B2108)에 걸친 조각은 덩어리째 가려 둔다."""
    zone = SHED.buffer(1.0,join_style=2); near = SHED.buffer(3.); u,w = np.array([.219,-.976]),np.array([.976,.219]); count = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            x,y = verts[:,0],-verts[:,2]
            if not contains_xy(near,x,y).any():
                continue
            label,inside,lean = pieces(verts,index,zone)
            ours = (inside&(lean<=0))[label]
            if not ours.any():
                continue
            e = np.stack([x,y],1)-[305.12,241.51]; d = e@w; front = np.where(e@u>-.02,0.,1.5)
            move = SHED_BACK*(1-np.clip((d-front)/(SHED_DEEP-front),0,1)); high = verts[:,1]
            verts = verts.copy(); count += int(ours.sum())
            verts[ours,0] += (move*w[0])[ours]; verts[ours,2] -= (move*w[1])[ours]
            verts[ours,1] = np.where(high>SHED_EAVE,SHED_EAVE+(high-SHED_EAVE)*.09,high)[ours]
            parts[k] = verts,index
    print('[town12] 모퉁이 붉은 집을 물리고 낮춤',count,'점')


# 남쪽 옆집(B2108). 사진(N037)에는 이층의 북쪽 벽이 3.2m 남쪽에 있고, 그 앞은 붉은 함석을 인 낮은 덧지붕이다(GateLane.gd balcony_bay).
NEXT_BACK,NEXT_FRONT,NEXT_DEEP = 3.2,1.0,8.2


def retreat(groups):
    """옆집의 북쪽 벽을 남쪽으로 물린다. 골목 쪽과 남쪽 벽은 제자리다."""
    zone = SHED_NEXT.buffer(1.0,join_style=2); near = SHED_NEXT.buffer(3.); v = np.array([.227,-.974]); count = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            x,y = verts[:,0],-verts[:,2]
            if not contains_xy(near,x,y).any():
                continue
            label,inside,lean = pieces(verts,index,zone)
            ours = (inside&(lean>0))[label]
            if not ours.any():
                continue
            d = (np.stack([x,y],1)-[305.28,237.95])@v
            move = NEXT_BACK*(1-np.clip((d-NEXT_FRONT)/(NEXT_DEEP-NEXT_FRONT),0,1))
            verts = verts.copy(); count += int(ours.sum())
            verts[ours,0] += (move*v[0])[ours]; verts[ours,2] -= (move*v[1])[ours]
            parts[k] = verts,index
    # 붉은 집의 옛 이층 처마에서 떨어져 남은 조각. 지붕을 낮춘 뒤라 27.5m 위에는 아무것도 없어야 한다.
    lot = SHED.buffer(.9,join_style=2); left = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            high = contains_xy(lot,verts[:,0],-verts[:,2])&(verts[:,1]>27.5)
            if high.any():
                tri = np.asarray(index).reshape(-1,3); gone = high[tri].all(1)
                left += int(gone.sum()); parts[k] = verts,tri[~gone].ravel()
    print('[town12] 널집 남쪽 옆집의 북쪽 벽을 물림',count,'점, 허공에 남은 처마',left,'면 정리')


# 물러난 자리에 생긴 시멘트 마당. 옛 집터 턱과 계단이 여기 솟아 있었다.
YARD = Polygon([(304.55,238.3),(304.55,242.6),(304.62,244.35),(305.75,245.05),(307.75,245.55),(308.7,242.0),(307.1,238.5)])


def yard(groups):
    """마당 위로 솟은 옛 집터 턱·계단·돌벽을 걷는다. 바닥은 ShrineCorner.gd가 새로 깐다."""
    count = 0
    for parts in groups.values():
        for k,(verts,index) in enumerate(parts):
            tri = np.asarray(index).reshape(-1,3); q = verts[tri][...,:3]; m = q.mean(1)
            gone = contains_xy(YARD,m[:,0],-m[:,2])&(q[...,1].max(1)>23.0)&(m[:,1]>22.4)&(m[:,1]<27.)
            gone |= contains_xy(YARD.buffer(.4),m[:,0],-m[:,2])&(q[...,1].min(1)>24.)&(m[:,1]<27.)
            if gone.any():
                count += int(gone.sum()); parts[k] = verts,tri[~gone].ravel()
    print('[town12] 붉은 집 앞마당의 옛 턱',count,'면 정리')


def height(x):
    return np.interp(x,LEVEL_X,LEVEL_Z)


def paving(z,mask,x0,y0,scale):
    left,low = 300,242
    iy,ix = np.indices((13*scale,23*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    zone = contains_xy(AREA.buffer(.02),x,y)
    z[iy[zone],ix[zone]] = height(x[zone]); mask[iy[zone],ix[zone]] = False
    shut = contains_xy(LineString(NORTH).buffer(.18),x,y)&(x>304.9)
    shut |= contains_xy(LineString(SOUTH[1:3]).buffer(.22),x,y)|contains_xy(LineString(SOUTH[3:]).buffer(.12),x,y)
    e = np.stack([x,y],-1)-FOOT; a,b = e@SIDE,e@UP
    shut |= (abs(a)<1.15)&(b>.0)&(b<END)
    mask[iy[shut],ix[shut]] = True
    level = np.full(x.shape,np.nan)
    climb = (abs(a)<HALF-.06)&(b>-.3)&(b<END+.45)
    level[climb] = LOW+(TOP-LOW)/COUNT*np.clip(np.floor(b[climb]/RUN)+1,0,COUNT)
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(36)
    zone = AREA.buffer(.3).union(STAIR.buffer(.3))
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    way = LineString(NORTH[1:])
    for t in np.arange(.5,way.length,.9):
        if rng.random()<.5:
            x,y = np.array(way.interpolate(t).coords[0])+[.10,-.34]
            keep.append([str(rng.choice(['fern','sedge'])),*np.round([x,height(x)-.03,-y,rng.uniform(.22,.42),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 신사 북동쪽 골목의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
