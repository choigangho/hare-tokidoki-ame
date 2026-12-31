"""N242: the narrow through lane is west of the cycle court."""
import numpy as np
from entry233 import en, in_shop
from arcade196 import SHADES, profile

# Cross-section coordinates in the same arcade frame as N233.
# The mat at the doorway, unlike the kerb beside the railing,
# is not a change in elevation across the street.
SEAMS=np.array([
    (-7.51,-1.03136,-6.70121),(-5.21,-.923,-6.665),
    (-3.51,-.876,-6.627),(-1.41,-.912,-6.644),(.46,-.88,-6.638),
    (1.56,-.876,-6.617),(2.496,-.91,-6.639),(3.51,-1.025,-6.654),
    (4.49,-1.115,-6.659),(5.85,-1.14,-6.665),(7.102,-1.156,-6.672),
    (8.48,-1.161,-6.689),(9.512,-1.185,-6.707),(10.279,-1.202,-6.736),
    (11.377,-1.21,-6.779),(12.57,-1.241,-6.826),(13.94,-1.328,-6.915),
    (14.561,-1.401,-6.977),(16.01,-1.584,-7.047)])


def seam(u):
    n,s=(np.interp(u,SEAMS[:,0],v) for v in SEAMS.T[1:])
    return np.array([n+.024,n-.024,s+.024,s-.024])


def street(e):
    cuts=[None]
    for r in e['rows'][1:]:
        a,b=in_shop(np.array(r[3:7]).reshape(2,2))
        direction=1 if a[1]>b[1] else -1
        t=np.full(4,.5)
        for _ in range(4):
            f=seam(a[0]+t*(b[0]-a[0]))
            t=(f[::direction].diagonal()-a[1])/(b[1]-a[1])
        cuts.append(t.round(8).tolist())
    e.update(bank_cuts=cuts,bank_shades=SHADES,flush_end=True)
    e['source']+=' / N242 N252 paving stripes and thresholds. Margins estimated.'


def split(owner,next_edge,stations,north,south):
    bands=[profile(owner)[1:5]]
    for u in stations:bands.append([en(u,v) for v in seam(u)])
    bands.append(profile(next_edge)[1:5])
    sections=[north]+np.array(bands).transpose(1,0,2).tolist()+[south]
    parts=[a+b[::-1] for a,b in zip(sections,sections[1:])]
    owner.update(junction_parts=parts,junction_grays=SHADES[:])


def redress(r,l,rgt):
    r[3:7]=l+rgt
    r[:2]=np.round(np.mean([l,rgt],axis=0),6).tolist()


def screen(by,houses):
    owner=by['road77:screen']
    g=owner['junction']
    g[:2]=[en(8.48,-7.68),en(8.497,.066)]
    redress(owner['rows'][1],*g[:2])
    g[4]=en(15.939,-8.258)
    g[7:]=[en(10.823,-10.641),en(10.489,-9.264),en(10.146,-9.215),
           en(10.156,-8.574),en(10.166,-8.134),en(10.185,-7.732),en(9.614,-7.739)]
    owner['open_sides'][-1]=12
    lane=by['road81']
    lane['mouth']=12
    # The shutter hides the west side behind the mouth. Taper both
    # offsets back to the independently surveyed downstream points.
    west=[(9.614,-7.739),(9.599,-8.141),(9.604,-8.558),(9.581,-9.202),
          (9.591,-9.777),(9.61,-10.29),(9.627,-10.825),(9.669,-11.44),
          (9.741,-12.018),(9.803,-12.566)]
    east=[(10.16,-9.822),(10.211,-10.42),(10.284,-10.961),
          (10.382,-11.582),(10.484,-12.14),(10.548,-12.655)]
    for i,point in enumerate(west):
        r=lane['rows'][i+1]
        redress(r,g[12-i] if i<4 else en(*east[i-4]),en(*point))
        if i<4:r[2]=owner['rows'][0][2]
    lane.update(bank_cuts=[None]+[[.112,.925] for _ in lane['rows'][1:]],
                bank_shades=[.438,.458,.438],flush_end=True,source='field: N242 N234 N233 / visible shutter gap and rail toe. Hidden west edge and blend to GSI 2221 estimated.')
    for key,z,p,top in houses:
        if key=='B2546':
            p[2:4]=[en(1.781,-7.784),en(6.431,-7.827),en(9.59,-7.758),en(9.535,-9.721)]
    street(owner)
    front=en(10.501,-7.857)
    split(owner,by['road80'],SEAMS[13:18,0],g[1:3],[g[0],g[13],g[12],front,*g[8:2:-1]])
    # Separate the short raised edge from the clear stone channel.
    # The taper is read along the railing, not across the walking line.
    kerb=[*g[8:13],front]
    offsets=[.159,.159,.157,.147,.108,.108]
    owner['junction_parts'].append(kerb)
    owner['junction_grays'].append(.69)
    owner['junction_rises']=[[] for _ in range(5)]+[offsets]
    top=[p+[v] for p,v in zip(kerb,offsets)]
    owner['junction_skirt']=[[p,q]for p,q in zip(top,top[1:]+top[:1])]


