"""Southern stone gate and the forks inside the shrine precinct."""
import numpy as np
from field import section


def gate_profile():
    """N069, N066, N064, N063. Gate-local endpoints (across, inward)."""
    # Preserve the ties to the lower yard and the upper fork. Front slabs
    # overhang one another. At the piers only the central gap continues.
    origin=np.array([274.202,195.8375])
    basis=np.array([[.9375,.3481],[-.3481,.9375]])
    def cut(a,b,c,d,z,step=0):
        return section(origin+[a,b]@basis,origin+[c,d]@basis,z,step)
    rows=[
        cut(-3.01,-2,3.01,-2,24.14),
        cut(-2.365,-1.401,2.438,-1.530,24.297,1),
        cut(-2.374,-1.219,2.456,-1.258,24.297),
        cut(-3.148,-1.176,2.642,-1.198,24.434,1),
        cut(-3.108,-.554,2.629,-.606,24.434),
        cut(-2.288,-.457,2.373,-.510,24.525,1),
        cut(-1.21,-.358,1.51,-.437,24.525),
        cut(-1.17,-.189,1.46,-.211,24.525),
        # Raised sill, with a separate rear face visible from inside.
        cut(-1.207,.992,1.317,.972,24.728,1),
        cut(-1.193,1.228,1.118,1.350,24.540,1),
        cut(-1.19,1.399,1.30,1.462,24.540),
        cut(-2.71,1.468,2.73,1.515,24.540),
        cut(-2.89,1.608,2.88,1.640,24.540),
        # The four centimetres of fall belong to the court grade.
        cut(-2.90,3.85,3.06,3.75,24.500),
        cut(-2.906,3.984,3.072,3.878,24.655,1),
        cut(-2.883,4.198,3.085,4.144,24.810,1),
        cut(-2.860,4.417,3.107,4.392,24.971,1),
        cut(-2.836,4.664,3.141,4.628,25.118,1),
        cut(-2.808,4.912,3.182,4.873,25.246,1),
        cut(-2.785,5.109,3.228,5.119,25.370,1),
        cut(-2.80,7.35,2.80,7.35,25.37)]
    for r,b in [(rows[0],-2),(rows[-1],7.35)]:
        r[:2]=origin+b*basis[1]
    return rows


