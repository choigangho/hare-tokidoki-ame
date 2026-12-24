"""N290 둘레 상점가. HighStreet.gd가 새로 두른 벽에서 튀어나오는 옛 차양·간판·빨래걸이만 걷어낸다."""
import numpy as np
from street_line import FRONT, OUT


def front(key):
    a,b,step,*way = FRONT[key]
    out = np.array(way[0]) if way else OUT
    return tuple(tuple(np.array(p)+out*step) for p in (a,b))


# 밖에서 보아 왼쪽 끝, 오른쪽 끝(게임 지도 동·북), 걷어낼 구간, 높이
WALLS = [
    ((273.18,71.30),(265.82,68.28),(-.1,8.06),(2.9,8.3)),
    ((292.34,79.35),(273.43,71.42),(-.1,20.55),(3.0,8.3)),
    ((302.53,83.26),(292.71,79.35),(-.1,10.65),(3.0,8.3)),
    ((307.45,84.78),(304.26,83.76),(-.1,3.45),(3.0,8.3)),
    # 북쪽 집은 street_line.py가 옮긴 앞벽을 쓴다.
    (*front('B2495'),(-.1,4.55),(3.9,9.4)),
    ((268.88, 78.967),(270.24, 78.367),(-.05,1.55),(3.9,9.4)),
    (*front('B2497'),(-.1,5.8),(3.2,9.4)),
    (*front('B2498'),(-.1,3.55),(3.3,9.4)),
    # 벽보다 넓은 옛 박공 끝널이 새 보 앞으로 나온다(StreetMid.gd).
    (*front('B2498'),(-.4,3.9),(5.7,9.4)),
    (*front('B2499'),(-.1,8.42),(3.3,9.4)),
    (*front('B2500'),(-.1,6.95),(3.3,9.4)),
    (*front('B2526'),(-.1,3.95),(3.3,9.4)),
    # 같은 집들의 큰길 쪽 뒷면(AvenueBacks.gd)
    ((270.16,90.17),(265.5,87.18),(-.1,5.64),(3.5,12.)),
    ((275.8,93.42),(270.65,90.3),(-.1,6.12),(3.5,12.)),
    ((285.84,99.66),(279.23,95.54),(-.1,7.89),(3.6,12.)),
    ((262.65,76.84),(263.73,79.67),(-.1,3.1),(3.4,8.6)),
    ((259.33,75.45),(262.65,76.84),(-.1,3.7),(3.4,8.6)),
    ((262.87,67.14),(255.99,64.37),(-.3,7.75),(3.15,9.6)),
    ((261.22,83.70),(257.18,80.34),(-.2,5.45),(2.9,8.7)),
    # 뒷골목 양쪽 벽(RearWalls.gd). 금붕어 가게의 1층은 남긴다.
    ((266.58,53.43),(262.87,67.14),(4.45,14.3),(2.9,15.8)),
    ((266.58,53.43),(262.87,67.14),(-.1,4.5),(6.15,15.8)),
    (*front('B2566'),(-.1,11.5),(2.9,8.2)),
    # 뒷골목 남쪽 절반(LaneSouth.gd)
    (*front('B2567'),(-.15,7.65),(2.5,8.84)),
    ((267.11,49.63),(266.34,53.18),(-.1,3.75),(2.5,9.05)),
    ((268.89,44.74),(267.85,49.76),(-.1,5.25),(2.5,9.05)),
    # 남쪽 끝 네 집의 앞면(LaneShore.gd)
    ((271.2,49.2),(272.9,40.9),(-.1,8.6),(2.3,8.9)),
    ((273.1,40.0),(274.7,34.5),(-.1,5.9),(2.3,8.9)),
    ((269.6,39.3),(268.4,44.6),(-.1,5.55),(2.3,8.75)),
    ((271.9,31.4),(270.2,39.0),(-.05,8.1),(2.3,9.)),
    # 흰 건물(B2557). 동쪽 골목은 1층 문과 화분을 남긴다.
    ((247.39,60.97),(236.83,56.32),(-.4,11.9),(2.9,13.2)),
    ((237.34,55.22),(234.27,53.84),(-.3,3.7),(2.9,13.2)),
    ((233.30,52.72),(240.00,36.10),(-.3,18.2),(2.9,13.2)),
    ((245.56,35.05),(256.61,39.95),(-.3,12.4),(2.9,13.2)),
    ((256.61,39.95),(247.39,60.97),(-.3,23.3),(5.95,13.2)),
]
# 앞면을 땅까지 새로 만든 서쪽 어귀 집들(StreetMouth.gd). 1층의 옛 문틀·계량기와 기초석까지 걷어낸다.
MOUTH = [
    ((255.4,73.82),(259.08,75.33),(.02,3.94),(2.4,6.2)),
    ((259.33,75.45),(262.65,76.84),(-.05,3.7),(2.4,6.2)),
    ((262.65,76.84),(263.73,79.67),(-.1,3.0),(2.4,6.2)),
    ((262.87,67.14),(255.99,64.37),(.02,7.5),(2.4,6.2)),
]
# 골함석 3층집으로 높인 창고의 옛 박공지붕
SHED = [(259.08,75.33),(255.4,73.82),(253.88,77.61),(256.94,80.22)]


