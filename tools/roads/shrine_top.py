"""The last flight ends below the school alley, not in the junction."""
import numpy as np
from shapely.geometry import LineString, Point
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section
from survey import world, terrain


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN073:2' not in by:return
    flight,school,lane=[by[k] for k in ('LN073:2','LN051','LN059')]
    # N117 looks east through the fence corner. Keep the two surveyed
    # turns of the alley and stop the school road before it crosses them.
    ring=[[285.78,166.19],[284.29,167.77],[284.05,168.285],
          [288.71,169.78],[289.50,168.05],[285.99,165.775]]
    # The old node lay near the fence. Follow the through line across
    # the landing so the uphill route does not detour into the alley.
    relocate(g,nodes,lane['nodes'][0],[286.76,168.04,17.731])
    join=junction(g,nodes[lane['nodes'][0]],ring,
                  'N117 N119 / GSI 2221 / N136 lower risers estimated')
    original_count=len(lane['rows'])
    tail=lane['rows'][12:]
    join(lane,0,[section((284.87,165.94),(283.69,167.60),17.774)]+tail,lane['nodes'][1])
    strip=lane['paved_strip']
    for limit in ('first','last'):
        strip[limit]+=len(lane['rows'])-original_count
    cap(nodes,school,ring,2,school['rows'][:25])
    for r in school['rows'][14:-2]:
        mid=(np.array(r[3:5])+r[5:7])/2
        weight=np.clip((174.2-r[1])/4.5,0,1)
        r[:2]=np.round(r[:2]+weight*(mid-r[:2]),3).tolist()
    # N110 h225/h270: continuous sloped footing beneath the fence.
    # Spacing the fence samples by the opposite doorway squeezed 4 cm
    # of fall into just 8 cm. Use the drop along the fence itself.
    run=school['rows'][14:20]
    fence=LineString([r[5:7] for r in run])
    for r in run[1:-1]:
        t=(r[2]-run[0][2])/(run[-1][2]-run[0][2])
        r[5:7]=np.round(fence.interpolate(t,normalized=True).coords[0],3).tolist()
    school['source']+=' / N110 fence return'

    # N131 shows close-set noses below the white house. N119 looks
    # down a ramp to the rail end. Locate each nose by distance along
    # the original spine, retaining both GSI margins and the side exit.
    lane_data=next(e for e in world['lanes'] if e['id']=='LN073')
    spine=LineString(np.array(lane_data['pts'])[:,:2])
    old=np.array(flight['rows'])
    t=np.array([spine.project(Point(r[:2])) for r in old])
    stairs=next(s for s in lane_data['segs'] if s['kind']=='계단')
    marks=np.array([d for d in stairs['edges_t'] if d>t[1]])
    def at(d,z,step):
        xy=[np.interp(d,t,v) for v in old.T]
        return section(xy[3:5],xy[5:7],z,step,center=xy[:2])
    # The DEM resolves the run, not individual stones. Use its trend
    # only as a small correction to the rise between known levels.
    points=np.array([spine.interpolate(d).coords[0] for d in marks])
    h=terrain(*points.T)
    bottom,top=old[1,2],stairs['z'][1]
    linear=np.linspace(bottom,top,len(marks)+1)[1:]
    levels=linear+.08*(h-linear)
    levels[-1]=top
    rows=flight['rows'][:2]+[at(d,z,1) for d,z in zip(marks,levels)]
    for d,z in [(36.12,16.80),(37.62,17.03),(38.12,17.07),
                (39.10,17.245),(40.10,17.44)]:
        rows.append(at(d,z,0))
    # At the bend the last old tread swung across the left drain.
    # Continue along the two GSI edges to keep the inside run open.
    rows.append(section([286.37,165.02],[289.88,167.22],17.58))
    cap(nodes,flight,ring,4,rows)
    flight.update(steps=len(marks),source='field: N131 N119 / world_v11 LN073 edges_t + DEM1 / individual rises and upper slope estimated')
    flight.pop('max_dem_delta',None)
