"""LN146 under the canopy. The side path ends below B2247's door steps."""
import numpy as np
from arcade_end import reverse,junction
from field import section,replace
from survey import world


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'join74' not in by:return
    west,east,path=[by[k] for k in ('LN146:0','LN146:1','side8')]
    g.edges.remove(by['join74'])
    g.omit.append(['join74','LN146 삼거리 참과 side8 첫 디딤으로 대체'])
    old=west['rows']
    c=old[-1][:3]
    # GSI north edge breaks at 18.66,157.22. Keep the south edge on
    # the 17.06,156.47 to 26.15,148.58 straight.
    ring=[[17.299,156.302],[17.633,157.437],[18.43,157.26],
          [19.16,156.804],[19.673,156.377],[18.596,155.137]]
    arm=junction(g,c,ring,'LN146 GSI 2221 / lane_net, B2247 fork estimated')
    tail=[]
    for i in range(len(old)-3,-1,-1):
        row=reverse(old[i])
        row[7]=old[i+1][7]
        tail.append(row)
    arm(west,0,tail,west['nodes'][0])
    arm(east,4,east['rows'][3:],east['nodes'][1])
    # Fit the two runs separately to DEM and the walk grid. Turn on
    # level ground at the change in slope near y=161.
    rows=[]
    for i,(x,y,z) in enumerate([
        (19.07,157.38,48.24),(19.31,157.65,48.41),(19.56,157.91,48.58),
        (19.82,158.17,48.75),(20.09,158.43,48.92),(20.36,158.68,49.09),
        (20.62,158.92,49.26),(20.87,159.14,49.43),(21.11,159.35,49.60),
        (21.34,159.56,49.77),(21.56,159.77,49.94),(21.78,159.98,50.10),
        (21.98,160.19,50.26),(22.17,160.41,50.42),(22.35,160.65,50.58)]):
        delta=np.array([-.32,.32]) if i<13 else np.array([-.36,.27])
        rows.append(section([x,y]+delta,[x,y]-delta,z,1))
    rows.append(section((22.24,161.13),(23.16,160.88),50.58))
    stair=next(h for h in world['houses'] if h['id']=='B2247')['door']['stair']
    for i,y in enumerate([161.33,161.58,161.82,162.05,162.27,162.48,
                          162.69,162.90,163.11,163.32,163.53,163.74,
                          163.95,164.16,164.37,164.58,164.79,165,165.21],1):
        x=np.interp(y,[161.33,162.5,164,164.79,165.21],[22.72,22.75,22.48,22.12,22.03])
        rows.append(section((x-.45,y),(x+.45,y),50.58+(stair['z0']-50.58)*i/19,1))
    # Put the turn below the four risers. Leave clearance to the
    # uncut house polygon along the north side of the stair.
    # Keep the inside edge advancing as the approach turns east.
    # The outside edge has room under the eaves, below the house polygon.
    for outside,inside in [
        ((21.58,165.54),(22.48,165.27)),
        ((21.71,165.91),(22.51,165.32)),
        ((21.89,166.14),(22.55,165.37)),
        ((22.18,166.29),(22.57,165.39)),
        ((22.48,166.31),(22.59,165.40))]:
        rows.append(section(outside,inside,stair['z0']))
    for j in range(1,stair['nst']+1):
        p=np.array(stair['s0'])+j*stair['tread']*np.array(stair['up'])-[0,.13]
        d=.5*stair['w']*np.array(stair['side'])
        rows.append(section(p+d,p-d,stair['z0']+(stair['z1']-stair['z0'])*j/stair['nst'],1))
    rows.append(section((24.35,165.89),(24.14,165.02),stair['z1']))
    arm(path,2,rows,g.node(rows[-1][:2],rows[-1][2])[0])
    replace(path,path['rows'],'B2247 lanes_l2.side_paths / DEM1 estimated runs + world door.stair')


