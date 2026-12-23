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


def stub(pos):
    # 돌계단 옆벽에서 시작해 아파트 빈터 앞에서 끊기는 옛 흙길
    x,y = pos[:,0],-pos[:,2]
    return (x>299.5)&(x<313.2)&(y>145)&(y<151.5)


def sod(pos,normals,uv,tris):
    """끊긴 흙길의 면을 잔디로 넘긴다. 밑의 흙은 뚫려 있어 지우지 않고,
    2 cm 높은 옆면도 위를 보게 해 둘레의 검은 선을 가린다. (잔디 조각, 남는 면)"""
    old = stub(pos)[tris].all(1)
    up = normals.copy(); up[tris[old]] = (0,1,0)
    return ('T_ground',[.4118,.4392,.3098],pos,up,uv,tris[old]),tris[~old]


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
    # 경사 양옆은 90 cm에 걸쳐 보도로 내려온다(RailWalk.gd slope_at). 막힌 칸은 그대로 둔다.
    out = np.clip(np.maximum(16.05-t,t-18.95)/.9,0,1)
    side = (out>0)&(out<1)&(d>6.2)&(d<8.6)&~mask[iy,ix]
    z[iy[side],ix[side]] = np.maximum(z[iy[side],ix[side]],4.20+(.378*np.clip((d-6.2)/1.7,0,1)*(1-out*out*(3-2*out)))[side])


# 참배 돌계단 양옆에서 풀바닥만 드러나던 자리(동, 북, 바닥 높이). 왼쪽은 덤불, 오른쪽은 풀포기.
BANK = [(297.1,134.0,5.1),(298.0,134.5,5.25),(296.6,134.9,6.37),(297.7,135.6,6.38),(298.9,135.6,5.52),(300.4,135.7,5.1),(296.7,136.2,8.0),
        (298.1,136.6,6.94),(297.3,137.2,8.19),(300.0,137.2,5.41),(299.0,137.9,6.45),(296.0,137.9,8.89),(294.9,138.4,8.95),(293.5,138.4,9.03),
        (297.4,138.6,8.19),(296.1,139.0,8.86),(298.6,139.1,7.09),(294.4,139.5,8.96),(296.7,139.9,8.62),(298.0,139.9,7.7),(295.7,140.6,8.84),
        (297.2,140.9,8.32),(293.6,142.1,8.91),(296.5,143.0,8.69),(295.0,143.7,8.85),(291.2,143.7,9.01),(296.0,144.2,8.91),(292.2,144.4,8.95),
        (290.5,144.8,9.12),(291.5,145.2,9.02),(292.7,145.6,8.95),(290.8,145.9,9.54),(291.9,146.2,9.34),(290.0,146.6,11.67),(293.3,146.6,9.29),
        (291.0,146.9,10.88),(292.5,147.3,10.37),(294.4,147.4,9.95),(292.8,148.4,11.96),(291.7,148.4,12.97),(290.6,148.5,13.32),(293.9,148.5,11.22),
        (292.6,149.8,13.42),(292.3,151.5,13.56),(292.0,152.6,13.87),(291.3,153.5,14.74),(290.7,154.8,16.84),
        # 흙길 끝이 아파트 빈터와 만나는 이음새
        (310.4,149.3,8.93)]
LAWN = [(303.3,142.0,7.24),(302.8,142.3,7.17),(303.1,142.8,7.71),(302.5,142.8,7.44),(305.1,143.2,8.88),(302.2,143.4,7.74),(302.8,143.6,8.11),
        (302.3,144.0,8.16),(306.4,144.4,8.93),(301.8,144.5,8.3),(308.0,145.0,8.93),(301.6,145.1,8.57),(309.8,145.2,8.81),(303.3,145.7,8.96),
        (301.1,145.7,8.72),(305.6,146.0,8.97),(301.0,146.4,8.92),(310.8,146.7,8.9),(300.5,146.9,9.03),(307.3,147.4,8.93),(300.7,147.5,9.17),
        (304.8,147.5,9.01),(302.9,147.7,9.07),(300.4,147.9,9.34),(309.5,147.9,8.88),(311.5,148.8,8.84),(299.7,148.8,9.79),(300.6,148.9,9.52),
        (307.8,149.1,8.93),(299.3,149.2,10.03),(302.7,149.5,9.28),(305.2,149.8,9.22),(299.0,150.0,10.36),(309.2,150.1,8.94),(298.6,150.6,10.66),
        (300.6,150.8,9.73),(307.9,151.1,9.1),(298.5,151.2,10.81),(306.0,151.3,9.25),(298.1,152.2,11.33),(310.3,152.3,8.99),(298.8,152.4,10.91),
        (300.6,152.8,10.13),(298.1,152.8,11.57),(305.2,153.2,9.37),(307.4,153.5,9.15),(302.4,153.7,10.0),(299.2,154.9,12.64),(307.9,155.6,9.28),
        (300.9,155.8,12.51),(303.2,155.9,11.57)]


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
    for x,y,h in BANK:
        # 건널목이 내려다보이는 아래쪽은 낮게 심는다.
        size = rng.uniform(.34,.5) if y<137 else rng.uniform(.5,.8)
        rows.append(['shrub',x,round(h-.08,3),-y,round(size,3),round(rng.uniform(-3,3),3)]); added += 1
    for x,y,h in LAWN:
        rows.append(['sedge',x,round(h-.02,3),-y,round(rng.uniform(.3,.5),3),round(rng.uniform(-3,3),3)])
    print('[town12] 철길 북쪽 비탈 덤불',added,'포기')
    path.write_text(json.dumps(rows,separators=(',',':')))
