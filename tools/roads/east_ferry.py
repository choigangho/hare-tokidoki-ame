"""Eastern vehicle ferry. Keep all OSM routes, with a single floor per landing."""
import numpy as np
from east_switchback import relocate
from field import section
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_887936494.0' not in by:return
    def ferry(number,suffix=''):
        return by[f'osm_887936{number}.0{suffix}']
    def move(n,point):
        if nodes[n][:2]!=point[:2]:
            relocate(g,nodes,n,point[:3])
        else:
            nodes[n][2]=point[2]
            g.nodes[tuple(point[:2])][1]=point[2]
    def flat(e,h):
        for n in e['nodes']:move(n,nodes[n][:2]+[h])
    def guide(e,owner,width,via=()):
        xy=np.array([nodes[e['nodes'][0]],*via,nodes[e['nodes'][1]]])
        along=np.gradient(xy[:,:2],axis=0)
        across=along[:,::-1]*[-1,1]*width*.5/np.linalg.norm(along,axis=1)[:,None]
        rows=[section(p[:2]+v,p[:2]-v,p[2]) for p,v in zip(xy,across)]
        e['on_paving']=owner['id']
        e.pop('tread',None)
        e.pop('step_source',None)
        set_rows(e,rows,owner['surface_source'])
    def lip(r):
        return [r[i:i+2]+[r[2]] for i in (3,5)]

    # Three nearly parallel traces on the same moving bridge. The four
    # boundaries come from transverse samples of the GSI aerial image.
    # DEM sea voids are not a survey of the deck or a stair at the quay.
    quay,stage=2.142,1.29
    a,b=np.array([701.53,186.26]),np.array([709.18,170.61])
    axis=b-a
    normal=axis[::-1]*[-1,1]/np.linalg.norm(axis)
    strips=[]
    for number,l,r in [(495,4.0,2.0),(494,2.0,-1.1),(496,-1.1,-3.0)]:
        e=ferry(number)
        rows=[section(p+l*normal,p+r*normal,h) for p,h in ((a,quay),(b,stage))]
        for n,row in zip(e['nodes'],rows):move(n,row)
        set_rows(e,rows,'OSM bridge + GSI aerial cross sections / tide and height estimated')
        e.update(kind='찻길' if number==494 else '비탈',layer=1,flush_start=True,flush_end=True)
        if number!=494:e['pedestrian_strip']=True
        strips.append(e)
    def hinge(i):
        return [lip(e['rows'][i])[0] for e in strips]+[lip(strips[-1]['rows'][i])[1]]

    # Three paths converge on a broad platform, not three strips tapering
    # into open water. Keep the lateral walking links inside the footprint.
    pontoon=ferry(498,':1')
    pontoon['surface_source']='GSI aerial pontoon perimeter + OSM 887936498..500 / tide estimated'
    fan=[ferry(498,':0'),pontoon,ferry(499),ferry(500,':0'),ferry(500,':1'),
         by['join88'],by['join89'],by['join90']]
    for e in fan:
        flat(e,stage)
        e['layer']=1
        guide(e,pontoon,1.05 if e['kind']=='골목' else 1.8)
    pontoon['paving']=hinge(-1)+[[x,y,stage] for x,y in
        [(700.95,166.64),(703.22,163.58),(712.81,157.83),
         (721.03,161.14),(720.82,175.54),(717.82,175.44)]]
    pontoon['paving_center']=[713.20,165.73,stage]

    road,bend,exit_=[by[f'osm_62102346.0:{i}'] for i in (4,5,6)]
    apron,drive=[by[f'osm_389515938.0:{i}'] for i in range(2)]
    cross,promenade=[by[f'osm_890077586.0:{i}'] for i in range(2)]
    path,arc,walk,west,coast=[by[f'osm_465895939.0:{i}'] for i in range(5)]
    finger=by['osm_307664399.0']
    apron['surface_source']='GSI 2201 quay + DEM1 dry pavement + OSM ferry access / margins estimated'
    # Both footways can be entered on land. The east one previously
    # had a node at the hinge but was only reachable via the pontoon.
    east=dict(id='ferry:shore',kind='골목',layer=0,
              nodes=[drive['nodes'][1],strips[0]['nodes'][0]])
    g.edges.append(east)
    shore=[east,apron,drive,cross,bend,arc,walk,west,ferry(501),by['join85']]
    for e in shore:flat(e,quay)
    ferry(501)['kind']='골목'
    for e in shore:
        via=[[693.85,186.32,quay]] if e is ferry(501) else []
        if e is east:via=[[702.88,188.14,quay]]
        if e is west:via=[[680.84,191.67,quay]]
        guide(e,apron,1.10 if e['kind']=='골목' else 2.2,via)

    west['rows'][-1]=coast['rows'][0].copy()

    # Guide rows across the perimeter are not extra rendered floor.
    # Match the measured street and sidewalk sections vertex for vertex.
    for e,i in [(road,-1),(exit_,-1),(promenade,0),(path,-1),(finger,0)]:
        row=e['rows'][i]
        row[2]=quay
        e['shared_start' if i==0 else 'shared_end']=True
        set_rows(e,e['rows'],e['source'].removeprefix('field: ')+' + quay lip')
    for r in road['rows'][6:]:r[2]=quay
    for e in (exit_,path):e['flush_end']=True
    for e in (promenade,finger):e['flush_start']=True
    coast['flush_start']=True
    exit_['rows']=exit_['rows'][:7]+[section([701.39,213.94],[692.94,216.54],quay),exit_['rows'][-1]]
    # The 2201 fence continues across the OSM split to the corner of
    # the warehouse. Retain the surveyed carriageway side of the bend.
    def fence(y):
        return [703.495+(y-209.349)*(709.153-703.495)/(222.786-209.349),y]
    north=by['osm_890077579.0:0']['rows']
    # Use the actual kerb vertices on both sides of the crossing. The
    # dry approach and the landing differ by 15 cm over the final 2.4 m.
    kerb=exit_['rows'][6:0:-1]
    north[:12]=[section(r[3:5],fence(r[4]-.88),r[2]) for r in kerb]
    shared=north[0]
    move(path['nodes'][0],shared[:3])
    north[6][5:7]=[709.153,222.786]
    north[7][5:7]=[710.858,224.89]
    path['rows']=[section(shared[5:7],shared[3:5],shared[2]),
                  section(fence(212.97),[701.39,213.94],quay,center=[702.98,213.515]),
                  path['rows'][-1]]
    path['source']+=' / 2201 fence, DEM1 apron transition estimated'
    promenade['rows']=[promenade['rows'][0],section([703.98,205.876],[701.987,204.943],quay)]+promenade['rows'][10:]
    # From the coastal pavement, stay on the west of the skew lip
    # rather than walking east and immediately backtracking west.
    mouth=section([678.76,189.67],[676.982,188.869],quay,center=[677.302,189.013])
    finger['rows']=[finger['rows'][0],mouth]+finger['rows'][4:]
    # Follow the west lip into the open strip rather than snapping
    # to the midpoint on the first full-width section.
    for row,weight in zip(finger['rows'][2:6],[.65,.58,.53,.51]):
        row[:2]=np.round(np.array(row[3:5])*weight+np.array(row[5:7])*(1-weight),3).tolist()
    def q(x,y):return [x,y,quay]
    apron['paving']=[*[lip(r)[1] for r in road['rows'][6:-1]],
                      lip(road['rows'][-2])[0],q(689.55,210.38),
                      *lip(exit_['rows'][-2])[::-1],lip(path['rows'][-2])[0],
                      q(702.82,209.57),*lip(promenade['rows'][1]),q(702.47,201.10),
                      q(703.12,195.08),q(704.15,191.74),q(705.16,189.57),*hinge(0),q(694.004,184.702),
                      q(688.854,193.978),*lip(finger['rows'][1])]
    # Only exposed edges need a vertical return. Keep the shared lips open.
    apron['paving_sides']=[9,10,12,13,14,15,16,20,21,22]
    # West of the ferry turn, 2201 runs along the buildings up to
    # the arcade mouth. The inner edge shares the graded road vertices.
    link=by['osm_62102347.0:3']
    lane=by['osm_308674472.0']
    exit_['paving']=[lip(r)[0] for r in road['rows'][-4:-1]]+[
        q(689.55,210.38),*[lip(r)[1] for r in exit_['rows'][-2:0:-1]],
        exit_['junction'][2]+[exit_['rows'][1][2]],
        lip(link['rows'][2])[1],lip(link['rows'][1])[1],lip(lane['rows'][1])[0],
        [688.42,226.73,2.57],[690.031,223.696,2.50],[683.164,207.791,2.34]]
    exit_['paving_sides']=list(range(len(exit_['paving'])-4,len(exit_['paving'])))
    exit_['source']+=' / GSI 2201 west bend, frontage grade and arcade return inferred'

    # Across the throat the GSI line turns at the end of the block.
    # Hold back slightly from the projecting corner of EPB_0922.
    main=by['osm_62102346.0:7']['rows']
    uphill=by['osm_62102347.0:2']['rows']
    # The last 2201 corner is only 45 cm from the carriageway. DEM1
    # spans both sides there. Carry the neighbouring crossfall to the tip.
    edge=np.array(main[-4][5:7])-main[-3][5:7]
    normal=np.array([-edge[1],edge[0]])/np.linalg.norm(edge)
    def offset(x,y):return ([x,y]-np.array(main[-3][5:7]))@normal
    z=main[-3][2]
    tip=z+(2.64-z)*offset(705.658,239.076)/offset(700.35,239.53)
    link['paving']=[lip(uphill[-4])[0],[700.35,239.53,2.64],[705.658,239.076,round(tip,3)],
                    *[lip(r)[1] for r in main[-4:-1]],
                    lip(link['rows'][2])[0],lip(link['rows'][1])[0],
                    lane['junction'][4]+[lane['rows'][1][2]],
                    lip(uphill[-2])[0],lip(uphill[-3])[0]]
    link['paving_sides']=[0,1,2]
    link['source']+=' / GSI 2201 eastern return, EPB_0922 clearance and heights estimated'
