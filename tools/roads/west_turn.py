"""Western limit: road 26 and the two ends of the LN097 hillside stair."""
import numpy as np
from field import section
from survey import net,l2,ROOT
from runpy import run_path


def set_rows(e,rows,source):
    for k in ('rounded_corners','measured_sections','survey_sections','max_dem_delta'):
        e.pop(k,None)
    e.update(rows=rows,steps=sum(r[7] for r in rows),source='field: '+source,estimated=True)


def fit(edges,nodes):
    by={e['id']:e for e in edges}
    if 'join21' not in by:return
    avenue,short,mid,bend,west=[by[k] for k in ('road28','road26:0','road26:1','road26:2','road7:1')]
    lower,climb,upper,cap=[by[k] for k in ('join21','LN097','LN146:0','LN102')]
    def move(e,i,p):
        nodes[e['nodes'][i]]=list(p)
    # The two almost coincident road_cl traces give different elevations.
    # Follow 26 through the turn as it continues across the survey cut.
    profile=np.array(l2['road_cl'][26]['pts'])[::-1]
    def z(x):return round(float(np.interp(x,profile[:,0],profile[:,2])),3)
    source='GSI 2201 / lanes_l2 road26 + road7, western slope breaks estimated'
    # Independent margins. South tapers in before the north rounds the crest.
    cut=section((-9.34,123.424),(-8.76,125.06),z(-9.06),center=(-9.06,124.288))
    ramp=[cut]
    for a,b in [((-10.53,123.81),(-10,125.51)),((-11.66,124.18),(-11.09,125.91)),
                ((-12.59,124.48),(-12.02,126.25))]:
        ramp.append(section(a,b,z((a[0]+b[0])/2)))
    for i,p in enumerate(west['rows'][4:-1],4):
        row=p.copy()
        row[2]=z(row[0])
        ramp.append(row)
    end=west['rows'][-1].copy()
    end[2]=z(end[0])
    ramp.append(end)
    # Keep sloping treads as the grade increases. No close photo confirms these lips.
    west['riser_m']=[round(min(.16,.77*abs(b[2]-a[2])),3) if b[7] else 0
                     for a,b in zip([ramp[0]]+ramp,ramp)]
    set_rows(west,ramp,source)
    move(west,0,cut[:3])
    move(west,1,end[:3])
    approach=mid['rows'][3:]
    for p in approach:
        p[2]=z(p[0])
        if p[3]<-5.4:
            # Two partially overlapping GSI limits depart by a few cm.
            p[4]=round(float(np.interp(p[3],[-8.65,-8.25,-5.4],[123.2,123.07,121.87])),3)
            p[8]=1
    set_rows(bend,[approach[-1],section((-9.,123.313),(-8.35,124.916),z(-8.685)),cut],source)
    move(bend,0,approach[-1][:3])
    # GSI splits at (4,119.02) and (5.24,118.42), about a metre east
    # of the old nearest-point connector. Keep the full sidewalk here.
    hub=[4.26,118.16,29.05]
    move(short,0,hub)
    move(short,1,approach[0][:3])
    lip=section((3.10,117.798),(3.77,119.133),29.084)
    set_rows(mid,approach,source)
    set_rows(short,[section((4.11,117.86),(4.41,118.46),hub[2]),lip,approach[0]],source)
    short['shared_start']=True
    entrance=section((5.03,116.82),(5.82,117.85),29.085)
    # N237 looking northwest and N218 in both directions. Follow
    # the asphalt, excluding the white railing base and field access.
    # Rows are stations along 2201 and offsets of each visible bank.
    from scipy.interpolate import CubicSpline
    offsets=np.array([
        (-0.4500,-0.8998,0.3697),
        (0.4500,-0.6907,0.4686),
        (1.5000,-0.4742,0.5318),
        (3.0000,-0.4268,0.5608),
        (6.0000,-0.3755,0.5879),
        (9.2000,-0.4160,0.5585),
        (10.6000,-0.4955,0.5439),
        (11.4000,-0.5531,0.5336),
        (11.9500,-0.6123,0.5204),
        (13.0000,-0.5818,0.5027),
        (13.7500,-0.5445,0.4971),
        (14.4500,-0.5708,0.4792),
        (16.0000,-0.6791,0.3592),
        (18.0000,-0.7267,0.1997),
        (20.0000,-0.8273,0.0602),
        (22.8000,-1.0238,-0.0901),
        (25.0000,-1.2015,-0.1494),
        (27.0000,-1.3520,-0.1643),
        (28.1800,-1.4594,-0.1615)])
    banks=CubicSpline(offsets[:,0],offsets[:,1:],bc_type='natural')
    along=np.array([-.79416110,.60770729])
    across=np.array([along[1],-along[0]])
    origin=np.array([28.295,100.855])
    lane_rows=avenue['rows'][:2]
    for row in avenue['rows'][2:-4]:
        d=np.dot(row[:2]-origin,along)
        a,b=banks(d)
        base=origin+along*d
        lane_rows.append(section(base+across*a,base+across*b,row[2]))
    set_rows(avenue,lane_rows+[entrance,section((4.09,117.90),(4.43,118.42),hub[2])],
             'N218 h090/135/270/315 and N237 h270/315 + 2201 / scale, hidden banks and DEM1 grades estimated')
    avenue['shared_end']=True
    lane=run_path(str(ROOT/'tools/world/west_lane.py'))
    # Reattach join21 to the mouth rather than a projected point further west.
    lower['nodes']=[short['nodes'][0],climb['nodes'][0]]
    foot=section((4.,119.02),(5.24,118.42),hub[2])
    rows=[section((3.94,118.29),(4.58,118.03),hub[2]),foot,
          section((4.10,119.315),(5.45,119.22),hub[2])]
    for y,h in lane['STEPS']:
        # The west_lane rectangular slab intersects B2246 near the top.
        x1=4.+(y-119.02)*1.44/4.19 if y<123.21 else 5.44+(y-123.21)*.70/3.93
        x2=5.24+(y-118.42)*2.01/8.49
        rows.append(section((x1,y),(x2,y),h,1))
    rows.append(section((5.61,124.14),(6.59,124.14),31.69))
    lower.update(kind='계단',shared_start=True,paving_center=hub,paving_sides=[1,3,5])
    ring=[]
    for r,rev in [(entrance,False),(foot,True),(lip,True)]:
        pair=[r[3:5]+[r[2]],r[5:7]+[r[2]]]
        ring.extend(pair[::-1] if rev else pair)
    lower['paving']=ring
    set_rows(lower,rows,'west_lane.STEPS + GSI 2221 / B2246 clearance estimated')
    move(climb,0,rows[-1][:3])
    hillside(climb,upper,cap,nodes,rows[-1],lane)


