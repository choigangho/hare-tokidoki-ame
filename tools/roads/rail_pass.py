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
    top=junction(g,[346.15,179.92,13.16],
        [[344.55,178.60],[343.46,181.13],[344.93,181.92],[347.91,181.37],
         pos(1.18,-14.95),pos(-1.23,-14.95)],'N097 / GSI 2221 crest, margins estimated',[0,1,2,4])
    top(west,0,[r for r in west['rows'] if r[0]<344.15],west['nodes'][1])
    top(east,2,[reverse(r) for r in reversed(east['rows']) if r[1]>182.35],east['nodes'][0])
    # N097 h000/h045, N094 h000: flared foot at the gutter, then
    # parallel cheek walls. End on the upper sill west of B2511.
    north=add('N097-wall')
    origin=np.array([344.195,181.525])
    forward=np.array([-.474,.8805])
    across=np.array([.8805,.474])
    def wall(d,left,right,z,k=1):
        c=origin+forward*d
        return section(c-left*across,c+right*across,z,k)
    landing=[wall(.32,.737,.715,13.29),wall(.59,.685,.638,13.44),
             wall(.85,.644,.608,13.60)]
    # Above the drain, interpolate the obscured run to the DEM terrace.
    for i in range(1,21):
        u=i/20
        landing.append(wall(.85+4.82*u,.644-.056*u,.608-.115*u,13.60+3.39*u))
    landing.append(wall(6.53,.588,.493,16.99,0))
    top(north,1,landing,pin(landing[-1]))
    north.update(steps=23,source='field: N097/N094 north stair, DEM1 terrace. Count, rise, width and sill estimated')
    # N122: two groups below the top flight, with clear breaks at the
    # tree and at the post. Keep the west wall and east frontage separate.
    rows=[]
    for i,d in enumerate([-14.58,-14.23,-13.88,-13.53,-13.18,-12.83,-12.48,-12.13,
                           -11.78,-11.43,-11.08,-10.73,-10.38,-10.03,-9.68,-9.33,
                           -8.98,-8.63,-8.28,-7.93,-7.58,-7.23,-6.88,-6.53,
                           -6.18,-5.83,-5.48,-5.13],1):
        # A flat tread group is inserted below the upper wall.
        d+=.69 if i>17 else 0
        l=np.interp(d,[-15,-10,-5,-3],[1.18,1.26,1.10,1.05])
        r=np.interp(d,[-15,-10,-5,-3],[-1.23,-1.16,-1.07,-1.03])
        rows.append(stair(d,13.16-i*.165,l,r))
        if i==17:rows.append(stair(d+.69,rows[-1][2],l,r,0))
    seam=stair(-3.33,8.54,1.05,-1.03,0)
    top(high,4,rows+[seam],pin(seam))
    high['steps']=28
    high['source']='field: N122 upper stair / GSI 2221, count estimated'
    h=7.18
    foot=junction(g,pos(0,.72)+[h],[pos(-.98,0),pos(.97,0),pos(.76,1.43),
        pos(-.62,1.43),pos(-1.07,1.34),pos(-1.07,.04)],
        'N124 / GSI 2221 terminus, rail-side landing estimated')
    rows=[]
    for i,d in enumerate([-.31,-.62,-.94,-1.26,-1.59,-1.93,-2.27,-2.61],1):
        rows.append(stair(d,h+i*.17,-.98+i*.006,.97+i*.01))
    foot(low,0,rows+[reverse(seam)],pin(seam))
    low['steps']=8
    # N124 h315 shows a small separate stair between two walls on
    # the right of the level house path. The view stops in vegetation.
    yard=junction(g,pos(-2.93,.70)+[7.15],
          [pos(-3.64,1.40),pos(-3.64,.01),pos(-3.50,.01),pos(-2.36,.01),
           pos(-2.21,.01),pos(-2.21,1.40)],'N124 h315 house path, side opening estimated')
    walk=[section(pos(s,d+w),pos(s,d-w),z) for s,d,w,z in
          [(-4.9,.68,.69,7.12),(-6.4,.54,.67,7.10),(-7.5,.25,.66,7.11),
           (-8.4,-.16,.65,7.15),(-9.26,-.68,.64,7.19),(-10.10,-1.08,.62,7.22)]]
    yard(house,0,walk,pin(walk[-1]))
    house.update(steps=0,kind='골목',source='field: N124 h315 / N122 h270 level path to B2514, threshold estimated')
    short=add('railpass:west')
    back=add('railpass:apron')
    short_end=section(pos(-1.65,.03),pos(-1.65,1.37),7.16)
    yard(back,4,[short_end],pin(short_end))
    foot(short,4,[reverse(short_end)],pin(short_end))
    short['kind']=back['kind']='골목'
    steps=[stair(-.27,7.30,-3.49,-2.37),stair(-.56,7.46,-3.48,-2.39),
           stair(-.84,7.62,-3.46,-2.41),stair(-1.35,7.62,-3.45,-2.42,0)]
    entry=add('railpass:yard')
    yard(entry,2,steps,pin(steps[-1]))
    entry.update(steps=3,source='field: N124 h315 visible wall steps only, depth and rise estimated')

    # The north steps run *along* the tracks after the short descent.
    # Angled bottom treads in N135 h000 turn south below the girder.
    down=add('railpass:n')
    # The lip is about 0.71 of the width across the opposite stair
    # when projected to the same plane (N124, downward view).
    rows=[stair(d,h-.185*i,.76,-.62) for i,d in enumerate(
        [1.64,1.85,2.06,2.27,2.48,2.69,2.90],1)]
    rows.append(section(pos(.78,2.99),pos(-.58,3.68),5.885))
    rows.append(section(pos(.90,3.02),pos(-.31,4.27),5.885))
    rows.append(section(pos(1.06,2.98),pos(1.06,4.31),5.885))
    for i in range(1,17):
        s=1.06+i*.212
        rows.append(section(pos(s,2.98),pos(s,4.31),5.885-.185*i,1))
    rows.extend([section(pos(5.07,3.04),pos(4.52,4.34),2.74,1),
                 section(pos(5.59,3.55),pos(4.56,4.41),2.55,1),
                 stair(4.68,2.36,5.81,4.57),stair(4.99,2.36,5.81,4.57,0)])
    foot(down,2,rows,pin(rows[-1]))
    down['steps']=26
    down['source']='field: N124 / N121 folded descent and N135 angled treads, levels estimated'
    tunnel=add('railpass:under',-1)
    run=[rows[-1]]+[stair(d,2.36,5.81-shift,4.57-shift,0)
                    for d,shift in [(6,.17),(8,.55),(10,.92),(11.10,1.10)]]
    tunnel.update(kind='지하도',rows=run,nodes=[pin(run[0]),pin(run[-1])],keep_sections=True,
                  source='field: N121 N135 N140 under both tracks / invert estimated',estimated=True)
    # Split the existing north kerb at the opening opposite the crosswalk.
    avenue=by['road73:rail']
    ring=avenue['junction']
    ring[2:2]=[pos(3.47,14.506),pos(4.71,14.506)]
    avenue['open_sides']=[0,2,4,6]
    by['road88']['mouth']=4
    by['road89:0']['mouth']=6
    south=junction(g,avenue['rows'][0][:3],ring,'N135 south steps / N166 crossing, rise estimated')
    up=add('railpass:s')
    climb=[stair(d,4.678-i*2.318/13,3.47,4.71) for i,d in enumerate(
        [14.17,13.94,13.71,13.48,13.25,13.02,12.79,12.56,12.33,12.10,11.87,11.64,11.41],1)]
    south(up,2,climb+[reverse(run[-1])],pin(run[-1]))
    up['steps']=13
