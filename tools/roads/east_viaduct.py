"""GSI rail 9, the two staggered turns above it and the uphill school lane."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_hill_run import noses
from east_switchback import relocate
from field import section as s


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_123167427.0:1' not in by:return
    approach,entry,bend,uphill=[by[f'osm_123167427.0:{i}'] for i in range(4)]
    south,north=[by[f'osm_680062761.0:{i}'] for i in (5,6)]
    neck,alley=[by[f'osm_454313736.0:{i}'] for i in (0,1)]
    rail,school,rise=[by[f'osm_599997417.0:{i}'] for i in (0,1,2)]
    side,spur=by['osm_599997419.0'],by['osm_599997418.0']
    gate,turn=entry['nodes']
    top=bend['nodes'][1]
    bottom=neck['nodes'][1]
    yard=school['nodes'][1]
    source='GSI 2201/2221 and rail 9 / DEM1 estimated portals and corners'
    relocate(g,nodes,turn,[808.29,609.58,6.21])
    relocate(g,nodes,top,[804.34,613.52,6.38])
    relocate(g,nodes,yard,[755.47,586.76,10.04])

    # Rail embankment is 4-5 m above the portals. Use the two low
    # approaches for the road profile, not the DEM crest.
    cross=[[830.58,596.94],[831.96,599.76],[832.96,599.97],[834.73,599.01],
           [835.63,598.56],[834.45,594.83],[832.63,594.48],[830.84,595.36]]
    cap(nodes,approach,cross,4,approach['rows'][:8])
    cap(nodes,south,cross,6,south['rows'][:214])
    j=junction(g,nodes[gate],cross,source)
    j(north,2,north['rows'][8:],north['nodes'][1])
    mouth=s([828.022,597.391],[829.477,599.861],5.73)
    exit_row=s([820.704,601.613],[822.159,604.082],5.94)
    def portal(row):
        n=g.node(row[:2],row[2])[0]
        assert n==len(nodes)
        nodes.append(row[:3])
        return n
    start,end=portal(mouth),portal(exit_row)
    j(entry,0,[s([829.52,597.08],[830.78,599.48],5.69),mouth],start)
    tunnel=dict(id='osm_123167427.0:under',nodes=[start,end],layer=-1,kind='지하도',
                rows=[mouth,s([824.38,599.09],[825.82,601.59],5.82),exit_row])
    outlet=dict(id='osm_123167427.0:exit',nodes=[end,turn],layer=0,kind='찻길')
    g.edges.extend([tunnel,outlet])

    # The southern lane reaches the road 7 m north of the alley.
    base=[[804.429,601.446],[804.899,603.783],[805.56,604.01],
          [808.56,603.38],[807.92,600.88],[804.929,600.838]]
    fork=[[806.926,610.555],[808.17,612.68],[810.28,611.38],[809.787,608.129],
          [809.52,607.10],[806.07,606.46]]
    crest=[[802.67,612.84],[803.059,614.934],[803.41,615.44],[805.94,614.64],
           [806.39,613.77],[805.06,611.63]]
    cap(nodes,outlet,fork,2,[exit_row,s([815.04,604.99],[816.41,607.61],6.06),
                              s([811.55,607.07],[812.75,609.86],6.13)])
    j=junction(g,nodes[turn],fork,source)
    j(bend,0,[],top)
    cap(nodes,bend,crest,4,bend['rows'])
    j(neck,4,[s([808.94,604.83],[805.80,605.15],6.20)],bottom)
    cap(nodes,neck,base,2,neck['rows'])
    j=junction(g,nodes[bottom],base,source)
    j(alley,0,[s([802.33,601.63],[802.69,603.98],6.35)]+alley['rows'][14:],alley['nodes'][1])
    j(rail,4,rail['rows'][8:],rail['nodes'][1])
    j=junction(g,nodes[top],crest,source)
    # North boundary. The outside bank keeps running west beyond the
    # inside corner. Follow the 2201 return, not the OSM line at the eaves.
    boundary=uphill['nodes'][1]
    relocate(g,nodes,boundary,[770.740,640.,8.46])
    bend_rows=[
        (800.49,613.69,801.13,615.71,6.41),
        (796.60,615.202,797.38,617.216,6.49),
        (792.15,616.935,793.00,618.977,6.62),
        (787.607,618.704,788.46,620.802,6.74),
        (783.40,620.123,784.23,622.502,6.86),
        (780.19,621.206,781.02,623.792,6.98),
        (778.63,621.732,780.021,625.009,7.11),
        (774.25,623.209,775.50,626.839,7.51),
        (770.43,624.498,771.98,628.264,7.87),
        (767.67,625.429,770.08,629.033,8.06),
        (765.706,626.091,769.373,629.319,8.17),
        (766.48,629.23,769.66,630.35,8.23),
        (767.25,632.35,770.35,632.83,8.29),
        (768.14,635.96,771.30,636.24,8.36),
        (769.135,640.,772.345,640.,8.46)]
    j(uphill,0,[s([x,y],[u,v],z) for x,y,u,v,z in bend_rows],boundary)
    j(spur,2,[s([804.55,617.08],[807.04,616.21],6.53)]+spur['rows'][11:],spur['nodes'][1])

    # South of the long building, the centreline used to hug its eaves.
    court=[[753.72,585.37],[754.09,588.02],[757.53,587.412],
           [757.27,585.34],[756.98,584.99],[753.93,585.04]]
    # The OSM stations approach within 13 cm of the north edge. Use
    # their longitudinal profile only, between the two 2221 boundaries.
    school_mouth=school['rows'][1]
    assert school_mouth[3:7]==[789.34,581.58,789.57,583.48]
    left_end,right_end=[759.50,585.19],[759.817,586.998]
    lane=school['rows'][:2]
    for row in school['rows'][2:]:
        x=row[0]
        if x<=763.29:break
        t=(school_mouth[0]-x)/(school_mouth[0]-(left_end[0]+right_end[0])/2)
        ends=(1-t)*np.array(school_mouth[3:7])+t*np.array(left_end+right_end)
        lane.append(s(ends[:2],ends[2:],row[2]))
    cap(nodes,school,court,2,lane+[s(left_end,right_end,9.69)])
    j=junction(g,nodes[yard],court,source)
    # The GSI line returns to the hillside at x=746. A short recess
    # between two buildings is separate from the through route.
    pocket=portal([747.11,587.78,10.60])
    tip=portal([747.019,584.412,11.54])
    notch=[[745.82,586.38],[746.35,589.43],[748.63,589.02],
           [748.28,586.02],[748.236,586.021],[745.889,586.365]]
    left,right=notch[4:6]
    stop=s([748.13,584.301],[745.908,584.524],11.54)
    steps=noses([left,stop[3:5]],[right,stop[5:7]],10.60,11.54,
                [(0,0),(2,.29),(5,.76),(6,.91)])
    for row in steps:row[8]=1
    landing=dict(id='osm_599997417.0:yard',kind='비탈',layer=0)
    recess=dict(id='rail:recess',kind='계단',layer=0)
    g.edges.extend([landing,recess])
    j(landing,0,[s([751.16,585.68],[751.65,588.47],10.31)],pocket)
    cap(nodes,landing,notch,2,landing['rows'])
    # The west margin is on top of a retaining edge. The opposite
    # shoulder is continuous and avoids the false hump at y=580.
    def section(y,z):
        east=np.interp(y,[549.649,570.27,585.374],[756.375,756.411,756.997])
        west=np.interp(y,[552.934,585.342],[753.506,753.915])
        row=s([east,y],[west,y],z)
        row[8]=0
        return row
    j(side,4,[section(583.0,10.17),section(579.84,10.33),section(574.48,10.43),
              section(570.27,10.56),section(564.45,10.76),section(558.40,10.99),
              section(555.25,11.16)]+side['rows'][-2:],side['nodes'][1])
    j=junction(g,nodes[pocket],notch,source)
    j(recess,4,steps[:-1]+[stop],tip)
    j(rise,0,[s([743.04,586.83],[743.58,589.81],10.94),
              s([738.12,587.63],[738.57,590.49],11.38),
              s([733.26,588.45],[733.65,591.24],11.62)]+rise['rows'][55:],rise['nodes'][1])
    for edge in (landing,recess,approach,entry,bend,uphill,north,neck,alley,rail,school,rise,side,spur,tunnel,outlet):
        for key in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            edge.pop(key,None)
        edge.update(source='field: '+source,estimated=True,keep_sections=True,
                    steps=sum(r[7] for r in edge['rows']))
