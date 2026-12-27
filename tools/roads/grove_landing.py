"""Upper end of LN039. Join both lane traces on one GSI landing."""
import numpy as np
from field import section


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'w1463673886-0' not in by:return
    stair=by['LN039']
    approach=by['w1463673886-0']
    left,right=by['LN131'],by['LN034']
    link=next(e for e in g.edges if e['source']=='snap:w1463673886-0')
    joint=stair['nodes'][1]
    assert left['nodes'][1]==right['nodes'][1]==joint
    assert link['nodes']==[approach['nodes'][1],left['nodes'][0]]
    # The OSM footway reaches the head of the OSM steps, not the west
    # side of the GSI landing. Restore the clipped end and ease into it.
    old=next(p for p,(n,z) in g.nodes.items() if n==link['nodes'][0])
    del g.nodes[old]
    link['nodes'][1]=joint
    h=stair['rows'][-1][2]
    def fix(e,rows,kind):
        e.update(rows=rows,kind=kind,estimated=True,steps=0,keep_sections=True,
                 source='field: LN039 GSI 2221, OSM w1463673886, DEM1, upper fork estimated')
    # The north limit of 2221 is (217.94,156.66) to (222.36,157.81).
    # On the OSM diagonal the survey drops ~0.6 m over >7 m. Ignore
    # the steep terrace at x=218 to the west of the sloping approach.
    start=approach['rows'][0]
    lip=section((221.08,157.477),(219.40,157.04),22.526)
    g.nodes[tuple(lip[:2])]=[link['nodes'][0],lip[2]]
    fix(approach,[start,
        section((216.42,162.18),(215.41,161.13),23.12),
        section((217.82,160.93),(216.76,159.83),22.992),
        section((219.11,159.80),(218.02,158.67),22.806),
        section((219.89,159.19),(218.77,158.10),22.696),
        section((220.52,158.56),(219.10,157.74),22.619),
        section((220.89,157.98),(219.29,157.37),22.566),lip],'비탈')
    # All three short traces are walking guides inside the same pavement.
    # End the slab exactly on both the last stair and the incline.
    bottom=stair['rows'][-1]
    for e in (left,right,link):
        a=lip[:3] if e is link else e['rows'][0][:3]
        b=bottom[:3]
        delta=np.subtract(b[:2],a[:2])
        n=delta[::-1]*[-1,1]*.23/np.linalg.norm(delta)
        fix(e,[section(p[:2]+n,p[:2]-n,p[2]) for p in (a,b)],'골목')
        e['on_paving']=link['id']
    link['paving_sides']=[1,2,4,5]
    link['paving']=[bottom[3:5]+[h],bottom[5:7]+[h],[222.36,157.81,h],
                    lip[3:5]+[lip[2]],lip[5:7]+[lip[2]],[217.94,156.66,h]]


def shrine_side(g):
    """LN073. Follow the east rim of the landing, not a second floor."""
    by={e['id']:e for e in g.edges}
    if 'join78' not in by:return
    low,high,side=[by[k] for k in ('LN073:0','LN073:1','side27')]
    a,b=low['rows'],high['rows']
    assert a[-1][:7]==b[0][:7] and not a[-2][7] and b[1][7]
    # The landing extends past the node up to the next riser. Split
    # that tread without shifting either nosing. The surveyed right
    # edge is locally straight to within 3 mm.
    a[-2][5:7]=[300.757,145.722]
    b.insert(1,section((296.34,144.62),(300.339,146.580),8.77,
                       center=(298.252,145.557)))
    rows=[section((298.32,145.42),(298.604,144.838),8.77),
          section(b[1][5:7],a[-2][5:7],8.77)]
    # B2508: the house path has no paired GSI edges. Both the DEM
    # and the main walk grid crest near 8.98 then fall to 8.84.
    for x,y,u,v,h in [
            (300.60,146.72,300.97,145.86,8.800),
            (300.85,146.88,301.19,146.01,8.835),
            (301.12,147.02,301.37,146.13,8.865),
            (301.42,147.13,301.58,146.23,8.900),
            (301.76,147.19,301.83,146.29,8.930)]:
        rows.append(section((x,y),(u,v),h))
    stations=[(302.30,8.966),(303.18,8.98),(304.94,8.97),(306.70,8.94),
              (307.65,8.92),(308.85,8.90),(309.88,8.89),(311.13,8.86),(311.75,8.837)]
    for row in side['rows']:
        if row[0]<302.2:continue
        row[2]=round(float(np.interp(row[0],*zip(*stations))),3)
        rows.append(row)
    side.update(nodes=[low['nodes'][1],side['nodes'][1]],rows=rows,shared_start=True,
                keep_sections=True,estimated=True,
                source='field: LN073 landing to B2508 / DEM1 + main walk grid / hidden width estimated')
    g.edges.remove(by['join78'])
    g.omit.append(['join78','LN073 중간참에 side27 직접 접속'])

    # At the next landing upper_lane.FIRST starts inside the GSI
    # outline. Recess the rim here, preserving every measured riser.
    up=by['upper-lane']
    c=by['LN073:2']['rows']
    b[-1][5:7]=c[0][5:7]=[296.101,154.646]
    b[-1][8]=c[0][8]=1
    b.insert(-1,section((292.432,152.244),(296.368,154.087),13.47,
                        center=(294.50,153.22)))
    c.insert(1,section((292.07,153.419),(295.834,155.205),13.47,
                        center=(293.952,154.336)))
    # Round the outside of the turn over several treads instead of
    # leaving two acute notches at the ends of the first nosing.
    for rows,offsets in [(b[-3:-8:-1],[.248,.219,.147,.069,.018]),
                         (c[2:5],[.149,.079,.021])]:
        for tread,offset in zip(rows,offsets,strict=True):
            tread[5:7]=np.round(tread[5:7]-offset*np.array([.9024,.4309]),3).tolist()
            tread[8]=1
    up['rows'].insert(1,section(c[1][5:7],b[-2][5:7],13.47))
    up.update(shared_start=True,keep_sections=True,
              source='field: upper_lane.py + w307858902 / recessed landing rim estimated')


