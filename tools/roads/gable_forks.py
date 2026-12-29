"""N118 stone corner and the two landings beyond the N073 fence."""
import numpy as np
from arcade_end import junction,reverse
from east_switchback import relocate
from east_passage import cap
from field import section as s
from west_turn import set_rows


def corner(a,b):
    return [round(294.226+.898*a-.440*b,3),round(153.778+.440*a+.898*b,3)]


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'upper-lane' not in by:return
    road,stairs,lane,school,short,high,spur=[by[k] for k in
        ('LN048','upper-lane','LN112','LN062','LN050','LN033','LN078')]
    fence,stone=lane['nodes']
    fork=short['nodes'][1]
    # Common N127/118/113/109/105 fit. A follows the lane, B the north arm.
    relocate(g,nodes,stone,[*corner(30.63,1.55),16.31])
    relocate(g,nodes,fence,[311.48,190.17,19.79])
    relocate(g,nodes,fork,[311.07,195.55,20.132])
    src='N118/109/105 stone corner, mirror post and drain / elevation estimated'
    ring=[corner(a,b) for a,b in [
        (29.57,4.07),(32.05,4.07),(32.015,2.72),(32.06,2.52),
        (32.22,2.36),(32.22,.249),(30.72,.174),(29.43,-.07),
        (29.14,.889),(29.25,1.37),(29.29,2.18),(29.37,2.46),
        (29.47,2.77),(29.53,3.29)]]
    north=junction(g,nodes[stone],ring,src,[0,4,7])
    # The turn is near level. N109 and N105 give a local 16-17% rise;
    # the pitch increases again before the pole and the previous survey.
    approach=[s(corner(w,b),corner(e,b),z) for b,w,e,z in [
        (4.38,29.595,32.072,16.320),(4.74,29.621,32.112,16.352),
        (5.11,29.639,32.168,16.403),(5.53,29.662,32.216,16.473),
        (5.98,29.687,32.291,16.552),(6.37,29.70,32.363,16.621),
        (6.77,29.722,32.442,16.696),(7.13,29.754,32.493,16.759)]]
    # N100 sees the same pole from above. The stone plinth continues
    # past it before the gradual turn.
    approach.extend(s((x,y),(u,v),z) for x,y,u,v,z in [
        (317.576,173.663,320.161,174.880,16.826),
        (317.451,174.023,320.037,175.248,16.889),
        (317.329,174.411,319.898,175.628,16.954),
        (317.152,174.999,319.694,176.198,17.062),
        (317.034,175.339,319.583,176.540,17.136),
        (316.921,175.694,319.467,176.879,17.226),
        (316.807,176.075,319.337,177.232,17.340),
        (316.701,176.509,319.192,177.577,17.455),
        (316.645,177.016,319.020,177.957,17.588),
        (316.831,177.504,318.846,178.324,17.720),
        (317.055,177.842,318.722,178.605,17.825),
        (317.081,178.334,318.564,178.990,17.951),
        (317.068,178.878,318.412,179.407,18.062),
        (316.967,179.436,318.281,179.855,18.163),
        (316.787,179.959,318.173,180.371,18.258),
        (316.482,180.568,318.068,180.956,18.360),
        (316.105,181.201,317.909,181.595,18.452),
        (315.714,181.832,317.683,182.240,18.532),
        (315.439,182.466,317.474,182.862,18.605),
        (315.298,183.032,317.301,183.441,18.679),
        (315.211,183.702,317.142,184.037,18.760),
        (315.148,184.283,316.993,184.621,18.828),
        (315.085,184.940,316.804,185.317,18.900),
        (315.027,185.641,316.589,186.030,18.972)])
    # The camera fit fixes relative bearings. Register the upper run to
    # the two 2221 banks. Keep the lower landing common to all three arms.
    a=np.radians(5.5)
    spin=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]])
    pivot=np.array([320.,169.60])
    for i,row in enumerate(approach):
        offsets=np.asarray(row[3:7]).reshape(2,2)-pivot
        t=min(1,(i+1)/11)
        adjusted=pivot+offsets+t*t*(3-2*t)*(offsets@spin-offsets)
        approach[i]=s(*adjusted,row[2])
    # The upper pole disappears behind the fenced yard at N073.
    # The bend beyond it is inferred from the fence and the mapped mouth.
    approach.extend(s((x,y),(u,v),z) for x,y,u,v,z in [
        (313.366,185.62,314.806,186.173,19.047),
        (313.168,186.08,314.585,186.736,19.135),
        (312.916,186.54,314.358,187.264,19.231),
        (312.616,186.98,314.076,187.754,19.327),
        (312.292,187.437,313.816,188.189,19.425),
        (311.951,187.958,313.561,188.639,19.535),
        (311.612,188.548,313.364,189.097,19.658)])
    north(lane,0,approach,fence)
    rows=road['rows'][:21]
    # Paired views of the stone base, fence and inner lip of the drain.
    # Return to the previous frontage before the N104 doorstep.
    drains=[None]*len(rows)
    for a,b,n,d,z in [
        (47.50,.140,3.196,2.772,14.712),(47.05,.023,2.933,2.519,14.745),
        (46.61,-.030,2.781,2.398,14.779),(46.15,-.034,2.754,2.382,14.818),
        (45.25,-.045,2.716,2.333,14.892),(44.61,-.082,2.691,2.301,14.948),
        (43.92,-.090,2.661,2.295,15.003),(43.29,-.097,2.616,2.301,15.062),
        (42.57,-.113,2.571,2.299,15.137),(42.02,-.146,2.531,2.294,15.201),
        (41.22,-.199,2.452,2.277,15.301),(40.44,-.271,2.414,2.272,15.400),
        (39.88,-.291,2.393,2.263,15.471),(39.18,-.271,2.377,2.233,15.56),
        (38.52,-.231,2.362,2.19,15.657),(38.05,-.194,2.357,2.159,15.702),
        (37.58,-.173,2.376,2.14,15.757),(37.14,-.153,2.428,2.109,15.813),
        (36.7,-.143,2.535,2.168,15.863),(36.17,-.122,2.48,2.091,15.921),
        (35.52,-.043,2.444,2.067,15.975),(35.01,.043,2.398,2.051,16.028),
        (34.4,.087,2.377,2.036,16.074),(33.8,.137,2.342,2.016,16.11),
        (33.15,.176,2.299,1.989,16.17),(32.70,.229,2.308,1.968,16.238)]:
        rows.append(s(corner(a,b),corner(a,n),z))
        drains.append([round((d-b)/(n-b),6)])
    cap(nodes,road,ring,4,rows)
    road.update(bank_cuts=drains+[[.817],None],bank_shades=[.64,.47])
    cap(nodes,stairs,ring,7,stairs['rows'][:-3])
    # N097 h180/h225: the south margin has its own stair. Fit the
    # visible nosings along that bank, leaving the wall-side ramp intact.
    rows=road['rows']
    rows[1]=s(*road["junction"][:2],rows[1][2])
    bank=np.array(rows[1:11])[:,3:5]
    # Ease the wall back from the north stair without moving the south nosings.
    wall=[(343.065,181.137),(342.650,181.11),(342.26,181.032),
          (341.90,180.923),(341.553,180.815),(341.21,180.68)]
    for i,point in enumerate(wall,2):
        rows[i][5:7]=list(point)
    stations=[1.139,2.065,2.922,3.850,4.884,5.714,6.965,8.350]
    levels=[13.297,13.452,13.600,13.734,13.862,13.993,14.122,14.252]
    for i,(t,h) in enumerate(zip(stations,levels,strict=True),2):
        a=[np.interp(t,np.arange(len(bank)),v) for v in bank.T]
        rows[i]=s(a,rows[i][5:7],h,1)
    # N097 h225: the dividing edge narrows toward the top. The first
    # three widths are extrapolated below the lower edge of the photo.
    widths=[1.29,1.32,1.34,1.335,1.235,1.10,.985,.835,.75]
    ramp=[round(float(1-w/np.linalg.norm(np.subtract(r[3:5],r[5:7]))),5)
          for w,r in zip(widths,rows[1:10],strict=True)]
    set_rows(road,rows,'N097 south stair and north ramp + GSI 2221 / N118-N113 stone and drain, heights estimated')
    road.update(kind='계단',paved_strip=dict(first=2,last=9,side='right',fractions=ramp))
    set_rows(stairs,stairs['rows'],'upper_lane.py + N118 / turning landing estimated')

    # N073 h045 and h270: the fenced return on the west is opposite
    # the continuous outer wall. Keep the GSI break at the fence.
    ring=[[310.30,191.13],[312.90,191.13],[313.20,189.57],[310.95,189.27],
          [310.46,189.17],[310.14,190.70],[310.27,190.84]]
    cap(nodes,lane,ring,2,lane['rows'])
    set_rows(lane,lane['rows'],src+' / N100 plinth / N073 fence tie and N109-N105 stereo grade estimated')
    rows=school['rows'][:31]
    for row in rows[14:]:
        row[:2]=[round((row[k]+row[k+2])/2,3) for k in (3,4)]
    cap(nodes,school,ring,4,rows+[
        s([309.75,190.61],[310.30,189.14],19.785)])
    set_rows(school,school['rows'], 'N103/107 school_front + N096/091 shrine_lane / N073 tie estimated')
    arm=junction(g,nodes[fence],ring,'N073 + GSI 2221 / landing estimated',[0,2,4])
    arm(short,0,[s([310.28,191.59],[312.79,191.59],19.83),
                 s([310.25,192.11],[312.67,192.11],19.89),
                 s([310.23,192.65],[312.55,192.65],19.95),
                 s([310.21,193.19],[312.42,193.19],20.01),
                 s([310.18,193.75],[312.29,193.75],20.07),
                 s([310.16,194.30],[312.16,194.30],20.11)],fork)

    ring=[[310.07,196.54],[311.73,196.54],[311.78,196.35],[312.02,196.31],
          [312.31,194.96],[312.04,194.84],[310.14,194.84]]
    summit=junction(g,nodes[fork],ring,'GSI 2221 + needle_lane / west fork estimated',[0,3,5])
    for row in high['rows'][9:17]:
        weight=max(0,(198.6-row[1])/1.0)
        row[0]=round(row[0]+weight*((row[3]+row[5])/2-row[0]),3)
    summit(high,0,[s([310.06,196.91],[311.68,196.97],20.18),
                  s([310.04,197.33],[311.65,197.41],20.23)]+high['rows'][9:],high['nodes'][1])
    cap(nodes,short,ring,5,short['rows'])
    set_rows(short,short['rows'],'N073 GSI 2221 / level landings estimated')
    rows=spur['rows'][:140]
    for i,row in enumerate(rows[-20:]):
        t=min(1,(i+1)/14)
        row[:2]=[round((1-t)*row[j]+t*(row[j+3]+row[j+5])/2,3) for j in (0,1)]
    cap(nodes,spur,ring,3,rows)
    set_rows(spur,spur['rows'],'LN078 GSI + needle_lane west / fork estimated')
    terrace(g,nodes,stairs,by['side27'])