def precinct(g):
    by={e['id']:e for e in g.edges}
    gate=by['gate']
    gate['estimated']=True
    # Approaching from the landing, sand opens on the left. The bed
    # north of the slab junction is not a path to the north wall.
    origin=(270.50,206.00,25.29)
    joint=g.node(origin[:2],origin[2])[0]
    top=gate['rows'][-1]
    offset=np.array([-.3481,.9375])*1.60
    # N058/059: visitors can cross the sand between the stone paths.
    # Leave the bed north of the fork and the two planted corners out.
    ring=[(265.62,209.24),(266.60,210.08),(267.32,209.48),(268.12,208.76),
          (269.57,207.75),(270.97,207.53),(271.72,208.99),(273.04,208.08),
          (273.91,208.58),(274.92,209.06),(275.84,209.19),(276.64,208.93),
          (276.83,208.32),(276.86,206.07),(276.71,205.05),(275.96,204.63),
          (274.95,204.54),
          tuple(np.array(top[5:7])+offset),tuple(np.array(top[3:5])+offset),
          (267.62,202.55),(266.83,202.01),(265.99,201.97),(264.72,202.71),
          (263.05,203.78),(262.38,204.41),(262.04,205.23),(262.19,206.31),
          (262.70,207.36),(263.16,208.24),(263.70,208.80),(264.41,209.01)]
    mouths=[0,6,17]
    ring=np.round(ring,3).tolist()
    source='field: N059/058/056 + ShrineYard.WAYS; court outline and grade estimated'

    def arm(key,side,tail,target):
        e=by[key]
        a,b=np.array(ring[side:side+2])
        t=(b-a)/np.linalg.norm(b-a)
        center=section(origin[:2]-t*.25,origin[:2]+t*.25,origin[2])
        e.update(rows=[center,section(a,b,origin[2])]+tail,nodes=[joint,target],
                 mouth=side,shared_start=True,keep_sections=True,kind='골목',
                 source=source,estimated=True,steps=0)
        return e

    link=arm('w680493171-0',mouths[2],[top[:3]+top[5:7]+top[3:5]+[0,0]],gate['nodes'][1])
    link.update(junction=ring,open_sides=mouths)
    # Left branch to the steps of the western hall. Approach the original
    # OSM endpoint only after the last planted border.
    west=by['w680493170-0:0']
    arm(west['id'],mouths[0],[
        section((264.32,210.65),(265.31,211.56),25.25),
        section((263.38,211.82),(264.49,212.58),25.303),
        section((262.81,212.65),(264.02,213.04),25.343),
        section((262.69,213.52),(263.99,213.57),25.397),
        section((262.70,215.52),(264.002,215.514),25.449)],west['nodes'][0])
    east=by['w680493170-0:1']
    # Three 43 cm rows of pavers. Follow the changing heading around
    # the small hall rather than crossing the planting along the wall.
    rows=[section(a,b,z) for a,b,z in [
        ((272.06,209.34),(273.28,208.44),25.259),
        ((272.87,209.87),(273.64,208.80),25.227),
    ]]
    stop=g.node(rows[-1][:2],rows[-1][2])[0]
    arm(east['id'],mouths[1],rows,stop)
    paving(g,by,rows[-1])
    forecourt(g,by)
    door_landing(g,by)


def forecourt(g,by):
    # In gate coordinates the six gym steps reach the *side* of the
    # landing, not the middle of the first three gate risers (N066/069).
    from locked import constants
    survey=constants('shrine_yard',{'GATE','A','B'})
    def pos(a,b):
        return np.round(survey['GATE']+a*np.array(survey['A'])+b*np.array(survey['B']),3).tolist()
    gate=by['gate']
    start=gate['rows'][0]
    center=pos(.05,-3.57)
    joint=g.node(center,24.14)[0]
    ring=[pos(-3.01,-3.57),start[3:5],start[5:7],
          pos(3.17,-.54),pos(5.45,-.66),pos(5.45,-2.11),pos(5.60,-4.4),
          pos(5.45,-5.25),pos(2.12,-4.48),pos(-2.60,-4.48),pos(-3.52,-4.40)]
    def opening(e,i,tail,stop):
        a,b=np.array(ring[i:i+2])
        t=(b-a)/np.linalg.norm(b-a)
        first=section(center-t*.25,center+t*.25,24.14)
        e.update(nodes=[joint,stop],rows=[first,section(a,b,24.14)]+tail,
                 shared_start=True,mouth=i,keep_sections=True,estimated=True)
    def tie(key,i,flight):
        e=by[key]
        edge=by[flight]
        end=edge['rows'][-1]
        # The retained stair outlines have sub-millimetre coordinates.
        reverse=end[:3]+end[5:7]+end[3:5]+[0,0]
        opening(e,i,[reverse],edge['nodes'][1])
        e['source']='field: N066/069 / GateCourt.YARD, landing tie estimated'
    tie('court',0,'gym-steps')
    tie('court-s',8,'school-stair')
    # N066 looking down, a low return face separates the stone cap
    # from the narrower strip of pavers on the level landing.
    apron=by['court-s']
    apron['rows'][1][:2]=pos(.19,-4.48)
    apron['rows'].insert(2,section(pos(2.12,-4.67),pos(-2.60,-4.67),24.19,1,pos(.19,-4.67)))
    apron.update(steps=1,kind='계단',source='field: N066/064 rear lip, 5 cm assumed')
    opening(gate,1,gate['rows'][1:],gate['nodes'][1])
    gate.update(junction=ring,open_sides=[0,1,4,8])
    side=by['w307858894-0']
    old_tie=next(e for e in g.edges if e['source']=='snap:w307858894-0'
                 and side['nodes'][0] in e['nodes'])
    opening(side,4,[r for r in side['rows'] if r[0]>280.5],side['nodes'][1])
    side['source']='field: GateCourt.YARD / w307858894, east exit estimated'
    g.edges.remove(old_tie)


