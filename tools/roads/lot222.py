"""Join the open driveway under the screen to the existing rail sidewalk."""
import numpy as np
from entry233 import en, in_shop
from arcade196 import SHADES, profile


# v west, u west, v east, u east, centre u, z. The east edge at each
# station here follows the aisle. Cars hide the adjoining bays.
LOT=[
    (-.39,28.46,-.234,34.56,31.79,3.502),
    (.541,28.48,.633,34.515,31.75,3.502),
    (.819,28.50,.913,34.493,31.72,3.51),
    (1.675,28.55,1.73,34.469,31.68,3.556),
    (2.806,28.554,2.89,34.406,31.62,3.632),
    (4.317,28.615,4.49,34.389,31.58,3.737),
    (4.64,28.76,4.727,34.38,31.566,3.764),
    (6.09,28.813,6.11,34.374,31.537,3.851),
    (8.23,28.923,8.30,34.341,31.49,3.945),
    (9.25,28.895,9.32,34.31,31.468,3.998),
    (11.3,28.736,11.39,34.14,31.44,4.118),
    (12.621,28.597,12.628,34.063,31.413,4.185),
    (13.93,28.481,14.01,34.032,31.365,4.275),
    (15.6,28.421,15.77,33.998,31.31,4.37),
    (17.54,28.458,17.71,33.925,31.275,4.48)]


def avenue(by,edges,node,nodes):
    # Keep all samples, crossfall and cuts from the existing road. Split
    # at the carriageway centre and reuse the obsolete cul-de-sac node.
    road=by['road73']
    i=65
    center=road['rows'][i][:3]
    nodes[node]=center
    boundary=[r[5:7]+[h[1]] for r,h in zip(road['rows'][40:77],road['side_heights'][40:77])]
    tail={k:v for k,v in road.items() if k not in ('mouth','shared_start')}
    for k in ['rows','side_heights','bank_cuts','bank_levels']:
        tail[k]=road[k][i:]
        road[k]=road[k][:i+1]
    tail.update(id='road73:parking',nodes=[node,road['nodes'][1]],flush_start=True)
    road['nodes'][1]=node
    edges.append(tail)
    return center,boundary


def arcade(by,lip):
    e=by['road80:west']
    g=e['junction']
    g[0:4]=[en(27.48,-8.086),en(27.493,-.522),lip[3:5],lip[5:7]]
    w=by['road80']
    e['rows'][1][3:7]=g[0]+g[1]
    a,b=in_shop(g[:2])[:,1]
    t=((-np.array([7.138+.024,7.138-.024,1.424+.024,1.424-.024])-a)/(b-a))
    e.update(bank_cuts=[None,t.round(8).tolist(),(1-np.array(w['bank_cuts'][-1][::-1])).round(8).tolist()],
             bank_shades=SHADES,flush_end=True)
    bands=[list(profile(e)[1:5])]
    for u,n,s in [(28.514,1.422,7.12),(29.89,1.441,7.11),(31.42,1.448,7.077),
                  (32.68,1.423,7.081),(34.5,1.46,7.118),(36.332,1.485,7.145)]:
        bands.append([en(u,-v) for v in (n-.024,n+.024,s-.024,s+.024)])
    bands.append(list(profile(by['road80:front'])[1:5]))
    strips=[g[1:5]]+np.array(bands).transpose(1,0,2).tolist()+[[g[0],g[5]]]
    e.update(junction_parts=[a+b[::-1] for a,b in zip(strips,strips[1:])],junction_grays=SHADES)
    e['source']='field: N233 N222 / arcade seams across parking entrance. Thresholds estimated.'


def fit(by,edges,houses,nodes):
    if 'parking-screen' not in by:return
    e=by['parking-screen']
    center,boundary=avenue(by,edges,e['nodes'][1],nodes)
    rows=[e['rows'][0]]
    # Inset separates the visible aisle from the obscured, parked side.
    # The bay flares just behind the corner. Do not enlarge the mouth.
    east=[34.56,34.515,34.493,34.469,34.406,34.389,
          37.04,37.176,37.31,37.211,37.058,36.974,36.915,36.832,36.772]
    cuts=[None]
    # N161 h180 and N162 h225 see three stalls in front of the recessed
    # corner. The old block footprint was flush with the pavement.
    west=[u for v,u,*_ in LOT[:11]]+[20.911,20.686,20.552,20.507]
    for (v,u,w,t,c,z),inside,outside in zip(LOT,west,east,strict=True):
        mid=v+(w-v)*(c-inside)/(outside-inside)
        rows.append(en(c,mid)+[z]+en(inside,v)+en(outside,w)+[0,1])
        cuts.append(np.round((np.array([u+.06,t-.06])-inside)/(outside-inside),7).tolist())
    arcade(by,rows[1])
    r=rows[-1]
    # Triangle fan from the middle of the last driveway section. The
    # perimeter shares all thirty-seven samples with the curved sidewalk.
    apron=[r[:3],r[3:5]+[r[2]],*boundary,r[5:7]+[r[2]]]
    rows.append(center+en(30.95,26.61)+en(31.58,26.64)+[0,1])
    rows[1][0:2]=np.mean([rows[1][3:5],rows[1][5:7]],axis=0).round(6).tolist()
    e.update(rows=rows,shared_end=True,flush_end=True,apron=apron,apron_sides=[1,len(apron)-2],
             bank_cuts=cuts+[None],bank_shades=[.515,.59,.515],
             cross_drains=[3],cross_shade=.385,
             source='field: N222 N161 N158 N162 / open parking aisle to rail sidewalk. Hidden flanks, grade and right of passage uncertain.')
    # Proxy footprints only. The gap beside the little house is visible
    # from both the rail and arcade. Do not fill the occupied stalls.
    # B2537 covered both the forecourt and most of the present parking
    # slots in the old survey. B2533 also stood across the open west
    # bays in the block data. Retain B2538 and the recessed house.
    houses[:]=[h for h in houses if h[0] not in ('B2537','B2533')]
    for k,_,p,_ in houses:
        if k=='B2535':
            p[0]=p[-1]=en(28.40,.42)
            p[3]=en(28.47,8.6)
        if k=='B2534':
            p[0]=p[-1]=en(28.66,9.6)
            p[2:4]=[en(23.139,11.627),en(28.351,11.205)]
        if k=='B2538':
            p[1:3]=[en(37.241,11.32),en(37.002,19.31)]
        if k=='B2539':
            p[:]=[en(37.12,.175),en(34.647,-.182),en(34.468,4.49),en(37.24,4.51),en(37.12,.175)]
