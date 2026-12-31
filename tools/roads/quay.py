"""F326, F329 and F331: two openings around the triangular waterfront bed."""
import numpy as np
from field import section
from scipy.interpolate import PchipInterpolator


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
        (233.42,-12.4),(259.27,-15.38),(256.23,-20.2),(252.58,-26.073),
        (251.41,-28.487),(247.91,-36.01),(230.96,-36.01),(233.53,-31.48),(232.39,-28.18)]
    # F333/335: the narrower south mouth is a continuous incline.
    # Its skewed join is longer than a section normal to the ramp.
    quay=[(257.855,-27.29),(262.64,-26.77),(264.05,-32.349),(259.94,-33.658),
          (259.183,-32.672),(258.19,-29.39),(258.125,-28.573)]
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

    # N406, N397, F326, F322. Height relative to the sidewalk, not
    # the asphalt. One corner of the first tread ends close to the seam.
    # Guide points keep the approach from cutting across the grass.
    mid=section((261.65,-23.34),(256.716,-23.883),2.745)
    stair=arm('LN093',street,st,5,[
        section((259.096,-15.822),(256.224,-20.345),2.397,1,center=(256.740,-19.532)),
        section((259.234,-16.123),(256.384,-20.463),2.553,1,center=(256.892,-19.689)),
        section((259.291,-16.304),(256.573,-20.673),2.725,1,center=(257.071,-19.872)),
        section((260.109,-18.895),(256.17,-21.5),2.725,center=(257.799,-20.674)),
        section((260.712,-20.838),(256.294,-22.134),2.733,center=(258.365,-21.497)),
        mid],node(mid),'계단')
    stair['rows'][1][:2]=[256.686,-19.477]
    stair.update(steps=3,source='field: N406 N397 F326 F322 timber stair / curb and registration estimated')
    # The deck projects past the side of the upper tread. Giving
    # that corner its own panel prevents the fan solver from rotating
    # the three noses to accommodate a reverse-facing cross section.
    stair['paving']=[[256.573,-20.673,2.725],[255.93,-21.04,2.725],
                     [256.294,-22.134,2.733],[256.17,-21.5,2.725]]
    stair['paving_sides']=[0,1]
    back=section(mid[5:7],mid[3:5],mid[2])
    arm('LN093:pier',deck,quay,0,[
        section((257.294,-25.588),(262.147,-25.030),2.758),back],node(mid))

    ramp_mid=section((255.91,-27.965),(254.78,-30.432),2.488)
    ramp=arm('LN020',street,st,7,[
        section((254.129,-26.873),(252.956,-29.338),2.352),
        ramp_mid],node(ramp_mid),'비탈')
    back=section(ramp_mid[5:7],ramp_mid[3:5],ramp_mid[2])
    rear=arm('LN020:pier',deck,quay,4,[
        section((257.451,-31.825),(257.72,-29.061),2.692),
        section((256.121,-31.147),(257.171,-28.722),2.603),back],node(ramp_mid),'비탈')
    ramp['source']=rear['source']='field: F331 F333 F335 side ramp / grade and thresholds estimated'

    # F333 to F359. Each bank is sampled independently across the curve.
    # B2578 clips the projected grass edge just south of the ramp.
    # Leave clearance for its mapped corner and return to the boardwalk.
    south=by['LN007']
    banks=np.array([
        (264.05,-32.349,259.94,-33.658),
        (264.33,-33.329,260.307,-34.678),
        (264.73,-34.836,260.514,-36.161),
        (265.299,-36.951,260.694,-38.039),
        (265.719,-39.099,260.924,-39.892),
        (266.015,-41.316,261.229,-41.675),
        (266.092,-43.451,261.342,-43.550),
        (266.058,-45.617,261.385,-45.389),
        (265.802,-47.822,261.117,-47.180),
        (265.462,-50.021,260.835,-49.016),
        (264.684,-52.207,260.404,-50.809),
        (263.869,-54.448,259.788,-52.617),
        (262.14,-57.148,258.63,-54.887)])
    station=-(banks[:,1]+banks[:,3])/2
    curve=PchipInterpolator(station,banks)
    tail=[]
    for t in np.linspace(station[0],station[-1],54)[1:]:
        a,b,c,d=curve(t)
        tail.append(section((a,b),(c,d),np.interp(t,[33,37,48,56],[2.77,2.77,2.753,2.75])))
    # Retain the boundary cut as a dead end. Outside photos only
    # constrain the return tangent; do not extend the walk south.
    tail[-1][:2]=[260.357,-56.]
    old=next(p for p,(idx,_) in g.nodes.items() if idx==south['nodes'][0])
    assert old[1]==-56. and (260.357,-56.) not in g.nodes
    g.nodes[260.357,-56.]=g.nodes.pop(old)
    walk=arm('LN007',deck,quay,2,tail,south['nodes'][0])
    walk.update(junction=quay,open_sides=[0,2,4],
                source='field: F333 F335 F340 F347 F351 F359 / pier bend, shop clearance and levels estimated')

    west=by['road63:1']
    west['rows']=[r for r in west['rows'] if r[0]<216.2]
    end=west['rows'][-1]
    west['nodes'][1]=node(end)
    link=arm('road63:quay',street,st,0,[section((222.07,-31.84),(222.07,-21.57),2.34),
             section(end[5:7],end[3:5],end[2],center=end[:2])],node(end),'찻길')
    link.update(junction=st,open_sides=[0,4,5,7,9])
    road=by['road64']
    # The southern boundary clips the visible avenue, including the sidewalk.
    # F363/F373: the pavement fans out between the parking bays and
    # the kerb. Intersect the surveyed inland edge with the south cut.
    corner=round(222.27-(56-51.36)*(222.27-205.95)/(59.75-51.36),3)
    shore=arm('road64',street,st,9,[section((244.02,-43.89),(226.54,-43.89),2.274),
        section((239.8,-51.36),(222.27,-51.36),2.307),
        section((237.067,-56.),(corner,-56.),2.32,center=road['rows'][-1][:2])],
        road['nodes'][1],'찻길')
    shore["source"]+=" / F363/373 parking apron, GSI 2201 south cut"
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
    forward=fork('road87:0',east,narrow,4,[r for r in next_road['rows'] if r[0]>325.1],
         next_road['nodes'][1],'찻길')
    # N346 and N353 look through the junction along the same kerb.
    # Unequal cuts across the road must not steer walkers into the spur.
    from crossings import sightline
    # N378 h090: the street stays aligned past the pedestrian crossing.
    sightline(outer['rows'])
    for direction in (back,forward):
        sightline(direction['rows'])
        direction['source']+=' / N346,N353 through alignment'
    for key in ('road83','road85:1','road86','road87:0'):
        g.edges.remove(by[key])

    arcade(g)


