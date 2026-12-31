"""Two different climbs behind the fork, and the rising lane around EPB_0128."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_307663053.0:0' not in by:return
    west,south=[by[f'osm_307663053.0:{k}'] for k in range(2)]
    climb,east=[by[f'osm_403817510.0:{k}'] for k in range(2)]
    north=by['osm_683812576.0']
    a,b=climb['nodes']
    relocate(g,nodes,a,[502.38,365.77,31.27])
    relocate(g,nodes,b,[525.78,405.28,45.38])

    def point(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i

    fork=point(496.94,370.05,32.64)
    tip=point(489.105,386.315,39.04)
    west['nodes'][1]=fork
    spur=dict(id='hill503:blind',kind='계단',layer=0,nodes=[fork,tip])
    link=dict(id='osm_307663053.0:fork',kind='계단',layer=0,nodes=[fork,a])
    g.edges.extend([spur,link])

    def road(e,rows):
        set_rows(e,rows,'hill503 / GSI 2221 + 2711, DEM1 interpolated landings and treads; access estimated')
        e['keep_sections']=True

    def cut(x,y,u,v,z):
        r=section([x,y],[u,v],z)
        r[8]=0
        return r

    def run(cuts,indices):
        # Place contours independently along each bank. The two upper
        # routes have very different grades despite sharing a bearing.
        r=np.array(cuts)
        i=np.arange(1,indices[-1]+1)
        # Interpolating in step numbers alone pinched the inside of the turn.
        # Fit the plan in metres, easing short flights towards even spacing.
        distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1))]
        stations=np.interp(i-.5,indices,distance)
        if distance[-1]/indices[-1]<.5:
            stations=.42*stations+.58*(i-.5)*distance[-1]/indices[-1]
        banks=PchipInterpolator(distance,r[:,3:7])(stations)
        heights=PchipInterpolator(indices,r[:,2])(i)
        return [section(p[:2],p[2:],z,1) for p,z in zip(banks,heights)]+[cuts[-1]]

    # The narrow projecting island at 496.42 separates a through lane
    # from a much steeper blind stair. Never weld their northern ends.
    p=cut(484.27,389.03,482.77,387.80,36.16)
    # The south bank turns at y375.22. The opposite turn lies another
    # two metres down the lane. Pair the lips across each straight
    # section; keep the diagonal into the shared landing level.
    q=cut(494.94,372.54,493.574,371.323,32.64)
    # The last automatic step ended 2 cm before the right end of p,
    # reversing the centreline. Put its riser at the surveyed cut.
    p[7]=1
    road(west,west['rows'][:145]+[p]+run([p,
        cut(486.646,385.614,484.903,384.49,35.54),
        cut(490.34,379.50,488.636,378.388,34.75),
        cut(492.257,376.312,490.574,375.22,34.10),
        cut(493.419,374.39,491.54,373.966,33.79),q],[0,4,9,13,15,22]))
    p=cut(496.66,370.99,498.40,372.14,32.64)
    q=cut(488.47,385.50,490.16,386.15,39.04)
    road(spur,run([p,cut(494.39,373.98,495.75,375.15,34.37),
        cut(492.41,376.59,493.90,378.30,35.81),
        cut(490.52,380.38,492.24,381.13,37.27),q],[0,11,20,29,40])+
        [cut(488.25,386.00,489.96,386.63,39.04)])
    p=cut(499.11,371.33,496.71,368.85,32.64)
    q=cut(501.80,368.27,499.16,366.93,31.27)
    road(link,run([p,cut(500.55,369.69,498.09,367.77,32.03),q],[0,4,9]))

    p=cut(502.56,362.43,500.44,363.29,31.27)
    q=cut(499.02,357.41,497.35,358.08,29.83)
    r=cut(496.98,354.53,495.65,355.79,29.71)
    road(south,run([p,cut(501.02,360.25,498.75,359.96,30.45),q],[0,5,9])+
         [r]+run([r,cut(494.03,350.34,491.57,350.31,27.96)],[0,11])+south['rows'][22:])

    # The inner edge rounds the building before the outer edge turns.
    # Leave the bend and the nearly flat run along the north wall clear.
    p=cut(504.98,365.06,503.27,363.44,31.27)
    q=cut(510.04,364.62,510.93,362.66,32.57)
    r=cut(511.75,366.35,513.53,364.96,32.61)
    t=cut(510.68,374.50,511.98,373.89,35.43)
    u=cut(510.11,382.05,511.23,381.69,36.02)
    v=cut(514.21,389.64,515.91,389.29,40.06)
    w=cut(524.68,405.29,525.99,403.49,45.38)
    road(climb,run([p,cut(508.32,364.48,507.74,362.98,31.90),q],[0,4,8])+
         [cut(511.02,365.12,513.75,363.67,32.59),r]+
         run([r,cut(511.86,367.46,513.26,366.49,33.27),
              cut(511.42,370.10,512.73,369.57,34.92),t],[0,4,14,17])+
         [cut(510.16,377.63,511.52,376.54,35.60),
          cut(510.13,380.07,511.35,379.63,35.77),u]+
         run([u,cut(510.82,384.21,512.68,384.41,37.16),
              cut(512.28,386.76,514.13,386.60,38.77),v],[0,7,17,25])+
         run([v,cut(517.77,394.96,519.38,394.54,41.69),
              cut(520.45,398.97,522.17,398.75,43.13),
              cut(523.03,402.82,524.21,401.83,44.40),w],[0,10,19,27,33]))
    road(north,north['rows'][:228]+[
        cut(529.35,412.36,527.81,412.06,46.27),
        section([528.81,410.56],[526.95,410.10],46.10,1),
        section([528.56,409.72],[526.54,409.16],45.93,1),
        section([528.34,408.99],[526.25,408.49],45.75,1),
        section([528.17,408.43],[526.02,407.98],45.57,1),
        section([527.99,407.85],[525.78,407.43],45.38,1),
        cut(527.90,407.55,525.58,406.98,45.38)])
    road(east,[cut(531.67,408.17,532.08,406.69,45.15),
               cut(533.93,409.50,534.55,408.12,45.08),
               cut(536.33,410.91,537.82,410.19,44.96),
               cut(538.77,412.90,540.63,412.55,44.78),
               cut(540.24,414.76,542.09,414.78,44.60)]+east['rows'][58:])

    landing(nodes,fork,[[496.66,370.99],[498.40,372.14],[499.11,371.33],[496.71,368.85],
                        [494.21,370.82],[496.42,370.74]],[(spur,0),(link,2),(west,4)])
    landing(nodes,a,[[504.98,365.06],[503.27,363.44],[502.56,362.43],[500.44,363.29],
                    [500.66,365.75],[499.65,366.54],[502.38,367.61],[503.99,365.78]],
            [(climb,0),(south,2),(link,5)])
    landing(nodes,b,[[527.74,407.02],[529.18,405.17],[526.34,403.67],[525.16,406.01]],
            [(east,0),(climb,2),(north,3)])
