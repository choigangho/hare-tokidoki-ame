"""Curved flights below the hilltop forecourt, F125 through F108."""
import json
import numpy as np
from scipy.interpolate import PchipInterpolator
from survey import ROOT
from field import section,replace
from arcade_end import reverse


def connect(g):
    by={e['id']:e for e in g.edges}
    hill,road=by['stone-ridge'],by['road14']
    plan=json.loads((ROOT/'game/world/districts/west/HotelYard.json').read_text())
    steps,slope=plan['steps'],plan['slope']
    # LN003 and LN006 both trace parts of the same climb. F108 looks
    # straight down it. Neither an extra fork nor the 12 mm stub exists.
    obsolete=[by[k] for k in ('LN003','LN006:0','LN006:1')]
    for n in (obsolete[0]['nodes'][0],obsolete[-1]['nodes'][1]):
        obsolete.append(next(a for a in g.edges if a['nodes']==[n,road['nodes'][1]]))
    old={n for e in obsolete for n in e['nodes']}-{road['nodes'][1]}
    for e in obsolete:g.edges.remove(e)
    assert not any(old.intersection(e['nodes']) for e in g.edges if e is not hill)
    # Both rails are sampled independently. Offsets in units of the
    # stone_ridge baseline interval, not metres. Lip tilt and spacing
    # fitted jointly to the left and right ends visible at F125/F118.
    original=np.array(hill['rows'][:34])
    assert original[-1,2]==steps['low']
    at=np.arange(len(original))
    left=PchipInterpolator(at,original[:,3:5])
    right=PchipInterpolator(at,original[:,5:7])
    # index, left and right offsets, residual rise at the tread (m)
    marks=np.array([[0,0,0,0],[5,0,0,0],
        [9,-.44,.91,0],[10,-.37,.65,-.003],[11,-.22,.35,-.012],
        [12,-.14,.14,-.026],[13,-.05,.09,-.021],[14,0,.08,-.012],
        [15,.03,.08,.006],[16,.03,.07,.019],[19,0,0,0],
        [22,.13,-.22,-.025],[23,.13,-.10,-.009],[24,.12,.01,.005],
        [25,.06,.02,.002],[26,.04,.03,0],[27,.03,.06,-.001],
        [28,.03,.08,0],[29,.03,.09,.002],[33,0,0,0]])
    offsets=PchipInterpolator(marks[:,0],marks[:,1:])(at)
    rows=[hill['rows'][0]]
    # Exclude the drainage verge and the shoulder against the block
    # wall. Estimate the exposed width from the two uphill views.
    inset=PchipInterpolator([0,5,9,15,22,28,33],
        [[0,0],[.13,.06],[.21,.09],[.19,.09],[.17,.09],[.13,.07],[0,0]])(at)
    for i,(dl,dr,dz) in enumerate(offsets[1:],1):
        a,b=left(i+dl),right(i+dr)
        rows.append(section(a+inset[i,0]*(b-a),b-inset[i,1]*(b-a),original[i,2]+dz,1))
    def cut(strip,t):
        a,b=[np.array(strip[k]) for k in ('left','right')]
        return section(a[0]+t*(a[1]-a[0]),b[0]+t*(b[1]-b[0]),
                       strip['low']+t*(strip['high']-strip['low']),int(strip is steps))
    # Retain the surveyed upper run where individual noses are occluded.
    for i in range(1,steps['count']+1):
        rows.append(cut(steps,i/steps['count']))
    hill['paved_strip']['last']=len(rows)-1
    rows.extend(cut(slope,i/5) for i in range(1,6))
    # Visible stone faces only. At 640 px / 90 degrees, approximate
    # height = image height * forward depth / 320. Keep the main
    # estimate under deep shadow or where the lip is less than 8 px.
    faces=[hill['paved_strip']['riser'] if r[7] else 0 for r in rows]
    faces[9:16]=[.12,.13,.14,.15,.13,.14,.14]
    faces[22:28]=[.13,.12,.11,.11,.11,.11]
    hill['riser_m']=faces
    hill['nodes'][1]=road['nodes'][1]
    src='F125/F118/F116/F108, stone_ridge.CLIMB + HotelYard steps/slope, lip fit estimated'
    replace(hill,rows,src)
    # Match the forecourt's two sides separately around the inside turn.
    entry=reverse(rows[-1])
    g.nodes.pop(tuple(np.round(road['rows'][-1][:2],3)))
    g.nodes[tuple(entry[:2])]=[road['nodes'][1],entry[2]]
    head=[r for r in road['rows'] if r[1]>268.8]
    corners=[((74.53,268.03),(71.19,267.43),103.48),
             ((75.35,267.60),(71.63,266.22),103.40),
             ((75.80,266.30),(72.18,265.02),103.27),
             ((77.30,264.90),(73.44,263.23),103.12),
             ((80.,263.75),(75.19,262.13),102.94),
             ((82.60,263.55),(76.85,261.56),102.80),
             ((84.50,263.60),(77.93,260.72),102.67),
             ((86.32,261.81),(78.60,259.86),102.51),
             ((86.16,259.68),(78.82,259.22),102.40),
             ((84.20,257.55),(78.81,258.91),102.31)]
    # Round each corner inside its measured footprint. Interpolate both
    # sides at the same station to avoid crossing the inner fan.
    control=np.array([head[-1]]+[section(*p) for p in corners]+[entry])
    apron=[]
    for a,b,c in zip(control,control[1:],control[2:]):
        for t in (0,.25,.5,.75):
            row=(1-t)**2*(a+b)/2+2*t*(1-t)*b+t*t*(b+c)/2
            apron.append(section(row[3:5],row[5:7],row[2]))
    road.update(rows=head+apron+[entry],keep_sections=True,estimated=True,
                source='field: road14 GSI 2201/2221 + F108 HotelYard, forecourt grade estimated')
    yard_stairs(g,road)
    parking(g,road,plan)


