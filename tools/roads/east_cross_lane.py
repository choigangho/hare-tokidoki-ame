"""Cross lane between the two houses and the descending east path."""
import numpy as np
from arcade_end import junction
from east_hill_run import noses
from east_switchback import relocate
from field import section as s


def garden_turn(rows):
    """Round the two distinct 2221 corners, keeping both surveyed approaches."""
    cuts=np.asarray(rows)
    start=np.argmin(np.linalg.norm(cuts[:,:2]-[722.585,522.047],axis=1))
    stop=np.argmin(np.linalg.norm(cuts[:,:2]-[721.439,523.949],axis=1))
    assert start<stop and np.allclose(cuts[[start,stop],:2],[[722.585,522.047],[721.439,523.949]],atol=.01)
    # Two straight 2221 runs between the east mouth and the west bend.
    # Keep the mapped taper and the existing longitudinal height samples.
    for i in range(2,start):
        t=(cuts[i,0]-cuts[1,0])/(cuts[start,0]-cuts[1,0])
        a,b=(cuts[1,3:7]+t*(cuts[start,3:7]-cuts[1,3:7])).reshape(2,2)
        rows[i]=s(a,b,cuts[i,2])
    # Keep distinct tangencies on the broad approach and narrow exit.
    # Round only the tips. Imagery does not resolve the exact radii.
    def bank(col,tip,enter,leave):
        a=cuts[start,col:col+2]
        b=cuts[stop,col:col+2]
        p=a+enter*(tip-a)
        q=b+leave*(tip-b)
        t=np.linspace(0,1,15)[:,None]
        arc=(1-t)**2*p+2*t*(1-t)*tip+t*t*q
        return np.vstack([np.linspace(a,p,4,endpoint=False),arc,np.linspace(q,b,7)[1:]])
    left=bank(3,[720.044,521.170],.65,.52)
    right=bank(5,[721.625,523.273],.64,.44)
    mid=(left+right)/2
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    run=np.r_[0,np.cumsum(np.linalg.norm(np.diff(right,axis=0),axis=1))]
    z=np.interp(run,[0,run[-1]],cuts[[start,stop],2])
    t=dist/dist[-1]
    offset=cuts[[start,stop],:2]-mid[[0,-1]]
    mid+=offset[0]+(offset[1]-offset[0])*(t*t*(3-2*t))[:,None]
    arc=[s(a,b,h,center=c) for a,b,h,c in zip(left,right,z,mid,strict=True)]
    return rows[:start+1]+arc[1:-1]+rows[stop:]