def arcade(g):
    """N265. Two offset entries into one uninterrupted strip of paving."""
    by={e['id']:e for e in g.edges}
    # EastFront.spot uses N277 as the origin and positive s to the sea.
    origin=np.array([278.6,78.])
    u=np.array([.9285,.3714])
    v=np.array([.3714,-.9285])

    def xy(a,s):
        return (origin+a*u+s*v).round(3).tolist()

    def axis(row):
        return (row[:2]-origin)@u

    def offset(row):
        return (row[:2]-origin)@v

    # Four panoramas: the shutter returns before the door, while the
    # opposite threshold bows out behind the mat. Retain both GSI jambs.
    # Allow clearance through the closed door (~0.80 m between frames).
    # Leave 0.20 m by B2527 so the footprint clearance pass cannot
    # shorten the mouth independently of the inner strips.
    ring=[xy(22,3.79),xy(22,-4.54),xy(23.32,-4.44),xy(23.77,-3.99),
          xy(25.4,-3.93),xy(27.51,-3.98),xy(27.68,-3.71),
          xy(28.04,-3.79),xy(28.96,-3.79),xy(31.1,-3.71),
          xy(31.1,3.88),xy(30.06,3.96),xy(28.40,4.07),xy(27.58,4.06),
          xy(25.99,3.91),[303.64,83.76],[302.78,83.38],xy(24.06,3.92)]
    level=3.211
    center=np.array(xy(26.35,0))
    joint=g.node(center,level)[0]
    def outlet(e,i,rows,stop):
        a,b=np.array(ring[i:i+2])
        n=(b-a)/np.linalg.norm(b-a)
        e.update(nodes=[joint,stop],mouth=i,shared_start=True,keep_sections=True,
                 estimated=True,source='field: N265,N279,N252 / EastStreet.notice_wall + GSI; levels estimated',
                 rows=[section(center-.32*n,center+.32*n,level),section(a,b,level)]+rows)
    west=by['road72']
    tail=[r for r in west['rows'] if axis(r)<7.5]
    outlet(west,0,[section(xy(a,s),xy(a,n),z) for a,s,n,z in [
        (20.45,3.78,-4.67,3.217),(19.45,3.79,-4.86,3.221),
        (18,3.74,-5.01,3.226),(15.6,3.76,-5.02,3.236),
        (14.71,3.75,-4.96,3.241),(14.27,3.74,-4.39,3.243),(12.4,3.60,-4.53,3.25),
        (11,3.70,-4.64,3.256),(9,3.75,-4.85,3.264)]]+tail,west['nodes'][1])
    # N277 and N269: paving spans the joints between shop footprints.
    # Follow B2495/97/98/99 fronts, retaining the sea edge and walk line.
    for row in tail:
        a=axis(row[5:7])
        if -4.7<a<8:
            front=np.interp(a,[-4.7,-3.18,-2.83,2.87,3.24,6.67,6.95,8],
                               [5.01,5.03,4.93,4.94,5.05,5.17,5.19,5.11])
            row[5:7]=xy(a,-front)
    west.update(junction=ring,open_sides=[0,7,9,15])
    east=by['road79']
    # Keep the edge by the fenced yard aligned with the pavement, not
    # with the setback of the building behind the yard.
    middle=section(xy(40,-4.16),xy(40,4.10),3.263)
    mid=g.node(middle[:2],middle[2])[0]
    outlet(east,9,[section(xy(33,-3.85),xy(33,3.77),3.228),
                   section(xy(36,-4.14),xy(36,3.73),3.242),middle],mid)
    # Tie each seam to the very same mouth interpolation on both faces.
    def seams(e,offsets):
        cuts=[None]*len(e['rows'])
        for i,pair in enumerate(offsets,1):
            row=e['rows'][i]
            l,r=offset(row[3:5]),offset(row[5:7])
            cuts[i]=sorted(round((s-l)/(r-l),6) for s in pair)
        e.update(bank_cuts=cuts,bank_shades=[.54,.64,.54])
        a,b=np.array(e['rows'][1][3:7]).reshape(2,2)
        return [(a+(b-a)*t).tolist() for t in cuts[1]]
    sw,nw=seams(west,[(2.88,-2.71),(2.91,-2.72),(2.93,-2.75),(2.94,-2.78),
                      (2.93,-2.79),(2.92,-2.78),(2.92,-2.78),(2.91,-2.80)])
    ne,se=seams(east,[(2.93,-2.65),(2.94,-2.64),(2.94,-2.68),(2.96,-2.71)])
    hill=[nw,xy(24,-2.72),xy(26.4,-2.71),xy(28.6,-2.66),ne]
    sea=[sw,xy(24,2.90),xy(26.4,2.98),xy(28.6,3.00),se]
    west.update(junction_parts=[hill+sea[::-1],ring[1:10]+hill[::-1],
                                ring[10:]+[ring[0]]+sea],junction_grays=[.64,.54,.54])
    north=by['road75:0']
    tail=[r for r in north['rows'] if offset(r)<-10.5]
    outlet(north,7,[section(xy(a,s),xy(b,s),z) for a,b,s,z in [
        (27.98,28.97,-5.26,3.27),(27.81,29.12,-5.98,3.315),
        (27.41,29.61,-6.92,3.37),(27.18,30.65,-8.37,3.46),
        (27.1,31.36,-9.75,3.545)]]+tail,north['nodes'][1])
    south=by['road85:0']
    south['rows']=[r for r in south['rows'] if r[1]<81.5]
    end=south['rows'][-1]
    stop=g.node(end[:2],end[2])[0]
    south['nodes'][1]=stop
    link=dict(id='road85:entry',kind='골목',steps=0,layer=0)
    outlet(link,15,[end[:3]+end[5:7]+end[3:5]+[0,1]],stop)
    for edge in (west,east,north,link):
        edge['source']='field: N263 N273 N279 N265 shutters, threshold, paving seams + GSI; grade, hidden banks and clearance estimated'
    west['source']+=' / N277 N269 shutter frontage estimated'
    g.edges.append(link)
    g.edges.remove(by['road78'])
    g.omit.append(['road78','road72 상점가 공통 바닥에 통합'])

    # N252: the gap between the northern shop fronts is a real side
    # alley. Keep its surveyed jambs separate from the narrower door.
    ring=[xy(44,4.05),xy(44,-4.12),[319.89,98.90],[321.72,99.67],
          xy(50,-4.05),xy(50,3.78),xy(48.6,3.97)]
    center=np.array(xy(47.23,0))
    level=3.306
    joint=g.node(center,level)[0]
    back=dict(id='road79:alley',kind='찻길',steps=0,layer=0)
    outlet(back,0,[middle[:3]+middle[5:7]+middle[3:5]+[0,1]],mid)
    back.update(junction=ring,open_sides=[0,2,4])
    g.edges.append(back)
    alley=by['road76:2']
    # Preserve the opposite shared mouth at the N186 crossing. Split
    # at a measured section, with identical endpoints in reverse order.
    cut=next(i for i,r in enumerate(alley['rows']) if r[1]<107.0)
    tail=[r[:3]+r[5:7]+r[3:5]+[0,r[8]] for r in reversed(alley['rows'][cut:]) if offset(r)<-5.0]
    alley['rows']=alley['rows'][:cut+1]
    mid=g.node(tail[-1][:2],tail[-1][2])[0]
    alley['nodes'][1]=mid
    approach=dict(id='road76:market',kind='골목',steps=0,layer=0)
    outlet(approach,2,tail,mid)
    g.edges.append(approach)
    onward=by['road77']
    tail=[r[:3]+r[5:7]+r[3:5]+[0,r[8]] for r in reversed(onward['rows']) if axis(r)>55.8]
    outlet(onward,4,[section(xy(52,-4.13),xy(52,3.82),3.332),
                     section(xy(55,-4.18),xy(55,3.89),3.357)]+tail,onward['nodes'][0])

    # N242 sees two separate ways south: a screened cycle store with
    # a blind aisle and a slit between buildings going down to the quay.
    ring=[xy(56,3.93),xy(56,-3.96),xy(64.65,-3.85),xy(64.65,4.02),
          xy(63.37,4.05),xy(63.37,6.98),xy(62.59,6.98),xy(58.36,6.98),
          xy(58.36,4.12),[334.10,95.73],[333.48,95.48]]
    center=np.array(xy(60.05,0))
    level=3.38
    joint=g.node(center,level)[0]
    source='field: N242,N233 / EastSouth.screen_passage + GSI 2221; aisle depth and grade estimated'
    onward['rows']=[r for r in onward['rows'] if axis(r)<54]
    seam=onward['rows'][-1]
    stop=g.node(seam[:2],seam[2])[0]
    onward['nodes'][1]=stop
    west=dict(id='road77:screen',kind='찻길',steps=0,layer=0)
    outlet(west,0,[seam[:3]+seam[5:7]+seam[3:5]+[0,1]],stop)
    west.update(junction=ring,open_sides=[0,2,5,9],source=source)
    g.edges.append(west)
    blind=dict(id='cycle-aisle',kind='골목',steps=0,layer=0)
    end=section(xy(63.31,12.0),xy(62.60,12.0),3.416)
    outlet(blind,5,[section(xy(63.35,8.1),xy(62.59,8.1),3.399),end],
           g.node(end[:2],end[2])[0])
    blind['source']=source
    g.edges.append(blind)

    through=by['road80']
    tail=[r[:3]+r[5:7]+r[3:5]+[0,r[8]] for r in reversed(through['rows']) if axis(r)>83]
    outlet(through,2,[section(xy(a,n),xy(a,s),z) for a,n,s,z in [
        (67,-3.85,4.12,3.42),(70,-3.86,4.17,3.436),(73,-3.92,4.14,3.452),
        (76,-3.84,4.15,3.471),(77.4,-3.52,4.12,3.481),
        (79,-3.52,4.08,3.493),(82,-3.57,4.02,3.509)]]+tail,through['nodes'][0])
    through['source']=source

    # Two independent GSI lines diverge towards the seafront. Interpolate
    # each side between its own vertices, retaining the change of bearing
    # at y=76.28/76.29. The old profile crested above the market threshold.
    lane=by['road81']
    top=np.array(ring[9:11])
    bend=np.array([[341.94,76.29],[340.83,76.28]])
    low=np.array([[350.20,52.56],[349.09,52.18]])
    from scipy.interpolate import PchipInterpolator
    profile=PchipInterpolator([52.37,58,66,70,75,79,84,89,95.605],
                              [2.126,2.218,2.29,2.39,2.71,3.04,3.22,3.32,3.38])
    def between(a,b,t):
        p,q=a+(b-a)*t
        y=(p[1]+q[1])*.5
        return section(p,q,float(profile(y)))
    high=[between(top,bend,t) for t in np.linspace(.025,1,40)]
    tie=high[-1]
    stop=g.node(tie[:2],tie[2])[0]
    outlet(lane,9,high,stop)
    lane['source']=source

    ring=[[350.12,36.36],[344.42,50.16],low[1].tolist(),low[0].tolist(),
          [353.65,53.95],[359.56,40.34]]
    center=np.array([352.24,45.59])
    level=2.126
    joint=g.node(center,level)[0]
    lower=dict(id='road81:coast',kind='골목',steps=0,layer=0)
    outlet(lower,2,[between(low[::-1],bend[::-1],t) for t in np.linspace(.02,1,50)],stop)
    coast='field: GSI 2201 + 2221 / interpolated seafront grade'
    lower.update(junction=ring,open_sides=[0,2,4],source=coast)
    g.edges.append(lower)
    quay=by['road87:1']
    tail=[r[:3]+r[5:7]+r[3:5]+[0,r[8]] for r in reversed(quay['rows']) if r[0]<346.5]
    outlet(quay,0,tail,quay['nodes'][0])
    quay['source']=coast
    road=by['road93']
    tail=[r for r in road['rows'] if r[0]>359.5]
    outlet(road,4,[section((355.52,54.62),(361.51,41.17),2.129)]+tail,road['nodes'][1])
    road['source']=coast


def cycle_outline():
    # EastSouth.screen_passage: ground floor only, under the upper storey.
    return [[round(278.6+.9285*a+.3714*s,3),round(78+.3714*a-.9285*s,3)]
            for a,s in [(58.36,7.25),(62.37,7.25),(62.37,12.4),(58.36,12.4),(58.36,7.25)]]
