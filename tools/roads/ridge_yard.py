"""Curved flights below the hilltop forecourt, F125 through F108."""
import json
import numpy as np
from scipy.interpolate import PchipInterpolator
from survey import ROOT
from field import section,replace
from arcade_end import reverse


def ridge_flight(hill,toe):
    # K0 at the apron, K1-17 before the turn, K18-35 around it.
    # Outer endpoints, elevation, exposed face and ramp width fraction.
    # The divider and the drain at the pavement edge are different lines.
    cuts=[
        (73.938, 234.034, 77.229, 234.027, 93.856, 0.085, 0.3419),
        (73.777, 234.936, 76.657, 236.134, 94.129, 0.112, 0.3991),
        (73.614, 235.302, 76.342, 236.785, 94.393, 0.068, 0.4179),
        (73.085, 236.115, 75.709, 237.592, 94.652, 0.112, 0.4469),
        (72.503, 236.901, 75.062, 238.357, 94.949, 0.084, 0.4728),
        (71.988, 237.574, 74.563, 238.959, 95.225, 0.091, 0.4830),
        (71.534, 238.177, 74.241, 239.422, 95.517, 0.151, 0.4665),
        (71.148, 238.707, 73.948, 239.866, 95.732, 0.145, 0.4383),
        (70.837, 239.138, 73.461, 240.522, 95.931, 0.118, 0.4105),
        (70.479, 239.672, 73.054, 241.012, 96.151, 0.117, 0.3782),
        (70.158, 240.170, 72.552, 241.544, 96.353, 0.126, 0.3529),
        (69.783, 240.765, 72.102, 241.949, 96.557, 0.117, 0.3294),
        (69.388, 241.461, 71.852, 242.281, 96.757, 0.107, 0.3078),
        (69.088, 242.122, 71.665, 242.682, 96.949, 0.128, 0.3162),
        (68.872, 242.717, 71.549, 243.126, 97.115, 0.130, 0.3420),
        (68.700, 243.390, 71.514, 243.487, 97.284, 0.135, 0.3711),
        (68.586, 244.074, 71.510, 243.892, 97.480, 0.117, 0.3955),
        (68.481, 244.899, 71.551, 244.790, 97.614, 0.132, 0.4049),
        (68.421, 245.798, 71.603, 245.659, 97.768, 0.120, 0.4089),
        (68.491, 247.033, 71.771, 246.197, 98.004, 0.170, 0.3963),
        (68.921, 248.329, 71.906, 246.441, 98.300, 0.139, 0.3887),
        (69.425, 249.237, 72.335, 247.105, 98.547, 0.161, 0.3770),
        (70.029, 250.095, 72.809, 247.722, 98.758, 0.170, 0.3621),
        (70.582, 250.844, 73.324, 248.260, 98.947, 0.134, 0.3429),
        (71.048, 251.474, 73.849, 248.733, 99.092, 0.143, 0.3220),
        (71.480, 252.051, 74.355, 249.192, 99.228, 0.133, 0.3052),
        (71.907, 252.609, 74.834, 249.686, 99.367, 0.137, 0.2965),
        (72.380, 253.193, 75.305, 250.192, 99.525, 0.155, 0.2950),
        (72.944, 253.805, 75.793, 250.674, 99.689, 0.144, 0.3002),
        (73.495, 254.309, 76.320, 251.137, 99.863, 0.158, 0.3094),
        (73.982, 254.692, 76.891, 251.622, 100.041, 0.153, 0.3167),
        (74.527, 255.074, 77.427, 252.187, 100.228, 0.133, 0.3282),
        (75.143, 255.465, 77.972, 252.756, 100.440, 0.141, 0.3402),
        (75.892, 255.862, 78.611, 253.222, 100.674, 0.151, 0.3550),
        (76.713, 256.207, 79.355, 253.618, 100.907, 0.161, 0.3781),
        (77.550, 256.510, 80.145, 253.980, 101.123, 0.145, 0.4071)]
    rows=[toe]
    fractions=[.369]
    faces=[0]
    for x,y,u,v,z,h,ratio in cuts:
        rows.append(section((x,y),(u,v),z,1))
        fractions.append(ratio)
        faces.append(h)
    # Above the last pale strips the corner is occluded. Interpolate
    # to the existing hotel approach. Three more risers are provisional.
    a=np.array(rows[-1][3:7])
    end=np.array([78.70,258.75,82.38,255.62])
    for turn in (.18,.36,.54):
        q=a+turn*(end-a)
        rows.append(section(q[:2],q[2:],cuts[-1][4]+turn*(102.2-cuts[-1][4]),1))
        fractions.append(fractions[-1])
        faces.append(.15)
    rows.append(section(end[:2],end[2:],102.2))
    # The dark joint to the left of the stones does not follow their tips.
    # Offset along each cross-section, fitted to four views through K35.
    seam=[0,0,0,.116,.236,.332,.376,.383,.362,.328,.287,.242,.187,
          .113,.062,.043,.023,.006,0,.007,.029,.065,.106,.138,.153,
          .156,.148,.135,.124,.116,.112,.109,.110,.114,.119,.124,.130]
    hill['paved_strip']=dict(first=1,last=len(rows)-2,side='left',
                             fractions=fractions,seam_m=seam)
    hill['riser_m']=faces+[0]
    replace(hill,rows,'N038 N039 N042 F125 F118 / ramp and stair, return and upper count estimated')


def connect(g):
    by={e['id']:e for e in g.edges}
    hill,road=by['stone-ridge'],by['road14']
    plan=json.loads((ROOT/'game/world/districts/west/HotelYard.json').read_text())
    # LN003 and LN006 both trace parts of the same climb. F108 looks
    # straight down it. Neither an extra fork nor the 12 mm stub exists.
    obsolete=[by[k] for k in ('LN003','LN006:0','LN006:1')]
    for n in (obsolete[0]['nodes'][0],obsolete[-1]['nodes'][1]):
        obsolete.append(next(a for a in g.edges if a['nodes']==[n,road['nodes'][1]]))
    old={n for e in obsolete for n in e['nodes']}-{road['nodes'][1]}
    for e in obsolete:g.edges.remove(e)
    assert not any(old.intersection(e['nodes']) for e in g.edges if e is not hill)
    hill['nodes'][1]=road['nodes'][1]
    rows=hill['rows']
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
