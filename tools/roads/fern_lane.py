"""N302 rising pavement and the GSI alley returning west behind the sheds."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section, replace


def west_steps(lane,rows):
    # Descending, east end of each nose first. The photo is looking up.
    # EN pairs, foot elevation and exposed face in m. A deep tread also
    # has a grade, so differences between successive feet are not risers.
    bottom=[
        (-23.103,53.210,-24.138,53.779,6.562,.159),  # N325 #14
        (-23.217,53.047,-24.272,53.635,6.389,.169),
        (-23.416,52.759,-24.471,53.351,6.193,.188),
        (-23.611,52.478,-24.683,53.080,5.996,.189),
        (-23.730,52.272,-24.831,52.890,5.770,.221),
        (-24.271,51.243,-25.364,51.859,5.580,.129),
        (-24.448,50.858,-25.556,51.496,5.400,.170),
        (-24.712,50.372,-25.806,51.045,5.204,.183),
        (-25.430,49.241,-26.380,50.137,4.955,.164)]  # #6
    # The upper run disappears into shadow. Interpolate the two margins
    # independently to the last visible nose. Seven drops are provisional.
    upper=rows[-1]
    banks=PchipInterpolator([0,.35,1],[
        upper[3:7],[-22.183,54.493,-23.584,55.481],bottom[0][:4]])
    top=bottom[0][4]+bottom[0][5]
    for i in range(1,8):
        p=banks(i/8)
        rows.append(section(p[:2],p[2:],upper[2]+(top-upper[2])*i/7,1))
    faces=[0]+[round(abs(a[2]-b[2])*b[7],3) for a,b in zip(rows,rows[1:])]
    for x,y,u,v,z,rise in bottom:
        rows.append(section((x,y),(u,v),z,1))
        faces.append(rise)
    rows.append(lane['rows'][-1])
    replace(lane,rows,'GSI 2221 / DEM1 LN061 / N325 #14 to #6, pose and hidden flight estimated')
    lane['riser_m']=faces+[0]


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'west-spur:0' not in by:return
    lane,spur,south,north=[by[k] for k in ('LN061','west-spur:0','road27:2','shade-low')]
    spur['nodes'].reverse()
    def set_height(node,z):
        key=next(k for k,v in g.nodes.items() if v[0]==node)
        g.nodes[key]=[node,z]
    # At the west end DEM1 crosses the high bank and reads 15.15m,
    # then drops 2.55m within two metres. The main walk grid on the
    # east approach stays at 13.95. Use that level across the gap.
    corner=section((-10.03,77.35),(-10.71,78.26),13.95)
    old=g.nodes.pop((-10.6,77.92))
    assert old[0]==lane['nodes'][0]
    g.nodes[tuple(corner[:2])]=[old[0],13.95]
    rows=[corner,section((-10.21,77.23),(-11.06,77.96),13.95),
          section((-10.38,77.05),(-11.31,77.64),13.95)]
    # Keep the separate 2221 margins. Distribute the drops between
    # the DEM shoulders, not through the local bank at y=56.
    # Start at the end of the level return. Starting one cut earlier
    # places the first drop behind the landing along its inner edge.
    rails=np.array([rows[-1][3:7],[-13.15,71.59,-14.19,72.44],
                    [-14.96,67.64,-16.50,68.27],[-14.71,67.52,-16.65,68.00],
                    [-17.50,62.70,-19.03,63.72],[-20.35,57.65,-21.89,58.59],
                    [-23.12,52.75,-24.52,53.88],[-24.82,49.75,-26.29,50.61]])
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff((rails[:,:2]+rails[:,2:])/2,axis=0),axis=1))]
    trace=PchipInterpolator(t,rails)
    # Local height controls and inferred riser counts between them.
    controls=[(0,13.95,0),(3.45,12.04,12),(6.1,11.70,2),(10.8,11.23,0),
              (12.3,10.91,2),(15.65,9.15,11),(18.7,8.68,3),
              (22.0,8.42,0),(24.5875,7.955,3)]
    for (s,h,_),(end,z,n) in zip(controls,controls[1:]):
        for f in np.linspace(0,1,(n or 6)+1)[1:]:
            p=trace(s+f*(end-s))
            rows.append(section(p[:2],p[2:],h+f*(z-h),int(bool(n))))
    west_steps(lane,rows)
    # N302 shows continuous sloping pavement. Use the ShadeFork low
    # axis as vertical control. Keep the west stair threshold level but
    # carry the slope across the fork instead of compressing it at the lips.
    z=17.44
    set_height(north['nodes'][0],z)
    ring=[[6.13,71.43],[7.37,70.45],[6.47,69.39],[5.38,70.23],[5.14,71.07],[5.53,71.82]]
    lips=[17.59,17.59,17.15,17.15,z,z]
    north.update(paving=[p+[h] for p,h in zip(ring,lips,strict=True)],
                 paving_center=[6.27,70.555,z],paving_sides=[1,3,5],open_sides=[0,2,4])
    def arm(e,i):
        e.update(shared_start=True,mouth=i,keep_sections=True)
        a,b=ring[i:i+2]
        h=np.subtract(a,b)*.24
        return [section([6.27,70.555]+h,[6.27,70.555]-h,z),section(a,b,lips[i])]
    replace(north,arm(north,0)+north['rows'][3:],'N302 / ShadeFork low, mouth estimated')
    # Recover the old profile gradually before the turn under the trees.
    rise=north['rows'][1:10]
    run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.array(rise)[:,:2],axis=0),axis=1))]
    grade=PchipInterpolator([0,run[-2],run[-1]],[lips[0],19.07,rise[-1][2]])
    for r,distance in zip(rise[1:-1],run[1:-1],strict=True):
        r[2]=round(float(grade(distance)),3)
    approach=by['join8']
    set_height(south['nodes'][1],16.08)
    seam=section((4.68,67.20),(3.46,68.16),16.08,center=(4.03,67.71))
    replace(south,arm(south,2)+[section((5.76,68.51),(4.47,69.44),16.64),seam],
            'N302 / ShadeFork low, south tie estimated')
    tip=by['LN130']['rows'][-1]
    replace(approach,[seam,section((3.70,65.95),(2.57,66.72),15.46),
                      section(tip[5:7],tip[3:5],tip[2],center=tip[:2])],
            'N302 / main walk grid, lower slope estimated')
    # 2201 lips run to the shed corner. The unmeasured interval back
    # to 2221 turns across the contour, leaving a flat head to LN061.
    rows=arm(spur,4)
    # At x=-2 DEM1 levels out near 14.2m. End the descent there
    # with longer treads, then carry the low contour to the west.
    drop=PchipInterpolator([0,4,9,14,19,22],[0,.137,.25,.39,.54,.65])
    for i in range(1,27):
        f=drop(i) if i<=22 else .65+(i-22)*.0875
        a=np.array(ring[4])*(1-f)+np.array([-7.79,77.41])*f
        b=np.array(ring[5])*(1-f)+np.array([-7.42,78.15])*f
        rows.append(section(a,b,z-(z-13.95)*min(1,i/22),int(i<=22)))
    rows.extend([section((-8.38,77.45),(-8.24,78.35),13.95),
                 section((-9.26,77.46),(-9.36,78.40),13.95),
                 section((-9.75,77.44),(-10.22,78.38),13.95),
                 corner.copy()])
    replace(spur,rows,'GSI 2201 / main walk grid, 2.8m gap and stairs estimated')
