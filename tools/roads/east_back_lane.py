"""GSI 2221 passage behind EPB_0092, missing from both centreline sources."""
import numpy as np
from shapely.geometry import LineString
from east_switchback import relocate
from arcade_end import junction
from east_hill_run import noses
from field import section as s


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'return:west' not in by:return
    ridge=by['osm_308828080.0:0']
    side=by['osm_683812575.0']
    slope=by['osm_403817509.0']
    stone=by['osm_123167321.0:3']
    src='field: GSI 2221 passage / DEM1 estimated landings and risers'
    def node(x,y,z):
        n=g.node([x,y],z)[0]
        assert n==len(nodes)
        nodes.append([x,y,z])
        return n
    def new(key,kind='계단'):
        e=dict(id='back:'+key,layer=0,kind=kind)
        g.edges.append(e)
        return e
    a=node(628.64,493.05,42.10)
    b=node(631.10,508.83,44.04)
    c=node(641.98,539.00,41.03)
    d=ridge['nodes'][0]
    relocate(g,nodes,d,[650.08,538.31,36.334])
    west=node(628.117,509.186,44.95)
    end=node(640.446,539.568,41.03)
    base=[[628.208,494.212],[629.199,493.731],[629.52,493.562],[628.097,490.885],
          [626.40,491.735],[627.713,494.33]]
    fork=[[630.882,510.073],[631.97,509.99],[631.57,507.48],[630.414,507.613],
          [630.30,507.63],[630.75,510.09]]
    upper=[[642.78,540.13],[642.45,537.60],[642.192,537.683],[641.573,537.922],
           [641.36,537.99],[642.09,540.34]]
    main=[[650.674,540.224],[652.15,539.11],[650.104,535.677],[648.872,535.542],
          [648.58,535.63],[649.48,537.998],[648.331,540.201],[650.36,540.791]]
    def arm(n,ring):
        return junction(g,nodes[n],ring,src)
    def cap(e,n,ring,i,tail):
        x,y,z=nodes[n]
        l,r=ring[i+1],ring[i]
        e['nodes'][1]=n
        e.update(rows=tail+[s(l,r,z),s([x+(l[0]-r[0])*.15,y+(l[1]-r[1])*.15],
                                       [x+(r[0]-l[0])*.15,y+(r[1]-l[1])*.15],z)],
                 shared_end=True,end_mouth=i,estimated=True,keep_sections=True)
    # Level the side door across the full flight. Preserve the existing
    # lower landing at the entrance to the next stair.
    low=new('stone')
    last=stone['rows'][-3:]
    for row in last:row[2]=nodes[stone['nodes'][1]][2]
    low.update(shared_end=True,end_mouth=stone['end_mouth'])
    tail=noses([base[2],last[0][3:5]],[base[3],last[0][5:7]],42.10,last[-1][2],
               [(1,.06),(9,.454),(17,.75),(22,.96)])
    # One continuous south edge passes below the side entrance.
    south=LineString([(618.319,496.566),(622.789,493.543),(634.563,487.648)])
    lower_bank=LineString([(629.199,493.731),(635.15,490.6)])
    paired=[]
    for i,row in enumerate(tail):
        row[8]=1
        x,y,z=row[:3]
        if x>634:continue
        cut=LineString([(x-1.56,y-3),(x+1.56,y+3)])
        l,h=[line.intersection(cut).coords[0] for line in (lower_bank,south)]
        tail[i]=s(l,h,z,row[7])
        paired.append(tail[i])
    arm(a,base)(low,2,tail+last,stone['nodes'][1])
    r=[row for row in stone['rows'] if row[0]<624]
    r+=noses([r[-1][3:5],base[5]],[r[-1][5:7],base[4]],r[-1][2],42.10,
             [(1,.08),(5,.51),(9,.918)])
    # At EPB_0097 the two banks turn at different stations. Intersect
    # the stair normals with each surveyed bank independently. Retain
    # the height profile and taper into the shared, inset landing.
    north=LineString([(620.147,498.671),(621.764,497.338),(627.713,494.330)])
    for i,row in enumerate(r):
        x,y,z=row[:3]
        if x<619.77 or not row[7]:continue
        ratio=max(.505,.826-(x-620)*.12)
        cut=LineString([(x-3*ratio,y-3),(x+3*ratio,y+3)])
        l,h=[line.intersection(cut).coords[0] for line in (north,south)]
        weight=min(1,(x-619.77)/1.35)
        ends=[[(1-weight)*old+weight*new for old,new in zip(row[j:j+2],pt)]
              for j,pt in ((3,l),(5,h))]
        r[i]=s(*ends,z,row[7])
        if weight==1:paired.append(r[i])
    g.mark_paired_margins(paired)
    cap(stone,a,base,4,r)
    lower=new('lower')
    tail=noses([base[0],[628.69,497.22]],[base[1],[629.79,497.18]],42.10,42.74,
               [(1,.21),(4,.90)])
    tail.extend([s([628.93,498.61],[630.04,498.53],42.78),
                 s([629.84,504.14],[631.02,504.40],43.35)])
    tail+=noses([tail[-1][3:5],fork[3]],[tail[-1][5:7],fork[2]],43.35,44.04,
                [(1,.26),(4,.93)])
    arm(a,base)(lower,0,tail,b)
    cap(lower,b,fork,2,lower['rows'])
    door=new('door')
    tail=noses([fork[4],[627.945,507.957]],[fork[5],[628.289,510.415]],
               44.04,44.95,[(1,.095),(3,.35),(6,.82)])
    arm(b,fork)(door,4,tail+[s([627.945,507.957],[628.289,510.415],44.95)],west)
    middle=new('garden')
    tail=[s([631.588,513.394],[632.64,512.82],44.09),
          s([632.93,517.28],[633.57,515.92],43.76)]
    tail+=noses([tail[-1][3:5],[634.223,521.031],[635.35,523.10]],
                [tail[-1][5:7],[634.848,520.179],[636.18,522.98]],43.76,42.55,
                [(1,.13),(5,.60),(8,.92)])
    tail.append(s([636.644,525.475],[636.901,524.496],42.55))
    tail+=noses([tail[-1][3:5],[640.657,531.039]],
                [tail[-1][5:7],[641.277,530.677]],42.55,41.45,
                [(1,.12),(4,.51),(7,.91)])
    tail.extend([s([640.657,531.039],[641.277,530.677],41.45),
                 s([641.19,535.02],[641.82,534.91],41.69)])
    tail+=noses([tail[-1][3:5],upper[3]],[tail[-1][5:7],upper[2]],41.69,41.03,
                [(1,.22),(4,.874)])
    arm(b,fork)(middle,0,tail,c)
    cap(middle,c,upper,2,middle['rows'])
    pocket=new('end','골목')
    arm(c,upper)(pocket,4,[s([640.088,538.398],[640.804,540.738],41.03)],end)
    top=new('top')
    # Keep both measured margins and the landing levels. The old
    # distance curve bunched the lips into 10 cm runs at either end.
    tail=noses([upper[0],[644.268,539.668],main[5]],
               [upper[1],[644.295,536.968],main[4]],41.03,36.334,
               [(1,.037),(9,.298),(18,.596),(29,.956)])
    arm(c,upper)(top,0,tail,d)
    cap(top,d,main,4,top['rows'])
    cap(slope,d,main,2,slope['rows'][:-1]+[s([648.25,533.62],[649.41,533.46],36.51)])
    r=side['rows'][:37]
    # The north and south 2221 banks turn at different points. Follow
    # the tread centres as the stair narrows, retaining every riser.
    for row in r:
        if 627.7<row[3]<644.5:
            row[:2]=s(row[3:5],row[5:7],row[2])[:2]
    r+=noses([r[-1][3:5],[649.493,547.209]],[r[-1][5:7],[647.66,545.594]],
             r[-1][2],38.68,[(1,.14),(5,.63),(8,.89)])
    # Separate the corner landing from the toe flare. On the west
    # the DEM picks up the high terrace. Continue down to the eastern
    # 2221 bend instead of ending the stairs before the banks diverge.
    r.extend([s([649.493,547.209],[647.66,545.594],38.68),
              s([649.549,546.20],[647.707,545.218],38.68)])
    flight=noses([r[-1][3:5],[649.795,541.811],main[7]],
                 [r[-1][5:7],main[6]],38.68,36.334,
                 [(1,.058),(5,.292),(9,.558),(12,.763),(15,.960)])
    g.mark_paired_margins(flight)
    r+=flight
    cap(side,d,main,6,r)
    tail=noses([main[0],[652.848,544.665],[654.549,547.138]],
               [main[1],[654.226,542.593],[656.95,545.87]],
               36.334,33.93,[(1,.09),(6,.53),(15,.952)])
    # Continue both mapped margins to the next turn. Cutting at an OSM
    # centre station reversed the outer tread and left a notch on each side.
    descent=[r for r in ridge['rows'] if r[0]>657.2]
    start=tail[-1]
    bend=noses([start[3:5],[654.549,547.138],[659.912,553.329]],
               [start[5:7],[662.144,552.125]],start[2],descent[16][2],
               [(1,.072),(8,.49),(17,1.)])[:-1]
    for i,row in enumerate(bend):
        row[2]=descent[i][2]
    target=descent[33]
    blend=noses([bend[-1][3:5],[662.602,555.566],[666.769,558.064],target[3:5]],
                [bend[-1][5:7],[670.106,557.238],target[5:7]],
                bend[-1][2],target[2],[(1,.055),(7,.395),(13,.75),(17,1.)])[:-1]
    for i,row in enumerate(blend):
        row[2]=descent[17+i][2]
    arm(d,main)(ridge,0,tail+bend+blend+descent[34:],ridge['nodes'][1])
    # At the crest the north edge turns beyond the southern shelf.
    # Preserve the DEM stations in x, including the widening stair fan.
    north_x=[666.769,673.622,679.994,682.950,691.239]
    north_y=[558.064,563.166,567.036,567.434,564.696]
    south_x=[670.106,678.058,680.511,683.100,691.887]
    south_y=[557.238,563.457,564.709,564.736,561.634]
    paired=[]
    for i,row in enumerate(ridge['rows']):
        x,y,z,lx,ly,rx,ry,step,_=row
        if x<673 or not step:continue
        left=[lx,np.interp(lx,north_x,north_y)]
        right=[rx,np.interp(rx,south_x,south_y)]
        ridge['rows'][i]=s(left,right,z,step)
        paired.append(ridge['rows'][i])
    g.mark_paired_margins(paired)
    for e in (lower,middle,pocket,door,top,low,side,stone,slope,ridge):
        e.update(steps=sum(p[7] for p in e['rows']),estimated=True,keep_sections=True)
        if e is side:e['source']=src
