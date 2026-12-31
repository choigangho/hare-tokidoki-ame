"""Northern wooded ridge. The two maps describe a common path between forks."""
import numpy as np
from east_switchback import relocate
from field import section as s
from east_hairpin_29 import slope
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'gsi_rdcl_48.0:1' not in by:return
    north,mid,east=[by[f'gsi_rdcl_48.0:{i}'] for i in range(3)]
    south,duplicate,west=[by[f'osm_1463673888.0:{i}'] for i in range(3)]
    assert mid['nodes']==duplicate['nodes'][::-1]
    g.edges.remove(duplicate)
    g.omit.append([duplicate['id'],'두 갈림길 사이 GSI 48:1에 통합 추정. 수관 아래 별도 샛길 미확인'])
    # Walk clockwise around each landing. The NW branch continues to
    # the clip edge, while the SW branch rejoins the higher ridge.
    upper=[[441.15,634.75],[440.22,633.66],[439.41,633.46],
           [438.35,634.66],[438.71,635.21],[439.51,636.10]]
    lower=[[456.85,624.63],[456.85,623.53],[456.29,623.35],
           [455.47,622.43],[454.03,623.76],[454.64,625.02]]
    def mouth(e,i,ring,k):
        a,b=np.array(ring[k]),np.array(ring[(k+1)%len(ring)])
        if i==0:e.update(shared_start=True,mouth=k)
        else:
            e.update(shared_end=True,end_mouth=k)
            a,b=b,a
        x,y,z=nodes[e['nodes'][i]]
        w=.32*(a-b)/np.linalg.norm(a-b)
        rows=[s([x,y]+w,[x,y]-w,z),s(a,b,z)]
        return rows if i==0 else rows[::-1]
    def put(e,rows):
        set_rows(e,rows,'GSI 48 / OSM 1463673888,234829112-3 wooded ridge, DEM1 estimated')
        e['keep_sections']=True
    mid.update(junction=upper,open_sides=[0,2,4])
    east.update(junction=lower,open_sides=[0,2,4])
    put(north,north['rows'][:-1]+[s([439.06,636.48],[438.23,635.61],133.063)]+mouth(north,-1,upper,4))
    put(west,mouth(west,0,upper,2)+west['rows'][4:])
    put(south,south['rows'][:1]+slope([
        ([459.12,620.13],[460.08,621.26],129.336,0),
        ([457.86,621.12],[458.72,622.20],129.95,4),
        ([456.15,621.99],[457.03,623.02],130.727,5),
        ([455.87,622.17],[456.71,623.18],130.727,0)])+mouth(south,-1,lower,2))
    put(east,mouth(east,0,lower,0)+east['rows'][1:])
    # DEM drops fastest above the shallow traverse near x448.
    put(mid,mouth(mid,0,upper,0)+slope([
        ([441.15,634.75],[440.22,633.66],133.063,0),
        ([444.58,631.72],[443.64,630.64],132.10,6),
        ([447.68,628.77],[446.80,627.71],131.63,3),
        ([450.04,627.27],[449.31,626.10],131.38,0),
        ([453.81,625.44],[453.18,624.19],130.727,4),
        ([454.23,625.21],[453.63,623.98],130.727,0),
        ([454.64,625.02],[454.03,623.76],130.727,0)])[1:-1]
        +mouth(mid,-1,lower,4))

    # The stone steps cross the GSI trace, then meet the southern footway.
    # Separate the two landings so the eight rises fit between their lips.
    ridge,ramp,foot=[by[f'osm_234829113.0:{i}'] for i in range(3)]
    climb,short=[by[f'osm_234829112.1:{i}'] for i in range(2)]
    trail=by['gsi_rdcl_48.0:3']
    relocate(g,nodes,foot['nodes'][0],[469.88,628.86,126.587])
    turn=[[460.69,621.16],[461.61,620.15],[460.15,618.74],
          [459.27,619.55],[459.12,620.13],[460.08,621.26]]
    split=[[471.14,629.21],[470.81,627.99],[469.41,627.77],
           [468.55,628.66],[469.87,629.85],[470.88,629.19]]
    cross=[[471.99,633.12],[473.13,631.94],[473.12,631.88],[472.60,630.81],
           [472.04,630.76],[471.04,631.43],[470.63,631.48],[470.54,632.66]]
    ramp.update(junction=turn,open_sides=[0,2,4])
    foot.update(junction=split,open_sides=[0,2,4])
    short.update(junction=cross[4:]+cross[:4],open_sides=[0,2,4,6])
    cross=short['junction']
    put(ridge,ridge['rows'][:-5]+mouth(ridge,-1,turn,2))
    put(south,mouth(south,0,turn,4)+south['rows'][2:])
    put(ramp,mouth(ramp,0,turn,0)+slope([
        (turn[0],turn[1],129.336,0),
        ([464.11,624.56],[465.03,623.57],128.21,7),
        ([467.69,627.93],[468.52,626.90],126.587,10),
        ([468.11,628.29],[468.96,627.34],126.587,0)])[1:]+mouth(ramp,-1,split,2))
    put(climb,climb['rows'][:-1]+[s([473.66,632.47],[472.72,633.55],125.355)]
        +mouth(climb,-1,cross,4))
    put(short,mouth(short,0,cross,0)+slope([
        (cross[0],cross[1],125.355,0),
        ([471.58,630.12],[470.56,630.79],125.98,4),
        ([471.17,629.58],[470.15,630.24],126.587,4),
        ([471.03,629.39],[470.01,630.05],126.587,0)])[1:]+mouth(short,-1,split,4))
    put(east,east['rows'][:-12]+slope([
        (east['rows'][-13][3:5],east['rows'][-13][5:7],east['rows'][-13][2],0),
        ([467.94,631.42],[468.73,630.23],126.16,5),
        ([469.68,632.43],[469.98,631.21],125.355,5),
        ([470.13,632.57],[470.29,631.38],125.355,0)])[1:]+mouth(east,-1,cross,2))

    # GSI 48 under trees: no paired banks at this fork. The old 1.1
    # and 2.2 m width defaults met on a single tread. The north side
    # is the higher bench; let the downhill edge open more slowly.
    throat=east['rows']
    assert throat[3][:2]==[458.485,624.037]
    for i,(left,right) in enumerate(((.60,.58),(.71,.64),(.84,.72),
                                    (.96,.83),(1.05,.95),(1.09,1.05)),2):
        row=throat[i]
        center=np.array(row[:2])
        axis=np.subtract(row[3:5],row[5:7])
        axis/=np.linalg.norm(axis)
        throat[i]=s(center+axis*left,center-axis*right,row[2],row[7],center)
    east['source']+=' / north bench and south taper estimated'

    # The short, inferred return from the end of 48 has one diagonal
    # section shared with the approach instead of two crossing rectangles.
    link,down=by['join94'],by['osm_234829113.0:3']
    elbow=s([478.49,629.65],[476.95,629.07],125.058)
    put(trail,mouth(trail,0,cross,6)+[
        s([473.67,631.83],[473.07,630.61],125.16),
        s([475.58,631.17],[475.02,630.18],124.93),
        s([476.94,630.49],[476.23,629.54],124.99),elbow])
    trail['flush_end']=link['flush_start']=True
    tee=[[477.83,627.34],[477.25,626.12],[475.58,626.81],
         [475.94,628.05],[476.44,628.33],[477.52,627.82]]
    down.update(junction=tee,open_sides=[0,2,4])
    put(link,[elbow,s([478.05,628.59],[476.93,628.79],125.058)]+mouth(link,-1,tee,4))
    put(down,mouth(down,0,tee,0)+down['rows'][3:])
    put(foot,mouth(foot,0,split,0)+slope([
        (split[0],split[1],126.587,0),
        ([473.27,628.68],[472.84,627.48],125.81,5),
        ([475.09,628.19],[474.75,627.00],125.058,5),
        ([475.49,628.12],[475.14,626.91],125.058,0)])[1:]+mouth(foot,-1,tee,2))

    # At the lower fork retain the surveyed flight of 124 from its
    # first nose. Give the OSM branch a separate exit facing east.
    spur,stone=by['osm_234829113.0:4'],by['gsi_rdcl_124.0']
    base=[[494.61,611.94],[494.93,610.81],[494.31,610.69],
          [493.39,609.99],[492.38,610.88],[492.78,612.06]]
    spur.update(junction=base,open_sides=[0,2,4])
    # The aerial is obscured by trees here. Keep the last stair and
    # the exit aligned, but let the two margins turn at different radii.
    rows=down['rows']
    last_step=max(i for i,r in enumerate(rows) if r[7])
    assert rows[last_step][:2]==[486.988,616.688]
    a,b=np.array([rows[last_step][3:7],rows[last_step+3][3:7]])
    u=np.array([488.00,615.30,486.14,614.79])
    v=np.array([488.04,614.70,486.53,613.49])
    turn=[]
    for f,z in [(.16,121.776),(.32,121.776),(.48,121.774),(.64,121.755),
                (.76,121.73),(.88,121.699)]:
        p=(1-f)**3*a+3*(1-f)**2*f*u+3*(1-f)*f*f*v+f**3*b
        turn.append(s(p[:2],p[2:],z))
    put(down,rows[:last_step+1]+turn+rows[last_step+3:-4]+mouth(down,-1,base,4))
    # No paired 2221 under the canopy. Blend the estimated widths
    # over the straight before the fork, keeping both surveyed ends.
    run=down['rows']
    for i,row in enumerate(run):
        if not 488.89<row[0]<491.80:continue
        u=(row[0]-488.89)/(491.80-488.89)
        w=.95-.40*u*u*(3-2*u)
        axis=np.subtract(row[3:5],row[5:7])
        d=w*axis/np.linalg.norm(axis)
        run[i]=s(row[:2]+d,row[:2]-d,row[2])
    down['source']+=' / shaded landing return estimated'
    # Height loss is concentrated below the fork. DEM1 flattens at
    # y=620..622 before descending again. Keep the footprint and the
    # two end levels, redistribute the inferred 58 noses over two runs.
    from scipy.interpolate import PchipInterpolator
    raw=mouth(spur,0,base,0)+spur['rows'][1:]
    assert len(raw)==61 and raw[59][2]==112.414
    banks=PchipInterpolator(np.arange(1,60),np.array(raw[1:60])[:,3:7])
    steps=raw[:2]
    for cuts,counts,levels in [
            ([1,3,8,12,20,25],[0,4,11,16,25,29],
             [121.674,121.01,119.83,119.01,117.62,117.015]),
            ([28,39,48,54,59],[0,10,19,26,29],
             [117.015,115.49,114.065,112.90,112.414])]:
        positions=PchipInterpolator(counts,cuts)
        heights=PchipInterpolator(counts,levels)
        if cuts[0]==28:
            for i in (26,27,28):
                steps.append(s(raw[i][3:5],raw[i][5:7],levels[0]))
        for i in range(1,counts[-1]+1):
            # Keep the two taper cuts at the boundary. Skipping the
            # penultimate one strands the 15% walk on the outside lip.
            pos=30+i if cuts[0]==28 and i>=27 else positions(i)
            bank=banks(pos)
            steps.append(s(bank[:2],bank[2:],heights(i),1))
    put(spur,steps+raw[-1:])
    spur['source']+=' / DEM1 shelf at y620-622, two flights estimated'
    stone['rows']=mouth(stone,0,base,2)+stone['rows'][1:]


