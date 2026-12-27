"""LN092 / LN071 / LN136. The two survey cuts are not intersections."""
import numpy as np
from field import section,replace


def fit(edges,nodes,net):
    by={e['id']:e for e in edges}
    if 'LN092-outer' not in by:return
    lanes={l['id']:l for l in net}
    west,east,flight,approach=[by[k] for k in ('LN092','LN071','LN136','LN092-outer')]
    # Put the common landing between the two surveyed corners of GSI
    # 2221. The old x=100 cut crossed a flight of four, not three.
    hub=[102.60,126.30,44.96]
    seam=[99.192,125.226,45.634]
    nodes[west['nodes'][1]]=hub
    nodes[west['nodes'][0]]=seam
    west['nodes'].reverse()
    ring=[[101.53,125.498],[100.99,126.777],
          [103.61,127.85],[104.00,126.835],
          [103.68,126.66],[101.60,125.53]]
    west.update(junction=ring,open_sides=[0,2,4])
    def start(e,i):
        e.update(mouth=i,shared_start=True)
        a,b=np.array(ring[i]),np.array(ring[(i+1)%6])
        d=(a-b)*.32/np.linalg.norm(a-b)
        return [section(hub[:2]+d,hub[:2]-d,hub[2]),section(a,b,hub[2])]
    r=start(west,0)
    # Compressed at the lower lip to leave the fork clear. The northern
    # edge follows the wall and the southern edge meets the GSI corner.
    for a,b,z in [((101.31,125.398),(100.82,126.70),45.127),
                  ((100.86,125.195),(100.347,126.49),45.297),
                  ((100.36,124.969),(99.809,126.25),45.465),
                  ((99.76,124.696),(99.193,125.985),45.634)]:
        r.append(section(a,b,z,1))
    tail=approach['rows'][2:]
    tail[0][:3]=seam
    approach.update(rows=tail,survey_sections=len(tail)-1,measured_sections=sum(1-p[8] for p in tail[1:]))
    replace(west,r+[tail[0]],'LN092 four steps / summit west flight / GSI 2221, lips estimated')

    # LN071 begins with a shallow slope. Nine breaks follow it, with
    # the remaining descent distributed along the long treads.
    r=start(east,2)
    rest=east['rows'][2:25]+[section((124.62,136.45),(124.36,135.20),41.012)]
    spec=lanes['LN071']['segs']
    pts=np.array([r[-1]]+rest)
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts[:,:2],axis=0),axis=1))]
    end=dist[-1]
    slope=spec[0]['t'][1]
    kicks=spec[1]['kicks']
    breaks=np.linspace(spec[1]['t'][0],end-.95,kicks)
    stops={int(np.argmin(abs(dist-x))) for x in breaks}
    assert len(stops)==kicks
    face=.15
    finish=41.012+face*kicks
    faces=[0,0]
    for i,p in enumerate(rest,1):
        p[7]=int(i in stops)
        faces.append(face*p[7])
        p[2]=round(float(np.interp(dist[i],[0,slope,end],[hub[2],hub[2]-.16,finish])-sum(faces)),3)
        r.append(p)
    replace(east,r,'LN071 lane_net slope + nine breaks / GSI 2221; positions estimated')
    east.update(shared_end=True,riser_m=faces+[0])
    r.append(section((125.68,135.90),(125.92,135.30),41.012))
    tree_landing(by)

    # Upper return. Three successive levels from summit.TURN below
    # the short step off the west landing.
    r=start(flight,4)
    orig=flight['rows']
    for a,b,z in [((103.837,126.41),(101.88,125.17),44.79),
                  ((103.99,126.10),(102.10,124.88),44.615),
                  ((104.21,125.79),(102.35,124.54),44.45),
                  ((104.40,125.49),(102.58,124.245),44.285)]:
        r.append(section(a,b,z,1))
    # Restore the five rests from the five interior maxima in surveyed
    # spacing. Rescale the middle flight between independently set ends.
    seg=lanes['LN136']['segs'][0]
    spans=np.diff(seg['edges_t'])[::-1]
    rests=[i for i in range(1,len(spans)-1) if spans[i]==max(spans[max(0,i-3):i+4])]
    assert len(rests)==seg['landings'] and len(spans)==seg['steps']
    template=np.array([r[-1]]+orig[6:100])
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(template[:,:2],axis=0),axis=1))]
    treads=np.maximum(.245,spans*.84)
    treads[rests]=np.maximum(.78,spans[rests])
    treads*=dist[-1]/sum(treads)
    # Nominal rise adjusted to the height remaining between landings.
    # A little more rise where the surveyed profile is steeper.
    xyz=np.array(lanes['LN136']['pts'])[::-1]
    levels=np.interp(np.cumsum(spans),np.linspace(0,sum(spans),len(xyz)),xyz[:,2])
    grade=-np.gradient(levels)/np.gradient(np.cumsum(spans))
    delta=np.clip(grade-np.mean(grade),-.3,.3)*.012
    rises=(44.285-29.05)/len(spans)+delta-delta.mean()
    for s,z in zip(np.cumsum(treads),44.285-np.cumsum(rises)):
        a,b,c,d=[np.interp(s,dist,template[:,i]) for i in range(3,7)]
        r.append(section((a,b),(c,d),z,1))

    # N243 h315: twelve exposed noses below the turn. Projected spans
    # narrow beside the pipe. The upper ledge is not another riser.
    lip=np.array([128.91,98.15])
    up=np.array([-.70,.714])
    across=np.array([.714,.70])
    levels=[27.30,27.46,27.62,27.77,27.93,28.09,28.25,28.41,28.57,28.73,28.89,29.05]
    noses=[]
    for z,s,left,right in zip(levels,
            [0,.266,.54,.83,1.10,1.36,1.61,1.88,2.14,2.41,2.70,2.98],
            [.59,.59,.58,.56,.56,.56,.57,.59,.61,.62,.63,.64],
            [.64,.66,.66,.65,.63,.64,.64,.65,.67,.68,.69,.70]):
        p=lip+s*up
        noses.append(section(p+left*across,p-right*across,z))

    for i in range(len(noses)-1,-1,-1):
        r.append(section(noses[i][3:5],noses[i][5:7],levels[i-1] if i else 27.15,1))

    # Landing begins just above the top nose.
    p=lip+3.27*up
    r[-12:-12]=[section((126.43,101.47),(125.27,100.60),29.05),
                 section((126.88,101.11),(125.71,100.28),29.05),
                 section(p+.67*across,p-.71*across,29.05)]
    p=lip-.18*up
    r.extend([section(p+.59*across,p-.64*across,27.15),section((129.83,97.68),(129.37,97.22),27.15)])
    replace(flight,r,'LN136 lane_net middle / summit.TURN / N243 h315, levels and landing positions estimated')
    flight['shared_end']=True
    # The N243 drain continues in front of the lowest nose.
    west,east=by['R39'],by['R38']
    west.update(shared_end=True,rows=west['rows'][:-5]+[west['rows'][-1]])
    east.update(shared_start=True,rows=east['rows'][:1]+east['rows'][8:])
    for e in (west,east):
        for k in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(k,None)
    ring=[]
    for a,b in [(west['rows'][-2],False),(east['rows'][1],True),(r[-2],False)]:
        pair=[a[3:5]+[a[2]],a[5:7]+[a[2]]]
        ring.extend(pair[::-1] if b else pair)
    flight.update(paving=ring,paving_center=r[-1][:3],paving_sides=[1,3,5])