def hillside(climb,upper,cap,nodes,start,lane):
    specs=next(l for l in net if l['id']=='LN097')['segs']
    # Fit independent limits through the gap between the two small houses.
    left=np.array([(124.14,5.61),(126.3,6.),(127.14,6.14),(139.05,6.76),
                   (150.21,5.54),(155.47,3.63),(158.12,3.04)])
    right=np.array([(124.14,6.59),(125.7,7.02),(126.91,7.25),(138.57,7.87),
                    (150.96,6.51),(156.1,4.81),(157.3,4.97),(158.12,5.13)])
    rows=[start]
    def cross(y,h,step=0):
        a,b=[np.interp(y,*edge.T) for edge in (left,right)]
        rows.append(section((a,y),(b,y),h,step))
    cross(125.04,31.70)
    cross(125.51,31.83,1)
    def run(spec,lo,hi):
        ends=np.array(spec['edges_t'])
        # Let long spans in the source account for the intervening rests.
        z0,z1=spec['z']
        spans=np.diff(ends)
        # Lower flight: long lead-in and distinct shoulder in the middle.
        # Upper flight: the inner maximum is just below the final bend.
        shoulder=int(np.argmax(spans[3:-3]))+3
        rests=[0,shoulder] if spec['landings']==2 else [shoulder]
        spans[rests]=np.maximum(spans[rests],.80)
        positions=lo+(hi-lo)*np.cumsum(spans)/sum(spans)
        heights=np.linspace(z0,z1,spec['steps']+1)[1:]
        for y,h in zip(positions,heights):cross(y,h,1)
    run(specs[2],125.51,145.82)
    cross(146.30,40.94)
    cross(147.14,41.10,1)
    cross(147.88,41.26,1)
    cross(148.48,41.39,1)
    run(specs[4],148.48,158.10)
    for y,h in lane['TURN']:cross(y,h,1)
    landing=[4.16,159.47,45.57]
    rows.extend([section((3.04,159.08),(5.13,159.08),45.57),
                 section((3.84,159.47),(4.48,159.47),45.57)])
    nodes[climb['nodes'][1]]=landing
    set_rows(climb,rows,'LN097 lane_net edges_t + GSI 2221 + west_lane.TURN, upper fan estimated')
    climb['shared_end']=True
    # Share the top with the side path and the narrow western return.
    end=cap['rows'][-1].copy()
    end[2]=45.57
    nodes[cap['nodes'][1]]=end[:3]
    set_rows(cap,[section((4.04,159.18),(4.28,159.76),45.57),
                  section((2.81,159.12),(3.13,160.68),45.57),
                  section((2.27,159.31),(2.89,160.75),45.57),end],
             'GSI 2221 + west_lane apron, west end estimated')
    cap['shared_start']=True
    tail=upper['rows'][:-3]
    # At the western stair the two 2221 banks bend at different
    # longitudes. The old last noses extended south of both limits.
    for r in tail[9:]:
        a,b=r[3],r[5]
        r[4]=round(float(np.interp(a,[3.72,8.66,12.99],[159.4,158.59,156.42])),3)
        r[6]=round(float(np.interp(b,[1.73,8.77,11.99],[160.97,159.94,158.26])),3)
        r[:2]=section(r[3:5],r[5:7],r[2])[:2]
    tail.extend([section((6.42,158.94),(6.32,160.26),45.57,1),
                 section((5.33,159.11),(5.26,160.45),45.57),
                 section((4.16,159.15),(4.16,159.79),45.57)])
    set_rows(upper,tail,'LN146 GSI 2221 / west_lane.TURN + B2247 fork estimated')
    upper['shared_end']=True
    ring=[]
    for r,rev in [(rows[-2],False),(tail[-2],False),(cap['rows'][1],True)]:
        pair=[r[3:5]+[r[2]],r[5:7]+[r[2]]]
        ring.extend(pair[::-1] if rev else pair)
    climb.update(paving=ring,paving_center=landing,paving_sides=[1,3,5])
