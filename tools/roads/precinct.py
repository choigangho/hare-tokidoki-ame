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
    door=by['east-door']['rows'][0]
    upper=by['w680495615-0']['rows'][0]
    for key in ('yard-apron','w680495614-0'):
        g.edges.remove(by[key])
    fork((296.88,218.08,25.245),
         [(296.18,216.46),(295.91,217.76),(296.01,218.20),
          (295.00,219.00),(295.77,220.04),(296.82,219.80),
          (298.56,219.72),(298.84,218.46),(297.94,218.11),(298.04,216.83)],[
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
            section((299.68,219.69),(299.81,218.37),25.23),
            section((300.83,219.70),(300.94,218.38),25.235),
            door[:]])])


def door_landing(g,by):
    # N049 looks across the gutter into the narrow east alley. N046 shows
    # the wall turning along the right edge of the flight. The south lane
    # skirts the last steps, not underneath them.
    stair=by['east-door']
    z=stair['rows'][-1][2]
    # Two N046 views resolve fourteen lips. Use the yard and lane levels
    # as anchors, not the apparent rise of the adjacent retaining wall.
    top=stair['rows'][0]
    def slab(a,left,right,h,step=0):
        c=np.array(top[:2])+a*np.array([.743,.669])
        n=np.array([-.669,.743])
        return section(c+left*n,c-right*n,h,step,c)
    head=slab(0,1.95,1.86,top[2])
    next(e for e in g.edges if e['id']=='yard-apron')['rows'][-1]=head.copy()
    rows=[head]
    # N046 and N049: the lower five courses widen by the drain.
    # Store the two ends separately in descending order. The foot of
    # each vertical stone sets the elevation of the next tread.
    for lx,ly,rx,ry,height in [
        (301.330,220.324, 303.956,218.024, 25.060),
        (301.627,220.491, 304.226,218.214, 24.883),
        (301.916,220.749, 304.553,218.439, 24.700),
        (302.285,221.111, 304.849,218.866, 24.517),
        (302.545,221.350, 305.131,219.085, 24.345),
        (302.834,221.630, 305.400,219.383, 24.166),
        (303.108,221.876, 305.640,219.658, 24.014),
        (303.358,222.110, 305.871,219.910, 23.837),
        (303.617,222.379, 306.179,220.136, 23.653),
        (303.899,222.638, 306.423,220.427, 23.468),
        (304.095,222.856, 306.663,220.607, 23.273),
        (304.392,223.085, 306.979,220.819, 23.066),
        (304.640,223.334, 307.291,221.012, 22.853),
        (304.926,223.588, 307.582,221.262, 22.620),
    ]:
        rows.append(section((lx,ly),(rx,ry),height,1))
    foot=slab(5.45,1.87,1.72,z)
    stair.update(rows=rows+[foot],steps=14,source='field: N046 + N049 h225/h270 14 noses / shrine_yard anchors, scale estimated')
    stair['nodes'][1]=g.node(foot[:2],z)[0]
    ring=[[305.65,224.60],[307.94,225.05],[308.26,225.29],[308.65,223.97],
          [308.70,223.26],[307.96,221.92],[307.75,221.67],[305.47,224.29]]
    origin=np.array([307.29,224.02])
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
    outlet(by['LN055:0'],0,[section((305.38,225.54),(307.64,225.99),22.58),
                              section((305.10,226.24),(307.08,226.77),22.564),north.copy()])
    east=by['LN056']
    outlet(east,2,[section((308.79,225.58),(309.18,224.25),22.51),
                   section((309.30,225.89),(309.69,224.51),22.38)
                   ]+[r for r in east['rows'] if r[0]>309.7])
    south=by['LN054']
    outlet(south,4,[section((308.87,222.66),(307.32,221.77),22.60),
                    section((308.93,221.96),(306.57,220.95),22.61),
                    section((308.91,221.13),(306.72,220.18),22.63),
                    section((308.81,220.22),(306.78,219.42),22.67),
                    section((308.75,219.14),(306.90,218.52),22.69)
                    ]+[r[:2]+[round(np.interp(r[1],[216,218.83],[r[2],22.69]),3)]+r[3:]
                       for r in south['rows'] if r[1]<218.35])
