"""Three harbour approach mouths between the arterial and the two east lanes."""
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_62102346.0:1' not in by:return
    west,east=[by[f'osm_62102346.0:{i}'] for i in (1,2)]
    upper,mid,short,lower=[by[f'osm_123166595.0:{i}'] for i in range(4)]
    spur,alley=[by[f'gsi_rdcl_282.0:{i}'] for i in range(2)]
    lane=by['osm_308674460.0:0']
    high,low=mid['nodes']
    harbour=east['nodes'][0]
    src='GSI 2201 / harbour approach, DEM1 and sidewalk separation estimated'
    # The two RDCL fragments end inside the carriageway. Use their
    # intermediate nodes on the outgoing streets beyond the common floor.
    relocate(g,nodes,high,[530.73,155.66,2.649])
    relocate(g,nodes,low,[535.36,147.17,2.351])
    relocate(g,nodes,harbour,[544.90,131.85,2.147])
    seam=s([540.04,143.78],[535.82,142.03],2.275)
    relocate(g,nodes,short['nodes'][1],seam[:3])
    side=s([540.622,151.256],[541.598,149.668],2.187)
    relocate(g,nodes,spur['nodes'][0],side[:3])
    spur['nodes'].reverse()
    alley['nodes'][0]=spur['nodes'][1]
    alley['rows']=[side]+alley['rows'][13:]
    # North street: the service lane is only about a metre wide.
    top=[[533.001,156.425],[528.91,154.215],[528.40,155.12],[532.499,157.279]]
    cap(nodes,upper,top,2,upper['rows'][:80]+[s([532.06,158.07],[527.96,155.91],2.667)])
    arm=junction(g,nodes[high],top,src,[0,2,3])
    arm(lane,3,[s([533.72,158.01],[534.23,157.17],2.646),
                s([535.15,158.84],[535.69,158.06],2.636)]+lane['rows'][46:],lane['nodes'][1])
    arm(mid,0,[s([533.81,154.97],[529.72,152.79],2.618),
               s([534.66,153.45],[530.58,151.28],2.56),
               s([535.51,151.93],[531.44,149.76],2.48),
               s([536.36,150.40],[532.30,148.24],2.398)],low)
    # Two OSM split points were only 23 mm apart at this corner.
    bend=[[537.90,147.514],[533.91,145.40],[532.94,147.13],[537.02,149.224]]
    cap(nodes,mid,bend,2,mid['rows'])
    arm=junction(g,nodes[low],bend,src,[0,2,3])
    arm(short,0,[s([538.87,145.82],[534.88,143.69],2.32),seam],short['nodes'][1])
    arm(spur,3,[s([538.276,149.932],[539.272,148.313],2.289),side],spur['nodes'][1])
    # GSI encloses the roadway and pavements together. Keep the mapped
    # north face and share the inferred south kerb with the OSM footway.
    start,third,last=[by[f'osm_62102346.0:{i}'] for i in (0,3,4)]
    ramp=by['osm_663081894.0:1']
    cut,join=by['gsi_rdcl_283.0'],by['join112']
    narrow=by['osm_480657394.0:2']
    foot=by['osm_465895939.0:4']
    a,b,c=start['nodes'][1],third['nodes'][0],third['nodes'][1]
    relocate(g,nodes,a,[495.67,109.80,2.157])
    relocate(g,nodes,b,[584.45,152.11,2.13])
    relocate(g,nodes,c,[625.24,172.24,2.15])
    begin=[[493.82,115.28],[498.63,104.85],[496.18,103.75],[491.44,114.26]]
    mouth=[[545.137,139.241],[550.41,128.232],[542.12,123.96],
           [537.283,135.479],[537.995,138.186],[542.169,140.07]]
    gate=[[582.436,157.665],[587.69,146.72],[586.50,146.13],[581.331,157.163]]
    end=[[623.418,177.722],[628.80,167.10],[627.20,166.31],[621.821,177.092]]
    # F217/F219: paved access into the block, not another full carriageway.
    cap(nodes,ramp,begin,3,ramp['rows'][:57])
    cap(nodes,start,begin,2,start['rows'][:1]+[
        s([478.86,106.97],[483.06,97.84],2.149),
        s([482.1,109.52],[486.89,99.43],2.151),
        s([485.12,111.53],[489.768,100.867],2.132)])
    # The centre hits y=100 well before the northern edge. Clip the
    # remaining pavement to the survey boundary, without a new road node.
    cuts=start['rows'][:4]
    start['paving']=[[458.605,100.,2.05],cuts[0][:3]]+[r[3:5]+[r[2]] for r in cuts]
    start['paving_sides']=[0,5]
    start['source']+=' / GSI 2201 north edge clipped at y=100, DEM1 grade estimated'
    junction(g,nodes[a],begin,src,[0,2,3])(west,0,[
        s([503.9,119.63],[508.60,109.33],2.155),
        s([512.743,123.445],[517.72,113.45],2.153),
        s([522.05,128.01],[527.1,117.65],2.151),
        s([531.50,132.64],[536.41,121.83],2.149)],harbour)
    cap(nodes,lower,mouth,4,[seam,s([541.15,141.85],[536.97,140.00],2.22)])
    cap(nodes,west,mouth,2,west['rows'])
    junction(g,nodes[harbour],mouth,src)(east,0,[
        s([554.0,143.62],[559.38,132.68],2.142),
        s([560.596,146.886],[565.91,135.92],2.14),
        s([561.456,147.263],[566.79,136.35],2.14),
        s([572.28,152.65],[577.52,141.67],2.134)],b)
    cap(nodes,east,gate,2,east['rows'])
    # Move the snap point up the narrow alley instead of leaving its
    # last 13 cm inside the arterial.
    seam=s([580.476,161.176],[579.512,160.634],2.268)
    relocate(g,nodes,cut['nodes'][1],seam[:3])
    cut['rows']=cut['rows'][:40]+[seam]
    cap(nodes,join,gate,3,[seam,s([581.45,159.47],[580.46,158.95],2.20)])
    junction(g,nodes[b],gate,src,[0,2,3])(third,0,[
        s([592.1,162.43],[597.4,151.53],2.135),
        s([601.8,167.22],[607.13,156.36],2.14),
        s([612.3,172.39],[617.60,161.55],2.145)],c)
    cap(nodes,third,end,2,third['rows'])
    cap(nodes,narrow,end,3,narrow['rows'][:59])
    junction(g,nodes[c],end,src,[0,2,3])(last,0,[
        s([635.685,183.985],[641.12,173.21],2.154),
        s([647.831,190.123],[653.23,179.23],2.16),
        s([655.436,194.006],[660.80,182.98],2.162),
        s([664.47,198.5],[669.84,187.45],2.166),
        s([671.,201.72],[676.138,190.571],2.142),
        s([675.56,203.81],[680.5,192.85],2.172),
        s([680.40,205.36],[685.09,195.07],2.173),
        s([683.81,206.31],[688.45,197.22],2.175),
        s([686.69,207.28],[691.9,199.86],2.176),last['rows'][-1]],last['nodes'][1])
    kerb=start['rows'][-3:-1]
    for e in (west,east,third,last):
        kerb+=e['rows'][1:-1] if e is not last else e['rows'][1:7]
    # Map each existing kerb contact to the seaward GSI 2201 polyline.
    # Keep the ferry apron lip and the cut. At EPB_1040 the survey runs
    # inside the footprint, so use its street face as the limiting line.
    from shapely.geometry import LineString,Point
    shore=LineString([(487.248,96.181),(520.031,110.14),(648.001,173.431),(688.854,193.978)])
    def pavement(r):
        x,y=r[5:7]
        if x==517.72:return [519.25,110.12]
        if x==508.60:return [510.06,106.11]
        hit=shore.interpolate(shore.project(Point(x,y)))
        return hit.coords[0]
    walkway=[s(pavement(r),r[5:7],r[2]) for r in reversed(kerb)]
    walkway[0]=s([676.982,188.869],kerb[-1][5:7],kerb[-1][2])
    walkway[-1]=foot['rows'][-1]
    foot['rows']=walkway
    for e in (upper,mid,short,lower,spur,alley,lane,west,east,start,third,last,ramp,cut,join,narrow,foot):
        set_rows(e,e['rows'],src)

    foot['source']+=' / GSI 2201 shore, EPB_1040 clearance and end tapers estimated'

    # The two OSM arcade vertices both lie in one crossing. Move the
    # western split to the visible shopfront line, beyond the west lip.
    arcade,link,out=[by[f'osm_123167195.0:{i}'] for i in (2,3,4)]
    rail=by['osm_123166858.0:0']
    hub,split=link['nodes']
    relocate(g,nodes,hub,[515.44,186.13,4.245])
    anchor=out['rows'][15]
    relocate(g,nodes,split,anchor[:3])
    out['rows']=out['rows'][15:]
    cross=[[518.683,181.934],[514.765,179.194],[513.029,180.158],
           [510.13,184.92],[512.319,189.357],[516.24,191.852],
           [518.88,189.92],[521.43,185.96],[519.21,184.45]]
    source='GSI 2201 + OSM 123167195 arcade / crossing height and splay estimated'
    arm=junction(g,nodes[hub],cross,source,[0,2,4,6])
    arm(upper,0,[s([519.76,180.0],[515.70,177.66],4.02),
                 s([520.65,178.44],[516.56,176.09],3.85)]+upper['rows'][34:],high)
    for r in upper['rows'][4:-3]:
        r[:2]=s(r[3:5],r[5:7],r[2])[:2]
    arm(link,2,[anchor],split)
    cap(nodes,arcade,cross,6,arcade['rows'][:144])
    cap(nodes,rail,cross,4,[r for r in rail['rows'] if r[1]>194.6]+[
        s([515.616,192.582],[511.56,191.08],4.48)])
    for edge in (rail,arcade,link,out,upper):
        set_rows(edge,edge['rows'],source)

    # Close the block behind the port. The alley corners are separate
    # surveyed points; forcing a rectangle here clips the inside house.
    stub,back=[by[f'osm_308674460.0:{i}'] for i in (1,2)]
    upper_link,lower_link=[by[f'gsi_rdcl_279.0:{i}'] for i in (0,1)]
    other=by['gsi_rdcl_289.0']
    tee=lane['nodes'][1]
    corner=cut['nodes'][0]
    relocate(g,nodes,tee,[570.12,179.36,2.397])
    relocate(g,nodes,corner,[575.49,169.33,2.222])
    source='GSI 2201/2221 + RDCL 279/282/283/289 / block corners and grade estimated'
    junction_top=[[570.44,180.01],[570.871,179.274],[569.89,178.773],[569.45,179.42]]
    cap(nodes,lane,junction_top,2,lane['rows'][:187])
    arm=junction(g,nodes[tee],junction_top,source,[0,1,2])
    # The old OSM trace grazes EPB_0732. Use the paired GSI edges,
    # retaining the slight change of direction at the 2221 endpoints.
    edge=s([573.205,181.946],[573.76,180.98],2.413)
    relocate(g,nodes,stub['nodes'][1],edge[:3])
    arm(stub,0,[s([571.72,181.12],[572.32,180.05],2.404),edge],stub['nodes'][1])
    back['rows']=[edge,
        s([575.762,183.374],[576.29,182.481],2.426),
        s([577.22,184.23],[577.735,183.394],2.435),
        s([581.00,186.45],[581.51,185.61],2.46),
        back['rows'][-1]]
    edge=s([572.87,175.39],[571.95,175.01],2.34)
    relocate(g,nodes,upper_link['nodes'][0],edge[:3])
    upper_link['nodes'].reverse()
    lower_link['nodes'][0]=upper_link['nodes'][1]
    arm(upper_link,1,[edge],upper_link['nodes'][1])
    crossing=[[576.03,169.138],[575.302,168.026],[575.039,169.619],[575.526,170.238]]
    cap(nodes,alley,crossing,1,alley['rows'][:118])
    cap(nodes,lower_link,crossing,2,[edge,s([574.34,172.54],[573.51,172.34],2.283)])
    arm=junction(g,nodes[corner],crossing,source,[0,1,2,3])
    arm(cut,0,cut['rows'][14:],cut['nodes'][1])
    arm(other,3,other['rows'][4:],other['nodes'][1])
    for e in (lane,stub,back,upper_link,lower_link,alley,cut,other):
        set_rows(e,e['rows'],source)
    harbour_cut(g,nodes,lane,alley,east)