def paving(g,by,west):
    """N055 fork, N053 transverse slabs, N052 offset approach to the gate."""
    def reverse(r):
        return r[:3]+r[5:7]+r[3:5]+[0,r[8]]
    def node(r):
        return g.node(r[:2],r[2])[0]
    def fork(center,ring,arms):
        # Mouth numbers refer to the clockwise boundary. Inner guide
        # points route the walker but never create a second pavement.
        for i,(side,key,tail) in enumerate(arms):
            a,b=np.array(ring[side:side+2])
            u=(b-a)/np.linalg.norm(b-a)
            first=section(center[:2]-u*.32,center[:2]+u*.32,center[2])
            e=dict(id=key,nodes=[node(center),node(tail[-1])],layer=0,kind='골목',
                   rows=[first,section(a,b,center[2])]+tail,steps=0,estimated=True,
                   source='field: N056–050 / ShrineYard.WAYS + ShrineEast.EAST_WAYS / DEM1, margins estimated',
                   mouth=side,shared_start=True,keep_sections=True)
            if key=='w680495614-0':
                e['source']='field: N052 north fork / OSM 680495614 + DEM1, return behind plants estimated'
            if not i:
                e.update(junction=ring,open_sides=[k for k,_,_ in arms])
            g.edges.append(e)

    # In reverse views at N055 and N056 the two approaches leave
    # different sides of the planted strip, before the eastern fork.
    across=section((278.02,212.29),(278.54,211.10),25.24)
    fork((275.50,210.46,25.216),
         [(274.76,209.39),(274.20,210.54),(274.46,210.95),
          (275.54,211.45),(276.10,211.51),(276.68,210.29)],[
        (0,'paving-sign',[reverse(west)]),
        (2,'paving-shrub',[
            section((273.94,212.32),(275.03,212.73),25.296),
            section((273.56,213.28),(274.60,213.71),25.34),
            section((273.19,214.09),(274.17,214.58),25.38)]),
        (4,'paving-cross',[across])])
    west=section((283.11,214.81),(283.96,213.80),25.323)
    fork((281.06,212.91,25.276),
         [(280.05,211.76),(279.55,212.99),(280.04,213.43),
          (281.12,213.90),(282.22,214.14),(282.98,213.06)],[
        (0,'paving-cross-back',[reverse(across)]),
        (2,'paving-porch',[
            section((279.33,215.24),(280.36,215.68),25.36),
            section((278.73,216.72),(279.79,217.18),25.395),
            section((278.22,218.09),(279.35,218.56),25.403),
            section((277.94,218.82),(279.03,219.24),25.41)]),
        (4,'paving-link',[west])])
    mid=section((288.64,216.68),(288.85,215.39),25.28)
    fork((284.91,215.29,25.31),
         [(284.56,214.32),(283.70,215.33),(285.60,217.01),(286.64,216.16),
          (286.94,216.39),(287.19,215.12)],[
        (0,'paving-west',[reverse(west)]),
        (2,'paving-hall',[
            section((286.43,217.87),(287.39,216.98),25.35),
            section((287.07,218.73),(288.12,217.98),25.42),
            section((288.47,220.76),(289.53,220.04),25.52)]),
        (4,'paving-east',[mid])])

    # N053: three slab rows on the through way. The short south arm
    # curves towards the pavilion rather than continuing to the wall.
    turn=section((294.87,217.58),(295.03,216.32),25.25)
    fork((292.10,216.55,25.27),
         [(290.85,215.72),(290.64,217.0),(293.51,217.42),(293.67,216.15),
          (292.69,215.84),(291.42,215.66)],[
        (0,'paving-return',[section((289.99,215.58),(289.8,216.86),25.28),reverse(mid)]),
        (2,'paving-turn',[turn]),
        (4,'paving-basin',[
            section((292.62,214.63),(291.33,214.75),25.25),
            section((292.50,213.51),(291.31,213.91),25.26),
            section((292.29,213.07),(291.22,213.75),25.27),
            section((291.64,212.03),(290.56,212.77),25.30)])])

    # The incoming and outgoing alignments miss one another by about
    # two metres. Keep the B2110 corner clear on the south side.
    door=section((298.79,222.894),(300.20,219.681),25.25)
    by['east-door']['nodes'][0]=node(door)
    by['east-door']['rows'][0]=door
    upper=by['w680495615-0']['rows'][0]
    for key in ('yard-apron','w680495614-0'):
        g.edges.remove(by[key])
    fork((296.50,218.67,25.245),
         [(296.18,216.46),(295.91,217.76),(296.01,218.20),
          (294.94,219.05),(295.56,220.40),(295.79,220.50),
          (295.99,220.58),(296.59,219.35),(297.47,218.25),(298.04,216.83)],[
        (0,'paving-offset',[reverse(turn)]),
        (3,'w680495614-0',[
            section((293.84,219.38),(294.33,220.61),25.29),
            section((292.33,219.89),(293.10,221.01),25.34),
            section((291.68,220.52),(292.95,221.23),25.36),
            section((291.53,221.37),(292.86,221.41),25.36),
            section((291.83,222.25),(292.98,221.71),25.36),
            section((292.69,223.65),(293.61,222.63),25.357),
            section((293.51,224.12),(294.05,222.94),25.36),
            section((295.18,224.51),(295.53,223.25),25.38),
            section((297.22,224.98),(297.54,223.65),25.39),
            upper[:]]),
        (6,'yard-apron',[
            section((296.78,220.94),(297.31,219.68),25.245),
            section((297.46,221.19),(297.99,219.96),25.247),
            section((298.12,221.46),(298.65,220.22),25.251),
            section((298.68,221.69),(299.29,220.48),25.254),
            section((298.94,221.81),(299.57,220.60),25.251),
            door[:]])])


