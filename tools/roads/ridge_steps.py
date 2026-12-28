"""LN092 / LN071 / LN136. The two survey cuts are not intersections."""
import numpy as np
from field import section,replace


def fit(g,nodes,net):
    edges=g.edges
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
    tree_landing(g,nodes,by)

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
    # The left wall bows out half-way up. Each tuple records the
    # pipe-side end, wall-side end and elevation above the vertical face.
    noses=[
        ((129.331,98.590),(128.450,97.707),27.297),
        ((129.141,98.783),(128.241,97.892),27.465),
        ((128.951,98.963),(128.056,98.079),27.617),
        ((128.744,99.136),(127.849,98.270),27.769),
        ((128.552,99.295),(127.669,98.453),27.912),
        ((128.361,99.486),(127.484,98.643),28.081),
        ((128.175,99.679),(127.313,98.849),28.251),
        ((128.008,99.899),(127.113,99.049),28.421),
        ((127.833,100.096),(126.923,99.240),28.591),
        ((127.659,100.299),(126.733,99.427),28.754),
        ((127.490,100.530),(126.530,99.619),28.923),
        ((127.308,100.745),(126.333,99.815),29.050),
    ]
    for i in reversed(range(len(noses))):
        pipe,wall,_=noses[i]
        r.append(section(pipe,wall,noses[i-1][2] if i else 27.15,1))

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


def n178_flight(rows):
    """Fit the visible run without inferring width from the gap in foliage."""
    from east_elbows import follow_bend
    span=np.asarray(rows[9:29])
    assert np.allclose(span[0,:2],[123.685,131.63]) and span[1:,7].all()
    mid=(span[:,3:5]+span[:,5:7])/2
    run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    # Distances from the last unstepped cut. N178 h180/h225 overlap:
    # 12 likely lips, then an estimated return to the surveyed lower run.
    stations=[.366,.596,.815,1.036,1.266,1.506,1.770,2.074,2.412,
              2.785,3.193,3.616,4.039,4.448,4.841,5.216,5.577,5.928]
    for row,d in zip(rows[10:28],stations,strict=True):
        a,b=np.array([np.interp(d,run,span[:,k]) for k in range(3,7)]).reshape(2,2)
        row[:]=section(a,b,row[2],1)
    follow_bend(rows[5:16])
    follow_bend(rows[20:33])


