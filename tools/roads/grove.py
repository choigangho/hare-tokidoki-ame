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
    neck=[-2.75,183.012,-1.925,183.012]
    top=[-2.76,190.223,-1.965,190.223]
    fit(upper,neck,top)
    end=edges['road17:3']
    for r in end['rows']:
        if r[1]>194.8:break
        y=r[1]
        left=np.interp(y,[190.223,192.6,195.18],[-2.76,-2.79,-2.07])
        right=np.interp(y,[190.223,192.48,194.94],[-1.965,-2.04,-1.45])
        r[3:7]=[round(left,3),y,round(right,3),y]
    end.update(estimated=True,source='field: '+source)
    def flight(e,i,last,levels):
        p=np.array(ring[i]+ring[i+1])
        tail=[]
        for u,z in zip(np.linspace(.13,.88,e['steps']),levels,strict=True):
            q=p+u*(np.array(last[3:7])-p)
            tail.append(section(q[:2],q[2:],z,1))
        arm(e,i,tail+[last],e['nodes'][1])
    last=north['rows'][-1]
    last[3:7]=neck
    flight(north,0,last,[r[2] for r in north['rows'] if r[7]])
    lower=edges['road23:1']
    base=[-7.93,177.45,-7.09,177.22]
    fit(lower,edges['road23:0']['rows'][-1][3:7],base)
    last=reverse(lower['rows'][-1])
    west['nodes'].reverse()
    levels=[r[2] for r in west['rows'][:-1]][::-1]
    flight(west,4,last,levels[1:])
