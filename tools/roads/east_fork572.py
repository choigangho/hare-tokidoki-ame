"""Two paths around the hillside and the closed western spur above EPB_0138."""
import numpy as np
from field import section
from east_switchback import relocate
from west_turn import set_rows


def landing(nodes,n,ring,arms):
    arms[0][0].update(junction=ring,open_sides=[j for _,j in arms])
    for e,j in arms:
        a,b=np.array([ring[j],ring[(j+1)%len(ring)]])
        i=e['nodes'].index(n)
        if i:a,b=b,a
        xy=np.array(nodes[n][:2])
        z=nodes[n][2]
        offset=.32*(a-b)/np.linalg.norm(a-b)
        guide=section(xy+offset,xy-offset,z)
        lip=section(a,b,z)
        if i:e.update(shared_end=True,end_mouth=j,rows=e['rows']+[lip,guide])
        else:e.update(shared_start=True,mouth=j,rows=[guide,lip]+e['rows'])


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_683812144.0' not in by:return
    approach,low,out=[by[f'osm_683812140.0:{i}'] for i in (1,2,3)]
    up=by['osm_683812144.0']
    a,b=low['nodes']
    relocate(g,nodes,a,[556.36,372.93,33.02])
    relocate(g,nodes,b,[578.11,382.56,28.76])
    def point(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i
    c=point(540.65,384.42,38.46)
    end=point(525.625,378.095,36.91)
    def new(key,start,stop):
        e=dict(id=key,nodes=[start,stop],kind='계단',layer=0)
        g.edges.append(e)
        return e
    up['nodes']=[a,c]
    down=new('osm_683812144.0:north',c,b)
    spur=new('hill572:west',c,end)

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)
    def paired(x,y,u,v,z):
        row=cut(x,y,u,v,z)
        row[8]=0
        return row
    def store(e,r):
        set_rows(e,r,'hill572 / GSI 2221 + DEM1, stair extents and risers estimated')
        e['keep_sections']=True

    # Interpolate the clean transverse DEM samples, then position steps
    # at contour crossings. No individual noses are surveyed here.
    def flight(cuts):
        from scipy.interpolate import PchipInterpolator
        r=np.array(cuts)
        distance=np.r_[0,np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1).cumsum()]
        height=PchipInterpolator(distance,r[:,2])
        banks=PchipInterpolator(distance,r[:,3:7])
        sign=np.sign(r[-1,2]-r[0,2])
        count=round(abs(r[-1,2]-r[0,2])/.16)
        grid=np.linspace(0,distance[-1],400)
        centers=np.interp(sign*np.linspace(r[0,2],r[-1,2],count+1),sign*height(grid),grid)
        # Dampen isolated high gradients beside the roof at 548,343.
        centers=.65*centers+.35*np.linspace(0,distance[-1],count+1)
        heights=.76*np.linspace(r[0,2],r[-1,2],count+1)+.24*height(centers)
        return [section(v[:2],v[2:],z,1) for v,z in
                zip(banks((centers[1:]+centers[:-1])*.5),heights[1:])]+[cuts[-1]]
    p=paired(554.3,329.35,555.40,330.46,20.02)
    q=cut(549.53,337.4,550.91,337.76,21.58)
    # Follow both sides of the 2711 dogleg. Landings at the two
    # tight returns avoid squeezing the inside treads into a point.
    a1=cut(545.98,339.07,546.27,340.96,23.81)
    a2=cut(545.26,338.456,544.317,340.907,23.81)
    b1=cut(542.495,338.188,542.852,339.42,24.76)
    b2=cut(542.19,338.31,542.61,339.54,24.76)
    c1=cut(538.904,339.625,539.508,340.858,26.68)
    c2=cut(537.523,342.066,539.14,342.17,26.68)
    d1=cut(541.66,348.10,543.87,347.31,27.95)
    # 2221: the left corner lies 1.87 m west of the right one. Finish
    # the steps before either wall turns. Cut each straight run normal
    # to its own direction, rather than joining the two corner vertices.
    t=cut(541.01,350.816,542.07,351.514,28.26)
    u=cut(536.56,357.766,537.81,358.456,30.63)
    v=cut(537.14,360.101,537.83,359.21,30.63)
    steep=cut(539.79,361.621,540.36,360.674,30.91)
    w=cut(543.468,363.73,544.01,362.785,32.99)
    store(approach,[approach['rows'][0],p]+flight([p,cut(552.79,332.52,553.96,333.12,20.62),
          cut(551.48,334.48,552.63,335.59,20.94),q])+
          flight([q,cut(548.94,337.88,549.26,339.85,22.11),
                  cut(547.54,339.10,548.03,340.57,22.95),a1])+
          [cut(545.73,339.04,545.54,341.09,23.81),a2]+
          flight([a2,cut(543.978,337.835,543.62,340.20,24.22),b1])+
          [b2]+flight([b2,cut(540.63,338.94,541.15,340.12,25.61),c1])+
          [cut(538.163,339.74,539.51,341.20,26.68),
           cut(537.661,340.594,539.59,341.53,26.68),c2]+
          flight([c2,cut(539.04,344.28,540.344,343.567,27.15),
                  cut(540.76,346.79,542.32,346.22,27.75),d1])+
          [cut(542.019,348.617,544.20,348.12,27.95),
           cut(542.04,349.09,543.94,348.65,27.95)]+
          [cut(541.885,349.598,543.55,349.24,28.01),
           cut(541.32,350.384,542.489,350.831,28.18),t]+
          flight([t,cut(539.26,353.549,540.46,354.138,29.19),
                  cut(537.49,356.314,538.74,356.941,30.12),u])+
          [paired(535.622,359.231,537.474,359.004,30.63),v,
           # Both DEM banks have little rise below the roof. The main
           # climb starts only near x540, not immediately at the return.
           cut(538.47,360.864,539.08,359.933,30.73),steep]+
          flight([steep,cut(541.18,362.418,541.74,361.472,31.43),
                  cut(542.05,362.917,542.61,361.975,32.01),w])+
          [cut(543.826,364.838,544.92,363.31,32.99)]+
          [cut(546.89,366.65,547.63,364.88,33.08),
           cut(550.45,368.76,551.02,366.85,32.98),
           cut(553.51,370.58,554.36,368.87,32.94)])
    approach["source"]+=" / GSI 2711 switchback 542"
    # The northern edge of the direct route samples the higher terrace.
    # Follow the lower, continuous DEM bench instead of climbing onto it.
    p=cut(560.62,374.83,561.38,373.25,32.86)
    q=cut(564.55,376.59,565.45,375.14,31.74)
    r=cut(568.02,378.11,568.37,376.5,30.93)
    t=cut(574,380.73,574.64,378.91,29.32)
    u=cut(575.94,382.12,577.13,379.86,28.84)
    store(low,[p]+flight([p,cut(562.83,375.96,563.57,374.27,32.32),q,r,
                         cut(570.88,379.36,571.62,377.75,30.18),t,u]))
    store(out,[cut(581.6,384.99,582.48,383.73,28.49),
               cut(583.76,386.57,584.43,385.38,28.47),
               cut(586.02,388.21,586.86,387.05,28.51),
               cut(588.34,389.91,589.09,388.57,28.55)]+[r for r in out['rows'] if r[0]>590.1])

    p=cut(553.46,373.35,554.45,374.89,33.64)
    q=paired(546.91,376.53,547.95,378.36,35.91)
    r=cut(544.93,377.86,545.99,379.67,36.72)
    t=paired(542.56,379.8,544.03,381.29,37.69)
    u=cut(541.19,381.55,542.65,383.12,38.46)
    store(up,flight([cut(554.84,372.68,555.83,374.64,33.02),p,
                     cut(550.24,374.91,551.13,376.66,34.89),q])+
          flight([q,r,t,u]))
    p=cut(544.25,388.41,545.08,386.78,38.14)
    q=cut(550.76,391.51,551.62,389.96,36.55)
    r=cut(556.35,395.02,556.99,393.39,35.10)
    t=cut(560.17,394.95,559.67,393.12,34.46)
    u=cut(568.99,389.95,568.25,388.53,31.58)
    v=cut(573.92,387.15,573.34,385.15,29.99)
    w=cut(576.18,385.87,575.41,383.61,28.76)
    bend=paired(557.82,395.79,558.21,393.71,35.10)
    store(down,flight([cut(541.84,387.10,542.71,384.85,38.46),p,
                       cut(547.09,389.76,548.09,388.53,37.44),q,r])+
          [paired(557.20,395.66,557.34,393.58,35.10),bend]+
          flight([bend,t,cut(562.44,393.66,561.80,392.27,33.58),
                  cut(565.85,391.73,565.04,390.39,32.59),u,v,w]))
    p=cut(536.66,381.60,536.08,383.07,38.19)
    q=cut(532.77,380.04,532.19,381.56,37.24)
    store(spur,[p]+flight([p,paired(534.72,380.82,534.16,382.33,37.86),q])+
          [cut(529.23,378.62,528.60,380.17,37.12),paired(525.94,377.30,525.31,378.89,36.91)])

    landing(nodes,a,[[558.34,374.43],[558.98,372.13],[557.32,371.36],[555.62,369.50],
               [554.04,371.42],[554.84,372.68],[555.83,374.64],[557.66,374.31]],
            [(low,0),(approach,3),(up,5)])
    landing(nodes,b,[[580.01,383.25],[580.94,382.43],[578.56,380.41],[577.54,380.02],
               [576.45,382.48],[575.96,382.99],[576.77,385.53],[577.16,385.31]],
            [(out,0),(low,3),(down,5)])
    landing(nodes,c,[[541.84,387.10],[542.71,384.85],[542.24,383.71],[540.71,382.16],
               [540.07,382.97],[538.94,384.43],[539.05,385.78]],
            [(down,0),(up,2),(spur,4)])


