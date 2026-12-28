"""From N318 through the rear shop passage to N271."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from shapely import LineString, get_parts
from survey import gsi
from arcade_end import junction
from east_switchback import relocate
from east_passage import cap
from field import section as s
from west_turn import set_rows


def surveyed(courses,start,end):
    # Cross the actual two sides independently. Keep the offsets signed
    # even where the source curve almost touches the inside of a bend.
    outline=next(LineString(p) for p in gsi['2221'] if [124.07,61.81] in p)
    axis={}
    offsets={}
    for i in range(start,end+1):
        p=courses[i][1]
        o=p.mean(0)
        v=(p[0]-o)/np.linalg.norm(p[0]-o)
        axis[i]=o,v
        if i%4 and i not in (start,end):continue
        hits=sorted((np.array(x.coords[0])-o)@v for x in
                    get_parts(outline.intersection(LineString([o-2*v,o+2*v])))
                    if x.geom_type=='Point' and not x.is_empty)
        assert len(hits)==2 and hits[0]<.04 and hits[1]>.2 and hits[1]-hits[0]>.75, (i,hits)
        offsets[i]=hits
    smooth=PchipInterpolator(list(offsets),list(offsets.values()))
    def edges(i):
        o,v=axis[i]
        l,r=smooth(i)
        return o+l*v,o+r*v
    return edges


def turning_rest(rows):
    # Around the sharp change of direction near (124.7,77.3), the
    # source has 16 cm goings below the bend and 30 cm above. Keep
    # each rise and both edge traces, re-space the lips by arc length.
    a=np.array(rows)
    start,entry,mid,leave,stop=38,65,66,67,88
    assert np.all(a[start:stop+1,7]) and abs(a[mid,1]-77.32)<.05
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a[:,:2],axis=0),axis=1))]
    xy=PchipInterpolator(t,a[:,3:7])
    def run(i,j,u,v):
        for h,x in zip(a[i+1:j+1,2],np.linspace(t[u],t[v],j-i+1)[1:]):
            yield s(*xy(x).reshape(2,2),h,1)
    return (rows[:start+1]+list(run(start,mid,start,entry))+
            [s(*r[3:7].reshape(2,2),a[mid,2]) for r in a[entry+1:leave+1]]+
            list(run(mid,stop,leave,stop))+rows[stop+1:])


def fit(g,nodes,courses,toe):
    by={e['id']:e for e in g.edges}
    stair,side,lower,shop=[by[k] for k in ('LN081','LN046','LN000','w958107797-1')]
    fork,corner=lower['nodes']
    relocate(g,nodes,fork,[123.43,62.13,13.11])
    relocate(g,nodes,side['nodes'][1],[122.90,60.92,13.16])
    src='GSI 2221 offset profiles / bay_stairs.courses, landing estimated'
    ring=[[122.14,62.51],[123.67,63.44],[124.32,62.38],[124.38,61.04],
          [123.68,60.98],[122.41,61.54]]
    arm=junction(g,nodes[fork],ring,src)
    upper=surveyed(courses,130,218)
    rows=[s([122.05,62.72],[123.51,63.65],13.11)]
    # Flare into the N271 landing between the two wall ends.
    lips={
        128:([121.94,62.96],[123.39,63.81]),
        129:([121.83,63.20],[123.27,63.96]),
        219:([119.96,81.84],[120.70,82.61]),
        220:([119.74,81.98],[120.56,82.80]),
        221:([119.51,82.11],[120.43,82.99]),
    }
    for i in range(128,222):
        _,_,_,z,step=courses[i]
        l,r=lips[i] if i in lips else upper(i)
        rows.append(s(l,r,z,int(step)))
    rows.append(s([119.32,82.24],[120.31,83.20],29.15))
    arm(stair,0,turning_rest(rows),stair['nodes'][1])
    cap(nodes,stair,toe,2,stair['rows'])
    set_rows(stair,stair['rows'],src+' / turn rest estimated')
    # lane_net gives a 5 cm rise over this spur, not two stairs.
    side.update(kind='비탈')
    side.pop('tread',None)
    arm(side,4,[s([123.55,60.69],[122.25,61.15],13.16)],side['nodes'][1])
    set_rows(side,side['rows'],'lane_net LN046 / level offset to bay_stairs')

    strip=surveyed(courses,50,118)
    # At the turn the GSI line ends against B2368. Continue the inside
    # lip round the B2367 corner into the rear passage.
    inside={51:[146.45,69.19],50:[146.79,69.22],49:[147.05,69.18],
            48:[147.27,69.08],47:[147.42,68.94],46:[147.55,68.76],
            45:[147.66,68.54],44:[147.74,68.32]}
    def downhill(i):
        _,p,_,z,_=courses[i]
        l,r=p[::-1] if i<50 else strip(i)
        if i==23:r=[150.43,60.80]
        if i==24:r=[150.61,61.15]
        return s(r,inside.get(i,l),z,int(courses[i+1][-1]))
    rows=[s([124.69,62.38],[124.71,61.19],13.11),
          s([124.99,62.42],[124.93,61.27],12.938,1),
          s([125.27,62.47],[125.18,61.34],12.766,1)]
    rows.extend(downhill(i) for i in range(118,46,-1))
    relocate(g,nodes,corner,rows[-1][:3])
    arm(lower,2,rows,corner)
    set_rows(lower,lower['rows'],src)

    # Keep the existing street mouth. Continue the northern arm behind
    # the shop without losing the west spur from w958107797.
    n=g.node([149.46,60.04],3.81)[0]
    assert len(nodes)==n
    nodes.append([149.46,60.04,3.81])
    apron=[[148.25,59.65],[148.74,60.75],[149.02,61.03],[150.14,60.51],
           [150.23,59.65],[148.91,59.28]]
    west=dict(id='w958107797-west',kind='골목',layer=0,steps=0)
    back=dict(id='bay-back',kind='계단',layer=0,nodes=[corner,n])
    g.edges.extend([west,back])
    junction(g,nodes[n],apron,src)(west,0,shop['rows'][13:],shop['nodes'][1])
    # The first short inside edge previously carried 18 cm of rise.
    # Retain the landing and meet the higher DEM behind the shop gradually.
    for row,z in zip(west["rows"][2:6],[3.875,3.967,4.076,4.18],strict=True):
        row[2]=z
    shop['nodes'][1]=n
    cap(nodes,shop,apron,4,shop['rows'][:9])
    rows=[downhill(i) for i in range(47,22,-1)]
    rows[-1][2]=3.81
    rows[-2][2]=3.81
    cap(nodes,back,apron,2,rows)
    set_rows(back,back['rows'],'bay_stairs / B2367 setback and shop turn estimated')