def terrace(g,nodes):
    """The 2201 turning head and shelf lie below the OSM trace in plan."""
    from east_fork572 import landing
    by={e['id']:e for e in g.edges}
    if 'osm_1463673888.0:3' not in by:return
    steps,trail=[by['osm_1463673888.0:'+i] for i in ('2','3')]
    south=by['osm_234829113.0:0']
    a=trail['nodes'][0]
    relocate(g,nodes,a,[385.737,620.256,142.60])
    b=g.node([419.08,620.16],141.71)[0]
    assert b==len(nodes)
    nodes.append([419.08,620.16,141.71])
    steps['nodes'][1]=b
    shelf=dict(id='osm_1463673888.0:shelf',kind='찻길',layer=0,nodes=[b,a])
    g.edges.append(shelf)

    def put(e,rows):
        e.pop('fan_adjusted',None)
        set_rows(e,rows,'GSI 2201 / 2701 terrace, OSM footway tie-ins and DEM1 estimated')
        e['keep_sections']=True

    def bank(x,z):
        r=s([x,617.131+(x-392.181)*.471/22.19],
            [x,622.062+(x-382.266)*.453/32.425],z)
        r[8]=0
        return r

    put(shelf,[bank(x,h) for x,h in [(413,141.81),(409,141.91),(405,142.01),
                                      (401,142.16),(397,142.28),(394,142.37)]])
    # Start the path to the west at the open NW corner, rather than
    # stretching the 1.9 m footway down the northern bank of the shelf.
    put(trail,[s([383.10,622.69],[385.02,623.00],142.65),
               s([382.98,623.24],[384.91,623.58],142.69),
               s([382.81,623.96],[384.70,624.60],142.74),
               s([382.56,624.39],[384.41,625.33],142.78),
               s([382.23,624.76],[383.94,626.12],142.81),
               s([381.93,624.98],[383.27,626.65],142.85),
               s([381.55,625.13],[382.55,626.98],142.89)]+trail['rows'][22:])
    put(south,slope([
        ([390.003,613.058],[382.87,613.96],142.60,0),
        ([389.80,612.20],[384.49,612.69],142.44,0),
        ([389.85,611.58],[385.61,611.81],142.30,1),
        ([389.94,611.16],[386.34,611.23],142.14,1),
        ([390.05,610.81],[387.02,610.70],141.98,1),
        ([390.18,610.46],[387.77,610.11],141.82,1),
        ([390.32,610.13],[388.34,609.67],141.66,1),
        ([390.48,609.87],[388.90,609.23],141.50,1),
        ([390.68,609.67],[389.44,608.80],141.34,1),
        ([390.96,609.54],[390.01,608.36],141.183,1)
    ])[1:]+south['rows'][56:])
    # Inner lip just before the turning head. Keep the sharpest point
    # between treads, not in a nearly collapsed riser on the inside.
    r=steps['rows']
    assert np.linalg.norm(np.subtract(r[55][:2],[429.171,625.486]))<.01
    for i,inside in [(53,[429.130,626.621]),(54,[429.011,626.498]),
                     (55,[428.867,626.407]),(56,[428.82,626.412])]:
        r[i]=s(r[i][3:5],inside,r[i][2],r[i][7])
    put(steps,steps['rows'][:70]+[
        s([425.32,624.32],[425.41,626.29],140.81),
        s([424.92,624.10],[424.83,626.09],140.98,1),
        s([424.60,623.85],[424.20,625.76],141.14,1),
        s([424.29,623.54],[423.66,625.32],141.29,1),
        s([424.02,623.20],[423.20,624.89],141.44,1),
        s([423.79,622.84],[422.86,624.47],141.58,1),
        s([423.59,622.48],[422.58,624.06],141.71,1)])
    # A separate 2711 runs down inside the two 2221 banks. At its
    # blind end the DEM straddles two levels, not a second ascent.
    c=g.node([417.057,608.117],138.82)[0]
    assert c==len(nodes)
    nodes.append([417.057,608.117,138.82])
    spur=dict(id='ridge390:spur',kind='계단',layer=0,nodes=[a,c])
    g.edges.append(spur)
    def lower(x):
        return [x,613.058-(x-390.003)*8.322/26.595]
    def flight(x,h,step=1):
        r=s([x,617.131-(x-392.181)*5.475/16.825],lower(x-1.48),h,step)
        r[8]=0
        return r
    rows=[flight(393.30,142.47,0)]
    for x,h,n in [(395.72,141.84,4),(398.86,140.88,6),(401.28,140.25,4),
                  (404.53,139.29,6)]:
        last=rows[-1]
        for i in range(1,n+1):
            rows.append(flight(last[3]+(x-last[3])*i/n,last[2]+(h-last[2])*i/n))
    rows.extend([flight(405.37,139.29,0),flight(407.62,139.21,0),
                 s([409.006,611.656],lower(407.76),139.16),
                 s([412.217,611.197],lower(411.29),139.04),
                 s([417.516,611.497],[416.598,604.736],138.82)])
    put(spur,rows)
    spur['source']='field: 2221 / 2711 dead end, DEM1 lower level and steps estimated'
    landing(nodes,a,[[392.181,622.201],[392.181,617.131],[390.003,613.058],
                     [382.87,613.96],[380.231,616.027],
                     [382.266,622.062],[383.23,622.075],[385.12,622.102]],
            [(south,2),(trail,6),(shelf,0),(spur,1)])
    landing(nodes,b,[[414.691,622.515],[416.768,624.377],[418.243,624.883],
                     [420.092,624.902],[422.446,623.821],[423.54,622.29],
                     [423.952,621.259],[423.619,617.573],[421.669,615.344],
                     [420.07,614.959],[417.852,614.814],[416.615,615.17],
                     [414.371,617.602]],[(shelf,12),(steps,4)])
    forest_fork(g,nodes,south)


