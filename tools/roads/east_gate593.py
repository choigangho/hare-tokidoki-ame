"""The two offset stair junctions above the east side of EPB_0158."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def _stone_run():
    """Turn at the staggered 2221 corners, leaving a tread at the bend."""
    left=np.array([[622.755,351.649],[609.431,376.553],[604.415,384.726]])
    right=np.array([[625.221,351.674],[624.472,352.648],
                    [615.390,372.563],[606.859,386.960]])
    def cut(y,h,step):
        half=np.interp(y,[352.15,371.82,377,385.245],[.501,.743,.89,.515])
        a,b=y-half,y+half
        return section([np.interp(a,left[:,1],left[:,0]),a],
                       [np.interp(b,right[:,1],right[:,0]),b],h,step)

    # Local DEM1 slope breaks sampled down the middle of the passage.
    # The transverse fall beside EPB_0167 is not a step.
    def flight(points):
        n,y,z=np.array(points).T
        at=np.arange(1,int(n[-1])+1)
        return [cut(p,h,1) for p,h in zip(PchipInterpolator(n,y)(at),
                                          PchipInterpolator(n,z)(at))]

    return (flight([(0,351.37,13.884),(1,352.15,14.05),(7,354.82,15.08),
                    (17,359.80,16.71),(24,364.53,17.81),(30,368.44,18.78),
                    (35,371.82,19.64)])+
            [cut(372.51,19.64,0)]+
            flight([(0,372.51,19.64),(4,374.84,20.30),(8,376.64,20.96),
                    (12,378.19,21.61),(18,382.17,22.54),(23,384.55,23.34),
                    (25,385.245,23.67)]))


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_683812142.0' not in by:return
    west,cross=[by[f'osm_683812140.0:{i}'] for i in (3,4)]
    foot,north=[by[f'osm_123167254.0:{i}'] for i in (2,3)]
    south=by['osm_683812142.0']
    a,b=cross['nodes']
    # 2711 joins the three paths well SW of the OSM branch. Move the
    # other end onto the landing between the 2221 stone stair margins.
    relocate(g,nodes,a,[591.89,391.23,28.14])
    relocate(g,nodes,b,[597.35,394.33,26.22])
    def point(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i
    c=point(605.27,386.85,23.67)
    end=point(613.69,394.335,28.82)
    foot['nodes'][1]=c
    middle=dict(id='osm_123167254.0:2b',nodes=[c,b],kind='계단',layer=0)
    spur=dict(id='gate593:east',nodes=[c,end],kind='계단',layer=0)
    g.edges.extend([middle,spur])

    def cut(x,y,u,v,z,paired=True):
        r=section([x,y],[u,v],z)
        if paired:r[8]=0
        return r
    def put(e,rows):
        source='gate593 / GSI 2221 + 2711, DEM1 estimated profile and treads'
        if e in (foot,middle,north):source+=' / stone stair tag'
        if e is spur:source+=' / boundary only, access unknown'
        set_rows(e,rows,source)
        e['keep_sections']=True

    # Each group stops at its surveyed slope break. Fit the two banks
    # independently. Sample step centres at equal contour intervals with
    # a minimum run constraint near the steepest wall-side DEM cells.
    def steps(*cuts):
        r=np.array(cuts)
        d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(r[:,:2],axis=0),axis=1))]
        heights=r[:,2]
        total=heights[-1]-heights[0]
        count=round(abs(total)/.16)
        f=np.linspace(0,1,count+1)
        mark=PchipInterpolator((heights-heights[0])/total,d)(f)
        scale=min(1.,max(0.,(d[-1]/count-.275)/max(.001,d[-1]/count-np.diff(mark).min())))
        mark=scale*mark+(1-scale)*f*d[-1]
        levels=.8*(heights[0]+f*total)+.2*PchipInterpolator(d,heights)(mark)
        # On a bend the inner bank can run out of tread even when
        # the midpoint clears. Reserve 26 cm on both sides, then fit
        # the contour stations in the remaining space.
        bank=PchipInterpolator(d,r[:,3:7])
        grid=np.linspace(0,d[-1],1001)
        dx=np.diff(bank(grid).reshape(-1,2,2),axis=0)
        arc=np.r_[0,np.linalg.norm(dx,axis=2).min(axis=1).cumsum()]
        desired=np.interp((mark[1:]+mark[:-1])*.5,grid,arc)
        reserve=.26*np.arange(count)
        spare=arc[-1]-reserve[-1]
        assert spare>.2, (cuts[0],spare)
        margin=min(.27 if cuts[0][7] else .17,spare/2)
        free=np.maximum.accumulate(np.clip(desired-reserve,margin,spare-margin))
        banks=bank(np.interp(reserve+free,arc,grid))
        return [section(p[:2],p[2:],h,1) for p,h in zip(banks,levels[1:])]+[cuts[-1]]

    # West stays on the upper bench; the steep DEM fall on the building
    # side is transverse. The two lower outside corners pinch at the fork.
    put(west,west['rows'][:2]+[
        cut(581.60,384.99,582.48,383.73,28.51),
        cut(583.54,386.41,584.43,385.38,28.47),
        cut(585.57,387.89,586.56,386.84,28.44),
        cut(588.35,389.92,589.12,388.59,28.33)])
    top=cut(592.60,392.52,593.50,390.88,28.14)
    base=cut(595.73,394.62,596.18,392.65,26.22)
    put(cross,steps(top,cut(593.93,393.41,594.69,391.67,27.49),
                    cut(594.96,394.10,595.53,392.23,26.87),base))

    # The old route jumped 3.4 m in under three metres. Follow the
    # mapped bend around 587,374 and start climbing on the south bank.
    p=cut(588.85,366.23,590.24,366.75,21.51)
    # The centre flattens beside the retaining wall (opposite banks
    # differ by almost 4 m). Keep the bend clear, then climb again
    # towards the level pocket around x594 instead of over the corner.
    q=cut(586.03,374.11,588.06,374.08,24.76)
    r=cut(586.50,376.56,588.64,376.44,24.80)
    t=cut(591.29,382.61,592.44,381.47,25.13)
    u=cut(593.41,387.31,595.04,387.21,26.73)
    v=cut(591.99,389.52,593.89,389.95,28.14)
    put(south,south['rows'][:127]+[
        cut(596,351.38,597.59,352.37,20.58),
        cut(593.37,356.84,594.78,357.87,20.63),
        cut(590.95,361.87,592.21,362.90,21.03),p]+
        steps(p,cut(587.94,368.11,589.31,368.57,21.69),
              cut(586.99,370.48,588.49,370.53,22.15),
              cut(586.42,371.90,587.89,372.41,23.47),q)+
        [cut(586.15,375.36,588.24,375.19,24.78),r,
         cut(587.03,377.40,588.92,376.98,24.82),
         cut(587.89,378.32,589.21,377.49,24.85),
         cut(589.60,380.48,590.75,379.39,24.91),t]+
        steps(t,cut(592.69,384.26,594.12,383.31,25.54),
              cut(593.56,385.48,595.41,384.76,26.09))+
        [cut(593.53,386.03,595.65,385.74,26.10)]+
        steps(cut(593.53,386.03,595.65,385.74,26.10),
              cut(593.51,386.57,595.48,386.43,26.41),u)+
        steps(u,cut(592.61,388.56,594.45,388.61,27.18),v))

    # Stone stair: separate lower and upper runs at the entrances.
    approach=foot['rows'][:16]
    for row in approach[10:]:
        row[:2]=np.mean([row[3:5],row[5:7]],axis=0).round(4).tolist()
    put(foot,approach+_stone_run())
    p=cut(603.54,385.79,605.61,388.30,23.67)
    q=cut(598.74,391.62,600.96,393.82,26.22)
    put(middle,steps(p,cut(601.49,388.28,603.45,390.86,24.26),
                     cut(599.71,390.44,601.73,392.90,25.21),q))
    p=cut(596.05,394.83,598.53,396.70,26.22)
    # Both banks open into a broad 35 m shelf. The east edge turns
    # outward before the west notch. No steps across this flat apron.
    q=cut(580.30,413.67,582.69,415.43,30.84)
    r=cut(573.28,422.45,575.98,423.75,34.91)
    t=cut(571.12,429.11,576.20,431.05,35.25)
    put(north,steps(p,cut(594.61,396.55,596.98,398.54,26.79),
                    cut(592.31,399.30,594.56,401.41,27.50),
                    cut(588.78,403.52,591.33,405.24,28.37),
                    cut(583.96,409.29,586.56,410.89,29.91),q)+
        steps(q,cut(579.11,415.09,581.64,416.65,31.14),
              cut(577.49,417.03,579.49,419.07,32.19),
              cut(574.58,420.51,576.94,422.30,34.32),r)+
        [cut(572.65,423.38,575.28,424.81,34.99),
         cut(571.68,424.83,577.04,426.21,35.05),
         cut(570.32,426.85,578.58,427.42,35.10),
         cut(571.67,428.09,577.52,429.04,35.14),t]+
        steps(t,cut(570.16,430.90,575.01,432.87,35.96),
              cut(568.25,436.65,571.30,438.55,37.87),
              cut(566.61,439.08,569.68,441.02,38.81),
              cut(565.66,440.48,568.47,442.87,39.56),
              cut(565.20,441.82,567.96,443.64,39.997,False))+
        [north['rows'][-1]])
    # Blind end on both GSI banks. No upper connection in the imagery.
    p=cut(606.31,388.83,607.34,387.41,23.67)
    q=cut(612.94,394.64,613.93,393.55,28.82)
    put(spur,steps(p,cut(608.92,390.79,609.77,389.67,25.79),
                   cut(611.07,392.85,611.97,391.72,27.69),q)+
        [cut(613.19,394.88,614.19,393.79,28.82)])

    landing(nodes,a,[[592.60,392.52],[593.50,390.88],[593.74,390.31],
                     [591.82,389.79],[591.53,390.24],[590.46,389.51],[589.83,390.99],
                     [591.15,391.96],[591.40,391.71]],[(cross,0),(south,2),(west,5)])
    landing(nodes,b,[[596.05,394.83],[598.53,396.70],[600.54,394.32],[598.30,392.15],
                     [596.91,392.57],[596.56,392.68],[596.02,394.81]],
            [(north,0),(middle,2),(cross,5)])
    landing(nodes,c,[[603.54,385.79],[605.61,388.30],[606.31,388.83],[607.34,387.41],
                     [606.86,386.96],[607.23,386.34],[604.06,385.15]],
            [(middle,0),(spur,2),(foot,5)])
