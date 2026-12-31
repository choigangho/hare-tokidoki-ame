"""The closed GSI 2221 spur east of road17 has no road_cl trace."""
import numpy as np
from arcade_end import junction,reverse
from field import section
from flights import profile
from survey import terrain


def fork(g):
    edges={e['id']:e for e in g.edges}
    if 'road17:1' not in edges:
        return
    source='GSI 2221 grove / DEM1 profile (estimated)'
    north,west=edges['road17:1'],edges['road23:2']
    ring=[[-3.05,181.92],[-1.94,181.93],[-1.46,181.51],[-1.61,180.326],
          [-3.28,180.56],[-3.65,181.37]]
    arm=junction(g,(-2.79,181.473,54.708),ring,source)

    # The spur curves around a short, broad terminal apron. Keep paired
    # cuts at the survey bends rather than fitting a constant-width arc.
    spur=dict(id='grove:spur',kind='계단',steps=0,layer=0)
    g.edges.append(spur)
    cuts=np.array([ring[2]+ring[3],[-.82,180.96,-.63,180.19],
                   [.23,181.03,.55,180.27],[1.15,181.10,1.61,180.54],
                   [2.37,181.72,2.88,180.87],[3.36,182.23,4.06,181.99],
                   [4.09,183.09,5.08,182.98],[4.48,184.29,5.74,183.96],
                   [4.96,185.77,6.49,185.09],[5.17,186.42,6.90,185.70]])
    mid=(cuts[:,:2]+cuts[:,2:])/2
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    heights=terrain(*mid.T)
    heights[0]=54.708
    # Level off on the broad end before the DEM climbs into the bank.
    heights[-2:]=round(heights[-2],3)
    spur['steps']=round((heights[-1]-heights[0])/.16)
    rows=[]
    for d,z in profile(s,heights,0,s[-2],heights[0],heights[-1],np.ones(spur['steps']),.14):
        a,b,c,f=[np.interp(d,s,col) for col in cuts.T]
        rows.append(section((a,b),(c,f),z,1))
    rows.extend(section(q[:2],q[2:],heights[-1]) for q in cuts[-2:])
    arm(spur,2,rows,g.node(mid[-1],heights[-1])[0])

    # Retain the DEM heights and the original nodes along the through flight.
    # road17 has a duplicated western boundary in the tile, not a 2.8 m road.
    def fit(e,a,b):
        raw=e['rows']
        p=np.array([r[:2] for r in raw])
        t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
        for r,u in zip(raw,t/t[-1]):
            r[3:7]=np.round((1-u)*np.array(a)+u*np.array(b),3).tolist()
        e.update(estimated=True,keep_sections=True,source='field: '+source)

    upper=edges['road17:2']
    # Each GSI margin changes independently at the narrow landing
    # and again near y=187.3. Centre the walk on the actual cuts.
    def cut(y):
        left=np.interp(y,[181.92,183.15,187.32,192.6],[-3.05,-2.69,-2.73,-2.79])
        right=np.interp(y,[181.93,187.33,192.48],[-1.94,-1.87,-2.04])
        return np.round([left,y,right,y],3).tolist()
    for r in upper['rows']:
        r[3:7]=cut(r[1])
        r[0]=round((r[3]+r[5])*.5,3)
    upper.update(estimated=True,keep_sections=True,source='field: '+source)
    for index in (0,-1):
        v=upper['nodes'][index]
        old=next(k for k,item in g.nodes.items() if item[0]==v)
        new=tuple(upper['rows'][index][:2])
        assert new not in g.nodes or new==old
        g.nodes[new]=g.nodes.pop(old)
    end=edges['road17:3']
    for r in end['rows']:
        if r[1]>194.8:break
        y=r[1]
        left=np.interp(y,[190.223,192.6,195.18],[-2.76,-2.79,-2.07])
        right=np.interp(y,[190.223,192.48,194.94],[-1.965,-2.04,-1.45])
        r[3:7]=[round(left,3),y,round(right,3),y]
    end['rows'][-1]=reverse(upper['rows'][-1])
    end.update(estimated=True,source='field: '+source)
    def flight(e,i,last,levels):
        p=np.array(ring[i]+ring[i+1])
        tail=[]
        for u,z in zip(np.linspace(.13,.88,e['steps']),levels,strict=True):
            q=p+u*(np.array(last[3:7])-p)
            tail.append(section(q[:2],q[2:],z,1))
        arm(e,i,tail+[last],e['nodes'][1])
    last=upper['rows'][0].copy()
    flight(north,0,last,[r[2] for r in north['rows'] if r[7]])
    lower=edges['road23:1']
    base=[-7.93,177.45,-7.09,177.22]
    fit(lower,edges['road23:0']['rows'][-1][3:7],base)
    last=reverse(lower['rows'][-1])
    west['nodes'].reverse()
    levels=[r[2] for r in west['rows'][:-1]][::-1]
    flight(west,4,last,levels[1:])


