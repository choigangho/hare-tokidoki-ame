"""본통 북쪽 집들의 앞선을 사진에서 잰 길 폭에 맞춘다.
지도 집터는 9.2~9.3 m 였다. N290·N277·N269·N265를 눈높이 1.87 m로 다시 재니 7.7~8.0 m다.
남쪽 앞선은 맞으므로 북쪽 집만 길 쪽으로 늘인다. 뒤쪽 벽은 그대로 둔다. 여러 번 불러도 결과가 같다."""
import json
import numpy as np

OUT = np.array((.375,-.927))  # 북쪽 집에서 길 쪽
# 집: (지도 집터의 앞벽 두 끝, 길 쪽으로 옮기는 거리)
FRONT = {
    # 서쪽 어귀의 두 집. N290과 N297을 횡단보도 모서리로 맞물리고 항공사진과 겹쳐 쟀다.
    'B2491': ((255.4,73.82),(259.08,75.33),1.4),
    'B2492': ((259.33,75.45),(262.65,76.84),1.4),
    'B2495': ((269.64,79.85),(273.69,81.74),1.6),
    'B2497': ((274.06,81.74),(279.34,83.88),1.4),
    'B2498': ((279.59,84.25),(282.78,85.51),1.4),
    'B2499': ((283.03,85.64),(290.76,88.78),1.4),
    'B2500': ((291.13,88.79),(297.52,91.31),1.4),
    'B2526': ((298.02,91.07),(301.58,92.58),.9),
    # 상점가 남쪽 뒷골목의 동쪽 벽 두 집. N301·N306 사진을 함께 풀면 골목이 지도보다 0.75 m 넓다.
    'B2566': ((265.82,68.28),(269.38,57.51),.752,(.926,.378)),
    'B2567': ((269.38,56.90),(270.94,49.55),.70,(.978,.208)),
}

# 남쪽 집은 앞선이 맞아 그대로 두고, 높인 앞면(HighStreet.gd의 tall)에 맞춰 처마만 올린다.
# 뒷골목 서쪽 집은 사진에 창이 네 층이다(RearWalls.gd).
LIFT = {'B2501':1.4,'B2566':1.15,'B2559':2.9}


def push(key,points,slack=1.3):
    """지도 앞벽에서 slack 안에 있는 꼭짓점만 옮긴다. 이미 옮긴 꼭짓점은 건드리지 않는다."""
    a,b,step,*way = FRONT[key]
    out = np.array(way[0]) if way else OUT
    a,b = np.array(a),np.array(b)
    u = (b-a)/np.linalg.norm(b-a)
    n = np.array((u[1],-u[0]))
    moved = []
    for p in points:
        d = (np.array(p[:2])-a)@n
        q = np.array(p[:2])+out*step if -slack<d<.6 else np.array(p[:2])
        moved.append([round(float(q[0]),3),round(float(q[1]),3),*p[2:]])
    return moved


def houses(items):
    for h in items:
        if h['id'] in FRONT:
            h['poly'] = push(h['id'],h['poly'])
            door = h.get('door')
            if door:
                for key in ('at','lane_at'):
                    if key in door:
                        door[key] = push(h['id'],[door[key]])[0]
    return items


def looks(items):
    for h in items:
        if h['id'] in LIFT:
            h['lift'] = LIFT[h['id']]
        # N067 계단에서 본 박공과 바로 앞 함석 지붕. 아래 차도와 현관은 그대로 둔다.
        if h['id']=='B1996':
            # N067 북쪽에서 본 용마루를 1.20m 높인다. 현관과 계단은 원래 높이다.
            h['lift'] = 3.15
        elif h['id']=='B1997':
            h['lift'] = 2.93
            h['roof_mat'] = 'H_roof_tin'
        if h['id'] not in FRONT:
            continue
        for piece in h['pieces']:
            before = np.array(piece['poly'])
            piece['poly'] = push(h['id'],piece['poly'])
            after = np.array(piece['poly'])
            # 용마루 방향의 길이와 폭도 늘어난 만큼 맞춘다.
            u = np.array(piece['u']); v = np.array((-u[1],u[0]))
            for key,axis in (('L',u),('W',v)):
                piece[key] = round(float(piece[key]+np.ptp(after@axis)-np.ptp(before@axis)),2)
    return items


def world(path):
    data = json.loads(path.read_text())
    houses(data['houses'])
    path.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')))
