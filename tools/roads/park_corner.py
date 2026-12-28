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
    relocate(g,nodes,second,[339.65,300.38,36.47])
    front=extra('park:gate','계단')
    yard=[[335.98,300.73],[337.09,300.45],[337.34,300.57],
          [337.99,299.03],[337.04,298.77],[335.66,299.01],[335.68,300.11]]
    arm=junction(g,nodes[first],yard,'N004 h000/045 gate / GSI 2221 / estimated',[0,2,5])
    # N004 h045: two shallow lips flare toward the pots, followed
    # by narrower courses turning toward the gate. Keep the sill height.
    gate=[
        s([336.005,300.93],[336.89,300.67],36.55,1),
        s([335.938,301.137],[336.81,300.89],36.64,1),
        s([335.862,301.332],[336.73,301.11],36.749,1),
        s([335.778,301.523],[336.65,301.32],36.866,1),
        s([335.683,301.721],[336.56,301.53],36.988,1),
        s([335.571,301.924],[336.46,301.75],37.102,1),
        s([335.45,302.118],[336.34,301.99],37.223,1),
        s([335.324,302.308],[336.2,302.24],37.342,1),
        s([335.196,302.491],[336.04,302.5],37.46,1),
        s([335.07,302.67],[335.86,302.77],37.58,1),
        s([334.79,302.91],[335.52,303.21],37.58)]
    # Follow the forward bulge of the lowest stone under the flowerpots.
    for row,offset in zip(gate[:4],[(.02,-.078),(.015,-.064),(.01,-.039),(.005,-.013)],strict=True):
        row[:2]=np.round(np.add(row[:2],offset),3).tolist()
    arm(front,0,gate,node(gate[-1]))
    front.update(elbows=[r[:2] for r in front['rows']],exposed_left=True,
                 source='field: N004 h000/h045 gate, lower fan / ten rises and depth estimated')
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
    court=[[338.05,301.13],[339.51,301.93],[340.45,301.48],[340.92,300.02],
           [340.77,299.78],[339.80,299.18],[338.96,299.08],[338.22,300.80]]
    arm=junction(g,nodes[second],court,'N004 h045/090 stone wall / GSI 2221 / DEM1 estimated')
    cap(nodes,link,court,6,link['rows'])
    # Long shallow upper treads follow the wall, separated from the gate
    # by the drain. Retain the surveyed forest return beyond the bend.
    # N004 h045: the first two exposed cross edges stand far apart.
    # A sloping tread carries part of the rise before the next lip.
    run=[
        s([337.91,301.28],[339.37,302.06],36.75,1),
        s([337.66,301.55],[339.12,302.30],36.91),
        s([337.42,301.80],[338.85,302.50],37.19,1),
        s([336.88,302.35],[338.27,302.98],37.46,1),
        s([336.53,302.71],[337.85,303.32],37.66,1),
        s([336.28,302.98],[337.56,303.57],37.82,1),
        s([336.06,303.20],[337.31,303.79],37.97,1),
        s([335.79,303.47],[337.00,304.05],38.08,1),
        s([335.44,303.85],[336.59,304.40],38.18),
        s([335.04,304.25],[336.19,304.74],38.29,1),
        s([334.60,304.71],[335.62,305.17],38.39),
        s([334.08,305.19],[335.05,305.70],38.46),
        s([333.72,305.49],[334.55,306.12],38.50)]
    arm(forest,0,run+forest['rows'][12:],forest['nodes'][1])
    forest['rows'][1][2]=36.60
    faces=[0,0,.12,0,.125,.134,.118,.11,.112,.10,0,.10,0,0,0]
    for a,b in zip(forest['rows'][14:],forest['rows'][15:]):
        faces.append(round(abs(b[2]-a[2]),3) if b[7] else 0)
    forest.update(riser_m=faces,source=forest['source']+' / N004 h045 sloped treads, upper rest estimated')
    forest.pop('junction')
    zs=[36.60,36.60,36.30,36.30,36.30,36.30,36.55,36.55]
    forest.update(paving=[[x,y,z] for (x,y),z in zip(court,zs,strict=True)],
                  paving_center=nodes[second],paving_sides=[1,3,5,7])
    link['rows'][-2][2]=36.55
    arm(wall,2,[
        s([340.83,301.60],[341.38,300.18],36.45,1),
        s([341.21,301.71],[341.80,300.32],36.61,1),
        s([341.61,301.83],[342.22,300.47],36.77,1),
        s([342.05,301.97],[342.63,300.61],36.94,1),
        s([342.51,302.11],[343.05,300.75],37.10,1)]+wall['rows'][7:],wall['nodes'][1])

    wall['rows'][1][2]=36.30

    # N005 h315: split the descent at the flat park access, before the
    # two bollards. Below the park the narrow lane continues downhill.
    mid=node([342.77,293.62,34.12])
    climb=extra('park:rise','계단')
    path=extra('park:walk','골목')
    entry=[[341.84,294.43],[343.45,294.59],[343.86,294.55],
           [343.97,292.69],[343.55,292.56],[341.94,292.48]]
    arm=junction(g,nodes[mid],entry,'N005/007/006 / park and drain / DEM1 estimated')
    ramp=[]
    for x,y,u,v,z in [
        (341.79,294.87,343.42,295.04,34.28),(341.75,295.31,343.24,295.47,34.45),
        (341.70,295.73,343.07,295.89,34.62),(341.57,296.19,342.89,296.32,34.79),
        (341.35,296.57,342.71,296.76,34.96),(341.15,296.91,342.55,297.15,35.13),
        (340.96,297.23,342.41,297.49,35.30),(340.78,297.53,342.18,297.81,35.47),
        (340.59,297.85,341.94,298.15,35.64),(340.40,298.17,341.71,298.47,35.81),
        (340.21,298.49,341.48,298.79,35.98),(340.04,298.78,341.24,299.13,36.14),
        (339.91,299.00,341.01,299.45,36.30)]:
        ramp.append(s([x,y],[u,v],z,1))
    arm(climb,0,ramp,second)
    cap(nodes,climb,court,4,climb['rows']+[s([339.86,299.09],[340.89,299.62],36.30)])
    climb['rows'][-2][2]=36.30
    lower['nodes'][1]=mid
    cap(nodes,lower,entry,4,lower['rows'][:68]+[s([341.95,292.20],[343.56,292.29],34.12)])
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