def lookout(g,nodes):
    """Reconcile the two built landings with the 2221 edges under canopy."""
    from runpy import run_path
    from survey import ROOT
    from east_switchback import relocate
    from east_passage import cap
    from west_turn import set_rows
    by={e['id']:e for e in g.edges}
    if 'LN111' not in by:return
    ridge,view,lane,stone,hill=[by[k] for k in ('LN146:1','LN124','LN111','LN012','LN064')]
    first,last=lane['nodes']
    v=run_path(str(ROOT/'tools/world/west_view.py'))
    pts,_,_,h=v['sections']()
    # At the lookout the coast lane leaves BELOW the two short upper steps.
    relocate(g,nodes,first,[33.46,141.91,v['TOP']])
    rim=[[34.75,142.29],[34.56,141.22],[33.64,141.44],
         [32.02,141.44],[31.98,141.58],[32.01,142.16],[34.58,142.16]]
    arm=junction(g,nodes[first],rim,'west_view / GSI 2221 / lookout estimated',[0,2,5])
    # Take the run and height from west_view. The constant 1.70 m
    # strip extends past both 2221 edges at the lower turn.
    def border(points):
        a=np.array(points)
        # Round the tangent breaks in the two surveyed outlines separately.
        for _ in range(2):
            b=np.stack([.75*a[:-1]+.25*a[1:],.25*a[:-1]+.75*a[1:]],axis=1)
            a=np.vstack([a[0],b.reshape(-1,2),a[-1]])
        dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a,axis=0),axis=1))]
        run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
        return np.column_stack([np.interp(run/run[-1],dist/dist[-1],v) for v in a.T])
    east=border([[28.38,134.73],[31.8,137.83],[33.49,141.11],[33.64,141.40]])
    west=border([[27.89,135.61],[30.32,137.70],[31.30,139.06],[32.02,140.66],[32.02,141.40]])
    ledge=[section(east[i],west[i],round(h[i-1] if i else v['FOOT'],3),1)
           for i in range(len(pts)-1,-1,-1)]
    foot=section([28.06,134.47],[27.61,135.33],v['FOOT'])
    relocate(g,nodes,view['nodes'][1],foot[:3])
    arm(view,2,ledge+[foot],view['nodes'][1])
    approach=ridge['rows'][:42]+[
        section([34.0,144.37],[31.90,142.99],47.59),
        section([34.21,143.71],[32,142.87],47.54),
        section([34.25,142.73],[32,142.73],47.36,1),
        section([34.58,142.30],[32.01,142.30],47.18,1),
        section([34.58,142.23],[32.01,142.23],47.18)]
    # The mapped route cuts diagonally across the two lookout steps.
    # Keep west_view noses intact and turn into the actual upper lip.
    from east_elbows import follow_bend
    from rail_entry import spread_rise
    follow_bend(approach[34:46])
    # Grade the incoming descent by the short inside run. Negate levels
    # so spread_rise sees a rise without changing the mesh diagonal.
    descent=[[r[0],r[1],-r[2],*r[3:]] for r in approach[34:44]]
    spread_rise(descent,0,len(descent)-1,.15)
    for r,h in zip(approach[34:44],descent,strict=True):
        r[2]=-h[2]
    cap(nodes,ridge,rim,5,approach)
    ridge['source']+=' / west_view.TREADS'
    ridge['kind']='계단'
    # Follow the separate GSI edges into the saddle, then pick up the
    # recorded coastal path instead of following the DEM dip below its fill.
    path=[section([35.07,142.47],[34.93,140.90],47.18),
          section([35.42,142.57],[35.26,140.55],47.17),
          section([35.82,142.56],[35.55,140.36],47.16),
          section([36.26,142.44],[35.86,140.17],47.145),
          section([36.75,142.19],[36.25,139.92],47.11)]
    path+=lane['rows'][14:41]
    for r,z in zip(path[-6:],[45.73,45.62,45.52,45.46,45.43,45.40]):
        r[2]=z
    for x,y,u,w,z in [(47.91,136.24,47.48,134.38,45.39),
                       (48.88,135.98,48.63,134.13,45.37),
                       (50.06,135.80,49.83,133.91,45.39),
                       (51.28,135.62,51.07,133.72,45.32),
                       (52.52,135.44,52.33,133.55,45.20),
                       (53.74,135.26,53.55,133.42,45.22),
                       (54.87,135.09,54.77,133.32,45.38),
                       (55.88,134.94,55.94,133.17,45.50),
                       (56.50,134.84,56.54,133.06,45.49)]:
        path.append(section([x,y],[u,w],z))
    arm(lane,0,path,last)
    lane['source']='field: west_view + summit.COAST_LINK / GSI 2221 / estimated'
    # summit.stone_turn: two distinct flights, the coast walk joins between.
    relocate(g,nodes,last,[58.04,133.71,45.48])
    ring=[[57.04,134.56],[58.98,134.56],[58.85,134.49],
          [58.85,132.75],[58.45,132.77],[56.94,132.94],[56.94,134.78]]
    arm=junction(g,nodes[last],ring,'summit.UPPER / LN064 GSI 2221 / return estimated',[0,2,5])
    cap(nodes,lane,ring,5,lane['rows'])
    stairs=stone['rows'][:49]+[
        section([61.22,131.53],[62.23,133.10],44.46),
        section([60.88,131.76],[61.86,133.33],44.47),
        section([60.61,132.02],[61.52,133.58],44.47),
        section([60.44,132.33],[61.09,133.86],44.47),
        section([60.37,132.57],[60.62,134.17],44.47)]
    for row,z in zip(stairs[44:49],[44.34,44.38,44.41,44.43,44.45]):
        row[2]=z
    for x,z in [(60.346,44.64),(60.066,44.808),(59.786,44.976),
                (59.506,45.144),(59.226,45.312),(58.946,45.48)]:
        stairs.append(section([x,132.69],[x,134.53],z,1))
    stairs.append(section([58.89,132.70],[58.89,134.51],45.48))
    cap(nodes,stone,ring,2,stairs)
    stone.update(kind='계단',source='field: N191 / summit.LOWER / GSI 2221 / approach estimated')
    up=[]
    for y,z in [(134.644,45.657),(134.979,45.833),(135.314,46.01),
                (135.649,46.187),(135.984,46.363),(136.319,46.54)]:
        f=(y-134.644)/1.675
        up.append(section([57.04+.56*f,y+.09*f],[59.03+.49*f,y-.12*f],z,1))
    up.append(section([57.84,137.08],[59.73,136.62],46.54))
    # The long climb has a sloping break above the six corner steps.
    # Keep world_v11's actual tread stations; only interpolate the GSI lips.
    record=next(l for l in world['lanes'] if l['id']=='LN064')
    flight=record['segs'][0]
    old=np.array(hill['rows'])
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(old[:,:2],axis=0),axis=1))]
    def cross(d,z,step):
        xy=[np.interp(d,dist,v) for v in old[:,3:7].T]
        return section(xy[2:],xy[:2],round(z,3),step)
    for j in range(74,65,-1):
        up.append(cross(j*record["segs"][-1]["t"][1]/(len(record["pts"])-1),record['pts'][j][2],0))
    # Bring the inclined path up to the first nosing before the
    # vertical rise. Combining both changes would create a 28 cm lip.
    up.append(cross(flight['t'][1]+.12,flight['z'][1],0))
    for i in range(flight['steps'],0,-1):
        z=np.interp(i-1,[0,flight['steps']],flight['z'])
        up.append(cross(flight['edges_t'][i],z,1))
    top=hill['nodes'][0]
    up.append(section(old[0,5:7],old[0,3:5],flight['z'][0],center=old[0,:2]))
    nodes[top][2]=flight['z'][0]
    g.nodes[tuple(nodes[top][:2])][1]=flight['z'][0]
    arm(hill,0,up,top)
    hill['source']+=' / world_v11.LN064 edges_t and inclined break'
    for e in (ridge,lane,stone,view,hill):
        set_rows(e,e['rows'],e['source'].removeprefix('field: '))
