"""The street-side room at N327 is carried above an open passage."""
import numpy as np


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'road87:0' not in by or 'road87:1' not in by:return
    west,east=by['road87:0'],by['road87:1']
    origin=np.array([328.57,43.254])
    direction=np.array([1,.435])
    direction/=np.linalg.norm(direction)
    axes=np.array([direction,[-direction[1],direction[0]]])
    def xy(u,v):
        return np.round(origin+np.array([u,v])@axes,5).tolist()

    # N343, N346 and N351 see both front corners above the footway.
    # Preserve the plan of the upper room and clear only its underside.
    loft=next(h for h in houses if h[0]=='B2583')
    loft[3]=4.41
    pivot=west['nodes'][1]
    assert east['nodes'][1]==pivot
    cx,cy,level=nodes[pivot]
    def section(l,r,h,riser=0):
        return np.round(np.r_[(np.array(l)+r)/2,level+h,l,r,riser,1],6).tolist()
    def cut(x,y,u,v,h,riser=0):
        return section(xy(x,y),xy(u,v),h,riser)

    # The blue grating, guidance tiles and kerb share one surface.
    # Keep both carriageway axes and the terminal-side seam. Align
    # fractional millimetres on the storefront edge at the opening.
    start=west['rows'][-6][3:5]
    finish=east['rows'][-3][5:7]
    for e,slot in [(west,3),(east,5)]:
        cuts=[None]
        for row in e['rows'][1:]:
            p=row[slot:slot+2]
            if start[0]<=p[0]<=finish[0]:
                row[slot+1]=float(np.interp(p[0],[start[0],finish[0]],[start[1],finish[1]]))
            x=(np.array(p)-origin)@direction
            width=abs((np.array(row[5:7])-row[3:5])@axes[1])
            offsets=[np.interp(x,[-7,-3,0,2,5,11,17],dist) for dist in [
                [.31,.30,.302,.323,.323,.30,.30],
                [.96,.93,.947,.978,1.029,1.058,1.06],
                [1.23,1.18,1.211,1.251,1.303,1.334,1.34],
                [2.73,2.725,2.713,2.685,2.739,2.78,2.78],
            ]]
            f=np.array(offsets)/width
            cuts.append(np.round(f if slot==3 else 1-f[::-1],7).tolist())
        e['flush_end']=True
        e['bank_cuts']=cuts
        colors=[.40,.57,.49,.57,.64]
        e['bank_shades']=colors if slot==3 else colors[::-1]
        e['source']+=' / N327 N334 inland sidewalk, grating and kerb, endpoints estimated'

    # The first span is a guide across the existing road. Beyond it
    # only one face is emitted at each location, including the side bay
    # on the right of the approach. Ends behind the sign are estimates.
    delta=.32*direction
    head=section([cx,cy]-delta,[cx,cy]+delta,0)
    head[:3]=nodes[pivot]
    rows=[head,section(start,finish,0),
          cut(.18,.52,2.989,.48,.005),
          cut(.182,1.14,2.941,1.13,.011),
          cut(.135,2.18,2.856,2.17,.019),
          cut(.073,3.44,2.843,3.45,.028),
          cut(.027,4.97,2.892,4.99,.039),
          cut(.016,5.91,1.555,5.949,.05),
          cut(.115,6.512,1.471,6.533,.293,1),
          cut(.128,6.755,1.452,6.794,.495,1),
          cut(.143,7.020,1.441,7.046,.697,1),
          cut(.143,7.272,1.441,7.298,.907,1),
          cut(.134,7.73,1.529,7.75,.907),
          cut(.127,8.31,1.61,8.33,.907)]
    def right(i,h=None):
        row=rows[i]
        return row[5:7]+[row[2] if h is None else h]
    wing=[right(7),right(6),xy(2.932,6.444)+[round(level+.05,3)],right(8,rows[7][2])]
    # The ceiling ends before the first rise. Make this a real node
    # so headroom is checked separately from the exposed upper deck.
    stop=len(nodes)
    nodes.extend([rows[7][:3],rows[-1][:3]])
    edges.append(dict(id='N327:porch',kind='골목',layer=0,estimated=True,
        nodes=[pivot,stop],steps=0,shared_start=True,flush_end=True,keep_sections=True,
        source='field: N327 N334 passage under B2583 / hidden right verge and slope estimated',
        rows=rows[:8],apron=wing))
    edges.append(dict(id='N327:steps',kind='계단',layer=0,estimated=True,
        nodes=[stop,stop+1],steps=4,flush_start=True,keep_sections=True,
        source='field: N327 N334 four lips beyond B2583 / frontage scale, rises, depths, obscured ends and deck estimated',
        rows=rows[7:]))
