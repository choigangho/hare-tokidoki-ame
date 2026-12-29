"""N223 ascent, N198 parking edge and north mouth of the footbridge."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from field import section as s


def spread_rise(rows, start, stop, limit):
    """Hold both ends. Limit the rise by the run on each face of the bend."""
    part=rows[start:stop+1]
    cuts=np.asarray(part)
    a,b=cuts[:-1,3:5],cuts[:-1,5:7]
    c,d=cuts[1:,5:7],cuts[1:,3:5]
    # Same diagonal as roads.gd. Perpendicular distances, not lengths
    # along the banks: a diagonal bank can hide a near-vertical face.
    def altitude(edge,offset):
        area=edge[:,0]*offset[:,1]-edge[:,1]*offset[:,0]
        return area/np.linalg.norm(edge,axis=1)
    run=np.minimum(altitude(b-a,c-b),altitude(c-d,d-a))
    assert np.all(run>0)
    # Retain the original variation where possible. Share excess rise
    # with neighbouring panels in proportion to the available run.
    dz=np.diff(cuts[:,2])
    assert np.all(dz>0)
    # Use whole millimetres so rounding cannot create a steep short face.
    rise=round(1000*(cuts[-1,2]-cuts[0,2]))
    capacity=np.floor(1000*limit*run).astype(int)
    assert capacity.sum()>=rise
    kept=np.minimum(np.rint(1000*dz).astype(int),capacity)
    room=capacity-kept
    spare=rise-kept.sum()
    extra=np.rint(np.cumsum(room)*spare/max(1,room.sum()))
    z=cuts[0,2]+(np.cumsum(kept)+extra)/1000
    for r,h in zip(part[1:-1],z[:-1],strict=True):
        r[2]=round(float(h),3)


def contours(pairs):
    '''Interpolate each measured bank independently over the mean bank run.'''
    from scipy.interpolate import PchipInterpolator
    d=np.diff(pairs,axis=0)
    t=np.r_[0,np.cumsum((np.linalg.norm(d[:,:2],axis=1)+np.linalg.norm(d[:,2:4],axis=1))/2)]
    line=PchipInterpolator(t,pairs,axis=0)
    cuts=[u for a,b in zip(t,t[1:]) for u in np.linspace(a,b,int(np.ceil((b-a)/.44)),endpoint=False)]
    return [s(row[:2],row[2:4],row[4]) for row in line(cuts+[t[-1]])]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'road68' not in by:return
    lane,hill,deck=[by[k] for k in ('road48','road68','bridge')]
    # GSI ends at the rail guard and parking fence. Infer only the
    # missing inside return from the downstream bridge cross section.
    ring=[[244.15,113.1],[250.16,115.99],[251.56,112.2],[249.60,110.73],
          [248.74,110.08],[244.30,110.65]]
    join=junction(g,nodes[hill['nodes'][0]],ring,'N198 N223 / GSI 2201 / bridge return estimated')
    for k in ('rounded_corners','measured_sections','survey_sections'):
        hill.pop(k,None)
    join(hill,0,[s([243.83,113.56],[249.65,116.68],9.646),
                 s([243.51,114.03],[249.12,117.39],9.733),
                 s([243.24,114.42],[248.62,118.07],9.829)]+hill['rows'][21:],hill['nodes'][1])
    # N198 looking uphill: the parking fence runs diagonally across
    # the apron. Carry the line from the bridge through the four
    # skew cuts to the ascent, without moving either edge.
    throat=hill['rows'][:6]
    start=np.array(throat[0][:2])
    climb=throat[-1][:2]-start
    for row in throat[1:-1]:
        t,u=np.linalg.solve(np.column_stack([climb,np.subtract(row[3:5],row[5:7])]),
                            row[3:5]-start)
        assert 0<t<1 and .5<u<.7
        row[:2]=np.round(start+t*climb,3).tolist()
    join(deck,2,deck['rows'][6:],deck['nodes'][1])
    deck['source']+=' / GSI 2223+2713, N198 N232 N239 / rail inset estimated'
    cap(nodes,lane,ring,4,lane['rows'][:89]+[
        s([243.41,109.98],[245.81,107.84],9.131),
        s([243.83,110.30],[246.73,108.55],9.283),
        s([244.10,110.50],[247.77,109.34],9.435)])
    lane.update(bank_cuts=rail_banks(lane['rows']),bank_shades=[.47,.64])
    lane['source']+=' / N260 N251 N238 N223 rail and gutter, cover widths estimated'
    parking_return(lane,hill,ring,nodes[hill['nodes'][0]])

    # N189: cut the west incline back to the corner of the garage.
    # The upper edge under the stair and the tile entrance stay put.
    west,plaza=by['road43'],by['road67']
    # N179 east: the raised drive starts above the parking gate.
    # N189 and N198 look back across the separate lower opening.
    ring=[[235.4,124.23],[235.96,129.68],[236.30,129.8],[238.17,129.96],
          [239.20,130.20],[242.18,130.89],[242.14,129.23],
          [242.33,128.10],[242.828,126.273],[236.942,121.84]]
    hub=nodes[west['nodes'][0]]
    join=junction(g,hub,ring,'N189 garage / GSI 2201 / plaza levels estimated',[0,4,5,7,8])
    for k in ('rounded_corners','measured_sections','survey_sections'):
        west.pop(k,None)
    join(west,0,[s([235.005,124.52],[235.48,129.14],11.01),
                 s([234.68,124.94],[235.04,129.19],11.097),
                 s([234.36,125.36],[234.65,129.23],11.184)]+west['rows'][17:],west['nodes'][1])
    join(plaza,4,[s([239.20,130.89],[242.20,131.23],11.20),
                  plaza['rows'][-1]],plaza['nodes'][1])
    plaza['rows'][1][2]=11.13
    for row,x in zip(plaza['rows'][1:3],[240.26,240.33],strict=True):
        f=(x-row[3])/(row[5]-row[3])
        row[:2]=[x,round(row[4]+f*(row[6]-row[4]),3)]
    plaza['side_heights']=[[r[2],r[2]] for r in plaza['rows']]
    cap(nodes,hill,ring,8,hill['rows'][:32])
    # Keep the incoming line of travel through the broad diagonal cut.
    # Its midpoint is about 0.85 m west of the line through the gate.
    hill['rows'][-2][:2]=[240.55,124.557]
    spread_rise(hill['rows'],26,32,.16)
    hill['source']+=' / N189 plaza'
    heights=[10.914,10.914,10.95,11.05,11.13,11.13,11.13,10.914,10.914,10.914]
    west.pop('junction')
    west.update(paving=[[*p,z] for p,z in zip(ring,heights,strict=True)],
                paving_center=hub,paving_sides=[1,2,3,6,9])
    parking_drives(g,nodes,join,hill,plaza,by["tile-s"])

    # N172 to N143. Follow the base of the retaining wall around the
    # bend. At N159 the DEM climbs onto the wall, hiding the incline.
    up,spur=by['road41'],by['road42']
    ring=[[220.89,134.46],[223.34,135.62],[223.57,135.13],[222.03,132.18],
          [221.89,131.84],[221.14,133.24]]
    join=junction(g,nodes[up['nodes'][0]],ring,'N180 N163 wall foot and gate / inferred level junction')
    lower=[
        (235.4,124.23,235.96,129.68,10.914),
        (234.82,125.59,235.39,130.014,11.072),
        (234.05,126.49,234.48,130.162,11.266),
        (233.36,126.649,233.88,130.19,11.38),
        (232.47,126.69,233.15,130.211,11.50),
        (231.27,126.96,232.32,130.21,11.69),
        (230.34,127.22,231.3,130.29,11.87),
        (229.4,127.51,230.31,130.45,12.04),
        (228.4,127.723,229.36,130.7,12.21),
        (227.46,127.95,228.57,131.07,12.38),
        (226.34,128.31,227.8,131.4,12.53),
        (225.46,129.02,226.95,131.6,12.69),
        (224.7,129.71,226.11,132.15,12.84),
        (223.89,130.31,225.58,132.63,12.98),
        (223.03,131.23,225.28,133.1,13.12),
        (222.59,131.66,224.66,133.89,13.20),
        (222.15,132.07,224.19,134.56,13.26),
        (*ring[3],*ring[2],13.297)]
    cap(nodes,west,ring,2,west['rows'][:2]+contours(lower)[1:-1])
    bend=next(i for i,row in enumerate(west['rows']) if row[3]==229.4)
    spread_rise(west['rows'],1,bend,.30)
    spread_rise(west['rows'],bend,len(west['rows'])-2,.21)
    west['source']+=' / N189 N172 N169 N180, two drain bends behind mask estimated'
    # N143: the inner railing turns more sharply than the outer wall.
    # The short lines on the approach are joints in a continuous slope.
    upper=[
        (*ring[0],*ring[1],13.297),
        (220.26,135.69,222.57,136.73,13.65),
        (219.83,136.59,221.99,137.56,13.83),
        (219.35,137.47,221.43,138.42,13.98),
        (218.90,138.36,220.85,139.26,14.13),
        (218.40,139.26,220.50,140.14,14.28),
        (217.90,140.14,220.23,141.11,14.46),
        (217.36,141.00,219.82,142.02,14.65),
        (216.88,141.90,219.40,142.91,14.81),
        (216.36,142.77,219.02,143.83,14.97),
        (215.975,144.11,218.59,145.26,15.21),
        (215.82,144.69,218.425,145.79,15.32),
        (215.56,145.65,218.08,146.69,15.52),
        (215.32,146.64,217.79,147.65,15.73),
        (215.09,147.67,217.46,148.61,15.90),
        (214.798,148.58,217.155,149.57,16.05),
        (214.58,149.65,216.815,150.72,16.41),
        (214.05,150.5,216.63,151.39,16.65),
        (213.56,151.19,216.32,152.42,16.86),
        (213.12,151.72,215.92,153.47,17.04),
        (212.77,152.02,215.674,154.64,17.19),
        (212.48,152.16,215.321,155.427,17.34),
        (212.17,152.25,214.795,155.905,17.49),
        (211.87,152.27,213.85,156.072,17.61),
        (211.55,152.24,212.67,155.85,17.74),
        (210.79,152.1,211.35,155.24,17.93),
        (209.65,151.89,208.88,154.57,18.15),
        (208.38,151.59,207.85,154.16,18.56),
        (207.9,151.46,207.37,154.03,18.67),
        (206.92,151.25,206.38,153.85,18.90),
        (205.94,151.08,205.36,153.86,19.14)]
    keep=[r for r in up['rows'] if r[0]<204.5]
    join(up,0,contours(upper)[1:]+keep,up['nodes'][1])
    post=next(i for i,row in enumerate(up['rows']) if row[3]==215.09)
    spread_rise(up['rows'],1,post,.32)
    spread_rise(up['rows'],post,len(up['rows'])-len(keep),.32)
    up['source']+=' / N163 N159 N155 N143 N144 N152, wall shadow and turn estimated'
    for k in ('rounded_corners','measured_sections','survey_sections'):
        spur.pop(k,None)
    rise=spur['rows'][:39]
    rise+=contours([
        (212.88,128.552,213.716,127.463,15.21),
        (213.95,128.93,214.786,127.841,14.97),
        (215.06,129.08,215.916,128.04,14.76),
        (216.06,129.49,216.968,128.43,14.56),
        (217.10,130.035,217.936,129.04,14.33),
        (218.33,130.94,219.01,129.82,14.06),
        (219.34,131.71,220.,130.59,13.78),
        (220.28,132.61,221.03,131.23,13.52),
        (*ring[5],*ring[4],13.297)])[1:-1]
    cap(nodes,spur,ring,4,rise)
    spur['source']+=' / N180 N163 branch, gate and drainage width estimated'

    if 'R44out' in by:
        bath_corner(g,nodes,by)


def bath_corner(g,nodes,by):
    from east_switchback import relocate
    from field import graded_return, replace
    steps,link,east,down=[by[k] for k in ('bath_steps','R44out','road42','road45:0')]
    # The six noses are on the garden side of the GSI road edge,
    # not across the through lane. Preserve bath_path.py FOOT/RUN/LEVELS.
    ring=[[197.71,119.956],[197.88,118.826],[197.62,118.751],
          [195.706,118.704],[195.554,119.634],[195.96,120.38],[197.64,120.53]]
    arm=junction(g,nodes[link['nodes'][0]],ring,'bath_path foot / GSI 2201 / apron estimated',[0,3,5])
    flight=[by['bath_path']['rows'][-1]]
    for y,z in [(122.56,19.125),(122.21,18.93),(121.86,18.75),
                (121.51,18.57),(121.16,18.39),(120.81,18.22)]:
        flight.append(s([197.64,y],[195.96,y],z,1))
    flight.append(s([197.64,120.67],[195.96,120.62],18.22))
    cap(nodes,steps,ring,5,flight)
    steps['source']='field: bath_path.py LEVELS / story link, not visible at N201 and N203'
    # The wall turns before the descending lane. Use a graded fan so
    # that the drop starts inside the bend without a second surface.
    hub=link['nodes'][1]
    relocate(g,nodes,hub,[200.30,120.05,17.57])
    arm(link,0,[s([198.08,120.102],[198.267,118.899],18.147),
                s([198.521,120.311],[198.676,118.956],18.046),
                s([198.979,120.522],[199.12,119.003],17.906),
                s([200.23,120.38],[200.37,119.72],17.57)],hub)
    link['shared_end']=True
    east['rows'][:6]=[s([200.14,120.33],[200.46,119.77],17.57),
                      s([201.14,121.38],[202.22,119.47],17.56),
                      s([201.53,121.61],[202.60,119.71],17.558)]
    for row,z in zip(east['rows'][3:9],[17.562,17.601,17.634,17.658,17.673,17.68],strict=True):
        row[2]=z
    east['shared_start']=True
    # The old survey guide is offset toward the bath side. The
    # straight 2201 banks agree through the next eight metres.
    for row in east['rows'][3:21]:
        row[:2]=s(row[3:5],row[5:7],row[2])[:2]
    east['source']+=' / lanes_l2 road45 upper fork estimated'
    # The bare DEM samples include the high stone bank. N204 and
    # N206 see a much narrower mouth between the red and grey corners.
    # Keep an estimated crest between the ramp and the eastward lane.
    slope=[s([200.59,120.16],[200.01,119.94],17.57),
           s([201.312,119.114],[200.268,118.526],17.416),
           s([201.437,118.632],[200.448,118.178],17.262),
           s([201.604,118.173],[200.616,117.754],17.085),
           s([201.795,117.732],[200.745,117.328],16.892),
           s([201.973,117.316],[200.897,116.924],16.709),
           s([202.135,116.914],[201.055,116.506],16.52)]
    replace(down,slope+down['rows'][10:],'N203/204/206 + GSI 2201 / crest elevation estimated')
    down['shared_start']=True
    ring=[]
    for row,incoming in [(link['rows'][-2],True),(down['rows'][1],False),(east['rows'][1],False)]:
        a,b=row[3:5]+[row[2]],row[5:7]+[row[2]]
        ring.extend([a,b] if incoming else [b,a])
    # 2201 breaks at (199.82,119.04) and (200.30,120.88). Keep
    # the house corner at (201.55,119.06) sharp. Fit the two returns
    # independently within their sloped faces, without changing grade.
    def bend(i,control):
        return graded_return(ring,nodes[hub],i,control,(.22,.45,.68,.84))
    outline=ring[:2]+bend(1,(199.82,119.04))+ring[2:]+bend(5,(200.30,120.88))
    down.update(paving=outline,paving_center=nodes[hub],paving_sides=[1,2,3,4,5,7,9,10,11,12,13])
    for e in (link,down,steps):
        for k in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(k,None)


def parking_drives(g,nodes,join,hill,plaza,tile):
    # Left and right margins measured independently on the aerial.
    # Above the retaining edge the lane climbs to B2488. Below it,
    # the vehicle aisle runs between parked rows, not onto the rail bank.
    def drive(key,mouth,z,points,source):
        rows=[s([x,y],[u,v],h) for x,y,u,v,h in points]
        edge=dict(id=key,kind='찻길',layer=0,steps=0)
        join(edge,mouth,rows,g.node(rows[-1][:2],rows[-1][2])[0])
        assert edge["nodes"][1]==len(nodes)
        nodes.append(rows[-1][:3])
        edge['rows'][1][2]=z
        edge['source']='field: '+source+' / GSI aerial + DEM1, margins and end estimated'
        g.edges.append(edge)
        return edge

    upper=drive('N179:upper',5,11.13,[
        (242.55,131.60,243.00,129.43,11.14),
        (242.98,132.31,243.91,129.65,11.17),
        (243.55,132.98,244.79,130.04,11.21),
        (244.41,133.65,245.95,130.63,11.28),
        (245.65,134.38,247.72,131.54,11.42),
        (247.56,135.34,249.86,132.76,11.69),
        (250.02,136.56,252.12,133.96,12.05),
        (252.59,137.72,254.35,135.02,12.36),
        (255.47,138.92,257.14,136.16,12.63),
        (258.49,140.14,260.05,137.34,12.81),
        (261.42,141.32,262.98,138.52,12.96),
        (264.12,142.39,265.56,139.56,13.03),
        (266.63,143.38,268.02,140.49,13.04),
        (268.60,144.12,269.95,141.24,13.04),
        (270.03,144.60,271.33,141.81,13.05),
        (271.27,145.00,272.49,142.30,13.08)],'N179 h090 upper drive')
    lower=drive('N189:lot',7,10.914,[
        (243.22,128.22,243.58,125.98,10.91),
        (244.04,128.26,244.30,125.56,10.82),
        (245.22,128.14,245.40,125.04,10.67),
        (246.61,127.76,246.81,124.37,10.47),
        (248.21,127.33,248.47,123.70,10.24),
        (249.47,127.14,250.23,123.41,10.07),
        (250.72,127.17,251.61,123.58,9.98),
        (252.04,127.50,253.45,124.23,9.94),
        (254.67,128.61,256.15,125.39,9.93),
        (257.30,129.85,258.83,126.67,9.94),
        (260.37,131.36,261.94,128.18,9.95),
        (263.21,132.82,264.78,129.65,9.96),
        (266.13,134.36,267.74,131.24,9.98),
        (268.68,135.65,270.26,132.64,10.00),
        (270.62,136.58,272.10,133.67,10.02)],'N189 h090 N198 h000 / plaza.LOT')

    # The railings stop short of the plaza. Tie both entrance flares
    # directly to the existing edges; do not move the locked tile path.
    def edge(r,i):
        return r[i:i+2]+[r[2]]
    upper['paving']=([edge(r,5) for r in plaza['rows'][1:]]+
        [edge(tile['rows'][1],5),[243.38,134.16,11.53],[244.56,134.31,11.46]]+
        [edge(r,3) for r in upper['rows'][6:1:-1]])
    upper['paving_sides']=[3,4,5]
    lower['paving']=([edge(r,5) for r in lower['rows'][1:6]]+
        [edge(r,5) for r in hill['rows'][24:32]])
    lower['paving_sides']=[4]


def depot_banks(by):
    """N285 crossing to N274 and LN094. Both entrances retain their seams."""
    from scipy.interpolate import PchipInterpolator

    # Independent offsets along a surveying baseline, heading 58 degrees.
    # From the white corner to the drain inlet the verge opens into a
    # paved apron. Across the road the rail bends out around the pole.
    profile=np.array([
        # distance, frontage, gutter seam, rail, level
        (7.62,2.93,2.93,-1.54,3.791),(8.86,2.64,2.64,-1.78,3.914),
        (10.27,2.71,2.71,-1.722,4.104),(12.40,2.754,2.754,-1.618,4.36),
        (14.47,2.811,2.811,-1.533,4.568),(15.97,2.889,2.889,-1.442,4.702),
        (17.02,3.15,3.15,-1.37,4.775),(17.9,3.37,3.37,-1.33,4.84),
        (18.66,3.42,3.42,-1.29,4.89),(19.5,3.63,3.55,-1.256,4.935),
        (19.90,3.76,3.51,-1.237,4.969),(21.4,4.05,3.325,-1.202,5.09),
        (22.98,3.79,3.062,-1.126,5.225),(24.10,3.587,2.818,-1.095,5.354),
        (24.36,3.537,2.758,-1.103,5.381),(24.73,3.466,2.69,-1.50,5.413),
        (25.38,3.218,2.532,-2.532,5.47),(26.48,2.942,2.294,-2.528,5.563),
        (27.73,2.601,2.026,-2.361,5.681),(29.17,2.187,1.611,-2.106,5.832),
        (30.21,1.873,1.264,-2.39,6.009),(31.11,1.67,1.05,-2.52,6.083)])
    fit=PchipInterpolator(profile[:,0],profile[:,1:])
    origin=np.array([184.,67.2])
    axis=np.array([np.cos(np.deg2rad(32.)),np.sin(np.deg2rad(32.))])
    normal=axis[::-1]*[-1,1]
    west,east=by['R47'],by['road47']
    # road47 is stored in reverse. Keep node 32 fixed and publish a
    # single cross section at the common endpoint.
    for e,reverse in [(west,False),(east,True)]:
        cuts=[None]
        for i,row in enumerate(e['rows'][1:],1):
            x,y=row[:2]
            left,right=np.array(row[3:7]).reshape(2,2)
            if reverse:left,right=right,left
            s=(left-origin)@axis
            front,drain=fit(s)[:2]
            if i>1:
                left+=normal*(front-(left-origin)@normal)
                right+=normal*(fit((right-origin)@axis)[2]-(right-origin)@normal)
                l,r=np.round([left,right],3)
                row[3:7]=[*r,*l] if reverse else [*l,*r]
                if i<len(e['rows'])-1:
                    row[2]=round(float(fit((np.array([x,y])-origin)@axis)[3]),3)
                left,right=l,r
            if reverse:
                cuts.append([round(float((drain-(right-origin)@normal)/((left-right)@normal)),6)])
        if reverse:
            t=west['rows'][-1]
            e['rows'][-1][3:7]=t[5:7]+t[3:5]
            e.update(bank_cuts=cuts,bank_shades=[.64,.47])
        e['source']+=' / N308 N285 N274 N256 gutter and rail, grade estimated'


def rail_banks(rows):
    """Measure the asphalt independently of the kerb and drain cover."""
    from scipy.interpolate import PchipInterpolator

    # Metres from the LN094 junction, positive towards the front doors.
    # N256 and N260 face both ways along the steps in front of the house.
    # The outer edge of the gutter turns again at the N251 gate. Do not
    # extend the edge of the parking apron as if it were the street edge.
    profile=np.array([
        # along, outer lip, asphalt at gutter, rail side
        (1.79,1.734,1.167,-1.678),(2.8,1.535,1.091,-1.612),
        (4.5,1.365,1.009,-1.572),(6.1,1.344,1.004,-1.752),
        (7.8,1.396,1.009,-1.869),(9.55,1.361,.930,-1.586),
        (11.36,1.314,.838,-1.470),(13.0,1.262,.747,-1.441),
        (15.3,1.086,.592,-1.489),(16.25,.995,.493,-1.511),
        (17.52,.549,.409,-1.482),(18.68,.502,.376,-1.476),
        (20.21,.465,.297,-1.596),(22.57,.401,.201,-1.800),
        (24.05,.372,.216,-1.891),(25.55,.403,.249,-1.937),
        (27.30,.456,.279,-1.954),(28.5,.534,.336,-1.951),
        (29.72,.683,.396,-1.927),(31.48,.842,.411,-1.902),
        (33.73,.925,.511,-1.894),(36.02,.986,.598,-1.907),
        (37.83,1.008,.596,-1.992),(39.87,.971,.547,-2.054),
        (40.72,1.019,.502,-2.063),(41.5,1.147,.486,-2.071),
        (42.52,1.280,.467,-1.988),(44.2,1.280,.46,-1.931),
        (45.69,1.280,.418,-1.881)])
    fit=PchipInterpolator(profile[:,0],profile[:,1:])
    origin=np.array([211.40,83.68])
    axis=np.array([37.93,29.23])
    axis/=np.linalg.norm(axis)
    normal=axis[::-1]*[-1,1]
    cuts=[None]
    for i,row in enumerate(rows[1:-1],1):
        l,r=np.asarray(row[3:7]).reshape(2,2)
        west,drain,_=fit((l-origin)@axis)
        east=fit((r-origin)@axis)[2]
        if 1<i<len(rows)-2:
            l=l+normal*(west-(l-origin)@normal)
            r=r+normal*(east-(r-origin)@normal)
            row[3:7]=np.round([*l,*r],3).tolist()
            row[8]=1
        l,r=np.asarray(row[3:7]).reshape(2,2)
        cuts.append([round(float(((l-origin)@normal-drain)/((l-r)@normal)),6)])
        # Return to the existing guide and junction at the bridge.
        if 1<i<=88:
            amount=np.interp((l-origin)@axis,[1.79,6,16,30,37,40.73],[.0,.8,1.,1.,.82,0.])
            line=(l+r)*.5
            row[:2]=np.round((1-amount)*np.array(row[:2])+amount*line,4).tolist()
    return cuts+[None]



def parking_return(lane,hill,ring,hub):
    """N223 rail-side gutter and the open apron up to the N198 plaza."""
    from runpy import run_path
    from survey import ROOT
    plan=run_path(str(ROOT/'tools/world/car_park.py'))
    def point(a,d):
        x,z=plan['ORIGIN']+a*plan['U']+d*plan['N']
        return np.round([x,-z,plan['level'](a,d)],3).tolist()

    # DEM1 along the gutter reaches 9.21 before the fence. Along the
    # rail the same oblique cut is already close to the 9.57 bridge.
    rows=lane['rows']
    sides=[[row[2],row[2]] for row in rows]
    for i,(left,right) in enumerate([(8.94,8.944),(8.99,8.998),(9.068,9.135),
                                      (9.13,9.26),(9.171,9.391),(9.201,9.49)],87):
        row=rows[i]
        v=np.subtract(row[5:7],row[3:5])
        t=np.dot(np.subtract(row[:2],row[3:5]),v)/np.dot(v,v)
        row[2]=round(left+t*(right-left),5)
        sides[i]=[left,right]
    lane['side_heights']=sides
    hill.pop('junction')
    heights=[9.57]*4+sides[-2][::-1]
    hill.update(paving=[[*pt,z] for pt,z in zip(ring,heights,strict=True)],
                paving_center=hub,paving_sides=[1,3])
    # Both adjoining surfaces share the complete gutter and the short
    # return to the plaza. Follow the uphill drive to avoid a sliver.
    west,back=plan['WEST'],plan['BACK']
    boundary=[point(west,-.25),point(west,back),point(1,back),
              point(7,back)]+[r[3:5]+[r[2]] for r in hill['rows'][7:0:-1]]
    boundary.extend(rows[i][3:5]+[sides[i][0]] for i in range(92,57,-1))
    lane.update(paving=boundary,paving_center=point(7.5,-1.8),
                paving_sides=[0,1,2,3,len(boundary)-1])
    hill['source']+=' / N223 parking lip DEM1, grade estimated'
    lane['source']+=' / N223 N198 CarPark yard and DEM1 gutter, crossfall estimated'
