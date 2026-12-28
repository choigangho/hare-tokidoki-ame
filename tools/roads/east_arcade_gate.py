"""North quay entrance: the pedestrian spine and the RDCL bypass are distinct."""
import numpy as np
from arcade_end import junction,reverse
from field import section as s


def gate(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'join102' not in by:return
    def chain(key,n):
        return [by[key+'.0:'+str(i)] for i in range(n)]
    sea,corner=chain('osm_123166488',2)
    west=by['osm_123167099.0']
    south,arc,inner,north=chain('osm_123167178',4)
    alley,exit_arm=chain('osm_1463673887',2)
    low,bow,high=chain('gsi_rdcl_136',3)
    bank=by['osm_1463673880.0:6']
    onward=by['osm_1463673880.0:7']
    bottom,top=bow['nodes']
    g.edges[:]=[e for e in g.edges if e['id'] not in ('join102','join103')]
    # Keep the original approach samples outside the two common surfaces.
    # Place redundant snap points on the approach cross-sections instead.
    def place(i,p):
        assert g.nodes.pop(tuple(nodes[i][:2]))[0]==i
        nodes[i]=p[:3]
        g.nodes[tuple(p[:2])]=[i,p[2]]
        return i
    place(bottom,[721.92,309.74,4.36])
    place(top,[726.44,328.19,4.45])
    via=s((730.79,305.48),(726.13,299.06),4.23)
    toe=s((722.80,298.91),(714.74,303.49),4.25)
    storefront=s((722.64,319.66),(728.09,317.72),4.45)
    out=s((714.62,316.75),(719.52,318.23),4.52)
    into=s((721.40,326.38),(723.66,323.32),4.46)
    lane=s((720.87,331.17),(721.73,332.04),4.54)
    lane[8]=0
    a=place(sea['nodes'][1],via)
    b=place(west['nodes'][0],toe)
    c=place(low['nodes'][0],out)
    d=place(high['nodes'][1],into)
    m=place(arc['nodes'][1],storefront)
    n=place(north['nodes'][0],lane)
    source='GSI 2201 / RDCL 136 / OSM pedestrian 123167178 / DEM1, arcade and plaza margins estimated'
    ring=[[716.02,311.54],[720.36,314.21],[720.97,314.06],[726.58,312.34],
          [727.14,309.14],[723.61,300.69],[723.01,300.32],[714.32,305.10]]
    arm=junction(g,nodes[bottom],ring,source)
    arm(low,0,[s((715.05,314.12),(719.91,316.32),4.46),out],c)
    arm(arc,2,[s((721.71,316.54),(727.27,314.68),4.40),storefront],m)
    arm(corner,4,[via],a)
    arm(south,6,[toe],b)
    south['id']='osm_123167099.0:entry'
    south['kind']='찻길'
    sea['source']+=' / RDCL 136 approach'
    sea.update(rows=sea['rows'][:90]+[s((731.23,295.63),(735.84,300.44),3.87),
         s((727.88,297.36),(733.41,302.86),4.07),reverse(via)],flush_end=True)
    # On the southwest street the 2201 pairs open out on the bend.
    # Share the four cut corners at the junction, not four road caps.
    cross=west['nodes'][1]
    uphill=by['osm_62102347.0:1']
    downhill=by['osm_62102347.0:2']
    mall=by['osm_123167195.0:0']
    ring=[[669.01,265.58],[678.07,272.06],[680.79,270.98],[684.07,264.14],
          [683.48,261.68],[672.91,258.26],[671.28,258.06],[668.23,265.09]]
    arm=junction(g,nodes[cross],ring,source+' / southwest 2201 corners')
    arm(uphill,0,[reverse(r) for r in uphill['rows'][:-34][::-1]],uphill['nodes'][0])
    arm(downhill,4,downhill['rows'][34:],downhill['nodes'][1])
    arm(mall,6,mall['rows'][27:],mall['nodes'][1])
    # Interpolate distinct sides between bends, retaining the low spot
    # at (714,296) rather than running a constant grade to the junction.
    curve=[]
    for u,h in [(.34,4.52),(.68,4.42),(.91,4.36)]:
        curve.append(s((680.79+10.55*u,270.98+6.12*u),
                       (684.07+11.77*u,264.14+6.75*u),h))
    for u,h in [(0,4.33),(.12,4.31),(.31,4.29),(.57,4.24),(.85,4.20),(1,4.23)]:
        curve.append(s((691.34+22.32*u,277.10+24.04*u),
                       (695.84+24.76*u,270.89+25.73*u),h))
    for r in curve[:-1]:r[8]=0
    arm(west,2,curve+[reverse(toe)],b)
    west.update(flush_end=True)
    for e in (uphill,downhill,mall):
        for tag in ('rounded_corners','survey_sections','measured_sections','fan_adjusted'):
            e.pop(tag,None)
    # The western centreline bends at (717.07,317.92); round inside and
    # outside independently. Keep space for the diagonal arcade entrance.
    bow.update(nodes=[c,d],rows=[out,
        s((714.52,318.65),(719.86,319.03),4.54),
        s((715.10,320.13),(720.39,319.70),4.54),
        s((716.53,321.86),(721.46,321.11),4.53),
        s((719.35,324.59),(722.42,322.42),4.49),into],flush_start=True,flush_end=True)
    ring=[[722.48,329.43],[723.58,330.55],[727.05,332.88],[732.38,329.12],
          [730.17,323.61],[725.36,325.05],[725.02,324.82],[722.04,327.19]]
    arm=junction(g,nodes[top],ring,source)
    arm(exit_arm,0,[lane],n)
    arm(north,2,[s((729.04,335.17),(733.61,330.33),4.43),
                 s((731.14,337.16),(735.09,332.93),4.39)]+north['rows'][31:],north['nodes'][1])
    arm(inner,4,[s((729.23,321.15),(724.16,322.89),4.45),reverse(storefront)],m)
    arm(high,6,[reverse(into)],d)
    # 2201 goes around the forecourt, not along the turning lane.
    # The east lip follows the existing curved cuts and both entrances.
    bow['paving']=([toe[5:7]+[toe[2]],[714.32,305.10,4.36]]+
        [r[3:5]+[r[2]] for r in low['rows'][1:]+bow['rows'][1:]]+
        [ring[7]+[nodes[top][2]],ring[0]+[nodes[top][2]],lane[3:5]+[lane[2]],
         [712.32,323.348,4.65],[705.501,314.932,4.64],[713.982,305.444,4.33]])
    bow['paving_sides']=list(range(len(bow['paving'])-4,len(bow['paving'])))
    bow['source']+=' / GSI 2201 west forecourt; usable extent and wall-side grade estimated'


    # The 2201 pair below EPB_0903 starts at a three-way junction.
    # DEM1 drops abruptly at the raised bank and then stays near 4.59 m.
    # A short stair is inferred here; this is not a photographed count.
    crest=alley['nodes'][0]
    place(crest,[698.64,356.80,6.25])
    ring=[[698.48,354.94],[697.04,356.28],[699.24,358.62],[700.66,357.24],
          [699.77,356.36],[698.79,355.13]]
    arm=junction(g,nodes[crest],ring,source+' / bank steps inferred')
    arm(bank,0,[reverse(r) for r in bank['rows'][:178][::-1]],bank['nodes'][0])
    arm(onward,2,onward['rows'][7:],onward['nodes'][1])
    steps=[]
    for i,t in enumerate([.104,.21,.31,.414,.51,.61,.716,.82,.91,1.]):
        steps.append(s((699.77+2.93*t,356.36-3.04*t),(698.79+2.77*t,355.13-2.83*t),
                       [6.09,5.93,5.76,5.59,5.42,5.25,5.08,4.91,4.75,4.59][i],1))
    def paired(t,z):
        # Project the two long 2201 margins separately, from their
        # respective corners. Their separation changes uphill.
        right=np.array([701.42+19.45*t,352.45-21.28*t])
        origin=np.array([703.52,352.47])
        along=np.array([18.21,-20.43])
        u=(right-origin)@along/(along@along)
        assert 0<u<1
        r=s(origin+u*along,right,z)
        r[8]=0
        return r
    arm(alley,4,steps+[paired(t,z) for t,z in [
        (.10,4.59),(.24,4.59),(.41,4.60),(.63,4.58),(.82,4.55)]]+[reverse(lane)],n)
    alley['kind']='계단'
    for e in (corner,south,arc,inner,low,high,exit_arm,alley):e['flush_end']=True
    for e in (sea,corner,west,south,arc,inner,north,alley,exit_arm,low,bow,high,bank,onward):
        if 'mouth' not in e:e['source']='field: '+source
        e.update(steps=sum(r[7] for r in e['rows']),keep_sections=True,estimated=True)
        for tag in ('rounded_corners','survey_sections','measured_sections','fan_adjusted'):
            e.pop(tag,None)

    # The raised sidewalk cuts across the avenue in front of the
    # underpass. Share a single landing between the four approaches.
    entry=by['osm_62102347.0:0']
    path=by['osm_1463673880.0:5']
    landing=entry['nodes'][1]
    ring=[[646.93,304.30],[654.50,308.60],[655.67,309.90],[657.52,308.55],
          [659.22,306.36],[650.92,298.79],[649.25,299.75],[648.1,301.5]]
    arm=junction(g,nodes[landing],ring,source+' / south of underpass')
    arm(entry,0,[reverse(r) for r in entry['rows'][:9][::-1]],entry['nodes'][0])
    arm(path,6,[reverse(r) for r in path['rows'][:-20][::-1]],path['nodes'][0])
    def arrive(e,i,skip):
        cap=s(ring[i+1],ring[i],nodes[landing][2])
        t=np.subtract(cap[5:7],cap[3:5])
        t=.31*t/np.linalg.norm(t)
        xy=nodes[landing][:2]
        e.update(end_mouth=i,shared_end=True,rows=e['rows'][:-skip]+[
            cap,s(xy-t,xy+t,nodes[landing][2])])
    arrive(bank,2,20)
    arrive(uphill,4,16)
    for tag in ('rounded_corners','survey_sections','measured_sections','fan_adjusted'):
        path.pop(tag,None)

    # Keep the original first flat section at the tunnel stairs.
    landing=entry['nodes'][1]
    rail=by['osm_1033108545.0:7']
    back=by['osm_1033108545.0:6']
    tunnel=by['osm_679798425.0']
    lip=tunnel["rows"][3]
    ring=[[646.20,305.80],[641.97,311.05],lip[3:5],lip[5:7],
          [649.48,316.33],[654.30,311.76],[653.77,310.73],[646.42,305.58]]
    arm=junction(g,nodes[landing],ring,source+' / tunnel threshold')
    arm(rail,0,rail['rows'][15:],rail['nodes'][1])
    arm(tunnel,2,tunnel["rows"][4:],tunnel['nodes'][1])
    arm(back,4,[reverse(r) for r in back['rows'][:-15][::-1]],back['nodes'][0])
    arrive(entry,6,len(entry['rows'])-2)
    for e in (rail,back,tunnel):
        for tag in ('rounded_corners','survey_sections','measured_sections','fan_adjusted'):
            e.pop(tag,None)
