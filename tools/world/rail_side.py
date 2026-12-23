"""큰길 선로 쪽 보도(RailWalk.gd). N193 사진에는 풀 턱이 없고 보도가 울타리 밑까지 평평하다.
t는 x=294.82에서 동쪽으로, d는 선로 쪽으로 잰 거리다. 높이 식과 표는 RailWalk.gd와 같다."""
import json
import numpy as np
from shapely import LineString,contains_xy

ORIGIN = np.array([294.82,114.11])
AXIS = np.array([.90165,.43246])
FROM,TO = -14.45,15.9
LEVEL = ([-24,-12,-6,0,3,6,9,12,15,18,21,27,33,39,45,51,57,63,66],[3.84,3.95,4.01,4.06,4.075,4.10,4.14,4.17,4.185,4.20,4.223,4.273,4.33,4.382,4.442,4.491,4.541,4.581,4.60])
# 건널목 동쪽 토막(N184·N187)
EAST = (19.05,64.6); REACH = 2.45
# 연석 안쪽 끝과 울타리. RailWalk.gd가 차선과 선로에서 계산한 값이다.
KERB = ([-14.45,-10.45,-6.45,-2.45,0,3.11,6.25,9.35,20,45,49,53,57,61,65],[4.42,4.74,5.05,5.37,5.55,5.66,5.87,6.04,6.02,5.72,5.40,4.81,4.26,4.01,3.96])
FENCE = ([-18.77,-14.78,-10.79,-6.8,-2.79,1.2,5.18,9.17,13.15,15.26],[6.51,6.83,7.15,7.46,7.79,8.13,8.47,8.80,9.16,9.33])


def local(x,y):
    q = np.stack([x,y],axis=-1)-ORIGIN
    return q@AXIS,q@np.array((-AXIS[1],AXIS[0]))


def top(t):
    s = lambda a,b: (lambda u: u*u*(3-2*u))(np.clip((t-a)/(b-a),0,1))
    return np.interp(t,*LEVEL)+.10*(s(FROM,FROM+2)*(1-s(TO-2,TO))+s(EAST[0],EAST[0]+2)*(1-s(EAST[1]-2,EAST[1])))


def reach(t):
    # 울타리까지의 거리. 동쪽 토막은 연석에서 일정하게 떨어진다.
    return np.where(t<17.5,np.interp(t,*FENCE),np.interp(t,*KERB)+REACH)


def lower(name,pos):
    # 보도 자리로 올라온 풀 턱과 그 돌담을 보도 밑으로 내린다. 울타리 뒤의 자갈 턱은 남긴다.
    if name in ('R_roji','R_informal','R_conc_plain','R_conc_stair') and len(pos):
        # 건널목 앞에 남은 옛 골목 포장. 한 장의 콘크리트 바닥(RailWalk.gd ramps)으로 바꾼다.
        t,d = local(pos[:,0],-pos[:,2])
        hit = (t>15.5)&(t<19.6)&(d>4.9)&(d<7.7)&(pos[:,1]>4.12)&(pos[:,1]<4.6)
        if hit.any():
            pos = pos.copy(); pos[hit,1] = 4.12
        return pos
    if name not in ('T_ground','T_terrace','W_ishizumi') or not len(pos):
        return pos
    t,d = local(pos[:,0],-pos[:,2])
    back = reach(t)+(np.where(t<17.5,1.0,.45) if name=='T_ground' else -.05)
    hit = ((t>FROM-.2)&(t<TO-.1)|(t>EAST[0]+.1)&(t<EAST[1]-.1))&(d>np.interp(t,*KERB)-1.)&(d<back)&(pos[:,1]>top(t)-.06)&(pos[:,1]<5.2)
    # 건널목 앞 모서리의 풀과, 옹벽(AvenueCorner.gd bank_wall) 자리의 비탈
    apron = (t>15.4)&(t<20.2)&(d>4.6)&(d<np.where((t>15.9)&(t<19.1),7.9,8.9))&(pos[:,1]>4.12)&(pos[:,1]<5.2)
    bank = (t>20.6)&(t<65.2)&(d>16.9)&(d<np.where(t<33.9,20.4,20.0))&(pos[:,1]>4.86)&(pos[:,1]<9.4)
    # 옹벽 서쪽 끝 모서리에 뾰족하게 남는 한 점
    corner = (t>20.)&(t<=20.6)&(d>18.2)&(d<19.6)&(pos[:,1]>5.1)&(pos[:,1]<7.2)
    if hit.any() or apron.any() or bank.any() or corner.any():
        pos = pos.copy(); pos[corner,1] = 5.05; pos[hit,1] = top(t[hit])-.06; pos[apron,1] = 4.12; pos[bank,1] = 4.86
    return pos


def paving(z,mask,x0,y0,scale):
    left,low = 278,110
    iy,ix = np.indices((40*scale,76*scale))
    iy += (low-y0)*scale; ix += (left-x0)*scale
    t,d = local(ix/scale+x0,iy/scale+y0)
    area = ((t>FROM)&(t<TO)|(t>EAST[0])&(t<EAST[1]-.3))&(d>np.interp(t,*KERB)-.1)&(d<reach(t)-.05)
    z[iy[area],ix[area]] = top(t[area])
    mask[iy[area],ix[area]] = False
    # 건널목 포장 앞 35 cm 턱은 완만한 경사로 잇는다.
    apron = (t>TO-.2)&(t<EAST[0]+.2)&(d>np.interp(t,*KERB)-.1)&(d<=6.2)
    z[iy[apron],ix[apron]] = 4.22; mask[iy[apron],ix[apron]] = False
    ramp = (t>16.05)&(t<18.95)&(d>6.2)&(d<8.6)
    z[iy[ramp],ix[ramp]] = 4.20+.378*np.clip((d[ramp]-6.2)/1.7,0,1)
    mask[iy[ramp],ix[ramp]] = False


def shrubs(path,world):
    """선로 북쪽 비탈을 덮은 덤불. 풀포기 자리에서 높이를 얻어 겹치게 심는다."""
    rows = json.loads(path.read_text()); rng = np.random.default_rng(193)
    stair = next(np.array(l['pts'])[:,:2] for l in world['lanes'] if l['id']=='LN073')
    stair = LineString(stair).buffer(2.6)
    spots = [r[1:4] for r in rows if r[0]=='sedge']
    p = np.array(spots); t,d = local(p[:,0],-p[:,2])
    ok = (t>-12)&(t<15)&(d>17.2)&(d<29)&(p[:,1]>5.)&(p[:,1]<11.)&~contains_xy(stair,p[:,0],-p[:,2])
    taken = [np.array([r[1],r[3]]) for r in rows if r[0]=='shrub' and 275<r[1]<312 and -150<r[3]<-120]
    added = 0
    for i in rng.permutation(np.flatnonzero(ok)):
        at = p[i][[0,2]]
        if any(np.hypot(*(at-o))<.95 for o in taken):
            continue
        taken.append(at); added += 1
        rows.append(['shrub',*np.round(p[i]-[0,.08,0],3).tolist(),round(rng.uniform(.5,.88),3),round(rng.uniform(-3,3),3)])
    print('[town12] 철길 북쪽 비탈 덤불',added,'포기')
    path.write_text(json.dumps(rows,separators=(',',':')))
