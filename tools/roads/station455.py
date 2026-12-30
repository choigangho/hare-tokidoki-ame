"""Station approach west of F345, shutter plinth and recessed stair at N455."""
import numpy as np


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'F345:tile' not in by:
        return
    arm=by['w123167252-1']
    origin=np.array([174.23,-44.48])
    along=np.array([41.66,15.77])
    along/=np.linalg.norm(along)
    north=along[::-1]*[-1,1]

    def xy(s,t):
        return (origin+s*along+t*north).round(7).tolist()

    def node(p):
        nodes.append(p[:3])
        return len(nodes)-1

    def row(a,b,z,step=0):
        return [*np.mean([a,b],axis=0).round(7).tolist(),z,*a,*b,step,1]

    # Outermost walkable bands include the garage cut-in. The carriageway
    # rolls gently around the pole and opens again west of the shop step.
    # station, south edge, asphalt S/N, north edge, centre Z, N edge Z
    survey=[
        (-8.07,-3.958,-3.75,5.113,5.47,2.673,2.71),
        (-8.46,-3.971,-3.529,5.141,5.72,2.675,2.723),
        (-9.30,-3.939,-3.428,5.172,5.93,2.68,2.745),
        (-10.03,-3.903,-3.404,5.207,5.956,2.683,2.76),
        (-10.52,-3.90,-3.398,5.218,6.008,2.684,2.773),
        (-10.62,-3.894,-3.385,5.225,6.92,2.685,2.812),
        (-11.62,-3.875,-3.407,5.236,6.932,2.689,2.817),
        (-12.35,-3.864,-3.478,5.212,6.942,2.693,2.82),
        (-13.72,-3.896,-3.488,5.188,6.961,2.698,2.824),
        (-14.84,-3.933,-3.492,5.204,6.982,2.704,2.828),
        (-15.86,-3.922,-3.535,5.224,7.001,2.709,2.832),
        (-16.50,-3.88,-3.534,5.247,7.014,2.712,2.836),
        (-16.61,-3.869,-3.522,5.253,6.438,2.712,2.793),
        (-17.71,-3.776,-3.462,5.291,6.42,2.718,2.784),
        (-18.92,-3.71,-3.361,5.326,6.481,2.723,2.778),
        (-20.64,-3.604,-3.264,5.377,6.579,2.732,2.773),
        (-21.18,-3.538,-3.153,5.435,6.488,2.735,2.802),
        (-21.92,-3.488,-3.043,5.587,6.098,2.739,2.86),
        (-22.196,-3.485,-3.016,5.645,5.682,2.74,2.754),
        (-23.01,-3.474,-2.996,5.678,5.711,2.744,2.754),
        (-23.824,-3.461,-2.98,5.711,5.74,2.748,2.754),
        (-23.951,-3.456,-2.976,5.722,5.776,2.75,2.777),
        (-24.596,-3.443,-2.971,5.718,5.788,2.753,2.777),
        (-25.241,-3.434,-2.969,5.71,5.8,2.756,2.777),
        (-25.72,-3.431,-2.977,5.648,5.923,2.76,2.816),
        (-25.85,-3.425,-2.991,5.631,5.661,2.762,2.769),
        (-28.84,-3.418,-3.011,5.665,5.7,2.769,2.769),
        (-31.83,-3.33,-2.97,5.697,5.739,2.771,2.769),
        (-32.12,-3.306,-2.952,5.791,6.118,2.768,2.797),
        (-33.21,-3.235,-2.918,5.882,6.184,2.761,2.792),
        (-34.34,-3.14,-2.891,5.928,6.202,2.753,2.787),
        (-35.69,-3.063,-2.781,5.963,6.223,2.737,2.778),
        (-36.5,-3.071,-2.748,5.952,6.238,2.727,2.765)]
    rows=arm['rows'][:2]
    sides=arm['side_heights'][:2]
    cuts=[[.016,.998],[.012,.998]]
    levels=[s[:] for s in sides]
    for s,l,a,b,r,z,h in survey:
        v=row(xy(s,l),xy(s,r),z)
        v[:2]=xy(s,round(1.19+.012*(-s-22)-.34*max(0,(s+15)/7),5))
        rows.append(v)
        sides.append([round(z+.009,4),h])
        cuts.append([round((q-l)/(r-l),8) for q in (a,b)])
        levels.append([round(z-.014,4),round(z-.008,4)])
    last=arm['rows'][-1]
    last[3:7]=xy(-37.16,-3.087)+xy(-36.942,6.231)
    rows.append(last)
    cuts.append([.04,.966])
    sides.append([last[2]]*2)
    levels.append(sides[-1])
    slab=by['station:crosswalk']['paving']
    slab[10]=xy(-40.824,6.138)+[2.76]
    slab[11:13]=[last[j:j+2]+[last[2]] for j in (5,3)]
    source='field: N447 N455 N458 N454 N462 / station lane, shutter & stair; scale, grade and hidden portions estimated'
    def index(s):
        return next(i+2 for i,r in enumerate(survey) if r[0]==s)
    i,j=index(-23.01),index(-28.84)
    k0=index(-24.596)
    for idx in (i,j,k0):
        # Keep each shared mouth on one exact chord even after rounding.
        for end_idx in (idx-1,idx+1):
            endpoint=np.array(rows[end_idx][5:7])
            rows[end_idx][5:7]=(np.round(endpoint*4096)/4096).tolist()
        rows[idx][5:7]=np.mean([rows[idx-1][5:7],rows[idx+1][5:7]],axis=0).tolist()
    seat=node(rows[i])
    hall=node(rows[k0])
    door=node(rows[j])
    start,end=arm['nodes']
    for k,a,b,lo,hi in ((arm['id'],start,seat,0,i+1),('N455:front',seat,hall,i,k0+1),
                        ('N455:slot',hall,door,k0,j+1),
                        ('N458:front',door,end,j,len(rows))):
        e=arm if not lo else dict(id=k,kind=arm['kind'],layer=0,steps=0)
        e.update(source=source,estimated=True,nodes=[a,b],keep_sections=True,flush_start=True,
                 flush_end=True,rows=rows[lo:hi],bank_cuts=cuts[lo:hi],side_heights=sides[lo:hi],
                 bank_levels=levels[lo:hi],bank_shades=[.51,.64,.48])
        if lo:
            edges.append(e)

    # Reach the pale drain plates before the first riser. Left ends
    # disappear into the parapet, so the hidden extension is conditional.
    def mouth(idx,z):
        v=rows[idx]
        lead=row(np.add(v[:2],-.36*along).tolist(),np.add(v[:2],.36*along).tolist(),v[2])
        return [lead,row(rows[idx+1][5:7],rows[idx-1][5:7],z)]

    steps=mouth(i,2.754)
    steps.append(row(xy(-23.84,6.075),xy(-22.205,6.049),2.876))
    # Left extent, right bearing line, offset inwards, elevation. Read
    # the visible segments independently; see photo_steps.csv for gaps.
    profile=[
        (-23.84,-22.23,6.137,3.106),(-23.61,-22.228,6.384,3.298),
        (-23.605,-22.228,6.645,3.490),(-23.6,-22.227,6.873,3.681),
        (-23.593,-22.226,7.104,3.895),(-23.591,-22.226,7.351,4.101),
        (-23.589,-22.228,7.61,4.306),(-23.588,-22.228,7.853,4.512),
        (-23.584,-22.229,8.105,4.712),(-23.58,-22.23,8.356,4.900),
        (-23.578,-22.232,8.607,5.102),(-23.576,-22.233,8.858,5.298),
        (-23.574,-22.233,9.094,5.529),(-23.572,-22.232,9.328,5.735),
        (-23.57,-22.231,9.559,5.929),(-23.568,-22.23,9.793,6.129),
        (-23.566,-22.231,10.034,6.333),(-23.564,-22.232,10.272,6.543),
        (-23.562,-22.232,10.506,6.757)]
    steps.extend(row(xy(l,t),xy(r,t),z,1) for l,r,t,z in profile)
    steps.append(row(xy(-23.55,11.43),xy(-22.24,11.41),6.757))
    sill=mouth(j,2.769)
    sill.extend([row(xy(-31.846,5.798),xy(-25.85,5.719),2.920,1),
                 row(xy(-31.86,6.273),xy(-25.851,6.118),3.113,1),
                 row(xy(-31.83,6.615),xy(-25.858,6.51),3.113)])
    for branch,k,p in ((steps,'N455:stairs',seat),(sill,'N458:tiles',door)):
        edges.append(dict(id=k,nodes=[p,node(branch[-1])],source=source,kind='계단',layer=0,
            shared_start=True,steps=sum(r[7] for r in branch),estimated=True,keep_sections=True,rows=branch))

    # The gap beside the steps reaches a dark doorway, not a through road.
    slot=mouth(k0,2.777)
    slot.extend([row(xy(-25.225,6.24),xy(-23.943,6.22),2.864),
                 row(xy(-25.164,7.46),xy(-23.899,7.45),2.883),
                 row(xy(-25.135,8.64),xy(-23.874,8.63),2.891),
                 row(xy(-25.069,10.86),xy(-23.852,10.87),2.895)])
    edges.append(dict(id='N455:hall',kind='골목',layer=0,shared_start=True,
        nodes=[hall,node(slot[-1])],rows=slot,keep_sections=True,steps=0,estimated=True,
        source=source+' / partly occluded hall, distance to rear doorway estimated'))
    # Apron starts on the pavement, not on the asphalt seam. Share the
    # whole broken edge so the parking cut-in joins at all heights.
    arm['apron']=[xy(-20.612,-6.446)+[2.779],xy(-15.948,-6.538)+[2.758]]
    arm['apron']+=[rows[v][3:5]+[sides[v][0]] for v in range(index(-15.86),index(-20.64)+1)]
    arm['apron_sides']=[0,1,len(arm['apron'])-1]

    # Grey masses only. Cut back both street faces at the observed
    # openings. The dark space beyond the top lip has unknown depth.
    north_wall=next(h[2] for h in houses if h[0]=='B2419')
    north_wall[-4:-3]=[r[5:7] for r in rows[2:index(-21.18)+1]]+[xy(-21.65,6.43)]
    front=next(h[2] for h in houses if h[0]=='B2414')
    side=[xy(-21.87,6.64),xy(-21.98,6.27),xy(-22.085,6.234),
          xy(-22.163,11.52),xy(-23.647,11.51),xy(-23.761,6.33),xy(-23.877,6.33),
          xy(-23.786,10.946),xy(-25.197,10.954),xy(-25.357,6.232),xy(-25.705,6.242),xy(-25.703,6.61),
          xy(-31.921,6.691),xy(-31.994,6.226),xy(-34.34,6.251),xy(-39.9,6.357)]
    front[1]=xy(-40.777,6.389)
    front[:1]=side
    front[-1]=side[0]
    # Southern outlines were clipped away by the original crop. Keep
    # the open parking bay separate from the adjacent glass storefront.
    shop=[r[3:5] for r in rows[2:index(-15.86)+1]]
    bay=[q[:2] for q in arm['apron'][:2]]
    houses.append(['N447-bay-estimate',2.685,bay+[xy(-16.01,-8.185),xy(-20.551,-8.18),bay[0]],None])
    glass=[r[3:5] for r in rows[index(-20.64):-1]]
    houses.extend([['N447-estimate',2.65,shop+[xy(-15.95,-8.24),xy(-8.05,-8.09),shop[0]],None],
                   ['N455-estimate',2.71,glass+[xy(-36.52,-7.78),xy(-20.74,-7.72),glass[0]],None]])
