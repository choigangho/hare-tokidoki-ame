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
    relocate(g,nodes,first,[337.63,298.769,36.49])
    relocate(g,nodes,second,[339.952,300.319,36.39])
    front=extra('park:gate','계단')
    yard=[[336.562,299.718],[337.744,299.388],[337.895,299.832],
          [339.03,298.604],[338.224,298.037],[336.732,298.72],[336.251,299.917]]
    arm=junction(g,nodes[first],yard,'N004 h000/045 gate / GSI 2221 / estimated',[0,2,5])
    # N004: the lower two stones flare towards the pots. The faint
    # double line under the blue gate may be a threshold or a groove.
    gate=[
        s([336.414,299.989],[337.452,299.66],36.55,1,[337.058,299.705]),
        s([336.259,300.188],[337.283,299.908],36.647,1,[336.739,300.08]),
        s([336.18,300.359],[337.13,300.357],36.748,1,[336.586,300.368]),
        s([336.079,300.519],[337.037,300.713],36.88,1,[336.461,300.541]),
        s([335.988,300.672],[336.805,301.008],37.006,1,[336.279,300.795]),
        s([335.788,300.772],[336.531,301.226],37.121,1,[336.089,300.949]),
        s([335.582,300.849],[336.28,301.403],37.244,1,[335.891,301.046]),
        s([335.357,300.961],[336.045,301.586],37.362,1,[335.623,301.23]),
        s([335.141,301.071],[335.817,301.745],37.488,1,[335.404,301.355]),
        s([334.926,301.169],[335.624,301.855],37.565,1,[335.186,301.465]),
        s([334.715,301.257],[335.403,301.953],37.602,1,[334.974,301.556]),
        s([334.381,301.396],[335.058,302.129],37.602)]
    arm(front,0,gate,node(gate[-1]))
    front.update(elbows=[r[:2] for r in front['rows']],exposed_left=True,
                 source='field: N004 h000/h045 gate, lower fan / threshold, blind ends and scale estimated')
    # N004 h315 and N005 h225. At the timber house a flight rises on
    # the right. Keep a continuous, narrower lane along its south side.
    approach=extra('park:west','골목')
    door=extra('park:stone','계단')
    split=node([325.047,299.592,35.683])
    ring=[[324.54,299.628],[324.598,300.618],[325.58,300.546],
          [325.73,298.914],[324.52,298.826],[324.532,299.548]]
    arm(approach,5,[
        s([336.262,298.833],[335.928,299.858],36.462),
        s([335.806,299.027],[335.59,299.866],36.438),
        s([335.159,299.16],[335.107,299.906],36.411),
        s([334.53,299.203],[334.49,299.932],36.367),
        s([333.746,299.214],[333.654,299.937],36.301),
        s([332.865,299.218],[332.76,299.948],36.242),
        s([331.865,299.236],[331.784,299.98],36.168),
        s([330.964,299.236],[330.985,300.011],36.116),
        s([329.728,299.207],[329.802,300.076],36.067),
        s([328.52,299.177],[328.622,300.172],35.993),
        s([327.44,299.105],[327.451,300.316],35.907),
        s([326.55,298.966],[326.49,300.464],35.844)],split)
    cap(nodes,approach,ring,2,approach['rows'])
    fork=junction(g,nodes[split],ring,'N004 h315 / N005 h225 / obscured split and scale estimated')
    stones=[
        s([324.263,299.677],[324.284,300.605],35.813,1),
        s([323.974,299.653],[323.93,300.625],35.944,1),
        s([323.679,299.642],[323.624,300.649],36.125,1),
        s([323.342,299.631],[323.335,300.69],36.293,1),
        s([323.047,299.627],[323.086,300.747],36.488,1),
        s([322.736,299.624],[322.77,300.759],36.67,1),
        s([322.419,299.629],[322.4,300.788],36.835,1),
        s([322.088,299.647],[322.048,300.851],37.02,1),
        s([321.812,299.674],[321.736,300.875],37.165,1),
        s([321.252,299.715],[321.133,300.902],37.165)]
    fork(door,0,stones,node(stones[-1]))
    # The last centimetres of run before the face are pitched. Heights
    # are fitted to the visible toes, independently of the next lip.
    door['riser_m']=[0,0,.130,.131,.099,.103,.133,.105,.114,.138,.099,0]
    # Rejoin LN139 below the doorway. The wall masks the back of
    # the bend. DEM1 at its north lip includes the higher house lot.
    continuing=[
        s([323.84,298.793],[323.823,299.522],35.821),
        s([323.118,298.77],[323.097,299.507],36.036),
        s([322.21,298.736],[322.181,299.52],36.234),
        s([321.382,298.714],[321.313,299.561],36.437),
        s([320.633,298.68],[320.543,299.67],36.596),
        s([319.754,298.638],[319.55,299.876],36.731),
        s([318.96,298.576],[318.716,299.959],36.847),
        s([318.259,298.493],[318.102,299.935],36.94)]
    fork(west,4,continuing+[r for r in west['rows'] if r[0]<317.7],west['nodes'][1])
    arm(link,2,[s([338.233,300.116],[339.319,298.827],36.46)],second)

    # N004 h090: two public climbs divide at the projecting stone wall.
    court=[[338.376,300.478],[339.592,301.05],[339.916,301.476],[340.801,300.331],
           [341.067,300.137],[340.183,299.578],[339.612,299.067],[338.645,300.347]]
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
        (338.221,300.66,339.747,301.494,36.667,0.134),
        (337.523,301.604,338.679,302.559,37.048,0.107),
        (336.741,302.038,337.794,303.445,37.377,0.088),
        (336.213,302.289,337.017,303.958,37.657,0.078),
        (335.723,302.706,336.37,304.147,37.901,0.066),
        (335.17,302.96,336.04,304.127,38.094,0.057)])
    # Vegetation hides the next bend. Return to the DEM on the far side.
    run.extend([s([334.814,303.374],[335.709,304.292],38.29,1),
                s([334.541,303.969],[335.491,304.72],38.39),
                s([334.252,304.67],[335.164,305.28],38.46),
                s([333.847,305.309],[334.666,306.015],38.50)])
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
        (340.065,301.778,340.999,300.568,36.438,0.138),
        (340.662,302.099,341.965,301.168,36.798,0.144),
        (341.47,302.592,342.524,301.505,37.036,0.158),
        (342.262,302.977,343.277,301.912,37.349,0.156),
        (343.216,303.522,344.146,302.461,37.638,0.166)])
    tail=wall['rows'][10:]
    tail[:4]=[s([343.887,303.795],[344.51,302.532],37.758,1),
              s([344.672,303.775],[344.915,302.439],37.918,1),
              s([345.31,303.475],[345.364,302.199],38.078,1),
              s([345.89,303.172],[345.933,301.996],38.238,1)]
    arm(wall,2,run+tail,wall['nodes'][1])
    wall['rows'][1][2]=36.30
    before=run[-1]
    for row in tail:
        faces.append(round(abs(row[2]-before[2]),3) if row[7] else 0)
        before=row
    wall.update(riser_m=faces,source=wall['source']+' / N004 h090 h135 five long treads, upper tie estimated')

    # N005 h315: split the descent at the flat park access, before the
    # two bollards. Below the park the narrow lane continues downhill.
    mid=node([342.627,293.672,34.12])
    climb=extra('park:rise','계단')
    path=extra('park:walk','골목')
    entry=[[342.265,294.287],[343.897,294.771],[344.041,295.058],
           [343.298,292.832],[342.468,292.371],[341.683,292.307],
           [341.233,294.069]]
    arm=junction(g,nodes[mid],entry,'N005/007/006 / park and drain / DEM1 estimated',[0,2,4])
    # Low granite sill in front of the sign, followed by four long
    # steps. Only the return at the top is hidden by the black rail.
    ramp,faces=treads(s(*entry[:2],34.12),[
        (342.38,294.474,344.001,295.016,34.22,.10),
        (342.261,295.666,343.544,295.993,34.468,.159),
        (341.86,296.314,343.13,296.841,34.748,.150),
        (341.568,296.787,342.659,297.774,35.025,.153),
        (341.144,297.436,342.177,298.427,35.346,.161),
        (340.814,297.948,341.789,298.927,35.54,.121),
        (340.538,298.475,341.572,299.343,35.83,.17),
        (340.34,298.938,341.355,299.717,36.105,.17),
        (340.228,299.316,341.195,299.985,36.30,.134)])
    arm(climb,0,ramp,second)
    cap(nodes,climb,court,4,climb['rows'])
    climb['rows'][-2][2]=36.30
    climb.update(riser_m=faces+[0,0],source='field: N005 h315 h000 h270 / sign sill and four lips, upper return estimated')
    lower['nodes'][1]=mid
    # The paving narrows between the hedge and the rail, then
    # bends back around the lower entrance. Follow the two edges
    # separately, returning to the lower survey out of sight.
    return_lane=[
        s([344.115,285.142],[344.967,285.324],31.537),
        s([343.888,285.998],[344.639,286.192],31.875),
        s([343.598,286.961],[344.374,287.124],32.249),
        s([343.259,288.064],[344.025,288.166],32.645),
        s([342.84,289.188],[343.603,289.203],33.071),
        s([342.476,290.074],[343.207,290.179],33.39),
        s([342.17,290.968],[342.907,291.069],33.687),
        s([341.873,291.795],[342.627,291.948],33.979)]
    lower['rows'][49:51]=[s([344.351,284.021],[345.262,284.244],31.111,1),
                          s([344.252,284.522],[345.165,284.683],31.275,1)]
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
    approach['source']='field: N004 h315 / western fork / DEM1 and hidden edges estimated'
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
    for e in (forest,wall,link,west,climb,lower,front,approach,door):
        e['steps']=sum(r[7] for r in e['rows'])
        for k in ('rounded_corners','survey_sections','measured_sections','max_dem_delta'):
            e.pop(k,None)
