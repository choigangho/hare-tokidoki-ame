"""LN092 / LN071 / LN136. The two survey cuts are not intersections."""
import numpy as np
from field import section,replace


def fit(g,nodes,net,houses):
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

    # N167: the dark repair and the transverse seam are flush. The
    # obscured uphill end returns to GSI 2221 and the common landing.
    r=start(east,2)
    for x,y,u,v,z in [
        (103.978,128.067,104.590,127.040,44.888),
        (104.761,128.516,105.375,127.445,44.810),
        (105.568,128.982,106.180,127.916,44.686),
        (106.423,129.450,107.035,128.383,44.559),
        (107.318,129.815,107.885,128.758,44.405),
        (108.293,130.180,108.838,129.112,44.266),
        (109.242,130.540,109.808,129.468,44.115),
        (110.208,130.922,110.758,129.871,43.972),
        (111.139,131.368,111.703,130.333,43.815),
        (112.015,131.805,112.579,130.797,43.666),
        (112.871,132.250,113.427,131.274,43.511),
        (113.710,132.681,114.240,131.736,43.358),
        (114.540,133.119,115.027,132.217,43.202),
        (115.429,133.569,115.874,132.694,43.052),
        (116.313,134.031,116.710,133.154,42.872),
        (117.176,134.455,117.569,133.558,42.678),
        (118.010,134.847,118.407,133.935,42.489),
        (118.746,135.164,119.147,134.244,42.319),
        (119.524,135.521,119.901,134.594,42.173),
        (120.002,135.772,120.402,134.834,42.071),
        (120.615,136.068,121.008,135.160,41.976),
        (120.825,136.151,121.217,135.253,41.944),
        (121.146,136.282,121.521,135.405,41.888),
        (121.391,136.383,121.754,135.521,41.846),
        (121.575,136.458,121.928,135.608,41.814),
        (122.153,136.615,122.477,135.797,41.713),
        (122.367,136.675,122.693,135.883,41.673),
        (122.551,136.726,122.879,135.956,41.638),
        (122.708,136.769,123.037,136.018,41.609),
        (123.173,136.887,123.480,136.235,41.524),
        (123.269,136.905,123.560,136.268,41.506),
        (123.342,136.922,123.622,136.291,41.492),
        (123.443,136.943,123.708,136.328,41.473),
        (123.672,137.001,123.918,136.420,41.419)]:
        r.append(section([x,y],[u,v],z))
    replace(east,r,'N167 h315/270/000 + GSI 2221 + DEM1, far bend and covered width estimated')
    # Wall margin, repair, pale paving and foliage margin form one
    # surface. Taper the pale strip where it vanishes under leaf litter.
    east.update(shared_end=True,bank_shades=[.50,.59,.65,.50],bank_cuts=[None]*8+[
        [.1760,.5553,.9512],[.1831,.5879,.9589],[.1785,.6112,.9505],
        [.1788,.6205,.9410],[.1739,.6191,.9307],[.1990,.6053,.9192],
        [.2226,.6128,.9053],[.2593,.6161,.8914],[.2871,.6196,.8898],
        [.2995,.6261,.8916],[.2992,.6005,.8818],[.2931,.5821,.8912],
        [.3600,.5800,.9000],[.4118,.5980,.9118],[.4242,.6364,.9091],
        [.4082,.6429,.9082],[.3758,.6637,.7263],[.3760,.6887,.8090],
        [.4088,.7121,.9220],[.4461,.7081,.9281],[.3635,.7263,.8371],
        [.4613,.7234,.8593],[.4498,.7219,.9283],[.5833,.8056,.9583],
        [.6062,.8010,.9515],[.4576,.8153,.9811],[.2388,.8657,.9552],
        [.0952,.9206,.9683],[.1500,.8770,.9000],None])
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

    # Missing house at the right of the drain. A vertical clearance
    # block between N240 and the stair, not a model of the facade.
    outline=[[129.394, 98.683],
             [130.235, 99.402],
             [130.838, 100.116],
             [130.832, 100.393],
             [128.63, 102.372],
             [127.304, 100.97],
             [127.727, 100.378],
             [128.191, 99.807],
             [129.188, 98.831]]
    houses.append(['N243-estimate',27.10,outline+[outline[0]],None])

    # Looking up from N243 hides the two lowest lips. N240 and N249
    # show their diagonals on opposite sides of the sloping grate.
    # Two oblique bands left of the pots in N243 h270/315. The N240
    # sketch confirms the offset, not scale or stair count. Turn back
    # towards GSI beyond the corner, keeping the five existing rests.
    turn=[
        (123.152,104.614,122.139,103.645),
        (123.522,104.050,122.530,103.162),
        (123.765,103.570,122.838,102.750),
        (123.949,103.115,123.136,102.326),
        (124.155,102.562,123.516,101.776),
        (124.381,102.025,123.918,101.231),
        (124.658,101.542,124.360,100.717),
        (125.004,101.099,124.853,100.249),
        (125.194,100.941,125.074,100.088),
        (125.482,100.855,125.301,99.999),
        (125.985,100.879,125.546,99.968),
        (126.641,100.925,125.877,99.962),
        (127.085,100.863,126.119,99.922)]
    assert len(r)==97
    for i,(x,y,u,v) in enumerate(turn,87):
        if i<len(r):
            r[i]=section((x,y),(u,v),r[i][2],1)
        else:
            r.append(section((x,y),(u,v),29.05))
    # Wall, pipe, lip elevation, exposed height (not landing-to-landing).
    faces=[0]+[round(abs(a[2]-b[2])*b[7],3) for a,b in zip(r,r[1:])]
    for wall,pipe,z,face in [
        ((126.334,99.814),(127.313,100.739),29.044,.105),
        ((126.541,99.609),(127.509,100.504),28.906,.134),
        ((126.703,99.449),(127.690,100.253),28.741,.143),
        ((126.913,99.248),(127.850,100.071),28.584,.141),
        ((127.131,99.034),(128.016,99.888),28.409,.131),
        ((127.311,98.849),(128.184,99.667),28.239,.136),
        ((127.477,98.646),(128.373,99.468),28.070,.130),
        ((127.658,98.459),(128.557,99.290),27.900,.115),
        ((127.839,98.275),(128.754,99.121),27.757,.129),
        ((128.058,98.077),(128.952,98.962),27.610,.144),
        ((128.240,97.889),(129.142,98.782),27.460,.148),
        ((128.449,97.704),(129.332,98.584),27.296,.126),
        ((128.599,97.444),(129.504,98.304),27.154,.144),
        ((128.873,97.339),(129.722,98.233),26.987,.075)]:
        r.append(section(pipe,wall,z-face,1))
        faces.append(face)

    # At the west end the first step vanishes into the uphill shoulder.
    # The opening stays continuous with the two slanted sides of the fan.
    r.extend([section((129.795,98.152),(128.950,97.263),26.918),
              section((129.80,97.65),(129.40,97.25),27.063)])
    heights=[[row[2]]*2 for row in r]
    heights[-3]=[26.852,26.972]
    heights[-2]=[26.846,26.990]
    replace(flight,r,'LN136 lane_net middle / summit.TURN / N243 h270/315 N240 h270/315 N249 h045, lower 14 lips, two candidate lines at left turn; upper width, heights, drain and covered ends estimated')
    flight.update(shared_end=True,riser_m=faces+[0,0],side_heights=heights)
    nodes[flight['nodes'][1]]=r[-1][:3]
    g.nodes[tuple(r[-1][:2])][1]=r[-1][2]
    # The N243 drain continues in front of the lowest nose.
    west,east=by['R39'],by['R38']
    west.update(shared_end=True,rows=west['rows'][:-5]+[west['rows'][-1]])
    east.update(shared_start=True,rows=east['rows'][:1]+east['rows'][8:])
    for e in (west,east):
        for k in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(k,None)
    # The old guide ran through the first riser and out the opposite
    # side of the fan. Align the shared guide with the slanted drain.
    guide=section((129.39,97.671),(130.173,96.847),r[-1][2],center=r[-1][:2])
    west['rows'][-1]=guide.copy()
    east['rows'][0]=guide.copy()
    for row,z in zip(west['rows'][-6:-1],[27.484,27.398,27.312,27.229,27.185]):
        row[2]=z
    ring=[]
    for a,b in [(west['rows'][-2],False),(east['rows'][1],True),(r[-2],False)]:
        pair=[a[3:5]+[a[2]],a[5:7]+[a[2]]]
        ring.extend(pair[::-1] if b else pair)
    ring[-2][2],ring[-1][2]=heights[-2]
    flight.update(paving=ring,paving_center=r[-1][:3],paving_sides=[1,3,5])


