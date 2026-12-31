"""N122–124 stair foot, N121/135 underpass and N166 road exit."""
import numpy as np
from arcade_end import junction,reverse
from field import section


def connect(g):
    by={e['id']:e for e in g.edges}
    if 'road73:rail' not in by:return
    west,east,high,low,house=[by[k] for k in ('LN048','LN043','LN017:0','LN017:1','side28')]
    g.edges.remove(by['join79'])
    g.omit.append(['join79','N124 집 앞길은 계단 중간이 아니라 맨 아래 참에서 분기'])
    def pos(s,d):
        # Along the rail and towards the avenue, from the end of GSI 2221.
        return [round(353+.907*s+.421*d,3),round(165.21+.421*s-.907*d,3)]
    def stair(d,h,l,r,k=1):
        return section(pos(l,d),pos(r,d),h,k)
    def pin(r):
        return g.node(r[:2],r[2])[0]
    def add(name,layer=0):
        e=dict(id=name,layer=layer,steps=0,kind='계단')
        g.edges.append(e)
        return e
    # N097. A follows the upper lane and B runs up the north steps.
    # The lower rail turns into the descending flight at the same corner.
    from gable_forks import corner
    ring=[corner(*pt) for pt in [(58.39,.666),(58.52,2.87),(60.24,2.91),(60.53,1.15)]]
    ring.append(corner(60.01,.74))
    top=junction(g,[*corner(59.23,1.64),13.16],ring,
                 'N097 / GSI 2221 crest, margins estimated',[0,1,2,4])
    # The visible strip narrows above the rail. The north wall is
    # independent of the noses. Project their line up to that wall.
    tail=[]
    fractions=[.572]
    for a,b,u,v,n,z in [
        (58.121,0.421,58.056,1.591,2.964,13.334),
        (57.707,0.316,57.654,1.478,3.038,13.494),
        (57.309,0.239,57.271,1.382,3.097,13.652),
        (56.926,0.256,56.92,1.36,3.11,13.796),
        (56.559,0.303,56.554,1.341,3.058,13.956),
        (56.201,0.339,56.193,1.242,3.001,14.098),
        (55.912,0.398,55.898,1.191,2.969,14.259),
        (55.601,0.447,55.599,1.137,2.932,14.396)]:
        wall_a=a+(u-a)*(n-b)/(v-b)
        tail.append(section(corner(a,b),corner(wall_a,n),z,1))
        fractions.append(round((n-v)/(n-b),6))
    top(west,0,tail+[r for r in west['rows'] if r[0]<342.6],west['nodes'][1])
    # The skew joint below the eight stairs vanishes into the pavement
    # before the sloping strip. Its two sides meet the same level ring.
    lip=[corner(58.993,.756),corner(58.863,1.152),corner(58.715,1.711)]
    west.update(junction_parts=[[ring[0],*lip,ring[1]],
                                [ring[0],*lip,*ring[1:]]],
                lip_offsets=[0,.090,.025,0,0])
    west['source']+=' / N089, N083 partial lip, taper estimated'
    west.update(paved_strip=dict(first=2,last=9,side='right',fractions=fractions))
    approach=[reverse(r) for r in reversed(east['rows']) if r[1]>182.35]
    approach[:2]=[section(corner(60.482,3.337),corner(60.947,1.471),13.091),
                  section(corner(60.777,3.612),corner(61.34,1.698),13.052)]
    top(east,2,approach,east['nodes'][0])
    # N094 and N097. Partial edges only. Last two very faint. The
    # threshold is a separate candidate, not an extra regular flight.
    north=add('N097-wall')
    landing=[section(corner(a,b),corner(u,v),z,1) for a,b,u,v,z in [
        (58.515,3.043,60.183,3.117,13.333),
        (58.523,3.313,60.151,3.427,13.524),
        (58.512,3.57,60.091,3.682,13.722),
        (58.531,3.837,60.102,3.93,13.894),
        (58.507,4.137,60.019,4.156,14.062),
        (58.534,4.397,60.05,4.407,14.218),
        (58.576,4.683,60.037,4.655,14.381),
        (58.608,4.954,60.024,4.899,14.551),
        (58.67,5.203,60.031,5.146,14.719),
        (58.672,5.428,60.008,5.387,14.894),
        (58.655,5.615,59.938,5.593,15.065),
        (58.642,5.794,59.879,5.779,15.236),
        (58.642,5.973,59.854,5.954,15.399),
        (58.648,6.152,59.844,6.122,15.549),
        (58.66,6.331,59.848,6.289,15.694),
        (58.649,6.51,59.795,6.465,15.837),
        (58.647,6.689,59.77,6.636,15.98),
        (58.654,6.875,59.772,6.831,16.133),
        (58.649,7.071,59.75,7.037,16.29)]]
    landing.append(section(corner(58.655,7.411),corner(59.753,7.346),16.29))
    top(north,1,landing,pin(landing[-1]))
    north.update(steps=19,source='field: N097/N094 partial noses / B2511, left ends, levels and upper count estimated')
    # N094/097 descending, N122/124 uphill. Rows face downhill,
    # with the *lower* tread height at each observed or inferred lip.
    # Bright stripes between the near runs are candidates. See the
    # alternative counts and camera disagreement in SURVEY.md.
    rows=[section((x,y),(a,b),z,1) for x,y,a,b,z in [
        (347.997,180.594,346.233,179.729,13.073),
        (348.138,180.371,346.322,179.485,12.977),
        (348.251,180.156,346.416,179.263,12.876),
        (348.361,179.920,346.516,179.026,12.765),
        (348.456,179.681,346.614,178.790,12.649),
        (348.558,179.434,346.713,178.545,12.525),
        (348.665,179.195,346.829,178.312,12.399),
        (348.771,178.952,346.926,178.067,12.270),
        (348.861,178.687,347.020,177.806,12.140),
        (348.936,178.398,347.115,177.529,12.010),
        (349.009,178.086,347.214,177.232,11.873),
        (349.089,177.788,347.316,176.952,11.735),
        (349.162,177.468,347.413,176.658,11.592),
        (349.218,177.150,347.482,176.361,11.445),
        (349.281,176.597,347.645,175.865,11.309),
        (349.394,176.217,347.790,175.506,11.181),
        (349.511,175.817,347.920,175.119,11.058),
        (349.670,175.428,348.077,174.736,10.935),
        (349.835,175.040,348.240,174.354,10.813),
        (350.024,174.663,348.394,173.968,10.691),
        (350.183,174.273,348.542,173.580,10.569),
        (350.368,173.896,348.698,173.196,10.449),
        (350.499,173.492,348.880,172.825,10.331),
        (350.631,173.085,349.031,172.437,10.216),
        (350.778,172.684,349.192,172.053,10.103),
        (350.953,172.294,349.334,171.658,9.994),
        (351.137,171.906,349.496,171.270,9.888),
        (351.337,171.523,349.662,170.881,9.784),
        (351.558,171.148,349.831,170.492,9.682),
        (351.777,170.777,350.029,170.103,9.598),
        (351.813,170.616,350.121,169.957,9.521),
        (351.872,170.457,350.206,169.801,9.441),
        (351.949,170.299,350.268,169.631,9.354),
        (352.098,170.162,350.322,169.451,9.262),
        (352.160,169.970,350.418,169.261,9.162),
        (352.303,169.770,350.535,169.037,9.092),
        (352.535,169.570,350.616,168.766,8.973),
        (352.633,169.327,350.707,168.490,8.870),
        (352.717,169.062,350.810,168.202,8.752),
        (352.812,168.803,350.948,167.914,8.643),
        (352.918,168.561,351.030,167.656,8.526),
        (353.002,168.248,351.114,167.421,8.414),
        (353.121,167.974,351.167,167.226,8.284)]]
    seam=stair(-2.053,8.284,1.191,-.833,0)
    top(high,4,rows+[seam],pin(seam))
    high.update(steps=len(rows),source='field: N094/097/122/124 reverse views, middle count and hidden ends estimated')
    h=7.18
    # The east arm leads above the underpass to a separate dead end.
    foot=junction(g,pos(0,.54)+[h],[pos(-.98,.18),pos(1.07,.18),
        pos(1.25,.02),pos(1.25,1.252),pos(.36,.866),pos(-.84,.886),
        pos(-1.07,1.009),pos(-1.07,.039)],
        'N124 / GSI 2221 terminus, rail-side landing estimated')
    rows=[section((x,y),(a,b),z,1) for x,y,a,b,z in [
        (352.170,164.831,353.890,165.623,7.339),
        (352.208,164.943,353.946,165.847,7.467),
        (351.946,165.240,353.672,166.004,7.602),
        (351.843,165.471,353.563,166.218,7.747),
        (351.755,165.690,353.521,166.406,7.893),
        (351.663,165.910,353.453,166.661,8.030),
        (351.604,166.088,353.413,166.881,8.163),
        (351.533,166.290,353.386,167.032,8.284)]]
    foot(low,0,rows+[reverse(seam)],pin(seam))
    low.update(steps=8,source='field: N124 and N122, paired lips and toes, rail spacing scale assumed')
    gravel=add('railpass:east')
    path=[section(pos(s,-wall),pos(s,-mesh),z) for s,wall,mesh,z in [
        (1.656,.092,-1.293,7.167),(2.23,.218,-1.223,7.151),
        (2.72,.295,-1.17,7.14),(3.16,.36,-1.10,7.137),
        (3.61,.416,-1.09,7.128),(4.45,.531,-1.057,7.119),
        (5.24,.619,-1.012,7.103),(5.82,.664,-.97,7.096),
        (6.49,.725,-.924,7.093),(7.18,.76,-.912,7.085),
        (7.92,.776,-.932,7.077),(8.54,.785,-.984,7.071),
        (9.63,.757,-1.05,7.049),(10.82,.684,-1.159,7.033),
        (11.91,.523,-1.206,7.016),(12.95,.302,-1.248,7.002),
        (13.72,.175,-1.255,6.991),(14.56,.128,-1.251,6.986),
        (15.53,.106,-1.24,6.982)]]
    foot(gravel,2,path,pin(path[-1]))
    gravel.update(kind='골목',source='field: N122 east path by fence, estimated continuation to B2591 beyond 8.5m')
    # The first garden step projects beyond the ivy into the lane.
    yard=junction(g,pos(-2.93,.73)+[7.18],
          [pos(-3.64,1.224),pos(-3.64,.061),pos(-3.41,.226),pos(-2.26,.226),
           pos(-2.10,.104),pos(-2.10,1.245)],'N124 h315 house path, side opening estimated')
    walk=[section(pos(s,d),pos(s,-w),z) for s,d,w,z in
          [(-4.26,1.21,.102,7.174),(-4.91,1.23,.083,7.162),
           (-5.56,1.255,.074,7.151),(-6.22,1.283,.049,7.136),
           (-7.19,1.324,.034,7.132),(-8.38,1.38,.022,7.144),
           (-9.34,1.398,.004,7.17),(-10.29,1.404,-.052,7.191)]]
    yard(house,0,walk,pin(walk[-1]))
    house.update(steps=0,kind='골목',source='field: N124 h315 / N122 h270 level path to B2514, threshold estimated')
    short=add('railpass:west')
    back=add('railpass:apron')
    short_end=section(pos(-1.65,-.101),pos(-1.65,1.264),7.18)
    yard(back,4,[short_end],pin(short_end))
    foot(short,6,[reverse(short_end)],pin(short_end))
    short['kind']=back['kind']='골목'
    steps=[stair(.124,7.369,-3.323,-2.316),stair(-.092,7.502,-3.309,-2.33),
           stair(-.305,7.639,-3.335,-2.428),stair(-.89,7.639,-3.339,-2.432,0)]
    entry=add('railpass:yard')
    yard(entry,2,steps,pin(steps[-1]))
    entry.update(steps=3,source='field: N124 h315 and h000, three lips. Upper landing and extent behind plants estimated')

    # N124 looks down the top five. The dark diagonal between them
    # and the N121 flight could also be a seam. Its rise is inferred.
    down=add('railpass:n')
    crest=[
        (.326,.999,-.853,1.037,7.029),(.258,1.211,-.872,1.25,6.876),
        (.255,1.448,-.837,1.454,6.745),(.243,1.699,-.927,1.711,6.569),
        (.296,1.929,-.925,1.941,6.403),(.183,1.959,-.821,2.565,6.179)]
    rows=[section(pos(a,b),pos(x,y),z,1) for a,b,x,y,z in crest]
    # N121 looking up the central flight. Do not repeat the first
    # tread along the rail. Its two visible margins bend independently.
    rows.extend([section(pos(.353,1.976),pos(.394,3.798),5.977,1),
                 section(pos(.657,1.946),pos(.654,3.794),5.76,1)])
    for s,n,f,z in [
        (.953,1.923,3.768,5.538),(1.264,1.929,3.737,5.319),
        (1.607,1.935,3.747,5.098),(1.947,1.929,3.732,4.88),
        (2.275,1.947,3.726,4.657),(2.617,1.915,3.749,4.426),
        (2.975,1.920,3.749,4.212),(3.322,1.925,3.800,4.004),
        (3.676,1.947,3.824,3.800),(4.036,1.963,3.780,3.606),
        (4.391,1.969,3.773,3.416),(4.729,2.032,3.784,3.224),
        (5.048,2.078,3.791,3.049)]:
        rows.append(section(pos(s,n),pos(s,f),z,1))
    # N135 looking out. Opposite corners of the first three noses
    # give the direction of the fan and the axis through the tunnel.
    rows.extend([section(pos(5.831,2.24),pos(5.25,3.812),2.913,1),
                 section(pos(6.495,2.807),pos(5.481,3.864),2.791,1),
                 section(pos(6.952,3.379),pos(5.554,4.079),2.66,1),
                 stair(4.316,2.66,7.047,5.61,0)])
    foot(down,4,rows,pin(rows[-1]))
    down.update(steps=24,source='field: N124 N122 diagonal inferred, N121 15 and N135 3, height estimated')
    tunnel=add('railpass:under',-1)
    run=[rows[-1],stair(10.746,2.66,7.045,5.612,0)]
    tunnel.update(kind='지하도',rows=run,nodes=[pin(run[0]),pin(run[-1])],
                  keep_sections=True,bore_height=1.938,
                  source='field: N121 N135 N140 axis and soffit, scale estimated',estimated=True)
    # The first tread at the south end touches the tunnel floor.
    # Above the ten visible lips the camera loses sight of the exit.
    # The 4.678 m pavement is only 42 mm above the last visible lip.
    avenue=by['road73:rail']
    ring=avenue['junction']
    ring[2:2]=[pos(5.493,14.506),pos(7.17,14.506)]
    avenue['open_sides']=[0,2,4,6]
    by['road88']['mouth']=4
    by['road89:0']['mouth']=6
    south=junction(g,avenue['rows'][0][:3],ring,'N135 south steps / N140 apron estimated')
    up=add('railpass:s')
    climb=[stair(14.196,4.636,5.492,7.166,0)]
    climb.extend(stair(d,z,w,e) for d,z,w,e in [
        (13.89,4.439,5.492,7.166),(13.54,4.236,5.492,7.166),
        (13.186,4.028,5.492,7.166),(12.831,3.82,5.493,7.164),
        (12.479,3.618,5.497,7.161),(12.142,3.416,5.503,7.154),
        (11.838,3.222,5.511,7.146),(11.509,3.025,5.524,7.133),
        (11.225,2.825,5.541,7.117),(10.859,2.66,5.612,7.045)])
    south(up,2,climb+[reverse(run[-1])],pin(run[-1]))
    up['steps']=10
