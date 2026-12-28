"""Stone stair saddle above the steep cross-slope west of EPB_0040."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def flight(controls,counts):
    # Parameterize each rail independently. Contour elevations constrain
    # the pitch; shorter inside margins are not scaled copies of the outside.
    c=np.asarray(controls)
    t=np.arange(counts[-1])
    sides=[]
    for j in (0,2):
        bank=c[:,j:j+2]
        distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(bank,axis=0),axis=1))]
        stations=np.interp(t+.55,counts,distance)
        sides.append(PchipInterpolator(distance,bank)(stations))
    heights=PchipInterpolator(counts,c[:,4])(t+1)
    return [section(a,b,z,1) for a,b,z in zip(*sides,heights)]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_123167254.0:5' not in by:return
    east,west=[by[f'osm_123167254.0:{i}'] for i in (5,6)]
    south=by['osm_683812576.0']
    a=south['nodes'][0]
    relocate(g,nodes,a,[528.30,485.68,57.85])

    def put(e,rows):
        set_rows(e,rows,'ridge530 / GSI 2221, DEM1 interpolated flights and landing / '+e['source'])
        e['keep_sections']=True

    def cut(x,y,u,v,z):
        return section([x,y],[u,v],z)

    # The paired GSI lines spread out below the blue roof. Keep the
    # near-level shelf below this flight before the next descent.
    put(east,east['rows'][:5]+flight([
            (562.98,447.93,564.49,449.09,40.988),
            (560.22,449.51,562.97,452.64,42.16),
            (557.83,452.46,560.64,455.68,43.32),
            (555.01,455.95,558.03,458.96,44.44),
            (551.40,460.41,554.43,463.18,45.78)],
            [0,7,14,21,29])+[
        cut(551.22,460.63,554.26,463.38,45.78),
        cut(550.52,461.49,553.52,464.25,45.78)] + flight([
            (550.52,461.49,553.52,464.25,45.78),
            (548.55,463.93,551.36,466.78,46.92),
            (546.37,466.62,548.96,469.59,48.34),
            (543.15,470.27,545.41,473.75,50.13),
            (540.26,473.54,542.93,476.65,51.63),
            (537.88,476.23,539.43,479.89,53.25),
            (535.05,479.16,536.57,482.54,54.72),
            (533.35,480.77,534.79,483.43,55.55),
            (530.81,482.70,532.05,485.14,56.77),
            (529.42,483.75,530.18,487.18,57.85)],
            [0,7,16,27,36,46,55,60,67,74])+[cut(529.29,483.65,530.09,487.28,57.85)])

    # Flatten the hairpin rather than running steps through the apex.
    put(west,west['rows'][:-35]+flight([
            (529.19,506.83,527.26,507.80,63.90),
            (526.50,504.22,524.27,505.43,63.06),
            (525.44,502.24,521.71,502.58,62.57),
            (523.23,498.91,520.14,499.37,61.91)],[0,5,8,12])+
        [cut(523.26,498.77,520.10,499.08,61.91),
         cut(523.36,498.30,520.03,497.65,61.87)]+flight([
            (523.36,498.30,520.03,497.65,61.87),
            (524.45,496.47,520.91,495.82,61.09),
            (526.64,492.82,522.67,491.79,59.81),
            (528.16,490.26,524.35,488.79,58.99),
            (529.41,488.17,525.94,486.10,57.85)],[0,5,13,18,25])+
        [cut(529.51,488.02,525.88,485.78,57.85)])

    # The original path followed the high bank west of the GSI corridor.
    # Its new centre stays near 2711 rather than the wall height.
    put(south,[
        cut(527.72,482.46,525.71,483.04,57.83),
        cut(527.51,481.94,525.81,481.90,57.77),
        cut(527.88,479.50,526.11,480.17,57.63),
        cut(528.37,476.24,526.76,476.86,57.35),
        cut(528.79,473.44,526.99,474.16,57.06),
        cut(528.69,470.98,527.08,471.70,56.91),
        cut(528.35,467.91,526.39,468.31,56.62),
        cut(527.25,463.44,525.47,463.76,56.47),
        cut(526.42,460.11,524.79,460.40,56.30),
        cut(525.86,457.82,524.14,457.19,56.34),
        cut(525.76,455.49,524.36,454.99,56.21)]+flight([
            (525.76,455.49,524.36,454.99,56.21),
            (525.87,454.12,524.49,453.63,55.72),
            (526.03,452.10,524.67,451.91,54.91),
            (526.33,448.37,525.02,448.39,53.94)],[0,3,8,14])+
        [cut(526.33,448.37,525.02,448.39,53.94),
         cut(526.91,447.90,525.07,447.84,53.91)]+flight([
            (526.91,447.90,525.07,447.84,53.91),
            (527.23,444.33,525.41,445.30,53.24),
            (528.16,440.52,526.35,440.72,52.58),
            (528.91,437.47,527.07,437.21,51.96),
            (529.28,435.23,527.49,435.20,51.79),
            (529.64,433.24,527.87,433.27,51.062)],[0,4,8,12,13,17])+south['rows'][161:])
    landing(nodes,a,[[528.24,482.85],[525.97,483.47],[525.22,484.69],
                     [525.83,485.44],[529.63,487.81],[529.95,487.44],[529.09,483.50]],
            [(south,0),(west,3),(east,5)])
    west_spur(g,nodes,south)


def west_spur(g,nodes,upper):
    """A short closed 2221 return on the west side of the long flight."""
    def point(x,y,z):
        n=g.node([x,y],z)[0]
        assert n==len(nodes)
        nodes.append([x,y,z])
        return n

    joint=point(528.86,432.19,51.062)
    end=point(526.533,428.367,52.18)
    rows=upper['rows']
    first=next(i for i,r in enumerate(rows) if r[1]<433.3)
    after=next(i for i,r in enumerate(rows) if r[1]<431.6 and r[7])
    assert rows[first-1][2]==rows[after-1][2]==51.062
    lower=dict(id='osm_683812576.0:lower',nodes=[joint,upper['nodes'][1]],kind='계단',
               layer=0,keep_sections=True,shared_end=upper.pop('shared_end'),
               end_mouth=upper.pop('end_mouth'))
    set_rows(lower,_lower_flight()+rows[-3:],
             'GSI 2221 + 2711 lower hillside / DEM1, landings and risers estimated')
    upper.update(rows=rows[:first],steps=sum(r[7] for r in rows[:first]))
    upper['nodes'][1]=joint

    # DEM1 rises away from the stair landing, levelling at the cap.
    # Stop at the cross-cut; there is no edge pair to the next street.
    spur=dict(id='ridge530:spur',nodes=[joint,end],kind='계단',layer=0,keep_sections=True)
    tread=flight([(528.02,431.40,527.41,431.85,51.062),
                  (527.66,430.67,526.72,430.69,51.56),
                  (527.34,429.71,526.40,429.80,52.04),
                  (527.15,428.96,526.17,429.17,52.18)],[0,3,6,7])
    set_rows(spur,tread+[section([527.027,428.249],[526.039,428.485],52.18)],
             'GSI 2221 closed cap / DEM1, access and steps estimated')
    g.edges.extend([lower,spur])
    landing(nodes,joint,[[527.968,432.80],[529.702,432.946],
                         [529.925,431.685],[528.02,431.40],[527.41,431.85]],
            [(lower,2),(upper,0),(spur,3)])


def _lower_flight():
    """The old straight run cut across the east bank near y420."""
    # GSI 2221. Opposite corners are staggered by 1.3 m near the
    # bottom. The direction of the cuts follows the turn in 2711.
    east=np.array([[527.737,407.021],[530.003,414.532],
                   [530.477,428.53],[529.925,431.685]])
    west=np.array([[525.158,406.013],[527.809,412.055],[528.51,415.867],
                   [528.37,429.613],[528.11,430.961],[528.02,431.40]])
    # Add a tread below the bend to avoid a 20 cm final rise. Use the
    # DEM1 profile inside the new banks rather than the drop beyond
    # the east wall. Longer treads follow the two gentler shelves.
    noses=[431.20,430.89,430.58,430.25,429.88,429.51,429.09,
           428.06,427.53,427.03,426.56,426.04,425.45,424.71,423.92,
           422.57,421.30,420.33,
           419.79,419.35,418.99,418.65,418.31,417.94,417.39,416.72,
           415.76,414.81,413.55,412.20,411.08,410.18,409.18,408.24,407.67]
    heights=PchipInterpolator([0,3,7,10,15,18,22,26,28,31,35],
                              [51.062,50.55,49.91,49.44,48.62,48.12,
                               47.45,46.80,46.48,46.04,45.38])
    def bank(points,y):
        return [np.interp(y,points[:,1],points[:,0]),y]
    cuts=[]
    for i,y in enumerate(noses,1):
        tilt=np.interp(y,[407.67,412.2,414.81,416.72,428.06,431.20],
                          [.20,.23,.11,0,0,.14])
        cuts.append(section(bank(east,y+tilt),bank(west,y-tilt),heights(i),1))
        # Both changes in bearing occur on a level tread.
        if i==7:
            cuts.append(section(bank(east,428.53),bank(west,428.53),heights(i)))
        if i==28:
            cuts.append(section(bank(east,414.532),bank(west,414.292),heights(i)))
    return cuts
