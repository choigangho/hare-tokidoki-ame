"""N430. Two different road margins and a recessed, skewed two-step opening."""
import numpy as np


def fit(edges,nodes,houses):
    road=next((e for e in edges if e['id']=='road55:0'),None)
    if not road or 'junction' not in road or not road.get('shared_end'):
        return
    origin=np.array([174.23,-44.48])
    axis=np.array([41.66,15.77])
    axis/=np.linalg.norm(axis)
    normal=np.array([-axis[1],axis[0]])

    def xy(s,t):
        return (origin+s*axis+t*normal).round(7).tolist()

    def node(p):
        nodes.append(p[:3])
        return len(nodes)-1

    def row(a,b,z,step=0):
        return [*np.mean([a,b],axis=0).round(7).tolist(),z,*a,*b,step,1]

    # Station and elevation, planted strip, asphalt between slot covers,
    # opposite window plinth / door plates. The drains have unequal widths.
    section=[
        (5.58,2.602,-2.966,-2.436,2.774,3.027),
        (6.43,2.593,-2.912,-2.429,2.762,3.013),
        (7.64,2.579,-2.905,-2.428,2.698,2.939),
        (8.70,2.571,-2.909,-2.441,2.63,2.831),
        (9.92,2.565,-2.906,-2.452,2.572,2.742),
        (11.26,2.558,-2.892,-2.456,2.534,2.699),
        (12.08,2.554,-2.888,-2.461,2.51,2.688),
        (13.08,2.559,-2.927,-2.477,2.472,2.674),
        (13.95,2.564,-2.96,-2.487,2.438,2.677),
        (14.16,2.568,-2.961,-2.495,2.433,2.919),
        (14.93,2.572,-2.944,-2.525,2.43,2.962),
        (15.63,2.575,-2.917,-2.544,2.425,3.017),
        (16.458,2.577,-2.885,-2.56,2.43,3.057),
        (17.14,2.577,0,-2.588,2.405,3.06),
        (17.79,2.577,0,-2.603,2.399,3.054),
        (18.48,2.577,0,-2.609,2.413,2.94),
        (19.17,2.577,0,-2.617,2.423,2.878),
        (19.93,2.577,0,-2.636,2.435,2.893),
        (20.515,2.577,-3.004,-2.646,2.431,2.901),
        (21.045,2.571,-3.159,-2.659,2.415,2.92),
        (21.494,2.561,-3.25,-2.697,2.393,2.865)]
    src=road['rows']
    rows=src[:2]
    cuts=[None,[.127,.969]]
    sides=[[r[2]]*2 for r in rows]
    levels=[None,sides[-1]]
    for t,z,left,l,r,right in section:
        if left==0:
            left=np.interp(t,[16.458,20.515],[-2.885,-3.004])
        rows.append(row(xy(left,t),xy(right,t),z))
        cuts.append(np.round((np.array([l,r])-left)/(right-left),8).tolist())
        sides.append([z,round(z+(.037 if 14<=t<20.7 else .009),5)])
        levels.append([z,round(z-.011,5)])
    rows.extend(src[-2:])
    cuts.extend([[.096,.94],None])
    sides.extend([[r[2]]*2 for r in src[-2:]])
    levels.extend([sides[-2],None])
    source='field: N430 N416 F345 / drain covers, shutter and utility plates; grade and occlusions estimated'
    lower=next(i for i,r in enumerate(rows) if (r[:2]-origin)@normal>16.4)
    middle=lower+3
    upper=middle+3
    start,end=road['nodes']
    joint=node(rows[middle])
    north=dict(id='road55:shutter',nodes=[joint,end],kind=road['kind'],layer=road['layer'],
               steps=0,flush_start=True,shared_end=True,end_mouth=road.pop('end_mouth'))
    del road['shared_end']
    road['nodes'][1]=joint
    road['flush_end']=True
    for edge,span in ((road,slice(None,middle+1)),(north,slice(middle,None))):
        edge.update(estimated=True,keep_sections=True,source=source,rows=rows[span],
                    bank_cuts=cuts[span],side_heights=sides[span],bank_levels=levels[span],
                    bank_shades=[.47,.64,.50])
    edges.append(north)

    # Width is measured along each rise, not by projecting the narrower
    # shutter onto the whole landing. The second riser extends farther north.
    stub=row(xy(0,18.16),xy(0,18.8),2.577)
    stub[:3]=nodes[joint]
    steps=[stub,row(rows[lower][3:5],rows[upper][3:5],2.577),
           row(xy(-3.005,16.458),xy(-3.131,20.515),2.717,1),
           row(xy(-3.773,16.672),xy(-3.840,20.808),2.883,1),
           row(xy(-4.196,16.741),xy(-4.274,20.806),2.883)]
    rear=[xy(-4.412,20.806),xy(-4.323,16.741)]
    edges.append(dict(id='N430:steps',nodes=[joint,node(steps[-1])],kind='계단',layer=0,
        steps=2,estimated=True,keep_sections=True,shared_start=True,rows=steps,
        source=source+' / two lips, partly hidden ends; top recess estimated'))
    # The two drains turn through the T at N416. The red covers at
    # the north corner and the west slot are shared with front402.
    arm=next(e for e in edges if e['id']=='road54')
    north_t=[26.025,26.061,26.081,26.08,26.056,26.028,26.019,26.011,
             26.019,26.035,26.057,26.074,26.086,26.103,26.129,26.139]
    south_t=[22.771,22.78,22.802,22.808,22.806,22.801,22.793,22.789,
             22.783,22.76,22.73,22.737,22.751,22.786,22.803,22.812]
    cuts=[None]
    for r,nt,st in zip(arm['rows'][1:-1],north_t,south_t,strict=True):
        a=(r[3:5]-origin)@normal
        b=(r[5:7]-origin)@normal
        cuts.append(np.round((a-np.array([nt,st]))/(a-b),9).tolist())
    arm.update(bank_cuts=cuts+[None],bank_shades=[.43,.64,.49],
               source=arm['source']+' / N416 N413 drains; pole, closest stitch uncertain')
    def points(r,ratios):
        p,q=np.array(r[3:7]).reshape(2,2)
        return [(p+k*(q-p)).tolist() for k in ratios]
    nt,st=points(arm['rows'][1],cuts[1])
    toe=points(north['rows'][-2],north['bank_cuts'][-2])[1]
    j=arm['junction']
    curb,cover=arm['junction_parts'][:2]
    drain,tip=curb[-2:]
    d0,l0,l1,d1=cover
    cap=xy(2.438,26.007)
    turn=xy(2.432,22.722)
    arm.update(junction_parts=[curb,cover,[nt,st,turn,toe,tip,drain,l0,l1,cap],
        [d0,d1,l1,cap,nt,j[0],j[5]],[st,j[1],j[2],toe,turn]],
        junction_grays=[.50,.37,.64,.43,.49])

    # The building recess is visible between two projecting uprights.
    # Carry the floor back only under the dark shutter, not into the house.
    recess=[rear[0],xy(-4.39,19.78),xy(-4.742,19.766),
            xy(-4.791,18.61),xy(-4.36,18.595),rear[1]]
    # Fan from the centre of the front chord of the recess. Its
    # projecting corners cannot be spanned from either end of the chord.
    chord=np.mean([steps[-1][3:5],steps[-1][5:7]],axis=0).round(8).tolist()
    edges[-1]['apron']=[q+[2.883] for q in [chord,steps[-1][5:7],*recess,steps[-1][3:5]]]
    bank=next(h[2] for h in houses if h[0]=='B2419')
    bank[2:2]=recess
    base=next(h[2] for h in houses if h[0]=='B2452')
    base[-4:-2]=[r[5:7] for r in rows[2:11]]
    house=next(h[2] for h in houses if h[0]=='B2446')
    house[1:3]=[r[5:7] for r in rows[11:-2]]