def yard_stairs(g,road):
    """F057 to F061. The open stair stops on the fenced terrace."""
    from arcade_end import junction
    rows=road['rows']
    # Follow the middle of the asphalt, excluding the high parcel edge.
    # Retain both the northern boundary and the hotel apron tie-in.
    y=[340,335,331,326,321,317,313,309,305,301,297,292,286,280,274,269]
    z=[113.179,112.48,111.72,110.64,109.64,108.92,108.30,107.80,
       107.30,106.82,106.36,105.78,105.12,104.47,103.91,103.60]
    height=PchipInterpolator(y[::-1],z[::-1])
    for r in rows:
        if 269<=r[1]<340:r[2]=round(float(height(r[1])),3)
    # Re-space the cuts along each GSI 2201 bank separately where
    # the heading changes. Keep the gutter at the bend, not a spike.
    for i,(left,right) in enumerate([
        ((78.63,311.59),(74.53,313.25)),
        ((78.53,311.25),(74.34,312.78)),
        ((78.43,310.92),(74.14,312.27)),
        ((78.32,310.56),(73.96,311.73)),
        ((78.21,310.20),(73.85,311.14)),
        ((78.10,309.84),(73.78,310.57)),
        ((77.99,309.48),(73.73,310.08)),
        ((77.88,309.12),(73.68,309.63))],71):
        rows[i]=section(left,right,height((left[1]+right[1])/2))
    assert rows[86][:2]==[75.416,305.822] and rows[92][:2]==[75.12,303.148]
    north,south=rows[86],rows[92]
    center=rows[89][:3]
    ring=[south[3:5],south[5:7],north[5:7],north[3:5],rows[87][3:5],rows[90][3:5]]
    src='F057/F061 GSI 2201 + DEM1 / drain and yard landing estimated'
    arm=junction(g,center,ring,src)
    upper=dict(id='road14:north',kind=road['kind'],layer=0,steps=0)
    start,end=road['nodes']
    arm(road,0,rows[93:],end)
    arm(upper,2,[],start)
    upper.update(rows=rows[:87]+[reverse(upper['rows'][0])],
                 nodes=[start,road['nodes'][0]],shared_end=True,end_mouth=2)
    del upper['shared_start'],upper['mouth']
    g.edges.append(upper)
    road['rows'][1]=south
    road.pop('junction')
    road['source']+=' / F108 HotelYard'
    road.update(paving=[[*pt,h] for pt,h in zip(ring,[south[2]]*2+[north[2]]*2+[center[2]]*2)],
                paving_center=center,paving_sides=[1,3,5])
    # F061 180: oblique foot across the gutter. Count from the
    # shaded toe towards the skyline. The last lip is partly hidden.
    flight=dict(id='F061:yard',kind='계단',layer=0,steps=11)
    cuts=[section([x,y],[u,v],h,step) for x,y,u,v,h,step in [
        (77.52,305.10,77.33,303.82,107.24,0),
        (77.80,305.05,77.62,303.76,107.40,1),
        (78.08,305.00,77.91,303.69,107.56,1),
        (78.37,304.94,78.20,303.63,107.73,1),
        (78.67,304.88,78.49,303.56,107.90,1),
        (78.96,304.82,78.78,303.50,108.06,1),
        (79.25,304.76,79.07,303.44,108.23,1),
        (79.55,304.70,79.37,303.38,108.40,1),
        (79.85,304.64,79.66,303.32,108.56,1),
        (80.14,304.58,79.95,303.26,108.72,1),
        (80.43,304.52,80.24,303.20,108.89,1),
        (80.73,304.46,80.54,303.14,109.05,1),
        (81.68,304.25,81.49,302.93,109.07,0)]]
    arm(flight,4,cuts,g.node(cuts[-1][:2],cuts[-1][2])[0])
    g.edges.append(flight)
    lookout(g,flight)
    upper_park(g,upper)


