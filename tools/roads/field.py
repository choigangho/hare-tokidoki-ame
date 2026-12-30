"""Local cross sections, metres. No image data required by the compiler."""
import numpy as np

def section(a,b,z,step=0,center=None):
    if center is None:center=(np.array(a)+b)/2
    return [*np.round([*center,z,*a,*b],3),step,1]

def replace(e,rows,source):
    count=sum(r[7] for r in rows)
    e.update(rows=rows,kind='계단' if count else '비탈',estimated=True,
             steps=count,source='field: '+source)

def school_corner(g):
    edges={e['id']:e for e in g.edges}
    # The two road_cl tangents at the sports field differ by 9 degrees.
    # Turn their margins gradually into a single section across the bend.
    south=edges['road40:0']['rows']
    north=edges['road40:1']['rows']
    joint=(np.array(south[-1][3:7])+north[0][3:7])*.5
    for rows in (south[::-1],north):
        origin=np.array(rows[0][:2])
        offset=joint-rows[0][3:7]
        for row in rows:
            u=np.linalg.norm(row[:2]-origin)/1.7
            if u>=1:break
            row[3:7]=np.round(row[3:7]+offset*(1-u)**2,3).tolist()
            row[8]=1
    # Reassign only the obsolete spur endpoints; leave unrelated IDs stable.
    road_id=g.nodes.pop((171.9,186.92))[0]
    door_id=g.nodes.pop((170.9,185.42))[0]
    street=edges['road15:0']
    road=street['rows']
    # At N098 the two flights emerge separately onto the walkway. Protect
    # the outside lane from the triangle occupied by the skewed bottom step.
    for i,x in enumerate([175.11,175.10,175.05,174.91,175.14,175.25,175.31,175.12,174.93,174.69,174.45]):
        road[i][3]=x
        road[i][8]=1
    split=5
    mid=road_id
    g.nodes[tuple(road[split][:2])]=[mid,road[split][2]]
    g.edges.append(dict(street,id='road15:school',rows=road[split:],nodes=[mid,street['nodes'][1]]))
    street.update(rows=road[:split+1],nodes=[street['nodes'][0],mid])
    # Looking downhill. East/left and west/right edges are independent.
    # Upper levels use the side door as a datum. Lower nosings use the
    # oblique ends visible from N098, anchored to the road elevation.
    head=np.array([168.85,190.95])
    down=np.array([.77,-.638])
    side=np.array([.638,.77])
    rows=[section((168.55,192.70),(167.25,191.14),33.55,0,(167.9,191.92))]
    def lip(a,b,c,d,z,step):
        rows.append(section(head+down*c+side*d,head+down*a+side*b,z,step))
    for i in range(12):
        t=i/11
        lip(2.95*t,-.55-.17*t,2.95*t,.95+.30*t,33.55-(i+1)*(33.55-31.128)/12,1)
    # Broad side-door tread, a second run and two sloped landings.
    lip(3.75,-.76,3.65,1.27,30.91,1)
    for k in range(1,7):
        t=k/6
        lip(3.75+1.37*t,-.76-.07*t,3.65+1.30*t,1.27-.03*t,30.91-.22*k,1)
    lip(5.67,-.87,5.46,1.19,29.49,0)
    lip(5.69,-.87,5.48,1.19,29.28,1)
    lip(5.93,-.88,5.69,1.16,29.08,1)
    lip(6.18,-.90,5.91,1.14,28.88,1)
    # Do not use a common run for the two sides of the turn.
    for a,b,z,step in [
        ((174.91,185.97),(173.39,185.34),28.64,0),
        ((174.93,185.95),(173.41,185.32),28.47,1),
        ((175.01,185.75),(173.54,185.13),28.31,1),
        ((175.08,185.59),(173.68,184.92),28.14,1),
        ((175.13,185.36),(173.83,184.68),27.98,1),
        ((175.16,185.10),(174.03,184.43),27.816,1)]:
        rows.append(section(a,b,z,step))
    rows.append(section((175.64,185.79),(175.49,184.43),road[split][2],0,road[split][:2]))
    e=edges['LN114']
    door=door_id
    g.nodes[tuple(rows[12][:2])]=[door,31.128]
    e['nodes']=[edges['LN023']['nodes'][-1],door]
    replace(e,rows[:13],'N067 / roof_lane upper')
    lower=dict(e,id='LN114-lower',nodes=[door,mid])
    replace(lower,[rows[12][:7]+[0,1],*rows[13:]],'N098 / roof_lane landings')
    g.edges.append(lower)
    spur=edges['LN042']
    side_end=(170.62,188.67)
    spur['nodes']=[door,g.node(side_end,31.128)[0]]
    replace(spur,[section((171.12,188.12),(171.56,188.66),31.128,0,rows[12][:2]),
                  section((170.38,188.44),(170.86,188.90),31.128)],'roof_lane door')
    spur['kind']='골목'
    short=next(e for e in g.edges if e['source']=='snap:LN053' and e['nodes'][1]==street['nodes'][0])
    rows=[section((172.65,183.20),(172.65,182.10),29.435,0,(172.65,182.67))]
    for x,n,s,z in [(172.78,183.19,182.10,29.25),(173.07,183.17,182.09,29.07),
                    (173.48,183.14,182.06,28.88),(173.79,183.15,182.06,28.70),
                    (174.04,183.14,182.08,28.52),(174.30,183.13,182.10,28.33),
                    (174.56,183.14,182.11,28.15),(174.82,183.16,182.12,27.96),
                    (175.07,183.19,182.12,27.778)]:
        rows.append(section((x,n),(x+.04,s),z,1))
    rows.append(section((175.37,183.48),(175.37,182.31),27.778,0,(175.37,182.99)))
    replace(short,rows,'N098 side / roof_lane.exits')

def bend_rows(start):
    """N142, h000 and h315 down views. Near nosings converge toward the field.
    Beyond the cover the elevation prior is stronger than horizon rays.
    """
    rows=[start]
    for a,b,z in [
        ((146.35,154.98),(146.35,153.96),37.75),
        ((146.71,154.96),(146.73,153.98),37.59),
        ((147.06,154.94),(147.10,154.00),37.42),
        ((147.44,154.91),(147.51,154.02),37.24),
        ((147.87,154.92),(147.95,154.03),37.06),
        ((148.16,154.81),(148.23,153.88),36.89),
        ((148.76,154.71),(148.69,153.83),36.74),
        ((149.06,154.70),(149.23,153.89),36.60),
        ((149.32,154.70),(149.48,153.85),36.46),
        ((149.52,154.68),(149.72,153.84),36.32),
        ((149.73,154.69),(150.01,153.84),36.17),
        ((149.96,154.68),(150.28,153.82),36.03),
        ((150.25,154.74),(150.56,153.77),35.90)]:
        rows.append(section(a,b,z,1))
    # The outside rail wraps around a flat foot. Sweep the two boundaries
    # independently to the diagonal shared with the northbound descent.
    rows.append(section((150.32,154.76),(151.20,153.68),35.90,0,(150.73,154.29)))
    rows.append(section((150.35,154.79),(151.48,153.71),35.90,0,(150.91,154.32)))
    rows.append(section((150.37,154.81),(151.69,153.82),35.90,0,(151.04,154.36)))
    rows.append(section((150.39,154.835),(151.83,154.0),35.90,0,(151.14,154.4)))
    return rows

def port(g):
    """N276, N281. The sharp turn occurs at the foot, below the broad third tread."""
    edges={e['id']:e for e in g.edges}
    e=edges['LN011:1']
    rows=[]
    # The existing upper profile has one six-step run between two ramps.
    # Elevation constraints from the main walk grid and world_v11.
    for r in e['rows']:
        y=r[1]
        if y<87:break
        z=np.interp(y,[87,94.6,96.4,97.08,97.54,97.99,98.45,98.93,99.43,100,103.574],
                      [33.82,35.3,35.67,35.68,35.84,36.00,36.16,36.32,36.48,36.64,37.375])
        rows.append([*r[:2],round(z,3),*r[3:7],int(97.07<y<99.99),r[8]])
    rows.append(section((65.46,86.18),(64.17,86.18),33.688))
    # N276 h135 starts at the third exposed lip. The two thin
    # sills against the apron show up in h090 and in N281 h180.
    # Elevation of top, visible face at centre, west-to-east trace.
    # Above the bend depth is ill-conditioned near the horizon.
    flight=[
        (33.688,0.085,[(64.171, 85.963), (64.493, 86.017), (64.788, 85.919), (65.056, 85.772)]),
        (33.451,0.083,[(64.199, 85.419), (64.387, 85.429), (64.62, 85.358), (64.969, 85.266)]),
        (33.312,0.087,[(64.182, 85.115), (64.391, 85.171), (64.549, 85.203), (64.792, 85.118), (64.929, 85.076)]),
        (33.102,0.083,[(64.139, 84.692), (64.448, 84.71), (64.671, 84.687), (65.019, 84.657)]),
        (32.933,0.125,[(64.275, 84.365), (64.422, 84.337), (64.678, 84.355), (65.166, 84.366)]),
        (32.748,0.079,[(64.355, 84.143), (64.545, 84.187), (64.741, 84.219), (64.96, 84.161), (65.288, 84.169)]),
        (32.622,0.063,[(64.374, 83.953), (64.512, 83.886), (64.7, 83.877), (64.904, 83.884), (65.332, 83.938)]),
        (32.505,0.081,[(64.375, 83.763), (64.553, 83.728), (64.702, 83.684), (64.886, 83.659), (65.37, 83.712)]),
        (32.370,0.107,[(64.365, 83.573), (64.489, 83.518), (64.703, 83.517), (64.896, 83.488), (65.285, 83.397)]),
        (32.199,0.096,[(64.404, 83.342), (64.55, 83.283), (64.639, 83.188), (64.861, 83.095), (65.193, 83.022)]),
        (32.017,0.078,[(64.356, 83.048), (64.467, 82.99), (64.629, 82.859), (64.816, 82.774), (65.139, 82.593), (65.28, 82.518)]),
        (31.840,.107,[(64.138,82.624),(64.367,82.488),(64.543,82.425),(64.722,82.332),(65.160,82.178),(65.419,82.093)]),
        (31.670,.109,[(64.038,82.299),(64.108,82.268),(64.268,82.143),(64.495,81.962),(64.695,81.822),(65.009,81.636)]),
        (31.553,.092,[(63.706,81.979),(63.855,81.848),(64.018,81.745),(64.117,81.673),(64.490,81.382),(64.794,81.235)]),
        (31.460,.086,[(63.428,81.976),(63.697,81.839),(63.854,81.725),(63.991,81.615),(64.49,81.195),(64.695,81.095)])]
    for top,rise,trace in flight:
        rows.append(section(trace[-1],trace[0],round(top-rise,3),1))
    e['port_faces']=[(rise,trace[-2:0:-1]) for _,rise,trace in flight]
    foot=(64.178,81.315)
    rows.append(section((64.716,80.858),(63.640,81.772),31.422,0,foot))
    g.nodes[foot]=g.nodes.pop((66.15,82.17))
    replace(e,rows,'N276 h090 and h135 / N281 h180 / upper ramp world_v11')
    link=next(s for s in g.edges if s['nodes'][0]==e['nodes'][1] and s['id'].startswith('join'))
    replace(link,[rows[-1],section((65.87,80.62),(64.65,80.03),31.422,0,(65.259,80.324))],
            'N276 foot')
    link['kind']='골목'
    # The approach at N281 is a sloping lane; the step belongs on LN011.
    approach=edges['road32:0']
    for r,z in zip(approach['rows'],[31.177,31.26,31.34,31.422]):
        r[2],r[7]=z,0
    replace(approach,approach['rows'],'N281 continuous approach')
    # Use the same cross-section in opposite order where the two streets
    # meet. The north side turns sharply while the south kerb stays straight.
    seam=approach['rows'][0]
    seam[3:7]=[65.68,79.63,66.49,80.70]
    seam[8]=1
    entry=edges['road33']['rows']
    entry[0][3:9]=[66.49,80.70,65.68,79.63,0,1]
    for r,width in zip(entry[1:6],[.62,.65,.74,.89,.99]):
        r[3:7]=[*np.round(np.array(r[:2])+width*np.array([.755,.656]),3),
                *np.round(np.array(r[:2])-width*np.array([.755,.656]),3)]
        r[8]=1
    for r,width in zip(approach['rows'][1:],[.46,.49,.53]):
        r[3:5]=[round(r[0]-.435*width,3),round(r[1]-.9*width,3)]
    for row,x,y in zip(approach['rows'][1:],(66.32,66.00,65.74),(81.01,81.19,81.31)):
        row[5:7]=[x,y]
        row[8]=1
    other=edges['road32:1']['rows']
    other[0]=approach['rows'][-1][:]
    for r,width in zip(other[1:6],[.55,.57,.63,.72,.87]):
        r[3:5]=[round(r[0]-.435*width,3),round(r[1]-.9*width,3)]
        r[8]=1
    for e in [edges['road33'],approach,edges['road32:1']]:
        e['estimated']=True
    for row,x,y in zip(other[1:4],(65.29,64.85,64.41),(81.46,81.68,81.91)):
        row[5:7]=[x,y]
        row[8]=1

def roof_turn(g):
    """The adjoining landing lies below the field junction, not above it."""
    edges={e['id']:e for e in g.edges}
    e=edges['LN074']
    rows=[e['rows'][0]]
    for y,x1,x2,z,step in [
        (155.12,143.97,145.22,37.76,0),(156.24,143.91,145.22,37.72,0),
        (157.19,143.35,145.22,37.42,0),(157.84,143.33,145.22,37.13,0),
        (158.22,143.33,145.22,37.24,1),(158.56,143.33,145.22,37.36,1),
        (158.90,143.33,145.22,37.48,1),(159.26,143.33,145.22,37.60,1),
        (159.65,143.33,145.22,37.72,1)]:
        rows.append(section((x1,y),(x2,y),z,step))
    rows.append(section((143.33,160),(145.22,160),37.72,0,(144.24,160)))
    replace(e,rows,'roof_lane.APRON / FLIGHT + walk grid')
    continuation=edges['LN074-outer']
    out=[rows[-1]]
    for i,y in enumerate([160.17,160.58,161.03,161.47,161.90,162.32,162.74,163.17]):
        out.append(section((143.33,y),(145.22,y),37.31+(i+3)*.178,1))
    out.append(section((143.33,163.59),(145.22,163.59),39.09))
    out.extend(r for r in continuation['rows'] if r[1]>164)
    replace(continuation,out,'roof_lane.RAIL + lane_net / DEM1')

