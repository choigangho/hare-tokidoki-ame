"""N233. Keep the transverse shop steps out of the through street."""
import numpy as np
from avenue73 import FRAME, ORIGIN, local
from arcade196 import SHADES
from bend460 import sheet

# Local front of B2532. u is east along the arcade, v towards the door.
AXES=np.array([[1,-.052],[.052,1]])/np.hypot(1,.052)


def en(u,v):
    st=np.array([u-20,v])@AXES+[20,-26]
    return np.round(ORIGIN+st@FRAME,6).tolist()


def in_shop(p):
    return (local(p)-[20,-26])@AXES.T+[20,0]


# From the street inwards. Left and right depths, level above grade,
# and the visibility of the front. The last pair ends the model.
DARK=[(-.032,-.061,.209,'partial'),
      (.238,.263,.491,'occluded'),
      (.480,.498,.704,'uncertain'),
      (.733,.745,.926,'partial'),
      (.985,1.018,1.138,'partial'),
      (1.252,1.286,1.346,'partial'),
      (1.56,1.60,1.346,'limit')]
LIGHT=[(-.108,-.151,.105,'partial'),
       (.167,.134,.208,'partial'),
       (.572,.518,.312,'partial'),
       (1.817,1.711,.312,'limit')]

# Actual extent, dark northern line, southern line, southern extent.
# The upper landings project behind the line of the tiled storefront.
PROFILE=[
    (16.01,-.083,-1.584,-7.047,-7.846),
    (16.175,-.032,-1.602,-7.043,-7.970),
    (16.414,1.560,-1.638,-7.041,-8.141),
    (17.122,1.600,-1.642,-7.008,-8.49),
    (17.243,-.061,-1.655,-7.017,-8.605),
    (18.52,-.042,-1.67,-7.052,-8.815),
    (19.736,-.062,-1.661,-7.069,-8.798),
    (20.797,-.109,-1.646,-7.084,-8.702),
    (21.008,-.108,-1.65,-7.088,-8.689),
    (21.116,1.817,-1.651,-7.096,-8.670),
    (22.496,1.711,-1.656,-7.127,-8.509),
    (22.855,-.151,-1.64,-7.124,-8.236),
    (23.27,-.202,-1.603,-7.135,-7.926),
    (24.012,-.225,-1.546,-7.137,-7.919),
    (24.719,-.274,-1.497,-7.107,-7.934),
    (25.498,-.39,-1.462,-7.126,-7.964)]


def flight(rows,start,marks,z,panels):
    a,b,c,d=[in_shop(r[3:5]) for r in rows[start:start+4]]
    def along(p,q,v):
        u=p[0]+(v-p[1])*(q[0]-p[0])/(q[1]-p[1])
        return en(u,v)
    fronts=[]
    for i,(l,r,y,state) in enumerate(marks):
        west,east=along(a,b,l),along(d,c,r)
        if i==0:
            west,east=rows[start][3:5],rows[start+3][3:5]
        if i==len(marks)-1:
            west,east=rows[start+1][3:5],rows[start+2][3:5]
        fronts.append([west+[round(z+y,5)],east+[round(z+y,5)]])
    for i,((lo,hi),(back_l,back_r)) in enumerate(zip(fronts,fronts[1:])):
        low=z if not i else fronts[i-1][0][2]
        h=lo[2]
        panels.append([.36,[lo[:2]+[low],hi[:2]+[low],hi,lo]])
        panels.append([.66 if i%2 else .70,[lo,hi,back_r[:2]+[h],back_l[:2]+[h]]])
        # The skirt stops at the lab's ordinary road edge. No second
        # walkable floor beneath the stairs or faces across the doorway.
        for near,far in [(lo,back_l),(hi,back_r)]:
            panels.append([.42,[near,far[:2]+[h],far[:2]+[z],near[:2]+[z]]])
    l,r=fronts[-1]
    panels.append([.42,[l,r,r[:2]+[z],l[:2]+[z]]])
    return dict(start=start,grade=z,fronts=fronts,observed=[r[3] for r in marks[:-1]])


def fit(by,houses):
    if 'road80:west' not in by:return
    road=by['road80']
    first,last=road['rows'][0],road['rows'][-1]
    rows=[first]
    cuts=[None]
    for u,n,d,a,s in PROFILE:
        z=round(float(np.interp(u,[16.01,17.511,19.49,21.008,22.855,25.498],
                                     [3.38,3.38,3.42,3.44,3.44,last[2]])),6)
        center=en(u,float(np.interp(u,[16.01,19.49,22.49,25.498],[-3.889,-3.94,-3.83,-3.86])))+[z]
        if u==25.498:center=last[:3]
        r=center+en(u,n)+en(u,s)+[0,1]
        rows.append(r)
        cuts.append(np.round((n-np.array([d+.024,d-.024,a+.024,a-.024]))/(n-s),8).tolist())
    # Keep both recesses within a single shoulder. Shift the dividing
    # line on the existing junction, retaining its other three mouths.
    by['road77:screen']['junction'][2:4]=[rows[1][3:5],rows[1][5:7]]
    prev=by['road80:west']
    prev['rows'][-1]=last[:3]+rows[-1][5:7]+rows[-1][3:5]+[0,1]
    panels=[]
    def inner(i):
        r=rows[i]
        a,b=np.array(r[3:7]).reshape(2,2)
        return [*(a+cuts[i][0]*(b-a)).tolist(),r[2]]
    def outer(i):
        return rows[i][3:5]+[rows[i][2]]
    stairs={'recess':flight(rows,2,DARK,3.38,panels),
            'tile':flight(rows,9,LIGHT,3.44,panels)}
    for step in stairs.values():
        i=step['start']
        ring=[outer(i),outer(i+3)]+[inner(j) for j in range(i+3,i-1,-1)]
        panels.extend(sheet(.49,ring))
    for i in range(1,len(rows)-1):
        if 2<=i<5 or 9<=i<12:continue
        panels.append([.49 if 5<=i<9 else .54,[outer(i),outer(i+1),inner(i+1),inner(i)]])
    road.update(rows=rows,bank_cuts=cuts,bank_shades=SHADES,flush_end=True,
                side_heights=[[r[2],r[2]] for r in rows],
                bank_levels=[None]+[[r[2]]*4 for r in rows[1:]],
                first_bank=dict(start=1,end=len(rows)-1,panels=panels,stairs=stairs))
    road['source']+=' / N233 mat, tile landing and shadowed entrance. Recess #2 hidden. Side flights estimated.'
    for h in houses:
        if h[0]=='B2532':
            h[2][2:4]=[en(22.83,1.86),en(21.067,1.908),en(20.92,.05),
                       en(17.303,.084),en(17.177,1.68),en(16.46,1.72)]
        if h[0]=='B2536':
            h[2][0]=h[2][-1]=en(16.182,.23)
        if h[0]=='B2548':
            h[2][2:4]=[en(16.355,-8.47),en(17.17,-8.94),en(18.52,-9.04),
                       en(20.23,-8.94),en(22.63,-8.82)]