def parking(g,road,plan):
    """Open the west drive opposite the hotel, above the last ramp."""
    from arcade_end import junction
    rows=road['rows']
    north,east=rows[86],rows[101]
    assert north[:2]==[73.611,266.584] and east[:2]==[79.645,262.554]
    center=[75.2,263.55,103.10]
    ring=[east[3:5],east[5:7],[76.10,260.70],[66.46,261.91],
          [69.28,264.02],north[5:7],north[3:5]]+[r[3:5] for r in rows[88:99:3]]
    arm=junction(g,center,ring,'F104/F108/F110 HotelYard / parking apron estimated',[0,2,5])
    bend=dict(id='road14:hotel',kind='찻길',layer=0,steps=0)
    # Under the hotel eave the long outer edge wraps around the short
    # corner of the parapet. Keep the 102.2 m sill level across its width.
    def crossfall(edge,left,right):
        heights=np.column_stack([left,right]).round(5).tolist()
        edge['side_heights']=[[center[2],center[2]]]+heights
        for row,pair in zip(edge['rows'][1:],heights,strict=True):
            row[2]=round(sum(pair)/2,4)

    arm(bend,0,rows[102:],road['nodes'][1])
    bend['rows'][1]=east
    # The door side passes HotelYard level marks at (84.8,262.8)
    # and (84,257.4). It drops over 11.9 m, the inside over 3.65 m.
    # Ease the inside corner into the flat top of the stone steps.
    def profile(col,stations,levels):
        bank=np.asarray(bend['rows'][1:])[:,col:col+2]
        chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(bank,axis=0),axis=1))]
        return PchipInterpolator(chain[stations],[east[2],*levels,bank_end])(chain)

    bank_end=bend['rows'][-1][2]
    crossfall(bend,profile(3,[0,4,9,16,-1],[102.70,102.62,102.39]),
              profile(5,[0,4,10,15,-1],[102.607,102.342,102.234]))
    bend.pop('junction')
    elevations=[east[2],east[2],102.89,102.89,103.15,north[2],north[2],
                103.30,103.20,103.09,102.96]
    bend.update(paving=[[*p,h] for p,h in zip(ring,elevations,strict=True)],
                paving_center=center,paving_sides=[3,4,6,7,8,9,10])
    road['nodes'][1]=bend['nodes'][0]
    road.update(rows=rows[:87]+[section([75.501,263.658],[74.899,263.442],center[2])],
                shared_end=True,end_mouth=5)
    # Follow the edge of the parked row. The connection stops on the
    # terrace; it must not continue through the drop to the stairs.
    park=dict(id='F110:parking',kind='찻길',layer=0,steps=0)
    lot=plan['yard']
    strip=[section([76.04,259.93],[66.18,260.83],102.84),
           section([76.05,259.17],[66.19,259.61],102.78),
           section([76.14,258.17],[66.28,258.54],102.71),
           section([76.25,257.268],[66.39,257.57],102.66),
           section(lot[1],lot[2],102.62)]
    arm(park,2,strip,g.node(strip[-1][:2],strip[-1][2])[0])
    park['rows'][1][2]=102.89
    # The parking lip meets the top of the ramp. Carry the actual
    # curved edge into the small infill instead of leaving a triangular pit.
    crossfall(park,[102.89,102.822,102.754,102.67,102.59,102.62],
              [r[2] for r in park['rows'][1:]])
    park['paving']=[r[5:7]+[h[1]] for r,h in zip(
        bend['rows'][1:],bend['side_heights'][1:],strict=True)]+[
        r[3:5]+[h[0]] for r,h in zip(
            park['rows'][-2:0:-1],park['side_heights'][-2:0:-1],strict=True)]
    park['paving_center']=[77.6,259.6,102.5]
    park['paving_sides']=[len(bend['rows'])-2]
    g.edges.extend([bend,park])


