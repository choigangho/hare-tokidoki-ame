"""신사 뒷길(ShrineBack.gd). N022와, 동쪽 사거리에서 보이는 석축 끝(N026)."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

import gate_lane

BANK = [(303.30,250.35),(302.80,252.0),(302.35,253.8),(301.95,255.5),(301.60,257.0),(301.05,258.8)]
WALL = [(305.95,249.0),(303.15,259.4)]
SOIL = Polygon([*BANK,*WALL[::-1]])
END = [(346.6,258.25),(347.35,258.5),(347.95,259.3),(347.75,260.6),(347.35,262.2)]
ENDCUT = Polygon([*END[1:4],(348.35,260.7),(348.75,259.0),(348.35,258.1)])
FACES = [((303.08,259.77),(.276,-.961),(-.961,-.276),11.58,1.1)]
LANDING = Polygon([(299.3,255.6),(301.45,255.6),(301.45,256.87),(299.3,256.87)])
EAST = [((348.75,256.19),(-.007,-1.),(1.,-.007),4.3,1.0)]


def clear(name,pos,tri):
    tri = gate_lane.clear(name,pos,gate_lane.clear(name,pos,tri,FACES,31.2),EAST)
    if (name.startswith('W_') or name=='T_terrace') and len(tri):
        q = pos[tri]; m = q.mean(1)
        old = contains_xy(ENDCUT.buffer(.35),m[:,0],-m[:,2])&(m[:,1]>22.)&(m[:,1]<27.)
        tri = tri[~(old&(np.ptp(q[...,1],1)>.2))]
    if name.startswith(('W_','T_')) and len(tri):
        # 돌계단 왼쪽 석축 앞에 홀로 서 있던 얇은 돌판
        q = pos[tri]
        u = np.array([.9733,-.2297]); d = np.stack([q[...,0]-295.49,-q[...,2]-259.80],-1)
        along,off = d@u,d@np.array([.2297,.9733])
        slab = ((abs(off)<.04)&(along>-.05)&(along<1.8)&(q[...,1]>25.7)&(q[...,1]<29.6)).all(1)
        if slab.any(): print('[town12] 돌계단 옆 돌판',name,int(slab.sum()))
        tri = tri[~slab]
    if len(tri):
        # 돌계단 맨 아래 단에 비스듬히 얹힌 판. 비탈 바닥(26.43)이 첫 단까지 이어지므로 뺀다.
        q = pos[tri]
        lid = (contains_xy(LANDING,q[...,0],-q[...,2])&(q[...,1]>25.95)&(q[...,1]<26.48)).all(1)&(q[...,1].max(1)>26.455)
        if lid.any(): print('[town12] 돌계단 밑 세모 판',name,int(lid.sum()))
        tri = tri[~lid]
    return tri


def paving(z,mask,x0,y0,scale):
    left,low = 299,248
    iy,ix = np.indices((14*scale,8*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    x,y = ix/scale+x0,iy/scale+y0
    shut = contains_xy(LineString(BANK).buffer(.14).union(SOIL),x,y)
    mask[iy[shut],ix[shut]] = True


def plants(path):
    rows = json.loads(path.read_text()); rng = np.random.default_rng(22)
    keep = [r for r in rows if not contains_xy(SOIL.buffer(.3).union(ENDCUT.buffer(.4)),r[1],-r[3])]
    front,back = LineString(BANK),LineString(WALL)
    # 앞에는 늘어지는 풀. 떨기와 조릿대는 ShrineBack.gd가 따로 만든다. 수국과 고사리는 N022 사진에 없어 심지 않는다.
    for t in np.arange(.03,.98,.045):
        a,b = np.array(front.interpolate(t,True).coords[0]),np.array(back.interpolate(t,True).coords[0])
        for f,kinds,size in ((.22,('fern','sedge','ajisai'),(.5,.95)),(.42,('ajisai','fern','shrub'),(.6,1.0)),(.68,('shrub','shrub','ajisai'),(.9,1.35))):
            x,y = a+(b-a)*(f+rng.uniform(-.07,.07))
            row = [str(rng.choice(kinds)),*np.round([x,27.05+.55*f+rng.uniform(-.06,.02),-y,rng.uniform(*size),rng.uniform(-3,3)],3).tolist()]
            if row[0]=='sedge':
                keep.append(row)
    print('[town12] 신사 뒷길의 풀과 떨기',len(keep)-len(rows),'포기 증가')
    path.write_text(json.dumps(keep,separators=(',',':')))
