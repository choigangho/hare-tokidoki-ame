"""The lower switchback and the separate service road above stone stair 112."""
import numpy as np
from crossings import sightline
from east_switchback import relocate
from east_hairpin_29 import slope, bend
from field import section as s
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'gsi_rdcl_38.0' not in by:return
    path,end=by['gsi_rdcl_38.0'],by['gsi_rdcl_115.0']
    src='GSI 2221 lower switchback / DEM1 estimated treads'
    # Use the closed cut across the two kerbs, not the end of the
    # generalised centreline. Keep a full tread on either side of the pin.
    relocate(g,nodes,end['nodes'][0],[483.144,499.547,74.76])
    relocate(g,nodes,end['nodes'][1],[493.863,500.393,70.52])
    # The common landing ends at the west corner of 2221. The centre
    # falls 45 cm before the two banks settle into the narrow path.
    run=bend([path['rows'][1],
        s([481.53,524.55],[479.92,524.61],83.766),
        s([481.02,523.81],[479.45,523.74],83.618),
        s([480.42,522.94],[478.94,523.21],83.531),
        s([479.71,521.913],[478.57,522.43],83.43),
        s([475.31,514.0],[474.03,514.77],82.91),
        s([472.204,508.335],[470.76,508.08],82.46),
        s([470.638,504.636],[469.638,505.976],82.32),
        s([470.25,501.02],[468.67,500.58],81.98),
        s([469.58,494.94],[468.148,494.914],81.25),
        s([469.288,491.857],[468.07,491.67],80.81)])
    # Rest across the whole return. Each side turns about a different
    # centre; a stair running continuously round the apex clips the inside.
    turn=[s([469.437,489.404],[467.978,487.302],80.45),
          s([469.68,489.407],[468.843,487.188],80.45),
          s([469.96,489.409],[469.99,487.99],80.45)]
    turn=bend([run[-1]]+turn)[1:]
    flight=slope([
        # DEM1 drops before the old first lip. Fan the first two
        # treads around the inside kerb, keeping the turn itself level.
        ([469.96,489.409],[469.99,487.99],80.45,0),
        ([470.30,489.413],[470.58,488.4],80.28,1),
        ([470.62,489.71],[471.16,488.806],80.11,1),
        ([472.43,491.39],[473.42,490.39],78.81,8),
        ([474.91,493.70],[475.35,491.92],77.62,7),
        ([476.75,495.42],[477.275,494.639],76.62,6),
        ([478.93,497.45],[479.66,496.74],75.74,6),
        ([480.438,498.844],[480.819,497.743],75.18,4),
        ([482.37,499.74],[482.58,498.69],74.76,3),
        ([483.138,500.099],[483.15,498.995],74.76,0)])
    set_rows(path,[path['rows'][0]]+run+turn+flight[1:],'hairpin 29 + '+src)
    tail=slope([
        ([483.138,500.099],[483.15,498.995],74.76,0),
        ([486.584,500.748],[486.841,499.769],73.64,7),
        ([489.93,500.84],[489.95,499.8],72.35,8),
        ([493.41,500.932],[493.42,499.836],70.52,11),
        ([493.857,500.945],[493.869,499.84],70.52,0)])
    set_rows(end,tail,src)
    end.update(kind='계단',flush_start=True)
    path['flush_end']=True

    # GSI 2201 goes north along the house before it meets 2221.
    # At y560 the two routes differ by >3m in DEM1. Do not snap the
    # higher road through the bank to the middle of the stone stairs.
    stairs=by['osm_234829112.0:2']
    stairs['open_sides']=[0,1,2,4]
    a=stairs['nodes'][0]
    below=by['osm_234829112.0:1']
    stone_flights(g,nodes,below,stairs)
    below['flush_end']=stairs['flush_end']=True
    high=by['osm_454313735.0']
    low=by['osm_234829114.0']
    dest=low['nodes'][1]
    source='GSI 2201 ridge loop / DEM1 estimated connectors'
    def pin(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i
    def branch(name,i,j):
        e=dict(id=name,kind='비탈',layer=0,nodes=[i,j])
        g.edges.append(e)
        return e
    top=pin(504.06,559.014,91.96)
    base=pin(509.55,549.94,90.21)
    high['nodes'][1]=top
    low['nodes']=[a,base]
    outer=branch('osm_454313735.0:west',top,dest)
    inner=branch('osm_234829114.0:west',base,dest)
    across=branch('ridge29:cross',top,base)
    t=[[501.45,554.538],[500.56,557.26],[507.73,561.95],[507,560.2],[505,558.993],[505,557.152]]
    b=[[505.248,544.88],[504.611,546.838],[508.892,550.318],
       [511.077,553.654],[512.557,553.67],[510.7,548.14]]
    def mouth(e,i,ring,j):
        u,v=np.array(ring[j]),np.array(ring[(j+1)%len(ring)])
        if i==0:e.update(shared_start=True,mouth=j)
        else:
            e.update(shared_end=True,end_mouth=j)
            u,v=v,u
        x,y,z=nodes[e['nodes'][i]]
        w=.32*(u-v)/np.linalg.norm(u-v)
        guide=s([x,y]+w,[x,y]-w,z)
        lip=s(u,v,z)
        return [guide,lip] if i==0 else [lip,guide]
    def road(e,rows):
        set_rows(e,rows,source)
        e['kind']='계단' if e['steps'] else '비탈'
        e['keep_sections']=True
    high_exit=high['rows'][-2:]
    low_exit=low['rows'][-2:]
    stairs["junction"][2]=[519.59,567.92]
    high["rows"][1]=s([519.59,567.92],[519.8,569.28],91.68)
    high["rows"][2]=s([519.14,567.54],[518.95,568.45],91.67)
    # Descend before turning across the ridge. Keep a flat exit past
    # the last nose instead of taking the whole drop in a two-metre ramp.
    last=high['rows'][11]
    road(high,high['rows'][:12]+slope([
        (last[3:5],last[5:7],last[2],0),
        ([510.82,561.63],[510.25,563.45],92.41,3),
        ([507.92,559.92],[508.55,562.56],91.96,3)])[1:]
        +[s([507.46,560.06],[508.17,562.26],91.96)]+mouth(high,-1,t,2))
    outer.update(junction=t,open_sides=[0,2,5],shared_end=True)
    road(outer,mouth(outer,0,t,0)+slope([
        (t[0],t[1],91.96,0),
        ([500.216,554.649],[498.66,556.02],91.48,3),
        ([496.14,552.15],[495.37,553.91],90.52,6),
        ([491.271,549.157],[492.475,551.992],90.43,0),
        ([489.802,548.037],[490.46,550.64],90.38,0)])[1:]+high_exit)
    inner.update(junction=b,open_sides=[0,2,4],shared_end=True)
    road(inner,mouth(inner,0,b,0)+slope([
        ([505.248,544.88],[504.611,546.838],90.21,0),
        ([499.25,543.3],[498.56,545.58],88.68,10),
        ([496.91,542.67],[496.27,545.18],88.68,0),
        ([492.704,541.561],[492.55,544.628],89.82,7),
        ([490.31,539.72],[491.074,544.245],90.30,3),
        ([488.33,538.19],[489.9,544.39],90.44,0)])[1:]+low_exit)
    road(low,mouth(low,0,stairs['junction'],1)+bend([
        s([521.68,566.42],[519.37,566.15],91.36),
        s([522.51,559.31],[519.18,557.174],90.93),
        s([523.273,554.761],[518.325,556.306],90.43),
        s([522.059,552.907],[516.27,555.36],90.38),
        s([519.49,550.917],[514.56,554.6],90.34),
        s([513.237,547.417],[513.72,554.2],90.30),
        s([512.356,549.126],[513.24,553.99],90.28)])+mouth(low,-1,b,4))
    # The inside 2201 edge advances only 29 cm across the bend.
    # The southern 2201 recess is outside the through path.
    sightline(low['rows'][12:])
    # DEM1 falls before this corner and flattens near 90.41 m.
    for row,z in zip(low['rows'][3:8],[90.982,90.674,90.550,90.486,90.439],strict=True):
        row[2]=z
    road(across,mouth(across,0,t,5)+slope([
        (t[5],t[0],91.96,0),
        ([507.52,555.7],[504.68,552.68],91.16,5),
        ([510.42,554.03],[508.19,550.72],90.21,6)])[1:]
        +[s([510.72,553.86],[508.53,550.52],90.21)]+mouth(across,-1,b,2))

    # Flag only intact pairs of GSI vertices, never the interpolated steps.
    for e,idx in ((end,0),(end,-1),(path,-1),(inner,1),(outer,-4),(outer,-2),(across,1),(across,-2)):
        e['rows'][idx][8]=0


def stone_flights(g,nodes,below,above):
    # GSI 2221 gives a single pair of banks for the 27 m climb.
    # DEM1 along its middle flattens near 86 m, not at the OSM split.
    banks=np.array([[529.075,542.054],[532.148,542.945]])
    ends=np.array([[521.536,567.999],[524.609,568.89]])
    span=np.linalg.norm(ends[0]-banks[0])

    def cut(t,z,step):
        a,b=banks+(ends-banks)*(t/span)
        return s(a,b,round(z,3),step)

    def climb(start,stops):
        rows=[]
        distance,height=start
        for t,z,n in stops:
            for x,y in np.linspace([distance,height],[t,z],n+1)[1:]:
                rows.append(cut(x,y,1))
            distance,height=t,z
        return rows

    # Last rise before the turn. Use separate arcs for the long outside
    # sweep and the short inside lip, meeting both surveyed corners.
    old=below['rows']
    i=next(j for j,r in enumerate(old) if r[:2]==[535.153,541.788])
    lower=old[:i+1]+[s([535.109,540.707],[534.268,542.411],79.015,1),
                     s([534.709,540.510],[533.868,542.213],79.18,1)]
    start=np.array(lower[-1][3:7]).reshape(2,2)
    first=np.array([[531.24,538.80],[532.87,541.72]])
    second=np.array([[529.68,539.96],[532.40,542.07]])
    for u in np.linspace(0,1,17)[1:]:
        v=1-u
        a,b=v**3*start+3*v*v*u*first+3*v*u*u*second+u**3*banks
        lower.append(s(a,b,79.18))
    lower+=climb((0.,79.18),[(1.,79.63,3),(4.,81.23,10),(6.9,82.42,7),
                              (8.9,83.69,8),(11.,85.09,8),(12.9,85.91,5)])
    lower.append(cut(14.1,86.,0))
    relocate(g,nodes,below['nodes'][1],lower[-1][:3])
    upper=[lower[-1],cut(15.1,86.06,0)]
    upper+=climb((15.1,86.06),[(16.1,86.37,2),(19.,87.75,9),(22.,89.32,10),
                                (25.,90.9,10),(26.95,91.68,5)])
    # Taper only at the shared landing of the western service lane.
    ring=above['junction']
    ring[0]=[524.44,569.47]
    ring[1]=[521.41,568.50]
    upper.append(s(ring[1],ring[0],91.68))
    upper=[above['rows'][0]]+[r[:3]+r[5:7]+r[3:5]+r[7:] for r in reversed(upper)]
    for j,r in enumerate(upper[1:],1):
        r[7]=int(upper[j-1][2]-r[2]>.10)
    for edge,rows in ((below,lower),(above,upper)):
        edge.update(rows=rows,steps=sum(r[7] for r in rows),estimated=True,
                    source=edge['source']+' / GSI 2221 paired banks; DEM1 landing, tread positions and turn inferred')
