"""F039–F062: one continuous survey across the two map cuts."""
import numpy as np
from field import section
from scipy.interpolate import PchipInterpolator



def connect(g):
    by={e['id']:e for e in g.edges}
    if 'osm_599997426.1:1' not in by:return
    upper=by['osm_599997426.0']
    long,short=by['LN109:0'],by['LN109:1']
    lower=by['osm_599997426.1:1']
    south=by['osm_599997426.1:2']
    west=by['osm_683812578.0']
    duplicate=by['osm_599997426.1:0']
    # Both clips describe the same turn inside a single pair of GSI
    # edges. Two cross-links were introduced only by the clipping.
    for node in duplicate['nodes']:
        snap=next(e for e in g.edges if e['source'].startswith('snap:') and node in e['nodes'])
        g.edges.remove(snap)
    g.edges.remove(duplicate)
    g.omit.append([duplicate['id'],'F044~053 경계 중복 계단을 LN109에 통합'])
    lower['nodes'][0]=short['nodes'][1]
    def pin(n,r):
        old=next(p for p,(j,z) in g.nodes.items() if j==n)
        del g.nodes[old]
        g.nodes[tuple(r[:2])]=[n,r[2]]
    def set_rows(e,rows):
        count=sum(r[7] for r in rows)
        e.update(rows=rows,steps=count,kind='계단' if count else '골목',
                 source='field: F044/053/062 GSI 2221 + east DEM1, LN109 plan only / risers estimated',
                 keep_sections=True,estimated=True)
    # Distance along LN109, outside (rail) and inside (wall) measured
    # separately. Ease through the corner at the 332 m guide vertices.
    # F053 has a narrow pinch between the wall and rail before the gate.
    margins=np.array([
        [9.56,375.77,340.16,375.01,339.87],
        [12.12,376.83,337.82,375.84,337.4],
        [14.64,377.88,335.50,376.63,334.97],
        [16.79,378.87,333.67,377.23,332.96],
        [17.62,379.24,332.82,377.56,332.58],
        [18.18,379.54,332.30,377.90,332.10],
        [18.72,379.87,331.89,378.26,331.61],
        [19.38,380.35,331.42,378.67,331.03],
        [20.70,381.05,330.35,379.92,329.56],
        [22.72,382.23,328.86,381.33,328.15],
        [24.24,383.08,327.61,382.26,326.88],
        [25.16,383.82,327.02,382.7,326.06],
        [25.75,384.32,326.68,382.93,325.40],
        [26.41,384.70,326.15,383.17,324.87],
        [27.27,385.18,325.42,383.41,324.25],
        [29.29,386.06,323.54,384.06,322.66],
        [33.33,387.79,319.79,385.73,318.99],
        [35.34,388.57,317.72,386.49,317.18],
        [36.36,388.96,316.89,386.98,316.40],
        [39.89,389.65,313.41,387.84,312.99],
        # F062: inside the handrail, distinct from the outer 2221 line.
        [42.42,389.75,310.85,388.68,310.55],
        [44.35,389.96,308.82,389.11,308.69],
        [45.45,390.14,307.72,389.32,307.56],
        [47.47,390.62,305.75,389.92,305.46],
        [47.82,390.76,305.45,389.96,305.12]])
    edges=PchipInterpolator(margins[:,0],margins[:,1:])
    def row(t,z,step=0):
        q=edges(t)
        return section(q[:2],q[2:],z,step)
    # F044 faces uphill at h180. Keep the seam on the long tread.
    first=section(margins[0,1:3],margins[0,3:],50.355,center=upper['rows'][-1][:2])
    # Fit three sets of projected noses together, with eyes 1.66 m
    # above the local step at F039 and F042. The top is clipped by x=370. Coordinates
    # are fitted estimates, not measurements of each hidden riser.
    north=[355.095,354.813,354.531,354.249,353.967,353.699,353.437,353.178,
           352.916,352.647,352.368,352.077,351.773,351.458,351.134,350.81,
           350.497,350.205,349.973,349.748,349.523,349.298,349.073,348.848,
           348.515,348.19,347.553,347.286,346.995,346.692,346.391,346.105,
           345.842,345.582,345.323,345.05,344.825,344.468,344.12,343.777,
           343.442,343.217,342.992,342.767,342.542,342.317,342.092,341.865,
           341.57,341.216,340.814,340.44]
    heights=[58.190,58.029,57.869,57.708,57.547,57.387,57.226,57.065,
             56.905,56.746,56.587,56.431,56.276,56.123,55.973,55.825,
             55.681,55.540,55.402,55.267,55.132,54.997,54.862,54.726,
             54.587,54.445,54.296,54.146,53.996,53.848,53.702,53.558,
             53.414,53.269,53.124,52.978,52.830,52.681,52.529,52.375,
             52.215,52.051,51.885,51.716,51.546,51.376,51.206,51.036,
             50.866,50.696,50.526,50.355]
    axis=PchipInterpolator([340,345.8,349.1,352.9,355.377],[375.387,373.50,372.33,370.85,370])
    width=PchipInterpolator([340,340.44,342.3,344.8,347.55,348.85,351.2,355.377],
                            [.81,.70,.76,.76,.97,.66,.81,1.10])
    up=[upper['rows'][0]]
    for y,z in zip(north,heights,strict=True):
        x=float(axis(y))
        tilt=np.interp(y,[340,340.44,340.814,341.216,344.8,348.85,355.377],
                       [.36,.16,.44,.34,.43,.41,.35])
        half=float(width(y))*.5/np.hypot(1,tilt)
        up.append(section((x+half,y+tilt*half),(x-half,y-tilt*half),z,1))
    set_rows(upper,up+[first])
    upper['source']='field: F039/042/044 projected noses, GSI 2221 + DEM1 / count, width and risers estimated'
    upper['keep_sections']=True
    lead=[first,row(9.68,50.22,1),row(10.46,50.06,1),row(12.12,49.91),
          row(12.60,49.75,1),row(13.68,49.62),row(14.10,49.46,1),row(14.64,49.31)]
    set_rows(long,lead)
    pin(long['nodes'][1],lead[-1])
    # The LN109 heights beyond x=380 sample the last column of the
    # western raster. Keep plan stations only. Smooth the DEM1 profile
    # through the bend, where the inside bank is a metre above the rail.
    turn=[lead[-1]]
    for t,z in [(15.04,49.16),(15.45,49.00),(15.85,48.84),(16.22,48.68),
                (16.60,48.52),(16.97,48.35),(17.30,48.18),(17.62,48.01),
                (17.93,47.84),(18.25,47.67),(18.56,47.50),(18.90,47.33),
                (19.25,47.16),(19.62,46.99),(19.99,46.82),(20.37,46.66),
                (20.75,46.50)]:
        turn.append(row(t,z,1))
    turn.append(row(21.21,46.37))
    set_rows(short,turn)
    pin(short['nodes'][1],turn[-1])
    # The F053 wall pinches the passage above two longer steps.
    down=[turn[-1],row(21.64,46.20,1),row(22.28,45.98),row(22.72,45.82,1),
          row(23.31,45.65,1),row(24.24,45.42),row(25.16,45.19),
          row(25.75,45.08),row(26.41,44.99),row(27.27,44.88),row(28.78,44.65)]
    # F053 looks past the fence. The lower run is hidden. Estimate it
    # from local grade rather than repeating the flight at the boundary.
    for t,z in [(29.26,44.49),(29.73,44.32),(30.21,44.15),(30.64,43.98),
                (31.08,43.81),(31.52,43.64),(31.99,43.47),(32.48,43.30),
                (33.03,43.13),(33.59,42.97),(34.17,42.81),(34.74,42.65),
                (35.30,42.49),(35.88,42.33),(36.49,42.17),(37.08,42.01),
                (37.70,41.85),(38.32,41.69),(38.99,41.53),(39.65,41.37)]:
        down.append(row(t,z,1))
    # F062 h000: estimate the short vertical faces separately from
    # the pitch of each slab. The lowest lip is below the frame.
    faces=[round(abs(r[2]-down[i-1][2]),3) if r[7] else 0 for i,r in enumerate(down)]
    for t,z,skew,rise in [(40.45,41.23,.08,.125),(41.23,41.09,.11,.113),
                          (41.98,40.94,.13,.092),(42.78,40.83,.16,.081),
                          (43.54,40.705,.20,.067),(44.20,40.55,.26,.065),
                          (44.95,40.376,.27,.054),(45.64,40.221,.24,.064),
                          (46.46,40.084,.17,.055),(47.16,39.925,.17,.067),
                          (47.49,39.758,.09,.155)]:
        down.append(section(edges(t+skew)[:2],edges(t-skew)[2:],z,1))
        faces.append(rise)
    down.append(row(47.82,39.69))
    gate=39.49
    node=lower['nodes'][1]
    center=section((390.7,304.50),(390.1,304.34),gate)
    pin(node,center)
    set_rows(lower,down+[center])
    lower.update(shared_end=True,riser_m=faces+[0,0])
    lower['source']+=' / F062 projected lips, sloped treads and apron estimated'
    lip=section((391.31,304.03),(390.03,303.62),gate)
    first_south=[section((390.69,304.51),(390.11,304.33),gate),lip]
    # F062 south: keep a short apron before descending. Heights at
    # the mouth come from the local raster at x=390, not LN132.
    for f,z,step in [(.11,39.43,0),(.23,39.28,1),(.35,39.12,1),(.47,38.96,1),
                     (.60,38.80,1),(.73,38.64,1),(.86,38.50,1),(1.,38.42,0)]:
        first_south.append(section(np.array(lip[3:5])*(1-f)+np.array([392.07,301.754])*f,
                                   np.array(lip[5:7])*(1-f)+np.array([391.05,301.342])*f,
                                   z,step))
    tail=south['rows'][3:]
    for i,r in enumerate(tail[:14]):
        r[2]=round(r[2]-.616*(14-i)/14,3)
    for r in tail[:4]:
        blend=min(1,(301.548-r[1])/1.72)
        r[3:7]=np.round(np.array(r[3:7])*blend+(1-blend)*np.array([r[0]+.51,r[1]+.206,r[0]-.51,r[1]-.206]),3).tolist()
    set_rows(south,first_south+tail)
    south['shared_start']=True
    side=section((389.68,304.84),(389.77,303.86),39.58)
    path=west['rows'][:-2]
    for r in path:
        r[2]=round(float(np.interp(r[0],[380,383.8,386.9,388.1,389.725],[39.812,39.97,40.01,39.82,side[2]])),3)
    set_rows(west,path+[side,section((390.37,304.71),(390.43,304.13),gate)])
    west['shared_end']=True
    lower['paving_center']=center[:3]
    lower['paving']=[p[i:i+2]+[p[2]] for p,i in
                     [(down[-1],3),(lip,3),(lip,5),(side,5),(side,3),(down[-1],5)]]
    lower['paving_sides']=[0,2,4]
