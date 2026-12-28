"""GSI 2711 link across the contour, and the capped 2221 alley to its west."""
import numpy as np
import shapely as sh
from east_fork572 import landing
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'F032:entry' not in by:return
    low,old,high,east=[by[k] for k in ('osm_123167464.0:0','osm_683812137.0',
                                      'osm_307858897.0','osm_307663053.0:0')]
    a,b=low['nodes'][0],east['nodes'][0]
    relocate(g,nodes,b,[436.631,405.112,41.92])

    def point(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i

    def branch(key,i,j):
        e=dict(id='ridge427:'+key,nodes=[i,j],kind='계단',layer=0)
        g.edges.append(e)
        return e

    fork=point(410.26,395.81,41.62)
    passage=branch('north',a,b)
    lane=branch('west',a,fork)
    cap=branch('end',fork,point(407.006,396.035,42.46))
    slot=branch('slot',fork,point(410.496,398.403,42.42))

    def put(e,rows):
        source='ridge427 / GSI 2221, DEM1 estimated stair runs and access'
        if e is passage:source+=' / 2711'
        if e in (old,east,high):source+=' / '+e['source'].removeprefix('field: ')
        set_rows(e,rows,source)
        e['keep_sections']=True

    def cut(x,y,u,v,z,step=0):
        return section([x,y],[u,v],z,step)

    def between(p,q,t,h,step=0):
        a,b=np.array(p[3:7]),np.array(q[3:7])
        r=cut(*(a+(b-a)*t),h,step)
        r[8]=0
        return r

    # Open the low landing on two additional sides. Turn the old OSM
    # approach south of the GSI west bank instead of duplicating it.
    low['rows']=low['rows'][2:]
    put(old,old['rows'][:-12]+[
        cut(423.24,389.79,424.58,388.93,36.45,1),
        cut(423.54,390.11,424.92,389.22,36.29,1),
        cut(423.90,390.40,425.25,389.49,36.13,1),
        cut(424.26,390.63,425.58,389.73,35.97,1),
        cut(424.62,390.79,425.94,389.95,35.81,1),
        cut(424.98,390.89,426.31,390.20,35.64,1),
        cut(425.36,390.96,426.63,390.46,35.47,1),
        cut(425.53,390.99,426.79,390.58,35.47)])

    # Avoid fitting the sharp DEM wall at y=399 as a vertical step.
    # Bank stations tighten above the lower contour, then ease before
    # the right turn. Both sides of the bend have their own radii.
    start=cut(426.50,392.99,427.905,393.00,35.47)
    elbow=cut(426.673,402.188,428.79,401.92,40.01)
    rows=[]
    for i in range(1,29):
        t=np.interp(i,[0,4,10,17,24,28],[0,.168,.387,.591,.798,.952])
        z=np.interp(i,[0,4,10,17,24,28],[35.47,36.11,37.07,38.24,39.39,40.01])
        r=between(start,elbow,t,z,1)
        r[5]=round(427.886+(r[6]-392.013)*.161/8.471,3)
        if r[6]>400.484:r[5]=round(428.047+(r[6]-400.484)*1.209/2.344,3)
        r[:2]=np.round((np.array(r[3:5])+r[5:7])/2,3).tolist()
        rows.append(r)
    rows.extend([elbow,cut(426.97,403.01,429.12,402.57,40.04),
                 cut(427.38,404.17,429.36,402.89,40.07),
                 cut(427.76,405.10,429.81,403.17,40.10),
                 cut(428.14,405.52,430.48,403.58,40.12),
                 cut(429.08,405.55,430.98,403.61,40.12)])
    upper=cut(435.145,405.711,436.272,404.004,41.92)
    turn_exit=rows[-1]
    for i in range(1,12):
        t=np.interp(i,[0,3,7,11],[0,.28,.64,.914])
        # Keep treads nearly across the path even where the return widens.
        r=between(turn_exit,upper,t,np.interp(i,[0,3,7,11],[40.12,40.60,41.27,41.92]),1)
        rows.append(r)
    # Distinguish the flat approach to the upper junction from its last riser.
    rows.append(between(turn_exit,upper,.96,41.92))
    put(passage,rows)
    # Shift the high junction to the common end of the three RDCLs.
    put(high,high['rows'][:307]+[
        cut(434.72,411.43,432.42,411.00,42.96),
        cut(435.10,410.01,433.05,409.78,42.85),
        cut(435.47,408.59,433.64,408.64,42.71,1),
        cut(435.73,408.17,433.91,408.12,42.55,1),
        cut(436.01,407.75,434.16,407.62,42.39,1),
        cut(436.29,407.33,434.42,407.12,42.23,1),
        cut(436.54,406.95,434.68,406.62,42.07,1),
        cut(436.75,406.64,434.96,406.08,41.92,1),
        cut(436.81,406.54,435.05,405.89,41.92)])
    put(east,[cut(438.41,405.24,437.13,403.51,41.99),
              cut(439.56,404.54,438.33,402.82,42.14),
              cut(441.08,403.62,439.96,401.87,42.27),
              cut(442.71,402.63,441.78,400.82,42.31),
              cut(444.71,401.42,443.25,399.97,42.14),
              cut(446.54,400.30,444.83,399.06,41.87),
              cut(448.61,399.66,447.30,398.33,41.67),
              cut(450.47,399.07,449.78,397.60,41.54),
              *east['rows'][46:]])
    # The narrower western branch has no matching OSM or 2711 centre.
    # Keep the landing near x=416 where the DEM flattens out.
    def west(x,h,step=1):
        y=391.008+(425.677-x)*4.351/18.787
        u=x+.22
        v=392.94+(422.574-u)*2.466/10.999 if u<=422.574 else 392.94-(u-422.574)*.088/3.331
        r=cut(x,y,u,v,h,step)
        r[8]=0
        return r
    rows=[]
    for i in range(1,26):
        x=np.interp(i,[1,4,8,11,15,21,25],[425.30,424.21,422.77,421.18,419.89,418.16,416.89])
        z=np.interp(i,[0,4,8,11,15,21,25],[35.47,36.13,36.79,37.25,37.89,38.89,39.54])
        rows.append(west(x,z))
    rows.append(west(415.67,39.59,0))
    for i in range(1,14):
        x=np.interp(i,[1,5,9,13],[415.31,414.16,413.01,411.62])
        z=np.interp(i,[0,5,9,13],[39.59,40.42,41.06,41.62])
        rows.append(west(x,z))
    put(lane,rows+[west(411.48,41.62,0)])
    put(cap,[cut(409.01,394.87,409.08,396.73,41.79,1),
             cut(408.59,394.97,408.67,396.73,41.96,1),
             cut(408.17,395.06,408.23,396.72,42.13,1),
             cut(407.76,395.16,407.84,396.72,42.30,1),
             cut(407.39,395.24,407.53,396.71,42.46,1),
             cut(406.89,395.359,407.122,396.711,42.46)])
    put(slot,[cut(409.56,397.01,411.05,396.56,41.78,1),
              cut(409.65,397.28,411.03,396.88,41.94,1),
              cut(409.73,397.54,411.01,397.20,42.10,1),
              cut(409.83,397.83,410.98,397.53,42.26,1),
              cut(409.92,398.09,410.95,397.92,42.42,1),
              cut(410.064,398.46,410.928,398.346,42.42)])
    landing(nodes,a,[[428.10,391.74],[426.93,390.69],[425.677,391.008],
                     [425.905,392.852],start[3:5],start[5:7],[427.886,392.013]],
            [(low,0),(old,1),(lane,2),(passage,4)])
    landing(nodes,b,[[437.984,405.494],upper[5:7],upper[3:5],[436.864,406.465]],
            [(east,0),(passage,1),(high,2)])
    landing(nodes,fork,[[409.37,394.79],[409.465,396.735],[411.075,396.015],
                        [411.42,395.52],[411.29,394.34]],
            [(cap,0),(slot,1),(lane,3)])


def short_returns(g,nodes):
    """Two uphill 2221 caps along the ridge, each with a level mouth."""
    from east_f012 import profile
    by={e['id']:e for e in g.edges}
    if 'F012:link' not in by:return

    def node(p):
        i=g.node(p[:2],p[2])[0]
        assert i==len(nodes)
        nodes.append(p[:3])
        return i

    def split(prefix,west,xyz,ring,end,upper,lower,marks):
        n=node(xyz)
        side=profile([ring[0],end[0]],[ring[1],end[1]],marks)
        stair=dict(id=prefix+':cap',kind='계단',layer=0,nodes=[n,node(side[-1])],keep_sections=True)
        set_rows(stair,side,'GSI 2221 closed '+prefix+' / DEM1, rises and access estimated')
        east=dict(id=prefix+':east',kind='계단',layer=0,nodes=[n,west['nodes'][1]],
                  keep_sections=True,shared_end=True,end_mouth=west['end_mouth'])
        set_rows(east,lower,west['source'].removeprefix('field: '))
        west['nodes'][1]=n
        west['rows']=upper
        west['steps']=sum(r[7] for r in upper)
        landing(nodes,n,ring,[(stair,0),(west,3),(east,1)])
        g.edges.extend([stair,east])

    high=by['osm_307858897.0']
    rows=high['rows']
    # DEM1 at the three mouths is close to 49.7 m. Sampling the
    # downhill wall instead put the landing more than a metre too low.
    # Each mark pairs 2221 banks at a change of grade or direction.
    def trace(first,marks):
        out=[first]
        for x,y,u,v,z,count in marks:
            last=out[-1]
            span=np.linalg.norm(np.array([x+u,y+v])*.5-last[:2])
            out.extend(profile([last[3:5],[x,y]],[last[5:7],[u,v]],
                               [(0,last[2],0),(span,z,count)]))
        return out[1:]

    # The lower edge falls away beside the first house. Use the upper
    # shoulder until the two DEM traces converge at the broad steps.
    upper=rows[:2]+trace(rows[1],[
        (386.80,415.81,387.03,414.42,55.01,0),
        (388.428,416.16,388.567,414.689,54.84,0),
        (392.45,417.99,392.92,416.97,54.42,0),
        (392.72,418.19,393.15,417.09,54.40,0),
        (392.74,418.55,393.39,417.22,54.40,0),
        (396.94,421.005,397.66,419.46,53.29,7),
        (400.43,422.99,401.29,421.365,52.50,5),
        (404.244,425.159,405.19,423.41,52.02,3),
        (405.96,425.87,406.82,424.27,51.84,0),
        (409.55,427.36,410.276,426.079,51.04,5),
        (413.82,429.135,414.48,427.47,50.08,6),
        (415.98,430.03,416.46,428.12,49.76,2),
        (417.99,430.87,417.89,428.46,49.76,0)])
    ring=[[418.487,431.073],[420.697,432.077],[420.114,428.757],[418.29,428.51]]
    # Below the fork, the north edge steps inward at 425.07. Keep a
    # landing there before the shorter descent to the next branch.
    lower=trace(section(ring[1],ring[2],49.76),[
        (421.59,430.96,421.12,428.30,49.66,0),
        (422.24,430.14,421.972,427.917,49.34,2),
        (424.83,426.89,423.59,425.91,48.06,8),
        (424.94,426.62,423.78,425.67,47.90,1),
        (424.68,426.18,424.07,425.32,47.90,0),
        (426.82,423.76,426.093,422.803,47.25,4),
        (428.445,421.968,427.66,421.15,46.765,3),
        (429.61,421.16,428.35,420.19,46.765,0)])
    # The remaining tail is split off at bend444 by east_caps.
    j=next(i for i,r in enumerate(rows) if r[:2]==[428.777,420.111])
    # Only flag a measured width when both ends lie on surveyed
    # margins to within the rounding of the marks. Corners can be inferred.
    for group in (upper[2:],lower):
        ends=sh.points(np.array(group)[:,3:7].reshape(-1,2))
        indices,distance=g.tree.query_nearest(ends,all_matches=False,return_distance=True)
        distance=distance[np.argsort(indices[0])]
        for r,pair in zip(group,distance.reshape(-1,2),strict=True):
            r[8]=int(max(pair)>.01)
    high['source']='field: GSI 2221 / ridge and three mouths DEM1, steps and access estimated'
    split('grove418',high,[419.52,429.73,49.76],ring,
          [[416.964,435.353],[419.053,436.111]],upper,lower+rows[j:],
          [(0,49.76,0),(.56,49.76,0),(1.44,50.25,3),
           (2.64,51.22,6),(3.98,52.20,6),(4.43,52.20,0)])

    lane=by['osm_307663053.0:0']
    rows=lane['rows']
    i=next(i for i,r in enumerate(rows) if r[:2]==[459.356,397.111])
    j=next(i for i,r in enumerate(rows) if r[:2]==[462.181,396.511])
    # Follow the 2221 banks separately. The south side turns earlier,
    # then opens by 49 cm just before the last two steps.
    approach=rows[:10]
    assert approach[-1][:2]==[450.125,398.335]
    left=[[450.47,399.07],[452.235,398.52],[459.645,397.368]]
    right=[[449.78,397.60],[451.262,397.16],[458.671,396.131]]
    def bank(points,x):
        return [x,np.interp(x,*np.array(points).T)]
    for r in rows[10:i-1]:
        x=r[0]
        offset=np.interp(x,[450.125,451.5,452.1,458.478],[.345,.238,.112,.102])
        approach.append(section(bank(left,x+offset),bank(right,x-offset),r[2],r[7]))
    approach.extend([section(bank(left,458.88),right[-1],40.63,1),
                     section(bank(left,459.01),[458.676,395.64],40.63,center=[458.91,396.769]),
                     section(bank(left,459.155),[458.95,395.635],40.47,1,center=[459.08,396.65]),
                     section(bank(left,459.43),[459.23,395.627],40.30,1)])
    split('house461',lane,[460.60,396.43,40.30],
          [[459.645,397.368],[461.743,397.267],[461.57,395.44],[459.48,395.62]],
          [[459.583,403.505],[461.556,403.525]],
          approach,
          [section([462.06,397.23],[461.88,395.39],40.14,1),
           section([462.49,397.19],[462.25,395.35],39.97,1)]+rows[j+2:],
          [(0,40.30,0),(.39,40.30,0),(1.93,41.28,6),(3.62,42.25,6),
           (5.97,43.69,9),(6.2,43.69,0)])
