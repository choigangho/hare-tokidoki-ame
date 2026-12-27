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
