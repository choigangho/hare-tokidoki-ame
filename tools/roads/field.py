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
    """N276, N281. The sharp turn occurs at the foot, not across 13 equal treads."""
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
    rows.append(section((65.57,86.18),(64.17,86.18),33.62))
    # Cross sections descend, hence east endpoint first. Tilt of each lip
    # is independent. The bottom two treads wrap around the red marker.
    # Heights at the bottom of the vertical faces. In the frontal
    # view the lower lips are much thinner than the interval between
    # consecutive tops, especially at the wide outside of the turn.
    faces=[]
    for w,a,b,h,z,face in [
        (64.19,85.66,65.04,85.64,33.47,.15),
        (64.18,85.40,64.98,85.40,33.32,.15),
        (64.15,85.09,65.00,85.08,33.15,.17),
        (64.17,84.74,65.07,84.74,33.01,.12),
        (64.26,84.46,65.13,84.46,32.85,.14),
        (64.30,84.22,65.20,84.22,32.72,.09),
        (64.34,83.98,65.26,83.97,32.60,.09),
        (64.36,83.77,65.33,83.73,32.45,.11),
        (64.37,83.53,65.35,83.44,32.26,.14),
        (64.38,83.32,65.31,83.03,32.07,.13),
        (64.35,83.13,65.40,82.57,31.87,.15),
        (64.16,82.67,65.54,82.09,31.66,.16),
        (64.01,82.35,65.30,81.61,31.422,.17)]:
        rows.append(section((b,h),(w,a),z,1))
        faces.append(face)
    e['port_faces']=faces
    foot=(64.56,81.77)
    rows.append(section((65.21,81.40),(63.91,82.14),31.422,0,foot))
    g.nodes[foot]=g.nodes.pop((66.15,82.17))
    replace(e,rows,'N276 h135 / N281 h180 / port_steps + world_v11')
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

def bath_gate(g):
    """N202 rises west beside the lane. End on the landing outside the door."""
    edges={e['id']:e for e in g.edges}
    lane=edges['BathLane']
    rows=lane['rows']
    i=min(range(len(rows)),key=lambda i:abs(rows[i][0]-197.32))
    x,y,z=rows[i][:3]
    junction=g.node((x,y),z)[0]
    last=lane['nodes'][1]
    lane.update(rows=rows[:i+1],nodes=[lane['nodes'][0],junction])
    g.edges.append(dict(lane,id='bath-lower',rows=rows[i:],nodes=[junction,last]))
    # N202 h315 resolves the bottom two lips cropped in h270.
    # Follow the stone side independently from the narrow rail-side lane.
    gate=[section((x-.43,y),(x+.43,y),z),section((196.90,109.82),(197.73,109.85),z),
          section((196.77,109.98),(197.64,110.75),z)]
    for u,rail,wall,h in [
        (196.72,110.08,110.97,.119),(196.49,110.10,110.97,.239),
        (196.24,110.12,110.99,.351),(196.00,110.14,110.98,.476),
        (195.75,110.16,110.98,.596),(195.51,110.17,110.99,.710),
        (195.26,110.18,110.99,.831),(195.02,110.19,111.00,.952),
        (194.77,110.18,111.00,1.067),(194.53,110.17,111.01,1.189),
        (194.28,110.16,111.02,1.297),(194.03,110.15,111.02,1.417),
        (193.79,110.14,111.01,1.536),(193.54,110.12,111.00,1.651),
        (193.30,110.11,110.97,1.771),(193.05,110.10,110.95,1.882),
        (192.81,110.09,110.95,1.993),(192.56,110.08,110.95,2.114),
        (192.32,110.07,110.96,2.232),(192.07,110.06,111.00,2.348),
        (191.83,110.05,111.02,2.460)]:
        gate.append(section((u-.06 if u>196.6 else u,rail),(u,wall),z+h,1))
    gate.append(section((191.61,110.04),(191.54,111.02),z+2.46))
    stop=g.node(gate[-1][:2],gate[-1][2])[0]
    spur=dict(id='N202-door',nodes=[junction,stop],layer=0)
    replace(spur,gate,'N202 h315 + h270 projected lips / scale estimated / B2381–2383 clearance')
    g.edges.append(spur)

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


# Same local basis as BathLane.gd and terrain/story_bld.py.
def bath_xy(u,v):
    return np.array([184.+.95152*u+.30759*v,106.34+.30759*u-.95152*v])

