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
    inner=np.asarray(rows[101:])[:,5:7]
    chain=np.r_[0,np.cumsum(np.linalg.norm(np.diff(inner,axis=0),axis=1))]
    grade=PchipInterpolator([0,chain[6],chain[12],chain[-1]],[east[2],102.51,102.313,102.2])
    for row,t in zip(rows[102:-1],chain[1:-1],strict=True):
        row[2]=round(float(grade(t)),3)
    arm(bend,0,rows[102:],road['nodes'][1])
    bend['rows'][1]=east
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
    park['paving']=[r[5:7]+[r[2]] for r in bend['rows'][1:]]+[
        r[3:5]+[r[2]] for r in park['rows'][-2:0:-1]]
    park['paving_center']=[77.5,259.55,102.56]
    park['paving_sides']=[len(bend['rows'])-2]
    g.edges.extend([bend,park])
