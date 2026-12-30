"""Road 63 by the hotel. Frames F336/338, F352/358 and the reverse inside F353."""
import numpy as np


def fit(edges,nodes,houses):
    road=next((e for e in edges if e['id']=='road63:1'),None)
    if not road or 'bank_levels' not in road:
        return
    origin=np.array([174.23,-44.48])
    axis=np.array([41.66,15.77])
    axis/=np.linalg.norm(axis)
    normal=np.array([-axis[1],axis[0]])

    def xy(s,t):
        return (origin+s*axis+t*normal).round(7).tolist()

    def index(r):
        return (r[3:5]-origin)@axis

    def node(p):
        nodes.append(p[:3])
        return len(nodes)-1

    # Two different drains. Keep the south flags beyond the slot. On
    # the opposite frontage the cover changes into a strip of red tile.
    # station, north limit, north grate (back / street), south grate
    # (street / back), south limit, rise to the recessed threshold
    profile=np.array([
        [4.56,5.09,5.04,4.83,-3.72,-4.02,-4.69,.01],
        [6.06,5.14,5.08,4.84,-3.71,-4.07,-4.85,.025],
        [6.41,5.14,5.08,4.84,-3.71,-4.11,-4.96,.041],
        [6.79,5.15,5.08,4.83,-3.72,-4.13,-5.76,.073],
        [8.23,5.16,5.08,4.82,-3.73,-4.14,-5.79,.085],
        [9.82,5.17,5.09,4.84,-3.81,-4.19,-5.96,.069],
        [10.52,5.17,5.09,4.84,-3.84,-4.19,-5.97,.068],
        [10.98,5.17,5.08,4.84,-3.89,-4.17,-5.09,.072],
        [11.72,5.12,5.04,4.81,-3.96,-4.15,-5.04,.077],
        [12.51,4.94,4.92,4.79,-4.01,-4.16,-5.09,.089],
        [13.82,4.94,4.92,4.81,-4.08,-4.23,-5.23,.105],
        [14.56,4.94,4.92,4.82,-4.10,-4.25,-5.28,.107],
        [15.18,4.94,4.92,4.81,-4.13,-4.28,-5.28,.089],
        [16.33,5.14,5.08,4.80,-4.18,-4.34,-5.13,.044],
        [17.38,5.12,5.04,4.77,-4.19,-4.38,-4.93,.021],
        [18.48,5.15,5.07,4.74,-4.22,-4.42,-4.74,.013],
        [19.29,5.18,5.12,4.77,-4.26,-4.45,-4.65,.01],
        [21.06,5.16,5.08,4.75,-4.32,-4.50,-4.68,.007],
        [22.19,5.14,5.06,4.74,-4.93,-5.11,-5.16,.004],
        [23.52,5.12,5.03,4.71,-4.51,-4.69,-4.79,.005],
        [26.09,5.04,4.96,4.67,-4.57,-4.75,-4.83,0],
        [28.46,4.95,4.91,4.63,-4.62,-4.79,-4.87,0],
        [30.63,4.78,4.76,4.57,-4.62,-4.82,-4.91,0]])
    src=road['rows']
    end=next(i for i,r in enumerate(src) if index(r)>30.63)
    joint=next(i for i,r in enumerate(src) if index(r)>13.6)
    rows=src[:end+1]
    # Use a single edge along the chord under the opening. The two
    # joints on either side of it share the same section at each split.
    lo,hi=joint-3,joint+3
    cuts=[None]
    sides=[[rows[0][2]]*2]
    levels=[None]
    for i,r in enumerate(rows[1:],1):
        s=index(r)
        if lo<=i<=hi:
            s=12.51+(i-lo)*(15.18-12.51)/(hi-lo)
            r[:3]=[*xy(s,0),2.553]
        a,b,c,d,e,f,h=[np.interp(s,profile[:,0],p) for p in profile.T[1:]]
        if i==1 or i==end:
            a=(r[3:5]-origin)@normal
            f=(r[5:7]-origin)@normal
            b=min(a-.03,b)
            h=0
        else:
            r[3:5]=xy(s,a)
            r[5:7]=xy(s,f)
            r[8]=1
        z=r[2]
        cuts.append(np.round((a-np.array([b,c,d,e]))/(a-f),8).tolist())
        sides.append([z,round(z+h,6)])
        invert=round(z-.019*min(1,(i-1)/7,(end-i)/6),6)
        levels.append([z,z,invert,invert])
    middle=node(rows[joint])
    link=node(rows[-1])
    start=road['nodes'][0]
    road['nodes'][0]=link
    for k in ('rows','side_heights','bank_cuts','bank_levels'):
        road[k]=road[k][end:]
    del road['shared_start'],road['mouth']
    road['flush_start']=True
    source='field: F336 F338 F352 F353 F358 / two drains, recesses; grade and occluded spans estimated'
    def section(name,start,end,span,**kw):
        edges.append(dict(id=name,nodes=[start,end],kind='찻길',steps=0,layer=0,estimated=True,
            keep_sections=True,rows=rows[span],side_heights=sides[span],bank_cuts=cuts[span],
            bank_levels=levels[span],bank_shades=[.51,.36,.64,.39,.53],flush_end=True,
            source=source,**kw))
    section('road63:west',start,middle,slice(None,joint+1),shared_start=True,mouth=1)
    section('road63:drains',middle,link,slice(joint,None),flush_start=True)

    # The first lip extends past the second at both ends. The second
    # landing stops at the door. Neither handrail shadows nor lobby floor
    # seams are additional risers.
    def row(a,b,z,step=0):
        return [*np.mean([a,b],axis=0).round(7).tolist(),z,*a,*b,step,1]
    stub=row(xy(13.51,0),xy(14.18,0),2.553)
    stub[:3]=nodes[middle]
    steps=[stub,row(rows[lo][3:5],rows[hi][3:5],2.553),
           row(xy(12.57,5.357),xy(15.12,5.141),2.786,1),
           row(xy(12.70,5.975),xy(14.97,5.716),2.942,1),
           row(xy(12.76,7.157),xy(14.92,7.108),2.942)]
    edges.append(dict(id='F338:entry',nodes=[middle,node(steps[-1])],kind='계단',
        steps=2,shared_start=True,estimated=True,layer=0,keep_sections=True,rows=steps,
        source=source+' / individual upper/lower pixels, landing depth estimated'))
    # Keep the route endpoint in front of the wall. Continue the landing
    # to the threshold instead of leaving a gap behind the last sample.
    back=[xy(14.92,7.218),xy(12.76,7.267)]
    edges[-1]['apron']=[p+[2.942] for p in [steps[-1][5:7],*back,steps[-1][3:5]]]
    inn=next(h[2] for h in houses if h[0]=='B2448')
    # Trace the inside edge of the door cut-out round the actual stair
    # polygon. Do not leave a slot between a straight block and the flare.
    inn[2:4]=[r[3:5] for r in rows[hi+6:hi:-1]]+[
        *(r[5:7] for r in steps[1:]),*back,*(r[3:5] for r in steps[:0:-1]),xy(12.04,5.058)]
    bank=next(h[2] for h in houses if h[0]=='B2452')
    bank[:2]=[r[3:5] for r in rows[lo-1:1:-1]]
    bank[-1]=bank[0]
    # The southern footprint was clipped by the original map. Preserve
    # the changing wall line and the view out of the open door in 2018.
    outline=[r[5:7] for r in rows[4:joint]]+[xy(13.74,-5.223),
             xy(12.89,-7.3),xy(12.35,-9.71),xy(15.81,-9.71),xy(15.44,-6.58)]
    outline.extend(r[5:7] for r in rows[hi:hi+7])
    outline.extend([xy(17.62,-11.47),xy(6.10,-11.7),outline[0]])
    houses.append(['F353-estimate',2.55,outline,None])