def bath_outline(poly):
    from shapely.geometry import Polygon
    shape=Polygon(poly)
    for a,b,c,d in [(-7.46,.76,-2.76,.48),(-10.,-4.,-.32,5.)]:
        shape=shape.difference(Polygon([bath_xy(u,v) for u,v in [(a,c),(a,d),(b,d),(b,c)]]))
    return np.round(shape.exterior.coords,5).tolist()

def chimney(g):
    lane=next(e for e in g.edges if e['id']=='BathLane')
    old=lane['rows']
    # Main lane detours around the stair foot. Keep the adjoining survey ends.
    start=next(i for i,r in enumerate(old) if r[1]<104.2)
    finish=next(i for i,r in enumerate(old) if r[0]>184)
    approach=old[:start]
    approach.extend([section((175.10,103.59),(173.92,103.20),19.92),
                     section((175.40,103.39),(174.89,102.44),19.80)])
    for u,v,z,w in [(-8.84,.65,19.68,.45),(-7.56,.62,19.31,.46),
                    (-6.52,.57,19.01,.45),(-5.68,.55,18.76,.47),
                    (-4.6,.52,18.76,.47),(-3.95,.36,18.72,.44),
                    (-3.41,.12,18.68,.48)]:
        approach.append(section(bath_xy(u,v-w),bath_xy(u,v+w),z))
    fork=approach[-1]
    mid=g.node(fork[:2],fork[2])[0]
    upstream=lane['nodes'][0]
    lane['nodes'][0]=mid
    arm=dict(id='chimney',nodes=[upstream,mid],layer=0)
    replace(arm,approach,'BathLane.chimney_route + N216 h270 / BathSteps.lane_height')
    # The two surveyed GSI edges continue south past the turn and close
    # at y=99.52. Preserve this dead end independently of the new passage.
    turn=approach[start]
    corner=g.node(turn[:2],turn[2])[0]
    g.edges.append(dict(arm,id='chimney-in',nodes=[upstream,corner],rows=approach[:start+1]))
    g.edges.append(dict(arm,nodes=[corner,mid],rows=approach[start:]))
    tip=(175.54,99.52)
    # The game raises the entire rear access above the bare DEM terrace.
    # Anchor the relative centre profile at that turn, not at the base of
    # the retaining wall. The GSI end is above the steep drop to the south.
    from survey import terrain
    left=np.array([174.84,103.48])
    right=np.array([174.18,103.31])
    t=np.array([0,.18,.37,.56,.74,.86,.94,1.])
    xy=np.array(turn[:2])+t[:,None]*(np.array(tip)-turn[:2])
    h=terrain(*xy.T)
    # South of y=100 the DEM blends the closed terrace with the drop
    # beyond it. Continue the last metre of terrace grade to the cap.
    rear,last=3,5  # y=101.225 and 100.062
    slope=(h[last]-h[rear])/(t[last]-t[rear])
    h[last+1:]=h[last]+slope*(t[last+1:]-t[last])
    heights=turn[2]+h-h[0]
    end=g.node(tip,round(heights[-1],3))[0]
    spur=dict(id='chimney-stop',nodes=[corner,end],layer=0)
    strip=[section(left+f*([175.85,99.65]-left),right+f*([175.23,99.39]-right),z,0,p)
           for f,z,p in zip(t,heights,xy)]
    replace(spur,strip,'GSI 2201 closed end / relative DEM1 tied to BathLane')
    g.edges.append(spur)
    start_rows=[fork]
    for u,z in [(-2.9,18.63),(-1.8,18.55),(-.7,18.41),(0,18.30)]:
        start_rows.append(section(bath_xy(u,-.43),bath_xy(u,.54),z))
    for r in old[finish:]:
        r[2]=round(float(np.interp(r[0],[184,190.96,194,old[-1][0]],[18.30,17.48,16.95,old[-1][2]])),3)
    replace(lane,start_rows+old[finish:],lane['source'].removeprefix('field: '))
    # Door on the east arm is closed. No route through either building.
    common=section(bath_xy(-3.89,-.75),bath_xy(-2.97,-.75),18.68)
    branch=g.node(common[:2],common[2])[0]
    g.edges.append(dict(id='N216-apron',nodes=[mid,branch],layer=0,steps=0,kind='골목',
                        source='field: N216 stair foot',estimated=True,
                        rows=[section(bath_xy(-3.89,.12),bath_xy(-2.93,.12),18.68),common]))
    for name,sign,ds,heights in [
        ('west',-1,[.55,.81,1.07,1.33,1.58,1.82,2.06,2.29,2.52,2.75,2.97,3.18],
         [.18,.37,.55,.73,.92,1.10,1.28,1.47,1.65,1.83,2.02,2.196]),
        ('east',1,[.48,.74,1.01,1.27,1.53,1.79,2.05,2.31,2.56,2.81,3.06,3.31,3.56],
         [.17,.34,.51,.68,.85,1.02,1.20,1.37,1.54,1.71,1.88,2.06,2.232])]:
        v=-.75
        rows=[section(bath_xy(-3.43,v-sign*.44),bath_xy(-3.43,v+sign*.44),18.68)]
        for d,h in zip(ds,heights):
            u=-3.43+sign*d
            if sign<0:
                v,w,skew=np.interp(d,[.55,1.58,3.18],[-.79,-.86,-.83]),.505,.05
            else:
                v,w,skew=np.interp(d,[.48,1.27,3.56],[-1.04,-1.34,-1.42]),.51,-.04
            rows.append(section(bath_xy(u+skew,v-sign*w),bath_xy(u-skew,v+sign*w),18.68+h,1))
        u+=sign*.52
        rows.append(section(bath_xy(u,v-sign*w),bath_xy(u,v+sign*w),18.68+heights[-1]))
        stop=g.node(rows[-1][:2],rows[-1][2])[0]
        spur=dict(id='N216-'+name,nodes=[branch,stop],layer=0)
        replace(spur,rows,'N216 h270/h045 + BathSteps.gd / '+name)
        g.edges.append(spur)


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
    from locked import constants
    from flights import lanes
    e={a['id']:a for a in g.edges}
    stairs=e['LN039']
    old=np.array(stairs['rows'])
    foot=constants('grove_steps',{'FOOT','HEAD','SOUTH','NORTH','COUNT','TERRACE_Z'})
    # The old snap line ran through the bottom flight. Walk over the tile
    # approach only once, then leave its west lip for the bottom riser.
    idx=g.nodes.pop(tuple(old[0,:2]))[0]
    g.nodes[239.20,132.41]=[idx,11.375]
    joint=e['join15']
    assert joint['nodes']==[idx,e['tile-s']['nodes'][0]]
    joint['rows']=[section((239.38,132.64),(239.02,132.18),11.375),
                   section((240.58,131.83),(240.22,131.37),11.26)]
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
    # Fan from the edge of the first tread to the actual west boundary
    # of the locked tile lane, including its intermediate break points.
    tile=e['tile-s']['rows']
    joint['apron']=[[239.20,131.60,11.26],[239.20,134.62,11.375]]
    for r in reversed(tile[1:4]):
        if r[1]>134.62:
            f=(134.62-tile[2][1])/(r[1]-tile[2][1])
            joint['apron'].append([tile[2][3]+f*(r[3]-tile[2][3]),134.62,
                                   tile[2][2]+f*(r[2]-tile[2][2])])
        else:joint['apron'].append([r[3],r[4],r[2]])
    rows=[section((239.20,130.2),(239.20,134.62),11.375)]
    run=(foot['FOOT']-foot['HEAD'])/foot['COUNT']
    for i,z in enumerate(np.linspace(11.56,foot['TERRACE_Z']-.01,foot['COUNT'])):
        x=foot['FOOT']-.05-run*i
        rows.append(section((x,foot['SOUTH']),(x,foot['NORTH']),z,1))
    rows.extend([section((233.54,130.5),(233.54,134.79),13.93),
                 section((231.75,130.5),(232.36,135.55),13.93),
                 section((230.49,131.95),(231.25,136.01),14.30)])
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
    replace(stairs,rows,'N179/189 + grove_steps + world_v11 LN039 / GSI')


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
    from locked import constants
    b=constants('bamboo_turn',{'CLIMB','LOW','HIGH','SOUTH'})
    s=constants('stone_ridge',{'CLIMB','LOW','HIGH','WAY','COUNT','RISER','RAMP'})
    by={e['id']:e for e in g.edges}
    c=(46.15,222.42)
    z=84.12
    node=g.nodes[c][0]
    g.nodes[c]=[node,z]
    # BambooTurn WEST covers part of the hillside. The rail and post
    # frame a much narrower stair at N048 h000; use the GSI stair width.
    ring=[(44.55,219.49),(43.84,221.24),(43.46,222.33),
          (44.69,222.89),(47.46,222.20),b['SOUTH'][1],b['SOUTH'][0],(46.5,219.2)]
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
    west.append(section((44.34,219.47),(43.65,221.18),84.05))
    for i in range(1,24):
        t=i/23
        l=np.array((44.34,219.47))*(1-t)+np.array((38.12,219.47))*t
        r=np.array((43.65,221.18))*(1-t)+np.array((38.12,221.0))*t
        west.append(section(l,r,84.05+(end[2]-84.05)*t,1))
    west.append(section(end[5:7],end[3:5],end[2]))
    replace(by['LN040'],west,'N048 h000 / GSI 2221 / lower treads estimated')
    sea=mouth('LN095',5)
    sea.append(section((49.89,220.19),(47.69,218.22),83.95))
    source=by['LN095']['rows']
    cutoff=max(i for i,r in enumerate(source) if r[0]>=49.38)
    for i in range(cutoff,-1,-1):
        r=source[i]
        sea.append(section(r[5:7],r[3:5],r[2],source[i+1][7],center=r[:2]))
    replace(by['LN095'],sea,'N048 h270 / bamboo_turn.SOUTH + lane_net / lower grade estimated')

    def flight(rows,ref,weights):
        boundary=np.array(ref['CLIMB'])
        run=np.r_[0,np.linalg.norm(np.diff(boundary.mean(axis=1),axis=0),axis=1).cumsum()]
        for k,t in enumerate(np.cumsum(weights)/sum(weights),1):
            pair=[[np.interp(t*run[-1],run,side) for side in bank] for bank in boundary.transpose(1,2,0)]
            rows.append(section(*pair,ref['LOW']+(ref['HIGH']-ref['LOW'])*k/len(weights),1))
        return dict(first=len(rows)-len(weights),last=len(rows)-1,side='left',fraction=s['RAMP'])

    east=by['LN058']
    lower=mouth('LN058',3)
    east.update(junction=ring,open_sides=[0,3,5])
    # N048 h180: the first lip rises to the right in the image,
    # the second is nearly level, the third falls to the right. The
    # right tips bunch up at the post as the left bank swings out.
    lower.extend([section((44.73,223.20),(47.51,222.76),84.26,1),
                  section((44.92,224.29),(47.59,222.98),b['LOW'],1)])
    # N045 h000 p-25: pixel rows of the thirteen visible lips on the
    # stepped half. Project onto the common incline using the near/far
    # apparent tread widths (~320/130 px); do not extend that perspective
    # into the fan below the first readable nose.
    y=np.array([600,525,468,418,365,327,288,256,233,210,185,168,150])
    u=(y[0]-y)/(y[0]-y[-1])
    t=u/(u+(320/130)*(1-u))
    # Back-project the visible left ends onto each nose. The lip above
    # the patched tread is partly obscured, so use its neighbours too.
    strip=dict(first=2,last=20,side='left',fractions=[
        .39,.39,.434,.419,.402,.438,.425,
        .37,.35,.34,.34,.35,.37,.37,.38,.37,.37,.35,.34,.32])
    for left,right,z in [
        ((45.45,224.96),(47.72,223.08),84.65),
        ((46.25,225.41),(48.10,223.39),84.86),
        ((46.81,225.78),(48.55,223.60),85.07),
        ((47.22,226.01),(48.95,223.79),85.28),
        ((47.62,226.23),(49.30,223.98),85.494)]:
        lower.append(section(left,right,z,1))
    # The two margins converge differently at the foot. The section
    # heights are constrained by both landings, not measured risers.
    first=lower[-1]
    banks=np.array([[first[3:5],first[5:7]],
                    [[48.38,226.65],[49.96,224.27]],
                    [[49.60,227.50],[50.9,224.60]],b['CLIMB'][-1]])
    from scipy.interpolate import PchipInterpolator
    edge=PchipInterpolator([0,.174,.443,1],banks)
    for k,f in enumerate(t[1:],1):
        z=first[2]+(b['HIGH']-first[2])*(.6*k/(len(t)-1)+.4*f)
        # N045: midway up, the ramp-side tips are lower in the frame
        # than a transverse cut predicts. Keep the rail-side stations.
        lag=np.interp(f,[0,.14,.38,.58,.81,1],[0,.012,.036,.033,.015,0])
        lower.append(section(edge(f-lag)[0],edge(f)[1],z,1))
    east['paved_strip']=strip
    lower.extend(section(*p) for p in s['WAY'])
    lower.extend([section((72.29,234.15),(75.28,231.60),92.65),
                  section((72.38,234.95),(75.98,234.64),92.73),
                  section(*s['CLIMB'][0],s['LOW'])])
    tie=g.node(lower[-1][:2],s['LOW'])[0]
    upper=dict(id='stone-ridge',nodes=[tie,east['nodes'][1]],layer=0,keep_sections=True)
    east['nodes'][1]=tie
    replace(east,lower,'N048 h180 / N045 h000 / N043 h225 / bamboo_turn + stone_ridge.WAY')
    hill=[lower[-1]]
    upper['paved_strip']=flight(hill,s,np.ones(s['COUNT']))
    hill.append(section((74.247,255.323),(77.597,251.973),100.666,center=(75.9,253.67)))
    replace(upper,hill,'N042 h000 / stone_ridge.CLIMB / upper tie-in estimated')
    for e in (east,upper):e['paved_strip']['riser']=s['RISER']
    # N048 h180 -25: the exposed lips on the cracked fan are much
    # lower than the total climb. Preserve the slope between noses.
    # N045 h000 -25 at x340: convert the visible face, not the spacing
    # of successive tops, using its depth on the projected section.
    faces=[0.0]*len(lower)
    faces[2:8]=[.14,.069,.071,.105,.106,.08]
    faces[8:21]=[.065,.082,.100,.101,.111,.112,.118,.132,.137,.119,.140,.159,s['RISER']]
    east.update(riser_m=faces,source=east['source']+' / N048 and N045 projected face heights estimated')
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
    replace(ridge,rows,'N048 h270 / bamboo_turn.SOUTH to VineLane / middle grade estimated')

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
        replace(stair,rows,'OSM '+key+' covered steps / split, count, widths and levels estimated')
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
    west.append(section((190.21,154.54),(190.21,150.896),height(190.21)))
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
          e[5:7]+[e[2]],e[3:5]+[e[2]],[191.83,154.47,21.76]]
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