# 선로 위 길의 바깥 끝선. RailBank.gd의 돌담과 같은 줄이다.
BANK = np.array(((213.,83.25),(249.6,111.1)))


def bank_local(east,north):
    u = BANK[1]-BANK[0]; u /= np.linalg.norm(u)
    q = np.stack([east,north],axis=-1)-BANK[0]
    return q@u,q@np.array((u[1],-u[0]))


def bank_height(s,o):
    # 돌담 밑에서 선로 자갈까지 완만하게 내려간다.
    return np.interp(s,[0,45],[4.0,4.35])+.7*np.clip((2.6-o)/2.,0,1)


def cut_bank(name,pos):
    if name!='T_ground':
        return pos
    s,o = bank_local(pos[:,0],-pos[:,2])
    hit = (pos[:,0]>230)&(s<47.2)&(o>-.9)&(o<3.6)
    if not hit.any():
        return pos
    pos = pos.copy()
    pos[hit,1] = np.minimum(pos[hit,1],bank_height(s[hit],o[hit]))
    return pos


def seat_plants(plants):
    # 비탈에 있던 풀과 관목은 돌담 밑으로 내려 심는다.
    for t in plants:
        s,o = bank_local(np.float64(t[1]),np.float64(-t[3]))
        if t[1]>230 and s<47.2 and .1<o<3.6 and 4<t[2]<10:
            if o<1.:
                u = (BANK[1]-BANK[0])/np.linalg.norm(BANK[1]-BANK[0])
                t[1] = round(float(t[1]+u[1]*(1.-o)),3); t[3] = round(float(t[3]+u[0]*(1.-o)),3); o = 1.
            t[2] = round(float(bank_height(s,o))-.05,3)
    return plants


def bank_grass():
    # N264·N268 사진에서 돌담 밑에 이어지는 낮은 풀 띠. 포기 간격은 추정이다.
    rng = np.random.default_rng(264)
    u = (BANK[1]-BANK[0])/np.linalg.norm(BANK[1]-BANK[0]); n = np.array((u[1],-u[0]))
    rows = []
    for s in np.arange(22.,46.6,.24):
        for o in (1.0,1.45,1.9):
            if rng.random()<.25:
                continue
            a,b = s+rng.uniform(-.12,.12),o+rng.uniform(-.2,.2)
            x,y = BANK[0]+u*a+n*b
            species = 'meadow' if rng.random()<.3 else 'sedge'
            rows.append([species,*np.round([x,bank_height(a,b)-.05,-y,rng.uniform(.45,.9),rng.uniform(-3,3)],3).tolist()])
    return rows


def clear_plants(plants):
    # 흰 건물 앞 포장에 묻히는 풀과 화분
    a = np.array((247.39,60.97)); u = np.array((-.9152,-.4030)); out = np.array((.4030*-1,.9152))
    def hit(t):
        q = np.array((t[1],-t[3]))-a
        return -1<q@u<16.5 and -1<q@out<8 and t[0] in ('sedge','bloom','ajisai','meadow','fern','foxtail','shrub')
    return [t for t in plants if not hit(t)]


# 계단 옆집(B2495). N247 사진에서 큰길 쪽 지붕은 땅에서 약 5.7 m인 평지붕이다.
LOW = [(274.29, 80.257),(270.24, 78.367),(268.88, 78.967),(265.5,87.18),(270.16,90.17)]