def lookout(g,flight):
    """F066 looks south to the round tower, F093 back along both paths."""
    from arcade_end import junction
    src='F061 F066 F069 F093 / B1939 + DEM1 / park limits, turns and surface estimated'
    def edge(name):
        e=dict(id='F066:'+name,kind='골목',layer=0,steps=0)
        g.edges.append(e)
        return e
    def cuts(points):
        return [section([x,y],[u,v],z) for x,y,u,v,z in points]
    def join(e,arm,mouth,rows):
        arm(e,mouth,rows,g.node(rows[-1][:2],rows[-1][2])[0])

    # Hold the footpath inside the fence, leaving the east planting bed
    # and the tree clump between the plateau and the adjacent lower road.
    north=junction(g,[86.58,291.57,109.04],
        [[80.06,294.62],[88.72,294.62],[92.74,289.82],
         [88.92,289.82],[88.09,289.82],[86.76,289.82],[82.63,289.82],[79.32,289.82],
         [79.57,290.43],[79.87,292.11]],src,[0,2,4,6])
    throat=cuts([
        (82.03,304.14,81.85,302.83,109.08),
        (82.62,304.02,82.13,302.63,109.10),
        (83.32,303.84,82.35,302.31,109.12),
        (84.13,303.57,82.47,301.88,109.14),
        (84.96,303.02,82.49,301.27,109.15),
        (85.81,302.09,82.12,300.40,109.14),
        (86.50,301.04,81.47,299.32,109.12),
        (87.13,299.71,80.72,298.37,109.11),
        (87.57,298.37,80.35,297.12,109.09),
        (88.02,296.86,80.16,296.05,109.07)])
    north(edge('entry'),0,[reverse(r) for r in [flight['rows'][-1],*throat][::-1]],flight['nodes'][1])

    # The west side skirts the projecting stair. The east side follows
    # a curb in the trees, not a concentric offset of the footprint.
    west=cuts([
        (82.24,288.91,79.12,287.98,109.02),
        (81.81,287.78,78.96,287.12,109.01),
        (81.28,286.61,78.80,286.20,109.00),
        (80.61,286.05,78.61,285.28,108.97),
        (80.47,285.28,78.48,284.19,108.95),
        (80.40,284.21,78.41,283.32,108.94),
        (80.39,283.51,78.43,282.54,108.93),
        (80.62,282.93,78.59,281.83,108.93),
        (81.41,282.39,78.76,281.05,108.94),
        (82.15,281.67,79.06,280.27,108.95),
        (82.71,280.86,79.46,279.56,108.96),
        (83.38,280.06,79.92,278.90,108.98)])
    east=cuts([
        (93.32,288.11,90.21,288.01,109.04),
        (93.94,286.96,91.17,286.69,109.04),
        (94.38,285.87,91.65,285.64,109.04),
        (94.65,284.71,91.98,284.58,109.04),
        (94.76,283.48,92.06,283.37,109.03),
        (94.67,282.24,91.85,282.22,109.02),
        (94.40,281.08,91.41,281.19,109.02),
        (93.94,279.97,90.78,280.30,109.01),
        (93.25,278.98,89.98,279.46,109.00)])
    south=junction(g,[86.71,275.43,109.0],
        [[80.57,278.28],[85.12,278.28],[88.59,278.28],
         [92.43,278.28],[90.55,273.82],[82.04,273.82]],src)
    for side,i,j,path in [('west',6,0,west),('east',2,2,east)]:
        join(edge(side),north,i,path)
        join(edge(side+'-end'),south,j,[reverse(path[-1])])
    join(edge('view'),south,4,cuts([
        (90.36,272.75,82.38,272.83,109.01),
        (89.98,271.84,82.73,271.93,109.00),
        (89.45,271.06,83.26,271.22,108.99),
        (88.63,270.37,84.05,270.48,108.97)]))

    # F069 south. The first run is tangential to the north face, then
    # a level elbow over the west path leads up to F077's deck.
    stair=edge('stair')
    run=cuts([(88.03,288.10,86.71,289.39,109.04),
              (86.56,288.02,86.56,289.32,109.04)])
    for x in np.linspace(86.27,82.50,14):
        run.append(section([x,288.02],[x,289.32],109.04+(86.56-x)*2.39/4.06,1))
    run.extend(cuts([(82.39,288.01,81.01,289.32,111.43),
                     (82.32,287.91,80.99,287.91,111.43)]))
    for y in np.linspace(287.60,284.19,12):
        run.append(section([82.32,y],[80.99,y],111.43+(287.91-y)*1.76/3.72,1))
    run.extend(cuts([(82.34,284.06,81.01,282.75,113.19),
                     (82.46,284.02,82.46,282.72,113.19)]))
    join(stair,north,4,run)
    stair.update(steps=26,kind='계단',layer=1,slab_depth=.10,source=src+' / F069 external stair, count and rises estimated')
    # Use the surveyed outer deck limits. Inset the walk at the curved
    # lip. All cuts above the building are tested against its roof.
    roof=[run[-1]]+cuts([
        (82.82,285.00,82.82,282.00,113.19),
        (83.38,286.01,83.38,281.31,113.19),
        (84.36,286.98,84.36,280.37,113.19),
        (85.51,287.57,85.51,279.82,113.19),
        (86.35,287.85,86.35,279.57,113.19),
        (87.51,287.80,87.51,279.52,113.19),
        (88.21,287.74,88.21,279.74,113.19),
        (89.48,287.10,89.48,280.33,113.19),
        (90.32,286.21,90.32,281.12,113.19),
        (90.85,285.11,90.85,282.10,113.19),
        (91.17,284.29,91.17,282.98,113.19)])
    edge('deck').update(rows=roof,layer=1,slab_depth=.34,estimated=True,keep_sections=True,
        nodes=[stair['nodes'][1],g.node(roof[-1][:2],roof[-1][2])[0]],
        source='field: F077 F081 F087 / B1939 rooftop, level and edge inset estimated')


