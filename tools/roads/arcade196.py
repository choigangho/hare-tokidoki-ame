"""Paving seams and independent thresholds on either side of the survey boundary."""
import numpy as np
from avenue73 import local, ORIGIN, FRAME

# s along the railway, then distances away from it. The two middle
# values are seams in the paving, not kerbs or the limit of the street.
SEAMS=np.array([
    (38.26,28.46,34.16),(40.44,28.64,34.24),(42.17,28.77,34.30),
    (43.49,28.82,34.35),(44.31,28.88,34.39),(45.52,28.96,34.47),
    (46.64,29.01,34.59),(48.86,29.12,34.77),(50.32,29.20,34.89),
    (51.71,29.28,34.97),(53.34,29.38,35.04),(54.71,29.51,35.16),
    (56.39,29.64,35.30),(58.06,29.74,35.46),(59.56,29.88,35.63),
    (60.77,29.96,35.66),(61.31,30.01,35.62),(62.02,30.04,35.53),
    (63.25,30.09,35.49),(64.53,30.10,35.52),(65.81,30.11,35.59),
    (67.43,30.12,35.65),(68.84,30.13,35.68),(70.03,30.13,35.70),
    (71.85,30.12,35.72),(72.67,30.11,35.74),(74.32,30.10,35.75),
    (75.91,30.09,35.76),(77.32,30.10,35.77),(78.81,30.13,35.80),
    (80.66,30.21,35.90)])
SHADES=[.54,.37,.64,.37,.54]
WEST='road80:front'
GATE='road80:gate'
EAST='osm_465927337.0:2'
FORK='osm_465916998.0'
SEA='osm_308674462.0'


def xy(s,d):
    return np.round(ORIGIN+[s,-d]@FRAME,6).tolist()


def seams(s):
    n,a=(np.interp(s,SEAMS[:,0],v) for v in SEAMS.T[1:])
    return np.array([n-.024,n+.024,a-.024,a+.024])


def band(edge,last,extra):
    # Insert sections at changes of direction, holding the surveyed
    # grade, nodes and the exact end of every shared polygon.
    rows=edge['rows']
    base=np.array(rows[1:last+1])
    abscissa=local(base)[:,0]
    sign=1 if abscissa[0]<abscissa[-1] else -1
    sections=[rows[1]]
    for s,n,a in extra:
        center=[round(np.interp(s,abscissa[::sign],v[::sign]),6).item() for v in base.T[:3]]
        left,right=(n,a)[::sign]
        sections.append(center+xy(s+.13*sign,left)+xy(s-.13*sign,right)+[0,1])
    sections.append(rows[last])
    cuts=[None]
    for row in sections:
        ab=local(np.array(row[3:7]).reshape(2,2))
        # Intersect each stripe with the skew cross section.
        t=np.full(4,.5)
        for _ in range(4):
            s=ab[0,0]+t*(ab[1,0]-ab[0,0])
            values=np.diag(seams(s)[::sign])
            t=(-values-ab[0,1])/(ab[1,1]-ab[0,1])
        assert min(np.diff([0,*t,1]))>.002
        cuts.append(np.round(t,8).tolist())
    edge.update(rows=rows[:1]+sections+rows[last+1:],
                bank_cuts=cuts+[None]*(len(rows)-last-1),bank_shades=SHADES,
                source=edge['source']+' / N212 N205 N196 N192 paving seams, thresholds partly obscured')
    if last+1==len(rows):edge['flush_end']=True


def profile(edge):
    r=edge['rows'][1]
    a,b=np.array(r[3:7]).reshape(2,2)
    points=a+np.r_[0,edge['bank_cuts'][1],1][:,None]*(b-a)
    return points if local(a)[1]>local(b)[1] else points[::-1]


def junction(owner,right,stations,north,south):
    # Two arm boundaries are also the paving edges. Share the exact
    # cut locations with the next mesh even on diagonal approaches.
    west=profile(owner)
    east=profile(right)
    bands=[list(west[1:5])]
    for s in stations:
        bands.append([xy(s,d) for d in seams(s)])
    bands.append(list(east[1:5]))
    strips=np.array(bands).transpose(1,0,2).tolist()
    parts=[]
    for a,b in zip([north]+strips,strips+[south]):
        parts.append(a+b[::-1])
    owner.update(junction_parts=parts,junction_grays=SHADES[:])