def harbour_cut(g,nodes,lane,alley,road):
    """GSI 2701 runs across RDCL 282 from the shops to the harbour."""
    from east_fork572 import landing

    def node(x,y,h):
        n=g.node([x,y],h)[0]
        assert n==len(nodes)
        nodes.append([x,y,h])
        return n

    def new(key,a,b,rows,kind='골목'):
        branch=dict(id='harbour555:'+key,nodes=[a,b],kind=kind,layer=0,
                    keep_sections=True)
        set_rows(branch,rows,'GSI 2201 / 2701 / DEM1 junction heights estimated')
        g.edges.append(branch)
        return branch

    def split(key,e,n,before,after):
        tail=new(key,n,e['nodes'][1],after,e['kind'])
        tail.update(shared_end=True,end_mouth=e.pop('end_mouth'))
        e['nodes'][1]=n
        e['rows']=before
        return tail

    head=node(550.03,167.278,2.53)
    centre=node(555.02,158.55,2.04)
    foot=node(563.69,141.60,2.14)
    # Keep the original curb vertices, also used by the seaward sidewalk.
    r=road['rows']
    shore=split('shore',road,foot,r[:3],r[5:])
    # Both cross streets followed the shop-side boundary rather than the
    # centre of the walkable strip. Retain the mouths at the far ends.
    for e in (lane,alley):
        for p in e['rows'][1:-1]:
            p[:2]=s(p[3:5],p[5:7],p[2])[:2]
    top=split('row',lane,head,[p for p in lane['rows'] if p[0]<548.8],
              [p for p in lane['rows'] if p[0]>551.6])
    mid=split('shops',alley,centre,[p for p in alley['rows'] if p[0]<553.65],
              [p for p in alley['rows'] if p[0]>556.43])

    def gap(left,right,heights):
        rows=[]
        for t,h in heights:
            def along(points):
                return [a+(b-a)*t for a,b in zip(*points)]
            p=s(along(left),along(right),h)
            p[8]=0
            rows.append(p)
        return rows

    high=[[549.32,167.36],[550.28,167.934],[550.773,167.04],[549.791,166.539]]
    cross=[[554.308,158.974],[555.29,159.353],[555.671,158.252],[554.691,157.628]]
    base=[[560.596,146.886],[561.456,147.263],[566.79,136.35],[565.91,135.92]]
    upper=new('north',head,centre,gap((high[2],cross[1]),(high[3],cross[0]),
              [(.18,2.42),(.43,2.30),(.72,2.14),(.91,2.06)]))
    lower=new('south',centre,foot,gap((cross[2],base[1]),(cross[3],base[0]),
              [(.14,2.06),(.38,2.07),(.62,2.04),(.86,2.02),(.94,2.05)]))
    landing(nodes,head,high,[(top,1),(upper,2),(lane,3)])
    landing(nodes,centre,cross,[(mid,1),(upper,0),(lower,2),(alley,3)])
    landing(nodes,foot,base,[(shore,1),(lower,0),(road,3)])
