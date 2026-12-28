"""Upper service road, lower path 29, and two omitted branches on the ridge."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from field import section as s
from east_switchback import relocate
from west_turn import set_rows


def slope(anchors):
    """Separate banks surveyed at each change in grade. No random risers."""
    rows=[]
    for a,b,z,n in anchors:
        end=s(a,b,z)
        if n:
            start=rows[-1]
            for i in range(1,n+1):
                t=i/n
                l,r=np.array(start[3:7]).reshape(2,2)*(1-t)+np.array([a,b])*t
                rows.append(s(l,r,start[2]+(z-start[2])*t,1))
        else:
            rows.append(end)
    # The edge stations govern tread spacing. Ease the rise through changes
    # of grade only within a flight, never across a landing.
    k=1
    while k<len(rows):
        if not rows[k][7]:
            k+=1
            continue
        j=k-1
        while k<len(rows) and rows[k][7]:k+=1
        keys=[j]
        for i in range(j+1,k-1):
            if abs(2*rows[i][2]-rows[i-1][2]-rows[i+1][2])>.003:keys.append(i)
        keys.append(k-1)
        heights=PchipInterpolator(keys,[rows[i][2] for i in keys])
        for i in range(j+1,k-1):rows[i][2]=round(float(heights(i)),3)
    # Keep the measured landing edges fixed. Ease a kink across the two
    # adjacent treads, with each side using its own surveyed spacing.
    original=np.array(rows)
    for i in range(1,len(rows)-1):
        if rows[i][7] and rows[i+1][7]:
            corners=(original[i-1,3:7]+6*original[i,3:7]+original[i+1,3:7])/8
            rows[i]=s(corners[:2],corners[2:],rows[i][2],1)
    return rows


def bend(rows):
    # Round only within the road strip. Leave both abutting lips unchanged.
    out=[rows[0]]
    for i in range(1,len(rows)-1):
        a,b,c=np.array(rows[i-1:i+2])[:,2:7]
        for u in (0,.5,1):
            v=b+.24*((1-u)**2*(a-b)+u**2*(c-b))
            out.append(s(v[1:3],v[3:],v[0]))
    return out+[rows[-1]]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'gsi_rdcl_29.0:1' not in by:return
    west,seam,road=[by[f'osm_160609401.0:{i}'] for i in range(3)]
    short,down,join=[by[k] for k in ('gsi_rdcl_29.0:0','gsi_rdcl_29.0:1','join93')]
    src='GSI 2201/2221 hairpin 29 + DEM1 estimated grade and flights'
    def point(row):
        n=g.node(row[:2],row[2])[0]
        assert n==len(nodes)
        nodes.append(row[:3])
        return n
    def new(key,a,b,kind):
        e=dict(id=key,kind=kind,layer=0,nodes=[a,b])
        g.edges.append(e)
        return e
    def guide(e,i,v):
        p=nodes[e['nodes'][i]]
        if i==0:e['shared_start']=True
        else:e['shared_end']=True
        return s(np.add(p[:2],v),np.subtract(p[:2],v),p[2])
    def span(e,rows):
        set_rows(e,rows,src)
        e['keep_sections']=True

    # Boundaries north of the service road close at x412.86. The other
    # branch bends west and leaves the survey at x370.
    old=west['nodes'][1]
    w=point([375.17,539.56,105.88])
    m=point([417.82,521.14,104.12])
    west['nodes'][1]=w
    run=new('osm_160609401.0:west',w,m,'찻길')
    apron=new('osm_160609401.0:bay',m,old,'찻길')
    def fork(name,n,ring,flights):
        rows=slope([(ring[0],ring[1],nodes[n][2],0)]+flights)
        e=new(name,n,point(rows[-1]),'계단')
        span(e,[guide(e,0,[-.3,0])]+rows)
        e.update(junction=ring,mouth=0,open_sides=[0,1,len(ring)-1])
        return e
    rim=[[373.719,540.965],[376.798,541.364],[377.493,533.639],
         [375.236,537.298],[373.874,537.898]]
    landing=fork('ridge29:west',w,rim,[
        ([373.831,542.071],[376.04,542.55],106.38,3),
        ([372.455,544.021],[375.169,543.926],106.99,4),
        ([371.941,546.102],[374.527,546.374],107.62,4),
        ([372.277,549.42],[374.495,549.565],108.73,7),
        ([373.26,552.21],[375.10,553.1],110.49,11),
        ([373.1,553.6],[374.66,555.24],111.45,6),
        ([372.54,553.98],[373.06,556.13],111.45,0),
        ([371.02,553.86],[371.591,556.286],112.26,5),
        ([370.42,553.74],[370.42,556],112.57,2),
        ([370,553.649],[370,555.901],112.57,0)])
    span(west,[s([370,541.24],[370,537.922],106.056,center=nodes[west['nodes'][0]][:2]),
               s(rim[0],rim[-1],105.88),guide(west,-1,[0,.4])])
    west['end_mouth']=4
    # The bay is wider than the stair. Do not fan the first riser out
    # across it; keep the side recesses on the landing.
    bay=[[417.397,526.189],[418.26,526.197],[420.42,525.59],[420.42,518.61],
         [414.69,518.55],[414.698,524.811],[416.165,526.053]]
    by_upper=fork('ridge29:upper',m,bay,[
        ([416.76,528.146],[417.622,528.278],105.25,7),
        ([416.737,530.478],[417.474,530.731],106.69,9),
        ([416.54,530.63],[417.27,530.95],106.69,0),
        ([414.82,531.99],[415.69,532.36],107.98,8),
        ([412.88,533.41],[413.69,533.66],109.57,10),
        ([412.75,534.22],[413.57,534.25],109.57,0),
        ([412.55,535.51],[413.3,535.51],110.68,7),
        ([412.49,535.836],[413.23,535.843],110.68,0)])
    by_upper['open_sides']=[0,2,4]
    run.update(mouth=1,end_mouth=4)
    span(run,[guide(run,0,[.22,.38]),s(rim[1],rim[2],105.88),
        s([378.297,539.416],[379.5,532.22],105.71),
        s([382.405,535.652],[382.958,529.766],105.57),
        s([390.4,529.81],[391.66,522.64],105.18),
        s([397.809,524.394],[395.392,519.582],104.95),
        s([400.22,523.97],[398.121,518.014],104.79),
        s([403.121,523.466],[401.823,517.684],104.63),
        s([408.794,523.401],[407.117,518.474],104.41),
        s([412.857,523.933],[412.88,518.53],104.23),
        s(bay[5],bay[4],104.12),guide(run,-1,[0,.38])])
    apron['mouth']=2
    # The nearest-pair snap was uphill of the mapped opening by ~7 m.
    # Keep its three walking connections on the common landing.
    h=102.73
    # DEM1 rises toward the bay. Keep the stair and eastern mouths
    # level across their full width, carry the remaining fall on the fan.
    # Guide heights are barycentric samples of the north triangle.
    hub=[429.38,516.18,102.87]
    for n,xyz in [(old,[428.35,517.17,103.098]),(road['nodes'][0],hub),
                  (short['nodes'][0],[429.43,517.26,103.019])]:
        relocate(g,nodes,n,xyz)
    for e,v in [(seam,[.24,.23]),(short,[.25,0]),(join,[0,-.25])]:
        span(e,[guide(e,0,v),guide(e,-1,v)])
        e['on_paving']=seam['id']
    seam['paving_center']=hub
    seam['paving']=[[429.84,519.0,103.23],[432.17,516.397,h],
        [430.595,513.68,h],[430.353,513.187,h],[428.259,512.92,h],
        [428.243,514.516,102.79],[427.484,516.472,103.06],[426.86,517.202,103.23]]
    span(apron,[guide(apron,0,[0,.36]),s(bay[2],bay[3],104.12),
        s([422.36,523.171],[421.558,518.621],104.04,center=[422.103,521.715]),
        s([424.568,522.511],[423.886,518.645],103.91,center=[424.288,520.926]),
        s([427.056,522.114],[425.223,517.996],103.69,center=[426.103,519.973]),
        s([428.51,520.48],[426.1,517.571],103.45,center=[427.329,519.055]),
        s([429.84,519],[426.86,517.202],103.23),guide(apron,-1,[.22,.24])])
    z=90.52
    n=road['nodes'][1]
    nodes[n][2]=g.nodes[tuple(nodes[n][:2])][1]=z
    road['paving']=[[*p,z] for p in [[479.34,542.54],[482.68,545.142],
        [487.821,548.876],[488.828,546.8],[488.969,545.083],[489.592,544.475],
        [485.82,536.26],[483.99,534.87]]]
    # The upper road flattens after the bend. Its end meets the existing
    # saddle. Avoid using the footway DEM for this higher carriageway.
    span(road,[guide(road,0,[.33,.32]),s([432.17,516.397],[430.595,513.68],h),
        s([439.131,510.944],[437.691,508.64],100.14),
        s([442.851,508.895],[441.769,505.752],98.87),
        s([445.072,508.672],[444.872,504.129],98.16),
        s([446.674,508.811],[447.337,504.277],97.68),
        s([447.85,509.294],[449.297,505.524],97.20),
        s([448.516,509.567],[450.215,506.503],96.86),
        s([451.576,511.807],[453.377,509.876],95.65),
        s([459.13,520.741],[461.495,518.536],92.82),
        s([461.689,523.767],[464.678,520.778],92.12),
        s([462.237,524.415],[464.916,521.64],92.015),
        s([465.106,527.809],[468.966,523.522],91.76),
        s([468.864,532.253],[473.744,526.639],91.46),
        s([473.142,537.312],[479.188,531.051],91.12),
        s([475.34,539.421],[481.321,532.779],90.94),
        s([479.34,542.54],[483.99,534.87],z),guide(road,-1,[-.32,.41])])
    # Pair the 2221 margins independently of the service-road curve.
    end=down['rows'][-1]
    span(down,[guide(down,0,[.39,0])]+slope([
        ([430.353,513.187],[428.259,512.92],h,0),
        ([432.18,511.903],[429.276,509.985],101.45,8),
        ([433.46,511.004],[430.398,508.769],100.65,5),
        ([436.44,508.91],[434.724,507.708],98.89,11),
        ([439.78,506.56],[437.65,505.09],97.61,8),
        ([442.23,504.84],[440.82,502.26],96.65,6),
        ([443.269,504.112],[443.684,499.698],96.33,2),
        # The outer margin swings wide here. DEM1 is nearly level
        # along the bottom of the bend; leave the turn free of noses.
        ([445.002,503.516],[445.661,499.35],96.15,0),
        ([447.343,503.663],[448.845,501.469],96.00,0),
        ([449.916,505.285],[451.531,504.074],95.52,3),
        # Opposite the service road, the two 2221 bends are staggered.
        # Follow the left turn first, then reach the right one 2 m on.
        ([454.13,509.844],[455.68,508.677],93.60,12),
        ([459.307,515.445],[460.80,514.357],91.19,15),
        ([460.65,516.611],[462.139,515.842],90.55,4),
        ([466.03,521.283],[467.27,518.851],88.94,10),
        ([469.82,523.675],[471.087,521.089],87.98,6),
        ([472.86,525.247],[474.268,523.576],86.86,7),
        ([475.348,526.533],[476.846,524.707],85.90,6),
        ([477.61,527.328],[478.53,525.084],84.94,6),
        ([480.017,528.176],[480.291,525.478],83.902,7)])+[end])

    for e in (run,road):
        e['rows']=[e['rows'][0]]+bend(e['rows'][1:-1])+[e['rows'][-1]]

    # At the bay the inside bank reaches the fork in 6.77 m, the
    # outside in 12.10 m. Preserve both level mouths, not a level
    # section at every station. Heights between the mouths are estimates.
    def levels(edge,pairs):
        rows=edge['rows']
        edge['side_heights']=[[rows[0][2]]*2]+np.round(pairs,5).tolist()+[[rows[-1][2]]*2]
        for row,(l,r) in zip(rows[1:-1],pairs,strict=True):
            v=np.subtract(row[5:7],row[3:5])
            t=np.dot(np.subtract(row[:2],row[3:5]),v)/np.dot(v,v)
            row[2]=round(float(l+t*(r-l)),5)

    # The landing stays level at the stairs and west entrance. DEM1
    # drops south across the oblique east mouth toward the houses.
    landing.pop('junction')
    landing.update(paving=[[*p,z] for p,z in zip(rim,[105.88,105.88,105.641,
                                                      105.74,105.88],strict=True)],
                   paving_center=nodes[w],paving_sides=[2,3])
    # Fade the crossfall before the south bank reaches the drop at
    # x385. Beyond it the DEM samples below the carriageway.
    pairs=[[105.88,105.641],[105.79,105.59],[105.78,105.58],[105.76,105.56],
           [105.68,105.49],[105.62,105.45],[105.53,105.38]]
    levels(run,pairs+[[r[2]]*2 for r in run['rows'][1+len(pairs):-1]])
    levels(apron,[[104.12]*2,[104.085,104.0],[104.015,103.73],
                  [103.81,103.52],[103.51,103.365],[103.23]*2])

    # GSI 2701 follows the upper road around the hairpin. Keep the
    # abrupt change of width at x465 off the walking line.
    from scipy.interpolate import PchipInterpolator
    panel=np.array(road['rows'][1:-1])
    # Ease the two changes of heading around the inside of the bend
    # without moving either measured bank.
    for i in (8,11):
        l=panel[i,3:5]
        v=panel[i,5:7]-l
        mid=(panel[i-1,:2]+panel[i+1,:2])/2
        t=.25+.5*np.dot(mid-l,v)/np.dot(v,v)
        road['rows'][i+1][:2]=np.round(l+t*v,3).tolist()
    for i in range(25,31):
        v=panel[i,5:7]-panel[i,3:5]
        axis=panel[31,:2]-panel[24,:2]
        t=np.linalg.solve(np.column_stack((v,-axis)),panel[24,:2]-panel[i,3:5])[0]
        assert .35<t<.65
        road['rows'][i+1][:2]=np.round(panel[i,3:5]+t*v,3).tolist()

    # Interpolate each shoulder by its own arc length. Anchor the
    # profile to the centre DEM trend, avoiding the lower 2221 stair.
    def shoulder(j,values):
        ds=np.linalg.norm(np.diff(panel[:,j:j+2],axis=0),axis=1)
        distance=np.r_[0,np.cumsum(ds)]
        # Middle of each selected rounded cut (three samples per bend).
        stations=distance[np.r_[0,3*np.array([1,3,5,7,8,10,12,14])-1,-1]]
        return PchipInterpolator(stations,values)(distance)
    levels(road,np.column_stack((
        shoulder(3,[h,100.10,98.09,97.20,95.65,93.04,92.14,91.57,91,90.52]),
        shoulder(5,[h,100.17,98.15,97.00,95.47,92.82,91.97,91.42,90.91,90.52]))))

    # The upper road follows 2201, the descending stair follows 2221.
    # Only test their final sections, after corner rounding. Keep the
    # common mouth (where both line classes meet) and guides estimated.
    for edge in (run,apron,road):
        g.mark_paired_margins(edge['rows'][1:-1])
    g.mark_paired_margins(down['rows'][2:-1])

    # A separate lower landing. The upper road is over six metres above
    # it here; neither branch gets a shortcut up the bank.
    lower,across,neck=by['gsi_rdcl_38.0'],by['gsi_rdcl_92.0:0'],by['join97']
    low=83.902
    span(neck,[guide(neck,0,[.18,-.25]),guide(neck,-1,[.18,-.25])])
    neck['on_paving']=neck['id']
    neck['paving']=[[*p,low] for p in [[480.017,528.176],[482.831,530.291],
        [484.36,526.96],[482.87,526.38],[482.09,525.35],
        [480.291,525.478]]]
    span(down,down['rows'][:-1]+[guide(down,-1,[-.13,.31])])
    span(lower,[guide(lower,0,[.32,-.1]),s([482.09,525.35],[480.291,525.478],low),
                s([479.71,521.913],[478.75,522.32],83.4)]+lower['rows'][21:])
    # RDCL 92 already ends on this diagonal. Only the junction
    # guide belongs inside the shared pavement.
    set_rows(across,across['rows']+[guide(across,-1,[.19,-.27])],across['source'].removeprefix('field: '))

    # Wide apron at the upper divergence, fitted to the rounded island
    # rather than bringing two narrow lanes down to one metre-wide point.
    high,foot=by['osm_454313735.0'],by['osm_234829114.0']
    set_rows(high,high['rows'][:86]+[s([488.828,546.8],[487.821,548.876],z),
        guide(high,-1,[.28,-.36])],high['source'].removeprefix('field: ')+' + '+src)
    span(foot,foot['rows'][:121]+[s([489.77,540.02],[489.85,543.99],90.12),
        s([488.3,538.36],[489.68,544.15],90.27),
        s([485.82,536.26],[489.592,544.475],z),guide(foot,-1,[.19,-.4])])