def ridge(g):
    edges={e['id']:e for e in g.edges}
    # N114: six short steps beside a continuous paved strip, then a long
    # tread at the lamp. The inside edge takes a shorter route around it.
    west=edges['LN138']
    rows=[west['rows'][0]]
    for south,north,z in [
        ((96.86,168.84),(96.84,170.56),64.06),
        ((96.66,168.87),(96.53,170.57),64.21),
        ((96.34,168.89),(96.32,170.58),64.36),
        ((96.09,168.91),(96.07,170.59),64.51),
        ((95.86,168.93),(95.81,170.68),64.67),
        ((95.48,168.98),(95.52,170.75),64.83),
        ((94.55,169.14),(94.65,170.89),65.105),
        ((93.62,169.33),(94.13,171.20),65.39),
        ((92.64,169.54),(93.30,171.47),65.45)]:
        rows.append(section(south,north,z,1))
    rows[0]=section((97.81,168.44),(97.99,170.40),63.918,0,(97.9,169.42))
    rows.extend(west['rows'][10:])
    replace(west,rows,'N114 h135/h180 + lane_net / DEM1, drain and rises estimated')
    # Project the rail and the step/ramp seam separately. Include
    # the approach row so the two surfaces share every seam vertex.
    west['paved_strip']={'first':1,'last':9,'side':'right','riser':.16,
                         'fractions':[.46,.46,.45,.42,.44,.45,.37,.46,.45,.41]}
    # N112 looks up the other arm of the fork. Looking downhill the smooth
    # strip is on the left; it ends at the landing above the bottom five.
    east=edges['LN087:0']
    rows=east['rows']
    widths=[(0,1.94),(2.5,1.91),(4.9,1.71),(6.2,1.83),(7.8,1.87),
            (8.9,1.99),(9.9,2.01),(11.6,2.25),(13.0,2.43),(17.0,3.56)]
    for r in rows:
        d=r[0]-97.9
        if d>17:break
        w=np.interp(d,*zip(*widths))
        n=np.subtract(r[3:5],r[5:7])
        n*=w/np.linalg.norm(n)
        center=np.array(r[:2])
        r[3:7]=[*np.round(center+.5*n,3),*np.round(center-.5*n,3)]
        r[8]=1
    # Spread the two groups apart at the intermediate landing.
    for i,x in enumerate([103.04,103.34,103.66,103.99,104.33,104.69,105.06,
                          105.44,106.25,106.58,106.90,107.20,107.51,107.82],13):
        r=rows[i]
        delta=x-r[0]
        for k in [0,3,5]:
            r[k]=round(r[k]+delta,3)
            r[k+1]=round(r[k+1]+delta*.293,3)
    # The camera stands on uninterrupted pavement below the five treads.
    # Keep the next descent east of the landing and retain its lower junction.
    rows[26:31]=[section((109.1,174.71),(109.7,172.53),60.26,0,(109.4,173.62))]
    for i,r in enumerate(rows[27:]):
        r[2]=round(r[2]+.56*max(0,1-i/11),3)
    rows[26][2]=round(rows[27][2]+.16,3)
    east['paved_strip']={'first':13,'last':20,'side':'left','fraction':.35}
    replace(east,rows,'N112 h135/h180 + world_v11 / DEM1')

# LN094 uphill. Top elevation, exposed face, left to right survey points.
# See photo_steps.csv. The toe and the next stone need not be level.
RAIL_SECTIONS = [
    # N256: the broken sill and seven fronts, including the sill.
    (6.164, 0.08, [(210.007, 85.608), (210.168, 85.647), (210.396, 85.704), (210.5, 85.724), (210.599, 85.735), (210.725, 85.778), (210.921, 85.847), (211.106, 85.864)]),
    (6.31, 0.143, [(210.016, 85.928), (210.182, 85.97), (210.272, 86.015), (210.392, 86.031), (210.539, 86.059), (210.554, 86.111), (210.678, 86.128), (210.771, 86.133), (210.926, 86.165)]),
    (6.438, 0.108, [(209.961, 86.22), (210.172, 86.269), (210.299, 86.298), (210.452, 86.353), (210.61, 86.42), (210.715, 86.418), (210.873, 86.452)]),
    (6.555, 0.097, [(209.953, 86.473), (210.05, 86.562), (210.177, 86.624), (210.364, 86.642), (210.552, 86.673), (210.657, 86.706), (210.788, 86.739)]),
    (6.68, 0.104, [(209.867, 86.875), (210.08, 86.899), (210.276, 86.938), (210.3, 86.998), (210.474, 86.995), (210.604, 86.976), (210.676, 87.006)]),
    (6.818, 0.135, [(209.783, 87.252), (209.96, 87.229), (210.179, 87.263), (210.391, 87.34), (210.52, 87.38), (210.594, 87.4)]),
    (6.97, 0.152, [(209.458, 87.575), (209.574, 87.681), (209.777, 87.706), (210.021, 87.759), (210.273, 87.814), (210.454, 87.873)]),
    # Inclined paving up to the first patch seen at N245.
    (7.11, 0, [(209.27, 88.25), (210.27, 88.51)]),
    (7.456, 0, [(208.864, 89.582), (210.104, 89.876)]),
    (7.857, 0, [(208.381, 90.985), (209.669, 91.287)]),
    (8.12, 0, [(208.071, 92.03), (209.343, 92.117)]),
    (8.28, 0.137, [(208.049, 92.32), (208.277, 92.283), (208.489, 92.273), (208.589, 92.274), (208.721, 92.302), (208.843, 92.277), (208.996, 92.332), (209.16, 92.348)]),
    (8.498, 0, [(207.876, 93.414), (208.93, 93.637)]),
    (8.57, 0, [(207.812, 94.101), (208.744, 94.456)]),
    # N245/257: near the horizon only fit the ends of each chord.
    (8.755, 0.164, [(207.771, 94.303), (208.71, 94.66)]),
    (9.175, 0, [(207.274, 95.652), (208.323, 95.915)]),
    (9.34, 0.093, [(207.184, 95.871), (208.247, 96.111)]),
    (9.542, 0, [(206.977, 96.745), (207.987, 96.826)]),
    (9.64, 0.062, [(206.906, 96.988), (207.89, 97.0)]),
    # Doorway and bicycle, N244.
    (9.874, 0, [(206.702, 97.733), (207.625, 97.924)]),
    (10.039, 0, [(206.599, 98.391), (207.474, 98.588)]),
    (10.16, 0.066, [(206.633, 98.574), (206.752, 98.605), (206.807, 98.615), (206.907, 98.643), (206.999, 98.672), (207.128, 98.694), (207.31, 98.736), (207.449, 98.767)]),
    (10.533, 0, [(206.388, 99.5), (207.22, 99.85)]),
    (10.73, 0.11, [(206.322, 99.73), (206.496, 99.786), (206.627, 99.825), (206.66, 99.889), (206.828, 99.907), (206.992, 99.972), (207.051, 100.067), (207.145, 100.09)]),
    # N246 and N224 share the last three fronts.
    (10.997, 0, [(206.018, 100.86), (206.924, 101.03)]),
    (11.274, 0.122, [(205.905, 101.429), (206.021, 101.438), (206.198, 101.474), (206.381, 101.535), (206.564, 101.622), (206.715, 101.659)]),
    (11.38, 0.055, [(205.778, 101.693), (205.903, 101.765), (206.097, 101.811), (206.321, 101.828), (206.539, 101.877), (206.674, 101.854)]),
    (11.48, 0.077, [(205.667, 101.99), (205.777, 102.015), (205.858, 102.012), (205.882, 101.989), (206.072, 102.046), (206.343, 102.115), (206.376, 102.153), (206.567, 102.208)]),
    # Long patch ending at the upper junction. No extra step.
    (11.57, 0, [(205.482, 102.3), (206.542, 102.585)]),
    (11.76, 0, [(205.204, 103.16), (206.272, 103.482)]),
    (11.82, 0, [(205.107, 103.473), (206.159, 103.771)]),
    (11.95, 0, [(204.996, 103.944), (205.984, 104.256)]),
]


def rail_profile():
    # The initial guide is replaced by the GSI junction at the foot.
    return [section((209.67,85.32),(211.09,85.68),6.08)]+[
        section(pts[0],pts[-1],z,int(face>0)) for z,face,pts in RAIL_SECTIONS]


def tin_lane(g):
    edges={e['id']:e for e in g.edges}
    # N185 faces the stair from the pole. From the third tread on, the
    # two edges settle to about a metre apart under the bushes.
    e=edges['LN047']
    rows=[section((83.09,126.42),(84.71,126.42),47.211)]
    for a,b,z in [
        ((83.15,126.84),(84.62,126.89),47.374),
        ((83.30,127.31),(84.39,127.35),47.540),
        ((83.38,127.69),(84.32,127.75),47.709),
        ((83.41,128.12),(84.25,128.19),47.889),
        ((83.36,128.48),(84.215,128.61),48.067),
        ((83.19,129.35),(84.055,129.50),48.259),
        ((83.035,130.11),(83.875,130.22),48.451),
        ((82.993,130.59),(83.827,130.68),48.641),
        ((82.97,131.02),(83.828,131.03),48.824),
        ((82.96,131.42),(83.877,131.42),49.005),
        ((82.94,131.83),(83.978,131.79),49.182),
        ((82.91,132.26),(84.094,132.16),49.355),
        ((82.84,132.68),(84.182,132.62),49.531)]:
        rows.append(section(a,b,z,1))
    # N185 h000 and h315: the right stone edge recedes under the
    # foliage before the left bank straightens. Resume the paired
    # 2221 margins above the hidden transition.
    rows.extend(e['rows'][14:])
    replace(e,rows,'N185 h000/315 + world_v11 / DEM1, hidden upper widths estimated')
    e=edges['LN013']
    rows=e['rows']
    # Long inclined pads precede the turn at the post (N191, N185 reverse).
    for r,z,lip in zip(rows[1:10],[44.89,45.02,45.11,45.24,45.43,45.55,45.72,45.87,46.06],
                       [0,1,0,0,1,0,1,0,1]):
        r[2],r[7]=z,lip
        v=np.subtract(r[3:5],r[5:7])
        v*=np.interp(r[0],[78.7,79.8,80.9],[.81,.72,.64])/np.linalg.norm(v)
        r[3:7]=[*np.round(r[:2]+v,3),*np.round(r[:2]-v,3)]
        r[8]=1
    replace(e,rows,'N191 h315 + summit.FORK_TREAD')
    # One north-south section through the fork, instead of overlapping
    # triangular flaps where the downhill and uphill lane widths diverge.
    seam=section((77.9,122.99),(77.9,121.52),44.686,0,(77.9,122.17))
    rows[0]=seam
    rows.insert(1,section((78.43,123.12),(78.57,121.52),44.686))
    west=edges['LN012']
    west['rows'][0]=section((77.9,121.52),(77.9,122.99),44.686,0,(77.9,122.17))
    west['rows'][1]=section((77.28,121.52),(77.70,123.19),44.686,0,(77.494,122.354))
    approach=edges['LN011:0']
    approach['rows'][:4]=[
        section((78.48,122.13),(77.34,122.21),44.686,0,(77.9,122.17)),
        section((78.57,121.52),(77.28,121.52),44.686),
        section((78.67,121.35),(77.54,121.21),44.53,0,(78.122,121.265)),
        section((78.65,120.60),(77.49,120.83),44.41,0,(77.996,120.726)),
        section((78.59,119.99),(77.42,120.32),44.237,0,(77.83,120.194))]
    replace(approach,approach['rows'],'N191 mouth + lane_net')
    west['estimated']=True
    cross=edges['LN092-outer']
    for r in cross['rows'][-4:]:
        r[5:7]=[round(r[0]+.16,3),round(r[1]+.43,3)]
        r[8]=1
    cross['estimated']=True

def pass_fork(g):
    edges={e['id']:e for e in g.edges}
    e=edges['LN126']
    rows=e['rows']
    # N017: stone toe and sheet fence converge before the crest.
    rows[1:5]=[section((x,n),(x,s),z) for x,n,s,z in [
        (241.4,260.19,258.60,33.22),(244.5,260.47,259.13,33.35),
        (246.6,260.84,259.60,33.96),(248.1,261.13,259.92,34.40),
        (250.,261.54,260.33,34.95),(253.,262.14,260.82,35.87),
        (256.,262.91,261.27,36.75)]]
    # N012: the paved arm curls left below the stair, leaving a shared apron.
    rows[-4:-1]=[section(a,b,z) for a,b,z in [
        ((279.61,268.52),(281.53,267.12),36.66),
        ((281.34,269.42),(282.17,267.77),36.55),
        ((282.65,269.36),(282.57,267.81),36.46),
        ((283.41,269.24),(283.34,267.89),36.39)]]
    replace(e,rows,'N017 h225 / N012 h180 + shrine_fork.WAY')
    e=edges['LN041']
    rows=e['rows']
    # Below the final paired 2221 cuts the paved stairs narrow by
    # the wall. The two shoulders turn at different stations. Avoid
    # losing 77 cm of width on one tread at the change of source.
    for r,t,(x,y,u,v) in zip(rows[-14:-9],[.45,.46,.473,.487,.497],[
        (283.715,274.795,281.862,273.897),
        (283.736,274.375,282.135,273.666),
        (283.721,273.911,282.387,273.402),
        (283.706,273.404,282.614,273.093),
        (283.733,272.912,282.801,272.722)],strict=True):
        r[:]=section((x,y),(u,v),r[2],r[7],center=[u+t*(x-u),v+t*(y-v)])
    for r,w,skew in zip(rows[-9:],[.84,.80,.79,.76,.74,.71,.72,.76,.88],
                        [.14,.12,.16,.11,.08,.12,.15,.18,.20],strict=True):
        x,y=r[:2]
        r[3:7]=[round(x+w/2,3),round(y+skew/2,3),round(x-w/2,3),round(y-skew/2,3)]
        r[8]=1
    # The first short treads begin beside the fork, not past the pole.
    for r,x,y in zip(rows[-5:-1],[283.61,283.76,283.90,284.04],[270.24,269.78,269.35,268.92]):
        delta=np.array([x,y])-r[:2]
        r[:7]=np.round(r[:7]+np.r_[delta,0,delta,delta],3).tolist()
    replace(e,rows,'N012 h180 + lane_net / DEM1')

