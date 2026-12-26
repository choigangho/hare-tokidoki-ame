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
        ((148.17,154.95),(148.19,153.64),36.89),
        ((148.82,154.88),(148.86,153.69),36.74),
        ((149.06,154.70),(149.23,153.89),36.60),
        ((149.32,154.70),(149.48,153.85),36.46),
        ((149.52,154.68),(149.72,153.84),36.32),
        ((149.73,154.69),(150.01,153.84),36.17),
        ((149.96,154.68),(150.28,153.82),36.03),
        ((150.25,154.74),(150.56,153.77),35.90)]:
        rows.append(section(a,b,z,1))
    rows.append(section((151.14,154.95),(151.14,153.62),35.90,0,(151.14,154.4)))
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
    for w,a,b,h,z in [
        (64.19,85.66,65.04,85.64,33.47),
        (64.18,85.40,64.98,85.40,33.32),
        (64.15,85.09,65.00,85.08,33.13),
        (64.17,84.74,65.07,84.74,32.99),
        (64.26,84.46,65.13,84.46,32.81),
        (64.30,84.22,65.20,84.22,32.69),
        (64.34,83.98,65.26,83.97,32.56),
        (64.36,83.77,65.33,83.73,32.39),
        (64.37,83.53,65.35,83.44,32.20),
        (64.38,83.32,65.37,83.03,32.02),
        (64.31,83.13,65.45,82.61,31.82),
        (64.16,82.67,65.54,82.09,31.62),
        (64.01,82.35,65.30,81.61,31.422)]:
        rows.append(section((b,h),(w,a),z,1))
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
        ((96.86,168.81),(96.78,170.56),64.06),
        ((96.63,168.82),(96.54,170.57),64.21),
        ((96.38,168.84),(96.29,170.58),64.36),
        ((96.11,168.86),(96.05,170.59),64.51),
        ((95.82,168.91),(95.80,170.61),64.66),
        ((95.52,168.94),(95.55,170.62),64.80),
        ((94.56,168.98),(94.72,170.69),64.98),
        ((93.72,169.04),(94.02,170.77),65.14),
        ((92.64,169.18),(93.30,170.91),65.31)]:
        rows.append(section(south,north,z,1))
    rows[0]=section((97.81,168.44),(97.99,170.40),63.918,0,(97.9,169.42))
    rows.extend(west['rows'][10:])
    replace(west,rows,'N114 h135 + lane_net / DEM1')
    west['paved_strip']={'first':1,'last':9,'side':'right','fraction':.37}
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