def tree_landing(g,nodes,by):
    """N171 looks up from the dirt bend. Only N167 can turn west."""
    from east_switchback import relocate
    from east_fork572 import landing
    west,north,east,south=[by[k] for k in ('LN071','LN134','LN143','LN119')]
    hi=north['nodes'][0]
    relocate(g,nodes,hi,[124.89,137.59,41.45])
    base=[126.41,135.03,40.48]
    lo=g.node(base[:2],base[2])[0]
    assert lo==len(nodes)
    nodes.append(base)
    south['nodes'][0]=east['nodes'][0]=lo
    src='N171 h000/270, N167 h180/270, N178 h090 + GSI 2221 / lower toe and heights estimated'

    def cuts(data):
        return [section([a,b],[c,d],z,step) for a,b,c,d,z,step in data]

    # Lower flight swings away from the tree before reaching the side
    # path. The lowest lip is partly hidden by the camera.
    link=dict(id='bank171:steps',kind='계단',layer=0,nodes=[lo,hi],keep_sections=True,
              source='field: '+src,estimated=True,steps=6,rows=cuts([
        (125.58,135.67,126.21,136.31,40.64,1),
        (125.45,135.86,126.08,136.53,40.80,1),
        (125.29,136.07,125.94,136.73,40.96,1),
        (125.13,136.29,125.80,136.94,41.12,1),
        (124.99,136.51,125.66,137.14,41.29,1),
        (124.85,136.74,125.54,137.35,41.45,1)]))
    g.edges.append(link)
    west['rows']=west['rows'][:19]+cuts([
        (118.55,135.63,118.85,134.37,42.35,0),
        (119.40,135.99,119.77,134.79,42.16,1),
        (120.30,136.34,120.69,135.20,42.08,0),
        (121.21,136.74,121.57,135.57,41.87,1),
        (122.13,137.10,122.43,135.99,41.76,0),
        (123.00,137.44,123.20,136.37,41.54,1)])
    # N167 045, level and pitched down. Fourteen visible lips between
    # the stone corner and the fence. Keep the endpoints and upper rest.
    north['source']+=' / N167 h045 lip alignment, individual rises estimated'
    north['rows']=cuts([
        (124.02,138.06,125.21,138.69,41.61,1),
        (123.878,138.216,125.086,138.869,41.772,1),
        (123.73,138.378,124.964,139.052,41.932,1),
        (123.568,138.553,124.84,139.244,42.097,1),
        (123.41,138.724,124.708,139.428,42.258,1),
        (123.241,138.883,124.558,139.628,42.425,1),
        (123.112,139.063,124.424,139.815,42.592,1),
        (122.994,139.25,124.297,139.996,42.758,1),
        (122.882,139.427,124.175,140.168,42.913,1),
        (122.764,139.613,124.049,140.349,43.083,1),
        (122.657,139.783,123.934,140.513,43.228,1),
        (122.539,139.968,123.807,140.694,43.39,1),
        (122.417,140.163,123.676,140.884,43.544,1),
        (122.301,140.349,123.553,141.066,43.705,1)])+north['rows'][18:]
    # The two 2221 corners are staggered. Follow the long outside
    # wall around the level rest before crossing the next 2711 flight.
    run=north['rows'][15:]
    for row in run:
        if row[1]>152.8:break
        row[:2]=np.round((np.array(row[3:5])+row[5:7])/2,3).tolist()
    north['rows'][14:]=cuts([
        (121.91,140.96,123.30,141.42,43.705,0),
        (121.905,141.60,123.115,141.68,43.705,0),
        (121.90,142.31,123.01,141.83,43.705,0)])+run
    north['source']+=' / upper rest GSI 2221, hidden noses estimated'
    # The west approach has a continuous pair of banks even where
    # the inherited lane guide approached the southern edge.
    for row in west['rows'][2:19]:
        row[:2]=np.round((np.array(row[3:5])+row[5:7])/2,3).tolist()
    # N171: project the foot of the block wall in h045 and h090
    # from the stair camera. Return to 2221 beyond the last visible post.
    east['source']+=' / N171 h045 h090 estimated clear width at rail'
    east['rows']=cuts([
        (127.29,135.66,127.60,134.92,40.49,0),
        (127.65,135.78,127.90,135.13,40.51,0),
        (128.11,136.03,128.31,135.38,40.52,0),
        (128.56,136.37,128.80,135.69,40.53,0),
        (129.16,136.83,129.46,136.10,40.53,0),
        (129.72,137.25,130.10,136.48,40.47,0),
        (130.27,137.67,130.76,136.80,40.40,0),
        (130.81,138.08,131.38,137.10,40.32,0),
        (131.31,138.49,131.94,137.37,40.22,0),
        (131.75,138.84,132.36,137.60,40.12,0),
        (132.10,139.10,132.70,137.76,40.01,0)])+east['rows'][17:]
    # N178 turns around the bank. The sharp inside corner and the
    # longer outer margin do not share a radius. Start losing height
    # while both banks still have room, then ease onto the first nose.
    south['source']+=' / N178 upper tread spacing estimated'
    south['rows']=cuts([
        (125.43,133.50,124.57,134.58,40.42,0),
        (124.86,133.16,123.87,134.19,40.33,0),
        (124.52,132.91,123.12,133.78,40.25,0),
        (124.37,132.73,122.64,133.31,40.204,0),
        (124.32,132.60,122.45,132.68,40.18,0),
        (124.34,132.49,122.52,132.14,40.016,1),
        (124.44,132.26,122.71,131.49,39.848,1),
        (124.53,132.10,122.84,131.16,39.813,0)])+south['rows'][9:]
    landing(nodes,hi,[[124.12,137.95],[125.30,138.57],[125.44,137.57],
                      [124.72,136.98],[123.93,136.68],[123.92,137.79]],
            [(north,0),(link,2),(west,4)])
    landing(nodes,lo,[[125.69,135.43],[126.34,136.06],[126.92,135.60],
                      [127.29,134.78],[126.11,133.88],[125.23,134.99]],
            [(link,0),(east,2),(south,4)])
    n178_flight(south['rows'])
    south['source']+=' / N178 h180,h225 visible nose spacing, camera and lower transition estimated'
    for e in (north,east,west,south):
        e.update(steps=sum(r[7] for r in e['rows']),estimated=True,source=e['source']+' / '+src)