def door_landing(g,by):
    # N049 looks across the gutter into the narrow east alley. N046 shows
    # the wall turning along the right edge of the flight. The south lane
    # skirts the last steps, not underneath them.
    stair=by['east-door']
    z=stair['rows'][-1][2]
    # Keep the two ends of every stone independent. N046 looks uphill,
    # N049 resolves the side returns. Orient the flight with the N040
    # drain and the three alleys at its foot, not the old centre line.
    rows=[stair['rows'][0]]
    for lx,ly,rx,ry,height in [
        (299.031,222.993,300.494,219.709,25.072),
        (299.365,223.040,300.750,219.906,24.891),
        (299.779,223.149,301.088,220.007,24.709),
        (300.257,223.318,301.581,220.256,24.526),
        (300.587,223.450,301.957,220.357,24.352),
        (301.000,223.602,302.294,220.496,24.173),
        (301.361,223.715,302.667,220.657,24.024),
        (301.703,223.836,303.010,220.806,23.845),
        (301.996,223.945,303.389,220.886,23.662),
        (302.374,224.064,303.729,221.038,23.474),
        (302.646,224.182,303.996,221.055,23.278),
        (302.999,224.266,304.383,221.116,23.071),
        (303.333,224.385,304.748,221.159,22.863),
        (303.691,224.500,305.137,221.279,22.620),
    ]:
        rows.append(section((lx,ly),(rx,ry),height,1))
    foot=section((303.981,224.581),(305.437,221.41),z)
    stair.update(rows=rows+[foot],steps=14,
                 source='field: N046 + N049 14 faces, N040 tile edges, N050 gate / scale estimated')
    stair['nodes'][1]=g.node(foot[:2],z)[0]
    ring=[[305.45,225.32],[307.08,225.72],[307.68,225.36],[307.63,224.23],
          [307.61,224.00],[306.40,223.57],[305.87,221.76],[304.61,224.90]]
    origin=np.array([306.18,224.49])
    joint=g.node(origin,z)[0]
    def outlet(e,i,tail):
        a,b=np.array(ring[i:i+2])
        n=(b-a)/np.linalg.norm(b-a)
        e.update(rows=[section(origin-.24*n,origin+.24*n,z),section(a,b,z)]+tail,
                 mouth=i,shared_start=True,keep_sections=True,estimated=True,
                 source='field: shrine_yard.EXIT + gate_lane / N049,N046,N040; mouth estimates')
        e['nodes'][0]=joint
    link=dict(id='door-foot',nodes=[joint,stair['nodes'][1]],kind='골목',layer=0,
              steps=0,junction=ring,open_sides=[0,2,4,6])
    outlet(link,6,[foot[:3]+foot[5:7]+foot[3:5]+[0,1]])
    g.edges.append(link)
    north=by['LN055:1']['rows'][0]
    # The western drain stays outside the tile as it turns to N040.
    north[3:5]=[304.994,226.849]
    outlet(by['LN055:0'],0,[section((305.31,225.93),(306.88,226.39),22.60),
                              section((305.143,226.41),(306.73,226.92),22.59),north.copy()])
    east=by['LN056']
    outlet(east,2,[section((308.25,225.49),(308.32,224.47),22.55),
                   section((308.81,225.67),(308.94,224.57),22.46),
                   section((309.36,225.86),(309.49,224.62),22.383)
                   ]+[r for r in east['rows'] if r[0]>309.7])
    # N046 h090, wall foot and opposite gutter. The camera sees
    # straight past the old GSI flare at x=313. Track each side
    # separately, returning to the map at the obscured far end.
    from scipy.interpolate import PchipInterpolator
    for i,controls in [
        (3,[(308.81,225.67),(309.36,225.84),(309.94,225.93),
            (311.90,226.52),(315.31,227.62),(319.33,228.90),
            (324.05,230.42),(329.08,231.99),(329.85,232.37),
            (330.49,232.72),(331.30,233.17)]),
        (5,[(308.94,224.57),(309.49,224.63),(311.30,225.02),
            (313.58,225.63),(316.35,226.56),(321.80,228.40),
            (327.00,230.14),(329.70,230.85),
            (330.49,230.99),(331.50,231.08),(332.48,231.39)])]:
        fx=PchipInterpolator(*np.array(controls).T)
        for r in east['rows'][4:-1]:
            x=r[i]
            if x<=controls[-1][0]:
                r[i+1]=round(float(fx(x)),3)
    for r in east['rows'][4:-1]:
        r[:2]=np.round((np.array(r[3:5])+r[5:7])/2,3).tolist()
    east['source']='field: N046 h090 pavement edges / GSI 2221 at blind east end, grade estimated'
    south=by['LN054']
    outlet(south,4,[section((307.85,223.34),(306.63,222.94),22.61),
                    section((308.07,222.61),(306.88,222.23),22.60),
                    section((308.25,222.10),(307.07,221.75),22.61),
                    section((308.40,221.57),(307.29,221.21),22.62),
                    section((308.59,221.06),(307.53,220.72),22.64),
                    section((308.79,220.52),(307.73,220.20),22.65),
                    section((309.01,219.88),(307.96,219.57),22.65),
                    section((309.19,219.26),(308.12,218.91),22.66),
                    section((309.36,218.57),(308.24,218.13),22.67)
                    ]+[r for r in south['rows'] if r[1]<217.93])