def triangle(g,nodes):
    """The inside 2221 island separates the OSM stair from the 2711 dogleg."""
    from east_f012 import profile
    e=next((e for e in g.edges if e['id']=='osm_683812140.0:1'),None)
    if not e:return

    def node(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i

    def arm(name,i,j,rows,source):
        a=dict(id='island542:'+name,nodes=[i,j],kind='계단',layer=0,keep_sections=True)
        set_rows(a,rows,source)
        g.edges.append(a)
        return a

    r=e['rows']
    i=next(k for k,p in enumerate(r) if p[3:5]==[545.98,339.07])
    j=next(k for k,p in enumerate(r) if p[3:5]==[538.904,339.625])
    lo=node(545.53,340.04,23.81)
    hi=node(538.71,341.11,26.68)
    base=[r[i+2][5:7],r[i][5:7],r[i][3:5],r[i+2][3:5]]
    top=[r[j+3][3:5],r[j+3][5:7],[539.71,341.83],r[j][5:7],r[j][3:5],r[j+1][3:5],r[j+2][3:5]]
    # Do not carry the hillside behind the top turn onto this arm.
    # The terrace ends at the narrow neck of the triangle.
    side=profile([base[0],[544.317,341.25],[543.948,344.63]],
                 [base[1],[546.032,342.03],[546.126,344.854]],
                 [(0,23.81,0),(1.62,24.61,5),(3.96,25.72,7)])
    # The inside triangle ends before the outside wall does. Turn on
    # the terrace, retaining the narrow passage between the two lanes.
    side.extend([section([543.921,344.905],[545.68,345.289],25.88,1),
                 section([543.904,345.077],[544.382,346.554],25.88),
                 section([543.69,344.872],[543.48,345.801],26.04,1)])
    side+=profile([[543.69,344.872],[543.20,344.401],[541.681,342.944]],
                  [[543.48,345.801],[540.959,343.696]],
                  [(0,26.04,0),(1.64,26.36,2),(3.12,26.68,2)])
    side.extend([section([541.297,342.575],[540.344,343.567],26.68),
                 section([540.42,341.733],[540.018,342.62],26.68)])
    other=arm('inner',lo,hi,side,'OSM + GSI 2221 triangle / DEM1 access and steps estimated')
    source=e['source'].removeprefix('field: ')
    outer=arm('west',lo,hi,r[i+3:j],source)
    tail=arm('north',hi,e['nodes'][1],r[j+4:],source)
    tail.update(shared_end=True,end_mouth=e['end_mouth'])
    e['nodes'][1]=lo
    set_rows(e,r[:i],source)
    landing(nodes,lo,base,[(other,0),(e,1),(outer,3)])
    landing(nodes,hi,top,[(tail,0),(other,2),(outer,3)])