def n178_flight(edge):
    """N178 relative to the N171 door. Both headings share one optical centre."""
    from east_elbows import follow_bend
    rows=edge['rows']
    # Observed parts of the noses run obliquely. Keep the two intersections
    # with the surveyed banks independent. Row 22 is a candidate only.
    # Rows 23-28 blend back into the hidden section without extra steps.
    ends=[
        (124.805,131.696,123.289,130.410),
        (124.916,131.518,123.394,130.235),
        (125.053,131.333,123.544,130.019),
        (125.198,131.146,123.678,129.827),
        (125.342,130.962,123.828,129.613),
        (125.503,130.758,123.949,129.440),
        (125.649,130.572,124.105,129.217),
        (125.810,130.368,124.273,128.977),
        (126.093,130.008,124.512,128.635),
        (126.289,129.760,124.723,128.334),
        (126.534,129.447,124.874,128.119),
        (126.820,129.084,125.243,127.591),
        (127.111,128.713,125.489,127.239),
        (127.335,128.428,125.660,126.994),
        (127.546,128.159,125.823,126.762),
        (127.737,127.916,125.989,126.524),
        (127.896,127.701,126.170,126.280),
        (128.053,127.514,126.405,126.049),
        (128.228,127.294,126.621,125.831)]
    for row,(x,y,u,v) in zip(rows[10:29],ends,strict=True):
        assert row[7]
        row[:]=section((x,y),(u,v),row[2],1)
    follow_bend(rows[7:16])
    follow_bend(rows[18:33])
    # Only the exposed dirt / stone. Neither the navigable width nor the
    # stair count is set from the gap in the foliage. No stripe at the blind
    # bend under the tripod. Row 9 interpolates across the small ramp.
    edge.update(bank_shades=[.56,.67,.56],odd_tread_shades=[.50,.61,.50],bank_cuts=[
        None,[.543,.862],[.624,.864],[.530,.808],[.546,.787],[.669,.914],
        None,None,[.166,.293],[.194,.355],[.201,.371],[.209,.366],
        [.219,.386],[.234,.392],[.214,.378],[.160,.398],[.146,.402],
        [.131,.434],[.123,.451],[.105,.473],[.082,.372],[.061,.356],[.055,.322]])


