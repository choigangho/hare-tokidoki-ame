"""N118 stone corner and the two landings beyond the N073 fence."""
import numpy as np
from scipy.interpolate import CubicHermiteSpline
from arcade_end import junction,reverse
from east_switchback import relocate
from east_passage import cap
from field import section as s
from west_turn import set_rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'upper-lane' not in by:return
    road,stairs,lane,school,short,high,spur=[by[k] for k in
        ('LN048','upper-lane','LN112','LN062','LN050','LN033','LN078')]
    fence,stone=lane['nodes']
    fork=short['nodes'][1]
    relocate(g,nodes,stone,[319.62,169.13,16.31])
    relocate(g,nodes,fence,[311.48,190.17,19.79])
    relocate(g,nodes,fork,[311.07,195.55,20.132])
    src='N118/109/105 + gable_lane levels, stone corner estimated'
    # N118 h000. Keep the apron level up to the inside of the rounded
    # wall. The south exit curls around B2505 above the last riser.
    ring=[[318.61,170.84],[320.97,170.84],[321.07,170.60],[321.25,170.53],
          [321.48,170.55],[321.59,167.93],[320.63,167.49],[320.12,167.26],
          [318.84,167.26],[318.80,167.45],[318.69,167.62],[318.54,167.80],
          [318.43,168.04],[318.40,168.30],[318.45,169.18]]
    north=junction(g,nodes[stone],ring,src,[0,4,7])
    approach=[s([318.62,171.16],[320.90,171.21],16.36),
              s([318.58,171.60],[320.88,171.70],16.41)]
    north(lane,0,approach+[reverse(r) for r in lane['rows'][7:59][::-1]],fence)
    # Keep the N118 lip flat. N109 to N105 has a measurable climb
    # (about 18 percent), distinct from the flat apron below.
    profile=CubicHermiteSpline(
        [170.84,172.10,173.60,175.24,176.726],
        [16.31,16.42,16.703,17.014,17.395],
        [0,.158,.189,.201,.26])
    for row in lane['rows'][1:]:
        if row[1]>=176.726:break
        row[2]=round(float(profile(row[1])),3)
        row[:2]=[round((row[k]+row[k+2])/2,3) for k in (3,4)]
    rows=road['rows'][:57]
    # Ease into the downhill profile without a lip across LN048.
    for i,row in enumerate(rows[36:]):
        t=(i+1)/21
        row[2]=round(row[2]+.133*t*t*(3-2*t),3)
    for row in rows[50:]:
        row[:2]=[round((row[k]+row[k+2])/2,3) for k in (3,4)]
    cap(nodes,road,ring,4,rows)
    rows=stairs['rows'][:-3]+[
        s([318.10,165.95],[318.61,164.97],16.22),
        s([318.41,166.14],[318.99,165.18],16.22),
        s([318.62,166.33],[319.36,165.44],16.23),
        s([318.74,166.53],[319.69,165.77],16.25),
        s([318.81,166.75],[319.94,166.20],16.27),
        s([318.84,166.99],[320.08,166.71],16.29)]
    cap(nodes,stairs,ring,7,rows)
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
    set_rows(road,rows,'N097 south stair and north ramp + GSI 2221 / N118 crest, heights estimated')
    road.update(kind='계단',paved_strip=dict(first=2,last=9,side='right',fractions=ramp))
    set_rows(stairs,stairs['rows'],'upper_lane.py + N118 / turning landing estimated')

    # N073 h045 and h270: the fenced return on the west is opposite
    # the continuous outer wall. Keep the GSI break at the fence.
    ring=[[310.30,191.13],[312.90,191.13],[313.20,189.57],[310.95,189.27],
          [310.46,189.17],[310.14,190.70],[310.27,190.84]]
    cap(nodes,lane,ring,2,lane['rows']+[
        s([311.45,187.55],[313.62,188.49],19.36),
        s([311.29,188.09],[313.48,188.93],19.51),
        s([311.11,188.71],[313.34,189.27],19.67)])
    set_rows(lane,lane['rows'],src+' / N073 fence tie / N109-N105 stereo grade estimated')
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
        (314.607,164.384,315.164,163.248,14.548,0.42872),
        (314.937,164.512,315.485,163.393,14.727,0.43839),
        (315.267,164.629,315.811,163.519,14.899,0.45958),
        (315.614,164.736,316.158,163.626,15.069,0.52090),
        (315.991,164.856,316.527,163.763,15.234,0.57685),
        (316.377,165.017,316.916,163.918,15.395,0.60797),
        (316.796,165.183,317.329,164.095,15.551,0.64279),
        (317.237,165.364,317.755,164.307,15.706,0.68003),
        (317.668,165.561,318.171,164.536,15.865,0.70254),
        (318.092,165.768,318.561,164.812,16.038,0.69921),
        (318.516,165.983,318.947,165.104,16.219,0.69219),
    ]
    run=[band(22.14,.49,-.715,t.TOP),band(22.58,.533,-.752,t.TOP)]
    run.extend(s((x,y),(u,v),z,1) for x,y,u,v,z,_ in cuts)
    run.extend([s((318.638,166.098),(319.132,165.403),16.22),
                s((318.711,166.253),(319.372,165.591),16.23),
                s((318.764,166.471),(319.65,165.847),16.25)]+route[-4:])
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