def rail_descent(g):
    # N206 down to the black cover at N225 and the doorway at N224.
    # Left and right are ordered for downhill travel. Keep both end levels.
    e=next(e for e in g.edges if e['id']=='road45:1')
    rows=[e['rows'][0]]
    for a,b,z,lip in [
        ((203.99,111.90),(202.92,111.50),14.73,0),
        ((204.14,111.51),(203.07,111.15),14.58,0),
        ((204.32,110.74),(203.26,110.50),14.33,0),
        ((204.38,110.47),(203.34,110.23),14.24,0),
        ((204.43,110.23),(203.40,110.03),14.09,0),
        ((204.46,110.12),(203.43,109.99),14.04,0),
        ((204.55,109.83),(203.48,109.59),13.97,0),
        ((204.69,109.11),(203.61,108.83),13.604,0),
        ((204.72,108.9),(203.65,108.6),13.493,0),
        # N225 h000: two corners of the repair and the foot of the wall.
        # The blue cover and the seam at the gate are not full-width lips.
        ((204.76,108.2),(203.68,107.87),13.116,0),
        ((204.87,107.46),(203.89,107.13),12.725,0),
        ((205.01,107.07),(204.06,106.65),12.536,0),
        ((205.04,106.86),(204.16,106.41),12.466,0),
        ((205.30,106.07),(204.34,105.78),12.289,0),
        ((205.46,105.68),(204.63,105.23),12.175,0),
        ((205.53,105.48),(204.63,105.04),12.126,0),
        ((205.72,104.91),(204.79,104.55),12.045,0)]:
        rows.append(section(a,b,z,lip))
    rows.append(e['rows'][-1])
    replace(e,rows,'N204/206/224/225 + GSI / DEM1')

def shrine_return(g):
    from arcade_end import junction,reverse
    edges={e['id']:e for e in g.edges}
    e=edges['LN004']
    old=e['rows']
    # N022: two separate Y junctions. 2711 turns back west of the bank.
    # Sections follow opposing 2221 margins. The visible pavement at the
    # red cover continues downhill before the first inferred stair.
    low=[[300.05,260.27],[298.15,259.99],[297.01,260.02],
         [296.93,261.37],[297.84,261.78],[299.02,261.10]]
    arm=junction(g,[298.26,261.32,28.49],low,
                 'N022 lower / GSI 2221+2711 and DEM1 / hidden steps estimated')
    def profile(samples):
        return [section((x,y),(u,v),z,step) for x,y,u,v,z,step in samples]
    rows=[section(*low[:2],28.27)]+profile([
        (300.11,259.89,298.29,259.65,28.115,0),
        (300.15,259.58,298.42,259.36,27.983,0),
        (300.19,259.32,298.55,259.10,27.87,0),
        (300.23,259.06,298.67,258.83,27.754,0),
        (300.30,258.81,298.76,258.57,27.64,0),
        (300.39,258.53,298.85,258.30,27.47,1),
        (300.50,258.25,298.95,258.02,27.31,1),
        (300.63,257.96,299.06,257.74,27.14,1),
        (300.75,257.69,299.16,257.49,26.96,1),
        (300.86,257.43,299.26,257.25,26.78,1),
        (300.99,257.15,299.37,256.98,26.61,1),
        (301.15,256.84,299.53,256.62,26.43,1)])
    rows.extend(r for r in old if 250.2<r[1]<256.73)
    # N036: the parcel includes the corner of the stone bank. At the
    # mirror the lower exposed tread spans about 1.05 m, flaring uphill.
    # Travel south, so the left lip is east. Preserve both landing heights.
    foot=np.array(old[-1][:2])
    up=np.array([-.42,.9075])
    side=np.array([.9075,.42])
    for d,z,left,right,skew,lip in [
        (3.62,25.93,.69,.63,.02,0),(3.39,25.70,.64,.60,.03,1),
        (3.16,25.46,.61,.60,.05,1),(2.93,25.22,.59,.58,.06,1),
        (2.70,24.98,.57,.56,.05,1),(2.46,24.74,.55,.56,.04,1),
        (2.05,24.74,.56,.55,.01,0),(1.87,24.50,.57,.54,-.01,1),
        (1.60,24.26,.58,.53,-.025,1),(1.33,24.02,.56,.53,-.04,1),
        (1.06,23.78,.54,.54,-.04,1),(.79,23.54,.53,.54,-.045,1),
        (.51,23.30,.52,.55,-.06,1),(.23,23.06,.51,.55,-.08,1),
        (0,23.06,.53,.56,-.09,0)]:
        point=foot+d*up
        rows.append(section(point+side*left+up*skew,point-side*right-up*skew,z,lip,point))
    arm(e,0,rows[1:],e['nodes'][1])
    e['steps']=sum(r[7] for r in rows)
    # Begin the descent at the red cover, preserving both uphill lips.
    e['rows'][1]=rows[0]
    e.pop('junction')
    e.update(paving=[[*pt,rows[0][2] if i<2 else 28.49] for i,pt in enumerate(low)],
             paving_center=e['rows'][0][:3],paving_sides=[1,3,5])
    e['source']+=' / N022 red cover, approach grade estimated'
    high=[[292.79,264.46],[292.76,266.09],[293.79,266.64],
          [295.46,266.14],[294.32,263.97],[292.63,264.10]]
    top=junction(g,[294.03,265.33,32.55],high,
                 'N022 upper / GSI 2221 + DEM1 / north branch and stairs estimated')
    north=edges['LN016']
    rows=profile([
        (294.02,266.94,295.62,266.50,32.71,1),
        (294.23,267.23,295.75,266.85,32.87,1),
        (294.40,267.52,295.88,267.17,33.04,1),
        (294.55,267.82,296.02,267.50,33.20,1),
        (294.63,268.13,296.14,267.86,33.36,1),
        (294.68,268.43,296.26,268.23,33.52,1),
        (294.58,268.69,296.39,268.61,33.684,1),
        (294.25,268.92,296.55,268.92,33.684,0)])
    top(north,2,rows,north['nodes'][0])
    north['steps']=7
    west=edges['LN028']
    rows=[section(*high[:2],32.55)]+profile([
        (292.42,264.36,292.45,266.11,32.72,1),
        (292.13,264.31,292.15,266.12,32.88,1),
        (291.84,264.28,291.86,266.13,33.05,1),
        (291.51,264.25,291.56,266.14,33.22,1),
        (291.16,264.20,291.25,266.15,33.39,1),
        (290.80,264.16,290.98,266.15,33.56,1),
        (290.42,264.10,290.69,266.14,33.73,1),
        (290.01,264.06,290.39,266.13,33.91,1)])
    rows.extend(shrine_lower_fan())
    landing=g.node(rows[-1][:2],36.39)[0]
    top(west,0,rows[1:],landing)
    west['steps']=sum(r[7] for r in rows)
    west['source']+=' / N012 h270 h315 stair between rail and wall estimated'

    # Finish N012 after both stair profiles have been built.
    north,ramp=edges['LN041'],edges['LN126']
    # N012 h135/h180 downward views: paving continues under the
    # camera to the white rail. Keep the guide and stair noses fixed.
    for r in ramp['rows'][:-1]:
        if 279.7<r[0]<283.54:
            r[6]=round(float(np.interp(r[0],[279.7,280.57,281.76,282.61,283.375],
                                              [265.76,266.41,266.97,267.08,267.02])),3)
    ramp['rows'][-1]=reverse(west['rows'][-1])
    for e in (west,ramp):e['source']+=' / N012 white rail 2221 shoulder estimated'
    ramp['nodes'][1]=north['nodes'][1]=west['nodes'][1]
    north['rows'][-5:]=[
        section((284.01,270.64),(283.26,270.52),36.847,1),
        section((284.13,270.19),(283.39,270.04),36.693,1),
        section((284.27,269.73),(283.50,269.59),36.541,1),
        section(west['rows'][-2][5:7],west['rows'][-1][5:7],36.39,1),
        section((283.91,268.51),(283.24,268.51),36.39)]
    north['shared_end']=True

    # The white rail wraps around the low side. Rests at the tight
    # turn are flat across both edges, including the inner shoulder.
    turn=dict(id='N022:return',layer=0,kind='계단',shared_end=True,end_mouth=4)
    g.edges.append(turn)
    rows=profile([
        (296.37,260.00,296.33,261.47,28.75,0),
        (295.66,259.96,295.72,261.38,28.99,0),
        (294.89,259.92,294.99,261.15,29.24,0),
        (294.21,259.89,294.31,260.98,29.45,0),
        (293.57,259.86,293.66,260.91,29.62,0),
        (293.02,259.83,293.10,260.87,29.78,0),
        (292.48,259.81,292.55,260.83,29.91,0),
        (291.95,259.78,292.02,260.80,30.04,0),
        (291.56,259.76,291.69,260.78,30.20,1),
        (291.14,259.74,291.39,260.76,30.36,1),
        (290.69,259.72,291.17,260.79,30.52,1),
        (290.26,259.64,291.04,260.82,30.52,0),
        (289.64,260.01,290.99,260.87,30.52,0),
        (289.76,260.62,291.03,260.92,30.52,0),
        (290.12,260.93,291.15,260.95,30.52,0),
        # Follow each 2221 margin independently. The west side passes
        # the white rail before the steps start; the far side opens out
        # only after the left bend at (292.08,262.61).
        (290.50,261.25,291.33,261.01,30.52,0),
        (290.71,261.43,291.52,261.12,30.67,1),
        (290.91,261.61,291.70,261.25,30.83,1),
        (291.12,261.79,291.88,261.40,31.00,1),
        (291.33,261.97,292.04,261.55,31.16,1),
        (291.54,262.15,292.21,261.72,31.33,1),
        (291.74,262.32,292.39,261.91,31.51,1),
        (291.92,262.47,292.58,262.10,31.68,1),
        (292.08,262.61,292.78,262.31,31.86,1),
        (292.18,262.88,293.01,262.54,32.03,1),
        (292.29,263.17,293.26,262.79,32.21,1),
        (292.40,263.47,293.54,263.08,32.38,1),
        (292.53,263.81,293.85,263.40,32.55,1),
        (292.58,263.95,294.29,263.74,32.55,0)])
    rows.extend([section(high[5],high[4],32.55),
                 section([293.71,265.33],[294.35,265.33],32.55)])
    arm(turn,2,rows,west['nodes'][0])
    turn['steps']=sum(r[7] for r in rows)
    east=edges['LN106']
    bottom=section((301.56,268.89),(302.82,267.34),30.32)
    n=g.node(bottom[:2],bottom[2])[0]
    # N022 225/-25: two short edges before the corner of the wall.
    # Their far ends are occluded. Carry the remaining climb on paving.
    flight=dict(id='LN106:rise',layer=0,kind='계단',steps=2)
    g.edges.append(flight)
    rows=profile([
        (298.04,262.01,299.18,261.34,28.62,1),
        (298.24,262.39,299.37,261.73,28.78,1),
        (298.47,262.80,299.60,262.16,28.84,0),
        (298.76,263.23,299.96,262.55,28.92,0),
        (299.14,263.84,300.33,263.02,29.05,0),
        (299.59,264.48,300.79,263.70,29.24,0),
        (300.03,265.13,301.20,264.35,29.43,0),
        (300.46,265.80,301.60,265.02,29.60,0),
        (300.84,266.47,301.97,265.69,29.74,0),
        (301.12,267.19,302.29,266.36,29.91,0),
        (301.34,267.98,302.54,266.94,30.12,0)])
    arm(flight,4,rows+[bottom],n)
    flight["source"]+=" / N022 180+225 wall toe, two lips and paved climb estimated"
    east['nodes'][1]=n
    # Three low lips on the upper path. GSI includes the landings at
    # the fork. Taper the walking width separately on its two sides.
    trail=[east['rows'][0]]
    for a,b,c,d,h,step in [
        (308.29,277.72,305.36,278.38,31.86,1),
        (307.94,277.32,305.53,277.88,31.70,0),
        (307.67,276.92,305.57,277.43,31.53,1),
        (307.50,276.36,305.48,276.91,31.39,0),
        (307.32,275.73,305.33,276.38,31.22,1),
        (307.13,275.05,305.13,275.85,31.09,0),
        (306.89,274.34,304.85,275.29,30.96,0),
        (306.56,273.62,304.51,274.74,30.82,0),
        (306.18,272.92,304.19,274.15,30.73,0),
        (305.82,272.27,303.92,273.51,30.65,0),
        (305.45,271.59,303.64,272.83,30.59,0),
        (305.10,270.95,303.35,272.15,30.53,0),
        (304.75,270.32,303.04,271.50,30.47,0),
        (304.36,269.68,302.74,270.93,30.42,0),
        (303.94,269.01,302.39,270.29,30.37,0),
        (303.47,268.31,302.00,269.56,30.33,0)]:
        trail.append(section((a,b),(c,d),h,step))
    replace(east,trail+[reverse(bottom)],'LN106 lane_net / DEM1 + four_steps east')


