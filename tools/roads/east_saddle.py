"""GSI 2221 / experimental_rdcl, three landings on the wooded east saddle."""
import numpy as np
from arcade_end import junction,reverse
from field import section
from shapely.geometry import LineString


def outward(rows):
    """Walk a survey in reverse, moving each riser flag with its interval."""
    result=[]
    for a,b in zip(rows[::-1],rows[-2::-1]):
        p=reverse(b)
        p[7]=a[7]
        result.append(p)
    return result


def saddle(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'join98' not in by:return
    lo,neck,hi,up,down=[by['osm_'+key] for key in (
        '123167254.0:6','123167254.0:7','123167254.0:8','123167321.0:0','123167321.0:1')]
    west,side,end=[by[k] for k in ('gsi_rdcl_92.0:0','gsi_rdcl_92.0:1','join98')]
    def move(idx,p):
        old=nodes[idx]
        assert g.nodes.pop(tuple(old[:2]))[0]==idx
        nodes[idx]=p
        g.nodes[tuple(p[:2])]=[idx,p[2]]
    # The two OSM subdivisions and the end of RDCL 92 form one junction,
    # not three turns around a triangle. Use the spare points on the ridge
    # and at the closed south-east tip of the mapped pavement.
    hub,cut=neck['nodes']
    top=hi['nodes'][1]
    toe=side['nodes'][1]
    move(toe,[557.9,514.79,65.95])
    move(hub,[547.86,520.86,68.04])
    move(cut,[555.92,526.47,68.55])
    move(top,[565.78,534.61,68.40])
    turn=[553.54,519.29,67.95]
    bend=g.node(turn[:2],turn[2])[0]
    assert bend==len(nodes)
    nodes.append(turn)
    ring=[[545.84,520.55],[546.72,522.58],[548.76,522.25],[550.12,520.78],
          [550.50,520.09],[550.41,518.82],[547.68,518.92],[546.88,518.39],[545.57,520.37]]
    arm=junction(g,nodes[hub],ring,'east saddle / GSI 2221 + RDCL 92 / DEM1 estimated',[0,2,4,7])
    # Preserve the western flight above the last two risers.
    w=outward(west['rows'])
    arm(west,0,[section((545.06,520.69),(546.01,522.81),68.04),
                section((544.52,521.03),(545.28,523.10),68.15,1)]+w,west['nodes'][0])
    # Away from the cut, the OSM chord lies north of both measured margins.
    # Follow the corridor along the bank. The lower run is a grade estimate.
    lower=outward(lo['rows'])
    foot=lower[next(i for i,r in enumerate(lower) if r[0]<528.1):]
    run=[section((546.12,517.88),(544.74,519.71),67.78),
         section((544.02,516.50),(543.12,519.),67.37)]
    # 1 m DEM samples: the upper bank only loses 0.91 m in 8 m,
    # then the fall accelerates below x=537. Split the long grade there.
    def bank(u,z,step):
        a=[544.02-14.83*u,516.50-9.67*u]
        b=[543.12-15.86*u,519.-11.20*u]
        return section(a,b,z,step)
    for u,z in [(.10,67.11),(.22,66.86),(.32,66.65),(.41,66.46)]:
        run.append(bank(u,z,0))
    for u,z in [(.46,66.30),(.51,66.14),(.56,65.99),(.61,65.83),(.65,65.67),
                (.69,65.51),(.73,65.35),(.77,65.19),(.81,65.03),(.85,64.87),
                (.88,64.71),(.91,64.55),(.94,64.39),(.96,64.23),(.98,64.07),(1.,63.90)]:
        run.append(bank(u,z,1))
    arm(lo,7,run+foot,lo['nodes'][0])
    # The stone-step attribute on the long OSM footway was inherited
    # from the perpendicular stair. RDCL shows a normal link to the next fork.
    deck=section((555.19,527.40),(556.65,525.54),68.55)
    arm(neck,2,[section((550.34,523.47),(551.35,521.66),68.15),
                section((551.69,524.52),(552.8,523.45),68.25),
                section((553.15,525.65),(554.54,523.41),68.40),deck],cut)
    neck.update(kind='골목',flush_end=True)
    # A paired 2221 line turns south-east and closes across the bottom.
    # Its extension is not in OSM. Stop at the cap without guessing beyond it.
    elbow=section((554.09,519.85),(552.99,518.73),67.95)
    arm(side,4,[section((552.14,519.98),(552.01,518.76),67.87),elbow],bend)
    side.update(id='saddle:elbow',kind='골목',flush_end=True)
    tail=[elbow.copy()]
    for u,h in [(0.12,67.95),(.22,67.81),(.32,67.66),(.41,67.50),(.49,67.34),
                (.56,67.17),(.63,67.00),(.69,66.83),(.75,66.66),(.81,66.49),
                (.86,66.32),(.91,66.14),(.96,65.95),(1.,65.95)]:
        tail.append(section((554.09+4.36*u,519.85-4.5*u),(552.99+4.36*u,518.73-4.5*u),
                            h,int(h!=tail[-1][2])))
    end.update(id='saddle:toe',nodes=[bend,toe],rows=tail,kind='계단',flush_start=True,
               estimated=True,source='field: GSI 2221 capped side path / DEM1 descent estimated')
    # Second junction: steps pass the short landing on both sides.
    ring=[[563.43,534.55],[565.13,537.51],[567.68,536.19],[566.52,533.35],
          [564.68,531.62],[562.35,533.18]]
    arm=junction(g,nodes[top],ring,'east saddle / GSI 2221 + RDCL stone stairs / DEM1 estimated')
    arm(hi,4,[section((563.23,530.25),(561.60,532.20),68.45),
              section((560.72,528.24),(559.35,530.46),68.56),reverse(deck)],cut)
    hi.update(kind='골목',flush_end=True)
    upper_node=up['nodes'][0]
    # The OSM centre line clings to the northern boundary at the crest.
    # Carry the existing longitudinal intervals down the inside of 2221.
    steps=down['rows'][1:]
    for p in steps[:-1]:
        u=(p[0]-566.85)/(585.72-566.85)
        l=[567.68+18.43*u,536.19-8.41*u]
        r=[566.52+18.29*u,np.interp(u,[0,.556,1],[533.35,527.93,524.0])]
        p[:]=section(l,r,p[2],p[7])
    arm(down,2,steps,down['nodes'][1])

    # Both GSI stair margins continue NW to the junction with RDCL 116.
    # The DEM changes by only 4 cm from x=559 to x=554; this is a
    # landing between two climbs, not a stair on every sample.
    last,alley,path,head=[by[k] for k in (
        'osm_234829112.0:0','osm_234829112.0:1','gsi_rdcl_116.0','join99')]
    midpoint,crest=last['nodes']
    north=path['nodes'][0]
    pad=section((555.86,539.73),(557.61,542.91),70.51)
    move(midpoint,pad[:3])
    move(north,path['rows'][5][:3])
    move(crest,[546.98,550.08,74.851])
    # Use the measured cross sections at each end of the two flights.
    # Interpolate missing nosings only inside the steep parts of the DEM.
    lower=[(563.43,534.55,565.13,537.51,68.40),
           (562.93,534.93,564.67,537.87,68.55),
           (561.42,536.09,563.12,539.12,69.33),
           (560.05,537.15,561.65,540.30,70.16),
           (559.06,537.9,560.16,540.65,70.47)]
    upper=[(547.92,547.05,549.86,549.79,74.851),
           (549.31,545.86,551.02,548.74,74.38),
           (550.14,545.15,551.77,548.08,73.56),
           (551.51,543.99,552.96,547.04,72.09),
           (552.49,543.15,554.02,546.1,71.10),
           (552.73,542.03,554.92,545.29,70.51)]
    def intervals(stops,counts):
        rows=[]
        for a,b,count in zip(stops,stops[1:],counts):
            for x,y,u,v,z in np.linspace(a,b,count+1)[1:]:
                rows.append(section((x,y),(u,v),round(z,3),1))
        return rows
    arm(up,0,intervals(lower,[1,5,5,2])+[
        section((557.71,538.91),(559.32,541.39),70.49),
        section((557.14,538.78),(558.99,541.70),70.49),pad],upper_node)
    up['flush_end']=True
    ring=[[545.47,550.95],[547.53,551.73],[549.86,549.79],[547.92,547.05],
          [546.33,548.39],[545.25,549.31]]
    arm=junction(g,nodes[crest],ring,'GSI 2221 / RDCL 116 + stone steps / DEM1 landing, tread count estimated')
    arm(head,0,[path['rows'][5]],north)
    head.update(id='saddle:north',flush_end=True)
    path.update(rows=path['rows'][5:],flush_start=True)
    # At 1 m resolution the DEM concentrates nine rises on a very short
    # pitch (17 cm on the inner rail). Redistribute them along each margin
    # without moving the change of direction, the top or the landing.
    high=intervals(upper,[3,5,9,6,4])
    for i in (0,2):
        line=LineString([r[i:i+2] for r in upper])
        for j,p in enumerate(high,1):
            t=np.interp(j,[0,3,8,17,23,27],[0,.124,.31,.616,.815,1])
            p[3+i:5+i]=np.round(line.interpolate(t,normalized=True).coords[0],3).tolist()
    for r in high:r[:2]=np.round((np.array(r[3:5])+r[5:7])/2,3).tolist()
    # Descending toward the landing: left is the NE margin.
    for r in high:r[3:7]=r[5:7]+r[3:5]
    arm(last,2,high+[reverse(pad)],midpoint)
    last['flush_end']=True
    # West fork follows the north corner of EPB_0037.
    arm(alley,4,[section((546.14,548.08),(545.12,548.89),75.00,1),
                 section((545.89,547.77),(544.94,548.57),75.15,1),
                 section((545.63,547.48),(544.72,548.30),75.30,1),
                 section((545.37,547.16),(544.54,548.07),75.46,1),
                 section((545.12,546.84),(544.26,547.85),75.61,1)]+alley['rows'][13:],alley['nodes'][1])
    for link in (lo,neck,hi,up,down,west,side,end,last,alley,path,head):
        link['steps']=sum(r[7] for r in link['rows'])
        if link is path:continue
        for tag in ('survey_sections','measured_sections','rounded_corners','fan_adjusted'):
            link.pop(tag,None)