def west_mouth(rows):
    """The 2201 south margin indents before the lane opens at the fork."""
    assert np.allclose(rows[-4][5:7],[717.816,546.187])
    from east_elbows import follow_bend
    for i in range(89,len(rows)-4):
        r=rows[i]
        x=r[5]
        y=np.interp(x,[709.417,714.97,717.816],[547.574,547.14,546.187])
        # Round the short transition on the approach to the narrow tip.
        y-=.035*max(0,1-abs(x-714.97)/.5)
        rows[i]=s(r[3:5],[x,y],r[2])
    follow_bend(rows[84:94])
    follow_bend(rows[-8:])


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'return:lane' not in by:return
    west=by['osm_1463675969.0']
    south,link=[by[f'osm_403822731.0:{i}'] for i in (1,2)]
    bank,descent,east=[by[f'osm_308828080.0:{i}'] for i in (1,2,3)]
    north=by['osm_599997419.0']
    a,b=link['nodes']
    c=descent['nodes'][1]
    relocate(g,nodes,b,[724.76,557.78,16.20])
    relocate(g,nodes,c,[754.98,549.41,11.32])
    source='field: GSI 2201 / RDCL bends / DEM1 estimated cross lane'
    lower=[[721.145,546.221],[722.86,546.42],[722.73,543.79],[720.798,543.885],
           [719.58,544.82],[720.04,546.58]]
    upper=[[726.56,558.08],[726.47,556.18],[725.85,556.334],[723.29,556.38],
           [723.03,557.15],[723.69,559.38]]
    toe=[[756.75,549.162],[756.276,547.316],[754.556,546.685],[752.34,547.64],
         [753.041,550.106],[753.535,550.111],[753.525,551.093],[753.506,552.934],
         [753.51,553.24],[756.38,553.17],[756.375,549.649]]
    def cap(e,ring,i,tail):
        x,y,z=nodes[e['nodes'][1]]
        l,r=ring[i+1],ring[i]
        guide=s([x+.11*(l[0]-r[0]),y+.11*(l[1]-r[1])],
                [x+.11*(r[0]-l[0]),y+.11*(r[1]-l[1])],z)
        e.update(rows=tail+[s(l,r,z),guide],shared_end=True,end_mouth=i,
                 keep_sections=True,estimated=True)

    # Each approach ends at the edge of the common floor. South has
    # a small reverse curve where the walk clears EPB_0113.
    cap(south,lower,2,[r for r in south['rows'] if r[1]<541.65]+[
        s([721.04,542.78],[722.91,542.69],15.83)])
    cap(west,lower,4,[r for r in west['rows'] if r[0]<717.5]+[
        s([718.16,547.20],[717.816,546.187],15.84),
        s([719.14,546.87],[718.80,545.43],15.83)])
    west_mouth(west['rows'])
    junction(g,nodes[a],lower,source)(link,0,[
        s([721.67,548.04],[723.26,548.04],16.03),
        s([722.574,551.145],[724.289,552.268],16.16),
        s([722.90,553.53],[724.96,554.02],16.18),
        s([723.19,555.68],[725.55,555.55],16.18)],b)
    cap(link,upper,2,link['rows'])
    cap(bank,upper,4,[r for r in bank['rows'] if r[0]<720.8]+[
        s([722.47,559.74],[721.92,557.50],16.38),
        s([723.25,559.51],[722.70,557.25],16.25)])

    # No stair mark in RDCL. The first 10 m lose only about 0.75 m.
    # Between the two offsets at 735 and 743 the DEM falls much faster.
    tail=[s([728.75,557.39],[728.50,555.69],15.87),
          s([732.47,556.23],[732.19,554.80],15.66),
          s([734.92,555.46],[734.61,554.22],15.50),
          s([735.23,555.41],[734.89,554.19],15.48),
          s([735.44,555.50],[735.09,554.26],15.47),
          s([735.77,555.82],[735.32,554.39],15.47),
          s([736.08,555.89],[735.57,554.41],15.47)]
    tail+=noses([tail[-1][3:5],[743.378,554.549]],
                [tail[-1][5:7],[742.899,553.194]],15.47,13.59,
                [(1,.085),(3,.29),(8,.635),(12,.942)])
    tail+=[s([743.378,554.549],[742.899,553.194],13.59),
           s([743.83,554.34],[743.03,552.68],13.59)]
    tail+=noses([tail[-1][3:5],toe[4]],[tail[-1][5:7],[751.212,548.123],toe[3]],13.59,11.32,
                [(1,.065),(5,.27),(8,.54),(12,.843),(14,.958)])
    junction(g,nodes[b],upper,source)(descent,0,tail,c)
    cap(descent,toe,3,descent['rows'])
    cap(north,toe,8,[r for r in north['rows'] if r[1]>554])
    bottom=junction(g,nodes[c],toe,source,[0,3,6,8])
    bottom(east,0,[s([759.4,548.70],[759.03,547.03],11.12),
                   s([762.062,548.234],[761.78,546.75],11.09)]+
           [r for r in east['rows'] if r[0]>763.6 or r[1]<544],east['nodes'][1])
    # The small 2221 outline closes before the lot; no connection north.
    tip=[751.471,552.975,11.94]
    stop=g.node(tip[:2],tip[2])[0]
    assert stop==len(nodes)
    nodes.append(tip)
    spur=dict(id='cross:porch',kind='계단',layer=0)
    g.edges.append(spur)
    tail=noses([toe[6],[751.294,552.175]],[toe[7],[751.648,553.774]],11.32,11.94,
               [(1,.15),(2,.38),(4,.84)])
    bottom(spur,6,tail+[s([751.294,552.175],[751.648,553.774],11.94)],stop)
    for e in (south,west,bank,link,descent,east,north,spur):
        e.update(steps=sum(r[7] for r in e['rows']),estimated=True,keep_sections=True)
        if e is spur:e['source']='field: GSI 2221 / DEM1 estimated closed entrance'
        elif any(e is original for original in (south,north,bank,west)):e['source']+=' / GSI 2201 approach'
        for key in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            e.pop(key,None)

    # At the garden lane two entrances are only three metres apart.
    access=by['osm_403822731.0:0']
    across,below=[by[f'osm_679798406.0:{i}'] for i in (0,1)]
    walk=by['osm_680495524.0']
    j,k=across['nodes']
    relocate(g,nodes,j,[736.941,520.729,15.44])
    def add(p):
        n=g.node(p[:2],p[2])[0]
        assert n==len(nodes)
        nodes.append(p)
        return n
    h=add([739.95,520.35,15.41])
    # EPB_1045 overlaps the GSI tip. Keep its footprint and stop short.
    door=add([740.30,530.51,15.90])
    left=[[735.23,519.65],[735.67,521.94],[738.11,521.81],[738.01,519.24],
          [737.43,518.77],[735.45,519.11]]
    upper=[[739.10,519.18],[739.19,521.76],[739.52,521.737],[740.385,521.623],
           [740.88,521.59],[740.94,519.08]]
    lower=[[735.90,513.01],[735.42,511.18],[735.24,511.13],[733.23,511.55],
           [733.87,513.73],[735.83,513.22]]
    src='field: GSI 2221 / DEM1 garden lane, entrances estimated'
    between=dict(id='cross:garden',layer=0,kind='골목',steps=0)
    lane=dict(id='cross:door',layer=0,kind='골목',steps=0)
    g.edges.extend([between,lane])
    access['nodes'][1]=h
    cap(access,upper,4,[r for r in access['rows'] if r[0]>741.36])
    tee=junction(g,nodes[h],upper,src)
    tee(between,0,[],j)
    cap(between,left,2,between['rows'])
    tee(lane,2,[s([740.18,524.99],[741.17,524.93],15.57),
                s([741.08,529.45],[742.25,529.51],15.67),
                s([741.164,529.855],[742.394,530.113],15.80),
                s([740.89,529.94],[741.26,530.45],15.84),
                s([740.22,530.20],[740.38,530.82],15.90)],door)
    fork=junction(g,nodes[j],left,src)
    fork(south,0,[r for r in south['rows'] if r[0]<734.87],a)
    south['rows']=garden_turn(south['rows'])
    south['source']+=' / GSI 2221 garden return, radius estimated'
    fork(across,4,[s([736.86,516.78],[734.89,517.21],15.47),
                   s([736.23,514.61],[734.24,514.97],15.48)],k)
    cap(across,lower,4,across['rows'])
    elbow=junction(g,nodes[k],lower,src)
    elbow(below,2,below['rows'][4:],below['nodes'][1])
    # Only OSM traces the eastern spur. The abrupt drop occurs near
    # x=744, not at the fork. Its width and the six steps are estimates.
    tail=[s([740.11,512.18],[739.76,510.31],15.51),
          s([742.75,511.63],[742.38,509.77],15.51)]
    tail+=noses([tail[-1][3:5],[746.76,510.84]],[tail[-1][5:7],[746.39,508.97]],
                15.51,14.55,[(1,.29),(4,.65),(6,.88)])
    elbow(walk,0,tail+[walk['rows'][-1]],walk['nodes'][1])
    for row in walk['rows']:
        row[8]=1  # No pair of GSI edges on this OSM spur.
    walk.update(kind='계단',steps=sum(r[7] for r in walk['rows']),source='field: OSM 680495524 / estimated width and DEM1 steps')
    access['source']+=' / GSI 2221 turn'
    south['source']+=' / GSI 2201 south approach'
    for e in (access,south):
        for key in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            e.pop(key,None)