def forest_fork(g,nodes,approach):
    """Two unlabelled 2701 arms leave the forest towards the west boundary."""
    from east_fork572 import landing
    from east_ridge530 import flight

    def node(x,y,h):
        n=g.node([x,y],h)[0]
        assert n==len(nodes)
        nodes.append([x,y,h])
        return n

    def strip(road,rows,note):
        set_rows(road,rows,'GSI 2201 / 2701 and DEM1 / '+note+' estimated')
        road['keep_sections']=True

    def row(x,y,u,v,h):
        return s([x,y],[u,v],h)

    pivot=node(400.61,592.70,133.35)
    def arm(name,end):
        e=dict(id='ridge390:'+name,kind='계단',nodes=[pivot,end],layer=0)
        g.edges.append(e)
        return e

    east=arm('east',approach['nodes'][1])
    east.update(shared_end=True,end_mouth=approach.pop('end_mouth'))
    approach['nodes'][1]=pivot
    old=approach['rows']
    # Both edges turn at different stations. Keep a flat turn above
    # the steeper southbound run, with the inside of the turn on the west.
    upper=old[:11]+flight([
        (390.96,609.54,390.01,608.36,141.183),
        (395.18,607.38,394.48,605.99,139.96),
        (399.76,604.96,399.15,603.65,138.85),
        (402.05,603.76,400.89,602.78,138.29)],[0,8,15,19])
    upper+=[row(402.554,603.489,401.206,602.616,138.29),
            row(402.935,602.388,401.21,602.23,138.29)]
    upper+=flight([
        (402.935,602.388,401.21,602.23,138.29),
        (402.599,599.071,401.243,599.057,136.64),
        (402.12,596.73,400.90,596.86,135.33),
        (401.55,593.97,400.35,594.45,133.35)],[0,10,18,30])
    # The two 2201 banks are straight between the intermediate corners.
    for r in upper:
        if 599.12<r[1]<602.21:
            r[3]=round(402.599+(r[4]-599.071)*.336/3.317,3)
            r[5]=round(401.243-(r[6]-599.057)*.037/3.559,3)
            r[0]=round((r[3]+r[5])/2,3)
            r[8]=0
    strip(approach,upper,'north return and stair landings')
    # Keep the mapped east connection. Only the approach to the new
    # landing moves; the far stair endpoints retain their previous levels.
    tail=old[next(i for i,r in enumerate(old) if r[0]>404.4):]
    # Spread the tight inside treads over the unused straight part of
    # the landing before the east bend. Keep each original riser height.
    for r in tail[:-1]:
        for j in (3,5):
            x=r[j]
            if 436.4<x<443.89:
                move=np.interp(x,[436.4,439.68,442.82,443.89],[0,.42,.68,0])
                r[j]=round(x+move,3)
                r[j+1]=round(r[j+1]+move*(.106 if x<(439.68 if j==3 else 439.95) else .257),3)
        r[:2]=np.round((np.array(r[3:5])+r[5:7])*.5,3).tolist()
    strip(east,flight([(401.34,593.00,401.08,591.47,133.35),
                       (402.64,592.57,402.38,591.05,133.65),
                       (404.35,592.37,404.29,590.84,tail[0][2])],[0,2,5])+tail,
          'OSM wooded footway and east tie-in')
    high=arm('upper',node(370.,596.54,136.06))
    plateau=flight([(399.34,592.01,399.326,593.514,133.35),
                    (398.475,592.278,398.55,593.54,133.03),
                    (397.68,592.32,397.73,593.57,132.72)],[0,2,4])
    plateau+=[row(*p) for p in [
        (396.73,592.37,396.79,593.60,132.72),(394.1,592.51,394.16,593.68,133.03),
        (390.28,592.70,390.34,593.81,133.42),(386.86,592.882,386.9,593.92,133.84),
        (384.658,592.997,385.018,593.982,134.00),(380.31,594.84,380.69,595.77,134.54),
        (375.618,596.832,375.731,597.816,135.47),(373.13,596.47,373.02,597.45,135.77),
        (370.,596.022,370.,597.058,136.06)]]
    strip(high,plateau,'upper west arm')
    low=arm('lower',node(370.,578.24,126.46))
    descent=flight([(401.04,591.11,399.843,591.187,133.35),
                    (400.484,588.739,399.491,589.465,131.83)],[0,8])
    descent+=[row(400.484,588.739,399.491,589.465,131.83),
              row(399.877,587.873,398.635,588.72,131.83)]
    descent+=flight([(399.877,587.873,398.635,588.72,131.83),
                     (397.96,587.264,397.03,588.379,130.72),
                     (395.077,586.965,394.83,587.91,129.76),
                     (390.18,585.865,389.98,586.88,128.93)],[0,6,12,17])
    descent+=[row(*p) for p in [(389.34,585.68,389.1,586.69,128.93),
              (385.15,584.74,384.94,585.81,128.32),(381.913,584.008,381.655,585.11,128.07),
              (378.598,582.625,378.095,583.601,127.82)]]
    descent+=flight([(378.598,582.625,378.095,583.601,127.82),
                     (374.1,580.03,373.56,581.01,127.18),
                     (370.58,577.99,370.24,579.09,126.46)],[0,4,9])
    strip(low,descent+[row(370.,577.66,370.,578.82,126.46)],'lower west arm')
    landing(nodes,pivot,[[400.18,594.23],[401.50,593.71],[401.34,593.00],[401.08,591.47],
                         [401.04,591.11],[399.843,591.187],[399.34,592.01],[399.326,593.514]],
            [(east,2),(approach,0),(low,4),(high,6)])
