"""Trace the narrow return above the 459 m lane between both GSI margins."""
from arcade_end import junction
from east_hill_run import noses
from field import section as s


def relocate(g,nodes,n,xyz):
    old=tuple(nodes[n][:2])
    assert g.nodes[old][0]==n and tuple(xyz[:2]) not in g.nodes
    del g.nodes[old]
    nodes[n]=xyz
    g.nodes[tuple(xyz[:2])]=[n,xyz[2]]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_234829116.0:0' not in by:return
    climb,lane=[by[f'osm_234829116.0:{k}'] for k in (0,1)]
    west=by['osm_680068776.0']
    tip,base=climb['nodes']
    relocate(g,nodes,base,[599.57,458.48,42.18])
    relocate(g,nodes,tip,[600.2565,472.2015,48.81])
    source='field: GSI 2221 outline / DEM1 estimated switchback, landings and risers'
    ring=[[600.568,459.807],[601.078,458.094],[599.83,456.93],[598.45,458.15],
          [598.34,458.37],[599.59,459.45]]
    arm=junction(g,nodes[base],ring,source)
    # Stationing starts at the foot. The previous OSM dead end falls
    # outside the GSI corridor, above its first turn.
    tail=noses([ring[4],[596.32,460.83]],[ring[5],[597.51,461.99]],
               42.18,44.22,[(1,.085),(7,.51),(13,.94)])
    tail.extend([s([595.866,461.355],[597.39,462.17],44.22),
                 s([595.86,461.969],[597.32,462.34],44.22),
                 s([596.55,463.02],[597.49,462.78],44.22)])
    tail+=noses([[596.55,463.02],[596.99,463.69],[600.52,469.10]],
                [[597.49,462.78],[597.85,463.32],[601.19,468.54]],
                44.22,47.23,[(1,.052),(9,.347),(14,.61),(19,.948)])
    tail.extend([s([601.16,470.07],[602.311,470.258],47.23),
                 s([601.11,470.23],[602.02,470.69],47.23)])
    tail+=noses([[601.11,470.23],[599.83,471.706]],[[602.02,470.69],[600.683,472.697]],
                47.23,48.81,[(1,.067),(6,.496),(10,.87)])
    tail.append(s([599.83,471.706],[600.683,472.697],48.81))
    arm(climb,4,tail,tip)
    # Match the two sloping approaches to the landing. Eastward the
    # ground levels off after the first six metres.
    end=s([605.25,460.1],[606.127,458.759],40.95)
    tail=noses([ring[0],end[3:5]],[ring[1],end[5:7]],42.18,40.95,
               [(1,.122),(4,.41),(8,.91)])+[end]
    tail.extend([s([607.51,462.04],[608.41,460.77],41.08),
                 s([611.12,465.14],[612.46,464.33],40.91),
                 s([615.09,468.55],[616.13,467.55],40.45)])
    tail.extend([s([617.18,470.34],[618.13,469.31],40.26),
                 s([617.841,470.907],[618.42,469.44],40.10,1),
                 s([618.423,470.993],[618.732,469.626],39.94,1),
                 s([619.23,471.12],[619.46,469.75],39.78,1)])
    rest=[r for r in lane['rows'] if r[0]>619.9]
    rest[0][2]=39.62
    rest[1][7]=0
    arm(lane,0,tail+rest,lane['nodes'][1])
    approach=[r for r in west['rows'] if r[0]<598.2]
    approach[-1][2]=42.18
    west.update(shared_end=True,end_mouth=2,rows=approach+[
        s([597.963,457.656],[599.28,456.389],42.18),s(ring[3],ring[2],42.18),
        s([599.31,458.71],[599.83,458.25],42.18)])
    for e in (climb,lane,west):
        e.update(steps=sum(row[7] for row in e['rows']),source=source,estimated=True,keep_sections=True)
        for key in ('rounded_corners','measured_sections','survey_sections'):
            e.pop(key,None)

    # At the upper fork the 2221 margins form a wide triangle. The
    # stone stairs continue southeast, not up the north side street.
    ridge,down=[by[f'osm_123167321.0:{k}'] for k in (2,3)]
    side=by['osm_665815456.0:0']
    n=down['nodes'][0]
    z=nodes[n][2]
    apron=[[605.427,515.337],[602.31,512.46],[599.009,516.008],
           [601.193,519.467],[601.25,519.99],[605.002,520.734]]
    src='field: GSI 2221 / RDCL stone steps / DEM1 estimated ridge profile'
    fork=junction(g,nodes[n],apron,src)
    r=ridge['rows'][0]
    tail=noses([r[3:5],[592.753,524.905],[597.216,522.495],apron[3]],
               [r[5:7],[590.39,521.29],[594.784,519.157],apron[2]],
               r[2],z,[(1,.043),(6,.26),(12,.443),(16,.654),(20,.764),(24,.851),(28,.958)])
    ridge.update(shared_end=True,end_mouth=2,source=src,rows=[r]+tail+[
        s(apron[3],apron[2],z),s([603.06,515.72],[602.62,515.10],z)])
    fork(down,0,down['rows'][1:],down['nodes'][1])
    # The first four metres north are essentially level. Do not repeat
    # the descending steps across the opening.
    def add(xyz):
        i=g.node(xyz[:2],xyz[2])[0]
        assert i==len(nodes)
        nodes.append(xyz)
        return i

    split=add([603.98,527.04,54.66])
    stop=add([612.348,525.964,50.09])
    mouth=[[601.99,528.74],[604.92,528.48],[604.925,528.343],
           [605.69,525.896],[605.65,525.59],[601.86,525.73]]
    north=dict(id='ridge:north',kind='계단',layer=0)
    spur=dict(id='ridge:blind',kind='계단',layer=0)
    g.edges.extend([north,spur])
    src='field: GSI 2221 / DEM1 estimated north lane and side stairs'
    turn=junction(g,nodes[split],mouth,src)
    side_tail=noses([apron[4],mouth[5]],[apron[5],mouth[4]],
                    z,54.66,[(1,.10),(5,.38),(11,.94)])
    onward=side['nodes'][1]
    continuation=[r for r in side['rows'] if r[1]>535]
    fork(side,4,side_tail+[s(mouth[5],mouth[4],54.66),
                           s([603.66,527.05],[604.30,527.03],54.66)],split)
    side.update(shared_end=True,end_mouth=4,source=src)
    end=continuation.pop(0)
    tail=noses([mouth[0],[602.433,530.895],end[3:5]],
               [mouth[1],[605.62,532.769],end[5:7]],54.66,end[2],
               [(1,.16),(5,.56),(12,.96)])
    end[7]=0
    turn(north,0,tail+[end]+continuation,onward)
    # GSI traces a closed end, the 1 m DEM falls 4.57 m to it.
    tail=noses([mouth[2],[612.46,527.07]],[mouth[3],[612.236,524.858]],
               54.66,50.09,[(1,.073),(5,.30),(14,.586),(24,.826),(28,.928)])
    turn(spur,2,tail+[s([612.46,527.07],[612.236,524.858],50.09)],stop)
    for e in (side,ridge,down,north,spur):
        e.update(estimated=True,steps=sum(r[7] for r in e['rows']),keep_sections=True)
