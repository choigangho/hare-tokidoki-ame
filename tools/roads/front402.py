"""N402 and N416 face both sides of the short street below the tracks."""
import numpy as np


def fit(edges,nodes,houses):
    by={e['id']:e for e in edges}
    if 'road53:2' not in by or 'road50' not in by:return
    side=by['road53:2']
    main=by['road50']
    west=by['road52:0']
    origin=np.array([167.79,-18.03])
    unit=np.array([10.88,4.30])
    unit/=np.linalg.norm(unit)
    axes=np.array([unit,[-unit[1],unit[0]]])
    def xy(u,v):
        return np.round(origin+np.array([u,v])@axes,7).tolist()
    def row(l,r,z,step=0):
        return [*((np.array(l)+r)*.5).round(8).tolist(),z,*l,*r,step,1]
    def strip(u,v,s,t,z,step=0):
        return row(xy(u,v),xy(s,t),z,step)
    def stub(n,u,v):
        x,y,z=nodes[n]
        dx,dy=np.array([u,v])@axes
        r=row([x+dx,y+dy],[x-dx,y-dy],z)
        r[:3]=nodes[n]
        return r
    def node(r):
        nodes.append(r[:3])
        return len(nodes)-1
    # Positions of the asphalt, not the full distance between facades.
    # Outer edges at the two openings are kept straight between jambs
    # so the two ends and the centre of each lip share a single surface.
    rows=side['rows']
    # The drain continues under the corner post. A level main-road
    # slab at the old cut buried its last half metre and forced a hump.
    rim=main['paving']
    rim[13:20]=[xy(x,y)+[z] for x,y,z in [
        (-.24,12.731,2.802),(-.345,12.558,2.766),(-.414,12.25,2.73),
        (-6.542,9.23,2.73),(-6.61,9.455,2.77),(-6.746,9.543,2.826),(-6.963,9.466,2.893)]]
    rows[1]=row(rim[15][:2],rim[16][:2],rim[15][2])
    sections=[
        # shop boundary / plant side / grade / red cover / asphalt edges
        (-.49,9.78,-6.58,8.00,2.715,-.551,-.779,-6.16),
        (-.48,8.56,-6.53,7.49,2.701,-.576,-.819,-6.184),
        (-.48,7.69,-6.48,7.13,2.692,-.571,-.822,-6.188),
        (-.48,7.10,-6.45,6.92,2.678,-.564,-.818,-6.187),
        (-.48,6.95,-6.44,6.80,2.672,-.552,-.812,-6.176),
        (-.48,6.08,-6.44,6.18,2.672,-.521,-.791,-6.159),
        (-.48,5.21,-6.44,5.56,2.672,-.496,-.770,-6.139),
        (-.47,4.77,-6.60,5.08,2.651,-.484,-.749,-6.136)]
    body=rows[:2]+[strip(a,b,c,d,z) for a,b,c,d,z,*_ in sections]+rows[10:]
    profiles=[None,(-.489,-.662,-6.186)]+[s[5:] for s in sections]
    cuts=[None]
    for i,r in enumerate(body[1:-1],1):
        x,y=(r[3:5]-origin)@axes.T
        u=(r[5:7]-origin)@unit
        if i<len(profiles):
            plate,l,rim=profiles[i]
        else:
            # Diminishing red strip at the folding stand and side turn.
            a=np.array([-.28,.8,2.6,4.34])
            plate,l,rim=[np.interp(y,a,p) for p in (
                [-.621,-.627,-.62,-.558],[-.88,-.847,-.837,-.801],
                [-6.19,-6.199,-6.20,-6.161])]
        f=(x-np.array([plate,l,rim]))/(x-u)
        assert min(np.diff([0,*f,1]))>0
        cuts.append(np.round(f,8).tolist())
    cuts.append(None)
    # The four ways meet at a real road node. Keep a single physical
    # roadway through it, without a second strip on top of the asphalt.
    pivot=side['nodes'][0]
    joint=node(body[7])
    source=side['source']+' / N402 N416 covers, corner arcs, door openings; metric scale estimated'
    north=dict(id='road53:doors',kind='찻길',layer=0,nodes=[pivot,joint],steps=0,
               estimated=True,keep_sections=True,shared_start=True,flush_end=True)
    edges.append(north)
    del side['shared_start']
    side['nodes'][0]=joint
    side['flush_start']=True
    for edge,span in [(north,slice(0,8)),(side,slice(7,None))]:
        edge.update(rows=body[span],bank_cuts=cuts[span],bank_shades=[.54,.37,.64,.50],source=source)

    # The little tile apron has its own low exposed face. The planting
    # intrudes into the lower tread, then the nose recedes at the far end.
    lips=[stub(joint,0,-.35),row(body[8][5:7],body[6][5:7],2.672),
          strip(-6.621,5.61,-6.65,6.79,2.718,1),
          strip(-6.965,5.598,-6.989,6.981,2.846,1),
          strip(-7.333,5.562,-7.299,7.142,2.966,1),
          strip(-8.474,5.93,-8.547,7.04,2.966)]
    head=node(lips[-1])
    def attach(name,a,b,rows,n,description,**kw):
        edges.append(dict(id='N402:'+name,kind='계단' if n else '골목',layer=0,
             nodes=[a,b],steps=n,shared_start=True,estimated=True,keep_sections=True,
             rows=rows,source='field: N402 N416 '+description+' / scale, levels and hidden ends estimated',**kw))
    attach('tiles',joint,head,lips,3,'low tile lip and two steps by tree')
    # Leave the level wing running past the end of the handrail.
    # B2419's original outline stood on the walkable part of this wing.
    wall=next(h for h in houses if h[0]=='B2419')[2]
    wall[0]=wall[-1]=xy(-7.684,3.748)
    wall.insert(1,xy(-7.556,-1.478))
    a=wall[0]
    outer=np.round(np.array(a)+.448*np.subtract(wall[-2],a),8).tolist()
    edges[-1].update(apron=[p+[2.966] for p in [
        lips[4][3:5],lips[-1][3:5],outer,a,xy(-6.727,4.022),xy(-6.684,5.577)]],
        apron_sides=[4,5])
    # The reverse view through the gap beyond the tree shows the deck
    # continuing into the main sidewalk, west of the post.
    bank=west['rows']
    for i in (3,4):
        bank[i][3:5]=np.round(np.array(bank[2][3:5])*(5-i)/3+np.array(bank[5][3:5])*(i-2)/3,8).tolist()
    for r in bank[2:6]:r[2]=2.919
    turn=[stub(head,-.24,0),row(lips[-1][5:7],lips[-2][5:7],2.966),
          strip(-8.624,7.804,-7.483,8.049,2.944),
          row(bank[5][3:5],bank[2][3:5],2.919),stub(pivot,-.21,.24)]
    # The slab between the turn and the facade stays continuous. Its
    # far extent towards the next frontage is obscured by the hedge.
    back=[lips[-1][3:5]+[2.966]]+[r[3:5]+[r[2]] for r in turn[1:3]+bank[5:10]]
    back.extend([wall[-2]+[2.934],outer+[2.966]])
    attach('return',head,pivot,turn,0,'return from tiles to west pavement',
           shared_end=True,apron=back,apron_sides=[7])

    # The opposite recessed door is one step. N401 sees the same lip
    # from behind. Recess only the opening in the gray footprint.
    room=next(h for h in houses if h[0]=='B2418')
    room[2][2:2]=[xy(0,5.17),xy(1.22,5.17),xy(1.22,6.98),xy(0,6.98)]
    shop=[stub(joint,0,.35),row(body[6][3:5],body[8][3:5],2.672),
          strip(-.25,6.921,-.202,5.233,2.831,1),
          strip(.342,6.902,.408,5.265,2.831),
          strip(.993,6.245,1.059,5.259,2.831)]
    attach('sill',joint,node(shop[-1]),shop,1,'N401 recessed sill; stop at door')

    # The kerb at the main road is outside the lane footprint. Partition
    # the existing slab once, including the bend into the west sidewalk.
    rim=main['paving']
    def mark(r,f):
        return [*np.round(r[3:5]+f*np.subtract(r[5:7],r[3:5]),8).tolist(),r[2]]
    def arc(points):
        return [xy(*p)+[2.93] for p in points]
    right=[mark(body[1],cuts[1][1])]+arc([
        (-.730,12.86),(-.806,13.71),(-.864,14.59),(-.864,15.33),
        (-.797,15.82),(-.662,16.235),(-.46,16.61),(-.12,16.953),(.318,17.21),(.701,17.384)])
    left=[mark(body[1],cuts[1][2])]+arc([
        (-6.230,9.513),(-6.382,9.901),(-6.571,10.364),(-6.806,10.809),
        (-7.173,11.223),(-7.557,11.552),(-7.989,11.848)])+[mark(bank[1],.212)]
    for arc0,levels in [(right,[2.821,2.921,2.93]),(left,[2.782,2.843,2.92,2.93,2.93])]:
        for p,h in zip(arc0[1:],levels):p[2]=h
    # Continue along the west return to the last reliable part of the curve.
    wc=[None]*len(bank)
    for i,f in enumerate([.212,.224,.234,.246,.248,.243,.232,.214,.201,.19,.172,.150],1):
        wc[i]=[f]
    west.update(bank_cuts=wc,bank_shades=[.50,.64])
    main['kerbs']=[right,left]
    # N416 sees this light drain continue alongside the T junction.
    arm=by['road54']
    j=arm['junction']
    drain=mark(body[-2],cuts[-2][-1])[:2]
    tip=np.round(np.array(j[3])+.096*np.subtract(j[2],j[3]),8).tolist()
    # The last plate is on the T itself, past the graphite pavement.
    d0=mark(body[-2],cuts[-2][0])[:2]
    l0=mark(body[-2],cuts[-2][1])[:2]
    l1,d1=xy(-.834,-.792),xy(-.508,-.789)
    arm.update(junction_parts=[[j[3],j[4],drain,tip],[d0,l0,l1,d1],
                [j[0],j[1],j[2],tip,drain,l0,l1,d1,d0,j[5]]],
               junction_grays=[.50,.37,.64])
    arm['source']+=' / N416 curb past pole; distal tip estimated'
    main['source']+=' / N402 two corner returns; loss of contrast at outer ends'
    west['source']+=' / N402 corner runout estimated beyond tree'
    panels=[]
    def tile(path,value):
        # Cut ears at original vertices only, so the exported triangles
        # meet the gutter cuts on both adjoining roads exactly.
        import shapely as sh
        p=list(path)
        if sh.is_ccw(sh.LinearRing([a[:2] for a in p])):p.reverse()
        while len(p)>3:
            for j,mid in enumerate(p):
                corners=[p[j-1],mid,p[(j+1)%len(p)]]
                ear=sh.Polygon([c[:2] for c in corners])
                if sh.is_ccw(ear.exterior) or ear.area<1e-8:continue
                if any(ear.covers(sh.Point(a[:2])) for a in p if a not in corners):continue
                panels.append([value,corners])
                p.pop(j)
                break
            else:raise ValueError('N402 pavement outline')
        panels.append([value,p])
    tile(rim[11:16]+right,.50)
    tile(rim[16:20]+left[3::-1],.50)
    tile(rim[19:]+left[:2:-1],.50)
    # A cross-cut just before the painted crossing keeps the ramp
    # from warping the whole intersection or the opposite walking line.
    tile(right[2::-1]+left[:4],.64)
    tile(rim[:12]+right[:1:-1]+left[3:],.64)
    main['paving_panels']=panels