def terrace(g,nodes,stairs,yard):
    """Follow the shared stairs of HillTerrace from the N127 rail gap."""
    import hill_terrace as t

    def point(a,b):
        return t.spot(a,b).round(3).tolist()

    route=stairs['rows']
    at=point(-1.57,.66)
    n=g.node(at,t.TOP)[0]
    assert n==len(nodes)
    nodes.append(at+[t.TOP])
    ring=[point(a,b) for a,b in [(-2.26,-.23),(-1.15,-.23),(-1.04,-.01),
          (-.80,.10),(-.80,1.22),(-.94,1.45),(-2.19,1.45)]]
    src='upper_lane + N127 right incline estimated / hill_terrace rail gap'
    arm=junction(g,nodes[n],ring,src,[0,3,5])
    climb=dict(id='upper-east',kind='계단',layer=0,shared_end=True,end_mouth=stairs.pop('end_mouth'))
    old_end=stairs['nodes'][1]
    stairs['nodes'][1]=n
    # Local A runs uphill to N118 and B points towards the houses.
    # The first five faces are obscured. Keep their relative levels
    # from the frontage survey but allow a shallow climb past N137.
    def band(a,left,right,z,step=0):
        base=np.array([294.226,153.778])+a*np.array([.898,.440])
        normal=np.array([-.440,.898])
        return s(base+left*normal,base+right*normal,z,step)

    throat=route[:2]
    for row in route[2:7]:
        assert row[7]
        row[2]=round(13.47+(row[2]-13.47)*.56/.88,3)
        throat.append(row)
    # N137 faces the gutter, N127 sees the opposite house plinth.
    # Leave out the narrow drain and rail base on either side.
    throat.extend(band(*cut) for cut in [
        (4.18,.52,-.64,14.03),(4.85,.46,-.63,14.038),
        (5.63,.35,-.61,14.052),(6.68,.243,-.59,14.069),
        (7.70,.164,-.526,14.082),(8.58,.147,-.493,14.105),
        (9.45,.172,-.465,14.132),(10.57,.224,-.436,14.168),
        (11.40,.267,-.415,14.193),(12.34,.32,-.408,14.224),
        (12.78,.376,-.414,14.236),(13.03,.489,-.426,14.245),
        (13.45,.542,-.45,14.261),(14.26,.564,-.512,14.291),
        (15.34,.579,-.595,14.318),(16.12,.71,-.704,14.338),
        (16.72,.906,-.802,14.346),(17.84,1.08,-.928,14.35),
        (18.47,1.121,-.976,14.35),(18.89,1.108,-.994,14.35),
        (19.12,.994,-.979,14.35),(19.26,.795,-.968,14.35),
        (19.40,.513,-.939,14.35),(19.71,.365,-.89,14.35)])
    cap(nodes,stairs,ring,5,throat)
    set_rows(stairs,stairs['rows'],'N137 gutter + N127 plinth / upper_lane first five hidden, grade estimated')

    # N127 lower eight, N118 reverse view for the worn top edges.
    # The last column is the inferred share of the smooth right path.
    cuts=[
        (314.703,164.542,315.443,163.201,14.517,.54695),
        (314.967,164.670,315.643,163.330,14.658,.54099),
        (315.262,164.845,315.904,163.486,14.800,.51904),
        (315.794,165.182,316.492,163.771,14.948,.48532),
        (316.408,165.371,317.033,164.137,15.108,.52629),
        (316.860,165.665,317.466,164.450,15.260,.52662),
        (317.387,165.896,318.027,164.671,15.405,.59318),
        (318.016,166.124,318.704,164.939,15.565,.70281),
        (318.583,166.429,319.282,165.368,15.769,.72458),
        (319.124,166.712,319.650,165.694,15.990,.72958),
        (319.634,167.005,320.243,166.151,16.219,.71826)]
    run=[band(22.14,.49,-.715,t.TOP),band(22.58,.533,-.752,t.TOP)]
    run.extend(s((x,y),(u,v),z,1) for x,y,u,v,z,_ in cuts)
    run.extend([s(corner(28.905,.785),corner(29.11,-.194),16.26)]+route[-2:])
    arm(climb,0,run,old_end)
    set_rows(climb,climb['rows'],'N127 house stair + N118 worn edges / right strip and upper count estimated')
    climb['paved_strip']=dict(first=4,last=14,side='right',
                              fractions=[.44]+[r[-1] for r in cuts])

    def across(x,z,step=0):
        return s(point(x,.10),point(x,1.22),z,step)

    def flight(x,run,count,z,end):
        return [across(x+i*run,z+(end-z)*(i+1)/count,1) for i in range(count)]

    rows=[across(0,t.TOP),across(.70,t.TOP)]
    rows.extend(flight(t.HIGH_X,t.HIGH_RUN,t.HIGH_STEPS,t.TOP,t.DECK))
    rows.extend(across(x,t.DECK) for x in [4.55,6.2,8.0,9.37])
    rows.extend(flight(t.LOW_X,t.LOW_RUN,t.LOW_STEPS,t.DECK,t.YARD))
    # Round the return through the slab and fan out to the open yard.
    turn=[(13.59,.10,13.53,1.22),(13.92,.17,13.62,1.26),
                    (14.18,.35,13.71,1.35),(14.36,.65,13.77,1.46),
                    (14.43,1.02,13.78,1.63),(14.44,1.64,13.66,1.78),
                    (14.39,2.21,13.47,1.94),(14.16,2.67,13.17,2.05),
                    (13.66,3.03,12.75,2.20),(13.20,3.38,12.24,2.36),
                    (13.07,3.68,11.82,2.68),(13.03,4.08,11.58,3.25),
                    (13.01,4.73,11.40,4.15),(12.96,6.3,11.35,6.20),
                    (12.83,7.33,11.35,7.18),(12.69,8.18,11.38,7.78)]
    # Round only the yard edges. Preserve the last stair lip and
    # the floor guides across the two landings.
    for i,center in enumerate(turn):
        if i==0 or i==len(turn)-1:
            a,b,c,d=center
            rows.append(s(point(a,b),point(c,d),t.YARD))
            continue
        for other in (turn[i-1],turn[i+1]):
            a,b,c,d=[.72*x+.28*y for x,y in zip(center,other)]
            rows.append(s(point(a,b),point(c,d),t.YARD))
    stop=yard['nodes'][1]
    relocate(g,nodes,stop,rows[-1][:3])
    descent=dict(id='terrace-steps',kind='계단',layer=0)
    arm(descent,3,rows,stop)
    set_rows(descent,descent['rows'],'hill_terrace.stairs + CheckRoute apartment / yard turn estimated')
    rows=yard['rows'][:-9]
    for a,b,c,d,z in [(10.32,10.12,11.38,10.69,8.85),(10.67,9.39,11.83,9.99,8.80),
                      (11.06,8.60,12.32,9.16,8.74)]:
        rows.append(s(point(a,b),point(c,d),z))
    rows.append(reverse(descent['rows'][-1]))
    set_rows(yard,rows,'LN073 landing to HillTerrace west yard / DEM1 tie estimated')
    g.edges.extend([climb,descent])