def lower_roof(name,pos):
    if not name.startswith('H_') or not len(pos):
        return pos
    q = np.stack([pos[:,0],-pos[:,2]],axis=1); near = pos[:,1]>9.05
    for i,(a,b) in enumerate(zip(LOW,LOW[1:]+LOW[:1])):
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u)
        # 이웃 B2497과 맞닿은 변은 이웃 벽을 건드리지 않는다.
        near &= (q-a)@np.array((-u[1],u[0]))<(.42 if i==4 else .95)
    if not near.any():
        return pos
    hit = near&(pos[:,1]>9.35)
    pos = pos.copy(); pos[hit,1] = 9.35+(pos[hit,1]-9.35)*.02
    # 길과 계단 쪽 세 변은 새 앞면(StairFront.gd)이 지붕 위까지 올라간다. 밖으로 나온 옛 처마를 벽까지 당긴다.
    for a,b in zip(LOW[:3],LOW[1:4]):
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u); out = np.array((-u[1],u[0]))
        over = np.where(near,np.maximum((q-a)@out-.03,0),0)
        q = q-over[:,None]*out
    pos[near,0] = q[near,0]; pos[near,2] = -q[near,1]
    return pos


# 지붕 밑 새 앞면(TeaRow.gd·StreetMid.gd)을 가로지르는 옛 처마·물받이. 벽 선까지 당겨 앞면 뒤로 숨긴다.
TUCK = [
    ((302.53,83.26),(292.71,79.35)),
    ((292.34,79.35),(273.43,71.42)),
    front('B2499')[:2],
    front('B2500')[:2],
]


def tuck(name,pos):
    if not name.startswith('H_') or name.startswith(('H_wall','H_found')) or not len(pos):
        return pos
    for a,b in TUCK:
        a = np.array(a); run = np.linalg.norm(np.array(b)-a); u = (np.array(b)-a)/run; out = np.array([u[1],-u[0]])
        q = np.stack([pos[:,0],-pos[:,2]],axis=1)-a; x = q@u; d = q@out
        hit = (x>-.9)&(x<run+.9)&(d>.02)&(d<1.05)&(pos[:,1]>8.2)&(pos[:,1]<10.95)
        if hit.any():
            pos = pos.copy(); move = d[hit]-.02
            pos[hit,0] -= move*out[0]; pos[hit,2] += move*out[1]
    return pos


def open_shed(pos,triangles):
    if not len(triangles):
        return triangles
    p = pos[triangles]
    inside = np.ones(len(p),bool)
    for a,b in zip(SHED,SHED[1:]+SHED[:1]):
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u)
        out = np.array([-u[1],u[0]])
        d = (np.stack([p[:,:,0],-p[:,:,2]],axis=2)-a)@out
        inside &= (d<.95).all(1)
    return triangles[~(inside&(p[:,:,1]>5.85).all(1)&(p[:,:,1]<9.).all(1))]


# 새 앞면을 가로지르는 1층 기와 차양. 본 지붕은 남긴다.
EAVES = [
    ((266.58,53.43),(262.87,67.14),(4.4,9.7),(5.8,6.2)),
    ((292.34,79.35),(273.43,71.42),(-.1,20.55),(5.5,5.95)),
    ((302.53,83.26),(292.71,79.35),(5.1,10.7),(5.5,5.95)),
    (*front('B2499'),(-.1,4.4),(6.4,6.75)),
    (*front('B2498'),(-.1,3.55),(6.4,6.75)),
]


def covered(point):
    """새로 만든 서쪽 어귀 앞면에 가려지거나 튀어나올 자리인지"""
    for a,b,(lo,hi),(low,top) in MOUTH:
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u)
        q = np.array([point[0],-point[2]])-a
        if lo<q@u<hi and -.05<q@np.array([u[1],-u[0]])<.6 and low<point[1]<top:
            return True
    return False


def clear(name,pos,triangles):
    if name.startswith('H_wall') or not len(triangles):
        return triangles
    p = pos[triangles]
    drop = np.zeros(len(triangles),bool)
    for a,b,(lo,hi),(low,top) in (MOUTH if name.startswith('H_found') else EAVES if name.startswith('H_roof') else WALLS+MOUTH):
        a = np.array(a); u = np.array(b)-a; u /= np.linalg.norm(u)
        out = np.array([u[1],-u[0]])
        q = np.stack([p[:,:,0],-p[:,:,2]],axis=2)-a
        x,d,y = q@u,q@out,p[:,:,1]
        drop |= ((x>lo)&(x<hi)&(d>-.02)&(d<1.35)&(y>low)&(y<top)).all(1)
    return triangles[~drop]