def lower_spur(g):
    """The two copies of GSI 2201 trace the same narrow dead end."""
    upper=next((e for e in g.edges if e['id']=='road23:0'),None)
    if upper is None:return
    foot,top=upper['nodes']
    original=upper['rows']
    source='GSI 2201 west grove closed tip, DEM1 cross slope / landing and stairs estimated'
    ring=[[-21.66,166.192],[-20.98,165.317],[-20.64,164.90],
          [-20.72,164.40],[-22.04,164.417],[-22.745,165.181]]
    level=46.331
    arm=junction(g,(-21.812,165.315,level),ring,source)
    lower=dict(id='grove:foot',kind='계단',layer=0,steps=12)
    side=dict(id='grove:lower-spur',kind='계단',layer=0)
    g.edges.extend([lower,side])
    # Keep the through flight's original heights, making space for a
    # level turn instead of meeting a riser halfway up its side.
    def flight(i,targets,heights):
        # GSI 2201 turns at different positions along the two banks.
        # Keep the original spacing profile on each side of the landing.
        from shapely.geometry import LineString
        if i==0:
            banks=(LineString([ring[0],[-18.57,168.75],targets[17][3:5]]),
                   LineString([ring[1],[-18.56,167.52],targets[17][5:7]]))
            stop=17
        else:
            banks=(LineString([ring[4],[-22.35,164.29],[-25.42,161.30]]),
                   LineString([ring[5],[-26.03,162.03]]))
            stop=12
        lengths=np.linalg.norm(np.diff(np.array(targets[:stop+1])[:,:2],axis=0),axis=1)
        t=np.cumsum(lengths)/sum(lengths)
        for j,(target,z) in enumerate(zip(targets[1:],heights,strict=True)):
            if j<stop:
                a,b=[bank.interpolate(t[j],normalized=True).coords[0] for bank in banks]
                yield section(a,b,z,1)
            else:
                yield section(target[3:5],target[5:7],z,1)
    low=[reverse(r) for r in original[13:0:-1]]
    arm(lower,4,list(flight(4,low,[r[2] for r in original[11::-1]]))+[reverse(original[0])],foot)
    upper['steps']=35
    high=list(flight(0,original[12:-1],[r[2] for r in original[13:-1]]))
    arm(upper,0,high+[original[-1]],top)

    # At the B2240 corner the DEM changes by 2 m across two metres
    # laterally. Follow the longitudinal trend, not the higher bank.
    cuts=np.array([ring[2]+ring[3],[-18.53,164.70,-18.53,164.08],
                   [-13.3,164.297,-13.3,163.746],[-8.66,163.94,-8.66,163.45]])
    mid=(cuts[:,:2]+cuts[:,2:])/2
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(mid,axis=0),axis=1))]
    z=terrain(*mid.T)
    z[0]=level
    z[2:]=round(float(np.mean(z[2:])),3)
    side['steps']=round((z[2]-level)/.16)
    rows=[]
    for t,h in profile(s,z,0,s[2],level,z[2],np.ones(side['steps']),.28):
        a,b,c,d=[np.interp(t,s,col) for col in cuts.T]
        rows.append(section((a,b),(c,d),h,1))
    rows.extend(section(p[:2],p[2:],z[2]) for p in cuts[2:])
    arm(side,2,rows,g.node(mid[-1],z[2])[0])
