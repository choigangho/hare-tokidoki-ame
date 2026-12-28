"""N098 in the corrected WestViews frame; see main's school_turn.py."""
import numpy as np
from arcade_end import junction, reverse
from field import section, replace


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'road15:school' not in by:return
    road,lower,side,upper,door,west,south,tail=[by[k] for k in
        ('road15:school','LN114-lower','join18','LN114','LN042','LN053-outer','road40:1','road40:0')]
    g.edges.remove(by['road15:0'])
    g.omit.append(['road15:0','N098 양쪽 계단과 운동장 입구의 공통 포장으로 통합'])
    source='N098 h090/180/225/270, WestViews and school_turn / margins estimated'
    # The two mouths are separated by the retaining corner. H225:
    # the long flight enters at an angle to the field lane.
    foot=junction(g,[174.80,182.10,27.80],[
        [174.74,183.41],[177.18,183.38],[177.22,180.12],[174.28,179.48],
        [174.13,180.59],[173.41,181.50],[172.99,182.10],[174.31,182.82]],source)
    street=[section((174.64,184.27),(177.32,184.13),27.78),
            section((174.46,185.21),(177.39,185.10),27.76),
            section((174.23,186.32),(177.43,186.22),27.73),
            section((174.26,187.62),(177.47,187.55),27.69)]
    foot(road,0,street+[r for r in road['rows'] if r[1]>188.20],road['nodes'][1])
    seam=section((175.04,176.79),(178.07,177.44),27.28)
    tail['rows']=[r for r in tail['rows'] if r[1]<173.4]+[
        section((175.28,174.40),(178.50,174.68),27.22),
        section((175.19,175.64),(178.33,176.08),27.25),seam]
    tail['nodes'][1]=g.node(seam[:2],seam[2])[0]
    foot(south,2,[section((177.54,179.23),(174.58,178.69),27.60),
                  section((177.86,178.34),(174.86,177.77),27.42),
                  reverse(seam)],tail['nodes'][1])
    # At the white house the short stair points SW, with an extra
    # deep tread at the change of pitch. Match the previous LN053 run
    # before it reaches the house, keeping its earlier steps intact.
    outer=[r for r in west['rows'] if r[0]<166.9]
    # N098: keep the DEM1 crest and the stair landing fixed. At the
    # tight return only 16 cm of run remains on the inside, so carry
    # more of the descent on the straight approach by the white house.
    for a,b,c,d,h in [(166.34,180.53,167.44,179.17,30.61),
                      (166.88,180.79,167.61,179.24,30.58),
                      (167.46,180.70,167.79,179.19,30.53),
                      (168.01,180.35,168.00,178.98,30.46),
                      (168.50,179.92,168.24,178.64,30.354),
                      (168.90,179.56,168.64,178.34,30.155),
                      (169.24,179.36,169.14,178.21,30.00),
                      (169.51,179.31,169.62,178.23,29.884),
                      (169.74,179.36,170.11,178.43,29.782),
                      (170.02,179.54,170.49,178.68,29.636),
                      (170.35,179.78,170.82,178.92,29.46),
                      (170.67,180.03,171.12,179.14,29.34)]:
        outer.append(section((a,b),(c,d),h))
    tip=section((170.96,180.22),(171.37,179.30),29.28)
    west['nodes'][1]=g.node(tip[:2],tip[2])[0]
    replace(west,outer+[tip],'LN053 / N098 h090 upper slope, grade estimated')
    west['keep_sections']=True
    # H090 and H135 looking down: six exposed noses, a broad tread at
    # the end of the metal sheet, then two short lips before the bend.
    run=[]
    for a,b,c,d,h in [(173.85,180.46,173.15,181.40,27.96),
                      (173.59,180.35,172.98,181.28,28.15),
                      (173.36,180.27,172.79,181.17,28.32),
                      (173.12,180.17,172.57,181.03,28.50),
                      (172.83,180.05,172.35,180.91,28.69),
                      (172.47,179.90,172.08,180.78,28.88),
                      (171.88,179.52,171.42,180.50,29.09),
                      (171.61,179.39,171.18,180.36,29.28)]:
        run.append(section((a,b),(c,d),h,1))
    foot(side,4,run+[reverse(tip)],west['nodes'][1])
    side.update(steps=len(run),source='field: N098 h090/135 side stair / heights estimated')
    # Follow the surveyed 151.3 degree descending axis above the bend.
    # The door is on the outside of the landing, not across the flight.
    axis=np.deg2rad(151.3)
    down=np.array([np.sin(axis),np.cos(axis)])
    across=np.array([-down[1],down[0]])
    def cut(s,l,r,h,step):
        p=np.array([168.85,190.95])+down*s*1.055
        return section(p+across*l,p+across*r,h,step)
    high=[upper['rows'][0]]
    for i in range(12):
        f=i/11
        high.append(cut(2.95*f,.72+.26*f,-.50-.23*f,33.55-2.422*(i+1)/12,1))
    lip=cut(3.15,.99,-.73,31.128,0)
    high.append(lip)
    at=g.node(lip[:2],lip[2])[0]
    upper['nodes'][1]=at
    replace(upper,high,source)
    run=[]
    for a,b,c,d,h,step in [
            (172.85,182.42,174.36,183.19,27.98,1),
            (172.69,182.72,174.37,183.60,28.16,1),
            (172.55,183.02,174.32,183.94,28.34,1),
            (172.41,183.34,174.21,184.17,28.53,1),
            (172.28,183.66,174.10,184.42,28.71,1),
            (171.84,184.69,173.57,185.68,28.97,0),
            (171.64,184.87,173.42,185.87,29.16,1),
            (171.47,185.04,173.26,186.06,29.35,1),
            (171.30,185.21,173.11,186.25,29.55,1),
            (171.08,185.51,172.82,186.54,29.66,0),
            (170.96,185.68,172.67,186.70,29.85,1),
            (170.84,185.85,172.52,186.85,30.03,1),
            (170.73,186.02,172.39,187.00,30.21,1)]:
        run.append(section((a,b),(c,d),h,step))
    # N098 h180/225 shows a short landing between the three low
    # risers and the five below the door. Keep both ends of LN042.
    run.append(cut(4.75,-.73,1.04,30.28,0))
    for at_s,z in [(4.56,30.45),(4.36,30.62),(4.16,30.79),
                   (3.97,30.96),(3.78,31.128)]:
        run.append(cut(at_s,-.73,1.04,z,1))
    foot(lower,6,run+[reverse(lip)],at)
    lower['steps']=sum(r[7] for r in lower['rows'])
    # Close the public walk at the west edge of the broad tread.
    step=section(run[-1][3:5],lip[5:7],31.128)
    lip_out=cut(3.15,.99,-1.04,31.128,0)
    low_out=cut(3.78,1.04,-1.04,31.128,0)
    end=section(low_out[5:7],lip_out[5:7],31.128)
    door['nodes']=[at,g.node(end[:2],end[2])[0]]
    door.update(shared_start=True,keep_sections=True,rows=[
        section(lip[:2]+down*.31,lip[:2]-down*.31,31.128,center=lip[:2]),step,end])

    door.update(source='field: '+source,estimated=True)
