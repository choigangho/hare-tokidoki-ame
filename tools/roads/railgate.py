"""Two opposing pavements and the recessed kerb outside the rail gate."""
import numpy as np
from park433 import local,xy,LATERAL

# Profile ordinates in the station survey frame. Columns after s are
# shop threshold, street-side toe, drain, opposite toe and paved limit.
PROFILE=np.array([
    [-66.05,-6.584,-3.75,.38,3.82,7.86],
    [-62.32,-7.274,-3.836,.43,3.83,7.406],
    [-60.22,-7.436,-3.853,.442,3.835,7.196],
    [-58.53,-7.528,-3.845,.449,3.858,7.081],
    [-56.83,-7.695,-3.874,.465,3.894,6.932],
    [-54.79,-7.658,-3.838,.448,3.879,6.777],
    [-53.57,-7.532,-3.826,.438,3.88,6.696],
    [-51.16,-7.215,-3.845,.45,3.898,6.608],
    [-49.68,-7.374,-3.896,.449,3.919,6.623],
    [-48.35,-7.429,-3.942,.43,3.946,6.622],
    [-46.76,-7.362,-3.971,.417,3.948,6.572],
    [-45.42,-7.239,-4.008,.414,3.932,6.518],
    [-44.11,-7.232,-4.054,.421,3.924,6.475],
    [-42.72,-7.314,-4.096,.431,3.898,6.412],
    [-41.23,-7.401,-4.141,.442,3.875,6.421],
    [-39.87,-7.503,-4.192,.433,3.866,6.515],
    [-38.45,-7.717,-4.247,.412,3.842,6.645]])


def fit(street,rim,houses):
    # Close outlines behind thresholds. The narrow gap by B2423 stays open.
    outlines={k:p for k,_,p,_ in houses}
    for key,first,values in [('B2427',2,[-7.82,-7.52]),('B2424',2,[-7.57,-7.83]),
                              ('B2425',2,[-7.59,-7.49,-7.57])]:
        poly=outlines[key]
        for j,t in enumerate(values,first):
            poly[j]=xy(local(poly[j])[0],t)
    poly=outlines['B2423']
    poly[2:4]=[xy(-32.05,-7.821),xy(-35.8,-7.912),xy(-38.32,-7.845),xy(-41.69,-7.59)]
    rim[3][:2]=xy(-32.807,-7.623)
    rim[4][:2]=xy(-32.34,-7.67)
    rim[5][:2]=xy(-32.092,-7.743)
    course=street['park_sections']
    rows=street['rows']
    sides=street['side_heights']
    start=16
    course.update(start=start,rows=[])
    for j in range(start,len(rows)-1):
        r=rows[j]
        s=local(r)[0]
        # Put a transverse pair either side of each short kerb return.
        shift={42:.232,43:-.119,52:.069,53:-.276}.get(j,0.)
        for k in [0,3,5]:
            a,t=local(r[k:k+2]);a+=shift
            if k==3:t=np.interp(a,PROFILE[:,0],PROFILE[:,1])
            r[k:k+2]=xy(a,t)
        a,b=local(r[3:5]),local(r[5:7])
        r[:2]=xy(a[0]+(b[0]-a[0])*(local(r)[1]-a[1])/(b[1]-a[1]),local(r)[1])
        def line(col):
            # Intersect the oblique cut with the observed bank itself.
            sp=(a[0]+b[0])*.5
            for _ in range(3):
                f=(np.interp(sp,PROFILE[:,0],PROFILE[:,col])-a[1])/(b[1]-a[1])
                sp=a[0]+f*(b[0]-a[0])
            return f,sp
        left,sl=line(2)
        right,sr=line(4)
        grass,_=line(5)
        distance=np.linalg.norm(b-a)
        drain=np.interp(sl,PROFILE[:,0],PROFILE[:,3])/distance
        # Narrow iron grate at the gate, widening into the paving
        # channel alongside the lawn towards N377.
        park_drain=np.interp(sr,[-49.,-46.,-42.,-39.,-38.],[.135,.157,.27,.334,.35])
        # Heights at the metal drain are inferred from the road plane.
        # At the gate the through path rises gradually away from the street.
        lz=np.interp(sl,[-66.1,-62.5,-58.1,-54.9,-51.1,-47.4,-44.6,-41.7,-38.3],
                         [0,.146,.158,.155,.151,.152,.158,.155,.153])
        rz=np.interp(sr,[-66.,-62.,-59.2,-56.6,-54.,-49.3,-47.2,-43.2,-40.,-37.9],
                         [0,.144,.157,.162,.148,.143,.141,.15,.154,.151])
        if j==start:lz=rz=0.
        if j==len(rows)-2:lz,rz=.153,.151
        z=r[2]
        h=round(z+lz,5)
        back=round(z+rz,5)
        lip=round(z+(.042 if 43<=j<=52 else rz),5)
        sides[j]=[h,back]
        course['rows'].append([[left-.027/distance,left,left+drain,
                                right-park_drain/distance,right,right+.032/distance,grass],
                               [h,z,z,z,z,lip,back]])
    rim[2][:2]=rows[-2][3:5]
    street['source']+=' / N341 342 348 354 355 368 371 376 388, cut-down kerb at gated rail access; east taper estimated'


def guides(by):
    street=by['road58:2']
    sides=street['side_heights']
    for side,key in enumerate(['w533075210-1:0','w465893695-0:1']):
        stops=[(local(r)[0],z[side]) for r,z in zip(street['rows'][:-1],sides)]
        for row in by[key]['rows']:
            s,t=local(row)
            if not stops[0][0]<s<stops[-1][0]:continue
            z=np.interp(s,*np.array(stops).T)
            if side:
                foot=np.interp(s,[-66.,-62.,-58.,-54.,-50.,-46.,-42.,-38.,-29.],
                                 [t,5.85,5.51,5.39,5.36,5.21,5.23,5.38,6.14])
                f=np.interp(s,[-66.,-62.,-41.,-38.1],[0.,1.,1.,0.])
                aim=t+f*(foot-t)
                for k in [0,3,5]:
                    row[k:k+2]=(row[k:k+2]+(aim-t)*LATERAL).round(7).tolist()
                low=np.interp(s,[-54.,-53.54,-49.64,-49.14],[0.,1.,1.,0.])
                z-=.048*low
            row[2]=round(z,5)
