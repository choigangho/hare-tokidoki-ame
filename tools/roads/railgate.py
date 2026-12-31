"""Two opposing pavements and the recessed kerb outside the rail gate."""
import numpy as np
from park433 import local,xy,LATERAL

# Profile ordinates in the station survey frame. Columns after s are
# shop threshold, street-side toe, drain, opposite toe and paved limit.
PROFILE=np.array([
    [-70.52,-7.765,-3.82,.434,6.71,9.495],
    [-69.39,-7.673,-3.801,.432,6.53,9.432],
    [-68.13,-7.864,-3.792,.44,5.811,9.32],
    [-66.05,-8.01,-3.79,.445,5.226,9.12],
    [-64.58,-8.33,-3.852,.456,5.204,8.996],
    [-62.32,-8.417,-3.887,.472,5.161,8.861],
    [-60.23,-8.53,-4.026,.546,5.13,8.660],
    [-58.75,-8.686,-4.102,.61,5.063,8.546],
    [-57.19,-8.485,-4.128,.626,5.021,8.457],
    [-55.8,-8.309,-4.122,.596,5.023,8.41],
    [-53.9,-8.19,-4.161,.55,4.952,8.331],
    [-52.15,-8.306,-4.182,.525,4.974,8.203],
    [-50.1,-8.413,-4.147,.438,5.022,8.095],
    [-48.37,-8.150,-4.232,.446,5.04,7.979],
    [-46.64,-8.028,-4.319,.459,4.836,7.819],
    [-44.9,-8.164,-4.383,.468,4.724,7.712],
    [-43.43,-8.257,-4.419,.441,4.706,7.593],
    [-42.21,-8.37,-4.43,.43,4.695,7.531],
    [-40.21,-8.39,-4.519,.402,4.552,7.425],
    [-38.45,-8.474,-4.687,.45,4.341,7.174],
    [-37.73,-8.474,-4.698,.48,4.239,7.066]])


def fit(street,rim,houses):
    # Close outlines behind thresholds. The narrow gap by B2423 stays open.
    outlines={k:p for k,_,p,_ in houses}
    for key,first,values in [('B2427',2,[-8.66,-8.79]),('B2424',2,[-8.34,-8.72]),
                              ('B2425',2,[-8.56,-8.37,-8.34])]:
        poly=outlines[key]
        for j,t in enumerate(values,first):
            poly[j]=xy(local(poly[j])[0],t)
    poly=outlines['B2423']
    poly[2:4]=[xy(-32.05,-7.821),xy(-35.8,-8.618),xy(-38.32,-8.621),xy(-41.69,-8.56)]
    rim[3][:2]=xy(-32.807,-7.623)
    rim[4][:2]=xy(-32.34,-7.67)
    rim[5][:2]=xy(-32.092,-7.743)
    course=street['park_sections']
    rows=street['rows']
    sides=street['side_heights']
    start=7
    course.update(start=start,rows=[])
    for j in range(start,len(rows)-1):
        r=rows[j]
        s=local(r)[0]
        # Put a transverse pair either side of each short kerb return.
        shift={34:.294,35:-.034,46:.303,47:-.024}.get(j,0.)
        for k in [0,3,5]:
            a,t=local(r[k:k+2]);a+=shift
            if k==3:t=np.interp(a,PROFILE[:,0],PROFILE[:,1])
            if k==5:
                t=max(t,np.interp(a,PROFILE[:,0],PROFILE[:,5])+.123)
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
        park_drain=np.interp(sr,[-52.,-48.,-43.,-40.,-38.],[.135,.157,.27,.334,.35])
        # Heights at the metal drain are inferred from the road plane.
        # At the gate the through path rises gradually away from the street.
        lz=np.interp(sl,[-70.3,-68.5,-62.5,-59.1,-54.9,-51.1,-47.4,-41.7,-38.3],
                         [0,.174,.188,.194,.192,.194,.193,.18,.154])
        rz=np.interp(sr,[-70.,-68.2,-63.1,-59.7,-57.,-52.,-48.3,-44.6,-41.,-37.9],
                         [0,.144,.157,.162,.148,.146,.154,.155,.154,.151])
        if j==start:lz=rz=0.
        if j==len(rows)-2:lz,rz=.153,.151
        z=r[2]
        h=round(z+lz,5)
        back=round(z+rz,5)
        lip=round(z+(.042 if 35<=j<=46 else rz),5)
        sides[j]=[h,back]
        course['rows'].append([[left-.027/distance,left,left+drain,
                                right-park_drain/distance,right,right+.032/distance,grass],
                               [h,z,z,z,z,lip,back]])
    rim[2][:2]=rows[-2][3:5]
    street['source']+=' / N341 342 348 354 355 368 371 376 388, cut-down kerb at gated rail access; recalibrated at N339, east taper estimated'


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
                                 [t,6.79,6.56,6.48,6.49,6.32,6.04,5.68,6.14])
                f=np.interp(s,[-67.,-64.,-41.,-38.1],[0.,1.,1.,0.])
                aim=t+f*(foot-t)
                for k in [0,3,5]:
                    row[k:k+2]=(row[k:k+2]+(aim-t)*LATERAL).round(7).tolist()
                low=np.interp(s,[-57.41,-57.07,-51.84,-51.57],[0.,1.,1.,0.])
                z-=.048*low
            row[2]=round(z,5)
