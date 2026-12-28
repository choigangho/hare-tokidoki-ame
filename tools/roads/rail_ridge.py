"""Two N271 landings and the missing ridge connection above the tiled lane."""
import sys
from survey import ROOT
from arcade_end import junction
from east_switchback import relocate
from east_passage import cap
from field import section as s
from west_turn import set_rows


def ridge_paving(rows):
    """Paved margins inside the GSI corridor, not the full width between lots."""
    import numpy as np
    from scipy.interpolate import CubicSpline, PchipInterpolator
    from crossings import sightline
    from east_elbows import follow_bend

    cuts=np.asarray(rows)
    assert len(rows)==37 and np.allclose(cuts[1,3:5],[118.62,85.54])
    # Insets in metres from the wall and house sides. The shoulder by the
    # pipe ends before the metal screen. Keep both existing junction lips.
    anchors=np.array([
        (1,0,0),(3,.44,.15),(6,.55,.24),(10,.50,.31),
        (14,.36,.40),(17,.22,.56),(20,.32,.47),
        (23,.49,.32),(27,.43,.35),(31,.40,.29),(35,0,0)])
    stations=anchors[:,0].astype(int)
    left,right=cuts[stations,3:5],cuts[stations,5:7]
    across=(right-left)/np.linalg.norm(right-left,axis=1)[:,None]
    banks=CubicSpline(stations,np.c_[left+across*anchors[:,1:2],
                                     right-across*anchors[:,2:3]])
    # N271 and N267 show uninterrupted pavement, no abrupt fall at the lip.
    mid=(cuts[1:,3:5]+cuts[1:,5:7])/2
    run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    grade=PchipInterpolator(run[[0,11,14]],cuts[[1,12,15],2])
    for i in range(2,35):
        a,b=banks(i).reshape(2,2)
        rows[i]=s(a,b,grade(run[i-1]) if i<12 else cuts[i,2])
    sightline(rows[:6])
    follow_bend(rows[1:11])
    follow_bend(rows[27:])


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN011:0' not in by:return
    sys.path.append(str(ROOT/'tools/world'))
    import tile_pass,ridge_link,bay_stairs
    west,mid,east,up,low=[by[k] for k in
        ('R33w','R33e','R39','LN127','LN011:0')]
    a,b=mid['nodes']
    top=up['nodes'][0]
    relocate(g,nodes,a,[115.57,81.64,29.33])
    relocate(g,nodes,b,[119.10,83.61,29.15])
    relocate(g,nodes,top,[98.85,100.725,39.95])
    src='N271/N267 + bay_stairs, tile_pass mouths / interpolated apron'
    bank=[[116.52,83.26],[117.30,81.65],[115.13,79.98],[114.09,81.14],
          [114.51,81.25],[115.99,82.63]]
    toe=[[118.62,85.54],[120.43,84.38],[120.18,83.40],[119.16,82.39],
         [118.52,82.31],[117.70,84.30]]
    rows=west['rows'][:43]
    cap(nodes,west,bank,2,rows)
    junction(g,nodes[a],bank,src)(mid,0,[
        s([117.02,83.47],[117.69,81.90],29.27),
        s([117.38,83.90],[118.10,82.11],29.21)],b)
    cap(nodes,mid,toe,4,mid['rows'])
    junction(g,nodes[b],toe,src)(east,0,east['rows'][4:],east['nodes'][1])
    import bay_lane
    bay_lane.fit(g,nodes,bay_stairs.courses(ROOT/'game/assets/map/world_v11.json'),toe)
    for edge in (west,mid,east):set_rows(edge,edge['rows'],src)

    ridge_paving(east['rows'])
    east['source']+=' / N267,N261,N255,N249 estimated paving and grade'

    # The courses run uphill, opposite our direction. Transfer the riser
    # flag with its interval, not with its original endpoint.
    def reverse(courses):
        return [s(*p,h,int(step)) for p,q,h,k,step in reversed(courses)]
    seam=s([99.08,101.49],[98.62,99.96],39.95)
    flight=tile_pass.courses(ROOT/'game/assets/map/world_v11.json')
    cap(nodes,up,bank,4,[seam]+reverse(flight[3:-2])+[
        s([115.85,82.77],[114.49,81.39],29.33,1),
        s([115.92,82.70],[114.50,81.32],29.33)])
    # N271 h315, column 256. The last two edges project near 496/571
    # px, not 513/549. The truncated last run belongs to this whole
    # flight. Keep the landing and levels and follow each curved margin.
    from shapely.geometry import LineString
    lower=up['rows'][-17:-3]
    assert len(lower)==14 and sum(r[7] for r in lower)==13
    for j in (3,5):
        side=LineString([r[j:j+2] for r in lower])
        for i,r in enumerate(lower[1:-1],1):
            r[j:j+2]=[round(v,3) for v in side.interpolate(i/13,normalized=True).coords[0]]
    for r in lower[1:-1]:
        r[:2]=s(r[3:5],r[5:7],r[2])[:2]
    set_rows(up,up['rows'],'tile_pass.courses / N271 lower flight and ridge seam')

    n=g.node([73.79,112.08],41.09)[0]
    assert n==len(nodes)
    nodes.append([73.79,112.08,41.09])
    high=dict(id='LN011:ridge',nodes=[low['nodes'][0],n],kind='계단',layer=0)
    link=dict(id='ridge-link',kind='계단',layer=0)
    g.edges.extend([high,link])
    ring=[[74.72,112.17],[74.21,111.44],[72.95,112.10],[73.51,113.22],[74.78,112.42]]
    src='N191 lane_net + ridge_link.courses / estimated fork'
    rows=low['rows']
    cap(nodes,high,ring,3,rows[:30]+[s([74.88,112.59],[73.61,113.39],41.09,1),s([74.83,112.50],[73.56,113.31],41.09)])
    set_rows(high,high['rows'],src)
    arms=junction(g,nodes[n],ring,src,[0,1,3])
    arms(link,0,reverse(ridge_link.courses()[2:])+[seam],top)
    rows=[s([74.04,111.19],[72.77,111.88],41.09)]+rows[35:]
    for i,row in enumerate(rows[1:15]):
        row[2]=round(row[2]+.67*(14-i)/14,3)
    arms(low,1,rows,low['nodes'][1])
    # Keep the short 2221 jog in the west bank of the descent. Walk
    # into the flared section before returning to the lower centreline.
    from east_elbows import follow_bend
    from crossings import sightline
    follow_bend(low['rows'][:8])
    # The branch turns past the shared corner, then opens on the right.
    lip=link['rows'][1]
    lip[:2]=[round(.4*a+.6*b,3) for a,b in zip(lip[3:5],lip[5:7])]
    sightline(link['rows'][1:5])
    for edge in (low,link):set_rows(edge,edge['rows'],src)
