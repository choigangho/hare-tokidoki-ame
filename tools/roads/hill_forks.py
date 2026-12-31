"""N114: the narrow southern ascent meets a through lane below the lamp."""
from east_switchback import relocate
from field import section as s
from arcade_end import junction
from east_passage import cap
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if not all(k in by for k in ('LN047','LN087:0','LN138')):return
    stair,east,west=[by[k] for k in ('LN047','LN087:0','LN138')]
    # The Y tree, railing and lamp identify the SAME flight in two
    # panoramas. N112's eleventh nose is already on the west arm.
    relocate(g,nodes,stair['nodes'][1],[101.92,171.10,63.08])
    center=nodes[stair['nodes'][1]]
    src='N114 h045/135/180/315 + N112 h135/180 / relative pose, scale estimated'
    ring=[[102.34,172.35],[102.84,170.82],[102.47,170.58],
          [102.15,169.84],[101.33,170.08],[101.311,170.48],
          [101.075,171.88],[101.64,172.11]]
    arm=junction(g,center,ring,src,[0,3,5])
    # Descending, store the toe. Split the long graded pad above
    # the lower five at its change in pitch, without adding a step.
    flight=[
        s([102.72,172.54],[103.16,170.92],62.826),
        s([103.09,172.67],[103.53,170.99],62.657,1),
        s([103.38,172.80],[103.95,171.14],62.502,1),
        s([103.88,172.99],[104.52,171.28],62.202,1),
        s([104.53,173.16],[105.11,171.40],62.000,1),
        s([104.84,173.26],[105.43,171.48],61.820),
        s([105.17,173.36],[105.75,171.55],61.656,1),
        s([105.76,173.58],[106.35,171.64],61.444)]
    lower=[
        s([105.98,173.89],[106.86,171.78],61.286,1),
        s([106.25,173.91],[107.155,171.736],61.121,1),
        s([106.55,173.96],[107.35,171.865],60.908,1),
        s([106.86,173.98],[107.55,172.00],60.733,1),
        s([107.10,173.945],[107.76,172.12],60.575,1)]
    arm(east,0,flight+lower+east['rows'][-3:],east['nodes'][1])
    east['steps']=sum(r[7] for r in east['rows'])
    east['paved_strip']=dict(first=3,last=8,side='left',
        fractions=[.455,.486,.624,.472,.506,.46,.39])
    east['riser_m']=[0,0,0,.105,.069,.101,.081,0,.141,0,.111,.083,.149,.128,.108,0,0,0]

    # N112 confirms the first six partial-width lips. V07 shows
    # the gutter already turning behind the streetlight. The upper
    # return is hidden from below; blend into N084's sloping strip.
    high=[
        s([101.099,170.445],[100.752,171.955],63.182,1),
        s([100.884,170.401],[100.487,172.102],63.34,1),
        s([100.598,170.302],[100.299,172.088],63.496,1),
        s([100.344,170.255],[100.104,172.005],63.625,1),
        s([100.047,170.213],[99.792,172.004],63.757,1),
        s([99.813,170.181],[99.574,171.892],63.887,1),
        s([98.535,170.409],[98.765,171.818],64.181,1),
        s([96.22,170.54],[97.92,172.037],64.48,1),
        s([95.352,171.04],[96.555,172.802],64.777),
        s([94.51,171.394],[95.37,173.232],65.031,1),
        s([93.29,171.215],[93.842,173.244],65.29),
        s([91.88,170.68],[92.38,172.75],65.51),
        s([90.85,170.48],[91.52,172.54],65.64,1),
        s([89.92,170.61],[90.95,172.57],65.78,1),
        s([89.08,171.06],[90.48,172.79],65.94,1),
        s([88.31,171.87],[90.14,173.22],66.1,1),
        s([87.75,172.765],[89.85,173.747],66.27,1)]
    arm(west,5,high+west['rows'][16:],west['nodes'][1])
    west['steps']=sum(r[7] for r in west['rows'])
    west['source']+=' / V07 h135,157.5 lamp curve; upper turn to N084 estimated'
    west['paved_strip']=dict(first=2,last=22,side='right',
        fractions=[.46,.5186,.5644,.5022,.513,.4834,.4365,.55,.413,.395,.297,
                   .335,.414,.426,.451,.476,.493,.489,.468,.462,.441,.419],
        nose_cuts={'8':[[98.589,170.528],[98.595,170.683],[98.52,170.863],
                        [98.519,170.938],[98.559,170.979]],
                   '9':[[96.71,170.83],[97.044,170.985],[97.258,171.126]]})
    west['riser_m']=[0,0,.088,.072,.100,.101,.118,.097,.062,.089,0,.086,0,0]+[
        round(b[2]-a[2],3) if b[7] else 0
        for a,b in zip(west['rows'][13:],west['rows'][14:])]

    # N114 h045. Only a thin strip of paving is exposed under the
    # leaves. The round cover is on a slope without discrete risers.
    # Leave a walking margin behind the visible foliage on each side.
    rows=stair['rows'][:89]+[
        s([97.10,162.43],[98.22,161.95],61.123,1),
        s([97.52,162.99],[98.50,162.38],61.243,1),
        s([98.11,163.59],[98.90,162.94],61.330),
        s([98.73,164.18],[99.47,163.55],61.482),
        s([99.30,164.82],[100.02,164.25],61.653),
        s([99.79,165.57],[100.53,165.17],61.867),
        s([100.33,166.81],[101.08,166.52],62.241),
        s([100.57,167.46],[101.27,167.22],62.438),
        s([100.82,168.15],[101.54,167.92],62.640),
        s([101.06,169.01],[101.80,168.77],62.888),
        s([101.26,169.70],[102.04,169.47],63.067)]
    for row in rows:
        if row[1]>158.55:
            row[:2]=[round((row[j]+row[j+2])/2,3) for j in (3,4)]
    cap(nodes,stair,ring,3,rows)

    # N185: inset the last west riser before the pole so both the
    # level passage and the flared bottom of the stair have a landing.
    left,right=by['LN013'],by['LN092-outer']
    j=stair['nodes'][0]
    relocate(g,nodes,j,[83.88,125.98,47.211])
    base=[[83.13,126.56],[84.65,126.53],[84.84,126.46],
          [84.48,125.06],[84.19,125.10],[83.82,125.08],[83.53,125.04],
          [83.22,125.13],[83.22,126.47]]
    arm=junction(g,nodes[j],base,'N185 h000/090/180 + DEM1 / pole apron estimated',[0,2,7])
    arm(stair,0,stair['rows'][1:],stair['nodes'][1])
    set_rows(stair,stair['rows'],'N185 h000/090/180/315 + world_v11 / hidden widths estimated / DEM1 + '+src)
    # N185, horizontal cuts constrained by the metal fence. Only the
    # first seven outside corners can be followed around the vegetation.
    front=stair['rows']
    for i,(xy,top) in enumerate([
            ([83.160,126.840,84.655,126.891],47.352),
            ([83.307,127.310,84.414,127.351],47.550),
            ([83.377,127.690,84.346,127.752],47.710),
            ([83.408,128.120,84.294,128.194],47.890),
            ([83.357,128.480,84.184,128.605],48.045),
            ([83.186,129.349,84.069,129.502],48.260),
            ([83.021,130.108,83.835,130.215],48.545)],2):
        front[i]=s(xy[:2],xy[2:],top,1)
    for i,top in enumerate((48.735,48.850,49.000),9):
        front[i][2]=top
    # Preserve the unobserved upper flight exactly, including its
    # original vertical faces. Only these ten faces have pixel pairs.
    faces=[0]+[round(abs(b[2]-a[2]),3) if b[7] else 0
               for a,b in zip(front,front[1:])]
    faces[2:12]=[.130,.144,.160,.157,.125,.121,.120,.116,.098,.133]
    stair['riser_m']=faces
    stair['source']+=' / N185 paired face and tread pixels (first 10)'
    cap(nodes,left,base,7,left['rows'][:-4]+[
        s([82.40,126.46],[82.48,125.09],46.91,1),
        s([82.73,126.47],[82.81,125.12],47.075,1),
        s([83.03,126.47],[83.06,125.13],47.211,1),
        s([83.13,126.47],[83.15,125.13],47.211)])
    cap(nodes,right,base,2,right['rows'][:-3])
    # N185 h090/h135: the block wall bends before the hedge. The
    # 2221 fork extends into the hedge on the house side.
    from scipy.interpolate import PchipInterpolator
    from east_elbows import follow_bend
    rows=right['rows']
    assert rows[-2][3:5]==[84.48,125.06]
    ends=PchipInterpolator([57,60,63,66,69,72,75,77],
        [rows[57][3:7],[86.795,123.39,88.00,124.33],
         [85.96,124.19,86.85,125.29],[85.52,124.47,86.23,125.58],
         [85.24,124.59,85.88,125.75],[84.97,124.78,85.55,125.98],
         [84.68,124.98,85.15,126.27],rows[-2][3:7]])
    for i in range(58,77):
        x,y,u,v=ends(i)
        rows[i]=s([x,y],[u,v],rows[i][2])
    follow_bend(rows[70:])
    right['source']+=' / N185 090+135 wall; hedge estimated'
    for e in (left,right):
        set_rows(e,e['rows'],e['source'].removeprefix('field: ')+' + N185 / apron estimated')