def sea_corner(by):
    south=by[SEA]
    fork=by[FORK]
    # Two visible grate edges. Their skew is distinct from both the
    # building line and the extension of the central paving stripe.
    inside=[xy(62.84,36.34),xy(64.30,36.54)]
    west=xy(62.405,36.54)
    east=xy(64.81,36.848)
    fork['junction'][6:]=[east,west]
    r=south['rows'][1]
    r[:2]=np.round(np.mean([west,east],axis=0),6).tolist()
    r[3:7]=east+west
    # Keep the lip clear of the wall by the sink, then the deeper
    # B2620 corner and B2621. Return to the surveyed pair downstream.
    cuts=[None]
    for i,(w,l,rgt,e) in enumerate([
            (62.405,62.81,64.27,64.81),(62.418,62.85,64.31,64.82),
            (62.465,62.86,64.37,64.86),(62.537,62.88,64.40,64.89),
            (62.62,62.91,64.43,64.92),(62.63,62.89,64.46,64.92),
            (62.66,62.85,64.44,64.89),(62.69,62.82,64.42,64.84)],1):
        r=south['rows'][i]
        if i>1:
            de,dw=-local(np.array(r[3:7]).reshape(2,2))[:,1]
            r[3:7]=xy(e,de)+xy(w,dw)
            r[:2]=np.round(np.mean(np.array(r[3:7]).reshape(2,2),axis=0),6).tolist()
            r[8]=1
        cuts.append([round((e-rgt)/(e-w),8),round((e-l)/(e-w),8)])
    south.update(bank_cuts=cuts+[None]*(len(south['rows'])-len(cuts)),
                 bank_shades=[.51,.64,.51],source=south['source']+' / N196 drain and visible sea lane, west corner constrained')
    t=np.array(cuts[1][::-1])[:,None]
    return inside,(np.array(east)+t*(np.array(west)-east)).tolist()


def fit(by,houses):
    if GATE not in by:return
    west,gate,mid,fork,east=[by[k] for k in [WEST,GATE,'road92',FORK,EAST]]
    # Clearance to B2611 takes priority over projecting its shutter
    # behind the placeholder wall. The two arms share the same node.
    joint=west['rows'][-1]
    joint[3:7]=xy(44.44,27.185)+xy(44.02,35.52)
    gate['rows'][-1][3:7]=joint[5:7]+joint[3:5]
    band(west,4,[(39.34,27.39,35.03),(40.42,27.66,35.18),
                 (41.25,27.73,35.27),(42.15,27.76,35.38),(42.73,27.31,35.42)])
    band(gate,3,[(50.42,27.88,35.91),(49.19,27.59,35.87),
                 (48.28,27.40,35.78),(46.47,27.265,35.65),(45.42,27.205,35.58)])
    band(mid,3,[(58.97,28.53,36.29),(59.83,28.66,36.23),
                (60.61,28.65,36.27)])
    band(fork,2,[])
    band(east,3,[(73.44,28.82,37.22),(74.68,28.87,37.34),
                 (75.81,28.92,37.42),(77.15,29.06,37.48),(78.64,29.11,37.49)])
    g=gate['junction']
    junction(gate,mid,[52.83,54.68,56.44],g[1:5],[g[0],g[5]])
    drain,lip=sea_corner(by)
    g=fork['junction']
    junction(fork,east,[63.24,64.56,65.85,67.46,68.83,70.22,71.83],g[1:5],[g[0],g[7],g[6],g[5]])
    # Replace the centre of the south shoulder by the drain patch.
    outer=fork['junction_parts'].pop()
    edge=outer[:-4]
    fork['junction_parts'].extend([[edge[0],drain[0],lip[0],g[7],g[0]],
                                   [*edge[:3],drain[1],drain[0]],
                                   drain+lip[::-1],
                                   [drain[1],g[6],lip[1]],
                                   [*edge[2:],g[5],g[6],drain[1]]])
    fork['junction_grays'][-1:]=[.54,.54,.36,.54,.54]

    # The gravel plot is fenced. It has no connection to the bicycle
    # slot. Use only massing blocks visible from the walkable street.
    for h in houses:
        if h[0]=='B2611':
            # The old footprint hid both measured jambs. Hold the rear
            # outline and set the front back to the shutter line.
            h[2][4:6]=[xy(50.42,27.535),xy(49.00,27.315),xy(43.80,27.060),xy(42.97,27.12)]
        if h[0]=='B2620':
            # N192 and N196 triangulate the corner next to the sea
            # alley. Do not project the sink in front as a wall.
            h[2][2:4]=[xy(58.87,36.44),xy(62.20,36.475)]
        if h[0]=='B2619':
            h[2]=[xy(60.87,20.51),xy(64.24,20.62),xy(64.55,18.55),
                  xy(61.24,18.4),xy(60.87,20.51)]
        if h[0]=='B2613':
            h[2][0]=h[2][-1]=xy(58.09,28.06)
            h[2][-2]=xy(59.35,18.7)
    houses.append(['N192-estimate',3.85,[xy(69.22,28.466),xy(75.12,28.52),
                   xy(75.53,22.34),xy(69.86,22.37),xy(69.22,28.466)],None])
