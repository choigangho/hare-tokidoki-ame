"""Short fan below the sheet gate, before the N249 bend (upper lane)."""


def ridge(by):
    """Reassemble the original longitudinal survey across the new turnoff."""
    a,b=by['R39'],by['R39:screen']
    assert a['nodes'][1]==b['nodes'][0]
    assert a['rows'][-1]==b['rows'][0] and a['bank_cuts'][-1]==b['bank_cuts'][0]
    return dict(a,rows=a['rows']+b['rows'][1:],bank_cuts=a['bank_cuts']+b['bank_cuts'][1:],
                shared_end=b['shared_end'])


def fit(edges,nodes):
    road=next((e for e in edges if e['id']=='R39'),None)
    if road is None:return
    rows,cuts=road['rows'],road['bank_cuts']
    k=16
    start,end=road['nodes']
    fork=len(nodes)
    nodes.append(rows[k][:3])
    tail={key:road[key] for key in ('kind','layer','source','estimated','keep_sections',
                                    'steps','bank_shades','shared_end')}
    edges.append(dict(tail,id='R39:screen',nodes=[fork,end],rows=rows[k:],
                      bank_cuts=cuts[k:],flush_start=True))
    road.update(rows=rows[:k+1],nodes=[start,fork],bank_cuts=cuts[:k+1],flush_end=True)
    del road['shared_end']

    def cut(x,y,u,v,z,riser=0):
        return [round((x+u)*.5,5),round((y+v)*.5,5),z,x,y,u,v,riser,1]

    # Looking *down* towards the bicycle. The side next to the pots is
    # obscured. Keep the diagonal cut, not the projecting pot shelf.
    x,y,z=nodes[fork]
    t=[[x,y,z,123.946,90.127,123.506,90.447,0,1],
       cut(125.009,89.077,124.284,89.606,27.365),
       cut(124.818,88.837,124.151,89.334,27.13,1),
       cut(124.704,88.727,124.224,88.967,27.009,1),
       cut(124.503,88.563,124.078,88.704,26.881,1),
       cut(124.155,88.116,123.664,88.306,26.862)]
    nodes.append(t[-1][:3])
    # Road skirt forms the upper curb. Its hidden drop and the back of
    # the landing are inferred. Do not continue through the house.
    landing=[[125.254,89.328,27.368],[124.391,90.303,27.452],
             *[rows[i][5:7]+[h] for i,h in [(17,27.469),(16,27.455),(15,27.443)]],
             t[2][5:7]+[27.283],t[1][5:7]+[t[1][2]],t[1][3:5]+[t[1][2]]]
    # Three views separate the high concrete cheek beside the pots
    # from the third lip. It ends before the bicycle, not at the foot.
    pad=[rows[14][5:7]+[27.298],rows[13][5:7]+[27.244],
         [123.823,88.802,27.176],t[4][5:7]+[27.193],t[3][5:7]+[27.206]]
    boundary=landing[:5]+pad+landing[5:]
    panels=[[.64,[landing[i] for i in tri]] for tri in
            [(0,1,6),(0,6,7),(1,2,3),(1,3,6),(3,4,6),(4,5,6)]]
    panels.extend([[.55,[boundary[i] for i in tri]] for tri in
                   [(4,5,10),(5,9,10),(5,6,7),(5,7,9),(7,8,9)]])
    edges.append(dict(id='N255:door',kind='계단',layer=0,steps=3,estimated=True,
                      source='field: N255 N261 N267 / toe rays, pot-side limits, curb drop and foot estimated',
                      nodes=[fork,fork+1],rows=t,riser_m=[0,0,.153,.111,.128,0],
                      paving=boundary,paving_panels=panels,paving_sides=[0,1,6,7,8,9,12],
                      open_right_until=4,keep_sections=True,shared_start=True))
