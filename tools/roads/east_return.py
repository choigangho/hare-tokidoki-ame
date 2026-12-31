"""Three close parallel corridors and the return between two hillside houses."""
from arcade_end import junction
from east_hill_run import noses
from east_switchback import relocate
from field import section as s


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_1463675969.0' not in by:return
    east=by['osm_1463675969.0']
    south,north=[by[f'osm_403822732.0:{k}'] for k in (0,1)]
    ridge,down=[by[f'osm_308828080.0:{k}'] for k in (0,1)]
    a,b=north['nodes']
    relocate(g,nodes,a,[690.39,549.28,20.94])
    relocate(g,nodes,b,[692.50,563.00,21.96])
    src='field: GSI 2201 edges / RDCL return / DEM1 estimated steps and landings'
    low=[[689.14,550.20],[692.21,550.07],[691.98,547.69],[690.82,547.67],
         [690.798,547.507],[689.926,548.357],[689.677,548.60],[688.61,548.72]]
    high=[[693.67,565.04],[694.41,560.74],[693.135,560.174],[691.73,560.45],
          [691.887,561.634],[691.239,564.696]]
    foot=junction(g,nodes[a],low,src)
    crest=junction(g,nodes[b],high,src)
    def cap(e,ring,i,rows):
        x,y,z=nodes[e['nodes'][1]]
        l,r=ring[i+1],ring[i]
        e.update(rows=rows+[s(l,r,z),s([x+(l[0]-r[0])*.14,y+(l[1]-r[1])*.14],
                                       [x+(r[0]-l[0])*.14,y+(r[1]-l[1])*.14],z)],
                 shared_end=True,end_mouth=i)

    # Low relief along most of the north-south lane. The two strips
    # meeting at its west margin do not connect below the landing.
    court=[[674.32,506.834],[676.21,506.60],[675.90,504.70],
           [674.215,504.991],[674.08,505.02],[674.18,506.858]]
    mid=g.node([675.09,505.91],24.23)[0]
    assert mid==len(nodes)
    nodes.append([675.09,505.91,24.23])
    porch=g.node([665.558,507.542],25.83)[0]
    assert porch==len(nodes)
    nodes.append([665.558,507.542,25.83])
    branch=junction(g,nodes[mid],court,src)
    yard=dict(id='return:court',layer=0,kind='계단')
    link=dict(id='return:lane',layer=0,kind='계단')
    g.edges.extend([yard,link])
    south['nodes'][1]=mid
    tail=[r for r in south['rows'] if r[1]<504]
    tail.extend([s([674.17,504.51],[675.83,504.25],24.33,1),
                 s([674.19,504.76],[675.87,504.48],24.28)])
    cap(south,court,2,tail)
    tail=noses([court[4],[671.90,505.45]],[court[5],[672.02,507.235]],
               24.23,25.03,[(1,.12),(3,.42),(5,.90)])
    tail+= [s([669.10,506.01],[669.24,507.72],25.32)]
    tail+=noses([tail[-1][3:5],[665.442,506.743]],[tail[-1][5:7],[665.673,508.341]],
                25.32,25.83,[(1,.33),(3,.88)])
    branch(yard,4,tail+[s([665.442,506.743],[665.673,508.341],25.83)],porch)
    yard['source']='field: GSI 2221 closed spur / DEM1 estimated risers'
    approach=[s([675.135,511.506],[676.978,512.139],24.28),
                     s([676.454,515.202],[678.11,514.75],24.17),
                     s([679.13,521.18],[680.73,520.80],23.96),
                     s([681.82,527.18],[683.28,526.69],23.72),
                     s([683.03,529.89],[684.43,529.35],23.35)]
    approach+=noses([approach[-1][3:5],[685.014,534.315]],
                    [approach[-1][5:7],[686.375,533.837]],23.35,22.39,
                    [(1,.11),(3,.37),(6,.89)])
    approach.extend([s([686.097,536.903],[687.334,536.548],22.19),
                     s([687.51,541.14],[688.68,540.81],21.90)])
    approach+=noses([approach[-1][3:5],[688.93,545.38]],
                    [approach[-1][5:7],[690.04,545.10]],21.90,20.94,
                    [(1,.16),(4,.65),(6,.90)])
    approach.append(s([689.59,547.36],[690.61,546.91],20.94))
    branch(link,0,approach,a)
    cap(link,low,4,link["rows"])
    dead=[687.024,542.805,22.24]
    stop=g.node(dead[:2],dead[2])[0]
    assert stop==len(nodes)
    nodes.append(dead)
    blind=dict(id='return:west',layer=0,kind='계단')
    g.edges.append(blind)
    left,right=[687.518,542.687],[686.529,542.922]
    tail=noses([low[6],left],[low[7],right],20.94,22.24,[(1,.09),(5,.38),(8,.69)])
    foot(blind,6,tail+[s(left,right,22.24)],stop)
    # GSI 2201: the outer wall continues south past the inside corner.
    # End the descending treads across the corridor. Pairing both wall
    # endpoints by fraction instead puts 1.6 m of the turn on the stairs.
    inner=[691.691,544.57]
    outer=[690.750,544.60]
    tail=noses([low[2],inner],[low[3],outer],20.94,19.18,
               [(1,.08),(5,.43),(8,.70),(11,.93)])
    # Rotate the crossing sections only on the level rest. Keep all five
    # mapped vertices including the sharp inside return at 692.066.
    leave=[692.066,544.083]
    opposite=[693.115,543.507]
    tail.extend([s(inner,outer,19.18),
                 s([691.76,544.48],[690.722,542.842],19.18),
                 s([691.84,544.377],[691.594,541.992],19.18),
                 s(leave,[692.575,542.493],19.18)])
    tail+=noses([leave,[693.826,547.314]],
                [opposite,[694.874,546.812]],19.18,17.27,
                [(1,.075),(5,.37),(9,.69),(12,.93)])
    tail.extend([s([694.487,548.527],[694.874,546.812],17.27),
                 s([694.79,548.45],[695.08,546.78],17.27)])
    tail+=noses([[694.79,548.45],[697.72,547.68]],[[695.08,546.78],[697.66,546.33]],
                17.27,16.31,[(1,.10),(4,.49),(6,.82)])
    for r in reversed(east['rows']):
        if r[0]<698:continue
        z=16.31-(min(r[0],710)-698)*.032 if r[0]<710 else 15.926-(r[0]-710)*.0101
        tail.append(s(r[5:7],r[3:5],z,center=r[:2]))
    foot(east,2,tail,east['nodes'][0])
    for key in ('rounded_corners','measured_sections','survey_sections'):
        east.pop(key,None)

    # The 1 m terrain peaks inside the connector, not at its north end.
    tail=[s([689.78,551.98],[692.39,551.82],21.08)]
    tail+=noses([tail[-1][3:5],[691.085,555.611],[691.43,558.22]],
                [tail[-1][5:7],[692.95,558.10]],21.08,22.62,
                [(1,.11),(5,.51),(8,.76),(10,.94)])
    tail.extend([s([691.47,558.55],[692.99,558.49],22.62),
                 s([691.52,558.94],[693.02,558.86],22.46,1),
                 s([691.57,559.32],[693.06,559.20],22.29,1),
                 s([691.62,559.71],[693.09,559.56],22.12,1),
                 s([691.67,560.07],[693.11,559.88],21.96,1),
                 s([691.70,560.28],[693.12,560.03],21.96)])
    foot(north,0,tail,b)
    cap(north,high,2,north['rows'])
    r=[row for row in ridge['rows'] if row[0]<683]
    tail=noses([r[-1][3:5],high[5]],[r[-1][5:7],high[4]],r[-1][2],21.96,
               [(1,.08),(7,.51),(14,.94)])
    cap(ridge,high,4,r+tail)
    # At the 2221/2201 seam the south bank turns first. The north edge
    # still runs straight past the corner of EPB_0109. Use centre DEM1
    # stations, avoiding the drop outside the north bank at EPB_0108.
    tail=noses([high[0],[699.735,565.887],[702.573,565.671],[710.68,563.251]],
               [high[1],[700.255,563.315],[701.483,563.818],[710.12,561.146]],
               21.96,17.48,[(1,.024),(5,.106),(11,.263),(16,.42),
                            (20,.53),(23,.63),(26,.792),(28,.955)])
    # Regularized DEM1 fit at the 28 tread midpoints, retaining the two
    # landings and bounding each drop to 15–17 cm. These are estimates.
    levels=[21.790,21.620,21.450,21.280,21.110,20.941,20.773,
            20.606,20.442,20.281,20.124,19.970,19.819,19.669,
            19.519,19.369,19.219,19.069,18.918,18.765,18.611,
            18.455,18.299,18.142,17.981,17.817,17.649,17.480]
    for row,z in zip(tail[:-1],levels,strict=True):row[2]=z
    g.mark_paired_margins(tail)
    for r in down['rows']:
        if r[0]<711:continue
        r[2]=round(17.48-(r[0]-710.4)*1.262/14.98,3)
        r[7]=0
        tail.append(r)
    crest(down,0,tail,down['nodes'][1])
    for e in (south,north,blind,ridge,down,east,link,yard):
        e.update(estimated=True,source=src if e is not yard else e['source'],steps=sum(r[7] for r in e['rows']),keep_sections=True)
    down['source']='field: GSI 2221 to 2201 / DEM1 centre profile, estimated risers'
