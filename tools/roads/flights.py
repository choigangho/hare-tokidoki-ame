"""Longitudinal profiles in metres. A run starts and ends on a level tread."""
import numpy as np
from survey import world

lanes={l['id']:l['segs'] for l in world['lanes']}

def stations(key,length,lo,hi):
    """(start, end, target height, nosing weights or None for pavement)."""
    def widths(i):
        return np.diff(lanes[key.split(':')[0]][i]['edges_t'])
    if key=='LN004':
        # ShrineBack landing at y=256.9. The twelve short lower steps start
        # at ShrineCorner.FOOT. There is a gently sloping lane between them.
        return [(0,8.42,26.43,widths(0)),(8.42,length-3.65,25.93,None),
                (length-3.65,length,hi,np.ones(12))]
    if key=='LN028':
        return [(0,2.04,31.70,None),(2.04,8.66,34.76,widths(1)),
                (8.66,11.72,35.36,None),(11.72,length,hi,widths(3))]
    if key=='LN047':
        return [(0,9.65,50.41,widths(0)),(9.65,15.20,51.53,None),
                (15.20,length,hi,widths(2))]
    if key.startswith('LN087:'):
        # The graph splits this descent at a side path halfway down.
        seg=lanes['LN087'][1]
        w=widths(1)
        split=int(np.argmin(abs(np.array(seg['edges_t'])-19.59)))
        if key.endswith(':0'):
            return [(0,5.09,62.82,None),(5.09,length,hi,w[:split])]
        return [(0,length,hi,w[split:])]

def profile(s,z,start,end,lo,hi,weights,margin):
    """Use the smooth, local grade only where supported by multiple DEM samples.
    Conserve total rise, assigning most grade variation to tread length.
    """
    count=len(weights)
    distance=end-start-2*margin
    u=np.r_[0,np.cumsum(weights)]/sum(weights)
    if count>=4 and distance>3 and abs(hi-lo)>.5:
        grid=np.linspace(start,end,max(9,int((end-start)*3)))
        trend=np.interp(grid,s,z)
        grade=np.gradient(trend,grid)/((hi-lo)/(end-start))
        grade=np.clip(grade,.55,1.45)
        density=1+.55*(grade-1)
        cum=np.r_[0,np.cumsum(density[1:]+density[:-1])]
        # Keep sourced nosings, retime only spans with no step records.
        if np.ptp(weights)==0:
            u=(np.interp(u,cum/cum[-1],grid)-start)/(end-start)
        local=np.interp(start+(end-start)*(u[:-1]+u[1:])/2,grid,grade)
        delta=1+.12*(local-local.mean())
    else:
        delta=np.ones(count)
    noses=start+margin+distance*(u[:-1]+u[1:])/2
    return zip(noses,lo+(hi-lo)*np.cumsum(delta)/count)
