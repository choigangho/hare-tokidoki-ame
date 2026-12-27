"""Southern stone gate and the forks inside the shrine precinct."""
import numpy as np
from field import section


def precinct(g):
    by={e['id']:e for e in g.edges}
    gate=by['gate']
    # Keep the surveyed flight axis, lip stations and levels. Match the
    # change in slab span at the inner threshold in ShrineYard.steps_up.
    for r in gate['rows']:
        half=3.01 if r[2]<=24.54 else 2.8
        across=np.array([.9375,.3481])*half
        r[3:7]=np.round([*(r[:2]-across),*(r[:2]+across)],3).tolist()
    gate['source']='field: shrine_yard.TREADS / ShrineYard.steps_up / N063,N064'
    gate['estimated']=True
    # Approaching from the landing, sand opens on the left. The bed
    # north of the slab junction is not a path to the north wall.
    origin=(270.50,206.00,25.29)
    joint=g.node(origin[:2],origin[2])[0]
    top=gate['rows'][-1]
    offset=np.array([-.3481,.9375])*1.60
    ring=[(267.04,207.84),(267.91,208.95),(269.57,207.75),
          (270.97,207.53),(271.72,208.99),(273.04,208.08),
          (272.84,206.50),(273.26,205.78),
          tuple(np.array(top[5:7])+offset),tuple(np.array(top[3:5])+offset),
          (267.11,203.42),(266.21,203.65),(265.62,204.03),(265.32,204.50),
          (265.17,205.29),(265.27,205.94),(265.54,206.43),(266.14,207.04)]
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

    link=arm('w680493171-0',8,[top[:3]+top[5:7]+top[3:5]+[0,0]],gate['nodes'][1])
    link.update(junction=ring,open_sides=[0,4,8])
    # Left branch to the steps of the western hall. Approach the original
    # OSM endpoint only after the last planted border.
    west=by['w680493170-0:0']
    arm(west['id'],0,[
        section((266.30,208.44),(267.29,209.40),25.254),
        section((265.62,209.24),(266.60,210.08),25.224),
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
        ((274.20,210.54),(274.76,209.39),25.196),
        ((276.10,211.51),(276.68,210.29),25.21),
        ((278.02,212.29),(278.54,211.1),25.24),
        ((281.05,213.61),(281.57,212.42),25.265),
        ((282.22,214.14),(282.98,213.06),25.298),
        ((283.11,214.81),(283.96,213.8),25.323),
        ((284.15,215.68),(285.05,214.72),25.34),
        ((286.39,217.85),(287.27,216.85),25.346),
        ((287.43,218.59),(288.07,217.43),25.387)]]
    arm(east['id'],4,rows+[r for r in east['rows'] if r[0]>289.1],east['nodes'][1])

    forecourt(g,by)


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
          pos(5.45,-5.25),pos(2.805,-4.95),pos(-1.995,-4.95),pos(-2.98,-4.96)]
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
    opening(gate,1,gate['rows'][1:],gate['nodes'][1])
    gate.update(junction=ring,open_sides=[0,1,4,8])
    side=by['w307858894-0']
    old_tie=next(e for e in g.edges if e['source']=='snap:w307858894-0'
                 and side['nodes'][0] in e['nodes'])
    opening(side,4,[r for r in side['rows'] if r[0]>280.5],side['nodes'][1])
    side['source']='field: GateCourt.YARD / w307858894, east exit estimated'
    g.edges.remove(old_tie)