def temple(g):
    """Two separate flights. Coordinates run west to east across the climb."""
    edges={e['id']:e for e in g.edges}
    lower=edges['osm_307662526.0']
    upper=edges['osm_307662550.0']
    # F126/F123: paving to the first continuous flight. No separate four
    # steps at the entrance. West boundary converges near the upper terrace.
    def lower_row(y,z,width,step=0):
        x=np.interp(y,[241.69,246,252.8,257.1,264.6],[461.07,459.57,457.31,456.32,454.47])
        dx=width*.478
        dy=width*.146
        return section((x-dx,y-dy),(x+dx,y+dy),z,step)
    rows=[lower_row(*p) for p in [(241.69,14.326,4.9),(243,14.37,5.29),
            (244.45,14.52,5.65),(245.46,14.835,5.92),(245.76,14.916,5.94)]]
    # F046 north, x=208: the first riser starts around y=361. The
    # shaded lower flight is visible, the bright upper part is inferred.
    for i in range(1,26):
        y,z,w=[np.interp(i,[0,1,7,15,22,25],v) for v in [
                [245.76,246.06,247.85,250.03,251.93,252.8],
                [14.916,15.078,16.053,17.43,18.635,19.16],
                [5.94,5.94,5.82,5.66,5.53,5.5]]]
        rows.append(lower_row(y,z,w,1))
    rows.extend(lower_row(*p) for p in [(253.3,19.17,5.62),(255.,19.33,5.96),
            (257.1,19.43,6.12),(260.7,19.58,6.36),(264.6,19.64,6.26)])
    rows.extend([section((450.55,265.61),(456.3,267.41),19.68),
                 # GSI 2221: the side passage opens before the stair foot.
                 section((449.93,267.54),(455.768,269.427),19.765),
                 section((449.31,269.45),(455.132,271.262),19.915),
                 section((448.83,270.92),(454.65,272.75),20.108,center=(452,271.89))])
    # F119 west: the toe abuts the drain, beyond the former straight
    # margin. Cut GSI 2221 on each existing nosing, preserving its height.
    # Bridge the short jog on the east at the landing, not on a step.
    def cut(row,start,end):
        a,b=np.asarray(row[3:7]).reshape(2,2)
        t,u=np.linalg.solve(np.column_stack((b-a,np.subtract(start,end))),start-a)
        assert 0<=u<=1
        return a+t*(b-a)

    west_bank=[(461.232,229.221),(452.981,252.459),(451.951,256.745),(450.884,264.590)]
    east_bank=[(466.611,233.818),(459.995,253.881),(460.237,254.374),(455.768,269.427)]
    for k in range(1,35):
        r=rows[k]
        j=0 if k<=30 else 1 if k<=32 else 2
        west=cut(r,west_bank[j],west_bank[j+1])
        east=(cut(r,*east_bank[:2]) if k<30 else
              np.array([459.979,254.151]) if k==30 else cut(r,*east_bank[2:]))
        blend=min(1.,k/3.)
        left=r[3:5]+blend*(west-r[3:5])
        right=r[5:7]+blend*(east-r[5:7])
        rows[k]=section(left,right,r[2],r[7])
    g.mark_paired_margins(rows[3:35])
    replace(lower,rows,'F115/119/123/126 + GSI 2221 / DEM1, estimated')
    lower['paved_strip']=dict(first=5,last=29,side='both',fraction=.10)
    # F086/095/103: continuous sloping margins. Reverse the section order
    # on descent. The side lane crosses the toe on a single level landing.
    # F103: digitised right-hand riser boundaries in a 3x crop, including
    # the foot. Undo the projective compression before comparing depths.
    # The view constrains spacing along the pitch, not individual rises.
    pixels=np.array([55,66,77,90,102,116,131,147,164,182,201,222,
                     243,268,293,324,355,394,435,478,530,588,660])
    offset=pixels-pixels[0]
    distance=offset/(10.2552+.0283935*offset)
    rows=[section((452.46,280.36),(446.16,278.04),22.655),
          section((452.47,278.34),(447.04,276.42),22.655)]
    for i,t in enumerate(distance[:-1]/distance[-2]):
        east_y=278.06-4.74*t
        west_y=east_y-(1.91-.07*t)
        z=22.655-2.547*(i+1)/22
        rows.append(section((452.60+.383*(277.86-east_y),east_y),
                            (447.19+.324*(275.97-west_y),west_y),z,1))
    rows.append(section((454.65,272.75),(448.83,270.92),20.108,center=(452,271.89)))
    replace(upper,rows,'F086/095/103: 22 risers, GSI 2221 / DEM1, rise estimated')
    upper['paved_strip']=dict(first=2,last=23,side='both',fraction=.20)
    # The side street starts at the eastern lip of the terrace. A separate
    # surface over the landing leaves a visible seam and a second floor.
    side=edges['osm_403816087.0:0']
    prev,end=lower['rows'][-3:-1]
    # Match each wall separately. The old first section doubled back
    # towards the gate, making a notch along the stone bank.
    tail=[section((455.43,271.437),(456.16,269.693),19.803),
          section((455.781,271.641),(456.718,270.071),19.765),
          section((456.164,271.865),(457.086,270.321),19.737)]
    tail.extend(r for r in side['rows'] if r[0]>457.1)
    joint=section(end[5:7],prev[5:7],(end[2]+prev[2])/2)
    # The guide to the graph node is internal to the landing.
    hub=lower['rows'][-1]
    side['rows']=[section((452.25,272.54),(451.75,271.24),hub[2]),joint]+tail
    side['shared_start']=True
    side['side_heights']=[[hub[2]]*2,[end[2],prev[2]]]+[[r[2]]*2 for r in tail]
    side['source']='field: F099/103 + GSI 2221 gate and stone bank / DEM1 grade estimated'


def grove(g):
    """School steps seen from N179. Keep the tile lane untouched."""
    from flights import lanes
    e={a['id']:a for a in g.edges}
    stairs=e['LN039']
    old=np.array(stairs['rows'])
    # N179 h270, lower flight. The right end opens out at the stone
    # curb over seven lips. The left end turns sooner than the right.
    start=section((238.34,130.47),(239.503,132.87),11.375)
    idx=g.nodes.pop(tuple(old[0,:2]))[0]
    g.nodes[tuple(start[:2])]=[idx,start[2]]
    joint=e['join15']
    assert joint['nodes']==[idx,e['tile-s']['nodes'][0]]
    joint['rows']=[section((start[0],start[1]+.32),(start[0],start[1]-.32),start[2]),
                   section((240.4,131.92),(240.4,131.28),11.26)]
    joint['shared_start']=True
    joint.update(estimated=True,source='field: N179 tile approach',steps=0,kind='비탈')
    plaza=e['road67']
    # Do not let the plaza extend below the stairs.
    for row in plaza['rows']:
        if row[1]>=128.73:
            row[3]=round(float(np.interp(row[1],[128.73,129.96,131.6],[236.1,239.2,239.2])),3)
            row[4]=round(float(np.interp(row[1],[128.73,129.96,131.6],[129.48,130.2,131.6])),3)
            row[8]=1
    plaza['rows'][-1][5:7]=e['tile-s']['rows'][0][5:7]
    plaza['side_heights']=[[r[2],r[2]] for r in plaza['rows']]
    # Meet the locked tile at its left edge and the plaza rim along
    # the three return corners. The fan starts at the lower south corner.
    tile=e['tile-s']['rows']
    f=(start[6]-tile[0][4])/(tile[1][4]-tile[0][4])
    joint['apron']=[[*start[3:5],start[2]],[*start[5:7],start[2]],
                    [tile[0][3]+f*(tile[1][3]-tile[0][3]),start[6],
                     tile[0][2]+f*(tile[1][2]-tile[0][2])],
                    [239.20,131.60,11.26],[239.20,130.89,11.20],
                    [239.20,130.20,11.13],[238.17,129.96,11.05]]
    lips=[
        (11.517,(238.024,130.368),(239.789,133.617)),
        (11.663,(237.73,130.483),(239.603,133.844)),
        (11.796,(237.501,130.62),(239.396,134.145)),
        (11.931,(237.268,130.747),(239.2,134.411)),
        (12.07,(237.045,130.855),(238.98,134.706)),
        (12.208,(236.86,130.974),(238.746,135.035)),
        (12.334,(236.702,131.108),(238.492,135.346)),
        (12.446,(236.495,131.282),(238.163,135.499)),
        (12.568,(236.261,131.444),(237.822,135.627)),
        (12.693,(236.029,131.516),(237.467,135.729)),
        (12.818,(235.783,131.556),(237.104,135.791)),
        (12.948,(235.515,131.578),(236.693,135.76)),
        (13.09,(235.246,131.609),(236.333,135.778)),
        (13.232,(234.98,131.65),(235.995,135.806)),
        (13.382,(234.72,131.685),(235.675,135.84)),
        (13.522,(234.466,131.73),(235.373,135.892)),
        (13.667,(234.218,131.792),(235.11,135.962)),
        (13.815,(233.972,131.855),(234.86,136.027)),
        (13.951,(233.724,131.914),(234.616,136.085))]
    rows=[start]+[section(l,r,z,1) for z,l,r in lips]
    # Fill the narrow return between the oblique first tread and the
    # tile. Stop at the diagonal curb, before the tile overtops the toe.
    f=(133.21-tile[0][4])/(tile[1][4]-tile[0][4])
    shoulder=[tile[0][3]+f*(tile[1][3]-tile[0][3]),133.21,
              tile[0][2]+f*(tile[1][2]-tile[0][2])]
    foot=[*rows[1][5:7],start[2]]
    a,b=joint['apron'][1:3]
    joint.update(paving=[a,foot,shoulder,b],paving_sides=[1],
                 paving_panels=[[.64,[a,foot,shoulder]],[.64,[a,shoulder,b]]])
    # Irregular lower blocks, based on additional points inside the
    # front edge. Do not carry these bends up the straight upper lips.
    stairs['nose_cuts']={
        '1':[[238.453,131.054],[238.812,131.625],[239.09,132.163],[239.301,132.555],[239.513,133.044],[239.664,133.359]],
        '2':[[238.279,131.384],[238.626,131.977],[238.921,132.504],[239.173,132.983],[239.418,133.49]],
        '3':[[238.097,131.581],[238.441,132.23],[238.601,132.559],[238.919,133.215],[239.142,133.651]],
        '4':[[238.247,132.535]],
        '5':[[237.893,132.562]],
        '6':[[237.606,132.582]]}
    rows.extend([section((233.33,131.947),(234.2,136.128),13.951),
                 section((232.59,131.921),(233.38,136.132),13.995),
                 section((231.75,131.828),(232.36,136.148),14.09),
                 section((230.49,131.95),(231.25,136.15),14.30)])
    # Retain the two longer treads in the bend and the variable spacing
    # from the upper flight in the main game. Sample its two GSI margins.
    seg=lanes['LN039'][2]
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(old[:,:2],axis=0),axis=1))]
    first=dist[np.argmin(np.linalg.norm(old[:,:2]-[229.56,134.82],axis=1))]
    target=np.interp(seg['edges_t'],seg['t'],[first,dist[-1]-.96])
    for i,(t,z) in enumerate(zip(target,np.linspace(*seg['z'],len(target)))):
        coords=[np.interp(t,dist,col) for col in old.T[:7]]
        rows.append(section(coords[3:5],coords[5:7],z,int(i>0),coords[:2]))
    rows.append(old[-1].tolist())
    replace(stairs,rows,'N179/189 lower 19 + upper world_v11 LN039 / GSI')


def ridge_lane(g):
    """N027–N013 rooftop walk, its two stair mouths and the return toward N017."""
    from locked import constants
    ref=constants('ridge_lane',{'WAY','FOOT','FOOT_Y','RISE'})
    way=ref['WAY']
    edges={e['id']:e for e in g.edges}

    def move(old,row):
        i=g.nodes.pop(old)[0]
        key=tuple(row[:2])
        assert key not in g.nodes
        g.nodes[key]=[i,row[2]]

    def set_lane(key,rows,src):
        replace(edges[key],rows,src)
        # Surveyed mouths are shared exactly with another section.
        edges[key]['keep_sections']=True

    # Heights at the two T junctions belong to the walking lane, not
    # the wall on the north side of the steps.
    level=34.79
    fork=section((211.60,258.82),(211.925,256.45),level)
    move((211.15,255.67),fork)
    west=edges['LN141']['rows']
    set_lane('LN141',[r for r in west if r[0]<204.45]+[section(*p) for p in way[:3]]+
             [section(way[3][0],way[3][1],level),fork],'N027 / ridge_lane.WAY + lane_net')
    down=edges['LN140']['rows'][:-1]
    down.extend([section((210.82,255.18),(212.76,255.66),34.45,1),
                 section((210.865,255.72),(212.87,256.01),34.62,1),
                 section((210.9,256.30),(212.95,256.30),level,1),
                 section((210.9,256.45),(212.95,256.45),level),
                 section((211.21,258.02),(212.31,257.25),level,center=fork[:2])])
    set_lane('LN140',down,'N027 h090 / LN140 + ridge_lane.LN140')
    edges['LN140']['shared_end']=True

    foot=np.array(ref['FOOT'])[::-1]
    z=ref['FOOT_Y']
    landing=section(foot.mean(0),(217.72,260.36),z)
    move((216.15,262.17),landing)
    rows=[fork,section(way[4][0],way[4][1],level),section(*way[5]),
          section(foot[0],way[6][1],z),landing]
    set_lane('LN075',rows,'N027 h000 / N013 h090 / ridge_lane.WAY')
    north=[section((216.96,261.18),(218.11,261.91),z,center=landing[:2]),
           section(*foot,z)]
    # Follow each side independently. The top narrows and the stair turns
    # left after the gate. Leave a longer tread at that change of direction.
    # N013 h180: the first lips fan out from the diagonal rail. The
    # sixth lip (199,240)..(551,273) is nearly east-west. Rays near
    # the horizon are unreliable, so keep the surveyed flight levels.
    lower,upper=ref['RISE']
    assert lower[2]==upper[2]==9
    for l,r in [
        ((216.04,262.18),(218.59,263.56)),
        ((216.01,262.58),(218.56,263.65)),
        ((215.92,262.99),(218.53,263.74)),
        ((215.72,263.44),(218.49,263.84)),
        ((215.57,263.80),(218.43,263.94)),
        ((215.48,264.10),(218.38,264.05)),
        ((215.38,264.35),(218.15,264.22)),
        ((215.26,264.61),(217.82,264.47)),
        ((215.15,264.85),(217.44,264.74))]:
        north.append(section(l,r,z+(lower[3]-z)*(len(north)-1)/9,1))
    # The right edge rounds the corner of B1986 without suddenly
    # widening as soon as the building clearance ceases to bind.
    north.append(section((215.105,264.92),(217.11,264.99),lower[3]))
    for k,r in enumerate([(216.85,265.21),(216.46,265.51),(216.05,265.86),
                          (216.05,266.25),(216.09,266.73),(216.11,267.15),
                          (216.03,267.50),(215.82,267.82),(215.52,268.13)]):
        t=(k+.45)/9
        l=np.array([215.15,264.85])*(1-t)+np.array(upper[1])*t
        north.append(section(l,r,lower[3]+(upper[3]-lower[3])*(k+1)/9,1))
    foot,z=upper[:2][::-1],upper[3]
    north.extend([section(*foot,z),
                  section((213.21,268.55),(215.21,268.89),37.94,1),
                  section((213.08,268.91),(215.08,269.25),38.091,1),
                  edges['LN105']['rows'][-1]])
    set_lane('LN105',north,'N013 h135/180 / ridge_lane.FOOT + RISE / strip bend and upper tie-in estimated')
    edges['LN105']['shared_start']=True
    # school_roof.tiled_corner fits both tracks after adjusting the gate.

    # GSI 2221 both sides from the tiled roof to the pass. Keep the two
    # diagonal joints shared instead of stopping both lanes at right angles.
    east=[landing,section(ref['FOOT'][0],way[7][1],34.55)]
    east.extend(section(*p) for p in way[8:])
    east.extend([section((234.54,268.46),(233.91,266.02),34.60),
                 section((235.17,268.66),(234.34,266.20),34.56)])
    move((234.4,266.67),east[-1])
    set_lane('LN082',[section(r[5:7],r[3:5],r[2]) for r in reversed(east)],
             'N013 h270 / ridge_lane.WAY + GSI 2221')
    # The lane_net kicks count is generated from distance. The main
    # walk surface has a graded descent, not nine full-width risers.
    curve=[east[-1]]
    for y,h in [(265.81,34.498),(265.20,34.34),(264.0,34.025),(263.3,33.87),
                (261.8,33.66),(260.9,33.55),(260.26,33.43)]:
        t=(y-266.2)/(257.64-266.2)
        x=234.34+t*(237.75-234.34)
        y2=y+.70
        x2=235.17+(y2-268.66)*(238.96-235.17)/(259.98-268.66)
        curve.append(section((x2,y2),(x,y),h))
    curve.extend([section((238.85,260.23),(237.46,258.39),33.36),
                  section((238.96,259.98),(237.75,257.64),33.339)])
    move((238.9,259.17),curve[-1])
    set_lane('LN148',curve,'GSI 2221 / main walk profile + DEM1 / two diagonal turns, grade estimated')
    arm=edges['LN126']
    arm['rows'][0]=curve[-1]
    arm['rows'].insert(1,section((239.45,260.08),(238.37,257.58),33.31))