def tree_landing(g,nodes,by):
    """N171 looks up from the dirt bend. Only N167 can turn west."""
    from east_switchback import relocate
    from east_fork572 import landing
    west,north,east,south=[by[k] for k in ('LN071','LN134','LN143','LN119')]
    hi=north['nodes'][0]
    relocate(g,nodes,hi,[124.677,136.850,41.367])
    base=[126.41,135.03,40.48]
    lo=g.node(base[:2],base[2])[0]
    assert lo==len(nodes)
    nodes.append(base)
    south['nodes'][0]=east['nodes'][0]=lo
    src='N171 h000/270, N167 h180/270, N178 h090 + GSI 2221 / lower toe and heights estimated'

    def cuts(data):
        return [section([a,b],[c,d],z,step) for a,b,c,d,z,step in data]

    # Lower six from N171 and the reverse N167. The damaged lip
    # beside the gate has a different outline from its neighbour.
    link=dict(id='bank171:steps',kind='계단',layer=0,nodes=[lo,hi],keep_sections=True,
              source='field: '+src,estimated=True,steps=6,rows=cuts([
        (125.636,135.532,126.297,136.265,40.659,1),
        (125.524,135.670,126.193,136.500,40.847,1),
        (125.386,135.881,126.003,136.759,41.014,1),
        (125.254,136.110,125.838,136.904,41.139,1),
        (125.159,136.334,125.679,137.102,41.263,1),
        (125.120,136.563,125.618,137.251,41.338,1)]),
        nose_cuts={
            '2':[[125.753,135.607],[125.832,135.694],[125.900,135.785],
                 [125.986,135.867],[126.105,136.009],[126.185,136.063]],
            '3':[[125.636,135.782],[125.710,135.863],[125.797,135.984],
                 [125.921,136.138],[126.018,136.324]],
            '4':[[125.498,136.059],[125.579,136.180],[125.688,136.309],
                 [125.805,136.459],[125.903,136.567]],
            '5':[[125.371,136.238],[125.449,136.352],[125.537,136.460],
                 [125.660,136.632],[125.741,136.777]],
            '6':[[125.232,136.444],[125.317,136.548],[125.420,136.680],
                 [125.574,136.915]],
            '7':[[125.217,136.701],[125.335,136.855],[125.490,137.098]]},
        riser_m=[0,0,.140,.169,.133,.125,.104,.051,0,0])
    g.edges.append(link)

    # N167 h045 sees fifteen lips. From below N171 exposes two
    # additional lines below the frame, just above the west path.
    # Upper four toes merge optically with adjacent noses.
    flight=[
        (124.183,137.083,125.086,137.487,41.528,.094),
        (124.055,137.245,125.000,137.680,41.667,.102),
        (123.984,137.413,124.826,137.858,41.812,.089),
        (123.914,137.626,124.750,138.058,41.925,.054),
        (123.821,137.765,124.710,138.238,42.054,.071),
        (123.720,138.009,124.616,138.418,42.183,.082),
        (123.646,138.180,124.493,138.566,42.309,.084),
        (123.491,138.347,124.419,138.753,42.438,.073),
        (123.418,138.516,124.280,138.902,42.560,.107),
        (123.312,138.709,124.159,139.088,42.696,.117),
        (123.179,138.895,124.033,139.277,42.835,.108),
        (123.030,139.074,123.957,139.488,42.979,.126),
        (122.916,139.265,123.893,139.702,43.145,.143),
        (122.770,139.442,123.741,139.877,43.247,.098),
        (122.682,139.646,123.622,140.067,43.419,.139),
        (122.523,139.822,123.491,140.255,43.548,.098),
        (122.380,140.002,123.356,140.438,43.705,.109)]
    run=north['rows'][19:]
    upper=cuts([(*v[:5],1) for v in flight])
    north['source']+=' / N167 0/45/90/315 and N171 0/315, 6 separate outlines, heights and covered ends estimated'
    for row in run:
        if row[1]>152.8:break
        row[:2]=np.round((np.array(row[3:5])+row[5:7])/2,3).tolist()
    north['rows']=upper+cuts([
        (121.98,140.86,123.30,141.22,43.705,0),
        (121.905,141.60,123.115,141.68,43.705,0),
        (121.90,142.31,123.01,141.83,43.705,0)])+run
    north['source']+=' / upper rest GSI 2221, hidden noses estimated'
    # Same N171 camera as the six lower treads. Treat the leaf edge
    # as a partial view of the paving beneath the rail.
    east['source']+=' / N171 wall, pale seam and leaf line, outer width estimated'
    east['rows']=cuts([
        (127.382,135.817,127.686,135.048,40.490,0),
        (127.711,135.905,127.993,135.186,40.510,0),
        (128.112,136.028,128.355,135.359,40.520,0),
        (128.580,136.280,128.807,135.654,40.530,0),
        (129.201,136.717,129.485,136.044,40.530,0),
        (129.763,137.150,130.117,136.438,40.470,0),
        (130.312,137.582,130.764,136.810,40.400,0),
        (130.841,138.003,131.385,137.140,40.320,0),
        (131.346,138.400,131.929,137.404,40.199,0),
        (131.805,138.724,132.353,137.631,40.090,0),
        (132.151,138.981,132.711,137.822,39.996,0),
        (132.500,139.213,133.068,138.050,39.896,0)])+east['rows'][18:]
    east.update(bank_shades=[.625,.592,.512],bank_cuts=[None,
        [.405,.599],[.380,.604],[.402,.647],[.466,.694],
        [.532,.790],[.448,.612],[.402,.522],[.360,.510],
        [.340,.470],[.319,.444],[.309,.429],[.300,.435],
        [.303,.440],[.324,.482],[.327,.506],[.327,.510],
        [.326,.518],[.324,.524],[.316,.540],[.302,.569],
        [.294,.594],[.301,.614],[.314,.601],[.319,.586],
        [.337,.578],[.360,.600]])
    # N178 turns around the bank. The sharp inside corner and the
    # longer outer margin do not share a radius. Start losing height
    # while both banks still have room, then ease onto the first nose.
    south['source']+=' / N178 upper tread spacing estimated'
    south['rows']=cuts([
        (125.43,133.50,124.57,134.58,40.42,0),
        (124.86,133.16,123.87,134.19,40.33,0),
        (124.555,132.842,123.101,133.612,40.250,0),
        (124.458,132.654,122.738,133.130,40.204,0),
        (124.435,132.533,122.573,132.597,40.180,0),
        (124.457,132.326,122.657,131.490,40.016,1),
        (124.636,131.908,123.120,130.559,39.848,1),
        (124.771,131.738,123.255,130.440,39.813,0)])+south['rows'][9:]
    landing(nodes,hi,[[124.112,137.013],[125.091,137.380],[125.493,137.326],
                      [124.994,136.632],[124.128,136.501],[123.865,137.075]],
            [(north,0),(link,2),(west,4)])
    # A full guide across the west arm would clip the stone corner
    # on the way to the first rising tread. Follow the landing itself.
    west['rows'][-1]=section((124.603,136.980),(124.751,136.720),
                             nodes[hi][2],center=nodes[hi][:2])
    landing(nodes,lo,[[125.71,135.391],[126.408,136.148],[127.102,135.755],
                      [127.447,134.977],[126.11,133.88],[125.23,134.99]],
            [(link,0),(east,2),(south,4)])
    r=north['rows']
    # N167 h000 and h090 recover opposite ends clipped in h045.
    # Follow the leading edge, not the crack behind the wall patch.
    north['nose_cuts']={
        '4':[[124.114,137.472],[124.282,137.564],[124.505,137.683],
             [124.685,137.785]],
        '5':[[124.068,137.693],[124.248,137.792],[124.520,137.937]],
        '6':[[123.861,137.792],[123.922,137.840],[124.037,137.928],
             [124.137,137.985],[124.295,138.054],[124.516,138.147]],
        '7':[[123.892,138.083],[124.191,138.210],[124.417,138.309]],
        '8':[[123.756,138.232],[123.936,138.308],[124.165,138.411],
             [124.351,138.495]],
        '9':[[123.707,138.430],[123.975,138.528],[124.239,138.660]]}
    north['riser_m']=[0,0]+[v[5] for v in flight]+[
        round(abs(b[2]-a[2])*b[7],3) for a,b in zip(r[18:],r[19:])]
    n178_flight(south)
    south['source']+=' / N178 h180,h225 visible nose spacing, camera and lower transition estimated'
    for e in (north,east,west,south):
        e.update(steps=sum(r[7] for r in e['rows']),estimated=True,source=e['source']+' / '+src)
