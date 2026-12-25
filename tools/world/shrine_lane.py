"""참배 돌계단 위에서 동쪽으로 갈라지는 골목(ShrineLane.gd). N096·N091·N086.
s는 널벽 집 B2485의 북서 모서리에서 동쪽으로, d는 북쪽 석축 쪽으로 잰다. 가운데가 솟았던 길을 완만하게 고른다."""
import json
import numpy as np
from shapely import LineString,Polygon,contains_xy

AT = np.array([285.14,181.28]); U = np.array([.91,.4147]); N = np.array([-.4147,.91])
RISE_S,RISE_Z = [-3.4,0.,10.,13.,16.4],[18.72,19.00,19.42,19.46,19.52]
# 걸을 수 있는 폭. 계단이 서는 동쪽에서는 낮은 집 쪽으로 붙는다.
# s 2.7~10은 벽이 60cm 물러서 있어 그 앞까지 들어간다(LaneRow.gd).
SIDE_S,SOUTH,NORTH = [-3.4,0.,2.90,3.10,9.9,10.47,10.6,12.6,15.1,16.7],[.53,.63,.63,.04,.02,-.06,-.10,-.20,-.60,-.80],[1.97,2.07,2.06,2.06,2.03,2.03,.92,.92,.92,.92]
FOOT,COUNT,RUN = 10.75,6,.26
LANDING,GATE = 20.30,13.45


def spot(s,d):
    return AT+s*U+d*N


AREA = Polygon([spot(*p) for p in [(-3.35,.03),(0.,.0),(9.9,-.02),(10.2,-.65),(13.,-1.1),(16.4,-1.35),(16.4,2.42),(.35,2.42),(-.4,2.5),(-2.5,2.5),(-3.35,2.2)]])
HOUSE = Polygon([(306.9,177.3),(289.9,170.8),(285.1,181.3),(294.2,185.3),(294.6,184.6),(303.1,187.2)])


def raze(parts):
    """헐린 B2485의 옥상 난간과 벽에 붙은 기기. 벽과 지붕은 뒤에서 걷지만 이것들은 먼저 다른 모양으로 바뀌어 허공에 남았다."""
    zone = HOUSE.buffer(1.).union(Polygon([(312.4,181.4),(311.4,181.2),(311.8,179.5),(307.5,178.2),(303.9,187.4),(310.3,188.7)]).buffer(1.))
    for i,(k,rgb,p,n,uv,t) in enumerate(parts):
        size = {'H_ac':30}.get(k,6)
        if k not in ('H_parapet','H_parapet_cap','H_meter','H_ac','H_frame','H_gutter') or not len(t) or t.size%size:
            continue
        q = t.reshape(-1,size); v = p[q]
        gone = contains_xy(zone,v[...,0],-v[...,2]).all(1)&(v[...,1]>18.).all(1)
        if gone.any():
            parts[i] = k,rgb,p,n,uv,q[~gone].reshape(-1,3)
            print('[town12] 헐린 B2485·B2503의 부속',k,gone.sum(),'벌 제거')


def sink(name,pos):
    # 낮은 집(LaneRow.gd) 벽 안쪽에 남은 옛 마당 판을 땅 밑으로 내린다. 벽이 물러서면서 창 앞에 드러났다.
    if not len(pos):
        return pos
    e = np.stack([pos[:,0],-pos[:,2]],-1)-AT; s,d = e@U,e@N
    hit = (s>2.4)&(s<10.7)&(d>-3.5)&(d<.35)&(pos[:,1]>19.7)&(pos[:,1]<21.3)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 18.4
    return pos


def lower(name,pos):
    pos = sink(name,pos)
    # 어귀에서 옛 계단 자리로 말려 올라가던 찻길과 흙을 새 포장 밑으로 눕힌다.
    if name not in ('R_roji','R_asphalt','R_conc_plain','T_ground','T_terrace','W_ishizumi') or not len(pos):
        return pos
    e = np.stack([pos[:,0],-pos[:,2]],-1)-AT; s,d = e@U,e@N
    hit = (s>-4.9)&(s<-.7)&(d>-2.2)&(d<2.0)&(pos[:,1]>18.54)&(pos[:,1]<19.6)
    if hit.any():
        pos = pos.copy(); pos[hit,1] = 18.54
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 280,177
    iy,ix = np.indices((16*scale,24*scale)); iy += (low-y0)*scale; ix += (left-x0)*scale
    e = np.stack([ix/scale+x0,iy/scale+y0],-1)-AT; s,d = e@U,e@N
    shut = (s>-.2)&(s<16.6)&(d>-.4)&(d<3.2)
    mask[iy[shut],ix[shut]] = True
    level = np.full(s.shape,np.nan)
    lane = (s>-3.3)&(s<16.7)&(d>np.where(s<-.45,.02,np.interp(s,SIDE_S,SOUTH)))&(d<np.interp(s,SIDE_S,NORTH))
    level[lane] = np.interp(s[lane],RISE_S,RISE_Z)
    # 찻길 쪽 비탈
    skirt = (s>-3.4)&(s<-1.3)&(d<=.02)&(d>-.95)
    level[skirt] = 18.60+(np.interp(s[skirt],RISE_S,RISE_Z)-18.60)*np.clip((d[skirt]+.95)/.97,0,1)
    foot = np.interp(FOOT,RISE_S,RISE_Z)
    steps = (s>FOOT-.3)&(s<GATE-.06)&(d>1.08)&(d<np.where(s>12.35,2.7,2.05))
    level[steps] = foot+(LANDING-foot)/COUNT*np.clip(np.floor((s[steps]-FOOT)/RUN)+1,0,COUNT)
    ok = np.isfinite(level)
    z[iy[ok],ix[ok]] = level[ok]; mask[iy[ok],ix[ok]] = False


def plants(path):
    rows = json.loads(path.read_text())
    zone = AREA.buffer(.35)
    keep = [r for r in rows if not contains_xy(zone,r[1],-r[3])]
    rng = np.random.default_rng(96)
    # 블록담 너머로 넘어오는 덤불
    line = LineString([spot(1.2,2.85),spot(12.6,2.75)])
    for t in np.arange(.2,line.length,.75):
        x,y = np.array(line.interpolate(t).coords[0])
        if 5.2<t<10.2:
            continue
        keep.append(['shrub',*np.round([x,21.75,-y,rng.uniform(.42,.62),rng.uniform(-3,3)],3).tolist()])
    print('[town12] 참배 돌계단 위 골목의 풀',len(rows)-len(keep),'포기 감소')
    path.write_text(json.dumps(keep,separators=(',',':')))