def bamboo(g):
    """N048 fork, bamboo steps, N043 continuous path and N042 climb."""
    by={e['id']:e for e in g.edges}
    # Re-centre the common landing below all three fan-shaped lips.
    c=(46.00,221.38)
    z=84.54
    node=g.nodes.pop((46.15,222.42))[0]
    g.nodes[c]=[node,z]
    ring=[(45.425,219.695),(45.592,220.682),(44.53,221.76),
          (44.225,222.40),(47.17,222.24),(47.42,222.063),
          (46.50,220.365),(45.89,220.44)]
    def mouth(name,i):
        e=by[name]
        assert e['nodes'][1]==node
        e['nodes'].reverse()
        e.update(mouth=i,shared_start=True,keep_sections=True)
        a,d=np.array(ring[i:i+2])
        normal=(d-a)/np.linalg.norm(d-a)
        return [section(c-normal*.21,c+normal*.21,z),section(a,d,z)]

    # The snap at the west end used to loop down and back in 1.5 m.
    join=by['join3']
    last=by['road13']['rows'][-1]
    end=section((37.74,221.0),(37.74,219.47),last[2])
    n,_=g.nodes.pop((37.65,219.42))
    g.nodes[tuple(end[:2])]=[n,end[2]]
    replace(join,[last,end],'GSI 2221 / road13 to LN040 landing')
    west=mouth('LN040',0)
    # West: seven gaps between eight strips on the same panorama.
    # Depth and heights depend on the grade; no feet visible through the leaves.
    lips=[
        (45.116, 219.680, 45.356, 220.725, 84.540),
        (44.838, 219.662, 45.090, 220.758, 84.410),
        (44.675, 219.632, 44.795, 220.816, 84.260),
        (44.324, 219.585, 44.382, 220.905, 84.050),
        (44.000, 219.544, 44.040, 220.983, 83.860),
        (43.636, 219.516, 43.714, 221.024, 83.685),
        (43.523, 219.500, 43.489, 221.045, 83.574),
        (43.036, 219.469, 43.128, 221.088, 83.341)]
    # On a descending flight the top of each nose is at the preceding
    # height, not at the elevation of the row immediately below it.
    for i,(x,y,u,v,h) in enumerate(lips):
        next_h=lips[i+1][4] if i+1<len(lips) else 83.169
        west.append(section((x,y),(u,v),next_h,1))
    # Interpolate only beyond the last visible cross-section. The cadastral
    # margins open gently towards road13.
    start=np.array(west[-1][3:7])
    tail=np.array([38.12,219.47,38.12,221.0])
    for i in range(1,17):
        t=i/16
        q=start+t*(tail-start)
        west.append(section(q[:2],q[2:],83.169+t*(end[2]-83.169),1))
    west.append(section(end[5:7],end[3:5],end[2]))
    replace(by['LN040'],west,'N048 h045 h000 partial bands / GSI 2221 / hidden west flight estimated')

    # The southeast approach is a continuous descent in both N048 views.
    # Retain provisional long treads only beyond the distant red marker.
    sea=mouth('LN095',5)
    for x,y,u,v,h in [
        (48.040, 222.220, 46.820, 220.180, 84.405),
        (48.640, 221.950, 47.178, 220.030, 84.265),
        (49.690, 221.290, 48.328, 219.568, 84.012),
        (51.202, 220.321, 50.145, 218.512, 83.660),
        (52.970, 219.107, 52.105, 217.222, 83.222),
        (54.498, 217.937, 53.748, 215.921, 82.746),
        (55.738, 216.681, 54.477, 214.979, 82.334),
        (56.652, 215.602, 54.986, 214.093, 82.011),
        (57.228, 214.895, 55.360, 213.390, 81.793),
        (57.648, 214.426, 55.754, 212.665, 81.612),
        (58.074, 214.016, 56.208, 211.924, 81.403)]:
        sea.append(section((x,y),(u,v),h))
    source=by['LN095']['rows']
    cutoff=max(i for i,r in enumerate(source) if r[0]>=57.4)
    for i in range(cutoff,-1,-1):
        r=source[i]
        sea.append(section(r[5:7],r[3:5],r[2],source[i+1][7],center=r[:2]))
    replace(by['LN095'],sea,'N048 h270 h315 slope to red marker / lane_net beyond estimated')

    east=by['LN058']
    lower=mouth('LN058',3)
    east.update(junction=ring,open_sides=[0,3,5])
    # N048, N045 and N043. Bank pair, top, exposed riser and fraction
    # of the width to the left of the nose. The second lip falls short
    # of the drain on the right. The corresponding patch slopes up to it.
    fractions=[.448]
    faces=[0,0]
    for x,y,u,v,h,face,ratio in [
        (44.269, 222.768, 47.167, 222.618, 84.742, 0.122, 0.4395),
        (44.492, 223.992, 47.231, 222.888, 84.840, 0.079, 0.4502),
        (44.872, 224.967, 47.435, 222.930, 84.925, 0.066, 0.4169),
        (45.796, 226.045, 47.769, 223.573, 85.065, 0.112, 0.4418),
        (46.707, 226.550, 48.275, 223.843, 85.257, 0.132, 0.4349),
        (47.297, 226.740, 48.618, 224.012, 85.428, 0.121, 0.4315),
        (47.670, 226.804, 48.890, 224.104, 85.618, 0.107, 0.4284),
        (48.207, 226.894, 49.307, 224.333, 85.762, 0.101, 0.4006),
        (48.609, 226.931, 49.647, 224.450, 85.865, 0.098, 0.3832),
        (48.933, 226.964, 49.937, 224.566, 85.994, 0.090, 0.3552),
        (49.256, 227.001, 50.168, 224.649, 86.161, 0.085, 0.3281),
        (49.495, 227.027, 50.370, 224.753, 86.318, 0.084, 0.3320),
        (49.774, 227.071, 50.632, 224.809, 86.449, 0.087, 0.3241),
        (50.154, 227.147, 50.933, 224.927, 86.594, 0.092, 0.3310),
        (50.472, 227.227, 51.190, 224.950, 86.752, 0.101, 0.3251),
        (50.914, 227.353, 51.560, 225.033, 86.888, 0.106, 0.3316),
        (51.256, 227.458, 51.892, 225.080, 87.052, 0.096, 0.3368),
        (51.539, 227.550, 52.224, 225.138, 87.196, 0.100, 0.3414),
        (51.906, 227.670, 52.508, 225.215, 87.338, 0.101, 0.3518),
        (52.319, 227.808, 52.755, 225.353, 87.500, 0.095, 0.3614),
        (52.723, 227.922, 53.089, 225.371, 87.645, 0.099, 0.3788),
        (53.153, 228.046, 53.410, 225.457, 87.800, 0.128, 0.3980)]:
        lower.append(section((x,y),(u,v),h,1))
        fractions.append(ratio)
        faces.append(face)
    east['paved_strip']=dict(first=2,last=len(lower)-1,side='left',
                             fractions=fractions,short_right={'3':.199})
    # N048 135/180/225. The first lip bows out towards the landing,
    # the cracked third lip recedes. Only the stone portion bends.
    east['paved_strip']['nose_cuts']={
        '2':[(45.916,222.670),(46.256,222.634),(46.597,222.623),(46.988,222.620)],
        '4':[(46.397,223.833),(46.723,223.569),(47.061,223.288),(47.304,223.042)]}
    # The drain above the last lip and the twin tree are visible from
    # opposite ends of the uninterrupted N043 to N041 approach.
    for x,y,u,v,h in [
        (54.117, 227.962, 54.580, 225.385, 88.120),
        (55.377, 228.011, 55.829, 225.495, 88.350),
        (56.802, 228.313, 57.287, 225.620, 88.580),
        (58.312, 228.548, 58.790, 225.886, 88.890),
        (59.817, 228.720, 60.276, 226.166, 89.250),
        (61.347, 228.851, 61.797, 226.345, 89.900),
        (62.849, 229.106, 63.283, 226.697, 90.510),
        (64.355, 229.286, 64.729, 227.207, 90.940),
        (65.837, 229.367, 66.164, 227.548, 91.290),
        (67.796, 229.762, 68.190, 227.577, 91.710),
        (69.786, 230.211, 70.188, 227.977, 92.070),
        (70.909, 230.458, 71.320, 228.175, 92.350)]:
        lower.append(section((x,y),(u,v),h))
    lower.extend([section((71.99,231.83),(74.75,229.54),92.78),
                  section((72.89,232.50),(76.23,230.69),93.19),
                  section((73.57,233.07),(77.02,232.14),93.51),
                  section((73.81,233.57),(77.19,233.46),93.74)])
    tie=g.node(lower[-1][:2],lower[-1][2])[0]
    upper=dict(id='stone-ridge',nodes=[tie,east['nodes'][1]],layer=0,keep_sections=True)
    east['nodes'][1]=tie
    replace(east,lower,'N048 fan / N045 N043 sloped treads / N041 path / estimated scale')
    east['riser_m']=faces+[0]*(len(lower)-len(faces))
    from ridge_yard import ridge_flight
    ridge_flight(upper,lower[-1])
    g.edges.append(upper)


def vine(g):
    """N084–N065: offset strip, sloping treads and one common fork."""
    import json
    from survey import ROOT
    v=json.loads((ROOT/'game/world/districts/west/VineLane.json').read_text())
    axis=np.array(v['axis'])
    dist=np.r_[0,np.linalg.norm(np.diff(axis[:,:2],axis=0),axis=1).cumsum()]
    way=np.gradient(axis[:,:2],axis=0)
    normals=way[:,::-1]*[1,-1]/np.linalg.norm(way,axis=1)[:,None]
    def row(s,reverse=False):
        x,y,z=[np.interp(s,dist,col) for col in axis.T]
        n=np.array([np.interp(s,dist,col) for col in normals.T])
        pair=[[x,y]+n*v[key] for key in ('left','right')]
        if reverse:pair.reverse()
        return section(*pair,z)

    by={e['id']:e for e in g.edges}
    # Reuse the two redundant ends of the LN060/086/096 triangle as
    # breakpoints between the surveyed flights and the connecting lanes.
    for key in ('LN086','LN096'):
        g.edges.remove(by[key])
        g.omit.append([key,'N065 삼거리 공통 참과 LN060 옆길에 통합'])
    lo=g.nodes.pop((83.65,196.92))[0]
    hi=g.nodes.pop((81.65,197.67))[0]
    start,end=row(0),row(dist[-1])
    g.nodes[tuple(start[:2])]=[lo,start[2]]
    g.nodes[tuple(end[:2])]=[hi,end[2]]
    foot=by['LN138']
    foot['nodes'][1]=lo
    # Ease the raised bank into the tree-covered bend beyond the lamp.
    replace(foot,foot['rows'][:10]+[
        section((91.76,169.62),(92.45,171.64),65.51),
        section((90.96,169.82),(91.76,171.90),65.64,1),
        section((89.93,170.32),(91.18,172.05),65.78,1),
        section((89.11,170.96),(90.67,172.54),65.94,1),
        section((88.31,171.87),(90.20,173.12),66.10,1),
        section((87.75,172.78),(89.88,173.73),66.27,1),
        section((87.43,173.55),(89.69,174.14),66.45,1),
        section((87.21,174.19),(89.60,174.59),66.64,1),
        section((87.15,174.80),(89.59,174.96),66.81,1),start],
        'N114 h135 / GSI 2221 to VineLane, lower bend estimated')
    ridge=by['LN095']
    ridge['nodes'][1]=hi
    rows=[r for r in ridge['rows'] if r[0]<68.0]
    rows.append(section(end[5:7],end[3:5],end[2]))
    replace(ridge,rows,'N048 h270 h315 ramp to marker / hidden lower treads to VineLane estimated')

    c=(82.88,196.10)
    height=74.53
    node=g.node(c,height)[0]
    ring=[(81.55,195.35),(83.01,197.25),(84.39,196.26),(82.83,194.40)]
    def arm(e,side,stop):
        a,b=np.array(ring[side:side+2])
        n=(b-a)/np.linalg.norm(b-a)
        e.update(mouth=side,shared_start=True,keep_sections=True,nodes=[node,stop])
        return [section(c-n*.20,c+n*.20,height),section(a,b,height)]

    branch=by['LN060']
    rows=arm(branch,1,by['LN147']['nodes'][0])
    # N065 h315: the drain and hedge converge at the rock. Do not
    # widen to the full branch polygon (it also includes the verge).
    rows.extend([section((83.07,197.79),(84.42,196.82),74.65),
                 section((83.27,198.23),(84.54,197.43),74.75),
                 section((83.59,198.70),(84.79,197.97),74.86),
                 section((83.93,199.22),(85.04,198.57),74.96),
                 section((84.26,199.82),(85.36,199.21),75.07),
                 section((84.56,200.49),(85.72,199.86),75.17),
                 section((84.82,201.16),(86.11,200.44),75.26),
                 section((85.07,201.85),(86.54,200.86),75.33),
                 by['LN147']['rows'][0]])
    replace(branch,rows,'N065 h315 / VineLane branch + LN147, grade estimated')
    branch.update(junction=ring,open_sides=[0,1,2])
    for key,rev,stop in [('low',True,lo),('high',False,hi)]:
        cfg=v[key]
        e=dict(id='vine-'+key,layer=0)
        rows=arm(e,2 if rev else 0,stop)
        # Blend the two entries onto the level shared landing.
        entry=row(21 if rev else 24.5,rev)
        entry[2]=74.20 if rev else 74.83
        rows.append(entry)
        first=len(rows)
        cuts=cfg['start']+cfg['going']*np.arange(cfg['count'])
        if rev:cuts=cuts[::-1]
        for s in cuts:
            lip=row(s,rev)
            if rev and s>17:
                lip[2]=round(lip[2]+.33*(s-17)/4,3)
            # The path itself rises underneath each shallow concrete lip.
            # Retain an intermediate point when the combined rise exceeds
            # the character step limit. It is not a second riser.
            if abs(lip[2]-rows[-1][2])>.295:
                a,b=np.array([rows[-1],lip])
                t=max(.36,1-.26/abs(b[2]-a[2]))
                sample=np.round(a[:7]+(b[:7]-a[:7])*t,3)
                rows.append([*sample,0,1])
            lip[7]=1
            rows.append(lip)
        if not rev:
            # N065 h180: five lips from the rail post to the tree, with
            # decreasing skew. The side nearer the drain is a continuous ramp.
            assert len(rows)==3+cfg['count']
            rows[2:6]=[
                section((81.47,195.517),(82.751,197.404),74.64,1),
                section((80.90,195.74),(82.025,197.76),74.87,1),
                section((80.06,195.94),(81.08,198.17),75.08,1),
                section((79.38,196.15),(80.20,198.55),75.32,1),
                section((78.68,196.60),(79.33,198.89),75.57,1)]
            first=2
        e['paved_strip']=dict(first=first,last=len(rows)-1,side='left' if rev else 'right',
            fraction=(v['right']-v['split'])/(v['right']-v['left']),riser=cfg['riser'])
        rows.append(section(start[5:7],start[3:5],start[2]) if rev else end)
        if rev:
            # N084 h180/h225: the outside curb recedes near the camera
            # and turns back below the pole. Retain the stair-side seam.
            strip=e['paved_strip']
            base_fraction=strip.pop('fraction')
            strip['fractions']=[]
            for i in range(first-1,strip['last']+1):
                r=rows[i]
                a,b=np.array(r[3:5]),np.array(r[5:7])
                change=np.interp(r[1],
                    [175.89,176.51,176.86,177.82,178.76,179.69,180.62,181.21,181.54,182.14,182.52,183.13],
                    [0,-.06,-.11,-.14,-.065,.105,.29,.325,.31,.19,.09,0])
                span=np.linalg.norm(a-b)
                rows[i]=section(a+(a-b)*change/span,b,r[2],r[7])
                strip['fractions'].append(round((span*base_fraction+change)/(span+change),6))
        else:
            # N065 h225: short first edge in front of the marker stone,
            # wider second lip, then a pinch where the tree meets the bank.
            strip=e['paved_strip']
            base_fraction=strip.pop('fraction')
            visible=[.465,.521,.419,.455,.41,.468,.50,.49,.46]
            strip['fractions']=visible+[base_fraction]*(strip['last']-first+2-len(visible))
        views='N084 h000,h180,h225' if rev else 'N065 h225'
        replace(e,rows,f'VineLane axis / {views} + N065 h180 / individual rises estimated')
        g.edges.append(e)


