"""Pavement between the shops and the two lawn stairs, N377 to N399."""
import numpy as np
import shapely as sh
from park433 import local,xy


def seam(edge,i):
    course=edge['park_sections']
    cuts,levels=course['rows'][i-course['start']]
    row=edge['rows'][i]
    a,b=np.array(row[3:7]).reshape(2,2)
    return [[*(a+f*(b-a)),h] for f,h in zip(cuts,levels,strict=True)]


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'N458:front' not in by:return
    slab,east,west=[by[k] for k in ('road50','road58:2','road52:0')]
    rim=slab['paving']
    # Both walks on the eastern approach continue over the GSI seam.
    # Ease in behind the last opposed pair of station views.
    start=65
    rows=east['rows']
    east['side_heights']=[[r[2]]*2 for r in rows]
    course=dict(start=start,rows=[],shades=west['park_sections']['shades'])
    east['park_sections']=course
    for j in range(start,len(rows)-1):
        r=rows[j]
        a,b=map(local,[r[3:5],r[5:7]])
        length=np.linalg.norm(b-a)
        f=min(1.,(j-start)/8)
        h=round(r[2]+.153*f,5)
        z=round(r[2]+.151*f,5)
        east['side_heights'][j]=[h,z]
        t=(a[0]+b[0])*.5
        shop=-4.247-.046*(t+38.1)
        park=3.842-.027*(t+38.1)
        trim=6.645-.021*(t+38.1)
        l,u,v=[(x-a[1])/(b[1]-a[1]) for x in [shop,park,trim]]
        course['rows'].append([[l-.027/length,l,l+.412/length,
                                u-.35/length,u,u+.032/length,v],
                               [h,r[2],r[2],r[2],r[2],z,z]])
    first=seam(east,len(rows)-2)
    last=seam(west,1)
    rim[0][2]=last[6][2]
    rim[1][2]=first[6][2]
    rim[2][2]=first[0][2]
    for j,z in zip([3,4,5,6,9,10,11],[3.083,3.08,3.06,3.033,3.024,3.052,3.068]):
        rim[j][2]=z
    # The shop fronts splay on either side of the narrow opening.
    rim[11][:2]=xy(-29.33,-8.284)
    rear=[xy(-26.81,-8.366)+[3.082],xy(-23.46,-8.209)+[3.05]]
    wall=next(h[2] for h in houses if h[0]=='B2417')
    wall[2:4]=[xy(-21.54,-8.174),xy(-23.45,-8.343),xy(-26.83,-8.468),xy(-29.25,-8.382)]
    right,left=slab['kerbs']
    # The west side of the junction was ambiguous from inside the lane.
    # N389 and N400 show a shallower, earlier turn, continuing parallel
    # to the arcade after the recessed crossing.
    west_toe=[-5.865,-5.648,-5.531,-5.492,-5.498,-5.525,
              -5.563,-5.618,-5.684,-5.744,-5.813,-5.879]
    for i,t in enumerate(west_toe,1):
        r=west['rows'][i]
        cuts,levels=west['park_sections']['rows'][i-1]
        a,b=map(local,[r[3:5],r[5:7]])
        drain=np.interp(i,[1,3,6,9,12],[.587,.594,.515,.37,.321])
        cuts[:3]=[(k-a[1])/(b[1]-a[1]) for k in (t-.027,t,t+drain)]
        west['bank_cuts'][i][0]=cuts[2]
    last=seam(west,1)
    # Use the identical vertices on both colliders even after conversion
    # to single precision. Re-interpolating a long seam can leave a slit.
    east['park_sections']['end_points']=first
    west['park_sections']['start_points']=last
    left[4:]=[xy(s,t)+[2.93] for s,t in [
        (-14.534,-6.88),(-14.416,-6.415),(-14.223,-5.971),(-13.956,-5.58)]]+[last[2]]
    sweep=[xy(s,t)+[z] for s,t,z in [(-14.214,-7.72,2.849),(-14.17,-7.269,2.914),
             (-14.109,-6.794,2.929),(-13.999,-6.413,2.931),(-13.828,-6.114,2.934)]]
    from park433 import LATERAL
    for r in by['w533075207-0']['rows'][99:117]:
        s,t=local(r)
        goal=np.interp(s,[-15.43,-14.48,-13.59,-12.52,-11.37,-9.74,-8.25,-7.8],
                         [-6.1,-6.221,-6.477,-6.668,-6.717,-6.78,-6.887,-6.904])
        for j in (0,3,5):
            r[j:j+2]=(r[j:j+2]+(goal-t)*LATERAL).round(7).tolist()
    # Continue the gutter to the dropped kerb. Keep the measured mouth
    # of the side road and blend the two independently fitted curves.
    right[2][:2]=xy(-21.288,-6.689)
    right[3:]=[xy(s,t)+[2.93] for s,t in [
        (-21.613,-6.009),(-21.845,-5.424),(-22.096,-5.005),
        (-22.433,-4.776),(-22.862,-4.629),(-23.281,-4.531)]]
    drop=[xy(s,t)+[z] for s,t,z in [
        (-23.287,-5.044,2.94),(-22.98,-5.218,2.941),(-22.69,-5.504,2.944),
        (-22.375,-5.936,2.943),(-21.878,-6.81,2.922),(-21.527,-7.525,2.838)]]
    # Park toe, grass edge, rise (m) and drainage width. Do not
    # extrapolate a single overall width through the long diagonal.
    park=[first[3:]]
    for s,t,g,h,d in [
         (-36.61,3.811,6.622,.146,.347),(-35.39,3.776,6.56,.15,.335),
         (-34.08,3.741,6.507,.148,.332),(-32.66,3.702,6.461,.145,.337),
         (-31.18,3.673,6.417,.147,.352),(-29.86,3.638,6.382,.152,.353),
         (-28.48,3.591,6.339,.151,.349),(-27.12,3.548,6.29,.148,.348),
         (-26.12,3.517,6.244,.155,.339),(-24.35,3.477,6.207,.158,.342),
         (-22.91,3.448,6.147,.141,.336),(-21.64,3.395,6.09,.139,.338),
         (-20.13,3.355,6.017,.144,.343),(-18.78,3.31,5.946,.141,.342),
         (-17.55,3.267,5.904,.136,.34),(-16.01,3.227,5.859,.133,.339),
         (-14.83,3.205,5.836,.139,.334)]:
        park.append([xy(s,v)+[round(2.93+delta,5)] for v,delta in
                     [(t-d,0),(t,0),(t+.032,h),(g,h)]])
    park.append(last[3:])
    shop=[first[:3]]
    for s,t,h,d in [
        (-36.7,-4.307,.16,.412),(-35.49,-4.341,.161,.41),
        (-34.14,-4.39,.164,.409),(-32.81,-4.451,.162,.422),
        (-31.5,-4.512,.157,.423),(-29.99,-4.626,.162,.42),
        (-28.46,-4.71,.164,.421),(-27.34,-4.77,.17,.435),
        (-26.1,-4.812,.166,.43),(-25.03,-4.853,.162,.443),
        (-24.55,-4.873,.159,.431),(-24.28,-4.897,.141,.439),
        (-24.074,-4.91,.085,.433),(-23.824,-4.928,.02,.434)]:
        shop.append([xy(s,t-.027)+[round(2.93+h,5)],xy(s,t)+[2.93],xy(s,t+d)+[2.93]])
    shop.append([xy(-23.516,-5.048)+[2.93],xy(-23.502,-5.023)+[2.93],right[-1]])
    slab['frontage']=dict(shop=shop,park=park,drop=drop,sweep=sweep)
    panels=[]
    def tile(path,value):
        p=sh.Polygon(path)
        assert p.is_valid,sh.is_valid_reason(p)
        for tri in sh.constrained_delaunay_triangles(p).geoms:
            panels.append([value,[list(q) for q in list(tri.exterior.coords)[:3]]])
    def ribbon(cuts,shades):
        for a,b in zip(cuts,cuts[1:]):
            for i,shade in enumerate(shades):
                tile([a[i],a[i+1],b[i+1],b[i]],shade)
    ribbon(shop,[.35,.44])
    ribbon(park,[.44,.35,.67])
    tile([rim[0],rim[1]]+[r[3] for r in park],.59)
    tile(rim[2:12]+rear+[rim[12]]+drop[::-1]+shop[-1][1::-1]+[r[0] for r in shop[-2::-1]],.67)
    tile(rim[12:16]+right+[shop[-1][1]]+drop,.44)
    tile(rim[16:20]+left[3::-1],.50)
    tile(rim[19:]+[last[0]]+sweep[::-1],.67)
    tile([rim[19]]+sweep+last[:3]+left[-2:2:-1],.44)
    tile(right[2::-1]+left[:4],.50)
    tile([r[2] for r in shop]+right[-2:1:-1]+left[3:]+[r[0] for r in park[::-1]],.50)
    rim[12:12]=rear
    slab['paving_sides']=[i for i in range(len(rim)) if i not in (1,7,17,22)]
    slab['paving_panels']=panels
    slab['source']+=' / N377 N379 N382 N384 N391: paired kerb toes; camera transition estimated'
    # Match the route guides to the walking surfaces, including the
    # shared junction into the narrow covered alley.
    for key,side in [('w533075210-1:0',0),('w465893695-0:1',1)]:
        line=by[key]['rows']
        stops=[(local(r)[0],z[side]) for r,z in zip(rows[:-1],east['side_heights'])]
        stops+=[(local(r[2*side])[0],r[2*side][2]) for r in (shop if not side else park[1:])]
        if side:
            stops+=[(local(r)[0],z[1]) for r,z in zip(west['rows'][2:25],west['side_heights'][2:25])]
        for r in line:
            s=local(r)[0]
            if stops[0][0]<s<stops[-1][0]:
                r[2]=round(np.interp(s,*np.array(stops).T),5)
    turn=by['w533075210-1:0']['rows'][0]
    for key,j in [('road51:0',-1),('road51:2',0),('w533075210-0',-1)]:
        by[key]['rows'][j][2]=turn[2]
    nodes[by['road51:0']['nodes'][1]]=turn[:3]