def bath_mouths(edges):
    """N202 door landing and N203 fork, either side of the red house."""
    by={e['id']:e for e in edges}
    if 'bath-lower' not in by:return
    lane,gate,low,out,north,south=[by[k] for k in
        ('BathLane','N202-door','bath-lower','bath-exit','road45:0','road45:1')]

    def trim(e,start=None,end=None):
        r=e['rows']
        rows=r[slice(start,end)]
        if start is not None:
            rows.insert(0,r[0])
            e['shared_start']=True
        if end is not None:
            rows.append(r[-1])
            e['shared_end']=True
        e.update(rows=rows,estimated=True)
        for key in ('rounded_corners','survey_sections','measured_sections'):
            e.pop(key,None)

    def patch(owner,hub,lips):
        ring=[]
        for row,outward in lips:
            a,b=row[3:5]+[row[2]],row[5:7]+[row[2]]
            ring.extend([b,a] if outward else [a,b])
        owner.update(paving_center=hub[:3],paving=ring,paving_sides=[1,3,5])

    # Keep the first oblique riser intact. Stop paving the walk under
    # the stair landing; it drains east toward the narrower lane.
    trim(lane,end=-3)
    # N202 h270: the drain is nearly straight at the entry. The
    # stair-side wall recedes independently; N208 looks back along
    # the same narrow strip past the blue roof.
    from scipy.interpolate import PchipInterpolator
    stone=PchipInterpolator([188.434,189.72,191.51,193.27,194.89,196.1],
                            [108.507,108.795,109.104,109.40,109.61,109.75])
    drain=PchipInterpolator([188.767,190.04,191.70,193.46,194.97,195.928],
                            [107.471,107.915,108.32,108.60,108.724,108.74])
    for r in lane['rows'][:-1]:
        if r[3]<=188.434:continue
        r[:]=section((r[3],float(stone(r[3]))),(r[5],float(drain(r[5]))),r[2],r[7])
    lane['source']+=' / N202 h270 and N208 drain and wall, width estimated'
    trim(gate,start=4)
    gate['rows'][1]=section((196.98,109.91),(197.74,110.1),16.308)
    trim(low,start=6)
    patch(gate,gate['rows'][0],[(lane['rows'][-2],False),(low['rows'][1],True),(gate['rows'][1],True)])

    # N201: the stone side turns first, then the gutter beside the house.
    # The x=200 cut lies within the bend, not at either tangent.
    throat=section((199.87,109.785),(200.13,108.995),16.04,center=(200,109.39))
    low['rows'][-2:]=[section((199.46,109.75),(199.51,108.91),16.104),throat]
    # Keep the stone side straight a little longer past the red drain.
    # From N201 the opposite junction is partly screened by the bend.
    out['rows'][:8]=[throat,section((200.12,109.844),(200.52,109.068),15.957),
                    section((200.33,109.972),(200.92,109.235),15.864),
                    section((200.513,110.195),(201.24,109.493),15.778),
                    section((200.68,110.483),(201.45,109.803),15.66),
                    section((200.80,110.701),(201.60,110.017),15.56),
                    section((200.927,110.930),(201.748,110.308),15.38)]
    low['source']=out['source']='field: N200/201 red house and stone bend, footprint clearance / estimated grade'

    # N203: the alley joins the continuous north-south slope. Preserve
    # the two lower lips seen from N204/206, beyond this opening.
    trim(out,end=-8)
    trim(north,end=-2)
    trim(south,start=5)
    # Spread the drop over the approach: otherwise two adjacent
    # gutter ends diverge by nearly half a metre at the red corner.
    # Ease the two banks through the bend without rounding either
    # shared mouth. The following distance profile sets the elevation.
    controls=np.asarray(out['rows'][:-1])[:,3:7]
    cuts=[]
    for a,b in zip(controls,controls[1:]):
        for t in (.25,.75):
            p=a+t*(b-a)
            cuts.append(section(p[:2],p[2:],0))
    out['rows'][1:-2]=cuts[1:-1]
    approach=out['rows'][:-1]
    # In N201 h090 and N203 h270, the strip between the red drain and
    # stone toe stays narrow beyond the first tangent. Keep the drain
    # against the house. Do not move the shared mouths at either end.
    lengths=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.array(approach)[:,3:5],axis=0),axis=1))]
    inset=PchipInterpolator([0,.25,.86,1.45,2.15,lengths[-1]],
                            [0,.026,.135,.177,.140,0])
    for row,t in zip(approach[1:-1],lengths[1:-1]):
        a,b=np.array(row[3:5]),np.array(row[5:7])
        row[:]=section(a+inset(t)*(b-a)/np.linalg.norm(b-a),b,row[2])
    distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.array(approach)[:,:2],axis=0),axis=1))]
    for r,s in zip(approach,distance):
        r[2]=round(float(np.interp(s,[0,.68,1.9,distance[-1]],[16.04,15.825,15.335,14.90])),3)
    for r,z in zip(south['rows'][1:5],[14.693,14.652,14.607,14.561]):
        r[2]=z
    patch(out,out['rows'][-1],[(out['rows'][-2],False),(south['rows'][1],True),(north['rows'][-2],False)])

    # N203/204: the gutter turns past the red corner, while the
    # opposite side opens out by the pole. Follow the two bearings
    # independently. Keep new vertices on the existing sloping planes.
    ring=out['paving']
    def return_edge(i,control):
        return graded_return(ring,out['paving_center'],i,control)
    # Break the pole-side grade at the landing before the lower flight.
    out['paving']=ring[:2]+return_edge(1,(202.777,111.387))+ring[2:4]+[[203.76,112.50,14.76]]+ring[4:]+return_edge(5,(202.145,112.303))
    out['paving_sides']=[1,2,3,4,5,7,8,10,11,12,13,14]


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
    hub=east['rows'][0][:3]
    # Skew the lips at the inside corner. Perpendicular cuts would put
    # both the north and east drops into one narrow triangle by the fence.
    n=section((179.30,154.35),(176.60,152.9),24.90)
    upper=[r for r in rise['rows'] if r[1]>156.9]
    rise['rows']=upper+[section((179.23,155.76),(176.43,155.03),25.17),n,
        section((178.29,149.92),(177.65,149.92),hub[2])]
    rise['shared_end']=True
    lower=[r for r in east['rows'] if r[0]>185.8]
    east['rows']=[section((177.86,150.22),(178.08,149.62),hub[2]),
                  section((181.60,152.96),(180.85,149.87),24.16),
                  section((182.9,153.27),(182.54,150.41),23.78),
                  section((184.20,153.59),(184.20,150.80),23.39)]+lower
    east['shared_start']=True
    west['rows']=[section((178.22,149.72),(177.72,150.12),hub[2]),
                  section((176.96,147.65),(175.71,149.03),24.725)]
    west['shared_start']=True
    e,w=east['rows'][1],west['rows'][1]
    # From the north lip turn clockwise past the fence, then follow
    # the GSI parking edge back to the lane at the blue sheet.
    ring=[n[3:5]+[n[2]],[179.38,152.46,24.625],e[3:5]+[e[2]],e[5:7]+[e[2]],
          [179.78,149.52,24.24],w[3:5]+[w[2]],w[5:7]+[w[2]],
          [176.82,150.23,24.72],n[5:7]+[n[2]]]
    rise.update(paving=ring,paving_center=hub,paving_sides=[0,1,3,4,6,7])
    for arm in (rise,east,west):
        arm.update(estimated=True,source='field: N149 / GSI 2201 + lanes_l2 road40/41, fork crossfall estimated')
        for tag in ('rounded_corners','measured_sections','survey_sections'):arm.pop(tag,None)

    # N148 h315 / N149 h270. A single narrow approach along the railing.
    # GSI encloses the house entrance and the two stair mouths together.
    # Keep the first full tread beyond the shared turning space.
    a,b=by['R41a'],by['R41b']
    z=nodes[west['nodes'][1]][2]
    corner=[173.51,144.89]
    left=[174.36,143.96]
    right=[173.58,146.21]
    ring=[[174.28,146.72],[175.52,145.48],left,corner,right]
    west.update(shared_end=True,paving=[[*p,z] for p in ring],paving_center=[174.1,145.17,z],
                paving_sides=[1,4])
    # The throat follows the blue sheet on the uphill side.
    west['rows']+=[
        section((176.38,146.81),(175.25,147.74),24.94),
        section((175.96,146.15),(174.79,147.20),25.09),
        section(ring[1],ring[0],z),
        section((174.35,144.97),(173.85,145.37),z)]
    def cut_arm(arm,guide,lip,rows):
        arm.update(shared_start=True,rows=[section(*guide,z),section(*lip,z)]+rows,
                   estimated=True,source='field: N148/149 rail fork / GSI 2201 + estimated flights')
        arm['steps']=sum(r[7] for r in arm['rows'])
    # The southern opening is behind the small house. Its upper flight
    # follows the existing DEM profile; the lower run is not visible.
    tail=a['rows']
    bottom=[section((174.12,143.77),(173.36,144.69),z)]
    target=tail[14]
    for i,row in enumerate(r for r in tail[:15] if r[7]):
        c=np.array(bottom[0][3:7])+(np.array(target[3:7])-bottom[0][3:7])*(i+1)/10
        bottom.append(section(c[:2],c[2:],row[2],1))
    cut_arm(a,[(174.31,144.93),(173.89,145.41)],[left,corner],bottom+tail[15:])
    # The old centreline ran within 16 cm of the edge behind the
    # house, kicking sideways at the join. Keep both surveyed margins.
    for row in a['rows'][len(bottom)+2:-1]:
        row[:2]=np.round((np.asarray(row[3:5])+row[5:7])/2,3).tolist()
    # Track the oblique foot beside the wall, leaving a longer tread at
    # the tree after the first eight visible rises. The upper bend is hidden.
    tail=b['rows']
    front=[section((173.31,144.90),(173.34,146.16),z)]
    for x,y,u,v,h in [
        (173.08,144.92,173.04,146.14,25.38),(172.80,144.94,172.76,146.12,25.54),
        (172.53,144.97,172.50,146.10,25.71),(172.25,145.00,172.24,146.10,25.87),
        (171.99,145.04,171.98,146.12,26.03),(171.72,145.06,171.73,146.14,26.19),
        (171.45,145.08,171.48,146.16,26.34),(171.20,145.10,171.24,146.18,26.49)]:
        front.append(section((x,y),(u,v),h,1))
    front.append(section((170.74,145.13),(170.89,146.22),26.49))
    # The house hides the bend. Keep the eight exposed noses, then use
    # the full length to the upper shelf rather than compressing thirteen
    # lips into the first 1.8 m of the inside turn.
    from shapely.geometry import LineString
    cap=tail[28]
    assert np.linalg.norm(np.subtract(cap[:2],[167.66,147.42]))<.04
    def turn(j,a,b):
        curve=np.array([front[-1][j:j+2],a,b,cap[j:j+2]])
        t=np.linspace(0,1,81)[:,None]
        points=np.hstack(((1-t)**3,3*t*(1-t)**2,3*t*t*(1-t),t**3))@curve
        line=LineString(points)
        return [line.interpolate(s,normalized=True).coords[0] for s in np.arange(1,16)/15]
    outside=turn(3,[169.49,145.17],[168.55,146.18])
    inside=turn(5,[170.03,146.34],[169.48,147.31])
    for a1,b1,lip in zip(outside,inside,[r for r in tail[11:29] if r[7]],strict=True):
        front.append(section(a1,b1,lip[2],1))
    for i,row in enumerate(tail[29:34],1):
        center=np.mean(np.reshape(row[3:7],(2,2)),axis=0)
        row[:2]=np.round(center+(np.array(row[:2])-center)*i/6,3).tolist()
    cut_arm(b,[(174.1,144.85),(174.1,145.49)],[corner,right],front+tail[29:])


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
    # Downhill order. N139 h045 and N138 h045 show a scored ramp along
    # the school wall. Two worn bands at the doorway are shallow breaks.
    upper=[r for r in alley['rows'] if r[0]>=258.5]
    for r in upper:
        if r[0]<260:r[2]=round(float(np.interp(r[0],[258.5,260],[17.73,17.91])),3)
    for x,s,n,z in [(257.82,157.69,158.73,17.63),(257.30,157.40,158.54,17.53),
                    (256.57,157.03,158.22,17.40),(255.62,156.6,157.82,17.25),
                    (254.64,156.18,157.4,17.09),(253.75,155.79,157.02,16.96),
                    (252.6,155.30,156.53,16.83),(251.4,154.78,156.02,16.70),
                    (250.17,154.27,155.50,16.58),(249.61,154.03,155.27,16.55),
                    (249.16,153.84,155.08,16.49),(248.72,153.65,154.9,16.44),
                    (247.6,153.16,154.41,16.42)]:
        z+=np.interp(x,[247.6,250.17,253.75,256.57],[.20,.19,.10,0])
        upper.append(section((x+.22,s),(x-.22,n),round(z,3)))
    # N136 h090/h135: narrow ramp on the north side, steps tight against
    # the house. The count and run are estimates, not the locked eight steps.
    front=[(247.26,153.01,154.27),(246.99,152.89,154.15),
           (246.72,152.77,154.03),(246.45,152.65,153.92),
           (246.18,152.54,153.81),(245.90,152.43,153.70),
           (245.62,152.32,153.59),(245.34,152.23,153.49),
           (245.06,152.15,153.42),(244.76,152.09,153.36),
           (244.48,152.05,153.32),(244.21,152.03,153.29),
           (243.97,152.03,153.27)]
    first=len(upper)+1
    for i,(x,s,n) in enumerate(front):
        skew=np.interp(x,[243.97,244.76,245.90,247.26],[0,.065,.17,.22])
        upper.append(section((x+skew,s),(x-skew,n),14.61,int(i>0)))
    # At the strip boundary read the twelve noses from top to bottom.
    # Back-project relative levels, constraining the full rise to 2 m
    # because camera height and the top two obscured lips are uncertain.
    uv=np.asarray(upper[-12:])
    axis=np.radians(86)
    fraction=.32
    depth=(fraction*uv[:,3:5]+(1-fraction)*uv[:,5:7]-[241.64,153.15])@[np.sin(axis),np.cos(axis)]
    image_y=np.array([299,307,319,335,350,370,389,407,435,467,503,544])
    dz=depth*(320-image_y)/320
    levels=14.77+(dz-dz[-1])*(16.61-14.77)/(dz[0]-dz[-1])
    for row,level in zip(upper[-13:-1],levels):row[2]=round(float(level),3)
    last=len(upper)-1
    upper.append(section((243.4,152.35),(243.4,152.99),14.61))
    replace(alley,upper,'N136 h090/135 / N139 / N138 / GSI 2221, lower risers estimated')
    alley.update(shared_end=True,paving=rim,paving_center=[243.71,152.65,14.61],paving_sides=[4,6],
                 paved_strip=dict(first=first,last=last,side='right',fraction=fraction))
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