def annex(g):
    """Rejoin the two GSI 2221 sides behind the school, including the south stub."""
    by={e['id']:e for e in g.edges}
    west,east=by['LN120'],by['LN121']
    # The short return around B1990 is a closed end of the outline.
    # The earlier node lay at the tip, pulling both streets into the stub.
    center=(184.59,234.57)
    node=g.nodes.pop((183.4,231.17))[0]
    assert west['nodes'][0]==east['nodes'][0]==node
    g.nodes[center]=[node,38.16]
    ring=[(183.37,233.64),(182.78,234.89),(184.85,236.62),(186.50,235.13),(184.99,232.98)]
    def tie(edge,i,tail):
        a,b=np.array([ring[i],ring[(i+1)%len(ring)]])
        n=(b-a)/np.linalg.norm(b-a)
        guide=section(center-.35*n,center+.35*n,38.16)
        replace(edge,[guide,section(a,b,38.16)]+tail,
                'GSI 2221 / DEM1 and cf7d39a4 walk / access and grade estimated')
        edge.update(mouth=i,shared_start=True,keep_sections=True)
    # Two long treads at the top of the first lane_net segment.
    tie(west,0,[
        section((182.87,233.23),(182.23,234.43),38.22),
        section((182.04,232.54),(181.40,233.73),38.38,1),
        section((181.37,231.98),(180.72,233.17),38.44),
        section((180.43,231.20),(179.83,232.42),38.60,1),
        section((179.76,230.65),(179.16,231.86),38.69),
        section((179.33,230.29),(178.60,231.39),38.75),
        section((178.69,230.10),(177.85,230.76),38.79),
        section((177.78,229.84),(177.32,230.66),38.82)
    ]+[r for r in west['rows'] if r[0]<177.15])
    west.update(junction=ring,open_sides=[0,2,4])
    tie(east,2,[
        section((186.16,237.72),(187.29,236.26),37.95),
        section((186.94,238.51),(188.16,237.27),37.78),
        section((187.54,239.12),(188.95,238.19),37.62),
        section((188.37,239.97),(189.68,239.04),37.47),
        section((189.16,240.77),(190.35,239.82),37.31),
        section((189.82,241.44),(190.98,240.55),37.17),
        section((190.35,241.98),(191.46,241.10),37.05)
    ]+[r for r in east['rows'] if r[0]>191.30])
    end=section((183.40,230.70),(182.16,231.54),38.04)
    spur=dict(id='annex-end',nodes=[node,g.node(end[:2],end[2])[0]],layer=0)
    tie(spur,4,[section((184.23,231.89),(182.79,232.64),38.09),end])
    g.edges.append(spur)


