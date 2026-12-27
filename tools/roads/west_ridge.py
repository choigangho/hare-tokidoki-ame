"""LN146 under the canopy. The side path ends below B2247's door steps."""
import numpy as np
from arcade_end import reverse,junction
from field import section,replace
from survey import world


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'join74' not in by:return
    west,east,path=[by[k] for k in ('LN146:0','LN146:1','side8')]
    g.edges.remove(by['join74'])
    g.omit.append(['join74','LN146 삼거리 참과 side8 첫 디딤으로 대체'])
    old=west['rows']
    c=old[-1][:3]
    # GSI north edge breaks at 18.66,157.22. Keep the south edge on
    # the 17.06,156.47 to 26.15,148.58 straight.
    ring=[[17.299,156.302],[17.633,157.437],[18.43,157.26],
          [19.16,156.804],[19.673,156.377],[18.596,155.137]]
    arm=junction(g,c,ring,'LN146 GSI 2221 / lane_net, B2247 fork estimated')
    tail=[]
    for i in range(len(old)-3,-1,-1):
        row=reverse(old[i])
        row[7]=old[i+1][7]
        tail.append(row)
    arm(west,0,tail,west['nodes'][0])
    arm(east,4,east['rows'][3:],east['nodes'][1])
    # Fit the two runs separately to DEM and the walk grid. Turn on
    # level ground at the change in slope near y=161.
    rows=[]
    for i,(x,y,z) in enumerate([
        (19.07,157.38,48.24),(19.31,157.65,48.41),(19.56,157.91,48.58),
        (19.82,158.17,48.75),(20.09,158.43,48.92),(20.36,158.68,49.09),
        (20.62,158.92,49.26),(20.87,159.14,49.43),(21.11,159.35,49.60),
        (21.34,159.56,49.77),(21.56,159.77,49.94),(21.78,159.98,50.10),
        (21.98,160.19,50.26),(22.17,160.41,50.42),(22.35,160.65,50.58)]):
        delta=np.array([-.32,.32]) if i<13 else np.array([-.36,.27])
        rows.append(section([x,y]+delta,[x,y]-delta,z,1))
    rows.append(section((22.24,161.13),(23.16,160.88),50.58))
    stair=next(h for h in world['houses'] if h['id']=='B2247')['door']['stair']
    for i,y in enumerate([161.33,161.58,161.82,162.05,162.27,162.48,
                          162.69,162.90,163.11,163.32,163.53,163.74,
                          163.95,164.16,164.37,164.58,164.79,165,165.21],1):
        x=np.interp(y,[161.33,162.5,164,165.21],[22.72,22.75,22.63,22.33])
        rows.append(section((x-.45,y),(x+.45,y),50.58+(stair['z0']-50.58)*i/19,1))
    # Put the turn below the four risers. Leave clearance to the
    # uncut house polygon along the north side of the stair.
    rows.append(section((21.95,166.30),(22.59,165.49),stair['z0']))
    for j in range(1,stair['nst']+1):
        p=np.array(stair['s0'])+j*stair['tread']*np.array(stair['up'])-[0,.13]
        d=.5*stair['w']*np.array(stair['side'])
        rows.append(section(p+d,p-d,stair['z0']+(stair['z1']-stair['z0'])*j/stair['nst'],1))
    rows.append(section((24.35,165.89),(24.14,165.02),stair['z1']))
    arm(path,2,rows,g.node(rows[-1][:2],rows[-1][2])[0])
    replace(path,path['rows'],'B2247 lanes_l2.side_paths / DEM1 estimated runs + world door.stair')
