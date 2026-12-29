"""The last flight ends below the school alley, not in the junction."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section


def school_descent(g,nodes,school,outer,landing):
    """N103 to N119, metres across the upper flight and down the approach."""
    top=np.array([276.0826,190.6436])
    def xy(a,t):
        return np.round(top+[.9375*a+.3481*t,.3481*a-.9375*t],3).tolist()
    def band(t,e,w,h):
        return section(xy(e,t),xy(w,t),h)
    def add_node(pt):
        n,z=g.node(pt[:2],pt[2])
        assert n==len(nodes) and z==pt[2]
        nodes.append(list(pt))
        return n

    # The fence turns out at the two school gate posts. The opposite
    # channel bends behind the downspout rather than following the eaves.
    outer[4:9]=[xy(4.02,12.16),xy(-2.12,12.16),xy(-2.41,11.30),
                xy(-2.525,10.72),xy(-2.435,10.25)]
    rows=school['rows'][:1]+[section(outer[4],outer[5],18.85)]
    rows.extend(band(*cut) for cut in [
        (12.58,4.006,-2.03,18.828),(12.95,3.91,-1.97,18.794),
        (13.40,3.49,-1.92,18.750),(13.94,3.12,-1.87,18.664),
        (14.36,3.104,-1.82,18.608),(14.91,3.14,-1.78,18.561),
        (15.38,3.162,-1.73,18.509),(15.94,3.206,-1.68,18.459),
        (16.44,3.284,-1.64,18.419),(16.81,3.35,-1.61,18.377),
        (17.16,3.395,-1.59,18.324),(17.66,3.462,-1.56,18.256),
        (18.04,3.522,-1.525,18.207)])
    # Keep the line of travel fair where the drainage seam kinks.
    for row in rows[1:]:
        edge=np.subtract(row[5:7],row[3:5])
        t=(np.array(row[:2])-top)@[.3481,-.9375]
        target=xy(.764+.042*(t-12.16),t)
        ratio=np.subtract(target,row[3:5])@edge/(edge@edge)
        row[:2]=np.round(row[3:5]+ratio*edge,3).tolist()
    ring=[xy(3.556,18.548),xy(3.592,20.117),xy(-1.16,20.117),xy(-1.46,18.548)]
    pivot=xy(1.078,19.33)+[18.146]
    end=school['nodes'][1]
    school['nodes'][1]=add_node(pivot)
    cap(nodes,school,ring,3,rows)
    school['source']='field: N103/107/110 gate posts + gutter; slope and covered banks estimated'
    branch=junction(g,pivot,ring,'N107/110 threshold and three door steps; camera scale estimated',[0,1,3])
    door=dict(id='N110:door',kind='계단',steps=4,layer=0)
    lower=dict(id='LN051:lower',kind='비탈',steps=0,layer=0)
    g.edges.extend([door,lower])
    lip=[section(xy(a,t),xy(b,u),z,1) for a,t,b,u,z in [
        (3.601,18.548,3.648,20.117,18.277),
        (3.869,18.567,3.881,20.111,18.485),
        (4.158,18.565,4.173,20.105,18.653),
        (4.491,18.550,4.490,20.092,18.856)]]
    stop=section(xy(5.08,18.54),xy(5.15,20.15),18.856)
    branch(door,0,lip+[stop],add_node(stop[:3]))
    # N119 sees the taper beside the bench. Stop following the fence
    # before the left branch of the GSI 2221 fork opens out.
    tail=[band(*cut) for cut in [
        (20.51,3.539,-1.064,18.112),(21.06,3.552,-.92,18.071),
        (21.86,3.56,-.713,17.988),(22.44,3.55,-.57,17.911),
        (22.86,3.544,-.48,17.835),(23.19,3.590,-.414,17.795),
        (23.44,3.74,-.357,17.766)]]
    branch(lower,1,tail,end)
    cap(nodes,lower,landing,2,lower['rows'])
    lower['source']='field: N107/110 fence + N119 bench; GSI 2221 opening and concealed strip estimated'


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
    school_descent(g,nodes,school,by['school-stair']['junction'],ring)
    # Six visible fragments through the gate at N137, then fifteen from
    # the other side at N131. Registration across the occlusion is uncertain.
    # These are fitted edges, not the recorded pixel traces in photo_steps.
    cuts=[
        (292.111,155.212,295.350,156.822,13.626),
        (291.972,155.490,295.216,157.080,13.778),
        (291.825,155.769,295.067,157.355,13.935),
        (291.676,156.051,294.913,157.637,14.094),
        (291.520,156.341,294.748,157.927,14.256),
        (291.364,156.627,294.578,158.221,14.415),
        (291.212,156.904,294.404,158.518,14.572),
        (291.061,157.164,294.231,158.794,14.732),
        (290.875,157.431,294.050,159.075,14.891),
        (290.747,157.718,293.865,159.355,15.049),
        (290.606,157.979,293.742,159.608,15.213),
        (290.485,158.250,293.571,159.880,15.376),
        (290.416,158.572,293.473,160.132,15.534),
        (290.304,158.890,293.329,160.407,15.699),
        (290.137,159.176,293.006,160.607,15.861),
        (290.014,159.489,292.868,160.916,16.029),
        (289.860,159.810,292.755,161.193,16.213),
        (289.716,160.077,292.648,161.462,16.407),
        (289.566,160.342,292.506,161.745,16.585),
        (289.409,160.616,292.372,162.030,16.754),
        (289.250,160.893,292.235,162.325,16.927),
    ]
    rows=flight['rows'][:2]+[
        section((292.083,154.006),(295.715,155.701),13.47),
        section((292.114,154.654),(295.544,156.319),13.47)]
    rows.extend(section((x,y),(u,v),z,1) for x,y,u,v,z in cuts)
    # Flare out past the N119 drain and preserve the school landing.
    rows.extend([
        section((288.955,161.367),(292.098,162.819),16.985),
        section((288.448,161.955),(291.866,163.509),17.066),
        section((287.964,162.534),(291.503,164.234),17.166),
        section((287.498,163.161),(291.126,164.958),17.267),
        section((287.106,163.791),(290.665,165.765),17.371),
        section((286.701,164.373),(290.261,166.388),17.461),
        section((286.37,165.02),(289.88,167.22),17.58)])
    cap(nodes,flight,ring,4,rows)
    flight.update(steps=len(cuts),source='field: N137 gate fragments + N131 upper flight / N119 drain / count, hidden ends and levels estimated')
    flight.pop('max_dem_delta',None)
