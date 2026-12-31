"""Northern rail junction. One road reserve with two walks and a traffic island."""
import numpy as np
from east_switchback import relocate
from field import section as s


def guide(p,lip):
    d=np.subtract(lip[3:5],lip[5:7])
    d*=.27/np.linalg.norm(d)
    return s(p[:2]+d,p[:2]-d,p[2])


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_216643644.0' not in by:return
    def pair(k,i=0):return [by[f'osm_{k}.0:{j}'] for j in (i,i+1)]
    west,south=pair(1033108545)
    rail,outer=pair(680062761,6)
    deck,under=pair(1384191899)
    avenue=by['osm_216643644.0']
    market=by['osm_123166706.0:0']
    verge=by['osm_1151224315.0:2']
    approach=by['osm_123167427.0:0']
    walk=by['osm_1151227572.0:2']
    fork,lip=deck['nodes']
    base=south['nodes'][0]
    source='field: GSI 2201 / aerial crossing / DEM1 estimated curb heights'
    relocate(g,nodes,fork,[852.85,619.54,5.91])
    relocate(g,nodes,lip,[847.98,625.24,5.91])
    relocate(g,nodes,base,[839.37,596.64,5.56])

    def place(p):
        i=g.node(p[:2],p[2])[0]
        assert i==len(nodes)
        nodes.append(p[:3])
        return i

    def start(e,rows):
        e.update(shared_start=True,rows=[guide(nodes[e['nodes'][0]],rows[0])]+rows)

    def end(e,rows):
        e.update(shared_end=True,rows=rows+[guide(nodes[e['nodes'][1]],rows[-1])])

    def slab(edge,outline,sides):
        p,q=[np.array(nodes[i]) for i in edge['nodes']]
        t=q-p
        d=np.array([-t[1],t[0]])*.69/np.linalg.norm(t[:2])
        edge.update(paving=[[*a,p[2]] for a in outline],paving_sides=sides,
                    on_paving=edge['id'],rows=[s(a[:2]+d,a[:2]-d,a[2]) for a in (p,q)])

    # The white stripes on the rail side meet the corner of the island
    # at the bend of OSM 1151227572. Retain the original walk at both ends.
    island=place([845.53,594.31,5.56])
    cross=dict(id='rail10:cross',nodes=[base,island],kind='골목',layer=0)
    around=dict(id='osm_1151227572.0:island',nodes=[walk['nodes'][0],island],kind='골목',layer=0)
    g.edges.extend([cross,around])
    walk['nodes'][0]=island
    cross_w=[836.01,598.68]
    split=[845.09,595.69]
    slab(cross,[[835.00,594.55],cross_w,split,[847.09,594.79],
                [844.80,590.52],[842.60,591.46]],[])
    start(approach,[s([835.00,594.55],cross_w,5.56)]+approach['rows'][-2:])
    # Match the long curb to the station of each GSI bend. Sample the
    # carriageway and pavement together rather than offsetting two paths.
    # Outer path edge, two shared kerbs, far path edge, pavement level.
    track=by['osm_680062761.0:5']
    stations=[
        ([829.893,595.324],[832.98,592.79],[841.56,589.57],[843.82,588.43],5.56),
        ([827.28,589.94],[831.30,589.83],[840.30,587.02],[842.92,585.62],5.55),
        ([821.03,577.04],[825.24,578.12],[834.18,575.00],[837.06,574.26],5.54),
        ([817.08,570.153],[819.76,567.28],[828.30,563.92],[831.09,562.39],5.55),
        ([811.53,560.47],[813.93,556.52],[822.73,553.25],[825.04,552.24],5.56),
        ([806.15,551.07],[809.00,547.96],[819.20,546.57],[821.42,545.04],5.58),
        ([800.29,540.85],[803.39,537.40],[812.93,535.74],[815.844,534.177],5.59),
        ([794.62,530.97],[797.98,527.01],[806.54,523.52],[809.05,521.90],5.63),
        ([791.685,521.165],[792.71,517.20],[799.26,514.56],[803.62,511.94],5.67),
        ([787.70,513.20],[790.45,513.57],[797.64,511.60],[802.01,508.99],5.675)]
    sections=[([835.00,594.55],[842.60,591.46],[844.80,590.52],5.56)]
    sections.extend((a,b,c,z) for _,a,b,c,z in stations)
    start(south,[s(b,a,z) for a,b,c,z in sections]+south['rows'][-2:])
    track['rows']=track['rows'][:2]+[s(a,b,z) for a,b,_,_,z in reversed(stations)]+track['rows'][-2:]
    approach['paving']=[[835,594.55,5.56],[834.45,594.83,5.666],[832.63,594.48,5.666],
                        [832.98,592.79,5.56]]
    track['paving']=[[787.358,508.538,5.75],[787.368,507.974,5.75],[787.754,507.763,5.701],
                     [788.34,508.251,5.701],[788.629,508.925,5.675],
                     [790.027,512.582,5.675],[790.45,513.57,5.675]]
    start(walk,[s(c,b,z) for a,b,c,z in sections]+walk['rows'][-2:])
    walk['source']+=' / 2201 north frontage, clearance at EPB_0475 and EPB_0444 estimated'
    south['paving']=[[*sections[-1][1],sections[-1][3]],
                     [796.350,509.121,5.675],[796.277,508.842,5.675],
                     [796.935,508.607,5.61],[797.309,509.394,5.61]]
    around.update(shared_start=True)
    end(around,walk_start(by,around,nodes)+[
        s([852.28,599.16],[852.16,601.25],5.45),
        s([851.33,598.94],[850.47,600.85],5.46),
        s([850.37,598.30],[849.01,599.97],5.48),
        s([847.09,594.79],split,5.56)])

    # Use the road-side elevations; DEM cells on the outside of this walk
    # include the rail embankment, up to 1.5 m above the pedestrian route.
    along=[([832.96,599.97],[834.73,599.01],cross_w,split,5.56),
           ([834.256,602.733],[836.46,601.67],[836.46,601.67],[847.63,599.09],5.64),
           ([837.13,608.14],[839.48,607.07],[839.48,607.07],[849.50,603.78],5.73),
           ([840.36,614.24],[842.72,613.16],[842.72,613.16],[850.84,607.17],5.81),
           ([842.967,619.147],[845.35,618.08],[845.35,618.08],[851.97,610.40],5.91)]
    # Match the existing gate of the adjoining subway mouth.
    end(rail,rail['rows'][:2]+[s(a,b,z) for a,b,_,_,z in along[1:]])
    rail['paving']=[[834.73,599.01,5.666],[835.63,598.56,5.666],
                    [836.01,598.68,5.56],[836.46,601.67,5.64]]
    start(west,[s(d,c,z) for _,_,c,d,z in reversed(along)])
    end(west,west['rows'])

    # The transverse road and the east sidewalk have a common edge at the
    # bend. Split the walk at the southeast corner to retain the graph.
    bend=s([860.65,617.02],[866.177,616.315],5.91)
    corner=place(bend)
    far=dict(id='osm_1151224315.0:outer',nodes=[corner,verge['nodes'][1]],layer=0,kind='골목')
    g.edges.append(far)
    verge['nodes'][1]=corner
    verge['rows']=verge['rows'][:2]+[s([861.36,613.20],[866.93,614.55],5.68),bend]
    start(market,[s(bend[3:5],[853.48,610.10],5.91),
                  s([861.36,613.20],[855.26,607.78],5.68)]+market['rows'][-2:])
    # The middle of the intersection is a single level slab. Do not bridge
    # the curved wedge of the island between the two incoming carriageways.
    slab(deck,[[842.967,619.147],[843.424,622.711],[849.489,632.470],
               [851.097,631.995],[853.24,630.22],[861.93,624.30],
               [860.89,620.86],[860.65,617.02],[853.48,610.10],[852.80,610.03],
               [851.97,610.40],[845.35,618.08]],[0,2,8,9])

    # Northern outlet. At the survey limit terminate all three strips at
    # y=640, preserving the measured turn along the eastern property line.
    strips=[
        ([851.097,631.995],[853.24,630.22],[861.93,624.30],[866.079,625.888],5.91),
        ([851.960,632.004],[853.97,631.06],[863.125,626.13],[866.985,627.7385],6.015),
        ([852.571,632.501],[854.70,631.90],[864.32,627.96],[867.891,629.589],6.12),
        ([854.471,635.49],[856.86,635.07],[867.62,632.24],[871.008,633.99],6.28),
        # Clip the two oblique GSI boundaries independently. Keep each
        # internal curb continuous with the preceding stretch of sidewalk.
        ([856.576,638.802],[858.828,638.802],[870.55,637.513],[874.416,638.802],6.437),
        ([857.447,640.0],[859.46,640.0],[871.96,640.0],[875.264,640.0],6.48)]
    start(outer,[s(a,b,z) for a,b,_,_,z in strips])
    end(avenue,[s(c,b,z) for _,b,c,_,z in reversed(strips)])
    far['rows']=[bend,s([860.89,620.86],[865.512,621.095],5.91)]+[
        s(c,d,z) for _,_,c,d,z in strips]
    for edge in (outer,avenue,far):
        n=edge['nodes'][0 if edge is avenue else 1]
        row=edge['rows'][0 if edge is avenue else -1]
        relocate(g,nodes,n,row[:3])

    # The GSI elevated rail runs between the two breaks in the road edges.
    # The additional few metres beyond its western portal belong at grade.
    exit_row=s([837.669,630.753],[843.615,639.91],6.10)
    stop=under['nodes'][1]
    portal=place(exit_row)
    under.update(nodes=[lip,portal],kind='지하도',layer=-1)
    start(under,[s([843.424,622.711],[849.489,632.470],5.91),
                 s([840.52,626.74],[846.47,636.15],6.02),exit_row])
    tail=dict(id='osm_1384191899.0:outer',nodes=[portal,stop],kind='찻길',layer=0,
              rows=[exit_row,s([831.38,640.0],[841.12,640.0],6.155)])
    relocate(g,nodes,stop,tail['rows'][-1][:3])
    g.edges.append(tail)
    for edge in (track,deck,under,tail,far,verge,rail,outer,west,south,cross,approach,walk,
                 around,market,avenue):
        for key in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            edge.pop(key,None)
        edge.update(source=source,estimated=True,keep_sections=True,steps=0)
    market_mouth(by,around,cross)


def walk_start(by,around,nodes):
    # Opposite lip of the already surveyed market crossing.
    pad=by['osm_1151227571.0:0']['paving']
    lip=s(pad[2][:2],pad[3][:2],pad[2][2])
    return [guide(nodes[around['nodes'][0]],lip),lip]


def market_mouth(by,west,cross):
    # The two 2201 house lines meet the existing alley on opposite
    # sides of the same turn. The traffic island lies to the north.
    alley=by['gsi_rdcl_211.0:1']['rows']
    apron=by['osm_1151227571.0:0']
    east=by['osm_1151227572.0:0']

    def edge(rows,i):
        return [r[i:i+2]+[r[2]] for r in rows]

    west['paving']=[*edge(west['rows'][1:-1],3),cross['paving'][4],
                    [845.357,590.326,5.56],
                    *edge(alley[19:0:-1],5)]
    west['paving_sides']=[5,6]
    apron['paving_sides']=[3]
    east['paving']=[*edge(alley[1:15],3),[855.492,587.975,5.62],
                    *edge(east['rows'][-6:-2],3)]
    east['paving_sides']=[13,14]
    for arm in (west,east):
        arm['source']+=' / GSI 2201 market mouth, clearances and crossfalls estimated'