def tree_landing(by):
    """N171. Small return at the tree, followed by the longer climb."""
    west,north,east,south=[by[k] for k in ('LN071','LN134','LN143','LN119')]
    hub=west['rows'][-1][:3]
    z=hub[2]
    def entry(e,a,b,tail):
        v=np.subtract(a,b)
        v=.32*v/np.linalg.norm(v)
        rows=[section(hub[:2]+v,hub[:2]-v,z),section(a,b,z)]+tail
        e.update(rows=rows,shared_start=True,steps=sum(t[7] for t in rows),
                 estimated=True,source='field: N167/171/178 + GSI 2221, tree junction estimated')
    # N171 h000: five risers below the turn. The first few steps run
    # at a different angle from the flight above the rest.
    steps=[section(a,b,h,k) for a,b,h,k in [
        ((124.96,136.60),(125.98,137.01),41.16,1),
        ((124.83,136.84),(125.88,137.24),41.31,1),
        ((124.70,137.07),(125.78,137.45),41.458,1),
        ((124.56,137.31),(125.67,137.68),41.611,1),
        ((124.42,137.56),(125.56,137.91),41.767,1),
        ((124.15,137.91),(125.35,138.48),41.767,0)]]
    for a,b,h in [
        ((123.97,138.08),(125.22,138.68),41.925),
        ((123.80,138.26),(125.09,138.89),42.084),
        ((123.64,138.44),(124.95,139.10),42.246),
        ((123.48,138.62),(124.80,139.31),42.41),
        ((123.34,138.80),(124.65,139.51),42.575)]:
        steps.append(section(a,b,h,1))
    entry(north,(125.08,136.37),(126.09,136.78),steps+north['rows'][11:])
    entry(east,(126.84,136.26),(127.46,134.89),east['rows'][4:])
    entry(south,(125.95,134.71),(124.79,135.20),[
        section((125.76,134.49),(124.66,135.00),40.843,1),
        section((125.43,133.99),(124.24,134.82),40.673,1),
        section((125.05,133.49),(123.76,134.53),40.504,1),
        section((124.645,132.91),(123.26,134.23),40.334,1)]+south['rows'][5:])
    ring=[]
    for r in (west['rows'][-2],south['rows'][1],east['rows'][1],north['rows'][1]):
        pair=[r[3:5]+[z],r[5:7]+[z]]
        ring.extend(pair if not ring else pair[::-1])
    west.update(paving=ring,paving_center=hub,paving_sides=[1,3,5,7])