def market(by,houses):
    turn=by['road79:alley']
    north=by['road76:market']
    east,back=by['road77'],by['road77:screen']
    g=turn['junction']
    # N252 h000,045,315. The board hides the west end of the grate.
    # Keep the hidden back aligned to the previous GSI centreline.
    g[2:6]=[en(-1.644,.183),en(.837,.222),en(2.496,-.128),en(2.477,-7.538)]
    redress(north['rows'][1],*g[2:4])
    redress(north['rows'][2],en(-1.599,1.579),en(.803,1.699))
    redress(north['rows'][3],en(-1.575,2.083),en(.756,2.147))
    redress(north['rows'][4],en(-1.564,2.542),en(.717,2.61))
    north.update(bank_cuts=[None]+[[.064,.94] for _ in north['rows'][1:]],
                 bank_shades=[.48,.52,.48],flush_end=True)
    north['source']+=' / N252 drain and east corner, west end behind board estimated.'
    redress(east['rows'][1],*g[4:6])
    for edge,sites in [
            (east,[(2.97,-.018,-7.632),(3.76,.097,-7.693)]),
            (back,[(8.109,.086,-7.693),(7.5,.113,-7.678),
                   (6.41,.185,-7.694),(5.73,.212,-7.716)])]:
        first,last=edge['rows'][1:]
        if edge is east:
            last[3:7]=en(4.497,.176)+en(4.478,-7.705)
        else:
            last[3:7]=east['rows'][-1][5:7]+east['rows'][-1][3:5]
        for u,n,s in sites:
            a,b=map(in_shop,(first[:2],last[:2]))
            t=(u-a[0])/(b[0]-a[0])
            v=a[1]+t*(b[1]-a[1])
            z=round(first[2]+t*(last[2]-first[2]),6)
            l,r=en(u,n),en(u,s)
            if edge is back:l,r=r,l
            edge['rows'].insert(-1,en(u,v)+[z]+l+r+[0,1])
        street(edge)
    street(turn)
    p,q=en(-1.651,-.094),en(.821,-.048)
    split(turn,east,SEAMS[3:6,0],[g[1],p,q,g[4]],[g[0],g[6],g[5]])
    # The two small triangles beside the metal strip join the side
    # thresholds. Use their real boundaries rather than a second floor.
    turn['junction_parts'] += [[p,g[2],g[3],q],[g[1],g[2],p],[q,g[3],g[4]]]
    turn['junction_grays'] += [.365,.54,.54]
    # Bike shelter, south of the drain. The fence hides the rear
    # corners. Give the two outer lips exactly the street's slope.
    z,z2=(r[2] for r in turn['rows'][1:])
    west=np.round(.296*np.array(g[0])+.704*np.array(turn['rows'][2][3:5]),6)
    east_lip=np.round(.834*np.array(g[0])+.166*np.array(g[6]),6)
    low=round(z+.704*(z2-z),6)
    turn.update(apron=[g[0]+[z],east_lip.tolist()+[z],en(-2.769,-9.891)+[z],
                       en(-6.365,-9.958)+[low],west.tolist()+[low]],
                apron_sides=[1,2,3],cut_apron=True)
    turn['source']+=' / N252 cycle shelter paving. Rear corners occluded.'
    for k,z,poly,top in houses:
        if k=='B2521':
            poly[0]=poly[-1]=en(-1.873,.278)
            poly.insert(1,en(-4.018,.494))
        if k=='B2523':
            poly[:2]=[en(2.172,-.012),en(.964,.265)]
            poly[-1]=poly[0]
        if k=='B2524':
            poly[:2]=[en(8.498,.254),en(6.352,.292),en(4.51,.26),en(2.409,.006)]
            poly[-1]=poly[0]
        if k=='B2525':
            poly[:2]=[en(12.75,.086),en(8.768,.246)]
            poly[-1]=poly[0]


def fit(by,houses):
    if 'road77:screen' not in by:return
    screen(by,houses)
    market(by,houses)
