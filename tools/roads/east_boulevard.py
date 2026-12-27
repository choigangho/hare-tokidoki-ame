"""Eastern arterial, from the market exits to the eastern map cut."""
import numpy as np
from field import section as s
from west_turn import set_rows
from east_switchback import relocate


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_62102346.0:16' not in by:return
    def group(key,start,stop):
        return [by[f'osm_{key}.0:{i}'] for i in range(start,stop)]
    w,turn,center,straight,link,far,end=group(62102346,10,17)
    first,strip,foot,walk,out=group(890077579,2,7)
    entry,base,exit_=group(890077582,5,8)
    ramp,stub=group(706001188,0,2)
    street=by['osm_308674483.0:2']
    climb=by['osm_123166874.0']
    rise=by['osm_485587686.0:0']
    side=by['osm_890077584.0']
    inlet=by['osm_890077598.0']
    dock=by['osm_890077596.0:4']
    spur=by['gsi_rdcl_141.0']
    src='GSI 2201 + aerial + OSM / DEM1 approach and kerbs estimated'
    def flat(e,h):
        for n in e['nodes']:
            nodes[n][2]=h
            g.nodes[tuple(nodes[n][:2])][1]=h
    def trace(e,owner,width,via=()):
        a,b=e['nodes']
        xy=np.array([nodes[a][:2],*via,nodes[b][:2]])
        tangent=np.gradient(xy,axis=0)
        side=tangent[:,::-1]*[-1,1]*width*.5/np.linalg.norm(tangent,axis=1)[:,None]
        # At the map cut, orient the walking section along the cut.
        if e in (end,out):
            side[-1]=[0,width*.5]
        rows=[s(p+v,p-v,nodes[a][2]) for p,v in zip(xy,side)]
        set_rows(e,rows,src)
        e['on_paving']=owner['id']
    def guide(e,i,width=1.0):
        n=e['nodes'][i]
        a,b=e['rows'][i][3:5],e['rows'][i][5:7]
        d=np.subtract(a,b)
        v=d*.5*width/np.linalg.norm(d)
        p=np.array(nodes[n][:2])
        if i==0:e.update(shared_start=True,flush_start=True)
        else:e.update(shared_end=True,flush_end=True)
        return s(p+v,p-v,nodes[n][2])
    def lip(r):
        return [r[3:5],r[5:7]]

    # The mapped diagonal and the OSM northbound line are on one apron.
    # Keep both routes, including the more westerly turn at the crossing.
    h=2.32
    for e in (turn,center,straight,strip,base,exit_,by['join101'],by['gsi_rdcl_131.0'],by['osm_123167058.0']):
        flat(e,h)
        trace(e,center,1.1 if e['kind']=='골목' else 2.1)
    # Split the waterside walk where it enters the common floor. Keep the
    # existing junction and carriageway seam at the end of the trees.
    w['rows']=w['rows'][:2]+[s([815.70,312.33],[821.973,302.464],h),guide(w,-1)]
    seam=s([821.973,302.464],[823.774,299.91],h)
    n=g.node(seam[:2],h)[0]
    assert n==len(nodes)
    nodes.append(seam[:3])
    curb=dict(id='market:kerb',kind='골목',nodes=[n,first['nodes'][1]],layer=0)
    g.edges.append(curb)
    first['nodes'][1]=n
    first['rows']=first['rows'][:2]+[seam]
    first['flush_end']=True
    trace(curb,center,1.35,[(830.68,305.26),(838.35,305.43)])
    street['rows']=street['rows'][:196]+[s([821.524,315.993],[819.319,314.620],h),guide(street,-1)]
    climb['rows']=[guide(climb,0),s([837.678,328.065],[841.102,330.923],h),
                   s([835.859,329.954],[839.12,333.10],2.435)]+climb['rows'][16:]
    rise['rows']=[guide(rise,0),s([841.102,330.923],[843.718,328.249],h),
                  s([843.14,332.99],[845.76,330.33],2.392)]+rise['rows'][23:]
    entry['rows']=entry['rows'][:63]+[s([850.399,289.897],[855.959,288.849],2.267),
                  s([848.20,293.32],[855.057,292.645],2.282),
                  s([845.264,297.701],[851.528,300.097],h),guide(entry,-1)]
    side['rows']=[guide(side,0),s([845.264,297.701],[845.851,300.53],h)]+side['rows'][18:]
    inlet['rows']=[guide(inlet,0),s([857.20,302.85],[855.38,301.97],h)]+inlet['rows'][22:]

    # The eastern side road and the harbour path meet the arterial at
    # different places. Do not force the path centre onto the road axis.
    k=2.295
    for e in (by['join104'],far,end,walk,out,stub):
        flat(e,k)
    trace(far,far,3.8)
    for e in (end,out):
        n=e['nodes'][1]
        relocate(g,nodes,n,[929.88,nodes[n][1]-.1,k])
    trace(end,far,2.8)
    trace(stub,far,1.5)
    trace(walk,far,1.5,[(895.3,335.0),(913.8,350.8)])
    trace(out,far,1.35)
    # The snap was 16 cm long, well inside the roadway. Move the split
    # back up the actual narrow lane before the building corner.
    join=by['join104']
    relocate(g,nodes,join['nodes'][0],[893.26,349.57,k])
    trace(join,far,.85)
    spur['rows']=spur['rows'][:7]+[s([892.18,352.08],[891.01,351.17],2.443),
                  s([893.39,351.171],[891.96,350.037],k),guide(spur,-1,.70)]
    ramp['rows']=[s([930,339.97],[930,347.25],2.278,center=nodes[ramp['nodes'][0]][:2]),
                  s([926.976,338.06],[927.378,346.902],2.285),
                  s([917.99,348.525],[922.759,352.501],k),guide(ramp,-1)]
    dock['rows']=dock['rows'][:37]+[s([876.752,317.539],[879.93,320.272],k),guide(dock,-1)]
    # Paired sections from separate northern and southern GSI boundaries.
    bank=[([860.168,323.384],[864.42,309.75],[866.27,308.92],h),
          ([863.13,325.83],[867.48,312.30],[869.37,310.52],2.313),
          ([868.92,330.59],[873.27,317.22],[875.13,315.88],2.304),
          ([871.53,332.75],[875.06,319.0],[876.752,317.539],k)]
    link['rows']=[guide(link,0),*[s(a,b,z) for a,b,c,z in bank],guide(link,-1)]
    foot['rows']=[guide(foot,0),*[s(b,c,z) for a,b,c,z in bank],guide(foot,-1)]
    rim=[*lip(w['rows'][-2])[:1],*lip(street['rows'][-2])[::-1],
         [834.752,324.843],*lip(climb['rows'][1]),rise['rows'][1][5:7],
         [848.332,323.264],*lip(link['rows'][1]),foot['rows'][1][5:7],
         [861.344,304.862],*lip(inlet['rows'][1]),*lip(entry['rows'][-2])[::-1],
         side['rows'][1][5:7],[843.107,303.571],[830.893,304.182],*lip(seam)[::-1]]
    center['paving']=[[*p,h] for p in rim]
    rim=[link['rows'][-2][3:5],[886.703,345.259],*lip(spur['rows'][-2])[::-1],
         [897.09,354.448],[916.295,369.62],[930,381.293],[930,361.552],
         [923.218,355.82],[922.983,354.713],*lip(ramp['rows'][-2])[::-1],
         [915.027,348.863],*lip(dock['rows'][-2])[::-1],link['rows'][-2][5:7]]
    far['paving']=[[*p,k] for p in rim]
    for e in (w,first,street,climb,rise,entry,side,inlet,spur,ramp,dock,link,foot):
        set_rows(e,e['rows'],e['source'].removeprefix('field: ')+' + '+src)
