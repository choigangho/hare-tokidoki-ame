"""The lower switchback and the separate service road above stone stair 112."""
import numpy as np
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
    r=stairs['rows'][-1]
    below['rows'][-1][3:7]=r[5:7]+r[3:5]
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