def gate(g,nodes):
    """N197 glass blocks, N191 red sheet corner and the run up to N185."""
    by={e['id']:e for e in g.edges}
    if 'LN011:ridge' not in by:return
    climb,down,west=[by[k] for k in ('LN013','LN011:ridge','LN012')]
    src='N197 h000/045 + N191 h315 + N185 h180 / lips and landing estimated'
    # Keep the surveyed uphill mouth. The glass-block frontage and
    # the low roof do not meet at the old rectangular junction.
    relocate(g,nodes,climb['nodes'][0],[78.267,122.262,44.686])
    ring=[[78.19,122.92],[78.87,121.85],[79.06,121.747],
          [79.21,121.61],[77.979,121.655],[77.801,121.802],
          [77.640,121.844],[77.849,123.443],[77.993,123.119]]
    arm=junction(g,nodes[climb['nodes'][0]],ring,src,[0,3,6])
    # N191 h180. The shadow of the sheet roof is separate from the
    # pavement, which runs obliquely away from the left corner.
    tail=[s([77.46,122.059],[77.65,123.638],44.694),
          s([77.21,122.333],[77.35,123.923],44.701),
          s([76.92,122.602],[77.04,124.203],44.706),
          s([76.57,122.901],[76.70,124.479],44.709),
          s([76.17,123.206],[76.33,124.761],44.674),
          s([75.72,123.455],[75.91,124.953],44.603),
          s([75.31,123.548],[75.54,125.073],44.489),
          s([74.89,123.540],[75.23,125.139],44.373),
          s([74.48,123.512],[74.968,125.182],44.290),
          s([74.034,123.486],[74.723,125.255],44.209),
          s([73.535,123.468],[74.516,125.361],44.095)]
    arm(west,6,tail+west['rows'][17:],west['nodes'][1])
    set_rows(west,west['rows'],'N191 h180 / roof and drain; hidden inside bend estimated')
    # N197 h180 and N191 h090. Keep the seams of the repair out of
    # the count. The dark flight beyond the pole is not resolved.
    tail=[s([79.181,121.318],[77.864,121.407],44.62),
          s([79.060,120.994],[77.682,121.130],44.559),
          s([78.864,120.569],[77.492,120.815],44.474),
          s([78.565,120.107],[77.273,120.437],44.377),
          s([78.258,119.647],[77.065,120.033],44.228),
          s([77.996,119.216],[76.829,119.624],44.067),
          s([77.790,118.913],[76.700,119.323],43.919,1),
          s([77.580,118.573],[76.514,119.041],43.782,1),
          s([77.404,118.307],[76.322,118.821],43.644,1),
          s([77.209,118.023],[76.149,118.582],43.506,1),
          s([77.009,117.750],[75.966,118.351],43.364,1),
          s([76.789,117.435],[75.729,118.052],43.203,1),
          s([76.519,117.093],[75.437,117.731],43.036,1),
          s([76.254,116.710],[75.158,117.420],42.862,1),
          s([76.017,116.305],[74.945,117.023],42.686,1),
          s([75.840,115.883],[74.788,116.587],42.510,1),
          s([75.712,115.466],[74.658,116.174],42.333,1),
          s([75.627,115.073],[74.527,115.784],42.171,1),
          s([75.547,114.702],[74.399,115.428],42.009,1),
          s([75.463,114.344],[74.284,115.082],41.847,1),
          s([75.372,113.970],[74.151,114.736],41.686,1),
          s([75.274,113.579],[74.016,114.366],41.525,1),
          s([75.148,113.164],[73.880,113.972],41.366,1)]
    for row in down['rows'][29:-4]:
        tail.append(s(row[3:5],row[5:7],row[2],row[7]))
    arm(down,3,tail+down['rows'][-4:],down['nodes'][1])
    set_rows(down,down['rows'],'N191 h090 + N197 h180 / visible banks; lower risers, walls and pole estimated')
    # Five compact noses alongside the drain, then two longer inclined
    # pads, with a diagonal break under the sheet wall. The last three
    # risers and the junction at the pole retain the N185 alignment.
    # N197 h000 and h045: the gate side projects farther along the
    # stair than the pipe side. The skew eases before the first pad.
    tail=[s([78.492,122.837],[79.570,122.455],44.827,1),
          s([78.600,122.975],[79.682,122.598],44.99,1),
          s([78.735,123.135],[79.777,122.747],45.122,1),
          s([78.890,123.314],[79.882,122.873],45.298,1),
          s([79.102,123.527],[79.976,123.008],45.485,1),
          s([79.231,123.725],[80.057,123.101],45.515),
          s([79.358,123.868],[80.171,123.220],45.638,1),
          s([79.514,124.024],[80.375,123.378],45.788,1),
          s([79.819,124.247],[80.702,123.621],45.910),
          s([80.110,124.489],[81.020,123.856],46.030),
          s([80.367,124.743],[81.308,124.101],46.121),
          s([80.546,124.995],[81.610,124.360],46.268,1),
          s([80.810,125.310],[81.790,124.540],46.388),
          s([81.040,125.640],[81.960,124.670],46.601,1),
          s([81.470,126.050],[82.200,124.850],46.735,1),
          s([82.06,126.36],[82.47,124.99],46.91,1),
          s([82.62,126.45],[82.81,125.10],47.075,1)]
    arm(climb,0,tail+climb['rows'][20:],climb['nodes'][1])
    climb.pop('fan_adjusted',None)
    set_rows(climb,climb['rows'],src+' / summit.FORK_TREAD')

    climb['source']+=' / N191 + N197 drain and worn steps, upper three uncertain'
    rows=climb['rows']
    faces=[0]+[round(abs(b[2]-a[2]),3) if b[7] else 0 for a,b in zip(rows,rows[1:])]
    faces[2:18]=[.140,.123,.065,.066,.066,0,.080,.077,0,0,0,.081,0,.078,.051,.160]
    climb['riser_m']=faces
