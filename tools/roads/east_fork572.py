"""Two paths around the hillside and the closed western spur above EPB_0138."""
import numpy as np
from field import section
from east_switchback import relocate
from west_turn import set_rows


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

    # The GSI switchback at 540,342 overlaps EPB_1026. Stay in the
    # gap to its east (OSM); pick up both GSI margins above that block.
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
    r=cut(544.05,347.29,545.51,348.04,27.57)
    t=paired(541.01,350.82,542.49,350.83,28.26)
    u=cut(535.98,358.66,537.85,358.38,30.46)
    v=cut(536.31,359.63,538.26,359.46,30.46)
    w=cut(543.83,364.84,544.92,363.31,32.99)
    store(approach,[approach['rows'][0],p]+flight([p,cut(552.79,332.52,553.96,333.12,20.62),
          cut(551.48,334.48,552.63,335.59,20.94),q])+
          flight([q,cut(547.54,339.1,549.26,339.85,22.39),
                cut(545.75,340.85,547.78,341.13,23.51),
                cut(544.83,342.71,546.36,343.02,24.74),
                cut(544.38,345.1,546.13,344.85,25.95),r])+
          flight([r,cut(542.33,349.25,543.79,349.52,28.02),t])+
          flight([t,cut(539.26,353.55,540.92,353.38,28.99),
                cut(537.49,356.32,539.21,356.17,29.86),u])+
          [paired(535.62,359.23,537.47,359,30.46),v]+
          flight([v,cut(539.09,361.22,540.71,360.88,31.12),
                cut(541.62,362.67,543.25,362.34,32.24),w])+
          [cut(546.89,366.65,547.63,364.88,33.08),
           cut(550.45,368.76,551.02,366.85,32.98),
           cut(553.51,370.58,554.36,368.87,32.94)])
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

    def landing(n,ring,arms):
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
    landing(a,[[558.34,374.43],[558.98,372.13],[557.32,371.36],[555.62,369.50],
               [554.04,371.42],[554.84,372.68],[555.83,374.64],[557.66,374.31]],
            [(low,0),(approach,3),(up,5)])
    landing(b,[[580.01,383.25],[580.94,382.43],[578.56,380.41],[577.54,380.02],
               [576.45,382.48],[575.96,382.99],[576.77,385.53],[577.16,385.31]],
            [(out,0),(low,3),(down,5)])
    landing(c,[[541.84,387.10],[542.71,384.85],[542.24,383.71],[540.71,382.16],
               [540.07,382.97],[538.94,384.43],[539.05,385.78]],
            [(down,0),(up,2),(spur,4)])