def ridge_fork(g):
    """Above N012, GSI 2221 wraps a single three-way stair landing."""
    from arcade_end import junction
    by={e['id']:e for e in g.edges}
    if 'LN022' not in by:return
    west,south,north,path=[by[k] for k in ('LN022','LN041','LN108','side2')]
    arm=junction(g,(275.02,289.22,46.298),[
        [274.07,288.075],[274.07,289.654],[274.67,289.68],
        [276.60,290.02],[276.82,289.37],[274.56,288.08]],
        'GSI 2221 above N012 / lane_net + DEM1 / landing and treads estimated')

    # West GSI strip runs almost level in plan, then bends round
    # B2076. Leave a short rest before entering the narrow access.
    tip=section((271.14,289.15),(271.66,289.69),47.693)
    run=[]
    for row,(x,y,u,v) in zip(west['rows'][-3::-1],[
            (273.82,288.073,273.82,289.643),(273.55,288.07,273.55,289.63),
            (273.28,288.067,273.29,289.62),(273.01,288.065,273.05,289.61),
            (272.74,288.062,272.82,289.60),(272.46,288.06,272.60,289.59),
            (272.15,288.067,272.39,289.58),(271.85,288.13,272.19,289.57),
            (271.56,288.30,272.00,289.58)],strict=True):
        run.append(section((x,y),(u,v),row[2],1))
    run.append(tip)
    arm(west,0,run,west['nodes'][0])
    path['rows']=[tip.copy(),
                  section((270.98,289.42),(271.52,289.90),47.693),
                  section((270.82,289.74),(271.39,290.22),47.693),
                  section((270.67,290.03),(271.20,290.59),47.693),
                  section((270.56,290.22),(270.95,290.89),47.693),
                  section((270.43,290.32),(270.62,291.05),47.693),
                  section((270.22,290.37),(270.27,291.12),47.693),
                  section((269.81,290.34),(269.81,291.16),47.693),
                  path['rows'][-1]]
    path.update(source='field: B2071 approach around B2076 / width estimated',keep_sections=True)

    # Follow the two distinct curbs of the north arm to the blunt end.
    run=[]
    for row,(x,y,u,v) in zip(north['rows'][1:],[
            (274.49,290.16,276.46,290.43),(274.29,290.69,276.28,290.96),
            (274.09,291.22,276.10,291.49),(273.89,291.75,275.90,292.08),
            (273.70,292.26,275.70,292.62),(273.55,292.81,275.49,293.16),
            (273.15,293.72,274.99,294.47)],strict=True):
        run.append(section((x,y),(u,v),row[2],row[7]))
    arm(north,2,run,g.node(run[-1][:2],run[-1][2])[0])

    # The next flight descends between diverging GSI lines. Keep its
    # existing vertical profile and the lower tie-in by N012 intact.
    run=south['rows'][1:]
    for i,(x,y,u,v) in enumerate([
            (276.91,289.10,274.62,287.86),(277.00,288.84,274.69,287.65),
            (277.09,288.59,274.78,287.44),(277.18,288.35,274.87,287.23),
            (277.27,288.11,274.97,287.02),(277.37,287.87,275.08,286.81),
            (277.47,287.63,275.18,286.60),(277.58,287.40,275.29,286.39)]):
        run[i]=section((x,y),(u,v),run[i][2],1)
    source=south['source']
    arm(south,4,run,south['nodes'][1])
    south['source']+=' / lower '+source
