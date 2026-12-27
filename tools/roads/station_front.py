"""N365 / N369 / N370: station frontage and the return to the subway."""
from field import section


def fence(g):
    # OSM links to the indoor corridor through the present planter.
    # Remove the guessed doorstep and its automatic spurs as a unit.
    private={'side13:0','side13:1','w751921464-0'}
    pins={n for e in g.edges if e['id'] in private for n in e['nodes']}
    for e in g.edges.copy():
        if e['id'] in private or (e['source'].startswith('snap:') and pins.intersection(e['nodes'])):
            g.edges.remove(e)
    for k in ('side13','w751921464'):
        g.omit.append([k,'N369·370 화단과 울타리 연속. 역 내부 출입구 미확인으로 보류'])


def frontage(edges):
    by={e['id']:e for e in edges}
    if 'station-fork' not in by:return
    lane=by['LN010:0']
    turn=by['LN142']
    front=by['station-fork']
    subway=by['station-n:0']
    exit_path=by['station-n:1']
    west=by['road36']['rows']
    east=by['road37']['rows']
    for e in (lane,turn,front,subway,exit_path):
        e.update(source='field: N369/370/365 GSI 2221, parking edge and station return estimated',estimated=True)
        for key in ('rounded_corners','measured_sections','survey_sections'):e.pop(key,None)
    # GSI's southern edge turns north at x=37.6. The opposite edge
    # continues beyond it, alongside the car bays seen from N370.
    lane['rows']=[
        section((38.81,12.03),(38.49,14.81),2.877,center=(38.65,13.42)),
        section((38.13,11.81),(37.94,14.83),2.878),
        section((37.63,11.61),(37.54,14.85),2.878),
        section((37.28,11.56),(37.24,14.85),2.875)
    ]+[r for r in lane['rows'] if r[0]<37]
    lip=lane['rows'][0]
    turn['rows']=[
        section((41.02,14.04),(41.63,12.36),2.977,center=(41.4,12.67)),
        section((40.69,14.04),(41.17,12.18),2.961),
        section((40.31,14.12),(40.66,12.01),2.942),
        section((39.84,14.33),(40.22,11.91),2.924),
        section((39.31,14.60),(39.81,11.89),2.908),
        section((38.87,14.75),(39.32,11.94),2.889),
        section(lip[5:7],lip[3:5],lip[2],center=lip[:2])]
    for e in (lane,turn,front,by['LN010:1']):e['pedestrian_strip']=True
    # The east footpath ends on the sloping wall of B2306. Hold the
    # inside margin clear of that face up to the subway mouth.
    front['rows']=[turn['rows'][0],
        section((41.44,14.11),(42.11,12.61),2.96),
        section((42.03,14.33),(42.75,12.93),2.938),
        section((43.4,15.03),(44.13,13.61),2.898),
        section((46.23,16.45),(46.97,15.0),2.837),
        section((48.38,17.56),(48.97,16.18),2.795),
        section((49.16,18.08),(49.84,16.72),2.773,center=(49.5,17.4))]
    # One paved area spans the parking bays, short turn and crossing.
    # Its west boundary is the surveyed return at N366. Its eastern
    # boundary abuts the final full section below the post box.
    i=next(i for i,r in enumerate(subway['rows']) if r[1]>16.45)
    cut=subway['rows'][i]
    subway['rows']=subway['rows'][:i+1]+[section((49.01,17.14),(49.99,17.66),2.773)]
    subway['shared_end']=True
    west[-1][5:7]=[44.82,16.96]
    east[-1][3:7]=west[-1][5:7]+west[-1][3:5]
    for r in west[2:-1]:
        if r[0]>39:r[5:7]=[r[0],16.96]
    for r in east[:-1]:
        if r[0]<51.1:r[3:5]=[r[0],round(16.96+.11*(r[0]-44.82)+max(0,1-abs(r[0]-48.6)/2.4)*1.24,3)]
    def rim(rows,k):
        return [r[k:k+2]+[r[2]] for r in rows]
    pavement=rim(by['LN010:1']['rows'][1:],3)+rim(lane['rows'][-2::-1],5)
    pavement+=rim(turn['rows'][-2::-1],3)+rim(front['rows'][1:-1],3)
    pavement+=rim([front['rows'][-2]],5)
    pavement+=rim([cut],3)+rim([cut],5)
    pavement+=rim([r for r in east[:-1] if r[0]<51.1],3)+rim(west[:0:-1],5)
    front['paving']=pavement
    front['shared_end']=True
    exit_path['on_paving']=front['id']
