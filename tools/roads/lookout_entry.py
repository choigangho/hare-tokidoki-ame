"""N112: house B1966 is reached from the uphill landing."""
import numpy as np
from scipy.interpolate import PchipInterpolator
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
    lip=section((109.50,174.32),(109.88,172.26),60.08)
    joint=g.node(lip[:2],lip[2])[0]
    old=west['nodes'][1]
    west['nodes'][1]=joint
    approach=west['rows'][:26]
    for r,z in zip(approach[-5:],[61.22,61.02,60.83,60.64,60.45]):
        r[2]=z
    approach.extend([section((107.71,174.24),(108.32,172.25),60.32),
                     section((108.69,174.31),(109.03,172.20),60.20),lip])
    replace(west,approach,'N112 h135/180 / lane_net + DEM1')
    # N112 h315/000: the seam at the lamp and the repair band are
    # flush. The first paired white lines lie beyond both of them.
    lower=dict(id='LN087:lamp',nodes=[joint,old],layer=0,keep_sections=True)
    g.edges.append(lower)
    rows=[lip.copy()]
    for x,y,u,v,h in [
        (110.516,174.534,110.975,172.809,59.93),
        (111.023,175.144,111.875,173.102,59.62),
        (111.852,175.375,112.672,173.41,59.40),
        (113.122,175.687,113.884,173.859,59.08),
        (114.592,176.319,115.377,174.436,58.54),
        (116.604,177.069,117.386,175.195,57.84),
        (117.344,177.378,118.133,175.485,57.57)]:
        rows.append(section((x,y),(u,v),h))
    replace(lower,rows,'N112 h315/000 N114 h315/270 / curb and wall, grade estimated')
    # Move the split from the inferred lamp flight to the transverse
    # mark. No third arm attaches here. Keep the far flight provisional.
    edge=rows[-1]
    previous=g.nodes.pop(tuple(east['rows'][0][:2]))
    assert previous[0]==old
    g.nodes[tuple(edge[:2])]=[old,edge[2]]
    banks=PchipInterpolator([0,.42,.72,1],[
        edge[3:7],[119.038,178.188,119.88,176.167],
        [120.18,179.53,120.99,176.586],[121.25,180.79,122.,177.055]])
    # The fork panels, including the last section, meet LN036 and LN134
    # in grove_landing.hill_mouth. Their common level is unchanged.
    far=[edge.copy()]
    end=east['rows'][-1]
    for n in range(1,15):
        t=n/14
        pair=banks(t)
        far.append(section(pair[:2],pair[2:],edge[2]+t*(end[2]-edge[2]),1))
    east['keep_sections']=True
    replace(east,far+[end],'N112 h315 N114 h315 / lane_net / lower steps obscured, count estimated')
    # The right concrete apron has its own low threshold. To the left
    # a raised slab meets the second tread and bypasses the first face.
    guide=section((109.39,173.18),(109.99,173.37),60.08,center=lip[:2])
    foot=section(lip[3:5],rows[1][3:5],60.005)
    flight=[guide,foot]
    for x,y,u,v,h in [
        (109.485,174.346,110.526,174.653,60.195),
        (109.342,174.836,110.457,175.251,60.341),
        (108.720,174.829,110.347,175.338,60.483),
        (108.590,175.043,110.239,175.582,60.604),
        (108.474,175.256,110.128,175.846,60.735)]:
        flight.append(section((x,y),(u,v),h,1))
    door['paving']=[xy+[60.341] for xy in (
        approach[-2][3:5],lip[3:5],flight[2][3:5],flight[3][3:5],flight[4][3:5])]
    door['paving_sides']=[0,1,2,4]
    flight.append(section((108.665,175.635),(109.85,176.035),60.735))
    # The first strips through the gate lead northwest. Where they turn
    # towards B1966 and how many rises remain are uncertain.
    up=np.array(stair['up'])
    end=np.array(stair['s0'])+stair['tread']*stair['nst']*up
    a=np.array(flight[-1][:2])
    b=a+np.array([-.48,1.80])
    c=end-up*2.2
    count=stair['nst']-4
    for i in range(1,count+1):
        t=i/count
        u=1-t
        p=u**3*a+3*t*u*u*b+3*t*t*u*c+t**3*end
        tangent=u*u*(b-a)+2*u*t*(c-b)+t*t*(end-c)
        n=tangent[::-1]*[-1,1]/np.linalg.norm(tangent)
        v=n*(stair['w']/2+.10*max(0,1-t*4))
        flight.append(section(p+v,p-v,60.735+t*(stair['z1']-60.735),1))
    porch=end+up*.54
    flight.append(section(porch+v,porch-v,stair['z1']))
    door.update(nodes=[joint,g.node(flight[-1][:2],stair['z1'])[0]],shared_start=True,keep_sections=True)
    # Lateral fall of the street continues under the lip of the slab.
    door['side_heights']=[[r[2],r[2]] for r in flight]
    door['side_heights'][1]=[lip[2],rows[1][2]]
    replace(door,flight,'N112 h225/h270 / world_v11 B1966 / behind gate estimated')
