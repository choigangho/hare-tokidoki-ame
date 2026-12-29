"""N271. A narrow through route and two different descending flights."""
import numpy as np
from scipy.interpolate import CubicSpline
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


def _main_flight(stair):
    # The long descent runs in the opposite direction in the graph.
    # Five partly visible lips. The red separator obscures their ends.
    # The strip above the first is a possible joint, not a sixth step.
    top=[
        s([118.946,81.316],[119.564,81.86],27.328,1),
        s([118.833,81.524],[119.437,82.048],27.490,1),
        s([118.707,81.687],[119.291,82.228],27.652,1),
        s([118.550,81.819],[119.108,82.398],27.810,1),
        s([118.394,81.942],[118.910,82.560],27.970,1)]
    # Below the obscured return retain the existing course count.
    # Interpolate the two hidden sides back to the old elbow.
    src=stair['rows']
    a=np.array(src[72:75]+[top[0],top[1]])
    curve=CubicSpline([72,73,74,94,95],a[:,3:7],axis=0,bc_type='natural')
    rows=src[:75]
    for i in range(75,94):
        p=curve(i)
        rows.append(s(p[:2],p[2:],src[i][2],1))
    return rows+top


def _house(g,nodes,arm):
    # A short, blind return toward the house. Do not route through
    # the house or continue down onto the railway below it.
    tail=[
        s([118.171,81.667],[117.789,82.063],27.785,1),
        s([118.073,81.478],[117.673,81.896],27.573,1),
        s([117.979,81.300],[117.576,81.735],27.328,1),
        s([117.847,81.132],[117.486,81.567],27.133,1),
        s([117.686,80.891],[117.280,81.309],27.124)]
    end=tail[-1][:3]
    n=g.node(end[:2],end[2])[0]
    assert n==len(nodes)
    nodes.append(end)
    branch=dict(id='N271:side',kind='계단',layer=0)
    arm(branch,4,tail,n)
    set_rows(branch,branch['rows'],'N271 h090/135, N284 h090 / house return, ends and heel estimated')
    branch['riser_m']=[0,0,.137,.160,.170,.170,0]
    g.edges.append(branch)


def fit(g,nodes,by):
    short,alley,stair=[by[k] for k in ('R33e','R39','LN081')]
    a,b=short['nodes']
    relocate(g,nodes,b,[118.46,83.124,27.97])
    ring=short['junction']
    ring[:2]=[[116.54,82.66],[117.28,81.846]]
    # The black paving patch at the front of the two stairs is not
    # the end of the asphalt. Keep the narrow verge through the turn.
    bank=[[118.94,84.608],[119.744,83.728],
          [118.754,82.700],[118.265,82.075],
          [118.291,81.827],[117.887,82.215],
          [117.976,82.433],[117.258,83.28]]
    source='N271 h045/090, N267 h225 / painted corner, drain and pole, level estimated'
    junction(g,nodes[a],ring,source)(short,0,[
        s([116.808,82.863],[117.518,82.029],28.10),
        s([117.032,83.066],[117.743,82.234],28.035)],b)
    cap(nodes,short,bank,6,short['rows'])
    set_rows(short,short['rows'],source)
    short.update(bank_shades=[.42,.64],bank_cuts=[[.63],[.63],[.617],[.608],[.595]])
    arm=junction(g,nodes[b],bank,source)
    old=alley['rows']
    # The cover and the downpipe give the lower-side offset. The
    # stone gutter on the high side continues past the power pole.
    # East/north, on each side. N267, N261 and N255 have both
    # directions. The hedge and corrugated bend obscure the far lip.
    section=np.array([
        [1,118.940,84.608,119.744,83.728,.580],
        [3,119.497,85.397,120.248,84.606,.632],
        [4,119.759,85.753,120.506,85.001,.656],
        [7,120.670,86.908,121.494,86.211,.680],
        [10,121.743,88.276,122.545,87.676,.712],
        [13,122.681,89.438,123.370,88.952,.681],
        [15,123.223,90.138,123.859,89.655,.687],
        [17,123.720,90.846,124.371,90.305,.712],
        [19,124.272,91.536,124.927,90.992,.727],
        [22,125.067,92.599,125.827,91.969,.712],
        [24,*old[24][3:7],.690],
        [25,*old[25][3:7],.690]])
    curve=CubicSpline(section[:,0],section[:,1:],axis=0)
    offsets=[[.580],[.580]]
    rows=[]
    for j in range(2,24):
        v=curve(j)
        rows.append(s(v[:2],v[2:4],old[j][2]))
        offsets.append([round(float(v[4]),4)])
    arm(alley,0,rows+old[24:],alley['nodes'][1])
    set_rows(alley,alley['rows'],alley['source'].removeprefix('field: ')+' / '+source+
             ' + N261/255 / screen, absolute camera positions estimated')
    alley.update(bank_shades=[.42,.64],bank_cuts=offsets+[[.690]])
    cap(nodes,stair,bank,2,_main_flight(stair))
    set_rows(stair,stair['rows'],stair['source'].removeprefix('field: ')+
             ' + N271 h045/090 / five fragments, depth under eaves estimated')
    _house(g,nodes,arm)
    _divide(by['R33w'],short,2,[[115.90,81.074],[116.515,81.878]])
    _divide(short,alley,6,[[118.318,83.288],[118.874,83.67]])


def _divide(approach,owner,mouth,mid):
    # A grey value change along the asphalt joint. Keep a single
    # walk surface across the branch with no duplicate triangles.
    def end(edge,i,j):
        r=np.array(edge['rows'][i])
        u=edge['bank_cuts'][j][0]
        return (r[3:5]+u*(r[5:7]-r[3:5])).round(7).tolist()
    line=[end(approach,-2,-1),*mid,end(owner,1,1)]
    rim=owner['junction']
    owner['junction_parts']=[rim[mouth+1:]+[rim[0]]+line[::-1],rim[1:mouth+1]+line]