def upper_park(g,upper):
    """F066 north to the car park; raised spur at F059 and F060."""
    from arcade_end import junction
    src='F047 F059 F060 F066 / GSI 2201, DEM1 / access width, rises and rock margins estimated'
    def edge(key,kind='골목'):
        e=dict(id=key,kind=kind,layer=0,steps=0)
        g.edges.append(e)
        return e
    def attach_end(e,arm,mouth,tail):
        temp={}
        arm(temp,mouth,[],e['nodes'][0])
        e.update(shared_end=True,end_mouth=mouth,nodes=[e['nodes'][0],temp['nodes'][0]],
                 rows=tail+[reverse(r) for r in temp['rows'][::-1]])
    def cuts(data):
        return [section([x,y],[u,v],z) for x,y,u,v,z in data]

    entry=next(e for e in g.edges if e['id']=='F066:entry')
    old=entry['rows']
    lower=junction(g,[84.62,301.50,109.22],
        [[85.06,303.32],[89.32,302.17],[87.57,298.37],[80.35,297.12],
         [81.47,299.32],[82.12,300.40],[82.49,301.27],[82.47,301.88],
         [82.13,302.63],[82.62,304.02]],src,[0,2,8])
    toe=edge('F060:toe')
    lower(toe,8,old[-2:],entry['nodes'][1])
    attach_end(entry,lower,2,old[:3])
    toe['rows'][2][2]=109.14
    apron=junction(g,[92.13,317.25,111.72],
        [[91.65,319.05],[95.20,319.05],[95.27,317.75],[94.90,315.56],
         [92.13,315.04],[89.04,315.95],[89.58,316.57],[90.13,317.02]],src,[0,2,4])
    # The fence follows the long side of B1938. Ease east before its
    # corner, keeping the grade of the lane below the rocky knoll.
    up=edge('F060:rise','비탈')
    lower(up,0,[],g.node([92.13,317.25],111.72)[0])
    # Interpolate between the two flats, checking the shorter edge of
    # each oblique cut. The DEM at the east edge includes the rock.
    attach_end(up,apron,4,up['rows']+cuts([
        (85.48,303.87,89.97,303.34,109.36),
        (85.83,304.65,90.46,304.81,109.54),
        (86.14,305.67,90.86,306.06,109.77),
        (86.38,306.74,91.10,307.52,110.01),
        (86.74,308.32,91.32,309.12,110.35),
        (87.12,310.04,91.53,310.70,110.69),
        (87.53,311.77,91.72,312.24,111.05),
        (87.91,313.33,91.89,313.49,111.35),
        (88.32,314.55,92.01,314.26,111.53),
        (88.68,315.38,92.08,314.72,111.64)]))

    # F059 west: short drop to the car between the large rock and the
    # fence. Only the top lip is exposed, so use the two DEM plateaus.
    ledge=cuts([(95.72,317.57,95.05,315.44,111.765),
                (96.00,317.43,95.14,315.30,111.804),
                (96.26,317.25,95.23,315.17,111.84)])
    for i in range(7):
        ledge.append(section([96.54+.28*i,317.01-.38*i],
                             [95.35+.135*i,314.96-.24*i],111.84+(i+1)*.16,1))
    ledge.extend(cuts([(98.46,314.13,96.24,313.12,113.00),
                       (98.77,313.41,96.23,312.55,113.03),
                       (99.13,312.12,96.14,311.86,113.08),
                       (99.42,310.60,96.13,310.57,113.10),
                       (99.53,308.89,96.31,308.72,113.08),
                       (99.24,307.32,96.66,307.49,113.01)]))
    spur=edge('F060:rock','계단')
    apron(spur,2,ledge,g.node(ledge[-1][:2],ledge[-1][2])[0])
    spur['steps']=7

    # F047. The light pole separates the paved turn from the lower
    # roadside shoulder. Keep the short continuation to the survey limit.
    r=upper['rows']
    a,b=r[2],r[10]
    fork=junction(g,[90.98,338.27,112.94],
        [a[5:7],a[3:5],[96.52,337.40],[93.22,334.56],b[3:5],b[5:7]],src)
    fork(edge('F047:limit','찻길'),0,[reverse(r[1]),reverse(r[0])],upper['nodes'][0])
    fork(upper,4,r[11:],upper['nodes'][1])
    # Carry the original graded foot of the T at F061.
    top=next(e for e in g.edges if e['id']=='F047:limit')
    outline=top.pop('junction')
    top['rows'][1]=reverse(a)
    upper['rows'][1]=b
    top.update(paving=[[*pt,h] for pt,h in zip(outline,[a[2],a[2],112.94,112.94,b[2],b[2]])],
               paving_center=top['rows'][0][:3],paving_sides=[1,3,5])
    parking=edge('F060:drive','찻길')
    apron(parking,0,[],upper['nodes'][0])
    attach_end(parking,fork,2,parking['rows']+cuts([
        (91.95,320.09,95.76,320.03,111.88),
        (92.36,321.56,96.46,321.41,112.06),
        (92.68,323.14,96.91,323.05,112.27),
        (92.95,324.60,97.17,324.37,112.40),
        (93.03,325.90,97.54,325.96,112.51),
        (92.81,327.61,98.02,327.50,112.64),
        (92.34,329.13,98.27,329.54,112.74),
        (91.84,330.56,98.41,331.48,112.83),
        (91.73,331.65,98.24,333.34,112.87),
        (91.92,332.67,97.92,334.88,112.92),
        (92.45,333.64,97.23,336.35,112.94)]))
    # F047 east: parking opens beyond the light pole. Keep the drive
    # through the junction and grade its outer apron separately. At
    # x=103.18 the 2201 line turns north into the wooded bank.
    lip=[r[5:7]+[r[2]] for r in parking['rows'][6:-1]]
    rim=[[103.18,334.83,112.82],[103.93,334.45,112.78],
         [104.49,333.92,112.74],[104.81,333.29,112.72],
         [104.94,332.52,112.71],[105.12,329.64,112.65],
         [105.13,326.78,112.49],[104.98,325.76,112.44],
         [104.56,325.08,112.41],[103.92,324.67,112.39],
         [102.99,324.55,112.39],[100.2,324.80,112.42],
         [98.84,325.03,112.44],[98.12,325.41,112.47]]
    parking.update(paving=lip+rim,paving_center=[103.7,330.3,112.706],
                   separate_plaza_cut=True,paving_sides=list(range(len(lip)-1,len(lip+rim))))


def gutter(edges):
    upper=next(e for e in edges if e['id']=='road14:north')
    rows=upper['rows']
    start=next(i for i,r in enumerate(rows) if r[:2]==[85.181,330.077])
    upper['source']+=' + F052 gutter near B1932 estimated'
    # F052 shows the drain continuing past the corner. Restore the
    # east shoulder after the footprint clip and hotel approach split.
    for row,bank in zip(rows[start:start+4],[(87.278,328.810),(87.035,328.460),
                                     (86.829,328.063),(86.630,327.656)]):
        row[3:5]=bank
        row[8]=1
