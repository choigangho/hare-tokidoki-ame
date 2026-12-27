"""F326, F329 and F331: two openings around the triangular waterfront bed."""
import numpy as np
from field import section


def waterfront(g):
    by={e['id']:e for e in g.edges}
    # The footway is part of the broad paved surface of the avenue.
    # Two short lines across the planting bed are not a separate route.
    removed={'LN002','LN115:0','LN115:1','w706001191-0','w706001191-2'}
    for key in sorted(removed):
        reason=('road82·86·87' if key.endswith('-0') else 'road64·84') if key.startswith('w') else 'LN093 북측 입구'
        g.omit.append([key,key+' '+reason+' 포장에 통합'])
    g.edges=[e for e in g.edges if e['id'] not in removed and
             e['source'] not in ('snap:LN002','snap:LN115','snap:w706001191-2')]
    street=(242.97,-25.49,2.24)
    deck=(260.82,-29.37,2.77)
    # Clockwise around each patch. The GSI 2201/2221 changes at the
    # ends of the two openings give four independent lip positions.
    st=[(226.,-30.42),(226.,-20.12),(229.09,-19.),(231.8,-18.61),
        (233.42,-12.4),(259.27,-15.38),(256.23,-20.2),(253.2,-25.51),
        (251.87,-27.98),(247.91,-36.01),(230.96,-36.01),(233.53,-31.48),(232.39,-28.18)]
    quay=[(258.37,-27.29),(262.84,-26.77),(264.4,-31.74),(259.93,-32.44),
          (257.28,-30.974),(257.12,-27.716),(258.78,-28.65)]
    source='field: F326/329/331 / GSI 2201+2221 / estimated heights and returns'

    def node(r):
        return g.node(r[:2],r[2])[0]

    def arm(key,center,ring,i,rows,target,kind='골목'):
        a,b=np.array(ring[i:i+2])
        along=(b-a)/np.linalg.norm(b-a)
        first=section(center[:2]-along*.25,center[:2]+along*.25,center[2])
        data=[first,section(a,b,center[2])]+rows
        e=dict(id=key,source=source,nodes=[node(center),target],rows=data,
               shared_start=True,mouth=i,estimated=True,keep_sections=True,
               kind=kind,steps=0,layer=0)
        g.edges.append(e)
        return e

    # Two shared junctions use independent starts. Meet on the same
    # cross section halfway along each walk around the bed.
    for key,i,j,mid in [('LN093',5,0,section((261.76,-23.33),(257.27,-23.65),2.745)),
                        ('LN020',7,4,section((255.09,-26.574),(254.55,-29.463),2.49))]:
        rows=[mid]
        if key=='LN093':
            rows.insert(0,section((260.85,-20.42),(256.68,-21.69),2.574))
        arm(key,street,st,i,rows,node(mid),'비탈')
        back=section(mid[5:7],mid[3:5],mid[2])
        arm(key+':pier',deck,quay,j,[back],node(mid))
    south=by['LN007']
    tail=[section(r[5:7],r[3:5],r[2],center=r[:2]) for r in reversed(south['rows']) if r[1]<-36.9]
    walk=arm('LN007',deck,quay,2,[section((265.15,-34.14),(260.55,-34.29),2.772),
              section((265.81,-36.25),(261.2,-36.23),2.77)]+tail,south['nodes'][0])
    walk.update(junction=quay,open_sides=[0,2,4])

    west=by['road63:1']
    west['rows']=[r for r in west['rows'] if r[0]<216.2]
    end=west['rows'][-1]
    west['nodes'][1]=node(end)
    link=arm('road63:quay',street,st,0,[section((222.07,-31.84),(222.07,-21.57),2.34),
             section(end[5:7],end[3:5],end[2],center=end[:2])],node(end),'찻길')
    link.update(junction=st,open_sides=[0,4,5,7,9])
    road=by['road64']
    # The southern boundary clips the visible avenue, including the sidewalk.
    arm('road64',street,st,9,[section((244.02,-43.89),(226.54,-43.89),2.274),
        section((239.8,-51.36),(222.27,-51.36),2.307),
        section((237.067,-56.),(220.32,-56.),2.32,center=road['rows'][-1][:2])],
        road['nodes'][1],'찻길')
    # N392, N397, N406. The paving widens on the inland side. Three
    # formerly overlapping surfaces meet once around the plaza.
    plaza=(254.5,-7.94,2.244)
    rim=[(236.55,-.39),(236.55,4.073),(239.22,3.93),(255.75,11.246),
         (268.65,-4.),(265.23,-7.59),(261.1,-12.988),(234.47,-8.36)]
    left,right=(233.96,-10.35),(260.17,-14.20)
    middle=section(left,right,2.242)
    arm('road84',street,st,4,[middle],node(middle),'찻길')
    apron=arm('road84:plaza',plaza,rim,6,[section(right,left,2.242)],node(middle),'찻길')
    apron.update(junction=rim,open_sides=[0,3,6])
    for key,i,x,sign in [('road62',0,235.,-1),('road82',3,265.7,1)]:
        old=by[key]
        tail=[section(r[5:7],r[3:5],r[2],center=r[:2])
              for r in reversed(old['rows']) if (r[0]-x)*sign>0]
        arm(key,plaza,rim,i,tail,old['nodes'][0],'찻길')
    for key in ['LN007','LN020','LN093','road64','road84','road62','road82']:
        g.edges.remove(by[key])

    # Preserve the OSM sidewalk as a test route over the actual paved
    # surface instead of stacking a second, floating ribbon on top.
    from survey import base
    from shapely import LineString,box
    path=next(p for p in base['paths'] if p['id']=='w706001191')
    line=LineString(path['pts']).intersection(box(-26,-56,380,340))
    heights=[(-56.,2.32),(-36.,2.24),(-15.,2.24),(4.,2.20),(13.,2.16),(29.,2.13)]
    link['footway']=[[round(x,3),round(y,3),round(float(np.interp(y,*zip(*heights))),3)]
                     for x,y in line.coords]

    # At N378 the seaward kerb turns before the inland edge. Do not
    # extrude either tangent through the other side of the intersection.
    def fork(key,center,ring,i,rows,target,kind):
        e=arm(key,center,ring,i,rows,target,kind)
        e['source']='field: GSI 2201/2221 / estimated returns and level'
        if center is west:e['source']+=' / N378,N372'
        return e

    def reverse(rows):
        return [r[:3]+r[5:7]+r[3:5]+[0,r[8]] for r in reversed(rows)]

    avenue=by['road86']
    west,east=avenue['rows'][0][:3],avenue['rows'][-1][:3]
    opening=[(279.20,3.82),(270.08,17.59),(274.86,19.70),
             (275.11,19.87),(275.26,20.09),(275.32,20.37),(275.29,20.64),
             (277.72,21.49),(277.93,21.22),(278.19,21.10),(278.55,21.11),
             (281.97,22.92),(288.18,9.04),(285.56,7.73),(282.89,6.18)]
    approach=next(e for e in g.edges if e['id']=='road82')
    approach['rows']=[r for r in approach['rows'] if r[0]<270.8]
    end=approach['rows'][-1]
    approach['nodes'][1]=node(end)
    fork('road82:bend',west,opening,0,reverse([end]),node(end),'찻길')
    alley=by['road83']
    fork('road83',west,opening,6,[r for r in alley['rows'] if r[1]>21.65],alley['nodes'][1],'골목')
    segment=[r for r in avenue['rows'] if 285.2<r[0]<314.6]
    mid=len(segment)//2
    outer=fork('road86',west,opening,11,segment[:mid+1],node(segment[mid]),'찻길')
    outer.update(junction=opening,open_sides=[0,6,11])

    # The next mouth is much narrower. GSI edges turn into the lane
    # directly. N349 is inside the arcade despite its index position.
    narrow=[(318.15,22.40),(312.05,36.05),(317.91,38.61),(318.77,38.99),
            (322.05,40.41),(327.91,26.66)]
    back=fork('road86:east',east,narrow,0,reverse(segment[mid:]),node(segment[mid]),'찻길')
    back.update(junction=narrow,open_sides=[0,2,4])
    spur=by['road85:1']
    # Both GSI lines are continuous to the arcade. A generic fallback
    # between sparse vertices widened this slot to over twice its width.
    upper=by['road85:0']
    def lane(w,e):
        y=(w[1]+e[1])*.5
        route=spur if y<60.7 else upper
        h=np.interp(y,[r[1] for r in reversed(route['rows'])],
                      [r[2] for r in reversed(route['rows'])])
        return section(w,e,h)
    def pair(t):
        a=np.array([311.44,56.10])*(1-t)+np.array([302.78,83.38])*t
        b=np.array([312.42,56.60])*(1-t)+np.array([303.64,83.76])*t
        return a,b
    def along(t):
        w,e=pair(t)
        return lane(w,e)
    split=(310.55,60.65,2.326)
    rim=[(309.91,60.92),(310.87,61.39),(310.969,61.096),(311.163,60.486),(310.23,59.93)]
    # End the lower arm on the original paired inflection points.
    lower=[lane(np.array(narrow[2])*(1-t)+pair(0)[0]*t,
                np.array(narrow[3])*(1-t)+pair(0)[1]*t) for t in np.linspace(.05,1,20)]
    fork('road85:1',east,narrow,2,lower,node(lower[-1]),'골목')
    lower_back=reverse([along(t) for t in np.linspace(0,.12,9)])
    alley=fork('road85:mid',split,rim,3,lower_back,node(lower[-1]),'골목')
    alley.update(junction=rim,open_sides=[0,2,3])
    north=[along(t) for t in np.linspace(.20,1,45)]
    north.extend(reverse([r for r in upper['rows'] if r[1]>84]))
    fork('road85:0',split,rim,0,north,upper['nodes'][0],'골목')
    side=by['side36']
    fork('join80',split,rim,2,[section((312.05,61.47),(312.45,61.03),2.326)],
         side['nodes'][0],'골목')
    side['rows'][0]=section((312.05,61.47),(312.45,61.03),2.326)
    g.edges.remove(upper)
    g.edges.remove(by['join80'])
    next_road=by['road87:0']
    fork('road87:0',east,narrow,4,[r for r in next_road['rows'] if r[0]>325.1],
         next_road['nodes'][1],'찻길')
    for key in ('road83','road85:1','road86','road87:0'):
        g.edges.remove(by[key])
