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
        cut(-3.01,-2.015,3.01,-1.877,24.14),
        cut(-2.365,-1.401,2.438,-1.530,24.297,1),
        cut(-2.374,-1.219,2.456,-1.258,24.297),
        cut(-3.148,-1.176,2.642,-1.198,24.434,1),
        cut(-3.108,-.554,2.629,-.606,24.434),
        # N044, front and 45 degrees. The projecting slab below the
        # piers reaches farther east than the opening between them.
        cut(-2.328,-.457,2.544,-.510,24.525,1),
        cut(-1.21,-.358,1.51,-.437,24.525),
        cut(-1.17,-.189,1.46,-.211,24.525),
        # Raised sill, with a separate rear face visible from inside.
        cut(-1.207,.992,1.457,.972,24.728,1),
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


def court_xy(x,y):
    a=np.radians(20)
    axes=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]])
    return np.round([291.8,216.2]+[x,y]@axes,3)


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
    xy=court_xy
    def cut(x,y,r,t,z,step=0):
        return section(xy(x,y),xy(r,t),z,step)
    ring=[xy(*p) for p in [
        (-29.50,2.67),(-28.25,2.67),(-27.72,2.33),(-27.15,1.50),
        (-25.45,.94),(-22.77,.84),(-20.69,.524),(-20.62,-.713),
        (-19.42,-1.04),(-18.3,-.94),(-17.4,-1.13),(-16.73,-1.65),
        (-16.76,-2.28),(-17.5,-4.41),(-17.99,-5.32),(-18.84,-5.45),
        (-19.82,-5.19)]]
    ring.extend([np.array(top[5:7])+offset,np.array(top[3:5])+offset])
    ring.extend(xy(*p) for p in [
        (-27.39,-4.56),(-28.32,-4.79),(-29.12,-4.54),(-30.24,-3.41),
        (-31.26,-1.84),(-31.68,-1.02),(-31.72,-.13),(-31.4,.83),
        (-31.03,1.65),(-30.66,2.32),(-30.25,2.66),(-29.93,2.73)])
    mouths=[0,6,17]
    ring=np.round(ring,3).tolist()
    source='field: N056/058/059/063/064 sand58; soil and hidden limits estimated'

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
    # Both end sections meet at the same cross-cut. Extending either
    # one here draws a second coplanar strip across the sand.
    gate['flush_end']=link['flush_end']=True
    # Preserve the walkable sand. Split the surface along the visible
    # flagstone edges, with no second layer of faces. The two eastern
    # edges are not parallel and the north entrance is offset to the west.
    link['bank_cuts']=[None,[.389,.600],[.395,.598]]

    def cross(t):
        return ((1-t)*np.array(ring[17])+t*np.array(ring[18])).tolist()
    a,b=cross(.389),cross(.600)
    nw,ne,sl,sr,el,er,wl,wr,outer,inner=[xy(*p).tolist() for p in [
        (-29.624,-.522),(-28.29,.565),(-24.17,.398),(-22.85,.45),
        (-22.941,-.718),(-24.094,-.66),(-26.33,-.613),(-26.33,.488),
        (-29.557,.542),(-28.296,1.15)]]
    link['junction_parts']=[
        [ring[0],ring[1],inner,ne,wr,sl,sr,ring[6],ring[7],el,a,b,er,wl,nw,outer],
        [ring[1],*ring[2:7],sr,sl,wr,ne,inner],
        [*ring[7:18],a,el],
        [b,*ring[18:],ring[0],outer,nw,wl,er]]
    link['junction_grays']=[.64,.42,.42,.42]

    # N051 (indexed near road16) sees the front of the hall. A broad
    # level apron separates three pale steps from five shaded risers.
    # The stone lantern still cuts off the upper right corner.
    west=by['w680493170-0:0']
    rows=[
        cut(-29.422,4.21,-28.199,4.184,25.287),
        cut(-29.369,5.166,-28.208,5.091,25.285),
        cut(-31.131,5.947,-26.452,5.879,25.408,1),
        cut(-30.949,6.169,-26.544,6.102,25.547,1),
        cut(-30.845,6.419,-26.826,6.341,25.711,1),
        cut(-30.769,7.655,-26.772,7.570,25.904,1),
        cut(-30.811,7.877,-26.773,7.794,26.054,1),
        cut(-30.843,8.099,-26.775,8.017,26.204,1),
        cut(-30.878,8.321,-26.775,8.241,26.354,1),
        cut(-30.889,8.544,-26.776,8.472,26.512,1),
        cut(-30.866,8.995,-26.768,8.983,26.512)]
    arm(west['id'],mouths[0],rows,g.node(rows[-1][:2],rows[-1][2])[0])
    west.update(steps=8,kind='계단',source=source+' / N051 frontal view, landing and east ends estimated')
    east=by['w680493170-0:1']
    rows=[cut(-20.09,.512,-20.08,-.741,25.263),
          cut(-19.487,.515,-19.479,-.744,25.247)]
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
    # opening() has inserted the lower junction guide.
    gate['bank_cuts']=[None]*(len(gate['rows'])-2)+[[.393,.589],[.402,.605]]
    # N044 sees the T in front of the gate. N069 sees the same west
    # branch from the six gym steps. Split the sand in place at each
    # mouth so gravel and paving still share exactly one walk surface.
    def on(i,t):
        a=np.array(ring[i])
        return (a+t*(ring[i+1]-a)).tolist()
    l,r=on(1,.443),on(1,.586)
    east,west=on(8,.319),on(8,.508)
    b=on(0,.502)
    c,d=pos(-.365,-2.733),pos(-.347,-3.545)
    turn=pos(.569,-3.569)
    gate['junction_parts']=[
        [l,r,turn,east,west,d,c,b,ring[1]],
        [ring[0],b,c,d,west,*ring[9:]],
        [r,*ring[2:9],east,turn]]
    gate['junction_grays']=[.64,.42,.42]
    gate['bank_cuts'][1:3]=[[.443,.586],[.424,.601]]
    gate['source']+=' / N044/069 forecourt T, junction ends estimated'
    by['court']['bank_cuts']=[None,[.502,1.0],[.47,.975]]
    apron['bank_cuts']=[None,[.319,.508],[.32,.514],None]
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
            count=sum(row[7] for row in tail)
            if count:
                e.update(steps=count,kind='계단')
            if key.startswith('paving-') and key not in ('paving-sign','paving-shrub'):
                e['source']='field: N050/052–055 yard52 + DEM1, unseen ends and dirt margins estimated'
            if key in ('paving-sign','paving-shrub','paving-cross'):
                e['source']='field: N056/058/059 sand58 / DEM1, planting and sign occlusion estimated'
            if key=='w680495614-0':
                e['source']='field: N052 north fork / OSM 680495614 + DEM1, return behind plants estimated'
            if not i:
                e.update(junction=ring,open_sides=[k for k,_,_ in arms])
            g.edges.append(e)

    # In reverse views at N055 and N056 the two approaches leave
    # different sides of the planted strip, before the eastern fork.
    # Work in the axes of the three paving strips. Both ends of a
    # transverse section use the same rounded joint as its reverse.
    xy=court_xy
    def slab(x,y,r,t,z,step=0):
        return section(xy(x,y),xy(r,t),z,step)
    def joint(c,ring,arms):
        fork((*xy(*c[:2]),c[2]),[xy(*v).tolist() for v in ring],arms)

    across=slab(-14.28,.425,-14.21,-.849,25.24)
    joint((-17.1,-.06,25.243),
          [(-18.291,-.718),(-18.289,.51),(-17.475,.52),(-16.651,.53),
           (-16.211,.51),(-16.208,-.76)],[
        (0,'paving-sign',[reverse(west)]),
        (2,'paving-shrub',[
            slab(-17.528,1.347,-16.692,1.369,25.258),
            slab(-17.603,2.27,-16.76,2.33,25.291),
            slab(-17.684,3.485,-16.839,3.557,25.326),
            slab(-17.770,4.518,-16.868,4.571,25.36)]),
        (4,'paving-cross',[across])])
    west=slab(-8.38,.31,-8.39,-.864,25.277)
    joint((-9.78,-.26,25.276),
          [(-10.63,-.87),(-10.63,.34),(-10.12,.34),(-9.26,.33),(-8.88,.33),(-8.88,-.87)],[
        (0,'paving-cross-back',[slab(-12.2,-.88,-12.22,.367,25.26),reverse(across)]),
        (2,'paving-porch',[
            slab(-10.12,1.485,-9.275,1.485,25.291),
            slab(-10.214,3.535,-9.276,3.535,25.314),
            slab(-10.32,5.3,-9.32,5.33,25.34),
            slab(-10.37,6.845,-9.38,6.89,25.359)]),
        (4,'paving-link',[west])])

    # N054: the paving stops at the stone inscription. The shadow
    # beyond the plinth is not the continuation of a walking path.
    mid=slab(-3.01,.29,-3.02,-.852,25.28)
    joint((-5.98,-.273,25.288),
          [(-8.065,-.858),(-8.065,.31),(-7.972,.31),(-4.91,.30),(-4.28,.30),(-4.28,-.85)],[
        (0,'paving-west',[reverse(west)]),
        (2,'paving-hall',[slab(-8.004,1.445,-4.878,1.297,25.30)]),
        (4,'paving-east',[mid])])

    # N052: leave the flagstones, turn around the tree on the dirt,
    # then climb west. The far ends disappear at the hedge.
    soil=slab(3.176,-3.957,-.42,-3.957,25.277)
    turn=slab(1.55,.27,1.53,-.982,25.26)
    joint((.14,-.34,25.27),
          [(-1.27,-.88),(-1.27,.29),(1.36,.28),(1.36,-.97),(1.29,-.97),(-1.22,-.89)],[
        (0,'paving-return',[slab(-2.07,-.85,-2.06,.29,25.275),reverse(mid)]),
        (2,'paving-turn',[turn]),
        (4,'paving-soil',[
            slab(2.24,-1.61,-1.905,-2.15,25.27),
            slab(2.72,-2.598,-1.364,-2.684,25.267),
            slab(3.126,-3.253,-.933,-3.337,25.27),
            soil])])

    # At the bell pavilion the garden path splits around a second
    # tree. End the arms on this side of the break in the DEM.
    joint((1.105,-6.399,25.29),
          [(-.248,-4.486),(3.325,-4.61),(3.747,-4.949),(2.922,-6.708),
           (2.418,-8.386),(2.126,-8.824),(1.92,-9.617),(1.91,-10.04),
           (-1.538,-10.04),(-1.566,-9.939),(-1.55,-5.345),(-1.068,-5.213),(-.553,-4.883)],[
        (0,'paving-flower',[reverse(soil)]),
        (2,'paving-tree',[
            slab(4.774,-5.67,3.568,-7.33,25.29),
            slab(5.32,-6.638,4.059,-7.914,25.316),
            slab(6.182,-8.213,4.813,-8.854,25.32),
            slab(6.889,-9.903,5.353,-10.285,25.334),
            slab(7.146,-11.744,5.583,-11.863,25.31)]),
        (7,'paving-hedge',[
            slab(2.079,-10.958,-1.868,-10.946,25.303),
            slab(2.395,-11.784,-1.99,-11.71,25.298),
            slab(2.548,-12.137,-2.11,-12.122,25.291)]),
        (9,'paving-basin',[
            slab(-1.736,-9.946,-1.735,-5.339,25.348),
            slab(-1.923,-9.917,-1.952,-5.336,25.543,1),
            slab(-2.133,-9.98,-2.163,-5.329,25.797,1),
            slab(-2.343,-9.997,-2.495,-5.336,26.075,1),
            slab(-3.319,-9.929,-3.361,-5.43,26.075)])])

    door=section((298.79,222.894),(300.20,219.681),25.25)
    by['east-door']['nodes'][0]=node(door)
    by['east-door']['rows'][0]=door
    upper=by['w680495615-0']['rows'][0]
    for key in ('yard-apron','w680495614-0'):
        g.edges.remove(by[key])
    # The four corners of the two offset junctions are visible from
    # different positions. Keep the northward sill separate from the
    # turn to the east; behind the trees the OSM tie is provisional.
    joint((2.78,1.92,25.223),
          [(3.39,1.349),(2.186,1.312),(2.205,2.48),(3.374,2.477),
           (3.398,2.474),(3.406,1.354)],[
        (0,'paving-offset',[
            slab(3.57,.575,2.202,.633,25.175),
            slab(3.662,.163,2.17,.263,25.26,1),
            slab(3.747,-1.026,2.102,.249,25.26),
            slab(2.54,-1.011,1.95,.263,25.26),
            reverse(turn)]),
        (2,'w680495614-0',[
            slab(2.336,3.12,3.316,3.16,25.235),
            slab(2.218,4.54,3.15,4.61,25.244),
            slab(2.095,5.67,3.016,5.74,25.255),
            slab(2.034,6.207,3.078,6.422,25.486,1),
            slab(2.009,7.39,3.271,6.62,25.486),
            slab(2.722,7.696,3.625,6.632,25.477),
            slab(3.94,7.749,4.1,6.51,25.46),
            slab(5.14,7.522,4.86,6.21,25.438),
            slab(7.336,6.674,6.974,5.49,25.422),
            upper[:]]),
        (4,'yard-apron',[
            slab(4.42,2.526,4.44,1.383,25.254),
            slab(5.44,2.658,5.46,1.364,25.25),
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
