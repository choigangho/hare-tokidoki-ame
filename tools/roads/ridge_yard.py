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
