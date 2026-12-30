"""N004's two parallel flights and the park entrance on the N005 landing."""
import numpy as np
from arcade_end import junction
from east_passage import cap
from east_switchback import relocate
from field import section as s


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'LN133' not in by:return
    west,link,forest,wall,lower=[by[k] for k in ('LN139','LN133','LN029','LN098','LN057')]
    def node(p):
        i=g.node(p[:2],p[2])[0]
        assert i==len(nodes)
        nodes.append(p[:3])
        return i
    def extra(key,kind):
        e=dict(id=key,kind=kind,steps=0,layer=0)
        g.edges.append(e)
        return e

    # N004 h000/045: the flowerpot steps stop at a blue gate.
    # The high route past the gate starts farther east, at the wall.
    first,second=link['nodes']
    relocate(g,nodes,first,[336.73,299.66,36.49])
    relocate(g,nodes,second,[339.44,300.33,36.39])
    front=extra('park:gate','계단')
    yard=[[335.98,300.73],[337.09,300.32],[337.34,300.57],
          [337.99,299.03],[337.04,298.77],[335.66,299.01],[335.68,300.11]]
    arm=junction(g,nodes[first],yard,'N004 h000/045 gate / GSI 2221 / estimated',[0,2,5])
    # N004: the lower two stones flare towards the pots. The faint
    # double line under the blue gate may be a threshold or a groove.
    gate=[
        s([336.0,301.221],[336.865,300.559],36.55,1,[336.51,300.735]),
        s([335.922,301.461],[336.79,300.85],36.647,1,[336.337,301.196]),
        s([335.906,301.648],[336.799,301.324],36.748,1,[336.291,301.519]),
        s([335.865,301.833],[336.832,301.69],36.88,1,[336.232,301.724]),
        s([335.831,302.008],[336.714,302.047],37.006,1,[336.147,302.025]),
        s([335.677,302.17],[336.53,302.345],37.121,1,[336.02,302.234]),
        s([335.51,302.312],[336.354,302.596],37.244,1,[335.867,302.393]),
        s([335.336,302.494],[336.195,302.848],37.362,1,[335.678,302.657]),
        s([335.17,302.671],[336.035,303.075],37.488,1,[335.514,302.849]),
        s([335.001,302.836],[335.891,303.244],37.565,1,[335.346,303.026]),
        s([334.833,302.99],[335.716,303.411],37.602,1,[335.178,303.184]),
        s([334.566,303.234],[335.451,303.694],37.602)]
    arm(front,0,gate,node(gate[-1]))
    front.update(elbows=[r[:2] for r in front['rows']],exposed_left=True,
                 source='field: N004 h000/h045 gate, lower fan / threshold, blind ends and scale estimated')
    arm(west,5,[s([335.18,298.87],[335.16,300.15],36.50),
                s([334.48,298.74],[334.37,300.19],36.49)]+west['rows'][10:],west['nodes'][1])
    # N004 h315: the path beside the timber house does not dart
    # toward the north edge. The skew cuts turn before the guide.
    approach=west['rows'][3:12]
    start,end=np.array(approach[0][:2]),np.array(approach[-1][:2])
    for row in approach[1:-1]:
        left,right=np.array(row[3:5]),np.array(row[5:7])
        t=(start[0]-(left[0]+right[0])/2)/(start[0]-end[0])
        y=start[1]+(end[1]-start[1])*t*t*(3-2*t)
        row[:2]=np.round(left+(right-left)*(y-left[1])/(right[1]-left[1]),3).tolist()
    arm(link,2,[s([337.79,300.71],[338.46,299.04],36.52)],second)

    # N004 h090: two public climbs divide at the projecting stone wall.
    court=[[338.012,301.015],[339.35,301.14],[339.799,301.43],[340.243,300.053],
           [340.235,299.79],[339.685,299.04],[338.96,299.08],[338.22,300.8]]
    arm=junction(g,nodes[second],court,'N004 h045/090 stone wall / GSI 2221 / DEM1 estimated')
    cap(nodes,link,court,6,link['rows'])
    # The long landings on either side of the projecting wall are
    # pitched. Insert a plain section on long rises, not another step.
    def treads(first,marks):
        rows=[first]
        faces=[0,0]
        for x,y,u,v,z,rise in marks:
            end=s([x,y],[u,v],z,1)
            start=rows[-1]
            if z-start[2]>.30:
                mid=(np.array(start)+end)/2
                rows.append(s(mid[3:5],mid[5:7],round((start[2]+z-rise)/2,3)))
                faces.append(0)
            rows.append(end)
            faces.append(rise)
        return rows[1:],faces

    run,faces=treads(s(*court[:2],36.426),[
        (337.928,301.238,339.646,301.505,36.667,.134),
        (337.592,302.363,339.003,302.869,37.048,.107),
        (337.003,303.037,338.472,304.003,37.377,.088),
        (336.592,303.452,337.915,304.749,37.657,.078),
        (336.273,304.011,337.371,305.147,37.901,.066),
        (335.839,304.438,337.054,305.240,38.094,.057)])
    # Vegetation hides the next bend. Return to the DEM on the far side.
    run.extend([s([335.32,304.90],[336.38,305.47],38.29,1),
                s([334.71,305.19],[335.70,305.84],38.39),
                s([334.08,305.33],[335.06,306.01],38.46),
                s([333.72,305.49],[334.55,306.12],38.50)])
    faces.extend([.100,0,0,0])
    arm(forest,0,run+forest['rows'][12:],forest['nodes'][1])
    forest['rows'][1][2]=36.426
    forest['source']+=' / N004 h045 h090 sloping treads, turn above leaves estimated'
    for a,b in zip(forest['rows'][len(faces)-1:],forest['rows'][len(faces):]):
        faces.append(round(abs(b[2]-a[2]),3) if b[7] else 0)
    forest['riser_m']=faces
    forest.pop('junction')
    zs=[36.426,36.426,36.30,36.30,36.30,36.30,36.44,36.44]
    forest.update(paving=[[x,y,z] for (x,y),z in zip(court,zs,strict=True)],
                  paving_center=nodes[second],paving_sides=[1,3,5,7])
    link['rows'][-2][2]=36.44
    run,faces=treads(s(*court[2:4],36.30),[
        (340.042,301.664,340.509,300.209,36.438,.138),
        (340.712,301.763,341.622,300.445,36.798,.144),
        (341.64,301.952,342.262,300.572,37.036,.158),
        (342.515,302.046,343.108,300.699,37.349,.156),
        (343.598,302.234,344.112,300.921,37.638,.166)])
    tail=wall['rows'][10:]
    arm(wall,2,run+tail,wall['nodes'][1])
    wall['rows'][1][2]=36.30
    before=run[-1]
    for row in tail:
        faces.append(round(abs(row[2]-before[2]),3) if row[7] else 0)
        before=row
    wall.update(riser_m=faces,source=wall['source']+' / N004 h090 h135 five long treads, upper tie estimated')

    # N005 h315: split the descent at the flat park access, before the
    # two bollards. Below the park the narrow lane continues downhill.
    mid=node([342.635,293.436,34.12])
    climb=extra('park:rise','계단')
    path=extra('park:walk','골목')
    entry=[[342.233,294.025],[343.828,294.618],[343.953,294.914],
           [343.362,292.643],[342.564,292.127],[341.786,292.011],
           [341.218,293.738]]
    arm=junction(g,nodes[mid],entry,'N005/007/006 / park and drain / DEM1 estimated',[0,2,4])
    # Low granite sill in front of the sign, followed by four long
    # steps. Only the return at the top is hidden by the black rail.
    ramp,faces=treads(s(*entry[:2],34.12),[
        (342.323,294.248,343.88,294.907,34.22,.10),
        (342.123,295.438,343.38,295.857,34.468,.159),
        (341.677,296.05,342.888,296.706,34.748,.150),
        (341.322,296.518,342.317,297.602,35.025,.153),
        (340.865,297.126,341.77,298.238,35.346,.161),
        (340.552,297.552,341.419,298.573,35.54,.121),
        (340.196,298.071,340.994,298.967,35.83,.153),
        (339.942,298.528,340.631,299.332,36.105,.140),
        (339.768,298.875,340.398,299.598,36.30,.119)])
    arm(climb,0,ramp,second)
    cap(nodes,climb,court,4,climb['rows'])
    climb['rows'][-2][2]=36.30
    climb.update(riser_m=faces+[0,0],source='field: N005 h315 h000 h270 / sign sill and four lips, upper return estimated')
    lower['nodes'][1]=mid
    # The paving narrows between the hedge and the rail, then
    # bends back around the lower entrance. Follow the two edges
    # separately, returning to the lower survey out of sight.
    return_lane=[
        s([344.279,285.005],[345.124,285.234],31.537),
        s([344.206,285.855],[344.947,286.095],31.875),
        s([344.03,286.804],[344.77,287.017],32.249),
        s([343.644,287.883],[344.401,288.037],32.645),
        s([343.15,288.977],[343.91,289.043],33.071),
        s([342.727,289.836],[343.45,289.99],33.39),
        s([342.362,290.707],[343.09,290.858],33.687),
        s([342.01,291.513],[342.752,291.716],33.979)]
    # Both margins approach the first continuous slab together.
    lower['rows'][49:51]=[s([344.4,283.929],[345.304,284.159],31.111,1),
                          s([344.341,284.381],[345.232,284.602],31.275,1)]
    cap(nodes,lower,entry,4,lower['rows'][:51]+return_lane)
    route=[
        s([345.1,295.0],[345.4,292.30],34.10),
        s([348.6,295.48],[348.24,291.73],34.05),
        s([352.1,295.30],[351.56,290.85],34.08),
        s([356.27,294.69],[355.63,289.79],34.10),
        s([361.08,294.07],[360.56,290.22],34.15),
        s([365.25,293.55],[364.86,290.52],34.16),
        s([367.59,293.12],[366.94,290.44],34.14),
        s([369.24,292.25],[368.02,290.19],34.03),
        s([370.42,290.83],[368.78,289.87],33.86),
        s([370.95,289.22],[369.52,288.79],33.74)]
    # There is no hard kerb through the clearing. Round only the open
    # ground between the bollards and the exit, retaining both thresholds.
    sections=np.array([s(entry[2],entry[3],34.12)]+route)
    sweep=[]
    for a,b,c in zip(sections,sections[1:],sections[2:]):
        left=b+.38*(a-b)
        right=b+.38*(c-b)
        for t in (0,.25,.5,.75,1):
            p=(1-t)**2*left+2*t*(1-t)*b+t*t*right
            sweep.append(s(p[3:5],p[5:7],p[2]))
    arm(path,2,sweep+[route[-1]],node(route[-1]))
    west['source']='field: LN139 / N004 west approach / DEM1 estimated'
    link['source']='field: N004 two staggered landings / estimated'
    lower['source']='field: N025/026 and N005 h135 upper slope / GSI 2221 / DEM1 estimated'
    # No visible risers beside the railing below the park.
    for row in lower['rows'][51:]:
        row[7]=0
    # N025 h000: the mapped corridor includes the rail and stone bank.
    # Fit the clear lips. The four long treads climb before the short run.
    ring=lower['junction']
    ring[:2]=[[349.58,258.32],[350.54,258.52]]
    lower['rows'][1]=s(*ring[:2],23.546)
    flight=[
        (349.55,258.66,350.48,258.79,23.70,.124),
        (349.39,259.22,350.35,259.40,23.87,.131),
        (349.22,259.92,350.23,260.08,24.13,.139),
        (349.06,260.57,350.07,260.74,24.419,.132),
        (349.00,260.80,350.01,260.95,24.617,.155),
        (348.94,261.04,349.95,261.21,24.775,.158),
        (348.89,261.27,349.89,261.45,24.932,.157),
        (348.84,261.50,349.83,261.70,25.083,.151),
        (348.79,261.73,349.77,261.94,25.24,.157),
        (348.73,261.97,349.73,262.19,25.405,.165),
        (348.67,262.22,349.68,262.44,25.56,.155),
        (348.60,262.48,349.63,262.68,25.72,.160),
        (348.52,262.76,349.58,262.98,25.89,.170)]
    # Above the bend the tree hides the foot of the wall. Keep DEM1
    # levels at the upper tie and restore the full margins progressively.
    upper=[
        (348.36,263.43,349.44,263.66,25.95,0),
        (348.10,264.36,349.28,264.63,26.03,0),
        (347.85,265.20,349.14,265.48,26.18,.15),
        (347.59,266.09,349.02,266.40,26.23,0),
        (347.31,267.00,348.92,267.33,26.35,.12),
        (347.02,267.89,348.82,268.24,26.41,0),
        (346.77,268.66,348.72,269.04,26.507,.097)]
    lower['rows'][2:21]=[s([x,y],[u,v],z,int(h>0)) for x,y,u,v,z,h in flight+upper]
    faces=[0,0]+[r[-1] for r in flight+upper]
    for a,b in zip(lower['rows'][21:],lower['rows'][22:]):
        faces.append(round(abs(b[2]-a[2]),3) if b[7] else 0)
    lower.update(riser_m=faces,source=lower['source']+' / N025 h000 lower lips, upper return estimated')
    # The upper width changes at the wall. Approach the next guide
    # gradually, without widening the photographed stair at the bottom.
    from east_elbows import follow_bend
    follow_bend(lower['rows'][18:30])
    # N006: only extend as far as the visible fence, no inferred through path.
    descent=extra('park:exit-east','계단')
    rows=[route[-1],
          s([371.17,288.68],[369.85,288.07],33.72),
          s([371.40,288.21],[370.19,287.62],33.56,1),
          s([371.61,287.81],[370.43,287.22],33.40,1),
          s([371.82,287.39],[370.65,286.84],33.23,1),
          s([372.00,286.96],[370.83,286.49],33.06,1),
          s([372.15,286.48],[370.98,286.11],32.90,1),
          s([372.27,285.98],[371.11,285.70],32.74,1),
          s([372.55,284.29],[371.37,284.13],32.68)]
    descent.update(nodes=[path['nodes'][1],node(rows[-1])],rows=rows,
                   steps=sum(r[7] for r in rows),estimated=True,keep_sections=True,
                   source='field: N006 h090 / DEM1 estimated / continuation unverified')
    for e in (forest,wall,link,west,climb,lower,front):
        e['steps']=sum(r[7] for r in e['rows'])
        for k in ('rounded_corners','survey_sections','measured_sections','max_dem_delta'):
            e.pop(k,None)
