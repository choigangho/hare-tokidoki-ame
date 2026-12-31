"""Join the east survey to the shopping street without stacking pavement."""
import numpy as np
from shapely import Polygon
from field import section


def xy(a,s):
    # EastFront.spot in map coordinates.
    return [round(278.6+.9285*a+.3714*s,3),round(78+.3714*a-.9285*s,3)]


def rear(poly):
    # Provisional mask for the initial trim. lot222.fit replaces it
    # with the surveyed awning footprint after the avenue is ready.
    mask=Polygon([xy(a,s) for a,s in [(74,-7.92),(86,-7.92),(86,-20),(74,-20)]])
    return np.round((Polygon(poly)&mask).exterior.coords,3).tolist()


def reverse(row):
    return row[:3]+row[5:7]+row[3:5]+[0,row[8]]


def junction(g,center,ring,source,open_sides=None):
    joint=g.node(center[:2],center[2])[0]
    def arm(e,i,tail,stop):
        a,b=np.array([ring[i],ring[(i+1)%len(ring)]])
        t=(b-a)/np.linalg.norm(b-a)
        guide=section(center[:2]-.32*t,center[:2]+.32*t,center[2])
        e.update(nodes=[joint,stop],mouth=i,shared_start=True,keep_sections=True,
                 estimated=True,source='field: '+source,
                 rows=[guide,section(a,b,center[2])]+tail)
        if i==0:
            e.update(junction=ring,open_sides=open_sides or list(range(0,len(ring),2)))
    return arm


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'osm_465916998.0' not in by:
        return
    def node(row):
        return g.node(row[:2],row[2])[0]
    def extra(key,kind='찻길'):
        e=dict(id=key,kind=kind,steps=0,layer=0)
        g.edges.append(e)
        return e

    # Seed the arcade mouth. lot222.fit reuses the provisional end
    # node to join the rail street once its crossfall has been set.
    parking=junction(g,xy(80.45,.08)+[3.502],
        [xy(75,4.10),xy(75,-3.88),xy(77.22,-4.1),xy(83.94,-4.1),
         xy(86,-4.12),xy(86,4.21)],
        'N222,N212 / EastStreet.parking_screen / estimated depth and level')
    west=by['road80']
    west['rows']=[r for r in west['rows'] if (r[0]-278.6)*.9285+(r[1]-78)*.3714<74]
    west["rows"][-2:]=[section(xy(70,-3.86),xy(70,3.89),3.436),
                       section(xy(73,-3.92),xy(73,3.99),3.452)]
    link=west['rows'][-1]
    west['nodes'][1]=node(link)
    parking(extra('road80:west'),0,[reverse(link)],node(link))
    back=section(xy(77.24,-7.62),xy(83.92,-7.62),3.529)
    parking(extra('parking-screen','골목'),2,[section(xy(77.22,-5.10),xy(83.94,-5.10),3.513),back],node(back))
    mid=section(xy(92,-3.33),xy(92,4.38),3.56)
    parking(extra('road80:front'),4,[section(xy(88,-3.95),xy(88,4.32),3.538),
                                      section(xy(90,-3.31),xy(90,4.35),3.55),mid],node(mid))

    # N205 / N194. The narrower rail-side lane rises only after the drain.
    gate=junction(g,xy(102.45,.35)+[3.65],
        [xy(99,4.37),xy(99,-3.50),[371.23,118.81],[373.56,119.82],
         xy(106,-3.51),xy(106,4.52)],
        'N205,N194 / GSI 2221 + road_cl / estimated arcade grade')
    gate(extra('road80:gate'),0,[section(xy(96,4.43),xy(96,-3.43),3.596),reverse(mid)],node(mid))
    north=by['road89:2']
    tail=[reverse(r) for r in reversed(north['rows']) if r[1]>126.5]
    gate(north,2,[section((370.56,120.39),(372.91,121.43),3.739),
                  section((369.69,122.44),(372.12,123.39),3.907),
                  section((368.81,124.51),(371.31,125.39),4.097)]+tail,north['nodes'][0])

    # Use a single reversed section exactly at the x=380 survey seam.
    border=section((378.41,121.81),(381.59,114.65),3.759)
    g.nodes[380.,118.23][1]=border[2]
    gate(by['road92'],4,[section(xy(107.6,-3.49),xy(107.6,4.54),3.722),border],node(border))
    # N196. The narrow north mouth is offset from the wider south alley.
    # The northern entrance is inferred from GSI, not proven open in 2025.
    fork=junction(g,[384.31,120.22,3.803],
        [xy(110,4.16),xy(110,-3.39),[384.61,124.60],[385.35,124.97],
         [388.88,126.24],[392.08,118.69],[384.945,115.885],[383.32,115.11]],
        'N196,N192 / GSI 2201+2221 / north access and arcade width estimated')
    fork(by['osm_465916998.0'],0,[reverse(border)],node(border))
    lane=by['road91:1']
    fork(lane,2,[r for r in lane['rows'] if r[1]>127.0],lane['nodes'][1])
    east=by['osm_465927337.0:2']
    fork(east,4,[section((392.11,127.47),(395.15,119.92),3.870),
                 section((396.44,129.31),(399.48,121.77),3.913),
                 section((400.44,130.95),(403.48,123.45),3.958)
                 ]+[r for r in east['rows'] if r[0]>406],east['nodes'][1])
    south=by['osm_308674462.0']
    # Offset the western lip 22 cm to avoid the B2620 corner. Return
    # to the paired survey edges by 40% of the way down to y=100.
    tail=[]
    for t in np.linspace(.05,1,20):
        a=np.array([384.945,115.885])*(1-t)+np.array([392.435,100.0])*t
        b=np.array([383.10,115.01])*(1-t)+np.array([389.697,100.0])*t
        b+=np.array([.22,.1])*max(0.,1-t/.4)
        row=section(a,b,3.803-.956*t)
        # build.trim marks any further cuts around buildings as estimates.
        if t>=.4:
            row[8]=0
        tail.append(row)
    fork(south,6,tail,node(tail[-1]))
    south.update(kind='골목')
    # A 7 mm edge and two 8 cm edges form a spurious triangle here.
    keys={'osm_465927337.0:0','osm_465927337.0:1','road91:0'}
    for e in list(g.edges):
        if e['id'] in keys or (e['source']=='snap:road91' and e['nodes'][0]==by['road91:0']['nodes'][0]):
            g.omit.append([e['id'],'N196 공통 바닥에 통합'])
            g.edges.remove(e)
