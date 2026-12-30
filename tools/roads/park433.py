"""Inside the park curve, from the covered shops to the stop 8 approach."""
import numpy as np


ORIGIN=np.array([142.34,-16.])
D=np.array([-18.77,-18.93])
D/=np.linalg.norm(D)
LATERAL=D[::-1]*[1,-1]


def local(xy):
    return (np.asarray(xy)[:2]-ORIGIN)@np.array([D,LATERAL]).T


def xy(s,t):
    return (ORIGIN+s*D+t*LATERAL).round(7).tolist()


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'N458:front' not in by:
        return
    street=by['road52:0']
    # Increasing station towards the station square. Signed lateral
    # ordinates at the wall, shop kerb, opposite kerb, and park edge.
    profile=np.array([
        [-13.58,-8.13,-4.92,3.182,5.838],[-10.62,-8.2,-4.87,3.145,5.864],[-8.65,-8.26,-5.94,3.159,5.875],[-6.12,-8.74,-5.961,3.196,5.896],
        [-3.84,-8.937,-5.93,3.149,5.862],[-2.51,-8.93,-5.916,3.225,5.88],
        [-.77,-8.95,-5.953,3.365,5.903],[.70,-8.965,-5.941,3.45,5.965],
        [2.4,-8.983,-5.916,3.561,6.024],[4.28,-9.121,-5.923,3.691,6.21],
        [5.84,-9.326,-5.906,3.837,6.383],[7.25,-9.39,-5.921,3.967,6.556],
        [9.01,-9.495,-5.955,4.142,6.703],[10.89,-9.54,-5.943,4.262,6.828],
        [12.29,-9.655,-5.939,4.354,6.91],[13.16,-9.68,-5.932,4.431,6.97],
        [14.52,-9.616,-5.943,4.577,7.45],[15.64,-9.599,-5.949,4.78,8.019],
        [17.31,-9.78,-5.923,5.301,8.951],[18.59,-9.865,-5.903,5.658,9.647],
        [19.67,-9.963,-5.923,5.91,10.019],[20.56,-10.071,-5.927,6.16,10.336],
        [21.66,-10.177,-5.942,6.449,10.714],[23.08,-10.213,-5.966,6.83,11.121],
        [24.37,-10.184,-6.004,7.171,11.529],[25.81,-10.025,-6.067,7.561,12.167],
        [26.54,-9.956,-6.089,7.864,12.46],[27.78,-9.997,-6.083,8.274,12.69],
        [28.74,-10.15,-6.101,8.516,12.85],[29.62,-10.093,-6.127,8.49,13.05],
        [30.4,-9.904,-6.188,8.387,13.25],[31.05,-9.881,-6.255,8.374,13.25],
        [32.25,-9.784,-6.414,8.36,13.25],[33.69,-9.35,-6.578,8.31,13.25]])

    def cross(s,col):
        return float(np.interp(s,profile[:,0],profile[:,col]))

    def lift(s,bank):
        if bank=='shop':
            return float(np.interp(s,[-8.65,-4.1,-.8,2.5,8.9,12.3,14.2,17.9,21.2,24.6,27.8,29.6,31,33.5],
                                   [0,.172,.181,.168,.149,.169,.176,.157,.181,.157,.187,.194,.18,.166]))
        return float(np.interp(s,[-8.65,-5.7,.1,4.4,7.1,12.6,15.1,18.6,20.6,23.1,27.1,30.2],
                               [0,.161,.173,.152,.155,.178,.168,.177,.171,.183,.179,.176]))
    # The GSI area includes both walks. Split each transverse strip, saving
    # the existing bus-side cuts at the west end, without a second floor.
    sections=[]
    for i in range(1,108):
        row=street['rows'][i]
        z=row[2]
        a,b=np.asarray(row[3:7]).reshape(2,2)
        sa,ta=local(a)
        sb,tb=local(b)
        # Keep the gutter fan at N460 and the station plaza triangle.
        if 12<i<107:
            if i<90:
                row[3:5]=xy(sa,cross(sa,1))
            else:
                ratio=(cross(sa,1)-ta)/(tb-ta)
                # Extend the oblique cuts along their own axes.
                row[3:5]=(a+ratio*(b-a)).tolist()
                street['bank_cuts'][i]=[(t-ratio)/(1-ratio) for t in street['bank_cuts'][i]]
        a,b=np.asarray(row[3:7]).reshape(2,2)
        length=np.linalg.norm(b-a)
        u,v=local(a),local(b)

        def fraction(col):
            lo,hi=0.,1.
            for _ in range(35):
                f=(lo+hi)*.5
                s,t=u+f*(v-u)
                if t<cross(s,col):lo=f
                else:hi=f
            return (lo+hi)*.5

        left=fraction(2)
        s=u[0]+left*(v[0]-u[0])
        rise=lift(s,'shop')
        left_z=round(z+rise,5)
        drain=np.interp(s,[-8.65,-3.,2.,10.,13.,18.,21.,23.,28.,32.,33.6],
                       [.32,.352,.383,.367,.381,.376,.408,.416,.397,.365,.372])
        if i<=12:
            left=street['bank_cuts'][i][0]
            left_z=round(z+np.interp(i,[1,6,9,12],[0,0,.076,.159]),5)
        elif i<=19:
            left_z=round(z+np.interp(i,[12,19],[.159,.174]),5)
        cuts=[left-.027/length,left,left+drain/length]
        levels=[left_z,z,z]
        if i>=90:
            if i<=93:
                # The kerb begins to turn before the first bus pillar.
                target=fraction(3)
                old=street['bank_cuts'][i]
                shift=(target-old[1])*[1.,.92,.74,.34][i-90]
                street['bank_cuts'][i]=[f+shift for f in old]
            right=street['bank_cuts'][i][1]
            right_z=max(street['side_heights'][i][1],round(z+lift(sb,'park'),5)) if i<97 else street['side_heights'][i][1]
            street['bank_levels'][i][2]=right_z
            cuts.extend(street['bank_cuts'][i])
        else:
            right=fraction(3)
            height=lift(sb,'park')
            if i<=12:
                height=np.interp(i,[1,3,6,12],[.148,.154,.158,.16])
            elif i<20:
                # The raised footway continues past the stairs on the lawn.
                height=max(.157,height)
            right_z=round(z+height,5)
            drain=np.interp(sb,[-8.7,1.,10.,16.,20.,24.,26.5],[.339,.357,.386,.408,.414,.363,.321])
            cuts.extend([right-drain/length,right,right+.032/length])
        levels.extend([z,z,right_z])
        # Trim of the lawn is a surface boundary, not a second street.
        trim=min(.994,max(right+.12/length,fraction(4)))
        cuts.append(trim)
        levels.append(right_z)
        assert np.min(np.diff([0,*cuts,1]))>0
        sections.append([list(map(float,cuts)),levels])
        street['side_heights'][i]=[left_z,right_z]
    street['park_sections']=dict(start=1,rows=sections,shades=[.67,.35,.44,.50,.44,.35,.67,.59])
    street['paving'][0][2]=street['side_heights'][85][1]
    street['paving'][2][2]=street['side_heights'][86][1]
    street['paving'][1][2]=street['paving'][0][2]
    street['source']+=' / N411 N426 N433 N437 park verges, limited at buses and canopy'
    # Preserve the northeast junction, move the two walks off the front
    # edge of the kerb and the back rail of the shelter.
    for name,side in [('w533075207-0','shop'),('w465893695-0:1','park'),('w558519991-0','park')]:
        path=by[name]
        for j,row in enumerate(path['rows']):
            s,t=local(row)
            if s<=-10.6 or side=='park' and s<=-8.65 or side=='shop' and j<7 or side=='park' and s>=30:continue
            blend=min(1.,(s+8.65)/4.5)
            if side=='shop':
                goal=cross(s,2)-1.44
                blend=min(1.,(j-6)/7,(s+10.6)/4.4)
            else:
                goal=cross(s,3)+1.58
                blend*=min(1.,(30-s)/7.)
            shift=(goal-t)*blend
            for col in (0,3,5):
                row[col:col+2]=(row[col:col+2]+shift*LATERAL).round(7).tolist()
            row[2]=round(2.91-.0008*s+lift(s,side),5)
        # Round the guide path inside the walks. The actual banks above
        # stay on the observed sections. Weight by station spacing so
        # sparse cuts in front of the shelter do not pull the path east.
        limits={'w533075207-0':(1,109),'w465893695-0:1':(131,210),'w558519991-0':(1,23)}
        lo,hi=limits[name]
        s,t=np.array([local(row) for row in path['rows']]).T
        ds=np.abs(np.gradient(s))
        for j in range(lo,hi):
            radius=min(1.52,abs(s[j]-s[0])*.35,abs(s[-1]-s[j])*.35)
            weights=ds*np.exp(-.5*((s-s[j])/radius)**2)
            shift=np.average(t-t[j],weights=weights)*min(1.,(j-lo)/5,(hi-j)/5)
            for col in (0,3,5):
                row=path['rows'][j]
                row[col:col+2]=(row[col:col+2]+shift*LATERAL).round(7).tolist()
        # The northeast turn shares the sloped kerb, including the
        # short dropped end by the T. Keep each walk on its own side.
        index=0 if side=='shop' else 1
        ss=[local(row)[0] for row in street['rows'][1:42]]
        zz=[z[index] for z in street['side_heights'][1:42]]
        for row in path['rows']:
            s=local(row)[0]
            if ss[0]<s<ss[-1]:
                row[2]=round(np.interp(s,ss,zz),5)
        path['source']+=' / park kerbs, shared walk height'
    nodes[by['w558519991-0']['nodes'][0]]=by['w558519991-0']['rows'][0][:3]
    # Only the silhouettes behind the pavement. Keep gaps between houses.
    h={r[0]:r[2] for r in houses}
    h['B2419'][27:29]=[xy(s,cross(s,1)-.15) for s in [5.62,4.28,2.4,-2.51,-6.12,-8.65,-9.61]]
    h['B2413'][1:3]=[xy(s,cross(s,1)-.135) for s in [19.48,18.59,17.31,15.64,12.29,9.01,6.05]]
    h['B2414'][17:19]=[xy(s,cross(s,1)-.146) for s in [27.36,26.54,25.81,24.37,23.08,21.66,19.54]]
    return [xy(s,cross(s,1)-.128) for s in [28.43,28.74,29.62,30.4,31.05,32.25,33.09]]
