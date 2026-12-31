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
    _screen(alley,by["LN136"])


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


# Measured screen and gutter in the two N249 views, plus N243, N240
# and N255 looking back along the same slope. Columns are the two
# OUTSIDE edges, centre height and the two inside asphalt fractions.
# The far turn at the pipe has incompatible scale between panoramas.
_SCREEN = [
    [122.2597,89.1661,123.1160,88.5600,27.7580,0.1500,0.7318],
    [122.5535,89.5279,123.3700,88.9520,27.7330,0.1500,0.7210],
    [122.8336,89.8805,123.6150,89.3150,27.7123,0.1500,0.7198],
    [123.0988,90.2323,123.8590,89.6550,27.6970,0.1500,0.7270],
    [123.3614,90.5791,124.0906,89.9946,27.6870,0.1544,0.7464],
    [123.6149,90.9334,124.3306,90.3385,27.6785,0.1581,0.7641],
    [123.8651,91.2973,124.5784,90.7018,27.6694,0.1604,0.7784],
    [124.0987,91.6799,124.8305,91.0721,27.6604,0.1606,0.7965],
    [124.3158,92.0746,125.0893,91.4342,27.6510,0.1584,0.8091],
    [124.5252,92.4754,125.3560,91.7868,27.6405,0.1537,0.8158],
    [124.7311,92.8775,125.6308,92.1317,27.6290,0.1465,0.7946],
    [124.9266,93.2886,125.9181,92.4675,27.6161,0.1392,0.7737],
    [125.1351,93.6880,126.2172,92.7924,27.6006,0.1346,0.7601],
    [125.3929,94.0466,126.5255,93.1089,27.5804,0.1344,0.7579],
    [125.6557,94.4001,126.8456,93.4187,27.5556,0.1370,0.7616],
    [125.9495,94.7297,127.1758,93.7234,27.5286,0.1396,0.7637],
    [126.2943,95.0219,127.5104,94.0279,27.5003,0.1404,0.7586],
    [126.6640,95.2921,127.8458,94.3314,27.4669,0.1396,0.7500],
    [127.0268,95.5646,128.1786,94.6324,27.4227,0.1380,0.7439],
    [127.3543,95.8546,128.5031,94.9288,27.3706,0.1364,0.7449],
    [127.6599,96.1498,128.8136,95.2211,27.3186,0.1357,0.7527],
    [127.9596,96.4283,129.1049,95.5088,27.2678,0.1363,0.7654],
    [128.2648,96.6807,129.3734,95.7890,27.2211,0.1387,0.7816],
    [128.5547,96.9218,129.6340,96.0460,27.1850,0.1422,0.7994],
]


def _screen(road,landing):
    rows=road['rows']
    cuts=road['bank_cuts']
    # In the earlier views the high-side trace follows the white
    # line inside the drain. Retain it and taper the outside lip into
    # the previous junction; its far side is masked there by flowers.
    for j,offset in enumerate([.01,.01,.037,.068,.100,.125,.139,.151,.161,.166,.165,.160]):
        r=rows[j]
        left,right=np.array(r[3:7]).reshape(2,2)
        span=np.linalg.norm(right-left)
        if j>1:
            rows[j]=s(left+(left-right)*(offset/span),right,r[2])
        inner=offset/(span+offset)
        cuts[j]=[round(inner,4),round(cuts[j][0]+inner*(1-cuts[j][0]),4) if j>1 else cuts[j][0]]
    for j,(a,b,c,d,z,left,right) in enumerate(_SCREEN,12):
        rows[j]=s([a,b],[c,d],z)
    # The landing guide lies inside the turn instead of at its
    # midpoint. Ease onto it without moving the measured banks.
    for j,u in enumerate([.012,.043,.083,.145],32):
        r=rows[j]
        r[:2]=np.round(r[:2]+u*(np.array(r[3:5])-r[5:7]),3).tolist()
    road.update(bank_cuts=cuts[:12]+[v[-2:] for v in _SCREEN],
                bank_shades=[.59,.42,.64])
    road['source']+=' / N249 h045/225 N243/240 h225 N255 h045 asphalt and gutter, pipe bend estimated'
    for i,t in enumerate([3,5]):
        landing['paving'][i]=rows[-2][t:t+2]+[rows[-2][2]]


def landing(west,east,flight):
    # N249 h045 and N240 h225: the asphalt continues past the stairs.
    # Cut each existing 3-D triangle at the two paving seams. Interpolate
    # along its edges, preserving the fall and the stair toe exactly.
    east['bank_shades']=west['bank_shades']
    rim=np.array(flight['paving'])
    center=np.array(flight['paving_center'])
    lines=[]
    for u,v in zip(west['bank_cuts'][-1],east['bank_cuts'][1],strict=True):
        a=rim[0]+u*(rim[1]-rim[0])
        b=rim[3]+v*(rim[2]-rim[3])
        lines.append((a,(b-a)[[1,0,2]]*[-1,1,0]))

    def cut(poly,a,n):
        left,right=[],[]
        for p,q in zip(poly,poly[1:]+poly[:1]):
            s,t=(p-a)@n,(q-a)@n
            if s>=0:left.append(p)
            if s<=0:right.append(p)
            if s*t<0:
                mid=p+s/(s-t)*(q-p)
                left.append(mid)
                right.append(mid)
        return left,right

    panels=[]
    for p,q in zip(rim,np.roll(rim,-1,axis=0)):
        outer,rest=cut([center,p,q],*lines[0])
        path,lower=cut(rest,*lines[1])
        for color,polygon in zip(east['bank_shades'],(outer,path,lower)):
            if len(polygon)>=3:
                panels.append([color,np.round(polygon,7).tolist()])
    flight['paving_panels']=panels