def station(g):
    """OSM station subway. Three stair flights face the same platform direction."""
    by={e['id']:e for e in g.edges}
    mid=np.array([64.73,-10.43])
    north=np.array([55.84,6.15])
    south=np.array([73.36,-26.51])
    v=(north-south)/np.linalg.norm(north-south)
    u=np.array([-v[1],v[0]])
    z=-.4
    # Envelope estimates: three metres in the tunnel, 2.2 on the stairs.
    # The center of the T is the full intersection, not three overlapping runs.
    ring=[np.round(mid+u*a+v*b,3).tolist() for a,b in
          [(-1.5,-1.1),(1.5,-1.1),(1.5,1.1),(-1.5,1.1)]]
    def mouth(e,i):
        e.update(mouth=i,shared_start=True,keep_sections=True)
        a,b=np.array(ring[i:i+2])
        n=(b-a)/np.linalg.norm(b-a)
        return [section(mid-n*.35,mid+n*.35,z),section(a,b,z)]

    for name,key,origin,side,account in [
            ('subway-s','w751921465',south,0,24),
            ('subway-n','w751921467',north,2,24),
            (None,'w751921469',mid,1,22)]:
        stair=by[key]
        top=stair['rows'][-1 if side else 0]
        if side==0:stair['nodes'].reverse()
        if name:
            tunnel=by[name]
            if side==0:tunnel['nodes'].reverse()
            # Cut both elbow slabs on a shared diagonal. Extend to the
            # far corner and remove the duplicate quarter on the inside.
            a,b=origin+u*1.5-v*1.1,origin-u*1.5+v*1.1
            if not side:a,b=origin-u*1.5-v*1.1,origin+u*1.5+v*1.1
            joint=section(a,b,z,center=origin)
            tunnel.update(rows=mouth(tunnel,side)+[joint],estimated=True,
                          source='field: OSM w751921466 / width and level estimated')
            rows=[joint]
        else:
            stair.update(junction=ring,open_sides=[0,1,2])
            rows=mouth(stair,side)
        # Keep the first 1.5 m completely clear of risers. Split the
        # remaining rise at a level rest, leaving room for the top exit.
        dest=np.array(top[:2])
        length=np.linalg.norm(dest-origin)
        along=(dest-origin)/length
        cross=np.array([-along[1],along[0]])
        def at(s,h,k=0):
            p=origin+along*s
            return section(p+cross*1.1,p-cross*1.1,h,k)
        rows.append(at(1.78,z))
        landing=1.80 if side==2 else .60
        run=(length-2.04-landing-1.15)/(account-2)
        for i in range(account):
            s=2.04+run*i+(1.15-run if i>=account//2 else 0)
            h=z+(top[2]-z)*(i+1)/account
            rows.append(at(s,h,1))
        if side==2:
            # The north exit turns almost back over the stair. Clear
            # the upper riser before joining the platform diagonally.
            lip=section((45.28,-.15),(47.28,2.73),top[2],center=dest)
            ramp=by['station-n:0']
            ramp['rows']=[lip,section((45.13,3.25),(47.30,3.25),3.395)]+ramp['rows'][5:]
            rows.append(lip)
        elif side==0:
            rows.append(by['station-s']['rows'][0])
        else:
            rows.append(at(length,top[2]))
        source='OSM '+key+' covered steps / split, count, widths and levels estimated'
        if key=='w751921465':
            # N432: only the left wall is exposed. Project the visible lips
            # on that plane, not on the near parapet which hides the right.
            # Distances below the exit and drops from the preceding lip.
            gaps=[(.310,.105),(.279,.110),(.291,.136),(.277,.149),
                  (.305,.146),(.288,.157),(.285,.140),(.283,.146),
                  (.290,.147),(.292,.154),(.276,.142)]
            offset=0
            height=rows[-2][2]
            for j,(going,drop) in enumerate(gaps,1):
                offset+=going
                height-=drop
                rows[-2-j]=at(length-landing-offset,height,1)
            # The twelfth strip is a candidate. Distribute the unknown
            # climb up to it across the hidden flight, preserving the rest.
            for j in range(1,13):
                rows[1+j][2]=round(z+(height-z)*j/13,3)
            source='N432 h270 h225 top 11 lips, 12th candidate / width, rest and lower rise estimated'
        replace(stair,rows,source)
        stair['keep_sections']=True


def school_field_bend(g):
    """North of N098: a single sweep around the playing field."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    by={e['id']:e for e in g.edges}
    if 'road15:school' not in by:return
    approach,a,b,north=[by[k] for k in ('road15:school','road15:1','road15:2','road15:3')]
    assert approach['nodes'][1]==a['nodes'][0] and a['nodes'][1]==b['nodes'][0]
    assert b['nodes'][1]==north['nodes'][1]
    interior=set(a['nodes'])
    assert not any(interior.intersection(e['nodes']) for e in g.edges if e not in (approach,a,b))
    for e in (a,b):
        g.edges.remove(e)
        g.omit.append([e['id'],'운동장 굽이의 중간 절단점. road15:school에 통합'])
    # End on a straight stretch. Neither the approach to the N098 stair
    # nor the junction at the far end of road15:3 moves.
    cut=next(i for i,r in enumerate(north['rows']) if r[1]<203.1)
    north['rows']=north['rows'][:cut+1]
    end=north['rows'][-1]
    node=north['nodes'][1]
    del g.nodes[next(xy for xy,v in g.nodes.items() if v[0]==node)]
    g.nodes[tuple(end[:2])]=[node,end[2]]
    approach['nodes'][1]=node
    rows=[r for r in approach['rows'] if r[1]<191.6]
    # GSI 2201: the outside edge turns at y197.96 and runs almost
    # three metres before the next direction change. The school fence
    # on the inside cuts the corner earlier. Heights from the main grid.
    rim=np.array([[*rows[-1][3:7],rows[-1][2]],
                  [174.75,193.36,177.82,193.08,27.51],
                  [175.00,195.72,177.99,195.46,27.48],
                  [175.24,197.86,178.16,197.62,27.44],
                  [175.55,199.08,178.41,198.45,27.42],
                  [176.18,200.60,179.36,200.03,27.40],
                  [177.05,201.69,180.16,200.84,27.42],
                  [*end[5:7],*end[3:5],end[2]]])
    mid=(rim[:,:2]+rim[:,2:4])/2
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    edges=CubicSpline(t,rim[:,:4],bc_type='natural')
    # At the far end road_cl runs a few centimetres off the road
    # midpoint. Blend its tangent in instead of snapping on the last row.
    mid[0],mid[-1]=rows[-1][:2],end[:2]
    def direction(u,v):
        delta=np.subtract(u[:2],v[:2])
        return delta/np.linalg.norm(delta)
    center=CubicSpline(t,mid,bc_type=((1,direction(rows[-1],rows[-2])),
                                    (1,direction(north['rows'][-2],end))))
    height=PchipInterpolator(t,rim[:,4])
    for s in np.linspace(0,t[-1],42)[1:-1]:
        p=edges(s)
        rows.append(section(p[:2],p[2:],height(s),center=center(s)))
    rows.append(end[:3]+end[5:7]+end[3:5]+[0,1])
    approach.update(rows=rows,estimated=True,source='field: N098 / GSI 2201 / main walk grid, curve estimated')


def railway_mouth(g):
    """N256. The oblique stone sill meets the road directly."""
    from arcade_end import junction,reverse
    by={e['id']:e for e in g.edges}
    if 'rail-foot' not in by:return
    west,steps,east=[by[k] for k in ('road47','LN094','road48')]
    g.edges.remove(by['rail-foot'])
    g.omit.append(['rail-foot','N256 입구를 선로 앞 큰길 공통 포장에 통합'])
    # GSI 2201 and 2221 meet at the two ends of the drainage strip.
    arm=junction(g,[211.40,83.68,6.083],[
        [210.89,81.19],[209.497,85.10],[210.03,85.26],[211.26,85.77],
        [211.76,86.146],[213.842,83.443],[213.13,82.89],[212.40,82.34],
        [211.69,81.79],[211.30,81.49]],
        'N256 / GSI 2201,2221 / rail_lane levels / lower lips estimated',[0,2,4])
    arm(west,0,[reverse(r) for r in reversed(west['rows']) if r[0]<209.97],west['nodes'][0])
    arm(east,4,[section((212.117,86.415),(214.198,83.715),6.14),
                section((212.475,86.685),(214.554,83.986),6.21)]+
                [r for r in east['rows'] if r[0]>213.70],east['nodes'][1])
    arm(steps,2,steps['rows'][1:],steps['nodes'][1])
    steps['riser_m']=[0,0]+[face for z,face,pts in RAIL_SECTIONS]
    steps['nose_cuts']={str(i):pts[1:-1] for i,(_,_,pts) in enumerate(RAIL_SECTIONS,2)
                        if len(pts)>2}
    steps['source']+=' / N245/257 spaced lips + N244/246/224 doorway / DEM1 heights estimated'


def woodland_spur(g):
    """Side trail starts on the last level tread below LN011:0."""
    by={e['id']:e for e in g.edges}
    if 'join75' not in by:return
    stair,spur=by['LN011:0'],by['side11']
    g.edges.remove(by['join75'])
    g.omit.append(['join75','LN011 계단참 바깥 변을 side11 입구로 사용'])
    spur['nodes'][0]=stair['nodes'][1]
    high,low=stair['rows'][-2:]
    z=low[2]
    assert high[2]==z
    c=np.array(low[:2])
    tangent=np.array(high[5:7])-low[5:7]
    tangent*=.32/np.linalg.norm(tangent)
    spur['rows']=[section(c-tangent,c+tangent,z),section(low[5:7],high[5:7],z),
                  section((68.27,103.98),(68.74,104.79),z),
                  section((68.00,104.19),(68.56,104.90),z)]+[
                      r for r in spur['rows'] if r[0]<68.0]
    spur.update(shared_start=True,estimated=True,source='field: LN011 landing / lanes_l2.side_paths / DEM1 under trees')


def bath_fork(edges,nodes,profile):
    """N145 to N144: the tile cut is on a continuous downhill street."""
    by={e['id']:e for e in edges}
    if 'road41' not in by or 'R41out' not in by:return
    up,mid,down,path=[by[k] for k in ('R41','R41out','road41','bath_path')]
    data=np.array([r for r in profile if 178<r[0]<206])[::-1]
    assert np.all(np.diff(data[:,0])>0)
    def height(x):
        return round(float(np.interp(x,data[:,0],data[:,2])),3)
    def revise(e,rows):
        e.update(rows=rows,estimated=True,
                 source='field: N145/144 + GSI 2201 + lanes_l2 road41, bath entrance estimated')
        for key in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(key,None)

    # The wall changes alignment at x=195 and 197.5. The garage side
    # continues on a single bearing through the x=200 survey cut.
    west=[r for r in up['rows'] if r[0]<189.8]
    for r in west:
        if r[0]>178.17:r[2]=height(r[0])
    west.append(section((190.21,153.823),(190.21,150.896),height(190.21)))
    hub=up['rows'][-1][:3]
    revise(up,west+[section((191.83,153.02),(191.83,152.34),hub[2])])
    up['shared_end']=True
    midrows=[section((191.83,153.02),(191.83,152.34),hub[2])]
    for x,north in [(193.41,154.407),(195.02,154.34),(197.50,153.75),(200.,153.778)]:
        south=150.79+(x-183.72)*.32/19.6
        midrows.append(section((x,north),(x,south),height(x),center=(x,np.interp(x,[191.83,200],[152.68,152.45]))))
    revise(mid,midrows)
    mid['shared_start']=True
    nodes[mid['nodes'][1]][2]=height(200.)
    lower=[r for r in down['rows'] if r[0]>202.5]
    for r in lower:
        if r[0]<205.8:r[2]=height(r[0])
    cut=midrows[-1]
    revise(down,lower+[section((202.06,151.089),(202.06,153.80),height(202.06),center=(202.06,152.64)),
                       section(cut[5:7],cut[3:5],cut[2],center=cut[:2])])

    # Meet the branch at its existing width. Keep the grade across the
    # uphill and downhill lips instead of leveling the whole crossing.
    # Set the fan near the side mouth so the crossfall dissipates
    # along the branch rather than on one short triangle at its edge.
    lip=path['rows'][8]
    # Carry some of the uphill edge into the first two metres, then
    # return to the existing branch profile before the first bend.
    for r in path['rows'][8:]:
        if r[1]<147:break
        r[2]=round(r[2]+.068*(r[1]-147)/(lip[1]-147),3)
    revise(path,[section((192.15,152.68),(191.51,152.68),hub[2])]+path['rows'][8:])
    w,e=west[-1],midrows[1]
    ring=[w[3:5]+[w[2]],w[5:7]+[w[2]],[191.06,150.91,21.844],
          lip[5:7]+[lip[2]],lip[3:5]+[lip[2]],[192.54,150.935,21.566],
          e[5:7]+[e[2]],e[3:5]+[e[2]],[191.83,153.903,21.76]]
    path.update(shared_start=True,paving=ring,paving_center=[191.83,151.10,21.70],
                paving_sides=[1,2,4,5,7,8])


def graded_return(ring,hub,i,control,samples=(.2,.4,.6,.8)):
    a=np.array(ring[i])
    b=np.array(ring[(i+1)%len(ring)])
    t=np.array([hub,a,b])
    plane=np.linalg.solve(np.c_[t[:,:2],np.ones(3)],t[:,2])
    c=np.array([*control,np.dot(plane,[*control,1])])
    return [np.round((1-u)**2*a+2*u*(1-u)*c+u*u*b,3).tolist()
            for u in samples]


def yard_slope(edges,nodes,profile):
    """N149: the wall and the playground fence enclose one sloping fork."""
    by={e['id']:e for e in edges}
    if 'road40:0' not in by:return
    north,rise,east,west=[by[k] for k in ('road40:0','R40','R41','R41fork')]
    data=np.asarray(profile)
    def height(y):
        return round(float(np.interp(y,data[:,1],data[:,2])),3)
    # A mesh cut across an uninterrupted climb, not a level landing.
    for r in north['rows']:
        if r[1]>164:break
        r[2]=height(r[1])
    for r in rise['rows']:
        if r[1]>153:r[2]=height(r[1])
    nodes[north['nodes'][0]][2]=height(160)
    cut=north['rows'][0]
    cut[3:7]=[176.145,159.933,179.061,160.065]
    rise['rows'][0][3:7]=cut[5:7]+cut[3:5]
    north['flush_start']=rise['flush_start']=True
    # N149 h045 / N148 h045: both margins turn west before y=158.
    # Retain the north seam, easing into the narrower observed gap.
    hub=[177.36,149.84,24.925]
    nodes[west['nodes'][0]][:]=hub
    n=section((177.94,151.56),(175.95,151.61),24.977)
    rise['rows']=[rise['rows'][0],
        section((178.83,159.57),(176.07,159.45),height(159.5)),
        section((178.35,158.83),(175.95,158.77),height(158.8)),
        section((177.95,157.73),(175.85,157.71),height(157.72)),
        section((177.94,156.09),(175.92,156.10),25.412),
        section((177.99,154.43),(176.03,154.38),25.31),
        section((178.04,152.99),(176.01,153.07),25.193),n,
        section((177.68,149.84),(177.04,149.84),hub[2])]
    rise['shared_end']=True
    # At the school gate a strip of steps runs along the north side
    # only. N150 looks uphill; the R41 row order is downhill.
    # The stone wall at the bath lane is visible from N151 even
    # though the opposite parking boundary changed between years.
    lower=[section((186.115,153.461),(186.231,150.525),22.866),
           section((186.612,153.536),(186.732,150.464),22.767),
           section((187.109,153.630),(187.231,150.466),22.669),
           section((187.608,153.660),(187.733,150.478),22.565),
           section((188.109,153.661),(188.231,150.494),22.465),
           section((188.608,153.677),(188.736,150.539),22.359),
           section((189.108,153.699),(189.234,150.591),22.252),
           section((189.548,153.703),(189.822,150.644),22.141),
           *east['rows'][-2:]]
    lips=[ # north lip; rail; stair width; toe z; riser
        ((177.940,150.88),(178.290,149.015),.66,24.896,0),
        ((178.286,150.974),(178.732,149.098),.656,24.748,.143),
        ((178.872,151.128),(179.287,149.239),.630,24.532,.166),
        ((179.533,151.337),(179.861,149.394),.643,24.242,.172),
        ((180.215,151.507),(180.482,149.611),.647,24.016,.146)]
    rows=[section((177.25,150.14),(177.47,149.54),hub[2])]
    rows.extend(section(a,b,z,int(face>0)) for a,b,_,z,face in lips)
    rows.extend([
        section((180.86,151.67),(181.16,149.91),23.905),
        section((181.25,152.06),(181.55,150.03),23.827),
        section((181.72,152.34),(182.03,150.16),23.745),
        section((182.45,152.57),(183.10,150.33),23.59),
        section((183.43,152.78),(184.15,150.315),23.35),
        section((184.40,153.03),(185.11,150.59),23.132),
        section((185.33,153.45),(185.76,150.672),23.01)])
    replace(east,rows+lower,'N145/148/149/150 school gate, north steps and south ramp; last wedge inferred')
    east.update(shared_start=True,riser_m=[0]+[q[4] for q in lips]+[0]*(len(east['rows'])-6),
                paved_strip=dict(first=2,last=5,side='right',fractions=[
                    round(1-w/np.linalg.norm(np.subtract(a,b)),6) for a,b,w,*_ in lips]))
    # N145 and N150 look across the gate from opposite sides. Join
    # the asphalt to both surveyed posts, stopping at the threshold.
    apron=[r[3:5]+[r[2]] for r in rows[5:11]]+[
        [183.577,153.874,23.657],[179.503,153.038,24.26]]
    east.update(paving=apron,paving_center=[181.413,152.704,23.81],
                paving_sides=[5,6,7])
    west['rows']=[section((177.52,149.56),(177.20,150.12),hub[2]),
                  section((176.666,148.203),(176.154,149.1),25.025)]
    west['shared_start']=True
    e,w=east['rows'][1],west['rows'][1]
    ring=[n[3:5]+[n[2]],e[3:5]+[e[2]],e[5:7]+[e[2]],
          [177.53,148.62,24.94],w[3:5]+[w[2]],w[5:7]+[w[2]],
          [175.97,149.78,25.04],n[5:7]+[n[2]]]
    rise.update(paving=ring,paving_center=hub,paving_sides=[0,2,3,5,6])
    for arm in (rise,west):
        arm.update(estimated=True,source='field: N148/149 rail and playground, DEM1 tie; crossfall estimated')
    for arm in (rise,east,west):
        for tag in ('rounded_corners','measured_sections','survey_sections'):arm.pop(tag,None)

    # The two mouths diverge just beyond the white rail. Only the
    # right-hand stair is visible. Both share a small level landing.
    a,b=by['R41a'],by['R41b']
    z=25.251
    fork=[174.08,147.48,z]
    nodes[west['nodes'][1]][:]=fork
    left,corner,right=[174.606,146.828],[173.750,146.915],[173.604,147.867]
    ring=[[174.362,148.206],[174.874,147.307],left,corner,right]
    west.update(shared_end=True,paving=[[*p,z] for p in ring],paving_center=fork,
                paving_sides=[1,4])
    west['rows']+=[
        section((176.222,147.973),(175.799,148.713),25.072),
        section((175.763,147.766),(175.334,148.520),25.118),
        section((175.320,147.535),(174.840,148.376),25.165),
        section(ring[1],ring[0],z),
        section((174.24,147.20),(173.92,147.76),z)]
    def cut_arm(arm,guide,lip,rows):
        arm.update(shared_start=True,rows=[section(*guide,z),section(*lip,z)]+rows,
                   estimated=True,source='field: N148/149 rail fork / GSI 2201 + hidden upper flights estimated')
        arm['steps']=sum(r[7] for r in arm['rows'])

    # Left of the stones there is a level path beside the house. Curve
    # into the old hill profile behind the house; no count visible here.
    tail=a['rows']
    end=next(i for i,row in enumerate(tail) if abs(row[2]-28.133)<.001)
    last=tail[end]
    center=np.mean(np.reshape(last[3:7],(2,2)),axis=0)
    controls=np.array([np.mean([left,corner],axis=0),[173.39,144.49],
                       center+[2.25,1.91],center])
    levels=[z]*6+[r[2] for r in tail[:end+1] if r[7]]
    bottom=[]
    for i,h in enumerate(levels,1):
        t=i/len(levels)
        p=np.array([(1-t)**3,3*t*(1-t)**2,3*t*t*(1-t),t**3])@controls
        v=np.array([(1-t)**2,2*t*(1-t),t*t])@np.diff(controls,axis=0)
        side=np.array([-v[1],v[0]])/np.linalg.norm(v)*np.interp(t,[0,.25,.7,1],[.427,.522,.678,.776])
        bottom.append(section(p+side,p-side,h,int(h>z)))
    bottom[-1]=section(last[3:5],last[5:7],last[2],1)
    cut_arm(a,[(174.40,147.45),(173.76,147.51)],[left,corner],bottom+tail[end+1:])
    for row in a['rows'][len(bottom)+2:-1]:
        row[:2]=np.round((np.asarray(row[3:5])+row[5:7])/2,3).tolist()
    # N149 h270 + h315 and N148 h315: a broad, chipped oblique foot,
    # seven distinct noses and a partial line below the foliage.
    tail=b['rows']
    front=[section((x,y),(u,v),h,1) for x,y,u,v,h in [
        (173.602,146.868,173.455,147.795,25.514),
        (173.329,146.668,173.155,147.668,25.648),
        (173.046,146.498,172.852,147.525,25.773),
        (172.882,146.417,172.671,147.408,25.916),
        (172.687,146.282,172.422,147.283,26.066),
        (172.411,146.148,172.086,147.124,26.192),
        (172.080,146.019,171.738,146.953,26.352),
        (171.737,145.852,171.452,146.673,26.550)]]
    front.append(section((171.32,145.681),(171.175,146.60),26.55))
    # The blind bend joins the previous profile beyond the tree.
    from shapely.geometry import LineString
    cap=tail[28]
    assert np.linalg.norm(np.subtract(cap[:2],[167.66,147.42]))<.04
    def turn(j,a,b):
        curve=np.array([front[-1][j:j+2],a,b,cap[j:j+2]])
        t=np.linspace(0,1,81)[:,None]
        points=np.hstack(((1-t)**3,3*t*(1-t)**2,3*t*t*(1-t),t**3))@curve
        line=LineString(points)
        return [line.interpolate(s,normalized=True).coords[0] for s in np.arange(1,16)/15]
    outside=turn(3,[169.69,145.19],[168.63,146.13])
    inside=turn(5,[169.88,146.35],[169.13,147.24])
    for a1,b1,lip in zip(outside,inside,[r for r in tail[11:29] if r[7]],strict=True):
        front.append(section(a1,b1,lip[2],1))
    for i,row in enumerate(tail[29:34],1):
        center=np.mean(np.reshape(row[3:7],(2,2)),axis=0)
        row[:2]=np.round(center+(np.array(row[:2])-center)*i/6,3).tolist()
    cut_arm(b,[(174.08,147.16),(174.08,147.80)],[corner,right],front+tail[29:])


def gym_alley(edges):
    """Side branch only. Leave both locked tile strips in place."""
    by={e['id']:e for e in edges}
    if 'LN059' not in by:return
    guide,alley=by['entry'],by['LN059']
    for r in guide['rows']:
        r[3:7]=[r[0],round(r[1]+.32,3),r[0],round(r[1]-.32,3)]
        r[8]=1
    guide.update(on_paving='tile-s',estimated=True,source='field: TilePath.gd route only')
    # The first five vertices follow the actual curb, including each change
    # in elevation. No new floor beneath the school passage.
    tile=by['tile-s']['rows'][-4:]+by['tile-n']['rows'][1:2]
    rim=[[*p[5:7],p[2]] for p in tile]+[[243.97,153.27,14.61],[243.97,152.03,14.61]]
    assert all(p[0]==243.5 for p in rim[:5])
    # U goes west along the mesh fence. V follows its uphill normal.
    # Use the photographed curb toe, not the top of the blockwork or
    # the slats leaning across the drainage channel. Metres conditional
    # on the earlier elevation samples and estimated camera height.
    from scipy.interpolate import PchipInterpolator
    profile=np.array([
        # U, southern walking edge, north stone foot, level
        (-.15,-1.227,.539,17.778),(.53,-1.323,.027,17.80),
        (1.45,-1.334,-.057,17.85),(2.52,-1.211,-.06,17.89),
        (3.47,-1.178,-.062,17.91),(4.52,-1.10,-.061,17.93),
        (5.56,-1.111,-.057,17.94),(6.5,-1.088,-.066,17.95),
        (7.49,-.949,.039,17.95),(8.47,-.854,.07,17.97),
        (9.42,-.851,.11,17.99),(10.5,-1.05,.149,18.01),
        (11.5,-1.177,.133,18.03),(12.52,-1.1,.026,18.05),
        (13.52,-1.012,.074,18.06),(14.5,-.94,.13,18.06),
        (15.55,-.937,.157,18.05),(16.5,-.854,.233,18.02),
        (17.47,-.86,.285,17.98),(18.5,-.895,.294,17.93),
        (19.5,-.923,.313,17.88),(20.55,-.91,.327,17.84),
        (21.5,-.835,.342,17.82),(22.5,-.805,.358,17.82),
        (23.45,-.777,.38,17.85),(24.17,-.811,.39,17.88),
        (24.58,-1.05,.39,17.89),(24.91,-1.326,.308,17.872),
        (25.18,-1.478,.124,17.85),(25.47,-1.518,-.369,17.837),
        (25.76,-1.524,-.54,17.816),(26.32,-1.501,-.452,17.77),
        (27.3,-1.432,-.275,17.689),(27.94,-1.478,-.43,17.584),
        (28.5,-1.757,-.723,17.497),(29.05,-2.064,-.918,17.418),
        (29.56,-2.203,-1.021,17.345),(30.48,-2.229,-1.196,17.24),
        (31.13,-2.322,-1.273,17.164),(32,-2.469,-1.377,17.07),
        (32.57,-2.53,-1.296,17.025),(33.06,-2.601,-1.344,16.98),
        (33.59,-2.733,-1.471,16.941),(34.46,-2.84,-1.628,16.874),
        (35.44,-2.964,-1.758,16.809),(36.03,-3.023,-1.811,16.769),
        (36.52,-3.061,-1.823,16.747),(37.47,-3.204,-1.896,16.691),
        (38.58,-3.369,-1.967,16.667),(39.19,-3.399,-1.992,16.661)])
    line=PchipInterpolator(profile[:,0],profile[:,1:],axis=0)
    def xy(u,v):
        return [284.26-.963*u-.2696*v,166.64-.2696*u+.963*v]
    upper=[]
    for a,b in zip(profile[:-1,0],profile[1:,0]):
        for u in np.linspace(a,b,int(np.ceil((b-a)/.41)),endpoint=False):
            s,n,z=line(u)
            upper.append(section(xy(u,s),xy(u,n),z))
    u,s,n,z=profile[-1]
    upper.append(section(xy(u,s),xy(u,n),z))
    # N136, ascending. The seam of the ramp and the stair is not at
    # a fixed fraction of the slab. Keep both corners on the tile lip.
    steps=[
        (243.97,152.03,243.97,153.27,14.784,.299),
        (244.362,152.003,244.179,153.385,14.945,.2992),
        (244.657,151.969,244.378,153.467,15.102,.2889),
        (244.93,152.042,244.65,153.554,15.273,.2946),
        (245.21,152.128,244.926,153.627,15.453,.3016),
        (245.47,152.212,245.192,153.68,15.592,.307),
        (245.725,152.311,245.455,153.745,15.77,.3127),
        (246.,152.414,245.72,153.821,15.976,.317),
        (246.262,152.542,245.986,153.882,16.163,.3295),
        (246.538,152.603,246.253,153.944,16.376,.327),
        (246.807,152.654,246.521,154.002,16.523,.3207),
        (247.076,152.708,246.789,154.059,16.661,.3171)]
    first=len(upper)
    fractions=[steps[-1][-1]]
    for j in range(len(steps)-1,-1,-1):
        x,y,u,v,_,f=steps[j]
        upper.append(section((x,y),(u,v),steps[j-1][4] if j else 14.61,1))
        fractions.append(f)
    last=len(upper)-1
    upper.append(section((243.4,152.35),(243.4,152.99),14.61))
    replace(alley,upper,'N117-N136 curb and 12 lips, ends behind fence and blur estimated')
    alley.update(shared_end=True,paving=rim,paving_center=[243.71,152.65,14.61],paving_sides=[4,6],
                 paved_strip=dict(first=first,last=last,side='right',fractions=fractions))
    for tag in ('rounded_corners','measured_sections','survey_sections'):alley.pop(tag,None)


def cemetery_ridge(g,nodes):
    """N026 to N019. The drainage covers cross an uninterrupted tiled path."""
    from arcade_end import junction
    by={e['id']:e for e in g.edges}
    if 'osm_403822728.0:0' not in by:return
    w,n,e,s,out=[by[k] for k in ('LN025','LN057','LN083','LN090','osm_403822728.0:0')]
    center=w['rows'][0][:3]
    assert e['nodes'][1]==s['nodes'][0]==n['nodes'][0]==w['nodes'][0]
    # North stairs are a side turn. The long landing and drain across
    # the east-west walk must not be buried under the downhill stair.
    ring=[[349.09,258.28],[350.92,258.65],[351.06,258.67],[351.24,257.30],
          [350.47,256.82],[349.35,257.05],[349.28,257.03],[349.12,258.26]]
    arm=junction(g,center,ring,'N025/026, GSI 2221, side stair lips estimated')
    arm(n,0,[section((349.02,258.64),(350.87,259.01),23.70,1)]+n['rows'][2:],n['nodes'][1])
    arm(s,4,s['rows'][1:],s['nodes'][1])
    arm(w,6,w['rows'][2:],w['nodes'][1])
    # Visible pavement is inside the GSI boundaries along the hedge.
    # Ease the two margins separately past the drain and temple entrance.
    cross=[
        (352.28,259.03,257.58,23.76),(353.82,259.51,258.0,24.04),
        (355.4,260.0,258.46,24.35),(357.6,260.69,259.11,24.79),
        (359.85,261.40,259.79,25.25),(360.31,261.54,259.94,25.33),
        (362.36,262.17,260.58,25.68),(364.05,262.67,261.02,25.94),
        (365.04,262.92,261.18,26.07),(365.93,263.06,261.24,26.18),
        (366.80,263.09,261.29,26.29),(367.45,263.04,261.32,26.36),
        (368.46,262.89,261.36,26.49),(370.00,262.64,261.13,26.72),
        (371.62,262.36,260.82,26.97),(372.10,262.22,260.73,27.06),
        (372.63,262.03,260.63,27.16),(373.62,261.84,260.46,27.30),
        (375.81,261.57,260.12,27.49),(377.49,261.43,259.99,27.61),
        (378.54,261.44,259.92,27.69),(379.22,261.51,259.93,27.73),
        (380.,261.61,260.00,27.77)]
    rows=[section((x,u),(x,l),z) for x,u,l,z in cross]
    rows[-1][:2]=[380.,260.862]
    end=e['nodes'][0]
    nodes[end][2]=rows[-1][2]
    arm(e,2,rows,end)
    e.update(kind='비탈',steps=0,source='field: N026/024/023/015/018/021 + GSI 2221, crest and hidden hedge estimated')
    e['flush_end']=out['flush_start']=True
    for edge in (w,out):
        for key in ('rounded_corners','survey_sections','measured_sections'):edge.pop(key,None)
    # Stay on the same course across x=380 instead of bending south
    # to an independent OSM sample and rising to a false local summit.
    east=[rows[-1].copy()]
    for x,u,l,h in [(380.91,261.75,260.09,27.80),(381.94,261.94,260.23,27.83),
                    (383.20,262.18,260.43,27.86),(385.64,262.61,260.83,27.93),
                    (388.21,263.03,261.23,28.02),(391.66,263.48,261.68,28.13),
                    (393.18,263.65,261.88,28.14)]:
        east.append(section((x,u),(x,l),h))
    out.update(rows=east+[r for r in out['rows'] if r[0]>394.0],
               source='field: N019/020/016, east_ridge + GSI 2221, eastern grade estimated',
               estimated=True)


def pass_walk(edges,nodes):
    """Turn the walking line inside the two diagonal cuts of LN148."""
    from shapely import LineString
    if 'LN148' not in edges:return
    lane=edges['LN148']
    def bend(left,right,start,stop,node):
        # The wall corners on both sides are surveyed. Subdivide their
        # straight edges and intersect the walking arc with each section.
        a,b,c=np.array([left[start][:2],left[-1][:2],right[stop][:2]])
        t=np.linspace(0,1,101)[:,None]
        arc=LineString((1-t)**2*a+2*t*(1-t)*b+t*t*c)
        def sample(rows,at_exit=False):
            out=[rows[0].copy()]
            for r,s in zip(rows,rows[1:]):
                count=int(np.ceil(np.linalg.norm(np.subtract(s[:2],r[:2]))/.32))
                for f in np.arange(1,count+1)/count:
                    row=np.round((1-f)*np.array(r[:7])+f*np.array(s[:7]),3).tolist()
                    hit=arc.intersection(LineString([row[3:5],row[5:7]]))
                    if at_exit and f==1 and s is rows[-1]:
                        row[:2]=s[:2]
                    else:
                        assert hit.geom_type=='Point' and not hit.is_empty
                        row[:2]=np.round(hit.coords[0],3).tolist()
                    out.append(row+[0,1])
            return out
        before=sample(left[start:])
        after=sample(right[:stop+1],at_exit=True)
        after[0][:2]=before[-1][:2]
        nodes[node][:2]=before[-1][:2]
        left[start:]=before
        right[:stop+1]=after
    west=edges['LN082']['rows'][::-1]
    bend(west,lane['rows'],-3,2,lane['nodes'][0])
    edges['LN082']['rows']=west[::-1]
    bend(lane['rows'],edges['LN126']['rows'],-3,4,lane['nodes'][1])


def shrine_toe(edges,nodes):
    """N010 h135/180 and N012 h225: short noses beside the level apron."""
    if 'LN041' not in edges:return
    stair,apron,down=(edges[k] for k in ('LN041','LN126','LN028'))
    n=stair['nodes'][1]
    assert n==apron['nodes'][1]==down['nodes'][1]
    # Ease into the short lower run from the longer treads above.
    # Both photo years show the last three edges turning by the patch.
    # Heights between the two known levels remain estimates.
    cuts=[
        (284.02,270.81,283.26,270.69,36.906),
        (284.11,270.31,283.34,270.14,36.810),
        (284.21,269.84,283.42,269.61,36.706),
        (284.31,269.44,283.49,269.19,36.595),
        (284.39,269.12,283.62,268.95,36.488),
        (284.56,268.84,283.80,268.70,36.390)]
    tip=[283.80,267.86,36.39]
    assert list(nodes[n])==tip
    stair['rows'][-5:]=[section((x,y),(u,v),z,1) for x,y,u,v,z in cuts]+[
        section((284.12,267.86),(283.48,267.86),36.39)]
    stair['steps']=sum(r[7] for r in stair['rows'])
    # The side of each low step also defines the edge of the bypass.
    i=next(i for i,r in enumerate(apron['rows']) if r[0]>283.0)
    apron['rows'][i:]=[
        section((283.49,269.19),(283.31,267.02),36.41),
        section((283.62,268.95),(283.55,267.02),36.39),
        section((283.80,268.70),(283.80,267.02),36.39)]
    for e in (stair,apron,down):
        e['source']+=' / N010 h135 + N012 h225, estimated apron tie'


def shrine_lower_fan():
    # Fan the lower flight to the south-east, bringing the inside
    # shoulder tangent to the upper step rather than leaving a V cut.
    # N012 h315: the upper flight runs beside the rail before
    # turning toward the second run. The drain is not a second path.
    # Use the 2221 notch (286.61,267.09) at the inside of the turn.
    turn=[
        (289.25,264.04,290.22,266.13,33.928,0),
        (288.75,264.09,290.08,266.13,33.94,0),
        (288.40,264.25,289.95,266.18,33.95,0),
        (288.17,264.49,289.72,266.39,34.11,1),
        (288.02,264.73,289.44,266.63,34.27,1),
        (287.87,264.97,289.16,266.85,34.44,1),
        (287.71,265.20,288.88,267.08,34.61,1),
        (287.54,265.43,288.60,267.30,34.77,1),
        (287.37,265.66,288.33,267.51,34.93,1),
        (287.21,265.91,288.04,267.72,35.08,1),
        (286.96,266.51,287.70,267.89,35.13,0),
        (286.81,266.82,287.39,267.98,35.155,0),
        (286.61,267.02,287.09,268.02,35.18,0)]
    # N012 h270/315: the stair occupies only the strip between
    # wall and rail. The paved shoulder at the top is wider.
    fan=[
        (286.33,267.12,286.79,268.04,35.33),
        (286.08,267.16,286.50,268.05,35.48),
        (285.84,267.19,286.21,268.05,35.63),
        (285.57,267.23,285.92,268.06,35.78),
        (285.30,267.26,285.62,268.07,35.94),
        (285.02,267.28,285.32,268.08,36.10),
        (284.76,267.27,285.04,268.10,36.25),
        (284.51,267.21,284.79,268.16,36.39)]
    strips=[section((x,y),(u,v),z,k) for x,y,u,v,z,k in turn]+[
        section((x,y),(u,v),z,1) for x,y,u,v,z in fan]+[
        section((284.43,267.18),(284.67,268.24),36.39),
        section((284.36,267.12),(284.60,268.36),36.39),
        section((284.30,267.05),(284.57,268.56),36.39),
        section((284.24,267.02),(284.56,268.84),36.39),
        section((283.80,267.02),(283.80,268.70),36.39)]
    # The wall stops at the foot of LN041. Continue across the
    # open paving without swerving towards the exposed wall end.
    for row,y in zip(strips[-6:-1],[267.70,267.71,267.72,267.73,267.74],strict=True):
        x0,y0,x1,y1=row[3:7]
        row[:2]=[round(x0+(y-y0)*(x1-x0)/(y1-y0),3),y]
    return strips
