"""Shrine east lane: distinguish the two landings from the adjacent flights."""
import numpy as np
from survey import net
from field import section as s
from arcade_end import junction,reverse
from east_passage import cap
from east_switchback import relocate
from west_turn import set_rows


def flight(key,entries,start,stop):
    """Sample a descending or ascending run at the lane_net lip spacings."""
    seg=next(b for b in next(e for e in net if e['id']==key)['segs'] if b['kind']=='계단')
    t=np.array(seg['edges_t'])
    t=(t-t[0])/(t[-1]-t[0])
    if key=='LN118':t=1-t[::-1]
    # The horizontal stations are estimates from lane_net. Distribute
    # the total rise between the two level contacts, preserving the count.
    a=np.array(entries)
    cuts=np.array([np.interp(t,a[:,0],v) for v in a.T[1:]]).T
    return [s(r[:2],r[2:],h,int(i>0)) for i,(r,h) in
            enumerate(zip(cuts,np.linspace(start,stop,len(t)),strict=True))]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'upper-east' not in by:return
    south,north,east=[by[k] for k in ('LN033','LN054','LN118')]
    j=south['nodes'][1]
    # The two surveyed centre traces both end at 21.72. The uphill
    # retaining bank at the west edge reaches 24 m and is not a tread.
    relocate(g,nodes,j,[310.95,209.64,21.72])
    ring=[[312.14,210.52],[312.46,208.70],[312.02,208.56],
          [311.76,208.38],[309.86,208.57],[309.85,209.15],
          [309.54,210.53],[311.24,211.03],[311.47,210.61],[311.77,210.46]]
    src='GSI 2221 + lane_net LN033/LN054 / joint and rises estimated'
    rows=south['rows'][:29]
    for i,r in enumerate(rows[-5:]):
        r[0]=round(r[0]+.019*(i+1),3)
    rows.extend(flight('LN033',[(0,309.72,204.99,311.79,204.90),
                              (.4,309.71,205.79,311.78,205.69),
                              (1,309.76,207.04,311.75,206.92)],21.01,21.74))
    rows.extend([s([309.80,207.57],[311.74,207.39],21.74),
                 s([309.84,208.07],[311.74,207.89],21.73)])
    cap(nodes,south,ring,3,rows)
    set_rows(south,south['rows'],src)
    south['kind']='계단'
    # The N040/N046 paving traces already turn past the foot of
    # the stairs. Keep their two channel edges up to the old flight.
    rows=[r for r in north['rows'] if r[1]>213.50]
    # N046: the narrow drain strip veers away from the tile at
    # the end of the awning. Do not snap back to the old wall cut.
    rows[11:17]=[s([309.48,218.09],[308.33,217.71],22.67),
                 s([309.57,217.60],[308.40,217.23],22.69),
                 s([309.63,217.17],[308.39,216.78],22.72),
                 s([309.68,216.75],[308.32,216.38],22.74),
                 s([309.73,216.35],[308.16,215.95],22.76),
                 s([309.77,215.95],[308.02,215.48],22.77)]
    from locked import constants
    h=constants('gate_lane',{'SOUTH_N','SOUTH_Y'})
    for r in rows[8:]:
        r[2]=round(float(np.interp(r[1],h['SOUTH_N'],h['SOUTH_Y'])),3)
    rows.extend(flight('LN054',[(0,310.40,213.57,308.43,212.95),
                             (.36,310.66,212.82,308.78,212.09),
                             (.73,310.94,212.06,309.17,211.31),
                             (1,311.13,211.41,309.42,210.89)],22.90,21.72))
    rows.append(s([311.18,211.22],[309.48,210.71],21.72))
    cap(nodes,north,ring,6,rows)
    set_rows(north,north['rows'],src+' / N046 gate_lane.SOUTH')
    north['kind']='계단'

    rows=[reverse(r) for r in east['rows'][12:77][::-1]]
    for r in rows:
        r[:2]=[round((r[i]+r[i+2])/2,3) for i in (3,4)]
        t=max(0,1-(r[0]-312.31)/6.5)
        r[2]=round(r[2]+.43*t*t*(3-2*t),3)
    rows.extend(flight('LN118',[(0,337.23,219.49,337.57,218.43),
                                (.35,337.87,219.68,338.05,218.61),
                                (.68,338.47,219.90,338.56,218.78),
                                (1,339.14,220.07,339.04,218.89)],20.49,20.012))
    rows.append(s([339.57,220.10],[339.43,218.97],20.012))
    relocate(g,nodes,east['nodes'][0],rows[-1][:3])
    junction(g,nodes[j],ring,src,[0,3,6])(east,0,rows,east['nodes'][0])
    set_rows(east,east['rows'],'GSI 2221 + lane_net LN118 / three east steps estimated')
    east['kind']='계단'

    approach,stairs,alley=[by[k] for k in ('LN055:1','LN004','LN025')]
    j=stairs['nodes'][1]
    relocate(g,nodes,j,[304.50,246.10,23.06])
    # N036 h000: the stair foot is offset west of the through route.
    # A rounded apron carries the south approach east past the mirror.
    ring=[[306.12,247.34],[306.30,246.19],[305.90,246.02],[305.62,245.76],
          [305.44,245.40],[303.22,245.66],[303.34,246.06],[303.46,246.22],
          [303.55,246.35],[304.62,246.65],[305.45,247.10]]
    src='N036/037 + shrine_corner and gate_lane / drain edge estimated'
    rows=stairs['rows'][:-1]
    # Work from the N036 approach, independent of the N022 stair count.
    start=next(i for i,r in enumerate(rows) if r[1]<256.72)
    stem,rows=rows[:start],rows[start:]
    rows[:2]=[s([301.42,256.34],[299.62,255.96],26.43),
                 s([301.47,255.90],[299.94,255.48],26.40)]
    # Keep the small GSI jog at the bank but round each shoulder.
    rows[4:8]=[s([301.92,254.62],[300.51,254.19],26.295),
                 s([302.09,254.21],[300.55,253.78],26.261),
                 s([302.22,253.86],[300.51,253.19],26.227),
                 s([302.37,253.53],[300.64,252.72],26.193)]
    rows[14]=s([303.49,250.63],[302.08,249.99],25.96)
    for r in rows[2:4]:
        r[:2]=[round((r[i]+r[i+2])/2,3) for i in (3,4)]
    # Shift the lower noses toward the stone wall, clear of the mirror.
    # The former centreline missed all three CheckRoute approaches.
    for i in range(15,len(rows)):
        r=rows[i]
        u=min(1,(i-15)/8)
        offset=np.array([.30,.16])*u*u*(3-2*u)
        rows[i]=s(np.array(r[3:5])-offset,np.array(r[5:7])-offset,r[2],r[7])
    # N036 h000: seven near lips, then a short rise and a sunlit
    # landing. The stone bank masks the continuation beyond the pole.
    # Keep the DEM tie at y=251.88 and the lower seven lips in place.
    for r,(z,step) in zip(rows[11:21],[
        (25.88,1),(25.67,1),(25.46,1),(25.41,0),(25.36,0),
        (25.16,1),(25.14,0),(24.95,1),(24.93,0),(24.74,1)],strict=True):
        r[2],r[7]=z,step
    rows.append(s([304.56,246.75],[303.51,246.46],23.06))
    cap(nodes,stairs,ring,8,stem+rows)
    set_rows(stairs,stairs['rows'],stairs['source'].removeprefix('field: ')+' / N036 h000 lip and landing; upper steps estimated')
    rows=approach['rows'][:42]
    rows.extend([s([303.03,244.38],[305.12,244.10],23.04),
                 s([303.15,245.08],[305.29,244.71],23.05)])
    cap(nodes,approach,ring,4,rows)
    set_rows(approach,approach['rows'],src)
    # The house line changes direction at the east end of the stone bank.
    trace=alley['rows']
    n=g.node(trace[104][:2],trace[104][2])[0]
    assert n==len(nodes)
    nodes.append(trace[104][:3])
    alley.update(nodes=[alley['nodes'][0],n],rows=trace[:105])
    turn=dict(id='shrine-elbow',kind='골목',layer=0,steps=0)
    g.edges.append(turn)
    junction(g,nodes[j],ring,src,[0,4,8])(turn,0,[s([306.54,247.46],[306.72,246.36],23.09)]+[reverse(r) for r in trace[104:120][::-1]],n)
