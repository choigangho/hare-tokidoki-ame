"""Western wooded switchbacks. GSI 2201 margins, road_cl profile distances."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section
from survey import l2


# Index along the sampled road_cl[11], left and right verge. Controls
# are independent: e.g. the two sides of the first hairpin have quite
# different lengths. Keep the common elevation at each landing.
VERGES=[
 (1,-1.10,196.54,-.54,195.95),
 (2,-.31,197.00,-.23,196.31),
 (2.6,.50,197.42,.63,196.68),
 (4,1.94,197.39,1.91,196.63),
 (4.7,2.72,197.32,2.48,196.58),
 (7,4.87,196.48,4.69,195.76),
 (8,5.69,196.24,5.69,195.38),
 (9,6.55,196.38,6.93,195.64),
 (9.6,6.92,196.57,7.66,196.39),
 (10.4,7.10,197.15,8.02,197.37),
 (12,7.12,198.59,7.80,198.84),
 (14,6.68,200.56,7.47,200.86),
 (16,6.24,202.51,7.13,202.73),
 (17.4,6.25,204.11,6.96,204.11),
 (19,6.33,205.95,7.07,205.71),
 (20.5,7.42,207.31,7.80,206.70),
 (22,9.15,207.57,9.03,206.83),
 (24,11.01,206.49,10.40,205.99),
 (26,12.38,204.78,11.66,204.05),
 (34,16.77,197.34,16.05,196.96),
 (38,18.78,194.29,18.29,193.79),
 (39.6,19.65,193.56,19.41,192.95),
 (40.9,20.64,193.45,20.77,192.71),
 (42,21.49,193.83,22.00,193.09),
 (43.4,22.47,194.70,23.09,194.33),
 (46,23.31,196.91,24.08,197.01),
 (48,23.74,199.08,24.65,199.01),
 (55,24.95,205.64,25.69,205.65),
 (63,25.10,213.87,25.70,213.87)]


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'road11:0' not in by:return
    pieces=[by['road11:'+str(i)] for i in range(17)]
    spur=by['road19:10']
    first=pieces[0]
    # 19 and 20 trace the same path. The remaining 1 cm stub and the
    # intermediate cuts do not lead anywhere else.
    interior={p['nodes'][1] for p in pieces[:-1]}
    assert all(not interior.intersection(e['nodes']) for e in g.edges if e not in pieces and e is not spur)
    assert np.linalg.norm(np.subtract(spur['rows'][0][:2],spur['rows'][-1][:2]))<.02
    for e in [*pieces[1:],spur]:g.edges.remove(e)
    g.omit.append(['road19','road11과 같은 숲길. 중복 1cm 끝점까지 통합'])
    g.omit[:]=[(k,reason) for k,reason in g.omit if not (k=='road20' and 'road11:' in reason)]
    g.omit.append(['road20','road11 남동쪽 굽이에 통합'])
    first['nodes'][1]=pieces[-1]['nodes'][1]
    first['id']='road11'
    fork=first['rows'][0][:3]
    ring=[[-2.33,196.58],[-1.10,196.54],[-.54,195.95],
          [-1.45,194.94],[-2.20,194.74],[-2.07,195.18]]
    first.update(junction=ring,open_sides=[0,1,3])
    def begin(e,i):
        if e['nodes'][0]!=first['nodes'][0]:e['nodes'].reverse()
        assert e['nodes'][0]==first['nodes'][0]
        e.update(shared_start=True,mouth=i)
        a,b=ring[i],ring[i+1]
        half=(np.array(a)-b)*.30
        return [section(fork[:2]+half,fork[:2]-half,fork[2]),section(a,b,fork[2])]
    def assign(e,rows,source):
        count=sum(r[7] for r in rows)
        e.update(rows=rows,steps=count,kind='계단' if count else '비탈',estimated=True,
                 keep_sections=True,source='field: GSI 2201 / '+source+' forest, steps estimated')
    south=by['road17:3']
    prev=by['road17:2']['rows'][-1]
    assign(south,begin(south,3)+[
        section((-1.81,193.66),(-2.49,193.86),57.481),
        section((-2.04,192.48),(-2.79,192.60),57.427),
        section((-2.01,191.84),(-2.78,191.85),57.401),
        section(prev[5:7],prev[3:5],prev[2],center=prev[:2])],'road17')
    north=by['road12']
    tail=north['rows'][2:]
    tail[-1]=by['road10:0']['rows'][0].copy()
    tail.insert(0,section((-2.375,196.817),(-1.18,196.951),north['rows'][1][2],1))
    assign(north,begin(north,0)+tail,'road12')
    # Redistribute the climb between the surveyed bends. Take the
    # location of each nose from the inverse height profile. Keep a
    # clear area at both turnbacks and on the shallow dip near y=202.
    guide=np.array(VERGES)
    curves=PchipInterpolator(guide[:,0],guide[:,1:])
    z=np.array(l2['road_cl'][11]['pts'])[:,2]
    rows=begin(first,1)
    previous=1.
    def put(t,h,step=0):
        nonlocal previous
        # Split the sides on the turns, never the rise: the final
        # cross section alone receives the vertical face.
        old=rows[-1][2]
        if t<12 or 18<t<25 or 37<t<45:
            pieces=int(np.ceil((t-previous)/.21))
            for a in range(1,pieces):
                p=curves(previous+(t-previous)*a/pieces)
                rows.append(section(p[:2],p[2:],old if step else old+(h-old)*a/pieces))
        previous=t
        p=curves(t)
        rows.append(section(p[:2],p[2:],h,step))
    def run(a,b,n,end):
        start=rows[-1][2]
        levels=np.linspace(a,b,100)
        heights=np.interp(levels,np.arange(len(z)),z)
        fractions=(heights-heights[0])/(heights[-1]-heights[0])
        for j in range(1,n+1):
            t=np.interp(j/n,fractions,levels)
            height=np.interp(t,np.arange(len(z)),z)
            # Retain the sampled profile while preserving the measured
            # endpoints, including the horizontal landings.
            f=(t-a)/(b-a)
            put(t,height+(start-heights[0])*(1-f)+(end-heights[-1])*f,1)
    run(1,8.85,20,60.72)
    put(9.55,60.84)
    put(10.15,60.93)
    put(10.95,61.0)
    put(12,60.95)
    put(12.75,60.855)
    put(13.30,60.7,1)
    put(14.45,60.59)
    put(15.12,60.45,1)
    put(16,60.43)
    put(17.05,60.41)
    put(18.1,60.49)
    put(19,60.63)
    run(19,20.25,2,60.95)
    put(20.82,61.01)
    put(21.40,61.07)
    run(21.4,39.35,40,67.33)
    put(39.90,67.38)
    put(40.40,67.42)
    run(40.4,55,28,71.96)
    run(55,62.42,10,73.58)
    rows.append(section((25.10,213.87),(25.70,213.87),73.58,center=(25.36,213.87)))
    assign(first,rows,'road_cl 11')
    finish=by['road13']
    # The outer wall continues almost straight to y=218.54 while
    # the inner edge starts turning east over a metre earlier.
    rim=np.array([(0,25.10,213.87,25.70,213.87),
                  (3,25.15,217.29,25.70,217.19),
                  (4,25.19,218.54,26.01,218.14),
                  (5,25.65,219.35,26.42,219.16),
                  (6,26.53,220.39,27.14,219.73),
                  (7,27.75,221.02,27.89,220.16),
                  (9,29.14,221.01,29.07,220.08),
                  (16,36.20,220.992,36.106,219.567)])
    arch=PchipInterpolator(rim[:,0],rim[:,1:])
    original=np.array(finish['rows'])
    distance=np.r_[0,np.cumsum(np.linalg.norm(np.diff(original[:,:2],axis=0),axis=1))]
    top=[rows[-1].copy()]
    for d,r in zip(distance[1:-1],original[1:-1],strict=True):
        p=arch(16*d/distance[-1])
        top.append(section(p[:2],p[2:],r[2],int(r[7])))
    top.append(finish['rows'][-1])
    assign(finish,top,'road13')


def west_fork(g):
    """Meet the OSM approach at its actual last bearing, before the old snap."""
    import bends, shapely
    from survey import terrain
    by={e['id']:e for e in g.edges}
    if 'join52' not in by:return
    north,south,west,link=[by[k] for k in ('road10:1','road10:0','w683814427-0','join52')]
    node=north['nodes'][0]
    assert link['nodes']==[west['nodes'][1],node]
    g.edges.remove(link)
    west['nodes']=[node,west['nodes'][0]]
    south['nodes'].reverse()
    xy=np.array([-5.105,207.99])
    z=55.629
    del g.nodes[next(p for p,v in g.nodes.items() if v[0]==node)]
    g.nodes[tuple(xy)]=[node,z]
    ring=[[-5.96,208.61],[-4.87,209.04],[-4.24,207.39],[-5.33,206.96],[-6.23,207.20]]
    def start(e,i):
        a,b=ring[i],ring[(i+1)%len(ring)]
        h=np.subtract(a,b)*.26
        e.update(shared_start=True,mouth=i)
        return [section(xy+h,xy-h,z),section(a,b,z)]
    # Retain the original bends over the ridge beyond the mouth.
    bends.rounded(north,shapely.STRtree([]))
    north.update(junction=ring,open_sides=[0,2,4])
    north['rows']=start(north,0)+north['rows']
    prev=by['road12']['rows'][-1]
    south['rows']=start(south,2)+[section(prev[5:7],prev[3:5],prev[2],center=prev[:2])]
    # OSM bend stations; terrain is monotone on this approach, unlike
    # the old long climb already level with the ridge 3m too early.
    rows=start(west,4)
    end=west['rows'][0]
    p=np.array([rows[-1][:2],[-7.65,208.12],[-9.60,208.58],[-10.34,208.76],
                [-11.02,209.54],[-15.35,214.5],[-16.08,215.34],[-16.4,216.6],
                [-19.88,230.27],[-20.19,231.49],[-20.84,232.28],
                [-24.67,236.95],[-25.19,237.59],end[:2]])
    # Round only at the surveyed changes in bearing.
    for i in [3,6,9,12]:
        p[i]=.6*p[i]+.2*(p[i-1]+p[i+1])
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    curve=PchipInterpolator(s,p)
    elevation=terrain(*p.T)
    elevation[0],elevation[-1]=z,end[2]
    # Use the turns as vertical controls. No riser on the boundary:
    # leave a short tread beyond the last nose to receive a walker.
    controls=[0,3,6,8,11,13]
    stops=s[controls]
    stops[-1]-=.68
    station=PchipInterpolator(elevation[controls][::-1],stops[::-1])
    for height in np.linspace(z,end[2],72)[1:]:
        t=station(height)
        x,y=curve(t)
        dx,dy=curve(t,1)
        h=np.array([-dy,dx])*.725/np.hypot(dx,dy)
        rows.append(section([x,y]+h,[x,y]-h,height,1))
    rows.append(section(end[5:7],end[3:5],end[2],center=end[:2]))
    west.update(rows=rows,steps=len(rows)-3,source='field: OSM 683814427 / DEM1, width and treads estimated')
