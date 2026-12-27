"""N112: house B1966 is reached from the uphill landing."""
import numpy as np
from field import section,replace
from survey import world


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'side0' not in by:return
    west,east,door=[by[k] for k in ('LN087:0','LN087:1','side0')]
    stair=next(h for h in world['houses'] if h['id']=='B1966')['door']['stair']
    g.edges.remove(by['join70'])
    g.omit.append(['join70','N112 문 앞 계단참에서 출발'])
    g.omit.append(['side0','B1966 자동 현관선 대신 N112 입구와 world_v11 현관 연결'])
    # Five steps west of the camera, then a sloping approach and a
    # level strip across the entrance. Keep the upper paved bypass.
    lip=section((108.80,174.67),(109.43,172.47),60.08)
    joint=g.node(lip[:2],lip[2])[0]
    old=west['nodes'][1]
    west['nodes'][1]=joint
    approach=west['rows'][:26]
    for r,z in zip(approach[-5:],[61.22,61.02,60.83,60.64,60.45]):
        r[2]=z
    approach.extend([section((107.71,174.24),(108.32,172.25),60.32),
                     section((108.28,174.50),(108.89,172.36),60.18),lip])
    replace(west,approach,'N112 h135/180 / lane_net + DEM1')
    # From h315 the lamp and the tree stand on sloping paving.
    # Do not extend the flight all the way to the gate.
    lower=dict(id='LN087:lamp',nodes=[joint,old],layer=0,keep_sections=True)
    g.edges.append(lower)
    exit_row=section((115.33,178.074),(116.804,174.848),57.696,center=east["rows"][0][:2])
    east['rows'][0]=exit_row.copy()
    rows=[lip.copy()]
    for a,b,c,d,h,step in [
        (110.14,175.09,110.83,172.89,60.08,0),
        (110.74,175.31,111.44,173.10,59.86,0),
        (111.34,175.57,112.09,173.31,59.63,0),
        (111.93,175.86,112.73,173.56,59.38,0),
        (112.52,176.20,113.36,173.78,59.10,0),
        (113.12,176.55,113.99,174.01,58.82,0),
        (113.46,176.76,114.40,174.14,58.66,1),
        (113.83,177.00,114.88,174.28,58.50,1),
        (114.15,177.22,115.31,174.41,58.33,1),
        (114.46,177.47,115.71,174.52,58.17,1),
        (114.72,177.67,116.04,174.60,58.01,1),
        (114.94,177.84,116.33,174.68,57.85,1),
        (115.14,177.98,116.59,174.78,57.696,1)]:
        rows.append(section((a,b),(c,d),h,step))
    replace(lower,rows+[exit_row],'N112 h315 tree / GSI 2221 / lower break estimated')
    # The visible steps narrow towards the folding gate. The portion
    # under the canopy is inferred from the house approach and landing.
    guide=section((108.81,173.47),(109.42,173.67),60.08,center=lip[:2])
    foot=section(lip[3:5],rows[1][3:5],60.08)
    flight=[guide,foot,section((108.97,175.41),(110.66,175.53),59.98)]
    for a,b,c,d,h in [(109.04,175.68,110.76,175.76,60.13),
                       (109.08,175.90,110.69,175.94,60.28),
                       (109.12,176.11,110.61,176.14,60.43),
                       (109.18,176.32,110.53,176.35,60.58)]:
        flight.append(section((a,b),(c,d),h,1))
    flight.append(section((109.26,176.78),(110.47,176.68),60.58))
    # Cubic through the gate to the porch, turning to face the house.
    up=np.array(stair['up'])
    end=np.array(stair['s0'])+stair['tread']*stair['nst']*up
    a=np.array(flight[-1][:2])
    b=a+np.array([.24,1.62])
    c=end-up*2.2
    count=stair['nst']-4
    for i in range(1,count+1):
        t=i/count
        u=1-t
        p=u**3*a+3*t*u*u*b+3*t*t*u*c+t**3*end
        tangent=u*u*(b-a)+2*u*t*(c-b)+t*t*(end-c)
        n=tangent[::-1]*[-1,1]/np.linalg.norm(tangent)
        v=n*(stair['w']/2+.10*max(0,1-t*4))
        flight.append(section(p+v,p-v,60.58+t*(stair['z1']-60.58),1))
    porch=end+up*.54
    flight.append(section(porch+v,porch-v,stair['z1']))
    door.update(nodes=[joint,g.node(flight[-1][:2],stair['z1'])[0]],shared_start=True,keep_sections=True)
    replace(door,flight,'N112 h225/h270 / world_v11 B1966 / behind gate estimated')
