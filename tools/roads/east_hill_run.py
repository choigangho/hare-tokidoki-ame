"""Four stone flights and their side entrances between 637,488 and 693,450."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from arcade_end import junction
from field import section as s


def noses(left,right,start,finish,marks):
    # Stations are distances along each margin as fractions of its own
    # length. Count knots follow the surveyed profile, not the OSM vertices.
    def edge(points):
        a=np.array(points)
        length=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a,axis=0),axis=1))]
        return lambda t:[np.interp(t*length[-1],length,c) for c in a.T]
    l,r=edge(left),edge(right)
    index,progress=np.array(marks).T
    station=PchipInterpolator(index,progress)
    n=int(index[-1])
    rows=[]
    for i,t in enumerate(station(np.arange(1,n+1)),1):
        p=s(l(t),r(t),start+(finish-start)*i/n,1)
        p[8]=0
        rows.append(p)
    rows.append(s(l(.984),r(.984),finish))
    return rows


def fit(g,nodes):
    by={e['id']:e for e in g.edges}
    if 'osm_403817508.0:1' not in by:return
    source='GSI 2221 / RDCL stone steps / DEM1 estimated treads'
    incoming,short=[by[f'osm_123167321.0:{i}'] for i in (3,4)]
    lane=by['osm_234829116.0:1']
    north=by['osm_403817509.0']
    first,middle,last=[by[f'osm_403817508.0:{i}'] for i in range(3)]
    spur=by['osm_403822732.0:0']
    south=by['osm_403822729.0:0']
    exit_path=by['osm_234829115.0:2']
    a,b=short['nodes']
    c,d=middle['nodes']
    def cap(e,ring,i,tail):
        x,y,z=nodes[e['nodes'][1]]
        l,r=np.array(ring[i+1]),np.array(ring[i])
        t=.32*(r-l)/np.linalg.norm(r-l)
        e.update(rows=tail+[s(l,r,z),s([x,y]-t,[x,y]+t,z)],shared_end=True,
                 end_mouth=i,estimated=True,keep_sections=True)
    # Keep a landing at each of the side entrances, including the two
    # less than nine metres apart at the top.
    # The DEM shelf at the south mouth is above the east exit. Split
    # the former flat polygon at the east edge of the shelf.
    from east_switchback import relocate
    relocate(g,nodes,a,[635.44,488.35,38.499])
    exit_l,exit_r=[638.28,488.49],[636.921,486.199]
    court=[[639.07,487.97],[637.34,484.347],[636.937,484.604],exit_r,exit_l]
    def place(x,y,z):
        i=g.node([x,y],z)[0]
        assert i==len(nodes)
        nodes.append([x,y,z])
        return i
    low=place(638.10,486.91,37.699)
    stop=place(633.600,485.430,39.309)
    high=[[636.54,489.672],[636.14,486.637],[636.053,486.682],[634.563,487.648],
          [634.05,487.91],[635.68,490.25]]
    upper=[[646.461,481.755],[644.881,479.530],[641.13,481.93],[642.29,485.81],
           [642.351,485.764],[644.824,485.053]]
    bend=[[662.086,473.077],[660.86,470.75],[657.55,472.42],[658.867,474.394],
          [659.14,474.91],[662.34,473.63]]
    lower=[[680.194,462.828],[679.485,459.752],[679.16,459.38],[677.96,460.57],
           [677.11,461.21],[678.82,463.61]]
    incoming['rows'][-2]=s([635.31,490.49],[633.78,488.04],37.864,1)
    lane['rows'][1]=s([603.47,460.11],[603.66,458.84],41.91,1)
    lane['rows'].insert(1,s([602.09,460.0],[602.22,458.69],42.065))

    incoming['rows'].insert(-1,s([635.53,490.35],[633.94,487.96],37.864))
    cap(incoming,high,4,incoming['rows'][:-1])
    # The return in 2221 is a blind stair, not the long southern lane.
    blind=dict(id='back:blind',kind='계단',layer=0,steps=5)
    link=dict(id='back:drop',kind='계단',layer=0,steps=5)
    g.edges.extend([blind,link])
    lip=[[634.221,484.945],[632.978,485.914]]
    tail=noses([high[2],lip[0]],[high[3],lip[1]],nodes[a][2],nodes[stop][2],
               [(1,.16),(3,.43),(5,.72)])[:-1]
    junction(g,nodes[a],high,"GSI 2221 blind end / DEM1 estimated stairs")(blind,2,tail+[s(*lip,nodes[stop][2])],stop)
    lane['nodes'][1]=low
    cap(lane,court,2,lane['rows'][:-1])

    def run(e,n,ring,tail):
        junction(g,nodes[n],ring,source)(e,0,tail,e['nodes'][1])
    throat=noses([high[0],exit_l],[high[1],exit_r],nodes[a][2],nodes[low][2],
                 [(1,.10),(5,.87)])[:-1]

    junction(g,nodes[a],high,source)(link,0,throat,low)
    cap(link,court,3,link['rows'])
    run(short,low,court,noses([court[0],upper[3]],[court[1],upper[2]],nodes[low][2],nodes[b][2],
                            [(1,.034),(5,.24),(11,.545),(18,.94)]))
    short["open_sides"]=[0,2,3]
    cap(short,upper,2,short['rows'])
    run(first,b,upper,noses([upper[0],[650.559,478.974],bend[3]],
                            [upper[1],[648.978,476.748],bend[2]],nodes[b][2],nodes[c][2],
                            [(1,.045),(6,.12),(16,.295),(25,.52),(28,.70),(36,.88),(40,.958)]))
    cap(first,bend,2,first['rows'])
    run(middle,c,bend,noses([bend[0],lower[5]],[bend[1],[664.719,468.808],[675.015,462.775],lower[4]],
                            nodes[c][2],nodes[d][2],
                            [(1,.048),(4,.232),(10,.342),(16,.44),(21,.572),(25,.942)]))
    cap(middle,lower,4,middle['rows'])
    # The two edges turn at different stations before the flatter
    # southeast continuation. Share its entire section across the seam.
    lip=s([693.50,451.175],[691.70,448.705],nodes[last['nodes'][1]][2])
    run(last,d,lower,noses([lower[0],[684.917,459.194],lip[3:5]],
                           [lower[1],[684.457,455.875],lip[5:7]],nodes[d][2],lip[2],
                           [(1,.09),(5,.225),(17,.445),(23,.57),(26,.704),(33,.884),(36,.954)])+[lip])
    # Restore the break on the house side before the landing. Keep the
    # existing tread stations and blend only the last steps into the lip.
    paired=[]
    for i,row in enumerate(last['rows']):
        x,y,z,lx,ly,rx,ry,step,_=row
        if not step or rx<684.457:continue
        left=np.interp(lx,[684.917,694.127],[459.194,450.818])
        right=np.interp(rx,[684.457,690.936,701.72],[455.875,449.313,443.777])
        weight=min(1,(lip[0]-x)/.85)
        last['rows'][i]=s([lx,ly+weight*(left-ly)],[rx,ry+weight*(right-ry)],z,step)
        if weight==1:paired.append(last['rows'][i])
    g.mark_paired_margins(paired)
    exit_path['rows']=exit_path['rows'][:-9]+[
        s([694.99,447.23],[695.94,449.49],18.616,1),
        s([694.63,447.42],[695.58,449.71],18.616),
        s([693.07,448.22],[694.60,450.38],18.616),
        lip[:3]+lip[5:7]+lip[3:5]+[0,1]]
    # The north bank indents by the shelf at x705. Walk straight
    # across this recess to the last riser rather than following it.
    bank=exit_path['rows']
    axis=next(r[:2] for r in bank if r[0]<711)
    delta=np.subtract(bank[-4][:2],axis)
    for r in bank[:-4]:
        if r[0]>=axis[0]:continue
        across=np.subtract(r[5:7],r[3:5])
        t,u=np.linalg.solve(np.column_stack([delta,-across]),np.subtract(r[3:5],axis))
        assert 0<t<1 and .15<u<.85
        r[:2]=np.round(axis+t*delta,3).tolist()
    # The GSI north lane is not marked as stairs. The nine old
    # risers at 4–6 m intervals were a result of end-to-end relief.
    z=PchipInterpolator([485,489,496,502,511,522,530,536.7],
                         [34.839,35.31,35.80,36.09,36.23,36.52,36.74,36.334])
    tail=[s([642.31,489.95],[643.911,489.953],float(z(489.95))),
          s([642.25,495.705],[643.721,496.579],float(z(496.1)))]
    for r in north['rows'][4:]:
        r[2]=round(float(z(r[1])),3)
        r[7]=0
        tail.append(r)
    junction(g,nodes[b],upper,source)(north,4,tail,north['nodes'][1])
    north['kind']='골목'
    side=noses([bend[4],[661.407,479.207]],[bend[5],[664.137,477.517]],
               nodes[c][2],27.055,[(1,.30),(4,.59),(8,.93)])
    side.extend([s([661.407,479.207],[664.137,477.517],27.055),
                 s([665.226,479.614],[666.35,478.153],27.055)])
    junction(g,nodes[c],bend,source)(spur,4,side+spur['rows'][10:],spur['nodes'][1])
    junction(g,nodes[d],lower,source)(south,2,south['rows'][6:],south['nodes'][1])
    for e in (incoming,lane,short,first,middle,last,exit_path,spur,north,south):
        e['steps']=sum(r[7] for r in e['rows'])
        if e is north or e is spur:
            e['source']='field: GSI 2221 / DEM1 estimated grade and transitions'
        elif e is incoming or e is lane or e is exit_path or e is south:
            e['source']+=' / GSI 2221 landing fit'
        else:
            e['source']='field: '+source
        for k in ('rounded_corners','measured_sections','survey_sections','fan_adjusted'):
            e.pop(k,None)


def south_bend(edges):
    """Follow 2221 through the dip at x621 and into the upper court."""
    lane=next((e for e in edges if e['id']=='osm_234829116.0:1'),None)
    if not lane:return
    rows=lane['rows']
    i=next(i for i,r in enumerate(rows) if r[:2]==[615.61,468.05])
    j=next(i for i,r in enumerate(rows) if r[:2]==[626.758,474.278])
    # Outer bank swings south first. The DEM drops below 38.1 beside
    # EPB_0100 but recovers 1.2 m in two samples. Keep the landing.
    turn=[
        s([617.18,470.34],[617.86,469.066],40.26),
        s([617.841,470.907],[618.19,468.945],40.26),
        s([618.28,470.67],[618.57,468.806],40.10,1),
        s([618.89,470.35],[619.12,468.605],39.94,1),
        s([619.68,469.93],[619.87,468.33],39.78,1),
        s([620.568,469.462],[620.73,468.016],39.62,1),
        s([621.09,469.467],[621.449,467.753],39.573),
        s([622.32,469.48],[623.34,468.165],39.573),
        s([622.788,469.485],[624.402,468.397],39.573),
        s([623.74,470.27],[625.624,469.514],39.573),
        s([624.744,471.101],[626.22,470.309],39.573)]
    # The crossfall in the raster comes from the adjacent wall. At
    # y=476,479,481 the midsurface is close to 38.2, not the bank at 39.
    for u,z in [(0.10,39.41),(.17,39.25),(.23,39.09),(.28,38.93),
                (.326,38.77),(.374,38.61),(.43,38.45),(.505,38.29),
                (.61,38.13),(.78,37.98),(.93,37.84)]:
        a=np.array([624.744,471.101])+u*np.array([12.177,15.098])
        b=np.array([626.22,470.309])+u*np.array([10.717,14.295])
        turn.append(s(a,b,z,1))
    turn.append(s([636.54,485.727],[636.602,484.157],rows[-1][2],1))
    lane['rows']=rows[:i+1]+turn+rows[-2:]
    lane['steps']=sum(r[7] for r in lane['rows'])
    lane['source']+=' / 2221 south bend, DEM1 wall filtered'
